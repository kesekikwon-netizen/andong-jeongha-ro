--!strict
-- 강남6길 어귀의 건물들(5·6·7·10번지).
-- 근거: 네이버 거리뷰(2026-12-26 열람) uYR8pHk9XY·pG_qawmwjf·6Q-qpaonQ6. 전화번호와 사람 이름이 든 현수막 글은 옮기지 않는다.

local Dress = require(script.Parent.Dress)

local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(30, 32, 36)
local METAL = Enum.Material.Metal

local Gangnam6 = {}

local function sides(b: Dress.Building, frame: Color3, glass: Color3)
	for _, v in { 5.4, 8.6 } do
		for _, f in { b.left, b.right, b.back } do
			for _, k in { -0.3, 0.05, 0.34 } do
				Dress.window(f, f.width * k, v, 1.3, 1.2, { frame = frame, glass = glass })
			end
		end
	end
end

local function joints(f: Dress.Face, v0: number, v1: number, dv: number, du: number, color: Color3)
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.018, 0.012, { color = color })
		for u = -f.width / 2 + 0.4 + (row % 2) * du / 2, f.width / 2 - 0.1, du do
			if v + dv <= v1 + 0.1 then
				Dress.box(f, "Joint", u, v + dv / 2, 0.004, 0.018, dv, 0.012, { color = color })
			end
		end
		row += 1
	end
end

-- 5 느티목식당: 회색 타일 3층, 1층은 검은 돌 기둥과 트인 식당
Gangnam6["강남6길 5"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local tile: Dress.Look = { color = rgb(110, 113, 120), family = "tile_large" }
	local black: Dress.Look = { color = rgb(30, 31, 34), family = "tile_dark", reflect = 0.06 }
	local door = b.doorU or -3.7
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, tile)
	local s0, s1 = door + 2.0, h - 0.6
	Dress.wall(F, "BlackStone", -h, h, 0, 3.95, 0.16, black, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.9 },
		{ u0 = s0, u1 = s1, v0 = 0.05, v1 = 3.0 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Tile", -f.width / 2, f.width / 2, 0, 3.4, 0.12, tile)
		joints(f, 3.9, TOP - 0.4, 0.8, 1.6, rgb(82, 84, 90))
	end
	joints(F, 4.6, TOP - 0.3, 0.8, 1.6, rgb(82, 84, 90))
	Dress.box(
		F,
		"DoorTransom",
		door,
		2.65,
		0.03,
		1.9,
		0.5,
		0.04,
		{ color = rgb(18, 22, 24), reflect = 0.12 }
	)
	for _, s in { -0.12, 0.12 } do
		Dress.box(
			F,
			"GoldHandle",
			door + s,
			1.25,
			0.1,
			0.04,
			0.9,
			0.05,
			{ color = rgb(196, 156, 60), material = METAL }
		)
	end
	-- 식당 앞면: 금빛 틀 유리와 안쪽 빨간 의자
	Dress.pane(F, (s0 + s1) / 2, 1.55, s1 - s0, 2.9, rgb(70, 76, 80), 0.55)
	for i = 0, 5 do
		Dress.box(
			F,
			"GoldMullion",
			s0 + (s1 - s0) * i / 5,
			1.55,
			0.09,
			0.05,
			2.9,
			0.06,
			{ color = rgb(150, 116, 44), material = METAL }
		)
	end
	Dress.box(
		F,
		"GoldMullion",
		(s0 + s1) / 2,
		2.35,
		0.09,
		s1 - s0,
		0.05,
		0.06,
		{ color = rgb(150, 116, 44), material = METAL }
	)
	-- 간판: 흰 바탕에 초록·빨강 붓글씨, 양 끝에 꽃 그림
	local su0, su1 = door + 2.7, h - 1.7
	local mid, sw = (su0 + su1) / 2, su1 - su0
	Dress.box(
		F,
		"SignCase",
		mid,
		3.98,
		0.2,
		sw + 0.1,
		1.16,
		0.3,
		{ color = rgb(214, 216, 218), material = METAL }
	)
	Dress.sign(F, mid, 3.98, 0.37, sw, 1.06, rgb(240, 238, 236), {
		{
			text = '<font color="#2E8A4E">느티목</font><font color="#C62A34">식당</font>',
			color = rgb(46, 138, 78),
			x = 0.54,
			sx = 0.66,
			sy = 0.74,
			stroke = WHITE,
			thick = 0.02,
		},
		{
			text = "일반음식점",
			color = rgb(90, 90, 92),
			x = 0.08,
			y = 0.16,
			sx = 0.12,
			sy = 0.14,
		},
	})
	for i = 0, 6 do
		local pu = if i < 4 then su0 + 0.25 + i * 0.2 else su1 - 0.2 - (i - 4) * 0.28
		local petal = Dress.box(
			F,
			"Blossom",
			pu,
			3.62 + (i * 5 % 4) * 0.12,
			0.43,
			0.02,
			0.17,
			0.17,
			{ color = if i % 2 == 0 then rgb(236, 150, 140) else rgb(240, 192, 120) }
		)
		petal.Shape = Enum.PartType.Cylinder
		petal.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	for i = 0, 3 do
		local lu = su0 + sw * (i + 0.5) / 4
		Dress.box(
			F,
			"SignLampArm",
			lu,
			4.7,
			0.35,
			0.03,
			0.03,
			0.6,
			{ color = rgb(210, 212, 214), material = METAL }
		)
		Dress.box(
			F,
			"SignLamp",
			lu,
			4.68,
			0.68,
			0.3,
			0.08,
			0.16,
			{ color = rgb(236, 238, 238), material = METAL }
		)
	end
	local menu = Dress.sign(F, mid - 0.2, 2.95, 0.42, sw * 0.8, 0.86, rgb(236, 222, 64), {
		{
			text = '<font color="#28407A">오리백숙</font> 75,000   <font color="#28407A">김치찌개</font> 8,000   <font color="#28407A">두부찌개</font> 12,000',
			color = rgb(206, 52, 40),
			y = 0.32,
			sy = 0.32,
		},
		{
			text = '<font color="#28407A">정식(백반)</font> 10,000',
			color = rgb(206, 52, 40),
			y = 0.72,
			sy = 0.32,
		},
	})
	menu.CFrame *= CFrame.Angles(0, 0, -0.012)
	-- 위층 창
	local green = rgb(60, 104, 100)
	local frame = rgb(236, 238, 238)
	for _, v in { 6.15, 9.15 } do
		Dress.window(F, -h + 1.75, v + 0.3, 1.1, 1.1, { frame = frame, glass = green })
		Dress.window(F, -0.45, v, 3.0, 1.6, { frame = frame, glass = green, cols = 3 })
		Dress.window(F, 3.1, v, 2.0, 1.6, { frame = frame, glass = green })
	end
	Dress.blade(F, -h + 0.05, 6.2, 0.75, 3.9, rgb(240, 240, 240), {
		{
			text = "느\n티\n목\n식\n당",
			color = rgb(206, 48, 60),
			sy = 0.86,
			sx = 0.7,
			thick = 0.02,
		},
	})
	Dress.box(
		F,
		"Apron",
		0,
		0.03,
		1.0,
		b.W,
		0.04,
		2.0,
		{ color = rgb(134, 116, 94), family = "painted_concrete" }
	)
	sides(b, frame, green)
	Dress.parapet(b, TOP, 0.6, tile, rgb(160, 162, 164))
	Dress.plate(F, -h + 0.35, "5")
end

-- 7 미장원.경 · 헤이미쉬,H: 흰 1층과 위층의 푸른 유리 커튼월
Gangnam6["강남6길 7"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -1.25 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 11.2
	local stone: Dress.Look = { color = rgb(150, 146, 146), family = "granite_panel" }
	local white: Dress.Look = { color = rgb(238, 238, 236), family = "painted_concrete" }
	local door = b.doorU or -1.25
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "White", -h, h, 0, 4.1, 0.2, white, {
		{ u0 = -h + 0.2, u1 = -h + 2.1, v0 = 0.02, v1 = 2.9 },
		{ u0 = -3.1, u1 = -2.35, v0 = 1.15, v1 = 2.5 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = 0.35, u1 = h - 0.65, v0 = 0.35, v1 = 2.95 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end
	for _, f in { F, L, R } do
		for _, v in { 4.35, 7.4, 10.6 } do
			Dress.box(
				f,
				"StoneBand",
				0,
				v,
				0.06,
				f.width + 0.1,
				0.2,
				0.14,
				{ color = rgb(128, 116, 114), family = "granite_panel" }
			)
		end
	end
	-- 왼쪽 통로(어두운 입구)와 거울
	Dress.box(F, "PassageDark", -h + 1.15, 1.45, 0.01, 1.9, 2.88, 0.03, { color = rgb(38, 40, 44) })
	for i = 0, 2 do
		Dress.box(
			F,
			"PassageFrame",
			-h + 0.6 + i * 0.5,
			1.7,
			0.035,
			0.34,
			0.5,
			0.02,
			{ color = rgb(214, 210, 200) }
		)
	end
	-- 푸른 유리 커튼월: 5칸, 층마다 가로살
	local g0, g1 = -h + 2.35, h - 0.75
	local gw, gv0, gv1 = g1 - g0, 4.5, TOP - 0.35
	Dress.box(
		F,
		"GlassFrame",
		(g0 + g1) / 2,
		(gv0 + gv1) / 2,
		0.05,
		gw + 0.16,
		gv1 - gv0 + 0.16,
		0.1,
		{ color = rgb(44, 48, 54), material = METAL }
	)
	Dress.box(
		F,
		"WindowGlass",
		(g0 + g1) / 2,
		(gv0 + gv1) / 2,
		0.1,
		gw,
		gv1 - gv0,
		0.03,
		{ color = rgb(38, 96, 148), reflect = 0.34 }
	)
	for i = 1, 4 do
		Dress.box(
			F,
			"Mullion",
			g0 + gw * i / 5,
			(gv0 + gv1) / 2,
			0.125,
			0.05,
			gv1 - gv0,
			0.05,
			{ color = rgb(30, 34, 40), material = METAL }
		)
	end
	for _, v in { 5.15, 5.75, 6.95, 8.2, 9.4 } do
		Dress.box(
			F,
			"Mullion",
			(g0 + g1) / 2,
			v,
			0.125,
			gw,
			0.045,
			0.05,
			{ color = rgb(30, 34, 40), material = METAL }
		)
	end
	for _, v in { 5.9, 9.0 } do
		Dress.window(
			F,
			-h + 1.2,
			v,
			1.15,
			1.6,
			{ frame = rgb(66, 58, 56), glass = rgb(70, 78, 84), cols = 1 }
		)
	end
	-- 미용실: 작은 창, 가위 글자, 보라 등 간판, 놋쇠 종 모양 등
	Dress.box(
		F,
		"WindowGlass",
		-2.72,
		1.82,
		0.06,
		0.75,
		1.35,
		0.03,
		{ color = rgb(58, 60, 62), reflect = 0.12 }
	)
	Dress.sign(F, -1.75, 3.1, 0.23, 1.1, 0.6, nil, {
		{ text = "✂", color = INK, y = 0.2, sy = 0.36 },
		{ text = "미장원.경", color = INK, y = 0.6, sy = 0.32 },
		{ text = "Hair Salon", color = rgb(90, 90, 92), y = 0.88, sy = 0.2 },
	})
	Dress.box(
		F,
		"LanternSign",
		-h + 2.2,
		2.95,
		0.42,
		0.42,
		0.55,
		0.3,
		{ color = rgb(112, 62, 128) }
	)
	Dress.box(
		F,
		"LanternCap",
		-h + 2.2,
		3.26,
		0.42,
		0.5,
		0.08,
		0.38,
		{ color = INK, material = METAL }
	)
	Dress.box(
		F,
		"LanternArm",
		-h + 2.2,
		3.35,
		0.3,
		0.04,
		0.04,
		0.4,
		{ color = INK, material = METAL }
	)
	for _, u in { -2.45, -1.75 } do
		local brass: Dress.Look = { color = rgb(176, 138, 66), material = METAL }
		Dress.box(F, "BellArm", u, 3.98, 0.36, 0.03, 0.03, 0.34, brass)
		Dress.box(F, "BellLamp", u, 3.78, 0.5, 0.2, 0.18, 0.2, brass)
	end
	-- 옷가게: 큰 유리창, 조명, 옷걸이
	local su = (0.35 + h - 0.65) / 2
	local sw = h - 0.65 - 0.35
	Dress.pane(F, su, 1.65, sw, 2.6, rgb(120, 130, 134), 0.55)
	Dress.box(
		F,
		"ShopMullion",
		su - sw * 0.22,
		1.65,
		0.1,
		0.05,
		2.6,
		0.06,
		{ color = rgb(200, 204, 206), material = METAL }
	)
	for i = 0, 6 do
		Dress.box(
			F,
			"ShopLight",
			1.0 + i * (sw - 1.2) / 6,
			2.72,
			0.0,
			0.1,
			0.1,
			0.05,
			{ color = rgb(255, 240, 210), material = Enum.Material.Neon }
		)
	end
	for i, c in
		{
			rgb(226, 222, 214),
			rgb(62, 64, 74),
			rgb(170, 128, 92),
			rgb(52, 50, 54),
			rgb(206, 196, 182),
		}
	do
		Dress.box(
			F,
			"Clothes",
			0.9 + (i - 1) * sw * 0.2,
			1.75,
			-0.02,
			0.4,
			0.85,
			0.05,
			{ color = c, material = Enum.Material.Fabric }
		)
	end
	Dress.sign(
		F,
		su + 0.4,
		2.15,
		0.08,
		0.8,
		0.3,
		WHITE,
		{ { text = "SALE", color = INK, sy = 0.8 } }
	)
	Dress.sign(
		F,
		h - 1.65,
		3.4,
		0.24,
		1.8,
		0.5,
		nil,
		{ { text = "헤이미쉬,H", color = INK, sx = 1, sy = 1, thick = 0.02 } }
	)
	Dress.box(
		F,
		"RedApron",
		0,
		0.03,
		1.1,
		b.W,
		0.04,
		2.2,
		{ color = rgb(128, 84, 74), family = "painted_concrete" }
	)
	for _, u in { -h + 0.1, h - 0.25 } do
		local pot = Dress.box(
			F,
			"Pot",
			u,
			0.28,
			0.6,
			0.45,
			0.45,
			0.45,
			{ color = rgb(196, 170, 140), family = "painted_concrete" }
		)
		pot.Shape = Enum.PartType.Block
		local shrub = Dress.box(
			F,
			"PotShrub",
			u,
			1.0,
			0.6,
			0.5,
			1.0,
			0.5,
			{ color = rgb(70, 104, 62), material = Enum.Material.LeafyGrass }
		)
		shrub.CastShadow = true
	end
	sides(b, rgb(66, 58, 56), rgb(80, 96, 104))
	Dress.parapet(b, TOP, 0.4, stone, rgb(120, 122, 124))
	Dress.plate(F, -h + 0.1, "7")
end

-- 6 SL수학학원 · 신도리코 · 클레버사이언스: 검은 화산석 2층, 짙은 골판 3층, 밝은 화강석 1층
Gangnam6["강남6길 6"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local slate: Dress.Look = { color = rgb(82, 83, 88), family = "slate_stone" }
	local light: Dress.Look = { color = rgb(172, 172, 170), family = "granite_panel" }
	local seam: Dress.Look = { color = rgb(46, 49, 54), material = METAL }
	local door = b.doorU or 4.3
	Dress.mass(F, "Body", -h, h, 3.4, 7.5, 0, b.D, slate)
	Dress.mass(F, "BodyTop", -h + 0.05, h - 0.05, 7.5, TOP, 0.05, b.D - 0.05, seam)
	local x = h - 0.2 -- 오른쪽(서) 끝
	Dress.wall(F, "LightStone", -h, h, 0, 3.4, 0.16, light, {
		{ u0 = -h + 0.75, u1 = -h + 3.3, v0 = 1.15, v1 = 2.75 },
		{ u0 = -h + 3.9, u1 = -h + 6.45, v0 = 1.15, v1 = 2.75 },
		{ u0 = -h + 6.75, u1 = door - 1.15, v0 = 0.1, v1 = 2.7 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "LightStone", -f.width / 2, f.width / 2, 0, 3.4, 0.12, light)
		joints(f, 3.7, 7.4, 0.9, 1.7, rgb(58, 59, 63))
	end
	joints(F, 3.7, 7.4, 0.9, 1.7, rgb(58, 59, 63))
	for _, f in { F, L, R } do
		for u = -f.width / 2 + 0.3, f.width / 2 - 0.2, 0.45 do
			Dress.box(f, "SeamRib", u, (7.5 + TOP) / 2, 0.0, 0.03, TOP - 7.5, 0.06, seam)
		end
	end
	-- 1층 왼쪽: 과학학원 창 두 개
	for i, t in { "고등부", "초등·중등" } do
		local u = if i == 1 then -h + 2.02 else -h + 5.17
		Dress.window(
			F,
			u,
			1.95,
			2.4,
			1.5,
			{ frame = INK, glass = rgb(92, 84, 88), cols = 1, w = 0.02 }
		)
		Dress.sign(F, u, 1.95, 0.16, 1.16, 1.36, rgb(236, 240, 240), {
			{ text = t, color = rgb(40, 90, 40), y = 0.12, sy = 0.13 },
			{
				text = if i == 1
					then "통합과학 내신반\n물·화·생·지 선행반\n수능 대비"
					else "융합과학 STEAM\n도서연계 수업\n교과 실험",
				color = rgb(40, 60, 110),
				y = 0.5,
				sy = 0.44,
			},
			{ text = "클레버사이언스", color = rgb(110, 150, 40), y = 0.88, sy = 0.14 },
		})
	end
	Dress.sign(F, -h + 3.5, 4.35, 0.12, 6.0, 0.95, rgb(38, 56, 106), {
		{ text = "과학전문 클레버사이언스", color = WHITE, y = 0.36, sy = 0.46 },
		{ text = "소수정예수업", color = rgb(236, 200, 90), y = 0.8, sy = 0.24 },
	})
	Dress.sign(
		L,
		L.width / 2 - 1.6,
		3.2,
		0.2,
		2.4,
		0.6,
		INK,
		{ { text = "클레버사이언스", color = rgb(196, 200, 60), sy = 0.6 } }
	)
	Dress.blade(
		F,
		-h + 0.1,
		3.0,
		0.8,
		0.8,
		rgb(232, 234, 236),
		{ { text = "클레버\n사이언스", color = rgb(150, 170, 40), sy = 0.6 } }
	)
	-- 신도리코
	local n0, n1 = -h + 6.6, door - 1.05
	Dress.sign(F, (n0 + n1) / 2, 3.25, 0.26, n1 - n0, 1.1, rgb(28, 36, 92), {
		{ text = "Sindoh", color = WHITE, x = 0.4, sx = 0.6, y = 0.42, sy = 0.5, thick = 0.02 },
		{ text = "▼", color = rgb(60, 190, 170), x = 0.86, sx = 0.2, y = 0.42, sy = 0.5 },
		{ text = "하나정보시스템", color = WHITE, x = 0.4, sx = 0.6, y = 0.84, sy = 0.16 },
	})
	local ow = (door - 1.15) - (-h + 6.75)
	local ou = (door - 1.15 - h + 6.75) / 2
	Dress.box(
		F,
		"OfficeGlass",
		ou,
		1.4,
		0.04,
		ow,
		2.6,
		0.04,
		{ color = rgb(226, 228, 232), reflect = 0.06 }
	)
	for i = 0, 1 do
		local u = ou + (i - 0.5) * ow / 2
		Dress.sign(F, u, 1.85, 0.1, ow / 2 - 0.12, 0.9, rgb(236, 238, 242), {
			{ text = "하나 정보 시스템", color = rgb(40, 50, 100), y = 0.2, sy = 0.2 },
			{
				text = "복합기 · 프린터\n유지보수",
				color = rgb(80, 84, 100),
				y = 0.62,
				sy = 0.36,
			},
		})
		Dress.sign(
			F,
			u,
			0.75,
			0.1,
			ow / 2 - 0.12,
			0.8,
			rgb(34, 46, 104),
			{ { text = "Sindoh", color = WHITE, sy = 0.4 } }
		)
	end
	-- SL 수학학원
	Dress.box(
		F,
		"SignCase",
		door,
		3.15,
		0.24,
		2.25,
		1.24,
		0.3,
		{ color = rgb(206, 208, 210), material = METAL }
	)
	Dress.sign(F, door, 3.15, 0.42, 2.15, 1.14, rgb(238, 238, 240), {
		{
			text = '<i><font color="#D8C62E">S</font><font color="#8C2C86">L</font></i>',
			color = INK,
			x = 0.2,
			sx = 0.34,
			y = 0.42,
			sy = 0.7,
			stroke = INK,
			thick = 0.03,
		},
		{
			text = "수학학원",
			color = INK,
			x = 0.66,
			sx = 0.6,
			y = 0.42,
			sy = 0.4,
			thick = 0.02,
		},
		{
			text = "Smart Learning",
			color = rgb(110, 110, 114),
			x = 0.66,
			sx = 0.5,
			y = 0.72,
			sy = 0.16,
		},
	})
	Dress.sign(F, door - 1.35 + 0.35, 1.3, 0.2, 0.5, 1.9, rgb(58, 160, 214), {
		{ text = "1등은\n다릅니다", color = WHITE, y = 0.3, sy = 0.24 },
		{ text = "슬기로운\n수학생활", color = rgb(240, 226, 80), y = 0.86, sy = 0.16 },
	})
	local round = Dress.box(
		F,
		"RoundSign",
		x - 0.55,
		2.9,
		0.5,
		0.14,
		0.7,
		0.7,
		{ color = rgb(236, 238, 240) }
	)
	round.Shape = Enum.PartType.Cylinder
	-- 2층 창과 파란 띠 붙임
	local blue = rgb(36, 84, 156)
	for i, u in { -h + 2.05, -h + 4.7, -h + 7.1 } do
		Dress.window(F, u, 5.95, 1.9, 1.75, { frame = INK, glass = rgb(84, 118, 124) })
		Dress.sign(
			F,
			u + (if i == 1 then -0.46 else 0.46),
			5.35,
			0.13,
			0.86,
			0.26,
			blue,
			{ { text = '<font color="#E6D04A">S.L</font> 수학', color = WHITE, sy = 0.8 } }
		)
	end
	Dress.window(F, door + 0.6, 6.1, 1.1, 0.55, { frame = INK, glass = rgb(84, 118, 124) })
	for _, u in { -h + 2.05, -h + 5.2, -h + 8.4, h - 2 } do
		Dress.window(F, u, 9.0, 1.5, 1.4, { frame = INK, glass = rgb(84, 118, 124) })
	end
	Dress.box(F, "LetterBar", -h + 4.8, 7.45, 0.12, 7.4, 0.5, 0.2, { color = rgb(24, 25, 28) })
	Dress.sign(F, -h + 4.8, 7.5, 0.25, 6.8, 0.6, nil, {
		{
			text = '<i><font color="#D8C62E">S</font>.<font color="#C04AA8">L</font></i>  수학학원',
			color = WHITE,
			sx = 1,
			sy = 0.9,
			thick = 0.02,
		},
	})
	sides(b, INK, rgb(84, 104, 112))
	Dress.mass(F, "RoofCap", -h - 0.05, h + 0.05, TOP, TOP + 0.16, -0.05, b.D + 0.05, seam)
	Dress.plate(F, x - 0.05, "6")
end

-- 10 음악학원·영어학원이 든 모퉁이 건물: 크림색 비늘판, 층마다 큰 간판
Gangnam6["강남6길 10"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local cream: Dress.Look = { color = rgb(222, 218, 204), family = "painted_concrete" }
	local navy: Dress.Look = { color = rgb(36, 42, 62), family = "painted_concrete" }
	local brown: Dress.Look = { color = rgb(74, 58, 52), material = METAL }
	local door = b.doorU or 5.1
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, cream)
	Dress.wall(F, "Navy", -h, h, 0, 3.4, 0.14, navy, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(
			f,
			"Navy",
			-f.width / 2,
			f.width / 2,
			0,
			3.4,
			0.12,
			if f == R then navy else cream
		)
	end
	for _, f in { F, L, R } do
		for v = 3.6, TOP - 0.1, 0.24 do
			Dress.box(f, "Siding", 0, v, 0.01, f.width, 0.02, 0.03, { color = rgb(180, 176, 162) })
		end
		Dress.box(f, "RoofFascia", 0, TOP + 0.1, 0.1, f.width + 0.5, 0.26, 0.5, brown)
	end
	local maroon = rgb(150, 40, 58)
	local crest = rgb(178, 40, 48)
	-- 앞면(강남6길)의 층별 간판
	Dress.sign(
		F,
		1.4,
		7.5,
		0.2,
		11.2,
		1.05,
		rgb(34, 34, 38),
		{ { text = "피아노 뮤직클래스", color = WHITE, sy = 0.7, thick = 0.02 } }
	)
	Dress.sign(F, 1.4, 4.75, 0.2, 11.2, 1.15, rgb(236, 238, 242), {
		{ text = "igse", color = INK, x = 0.3, sx = 0.3, y = 0.4, sy = 0.66, thick = 0.02 },
		{ text = "academy", color = INK, x = 0.36, sx = 0.2, y = 0.84, sy = 0.2 },
		{ text = "강남학원", color = rgb(80, 84, 96), x = 0.74, sx = 0.24, sy = 0.34 },
	})
	local fest = Dress.sign(F, 1.4, 3.6, 0.26, 10.6, 0.82, rgb(244, 240, 240), {
		{
			text = '새학기 <font color="#D83048">페스타</font>',
			color = INK,
			x = 0.36,
			sx = 0.6,
			sy = 0.74,
			thick = 0.02,
		},
	})
	fest.CFrame *= CFrame.Angles(0, 0, 0.006)
	-- 흰 가림막과 붉은 방패 무늬
	local function shield(f: Dress.Face, u: number, v: number, s: number, color: Color3)
		Dress.box(f, "Shield", u, v + 0.1 * s, 0.17, 0.62 * s, 0.6 * s, 0.02, { color = color })
		local tip = Dress.box(
			f,
			"Shield",
			u,
			v - 0.2 * s,
			0.17,
			0.44 * s,
			0.44 * s,
			0.02,
			{ color = color }
		)
		tip.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
		Dress.sign(
			f,
			u,
			v + 0.02,
			0.2,
			0.5 * s,
			0.56 * s,
			nil,
			{ { text = "g", color = if color == crest then WHITE else INK, sy = 0.9 } }
		)
		for _, side in { -1, 1 } do
			for i = 0, 3 do
				local leaf = Dress.box(
					f,
					"Laurel",
					u + side * (0.46 + 0.05 * math.sin(i)) * s,
					v - 0.35 * s + i * 0.22 * s,
					0.17,
					0.09 * s,
					0.24 * s,
					0.02,
					{ color = color }
				)
				leaf.CFrame *= CFrame.Angles(0, 0, -side * 0.5)
			end
		end
	end
	Dress.box(
		F,
		"WhiteFilm",
		-1.6,
		1.45,
		0.145,
		b.W - 5.6,
		2.7,
		0.02,
		{ color = rgb(238, 238, 240) }
	)
	for _, u in { -4.6, -1.6, 1.4 } do
		shield(F, u, 1.5, 1.5, crest)
	end
	-- 서쪽 면(골목 쪽): 남색 벽에 금빛 방패, 작은 간판
	shield(R, 1.2, 1.5, 1.4, rgb(196, 160, 90))
	Dress.sign(R, -1.0, 4.1, 0.2, 4.4, 1.0, rgb(236, 238, 242), {
		{
			text = '<font color="#C8283C">▣</font> igse',
			color = INK,
			x = 0.42,
			sx = 0.5,
			y = 0.42,
			sy = 0.62,
			thick = 0.02,
		},
		{ text = "강남학원", color = rgb(80, 84, 96), x = 0.82, sx = 0.24, sy = 0.3 },
	})
	local frame = rgb(240, 240, 238)
	for _, v in { 6.15, 9.0 } do
		for _, u in { -5.2, -1.8, 1.6, 5.0 } do
			Dress.window(F, u, v, 1.6, 1.25, { frame = frame, glass = maroon })
		end
		for _, u in { -3.8, -0.6, 2.6 } do
			Dress.window(R, u, v, 1.15, 1.25, { frame = frame, glass = maroon })
			Dress.window(L, u, v, 1.15, 1.25, { frame = frame, glass = rgb(92, 112, 118) })
			Dress.window(B, u, v, 1.15, 1.25, { frame = frame, glass = rgb(92, 112, 118) })
		end
	end
	Dress.mass(F, "RoofCap", -h, h, TOP, TOP + 0.1, 0, b.D, brown)
	Dress.plate(F, h - 0.3, "10")
end

return Gangnam6
