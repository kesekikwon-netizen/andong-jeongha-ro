--!strict
-- 강남1길 남쪽 교차로의 상가(95·96·101·105·107번지, 드림파크 앞 2층 상가동).
-- 근거: 네이버 거리뷰 2026-04-10 (YpFy0lS5SA·VFHgdHq7ZK·4noeitrhWm·1itg-Lu9QI·4f73uObjbS·rSYwnBn6oB·jYCAUbCZqE·Y0DghZSOqM).
-- 전화번호와 상표 그림은 옮기지 않고 가게 이름만 적는다.

local Dress = require(script.Parent.Dress)

local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal

local South = {}

local function grid(f: Dress.Face, v0: number, v1: number, dv: number, du: number, color: Color3)
	for v = v0, v1, dv do
		Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.018, 0.012, { color = color })
	end
	for u = -f.width / 2 + du, f.width / 2 - 0.2, du do
		Dress.box(f, "Joint", u, (v0 + v1) / 2, 0.004, 0.018, v1 - v0, 0.012, { color = color })
	end
end

-- 가게 유리: 어두운 틀과 유리. solid 면 뒤가 막힌 벽이라 불투명하게 칠한다
local function glazing(
	f: Dress.Face,
	u0: number,
	u1: number,
	v1: number,
	n: number,
	frame: Color3,
	tint: Color3,
	solid: boolean?
)
	local mid, w = (u0 + u1) / 2, u1 - u0
	if solid then
		Dress.box(
			f,
			"ShopGlass",
			mid,
			v1 / 2 + 0.05,
			0.16,
			w,
			v1 - 0.1,
			0.03,
			{ color = tint, reflect = 0.12 }
		)
	else
		Dress.pane(f, mid, v1 / 2 + 0.05, w, v1 - 0.1, tint, 0.45)
	end
	local look: Dress.Look = { color = frame, material = METAL }
	for i = 0, n do
		Dress.box(f, "ShopMullion", u0 + w * i / n, v1 / 2 + 0.05, 0.19, 0.07, v1, 0.08, look)
	end
	for _, v in { 0.14, v1 } do
		Dress.box(f, "ShopMullion", mid, v, 0.19, w, 0.07, 0.08, look)
	end
end

local function board(
	f: Dress.Face,
	u: number,
	v: number,
	sw: number,
	sh: number,
	color: Color3,
	labels: { Dress.Label }
)
	Dress.box(
		f,
		"SignCase",
		u,
		v,
		0.26,
		sw + 0.08,
		sh + 0.08,
		0.2,
		{ color = color:Lerp(rgb(120, 122, 126), 0.35), material = METAL }
	)
	return Dress.sign(f, u, v, 0.38, sw, sh, color, labels)
end

-- 95 편의점 · 에이원영어: 회색 돌틀 2층, 분홍빛 벽돌 3층, 모서리의 검은 금속 상자
South["강남1길 95"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.0 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.5
	local stone: Dress.Look = { color = rgb(176, 174, 182), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(206, 184, 170), material = Enum.Material.Brick }
	local cream: Dress.Look = { color = rgb(206, 190, 164), family = "painted_concrete" }
	local iron: Dress.Look = { color = rgb(56, 58, 64), material = METAL }
	local door = b.doorU or 3
	Dress.mass(F, "Body", -h, h, 3.4, 7.2, 0, b.D, stone)
	Dress.mass(F, "BodyTop", -h + 0.1, h - 0.1, 7.2, TOP, 0.1, b.D - 0.1, brick)
	Dress.wall(F, "Stone", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.6, u1 = -1.5, v0 = 0.1, v1 = 2.6 },
		{ u0 = -0.9, u1 = door - 0.95, v0 = 0.1, v1 = 2.6 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	Dress.wall(L, "Stone", -k, k, 0, 3.4, 0.14, stone, {
		{ u0 = k - 6.4, u1 = k - 0.6, v0 = 0.1, v1 = 2.6 },
	})
	for _, f in { R, B } do
		Dress.wall(f, "Cream", -f.width / 2, f.width / 2, 0, 3.4, 0.12, cream)
		Dress.box(f, "CreamUpper", 0, (3.4 + TOP) / 2, 0.03, f.width, TOP - 3.4, 0.06, cream)
	end
	local green = rgb(78, 132, 120)
	glazing(F, -h + 0.6, -1.5, 2.6, 4, INK, rgb(52, 70, 66))
	glazing(F, -0.9, door - 0.95, 2.6, 2, INK, green)
	glazing(F, door + 1.0, h - 0.4, 2.6, 2, INK, green, true)
	glazing(L, k - 6.4, k - 0.6, 2.6, 4, INK, green, true)
	-- 유리에 붙인 광고지
	for i, c in { rgb(238, 120, 160), rgb(248, 226, 160), rgb(120, 190, 120), rgb(240, 240, 236) } do
		local u = -0.6 + (i - 1) * 0.72
		if u < door - 1.2 then
			Dress.sign(F, u, 1.5, 0.24, 0.6, 1.3, c, {
				{
					text = if i % 2 == 1 then "1+1\n행사" else "신선한\n도시락",
					color = INK,
					sy = 0.4,
				},
			})
		end
	end
	Dress.sign(
		F,
		door + 2.2,
		1.4,
		0.24,
		1.4,
		1.2,
		rgb(238, 120, 160),
		{ { text = "2+1", color = WHITE, sy = 0.5, thick = 0.03 } }
	)
	Dress.sign(
		F,
		1.4,
		2.72,
		0.26,
		3.4,
		0.3,
		rgb(244, 214, 60),
		{ { text = "생활에 편리함을 더합니다", color = INK, sy = 0.7 } }
	)
	-- 흰·주황·초록·빨강 띠 간판(남쪽과 서쪽)
	local function stripes(f: Dress.Face, u0: number, u1: number, nameAt: number)
		local mid, w = (u0 + u1) / 2, u1 - u0
		Dress.box(f, "StripeBoard", mid, 3.4, 0.3, w, 0.92, 0.26, { color = rgb(240, 240, 238) })
		for i, c in { rgb(226, 112, 44), rgb(28, 122, 78), rgb(202, 40, 48) } do
			Dress.box(f, "Stripe", mid, 3.62 - (i - 1) * 0.23, 0.44, w, 0.13, 0.02, { color = c })
		end
		Dress.sign(
			f,
			nameAt,
			3.4,
			0.46,
			2.1,
			0.8,
			rgb(244, 244, 242),
			{ { text = "7-ELEVEN", color = rgb(28, 122, 78), sy = 0.6, thick = 0.03 } }
		)
	end
	stripes(F, -h, h - 0.1, 3.0)
	stripes(L, k - 6.7, k + 0.4, k - 2.2)
	Dress.awning(F, -h + 2.9, 2.95, 5.6, 1.2, 0.42, rgb(24, 92, 74))
	Dress.awning(L, k - 1.6, 2.95, 3.0, 1.0, 0.36, rgb(24, 92, 74))
	-- 서쪽 북편: 에이원영어 입구
	local a0 = k - 8.4
	Dress.box(
		L,
		"TealDoor",
		a0,
		1.35,
		0.16,
		1.9,
		2.6,
		0.05,
		{ color = rgb(30, 66, 62), reflect = 0.12 }
	)
	for _, u in { a0 - 0.12, a0 + 0.12 } do
		Dress.box(
			L,
			"Handle",
			u,
			1.3,
			0.22,
			0.04,
			1.0,
			0.05,
			{ color = rgb(196, 200, 202), material = METAL }
		)
	end
	board(L, a0, 3.35, 2.5, 1.0, rgb(238, 238, 242), {
		{
			text = '<font color="#C83040">A1</font> 에이원영어',
			color = rgb(36, 48, 100),
			sy = 0.5,
			thick = 0.02,
		},
	})
	Dress.box(L, "GreenPillar", a0 + 1.3, 2.6, 0.18, 0.28, 5.0, 0.1, { color = rgb(196, 214, 176) })
	-- 2층 띠창: 검은 틀, 블라인드 보이는 유리
	local glass = rgb(92, 122, 124)
	local function band(f: Dress.Face, u: number, w: number, n: number)
		Dress.window(f, u, 5.75, w, 2.0, { frame = INK, glass = glass, cols = n, rows = 1 })
		Dress.box(f, "Mullion", u, 5.2, 0.1, w, 0.06, 0.05, { color = INK, material = METAL })
		Dress.box(f, "Blind", u, 6.3, 0.095, w - 0.2, 0.7, 0.012, { color = rgb(196, 214, 210) })
	end
	band(F, -h + 3.0, 4.9, 5)
	band(F, 2.9, 7.2, 7)
	band(L, k - 3.4, 5.2, 5)
	band(L, k - 8.4, 1.9, 2)
	for _, v in { 4.05, 7.2 } do
		Dress.box(
			F,
			"Cornice",
			0,
			v,
			0.12,
			b.W + 0.3,
			0.26,
			0.28,
			{ color = rgb(120, 122, 130), family = "granite_panel" }
		)
		Dress.box(
			L,
			"Cornice",
			0,
			v,
			0.12,
			b.D + 0.3,
			0.26,
			0.28,
			{ color = rgb(120, 122, 130), family = "granite_panel" }
		)
	end
	Dress.sign(
		F,
		3.2,
		6.42,
		0.14,
		6.0,
		0.62,
		rgb(230, 234, 238),
		{ { text = "에 이 원 영 어", color = rgb(44, 40, 84), sy = 0.86, thick = 0.03 } }
	)
	board(F, 0.9, 4.75, 3.1, 0.66, INK, {
		{
			text = '<font color="#F0C428">에이원</font>영어 2F',
			color = WHITE,
			sy = 0.8,
			thick = 0.02,
		},
	})
	for _, u in { 4.4, 6.0 } do
		Dress.box(F, "ACUnit", u, 4.75, 0.35, 0.85, 0.62, 0.32, { color = rgb(234, 234, 230) })
	end
	-- 3층: 모서리의 검은 금속 상자, 벽돌, 가로 살
	Dress.box(F, "IronBox", -h + 2.2, (7.3 + TOP + 0.5) / 2, 0.2, 4.4, TOP + 0.5 - 7.3, 0.5, iron)
	Dress.box(L, "IronBox", k - 1.3, (7.3 + TOP + 0.5) / 2, 0.2, 2.8, TOP + 0.5 - 7.3, 0.5, iron)
	for i = 0, 8 do
		Dress.box(F, "SeamRib", -h + 0.2 + i * 0.52, 9.1, 0.47, 0.04, 3.5, 0.05, iron)
	end
	Dress.window(F, -h + 2.6, 9.0, 1.6, 1.4, { frame = INK, glass = rgb(66, 92, 110), w = 0.45 })
	for i = 0, 7 do
		Dress.box(F, "Louvre", 3.0, 8.0 + i * 0.36, 0.2, 7.6, 0.08, 0.22, iron)
	end
	Dress.box(
		F,
		"LouvreBack",
		3.0,
		9.3,
		0.02,
		7.6,
		2.8,
		0.05,
		{ color = rgb(40, 46, 50), reflect = 0.1 }
	)
	Dress.window(L, -k + 2.0, 8.8, 1.0, 1.0, { frame = INK, glass = glass })
	Dress.window(L, -k + 4.6, 8.8, 0.6, 0.6, { frame = INK, glass = glass, cols = 1 })
	for _, v in { 0.5, 0.95 } do
		for _, f in { F, L } do
			Dress.box(f, "TerraceRail", 0, TOP + v, -0.1, f.width - 0.2, 0.05, 0.05, iron)
		end
	end
	for u = -k + 0.2, k, 1.2 do
		Dress.box(L, "RailPost", u, TOP + 0.5, -0.1, 0.05, 1.0, 0.05, iron)
	end
	-- 북쪽 면: 흰 발코니와 계단실 통유리(강남1길에서 빈터 너머로 보인다)
	Dress.box(
		B,
		"WhiteBalcony",
		1.6,
		6.6,
		0.55,
		3.4,
		1.2,
		1.1,
		{ color = rgb(214, 210, 202), family = "painted_concrete" }
	)
	Dress.window(B, 1.6, 7.9, 2.6, 1.2, { frame = WHITE, glass = glass })
	Dress.box(
		B,
		"StairGlass",
		4.9,
		4.2,
		0.09,
		2.6,
		6.6,
		0.04,
		{ color = rgb(120, 140, 144), reflect = 0.2 }
	)
	for i = 0, 2 do
		Dress.box(
			B,
			"StairBar",
			3.6 + i * 1.3,
			4.2,
			0.13,
			0.08,
			6.6,
			0.06,
			{ color = INK, material = METAL }
		)
	end
	for v = 1, 7.5, 1.3 do
		Dress.box(B, "StairBar", 4.9, v, 0.13, 2.6, 0.08, 0.06, { color = INK, material = METAL })
	end
	Dress.box(
		B,
		"TallStrip",
		-4.6,
		6.6,
		0.09,
		0.9,
		6.0,
		0.04,
		{ color = rgb(48, 66, 74), reflect = 0.16 }
	)
	Dress.window(B, -1.8, 5.2, 1.3, 1.1, { frame = INK, glass = glass })
	for _, v in { 5.4, 8.6 } do
		Dress.window(R, -2.6, v, 1.5, 1.2, { frame = INK, glass = glass, w = 0.04 })
		Dress.window(R, 2.4, v, 1.5, 1.2, { frame = INK, glass = glass, w = 0.04 })
	end
	-- 인도의 생수 묶음과 화분
	for i = 0, 2 do
		Dress.box(
			F,
			"WaterPack",
			-h + 1.0 + i * 0.55,
			0.3,
			0.55,
			0.48,
			0.5,
			0.4,
			{ color = rgb(186, 214, 232), reflect = 0.08 }
		)
	end
	Dress.plate(F, -1.2, "95")
end

-- 96 bhc · 이지 미용실: 밝은 회색 돌 3층
South["강남1길 96"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.5
	local stone: Dress.Look = { color = rgb(188, 188, 190), family = "granite_panel" }
	local frame, teal = rgb(52, 62, 64), rgb(104, 152, 146)
	local door = b.doorU or -3.9
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Stone", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = door + 1.0, u1 = 4.6, v0 = 0.5, v1 = 2.5 },
	})
	Dress.wall(R, "Stone", -k, k, 0, 3.4, 0.14, stone, {
		{ u0 = k - 4.0, u1 = k - 0.5, v0 = 0.05, v1 = 3.2 },
	})
	for _, f in { L, B } do
		Dress.wall(f, "Stone", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end
	for _, f in { F, L, R, B } do
		grid(f, 3.6, TOP - 0.1, 0.9, 1.5, rgb(142, 142, 146))
	end
	-- 치킨집 앞: 열린 앞면과 갈색 차양, 흰 붙임
	Dress.box(F, "WhiteFilm", 2.0, 1.0, 0.1, 5.0, 1.0, 0.04, { color = rgb(238, 238, 236) })
	Dress.pane(F, 0.85, 1.9, 7.4, 1.2, rgb(70, 74, 78), 0.4)
	for i = 0, 5 do
		Dress.box(
			F,
			"ShopMullion",
			door + 1.0 + (4.6 - door - 1.0) * i / 5,
			1.5,
			0.12,
			0.07,
			2.0,
			0.08,
			{ color = rgb(200, 202, 204), material = METAL }
		)
	end
	for i = 0, 2 do
		Dress.sign(
			F,
			1.0 + i * 1.3,
			1.75,
			0.15,
			1.15,
			0.62,
			rgb(240, 240, 238),
			{ { text = "bhc", color = rgb(232, 142, 40), sy = 0.6, thick = 0.03 } }
		)
	end
	Dress.sign(
		F,
		3.4,
		0.95,
		0.15,
		2.0,
		0.7,
		nil,
		{ { text = "bhc CHICKEN", color = rgb(232, 142, 40), sy = 0.7, thick = 0.02 } }
	)
	Dress.awning(F, -2.9, 2.95, 5.6, 1.0, 0.35, rgb(112, 66, 48))
	board(F, 0.6, 3.75, 8.4, 1.25, rgb(238, 236, 238), {
		{
			text = '<font color="#E88E28">bhc</font> CHICKEN',
			color = rgb(64, 44, 36),
			x = 0.66,
			sx = 0.5,
			sy = 0.62,
			thick = 0.03,
		},
		{ text = "정하점", color = rgb(90, 92, 98), x = 0.12, sx = 0.12, sy = 0.24 },
	})
	-- 이지 간판: 주황 바탕 가운데 먹색
	local function easy(f: Dress.Face, u: number, v: number, w: number, sh: number)
		Dress.box(f, "OrangeCase", u, v, 0.24, w, sh, 0.26, { color = rgb(222, 82, 40) })
		Dress.sign(f, u, v, 0.4, w * 0.5, sh * 0.98, rgb(38, 40, 48), {
			{ text = "이지", color = rgb(226, 226, 222), y = 0.42, sy = 0.66 },
			{ text = "HAIR SHOP", color = rgb(200, 200, 196), y = 0.86, sy = 0.16 },
		})
	end
	easy(F, 1.0, 6.45, 7.6, 1.2)
	easy(R, -k + 3.0, 4.3, 3.7, 1.1)
	-- 동쪽 면: 배달 창과 이지 미용실 유리 입구
	Dress.box(
		R,
		"DarkWindow",
		-k + 2.6,
		2.2,
		0.17,
		2.9,
		1.0,
		0.04,
		{ color = rgb(40, 44, 50), reflect = 0.12 }
	)
	board(R, -k + 2.6, 3.1, 2.9, 0.8, rgb(238, 238, 236), {
		{
			text = '<font color="#E88E28">bhc</font> CHICKEN',
			color = rgb(64, 44, 36),
			sy = 0.6,
			thick = 0.02,
		},
	})
	Dress.sign(
		R,
		-k + 2.6,
		1.5,
		0.2,
		2.9,
		0.4,
		WHITE,
		{ { text = "배달 · 포장 정하점", color = INK, sy = 0.66 } }
	)
	local e = k - 2.25
	Dress.box(
		R,
		"EntryDark",
		e,
		1.6,
		0.05,
		3.4,
		3.1,
		0.05,
		{ color = rgb(66, 74, 76), reflect = 0.14 }
	)
	for _, du in { -1.7, -0.6, 0.6, 1.7 } do
		Dress.box(
			R,
			"EntryFrame",
			e + du,
			1.6,
			0.12,
			0.08,
			3.1,
			0.08,
			{ color = rgb(120, 126, 128), material = METAL }
		)
	end
	Dress.box(
		R,
		"EntryFrame",
		e,
		2.15,
		0.12,
		3.4,
		0.08,
		0.08,
		{ color = rgb(120, 126, 128), material = METAL }
	)
	Dress.sign(
		R,
		e,
		2.6,
		0.15,
		2.2,
		0.5,
		nil,
		{ { text = "이지 미용실", color = WHITE, sy = 0.86, thick = 0.02 } }
	)
	Dress.sign(
		R,
		e + 0.2,
		1.2,
		0.15,
		0.7,
		1.0,
		rgb(82, 60, 140),
		{ { text = "HAIR", color = rgb(238, 210, 90), sy = 0.3 } }
	)
	Dress.box(
		R,
		"Pipe",
		e - 0.2,
		3.6,
		0.2,
		4.2,
		0.07,
		0.07,
		{ color = rgb(214, 210, 200), material = METAL }
	)
	for i = 0, 2 do
		Dress.box(
			R,
			"Bracelet",
			k - 0.25,
			2.3 + i * 0.3,
			0.22,
			0.12,
			0.28,
			0.12,
			{ color = ({ rgb(196, 90, 140), rgb(214, 180, 90), rgb(120, 90, 170) })[i + 1] }
		)
	end
	-- 위층 창: 초록 블라인드
	for _, r in { { F, 0.6, 9.4, 6 }, { L, 0, 7.0, 4 }, { B, 0, 7.0, 4 } } :: { any } do
		Dress.window(r[1], r[2], 5.3, r[3], 1.0, { frame = frame, glass = teal, cols = r[4] })
		Dress.window(r[1], r[2], 8.7, r[3], 1.6, { frame = frame, glass = teal, cols = r[4] })
	end
	for _, v in { 6.1, 9.0 } do
		Dress.window(R, -k + 3.0, v, 3.0, 1.7, { frame = frame, glass = teal, cols = 3 })
	end
	Dress.box(
		R,
		"StairGlass",
		k - 2.3,
		7.2,
		0.06,
		2.2,
		5.6,
		0.05,
		{ color = rgb(66, 96, 98), reflect = 0.2 }
	)
	for _, du in { -1.1, 0, 1.1 } do
		Dress.box(
			R,
			"StairBar",
			k - 2.3 + du,
			7.2,
			0.1,
			0.08,
			5.6,
			0.06,
			{ color = frame, material = METAL }
		)
	end
	for v = 4.4, 10, 1.4 do
		Dress.box(
			R,
			"StairBar",
			k - 2.3,
			v,
			0.1,
			2.2,
			0.08,
			0.06,
			{ color = frame, material = METAL }
		)
	end
	Dress.parapet(b, TOP, 0.45, stone, rgb(70, 74, 80))
	Dress.plate(R, -k + 0.4, "96")
end

-- 101 현명한 국어 · 드림 부동산: 밝은 회색 4층, 왼쪽은 차가 드나드는 필로티
South["강남1길 101"] = function(model: Model)
	local b = Dress.open(model, { everything = true, pilotiFacing = Vector3.new(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 13.6
	local stone: Dress.Look = { color = rgb(196, 194, 194), family = "granite_panel" }
	local frame, teal = rgb(70, 84, 88), rgb(116, 178, 178)
	local pass = -h + 3.1 -- 필로티 통로의 오른쪽 끝
	Dress.mass(F, "Body", -h, h, 3.2, TOP, 0, b.D, stone)
	Dress.mass(F, "GroundBody", pass, h, 0, 3.2, 0.1, b.D, stone)
	for _, w in { -0.4, -b.D + 0.4 } do
		Dress.box(F, "Pillar", -h + 0.35, 1.6, w, 0.6, 3.2, 0.6, stone, true)
	end
	for _, f in { F, L, R, B } do
		grid(f, 3.6, TOP - 0.1, 0.9, 1.5, rgb(150, 148, 150))
	end
	-- 계단실 통유리
	local s0 = pass + 1.15
	Dress.box(F, "StairGlass", s0, 8.6, 0.06, 2.0, 9.2, 0.05, { color = teal, reflect = 0.22 })
	for _, du in { -1.0, -0.33, 0.33, 1.0 } do
		Dress.box(
			F,
			"StairBar",
			s0 + du,
			8.6,
			0.1,
			0.07,
			9.2,
			0.06,
			{ color = rgb(196, 204, 176), material = METAL }
		)
	end
	for v = 4.1, 13.2, 1.3 do
		Dress.box(
			F,
			"StairBar",
			s0,
			v,
			0.1,
			2.0,
			0.07,
			0.06,
			{ color = rgb(196, 204, 176), material = METAL }
		)
	end
	-- 현명한 국어
	glazing(F, pass + 0.15, pass + 2.2, 2.6, 2, INK, rgb(34, 74, 62), true)
	Dress.sign(
		F,
		pass + 1.2,
		0.7,
		0.24,
		1.8,
		0.8,
		rgb(238, 236, 224),
		{ { text = "현명한 국어", color = rgb(60, 60, 60), sy = 0.3 } }
	)
	board(F, pass + 1.17, 3.25, 2.3, 1.0, rgb(240, 196, 42), {
		{ text = "초·중·고등 국어", color = INK, x = 0.3, y = 0.18, sx = 0.5, sy = 0.2 },
		{ text = "현명한 국어", color = INK, y = 0.6, sy = 0.46, thick = 0.02 },
	})
	-- 드림 부동산 · OSO
	local d0, d1 = pass + 2.5, h - 0.2
	local m = d0 + (d1 - d0) * 0.5
	glazing(F, d0, d1, 2.5, 6, rgb(196, 200, 204), rgb(150, 168, 172), true)
	Dress.sign(
		F,
		d0 + 0.35,
		1.3,
		0.24,
		0.5,
		1.7,
		rgb(54, 56, 62),
		{ { text = "드\n림\n부\n동\n산", color = WHITE, sy = 0.9 } }
	)
	Dress.sign(
		F,
		d0 + 1.8,
		1.9,
		0.24,
		2.0,
		0.7,
		rgb(80, 84, 88),
		{ { text = "최고의 부동산 파트너", color = WHITE, sy = 0.4 } }
	)
	Dress.sign(F, d0 + 1.8, 0.8, 0.24, 2.0, 1.2, rgb(214, 218, 220), {
		{
			text = "매매 · 전세 · 월세\n상가 · 토지",
			color = rgb(80, 84, 90),
			sy = 0.4,
		},
	})
	for i = 0, 3 do
		Dress.sign(
			F,
			m + 0.5 + i * 0.85,
			1.3,
			0.24,
			0.7,
			1.9,
			if i % 2 == 0 then rgb(120, 170, 196) else rgb(96, 60, 110),
			{ { text = "HEAD\nSPA", color = WHITE, sy = 0.24 } }
		)
	end
	board(
		F,
		(d0 + m) / 2,
		3.35,
		m - d0 - 0.1,
		1.2,
		rgb(240, 236, 240),
		{ { text = "드림부동산", color = INK, sy = 0.6, thick = 0.03 } }
	)
	board(
		F,
		(m + d1) / 2,
		3.3,
		d1 - m - 0.1,
		0.62,
		rgb(236, 234, 232),
		{ { text = "OSO Aesthetic & Headspa", color = rgb(70, 66, 66), sy = 0.6 } }
	)
	Dress.awning(F, (d0 + d1) / 2, 2.72, d1 - d0 + 0.3, 0.95, 0.3, rgb(172, 48, 76))
	-- 국어전문 큰 간판, 오른쪽 세로 간판
	Dress.box(
		F,
		"NavyBoard",
		(d0 + d1) / 2,
		5.6,
		0.2,
		d1 - d0,
		1.7,
		0.2,
		{ color = rgb(26, 36, 48), reflect = 0.06 }
	)
	Dress.sign(F, (d0 + d1) / 2, 5.75, 0.32, d1 - d0, 1.3, nil, {
		{ text = "국 어 전 문", color = WHITE, x = 0.54, sx = 0.5, sy = 0.76, thick = 0.03 },
		{
			text = "토론하는\n아이들",
			color = rgb(236, 190, 90),
			x = 0.12,
			sx = 0.18,
			sy = 0.5,
		},
		{ text = "고등\n국어", color = rgb(150, 156, 164), x = 0.9, sx = 0.12, sy = 0.56 },
	})
	Dress.sign(F, (d0 + d1) / 2, 4.92, 0.32, d1 - d0, 0.34, rgb(236, 194, 52), {
		{
			text = "초등국어논술  |  수능대비  |  고등내신  |  중등국어",
			color = INK,
			sy = 0.7,
		},
	})
	Dress.blade(F, h - 0.15, 7.4, 1.0, 4.6, rgb(238, 232, 234), {
		{ text = "생\n각\n하\n는", color = rgb(70, 60, 66), y = 0.24, sy = 0.4, sx = 0.4 },
		{ text = "국\n어", color = rgb(190, 40, 80), y = 0.68, sy = 0.4, sx = 0.7, thick = 0.02 },
	})
	for _, v in { 8.6, 11.8 } do
		Dress.window(F, (d0 + m) / 2 + 0.3, v, 2.4, 1.7, { frame = frame, glass = teal })
		Dress.window(F, (m + d1) / 2 + 0.2, v, 2.4, 1.7, { frame = frame, glass = teal })
	end
	for _, v in { 5.2, 8.6, 11.8 } do
		for _, f in { L, R, B } do
			Dress.window(f, -3.0, v, 1.6, 1.3, { frame = frame, glass = teal })
			Dress.window(f, 2.6, v, 1.6, 1.3, { frame = frame, glass = teal })
		end
	end
	Dress.parapet(b, TOP, 0.5, stone, rgb(110, 112, 118))
	Dress.sign(
		F,
		pass + 2.35,
		1.7,
		0.02,
		0.24,
		0.24,
		rgb(28, 58, 104),
		{ { text = "101", color = WHITE, sy = 0.7 } }
	)
end

-- 105 자하연학원 · 미장원 뜰 · 백설공주: 살구빛 계단탑, 먹색 돌 가운데, 한 걸음 물러난 오른쪽
South["강남1길 105"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 1.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local peach: Dress.Look = { color = rgb(214, 190, 176), family = "granite_panel" }
	local slate: Dress.Look = { color = rgb(100, 100, 104), family = "granite_panel" }
	local frame, glass = rgb(48, 52, 56), rgb(98, 156, 152)
	local door = b.doorU or 1.2
	local t1, m1 = -2.05, 2.35
	Dress.mass(F, "Body", -h, h, 3.4, 7.4, 0, b.D, peach)
	Dress.mass(F, "BodyTop", -h, h, 7.4, TOP, 1.6, b.D, peach)
	Dress.mass(F, "Tower", -h, t1, 7.4, 12.0, 0, 3.2, peach)
	Dress.box(F, "SlateFace", (t1 + m1) / 2, 5.4, 0.1, m1 - t1, 4.0, 0.2, slate)
	Dress.wall(F, "Stone", -h, h, 0, 3.4, 0.14, slate, {
		{ u0 = t1 + 0.25, u1 = door - 1.0, v0 = 0.45, v1 = 2.5 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Peach", -f.width / 2, f.width / 2, 0, 3.4, 0.12, peach)
		grid(f, 3.6, 7.3, 0.9, 1.4, rgb(174, 152, 140))
	end
	-- 계단탑: 나무 줄무늬 입구와 세로 띠창
	Dress.box(F, "TowerBase", (-h + t1) / 2, 1.7, 0.16, t1 + h, 3.4, 0.05, peach)
	Dress.box(
		F,
		"WoodSlat",
		-h + 0.5,
		1.4,
		0.2,
		0.9,
		2.6,
		0.06,
		{ color = rgb(110, 50, 38), material = Enum.Material.WoodPlanks }
	)
	Dress.box(
		F,
		"TowerDoor",
		-h + 1.7,
		1.25,
		0.2,
		1.2,
		2.3,
		0.05,
		{ color = rgb(120, 176, 190), reflect = 0.14 }
	)
	Dress.sign(
		F,
		-h + 1.7,
		0.75,
		0.24,
		1.1,
		1.0,
		rgb(94, 168, 200),
		{ { text = "자하연학원", color = WHITE, sy = 0.24 } }
	)
	Dress.box(
		F,
		"TowerStrip",
		-h + 1.35,
		7.6,
		0.03,
		0.62,
		6.0,
		0.05,
		{ color = rgb(56, 92, 100), reflect = 0.18 }
	)
	for v = 4.8, 10.4, 1.0 do
		Dress.box(
			F,
			"StripBar",
			-h + 1.35,
			v,
			0.07,
			0.62,
			0.06,
			0.05,
			{ color = frame, material = METAL }
		)
	end
	-- 미장원 뜰: 화분 놓인 큰 유리창, 살구색 작은 차양
	Dress.pane(
		F,
		(t1 + 0.25 + door - 1.0) / 2,
		1.48,
		door - 1.0 - t1 - 0.25,
		2.05,
		rgb(120, 140, 136),
		0.45
	)
	for i = 0, 4 do
		Dress.box(
			F,
			"WindowPlant",
			t1 + 0.45 + i * 0.4,
			0.62,
			0.2,
			0.34,
			0.36,
			0.24,
			{ color = rgb(82, 132, 66), material = Enum.Material.LeafyGrass }
		)
	end
	local mid = (t1 + m1) / 2 + 0.3
	board(
		F,
		mid,
		3.55,
		2.7,
		0.78,
		rgb(242, 238, 232),
		{ { text = "미장원 <b>뜰</b>", color = rgb(48, 40, 40), sy = 0.66, thick = 0.02 } }
	)
	Dress.awning(F, mid, 3.1, 2.8, 0.7, 0.26, rgb(196, 124, 98))
	-- 자하연학원 2층
	Dress.window(
		F,
		(t1 + m1) / 2,
		5.5,
		m1 - t1 - 0.5,
		1.4,
		{ frame = frame, glass = rgb(40, 62, 64), cols = 3, w = 0.18 }
	)
	Dress.sign(F, (t1 + m1) / 2, 5.55, 0.32, 2.6, 0.95, nil, {
		{ text = "초·중·고", color = rgb(226, 206, 90), y = 0.18, sy = 0.26 },
		{ text = "수학전문", color = rgb(150, 206, 232), y = 0.62, sy = 0.5, thick = 0.02 },
	})
	for i = 0, 3 do
		Dress.box(
			F,
			"RailBar",
			(t1 + m1) / 2,
			4.3 + i * 0.16,
			0.3,
			m1 - t1 - 0.4,
			0.05,
			0.05,
			{ color = frame, material = METAL }
		)
	end
	Dress.sign(
		F,
		(t1 + m1) / 2 - 1.35,
		6.85,
		0.3,
		1.25,
		0.5,
		rgb(60, 130, 196),
		{ { text = "수학전문", color = WHITE, sy = 0.66, thick = 0.02 } }
	)
	Dress.sign(F, (t1 + m1) / 2 + 0.75, 6.85, 0.3, 2.8, 0.7, nil, {
		{
			text = '청담<font color="#F2D03A">자하연</font>학원',
			color = WHITE,
			sx = 1,
			sy = 0.9,
			thick = 0.05,
			stroke = INK,
		},
	})
	-- 3층 유리 온실 발코니
	Dress.box(
		F,
		"GlassRoom",
		(t1 + m1) / 2,
		8.75,
		-0.75,
		m1 - t1 - 0.1,
		2.3,
		1.5,
		{ color = rgb(150, 192, 196), reflect = 0.2 }
	)
	for i = 0, 5 do
		Dress.box(
			F,
			"GlassRoomBar",
			t1 + 0.1 + (m1 - t1 - 0.2) * i / 5,
			8.75,
			0.03,
			0.07,
			2.3,
			0.07,
			{ color = rgb(206, 210, 210), material = METAL }
		)
	end
	Dress.box(
		F,
		"GlassRoomCap",
		(t1 + m1) / 2,
		9.95,
		-0.7,
		m1 - t1 + 0.1,
		0.12,
		1.7,
		{ color = rgb(206, 210, 210), material = METAL }
	)
	for _, v in { 7.65, 7.95, 8.25 } do
		Dress.box(
			F,
			"BalconyRail",
			(t1 + h) / 2,
			v,
			0.15,
			h - t1,
			0.05,
			0.05,
			{ color = frame, material = METAL }
		)
	end
	-- 오른쪽 백설공주
	Dress.box(
		F,
		"SnowGlass",
		(m1 + h) / 2 + 0.1,
		1.35,
		0.18,
		h - m1 - 0.3,
		2.5,
		0.04,
		{ color = rgb(40, 46, 48), reflect = 0.14 }
	)
	board(F, (m1 + h) / 2 + 0.1, 3.4, h - m1 - 0.1, 0.8, rgb(196, 190, 182), {
		{ text = "백설공주", color = rgb(188, 150, 60), y = 0.4, sy = 0.5, thick = 0.02 },
		{ text = "Nail & Beauty", color = rgb(130, 104, 50), y = 0.8, sy = 0.22 },
	})
	for _, v in { 5.0, 6.0 } do
		for _, u in { (m1 + h) / 2 - 0.45, (m1 + h) / 2 + 0.55 } do
			Dress.window(F, u, v, 0.55, 0.5, { frame = frame, glass = rgb(66, 96, 104), cols = 1 })
		end
	end
	Dress.window(F, (m1 + h) / 2, 9.0, 1.9, 1.5, { frame = frame, glass = glass, w = -1.6 })
	Dress.sign(
		F,
		2.9,
		10.55,
		-1.0,
		3.4,
		0.6,
		rgb(232, 238, 244),
		{ { text = "서민을 위한 특별한 수학", color = rgb(60, 110, 180), sy = 0.6 } }
	)
	for _, f in { L, R, B } do
		for _, v in { 5.2, 8.7 } do
			Dress.window(f, -2.2, v, 1.4, 1.2, { frame = frame, glass = glass })
			Dress.window(f, 2.0, v, 1.4, 1.2, { frame = frame, glass = glass })
		end
	end
	Dress.mass(
		F,
		"RoofCap",
		-h - 0.1,
		h + 0.1,
		TOP,
		TOP + 0.18,
		1.4,
		b.D + 0.1,
		{ color = rgb(88, 90, 96), material = METAL }
	)
	Dress.plate(F, -h + 1.0, "105")
end

-- 107 명자네 막창시대 · 샤치 · 빠바복싱: 상아색 3층
South["강남1길 107"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.5
	local ivory: Dress.Look = { color = rgb(218, 212, 200), family = "granite_panel" }
	local ochre: Dress.Look = { color = rgb(206, 146, 52), family = "painted_concrete" }
	local frame, glass = rgb(80, 84, 88), rgb(108, 168, 164)
	local door = b.doorU or -3.9
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, ivory)
	Dress.wall(F, "Ivory", -h, h, 0, 3.4, 0.14, ivory, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = door + 1.0, u1 = -0.35, v0 = 0.1, v1 = 2.5 },
		{ u0 = 0.35, u1 = h - 0.95, v0 = 0.1, v1 = 2.5 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Ivory", -f.width / 2, f.width / 2, 0, 3.4, 0.12, ivory)
		grid(f, 3.6, TOP - 0.1, 0.9, 1.5, rgb(178, 172, 160))
	end
	grid(F, 3.6, TOP - 0.1, 0.9, 1.5, rgb(178, 172, 160))
	-- 명자네 막창시대: 황토색 기둥, 먹색 간판, 파란 천막
	for _, u in { -h + 0.25, -0.02 } do
		Dress.box(F, "OchrePillar", u, 1.7, 0.2, 0.5, 3.4, 0.14, ochre)
	end
	Dress.box(F, "OchreBeam", -h / 2, 4.05, 0.2, h + 0.2, 0.14, 0.24, ochre)
	glazing(F, door + 1.0, -0.35, 2.5, 3, INK, rgb(44, 42, 42))
	Dress.sign(F, -1.6, 1.5, 0.26, 1.7, 0.8, nil, {
		{
			text = '명자네\n<font color="#E04030">막창시대</font>',
			color = rgb(240, 206, 120),
			sy = 0.9,
			thick = 0.02,
		},
	})
	board(F, -h / 2 - 0.05, 3.45, h - 0.2, 1.05, rgb(36, 36, 42), {
		{
			text = "명자네",
			color = WHITE,
			x = 0.36,
			sx = 0.32,
			y = 0.46,
			sy = 0.62,
			thick = 0.02,
		},
		{
			text = "막창시대",
			color = rgb(222, 48, 44),
			x = 0.72,
			sx = 0.38,
			y = 0.54,
			sy = 0.62,
			thick = 0.02,
		},
		{ text = "❀", color = rgb(236, 150, 50), x = 0.13, sx = 0.12, sy = 0.5 },
	})
	Dress.awning(F, -h / 2 - 0.05, 2.9, h, 1.3, 0.4, rgb(48, 118, 190))
	-- 샤치 수입잡화: 자홍 간판, 갈색 차양, 꽃과 잡화
	glazing(F, 0.35, h - 0.95, 2.5, 4, rgb(120, 112, 104), rgb(70, 66, 62))
	board(F, h / 2 - 0.5, 3.75, 4.3, 1.4, rgb(214, 24, 104), {
		{ text = "샤치", color = INK, y = 0.52, sy = 0.62, thick = 0.03 },
		{ text = "수입잡화 전문점", color = WHITE, x = 0.2, y = 0.16, sx = 0.32, sy = 0.16 },
	})
	Dress.awning(F, h / 2 + 0.1, 2.95, h - 0.3, 1.4, 0.5, rgb(104, 74, 58))
	for i = 0, 5 do
		Dress.box(F, "Goods", 1.0 + i * 0.65, 0.35, 0.55, 0.5, 0.55, 0.4, {
			color = ({
				rgb(206, 60, 80),
				rgb(236, 226, 206),
				rgb(120, 170, 90),
				rgb(228, 170, 60),
				rgb(150, 100, 160),
				rgb(90, 140, 180),
			})[i + 1],
		})
	end
	for i = 0, 2 do
		Dress.box(F, "Flowers", 3.6 + i * 0.55, 0.85, 0.55, 0.45, 0.45, 0.4, {
			color = if i == 1 then rgb(226, 90, 120) else rgb(110, 160, 80),
			material = Enum.Material.LeafyGrass,
		})
	end
	-- 빠바복싱 2층: 유리에 붙인 글과 남색 간판
	Dress.window(
		F,
		-0.2,
		5.35,
		9.8,
		1.6,
		{ frame = rgb(214, 214, 212), glass = rgb(66, 98, 96), cols = 6 }
	)
	Dress.sign(F, 0.1, 5.6, 0.15, 6.4, 0.46, nil, {
		{
			text = "근력 · 근지구력 심폐기능 향상 / 다이어트 전문",
			color = WHITE,
			sx = 1,
			sy = 0.9,
			thick = 0.02,
		},
	})
	Dress.sign(F, -4.25, 5.35, 0.15, 1.5, 1.4, rgb(234, 232, 230), {
		{
			text = "복싱핏\n머슬핏\n크로스핏\n토탈",
			color = rgb(190, 60, 70),
			sy = 0.7,
		},
	})
	Dress.sign(
		F,
		3.95,
		5.35,
		0.15,
		1.4,
		1.4,
		rgb(234, 232, 230),
		{ { text = "키즈복싱", color = rgb(190, 60, 70), sy = 0.24 } }
	)
	board(F, -0.5, 7.0, 7.0, 1.15, rgb(28, 58, 164), {
		{ text = "빠바복싱!", color = WHITE, x = 0.38, sx = 0.6, sy = 0.7, thick = 0.04 },
		{
			text = "키즈복싱 · 성장운동\n체력증진 · 별관",
			color = WHITE,
			x = 0.83,
			sx = 0.28,
			sy = 0.56,
		},
	})
	for i = 0, 4 do
		Dress.box(
			F,
			"LampArm",
			-3.4 + i * 1.45,
			7.78,
			0.4,
			0.03,
			0.03,
			0.7,
			{ color = rgb(210, 212, 214), material = METAL }
		)
		Dress.box(
			F,
			"SignLamp",
			-3.4 + i * 1.45,
			7.76,
			0.78,
			0.26,
			0.08,
			0.14,
			{ color = rgb(236, 238, 238), material = METAL }
		)
	end
	Dress.window(F, -0.1, 9.05, 10.2, 1.6, { frame = rgb(196, 200, 200), glass = glass, cols = 7 })
	for _, f in { L, R, B } do
		for _, v in { 5.3, 8.9 } do
			for _, u in { -3.6, 0.2, 3.8 } do
				Dress.window(f, u, v, 1.4, 1.2, { frame = frame, glass = glass })
			end
		end
	end
	Dress.parapet(b, TOP, 0.45, ivory, rgb(120, 122, 126))
	Dress.plate(F, h - 0.4, "107")
end

-- 드림파크 앞 상가동: 옅은 갈색 타일 2층, 가운데 큰 유리 박공
South["화성드림파크"] = function(model: Model)
	-- 실내는 서쪽 끝 화성세탁소(interior=laundry)에 열려 있다. 출입문을 세탁소 칸 안(u=19.0)에 맞추고
	-- 기존 서측 통벽(ShellFrontPierL)은 문 바깥쪽(u=19.9..h)만 남긴다.
	local b = Dress.open(model, { doorAt = 19.0 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.9
	local tile: Dress.Look = { color = rgb(196, 178, 158), family = "tile_large" }
	local plain: Dress.Look = { color = rgb(182, 168, 150), family = "painted_concrete" }
	local band: Dress.Look = { color = rgb(166, 128, 108), family = "tile_large" }
	local navy = rgb(46, 66, 98)
	local door = b.doorU or 19.0
	local oldPier = model:FindFirstChild("ShellFrontPierL")
	if oldPier then
		oldPier:Destroy()
	end
	local westCollider =
		Dress.mass(F, "StorefrontColliderW", door + 0.85, h, 0, 2.45, 0, 0.2, plain)
	westCollider.Transparency = 1
	westCollider.CastShadow = false
	westCollider.CanQuery = false
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, tile)
	Dress.wall(F, "Tile", -h, h, 0, 3.4, 0.14, plain, {
		{ u0 = -20.6, u1 = -13.9, v0 = 0.1, v1 = 2.45 },
		{ u0 = -13.0, u1 = -9.8, v0 = 0.1, v1 = 2.5 },
		{ u0 = 17.8, u1 = h - 0.5, v0 = 0.02, v1 = 2.5 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Tile", -f.width / 2, f.width / 2, 0, 3.4, 0.12, tile)
		Dress.box(f, "BrownBand", 0, 3.7, 0.02, f.width, 0.2, 0.05, band)
		Dress.box(f, "BrownBand", 0, 4.1, 0.02, f.width, 0.1, 0.05, band)
	end
	for _, f in { F, B } do
		Dress.box(
			f,
			"Eave",
			0,
			TOP + 0.1,
			0.25,
			b.W + 0.7,
			0.22,
			0.75,
			{ color = rgb(120, 112, 104), family = "painted_concrete" }
		)
	end
	Dress.mass(
		F,
		"RoofDeck",
		-h,
		h,
		TOP,
		TOP + 0.2,
		0,
		b.D,
		{ color = rgb(120, 126, 118), family = "painted_concrete" }
	)

	-- 가게 칸: u 가 클수록 서쪽(사거리 쪽)
	local function columns(u: number)
		Dress.box(F, "Column", u, 1.7, 0.2, 0.42, 3.4, 0.2, plain)
	end
	for _, u in { h - 0.2, 17.5, 12.5, 7.4, 0.8, -3.0, -7.2, -13.5, -h + 0.2 } do
		columns(u)
	end
	local steps: Dress.Look = { color = rgb(176, 172, 164), family = "granite_panel" }
	for _, r in { { 7.5, 17.4 }, { -13.3, -3.1 } } do
		Dress.box(F, "ShopStep", (r[1] + r[2]) / 2, 0.07, 0.55, r[2] - r[1], 0.14, 0.8, steps, true)
	end
	local alu = rgb(186, 192, 196)

	-- 화성세탁소 (실내 출입문 u=door 구간은 투명 개방, 좌우만 유리·틀 배치)
	local dL, dR = door - 0.85, door + 0.85
	if dL - 17.8 > 0.15 then
		Dress.pane(F, (17.8 + dL) / 2, 1.3, dL - 17.8, 2.4, rgb(120, 146, 150), 0.45)
	end
	if (h - 0.5) - dR > 0.15 then
		glazing(F, dR, h - 0.5, 2.5, 1, alu, rgb(120, 146, 150))
	end
	local aluLook: Dress.Look = { color = alu, material = METAL }
	Dress.box(F, "ShopMullion", 17.8, 1.3, 0.19, 0.07, 2.5, 0.08, aluLook)
	Dress.box(
		F,
		"ShopMullion",
		(17.8 + h - 0.5) / 2,
		2.5,
		0.19,
		h - 0.5 - 17.8,
		0.07,
		0.08,
		aluLook
	)
	board(
		F,
		19.3,
		3.4,
		3.6,
		0.95,
		rgb(58, 56, 124),
		{ { text = "화성세탁소", color = WHITE, sy = 0.66, thick = 0.03 } }
	)
	Dress.awning(F, 19.3, 2.8, 3.7, 0.9, 0.3, rgb(30, 92, 78))
	Dress.sign(
		F,
		20.3,
		1.3,
		0.24,
		0.76,
		0.85,
		rgb(232, 236, 236),
		{ { text = "화성\n세탁", color = rgb(58, 56, 124), sy = 0.7 } }
	)
	-- 33떡볶이 / 유니시티
	glazing(F, 12.8, 17.2, 2.5, 4, rgb(150, 60, 36), rgb(52, 40, 38), true)
	for i, c in { rgb(188, 40, 36), rgb(66, 46, 40), rgb(226, 196, 120) } do
		Dress.sign(F, 12.6 + i * 1.15, 1.3, 0.24, 0.85, 1.4, c, {
			{
				text = ({ "떡볶이", "튀김\n순대", "세트\n메뉴" })[i],
				color = if i == 3 then INK else WHITE,
				sy = 0.36,
			},
		})
	end
	board(F, 15.0, 3.55, 4.7, 1.25, rgb(238, 232, 230), {
		{ text = "33", color = rgb(196, 40, 44), x = 0.42, sx = 0.2, sy = 0.62, thick = 0.03 },
		{ text = "떡볶이", color = INK, x = 0.68, sx = 0.3, sy = 0.44, thick = 0.02 },
		{ text = "안동점", color = rgb(110, 106, 104), x = 0.9, y = 0.84, sx = 0.12, sy = 0.16 },
	})
	Dress.awning(F, 15.0, 2.82, 4.8, 1.0, 0.36, rgb(168, 34, 50))
	board(F, 15.0, 4.72, 4.6, 0.86, rgb(96, 150, 204), {
		{ text = "유니시티", color = WHITE, x = 0.7, sx = 0.48, sy = 0.6, thick = 0.02 },
		{ text = "BIOS LIFE", color = rgb(228, 240, 250), x = 0.28, sx = 0.34, sy = 0.36 },
	})
	-- 무인 커피 / 교원비즈니스센터
	glazing(F, 7.8, 12.2, 2.3, 4, alu, rgb(120, 156, 158), true)
	Dress.sign(
		F,
		10.0,
		2.5,
		0.3,
		4.4,
		0.4,
		rgb(206, 62, 44),
		{ { text = "24시간     멀티시스템     무인카페", color = WHITE, sy = 0.7 } }
	)
	Dress.sign(
		F,
		11.7,
		1.3,
		0.26,
		0.8,
		1.2,
		nil,
		{ { text = "커피\n빼고\n갈래", color = WHITE, sy = 0.9 } }
	)
	board(F, 10.0, 3.55, 4.7, 1.25, rgb(240, 240, 238), {
		{ text = "●", color = rgb(86, 58, 44), x = 0.2, sx = 0.2, sy = 0.8 },
		{ text = "●", color = rgb(240, 200, 60), x = 0.5, sx = 0.2, sy = 0.8 },
		{ text = "●", color = rgb(226, 104, 56), x = 0.8, sx = 0.2, sy = 0.8 },
		{ text = "다모음 무인카페", color = INK, x = 0.5, y = 0.52, sx = 0.17, sy = 0.2 },
	})
	Dress.awning(F, 10.0, 2.86, 4.8, 0.8, 0.2, rgb(28, 74, 70))
	board(F, 10.0, 4.72, 4.6, 0.86, rgb(64, 92, 178), {
		{
			text = "교원비즈니스센터",
			color = WHITE,
			x = 0.58,
			sx = 0.7,
			sy = 0.56,
			thick = 0.02,
		},
		{ text = "KYO\nWON", color = rgb(236, 130, 90), x = 0.12, sx = 0.14, sy = 0.7 },
	})
	-- 깻잎막회(안으로 들어간 문간)와 이엘 피아노
	Dress.box(
		F,
		"RecessTile",
		4.1,
		1.5,
		0.16,
		6.2,
		3.0,
		0.04,
		{ color = rgb(150, 136, 116), family = "tile_large" }
	)
	Dress.box(F, "BlueDoor", 1.9, 1.2, 0.22, 1.5, 2.3, 0.05, { color = navy, reflect = 0.12 })
	Dress.sign(F, 5.9, 1.3, 0.22, 1.6, 1.8, rgb(44, 66, 128), {
		{ text = "UNICITY", color = WHITE, y = 0.14, sy = 0.16 },
		{ text = "유니시티\n건강 상담", color = WHITE, y = 0.56, sy = 0.36 },
	})
	Dress.box(
		F,
		"Bench",
		3.6,
		0.35,
		0.6,
		1.5,
		0.1,
		0.45,
		{ color = rgb(120, 84, 56), material = Enum.Material.WoodPlanks }
	)
	for _, u in { 3.0, 4.2 } do
		Dress.box(F, "BenchLeg", u, 0.16, 0.6, 0.08, 0.32, 0.4, { color = INK, material = METAL })
	end
	board(F, 3.2, 3.5, 4.7, 1.2, rgb(56, 52, 108), {
		{ text = "깻잎막회", color = WHITE, x = 0.6, sx = 0.62, sy = 0.62, thick = 0.03 },
		{ text = "◎", color = rgb(210, 214, 226), x = 0.14, sx = 0.2, sy = 0.74 },
	})
	board(
		F,
		6.5,
		3.4,
		1.7,
		1.0,
		rgb(214, 214, 232),
		{ { text = "이엘 피아노\n교습소", color = rgb(60, 58, 80), sy = 0.6 } }
	)
	-- 가운데 박공 유리벽
	local a0, a1 = 0.8, 7.4
	local am, aw = (a0 + a1) / 2, a1 - a0
	Dress.mass(F, "AtriumWall", a0, a1, 4.2, 8.6, -0.35, 4.5, tile)
	local front: Dress.Face =
		{ cf = F.cf * CFrame.new(Vector3.new(am, 0, 0.35) * 3.5714), width = aw, parent = F.parent }
	Dress.gable(front, "AtriumGable", 8.6, aw, 1.2, 4.8, tile)
	Dress.pitched(front, aw, 4.8, 8.6, 1.2, 0.25, { color = rgb(110, 102, 96), material = METAL })
	Dress.box(
		front,
		"AtriumGlass",
		0,
		6.8,
		0.04,
		aw - 1.2,
		3.2,
		0.05,
		{ color = rgb(122, 156, 176), reflect = 0.26 }
	)
	for i = 0, 6 do
		Dress.box(
			front,
			"AtriumBar",
			-(aw - 1.2) / 2 + (aw - 1.2) * i / 6,
			6.8,
			0.09,
			0.08,
			3.2,
			0.06,
			{ color = rgb(214, 216, 214), material = METAL }
		)
	end
	for i = 0, 3 do
		Dress.box(
			front,
			"AtriumBar",
			0,
			5.2 + i * 3.2 / 3,
			0.09,
			aw - 1.2,
			0.08,
			0.06,
			{ color = rgb(214, 216, 214), material = METAL }
		)
	end
	-- 오레시피
	glazing(F, -2.7, 0.5, 2.5, 3, INK, rgb(44, 48, 50), true)
	board(F, -1.1, 3.55, 3.5, 1.15, rgb(240, 236, 232), {
		{ text = "◉", color = rgb(222, 74, 50), x = 0.14, y = 0.3, sx = 0.16, sy = 0.5 },
		{
			text = "오레시피",
			color = rgb(150, 34, 36),
			x = 0.68,
			y = 0.66,
			sx = 0.5,
			sy = 0.46,
			thick = 0.03,
		},
	})
	Dress.awning(F, -1.1, 2.86, 3.6, 0.9, 0.24, rgb(120, 60, 44))
	-- 정하한우
	glazing(F, -6.9, -3.3, 2.5, 3, rgb(130, 104, 74), rgb(60, 56, 52), true)
	Dress.sign(F, -4.3, 1.1, 0.26, 1.5, 0.9, rgb(236, 228, 214), {
		{
			text = "불고기 · 양념\n국거리 · 구이",
			color = rgb(130, 40, 40),
			sy = 0.6,
		},
	})
	board(
		F,
		-5.1,
		4.1,
		3.9,
		1.35,
		rgb(48, 46, 48),
		{ { text = "정하한우", color = rgb(222, 220, 214), sy = 0.6, thick = 0.02 } }
	)
	Dress.awning(F, -5.1, 3.2, 4.1, 1.1, 0.4, rgb(176, 36, 48))
	-- 판다하우스: 진열창과 색색 의자
	glazing(F, -13.0, -9.8, 2.5, 3, INK, rgb(56, 74, 72))
	glazing(F, -9.7, -7.5, 2.5, 2, INK, rgb(56, 74, 72), true)
	board(F, -10.3, 4.0, 5.2, 1.3, rgb(236, 240, 200), {
		{
			text = '<font color="#D8443C">P</font><font color="#5AA048">a</font><font color="#E0A030">n</font><font color="#D8443C">d</font><font color="#4878B8">a</font><font color="#5AA048">house</font>',
			color = rgb(90, 160, 72),
			x = 0.56,
			y = 0.42,
			sx = 0.7,
			sy = 0.56,
			thick = 0.02,
		},
		{
			text = "판다하우스 · 어린이 간식",
			color = rgb(190, 60, 60),
			y = 0.84,
			sy = 0.16,
		},
	})
	Dress.awning(F, -10.3, 3.15, 5.8, 1.1, 0.4, rgb(26, 100, 82))
	for i = 0, 3 do
		local c = if i == 0 or i == 3 then rgb(214, 214, 70) else rgb(232, 142, 56)
		Dress.box(F, "RoundChair", -9.6 + i * 0.6, 0.5, 0.65, 0.42, 0.06, 0.42, { color = c })
		Dress.box(F, "ChairBack", -9.6 + i * 0.6, 0.78, 0.48, 0.42, 0.42, 0.05, { color = c })
		Dress.box(
			F,
			"ChairLeg",
			-9.6 + i * 0.6,
			0.3,
			0.65,
			0.3,
			0.36,
			0.3,
			{ color = rgb(150, 154, 158), material = METAL }
		)
	end
	-- 과일 가게(동쪽 끝 칸)
	glazing(F, -20.6, -13.9, 2.45, 4, rgb(104, 58, 44), rgb(96, 84, 72), true)
	Dress.awning(F, (-h - 13.5) / 2, 2.95, 7.2, 1.1, 0.4, rgb(104, 58, 44))
	for i, t in { "참외", "토마토\n세일", "딸기" } do
		Dress.sign(
			F,
			-15.7 + i * 0.75,
			0.95,
			0.62,
			0.62,
			0.8,
			if i == 2 then rgb(236, 240, 226) else rgb(196, 222, 90),
			{ { text = t, color = rgb(40, 90, 50), sy = 0.6, thick = 0.02 } }
		)
	end
	for i = 0, 4 do
		Dress.box(
			F,
			"FruitCrate",
			-20.4 + i * 0.52,
			0.3,
			0.62,
			0.48,
			0.3,
			0.36,
			{ color = rgb(176, 140, 96), material = Enum.Material.WoodPlanks }
		)
		Dress.box(F, "Fruit", -20.4 + i * 0.52, 0.48, 0.62, 0.42, 0.12, 0.3, {
			color = ({
				rgb(240, 208, 60),
				rgb(208, 50, 44),
				rgb(226, 120, 50),
				rgb(206, 48, 60),
				rgb(240, 208, 60),
			})[i + 1],
		})
	end
	-- 2층 창과 유리에 붙인 글
	local function upper(u: number, w: number, n: number)
		Dress.window(
			F,
			u,
			5.95,
			w,
			1.35,
			{ frame = rgb(206, 208, 206), glass = navy, cols = n, w = 0.02 }
		)
		Dress.box(F, "BrickSill", u, 5.15, 0.05, w + 0.3, 0.14, 0.12, band)
	end
	upper(19.3, 3.0, 3)
	upper(13.7, 1.7, 2)
	upper(16.2, 1.7, 2)
	upper(8.7, 1.7, 2)
	upper(11.2, 1.7, 2)
	upper(-1.1, 2.4, 2)
	upper(-4.4, 2.2, 2)
	upper(-6.6, 1.2, 1)
	upper(-10.4, 4.2, 3)
	upper(-17.0, 5.0, 3)
	for _, s in
		{
			{ 8.3, "라\n이\n프", rgb(196, 60, 80) },
			{ 9.1, "렌\n탈", rgb(40, 60, 140) },
			{ 10.8, "여\n행", rgb(40, 120, 70) },
			{ 11.6, "건\n강", rgb(196, 60, 80) },
			{ 13.3, "혈\n관", rgb(196, 60, 80) },
			{ 14.1, "면\n역", rgb(40, 60, 140) },
			{ 15.8, "비\n만", rgb(196, 60, 80) },
			{ 16.6, "해\n독", rgb(40, 120, 70) },
		} :: { any }
	do
		Dress.sign(
			F,
			s[1],
			5.95,
			0.12,
			0.6,
			1.2,
			rgb(228, 232, 238),
			{ { text = s[2], color = s[3], sy = 0.84, thick = 0.02 } }
		)
	end
	for i = 0, 8 do
		Dress.window(B, -18 + i * 4.5, 5.7, 2.4, 1.3, { frame = rgb(206, 208, 206), glass = navy })
	end
	Dress.window(R, 0, 5.7, 2.4, 1.3, { frame = rgb(206, 208, 206), glass = navy })
	Dress.box(
		R,
		"SideGlass",
		1.8,
		1.3,
		0.16,
		4.0,
		2.2,
		0.03,
		{ color = rgb(120, 146, 150), reflect = 0.12 }
	)
end

return South
