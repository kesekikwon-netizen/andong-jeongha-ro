--!strict
-- 밤 조명(클라이언트 + Studio 미리보기). 클라이언트 진입점이 NightLights.start() 를 부른다.
--
-- Night Pass 4 (road_check_2150b 4fae1de 회색 아스팔트 실측 보정 반영):
--   1. 모든 가로등·전주 보안등(NIGHT_LIGHT_TAG / NIGHT_LENS_TAG)에 회색 도로 위에서
--      과노출 없이 따뜻한 빛 풀을 만드는 LED 배광(SpotLight Range=54 Angle=152 Brightness=1.65..1.95
--      + 2.4m 하방 Attachment PointLight Range=46 Brightness=0.68..0.78)을 부여한다.
--   2. 모든 광원(가로등 풀 + 상가 보도 누광 + 야간 상가 숨결 미세효과)은 카메라 거리와
--      Quality 예산에 따라 동적으로 켜고 꺼 프레임 예산을 지킨다.
--   3. 1층 상가 쇼윈도 유리창(차량/보행자 파트 엄격 제외)이 밤에 따뜻한 호박빛 실내등으로 살아나고
--      보도에 절제된 누광(Range=30, Brightness=0.68)을 비춰 흰벽 클리핑을 방지한다.
--   4. 위층 창문은 Bloom 임계값(1.45) 이하의 차분한 실내 커튼 톤으로 눈부신 네온 블록을 제거한다.
--   5. 야간 간판은 눈부심 없이 또렷하게 읽히도록 조절하며, NightLights.stop() 정리 경로를 제공한다.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local DayCycle = require(script.Parent.DayCycle)
local Geometry = require(script.Parent.Build.Geometry)
local Presets = require(script.Parent.Lighting.Presets)
local Quality = require(script.Parent.Lighting.Quality)
local Vehicles = require(script.Parent.Build.Streetscape.Vehicles)
local SIGN_TAG = "SignSurfaceFixed" -- SignSurface.TAG (순환 require 회피)
local NIGHT_SIGN_TAG = "NightSign" -- Dress.luau 상가 간판(LandmarkSign / LandmarkBlade)

local NightLights = {}

local SPM = Config.StudsPerMeter
local PEAK_LIT_PERCENT = 40
local WINDOW_MIN_Y = 3.5 -- m, 1층 상가 유리 제외, 2층 이상 세대 창만
local SHOP_GLASS_MIN_Y = 0.45 -- m
local SHOP_GLASS_MAX_Y = 3.55 -- m
local SCENE1_X_MIN = 35
local SCENE1_X_MAX = 200
local SCENE1_Z_MIN = -130
local SCENE1_Z_MAX = 130
local SCENE1_CX = 118
local SCENE1_CZ = 8
local FADE_BAND_M = 18.0 -- 거리 경계 부드러운 페이드 대역(팝핑 방지)
local FADE_RATE = 4.5 -- 1/s, 시간축 부드러운 밝기 전환 속도

-- 위층 실내등 색(Bloom Threshold=1.45 미만으로 절제해 눈부신 네온 블록 방지)
local WINDOW_GLOW: { Color3 } = {
	Color3.fromRGB(142, 114, 78),
	Color3.fromRGB(152, 130, 96),
	Color3.fromRGB(130, 138, 150),
	Color3.fromRGB(138, 108, 72),
	Color3.fromRGB(148, 140, 126),
}

-- 한국 가로등 LED 색(대로 강관등: 중립 백색 4000K, 전주 보안등: 따뜻한 백색 3200K)
local LAMP_WARM = Color3.fromRGB(255, 232, 194)
local LAMP_NEUTRAL = Color3.fromRGB(246, 248, 255)

-- 1층 상가 쇼윈도 보도 누광 색(전구색·카페·편의점 주백색 혼합)
local SHOP_SPILL_COLORS: { Color3 } = {
	Color3.fromRGB(255, 224, 174),
	Color3.fromRGB(250, 242, 226),
	Color3.fromRGB(255, 212, 158),
	Color3.fromRGB(242, 246, 255),
}

-- 1층 상가 유리 야간 실내 발광 톤(따뜻한 호박/전구색, 0% 클리핑·냉백 평면 방지)
local SHOP_GLASS_GLOW: { Color3 } = {
	Color3.fromRGB(156, 118, 74),
	Color3.fromRGB(148, 124, 86),
	Color3.fromRGB(144, 110, 76),
	Color3.fromRGB(140, 130, 112),
}

type SavedWindow = {
	color: Color3,
	material: Enum.Material,
	transparency: number,
	glow: Color3,
	onHour: number,
	offHour: number,
	isLit: boolean,
}

type StreetLampRec = {
	spot: Light,
	lens: BasePart,
	posM: Vector3,
	color: Color3,
	isSteelLamp: boolean,
	inScene1: boolean,
	poolAttach: Attachment?,
	poolLight: PointLight?,
	active: boolean,
	fadeAlpha: number,
	targetFade: number,
	sortDist2: number,
}

type ShopSpill = {
	part: BasePart,
	posM: Vector3,
	outwardStuds: Vector3,
	attach: Attachment?,
	light: PointLight?,
	breath: ParticleEmitter?,
	color: Color3,
	glassGlow: Color3,
	origColor: Color3,
	origMaterial: Enum.Material,
	origTransparency: number,
	litGlass: boolean,
	inScene1: boolean,
	closeHour: number, -- 22.0..24.5 또는 24시간 편의점(30)
	fadeAlpha: number,
	targetFade: number,
	sortDist2: number,
}

local lampsOn = false
local signStrength = 0
local currentClock = 15.0
local windows: { [BasePart]: SavedWindow } = {}
local streetLamps: { [Light]: StreetLampRec } = {}
local shopSpills: { [BasePart]: ShopSpill } = {}
local shopCellUsed: { [number]: boolean } = {}
local activeLampCount = 0
local activeSpillCount = 0
local activeBreathCount = 0
local lampSortScratch: { StreetLampRec } = {}
local spillSortScratch: { ShopSpill } = {}

local started = false
local conns: { RBXScriptConnection } = {}
local unsubQuality: (() -> ())? = nil
local previewExtraFolder: Folder? = nil

local function hash(p: BasePart): number
	local v = p.Position
	local h = math.floor(v.X * 7.31 + v.Y * 13.7 + v.Z * 3.17)
	return (h * 1103515245 + 12345) % 2147483648
end

local function inScene1Pos(posM: Vector3): boolean
	return posM.X >= SCENE1_X_MIN
		and posM.X <= SCENE1_X_MAX
		and posM.Z >= SCENE1_Z_MIN
		and posM.Z <= SCENE1_Z_MAX
end

local function cameraPosM(): Vector3?
	local cam = workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position / SPM
	end
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position / SPM
	end
	return nil
end

local function isWindowLitAt(saved: SavedWindow, clock: number, forceOn: boolean?): boolean
	if forceOn ~= nil then
		return forceOn
	end
	local c = clock % 24
	if c < DayCycle.NIGHT_OFF then
		c += 24
	end
	return c >= saved.onHour and c < saved.offHour
end

local function setWindow(p: BasePart, saved: SavedWindow, on: boolean)
	if saved.isLit == on then
		return
	end
	saved.isLit = on
	if on then
		p.Material = Enum.Material.Neon
		p.Color = saved.glow
		p.Transparency = 0
		if p:IsA("PartOperation") then
			p.UsePartColor = true -- 여러 색을 합친 아파트 유리(FlatModules)도 방 불빛 한 색으로 켠다
		end
	else
		if p:IsA("PartOperation") then
			p.UsePartColor = false
		end
		p.Material = saved.material
		p.Color = saved.color
		p.Transparency = saved.transparency
	end
end

local function startsWith(s: string, prefix: string): boolean
	return string.sub(s, 1, #prefix) == prefix
end

-- 차량·이륜차·보행자 파트(주차 차량 유리 CarGlass / ParkedCarMesh 등)를 건물 창문·쇼윈도 후보에서 완전 배제한다.
local function isVehicleOrPedPart(d: BasePart): boolean
	local role = d:GetAttribute("Role")
	if type(role) == "string" then
		if
			role == "CarGlass"
			or role == "ParkedCarMesh"
			or role == "ParkedCar"
			or role == "ParkedScooter"
			or role == "Pedestrian"
			or startsWith(role, "Car")
			or startsWith(role, "Scooter")
		then
			return true
		end
	end
	if
		startsWith(d.Name, "CurbCar_")
		or startsWith(d.Name, "ParkedCar_")
		or startsWith(d.Name, "Car_")
	then
		return true
	end
	local cur: Instance? = d.Parent
	while cur and cur ~= workspace do
		local n = cur.Name
		if
			n == "CurbParkedVehicles"
			or n == "TrafficLocal"
			or n == "PeopleLocal"
			or startsWith(n, "CurbCar_")
			or startsWith(n, "ParkedCar_")
			or startsWith(n, "Car_")
		then
			return true
		end
		local aRole = cur:GetAttribute("Role")
		if aRole == "ParkedCar" or aRole == "ParkedScooter" or aRole == "Pedestrian" then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function considerWindow(d: BasePart)
	if windows[d] then
		return
	end
	if isVehicleOrPedPart(d) then
		return
	end
	if
		d.Material ~= Enum.Material.Glass
		or d.Transparency > 0.3
		or d.CanCollide
		or d.Position.Y < WINDOW_MIN_Y * SPM
	then
		return
	end
	local h = hash(d)
	if (h // 7) % 100 >= PEAK_LIT_PERCENT then
		return
	end
	local onJitter = ((h // 19) % 140) / 100
	local lateNightStay = ((h // 31) % 100) < 42
	local offHour = if lateNightStay
		then 24 + DayCycle.NIGHT_OFF
		else 22.3 + ((h // 53) % 240) / 100
	local saved: SavedWindow = {
		color = d.Color,
		material = d.Material,
		transparency = d.Transparency,
		glow = WINDOW_GLOW[(h // 701) % #WINDOW_GLOW + 1],
		onHour = 17.75 + onJitter,
		offHour = offHour,
		isLit = false,
	}
	windows[d] = saved
	if isWindowLitAt(saved, currentClock, nil) then
		setWindow(d, saved, true)
	end
end

-- 1층 상가 쇼윈도 후보 수집(4.5m 격자로 중복 제거해 상가마다 균일한 보도 누광 배치)
-- 주의: 주차 차량(CurbParkedVehicles / CarGlass / ParkedCarMesh 등) 및 보행자는 절대 대상에 포함하지 않는다.
local function considerShopGlass(d: BasePart)
	if shopSpills[d] then
		return
	end
	if isVehicleOrPedPart(d) then
		return
	end
	if d.Transparency >= 0.9 then
		return
	end
	local isGlassMat = d.Material == Enum.Material.Glass
	local isSmoothMat = d.Material == Enum.Material.SmoothPlastic
	if not isGlassMat and not isSmoothMat then
		return
	end
	local yM = d.Position.Y / SPM
	if yM < SHOP_GLASS_MIN_Y or yM > SHOP_GLASS_MAX_Y then
		return
	end
	local maxSpanM = math.max(d.Size.X, d.Size.Z) / SPM
	if maxSpanM < 0.95 then
		return
	end
	local nameLower = string.lower(d.Name)
	-- 비유리 트림·충돌벽·시트지·프레임 제외(StorefrontCollider, WindowPrivacyFilm, EntranceDoorFrame 등)
	if
		string.find(nameLower, "collider") ~= nil
		or string.find(nameLower, "frame") ~= nil
		or string.find(nameLower, "mullion") ~= nil
		or string.find(nameLower, "kickplate") ~= nil
		or string.find(nameLower, "transom") ~= nil
		or string.find(nameLower, "sill") ~= nil
		or string.find(nameLower, "privacy") ~= nil
		or string.find(nameLower, "film") ~= nil
		or string.find(nameLower, "shutter") ~= nil
		or string.find(nameLower, "awning") ~= nil
		or string.find(nameLower, "sign") ~= nil
		or string.find(nameLower, "rail") ~= nil
		or string.find(nameLower, "handle") ~= nil
	then
		return
	end
	local isNamedShopGlass = string.find(nameLower, "storefront") ~= nil
		or string.find(nameLower, "shopglass") ~= nil
		or string.find(nameLower, "window") ~= nil
	local isStorefront: boolean
	if isGlassMat then
		isStorefront = isNamedShopGlass
			or string.find(nameLower, "shop") ~= nil
			or string.find(nameLower, "glass") ~= nil
			or string.find(nameLower, "door") ~= nil
			or d.Transparency >= 0.2
	else
		-- SmoothPlastic 은 얇은 쇼윈도·창유리 판넬만 허용(두꺼운 벽체/구조물 제외)
		local minThickM = math.min(d.Size.X, d.Size.Z) / SPM
		isStorefront = isNamedShopGlass and minThickM <= 0.45
	end
	if not isStorefront then
		return
	end

	local posM = d.Position / SPM
	local gx = math.floor(posM.X / 4.5)
	local gz = math.floor(posM.Z / 4.5)
	local cellKey = gx * 8192 + gz
	if shopCellUsed[cellKey] then
		return
	end
	shopCellUsed[cellKey] = true

	-- 유리판의 얇은 축 방향을 도로/보도 쪽 오프셋으로 사용(벽에 가려지지 않게 보도 쪽 1.5m 이동)
	local outwardLocal: Vector3
	if d.Size.X <= d.Size.Z then
		outwardLocal = Vector3.new(if posM.X > 116 then -5.2 else 5.2, -1.2, 0)
	else
		outwardLocal = Vector3.new(0, -1.2, if posM.Z > 15 then -5.2 else 5.2)
	end

	local h = hash(d)
	local alwaysOpen = (h % 5) == 0
	local closeHour = if alwaysOpen then 24 + DayCycle.NIGHT_OFF else 22.8 + ((h // 17) % 16) * 0.1
	shopSpills[d] = {
		part = d,
		posM = posM,
		outwardStuds = outwardLocal,
		attach = nil,
		light = nil,
		breath = nil,
		color = SHOP_SPILL_COLORS[(h // 97) % #SHOP_SPILL_COLORS + 1],
		glassGlow = SHOP_GLASS_GLOW[(h // 131) % #SHOP_GLASS_GLOW + 1],
		origColor = d.Color,
		origMaterial = d.Material,
		origTransparency = d.Transparency,
		litGlass = false,
		inScene1 = inScene1Pos(posM),
		closeHour = closeHour,
		fadeAlpha = 0,
		targetFade = 0,
		sortDist2 = 0,
	}
end

local function isVehicleHeadLamp(inst: Instance): boolean
	local p = inst.Parent
	return p ~= nil and p.Name == "HeadLamp"
end

local function registerStreetLamp(inst: Instance)
	if not inst:IsA("Light") then
		return
	end
	if isVehicleHeadLamp(inst) then
		inst.Enabled = lampsOn
		return
	end
	if streetLamps[inst] then
		return
	end
	local lens = inst.Parent
	if not lens or not lens:IsA("BasePart") then
		inst.Enabled = lampsOn
		return
	end
	local nameLower = string.lower(lens.Name)
	local isSteel = string.find(nameLower, "lamplens") ~= nil
		and string.find(nameLower, "pole") == nil
	local posM = lens.Position / SPM
	local h = hash(lens)
	local color = if isSteel
		then (if h % 3 == 0 then LAMP_WARM else LAMP_NEUTRAL)
		else (if h % 4 == 0 then LAMP_NEUTRAL else LAMP_WARM)

	-- 모든 가로등·보안등 SpotLight 를 회색 아스팔트 위 따뜻한 중첩 LED 풀로 조정(흰벽 클리핑 방지)
	if inst:IsA("SpotLight") then
		inst.Face = Enum.NormalId.Bottom
		inst.Angle = 152
		inst.Range = 54
		inst.Brightness = if isSteel then 1.95 else 1.65
		inst.Color = color
		inst.Shadows = false
	end

	streetLamps[inst] = {
		spot = inst,
		lens = lens,
		posM = posM,
		color = color,
		isSteelLamp = isSteel,
		inScene1 = inScene1Pos(posM),
		poolAttach = nil,
		poolLight = nil,
		active = false,
		fadeAlpha = 0,
		targetFade = 0,
		sortDist2 = 0,
	}
end

local function consider(d: Instance)
	if not d:IsA("BasePart") then
		return
	end
	considerWindow(d)
	considerShopGlass(d)
end

local function setLens(inst: Instance)
	if inst:IsA("BasePart") then
		inst.Material = if lampsOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end

-- 간판 글자·판 발광: 눈부심 없이 야간에 또렷하게 읽히도록 LightInfluence → 0.14, Brightness → 1.32.
-- Dress.luau 랜드마크 간판은 낮에는 NightBoard 배경을 투명(1)으로 두어 자연광 질감을 유지하고,
-- 밤에는 배경을 채워(0.08) 상가 간판판이 역광 아크릴처럼 켜지게 한다.
local function setSign(board: Instance)
	local isLandmark = CollectionService:HasTag(board, NIGHT_SIGN_TAG)
	local dayInfl = if isLandmark then 0.75 else 1
	local infl = dayInfl - (dayInfl - 0.14) * signStrength
	local bright = 1 + 0.32 * signStrength
	local hasBoard = board:GetAttribute("NightBoard") == true
	local boardTrans = 1 - 0.92 * signStrength
	for _, g in board:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.LightInfluence = infl
			g.Brightness = bright
			if hasBoard then
				local nb = g:FindFirstChild("NightBoard")
				if nb and nb:IsA("Frame") then
					nb.BackgroundTransparency = boardTrans
				end
			end
		end
	end
end

local function ensureLampPool(rec: StreetLampRec): PointLight?
	if rec.poolLight and rec.poolLight.Parent then
		return rec.poolLight
	end
	if not rec.lens.Parent then
		return nil
	end
	-- 등기구에서 2.4m(-8.5 stud) 아래 가상 풀 광원: 7~8m 높이 감쇠를 보완해 아스팔트·보도·얼굴을 고르게 비춘다.
	local att = rec.lens:FindFirstChild("RoLampPoolAttach")
	if not (att and att:IsA("Attachment")) then
		local a = Instance.new("Attachment")
		a.Name = "RoLampPoolAttach"
		a.Position = Vector3.new(0, -8.5, 0)
		a.Parent = rec.lens
		att = a
	end
	local pl = att:FindFirstChild("RoLampRoadPool")
	if not (pl and pl:IsA("PointLight")) then
		local l = Instance.new("PointLight")
		l.Name = "RoLampRoadPool"
		l.Shadows = false
		l.Range = 46
		l.Color = rec.color
		l.Brightness = 0
		l.Enabled = false
		l.Parent = att
		pl = l
	else
		pl.Range = 46
	end
	rec.poolAttach = att :: Attachment
	rec.poolLight = pl :: PointLight
	return rec.poolLight
end

local function applyLampBrightness(rec: StreetLampRec, alpha: number)
	if alpha <= 0.012 then
		rec.active = false
		rec.spot.Enabled = false
		if rec.poolLight then
			rec.poolLight.Enabled = false
		end
		return
	end
	rec.active = true
	rec.spot.Enabled = true
	if rec.spot:IsA("SpotLight") then
		local baseB = if rec.isSteelLamp then 1.95 else 1.65
		rec.spot.Brightness = baseB * alpha
	end
	local pool = ensureLampPool(rec)
	if pool then
		pool.Enabled = true
		pool.Brightness = (if rec.isSteelLamp then 0.78 else 0.68) * alpha
	end
end

-- 가로등 풀 거리 스위치(verdict_life_6: 플레이·미리보기 동일 예산, 가까운 등 우선 + 부드러운 페이드로 팝핑 제거)
local function updateStreetLamps(strength: number, previewMode: boolean)
	local lim = Quality.limits()
	local maxLamps = lim.maxActiveLamps
	local maxDist = lim.lampLightDistM
	local maxDist2 = maxDist * maxDist
	local camM = if previewMode then nil else cameraPosM()

	table.clear(lampSortScratch)
	for spot, rec in streetLamps do
		if not spot.Parent or not rec.lens.Parent then
			if rec.poolAttach then
				rec.poolAttach:Destroy()
			end
			streetLamps[spot] = nil
		else
			if previewMode then
				local dx = rec.posM.X - SCENE1_CX
				local dz = rec.posM.Z - SCENE1_CZ
				rec.sortDist2 = if rec.inScene1 then dx * dx + dz * dz else 1e9 + dx * dx + dz * dz
			elseif camM then
				local dx = rec.posM.X - camM.X
				local dz = rec.posM.Z - camM.Z
				rec.sortDist2 = dx * dx + dz * dz
			else
				local dx = rec.posM.X - SCENE1_CX
				local dz = rec.posM.Z - SCENE1_CZ
				rec.sortDist2 = dx * dx + dz * dz
			end
			table.insert(lampSortScratch, rec)
		end
	end

	table.sort(lampSortScratch, function(a, b)
		return a.sortDist2 < b.sortDist2
	end)

	local kept = 0
	for _, rec in lampSortScratch do
		local inRange = if previewMode
			then rec.inScene1
			else (camM == nil or rec.sortDist2 <= maxDist2)
		local allow = lampsOn and strength > 0.04 and inRange and kept < maxLamps
		if allow then
			kept += 1
			local distFade = 1
			if not previewMode and camM then
				local distM = math.sqrt(rec.sortDist2)
				distFade = math.clamp((maxDist - distM) / FADE_BAND_M, 0, 1)
			end
			rec.targetFade = math.max(0.25, strength) * distFade
		else
			rec.targetFade = 0
		end
		if previewMode then
			rec.fadeAlpha = rec.targetFade
			applyLampBrightness(rec, rec.fadeAlpha)
		end
	end
	activeLampCount = kept

	-- 차량 전조등(HeadLamp)도 밤/낮 전환 동기화
	for _, l in CollectionService:GetTagged(Geometry.NIGHT_LIGHT_TAG) do
		if l:IsA("Light") and isVehicleHeadLamp(l) then
			l.Enabled = lampsOn
		end
	end
end

-- 학교 정문·강남1길 야간 교차로/정문 보행자 가시성 보조 풀(Edit 미리보기·야간 공백 구간 보강)
local function updateGateFillPools(strength: boolean | number)
	local s = if type(strength) == "number" then strength else (if strength then 1 else 0)
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if not district then
		return
	end
	if s <= 0.04 or not lampsOn then
		if previewExtraFolder and previewExtraFolder.Parent then
			for _, d in previewExtraFolder:GetDescendants() do
				if d:IsA("Light") then
					d.Enabled = false
				end
			end
		end
		return
	end

	-- 학교 정문 앞(v01/v02), 강남1길 중북부(-18), 북단 교차로(-62), 중남부(+46), 남단 상가(v08)에
	-- 가로등 간 실제 공백만 메우는 비충돌 0크기 보조 광원 풀 배치(총 5개, 그림자 없음).
	local existing = district:FindFirstChild("RoNightStreetPools")
	local folder: Folder
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = "RoNightStreetPools"
		folder.Parent = district
	end
	previewExtraFolder = folder

	local fillSpecs: { { posM: Vector3, color: Color3, range: number, brightness: number } } = {
		-- 학교 정문 앞 & 횡단보도(v01/v02)
		{ posM = Vector3.new(112.5, 5.8, 4.5), color = LAMP_WARM, range = 46, brightness = 0.68 },
		-- 강남1길 중북부(-18) 공백 보강
		{
			posM = Vector3.new(114.5, 6.0, -18.0),
			color = LAMP_NEUTRAL,
			range = 46,
			brightness = 0.64,
		},
		-- 강남5길 북단 교차로(-62)
		{
			posM = Vector3.new(110.5, 6.0, -62.0),
			color = LAMP_NEUTRAL,
			range = 46,
			brightness = 0.68,
		},
		-- 강남1길 중남부(+46)
		{ posM = Vector3.new(118.0, 5.8, 46.0), color = LAMP_WARM, range = 46, brightness = 0.62 },
		-- 남단 상가(7-ELEVEN · bhc 앞 v08)
		{ posM = Vector3.new(124.0, 5.6, 95.0), color = LAMP_WARM, range = 46, brightness = 0.72 },
	}

	-- 이전 패스에서 남은 초과 앵커(PoolAnchor_6..) 정리
	local keepNames: { [string]: boolean } = {}
	for idx = 1, #fillSpecs do
		keepNames["PoolAnchor_" .. tostring(idx)] = true
	end
	for _, child in folder:GetChildren() do
		if not keepNames[child.Name] then
			child:Destroy()
		end
	end

	local camM = cameraPosM()
	local lim = Quality.limits()
	local maxDist2 = (lim.lampLightDistM + 15) * (lim.lampLightDistM + 15)
	local isEdit = not RunService:IsRunning()

	for idx, spec in fillSpecs do
		local anchorName = "PoolAnchor_" .. tostring(idx)
		local anchor = folder:FindFirstChild(anchorName)
		local part: Part
		if anchor and anchor:IsA("Part") then
			part = anchor
		else
			part = Instance.new("Part")
			part.Name = anchorName
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Transparency = 1
			part.Size = Vector3.new(0.2, 0.2, 0.2)
			part.Position = spec.posM * SPM
			part.Parent = folder
		end
		local pl = part:FindFirstChildOfClass("PointLight") or Instance.new("PointLight")
		pl.Name = "RoStreetFillLight"
		pl.Shadows = false
		pl.Range = spec.range
		pl.Color = spec.color
		pl.Parent = part

		local allow = isEdit
		if not allow then
			if camM then
				local dx = spec.posM.X - camM.X
				local dz = spec.posM.Z - camM.Z
				allow = (dx * dx + dz * dz) <= maxDist2
			else
				allow = true
			end
		end
		pl.Enabled = allow
		pl.Brightness = if allow then spec.brightness * s else 0
	end
end

local function setShopGlassGlow(rec: ShopSpill, on: boolean)
	if rec.litGlass == on then
		return
	end
	rec.litGlass = on
	if on then
		-- 1층 상가 쇼윈도는 유리 질감을 유지하되 따뜻한 실내등 반사/발광으로 살아있게 표현
		rec.part.Material = Enum.Material.Neon
		rec.part.Color = rec.glassGlow
		rec.part.Transparency = math.min(0.45, math.max(0.18, rec.origTransparency))
	else
		rec.part.Material = rec.origMaterial
		rec.part.Color = rec.origColor
		rec.part.Transparency = rec.origTransparency
	end
end

local function ensureShopBreath(rec: ShopSpill): ParticleEmitter?
	if rec.breath and rec.breath.Parent then
		return rec.breath
	end
	if not rec.attach or not rec.attach.Parent then
		return nil
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "RoShopBreath"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 236, 212))
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.86),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 2.2),
	})
	pe.Lifetime = NumberRange.new(2.2, 3.6)
	pe.Speed = NumberRange.new(0.5, 1.1)
	pe.SpreadAngle = Vector2.new(22, 22)
	pe.Rate = 2.4
	pe.LightEmission = 0.2
	pe.Enabled = false
	pe.Parent = rec.attach
	rec.breath = pe
	return pe
end

local function applySpillBrightness(rec: ShopSpill, alpha: number)
	if alpha <= 0.012 then
		if rec.light then
			rec.light.Enabled = false
		end
		return
	end
	if not rec.attach or not rec.attach.Parent then
		local att = Instance.new("Attachment")
		att.Name = "RoShopSpillAttach"
		att.Position = rec.outwardStuds
		att.Parent = rec.part
		rec.attach = att
	end
	local light = rec.light
	if (not light or not light.Parent) and rec.attach then
		local pl = Instance.new("PointLight")
		pl.Name = "RoNightShopSpill"
		pl.Shadows = false
		pl.Range = 30
		pl.Color = rec.color
		pl.Parent = rec.attach
		rec.light = pl
		light = pl
	end
	if light then
		light.Range = 30
		light.Enabled = true
		light.Brightness = 0.68 * alpha
	end
end

local function updateShopSpills(strength: number, previewMode: boolean)
	local lim = Quality.limits()
	local budget = lim.nightFillLights
	local breathBudget = if previewMode then 0 else lim.shopBreathMax
	local maxDist = lim.lampLightDistM
	local maxDist2 = maxDist * maxDist
	local camM = if previewMode then nil else cameraPosM()

	table.clear(spillSortScratch)
	for part, rec in shopSpills do
		if part.Parent then
			if previewMode then
				local dx = rec.posM.X - SCENE1_CX
				local dz = rec.posM.Z - SCENE1_CZ
				rec.sortDist2 = if rec.inScene1 then dx * dx + dz * dz else 1e9 + dx * dx + dz * dz
			elseif camM then
				local dx = rec.posM.X - camM.X
				local dz = rec.posM.Z - camM.Z
				rec.sortDist2 = dx * dx + dz * dz
			else
				local dx = rec.posM.X - SCENE1_CX
				local dz = rec.posM.Z - SCENE1_CZ
				rec.sortDist2 = dx * dx + dz * dz
			end
			table.insert(spillSortScratch, rec)
		else
			if rec.attach then
				rec.attach:Destroy()
			end
			shopSpills[part] = nil
		end
	end

	table.sort(spillSortScratch, function(a, b)
		return a.sortDist2 < b.sortDist2
	end)

	local c = currentClock % 24
	if c < DayCycle.NIGHT_OFF then
		c += 24
	end

	local kept = 0
	local keptBreath = 0
	for _, rec in spillSortScratch do
		local openNow = previewMode or (c >= 17.6 and c < rec.closeHour)
		local inRange = if previewMode
			then rec.inScene1
			else (camM == nil or rec.sortDist2 <= maxDist2)
		local allowSpill = strength > 0.05 and openNow and inRange and kept < budget

		setShopGlassGlow(rec, strength > 0.12 and openNow and inRange)

		if allowSpill then
			kept += 1
			local distFade = 1
			if not previewMode and camM then
				local distM = math.sqrt(rec.sortDist2)
				distFade = math.clamp((maxDist - distM) / FADE_BAND_M, 0, 1)
			end
			rec.targetFade = strength * distFade

			if breathBudget > 0 and keptBreath < breathBudget and rec.sortDist2 < 24 * 24 then
				keptBreath += 1
				local pe = ensureShopBreath(rec)
				if pe then
					pe.Enabled = true
				end
			elseif rec.breath then
				rec.breath.Enabled = false
			end
		else
			rec.targetFade = 0
			if rec.breath then
				rec.breath.Enabled = false
			end
		end
		if previewMode then
			rec.fadeAlpha = rec.targetFade
			applySpillBrightness(rec, rec.fadeAlpha)
		end
	end
	activeSpillCount = kept
	activeBreathCount = keptBreath
end

-- 프레임별 부드러운 광원 페이드 통합(할당 0건, 팝핑 제거)
local function stepLightFades(dt: number)
	local stepFrac = math.min(1, dt * FADE_RATE)
	for _, rec in streetLamps do
		local diff = rec.targetFade - rec.fadeAlpha
		if math.abs(diff) > 0.004 then
			rec.fadeAlpha += diff * stepFrac
			if math.abs(rec.targetFade - rec.fadeAlpha) <= 0.008 then
				rec.fadeAlpha = rec.targetFade
			end
			applyLampBrightness(rec, rec.fadeAlpha)
		end
	end
	for _, rec in shopSpills do
		local diff = rec.targetFade - rec.fadeAlpha
		if math.abs(diff) > 0.004 then
			rec.fadeAlpha += diff * stepFrac
			if math.abs(rec.targetFade - rec.fadeAlpha) <= 0.008 then
				rec.fadeAlpha = rec.targetFade
			end
			applySpillBrightness(rec, rec.fadeAlpha)
		end
	end
end

local function applyAll(forceWindowOn: boolean?, previewMode: boolean)
	for _, b in CollectionService:GetTagged(SIGN_TAG) do
		setSign(b)
	end
	for _, b in CollectionService:GetTagged(NIGHT_SIGN_TAG) do
		setSign(b)
	end
	for _, l in CollectionService:GetTagged(Geometry.NIGHT_LIGHT_TAG) do
		registerStreetLamp(l)
	end
	for _, p in CollectionService:GetTagged(Geometry.NIGHT_LENS_TAG) do
		setLens(p)
	end
	for p, saved in windows do
		if p.Parent then
			setWindow(p, saved, isWindowLitAt(saved, currentClock, forceWindowOn))
		else
			windows[p] = nil
		end
	end
	updateStreetLamps(signStrength, previewMode)
	updateGateFillPools(signStrength)
	updateShopSpills(signStrength, previewMode)
end

-- 편집 모드(Studio 캡처) 미리보기: 클라이언트 루프 없이 현재 District 에 밤/낮 상태를 한 번 적용한다.
function NightLights.preview(on: boolean): number
	lampsOn = on
	signStrength = if on then 1 else 0
	currentClock = if on then 22.0 else 15.0
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if district then
		pcall(Vehicles.ensureCurbParked, district)
		for _, d in district:GetDescendants() do
			consider(d)
		end
	end
	applyAll(on, true)
	local n = 0
	for _ in windows do
		n += 1
	end
	return n
end

function NightLights.stats(): {
	windows: number,
	activeLamps: number,
	shopSpills: number,
	shopBreath: number,
	lampsOn: boolean,
}
	local w = 0
	for _ in windows do
		w += 1
	end
	return {
		windows = w,
		activeLamps = activeLampCount,
		shopSpills = activeSpillCount,
		shopBreath = activeBreathCount,
		lampsOn = lampsOn,
	}
end

function NightLights.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	Quality.startMonitor()

	currentClock = Lighting.ClockTime
	lampsOn = DayCycle.isNight(currentClock)
	signStrength = DayCycle.nightFactor(currentClock)

	table.insert(
		conns,
		CollectionService:GetInstanceAddedSignal(Geometry.NIGHT_LIGHT_TAG)
			:Connect(registerStreetLamp)
	)
	table.insert(
		conns,
		CollectionService:GetInstanceAddedSignal(Geometry.NIGHT_LENS_TAG):Connect(setLens)
	)
	table.insert(conns, CollectionService:GetInstanceAddedSignal(SIGN_TAG):Connect(setSign))
	table.insert(conns, CollectionService:GetInstanceAddedSignal(NIGHT_SIGN_TAG):Connect(setSign))
	applyAll(nil, false)

	unsubQuality = Quality.onChanged(function(tier)
		pcall(Presets.apply, Lighting.ClockTime, tier)
		updateStreetLamps(signStrength, false)
		updateGateFillPools(signStrength)
		updateShopSpills(signStrength, false)
	end)

	local function hook(district: Instance)
		table.insert(conns, district.DescendantAdded:Connect(consider))
		task.spawn(function()
			for i, d in district:GetDescendants() do
				if not started then
					return
				end
				consider(d)
				if i % 4000 == 0 then
					task.wait()
				end
			end
			if started then
				updateStreetLamps(signStrength, false)
				updateShopSpills(signStrength, false)
			end
		end)
	end
	table.insert(
		conns,
		workspace.ChildAdded:Connect(function(child: Instance)
			if child.Name == Config.DistrictFolderName then
				hook(child)
			end
		end)
	)
	local current = workspace:FindFirstChild(Config.DistrictFolderName)
	if current then
		hook(current)
	end

	local acc = 0
	local distAcc = 0
	local lastAppliedStrength = signStrength
	table.insert(
		conns,
		RunService.Heartbeat:Connect(function(dt: number)
			local safeDt = math.min(dt, 0.1)
			stepLightFades(safeDt)
			acc += safeDt
			distAcc += safeDt
			-- 카메라 이동에 따른 거리 기반 가로등/상가 누광 타겟 갱신(0.35초 주기)
			if lampsOn and distAcc >= 0.35 then
				distAcc = 0
				updateStreetLamps(signStrength, false)
				updateGateFillPools(signStrength)
				updateShopSpills(signStrength, false)
			end
			if acc < 0.5 then
				return
			end
			acc = 0
			local clock = Lighting.ClockTime
			currentClock = clock
			local nextLamps = DayCycle.isNight(clock)
			local nextStrength = DayCycle.nightFactor(clock)
			local lampsChanged = nextLamps ~= lampsOn
			local rampChanged = math.abs(nextStrength - lastAppliedStrength) >= 0.03
			if lampsChanged or rampChanged then
				lampsOn = nextLamps
				signStrength = nextStrength
				lastAppliedStrength = nextStrength
				applyAll(nil, false)
			elseif lampsOn then
				for p, saved in windows do
					if p.Parent then
						setWindow(p, saved, isWindowLitAt(saved, clock, nil))
					else
						windows[p] = nil
					end
				end
			end
		end)
	)
end

function NightLights.stop()
	if not started then
		return
	end
	started = false
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	if unsubQuality then
		unsubQuality()
		unsubQuality = nil
	end
	for _, rec in streetLamps do
		if rec.poolAttach then
			rec.poolAttach:Destroy()
		end
	end
	table.clear(streetLamps)
	for p, rec in shopSpills do
		if p.Parent then
			setShopGlassGlow(rec, false)
		end
		if rec.attach then
			rec.attach:Destroy()
		end
	end
	table.clear(shopSpills)
	table.clear(shopCellUsed)
	for p, saved in windows do
		if p.Parent then
			setWindow(p, saved, false)
		end
	end
	table.clear(windows)
	if previewExtraFolder then
		previewExtraFolder:Destroy()
		previewExtraFolder = nil
	end
	activeLampCount = 0
	activeSpillCount = 0
	activeBreathCount = 0
end

return NightLights
