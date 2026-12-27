--!strict
-- 강남10길 외곽 거리 생활·디테일 (BACKLOG H7).
-- 근거: 네이버 거리뷰 (2026-12-27 열람)
--   CCUBIUZiw-Np22le2I--7g · BgtFirKXDEzfaf7Xvc7ToA · 8m3t5rmOXUIfRp9DNQI0FA ·
--   MuZ9GA9AktH59C91Hv_x7w · Hf5S0xzEKMuC8I8UDHn4tw · UPncLXyuHsRZA0V5ZCD08g ·
--   yPIWBvdxqaF_XBHGi8xNug · bI90gj2PVjeMP-6VG22Mbg · fVeymkLwy0LCcCBUDmRkAw ·
--   3TTuBb6NKYuIOzVX1Xirlg · oEEe3m2me69JqzRuzMF1Tg · 4qNTgg-m0W7Kjs8znE1LZg ·
--   0CCCZkW-5WudKjDAbQAkzw · DSeAYIdPqFHkHAVZ9IbEgA · EkT_ZKUmf5MprmPIQQaLYQ ·
--   m3gCqofJWQdUCydYhlZvnQ · _Wmdu5uOOJSA8g1BxocVEQ · JukwE9rc-Z5X306x6P5KCw ·
--   fBzW4nZ_PJCgO00mg3EcPA · Hd70A3Mk3nJYwhUcIINsQA.
--
-- 설계 계약:
--   1. Landmarks/init.luau 의 STREETS 훅 규약 `function(district: Instance): number` (> 0) 을 따르며 멱등(idempotent)하다.
--   2. 실물에 보도가 없는 강남10길 중구간(교차로에서 >= 8.5m 이격, 교차로는 H8 클로드 관할이므로 절대 미접촉)의
--      불필요한 키트 보도/연석을 정리하고, 정하로 실존 0.45m 보도는 보존한다.
--   3. 6·8·10·12·16·3번지 전면 콘크리트 주차장·구획선·카스토퍼·경계턱·정원·지게차,
--      실사 3D 주차 차량(Vehicles.parkedVehicle, 문·진입로·교차로·Park_320_1·VacantLots 완전 회피),
--      전봇대·보안등·반사경·도로명표지판('강남10길')·빗물받이·라바콘·실사 PBR 화분(MeshTemplates.placeShrub, 구형 0건)을 배치한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local ASPHALT_TOP = 0.18

local COLORS = {
	apron = rgb(164, 160, 152),
	apronDark = rgb(148, 146, 140),
	curb = rgb(186, 184, 178),
	lineWhite = rgb(228, 226, 218),
	stopBlack = rgb(36, 38, 42),
	stopYellow = rgb(228, 184, 44),
	pole = rgb(162, 164, 160),
	wrapBlack = rgb(32, 34, 38),
	wrapYellow = rgb(232, 188, 42),
	lampHead = rgb(74, 78, 86),
	lampGlow = rgb(255, 232, 184),
	coneOrange = rgb(228, 76, 34),
	coneStripe = rgb(238, 238, 234),
	grate = rgb(62, 66, 72),
	brickLow = rgb(144, 86, 70),
	soil = rgb(88, 72, 54),
	lawn = rgb(88, 122, 58),
	stepStone = rgb(118, 120, 124),
	forkYellow = rgb(226, 174, 34),
	forkDark = rgb(34, 38, 44),
	signBlue = rgb(24, 68, 134),
	white = rgb(244, 244, 240),
	potTerra = rgb(166, 94, 68),
	potGrey = rgb(142, 144, 140),
}

-- 강남10길 본선 기준선: (404.23, 239.21) -> (453.09, 110.15), 길이 138.00m
local MAIN_A = V(404.23, 0, 239.21)
local MAIN_B = V(453.09, 0, 110.15)
local MAIN_DIR = (MAIN_B - MAIN_A).Unit -- NNE (+0.3541, 0, -0.9352)
local MAIN_RIGHT = V(-MAIN_DIR.Z, 0, MAIN_DIR.X) -- ESE (+0.9352, 0, +0.3541)
local MAIN_YAW_RAD = math.atan2(MAIN_DIR.X, MAIN_DIR.Z) -- 로컬 +Z = MAIN_DIR

-- 교차로(H8 클로드 관할 — 최소 8.5m 이격해 절대 미접촉)
local JUNCTIONS: { Vector3 } = {
	V(453.09, 0, 110.15), -- 충효로 북단 교차로
	V(439.38, 0, 146.38), -- 강남11길 북지선 교차로
	V(411.65, 0, 205.61), -- 강남10길 19-* 동지선 T교차로
	V(402.54, 0, 251.69), -- 강남11길 남단 교차로
	V(499.96, 0, 174.94), -- 강남10길 동지선 끝 강남11길 교차로
}

-- 동지선(19-* 골목) 중심선 꼭짓점
local SPUR_PTS: { Vector3 } = {
	V(411.65, 0, 205.61),
	V(427.75, 0, 205.12),
	V(430.77, 0, 205.83),
	V(452.79, 0, 203.26),
	V(463.94, 0, 200.95),
	V(475.95, 0, 195.03),
	V(490.40, 0, 180.55),
	V(499.96, 0, 174.94),
}

local STRIP_MIDBLOCK = {
	"^Sidewalk",
	"^Curb",
	"^Tactile",
	"^TrashBin",
	"^Bollard",
}

local function matchesAny(name: string, pats: { string }): boolean
	for _, pat in pats do
		if string.find(name, pat) then
			return true
		end
	end
	return false
end

local function nearAnyJunction(pos: Vector3, minDist: number): boolean
	for _, j in JUNCTIONS do
		local dx, dz = pos.X - j.X, pos.Z - j.Z
		if dx * dx + dz * dz < minDist * minDist then
			return true
		end
	end
	return false
end

local function distToSeg2D(px: number, pz: number, a: Vector3, b: Vector3): number
	local abx, abz = b.X - a.X, b.Z - a.Z
	local len2 = abx * abx + abz * abz
	local t = if len2 <= 1e-6
		then 0
		else math.clamp(((px - a.X) * abx + (pz - a.Z) * abz) / len2, 0, 1)
	local dx, dz = px - (a.X + abx * t), pz - (a.Z + abz * t)
	return math.sqrt(dx * dx + dz * dz)
end

local function onGangnam10Midblock(pos: Vector3): boolean
	if nearAnyJunction(pos, 8.5) then
		return false
	end
	-- 본선 중구간(s = 12..126m, 중심에서 좌우 6.0m 이내)
	local rel = pos - MAIN_A
	local s = rel.X * MAIN_DIR.X + rel.Z * MAIN_DIR.Z
	local t = math.abs(rel.X * MAIN_RIGHT.X + rel.Z * MAIN_RIGHT.Z)
	if s >= 12 and s <= 126 and t <= 6.0 then
		return true
	end
	-- 동지선(19-* 골목) 중구간(중심에서 좌우 4.6m 이내)
	for i = 1, #SPUR_PTS - 1 do
		if distToSeg2D(pos.X, pos.Z, SPUR_PTS[i], SPUR_PTS[i + 1]) <= 4.6 then
			return true
		end
	end
	return false
end

local function mainWorld(s: number, t: number, y: number): Vector3
	local p = MAIN_A + MAIN_DIR * s + MAIN_RIGHT * t
	return V(p.X, y, p.Z)
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam10Street")
	if existing then
		existing:Destroy()
	end

	local out = Instance.new("Folder")
	out.Name = "Gangnam10Street"
	out.Parent = district

	local parts = 0
	local cars = 0
	local shrubs = 0

	local function addBox(
		name: string,
		role: string,
		sizeM: Vector3,
		posM: Vector3,
		yawRad: number,
		color: Color3,
		mat: Enum.Material?,
		collide: boolean?,
		shadow: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = collide == true
		p.CanTouch = false
		p.CanQuery = collide == true
		p.CastShadow = shadow == true
		p.Size = sizeM * SPM
		p.CFrame = CFrame.new(posM * SPM) * CFrame.Angles(0, yawRad, 0)
		p.Color = color
		p.Material = mat or CONCRETE
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p:SetAttribute("Role", role)
		p.Parent = out
		parts += 1
		return p
	end

	local function addCyl(
		name: string,
		role: string,
		diaM: number,
		heightM: number,
		basePosM: Vector3,
		color: Color3,
		mat: Enum.Material,
		collide: boolean?
	): Part
		local p = addBox(
			name,
			role,
			V(heightM, diaM, diaM),
			V(basePosM.X, basePosM.Y + heightM * 0.5, basePosM.Z),
			0,
			color,
			mat,
			collide,
			heightM > 0.6
		)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(V(basePosM.X, basePosM.Y + heightM * 0.5, basePosM.Z) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		return p
	end

	local function placeShrub(
		posM: Vector3,
		sizeM: Vector3,
		yawRad: number,
		kind: MeshTemplates.ShrubKind,
		color: Color3,
		name: string
	)
		local placed, added = MeshTemplates.placeShrub(out, {
			positionM = posM,
			sizeM = sizeM,
			yawRad = yawRad,
			kind = kind,
			color = color,
			role = "StreetShrub",
			name = name,
			canCollide = false,
			castShadow = false,
		})
		if placed and added > 0 then
			parts += added
			shrubs += 1
		end
	end

	local function placePot(
		posM: Vector3,
		scale: number,
		potCol: Color3,
		kind: MeshTemplates.ShrubKind,
		tint: Color3?
	)
		local pw, ph = 0.36 * scale, 0.32 * scale
		addBox(
			"StreetPot",
			"StreetPot",
			V(pw, ph, pw),
			V(posM.X, posM.Y + ph * 0.5, posM.Z),
			MAIN_YAW_RAD + posM.X,
			potCol,
			CONCRETE,
			false,
			false
		)
		placeShrub(
			V(posM.X, posM.Y + ph - 0.02, posM.Z),
			V(0.46 * scale, 0.54 * scale, 0.46 * scale),
			posM.Z * 1.3,
			kind,
			tint or rgb(72, 118, 52),
			"StreetPotPlant"
		)
	end

	-- 0) 실물에 보도가 없는 강남10길 중구간 키트 보도·연석·불필요 시설 정리(교차로 8.5m 밖만, 정하로 보도 보존)
	--    + 카페 '카페, 맛있는식탁'(강남10길 16, s=56.5..64.5) 정면 시야를 가리는 키트 전봇대·부속품 전체 정리(PAIRS/16 실측!)
	--    + 기존 전봇대/가로등 위치 수집(8m 이내 중복 전봇대 방지) --
	local removed = 0
	local existingPoles: { Vector3 } = {}
	local streetscape = district:FindFirstChild("Streetscape")
	local utilityFolder = if streetscape then streetscape:FindFirstChild("Utility") else nil
	local streetLights = district:FindFirstChild("StreetLights")
	local POLE_HARDWARE = {
		"Pole",
		"Lamp",
		"Wrap",
		"Crossarm",
		"Insulator",
		"CableClamp",
		"Transformer",
		"WireHook",
		"Bracket",
		"Arm",
		"Head",
		"Lens",
		"Light",
	}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		local posM = d.Position / SPM
		if posM.X < 395 or posM.X > 505 or posM.Z < 115 or posM.Z > 255 then
			continue
		end
		local parent = d.Parent
		local owner = if parent then parent.Name else ""
		local rel = posM - MAIN_A
		local ps = rel.X * MAIN_DIR.X + rel.Z * MAIN_DIR.Z
		local pt = rel.X * MAIN_RIGHT.X + rel.Z * MAIN_RIGHT.Z
		local isUtilityOrLight = (utilityFolder ~= nil and d:IsDescendantOf(utilityFolder))
			or (streetLights ~= nil and d:IsDescendantOf(streetLights))
		if
			isUtilityOrLight
			and ps >= 56.5
			and ps <= 64.5
			and pt >= -5.5
			and pt <= -1.5
			and matchesAny(d.Name, POLE_HARDWARE)
		then
			d:Destroy()
			removed += 1
			continue
		end
		if
			string.find(d.Name, "UtilityPole")
			or string.find(d.Name, "StreetLight")
			or string.find(d.Name, "LampPost")
		then
			table.insert(existingPoles, posM)
		end
		if
			streetscape ~= nil
			and d:IsDescendantOf(streetscape)
			and string.find(owner, "강남10길") ~= nil
			and onGangnam10Midblock(posM)
			and matchesAny(d.Name, STRIP_MIDBLOCK)
		then
			d:Destroy()
			removed += 1
		end
	end

	local function hasNearbyPole(posM: Vector3, minDist: number): boolean
		for _, ep in existingPoles do
			local dx, dz = posM.X - ep.X, posM.Z - ep.Z
			if dx * dx + dz * dz < minDist * minDist then
				return true
			end
		end
		return false
	end

	-- 1) 강남10길 서측 빌라 전면 콘크리트 주차 에이프런(6·10·12번지) + 구획선 + 카스토퍼 + 경계턱·화분 --
	local villaAprons = {
		{ name = "Apron6", s0 = 105.4, s1 = 116.2, t0 = -8.65, t1 = -2.95, stalls = 3 },
		{ name = "Apron10", s0 = 80.1, s1 = 90.6, t0 = -9.00, t1 = -2.95, stalls = 3 },
		{ name = "Apron12", s0 = 67.4, s1 = 78.1, t0 = -8.90, t1 = -2.95, stalls = 3 },
	}
	for _, ap in villaAprons do
		local sm = (ap.s0 + ap.s1) * 0.5
		local tm = (ap.t0 + ap.t1) * 0.5
		local sLen = ap.s1 - ap.s0
		local tLen = ap.t1 - ap.t0
		addBox(
			ap.name,
			"VillaApron",
			V(tLen, 0.14, sLen),
			mainWorld(sm, tm, ASPHALT_TOP - 0.08),
			MAIN_YAW_RAD,
			COLORS.apron,
			CONCRETE,
			true,
			false
		)
		-- 도로 접합부 얇은 화강석 배수턱(0.02m flush)
		addBox(
			ap.name .. "_Edge",
			"ApronEdge",
			V(0.24, 0.06, sLen),
			mainWorld(sm, ap.t1 + 0.08, ASPHALT_TOP - 0.02),
			MAIN_YAW_RAD,
			COLORS.curb,
			CONCRETE,
			false,
			false
		)
		-- 백색 주차 구획선 + 흑황 카스토퍼(우측 로비 진입로 2.5m 비움)
		local baySpan = sLen - 2.65
		local bayStart = ap.s0 + 0.35
		for i = 0, ap.stalls do
			local ls = bayStart + baySpan * i / ap.stalls
			addBox(
				"StallLine",
				"StreetPaint",
				V(tLen - 0.6, 0.01, 0.10),
				mainWorld(ls, tm, ASPHALT_TOP + 0.005),
				MAIN_YAW_RAD,
				COLORS.lineWhite,
				CONCRETE,
				false,
				false
			)
		end
		for i = 0, ap.stalls - 1 do
			local cs = bayStart + baySpan * (i + 0.5) / ap.stalls
			addBox(
				"WheelStop",
				"WheelStop",
				V(0.16, 0.10, 1.55),
				mainWorld(cs, ap.t0 + 0.88, ASPHALT_TOP + 0.04),
				MAIN_YAW_RAD,
				COLORS.stopBlack,
				CONCRETE,
				true,
				false
			)
			addBox(
				"WheelStopStripe",
				"WheelStop",
				V(0.17, 0.06, 0.36),
				mainWorld(cs, ap.t0 + 0.88, ASPHALT_TOP + 0.055),
				MAIN_YAW_RAD,
				COLORS.stopYellow,
				CONCRETE,
				false,
				false
			)
		end
	end

	-- 빌라 경계 낮은 콘크리트 화단턱 + 화분(6/8 사이, 10/12 사이, 12/16 사이 — UPncLXyuHs·Hf5S0xzEKM 실측)
	for idx, divS in { 104.7, 79.2, 66.4 } do
		addBox(
			"VillaDividerCurb",
			"ApronCurb",
			V(5.4, 0.24, 0.22),
			mainWorld(divS, -5.8, ASPHALT_TOP + 0.08),
			MAIN_YAW_RAD,
			COLORS.curb,
			CONCRETE,
			true,
			false
		)
		for k = 0, 2 do
			local pt = -7.6 + k * 1.65
			placePot(
				mainWorld(divS + 0.34, pt, ASPHALT_TOP - 0.01),
				0.92,
				if (idx + k) % 2 == 0 then COLORS.potTerra else COLORS.potGrey,
				if k == 1 then "azalea" else "pot_plant",
				if k == 1 then rgb(206, 86, 114) else rgb(72, 120, 52)
			)
		end
	end

	-- 2) 강남10길 8번지 전면 정원 화단 + 회양목·철쭉 생울타리 + 진입 주차패드 (MuZ9GA9Akt:298 실측) --
	addBox(
		"Garden8Bed",
		"FrontGarden",
		V(4.6, 0.12, 6.2),
		mainWorld(99.5, -6.2, ASPHALT_TOP - 0.03),
		MAIN_YAW_RAD,
		COLORS.lawn,
		Enum.Material.Grass,
		true,
		false
	)
	addBox(
		"Garden8Curb",
		"GardenCurb",
		V(0.24, 0.30, 6.2),
		mainWorld(99.5, -3.85, ASPHALT_TOP + 0.10),
		MAIN_YAW_RAD,
		COLORS.brickLow,
		Enum.Material.Brick,
		true,
		false
	)
	for i = 0, 2 do
		placeShrub(
			mainWorld(97.3 + i * 2.15, -4.45, ASPHALT_TOP + 0.03),
			V(1.15, 0.82, 2.05),
			MAIN_YAW_RAD,
			"hedge",
			rgb(58, 102, 44),
			"Garden8Hedge"
		)
	end
	placeShrub(
		mainWorld(101.6, -5.8, ASPHALT_TOP + 0.03),
		V(1.05, 0.72, 1.15),
		MAIN_YAW_RAD + 0.5,
		"azalea",
		rgb(212, 68, 92),
		"Garden8Azalea"
	)
	addBox(
		"Drive8Apron",
		"VillaApron",
		V(5.6, 0.14, 4.4),
		mainWorld(94.0, -5.8, ASPHALT_TOP - 0.08),
		MAIN_YAW_RAD,
		COLORS.apronDark,
		CONCRETE,
		true,
		false
	)

	-- 3) 강남10길 16번지('카페, 맛있는식탁') 전면 주차장 + 원뿔 침엽수 3그루 + 디딤석 (bI90gj2PVj:306 실측, 문 s=63.4 완전 개방!) --
	addBox(
		"Cafe16Drive",
		"VillaApron",
		V(4.2, 0.14, 4.2),
		mainWorld(57.2, -5.1, ASPHALT_TOP - 0.08),
		MAIN_YAW_RAD,
		COLORS.apron,
		CONCRETE,
		true,
		false
	)
	addBox(
		"Cafe16Lawn",
		"FrontGarden",
		V(3.6, 0.10, 4.0),
		mainWorld(61.5, -5.0, ASPHALT_TOP - 0.04),
		MAIN_YAW_RAD,
		COLORS.lawn,
		Enum.Material.Grass,
		true,
		false
	)
	for i = 0, 2 do
		placeShrub(
			mainWorld(60.2 + i * 0.82, -4.45, ASPHALT_TOP + 0.01),
			V(0.76, 1.18 + (i % 2) * 0.22, 0.76),
			MAIN_YAW_RAD + i * 0.9,
			"pine_dwarf",
			rgb(66, 114, 46),
			"CafeConifer"
		)
	end
	for i = 0, 3 do
		addBox(
			"CafeStepStone",
			"StepStone",
			V(0.54, 0.03, 0.38),
			mainWorld(63.45, -3.55 - i * 0.85, ASPHALT_TOP + 0.015),
			MAIN_YAW_RAD,
			COLORS.stepStone,
			Enum.Material.Granite,
			false,
			false
		)
	end

	-- 4) 강남10길 3번지('Delkor 델코배터리') 전면 콘크리트 마당 + 노랑/검정 지게차(8m3t5rmOXU:100 실측) --
	addBox(
		"Delkor3Yard",
		"VillaApron",
		V(7.4, 0.14, 9.6),
		mainWorld(108.4, 7.1, ASPHALT_TOP - 0.08),
		MAIN_YAW_RAD,
		COLORS.apronDark,
		CONCRETE,
		true,
		false
	)
	-- 노랑·검정 산업용 지게차(도로 경계에서 4.8m 안쪽, 간섭 0건)
	do
		local fPos = mainWorld(107.8, 7.8, ASPHALT_TOP)
		local fyaw = MAIN_YAW_RAD + math.rad(15)
		local cf = CFrame.new(fPos * SPM) * CFrame.Angles(0, fyaw, 0)
		local function fPart(
			nm: string,
			sz: Vector3,
			loc: Vector3,
			col: Color3,
			mat: Enum.Material?
		)
			local p = Instance.new("Part")
			p.Name = nm
			p.Anchored = true
			p.CanCollide = true
			p.CanTouch = false
			p.Size = sz * SPM
			p.CFrame = cf * CFrame.new(loc * SPM)
			p.Color = col
			p.Material = mat or METAL
			p:SetAttribute("Role", "WorkshopForklift")
			p.Parent = out
			parts += 1
		end
		fPart("ForkBody", V(1.18, 0.72, 1.85), V(0, 0.62, 0), COLORS.forkYellow, METAL)
		fPart("ForkCounterweight", V(1.16, 0.76, 0.48), V(0, 0.66, -0.88), COLORS.forkDark, METAL)
		fPart("ForkRoof", V(1.06, 0.08, 1.24), V(0, 2.02, -0.10), COLORS.forkDark, METAL)
		for _, sx in { -0.48, 0.48 } do
			for _, sz in { -0.62, 0.44 } do
				fPart("ForkPost", V(0.07, 1.05, 0.07), V(sx, 1.48, sz), COLORS.forkDark, METAL)
			end
			fPart("ForkMast", V(0.10, 2.15, 0.14), V(sx * 0.72, 1.18, 1.02), COLORS.forkDark, METAL)
			fPart("ForkTine", V(0.12, 0.06, 1.05), V(sx * 0.62, 0.14, 1.56), COLORS.forkDark, METAL)
		end
		for _, sx in { -0.58, 0.58 } do
			for _, sz in { -0.62, 0.58 } do
				local wh = Instance.new("Part")
				wh.Name = "ForkWheel"
				wh.Shape = Enum.PartType.Cylinder
				wh.Anchored = true
				wh.CanCollide = false
				wh.CanTouch = false
				wh.Size = V(0.24, 0.54, 0.54) * SPM
				wh.CFrame = cf * CFrame.new(V(sx, 0.27, sz) * SPM)
				wh.Color = COLORS.forkDark
				wh.Material = Enum.Material.Rubber
				wh:SetAttribute("Role", "WorkshopForklift")
				wh.Parent = out
				parts += 1
			end
		end
	end

	-- 5) 실사 3D 주차 차량(Vehicles.parkedVehicle 10종 중 검증 메시만, 문·교차로·공원·공터 완전 회피) --
	local parkedSpecs: { { kind: Vehicles.VehicleKind, pos: Vector3, yawRad: number, seed: number } } =
		{
			-- 강남10길 6번지 에이프런(BgtFirKXDE:267)
			{
				kind = "suv",
				pos = mainWorld(107.2, -5.8, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10061,
			},
			{
				kind = "crossover",
				pos = mainWorld(112.4, -5.8, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10062,
			},
			-- 강남10길 8번지 진입로 포터(MuZ9GA9Akt:298)
			{
				kind = "porter",
				pos = mainWorld(93.8, -5.6, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10081,
			},
			-- 강남10길 10번지 에이프런(Hf5S0xzEKM:288)
			{
				kind = "suv",
				pos = mainWorld(84.2, -5.9, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10101,
			},
			-- 강남10길 12번지 에이프런(UPncLXyuHs:277)
			{
				kind = "sedan",
				pos = mainWorld(69.2, -5.8, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10121,
			},
			{
				kind = "suv",
				pos = mainWorld(74.4, -5.8, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10122,
			},
			-- 강남10길 16번지 좌측 주차칸(bI90gj2PVj:306, 건물 및 카페 출입문 s=63.45 에서 완전 이격!)
			{
				kind = "crossover",
				pos = mainWorld(57.2, -5.05, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi * 0.5,
				seed = 10161,
			},
			-- 강남10길 18번지 노변(3TTuBb6NKY:20, 주행로 3.3m 이상 확보)
			{
				kind = "porter",
				pos = mainWorld(49.2, -2.05, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD,
				seed = 10181,
			},
			-- 강남10길 남측 19-2 서편(fBzW4nZ_PJ:195)
			{
				kind = "sedan",
				pos = mainWorld(20.5, -1.95, ASPHALT_TOP + 0.01),
				yawRad = MAIN_YAW_RAD + math.pi,
				seed = 10192,
			},
		}
	-- 기존 절차적 CurbParkedVehicles 중 실측 주차 차량 또는 강남10길 16 출입구 3.5m 이내 중복 차량 제거
	local curbCars = district:FindFirstChild("CurbParkedVehicles")
	if curbCars then
		local guardPts: { Vector3 } = { mainWorld(63.45, -3.5, 0) }
		for _, car in parkedSpecs do
			table.insert(guardPts, car.pos)
		end
		for _, child in curbCars:GetChildren() do
			if not child:IsA("Model") then
				continue
			end
			local cPos = child:GetPivot().Position / SPM
			for _, gp in guardPts do
				local dx, dz = cPos.X - gp.X, cPos.Z - gp.Z
				if dx * dx + dz * dz < 3.5 * 3.5 then
					child:Destroy()
					break
				end
			end
		end
	end

	for idx, car in parkedSpecs do
		if not Vehicles.hasMesh(car.kind, 3) then
			continue
		end
		local cf = CFrame.new(car.pos * SPM) * CFrame.Angles(0, car.yawRad, 0)
		local m = Vehicles.parkedVehicle(car.kind, car.seed, cf, out, 3)
		m.Name = string.format("Gangnam10Car_%02d", idx)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		cars += 1
	end

	-- 6) 한국형 골목 전봇대·황흑 보호띠·보안등·도로명표지판('강남10길')·반사경·빗물받이·라바콘 --
	-- 서측 전봇대 armDir = (sin, 0, cos) = +MAIN_RIGHT(도로 중심 쪽!) -> yawRad = MAIN_YAW_RAD - pi/2
	-- 동지선 남측 전봇대 armDir = 북쪽(도로 중심 쪽!) -> yawRad = math.pi / math.pi - 0.25
	local poles: { { pos: Vector3, yawRad: number, hasSign: boolean?, hasMirror: boolean? } } = {
		{ pos = mainWorld(117.2, -3.25, ASPHALT_TOP), yawRad = MAIN_YAW_RAD - math.pi * 0.5 },
		{ pos = mainWorld(89.5, -3.25, ASPHALT_TOP), yawRad = MAIN_YAW_RAD - math.pi * 0.5 },
		{ pos = mainWorld(54.2, -3.25, ASPHALT_TOP), yawRad = MAIN_YAW_RAD - math.pi * 0.5 },
		{
			pos = mainWorld(24.0, -3.25, ASPHALT_TOP),
			yawRad = MAIN_YAW_RAD - math.pi * 0.5,
			hasSign = true,
		},
		{ pos = V(434.2, ASPHALT_TOP, 208.8), yawRad = math.pi, hasMirror = true },
		{ pos = V(466.4, ASPHALT_TOP, 203.8), yawRad = math.pi - 0.25 },
	}
	for idx, pl in poles do
		if hasNearbyPole(pl.pos, 8.0) and not pl.hasSign and not pl.hasMirror then
			continue
		end
		addCyl("UtilityPole_" .. idx, "UtilityPole", 0.26, 8.6, pl.pos, COLORS.pole, CONCRETE, true)
		-- 황흑 사선 보호띠(지상 0.6~1.8m)
		for k = 0, 5 do
			addCyl(
				"PoleWrap",
				"SafetyWrap",
				0.285,
				0.18,
				V(pl.pos.X, pl.pos.Y + 0.65 + k * 0.19, pl.pos.Z),
				if k % 2 == 0 then COLORS.wrapYellow else COLORS.wrapBlack,
				Enum.Material.SmoothPlastic,
				false
			)
		end
		-- 상단 가로등 암 + 보안등 헤드 + 야간 점등(Geometry.nightLight 6인자 시그니처 준수)
		local armDir = V(math.sin(pl.yawRad), 0, math.cos(pl.yawRad))
		local armMid = pl.pos + V(0, 6.85, 0) + armDir * 0.72
		addBox(
			"LampArm",
			"StreetLamp",
			V(0.08, 0.08, 1.44),
			armMid,
			pl.yawRad,
			COLORS.lampHead,
			METAL
		)
		local headPos = pl.pos + V(0, 6.82, 0) + armDir * 1.42
		addBox(
			"LampHead",
			"StreetLamp",
			V(0.32, 0.12, 0.52),
			headPos,
			pl.yawRad,
			COLORS.lampHead,
			METAL
		)
		local lens = addBox(
			"LampLens",
			"StreetLamp",
			V(0.24, 0.04, 0.38),
			headPos - V(0, 0.07, 0),
			pl.yawRad,
			COLORS.lampGlow,
			Enum.Material.Neon
		)
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 130, 12, 1.8, COLORS.lampGlow)
		-- 도로명주소 표지판('강남10길 / Gangnam 10-gil', 남쪽 진입 차량 정면 판독 방향, Hd70A3Mk:250 실측)
		if pl.hasSign then
			local sf: Dress.Face = {
				cf = CFrame.new((pl.pos + MAIN_RIGHT * 0.58) * SPM)
					* CFrame.Angles(0, MAIN_YAW_RAD + math.pi, 0),
				width = 1.0,
				parent = out,
			}
			Dress.sign(sf, 0, 3.65, 0.16, 1.05, 0.34, COLORS.signBlue, {
				{ text = "강남10길", color = COLORS.white, y = 0.36, sy = 0.50, thick = 0.02 },
				{ text = "Gangnam 10-gil", color = COLORS.white, y = 0.76, sy = 0.24 },
			}, { lit = false })
			parts += 1
		end
		-- 골목 커브 반사경(주황 테두리 원형 볼록거울)
		if pl.hasMirror then
			local mp = pl.pos + V(0, 2.75, -0.35)
			local rim = addBox(
				"ConvexMirrorRim",
				"TrafficMirror",
				V(0.10, 0.76, 0.76),
				mp,
				0,
				COLORS.coneOrange,
				METAL
			)
			rim.Shape = Enum.PartType.Cylinder
			rim.CFrame = CFrame.new(mp * SPM)
				* CFrame.Angles(0, math.rad(15), 0)
				* CFrame.Angles(0, math.pi / 2, 0)
			local glass = addBox(
				"ConvexMirrorFace",
				"TrafficMirror",
				V(0.06, 0.64, 0.64),
				mp + V(0, 0, -0.04),
				0,
				rgb(196, 206, 214),
				METAL
			)
			glass.Reflectance = 0.75
			glass.Shape = Enum.PartType.Cylinder
			glass.CFrame = CFrame.new((mp + V(0, 0, -0.04)) * SPM)
				* CFrame.Angles(0, math.rad(15), 0)
				* CFrame.Angles(0, math.pi / 2, 0)
		end
	end

	-- 주철 빗물받이 그레이팅(배수구 6곳) + 주황 라바콘 4개 + 골목 화분 4개
	for _, gs in { 114.0, 96.0, 76.0, 56.0, 22.0 } do
		addBox(
			"DrainGrate",
			"DrainGrate",
			V(0.42, 0.02, 0.68),
			mainWorld(gs, -2.62, ASPHALT_TOP + 0.008),
			MAIN_YAW_RAD,
			COLORS.grate,
			METAL,
			false,
			false
		)
	end
	addBox(
		"DrainGrateSpur",
		"DrainGrate",
		V(0.68, 0.02, 0.42),
		V(449.5, ASPHALT_TOP + 0.008, 206.1),
		0.1,
		COLORS.grate,
		METAL,
		false,
		false
	)
	-- 19-16 우리동네힐링샵 앞 배수구 그레이팅(JukwE9rc-Z:235 실측)
	addBox(
		"DrainGrateHealing",
		"DrainGrate",
		V(0.62, 0.02, 0.36),
		V(485.4, ASPHALT_TOP + 0.008, 188.6),
		0.72,
		COLORS.grate,
		METAL,
		false,
		false
	)
	local coneSpots: { Vector3 } = {
		mainWorld(116.8, -3.25, ASPHALT_TOP),
		mainWorld(66.1, -3.25, ASPHALT_TOP),
		mainWorld(46.5, -3.05, ASPHALT_TOP),
		V(419.2, ASPHALT_TOP, 210.8),
	}
	for _, cp in coneSpots do
		addBox(
			"ConeBase",
			"TrafficCone",
			V(0.34, 0.05, 0.34),
			cp + V(0, 0.025, 0),
			0,
			COLORS.coneOrange,
			Enum.Material.SmoothPlastic
		)
		addCyl(
			"ConeBody",
			"TrafficCone",
			0.22,
			0.56,
			cp + V(0, 0.05, 0),
			COLORS.coneOrange,
			Enum.Material.SmoothPlastic,
			false
		)
		addCyl(
			"ConeBand",
			"TrafficCone",
			0.23,
			0.12,
			cp + V(0, 0.34, 0),
			COLORS.coneStripe,
			Enum.Material.SmoothPlastic,
			false
		)
	end
	-- 동지선(19-* 골목) 담장 앞 소형 실사 PBR 화분 4개(건물·주행로 완전 회피)
	for idx, pp in
		{
			V(432.5, ASPHALT_TOP, 209.6),
			V(445.5, ASPHALT_TOP, 209.4),
			V(458.5, ASPHALT_TOP, 205.5),
			V(471.5, ASPHALT_TOP, 203.2),
		}
	do
		placePot(
			pp,
			0.90,
			if idx % 2 == 0 then COLORS.potTerra else COLORS.potGrey,
			if idx == 2 then "azalea" else "pot_plant"
		)
	end

	out:SetAttribute("partCount", parts)
	out:SetAttribute("carCount", cars)
	out:SetAttribute("shrubCount", shrubs)
	out:SetAttribute("removedMidblockWalks", removed)

	return math.max(1, parts)
end
