--!strict
-- 강남11길 외부 도로 생활감·가로시설물 (BACKLOG H7).
-- 근거: 네이버 거리뷰 2026-04 (aJTu22up·frHqQyQJ·m918YaLO·5bNBb8zO·YAf0uF2I·jxPQSJx5·V9jEfT_m·
--   01dXXIvI·LpZFs18T·AoMerj3O·1WUfCPGy·RtRILCg2·OiLsUHfJ·NmWmnAfr).
-- 원칙:
--   * 실물에 인도가 없는 5.5m 이면도로(flush asphalt + L형 측구)이므로 중블록의 비실재 보도·연석·중앙선·
--     임의 Streetscape 담장/화분만 정리한다(교차로 구간 >= 6.5m 는 Claude H8 전담이므로 일절 건드리지 않는다).
--   * Park_320_1(강남3공원), 14개 강남11길 주택·cafe 아늑 출입구, 모든 VacantLots 와 0건 겹침.
--   * 구형 관목 0건(MeshTemplates.placeShrub 전용), 반복 울타리는 Dress.weld 원형 복제.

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
local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)

local WHITE = rgb(242, 242, 238)
local INK = rgb(34, 36, 40)
local ORANGE = rgb(222, 74, 32)
local YELLOW = rgb(224, 182, 42)
local SIGN_BLUE = rgb(26, 72, 134)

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

-- Data/RoadNetwork.luau 강남11길 검증 세그먼트 4개(교차로 끝단 >= 6.5m 제외하고 중블록만 작업)
local NORTH_LEG = makeSeg("NorthLeg", 447.92, 152.28, 497.17, 171.58) -- L=52.9m, +right=S(Park_320_1), -right=N(5·7)
local EAST_LEG = makeSeg("EastLeg", 499.96, 174.94, 524.96, 226.18) -- L=57.0m, +right=W(18·22·30), -right=E(13·15·정원)
local SOUTH_EAST = makeSeg("SouthEast", 518.29, 238.86, 471.82, 244.79) -- L=46.8m, +right=N(30·32·36), -right=S(남측 녹지변)
local SOUTH_WEST = makeSeg("SouthWest", 471.82, 244.79, 402.54, 251.69) -- L=69.6m, +right=N(38·42·46·48·50), -right=S(남측 녹지변)

local ALL_SEGS: { Seg } = { NORTH_LEG, EAST_LEG, SOUTH_EAST, SOUTH_WEST }

-- 교차로 보호 중심(반경 6.5m 이내는 Claude H8 소유이므로 정리·배치 금지)
local JUNCTIONS: { Vector3 } = {
	V(439.38, 0, 146.38), -- 북단 서측 교차로
	V(498.5, 0, 173.2), -- 북동 코너(강남10길 접속)
	V(526.5, 0, 235.5), -- 남동 굽이 코너
	V(461.42, 0, 245.82), -- 남측 지선(SouthSpur) T교차로
	V(402.54, 0, 251.69), -- 서단 코너(강남10길·강남9길 접속)
}
local JUNC_CLEAR = 6.5

local STRIP_NAMES = {
	"^Sidewalk",
	"^Curb$",
	"^CurbCracked",
	"^CurbChipped",
	"^CurbRamp",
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
	"^YardConcrete",
	"^YardGrass",
	"^YardDirt",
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
		local dx = posM.X - j.X
		local dz = posM.Z - j.Z
		if dx * dx + dz * dz < JUNC_CLEAR * JUNC_CLEAR then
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

local function distToGangnam11(posM: Vector3): (boolean, number)
	local best = 9999
	for _, seg in ALL_SEGS do
		local rel = V(posM.X - seg.a.X, 0, posM.Z - seg.a.Z)
		local s = rel:Dot(seg.dir)
		if s >= 3.0 and s <= seg.len - 3.0 then
			local d = math.abs(rel:Dot(seg.right))
			if d < best then
				best = d
			end
		end
	end
	return best <= 6.2, best
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam11Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam11Street"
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
		kind: MeshTemplates.ShrubKind?,
		yawRad: number?
	)
		local _, added = MeshTemplates.placeShrub(out, {
			positionM = V(posM.X, y, posM.Z),
			sizeM = sizeM,
			yawRad = yawRad or 0,
			color = color,
			kind = kind,
			role = "Gangnam11Shrub",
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
				role = "Gangnam11Tree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
		count += added
	end

	-- 0) 중블록 비실재 보도·임의 담장·충돌 주차 차량 정리(교차로 >= 6.5m · Park_320_1 · VacantLots · 건물 절대 보호)
	local existingPoles: { Vector3 } = {}
	local toRemove: { Instance } = {}
	local streetscape = district:FindFirstChild("Streetscape")
	if streetscape then
		for _, d in streetscape:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			local onG11, lat = distToGangnam11(posM)
			if not onG11 then
				continue
			end
			if string.find(d.Name, "UtilityPole") or string.find(d.Name, "StreetLamp") then
				table.insert(existingPoles, posM)
				continue
			end
			if nearJunction(posM) then
				continue
			end
			local parentName = if d.Parent then d.Parent.Name else ""
			local isG11Road = string.find(parentName, "강남11길") ~= nil
			if isG11Road and lat <= 5.4 and matchesAny(d.Name, STRIP_NAMES) then
				table.insert(toRemove, d)
			end
		end
	end
	for _, d in toRemove do
		if d.Parent then
			d:Destroy()
		end
	end

	-- 실측 주차 예정 위치(모든 교차로 >= 7.5m, Park_320_1 울타리 밖, 모든 출입구/대문/VacantLots 회피)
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
			-- 북측 구간(aJTu22:112 · m918Ya:112 실측: Park_320_1 바깥 아스팔트 남측 가장자리 포터·SUV, 북측 밴)
			{
				seg = NORTH_LEG,
				s = 16.5,
				across = 1.72,
				kind = "porter",
				seed = 1101,
				flip = false,
			},
			{ seg = NORTH_LEG, s = 32.5, across = 1.72, kind = "suv", seed = 1102, flip = false },
			{ seg = NORTH_LEG, s = 10.5, across = -1.72, kind = "van", seed = 1103, flip = true },
			-- 동측 구간(V9jEfT:338 실측: 동측 아스팔트 변 SUV, 15/18/22 출입구 완전 회피)
			{ seg = EAST_LEG, s = 28.0, across = -1.72, kind = "suv", seed = 1104, flip = true },
			-- 남측 구간(1WUfCP:263 · RtRILCg2:263 · NmWmnA:85 실측: 남측 녹지변 세단 3대, 지선 교차로·빈터 완전 회피)
			{
				seg = SOUTH_EAST,
				s = 34.5,
				across = -1.72,
				kind = "sedan",
				seed = 1105,
				flip = false,
			},
			{
				seg = SOUTH_WEST,
				s = 28.5,
				across = -1.72,
				kind = "sedan",
				seed = 1106,
				flip = false,
			},
			{
				seg = SOUTH_WEST,
				s = 46.5,
				across = -1.72,
				kind = "compact",
				seed = 1107,
				flip = true,
			},
		}

	-- 기존 무작위 CurbParkedVehicles 중 강남11길 실측 차량·cafe 아늑 출입구·교차로와 겹치는 것 정리
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local posM = m:GetPivot().Position / SPM
			local onG11 = distToGangnam11(posM)
			if not onG11 then
				continue
			end
			local drop = nearJunction(posM) or ((posM.X - 439.6) ^ 2 + (posM.Z - 241.0) ^ 2 < 36) -- cafe 아늑 전면 회피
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

	-- 1) 실측 3D 주차 차량 배치 (RoadNet 아스팔트 윗면 0.18m, 도로 진행 방향 평행) ----------------
	for _, sp in carSpecs do
		local p = segPoint(sp.seg, sp.s, sp.across)
		local dir = if sp.flip then -sp.seg.dir else sp.seg.dir
		local origin = V(p.X, ROAD_TOP, p.Z) * SPM
		local cf = CFrame.lookAt(origin, origin + dir * SPM)
		Vehicles.parkedVehicle(sp.kind, sp.seed, cf, out, 3)
		count += 5
	end

	-- 2) L형 측구 빗물받이 격자 + 원형 맨홀(m918Ya·YAf0uF·jxPQSJ·1WUfCP 실측) ----------------------
	local grateCol = rgb(72, 74, 78)
	local drainSpots = {
		{ NORTH_LEG, 14.0, -2.55 },
		{ NORTH_LEG, 29.0, -2.55 },
		{ EAST_LEG, 14.5, -2.55 },
		{ EAST_LEG, 36.0, 2.55 },
		{ SOUTH_EAST, 18.0, 2.55 },
		{ SOUTH_EAST, 36.0, 2.55 },
		{ SOUTH_WEST, 24.0, 2.55 },
		{ SOUTH_WEST, 42.0, 2.55 },
		{ SOUTH_WEST, 56.0, 2.55 },
	}
	for _, ds in drainSpots do
		local cf = segFrame(ds[1] :: Seg, ds[2] :: number, ds[3] :: number, ROAD_TOP + 0.008)
		local g = boxAt("DrainGrate", cf, V(0.42, 0.014, 0.62), grateCol, METAL, nil, false)
		g.CastShadow = false
	end
	local manholeSpots = {
		{ NORTH_LEG, 22.0, 0.4 },
		{ EAST_LEG, 25.0, -0.3 },
		{ SOUTH_EAST, 26.0, 0.2 },
		{ SOUTH_WEST, 35.0, -0.2 },
		{ SOUTH_WEST, 52.0, 0.3 },
	}
	for _, ms in manholeSpots do
		local p = segPoint(ms[1] :: Seg, ms[2] :: number, ms[3] :: number)
		local mh = cylAt("ManholeCover", p, ROAD_TOP, 0.012, 0.68, rgb(80, 82, 86), METAL, false)
		mh.CastShadow = false
	end

	-- 3) 콘크리트 배전주 + 황흑 안전반사띠 + 보안등 + 파란 '강남11길' 도로명판 ---------------------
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

	local function addStreetSignOnPole(polePos: Vector3, yawRad: number, labelText: string)
		local f: Dress.Face = {
			cf = CFrame.new(V(polePos.X, 0, polePos.Z) * SPM) * CFrame.Angles(0, yawRad, 0),
			width = 1,
			parent = out,
		}
		Dress.box(
			f,
			"StreetSignArm",
			0.36,
			3.65,
			0,
			0.62,
			0.05,
			0.05,
			{ color = INK, material = METAL }
		)
		Dress.sign(f, 0.52, 3.65, 0.06, 0.92, 0.28, SIGN_BLUE, {
			{ text = labelText, color = WHITE, sy = 0.72 },
		}, { lit = false })
		count += 2
	end

	local poleSpecs: { { seg: Seg, s: number, across: number, signLabel: string?, signYaw: number? } } =
		{
			{
				seg = NORTH_LEG,
				s = 23.5,
				across = -3.15,
				signLabel = "강남11길 →",
				signYaw = math.rad(160),
			},
			{ seg = EAST_LEG, s = 21.0, across = -3.15, signLabel = nil, signYaw = nil },
			{
				seg = SOUTH_EAST,
				s = 12.0,
				across = -3.25,
				signLabel = "← 강남11길",
				signYaw = math.rad(10),
			},
			{ seg = SOUTH_EAST, s = 38.0, across = -3.25, signLabel = nil, signYaw = nil },
			{ seg = SOUTH_WEST, s = 23.0, across = -3.25, signLabel = nil, signYaw = nil },
			{
				seg = SOUTH_WEST,
				s = 56.0,
				across = -3.25,
				signLabel = "강남11길 →",
				signYaw = math.rad(12),
			},
		}
	for _, ps in poleSpecs do
		local p = segPoint(ps.seg, ps.s, ps.across)
		if not hasPoleWithin(p, 9.5) then
			cylAt("G11UtilityPole", p, 0, 8.6, 0.24, rgb(164, 162, 158), CONCRETE, true)
			-- 황흑 안전 반사 띠(1WUfCP:263 · RtRILCg2:263 실측!)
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
			-- 상단 완금 + 차도 쪽 보안등 암 & LED 등기구
			local armDir = -ps.seg.right * math.sign(ps.across)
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
				armCf * CFrame.new(0, -0.06 * SPM, -1.42 * SPM),
				V(0.24, 0.06, 0.48),
				rgb(255, 240, 212),
				Enum.Material.SmoothPlastic,
				nil,
				false
			)
			Geometry.nightLight(lens, Enum.NormalId.Bottom, 148, 15, 1.9, rgb(255, 236, 204))
			table.insert(existingPoles, p)
		end
		if ps.signLabel and ps.signYaw then
			addStreetSignOnPole(p, ps.signYaw, ps.signLabel)
		end
	end

	-- 4) 골목 커브 주황색 볼록 도로반사경(동측 굽이·남동 모서리, 차도·교차로 밖) ----------------
	local function convexMirror(posM: Vector3, yawRad: number)
		cylAt("MirrorPole", posM, 0, 2.75, 0.085, ORANGE, METAL, true)
		for k = 0, 2 do
			cylAt("MirrorStripe", posM, 0.65 + k * 0.45, 0.2, 0.096, WHITE, METAL, false)
		end
		local f = CFrame.new(V(posM.X, 2.65, posM.Z) * SPM) * CFrame.Angles(0, yawRad, 0)
		local hood = boxAt(
			"MirrorHood",
			f * CFrame.Angles(0, math.pi / 2, 0),
			V(0.14, 0.66, 0.66),
			ORANGE,
			METAL,
			nil,
			false
		)
		hood.Shape = Enum.PartType.Cylinder
		local lens = boxAt(
			"MirrorLens",
			f * CFrame.new(0, 0, 0.06 * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			V(0.04, 0.56, 0.56),
			rgb(186, 204, 214),
			METAL,
			nil,
			false
		)
		lens.Shape = Enum.PartType.Cylinder
		lens.Reflectance = 0.45
	end
	convexMirror(segPoint(EAST_LEG, 9.5, -3.2), math.rad(-125))
	convexMirror(segPoint(SOUTH_EAST, 9.5, -3.2), math.rad(135))

	-- 5) 동측 구간(15번지 남쪽, jxPQSJ:64·154 실측): 용접 흑색 X격자 정원 울타리 + 사철나무 생울타리 + 벚나무
	local fenceProto: UnionOperation? = nil
	do
		local pieces: { BasePart } = {}
		local fw, fh = 3.2, 0.92
		local look: Dress.Look = { color = INK, material = METAL }
		local function addP(sz: Vector3, pos: Vector3, roll: number?)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			local cf = CFrame.new(pos * SPM)
			if roll then
				cf *= CFrame.Angles(0, 0, roll)
			end
			p.CFrame = cf
			p.Parent = out
			table.insert(pieces, p)
		end
		addP(V(fw, 0.05, 0.05), V(0, fh - 0.03, 0))
		addP(V(fw, 0.045, 0.045), V(0, 0.08, 0))
		for i = 0, 2 do
			addP(V(0.055, fh, 0.055), V(-fw / 2 + fw * i / 2, fh / 2, 0))
		end
		local bw = fw / 2
		local dLen = math.sqrt(bw * bw + (fh - 0.14) * (fh - 0.14))
		local ang = math.atan2(fh - 0.14, bw)
		for i = 0, 1 do
			local cx = -fw / 2 + bw * (i + 0.5)
			addP(V(dLen, 0.035, 0.035), V(cx, fh / 2, 0), ang)
			addP(V(dLen, 0.035, 0.035), V(cx, fh / 2, 0), -ang)
		end
		local uMesh = Dress.weld(pieces, "EastGardenFenceProto", look)
		uMesh.CanCollide = true
		fenceProto = uMesh
	end
	if fenceProto then
		local proto = fenceProto
		for k = 0, 6 do
			local s = 25.0 + k * 3.2
			local cl = proto:Clone()
			cl.Name = "EastGardenFence"
			cl.CFrame = segFrame(EAST_LEG, s, -3.25, 0.46) * CFrame.Angles(0, math.pi / 2, 0)
			cl.Parent = out
			count += 1
			placeShrub(
				"EastPrivetHedge",
				segPoint(EAST_LEG, s, -3.72),
				0.02,
				V(1.1, 1.18, 2.9),
				rgb(74, 114, 56),
				"boxwood",
				math.atan2(EAST_LEG.dir.X, EAST_LEG.dir.Z)
			)
		end
		proto:Destroy()
	end
	placeTree("Tree_Deciduous", segPoint(EAST_LEG, 24.5, -5.2), 0, 5.4, 0.8)

	-- 6) 남측 구간 남쪽 가장자리(1WUfCP:263·RtRILCg2:263·NmWmnA:85 실측):
	--    낮은 콘크리트 녹지 경계석(인도 아님!) + 어린 벚나무·소나무 가로식재 + 봄 관목 (VacantLots 북쪽 >= 2m 이격)
	local curbCol = rgb(146, 144, 138)
	local vergeRuns: { { seg: Seg, s0: number, s1: number } } = {
		{ seg = SOUTH_EAST, s0 = 11.0, s1 = 41.0 },
		{ seg = SOUTH_WEST, s0 = 20.5, s1 = 59.0 },
	}
	for _, vr in vergeRuns do
		local sm = (vr.s0 + vr.s1) / 2
		local cf = segFrame(vr.seg, sm, -3.02, 0.14)
		boxAt("VergeBorderCurb", cf, V(0.24, 0.24, vr.s1 - vr.s0), curbCol, CONCRETE, nil, true)
	end
	-- 남측 녹지대 수목 & 봄 관목(실사 MeshTemplates.place / placeShrub, 구형 0건)
	local vergeTrees: { { Seg | number | string } } = {
		{ SOUTH_EAST, 16.5, -4.15, "Tree_Pine", 5.2, 0.4 },
		{ SOUTH_EAST, 29.0, -4.15, "Tree_Deciduous", 4.8, 1.7 },
		{ SOUTH_WEST, 24.5, -4.2, "Tree_Deciduous", 4.9, 2.5 },
		{ SOUTH_WEST, 39.0, -4.2, "Tree_Pine", 5.4, 0.9 },
		{ SOUTH_WEST, 53.5, -4.2, "Tree_Deciduous", 5.1, 3.4 },
	}
	for _, vt in vergeTrees do
		local p = segPoint(vt[1] :: Seg, vt[2] :: number, vt[3] :: number)
		placeTree(vt[4] :: string, p, 0, vt[5] :: number, vt[6] :: number)
	end
	local vergeShrubs: { { seg: Seg, s: number, across: number, color: Color3, kind: MeshTemplates.ShrubKind } } =
		{
			{
				seg = SOUTH_EAST,
				s = 20.5,
				across = -3.85,
				color = rgb(84, 122, 60),
				kind = "boxwood",
			},
			{
				seg = SOUTH_EAST,
				s = 25.0,
				across = -3.85,
				color = rgb(186, 92, 128),
				kind = "azalea",
			},
			{ seg = SOUTH_EAST, s = 35.0, across = -3.85, color = rgb(78, 118, 58), kind = "fern" },
			{
				seg = SOUTH_WEST,
				s = 29.5,
				across = -3.85,
				color = rgb(86, 124, 62),
				kind = "boxwood",
			},
			{
				seg = SOUTH_WEST,
				s = 34.5,
				across = -3.85,
				color = rgb(192, 98, 134),
				kind = "azalea",
			},
			{ seg = SOUTH_WEST, s = 44.5, across = -3.85, color = rgb(82, 120, 58), kind = "fern" },
			{ seg = SOUTH_WEST, s = 50.0, across = -3.85, color = rgb(92, 128, 64), kind = "fern" },
		}
	for _, vs in vergeShrubs do
		local p = segPoint(vs.seg, vs.s, vs.across)
		placeShrub("VergeShrub", p, 0.02, V(1.35, 0.68, 1.35), vs.color, vs.kind)
	end

	-- 7) 실측 노변 소품: 노란 모서리 보호볼라드(V9jEfT:338) · 주황 라바콘(LpZFs1·OiLsUH) · 분리수거함(01dXXIv:281)
	for _, sPos in { 42.5, 48.2 } do
		local p = segPoint(EAST_LEG, sPos, 2.95)
		cylAt("CornerYellowBollard", p, 0.16, 0.78, 0.16, YELLOW, METAL, true)
		cylAt("CornerBollardBand", p, 0.74, 0.1, 0.17, INK, METAL, false)
	end
	-- 주황 라바콘 2기(30번지 남동 코너 & 50번지 서측 모서리 실측)
	for _, cp in { segPoint(SOUTH_EAST, 9.2, 2.92), segPoint(SOUTH_WEST, 58.2, 2.92) } do
		boxAt(
			"ConeBase",
			CFrame.new(V(cp.X, ROAD_TOP + 0.025, cp.Z) * SPM),
			V(0.32, 0.05, 0.32),
			ORANGE,
			Enum.Material.SmoothPlastic,
			nil,
			false
		)
		cylAt(
			"TrafficCone",
			cp,
			ROAD_TOP + 0.04,
			0.56,
			0.16,
			ORANGE,
			Enum.Material.SmoothPlastic,
			false
		)
		cylAt(
			"ConeReflect",
			cp,
			ROAD_TOP + 0.34,
			0.12,
			0.17,
			WHITE,
			Enum.Material.SmoothPlastic,
			false
		)
	end
	-- 30번지 건너편 남동 모서리 소형 분리수거함 2기(01dXXIv:281 실측)
	for i, col in { rgb(56, 108, 168), rgb(186, 190, 194) } do
		local cf = segFrame(SOUTH_EAST, 10.2 + i * 0.65, -3.55, 0.42)
		boxAt("RecycleBin", cf, V(0.46, 0.78, 0.52), col, METAL, nil, true)
	end
	-- 골목 변 실사 테라코타 화분 소품(22·36번지 도로변)
	for _, pp in
		{
			{ segPoint(EAST_LEG, 38.5, 3.05), rgb(156, 88, 60) },
			{ segPoint(SOUTH_EAST, 39.2, 3.02), rgb(82, 84, 88) },
		}
	do
		local posM = pp[1] :: Vector3
		boxAt(
			"StreetPot",
			CFrame.new(V(posM.X, 0.18, posM.Z) * SPM),
			V(0.36, 0.34, 0.36),
			pp[2] :: Color3,
			CONCRETE,
			nil,
			false
		)
		placeShrub("StreetPotFoliage", posM, 0.34, V(0.55, 0.52, 0.55), rgb(84, 124, 60), "boxwood")
	end

	return count
end
