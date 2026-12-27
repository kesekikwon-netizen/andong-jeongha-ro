--!strict
-- 강남2길 외곽 도로 생활감·가로시설물 (BACKLOG H7).
-- 근거: 로컬 PAIRS 11종(강남2길 10·14·16·20·22·26·28·32·36·54·64) + 네이버 거리뷰 24장면
--   (p5zEOdWphNVdhBwnf9WLIA · p9IgjB6KkO2ACqy9fPAhkg · CXuj5mPQwy3ltD2Lkl2TQw ·
--    Oo5s9KDpLRrFm7DFo2xI3w · daEQkJfMAvd7HEE1P8nI-g · pbc4lrnkgTFjhnVrvlOuLQ ·
--    gE2sn_0sMc1PQTsx-QMKKg · qrrtBDpZ3PiIWqbori3sPw · cI3ZINoCzEGIp94vK-cobQ ·
--    Qqr16-dQIfCjfGb-2l4h4w · tffQWSgEw42s6KLCkz7yCg · UujytnIHiRDXLAtr7QXvbA ·
--    dONVmCVM0maQrsOpUzmdtA · 4lFR1kyjH17qC_1bh8H8tw · An3_gGb0zdbSfkEKhCjHxA).
--
-- 설계 계약:
--   1. Landmarks/init.luau 의 STREETS 훅 규약 `function(district: Instance): number` 를 따르며 멱등하다.
--   2. 실물에 보도가 존재하는 강남2길 본선(w=9.5, walk=2.80)과 남북지선(w=9.5, walk=2.75)은
--      기존 보도·연석을 보존하되, 모든 교차로(>= 10.0m, H8 클로드 관할) 바깥 중블록 보도만
--      실측 적갈색 인터로킹 블록(본선, rgb 138,102,94) / 웜그레이 석재 보도(지선, rgb 148,146,142)로 보정하고
--      비실재 잡동사니만 정리한다.
--   3. 북측 적벽돌 담장·차량 대문(x=110..201), 안동지원 석재 기둥+용접 철제 울타리(x=224..312, d3_043 회피),
--      소화전 적색 주정차 금지 연석·노란 보호틀(x=116), 14/28/39 앞마당, 가로수·화강석 수목보호틀,
--      배전주·보안등·도로 방향 '강남2길' 표지판, 빗물받이·맨홀, 실사 3D 노변 주차 차량 18대를
--      모든 건물·출입구·차고·정비베이·필로티·VacantLots·DistrictBounds(Z_MIN=-258)와 0건 충돌로 배치한다.
--   4. Dress.weld 의 look.color 는 엄격히 Color3 만 전달하며 구형 관목·전화·로고·번호판 0건.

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
local BRICK = Enum.Material.Brick
local PAVEMENT = Enum.Material.Pavement
local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)
local WALK_TOP = 0.33 -- Streetscape Util.WALK_TOP 보도 윗면(m)

local WHITE = rgb(242, 242, 238)
local INK = rgb(34, 36, 40)
local CHARCOAL = rgb(52, 56, 62)
local GRANITE = rgb(166, 164, 160)
local GRANITE_DARK = rgb(98, 100, 104)
local BRICK_RED = rgb(136, 72, 58)
local BRICK_WALK = rgb(138, 102, 94)
local STONE_WALK = rgb(148, 146, 142)
local APRON_COL = rgb(158, 156, 150)
local ORANGE = rgb(224, 74, 34)
local RED_HYDRANT = rgb(192, 42, 38)
local YELLOW = rgb(228, 184, 42)
local SIGN_BLUE = rgb(24, 72, 136)

type Seg = {
	name: string,
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	right: Vector3, -- 진행 방향(a->b) 기준 오른쪽 법선
	len: number,
	halfW: number,
	walkW: number,
}

local function makeSeg(
	name: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	width: number,
	walk: number
): Seg
	local a = V(x0, 0, z0)
	local b = V(x1, 0, z1)
	local d = b - a
	local len = d.Magnitude
	local dir = d / len
	local right = V(-dir.Z, 0, dir.X)
	return {
		name = name,
		a = a,
		b = b,
		dir = dir,
		right = right,
		len = len,
		halfW = width * 0.5,
		walkW = walk,
	}
end

-- Data/RoadNetwork.luau 강남2길 검증 구간(DistrictBounds Z_MIN=-258 내부)
-- MAIN_LEG: 동->서 진행, +right = 북측(적벽돌 담장·안동지원), -right = 남측(강남2길 10~36·강남3길 39)
local MAIN_LEG = makeSeg("MainLeg", 361.67, -254.67, 91.74, -223.17, 9.5, 2.80)
-- SPUR_NS: 북->남 진행, +right = 서측(54 법조타운·안동새마을금고·60-16), -right = 동측(64·4465·대원빌딩)
local SPUR_NS = makeSeg("SpurNS", 388.57, -256.36, 399.79, -159.49, 9.5, 2.75)

local ALL_SEGS: { Seg } = { MAIN_LEG, SPUR_NS }

-- 보호 교차로 중심(반경 10.0m 이내는 H8 클로드 관할이므로 보도 정리·시설 배치 일절 금지)
local JUNCTIONS: { Vector3 } = {
	V(91.74, 0, -223.17), -- 강남1길 × 강남2길 서단 교차로
	V(212.29, 0, -237.24), -- 강남2길 × 강남3길 × 북측지선 사거리
	V(330.66, 0, -251.05), -- 강남2길 × 강남5길 사거리
	V(388.57, 0, -256.36), -- 강남2길 본선 × 남북지선 상단 교차로
	V(399.79, 0, -159.49), -- 남북지선 × 강남5길 하단 교차로
	V(438.68, 0, -263.28), -- 강남2길 × 충효로 동단 교차로
}
local JUNC_CLEAR = 10.0

local STRIP_CLUTTER = {
	"^TrashBin",
	"^Signal",
	"^PedSignal",
	"^FlexBollard",
	"^Hydrant",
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

local function nearJunction(posM: Vector3, radius: number?): boolean
	local r = radius or JUNC_CLEAR
	local r2 = r * r
	for _, j in JUNCTIONS do
		local dx = posM.X - j.X
		local dz = posM.Z - j.Z
		if dx * dx + dz * dz < r2 then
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

local function projectOnGangnam2(posM: Vector3): (Seg?, number, number)
	local bestSeg: Seg? = nil
	local bestAbs = 9999
	local bestS = 0
	for _, seg in ALL_SEGS do
		local rel = V(posM.X - seg.a.X, 0, posM.Z - seg.a.Z)
		local s = rel:Dot(seg.dir)
		if s >= -2.0 and s <= seg.len + 2.0 then
			local lat = rel:Dot(seg.right)
			if math.abs(lat) < bestAbs then
				bestAbs = math.abs(lat)
				bestSeg = seg
				bestS = s
			end
		end
	end
	return bestSeg, bestS, bestAbs
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam2Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam2Street"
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
		p.Material = mat or Enum.Material.SmoothPlastic
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		count += 1
		return p
	end

	-- 수직 원기둥(Roblox Cylinder 축 = 로컬 X → Size.X = 높이, Z축 +90° 회전)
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
			* CFrame.Angles(0, 0, math.pi * 0.5)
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
		kind: MeshTemplates.ShrubKind?,
		yawRad: number?
	)
		local _, added = MeshTemplates.placeShrub(out, {
			positionM = V(posM.X, y, posM.Z),
			sizeM = sizeM,
			yawRad = yawRad or 0,
			color = color,
			kind = kind,
			role = "Gangnam2Shrub",
			name = name,
			canCollide = false,
			castShadow = sizeM.Y > 0.45,
		})
		count += added
	end

	local function placeTree(kind: string, posM: Vector3, y: number, h: number, yaw: number)
		local _, added = MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(posM.X, y, posM.Z),
				targetHeightM = h,
				yawRad = yaw,
				role = "Gangnam2Tree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
		count += added
	end

	-- 0) 기존 전봇대·가로등·가로수 전 구간 스캔(Streetscape + StreetLights) + 중블록 보도 색 보정 & 비실재 잡동사니 정리
	local existingPoles: { Vector3 } = {}
	local existingTrees: { Vector3 } = {}
	local toRemove: { Instance } = {}

	local function scanPolesIn(container: Instance?)
		if not container then
			return
		end
		for _, d in container:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			local seg, _, absLat = projectOnGangnam2(posM)
			if not seg or absLat > 9.5 then
				continue
			end
			if
				string.find(d.Name, "UtilityPole")
				or string.find(d.Name, "StreetLamp")
				or string.find(d.Name, "LightPole")
				or string.find(d.Name, "RoadLight")
			then
				table.insert(existingPoles, posM)
			elseif string.find(d.Name, "TreeTrunk") or string.find(d.Name, "^Tree_") then
				table.insert(existingTrees, posM)
			end
		end
	end

	local streetscape = district:FindFirstChild("Streetscape")
	scanPolesIn(streetscape)
	scanPolesIn(district:FindFirstChild("StreetLights"))
	scanPolesIn(district:FindFirstChild("Roadside"))

	if streetscape then
		for _, d in streetscape:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			local seg, _, absLat = projectOnGangnam2(posM)
			if not seg or absLat > 8.6 then
				continue
			end
			if nearJunction(posM, JUNC_CLEAR) then
				continue
			end
			local parentName = if d.Parent then d.Parent.Name else ""
			local isG2Road = string.find(parentName, "강남2길") ~= nil
			if isG2Road and string.find(d.Name, "^Sidewalk") then
				-- 실물 보도 보존 + 본선 적갈색 인터로킹 / 지선 웜그레이 석재 톤으로 보정(장식 띠 명암 유지)
				local baseCol = if seg == MAIN_LEG then BRICK_WALK else STONE_WALK
				d.Color = if d:GetAttribute("Band") then baseCol:Lerp(CHARCOAL, 0.24) else baseCol
				d.Material = PAVEMENT
				d.MaterialVariant = "RoPavingBlock"
				d:SetAttribute("Role", if seg == MAIN_LEG then "G2BrickWalk" else "G2StoneWalk")
			elseif isG2Road and matchesAny(d.Name, STRIP_CLUTTER) then
				table.insert(toRemove, d)
			end
		end
	end
	for _, dead in toRemove do
		if dead.Parent then
			dead:Destroy()
		end
	end

	local function hasWithin(list: { Vector3 }, posM: Vector3, distM: number): boolean
		local d2 = distM * distM
		for _, ep in list do
			local dx = ep.X - posM.X
			local dz = ep.Z - posM.Z
			if dx * dx + dz * dz < d2 then
				return true
			end
		end
		return false
	end

	-- 1) 북측 적벽돌 담장 + 차량 대문 (MAIN_LEG 북측 x=110..201, p5zEOdW·p9IgjB6·CXuj5mP·Oo5s9KD 실측)
	--    lot_190_n250(lat>=+8.6) · d3_028(lat>=+11.3) 남쪽 여백(lat=+7.65, 두께 0.36 -> [+7.47..+7.83])에 완전 이격!
	local brickLook: Dress.Look = { color = BRICK_RED, material = BRICK }
	local wallCapLook: Dress.Look = { color = GRANITE, material = CONCRETE }
	local function addBrickWallRun(s0: number, s1: number)
		local len = s1 - s0
		if len < 0.8 then
			return
		end
		local sm = (s0 + s1) * 0.5
		local cf = segFrame(MAIN_LEG, sm, 7.65, 0.94)
		boxAt("NorthBrickWall", cf, V(0.32, 1.88, len), BRICK_RED, BRICK, "RoBrickRed", true)
		boxAt(
			"NorthBrickCap",
			segFrame(MAIN_LEG, sm, 7.65, 1.92),
			V(0.40, 0.10, len + 0.06),
			GRANITE,
			CONCRETE,
			nil,
			false
		)
		local nPil = math.max(2, math.floor(len / 4.6) + 1)
		for i = 0, nPil - 1 do
			local ps = s0 + 0.35 + (len - 0.7) * i / math.max(1, nPil - 1)
			boxAt(
				"NorthBrickPilaster",
				segFrame(MAIN_LEG, ps, 7.65, 0.98),
				V(0.44, 1.96, 0.44),
				rgb(126, 66, 54),
				BRICK,
				"RoBrickRed",
				true
			)
			boxAt(
				"NorthPilasterCap",
				segFrame(MAIN_LEG, ps, 7.65, 2.00),
				V(0.50, 0.08, 0.50),
				wallCapLook.color,
				CONCRETE,
				nil,
				false
			)
		end
	end
	addBrickWallRun(162.5, 178.30)
	addBrickWallRun(189.10, 253.5)
	-- 차량 출입구 대문 양측 적벽돌 기둥 + 사각 조명등(CXuj5mP:352 실측, s=178.4..189.0 개방!)
	for _, gs in { 178.75, 188.65 } do
		boxAt(
			"NorthGatePier",
			segFrame(MAIN_LEG, gs, 7.65, 1.12),
			V(0.64, 2.24, 0.64),
			brickLook.color,
			BRICK,
			"RoBrickRed",
			true
		)
		boxAt(
			"NorthGateCap",
			segFrame(MAIN_LEG, gs, 7.65, 2.29),
			V(0.72, 0.10, 0.72),
			GRANITE,
			CONCRETE,
			nil,
			false
		)
		local lamp = boxAt(
			"NorthGateLamp",
			segFrame(MAIN_LEG, gs, 7.65, 2.46),
			V(0.24, 0.24, 0.24),
			rgb(248, 236, 198),
			Enum.Material.SmoothPlastic,
			nil,
			false
		)
		Geometry.nightLight(lamp, Enum.NormalId.Bottom, 130, 8, 1.2, rgb(255, 236, 196))
	end

	-- 2) 안동지원(법원) 석재 기둥 + 용접 장식 철제 울타리 (MAIN_LEG 북측 s=49.0..95.8 & 116.5..138.1, d3_043 회피!)
	--    근거: gE2sn_0sMc:354 · qrrtBDpZ3P:353 · cI3ZINoCzE:83 (화강석 기단 + 석재 기둥 + 암회색 세로 철제 울타리)
	local COURT_BAY = 3.60 -- 기둥 간격 고정(기둥 0.46 -> 내경 3.14, 철제 패널 3.24 로 양쪽 기둥에 5cm 정밀 밀착!)
	local courtFenceProto: UnionOperation? = nil
	do
		local pieces: { BasePart } = {}
		local fw, fh = 3.24, 1.18
		local ironLook: Dress.Look = { color = CHARCOAL, material = METAL }
		local function addP(sz: Vector3, pos: Vector3)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			p.CFrame = CFrame.new(pos * SPM)
			p.Parent = out
			table.insert(pieces, p)
		end
		addP(V(fw, 0.05, 0.05), V(0, fh - 0.06, 0))
		addP(V(fw, 0.045, 0.045), V(0, fh - 0.24, 0))
		addP(V(fw, 0.05, 0.05), V(0, 0.08, 0))
		local nBars = 14
		for i = 0, nBars do
			local bx = -fw * 0.5 + fw * i / nBars
			addP(V(0.032, fh, 0.032), V(bx, fh * 0.5, 0))
		end
		local welded = Dress.weld(pieces, "CourtIronPanelProto", ironLook)
		welded.CanCollide = true
		courtFenceProto = welded
	end

	local function addCourtFenceRun(s0: number, nBays: number)
		local len = nBays * COURT_BAY
		local sm = s0 + len * 0.5
		-- 하단 화강석 기단(v=0..0.58)
		boxAt(
			"CourtWallPlinth",
			segFrame(MAIN_LEG, sm, 7.62, 0.29),
			V(0.38, 0.58, len),
			GRANITE,
			CONCRETE,
			nil,
			true
		)
		boxAt(
			"CourtWallCoping",
			segFrame(MAIN_LEG, sm, 7.62, 0.61),
			V(0.44, 0.07, len + 0.06),
			rgb(184, 182, 178),
			CONCRETE,
			nil,
			false
		)
		for i = 0, nBays do
			local ps = s0 + i * COURT_BAY
			boxAt(
				"CourtStonePillar",
				segFrame(MAIN_LEG, ps, 7.62, 0.94),
				V(0.46, 1.88, 0.46),
				rgb(174, 172, 168),
				CONCRETE,
				nil,
				true
			)
			boxAt(
				"CourtPillarCap",
				segFrame(MAIN_LEG, ps, 7.62, 1.92),
				V(0.54, 0.09, 0.54),
				rgb(192, 190, 186),
				CONCRETE,
				nil,
				false
			)
			if i < nBays and courtFenceProto then
				local cl = courtFenceProto:Clone()
				cl.Name = "CourtIronPanel"
				cl.CFrame = segFrame(MAIN_LEG, ps + COURT_BAY * 0.5, 7.62, 1.22)
					* CFrame.Angles(0, math.pi * 0.5, 0)
				cl.Parent = out
				count += 1
			end
		end
	end
	addCourtFenceRun(49.0, 13)
	addCourtFenceRun(116.5, 6)
	if courtFenceProto then
		courtFenceProto:Destroy()
	end

	-- 안동지원 울타리 안쪽 배경 소나무·활엽수(gE2sn_0sMc:354 · qrrtBDpZ3P:353 실측, Z_MIN=-258 및 d3_043 회피!)
	local courtTrees: { { s: number, across: number, kind: string, h: number, yaw: number } } = {
		{ s = 61.0, across = 9.0, kind = "Tree_Pine", h = 7.4, yaw = 0.5 },
		{ s = 71.0, across = 9.2, kind = "Tree_Deciduous", h = 6.8, yaw = 1.9 },
		{ s = 80.5, across = 9.4, kind = "Tree_Pine", h = 7.8, yaw = 3.1 },
		{ s = 89.5, across = 9.4, kind = "Tree_Deciduous__2", h = 6.5, yaw = 0.8 },
		{ s = 121.0, across = 9.4, kind = "Tree_Pine", h = 7.2, yaw = 2.4 },
		{ s = 132.5, across = 9.4, kind = "Tree_Deciduous", h = 6.6, yaw = 4.2 },
		-- 적벽돌 담장 안쪽 서측 소나무(p5zEOdW:355 실측, lot_190_n250 및 d3_028 완전 회피!)
		{ s = 216.0, across = 9.6, kind = "Tree_Pine", h = 7.8, yaw = 1.2 },
		{ s = 236.0, across = 9.6, kind = "Tree_Pine", h = 8.2, yaw = 3.7 },
	}
	for _, ct in courtTrees do
		placeTree(ct.kind, segPoint(MAIN_LEG, ct.s, ct.across), 0, ct.h, ct.yaw)
	end

	-- 3) 소화전 적색 주정차금지 연석 + 노란 철제 소화전 보호틀(MAIN_LEG s=247.0 x≈116.3, p5zEOdW:85 실측!)
	do
		local hs = 247.0
		-- 적색 연석 도색 띠(5.8m)
		local redCurb = boxAt(
			"HydrantRedCurb",
			segFrame(MAIN_LEG, hs, 4.88, WALK_TOP + 0.008),
			V(0.24, 0.016, 5.8),
			RED_HYDRANT,
			CONCRETE,
			nil,
			false
		)
		redCurb.CastShadow = false
		-- 소화전 본체(지면 y=0부터 착좌하는 수직 Cylinder + 상부 캡 + 노즐)
		local hp = segPoint(MAIN_LEG, hs, 5.42)
		cylAt("FireHydrantBody", hp, 0, WALK_TOP + 0.72, 0.22, RED_HYDRANT, METAL, true)
		cylAt("FireHydrantCap", hp, WALK_TOP + 0.72, 0.08, 0.26, RED_HYDRANT, METAL, false)
		boxAt(
			"FireHydrantNozzle",
			segFrame(MAIN_LEG, hs, 5.42, WALK_TOP + 0.50),
			V(0.32, 0.11, 0.11),
			rgb(206, 208, 212),
			METAL,
			nil,
			false
		)
		-- 용접 노란 철제 소화전 보호틀(Dress.weld, look.color = Color3)
		local cagePieces: { BasePart } = {}
		local cageLook: Dress.Look = { color = YELLOW, material = METAL }
		local function addBar(sz: Vector3, pos: Vector3)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			p.CFrame = CFrame.new(pos * SPM)
			p.Parent = out
			table.insert(cagePieces, p)
		end
		local cw, cd, ch = 0.74, 0.56, 0.54
		for _, sx in { -cw * 0.5, cw * 0.5 } do
			for _, sz in { -cd * 0.5, cd * 0.5 } do
				addBar(V(0.055, ch, 0.055), V(sx, ch * 0.5, sz))
			end
		end
		addBar(V(cw + 0.055, 0.055, 0.055), V(0, ch, -cd * 0.5))
		addBar(V(cw + 0.055, 0.055, 0.055), V(0, ch, cd * 0.5))
		addBar(V(0.055, 0.055, cd), V(-cw * 0.5, ch, 0))
		addBar(V(0.055, 0.055, cd), V(cw * 0.5, ch, 0))
		local cage = Dress.weld(cagePieces, "HydrantGuardCage", cageLook)
		cage.CanCollide = true
		cage.CFrame = segFrame(MAIN_LEG, hs, 5.42, WALK_TOP + ch * 0.5)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		cage.Parent = out
		count += 1
	end

	-- 4) 상가·필로티 앞마당 콘크리트·석재 포장(VacantLots d3_072·d3_038·d3_064 완전 회피!)
	local function addApron(
		seg: Seg,
		name: string,
		s0: number,
		s1: number,
		lat0: number,
		lat1: number,
		col: Color3
	)
		local sm = (s0 + s1) * 0.5
		local lm = (lat0 + lat1) * 0.5
		local p = boxAt(
			name,
			segFrame(seg, sm, lm, 0.16),
			V(math.abs(lat1 - lat0), 0.32, s1 - s0),
			col,
			CONCRETE,
			nil,
			true
		)
		p.CastShadow = false
	end
	-- 강남3길 39 법무·변호사 상가 전면 회색 화강석 포장(qrrtBDpZ3P:175 실측)
	addApron(MAIN_LEG, "CourtRowApron", 44.0, 83.0, -8.85, -7.58, rgb(164, 162, 158))
	-- 강남2길 28 청솔 필로티 진입 콘크리트 앞마당(PAIRS 28 실측)
	addApron(MAIN_LEG, "Piloti28Apron", 123.5, 131.5, -10.15, -7.58, APRON_COL)
	-- 강남2길 14 태양광 LED 전면 앞마당(PAIRS 14 실측, d3_072 s<=194.2 완전 이격)
	addApron(MAIN_LEG, "Shop14Apron", 195.2, 203.2, -11.10, -7.58, APRON_COL)
	-- 강남2길 14 출입구 좌우 테라코타 화분(PAIRS 14 실측, Shop14Apron y=0.32 밀착, 출입문 s≈195.3 회피)
	for _, ps in { 197.8, 201.4 } do
		local pp = segPoint(MAIN_LEG, ps, -10.55)
		boxAt(
			"Shop14Pot",
			segFrame(MAIN_LEG, ps, -10.55, 0.49),
			V(0.44, 0.34, 0.44),
			rgb(154, 86, 62),
			CONCRETE,
			nil,
			false
		)
		placeShrub("Shop14Shrub", pp, 0.66, V(0.66, 0.62, 0.66), rgb(78, 118, 56), "boxwood")
	end

	-- 5) 노변 우수받이(빗물받이 격자 16기) + 원형 주철 맨홀(9기) ---------------------------------
	local grateCol = rgb(68, 72, 76)
	local drainSpots: { { seg: Seg, s: number, across: number } } = {
		{ seg = MAIN_LEG, s = 11.0, across = -4.42 },
		{ seg = MAIN_LEG, s = 54.0, across = -4.42 },
		{ seg = MAIN_LEG, s = 54.0, across = 4.42 },
		{ seg = MAIN_LEG, s = 84.0, across = -4.42 },
		{ seg = MAIN_LEG, s = 112.0, across = 4.42 },
		{ seg = MAIN_LEG, s = 128.0, across = -4.42 },
		{ seg = MAIN_LEG, s = 172.0, across = -4.42 },
		{ seg = MAIN_LEG, s = 172.0, across = 4.42 },
		{ seg = MAIN_LEG, s = 198.0, across = -4.42 },
		{ seg = MAIN_LEG, s = 224.0, across = 4.42 },
		{ seg = MAIN_LEG, s = 250.0, across = -4.42 },
		{ seg = SPUR_NS, s = 20.0, across = 4.42 },
		{ seg = SPUR_NS, s = 38.0, across = -4.42 },
		{ seg = SPUR_NS, s = 54.0, across = 4.42 },
		{ seg = SPUR_NS, s = 68.0, across = -4.42 },
		{ seg = SPUR_NS, s = 80.0, across = 4.42 },
	}
	for _, ds in drainSpots do
		local g = boxAt(
			"DrainGrate",
			segFrame(ds.seg, ds.s, ds.across, ROAD_TOP + 0.008),
			V(0.44, 0.014, 0.68),
			grateCol,
			METAL,
			nil,
			false
		)
		g.CastShadow = false
	end
	local manholeSpots: { { seg: Seg, s: number, across: number } } = {
		{ seg = MAIN_LEG, s = 66.0, across = 0.2 },
		{ seg = MAIN_LEG, s = 104.0, across = -0.3 },
		{ seg = MAIN_LEG, s = 134.0, across = 0.2 },
		{ seg = MAIN_LEG, s = 184.0, across = -0.2 },
		{ seg = MAIN_LEG, s = 216.0, across = 0.3 },
		{ seg = MAIN_LEG, s = 244.0, across = -0.2 },
		{ seg = SPUR_NS, s = 26.0, across = 0.2 },
		{ seg = SPUR_NS, s = 50.0, across = -0.2 },
		{ seg = SPUR_NS, s = 74.0, across = 0.2 },
	}
	for _, ms in manholeSpots do
		local p = segPoint(ms.seg, ms.s, ms.across)
		local mh = cylAt("ManholeCover", p, ROAD_TOP, 0.014, 0.72, rgb(78, 82, 86), METAL, false)
		mh.CastShadow = false
	end

	-- 6) 가로수 + 화강석 수목보호틀(기존 가로수 7m 중복 배제, 출입구·정비베이·필로티·교차로 완전 회피!)
	local treeSpecs: { { seg: Seg, s: number, across: number, kind: string, h: number, yaw: number } } =
		{
			-- MAIN_LEG 남측(보도 연석 변 across=-5.60, 보도 뒤편 1.6m+ 보행 통로 유지)
			{
				seg = MAIN_LEG,
				s = 16.0,
				across = -5.60,
				kind = "Tree_Deciduous",
				h = 5.4,
				yaw = 0.4,
			},
			{ seg = MAIN_LEG, s = 52.0, across = -5.60, kind = "Tree_Ginkgo", h = 5.6, yaw = 1.8 },
			{
				seg = MAIN_LEG,
				s = 74.0,
				across = -5.60,
				kind = "Tree_Deciduous__2",
				h = 5.5,
				yaw = 3.1,
			},
			{
				seg = MAIN_LEG,
				s = 104.0,
				across = -5.60,
				kind = "Tree_Ginkgo__2",
				h = 5.4,
				yaw = 0.9,
			},
			{
				seg = MAIN_LEG,
				s = 166.0,
				across = -5.60,
				kind = "Tree_Deciduous",
				h = 5.3,
				yaw = 2.5,
			},
			{ seg = MAIN_LEG, s = 210.0, across = -5.60, kind = "Tree_Ginkgo", h = 5.6, yaw = 4.1 },
			{
				seg = MAIN_LEG,
				s = 236.0,
				across = -5.60,
				kind = "Tree_Deciduous__2",
				h = 5.4,
				yaw = 1.2,
			},
			-- MAIN_LEG 북측(across=+5.60, s>=52로 Z_MIN=-258 완전 이격, 대문 s=178..189 & 소화전 s=247 회피)
			{ seg = MAIN_LEG, s = 62.0, across = 5.60, kind = "Tree_Ginkgo", h = 5.7, yaw = 0.7 },
			{
				seg = MAIN_LEG,
				s = 90.0,
				across = 5.60,
				kind = "Tree_Deciduous",
				h = 5.6,
				yaw = 2.2,
			},
			{
				seg = MAIN_LEG,
				s = 126.0,
				across = 5.60,
				kind = "Tree_Ginkgo__2",
				h = 5.5,
				yaw = 3.8,
			},
			{
				seg = MAIN_LEG,
				s = 168.0,
				across = 5.60,
				kind = "Tree_Deciduous__2",
				h = 5.5,
				yaw = 1.4,
			},
			{ seg = MAIN_LEG, s = 204.0, across = 5.60, kind = "Tree_Ginkgo", h = 5.7, yaw = 2.9 },
			{
				seg = MAIN_LEG,
				s = 228.0,
				across = 5.60,
				kind = "Tree_Deciduous",
				h = 5.6,
				yaw = 4.6,
			},
			-- SPUR_NS 서·동측(54·안동새마을금고·대원빌딩·60-16 출입구/차고/램프 완전 회피!)
			{ seg = SPUR_NS, s = 22.0, across = 5.55, kind = "Tree_Deciduous", h = 5.5, yaw = 0.6 },
			{ seg = SPUR_NS, s = 51.0, across = 5.55, kind = "Tree_Ginkgo", h = 5.6, yaw = 2.1 },
			{
				seg = SPUR_NS,
				s = 78.0,
				across = 5.55,
				kind = "Tree_Deciduous__2",
				h = 5.4,
				yaw = 3.5,
			},
			{
				seg = SPUR_NS,
				s = 16.0,
				across = -5.55,
				kind = "Tree_Ginkgo__2",
				h = 5.5,
				yaw = 1.3,
			},
			{
				seg = SPUR_NS,
				s = 63.0,
				across = -5.55,
				kind = "Tree_Deciduous",
				h = 5.6,
				yaw = 2.8,
			},
		}
	for _, ts in treeSpecs do
		local p = segPoint(ts.seg, ts.s, ts.across)
		if hasWithin(existingTrees, p, 7.0) then
			continue
		end
		-- 화강석 수목보호틀 + 흙 바닥
		boxAt(
			"TreePitBorder",
			segFrame(ts.seg, ts.s, ts.across, WALK_TOP + 0.012),
			V(1.16, 0.04, 1.16),
			GRANITE,
			CONCRETE,
			nil,
			false
		)
		boxAt(
			"TreePitSoil",
			segFrame(ts.seg, ts.s, ts.across, WALK_TOP + 0.022),
			V(0.92, 0.025, 0.92),
			rgb(92, 76, 62),
			Enum.Material.Ground,
			nil,
			false
		)
		placeTree(ts.kind, p, WALK_TOP, ts.h, ts.yaw)
		table.insert(existingTrees, p)
	end

	-- 7) 콘크리트 배전주(황흑 반사띠 + 보안등) & 슬림 가로등 + 도로 방향 파란 '강남2길' 표지판
	--    표지판 법선(+Z)은 반드시 도로 중심을 향하도록 수학적으로 계산(180° 반전 0건!).
	local function addStreetSignOnPole(
		seg: Seg,
		polePos: Vector3,
		across: number,
		labelText: string
	)
		local towardRoad = (-seg.right * math.sign(across)).Unit
		local signYaw = math.atan2(towardRoad.X, towardRoad.Z)
		local f: Dress.Face = {
			cf = CFrame.new(V(polePos.X, 0, polePos.Z) * SPM) * CFrame.Angles(0, signYaw, 0),
			width = 1,
			parent = out,
		}
		-- 전봇대(r=0.12)에 밀착 연결된 가로 브래킷 + 도로 쪽 표지판(+Z = towardRoad)
		Dress.box(
			f,
			"StreetSignMount",
			0,
			3.75,
			0.08,
			0.12,
			0.09,
			0.18,
			{ color = INK, material = METAL }
		)
		Dress.box(
			f,
			"StreetSignArm",
			0.34,
			3.75,
			0.14,
			0.68,
			0.05,
			0.05,
			{ color = INK, material = METAL }
		)
		Dress.sign(f, 0.56, 3.75, 0.18, 0.96, 0.30, SIGN_BLUE, {
			{ text = labelText, color = WHITE, sy = 0.72 },
		}, { lit = false })
		count += 3
	end

	local poleSpecs: { { seg: Seg, s: number, across: number, isMetal: boolean, signLabel: string? } } =
		{
			-- MAIN_LEG (보도 연석 변 across = ±5.35, 가로수·출입구와 충분한 이격)
			{
				seg = MAIN_LEG,
				s = 59.0,
				across = -5.35,
				isMetal = false,
				signLabel = "강남2길 →",
			},
			{ seg = MAIN_LEG, s = 86.0, across = -5.35, isMetal = false, signLabel = nil },
			{ seg = MAIN_LEG, s = 118.0, across = -5.35, isMetal = false, signLabel = nil },
			{
				seg = MAIN_LEG,
				s = 176.0,
				across = 5.35,
				isMetal = false,
				signLabel = "← 강남2길",
			},
			{ seg = MAIN_LEG, s = 194.0, across = -5.35, isMetal = false, signLabel = nil },
			{ seg = MAIN_LEG, s = 220.0, across = 5.35, isMetal = false, signLabel = nil },
			{
				seg = MAIN_LEG,
				s = 256.0,
				across = 5.35,
				isMetal = false,
				signLabel = "강남2길 →",
			},
			{ seg = MAIN_LEG, s = 136.0, across = 5.35, isMetal = true, signLabel = nil },
			-- SPUR_NS (보도 연석 변 across = ±5.35)
			{
				seg = SPUR_NS,
				s = 27.0,
				across = 5.35,
				isMetal = true,
				signLabel = "← 강남2길 →",
			},
			{ seg = SPUR_NS, s = 47.0, across = -5.35, isMetal = false, signLabel = nil },
			{ seg = SPUR_NS, s = 74.0, across = -5.35, isMetal = true, signLabel = nil },
		}
	for _, ps in poleSpecs do
		local p = segPoint(ps.seg, ps.s, ps.across)
		if not hasWithin(existingPoles, p, 10.0) then
			local armDir = (-ps.seg.right * math.sign(ps.across)).Unit
			local armCf =
				CFrame.lookAt(V(p.X, 6.9, p.Z) * SPM, V(p.X + armDir.X, 6.9, p.Z + armDir.Z) * SPM)
			if ps.isMetal then
				-- 슬림 암회색 금속 가로등주(SPUR_NS·법원변 실측, 지면 y=0 착좌)
				cylAt("G2LampPost", p, 0, WALK_TOP + 7.2, 0.16, CHARCOAL, METAL, true)
				cylAt("G2LampBase", p, 0, WALK_TOP + 0.36, 0.24, GRANITE_DARK, METAL, true)
			else
				-- 콘크리트 배전주 + 황흑 안전반사띠 + 완금(PAIRS 14·16·20·22·36 실측, 지면 y=0 착좌)
				cylAt(
					"G2UtilityPole",
					p,
					0,
					WALK_TOP + 8.6,
					0.24,
					rgb(164, 162, 158),
					CONCRETE,
					true
				)
				for k = 0, 3 do
					cylAt(
						"PoleSafetyWrap",
						p,
						WALK_TOP + 0.72 + k * 0.26,
						0.22,
						0.265,
						if k % 2 == 0 then YELLOW else INK,
						METAL,
						false
					)
				end
				boxAt(
					"PoleCrossArm",
					CFrame.new(V(p.X, 8.2, p.Z) * SPM) * armCf.Rotation,
					V(1.35, 0.09, 0.09),
					rgb(92, 96, 102),
					METAL,
					nil,
					false
				)
			end
			boxAt(
				"LampArm",
				armCf * CFrame.new(0, 0, -0.78 * SPM),
				V(0.07, 0.07, 1.56),
				rgb(132, 138, 144),
				METAL,
				nil,
				false
			)
			local lens = boxAt(
				"LampLens",
				armCf * CFrame.new(0, -0.06 * SPM, -1.46 * SPM),
				V(0.24, 0.06, 0.48),
				rgb(255, 240, 212),
				Enum.Material.SmoothPlastic,
				nil,
				false
			)
			Geometry.nightLight(lens, Enum.NormalId.Bottom, 148, 16, 1.9, rgb(255, 236, 204))
			table.insert(existingPoles, p)
		elseif ps.signLabel then
			-- 기존 전봇대 중복으로 새 전주를 생략한 경우에도 표지판이 공중에 뜨지 않도록 독립 지주 설치
			cylAt("G2SignPost", p, 0, WALK_TOP + 3.95, 0.085, CHARCOAL, METAL, true)
		end
		if ps.signLabel then
			addStreetSignOnPole(ps.seg, p, ps.across, ps.signLabel)
		end
	end

	-- 8) 실측 노변 생활 소품: 주정차금지 원형 표지판(PAIRS 64)·노란 코너 기둥(PAIRS 16)·라바콘(S1·PAIRS 22)·화분
	-- 주정차금지 기하 표지판(텍스트·로고 없음, 순수 적색 원테두리 + 사선; 지주 앞면 r=0.0325 바깥에 밀착 배치)
	for _, nps in
		{
			{ seg = SPUR_NS, s = 13.5, across = -5.25 },
			{ seg = MAIN_LEG, s = 163.0, across = -5.25 },
		}
	do
		local pp = segPoint(nps.seg, nps.s, nps.across)
		local toward = (-nps.seg.right * math.sign(nps.across)).Unit
		local yaw = math.atan2(toward.X, toward.Z)
		cylAt("NoParkPost", pp, 0, WALK_TOP + 2.35, 0.065, rgb(176, 180, 184), METAL, true)
		local signBase = CFrame.new(V(pp.X, WALK_TOP + 2.25, pp.Z) * SPM) * CFrame.Angles(0, yaw, 0)
		local rim = boxAt(
			"NoParkRim",
			signBase * CFrame.new(0, 0, 0.042 * SPM) * CFrame.Angles(0, math.pi * 0.5, 0),
			V(0.03, 0.52, 0.52),
			RED_HYDRANT,
			METAL,
			nil,
			false
		)
		rim.Shape = Enum.PartType.Cylinder
		local inner = boxAt(
			"NoParkInner",
			signBase * CFrame.new(0, 0, 0.056 * SPM) * CFrame.Angles(0, math.pi * 0.5, 0),
			V(0.02, 0.36, 0.36),
			SIGN_BLUE,
			METAL,
			nil,
			false
		)
		inner.Shape = Enum.PartType.Cylinder
		boxAt(
			"NoParkSlash",
			signBase * CFrame.new(0, 0, 0.068 * SPM) * CFrame.Angles(0, 0, math.rad(45)),
			V(0.38, 0.06, 0.016),
			RED_HYDRANT,
			METAL,
			nil,
			false
		)
	end

	-- 강남2길 16 태영카써비스 앞 연석 모서리 노란 강철 보호볼라드 2기(PAIRS 16 실측, d3_072·차도 회피!)
	for _, bs in { 181.2, 191.2 } do
		local bp = segPoint(MAIN_LEG, bs, -5.25)
		cylAt("GarageYellowBollard", bp, 0, WALK_TOP + 0.78, 0.14, YELLOW, METAL, true)
		cylAt("GarageBollardBand", bp, WALK_TOP + 0.58, 0.10, 0.15, INK, METAL, false)
	end

	-- 주황 라바콘 3기(SPUR_NS 54·4465 진입 변 S1/S4 실측 + MAIN_LEG 22변)
	for _, cp in
		{
			segPoint(SPUR_NS, 24.5, -5.30),
			segPoint(SPUR_NS, 32.5, -5.30),
			segPoint(MAIN_LEG, 162.0, -5.85),
		}
	do
		boxAt(
			"ConeBase",
			CFrame.new(V(cp.X, WALK_TOP + 0.025, cp.Z) * SPM),
			V(0.32, 0.05, 0.32),
			ORANGE,
			Enum.Material.SmoothPlastic,
			nil,
			false
		)
		cylAt(
			"TrafficCone",
			cp,
			WALK_TOP + 0.04,
			0.56,
			0.16,
			ORANGE,
			Enum.Material.SmoothPlastic,
			false
		)
		cylAt(
			"ConeReflect",
			cp,
			WALK_TOP + 0.34,
			0.12,
			0.17,
			WHITE,
			Enum.Material.SmoothPlastic,
			false
		)
	end

	-- 강남2길 54·64·32 보도 가장자리 석재 화단 + 실사 PBR 관목(PAIRS 64·54 실측, y=0 지면 완전 착좌!)
	for _, pl in
		{
			{ seg = SPUR_NS, s = 14.5, across = 7.92, len = 2.2 },
			{ seg = SPUR_NS, s = 14.5, across = -7.92, len = 2.4 },
			{ seg = MAIN_LEG, s = 116.5, across = -7.25, len = 1.4 },
		}
	do
		local pm = segPoint(pl.seg, pl.s, pl.across)
		boxAt(
			"CurbPlanterBox",
			segFrame(pl.seg, pl.s, pl.across, 0.34),
			V(0.56, 0.68, pl.len),
			GRANITE_DARK,
			CONCRETE,
			nil,
			true
		)
		placeShrub(
			"CurbPlanterShrub",
			pm,
			0.66,
			V(0.62, 0.52, pl.len * 0.84),
			rgb(74, 114, 54),
			"boxwood",
			math.atan2(pl.seg.dir.X, pl.seg.dir.Z)
		)
	end

	-- 9) 실측 3D 노변 평행주차 차량 18대 (Vehicles.hasMesh 확인 -> Vehicles.parkedVehicle, CurbParkedVehicles 중복 제거)
	--    모든 교차로 >= 12.0m, 모든 출입구·16 정비베이·28 필로티·대문·소화전 금지구역·새마을금고 차고·60-16 램프·4465/대원 진입로 완전 회피!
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
			-- MAIN_LEG Zone E (강남5길 20-26 남측, s=11.0, 교차로 >= 11m)
			{ seg = MAIN_LEG, s = 11.5, across = -3.60, kind = "sedan", seed = 2001, flip = false },
			-- MAIN_LEG Zone M 남측(강남3길 39·36·32, PAIRS 32·36·M3 실측; 28 필로티 s=122.5..133 회피)
			{ seg = MAIN_LEG, s = 54.0, across = -3.60, kind = "suv", seed = 2002, flip = false },
			{ seg = MAIN_LEG, s = 68.0, across = -3.60, kind = "sedan", seed = 2003, flip = false },
			{
				seg = MAIN_LEG,
				s = 90.0,
				across = -3.60,
				kind = "crossover",
				seed = 2004,
				flip = true,
			},
			{ seg = MAIN_LEG, s = 116.0, across = -3.60, kind = "suv", seed = 2005, flip = false },
			-- MAIN_LEG Zone M 북측(안동지원 울타리 변, M1·M2·M4 실측)
			{ seg = MAIN_LEG, s = 58.0, across = 3.60, kind = "sedan", seed = 2006, flip = true },
			{ seg = MAIN_LEG, s = 80.0, across = 3.60, kind = "compact", seed = 2007, flip = true },
			{ seg = MAIN_LEG, s = 106.0, across = 3.60, kind = "suv", seed = 2008, flip = true },
			{
				seg = MAIN_LEG,
				s = 132.0,
				across = 3.60,
				kind = "porter",
				seed = 2009,
				flip = false,
			},
			-- MAIN_LEG Zone W 남측(20·10·lot변, PAIRS 10·20·W1 실측; 16 정비베이 s=179.5..192.5 & 14문 회피)
			{
				seg = MAIN_LEG,
				s = 172.0,
				across = -3.60,
				kind = "crossover",
				seed = 2010,
				flip = false,
			},
			{ seg = MAIN_LEG, s = 212.0, across = -3.60, kind = "van", seed = 2011, flip = false },
			{ seg = MAIN_LEG, s = 238.0, across = -3.60, kind = "sedan", seed = 2012, flip = true },
			-- MAIN_LEG Zone W 북측(적벽돌 담장 변, W1·W3·W4 실측; 대문 s=177.5..190 & 소화전 s=242..252 회피)
			{
				seg = MAIN_LEG,
				s = 168.0,
				across = 3.60,
				kind = "compact_box",
				seed = 2013,
				flip = true,
			},
			{ seg = MAIN_LEG, s = 200.0, across = 3.60, kind = "suv", seed = 2014, flip = true },
			{ seg = MAIN_LEG, s = 228.0, across = 3.60, kind = "taxi", seed = 2015, flip = true },
			-- SPUR_NS (54·안동새마을금고·대원빌딩·60-16, S1·S3·S5·S8 실측; 모든 차고·램프·진입로 완전 회피!)
			{ seg = SPUR_NS, s = 21.0, across = 3.60, kind = "sedan", seed = 2016, flip = false },
			{ seg = SPUR_NS, s = 51.0, across = 3.60, kind = "suv", seed = 2017, flip = false },
			{ seg = SPUR_NS, s = 63.0, across = -3.60, kind = "compact", seed = 2018, flip = true },
		}

	-- 기존 무작위 CurbParkedVehicles 중 강남2길 실측 차량·교차로·정비베이·차고·소화전 금지구역과 겹치는 차량 정리
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		local keepClearPts: { Vector3 } = {
			segPoint(MAIN_LEG, 186.0, -3.6), -- 16 태영카써비스 정비베이 진입로
			segPoint(MAIN_LEG, 128.0, -3.6), -- 28 청솔 필로티 진입로
			segPoint(MAIN_LEG, 183.5, 3.6), -- 북측 적벽돌 대문 진입로
			segPoint(MAIN_LEG, 247.0, 3.6), -- 북측 소화전 주정차금지 구역
			segPoint(SPUR_NS, 39.0, 3.6), -- 안동새마을금고 북측 차고 램프
			segPoint(SPUR_NS, 68.0, 3.6), -- 60-16 지하주차장 램프
			segPoint(SPUR_NS, 34.0, -3.6), -- 충효로 4465 주차 진입로
		}
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local posM = m:GetPivot().Position / SPM
			local seg, _, absLat = projectOnGangnam2(posM)
			if not seg or absLat > 6.5 then
				continue
			end
			local drop = nearJunction(posM, JUNC_CLEAR)
			if not drop then
				for _, kp in keepClearPts do
					if (posM.X - kp.X) ^ 2 + (posM.Z - kp.Z) ^ 2 < 42 then
						drop = true
						break
					end
				end
			end
			if not drop then
				for _, sp in carSpecs do
					local cp = segPoint(sp.seg, sp.s, sp.across)
					if (posM.X - cp.X) ^ 2 + (posM.Z - cp.Z) ^ 2 < 42 then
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

	for _, sp in carSpecs do
		if not Vehicles.hasMesh(sp.kind, 3) then
			continue
		end
		local p = segPoint(sp.seg, sp.s, sp.across)
		local dir = if sp.flip then -sp.seg.dir else sp.seg.dir
		local origin = V(p.X, ROAD_TOP, p.Z) * SPM
		local cf = CFrame.lookAt(origin, origin + dir * SPM)
		Vehicles.parkedVehicle(sp.kind, sp.seed, cf, out, 3)
		count += 5
	end

	return count
end
