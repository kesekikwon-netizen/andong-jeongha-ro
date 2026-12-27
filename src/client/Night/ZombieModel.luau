--!strict
-- 익살스러운 좀비의 몸. 종류(12가지)와 번호로 정해지는 몸매·얼굴·색·모자를 섞어 저마다 다르게 생긴다.
-- 관절 묶음(group)마다 부품을 매달고, 움직임은 Zombies 가 묶음의 회전만 정한다. 단위는 stud, 앞은 -Z.

local ZombieModel = {}

export type Group = { pivot: CFrame, turn: CFrame }
export type Body = {
	folder: Folder,
	parts: { BasePart },
	rest: { CFrame },
	owner: { Group },
	groups: { [string]: Group },
	scale: number,
	bubble: Part?,
}

local rgb = Color3.fromRGB
local SKIN = {
	rgb(158, 214, 160),
	rgb(186, 170, 226),
	rgb(150, 204, 224),
	rgb(236, 190, 170),
	rgb(222, 218, 140),
	rgb(240, 172, 200),
	rgb(168, 226, 206),
	rgb(200, 204, 214),
	rgb(196, 222, 130),
	rgb(228, 176, 120),
}
local CLOTH = {
	rgb(226, 92, 92),
	rgb(74, 126, 214),
	rgb(244, 184, 62),
	rgb(92, 178, 120),
	rgb(150, 98, 196),
	rgb(240, 134, 78),
	rgb(66, 74, 96),
	rgb(238, 236, 226),
}
local WHITE, BLACK, RED = rgb(250, 250, 246), rgb(24, 22, 30), rgb(214, 60, 66)

local BLOCK, BALL, TUBE = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local PLASTIC, NEON, WOOD =
	Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.SmoothPlastic
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local FACING = CFrame.Angles(0, math.rad(90), 0)

local at = CFrame.new

function ZombieModel.create(kind: number, seed: number, scale: number, parent: Instance): Body
	local rng = Random.new(seed * 7919 + kind)
	local folder = Instance.new("Folder")
	folder.Name = "Zombie"
	local body: Body = {
		folder = folder,
		parts = {},
		rest = {},
		owner = {},
		groups = {},
		scale = scale,
		bubble = nil,
	}
	local function group(name: string, x: number, y: number, z: number)
		body.groups[name] =
			{ pivot = CFrame.new(x * scale, y * scale, z * scale), turn = CFrame.identity }
	end
	local function add(
		name: string,
		shape: Enum.PartType,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material?
	): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = material or PLASTIC
		p.Color = color
		if shape == BALL and (size.X ~= size.Y or size.Y ~= size.Z) then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		else
			p.Shape = shape
		end
		p.Size = size * scale
		p.Parent = folder
		table.insert(body.parts, p)
		table.insert(body.rest, CFrame.new(cf.Position * scale) * cf.Rotation)
		table.insert(body.owner, body.groups[name])
		return p
	end
	local function pick<T>(list: { T }): T
		return list[rng:NextInteger(1, #list)]
	end
	local v = Vector3.new

	local skin = pick(SKIN)
	local shirt = pick(CLOTH)
	local pants = pick(CLOTH)
	local wide = rng:NextNumber(0.85, 1.3)
	local tall = rng:NextNumber(0.88, 1.15)
	local head = rng:NextNumber(0.88, 1.18)
	if kind == 1 then
		shirt =
			pick({ rgb(170, 200, 240), rgb(248, 196, 212), rgb(206, 232, 186), rgb(250, 232, 170) })
		pants = shirt
	elseif kind == 2 then
		shirt, pants = rgb(64, 190, 180), rgb(50, 54, 66)
	elseif kind == 7 then
		wide = 1.75
	elseif kind == 9 then
		shirt, pants = rgb(90, 128, 168), rgb(200, 206, 214)
	elseif kind == 10 then
		shirt, pants = WHITE, rgb(236, 232, 220)
	elseif kind == 11 then
		shirt, pants = rgb(240, 84, 70), rgb(250, 250, 246)
		wide, tall = 0.85, 1.15
	elseif kind == 12 then
		shirt, pants, wide = rgb(212, 52, 60), rgb(36, 74, 160), 1.5
	end

	local hip = 1.6 * tall
	local top = hip + 2.1 * tall
	group("root", 0, hip, 0)
	group("head", 0, top, 0)
	group("legL", -0.52 * wide, hip, 0)
	group("legR", 0.52 * wide, hip, 0)
	group("armL", -1.12 * wide - 0.1, top - 0.35, 0)
	group("armR", 1.12 * wide + 0.1, top - 0.35, 0)

	-- 몸통: 달걀꼴 위에 옷자락
	add("root", BALL, v(2.3 * wide, 2.6 * tall, 1.8), at(0, 1.05 * tall, 0), shirt)
	add("root", BALL, v(2.1 * wide, 1.2, 1.7), at(0, 0.15, 0), pants)
	for _, side in { "L", "R" } do
		local s = if side == "L" then -1 else 1
		add("leg" .. side, BLOCK, v(0.72, hip * 0.9, 0.76), at(0, -hip * 0.45, 0), pants)
		add(
			"leg" .. side,
			BALL,
			v(0.95, 0.62, 1.4),
			at(0, -hip + 0.28, -0.22),
			if kind == 1 then rgb(250, 150, 180) else BLACK
		)
		add("arm" .. side, TUBE, v(1.15, 0.78, 0.78), at(0, -0.5, 0) * UPRIGHT, shirt)
		add("arm" .. side, TUBE, v(1.1, 0.5, 0.5), at(0, -1.4, 0) * UPRIGHT, skin)
		add("arm" .. side, BALL, v(0.82, 0.82, 0.82), at(0.04 * s, -2.05, 0), skin)
	end

	-- 머리와 얼굴
	local hw, hh = 2.5 * head, rng:NextNumber(2.1, 2.9) * head
	local mid = hh * 0.46
	add("head", BALL, v(hw, hh, 2.3 * head), at(0, mid, 0), skin)
	local front = -1.12 * head
	if kind == 10 or kind == 12 then
		-- 하회탈처럼 크게 웃는 나무 얼굴(모양만 참고한 단순한 탈)
		local wood = rgb(196, 122, 66)
		add("head", BALL, v(hw * 1.04, hh * 1.08, 0.9), at(0, mid, front + 0.2), wood, WOOD)
		add(
			"head",
			BALL,
			v(0.5, 0.75, 0.6),
			at(0, mid + 0.02, front - 0.3),
			rgb(178, 104, 54),
			WOOD
		)
		for s = -1, 1, 2 do
			add(
				"head",
				BLOCK,
				v(0.72, 0.12, 0.12),
				at(s * 0.55, mid + 0.36, front - 0.24) * CFrame.Angles(0, 0, s * -0.3),
				BLACK
			)
			add(
				"head",
				BLOCK,
				v(0.85, 0.2, 0.14),
				at(s * 0.56, mid + 0.7, front - 0.16) * CFrame.Angles(0, 0, s * -0.22),
				rgb(92, 52, 30)
			)
			add(
				"head",
				BALL,
				v(0.5, 0.42, 0.24),
				at(s * 0.78, mid - 0.18, front - 0.12),
				rgb(214, 96, 74)
			)
		end
		add("head", BALL, v(1.35, 0.6, 0.24), at(0, mid - 0.58, front - 0.16), rgb(120, 30, 28))
		add("head", BLOCK, v(0.9, 0.16, 0.12), at(0, mid - 0.42, front - 0.3), WHITE)
	else
		local eyeL = rng:NextNumber(0.5, 1.0)
		local eyeR = rng:NextNumber(0.5, 1.0)
		local cross = rng:NextNumber(-0.16, 0.16)
		for s = -1, 1, 2 do
			local e = if s < 0 then eyeL else eyeR
			add(
				"head",
				BALL,
				v(e, e, e),
				at(s * 0.52, mid + 0.22, front + 0.14),
				rgb(168, 168, 150),
				NEON
			)
			add(
				"head",
				BALL,
				v(e * 0.45, e * 0.45, e * 0.45),
				at(s * 0.52 - s * cross, mid + 0.2, front + 0.14 - e * 0.36),
				BLACK
			)
			if rng:NextNumber() < 0.55 then
				add(
					"head",
					BLOCK,
					v(0.72, 0.16, 0.18),
					at(s * 0.55, mid + 0.82, front + 0.1)
						* CFrame.Angles(0, 0, s * rng:NextNumber(-0.5, 0.5)),
					rgb(70, 52, 44)
				)
			end
		end
		local mouth = rng:NextInteger(1, 5)
		local my = mid - 0.55
		if mouth == 1 then -- 동그랗게 벌린 입에 이 하나
			add("head", BALL, v(0.8, 0.85, 0.4), at(0, my, front + 0.18), rgb(110, 36, 52))
			add("head", BLOCK, v(0.26, 0.28, 0.16), at(0.1, my + 0.28, front - 0.04), WHITE)
		elseif mouth == 2 then -- 메롱
			add("head", BLOCK, v(1.0, 0.14, 0.2), at(0, my, front + 0.08), rgb(110, 36, 52))
			add(
				"head",
				BALL,
				v(0.44, 0.8, 0.24),
				at(0.18, my - 0.3, front - 0.02),
				rgb(244, 110, 140)
			)
		elseif mouth == 3 then -- 들쭉날쭉 웃는 입
			add("head", BALL, v(1.4, 0.55, 0.36), at(0, my, front + 0.18), rgb(110, 36, 52))
			for i = -1, 1 do
				add(
					"head",
					BLOCK,
					v(0.24, 0.24, 0.14),
					at(i * 0.36, my + 0.1 * (i % 2 * 2 - 1), front - 0.03),
					WHITE
				)
			end
		elseif mouth == 4 then -- 콧수염
			for s = -1, 1, 2 do
				add(
					"head",
					BALL,
					v(0.75, 0.28, 0.3),
					at(s * 0.36, my + 0.16, front + 0.02) * CFrame.Angles(0, 0, s * 0.35),
					rgb(70, 52, 44)
				)
			end
		else -- 볼 빨간 새침한 입
			add("head", BALL, v(0.34, 0.26, 0.2), at(0, my, front + 0.08), RED)
			for s = -1, 1, 2 do
				add(
					"head",
					BALL,
					v(0.46, 0.34, 0.2),
					at(s * 0.85, my + 0.28, front + 0.32),
					rgb(250, 140, 150)
				)
			end
		end
	end

	local crown = mid + hh * 0.44
	local held =
		{ [2] = true, [3] = true, [9] = true, [10] = true, [11] = true, [12] = true, [1] = true }
	if not held[kind] then
		local hat = rng:NextInteger(1, 8)
		if hat == 1 then -- 삐친 머리 세 가닥
			for i = -1, 1 do
				add(
					"head",
					TUBE,
					v(0.9, 0.14, 0.14),
					at(i * 0.22, crown + 0.3, 0) * CFrame.Angles(0, 0, math.rad(90 + i * 28)),
					BLACK
				)
			end
		elseif hat == 2 then -- 빵모자
			add(
				"head",
				BALL,
				v(hw * 0.95, 0.75, 2.1 * head),
				at(0.15, crown, 0) * CFrame.Angles(0, 0, 0.18),
				pick(CLOTH)
			)
			add("head", BALL, v(0.3, 0.3, 0.3), at(0.2, crown + 0.42, 0), WHITE)
		elseif hat == 3 then -- 고깔
			for i = 0, 3 do
				add(
					"head",
					TUBE,
					v(0.42, 1.5 - i * 0.38, 1.5 - i * 0.38),
					at(0, crown + 0.1 + i * 0.4, 0) * UPRIGHT,
					pick(CLOTH)
				)
			end
			add("head", BALL, v(0.4, 0.4, 0.4), at(0, crown + 1.65, 0), rgb(255, 220, 80), NEON)
		elseif hat == 4 then -- 화분 꽃
			add("head", TUBE, v(0.7, 0.12, 0.12), at(0, crown + 0.3, 0) * UPRIGHT, rgb(80, 160, 80))
			for i = 0, 4 do
				local a = i / 5 * math.pi * 2
				add(
					"head",
					BALL,
					v(0.42, 0.42, 0.42),
					at(math.cos(a) * 0.36, crown + 0.75 + math.sin(a) * 0.36, 0),
					rgb(255, 150, 190)
				)
			end
			add("head", BALL, v(0.4, 0.4, 0.4), at(0, crown + 0.75, -0.08), rgb(255, 214, 70))
		elseif hat == 5 then -- 뽀글머리
			for _ = 1, 7 do
				add(
					"head",
					BALL,
					v(1.05, 1.05, 1.05),
					at(
						rng:NextNumber(-0.9, 0.9),
						crown + rng:NextNumber(-0.25, 0.35),
						rng:NextNumber(-0.3, 0.8)
					),
					rgb(64, 46, 40)
				)
			end
		elseif hat == 6 then -- 대머리에 반창고
			for s = -1, 1, 2 do
				add(
					"head",
					BLOCK,
					v(0.9, 0.24, 0.1),
					at(0.5, mid + hh * 0.38, -0.62 * head) * CFrame.Angles(-0.9, 0, s * 0.7),
					rgb(240, 204, 160)
				)
			end
		elseif hat == 7 then -- 양 갈래 머리
			for s = -1, 1, 2 do
				add(
					"head",
					BALL,
					v(0.8, 1.2, 0.8),
					at(s * (hw * 0.56), crown - 0.3, 0.2) * CFrame.Angles(0, 0, s * 0.5),
					rgb(70, 48, 44)
				)
				add(
					"head",
					BALL,
					v(0.34, 0.34, 0.34),
					at(s * (hw * 0.46), crown + 0.1, 0.1),
					pick(CLOTH)
				)
			end
			add(
				"head",
				BALL,
				v(hw * 0.92, 0.7, 2.1 * head),
				at(0, crown - 0.1, 0.12),
				rgb(70, 48, 44)
			)
		else -- 냄비
			add(
				"head",
				TUBE,
				v(0.9, 2.0, 2.0),
				at(0, crown + 0.15, 0) * UPRIGHT,
				rgb(222, 188, 70),
				Enum.Material.Metal
			)
			add("head", BLOCK, v(1.3, 0.16, 0.3), at(1.5, crown + 0.3, 0), BLACK)
		end
	end

	-- 종류마다의 소품
	if kind == 1 then -- 잠옷: 줄무늬, 길게 늘어진 잠 모자, 베개
		for i = 0, 2 do
			add(
				"root",
				TUBE,
				v(0.16, 2.32 * wide - i * 0.12, 1.84),
				at(0, 0.6 + i * 0.55, 0) * UPRIGHT,
				WHITE
			)
		end
		local cap = pick(CLOTH)
		add("head", BALL, v(hw * 0.98, 1.0, 2.25 * head), at(0, crown - 0.12, 0.05), cap)
		add(
			"head",
			BALL,
			v(1.5, 0.8, 0.8),
			at(0.8, crown + 0.2, 0.1) * CFrame.Angles(0, 0, -0.6),
			cap
		)
		add("head", BALL, v(0.55, 0.55, 0.55), at(1.5, crown - 0.35, 0.1), WHITE)
		add("armR", BALL, v(1.5, 1.0, 0.7), at(0.2, -2.2, -0.5), WHITE)
	elseif kind == 2 then -- 배달: 헬멧과 배달 가방
		add(
			"head",
			BALL,
			v(hw * 1.12, hh * 0.95, 2.6 * head),
			at(0, mid + hh * 0.2, 0.14),
			rgb(64, 190, 180)
		)
		add(
			"head",
			BLOCK,
			v(hw * 0.9, 0.16, 0.7),
			at(0, mid + hh * 0.38, front - 0.1),
			rgb(40, 120, 116)
		)
		add("root", BLOCK, v(2.2, 2.2, 1.6), at(0, 1.4 * tall, 1.6), rgb(64, 190, 180))
		add("root", BLOCK, v(2.24, 0.22, 1.64), at(0, 2.1 * tall, 1.6), WHITE)
	elseif kind == 3 then -- 뚝배기: 김 나는 뚝배기와 대파
		add(
			"head",
			TUBE,
			v(1.1, 2.6, 2.6),
			at(0, crown + 0.2, 0) * UPRIGHT,
			rgb(62, 46, 40),
			Enum.Material.Slate
		)
		add(
			"head",
			TUBE,
			v(0.12, 2.3, 2.3),
			at(0, crown + 0.76, 0) * UPRIGHT,
			rgb(226, 92, 44),
			NEON
		)
		add(
			"head",
			TUBE,
			v(1.2, 0.2, 0.2),
			at(0.5, crown + 1.1, 0.2) * CFrame.Angles(0, 0, 1.2),
			rgb(120, 200, 90)
		)
		add("head", BALL, v(0.6, 0.35, 0.6), at(-0.5, crown + 0.86, -0.3), WHITE)
		add(
			"armR",
			BLOCK,
			v(0.14, 1.8, 0.14),
			at(0, -2.4, -0.6) * CFrame.Angles(-1.2, 0, 0),
			rgb(206, 208, 214),
			Enum.Material.Metal
		)
		add(
			"armR",
			BALL,
			v(0.6, 0.24, 0.8),
			at(0, -2.1, -1.5),
			rgb(206, 208, 214),
			Enum.Material.Metal
		)
	elseif kind == 4 then -- 우산
		add("armR", TUBE, v(4.2, 0.14, 0.14), at(0, -2.1, -1.6) * FACING, rgb(120, 86, 60))
		local c = pick(CLOTH)
		for i = 0, 3 do
			add(
				"armR",
				TUBE,
				v(0.24, 3.9 - i * 1.0, 3.9 - i * 1.0),
				at(0, -2.1, -2.9 - i * 0.24) * FACING,
				if i % 2 == 0 then c else WHITE
			)
		end
	elseif kind == 5 then -- 줄넘기: 손잡이와 머리띠
		for _, side in { "armL", "armR" } do
			add(side, TUBE, v(1.0, 0.3, 0.3), at(0, -2.2, -0.2) * FACING, rgb(255, 210, 70))
		end
		add("head", TUBE, v(0.36, hw * 1.02, hw * 0.98), at(0, mid + hh * 0.24, 0) * UPRIGHT, RED)
	elseif kind == 6 then -- 꼬마 삼총사: 유치원 가방과 이름표
		add("root", BLOCK, v(1.5, 1.4, 0.7), at(0, 1.2, 1.1), rgb(255, 214, 70))
		add("root", BLOCK, v(0.6, 0.45, 0.1), at(0.5, 1.5, -0.9), WHITE)
		add("head", BALL, v(0.6, 0.6, 0.6), at(0, mid - 0.2, front - 0.1), RED)
	elseif kind == 7 then -- 풍선: 부푼 배와 매단 풍선들
		add("root", BALL, v(3.4, 3.0, 2.9), at(0, 0.9, -0.2), shirt)
		add("root", BALL, v(0.24, 0.24, 0.24), at(0, 0.8, -1.7), BLACK)
		for i = -1, 1 do
			add(
				"root",
				BALL,
				v(1.3, 1.6, 1.3),
				at(i * 1.2, 5.6 + math.abs(i) * -0.6, 1.0),
				Color3.fromHSV((i + 1) / 3, 0.6, 1)
			)
			add(
				"root",
				TUBE,
				v(3.0, 0.05, 0.05),
				at(i * 0.7, 3.8, 0.9) * CFrame.Angles(0, 0, math.rad(90 - i * 18)),
				WHITE
			)
		end
	elseif kind == 8 then -- 방귀: 볼록한 엉덩이, 코 집게
		add("root", BALL, v(2.6, 1.9, 1.9), at(0, 0.3, 0.8), pants)
		add("root", BLOCK, v(0.1, 1.2, 0.1), at(0, 0.4, 1.76), BLACK)
		add(
			"head",
			BLOCK,
			v(0.26, 0.7, 0.3),
			at(0, mid - 0.05, front - 0.12),
			rgb(236, 190, 110),
			WOOD
		)
	elseif kind == 9 then -- 간고등어: 머리에 문 고등어, 앞치마, 소금통
		local fish = rgb(70, 116, 150)
		add("head", BALL, v(1.5, 1.3, 4.2), at(0, crown + 0.35, 0), fish)
		add("head", BALL, v(1.2, 0.9, 3.9), at(0, crown + 0.12, 0), rgb(222, 228, 232))
		for s = -1, 1, 2 do
			add(
				"head",
				BLOCK,
				v(0.14, 1.2, 0.8),
				at(0, crown + 0.35 + s * 0.45, 2.4) * CFrame.Angles(s * 0.6, 0, 0),
				fish
			)
			add("head", BALL, v(0.36, 0.36, 0.36), at(s * 0.66, crown + 0.55, -1.45), WHITE)
			add("head", BALL, v(0.18, 0.18, 0.18), at(s * 0.8, crown + 0.55, -1.5), BLACK)
		end
		add("root", BLOCK, v(1.7, 2.0, 0.12), at(0, 0.7, -0.92), WHITE)
		add("armR", TUBE, v(0.9, 0.6, 0.6), at(0, -2.4, -0.2) * UPRIGHT, WHITE)
	elseif kind == 10 then -- 하회탈: 긴 한삼 소매와 허리띠
		for _, side in { "armL", "armR" } do
			add(side, BLOCK, v(1.0, 2.2, 0.16), at(0, -3.0, 0), WHITE)
		end
		add("root", TUBE, v(0.3, 2.4 * wide, 1.95), at(0, 0.7, 0) * UPRIGHT, RED)
		add("head", BALL, v(hw * 1.02, 1.3, 2.3 * head), at(0, crown - 0.2, 0.35), BLACK)
	elseif kind == 11 then -- 체조: 머리띠와 리본 막대
		add(
			"head",
			TUBE,
			v(0.3, hw * 1.02, hw * 0.98),
			at(0, mid + hh * 0.26, 0) * UPRIGHT,
			rgb(255, 214, 70)
		)
		add("head", BALL, v(1.2, 1.2, 1.2), at(0, crown + 0.3, 0.3), rgb(90, 60, 46))
		add("root", BLOCK, v(0.3, 2.2, 0.1), at(0, 1.1, -0.93), WHITE)
		for i = 0, 4 do
			add(
				"armR",
				BLOCK,
				v(0.36, 0.7, 0.05),
				at(math.sin(i) * 0.5, -2.6 - i * 0.6, 0) * CFrame.Angles(0, 0, math.cos(i) * 0.7),
				Color3.fromHSV(i / 5, 0.6, 1),
				NEON
			)
		end
	elseif kind == 12 then -- 탈춤 대왕: 금관, 어깨 장식, 부채
		local gold = rgb(255, 204, 70)
		add(
			"head",
			TUBE,
			v(0.6, 2.3, 2.3),
			at(0, crown + 0.1, 0) * UPRIGHT,
			gold,
			Enum.Material.Metal
		)
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			add(
				"head",
				BLOCK,
				v(0.34, 1.1, 0.16),
				at(math.sin(a) * 1.05, crown + 0.85, math.cos(a) * 1.05) * CFrame.Angles(0, a, 0),
				gold,
				Enum.Material.Metal
			)
			add(
				"head",
				BALL,
				v(0.34, 0.34, 0.34),
				at(math.sin(a) * 1.05, crown + 1.5, math.cos(a) * 1.05),
				Color3.fromHSV(i / 7, 0.7, 1),
				NEON
			)
		end
		for s = -1, 1, 2 do
			add("root", BALL, v(1.5, 0.9, 1.6), at(s * 1.7, 2.1 * tall, 0), gold)
		end
		add("root", TUBE, v(0.4, 2.4 * wide, 2.0), at(0, 0.6, 0) * UPRIGHT, gold)
		for i = -3, 3 do
			add(
				"armR",
				BLOCK,
				v(0.5, 2.2, 0.08),
				at(math.sin(i * 0.32) * 1.3, -2.2 - math.cos(i * 0.32) * 1.3, -0.2)
					* CFrame.Angles(0, 0, i * 0.32),
				Color3.fromHSV((i + 3) / 7, 0.65, 1)
			)
		end
		for _, side in { "armL", "armR" } do
			add(side, BLOCK, v(1.0, 1.3, 0.9), at(0, -1.2, 0), WHITE)
		end
	end

	folder.Parent = parent
	return body
end

return ZombieModel
