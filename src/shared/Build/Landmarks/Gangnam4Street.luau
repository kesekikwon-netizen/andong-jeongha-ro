--!strict
-- 강남4길 외부 도로 생활감·가로시설물 (BACKLOG H7).
-- 근거: 네이버 거리뷰 2026-04 (nmyCEPAL·y15peSk-·MZalrQbc·mE7TZ6bN·kfNG5lVk·uwBrVCY4·zTIR4_tv·N2kvKcAm·NaIBg0VF)
--       및 PAIRS/Gangnam4__강남4길_{2,13,27,38}.jpg 실측.
-- 원칙:
--   * 실물에 인도가 없는 5.5m 공용 이면도로이므로 중블록(모든 교차로 >= 9.5m, 강남5길 >= 12.5m)의
--     비실재 보도·연석·중앙선·임의 화분만 정리한다(교차로는 Claude H8 전담이므로 일절 건드리지 않는다).
--   * 강남4길 본선은 평탄 콘크리트 L형 측구 + 배수로 그레이팅 + 원형 맨홀 + 과속방지턱 3개소 +
--     가게 전면 콘크리트 에이프런·카스토퍼로 구성하고, 실물 보도블록 골목인 서측 지선·동측 남북 관통로는
--     적갈·회색 투수블록 노면 오버레이(RoPavingBlock)와 엇갈림 노상주차로 재현한다.
--   * Park_254_2(강남1공원·SouthGate254), 모든 강남4길 건물(출입문·14/18 필로티·12 목재계단·30 차관목),
--     모든 VacantLots(lot_255_5·lot_254_4·d3_042·d3_065·d3_073·yard_014·yard_057 등)와 0건 겹침.
--   * 구형 관목 0건(MeshTemplates.placeShrub 전용), 과속방지턱은 Dress.weld(Color3) 원형 복제.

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
local PAVEMENT = Enum.Material.Pavement
local PLASTIC = Enum.Material.SmoothPlastic
local WOOD = Enum.Material.WoodPlanks
local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)

local WHITE = rgb(238, 236, 230)
local INK = rgb(34, 36, 40)
local ORANGE = rgb(222, 74, 32)
local YELLOW = rgb(224, 182, 42)
local SIGN_BLUE = rgb(26, 72, 134)
local GUTTER_CONC = rgb(148, 146, 140)
local APRON_CONC = rgb(140, 138, 132)
local PAVER_RED = rgb(142, 114, 108)
local GRATE_DARK = rgb(68, 72, 78)
local MANHOLE_IRON = rgb(78, 80, 84)
local POLE_CONC = rgb(164, 162, 158)
local WARM_LIGHT = rgb(255, 236, 204)
local WOOD_WARM = rgb(138, 96, 60)
local TERRACOTTA = rgb(164, 92, 66)
local POT_DARK = rgb(62, 60, 58)

type Seg = {
	name: string,
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	right: Vector3, -- 진행 방향(a->b) 기준 오른쪽 법선
	len: number,
}

local function makeSeg(name: string, x0: number, z0: number, x1: number, z1: number): Seg
	local a = V(x0, 0, z0)
	local b = V(x1, 0, z1)
	local d = b - a
	local len = d.Magnitude
	local dir = d / len
	local right = V(-dir.Z, 0, dir.X)
	return { name = name, a = a, b = b, dir = dir, right = right, len = len }
end

-- Data/RoadNetwork.luau 강남4길 검증 세그먼트 3개 (모두 폭 5.5m, 보도 0)
-- MAIN_LEG: 서->동 방향 (+dir=동, +right=남(2~40번지), -right=북(lot_254_4·13·Park_254_2·25~33·lot_255_5))
local MAIN_LEG = makeSeg("MainLeg", 102.13, -128.36, 342.46, -155.88) -- L = 241.90m
-- WEST_SPUR: 북->남 (+dir=남, +right=서(lot_254_4·d3_065), -right=동(Park_254_2·13))
local WEST_SPUR = makeSeg("WestSpur", 158.09, -182.53, 163.98, -135.44) -- L = 47.46m
-- EAST_CROSS: 북->남 (+dir=남, +right=서(강남3길 32·33·34·강남5길 34), -right=동(lot_255_5·38·강남5길 28·yard_057))
local EAST_CROSS = makeSeg("EastCross", 274.60, -196.18, 286.63, -96.31) -- L = 100.59m

local ALL_SEGS: { Seg } = { MAIN_LEG, WEST_SPUR, EAST_CROSS }

-- 교차로 보호 중심(반경 clearM 이내는 Claude H8 소유이므로 정리·배치 일절 금지)
local JUNCTIONS: { { pos: Vector3, r: number } } = {
	{ pos = V(102.14, 0, -128.36), r = 9.5 }, -- MAIN x 강남1길
	{ pos = V(100.59, 0, -133.10), r = 9.5 }, -- MAIN 서단 x 현진에버빌1차 남측통로
	{ pos = V(163.98, 0, -135.44), r = 9.5 }, -- MAIN x WEST_SPUR T교차로
	{ pos = V(223.25, 0, -142.23), r = 9.5 }, -- MAIN x 강남3길(w=7.0) 4거리
	{ pos = V(280.31, 0, -148.76), r = 9.5 }, -- MAIN x EAST_CROSS 4거리
	{ pos = V(342.46, 0, -155.88), r = 12.5 }, -- MAIN x 강남5길(w=14.0) 동단
	{ pos = V(158.09, 0, -182.53), r = 9.5 }, -- WEST_SPUR 북단 x 강남3길
	{ pos = V(274.60, 0, -196.18), r = 9.5 }, -- EAST_CROSS 북단 x 강남3길
	{ pos = V(286.68, 0, -95.88), r = 12.5 }, -- EAST_CROSS 남단 x 강남5길(w=14.0)
}

local STRIP_NAMES = {
	"^Sidewalk",
	"^Curb$",
	"^CurbCracked",
	"^CurbChipped",
	"^CurbRamp",
	"^TactilePaving",
	"^CenterLine",
	"^EdgeLine",
	"^Crosswalk",
	"^StopLine",
	"^ParkingBox",
	"^ParkingBanDash",
	"^FlexBollard",
	"^Signal",
	"^PedSignal",
	"^Hydrant",
	"^TrashBin",
	"^WallBrick",
	"^WallBlock",
	"^WallPlaster",
	"^WallGate",
	"^WallCoping",
	"^WallStain",
	"^Gate",
	"^PotPlant",
}

local function matchesAny(name: string, list: { string }): boolean
	for _, pat in list do
		if string.find(name, pat) then
			return true
		end
	end
	return false
end

local function nearJunction(posM: Vector3): boolean
	for _, j in JUNCTIONS do
		local dx = posM.X - j.pos.X
		local dz = posM.Z - j.pos.Z
		if dx * dx + dz * dz < j.r * j.r then
			return true
		end
	end
	return false
end

local function segPoint(seg: Seg, s: number, across: number): Vector3
	return seg.a + seg.dir * s + seg.right * across
end

local function segFrame(seg: Seg, s: number, across: number, y: number): CFrame
	local p = segPoint(seg, s, across)
	local pos = V(p.X, y, p.Z) * SPM
	return CFrame.lookAt(pos, pos + seg.dir * SPM)
end

-- 전체 세그먼트 길이 [0, seg.len] 기준 거리(전신주 중복 탐지용)
local function distToGangnam4Full(posM: Vector3, maxLat: number): (boolean, number)
	local best = 9999
	for _, seg in ALL_SEGS do
		local rel = V(posM.X - seg.a.X, 0, posM.Z - seg.a.Z)
		local s = rel:Dot(seg.dir)
		if s >= -1.0 and s <= seg.len + 1.0 then
			local d = math.abs(rel:Dot(seg.right))
			if d < best then
				best = d
			end
		end
	end
	return best <= maxLat, best
end

local function isUnderGangnam4Road(inst: Instance, stopAt: Instance): boolean
	local cur: Instance? = inst.Parent
	while cur and cur ~= stopAt do
		if string.find(cur.Name, "강남4길") ~= nil then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function isPoleName(name: string): boolean
	return string.find(name, "UtilityPole") ~= nil
		or string.find(name, "StreetLamp") ~= nil
		or string.find(name, "LightPole") ~= nil
		or string.find(name, "LampPost") ~= nil
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam4Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam4Street"
	out.Parent = district

	local count = 0
	local function boxAt(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		variant: string?,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = if solid ~= nil then solid else (size.Y > 0.25)
		p.CanTouch = false
		p.Size = size * SPM
		p.CFrame = cf
		p.Color = color
		p.Material = mat or PLASTIC
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		count += 1
		return p
	end

	-- 수직 원기둥: Size.X = 높이(m), CFrame.Angles(0, 0, pi/2) 로 X축을 +Y에 정렬
	local function cylAt(
		name: string,
		posM: Vector3,
		baseY: number,
		h: number,
		dia: number,
		color: Color3,
		mat: Enum.Material,
		solid: boolean?
	): Part
		local cf = CFrame.new(V(posM.X, baseY + h / 2, posM.Z) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		local p = boxAt(name, cf, V(h, dia, dia), color, mat, nil, solid)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	local function placeShrub(
		name: string,
		posM: Vector3,
		y: number,
		sizeM: Vector3,
		color: Color3,
		kind: MeshTemplates.ShrubKind,
		yawRad: number?
	)
		local _, added = MeshTemplates.placeShrub(out, {
			positionM = V(posM.X, y, posM.Z),
			sizeM = sizeM,
			yawRad = yawRad or 0,
			color = color,
			kind = kind,
			role = "Gangnam4Shrub",
			name = name,
			canCollide = false,
			castShadow = sizeM.Y > 0.45,
		})
		count += added
	end

	-- 0) 기존 전신주·보안등 전구간 수집(Streetscape + StreetLights) + 중블록 비실재 보도·화분 정리
	local existingPoles: { Vector3 } = {}
	local toRemove: { Instance } = {}

	local streetscape = district:FindFirstChild("Streetscape")
	if streetscape then
		for _, d in streetscape:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			local nearFull, lat = distToGangnam4Full(posM, 6.5)
			if not nearFull then
				continue
			end
			if isPoleName(d.Name) then
				table.insert(existingPoles, posM)
				continue
			end
			if nearJunction(posM) then
				continue
			end
			if
				isUnderGangnam4Road(d, streetscape)
				and lat <= 5.4
				and matchesAny(d.Name, STRIP_NAMES)
			then
				table.insert(toRemove, d)
			end
		end
	end

	local streetLights = district:FindFirstChild("StreetLights")
	if streetLights then
		for _, d in streetLights:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			local nearFull = distToGangnam4Full(posM, 6.5)
			if nearFull and isPoleName(d.Name) then
				table.insert(existingPoles, posM)
			end
		end
	end

	for _, d in toRemove do
		if d.Parent then
			d:Destroy()
		end
	end

	-- 실측 주차 예정 위치 (모든 교차로 >= 11.5m, 모든 건물·VacantLots·Park_254_2·SouthGate254·14/18 필로티·방지턱 완전 회피)
	local carSpecs: {
		{
			seg: Seg,
			s: number,
			across: number,
			kind: Vehicles.VehicleKind,
			seed: number,
			flip: boolean,
		}
	} =
		{
			-- 본선(MAIN_LEG): 남북 엇갈림 배치로 중앙 주행로 >= 3.5m 확보
			{ seg = MAIN_LEG, s = 17.5, across = -1.78, kind = "suv", seed = 4001, flip = false },
			{ seg = MAIN_LEG, s = 22.5, across = 1.78, kind = "porter", seed = 4002, flip = false },
			{ seg = MAIN_LEG, s = 46.5, across = -1.78, kind = "sedan", seed = 4003, flip = true },
			{
				seg = MAIN_LEG,
				s = 82.0,
				across = -1.78,
				kind = "crossover",
				seed = 4004,
				flip = false,
			},
			{
				seg = MAIN_LEG,
				s = 108.0,
				across = -1.78,
				kind = "compact",
				seed = 4005,
				flip = true,
			},
			{ seg = MAIN_LEG, s = 136.5, across = -1.78, kind = "van", seed = 4006, flip = false },
			{ seg = MAIN_LEG, s = 158.0, across = 1.78, kind = "sedan", seed = 4007, flip = true },
			{ seg = MAIN_LEG, s = 196.0, across = -1.78, kind = "suv", seed = 4008, flip = false },
			{
				seg = MAIN_LEG,
				s = 223.5,
				across = -1.78,
				kind = "compact_box",
				seed = 4009,
				flip = true,
			},
			-- 서측 보도블록 지선(WEST_SPUR, y15peSk:353·uwBrVCY:353 실측)
			{
				seg = WEST_SPUR,
				s = 16.5,
				across = -1.72,
				kind = "sedan",
				seed = 4010,
				flip = false,
			},
			{
				seg = WEST_SPUR,
				s = 30.5,
				across = 1.72,
				kind = "crossover",
				seed = 4011,
				flip = true,
			},
			-- 동측 남북 보도블록 관통로(EAST_CROSS, N2kvKcAm:353·zTIR4_tv:173 실측)
			{
				seg = EAST_CROSS,
				s = 16.5,
				across = -1.72,
				kind = "taxi",
				seed = 4012,
				flip = false,
			},
			{ seg = EAST_CROSS, s = 31.0, across = 1.72, kind = "suv", seed = 4013, flip = true },
			{
				seg = EAST_CROSS,
				s = 64.0,
				across = 1.72,
				kind = "sedan",
				seed = 4014,
				flip = false,
			},
			{
				seg = EAST_CROSS,
				s = 79.5,
				across = -1.72,
				kind = "cargo_box",
				seed = 4015,
				flip = true,
			},
		}

	-- 과속방지턱 위치 (본선 3개소: nmyCEPAL:83·mE7TZ6bN:263 실측)
	local humpSList: { number } = { 38.0, 148.0, 212.0 }

	-- 기존 무작위 CurbParkedVehicles 정리 (교차로·실측 차량·SouthGate254·14/18 필로티·방지턱 충돌 제거)
	local southGatePos = V(199.52, 0, -144.26)
	local pilotiZones: { { s0: number, s1: number } } = {
		{ s0 = 68.0, s1 = 79.0 }, -- 강남4길 14 필로티 진입구
		{ s0 = 92.5, s1 = 104.5 }, -- 강남4길 18 필로티 진입구
	}
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local posM = m:GetPivot().Position / SPM
			local onG4 = distToGangnam4Full(posM, 4.8)
			if not onG4 then
				continue
			end
			local drop = nearJunction(posM)
				or ((posM.X - southGatePos.X) ^ 2 + (posM.Z - southGatePos.Z) ^ 2 < 30.25)
			if not drop then
				local relM = V(posM.X - MAIN_LEG.a.X, 0, posM.Z - MAIN_LEG.a.Z)
				local sm = relM:Dot(MAIN_LEG.dir)
				local am = relM:Dot(MAIN_LEG.right)
				if am > 0 and am < 4.5 then
					for _, pz in pilotiZones do
						if sm >= pz.s0 and sm <= pz.s1 then
							drop = true
							break
						end
					end
				end
				if not drop and math.abs(am) < 3.5 then
					for _, hs in humpSList do
						if math.abs(sm - hs) < 5.0 then
							drop = true
							break
						end
					end
				end
			end
			if not drop then
				for _, sp in carSpecs do
					local cp = segPoint(sp.seg, sp.s, sp.across)
					if (posM.X - cp.X) ^ 2 + (posM.Z - cp.Z) ^ 2 < 36 then
						drop = true
						break
					end
				end
			end
			if drop then
				m:Destroy()
			end
		end
	end

	-- 1) 본선 평탄 콘크리트 L형 측구(측구 윗면 0.188m, 인도 없음) + 배수로 그레이팅 + 맨홀 ------------
	local gutterRuns: { { s0: number, s1: number } } = {
		{ s0 = 11.0, s1 = 52.0 }, -- 서측 구간 (강남1길 ~ 서측 지선)
		{ s0 = 72.5, s1 = 111.5 }, -- 공원 구간 (서측 지선 ~ 강남3길)
		{ s0 = 132.5, s1 = 169.5 }, -- 중동 구간 (강남3길 ~ 동측 관통로)
		{ s0 = 189.5, s1 = 228.5 }, -- 동측 구간 (동측 관통로 ~ 강남5길)
	}
	for _, gr in gutterRuns do
		local sm = (gr.s0 + gr.s1) * 0.5
		local len = gr.s1 - gr.s0
		for _, side in { -1, 1 } do
			local g = boxAt(
				"G4ConcreteGutter",
				segFrame(MAIN_LEG, sm, side * 2.94, ROAD_TOP),
				V(0.42, 0.016, len),
				GUTTER_CONC,
				CONCRETE,
				nil,
				false
			)
			g.CastShadow = false
		end
	end

	-- 지선 2개(WEST_SPUR · EAST_CROSS) 실물 적갈색 투수블록(RoPavingBlock) 노면 오버레이 + 콘크리트 가장자리띠
	local paverRuns: { { seg: Seg, s0: number, s1: number } } = {
		{ seg = WEST_SPUR, s0 = 10.0, s1 = 37.4 },
		{ seg = EAST_CROSS, s0 = 10.0, s1 = 37.8 },
		{ seg = EAST_CROSS, s0 = 58.0, s1 = 88.0 },
	}
	for _, pr in paverRuns do
		local sm = (pr.s0 + pr.s1) * 0.5
		local len = pr.s1 - pr.s0
		local pad = boxAt(
			"G4AlleyPavers",
			segFrame(pr.seg, sm, 0, ROAD_TOP),
			V(5.10, 0.016, len),
			PAVER_RED,
			PAVEMENT,
			"RoPavingBlock",
			false
		)
		pad.CastShadow = false
		for _, side in { -1, 1 } do
			local edge = boxAt(
				"G4AlleyEdgeBand",
				segFrame(pr.seg, sm, side * 2.74, ROAD_TOP + 0.002),
				V(0.26, 0.016, len),
				GUTTER_CONC,
				CONCRETE,
				nil,
				false
			)
			edge.CastShadow = false
		end
	end

	-- 배수로 그레이팅(측구선 ±2.94m, 38·40번지 및 본선 주요 배수 지점)
	local drainSpots: { { seg: Seg, s: number, across: number, len: number } } = {
		{ seg = MAIN_LEG, s = 24.0, across = 2.94, len = 1.4 },
		{ seg = MAIN_LEG, s = 44.0, across = 2.94, len = 1.4 },
		{ seg = MAIN_LEG, s = 76.0, across = -2.94, len = 1.4 },
		{ seg = MAIN_LEG, s = 88.0, across = 2.94, len = 1.4 },
		{ seg = MAIN_LEG, s = 106.0, across = -2.94, len = 1.4 },
		{ seg = MAIN_LEG, s = 142.0, across = -2.94, len = 1.6 },
		{ seg = MAIN_LEG, s = 156.0, across = -2.94, len = 1.6 },
		{ seg = MAIN_LEG, s = 166.0, across = 2.94, len = 1.4 },
		{ seg = MAIN_LEG, s = 193.0, across = 2.94, len = 2.6 }, -- 38 속초생선찜 앞 배수 트렌치 실측
		{ seg = MAIN_LEG, s = 205.0, across = 2.94, len = 2.4 }, -- 40 찐짬뽕 앞 배수 트렌치
		{ seg = MAIN_LEG, s = 221.0, across = 2.94, len = 1.6 },
		{ seg = WEST_SPUR, s = 23.0, across = -2.68, len = 0.9 },
		{ seg = EAST_CROSS, s = 24.0, across = 2.68, len = 0.9 },
		{ seg = EAST_CROSS, s = 72.0, across = -2.68, len = 0.9 },
	}
	for _, ds in drainSpots do
		local g = boxAt(
			"DrainGrate",
			segFrame(ds.seg, ds.s, ds.across, ROAD_TOP + 0.008),
			V(0.34, 0.014, ds.len),
			GRATE_DARK,
			METAL,
			nil,
			false
		)
		g.CastShadow = false
	end

	-- 원형 주철 맨홀 (차도 중앙부, 방지턱·교차로 회피)
	local manholeSpots: { { seg: Seg, s: number, across: number } } = {
		{ seg = MAIN_LEG, s = 28.0, across = -0.25 },
		{ seg = MAIN_LEG, s = 86.0, across = 0.25 },
		{ seg = MAIN_LEG, s = 138.0, across = -0.2 },
		{ seg = MAIN_LEG, s = 162.0, across = 0.2 },
		{ seg = MAIN_LEG, s = 199.0, across = -0.25 },
		{ seg = WEST_SPUR, s = 24.0, across = 0.15 },
		{ seg = EAST_CROSS, s = 23.5, across = -0.15 },
		{ seg = EAST_CROSS, s = 73.0, across = 0.15 },
	}
	for _, ms in manholeSpots do
		local p = segPoint(ms.seg, ms.s, ms.across)
		local mh =
			cylAt("ManholeCover", p, ROAD_TOP + 0.006, 0.012, 0.68, MANHOLE_IRON, METAL, false)
		mh.CastShadow = false
	end

	-- 2) 황·백 사선 과속방지턱 3개소 (Dress.weld 원형 복제, CanCollide=false) ---------------------
	local humpYProto: UnionOperation? = nil
	local humpWProto: UnionOperation? = nil
	do
		local yPieces: { BasePart } = {}
		local wPieces: { BasePart } = {}
		local hw = 4.95 -- 폭 (도로 가로), 홀수 11줄 대칭으로 황/백 Union 중심을 x=0에 정확히 일치시킴
		local nStripes = 11
		local sw = hw / nStripes
		for i = 0, nStripes - 1 do
			local cx = -hw * 0.5 + sw * (i + 0.5)
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CastShadow = false
			p.Size = V(sw - 0.01, 0.028, 2.35) * SPM
			p.CFrame = CFrame.new(V(cx, 0.014, 0) * SPM)
			p.Parent = out
			if i % 2 == 0 then
				table.insert(yPieces, p)
			else
				table.insert(wPieces, p)
			end
		end
		local uy =
			Dress.weld(yPieces, "G4SpeedHumpYellowProto", { color = YELLOW, material = PLASTIC })
		uy.CanCollide = false
		uy.CastShadow = false
		humpYProto = uy

		local uw =
			Dress.weld(wPieces, "G4SpeedHumpWhiteProto", { color = WHITE, material = PLASTIC })
		uw.CanCollide = false
		uw.CastShadow = false
		humpWProto = uw
	end
	if humpYProto and humpWProto then
		local py = humpYProto
		local pw = humpWProto
		for _, hs in humpSList do
			local cf = segFrame(MAIN_LEG, hs, 0, ROAD_TOP + 0.014)
			local cy = py:Clone()
			cy.Name = "G4SpeedHumpYellow"
			cy.CFrame = cf
			cy.Parent = out
			count += 1
			local cw = pw:Clone()
			cw.Name = "G4SpeedHumpWhite"
			cw.CFrame = cf
			cw.Parent = out
			count += 1
		end
		py:Destroy()
		pw:Destroy()
	end

	-- 3) 가게 전면 평탄 콘크리트 에이프런 + 흑황 고무 카스토퍼 (모든 건물·VacantLots·계단·관목 0건 겹침)
	-- 각 에이프런은 측구 바깥(±3.16m) ~ 건물 전면/공원 경계(-0.20m 이상 여유) 사이에만 배치
	local apronSpecs: { { s0: number, s1: number, a0: number, a1: number, label: string } } = {
		{ s0 = 19.5, s1 = 30.0, a0 = 3.16, a1 = 8.15, label = "Apron_2" }, -- 강남4길 2 대변회집 (건물 +8.52)
		{ s0 = 31.5, s1 = 42.4, a0 = 3.16, a1 = 7.30, label = "Apron_8" }, -- 강남4길 8 Sun Beauty (건물 +7.64)
		{ s0 = 44.5, s1 = 51.8, a0 = 3.16, a1 = 5.25, label = "Apron_10" }, -- 강남4길 10 (건물 +5.61, T_WSPUR 회피)
		{ s0 = 72.5, s1 = 80.4, a0 = -3.88, a1 = -3.16, label = "Apron_13" }, -- 강남4길 13 앞 (Park_254_2 -4.05 회피)
		{ s0 = 72.5, s1 = 78.2, a0 = 3.16, a1 = 4.82, label = "Apron_14" }, -- 강남4길 14 필로티 진입부 (건물 +5.13)
		{ s0 = 80.2, s1 = 91.0, a0 = 3.16, a1 = 4.75, label = "Apron_16" }, -- 강남4길 16 Repit (건물 +5.05)
		{ s0 = 93.2, s1 = 103.8, a0 = 3.16, a1 = 4.38, label = "Apron_18" }, -- 강남4길 18 필로티 진입부 (건물 +4.68)
		{ s0 = 132.2, s1 = 138.4, a0 = -4.72, a1 = -3.16, label = "Apron_25" }, -- 강남4길 25 (건물 -5.02, X_G3 회피)
		{ s0 = 139.3, s1 = 150.3, a0 = -4.70, a1 = -3.16, label = "Apron_27" }, -- 강남4길 27 대구 왕 뽈찜 (건물 -4.98)
		{ s0 = 140.4, s1 = 150.1, a0 = 3.16, a1 = 6.95, label = "Apron_30" }, -- 강남4길 30 (TeaShrub +7.32 회피)
		{ s0 = 152.1, s1 = 163.4, a0 = -4.48, a1 = -3.16, label = "Apron_29" }, -- 강남4길 29 (건물 -4.77)
		{ s0 = 164.4, s1 = 169.4, a0 = 3.16, a1 = 8.65, label = "Apron_34" }, -- 강남4길 34 (건물 +9.08, X_ECROSS 회피)
		{ s0 = 199.4, s1 = 213.0, a0 = 3.16, a1 = 6.35, label = "Apron_40" }, -- 강남4길 40 찐짬뽕 (건물 +6.67, d3_073 s<=198.6 회피)
		{ s0 = 216.6, s1 = 227.5, a0 = 3.16, a1 = 9.75, label = "Apron_Post" }, -- 안동강남동우체국 앞 (건물 +10.26, E_G5 회피)
	}
	for _, ap in apronSpecs do
		local sm = (ap.s0 + ap.s1) * 0.5
		local am = (ap.a0 + ap.a1) * 0.5
		local slen = ap.s1 - ap.s0
		local awid = ap.a1 - ap.a0
		local slab = boxAt(
			ap.label,
			segFrame(MAIN_LEG, sm, am, ROAD_TOP + 0.004),
			V(awid, 0.016, slen),
			APRON_CONC,
			CONCRETE,
			nil,
			false
		)
		slab.CastShadow = false
	end

	-- 흑황 고무 카스토퍼 (PAIRS/38.jpg 실측: 전면 주차 베이 2개 1조, 문·d3_073 완전 회피)
	local function wheelStop(s: number, across: number)
		local cf = segFrame(MAIN_LEG, s, across, ROAD_TOP + 0.055)
		boxAt("WheelStopBody", cf, V(0.15, 0.10, 0.58), INK, PLASTIC, nil, false)
		for _, dz in { -0.15, 0.15 } do
			local st = boxAt(
				"WheelStopBand",
				cf * CFrame.new(0, 0.012 * SPM, dz * SPM),
				V(0.156, 0.085, 0.11),
				YELLOW,
				PLASTIC,
				nil,
				false
			)
			st.CastShadow = false
		end
	end
	local wheelStopSpots: { { number } } = {
		{ 21.0, 7.25 }, -- 강남4길 2 대변회집 서측 주차 베이 (출입문 s=27.2 회피)
		{ 23.6, 7.25 },
		{ 33.8, 6.45 }, -- 강남4길 8 Sun Beauty 주차 베이
		{ 39.2, 6.45 },
		{ 142.2, 6.15 }, -- 강남4길 30 전면 주차 베이 (TeaShrub +7.32 회피)
		{ 148.0, 6.15 },
		{ 200.6, 5.55 }, -- 강남4길 40 전면 주차 베이 (출입문 s=203.4 회피, d3_073 회피)
		{ 206.4, 5.55 },
		{ 208.8, 5.55 },
		{ 219.2, 8.65 }, -- 안동강남동우체국 전면 주차 베이
		{ 222.0, 8.65 },
		{ 224.8, 8.65 },
	}
	for _, ws in wheelStopSpots do
		wheelStop(ws[1], ws[2])
	end

	-- 4) 콘크리트 배전주 + 황흑 안전반사띠 + 보안등(6-arg nightLight) + 도로 쪽 향한 '강남4길' 표지판
	local function hasPoleWithin(posM: Vector3, distM: number): boolean
		for _, ep in existingPoles do
			local dx = ep.X - posM.X
			local dz = ep.Z - posM.Z
			if dx * dx + dz * dz < distM * distM then
				return true
			end
		end
		return false
	end

	-- 도로명판: toRoad(-seg.right * sign(across))를 +Z(Back) 법선으로 고정해 반드시 차도 맞은편을 향하게 함
	local function addStreetSignOnPole(polePos: Vector3, toRoad: Vector3, labelText: string)
		local origin = V(polePos.X, 0, polePos.Z) * SPM
		local f: Dress.Face = {
			cf = CFrame.lookAt(origin, origin - toRoad * SPM),
			width = 1,
			parent = out,
		}
		-- 브래킷 암: 전주 중심(u=0)부터 표지판 뒤(u=0.90)까지 일체 연결(w=[-0.03..+0.03])
		Dress.box(
			f,
			"StreetSignArm",
			0.45,
			3.65,
			0,
			0.90,
			0.055,
			0.06,
			{ color = INK, material = METAL }
		)
		-- 파란 도로명판: w=0.045 (깊이 0.10 -> [-0.005..+0.095], 암과 3.5cm 겹침·틈 0, +Z면이 차도 직면)
		Dress.sign(f, 0.58, 3.65, 0.045, 0.94, 0.28, SIGN_BLUE, {
			{ text = labelText, color = WHITE, sy = 0.72 },
		}, { lit = false })
		count += 2
	end

	local poleSpecs: { { seg: Seg, s: number, across: number, signLabel: string? } } = {
		{ seg = MAIN_LEG, s = 15.0, across = -3.25, signLabel = "강남4길 →" },
		{ seg = MAIN_LEG, s = 48.0, across = -3.25, signLabel = nil },
		{ seg = MAIN_LEG, s = 92.0, across = -3.25, signLabel = "← 강남4길 →" },
		{ seg = MAIN_LEG, s = 155.0, across = 3.25, signLabel = "← 강남4길 →" },
		{ seg = MAIN_LEG, s = 224.0, across = 3.25, signLabel = "강남4길 →" },
		{ seg = WEST_SPUR, s = 23.5, across = -3.25, signLabel = nil },
		{ seg = EAST_CROSS, s = 24.5, across = -3.25, signLabel = nil },
		{ seg = EAST_CROSS, s = 74.0, across = -3.25, signLabel = nil },
	}
	for _, ps in poleSpecs do
		local p = segPoint(ps.seg, ps.s, ps.across)
		local toRoad = -ps.seg.right * math.sign(ps.across)
		if not hasPoleWithin(p, 9.5) then
			cylAt("G4UtilityPole", p, 0, 8.6, 0.24, POLE_CONC, CONCRETE, true)
			for k = 0, 3 do
				cylAt(
					"PoleSafetyWrap",
					p,
					0.95 + k * 0.28,
					0.24,
					0.265,
					if k % 2 == 0 then YELLOW else INK,
					METAL,
					false
				)
			end
			local armCf =
				CFrame.lookAt(V(p.X, 6.8, p.Z) * SPM, V(p.X + toRoad.X, 6.8, p.Z + toRoad.Z) * SPM)
			boxAt(
				"PoleCrossArm",
				CFrame.new(V(p.X, 8.1, p.Z) * SPM) * armCf.Rotation,
				V(1.3, 0.09, 0.09),
				rgb(92, 96, 102),
				METAL,
				nil,
				false
			)
			boxAt(
				"LampArm",
				armCf * CFrame.new(0, 0, -0.75 * SPM),
				V(0.07, 0.07, 1.5),
				rgb(138, 144, 150),
				METAL,
				nil,
				false
			)
			boxAt(
				"LampHousing",
				armCf * CFrame.new(0, 0.02 * SPM, -1.42 * SPM),
				V(0.28, 0.08, 0.52),
				rgb(104, 110, 118),
				METAL,
				nil,
				false
			)
			local lens = boxAt(
				"LampLens",
				armCf * CFrame.new(0, -0.04 * SPM, -1.42 * SPM),
				V(0.24, 0.04, 0.46),
				rgb(255, 240, 212),
				PLASTIC,
				nil,
				false
			)
			Geometry.nightLight(lens, Enum.NormalId.Bottom, 152, 16, 2.0, WARM_LIGHT)
			table.insert(existingPoles, p)
			if ps.signLabel then
				addStreetSignOnPole(p, toRoad, ps.signLabel)
			end
		elseif ps.signLabel then
			-- 기존 전신주가 9.5m 이내에 있어 배전주를 생략해도 표지판이 공중에 뜨지 않도록 전용 지주 세움
			cylAt("G4SignPost", p, 0, 3.85, 0.085, rgb(146, 152, 158), METAL, true)
			addStreetSignOnPole(p, toRoad, ps.signLabel)
		end
	end

	-- 5) 주황색 볼록 도로반사경 2개소 (교차로 >= 10.5m, 차도 방향 직면, 브래킷 일체 연결) ---------
	local function convexMirror(seg: Seg, s: number, across: number, alongSign: number)
		local posM = segPoint(seg, s, across)
		local toRoad = -seg.right * math.sign(across)
		local faceDir = (toRoad + seg.dir * (alongSign * 0.55)).Unit
		cylAt("MirrorPole", posM, 0, 2.75, 0.085, ORANGE, METAL, true)
		for k = 0, 2 do
			cylAt("MirrorStripe", posM, 0.65 + k * 0.45, 0.2, 0.096, WHITE, METAL, false)
		end
		-- f.ZVector = faceDir (차도·진입 방향을 향함)
		local headPos = V(posM.X, 2.65, posM.Z) * SPM
		local f = CFrame.lookAt(headPos, headPos - faceDir * SPM)
		-- 지주와 거울 후드 연결 브래킷 (틈 0)
		boxAt(
			"MirrorBracket",
			f * CFrame.new(0, 0, 0.03 * SPM),
			V(0.08, 0.08, 0.14),
			INK,
			METAL,
			nil,
			false
		)
		local hood = boxAt(
			"MirrorHood",
			f * CFrame.new(0, 0, 0.09 * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			V(0.14, 0.66, 0.66),
			ORANGE,
			METAL,
			nil,
			false
		)
		hood.Shape = Enum.PartType.Cylinder
		local lens = boxAt(
			"MirrorLens",
			f * CFrame.new(0, 0, 0.15 * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			V(0.04, 0.56, 0.56),
			rgb(186, 204, 214),
			METAL,
			nil,
			false
		)
		lens.Shape = Enum.PartType.Cylinder
		lens.Reflectance = 0.45
	end
	convexMirror(MAIN_LEG, 51.5, 3.28, 1) -- WEST_SPUR T교차로 서남 시야 확보
	convexMirror(MAIN_LEG, 168.5, -3.28, 1) -- EAST_CROSS 4거리 북서 시야 확보

	-- 6) 가게 변 생활감 소품: 목재 피크닉 벤치(40 동측), 도기 화분+PBR 관목, 주황 라바콘 --------------
	-- 40 동측 에이프런 모퉁이(s=211.2, across=+5.15: 40 출입문 s=203.4·d3_073·건물 +6.67 모두 회피)
	do
		local bCf = segFrame(MAIN_LEG, 211.2, 5.15, ROAD_TOP + 0.01)
		-- 상판 (높이 0.72m)
		boxAt(
			"PicnicTableTop",
			bCf * CFrame.new(0, 0.72 * SPM, 0),
			V(0.66, 0.055, 1.38),
			WOOD_WARM,
			WOOD,
			nil,
			true
		)
		-- 좌우 벤치 좌판 (높이 0.43m)
		for _, dx in { -0.52, 0.52 } do
			boxAt(
				"PicnicBenchSeat",
				bCf * CFrame.new(dx * SPM, 0.43 * SPM, 0),
				V(0.24, 0.045, 1.38),
				WOOD_WARM,
				WOOD,
				nil,
				true
			)
		end
		-- 목재 다리 프레임 2쌍 (가로보가 좌판 밑면 0.408m와 1cm 겹쳐 빈틈 없이 지지)
		for _, dz in { -0.48, 0.48 } do
			boxAt(
				"PicnicFrameBase",
				bCf * CFrame.new(0, 0.385 * SPM, dz * SPM),
				V(1.24, 0.065, 0.07),
				WOOD_WARM,
				WOOD,
				nil,
				false
			)
			for _, dx in { -0.26, 0.26 } do
				boxAt(
					"PicnicLeg",
					bCf * CFrame.new(dx * SPM, 0.36 * SPM, dz * SPM),
					V(0.07, 0.72, 0.07),
					WOOD_WARM,
					WOOD,
					nil,
					false
				)
			end
			for _, dx in { -0.52, 0.52 } do
				boxAt(
					"PicnicSeatLeg",
					bCf * CFrame.new(dx * SPM, 0.21 * SPM, dz * SPM),
					V(0.065, 0.42, 0.065),
					WOOD_WARM,
					WOOD,
					nil,
					false
				)
			end
		end
	end

	-- 도기/플라스틱 화분 + PBR MeshTemplates.placeShrub (구형 관목 0건, 모든 출입문·건물 회피)
	local potSpecs: {
		{
			s: number,
			across: number,
			potCol: Color3,
			folCol: Color3,
			kind: MeshTemplates.ShrubKind,
			scale: number,
		}
	} =
		{
			{
				s = 29.4,
				across = 6.90,
				potCol = TERRACOTTA,
				folCol = rgb(78, 118, 56),
				kind = "pot_plant",
				scale = 0.85,
			}, -- 2 동측 모퉁이
			{
				s = 41.8,
				across = 6.10,
				potCol = POT_DARK,
				folCol = rgb(84, 122, 60),
				kind = "boxwood",
				scale = 0.80,
			}, -- 8 동측
			{
				s = 73.6,
				across = -3.62,
				potCol = TERRACOTTA,
				folCol = rgb(184, 88, 124),
				kind = "azalea",
				scale = 0.72,
			}, -- 13 앞 서측 (Park_254_2 회피)
			{
				s = 79.4,
				across = -3.62,
				potCol = TERRACOTTA,
				folCol = rgb(76, 116, 56),
				kind = "boxwood",
				scale = 0.72,
			}, -- 13 앞 동측 (Park_254_2 회피)
			{
				s = 81.0,
				across = 4.28,
				potCol = POT_DARK,
				folCol = rgb(80, 118, 58),
				kind = "fern",
				scale = 0.78,
			}, -- 16 서측
			{
				s = 148.8,
				across = -4.18,
				potCol = TERRACOTTA,
				folCol = rgb(76, 116, 56),
				kind = "pot_plant",
				scale = 0.82,
			}, -- 27 대구 왕 뽈찜 동측
			{
				s = 149.8,
				across = -4.18,
				potCol = POT_DARK,
				folCol = rgb(88, 126, 62),
				kind = "boxwood",
				scale = 0.78,
			}, -- 27 동측 쌍화분
			{
				s = 212.5,
				across = 5.45,
				potCol = TERRACOTTA,
				folCol = rgb(188, 92, 128),
				kind = "azalea",
				scale = 0.82,
			}, -- 40 벤치 옆
			{
				s = 212.5,
				across = 4.65,
				potCol = POT_DARK,
				folCol = rgb(74, 114, 54),
				kind = "pot_plant",
				scale = 0.80,
			}, -- 40 벤치 옆
		}
	for idx, ps in potSpecs do
		local p = segPoint(MAIN_LEG, ps.s, ps.across)
		local potH = 0.36 * ps.scale
		local potD = 0.44 * ps.scale
		cylAt("ShopPlanterPot", p, ROAD_TOP + 0.01, potH, potD, ps.potCol, CONCRETE, true)
		placeShrub(
			"ShopPlanterFoliage_" .. tostring(idx),
			p,
			ROAD_TOP + 0.01 + potH - 0.04,
			V(0.58 * ps.scale, 0.56 * ps.scale, 0.58 * ps.scale),
			ps.folCol,
			ps.kind,
			idx * 0.9
		)
	end

	-- 주황 라바콘 (불법 주차 방지용: 필로티·가게 에이프런 모퉁이 6개소, 차도·문 밖)
	local coneSpots: { { number } } = {
		{ 32.0, 3.62 }, -- 8 서측 모퉁이
		{ 72.8, 3.58 }, -- 14 필로티 서측 모퉁이
		{ 93.4, 3.58 }, -- 18 필로티 서측 모퉁이
		{ 152.6, -3.58 }, -- 29 서측 모퉁이
		{ 199.8, 3.62 }, -- 40 서측 모퉁이
		{ 217.2, 3.62 }, -- 우체국 앞 서측
	}
	for _, cs in coneSpots do
		local p = segPoint(MAIN_LEG, cs[1], cs[2])
		boxAt(
			"ConeBase",
			segFrame(MAIN_LEG, cs[1], cs[2], ROAD_TOP + 0.03),
			V(0.32, 0.04, 0.32),
			INK,
			PLASTIC,
			nil,
			false
		)
		cylAt("ConeLower", p, ROAD_TOP + 0.04, 0.28, 0.22, ORANGE, PLASTIC, false)
		cylAt("ConeBand", p, ROAD_TOP + 0.32, 0.11, 0.17, WHITE, PLASTIC, false)
		cylAt("ConeUpper", p, ROAD_TOP + 0.43, 0.18, 0.12, ORANGE, PLASTIC, false)
	end

	-- 7) 실측 3D 주차 차량 배치 (Vehicles.hasMesh 확인 후 Vehicles.parkedVehicle 호출) ----------------
	for _, sp in carSpecs do
		if Vehicles.hasMesh(sp.kind, 3) then
			local p = segPoint(sp.seg, sp.s, sp.across)
			local dir = if sp.flip then -sp.seg.dir else sp.seg.dir
			local origin = V(p.X, ROAD_TOP, p.Z) * SPM
			local cf = CFrame.lookAt(origin, origin + dir * SPM)
			Vehicles.parkedVehicle(sp.kind, sp.seed, cf, out, 3)
			count += 5
		end
	end

	return count
end
