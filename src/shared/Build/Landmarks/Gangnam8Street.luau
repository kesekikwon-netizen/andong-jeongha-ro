--!strict
-- 강남8길 전 구간 거리 경관·서측 보강토 옹벽·무보도 골목 정합·주차 차량·생활 시설(BACKLOG H7).
-- 근거: 네이버 거리뷰(2026-12-27 열람)
--   서측 옹벽·주간선: 1RT6sahCL5·-9cX2YlHMP·0JDdR6DBrl·7nWWMmYndH·kH2ZYInK9l·43C-RUdyIc·
--     Bck60F-UP9·jRsDIJN_h8·Y65sSN6dVd·X8g06MQTvy·dJSLWjerHD.
--   이면 골목(7-x·47-x·동측 커브·남측 루프): ohilaj1wLq·u_mJ5A7ysO·eq3VJWnH2Q·q5cYtKdI1Y·
--     WYpc-8cdw0·SAoBy_YQfX·VNnAIIznTb·MPBbGf6YTp·CT1byLlTG6·QlVpRzxDIt·4KQ2Y3qIuI·Pcd8q-cBDm.
-- 규칙:
--   * 실제 도로가 보도 없는 평탄 아스팔트인 강남8길 중간 구간의 비현실적 키트 보도·연석만 제거하고
--     강남1길·강남9길 교차로(10m 이내) 및 실제 보도(0.45m)는 건드리지 않는다(H8 교차로 보호).
--   * 서측 보강토 옹벽은 SouthRoadEastStreet RetainingCorner(245.3, 96.4, top=2.62m)에서 자연스럽게 이어
--     DreamParkGate 의 낮은 임시 동측 옹벽(EastRetainWall_1..3)만 대체하여 z-fighting 을 방지한다.
--   * 모든 주차 차량·옹벽·전주·담장은 건물 50동·출입문·교차로·VacantLots 와 SAT 비충돌 검증 완료.
--   * 구형 관목·전화번호·얼굴·차량번호·제3자 로고 금지.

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
local WHITE = rgb(238, 238, 234)
local INK = rgb(30, 32, 36)
local YELLOW = rgb(224, 182, 42)
local CONE_ORANGE = rgb(224, 82, 34)

local RETAIN_STONE: Dress.Look = { color = rgb(146, 138, 130), family = "slate_stone" }
local RETAIN_RED: Dress.Look = { color = rgb(156, 98, 86), family = "brick_red" }
local COPING_STONE: Dress.Look = { color = rgb(186, 184, 178), family = "granite_panel" }
local RED_BRICK: Dress.Look = { color = rgb(148, 82, 66), family = "brick_red" }

-- 교차로 보호 구역(강남1길·강남9길 접속부 10m 이내는 Claude H8 소유로 보존)
local PRESERVE_JUNCTIONS = {
	{ x = 249.09, z = 81.71, r = 10.5 }, -- 강남1길 × 강남8길 서측
	{ x = 365.88, z = 76.17, r = 10.5 }, -- 강남1길 × 강남8길 동측
	{ x = 360.75, z = 223.68, r = 10.5 }, -- 강남9길 접속부
}

local STRIP_WALK_NAMES = {
	Sidewalk = true,
	Curb = true,
	CurbCracked = true,
	CurbChipped = true,
	CurbLowered = true,
	TactilePaving = true,
	Bollard = true,
	Planter = true,
	FlowerPot = true,
	StreetPot = true,
}

local function nearPreservedJunction(wx: number, wz: number): boolean
	for _, j in PRESERVE_JUNCTIONS do
		local dx, dz = wx - j.x, wz - j.z
		if dx * dx + dz * dz < j.r * j.r then
			return true
		end
	end
	return false
end

local function hasGangnam8RoadAncestor(inst: Instance): boolean
	local cur: Instance? = inst.Parent
	while cur do
		if string.find(cur.Name, "^Road_%d+_강남8길$") then
			return true
		end
		cur = cur.Parent
	end
	return false
end

return function(district: Instance): number
	local existing = district:FindFirstChild("Gangnam8Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam8Street"
	out.Parent = district

	local removed = 0

	-- ── 0) 기존 중첩 부품 정리 ────────────────────────────────────────────
	-- 0a. DreamParkGate 의 낮은 동측 임시 옹벽(EastRetainWall_*, EastRetainCap_*, EastWhitePicket)만 제거
	--     (북측 정문·소나무·벚나무·안내판은 보존)
	-- 0b. 강남8길 중간 구간(교차로 10m 밖)의 비현실적 키트 보도·연석 제거(실제는 보도 없는 평탄 아스팔트)
	local dpGate = district:FindFirstChild("DreamParkGate")
	local gone: { Instance } = {}
	local existingPoles: { Vector3 } = {}

	for _, desc in district:GetDescendants() do
		if not desc:IsA("BasePart") or desc:IsDescendantOf(out) then
			continue
		end
		if desc.Name == "LightPole" or desc.Name == "LampLens" or desc.Name == "PoleLampLens" then
			table.insert(existingPoles, V(desc.Position.X / SPM, 0, desc.Position.Z / SPM))
		end
		if dpGate and desc:IsDescendantOf(dpGate) then
			if
				string.find(desc.Name, "^EastRetainWall")
				or string.find(desc.Name, "^EastRetainCap")
				or desc.Name == "EastWhitePicket"
			then
				table.insert(gone, desc)
				continue
			end
		end
		if hasGangnam8RoadAncestor(desc) then
			local wx, wz = desc.Position.X / SPM, desc.Position.Z / SPM
			if not nearPreservedJunction(wx, wz) then
				local role = desc:GetAttribute("Role")
				if
					STRIP_WALK_NAMES[desc.Name]
					or string.find(desc.Name, "^Bollard")
					or string.find(desc.Name, "^Planter")
					or string.find(desc.Name, "^StreetPot")
					or string.find(desc.Name, "^FlowerPot")
					or role == "StreetSidewalk200"
					or role == "StreetCurbGranite"
					or role == "TactilePaving"
					or role == "Planter"
					or role == "Bollard"
				then
					table.insert(gone, desc)
					continue
				end
			end
		end
	end
	for _, g in gone do
		g:Destroy()
		removed += 1
	end

	-- 월드 좌표 직육면체 헬퍼(cx, cz, top = 미터)
	local function worldBox(
		name: string,
		cx: number,
		cz: number,
		top: number,
		size: Vector3,
		yawRad: number,
		color: Color3,
		material: Enum.Material?,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = if solid ~= nil then solid else true
		p.CanTouch = false
		p.Size = size * SPM
		p.CFrame = CFrame.new(V(cx, top - size.Y * 0.5, cz) * SPM) * CFrame.Angles(0, yawRad, 0)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		return p
	end

	local function poleFree(wx: number, wz: number, minGap: number): boolean
		local g2 = minGap * minGap
		for _, ep in existingPoles do
			local dx, dz = wx - ep.X, wz - ep.Z
			if dx * dx + dz * dz < g2 then
				return false
			end
		end
		return true
	end

	local function placeTree(
		kind: string,
		wx: number,
		wz: number,
		y: number,
		h: number,
		yaw: number
	)
		MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(wx, y, wz),
				targetHeightM = h,
				yawRad = yaw,
				role = "Gangnam8StreetTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	local function placeShrubWorld(
		wx: number,
		wz: number,
		y: number,
		sizeM: Vector3,
		yaw: number,
		kind: MeshTemplates.ShrubKind
	)
		MeshTemplates.placeShrub(out, {
			positionM = V(wx, y, wz),
			sizeM = sizeM,
			yawRad = yaw,
			kind = kind,
			role = "Gangnam8StreetShrub",
			name = "Gangnam8Shrub",
			canCollide = false,
			castShadow = false,
		})
	end

	-- ── 1) 서측 보강토 옹벽 + 붉은 다이아몬드 블록 패턴 + 흰 피켓 울타리 + 안심귀갓길 벽화 ──
	-- SouthRoadEastStreet RetainingCorner (245.3, 96.4, top=2.62m) 에서 이어져
	-- 남서 모서리 (263.5, 244.8) 를 돌아 서쪽 (245.0, 246.2) 까지 연속 시공(실측 h6_g8_westwall.png)
	local wallPts = {
		{ x = 245.5, z = 96.4, h = 2.66 },
		{ x = 248.1, z = 112.8, h = 3.02 },
		{ x = 249.6, z = 123.0, h = 3.12 },
		{ x = 250.8, z = 134.0, h = 3.16 },
		{ x = 256.8, z = 184.0, h = 3.24 },
		{ x = 261.2, z = 222.0, h = 3.28 },
		{ x = 263.5, z = 244.8, h = 3.22 },
		{ x = 245.0, z = 246.2, h = 3.12 },
	}

	local picketProto, picketCenter = Dress.picketPanel(out)
	local wallFaces: { { f: Dress.Face, len: number, h: number, a: Vector3, b: Vector3 } } = {}

	for i = 1, #wallPts - 1 do
		local pa, pb = wallPts[i], wallPts[i + 1]
		local va, vb = V(pa.x, 0, pa.z), V(pb.x, 0, pb.z)
		local delta = vb - va
		local len = delta.Magnitude
		local mid = (va + vb) * 0.5
		local h = (pa.h + pb.h) * 0.5
		-- Face 로컬 +X = a→b, 로컬 +Z(w) = 도로 쪽(동쪽/남쪽 바깥)
		local dir = delta / len
		local outward = V(dir.Z, 0, -dir.X)
		local rf: Dress.Face = {
			cf = CFrame.fromMatrix(mid * SPM, dir, Vector3.yAxis, outward),
			width = len,
			parent = out,
		}
		table.insert(wallFaces, { f = rf, len = len, h = h, a = va, b = vb })

		-- 옹벽 본체(보강토 블록) + 상단 콘크리트 두겁돌 + 배면 녹지 둔덕(서쪽 단지 방향)
		Dress.box(
			rf,
			"WestRetainWall_" .. tostring(i),
			0,
			h * 0.5,
			0,
			len + 0.35,
			h,
			0.9,
			RETAIN_STONE,
			true
		)
		Dress.box(
			rf,
			"WestRetainCap_" .. tostring(i),
			0,
			h + 0.08,
			0.04,
			len + 0.42,
			0.16,
			1.02,
			COPING_STONE,
			true
		)
		-- 보강토 블록 수평 단줄눈 + 시그니처 붉은-회색 띠 블록 + 배수 구멍(weep holes)
		for _, cv in { 0.72, 1.48, 2.24 } do
			if cv < h - 0.35 then
				Dress.box(rf, "BlockCourse", 0, cv, 0.46, len, 0.035, 0.02, {
					color = rgb(94, 88, 82),
				})
			end
		end
		-- 실측 적갈색 다이아몬드/지그재그 블록 띠(매 6m 마다 2단 포인트)
		local accentCount = math.max(1, math.floor(len / 5.5))
		for k = 1, accentCount do
			local au = -len * 0.5 + len * (k - 0.5) / accentCount
			Dress.box(rf, "BlockRedHi", au, h * 0.58, 0.46, 1.35, 0.34, 0.03, RETAIN_RED)
			Dress.box(rf, "BlockRedLo", au, h * 0.36, 0.46, 2.25, 0.28, 0.03, RETAIN_RED)
			-- 하단 배수공(weep hole)
			local wh = Dress.box(rf, "WeepHole", au, 0.36, 0.46, 0.03, 0.11, 0.11, {
				color = rgb(36, 38, 42),
				material = METAL,
			})
			wh.Shape = Enum.PartType.Cylinder
			wh.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		end

		-- 상단 용접 흰 피켓 울타리(Dress.picketPanel 클론)
		local step = Dress.PICKET_PANEL
		local count = math.max(1, math.ceil(len / step))
		for k = 0, count - 1 do
			local u = if count == 1
				then 0
				else (-len / 2 + step / 2) + k * ((len - step) / (count - 1))
			local clone = picketProto:Clone()
			clone.Name = "WestRetainPicket"
			clone.CFrame = rf.cf * CFrame.new(V(u, h + 0.15, 0.32) * SPM) * picketCenter
			clone.Parent = out
		end

		-- 배면 성토 녹지대(옹벽 뒤쪽 -w 방향 1.8m 폭, 단지 내부 건물은 비침범)
		if i <= 6 then
			Dress.box(
				rf,
				"HillsideBerm_" .. tostring(i),
				0,
				(h - 0.18) * 0.5,
				-1.25,
				len + 0.2,
				h - 0.18,
				1.7,
				{
					color = rgb(78, 114, 58),
					material = Enum.Material.Grass,
				}
			)
		end
	end
	picketProto:Destroy()

	-- 1b. 안심귀갓길 벽화 조형물(실측 행성·고리·별·로켓·고래 부조 + 4색 안전 문구판, 얼굴/로고 제외)
	local function addPlanet(
		rf: Dress.Face,
		u: number,
		v: number,
		diam: number,
		col: Color3,
		ringCol: Color3?
	)
		local disc = Dress.box(rf, "WallPlanet", u, v, 0.49, 0.05, diam, diam, { color = col })
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		if ringCol then
			local ring = Dress.box(rf, "PlanetRing", u, v, 0.51, diam * 1.65, diam * 0.18, 0.03, {
				color = ringCol,
			})
			ring.CFrame *= CFrame.Angles(0, 0, -0.35)
		end
	end

	local function addSafetyPlaques(rf: Dress.Face, uCenter: number, v: number)
		local plaques = {
			{ du = -1.26, bg = rgb(52, 138, 198), txt = "모두가\n안전한" },
			{ du = -0.42, bg = rgb(206, 62, 128), txt = "모두가\n안심할" },
			{ du = 0.42, bg = rgb(74, 156, 78), txt = "모두가\n즐거운" },
			{ du = 1.26, bg = rgb(224, 134, 42), txt = "모두가\n함께하는" },
		}
		for _, pl in plaques do
			Dress.sign(rf, uCenter + pl.du, v, 0.5, 0.72, 0.72, pl.bg, {
				{ text = pl.txt, color = WHITE, sy = 0.72, thick = 0.02 },
			}, { lit = false })
		end
	end

	-- 구간 2~7에 실측 위치대로 벽화 배치
	if wallFaces[2] then
		addPlanet(wallFaces[2].f, -1.8, 2.05, 0.44, rgb(86, 174, 214), nil)
		addPlanet(wallFaces[2].f, 1.4, 2.25, 0.68, rgb(92, 186, 152), nil)
		addPlanet(wallFaces[2].f, 3.6, 1.95, 0.36, rgb(186, 206, 82), nil)
	end
	if wallFaces[3] then
		addPlanet(wallFaces[3].f, -3.5, 2.15, 0.42, rgb(56, 118, 196), nil)
		addSafetyPlaques(wallFaces[3].f, 1.0, 1.85)
		addPlanet(wallFaces[3].f, 4.2, 2.25, 0.46, rgb(48, 112, 196), nil)
	end
	if wallFaces[4] then
		addPlanet(wallFaces[4].f, -18.0, 2.25, 0.74, rgb(104, 86, 178), rgb(174, 162, 218))
		addPlanet(wallFaces[4].f, -8.5, 2.1, 0.56, rgb(58, 92, 178), nil)
		addPlanet(wallFaces[4].f, 2.5, 2.2, 0.62, rgb(74, 112, 188), nil)
		-- 로켓 실루엣 부조(실측 jRsDIJN_h8:262)
		Dress.box(
			wallFaces[4].f,
			"RocketBody",
			14.5,
			2.25,
			0.5,
			1.45,
			0.58,
			0.05,
			{ color = rgb(232, 232, 238) }
		)
		Dress.box(
			wallFaces[4].f,
			"RocketNose",
			13.55,
			2.25,
			0.5,
			0.48,
			0.42,
			0.05,
			{ color = rgb(134, 96, 182) }
		)
		Dress.box(
			wallFaces[4].f,
			"RocketFin",
			15.25,
			2.25,
			0.5,
			0.32,
			0.88,
			0.05,
			{ color = rgb(134, 96, 182) }
		)
		addPlanet(wallFaces[4].f, 11.2, 1.88, 0.38, rgb(216, 82, 146), nil)
		addPlanet(wallFaces[4].f, 17.5, 1.92, 0.42, rgb(64, 152, 214), nil)
	end
	if wallFaces[5] then
		-- 파란 고래·유성 부조(실측 Y65sSN6dVd:262)
		Dress.box(
			wallFaces[5].f,
			"WhaleBody",
			-9.5,
			2.05,
			0.5,
			1.85,
			0.42,
			0.05,
			{ color = rgb(52, 162, 212) }
		)
		Dress.box(
			wallFaces[5].f,
			"WhaleTail",
			-8.35,
			2.2,
			0.5,
			0.45,
			0.55,
			0.05,
			{ color = rgb(52, 162, 212) }
		)
		addPlanet(wallFaces[5].f, -3.2, 1.82, 0.42, rgb(48, 138, 206), nil)
		addPlanet(wallFaces[5].f, 4.5, 1.75, 0.44, rgb(214, 96, 156), nil)
		addPlanet(wallFaces[5].f, 11.5, 1.92, 0.46, rgb(56, 156, 216), nil)
	end
	if wallFaces[6] then
		Dress.box(
			wallFaces[6].f,
			"WhaleBody2",
			-4.5,
			1.95,
			0.5,
			1.45,
			0.36,
			0.05,
			{ color = rgb(62, 168, 218) }
		)
		addPlanet(wallFaces[6].f, 1.5, 2.05, 0.46, rgb(74, 166, 214), nil)
		addPlanet(wallFaces[6].f, 6.2, 2.15, 0.52, rgb(224, 152, 56), nil)
	end
	if wallFaces[7] then
		-- 남서 모서리 4색 안전 문구판(실측 dJSLWjerHD:262)
		addSafetyPlaques(wallFaces[7].f, -3.5, 1.52)
		addPlanet(wallFaces[7].f, -6.8, 1.95, 0.48, rgb(228, 146, 56), nil)
		addPlanet(wallFaces[7].f, -8.2, 2.15, 0.36, rgb(176, 198, 72), nil)
		addPlanet(wallFaces[7].f, 0.6, 2.18, 0.4, rgb(166, 194, 72), nil)
	end

	-- 1c. 북측 옹벽 하단 목재 분리수거함 쉼터 + 분리수거통(실측 1RT6sahCL5·-9cX2YlHMP:262, z=97.5..102.5)
	if wallFaces[1] then
		local sf = wallFaces[1].f
		local woodDark: Dress.Look =
			{ color = rgb(78, 52, 42), material = Enum.Material.WoodPlanks }
		Dress.box(sf, "WasteShedBack", -4.8, 0.92, 0.65, 2.4, 1.8, 0.14, woodDark, true)
		Dress.box(sf, "WasteShedRoof", -4.8, 1.88, 1.05, 2.55, 0.12, 1.05, woodDark, true)
		for _, su in { -5.95, -3.65 } do
			Dress.box(sf, "WasteShedSide", su, 0.92, 1.02, 0.12, 1.8, 0.88, woodDark, true)
		end
		-- 분리수거통 3종(초록·흰·베이지, z~101.5)
		local bins = {
			{ u = -1.6, col = rgb(226, 224, 216), h = 0.92 },
			{ u = -0.95, col = rgb(52, 118, 68), h = 0.82 },
			{ u = -0.35, col = rgb(232, 228, 212), h = 0.72 },
		}
		for _, bn in bins do
			Dress.box(
				sf,
				"RecycleBin",
				bn.u,
				bn.h * 0.5,
				0.78,
				0.52,
				bn.h,
				0.46,
				{ color = bn.col },
				true
			)
		end
	end

	-- 1d. 옹벽 위 녹지대 5월 관목·수목 보강(DreamParkGate 6그루 사이 빈 구간, 구형 관목 0)
	local hillsideShrubs: { { number } } = {
		{ 245.4, 102.0, 2.75 },
		{ 246.6, 114.5, 2.95 },
		{ 248.4, 126.5, 3.05 },
		{ 250.2, 141.0, 3.1 },
		{ 251.9, 154.5, 3.12 },
		{ 253.8, 170.5, 3.15 },
		{ 255.6, 186.5, 3.18 },
		{ 257.4, 202.0, 3.2 },
		{ 259.2, 218.0, 3.22 },
		{ 260.8, 232.0, 3.2 },
		{ 261.8, 241.5, 3.15 },
		{ 256.0, 244.8, 3.08 },
		{ 249.5, 245.5, 3.05 },
	}
	for idx, hs in hillsideShrubs do
		local kind: MeshTemplates.ShrubKind = if idx % 3 == 0
			then "azalea"
			elseif idx % 2 == 0 then "boxwood"
			else "hedge"
		placeShrubWorld(hs[1], hs[2], hs[3], V(1.6, 0.95, 1.4), idx * 1.1, kind)
	end
	local extraTrees: { { any } } = {
		{ "Tree_Deciduous", 246.5, 121.0, 2.9, 7.2, 1.2 },
		{ "Tree_Deciduous__2", 250.4, 150.0, 3.0, 7.4, 2.4 },
		{ "Tree_Pine", 253.4, 178.0, 3.05, 8.8, 0.8 },
		{ "Tree_Deciduous", 257.2, 209.0, 3.1, 7.0, 3.7 },
		{ "Tree_Pine", 260.0, 234.0, 3.1, 8.6, 2.1 },
		{ "Tree_Deciduous__2", 252.5, 244.6, 2.95, 7.2, 4.3 },
	}
	for _, tr in extraTrees do
		placeTree(
			tr[1] :: string,
			tr[2] :: number,
			tr[3] :: number,
			tr[4] :: number,
			tr[5] :: number,
			tr[6] :: number
		)
	end

	-- ── 2) 평탄 아스팔트 L형 측구·빗물받이·맨홀(보도 없는 골목 실측 반영) ──
	local gutterCol = rgb(148, 146, 142)
	local grateCol = rgb(64, 68, 74)
	-- 주간선 #029 양측 평탄 L형 측구(아스팔트 0.18m 와 수평 맞춤 top=0.188m)
	local mainRuns = {
		{ a = V(250.5, 0, 96.0), b = V(252.67, 0, 112.75) },
		{ a = V(255.08, 0, 134.0), b = V(268.24, 0, 242.5) },
	}
	for _, mr in mainRuns do
		local d = mr.b - mr.a
		local len = d.Magnitude
		local dir = d / len
		local right = V(-dir.Z, 0, dir.X)
		local yaw = math.atan2(dir.X, dir.Z)
		local mid = (mr.a + mr.b) * 0.5
		for _, side in { -1, 1 } do
			local gp = mid + right * (side * 3.68)
			local p = worldBox(
				"FlushGutter",
				gp.X,
				gp.Z,
				0.188,
				V(0.36, 0.08, len),
				yaw,
				gutterCol,
				CONCRETE,
				false
			)
			p.CastShadow = false
		end
		-- 빗물받이 그레이팅(매 22m) + 중앙 맨홀(매 34m)
		for t = 10, len - 8, 22 do
			local c = mr.a + dir * t
			for _, side in { -1, 1 } do
				local gp = c + right * (side * 3.52)
				local gr = worldBox(
					"StormGrate",
					gp.X,
					gp.Z,
					0.194,
					V(0.38, 0.02, 0.56),
					yaw,
					grateCol,
					METAL,
					false
				)
				gr.CastShadow = false
			end
		end
		for t = 16, len - 12, 34 do
			local c = mr.a + dir * t + right * 0.65
			local mh = worldBox(
				"RoadManhole",
				c.X,
				c.Z,
				0.194,
				V(0.02, 0.72, 0.72),
				0,
				rgb(68, 66, 64),
				METAL,
				false
			)
			mh.Shape = Enum.PartType.Cylinder
			mh.CFrame = CFrame.new(V(c.X, 0.185, c.Z) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
			mh.CastShadow = false
		end
	end
	-- 이면 골목 맨홀(7-x, 47-x, 동측 커브, 남측 루프)
	local alleyManholes: { { number } } = {
		{ 274.0, 122.2 },
		{ 312.0, 117.8 },
		{ 336.0, 115.1 },
		{ 295.5, 152.0 },
		{ 298.8, 182.0 },
		{ 345.0, 131.5 },
		{ 331.0, 168.5 },
		{ 288.0, 247.2 },
	}
	for _, m in alleyManholes do
		local mh = worldBox(
			"AlleyManhole",
			m[1],
			m[2],
			0.194,
			V(0.02, 0.68, 0.68),
			0,
			rgb(68, 66, 64),
			METAL,
			false
		)
		mh.Shape = Enum.PartType.Cylinder
		mh.CFrame = CFrame.new(V(m[1], 0.185, m[2]) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		mh.CastShadow = false
	end

	-- ── 3) 남측 루프 적벽돌 마당 담장(실측 QlVpRzxDIt:262, lot_315_15 북측 바깥 z=253.8) ──
	do
		local wf: Dress.Face = {
			cf = CFrame.new(V(285.5, 0, 253.8) * SPM) * CFrame.Angles(0, math.pi, 0),
			width = 15.0,
			parent = out,
		}
		Dress.box(wf, "SouthBrickWall", 0, 0.78, 0, 15.0, 1.56, 0.3, RED_BRICK, true)
		Dress.box(wf, "SouthWallCap", 0, 1.6, 0, 15.16, 0.1, 0.38, COPING_STONE, true)
		for _, pu in { -7.35, -2.4, 2.4, 7.35 } do
			Dress.box(wf, "SouthWallPier", pu, 0.86, 0, 0.44, 1.72, 0.44, RED_BRICK, true)
			Dress.box(wf, "SouthPierCap", pu, 1.76, 0, 0.52, 0.1, 0.52, COPING_STONE, true)
		end
	end

	-- ── 4) 한국형 주차 차량 18대(10종 다양화, 모든 건물·출입문·교차로·VacantLots SAT 비충돌) ──
	local road29 = {
		V(249.09, 0, 81.71),
		V(252.67, 0, 112.75),
		V(255.36, 0, 122.7),
		V(255.08, 0, 133.76),
		V(268.24, 0, 243.17),
	}
	local function sampleRoad29(z: number): (number, Vector3)
		for i = 1, #road29 - 1 do
			local a, b = road29[i], road29[i + 1]
			if z >= a.Z and z <= b.Z then
				local t = (z - a.Z) / (b.Z - a.Z)
				local dir = (b - a).Unit
				return a.X + (b.X - a.X) * t, dir
			end
		end
		return 255.0, V(0.11, 0, 0.99).Unit
	end

	local function placeCar(
		kind: Vehicles.VehicleKind,
		wx: number,
		wz: number,
		dir: Vector3,
		seed: number
	)
		local pos = V(wx, 0.19, wz) * SPM
		local look = (V(wx, 0.19, wz) + dir) * SPM
		Vehicles.parkedVehicle(kind, seed, CFrame.lookAt(pos, look), out, 3)
	end

	-- 4a. 서측 옹벽변 노상 평행주차 11대(동측 통행로 4.8m 완전 확보, 모든 동측 상가·빌라 출입문 >= 6.4m 이격)
	local westCars: { { kind: Vehicles.VehicleKind, z: number, flip: number } } = {
		{ kind = "compact", z = 108.0, flip = 1 },
		{ kind = "suv", z = 115.5, flip = 1 },
		{ kind = "sedan", z = 137.5, flip = 1 },
		{ kind = "van", z = 146.5, flip = 1 },
		{ kind = "crossover", z = 157.5, flip = 1 },
		{ kind = "sedan", z = 167.5, flip = -1 },
		{ kind = "porter", z = 179.5, flip = 1 },
		{ kind = "suv", z = 191.5, flip = 1 },
		{ kind = "compact_box", z = 204.0, flip = 1 },
		{ kind = "cargo_box", z = 220.0, flip = -1 },
		{ kind = "sedan", z = 232.0, flip = 1 },
	}
	for idx, wc in westCars do
		local rx, dir = sampleRoad29(wc.z)
		placeCar(wc.kind, rx - 2.25, wc.z, dir * wc.flip, 8100 + idx * 37)
	end

	-- 4b. 이면 골목 주차 차량 7대(실측 h6_g8_lanes.png, 모든 상가 출입문 반대편·교차로 >= 15m 이격)
	local function placeSegCar(
		kind: Vehicles.VehicleKind,
		a: Vector3,
		b: Vector3,
		distAlong: number,
		lat: number,
		flip: number,
		seed: number
	)
		local dir = (b - a).Unit
		local right = V(-dir.Z, 0, dir.X)
		local p = a + dir * distAlong + right * lat
		placeCar(kind, p.X, p.Z, dir * flip, seed)
	end

	-- 7-x 골목(#044): 북측(lat=-1.55) 2대 — 남측 7-4·65 상가 출입문 완전 개방
	placeSegCar("shuttle", V(255.32, 0, 124.36), V(351.38, 0, 113.36), 34.0, -1.55, 1, 8401) -- 7-7 어린이집 앞 노란 통학버스!
	placeSegCar("compact", V(255.32, 0, 124.36), V(351.38, 0, 113.36), 56.0, -1.55, -1, 8402)
	-- 47-x 골목(#030): 서측·동측 2대(47-14 Story Flower 정문 비움)
	placeSegCar("sedan", V(292.0, 0, 120.16), V(301.51, 0, 203.38), 24.0, 1.55, 1, 8403)
	placeSegCar("taxi", V(292.0, 0, 120.16), V(301.51, 0, 203.38), 56.0, -1.55, -1, 8404)
	-- 동측 커브(#038): 서측변(lat=+1.45) 3대 — 동측 70·68·66·60·58 상가 출입문 완전 개방
	placeSegCar("suv", V(365.88, 0, 76.17), V(324.36, 0, 186.87), 24.0, 1.45, -1, 8405)
	placeSegCar("van", V(365.88, 0, 76.17), V(324.36, 0, 186.87), 58.0, 1.45, 1, 8406)
	placeSegCar("compact", V(365.88, 0, 76.17), V(324.36, 0, 186.87), 94.0, 1.45, -1, 8407)

	-- ── 5) 전주·보안등(기존 전주 11m 중복 방지) + 도로명 표지판 + 반사경 + 볼라드·라바콘 ──
	local function addUtilityPole(wx: number, wz: number, armDir: Vector3, streetLabel: boolean?)
		if not poleFree(wx, wz, 11.0) then
			return
		end
		table.insert(existingPoles, V(wx, 0, wz))
		local yaw = math.atan2(armDir.X, armDir.Z)
		-- 콘크리트 전주 본체(8.4m) + 황흑 위험띠 안전커버(0.8..2.0m)
		local pole = worldBox(
			"G8UtilityPole",
			wx,
			wz,
			8.4,
			V(8.4, 0.3, 0.3),
			0,
			rgb(154, 154, 148),
			CONCRETE,
			true
		)
		pole.Shape = Enum.PartType.Cylinder
		pole.CFrame = CFrame.new(V(wx, 4.2, wz) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		for bi = 0, 3 do
			local band = worldBox(
				"PoleHazard",
				wx,
				wz,
				0.95 + bi * 0.28,
				V(0.24, 0.34, 0.34),
				0,
				if bi % 2 == 0 then YELLOW else INK,
				nil,
				false
			)
			band.Shape = Enum.PartType.Cylinder
			band.CFrame = CFrame.new(V(wx, 0.83 + bi * 0.28, wz) * SPM)
				* CFrame.Angles(0, 0, math.pi / 2)
		end
		-- 상단 애자 완금 + 보안등 암 + 야간 점등(Geometry.nightLight)
		worldBox(
			"PoleCrossarm",
			wx,
			wz,
			7.6,
			V(1.35, 0.08, 0.08),
			yaw,
			rgb(124, 128, 134),
			METAL,
			false
		)
		local armPos = V(wx, 0, wz) + armDir * 0.65
		worldBox(
			"PoleLampArm",
			armPos.X,
			armPos.Z,
			6.65,
			V(0.07, 0.07, 1.3),
			yaw,
			rgb(76, 80, 86),
			METAL,
			false
		)
		local tip = V(wx, 0, wz) + armDir * 1.28
		worldBox(
			"PoleLampHead",
			tip.X,
			tip.Z,
			6.62,
			V(0.26, 0.1, 0.52),
			yaw,
			rgb(76, 80, 86),
			METAL,
			false
		)
		local lens = worldBox(
			"G8LampLens",
			tip.X,
			tip.Z,
			6.52,
			V(0.18, 0.04, 0.4),
			yaw,
			rgb(255, 246, 214),
			Enum.Material.Neon,
			false
		)
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 115, 14, 1.8, rgb(255, 232, 196))
		if streetLabel then
			local sf: Dress.Face = {
				cf = CFrame.new(V(wx, 0, wz) * SPM) * CFrame.Angles(0, yaw, 0),
				width = 1,
				parent = out,
			}
			Dress.sign(sf, 0.55, 3.65, 0.05, 0.88, 0.24, rgb(28, 66, 126), {
				{ text = "강남8길", color = WHITE, sy = 0.72, thick = 0.02 },
			}, { lit = false })
		end
	end

	-- 서측 옹벽 밀착 전주 5본(차량 W1..W11 사이 간격, h6_g8_westwall.png 실측)
	local westPoles: { { z: number, label: boolean } } = {
		{ z = 103.5, label = true },
		{ z = 131.5, label = true },
		{ z = 173.5, label = false },
		{ z = 212.0, label = false },
		{ z = 238.5, label = true },
	}
	for _, wp in westPoles do
		local rx, dir = sampleRoad29(wp.z)
		local eastDir = V(dir.Z, 0, -dir.X)
		addUtilityPole(rx - 3.65, wp.z, eastDir, wp.label)
	end
	-- 동측 커브 주요 전주 + 도로명 표지(h6_g8_lanes.png 실측)
	addUtilityPole(351.8, 119.5, V(-0.92, 0, -0.38).Unit, true)
	addUtilityPole(321.5, 196.0, V(-0.92, 0, -0.38).Unit, true)

	-- 5b. 교차로 모퉁이 주황 도로 반사경(볼록거울) 3개
	local mirrors: { { x: number, z: number, yaw: number } } = {
		{ x = 259.6, z = 127.8, yaw = math.rad(-42) }, -- 7-x × 주간선 코너
		{ x = 289.2, z = 124.2, yaw = math.rad(45) }, -- 7-x × 47-x 코너
		{ x = 345.5, z = 117.5, yaw = math.rad(-120) }, -- 7-x × 동측 커브 코너
	}
	for _, mr in mirrors do
		local mp = worldBox(
			"MirrorPost",
			mr.x,
			mr.z,
			2.75,
			V(2.75, 0.09, 0.09),
			0,
			rgb(146, 150, 154),
			METAL,
			true
		)
		mp.Shape = Enum.PartType.Cylinder
		mp.CFrame = CFrame.new(V(mr.x, 1.375, mr.z) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		local mf: Dress.Face = {
			cf = CFrame.new(V(mr.x, 0, mr.z) * SPM) * CFrame.Angles(0, mr.yaw, 0),
			width = 1,
			parent = out,
		}
		local hood = Dress.box(
			mf,
			"MirrorHood",
			0,
			2.72,
			0.08,
			0.08,
			0.78,
			0.78,
			{ color = CONE_ORANGE, material = METAL }
		)
		hood.Shape = Enum.PartType.Cylinder
		hood.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		local glass = Dress.box(mf, "MirrorFace", 0, 2.72, 0.13, 0.02, 0.68, 0.68, {
			color = rgb(196, 206, 214),
			material = METAL,
			reflect = 0.65,
		})
		glass.Shape = Enum.PartType.Cylinder
		glass.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end

	-- 5c. 코너 노란 볼라드·주황 라바콘·길가 화분(실측 h6_g8_lanes.png, MeshTemplates.placeShrub)
	local bollards: { { number } } = {
		{ 294.2, 169.5 },
		{ 295.0, 178.5 },
		{ 303.2, 198.0 },
		{ 276.5, 244.5 },
	}
	for _, bl in bollards do
		local p = worldBox(
			"CornerBollard",
			bl[1],
			bl[2],
			0.82,
			V(0.82, 0.14, 0.14),
			0,
			YELLOW,
			METAL,
			true
		)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(V(bl[1], 0.41, bl[2]) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	end

	local cones: { { number } } = {
		{ 347.8, 121.8 },
		{ 341.2, 138.6 },
		{ 297.2, 134.5 },
		{ 272.5, 245.5 },
	}
	for _, cn in cones do
		worldBox(
			"StreetConeBase",
			cn[1],
			cn[2],
			0.22,
			V(0.34, 0.05, 0.34),
			0,
			CONE_ORANGE,
			nil,
			false
		)
		worldBox("StreetCone", cn[1], cn[2], 0.82, V(0.18, 0.6, 0.18), 0, CONE_ORANGE, nil, false)
		worldBox("StreetConeRing", cn[1], cn[2], 0.62, V(0.19, 0.12, 0.19), 0, WHITE, nil, false)
	end

	-- 남측 루프 벽돌 담장 옆 관목 화단 3주(구형 관목 0)
	for i, px in { 279.0, 285.5, 292.0 } do
		placeShrubWorld(px, 253.2, 0.18, V(0.95, 0.72, 0.85), i * 1.3, "boxwood")
	end

	return #out:GetChildren() + removed
end
