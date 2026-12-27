--!strict
-- 달빛 월영교: 안동 월영교를 본뜬 나무다리와 팔각 정자, 달 모양 배, 연꽃. 호수 위를 걸어 다닌다.

local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local v = Vector3.new
local WOOD, DARK, ROOF = rgb(132, 92, 60), rgb(84, 58, 42), rgb(50, 56, 70)
local RED, GREEN, GOLD = rgb(158, 54, 44), rgb(46, 116, 96), rgb(255, 214, 120)
local GLOW, AIR = { mat = Kit.NEON, solid = false }, { solid = false }
local DECK = 1.4

local function bridge(k: Kit.Kit)
	-- 상판: 가운데는 정자가 차지한다
	for i = -16, 15 do
		local x = i * 4 + 2
		if math.abs(x) > 6 then
			local tone = if i % 2 == 0 then WOOD else WOOD:Lerp(DARK, 0.22)
			k:box(x, DECK - 0.3, 0, 4, 0.3, 5, tone)
			for j = 0, 3 do
				k:box(x - 1.5 + j, DECK, 0, 0.05, 0.02, 5, DARK, AIR)
			end
		end
	end
	for i = -8, 8 do
		local x = i * 8
		if math.abs(x) > 6 then
			for _, s in { -1, 1 } do
				k:tube(x, -0.2, s * 2, 0.5, DECK, DARK, AIR)
			end
			k:bar(v(x, 0, -2), v(x, DECK - 0.3, 2), 0.2, DARK, AIR)
			k:bar(v(x, 0, 2), v(x, DECK - 0.3, -2), 0.2, DARK, AIR)
		end
	end
	-- 난간: 오르내리는 곳(x = ±12)은 비워 둔다
	for _, s in { -1, 1 } do
		for i = -30, 30 do
			local x = i * 2
			if math.abs(x) >= 8 and math.abs(math.abs(x) - 12) > 2.5 then
				k:box(x, DECK, s * 2.4, 0.16, 1.15, 0.16, DARK, AIR)
				if i % 4 == 0 then
					local lamp = k:ball(x, DECK + 1.35, s * 2.4, 0.42, GOLD, GLOW)
					if i % 12 == 0 then
						Kit.light(lamp, GOLD, 11, 1.1)
					end
				end
			end
		end
		for _, side in { -1, 1 } do
			for _, h in { 0.5, 1.05 } do
				k:bar(
					v(side * 15, DECK + h, s * 2.4),
					v(side * 62, DECK + h, s * 2.4),
					0.12,
					WOOD,
					AIR
				)
			end
			k:ramp(v(side * 12, 0, s * 7.6), v(side * 12, DECK, s * 2.5), 4, WOOD)
		end
	end
	for _, side in { -1, 1 } do
		k:ramp(v(side * 69.5, 0, 0), v(side * 64, DECK, 0), 5, WOOD)
	end
	-- 다리 양옆의 물줄기
	local rack = k:box(0, 0.4, 0, 0.2, 0.2, 0.2, DARK, { clear = 1, solid = false })
	for i = -14, 14 do
		local x = i * 4 + 1
		if math.abs(x) > 16 then
			for _, s in { -1, 1 } do
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.Position, b.Position = v(x, 0.9, s * 2.6) * 3.5714, v(x, -0.4, s * 11) * 3.5714
				a.Axis, b.Axis = v(0, 1, s * 0.55), v(0, -1, s * 0.55)
				a.Parent, b.Parent = rack, rack
				local water = Instance.new("Beam")
				water.Attachment0, water.Attachment1 = a, b
				water.CurveSize0, water.CurveSize1 = 16, 16
				water.Width0, water.Width1 = 0.25, 1.1
				water.Segments = 12
				water.FaceCamera = true
				water.LightEmission = 0.7
				water.LightInfluence = 0
				water.Color = ColorSequence.new(rgb(170, 216, 255), rgb(110, 150, 255))
				water.Transparency = NumberSequence.new(0.35, 0.8)
				water.Parent = rack
			end
		end
	end
end

local function pavilion(k: Kit.Kit)
	k:tube(0, 0, 0, 15, DECK, rgb(120, 116, 112), { mat = Enum.Material.Slate })
	k:tube(0, DECK - 0.1, 0, 14.4, 0.12, WOOD)
	local function corner(i: number, r: number, y: number): Vector3
		local a = (i + 0.5) / 8 * math.pi * 2
		return v(math.cos(a) * r, y, math.sin(a) * r)
	end
	for i = 0, 7 do
		local p, q = corner(i, 5.6, 0), corner(i + 1, 5.6, 0)
		k:tube(p.X, DECK, p.Z, 0.5, 4.3, RED)
		for n, y in { 5.2, 5.55, 5.9 } do
			k:bar(
				v(p.X, y, p.Z),
				v(q.X, y, q.Z),
				0.32,
				if n % 2 == 1 then GREEN else rgb(204, 92, 60),
				AIR
			)
		end
		-- 처마와 추녀
		local e, f = corner(i, 8.4, 6.3), corner(i + 1, 8.4, 6.3)
		k:bar(e, f, 0.28, ROOF, AIR)
		k:bar(e - v(0, 0.24, 0), f - v(0, 0.24, 0), 0.12, GOLD, GLOW)
		k:bar(corner(i, 8.8, 6.75), corner(i, 5.2, 7.7), 0.34, ROOF, AIR)
		k:bar(corner(i, 5.2, 7.7), corner(i, 0.5, 9.9), 0.34, ROOF, AIR)
		local lamp = k:ball(e.X, 5.5, e.Z, 0.5, rgb(255, 150, 90), GLOW)
		if i % 4 == 0 then
			Kit.light(lamp, rgb(255, 190, 120), 14, 1.3)
		end
	end
	for i = 0, 11 do
		local t = i / 11
		k:tube(
			0,
			6.25 + t * 3.4,
			0,
			16.4 * (1 - t) ^ 1.25 + 0.9,
			0.34,
			ROOF:Lerp(rgb(74, 82, 100), (i % 2) * 0.5),
			{ solid = i % 4 == 0 }
		)
	end
	k:ball(0, 10.1, 0, 0.9, GOLD, GLOW)
	for _, s in { -1, 1 } do
		local board = k:box(0, 4.55, s * 5.4, 2.6, 0.75, 0.14, rgb(28, 32, 40), AIR)
		Kit.words(
			board,
			if s > 0 then Enum.NormalId.Back else Enum.NormalId.Front,
			"월영정",
			rgb(255, 240, 200)
		)
		-- 물에서 정자로 바로 오르는 비탈
		k:ramp(v(0, 0, s * 12.6), v(0, DECK, s * 7.1), 4, WOOD)
	end
end

-- 달 모양 배: 초승달로 굽은 몸에 앉는 자리
local function moonBoat(k: Kit.Kit, x: number, z: number, yaw: number)
	local b = k:at(x, 0, z, yaw)
	local inside, r = Vector3.new(0, 3.2, 0), 2.9
	local last: Vector3? = nil
	for i = 0, 14 do
		local a = math.rad(200 + i / 14 * 250 - 55)
		local p = inside + v(math.cos(a) * r, math.sin(a) * r, 0)
		if last then
			local mid = 1 - math.abs(i - 7.5) / 8
			b:bar(last, p, 0.35 + mid * 0.95, rgb(255, 196, 64), {
				mat = Kit.NEON,
				clear = 0.08,
				solid = i > 3 and i < 12,
			})
		end
		last = p
	end
	b:box(0, 0.7, 0, 2.6, 0.3, 1.4, rgb(255, 250, 230))
	Kit.light(b:ball(0, 2.2, 0, 0.3, rgb(255, 244, 190), GLOW), rgb(255, 236, 170), 13, 1.2)
end

-- 황포돛배
local function sailBoat(k: Kit.Kit, x: number, z: number, yaw: number)
	local b = k:at(x, 0, z, yaw)
	b:box(0, 0, 0, 7, 0.9, 2.2, DARK)
	for _, s in { -1, 1 } do
		b:box(
			s * 4,
			0.25,
			0,
			2.2,
			0.8,
			1.9,
			DARK,
			{ turn = CFrame.Angles(0, 0, s * 0.34), solid = false }
		)
		b:box(0, 0.8, s * 1.05, 7.4, 0.25, 0.16, WOOD, AIR)
	end
	b:tube(0.4, 0.8, 0, 0.24, 8, WOOD, AIR)
	for i = 0, 5 do
		b:box(
			0.5,
			2 + i * 0.98,
			0,
			0.1,
			0.92,
			4.6 - math.abs(i - 2) * 0.24,
			rgb(206, 150, 74):Lerp(rgb(232, 186, 112), i % 2),
			{ solid = false, turn = CFrame.Angles(0, 0.12 * (i - 3), 0) }
		)
	end
	b:ball(-3.4, 1.7, 0, 0.5, rgb(255, 170, 90), GLOW)
end

local function lotus(k: Kit.Kit, x: number, z: number, s: number, flower: boolean, lit: boolean)
	local green = rgb(54, 132, 92):Lerp(rgb(96, 178, 110), k.rng:NextNumber())
	k:tube(x, 0.1, z, s, 0.08, green, AIR)
	k:tube(x, 0.12, z, s * 0.84, 0.08, green:Lerp(rgb(20, 60, 50), 0.25), AIR)
	if not flower then
		return
	end
	local pink = rgb(255, 104, 172):Lerp(rgb(255, 176, 216), k.rng:NextNumber())
	for ring = 0, 1 do
		for i = 0, 6 do
			local a = (i + ring * 0.5) / 7 * math.pi * 2
			local out = 0.62 - ring * 0.26
			k:ball(x + math.cos(a) * out, 0.55 + ring * 0.22, z + math.sin(a) * out, 0.5, pink, {
				solid = false,
				turn = CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, 0.8 + ring * 0.35),
			}, 1.15, 0.34)
		end
	end
	local heart = k:ball(x, 0.75, z, 0.4, rgb(255, 224, 110), GLOW)
	if lit then
		Kit.light(heart, pink, 9, 1.4)
	end
end

return function(k: Kit.Kit)
	local rng = k.rng
	k:ground(rgb(20, 46, 86), { shine = 0.18 })
	k:tube(0, 0.06, 0, 146, 0.06, rgb(48, 108, 176), { clear = 0.55, solid = false })
	-- 물 위에 번진 달빛
	for i = 0, 9 do
		k:tube(
			rng:NextNumber(-2, 2),
			0.13 + i * 0.004,
			-62 + i * 5.4,
			9 - i * 0.5,
			0.02,
			rgb(214, 232, 255),
			{ mat = Kit.NEON, clear = 0.72 + i * 0.02, solid = false }
		)
	end
	bridge(k)
	pavilion(k)
	for i, p in
		{
			{ -34, 26 },
			{ 34, 28 },
			{ -44, -26 },
			{ 42, -30 },
			{ -18, 42 },
			{ 20, -46 },
		}
	do
		moonBoat(k, p[1], p[2], i * 1.1)
	end
	sailBoat(k, 24, 44, 0.5)
	sailBoat(k, -26, -44, -0.7)
	for i = 1, 46 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(12, 64)
		local x, z = math.cos(a) * r, math.sin(a) * r
		if math.abs(z) > 9 and not (z > 48 and math.abs(x) < 12) then
			lotus(k, x, z, rng:NextNumber(1.8, 4.6), i % 2 == 0, i % 6 == 0)
		end
	end
	-- 물가의 바위와 꽃나무
	for i = 1, 54 do
		local a = i / 54 * math.pi * 2
		if math.abs(math.sin(a)) > 0.12 then
			local s = rng:NextNumber(2.4, 5.4)
			k:ball(
				math.cos(a) * 70.5,
				rng:NextNumber(0, 0.8),
				math.sin(a) * 70.5,
				s,
				rgb(70, 80, 100):Lerp(rgb(104, 112, 130), rng:NextNumber()),
				{ mat = Enum.Material.Slate },
				s * 0.72,
				s * 0.9
			)
		end
	end
	for i = 0, 15 do
		local a = (i + 0.5) / 16 * math.pi * 2
		local x, z = math.cos(a) * 76, math.sin(a) * 76
		k:tube(x, 0, z, 0.8, 6, DARK, { turn = CFrame.Angles(0.1, 0, 0.12), solid = false })
		for j = 0, 5 do
			local b = j / 6 * math.pi * 2
			local pink = rgb(255, 188, 216):Lerp(rgb(214, 160, 240), rng:NextNumber())
			k:ball(
				x + math.cos(b) * 2.4,
				6.6 + rng:NextNumber(-0.8, 1.6),
				z + math.sin(b) * 2.4,
				rng:NextNumber(3.6, 5),
				pink,
				{ solid = false },
				3.2,
				4
			)
		end
	end
	-- 멀리 검푸른 산줄기와 커다란 달
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		k:ball(
			math.cos(a) * 128,
			-4,
			math.sin(a) * 128,
			74,
			rgb(24, 40, 74):Lerp(rgb(34, 54, 96), (i % 3) / 2),
			{ solid = false },
			rng:NextNumber(52, 84),
			50
		)
	end
	k:ball(10, 62, -150, 46, rgb(255, 248, 214), GLOW)
	for i = 1, 3 do
		k:ball(
			10,
			62,
			-151,
			46 + i * 9,
			rgb(220, 232, 255),
			{ mat = Kit.NEON, clear = 0.86 + i * 0.03, solid = false }
		)
	end
	-- 하늘로 오르는 풍등
	for i = 1, 26 do
		local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(14, 66)
		local l = k:at(math.cos(a) * r, rng:NextNumber(9, 32), math.sin(a) * r, a, "Lantern")
		l:box(
			0,
			0,
			0,
			1.1,
			1.5,
			1.1,
			rgb(255, 176, 96),
			{ mat = Kit.NEON, clear = 0.1, solid = false }
		)
		l:box(0, 1.5, 0, 0.8, 0.2, 0.8, rgb(255, 214, 150), GLOW)
		l:box(0, -0.15, 0, 0.7, 0.12, 0.7, RED, AIR)
		l:move(0.15 + i * 0.01, 1.2)
	end
end
