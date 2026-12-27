--!strict
-- 밤하늘의 운석. 떨어질 자리와 때를 서버가 정하고, 피해 목록을 아침까지 들고 있다가 늦게 온 플레이어에게도 보낸다.
-- 지도의 부품은 건드리지 않는다. 부서진 모습은 각 화면에서만 만들므로 아침에 정확히 원래대로 돌아간다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)

local SPM = Config.StudsPerMeter
local MeteorService = {}

type Meteor = {
	id: number,
	to: Vector3,
	from: Vector3,
	size: number,
	landAt: number,
	hits: number,
	need: number,
	helpers: { [Player]: boolean },
}
type Hooks = {
	hurtNear: (Vector3, number) -> (),
	floatNear: (Vector3, number) -> (),
	award: (Player, number) -> (),
}

local event: RemoteEvent
local hooks: Hooks
local falling: { [number]: Meteor } = {}
local damage: { { any } } = {}
local nextId = 0
local nextAt = 0
local arenaAt: { [number]: number } = {} -- 다른 맵에 다음 운석이 떨어질 때
local shower = 0
local showerDone = false
local town = 0
local random = Random.new()
local params = RaycastParams.new()
params.RespectCanCollide = true

-- arena: 다른 맵의 운석. 사람과 좀비는 맞지만 부서진 자리는 남기지 않는다.
local function launch(center: Vector3, arena: boolean?)
	-- 하늘 한쪽에서 비스듬히 내려온다
	local a = random:NextNumber(0, math.pi * 2)
	local r = random:NextNumber(12, if arena then 60 else 95) * SPM
	local ground = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
	ground = Vector3.new(ground.X, 0, ground.Z)
	local tilt = random:NextNumber(0, math.pi * 2)
	local from = ground
		+ Vector3.new(
			math.cos(tilt) * 60 * SPM,
			random:NextNumber(125, 160) * SPM,
			math.sin(tilt) * 60 * SPM
		)
	local size = if random:NextNumber() < 0.16
		then random:NextNumber(3.2, 4.4)
		else random:NextNumber(1.5, 2.6)
	local dir = (ground - from) * 1.1
	local list = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	params.FilterDescendantsInstances = list
	-- 전선·난간·레일 같은 가는 것은 지나치고 벽·지붕·길에 떨어진다
	local hit: RaycastResult? = nil
	local start = from
	for _ = 1, 12 do
		hit = workspace:Raycast(start, from + dir - start, params)
		if not hit then
			break
		end
		local s = (hit.Instance :: BasePart).Size
		local sorted = { s.X, s.Y, s.Z }
		table.sort(sorted)
		if sorted[2] > 1.4 * SPM then
			break
		end
		table.insert(list, hit.Instance)
		params.FilterDescendantsInstances = list
		start = hit.Position
		hit = nil
	end
	if not hit then
		return
	end
	local flight = random:NextNumber(4, 5)
	nextId += 1
	local m: Meteor = {
		id = nextId,
		from = from,
		to = hit.Position,
		size = size,
		landAt = os.clock() + flight,
		hits = 0,
		need = math.ceil(size * 3),
		helpers = {},
	}
	-- 운동장 돔이 막는 운석: 돔에 부딪혀 불꽃놀이처럼 흩어진다
	local safe = Rules.isSafe(hit.Position, 1.02)
	if safe then
		local step = (m.to - from) / 60
		for i = 1, 60 do
			if Rules.isSafe(from + step * i) then
				m.to = from + step * i
				break
			end
		end
	end
	falling[m.id] = m
	event:FireAllClients("meteor", m.id, from, m.to, size, flight, safe)
	task.delay(flight, function()
		if falling[m.id] ~= m then
			return
		end
		falling[m.id] = nil
		if safe then
			event:FireAllClients("impact", m.id, m.to, hit.Normal, size, "dome", 0)
			return
		end
		if arena then
			event:FireAllClients("impact", m.id, m.to, hit.Normal, size, "dome", 0)
			hooks.hurtNear(m.to, (1.6 + size * 0.8) * SPM)
			hooks.floatNear(m.to, (2.5 + size) * SPM)
			return
		end
		local kind = if hit.Normal.Y > 0.7 and hit.Position.Y < 1.2 * SPM
			then "road"
			else "building"
		local entry = { m.id, m.to, hit.Normal, size, kind, random:NextInteger(1, 1e6) }
		table.insert(damage, entry)
		town = math.min(100, town + size * 0.35)
		workspace:SetAttribute("TownDamage", math.floor(town))
		event:FireAllClients("impact", table.unpack(entry))
		hooks.hurtNear(m.to, (1.6 + size * 0.8) * SPM)
		hooks.floatNear(m.to, (2.5 + size) * SPM)
	end)
end

function MeteorService.onHit(player: Player, id: number)
	local m = falling[id]
	if not m then
		return
	end
	m.hits += 1
	m.helpers[player] = true
	if m.hits >= m.need then
		falling[id] = nil
		event:FireAllClients("burst", id)
		for helper in m.helpers do
			hooks.award(helper, 40)
		end
	end
end

function MeteorService.step(wave: number, centers: { Vector3 })
	local now = os.clock()
	if #centers == 0 or now < nextAt then
		return
	end
	if wave == 3 and not showerDone then
		showerDone = true
		shower = 14
		event:FireAllClients("shower")
		nextAt = now + 3
		return
	end
	launch(centers[random:NextInteger(1, #centers)])
	if shower > 0 then
		shower -= 1
		nextAt = now + random:NextNumber(0.5, 1.1)
	else
		nextAt = now
			+ random:NextNumber(0.7, 1.3)
				* (if wave == 1 then 20 elseif wave == 2 then 14 else 10)
	end
end

function MeteorService.stepArena(map: number)
	local now = os.clock()
	local every = Maps.LIST[map].rocks
	if not arenaAt[map] or now - arenaAt[map] > every * 2 then
		arenaAt[map] = now + every
	elseif now >= arenaAt[map] then
		arenaAt[map] = now + every * random:NextNumber(0.7, 1.3)
		launch(Maps.LIST[map].center, true)
	end
end

function MeteorService.beginNight()
	table.clear(falling)
	table.clear(damage)
	town, shower, showerDone = 0, 0, false
	nextAt = os.clock() + 12
	workspace:SetAttribute("TownDamage", 0)
end

function MeteorService.endNight()
	table.clear(falling)
	table.clear(damage)
end

-- 밤 중간에 들어온 플레이어에게 지금까지의 피해를 보낸다
function MeteorService.greet(player: Player)
	if #damage > 0 then
		event:FireClient(player, "damage", damage)
	end
end

function MeteorService.start(e: RemoteEvent, h: Hooks)
	event, hooks = e, h
	workspace:SetAttribute("TownDamage", 0)
end

return MeteorService
