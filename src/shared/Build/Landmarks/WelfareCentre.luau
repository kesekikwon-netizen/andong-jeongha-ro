--!strict
-- 강남7길 복지·상담센터 블록(12·16·18·13·17번지, BACKLOG B6).
-- 근거:
--   * data/observations/roadview_2026-12-16_pass1_shots/10_welfare_center.webp (카카오 로드뷰 2026-03)
--   * 네이버 거리뷰 2026-04: seOWuP2y8hMPhU9eRUR1tQ, 9Dv1mWc4ERLO6SJWbIOPuQ, AaP-NFN_DVoeuFoqwul6cw,
--     ZKkSWdTf_CJXy5JL1TZxAg, OW7JjfxTKKfEdFrPAUOf3g, VulCCMgWFth7wW4UF1_zQw, vA2KFMvI2V8xBevO0LTy9Q.
-- 전화번호·인물 사진·차량번호·상표 로고는 옮기지 않는다(HANDOVER §3).

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WOOD = Enum.Material.WoodPlanks

local WelfareCentre = {}

-- Dress.open 이 남기는 키트 간판·어닝·옥탑 등을 정리한다(실내·출입문은 보존).
local EXTRA_STRIP = {
	"^ShopSign",
	"^SubShopSign",
	"^VerticalSign",
	"^Awning",
	"^Stairhouse",
	"^BuildingNameplate",
	"^RoofSignPole",
	"^CurtainWallGlass",
	"^FacadeCanopy",
}

local function stripExtra(model: Model)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" or not d:IsA("BasePart") then
			continue
		end
		for _, pat in EXTRA_STRIP do
			if string.find(d.Name, pat) then
				d:Destroy()
				break
			end
		end
	end
end

-- 투명 유리창 뒤로 키트 전면 껍데기가 비치거나 출입문을 가리지 않도록 제거한다.
local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 안쪽 3.8m)를 막는 실내 가구만 치운다.
local KEEP_INTERIOR = {
	"^ShopFloor$",
	"^ShopCeiling$",
	"^ShopLining",
	"^CeilingLight",
	"^Shell",
	"^Entrance",
	"^StorefrontCollider",
}

local function clearDoorAisle(model: Model, face: Dress.Face, doorU: number)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" or not d:IsA("BasePart") then
			continue
		end
		local keep = false
		for _, pat in KEEP_INTERIOR do
			if string.find(d.Name, pat) then
				keep = true
				break
			end
		end
		if keep then
			continue
		end
		local rel = face.cf:ToObjectSpace(d.CFrame)
		local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
		local hy = (math.abs(rx.Y) * sx + math.abs(ry.Y) * sy + math.abs(rz.Y) * sz) / SPM
		local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
		local pos = rel.Position / SPM
		if
			pos.X + hx > doorU - 1.25
			and pos.X - hx < doorU + 1.25
			and pos.Z + hz > -3.8
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- 돌판·외장 판넬 줄눈(가로 + 세로)
local function joints(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	color: Color3,
	stagger: boolean?
)
	local span = u1 - u0
	local mid = (u0 + u1) * 0.5
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "Joint", mid, v, 0.004, span, 0.018, 0.012, { color = color })
		local offset = if stagger then (row % 2) * du * 0.5 else 0
		local curU = u0 + du * 0.5 + offset
		while curU < u1 - 0.15 do
			if v + dv <= v1 + 0.1 then
				Dress.box(
					f,
					"Joint",
					curU,
					v + dv * 0.5,
					0.004,
					0.018,
					dv,
					0.012,
					{ color = color }
				)
			end
			curU += du
		end
		row += 1
	end
end

-- 반복 세로 살 난간/퍼걸러를 Dress.weld(UnionAsync) 1파트로 합쳐 파트 수를 절감한다.
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	solid: boolean?
)
	local pieces: { BasePart } = {}
	local function addPiece(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addPiece(V(width, 0.055, 0.055), V(0, height - 0.04, 0))
	addPiece(V(width, 0.05, 0.05), V(0, 0.12, 0))
	local count = math.max(2, bars)
	for i = 0, count do
		local px = -width * 0.5 + width * i / count
		local bw = if i == 0 or i == count then 0.06 else 0.032
		addPiece(V(bw, height, bw), V(px, height * 0.5, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = solid == true
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v + height - 0.04, w, width, 0.06, 0.06, look, solid)
		Dress.box(f, name, u, v + 0.12, w, width, 0.05, 0.05, look, false)
	end
end

-- 양면 둥근 벽면 명판(리드인 서측면 등)
local function roundWallPlaque(
	f: Dress.Face,
	u: number,
	v: number,
	diam: number,
	board: Color3,
	labels: { Dress.Label }
)
	local disc = Dress.box(f, "RoundPlaque", u, v, 0.05, 0.08, diam, diam, { color = board })
	disc.Shape = Enum.PartType.Cylinder
	disc.CFrame = f.cf * CFrame.new(V(u, v, 0.05) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
	Dress.sign(f, u, v, 0.11, diam * 0.84, diam * 0.72, nil, labels, { lit = false })
end

-- ── 1) 강남7길 12: 안동아동부모상담센터 · 웅부인성교육원 (사진 10 주건물) ────────
-- 3층 밝은 회색 화강석(VWorld 2F → 실측 3F + 짙은 금속 돌출 처마), 우측(서측) 파란 유리 계단실,
-- 1층 짙은 차콜 파시아 + 흰 간판 '안동 아동부모 상담센터', 2~3층 보라파랑 간판 '웅부인성교육원'.
WelfareCentre["강남7길 12"] = function(model: Model)
	local doorU = 2.85
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	clearDoorAisle(model, F, doorU)

	local h = b.W * 0.5 -- 6.65m
	local TOP = 10.6
	local stone: Dress.Look = { color = rgb(172, 170, 168), family = "granite_panel" }
	local jointCol = rgb(124, 122, 120)
	local charcoal: Dress.Look = { color = rgb(36, 38, 44), material = METAL }
	local stairSplit = 4.35 -- 우측(서측) 파란 유리 계단실 경계

	-- 2~3층 본체(3.4..10.6m) + 옥상 짙은 금속 돌출 처마(10.6..11.1m)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "RoofEave", 0, TOP + 0.24, 0.22, b.W + 0.45, 0.48, 0.7, charcoal, true)
	Dress.box(
		F,
		"RoofSlab",
		0,
		TOP + 0.08,
		-b.D * 0.5,
		b.W + 0.1,
		0.16,
		b.D + 0.1,
		{ color = rgb(118, 120, 122), material = CONCRETE },
		true
	)

	-- 1층 전면 벽: 왼쪽 상담센터 창 2개(포스터) + 통행 가능한 출입문(doorU=2.85) + 우측 계단실 문
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = doorU - 0.92, u1 = doorU + 0.92, v0 = 0.02, v1 = 2.55 },
		{ u0 = stairSplit + 0.15, u1 = h - 0.18, v0 = 0.02, v1 = 2.65 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width * 0.5, f.width * 0.5, 0, 3.4, 0.12, stone)
		joints(f, -f.width * 0.5, f.width * 0.5, 0.8, TOP - 0.2, 0.85, 1.5, jointCol, true)
	end
	joints(F, -h, stairSplit, 3.8, TOP - 0.2, 0.85, 1.5, jointCol, true)

	-- 1층 짙은 차콜 띠 파시아(어닝 상단, -h..stairSplit)
	local fasciaW = stairSplit + h + 0.1
	local fasciaU = (-h + stairSplit) * 0.5
	Dress.box(F, "ShopFascia", fasciaU, 3.25, 0.22, fasciaW, 0.76, 0.36, charcoal, true)
	-- 흰 바탕 주간판 '안동 아동부모 상담센터' (파스텔 원 포인트, 전화번호 없음)
	Dress.sign(F, -0.9, 3.26, 0.45, 5.2, 0.68, rgb(244, 244, 242), {
		{
			text = '안동 <font color="#D4587A">아</font><font color="#4CA0C8">동</font><font color="#48A690">부</font><font color="#D89844">모</font> 상담센터',
			color = rgb(44, 54, 68),
			x = 0.54,
			sx = 0.86,
			sy = 0.72,
			thick = 0.02,
		},
	})
	-- 파스텔 장식 점 2개(간판 좌측 여백, 앞면 w=0.51)
	Dress.box(F, "SignDotA", -3.28, 3.30, 0.51, 0.22, 0.22, 0.015, { color = rgb(244, 198, 210) })
	Dress.box(F, "SignDotB", -3.06, 3.16, 0.51, 0.18, 0.18, 0.015, { color = rgb(194, 228, 232) })

	-- 1층 상담센터 파스텔 안내창 2칸 (유리 바깥 불투명 포스터 — SurfaceGui 가 Glass 뒤에 놓이지 않음)
	local frameDark: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	local win1U, win2U = -4.25, -0.55
	for _, wu in { win1U, win2U } do
		Dress.box(F, "PosterFrame", wu, 1.50, 0.16, 2.86, 2.08, 0.06, frameDark)
	end
	Dress.sign(F, win1U, 1.72, 0.22, 2.74, 1.46, rgb(228, 238, 244), {
		{
			text = "♥ 발달놀이치료\n♥ 인지학습상담\n♥ 정서행동상담",
			color = rgb(38, 62, 108),
			sx = 0.86,
			sy = 0.72,
			thick = 0.015,
		},
	}, { lit = false })
	Dress.sign(F, win1U, 0.78, 0.22, 2.74, 0.42, rgb(44, 134, 178), {
		{
			text = "안동아동부모상담센터",
			color = WHITE,
			sx = 0.84,
			sy = 0.72,
			thick = 0.015,
		},
	}, { lit = false })

	Dress.sign(F, win2U, 1.56, 0.22, 2.74, 1.88, rgb(232, 236, 240), {
		{
			text = "♥ 개인심리상담\n♥ 대인관계훈련\n♥ 부모상담교육",
			color = rgb(42, 66, 108),
			y = 0.46,
			sx = 0.86,
			sy = 0.58,
			thick = 0.015,
		},
	}, { lit = false })

	-- 1층 출입문 테두리·상부 유리·현관 매트 (통로 doorU ± 0.92 완전 개방)
	Dress.box(
		F,
		"DoorHeader",
		doorU,
		2.64,
		0.14,
		1.96,
		0.18,
		0.08,
		{ color = rgb(58, 64, 68), material = METAL }
	)
	Dress.box(
		F,
		"EntryMat",
		doorU,
		0.115,
		0.55,
		1.65,
		0.03,
		0.85,
		{ color = rgb(32, 34, 38), material = Enum.Material.Fabric }
	)
	Dress.plate(F, stairSplit - 0.28, "12")

	-- 우측(서측) 파란 반사유리 계단실 타워(1F~3F + 아치형 최상부)
	local stU = (stairSplit + h) * 0.5
	local stW = h - stairSplit - 0.16
	Dress.box(
		F,
		"StairDoorGlass",
		stU,
		1.32,
		0.08,
		stW - 0.1,
		2.55,
		0.05,
		{ color = rgb(24, 72, 76), reflect = 0.18 }
	)
	Dress.box(
		F,
		"StairAwning",
		stU,
		2.78,
		0.36,
		stW + 0.1,
		0.16,
		0.62,
		{ color = rgb(94, 146, 142), material = Enum.Material.Glass }
	).Transparency =
		0.35
	Dress.sign(F, stU + 0.45, 1.35, 0.15, 0.46, 1.45, rgb(28, 72, 138), {
		{ text = "웅\n부\n인\n성\n교\n육\n원", color = WHITE, sx = 0.78, sy = 0.88 },
	}, { lit = false })
	-- 2~3층 계단실 파란 커튼월 유리 + 가로/세로 틀
	Dress.box(F, "WindowGlass", stU, 6.75, 0.08, stW, 6.9, 0.05, {
		color = rgb(62, 118, 168),
		reflect = 0.28,
	})
	for _, mv in { 3.35, 5.1, 6.85, 8.6, 10.2 } do
		Dress.box(F, "StairMullion", stU, mv, 0.12, stW + 0.08, 0.08, 0.08, charcoal)
	end
	for _, mu in { stairSplit + 0.08, stU, h - 0.08 } do
		Dress.box(F, "StairMullion", mu, 6.75, 0.12, 0.08, 6.9, 0.08, charcoal)
	end

	-- 2층 창문 2조 (흰 틀 + 베이지 블라인드, 우측 창 안내문)
	local blindGlass = rgb(192, 150, 106)
	Dress.window(F, -4.15, 4.95, 2.75, 1.45, { frame = WHITE, glass = blindGlass, cols = 2 })
	Dress.window(F, 0.45, 4.95, 3.85, 1.45, { frame = WHITE, glass = blindGlass, cols = 3 })
	Dress.sign(F, 0.45, 4.95, 0.16, 2.2, 1.24, rgb(212, 162, 110), {
		{
			text = "인성교육\n· 사고력 · 자제력 · 교류\n각종 예방 교육 및 상담",
			color = rgb(36, 42, 68),
			sx = 0.9,
			sy = 0.78,
		},
	}, { lit = false })

	-- 2~3층 사이 대형 보라-파랑 간판 '웅부인성교육원' (전화번호 제외)
	Dress.sign(F, -0.75, 6.72, 0.24, 7.6, 1.18, rgb(92, 98, 168), {
		{
			text = "웅부인성교육원",
			color = WHITE,
			y = 0.36,
			sx = 0.68,
			sy = 0.54,
			thick = 0.025,
		},
		{
			text = "인성교육, 각종 예방교육 및 상담",
			color = rgb(230, 232, 248),
			y = 0.78,
			sx = 0.72,
			sy = 0.24,
		},
	})

	-- 3층 창문 2조 (흰 틀 + 하늘빛 유리)
	local skyGlass = rgb(94, 146, 186)
	Dress.window(F, -4.15, 8.65, 2.75, 1.45, { frame = WHITE, glass = skyGlass, cols = 2 })
	Dress.window(F, 0.45, 8.65, 3.85, 1.45, { frame = WHITE, glass = skyGlass, cols = 3 })

	-- 양 모서리 세로 돌출 간판 (동측 '눈높이 러닝센터', 서측 '웅부인성교육원', 전화번호 없음)
	Dress.blade(F, -h + 0.14, 5.15, 0.72, 2.65, WHITE, {
		{
			text = "눈\n높\n이",
			color = rgb(198, 36, 46),
			y = 0.26,
			sx = 0.78,
			sy = 0.42,
			thick = 0.025,
		},
		{ text = "러\n닝\n센\n터", color = INK, y = 0.72, sx = 0.74, sy = 0.44, thick = 0.02 },
	})
	Dress.blade(F, h - 0.14, 5.8, 0.68, 2.55, rgb(44, 62, 138), {
		{
			text = "웅\n부\n인\n성\n교\n육\n원",
			color = WHITE,
			sx = 0.74,
			sy = 0.88,
			thick = 0.02,
		},
	})

	-- 측면·후면 창문
	for _, v in { 5.0, 8.5 } do
		Dress.window(R, -1.8, v, 1.5, 1.3, { frame = WHITE, glass = skyGlass })
		Dress.window(R, 2.2, v, 1.5, 1.3, { frame = WHITE, glass = skyGlass })
		Dress.window(B, -2.5, v, 1.8, 1.3, { frame = WHITE, glass = skyGlass })
		Dress.window(B, 2.5, v, 1.8, 1.3, { frame = WHITE, glass = skyGlass })
	end

	-- 전면 1.8m 콘크리트 주차 앞마당 + 사선 주차선 + 동측(L) 에어컨 실외기·강남7길 도로명판
	Dress.box(
		F,
		"FrontApron",
		0,
		0.05,
		0.95,
		b.W - 0.2,
		0.1,
		1.85,
		{ color = rgb(138, 134, 128), material = CONCRETE },
		true
	)
	for _, lu in { -5.4, -1.2, 1.7 } do
		local line = Dress.box(
			F,
			"ParkingLine",
			lu,
			0.11,
			1.05,
			0.1,
			0.02,
			1.6,
			{ color = rgb(228, 226, 220) }
		)
		line.CFrame *= CFrame.Angles(0, math.rad(22), 0)
	end
	Dress.box(L, "ACUnit", -b.D * 0.5 + 1.0, 0.65, 0.28, 0.86, 0.78, 0.36, {
		color = rgb(224, 224, 220),
		material = METAL,
	}, true)
	-- 사진 10 중앙 전주 위 파란 도로명판 '강남7길 Gangnam 7-gil' + 주차금지 표지판(P)
	local poleU = -h - 0.35
	Dress.box(
		F,
		"StreetPole",
		poleU,
		2.3,
		1.55,
		0.22,
		4.6,
		0.22,
		{ color = rgb(156, 154, 150), material = CONCRETE },
		true
	)
	Dress.sign(F, poleU + 0.55, 3.65, 1.55, 1.05, 0.34, rgb(28, 66, 138), {
		{ text = "강남7길", color = WHITE, y = 0.36, sy = 0.52, thick = 0.02 },
		{ text = "Gangnam 7-gil", color = rgb(224, 232, 248), y = 0.78, sy = 0.28 },
	}, { lit = false })
	Dress.box(F, "ParkStandBase", poleU + 0.15, 0.24, 1.82, 0.28, 0.38, 0.28, charcoal, true)
	Dress.sign(F, poleU + 0.15, 0.62, 1.82, 0.36, 0.42, WHITE, {
		{ text = "주차금지\n(P)", color = INK, sx = 0.86, sy = 0.82, thick = 0.015 },
	}, { lit = false })
end

-- ── 2~3) 강남7길 16(해오름 A) · 강남7길 18(해오름 B) 공용 필로티 빌더 ────────────
-- 사진 10 중앙 좌측 붉은 벽돌빛 주차장·줄무늬 석재 기둥·금빛 계단실 창·파스텔 세로 띠의 쌍둥이 건물.
local function buildHaeorum(model: Model, title: string, plateNum: string, hasGasPipe: boolean)
	local b = Dress.open(model, { everything = true, pilotiFacing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W * 0.5
	local PILOTI_H = 3.15
	local TOP = 9.45
	local TOWER_TOP = 11.15

	local bodyStone: Dress.Look = { color = rgb(146, 140, 144), family = "granite_panel" }
	local jointCol = rgb(104, 100, 104)
	local darkGranite: Dress.Look =
		{ color = rgb(44, 42, 44), family = "tile_dark", reflect = 0.06 }
	local lightStripe: Dress.Look = { color = rgb(164, 154, 146), family = "granite_panel" }
	local goldFrame = rgb(172, 148, 86)
	local skyGlass = rgb(56, 118, 168)
	local redApron: Dress.Look = { color = rgb(156, 78, 72), material = CONCRETE }
	local pergolaWood: Dress.Look = { color = rgb(116, 86, 64), material = WOOD }

	-- 2~3층 본체 + 옥상 4층 테라스 파라펫 + 중앙 돌출 계단실 타워
	Dress.mass(F, "Body", -h, h, PILOTI_H, TOP, 0, b.D, bodyStone)
	Dress.box(
		F,
		"RoofSlab",
		0,
		TOP + 0.08,
		-b.D * 0.5,
		b.W,
		0.16,
		b.D,
		{ color = rgb(124, 122, 122), material = CONCRETE },
		true
	)
	-- 중앙 계단실 타워(살짝 돌출, 지붕까지 상승 + 갈색 갓 처마)
	local tw = 2.6
	Dress.mass(F, "StairTower", -tw * 0.5, tw * 0.5, PILOTI_H, TOWER_TOP, -0.25, 2.8, bodyStone)
	Dress.box(
		F,
		"TowerCap",
		0,
		TOWER_TOP + 0.18,
		0.16,
		tw + 0.5,
		0.34,
		0.85,
		{ color = rgb(78, 54, 48), material = METAL },
		true
	)

	-- 1층 필로티: 붉은 콘크리트 바닥(앞마당 4.05m + 필로티 내부) + 흰 주차선 4칸
	local apronOut = 4.05
	local apronDepth = apronOut + b.D
	Dress.box(
		F,
		"RedParkingApron",
		0,
		0.05,
		(apronOut - b.D) * 0.5,
		b.W - 0.12,
		0.10,
		apronDepth,
		redApron,
		true
	)
	-- 앞마당 흰 주차 구획선(4개 베이) + 도로쪽 경계선
	Dress.box(
		F,
		"ApronFrontLine",
		0,
		0.11,
		apronOut - 0.12,
		b.W - 0.3,
		0.02,
		0.12,
		{ color = WHITE }
	)
	for i = 0, 4 do
		local lx = -h + 0.25 + i * ((b.W - 0.5) / 4)
		Dress.box(
			F,
			"ParkingLine",
			lx,
			0.11,
			apronOut * 0.5,
			0.11,
			0.02,
			apronOut - 0.1,
			{ color = WHITE }
		)
	end

	-- 1층 필로티 어두운 화강석 상인방 띠(2.65..3.15m) + 코치 벽등 2개 + 줄무늬 기둥 4개
	Dress.box(F, "PilotiBeam", 0, 2.90, 0.12, b.W + 0.08, 0.52, 0.42, darkGranite, true)
	Dress.box(F, "PilotiTrim", 0, 3.18, 0.20, b.W + 0.16, 0.10, 0.34, lightStripe)
	-- 천장 슬래브(필로티 안쪽)
	Dress.box(
		F,
		"PilotiCeiling",
		0,
		PILOTI_H - 0.12,
		-b.D * 0.5,
		b.W - 0.1,
		0.24,
		b.D - 0.1,
		{ color = rgb(138, 136, 134), material = CONCRETE },
		true
	)
	-- 가로 줄무늬 기둥 4개(양 끝 + 로비 양옆) — 차량 진입 통로 완전 개방!
	local colUs = { -h + 0.34, -1.78, 1.78, h - 0.34 }
	for _, cu in colUs do
		Dress.box(F, "PilotiPillar", cu, 1.32, -0.05, 0.58, 2.64, 0.58, darkGranite, true)
		for _, sv in { 0.42, 1.05, 1.68, 2.30 } do
			Dress.box(F, "PillarStripe", cu, sv, 0.25, 0.60, 0.24, 0.04, lightStripe)
		end
	end
	-- 후면·측면 필로티 벽(주차 공간 안쪽 깊이 6.8m 확보)
	Dress.mass(F, "PilotiBack", -h, h, 0, PILOTI_H, b.D - 1.2, b.D, bodyStone)
	Dress.mass(F, "PilotiSideL", -h, -h + 0.35, 0, PILOTI_H, 2.8, b.D, bodyStone)
	Dress.mass(F, "PilotiSideR", h - 0.35, h, 0, PILOTI_H, 2.8, b.D, bodyStone)

	-- 중앙 로비(u = -1.5..+1.5): 체크무늬 타일 바닥 + 금빛 이중 유리 현관 + '해오름 A/B' 명패
	Dress.box(
		F,
		"LobbyFloor",
		0,
		0.08,
		-1.35,
		3.1,
		0.06,
		2.8,
		{ color = rgb(198, 196, 192), material = Enum.Material.Marble },
		true
	)
	for ix = -1, 1 do
		Dress.box(
			F,
			"LobbyChecker",
			ix * 0.85,
			0.115,
			-0.45,
			0.42,
			0.02,
			0.42,
			{ color = rgb(36, 38, 42) }
		)
	end
	Dress.box(F, "LobbyCanopy", 0, 2.52, -0.15, 3.25, 0.28, 1.15, darkGranite, true)
	Dress.sign(F, 0, 2.52, 0.48, 1.55, 0.26, rgb(32, 34, 38), {
		{ text = title, color = rgb(236, 230, 214), sx = 0.86, sy = 0.78, thick = 0.015 },
	}, { lit = false })
	-- 금빛 프레임 투명 로비 유리(중앙 문 개방 가능하도록 비충돌)
	Dress.box(
		F,
		"LobbyFrame",
		0,
		1.25,
		-1.45,
		2.95,
		2.42,
		0.08,
		{ color = goldFrame, material = METAL }
	)
	Dress.pane(F, 0, 1.25, 2.75, 2.24, rgb(42, 68, 72), 0.55).CFrame = F.cf
		* CFrame.new(V(0, 1.25, -1.45) * SPM)
	for _, mu in { -0.7, 0, 0.7 } do
		Dress.box(
			F,
			"LobbyMullion",
			mu,
			1.25,
			-1.40,
			0.06,
			2.28,
			0.08,
			{ color = goldFrame, material = METAL }
		)
	end
	Dress.plate(F, h - 0.34, plateNum)

	-- 코치 벽등 2개(상인방 양쪽)
	for _, lu in { -2.4, 2.4 } do
		Dress.box(F, "WallLamp", lu, 2.72, 0.36, 0.16, 0.26, 0.16, {
			color = rgb(255, 224, 168),
			material = Enum.Material.Neon,
		})
	end

	-- 2~3층 중앙 파란 유리·금빛 틀 계단실(2열 x 6단)
	Dress.box(F, "WindowGlass", 0, 7.15, 0.30, 2.05, 7.25, 0.05, {
		color = skyGlass,
		reflect = 0.26,
	})
	for _, mu in { -1.04, 0, 1.04 } do
		Dress.box(F, "GoldMullion", mu, 7.15, 0.34, 0.08, 7.3, 0.08, {
			color = goldFrame,
			material = METAL,
		})
	end
	for i = 0, 6 do
		local mv = 3.55 + i * 1.2
		Dress.box(F, "GoldMullion", 0, mv, 0.34, 2.12, 0.08, 0.08, {
			color = goldFrame,
			material = METAL,
		})
	end

	-- 계단실 양옆 파스텔 라벤더/크림 세로 띠 + 작은 금틀 슬릿 창
	for _, sideSign in { -1, 1 } do
		local su = sideSign * 1.88
		Dress.box(F, "PastelBand", su, 6.35, 0.03, 0.58, 6.1, 0.04, { color = rgb(228, 220, 226) })
		for _, sv in { 4.5, 6.2, 7.9 } do
			Dress.window(F, su, sv, 0.34, 0.72, {
				frame = goldFrame,
				glass = rgb(138, 152, 162),
				cols = 1,
				w = 0.04,
			})
		end
	end

	-- 2~3층 좌우 메인 창 + 짙은 갈회색 인방 눈썹
	for _, sideSign in { -1, 1 } do
		local wu = sideSign * (h - 2.2)
		for _, wv in { 4.7, 7.55 } do
			Dress.window(F, wu, wv, 1.85, 1.38, {
				frame = goldFrame,
				glass = rgb(98, 128, 146),
				cols = 2,
			})
			Dress.box(F, "WindowEyebrow", wu, wv + 0.84, 0.10, 2.25, 0.22, 0.16, darkGranite)
		end
	end

	-- 서측(+h) 끝 세로 모서리 유리 띠 (9Dv1mWc4ERLO6SJWbIOPuQ 실측)
	Dress.box(F, "WindowGlass", h - 0.45, 6.3, 0.06, 0.52, 5.8, 0.04, {
		color = rgb(44, 62, 72),
		reflect = 0.2,
	})
	for _, mv in { 3.5, 5.4, 7.3, 9.1 } do
		Dress.box(F, "CornerMullion", h - 0.45, mv, 0.09, 0.58, 0.07, 0.07, {
			color = goldFrame,
			material = METAL,
		})
	end

	-- 4층 옥상 테라스 파라펫 + 용접 목재 퍼걸러 난간 + 얕은 경사지붕 띠
	for _, sideSign in { -1, 1 } do
		local spanW = h - tw * 0.5 - 0.35
		local midU = sideSign * (tw * 0.5 + spanW * 0.5 + 0.15)
		Dress.box(F, "RoofParapet", midU, TOP + 0.28, -0.1, spanW, 0.56, 0.22, bodyStone, true)
		weldedRail(F, "RoofPergolaRail", midU, TOP + 0.56, -0.05, spanW, 0.82, 8, pergolaWood, true)
		Dress.box(
			F,
			"RoofBeamTop",
			midU,
			TOP + 1.42,
			-0.25,
			spanW + 0.2,
			0.14,
			0.55,
			{ color = rgb(98, 66, 56), material = METAL }
		)
	end

	-- 외벽 줄눈 + 측면/후면 창
	joints(F, -h, h, PILOTI_H + 0.4, TOP - 0.2, 0.9, 1.6, jointCol, false)
	for _, f in { L, R, B } do
		joints(
			f,
			-f.width * 0.5,
			f.width * 0.5,
			PILOTI_H + 0.4,
			TOP - 0.2,
			0.9,
			1.6,
			jointCol,
			false
		)
		for _, wv in { 4.7, 7.6 } do
			Dress.window(f, -f.width * 0.24, wv, 1.4, 1.25, { frame = goldFrame, glass = skyGlass })
			Dress.window(f, f.width * 0.24, wv, 1.4, 1.25, { frame = goldFrame, glass = skyGlass })
		end
	end

	-- 16↔18 사이 노란 가스배관 보호대(실물 디테일)
	if hasGasPipe then
		Dress.box(F, "GasPipeGuard", -h + 0.08, 0.85, 0.36, 0.18, 1.5, 0.18, {
			color = rgb(232, 188, 36),
			material = METAL,
		}, true)
	end
end

WelfareCentre["강남7길 16"] = function(model: Model)
	buildHaeorum(model, "해 오 름 A", "16", true)
end

WelfareCentre["강남7길 18"] = function(model: Model)
	buildHaeorum(model, "해 오 름 B", "18", false)
end

-- ── 4) 강남7길 13: 동양빌딩 · DS수학 (12번지 맞은편 북측) ────────────────────────
-- 3층 밝은 회색 화강석, 남측 정면 3단 돌계단 + 통행 가능한 이중 유리문 + 연두빛 노랑 'DS수학' 간판,
-- 동측 골목면 '동양빌딩' 현관 + 녹색 유리 계단실 + 노랑 세로 돌출 간판(전화번호·사진 제외).
WelfareCentre["강남7길 13"] = function(model: Model)
	local doorU = 0.0
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	clearDoorAisle(model, F, doorU)

	local h = b.W * 0.5 -- 3.0m
	local TOP = 10.2
	local stone: Dress.Look = { color = rgb(164, 162, 164), family = "granite_panel" }
	local jointCol = rgb(118, 116, 118)
	local limeYellow = rgb(194, 208, 56)
	local darkGreen = rgb(44, 96, 54)
	local skyGlass = rgb(124, 162, 174)

	-- 2~3층 본체 + 평지붕 난간벽
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(146, 146, 148))

	-- 1층 전면 벽: 중앙 통행 가능한 DS수학 출입문(doorU=0) + 양옆 안내 포스터창
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = doorU - 0.92, u1 = doorU + 0.92, v0 = 0.02, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width * 0.5, f.width * 0.5, 0, 3.4, 0.12, stone)
		joints(f, -f.width * 0.5, f.width * 0.5, 0.85, TOP - 0.2, 0.85, 1.4, jointCol, true)
	end
	joints(F, -h, h, 3.8, TOP - 0.2, 0.85, 1.4, jointCol, true)

	-- 전면 3단 화강석 진입 계단(폭 2.5m, 깊이 0.95m — 보도와 충분한 이격 유지, 단차 0.14m씩)
	for step = 1, 3 do
		local sh = step * 0.14
		local sd = 1.05 - (step - 1) * 0.30
		Dress.box(
			F,
			"EntryStep",
			doorU,
			sh - 0.07,
			sd * 0.5,
			2.55,
			0.14,
			sd,
			{ color = rgb(146, 144, 142), family = "granite_panel" },
			true
		)
	end
	-- 출입문 양옆 파란 'Mathematics' 세로 띠 + 상부 유리 틀
	for _, sx in { -1.16, 1.16 } do
		Dress.sign(F, sx, 1.42, 0.18, 0.42, 2.05, rgb(44, 96, 178), {
			{ text = "M\na\nt\nh", color = rgb(216, 232, 252), sx = 0.72, sy = 0.86 },
		}, { lit = false })
	end
	-- 좌·우 소형 안내 포스터(인물 사진·전화번호 제외)
	Dress.sign(F, -2.18, 1.62, 0.18, 1.32, 1.12, rgb(236, 240, 246), {
		{
			text = "수학을\n꽉 잡으면\n성적이 잡힌다",
			color = rgb(36, 58, 118),
			sx = 0.88,
			sy = 0.72,
		},
	}, { lit = false })
	Dress.sign(F, 2.18, 1.62, 0.18, 1.32, 1.12, rgb(242, 242, 240), {
		{
			text = "초.중.고\n수학전문학원\nDS수학",
			color = INK,
			sx = 0.88,
			sy = 0.76,
			thick = 0.015,
		},
	}, { lit = false })

	-- 1층 상단 연두-노랑 주간판 '초.중.고 수학전문학원 DS수학' + 녹색 어닝 (전화번호 없음)
	Dress.sign(F, 0, 3.55, 0.24, 5.2, 1.12, limeYellow, {
		{
			text = "초.중.고\n수학전문학원",
			color = rgb(26, 46, 28),
			x = 0.20,
			sx = 0.34,
			sy = 0.58,
		},
		{ text = "D S 수 학", color = INK, x = 0.68, sx = 0.56, sy = 0.72, thick = 0.025 },
	})
	Dress.awning(F, 0, 2.98, 4.9, 0.45, 0.18, darkGreen)

	-- 2~3층 흰 틀 창문 + 2층 갈색 글자 '주식회사 동양중기'
	Dress.window(F, 0, 5.25, 3.6, 1.55, { frame = WHITE, glass = skyGlass, cols = 3 })
	Dress.window(F, 0, 8.45, 3.6, 1.55, { frame = WHITE, glass = skyGlass, cols = 3 })
	Dress.sign(F, 0, 6.65, 0.14, 4.6, 0.62, nil, {
		{
			text = "주식회사 동양중기",
			color = rgb(98, 72, 48),
			sx = 0.88,
			sy = 0.78,
			thick = 0.02,
		},
	}, { lit = false })

	-- 동측면(R, D=9.0m, 남북 골목면 — w <= 0.78m 로 yard_088 이격 보장):
	-- 남쪽 'DS수학' 세로 돌출간판 + 중앙 'DS수학' 노랑 띠 + 북쪽 '동양빌딩' 현관 & 녹색 계단실 유리
	local rh = b.D * 0.5 -- 4.5m
	Dress.blade(R, -rh + 0.45, 5.25, 0.64, 2.75, limeYellow, {
		{ text = "초.중.고", color = darkGreen, y = 0.14, sx = 0.82, sy = 0.14 },
		{ text = "D\nS\n수\n학", color = INK, y = 0.60, sx = 0.78, sy = 0.72, thick = 0.025 },
	})
	Dress.sign(R, -1.25, 2.65, 0.18, 4.3, 0.96, limeYellow, {
		{
			text = "DS수학  초.중.고  수학전문학원",
			color = INK,
			sx = 0.90,
			sy = 0.62,
			thick = 0.02,
		},
	})
	Dress.window(
		R,
		-1.25,
		5.5,
		4.1,
		1.65,
		{ frame = rgb(44, 52, 56), glass = rgb(88, 128, 124), cols = 3 }
	)
	Dress.window(R, -1.25, 8.45, 4.1, 1.55, { frame = WHITE, glass = skyGlass, cols = 3 })
	-- 동측 북쪽 '동양빌딩' 현관 + 녹색 반사유리 계단실
	local lobU = 2.65
	Dress.box(R, "DongyangCanopy", lobU, 2.95, 0.24, 2.7, 0.78, 0.42, {
		color = rgb(44, 38, 36),
		material = METAL,
	}, true)
	Dress.sign(R, lobU, 2.95, 0.48, 2.4, 0.56, rgb(44, 38, 36), {
		{ text = "동양빌딩", color = WHITE, sx = 0.72, sy = 0.72, thick = 0.02 },
	})
	Dress.box(
		R,
		"LobbyDoor",
		lobU,
		1.28,
		0.08,
		2.2,
		2.5,
		0.06,
		{ color = rgb(42, 92, 86), reflect = 0.18 }
	)
	Dress.plate(R, rh - 0.35, "13")
	Dress.box(R, "WindowGlass", lobU, 6.75, 0.08, 2.2, 6.6, 0.05, {
		color = rgb(62, 118, 116),
		reflect = 0.24,
	})
	for _, mv in { 3.55, 5.15, 6.75, 8.35, 9.85 } do
		Dress.box(R, "StairMullion", lobU, mv, 0.11, 2.28, 0.07, 0.07, {
			color = rgb(42, 46, 50),
			material = METAL,
		})
	end
	for _, wv in { 5.2, 8.4 } do
		Dress.window(L, 0, wv, 2.2, 1.3, { frame = WHITE, glass = skyGlass })
		Dress.window(B, 0, wv, 2.4, 1.3, { frame = WHITE, glass = skyGlass })
	end
end

-- ── 5) 강남7길 17: 리드인 독서논술학원 (16·18번지 맞은편 북측) ───────────────────
-- 3층 중간 회색 화강석 격자 판넬, 서측 코너 통행 가능한 출입구 + 빨간 우체통 + 'READ IN' 세로 간판,
-- 정면 흰 파시아 'READIN 독서테라피 리드인 독서논술학원' + 2층 용접 난간 + 동측 창 '대한민국 독서교육 바로 잡는다!'.
WelfareCentre["강남7길 17"] = function(model: Model)
	local doorU = -5.6
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	clearDoorAisle(model, F, doorU)

	local h = b.W * 0.5 -- 7.3m
	local TOP = 10.4
	local stone: Dress.Look = { color = rgb(134, 138, 142), family = "granite_panel" }
	local jointCol = rgb(88, 92, 96)
	local charcoal: Dress.Look = { color = rgb(36, 40, 46), material = METAL }
	local navy = rgb(24, 48, 98)
	local silverRail: Dress.Look = { color = rgb(164, 168, 174), material = METAL }
	local skyGlass = rgb(94, 128, 144)

	-- 2~3층 본체 + 평지붕 난간벽
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(120, 124, 128))

	-- 1층 전면 벽: 서측 코너 통행 가능 출입구(doorU=-5.6) + 좌중간 리드인 유리창(불투명/반투명)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = doorU - 0.88, u1 = doorU + 0.88, v0 = 0.02, v1 = 2.65 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width * 0.5, f.width * 0.5, 0, 3.4, 0.12, stone)
		joints(f, -f.width * 0.5, f.width * 0.5, 0.85, TOP - 0.2, 0.85, 1.4, jointCol, false)
	end
	joints(F, -h, h, 3.5, TOP - 0.2, 0.85, 1.4, jointCol, false)

	-- 서측 코너 출입구(doorU=-5.6) 어두운 서라운드 + 상단 안내 + 빨간 우체통 + 번호판 '17'
	Dress.box(F, "DoorSurroundTop", doorU, 2.95, 0.16, 2.35, 0.62, 0.16, charcoal, true)
	Dress.sign(F, doorU, 2.96, 0.27, 2.0, 0.34, rgb(32, 36, 42), {
		{ text = "리드인 독서논술", color = WHITE, sx = 0.86, sy = 0.72 },
	})
	Dress.box(F, "RedMailbox", -h + 0.25, 1.05, 0.42, 0.26, 0.42, 0.22, {
		color = rgb(198, 40, 44),
		material = METAL,
	}, true)
	Dress.plate(F, doorU + 1.08, "17")

	-- 좌중간 리드인 쇼윈도(u = -4.2..+0.4) — 어두운 차콜 프레임 + 네이비 안내 포스터(전화번호 제외)
	local shopU, shopW = -1.9, 4.4
	Dress.box(F, "ShopFrame", shopU, 1.48, 0.16, shopW + 0.16, 2.86, 0.08, charcoal)
	Dress.sign(F, shopU, 1.48, 0.22, shopW, 2.74, rgb(42, 46, 52), {
		{
			text = "국내유일 독서테라피",
			color = rgb(228, 224, 212),
			y = 0.14,
			sx = 0.88,
			sy = 0.14,
		},
		{
			text = "READIN\n독서로 키우는\n읽기의 힘!",
			color = WHITE,
			y = 0.58,
			sx = 0.84,
			sy = 0.54,
			thick = 0.015,
		},
	}, { lit = false })

	-- 1층 흰 주간판 'READIN 독서테라피 리드인 독서논술학원' (전화번호 제외)
	Dress.box(F, "SignCase", shopU, 3.68, 0.24, shopW + 0.5, 1.18, 0.28, {
		color = rgb(224, 226, 228),
		material = METAL,
	})
	Dress.sign(F, shopU, 3.68, 0.40, shopW + 0.36, 1.08, WHITE, {
		{
			text = "READIN\n독서테라피",
			color = rgb(44, 54, 68),
			x = 0.16,
			sx = 0.26,
			sy = 0.66,
		},
		{
			text = "리드인 독서논술학원",
			color = INK,
			x = 0.64,
			y = 0.42,
			sx = 0.68,
			sy = 0.46,
			thick = 0.025,
		},
		{
			text = "경북2지사 직영원",
			color = rgb(72, 76, 84),
			x = 0.64,
			y = 0.78,
			sx = 0.52,
			sy = 0.20,
		},
	})

	-- 서남 코너 대형 세로 간판 'READ IN / 리드인 독서논술학원' (전화번호 제외)
	Dress.blade(F, -h + 0.22, 6.15, 0.88, 3.25, WHITE, {
		{
			text = "R\nE\nA\nD\nIN",
			color = INK,
			x = 0.68,
			y = 0.44,
			sx = 0.46,
			sy = 0.74,
			thick = 0.025,
		},
		{
			text = "리\n드\n인\n독서\n논술",
			color = rgb(44, 48, 56),
			x = 0.24,
			y = 0.52,
			sx = 0.36,
			sy = 0.82,
		},
	})

	-- 우측(동측) 1층 창 + 네이비 포스터 '대한민국 독서교육 바로 잡는다!'
	Dress.window(F, 3.9, 1.65, 3.1, 1.48, { frame = WHITE, glass = skyGlass, cols = 3 })
	Dress.sign(F, 3.9, 1.65, 0.16, 1.25, 1.38, navy, {
		{
			text = "대한민국\n독서교육\n바로 잡는다!",
			color = rgb(244, 212, 78),
			sx = 0.88,
			sy = 0.76,
			thick = 0.015,
		},
	}, { lit = false })

	-- 2~3층 창문 + 2층 리드인 상부 용접 은색 발코니 난간 + 에어컨 실외기
	Dress.window(F, shopU, 5.45, 3.7, 1.75, { frame = rgb(88, 92, 98), glass = skyGlass, cols = 3 })
	weldedRail(F, "BalconyRail", shopU, 4.55, 0.24, 3.85, 0.92, 14, silverRail, false)
	Dress.window(F, 3.9, 5.55, 2.8, 1.55, { frame = WHITE, glass = skyGlass, cols = 2 })
	Dress.box(F, "ACUnit", 2.0, 4.75, 0.32, 0.86, 0.62, 0.36, {
		color = rgb(228, 228, 224),
		material = METAL,
	})
	Dress.window(F, shopU, 8.55, 3.7, 1.65, { frame = WHITE, glass = skyGlass, cols = 3 })
	Dress.window(F, 3.9, 8.55, 2.8, 1.55, { frame = WHITE, glass = skyGlass, cols = 2 })

	-- 서측면(L, D=11.2m, 남북 골목면): 원형 네이비 표지 '대한민국 독서교육 바로 잡는다!' + 원형 창
	roundWallPlaque(L, 1.4, 3.8, 0.95, navy, {
		{
			text = "대한민국\n독서교육\n바로 잡는다!",
			color = rgb(244, 212, 78),
			sx = 0.86,
			sy = 0.78,
		},
	})
	local portHole = Dress.box(L, "RoundWindow", -1.6, 8.6, 0.05, 0.08, 0.82, 0.82, {
		color = skyGlass,
		reflect = 0.22,
	})
	portHole.Shape = Enum.PartType.Cylinder
	portHole.CFrame = L.cf
		* CFrame.new(V(-1.6, 8.6, 0.05) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	for _, wv in { 5.4, 8.5 } do
		Dress.window(R, 0, wv, 2.2, 1.35, { frame = WHITE, glass = skyGlass })
		Dress.window(B, -3.0, wv, 2.0, 1.35, { frame = WHITE, glass = skyGlass })
		Dress.window(B, 3.0, wv, 2.0, 1.35, { frame = WHITE, glass = skyGlass })
	end
end

return WelfareCentre
