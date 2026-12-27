--!strict
-- 강남5길 5(강남5길·충효로 네거리 북서쪽): 3층 회색 석재 상가(실내골프연습장, 1층 노래광장 싱가폴),
-- 그 서쪽의 짙은 돌 계단탑과 파란 유리 띠, 더 서쪽의 검은 단층(PC방).
-- 근거: 네이버 거리뷰 (434,-60) 북·서쪽 화면, (424,-59) 북쪽 화면, (453,-83) 서쪽 화면 2026-04.
-- 후보 이름이 적힌 선거 현수막은 옮기지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local V = Vector3.new
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local METAL = Enum.Material.Metal

local STONE: Dress.Look = { color = rgb(150, 148, 144), family = "granite_panel" }
local BASALT: Dress.Look = { color = rgb(84, 86, 92), family = "granite_panel" }
local BLACK: Dress.Look = { color = rgb(34, 35, 40), material = METAL }
local JOINT: Dress.Look = { color = rgb(118, 116, 112) }
local STEEL: Dress.Look = { color = rgb(170, 174, 178), material = METAL }
local GLASS = rgb(34, 66, 88)
local SASH = rgb(38, 44, 50)
local WHITE, INK = rgb(244, 244, 242), rgb(28, 30, 36)

local WEST, EAST, SOUTH, NORTH = 400.8, 440.6, -71.2, -100.2
local TOWER0, TOWER1 = 414.6, 421.4 -- 계단탑
local TOP, TOWER_TOP, LOW = 12.6, 14.4, 4.6

return function(district: Instance): number
	local model = district:FindFirstChild("강남5길 5")
	if not model then
		return 0
	end
	model:ClearAllChildren()
	local folder = Instance.new("Folder")
	folder.Name = "Landmark"
	folder.Parent = model
	local function face(x: number, z: number, n: Vector3, width: number): Dress.Face
		return {
			cf = CFrame.fromMatrix(V(x, 0, z) * SPM, UP:Cross(n), UP, n),
			width = width,
			parent = folder,
		}
	end
	local wide = EAST - TOWER1
	local deep = SOUTH - NORTH
	local midZ = (SOUTH + NORTH) / 2
	local S = face((TOWER1 + EAST) / 2, SOUTH, V(0, 0, 1), wide)
	local E = face(EAST, midZ, V(1, 0, 0), deep)
	local N = face((TOWER1 + EAST) / 2, NORTH, V(0, 0, -1), wide)
	local T = face((TOWER0 + TOWER1) / 2, SOUTH + 0.9, V(0, 0, 1), TOWER1 - TOWER0)
	local L = face((WEST + TOWER0) / 2, SOUTH, V(0, 0, 1), TOWER0 - WEST)
	local W = face(TOWER1, midZ, V(-1, 0, 0), deep)

	-- 덩어리 셋
	Dress.mass(S, "Main", -wide / 2, wide / 2, 0, TOP, 0, deep, STONE).CanCollide = true
	Dress.mass(T, "Tower", -T.width / 2, T.width / 2, 0, TOWER_TOP, 0, 11, BASALT).CanCollide = true
	Dress.mass(L, "LowShop", -L.width / 2, L.width / 2, 0, LOW, 0, 18, BASALT).CanCollide = true
	Dress.box(S, "RoofRim", 0, TOP + 0.2, -0.2, wide + 0.2, 0.4, 0.5, STONE)
	Dress.box(E, "RoofRim", 0, TOP + 0.2, -0.2, deep + 0.2, 0.4, 0.5, STONE)
	Dress.box(L, "LowRim", 0, LOW + 0.45, -0.3, L.width, 0.9, 0.5, STONE)
	-- 돌판 줄눈
	for _, v in { 4.2, 5.3, 7.9, 9.0, 11.9 } do
		Dress.box(S, "Joint", 0, v, 0.01, wide, 0.03, 0.03, JOINT)
		Dress.box(E, "Joint", 0, v, 0.01, deep, 0.03, 0.03, JOINT)
	end

	-- 남쪽: 3층 띠창 위의 흰 글씨, 2층 띠창과 하트 무늬 가림막
	local blue = { frame = SASH, glass = GLASS, cols = 8, rows = 2 }
	Dress.window(S, -0.6, 10.4, 14.6, 2.1, blue)
	Dress.window(S, 1.4, 6.6, 11.8, 2.0, { frame = SASH, glass = GLASS, cols = 6, rows = 1 })
	Dress.window(S, -7.6, 6.6, 2.6, 2.0, { frame = SASH, glass = GLASS, cols = 2, rows = 1 })
	Dress.sign(S, -1.6, 10.6, 0.16, 10.4, 1.25, nil, {
		{ text = "실내골프연습장", color = WHITE, sy = 0.95 },
	})
	for i = 0, 2 do
		Dress.box(
			S,
			"Frosted",
			2.7 + i * 1.95,
			6.6,
			0.07,
			1.75,
			1.8,
			0.03,
			{ color = rgb(206, 212, 214) }
		)
	end
	Dress.sign(S, 1.6, 4.55, 0.2, 14.4, 1.2, rgb(26, 58, 104), {
		{ text = "노래광장", color = rgb(236, 92, 84), x = 0.32, sx = 0.4, sy = 0.7 },
		{ text = "싱가폴", color = WHITE, x = 0.72, sx = 0.4, sy = 0.86 },
	})
	Dress.box(S, "ShopPoster", 0.6, 2.2, 0.06, 9.2, 3.0, 0.06, { color = rgb(44, 32, 74) })
	Dress.box(S, "PinkDoor", 6.6, 2.0, 0.08, 2.6, 3.4, 0.08, { color = rgb(206, 132, 158) })
	-- 실외기 줄(두 줄로 쌓여 있다)
	for i = 0, 7 do
		for k = 0, if i % 3 == 1 then 1 else 0 do
			local u = -8.4 + i * 1.25
			Dress.box(
				S,
				"AcUnit",
				u,
				0.55 + k * 0.82,
				0.75,
				1.0,
				0.76,
				0.42,
				{ color = rgb(214, 214, 208) }
			)
			local fan =
				Dress.box(S, "AcFan", u - 0.12, 0.55 + k * 0.82, 0.97, 0.03, 0.56, 0.56, BLACK)
			fan.Shape = Enum.PartType.Cylinder
			fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		end
	end

	-- 동쪽(충효로): 띠창, 스크린 골프, 검은 1층
	Dress.window(E, -6.4, 10.2, 12.4, 1.7, { frame = SASH, glass = GLASS, cols = 6, rows = 1 })
	Dress.window(E, 7.6, 10.2, 8.4, 1.7, { frame = SASH, glass = GLASS, cols = 4, rows = 1 })
	for i = 0, 3 do
		Dress.window(
			E,
			-10.6 + i * 5.2,
			6.6,
			4.2,
			2.1,
			{ frame = SASH, glass = GLASS, cols = 3, rows = 1 }
		)
	end
	Dress.sign(E, -6.4, 10.4, 0.16, 10.2, 1.15, nil, {
		{ text = "실내골프연습장", color = WHITE, sy = 0.95 },
	})
	Dress.sign(E, 8.4, 11.95, 0.2, 8.2, 1.0, rgb(36, 38, 44), {
		{ text = "스크린 GOLF", color = WHITE, sy = 0.8 },
	})
	Dress.box(E, "Black1F", 0, 1.95, 0.06, deep - 0.6, 3.7, 0.12, BLACK)
	Dress.sign(E, -6.8, 4.45, 0.24, 13.4, 1.15, rgb(26, 58, 104), {
		{ text = "노래광장", color = rgb(236, 206, 110), sy = 0.8 },
	})
	Dress.sign(E, 6.8, 4.55, 0.24, 13.0, 1.3, rgb(30, 34, 40), {
		{ text = "싱가폴", color = rgb(238, 226, 196), sy = 0.88 },
	})
	for _, u in { -10.6, -2.8 } do
		Dress.sign(E, u, 2.2, 0.15, 2.4, 1.5, rgb(22, 24, 30), {
			{ text = "노래방", color = rgb(220, 70, 64), y = 0.3, sy = 0.36 },
			{ text = "MUSIC TOWN", color = WHITE, y = 0.7, sy = 0.2 },
		})
	end
	Dress.window(E, -6.7, 1.7, 1.8, 3.0, { frame = SASH, glass = GLASS, cols = 2, rows = 1 })
	Dress.box(E, "GlowPane", 3.4, 1.95, 0.14, 4.6, 3.0, 0.05, { color = rgb(214, 158, 110) })
	Dress.box(E, "NightPoster", 9.4, 1.95, 0.14, 6.2, 3.0, 0.05, { color = rgb(58, 40, 92) })
	Dress.box(
		E,
		"Step",
		0,
		0.14,
		0.7,
		deep - 1,
		0.28,
		1.3,
		{ color = rgb(112, 62, 50), family = "brick_red" },
		true
	)

	-- 계단탑: 파란 세로 유리 두 줄
	for _, u in { -2.3, 2.2 } do
		Dress.window(
			T,
			u,
			7.2,
			1.35,
			13.4,
			{ frame = SASH, glass = rgb(28, 70, 104), cols = 1, rows = 7 }
		)
	end
	Dress.box(T, "TowerDoor", 0, 1.35, 0.06, 1.7, 2.6, 0.08, BLACK)
	Dress.box(T, "TowerStep", 0, 0.12, 0.8, 5.2, 0.24, 1.4, STONE, true)
	for _, u in { -1.2, 1.2 } do
		Dress.box(T, "TowerRail", u, 0.75, 1.3, 0.05, 1.0, 0.05, STEEL)
	end
	Dress.box(T, "TowerRail", 0, 1.22, 1.3, 2.4, 0.05, 0.05, STEEL)

	-- 단층 PC방
	Dress.box(L, "PcFront", 0, 1.9, 0.06, L.width - 0.8, 3.5, 0.1, BLACK)
	Dress.window(
		L,
		1.2,
		1.8,
		8.4,
		2.8,
		{ frame = INK, glass = rgb(26, 32, 40), cols = 5, rows = 1 }
	)
	Dress.sign(L, -3.6, 3.95, 0.16, 4.2, 0.9, nil, {
		{ text = "올밴PC", color = rgb(226, 178, 58), sy = 0.95 },
	})
	Dress.window(W, 0, 9.6, 9, 1.4, { frame = SASH, glass = GLASS, cols = 4, rows = 1 })
	-- 북쪽 뒷면
	for _, v in { 6.6, 10.2 } do
		for i = 0, 2 do
			Dress.window(
				N,
				-6 + i * 6,
				v,
				3.2,
				1.4,
				{ frame = SASH, glass = GLASS, cols = 2, rows = 1 }
			)
		end
	end
	Dress.plate(E, 13.6, "5")

	-- 앞마당: 회색과 붉은 보도블록
	local yard = Dress.box(
		S,
		"YardPavers",
		-8,
		0.03,
		4.6,
		32,
		0.06,
		8.4,
		{ color = rgb(126, 120, 114), family = "paving_block" },
		true
	)
	yard.CastShadow = false
	for i = 0, 2 do
		local u = 4 - i * 0.05
		Dress.box(
			S,
			"YardRed",
			u,
			0.065,
			3 + i * 1.5,
			5 - i * 0.6,
			0.012,
			0.5,
			{ color = rgb(116, 62, 58), family = "paving_block" }
		)
	end
	return 1
end
