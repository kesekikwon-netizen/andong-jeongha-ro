--!strict
-- 세워 둔 차에 타서 직접 몰기. 서버는 탈 차를 준비하고(차체·좌석·전조등), 조작은 운전자의 클라이언트
-- (client/DriveClient)가 한다. VehicleSeat 에 앉으면 차체의 네트워크 소유권이 운전자에게 넘어간다.
--
-- 차체는 보이지 않는 상자 + 마찰 없는 공 네 개(낮은 연석을 넘는다). 보이는 메시는 충돌 없이 붙인다.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HornSignal = require(ReplicatedStorage.Shared.Drive.HornSignal)
local Tuning = require(ReplicatedStorage.Shared.Drive.Tuning)
local Vehicles = require(ReplicatedStorage.Shared.Build.Streetscape.Vehicles)

local DriveService = {}

local SPM = Config.StudsPerMeter
local PROMPT_NAME = "DrivePrompt"
local SETTLE_SEC = 2.5

local slick = PhysicalProperties.new(0.7, 0, 0, 100, 100)
local rigs: { [Model]: VehicleSeat } = {}
local lastHornAt: { [Player]: number } = {}
local hornSeq = 0
local hornBound = false

local function meshOf(car: Model): BasePart?
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Role") == "ParkedCarMesh" then
			return d
		end
	end
	return nil
end

-- 메시가 속한 차 전체 모델(템플릿 안쪽 묶음이 아니라 배치된 모델: 피벗의 +Z 가 차 앞이다)
local function carOf(mesh: Instance): Model?
	local node = mesh.Parent
	while node and node ~= workspace do
		if node:IsA("Model") and node:GetAttribute("Role") == "ParkedCar" then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function invisible(name: string, size: Vector3, cf: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CastShadow = false
	p.CustomPhysicalProperties = slick
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function lamp(chassis: BasePart, name: string, at: Vector3, back: boolean): SpotLight
	local att = Instance.new("Attachment")
	att.Name = name
	att.CFrame = CFrame.new(at) * CFrame.Angles(0, if back then math.pi else 0, 0)
	att.Parent = chassis
	local light = Instance.new("SpotLight")
	light.Name = name
	light.Face = Enum.NormalId.Front
	light.Angle = if back then 110 else 70
	light.Range = if back then 14 else 60
	light.Brightness = if back then 2 else 5
	light.Color = if back then Color3.fromRGB(255, 40, 32) else Color3.fromRGB(255, 244, 222)
	light.Enabled = false
	light.Parent = att
	return light
end

-- 세워 둔 차 모델을 한 번만 몰 수 있는 차로 바꾼다.
local function makeRig(car: Model): VehicleSeat?
	local existing = rigs[car]
	if existing then
		return existing
	end
	local boxCF, boxSize = car:GetBoundingBox()
	-- 템플릿 앞면은 피벗의 +Z 이므로 차체의 LookVector(-Z)를 그쪽으로 돌린다.
	local front = car:GetPivot().ZVector
	front = Vector3.new(front.X, 0, front.Z).Unit
	local length = math.max(boxSize.X, boxSize.Z)
	local mesh = meshOf(car)
	if not mesh then
		return nil
	end
	-- 바운딩 박스는 피벗 축을 따른다: X = 폭, Z = 길이
	local width = math.min(boxSize.X, boxSize.Z) * 0.9
	local height = boxSize.Y
	local ground = boxCF.Position.Y - height / 2
	local center = Vector3.new(boxCF.Position.X, ground, boxCF.Position.Z)
	local base = CFrame.lookAt(center, center + front)

	local lift = 0.28 * SPM
	local chassis = invisible(
		"Chassis",
		Vector3.new(width, height * 0.6, length * 0.97),
		base * CFrame.new(0, lift + height * 0.3, 0),
		car
	)
	chassis.CustomPhysicalProperties = PhysicalProperties.new(0.35, 0.1, 0.05, 1, 1)
	local r = 0.36 * SPM
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local ball = invisible(
				"Glide",
				Vector3.one * r * 2,
				base * CFrame.new(sx * (width / 2 - r), r, sz * length * 0.32),
				car
			)
			ball.Shape = Enum.PartType.Ball
			weld(chassis, ball)
		end
	end

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(1.6, 0.4, 1.6)
	-- 탈것(대기실)은 좌석 자리를 따로 정한다(stud, 앞이 +Z)
	local at = car:GetAttribute("SeatAt")
	seat.CFrame = base
		* (
			if typeof(at) == "Vector3"
				then CFrame.new(-at.X, at.Y, -at.Z)
				else CFrame.new(-width * 0.17, 0.06 * SPM, 0.15 * SPM)
		)
	seat.Transparency = 1
	seat.CanCollide = false
	seat.CanTouch = false
	seat.HeadsUpDisplay = false
	seat.MaxSpeed = 0
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.Parent = car
	weld(chassis, seat)

	local half = length / 2
	local lampY = height * 0.08
	for _, sx in { -1, 1 } do
		lamp(
			chassis,
			"HeadBeam",
			Vector3.new(sx * width * 0.36, lampY - height * 0.1, -half),
			false
		)
		lamp(chassis, "BrakeGlow", Vector3.new(sx * width * 0.38, lampY, half), true)
	end

	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and d ~= chassis and d ~= seat and d.Name ~= "Glide" then
			d.CanCollide = false
			d.Massless = true
			weld(chassis, d)
		end
	end
	car:SetAttribute("DriveRig", true)
	CollectionService:AddTag(car, "DriveRig") -- client/RimSpin 이 휠을 단다
	rigs[car] = seat

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local hum = seat.Occupant
		local prompt = mesh:FindFirstChild(PROMPT_NAME)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = hum == nil
		end
		if hum then
			return
		end
		-- 내린 뒤 차가 서면 다시 고정한다(물리 비용 없음)
		task.delay(SETTLE_SEC, function()
			if seat.Occupant == nil and car.Parent then
				for _, d in car:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
					end
				end
			end
		end)
	end)
	return seat
end

local function enter(player: Player, car: Model)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 or hum.SeatPart then
		return
	end
	local seat = makeRig(car)
	if not seat or seat.Occupant then
		return
	end
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	seat:Sit(hum)
end

-- 내릴 때 차 안에 끼지 않게 운전석 문 밖에 세운다.
local function watchExit(player: Player, character: Model)
	local hum = character:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then
		return
	end
	local last: BasePart? = nil
	hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local now = hum.SeatPart
		if now then
			last = now
			return
		end
		local seat = last
		last = nil
		if seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat" and hum.Health > 0 then
			task.wait()
			local side = seat.CFrame * CFrame.new(-1.35 * SPM, 2.4, 0)
			character:PivotTo(
				CFrame.new(side.Position)
					* CFrame.Angles(
						0,
						math.atan2(-seat.CFrame.LookVector.X, -seat.CFrame.LookVector.Z),
						0
					)
			)
		end
	end)
	player:SetAttribute("CanDrive", true)
end

local function ensureHornRemote(): RemoteEvent
	local remotes = ReplicatedStorage:FindFirstChild(Config.RemoteFolderName)
	if not remotes then
		local folder = Instance.new("Folder")
		folder.Name = Config.RemoteFolderName
		folder.Parent = ReplicatedStorage
		remotes = folder
	end
	local existing = (remotes :: Instance):FindFirstChild(HornSignal.REMOTE_NAME)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local ev = Instance.new("RemoteEvent")
	ev.Name = HornSignal.REMOTE_NAME
	ev.Parent = remotes
	return ev
end

local function bindHornRemote()
	if hornBound then
		return
	end
	hornBound = true
	local driveHorn = ensureHornRemote()
	driveHorn.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		local prev = lastHornAt[player]
		if prev and now - prev < HornSignal.COOLDOWN_SEC * 0.8 then
			return
		end
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if not seat or not seat:IsA("VehicleSeat") or seat.Name ~= "DriverSeat" then
			return
		end
		local car = seat.Parent
		if not car or not car:IsA("Model") then
			return
		end
		local chassis = car:FindFirstChild("Chassis")
		if not chassis or not chassis:IsA("BasePart") then
			return
		end
		lastHornAt[player] = now
		hornSeq += 1
		local serverNow = workspace:GetServerTimeNow()
		local prevCount = car:GetAttribute("HornCount")
		local nextCount = (if type(prevCount) == "number" then prevCount else 0) + 1
		car:SetAttribute("HornAt", serverNow)
		car:SetAttribute("HornCount", nextCount)
		workspace:SetAttribute(HornSignal.ATTR_LAST_POS, chassis.Position)
		workspace:SetAttribute(HornSignal.ATTR_LAST_TIME, serverNow)
		workspace:SetAttribute(HornSignal.ATTR_LAST_SEQ, hornSeq)
		driveHorn:FireAllClients(car, chassis.Position, player.UserId)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastHornAt[player] = nil
	end)
end

-- 차 몸체(Role = ParkedCarMesh)에 "운전하기"를 단다
function DriveService.addCar(d: BasePart): boolean
	local car = carOf(d)
	if not car or d:FindFirstChild(PROMPT_NAME) then
		return false
	end
	local kindAttr = car:GetAttribute("carType")
	local kindStr = if type(kindAttr) == "string" then kindAttr else nil
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = PROMPT_NAME
	prompt.ObjectText = Tuning.labelFor(kindStr)
	prompt.ActionText = "운전하기"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = Tuning.ENTER_DISTANCE_M * SPM
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt.Parent = d
	return true
end

function DriveService.start(district: Instance): number
	-- 연석 평행주차 차량(택시·학원차·탑차·트럭·승합·경차 등)을 서버에 먼저 배치해 모두 운전 가능하게 한다.
	pcall(Vehicles.ensureCurbParked, district)
	bindHornRemote()

	local count = 0
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Role") == "ParkedCarMesh" then
			local car = carOf(d)
			if car and DriveService.addCar(d) then
				count += 1
			end
		end
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if prompt.Name ~= PROMPT_NAME then
			return
		end
		local mesh = prompt.Parent
		local car = mesh and carOf(mesh)
		if car then
			enter(player, car)
		end
	end)
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			watchExit(player, character)
		end)
		if player.Character then
			task.spawn(watchExit, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	return count
end

return DriveService
