--!strict
-- 은하수 방울성: 별자리가 빛나는 유리 바닥, 수정 숲, 고리 두른 행성, 나선 은하, 방울로 지은 성.

local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local v = Vector3.new
local VIOLET, CYAN, ROSE = rgb(170, 120, 255), rgb(110, 226, 255), rgb(255, 130, 210)
local GOLD, NIGHT = rgb(255, 222, 130), rgb(30, 22, 62)
local GLOW, AIR = { mat = Kit.NEON, solid = false }, { solid = false }

local function hue(t: number): Color3
	return Color3.fromHSV(0.5 + (t % 1) * 0.42, 0.55, 1)
end

local function crystals(k: Kit.Kit, x: number, z: number, big: number)
	local rng = k.rng
	local c = k:at(x, 0, z, rng:NextNumber(0, 6))
	local color = hue(rng:NextNumber())
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		local h = big * (if i == 0 then 1.5 else rng:NextNumber(0.6, 1.1))
		local tilt = CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, if i == 0 then 0.06 else 0.42)
		local out = if i == 0 then 0 else big * 0.24
		c:box(
			math.cos(a) * -out,
			-0.3,
			math.sin(a) * out,
			big * 0.28,
			h,
			big * 0.28,
			color:Lerp(rgb(255, 255, 255), i * 0.1),
			{
				mat = if i % 2 == 0 then Kit.NEON else Enum.Material.Glass,
				clear = 0.15,
				turn = tilt,
			}
		)
	end
	c:tube(0, 0, 0, big * 1.1, 0.25, rgb(60, 46, 104), AIR)
end

local function planet(
	k: Kit.Kit,
	x: number,
	y: number,
	z: number,
	d: number,
	a: Color3,
	b: Color3,
	ringed: boolean
)
	local p = k:at(x, y, z, 0, "Planet")
	p:ball(0, 0, 0, d, a, AIR)
	for i = -2, 2 do -- 줄무늬
		local w = math.sqrt(math.max(0, 0.25 - (i * 0.16) ^ 2)) * 2 * d
		p:tube(0, i * 0.16 * d, 0, w + d * 0.015, d * 0.07, b:Lerp(a, math.abs(i) * 0.2), AIR)
	end
	if ringed then
		for i = 0, 2 do
			p:tube(0, -0.02 * d, 0, d * (1.5 + i * 0.28), d * 0.012, b:Lerp(GOLD, i * 0.3), {
				mat = Kit.NEON,
				clear = 0.55 + i * 0.12,
				solid = false,
				turn = CFrame.Angles(0.36, 0, 0.2),
			})
		end
	end
	p:move(0.05)
end

-- 별 모양 높은 자리와 비탈
local function starStage(k: Kit.Kit, x: number, z: number, yaw: number, color: Color3)
	local s = k:at(x, 0, z, yaw)
	s:tube(0, 0, 0, 9, 2.2, rgb(58, 44, 108))
	s:tube(0, 2.16, 0, 8.6, 0.06, rgb(90, 70, 160), AIR)
	s:ramp(v(0, 0, 12.6), v(0, 2.2, 3.9), 4, rgb(90, 70, 160))
	for i = 0, 4 do
		local function tip(n: number, r: number): Vector3
			local a = n / 10 * math.pi * 2
			return v(math.sin(a) * r, 2.3, math.cos(a) * r)
		end
		s:bar(tip(i * 2, 4), tip(i * 2 + 1, 1.7), 0.26, color, GLOW)
		s:bar(tip(i * 2 + 1, 1.7), tip(i * 2 + 2, 4), 0.26, color, GLOW)
	end
	Kit.light(s:ball(0, 5.4, 0, 1.2, color, GLOW), color, 14, 1.6)
end

local function castle(k: Kit.Kit, x: number, z: number)
	local c = k:at(x, 0, z)
	c:box(0, 0, 0, 34, 1, 11, rgb(58, 44, 108))
	for i, t in
		{
			{ -14, 4.6, 12 },
			{ -7.4, 5.6, 18 },
			{ 0, 7.4, 25 },
			{ 7.4, 5.6, 18 },
			{ 14, 4.6, 12 },
		}
	do
		local color = hue(i / 5)
		c:tube(t[1], 1, 0, t[2], t[3], rgb(214, 204, 250), { shine = 0.1 })
		for j = 1, math.floor(t[3] / 4) do
			c:tube(t[1], j * 4, 0, t[2] + 0.3, 0.24, color, GLOW)
			c:ball(t[1], j * 4 - 1.8, t[2] / 2, 1, GOLD, GLOW, 1.7, 0.3)
		end
		-- 방울 지붕
		c:ball(t[1], t[3] + 2.6, 0, t[2] * 1.45, color, {
			mat = Kit.NEON,
			clear = 0.45,
			solid = false,
		})
		c:ball(t[1], t[3] + 2.6, 0, t[2] * 0.9, color:Lerp(rgb(255, 255, 255), 0.5), {
			mat = Kit.NEON,
			clear = 0.2,
			solid = false,
		})
		c:tube(t[1], t[3] + 5.6, 0, 0.3, 3, GOLD, GLOW)
	end
	for i = 0, 12 do -- 성문
		local a = i / 12 * math.pi
		c:ball(
			math.cos(a) * 3,
			1.6 + math.sin(a) * 4.6,
			3.8,
			0.8,
			Color3.fromHSV(i / 13, 0.55, 1),
			GLOW
		)
	end
end

return function(k: Kit.Kit)
	local rng = k.rng
	k:ground(NIGHT, { shine = 0.22 })
	-- 바닥의 별자리
	for _ = 1, 15 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(12, 58)
		local p = v(math.cos(a) * r, 0.05, math.sin(a) * r)
		local color = hue(rng:NextNumber())
		for _ = 1, rng:NextInteger(3, 5) do
			local q = p + v(rng:NextNumber(-8, 8), 0, rng:NextNumber(-8, 8))
			if v(q.X, 0, q.Z).Magnitude > 66 then
				break
			end
			k:bar(p, q, 0.09, color, { mat = Kit.NEON, clear = 0.35, solid = false })
			k:tube(p.X, 0, p.Z, 0.9, 0.1, rgb(255, 255, 255), GLOW)
			p = q
		end
		k:tube(p.X, 0, p.Z, 1.2, 0.1, GOLD, GLOW)
	end
	for _, ring in { { 20, 40, 0.24 }, { 44, 60, 0.2 }, { 70, 72, 0.5 } } do
		local r, n, thick = ring[1], ring[2], ring[3]
		for i = 0, n - 1 do
			local a, b = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
			k:bar(
				v(math.cos(a) * r, 0.04, math.sin(a) * r),
				v(math.cos(b) * r, 0.04, math.sin(b) * r),
				thick,
				hue(i / n),
				GLOW
			)
		end
	end
	for i = 0, 7 do -- 빛길
		local a = i / 8 * math.pi * 2
		k:bar(
			v(math.cos(a) * 20, 0.03, math.sin(a) * 20),
			v(math.cos(a) * 44, 0.03, math.sin(a) * 44),
			0.18,
			hue(i / 8),
			{ mat = Kit.NEON, clear = 0.3, solid = false }
		)
	end
	-- 가운데의 큰 방울 샘
	k:tube(0, 0, 0, 12, 0.5, rgb(74, 58, 132))
	k:ball(0, 5, 0, 7, CYAN, { mat = Kit.NEON, clear = 0.55 })
	Kit.light(k:ball(0, 5, 0, 3, ROSE, GLOW), VIOLET, 17, 2)
	local gyro = k:at(0, 5, 0, 0, "Gyro")
	for ring = 0, 2 do
		local tilt = CFrame.Angles(ring * 1.05, 0, ring * 0.7)
		for i = 0, 27 do
			local a, b = i / 28 * math.pi * 2, (i + 1) / 28 * math.pi * 2
			gyro:bar(
				tilt * v(math.cos(a) * (5 + ring * 0.5), 0, math.sin(a) * (5 + ring * 0.5)),
				tilt * v(math.cos(b) * (5 + ring * 0.5), 0, math.sin(b) * (5 + ring * 0.5)),
				0.22,
				hue(ring / 3 + i / 60),
				GLOW
			)
		end
	end
	gyro:move(0.5)
	starStage(k, 32, 26, math.rad(215), ROSE)
	starStage(k, -32, 26, math.rad(145), CYAN)
	starStage(k, 0, -34, 0, GOLD)
	castle(k, 0, -64)
	for i = 1, 26 do
		local a = i / 26 * math.pi * 2 + rng:NextNumber(-0.08, 0.08)
		local r = if i % 2 == 0 then rng:NextNumber(48, 64) else rng:NextNumber(27, 42)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if
			not (z > 42 and math.abs(x) < 14)
			and not (z < -48 and math.abs(x) < 24)
			and (v(math.abs(x), 0, z) - v(32, 0, 26)).Magnitude > 12
			and (v(x, 0, z) - v(0, 0, -30)).Magnitude > 12
		then
			crystals(k, x, z, rng:NextNumber(2.4, 5))
		end
	end
	planet(k, -96, 44, -70, 40, rgb(228, 150, 104), rgb(255, 214, 160), true)
	planet(k, 104, 34, -50, 30, rgb(92, 150, 236), rgb(190, 230, 255), false)
	planet(k, 88, 62, 70, 22, rgb(236, 120, 176), rgb(255, 206, 232), true)
	planet(k, -100, 26, 60, 26, rgb(110, 210, 170), rgb(214, 255, 226), false)
	planet(k, 20, 88, -120, 24, rgb(168, 130, 250), rgb(230, 214, 255), true)
	-- 머리 위의 나선 은하
	local galaxy = k:at(0, 62, 0, 0, "Galaxy")
	for arm = 0, 2 do
		for i = 1, 30 do
			local t = i / 30
			local a = arm / 3 * math.pi * 2 + t * 4.4
			local r = 5 + t * 52
			galaxy:ball(
				math.cos(a) * r + rng:NextNumber(-2, 2),
				rng:NextNumber(-2, 2),
				math.sin(a) * r + rng:NextNumber(-2, 2),
				rng:NextNumber(0.8, 2.6) * (1.2 - t * 0.5),
				hue(arm / 3 + t * 0.4):Lerp(rgb(255, 255, 255), 0.3),
				GLOW
			)
		end
	end
	galaxy:ball(0, 0, 0, 9, GOLD, { mat = Kit.NEON, clear = 0.1, solid = false }, 4, 9)
	galaxy:move(0.04)
	-- 둘레의 성운: 보랏빛 구름 덩이
	for i = 0, 19 do
		local a = i / 20 * math.pi * 2
		k:ball(
			math.cos(a) * 138,
			-6,
			math.sin(a) * 138,
			62,
			rgb(44, 26, 92):Lerp(rgb(96, 44, 130), (i % 4) / 3),
			AIR,
			rng:NextNumber(56, 96),
			44
		)
	end
	-- 떠다니는 바위와 별
	for i = 1, 24 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(20, 88)
		local s = rng:NextNumber(1.6, 5)
		local m = k:at(math.cos(a) * r, rng:NextNumber(12, 40), math.sin(a) * r, a, "Asteroid")
		m:ball(
			0,
			0,
			0,
			s,
			rgb(92, 80, 128),
			{ mat = Enum.Material.Slate, solid = false },
			s * 0.8,
			s * 0.9
		)
		m:ball(s * 0.2, s * 0.3, 0, s * 0.4, hue(i / 24), GLOW)
		m:move(0.2 + i * 0.015, 1.6)
	end
	for _ = 1, 90 do
		local a, up = rng:NextNumber(0, math.pi * 2), rng:NextNumber(0.03, 1.3)
		k:ball(
			math.cos(a) * math.cos(up) * 170,
			math.sin(up) * 150,
			math.sin(a) * math.cos(up) * 170,
			rng:NextNumber(0.5, 1.6),
			rgb(255, 255, 255):Lerp(hue(rng:NextNumber()), 0.4),
			GLOW
		)
	end
end
