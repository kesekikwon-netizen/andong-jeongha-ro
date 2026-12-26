--!strict
-- 강남1길 학교 남쪽 길의 건물들. 근거: data/observations/roadview_2026-12-16_pass1_shots
-- (카카오 로드뷰 2026년 3월, 01~07·19·21번 사진)을 보고 모양·색·간판 자리를 옮겼다.

local Dress = require(script.Parent.Dress)

local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local BLACK_FRAME = rgb(34, 36, 40)

local SchoolLane = {}

local function addressPlate(f: Dress.Face, u: number, text: string)
	Dress.sign(f, u, 2.0, 0.16, 0.34, 0.26, rgb(28, 74, 156), { { text = text, color = WHITE } })
end

-- 88-5 에젤 · 비바체 음악학원 (사진 19·03·04)
SchoolLane["강남1길 88-5"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local brick: Dress.Look = { color = rgb(222, 210, 192), family = "brick_beige" }
	local granite: Dress.Look = { color = rgb(118, 122, 126), family = "tile_large" }
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	Dress.mass(F, "Body", -h, h, 3.4, 10.2, 0, b.D, brick)
	-- 벽돌 사이에 섞인 색 벽돌
	local rng = Random.new(885)
	local tints = {
		rgb(172, 88, 72),
		rgb(150, 100, 86),
		rgb(138, 150, 140),
		rgb(196, 146, 118),
		rgb(164, 166, 164),
	}
	for _, set in { { F, 90 }, { L, 45 }, { R, 45 } } do
		local f, n = set[1] :: Dress.Face, set[2] :: number
		for _ = 1, n do
			Dress.box(
				f,
				"AccentBrick",
				rng:NextNumber(-f.width / 2 + 0.3, f.width / 2 - 0.3),
				3.75 + 0.075 * rng:NextInteger(0, 84),
				0.006,
				rng:NextNumber(0.24, 0.6),
				0.062,
				0.012,
				{ color = tints[rng:NextInteger(1, #tints)], family = "brick_beige" }
			)
		end
	end
	local door = b.doorU or 3.4
	-- 1층: 왼쪽(동)은 에젤 창, 오른쪽(서)은 비바체의 흰 유리문
	Dress.wall(F, "Granite", -h, h, 0, 3.4, 0.14, granite, {
		{ u0 = -4.2, u1 = -1.2, v0 = 0.35, v1 = 2.15 },
		{ u0 = 0.1, u1 = door + 0.95, v0 = 0.02, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Granite", -f.width / 2, f.width / 2, 0, 3.4, 0.12, granite)
	end
	for _, f in { F, L, R } do
		Dress.box(f, "GraniteLedge", 0, 3.42, 0.1, f.width + 0.36, 0.16, 0.36, granite)
	end
	Dress.box(F, "WindowGlass", -2.7, 1.25, 0.02, 3.0, 1.8, 0.04, {
		color = rgb(24, 40, 38),
		reflect = 0.15,
	})
	Dress.box(F, "GoldLattice", -2.7, 2.0, 0.06, 3.0, 0.3, 0.03, {
		color = rgb(196, 152, 48),
		material = Enum.Material.Metal,
	})
	for i = -5, 5 do
		Dress.box(
			F,
			"Lattice",
			-2.7 + i * 0.27,
			1.45,
			0.05,
			0.03,
			0.8,
			0.02,
			{ color = rgb(120, 96, 40) }
		)
	end
	Dress.box(F, "PlaqueFrame", -2.7, 2.82, 0.18, 1.72, 0.74, 0.08, { color = rgb(70, 74, 78) })
	Dress.sign(
		F,
		-2.7,
		2.82,
		0.22,
		1.5,
		0.54,
		rgb(46, 50, 56),
		{ { text = "에젤", color = WHITE } }
	)
	-- 비바체: 짙은 띠간판과 흰 필름 유리
	local mid = (0.1 + door + 0.95) / 2
	Dress.sign(F, mid, 2.88, 0.22, door + 1.1, 0.58, rgb(58, 62, 68), {
		{ text = "비바체", color = WHITE, x = 0.45, sx = 0.4, sy = 0.86, thick = 0.03 },
		{ text = "음악학원", color = WHITE, x = 0.82, sx = 0.26, sy = 0.6 },
	})
	local glassW = (door - 0.95 - 0.1) / 2
	for i = 0, 1 do
		local u = 0.1 + glassW * (i + 0.5)
		Dress.box(F, "FilmGlass", u, 1.2, 0.04, glassW - 0.06, 2.3, 0.04, {
			color = rgb(232, 236, 240),
			reflect = 0.06,
		})
		Dress.sign(F, u, 1.45, 0.075, glassW * 0.8, 1.1, nil, {
			{ text = if i == 0 then "♪" else "♬", color = rgb(60, 66, 78), y = 0.3, sy = 0.5 },
			{ text = "비바체 음악학원", color = rgb(90, 98, 112), y = 0.78, sy = 0.2 },
		})
		Dress.box(F, "FilmFrame", u + glassW / 2, 1.2, 0.06, 0.06, 2.36, 0.08, {
			color = rgb(206, 208, 210),
			material = Enum.Material.Metal,
		})
	end
	-- 2·3층 창
	local teal = rgb(42, 96, 116)
	Dress.window(F, -2.9, 5.25, 2.7, 1.75, { frame = BLACK_FRAME, glass = teal })
	Dress.window(F, -2.9, 8.55, 2.7, 1.75, { frame = BLACK_FRAME, glass = teal })
	Dress.window(F, 1.9, 5.05, 3.5, 1.25, { frame = BLACK_FRAME, glass = teal, cols = 3 })
	for _, u in { 0.7, 3.5 } do
		Dress.window(F, u, 8.4, 0.95, 1.55, { frame = BLACK_FRAME, glass = teal, cols = 1 })
		for i = 0, 5 do
			Dress.box(F, "BalconyRail", u, 7.7 + i * 0.12, 0.2, 1.1, 0.025, 0.025, {
				color = rgb(214, 216, 218),
				material = Enum.Material.Metal,
			})
		end
	end
	Dress.box(F, "PlaqueFrame", 1.9, 6.4, 0.06, 1.9, 0.82, 0.1, {
		color = rgb(84, 70, 40),
		material = Enum.Material.Wood,
	})
	Dress.sign(F, 1.9, 6.4, 0.1, 1.7, 0.64, rgb(48, 44, 34), {
		{ text = "美", color = rgb(226, 188, 60), x = 0.24, sx = 0.4 },
	})
	Dress.blade(F, h - 0.14, 5.5, 1.0, 3.3, rgb(238, 182, 58), {
		{ text = "비", color = rgb(74, 150, 200), y = 0.27, sy = 0.15, thick = 0.03 },
		{ text = "바", color = rgb(74, 150, 200), y = 0.41, sy = 0.15, thick = 0.03 },
		{ text = "체", color = rgb(232, 96, 150), y = 0.55, sy = 0.15, thick = 0.03 },
		{ text = "음악\n학원", color = rgb(70, 46, 22), y = 0.75, sy = 0.2 },
		{ text = "♪", color = rgb(40, 60, 96), y = 0.1, sy = 0.16 },
	})
	for i = 0, 6 do
		Dress.box(F, "PianoKey", h - 0.14, 3.93, 0.25 + i * 0.145, 0.18, 0.24, 0.11, {
			color = if i % 2 == 0 then WHITE else rgb(26, 26, 28),
		})
	end
	for _, f in { L, R } do
		for _, v in { 5.2, 8.5 } do
			for _, u in { -3.4, 0.4, 3.9 } do
				Dress.window(
					f,
					u,
					v,
					1.5,
					1.35,
					{ frame = rgb(232, 234, 234), glass = rgb(96, 124, 138) }
				)
			end
		end
	end
	for _, v in { 5.2, 8.5 } do
		for _, u in { -3, 0, 3 } do
			Dress.window(
				B,
				u,
				v,
				1.4,
				1.2,
				{ frame = rgb(232, 234, 234), glass = rgb(96, 124, 138) }
			)
		end
	end
	Dress.parapet(b, 10.2, 0.9, brick, rgb(190, 192, 192))
	Dress.mass(F, "RoofCap", -h + 0.2, h - 0.2, 10.2, 10.26, 0.2, b.D - 0.2, {
		color = rgb(96, 122, 104),
		family = "painted_concrete",
	})
	-- 옥상 앞쪽의 주황 차양
	local orange: Dress.Look = { color = rgb(236, 156, 48), material = Enum.Material.Metal }
	local sheet = Dress.box(F, "RoofShade", 0.6, 12.3, -1.0, 8.6, 0.06, 2.5, orange)
	sheet.CFrame *= CFrame.Angles(math.rad(12), 0, 0)
	for _, u in { -3.6, -0.8, 2.0, 4.8 } do
		Dress.box(F, "RoofShadePost", u, 11.65, 0, 0.08, 0.9, 0.08, orange)
	end
	addressPlate(F, -0.5, "88-5")
end

-- 88-7 안동강남교회: 앞 덩어리는 베이지 타일 + 모서리 유리 탑 + 노란 첨탑, 뒤는 크림색 (사진 01·02·03·19)
SchoolLane["강남1길 88-7"] = function(model: Model)
	local b = Dress.open(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local tile: Dress.Look = { color = rgb(204, 178, 152), family = "ceramic_tile" }
	local brown: Dress.Look = { color = rgb(104, 72, 58), family = "painted_concrete" }
	local cream: Dress.Look = { color = rgb(234, 222, 204), family = "stucco_cream" }
	local slate: Dress.Look = { color = rgb(66, 70, 76), family = "metal_panel" }
	local FRONT, TOP, REAR = 6.4, 12.4, 10.2
	Dress.mass(F, "Body", -h, h, 0, TOP, 0, FRONT, tile)
	Dress.mass(F, "BodyRear", -h + 0.3, h - 0.3, 0, REAR, FRONT, b.D, cream)
	Dress.mass(F, "RoofCap", -h - 0.12, h + 0.12, TOP, TOP + 0.35, -0.12, FRONT + 0.12, brown)
	Dress.mass(F, "RoofCap", -h + 0.2, h - 0.2, REAR, REAR + 0.3, FRONT, b.D + 0.1, brown)
	-- 서쪽 면(길에서 가장 잘 보이는 면). 왼쪽 끝 u=-d 가 길 모서리다.
	local cut = -d + FRONT
	for _, u in { -d + 3.55, cut - 0.18 } do
		Dress.box(R, "Pilaster", u, TOP / 2, 0.1, 0.34, TOP, 0.2, brown)
	end
	local teal = rgb(64, 146, 168)
	local bayV, bayH = 7.55, 7.9
	local function bay(f: Dress.Face, u: number, su: number)
		Dress.box(f, "GlassBay", u, bayV, 0.2, su, bayH, 0.4, brown)
		local cols = math.max(2, math.floor(su / 0.95 + 0.5))
		Dress.window(f, u, bayV, su - 0.4, bayH - 0.5, {
			frame = rgb(86, 60, 50),
			glass = teal,
			cols = cols,
			rows = 7,
			w = 0.4,
		})
	end
	bay(R, -d + 1.7, 3.4)
	bay(F, h - 1.3, 2.6)
	-- 모서리 탑 아래: 흰 철문과 갈색 틀
	Dress.box(R, "Lintel", -d + 1.7, 3.3, 0.14, 3.4, 0.28, 0.28, brown)
	Dress.box(R, "SteelDoor", -d + 1.25, 1.1, 0.03, 0.95, 2.1, 0.06, { color = rgb(222, 222, 218) })
	for i = 0, 5 do
		Dress.box(R, "DoorPattern", -d + 1.45, 0.45 + i * 0.28, 0.065, 0.42, 0.07, 0.01, {
			color = rgb(168, 166, 162),
		})
	end
	-- 현관
	local eu = (-d + 3.55 + cut - 0.18) / 2
	Dress.box(R, "EntranceStep", eu, 0.09, 0.6, 2.4, 0.18, 1.2, {
		color = rgb(150, 148, 144),
		family = "granite_panel",
	}, true)
	Dress.window(
		R,
		eu,
		1.42,
		1.9,
		2.4,
		{ frame = rgb(60, 44, 38), glass = rgb(26, 34, 38), cols = 2 }
	)
	Dress.box(R, "EntranceCanopy", eu, 2.95, 0.55, 2.4, 0.16, 1.1, brown)
	for _, v in { 5.2, 9.2 } do
		Dress.window(R, eu, v, 1.55, 2.5, {
			frame = rgb(96, 66, 54),
			glass = rgb(104, 142, 150),
			cols = 1,
			rows = 3,
		})
	end
	-- 뒤쪽 크림색 벽: 갈색 인방을 얹은 창 두 층과 분홍 돌 띠
	local rearR: Dress.Face = {
		cf = R.cf * CFrame.new(0, 0, -0.3 * 3.5714),
		width = R.width,
		parent = R.parent,
	}
	local rearL: Dress.Face = {
		cf = L.cf * CFrame.new(0, 0, -0.3 * 3.5714),
		width = L.width,
		parent = L.parent,
	}
	for _, set in { { rearR, 1 }, { rearL, -1 } } do
		local f, s = set[1] :: Dress.Face, set[2] :: number
		local mid = s * (cut + d) / 2
		Dress.box(f, "PinkBase", mid, 0.4, 0.04, d - cut, 0.8, 0.08, {
			color = rgb(214, 164, 142),
			family = "granite_panel",
		})
		for i = 0, 2 do
			local u = s * (cut + 1.3 + i * 2.45)
			for _, v in { 2.0, 5.2, 8.2 } do
				Dress.window(f, u, v, 1.15, 1.5, {
					frame = rgb(238, 240, 238),
					glass = rgb(92, 156, 150),
					cols = 1,
					rows = 2,
				})
				Dress.box(f, "Lintel", u, v + 0.9, 0.08, 1.6, 0.14, 0.16, {
					color = rgb(168, 136, 122),
					family = "painted_concrete",
				})
			end
		end
	end
	-- 앞면(북): 파란 세로 글자, 도로명판, 감시 카메라
	for i, ch in { "안", "동", "강", "남", "교", "회" } do
		Dress.sign(F, 0.7, 10.9 - (i - 1) * 1.12, 0.08, 1.0, 1.0, nil, {
			{ text = ch, color = rgb(58, 134, 196), thick = 0.05, sx = 1, sy = 1 },
		})
	end
	addressPlate(F, h - 0.5, "88-7")
	Dress.box(F, "CctvArm", h - 0.7, 3.25, 0.2, 0.05, 0.05, 0.4, { color = rgb(230, 230, 230) })
	Dress.box(F, "CctvBody", h - 0.7, 3.18, 0.42, 0.11, 0.11, 0.3, { color = rgb(236, 236, 236) })
	Dress.box(F, "StoneFoot", 0, 0.16, 0.08, b.W, 0.32, 0.16, {
		color = rgb(150, 140, 130),
		family = "slate_stone",
	})
	for _, v in { 3.9, 8.0 } do
		Dress.box(F, "TileJoint", -1.3, v, 0.01, b.W - 2.6, 0.05, 0.02, brown)
	end
	-- 동쪽 면: 짙은 패널과 세로 유리
	local em = d - FRONT / 2
	Dress.box(L, "SlatePanel", em, TOP / 2, 0.04, FRONT - 0.5, TOP - 0.2, 0.08, slate)
	Dress.window(L, em + 1.7, 7.4, 1.9, 8.2, {
		frame = rgb(56, 58, 62),
		glass = teal,
		cols = 2,
		rows = 7,
		w = 0.08,
	})
	for _, v in { 1.9, 5.2, 8.6 } do
		Dress.window(L, em - 1.2, v, 1.3, 1.5, {
			frame = rgb(196, 198, 200),
			glass = rgb(52, 62, 72),
			w = 0.08,
		})
	end
	for _, v in { 5.2, 8.2 } do
		for _, u in { -3.4, 0, 3.4 } do
			Dress.window(
				B,
				u,
				v,
				1.3,
				1.3,
				{ frame = rgb(238, 240, 238), glass = rgb(96, 124, 138) }
			)
		end
	end
	-- 첨탑과 십자가
	local yellow: Dress.Look = { color = rgb(240, 192, 44), material = Enum.Material.Metal }
	Dress.mass(F, "SpireBase", 0.4, 2.8, TOP + 0.35, TOP + 1.0, 1.6, 4.0, tile)
	local steps = 14
	for i = 0, steps - 1 do
		local s = 2.1 * (1 - i / steps) + 0.08
		local v = TOP + 1.0 + (i + 0.5) * 0.36
		Dress.box(F, "SpireCone", 1.6, v, -2.8, s, 0.37, s, yellow)
	end
	local cross: Dress.Look = { color = rgb(244, 240, 238), material = Enum.Material.Metal }
	local top = TOP + 1.0 + steps * 0.36
	Dress.box(F, "SpireCross", 1.6, top + 0.8, -2.8, 0.16, 1.7, 0.16, cross)
	Dress.box(F, "SpireCross", 1.6, top + 1.1, -2.8, 0.95, 0.16, 0.16, cross)
end

-- 88-13 하이수학 (사진 01·02)
SchoolLane["강남1길 88-13"] = function(model: Model)
	local b = Dress.open(model, { mirrorDoor = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local panel: Dress.Look = { color = rgb(206, 202, 210), family = "tile_large" }
	local dark: Dress.Look = { color = rgb(72, 74, 78), family = "metal_panel" }
	Dress.mass(F, "Body", -h, h, 3.4, 10.2, 0, b.D, panel)
	for _, f in { F, L, R } do
		for i = 1, 7 do
			Dress.box(f, "PanelJoint", 0, 3.4 + i * 0.85, 0.005, f.width, 0.03, 0.012, {
				color = rgb(150, 146, 154),
			})
		end
	end
	local door = b.doorU or -3.1
	local shop0 = door + 1.0
	Dress.wall(F, "DarkFront", -h, h, 0, 3.55, 0.16, dark, {
		{ u0 = door - 0.95, u1 = shop0 - 0.05, v0 = 0.02, v1 = 2.4 },
		{ u0 = shop0 + 0.1, u1 = h - 0.25, v0 = 0.3, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "DarkFront", -f.width / 2, f.width / 2, 0, 3.4, 0.12, dark)
	end
	-- 흰 필름 + 주황 아랫단의 큰 유리 두 장
	local gw = (h - 0.25 - shop0 - 0.1) / 2
	for i = 0, 1 do
		local u = shop0 + 0.1 + gw * (i + 0.5)
		Dress.box(F, "FilmTop", u, 1.82, 0.08, gw - 0.08, 1.16, 0.05, {
			color = rgb(240, 240, 242),
			reflect = 0.08,
		})
		Dress.box(F, "FilmBottom", u, 0.77, 0.08, gw - 0.08, 0.94, 0.05, {
			color = rgb(236, 164, 52),
			reflect = 0.08,
		})
		Dress.sign(F, u, 1.8, 0.12, gw * 0.62, 0.42, nil, {
			{ text = "하이수학", color = rgb(66, 68, 74) },
		})
		Dress.box(F, "FilmFrame", u - gw / 2, 1.35, 0.1, 0.08, 2.14, 0.1, {
			color = BLACK_FRAME,
			material = Enum.Material.Metal,
		})
	end
	Dress.sign(F, 1.1, 3.1, 0.2, 4.2, 0.98, nil, {
		{
			text = '<font color="rgb(244,190,60)">하</font>이<font color="rgb(244,190,60)">수</font>학',
			color = WHITE,
			thick = 0.05,
			stroke = rgb(40, 42, 46),
		},
	})
	Dress.box(F, "OrangeBox", -h + 1.0, 3.02, 0.24, 2.3, 0.5, 0.2, { color = rgb(234, 112, 72) })
	Dress.box(
		L,
		"OrangeBox",
		L.width / 2 - 1.0,
		3.02,
		0.2,
		2.2,
		0.5,
		0.2,
		{ color = rgb(234, 112, 72) }
	)
	-- 위층: 왼쪽 세로 유리 탑, 오른쪽 넓은 창
	local blue = rgb(74, 122, 150)
	Dress.window(
		F,
		-2.9,
		6.85,
		2.6,
		5.9,
		{ frame = rgb(64, 66, 72), glass = blue, cols = 2, rows = 6 }
	)
	for _, v in { 5.35, 8.55 } do
		Dress.window(F, 1.9, v, 4.4, 1.7, { frame = rgb(64, 66, 72), glass = blue, cols = 4 })
	end
	for _, f in { L, R } do
		for _, v in { 5.3, 8.5 } do
			for _, u in { -3.6, 0, 3.6 } do
				Dress.window(f, u, v, 1.7, 1.5, { frame = rgb(64, 66, 72), glass = blue })
			end
		end
	end
	for _, v in { 5.3, 8.5 } do
		for _, u in { -2.6, 2.6 } do
			Dress.window(
				B,
				u,
				v,
				1.6,
				1.3,
				{ frame = rgb(232, 234, 234), glass = rgb(96, 124, 138) }
			)
		end
	end
	Dress.parapet(b, 10.2, 0.8, panel, rgb(120, 122, 128))
	Dress.mass(F, "RoofCap", -h + 0.2, h - 0.2, 10.2, 10.26, 0.2, b.D - 0.2, {
		color = rgb(128, 130, 130),
		family = "painted_concrete",
	})
	-- 앞마당: 적갈색 보도블록과 크림색 테두리
	Dress.box(F, "ApronBorder", 0, 0.16, 1.35, b.W, 0.2, 2.6, {
		color = rgb(206, 190, 170),
		family = "paving_block",
	})
	Dress.box(F, "Apron", 0, 0.18, 1.35, b.W - 0.7, 0.2, 2.0, {
		color = rgb(134, 98, 88),
		family = "paving_block",
	})
	addressPlate(F, h - 0.13, "88-13")
end

-- 88-17 정상태권도 (사진 21): 짙은 화강석 상자가 1층 위로 튀어나오고 파란 대형 간판이 붙는다
SchoolLane["강남1길 88-17"] = function(model: Model)
	local b = Dress.open(model, { noRoofGear = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP, OUT = 9.4, 0.7
	local dark: Dress.Look = { color = rgb(74, 66, 62), family = "granite_panel", reflect = 0.08 }
	local brick: Dress.Look = { color = rgb(94, 56, 46), family = "brick_red" }
	Dress.mass(F, "Body", -h, h, 3.4, TOP, -OUT, b.D, dark)
	for i = 1, 3 do
		Dress.box(
			F,
			"PanelJoint",
			0,
			3.4 + i * 1.5,
			OUT + 0.005,
			b.W,
			0.025,
			0.012,
			{ color = rgb(40, 36, 34) }
		)
	end
	local door = b.doorU or 2
	Dress.wall(F, "BrickBase", -h, h, 0, 3.4, 0.12, brick, {
		{ u0 = -h + 0.3, u1 = h - 0.3, v0 = 0.02, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "BrickBase", -f.width / 2, f.width / 2, 0, 3.4, 0.1, brick)
	end
	local span = door - 0.95 - (-h + 0.3)
	Dress.box(F, "ShopGlass", -h + 0.3 + span / 2, 1.2, 0.05, span, 2.3, 0.04, {
		color = rgb(28, 32, 36),
		reflect = 0.16,
	})
	for i = 0, 3 do
		Dress.box(F, "Mullion", -h + 0.3 + span * i / 3, 1.2, 0.08, 0.06, 2.36, 0.08, {
			color = rgb(176, 178, 180),
			material = Enum.Material.Metal,
		})
	end
	Dress.box(F, "Mullion", -h + 0.3 + span / 2, 1.85, 0.08, span, 0.06, 0.08, {
		color = rgb(176, 178, 180),
		material = Enum.Material.Metal,
	})
	-- 파란 대형 간판
	Dress.sign(F, -0.35, 6.6, OUT + 0.08, 4.7, 4.5, rgb(32, 84, 172), {
		{
			text = "정상\n태권도",
			color = rgb(214, 44, 56),
			stroke = WHITE,
			thick = 0.05,
			y = 0.42,
			sy = 0.66,
		},
		{ text = "정상태권도", color = WHITE, y = 0.88, sy = 0.12 },
	})
	for i, ch in { "경", "희", "대", "석", "사" } do
		Dress.sign(F, h - 0.42, 8.7 - (i - 1) * 0.98, OUT + 0.06, 0.8, 0.9, nil, {
			{ text = ch, color = WHITE, thick = 0.04, sx = 1, sy = 1 },
		})
	end
	Dress.sign(F, h - 1.1, 3.72, OUT + 0.08, 1.8, 0.5, rgb(40, 66, 120), {
		{ text = "정상태권도", color = rgb(250, 214, 80) },
	})
	-- 앞 데크와 난간
	local wood: Dress.Look = { color = rgb(112, 82, 60), material = Enum.Material.WoodPlanks }
	local dw = door - 0.95 + h
	Dress.box(F, "Deck", -h + dw / 2, 0.1, 0.9, dw, 0.2, 1.5, wood, true)
	for _, v in { 0.62, 1.05 } do
		Dress.box(F, "DeckRail", -h + dw / 2, v, 1.6, dw, 0.07, 0.07, wood)
	end
	for i = 0, 3 do
		Dress.box(F, "DeckPost", -h + dw * i / 3, 0.6, 1.6, 0.09, 1.0, 0.09, wood)
	end
	for _, f in { L, R, B } do
		for _, u in { -1.6, 1.6 } do
			Dress.window(f, u, 6.6, 1.3, 1.2, { frame = BLACK_FRAME, glass = rgb(60, 76, 88) })
		end
	end
	Dress.parapet(b, TOP, 0.6, dark, rgb(60, 56, 54))
	Dress.mass(F, "RoofCap", -h, h, TOP, TOP + 0.06, -OUT, b.D, {
		color = rgb(110, 110, 110),
		family = "painted_concrete",
	})
	addressPlate(F, h - 0.15, "88-17")
end

-- 88-3 명성미술 (사진 05·07): 검은 화강석 1층, 남색 큰 차양, 흰 커튼. 앞면 = 동(큰길), 오른쪽 면 = 북(학교 길)
SchoolLane["강남1길 88-3"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local pink: Dress.Look = { color = rgb(168, 158, 156), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(66, 56, 50), family = "granite_panel" }
	local grey: Dress.Look = { color = rgb(186, 184, 180), family = "granite_panel" }
	Dress.mass(F, "Body", -h, h, 3.4, 10.2, 0, b.D, pink)
	local door = b.doorU or 3.4
	local alu = rgb(222, 224, 224)
	Dress.wall(F, "DarkGranite", -h, h, 0, 3.4, 0.14, dark, {
		{ u0 = -h + 1.1, u1 = -1.75, v0 = 0.45, v1 = 2.6 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = 1.2, u1 = 2.8, v0 = 0.6, v1 = 2.4 },
		{ u0 = 3.5, u1 = h - 0.45, v0 = 0.1, v1 = 2.4 },
	})
	local r0, r1 = -d + 1.0, d - 1.0
	Dress.wall(R, "DarkGranite", -d, d, 0, 3.4, 0.14, dark)
	for _, f in { L, B } do
		Dress.wall(f, "DarkGranite", -f.width / 2, f.width / 2, 0, 3.4, 0.12, dark)
	end
	-- 밝은 돌 띠
	for _, v in { 1.0, 1.95 } do
		for _, u in { 3.15, h - 0.25 } do
			Dress.box(F, "StoneBand", u, v, 0.15, 0.55, 0.18, 0.04, grey)
		end
		for _, u in { -d + 0.5, -0.1, d - 0.5 } do
			Dress.box(R, "StoneBand", u, v, 0.15, 1.0, 0.18, 0.04, grey)
		end
	end
	local function curtain(f: Dress.Face, u0: number, u1: number, w: number)
		local n = math.max(1, math.floor((u1 - u0) / 1.5 + 0.5))
		local s = (u1 - u0) / n
		for i = 0, n - 1 do
			local u = u0 + s * (i + 0.5)
			Dress.box(f, "Frame", u, 1.3, w, s, 2.2, 0.06, {
				color = alu,
				material = Enum.Material.Metal,
			})
			Dress.box(f, "CurtainGlass", u, 1.68, w + 0.03, s - 0.12, 1.3, 0.03, {
				color = rgb(206, 208, 206),
				reflect = 0.12,
			})
			for k = 1, 6 do
				Dress.box(
					f,
					"CurtainFold",
					u - s / 2 + s * k / 7,
					1.68,
					w + 0.048,
					0.03,
					1.28,
					0.008,
					{
						color = rgb(178, 182, 182),
					}
				)
			end
			Dress.box(f, "WhiteFilm", u, 0.62, w + 0.03, s - 0.12, 0.72, 0.03, { color = WHITE })
		end
	end
	curtain(F, 3.5, h - 0.45, 0.05)
	-- 큰길 쪽(네이버 거리뷰 2026-04-10 1P6kfO7W7K·XlbOlouBqH): maru 화분 창, 올리브색 차양의 옷가게
	Dress.pane(F, (-h + 1.1 - 1.75) / 2, 1.52, -1.75 + h - 1.1, 2.15, rgb(70, 84, 84), 0.45)
	for k = 0, 3 do
		Dress.box(
			F,
			"MaruMullion",
			-h + 1.1 + (-1.75 + h - 1.1) * k / 3,
			1.52,
			0.1,
			0.06,
			2.2,
			0.07,
			{ color = rgb(120, 128, 126), material = Enum.Material.Metal }
		)
	end
	Dress.box(
		F,
		"GreenSill",
		(-h - 0.65) / 2,
		0.3,
		0.3,
		h - 0.8,
		0.3,
		0.45,
		{ color = rgb(48, 78, 56), family = "painted_concrete" }
	)
	for k = 0, 5 do
		Dress.box(F, "WindowPlant", -h + 1.3 + k * 0.5, 0.62, 0.32, 0.3, 0.34, 0.26, {
			color = if k % 2 == 0 then rgb(74, 124, 66) else rgb(120, 156, 84),
			material = Enum.Material.LeafyGrass,
		})
	end
	Dress.sign(
		F,
		(-h - 0.65) / 2 - 0.2,
		3.0,
		0.18,
		2.0,
		0.6,
		nil,
		{ { text = "maru", color = rgb(104, 214, 196), sx = 1, sy = 1, thick = 0.03 } }
	)
	Dress.awning(F, -0.1, 3.0, 2.9, 0.8, 0.5, rgb(92, 104, 66))
	for k, c in { rgb(150, 160, 176), rgb(108, 84, 160) } do
		Dress.box(
			F,
			"Dress",
			door + 1.0,
			2.2 - k * 0.55,
			0.22,
			0.42,
			0.6,
			0.08,
			{ color = c, material = Enum.Material.Fabric }
		)
	end
	Dress.pane(F, 2.0, 1.5, 1.6, 1.8, rgb(120, 122, 116), 0.4)
	for k, c in { rgb(222, 130, 150), rgb(236, 230, 210), rgb(120, 160, 110), rgb(200, 60, 60) } do
		Dress.box(F, "Goods", 1.1 + k * 0.36, 0.85, -0.08, 0.28, 0.34, 0.1, { color = c })
	end
	Dress.sign(
		F,
		3.15,
		1.45,
		0.2,
		0.5,
		0.7,
		rgb(92, 78, 168),
		{ { text = "공연\n안내", color = WHITE, sy = 0.6 } }
	)
	Dress.sign(
		F,
		3.15,
		2.2,
		0.2,
		0.55,
		0.36,
		rgb(240, 160, 40),
		{ { text = "임대문의", color = rgb(28, 30, 34), sy = 0.5 } }
	)
	curtain(R, r0, -0.7, 0.15)
	curtain(R, 0.5, r1, 0.15)
	-- 모서리를 감싸는 남색 차양
	local navy = rgb(30, 52, 104)
	Dress.awning(F, h - 1.35, 3.35, 2.9, 1.15, 0.75, navy)
	Dress.awning(R, -d + 2.4, 3.35, 4.8, 1.15, 0.75, navy)
	for _, set in { { F, h - 1.35 }, { R, -d + 2.4 } } do
		local f, u = set[1] :: Dress.Face, set[2] :: number
		local s = Dress.sign(f, u, 3.02, 0.66, 2.5, 0.6, nil, {
			{ text = "명성미술", color = WHITE, thick = 0.03 },
		})
		s.CFrame *= CFrame.Angles(-math.atan2(1.15, 0.75), 0, 0)
	end
	Dress.blade(F, 2.9, 4.6, 0.95, 2.3, rgb(240, 240, 238), {
		{ text = "명성\n미술", color = rgb(30, 32, 38), y = 0.26, sy = 0.44, thick = 0.03 },
		{ text = "교습소", color = rgb(30, 32, 38), y = 0.6, sy = 0.18 },
		{ text = "유아동미술전문", color = rgb(60, 62, 70), y = 0.82, sy = 0.14 },
	})
	for _, f in { F, L, R, B } do
		local half = f.width / 2
		for _, v in { 5.3, 8.55 } do
			for _, k in { -0.62, 0, 0.62 } do
				Dress.window(f, half * k, v, 1.7, 1.45, {
					frame = rgb(44, 48, 52),
					glass = rgb(92, 122, 138),
					sill = rgb(56, 54, 56),
				})
			end
		end
	end
	Dress.sign(
		R,
		3.6,
		3.75,
		0.05,
		1.5,
		0.42,
		rgb(52, 54, 60),
		{ { text = "오페라빌", color = WHITE } }
	)
	-- 북쪽 모서리: 분홍·회색 돌판을 엇갈려 붙인 벽
	for k = 0, 12 do
		for c = 0, 3 do
			if (k + c) % 2 == 0 then
				Dress.box(
					R,
					"RoseStone",
					-d + 0.55 + c * 1.05,
					3.75 + k * 0.5,
					0.015,
					1.05,
					0.5,
					0.03,
					{ color = rgb(156, 112, 106), family = "granite_panel" }
				)
			end
		end
	end
	Dress.parapet(b, 10.2, 0.9, pink, rgb(170, 164, 160))
	Dress.mass(F, "RoofCap", -h + 0.2, h - 0.2, 10.2, 10.26, 0.2, b.D - 0.2, {
		color = rgb(96, 122, 104),
		family = "painted_concrete",
	})
	addressPlate(R, -d + 0.4, "88-3")
end

-- 강남7길 1 미래엔 영어 · 채야쌤 수학 (사진 05·06): 앞면 = 남(강남7길), 왼쪽 면 = 서(강남1길)
SchoolLane["강남7길 1"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local tile: Dress.Look = { color = rgb(196, 184, 180), family = "tile_large" }
	Dress.mass(F, "Body", -h, h, 3.4, 10.2, 0, b.D, tile)
	local door = b.doorU or 3.6
	local lo, hi = math.min(door - 0.95, -h + 0.25), h - 0.6
	Dress.wall(F, "TileBase", -h, h, 0, 3.4, 0.14, tile, {
		{ u0 = lo, u1 = hi, v0 = 0.02, v1 = 2.4 },
	})
	Dress.wall(L, "TileBase", -d, d, 0, 3.4, 0.14, tile)
	for _, f in { R, B } do
		Dress.wall(f, "TileBase", -f.width / 2, f.width / 2, 0, 3.4, 0.12, tile)
	end
	-- 검은 틀 통유리
	local function glassRun(f: Dress.Face, u0: number, u1: number, w: number)
		local n = math.max(1, math.floor((u1 - u0) / 1.35 + 0.5))
		local s = (u1 - u0) / n
		for i = 0, n - 1 do
			local u = u0 + s * (i + 0.5)
			local g = Dress.box(f, "ShopGlass", u, 1.22, w, s - 0.08, 2.3, 0.04, {
				color = rgb(96, 128, 122),
				reflect = 0.14,
			})
			g.Transparency = if w < 0.1 then 0.35 else 0
			Dress.box(f, "Mullion", u - s / 2, 1.22, w + 0.03, 0.08, 2.38, 0.1, {
				color = BLACK_FRAME,
				material = Enum.Material.Metal,
			})
		end
		Dress.box(f, "Mullion", (u0 + u1) / 2, 2.42, w + 0.03, u1 - u0 + 0.08, 0.1, 0.1, {
			color = BLACK_FRAME,
			material = Enum.Material.Metal,
		})
	end
	if door > 0 then
		glassRun(F, lo, door - 0.95, 0.04)
		glassRun(F, door + 0.95, hi, 0.04)
	else
		glassRun(F, door + 0.95, hi, 0.04)
	end
	glassRun(L, -1.4, d - 0.15, 0.16)
	Dress.window(L, -3.4, 1.6, 1.5, 1.3, { frame = BLACK_FRAME, w = 0.14 })
	local green = rgb(112, 160, 62)
	for _, set in { { F, -h + 3.4 }, { L, 1.6 } } do
		local f, u = set[1] :: Dress.Face, set[2] :: number
		Dress.sign(
			f,
			u,
			2.95,
			0.2,
			3.9,
			0.42,
			green,
			{ { text = "채야쌤 수학", color = rgb(248, 248, 226) } }
		)
	end
	-- 2층 띠창 위의 낱글자 판: 미 래 (파랑 둘) 엔 영 어
	local cells = { "미", "래", "", "", "엔", "영", "어" }
	local function ribbon(f: Dress.Face, from: number, to: number, boards: number)
		local n = math.max(3, math.floor((to - from) / 1.05 + 0.5))
		local s = (to - from) / n
		Dress.window(f, (from + to) / 2, 5.35, to - from, 1.5, { frame = BLACK_FRAME, cols = n })
		for i, ch in cells do
			local u = boards + (i - 0.5) * 0.98
			local blue = ch == ""
			Dress.sign(f, u, 5.35, 0.16, 0.9, 1.4, if blue then rgb(44, 74, 166) else WHITE, {
				{
					text = if blue then "초·중·고\n영어" else ch,
					color = if blue then WHITE else rgb(34, 38, 56),
					sy = if blue then 0.5 else 0.62,
				},
			})
		end
		return s
	end
	ribbon(L, -d + 0.8, d - 0.35, d - 0.45 - 7 * 0.98)
	ribbon(F, -h + 0.35, h - 0.8, -h + 0.45)
	Dress.sign(L, 1.3, 6.95, 0.12, 5.4, 0.95, rgb(238, 240, 244), {
		{ text = "미래엔", color = rgb(40, 78, 168), x = 0.36, sx = 0.4 },
		{ text = "영어", color = rgb(96, 166, 70), x = 0.74, sx = 0.26 },
	})
	for _, f in { F, L, R, B } do
		local half = f.width / 2
		for _, k in { -0.62, 0, 0.62 } do
			Dress.window(f, half * k, 8.7, 1.9, 1.3, { frame = BLACK_FRAME })
			if f == R or f == B then
				Dress.window(f, half * k, 5.3, 1.7, 1.3, { frame = BLACK_FRAME })
			end
		end
	end
	Dress.blade(F, h - 0.5, 5.4, 0.8, 2.6, rgb(244, 242, 238), {
		{ text = "채야쌤", color = rgb(200, 52, 48), y = 0.22, sy = 0.2 },
		{ text = "수\n학", color = rgb(34, 38, 56), y = 0.62, sy = 0.5 },
	})
	Dress.parapet(b, 10.2, 0.8, tile, rgb(120, 118, 118))
	Dress.mass(F, "RoofCap", -h + 0.2, h - 0.2, 10.2, 10.26, 0.2, b.D - 0.2, {
		color = rgb(128, 130, 130),
		family = "painted_concrete",
	})
	addressPlate(F, h - 0.25, "1")
end

return SchoolLane
