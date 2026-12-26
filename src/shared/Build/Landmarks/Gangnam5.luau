--!strict
-- 강남5길 남측 구간 건물(53·55·59·61번지).
-- 근거: 네이버 거리뷰 2026-04-10 (NtLzmEwhg3·VU3SzQhssX·FMgQSkUcul·cY9U_Z2skN·JrXqPnxlSm·DKmIzAha9C·
-- OWIqlXTy2y·2z304DNrKn·e_5uf5p_Wp·wpE2r_rzlm). 전화번호·인물·차량번호·상표 도안은 옮기지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WOOD = Enum.Material.WoodPlanks

local Gangnam5 = {}

-- Dress.open 이 남기는 키트 간판·어닝·옥탑(ShopSign/SubShopSign/VerticalSign/Awning/Stairhouse)을
-- 추가로 걷어 내 오표기 간판이나 1층 지붕 위 공중 옥탑이 튀어나오지 않게 한다. (실내·출입문은 보존)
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

-- doorAt 으로 출입문을 옮긴 건물: 기존 키트 문 위치 기준으로 놓인 실내 가구가
-- 새 출입 통로(문 중심 ±1.25m, 안쪽 3.8m)를 가로막지 않도록 통로 안 가구만 정리한다.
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

-- 투명 유리창 뒤로 키트 전면 껍데기(ShellFrontPier*/ShellFrontHeader)가 비치지 않도록 제거
local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

-- 오블라디 양면 검은 지주간판(동·서 도로 방향을 바라봄, 전화번호 제외)
local function obladiStandSign(f: Dress.Face, u: number, w: number)
	local postLook: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	for _, dw in { -0.34, 0.34 } do
		Dress.box(f, "SignLeg", u, 1.55, w + dw, 0.08, 3.1, 0.08, postLook, true)
	end
	Dress.box(f, "StandSignBody", u, 2.35, w, 0.12, 1.95, 0.76, { color = rgb(28, 30, 34) }, true)
	for _, yaw in { -math.pi / 2, math.pi / 2 } do
		local sideFace: Dress.Face = {
			cf = f.cf * CFrame.new(Vector3.new(u, 0, w) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 0.76,
			parent = f.parent,
		}
		Dress.sign(sideFace, 0, 2.35, 0.08, 0.68, 1.82, rgb(28, 30, 34), {
			{ text = "BISTRO", color = rgb(224, 224, 220), y = 0.1, sy = 0.1 },
			{
				text = "오\n블\n라\n디",
				color = WHITE,
				x = 0.34,
				y = 0.56,
				sx = 0.46,
				sy = 0.68,
				thick = 0.025,
			},
			{
				text = "W\nI\nN\nE\n&amp;\nP\nA\nS\nT\nA",
				color = rgb(206, 208, 212),
				x = 0.78,
				y = 0.56,
				sx = 0.26,
				sy = 0.68,
			},
		})
	end
end

-- 넓은 석재·타일 판 줄눈
local function joints(f: Dress.Face, v0: number, v1: number, dv: number, du: number, color: Color3)
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.018, 0.012, { color = color })
		for u = -f.width / 2 + 0.45 + (row % 2) * du / 2, f.width / 2 - 0.15, du do
			if v + dv <= v1 + 0.1 then
				Dress.box(f, "Joint", u, v + dv / 2, 0.004, 0.018, dv, 0.012, { color = color })
			end
		end
		row += 1
	end
end

-- 지정한 수평 방향(dirXZ)을 향하는 면을 정면(N)으로 잡고, 좌(L)·우(R)·뒤(B)와 폭·깊이를 돌려준다.
-- BuildingPlacement 에 quarterTurn 이 없는 건물도 도로(강남5길 북쪽 -Z) 쪽으로 정면을 맞추기 위해 사용한다.
local function orientNorth(
	b: Dress.Building
): (Dress.Face, Dress.Face, Dress.Face, Dress.Face, number, number)
	local ring = { b.front, b.right, b.back, b.left }
	local best = 1
	local bestDot = -2
	for i, face in ring do
		local n = face.cf.ZVector
		local dot = -n.Z -- 북쪽(-Z)과 가장 가까운 바깥 법선
		if dot > bestDot then
			bestDot = dot
			best = i
		end
	end
	local N = ring[best]
	local R = ring[(best % 4) + 1]
	local B = ring[((best + 1) % 4) + 1]
	local L = ring[((best + 2) % 4) + 1]
	return N, L, R, B, N.width, R.width
end

-- 유리 전면(멀리언 포함). solid 면 뒤가 벽이라 불투명 유리로, 아니면 투과 유리로 깐다.
local function glazing(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	solid: boolean?
)
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, 0.14, w, h, 0.03, { color = tint, reflect = 0.14 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.45)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, 0.17, 0.06, h, 0.07, fl)
	end
	for _, v in { v0 + 0.03, v1 - 0.03 } do
		Dress.box(f, "ShopMullion", mid, v, 0.17, w, 0.06, 0.07, fl)
	end
end

-- 61 강남왕족발 · BIGSTAR PIZZA · Ellina: 밝은 회색 화강석 3층 상가주택
-- 근거: NtLzmEwhg366xuHFdAnhyA(173°) · VU3SzQhssXf4yVACI8-vKw(173°) · 2z304DNrKnojgUljfIXxXQ(83°)
Gangnam5["강남5길 61"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	stripExtra(model)
	local N, L, R, B, NW, ND = orientNorth(b)
	local h, TOP = NW / 2, 10.6
	local stone: Dress.Look = { color = rgb(174, 176, 180), family = "granite_panel" }
	local trim: Dress.Look = { color = rgb(54, 58, 64), material = METAL }
	local frame, glass = rgb(56, 62, 68), rgb(64, 88, 94)

	-- 상층 본체(북면 기준) 및 줄눈
	Dress.mass(N, "Body", -h, h, 3.4, TOP, 0, ND, stone)
	joints(N, 3.6, TOP - 0.2, 0.85, 1.4, rgb(134, 136, 140))
	for _, f in { L, R, B } do
		joints(f, 3.6, TOP - 0.2, 0.85, 1.6, rgb(134, 136, 140))
	end

	-- 1층 외벽: 키트 출입문(b.front)은 반드시 비워 통과 가능하게 유지
	local frontIsNorth = (N == b.front)
	local door = b.doorU or 0
	if frontIsNorth then
		Dress.wall(N, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
			{ u0 = -h + 0.25, u1 = -0.35, v0 = 0.05, v1 = 2.55 },
			{ u0 = -0.1, u1 = h - 0.25, v0 = 0.02, v1 = 2.55 },
		})
	else
		Dress.wall(N, "Stone1F", -h, h, 0, 3.4, 0.14, stone)
	end
	for _, f in { L, R, B } do
		if f == b.front then
			-- 서쪽 골목 기존 키트 출입문 개구부 보존(doors2 통과 보장)
			local d0 = math.clamp(door - 0.95, -f.width / 2 + 0.2, f.width / 2 - 2.1)
			local d1 = d0 + 1.9
			Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone, {
				{ u0 = d0, u1 = d1, v0 = 0.02, v1 = 2.45 },
			})
			Dress.box(f, "SideDoorFrame", (d0 + d1) / 2, 2.5, 0.14, 2.0, 0.1, 0.1, trim)
		else
			Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		end
	end

	-- 1층 왼쪽(동, u < 0): 강남 王 족발
	local j0, j1 = -h + 0.25, -0.32
	local jm, jw = (j0 + j1) / 2, j1 - j0
	local redShop = rgb(146, 28, 34)
	glazing(N, j0, j1, 0.08, 2.5, 4, redShop, rgb(52, 42, 40), not frontIsNorth)
	Dress.box(N, "SignCase", jm, 3.04, 0.24, jw + 0.12, 1.04, 0.22, { color = rgb(94, 22, 26) })
	Dress.sign(N, jm, 3.04, 0.37, jw, 0.96, redShop, {
		{ text = "강남", color = WHITE, x = 0.24, sx = 0.34, sy = 0.66, thick = 0.025 },
		{
			text = "王",
			color = rgb(248, 220, 120),
			x = 0.5,
			sx = 0.18,
			sy = 0.64,
			stroke = rgb(90, 18, 20),
			thick = 0.03,
		},
		{ text = "족발", color = WHITE, x = 0.76, sx = 0.34, sy = 0.66, thick = 0.025 },
	})
	Dress.box(N, "SignTrim", jm, 2.52, 0.35, jw + 0.12, 0.08, 0.06, { color = rgb(224, 186, 62) })
	-- 하단 메뉴 포스터(전화번호·사진 없이 색면과 메뉴명만)
	for i, t in { "강남족발", "보쌈", "막국수" } do
		local pu = j0 + jw * (i - 0.5) / 3
		Dress.sign(N, pu, 0.72, 0.2, jw / 3 - 0.12, 1.12, rgb(176, 40, 38), {
			{ text = t, color = rgb(250, 232, 178), y = 0.76, sy = 0.28, thick = 0.02 },
		})
	end

	-- 1층 오른쪽(서, u > 0): BIGSTAR PIZZA
	local p0, p1 = -0.1, h - 0.25
	local pm, pw = (p0 + p1) / 2, p1 - p0
	local navyShop = rgb(26, 46, 114)
	local redBar = rgb(196, 36, 44)
	if frontIsNorth then
		if door - 0.95 > p0 + 0.2 then
			glazing(N, p0, door - 0.95, 0.08, 2.5, 2, navyShop, rgb(42, 60, 88), false)
		end
		if p1 > door + 0.95 + 0.2 then
			glazing(N, door + 0.95, p1, 0.08, 2.5, 2, navyShop, rgb(42, 60, 88), false)
		end
	else
		glazing(N, p0, p1, 0.08, 2.5, 4, navyShop, rgb(42, 60, 88), true)
	end
	-- 유리문 가로 빨간 띠
	Dress.box(N, "PizzaStripe", pm, 1.28, 0.19, pw - 0.1, 0.12, 0.03, { color = redBar })
	Dress.box(N, "SignCase", pm, 3.04, 0.24, pw + 0.12, 1.04, 0.22, { color = redBar })
	Dress.sign(N, pm, 3.04, 0.37, pw, 0.94, navyShop, {
		{ text = "AMERICAN STYLE", color = rgb(236, 214, 172), y = 0.2, sy = 0.18 },
		{
			text = "BIGSTAR PIZZA",
			color = WHITE,
			y = 0.62,
			sx = 0.9,
			sy = 0.48,
			stroke = redBar,
			thick = 0.025,
		},
	})
	Dress.box(N, "SignTrim", pm, 2.52, 0.35, pw + 0.12, 0.08, 0.06, { color = rgb(236, 198, 48) })
	-- 양쪽 파란 기둥과 오른쪽 메뉴 안내판(전화번호 제외)
	Dress.box(N, "PizzaPier", p0 - 0.08, 1.25, 0.18, 0.2, 2.5, 0.14, { color = navyShop })
	Dress.box(N, "PizzaPier", p1 + 0.08, 1.25, 0.18, 0.2, 2.5, 0.14, { color = navyShop })
	Dress.sign(N, p1 - 0.42, 1.35, 0.21, 0.62, 1.65, WHITE, {
		{ text = "MENU", color = navyShop, y = 0.16, sy = 0.14, thick = 0.02 },
		{ text = "PIZZA\nSIDE\nDRINK", color = INK, y = 0.56, sy = 0.42 },
	})

	-- 2층: Ellina 현수막 + 창문 시트(전화번호 전부 제외)
	local b0, b1 = -2.6, h - 0.2
	local bm, bw = (b0 + b1) / 2, b1 - b0
	Dress.sign(N, bm, 6.22, 0.12, bw, 1.12, rgb(232, 240, 224), {
		{
			text = "2학기 내신 완성 방학 특강 반\n중등 · 고등 내신(교과 · 문법) · 듣기평가\n2학기 정규반",
			color = rgb(44, 54, 72),
			x = 0.54,
			sx = 0.58,
			sy = 0.78,
		},
	})
	Dress.sign(
		N,
		b0 + bw * 0.13,
		6.22,
		0.15,
		bw * 0.24,
		1.06,
		rgb(246, 246, 248),
		{ { text = "Ellina", color = rgb(44, 62, 114), sy = 0.58, thick = 0.025 } }
	)
	Dress.sign(N, b1 - bw * 0.09, 6.22, 0.15, bw * 0.16, 1.06, rgb(224, 96, 148), {
		{ text = "모집", color = WHITE, y = 0.34, sy = 0.34, thick = 0.02 },
		{ text = "각 교실\n소수반 운영", color = WHITE, y = 0.74, sy = 0.3 },
	})

	-- 2층 왼쪽 4칸 창문 + 흰 시트지
	local w2lU, w2lW = -h + 2.55, 4.4
	Dress.window(N, w2lU, 4.92, w2lW, 1.38, { frame = frame, glass = glass, cols = 4 })
	for i, t in
		{
			"생각이",
			"힘이다",
			"아는 만큼\n세상이\n보여요",
			"세계문화유산\n한국역사",
		}
	do
		Dress.sign(
			N,
			w2lU - w2lW / 2 + w2lW * (i - 0.5) / 4,
			4.92,
			0.11,
			w2lW / 4 - 0.1,
			1.24,
			rgb(242, 244, 248),
			{
				{
					text = t,
					color = if i <= 2 then rgb(166, 38, 52) else rgb(36, 48, 76),
					sy = 0.64,
				},
			}
		)
	end

	-- 2층 오른쪽 4칸 창문 + 파스텔 색판(Phonics / Song / Story telling / Classic tales)
	local w2rU, w2rW = 2.45, 4.6
	Dress.window(N, w2rU, 4.92, w2rW, 1.38, { frame = frame, glass = glass, cols = 4 })
	local cards: { { string | Color3 } } = {
		{ "Phonics", rgb(236, 206, 224), rgb(82, 46, 76) },
		{ "Song", rgb(118, 172, 166), WHITE },
		{ "Story\ntelling", rgb(174, 134, 118), WHITE },
		{ "Classic\ntales", rgb(188, 220, 244), rgb(36, 62, 112) },
	}
	for i, c in cards do
		Dress.sign(
			N,
			w2rU - w2rW / 2 + w2rW * (i - 0.5) / 4,
			4.92,
			0.11,
			w2rW / 4 - 0.1,
			1.24,
			c[2] :: Color3,
			{ { text = c[1] :: string, color = c[3] :: Color3, sy = 0.52 } }
		)
	end

	-- 3층 창문 3개
	Dress.window(N, -3.55, 8.38, 1.9, 1.5, { frame = frame, glass = glass, cols = 2 })
	Dress.window(N, -0.75, 8.38, 1.7, 1.5, { frame = frame, glass = glass, cols = 2 })
	Dress.window(N, 2.55, 8.38, 3.2, 1.5, { frame = frame, glass = glass, cols = 3 })

	-- 측면·후면 창문
	for _, v in { 5.1, 8.3 } do
		for _, f in { L, R } do
			for _, u in { -4.4, -0.4, 3.6 } do
				Dress.window(f, u, v, 1.4, 1.2, { frame = frame, glass = glass })
			end
		end
		for _, u in { -2.8, 2.8 } do
			Dress.window(B, u, v, 1.6, 1.2, { frame = frame, glass = glass })
		end
	end

	-- 옥상 파라펫·처마 띠 및 도로명주소판 61
	Dress.parapet(b, TOP, 0.55, stone, rgb(54, 58, 64))
	Dress.box(N, "RoofTrim", 0, TOP + 0.52, 0.08, NW + 0.2, 0.18, 0.24, trim)
	Dress.plate(N, -h + 0.25, "61")
end

-- 59 (주)세이브 에너지: 짙은 숯회색 벽돌타일 3층+옥상테라스, 1층 필로티
-- 근거: VU3SzQhssXf4yVACI8-vKw(173°) · FMgQSkUculwV42M9Ist0Xw(173°)
Gangnam5["강남5길 59"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.2, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N, L, R, B, NW, ND = orientNorth(b)
	local h, TOP = NW / 2, 10.6
	local charcoal: Dress.Look = { color = rgb(78, 73, 68), family = "slate_stone" }
	local dark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local frame, glass = rgb(40, 44, 48), rgb(56, 78, 86)
	local door = b.doorU or 3.2
	clearDoorAisle(model, N, door)

	-- 상층 본체(2~3층) + 가로 줄눈
	Dress.mass(N, "Body", -h, h, 3.4, TOP, 0, ND, charcoal)
	for _, f in { N, L, R, B } do
		joints(f, 3.6, TOP - 0.2, 0.65, 1.5, rgb(54, 50, 46))
	end

	-- 1층: 왼쪽~중앙은 어두운 필로티 주차 공간, 오른쪽(u=3.2)은 현관(출입문 통과 유지)
	Dress.wall(N, "PilotiPier", -h, h, 0, 3.4, 0.16, charcoal, {
		{ u0 = -h + 0.65, u1 = 1.95, v0 = 0.02, v1 = 2.95 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
	})
	-- 필로티 안쪽 어두운 그림자 벽면(통과 충돌 없음)과 천장 보
	Dress.box(
		N,
		"PilotiShadow",
		(-h + 0.65 + 1.95) / 2,
		1.48,
		0.02,
		1.95 - (-h + 0.65),
		2.92,
		0.04,
		{ color = rgb(28, 30, 34) }
	)
	Dress.box(
		N,
		"PilotiCanopy",
		-1.35,
		3.22,
		0.36,
		NW - 2.6,
		0.36,
		0.72,
		{ color = rgb(44, 46, 50), material = METAL }
	)
	for _, f in { L, R, B } do
		Dress.wall(f, "Wall1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, charcoal)
	end

	-- 2층 창문 2개 + 실제 확인된 시트지('태양광' / '신재생에너지 전문기업 (주)세이브 에너지', 전화번호 제외)
	local w2l = -2.45
	Dress.window(N, w2l, 5.18, 2.4, 1.78, { frame = frame, glass = glass, cols = 2, rows = 2 })
	Dress.sign(
		N,
		w2l + 0.6,
		5.48,
		0.11,
		1.06,
		0.95,
		WHITE,
		{ { text = "태양광", color = rgb(196, 40, 44), sy = 0.44, thick = 0.025 } }
	)

	local w2r = 0.85
	Dress.window(N, w2r, 5.18, 2.5, 1.78, { frame = frame, glass = glass, cols = 2, rows = 2 })
	Dress.sign(N, w2r, 5.5, 0.11, 2.34, 1.0, WHITE, {
		{ text = "신재생에너지 전문기업", color = rgb(34, 42, 62), y = 0.3, sy = 0.24 },
		{
			text = "(주)세이브 에너지",
			color = rgb(28, 40, 74),
			y = 0.72,
			sy = 0.34,
			thick = 0.025,
		},
	})

	-- 오른쪽(서) 세로 계단실 통창
	Dress.window(N, 3.55, 5.75, 1.05, 4.1, { frame = frame, glass = glass, cols = 1, rows = 3 })

	-- 3층 비대칭 창 구성: 왼쪽 발코니창+검은 난간, 중앙 가로 슬릿창, 우중앙 세로창
	Dress.window(N, -3.55, 8.35, 1.55, 1.7, { frame = frame, glass = glass, cols = 2 })
	-- 왼쪽 발코니 검은 철제 난간(한 파트로 용접)
	local railPieces: { BasePart } = {}
	local function rp(u: number, v: number, su: number, sv: number)
		local p = Dress.box(N, "RailPiece", u, v, 0.16, su, sv, 0.04, dark)
		table.insert(railPieces, p)
	end
	rp(-3.55, 7.62, 1.66, 0.04)
	rp(-3.55, 8.15, 1.66, 0.04)
	for i = 0, 8 do
		rp(-4.35 + i * 0.2, 7.88, 0.03, 0.56)
	end
	local railU = Dress.weld(railPieces, "BalconyRail", dark)
	railU.Parent = N.parent

	Dress.window(N, -0.75, 8.42, 1.15, 0.52, { frame = frame, glass = glass, cols = 2 })
	Dress.window(N, 1.65, 8.58, 0.85, 1.2, { frame = frame, glass = glass, cols = 1 })

	-- 4층 옥상 테라스 가림벽(실물 상부 돌출 외벽)
	local ROOF_TOP = 12.6
	Dress.mass(N, "RoofScreen", -h, h, TOP, ROOF_TOP, 0, 4.6, charcoal)
	Dress.box(N, "TerraceOpen", 0.55, 11.75, 0.04, 2.8, 1.65, 0.12, { color = rgb(36, 40, 46) })
	Dress.box(N, "TerraceRail", 0.55, 11.3, 0.12, 2.8, 0.05, 0.05, dark)
	Dress.box(N, "TerraceSlot", 4.1, 10.9, 0.04, 1.4, 0.72, 0.1, { color = rgb(44, 58, 66) })
	Dress.box(N, "RoofCoping", 0, ROOF_TOP + 0.05, -2.3, NW + 0.12, 0.1, 4.72, dark)

	-- 측면·후면 창
	for _, v in { 5.1, 8.3 } do
		for _, f in { L, R } do
			for _, u in { -2.8, 2.2 } do
				Dress.window(f, u, v, 1.2, 1.1, { frame = frame, glass = glass })
			end
		end
		for _, u in { -2.4, 2.4 } do
			Dress.window(B, u, v, 1.4, 1.1, { frame = frame, glass = glass })
		end
	end

	Dress.parapet(b, TOP, 0.45, charcoal, rgb(42, 44, 48))
	Dress.plate(N, h - 0.35, "59")
end

-- 55 롯데리아 · ZUMBA(줌바댄스): 3층 청록 금속패널 + 2층 흰 벽 + 오른쪽 계단실 통유리
-- 근거: cY9U_Z2skNqNDNEbKDbjQw(173°) · FMgQSkUculwV42M9Ist0Xw(173°) · JrXqPnxlSmJ2UODPaKFXew(173°)
Gangnam5["강남5길 55"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 1.7, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N, L, R, B, NW, ND = orientNorth(b)
	local h, TOP = NW / 2, 10.5
	local teal: Dress.Look = { color = rgb(72, 150, 138), material = METAL }
	local lightStone: Dress.Look = { color = rgb(214, 214, 218), family = "granite_panel" }
	local sideConcrete: Dress.Look = { color = rgb(196, 198, 200), family = "painted_concrete" }
	local darkTower: Dress.Look = { color = rgb(62, 66, 72), material = METAL }
	local redTrim = rgb(176, 36, 42)
	local frame, glass = rgb(54, 58, 64), rgb(64, 96, 102)
	local door = b.doorU or 1.7
	clearDoorAisle(model, N, door)

	-- 오른쪽(서) 계단실 경계: u = seam..h
	local seam = h - 2.35

	-- 본체: 2층 밝은 석재, 3층 청록 금속패널(계단실 제외)
	Dress.mass(N, "Body2F", -h, h, 3.5, 6.75, 0, ND, lightStone)
	Dress.mass(N, "Body3F", -h, seam, 6.75, TOP, 0, ND, teal)
	-- 오른쪽 계단실 돌출 타워(3층 위 옥탑까지 올라감)
	Dress.mass(N, "StairTower", seam, h, 6.75, 11.4, 0, ND, lightStone)
	Dress.box(
		N,
		"StairTowerCap",
		(seam + h) / 2,
		11.48,
		-ND / 2,
		h - seam + 0.3,
		0.24,
		ND + 0.3,
		darkTower
	)
	-- 3층 청록 패널 세로 이음매
	for u = -h + 0.9, seam - 0.3, 1.05 do
		Dress.box(N, "TealJoint", u, (6.75 + TOP) / 2, 0.01, 0.025, TOP - 6.75, 0.02, {
			color = rgb(44, 106, 96),
		})
	end

	-- 1층 외벽(롯데리아 출입문 door=1.7 개방 유지)
	Dress.wall(N, "Wall1F", -h, h, 0, 3.5, 0.14, lightStone, {
		{ u0 = -h + 0.35, u1 = door - 0.95, v0 = 0.06, v1 = 2.65 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = door + 0.95, u1 = seam - 0.3, v0 = 0.06, v1 = 2.65 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.5, 0.12, sideConcrete)
		Dress.box(f, "SideUpper", 0, (3.5 + TOP) / 2, 0.02, f.width, TOP - 3.5, 0.04, sideConcrete)
	end
	-- 동쪽(L) 모서리에 3층 청록 패널 감싸기
	Dress.box(
		L,
		"TealReturn",
		L.width / 2 - 0.85,
		(6.75 + TOP) / 2,
		0.04,
		1.7,
		TOP - 6.75,
		0.04,
		teal
	)

	-- 1층 롯데리아 전면 유리창(왼쪽 12m 실내 바깥 구간은 불투명 포스터 유리, 실내 구간은 투과 유리) + 빨간 띠
	glazing(N, -h + 0.35, -4.95, 0.08, 2.6, 1, rgb(42, 44, 48), rgb(64, 42, 44), true)
	glazing(N, -4.95, door - 0.95, 0.08, 2.6, 3, rgb(42, 44, 48), rgb(78, 86, 88), false)
	glazing(N, door + 0.95, seam - 0.3, 0.08, 2.6, 2, rgb(42, 44, 48), rgb(78, 86, 88), false)
	Dress.box(N, "RedFasciaBar", (-h + seam) / 2, 2.68, 0.2, seam + h - 0.5, 0.22, 0.12, {
		color = redTrim,
	})
	for _, s in { -0.98, 0.98 } do
		Dress.box(N, "DoorTrim", door + s, 1.3, 0.2, 0.1, 2.58, 0.1, { color = redTrim })
	end
	-- 1층 상단 롯데리아 흰 띠 간판
	local lm, lw = (-h + seam) / 2, seam + h - 0.15
	Dress.box(N, "LotteriaBoard", lm, 3.88, 0.18, lw, 1.02, 0.2, { color = rgb(230, 232, 236) })
	Dress.sign(N, lm, 3.88, 0.3, lw - 0.2, 0.88, nil, {
		{
			text = "LOTTERIA",
			color = rgb(36, 40, 48),
			x = 0.34,
			sx = 0.42,
			sy = 0.52,
			thick = 0.025,
		},
		{
			text = "●",
			color = rgb(206, 36, 42),
			x = 0.59,
			sx = 0.1,
			sy = 0.68,
		},
		{
			text = "롯데리아",
			color = rgb(36, 40, 48),
			x = 0.78,
			sx = 0.32,
			sy = 0.54,
			thick = 0.025,
		},
	})

	-- 오른쪽 계단실: 1층 출입문 + 2~3층 세로 유리 커튼월
	local su, sw = (seam + h) / 2, h - seam - 0.5
	Dress.box(
		N,
		"StairDoor",
		su,
		1.3,
		0.14,
		sw - 0.2,
		2.5,
		0.06,
		{ color = rgb(44, 58, 64), reflect = 0.12 }
	)
	Dress.box(
		N,
		"StairCurtain",
		su,
		7.05,
		0.06,
		sw,
		7.6,
		0.05,
		{ color = rgb(134, 162, 168), reflect = 0.24 }
	)
	for _, du in { -sw / 2, 0, sw / 2 } do
		Dress.box(N, "StairMullion", su + du, 7.05, 0.1, 0.06, 7.6, 0.06, {
			color = WHITE,
			material = METAL,
		})
	end
	for v = 3.6, 10.6, 1.15 do
		Dress.box(N, "StairMullion", su, v, 0.1, sw, 0.06, 0.06, {
			color = WHITE,
			material = METAL,
		})
	end

	-- 2층 줌바댄스 4칸 창문 시트
	local z0, z1 = -h + 0.45, seam - 0.35
	local zw = z1 - z0
	Dress.window(N, (z0 + z1) / 2, 5.45, zw, 1.5, { frame = frame, glass = glass, cols = 4 })
	local zChars: { { string | Color3 } } = {
		{ "줌", rgb(214, 48, 96) },
		{ "바", rgb(206, 52, 62) },
		{ "댄", rgb(36, 124, 118) },
		{ "스", rgb(214, 48, 96) },
	}
	for i, zc in zChars do
		local cu = z0 + zw * (i - 0.5) / 4
		Dress.sign(N, cu, 5.45, 0.11, zw / 4 - 0.12, 1.38, rgb(242, 240, 238), {
			{ text = zc[1] :: string, color = zc[2] :: Color3, y = 0.42, sy = 0.64, thick = 0.03 },
			{ text = "ZUMBA", color = rgb(48, 52, 58), y = 0.86, sy = 0.18 },
		})
	end

	-- 3층 ZUMBA 대형 흰 간판(전화번호 제외) + 상단 정사각 창 4개
	Dress.box(N, "ZumbaCase", lm, 7.38, 0.16, lw - 0.6, 1.16, 0.18, { color = rgb(236, 238, 240) })
	Dress.sign(N, lm, 7.38, 0.27, lw - 0.7, 1.08, rgb(244, 246, 246), {
		{ text = "●", color = rgb(212, 220, 62), x = 0.14, sx = 0.12, sy = 0.78 },
		{ text = "ZUMBA", color = INK, x = 0.46, sx = 0.48, sy = 0.76, thick = 0.03 },
		{ text = "ZZIN fitness", color = rgb(58, 62, 68), x = 0.84, sx = 0.24, sy = 0.28 },
	})
	for i = 0, 3 do
		local wu = -h + 1.55 + i * 2.85
		Dress.window(N, wu, 8.92, 1.25, 1.25, { frame = frame, glass = glass, cols = 2 })
	end

	-- 측면·후면 창과 옥상 파라펫
	for _, v in { 5.2, 8.4 } do
		for _, u in { -2.4, 2.2 } do
			Dress.window(L, u, v, 1.3, 1.1, { frame = frame, glass = glass })
			Dress.window(R, u, v, 1.3, 1.1, { frame = frame, glass = glass })
		end
		for _, u in { -3.8, 0, 3.8 } do
			Dress.window(B, u, v, 1.4, 1.1, { frame = frame, glass = glass })
		end
	end
	-- 옥상 파라펫(계단실 타워 구간 제외해 겹침 방지)
	local pMid, pW = (-h + seam) / 2, seam + h
	Dress.box(N, "Parapet", pMid, TOP + 0.18, -0.1, pW, 0.36, 0.2, teal, true)
	Dress.box(
		N,
		"Coping",
		pMid,
		TOP + 0.39,
		-0.1,
		pW + 0.08,
		0.08,
		0.3,
		{ color = rgb(52, 92, 86), material = METAL }
	)
	Dress.box(B, "Parapet", -pMid, TOP + 0.18, -0.1, pW, 0.36, 0.2, sideConcrete, true)
	Dress.box(L, "Parapet", 0, TOP + 0.18, -0.1, ND - 0.4, 0.36, 0.2, sideConcrete, true)
	Dress.plate(N, seam + 0.35, "55")
end

-- 53 오블라디(OBLADI OBLADA BISTRO WINE & PASTA) + 강남5길 쪽 자갈 주차마당
-- 근거: e_5uf5p_WpMIFpARJ21Kzg(353°) · wpE2r_rzlmAgxZunc0FGcw(353°) · DKmIzAha9CVp2cnOhEm5lQ(173°) ·
-- OWIqlXTy2ytsOPx9eXI9vQ(173°).
-- 동일 주소 '강남5길 53' 모델이 둘(vw-202-014815 본필지 + vw-203-048498 소멸 별관) 있으므로 둘 다 처리한다.
local function buildObladiMain(model: Model)
	local b = Dress.open(model, { doorAt = 0.0, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	-- vw-202-014815: F = 남쪽(강남6길 정면, W=13.4m), D = 31.1m(남쪽 0..12.2m 가 오블라디 본채, 북쪽 12.2..31.1m 가 자갈 마당)
	local F, L, R = b.front, b.left, b.right
	local h = b.W / 2
	local HOUSE_D = 12.2
	local EAVE, RISE = 3.55, 1.65
	local stucco: Dress.Look = { color = rgb(234, 232, 226), family = "painted_concrete" }
	local roofLook: Dress.Look = { color = rgb(88, 90, 94), material = METAL }
	local woodTrim: Dress.Look = { color = rgb(92, 58, 36), material = WOOD }
	local door = b.doorU or 0.0
	clearDoorAisle(model, F, door)

	-- 1) 오블라디 단층 박공 본채(d = 0 .. 12.2m, 실내 출입문 door=0 개방 유지)
	Dress.wall(F, "StuccoFront", -h, h, 0, EAVE, 0.16, stucco, {
		{ u0 = -h + 0.35, u1 = -1.45, v0 = 0.55, v1 = 2.75 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
	})
	-- 전면 유리·벽 충돌체(출입문 ±0.95m 만 개방, ShellFrontPierL 제거분 보완)
	for _, seg in { { -h, door - 0.95 }, { door + 0.95, h } } do
		local c = Dress.box(
			F,
			"FrontCollider",
			(seg[1] + seg[2]) / 2,
			1.4,
			0.05,
			seg[2] - seg[1],
			2.8,
			0.16,
			stucco,
			true
		)
		c.Transparency = 1
		c.CastShadow = false
		c.CanQuery = false
	end
	-- 남쪽·북쪽 박공벽 및 경사지붕
	Dress.gable(F, "GableSouth", EAVE, b.W, RISE, 0.22, stucco)
	local rearFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -HOUSE_D * SPM) * CFrame.Angles(0, math.pi, 0),
		width = b.W,
		parent = F.parent,
	}
	Dress.wall(rearFace, "StuccoNorth", -h, h, 0, EAVE, 0.2, stucco)
	Dress.gable(rearFace, "GableNorth", EAVE, b.W, RISE, 0.22, stucco)
	Dress.pitched(F, b.W, HOUSE_D, EAVE, RISE, 0.55, roofLook, 1.2)

	-- 동·서 외벽(본채 구간 0..12.2m)
	local halfD = b.D / 2
	Dress.wall(R, "StuccoEast", -halfD, -halfD + HOUSE_D, 0, EAVE, 0.18, stucco)
	Dress.wall(L, "StuccoWest", halfD - HOUSE_D, halfD, 0, EAVE, 0.18, stucco)

	-- 지붕 위 은색 원통 굴뚝 2개(강남5길 쪽 사진 확인)
	for _, at in { { -1.2, -5.2, 1.65 }, { 1.8, -8.8, 1.45 } } do
		local flue = Dress.box(
			F,
			"RoofFlue",
			at[1],
			EAVE + RISE - 0.1 + at[3] / 2,
			at[2],
			at[3],
			0.24,
			0.24,
			{ color = rgb(164, 168, 172), material = METAL }
		)
		flue.Shape = Enum.PartType.Cylinder
		flue.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 남쪽 정면(강남6길): 좌측 넓은 다분할 창, 중앙 나무틀 출입문 + 검정 차양, 우측 OBLADI OBLADA
	glazing(F, -h + 0.35, -1.45, 0.58, 2.72, 4, rgb(42, 44, 48), rgb(56, 66, 72), false)
	Dress.box(
		F,
		"WindowSill",
		(-h + 0.35 - 1.45) / 2,
		0.52,
		0.2,
		-1.45 - (-h + 0.35) + 0.16,
		0.1,
		0.22,
		{
			color = rgb(172, 170, 164),
			material = CONCRETE,
		}
	)
	for _, s in { -0.96, 0.96 } do
		Dress.box(F, "DoorPost", door + s, 1.28, 0.18, 0.12, 2.54, 0.12, woodTrim)
	end
	Dress.box(F, "DoorHeader", door, 2.56, 0.18, 2.04, 0.12, 0.12, woodTrim)
	Dress.awning(F, door, 2.95, 3.1, 0.78, 0.26, rgb(28, 30, 34))
	Dress.sign(
		F,
		door,
		2.58,
		0.82,
		2.8,
		0.24,
		nil,
		{ { text = "BISTRO 오블라디 wine &amp; pasta", color = WHITE, sy = 0.78 } }
	)
	Dress.plate(F, -1.22, "53")
	Dress.sign(F, 1.25, 2.02, 0.2, 0.42, 0.22, rgb(34, 36, 40), {
		{ text = "OPEN", color = WHITE, sy = 0.72 },
	})
	Dress.sign(F, 3.05, 1.72, 0.2, 2.1, 1.55, nil, {
		{ text = "OBLADI\nOBLADA", color = INK, y = 0.38, sy = 0.56, thick = 0.03 },
		{ text = "Life Goes On", color = rgb(54, 56, 60), y = 0.82, sy = 0.2 },
	})
	-- 남쪽 입구 앞 작은 화분 2개
	for _, u in { 2.25, 3.8 } do
		Dress.box(F, "PlanterPot", u, 0.18, 0.5, 0.34, 0.32, 0.34, { color = rgb(178, 174, 166) })
		Dress.box(F, "PlanterShrub", u, 0.46, 0.5, 0.48, 0.36, 0.48, {
			color = rgb(74, 108, 56),
			material = Enum.Material.LeafyGrass,
		})
	end

	-- 북쪽 뒷면(자갈 주차마당 쪽): 나무 뒷문, 작은 창 둘, 흰 명패
	Dress.box(rearFace, "RearDoor", -1.1, 1.15, 0.14, 1.2, 2.25, 0.06, woodTrim)
	Dress.window(
		rearFace,
		-4.1,
		1.65,
		1.1,
		0.85,
		{ frame = rgb(52, 54, 58), glass = rgb(52, 66, 72) }
	)
	Dress.window(
		rearFace,
		3.1,
		1.65,
		1.2,
		0.75,
		{ frame = rgb(52, 54, 58), glass = rgb(52, 66, 72) }
	)
	Dress.sign(rearFace, 0.85, 1.75, 0.2, 1.55, 0.9, WHITE, {
		{ text = "OBLADI\nOBLADA", color = INK, y = 0.42, sy = 0.55, thick = 0.02 },
		{ text = "BISTRO WINE &amp; PASTA", color = rgb(70, 72, 76), y = 0.84, sy = 0.16 },
	})

	-- 동쪽 벽(보담 옆, wpE2r_rzlm 사진 확인): 점심식사 현수막(전화번호 제외), 서비스문, 작은 창, 실외기
	Dress.sign(R, -halfD + 4.4, 2.75, 0.22, 4.1, 0.88, rgb(44, 34, 34), {
		{
			text = "오블라디 점심식사 OPEN",
			color = rgb(224, 118, 102),
			y = 0.36,
			sy = 0.44,
			thick = 0.02,
		},
		{ text = "파스타 &amp; 스테이크", color = WHITE, y = 0.78, sy = 0.28 },
	})
	Dress.box(R, "ServiceDoor", -halfD + 3.6, 1.05, 0.19, 1.15, 2.05, 0.04, {
		color = rgb(218, 216, 210),
	})
	Dress.window(
		R,
		-halfD + 9.2,
		1.7,
		0.85,
		0.9,
		{ frame = WHITE, glass = rgb(58, 70, 74), cols = 1, w = 0.12 }
	)
	Dress.box(
		R,
		"ACUnit",
		-halfD + 11.4,
		0.42,
		0.45,
		0.85,
		0.65,
		0.35,
		{ color = rgb(224, 224, 220) },
		true
	)

	-- 2) 북쪽 개방 자갈 주차마당(d = 12.2 .. 31.1m) + 콘크리트 진출입 램프 + 자연석 화단
	local lotD = b.D - HOUSE_D
	Dress.box(
		F,
		"GravelLot",
		0,
		0.08,
		-(HOUSE_D + lotD / 2),
		b.W + 0.6,
		0.16,
		lotD,
		{ color = rgb(184, 178, 166), material = Enum.Material.Pebble },
		true
	)
	-- 강남6길 쪽 남측 자갈 마당 앞단(강남6길 북측 보도 z≈-36.3 이북에 이격)
	Dress.box(
		F,
		"SouthGravel",
		0,
		0.07,
		0.9,
		b.W + 0.6,
		0.14,
		1.8,
		{ color = rgb(176, 172, 162), material = Enum.Material.Pebble },
		true
	)
	-- 강남5길 보도 접속 콘크리트 진입 경사로
	Dress.box(
		F,
		"ConcreteDrive",
		-0.4,
		0.09,
		-(b.D - 2.4),
		6.2,
		0.16,
		4.8,
		{ color = rgb(192, 188, 178), material = CONCRETE },
		true
	)
	-- 진입로 양옆 자연석 조경석과 낮은 관목
	local rng = Random.new(5301)
	for _, side in { -1, 1 } do
		for i = 0, 3 do
			local rx = side * (3.6 + i * 0.85)
			local rz = -(b.D - 1.15) + rng:NextNumber(-0.3, 0.3)
			local rock = Dress.box(
				F,
				"LotBoulder",
				rx,
				0.34,
				rz,
				rng:NextNumber(0.65, 0.95),
				rng:NextNumber(0.45, 0.68),
				rng:NextNumber(0.55, 0.82),
				{ color = rgb(104, 98, 90), material = Enum.Material.Slate },
				true
			)
			rock.CFrame *= CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		end
		Dress.box(F, "LotShrub", side * 5.0, 0.52, -(b.D - 2.3), 2.4, 0.65, 1.4, {
			color = rgb(94, 114, 62),
			material = Enum.Material.LeafyGrass,
		})
	end

	-- 동쪽 경계 초록 메시 펜스(한 칸 용접 후 복제)
	local green: Dress.Look = { color = rgb(44, 134, 78), material = METAL }
	local PANEL = 2.4
	local pieces: { BasePart } = {}
	local function wire(su: number, sv: number, sw: number, u: number, v: number, w: number)
		local p = Dress.box(R, "Wire", u, v, w, su, sv, sw, green)
		table.insert(pieces, p)
	end
	wire(PANEL, 0.045, 0.045, 0, 1.15, 0)
	wire(PANEL, 0.04, 0.04, 0, 0.15, 0)
	wire(0.06, 1.25, 0.06, -PANEL / 2, 0.62, 0)
	for i = 1, 11 do
		wire(0.025, 1.0, 0.025, -PANEL / 2 + i * PANEL / 12, 0.65, 0)
	end
	local mesh, meshCf = Dress.weld(pieces, "LotMeshFence", green)
	local baseInv = R.cf:Inverse()
	local localMeshCf = baseInv * meshCf
	local count = math.floor(lotD / PANEL)
	for i = 0, count - 1 do
		local c = mesh:Clone()
		c.CFrame = R.cf
			* CFrame.new(Vector3.new(-halfD + HOUSE_D + (i + 0.5) * PANEL, 0.16, 0.25) * SPM)
			* localMeshCf
		c.CanCollide = true
		c.Parent = F.parent
	end
	mesh:Destroy()
	-- 강남6길 쪽 남서 모서리 앞마당 검은 지주간판(AsV_3FuJ4w35WpCKjcBR_Q:352 확인, 보도와 이격)
	obladiStandSign(F, -h + 0.55, 1.0)
end

-- vw-203-048498: 실물에서는 철거된 북서 별관 자리 -> 가짜 건물을 완전히 비우고,
-- 강남5길 북서 모서리 도로변 검은 지주간판(OWIqlXTy2ytsOPx9eXI9vQ:173 확인)만 세운다.
local function buildObladiLotSign(model: Model)
	local b = Dress.open(model, { everything = true })
	if not b then
		return
	end
	local N = orientNorth(b)
	obladiStandSign(N, b.W / 2 - 0.7, -0.8)
end

local function isAnnex53(m: Model): boolean
	if m:GetAttribute("blockId") == "vw-203-048498" then
		return true
	end
	local body = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor")
	if body and body:IsA("BasePart") then
		return math.min(body.Size.X, body.Size.Z) < 28 -- 5.2m 별관 vs 13.4m 본필지
	end
	return false
end

Gangnam5["강남5길 53"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남5길 53"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		if isAnnex53(target) then
			buildObladiLotSign(target)
		else
			buildObladiMain(target)
		end
	end
end

return Gangnam5
