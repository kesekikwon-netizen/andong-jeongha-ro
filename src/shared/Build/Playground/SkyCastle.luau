--!strict
-- 과장된 놀이터: 놀이성 위로 솟은 하늘성(바닥 15 m), 쏘아 올리는 유리관, 성을 감아 내려오는 용 미끄럼틀,
-- 무지개 문, 거대한 풍선과 사탕. 실제 공원에는 없는, 놀이를 위해 지어낸 것이다.
-- 미끄럼틀은 PlaygroundServer 의 공용 약속(Trigger·TouchPad·Waypoints·ExitPad)을 그대로 따른다.

local Config = require(script.Parent.Parent.Parent.Config)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)

local SkyCastle = {}

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local NAMES = PlaygroundTypes.CHILD_NAMES
local V = Vector3.new
local rgb = Color3.fromRGB
local PLASTIC = Enum.Material.SmoothPlastic

local FLOOR = 15 -- m, 하늘성 바닥
local HALF_X, HALF_Z = 5.6, 5
local RED, WHITE, GOLD = rgb(236, 52, 70), rgb(252, 250, 244), rgb(255, 204, 40)
local WALLS = { rgb(255, 158, 196), rgb(150, 206, 255), rgb(190, 168, 255), rgb(255, 214, 130) }
local ROOFS = { rgb(230, 48, 98), rgb(36, 104, 226), rgb(116, 58, 208), rgb(255, 122, 26) }
local RAINBOW = {
	rgb(240, 52, 58),
	rgb(255, 146, 32),
	rgb(255, 222, 52),
	rgb(60, 196, 92),
	rgb(48, 136, 240),
	rgb(140, 78, 220),
}
local DRAGON = { rgb(46, 178, 92), rgb(98, 214, 96) }

local count = 0
local base = CFrame.identity -- 성 가운데의 땅(m)

local function studs(cf: CFrame): CFrame
	return CFrame.new(cf.Position * SPM) * cf.Rotation
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size * SPM
	p.CFrame = studs(base * at)
	p.Color = color
	p.Material = PLASTIC
	p.Anchored = true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute(ATTR.ROLE, PlaygroundTypes.ROLES.EQUIP)
	p.Parent = parent
	count += 1
	return p
end

local STAND = CFrame.Angles(0, 0, math.pi / 2)

local function post(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	d: number,
	color: Color3
): Part
	return part(
		parent,
		name,
		V((b - a).Magnitude, d, d),
		CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
		color,
		Enum.PartType.Cylinder
	)
end

-- 층층이 좁아지는 둥근 뾰족지붕
local function cone(parent: Instance, at: Vector3, d: number, h: number, color: Color3)
	local n = 9
	for i = 0, n - 1 do
		local w = d * (1 - i / n)
		part(
			parent,
			"ConeRoof",
			V(h / n + 0.01, w, w),
			CFrame.new(at + V(0, h * (i + 0.5) / n, 0)) * STAND,
			color,
			Enum.PartType.Cylinder
		)
	end
	part(
		parent,
		"RoofBall",
		V(0.4, 0.4, 0.4),
		CFrame.new(at + V(0, h + 0.1, 0)),
		GOLD,
		Enum.PartType.Ball
	)
end

local function castle(model: Model)
	local m = Instance.new("Model")
	m.Name = "SkyCastle"
	m.Parent = model
	-- 사탕 줄무늬 다리. 아래로 벌어져 옛 놀이성을 비켜 선다
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			-- 용이 입을 벌리는 남서쪽만 안으로 세운다
			local reach = if sx < 0 and sz > 0 then 5.4 else 8.8
			local top, foot = V(sx * 5, FLOOR - 0.2, sz * 4.5), V(sx * reach, 0, sz * 7.6)
			for i = 0, 11 do
				local p = post(
					m,
					"CandyLeg",
					top:Lerp(foot, i / 12),
					top:Lerp(foot, (i + 1) / 12),
					0.8,
					if i % 2 == 0 then RED else WHITE
				)
				p.CastShadow = false
			end
		end
	end
	part(
		m,
		"SkyDeck",
		V(HALF_X * 2, 0.3, HALF_Z * 2),
		CFrame.new(0, FLOOR - 0.15, 0),
		rgb(255, 232, 176)
	)
	part(
		m,
		"SkyDeckTrim",
		V(HALF_X * 2 + 0.3, 0.45, HALF_Z * 2 + 0.3),
		CFrame.new(0, FLOOR - 0.5, 0),
		ROOFS[1]
	)
	-- 톱니 성벽. 미끄럼틀(북동)과 유리관(남)이 닿는 곳은 비운다
	local function wall(
		ax: number,
		az: number,
		bx: number,
		bz: number,
		gapAt: number?,
		color: Color3
	)
		local a, b = V(ax, 0, az), V(bx, 0, bz)
		local len = (b - a).Magnitude
		local function run(t0: number, t1: number)
			if t1 - t0 < 0.3 then
				return
			end
			local mid = a:Lerp(b, (t0 + t1) / 2 / len)
			local at = CFrame.lookAt(mid, b)
			part(m, "Parapet", V(0.25, 0.95, t1 - t0), at + V(0, FLOOR + 0.47, 0), color)
			local n = math.floor((t1 - t0) / 1.1)
			for i = 0, n - 1 do
				local p = a:Lerp(b, (t0 + (i + 0.5) * (t1 - t0) / n) / len)
				part(
					m,
					"Merlon",
					V(0.28, 0.45, 0.55),
					CFrame.lookAt(p, p + (b - a)) + V(0, FLOOR + 1.17, 0),
					WHITE
				)
			end
		end
		if gapAt then
			run(0, gapAt - 1)
			run(gapAt + 1, len)
		else
			run(0, len)
		end
	end
	wall(-HALF_X, -HALF_Z, HALF_X, -HALF_Z, nil, WALLS[2])
	wall(HALF_X, -HALF_Z, HALF_X, HALF_Z, 3.2, WALLS[1])
	wall(HALF_X, HALF_Z, -HALF_X, HALF_Z, HALF_X - 2.5, WALLS[4])
	wall(-HALF_X, HALF_Z, -HALF_X, -HALF_Z, nil, WALLS[3])
	-- 네 귀퉁이 탑과 가운데 큰 탑
	local spots = { V(-HALF_X, 0, -HALF_Z), V(HALF_X, 0, HALF_Z), V(-HALF_X, 0, HALF_Z) }
	for i, s in spots do
		part(
			m,
			"CornerTower",
			V(4.6, 2.3, 2.3),
			CFrame.new(s + V(0, FLOOR + 1.6, 0)) * STAND,
			WALLS[i],
			Enum.PartType.Cylinder
		)
		part(
			m,
			"TowerBand",
			V(0.4, 2.6, 2.6),
			CFrame.new(s + V(0, FLOOR + 3.7, 0)) * STAND,
			WHITE,
			Enum.PartType.Cylinder
		)
		cone(m, s + V(0, FLOOR + 3.9, 0), 3, 3.4, ROOFS[i])
	end
	local keep = V(-1.6, 0, -1.4)
	part(m, "Keep", V(3.6, 4.4, 3.4), CFrame.new(keep + V(0, FLOOR + 2.2, 0)), WALLS[4])
	part(
		m,
		"KeepDoor",
		V(1.3, 2.1, 0.1),
		CFrame.new(keep + V(0, FLOOR + 1.05, 1.72)),
		rgb(120, 70, 40)
	)
	for _, x in { -1, 1 } do
		part(
			m,
			"KeepWindow",
			V(0.12, 0.9, 0.9),
			CFrame.new(keep + V(x, FLOOR + 3.2, 1.72)) * CFrame.Angles(0, math.pi / 2, 0),
			rgb(120, 230, 255),
			Enum.PartType.Cylinder
		).Material =
			Enum.Material.Neon
	end
	part(m, "KeepBand", V(4, 0.35, 3.8), CFrame.new(keep + V(0, FLOOR + 4.5, 0)), WHITE)
	cone(m, keep + V(0, FLOOR + 4.6, 0), 4.2, 4.6, ROOFS[4])
	local pole = keep + V(0, FLOOR + 9, 0)
	post(m, "FlagPole", pole, pole + V(0, 2, 0), 0.1, WHITE)
	part(m, "Flag", V(1.5, 0.8, 0.05), CFrame.new(pole + V(0.8, 1.5, 0)), RED).CanCollide = false
end

-- 유리관: 아래에서 누르면 성으로 쏘아 올린다(서버 SkyLaunch 가 옮긴다)
local function launcher(model: Model)
	local m = Instance.new("Model")
	m.Name = "SkyLauncher"
	m.Parent = model
	local x, z = 2.5, HALF_Z + 4.4
	local pad = part(
		m,
		"LaunchPad",
		V(0.3, 3, 3),
		CFrame.new(x, 0.15, z) * STAND,
		rgb(40, 44, 70),
		Enum.PartType.Cylinder
	)
	part(
		m,
		"LaunchGlow",
		V(0.06, 2.3, 2.3),
		CFrame.new(x, 0.33, z) * STAND,
		rgb(70, 230, 255),
		Enum.PartType.Cylinder
	).Material =
		Enum.Material.Neon
	local tube = part(
		m,
		"LaunchTube",
		V(FLOOR - 1.4, 2.7, 2.7),
		CFrame.new(x, FLOOR / 2 + 1.9, z) * STAND,
		rgb(170, 236, 255),
		Enum.PartType.Cylinder
	)
	tube.Material = Enum.Material.Glass
	tube.Transparency = 0.72
	tube.CanCollide = false
	for i = 0, 6 do
		local ring = part(
			m,
			"LaunchRing",
			V(0.18, 3, 3),
			CFrame.new(x, 2.7 + i * 2.05, z) * STAND,
			RAINBOW[i % 6 + 1],
			Enum.PartType.Cylinder
		)
		ring.CanCollide = false
		ring.Transparency = 0.25
	end
	-- 성과 관을 잇는 다리
	part(m, "LaunchBridge", V(2, 0.25, 3.2), CFrame.new(x, FLOOR - 0.14, HALF_Z + 1.5), GOLD)
	for _, s in { -1, 1 } do
		part(
			m,
			"BridgeRail",
			V(0.12, 0.9, 3.2),
			CFrame.new(x + s * 1, FLOOR + 0.45, HALF_Z + 1.5),
			RED
		)
	end
	local top = Instance.new("Attachment")
	top.Name = "LaunchTop"
	top.Parent = pad
	top.WorldCFrame = studs(base * CFrame.new(x, FLOOR + 1.6, z))
	local land = Instance.new("Attachment")
	land.Name = "LaunchLand"
	land.Parent = pad
	land.WorldCFrame = studs(base * CFrame.new(x, FLOOR + 1.1, HALF_Z - 1.4))
end

local function tag(inst: Instance, id: string)
	inst:SetAttribute(ATTR.EQUIP_ID, id)
	inst:SetAttribute(ATTR.EQUIP_KIND, "TubeSlide")
	inst:SetAttribute(ATTR.EQUIP_LABEL, "용 미끄럼틀")
	inst:SetAttribute(ATTR.INTERACTION_KIND, PlaygroundTypes.INTERACTION_KIND)
	inst:SetAttribute(ATTR.PLAYGROUND_ID, PlaygroundTypes.PLAYGROUND_ID)
	inst:SetAttribute(ATTR.SLIDE_SPEED_MPS, 9.5)
end

-- 성을 반 바퀴 넘게 감아 내려오는 용. 꼬리에서 타서 입으로 나온다
local function dragon(model: Model): string
	local id = "SkyDragonSlide"
	local m = Instance.new("Model")
	m.Name = id
	m.Parent = model
	local N = 40
	local line: { Vector3 } = {}
	for i = 0, N do
		local q = i / N
		local a = math.rad(-18 - 188 * q)
		local r = 6.6 + 6 * math.sin(math.min(1, q * 1.7) * math.pi / 2)
		-- 처음엔 완만하고 끝에서 눕는다
		local drop = q * q * (3 - 2 * q) * 0.45 + q * 0.55
		table.insert(
			line,
			V(math.cos(a) * r * 0.76, FLOOR - 0.05 - (FLOOR - 0.65) * drop, math.sin(a) * r)
		)
	end
	for i = 1, N do
		local a, b = line[i], line[i + 1]
		local len = (b - a).Magnitude + 0.12
		local at = CFrame.lookAt((a + b) / 2, b)
		local c = DRAGON[i % 2 + 1]
		part(m, "DragonBelly", V(1.5, 0.16, len), at * CFrame.new(0, -0.1, 0), rgb(255, 226, 120)).CanCollide =
			true
		for _, s in { -1, 1 } do
			local side = part(
				m,
				"DragonSide",
				V(0.16, 0.85, len),
				at * CFrame.new(s * 0.82, 0.22, 0) * CFrame.Angles(0, 0, s * -0.22),
				c
			)
			side.CastShadow = false
		end
		if i % 2 == 0 and i < N - 2 then
			for _, s in { -1, 1 } do
				local spike = Instance.new("WedgePart")
				spike.Name = "DragonSpike"
				spike.Size = V(0.14, 0.55, 0.6) * SPM
				spike.CFrame = studs(base * at * CFrame.new(s * 0.94, 0.85, 0))
				spike.Color = RAINBOW[(i // 2) % 6 + 1]
				spike.Material = PLASTIC
				spike.Anchored, spike.CanCollide, spike.CanTouch = true, false, false
				spike:SetAttribute(ATTR.ROLE, PlaygroundTypes.ROLES.EQUIP)
				spike.Parent = m
				count += 1
			end
		end
		-- 받침
		if i % 6 == 0 and a.Y > 2 then
			post(m, "DragonPost", V(a.X, a.Y - 0.2, a.Z), V(a.X, 0, a.Z), 0.3, WHITE)
		end
	end
	-- 머리: 미끄럼 끝을 덮는 큰 입
	local tip = line[N + 1]
	local dir = (line[N + 1] - line[N]) * V(1, 0, 1)
	local head = CFrame.lookAt(tip, tip + dir)
	part(m, "DragonJaw", V(2.6, 0.35, 2.4), head * CFrame.new(0, -0.38, -0.3), DRAGON[1])
	part(m, "DragonHead", V(2.7, 1.1, 2.2), head * CFrame.new(0, 2.15, 0.1), DRAGON[2])
	part(m, "DragonSnout", V(2.2, 0.7, 1.5), head * CFrame.new(0, 1.95, -1.6), DRAGON[1])
	for _, s in { -1, 1 } do
		part(m, "DragonCheek", V(0.3, 1.9, 2.1), head * CFrame.new(s * 1.3, 0.85, 0.1), DRAGON[1])
		part(
			m,
			"DragonEye",
			V(0.95, 0.95, 0.95),
			head * CFrame.new(s * 0.8, 2.95, -0.4),
			WHITE,
			Enum.PartType.Ball
		)
		part(
			m,
			"DragonPupil",
			V(0.45, 0.45, 0.45),
			head * CFrame.new(s * 0.84, 3.0, -0.78),
			rgb(24, 24, 30),
			Enum.PartType.Ball
		)
		part(
			m,
			"DragonNostril",
			V(0.25, 0.25, 0.25),
			head * CFrame.new(s * 0.45, 2.25, -2.32),
			rgb(20, 90, 48),
			Enum.PartType.Ball
		)
		post(
			m,
			"DragonHorn",
			(head * CFrame.new(s * 0.9, 2.6, 0.7)).Position,
			(head * CFrame.new(s * 1.5, 4, 1.4)).Position,
			0.3,
			GOLD
		)
		for t = 0, 2 do
			part(
				m,
				"DragonTooth",
				V(0.2, 0.34, 0.2),
				head * CFrame.new(s * (0.4 + t * 0.32), 1.5, -2.15 + t * 0.25),
				WHITE
			).CanCollide =
				false
		end
	end

	-- 미끄럼틀 공용 약속
	tag(m, id)
	local hidden = function(name: string, size: Vector3, at: Vector3): Part
		local p = part(m, name, size, CFrame.new(at), GOLD)
		p.Transparency = 1
		p.CanCollide = false
		tag(p, id)
		return p
	end
	local trigger =
		hidden(NAMES.TRIGGER, V(1.5, 1.3, 1.5), V(HALF_X - 0.7, FLOOR + 0.8, line[1].Z + 0.1))
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlayPrompt"
	prompt.ObjectText = "용 미끄럼틀"
	prompt.ActionText = "타기"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = trigger
	local touch = hidden(NAMES.TOUCH_PAD, V(0.8, 1.2, 1.5), line[2] + V(0, 0.7, 0))
	touch.CanTouch = true
	local host = hidden(NAMES.WAYPOINTS_HOST, V(0.2, 0.2, 0.2), line[1])
	for i, p in line do
		local at = Instance.new("Attachment")
		at.Name = string.format("%s%02d", NAMES.WAYPOINT_PREFIX, i)
		at.Parent = host
		local to = line[math.min(i + 1, #line)] - line[math.max(i - 1, 1)]
		at.WorldCFrame = studs(base * CFrame.lookAt(p, p + to))
	end
	local out = tip + dir.Unit * 3.6
	local exit = part(m, NAMES.EXIT_PAD, V(2.6, 0.04, 2.6), CFrame.new(out.X, 0.02, out.Z), GOLD)
	exit:SetAttribute(ATTR.ROLE, PlaygroundTypes.ROLES.EPDM)
	tag(exit, id)
	exit:SetAttribute(ATTR.ROLE, PlaygroundTypes.ROLES.EPDM)
	return id
end

local function gate(model: Model, layout: PlaygroundTypes.ParkZoneLayout)
	local m = Instance.new("Model")
	m.Name = "RainbowGate"
	m.Parent = model
	local g = layout.northGate
	local at = CFrame.new(g.x, 0, g.z)
		* CFrame.Angles(0, math.rad(layout.parcelRotY), 0)
		* CFrame.new(0, 0, 1.6)
	local keep = base
	base = at
	for ring, color in RAINBOW do
		local r = 6.6 - (ring - 1) * 0.5
		local n = 14
		for i = 0, n - 1 do
			local a, b = math.pi * i / n, math.pi * (i + 1) / n
			local pa, pb =
				V(math.cos(a) * r * 0.75, math.sin(a) * r, 0),
				V(math.cos(b) * r * 0.75, math.sin(b) * r, 0)
			local p = part(
				m,
				"Rainbow",
				V(0.5, 0.52, (pb - pa).Magnitude + 0.12),
				CFrame.lookAt((pa + pb) / 2, pb),
				color
			)
			p.CastShadow = ring == 1
		end
	end
	for _, s in { -1, 1 } do
		for i, c in { V(0, 0.5, 0), V(0.9, 0.35, 0.2), V(-0.8, 0.4, 0.1) } do
			local d = 1.7 - i * 0.2
			part(
				m,
				"Cloud",
				V(d, d, d),
				CFrame.new(V(s * 4.1, 0, 0) + c),
				WHITE,
				Enum.PartType.Ball
			)
		end
	end
	base = keep
end

local function sweets(model: Model, world: (number, number) -> (number, number))
	local m = Instance.new("Model")
	m.Name = "GiantSweets"
	m.Parent = model
	local keep = base
	-- 막대 사탕: 공원 안쪽 좌표(m)
	for i, s in { { 18.5, 12, 5.2 }, { 14.2, 27.5, 4.4 }, { 24.5, 47.5, 5 }, { 29, 52, 4.2 } } do
		local x, z = world(s[1], s[2])
		base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(20 * i), 0)
		post(m, "CandyStick", V(0, 0, 0), V(0, s[3], 0), 0.22, WHITE)
		for k = 0, 3 do
			local d = 2.6 - k * 0.65
			local disc = part(
				m,
				"CandyDisc",
				V(0.4 + k * 0.05, d, d),
				CFrame.new(0, s[3] + 1, 0) * CFrame.Angles(0, math.pi / 2, 0),
				if k % 2 == 0 then RAINBOW[(i + k) % 6 + 1] else WHITE,
				Enum.PartType.Cylinder
			)
			disc.CanCollide = false
		end
	end
	-- 줄에 매인 큰 풍선
	for i, s in
		{
			{ 24, 50.5, 9.5, 3 },
			{ 27.2, 49, 12, 3.6 },
			{ 26, 53.5, 7.4, 2.6 },
			{ 4.5, 4, 9, 3 },
			{ 7, 2.8, 11.6, 3.4 },
		}
	do
		local x, z = world(s[1], s[2])
		base = CFrame.new(x, 0, z)
		post(m, "BalloonString", V(0, 0, 0), V(0, s[3], 0), 0.05, WHITE).CanCollide = false
		local b = part(
			m,
			"Balloon",
			V(s[4], s[4], s[4]),
			CFrame.new(0, s[3] + s[4] / 2, 0),
			RAINBOW[i % 6 + 1],
			Enum.PartType.Ball
		)
		b.Reflectance = 0.08
		b.CanCollide = false
	end
	base = keep
end

function SkyCastle.build(
	parent: Instance,
	layout: PlaygroundTypes.ParkZoneLayout,
	localToWorld: (number, number) -> (number, number)
): PlaygroundTypes.EquipBuildResult
	count = 0
	local zone = layout.castleZone
	base = CFrame.new(zone.cx, 0.12, zone.cz) * CFrame.Angles(0, math.rad(zone.rotationY), 0)
	castle(parent :: Model)
	launcher(parent :: Model)
	local id = dragon(parent :: Model)
	gate(parent :: Model, layout)
	sweets(parent :: Model, localToWorld)
	return { parts = count, equipmentIds = { id } }
end

return SkyCastle
