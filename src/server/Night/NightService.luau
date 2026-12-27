--!strict
-- "방울의 밤" 서버. 좀비의 자리와 방울 수, 점수, 하트를 서버가 정한다.
-- 좀비의 겉모습과 움직임은 각 플레이어 화면에서 만든다(client/Night/Zombies).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local DayCycle = require(ReplicatedStorage.Shared.DayCycle)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local PlayerStore = require(script.Parent.Parent.Economy.PlayerStore)
local Weapons = require(ReplicatedStorage.Shared.Night.Weapons)
local ArenaService = require(script.Parent.ArenaService)
local BubbleGunTool = require(script.Parent.BubbleGunTool)
local DuelService = require(script.Parent.DuelService)
local FieldKit = require(script.Parent.FieldKit)
local MeteorService = require(script.Parent.MeteorService)
local OutfitService = require(script.Parent.OutfitService)
local ProgressService = require(script.Parent.ProgressService)
local WalkGrid = require(script.Parent.WalkGrid)

local SPM = Config.StudsPerMeter
local TICK = 0.1
local SEND_RANGE = 130 * SPM
local SPAWN_NEAR, SPAWN_FAR = 28 * SPM, 85 * SPM
local LOSE_RANGE = 120 * SPM
local TOUCH = 1.5 * SPM
local HURT_REST = 2.6 -- 한 번 잡힌 뒤 다시 잡히기까지(초)
local CAUGHT_TIME = 3.2
local ARENA_NEAR = 16 * SPM -- 다른 맵에서 사람과 이만큼 떨어진 곳에 나온다
local LOSS = 0.1 -- 방울에 갇히면 그 밤 점수에서 흘리는 몫

local NightService = {}

type Zombie = {
	id: number,
	kind: number,
	pos: Vector3,
	heading: number,
	wrap: number,
	need: number,
	side: number,
	idle: number,
	flinch: number,
	helpers: { [Player]: boolean },
	map: number,
	pullTo: Vector3?, -- 소용돌이가 끌어당기는 곳
	pullUntil: number,
	stompAt: number, -- 대왕이 다음에 구를 때
}
type Hunter = {
	tonight: number,
	hearts: number,
	safeUntil: number,
	caught: boolean,
	tokens: number,
	tokenAt: number,
	shotAt: number,
	points: IntValue?,
	weapon: number,
	healAt: number,
	map: number,
}
-- 대왕이 구른 자리에서 퍼지는 물결
type Wave = { at: Vector3, from: number, hit: { [Player]: boolean } }

local zombies: { [number]: Zombie } = {}
local count = 0
local counts: { number } = {} -- 맵마다 나와 있는 좀비 수
local lifted: { number } = {} -- 대왕이 나온 뒤로 맵마다 띄운 수
local bossOf: { [number]: number } = {} -- 맵마다 나와 있는 대왕의 번호
local waves: { Wave } = {}
local nextId = 0
local hunters: { [Player]: Hunter } = {}
local event: RemoteEvent
local feed: UnreliableRemoteEvent
local phase: Rules.Phase = "day"
local bossOut = false
local nightAt = 0
local random = Random.new()

local function pickKind(map: number): number
	local list = Maps.LIST[map].kinds
	local total = 0
	for i, k in Rules.KINDS do
		total += if list then list[i] or 0 else k.weight
	end
	local r = random:NextNumber() * total
	for i, k in Rules.KINDS do
		local w = if list then list[i] or 0 else k.weight
		r -= w
		if r <= 0 and w > 0 then
			return i
		end
	end
	return 1
end

local function peopleIn(map: number): number
	local n = 0
	for _, h in hunters do
		if h.map == map then
			n += 1
		end
	end
	return n
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and hum and hum.Health > 0 then
		return root
	end
	return nil
end

local function spawnOne(kind: number, at: Vector3, map: number)
	nextId = nextId % 60000 + 1
	if zombies[nextId] then
		return
	end
	local need = Rules.KINDS[kind].need
	local tough = Maps.LIST[map].tough
	if Rules.isBoss(kind) then
		need *= math.sqrt(tough) * math.max(1, peopleIn(map) * 0.6)
		bossOf[map] = nextId
	else
		need *= tough
	end
	zombies[nextId] = {
		id = nextId,
		kind = kind,
		pos = at,
		heading = random:NextNumber(0, math.pi * 2),
		wrap = 0,
		need = need,
		side = random:NextNumber(-1, 1),
		idle = 0,
		flinch = 0,
		helpers = {},
		map = map,
		pullTo = nil,
		pullUntil = 0,
		stompAt = os.clock() + Rules.STOMP_EVERY,
	}
	count += 1
	counts[map] = (counts[map] or 0) + 1
end

local function remove(z: Zombie)
	if zombies[z.id] then
		zombies[z.id] = nil
		count -= 1
		counts[z.map] -= 1
		if bossOf[z.map] == z.id then
			bossOf[z.map] = nil
		end
	end
end

-- 다른 맵: 걸을 수 있는 칸 가운데 사람과 떨어진 곳
local function arenaPoint(map: number): Vector3?
	local open = ArenaService.open(map)
	if #open == 0 then
		return nil
	end
	for _ = 1, 12 do
		local c = WalkGrid.center(open[random:NextInteger(1, #open)])
		local clear = true
		for player, h in hunters do
			local root = h.map == map and rootOf(player)
			if root and (root.Position - c).Magnitude < ARENA_NEAR then
				clear = false
			end
		end
		if clear then
			return c
		end
	end
	return nil
end

-- 플레이어 둘레의 열린 길에서 한 자리를 고른다
local function spawnPoint(center: Vector3): Vector3?
	for _ = 1, 12 do
		local a, r = random:NextNumber(0, math.pi * 2), random:NextNumber(SPAWN_NEAR, SPAWN_FAR)
		local i = WalkGrid.index(center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
		if i and WalkGrid.walkable(i) then
			local c = WalkGrid.center(i)
			local clear = true
			for player in hunters do
				local root = rootOf(player)
				if root and (root.Position - c).Magnitude < SPAWN_NEAR * 0.8 then
					clear = false
				end
			end
			if clear then
				return c
			end
		end
	end
	return nil
end

local function setHearts(player: Player, h: Hunter, n: number)
	h.hearts = n
	player:SetAttribute("NightHearts", n)
end

local function arm(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not hum then
		return
	end
	local tool = char:FindFirstChild(Rules.GUN_NAME)
		or player.Backpack:FindFirstChild(Rules.GUN_NAME)
	local h = hunters[player]
	local want = if h then h.weapon else 1
	if tool and tool:GetAttribute(Weapons.ATTR) ~= want then
		tool:Destroy()
		tool = nil
	end
	if not tool then
		tool = BubbleGunTool.create(want)
		tool.Parent = player.Backpack
	end
	hum:EquipTool(tool :: Tool)
end

local function disarm(player: Player)
	for _, place in { player.Character :: any, player:FindFirstChild("Backpack") } do
		local tool = place and place:FindFirstChild(Rules.GUN_NAME)
		if tool then
			tool:Destroy()
		end
	end
end

local function award(player: Player, points: number)
	local h = hunters[player]
	if not h then
		return
	end
	h.tonight += points
	player:SetAttribute("NightScore", h.tonight)
	local profile = PlayerStore.get(player) :: any
	if profile then
		local before = Maps.rank(profile.nightPoints or 0)
		profile.nightPoints = math.max(0, (profile.nightPoints or 0) + points)
		player:SetAttribute("NightPoints", profile.nightPoints)
		local rank = Maps.rank(profile.nightPoints)
		if rank > before then
			event:FireAllClients("rank", player.DisplayName, rank, player.UserId)
		end
		PlayerStore.markDirty(player)
		if h.points then
			h.points.Value = profile.nightPoints
		end
	end
end

local function caught(player: Player, h: Hunter)
	h.caught = true
	event:FireAllClients("caught", player.UserId, CAUGHT_TIME)
	local lost = math.floor(h.tonight * LOSS)
	award(player, -lost)
	task.delay(CAUGHT_TIME, function()
		h.caught = false
		h.safeUntil = os.clock() + 3
		if player.Parent == Players then
			DuelService.clear(player)
			setHearts(player, h, Rules.HEARTS)
			local char = player.Character
			if char then
				char:PivotTo(if h.map == 1 then Rules.startCFrame() else Maps.startCFrame(h.map))
			end
		end
	end)
end

local function hurt(player: Player, h: Hunter, from: Vector3)
	h.safeUntil = os.clock() + HURT_REST
	setHearts(player, h, h.hearts - 1)
	if h.hearts <= 0 then
		caught(player, h)
	else
		event:FireClient(player, "hurt", from)
	end
end

-- 대왕의 발구르기: 움츠렸다가 땅을 구르면 둥근 물결이 퍼진다
local function stomp(z: Zombie, now: number)
	z.stompAt = now + Rules.STOMP_EVERY
	z.idle = 0
	event:FireAllClients("stomp", z.id, z.pos)
	table.insert(waves, { at = z.pos, from = now + Rules.STOMP_WARN, hit = {} })
end

type Target = { player: Player, hunter: Hunter, pos: Vector3 }

local function stepWaves(targets: { Target }, now: number)
	for i = #waves, 1, -1 do
		local w = waves[i]
		local r = (now - w.from) * Rules.STOMP_SPEED
		if r > Rules.STOMP_REACH then
			table.remove(waves, i)
		elseif r > 0 then
			for _, t in targets do
				local d = t.pos - w.at
				local flat = Vector3.new(d.X, 0, d.Z).Magnitude
				-- 서 있으면 맞고, 뛰어오르면 발밑으로 지나간다
				if
					math.abs(flat - r) < 0.9 * SPM
					and d.Y > -2
					and d.Y < 4.8
					and not w.hit[t.player]
					and now > t.hunter.safeUntil
					and not t.hunter.caught
				then
					w.hit[t.player] = true
					hurt(t.player, t.hunter, w.at)
				end
			end
		end
	end
end

local function stepZombies(dt: number, targets: { Target })
	local now = os.clock()
	stepWaves(targets, now)
	local crowded: { [number]: number } = {}
	local pace = Rules.PACE[(workspace:GetAttribute("NightWave") or 1) :: number] or 1.5
	for _, z in zombies do
		local kind = Rules.KINDS[z.kind]
		local cell = WalkGrid.index(z.pos)
		if z.pullTo and now < z.pullUntil then
			local d = z.pullTo - z.pos
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 1.5 then
				local to = z.pos + flat.Unit * math.min(flat.Magnitude, 10 * SPM * dt)
				local toCell = WalkGrid.index(to)
				if WalkGrid.walkable(toCell) then
					z.pos = Vector3.new(to.X, WalkGrid.center(toCell :: number).Y, to.Z)
				end
			end
			continue
		end
		local near: Target?, nearD = nil, math.huge
		for _, t in targets do
			local flat = Vector3.new(t.pos.X - z.pos.X, 0, t.pos.Z - z.pos.Z).Magnitude
			if flat < nearD then
				near, nearD = t, flat
			end
		end
		-- 길을 따라 다가가고, 한두 칸 앞에서야 곧장 달려든다
		local goal: Vector3? = nil
		local steps = WalkGrid.distance(cell)
		if near and steps and steps <= 1 and nearD < 5 * SPM then
			goal = near.pos
		elseif cell and steps then
			local nextCell = WalkGrid.step(cell)
			if nextCell then
				goal = WalkGrid.center(nextCell)
			end
		end
		local speed = kind.speed * SPM * pace * Maps.LIST[z.map].pace
		if kind.gait == "burst" then
			speed *= if (now + z.side * 2) % 3 < 0.8 then 2.4 else 0.7
		end
		if now < z.flinch then
			speed *= 0.25
		end
		if z.map > 1 and Rules.isBoss(z.kind) then
			if near and nearD < Rules.STOMP_REACH * 0.9 and now > z.stompAt then
				stomp(z, now)
			end
			-- 움츠리고 구르는 동안은 제자리
			if z.stompAt - now > Rules.STOMP_EVERY - Rules.STOMP_WARN - 0.4 and #waves > 0 then
				speed = 0
			end
		end
		if goal then
			local d = goal - z.pos
			-- 저마다 조금 비켜 걸어 한 줄로 서지 않는다
			z.heading = math.atan2(d.Z, d.X) + z.side * (if nearD < 5 * SPM then 0.25 else 0.5)
			z.idle = 0
		else
			z.heading += random:NextNumber(-0.25, 0.25)
			speed *= 0.5
			z.idle += dt
		end
		-- 겹쳐 서면 느려진다
		if cell then
			local n = (crowded[cell] or 0) + 1
			crowded[cell] = n
			if n > 1 then
				speed *= 0.72
			end
		end
		local reach = TOUCH * math.max(1, kind.scale * 0.8)
		if not (near and nearD < reach * 0.75) then
			local move = Vector3.new(math.cos(z.heading), 0, math.sin(z.heading)) * speed * dt
			local to = z.pos + move
			local toCell = WalkGrid.index(to)
			if not WalkGrid.walkable(toCell) and goal then
				-- 옆으로 비켜 걷다 막히면 칸 가운데를 곧장 향한다
				local d = Vector3.new(goal.X - z.pos.X, 0, goal.Z - z.pos.Z)
				to = z.pos + (if d.Magnitude > 0.1 then d.Unit else Vector3.zero) * speed * dt
				toCell = WalkGrid.index(to)
				z.side = -z.side
			end
			if WalkGrid.walkable(toCell) then
				local y = WalkGrid.center(toCell :: number).Y
				z.pos = Vector3.new(to.X, y, to.Z)
			else
				z.heading += math.pi * 0.7
			end
		end
		if
			near
			and nearD < reach
			and now > near.hunter.safeUntil
			and now > z.flinch
			and not near.hunter.caught
		then
			local dy = near.pos.Y - z.pos.Y
			if dy > -2 and dy < 2 * SPM * math.max(1, kind.scale) then
				hurt(near.player, near.hunter, z.pos)
			end
		end
	end
end

local function send()
	for player in hunters do
		local root = rootOf(player)
		if root then
			local buf, n = buffer.create(Rules.PACK * Rules.PACK_MAX), 0
			for _, z in zombies do
				if (z.pos - root.Position).Magnitude < SEND_RANGE then
					local o = n * Rules.PACK
					buffer.writeu16(buf, o, z.id)
					buffer.writeu8(buf, o + 2, z.kind)
					buffer.writeu8(
						buf,
						o + 3,
						math.clamp(math.floor(z.wrap / z.need * 255), 0, 255)
					)
					buffer.writei16(buf, o + 4, math.round(z.pos.X * 10))
					buffer.writei16(buf, o + 6, math.round(z.pos.Y * 50))
					buffer.writei16(buf, o + 8, math.round(z.pos.Z * 10))
					n += 1
					if n == Rules.PACK_MAX then
						feed:FireClient(player, "z", buf, n)
						buf, n = buffer.create(Rules.PACK * Rules.PACK_MAX), 0
					end
				end
			end
			if n > 0 then
				local cut = buffer.create(n * Rules.PACK)
				buffer.copy(cut, 0, buf, 0, n * Rules.PACK)
				feed:FireClient(player, "z", cut, n)
			end
		end
	end
end

-- 발사 속도보다 많이 맞혔다고 할 수 없다
local function mayHit(player: Player, id: unknown): BasePart?
	local h = hunters[player]
	local root = rootOf(player)
	local char = player.Character
	if not h or not root or not char or phase ~= "night" or h.caught or type(id) ~= "number" then
		return nil
	end
	if not char:FindFirstChild(Rules.GUN_NAME) then
		return nil
	end
	local now = os.clock()
	local w = Weapons.of(h.weapon)
	local each = w.count * (w.pierce or 1)
	h.tokens = math.min(math.max(12, each * 4), h.tokens + (now - h.tokenAt) * w.rate * each * 1.15)
	h.tokenAt = now
	if h.tokens < 1 then
		return nil
	end
	h.tokens -= 1
	return root
end

-- 좀비 하나를 power 만큼 덮는다. 다 덮이면 떠오른다.
local function cover(player: Player, z: Zombie, power: number)
	z.wrap += power
	z.flinch = os.clock() + (if Rules.isBoss(z.kind) then 0 else 0.4)
	z.helpers[player] = true
	if z.wrap >= z.need then
		local map = Maps.LIST[z.map]
		if Rules.isBoss(z.kind) then
			lifted[z.map] = 0
		elseif not bossOf[z.map] then
			lifted[z.map] = (lifted[z.map] or 0) + 1
		end
		remove(z)
		event:FireAllClients("float", z.id, z.kind, z.pos, player.UserId)
		for helper in z.helpers do
			award(helper, Rules.KINDS[z.kind].points * map.points)
			ProgressService.zombie(helper, Rules.isBoss(z.kind), map.luck)
			local profile = PlayerStore.get(helper) :: any
			if profile then
				profile.nightFloated = (profile.nightFloated or 0) + 1
			end
		end
	end
end

local function onHit(player: Player, id: unknown)
	local root = mayHit(player, id)
	if not root then
		return
	end
	local z = zombies[id :: number]
	if not z or (z.pos - root.Position).Magnitude > Rules.GUN_RANGE + 8 * SPM then
		return
	end
	local w = Weapons.of(hunters[player].weapon)
	local at = z.pos
	cover(player, z, w.power)
	if w.blast > 0 then
		for _, other in zombies do
			if other ~= z and (other.pos - at).Magnitude < w.blast * SPM then
				cover(player, other, w.power * Weapons.BLAST_SHARE)
			end
		end
	end
	if w.chain then
		-- 가까운 차례로 번개가 번진다
		local near = {}
		for _, other in zombies do
			local d = (other.pos - at).Magnitude
			if other ~= z and d < Weapons.CHAIN_REACH * SPM then
				table.insert(near, { d = d, z = other })
			end
		end
		table.sort(near, function(a, b)
			return a.d < b.d
		end)
		for i = 1, math.min(w.chain, #near) do
			cover(player, near[i].z, w.power * Weapons.CHAIN_SHARE)
		end
	end
	if w.pull then
		for _, other in zombies do
			if not Rules.isBoss(other.kind) and (other.pos - at).Magnitude < w.pull * SPM then
				other.pullTo = at
				other.pullUntil = os.clock() + 0.9
			end
		end
	end
end

-- 친구에게 맞힌 방울. 둘 다 돔 밖에 있을 때만 통한다.
local function onDuel(player: Player, userId: unknown)
	local root = mayHit(player, userId)
	local victim = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local h = victim and hunters[victim]
	local at = victim and rootOf(victim)
	if not root or not victim or victim == player or not h or not at then
		return
	end
	local now = os.clock()
	if
		h.caught
		or now < h.safeUntil
		or Rules.isSafe(root.Position)
		or Rules.isSafe(at.Position)
		or (at.Position - root.Position).Magnitude > Rules.GUN_RANGE + 8 * SPM
	then
		return
	end
	if DuelService.hit(victim, hunters[player].weapon, now) then
		hurt(victim, h, root.Position)
		if DuelService.mayPay(player, victim, now) then
			award(player, Rules.DUEL_POINTS)
		end
		event:FireClient(player, "duel", victim.DisplayName, h.hearts)
	end
end

-- 대기실 진열대에서 무기를 든다. 낮에 같은 무기를 다시 고르면 내려놓는다.
local function pick(player: Player, id: number)
	local h = hunters[player]
	local char = player.Character
	if not h or not char or h.caught then
		return
	end
	local held = char:FindFirstChild(Rules.GUN_NAME)
	if phase ~= "night" and held and held:GetAttribute(Weapons.ATTR) == id then
		disarm(player)
		return
	end
	-- 시험 기간(OPEN_ALL)이 끝나면 직접 얻은 무기만 들 수 있다
	if not FieldKit.OPEN_ALL and not ProgressService.owns(player, id) then
		event:FireClient(player, "locked", id)
		return
	end
	h.weapon = id
	h.tokens = 0
	arm(player)
	event:FireClient(player, "weapon", id)
end

local function onShot(player: Player, to: unknown)
	local h = hunters[player]
	local root = rootOf(player)
	if not h or not root or typeof(to) ~= "Vector3" or to ~= to then
		return
	end
	local now = os.clock()
	if now - h.shotAt < 0.7 / Rules.GUN_RATE then
		return
	end
	h.shotAt = now
	for other in hunters do
		local r = other ~= player and rootOf(other)
		if r and (r.Position - root.Position).Magnitude < SEND_RANGE then
			feed:FireClient(other, "shot", player.UserId, to)
		end
	end
end

-- 맵을 옮긴다. 낮에는 정하동에만 있을 수 있다.
local function travel(player: Player, map: number)
	local h = hunters[player]
	if not h or h.caught or h.map == map or ArenaService.isMoving(player) then
		return
	end
	if map > 1 then
		if phase ~= "night" then
			event:FireClient(player, "gate", map, "day")
			return
		end
		local profile = PlayerStore.get(player) :: any
		local rank = Maps.rank(if profile then profile.nightPoints or 0 else 0)
		if rank < map and not FieldKit.OPEN_ALL then
			event:FireClient(player, "gate", map, "rank")
			return
		end
	end
	h.safeUntil = os.clock() + 12
	ArenaService.travel(player, map, function()
		return hunters[player] == h and not h.caught and (map == 1 or phase == "night")
	end, function()
		h.map = map
		h.safeUntil = os.clock() + 3
		player:SetAttribute("NightMap", map)
		if phase == "night" then
			setHearts(player, h, Rules.HEARTS)
		end
	end)
end

local function enter(new: Rules.Phase)
	local old = phase
	phase = new
	workspace:SetAttribute("NightPhase", new)
	if new == "night" then
		bossOut = false
		nightAt = os.clock()
		MeteorService.beginNight()
		ProgressService.beginNight()
		DuelService.beginNight()
		for player, h in hunters do
			h.tonight = 0
			player:SetAttribute("NightScore", 0)
			setHearts(player, h, Rules.HEARTS)
			arm(player)
		end
	elseif old == "night" then
		event:FireAllClients("dawn")
		MeteorService.endNight()
		table.clear(zombies)
		table.clear(counts)
		table.clear(lifted)
		table.clear(bossOf)
		table.clear(waves)
		count = 0
		for player, h in hunters do
			disarm(player)
			if h.map > 1 then
				task.spawn(travel, player, 1)
			end
		end
	end
end

-- 맵 하나에 좀비를 채운다
local function fill(map: number, roots: { Vector3 }, wave: number, share: number, beat: string)
	local m = Maps.LIST[map]
	local function point(): Vector3?
		return if map == 1
			then spawnPoint(roots[random:NextInteger(1, #roots)])
			else arenaPoint(map)
	end
	if map == 1 then
		if wave == 3 and not bossOut then
			local at = point()
			if at then
				bossOut = true
				spawnOne(Rules.BOSS, at, 1)
				event:FireAllClients("boss", Rules.BOSS, 1)
			end
		end
	else
		local left = math.max(0, m.quota - (lifted[map] or 0))
		if left == 0 and not bossOf[map] then
			local at = point()
			if at then
				spawnOne(m.boss, at, map)
				event:FireAllClients("boss", m.boss, map)
			end
		end
		workspace:SetAttribute("BossLeft_" .. map, if bossOf[map] then 0 else left)
	end
	local want = math.floor(Rules.crowd(wave, #roots) * share * m.crowd)
	for _ = 1, math.min(if beat == "rush" then 10 else 6, want - (counts[map] or 0)) do
		local at = point()
		if at then
			local kind = pickKind(map)
			for i = 1, Rules.KINDS[kind].pack or 1 do
				spawnOne(kind, at + Vector3.new((i - 1) * 1.6, 0, (i % 2) * 1.6), map)
			end
		end
	end
end

local function populate(clock: number)
	local wave = Rules.wave(clock)
	workspace:SetAttribute("NightWave", wave)
	local byMap: { [number]: { Vector3 } } = {}
	local any = false
	for player, h in hunters do
		local root = rootOf(player)
		if root then
			local list = byMap[h.map] or {}
			byMap[h.map] = list
			table.insert(list, root.Position)
			any = true
		end
	end
	if not any then
		return
	end
	local share, beat = Rules.tempo(os.clock() - nightAt)
	workspace:SetAttribute("NightBeat", beat)
	for map, roots in byMap do
		fill(map, roots, wave, share, beat)
	end
	-- 아무도 없는 곳의 좀비는 거둔다(정하동의 대왕은 남긴다)
	for _, z in zombies do
		local far = true
		for _, p in byMap[z.map] or {} do
			if (p - z.pos).Magnitude < LOSE_RANGE then
				far = false
			end
		end
		if far and z.kind ~= Rules.BOSS then
			remove(z)
		end
	end
end

function NightService.addPlayer(player: Player, leaderstats: Folder)
	local profile = PlayerStore.get(player) :: any
	local points = Instance.new("IntValue")
	points.Name = "방울 점수"
	points.Value = profile and profile.nightPoints or 0
	points.Parent = leaderstats
	local h: Hunter = {
		tonight = 0,
		hearts = Rules.HEARTS,
		safeUntil = 0,
		caught = false,
		tokens = 12,
		tokenAt = os.clock(),
		shotAt = 0,
		points = points,
		weapon = 1,
		healAt = 0,
		map = 1,
	}
	hunters[player] = h
	ProgressService.addPlayer(player)
	OutfitService.addPlayer(player)
	player:SetAttribute("NightScore", 0)
	player:SetAttribute("NightPoints", points.Value)
	player:SetAttribute("NightMap", 1)
	setHearts(player, h, Rules.HEARTS)
end

function NightService.onCharacter(player: Player)
	-- 새로 태어나면 언제나 정하동 운동장이다
	local h = hunters[player]
	if h then
		h.map = 1
		player:SetAttribute("NightMap", 1)
	end
	if player.Character then
		task.spawn(OutfitService.onCharacter, player, player.Character)
	end
	if phase == "night" and hunters[player] then
		arm(player)
	end
end

function NightService.removePlayer(player: Player)
	hunters[player] = nil
	OutfitService.removePlayer(player)
	DuelService.forget(player)
	ArenaService.forget(player)
end

function NightService.count(): number
	return count
end

function NightService.start(remotes: Folder)
	event = Instance.new("RemoteEvent")
	event.Name = "Night"
	feed = Instance.new("UnreliableRemoteEvent")
	feed.Name = "NightFeed"
	event.OnServerEvent:Connect(function(player, action, a)
		if action == "hit" then
			onHit(player, a)
		elseif action == "duel" then
			onDuel(player, a)
		elseif action == "meteor" then
			if mayHit(player, a) then
				MeteorService.onHit(player, a)
			end
		elseif action == "arrived" then
			ArenaService.arrived(player, a)
		elseif action == "hello" then
			MeteorService.greet(player)
		elseif action == "skip" and RunService:IsStudio() and not Config.DayOnly then
			-- 스튜디오 시험용: 낮이면 해 질 녘 끝으로, 밤이면 해 뜨기 직전으로
			local clock = DayCycle.resolveClock(workspace:GetServerTimeNow())
			local to = if Rules.phase(clock) == "night"
				then Rules.NIGHT_TO - 0.1
				else Rules.NIGHT_FROM - 0.1
			local shift = (workspace:GetAttribute("ClockShift") or 0) :: number
			workspace:SetAttribute("ClockShift", shift + DayCycle.secondsUntil(clock, to))
		end
	end)
	feed.OnServerEvent:Connect(onShot)
	ProgressService.start(event)
	OutfitService.start(event)
	MeteorService.start(event, {
		award = award,
		hurtNear = function(at: Vector3, radius: number)
			for player, h in hunters do
				local root = rootOf(player)
				if
					root
					and not h.caught
					and os.clock() > h.safeUntil
					and not Rules.isSafe(root.Position)
					and (root.Position - at).Magnitude < radius
				then
					hurt(player, h, at)
				end
			end
		end,
		floatNear = function(at: Vector3, radius: number)
			for _, z in zombies do
				if not Rules.isBoss(z.kind) and (z.pos - at).Magnitude < radius then
					remove(z)
					event:FireAllClients("float", z.id, z.kind, z.pos, 0)
				end
			end
		end,
	})
	ArenaService.start(event, function(player: Player)
		travel(player, 1)
	end)
	event.Parent = remotes
	feed.Parent = remotes
	workspace:SetAttribute("NightPhase", "day")
	task.spawn(WalkGrid.build)
	local okKit, kitErr = pcall(FieldKit.start, pick, function(player: Player, grade: number)
		event:FireClient(player, "wardrobe", grade)
	end, travel)
	if not okKit then
		warn("[ro] FieldKit.start failed:", kitErr)
	end

	local acc, flowAt, crowdAt = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		local span = math.min(acc, 0.3)
		acc = 0
		local clock = DayCycle.resolveClock(workspace:GetServerTimeNow())
		local want = Rules.phase(clock)
		if want ~= phase and (want ~= "night" or WalkGrid.ready) then
			enter(want)
		end
		if phase ~= "night" then
			return
		end
		local now = os.clock()
		DuelService.step(now)
		local targets: { Target } = {}
		for player, h in hunters do
			local root = rootOf(player)
			local safe = root ~= nil and Rules.isSafe(root.Position)
			if safe and h.hearts < Rules.HEARTS and not h.caught and now > h.healAt then
				h.healAt = now + Rules.HEAL
				setHearts(player, h, h.hearts + 1)
			end
			if root and h.map > 1 and root.Position.Y < -9 * SPM then
				root:PivotTo(Maps.startCFrame(h.map))
			end
			if root and not h.caught and not safe then
				table.insert(targets, { player = player, hunter = h, pos = root.Position })
			end
		end
		if now - flowAt > 0.6 then
			flowAt = now
			local sources = {}
			for _, t in targets do
				local i = WalkGrid.nearest(t.pos)
				if i then
					table.insert(sources, i)
				end
			end
			WalkGrid.flow(sources, 70, 40000)
		end
		if now - crowdAt > 0.5 then
			crowdAt = now
			populate(clock)
			local centers = {}
			for player, h in hunters do
				local root = rootOf(player)
				if root and h.map == 1 then
					table.insert(centers, root.Position)
				end
			end
			MeteorService.step(Rules.wave(clock), centers)
			for map = 2, #Maps.LIST do
				if Maps.LIST[map].rocks > 0 and peopleIn(map) > 0 then
					MeteorService.stepArena(map)
				end
			end
		end
		stepZombies(span, targets)
		send()
	end)
end

return NightService
