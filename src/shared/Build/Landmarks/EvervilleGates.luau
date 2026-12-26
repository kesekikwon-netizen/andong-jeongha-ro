--!strict
-- 현진에버빌 1·2·3차 정문 문주·경비실·기와 담장 랜드마크.
-- 근거: 네이버 거리뷰 2026-04
--   * 3차 정문: 4vEJuplKRc·y9xG-LYXEZ·aOafYXYB0b + 20_gangnam1gil_south_junction.jpg
--     (벽돌+화강석 비대칭 문주, 오픈 스틸 트러스 은색 교량보, 서측 탑 위 비대칭 곡면 지붕 날개, EVERVILL 독립 토템, 기와 경비실·담장)
--   * 1차 정문: -mc31y4zEMX·572TScX7PG (아치 없는 개방형 진입로, 서측 낮은 석재 문주벽·기와 경비실, 중앙 화단, 기와 담장)
--   * 2차 정문: RYMucZX-fu·_aPFj9jZTk·qNPP04B3Bm·9Q-pJVySgF (아치 없는 개방형 진입로, 기와 모자 벽돌 문주, 서측 석재 표지벽, 동측 기와 경비실, 기와 담장)

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal

local GRANITE: Dress.Look = { color = rgb(192, 190, 186), family = "granite_panel" }
local GRANITE_COOL: Dress.Look = { color = rgb(184, 188, 192), family = "granite_panel" }
local DARK_BRICK: Dress.Look = { color = rgb(98, 82, 74), family = "brick_red" }
local WALL_STONE: Dress.Look = { color = rgb(218, 212, 200), family = "tile_large" }
local WALL_BAND: Dress.Look = { color = rgb(78, 76, 74), family = "slate_stone" }
local ROOF_TILE: Dress.Look = { color = rgb(68, 70, 74), family = "roof_tile" }
local SLATE_CAP: Dress.Look = { color = rgb(82, 84, 88), family = "slate_stone" }
local SILVER_METAL: Dress.Look = { color = rgb(186, 190, 196), family = "metal_panel" }
local DARK_METAL: Dress.Look = { color = rgb(58, 62, 68), material = METAL }
local PLASTER_CREAM: Dress.Look = { color = rgb(232, 226, 216), family = "dryvit" }
local WHITE = rgb(244, 246, 248)
local GOLD_TEXT = rgb(232, 224, 202)
local BRONZE_BG = rgb(52, 50, 48)
local GREEN_PLAQUE = rgb(44, 72, 58)
local YELLOW = rgb(224, 178, 42)
local RED = rgb(192, 64, 56)

local function makeFace(
	base: CFrame,
	parent: Instance,
	u: number,
	a: number,
	yaw: number
): Dress.Face
	return {
		cf = base * CFrame.new(V(u, 0, a) * SPM) * CFrame.Angles(0, yaw, 0),
		width = 1,
		parent = parent,
	}
end

local function placeTree(
	base: CFrame,
	parent: Instance,
	kind: string,
	u: number,
	a: number,
	h: number,
	yaw: number,
	species: string
)
	local w = (base * CFrame.new(V(u, 0, a) * SPM)).Position / SPM
	local placed = MeshTemplates.place(
		kind,
		parent,
		{
			positionM = V(w.X, 0.2, w.Z),
			targetHeightM = h,
			yawRad = yaw,
			role = "SiteTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)
	if placed then
		placed:SetAttribute("Species", species)
	end
end

-- 한국형 기와 두겁 무늬석재·암갈색 벽돌 단지 담장 (파트 예산 절약: 구간 연속 몸체 + 6.5m 간격 기둥)
local function buildTiledWallRun(
	parent: Instance,
	tag: string,
	ax: number,
	az: number,
	bx: number,
	bz: number
)
	local a = V(ax, 0, az)
	local b = V(bx, 0, bz)
	local delta = b - a
	local len = delta.Magnitude
	if len < 1.0 then
		return
	end
	local mid = (a + b) * 0.5
	local yaw = math.atan2(-delta.Z, delta.X)
	local f: Dress.Face = {
		cf = CFrame.new(mid * SPM) * CFrame.Angles(0, yaw, 0),
		width = len,
		parent = parent,
	}
	-- 화강석 기초 + 밝은 석재 판넬 본체 + 암회색 상단 줄띠 + 양쪽 기와 지붕 두겁
	Dress.box(f, tag .. "_Base", 0, 0.18, 0, len, 0.36, 0.34, GRANITE, true)
	Dress.box(f, tag .. "_Body", 0, 0.94, 0, len, 1.16, 0.24, WALL_STONE, true)
	Dress.box(f, tag .. "_Band", 0, 1.28, 0, len + 0.02, 0.14, 0.27, WALL_BAND)
	-- 양면 경사 기와 두겁(얇은 경사판 2장 + 용마루 1줄 = 전 구간 3파트)
	for _, s in { -1, 1 } do
		local slope =
			Dress.box(f, tag .. "_TileSlope", 0, 1.66, s * 0.14, len + 0.24, 0.08, 0.34, ROOF_TILE)
		slope.CFrame *= CFrame.Angles(s * math.rad(24), 0, 0)
	end
	Dress.box(f, tag .. "_TileRidge", 0, 1.76, 0, len + 0.26, 0.09, 0.14, ROOF_TILE)

	-- 6.5m 간격 암갈색 벽돌 기둥
	local bays = math.max(1, math.floor(len / 6.5 + 0.5))
	for i = 0, bays do
		local u = -len / 2 + (len * i) / bays
		Dress.box(f, tag .. "_Pier", u, 0.86, 0, 0.44, 1.72, 0.42, DARK_BRICK, true)
		Dress.box(f, tag .. "_PierCap", u, 1.78, 0, 0.56, 0.10, 0.54, ROOF_TILE)
	end
end

-- 한국형 기와 모임지붕 경비실 (현진 1·2·3차 공통 실측 양식)
local function buildGuardhouse(
	base: CFrame,
	parent: Instance,
	tag: string,
	u: number,
	a: number,
	yaw: number
)
	local f = makeFace(base, parent, u, a, yaw)
	-- 벽돌 하부 + 크림 미장 상부
	Dress.box(f, tag .. "_Base", 0, 0.48, 0, 2.7, 0.96, 2.4, DARK_BRICK, true)
	Dress.box(f, tag .. "_Wall", 0, 1.76, 0, 2.66, 1.60, 2.36, PLASTER_CREAM, true)
	-- 전면 및 양측 관측창
	local glassLook: Dress.Look = { color = rgb(94, 122, 134), material = Enum.Material.Glass }
	local gw = Dress.box(f, tag .. "_WinFront", 0, 1.62, 1.20, 1.9, 0.96, 0.05, glassLook)
	gw.Transparency = 0.40
	Dress.box(f, tag .. "_Sill", 0, 1.11, 1.22, 2.05, 0.06, 0.14, DARK_METAL)
	for _, s in { -1, 1 } do
		local sw = Dress.box(f, tag .. "_WinSide", s * 1.35, 1.62, 0.1, 0.05, 0.96, 1.2, glassLook)
		sw.Transparency = 0.40
	end
	-- 기와 모임지붕(3단 처마)
	for i = 0, 2 do
		Dress.box(
			f,
			tag .. "_Roof_" .. tostring(i),
			0,
			2.66 + i * 0.22,
			0,
			3.5 - i * 0.85,
			0.22,
			3.2 - i * 0.78,
			ROOF_TILE,
			i == 0
		)
	end
	Dress.sign(f, 0, 2.34, 1.21, 1.25, 0.26, nil, {
		{ text = "경비실", color = rgb(52, 54, 58), sy = 0.92 },
	}, { lit = false })
end

-- 현진에버빌 3차 시그니처 주출입구 정문 (4vEJuplKRc·y9xG-LYXEZ·aOafYXYB0b + shot 20)
local function buildEverville3Gate(out: Instance)
	-- (7.8, 114.5), yaw = 7.0°: +X 동쪽, +Z 단지 안쪽(남), -Z 강남1길(북)
	local base = CFrame.new(V(7.8, 0, 114.5) * SPM) * CFrame.Angles(0, math.rad(7.0), 0)
	local g = makeFace(base, out, 0, 0, 0)
	local gateA = 2.60 -- SouthLane 남측 보도(b=4.50..7.45) 및 40 갠트리 뒤편 부지 경계(상가동 b=7.81 정렬)

	-- 1) 동측 문주 (u=+4.95, clear driveway u=-4.2..+4.2 = 8.4m 확보)
	Dress.box(g, "E3_EastPierBrick", 4.95, 1.32, gateA, 1.40, 2.64, 1.12, DARK_BRICK, true)
	Dress.box(g, "E3_EastPierStone", 4.95, 3.80, gateA, 1.34, 2.32, 1.06, GRANITE_COOL, true)
	Dress.box(g, "E3_EastPierTrim", 4.95, 2.68, gateA, 1.46, 0.10, 1.18, SLATE_CAP)
	Dress.box(g, "E3_EastPierCap", 4.95, 5.02, gateA, 1.52, 0.14, 1.24, DARK_METAL)

	-- 2) 서측 높은 타워 문주 (u=-5.05, 높이 6.45m)
	Dress.box(g, "E3_WestPierBrick", -5.05, 1.32, gateA, 1.54, 2.64, 1.18, DARK_BRICK, true)
	Dress.box(g, "E3_WestPierStone", -5.05, 4.16, gateA, 1.48, 3.04, 1.12, GRANITE_COOL, true)
	Dress.box(g, "E3_WestPierTrim", -5.05, 2.68, gateA, 1.60, 0.10, 1.24, SLATE_CAP)

	-- 서측 타워 상단 오픈 은색 X-격자 박스 칼라 (y=5.68..6.44, Dress.weld 1파트)
	local collarPieces: { BasePart } = {}
	local function addPiece(list: { BasePart }, size: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.CFrame = cf
		p.Parent = out
		table.insert(list, p)
	end
	local colW, colH, colD = 1.50, 0.76, 1.14
	for _, sx in { -colW / 2 + 0.06, colW / 2 - 0.06 } do
		for _, sz in { -colD / 2 + 0.06, colD / 2 - 0.06 } do
			addPiece(collarPieces, V(0.10, colH, 0.10), CFrame.new(V(sx, 0, sz) * SPM))
		end
	end
	for _, sy in { -colH / 2 + 0.05, colH / 2 - 0.05 } do
		for _, sz in { -colD / 2 + 0.06, colD / 2 - 0.06 } do
			addPiece(collarPieces, V(colW, 0.09, 0.09), CFrame.new(V(0, sy, sz) * SPM))
		end
		for _, sx in { -colW / 2 + 0.06, colW / 2 - 0.06 } do
			addPiece(collarPieces, V(0.09, 0.09, colD), CFrame.new(V(sx, sy, 0) * SPM))
		end
	end
	-- 앞뒤 X 대각 브레이스
	local diagLen = math.sqrt((colW - 0.16) ^ 2 + (colH - 0.12) ^ 2)
	local diagAng = math.atan2(colH - 0.12, colW - 0.16)
	for _, sz in { -colD / 2 + 0.06, colD / 2 - 0.06 } do
		for _, s in { -1, 1 } do
			addPiece(
				collarPieces,
				V(diagLen, 0.07, 0.07),
				CFrame.new(V(0, 0, sz) * SPM) * CFrame.Angles(0, 0, s * diagAng)
			)
		end
	end
	local collarMesh, collarCenter = Dress.weld(collarPieces, "E3_TowerLattice", SILVER_METAL)
	collarMesh.CFrame = base * CFrame.new(V(-5.05, 6.06, gateA) * SPM) * collarCenter
	collarMesh.Parent = out

	-- 3) 수평 은색 교량보 (clear height 4.55m) + 하부 오픈 삼각 트러스 (Dress.weld 1파트)
	Dress.box(g, "E3_BridgeBeam", 0.05, 5.02, gateA, 11.4, 0.88, 0.94, SILVER_METAL, true)
	Dress.box(g, "E3_BridgeTopTrim", 0.05, 5.50, gateA, 11.6, 0.09, 1.04, DARK_METAL)

	local trussPieces: { BasePart } = {}
	local trussSpan = 8.4
	local trussH = 0.34
	addPiece(trussPieces, V(trussSpan, 0.07, 0.09), CFrame.new(V(0, -trussH / 2, 0) * SPM))
	addPiece(trussPieces, V(trussSpan, 0.07, 0.56), CFrame.new(V(0, trussH / 2, 0) * SPM))
	local bays = 12
	local bayW = trussSpan / bays
	local strutLen = math.sqrt((bayW * 0.5) ^ 2 + trussH ^ 2)
	local strutAng = math.atan2(trussH, bayW * 0.5)
	for i = 0, bays - 1 do
		local x0 = -trussSpan / 2 + i * bayW
		for _, sz in { -0.22, 0.22 } do
			addPiece(
				trussPieces,
				V(strutLen, 0.055, 0.055),
				CFrame.new(V(x0 + bayW * 0.25, 0, sz) * SPM) * CFrame.Angles(0, 0, strutAng)
			)
			addPiece(
				trussPieces,
				V(strutLen, 0.055, 0.055),
				CFrame.new(V(x0 + bayW * 0.75, 0, sz) * SPM) * CFrame.Angles(0, 0, -strutAng)
			)
		end
	end
	local trussMesh, trussCenter = Dress.weld(trussPieces, "E3_BridgeTruss", {
		color = rgb(94, 100, 108),
		material = METAL,
	})
	trussMesh.CFrame = base * CFrame.new(V(0, 4.41, gateA) * SPM) * trussCenter
	trussMesh.Parent = out

	-- 교량보 양면 브랜드 명판 (북측 강남1길 정면 + 남측 단지 출차면)
	for _, side in { { s = -1, yaw = math.pi }, { s = 1, yaw = 0 } } do
		local sf = makeFace(base, out, 0.10, gateA + side.s * 0.49, side.yaw)
		Dress.sign(sf, 0, 5.02, 0.04, 5.4, 0.74, BRONZE_BG, {
			{ text = "HYUNJIN   EVERVILL", color = WHITE, y = 0.34, sy = 0.44 },
			{ text = "현진에버빌 3차", color = GOLD_TEXT, y = 0.76, sy = 0.32 },
		}, { lit = true })
	end

	-- 4) 시그니처 비대칭 곡면 지붕 날개 (서측 타워 칼라 위에서 동쪽으로 11.2m 뻗는 호형 캐노피)
	local wingSegs = {
		{ u = -5.55, y = 6.56, len = 2.25, roll = math.rad(14) },
		{ u = -3.45, y = 7.06, len = 2.30, roll = math.rad(9) },
		{ u = -1.25, y = 7.34, len = 2.35, roll = math.rad(2) },
		{ u = 1.00, y = 7.32, len = 2.35, roll = math.rad(-5) },
		{ u = 3.25, y = 7.06, len = 2.40, roll = math.rad(-10) },
	}
	for idx, seg in wingSegs do
		local panel = Dress.box(
			g,
			"E3_CurvedWing_" .. tostring(idx),
			seg.u,
			seg.y,
			gateA,
			seg.len,
			0.18,
			2.15,
			SILVER_METAL
		)
		panel.CFrame *= CFrame.Angles(0, 0, seg.roll)
		local trim = Dress.box(
			g,
			"E3_WingTrim_" .. tostring(idx),
			seg.u,
			seg.y - 0.11,
			gateA,
			seg.len + 0.04,
			0.07,
			2.22,
			DARK_METAL
		)
		trim.CFrame *= CFrame.Angles(0, 0, seg.roll)
	end
	-- 곡면 지붕과 교량보 사이 수직 지지 스트럿 2조
	for _, su in { -1.6, 1.8 } do
		for _, sz in { -0.48, 0.48 } do
			Dress.box(g, "E3_WingStrut", su, 6.38, gateA + sz, 0.10, 1.72, 0.10, DARK_METAL)
		end
	end

	-- 5) 서측 도로변 독립형 둥근 상단 EVERVILL 토템 (shot 20 실측, 보도 위 차도 연석 안쪽)
	local totemA = gateA - 0.15
	local totem = makeFace(base, out, -6.70, totemA, 0)
	for _, sx in { -0.52, 0.52 } do
		Dress.box(totem, "E3_TotemPost", sx, 1.32, 0, 0.09, 2.64, 0.09, SILVER_METAL, true)
	end
	Dress.box(totem, "E3_TotemPanel", 0, 1.32, 0, 0.96, 1.96, 0.16, DARK_METAL, true)
	local arch = Dress.box(totem, "E3_TotemArch", 0, 2.30, 0, 0.16, 0.96, 0.96, DARK_METAL)
	arch.Shape = Enum.PartType.Cylinder
	arch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	for _, side in { { s = -1, yaw = math.pi }, { s = 1, yaw = 0 } } do
		local tf = makeFace(base, out, -6.70, totemA + side.s * 0.10, side.yaw)
		Dress.sign(tf, 0, 1.48, 0.02, 0.86, 1.25, nil, {
			{ text = "EVERVILL", color = WHITE, y = 0.34, sy = 0.24 },
			{ text = "현진에버빌\n3차", color = GOLD_TEXT, y = 0.72, sy = 0.38 },
		}, { lit = true })
	end

	-- 6) 한국형 기와 경비실 (Everville3NorthConnector 남쪽 안전 구역 u=-5.8, a=+8.2) + 개방형 차단기
	buildGuardhouse(base, out, "E3_Guard", -5.8, 8.2, math.pi / 2)
	Dress.box(
		g,
		"E3_BarrierBox",
		-3.95,
		0.52,
		6.4,
		0.38,
		1.04,
		0.34,
		{ color = YELLOW, material = METAL },
		true
	)
	local arm = Dress.box(
		g,
		"E3_BarrierArm",
		-3.80,
		2.15,
		6.4,
		0.07,
		2.6,
		0.07,
		{ color = RED, material = METAL }
	)
	arm.CFrame *= CFrame.Angles(0, 0, math.rad(-18))

	-- 7) 북측 강남1길 기와 석재 담장 (서측만 배치: 동측은 4vEJuplKRc:125/165 실측상 정문 동측 문주~코사마트 상가 사이 개방 보도이므로 담장 미설치)
	buildTiledWallRun(out, "E3_WallNorthW", -50.0, 123.5, 0.7, 117.9)

	-- 8) 정문 양측 소나무·5월 초록 벚나무 (Everville3NorthConnector·301/302동·상가동 완전 이격)
	placeTree(base, out, "Tree_Pine", -10.8, 8.6, 8.8, 0.7, "pine")
	placeTree(base, out, "Tree_Deciduous", -16.8, 9.0, 6.8, 2.1, "cherry")
	placeTree(base, out, "Tree_Pine", 9.6, 13.0, 8.6, 3.4, "pine")
	placeTree(base, out, "Tree_Deciduous__2", 14.5, 13.4, 6.6, 4.9, "cherry")
end

-- 현진에버빌 1차 정문 (아치 없는 개방형 진입로 + 서측 낮은 석재 문주 + 기와 경비실 + 중앙 화단 + 기와 담장)
local function buildEverville1Gate(out: Instance)
	-- (-18.5, -75.14), yaw = 6.0°: +X 동쪽, +Z 강남5길(남), -Z 단지 안쪽(북)
	local base = CFrame.new(V(-18.5, 0, -75.14) * SPM) * CFrame.Angles(0, math.rad(6.0), 0)
	local g = makeFace(base, out, 0, 0, 0)

	-- 1) 서측 낮은 화강석 문주벽 (u=-6.8, a=-0.35, 남쪽 강남5길 방향)
	local mon = makeFace(base, out, -6.8, -0.35, 0)
	Dress.box(mon, "E1_MonBase", 0, 0.16, 0, 4.5, 0.32, 0.72, SLATE_CAP, true)
	Dress.box(mon, "E1_MonWall", 0, 1.06, 0, 4.2, 1.50, 0.44, GRANITE, true)
	Dress.box(mon, "E1_MonCap", 0, 1.87, 0, 4.4, 0.12, 0.56, SLATE_CAP)
	Dress.box(mon, "E1_MonPillar", 2.35, 1.08, 0, 0.56, 1.84, 0.62, DARK_BRICK, true)
	Dress.box(mon, "E1_MonPillarCap", 2.35, 2.06, 0, 0.68, 0.12, 0.74, ROOF_TILE)
	Dress.sign(mon, -0.05, 1.12, 0.24, 3.4, 0.96, GREEN_PLAQUE, {
		{ text = "HYUNJIN  EVERVILL", color = WHITE, y = 0.32, sy = 0.34 },
		{ text = "현진에버빌 1차", color = GOLD_TEXT, y = 0.74, sy = 0.40 },
	}, { lit = true })

	-- 2) 서측 안쪽 기와 경비실 (u=-5.5, a=-3.2 — vw-212-051900(-29.8,-81.3) 및 차로 완전 이격)
	buildGuardhouse(base, out, "E1_Guard", -5.5, -3.2, math.pi / 2)

	-- 3) 진입로 중앙 분리 화단 (u=0, a=-3.8 — 양측 3.4m 차로 확보)
	Dress.box(
		g,
		"E1_MedianCurb",
		0,
		0.14,
		-3.8,
		1.15,
		0.28,
		3.8,
		{ color = YELLOW, material = Enum.Material.Concrete },
		true
	)
	Dress.box(
		g,
		"E1_MedianSoil",
		0,
		0.24,
		-3.8,
		0.92,
		0.14,
		3.55,
		{ color = rgb(92, 76, 58), material = Enum.Material.Ground }
	)
	for _, dz in { -1.1, 0, 1.1 } do
		Dress.box(g, "E1_MedianShrub", 0, 0.56, -3.8 + dz, 0.72, 0.58, 0.72, {
			color = rgb(72, 108, 56),
			material = Enum.Material.LeafyGrass,
		})
	end

	-- 4) 강남5길 남변 & 강남1길 동변 기와 석재 담장 (SchoolNorth 북측 보도 b=-10.60 및 강남1길 서측 보도 10.0m 완전 이격)
	buildTiledWallRun(out, "E1_WallSouthE", -11.2, -73.8, 93.7, -85.1)
	buildTiledWallRun(out, "E1_WallSouthW", -99.3, -64.5, -83.9, -66.1)
	buildTiledWallRun(out, "E1_WallEastS", 94.1, -85.1, 89.8, -127.1)
	buildTiledWallRun(out, "E1_WallEastM", 88.2, -138.1, 83.8, -178.8)

	-- 5) 진입로 동측 소나무·5월 벚나무
	placeTree(base, out, "Tree_Pine", 7.8, -3.4, 8.6, 1.2, "pine")
	placeTree(base, out, "Tree_Deciduous", 13.8, -3.6, 6.8, 2.7, "cherry")
end

-- 현진에버빌 2차 정문 (아치 없음, 기와 모자 벽돌 문주 2기 + 서측 석재 표지벽 + 동측 기와 경비실 + 강남5길 기와 담장)
local function buildEverville2Gate(out: Instance)
	-- (-114.78, -61.78), yaw = 6.0°: +X 동쪽, +Z 강남5길(남), -Z 단지 안쪽(북)
	local base = CFrame.new(V(-114.78, 0, -61.78) * SPM) * CFrame.Angles(0, math.rad(6.0), 0)
	local g = makeFace(base, out, 0, 0, 0)

	-- 1) 진입로 양옆 기와 모자 벽돌 문주 (u=±4.25, clear driveway 7.6m)
	for _, side in { { tag = "W", u = -4.25 }, { tag = "E", u = 4.25 } } do
		Dress.box(g, "E2_PostBase_" .. side.tag, side.u, 0.20, 0, 0.96, 0.40, 0.96, GRANITE, true)
		Dress.box(g, "E2_Post_" .. side.tag, side.u, 1.32, 0, 0.84, 1.84, 0.84, DARK_BRICK, true)
		Dress.box(g, "E2_PostRoof1_" .. side.tag, side.u, 2.34, 0, 1.18, 0.20, 1.18, ROOF_TILE)
		Dress.box(g, "E2_PostRoof2_" .. side.tag, side.u, 2.52, 0, 0.72, 0.16, 0.72, ROOF_TILE)
	end

	-- 2) 서측 낮은 석재 표지벽 ("현진에버빌 2차")
	local mon = makeFace(base, out, -7.5, -0.25, 0)
	Dress.box(mon, "E2_MonBase", 0, 0.16, 0, 4.3, 0.32, 0.68, SLATE_CAP, true)
	Dress.box(mon, "E2_MonWall", 0, 1.00, 0, 4.0, 1.38, 0.42, GRANITE, true)
	Dress.box(mon, "E2_MonCap", 0, 1.75, 0, 4.2, 0.12, 0.54, ROOF_TILE)
	Dress.sign(mon, 0, 1.04, 0.23, 3.3, 0.92, GREEN_PLAQUE, {
		{ text = "현진에버빌 2차", color = WHITE, y = 0.36, sy = 0.44 },
		{ text = "HYUNJIN  EVERVILL", color = GOLD_TEXT, y = 0.78, sy = 0.28 },
	}, { lit = true })

	-- 3) 서측 안쪽 기와 경비실 (u=-5.6, a=-3.8, TEqZUxGE·9Q-pJVySgF:250 실측: 진입로 서측, 201동·문주·차로 완전 이격)
	buildGuardhouse(base, out, "E2_Guard", -5.6, -3.8, math.pi / 2)

	-- 4) 강남5길 남변 기와 석재 담장
	buildTiledWallRun(out, "E2_WallSouth", -245.24, -46.82, -124.2, -59.5)

	-- 5) 진입로 서측 소나무·5월 벚나무
	placeTree(base, out, "Tree_Pine", -11.8, -3.5, 8.6, 0.9, "pine")
	placeTree(base, out, "Tree_Deciduous__2", -18.5, -3.6, 6.6, 3.2, "cherry")
end

return function(district: Instance): number
	local out = Instance.new("Folder")
	out.Name = "EvervilleGates"
	out.Parent = district

	local site1 = district:FindFirstChild("Site_hyeonjin_everville_1", true)
	local site2 = district:FindFirstChild("Site_hyeonjin_everville_2", true)
	local site3 = district:FindFirstChild("Site_hyeonjin_everville_3", true)

	local clearZones = {
		V(3.0, 0, 123.3), -- E3 guardhouse
		V(3.1, 0, 117.7), -- E3 west pier / totem
		V(13.0, 0, 116.5), -- E3 east pier
		V(-24.8, 0, -76.5), -- E1 monument / guard
		V(-122.2, 0, -61.3), -- E2 monument
		V(-120.8, 0, -65.0), -- E2 guard (west flank)
	}

	local gone: { [Instance]: boolean } = {}
	for _, site in { site1, site2, site3 } do
		if not site then
			continue
		end
		for _, d in site:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local nm = d.Name
			local wx = d.Position.X / SPM
			local wz = d.Position.Z / SPM
			-- 1) 비현실적 공통 문주 아치·차단기·네모 경비실 전부 제거
			if
				string.find(nm, "^SiteGate")
				or string.find(nm, "^GateBarrier")
				or string.find(nm, "^GuardHouse")
			then
				gone[d] = true
				continue
			end
			-- 2) 기와 석재 담장으로 교체하는 도로변 기존 펜스·석담 정리 (Gangnam1WestStreet x≈69.4 비침범)
			if string.find(nm, "^SiteFence") or string.find(nm, "^SiteStone") then
				local replaceFence = (site == site3 and wz < 123.5 and wx < 29.0)
					or (site == site1 and ((wz > -86.5 and wx > -100.5 and wx < 95.5) or (wx > 82.5 and wz > -181.0 and wz < -83.5)))
					or (site == site2 and wz > -61.5 and wx > -246.5 and wx < -119.0)
				if replaceFence then
					gone[d] = true
					continue
				end
			end
			-- 3) 새 문주·경비실 2.4m 이내 겹치는 화단/생울타리만 국소 정리
			if string.find(nm, "^SiteHedge") or string.find(nm, "^SitePlant") then
				for _, cz in clearZones do
					if (V(wx, 0, wz) - cz).Magnitude < 2.4 then
						gone[d] = true
						break
					end
				end
			end
		end
	end
	for d in gone do
		d:Destroy()
	end

	-- 4) E1 석재 문주벽(-25.30, -74.78) 정면 앞을 가리는 거리 쓰레기통/박스 정리 (-mc31y4z:355 실측)
	local e1Furn = district:FindFirstChild("StreetFurniture_SchoolNorth", true)
	if e1Furn then
		local binGone: { Instance } = {}
		for _, d in e1Furn:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			if string.find(d.Name, "^TrashBin") or string.find(d.Name, "^UtilityCabinet") then
				local wx = d.Position.X / SPM
				local wz = d.Position.Z / SPM
				if wx > -28.5 and wx < -21.0 and wz > -76.0 and wz < -67.5 then
					table.insert(binGone, d)
				end
			end
		end
		for _, d in binGone do
			if d.Parent then
				d:Destroy()
			end
		end
	end

	buildEverville3Gate(out)
	buildEverville1Gate(out)
	buildEverville2Gate(out)
	return 1
end
