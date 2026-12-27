--!strict
-- 서버가 보내는 좀비의 자리로 이 화면의 좀비를 움직인다. 다 덮인 좀비는 방울에 싸여 하늘로 떠올라 터진다.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Fx = require(script.Parent.Fx)
local Sounds = require(script.Parent.Sounds)
local ZombieModel = require(script.Parent.ZombieModel)

local SPM = Config.StudsPerMeter
local FAR = 70 * SPM
local FLOAT_TIME = 5

local Zombies = {}

export type Actor = {
	id: number,
	kind: number,
	body: ZombieModel.Body,
	pos: Vector3,
	goal: Vector3,
	yaw: number,
	pace: number,
	clock: number,
	wrap: number,
	seenAt: number,
	floatAt: number?,
	spin: number,
	wobble: number,
	push: Vector3,
	hold: number, -- 맞은 순간 멈칫하는 끝 시각
}

local actors: { [number]: Actor } = {}
local floating: { Actor } = {}
local holder: Folder
local popper: Part
local moveParts: { BasePart } = {}
local moveCFrames: { CFrame } = {}
local frame = 0

local function bubbleOn(a: Actor)
	local b = a.body.bubble
	if not b then
		b = Instance.new("Part")
		local p = b :: Part
		p.Name = "Bubble"
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Parent = a.body.folder
		a.body.bubble = p
	end
	local p = b :: Part
	local s = Rules.KINDS[a.kind].scale
	local full = 8.6 * s
	p.Size = Vector3.one * full * (0.72 + 0.28 * a.wrap)
	p.Transparency = 0.95 - 0.17 * a.wrap
	p.Color = Color3.fromHSV((a.id * 0.13 + a.wrap * 0.6) % 1, 0.42, 1)
end

local function pop(p: Vector3, scale: number)
	popper.CFrame = CFrame.new(p)
	local burst = popper:FindFirstChildOfClass("ParticleEmitter")
	if burst then
		burst.Speed = NumberRange.new(10 * scale, 26 * scale)
		burst:Emit(math.floor(26 * scale))
	end
	Sounds.at("pop", p, 1.4 / scale)
end

local function destroy(a: Actor)
	a.body.folder:Destroy()
end

local sin, cos, rad = math.sin, math.cos, math.rad

-- 걷는 모양(gait)마다 관절을 돌린다. 돌려주는 값은 몸 전체의 들림과 기울기.
local function pose(a: Actor, flying: boolean): CFrame
	local g = a.body.groups
	local k = Rules.KINDS[a.kind]
	local t = a.clock
	local stride = if flying then 1 else math.clamp(a.pace / 6, 0.15, 1)
	local swing = sin(t * 7) * 0.75 * stride
	local lift, roll, pitch = math.abs(sin(t * 7)) * 0.16, sin(t * 3.5) * 0.09, 0
	g.legL.turn = CFrame.Angles(swing, 0, 0)
	g.legR.turn = CFrame.Angles(-swing, 0, 0)
	-- 좀비답게 앞으로 뻗은 팔이 따로 논다
	g.armL.turn = CFrame.Angles(rad(78) + sin(t * 4.1) * 0.22, 0, 0.1)
	g.armR.turn = CFrame.Angles(rad(86) + sin(t * 3.7 + 1) * 0.22, 0, -0.1)
	g.head.turn = CFrame.Angles(sin(t * 2.3) * 0.12, sin(t * 1.3) * 0.3, sin(t * 3.5 + 0.6) * 0.22)
	g.root.turn = CFrame.identity
	local gait = k.gait
	if flying then
		g.legL.turn = CFrame.Angles(sin(t * 16) * 0.9, 0, -0.35)
		g.legR.turn = CFrame.Angles(-sin(t * 16) * 0.9, 0, 0.35)
		g.armL.turn = CFrame.Angles(0, 0, -1.9 + sin(t * 18) * 0.7)
		g.armR.turn = CFrame.Angles(0, 0, 1.9 - sin(t * 18) * 0.7)
		return CFrame.identity
	elseif gait == "run" then
		pitch = -0.22
		g.armL.turn = CFrame.Angles(1.2 - swing * 1.3, 0, 0)
		g.armR.turn = CFrame.Angles(1.2 + swing * 1.3, 0, 0)
	elseif gait == "stomp" then
		roll = sin(t * 3.5) * 0.22
		lift = math.max(0, sin(t * 7)) * 0.3
		g.armL.turn = CFrame.Angles(0, 0, -0.7)
		g.armR.turn = CFrame.Angles(rad(150), 0, 0.2)
	elseif gait == "tiptoe" then
		lift = 0.25 + math.abs(sin(t * 5)) * 0.3
		g.armR.turn = CFrame.Angles(rad(92), 0, 0)
		g.armL.turn = CFrame.Angles(0.3, 0, -1.2)
	elseif gait == "hop" then
		lift = math.abs(sin(t * 5)) * 2.4
		local w = t * 10
		g.legL.turn, g.legR.turn = CFrame.Angles(0.25, 0, 0), CFrame.Angles(0.25, 0, 0)
		g.armL.turn = CFrame.Angles(cos(w) * 0.5, 0, -1.3 + sin(w) * 0.3)
		g.armR.turn = CFrame.Angles(cos(w) * 0.5, 0, 1.3 - sin(w) * 0.3)
	elseif gait == "bob" then
		lift = 1.4 + sin(t * 2.4) * 0.9
		roll = sin(t * 1.7) * 0.2
		g.legL.turn, g.legR.turn =
			CFrame.Angles(sin(t * 3) * 0.4, 0, -0.2), CFrame.Angles(-sin(t * 3) * 0.4, 0, 0.2)
	elseif gait == "burst" then
		pitch = if a.pace > 10 then -0.45 else 0.1
	elseif gait == "dance" then
		roll = sin(t * 2.6) * 0.28
		lift = math.abs(sin(t * 5.2)) * 0.7
		g.armL.turn = CFrame.Angles(0, 0, -1.5 + sin(t * 2.6) * 0.9)
		g.armR.turn = CFrame.Angles(0, 0, 1.5 + sin(t * 2.6) * 0.9)
		g.head.turn = CFrame.Angles(0.12, sin(t * 2.6) * 0.6, sin(t * 5.2) * 0.2)
	elseif gait == "star" then
		-- 옆돌기
		g.armL.turn, g.armR.turn = CFrame.Angles(0, 0, -2.5), CFrame.Angles(0, 0, 2.5)
		g.legL.turn, g.legR.turn = CFrame.Angles(0, 0, -0.5), CFrame.Angles(0, 0, 0.5)
		local s = k.scale
		return CFrame.new(0, 3 * s, 0) * CFrame.Angles(0, 0, t * 4.5) * CFrame.new(0, -3 * s, 0)
	end
	return CFrame.new(0, lift * k.scale, 0) * CFrame.Angles(pitch, 0, roll)
end

local function place(a: Actor, root: CFrame, flying: boolean)
	local base = root * pose(a, flying)
	local cached: { [any]: CFrame } = {}
	for _, g in a.body.groups do
		cached[g] = base * g.pivot * g.turn
	end
	-- 머리와 팔은 몸통의 기울기를 따른다
	local n = #moveParts
	-- 찌그러짐: 부품 사이 거리만 눌렀다 편다
	local w = if flying then 0 else math.sin(a.wobble * math.pi) * 0.3
	local squash = Vector3.new(1 + w, 1 - w, 1 + w)
	local inverse = root:Inverse()
	for i, p in a.body.parts do
		n += 1
		moveParts[n] = p
		local cf = cached[a.body.owner[i]] * a.body.rest[i]
		if w > 0.01 then
			local offset = (inverse * cf).Position
			cf += root:VectorToWorldSpace(offset * squash - offset)
		end
		moveCFrames[n] = cf
	end
	local b = a.body.bubble
	if b then
		n += 1
		moveParts[n] = b
		moveCFrames[n] = root * CFrame.new(0, 3.1 * Rules.KINDS[a.kind].scale, 0)
	end
end

local function receive(buf: buffer, n: number)
	local now = os.clock()
	for i = 0, n - 1 do
		local o = i * Rules.PACK
		local id, kind = buffer.readu16(buf, o), buffer.readu8(buf, o + 2)
		local pos = Vector3.new(
			buffer.readi16(buf, o + 4) / 10,
			buffer.readi16(buf, o + 6) / 50,
			buffer.readi16(buf, o + 8) / 10
		)
		local a = actors[id]
		if a and a.kind ~= kind then
			destroy(a)
			a = nil :: any
		end
		if not a then
			local spec = Rules.KINDS[kind]
			if not spec then
				continue
			end
			a = {
				id = id,
				kind = kind,
				body = ZombieModel.create(kind, id, spec.scale, holder),
				pos = pos,
				goal = pos,
				yaw = 0,
				pace = 0,
				clock = id * 0.7,
				wrap = 0,
				seenAt = now,
				floatAt = nil,
				spin = 0,
				wobble = 0,
				push = Vector3.zero,
				hold = 0,
			}
			actors[id] = a
		end
		a.goal = pos
		a.seenAt = now
		local wrap = buffer.readu8(buf, o + 3) / 255
		if wrap ~= a.wrap then
			a.wrap = wrap
			bubbleOn(a)
		end
	end
end

-- 떠오를 때 머리 위로 튀는 점수
local function popup(p: Vector3, words: string, color: Color3)
	local spot = Instance.new("Attachment")
	spot.WorldPosition = p
	spot.Parent = popper
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(170, 50)
	board.LightInfluence = 0
	board.AlwaysOnTop = true
	board.Adornee = spot
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Theme.FONT
	l.TextSize = 30
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.25
	l.Text = words
	l.Parent = board
	board.Parent = spot
	TweenService:Create(
		board,
		TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffset = Vector3.new(0, 5, 0) }
	):Play()
	TweenService:Create(
		l,
		TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	Debris:AddItem(spot, 1)
end

local function float(id: number, kind: number, mine: boolean?)
	local a = actors[id]
	if not a then
		return
	end
	actors[id] = nil
	a.wrap = 1
	bubbleOn(a)
	a.floatAt = os.clock()
	a.spin = if id % 2 == 0 then 1 else -1
	table.insert(floating, a)
	Sounds.at("float", a.pos, if Rules.isBoss(kind) then 0.6 else 1)
	local s = Rules.KINDS[kind].scale
	local chest = a.pos + Vector3.new(0, 3 * s, 0)
	Fx.burst("splash", chest, nil, 70)
	Fx.ring(
		a.pos + Vector3.new(0, 0.4, 0),
		Vector3.yAxis,
		2,
		22 * s,
		0.55,
		Color3.fromHSV(id * 0.13 % 1, 0.6, 1)
	)
	if mine then
		popup(
			chest + Vector3.new(0, 3 * s, 0),
			"+"
				.. Rules.KINDS[kind].points
					* Maps.of(Players.LocalPlayer:GetAttribute("NightMap")).points,
			Color3.fromHSV(id * 0.13 % 1, 0.45, 1)
		)
	end
end

function Zombies.dawn()
	for id, a in actors do
		float(id, a.kind)
	end
end

-- 방울이 a 에서 b 로 가는 동안 스친 좀비
-- skip: 이미 꿰뚫은 좀비
function Zombies.hitTest(
	from: Vector3,
	to: Vector3,
	radius: number,
	skip: { [number]: boolean }?
): Actor?
	local best, bestT = nil, 2
	local d = to - from
	local dd = math.max(d:Dot(d), 1e-6)
	for _, a in actors do
		if skip and skip[a.id] then
			continue
		end
		local s = Rules.KINDS[a.kind].scale
		local c = a.pos + Vector3.new(0, 3 * s, 0)
		local t = math.clamp((c - from):Dot(d) / dd, 0, 1)
		if t < bestT and (from + d * t - c).Magnitude < 2.6 * s + radius then
			best, bestT = a, t
		end
	end
	return best
end

-- 조준선에 가장 가까운 좀비의 가슴(조준 도움). 좌우는 가려 겨누고, 위아래는 넉넉히 도와준다.
local TALL = 0.3 -- 위아래로 어긋난 각은 이만큼만 셈한다
function Zombies.aim(origin: Vector3, dir: Vector3, angle: number, range: number): Vector3?
	local best, bestA = nil, angle
	for _, a in actors do
		local c = a.pos + Vector3.new(0, 3 * Rules.KINDS[a.kind].scale, 0)
		local d = c - origin
		if d.Magnitude < range then
			-- 몸통 어디를 가리켜도 맞는다
			local body = math.atan(2.6 * Rules.KINDS[a.kind].scale / math.max(d.Magnitude, 1))
			local side = Vector3.new(d.X, 0, d.Z):Angle(Vector3.new(dir.X, 0, dir.Z))
			local rise = math.abs(math.asin(d.Unit.Y) - math.asin(dir.Y))
			local w = math.max(0, side - body)
				+ math.max(0, rise - body) * TALL
				+ d.Magnitude * 1e-5
			if w < bestA then
				best, bestA = c, w
			end
		end
	end
	return best
end

-- 맞은 순간: 색이 번쩍이고, 납작하게 찌그러졌다 펴지며 뒤로 밀린다
local flashes: { Highlight } = {}
local flashTurn = 0
function Zombies.nudge(a: Actor, dir: Vector3, color: Color3)
	-- 아주 잠깐 멈칫한다(연달아 맞아도 얼어붙지는 않게)
	if os.clock() > a.hold + 0.16 then
		a.hold = os.clock() + 0.07
	end
	a.wobble = 1
	a.push = Vector3.new(dir.X, 0, dir.Z) * 2.6 / Rules.KINDS[a.kind].scale
	flashTurn = flashTurn % 8 + 1
	local h = flashes[flashTurn]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = workspace
		flashes[flashTurn] = h
	end
	h.Adornee = a.body.folder
	h.FillColor = color
	h.OutlineColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.15
	h.OutlineTransparency = 0
	h.Enabled = true
	TweenService:Create(h, TweenInfo.new(0.24), { FillTransparency = 1, OutlineTransparency = 1 })
		:Play()
end

-- 가장 가까운 좀비 쪽(거리의 사람들이 달아날 때 쓴다)
function Zombies.nearest(p: Vector3, range: number): Vector3?
	local best, bestD = nil, range
	for _, a in actors do
		local d = (a.pos - p).Magnitude
		if d < bestD then
			best, bestD = a.pos, d
		end
	end
	return best
end

-- 둘레 range 안에서 가장 가까운 좀비(번호, 가슴 자리)
function Zombies.around(
	p: Vector3,
	range: number,
	skip: { [number]: boolean }?
): (number?, Vector3?)
	local best, at, bestD = nil, nil, range
	for _, a in actors do
		if skip and skip[a.id] then
			continue
		end
		local c = a.pos + Vector3.new(0, 3 * Rules.KINDS[a.kind].scale, 0)
		local d = (c - p).Magnitude
		if d < bestD then
			best, at, bestD = a.id, c, d
		end
	end
	return best, at
end

-- 대왕이 구르기 전에 납작 움츠린다
function Zombies.crouch(id: number)
	local a = actors[id]
	if a then
		a.wobble = 3
	end
end

function Zombies.count(): (number, number)
	local n = 0
	for _ in actors do
		n += 1
	end
	return n, #floating
end

local groanAt = 0

local function step(dt: number)
	frame += 1
	table.clear(moveParts)
	table.clear(moveCFrames)
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	local now = os.clock()
	local nearest: Actor?, nearD = nil, math.huge
	for id, a in actors do
		if now - a.seenAt > 1.5 then
			actors[id] = nil
			destroy(a)
			continue
		end
		local still = now < a.hold
		local d = a.goal - a.pos
		local k = if still then 0 else 1 - math.exp(-9 * dt)
		if d.Magnitude > 30 then
			k = 1
		end
		a.pos += d * k
		local flat = Vector3.new(d.X, 0, d.Z).Magnitude
		a.pace += (flat * 9 - a.pace) * math.min(1, dt * 6)
		if not still then
			a.clock += dt * (0.55 + math.clamp(a.pace / 12, 0, 0.9))
		end
		if flat > 0.12 then
			local want = math.atan2(-d.X, -d.Z)
			a.yaw += ((want - a.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 7)
		end
		a.wobble = math.max(0, a.wobble - dt * 4)
		a.push *= math.exp(-7 * dt)
		local away = (a.pos - eye).Magnitude
		if away < nearD then
			nearest, nearD = a, away
		end
		if away < FAR * 0.5 or (frame + id) % (if away < FAR then 2 else 4) == 0 then
			local shake = CFrame.Angles(0, 0, math.sin(now * 40) * 0.12 * a.wobble)
			place(a, CFrame.new(a.pos + a.push) * CFrame.Angles(0, a.yaw, 0) * shake, false)
		end
	end
	for i = #floating, 1, -1 do
		local a = floating[i]
		local t = now - (a.floatAt :: number)
		a.clock += dt
		local s = Rules.KINDS[a.kind].scale
		local p = a.pos
			+ Vector3.new(
				math.sin(t * 1.9 + a.id) * 1.6,
				t * 2.5 + t * t * 2.4,
				math.cos(t * 1.4 + a.id) * 1.6
			)
		if t > FLOAT_TIME then
			pop(p + Vector3.new(0, 3 * s, 0), s)
			destroy(a)
			table.remove(floating, i)
		else
			local mid = CFrame.new(0, 3.1 * s, 0)
			place(
				a,
				CFrame.new(p)
					* mid
					* CFrame.Angles(math.sin(t * 1.5) * 0.5, a.yaw + t * a.spin * 1.8, t * a.spin)
					* mid:Inverse(),
				true
			)
			if a.body.bubble then
				a.body.bubble.Color = Color3.fromHSV((t * 0.35 + a.id * 0.13) % 1, 0.4, 1)
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if nearest and nearD < 26 * SPM and now > groanAt then
		groanAt = now + math.random(25, 60) / 10
		Sounds.at("groan", nearest.pos, 0.8 + (nearest.id % 7) * 0.1)
	end
end

function Zombies.start(event: RemoteEvent, feed: UnreliableRemoteEvent)
	holder = Instance.new("Folder")
	holder.Name = "NightZombies"
	holder.Parent = workspace
	popper = Instance.new("Part")
	popper.Name = "BubblePop"
	popper.Anchored = true
	popper.CanCollide = false
	popper.CanQuery = false
	popper.CanTouch = false
	popper.Transparency = 1
	popper.Size = Vector3.one
	local burst = Instance.new("ParticleEmitter")
	burst.Enabled = false
	burst.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	burst.Lifetime = NumberRange.new(0.5, 1.1)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Drag = 3
	burst.LightEmission = 0.8
	burst.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0) })
	burst.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 170)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 220, 90)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(110, 230, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 140, 255)),
	})
	burst.Parent = popper
	popper.Parent = holder

	feed.OnClientEvent:Connect(function(action: string, a: any, n: any)
		if action == "z" then
			receive(a, n)
		end
	end)
	event.OnClientEvent:Connect(function(action: string, id: any, kind: any, _: any, byUser: any)
		if action == "float" then
			float(id, kind, byUser == Players.LocalPlayer.UserId)
		elseif action == "stomp" then
			Zombies.crouch(id)
		elseif action == "dawn" then
			Zombies.dawn()
		end
	end)
	RunService.RenderStepped:Connect(step)
	Players.LocalPlayer:SetAttribute("NightZombiesReady", true)
end

return Zombies
