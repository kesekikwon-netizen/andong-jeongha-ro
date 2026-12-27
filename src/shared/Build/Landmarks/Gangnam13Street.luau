--!strict
-- 강남13길 외부 도로 생활감·가로시설물 (BACKLOG H7 + J1).
-- 근거: 네이버 거리뷰 (xlB5q_biX6 · rVRjs8y3 · zTYbk1SH · RVfULeQu · j79ZS7LT · Wc12EAxak · sm1S5o3FcQ · Z0dQ7Hv-AQ · E5iA6qOa).
-- 원칙:
--   * 실물에 인도가 없는 5.5m 이면도로(flush asphalt + L형 측구)이므로 중블록의 비실재 보도·연석·중앙선·
--     임의 Streetscape 담장/화분만 정리한다(서측 강남14길 교차로 반경 >= 8.5m 는 Claude H8 소유이므로 일절 건드리지 않는다).
--   * 천주교 정하동성당(강남13길 36×4), 소우촌(35), 채움(31), 석재 공방(29), 모든 VacantLots(yard_037 등) 와 0건 겹침.
--   * idempotent 재실행 안전(기존 Gangnam13Street 제거 후 생성), Vehicles.hasMesh 확인 + CurbParkedVehicles 정리,
--     구형 관목/LeafyGrass 0건(MeshTemplates.placeShrub + 유효 ShrubKind 전용), Dress.weld look.color = Color3.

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
	right: Vector3, -- 진행 방향(a->b: WNW->ESE) 기준 오른쪽(+right=SSW 35/31/29, -right=NNE 성당 36)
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

-- Data/RoadNetwork.luau 강남13길 본선: (472.45, 67.76) -> (544.0, 95.26), L = 76.65m, w = 5.5m
local MAIN_LEG = makeSeg("MainLeg", 472.45, 67.76, 544.0, 95.26)

-- 교차로·경계 보호 중심(반경 8.5m 이내는 Claude H8 소유이므로 정리·배치 금지)
local JUNCTIONS: { Vector3 } = {
	V(472.45, 0, 67.76), -- 서측 강남14길 T교차로
	V(544.0, 0, 95.26), -- 동측 도로 외곽 경계
}
local JUNC_CLEAR = 8.5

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

local function onGangnam13(posM: Vector3): (boolean, number, number)
	local rel = V(posM.X - MAIN_LEG.a.X, 0, posM.Z - MAIN_LEG.a.Z)
	local s = rel:Dot(MAIN_LEG.dir)
	local lat = math.abs(rel:Dot(MAIN_LEG.right))
	return s >= JUNC_CLEAR and s <= MAIN_LEG.len - JUNC_CLEAR and lat <= 6.2, s, lat
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam13Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam13Street"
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
		kind: MeshTemplates.ShrubKind,
		yawRad: number?
	)
		local _, added = MeshTemplates.placeShrub(out, {
			positionM = V(posM.X, y, posM.Z),
			sizeM = sizeM,
			yawRad = yawRad or 0,
			color = color,
			kind = kind,
			role = "Gangnam13Shrub",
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
				role = "Gangnam13Tree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
		count += added
	end

	-- 0) 중블록 비실재 보도·임의 담장·중복 시설 정리(교차로 >= 8.5m · 건물 · VacantLots 보호)
	--    전신주/가로등 중복 판정은 Streetscape + StreetLights 전 구간(s ∈ [0, MAIN_LEG.len]) 스캔!
	local existingPoles: { Vector3 } = {}
	local toRemove: { Instance } = {}
	for _, rootName in { "Streetscape", "StreetLights" } do
		local container = district:FindFirstChild(rootName)
		if not container then
			continue
		end
		for _, d in container:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			local rel = V(posM.X - MAIN_LEG.a.X, 0, posM.Z - MAIN_LEG.a.Z)
			local s = rel:Dot(MAIN_LEG.dir)
			local lat = math.abs(rel:Dot(MAIN_LEG.right))
			if s < 0 or s > MAIN_LEG.len or lat > 6.2 then
				continue
			end
			if string.find(d.Name, "UtilityPole") or string.find(d.Name, "StreetLamp") then
				table.insert(existingPoles, posM)
				continue
			end
			if rootName ~= "Streetscape" or nearJunction(posM) then
				continue
			end
			local onRoad = onGangnam13(posM)
			if not onRoad then
				continue
			end
			local parentName = if d.Parent then d.Parent.Name else ""
			local isG13Road = string.find(parentName, "강남13길") ~= nil
			if isG13Road and lat <= 5.4 and matchesAny(d.Name, STRIP_NAMES) then
				table.insert(toRemove, d)
			end
		end
	end
	for _, d in toRemove do
		if d.Parent then
			d:Destroy()
		end
	end

	-- 실측 주차 예정 위치(모든 교차로 >= 12m, 성당 입구·35/31/29 출입구·yard_037 완전 회피)
	local carSpecs: { { s: number, across: number, kind: Vehicles.VehicleKind, seed: number, flip: boolean } } =
		{
			-- 북측 성당 전면 가장자리: 흰 경차/크로스오버 + 어두운 SUV(zTYbk1SH:119 · RVfULeQu:150 실측!)
			{ s = 15.5, across = -1.72, kind = "crossover", seed = 1301, flip = true },
			{ s = 23.0, across = -1.72, kind = "suv", seed = 1302, flip = false },
			-- 남측 상가변: 채움 앞 소형 세단 + 29 공방 앞 흰 탑차/포터(Wc12EAxak:196 · Z0dQ7Hv:290 실측!)
			{ s = 37.0, across = 1.72, kind = "compact", seed = 1303, flip = false },
			{ s = 54.5, across = 1.72, kind = "cargo_box", seed = 1304, flip = true },
		}

	-- 기존 무작위 CurbParkedVehicles 중 강남13길 실측 차량·상가 출입구·교차로와 겹치는 것 정리
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local posM = m:GetPivot().Position / SPM
			local onRoad = onGangnam13(posM)
			if not onRoad then
				continue
			end
			local drop = nearJunction(posM)
			if not drop then
				for _, sp in carSpecs do
					local cp = segPoint(MAIN_LEG, sp.s, sp.across)
					if (posM.X - cp.X) ^ 2 + (posM.Z - cp.Z) ^ 2 < 25 then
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

	-- 1) 실측 3D 주차 차량 배치(Vehicles.hasMesh 확인으로 donor 메시 차량 포함 100% 스폰!) ----------
	for _, sp in carSpecs do
		if Vehicles.hasMesh(sp.kind, 3) then
			local p = segPoint(MAIN_LEG, sp.s, sp.across)
			local dir = if sp.flip then -MAIN_LEG.dir else MAIN_LEG.dir
			local origin = V(p.X, ROAD_TOP, p.Z) * SPM
			local cf = CFrame.lookAt(origin, origin + dir * SPM)
			Vehicles.parkedVehicle(sp.kind, sp.seed, cf, out, 3)
			count += 5
		end
	end

	-- 2) L형 콘크리트 측구 + 빗물받이 격자 + 원형 맨홀(RVfULeQu:150 · Wc12EAxak:242 실측) ---------
	local gutterCol = rgb(156, 154, 150)
	for _, ac in { -2.86, 2.86 } do
		local cf = segFrame(MAIN_LEG, 36.5, ac, ROAD_TOP + 0.004)
		local gut =
			boxAt("ConcreteGutter", cf, V(0.32, 0.02, 54.0), gutterCol, CONCRETE, nil, false)
		gut.CastShadow = false
	end
	local grateCol = rgb(72, 74, 78)
	for _, gs in { { 14.0, -2.58 }, { 29.0, 2.58 }, { 43.0, -2.58 }, { 56.0, 2.58 } } do
		local cf = segFrame(MAIN_LEG, gs[1], gs[2], ROAD_TOP + 0.008)
		local g = boxAt("DrainGrate", cf, V(0.42, 0.014, 0.62), grateCol, METAL, nil, false)
		g.CastShadow = false
	end
	for _, ms in { { 18.0, 0.3 }, { 34.5, -0.2 }, { 51.0, 0.1 } } do
		local p = segPoint(MAIN_LEG, ms[1], ms[2])
		local mh = cylAt("ManholeCover", p, ROAD_TOP, 0.012, 0.68, rgb(80, 82, 86), METAL, false)
		mh.CastShadow = false
	end

	-- 3) 북측 성당 마당 진입 벽돌 포장 + 동측 성당 정원 녹색 메쉬 울타리(yard_037 x=[516,520] 완전 회피!)
	-- 성당 마당(vw-256 south edge across=-8.55) ↔ 도로 북측(-2.95) 연결 진입 포장(s = 28.5 .. 36.5, 0틈새 밀착!)
	local apronCf = segFrame(MAIN_LEG, 32.5, -5.75, 0.1)
	boxAt(
		"ChurchEntryApron",
		apronCf,
		V(5.6, 0.16, 7.6),
		rgb(126, 86, 78),
		Enum.Material.Pavement,
		"RoPavingBlock",
		true
	)

	-- 성당 정원 동측 연변 용접 녹색 메쉬 펜스(Wc12EAxak:16 실측, s = 37.5 .. 45.5, across = -3.45, yard_037 북쪽 바깥!)
	do
		local greenCol = rgb(66, 134, 72)
		local fw, fh = 4.0, 1.25
		local pieces: { BasePart } = {}
		local function addP(sz: Vector3, pos: Vector3)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			p.Position = pos * SPM
			p.Parent = out
			table.insert(pieces, p)
		end
		for _, frac in { 0.06, 0.36, 0.68, 0.96 } do
			addP(V(fw, 0.036, 0.032), V(0, fh * frac, 0))
		end
		for i = 0, 2 do
			addP(V(0.06, fh, 0.06), V(-fw / 2 + fw * i / 2, fh / 2, 0))
		end
		for i = 1, 7 do
			addP(V(0.018, fh * 0.92, 0.018), V(-fw / 2 + fw * i / 8, fh / 2, 0))
		end
		local proto =
			Dress.weld(pieces, "G13ChurchGardenFenceProto", { color = greenCol, material = METAL })
		proto.CanCollide = true
		for k = 0, 1 do
			local cl = proto:Clone()
			cl.Name = "G13ChurchGardenFence"
			cl.CFrame = segFrame(MAIN_LEG, 39.2 + k * 4.0, -3.45, fh / 2)
				* CFrame.Angles(0, math.pi / 2, 0)
			cl.Parent = out
			count += 1
		end
		proto:Destroy()
	end
	-- 성당 정원 가장자리 5월 나무 & 관목(Wc12EAxak:16 실측, yard_037 경계 밖!)
	placeTree("Tree_Deciduous", segPoint(MAIN_LEG, 27.2, -5.2), 0, 5.4, 0.8)
	placeTree("Tree_Pine", segPoint(MAIN_LEG, 39.5, -5.2), 0, 4.8, 1.9)
	placeShrub(
		"ChurchVergeShrub1",
		segPoint(MAIN_LEG, 37.8, -4.1),
		0.02,
		V(1.1, 0.85, 1.1),
		rgb(76, 114, 54),
		"boxwood"
	)
	placeShrub(
		"ChurchVergeShrub2",
		segPoint(MAIN_LEG, 42.2, -4.1),
		0.02,
		V(1.05, 0.72, 1.05),
		rgb(186, 92, 128),
		"azalea"
	)

	-- 4) 콘크리트 배전주 + 황흑 안전반사띠 + 보안등 + 파란 '강남13길' 도로명판 ---------------------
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

	-- 실측 전신주 3기(북측 성당 앞 도로 SSW 향함 -21° + 남측 채움/29 사이 + 남동측 도로 NNE 향함 +159°)
	local poleSpecs: { { s: number, across: number, signLabel: string?, signYaw: number? } } = {
		{ s = 12.2, across = -3.35, signLabel = "강남13길 →", signYaw = math.rad(-21) },
		{ s = 47.4, across = 3.35, signLabel = nil, signYaw = nil },
		{ s = 61.5, across = 3.35, signLabel = "← 강남13길", signYaw = math.rad(159) },
	}
	for _, ps in poleSpecs do
		local p = segPoint(MAIN_LEG, ps.s, ps.across)
		if not hasPoleWithin(p, 9.5) then
			cylAt("G13UtilityPole", p, 0, 8.6, 0.24, rgb(156, 154, 150), CONCRETE, true)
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
			local armDir = -MAIN_LEG.right * math.sign(ps.across)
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

	-- 5) 실측 노변 소품: 주황 라바콘 2기(성당 동측 정원 모서리·35 서측 모서리) + 노변 테라코타 화분 -----
	for _, cp in { segPoint(MAIN_LEG, 44.8, -3.05), segPoint(MAIN_LEG, 21.6, 3.12) } do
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
	for _, pp in
		{
			{ segPoint(MAIN_LEG, 22.6, 3.45), rgb(156, 86, 58) },
			{ segPoint(MAIN_LEG, 48.0, 3.55), rgb(82, 84, 88) },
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
		placeShrub(
			"StreetPotFoliage",
			posM,
			0.34,
			V(0.55, 0.52, 0.55),
			rgb(82, 122, 58),
			"pot_plant"
		)
	end

	return count
end
