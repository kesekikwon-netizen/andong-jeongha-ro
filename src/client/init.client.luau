--!strict
-- 클라이언트 진입점: 환경·이동·HUD·상호작용·상거래 UI 모듈을 독립 기동하고 리모트를 배선한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Traffic = require(ReplicatedStorage.Shared.Traffic)
local NightLights = require(ReplicatedStorage.Shared.NightLights)
local Quality = require(ReplicatedStorage.Shared.Lighting.Quality)
local GraffitiWall = require(ReplicatedStorage.Shared.Nature.GraffitiWall)
local SeasonVFX = require(ReplicatedStorage.Shared.Nature.SeasonVFX)
local Audio = require(script.Audio)
local People = require(script.People)
local ShopPeople = require(script.People.ShopPeople)
local Controller = require(script.Locomotion.Controller)
local MobileButtons = require(script.Locomotion.MobileButtons)
local Hud = require(script.Hud.Hud)
local PromptStyler = require(script.Hud.PromptStyler)
local InventoryBar = require(script.Hud.InventoryBar)
local ReceiptToast = require(script.Hud.ReceiptToast)
local MissionHud = require(script.Hud.MissionHud)
local ShopModal = require(script.Hud.ShopModal)
local HalfBuiltNotice = require(script.Hud.HalfBuiltNotice)
local PlaygroundClient = require(script.PlaygroundClient)
local DriveClient = require(script.DriveClient)
local Coaster = require(script.Coaster)
local Night = require(script.Night)
local RimSpin = require(script.RimSpin)
local RainWeather = require(script.Weather.RainWeather)
local SignRest = require(script.SignRest)
local StreetMotion = require(script.StreetMotion)

local function startIsolated(label: string, fn: () -> ())
	task.spawn(function()
		local ok, err = pcall(fn)
		if not ok then
			warn(string.format("[ro] %s failed: %s", label, tostring(err)))
		end
	end)
end

-- 품질 감시·오디오·도로 차량·보도 보행자·야간 조명·계절 VFX·이동 컨트롤러·커스텀 프롬프트 독립 기동
startIsolated("quality", Quality.startMonitor)
startIsolated("audio", Audio.start)
startIsolated("people", People.start)
startIsolated("shop people", function()
	task.spawn(ShopPeople.start)
end)
startIsolated("traffic", Traffic.start)
startIsolated("night lights", NightLights.start)
startIsolated("season vfx", SeasonVFX.start)
startIsolated("rain weather", RainWeather.start)
startIsolated("street motion", StreetMotion.start)
startIsolated("sign rest", SignRest.start)
startIsolated("graffiti wall", GraffitiWall.bindAll)
startIsolated("locomotion", Controller.start)
startIsolated("drive", DriveClient.start)
startIsolated("rims", RimSpin.start)
startIsolated("coaster", Coaster.start)
startIsolated("mobile buttons", MobileButtons.start)
startIsolated("prompt styler", PromptStyler.start)
startIsolated("streetscape lod", function()
	require(ReplicatedStorage.Shared.Build.Streetscape.LodCuller).start({ nearM = 120, midM = 260 })
end)

local remotes = ReplicatedStorage:WaitForChild(Config.RemoteFolderName, 30) :: Folder?
if not remotes then
	warn("[ro] remotes folder missing (server script not running?)")
	return
end

local gameEventInst = remotes:WaitForChild(Config.GameEventName, 30)
local gameEvent = if gameEventInst and gameEventInst:IsA("RemoteEvent")
	then gameEventInst :: RemoteEvent
	else nil

if gameEvent then
	local ev = gameEvent
	startIsolated("hud", function()
		Hud.start(ev)
	end)
else
	warn("[ro] GameEvent remote missing")
end

startIsolated("inventory bar", InventoryBar.start)
startIsolated("half built notice", HalfBuiltNotice.start)
startIsolated("night", Night.start)
startIsolated("receipt toast", ReceiptToast.start)
startIsolated("missions", function()
	MissionHud.start(remotes)
end)

local interactionInst = remotes:WaitForChild(Config.InteractionRemoteName, 30)
if interactionInst and interactionInst:IsA("RemoteEvent") then
	local interactionRemote = interactionInst :: RemoteEvent
	startIsolated("playground client", function()
		PlaygroundClient.start(interactionRemote)
	end)
	interactionRemote.OnClientEvent:Connect(function(action: unknown, payload: unknown)
		if typeof(action) ~= "string" then
			return
		end
		local data: { [string]: any } = if type(payload) == "table" then payload :: any else {}
		if action == "openShop" then
			pcall(Audio.playShopDoor)
			ShopModal.open(data)
		elseif action == "openVending" then
			ShopModal.open({
				shopId = if type(data.shopId) == "string" and data.shopId ~= ""
					then data.shopId
					else "강남1길 95",
				label = if type(data.label) == "string" and data.label ~= ""
					then data.label
					else "자판기",
			})
		elseif action == "openElevator" then
			ReceiptToast.show(
				tostring(
					if type(data.label) == "string" and data.label ~= ""
						then data.label
						else "엘리베이터"
				),
				"엘리베이터로 이동해 E 키로 층을 이동하세요."
			)
		elseif action == "playground" then
			ReceiptToast.show(
				tostring(
					if type(data.label) == "string" and data.label ~= ""
						then data.label
						else "운동장"
				),
				"운동장·놀이터를 이용합니다."
			)
		end
	end)
else
	warn("[ro] Interaction remote missing")
end

-- 핑 측정 (2초마다) → Hud의 Ping 카드가 Pong 응답을 받아 갱신한다.
if gameEvent then
	local ev = gameEvent
	local lastPingSent = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastPingSent < 2 then
			return
		end
		lastPingSent = now
		ev:FireServer("Ping", math.floor(now * 1000))
	end)
end

Util.log("client ready")
