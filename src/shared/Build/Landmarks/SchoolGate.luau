--!strict
-- 강남1길 학교 정문 맞은편 건물들(강남1길 69·75·77·81·83).
-- 근거: 네이버 거리뷰(2026-12-26 열람) DyGVLZoE4i·zGy9evfvuW·6je_Y4hRJM·wumDEtUx12·DinCYGB6·sDS3Ow·8GdGWgbvT7.
-- 화면을 보며 모양·색·간판 자리를 옮겼다. 전화번호와 상표 그림은 넣지 않는다.

local Dress = require(script.Parent.Dress)

local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(36, 38, 42)
local CLEAR = Enum.Material.Glass

local SchoolGate = {}

local plate, pane = Dress.plate, Dress.pane

-- 69 강남미래의원 · 정하 우리약국
SchoolGate["강남1길 69"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local TOP = 10.6
	local concrete: Dress.Look = { color = rgb(186, 182, 176), family = "painted_concrete" }
	local steel: Dress.Look = { color = rgb(158, 162, 166), material = Enum.Material.Metal }
	local dark: Dress.Look = { color = rgb(44, 48, 52), material = Enum.Material.Metal }
	local green = rgb(38, 62, 62)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, concrete)
	local door = b.doorU or -4.2
	local split = door + 1.25 -- 골판 벽과 콘크리트 벽의 경계
	Dress.wall(F, "Concrete", -h, h, 0, 3.4, 0.14, concrete, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Concrete", -f.width / 2, f.width / 2, 0, 3.4, 0.12, concrete)
	end
	-- 콘크리트 판의 가로 줄눈
	for _, v in { 1.7, 4.9, 6.6, 7.7, 9.6 } do
		Dress.box(
			F,
			"Joint",
			(split + h) / 2,
			v,
			0.005,
			h - split,
			0.03,
			0.02,
			{ color = rgb(140, 136, 132) }
		)
		for _, f in { L, R } do
			Dress.box(
				f,
				"Joint",
				0,
				v,
				if v < 3.4 then 0.125 else 0.005,
				f.width,
				0.03,
				0.02,
				{ color = rgb(140, 136, 132) }
			)
		end
	end
	-- 왼쪽: 은색 골판 벽, 검은 유리문, 세로로 긴 창
	Dress.box(
		F,
		"MetalSkin",
		(-h + split) / 2,
		(2.55 + TOP) / 2,
		0.1,
		split + h,
		TOP - 2.55,
		0.2,
		steel
	)
	local skin: Dress.Face =
		{ cf = F.cf * CFrame.new(0, 0, 0.2 * 3.5714), width = F.width, parent = F.parent }
	Dress.ribs(skin, -h, split, 2.6, TOP, 0.25, steel)
	Dress.box(
		F,
		"MetalPost",
		split + 0.12,
		TOP / 2,
		0.16,
		0.26,
		TOP,
		0.32,
		{ color = rgb(190, 196, 204), material = Enum.Material.Metal }
	)
	Dress.box(
		F,
		"MetalPost",
		-h + 0.1,
		TOP / 2,
		0.16,
		0.22,
		TOP,
		0.32,
		{ color = rgb(190, 196, 204), material = Enum.Material.Metal }
	)
	Dress.window(
		skin,
		door + 0.45,
		7.3,
		0.36,
		5.6,
		{ frame = INK, glass = green, cols = 1, rows = 4 }
	)
	for _, v in { 4.4, 8.2 } do
		Dress.window(skin, door - 0.75, v, 0.5, 0.5, { frame = INK, glass = green, cols = 1 })
	end
	for _, s in { -1.08, 1.08 } do
		Dress.box(F, "DoorCheek", door + s, 1.25, 0.12, 0.26, 2.5, 0.24, dark)
	end
	-- 갈색 가로 루버(2·3층)
	local louver: Dress.Look = { color = rgb(66, 54, 48), material = Enum.Material.Metal }
	local lu = split + 0.95
	Dress.box(F, "LouverBack", lu, 7.7, 0.02, 1.3, TOP - 4.95, 0.04, { color = rgb(40, 36, 34) })
	for i = 0, 25 do
		Dress.box(F, "Louver", lu, 5.05 + i * 0.215, 0.1, 1.3, 0.1, 0.12, louver)
	end
	-- 띠창
	local cornerU = h - 2.7
	local wu0 = lu + 0.8
	for _, v in { 5.65, 8.75 } do
		Dress.window(F, (wu0 + cornerU) / 2 - 0.05, v, cornerU - wu0 - 0.2, 1.05, {
			frame = INK,
			glass = green,
			cols = 4,
			rows = 2,
		})
	end
	-- 남색 간판: 가는 금빛 가로줄
	local s0, s1 = split + 0.3, cornerU + 0.1
	local su = s1 - s0
	Dress.box(F, "SignBoard", (s0 + s1) / 2, 4.15, 0.16, su, 1.1, 0.24, { color = rgb(26, 32, 62) })
	for i = -2, 2 do
		Dress.box(
			F,
			"SignLine",
			(s0 + s1) / 2,
			4.15 + i * 0.22,
			0.285,
			su,
			0.02,
			0.02,
			{ color = rgb(120, 112, 84) }
		)
	end
	Dress.sign(F, (s0 + s1) / 2, 4.15, 0.31, su, 1.0, nil, {
		{
			text = "강남미래의원",
			color = rgb(222, 200, 142),
			x = 0.75,
			sx = 0.46,
			sy = 0.62,
			thick = 0.02,
		},
		{
			text = "진료과목: 소아과·이비인후과·내과·피부과",
			color = rgb(206, 190, 142),
			x = 0.26,
			sx = 0.44,
			sy = 0.26,
		},
	})
	-- 의원 현관: 화단, 검은 차양과 유리문, 초록 유리 진열창
	local ent = split + 1.95
	Dress.box(
		F,
		"ClinicDoor",
		ent,
		1.35,
		0.16,
		1.7,
		2.3,
		0.06,
		{ color = rgb(20, 28, 30), reflect = 0.15 }
	)
	Dress.box(F, "DoorSplit", ent, 1.35, 0.2, 0.05, 2.3, 0.04, dark)
	Dress.sign(F, ent, 1.75, 0.2, 1.5, 0.3, nil, {
		{
			text = "강남미래의원     강남미래의원",
			color = rgb(210, 214, 210),
			sy = 0.6,
		},
	})
	Dress.box(F, "ClinicCanopy", ent, 2.75, 0.6, 2.0, 0.12, 1.1, dark)
	for _, s in { -0.95, 0.95 } do
		Dress.box(F, "CanopyPost", ent + s, 1.35, 1.08, 0.06, 2.7, 0.06, dark)
	end
	local gw0, gw1 = ent + 1.15, cornerU - 0.15
	Dress.window(
		F,
		(gw0 + gw1) / 2,
		1.6,
		gw1 - gw0,
		2.2,
		{ frame = INK, glass = rgb(54, 96, 88), cols = 4, w = 0.14 }
	)
	for i, t in { "소아과", "이비인후과", "내과", "피부과" } do
		local pw = (gw1 - gw0) / 4
		Dress.sign(
			F,
			gw0 + pw * (i - 0.5),
			1.35,
			0.27,
			pw * 0.86,
			0.26,
			nil,
			{ { text = t, color = WHITE, sy = 0.7 } }
		)
	end
	Dress.box(F, "Planter", split + 0.55, 0.3, 0.45, 0.8, 0.6, 0.62, concrete, true)
	Dress.box(
		F,
		"PlanterShrub",
		split + 0.55,
		0.75,
		0.45,
		0.6,
		0.4,
		0.44,
		{ color = rgb(84, 112, 58), material = Enum.Material.Grass }
	)
	-- 세로 간판
	Dress.blade(F, -h + 0.1, 5.3, 1.15, 4.3, rgb(28, 36, 84), {
		{
			text = "강\n남\n미\n래\n의\n원",
			color = rgb(232, 214, 150),
			y = 0.56,
			sy = 0.76,
			sx = 0.6,
			thick = 0.02,
		},
		{ text = "✚", color = rgb(88, 190, 190), y = 0.09, sy = 0.12 },
	})
	Dress.blade(F, -h + 0.1, 8.7, 1.15, 2.2, rgb(224, 184, 62), {
		{
			text = "약\n국",
			color = WHITE,
			sy = 0.8,
			sx = 0.7,
			stroke = rgb(70, 90, 150),
			thick = 0.03,
		},
	})
	-- 모퉁이: 골판 덩어리가 튀어나온 2·3층, 그 아래 노란 약국 간판이 모서리를 감싼다
	local boxH = TOP - 5.0
	Dress.box(F, "CornerSkin", h - 1.2, 5.0 + boxH / 2, 0.3, 2.9, boxH, 0.6, steel, true)
	Dress.box(R, "CornerSkin", -d + 1.2, 5.0 + boxH / 2, 0.15, 2.4, boxH, 0.3, steel, true)
	local cf: Dress.Face =
		{ cf = F.cf * CFrame.new(0, 0, 0.6 * 3.5714), width = F.width, parent = F.parent }
	local cr: Dress.Face =
		{ cf = R.cf * CFrame.new(0, 0, 0.3 * 3.5714), width = R.width, parent = R.parent }
	Dress.ribs(cf, h - 2.65, h + 0.25, 5.0, TOP, 0.25, steel)
	Dress.ribs(cr, -d - 0.6, -d + 2.4, 5.0, TOP, 0.25, steel)
	Dress.window(
		cr,
		-d + 0.95,
		7.7,
		2.2,
		1.3,
		{ frame = INK, glass = green, cols = 3, rows = 2, w = 0.05 }
	)
	local yellow = rgb(226, 186, 66)
	Dress.sign(F, h - 1.3, 3.95, 0.2, 2.5, 0.85, yellow, {
		{
			text = "정\n하",
			color = WHITE,
			x = 0.1,
			sx = 0.14,
			sy = 0.86,
			stroke = rgb(214, 104, 44),
			thick = 0.03,
		},
		{
			text = "우리약국",
			color = WHITE,
			x = 0.58,
			sx = 0.74,
			sy = 0.76,
			stroke = rgb(76, 92, 140),
			thick = 0.035,
		},
	})
	Dress.sign(R, -d + 2.6, 3.95, 0.2, 5.0, 0.85, rgb(236, 238, 240), {
		{ text = "정하", color = rgb(60, 140, 200), x = 0.16, sx = 0.2, sy = 0.7 },
		{
			text = "우리약국",
			color = rgb(84, 104, 150),
			x = 0.6,
			sx = 0.6,
			sy = 0.76,
			thick = 0.03,
		},
	})
	-- 약국 문: 빨간 "약" 글자
	Dress.box(
		F,
		"PharmacyDoor",
		h - 1.15,
		1.3,
		0.16,
		1.7,
		2.4,
		0.06,
		{ color = rgb(28, 40, 44), reflect = 0.12 }
	)
	for _, s in { -0.42, 0.42 } do
		Dress.sign(F, h - 1.15 + s, 1.75, 0.2, 0.7, 0.8, nil, {
			{ text = "약", color = rgb(222, 46, 62), stroke = WHITE, thick = 0.03 },
		})
	end
	Dress.box(F, "PharmacyCanopy", h - 1.15, 2.75, 0.5, 2.0, 0.1, 0.9, dark)
	for i = 0, 3 do
		Dress.window(R, -d + 1.1 + i * 1.35, 1.7, 1.1, 2.0, {
			frame = rgb(40, 66, 150),
			glass = rgb(112, 140, 150),
			cols = 1,
			w = 0.12,
		})
	end
	for _, v in { 5.7, 8.8 } do
		for _, u in { -d + 4.4, -d + 7.4, -d + 10.4 } do
			Dress.window(R, u, v, 2.0, 1.05, { frame = INK, glass = green, cols = 3, rows = 2 })
			Dress.window(L, -u, v, 1.2, 1.1, { frame = INK, glass = green })
			Dress.window(B, u, v, 1.2, 1.1, { frame = INK, glass = green })
		end
	end
	Dress.parapet(b, TOP, 0.7, concrete, rgb(150, 152, 154))
	Dress.mass(
		F,
		"RoofCap",
		-h + 0.2,
		h - 0.2,
		TOP,
		TOP + 0.05,
		0.2,
		b.D - 0.2,
		{ color = rgb(98, 122, 104), family = "painted_concrete" }
	)
	-- 인도의 노란 "약" 입간판
	for _, s in { -1, 1 } do
		local leaf = Dress.box(
			F,
			"AStand",
			h - 2.9,
			0.5,
			1.25 + s * 0.16,
			0.6,
			1.0,
			0.04,
			{ color = rgb(238, 196, 30) }
		)
		leaf.CFrame *= CFrame.Angles(-s * 0.3, 0, 0)
		if s == 1 then
			local paper = Dress.sign(
				F,
				h - 2.9,
				0.54,
				1.44,
				0.46,
				0.66,
				WHITE,
				{ { text = "약", color = rgb(222, 46, 62), thick = 0.02 } }
			)
			paper.CFrame *= CFrame.Angles(-0.3, 0, 0)
		end
	end
	plate(F, ent + 1.05, "69")
end

-- 75 다이클로 · 지앤미 에스테틱: 모서리를 깎은 화강석 3층, 남쪽 1층은 주차 자리
SchoolGate["강남1길 75"] = function(model: Model)
	local b = Dress.open(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local TOP, CUT = 9.2, 2.7
	local stone: Dress.Look = { color = rgb(164, 150, 148), family = "granite_panel" }
	local red: Dress.Look = { color = rgb(136, 84, 74), family = "granite_panel" }
	local ringD: Dress.Look = { color = rgb(72, 72, 76), family = "granite_panel" }
	local steel: Dress.Look = { color = rgb(40, 58, 54), material = Enum.Material.Metal }
	local joint: Dress.Look = { color = rgb(120, 106, 104) }
	local C = Dress.cutMass(F, "Body", -h, h, 2.9, TOP, b.D, CUT, stone)
	Dress.cutMass(F, "GroundBody", -h, h - 2.3, 0, 2.9, b.D - 1.6, CUT, red)
	for _, w in { 0.2, d, b.D - 0.4 } do
		Dress.box(F, "PilotiPost", h - 0.2, 1.45, -w, 0.36, 2.9, 0.36, stone, true)
	end
	Dress.box(
		R,
		"WhiteSide",
		0,
		(2.9 + TOP) / 2,
		0.02,
		b.D - 0.1,
		TOP - 2.9,
		0.04,
		{ color = rgb(222, 220, 214), family = "painted_concrete" }
	)
	-- 화강석 판 줄눈
	for i = 1, 6 do
		local v = 2.9 + i * 0.9
		Dress.box(F, "Joint", CUT / 2, v, 0.004, b.W - CUT, 0.025, 0.012, joint)
		Dress.box(C, "Joint", 0, v, 0.004, C.width, 0.025, 0.012, joint)
		Dress.box(L, "Joint", -CUT / 2, v, 0.004, b.D - CUT, 0.025, 0.012, joint)
	end
	for i = 0, 7 do
		Dress.box(
			F,
			"Joint",
			-h + CUT + 0.3 + i * 0.9,
			(3.7 + TOP) / 2,
			0.004,
			0.025,
			TOP - 3.7,
			0.012,
			joint
		)
	end
	local frameW = rgb(236, 238, 236)
	local gl = rgb(74, 110, 104)
	local function daiclo(f: Dress.Face, u: number, su: number)
		Dress.box(f, "SignBoard", u, 2.95, 0.12, su, 1.45, 0.24, { color = rgb(240, 240, 238) })
		Dress.box(
			f,
			"SignPill",
			u,
			3.12,
			0.25,
			math.min(su * 0.72, 2.6),
			0.72,
			0.03,
			{ color = rgb(24, 24, 26) }
		)
		Dress.sign(
			f,
			u,
			3.12,
			0.28,
			math.min(su * 0.66, 2.4),
			0.6,
			nil,
			{ { text = "DAICLO", color = WHITE, thick = 0.03 } }
		)
		Dress.sign(f, u, 2.45, 0.26, su * 0.7, 0.34, nil, {
			{ text = "TOGETHER, WE BUY BETTER", color = INK, y = 0.28, sy = 0.44 },
			{
				text = "함께 사면 더 좋은 우리 가게",
				color = rgb(90, 90, 92),
				y = 0.76,
				sy = 0.4,
			},
		})
		-- 간판을 비추는 갈고리등
		for i = -1, 1 do
			Dress.box(
				f,
				"GooseArm",
				u + i * su * 0.34,
				3.95,
				0.3,
				0.03,
				0.03,
				0.6,
				{ color = INK, material = Enum.Material.Metal }
			)
			Dress.box(
				f,
				"GooseHead",
				u + i * su * 0.34,
				3.88,
				0.62,
				0.22,
				0.09,
				0.14,
				{ color = INK, material = Enum.Material.Metal }
			)
		end
	end
	local function shopGlass(f: Dress.Face, u: number, su: number, cols: number)
		Dress.window(
			f,
			u,
			1.2,
			su,
			1.75,
			{ frame = rgb(60, 62, 64), glass = rgb(62, 92, 88), cols = cols, w = 0.02 }
		)
		Dress.sign(
			f,
			u,
			1.92,
			0.16,
			su,
			0.3,
			rgb(30, 104, 82),
			{ { text = "WE BUY BETTER", color = WHITE, sy = 0.62 } }
		)
		for i = 1, cols do
			local pu = u - su / 2 + su * (i - 0.5) / cols
			Dress.box(f, "Decal", pu, 1.05, 0.13, su / cols * 0.6, 0.24, 0.01, { color = INK })
			Dress.sign(
				f,
				pu,
				1.05,
				0.15,
				su / cols * 0.55,
				0.2,
				nil,
				{ { text = "DAICLO", color = WHITE } }
			)
			-- 안쪽 선반의 상품
			for j = 0, 5 do
				Dress.box(
					f,
					"Goods",
					pu - su / cols * 0.4 + j * su / cols * 0.16,
					0.5,
					0.125,
					su / cols * 0.12,
					0.22,
					0.01,
					{
						color = Color3.fromHSV((j * 0.17 + i * 0.23) % 1, 0.4, 0.75),
					}
				)
			end
		end
	end
	local west = (-h + CUT + h - 2.3) / 2
	local westW = b.W - CUT - 2.3
	daiclo(F, west, westW)
	shopGlass(F, west, westW - 0.5, 2)
	daiclo(C, 0, C.width - 0.3)
	-- 깎인 면: 가게 문과 초록 차양
	Dress.window(
		C,
		0.5,
		1.15,
		1.7,
		2.1,
		{ frame = rgb(60, 62, 64), glass = rgb(40, 60, 58), cols = 2, w = 0.02 }
	)
	Dress.box(C, "SideDoor", -1.05, 1.15, 0.05, 0.9, 2.1, 0.08, { color = rgb(30, 104, 82) })
	-- 서쪽 면 위층
	Dress.window(F, 2.0, 4.75, 1.45, 1.25, { frame = frameW, glass = gl, cols = 2, rows = 2 })
	Dress.window(F, -0.6, 4.95, 0.62, 0.62, { frame = frameW, glass = gl })
	Dress.window(F, -0.6, 7.5, 0.62, 0.62, { frame = frameW, glass = gl })
	for _, s in { -1, 1 } do
		Dress.box(F, "OrnamentRing", 2.2 + s * 0.66, 6.9, 0.03, 0.3, 1.7, 0.06, ringD)
		Dress.box(F, "OrnamentRing", 2.2, 6.9 + s * 0.7, 0.03, 1.62, 0.3, 0.06, ringD)
	end
	Dress.box(
		F,
		"OrnamentPlaque",
		2.2,
		6.9,
		0.03,
		0.34,
		0.6,
		0.06,
		{ color = rgb(142, 82, 66), family = "granite_panel" }
	)
	-- 지앤미 에스테틱: 깎인 면과 북쪽 면을 두른 검은 띠
	local pink, mint = rgb(226, 104, 146), rgb(150, 206, 176)
	Dress.box(C, "SignBand", 0, 5.75, 0.1, C.width + 0.1, 0.62, 0.2, { color = rgb(30, 30, 34) })
	Dress.sign(C, 0.1, 5.8, 0.24, C.width - 0.5, 0.86, nil, {
		{ text = "지", color = mint, x = 0.12, sx = 0.2, thick = 0.03 },
		{ text = "앤", color = WHITE, x = 0.3, sx = 0.18, sy = 0.7 },
		{ text = "미", color = pink, x = 0.46, sx = 0.2, thick = 0.03 },
		{ text = "에스테틱", color = mint, x = 0.78, sx = 0.42, sy = 0.56 },
	})
	Dress.box(
		F,
		"SignBand",
		-h + CUT + 0.55,
		5.75,
		0.1,
		1.1,
		0.62,
		0.2,
		{ color = rgb(30, 30, 34) }
	)
	local nu = d - CUT -- 북쪽 면의 길 쪽 끝
	Dress.box(L, "SignBand", nu - 2.3, 5.75, 0.1, 4.6, 0.62, 0.2, { color = rgb(30, 30, 34) })
	Dress.sign(L, nu - 2.3, 5.75, 0.22, 4.2, 0.56, nil, {
		{ text = "지앤미 에스테틱", color = mint, x = 0.34, sx = 0.6 },
		{ text = "Total Aesthetic Clinic", color = WHITE, x = 0.82, sx = 0.32, sy = 0.5 },
	})
	Dress.window(C, 0.4, 4.6, 0.8, 0.75, { frame = frameW, glass = gl })
	Dress.window(C, 0.1, 7.6, 1.45, 1.25, { frame = frameW, glass = gl, cols = 2, rows = 2 })
	-- 북쪽 면(강남6길): 1층 가게 둘과 위층 창
	daiclo(L, nu - 1.5, 2.6)
	shopGlass(L, nu - 1.5, 2.5, 1)
	Dress.sign(L, nu - 4.9, 3.05, 0.2, 3.6, 1.1, rgb(48, 34, 36), {
		{ text = "Beauty Of The Soul", color = rgb(224, 210, 176), y = 0.36, sy = 0.36, sx = 0.8 },
		{
			text = "보츠 두피클리닉",
			color = rgb(214, 190, 150),
			y = 0.72,
			sy = 0.24,
			sx = 0.6,
		},
	})
	pane(L, nu - 5.4, 1.3, 2.4, 2.3, rgb(170, 180, 180), 0.2)
	for i = 0, 7 do
		Dress.box(
			L,
			"Curtain",
			nu - 6.5 + i * 0.31,
			1.35,
			0.03,
			0.27,
			2.2,
			0.03 + (i % 2) * 0.02,
			{ color = rgb(196, 208, 210), material = Enum.Material.Fabric }
		)
	end
	Dress.box(
		L,
		"SalonDoor",
		nu - 3.6,
		1.25,
		0.05,
		1.0,
		2.3,
		0.06,
		{ color = rgb(24, 26, 30), reflect = 0.12 }
	)
	Dress.sign(L, nu - 2.95, 1.35, 0.1, 0.62, 1.9, rgb(206, 186, 164), {
		{
			text = "HAIR COLOR\nHAIR LOSS\nHEAD SPA\nHAIR CUT\nSKIN CARE",
			color = rgb(80, 52, 40),
			sy = 0.8,
		},
	})
	-- 동쪽 끝: M.펠리스와 둥근 돌출 간판
	Dress.box(L, "RedStone", nu - 9.4, 2.0, 0.06, 3.0, 4.0, 0.12, red)
	Dress.sign(
		L,
		nu - 9.0,
		3.35,
		0.2,
		1.8,
		0.42,
		rgb(52, 48, 50),
		{ { text = "M. 펠리스", color = WHITE, sy = 0.66 } }
	)
	Dress.box(
		L,
		"GoldDoor",
		nu - 9.4,
		1.35,
		0.14,
		1.5,
		2.4,
		0.06,
		{ color = rgb(40, 32, 26), reflect = 0.12 }
	)
	for _, s in { -0.78, 0.78 } do
		Dress.box(
			L,
			"GoldFrame",
			nu - 9.4 + s,
			1.35,
			0.17,
			0.1,
			2.5,
			0.08,
			{ color = rgb(168, 128, 52), material = Enum.Material.Metal }
		)
	end
	Dress.sign(
		L,
		nu - 8.2,
		2.3,
		0.2,
		0.7,
		0.62,
		rgb(150, 44, 128),
		{ { text = "지앤미\n2F", color = WHITE, sy = 0.7 } }
	)
	local oval = Dress.box(
		L,
		"OvalSign",
		nu - 8.2,
		4.75,
		0.75,
		0.16,
		0.95,
		1.15,
		{ color = rgb(226, 214, 176) }
	)
	oval.Shape = Enum.PartType.Cylinder
	for _, s in { -1, 1 } do
		Dress.sign(
			{
				cf = oval.CFrame * CFrame.Angles(0, s * math.pi / 2, 0),
				width = 1,
				parent = L.parent,
			},
			0,
			0,
			0.09,
			0.9,
			0.5,
			nil,
			{
				{ text = "스킨&amp;바디", color = rgb(60, 40, 30), y = 0.36, sy = 0.5 },
				{
					text = "피부테라피 전문점",
					color = rgb(170, 60, 40),
					y = 0.78,
					sy = 0.24,
				},
			}
		)
	end
	Dress.box(
		L,
		"OvalArm",
		nu - 8.2,
		5.4,
		0.65,
		0.04,
		0.04,
		1.3,
		{ color = INK, material = Enum.Material.Metal }
	)
	for _, v in { 4.6, 7.6 } do
		for i = 0, 3 do
			Dress.window(
				L,
				nu - 1.2 - i * 2.8,
				v,
				if i % 2 == 0 then 1.3 else 0.62,
				if i % 2 == 0 then 1.25 else 0.62,
				{
					frame = frameW,
					glass = gl,
					cols = 2,
					rows = if i % 2 == 0 then 2 else 1,
				}
			)
		end
		for _, u in { -4.6, -1.2, 2.2, 5.2 } do
			Dress.window(R, u, v + 0.1, 1.4, 1.2, { frame = frameW, glass = gl })
		end
		for _, u in { -2.6, 2.6 } do
			Dress.window(B, u, v, 1.3, 1.2, { frame = frameW, glass = gl })
		end
	end
	-- 옥상의 짙은 초록 철골 차양
	Dress.cutMass(F, "Parapet", -h, h, TOP, TOP + 0.3, b.D, CUT, stone)
	for i = 0, 3 do
		local u = -h + CUT + 0.2 + i * (b.W - CUT - 0.4) / 3
		Dress.box(F, "RoofPost", u, TOP + 0.8, -0.2, 0.22, 1.0, 0.22, steel)
	end
	for i = 0, 5 do
		local u = d - CUT - 0.2 - i * (b.D - CUT - 0.4) / 5
		Dress.box(L, "RoofPost", u, TOP + 0.8, -0.2, 0.22, 1.0, 0.22, steel)
	end
	Dress.box(F, "RoofBeam", CUT / 2, TOP + 1.4, -0.1, b.W - CUT + 0.5, 0.24, 1.3, steel)
	Dress.box(C, "RoofBeam", 0, TOP + 1.4, -0.1, C.width + 0.9, 0.24, 1.3, steel)
	Dress.box(L, "RoofBeam", -CUT / 2, TOP + 1.4, -0.1, b.D - CUT + 0.4, 0.24, 1.3, steel)
	Dress.box(
		F,
		"ParkingFloor",
		h - 1.15,
		0.03,
		-d,
		2.3,
		0.06,
		b.D,
		{ color = rgb(118, 128, 116), family = "painted_concrete" }
	)
	plate(F, h - 2.5, "75")
end

-- 77 루시 잉글리시버디: 흰 박공 단층, 청록 차양, 왼쪽 나무 데크 울타리
SchoolGate["강남1길 77"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 2.5 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local EAVE, RISE = 3.3, 2.0
	local white: Dress.Look = { color = rgb(236, 236, 234), family = "painted_concrete" }
	local roof: Dress.Look = { color = rgb(122, 52, 46), material = Enum.Material.Metal }
	local teal = rgb(18, 122, 112)
	local wood: Dress.Look =
		{ color = rgb(58, 40, 34), family = nil, material = Enum.Material.WoodPlanks }
	local door = b.doorU or 2.5
	Dress.wall(F, "White", -h, h, 0, EAVE, 0.14, white, {
		{ u0 = -2.55, u1 = 1.45, v0 = 0.45, v1 = 2.4 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "White", -f.width / 2, f.width / 2, 0, EAVE, 0.12, white)
	end
	Dress.gable(F, "GableWall", EAVE, b.W, RISE, 0.2, white)
	Dress.gable(B, "GableWall", EAVE, b.W, RISE, 0.2, white)
	-- 지붕 두 면: 붉은 처마선
	local run = h + 0.7
	local slope = math.atan2(RISE, h)
	local len = run / math.cos(slope)
	for _, s in { -1, 1 } do
		local p = Dress.box(
			F,
			"RoofSlope",
			s * run / 2,
			EAVE + RISE - math.tan(slope) * run / 2 + 0.1,
			-b.D / 2,
			len,
			0.14,
			b.D + 1.5,
			roof,
			true
		)
		p.CFrame *= CFrame.Angles(0, 0, -s * slope)
		local edge = Dress.box(
			F,
			"Bargeboard",
			s * run / 2,
			EAVE + RISE - math.tan(slope) * run / 2 - 0.05,
			0.7,
			len,
			0.2,
			0.06,
			white
		)
		edge.CFrame *= CFrame.Angles(0, 0, -s * slope)
		-- 기와골
		for i = 0, 11 do
			local rib = Dress.box(
				F,
				"RoofRib",
				s * run / 2,
				EAVE + RISE - math.tan(slope) * run / 2 + 0.19,
				0.5 - i * (b.D + 1.1) / 11,
				len,
				0.05,
				0.05,
				roof
			)
			rib.CFrame *= CFrame.Angles(0, 0, -s * slope)
		end
	end
	Dress.sign(F, 0.1, 3.95, 0.1, 5.0, 0.72, nil, {
		{ text = "Lucy's Englishbuddy", color = rgb(76, 62, 128), sx = 1, thick = 0.018 },
	})
	Dress.awning(F, 0, 3.05, 10.6, 0.8, 0.4, teal)
	Dress.sign(
		F,
		4.4,
		2.52,
		0.84,
		1.6,
		0.2,
		nil,
		{ { text = "푸르넷 & 잉글리시버디", color = WHITE, sy = 0.9 } }
	)
	-- 세로 블라인드 창
	pane(F, -0.55, 1.42, 4.0, 1.95, rgb(198, 210, 212), 0.45)
	for i = 0, 15 do
		Dress.box(
			F,
			"Blind",
			-2.4 + i * 0.247,
			1.42,
			0.015,
			0.17,
			1.9,
			0.01,
			{ color = rgb(214, 216, 216) }
		)
	end
	Dress.box(F, "Mullion", -0.55, 1.42, 0.09, 0.08, 1.95, 0.08, { color = rgb(226, 228, 228) })
	-- 왼쪽 흰 안내판
	Dress.sign(F, -4.1, 1.7, 0.2, 2.6, 1.9, rgb(240, 238, 246), {
		{ text = "Englishbuddy", color = rgb(76, 62, 128), y = 0.16, sy = 0.16 },
		{
			text = "유치부 · 초등부 · 중등부",
			color = rgb(90, 86, 110),
			y = 0.42,
			sy = 0.12,
		},
		{ text = "영어 · 독서 · 파닉스", color = rgb(90, 86, 110), y = 0.58, sy = 0.12 },
	})
	Dress.box(F, "PosterFoot", -4.1, 0.95, 0.27, 2.6, 0.36, 0.02, { color = rgb(66, 52, 140) })
	-- 오른쪽 무늬 유리
	Dress.box(
		F,
		"Frosted",
		4.6,
		1.4,
		0.16,
		1.5,
		2.1,
		0.03,
		{ color = rgb(196, 202, 206), reflect = 0.06 }
	)
	for i = 0, 2 do
		Dress.box(
			F,
			"FrostArc",
			4.35 + i * 0.25,
			1.1 + i * 0.35,
			0.18,
			0.5,
			0.05,
			0.01,
			{ color = rgb(236, 238, 240) }
		)
	end
	-- 데크와 가로살 울타리, 현수막
	Dress.box(F, "WoodDeck", -3.0, 0.08, 0.8, 5.4, 0.16, 1.5, wood, true)
	for i = 0, 4 do
		Dress.box(F, "FenceRail", -3.0, 0.32 + i * 0.19, 1.52, 5.4, 0.13, 0.05, wood, i == 4)
	end
	for i = 0, 4 do
		Dress.box(F, "FencePost", -5.6 + i * 1.3, 0.62, 1.5, 0.1, 1.24, 0.1, wood)
	end
	Dress.sign(F, -2.6, 0.82, 1.6, 2.6, 0.72, rgb(92, 178, 164), {
		{ text = "Englishbuddy", color = WHITE, sy = 0.55, thick = 0.02 },
	})
	Dress.sign(F, -0.75, 0.82, 1.6, 0.95, 0.72, rgb(222, 146, 184), {
		{ text = "유치부\n초등부\n중등부", color = WHITE, sy = 0.88 },
	})
	for _, f in { L, R } do
		for _, u in { -3.4, 0.2, 3.6 } do
			Dress.window(
				f,
				u,
				1.8,
				1.4,
				1.1,
				{ frame = rgb(232, 234, 234), glass = rgb(92, 112, 118), w = 0.12 }
			)
		end
	end
	plate(F, 3.68, "77")
end

-- 81 눈높이 예스클래스 · 멜로우블랙 커피: 검은 화산석 판 3층
SchoolGate["강남1길 81"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 2.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 10.4
	local slate: Dress.Look = { color = rgb(86, 87, 92), family = "slate_stone" }
	local dark: Dress.Look = { color = rgb(30, 32, 36), material = Enum.Material.Metal }
	local door = b.doorU or 2.2
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, slate)
	Dress.wall(F, "Slate", -h, h, 0, 3.4, 0.14, slate, {
		{ u0 = -4.8, u1 = -3.5, v0 = 0.02, v1 = 2.6 },
		{ u0 = -2.5, u1 = door - 1.0, v0 = 0.3, v1 = 3.0 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.4 },
		{ u0 = door + 1.0, u1 = h - 0.35, v0 = 0.3, v1 = 3.0 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Slate", -f.width / 2, f.width / 2, 0, 3.4, 0.12, slate)
	end
	-- 판돌 줄눈: 가로는 이어지고 세로는 엇갈린다
	local line: Dress.Look = { color = rgb(58, 59, 63) }
	for i = 0, 7 do
		local v = 3.75 + i * 0.86
		for _, f in { F, L, R } do
			Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.02, 0.012, line)
		end
		for j = 0, 8 do
			local u = -h + 0.5 + j * 1.2 + (i % 3) * 0.37
			if u < h - 0.1 then
				Dress.box(F, "Joint", u, v + 0.43, 0.004, 0.02, 0.86, 0.012, line)
			end
		end
	end
	-- 왼쪽 계단실 유리
	Dress.window(
		F,
		-4.05,
		6.9,
		1.7,
		5.6,
		{ frame = INK, glass = rgb(44, 54, 62), cols = 2, rows = 4 }
	)
	Dress.box(
		F,
		"StairDoor",
		-4.15,
		1.3,
		0.05,
		1.3,
		2.56,
		0.06,
		{ color = rgb(26, 32, 36), reflect = 0.15 }
	)
	Dress.box(
		F,
		"StairDoorBar",
		-4.15,
		1.2,
		0.1,
		0.04,
		1.1,
		0.05,
		{ color = rgb(200, 202, 204), material = Enum.Material.Metal }
	)
	Dress.sign(F, -3.15, 1.35, 0.18, 0.5, 1.5, rgb(214, 44, 74), {
		{ text = "눈\n높\n이", color = WHITE, sy = 0.8, sx = 0.8 },
	})
	Dress.blade(
		F,
		-2.75,
		3.55,
		1.0,
		0.42,
		rgb(236, 230, 214),
		{ { text = "coffee", color = INK, sy = 0.7 } }
	)
	-- 3층 창 둘
	for _, u in { -1.3, 1.7 } do
		Dress.window(F, u, 8.75, 1.55, 1.5, { frame = INK, glass = rgb(116, 138, 150) })
	end
	-- 입체 글자와 붉은 안내
	local logoRed = rgb(226, 40, 66)
	Dress.box(F, "LetterRail", 0.1, 6.55, 0.12, 4.0, 0.34, 0.16, { color = rgb(226, 228, 230) })
	Dress.sign(F, -0.65, 6.78, 0.24, 2.0, 0.78, nil, {
		{
			text = '눈높<font color="#E22842">이</font>',
			color = rgb(48, 54, 66),
			sx = 1,
			stroke = WHITE,
			thick = 0.02,
		},
	})
	Dress.sign(F, 1.35, 6.66, 0.24, 2.0, 0.56, nil, {
		{
			text = "예스클래스",
			color = rgb(48, 54, 66),
			sx = 1,
			stroke = WHITE,
			thick = 0.015,
		},
	})
	Dress.sign(
		F,
		3.0,
		6.55,
		0.14,
		1.2,
		0.36,
		logoRed,
		{ { text = "강남YC", color = WHITE, sy = 0.7 } }
	)
	-- 2층 띠창: 위는 포스터 다섯, 아래는 붉은 칸
	local bu, bw = 1.0, 7.2
	Dress.box(F, "BandFrame", bu, 5.45, 0.06, bw, 1.55, 0.12, dark)
	for i = 0, 4 do
		local u = bu - bw / 2 + bw / 5 * (i + 0.5)
		local pw = bw / 5 - 0.12
		Dress.box(F, "PosterRed", u, 5.72, 0.125, pw, 0.86, 0.02, { color = logoRed })
		if i % 2 == 0 then
			Dress.sign(F, u, 5.8, 0.15, pw - 0.1, 0.62, WHITE, {
				{
					text = '눈높<font color="#E22842">이</font>',
					color = INK,
					y = 0.36,
					sy = 0.5,
				},
				{ text = "YES CLASS", color = INK, y = 0.78, sy = 0.24 },
			})
		else
			Dress.sign(F, u, 5.8, 0.15, pw - 0.1, 0.62, WHITE, {
				{ text = "DAEKYO", color = INK, sy = 0.32, sx = 0.7 },
			})
		end
		for j = 0, 1 do
			Dress.box(
				F,
				"RedPane",
				u + (j - 0.5) * pw / 2,
				4.95,
				0.125,
				pw / 2 - 0.1,
				0.36,
				0.02,
				{ color = logoRed }
			)
		end
	end
	-- 금색 간판과 커튼 드린 창
	Dress.sign(F, 0.1, 3.68, 0.2, 2.5, 0.62, rgb(196, 152, 56), {
		{ text = "Ⓜ Mellow Black", color = rgb(120, 88, 34), y = 0.42, sy = 0.56, thick = 0.008 },
		{ text = "C O F F E E", color = rgb(120, 88, 34), y = 0.82, sy = 0.22 },
	})
	local w0, w1 = -2.5, door - 1.0
	pane(F, (w0 + w1) / 2, 1.65, w1 - w0, 2.7, rgb(150, 160, 164), 0.55)
	for i = 0, 3 do
		Dress.box(F, "ShopMullion", w0 + (w1 - w0) * i / 3, 1.65, 0.1, 0.07, 2.7, 0.1, dark)
	end
	for i = 0, 2 do
		local c = w0 + (w1 - w0) * (i + 0.5) / 3
		for _, s in { -1, 1 } do
			local cloth = Dress.box(
				F,
				"Curtain",
				c + s * 0.3,
				2.15,
				0.0,
				0.42,
				1.7,
				0.04,
				{ color = rgb(214, 218, 218), material = Enum.Material.Fabric }
			)
			cloth.CFrame *= CFrame.Angles(0, 0, s * 0.16)
		end
	end
	pane(F, (door + 1.0 + h - 0.35) / 2, 1.65, h - 0.35 - door - 1.0, 2.7, rgb(150, 160, 164), 0.5)
	Dress.sign(F, door + 1.45, 2.35, 0.1, 0.62, 0.26, INK, {
		{
			text = '<font color="#FF5A5A">O</font><font color="#64DC8C">P</font><font color="#FF5A5A">E</font><font color="#64DC8C">N</font>',
			color = WHITE,
			sy = 0.8,
		},
	})
	Dress.sign(
		F,
		h - 0.95,
		2.35,
		0.1,
		0.95,
		0.7,
		rgb(120, 186, 216),
		{ { text = "생크림 와플", color = WHITE, sy = 0.36 } }
	)
	-- 가게 앞 붉은 벽돌 바닥
	Dress.box(
		F,
		"BrickApron",
		0,
		0.02,
		0.9,
		b.W - 0.2,
		0.03,
		1.8,
		{ color = rgb(132, 82, 70), family = "brick_red" }
	)
	for _, f in { L, R } do
		for _, v in { 5.3, 8.6 } do
			for _, u in { -3.2, 0.4, 3.4 } do
				Dress.window(f, u, v, 1.3, 1.2, { frame = INK, glass = rgb(92, 112, 124) })
			end
		end
	end
	for _, v in { 5.3, 8.6 } do
		for _, u in { -2.8, 2.8 } do
			Dress.window(B, u, v, 1.4, 1.2, { frame = INK, glass = rgb(92, 112, 124) })
		end
	end
	Dress.mass(
		F,
		"RoofCap",
		-h + 0.1,
		h - 0.1,
		TOP,
		TOP + 0.06,
		0.1,
		b.D - 0.1,
		{ color = rgb(120, 122, 124), family = "painted_concrete" }
	)
	Dress.parapet(b, TOP, 0.35, slate, rgb(64, 66, 70))
	-- 옥상 가로살 난간(남쪽에서 보인다)
	for i = 0, 5 do
		Dress.box(
			R,
			"RoofPost",
			-b.D / 2 + 0.3 + i * (b.D - 0.6) / 5,
			TOP + 0.85,
			-0.12,
			0.26,
			1.0,
			0.2,
			{ color = rgb(150, 118, 70), family = "painted_concrete" }
		)
	end
	for i = 0, 2 do
		Dress.box(R, "RoofRail", 0, TOP + 0.6 + i * 0.32, -0.12, b.D - 0.4, 0.06, 0.06, dark)
	end
	plate(F, h - 0.2, "81")
end

-- 83 강남피아노클래스(왼쪽)와 노란 창 가게: 흰 단층, 아치 유리 현관
SchoolGate["강남1길 83"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -2.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 4.9
	local white: Dress.Look = { color = rgb(228, 230, 228), family = "painted_concrete" }
	local alum: Dress.Look = { color = rgb(238, 240, 240), material = Enum.Material.Metal }
	local grey: Dress.Look = { color = rgb(118, 122, 132), family = "painted_concrete" }
	local yellow: Dress.Look = { color = rgb(214, 170, 32) }
	local door = b.doorU or -2.6
	Dress.wall(F, "White", -h, h, 0, 3.4, 0.14, white, {
		{ u0 = -4.95, u1 = door - 1.0, v0 = 0.4, v1 = 2.6 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "White", -f.width / 2, f.width / 2, 0, 3.4, 0.12, white)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, white)
	for _, f in { F, L, R, B } do
		Dress.box(
			f,
			"Coping",
			0,
			TOP + 0.05,
			-0.04,
			f.width + 0.16,
			0.1,
			0.24,
			{ color = rgb(150, 154, 158), material = Enum.Material.Metal }
		)
	end
	-- 커튼 친 창과 문 위 회색 차양
	pane(F, (-4.95 + door - 1.0) / 2, 1.5, door - 1.0 + 4.95, 2.2, rgb(196, 214, 210), 0.35)
	for i = 0, 5 do
		Dress.box(
			F,
			"Curtain",
			-4.85 + i * 0.24,
			1.5,
			0.0,
			0.2,
			2.15,
			0.03 + (i % 2) * 0.03,
			{ color = rgb(200, 212, 208), material = Enum.Material.Fabric }
		)
	end
	Dress.awning(F, door + 0.1, 3.05, 1.9, 0.6, 0.35, rgb(128, 124, 136))
	Dress.sign(
		F,
		door + 1.35,
		1.95,
		0.16,
		0.7,
		0.14,
		nil,
		{ { text = "강남피아노클래스", color = INK, sx = 1, sy = 1 } }
	)
	-- 아치 유리 현관
	local cu, r, dep = -0.3, 1.2, 1.35
	local spring = 2.35
	for _, s in { -1, 1 } do
		for _, w in { 0.1, dep } do
			Dress.box(F, "PorchPost", cu + s * r, spring / 2, w, 0.1, spring, 0.1, alum)
		end
		local side = Dress.box(
			F,
			"PorchGlass",
			cu + s * r,
			spring / 2,
			dep / 2,
			0.03,
			spring,
			dep,
			{ color = rgb(150, 190, 184), material = CLEAR }
		)
		side.Transparency = 0.6
	end
	Dress.box(F, "PorchBeam", cu, spring, dep, r * 2 + 0.1, 0.1, 0.1, alum)
	Dress.box(F, "PorchBeam", cu, 0.2, dep, r * 2 + 0.1, 0.08, 0.1, alum)
	Dress.box(F, "PorchPost", cu - 0.2, spring / 2, dep, 0.07, spring, 0.08, alum)
	local fg = Dress.box(
		F,
		"PorchGlass",
		cu,
		spring / 2,
		dep,
		r * 2,
		spring,
		0.03,
		{ color = rgb(120, 150, 146), material = CLEAR }
	)
	fg.Transparency = 0.55
	Dress.box(
		F,
		"InnerDoor",
		cu + 0.2,
		1.25,
		0.16,
		1.5,
		2.3,
		0.05,
		{ color = rgb(48, 58, 54), reflect = 0.1 }
	)
	for _, s in { -1, 1 } do
		Dress.box(F, "InnerDoorFrame", cu + 0.2 + s * 0.78, 1.25, 0.18, 0.1, 2.4, 0.08, yellow)
	end
	Dress.box(F, "InnerDoorFrame", cu + 0.2, 2.42, 0.18, 1.66, 0.1, 0.08, yellow)
	local SEG = 12
	for i = 0, SEG - 1 do
		local a = math.pi * (i + 0.5) / SEG
		local rise = 1.0
		local x, y = -math.cos(a) * r, math.sin(a) * rise
		local a0, a1 = math.pi * i / SEG, math.pi * (i + 1) / SEG
		local dx, dy = (-math.cos(a1) + math.cos(a0)) * r, (math.sin(a1) - math.sin(a0)) * rise
		local vault = Dress.box(
			F,
			"PorchVault",
			cu + x,
			spring + y,
			dep / 2,
			math.sqrt(dx * dx + dy * dy) + 0.03,
			0.07,
			dep + 0.1,
			alum
		)
		vault.CFrame *= CFrame.Angles(0, 0, math.atan2(dy, dx))
		-- 반달 창(짙은 유리)
		Dress.box(
			F,
			"FanGlass",
			cu + x,
			spring + y / 2,
			dep - 0.02,
			math.abs(dx) + 0.01,
			y,
			0.03,
			{ color = rgb(26, 40, 44), reflect = 0.12 }
		)
	end
	for _, s in { -1, 1 } do
		local bar =
			Dress.box(F, "FanBar", cu + s * 0.38, spring + 0.42, dep + 0.02, 0.07, 1.05, 0.06, alum)
		bar.CFrame *= CFrame.Angles(0, 0, -s * 0.72)
	end
	-- 노란 틀 창과 줄무늬 차양
	local yu = 2.65
	Dress.box(F, "YellowPanel", yu, 1.95, 0.2, 2.7, 1.95, 0.12, yellow)
	Dress.window(
		F,
		yu,
		1.8,
		1.95,
		1.2,
		{ frame = alum.color, glass = rgb(206, 212, 218), cols = 4, w = 0.26 }
	)
	for i, c in { rgb(208, 52, 74), rgb(44, 62, 132) } do
		Dress.sign(
			F,
			yu + (if i == 1 then -0.73 else 0.73),
			1.9,
			0.38,
			0.46,
			0.14,
			c,
			{ { text = "강남휴게소", color = WHITE, sy = 0.8 } }
		)
	end
	Dress.box(
		F,
		"StickerCloud",
		yu - 0.24,
		1.98,
		0.37,
		0.4,
		0.34,
		0.01,
		{ color = rgb(208, 72, 66) }
	)
	Dress.awning(F, yu, 3.35, 2.8, 0.55, 0.3, rgb(214, 170, 40))
	for i = 0, 13 do
		local st = Dress.box(
			F,
			"AwningStripe",
			yu - 1.3 + i * 0.2,
			3.2,
			0.275,
			0.09,
			0.05,
			0.63,
			{ color = rgb(120, 124, 132), material = Enum.Material.Fabric }
		)
		st.CFrame *= CFrame.Angles(math.atan2(0.3, 0.55), 0, 0)
		Dress.box(
			F,
			"AwningStripe",
			yu - 1.3 + i * 0.2,
			2.92,
			0.555,
			0.09,
			0.28,
			0.035,
			{ color = rgb(120, 124, 132), material = Enum.Material.Fabric }
		)
	end
	-- 붉은 테 알약 모양 간판. 나무에 가려 읽히는 글자만 적는다
	local function pill(su: number, sv: number, w: number, color: Color3)
		Dress.box(F, "PillSign", yu, 4.05, w, su - sv, sv, 0.1, { color = color })
		for _, s in { -1, 1 } do
			local c = Dress.box(
				F,
				"PillSign",
				yu + s * (su - sv) / 2,
				4.05,
				w,
				0.1,
				sv,
				sv,
				{ color = color }
			)
			c.Shape = Enum.PartType.Cylinder
			c.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		end
	end
	pill(2.8, 0.76, 0.12, rgb(178, 30, 52))
	pill(2.66, 0.62, 0.15, rgb(232, 220, 188))
	Dress.sign(F, yu, 4.05, 0.22, 2.3, 0.5, nil, {
		{ text = "❋ 안동", color = rgb(178, 30, 52), x = 0.34, sx = 0.6, thick = 0.015 },
	})
	-- 회색 현관 단과 철난간
	Dress.box(F, "Platform", cu + 0.6, 0.07, 0.85, 6.6, 0.14, 1.5, grey, true)
	Dress.box(F, "Platform", -4.1, 0.05, 0.6, 1.5, 0.1, 1.1, grey, true)
	for _, set in { { -4.6, 1.0 }, { 2.7, 2.6 } } do
		local u, su = set[1], set[2]
		Dress.box(F, "Handrail", u, 0.98, 1.3, su, 0.035, 0.035, grey)
		for i = 0, math.floor(su / 0.32) do
			Dress.box(F, "HandrailBar", u - su / 2 + i * 0.32, 0.55, 1.3, 0.025, 0.86, 0.025, grey)
		end
	end
	for _, f in { L, R } do
		for _, u in { -3.2, 2.6 } do
			Dress.window(
				f,
				u,
				1.8,
				1.3,
				1.1,
				{ frame = alum.color, glass = rgb(92, 112, 118), w = 0.12 }
			)
		end
	end
	plate(F, h - 0.4, "83")
end

return SchoolGate
