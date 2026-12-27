--!strict
-- 방울총 열 자루의 모양. 손잡이(handle)에 부품을 붙인다. 앞은 -Z, 위는 +Y.
-- 도는 부품의 용접에는 SPIN 꼬리표를 달고, 각 화면(client/Night/Spinner)이 돌린다.

local CollectionService = game:GetService("CollectionService")

local Weapons = require(script.Parent.Weapons)

local WeaponModel = {}
WeaponModel.SPIN = "NightSpin"

local rgb = Color3.fromRGB
local SMOOTH, NEON, METAL, GLASS =
	Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal, Enum.Material.Glass
local PEARL, INK = rgb(250, 246, 240), rgb(38, 40, 54)
local ALONG = CFrame.Angles(0, math.rad(90), 0)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local HEIGHT = 0.68 -- 총열 가운데 높이

local function rainbow(k: number): Color3
	return Color3.fromHSV(k % 1, 0.7, 1)
end

function WeaponModel.build(parent: Instance, handle: BasePart, id: number)
	local spec = Weapons.of(id)
	local main = spec.color

	local function piece(
		shape: Enum.PartType,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material?,
		clear: number?
	): (Part, Weld)
		local p = Instance.new("Part")
		p.Name = "Piece"
		p.Shape = shape
		p.Size = size
		p.Color = color
		p.Material = material or SMOOTH
		p.Transparency = clear or 0
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.CFrame = handle.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = handle, p
		w.C0 = cf
		w.Parent = p
		p.Parent = parent
		return p, w
	end
	local function box(size: Vector3, cf: CFrame, color: Color3, m: Enum.Material?, clear: number?)
		return piece(Enum.PartType.Block, size, cf, color, m, clear)
	end
	local function ball(d: number, at: Vector3, color: Color3, m: Enum.Material?, clear: number?)
		return piece(Enum.PartType.Ball, Vector3.one * d, CFrame.new(at), color, m, clear)
	end
	-- 총열 방향의 둥근 통: z0 에서 z1 까지
	local function tube(
		z0: number,
		z1: number,
		d: number,
		color: Color3,
		m: Enum.Material?,
		x: number?,
		y: number?,
		clear: number?
	)
		return piece(
			Enum.PartType.Cylinder,
			Vector3.new(math.abs(z1 - z0), d, d),
			CFrame.new(x or 0, y or HEIGHT, (z0 + z1) / 2) * ALONG,
			color,
			m,
			clear
		)
	end
	-- 비눗물 병
	local function tank(at: Vector3, d: number, h: number, soap: Color3)
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(h, d, d),
			CFrame.new(at) * UPRIGHT,
			rgb(205, 240, 255),
			GLASS,
			0.55
		)
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(h * 0.7, d * 0.78, d * 0.78),
			CFrame.new(at - Vector3.new(0, h * 0.1, 0)) * UPRIGHT,
			soap,
			NEON,
			0.15
		)
		for i = -1, 1, 2 do
			piece(
				Enum.PartType.Cylinder,
				Vector3.new(0.12, d * 1.12, d * 1.12),
				CFrame.new(at + Vector3.new(0, i * h / 2, 0)) * UPRIGHT,
				main,
				METAL
			)
		end
	end
	-- 방울 고리(부품 n 개를 둥글게). spin 이 있으면 돈다.
	local function hoop(
		z: number,
		r: number,
		thick: number,
		n: number,
		spin: number,
		color: ((number) -> Color3)?,
		x: number?,
		tilt: CFrame?
	)
		local center = CFrame.new(x or 0, HEIGHT, z) * (tilt or CFrame.identity)
		local side = 2 * r * math.tan(math.pi / n) + thick * 0.35
		for i = 1, n do
			local a = i / n * math.pi * 2
			local tail = CFrame.new(r, 0, 0)
			local _, w = box(
				Vector3.new(thick, side, thick),
				center * CFrame.Angles(0, 0, a) * tail,
				if color then color(i / n) else rainbow(i / n),
				NEON
			)
			if spin ~= 0 then
				w:SetAttribute("Center", center)
				w:SetAttribute("Angle", a)
				w:SetAttribute("Tail", tail)
				w:SetAttribute("Rate", spin)
				CollectionService:AddTag(w, WeaponModel.SPIN)
			end
		end
	end
	local function grip(color: Color3, pad: Color3)
		local lean = CFrame.new(0, -0.1, 0.1) * CFrame.Angles(math.rad(-14), 0, 0)
		box(Vector3.new(0.42, 1.2, 0.58), lean, color)
		box(Vector3.new(0.48, 0.8, 0.4), lean, pad)
		box(Vector3.new(0.5, 0.14, 0.68), lean * CFrame.new(0, -0.62, 0), color)
		-- 방아쇠와 방아쇠울
		box(
			Vector3.new(0.14, 0.34, 0.14),
			CFrame.new(0, 0.08, -0.42) * CFrame.Angles(math.rad(20), 0, 0),
			rgb(255, 214, 84)
		)
		box(Vector3.new(0.14, 0.09, 0.62), CFrame.new(0, -0.2, -0.5), color)
		box(Vector3.new(0.14, 0.42, 0.09), CFrame.new(0, 0, -0.8), color)
	end

	if id == 1 then
		grip(rgb(255, 128, 150), PEARL)
		tube(0.55, -1.2, 0.9, PEARL)
		ball(0.9, Vector3.new(0, HEIGHT, 0.55), PEARL)
		box(Vector3.new(0.94, 0.3, 1.0), CFrame.new(0, HEIGHT, -0.3), main)
		box(Vector3.new(0.18, 0.14, 1.5), CFrame.new(0, HEIGHT + 0.45, -0.3), rgb(255, 128, 150))
		tank(Vector3.new(0, 0.02, -1.15), 0.62, 0.95, rgb(255, 150, 205))
		tube(-1.2, -1.65, 0.62, main)
		tube(-1.65, -1.8, 0.86, rgb(255, 128, 150))
		for _, s in { -1, 1 } do
			box(Vector3.new(0.08, 0.08, 0.6), CFrame.new(s * 0.55, HEIGHT, -2.05), PEARL)
		end
		hoop(-2.35, 0.62, 0.15, 14, 1.6)
	elseif id == 2 then
		grip(INK, main)
		box(Vector3.new(1.3, 0.62, 1.7), CFrame.new(0, HEIGHT, -0.15), PEARL)
		box(Vector3.new(1.36, 0.16, 1.5), CFrame.new(0, HEIGHT, -0.15), main, NEON)
		box(Vector3.new(0.7, 0.3, 0.8), CFrame.new(0, HEIGHT + 0.42, 0.1), INK)
		tube(0.5, -0.5, 0.3, INK, METAL, 0, HEIGHT + 0.75)
		tube(-0.5, -0.55, 0.26, main, NEON, 0, HEIGHT + 0.75)
		for _, s in { -1, 1 } do
			local x = s * 0.4
			tube(-0.95, -2.35, 0.46, rgb(205, 214, 228), METAL, x)
			for i = 0, 2 do
				tube(-1.2 - i * 0.4, -1.32 - i * 0.4, 0.58, main, NEON, x)
			end
			tube(-2.35, -2.5, 0.66, INK, METAL, x)
			hoop(-2.85, 0.4, 0.12, 10, s * 2.4, function(k)
				return rainbow(0.45 + k * 0.3)
			end, x)
			tank(Vector3.new(s * 0.86, HEIGHT + 0.1, 0.25), 0.46, 1.0, rgb(96, 190, 255))
		end
	elseif id == 3 then
		local gold = rgb(255, 206, 96)
		grip(INK, main)
		tube(0.7, -1.3, 1.0, main)
		tube(0.75, 0.6, 1.12, gold, METAL)
		tube(-0.2, -0.35, 1.1, gold, METAL)
		box(Vector3.new(0.3, 0.3, 1.8), CFrame.new(0, HEIGHT + 0.55, -0.3), INK)
		-- 둥근 비눗물 북
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(0.7, 1.35, 1.35),
			CFrame.new(0, 0.02, -1.1),
			rgb(230, 206, 255),
			GLASS,
			0.45
		)
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(0.5, 1.05, 1.05),
			CFrame.new(0, 0.02, -1.1),
			main,
			NEON,
			0.1
		)
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(0.84, 0.4, 0.4),
			CFrame.new(0, 0.02, -1.1),
			gold,
			METAL
		)
		-- 부채꼴 총구 다섯
		box(Vector3.new(1.9, 0.5, 0.5), CFrame.new(0, HEIGHT, -1.45), INK)
		for i = -2, 2 do
			local aim = CFrame.new(i * 0.38, HEIGHT, -1.6) * CFrame.Angles(0, -i * math.rad(13), 0)
			piece(
				Enum.PartType.Cylinder,
				Vector3.new(1.0, 0.4, 0.4),
				aim * CFrame.new(0, 0, -0.45) * ALONG,
				main
			)
			piece(
				Enum.PartType.Cylinder,
				Vector3.new(0.14, 0.56, 0.56),
				aim * CFrame.new(0, 0, -0.95) * ALONG,
				rainbow((i + 2) / 5),
				NEON
			)
		end
		hoop(-0.75, 0.78, 0.13, 14, 3, function(k)
			return rainbow(0.7 + k * 0.25)
		end)
	elseif id == 4 then
		local gold, red = rgb(255, 200, 74), rgb(206, 44, 56)
		grip(INK, red)
		tube(1.3, -2.3, 1.35, red)
		ball(1.35, Vector3.new(0, HEIGHT, 1.3), red)
		for _, z in { 1.1, 0.2, -0.7, -1.6 } do
			tube(z, z - 0.2, 1.52, gold, METAL)
		end
		for i = 0, 3 do
			tube(-0.05 - i * 0.18, -0.12 - i * 0.18, 1.46, rgb(255, 240, 150), NEON)
		end
		-- 나팔 총구와 그 속에서 부푸는 큰 방울
		for i, d in { 1.55, 1.85, 2.2, 2.5 } do
			tube(-2.1 - i * 0.24, -2.36 - i * 0.24, d, if i % 2 == 0 then gold else red, METAL)
		end
		ball(1.95, Vector3.new(0, HEIGHT, -3.3), rgb(255, 236, 170), NEON, 0.45)
		ball(1.2, Vector3.new(0, HEIGHT, -3.3), rgb(255, 150, 90), NEON, 0.1)
		hoop(-3.45, 1.38, 0.18, 18, -1.8, function(k)
			return rainbow(k * 0.18)
		end)
		-- 어깨에 메는 손잡이, 뒤쪽 배기통
		box(Vector3.new(0.24, 0.5, 0.24), CFrame.new(0, HEIGHT + 0.9, 0.5), INK)
		box(Vector3.new(0.24, 0.5, 0.24), CFrame.new(0, HEIGHT + 0.9, -0.7), INK)
		box(Vector3.new(0.3, 0.24, 1.5), CFrame.new(0, HEIGHT + 1.2, -0.1), gold, METAL)
		for _, s in { -1, 1 } do
			tube(1.9, 0.4, 0.4, rgb(120, 126, 140), METAL, s * 0.72, HEIGHT + 0.42)
			tube(1.98, 1.9, 0.34, rgb(255, 150, 60), NEON, s * 0.72, HEIGHT + 0.42)
			tank(Vector3.new(s * 0.95, HEIGHT - 0.2, 0.5), 0.6, 1.1, rgb(255, 180, 70))
		end
	elseif id == 5 then
		local ice = rgb(236, 240, 255)
		grip(ice, rgb(255, 150, 210))
		tube(0.8, -1.0, 0.86, ice)
		ball(0.86, Vector3.new(0, HEIGHT, 0.8), ice)
		ball(0.98, Vector3.new(0, HEIGHT, -0.1), rgb(255, 120, 200), NEON, 0.1)
		-- 위아래 긴 날과 그 사이 무지개 빛줄기
		for _, s in { -1, 1 } do
			box(
				Vector3.new(0.26, 0.34, 2.9),
				CFrame.new(0, HEIGHT + s * 0.42, -2.1) * CFrame.Angles(math.rad(s * 3), 0, 0),
				ice
			)
			box(
				Vector3.new(0.3, 0.08, 2.7),
				CFrame.new(0, HEIGHT + s * 0.24, -2.1) * CFrame.Angles(math.rad(s * 3), 0, 0),
				rgb(255, 214, 110),
				METAL
			)
			-- 수정 날개
			for i = 0, 2 do
				box(
					Vector3.new(0.1, 0.42 - i * 0.07, 1.5 - i * 0.3),
					CFrame.new(s * (0.6 + i * 0.26), HEIGHT + 0.3 + i * 0.28, 0.5 + i * 0.16)
						* CFrame.Angles(math.rad(24), math.rad(-s * 16), math.rad(-s * 30)),
					rainbow(0.55 + i * 0.13),
					NEON,
					0.12
				)
			end
		end
		for i = 0, 6 do
			tube(-0.95 - i * 0.38, -1.33 - i * 0.38, 0.24, rainbow(i / 7), NEON)
		end
		hoop(-1.3, 0.95, 0.12, 16, 3.2, nil, nil, CFrame.Angles(math.rad(14), 0, 0))
		hoop(-2.3, 0.78, 0.11, 14, -4.2, nil, nil, CFrame.Angles(math.rad(-12), 0, 0))
		hoop(-3.7, 0.6, 0.14, 14, 5)
		-- 둘레를 도는 별 조각
		hoop(-0.5, 1.35, 0.26, 6, 1.4, function(k)
			return rainbow(k + 0.1)
		end)
	elseif id == 6 then
		-- 회오리: 꽈배기로 감긴 총열과 갈수록 좁아지는 도는 고리
		local white = rgb(240, 252, 250)
		grip(rgb(30, 96, 104), main)
		tube(0.6, -0.6, 1.1, white)
		ball(1.1, Vector3.new(0, HEIGHT, 0.6), white)
		tube(-0.1, -0.3, 1.2, main, NEON)
		tube(-0.6, -2.9, 0.4, rgb(30, 96, 104), METAL)
		for strand = 0, 1 do
			for i = 0, 17 do
				local a = i / 17 * math.pi * 5 + strand * math.pi
				ball(
					0.3,
					Vector3.new(math.cos(a) * 0.42, HEIGHT + math.sin(a) * 0.42, -0.7 - i * 0.13),
					if strand == 0 then main else rgb(150, 190, 255),
					NEON
				)
			end
		end
		tank(Vector3.new(0, HEIGHT + 0.95, 0.1), 0.66, 1.0, main)
		for i = 0, 2 do
			hoop(-2.5 - i * 0.42, 0.95 - i * 0.2, 0.13, 14, 5 + i * 2, function(k)
				return rainbow(0.42 + k * 0.25)
			end)
		end
	elseif id == 7 then
		-- 번개: 전기 코일과 두 갈래 집게, 그 사이의 번개
		local dark = rgb(44, 48, 74)
		local spark = rgb(150, 236, 255)
		grip(dark, main)
		tube(0.8, -1.1, 0.9, dark)
		for i = 0, 4 do
			tube(0.55 - i * 0.34, 0.38 - i * 0.34, 1.14 - i * 0.05, rgb(214, 130, 70), METAL)
		end
		ball(0.8, Vector3.new(0, HEIGHT + 0.95, 0.2), spark, NEON, 0.1)
		piece(
			Enum.PartType.Cylinder,
			Vector3.new(0.8, 0.2, 0.2),
			CFrame.new(0, HEIGHT + 0.5, 0.2) * UPRIGHT,
			rgb(214, 220, 234),
			METAL
		)
		for _, side in { -1, 1 } do
			box(
				Vector3.new(0.24, 0.5, 2.3),
				CFrame.new(side * 0.52, HEIGHT, -2.1) * CFrame.Angles(0, math.rad(side * 7), 0),
				main
			)
			box(
				Vector3.new(0.3, 0.12, 2.3),
				CFrame.new(side * 0.52, HEIGHT, -2.1) * CFrame.Angles(0, math.rad(side * 7), 0),
				spark,
				NEON
			)
			ball(0.42, Vector3.new(side * 0.4, HEIGHT, -3.3), spark, NEON)
			-- 옆구리의 번개 무늬
			for i = 0, 2 do
				box(
					Vector3.new(0.08, 0.5, 0.16),
					CFrame.new(side * 0.5, HEIGHT + 0.28 - i * 0.28, -0.4 - i * 0.16)
						* CFrame.Angles(math.rad(if i % 2 == 0 then 35 else -35), 0, 0),
					main,
					NEON
				)
			end
		end
		for i = 0, 6 do
			box(
				Vector3.new(0.1, 0.1, 0.42),
				CFrame.new(if i % 2 == 0 then 0.12 else -0.12, HEIGHT, -1.3 - i * 0.3)
					* CFrame.Angles(0, math.rad(if i % 2 == 0 then 50 else -50), 0),
				rgb(255, 250, 200),
				NEON
			)
		end
		hoop(-3.45, 0.62, 0.12, 12, 7, function(k)
			return if k * 12 % 2 < 1 then main else spark
		end)
	elseif id == 8 then
		-- 폭죽: 여섯 개의 폭죽 통이 도는 발사기
		local blue, cream = rgb(66, 96, 210), rgb(255, 244, 222)
		grip(blue, main)
		tube(0.9, -0.7, 1.2, main)
		ball(1.2, Vector3.new(0, HEIGHT, 0.9), main)
		tube(0.5, 0.3, 1.34, rgb(255, 214, 90), METAL)
		tube(-0.5, -0.7, 1.34, rgb(255, 214, 90), METAL)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local x, y = math.cos(a) * 0.56, HEIGHT + math.sin(a) * 0.56
			local c = rainbow(i / 6)
			tube(-0.7, -2.7, 0.5, if i % 2 == 0 then main else cream, nil, x, y)
			tube(-1.3, -1.5, 0.54, c, nil, x, y)
			tube(-2.7, -2.86, 0.6, c, NEON, x, y)
		end
		-- 위에 꽂힌 별 폭죽 셋
		for i = -1, 1 do
			piece(
				Enum.PartType.Cylinder,
				Vector3.new(1.1, 0.12, 0.12),
				CFrame.new(i * 0.34, HEIGHT + 1.0, 0.1) * CFrame.Angles(0, 0, math.rad(90 - i * 18)),
				cream
			)
			for j = 0, 1 do
				box(
					Vector3.new(0.4, 0.4, 0.12),
					CFrame.new(i * 0.52, HEIGHT + 1.6, 0.1) * CFrame.Angles(0, 0, j * math.pi / 4),
					rainbow(0.1 + i * 0.3),
					NEON
				)
			end
		end
		hoop(-3.1, 0.95, 0.16, 16, -2.4)
	elseif id == 9 then
		-- 소용돌이: 검보랏빛 구슬을 도는 고리 셋이 감싼다
		local deep = rgb(36, 26, 78)
		grip(deep, main)
		tube(1.0, -1.6, 1.0, deep)
		ball(1.0, Vector3.new(0, HEIGHT, 1.0), deep)
		for i = 0, 5 do
			tube(0.7 - i * 0.4, 0.62 - i * 0.4, 1.1, rainbow(0.6 + i * 0.05), NEON)
		end
		for i = 0, 2 do -- 구슬을 받치는 발톱
			local a = i / 3 * math.pi * 2 + math.pi / 2
			local out = CFrame.new(0, HEIGHT, -1.6) * CFrame.Angles(0, 0, a)
			box(
				Vector3.new(0.24, 0.24, 1.3),
				out * CFrame.new(1.0, 0, -0.4) * CFrame.Angles(0, math.rad(-26), 0),
				rgb(196, 190, 226),
				METAL
			)
			box(
				Vector3.new(0.18, 0.18, 1.1),
				out * CFrame.new(1.16, 0, -1.5) * CFrame.Angles(0, math.rad(20), 0),
				rgb(196, 190, 226),
				METAL
			)
		end
		ball(1.5, Vector3.new(0, HEIGHT, -2.9), deep, GLASS, 0.1)
		ball(1.0, Vector3.new(0, HEIGHT, -2.9), rgb(214, 170, 255), NEON, 0.05)
		for i = 0, 2 do
			hoop(-2.9, 1.15 + i * 0.16, 0.1, 18, 4 - i * 3.4, function(k)
				return rainbow(0.62 + k * 0.28)
			end, 0, CFrame.Angles(math.rad(70 * i), math.rad(40 * i), 0))
		end
		for _, side in { -1, 1 } do
			tank(Vector3.new(side * 0.82, HEIGHT, 0.4), 0.5, 1.1, main)
		end
	else
		-- 무지개 용: 비늘 몸통, 뿔, 수염, 벌린 입에서 방울이 나온다
		local jade, gold = rgb(54, 176, 116), rgb(255, 208, 90)
		grip(gold, jade)
		for i = 0, 8 do -- 굽이치는 몸
			local z = 1.7 - i * 0.36
			local y = HEIGHT + math.sin(i * 0.9) * 0.14 + (if i < 3 then (3 - i) * 0.16 else 0)
			ball(0.62 + i * 0.07, Vector3.new(0, y, z), if i % 2 == 0 then jade else main)
			box(
				Vector3.new(0.1, 0.5, 0.34),
				CFrame.new(0, y + 0.42 + i * 0.03, z) * CFrame.Angles(math.rad(28), 0, 0),
				rainbow(i / 9),
				NEON
			)
		end
		ball(1.5, Vector3.new(0, HEIGHT + 0.1, -1.7), jade)
		box(Vector3.new(1.05, 0.42, 1.7), CFrame.new(0, HEIGHT + 0.42, -2.8), jade)
		box(
			Vector3.new(0.95, 0.3, 1.5),
			CFrame.new(0, HEIGHT - 0.52, -2.6) * CFrame.Angles(math.rad(14), 0, 0),
			jade
		)
		box(
			Vector3.new(0.7, 0.1, 1.3),
			CFrame.new(0, HEIGHT - 0.34, -2.6) * CFrame.Angles(math.rad(14), 0, 0),
			rgb(255, 110, 130)
		)
		for _, side in { -1, 1 } do
			ball(0.46, Vector3.new(side * 0.5, HEIGHT + 0.74, -2.15), rgb(255, 246, 190), NEON)
			ball(0.2, Vector3.new(side * 0.58, HEIGHT + 0.76, -2.34), INK)
			ball(0.3, Vector3.new(side * 0.3, HEIGHT + 0.66, -3.6), jade)
			-- 뿔
			for i = 0, 2 do
				box(
					Vector3.new(0.22 - i * 0.05, 0.22 - i * 0.05, 0.62),
					CFrame.new(side * (0.42 + i * 0.12), HEIGHT + 1.0 + i * 0.26, -1.5 + i * 0.44)
						* CFrame.Angles(math.rad(34), math.rad(side * 14), 0),
					gold,
					METAL
				)
			end
			-- 긴 수염
			for i = 0, 3 do
				box(
					Vector3.new(0.09, 0.09, 0.6),
					CFrame.new(
						side * (0.66 + i * 0.16),
						HEIGHT + 0.3 + math.sin(i) * 0.2,
						-3.2 + i * 0.5
					) * CFrame.Angles(0, math.rad(side * 18), 0),
					gold,
					NEON
				)
			end
			for i = 0, 2 do -- 이
				box(
					Vector3.new(0.13, 0.26, 0.13),
					CFrame.new(side * 0.42, HEIGHT + 0.12, -2.5 - i * 0.4),
					rgb(255, 252, 240)
				)
			end
		end
		ball(1.0, Vector3.new(0, HEIGHT, -3.5), rgb(255, 230, 140), NEON, 0.2)
		hoop(-3.9, 0.95, 0.15, 18, 3.6)
		hoop(-0.9, 1.15, 0.12, 14, -2.2, function(k)
			return rainbow(k * 0.5)
		end)
	end

	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, HEIGHT, -spec.muzzle)
	muzzle.Parent = handle

	-- 등급이 오를수록 빛과 기운이 짙어진다
	if id >= 2 then
		local light = Instance.new("PointLight")
		light.Color = main
		light.Range = 6 + math.min(id, 6) * 1.6
		light.Brightness = 0.3 + math.min(id, 6) * 0.12
		light.Shadows = false
		light.Parent = handle
	end
	if id >= 3 then
		local glow = Instance.new("ParticleEmitter")
		glow.Name = "Aura"
		glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glow.Color = if id == 5 or id == 10
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, rgb(255, 120, 200)),
				ColorSequenceKeypoint.new(0.35, rgb(255, 224, 110)),
				ColorSequenceKeypoint.new(0.7, rgb(120, 240, 220)),
				ColorSequenceKeypoint.new(1, rgb(150, 130, 255)),
			})
			else ColorSequence.new(main, rgb(255, 255, 255))
		glow.Rate = ({ [3] = 8, [4] = 18, [5] = 42 })[id] or (12 + id * 3)
		glow.Lifetime = NumberRange.new(0.5, 1.1)
		glow.Speed = NumberRange.new(0.6, 2.4)
		glow.SpreadAngle = Vector2.new(180, 180)
		glow.LightEmission = 1
		glow.Size = NumberSequence.new(0.18 + math.min(id, 6) * 0.05, 0)
		glow.Parent = muzzle
		if id >= 4 then
			local body = glow:Clone()
			body.Rate *= 0.6
			body.Parent = handle
		end
	end
end

return WeaponModel
