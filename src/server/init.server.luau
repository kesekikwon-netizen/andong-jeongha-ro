--!strict
-- 서버 진입점: 리모트 구성, 지구 빌드·실내 스트리밍, 상거래·상호작용·승강기 서비스, 플레이어 상태 관리.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Builder = require(ReplicatedStorage.Shared.Build.Builder)
local BuildingStream = require(ReplicatedStorage.Shared.Build.Interior.BuildingStream)
local DayCycle = require(ReplicatedStorage.Shared.DayCycle)
local PeopleModels = require(ReplicatedStorage.Shared.People.PeopleModels)
local Rims = require(ReplicatedStorage.Shared.Drive.Rims)
local CommerceService = require(script.Economy.CommerceService)
local PlayerStore = require(script.Economy.PlayerStore)
local RequestGate = require(script.Economy.RequestGate)
local MissionService = require(script.Missions.MissionService)
local InteractionServer = require(script.Interaction.InteractionServer)
local DriveService = require(script.World.DriveService)
local ElevatorService = require(script.World.ElevatorService)
local CoasterService = require(script.World.CoasterService)
local SkyLaunch = require(script.World.SkyLaunch)
local NightService = require(script.Night.NightService)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)

local MAX_SAFE_COINS = 1e12

local remotes = Util.getOrCreate(ReplicatedStorage, Config.RemoteFolderName, "Folder") :: Folder
local gameEvent = Util.getOrCreate(remotes, Config.GameEventName, "RemoteEvent") :: RemoteEvent
local commerceRemote =
	Util.getOrCreate(remotes, Config.CommerceRemoteName, "RemoteFunction") :: RemoteFunction
Util.getOrCreate(remotes, Config.InteractionRemoteName, "RemoteEvent")

-- 빌드 완료 전 초기 접속 클라이언트가 InvokeServer 에서 영구 대기하지 않도록 안전 기본 핸들러를 둔다.
commerceRemote.OnServerInvoke = function()
	return { ok = false, error = "internal", message = "서버 준비 중입니다." }
end

-- 영속 저장(PlayerRemoving + BindToClose)은 BuildOnStart 여부와 무관하게 항상 바인딩한다.
PlayerStore.bind()

-- 거리 사람들의 본보기(공식 무료 몸·옷)를 만들어 둔다
PeopleModels.buildAll()
-- 도는 휠의 본보기
Rims.build()

-- 스튜디오에서 지도를 짓는 도중에 실행하면 반쪽 지도가 복사된다. 조용히 넘어가지 않고 화면에 알린다.
if RunService:IsStudio() then
	local half = workspace:FindFirstChild(Config.DistrictFolderName)
	if half and half:GetAttribute("stage") ~= "full" then
		workspace:SetAttribute("HalfBuilt", true)
	end
end

-- 플레이어 캐릭터 스폰 전에 먼저 지구를 준비해 GateSpawn·실내·서비스가 준비되도록 한다.
-- 이미 편집 모드에서 완성된 District(stage="full" + buildStamp)가 있으면 파괴·재빌드하지 않고 그대로 재사용한다.
if Config.BuildOnStart then
	local existing = workspace:FindFirstChild(Config.DistrictFolderName)
	local reuseExisting = existing ~= nil
		and existing:IsA("Folder")
		and existing:GetAttribute("stage") == "full"
		and existing:GetAttribute("buildStamp") ~= nil
		and #existing:GetChildren() > 20

	local folder: Folder
	local byId: { [string]: any }
	if reuseExisting then
		folder = existing :: Folder
		byId = Builder.populateRecordMap()
		Util.log(
			string.format(
				"reusing prebuilt District (stamp=%s, children=%d)",
				tostring(folder:GetAttribute("buildStamp")),
				#folder:GetChildren()
			)
		)
	else
		folder = Builder.build()
		byId = Builder.recordMap()
	end

	-- 서비스 스캔 전 상가 개구부/중공화·학교 실내/정문 개방·아파트 로비/승강기 준비
	local okCycle, cycleStats = pcall(BuildingStream.runCycle, byId)
	if not okCycle then
		warn("[ro] BuildingStream.runCycle failed:", cycleStats)
	end

	task.spawn(function()
		local okBg, bgErr = pcall(BuildingStream.start, byId)
		if not okBg then
			warn("[ro] BuildingStream.start failed:", bgErr)
		end
	end)

	local okElev, elevErr = pcall(ElevatorService.start, remotes)
	if not okElev then
		warn("[ro] ElevatorService.start failed:", elevErr)
	end

	local okComm, commErr = pcall(CommerceService.start, remotes, folder)
	if not okComm then
		warn("[ro] CommerceService.start failed:", commErr)
	end

	local okInter, interErr = pcall(InteractionServer.start, remotes, folder)
	if not okInter then
		warn("[ro] InteractionServer.start failed:", interErr)
	end

	local okMission, missionResult = pcall(MissionService.start, remotes, folder)
	if okMission then
		Util.log(string.format("mission shops: %d", missionResult))
	else
		warn("[ro] MissionService.start failed:", missionResult)
	end

	local okDrive, driveResult = pcall(DriveService.start, folder)
	if okDrive then
		Util.log(string.format("drivable cars: %d", driveResult))
	else
		warn("[ro] DriveService.start failed:", driveResult)
	end

	local okCoaster, coasterResult = pcall(CoasterService.start, folder)
	if okCoaster then
		Util.log(string.format("coaster seats: %d", coasterResult))
	else
		warn("[ro] CoasterService.start failed:", coasterResult)
	end
	local okSky, skyResult = pcall(SkyLaunch.start, folder)
	if not okSky or not skyResult then
		warn("[ro] SkyLaunch.start failed:", skyResult)
	end

	local stats = Builder.stats()
	Util.log(string.format("district built: %d models, %d parts", stats.models, stats.parts))
	if okCycle and type(cycleStats) == "table" then
		local cs = cycleStats :: any
		Util.log(
			string.format(
				"stream cycle: enriched=%d shelled=%d schools=%d apts=%d gates=%d pass=%d fail=%d",
				cs.enriched or 0,
				cs.shelled or 0,
				cs.schools or 0,
				cs.apartments or 0,
				cs.gates or 0,
				cs.traversalPass or 0,
				cs.traversalFail or 0
			)
		)
	end
	folder:SetAttribute("builtAt", os.time())
end

-- 낮·밤 순환(Lighting.ClockTime 및 시간대 프리셋을 서버 시각으로 돌린다)
DayCycle.startServer()

-- 태어나는 자리를 학교 운동장으로 옮긴다(로블록스가 늦게 자리를 잡아도 운동장에서 시작한다)
local gateSpawn = workspace:FindFirstChild("GateSpawn", true)
if gateSpawn and gateSpawn:IsA("SpawnLocation") then
	gateSpawn.CanCollide = false
	gateSpawn.CFrame = Rules.FIELD * CFrame.Angles(0, math.rad(-90), 0)
end

local okNight, nightErr = pcall(NightService.start, remotes)
if not okNight then
	warn("[ro] NightService.start failed:", nightErr)
end

local joinedPlayers: { [Player]: boolean } = {}
local charAddedConns: { [Player]: RBXScriptConnection } = {}

local function safeCoins(raw: unknown): number
	if type(raw) ~= "number" or raw ~= raw or math.abs(raw) == math.huge or raw < 0 then
		return Config.StartingCoins
	end
	return math.clamp(math.floor(raw), 0, MAX_SAFE_COINS)
end

local function onCharacterAdded(player: Player, character: Model)
	if player.Parent ~= Players or character.Parent == nil then
		return
	end
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if
		not humanoid
		or not humanoid:IsA("Humanoid")
		or player.Parent ~= Players
		or character.Parent == nil
		or player.Character ~= character
	then
		return
	end
	humanoid.WalkSpeed = Config.WalkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = Config.JumpPower

	-- 학교 운동장(밤에도 안전한 대기실)에서 시작한다
	task.defer(function()
		if
			player.Parent ~= Players
			or character.Parent == nil
			or player.Character ~= character
			or humanoid.Health <= 0
		then
			return
		end
		character:PivotTo(Rules.startCFrame())
		NightService.onCharacter(player)
	end)
end

local function onPlayerAdded(player: Player)
	if joinedPlayers[player] or player.Parent ~= Players then
		return
	end
	joinedPlayers[player] = true

	local okLoad, profile = pcall(PlayerStore.load, player)
	-- PlayerStore.load 대기 중 플레이어가 퇴장했다면 leaderstats/리스너를 만들지 않고 즉시 종료.
	if player.Parent ~= Players or not joinedPlayers[player] then
		joinedPlayers[player] = nil
		return
	end

	local startingCoins = if okLoad and type(profile) == "table"
		then safeCoins((profile :: any).coins)
		else Config.StartingCoins

	local existingStats = player:FindFirstChild("leaderstats")
	if existingStats then
		existingStats:Destroy()
	end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = startingCoins
	coins.Parent = leaderstats

	NightService.addPlayer(player, leaderstats)
	leaderstats.Parent = player

	if charAddedConns[player] then
		charAddedConns[player]:Disconnect()
	end
	charAddedConns[player] = player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end

	Util.log("player joined:", player.Name)
end

local function onPlayerRemoving(player: Player)
	joinedPlayers[player] = nil
	local conn = charAddedConns[player]
	if conn then
		conn:Disconnect()
		charAddedConns[player] = nil
	end
	RequestGate.resetForPlayer(player)
	NightService.removePlayer(player)
end

-- 클라이언트 -> 서버 요청은 레이트 리밋·타입 검증 후에만 처리한다(Ping 반사 DoS·로그 스팸 차단).
gameEvent.OnServerEvent:Connect(function(player: Player, action: unknown, payload: unknown)
	if not RequestGate.checkGameEvent(player, action, payload) then
		return
	end

	if action == "Ping" then
		gameEvent:FireClient(player, "Pong", payload :: number)
		return
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Studio 편집 모드에서 이미 들어와 있는 플레이어 처리(joinedPlayers 로 중복 실행 차단)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Util.log("server ready")
