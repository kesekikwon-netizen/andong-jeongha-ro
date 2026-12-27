--!strict
-- 강남2길 60-16: 남동쪽 모서리를 깎은 짙은 벽돌 건물. 1층은 갈색 벽돌에 베이커리 카페, 남쪽 면에 주차장 입구.
-- 근거: 네이버 거리뷰 (395,-163) 북서쪽 화면, (398,-157) 서쪽 화면 2026-04.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local V = Vector3.new
local UP = V(0, 1, 0)
local rgb = Color3.fromRGB
local METAL = Enum.Material.Metal

local CENTER, YAW = V(379.6, 0, -178.5), math.rad(7)
local W, D, CUT = 17.4, 25.8, 5 -- 동서 폭, 남북 길이, 깎은 모서리
local GROUND, TOP = 4.3, 24

local DARK: Dress.Look = { color = rgb(74, 68, 66), family = "brick_red" }
local BROWN: Dress.Look = { color = rgb(112, 80, 64), family = "brick_red" }
local RELIEF: Dress.Look = { color = rgb(60, 55, 54), family = "brick_red" }
local BLACK: Dress.Look = { color = rgb(32, 33, 36), material = METAL }
local GLASS, SASH = rgb(40, 58, 70), rgb(30, 31, 34)
local WHITE = rgb(240, 238, 232)

return function(district: Instance): number
	local model = district:FindFirstChild("강남2길 60-16")
	if not model then
		return 0
	end
	model:ClearAllChildren()
	local folder = Instance.new("Folder")
	folder.Name = "Landmark"
	folder.Parent = model
	local base = CFrame.new(CENTER * SPM) * CFrame.Angles(0, YAW, 0)
	local function face(x: number, z: number, n: Vector3, width: number): Dress.Face
		local cf = CFrame.fromMatrix(V(x, 0, z) * SPM, UP:Cross(n), UP, n)
		return { cf = base * cf, width = width, parent = folder }
	end
	local E = face(W / 2, 0, V(1, 0, 0), D)
	local S = face(0, D / 2, V(0, 0, 1), W)
	local N = face(0, -D / 2, V(0, 0, -1), W)
	local B = face(-W / 2, 0, V(-1, 0, 0), D)
	local C = Dress.cutMass(E, "Body", -D / 2, D / 2, 0, TOP, W, CUT, DARK)

	-- 1층 갈색 벽돌 옷과 그 위의 검은 띠
	local eastMid, eastLen = CUT / 2, D - CUT
	local southMid, southLen = -CUT / 2, W - CUT
	Dress.box(E, "Brown1F", eastMid, GROUND / 2, 0.06, eastLen, GROUND, 0.12, BROWN)
	Dress.box(S, "Brown1F", southMid, GROUND / 2, 0.06, southLen, GROUND, 0.12, BROWN)
	-- 모서리 면은 유리와 문 자리를 비운다: 왼쪽·오른쪽 기둥, 간판 뒤, 창 아래
	local half = C.width / 2
	for _, r in
		{
			{ -half, -3.05, 0, GROUND },
			{ 3.32, half, 0, GROUND },
			{ -3.05, 3.32, 3.07, GROUND },
			{ -1.65, 3.32, 0, 0.44 },
		}
	do
		Dress.box(
			C,
			"Brown1F",
			(r[1] + r[2]) / 2,
			(r[3] + r[4]) / 2,
			0.06,
			r[2] - r[1],
			r[4] - r[3],
			0.12,
			BROWN
		)
	end
	for _, r in { { E, eastMid, eastLen }, { S, southMid, southLen }, { C, 0, C.width } } :: { any } do
		Dress.box(r[1], "BlackBelt", r[2], GROUND + 0.05, 0.1, r[3], 0.14, 0.24, BLACK)
		Dress.box(r[1], "RoofRim", r[2], TOP + 0.35, -0.1, r[3], 0.7, 0.35, DARK)
	end
	for _, f in { N, B } do
		Dress.box(f, "RoofRim", 0, TOP + 0.35, -0.15, f.width, 0.7, 0.3, DARK)
	end

	-- 층마다 검은 창틀의 네모 창, 창 사이의 골진 벽돌
	local win = { frame = SASH, glass = GLASS, cols = 2, rows = 1 }
	for k = 0, 6 do
		local v = 5.95 + k * 2.75
		for _, u in { -1.75, 1.75 } do
			Dress.window(C, u, v, 1.75, 1.5, win)
		end
		for i = 0, 3 do
			Dress.window(S, southMid - 4.4 + i * 2.95, v, 1.4, 1.5, win)
		end
		for i = 0, 5 do
			Dress.window(E, eastMid - 8.6 + i * 3.44, v, 1.5, 1.5, win)
		end
		if k < 6 then
			Dress.box(C, "BrickRelief", 0, v + 1.38, 0.03, C.width - 0.5, 0.9, 0.06, RELIEF)
		end
	end
	for k = 0, 6, 2 do
		for i = 0, 3 do
			Dress.window(
				N,
				-6 + i * 4,
				5.95 + k * 2.75,
				1.2,
				1.1,
				{ frame = SASH, glass = GLASS, cols = 1, rows = 1 }
			)
		end
	end

	-- 모서리 카페: 큰 간판, 통유리, 유리문, 꽃 상자
	Dress.sign(C, 0.1, 3.72, 0.2, 5.0, 1.1, rgb(38, 34, 33), {
		{ text = "WOO'Z", color = WHITE, y = 0.38, sy = 0.72 },
		{ text = "COFFEE & BAKERY CAFE", color = WHITE, y = 0.86, sy = 0.2 },
	})
	Dress.window(
		C,
		0.85,
		1.75,
		4.9,
		2.6,
		{ frame = SASH, glass = rgb(36, 44, 50), cols = 5, rows = 2 }
	)
	Dress.window(
		C,
		-2.35,
		1.5,
		1.35,
		2.9,
		{ frame = SASH, glass = rgb(30, 40, 48), cols = 1, rows = 1 }
	)
	Dress.box(C, "DoorStep", -2.35, 0.08, 0.6, 1.8, 0.16, 0.9, BROWN, true)
	Dress.box(C, "FlowerBox", 0.85, 0.36, 0.28, 4.8, 0.2, 0.24, { color = rgb(66, 46, 38) })
	for i = 0, 6 do
		Dress.box(C, "Flowers", -1.2 + i * 0.68, 0.54, 0.28, 0.34, 0.2, 0.2, {
			color = if i % 3 == 0
				then rgb(226, 190, 60)
				elseif i % 3 == 1 then rgb(206, 84, 96)
				else rgb(96, 128, 70),
			material = Enum.Material.Grass,
		})
	end
	Dress.sign(C, -0.5, 2.0, 0.14, 1.6, 0.6, WHITE, {
		{ text = "우즈에는\n버터떡도 있어요", color = rgb(40, 40, 42) },
	})
	-- 동쪽 벽의 흰 글자
	Dress.sign(E, -D / 2 + CUT + 3.2, 1.9, 0.14, 3.0, 0.8, nil, {
		{ text = "WOO'Z", color = WHITE, sy = 0.9 },
	})

	-- 남쪽: 주차장 입구 둘과 문, 작은 간판, 튀어나온 간판
	for _, r in { { southMid + 2.4, 4.6 }, { southMid - 2.9, 3.0 } } do
		Dress.box(S, "GarageMouth", r[1], 1.55, 0.1, r[2], 3.1, 0.1, { color = rgb(24, 24, 26) })
		Dress.box(S, "GarageHead", r[1], 3.16, 0.14, r[2] + 0.2, 0.16, 0.16, BLACK)
	end
	Dress.sign(S, southMid - 5.3, 2.7, 0.16, 1.3, 1.2, rgb(38, 34, 33), {
		{ text = "WOO'Z", color = WHITE, y = 0.3, sy = 0.36 },
		{ text = "HOTEL", color = WHITE, y = 0.72, sy = 0.3 },
	})
	Dress.blade(S, southMid + southLen / 2 - 0.5, 5.5, 0.9, 1.7, rgb(40, 40, 42), {
		{ text = "WOO'Z", color = WHITE, y = 0.25, sy = 0.24 },
	})
	return 1
end
