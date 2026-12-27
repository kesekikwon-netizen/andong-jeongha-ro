--!strict
-- 떨어지는 운석. 꼬리를 끌며 내려오고, 떨어질 자리에는 경고 고리가 좁혀 든다. 방울총으로 공중에서 터뜨릴 수 있다.

local RunService = game:GetService("RunService")

local Damage = require(script.Parent.Damage)
local Fx = require(script.Parent.Fx)
local Sounds = require(script.Parent.Sounds)

local Sky = {}

export type Meteor = {
	id: number,
	from: Vector3,
	to: Vector3,
	size: number,
	born: number,
	flight: number,
	rock: Part,
	mark: { BasePart },
	pos: Vector3,
	whistled: boolean,
	safe: boolean,
}

local falling: { [number]: Meteor } = {}
local holder: Folder

local function glow(
	parent: Instance,
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	clear: number
): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.Transparency = clear
	p.Parent = parent
	return p
end

local function clear(m: Meteor)
	falling[m.id] = nil
	for _, p in m.mark do
		p:Destroy()
	end
	-- 꼬리가 사라질 때까지 잠깐 남긴다
	m.rock.Transparency = 1
	for _, d in m.rock:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Trail") then
			d.Enabled = false
		elseif d:IsA("PointLight") then
			d:Destroy()
		end
	end
	task.delay(1.6, function()
		m.rock:Destroy()
	end)
end

local function add(
	id: number,
	from: Vector3,
	to: Vector3,
	size: number,
	flight: number,
	safe: boolean
)
	local rock =
		glow(holder, Enum.PartType.Ball, Vector3.one * size * 2.1, Color3.fromRGB(255, 132, 52), 0)
	rock.CFrame = CFrame.new(from)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, size, 0), Vector3.new(0, -size, 0)
	a0.Parent, a1.Parent = rock, rock
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.FaceCamera = true
	trail.Lifetime = 1.3
	trail.LightEmission = 1
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 190)),
		ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 140, 60)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 60, 220)),
	})
	trail.Parent = rock
	Fx.burning(rock, size * 0.7)
	local mark = {}
	if not safe then
		for i = 0, 15 do
			mark[i + 1] = glow(
				holder,
				Enum.PartType.Block,
				Vector3.new(0.5, 0.12, 1.6),
				Color3.fromRGB(255, 70, 50),
				0.15
			)
		end
	end
	falling[id] = {
		id = id,
		from = from,
		to = to,
		size = size,
		born = os.clock(),
		flight = flight,
		rock = rock,
		mark = mark,
		pos = from,
		whistled = false,
		safe = safe,
	}
end

local function step()
	local now = os.clock()
	for _, m in falling do
		local t = (now - m.born) / m.flight
		if t > 1.25 then
			clear(m)
			continue
		end
		-- 갈수록 빨라진다
		local k = math.min(t, 1) ^ 1.5
		m.pos = m.from:Lerp(m.to, k)
		m.rock.CFrame = CFrame.lookAt(m.pos, m.to + Vector3.new(0, 0.01, 0))
			* CFrame.Angles(now * 5, now * 3, 0)
		if t > 0.5 and not m.whistled then
			m.whistled = true
			Sounds.at("fall", m.to + Vector3.new(0, 20, 0))
		end
		-- 좁혀 드는 경고 고리(지붕에 떨어질 때도 그 자리에 뜬다)
		local r = (2.2 + m.size) * 3.57 * (1.7 - 0.7 * math.min(t, 1))
		local blink = if t > 0.6 and now * 8 % 1 < 0.5 then 0.65 else 0.1
		for i, p in m.mark do
			local a = i / #m.mark * math.pi * 2 + now * 0.8
			p.CFrame = CFrame.new(m.to + Vector3.new(math.cos(a) * r, 0.25, math.sin(a) * r))
				* CFrame.Angles(0, -a, 0)
			p.Transparency = blink
		end
	end
end

function Sky.hitTest(from: Vector3, to: Vector3, radius: number): number?
	local d = to - from
	local dd = math.max(d:Dot(d), 1e-6)
	for id, m in falling do
		local t = math.clamp((m.pos - from):Dot(d) / dd, 0, 1)
		if (from + d * t - m.pos).Magnitude < m.size * 1.3 + 1.5 + radius then
			return id
		end
	end
	return nil
end

-- 움직이는 운석을 맞히도록 조금 앞을 겨눈다
function Sky.aim(
	origin: Vector3,
	dir: Vector3,
	angle: number,
	range: number,
	speed: number
): Vector3?
	local best, bestA = nil, angle
	local now = os.clock()
	for _, m in falling do
		local d = m.pos - origin
		if d.Magnitude < range then
			local w = d.Unit:Angle(dir) - math.atan(m.size * 1.3 / d.Magnitude)
			if w < bestA then
				bestA = w
				local later = math.min(1, (now - m.born + d.Magnitude / speed) / m.flight)
				best = m.from:Lerp(m.to, later ^ 1.5)
			end
		end
	end
	return best
end

function Sky.start(event: RemoteEvent)
	holder = Instance.new("Folder")
	holder.Name = "NightSky"
	holder.Parent = workspace
	event.OnClientEvent:Connect(function(action: string, ...: any)
		if action == "meteor" then
			add(...)
		elseif action == "impact" then
			local id, at, normal, size, kind, seed = ...
			local m = falling[id]
			if m then
				clear(m)
			end
			Damage.blast(at, normal, size, kind)
			if kind ~= "dome" then
				Damage.add(id, at, normal, size, kind, seed, true)
			end
		elseif action == "burst" then
			local m = falling[(...) :: number]
			if m then
				Fx.burst("splash", m.pos, nil, 120)
				Fx.burst("ember", m.pos, nil, 60)
				Fx.ring(m.pos, Vector3.yAxis, 4, 70, 0.8, Color3.fromRGB(255, 150, 210))
				Fx.flash(m.pos, Color3.fromRGB(255, 170, 220), 60, 8, 0.6)
				Sounds.at("pop", m.pos, 0.6)
				clear(m)
			end
		elseif action == "damage" then
			for _, d in (...) :: any do
				Damage.add(d[1], d[2], d[3], d[4], d[5], d[6], false)
			end
		elseif action == "dawn" then
			for _, m in falling do
				clear(m)
			end
			Damage.restore(20)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return Sky
