--!strict
-- 5월 봄비 · 젖은 아스팔트/보도 광택 · 노면 물웅덩이 컨트롤러 (클라이언트 전용).
--
-- 규약:
--   - 기본값은 5월 첫째 주 맑은 날("clear").
--   - workspace 속성 `WeatherPreset` ("clear" | "rain") 또는 하위 호환 `WeatherOverride` 변경 시 즉시 전환.
--   - 비가 올 때:
--       1. 카메라 추적 경량 빗줄기(VelocityParallel Squash) + 바닥 물보라(실내 자동 억제)
--       2. 흐린 하늘/안개/색보정(전용 클라이언트 RoRainColorCorrection + 구름/대기/환경반사 보정)
--       3. 도로 아스팔트·보도 젖음(원본 Color/Reflectance/Material/MaterialVariant 스냅샷 저장 후 어둡게 + 광택)
--          + 카메라 주변 도로 위 14개 풀링 광택 물웅덩이(SmoothPlastic Reflectance, 파트 예산 부담 0)
--   - "clear" 복귀 또는 RainWeather.stop() 시 모든 도로·보도 파트 원본 속성과 조명을 100% 복구한다.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Presets = require(ReplicatedStorage.Shared.Lighting.Presets)
local Quality = require(ReplicatedStorage.Shared.Lighting.Quality)
local Bounds = require(ReplicatedStorage.Shared.Locomotion.Bounds)

local RainWeather = {}

local SPM = Config.StudsPerMeter
local PUDDLE_POOL_SIZE = 14
local PARK_CF = CFrame.new(0, -240, 0)
local RAIN_TINT = Color3.fromRGB(224, 232, 244)
local OVERCAST_CLOUD_DAY = Color3.fromRGB(144, 152, 164)
local OVERCAST_CLOUD_NIGHT = Color3.fromRGB(26, 36, 58)
local OVERCAST_ATMO_DAY = Color3.fromRGB(178, 188, 202)
local OVERCAST_ATMO_NIGHT = Color3.fromRGB(20, 32, 56)

type SavedSurface = {
	color: Color3,
	reflectance: number,
	material: Enum.Material,
	materialVariant: string,
	isAsphalt: boolean,
}

type WettableEntry = {
	part: BasePart,
	isAsphalt: boolean,
}

export type Stats = {
	weather: string,
	isRaining: boolean,
	rainAlpha: number,
	wetSurfaceCount: number,
	wettableCached: number,
	restoredCount: number,
	activePuddles: number,
	indoorSuppressed: boolean,
	emittersEnabled: boolean,
}

local started = false
local activeWeather = "clear"
local isRaining = false
local rainAlpha = 0
local indoorSuppressed = false
local restoredCount = 0
local activePuddles = 0

local rootFolder: Folder? = nil
local rainSkyPart: BasePart? = nil
local rainSplashPart: BasePart? = nil
local streakEmitter: ParticleEmitter? = nil
local mistEmitter: ParticleEmitter? = nil
local splashEmitter: ParticleEmitter? = nil
local rainCC: ColorCorrectionEffect? = nil
local puddles: { BasePart } = {}

local wettableList: { WettableEntry } = {}
local wettableSet: { [BasePart]: boolean } = {}
local savedSurfaces: { [BasePart]: SavedSurface } = {}
local connections: { RBXScriptConnection } = {}
local unsubQuality: (() -> ())? = nil
local lastPuddleAnchor = Vector3.new(1e9, 0, 1e9)
local lastPuddleRefresh = 0
local lastIndoorCheck = 0
local cachedPresetClock = -1e9
local cachedPreset: Presets.Preset? = nil

local indoorRay = RaycastParams.new()
indoorRay.FilterType = Enum.RaycastFilterType.Exclude
indoorRay.IgnoreWater = true

local puddleRay = RaycastParams.new()
puddleRay.FilterType = Enum.RaycastFilterType.Include
puddleRay.IgnoreWater = true

local function resolveWeather(): string
	local preset = workspace:GetAttribute("WeatherPreset")
	if type(preset) == "string" and preset ~= "" then
		local low = string.lower(preset :: string)
		if low == "rain" or low == "rainy" or low == "shower" then
			return "rain"
		end
		return "clear"
	end
	local legacy = workspace:GetAttribute("WeatherOverride")
	if type(legacy) == "string" and legacy ~= "" then
		local low = string.lower(legacy :: string)
		if low == "rain" or low == "rainy" or low == "shower" then
			return "rain"
		end
		return "clear"
	end
	return "clear"
end

local function startsWith(s: string, prefix: string): boolean
	return string.sub(s, 1, #prefix) == prefix
end

local function classifyWettable(p: BasePart): (boolean, boolean)
	-- 지면에 수평으로 깔린 도로·주차 아스팔트·외부 보도만 허용(벽·차량·표지·실내바닥 엄격 제외)
	if not p.Anchored or p.Transparency >= 0.9 then
		return false, false
	end
	if p.Size.Y > 4.5 or math.abs(p.CFrame.UpVector.Y) < 0.96 then
		return false, false
	end
	if p.Position.Y > 2.4 * SPM or p.Position.Y < -2 * SPM then
		return false, false
	end
	local roleAttr = p:GetAttribute("Role")
	local role = if type(roleAttr) == "string" then roleAttr else ""
	local name = p.Name

	if
		role == "ShopFloor"
		or role == "InteriorFloor"
		or startsWith(role, "Car")
		or startsWith(role, "Scooter")
		or startsWith(role, "Pedestrian")
		or startsWith(role, "Roadside")
		or startsWith(role, "Landmark")
		or startsWith(name, "ShopFloor")
		or startsWith(name, "LobbyFloor")
		or startsWith(name, "Curb")
		or string.find(name, "Line") ~= nil
		or string.find(name, "Stripe") ~= nil
		or string.find(name, "Crosswalk") ~= nil
		or string.find(name, "Mark") ~= nil
	then
		return false, false
	end

	if
		p.Material == Enum.Material.Asphalt
		or role == "StreetAsphalt"
		or role == "StreetParkingAsphalt"
		or name == "RoadAsphalt"
		or name == "ParkingLotAsphalt"
		or name == "EdgeParkingAsphalt"
		or name == "CadastralAsphalt"
		or string.find(name, "Asphalt") ~= nil
	then
		return true, true
	end

	if
		role == "SidewalkPaving"
		or role == "SidewalkBand"
		or role == "StreetSidewalk200"
		or p.Material == Enum.Material.Pavement
	then
		return true, false
	end

	return false, false
end

local function applySurfaceWetness(p: BasePart, isAsphalt: boolean)
	if not p.Parent then
		return
	end
	local orig = savedSurfaces[p]
	if not orig then
		orig = {
			color = p.Color,
			reflectance = p.Reflectance,
			material = p.Material,
			materialVariant = p.MaterialVariant,
			isAsphalt = isAsphalt,
		}
		savedSurfaces[p] = orig
	end
	if isAsphalt then
		p.Color = Color3.new(orig.color.R * 0.56, orig.color.G * 0.58, orig.color.B * 0.65)
		p.Reflectance = math.min(0.45, orig.reflectance + 0.22)
	else
		p.Color = Color3.new(orig.color.R * 0.74, orig.color.G * 0.76, orig.color.B * 0.80)
		p.Reflectance = math.min(0.30, orig.reflectance + 0.14)
	end
end

local function applyAllWetSurfaces()
	for i = #wettableList, 1, -1 do
		local entry = wettableList[i]
		if not entry.part.Parent then
			wettableSet[entry.part] = nil
			savedSurfaces[entry.part] = nil
			table.remove(wettableList, i)
		else
			applySurfaceWetness(entry.part, entry.isAsphalt)
		end
	end
end

local function restoreAllWetSurfaces()
	local restored = 0
	for p, orig in savedSurfaces do
		if p.Parent then
			p.Color = orig.color
			p.Reflectance = orig.reflectance
			p.Material = orig.material
			p.MaterialVariant = orig.materialVariant
			restored += 1
		end
	end
	table.clear(savedSurfaces)
	restoredCount += restored
end

local function scanDistrictSurfaces(district: Instance)
	for i, inst in district:GetDescendants() do
		if not started then
			return
		end
		if inst:IsA("BasePart") and not wettableSet[inst] then
			local ok, isAsphalt = classifyWettable(inst)
			if ok then
				wettableSet[inst] = true
				table.insert(wettableList, { part = inst, isAsphalt = isAsphalt })
				if isRaining then
					applySurfaceWetness(inst, isAsphalt)
				end
			end
		end
		if i % 8000 == 0 then
			task.wait()
		end
	end
end

local function hideAllPuddles()
	activePuddles = 0
	for _, p in puddles do
		p.Transparency = 1
		p.CFrame = PARK_CF
	end
	lastPuddleAnchor = Vector3.new(1e9, 0, 1e9)
end

-- 카메라 주변 도로 아스팔트 위에 14개 풀링 광택 물웅덩이를 배치(이동 > 10m 시에만 재샘플).
local function refreshPuddles(centerPos: Vector3)
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if not district then
		hideAllPuddles()
		return
	end
	puddleRay.FilterDescendantsInstances = { district }

	local placed = 0
	local cellX = math.floor(centerPos.X / (8 * SPM))
	local cellZ = math.floor(centerPos.Z / (8 * SPM))
	local baseX = cellX * 8 * SPM
	local baseZ = cellZ * 8 * SPM

	for i = 1, #puddles do
		local puddle = puddles[i]
		local ang = (i * 2.399963) + (cellX * 0.37 + cellZ * 0.53)
		local radM = 5.5 + ((i * 7) % 11) * 3.1
		local ox = baseX + math.cos(ang) * radM * SPM
		local oz = baseZ + math.sin(ang) * radM * SPM
		-- 나무 수관 아래(1.6m)에서 도로 아스팔트를 향해 레이캐스트(항공 시점에서도 노면 탐지 보장)
		local hit = workspace:Raycast(
			Vector3.new(ox, 1.6 * SPM, oz),
			Vector3.new(0, -3.2 * SPM, 0),
			puddleRay
		)
		if hit and hit.Instance:IsA("BasePart") then
			local ok, isAsphalt = classifyWettable(hit.Instance)
			if ok and isAsphalt then
				local diamM = 2.0 + ((i * 13) % 7) * 0.42
				puddle.Size = Vector3.new(0.04, diamM * SPM, diamM * SPM)
				puddle.CFrame = CFrame.new(hit.Position.X, hit.Position.Y + 0.035, hit.Position.Z)
					* CFrame.Angles(0, 0, math.pi * 0.5)
				puddle.Transparency = 0.50
				placed += 1
				continue
			end
		end
		puddle.Transparency = 1
		puddle.CFrame = PARK_CF
	end

	activePuddles = placed
	lastPuddleAnchor = centerPos
end

local function updateEmitterRates()
	local lim = Quality.limits()
	local allow = isRaining and not indoorSuppressed
	local streakRate = if lim.tier == "high" then 210 elseif lim.tier == "mid" then 140 else 80
	local splashRate = if lim.tier == "high" then 90 elseif lim.tier == "mid" then 52 else 24
	local mistRate = if lim.tier == "high" then 14 elseif lim.tier == "mid" then 8 else 0

	if streakEmitter then
		streakEmitter.Rate = streakRate
		streakEmitter.Enabled = allow
	end
	if mistEmitter then
		mistEmitter.Rate = mistRate
		mistEmitter.Enabled = allow and mistRate > 0
	end
	if splashEmitter then
		splashEmitter.Rate = splashRate
		splashEmitter.Enabled = allow
	end
end

local function applyOvercastLighting(alpha: number)
	local cc = rainCC
	if cc then
		cc.Enabled = alpha > 0.01
		cc.Saturation = -0.18 * alpha
		cc.Brightness = -0.04 * alpha
		cc.Contrast = 0.06 * alpha
		cc.TintColor = Color3.new(1, 1, 1):Lerp(RAIN_TINT, alpha)
	end
	if alpha <= 0.01 then
		return
	end

	local clock = Lighting.ClockTime % 24
	local isNight = clock >= 19.0 or clock < 5.6
	local p = cachedPreset
	if not p or math.abs(clock - cachedPresetClock) > 0.005 then
		cachedPresetClock = clock
		p = Presets.presetAt(clock)
		cachedPreset = p
	end
	local preset = p :: Presets.Preset

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		local targetDensity = math.max(preset.atmosphereDensity, 0.34)
		local targetHaze = math.max(preset.atmosphereHaze, 2.75)
		local targetColor = if isNight then OVERCAST_ATMO_NIGHT else OVERCAST_ATMO_DAY
		atmo.Density = preset.atmosphereDensity + (targetDensity - preset.atmosphereDensity) * alpha
		atmo.Haze = preset.atmosphereHaze + (targetHaze - preset.atmosphereHaze) * alpha
		atmo.Color = preset.atmosphereColor:Lerp(targetColor, alpha * 0.65)
	end

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if clouds then
			clouds.Enabled = true
			local targetCloudCol = if isNight then OVERCAST_CLOUD_NIGHT else OVERCAST_CLOUD_DAY
			clouds.Cover = preset.cloudCover + (0.88 - preset.cloudCover) * alpha
			clouds.Density = preset.cloudDensity + (0.74 - preset.cloudDensity) * alpha
			clouds.Color = preset.cloudColor:Lerp(targetCloudCol, alpha * 0.85)
		end
	end

	local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if sunRays then
		sunRays.Intensity = preset.sunRaysIntensity * (1 - alpha)
	end

	local lim = Quality.limits()
	Lighting.EnvironmentSpecularScale = (preset.envSpecular + (0.96 - preset.envSpecular) * alpha)
		* lim.envSpecularScale
end

local function checkPlayerIndoor(): boolean
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local head = char and char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return false
	end
	indoorRay.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(head.Position, Vector3.new(0, 42, 0), indoorRay)
	local dist = if hit then (hit.Position - head.Position).Magnitude else nil
	return Bounds.verdict(head.Position, dist).indoor
end

local function syncWeatherMode()
	local nextWeather = resolveWeather()
	if nextWeather == activeWeather then
		return
	end
	activeWeather = nextWeather
	isRaining = nextWeather == "rain"

	if isRaining then
		rainAlpha = math.max(rainAlpha, 0.45)
		applyAllWetSurfaces()
		updateEmitterRates()
		applyOvercastLighting(rainAlpha)
		local cam = workspace.CurrentCamera
		if cam then
			refreshPuddles(cam.CFrame.Position)
		end
	else
		rainAlpha = 0
		updateEmitterRates()
		hideAllPuddles()
		restoreAllWetSurfaces()
		pcall(Presets.apply, Lighting.ClockTime)
		if rainCC then
			rainCC.Enabled = false
		end
	end
end

function RainWeather.getWeather(): string
	return activeWeather
end

function RainWeather.isRaining(): boolean
	return isRaining
end

function RainWeather.rainAlpha(): number
	return rainAlpha
end

function RainWeather.setWeather(mode: "clear" | "rain")
	workspace:SetAttribute("WeatherPreset", mode)
end

function RainWeather.stats(): Stats
	local wetCount = 0
	for _ in savedSurfaces do
		wetCount += 1
	end
	return {
		weather = activeWeather,
		isRaining = isRaining,
		rainAlpha = math.floor(rainAlpha * 1000 + 0.5) / 1000,
		wetSurfaceCount = wetCount,
		wettableCached = #wettableList,
		restoredCount = restoredCount,
		activePuddles = activePuddles,
		indoorSuppressed = indoorSuppressed,
		emittersEnabled = streakEmitter ~= nil and streakEmitter.Enabled,
	}
end

local function makeHiddenCarrier(parent: Instance, name: string, sizeM: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = sizeM * SPM
	p.CFrame = PARK_CF
	p.Parent = parent
	return p
end

function RainWeather.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	Quality.startMonitor()

	local folder = Instance.new("Folder")
	folder.Name = "RainWeatherLocal"
	folder.Parent = workspace
	rootFolder = folder

	-- 1) 카메라 상공 빗줄기 + 안개
	local skyBox = makeHiddenCarrier(folder, "RainSkyBox", Vector3.new(40, 0.5, 40))
	rainSkyPart = skyBox

	local streaks = Instance.new("ParticleEmitter")
	streaks.Name = "RainStreaks"
	streaks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
	streaks.Squash = NumberSequence.new(2.8)
	streaks.Rate = 210
	streaks.Lifetime = NumberRange.new(0.5, 0.72)
	streaks.Speed = NumberRange.new(38, 48)
	streaks.SpreadAngle = Vector2.new(3, 3)
	streaks.Acceleration = Vector3.new(-6, -95, -4)
	streaks.Size = NumberSequence.new(0.15)
	streaks.Color = ColorSequence.new(Color3.fromRGB(206, 224, 242))
	streaks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.25, 0.36),
		NumberSequenceKeypoint.new(1, 0.88),
	})
	streaks.EmissionDirection = Enum.NormalId.Bottom
	streaks.LightInfluence = 0.7
	streaks.WindAffectsDrag = true
	streaks.Drag = 0.15
	streaks.Enabled = false
	streaks.Parent = skyBox
	streakEmitter = streaks

	local mist = Instance.new("ParticleEmitter")
	mist.Name = "RainMist"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Rate = 14
	mist.Lifetime = NumberRange.new(2.5, 4.0)
	mist.Speed = NumberRange.new(1.0, 2.5)
	mist.SpreadAngle = Vector2.new(40, 40)
	mist.Acceleration = Vector3.new(-3, -4, -2)
	mist.Size = NumberSequence.new(5.5)
	mist.Color = ColorSequence.new(Color3.fromRGB(210, 220, 232))
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.92),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.EmissionDirection = Enum.NormalId.Bottom
	mist.LightInfluence = 0.8
	mist.Enabled = false
	mist.Parent = skyBox
	mistEmitter = mist

	-- 2) 지면 빗방울 물보라
	local splashPad = makeHiddenCarrier(folder, "RainSplashPad", Vector3.new(26, 0.2, 26))
	rainSplashPart = splashPad

	local splashes = Instance.new("ParticleEmitter")
	splashes.Name = "GroundSplashes"
	splashes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	splashes.Rate = 90
	splashes.Lifetime = NumberRange.new(0.14, 0.24)
	splashes.Speed = NumberRange.new(1.6, 3.4)
	splashes.SpreadAngle = Vector2.new(55, 55)
	splashes.Acceleration = Vector3.new(0, -26, 0)
	splashes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.06),
		NumberSequenceKeypoint.new(0.45, 0.22),
		NumberSequenceKeypoint.new(1, 0.02),
	})
	splashes.Color = ColorSequence.new(Color3.fromRGB(218, 232, 246))
	splashes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	splashes.EmissionDirection = Enum.NormalId.Top
	splashes.LightInfluence = 0.75
	splashes.Enabled = false
	splashes.Parent = splashPad
	splashEmitter = splashes

	-- 3) 도로 위 풀링 광택 물웅덩이 14개 (SmoothPlastic Reflectance, 파티클 가림 없음)
	local puddleFolder = Instance.new("Folder")
	puddleFolder.Name = "WetPuddles"
	puddleFolder.Parent = folder
	for i = 1, PUDDLE_POOL_SIZE do
		local p = Instance.new("Part")
		p.Name = string.format("RoadPuddle_%02d", i)
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Reflectance = 0.64
		p.Color = Color3.fromRGB(28, 36, 48)
		p.Transparency = 1
		p.Size = Vector3.new(0.04, 10, 10)
		p.CFrame = PARK_CF
		p.Parent = puddleFolder
		table.insert(puddles, p)
	end

	-- 4) 전용 클라이언트 흐린 하늘 색보정(서버 RoColorCorrection 과 충돌 없음)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "RoRainColorCorrection"
	cc.Enabled = false
	cc.Parent = Lighting
	rainCC = cc

	-- 지구 도로/보도 비동기 스캔
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if district then
		task.spawn(scanDistrictSurfaces, district)
	end
	table.insert(
		connections,
		workspace.ChildAdded:Connect(function(child: Instance)
			if child.Name == Config.DistrictFolderName then
				task.spawn(scanDistrictSurfaces, child)
			end
		end)
	)

	-- 이벤트 기반 WeatherPreset / WeatherOverride 감지
	table.insert(
		connections,
		workspace:GetAttributeChangedSignal("WeatherPreset"):Connect(syncWeatherMode)
	)
	table.insert(
		connections,
		workspace:GetAttributeChangedSignal("WeatherOverride"):Connect(syncWeatherMode)
	)
	unsubQuality = Quality.onChanged(function()
		updateEmitterRates()
	end)

	syncWeatherMode()

	table.insert(
		connections,
		RunService.PreRender:Connect(function(dt: number)
			if not isRaining and rainAlpha <= 0 then
				return
			end
			local now = os.clock()
			local targetAlpha = if isRaining then 1 else 0
			rainAlpha += (targetAlpha - rainAlpha) * math.min(1, dt * 4.5)
			if not isRaining and rainAlpha < 0.01 then
				rainAlpha = 0
				return
			end

			local cam = workspace.CurrentCamera
			if cam then
				local camPos = cam.CFrame.Position
				local look = cam.CFrame.LookVector
				local fwdX = camPos.X + look.X * 6 * SPM
				local fwdZ = camPos.Z + look.Z * 6 * SPM
				if rainSkyPart then
					rainSkyPart.CFrame = CFrame.new(fwdX, camPos.Y + 15 * SPM, fwdZ)
				end
				if rainSplashPart then
					rainSplashPart.CFrame = CFrame.new(fwdX, 0.24 * SPM, fwdZ)
				end
				if now - lastPuddleRefresh >= 0.4 then
					local dx = camPos.X - lastPuddleAnchor.X
					local dz = camPos.Z - lastPuddleAnchor.Z
					if dx * dx + dz * dz > (10 * SPM) * (10 * SPM) then
						lastPuddleRefresh = now
						refreshPuddles(camPos)
					end
				end
			end

			if now - lastIndoorCheck >= 0.25 then
				lastIndoorCheck = now
				local nextIndoor = checkPlayerIndoor()
				if nextIndoor ~= indoorSuppressed then
					indoorSuppressed = nextIndoor
					updateEmitterRates()
				end
			end

			-- 서버 DayCycle(0.2s) 복제보다 매 렌더 프레임 직전에 흐린 하늘·반사광을 덮어 5Hz 깜빡임 원천 차단
			if rainAlpha > 0.01 then
				applyOvercastLighting(rainAlpha)
			end
		end)
	)
end

function RainWeather.stop()
	if not started then
		return
	end
	started = false
	isRaining = false
	activeWeather = "clear"
	rainAlpha = 0
	indoorSuppressed = false
	cachedPresetClock = -1e9
	cachedPreset = nil

	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	if unsubQuality then
		unsubQuality()
		unsubQuality = nil
	end

	hideAllPuddles()
	restoreAllWetSurfaces()
	table.clear(wettableList)
	table.clear(wettableSet)
	table.clear(puddles)

	if rainCC then
		rainCC.Enabled = false
		rainCC:Destroy()
		rainCC = nil
	end
	if rootFolder then
		rootFolder:Destroy()
		rootFolder = nil
	end
	rainSkyPart, rainSplashPart = nil, nil
	streakEmitter, mistEmitter, splashEmitter = nil, nil, nil
	pcall(Presets.apply, Lighting.ClockTime)
end

return RainWeather
