--!strict
-- 강남3길 외부 도로 생활감·가로시설물 (BACKLOG H7 Wave 2).
-- 근거: 네이버 거리뷰 2026-04 (동서구간 8장: VfN3M9·RHwKNi·y8TIdg·0J4OFN·LOo5UX·BfEQFJ·KeNeuY·wzldrv;
--   남북구간 8장: dO4D_d·toi-3O·D3HC3w·kqtX3A·wJJEwJ·rcHduw·OpvV6l·Nr5NrM).
-- 원칙:
--   * 실물에 인도가 없는 5.5m(동서)·7.0m(남북) 이면도로(flush asphalt + L형 측구)이므로
--     중블록의 비실재 보도·연석·주차구획선·임의 Streetscape 담장/화분만 정리한다
--     (8개 교차로 보호 반경 10.0~13.0m 이내는 Claude H8 소유로 일절 건드리지 않는다).
--   * Park_254_2(강남1공원, NeighborhoodParks.luau 소유), 강남3길 14개 랜드마크 및 인접 건물,
--     모든 VacantLots(lot_254_4·lot_255_5·d3_033·d3_060·yard_019/020/022/056/068/083·lot_262_n216)와
--     0건 겹침을 유지한다.
--   * 구형 관목 0건(MeshTemplates.placeShrub 전용), 전주 중복검사(Streetscape + StreetLights 전구간),
--     모든 도로명판(+Z 법선) 차도 정면 지향, 과속방지턱 2기(남북구간 실측) Dress.weld 용접.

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
local PLASTIC = Enum.Material.SmoothPlastic
local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)

local WHITE = rgb(242, 242, 238)
local INK = rgb(34, 36, 40)
local ORANGE = rgb(222, 74, 32)
local YELLOW = rgb(224, 182, 42)
local SIGN_BLUE = rgb(26, 72, 134)
local BRICK_RED = rgb(148, 86, 68)
local APRON_CONC = rgb(188, 186, 180)

type Seg = {
	name: string,
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	right: Vector3, -- 진행 방향(a->b) 기준 오른쪽 법선
	len: number,
	halfW: number,
}

local function makeSeg(
	name: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	widthM: number
): Seg
	local a = V(x0, 0, z0)
	local b = V(x1, 0, z1)
	local d = b - a
	local len = d.Magnitude
	local dir = d / len
	local right = V(-dir.Z, 0, dir.X)
	return { name = name, a = a, b = b, dir = dir, right = right, len = len, halfW = widthM * 0.5 }
end

-- Data/RoadNetwork.luau 강남3길 검증 2개 교차 축
-- EW_LEG: L=243.38m, w=5.5m, dir=E(+0.993,-0.116), +right=S(+0.116,+0.993), -right=N
-- NS_LEG: L=148.56m, w=7.0m, dir=S(+0.115,+0.993), +right=W(-0.993,+0.115), -right=E
local EW_LEG = makeSeg("EW_LEG", 94.83, -175.12, 336.56, -203.44, 5.5)
local NS_LEG = makeSeg("NS_LEG", 212.29, -237.24, 229.31, -89.66, 7.0)
local ALL_SEGS: { Seg } = { EW_LEG, NS_LEG }

-- 8개 교차로 보호 구역(반경 이내는 Claude H8 소유로 정리·배치 금지)
type JunctionGuard = { x: number, z: number, r: number }
local JUNCTIONS: { JunctionGuard } = {
	{ x = 94.83, z = -175.12, r = 12.5 }, -- J_W (강남1길 w=14m)
	{ x = 158.09, z = -182.53, r = 10.0 }, -- J_G4W (강남4길 서지선 w=5.5m)
	{ x = 217.79, z = -189.53, r = 10.5 }, -- J_CROSS (강남3길 동서×남북 4거리)
	{ x = 274.60, z = -196.18, r = 10.0 }, -- J_G4E (강남4길 동지선 w=5.5m)
	{ x = 336.56, z = -203.44, r = 12.5 }, -- J_E (강남5길 w=14m)
	{ x = 212.29, z = -237.24, r = 11.5 }, -- J_N (강남2길 w=9.5m)
	{ x = 223.25, z = -142.23, r = 10.5 }, -- J_NS_G4 (강남4길 w=7m)
	{ x = 229.31, z = -89.66, r = 13.0 }, -- J_S (강남5길 w=15m / 강남7길)
}

local STRIP_NAMES = {
	"^Sidewalk",
	"^Curb$",
	"^CurbCracked",
	"^CurbChipped",
	"^CurbLowered",
	"^CurbRamp",
	"^TactilePaving",
	"^CenterLine",
	"^EdgeLine",
	"^Crosswalk",
	"^StopLine",
	"^ParkingBox",
	"^ParkingBanDash",
	"^FlexBollard",
	"^Bollard",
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
	"^YardConcrete",
	"^YardGrass",
	"^YardDirt",
	"^PotPlant",
	"^Planter",
	"^StreetPot",
	"^FlowerPot",
}

local function matchesAny(name: string, list: { string }): boolean
	for _, pat in list do
		if string.find(name, pat) then
			return true
		end
	end
	return false
end

local function nearJunction(posM: Vector3, extraM: number?): boolean
	local pad = extraM or 0
	for _, j in JUNCTIONS do
		local dx = posM.X - j.x
		local dz = posM.Z - j.z
		local r = j.r + pad
		if dx * dx + dz * dz < r * r then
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

-- 전체 세그먼트 구간(교차로 포함) 투영: 전주 중복 스캔 전용
local function distToGangnam3Full(posM: Vector3): (boolean, number, Seg?, number)
	local best = 9999
	local bestSeg: Seg? = nil
	local bestAc = 0
	for _, seg in ALL_SEGS do
		local rel = V(posM.X - seg.a.X, 0, posM.Z - seg.a.Z)
		local s = rel:Dot(seg.dir)
		if s >= -2.0 and s <= seg.len + 2.0 then
			local ac = rel:Dot(seg.right)
			local d = math.abs(ac)
			if d < best then
				best = d
				bestSeg = seg
				bestAc = ac
			end
		end
	end
	return best <= 6.8, best, bestSeg, bestAc
end

local function hasGangnam3RoadAncestor(inst: Instance): boolean
	local cur: Instance? = inst.Parent
	while cur do
		if string.find(cur.Name, "강남3길") then
			return true
		end
		cur = cur.Parent
	end
	return false
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam3Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam3Street"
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

	-- 수직 원기둥 헬퍼(Roblox Cylinder 축 = local X -> Size.X = 높이 h, CFrame.Angles(0,0,pi/2))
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
		local cf = CFrame.new(V(posM.X, baseY + h * 0.5, posM.Z) * SPM)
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
			role = "Gangnam3Shrub",
			name = name,
			canCollide = false,
			castShadow = sizeM.Y > 0.45,
		})
		count += added
	end

	-- ── 0) 전주 중복 전구간 스캔(Streetscape + StreetLights) 및 중블록 비실재 키트 정리 ──────
	local existingPoles: { Vector3 } = {}
	local toRemove: { Instance } = {}

	local function scanPoleContainer(container: Instance?, allowStrip: boolean)
		if not container then
			return
		end
		for _, d in container:GetDescendants() do
			if not d:IsA("BasePart") or d:IsDescendantOf(out) then
				continue
			end
			local posM = d.Position / SPM
			local onG3, lat = distToGangnam3Full(posM)
			if not onG3 then
				continue
			end
			if
				string.find(d.Name, "UtilityPole")
				or string.find(d.Name, "StreetLamp")
				or d.Name == "LightPole"
				or d.Name == "LampLens"
				or d.Name == "PoleLampLens"
			then
				table.insert(existingPoles, V(posM.X, 0, posM.Z))
				continue
			end
			if not allowStrip or nearJunction(posM) then
				continue
			end
			if hasGangnam3RoadAncestor(d) and lat <= 5.8 then
				local role = d:GetAttribute("Role")
				if
					matchesAny(d.Name, STRIP_NAMES)
					or role == "StreetSidewalk200"
					or role == "StreetCurbGranite"
					or role == "TactilePaving"
					or role == "Planter"
					or role == "Bollard"
				then
					table.insert(toRemove, d)
				end
			end
		end
	end

	scanPoleContainer(district:FindFirstChild("Streetscape"), true)
	scanPoleContainer(district:FindFirstChild("StreetLights"), false)
	for _, d in toRemove do
		if d.Parent then
			d:Destroy()
		end
	end

	-- 실측 주차 차량 목록(모든 8개 교차로 >= 12.5m, 모든 건물·출입문·Park_254_2·VacantLots 비충돌,
	-- 동서 5.5m 구간은 좌우 교차 배치로 중앙 주행로 확보)
	type CarSpec = {
		seg: Seg,
		s: number,
		across: number,
		kind: Vehicles.VehicleKind,
		seed: number,
		flip: boolean,
	}
	local carSpecs: { CarSpec } = {
		-- EW-1 서측 구간 (VfN3M9:83 · RHwKNi:82 실측)
		{ seg = EW_LEG, s = 28.0, across = -1.72, kind = "sedan", seed = 3101, flip = true },
		{ seg = EW_LEG, s = 44.0, across = 1.72, kind = "van", seed = 3102, flip = false },
		-- EW-2 강남1공원 북변 구간 (y8TIdg:83 · 0J4OFN:82 실측, Park_254_2 울타리 +3.96m 밖 · NorthGate254 s=95.4..101.6 완전 회피)
		{ seg = EW_LEG, s = 84.5, across = 1.72, kind = "suv", seed = 3103, flip = false },
		{ seg = EW_LEG, s = 92.5, across = -1.72, kind = "compact", seed = 3104, flip = true },
		{ seg = EW_LEG, s = 105.5, across = 1.72, kind = "sedan", seed = 3105, flip = false },
		-- EW-3 중동 상가 구간 (LOo5UX:83 실측, 27·28·29·30·32 출입구 회피)
		{ seg = EW_LEG, s = 138.0, across = -1.72, kind = "suv", seed = 3106, flip = true },
		{ seg = EW_LEG, s = 147.0, across = 1.72, kind = "crossover", seed = 3107, flip = false },
		{ seg = EW_LEG, s = 161.5, across = 1.72, kind = "sedan", seed = 3108, flip = true },
		-- EW-4 동측 구간 (KeNeuY:82 · wzldrv:263 실측, lot_255_5 · d3_033(+3.60m) 비충돌)
		{ seg = EW_LEG, s = 199.0, across = -1.72, kind = "sedan", seed = 3109, flip = true },
		{ seg = EW_LEG, s = 207.5, across = 1.72, kind = "taxi", seed = 3110, flip = false },
		{ seg = EW_LEG, s = 217.5, across = -1.72, kind = "suv", seed = 3111, flip = false },
		-- NS-1 북측 구간 (dO4D_d:171 · toi-3O:172 실측)
		{ seg = NS_LEG, s = 22.5, across = -2.35, kind = "sedan", seed = 3201, flip = true },
		{ seg = NS_LEG, s = 27.5, across = 2.35, kind = "suv", seed = 3202, flip = false },
		-- NS-2 강남1공원 동변 구간 (D3HC3w:174 · kqtX3A:173 · wJJEwJ:353 실측, Park_254_2 +4.91m 밖 · EastGate254 s=62.1..69.1 및 과속방지턱 79.5 완전 회피)
		{ seg = NS_LEG, s = 65.5, across = -2.35, kind = "compact_box", seed = 3204, flip = true },
		{ seg = NS_LEG, s = 73.2, across = 2.35, kind = "suv", seed = 3203, flip = false },
		-- NS-3 남측 상가 구간 (OpvV6l:172 · Nr5NrM:353 실측, 흰 포터·세단)
		{ seg = NS_LEG, s = 120.5, across = -2.35, kind = "sedan", seed = 3205, flip = true },
		{ seg = NS_LEG, s = 125.5, across = 2.35, kind = "porter", seed = 3206, flip = false },
	}

	-- 기존 무작위 CurbParkedVehicles 중 강남3길 실측 차량·교차로·과속방지턱·Park_254_2 출입구와 겹치는 것 정리
	local speedHumpS = { 79.5, 110.5 }
	local parkGateClearSpots: { Vector3 } = {
		segPoint(EW_LEG, 98.47, 2.0), -- Park_254_2 NorthGate254 (붉은벽돌 계단 진입구)
		segPoint(NS_LEG, 65.61, 2.5), -- Park_254_2 EastGate254 (동측 분리수거장 진입구)
	}
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local posM = m:GetPivot().Position / SPM
			local onG3 = distToGangnam3Full(posM)
			if not onG3 then
				continue
			end
			local drop = nearJunction(posM, 1.5)
			if not drop then
				for _, gp in parkGateClearSpots do
					if (posM.X - gp.X) ^ 2 + (posM.Z - gp.Z) ^ 2 < 30.25 then
						drop = true
						break
					end
				end
			end
			if not drop then
				for _, hs in speedHumpS do
					local hp = segPoint(NS_LEG, hs, 0)
					if (posM.X - hp.X) ^ 2 + (posM.Z - hp.Z) ^ 2 < 30.25 then
						drop = true
						break
					end
				end
			end
			if not drop then
				for _, sp in carSpecs do
					local cp = segPoint(sp.seg, sp.s, sp.across)
					if (posM.X - cp.X) ^ 2 + (posM.Z - cp.Z) ^ 2 < 36.0 then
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

	-- ── 1) 실측 3D 노상 주차 차량 배치 ──────────────────────────────────────────────────────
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

	-- ── 2) L형 측구 빗물받이 격자 · 원형 맨홀 · 남북구간 과속방지턱 2기 ──────────────────────
	local grateCol = rgb(72, 74, 78)
	local drainSpots: { { seg: Seg, s: number, across: number } } = {
		{ seg = EW_LEG, s = 22.0, across = -2.55 },
		{ seg = EW_LEG, s = 42.0, across = 2.55 },
		{ seg = EW_LEG, s = 82.0, across = -2.55 },
		{ seg = EW_LEG, s = 104.0, across = 2.55 },
		{ seg = EW_LEG, s = 144.0, across = -2.55 },
		{ seg = EW_LEG, s = 165.0, across = 2.55 },
		{ seg = EW_LEG, s = 198.0, across = 2.55 },
		{ seg = EW_LEG, s = 220.0, across = -2.55 },
		{ seg = NS_LEG, s = 20.0, across = 3.25 },
		{ seg = NS_LEG, s = 68.0, across = -3.25 },
		{ seg = NS_LEG, s = 83.0, across = 3.25 },
		{ seg = NS_LEG, s = 118.0, across = 3.25 },
	}
	for _, ds in drainSpots do
		local cf = segFrame(ds.seg, ds.s, ds.across, ROAD_TOP + 0.004)
		local g = boxAt("DrainGrate", cf, V(0.42, 0.020, 0.62), grateCol, METAL, nil, false)
		g.CastShadow = false
	end

	local manholeSpots: { { seg: Seg, s: number, across: number } } = {
		{ seg = EW_LEG, s = 34.0, across = 0.25 },
		{ seg = EW_LEG, s = 92.0, across = -0.2 },
		{ seg = EW_LEG, s = 152.0, across = 0.25 },
		{ seg = EW_LEG, s = 210.0, across = -0.2 },
		{ seg = NS_LEG, s = 28.0, across = 0.35 },
		{ seg = NS_LEG, s = 69.0, across = -0.3 },
		{ seg = NS_LEG, s = 122.0, across = 0.25 },
	}
	for _, ms in manholeSpots do
		local p = segPoint(ms.seg, ms.s, ms.across)
		local mh =
			cylAt("ManholeCover", p, ROAD_TOP - 0.002, 0.016, 0.68, rgb(80, 82, 86), METAL, false)
		mh.CastShadow = false
	end

	-- 남북구간 실측 황백 줄무늬 과속방지턱 2기 (D3HC3w:174 · wJJEwJ:353 · rcHduw:173 실측)
	-- Dress.weld 로 황색/백색 줄무늬를 각각 단일 파트로 용접해 파트 수를 최소화한다.
	local function addSpeedHump(seg: Seg, sCenter: number)
		local humpW = 6.2 -- 차도 폭 7.0m 안쪽(±3.1m)
		local humpL = 2.4
		local baseH = 0.055
		local baseCf = segFrame(seg, sCenter, 0, ROAD_TOP + baseH * 0.5 - 0.004)
		local base = boxAt(
			"SpeedHumpBase",
			baseCf,
			V(humpW, baseH, humpL),
			rgb(62, 64, 68),
			CONCRETE,
			nil,
			false
		)
		base.CastShadow = false

		local bands = 9
		local step = humpW / bands
		local bandW = step - 0.06
		local yellowParts: { BasePart } = {}
		local whiteParts: { BasePart } = {}
		for i = 0, bands - 1 do
			local ac = -humpW * 0.5 + step * (i + 0.5)
			local stripe = Instance.new("Part")
			stripe.Anchored = true
			stripe.CanCollide = false
			stripe.CanTouch = false
			stripe.CastShadow = false
			stripe.Size = V(bandW, 0.02, humpL - 0.14) * SPM
			stripe.CFrame = segFrame(seg, sCenter, ac, ROAD_TOP + baseH + 0.002)
			stripe.Parent = out
			if i % 2 == 0 then
				table.insert(yellowParts, stripe)
			else
				table.insert(whiteParts, stripe)
			end
		end
		local yLook: Dress.Look = { color = rgb(230, 184, 34), material = PLASTIC }
		local wLook: Dress.Look = { color = WHITE, material = PLASTIC }
		local yUnion = Dress.weld(yellowParts, "SpeedHumpYellow", yLook)
		yUnion.CanCollide = false
		yUnion.CastShadow = false
		yUnion.Parent = out
		count += 1
		local wUnion = Dress.weld(whiteParts, "SpeedHumpWhite", wLook)
		wUnion.CanCollide = false
		wUnion.CastShadow = false
		wUnion.Parent = out
		count += 1
	end

	for _, hs in speedHumpS do
		addSpeedHump(NS_LEG, hs)
	end

	-- ── 3) 실측 상가 전면부 포장(28·30 콘크리트 앞마당 + 32 어탕칼국수 적갈색 벽돌 앞마당) ────
	-- 근거: LOo5UX:83 · BfEQFJ:84 (교차로·건물 외벽 >= 0.3m · d3_060 비충돌)
	local aprons: {
		{
			name: string,
			s0: number,
			s1: number,
			ac0: number,
			ac1: number,
			top: number,
			color: Color3,
			mat: Enum.Material,
			variant: string?,
		}
	} =
		{
			{
				name = "Shop28Forecourt",
				s0 = 142.2,
				s1 = 151.8,
				ac0 = 3.55,
				ac1 = 8.40,
				top = 0.174,
				color = APRON_CONC,
				mat = CONCRETE,
				variant = nil,
			},
			{
				name = "Shop30Forecourt",
				s0 = 153.6,
				s1 = 164.8,
				ac0 = 3.55,
				ac1 = 8.25,
				top = 0.174,
				color = APRON_CONC,
				mat = CONCRETE,
				variant = nil,
			},
			{
				-- 강남3길 32 어탕칼국수 적갈색 벽돌 앞마당 (J_G4E 중심에서 모든 꼭짓점 >= 9.6m 이격)
				name = "Shop32BrickApron",
				s0 = 166.8,
				s1 = 172.6,
				ac0 = 4.80,
				ac1 = 8.58,
				top = 0.178,
				color = BRICK_RED,
				mat = Enum.Material.Brick,
				variant = nil,
			},
		}
	for _, ap in aprons do
		local sm = (ap.s0 + ap.s1) * 0.5
		local acm = (ap.ac0 + ap.ac1) * 0.5
		local lenS = ap.s1 - ap.s0
		local lenAc = ap.ac1 - ap.ac0
		local thick = ap.top + 0.04 -- y = -0.04m 까지 Ground 아래로 매입(부유 0mm)
		local cf = segFrame(EW_LEG, sm, acm, ap.top - thick * 0.5)
		local pad = boxAt(ap.name, cf, V(lenAc, thick, lenS), ap.color, ap.mat, ap.variant, true)
		pad.CastShadow = false
	end

	-- ── 4) 콘크리트 배전주 · 황흑 안전반사띠 · 변압기 · 보안등 · 파란 '강남3길' 도로명판 ────────
	local function findNearestPole(posM: Vector3, distM: number): Vector3?
		local best: Vector3? = nil
		local bestD2 = distM * distM
		for _, ep in existingPoles do
			local dx = ep.X - posM.X
			local dz = ep.Z - posM.Z
			local d2 = dx * dx + dz * dz
			if d2 < bestD2 then
				bestD2 = d2
				best = ep
			end
		end
		return best
	end

	-- 도로명판은 Dress.sign 의 +Z(Back) 법선이 차도 중심을 정면(dot = +1.0)으로 바라보도록 배치한다.
	-- 브라켓 암(StreetSignArm)은 전주 중심을 관통(u = -0.08..+0.60)하고 간판판(w = +0.01..+0.11)과
	-- 1.5cm 겹쳐 공중 부유 틈을 0mm 로 유지한다.
	local function addStreetSignOnPole(
		polePos: Vector3,
		seg: Seg,
		sideSign: number,
		labelText: string
	)
		local faceDir = -seg.right * sideSign -- 도로 중앙 방향 단위벡터
		local yawRad = math.atan2(faceDir.X, faceDir.Z)
		local f: Dress.Face = {
			cf = CFrame.new(V(polePos.X, 0, polePos.Z) * SPM) * CFrame.Angles(0, yawRad, 0),
			width = 1,
			parent = out,
		}
		Dress.box(
			f,
			"StreetSignArm",
			0.26,
			3.65,
			0,
			0.68,
			0.05,
			0.05,
			{ color = INK, material = METAL }
		)
		Dress.sign(f, 0.50, 3.65, 0.06, 0.96, 0.28, SIGN_BLUE, {
			{ text = labelText, color = WHITE, sy = 0.72 },
		}, { lit = false })
		count += 2
	end

	type PoleSpec = {
		seg: Seg,
		s: number,
		across: number,
		transformer: boolean?,
		signLabel: string?,
	}
	local poleSpecs: { PoleSpec } = {
		-- 동서 구간(5.5m) 전주 6기 (23m · 151.5m · 224m 파란 강남3길 도로명판 부착)
		{ seg = EW_LEG, s = 23.0, across = -3.15, signLabel = "강남3길 →" },
		{ seg = EW_LEG, s = 48.0, across = 3.15 },
		{ seg = EW_LEG, s = 82.0, across = -3.15, transformer = true },
		{ seg = EW_LEG, s = 105.5, across = -3.15 },
		{ seg = EW_LEG, s = 151.0, across = -3.15, signLabel = "← 강남3길 →" },
		{ seg = EW_LEG, s = 166.0, across = 3.25 },
		{ seg = EW_LEG, s = 196.0, across = 3.15 },
		{ seg = EW_LEG, s = 224.0, across = -3.15, signLabel = "← 강남3길" },
		-- 남북 구간(7.0m) 전주 3기 (15.5m · 116.5m 파란 강남3길 도로명판 부착, 61.5m 변압기 주상전주)
		{ seg = NS_LEG, s = 15.5, across = 3.95, signLabel = "← 강남3길" },
		{ seg = NS_LEG, s = 61.5, across = 3.95, transformer = true },
		{ seg = NS_LEG, s = 116.5, across = -3.95, signLabel = "← 강남3길" },
	}

	for _, ps in poleSpecs do
		local p = segPoint(ps.seg, ps.s, ps.across)
		local existingPole = findNearestPole(p, 10.0)
		local mountPos: Vector3? = nil
		local mountSide = math.sign(ps.across)

		if not existingPole then
			cylAt("G3UtilityPole", p, 0, 8.6, 0.24, rgb(164, 162, 158), CONCRETE, true)
			-- 황흑 안전 반사 띠(VfN3M9 · dO4D_d · D3HC3w 실측)
			for k = 0, 3 do
				cylAt(
					"PoleSafetyWrap",
					p,
					0.95 + k * 0.28,
					0.24,
					0.268,
					if k % 2 == 0 then YELLOW else INK,
					METAL,
					false
				)
			end
			-- 상단 완금 + 차도 쪽 보안등 암 & LED 등기구 (암이 전주 중심에서 시작, 램프와 1.5cm 결합)
			local armDir = -ps.seg.right * mountSide
			local armCf =
				CFrame.lookAt(V(p.X, 6.8, p.Z) * SPM, V(p.X + armDir.X, 6.8, p.Z + armDir.Z) * SPM)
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
			local lens = boxAt(
				"LampLens",
				armCf * CFrame.new(0, -0.05 * SPM, -1.42 * SPM),
				V(0.24, 0.06, 0.48),
				rgb(255, 240, 212),
				PLASTIC,
				nil,
				false
			)
			Geometry.nightLight(lens, Enum.NormalId.Bottom, 148, 15, 1.9, rgb(255, 236, 204))
			-- 주상 변압기(D3HC3w:174 · y8TIdg:83 실측: 도로 바깥쪽 지지 브라켓 결합)
			if ps.transformer then
				local txDir = ps.seg.dir
				local txPos = p + txDir * 0.36
				boxAt(
					"TransformerBracket",
					CFrame.lookAt(
						V((p.X + txPos.X) * 0.5, 6.25, (p.Z + txPos.Z) * 0.5) * SPM,
						V(txPos.X, 6.25, txPos.Z) * SPM
					),
					V(0.12, 0.10, 0.42),
					rgb(84, 88, 94),
					METAL,
					nil,
					false
				)
				cylAt("PoleTransformer", txPos, 5.85, 0.82, 0.48, rgb(126, 130, 136), METAL, false)
			end
			table.insert(existingPoles, p)
			mountPos = p
		elseif not nearJunction(existingPole) then
			local rel = V(existingPole.X - ps.seg.a.X, 0, existingPole.Z - ps.seg.a.Z)
			local epAc = rel:Dot(ps.seg.right)
			if math.abs(epAc) >= ps.seg.halfW - 0.1 then
				mountPos = existingPole
				mountSide = math.sign(epAc)
			end
		end

		if ps.signLabel and mountPos then
			addStreetSignOnPole(mountPos, ps.seg, mountSide, ps.signLabel)
		end
	end

	-- ── 5) 남북구간 주황 볼록 도로반사경 2기 (교차로 12m 밖 시야 확보 지점) ───────────────────
	local function convexMirror(posM: Vector3, faceDir: Vector3)
		local yawRad = math.atan2(faceDir.X, faceDir.Z)
		cylAt("MirrorPole", posM, 0, 2.75, 0.085, ORANGE, METAL, true)
		for k = 0, 2 do
			cylAt("MirrorStripe", posM, 0.65 + k * 0.45, 0.2, 0.096, WHITE, METAL, false)
		end
		local f = CFrame.new(V(posM.X, 2.65, posM.Z) * SPM) * CFrame.Angles(0, yawRad, 0)
		local hood = boxAt(
			"MirrorHood",
			f * CFrame.new(0, 0, 0.05 * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			V(0.14, 0.66, 0.66),
			ORANGE,
			METAL,
			nil,
			false
		)
		hood.Shape = Enum.PartType.Cylinder
		local lens = boxAt(
			"MirrorLens",
			f * CFrame.new(0, 0, 0.115 * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			V(0.03, 0.56, 0.56),
			rgb(186, 204, 214),
			METAL,
			nil,
			false
		)
		lens.Shape = Enum.PartType.Cylinder
		lens.Reflectance = 0.45
	end

	-- NS-1 동측(s=35.5, J_CROSS 12.5m 북측): 남서 차도 방향 지향
	convexMirror(segPoint(NS_LEG, 35.5, -3.95), (NS_LEG.dir + NS_LEG.right).Unit)
	-- NS-3 서측(s=132.5, J_S 16.1m 북측): 북동 차도 방향 지향
	convexMirror(segPoint(NS_LEG, 132.5, 3.95), (-NS_LEG.dir - NS_LEG.right).Unit)

	-- ── 6) 실측 노변 생활 소품: 주황 라바콘(32 앞마당·5번지·남북구간) & 테라코타/콘크리트 화분 ─
	local coneSpots: { Vector3 } = {
		-- 강남3길 5 서측 모서리 (RHwKNi:82 실측)
		segPoint(EW_LEG, 34.5, -3.05),
		segPoint(EW_LEG, 35.4, -3.05),
		-- 강남3길 32 어탕칼국수 벽돌 앞마당(ac=4.80..8.58, top=0.178m) 위 가장자리 3기 (BfEQFJ:84 실측)
		segPoint(EW_LEG, 167.4, 5.05),
		segPoint(EW_LEG, 169.4, 5.05),
		segPoint(EW_LEG, 171.4, 5.05),
		-- 남북구간 서측 노견 2기 (OpvV6l:172 실측)
		segPoint(NS_LEG, 115.0, 3.85),
		segPoint(NS_LEG, 116.0, 3.85),
	}
	for _, cp in coneSpots do
		boxAt(
			"ConeBase",
			CFrame.new(V(cp.X, ROAD_TOP + 0.015, cp.Z) * SPM),
			V(0.32, 0.06, 0.32),
			ORANGE,
			PLASTIC,
			nil,
			false
		)
		cylAt("TrafficCone", cp, ROAD_TOP + 0.035, 0.56, 0.16, ORANGE, PLASTIC, false)
		cylAt("ConeReflect", cp, ROAD_TOP + 0.34, 0.12, 0.172, WHITE, PLASTIC, false)
	end

	-- 실사 PBR 화분 소품(MeshTemplates.placeShrub 전용, 구형 0건, 건물·출입문·Park_254_2·VacantLots 이격)
	type PotSpec = {
		pos: Vector3,
		potCol: Color3,
		leafCol: Color3,
		kind: MeshTemplates.ShrubKind,
	}
	local potSpecs: { PotSpec } = {
		{
			pos = segPoint(EW_LEG, 24.5, 3.35),
			potCol = rgb(156, 88, 60),
			leafCol = rgb(78, 122, 58),
			kind = "pot_plant",
		},
		{
			pos = segPoint(EW_LEG, 95.0, -3.35),
			potCol = rgb(154, 86, 58),
			leafCol = rgb(84, 124, 60),
			kind = "boxwood",
		},
		{
			pos = segPoint(EW_LEG, 96.4, -3.35),
			potCol = rgb(124, 122, 118),
			leafCol = rgb(188, 92, 126),
			kind = "azalea",
		},
		{
			pos = segPoint(EW_LEG, 141.4, -3.35),
			potCol = rgb(156, 88, 60),
			leafCol = rgb(80, 120, 56),
			kind = "fern",
		},
		{
			pos = segPoint(EW_LEG, 209.0, -3.45),
			potCol = rgb(122, 120, 116),
			leafCol = rgb(82, 122, 58),
			kind = "boxwood",
		},
		{
			pos = segPoint(EW_LEG, 210.4, -3.45),
			potCol = rgb(156, 88, 60),
			leafCol = rgb(76, 118, 56),
			kind = "pot_plant",
		},
		{
			pos = segPoint(NS_LEG, 118.2, -4.15),
			potCol = rgb(156, 88, 60),
			leafCol = rgb(84, 124, 60),
			kind = "boxwood",
		},
		{
			pos = segPoint(NS_LEG, 119.4, -4.15),
			potCol = rgb(122, 120, 116),
			leafCol = rgb(78, 120, 58),
			kind = "pot_plant",
		},
	}
	for _, pp in potSpecs do
		boxAt(
			"StreetPot",
			CFrame.new(V(pp.pos.X, ROAD_TOP + 0.17, pp.pos.Z) * SPM),
			V(0.36, 0.36, 0.36),
			pp.potCol,
			CONCRETE,
			nil,
			false
		)
		placeShrub(
			"StreetPotFoliage",
			pp.pos,
			ROAD_TOP + 0.30,
			V(0.55, 0.52, 0.55),
			pp.leafCol,
			pp.kind
		)
	end

	return count
end
