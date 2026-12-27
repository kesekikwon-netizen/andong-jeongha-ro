--!strict
-- 하회 탈춤마당: 하회마을을 본뜬 초가집과 기와집, 돌담 골목, 삼신당 느티나무, 가운데 탈춤판, 강 건너 부용대 절벽.

local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local v = Vector3.new
local EARTH, STRAW, POST = rgb(142, 110, 78), rgb(206, 170, 104), rgb(92, 64, 44)
local CLAY, TILE, STONE = rgb(226, 206, 172), rgb(58, 62, 74), rgb(128, 122, 114)
local PAPER, FLAME = rgb(255, 214, 146), rgb(255, 150, 60)
local GLOW, AIR = { mat = Kit.NEON, solid = false }, { solid = false }
local FIVE = {
	rgb(42, 96, 206),
	rgb(214, 48, 56),
	rgb(250, 206, 60),
	rgb(246, 246, 240),
	rgb(40, 44, 56),
}

local function house(k: Kit.Kit, x: number, z: number, yaw: number, tiled: boolean)
	local h = k:at(x, 0, z, yaw)
	h:box(0, 0, 0, 9.6, 0.45, 6.4, STONE, { mat = Enum.Material.Slate })
	h:box(0, 0.45, 0, 8, 2.8, 4.6, CLAY)
	for i = -2, 2 do
		h:box(i * 2, 0.45, 2.33, 0.24, 2.8, 0.2, POST, AIR)
		h:box(i * 2, 0.45, -2.33, 0.24, 2.8, 0.2, POST, AIR)
	end
	for _, y in { 0.45, 2.95 } do
		h:box(0, y, 0, 8.2, 0.22, 4.82, POST, AIR)
	end
	-- 불 켜진 창호문과 문살
	for i = -1, 1 do
		h:box(i * 2, 0.8, 2.36, 1.5, 1.95, 0.06, PAPER, GLOW)
		for j = -1, 1 do
			h:box(i * 2 + j * 0.42, 0.8, 2.42, 0.06, 1.95, 0.05, POST, AIR)
		end
		for j = 0, 3 do
			h:box(i * 2, 0.95 + j * 0.5, 2.42, 1.5, 0.05, 0.05, POST, AIR)
		end
	end
	h:box(0, 0.45, 2.95, 6, 0.3, 1.1, POST:Lerp(CLAY, 0.25), AIR) -- 툇마루
	if tiled then
		for _, s in { -1, 1 } do
			h:box(0, 3.95, s * 1.85, 10.4, 0.34, 4.5, TILE, {
				turn = CFrame.Angles(s * 0.44, 0, 0),
			})
			for i = -9, 9 do
				h:box(i * 0.55, 4.13, s * 1.85, 0.16, 0.16, 4.5, rgb(78, 84, 98), {
					turn = CFrame.Angles(s * 0.44, 0, 0),
					solid = false,
				})
			end
			h:box(s * 5.2, 3.5, 0, 0.12, 1.6, 2.6, CLAY, AIR)
			h:box(
				s * 5,
				5.05,
				0,
				0.9,
				0.5,
				0.5,
				TILE,
				{ turn = CFrame.Angles(0, 0, s * 0.35), solid = false }
			)
		end
		h:box(0, 4.85, 0, 9.4, 0.5, 0.55, TILE, AIR)
	else
		for i = 0, 4 do
			local t = i / 4
			h:ball(
				0,
				3.3 + t * 0.5,
				0,
				11.2 - t * 1.8,
				STRAW:Lerp(rgb(166, 130, 74), t * 0.5),
				{ solid = i == 4 },
				2 + t * 1.5,
				7.8 - t * 1.4
			)
		end
		for i = -3, 3 do
			h:bar(
				v(i * 1.3, 3.5, 3.5),
				v(i * 1.3, 5.62 - math.abs(i) * 0.13, 0),
				0.07,
				rgb(120, 92, 52),
				AIR
			)
		end
		-- 지붕 위의 박
		h:ball(2.2, 5.5, 1.2, 0.9, rgb(236, 240, 206), AIR)
		h:ball(-1.6, 5.6, 0.9, 0.7, rgb(220, 232, 180), AIR)
	end
	for i = 0, 2 do -- 장독
		local d = 1.1 - i * 0.18
		h:ball(-5.8 + i * 0.2, 0.55, -1.6 + i * 1.5, d, rgb(96, 54, 40), AIR, 1.2, d)
		h:tube(-5.8 + i * 0.2, 1.1, -1.6 + i * 1.5, d * 0.7, 0.12, rgb(70, 40, 32), AIR)
	end
end

local function wall(k: Kit.Kit, ax: number, az: number, bx: number, bz: number)
	local a, b = v(ax, 0, az), v(bx, 0, bz)
	local mid, len = (a + b) / 2, (b - a).Magnitude
	local w = k:at(mid.X, 0, mid.Z, math.atan2(-(bz - az), bx - ax))
	w:box(0, 0, 0, len, 1.5, 0.6, rgb(150, 124, 96), { mat = Enum.Material.Cobblestone })
	w:box(0, 1.5, 0, len + 0.3, 0.16, 1.1, TILE, AIR)
	w:box(0, 1.66, 0, len + 0.3, 0.16, 0.4, TILE, AIR)
end

-- 큰 하회탈
local function mask(k: Kit.Kit, x: number, z: number, yaw: number, face: Color3, smile: boolean)
	local m = k:at(x, 0, z, yaw)
	for _, s in { -1, 1 } do
		m:bar(v(s * 2.6, 0, 1.6), v(s * 1.6, 5.4, 0.4), 0.5, POST)
	end
	m:ball(0, 6.4, 0, 7.4, face, nil, 9.2, 2.8)
	m:ball(0, 6.1, -1.5, 1.7, face:Lerp(POST, 0.18), AIR, 2.7, 1.7)
	for _, s in { -1, 1 } do
		for i = -2, 2 do
			-- 웃는 눈과 눈썹
			m:box(
				s * 1.8 + i * 0.4,
				7.15 - math.abs(i) * 0.14,
				-1.36 + math.abs(s * 1.8 + i * 0.4) * 0.12,
				0.46,
				0.24,
				0.3,
				rgb(30, 22, 24),
				{ solid = false, turn = CFrame.Angles(0, 0, -i * 0.3) }
			)
			m:box(
				s * 1.85 + i * 0.45,
				8.25 - i * i * 0.07,
				-1.12 + math.abs(s * 1.8 + i * 0.4) * 0.12,
				0.5,
				0.34,
				0.3,
				rgb(66, 38, 28),
				{ solid = false, turn = CFrame.Angles(0, 0, -i * 0.2) }
			)
		end
		m:ball(s * 2.25, 5.5, -1.05, 1.2, rgb(214, 92, 74), AIR, 1.1, 0.5)
	end
	for i = -4, 4 do
		local y = 4.05 + (if smile then i * i * 0.055 else -i * i * 0.02)
		m:box(i * 0.42, y, -1.32 + math.abs(i) * 0.07, 0.46, 0.5, 0.3, rgb(120, 28, 28), AIR)
	end
	m:box(0, 4.35, -1.45, 1.5, 0.2, 0.2, rgb(250, 246, 230), AIR)
	Kit.light(m:ball(0, 1.2, -3.4, 0.5, FLAME, GLOW), FLAME, 15, 1.6)
end

local function brazier(k: Kit.Kit, x: number, z: number)
	local b = k:at(x, 0, z)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		b:bar(v(math.cos(a) * 0.8, 0, math.sin(a) * 0.8), v(0, 1.5, 0), 0.13, POST, AIR)
	end
	b:tube(0, 1.3, 0, 1.5, 0.5, rgb(44, 40, 44))
	local coal = b:ball(0, 1.8, 0, 1, FLAME, GLOW, 0.5, 1)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 7, 9
	fire.Color, fire.SecondaryColor = FLAME, rgb(255, 224, 120)
	fire.Parent = coal
	Kit.light(coal, FLAME, 15, 1.8)
end

local function jangseung(k: Kit.Kit, x: number, z: number, yaw: number, words: string, red: boolean)
	local p = k:at(x, 0, z, yaw)
	p:tube(0, 0, 0, 0.9, 4.2, if red then rgb(150, 84, 56) else rgb(132, 104, 76))
	p:box(0, 4.1, 0, 1.5, 0.3, 1.3, rgb(40, 36, 40), AIR)
	p:box(0, 4.4, 0, 0.9, 0.5, 0.8, rgb(40, 36, 40), AIR)
	for _, s in { -1, 1 } do
		p:ball(s * 0.24, 3.6, -0.42, 0.34, rgb(250, 246, 234), GLOW)
		p:ball(s * 0.24, 3.6, -0.57, 0.15, rgb(20, 18, 24), AIR)
	end
	p:ball(0, 3.2, -0.5, 0.34, rgb(190, 100, 70), AIR, 0.6, 0.4)
	p:box(0, 2.6, -0.44, 0.6, 0.22, 0.12, rgb(250, 246, 234), AIR)
	local plate = p:box(0, 0.5, -0.44, 0.5, 1.9, 0.08, rgb(236, 214, 170), AIR)
	Kit.words(plate, Enum.NormalId.Front, words, rgb(30, 24, 26))
end

local function stage(k: Kit.Kit)
	k:tube(0, 0, 0, 20, 0.1, STRAW, AIR)
	for i = 1, 4 do
		k:tube(
			0,
			0.02 + i * 0.02,
			0,
			20 - i * 4,
			0.1,
			if i % 2 == 1 then rgb(182, 144, 84) else STRAW,
			AIR
		)
	end
	-- 한가운데의 높은 등대와 사방으로 뻗은 청사초롱 줄
	k:tube(0, 0, 0, 0.7, 13, POST)
	k:ball(0, 13.4, 0, 1.6, rgb(255, 226, 130), GLOW)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local x, z = math.cos(a) * 17, math.sin(a) * 17
		k:tube(x, 0, z, 0.3, 6.5, POST)
		k:box(x, 3.4, z, 0.06, 2.8, 1, FIVE[i % 5 + 1], {
			solid = false,
			turn = CFrame.Angles(0, -a + 0.5, 0),
		})
		local from, to = v(0, 12.6, 0), v(x, 6.4, z)
		local last = from
		for j = 1, 6 do
			local t = j / 6
			local p = from:Lerp(to, t) - v(0, math.sin(t * math.pi) * 1.6, 0)
			k:bar(last, p, 0.05, POST, AIR)
			last = p
			if j < 6 then
				k:ball(
					p.X,
					p.Y - 0.55,
					p.Z,
					0.7,
					if j % 2 == 0 then rgb(255, 92, 84) else rgb(96, 150, 255),
					GLOW,
					0.95,
					0.7
				)
			end
		end
	end
	for _, s in { -1, 1 } do -- 큰 북
		local d = k:at(s * 12, 0, -9, s * 0.6)
		d:box(0, 0, 0, 2.4, 0.5, 1.6, POST)
		d:ball(0, 2, 0, 3.2, rgb(178, 48, 46), nil, 3.2, 2.2)
		for _, t in { -1, 1 } do
			d:tube(0, 0.8, t * 1.05, 2.4, 0.1, rgb(240, 226, 196), {
				solid = false,
				turn = CFrame.Angles(math.rad(90), 0, 0),
			}).Position = (
				d.base * CFrame.new(0, 2 * 3.5714, t * 1.05 * 3.5714)
			).Position
		end
	end
end

-- 삼신당 느티나무: 굵은 줄기 둘레에 소원 종이를 매단 줄
local function zelkova(k: Kit.Kit, x: number, z: number)
	local t = k:at(x, 0, z)
	t:tube(0, 0, 0, 3.4, 4.6, rgb(96, 76, 60), { mat = Enum.Material.Wood })
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		t:bar(v(math.cos(a) * 2.6, 0, math.sin(a) * 2.6), v(0, 2.2, 0), 0.9, rgb(88, 70, 56), AIR)
		local tip = v(math.cos(a) * 6, 8 + (i % 2) * 1.6, math.sin(a) * 6)
		t:bar(v(0, 4, 0), tip, 0.8, rgb(96, 76, 60), AIR)
		t:ball(
			tip.X,
			tip.Y + 1.6,
			tip.Z,
			8.4,
			rgb(70, 112, 60):Lerp(rgb(196, 138, 60), t.rng:NextNumber()),
			AIR,
			5.6,
			8
		)
	end
	t:ball(0, 12.4, 0, 11, rgb(86, 124, 66), AIR, 7, 11)
	for i = 0, 29 do
		local a = i / 30 * math.pi * 2
		local b = (i + 1) / 30 * math.pi * 2
		t:bar(
			v(math.cos(a) * 4.2, 1.6, math.sin(a) * 4.2),
			v(math.cos(b) * 4.2, 1.6, math.sin(b) * 4.2),
			0.07,
			STRAW,
			AIR
		)
		t:box(math.cos(a) * 4.2, 0.9, math.sin(a) * 4.2, 0.28, 0.65, 0.03, rgb(252, 248, 236), {
			solid = false,
			mat = Kit.NEON,
			clear = 0.15,
			turn = CFrame.Angles(0, -a + math.rad(90), 0),
		})
	end
end

return function(k: Kit.Kit)
	local rng = k.rng
	k:ground(EARTH, { mat = Enum.Material.Ground })
	for i = 0, 5 do -- 밟아 다져진 길
		local a = i / 6 * math.pi * 2 + 0.52
		k:box(math.cos(a) * 38, 0, math.sin(a) * 38, 58, 0.06, 4.6, rgb(178, 146, 108), {
			solid = false,
			turn = CFrame.Angles(0, -a, 0),
		})
	end
	stage(k)
	for i, h in
		{
			{ -32, 24, 0.5 },
			{ 31, 25, -0.5 },
			{ -50, 4, 1.57 },
			{ 51, 2, -1.57 },
			{ 34, -26, -2.4 },
			{ -10, -40, 3.14 },
			{ 14, -52, 3.0 },
			{ -30, 48, 0.4 },
			{ 34, 48, -0.4 },
			{ -54, -28, 2.0 },
			{ 56, -24, -2.0 },
		}
	do
		house(k, h[1], h[2], h[3], i % 3 == 0)
	end
	for _, w in
		{
			{ -24, 30, -40, 34 },
			{ 24, 31, 40, 35 },
			{ -42, 12, -43, -4 },
			{ 43, 10, 44, -6 },
			{ 24, -24, 34, -36 },
			{ -20, -34, -4, -33 },
			{ -22, 41, -22, 54 },
			{ 25, 42, 25, 54 },
			{ -46, -20, -40, -34 },
			{ 47, -17, 46, -32 },
		}
	do
		wall(k, w[1], w[2], w[3], w[4])
	end
	zelkova(k, -34, -18)
	mask(k, 0, -66, math.pi, rgb(206, 130, 72), true)
	mask(k, -66, 14, math.rad(-102), rgb(190, 104, 62), true)
	mask(k, 66, 12, math.rad(102), rgb(222, 156, 100), true)
	mask(k, -44, -52, math.rad(-140), rgb(236, 206, 172), false)
	mask(k, 46, -50, math.rad(138), rgb(176, 92, 58), true)
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		brazier(k, math.cos(a) * 24, math.sin(a) * 24)
	end
	for _, s in { -1, 1 } do
		jangseung(
			k,
			s * 8,
			47,
			0,
			if s < 0 then "천하\n대장군" else "지하\n여장군",
			s < 0
		)
		jangseung(k, s * 5, -30, 0, if s < 0 then "마을\n지킴이" else "길\n지킴이", s > 0)
	end
	for i = 0, 7 do -- 솟대
		local a = i / 8 * math.pi * 2 + 0.2
		local x, z = math.cos(a) * 63, math.sin(a) * 63
		k:tube(x, 0, z, 0.24, 8, POST, AIR)
		k:ball(x, 8.4, z, 1.5, POST, AIR, 0.6, 0.6)
		k:ball(x + 0.8, 8.8, z, 0.45, POST, AIR)
	end
	-- 강 건너 부용대 절벽과 산
	for i = -6, 6 do
		local a = math.rad(-90 + i * 9)
		k:box(
			math.cos(a) * 112,
			-2,
			math.sin(a) * 112,
			20,
			rng:NextNumber(34, 50),
			14,
			rgb(104, 84, 80):Lerp(rgb(146, 116, 98), rng:NextNumber()),
			{
				solid = false,
				mat = Enum.Material.Slate,
				turn = CFrame.Angles(0, -a + math.rad(90) + rng:NextNumber(-0.2, 0.2), 0),
			}
		)
		k:ball(math.cos(a) * 112, 42, math.sin(a) * 112, 22, rgb(54, 72, 50), AIR, 16, 20)
	end
	for i = 0, 11 do
		local a = math.rad(-22 + i * 20.5)
		k:ball(
			math.cos(a) * 128,
			-4,
			math.sin(a) * 128,
			70,
			rgb(64, 44, 56):Lerp(rgb(92, 62, 66), (i % 3) / 2),
			AIR,
			66 + (i % 2) * 22,
			46
		)
	end
	for i = 0, 71 do -- 가장자리의 돌담
		local a = i / 72 * math.pi * 2
		k:box(
			math.cos(a) * 73,
			0,
			math.sin(a) * 73,
			1,
			1.7 + (i % 3) * 0.2,
			6.6,
			STONE:Lerp(CLAY, (i % 4) * 0.08),
			{ mat = Enum.Material.Cobblestone, turn = CFrame.Angles(0, -a, 0) }
		)
	end
	k:ball(-70, 70, -140, 30, rgb(255, 206, 130), GLOW)
end
