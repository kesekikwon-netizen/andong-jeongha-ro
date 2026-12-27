--!strict
-- 학교 시설물 부품집: 칠판·사물함·급식대·농구대·실험대 등. 좌표 규칙은 ShopProps 와 같다
-- (원점 = 바닥 중앙, 정면 = -Z, 벽에 붙는 것은 뒤 벽면이 z = 0).

local rgb = Color3.fromRGB

local STEEL, GREY, DARK, WHITE =
	rgb(196, 200, 204), rgb(150, 154, 158), rgb(44, 46, 50), rgb(240, 240, 238)
local OAK, PINE = rgb(176, 132, 88), rgb(206, 170, 122)
local RED, BLUE, GREEN, YELLOW =
	rgb(196, 48, 42), rgb(42, 92, 168), rgb(58, 136, 82), rgb(236, 192, 62)
local ORANGE = rgb(214, 108, 40)
local PASTEL = {
	rgb(240, 196, 96),
	rgb(134, 186, 120),
	rgb(116, 172, 206),
	rgb(232, 150, 130),
	rgb(178, 156, 206),
}

local P: { [string]: (any) -> () } = {}

local function legs(k: any, x: number, z: number, h: number, t: number, color: Color3)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			k.box("M", sx * x, 0, sz * z, t, h, t, color)
		end
	end
end

-- 물칠판 3.8 m, 분필 받침, 지우개, 글씨
P.chalkboard = function(k)
	k.box("M", 0, 0.85, -0.03, 3.8, 1.3, 0.04, STEEL)
	k.box("P", 0, 0.89, -0.055, 3.7, 1.22, 0.012, rgb(38, 84, 62))
	k.box("M", 0, 0.82, -0.1, 3.7, 0.025, 0.12, STEEL)
	for i, c in { WHITE, YELLOW, rgb(230, 130, 130), WHITE } do
		k.box("P", -0.8 + i * 0.14, 0.845, -0.1, 0.08, 0.014, 0.014, c)
	end
	for _, x in { 0.6, 1.5 } do
		k.box("P", x, 0.845, -0.1, 0.14, 0.045, 0.06, rgb(70, 90, 150))
		k.box("P", x, 0.845, -0.1, 0.145, 0.015, 0.065, DARK)
	end
end

-- 두 단 사물함
P.lockers = function(k)
	k.box("P", 0, 0, 0, 1.6, 0.08, 0.38, DARK)
	k.box("P", 0, 0.08, 0.01, 1.6, 0.94, 0.38, rgb(228, 226, 218))
	for r = 0, 1 do
		for i = 0, 4 do
			local x, y = -0.64 + i * 0.32, 0.1 + r * 0.46
			k.box("P", x, y, -0.185, 0.3, 0.43, 0.02, PASTEL[(i + r * 2) % 5 + 1])
			k.box("P", x, y + 0.29, -0.197, 0.14, 0.06, 0.004, WHITE)
			k.box("M", x + 0.11, y + 0.16, -0.2, 0.015, 0.07, 0.012, GREY)
		end
	end
	k.box("W", 0, 1.02, 0, 1.64, 0.03, 0.42, OAK)
	for i, c in { RED, BLUE, GREEN } do
		k.box("P", -0.9 + i * 0.36, 1.05, 0.04, 0.24, 0.16 + i * 0.02, 0.2, c)
	end
end

P.broomLocker = function(k)
	k.box("M", 0, 0, 0, 0.6, 1.8, 0.45, rgb(176, 184, 188))
	k.box("M", -0.4, 0.05, -0.36, 0.3, 1.7, 0.02, rgb(190, 198, 202))
	k.box("P", 0.05, 0.05, -0.228, 0.46, 1.7, 0.006, DARK)
	for i, c in { GREEN, BLUE, YELLOW } do
		local x = -0.2 + i * 0.12
		k.box("W", x, 0.35, -0.24, 0.025, 1.15, 0.025, PINE)
		k.box("P", x, 0.08, -0.25, 0.1, 0.28, 0.05, c)
	end
end

P.trashBins = function(k)
	for i, c in { GREEN, BLUE } do
		local x = -0.6 + i * 0.4
		k.box("P", x, 0, 0, 0.34, 0.55, 0.32, c)
		k.box("P", x, 0.55, 0, 0.36, 0.05, 0.34, DARK)
		k.box("P", x, 0.3, -0.162, 0.2, 0.12, 0.004, WHITE)
	end
end

P.shoeRack = function(k)
	k.box("W", 0, 0, 0.17, 2.0, 1.3, 0.02, OAK)
	for i = 0, 5 do
		k.box("W", -1 + i * 0.4, 0, 0, 0.02, 1.3, 0.34, OAK)
	end
	for r = 0, 5 do
		k.box("W", 0, r * 0.256, 0, 2.0, 0.02, 0.34, OAK)
		for i = 0, 4 do
			if r < 5 and k.rng:NextNumber() < 0.75 then
				local c = PASTEL[k.rng:NextInteger(1, 5)]
				for _, dx in { -0.06, 0.06 } do
					k.box("P", -0.8 + i * 0.4 + dx, r * 0.256 + 0.02, -0.03, 0.08, 0.07, 0.22, c)
					k.box(
						"P",
						-0.8 + i * 0.4 + dx,
						r * 0.256 + 0.02,
						-0.03,
						0.085,
						0.02,
						0.225,
						WHITE
					)
				end
			end
		end
	end
end

-- 급식 식탁: 긴 상판 + 붙박이 둥근 의자 6 + 식판
P.lunchSet = function(k)
	k.box("P", 0, 0.7, 0, 1.8, 0.035, 0.76, rgb(228, 236, 228))
	k.box("M", 0, 0.62, 0, 1.6, 0.06, 0.06, STEEL)
	for _, x in { -0.7, 0.7 } do
		k.box("M", x, 0, 0, 0.06, 0.62, 0.06, STEEL)
		k.box("M", x, 0, 0, 0.06, 0.04, 1.3, STEEL)
	end
	for _, z in { -0.62, 0.62 } do
		k.box("M", 0, 0.3, z, 1.5, 0.05, 0.05, STEEL)
		for i = -1, 1 do
			k.cyl("P", i * 0.6, 0.42, z, 0.3, 0.035, PASTEL[(i + 1) % 2 * 2 + 1])
			k.cyl("M", i * 0.6, 0.32, z, 0.05, 0.1, STEEL)
			if (i + (if z > 0 then 1 else 0)) % 2 == 0 then
				local tz = z * 0.32
				k.box("M", i * 0.6, 0.735, tz, 0.4, 0.015, 0.29, STEEL)
				k.cyl("P", i * 0.6 - 0.1, 0.75, tz + 0.05, 0.13, 0.03, WHITE)
				k.cyl("P", i * 0.6 + 0.1, 0.75, tz + 0.05, 0.12, 0.02, rgb(170, 84, 44))
				k.box("P", i * 0.6 - 0.12, 0.75, tz - 0.08, 0.09, 0.02, 0.08, RED)
				k.box("P", i * 0.6, 0.75, tz - 0.08, 0.09, 0.02, 0.08, GREEN)
				k.box("P", i * 0.6 + 0.12, 0.75, tz - 0.08, 0.09, 0.025, 0.08, YELLOW)
			end
		end
	end
end

-- 배식대: 음식 통 다섯, 유리 가림막, 식판 레일
P.serveLine = function(k)
	k.box("M", 0, 0, 0.05, 2.4, 0.86, 0.66, rgb(206, 210, 212))
	k.box("M", 0, 0.86, 0.05, 2.44, 0.03, 0.7, STEEL)
	k.box("M", 0, 0.8, -0.42, 2.4, 0.02, 0.26, STEEL)
	local food = { WHITE, rgb(150, 64, 34), rgb(196, 54, 40), rgb(70, 128, 56), rgb(226, 178, 80) }
	for i, c in food do
		local x = -1.38 + i * 0.46
		k.box("M", x, 0.89, 0.08, 0.42, 0.05, 0.5, GREY)
		k.box("P", x, 0.92, 0.08, 0.37, 0.035, 0.45, c)
		k.box("M", x + 0.1, 0.95, 0.16, 0.02, 0.02, 0.34, STEEL)
	end
	for _, x in { -1.18, 0, 1.18 } do
		k.box("M", x, 0.89, -0.22, 0.03, 0.42, 0.03, STEEL)
	end
	k.box("G", 0, 0.98, -0.23, 2.36, 0.32, 0.012, rgb(220, 236, 240))
end

-- 국통·밥통 수레
P.soupCart = function(k)
	k.box("M", 0, 0.5, 0, 1.0, 0.03, 0.55, STEEL)
	k.box("M", 0, 0.16, 0, 1.0, 0.03, 0.55, STEEL)
	legs(k, 0.46, 0.24, 0.52, 0.03, GREY)
	for _, x in { -0.25, 0.25 } do
		k.cyl("M", x, 0.53, 0, 0.42, 0.36, rgb(210, 214, 216))
		k.cyl("M", x, 0.89, 0, 0.44, 0.025, STEEL)
		k.cyl("P", x, 0.915, 0, 0.05, 0.04, DARK)
	end
	for i = 0, 5 do
		k.box("M", 0, 0.19 + i * 0.02, 0, 0.42, 0.015, 0.3, if i % 2 == 0 then STEEL else GREY)
	end
end

-- 급식 우유 상자
P.milkCrates = function(k)
	k.box("M", 0, 0, 0, 0.9, 0.5, 0.5, STEEL)
	for _, x in { -0.22, 0.22 } do
		k.box("P", x, 0.5, 0, 0.4, 0.2, 0.36, BLUE)
		for i = 0, 3 do
			for j = 0, 2 do
				k.box("P", x - 0.135 + i * 0.09, 0.53, -0.1 + j * 0.1, 0.07, 0.2, 0.07, WHITE)
				k.box("P", x - 0.135 + i * 0.09, 0.73, -0.1 + j * 0.1, 0.07, 0.012, 0.07, GREEN)
			end
		end
	end
end

-- 벽에서 뻗은 농구대. 링 높이 2.6 m(초등용)
P.hoop = function(k)
	for _, y in { 2.6, 3.4 } do
		for _, x in { -0.5, 0.5 } do
			k.box("M", x, y, -0.5, 0.05, 0.05, 1.0, GREY)
		end
	end
	k.box("P", 0, 2.5, -1.02, 1.8, 1.05, 0.04, WHITE)
	for _, b in { { 0, 2.5, 1.8, 0.04 }, { 0, 3.51, 1.8, 0.04 } } do
		k.box("P", b[1], b[2], -1.045, b[3], b[4], 0.006, RED)
	end
	for _, x in { -0.88, 0.88 } do
		k.box("P", x, 2.5, -1.045, 0.04, 1.05, 0.006, RED)
	end
	for _, y in { 2.66, 3.09 } do
		k.box("P", 0, y, -1.045, 0.6, 0.035, 0.006, RED)
	end
	for _, x in { -0.28, 0.28 } do
		k.box("P", x, 2.66, -1.045, 0.035, 0.46, 0.006, RED)
	end
	k.box("M", 0, 2.58, -1.09, 0.16, 0.06, 0.1, ORANGE)
	for i = 0, 11 do
		local a = i / 12 * 2 * math.pi
		local x, z = math.cos(a) * 0.225, -1.37 + math.sin(a) * 0.225
		k.ball("M", x, 2.6, z, 0.035, ORANGE)
		k.ball(
			"M",
			x * 0.966 - (z + 1.37) * 0.259,
			2.6,
			-1.37 + (z + 1.37) * 0.966 + x * 0.259,
			0.035,
			ORANGE
		)
		for r = 0, 2 do
			local s = 0.95 - r * 0.14
			k.box("P", x * s, 2.48 - r * 0.13, -1.37 + (z + 1.37) * s, 0.01, 0.12, 0.01, WHITE)
		end
	end
end

P.ballCart = function(k)
	k.box("M", 0, 0.12, 0, 1.1, 0.03, 0.5, BLUE)
	for _, y in { 0.45, 0.85 } do
		for _, z in { -0.25, 0.25 } do
			k.box("M", 0, y, z, 1.1, 0.025, 0.025, BLUE)
		end
		for _, x in { -0.55, 0.55 } do
			k.box("M", x, y, 0, 0.025, 0.025, 0.5, BLUE)
		end
	end
	legs(k, 0.55, 0.25, 0.88, 0.025, BLUE)
	for i = -1, 1 do
		for _, z in { -0.12, 0.12 } do
			k.ball("P", i * 0.3, 0.15, z, 0.23, if z > 0 then ORANGE else rgb(196, 92, 34))
			k.ball("P", i * 0.3 + 0.05, 0.38, z, 0.23, if i == 0 then WHITE else ORANGE)
		end
	end
end

-- 뜀틀 5단
P.vault = function(k)
	for i = 0, 4 do
		local w = 1.1 - i * 0.05
		k.box(
			"W",
			0,
			0.02 + i * 0.19,
			0,
			w,
			0.175,
			0.72 - i * 0.09,
			if i % 2 == 0 then PINE else OAK
		)
		k.box("P", 0, 0.08 + i * 0.19, -(0.361 - i * 0.045), 0.24, 0.05, 0.004, DARK)
	end
	k.box("F", 0, 0.97, 0, 0.92, 0.12, 0.36, rgb(180, 130, 84))
end

P.matStack = function(k)
	for i = 0, 5 do
		local c = if i % 2 == 0 then rgb(40, 96, 168) else rgb(52, 112, 184)
		k.box("F", (i % 3 - 1) * 0.02, i * 0.07, 0, 2.0, 0.065, 1.1, c)
		k.box("P", (i % 3 - 1) * 0.02, i * 0.07 + 0.02, -0.555, 0.4, 0.03, 0.01, WHITE)
	end
end

P.mat = function(k)
	k.box("F", 0, 0, 0, 2.0, 0.06, 1.1, rgb(40, 96, 168))
	for _, x in { -0.5, 0, 0.5 } do
		k.box("F", x, 0.06, 0, 0.01, 0.002, 1.1, rgb(28, 70, 130))
	end
end

P.cone = function(k)
	k.box("P", 0, 0, 0, 0.3, 0.025, 0.3, ORANGE)
	for i = 0, 5 do
		k.cyl(
			"P",
			0,
			0.025 + i * 0.07,
			0,
			0.21 - i * 0.032,
			0.07,
			if i == 2 or i == 4 then WHITE else ORANGE
		)
	end
end

P.flag = function(k)
	k.cyl("P", 0, 0, 0, 0.4, 0.08, DARK)
	k.cyl("M", 0, 0.08, 0, 0.035, 1.9, WHITE)
	k.box("F", 0.24, 1.55, 0, 0.44, 0.32, 0.015, RED)
end

-- 접이의자 다섯
P.chairRow = function(k)
	for i = -2, 2 do
		local x = i * 0.56
		k.box("F", x, 0.43, 0, 0.4, 0.035, 0.38, rgb(48, 66, 104))
		k.box("F", x, 0.62, 0.19, 0.4, 0.2, 0.025, rgb(48, 66, 104))
		for _, dx in { -0.19, 0.19 } do
			k.box("M", x + dx, 0, -0.14, 0.022, 0.43, 0.022, STEEL)
			k.box("M", x + dx, 0, 0.19, 0.022, 0.82, 0.022, STEEL)
		end
	end
end

P.micStand = function(k)
	k.cyl("M", 0, 0, 0, 0.3, 0.02, DARK)
	k.cyl("M", 0, 0.02, 0, 0.022, 1.15, DARK)
	k.cyl("M", 0, 1.17, 0, 0.04, 0.12, DARK)
	k.ball("M", 0, 1.27, 0, 0.065, GREY)
end

-- 조명·음향 조작대
P.console = function(k)
	k.box("P", 0, 0, 0, 1.2, 0.8, 0.55, rgb(58, 60, 66))
	k.box("P", 0, 0.8, 0, 1.24, 0.05, 0.6, DARK)
	for i = 0, 9 do
		k.box("M", -0.48 + i * 0.1, 0.852, -0.08, 0.012, 0.004, 0.24, GREY)
		k.box("P", -0.48 + i * 0.1, 0.852, -0.16 + (i * 7 % 5) * 0.04, 0.035, 0.03, 0.03, WHITE)
		k.box(
			"N",
			-0.48 + i * 0.1,
			0.852,
			0.12,
			0.025,
			0.015,
			0.025,
			if i % 3 == 0 then RED else GREEN
		)
	end
	k.box("P", 0.3, 0.85, 0.22, 0.5, 0.34, 0.04, DARK)
	k.box("N", 0.3, 0.88, 0.197, 0.45, 0.27, 0.004, rgb(120, 160, 190))
end

-- 실험대: 개수대, 비커, 의자 넷
P.labBench = function(k)
	k.box("W", 0, 0, 0, 1.7, 0.8, 0.6, rgb(190, 170, 140))
	k.box("P", 0, 0.8, 0, 1.9, 0.04, 0.85, rgb(46, 52, 54))
	k.box("M", 0.65, 0.835, 0, 0.42, 0.012, 0.34, GREY)
	k.cyl("M", 0.65, 0.84, 0.24, 0.03, 0.28, STEEL)
	k.box("M", 0.65, 1.1, 0.14, 0.03, 0.03, 0.22, STEEL)
	for i, c in { rgb(90, 170, 220), rgb(230, 120, 80), rgb(150, 210, 120) } do
		local x = -0.75 + i * 0.26
		k.cyl("P", x, 0.84, -0.12, 0.085, 0.07, c)
		k.cyl("G", x, 0.84, -0.12, 0.1, 0.14, rgb(226, 240, 244))
	end
	k.box("W", -0.5, 0.84, 0.18, 0.4, 0.1, 0.08, PINE)
	for i = 0, 3 do
		k.cyl("G", -0.64 + i * 0.1, 0.87, 0.18, 0.025, 0.16, rgb(226, 240, 244))
	end
	for _, x in { -0.5, 0.35 } do
		for _, z in { -0.68, 0.68 } do
			k.cyl("P", x, 0.46, z, 0.3, 0.04, rgb(70, 110, 150))
			k.cyl("M", x, 0.02, z, 0.05, 0.44, STEEL)
			k.cyl("M", x, 0, z, 0.32, 0.02, STEEL)
		end
	end
end

P.labCabinet = function(k)
	k.box("P", 0, 0, 0, 1.2, 1.9, 0.04, WHITE)
	for _, x in { -0.59, 0.59 } do
		k.box("P", x, 0, -0.2, 0.025, 1.9, 0.4, WHITE)
	end
	for r = 0, 4 do
		k.box("P", 0, r * 0.46, -0.2, 1.18, 0.025, 0.4, WHITE)
		if r < 4 then
			for i = 0, 5 do
				local c = PASTEL[k.rng:NextInteger(1, 5)]
				local h = k.rng:NextNumber(0.12, 0.28)
				k.cyl(
					"P",
					-0.46 + i * 0.18,
					r * 0.46 + 0.025,
					-0.2,
					0.1,
					h,
					if r < 2 then c else WHITE
				)
				k.cyl("P", -0.46 + i * 0.18, r * 0.46 + 0.025 + h, -0.2, 0.05, 0.04, DARK)
			end
		end
	end
	k.box("G", 0, 0.03, -0.4, 1.16, 1.84, 0.012, rgb(220, 236, 240))
end

P.skeleton = function(k) -- 인체 골격 모형
	local bone = rgb(236, 228, 206)
	k.cyl("M", 0, 0, 0, 0.45, 0.03, DARK)
	k.cyl("M", 0, 0.03, 0.06, 0.03, 1.4, GREY)
	k.ball("P", 0, 1.42, 0, 0.2, bone)
	k.box("P", 0, 1.4, -0.05, 0.1, 0.06, 0.1, bone)
	for i = 0, 5 do
		k.box("P", 0, 0.98 + i * 0.065, 0, 0.3 - math.abs(i - 3) * 0.03, 0.025, 0.17, bone)
	end
	k.box("P", 0, 0.78, 0, 0.28, 0.12, 0.14, bone)
	k.cyl("P", 0, 0.8, 0.03, 0.05, 0.6, bone)
	for _, x in { -1, 1 } do
		k.cyl("P", x * 0.09, 0.08, 0, 0.045, 0.72, bone)
		k.cyl("P", x * 0.2, 0.68, 0, 0.035, 0.66, bone)
		k.box("P", x * 0.09, 0.03, -0.05, 0.07, 0.05, 0.2, bone)
	end
end

-- 도서실: 반납 수레, 열람 책상
P.bookCart = function(k)
	for _, y in { 0.2, 0.6, 1.0 } do
		k.box("M", 0, y, 0, 0.9, 0.025, 0.4, rgb(90, 130, 150))
		if y < 0.9 then
			local x = -0.42
			while x < 0.38 do
				local w = k.rng:NextNumber(0.025, 0.05)
				k.box(
					"P",
					x + w / 2,
					y + 0.025,
					0,
					w,
					k.rng:NextNumber(0.2, 0.28),
					0.2,
					PASTEL[k.rng:NextInteger(1, 5)]
				)
				x += w + 0.003
			end
		end
	end
	legs(k, 0.44, 0.19, 1.02, 0.025, rgb(90, 130, 150))
	for i = 0, 3 do
		k.box("P", -0.2, 1.025 + i * 0.035, 0, 0.22, 0.032, 0.28, PASTEL[i + 1])
	end
end

P.readTable = function(k)
	k.box("W", 0, 0.68, 0, 1.7, 0.04, 0.95, PINE)
	legs(k, 0.78, 0.4, 0.68, 0.06, OAK)
	for i, c in { RED, BLUE, GREEN } do
		k.box("P", -0.9 + i * 0.45, 0.72, if i == 2 then 0.2 else -0.2, 0.2, 0.025, 0.27, c)
	end
	for _, x in { -0.42, 0.42 } do
		for _, z in { -0.72, 0.72 } do
			k.box("W", x, 0.4, z, 0.38, 0.03, 0.36, PASTEL[2])
			k.box("W", x, 0.6, z + (if z > 0 then 0.17 else -0.17), 0.38, 0.2, 0.025, PASTEL[2])
			for _, dx in { -0.17, 0.17 } do
				for _, dz in { -0.16, 0.16 } do
					k.box("W", x + dx, 0, z + dz, 0.03, 0.4, 0.03, OAK)
				end
			end
		end
	end
end

-- 문이 닫힌 두 짝 방화문(계단실)
P.stairDoor = function(k)
	k.box("M", 0, 0, -0.03, 1.9, 2.25, 0.05, rgb(120, 126, 128))
	for _, x in { -0.45, 0.45 } do
		k.box("M", x, 0.02, -0.065, 0.86, 2.15, 0.03, rgb(168, 176, 172))
		k.box("G", x, 1.2, -0.085, 0.24, 0.6, 0.01, rgb(200, 216, 220))
		k.box("M", x - (if x > 0 then 0.33 else -0.33), 0.95, -0.1, 0.03, 0.26, 0.04, STEEL)
	end
	k.box("N", 0, 2.32, -0.05, 0.5, 0.18, 0.04, rgb(40, 150, 84))
end

return {
	defs = P,
	-- 지나갈 수 있는 것(false)과 부딪히는 층
	collide = {
		chalkboard = false,
		mat = false,
		hoop = false,
		cone = false,
		flag = false,
		trashBins = false,
		micStand = false,
		skeleton = false,
		lunchSet = "P",
		labBench = "W",
		stairDoor = "M",
	} :: { [string]: any },
}
