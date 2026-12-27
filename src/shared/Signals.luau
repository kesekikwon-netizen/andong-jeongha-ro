--!strict
-- 신호등 시간표. 서버 시각에서 바로 계산하므로 모든 사람이 같은 불을 보고, 자동차(Traffic)와 보행자(Crowd)도 같은 시간표를 읽는다.
-- 신호 함체(SignalHead)를 교차로별로 묶고, 바라보는 축으로 두 방향(A·B)을 나눈다.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Config)

local Signals = {}

local SPM = Config.StudsPerMeter
local GREEN, AMBER, CLEAR = 13, 3, 2 -- 초
local HALF = GREEN + AMBER + CLEAR
local CYCLE = HALF * 2
local JOIN = 34 -- m, 이 안의 신호는 한 교차로
local LAMP_COLORS = {
	{ on = Color3.fromRGB(255, 48, 36), off = Color3.fromRGB(62, 22, 20) },
	{ on = Color3.fromRGB(255, 176, 32), off = Color3.fromRGB(62, 48, 20) },
	{ on = Color3.fromRGB(40, 236, 120), off = Color3.fromRGB(20, 52, 34) },
}

export type Light = "red" | "amber" | "green"
type Lamp = { part: BasePart, kind: number, axis: number, walk: boolean, lit: boolean? }
type Junction = {
	at: Vector3, -- m
	dir: Vector3, -- A 방향 도로의 축
	n: number,
	shift: number,
	lamps: { Lamp },
	stops: { [number]: number },
	bars: { Vector3 }, -- 둘레 횡단보도 줄의 자리(m)
}

local junctions: { Junction } = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function axisOf(j: Junction, dir: Vector3): number
	return if math.abs(flat(dir).Unit:Dot(j.dir)) > 0.7 then 1 else 2
end

-- 한 방향의 불과, 그 불이 끝날 때까지 남은 시간
local function phase(j: Junction, axis: number, now: number): (Light, number)
	local t = (now + j.shift + (if axis == 1 then 0 else HALF)) % CYCLE
	if t < GREEN then
		return "green", GREEN - t
	elseif t < GREEN + AMBER then
		return "amber", GREEN + AMBER - t
	end
	return "red", CYCLE - t
end

local function near(p: Vector3, reach: number): Junction?
	local best: Junction?, d = nil, reach
	for _, j in junctions do
		local m = flat(j.at - p).Magnitude
		if m < d then
			best, d = j, m
		end
	end
	return best
end

-- 렌즈 색으로 적·황·녹을 가린다
local function kindOf(c: Color3): number
	local h = c:ToHSV()
	return if h < 0.05 or h > 0.95 then 1 elseif h < 0.2 then 2 else 3
end

local function collect(district: Instance, nodes: { Vector3 })
	table.clear(junctions)
	local heads: { BasePart } = {}
	local lenses: { BasePart } = {}
	local walkers: { BasePart } = {}
	local bars: { Vector3 } = {}
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") then
			local n = d.Name
			if n == "SignalHead" then
				table.insert(heads, d)
			elseif n == "SignalLamp" or string.find(n, "^SignalLens") then
				table.insert(lenses, d)
			elseif n == "PedSignalLamp" or n == "PedSignalRed" or n == "PedSignalGreen" then
				table.insert(walkers, d)
			elseif string.find(n, "^Crosswalk") then
				table.insert(bars, flat(d.Position / SPM))
			end
		end
	end
	local headDir: { [BasePart]: Vector3 } = {}
	-- 신호등이 어느 교차로 것인지는 세울 때 적어 둔다(SignalMasts)
	local function home(h: BasePart): Vector3
		local at = h:GetAttribute("Junction")
		return if typeof(at) == "Vector3" then at else flat(h.Position / SPM)
	end
	for _, h in heads do
		local p = home(h)
		-- 넓은 면이 다가오는 차를 본다
		local dir =
			flat(if h.Size.X > h.Size.Z then h.CFrame.LookVector else h.CFrame.RightVector).Unit
		headDir[h] = dir
		local j = near(p, JOIN)
		if j then
			j.at = (j.at * j.n + p) / (j.n + 1)
			j.n += 1
		else
			table.insert(junctions, {
				at = p,
				dir = dir,
				n = 1,
				shift = math.floor(math.abs(p.X * 7 + p.Z * 13)) % CYCLE,
				lamps = {},
				stops = {},
				bars = {},
			})
		end
	end
	-- 도로가 실제로 만나는 점을 가운데로 삼는다
	for _, j in junctions do
		local best, d = j.at, 24
		for _, p in nodes do
			local m = flat(p - j.at).Magnitude
			if m < d then
				best, d = flat(p), m
			end
		end
		j.at = best
		for _, p in bars do
			if (p - best).Magnitude < 26 then
				table.insert(j.bars, p)
			end
		end
	end
	local function add(j: Junction, p: BasePart, axis: number, walk: boolean)
		table.insert(j.lamps, { part = p, kind = kindOf(p.Color), axis = axis, walk = walk })
	end
	for _, l in lenses do
		for _, h in heads do
			if (h.Position - l.Position).Magnitude < 1.4 * SPM then
				local j = near(home(h), JOIN)
				if j then
					add(j, l, axisOf(j, headDir[h]), false)
				end
				break
			end
		end
	end
	for _, l in walkers do
		local j = near(flat(l.Position / SPM), JOIN)
		if j then
			-- 렌즈의 얇은 축이 길을 건너는 방향이다
			local face = if l.Size.X < l.Size.Z then l.CFrame.RightVector else l.CFrame.LookVector
			add(j, l, axisOf(j, face), true)
		end
	end
end

local function paint(now: number)
	for _, j in junctions do
		local a, leftA = phase(j, 1, now)
		local b, leftB = phase(j, 2, now)
		for _, lamp in j.lamps do
			local light = if lamp.axis == 1 then a else b
			local left = if lamp.axis == 1 then leftA else leftB
			local lit: boolean
			if lamp.walk then
				-- 보행 녹색은 나란한 차로가 녹색일 때, 마지막 4초는 깜박인다
				local go = light == "green"
				lit = if lamp.kind == 1 then not go else go and (left > 4 or left % 1 > 0.45)
			else
				lit = (lamp.kind == 1 and light == "red")
					or (lamp.kind == 2 and light == "amber")
					or (lamp.kind == 3 and light == "green")
			end
			if lit ~= lamp.lit then
				lamp.lit = lit
				local look = LAMP_COLORS[lamp.kind]
				lamp.part.Color = if lit then look.on else look.off
				lamp.part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
		end
	end
end

-- 차가 지금 정지선에서 기다려야 하는가
function Signals.mustStop(pos: Vector3, dir: Vector3, now: number): boolean
	for _, j in junctions do
		local rel = flat(j.at - pos)
		local ahead = rel:Dot(dir)
		if ahead > 4 and ahead < 34 and math.abs(rel.X * dir.Z - rel.Z * dir.X) < 9 then
			local key = math.floor(math.atan2(dir.Z, dir.X) / (math.pi / 4) + 0.5) % 8
			local stop = j.stops[key]
			if not stop then
				-- 다가오는 쪽 횡단보도 앞에서 선다. 없으면 교차로 가운데에서 12 m
				stop = 12
				for _, bar in j.bars do
					local c = bar - j.at
					local back = -c:Dot(dir)
					if back > 4 and back < 22 and math.abs(c.X * dir.Z - c.Z * dir.X) < 6 then
						stop = math.max(stop, back + 5)
					end
				end
				j.stops[key] = stop
			end
			if ahead > stop - 1.5 and ahead < stop + 4 then
				return (phase(j, axisOf(j, dir), now)) ~= "green"
			end
		end
	end
	return false
end

-- 보행자가 (x, z) 의 횡단보도를 dir 방향으로 건너기 시작해도 되는가. 신호가 없는 곳은 언제나 참
function Signals.mayWalk(at: Vector3, dir: Vector3, now: number): boolean
	local j = near(flat(at), 26)
	if not j or flat(dir).Magnitude < 0.01 then
		return true
	end
	local light, left = phase(j, axisOf(j, dir), now)
	return light == "green" and left > 5
end

function Signals.now(): number
	return Workspace:GetServerTimeNow()
end

-- nodes: 도로가 만나는 점들(m)
function Signals.start(nodes: { Vector3 })
	if RunService:IsClient() then
		task.spawn(function()
			if not game:IsLoaded() then
				game.Loaded:Wait()
			end
			collect(Workspace:WaitForChild("District"), nodes)
			local lamps = 0
			for _, j in junctions do
				lamps += #j.lamps
			end
			print(string.format("[ro] signals: %d junctions, %d lamps", #junctions, lamps))
			while true do
				paint(Signals.now())
				task.wait(0.15)
			end
		end)
	end
end

return Signals
