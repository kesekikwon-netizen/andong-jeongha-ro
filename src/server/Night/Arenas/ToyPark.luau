--!strict
-- 구름 놀이공원: 하늘에 뜬 장난감 나라. 회전목마, 대관람차, 무지개, 글자 블록, 장난감 성.

local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local v = Vector3.new
local WHITE, PINK, SKY = rgb(250, 248, 255), rgb(255, 150, 196), rgb(124, 206, 255)
local YELLOW, MINT, LILAC = rgb(255, 220, 104), rgb(140, 232, 196), rgb(190, 156, 250)
local CANDY = { PINK, YELLOW, SKY, MINT, LILAC, rgb(255, 160, 110) }
local GLOW, AIR = { mat = Kit.NEON, solid = false }, { solid = false }

local function hue(t: number): Color3
	return Color3.fromHSV(t % 1, 0.55, 1)
end

local function carousel(k: Kit.Kit)
	k:tube(0, 0, 0, 17, 0.35, WHITE)
	k:tube(0, 0.33, 0, 16, 0.04, PINK, AIR)
	k:tube(0, 0.3, 0, 2.6, 6.6, YELLOW)
	for i = 0, 4 do
		k:tube(0, 6.6 + i * 0.75, 0, 18 - i * 4, 0.78, if i % 2 == 0 then PINK else WHITE, {
			solid = i == 0,
		})
	end
	k:ball(0, 11, 0, 1.5, YELLOW, GLOW)
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		k:ball(math.cos(a) * 9, 6.6, math.sin(a) * 9, 0.55, CANDY[i % 6 + 1], GLOW)
	end
	Kit.light(k:ball(0, 6.2, 0, 0.6, YELLOW, GLOW), rgb(255, 230, 170), 16, 1.6)
	-- 말들은 화면에서 돈다(부딪히지 않는다)
	local ring = k:at(0, 0.35, 0, 0, "Horses")
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local h = ring:at(math.cos(a) * 6, 0.8 + (i % 2) * 0.6, math.sin(a) * 6, -a)
		h.folder = ring.folder
		local c = CANDY[i % 6 + 1]
		h:ball(0, 1.1, 0, 0.95, WHITE, AIR, 0.95, 2.1)
		h:ball(
			0,
			1.95,
			1.05,
			0.6,
			WHITE,
			{ solid = false, turn = CFrame.Angles(0.6, 0, 0) },
			1.3,
			0.6
		)
		h:ball(0, 2.4, 1.5, 0.5, WHITE, AIR, 0.5, 0.95)
		h:box(0, 1.8, 0.75, 0.16, 1, 0.5, c, AIR)
		h:box(0, 1.5, -0.1, 1.05, 0.2, 0.9, c, AIR)
		h:ball(0, 1.2, -1.15, 0.3, c, AIR, 0.9, 0.4)
		for _, s in { -1, 1 } do
			for _, q in { -0.7, 0.7 } do
				h:bar(v(s * 0.25, 0.8, q), v(s * 0.25, 0, q * 1.35), 0.18, WHITE, AIR)
			end
		end
		h:tube(0, -0.6, 0, 0.12, 6, YELLOW, AIR)
	end
	ring:move(0.45)
end

local function ferris(k: Kit.Kit, x: number, z: number, yaw: number)
	local f = k:at(x, 0, z, yaw)
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			f:bar(v(t * 7, 0, s * 2.6), v(0, 17, s * 2.2), 0.7, WHITE)
		end
	end
	local w = f:at(0, 17, 0, 0, "Wheel")
	local n, r = 24, 14
	for _, s in { -1, 1 } do
		for i = 0, n - 1 do
			local a, b = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
			w:bar(
				v(math.cos(a) * r, math.sin(a) * r, s * 1.4),
				v(math.cos(b) * r, math.sin(b) * r, s * 1.4),
				0.34,
				hue(i / n),
				GLOW
			)
			if i % 2 == 0 then
				w:bar(
					v(0, 0, s * 1.4),
					v(math.cos(a) * r, math.sin(a) * r, s * 1.4),
					0.16,
					WHITE,
					AIR
				)
			end
		end
	end
	w:ball(0, 0, 0, 3.2, YELLOW, GLOW)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local p = v(math.cos(a) * r, math.sin(a) * r, 0)
		w:ball(p.X, p.Y, 0, 2.7, CANDY[i % 6 + 1], AIR)
		w:ball(p.X, p.Y, 0, 2.2, WHITE, { mat = Kit.NEON, clear = 0.35, solid = false }, 1.5, 3)
	end
	w:move(0.16, 0, Vector3.zAxis)
end

local function castle(k: Kit.Kit, x: number, z: number)
	local c = k:at(x, 0, z)
	local wall = rgb(236, 222, 255)
	local function tower(tx: number, tz: number, d: number, h: number, roof: Color3)
		c:tube(tx, 0, tz, d, h, wall)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			c:box(
				tx + math.cos(a) * d * 0.5,
				h - 0.2,
				tz + math.sin(a) * d * 0.5,
				0.8,
				0.9,
				0.8,
				WHITE,
				AIR
			)
		end
		for i = 0, 8 do
			c:tube(
				tx,
				h + i * 0.8,
				tz,
				(d + 1.4) * (1 - i / 9),
				0.84,
				roof:Lerp(WHITE, i % 2 * 0.16),
				{
					solid = i == 0,
				}
			)
		end
		c:ball(tx, h + 7.6, tz, 0.8, YELLOW, GLOW)
		for i = 0, 1 do
			c:ball(tx, h * (0.45 + i * 0.3), tz + d * 0.5, 0.9, YELLOW, GLOW, 1.5, 0.3)
		end
	end
	tower(-13, 0, 5, 13, PINK)
	tower(13, 0, 5, 13, SKY)
	tower(-5.4, -2, 4.4, 19, LILAC)
	tower(5.4, -2, 4.4, 19, MINT)
	for _, s in { -1, 1 } do
		c:box(s * 8.4, 0, 0, 7, 8, 1.6, wall)
		for i = -2, 2 do
			c:box(s * 8.4 + i * 1.4, 8, 0, 0.8, 0.9, 1.7, WHITE, AIR)
		end
	end
	for i = 0, 8 do -- 성문
		local a = i / 8 * math.pi
		c:ball(math.cos(a) * 3.4, 3.4 + math.sin(a) * 3.4, 0.9, 1.3, CANDY[i % 6 + 1], GLOW)
	end
	c:box(0, 0, 0.2, 6.6, 7.6, 1, rgb(120, 86, 190))
end

-- 비탈로 오르는 높은 자리. 좀비도 따라 올라온다.
local function hill(k: Kit.Kit, x: number, z: number, yaw: number, color: Color3)
	local h = k:at(x, 0, z, yaw)
	h:tube(0, 0, 0, 9, 2.4, WHITE)
	h:tube(0, 2.36, 0, 8.4, 0.06, color, AIR)
	h:ramp(v(0, 0, 13), v(0, 2.4, 3.9), 4, color)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		h:ball(math.cos(a) * 4.5, 2.3, math.sin(a) * 4.5, 0.4, hue(i / 16), GLOW)
	end
	h:tube(0, 2.4, 0, 0.35, 4.6, WHITE)
	for i = 0, 2 do -- 큰 막대사탕
		h:tube(0, 6, 0, 4.2 - i * 1.3, 0.5 + i * 0.1, if i % 2 == 0 then color else WHITE, {
			solid = false,
			turn = CFrame.Angles(math.rad(90), 0, 0),
		})
	end
end

local function bear(k: Kit.Kit, x: number, z: number, yaw: number)
	local b = k:at(x, 0, z, yaw)
	local fur, pale = rgb(196, 140, 96), rgb(244, 216, 178)
	b:ball(0, 5, 0, 9.6, fur, nil, 10, 8.4)
	b:ball(0, 4.8, 2.4, 6.4, pale, AIR, 7, 4.6)
	b:ball(0, 11.6, 0.4, 8, fur, AIR)
	b:ball(0, 10.8, 3.6, 3.6, pale, AIR, 2.8, 2.4)
	b:ball(0, 11.6, 4.8, 1.2, rgb(60, 40, 40), AIR, 0.9, 0.8)
	for _, s in { -1, 1 } do
		b:ball(s * 3, 15, 0, 3, fur, AIR)
		b:ball(s * 3, 15, 0.8, 1.8, PINK, AIR)
		b:ball(s * 1.7, 12.6, 3.7, 0.9, rgb(40, 32, 40), AIR)
		b:ball(s * 5, 6, 1.4, 3.2, fur, {
			solid = false,
			turn = CFrame.Angles(0, 0, s * 0.6),
		}, 6.4, 3.2)
		b:ball(s * 3.4, 1.8, 5, 3.8, fur, nil, 3.8, 6.4)
		b:ball(s * 3.4, 1.9, 8, 2.6, pale, AIR, 2.6, 0.8)
		b:ball(s * 1.3, 8, 3.7, 2, rgb(255, 90, 120), {
			solid = false,
			turn = CFrame.Angles(0, 0, s * 0.3),
		}, 1.4, 0.8)
	end
	b:ball(0, 8, 4, 0.9, YELLOW, AIR)
end

return function(k: Kit.Kit)
	local rng = k.rng
	k:ground(rgb(222, 226, 250))
	-- 바닥의 둥근 무늬와 빛나는 테
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		k:tube(math.cos(a) * 40, 0, math.sin(a) * 40, 26, 0.04, CANDY[i + 1]:Lerp(WHITE, 0.45), AIR)
		k:tube(math.cos(a) * 40, 0.01, math.sin(a) * 40, 20, 0.05, WHITE, AIR)
	end
	for i = 0, 59 do
		local a, b = i / 60 * math.pi * 2, (i + 1) / 60 * math.pi * 2
		k:bar(
			v(math.cos(a) * 24, 0.05, math.sin(a) * 24),
			v(math.cos(b) * 24, 0.05, math.sin(b) * 24),
			0.3,
			hue(i / 60),
			GLOW
		)
	end
	carousel(k)
	ferris(k, -50, -28, math.rad(58))
	castle(k, 0, -60)
	bear(k, 58, -14, math.rad(-100))
	hill(k, 34, 30, math.rad(200), PINK)
	hill(k, -34, 32, math.rad(160), MINT)
	hill(k, 30, -32, math.rad(-20), YELLOW)
	-- 글자 블록
	local letters = { "ㄱ", "ㄴ", "ㄷ", "ㄹ", "ㅁ", "ㅂ", "ㅅ", "ㅇ", "ㅈ", "ㅎ" }
	local function block(x: number, y: number, z: number, s: number, i: number)
		local c = CANDY[i % 6 + 1]
		local b = k:box(x, y, z, s, s, s, c, { turn = CFrame.Angles(0, i * 0.7, 0) })
		for _, face in { "Front", "Back", "Left", "Right" } do
			Kit.words(b, (Enum.NormalId :: any)[face], letters[i % 10 + 1], WHITE, 0.8)
		end
	end
	for i, p in
		{
			{ -16, 26, 3 },
			{ 17, 24, 2.6 },
			{ 46, 14, 3.4 },
			{ -48, 12, 3.2 },
			{ -20, -26, 3 },
			{ 14, -30, 2.6 },
			{ 52, -38, 3.4 },
			{ -30, -48, 3 },
			{ -56, 24, 2.8 },
			{ 22, 50, 3 },
		}
	do
		block(p[1], 0, p[2], p[3], i)
		if i % 2 == 0 then
			block(p[1] + p[3] * 1.1, 0, p[2] + 0.6, p[3] * 0.8, i + 3)
			block(p[1] + p[3] * 0.4, p[3], p[2], p[3] * 0.75, i + 5)
		end
	end
	-- 지팡이 사탕
	for i = 0, 11 do
		local a = (i + 0.5) / 12 * math.pi * 2
		local c = k:at(math.cos(a) * 64, 0, math.sin(a) * 64, -a)
		for j = 0, 6 do
			c:tube(0, j * 0.9, 0, 0.8, 0.9, if j % 2 == 0 then WHITE else CANDY[i % 6 + 1])
		end
		local last = v(0, 6.3, 0)
		for j = 1, 5 do
			local b = j / 5 * math.pi
			local p = v(-1.3 + math.cos(b) * 1.3, 6.3 + math.sin(b) * 1.3, 0)
			c:bar(last, p, 0.8, if j % 2 == 0 then WHITE else CANDY[i % 6 + 1], AIR)
			last = p
		end
	end
	-- 하늘을 가로지르는 무지개
	for band = 0, 6 do
		local r = 60 - band * 1.6
		local last: Vector3? = nil
		for i = 0, 22 do
			local a = i / 22 * math.pi
			local p = v(math.cos(a) * r, math.sin(a) * r * 0.72 - 1, -34)
			if last then
				k:bar(last, p, 1.55, Color3.fromHSV(band / 8, 0.6, 1), {
					mat = Kit.NEON,
					clear = 0.35,
					solid = false,
				})
			end
			last = p
		end
	end
	-- 풍선
	for i = 1, 36 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(12, 66)
		local b = k:at(math.cos(a) * r, rng:NextNumber(6, 26), math.sin(a) * r, 0, "Balloon")
		b:ball(
			0,
			0,
			0,
			1.7,
			CANDY[i % 6 + 1],
			{ mat = Kit.NEON, clear = 0.15, solid = false },
			2.1,
			1.7
		)
		b:tube(0, -4, 0, 0.05, 3, WHITE, AIR)
		b:move(0, 1.4)
	end
	-- 둘레의 뭉게구름
	for i = 1, 90 do
		local a = i / 90 * math.pi * 2
		local r = rng:NextNumber(73, 92)
		local s = rng:NextNumber(9, 18)
		k:ball(
			math.cos(a) * r,
			rng:NextNumber(-3, 2) + (r - 73) * 0.25,
			math.sin(a) * r,
			s,
			rgb(236, 224, 250):Lerp(rgb(255, 206, 230), rng:NextNumber()),
			AIR,
			s * 0.6,
			s * 0.8
		)
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Kit.light(
			k:ball(math.cos(a) * 32, 7, math.sin(a) * 32, 0.9, CANDY[i % 6 + 1], GLOW),
			rgb(255, 224, 236),
			17,
			1.3
		)
	end
	k:ball(90, 80, -130, 30, rgb(255, 240, 180), GLOW)
end
