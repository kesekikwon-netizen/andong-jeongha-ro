--!strict
-- 강남7길에서 강남6길로 올라가는 안쪽 골목의 건물(7-5·7-6·7-7·7-8·7-10).
-- 근거: 네이버 거리뷰 2026-04-10 (7WKAS2TJxs·WK0amjwTQV·8VVr024Twg·_a4KugCZC_). 전화번호는 옮기지 않는다.

local Dress = require(script.Parent.Dress)

local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks

local Lane = {}

local function grid(f: Dress.Face, v0: number, v1: number, dv: number, du: number, color: Color3)
	for v = v0, v1, dv do
		Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.018, 0.012, { color = color })
	end
	for u = -f.width / 2 + du, f.width / 2 - 0.2, du do
		Dress.box(f, "Joint", u, (v0 + v1) / 2, 0.004, 0.018, v1 - v0, 0.012, { color = color })
	end
end

-- 7-5 비너스헤어샵 · 수오서당: 밝은 화강석 2층
Lane["강남7길 7-5"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -4.4 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local stone: Dress.Look = { color = rgb(178, 172, 176), family = "granite_panel" }
	local frame, glass = WHITE, rgb(128, 178, 184)
	local door = b.doorU or -4.4
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	local mid = -0.35 -- 두 가게 사이 기둥
	Dress.wall(F, "Stone", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = mid - 0.25, v0 = 0.02, v1 = 2.65 },
		{ u0 = mid + 0.25, u1 = mid + 1.45, v0 = 0.05, v1 = 2.6 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end
	for _, f in { F, L, R, B } do
		grid(f, 3.5, TOP - 0.1, 0.8, 1.3, rgb(132, 126, 130))
	end
	-- 미용실: 아래가 뿌연 유리, 싸인볼, 붉은 간판
	local g0, g1 = door + 0.95, mid - 0.25
	Dress.box(
		F,
		"DoorFrost",
		door,
		2.55,
		0.05,
		1.9,
		0.2,
		0.05,
		{ color = rgb(196, 200, 202), material = METAL }
	)
	Dress.pane(F, (g0 + g1) / 2, 1.35, g1 - g0, 2.6, rgb(86, 96, 100), 0.45)
	Dress.pane(F, (g0 + g1) / 2, 0.85, g1 - g0 - 0.05, 1.3, rgb(190, 204, 206), 0.25)
	for _, u in { g0, (g0 + g1) / 2, g1 } do
		Dress.box(
			F,
			"ShopMullion",
			u,
			1.35,
			0.1,
			0.06,
			2.6,
			0.07,
			{ color = rgb(196, 200, 202), material = METAL }
		)
	end
	local su, sw = -3.2, 4.7
	Dress.box(F, "SignCase", su, 3.75, 0.24, sw + 0.16, 1.46, 0.24, { color = rgb(176, 32, 54) })
	Dress.sign(F, su, 3.75, 0.38, sw, 1.3, rgb(190, 34, 58), {
		{
			text = "비너스헤어샵",
			color = WHITE,
			x = 0.73,
			sx = 0.46,
			sy = 0.44,
			thick = 0.02,
		},
	})
	Dress.sign(F, su - sw * 0.27, 3.75, 0.4, sw * 0.44, 1.3, rgb(240, 238, 246), {
		{ text = "美容室", color = INK, y = 0.36, sy = 0.36, thick = 0.02 },
		{ text = "TOTAL HAIR SALON", color = rgb(60, 60, 66), y = 0.74, sy = 0.18 },
	})
	local pole = -h + 0.12
	for i = 0, 5 do
		local c = if i % 3 == 0
			then rgb(210, 46, 60)
			elseif i % 3 == 1 then WHITE
			else rgb(60, 70, 160)
		local ring =
			Dress.box(F, "BarberPole", pole, 3.35 + i * 0.17, 0.36, 0.17, 0.3, 0.3, { color = c })
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	for _, v in { 3.2, 4.4 } do
		Dress.box(
			F,
			"PoleCap",
			pole,
			v,
			0.36,
			0.34,
			0.12,
			0.34,
			{ color = rgb(210, 170, 60), material = METAL }
		)
	end
	-- 수오서당: 흰 벽과 창, 검은 차양, 나무 난간 데크
	Dress.box(
		F,
		"StudyDoor",
		mid + 0.85,
		1.3,
		0.07,
		1.15,
		2.5,
		0.05,
		{ color = rgb(24, 40, 40), reflect = 0.1 }
	)
	Dress.box(
		F,
		"StudyHandle",
		mid + 1.22,
		1.3,
		0.12,
		0.05,
		0.8,
		0.05,
		{ color = rgb(206, 130, 60), material = METAL }
	)
	Dress.sign(
		F,
		mid + 0.75,
		1.5,
		0.11,
		0.5,
		0.5,
		rgb(230, 232, 230),
		{ { text = "수오\n서당", color = INK, sy = 0.8 } }
	)
	Dress.box(
		F,
		"WhiteFront",
		(mid + 1.55 + h - 0.3) / 2,
		1.4,
		0.18,
		h - 0.3 - mid - 1.55,
		2.7,
		0.08,
		{ color = rgb(236, 238, 242) }
	)
	Dress.window(
		F,
		(mid + 1.55 + h - 0.3) / 2,
		1.6,
		h - 1.4 - mid - 1.55,
		1.7,
		{ frame = rgb(214, 218, 222), glass = rgb(168, 182, 186), w = 0.2 }
	)
	Dress.sign(
		F,
		(mid + 1.55 + h - 0.3) / 2,
		1.85,
		0.34,
		1.1,
		0.34,
		nil,
		{ { text = "수오서당", color = rgb(96, 104, 110), sy = 0.9 } }
	)
	Dress.box(
		F,
		"BlackCanopy",
		(mid + h) / 2 + 0.1,
		3.0,
		0.45,
		h - mid + 0.1,
		0.42,
		0.7,
		{ color = rgb(30, 31, 36), material = Enum.Material.Fabric }
	)
	Dress.sign(
		F,
		h - 0.8,
		3.0,
		0.81,
		0.9,
		0.2,
		WHITE,
		{ { text = "한문교습소", color = INK, sy = 0.8 } }
	)
	Dress.sign(F, 2.0, 4.0, 0.16, 1.9, 1.05, rgb(248, 246, 240), {
		{ text = "수오서당", color = rgb(120, 60, 44), y = 0.36, sy = 0.44, thick = 0.02 },
		{ text = "한문교습소", color = rgb(70, 72, 76), y = 0.76, sy = 0.24 },
	})
	local rail: Dress.Look = { color = rgb(104, 68, 44), material = WOOD }
	local r0, r1 = mid + 1.5, h
	Dress.box(
		F,
		"StudyDeck",
		(r0 + r1) / 2,
		0.1,
		0.65,
		r1 - r0,
		0.2,
		1.1,
		{ color = rgb(44, 44, 48), material = WOOD },
		true
	)
	Dress.box(F, "DeckRail", (r0 + r1) / 2, 1.0, 1.15, r1 - r0, 0.08, 0.1, rail, true)
	for u = r0, r1 + 0.01, (r1 - r0) / 11 do
		Dress.box(F, "RailBar", u, 0.6, 1.15, 0.06, 0.8, 0.06, rail)
	end
	Dress.box(F, "WhitePot", h - 0.35, 0.65, 0.75, 0.35, 0.9, 0.35, { color = WHITE })
	Dress.box(
		F,
		"PotShrub",
		h - 0.35,
		1.6,
		0.75,
		0.8,
		1.0,
		0.8,
		{ color = rgb(120, 158, 74), material = Enum.Material.LeafyGrass }
	)
	-- 2층 창과 돌 창대
	Dress.window(
		F,
		-2.6,
		5.5,
		3.2,
		1.5,
		{ frame = frame, glass = glass, cols = 3, sill = rgb(150, 144, 146) }
	)
	Dress.window(
		F,
		2.4,
		5.6,
		2.6,
		1.4,
		{ frame = frame, glass = glass, cols = 3, sill = rgb(150, 144, 146) }
	)
	for _, f in { L, R, B } do
		for _, u in { -3.6, 0, 3.6 } do
			Dress.window(f, u, 5.5, 1.5, 1.2, { frame = frame, glass = glass })
		end
	end
	-- 남쪽 마당 입구의 은빛 덩굴무늬 대문
	local silver: Dress.Look = { color = rgb(176, 180, 190), material = METAL }
	local q0, q1 = -h - 2.15, -h - 0.15
	for _, u in { q0, q1 } do
		Dress.box(
			F,
			"GatePost",
			u,
			0.65,
			-0.3,
			0.2,
			1.3,
			0.2,
			{ color = INK, material = METAL },
			true
		)
	end
	for _, v in { 0.2, 0.62, 1.0 } do
		Dress.box(F, "GateBar", (q0 + q1) / 2, v, -0.3, q1 - q0, 0.04, 0.04, silver)
	end
	for i = 0, 7 do
		local ring =
			Dress.box(F, "GateScroll", q0 + 0.22 + i * 0.22, 0.6, -0.3, 0.03, 0.75, 0.03, silver)
		ring.CFrame *= CFrame.Angles(0, 0, if i % 2 == 0 then 0.35 else -0.35)
	end
	Dress.parapet(b, TOP, 0.35, stone, rgb(96, 98, 104))
	Dress.plate(F, -h + 0.2, "7-5")
end

-- 7-6 강남세탁소: 상아색 회벽 2층, 진녹색 차양
Lane["강남7길 7-6"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 1.85 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.8
	local ivory: Dress.Look = { color = rgb(232, 224, 204), family = "painted_concrete" }
	local green = rgb(26, 70, 62)
	local door = b.doorU or 1.85
	local w0, w1 = -h + 1.75, door - 1.45
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, ivory)
	Dress.wall(F, "Ivory", -h, h, 0, 3.4, 0.14, ivory, {
		{ u0 = w0, u1 = w1, v0 = 0.25, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Ivory", -f.width / 2, f.width / 2, 0, 3.4, 0.12, ivory)
	end
	-- 가게를 두른 턱과 가운데 벽기둥
	Dress.box(F, "Ledge", (w0 + door + 1.1) / 2, 3.2, 0.3, door + 1.1 - w0 + 0.2, 0.3, 0.5, ivory)
	Dress.box(F, "Pier", door - 1.2, 1.55, 0.34, 0.36, 3.1, 0.55, ivory, true)
	-- 세탁소 유리와 파란 붙임
	Dress.pane(F, (w0 + w1) / 2, 1.35, w1 - w0, 2.2, rgb(40, 46, 52), 0.35)
	for _, u in { w0, (w0 + w1) / 2, w1 } do
		Dress.box(
			F,
			"ShopMullion",
			u,
			1.35,
			0.1,
			0.06,
			2.2,
			0.07,
			{ color = rgb(130, 134, 138), material = METAL }
		)
	end
	local film = rgb(34, 78, 186)
	local function laundry(u: number, sw: number, text: string, color: Color3)
		Dress.sign(F, u, 0.85, 0.12, sw, 1.1, film, {
			{ text = text, color = color, y = 0.24, sy = 0.32, thick = 0.03, stroke = WHITE },
			{
				text = "●   ·  ●    ○  ·   ●",
				color = rgb(120, 190, 240),
				y = 0.6,
				sy = 0.2,
			},
			{ text = "세탁 · 다림질 · 수선", color = WHITE, y = 0.86, sy = 0.14 },
		})
	end
	local half = (w1 - w0) / 2
	laundry(w0 + half / 2, half - 0.08, "강남세탁소", rgb(206, 40, 48))
	laundry(w1 - half / 2, half - 0.08, "강남세탁소", rgb(20, 40, 120))
	Dress.awning(F, (w0 + w1) / 2, 2.95, w1 - w0 + 0.2, 0.75, 0.32, green)
	Dress.awning(F, door, 2.95, 2.1, 0.75, 0.32, green)
	-- 왼쪽 화분대와 남천, 우편함, 초록 쪽문
	Dress.box(F, "Planter", -h + 0.85, 0.42, 0.5, 1.7, 0.84, 0.8, ivory, true)
	for i = 0, 4 do
		Dress.box(
			F,
			"Nandina",
			-h + 0.3 + i * 0.28,
			1.25 + (i % 2) * 0.25,
			0.5 + (i % 3 - 1) * 0.12,
			0.42,
			0.9 + (i % 3) * 0.3,
			0.42,
			{
				color = if i % 2 == 0 then rgb(128, 62, 48) else rgb(92, 112, 58),
				material = Enum.Material.LeafyGrass,
			}
		)
	end
	Dress.box(F, "RedMailbox", -h + 0.12, 1.4, 0.95, 0.24, 0.36, 0.14, { color = rgb(204, 40, 44) })
	Dress.box(
		F,
		"GreenGate",
		-h - 0.55,
		0.95,
		-0.1,
		0.95,
		1.9,
		0.06,
		{ color = rgb(24, 84, 60), material = METAL },
		true
	)
	-- 2층: 튀어나온 발코니, 세로 글자, 돌출 간판
	Dress.box(F, "BalconyBox", -h + 1.05, 4.15, 0.55, 2.1, 1.3, 1.1, ivory)
	Dress.window(F, -h + 1.05, 5.6, 1.6, 1.3, { frame = WHITE, glass = rgb(104, 160, 158) })
	for i, t in { "강", "남", "세", "탁" } do
		Dress.sign(
			F,
			-0.95,
			6.55 - i * 0.62,
			0.08,
			0.56,
			0.56,
			nil,
			{ { text = t, color = rgb(76, 104, 108), sx = 1, sy = 1, thick = 0.04 } }
		)
	end
	local lip: Dress.Look = { color = rgb(206, 200, 188), family = "painted_concrete" }
	for _, w in { { 0.35, 4.9, 0.7, 0.8 }, { h - 0.95, 4.95, 0.5, 1.4 } } do
		Dress.box(F, "WindowLip", w[1], w[2], 0.06, w[3] + 0.44, w[4] + 0.44, 0.14, lip)
		Dress.window(F, w[1], w[2], w[3], w[4], {
			frame = WHITE,
			glass = rgb(104, 140, 140),
			w = 0.12,
			cols = if w[3] > 0.6 then 2 else 1,
		})
	end
	Dress.blade(
		F,
		h - 0.15,
		4.9,
		0.7,
		2.3,
		rgb(166, 36, 44),
		{ { text = "강\n남\n세\n탁\n소", color = WHITE, sy = 0.9, sx = 0.6, thick = 0.02 } }
	)
	for _, f in { L, R, B } do
		for _, u in { -3.6, 0.6, 4.0 } do
			if math.abs(u) < f.width / 2 - 0.8 then
				Dress.window(f, u, 5.2, 1.3, 1.1, { frame = WHITE, glass = rgb(104, 140, 140) })
			end
		end
	end
	Dress.gable(L, "Gable", TOP, b.D, 1.5, 0.2, ivory)
	Dress.gable(R, "Gable", TOP, b.D, 1.5, 0.2, ivory)
	Dress.pitched(L, b.D, b.W, TOP, 1.5, 0.45, { color = rgb(44, 58, 84), material = METAL }, 1.2)
	Dress.plate(F, h - 0.5, "7-6")
end

-- 7-7 무지개빌: 붉은 화강석 3층, 검은 돌 1층(BELLAMI NAIL · momo)
Lane["강남7길 7-7"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -3.3 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local rose: Dress.Look = { color = rgb(158, 126, 116), family = "granite_panel" }
	local black: Dress.Look = { color = rgb(28, 29, 33), family = "tile_dark", reflect = 0.08 }
	local gold: Dress.Look = { color = rgb(184, 146, 66), material = METAL }
	local trim = rgb(48, 54, 56)
	local door = b.doorU or -3.3
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, rose)
	local a0, a1, c0, c1 = door + 1.05, -0.75, -0.1, 3.75
	Dress.wall(F, "Black", -h, h, 0, 3.4, 0.16, black, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = a0, u1 = a1, v0 = 0.1, v1 = 2.45 },
		{ u0 = c0, u1 = c1, v0 = 0.1, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Black", -f.width / 2, f.width / 2, 0, 3.4, 0.12, black)
	end
	for _, f in { F, L, R } do
		grid(f, 3.7, TOP - 0.1, 0.8, 1.3, rgb(116, 90, 82))
		Dress.box(
			f,
			"TealSlab",
			0,
			3.42,
			0.3,
			f.width + 0.6,
			0.24,
			0.7,
			{ color = rgb(92, 126, 122), family = "painted_concrete" }
		)
	end
	for _, r in { { a0, a1, 1 }, { c0, c1, 3 } } do
		Dress.pane(F, (r[1] + r[2]) / 2, 1.28, r[2] - r[1], 2.35, rgb(150, 142, 118), 0.4)
		for i = 0, r[3] do
			Dress.box(
				F,
				"GoldMullion",
				r[1] + (r[2] - r[1]) * i / r[3],
				1.28,
				0.11,
				0.09,
				2.4,
				0.1,
				gold
			)
		end
		Dress.box(F, "GoldMullion", (r[1] + r[2]) / 2, 2.44, 0.11, r[2] - r[1], 0.08, 0.1, gold)
	end
	Dress.sign(
		F,
		(a0 + a1) / 2,
		0.7,
		0.14,
		1.0,
		0.44,
		nil,
		{ { text = "BELLAMI\nNAIL", color = WHITE, sy = 0.95, thick = 0.02 } }
	)
	Dress.sign(
		F,
		c0 + 0.65,
		1.0,
		0.14,
		0.95,
		0.4,
		nil,
		{ { text = "momo\nBEAUTY", color = WHITE, sy = 0.9 } }
	)
	Dress.sign(F, c0 + 1.95, 1.2, 0.14, 1.0, 1.9, rgb(232, 232, 220), {
		{ text = "momo", color = rgb(120, 104, 60), y = 0.16, sy = 0.16 },
		{
			text = "피부 관리\n속눈썹\n반영구",
			color = rgb(110, 106, 96),
			y = 0.56,
			sy = 0.4,
		},
	})
	Dress.sign(F, c0 + 3.2, 1.3, 0.14, 0.95, 2.0, rgb(236, 232, 228), {
		{ text = "프리미엄 리뉴얼", color = rgb(60, 60, 60), y = 0.08, sy = 0.08 },
		{
			text = "MENU\n\nFACIAL\nLASH\nBROW\nWAXING",
			color = rgb(150, 120, 90),
			y = 0.55,
			sy = 0.6,
		},
	})
	Dress.sign(F, -0.42, 2.85, 0.2, 1.2, 0.5, rgb(54, 52, 50), {
		{ text = "무지개빌", color = rgb(222, 216, 200), y = 0.4, sy = 0.5 },
		{ text = "안동시 강남7길 7-7", color = rgb(180, 176, 164), y = 0.82, sy = 0.2 },
	})
	-- 노란 등 간판(양 끝이 둥글다)
	local lit: Dress.Look = { color = rgb(246, 186, 70), material = Enum.Material.SmoothPlastic }
	Dress.box(F, "MomoLight", 1.95, 2.92, 0.3, 1.4, 0.6, 0.2, lit)
	for _, s in { -0.7, 0.7 } do
		local cap = Dress.box(F, "MomoLight", 1.95 + s, 2.92, 0.3, 0.2, 0.6, 0.6, lit)
		cap.Shape = Enum.PartType.Cylinder
		cap.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	Dress.sign(F, 1.95, 2.92, 0.42, 1.3, 0.5, nil, {
		{ text = "momo", color = rgb(70, 40, 20), y = 0.42, sy = 0.72, thick = 0.02 },
		{ text = "BEAUTY", color = rgb(70, 40, 20), y = 0.88, sy = 0.2 },
	})
	Dress.blade(
		F,
		4.5,
		2.6,
		0.55,
		0.6,
		rgb(222, 230, 232),
		{ { text = "momo", color = rgb(60, 70, 74), sy = 0.4 } }
	)
	-- 위층 창: 검은 덮개돌, 가운데 은빛 꽃무늬 난간
	local function hood(f: Dress.Face, u: number, v: number, sw: number)
		Dress.window(f, u, v, sw, 1.4, { frame = trim, glass = rgb(108, 168, 164) })
		Dress.box(
			f,
			"HoodStone",
			u,
			v + 0.85,
			0.1,
			sw + 0.5,
			0.18,
			0.2,
			{ color = trim, family = "granite_panel" }
		)
	end
	local silver: Dress.Look = { color = rgb(206, 212, 210), material = METAL }
	for _, v in { 5.6, 8.7 } do
		hood(F, -3.9, v, 1.6)
		hood(F, 0, v, 2.3)
		hood(F, 3.3, v, 1.9)
		for _, dv in { -1.0, -0.62, -0.1 } do
			Dress.box(F, "GrilleBar", 0, v + dv, 0.42, 2.6, 0.05, 0.05, silver)
		end
		for i = 0, 8 do
			for _, s in { -1, 1 } do
				local bar = Dress.box(
					F,
					"GrilleScroll",
					-1.2 + i * 0.3,
					v - 0.36,
					0.42,
					0.03,
					0.62,
					0.03,
					silver
				)
				bar.CFrame *= CFrame.Angles(0, 0, s * 0.45)
			end
		end
		for _, s in { -1.3, 1.3 } do
			Dress.box(F, "GrilleSide", s, v - 0.55, 0.22, 0.05, 0.95, 0.4, silver)
		end
		for _, f in { L, R, B } do
			hood(f, -3.6, v, 1.3)
			hood(f, 0.4, v, 1.3)
			hood(f, 3.9, v, 1.3)
		end
	end
	for _, f in { L, R } do
		Dress.box(
			f,
			"PinkPipe",
			0,
			4.15,
			0.08,
			f.width - 0.6,
			0.05,
			0.05,
			{ color = rgb(196, 142, 146), material = METAL }
		)
	end
	Dress.box(
		R,
		"FarBay",
		-R.width / 2 + 1.4,
		6.6,
		0.3,
		2.0,
		5.6,
		0.6,
		{ color = rgb(120, 122, 128), family = "granite_panel" }
	)
	Dress.box(
		R,
		"BayGlass",
		-R.width / 2 + 1.4,
		6.6,
		0.62,
		1.4,
		4.8,
		0.05,
		{ color = rgb(60, 84, 96), reflect = 0.2 }
	)
	Dress.parapet(b, TOP, 0.4, rose, rgb(60, 62, 66))
	Dress.plate(F, h - 0.35, "7-7")
end

-- 7-8 아이파크: 필로티 주차장 위 3층 빌라
Lane["강남7길 7-8"] = function(model: Model)
	local b = Dress.open(model, { everything = true, pilotiFacing = Vector3.new(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local grey: Dress.Look = { color = rgb(158, 154, 160), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(52, 46, 46), family = "tile_dark" }
	local ochre: Dress.Look = { color = rgb(158, 126, 78) }
	local gold: Dress.Look = { color = rgb(196, 156, 74), material = METAL }
	local blue = rgb(40, 104, 178)
	local trim = rgb(44, 44, 50)
	Dress.mass(F, "Body", -h, h, 2.95, TOP, 0, b.D, grey)
	for _, f in { F, L, R, B } do
		Dress.box(f, "DarkFascia", 0, 3.35, 0.12, f.width + 0.5, 0.8, 0.26, dark)
		Dress.box(f, "FasciaTop", 0, 3.84, 0.2, f.width + 0.8, 0.18, 0.44, dark)
		grid(f, 4.2, TOP - 0.1, 0.75, 1.3, rgb(116, 112, 118))
	end
	-- 주차장: 초록 바닥과 흰 줄, 황토 줄이 든 기둥, 노랑·검정 보호대
	Dress.box(
		F,
		"GreenFloor",
		0,
		0.03,
		-b.D / 2 + 0.9,
		b.W + 0.2,
		0.05,
		b.D + 1.8,
		{ color = rgb(48, 128, 104), family = "painted_concrete" },
		true
	)
	for i = 0, 4 do
		Dress.box(
			F,
			"BayLine",
			-h + 0.4 + i * (b.W - 0.8) / 4,
			0.065,
			-1.6,
			0.1,
			0.02,
			4.8,
			{ color = rgb(222, 224, 218) }
		)
	end
	Dress.box(F, "BayLine", 0, 0.065, -4.0, b.W - 0.8, 0.02, 0.1, { color = rgb(222, 224, 218) })
	for _, w in { -0.35, -b.D * 0.5, -b.D + 0.35 } do
		for _, u in { -h + 0.35, -0.35, h - 0.35 } do
			Dress.box(F, "Pillar", u, 1.5, w, 0.62, 3.0, 0.62, dark, true)
			for _, v in { 1.05, 1.75, 2.45 } do
				Dress.box(F, "PillarStripe", u, v, w, 0.64, 0.16, 0.64, ochre)
			end
			if w > -1 then
				for i = 0, 3 do
					Dress.box(
						F,
						"PillarGuard",
						u,
						0.2 + i * 0.2,
						w + 0.02,
						0.68,
						0.2,
						0.68,
						{ color = if i % 2 == 0 then INK else rgb(240, 196, 40) }
					)
				end
			end
		end
	end
	local backW = -6.0
	Dress.box(F, "BackWall", 0, 1.5, backW, b.W, 3.0, 0.2, dark, true)
	Dress.box(F, "WallStripe", 0, 1.75, backW + 0.11, b.W, 0.14, 0.02, ochre)
	Dress.box(
		F,
		"GoldDoor",
		-2.2,
		1.25,
		backW + 0.13,
		1.7,
		2.3,
		0.05,
		{ color = rgb(40, 44, 46), reflect = 0.14 }
	)
	for _, u in { -3.05, -2.2, -1.35 } do
		Dress.box(F, "GoldFrame", u, 1.25, backW + 0.17, 0.08, 2.35, 0.06, gold)
	end
	Dress.box(F, "GoldFrame", -2.2, 2.42, backW + 0.17, 1.8, 0.08, 0.06, gold)
	Dress.sign(
		F,
		-3.8,
		1.6,
		backW + 0.16,
		0.9,
		0.7,
		rgb(222, 224, 224),
		{ { text = "주차 안내\n입주민 전용", color = rgb(60, 64, 70), sy = 0.7 } }
	)
	Dress.window(
		F,
		2.4,
		2.1,
		1.3,
		0.8,
		{ frame = WHITE, glass = rgb(70, 80, 84), cols = 4, w = backW + 0.1 }
	)
	for _, u in { -1.6, 1.6, 3.6 } do
		Dress.box(
			F,
			"CeilingLamp",
			u,
			2.92,
			-2.6,
			0.9,
			0.05,
			0.14,
			{ color = rgb(255, 246, 224), material = Enum.Material.Neon }
		)
	end
	Dress.sign(
		F,
		0.1,
		3.35,
		0.27,
		1.5,
		0.36,
		rgb(40, 36, 36),
		{ { text = "아이파크", color = rgb(220, 222, 226), sy = 0.8, thick = 0.02 } }
	)
	for _, u in { -2.6, 2.2 } do
		Dress.box(
			F,
			"WallLamp",
			u,
			3.45,
			0.36,
			0.16,
			0.28,
			0.16,
			{ color = rgb(92, 104, 116), material = METAL }
		)
	end
	-- 왼쪽 모서리의 푸른 유리 계단실
	Dress.box(F, "CornerGlass", -h + 0.25, 7.2, 0.1, 1.1, 6.4, 0.9, { color = blue, reflect = 0.3 })
	Dress.box(
		L,
		"CornerGlass",
		L.width / 2 - 0.9,
		7.2,
		0.14,
		1.8,
		6.4,
		0.1,
		{ color = blue, reflect = 0.3 }
	)
	for v = 4.0, 10.4, 1.6 do
		Dress.box(F, "GoldBand", -h + 0.25, v, 0.1, 1.24, 0.12, 1.04, gold)
		Dress.box(L, "GoldBand", L.width / 2 - 0.9, v, 0.16, 1.9, 0.12, 0.14, gold)
	end
	-- 가운데 좁은 창과 오른쪽 검은 세로살
	Dress.box(F, "StripFrame", -0.5, 7.2, 0.04, 1.15, 6.2, 0.1, { color = trim })
	Dress.box(F, "StripGlass", -0.5, 7.2, 0.1, 0.62, 5.8, 0.03, { color = blue, reflect = 0.3 })
	for _, u in { -0.84, -0.16 } do
		Dress.box(F, "GoldFrame", u, 7.2, 0.12, 0.07, 5.8, 0.06, gold)
	end
	for v = 4.4, 10, 1.4 do
		Dress.box(F, "GoldFrame", -0.5, v, 0.12, 0.7, 0.07, 0.06, gold)
	end
	for i = 0, 3 do
		Dress.box(F, "SlatBand", h - 0.85 + i * 0.2, 7.2, 0.05, 0.1, 6.2, 0.1, { color = trim })
	end
	-- 창: 흰 틀, 검은 덮개돌과 창대, 쐐기돌
	local function capped(f: Dress.Face, u: number, v: number, sw: number)
		Dress.window(f, u, v, sw, 1.15, { frame = WHITE, glass = rgb(74, 128, 180) })
		Dress.box(
			f,
			"HoodStone",
			u,
			v + 0.72,
			0.08,
			sw + 0.5,
			0.15,
			0.18,
			{ color = trim, family = "granite_panel" }
		)
		Dress.box(
			f,
			"SillStone",
			u,
			v - 0.72,
			0.08,
			sw + 0.3,
			0.13,
			0.18,
			{ color = trim, family = "granite_panel" }
		)
		Dress.box(
			f,
			"Keystone",
			u,
			v + 0.93,
			0.08,
			0.24,
			0.28,
			0.16,
			{ color = trim, family = "granite_panel" }
		)
	end
	for _, v in { 5.4, 8.5 } do
		capped(F, -2.85, v, 1.7)
		capped(F, 2.15, v, 1.7)
		for _, u in { -4.0, 0, 3.4 } do
			capped(R, u, v, 1.4)
			capped(B, u, v, 1.4)
		end
		capped(L, -3.4, v, 1.4)
		capped(L, 0.8, v, 1.4)
		-- 북쪽 벽의 노랑·파랑 무늬판
		for i = 0, 8 do
			Dress.box(
				L,
				"ColourTile",
				-5.2 + (i % 5) * 0.66 + (i // 5) * 2.4,
				v - 1.3 + (i * 3 % 4) * 0.36,
				0.02,
				0.62,
				0.34,
				0.03,
				{ color = if i % 2 == 0 then rgb(206, 192, 92) else rgb(108, 152, 172) }
			)
		end
	end
	local tiles: Dress.Look = { color = rgb(104, 46, 44), family = "roof_tile" }
	Dress.gable(L, "Gable", TOP, b.D, 1.7, 0.2, grey)
	Dress.gable(R, "Gable", TOP, b.D, 1.7, 0.2, grey)
	Dress.pitched(L, b.D, b.W, TOP, 1.7, 0.55, tiles, 1.2)
	Dress.sign(
		F,
		-0.35,
		1.45,
		0.0,
		0.3,
		0.3,
		rgb(28, 58, 164),
		{ { text = "7-8", color = WHITE, sy = 0.7 } }
	)
end

-- 7-10 호연: 검은 골강판 단층 공방
Lane["강남7길 7-10"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.1
	local iron: Dress.Look = { color = rgb(48, 50, 56), material = METAL }
	local steel: Dress.Look = { color = rgb(96, 128, 152), material = METAL }
	local door = b.doorU or -2.2
	local g1 = h - 0.55
	Dress.wall(F, "Iron", -h, h, 0, 3.4, 0.14, iron, {
		{ u0 = -h + 0.2, u1 = door - 1.0, v0 = 0.1, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = door + 1.0, u1 = g1, v0 = 0.1, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Iron", -f.width / 2, f.width / 2, 0, 3.4, 0.12, iron)
	end
	Dress.mass(F, "RoofBox", -h, h, 3.4, TOP, 0, b.D, iron)
	for _, f in { F, L, R } do
		for u = -f.width / 2 + 0.15, f.width / 2 - 0.05, 0.3 do
			Dress.box(f, "SeamRib", u, (2.75 + TOP) / 2, 0.15, 0.07, TOP - 2.75, 0.07, iron)
		end
	end
	for _, r in { { -h + 0.2, door - 1.0, 1 }, { door + 1.0, g1, 5 } } do
		if r[2] - r[1] > 0.3 then
			Dress.pane(F, (r[1] + r[2]) / 2, 1.28, r[2] - r[1], 2.35, rgb(60, 78, 84), 0.45)
			for i = 0, r[3] do
				Dress.box(
					F,
					"SteelFrame",
					r[1] + (r[2] - r[1]) * i / r[3],
					1.28,
					0.1,
					0.08,
					2.4,
					0.09,
					steel
				)
			end
			Dress.box(F, "SteelFrame", (r[1] + r[2]) / 2, 2.0, 0.1, r[2] - r[1], 0.06, 0.08, steel)
		end
	end
	Dress.box(
		F,
		"Gutter",
		0,
		2.62,
		0.4,
		b.W,
		0.12,
		0.6,
		{ color = rgb(84, 86, 92), material = METAL }
	)
	Dress.box(F, "SignPlate", -h + 1.9, 3.35, 0.22, 2.6, 0.12, 0.06, { color = INK })
	Dress.sign(
		F,
		-h + 1.9,
		3.5,
		0.26,
		1.9,
		0.75,
		nil,
		{ { text = "호 연", color = rgb(214, 214, 212), sx = 1, sy = 1, thick = 0.02 } }
	)
	-- 나무 데크, 항아리와 화분, 허드레 통
	Dress.box(
		F,
		"Deck",
		-h + 1.4,
		0.06,
		0.75,
		2.6,
		0.1,
		1.2,
		{ color = rgb(98, 58, 46), material = WOOD },
		true
	)
	for i = 0, 2 do
		local jar = Dress.box(
			F,
			"Jar",
			door + 1.4 + i * 0.6,
			0.3,
			0.6,
			0.55,
			0.46,
			0.46,
			{ color = rgb(58, 40, 32), reflect = 0.08 }
		)
		jar.Shape = Enum.PartType.Ball
		Dress.box(
			F,
			"PotShrub",
			door + 1.4 + i * 0.6,
			0.62,
			0.6,
			0.32,
			0.4,
			0.32,
			{ color = rgb(84, 120, 66), material = Enum.Material.LeafyGrass }
		)
	end
	for i = 0, 3 do
		local tub = Dress.box(
			R,
			"BlueTub",
			-R.width / 2 + 0.4 + (i % 2) * 0.55,
			0.28,
			0.5 + (i // 2) * 0.55,
			0.5,
			0.42,
			0.42,
			{ color = rgb(44, 96, 168) }
		)
		tub.Shape = Enum.PartType.Cylinder
		tub.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	Dress.plate(F, h - 0.28, "7-10")
end

return Lane
