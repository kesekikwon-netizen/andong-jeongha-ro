--!strict
-- 가게 안 시설물 부품집: 진열대·냉장고·주방·진료대·정비 리프트 등을 실물 치수(m)로 정의한다.
--
-- - 물건 하나는 재질별로 한 번만 UnionAsync 로 합치고 그다음부터 복제한다. 상품 60개가 놓인 진열대도 파트 2~3개다.
-- - 좌표: 원점 = 바닥 중앙, +X 오른쪽, 정면(손님 쪽) = -Z. y 는 물건의 아랫면 높이.
-- - 상표·전화번호는 넣지 않는다. 포장은 색과 띠로만 표현한다.

local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Parent.Parent.Config)
local SchoolProps = require(script.Parent.SchoolProps)

local ShopProps = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB

export type Layer = "P" | "M" | "W" | "G" | "N" | "F"

local LAYERS: { [string]: { material: Enum.Material, transparency: number?, reflectance: number? } } =
	{
		P = { material = Enum.Material.SmoothPlastic },
		M = { material = Enum.Material.Metal, reflectance = 0.06 },
		W = { material = Enum.Material.Wood },
		G = { material = Enum.Material.Glass, transparency = 0.72 },
		N = { material = Enum.Material.Neon },
		F = { material = Enum.Material.SmoothPlastic },
	}

type Kit = {
	box: (Layer, number, number, number, number, number, number, Color3) -> Part,
	cyl: (Layer, number, number, number, number, number, Color3) -> Part, -- 세운 원통: 지름, 높이
	pipe: (Layer, number, number, number, number, number, Color3, string?) -> Part, -- 눕힌 원통
	ball: (Layer, number, number, number, number, Color3) -> Part,
	rng: Random,
}

local STEEL, DARK, WHITE = rgb(196, 200, 204), rgb(44, 46, 50), rgb(240, 240, 238)
local GREY, PINE, OAK, WALNUT =
	rgb(150, 154, 158), rgb(206, 170, 122), rgb(176, 132, 88), rgb(104, 72, 50)
local RED, BLUE, GREEN, YELLOW =
	rgb(196, 48, 42), rgb(42, 92, 168), rgb(58, 136, 82), rgb(236, 192, 62)

local PACK = {
	rgb(206, 58, 48),
	rgb(236, 176, 48),
	rgb(52, 110, 176),
	rgb(72, 146, 84),
	rgb(236, 232, 220),
	rgb(226, 120, 52),
	rgb(126, 74, 48),
	rgb(222, 140, 158),
	rgb(44, 58, 84),
	rgb(150, 190, 206),
}
local DRINK = {
	rgb(168, 206, 224),
	rgb(196, 52, 40),
	rgb(60, 136, 72),
	rgb(232, 148, 44),
	rgb(92, 58, 40),
	rgb(238, 224, 160),
	rgb(56, 88, 160),
	rgb(236, 236, 232),
}

-- ── 상품 줄 ────────────────────────────────────────────────

-- 선반 한 줄: 같은 상품을 2~3개씩 붙여 놓는다. facing = 앞면이 향하는 z 부호.
local function packs(
	k: Kit,
	x0: number,
	x1: number,
	y: number,
	z: number,
	h: number,
	depth: number,
	facing: number
)
	local x = x0
	while x < x1 - 0.06 do
		local w = k.rng:NextNumber(0.09, 0.17)
		local tall = h * k.rng:NextNumber(0.62, 0.94)
		local color = PACK[k.rng:NextInteger(1, #PACK)]
		local band = PACK[k.rng:NextInteger(1, #PACK)]
		for _ = 1, k.rng:NextInteger(1, 3) do
			if x + w > x1 then
				break
			end
			k.box("P", x + w / 2, y, z, w - 0.012, tall, depth, color)
			k.box(
				"P",
				x + w / 2,
				y + tall * 0.45,
				z + facing * depth / 2,
				w - 0.03,
				tall * 0.3,
				0.008,
				band
			)
			x += w
		end
		x += 0.012
	end
end

local function cups(k: Kit, x0: number, x1: number, y: number, z: number, dia: number, h: number)
	local n = math.floor((x1 - x0) / (dia + 0.012))
	for i = 1, n do
		local x = x0 + (x1 - x0) * (i - 0.5) / n
		local color = PACK[(math.floor((i - 1) / 2) * 3 + k.rng:NextInteger(0, 1)) % #PACK + 1]
		k.cyl("P", x, y, z, dia, h, color)
		k.cyl("P", x, y + h, z, dia * 0.96, 0.006, WHITE)
	end
end

local function bottles(k: Kit, x0: number, x1: number, y: number, z: number, h: number)
	local dia = 0.068
	local n = math.floor((x1 - x0) / 0.085)
	local color = DRINK[k.rng:NextInteger(1, #DRINK)]
	for i = 1, n do
		if i % 3 == 1 then
			color = DRINK[k.rng:NextInteger(1, #DRINK)]
		end
		local x = x0 + (x1 - x0) * (i - 0.5) / n
		k.cyl("P", x, y, z, dia, h * 0.74, color)
		k.cyl("P", x, y + h * 0.74, z, dia * 0.5, h * 0.18, color)
		k.cyl("P", x, y + h * 0.92, z, dia * 0.56, h * 0.08, WHITE)
	end
end

local function legs(k: Kit, w: number, d: number, h: number, t: number, layer: Layer, color: Color3)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k.box(layer, sx * (w / 2 - t), 0, sz * (d / 2 - t), t, h, t, color)
		end
	end
end

local function drawers(
	k: Kit,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	n: number,
	color: Color3
)
	for i = 0, n - 1 do
		k.box("P", x, y + h * i / n + 0.01, z, w - 0.02, h / n - 0.02, 0.02, color)
		k.box("M", x, y + h * (i + 0.5) / n, z - 0.02, w * 0.3, 0.015, 0.02, GREY)
	end
end

local function monitor(
	k: Kit,
	x: number,
	y: number,
	z: number,
	w: number,
	facing: number,
	glow: Color3
)
	k.box("P", x, y, z, 0.2, 0.015, 0.16, DARK)
	k.box("P", x, y, z, 0.04, 0.14, 0.03, DARK)
	k.box("P", x, y + 0.1, z, w, w * 0.6, 0.03, DARK)
	k.box("N", x, y + 0.12, z + facing * 0.017, w - 0.04, w * 0.6 - 0.04, 0.004, glow)
end

local DEFS: { [string]: (Kit) -> () } = {}

-- ── 편의점·마트 ────────────────────────────────────────────

local function gondola(style: string)
	return function(k: Kit)
		local w, d, h = 1.2, 0.74, 1.5
		k.box("P", 0, 0, 0, w, 0.12, d, rgb(96, 100, 106))
		k.box("M", 0, 0.12, 0, w - 0.01, h - 0.12, 0.03, rgb(226, 228, 228))
		k.box("M", 0, h, 0, w, 0.03, 0.06, GREY)
		for _, x in { -w / 2 + 0.015, w / 2 - 0.015 } do
			k.box("M", x, 0.12, 0, 0.03, h - 0.12, 0.05, GREY)
		end
		for _, f in { -1, 1 } do
			for i, y in { 0.13, 0.47, 0.8, 1.13 } do
				local depth = if i == 1 then 0.34 else 0.3
				k.box(
					"M",
					0,
					y,
					f * (depth / 2 + 0.015),
					w - 0.02,
					0.022,
					depth,
					rgb(236, 238, 238)
				)
				k.box(
					"P",
					0,
					y - 0.012,
					f * (depth + 0.018),
					w - 0.02,
					0.04,
					0.008,
					if i % 2 == 0 then YELLOW else WHITE
				)
				for t = 0, 4 do
					k.box(
						"P",
						-0.46 + t * 0.23,
						y - 0.006,
						f * (depth + 0.024),
						0.07,
						0.03,
						0.004,
						rgb(250, 250, 250)
					)
				end
				local z = f * (depth - 0.09)
				if style == "cup" and i >= 3 then
					cups(k, -0.57, 0.57, y + 0.022, z, 0.1, 0.12)
					cups(k, -0.57, 0.57, y + 0.148, z, 0.1, 0.11)
				else
					packs(k, -0.58, 0.58, y + 0.022, z, 0.29, 0.14, f)
				end
			end
		end
	end
end
DEFS.gondola1 = gondola("snack")
DEFS.gondola2 = gondola("cup")
DEFS.gondola3 = gondola("home")

-- 진열대 끝 행사 매대: 한 층에 한 가지 상품만 쌓는다
local function endCap(k: Kit)
	k.box("P", 0, 0, 0, 0.74, 0.12, 0.36, rgb(96, 100, 106))
	k.box("M", 0, 0.12, 0.165, 0.74, 1.38, 0.03, rgb(226, 228, 228))
	k.box("P", 0, 1.5, 0.05, 0.74, 0.2, 0.05, RED)
	k.box("P", 0, 1.55, 0.022, 0.6, 0.1, 0.006, YELLOW)
	for i, y in { 0.12, 0.55, 0.98 } do
		if i > 1 then
			k.box("M", 0, y, 0, 0.72, 0.022, 0.32, rgb(236, 238, 238))
		end
		k.box("P", 0, y - 0.03, -0.17, 0.3, 0.07, 0.008, YELLOW)
		local color, band = PACK[k.rng:NextInteger(1, 9)], PACK[k.rng:NextInteger(1, 9)]
		for row = 0, 1 do
			for col = -2, 2 do
				local yy = y + 0.024 + row * 0.165
				k.box("P", col * 0.136, yy, -0.03, 0.126, 0.16, 0.2, color)
				k.box("P", col * 0.136, yy + 0.05, -0.132, 0.1, 0.06, 0.006, band)
			end
		end
	end
end

DEFS.endCap1, DEFS.endCap2, DEFS.endCap3 = endCap, endCap, endCap

-- 과일·채소 매대: 비스듬한 나무 상자 넷
DEFS.produce = function(k)
	k.box("W", 0, 0, 0, 1.7, 0.55, 0.85, OAK)
	k.box("W", 0, 0.55, 0.3, 1.7, 0.16, 0.25, OAK)
	local goods = {
		{ rgb(196, 44, 38), 0.085 },
		{ rgb(232, 132, 36), 0.08 },
		{ rgb(222, 196, 92), 0.1 },
		{ rgb(104, 150, 70), 0.13 },
	}
	for i, g in goods do
		local x = (i - 2.5) * 0.42
		for _, sx in { -0.2, 0.2 } do
			k.box("W", x + sx, 0.55, -0.02, 0.015, 0.2, 0.8, PINE)
		end
		k.box("W", x, 0.55, -0.42, 0.4, 0.1, 0.015, PINE)
		k.box("P", x, 0.8, 0.41, 0.2, 0.13, 0.008, YELLOW)
		local dia = g[2] :: number
		local cols = math.floor(0.38 / dia)
		for a = 1, cols do
			for b = 0, 5 do
				if b * dia < 0.76 then
					local z = -0.36 + b * dia
					k.ball(
						"P",
						x + (a - (cols + 1) / 2) * dia,
						0.56 + b * dia * 0.24,
						z,
						dia,
						(g[1] :: Color3):Lerp(WHITE, k.rng:NextNumber(0, 0.12))
					)
				end
			end
		end
	end
end

local function wallShelf(small: boolean)
	return function(k: Kit)
		local w, h = 1.2, 2.1
		k.box("P", 0, 0, 0.2, w, h, 0.03, rgb(232, 234, 234))
		k.box("P", 0, 0, 0, w, 0.12, 0.4, rgb(96, 100, 106))
		k.box("P", 0, h - 0.02, 0.02, w, 0.14, 0.36, if small then rgb(64, 150, 116) else BLUE)
		for _, x in { -w / 2 + 0.012, w / 2 - 0.012 } do
			k.box("P", x, 0, 0.02, 0.024, h, 0.38, WHITE)
		end
		local step = if small then 0.27 else 0.38
		local y = 0.13
		while y < h - 0.25 do
			k.box("M", 0, y, 0.03, w - 0.05, 0.02, 0.34, rgb(236, 238, 238))
			k.box("P", 0, y - 0.01, -0.145, w - 0.05, 0.035, 0.008, WHITE)
			packs(k, -0.57, 0.57, y + 0.02, -0.03, step - 0.06, 0.16, -1)
			y += step
		end
	end
end
DEFS.wallShelf = wallShelf(false)
DEFS.drugShelf = wallShelf(true)

local function cooler(seedShift: number)
	return function(k: Kit)
		local w, h, d = 0.8, 2.12, 0.74
		for _ = 1, seedShift do
			k.rng:NextInteger(1, 9)
		end
		k.box("M", 0, 0, d / 2 - 0.02, w, h, 0.04, rgb(228, 232, 234))
		for _, x in { -w / 2 + 0.02, w / 2 - 0.02 } do
			k.box("M", x, 0, 0, 0.04, h, d, rgb(228, 232, 234))
		end
		k.box("P", 0, 0, 0, w, 0.2, d, rgb(70, 74, 80))
		for i = 0, 5 do
			k.box("P", 0, 0.04 + i * 0.024, -d / 2 - 0.004, w - 0.1, 0.008, 0.01, rgb(30, 32, 36))
		end
		k.box("P", 0, h - 0.22, 0, w, 0.22, d, rgb(36, 84, 150))
		k.box("N", 0, h - 0.18, -d / 2 - 0.004, w - 0.06, 0.13, 0.01, rgb(214, 234, 250))
		k.box("N", 0, h - 0.26, -d / 2 + 0.14, w - 0.12, 0.02, 0.03, rgb(236, 246, 255))
		for i = 0, 4 do
			local y = 0.24 + i * 0.33
			k.box("M", 0, y, 0.02, w - 0.08, 0.012, d - 0.2, rgb(206, 210, 214))
			bottles(k, -0.35, 0.35, y + 0.012, -0.16, 0.25)
			bottles(k, -0.35, 0.35, y + 0.012, -0.06, 0.25)
		end
		-- 유리문 틀과 손잡이
		for _, x in { -w / 2 + 0.03, w / 2 - 0.03 } do
			k.box("P", x, 0.2, -d / 2 - 0.01, 0.05, h - 0.42, 0.035, DARK)
		end
		for _, y in { 0.2, h - 0.27 } do
			k.box("P", 0, y, -d / 2 - 0.01, w, 0.05, 0.035, DARK)
		end
		k.box("M", w / 2 - 0.09, 0.85, -d / 2 - 0.045, 0.025, 0.5, 0.03, STEEL)
		k.box("G", 0, 0.24, -d / 2 - 0.008, w - 0.1, h - 0.5, 0.01, rgb(190, 222, 236))
	end
end
DEFS.cooler1 = cooler(1)
DEFS.cooler2 = cooler(4)
DEFS.cooler3 = cooler(8)

-- 도시락·삼각김밥·샌드위치 오픈 쇼케이스
DEFS.openCase = function(k)
	local w, d, h = 1.5, 0.75, 1.75
	k.box("P", 0, 0, 0, w, 0.35, d, rgb(236, 238, 240))
	k.box("P", 0, 0.04, -d / 2 - 0.004, w - 0.1, 0.1, 0.01, DARK)
	k.box("M", 0, 0.35, d / 2 - 0.03, w, h - 0.35, 0.05, rgb(220, 226, 228))
	k.box("P", 0, h, 0.12, w, 0.16, d - 0.24, rgb(58, 140, 96))
	k.box("N", 0, h - 0.03, -0.08, w - 0.1, 0.025, 0.04, rgb(255, 250, 236))
	for _, x in { -w / 2 + 0.02, w / 2 - 0.02 } do
		k.box("P", x, 0.35, 0.06, 0.03, h - 0.35, d - 0.14, WHITE)
	end
	for i, y in { 0.36, 0.72, 1.05, 1.36 } do
		local depth = 0.62 - i * 0.07
		local z = d / 2 - 0.05 - depth / 2
		k.box("M", 0, y, z, w - 0.08, 0.018, depth, STEEL)
		k.box("P", 0, y - 0.01, z - depth / 2 - 0.004, w - 0.08, 0.04, 0.008, YELLOW)
		local front = z - depth / 2 + 0.1
		if i == 1 then
			for n = 0, 5 do -- 도시락: 검은 통, 흰 밥, 반찬 칸
				local x = -0.6 + n * 0.24
				k.box("P", x, y + 0.02, front + 0.05, 0.21, 0.045, 0.17, DARK)
				k.box("P", x - 0.05, y + 0.062, front + 0.05, 0.09, 0.008, 0.14, rgb(250, 248, 240))
				k.box("P", x + 0.05, y + 0.062, front + 0.01, 0.08, 0.01, 0.06, rgb(190, 84, 40))
				k.box("P", x + 0.05, y + 0.062, front + 0.09, 0.08, 0.01, 0.05, rgb(96, 142, 60))
			end
		elseif i == 2 then
			for n = 0, 8 do -- 샌드위치
				local x = -0.62 + n * 0.155
				k.box("P", x, y + 0.02, front, 0.05, 0.13, 0.13, rgb(240, 214, 160))
				k.box(
					"P",
					x + 0.034,
					y + 0.02,
					front,
					0.018,
					0.125,
					0.125,
					if n % 2 == 0 then rgb(120, 172, 72) else rgb(226, 120, 110)
				)
				k.box("P", x + 0.066, y + 0.02, front, 0.045, 0.13, 0.13, rgb(240, 214, 160))
			end
		else
			for n = 0, 9 do -- 삼각김밥
				local x = -0.63 + n * 0.14
				k.box("P", x, y + 0.02, front, 0.1, 0.05, 0.05, rgb(30, 34, 32))
				k.box("P", x, y + 0.07, front, 0.07, 0.03, 0.05, rgb(246, 244, 236))
				k.box(
					"P",
					x,
					y + 0.1,
					front,
					0.035,
					0.02,
					0.05,
					if n % 3 == 0 then RED elseif n % 3 == 1 then YELLOW else GREEN
				)
			end
		end
	end
end

DEFS.martCounter = function(k)
	local w, d = 2.4, 0.7
	k.box("P", 0, 0, 0, w, 0.92, d, rgb(232, 234, 234))
	k.box("P", 0, 0, -d / 2 - 0.01, w, 0.1, 0.02, DARK)
	k.box("P", 0, 0.92, 0, w + 0.06, 0.04, d + 0.06, rgb(66, 70, 76))
	k.box("P", 0, 0.62, -d / 2 - 0.012, w, 0.16, 0.02, BLUE)
	-- 계산대 앞 껌·초콜릿 걸이
	for i, y in { 0.2, 0.36, 0.5 } do
		k.box("M", -0.55, y, -d / 2 - 0.07, 1.1, 0.012, 0.13, STEEL)
		packs(k, -1.08, -0.02, y + 0.012, -d / 2 - 0.07, 0.11, 0.07, -1)
		_ = i
	end
	-- 포스기, 손님 화면, 카드 단말기, 스캐너
	monitor(k, 0.5, 0.96, 0.05, 0.4, 1, rgb(170, 206, 236))
	k.box("P", 0.5, 1.02, -0.02, 0.24, 0.14, 0.02, DARK)
	k.box("N", 0.5, 1.03, -0.033, 0.2, 0.11, 0.004, rgb(120, 226, 170))
	k.box("P", 0.5, 0.96, 0.24, 0.4, 0.02, 0.14, rgb(60, 62, 66))
	k.box("P", 0.88, 0.96, -0.12, 0.09, 0.05, 0.17, rgb(52, 54, 60))
	k.box("P", 0.88, 1.01, -0.09, 0.07, 0.006, 0.09, rgb(150, 190, 170))
	k.box("P", 0.14, 0.96, 0, 0.09, 0.16, 0.08, rgb(222, 222, 220))
	k.box("N", 0.14, 1.07, -0.042, 0.05, 0.02, 0.004, rgb(255, 60, 50))
	-- 온장고
	k.box("M", -0.85, 0.96, 0.04, 0.46, 0.56, 0.4, rgb(184, 44, 38))
	k.box("N", -0.85, 1.0, -0.165, 0.38, 0.44, 0.006, rgb(255, 214, 150))
	for _, y in { 1.03, 1.17, 1.31 } do
		k.box("M", -0.85, y - 0.012, -0.18, 0.38, 0.01, 0.05, STEEL)
		cups(k, -1.03, -0.67, y, -0.19, 0.055, 0.09)
	end
	k.box("P", -0.42, 0.96, 0.1, 0.2, 0.12, 0.26, rgb(238, 238, 234))
end

DEFS.ramenBar = function(k)
	local w, d = 1.6, 0.6
	k.box("P", 0, 0, 0, w, 0.86, d, rgb(222, 206, 178))
	k.box("P", 0, 0.86, 0, w + 0.04, 0.04, d + 0.04, rgb(66, 58, 50))
	for i = 0, 2 do
		k.box("P", -0.53 + i * 0.53, 0.06, -d / 2 - 0.008, 0.5, 0.76, 0.016, rgb(236, 224, 200))
		k.box("M", -0.34 + i * 0.53, 0.42, -d / 2 - 0.03, 0.015, 0.14, 0.02, GREY)
	end
	-- 전자레인지 두 대
	for i = 0, 1 do
		local y = 0.9 + i * 0.32
		k.box("P", -0.5, y, 0.04, 0.5, 0.3, 0.38, rgb(222, 224, 226))
		k.box("P", -0.55, y + 0.04, -0.155, 0.33, 0.21, 0.01, rgb(28, 30, 34))
		k.box("P", -0.33, y + 0.03, -0.155, 0.1, 0.23, 0.01, rgb(70, 74, 80))
		k.box("N", -0.33, y + 0.2, -0.162, 0.07, 0.03, 0.004, rgb(110, 236, 150))
	end
	-- 온수기와 컵라면
	k.box("M", 0.12, 0.9, 0.06, 0.32, 0.5, 0.34, STEEL)
	k.box("P", 0.12, 1.2, -0.115, 0.26, 0.12, 0.01, DARK)
	k.box("N", 0.05, 1.25, -0.122, 0.03, 0.03, 0.004, RED)
	k.cyl("M", 0.12, 1.02, -0.15, 0.03, 0.1, GREY)
	k.box("M", 0.12, 0.9, -0.17, 0.26, 0.02, 0.14, GREY)
	cups(k, 0.36, 0.76, 0.9, 0.02, 0.11, 0.12)
	cups(k, 0.36, 0.76, 0.9, -0.14, 0.11, 0.12)
	k.box("P", 0.56, 0.9, 0.2, 0.3, 0.14, 0.08, WHITE)
end

DEFS.iceChest = function(k)
	local w, d = 1.35, 0.68
	k.box("P", 0, 0.05, 0, w, 0.72, d, rgb(236, 240, 244))
	k.box("P", 0, 0, 0, w - 0.1, 0.05, d - 0.1, DARK)
	k.box("P", 0, 0.3, -d / 2 - 0.006, w, 0.24, 0.012, rgb(70, 150, 210))
	k.box("P", 0, 0.34, -d / 2 - 0.013, w * 0.5, 0.16, 0.006, WHITE)
	for x = -5, 5 do
		for z = -2, 2 do
			k.box(
				"P",
				x * 0.115,
				0.77,
				z * 0.115,
				0.1,
				0.05 + k.rng:NextNumber(0, 0.03),
				0.09,
				PACK[k.rng:NextInteger(1, #PACK)]
			)
		end
	end
	for _, s in { -1, 1 } do
		k.box("P", 0, 0.77, s * (d / 2 - 0.02), w, 0.12, 0.04, rgb(210, 214, 220))
		k.box("P", s * (w / 2 - 0.02), 0.77, 0, 0.04, 0.12, d, rgb(210, 214, 220))
	end
	k.box("G", 0, 0.885, 0, w - 0.06, 0.01, d - 0.06, rgb(196, 226, 240))
	k.box("M", 0, 0.89, 0, 0.03, 0.02, d - 0.06, STEEL)
end

DEFS.boxStack = function(k)
	local card = rgb(186, 146, 98)
	for i, b in
		{
			{ -0.24, 0, 0, 0.46, 0.34, 0.36 },
			{ 0.25, 0, 0.02, 0.44, 0.3, 0.38 },
			{ -0.2, 0.34, 0.02, 0.42, 0.3, 0.34 },
			{ 0.24, 0.3, 0, 0.4, 0.32, 0.34 },
			{ -0.05, 0.64, 0, 0.4, 0.26, 0.32 },
		}
	do
		local c = if i % 2 == 0 then rgb(200, 162, 112) else card
		k.box("P", b[1], b[2], b[3], b[4], b[5], b[6], c)
		k.box("P", b[1], b[2] + b[5], b[3], 0.05, 0.004, b[6], rgb(222, 200, 160))
		k.box(
			"P",
			b[1],
			b[2] + 0.08,
			b[3] - b[6] / 2 - 0.002,
			b[4] * 0.5,
			0.1,
			0.004,
			if i % 2 == 0 then BLUE else RED
		)
	end
end

DEFS.basketStack = function(k)
	for i = 0, 6 do
		local y = 0.03 + i * 0.05
		for _, s in { -1, 1 } do
			k.box("P", s * 0.2, y, 0, 0.02, 0.045, 0.3, RED)
			k.box("P", 0, y, s * 0.14, 0.42, 0.045, 0.02, RED)
		end
	end
	k.box("P", 0, 0, 0, 0.42, 0.03, 0.3, RED)
	for _, s in { -1, 1 } do
		k.box("M", s * 0.21, 0.36, 0, 0.015, 0.14, 0.02, GREY)
	end
	k.box("M", 0, 0.49, 0, 0.42, 0.015, 0.02, GREY)
end

-- ── 식당·분식 ──────────────────────────────────────────────

local function diningTable(kind: string)
	return function(k: Kit)
		local top = if kind == "snack" then rgb(232, 226, 212) else rgb(150, 104, 66)
		local layer: Layer = if kind == "snack" then "P" else "W"
		k.box(layer, 0, 0.7, 0, 1.2, 0.04, 0.75, top)
		k.box("M", 0, 0.66, 0, 1.12, 0.04, 0.67, DARK)
		legs(k, 1.16, 0.71, 0.67, 0.045, "M", DARK)
		local y = 0.74
		if kind == "grill" then
			k.cyl("M", 0, y, 0, 0.36, 0.02, rgb(60, 62, 64))
			k.cyl("P", 0, y + 0.012, 0, 0.3, 0.012, rgb(26, 26, 28))
			for i = -3, 3 do
				k.box("M", i * 0.036, y + 0.024, 0, 0.01, 0.01, 0.26, GREY)
			end
			for i, p in { { -0.05, -0.05 }, { 0.05, 0.02 }, { -0.03, 0.07 } } do
				k.box(
					"P",
					p[1],
					y + 0.034,
					p[2],
					0.09,
					0.012,
					0.045,
					if i == 2 then rgb(158, 84, 56) else rgb(190, 96, 84)
				)
			end
		else
			-- 가운데 찌개 냄비(버너 위)
			k.box("M", 0, y, 0, 0.3, 0.05, 0.24, rgb(76, 80, 84))
			k.cyl(
				"M",
				0,
				y + 0.05,
				0,
				0.25,
				0.09,
				if kind == "snack" then rgb(214, 180, 70) else DARK
			)
			k.cyl("P", 0, y + 0.132, 0, 0.23, 0.012, rgb(192, 58, 30))
			for i, p in { { -0.05, 0.03 }, { 0.05, 0.05 }, { 0.02, -0.05 }, { -0.04, -0.06 } } do
				k.box(
					"P",
					p[1],
					y + 0.14,
					p[2],
					0.045,
					0.014,
					0.035,
					if i % 2 == 0 then rgb(244, 240, 226) else rgb(92, 136, 60)
				)
			end
		end
		-- 반찬 접시, 밥공기, 수저
		local side = {
			rgb(196, 62, 36),
			rgb(88, 128, 56),
			rgb(236, 212, 120),
			rgb(240, 236, 220),
			rgb(110, 74, 44),
		}
		for i, p in { { -0.3, -0.04 }, { -0.3, 0.12 }, { 0.3, -0.06 }, { 0.3, 0.1 }, { 0.2, 0.24 } } do
			k.cyl("P", p[1], y, p[2], 0.11, 0.022, WHITE)
			k.cyl("P", p[1], y + 0.02, p[2], 0.08, 0.02, side[i])
		end
		for _, s in { -1, 1 } do
			for _, x in { -0.28, 0.28 } do
				if s < 0 or x < 0 then
					k.cyl("M", x + 0.02, y, s * 0.27, 0.11, 0.055, STEEL)
					k.cyl("P", x + 0.02, y + 0.052, s * 0.27, 0.095, 0.012, rgb(250, 249, 244))
				end
				k.box("M", x + 0.13, y, s * 0.27, 0.012, 0.006, 0.19, STEEL)
				k.box("M", x + 0.155, y, s * 0.27, 0.007, 0.006, 0.2, STEEL)
			end
		end
		-- 수저통, 물병, 컵, 휴지
		k.box("W", -0.52, y, 0, 0.1, 0.09, 0.26, rgb(120, 78, 46))
		k.cyl("P", 0.5, y, 0.04, 0.09, 0.22, rgb(178, 214, 226))
		k.cyl("P", 0.5, y + 0.22, 0.04, 0.05, 0.03, BLUE)
		k.box("M", 0.5, y, -0.12, 0.12, 0.08, 0.1, STEEL)
		for i = 0, 2 do
			k.cyl("M", 0.4, y, -0.02 + i * 0.075, 0.06, 0.07, STEEL)
		end
	end
end
DEFS.tableMeal = diningTable("meal")
DEFS.tableGrill = diningTable("grill")
DEFS.tableSnack = diningTable("snack")

local function chair(seat: Color3, frame: Color3, layer: Layer)
	return function(k: Kit)
		k.box(layer, 0, 0.43, 0, 0.42, 0.04, 0.42, seat)
		legs(k, 0.42, 0.42, 0.43, 0.03, "M", frame)
		for _, x in { -0.19, 0.19 } do
			k.box("M", x, 0.45, 0.19, 0.028, 0.42, 0.028, frame)
		end
		k.box(layer, 0, 0.68, 0.19, 0.4, 0.17, 0.025, seat)
		k.box("M", 0, 0.2, -0.17, 0.36, 0.02, 0.02, frame)
	end
end
DEFS.chairWood = chair(rgb(136, 92, 58), rgb(70, 48, 34), "W")
DEFS.chairRed = chair(rgb(196, 52, 44), STEEL, "P")
DEFS.chairCafe = chair(rgb(58, 62, 66), rgb(34, 36, 40), "P")
DEFS.chairStudy = chair(rgb(186, 146, 98), rgb(86, 110, 130), "W")

-- 둥근 양은 의자
DEFS.stool = function(k)
	k.cyl("P", 0, 0.42, 0, 0.32, 0.05, RED)
	k.cyl("M", 0, 0.4, 0, 0.3, 0.02, STEEL)
	legs(k, 0.3, 0.3, 0.4, 0.025, "M", STEEL)
end

DEFS.hoodPipe = function(k) -- 고깃집 불판 위 배기관(아래 끝 1.55m)
	k.cyl("M", 0, 1.55, 0, 0.24, 0.05, rgb(168, 120, 70))
	k.cyl("M", 0, 1.6, 0, 0.13, 1.1, rgb(188, 192, 196))
	for i = 0, 6 do
		k.cyl("M", 0, 1.68 + i * 0.13, 0, 0.145, 0.02, rgb(160, 164, 168))
	end
end

DEFS.range = function(k)
	local w, d = 1.5, 0.75
	k.box("M", 0, 0.1, 0, w, 0.7, d, STEEL)
	legs(k, w, d, 0.1, 0.05, "M", DARK)
	k.box("M", 0, 0.8, 0, w, 0.03, d, rgb(120, 124, 128))
	k.box("M", 0, 0.83, d / 2 - 0.02, w, 0.5, 0.03, rgb(206, 210, 212))
	for i = -1, 1 do
		local x = i * 0.48
		k.cyl("P", x, 0.83, -0.04, 0.4, 0.02, rgb(30, 30, 32))
		for a = 0, 1 do
			k.box(
				"M",
				x,
				0.85,
				-0.04,
				if a == 0 then 0.36 else 0.03,
				0.02,
				if a == 0 then 0.03 else 0.36,
				DARK
			)
		end
		k.cyl("P", x, 0.56, -d / 2 - 0.0, 0.06, 0.05, RED)
		k.box("P", x, 0.62, -d / 2 - 0.012, 0.07, 0.07, 0.03, DARK)
	end
	-- 들통, 뚝배기, 프라이팬
	k.cyl("M", -0.48, 0.87, -0.04, 0.36, 0.3, rgb(210, 214, 216))
	k.cyl("M", -0.48, 1.17, -0.04, 0.37, 0.02, rgb(180, 184, 188))
	k.box("M", -0.48, 1.19, -0.04, 0.1, 0.03, 0.02, DARK)
	k.cyl("P", 0, 0.87, -0.04, 0.24, 0.11, rgb(52, 42, 38))
	k.cyl("P", 0, 0.975, -0.04, 0.2, 0.012, rgb(196, 60, 30))
	k.cyl("M", 0.48, 0.87, -0.04, 0.32, 0.05, rgb(40, 42, 44))
	k.box("P", 0.48, 0.9, -0.33, 0.035, 0.025, 0.24, DARK)
	k.cyl("P", 0.48, 0.905, -0.04, 0.24, 0.016, rgb(222, 170, 80))
end

DEFS.kitchenHood = function(k) -- 밑면 1.9m
	k.box("M", 0, 1.9, 0, 2.0, 0.12, 0.85, STEEL)
	k.box("M", 0, 2.02, 0.05, 1.7, 0.14, 0.68, STEEL)
	k.box("M", 0, 2.16, 0.12, 1.2, 0.14, 0.48, STEEL)
	k.box("M", 0, 2.3, 0.15, 0.4, 0.5, 0.36, rgb(180, 184, 188))
	for i = -3, 3 do
		k.box("M", i * 0.26, 1.885, 0, 0.22, 0.015, 0.7, rgb(120, 124, 128))
	end
	k.box("N", 0, 1.88, -0.33, 0.5, 0.012, 0.06, rgb(255, 244, 220))
end

DEFS.sink = function(k)
	local w, d = 1.2, 0.7
	legs(k, w, d, 0.8, 0.045, "M", STEEL)
	k.box("M", 0, 0.25, 0, w - 0.08, 0.02, d - 0.08, STEEL)
	k.box("M", 0, 0.56, 0, w, 0.03, d, rgb(170, 174, 178))
	for _, s in { -1, 1 } do
		k.box("M", 0, 0.58, s * (d / 2 - 0.02), w, 0.26, 0.04, STEEL)
		k.box("M", s * (w / 2 - 0.02), 0.58, 0, 0.04, 0.26, d, STEEL)
	end
	k.box("M", 0, 0.58, 0, 0.03, 0.25, d, STEEL)
	k.box("P", 0.28, 0.72, 0, 0.5, 0.01, 0.6, rgb(196, 222, 230))
	k.box("M", 0, 0.84, d / 2 - 0.015, w, 0.35, 0.02, STEEL)
	k.cyl("M", 0, 0.84, d / 2 - 0.08, 0.035, 0.32, GREY)
	k.box("M", 0, 1.14, d / 2 - 0.19, 0.03, 0.03, 0.24, GREY)
	for i = 0, 5 do -- 씻어 엎어 둔 그릇
		k.cyl("P", -0.28, 0.62 + i * 0.035, -0.02, 0.2, 0.028, WHITE)
	end
	k.cyl("P", 0.46, 0.86, 0.24, 0.07, 0.18, rgb(120, 200, 90))
end

DEFS.prepTable = function(k)
	local w, d = 1.4, 0.7
	k.box("M", 0, 0.8, 0, w, 0.04, d, STEEL)
	k.box("M", 0, 0.25, 0, w - 0.08, 0.02, d - 0.08, STEEL)
	legs(k, w, d, 0.8, 0.045, "M", STEEL)
	k.box("W", -0.3, 0.84, -0.05, 0.48, 0.03, 0.32, PINE)
	k.box("M", -0.12, 0.872, -0.1, 0.05, 0.005, 0.2, rgb(226, 230, 232))
	k.box("P", -0.12, 0.87, -0.26, 0.03, 0.02, 0.12, DARK)
	for i = 0, 6 do
		k.cyl(
			"P",
			-0.44 + i * 0.045,
			0.87,
			0.02,
			0.04,
			0.03,
			if i % 2 == 0 then GREEN else rgb(232, 236, 214)
		)
	end
	for i, c in { rgb(196, 60, 34), rgb(240, 236, 214), rgb(96, 142, 62), rgb(228, 160, 60) } do
		k.box(
			"M",
			0.16 + ((i - 1) % 2) * 0.24,
			0.84,
			-0.12 + math.floor((i - 1) / 2) * 0.24,
			0.2,
			0.1,
			0.2,
			STEEL
		)
		k.box(
			"P",
			0.16 + ((i - 1) % 2) * 0.24,
			0.93,
			-0.12 + math.floor((i - 1) / 2) * 0.24,
			0.18,
			0.02,
			0.18,
			c
		)
	end
	for i = 0, 3 do
		k.cyl("M", -0.4 + i * 0.3, 0.27, 0, 0.26, 0.2, rgb(206, 208, 206))
	end
end

DEFS.steelFridge = function(k) -- 업소용 4문 냉장고
	local w, h, d = 1.25, 1.95, 0.78
	k.box("M", 0, 0.1, 0, w, h - 0.1, d, STEEL)
	legs(k, w, d, 0.1, 0.05, "P", DARK)
	for _, x in { -0.31, 0.31 } do
		for _, y in { 0.14, 0.98 } do
			k.box("M", x, y, -d / 2 - 0.012, 0.6, 0.8, 0.024, rgb(212, 216, 220))
			k.box("P", x - math.sign(x) * 0.24, y + 0.28, -d / 2 - 0.035, 0.03, 0.22, 0.03, DARK)
		end
	end
	k.box("P", 0, h - 0.13, -d / 2 - 0.012, w - 0.02, 0.1, 0.024, rgb(48, 74, 110))
	k.box("N", -0.42, h - 0.105, -d / 2 - 0.028, 0.14, 0.05, 0.006, rgb(120, 226, 236))
end

DEFS.passCounter = function(k) -- 주방과 홀 사이 배식대
	local w = 2.4
	k.box("W", 0, 0, 0, w, 0.98, 0.14, rgb(134, 92, 58))
	for i = 0, 11 do
		k.box(
			"W",
			-w / 2 + 0.1 + i * 0.2,
			0.04,
			-0.075,
			0.18,
			0.9,
			0.012,
			if i % 2 == 0 then rgb(150, 104, 66) else rgb(142, 98, 62)
		)
	end
	k.box("W", 0, 0.98, 0, w + 0.06, 0.045, 0.48, rgb(96, 64, 42))
	for i = 0, 3 do
		k.cyl(
			"P",
			-0.95 + i * 0.3,
			1.025,
			0,
			0.19,
			0.075,
			if i % 2 == 0 then rgb(50, 42, 38) else WHITE
		)
		k.cyl(
			"P",
			-0.95 + i * 0.3,
			1.095,
			0,
			0.16,
			0.012,
			if i % 2 == 0 then rgb(190, 66, 34) else rgb(236, 208, 130)
		)
	end
	for i = 0, 7 do
		k.cyl("P", 0.45, 1.025 + i * 0.022, 0.02, 0.2, 0.018, WHITE)
	end
	k.box("P", 0.8, 1.025, 0, 0.42, 0.02, 0.3, rgb(120, 60, 40))
	k.cyl("M", 1.08, 1.025, -0.05, 0.08, 0.05, YELLOW)
end

DEFS.waterStation = function(k) -- 정수기 + 컵 소독기 + 물수건
	k.box("P", -0.25, 0, 0, 0.32, 1.2, 0.36, rgb(236, 238, 240))
	k.box("P", -0.25, 0.72, -0.185, 0.24, 0.28, 0.01, rgb(70, 74, 80))
	k.box("P", -0.25, 0.66, -0.23, 0.24, 0.02, 0.1, GREY)
	k.cyl("P", -0.3, 0.86, -0.21, 0.025, 0.06, BLUE)
	k.cyl("P", -0.2, 0.86, -0.21, 0.025, 0.06, RED)
	k.box("W", 0.22, 0, 0, 0.55, 0.85, 0.4, OAK)
	k.box("M", 0.22, 0.85, 0.02, 0.5, 0.42, 0.34, STEEL)
	k.box("N", 0.22, 0.9, -0.155, 0.42, 0.32, 0.006, rgb(150, 190, 255))
	for _, y in { 0.92, 1.08 } do
		cups(k, 0.03, 0.41, y, -0.17, 0.06, 0.08)
	end
end

DEFS.cashier = function(k)
	k.box("W", 0, 0, 0, 1.2, 0.98, 0.5, rgb(140, 98, 64))
	k.box("W", 0, 0.98, 0, 1.26, 0.04, 0.56, rgb(92, 62, 42))
	for i = 0, 5 do
		k.box("W", -0.5 + i * 0.2, 0.08, -0.256, 0.17, 0.82, 0.012, rgb(156, 112, 74))
	end
	monitor(k, 0.2, 1.02, 0.04, 0.36, 1, rgb(176, 210, 236))
	k.box("P", 0.48, 1.02, -0.1, 0.09, 0.05, 0.16, DARK)
	k.cyl("P", -0.25, 1.02, -0.1, 0.2, 0.05, WHITE)
	for i = 0, 6 do
		k.ball("P", -0.25 + math.cos(i) * 0.05, 1.06, -0.1 + math.sin(i) * 0.05, 0.035, PACK[i + 1])
	end
	k.box("P", -0.48, 1.02, 0.1, 0.23, 0.07, 0.12, rgb(120, 160, 186))
	k.box("P", -0.48, 1.09, 0.1, 0.1, 0.05, 0.015, WHITE)
	k.box("P", -0.05, 1.02, 0.14, 0.16, 0.16, 0.012, WHITE)
end

DEFS.fryer = function(k) -- 분식 조리대: 떡볶이 판, 어묵통, 튀김
	local w, d = 1.8, 0.7
	k.box("M", 0, 0, 0, w, 0.85, d, STEEL)
	k.box("P", 0, 0.3, -d / 2 - 0.008, w, 0.3, 0.012, RED)
	k.box("M", -0.55, 0.85, 0, 0.62, 0.08, 0.6, rgb(120, 124, 126))
	k.box("P", -0.55, 0.92, 0, 0.56, 0.02, 0.54, rgb(204, 54, 24))
	for _ = 1, 26 do
		k.box(
			"P",
			-0.55 + k.rng:NextNumber(-0.24, 0.24),
			0.935,
			k.rng:NextNumber(-0.23, 0.23),
			0.08,
			0.02,
			0.022,
			rgb(230, 98, 58)
		)
	end
	k.box("M", 0.1, 0.85, 0, 0.5, 0.14, 0.6, STEEL)
	k.box("P", 0.1, 0.97, 0, 0.44, 0.012, 0.54, rgb(214, 184, 120))
	for i = 0, 8 do
		k.box(
			"W",
			-0.07 + (i % 3) * 0.15,
			0.97,
			-0.18 + math.floor(i / 3) * 0.17,
			0.008,
			0.24,
			0.008,
			PINE
		)
		k.box(
			"P",
			-0.07 + (i % 3) * 0.15,
			0.97,
			-0.18 + math.floor(i / 3) * 0.17,
			0.06,
			0.07,
			0.03,
			rgb(222, 176, 110)
		)
	end
	k.box("M", 0.64, 0.85, 0, 0.46, 0.05, 0.6, GREY)
	for _ = 1, 18 do
		k.box(
			"P",
			0.64 + k.rng:NextNumber(-0.17, 0.17),
			0.9 + k.rng:NextNumber(0, 0.04),
			k.rng:NextNumber(-0.23, 0.23),
			0.13,
			0.035,
			0.05,
			rgb(226, 164, 76)
		)
	end
	k.box("G", 0, 0.98, -d / 2 + 0.02, w, 0.3, 0.012, rgb(210, 230, 236))
end

-- ── 카페 ───────────────────────────────────────────────────

DEFS.cafeBar = function(k)
	local w = 2.8
	k.box("P", 0, 0, 0, w, 0.96, 0.6, rgb(238, 236, 230))
	for i = 0, 13 do
		k.box("W", -w / 2 + 0.1 + i * 0.2, 0.06, -0.308, 0.17, 0.86, 0.016, rgb(178, 136, 94))
	end
	k.box("P", 0, 0.96, 0, w + 0.06, 0.05, 0.68, rgb(232, 230, 226))
	-- 디저트 유리장
	k.box("P", -0.8, 1.01, 0, 1.0, 0.03, 0.5, DARK)
	for lvl = 0, 1 do
		local y = 1.045 + lvl * 0.2
		k.box("M", -0.8, y - 0.008, 0.02, 0.96, 0.008, 0.42, STEEL)
		for i = 0, 4 do
			local x = -1.18 + i * 0.19
			k.cyl("P", x, y, -0.05, 0.15, 0.008, WHITE)
			if (i + lvl) % 3 == 0 then
				k.box("P", x, y + 0.008, -0.05, 0.1, 0.07, 0.07, rgb(120, 72, 44))
				k.box("P", x, y + 0.078, -0.05, 0.1, 0.015, 0.07, rgb(250, 244, 234))
				k.ball("P", x, y + 0.09, -0.05, 0.03, RED)
			elseif (i + lvl) % 3 == 1 then
				k.ball("P", x - 0.02, y + 0.006, -0.05, 0.08, rgb(214, 152, 78))
				k.ball("P", x + 0.035, y + 0.006, -0.03, 0.075, rgb(202, 138, 66))
			else
				k.cyl("P", x, y + 0.008, -0.05, 0.1, 0.06, rgb(246, 224, 170))
				k.cyl("P", x, y + 0.068, -0.05, 0.1, 0.012, rgb(190, 60, 70))
			end
		end
	end
	k.box("N", -0.8, 1.43, -0.18, 0.9, 0.012, 0.02, rgb(255, 240, 210))
	k.box("P", -0.8, 1.44, 0.02, 1.0, 0.02, 0.48, DARK)
	k.box("G", -0.8, 1.04, -0.235, 1.0, 0.4, 0.012, rgb(214, 232, 240))
	-- 포스기·카드기·진동벨·빨대
	monitor(k, 0.35, 1.01, 0.05, 0.34, 1, rgb(236, 220, 190))
	k.box("P", 0.65, 1.01, -0.12, 0.09, 0.05, 0.16, DARK)
	for i = 0, 5 do
		k.cyl(
			"P",
			0.95 + (i % 2) * 0.1,
			1.01 + math.floor(i / 2) * 0.022,
			0.05,
			0.09,
			0.02,
			if i % 2 == 0 then DARK else RED
		)
	end
	k.cyl("P", 1.24, 1.01, 0, 0.09, 0.14, rgb(200, 160, 110))
	for i = 0, 4 do
		k.box(
			"P",
			1.22 + i * 0.012,
			1.1,
			0.0 + (i % 2) * 0.02,
			0.008,
			0.14,
			0.008,
			if i % 2 == 0 then DARK else WHITE
		)
	end
end

DEFS.cafeBack = function(k)
	local w = 2.8
	k.box("P", 0, 0, 0, w, 0.9, 0.55, rgb(70, 72, 76))
	k.box("W", 0, 0.9, 0, w, 0.04, 0.58, rgb(150, 108, 70))
	for i = 0, 3 do
		k.box("P", -1.05 + i * 0.7, 0.08, -0.283, 0.66, 0.78, 0.018, rgb(84, 86, 92))
		k.box("M", -0.8 + i * 0.7, 0.62, -0.3, 0.12, 0.015, 0.02, STEEL)
	end
	-- 에스프레소 머신: 보일러, 그룹 헤드 둘, 스팀봉, 잔
	k.box("M", -0.55, 1.0, 0, 0.8, 0.36, 0.46, rgb(206, 208, 212))
	k.box("P", -0.55, 1.3, -0.236, 0.76, 0.06, 0.012, rgb(150, 36, 32))
	k.box("M", -0.55, 0.94, -0.06, 0.78, 0.06, 0.52, rgb(60, 62, 66))
	for _, dx in { -0.2, 0.2 } do
		k.cyl("M", -0.55 + dx, 1.12, -0.28, 0.09, 0.08, rgb(120, 124, 128))
		k.box("P", -0.55 + dx, 1.13, -0.38, 0.03, 0.03, 0.14, DARK)
		k.cyl("P", -0.55 + dx, 1.0, -0.28, 0.07, 0.06, WHITE)
	end
	for _, dx in { -0.37, 0.37 } do
		k.cyl("M", -0.55 + dx, 1.02, -0.27, 0.015, 0.24, STEEL)
	end
	cups(k, -0.92, -0.18, 1.36, -0.05, 0.075, 0.07)
	cups(k, -0.92, -0.18, 1.36, 0.08, 0.075, 0.07)
	-- 그라인더, 시럽, 제빙 통, 선반 위 원두 봉투
	k.box("P", 0.12, 0.94, 0, 0.18, 0.3, 0.24, DARK)
	k.cyl("P", 0.12, 1.24, 0, 0.16, 0.2, rgb(110, 72, 46))
	for i = 0, 5 do
		local x = 0.36 + i * 0.09
		k.cyl("P", x, 0.94, 0.1, 0.07, 0.22, DRINK[i + 2])
		k.cyl("M", x, 1.16, 0.1, 0.02, 0.07, STEEL)
	end
	k.box("M", 1.12, 0.94, 0.02, 0.44, 0.42, 0.42, STEEL)
	k.box("P", 1.12, 1.06, -0.196, 0.36, 0.22, 0.012, rgb(120, 130, 140))
	for lvl = 0, 1 do
		local y = 1.72 + lvl * 0.34
		k.box("W", 0.45, y, 0.14, 1.8, 0.035, 0.26, rgb(150, 108, 70))
		for i = 0, 8 do
			if lvl == 0 then
				k.cyl(
					"P",
					-0.35 + i * 0.2,
					y + 0.035,
					0.14,
					0.085,
					0.1,
					if i % 3 == 0 then rgb(210, 206, 198) else WHITE
				)
			else
				k.box(
					"P",
					-0.35 + i * 0.2,
					y + 0.035,
					0.14,
					0.13,
					0.2,
					0.08,
					if i % 2 == 0 then rgb(98, 66, 46) else rgb(216, 190, 150)
				)
				k.box("P", -0.35 + i * 0.2, y + 0.09, 0.098, 0.09, 0.07, 0.006, WHITE)
			end
		end
	end
end

DEFS.cafeTable = function(k)
	k.cyl("W", 0, 0.71, 0, 0.7, 0.035, rgb(172, 128, 86))
	k.cyl("M", 0, 0.02, 0, 0.05, 0.69, DARK)
	k.cyl("M", 0, 0, 0, 0.42, 0.025, DARK)
	k.cyl("P", -0.14, 0.745, 0.06, 0.13, 0.01, WHITE)
	k.cyl("P", -0.14, 0.755, 0.06, 0.08, 0.075, WHITE)
	k.cyl("P", -0.14, 0.825, 0.06, 0.066, 0.008, rgb(112, 72, 44))
	k.cyl("P", 0.15, 0.745, -0.08, 0.08, 0.15, rgb(92, 58, 38))
	k.cyl("P", 0.15, 0.895, -0.08, 0.085, 0.012, rgb(230, 230, 226))
	k.box("P", 0.02, 0.745, -0.2, 0.15, 0.006, 0.1, rgb(214, 180, 130))
end

DEFS.sofa = function(k)
	local c, c2 = rgb(110, 128, 112), rgb(96, 114, 98)
	k.box("F", 0, 0.12, 0, 1.6, 0.26, 0.75, c2)
	for _, x in { -0.36, 0.36 } do
		k.box("F", x, 0.36, -0.04, 0.68, 0.12, 0.62, c)
		k.box("F", x, 0.44, 0.25, 0.68, 0.4, 0.16, c)
	end
	for _, x in { -0.76, 0.76 } do
		k.box("F", x, 0.12, 0, 0.12, 0.5, 0.75, c2)
	end
	legs(k, 1.5, 0.65, 0.12, 0.05, "W", WALNUT)
	k.box("F", 0.5, 0.48, 0.08, 0.36, 0.34, 0.12, rgb(222, 190, 130))
end

DEFS.pendant = function(k) -- 천장에서 내려온 등: 갓 아래 2.0m
	k.cyl("M", 0, 2.0, 0, 0.34, 0.03, rgb(60, 62, 60))
	k.cyl("M", 0, 2.03, 0, 0.26, 0.08, rgb(60, 62, 60))
	k.cyl("M", 0, 2.11, 0, 0.12, 0.08, rgb(60, 62, 60))
	k.cyl("N", 0, 1.985, 0, 0.2, 0.02, rgb(255, 226, 170))
	k.box("P", 0, 2.19, 0, 0.012, 0.7, 0.012, DARK)
end

DEFS.plant = function(k)
	k.cyl("P", 0, 0, 0, 0.36, 0.34, rgb(226, 222, 212))
	k.cyl("P", 0, 0.33, 0, 0.32, 0.015, rgb(70, 52, 40))
	k.cyl("W", 0, 0.34, 0, 0.035, 0.6, rgb(110, 84, 58))
	for i = 0, 15 do
		local a, y = i * 2.4, 0.62 + i * 0.052
		local r = 0.3 - math.abs(i - 7) * 0.014
		local leaf = k.box(
			"P",
			math.cos(a) * r * 0.6,
			y,
			math.sin(a) * r * 0.6,
			0.3,
			0.012,
			0.13,
			if i % 3 == 0 then rgb(74, 130, 62) else rgb(52, 104, 52)
		)
		leaf.CFrame = CFrame.new(leaf.Position) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, 0.5)
	end
end

DEFS.ceilingAC = function(k) -- 천장형 냉난방기(윗면이 y=0)
	k.box("P", 0, -0.06, 0, 0.95, 0.05, 0.95, rgb(240, 241, 240))
	k.box("P", 0, -0.075, 0, 0.5, 0.02, 0.5, rgb(206, 210, 210))
	for i = -4, 4 do
		k.box("P", 0, -0.082, i * 0.052, 0.46, 0.01, 0.02, rgb(170, 174, 176))
	end
	for _, s in { -1, 1 } do
		k.box("P", s * 0.38, -0.072, 0, 0.09, 0.015, 0.6, rgb(90, 94, 98))
		k.box("P", 0, -0.072, s * 0.38, 0.6, 0.015, 0.09, rgb(90, 94, 98))
	end
	k.box("N", 0.4, -0.066, 0.42, 0.02, 0.01, 0.02, GREEN)
end

-- ── 병원·약국 ──────────────────────────────────────────────

DEFS.reception = function(k)
	local w = 2.4
	k.box("P", 0, 0, 0, w, 1.08, 0.12, rgb(240, 242, 242))
	k.box("W", 0, 0.35, -0.066, w, 0.4, 0.014, rgb(196, 158, 114))
	k.box("P", 0, 1.08, 0.03, w + 0.06, 0.035, 0.3, rgb(250, 250, 248))
	k.box("P", 0, 0.72, 0.36, w, 0.035, 0.6, rgb(232, 232, 228))
	for _, x in { -w / 2 + 0.03, w / 2 - 0.03 } do
		k.box("P", x, 0, 0.33, 0.06, 0.72, 0.62, rgb(232, 234, 234))
	end
	for _, x in { -0.55, 0.55 } do
		monitor(k, x, 0.755, 0.24, 0.48, 1, rgb(196, 222, 240))
		k.box("P", x, 0.755, 0.46, 0.42, 0.018, 0.14, rgb(60, 62, 66))
		k.box("P", x + 0.3, 0.755, 0.46, 0.06, 0.025, 0.1, DARK)
	end
	k.box("P", -0.95, 1.115, 0.03, 0.22, 0.03, 0.16, rgb(120, 180, 200))
	k.cyl("P", 0.95, 1.115, 0.03, 0.08, 0.18, rgb(230, 240, 244))
	k.cyl("P", 0.95, 1.295, 0.03, 0.03, 0.05, BLUE)
	k.box("P", 0.1, 1.115, 0.03, 0.2, 0.14, 0.02, WHITE)
	for i = 0, 5 do
		k.box(
			"P",
			-0.1 + i * 0.045,
			0.755,
			0.55,
			0.035,
			0.24,
			0.18,
			if i % 2 == 0 then rgb(238, 214, 150) else rgb(170, 200, 220)
		)
	end
end

DEFS.waitBench = function(k) -- 병원 대기 의자 3인
	k.box("M", 0, 0.3, 0.05, 1.7, 0.05, 0.06, STEEL)
	for _, x in { -0.65, 0.65 } do
		k.box("M", x, 0, 0.05, 0.05, 0.3, 0.05, STEEL)
		k.box("M", x, 0, 0.05, 0.05, 0.03, 0.55, STEEL)
	end
	for i = -1, 1 do
		k.box("P", i * 0.56, 0.4, 0, 0.5, 0.05, 0.46, rgb(76, 146, 178))
		k.box("P", i * 0.56, 0.5, 0.24, 0.5, 0.4, 0.04, rgb(76, 146, 178))
		k.box("M", i * 0.56, 0.35, 0.05, 0.06, 0.05, 0.3, STEEL)
	end
end

DEFS.examBed = function(k)
	k.box("P", 0, 0.5, 0, 1.9, 0.1, 0.68, rgb(70, 140, 160))
	k.box("P", 0, 0.6, 0, 1.88, 0.012, 0.5, rgb(250, 250, 250))
	k.box("P", 0.78, 0.6, 0, 0.3, 0.09, 0.46, WHITE)
	k.box("M", 0, 0.44, 0, 1.8, 0.06, 0.6, rgb(230, 232, 234))
	legs(k, 1.8, 0.6, 0.44, 0.05, "M", rgb(226, 228, 230))
	k.box("P", -0.6, 0, -0.55, 0.4, 0.2, 0.3, rgb(210, 214, 216))
	k.box("P", -0.6, 0.2, -0.55, 0.38, 0.01, 0.28, DARK)
	-- 커튼 봉과 접힌 커튼
	k.box("M", 0, 2.2, -0.5, 2.3, 0.025, 0.025, STEEL)
	for i = 0, 8 do
		k.box(
			"F",
			-1.1 + i * 0.045,
			0.3,
			-0.5 + (i % 2) * 0.03,
			0.05,
			1.9,
			0.03,
			if i % 2 == 0 then rgb(170, 206, 200) else rgb(156, 194, 188)
		)
	end
end

DEFS.doctorDesk = function(k)
	k.box("W", 0, 0.7, 0, 1.5, 0.04, 0.7, rgb(206, 176, 136))
	k.box("W", 0.55, 0, 0, 0.38, 0.7, 0.62, rgb(196, 164, 124))
	drawers(k, 0.55, 0.04, 0.32, 0.36, 0.62, 3, rgb(220, 194, 156))
	k.box("W", -0.72, 0, 0, 0.04, 0.7, 0.64, rgb(196, 164, 124))
	monitor(k, -0.05, 0.74, -0.1, 0.52, 1, rgb(196, 222, 240))
	k.box("P", -0.05, 0.74, 0.16, 0.42, 0.018, 0.14, WHITE)
	k.box("P", 0.45, 0.74, 0.05, 0.22, 0.012, 0.3, WHITE)
	-- 청진기, 펜통, 척추 모형
	for i = 0, 9 do
		k.ball(
			"P",
			-0.5 + math.cos(i * 0.6) * 0.07,
			0.74,
			0.1 + math.sin(i * 0.6) * 0.07,
			0.022,
			DARK
		)
	end
	k.cyl("P", 0.35, 0.74, -0.22, 0.07, 0.1, BLUE)
	k.cyl("P", 0.58, 0.74, -0.2, 0.14, 0.02, DARK)
	for i = 0, 7 do
		k.cyl(
			"P",
			0.58 + math.sin(i * 0.7) * 0.012,
			0.76 + i * 0.045,
			-0.2,
			0.055,
			0.03,
			rgb(238, 226, 196)
		)
	end
end

DEFS.lightBox = function(k) -- 벽걸이 엑스선 판독대(뒤 벽면이 z=0)
	k.box("P", 0, 1.3, -0.04, 1.0, 0.62, 0.08, rgb(222, 226, 228))
	k.box("N", 0, 1.35, -0.082, 0.92, 0.5, 0.006, rgb(206, 226, 240))
	for _, x in { -0.23, 0.23 } do
		k.box("P", x, 1.38, -0.088, 0.38, 0.44, 0.004, rgb(28, 34, 42))
		for i = 0, 6 do
			k.box("P", x, 1.42 + i * 0.055, -0.092, 0.05, 0.035, 0.004, rgb(180, 196, 206))
			if x < 0 and i > 1 then
				k.box(
					"P",
					x,
					1.43 + i * 0.055,
					-0.092,
					0.26 - math.abs(i - 4) * 0.03,
					0.012,
					0.004,
					rgb(140, 158, 170)
				)
			end
		end
		if x > 0 then
			k.box("P", x, 1.4, -0.092, 0.24, 0.07, 0.004, rgb(160, 176, 186))
		end
	end
end

DEFS.heightScale = function(k)
	k.box("P", 0, 0, 0, 0.42, 0.09, 0.55, rgb(226, 230, 232))
	k.box("P", 0, 0.09, -0.04, 0.32, 0.01, 0.36, DARK)
	k.box("P", 0, 0.09, 0.22, 0.1, 2.0, 0.06, WHITE)
	for i = 0, 18 do
		k.box(
			"P",
			0.02,
			0.2 + i * 0.1,
			0.188,
			if i % 5 == 0 then 0.06 else 0.03,
			0.006,
			0.004,
			DARK
		)
	end
	k.box("P", 0, 1.75, 0.08, 0.16, 0.03, 0.26, rgb(90, 160, 200))
	k.box("P", 0, 1.1, 0.17, 0.22, 0.14, 0.05, DARK)
	k.box("N", 0, 1.14, 0.142, 0.17, 0.06, 0.006, rgb(120, 236, 150))
end

DEFS.pharmacyCounter = function(k)
	local w = 2.6
	k.box("P", 0, 0, 0, w, 0.96, 0.55, rgb(240, 244, 242))
	k.box("P", 0, 0.4, -0.281, w, 0.18, 0.014, rgb(52, 148, 108))
	k.box("P", 0, 0.96, 0, w + 0.06, 0.04, 0.62, WHITE)
	monitor(k, 0.75, 1.0, 0.08, 0.4, 1, rgb(196, 232, 214))
	k.box("P", 1.08, 1.0, -0.12, 0.09, 0.05, 0.16, DARK)
	k.box("P", -0.85, 1.0, 0, 0.6, 0.012, 0.36, rgb(212, 220, 218))
	packs(k, -1.12, -0.58, 1.012, -0.08, 0.13, 0.08, -1)
	packs(k, -1.12, -0.58, 1.012, 0.08, 0.2, 0.08, -1)
	k.box("P", -0.1, 1.0, -0.05, 0.3, 0.02, 0.22, rgb(210, 214, 216))
	for i = 0, 2 do -- 처방 약봉투
		k.box("P", 0.2 + i * 0.035, 1.0, 0.02, 0.03, 0.17, 0.12, WHITE)
	end
	k.cyl("P", 0.42, 1.0, 0.05, 0.13, 0.03, rgb(230, 200, 90))
	for i = 0, 5 do
		k.cyl(
			"P",
			0.42 + math.cos(i) * 0.035,
			1.03,
			0.05 + math.sin(i) * 0.035,
			0.03,
			0.02,
			PACK[i + 1]
		)
	end
end

DEFS.pillDrawers = function(k) -- 조제실 약장
	k.box("W", 0, 0, 0, 1.6, 2.1, 0.42, rgb(206, 180, 142))
	for r = 0, 8 do
		for c = 0, 7 do
			local x, y = -0.69 + c * 0.197, 0.12 + r * 0.21
			k.box("P", x, y, -0.216, 0.18, 0.18, 0.016, rgb(244, 240, 230))
			k.box("P", x, y + 0.1, -0.226, 0.11, 0.045, 0.004, WHITE)
			k.box("M", x, y + 0.05, -0.234, 0.05, 0.012, 0.02, GREY)
		end
	end
end

-- ── 사무실·학원 ────────────────────────────────────────────

DEFS.officeDesk = function(k)
	k.box("W", 0, 0.71, 0, 1.4, 0.03, 0.7, rgb(214, 198, 170))
	k.box("P", 0.48, 0, 0.03, 0.38, 0.68, 0.56, rgb(196, 200, 204))
	drawers(k, 0.48, 0.03, 0.32, 0.36, 0.62, 3, rgb(212, 216, 220))
	k.box("M", -0.66, 0, 0, 0.04, 0.71, 0.6, GREY)
	k.box("P", 0, 0.32, -0.32, 1.3, 0.38, 0.02, rgb(200, 204, 208))
	monitor(k, -0.22, 0.74, -0.14, 0.5, 1, rgb(190, 212, 236))
	monitor(k, 0.3, 0.74, -0.14, 0.46, 1, rgb(224, 230, 236))
	k.box("P", -0.1, 0.74, 0.12, 0.42, 0.018, 0.14, DARK)
	k.box("P", 0.2, 0.74, 0.13, 0.06, 0.025, 0.1, DARK)
	k.box("P", 0.5, 0.74, 0.14, 0.21, 0.03, 0.29, WHITE)
	k.box("P", -0.55, 0.74, 0.08, 0.2, 0.06, 0.16, DARK)
	k.cyl("P", -0.42, 0.74, 0.22, 0.075, 0.09, rgb(220, 90, 70))
	k.box("P", 0, 0.74, -0.33, 1.4, 0.34, 0.025, rgb(120, 146, 168))
end

DEFS.officeChair = function(k)
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5
		local leg = k.box("P", math.cos(a) * 0.14, 0.05, math.sin(a) * 0.14, 0.28, 0.03, 0.04, DARK)
		leg.CFrame = CFrame.new(leg.Position) * CFrame.Angles(0, -a, 0)
		k.ball("P", math.cos(a) * 0.27, 0, math.sin(a) * 0.27, 0.055, DARK)
	end
	k.cyl("M", 0, 0.06, 0, 0.05, 0.36, GREY)
	k.box("F", 0, 0.42, 0, 0.48, 0.08, 0.46, rgb(52, 56, 62))
	k.box("F", 0, 0.6, 0.23, 0.44, 0.52, 0.06, rgb(52, 56, 62))
	for _, x in { -0.27, 0.27 } do
		k.box("P", x, 0.62, 0.02, 0.05, 0.03, 0.26, DARK)
		k.box("P", x, 0.46, 0.06, 0.03, 0.18, 0.04, DARK)
	end
end

DEFS.binders = function(k) -- 서류장
	k.box("P", 0, 0, 0, 0.9, 1.9, 0.4, rgb(200, 204, 206))
	for r = 0, 3 do
		k.box("P", 0, 0.82 + r * 0.27, -0.17, 0.84, 0.25, 0.08, rgb(110, 116, 122))
		for i = 0, 9 do
			k.box(
				"P",
				-0.37 + i * 0.082,
				0.83 + r * 0.27,
				-0.2,
				0.066,
				0.215,
				0.05,
				PACK[k.rng:NextInteger(1, #PACK)]
			)
			k.box("P", -0.37 + i * 0.082, 0.92 + r * 0.27, -0.227, 0.04, 0.08, 0.004, WHITE)
		end
	end
	for _, x in { -0.22, 0.22 } do
		k.box("P", x, 0.04, -0.206, 0.42, 0.72, 0.014, rgb(222, 224, 226))
		k.box("M", x * 0.25, 0.4, -0.22, 0.02, 0.1, 0.02, GREY)
	end
end

DEFS.copier = function(k)
	k.box("P", 0, 0.04, 0, 0.6, 0.72, 0.6, rgb(222, 224, 224))
	for i = 0, 2 do
		k.box("P", 0, 0.08 + i * 0.17, -0.305, 0.54, 0.15, 0.014, rgb(200, 204, 206))
		k.box("P", 0, 0.13 + i * 0.17, -0.316, 0.18, 0.03, 0.01, DARK)
	end
	k.box("P", 0, 0.62, -0.1, 0.5, 0.1, 0.42, rgb(60, 64, 70))
	k.box("P", 0, 0.8, 0, 0.62, 0.22, 0.58, rgb(232, 234, 234))
	k.box("P", 0.05, 1.02, 0.04, 0.5, 0.1, 0.44, rgb(210, 214, 216))
	k.box("P", 0.2, 1.0, -0.32, 0.26, 0.02, 0.14, DARK)
	k.box("N", 0.2, 1.021, -0.32, 0.2, 0.004, 0.1, rgb(150, 200, 240))
	k.box("P", 0, 0.75, -0.1, 0.3, 0.02, 0.4, WHITE)
end

DEFS.studyDesk = function(k)
	k.box("W", 0, 0.7, 0, 0.66, 0.025, 0.46, rgb(220, 190, 146))
	k.box("M", 0, 0.58, 0.02, 0.58, 0.02, 0.36, GREY)
	legs(k, 0.62, 0.42, 0.7, 0.03, "M", rgb(86, 110, 130))
	k.box("P", -0.1, 0.725, 0.02, 0.2, 0.012, 0.27, WHITE)
	k.box("P", 0.1, 0.725, 0.02, 0.2, 0.012, 0.27, rgb(250, 248, 240))
	for i = 0, 5 do
		k.box(
			"P",
			if i < 3 then -0.1 else 0.1,
			0.738,
			-0.06 + (i % 3) * 0.06,
			0.14,
			0.002,
			0.012,
			GREY
		)
	end
	k.box("P", 0.24, 0.725, 0.05, 0.05, 0.03, 0.18, PACK[k.rng:NextInteger(1, #PACK)])
	k.box("P", 0, 0.6, 0.02, 0.28, 0.06, 0.2, PACK[k.rng:NextInteger(1, #PACK)])
end

DEFS.lectern = function(k)
	k.box("W", 0, 0, 0, 0.7, 1.0, 0.45, rgb(150, 108, 72))
	k.box("W", 0, 1.0, 0, 0.78, 0.04, 0.52, rgb(120, 84, 56))
	k.box("P", 0, 1.04, 0.05, 0.4, 0.02, 0.28, DARK)
	k.box("P", 0, 0.3, -0.232, 0.5, 0.4, 0.014, rgb(176, 132, 92))
	k.cyl("M", 0.28, 1.04, -0.1, 0.015, 0.24, DARK)
	k.ball("P", 0.28, 1.27, -0.1, 0.045, DARK)
end

DEFS.bookcase = function(k)
	k.box("W", 0, 0, 0.13, 1.0, 1.9, 0.02, OAK)
	for _, x in { -0.49, 0.49 } do
		k.box("W", x, 0, 0, 0.025, 1.9, 0.28, OAK)
	end
	for r = 0, 5 do
		local y = 0.06 + r * 0.36
		k.box("W", 0, y, 0, 0.96, 0.025, 0.28, OAK)
		if r < 5 then
			local x = -0.46
			while x < 0.42 do
				local w = k.rng:NextNumber(0.022, 0.05)
				k.box(
					"P",
					x + w / 2,
					y + 0.025,
					0.01,
					w - 0.002,
					k.rng:NextNumber(0.2, 0.29),
					0.19,
					PACK[k.rng:NextInteger(1, #PACK)]
				)
				x += w + (if k.rng:NextNumber() < 0.06 then 0.07 else 0)
			end
		end
	end
end

DEFS.whiteboard = function(k) -- 벽걸이(뒤 벽면이 z=0), 폭 3m
	k.box("M", 0, 0.85, -0.02, 3.06, 1.26, 0.03, rgb(170, 174, 178))
	k.box("P", 0, 0.88, -0.037, 3.0, 1.2, 0.012, rgb(250, 251, 251))
	k.box("M", 0, 0.84, -0.08, 1.4, 0.02, 0.1, GREY)
	for i, c in { DARK, RED, BLUE } do
		k.box("P", -0.4 + i * 0.16, 0.86, -0.09, 0.12, 0.018, 0.02, c)
	end
	k.box("P", 0.4, 0.86, -0.09, 0.15, 0.04, 0.05, rgb(60, 80, 130))
end

-- ── 미용실·세탁·옷·음악·체육 ──────────────────────────────

DEFS.salonStation = function(k)
	k.box("P", 0, 0.75, 0.0, 1.0, 0.04, 0.36, WHITE)
	k.box("P", 0, 0.4, 0.05, 0.96, 0.35, 0.26, rgb(226, 220, 214))
	k.box("M", 0, 0.95, 0.15, 0.82, 1.15, 0.03, rgb(180, 150, 110))
	k.box("G", 0, 0.98, 0.13, 0.76, 1.09, 0.01, rgb(214, 228, 236))
	k.box("P", 0, 0.98, 0.137, 0.76, 1.09, 0.006, rgb(196, 212, 220))
	for _, x in { -0.45, 0.45 } do
		k.box("N", x, 1.05, 0.14, 0.03, 0.95, 0.03, rgb(255, 244, 224))
	end
	for i = 0, 6 do
		k.cyl(
			"P",
			-0.42 + i * 0.075,
			0.79,
			0.06,
			0.055,
			0.12 + (i % 3) * 0.05,
			DRINK[i % #DRINK + 1]
		)
	end
	k.box("P", 0.28, 0.79, 0, 0.08, 0.08, 0.2, DARK)
	k.cyl("P", 0.42, 0.79, -0.02, 0.08, 0.1, STEEL)
	k.box("M", 0.42, 0.86, -0.02, 0.012, 0.1, 0.006, STEEL)
end

DEFS.salonChair = function(k)
	k.cyl("M", 0, 0, 0, 0.6, 0.03, STEEL)
	k.cyl("M", 0, 0.03, 0, 0.09, 0.4, STEEL)
	k.box("F", 0, 0.42, 0, 0.56, 0.13, 0.52, rgb(38, 38, 42))
	k.box("F", 0, 0.56, 0.25, 0.52, 0.46, 0.1, rgb(38, 38, 42))
	for _, x in { -0.31, 0.31 } do
		k.box("F", x, 0.6, 0.02, 0.07, 0.06, 0.42, rgb(38, 38, 42))
		k.box("M", x, 0.44, 0.1, 0.03, 0.18, 0.03, STEEL)
	end
	k.box("M", 0, 0.2, -0.42, 0.4, 0.03, 0.14, STEEL)
	k.box("M", 0, 0.2, -0.3, 0.05, 0.03, 0.24, STEEL)
end

DEFS.shampooBed = function(k)
	k.box("F", 0, 0.32, -0.25, 0.62, 0.14, 1.15, rgb(44, 44, 48))
	k.box("P", 0, 0, -0.2, 0.44, 0.32, 0.9, rgb(210, 206, 200))
	k.box("P", 0, 0, 0.55, 0.6, 0.8, 0.5, WHITE)
	k.box("P", 0, 0.8, 0.55, 0.56, 0.12, 0.46, rgb(250, 250, 250))
	k.box("P", 0, 0.91, 0.55, 0.42, 0.012, 0.34, rgb(180, 190, 196))
	k.cyl("M", 0, 0.92, 0.72, 0.03, 0.2, STEEL)
	k.box("M", 0, 1.1, 0.64, 0.05, 0.03, 0.2, STEEL)
end

DEFS.washer = function(k) -- 대형 드럼 세탁기 + 위 건조기
	for i = 0, 1 do
		local y = i * 1.0
		k.box("M", 0, y + 0.02, 0, 0.82, 0.96, 0.8, rgb(216, 220, 224))
		k.box("P", 0, y + 0.8, -0.405, 0.78, 0.14, 0.014, rgb(48, 60, 80))
		k.box("N", 0.2, y + 0.84, -0.414, 0.18, 0.06, 0.004, rgb(130, 220, 250))
		k.pipe("M", 0, y + 0.42, -0.42, 0.62, 0.05, rgb(176, 180, 186), "z")
		k.pipe("P", 0, y + 0.42, -0.435, 0.48, 0.05, rgb(40, 50, 62), "z")
		k.box(
			"F",
			0.02,
			y + 0.26,
			-0.455,
			0.24,
			0.12,
			0.02,
			if i == 0 then rgb(110, 146, 190) else rgb(224, 196, 160)
		)
		k.box("P", 0.3, y + 0.38, -0.46, 0.04, 0.12, 0.05, DARK)
	end
end

-- 옷걸이에 걸린 옷: 어깨가 둥글고 소매가 옆으로 처진다. 가끔 바지가 섞인다. cover = 비닐을 씌운 세탁물.
local function clothes(k: Kit, w: number, y: number, long: number, cover: boolean?)
	local x = -w / 2 + 0.06
	while x < w / 2 - 0.05 do
		local c =
			PACK[k.rng:NextInteger(1, #PACK)]:Lerp(rgb(96, 94, 96), k.rng:NextNumber(0.35, 0.8))
		local l = long * k.rng:NextNumber(0.68, 1)
		local t = k.rng:NextNumber(0.035, 0.06)
		k.box("M", x, y - 0.06, 0, 0.006, 0.07, 0.006, STEEL)
		if k.rng:NextNumber() < 0.25 then
			k.box("M", x, y - 0.08, 0, 0.012, 0.012, 0.34, STEEL)
			k.box("F", x, y - 0.08 - l, 0, t * 0.7, l, 0.3, c)
		else
			k.box("F", x, y - 0.11, 0, t * 0.8, 0.04, 0.16, c)
			k.box("F", x, y - 0.15, 0, t, 0.05, 0.32, c)
			k.box("F", x, y - 0.13 - l, 0, t, l - 0.02, 0.36, c)
			for _, f in { -1, 1 } do
				k.box("F", x, y - 0.2 - l * 0.62, f * 0.215, t * 0.8, l * 0.62, 0.075, c)
			end
		end
		if cover and k.rng:NextNumber() < 0.6 then
			k.box("G", x, y - 0.2 - l, 0, t + 0.03, l + 0.12, 0.53, rgb(232, 240, 246))
		end
		x += t + k.rng:NextNumber(0.03, 0.075)
	end
end

DEFS.clothesRack = function(k)
	k.box("M", 0, 1.5, 0, 1.4, 0.03, 0.03, STEEL)
	for _, x in { -0.69, 0.69 } do
		k.box("M", x, 0.04, 0, 0.03, 1.48, 0.03, STEEL)
		k.box("M", x, 0, 0, 0.04, 0.04, 0.5, STEEL)
	end
	clothes(k, 1.3, 1.5, 0.85)
end

DEFS.laundryRail = function(k) -- 비닐 씌운 완성 세탁물 줄(천장 가까이)
	k.box("M", 0, 2.1, 0, 2.2, 0.035, 0.035, STEEL)
	clothes(k, 2.1, 2.1, 0.95, true)
end

DEFS.ironTable = function(k)
	k.box("F", 0, 0.85, 0, 1.4, 0.06, 0.5, rgb(206, 210, 214))
	legs(k, 1.2, 0.42, 0.85, 0.04, "M", STEEL)
	k.box("F", -0.1, 0.91, 0, 0.6, 0.015, 0.42, rgb(236, 240, 246))
	k.box("P", 0.4, 0.91, 0, 0.12, 0.07, 0.24, rgb(60, 100, 160))
	k.box("P", 0.4, 0.98, 0.02, 0.03, 0.05, 0.16, DARK)
	k.box("M", 0.55, 0, 0, 0.3, 0.55, 0.3, rgb(190, 60, 50))
end

DEFS.mannequin = function(k)
	local skin = rgb(226, 212, 198)
	k.cyl("M", 0, 0, 0, 0.36, 0.02, STEEL)
	for _, x in { -0.08, 0.08 } do
		k.box("F", x, 0.04, 0, 0.12, 0.8, 0.14, rgb(58, 70, 96))
	end
	k.box("F", 0, 0.82, 0, 0.34, 0.6, 0.19, rgb(222, 206, 184))
	for _, x in { -0.22, 0.22 } do
		k.box("F", x, 0.86, 0, 0.1, 0.54, 0.12, rgb(222, 206, 184))
		k.box("P", x, 0.74, 0, 0.07, 0.12, 0.08, skin)
	end
	k.cyl("P", 0, 1.42, 0, 0.09, 0.08, skin)
	k.ball("P", 0, 1.48, 0, 0.21, skin)
	k.box("F", 0, 1.38, -0.02, 0.24, 0.07, 0.22, rgb(150, 60, 60))
end

DEFS.foldTable = function(k) -- 접은 옷 매대
	k.box("W", 0, 0.72, 0, 1.3, 0.04, 0.75, PINE)
	k.box("W", 0, 0.3, 0, 1.2, 0.03, 0.65, PINE)
	legs(k, 1.26, 0.7, 0.72, 0.05, "W", OAK)
	for r = 0, 1 do
		for i = 0, 3 do
			local c = PACK[k.rng:NextInteger(1, #PACK)]:Lerp(WHITE, 0.25)
			for n = 0, 3 do
				k.box(
					"F",
					-0.46 + i * 0.31,
					0.76 + n * 0.035,
					-0.17 + r * 0.34,
					0.26,
					0.03,
					0.28,
					if n % 2 == 0 then c else c:Lerp(DARK, 0.15)
				)
			end
		end
	end
	for i = 0, 2 do
		k.box("P", -0.4 + i * 0.4, 0.33, 0, 0.32, 0.14, 0.4, rgb(210, 180, 140))
	end
end

DEFS.piano = function(k)
	local black = rgb(26, 26, 28)
	k.box("P", 0, 0, 0.1, 1.5, 1.22, 0.36, black)
	k.box("P", 0, 1.22, 0.08, 1.54, 0.03, 0.42, black)
	k.box("P", 0, 0.6, -0.2, 1.5, 0.08, 0.3, black)
	for _, x in { -0.71, 0.71 } do
		k.box("P", x, 0, -0.28, 0.07, 0.66, 0.08, black)
		k.box("P", x, 0.68, -0.2, 0.07, 0.12, 0.28, black)
	end
	k.box("P", 0, 0.68, -0.23, 1.34, 0.022, 0.16, rgb(248, 246, 238))
	for i = 0, 50 do
		k.box("P", -0.66 + i * 0.0264, 0.7, -0.23, 0.002, 0.004, 0.16, rgb(120, 118, 112))
		local n = i % 7
		if n ~= 2 and n ~= 6 then
			k.box("P", -0.647 + i * 0.0264, 0.7, -0.195, 0.013, 0.014, 0.09, black)
		end
	end
	k.box("P", 0, 0.86, -0.09, 0.6, 0.02, 0.05, black)
	k.box("P", -0.12, 0.88, -0.085, 0.22, 0.29, 0.012, WHITE)
	k.box("P", 0.12, 0.88, -0.085, 0.22, 0.29, 0.012, rgb(250, 248, 240))
	for i = 0, 4 do
		for _, x in { -0.12, 0.12 } do
			k.box("P", x, 0.92 + i * 0.05, -0.093, 0.18, 0.014, 0.003, rgb(130, 130, 130))
		end
	end
	for i = -1, 1 do
		k.box("M", i * 0.09, 0.05, -0.12, 0.04, 0.02, 0.1, YELLOW)
	end
end

DEFS.pianoStool = function(k)
	k.box("F", 0, 0.42, 0, 0.6, 0.08, 0.34, rgb(44, 40, 40))
	k.box("P", 0, 0.36, 0, 0.58, 0.06, 0.32, rgb(26, 26, 28))
	legs(k, 0.56, 0.3, 0.36, 0.05, "P", rgb(26, 26, 28))
end

DEFS.punchBag = function(k)
	k.cyl("F", 0, 0.7, 0, 0.36, 1.1, rgb(150, 36, 32))
	k.cyl("P", 0, 1.2, 0, 0.37, 0.1, DARK)
	k.cyl("P", 0, 0.8, 0, 0.37, 0.05, DARK)
	k.box("M", 0, 1.8, 0, 0.02, 0.9, 0.02, STEEL)
end

DEFS.trophyShelf = function(k)
	k.box("W", 0, 0, 0, 1.4, 0.8, 0.36, WALNUT)
	for r = 0, 2 do
		k.box("W", 0, 0.8 + r * 0.42, 0.02, 1.4, 0.03, 0.32, WALNUT)
		if r < 2 then
			for i = 0, 5 do
				local x, y = -0.55 + i * 0.22, 0.83 + r * 0.42
				k.box("P", x, y, 0, 0.09, 0.05, 0.09, DARK)
				k.cyl("M", x, y + 0.05, 0, 0.025, 0.12, YELLOW)
				k.cyl("M", x, y + 0.16, 0, 0.08, 0.07 + (i % 2) * 0.05, YELLOW)
			end
		end
	end
end

DEFS.mats = function(k) -- 2×2m 도장 매트(파랑·빨강 테두리)
	k.box("P", 0, 0, 0, 2.0, 0.03, 2.0, rgb(38, 86, 160))
	for i = -1, 1 do
		k.box("P", i * 0.667, 0.03, 0, 0.008, 0.002, 2.0, rgb(24, 56, 110))
		k.box("P", 0, 0.03, i * 0.667, 2.0, 0.002, 0.008, rgb(24, 56, 110))
	end
end

-- ── 정비소 ─────────────────────────────────────────────────

DEFS.lift = function(k) -- 2주식 리프트(차 올리는 팔 높이 1.55m)
	for _, s in { -1, 1 } do
		local x = s * 1.5
		k.box("M", x, 0, 0, 0.32, 3.0, 0.28, rgb(206, 52, 40))
		k.box("M", x - s * 0.15, 0.1, 0, 0.04, 2.8, 0.16, DARK)
		k.box("M", x, 0, 0, 0.55, 0.03, 0.6, DARK)
		k.box("M", x - s * 0.2, 1.4, 0, 0.2, 0.4, 0.34, rgb(70, 74, 80))
		for _, z in { -1, 1 } do
			local arm = k.box("M", s * 1.02, 1.45, z * 0.5, 0.9, 0.09, 0.11, rgb(236, 190, 40))
			arm.CFrame = CFrame.new(arm.Position) * CFrame.Angles(0, s * z * 0.85, 0)
			k.cyl("P", s * 0.72, 1.53, z * 0.84, 0.14, 0.05, DARK)
		end
	end
	k.box("P", 1.7, 1.1, -0.16, 0.16, 0.3, 0.06, rgb(60, 64, 70))
	k.cyl("P", 1.7, 1.3, -0.2, 0.05, 0.03, GREEN)
	k.cyl("P", 1.7, 1.18, -0.2, 0.05, 0.03, RED)
	k.box("M", 0, 2.95, 0, 3.0, 0.08, 0.12, rgb(206, 52, 40))
end

local function tyre(k: Kit, x: number, y: number, z: number, axis: string)
	k.pipe("P", x, y, z, 0.62, 0.2, rgb(28, 28, 30), axis)
	k.pipe("P", x, y, z, 0.4, 0.206, rgb(48, 48, 50), axis)
end

DEFS.tyreRack = function(k)
	for r = 0, 2 do
		local y = 0.12 + r * 0.72
		for _, z in { -0.18, 0.18 } do
			k.box("M", 0, y, z, 1.9, 0.04, 0.04, BLUE)
		end
		for i = 0, 7 do
			tyre(k, -0.8 + i * 0.228, y + 0.34, 0, "x")
		end
	end
	for _, x in { -0.95, 0.95 } do
		for _, z in { -0.25, 0.25 } do
			k.box("M", x, 0, z, 0.05, 2.2, 0.05, BLUE)
		end
	end
end

DEFS.tyreStack = function(k)
	for i = 0, 3 do
		k.cyl("P", 0, i * 0.21, 0, 0.62, 0.2, rgb(28, 28, 30))
		k.cyl("P", 0, i * 0.21 + 0.195, 0, 0.4, 0.012, rgb(16, 16, 18))
	end
end

DEFS.toolChest = function(k)
	k.box("M", 0, 0.12, 0, 0.75, 0.75, 0.46, RED)
	for i = 0, 5 do
		k.box("M", 0, 0.16 + i * 0.115, -0.235, 0.69, 0.1, 0.014, rgb(176, 34, 32))
		k.box("M", 0, 0.225 + i * 0.115, -0.248, 0.6, 0.014, 0.018, STEEL)
	end
	k.box("P", 0, 0.87, 0, 0.78, 0.02, 0.48, DARK)
	for _, x in { -0.3, 0.3 } do
		for _, z in { -0.16, 0.16 } do
			k.pipe("P", x, 0.06, z, 0.12, 0.05, DARK, "x")
		end
	end
	for i = 0, 5 do
		k.box("M", -0.3 + i * 0.1, 0.89, 0, 0.025, 0.012, 0.16 + i * 0.03, STEEL)
	end
	k.box("P", 0.27, 0.89, 0.05, 0.12, 0.08, 0.2, YELLOW)
end

DEFS.workbench = function(k)
	k.box("W", 0, 0.82, 0, 2.0, 0.06, 0.65, rgb(130, 96, 66))
	legs(k, 1.94, 0.6, 0.82, 0.07, "M", BLUE)
	k.box("M", 0, 0.25, 0, 1.9, 0.03, 0.55, BLUE)
	k.box("P", 0, 1.0, 0.31, 2.0, 1.0, 0.03, rgb(206, 208, 206))
	for i = 0, 10 do -- 공구판의 렌치·드라이버
		local x = -0.85 + i * 0.13
		local l = 0.16 + (i % 5) * 0.05
		k.box("M", x, 1.65 - l, 0.285, 0.022, l, 0.012, STEEL)
		k.box("M", x, 1.64, 0.285, 0.05, 0.04, 0.012, STEEL)
		if i < 7 then
			k.box("P", x, 1.2, 0.285, 0.03, 0.1, 0.03, if i % 2 == 0 then RED else YELLOW)
			k.box("M", x, 1.08, 0.285, 0.01, 0.12, 0.01, STEEL)
		end
	end
	k.box("M", -0.7, 0.88, -0.1, 0.16, 0.16, 0.26, rgb(50, 90, 150))
	k.box("M", -0.7, 0.96, -0.28, 0.2, 0.08, 0.06, rgb(50, 90, 150))
	for i = 0, 3 do
		k.cyl("P", 0.2 + i * 0.16, 0.88, 0.1, 0.11, 0.24, ({ BLUE, YELLOW, RED, GREEN })[i + 1])
		k.cyl("P", 0.2 + i * 0.16, 1.12, 0.1, 0.045, 0.03, DARK)
	end
	k.box("P", -0.5, 0.28, 0, 0.5, 0.3, 0.4, DARK)
	k.box("P", 0.4, 0.28, 0, 0.6, 0.24, 0.4, rgb(180, 140, 90))
end

DEFS.oilDrum = function(k)
	for i, x in { -0.32, 0.32 } do
		local c = if i == 1 then BLUE else rgb(190, 60, 40)
		k.cyl("M", x, 0, 0, 0.58, 0.88, c)
		for _, y in { 0.02, 0.29, 0.57, 0.85 } do
			k.cyl("M", x, y, 0, 0.6, 0.03, c:Lerp(DARK, 0.25))
		end
		k.cyl("M", x + 0.15, 0.88, 0, 0.06, 0.03, STEEL)
	end
	k.cyl("M", -0.32, 0.9, -0.05, 0.05, 0.4, STEEL)
	k.box("M", -0.32, 1.26, -0.18, 0.04, 0.04, 0.3, RED)
end

DEFS.compressor = function(k)
	k.pipe("M", 0, 0.42, 0, 0.46, 1.1, rgb(200, 60, 40), "x")
	for _, x in { -0.38, 0.38 } do
		k.box("M", x, 0, 0, 0.06, 0.22, 0.36, DARK)
	end
	k.box("M", -0.2, 0.65, 0, 0.36, 0.28, 0.28, rgb(80, 84, 90))
	k.box("M", 0.22, 0.65, 0, 0.3, 0.22, 0.24, BLUE)
	k.pipe("P", 0, 0.78, -0.18, 0.3, 0.05, DARK, "z")
	k.cyl("P", 0.5, 0.62, -0.1, 0.08, 0.03, WHITE)
end

DEFS.tyreChanger = function(k)
	k.box("M", 0, 0, 0, 0.8, 0.62, 0.7, rgb(206, 52, 40))
	k.cyl("M", 0, 0.62, -0.05, 0.46, 0.06, rgb(70, 74, 80))
	k.cyl("P", 0, 0.7, -0.05, 0.62, 0.2, rgb(28, 28, 30))
	k.cyl("M", 0, 0.72, -0.05, 0.4, 0.17, STEEL)
	k.box("M", 0, 0.62, 0.32, 0.14, 1.2, 0.12, rgb(70, 74, 80))
	k.box("M", 0, 1.7, 0.1, 0.1, 0.08, 0.56, rgb(70, 74, 80))
	k.box("M", 0, 0.95, -0.14, 0.05, 0.78, 0.05, STEEL)
	for i = -1, 1 do
		k.box("P", i * 0.2, 0.06, -0.4, 0.09, 0.03, 0.14, DARK)
	end
end

-- ── 식탁 + 의자 한 벌 ──────────────────────────────────────

-- 180도 돌리거나 옮긴 자리에 다른 물건을 그린다(상자·원통은 180도 대칭이라 자리만 뒤집으면 된다).
local function at(k: Kit, dx: number, dz: number, flip: boolean): Kit
	local s = if flip then -1 else 1
	return {
		rng = k.rng,
		box = function(l, x, y, z, sx, sy, sz, c)
			return k.box(l, dx + s * x, y, dz + s * z, sx, sy, sz, c)
		end,
		cyl = function(l, x, y, z, dia, h, c)
			return k.cyl(l, dx + s * x, y, dz + s * z, dia, h, c)
		end,
		pipe = function(l, x, y, z, dia, len, c, axis)
			return k.pipe(l, dx + s * x, y, dz + s * z, dia, len, c, axis)
		end,
		ball = function(l, x, y, z, dia, c)
			return k.ball(l, dx + s * x, y, dz + s * z, dia, c)
		end,
	}
end

local function withChairs(tableKey: string, chairKey: string, seats: { { number } })
	return function(k: Kit)
		DEFS[tableKey](k)
		for _, p in seats do
			DEFS[chairKey](at(k, p[1], p[2], p[2] < 0))
		end
	end
end
local FOUR = { { -0.3, -0.56 }, { 0.3, -0.56 }, { -0.3, 0.56 }, { 0.3, 0.56 } }
DEFS.setMeal = withChairs("tableMeal", "chairWood", FOUR)
DEFS.setGrill = withChairs("tableGrill", "stool", FOUR)
DEFS.setSnack = withChairs("tableSnack", "chairRed", FOUR)
DEFS.setCafe = withChairs("cafeTable", "chairCafe", { { 0, -0.62 }, { 0, 0.62 } })
DEFS.setStudy = withChairs("studyDesk", "chairStudy", { { 0, 0.45 } })

-- ── 합치기와 배치 ──────────────────────────────────────────

local cache: { [string]: { BasePart } } = {}

local function hash(text: string): number
	local h = 7
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 2147483647
	end
	return h
end

-- 부딪히는 재질 층(없으면 부피가 가장 큰 층, false = 지나갈 수 있음)
local COLLIDE: { [string]: any } = {
	lift = false,
	hoodPipe = false,
	kitchenHood = false,
	pendant = false,
	ceilingAC = false,
	laundryRail = false,
	mats = false,
	lightBox = false,
	whiteboard = false,
	punchBag = false,
	examBed = "P",
	setMeal = "P",
	setGrill = "M",
	setSnack = "P",
	setCafe = "P",
	setStudy = "P",
}

for key, draw in SchoolProps.defs do
	DEFS[key] = draw
end
for key, layer in SchoolProps.collide do
	COLLIDE[key] = layer
end

local function make(key: string): { BasePart }
	local bin: { [string]: { BasePart } } = {}
	local function add(layer: string, p: Part, color: Color3): Part
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.Color = color
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = ServerStorage
		bin[layer] = bin[layer] or {}
		table.insert(bin[layer], p)
		return p
	end
	local kit: Kit = {
		rng = Random.new(hash(key)),
		box = function(layer, x, y, z, sx, sy, sz, color)
			local p = Instance.new("Part")
			p.Size = V(sx, sy, sz) * SPM
			p.CFrame = CFrame.new(V(x, y + sy / 2, z) * SPM)
			return add(layer, p, color)
		end,
		cyl = function(layer, x, y, z, dia, h, color)
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Cylinder
			p.Size = V(h, dia, dia) * SPM
			p.CFrame = CFrame.new(V(x, y + h / 2, z) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
			return add(layer, p, color)
		end,
		pipe = function(layer, x, y, z, dia, len, color, axis)
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Cylinder
			p.Size = V(len, dia, dia) * SPM
			p.CFrame = CFrame.new(V(x, y, z) * SPM)
				* (if axis == "z" then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity)
			return add(layer, p, color)
		end,
		ball = function(layer, x, y, z, dia, color)
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Size = V(dia, dia, dia) * SPM
			p.CFrame = CFrame.new(V(x, y + dia / 2, z) * SPM)
			return add(layer, p, color)
		end,
	}
	DEFS[key](kit)
	local out: { BasePart } = {}
	for layer, parts in bin do
		local spec = LAYERS[layer]
		local whole: BasePart
		if #parts == 1 then
			whole = parts[1]
		else
			local first = table.remove(parts, 1) :: BasePart
			local union =
				first:UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
			first:Destroy()
			for _, p in parts do
				p:Destroy()
			end
			union.UsePartColor = false
			whole = union
		end
		whole.Name = key
		whole.Material = spec.material
		whole.Transparency = spec.transparency or 0
		whole.Reflectance = spec.reflectance or 0
		whole.Anchored = true
		whole.CanCollide = false
		whole.CanTouch = false
		whole.CanQuery = false
		whole.CastShadow = layer ~= "G" and layer ~= "N"
		whole:SetAttribute("Layer", layer)
		whole.Parent = nil
		table.insert(out, whole)
	end
	local want = COLLIDE[key]
	if want ~= false then
		local best: BasePart? = nil
		for _, p in out do
			if want ~= nil then
				if p:GetAttribute("Layer") == want then
					best = p
				end
			elseif
				not best
				or p.Size.X * p.Size.Y * p.Size.Z > best.Size.X * best.Size.Y * best.Size.Z
			then
				best = p
			end
		end
		if best then
			best.CanCollide = true
			best.CanQuery = true
		end
	end
	return out
end

-- 모든 물건을 한꺼번에 합친다(UnionAsync 는 서로 기다리지 않는다). 반환: 실패한 이름.
function ShopProps.prepare(): { string }
	local failed: { string } = {}
	local waiting = 0
	for key in DEFS do
		if not cache[key] then
			waiting += 1
			task.spawn(function()
				local ok, got = pcall(make, key)
				if ok then
					cache[key] = got
				else
					table.insert(failed, key .. ": " .. tostring(got))
				end
				waiting -= 1
			end)
		end
	end
	local stop = os.clock() + 60
	while waiting > 0 and os.clock() < stop do
		task.wait()
	end
	return failed
end

-- cf: 스터드 좌표의 바닥 중앙(정면 -Z). 반환: 놓은 파트.
function ShopProps.place(parent: Instance, key: string, cf: CFrame): { BasePart }
	local out: { BasePart } = {}
	for _, src in cache[key] or {} do
		local c = src:Clone()
		c.CFrame = cf * src.CFrame
		c.Parent = parent
		table.insert(out, c)
	end
	return out
end

return ShopProps
