--!strict
-- 강남7길 동서 구간의 건물(5·6·8·11번지).
-- 근거: 네이버 거리뷰 2026-04-10 (ySlU4uALP7·r8ncqUJAXM·7wLTbbzCep·CvDUOBkqnd). 전화번호는 옮기지 않는다.

local Dress = require(script.Parent.Dress)

local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks

local Gangnam7 = {}

-- 넓은 돌판 줄눈
local function joints(f: Dress.Face, v0: number, v1: number, dv: number, du: number, color: Color3)
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.018, 0.012, { color = color })
		for u = -f.width / 2 + 0.5 + (row % 2) * du / 2, f.width / 2 - 0.1, du do
			if v + dv <= v1 + 0.1 then
				Dress.box(f, "Joint", u, v + dv / 2, 0.004, 0.018, dv, 0.012, { color = color })
			end
		end
		row += 1
	end
end

-- 양면 둥근 돌출 간판
local function roundBlade(
	f: Dress.Face,
	u: number,
	v: number,
	d: number,
	board: Color3,
	labels: { Dress.Label }
)
	local disc = Dress.box(f, "RoundBlade", u, v, 0.25 + d / 2, 0.18, d, d, { color = board })
	disc.Shape = Enum.PartType.Cylinder
	Dress.box(
		f,
		"RoundArm",
		u,
		v,
		0.12,
		0.05,
		0.05,
		0.3,
		{ color = rgb(170, 172, 176), material = METAL }
	)
	for _, s in { -1, 1 } do
		Dress.sign({
			cf = disc.CFrame * CFrame.Angles(0, s * math.pi / 2, 0),
			width = 1,
			parent = f.parent,
		}, 0, 0, 0.1, d * 0.8, d * 0.6, nil, labels)
	end
end

-- 5 모니카영어: 짙은 돌판 3층, 1층은 검붉은 나무벽과 나무 데크
Gangnam7["강남7길 5"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 1.7 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local slate: Dress.Look = { color = rgb(92, 93, 98), family = "granite_panel" }
	local wood: Dress.Look = { color = rgb(66, 34, 28), material = WOOD }
	local deck: Dress.Look = { color = rgb(84, 48, 38), material = WOOD }
	local dark = rgb(54, 55, 60)
	local door = b.doorU or 1.7
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, slate)
	Dress.box(F, "SlateBand", 0, 3.75, 0.1, b.W, 0.75, 0.24, slate)
	Dress.wall(F, "WoodWall", -h, h, 0, 3.4, 0.14, wood, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Slate", -f.width / 2, f.width / 2, 0, 3.4, 0.12, slate)
	end
	for _, f in { L, R, B } do
		joints(f, 1.7, TOP - 0.3, 0.85, 1.5, dark)
	end
	joints(F, 4.2, TOP - 0.3, 0.85, 1.5, dark)
	-- 1층: 갈색 현관문, 벽돌 띠, 흰 창틀
	Dress.box(F, "BrownDoor", door - 2.05, 1.2, 0.16, 1.0, 2.3, 0.06, { color = rgb(78, 52, 44) })
	Dress.box(
		F,
		"DoorLock",
		door - 1.68,
		1.15,
		0.2,
		0.07,
		0.24,
		0.04,
		{ color = rgb(206, 208, 210), material = METAL }
	)
	Dress.box(
		F,
		"BrickStrip",
		door - 1.24,
		1.2,
		0.16,
		0.44,
		2.35,
		0.08,
		{ color = rgb(126, 122, 120), material = Enum.Material.Brick }
	)
	Dress.awning(F, door - 1.1, 2.75, 3.6, 0.7, 0.18, rgb(74, 48, 42))
	for _, u in { -h + 1.9, -h + 4.5, door + 2.4, door + 4.1 } do
		Dress.window(F, u, 1.95, 1.2, 1.15, { frame = WHITE, glass = rgb(74, 86, 90), w = 0.14 })
	end
	for _, u in { -h + 0.8, door - 3.4, door + 3.3 } do
		Dress.box(F, "WallLampArm", u, 2.3, 0.2, 0.05, 0.1, 0.12, { color = INK, material = METAL })
		Dress.box(
			F,
			"WallLamp",
			u,
			2.25,
			0.3,
			0.13,
			0.24,
			0.13,
			{ color = rgb(255, 226, 170), material = Enum.Material.Neon }
		)
	end
	-- 데크와 격자 난간(가운데는 계단 자리라 열려 있다)
	Dress.box(F, "Deck", 0, 0.05, 0.8, b.W - 0.4, 0.1, 1.4, deck, true)
	for _, r in { { -h + 0.3, door - 3.0 }, { door + 1.3, h - 0.3 } } do
		local mid, w = (r[1] + r[2]) / 2, r[2] - r[1]
		Dress.box(
			F,
			"BrickBase",
			mid,
			0.24,
			1.48,
			w,
			0.42,
			0.1,
			{ color = rgb(136, 134, 130), material = Enum.Material.Brick },
			true
		)
		Dress.box(F, "DeckRail", mid, 1.1, 1.48, w, 0.1, 0.12, deck, true)
		Dress.box(F, "DeckRail", mid, 0.48, 1.48, w, 0.08, 0.1, deck)
		local n = math.floor(w / 0.34)
		for i = 0, n - 1 do
			for _, s in { -1, 1 } do
				local bar = Dress.box(
					F,
					"Lattice",
					r[1] + (i + 0.5) * w / n,
					0.79,
					1.48,
					0.035,
					0.74,
					0.03,
					deck
				)
				bar.CFrame *= CFrame.Angles(0, 0, s * 0.62)
			end
		end
		for _, u in { r[1], r[2] } do
			Dress.box(F, "DeckPost", u, 0.62, 1.48, 0.14, 1.2, 0.14, deck, true)
		end
	end
	Dress.box(F, "RedMailbox", door - 2.9, 1.0, 1.2, 0.3, 0.45, 0.2, { color = rgb(196, 38, 42) })
	Dress.box(F, "ACUnit", h - 1.0, 0.95, 0.75, 0.85, 0.6, 0.35, { color = rgb(232, 232, 228) })
	for i = 0, 2 do
		local u = door + 1.5 + i * 0.5
		Dress.box(F, "PlantPot", u, 0.24, 1.15, 0.26, 0.28, 0.26, { color = rgb(224, 222, 214) })
		Dress.box(
			F,
			"PotShrub",
			u,
			0.65,
			1.15,
			0.36,
			0.6,
			0.36,
			{ color = rgb(72, 112, 60), material = Enum.Material.LeafyGrass }
		)
	end
	-- 간판
	Dress.box(
		F,
		"SignCase",
		3.2,
		4.35,
		0.28,
		5.9,
		1.06,
		0.18,
		{ color = rgb(214, 216, 220), material = METAL }
	)
	Dress.sign(F, 3.2, 4.35, 0.39, 5.8, 0.98, rgb(244, 244, 248), {
		{ text = "모니카", color = INK, x = 0.24, sx = 0.26, sy = 0.62, thick = 0.02 },
		{ text = "♛", color = rgb(236, 206, 130), x = 0.44, y = 0.26, sx = 0.1, sy = 0.34 },
		{ text = "Monica", color = INK, x = 0.44, y = 0.6, sx = 0.11, sy = 0.24 },
		{ text = "영어", color = INK, x = 0.58, sx = 0.17, sy = 0.62, thick = 0.02 },
		{ text = "교습소", color = INK, x = 0.74, y = 0.56, sx = 0.13, sy = 0.3 },
	})
	roundBlade(F, -1.6, 3.2, 0.72, rgb(28, 96, 190), { { text = "BnH", color = WHITE, sy = 0.7 } })
	roundBlade(F, h - 0.2, 3.35, 0.78, rgb(238, 146, 52), {
		{ text = "Monica", color = WHITE, y = 0.16, sy = 0.24 },
		{ text = "영어", color = INK, y = 0.62, sy = 0.6, thick = 0.02 },
	})
	-- 위층 창
	local frame, glass = rgb(44, 54, 60), rgb(66, 104, 108)
	for _, v in { 5.9, 8.9 } do
		Dress.window(F, -4.9, v, 1.5, 1.5, { frame = frame, glass = glass })
		Dress.window(F, 0.2, v, 4.0, 1.5, { frame = frame, glass = glass, cols = 3 })
		Dress.window(F, 4.5, v, 2.2, 1.5, { frame = frame, glass = glass })
		Dress.window(L, -1.5, v, 1.3, 1.2, { frame = frame, glass = glass })
		Dress.window(B, 2.0, v, 1.8, 1.3, { frame = frame, glass = glass })
		Dress.window(B, -2.5, v, 1.8, 1.3, { frame = frame, glass = glass })
		for _, u in { -3.8, -1.8, 0.2 } do
			Dress.window(R, u, v + 0.3, 0.5, 1.3, { frame = frame, glass = glass, cols = 1 })
		end
	end
	-- 동쪽 면: 검은 돌 받침, 작은 창, 북쪽 끝의 계단실 통유리와 현관
	Dress.box(
		R,
		"BlackBase",
		-1.4,
		0.75,
		0.13,
		R.width - 2.8,
		1.5,
		0.05,
		{ color = rgb(40, 41, 45), family = "tile_dark" }
	)
	Dress.window(R, 1.6, 2.7, 1.0, 1.2, { frame = WHITE, glass = glass, w = 0.12 })
	Dress.window(R, -0.6, 2.1, 0.8, 0.4, { frame = WHITE, glass = glass, w = 0.12 })
	local e = R.width / 2 - 1.35
	Dress.box(
		R,
		"StairGlass",
		e,
		6.6,
		0.1,
		1.9,
		6.6,
		0.05,
		{ color = rgb(150, 190, 192), reflect = 0.22 }
	)
	for _, du in { -0.95, -0.3, 0.3, 0.95 } do
		Dress.box(
			R,
			"StairBar",
			e + du,
			6.6,
			0.14,
			0.06,
			6.6,
			0.06,
			{ color = rgb(226, 230, 230), material = METAL }
		)
	end
	for v = 3.3, 9.9, 1.1 do
		Dress.box(
			R,
			"StairBar",
			e,
			v,
			0.14,
			1.9,
			0.06,
			0.06,
			{ color = rgb(226, 230, 230), material = METAL }
		)
	end
	Dress.box(
		R,
		"SideDoor",
		e,
		1.25,
		0.14,
		1.8,
		2.4,
		0.05,
		{ color = rgb(48, 84, 88), reflect = 0.12 }
	)
	Dress.box(
		R,
		"SideDoorBar",
		e,
		1.25,
		0.18,
		0.05,
		2.4,
		0.04,
		{ color = rgb(200, 204, 206), material = METAL }
	)
	Dress.box(R, "RedMailbox", e - 1.3, 1.5, 0.22, 0.3, 0.4, 0.16, { color = rgb(196, 38, 42) })
	-- 화단 풀
	for i = 0, 3 do
		Dress.box(
			R,
			"Bush",
			-4.4 + i * 0.75,
			0.45,
			0.55,
			0.9,
			0.7 + (i % 2) * 0.2,
			0.7,
			{ color = rgb(74, 108, 58), material = Enum.Material.LeafyGrass }
		)
	end
	Dress.parapet(b, TOP, 0.5, slate, rgb(70, 72, 76))
	Dress.plate(F, -h + 0.35, "5")
end

-- 6 샘틀방앗간: 낡은 단층 박공집
Gangnam7["강남7길 6"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 0.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 3.4, 1.75
	local plaster: Dress.Look = { color = rgb(214, 214, 204), family = "painted_concrete" }
	local teal: Dress.Look = { color = rgb(92, 152, 166), material = METAL }
	local rust = rgb(92, 40, 36)
	local door = b.doorU or 0.2
	local wl0, wl1, wr0, wr1 = -h + 0.35, door - 1.2, door + 1.2, h - 0.35
	Dress.wall(F, "Plaster", -h, h, 0, EAVE, 0.12, plaster, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Plaster", -f.width / 2, f.width / 2, 0, EAVE, 0.12, plaster)
	end
	Dress.gable(F, "Gable", EAVE, b.W, RISE, 0.2, plaster)
	Dress.gable(B, "Gable", EAVE, b.W, RISE, 0.2, plaster)
	Dress.pitched(
		F,
		b.W,
		b.D,
		EAVE,
		RISE,
		0.55,
		{ color = rgb(112, 178, 212), material = METAL },
		0.9
	)
	-- 서쪽 처마에 길게 단 낡은 간판
	Dress.sign(R, 1.0, 3.25, 0.62, 7.6, 0.8, rgb(206, 200, 178), {
		{ text = "방 앗 간", color = INK, sx = 0.5, sy = 0.8, thick = 0.03 },
	})
	-- 박공 끝 청록 띠
	local a = math.atan2(RISE, b.W / 2)
	for _, f in { F, B } do
		for _, s in { -1, 1 } do
			local reach = b.W / 2 + 0.55
			local trim = Dress.box(
				f,
				"GableTrim",
				s * reach / 2,
				EAVE + RISE - reach / 2 * math.tan(a),
				0.57,
				reach / math.cos(a),
				0.24,
				0.05,
				teal
			)
			trim.CFrame *= CFrame.Angles(0, 0, -s * a)
		end
	end
	Dress.box(
		F,
		"BaseStain",
		0,
		0.42,
		0.13,
		b.W,
		0.84,
		0.03,
		{ color = rgb(176, 174, 164), family = "painted_concrete" }
	)
	-- 검붉은 창틀, 위는 유리 아래는 무늬 유리
	for i, r in { { wl0, wl1 }, { wr0, wr1 } } do
		local mid, w = (r[1] + r[2]) / 2, r[2] - r[1]
		Dress.box(F, "RustFrame", mid, 1.95, 0.16, w, 2.05, 0.08, { color = rust })
		for k = 0, 1 do
			local pu = mid + (k - 0.5) * w / 2
			local screen = (k == 0)
			Dress.box(
				F,
				"WindowGlass",
				pu,
				2.4,
				0.21,
				w / 2 - 0.12,
				0.98,
				0.03,
				{ color = if screen then rgb(82, 80, 78) else rgb(38, 58, 60), reflect = 0.1 }
			)
			Dress.box(
				F,
				"PatternGlass",
				pu,
				1.42,
				0.21,
				w / 2 - 0.12,
				0.9,
				0.03,
				{ color = if screen then rgb(104, 102, 98) else rgb(156, 170, 166) }
			)
		end
		if i == 1 then
			Dress.sign(F, mid + w / 4, 2.4, 0.24, w / 2 - 0.3, 0.85, nil, {
				{
					text = "고추 · 메밀 · 기장\n고물 · 떡 · 미숫가루\n들기름 · 참기름",
					color = rgb(196, 204, 200),
					sy = 0.95,
				},
			})
		else
			Dress.sign(
				F,
				mid + w / 4 + 0.35,
				1.45,
				0.24,
				0.4,
				0.5,
				rgb(206, 40, 42),
				{ { text = "고춧가루", color = WHITE, sy = 0.4 } }
			)
		end
	end
	Dress.box(F, "DoorHeader", door, 2.72, 0.15, 2.0, 0.5, 0.06, { color = rust })
	Dress.sign(
		F,
		door,
		2.72,
		0.2,
		1.3,
		0.24,
		rgb(60, 30, 28),
		{ { text = "방앗간", color = rgb(222, 206, 170), sy = 0.8 } }
	)
	Dress.sign(F, door + 0.15, 4.0, 0.16, 3.1, 0.72, nil, {
		{
			text = '<font color="#B02A34">샘틀</font>방앗간',
			color = rgb(34, 36, 40),
			sx = 1,
			sy = 1,
			thick = 0.03,
			stroke = rgb(120, 118, 112),
		},
	})
	-- 낮은 계단과 난간, 실외기, 저울 수레, 기계 롤러
	Dress.box(
		F,
		"StepSlab",
		door,
		0.05,
		0.75,
		2.2,
		0.1,
		1.2,
		{ color = rgb(150, 148, 140), family = "painted_concrete" },
		true
	)
	for _, s in { 0.1, 1.1 } do
		Dress.box(
			F,
			"RailPost",
			door + 1.25,
			0.5,
			s,
			0.05,
			0.95,
			0.05,
			{ color = rgb(150, 154, 158), material = METAL }
		)
	end
	Dress.box(
		F,
		"RailTop",
		door + 1.25,
		0.97,
		0.6,
		0.05,
		0.05,
		1.1,
		{ color = rgb(150, 154, 158), material = METAL }
	)
	Dress.box(
		F,
		"ACUnit",
		-h + 0.75,
		0.42,
		0.45,
		0.9,
		0.75,
		0.38,
		{ color = rgb(228, 228, 220) },
		true
	)
	Dress.box(
		F,
		"ACCover",
		-h + 0.75,
		0.85,
		0.45,
		1.0,
		0.04,
		0.55,
		{ color = rgb(120, 158, 170), material = METAL }
	)
	local rustIron: Dress.Look =
		{ color = rgb(112, 58, 40), material = Enum.Material.CorrodedMetal }
	Dress.box(F, "ScaleBase", -h + 2.2, 0.16, 0.55, 0.55, 0.14, 0.8, rustIron, true)
	for _, s in { -0.2, 0.2 } do
		Dress.box(F, "ScalePost", -h + 2.2 + s, 0.75, 0.25, 0.06, 1.1, 0.06, rustIron)
	end
	Dress.box(F, "RollerFrame", -h + 3.3, 0.34, 0.55, 0.8, 0.12, 0.5, rustIron, true)
	for _, s in { -0.22, 0.22 } do
		local roller = Dress.box(
			F,
			"Roller",
			-h + 3.3 + s,
			0.52,
			0.55,
			0.62,
			0.26,
			0.26,
			{ color = rgb(120, 104, 70), material = METAL }
		)
		roller.Shape = Enum.PartType.Cylinder
		roller.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	-- 서쪽 처마 밑: 덧댄 창고와 덮개, 동쪽: 자루와 통
	Dress.box(
		R,
		"LeanTo",
		R.width / 2 - 4.4,
		1.0,
		0.45,
		3.0,
		2.0,
		0.7,
		{ color = rgb(170, 172, 166), material = Enum.Material.CorrodedMetal },
		true
	)
	Dress.box(
		R,
		"Tarp",
		R.width / 2 - 4.4,
		2.05,
		0.5,
		3.2,
		0.12,
		0.95,
		{ color = rgb(150, 152, 156), material = Enum.Material.Fabric }
	)
	for i = 0, 2 do
		Dress.box(L, "Sack", -L.width / 2 + 1.2 + i * 0.6, 0.3, 0.35, 0.5, 0.55, 0.45, {
			color = if i == 1 then rgb(170, 90, 120) else rgb(196, 190, 176),
			material = Enum.Material.Fabric,
		})
	end
	for _, f in { L, R } do
		for _, u in { -3.2, 0.6 } do
			Dress.window(
				f,
				u,
				1.9,
				1.5,
				1.0,
				{ frame = rgb(206, 208, 206), glass = rgb(92, 112, 116), w = 0.12 }
			)
		end
	end
	Dress.plate(F, h - 0.18, "6")
end

-- 8 신경북디자인 · 김은영 영어: 화강석 1층, 짙은 금속판과 붉은 비늘판 위층
Gangnam7["강남7길 8"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 0 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local granite: Dress.Look = { color = rgb(186, 184, 180), family = "granite_panel" }
	local charcoal: Dress.Look = { color = rgb(66, 68, 74), material = METAL }
	local maroon: Dress.Look = { color = rgb(78, 46, 50), material = METAL }
	local beige: Dress.Look = { color = rgb(184, 164, 142), family = "painted_concrete" }
	local door = b.doorU or 0
	local seam = h - 1.95 -- 금속판과 비늘판의 경계
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0.12, b.D, beige)
	Dress.box(
		F,
		"Charcoal",
		(-h + seam) / 2,
		(3.75 + TOP) / 2,
		0.0,
		seam + h,
		TOP - 3.75,
		0.28,
		charcoal
	)
	Dress.box(
		F,
		"Maroon",
		(seam + h) / 2,
		(3.75 + TOP) / 2,
		-0.04,
		h - seam,
		TOP - 3.75,
		0.2,
		maroon
	)
	for _, f in { L, R, B } do
		Dress.wall(f, "Beige", -f.width / 2, f.width / 2, 0, 3.4, 0.12, beige)
		for _, v in { 3.4, 6.8 } do
			Dress.box(f, "Joint", 0, v, 0.01, f.width, 0.05, 0.03, { color = rgb(150, 132, 114) })
		end
	end
	Dress.wall(F, "Granite", -h, h, 0, 3.75, 0.2, granite, {
		{ u0 = -h + 0.45, u1 = door - 1.45, v0 = 0.05, v1 = 2.75 },
		{ u0 = door - 0.95, u1 = seam - 0.55, v0 = 0.02, v1 = 2.75 },
		{ u0 = seam - 0.05, u1 = seam + 1.15, v0 = 0.02, v1 = 2.6 },
	})
	local teal = rgb(30, 74, 70)
	-- 신경북디자인: 어두운 유리와 붙임글
	local g0, g1 = door + 0.95, seam - 0.55
	Dress.pane(F, (g0 + g1) / 2, 1.4, g1 - g0, 2.7, teal, 0.35)
	for _, u in { g0, (g0 + g1) / 2, g1 } do
		Dress.box(F, "ShopMullion", u, 1.4, 0.1, 0.07, 2.7, 0.08, { color = INK, material = METAL })
	end
	Dress.sign(F, g0 + 0.62, 1.2, 0.12, 1.0, 0.75, rgb(96, 196, 226), {
		{ text = "2호점 입점예정", color = INK, y = 0.16, sy = 0.24, thick = 0.02 },
		{
			text = "문구야",
			color = rgb(244, 220, 70),
			y = 0.62,
			sy = 0.4,
			stroke = INK,
			thick = 0.04,
		},
	})
	Dress.sign(F, g1 - 0.6, 0.95, 0.12, 0.7, 1.0, rgb(238, 206, 214), {
		{ text = "사회적기업", color = rgb(120, 60, 90), y = 0.62, sy = 0.2 },
		{ text = "Se", color = rgb(220, 80, 120), y = 0.3, sy = 0.32 },
	})
	local sw = seam - 0.35 - (door - 1.1)
	local su = (seam - 0.35 + door - 1.1) / 2
	Dress.box(
		F,
		"SignCase",
		su,
		3.32,
		0.3,
		sw + 0.08,
		1.1,
		0.2,
		{ color = rgb(206, 208, 210), material = METAL }
	)
	Dress.sign(F, su, 3.32, 0.42, sw, 1.02, rgb(240, 238, 236), {
		{ text = "✖", color = rgb(150, 36, 50), x = 0.24, sx = 0.14, sy = 0.6 },
		{
			text = "신경북디자인(주)",
			color = INK,
			x = 0.6,
			sx = 0.5,
			y = 0.42,
			sy = 0.4,
			thick = 0.02,
		},
		{
			text = "NEW GYEONGBUK Design",
			color = rgb(70, 72, 76),
			x = 0.6,
			sx = 0.46,
			y = 0.74,
			sy = 0.18,
		},
	})
	-- 김은영 영어
	local e0, e1 = -h + 0.45, door - 1.45
	Dress.pane(F, (e0 + e1) / 2, 1.4, e1 - e0, 2.7, teal, 0.35)
	for i = 0, 4 do
		Dress.box(
			F,
			"ShopMullion",
			e0 + (e1 - e0) * i / 4,
			1.4,
			0.1,
			0.07,
			2.7,
			0.08,
			{ color = INK, material = METAL }
		)
	end
	for i, t in
		{
			"초등\nBeginner\nIntermediate\nAdvanced",
			"김은영어",
			"중등\n내신 · 독해\n문법",
		}
	do
		Dress.sign(
			F,
			e0 + (e1 - e0) * (i - 0.5) / 4,
			0.8,
			0.12,
			(e1 - e0) / 4 - 0.12,
			1.3,
			rgb(240, 240, 240),
			{ { text = t, color = rgb(70, 72, 78), sy = 0.6 } }
		)
	end
	Dress.box(
		F,
		"SignCase",
		(e0 + e1) / 2,
		3.32,
		0.28,
		e1 - e0 + 0.1,
		0.95,
		0.18,
		{ color = rgb(214, 214, 224), material = METAL }
	)
	Dress.sign(F, (e0 + e1) / 2, 3.32, 0.39, e1 - e0, 0.88, rgb(240, 240, 248), {
		{ text = "김은", color = INK, x = 0.6, sx = 0.2, sy = 0.56, thick = 0.02 },
		{ text = "영어", color = INK, x = 0.88, sx = 0.2, sy = 0.56, thick = 0.02 },
		{ text = "❀", color = rgb(110, 150, 70), x = 0.74, sx = 0.1, sy = 0.6 },
		{ text = "영어교습소", color = rgb(90, 92, 98), x = 0.18, sx = 0.24, sy = 0.24 },
	})
	-- 오른쪽 주민 출입문
	Dress.box(
		F,
		"StairDoor",
		seam + 0.55,
		1.3,
		0.06,
		1.2,
		2.55,
		0.05,
		{ color = teal, reflect = 0.12 }
	)
	Dress.box(
		F,
		"DoorHandle",
		seam + 0.2,
		1.3,
		0.12,
		0.04,
		0.8,
		0.05,
		{ color = rgb(206, 208, 210), material = METAL }
	)
	Dress.plate(F, seam - 0.3, "8")
	-- 위층: 세로 이음매, 흰 창
	for u = -h + 0.55, seam - 0.1, 0.62 do
		Dress.box(F, "SeamRib", u, (3.75 + TOP) / 2, 0.15, 0.03, TOP - 3.75, 0.05, charcoal)
	end
	for i = 0, 11 do
		for _, s in { -1, 1 } do
			local line = Dress.box(
				F,
				"Scale",
				(seam + h) / 2,
				4.3 + i * 0.52,
				0.065,
				2.5,
				0.02,
				0.01,
				{ color = rgb(48, 26, 30) }
			)
			line.CFrame *= CFrame.Angles(0, 0, s * 0.72)
			line.Size = Vector3.new(line.Size.X * 0.98, line.Size.Y, line.Size.Z)
		end
	end
	local blue = rgb(52, 120, 196)
	for _, v in { 5.6, 8.7 } do
		Dress.window(F, 1.5, v, 3.0, 1.5, { frame = WHITE, glass = blue, w = 0.14, cols = 3 })
		Dress.window(F, -3.6, v, 2.6, 1.5, { frame = WHITE, glass = rgb(88, 92, 96), w = 0.14 })
		for _, u in { seam + 0.5, seam + 1.35 } do
			Dress.window(
				F,
				u,
				v - 0.4,
				0.45,
				1.5,
				{ frame = WHITE, glass = blue, w = 0.06, cols = 1 }
			)
		end
		for _, f in { L, R } do
			for _, u in { -4.0, -0.5, 3.4 } do
				Dress.window(
					f,
					u,
					v,
					1.4,
					1.1,
					{ frame = rgb(60, 62, 66), glass = rgb(74, 100, 106) }
				)
			end
		end
		Dress.window(B, 0, v, 2.4, 1.3, { frame = rgb(60, 62, 66), glass = rgb(74, 100, 106) })
	end
	Dress.parapet(b, TOP, 0.35, charcoal, rgb(50, 52, 56))
end

-- 11 루미누아: 모퉁이 미용실, 회색 돌판 3층
Gangnam7["강남7길 11"] = function(model: Model)
	local front = model:FindFirstChild("ShopFloor")
	local w = if front and front:IsA("BasePart") then front.Size.X / 3.5714 else 11.3
	local b = Dress.open(model, { doorAt = w / 2 - 1.35 })
	if not b then
		return
	end
	-- 정면은 서쪽 골목, 오른쪽 면이 남쪽 강남7길이다
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.4
	local grey: Dress.Look = { color = rgb(150, 150, 152), family = "granite_panel" }
	local trim = rgb(50, 54, 60)
	local glass = rgb(70, 104, 112)
	local door = b.doorU or 4.3
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, grey)
	Dress.wall(F, "Grey", -h, h, 0, 3.4, 0.14, grey, {
		{ u0 = -2.9, u1 = door - 1.25, v0 = 0.1, v1 = 2.75 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	Dress.wall(R, "Grey", -k, k, 0, 3.4, 0.14, grey, {
		{ u0 = -k + 0.35, u1 = -k + 2.9, v0 = 0.1, v1 = 2.75 },
		{ u0 = -k + 3.5, u1 = k - 0.9, v0 = 0.1, v1 = 2.75 },
	})
	for _, f in { L, B } do
		Dress.wall(f, "Grey", -f.width / 2, f.width / 2, 0, 3.4, 0.12, grey)
	end
	for _, f in { F, R, L, B } do
		for _, v in { 3.4, 4.25, 5.1, 7.0, 7.85, 9.7 } do
			Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.035, 0.02, { color = rgb(96, 96, 100) })
		end
	end
	-- 어두운 유리와 검은 틀
	local function glazing(f: Dress.Face, u0: number, u1: number, n: number)
		Dress.pane(f, (u0 + u1) / 2, 1.42, u1 - u0, 2.65, rgb(52, 58, 62), 0.45)
		for i = 0, n do
			Dress.box(
				f,
				"ShopMullion",
				u0 + (u1 - u0) * i / n,
				1.42,
				0.1,
				0.08,
				2.65,
				0.09,
				{ color = INK, material = METAL }
			)
		end
		for _, v in { 0.12, 2.2, 2.74 } do
			Dress.box(
				f,
				"ShopMullion",
				(u0 + u1) / 2,
				v,
				0.1,
				u1 - u0,
				0.07,
				0.09,
				{ color = INK, material = METAL }
			)
		end
	end
	glazing(F, -2.9, door - 1.25, 2)
	glazing(R, -k + 0.35, -k + 2.9, 2)
	glazing(R, -k + 3.5, k - 0.9, 3)
	local span = (k - 0.9) - (-k + 3.5)
	for i, t in { "LUMINØIR\nby YEON", "루미누아", "LUMINØIR\nby YEON" } do
		Dress.sign(
			R,
			-k + 3.5 + span * (i - 0.5) / 3,
			1.45,
			0.13,
			1.3,
			0.5,
			nil,
			{ { text = t, color = WHITE, sy = 0.9 } }
		)
	end
	Dress.sign(
		F,
		-1.2,
		1.5,
		0.13,
		1.4,
		0.5,
		nil,
		{ { text = "루미누아\nLUMINØIR", color = WHITE, sy = 0.9 } }
	)
	-- 천장 줄조명과 창가 화분
	for i = 0, 2 do
		Dress.box(
			R,
			"LineLight",
			-k + 4.6 + i * 2.2,
			2.62,
			-0.6,
			1.8,
			0.05,
			0.05,
			{ color = rgb(255, 246, 226), material = Enum.Material.Neon }
		)
	end
	for i = 0, 4 do
		local u = -k + 3.9 + i * 0.42
		Dress.box(R, "PlantPot", u, 0.28, -0.16, 0.2, 0.24, 0.2, { color = rgb(228, 226, 220) })
		Dress.box(
			R,
			"PotShrub",
			u,
			0.55,
			-0.16,
			0.24,
			0.36,
			0.24,
			{ color = rgb(72, 118, 70), material = Enum.Material.LeafyGrass }
		)
	end
	-- 모퉁이를 감싸는 검은 간판
	Dress.box(
		F,
		"BlackFascia",
		h - 1.6,
		3.1,
		0.3,
		3.4,
		0.75,
		0.34,
		{ color = rgb(24, 24, 28), material = METAL }
	)
	Dress.box(
		R,
		"BlackFascia",
		-k + 1.5,
		3.1,
		0.3,
		3.2,
		0.75,
		0.34,
		{ color = rgb(24, 24, 28), material = METAL }
	)
	for _, s in { { F, h - 1.6 }, { R, -k + 1.5 } } :: { any } do
		Dress.sign(s[1], s[2], 3.1, 0.49, 3.0, 0.62, nil, {
			{
				text = "LUMINØIR",
				color = rgb(214, 206, 246),
				x = 0.36,
				sx = 0.66,
				sy = 0.86,
				thick = 0.02,
			},
			{ text = "by YEON", color = WHITE, x = 0.86, y = 0.56, sx = 0.24, sy = 0.44 },
		})
	end
	Dress.box(
		F,
		"TileFloor",
		door,
		0.03,
		0.7,
		2.6,
		0.05,
		1.3,
		{ color = rgb(208, 206, 200), family = "tile_large" }
	)
	Dress.awning(F, -3.9, 2.7, 1.6, 0.8, 0.3, INK)
	Dress.sign(
		F,
		-5.0,
		1.75,
		0.16,
		1.1,
		1.0,
		rgb(34, 104, 140),
		{ { text = "코치영어", color = WHITE, sy = 0.5, thick = 0.02 } }
	)
	Dress.sign(
		F,
		-5.0,
		0.75,
		0.16,
		1.1,
		0.8,
		rgb(236, 234, 220),
		{ { text = "초·중\n전문", color = rgb(40, 60, 110), sy = 0.8, thick = 0.02 } }
	)
	-- 위층: 장식 살창, 큰 창과 돌 창대
	local function slits(f: Dress.Face, u: number, v: number)
		Dress.box(f, "SlitDark", u, v, 0.02, 0.55, 1.3, 0.05, { color = rgb(34, 38, 44) })
		for i = 0, 3 do
			Dress.box(
				f,
				"SlitBar",
				u - 0.21 + i * 0.14,
				v,
				0.06,
				0.05,
				1.3,
				0.05,
				{ color = trim, material = METAL }
			)
		end
		for _, s in { -0.72, 0.72 } do
			Dress.box(
				f,
				"SlitCap",
				u,
				v + s,
				0.06,
				0.85,
				0.16,
				0.14,
				{ color = trim, family = "granite_panel" }
			)
		end
	end
	for _, v in { 5.8, 8.9 } do
		slits(R, -k + 1.0, v)
		slits(R, -k + 2.2, v)
		slits(F, h - 1.0, v)
		Dress.window(R, -k + 5.4, v, 2.0, 1.4, { frame = trim, glass = glass, sill = trim })
		Dress.window(R, k - 1.9, v, 1.9, 1.4, { frame = trim, glass = glass, sill = trim })
		Dress.window(F, 1.9, v, 1.5, 1.3, { frame = trim, glass = glass, sill = trim })
		Dress.window(F, -1.7, v, 1.5, 1.3, { frame = trim, glass = glass, sill = trim })
		for _, u in { -2.8, 0.4, 3.4 } do
			Dress.window(L, u, v, 1.3, 1.1, { frame = trim, glass = glass, sill = trim })
			Dress.window(B, u, v, 1.3, 1.1, { frame = trim, glass = glass, sill = trim })
		end
	end
	Dress.box(
		F,
		"StairGlass",
		-h + 1.0,
		6.9,
		0.05,
		1.4,
		6.4,
		0.05,
		{ color = rgb(112, 168, 184), reflect = 0.24 }
	)
	for v = 3.8, 10, 1.2 do
		Dress.box(
			F,
			"StairBar",
			-h + 1.0,
			v,
			0.09,
			1.4,
			0.06,
			0.06,
			{ color = trim, material = METAL }
		)
	end
	Dress.sign(
		R,
		-k + 4.95,
		5.8,
		0.13,
		0.9,
		1.25,
		WHITE,
		{ { text = "영어", color = rgb(214, 60, 120), sy = 0.5, thick = 0.03 } }
	)
	Dress.sign(
		F,
		-h + 1.0,
		4.4,
		0.13,
		1.1,
		0.6,
		rgb(120, 190, 214),
		{ { text = "초·중", color = WHITE, sy = 0.8, thick = 0.03, stroke = rgb(30, 80, 120) } }
	)
	local banner = Dress.sign(R, 2.0, 4.45, 0.14, 4.4, 0.95, rgb(28, 84, 164), {
		{
			text = "코치쌤\n영어",
			color = rgb(196, 226, 70),
			x = 0.17,
			sx = 0.26,
			sy = 0.82,
			thick = 0.03,
			stroke = INK,
		},
		{
			text = "신입생 모집",
			color = rgb(248, 90, 160),
			x = 0.64,
			sx = 0.62,
			sy = 0.66,
			thick = 0.04,
			stroke = WHITE,
		},
	})
	banner.CFrame *= CFrame.Angles(0, 0, -0.03)
	roundBlade(R, k - 0.45, 3.05, 0.78, rgb(26, 26, 30), {
		{ text = "미용실", color = WHITE, y = 0.3, sy = 0.44, thick = 0.02 },
		{ text = "루미누아", color = WHITE, y = 0.76, sy = 0.24 },
	})
	Dress.parapet(b, TOP, 0.5, grey, rgb(110, 112, 116))
	Dress.plate(F, door - 1.1, "11")
end

return Gangnam7
