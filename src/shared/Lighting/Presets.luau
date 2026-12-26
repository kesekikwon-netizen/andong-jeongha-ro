--!strict
-- 안동 정하동(위도 36.55°) 실사 시간대 조명 프리셋 (Day Pass 3 + Night Pass 4, 회색 아스팔트 4fae1de 기준).
--
-- 교정 이력:
--   1. 청록 하늘 제거(Pass 2): ColorCorrection.TintColor 를 중립(255,255,255)으로 두고
--      Atmosphere Color/Decay 를 순수 연청색으로 정돈.
--   2. 주간 Pass 3 (verdict_life_light_2 · verdict_life_9, 4fae1de 회색 아스팔트 RGB 93..113 검증):
--      - afternoon: ExposureCompensation=0.18, Brightness=3.6, Ambient=(114,116,120),
--        OutdoorAmbient=(158,162,170), Density=0.15, Haze=1.45, StartDistance=340.
--      - morning: ExposureCompensation=0.15, Brightness=3.35, Ambient=(108,112,118),
--        OutdoorAmbient=(152,158,168).
--   3. 야간 Pass 4 (road_check_2150b 4fae1de 회색 도로 실측 보정):
--      - 짙은 남청색 밤하늘(Clouds Cover=0.74/Density=0.38/Color=(40,62,114),
--        Atmosphere Color=(24,38,74)/Decay=(14,22,48), BarrierHorizon & PerimeterBarrier Neon
--        RGB(14,24,48) 동기화)을 유지하면서 v08 암부 가시성(lin 0.04~0.07)을 지키고
--        v02/v03 흰벽 클리핑 및 과노출을 해소(Brightness=0.65, Exposure=0.10, Ambient=(48,56,76),
--        OutdoorAmbient=(64,78,108), EnvDiffuse=0.56, Bloom=0.18/Threshold=1.45).
--
--   4. 2026-12-26 소유자 지시 "gta6이 롤모델": 따뜻한 직사광 + 낮은 환경광 대비, 분홍·금빛 노을, 번지는 밤 불빛.
--      푸른 기의 원인이던 EnvironmentDiffuse(0.86)를 0.5 로 내렸다.
--
-- 쓰임:
--   Presets.setupBase()
--   Presets.apply(clockTime, qualityTier?)
--   Presets.applyNamed("afternoon" | "morning" | "dusk" | "night" | "dawn", qualityTier?)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Quality = require(script.Parent.Quality)

local Presets = {}

local BARRIER_HORIZON_TAG = "BarrierHorizon"
local wetnessOverride: number? = nil

Presets.LATITUDE = 36.55
Presets.DEFAULT_CLOCK = 15.0

Presets.NAMED_HOURS = {
	dawn = 5.75,
	morning = 8.5,
	afternoon = 15.0,
	day = 15.0,
	dusk = 17.5,
	sunset = 17.5,
	night = 22.0,
}

export type Preset = {
	atmosphereDensity: number,
	atmosphereOffset: number,
	atmosphereStartDistance: number,
	atmosphereHaze: number,
	atmosphereGlare: number,
	atmosphereColor: Color3,
	atmosphereDecay: Color3,
	bloomIntensity: number,
	bloomSize: number,
	bloomThreshold: number,
	ccBrightness: number,
	ccContrast: number,
	ccSaturation: number,
	ccTintColor: Color3,
	sunRaysIntensity: number,
	sunRaysSpread: number,
	dofStrength: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	colorShiftTop: Color3,
	colorShiftBottom: Color3,
	brightness: number,
	exposureCompensation: number,
	shadowSoftness: number,
	envDiffuse: number,
	envSpecular: number,
	cloudCover: number,
	cloudDensity: number,
	cloudColor: Color3,
	fogEnd: number,
}

-- 새벽(05:45)·아침(08:30)·오후(15:00 기준)·노을(18:15)·밤(22:00)
local PRESETS: { [string]: Preset } = {
	dawn = {
		atmosphereDensity = 0.34,
		atmosphereOffset = 0.28,
		atmosphereStartDistance = 150,
		atmosphereHaze = 2.6,
		atmosphereGlare = 0.18,
		atmosphereColor = Color3.fromRGB(214, 218, 236),
		atmosphereDecay = Color3.fromRGB(98, 124, 182),
		bloomIntensity = 0.2,
		bloomSize = 20,
		bloomThreshold = 1.45,
		ccBrightness = 0.01,
		ccContrast = 0.0,
		ccSaturation = -0.04,
		ccTintColor = Color3.fromRGB(250, 250, 255),
		sunRaysIntensity = 0.05,
		sunRaysSpread = 0.45,
		dofStrength = 0.02,
		ambient = Color3.fromRGB(84, 90, 108),
		outdoorAmbient = Color3.fromRGB(122, 134, 158),
		colorShiftTop = Color3.fromRGB(246, 224, 206),
		colorShiftBottom = Color3.fromRGB(126, 140, 168),
		brightness = 1.85,
		exposureCompensation = 0.22,
		shadowSoftness = 0.32,
		envDiffuse = 0.72,
		envSpecular = 0.52,
		cloudCover = 0.36,
		cloudDensity = 0.36,
		cloudColor = Color3.fromRGB(228, 224, 232),
		fogEnd = 100000,
	},
	morning = {
		-- 08:30 맑은 한국 아침 (Pass 3 복원, 회색 아스팔트 4fae1de 기준): 동측 사선 햇빛, 밝고 맑은 연청색 하늘, 중립 흰벽
		atmosphereDensity = 0.22,
		atmosphereOffset = 0.28,
		atmosphereStartDistance = 320,
		atmosphereHaze = 1.7,
		atmosphereGlare = 0.32,
		atmosphereColor = Color3.fromRGB(236, 232, 226),
		atmosphereDecay = Color3.fromRGB(120, 146, 186),
		bloomIntensity = 0.24,
		bloomSize = 26,
		bloomThreshold = 1.7,
		ccBrightness = 0.0,
		ccContrast = 0.06,
		ccSaturation = 0.03,
		ccTintColor = Color3.fromRGB(255, 250, 243),
		sunRaysIntensity = 0.07,
		sunRaysSpread = 0.6,
		dofStrength = 0.02,
		ambient = Color3.fromRGB(116, 113, 110),
		outdoorAmbient = Color3.fromRGB(160, 155, 150),
		colorShiftTop = Color3.fromRGB(255, 232, 196),
		colorShiftBottom = Color3.fromRGB(142, 148, 158),
		brightness = 3.2,
		exposureCompensation = 0.14,
		shadowSoftness = 0.14,
		envDiffuse = 0.5,
		envSpecular = 0.75,
		cloudCover = 0.26,
		cloudDensity = 0.32,
		cloudColor = Color3.fromRGB(250, 251, 254),
		fogEnd = 100000,
	},
	afternoon = {
		-- 15:00 맑은 날 기준 프리셋 (위도 36.55°, Pass 3 복원 — verdict_life_9 회색 아스팔트 4fae1de 기준):
		-- 흰벽·노면도색 과노출 방지(Exposure 0.18, Brightness 3.6) + 항공 시점 푸른 안개·보라빛 제거
		-- (Density 0.15, Haze 1.45, StartDistance 340, 중립 Color/Decay/OutdoorAmbient)
		atmosphereDensity = 0.22,
		atmosphereOffset = 0.28,
		atmosphereStartDistance = 340,
		atmosphereHaze = 1.7,
		atmosphereGlare = 0.32,
		atmosphereColor = Color3.fromRGB(238, 230, 218),
		atmosphereDecay = Color3.fromRGB(120, 146, 186),
		bloomIntensity = 0.24,
		bloomSize = 26,
		bloomThreshold = 1.7,
		ccBrightness = 0.0,
		ccContrast = 0.06,
		ccSaturation = 0.03,
		ccTintColor = Color3.fromRGB(255, 250, 243),
		sunRaysIntensity = 0.07,
		sunRaysSpread = 0.6,
		dofStrength = 0.02,
		ambient = Color3.fromRGB(116, 113, 110),
		outdoorAmbient = Color3.fromRGB(160, 155, 150),
		colorShiftTop = Color3.fromRGB(255, 226, 184),
		colorShiftBottom = Color3.fromRGB(146, 152, 162),
		brightness = 3.5,
		exposureCompensation = 0.14,
		shadowSoftness = 0.14,
		envDiffuse = 0.5,
		envSpecular = 0.75,
		cloudCover = 0.24,
		cloudDensity = 0.32,
		cloudColor = Color3.fromRGB(252, 252, 255),
		fogEnd = 100000,
	},
	dusk = {
		-- 18:15 해질녘: 따뜻한 황금·살구빛 사선 광원, 서늘한 보라-청색 그늘, 가로등 점등 시작
		atmosphereDensity = 0.33,
		atmosphereOffset = 0.26,
		atmosphereStartDistance = 170,
		atmosphereHaze = 2.7,
		atmosphereGlare = 0.6,
		atmosphereColor = Color3.fromRGB(255, 176, 140),
		atmosphereDecay = Color3.fromRGB(150, 96, 150),
		bloomIntensity = 0.4,
		bloomSize = 30,
		bloomThreshold = 1.25,
		ccBrightness = 0.03,
		ccContrast = 0.02,
		ccSaturation = 0.12,
		ccTintColor = Color3.fromRGB(255, 240, 232),
		sunRaysIntensity = 0.18,
		sunRaysSpread = 0.6,
		dofStrength = 0.02,
		ambient = Color3.fromRGB(136, 116, 122),
		outdoorAmbient = Color3.fromRGB(178, 150, 158),
		colorShiftTop = Color3.fromRGB(255, 176, 110),
		colorShiftBottom = Color3.fromRGB(122, 120, 146),
		brightness = 2.5,
		exposureCompensation = 0.24,
		shadowSoftness = 0.34,
		envDiffuse = 0.5,
		envSpecular = 0.8,
		cloudCover = 0.34,
		cloudDensity = 0.4,
		cloudColor = Color3.fromRGB(255, 176, 150),
		fogEnd = 100000,
	},
	night = {
		-- 22:00 밤 (Night Pass 4, road_check_2150b 4fae1de 회색 아스팔트 실측 보정):
		-- 짙은 남청색 밤하늘을 유지하고 v08 등 사이 암부(lin 0.04~0.07)를 지키면서
		-- v02/v03 도로 과노출·흰벽 클리핑·푸른 도로 캐스트를 동시에 해소한다.
		atmosphereDensity = 0.22,
		atmosphereOffset = 0.14,
		atmosphereStartDistance = 260,
		atmosphereHaze = 2.1,
		atmosphereGlare = 0.0,
		atmosphereColor = Color3.fromRGB(24, 38, 74),
		atmosphereDecay = Color3.fromRGB(14, 22, 48),
		bloomIntensity = 0.36,
		bloomSize = 28,
		bloomThreshold = 1.2,
		ccBrightness = 0.018,
		ccContrast = 0.0,
		ccSaturation = 0.08,
		ccTintColor = Color3.fromRGB(228, 234, 248),
		sunRaysIntensity = 0.0,
		sunRaysSpread = 0.4,
		dofStrength = 0.0,
		ambient = Color3.fromRGB(74, 78, 98),
		outdoorAmbient = Color3.fromRGB(82, 92, 122),
		colorShiftTop = Color3.fromRGB(118, 142, 196),
		colorShiftBottom = Color3.fromRGB(52, 62, 86),
		brightness = 0.65,
		exposureCompensation = 0.1,
		shadowSoftness = 0.42,
		envDiffuse = 0.56,
		envSpecular = 0.8,
		cloudCover = 0.74,
		cloudDensity = 0.38,
		cloudColor = Color3.fromRGB(40, 62, 114),
		fogEnd = 100000,
	},
}

PRESETS.day = PRESETS.afternoon
PRESETS.sunset = PRESETS.dusk

local KEYFRAMES: { { any } } = {
	{ 4.5, "night" },
	{ 6.0, "dawn" },
	{ 8.5, "morning" },
	{ 11.5, "afternoon" },
	{ 15.8, "afternoon" },
	{ 17.5, "dusk" }, -- 해가 18시에 지평선에 닿으므로 노을은 그 전이어야 보인다
	{ 18.9, "night" },
	{ 24.0, "night" },
}

local function lerpNum(a: number, b: number, t: number): number
	return a + (b - a) * t
end

local function smoothstep(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

local function blend(a: Preset, b: Preset, rawT: number): Preset
	local t = smoothstep(rawT)
	return {
		atmosphereDensity = lerpNum(a.atmosphereDensity, b.atmosphereDensity, t),
		atmosphereOffset = lerpNum(a.atmosphereOffset, b.atmosphereOffset, t),
		atmosphereStartDistance = lerpNum(a.atmosphereStartDistance, b.atmosphereStartDistance, t),
		atmosphereHaze = lerpNum(a.atmosphereHaze, b.atmosphereHaze, t),
		atmosphereGlare = lerpNum(a.atmosphereGlare, b.atmosphereGlare, t),
		atmosphereColor = a.atmosphereColor:Lerp(b.atmosphereColor, t),
		atmosphereDecay = a.atmosphereDecay:Lerp(b.atmosphereDecay, t),
		bloomIntensity = lerpNum(a.bloomIntensity, b.bloomIntensity, t),
		bloomSize = lerpNum(a.bloomSize, b.bloomSize, t),
		bloomThreshold = lerpNum(a.bloomThreshold, b.bloomThreshold, t),
		ccBrightness = lerpNum(a.ccBrightness, b.ccBrightness, t),
		ccContrast = lerpNum(a.ccContrast, b.ccContrast, t),
		ccSaturation = lerpNum(a.ccSaturation, b.ccSaturation, t),
		ccTintColor = a.ccTintColor:Lerp(b.ccTintColor, t),
		sunRaysIntensity = lerpNum(a.sunRaysIntensity, b.sunRaysIntensity, t),
		sunRaysSpread = lerpNum(a.sunRaysSpread, b.sunRaysSpread, t),
		dofStrength = lerpNum(a.dofStrength, b.dofStrength, t),
		ambient = a.ambient:Lerp(b.ambient, t),
		outdoorAmbient = a.outdoorAmbient:Lerp(b.outdoorAmbient, t),
		colorShiftTop = a.colorShiftTop:Lerp(b.colorShiftTop, t),
		colorShiftBottom = a.colorShiftBottom:Lerp(b.colorShiftBottom, t),
		brightness = lerpNum(a.brightness, b.brightness, t),
		exposureCompensation = lerpNum(a.exposureCompensation, b.exposureCompensation, t),
		shadowSoftness = lerpNum(a.shadowSoftness, b.shadowSoftness, t),
		envDiffuse = lerpNum(a.envDiffuse, b.envDiffuse, t),
		envSpecular = lerpNum(a.envSpecular, b.envSpecular, t),
		cloudCover = lerpNum(a.cloudCover, b.cloudCover, t),
		cloudDensity = lerpNum(a.cloudDensity, b.cloudDensity, t),
		cloudColor = a.cloudColor:Lerp(b.cloudColor, t),
		fogEnd = lerpNum(a.fogEnd, b.fogEnd, t),
	}
end

function Presets.presetAt(clockTime: number): Preset
	local t = clockTime % 24
	local prevTime = 0
	local prevKey = "night"
	for _, kf in KEYFRAMES do
		local boundary, keyB = kf[1] :: number, kf[2] :: string
		if t < boundary then
			local span = boundary - prevTime
			local f = if span > 0 then (t - prevTime) / span else 1
			if prevKey == keyB then
				return PRESETS[keyB]
			end
			return blend(PRESETS[prevKey], PRESETS[keyB], f)
		end
		prevTime = boundary
		prevKey = keyB
	end
	return PRESETS.night
end

function Presets.getNamed(name: string): Preset?
	return PRESETS[name]
end

function Presets.setupBase()
	Lighting.GlobalShadows = true
	Lighting.GeographicLatitude = Presets.LATITUDE
	Lighting.EnvironmentDiffuseScale = 0.86
	Lighting.EnvironmentSpecularScale = 0.54
	Lighting.ShadowSoftness = 0.2
	Lighting.ExposureCompensation = 0.18
	Lighting.ClockTime = Presets.DEFAULT_CLOCK

	pcall(function()
		(Lighting :: any).LightingStyle = (Enum :: any).LightingStyle.Realistic
	end)
	pcall(function()
		(Lighting :: any).PrioritizeLightingQuality = true
	end)

	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.Name = "RoSky"
	sky.CelestialBodiesShown = true
	sky.SunAngularSize = 6
	sky.MoonAngularSize = 6
	sky.StarCount = 1600
	sky.Parent = Lighting

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmo.Name = "AndongAtmosphere"
	atmo.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Name = "RoBloom"
	bloom.Enabled = true
	bloom.Parent = Lighting

	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	sunRays.Name = "RoSunRays"
	sunRays.Enabled = true
	sunRays.Parent = Lighting

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
		or Instance.new("ColorCorrectionEffect")
	cc.Name = "RoColorCorrection"
	cc.Enabled = true
	cc.Parent = Lighting

	local cg = Lighting:FindFirstChildOfClass("ColorGradingEffect")
		or Instance.new("ColorGradingEffect")
	cg.Name = "ColorGrading"
	cg.Enabled = true
	pcall(function()
		cg.TonemapperPreset = Enum.TonemapperPreset.Default
	end)
	cg.Parent = Lighting

	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
		or Instance.new("DepthOfFieldEffect")
	dof.Name = "RoDepthOfField"
	dof.FocusDistance = 260
	dof.InFocusRadius = 340
	dof.NearIntensity = 0
	dof.FarIntensity = 0.02
	dof.Enabled = false
	dof.Parent = Lighting

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
		clouds.Name = "RoClouds"
		clouds.Enabled = true
		clouds.Parent = terrain
	end
end

local function effectiveWetness(): number
	if wetnessOverride ~= nil then
		return math.clamp(wetnessOverride, 0, 1)
	end
	local attr = workspace:GetAttribute("RoadWetness")
	if type(attr) == "number" then
		return math.clamp(attr, 0, 1)
	end
	return 0
end

-- 비 온 뒤 젖은 노면 반사광 강도(0..1, Quality.wetRoadSheen 연동)
function Presets.setWetness(amount: number?)
	wetnessOverride = if type(amount) == "number" then math.clamp(amount, 0, 1) else nil
end

local function syncBarrierHorizon(clockTime: number, p: Preset)
	local t = clockTime % 24
	local isNight = t >= 19.5 or t < 5.5
	local col: Color3
	if isNight then
		-- 밤에는 원거리 방벽이 청록/백색으로 뜨지 않고 짙은 남청색 밤하늘 지평선에 자연스럽게 녹아든다.
		col = Color3.fromRGB(14, 24, 48)
	else
		local horizon = p.atmosphereColor:Lerp(p.atmosphereDecay, 0.22)
		local gain = if t >= 8.0 and t <= 16.5 then 0.86 else 0.76
		col = Color3.new(
			math.clamp(horizon.R * gain, 0, 1),
			math.clamp(horizon.G * gain, 0, 1),
			math.clamp(horizon.B * gain, 0, 1)
		)
	end

	for _, inst in CollectionService:GetTagged(BARRIER_HORIZON_TAG) do
		if inst:IsA("BasePart") then
			inst.Color = col
		end
	end

	-- PerimeterBarrier 모델 내부 Neon 스카이/지평선 파트도 누락 없이 동기화(v01_night 서측 청록 발광 방지)
	local function syncBarrierModel(model: Instance)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
				d.Color = col
			end
		end
	end
	for _, child in workspace:GetChildren() do
		if child:IsA("Model") and child.Name == "PerimeterBarrier" then
			syncBarrierModel(child)
		elseif child:IsA("Folder") or child:IsA("Model") then
			for _, sub in child:GetChildren() do
				if sub:IsA("Model") and sub.Name == "PerimeterBarrier" then
					syncBarrierModel(sub)
				end
			end
		end
	end
end

function Presets.apply(clockTime: number, qualityTier: Quality.Tier?)
	local p = Presets.presetAt(clockTime)
	local lim = Quality.limits(qualityTier)
	local wetness = if lim.wetRoadSheen then effectiveWetness() else 0
	local c = clockTime % 24
	local heatHazeBoost = if lim.dof and c >= 13.0 and c <= 16.0 then 0.12 else 0

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density = p.atmosphereDensity
		atmo.Offset = p.atmosphereOffset
		atmo.Haze = p.atmosphereHaze + heatHazeBoost
		atmo.Glare = p.atmosphereGlare
		atmo.Color = p.atmosphereColor
		atmo.Decay = p.atmosphereDecay
		pcall(function()
			(atmo :: any).StartDistance = p.atmosphereStartDistance
		end)
	end

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Enabled = true
		bloom.Intensity = p.bloomIntensity + wetness * 0.05
		bloom.Size = p.bloomSize
		bloom.Threshold = p.bloomThreshold
	end

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if cc then
		cc.Enabled = true
		cc.Brightness = p.ccBrightness
		cc.Contrast = p.ccContrast
		cc.Saturation = p.ccSaturation
		cc.TintColor = p.ccTintColor
	end

	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if sunRays then
		local active = lim.sunRays and p.sunRaysIntensity > 0.005
		sunRays.Enabled = active
		sunRays.Intensity = if active then p.sunRaysIntensity else 0
		sunRays.Spread = p.sunRaysSpread
	end

	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if dof then
		local active = lim.dof and p.dofStrength > 0.005
		dof.Enabled = active
		dof.FarIntensity = if active then p.dofStrength else 0
	end

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if clouds then
			local nightSky = c >= 19.2 or c < 5.8
			-- 밤하늘 남청색 구름 베일은 중간 이상 품질에서 활성화
			clouds.Enabled = lim.clouds or (nightSky and lim.tier ~= "low")
			clouds.Cover = p.cloudCover
			clouds.Density = p.cloudDensity
			clouds.Color = p.cloudColor
		end
	end

	local specTarget = math.min(1.0, p.envSpecular + wetness * 0.42)
	Lighting.Ambient = p.ambient
	Lighting.OutdoorAmbient = p.outdoorAmbient
	Lighting.ColorShift_Top = p.colorShiftTop
	Lighting.ColorShift_Bottom = p.colorShiftBottom
	Lighting.Brightness = p.brightness
	Lighting.ExposureCompensation = p.exposureCompensation
	Lighting.ShadowSoftness = p.shadowSoftness * lim.shadowSoftnessScale
	Lighting.EnvironmentDiffuseScale = p.envDiffuse
	Lighting.EnvironmentSpecularScale = specTarget * lim.envSpecularScale
	Lighting.FogEnd = p.fogEnd

	syncBarrierHorizon(clockTime, p)
end

function Presets.applyNamed(name: string, qualityTier: Quality.Tier?): boolean
	local hour = Presets.NAMED_HOURS[name]
	if not hour then
		return false
	end
	Lighting.ClockTime = hour
	Presets.apply(hour, qualityTier)
	return true
end

return Presets
