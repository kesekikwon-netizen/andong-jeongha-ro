--!strict
-- 5월 초 계절·미세 바람·초록 잎사귀 흩날림 VFX 컨트롤러 (클라이언트 전용).
-- 기준 계절: 5월 첫째 주 맑은 날 (SeasonSpec.SEASON = "2026-05-w1", 벚꽃·가을 낙엽 없음).
--   - 비·젖은 도로·물웅덩이는 client/Weather/RainWeather 가 담당하고,
--     장소·비 환경음은 client/Audio/Soundscape (Audio API) 가 단일 담당한다(구식 Sound 중복 제거).
--   - workspace 속성 WeatherPreset 또는 하위 호환 WeatherOverride 를 모두 지원한다.
--   - 명시적 SeasonVFX.cleanup() 으로 모든 연결·폴더·바람 상태 정리(ENGINEERING.md Invariant 4).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Config)
local Quality = require(script.Parent.Parent.Lighting.Quality)
local Bounds = require(script.Parent.Parent.Locomotion.Bounds)
local SeasonSpec = require(script.Parent.SeasonSpec)
local FoliageWind = require(script.Parent.FoliageWind)

local SeasonVFX = {}

local SPM = Config.StudsPerMeter
local PARK_CF = CFrame.new(0, -220, 0)

export type Stats = {
	season: string,
	weather: string,
	leafEmitterEnabled: boolean,
	leafRate: number,
	indoorSuppressed: boolean,
	wind: FoliageWind.Stats,
}

local rootFolder: Folder? = nil
local leafCarrier: BasePart? = nil
local leafEmitter: ParticleEmitter? = nil
local connections: { RBXScriptConnection } = {}
local unsubQuality: (() -> ())? = nil
local currentWeather = "clear"
local indoorSuppressed = false
local lastIndoorCheck = 0
local started = false

local indoorRay = RaycastParams.new()
indoorRay.FilterType = Enum.RaycastFilterType.Exclude
indoorRay.IgnoreWater = true

local function pickWeather(): string
	local preset = workspace:GetAttribute("WeatherPreset")
	if type(preset) == "string" and preset ~= "" then
		local low = string.lower(preset :: string)
		if low == "rain" or low == "rainy" or low == "shower" then
			return "rain"
		end
		return low
	end
	local override = workspace:GetAttribute("WeatherOverride")
	if type(override) == "string" and override ~= "" then
		local low = string.lower(override :: string)
		if low == "rain" or low == "rainy" or low == "shower" then
			return "rain"
		end
		return low
	end
	return "clear" -- 5월 첫째 주 맑은 날 기본
end

local function checkIndoor(): boolean
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local head = char and char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return false
	end
	indoorRay.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(head.Position, Vector3.new(0, 40, 0), indoorRay)
	local dist = if hit then (hit.Position - head.Position).Magnitude else nil
	return Bounds.verdict(head.Position, dist).indoor
end

local function refreshLeafEmitter()
	local emitter = leafEmitter
	if not emitter then
		return
	end
	local lim = Quality.limits()
	local tierScale = if lim.tier == "high" then 1.0 elseif lim.tier == "mid" then 0.65 else 0.35
	local isRain = currentWeather == "rain"
	local baseRate = if isRain then 8.5 else 3.5
	emitter.Rate = baseRate * tierScale
	emitter.Acceleration = if isRain
		then Vector3.new(-3.2, -1.8, -1.6)
		else Vector3.new(-1.1, -0.55, 0.5)
	emitter.Enabled = not indoorSuppressed
end

function SeasonVFX.stats(): Stats
	return {
		season = SeasonSpec.SEASON,
		weather = currentWeather,
		leafEmitterEnabled = leafEmitter ~= nil and leafEmitter.Enabled,
		leafRate = if leafEmitter then math.floor(leafEmitter.Rate * 10 + 0.5) / 10 else 0,
		indoorSuppressed = indoorSuppressed,
		wind = FoliageWind.stats(),
	}
end

function SeasonVFX.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	Quality.startMonitor()

	local folder = Instance.new("Folder")
	folder.Name = "SeasonVFX"
	folder:SetAttribute("season", SeasonSpec.SEASON)
	folder:SetAttribute("seasonLabel", SeasonSpec.SEASON_LABEL)
	folder.Parent = workspace
	rootFolder = folder

	-- 카메라 앞쪽 상공에서 5월 신록 초록 잎사귀가 미세하게 날리는 경량 파티클(실내 자동 억제)
	local carrier = Instance.new("Part")
	carrier.Name = "MayLeafDrift"
	carrier.Anchored = true
	carrier.CanCollide = false
	carrier.CanTouch = false
	carrier.CanQuery = false
	carrier.CastShadow = false
	carrier.Transparency = 1
	carrier.Size = Vector3.new(24, 0.6, 24) * SPM
	carrier.CFrame = PARK_CF
	carrier.Parent = folder
	leafCarrier = carrier

	local leaf = Instance.new("ParticleEmitter")
	leaf.Name = "MayGreenLeaves"
	leaf.Texture = "rbxasset://textures/particles/smoke_main.dds"
	leaf.Rate = 3.5
	leaf.Lifetime = NumberRange.new(4.5, 7.5)
	leaf.Speed = NumberRange.new(0.6, 1.8)
	leaf.SpreadAngle = Vector2.new(55, 55)
	leaf.Acceleration = Vector3.new(-1.1, -0.55, 0.5)
	leaf.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.14),
		NumberSequenceKeypoint.new(0.5, 0.20),
		NumberSequenceKeypoint.new(1, 0.12),
	})
	leaf.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 138, 62)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(112, 154, 70)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(78, 122, 54)),
	})
	leaf.Rotation = NumberRange.new(0, 360)
	leaf.RotSpeed = NumberRange.new(-95, 95)
	leaf.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.25),
		NumberSequenceKeypoint.new(0.82, 0.30),
		NumberSequenceKeypoint.new(1, 1),
	})
	leaf.Drag = 1.8
	leaf.WindAffectsDrag = true
	leaf.LightEmission = 0
	leaf.LightInfluence = 1
	leaf.EmissionDirection = Enum.NormalId.Bottom
	leaf.Parent = carrier
	leafEmitter = leaf

	FoliageWind.start()
	currentWeather = pickWeather()
	refreshLeafEmitter()

	local function onWeatherChanged()
		local nextW = pickWeather()
		if nextW ~= currentWeather then
			currentWeather = nextW
			refreshLeafEmitter()
		end
	end

	table.insert(
		connections,
		workspace:GetAttributeChangedSignal("WeatherPreset"):Connect(onWeatherChanged)
	)
	table.insert(
		connections,
		workspace:GetAttributeChangedSignal("WeatherOverride"):Connect(onWeatherChanged)
	)
	unsubQuality = Quality.onChanged(function()
		refreshLeafEmitter()
	end)

	table.insert(
		connections,
		RunService.PreRender:Connect(function()
			local cam = workspace.CurrentCamera
			if cam and leafCarrier then
				local cp = cam.CFrame.Position
				local lv = cam.CFrame.LookVector
				leafCarrier.CFrame =
					CFrame.new(cp.X + lv.X * 10 * SPM, cp.Y + 6.5 * SPM, cp.Z + lv.Z * 10 * SPM)
			end
			local now = os.clock()
			if now - lastIndoorCheck >= 0.35 then
				lastIndoorCheck = now
				local nextIndoor = checkIndoor()
				if nextIndoor ~= indoorSuppressed then
					indoorSuppressed = nextIndoor
					refreshLeafEmitter()
				end
			end
		end)
	)
end

function SeasonVFX.cleanup()
	for _, conn in connections do
		conn:Disconnect()
	end
	table.clear(connections)
	if unsubQuality then
		unsubQuality()
		unsubQuality = nil
	end
	if rootFolder then
		rootFolder:Destroy()
		rootFolder = nil
	end
	leafCarrier = nil
	leafEmitter = nil
	FoliageWind.cleanup()
	currentWeather = "clear"
	indoorSuppressed = false
	started = false
end

return SeasonVFX
