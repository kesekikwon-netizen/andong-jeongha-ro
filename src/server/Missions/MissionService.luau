--!strict
-- 미션(아르바이트) 진행. 순서·거리·시간·급여는 모두 서버가 정하고 클라이언트는 안내만 그린다.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Jobs = require(ReplicatedStorage.Shared.Missions.Jobs)
local Quiz = require(ReplicatedStorage.Shared.Missions.Quiz)
local CommerceService = require(script.Parent.Parent.Economy.CommerceService)
local Carry = require(script.Parent.Carry)
local MissionBoard = require(script.Parent.MissionBoard)
local ProgressService = require(script.Parent.Parent.Night.ProgressService)

local MissionService = {}

local SPM = Config.StudsPerMeter
local REACH = 6 * SPM -- 이 안에 있어야 다음 단계로 넘어간다
local MIN_STEP = 0.4
local REST = 3 -- 끝낸 뒤 다음 일까지
local WALK = 4.2 -- m/s, 배달 제한 시간 계산용
local GAUGE = 0.34 -- 표시가 가운데(0)에서 이 안에 있으면 성공(끝은 1)
local FASTEST = 35 -- m/s, 차로 가도 이보다 빠를 수는 없다

type Active = {
	job: Jobs.Job,
	shop: Model,
	index: number,
	target: BasePart?,
	drop: CFrame,
	stepAt: number,
	minTime: number,
	deadline: number?,
	lastTable: string?,
	seen: { [Model]: boolean }, -- 이미 들른 방
	quiz: Quiz.Question?,
	bonus: number, -- 이만큼 남기고 끝내면 웃돈
}
type Offer = { shop: Model, counter: BasePart, at: number }

local active: { [Player]: Active } = {}
local offers: { [Player]: Offer } = {}
local rest: { [Player]: number } = {}
local lastCall: { [Player]: number } = {}
local lobbies: { BasePart } = {}
local shops: { [string]: { Model } } = {}
local remote: RemoteEvent

local rng = Random.new()

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function stations(shop: Model): { [string]: BasePart }
	local out: { [string]: BasePart } = {}
	local fit = shop:FindFirstChild("ShopFit")
	if fit then
		for _, p in fit:GetChildren() do
			local name = p:GetAttribute("Station")
			if p:IsA("BasePart") and type(name) == "string" then
				out[name] = p
			end
		end
	end
	return out
end

local function canDo(job: Jobs.Job, at: { [string]: BasePart }): boolean
	for _, step in job.steps do
		local name = step.station
		if name then
			if name == "table*" then
				if not at.table1 then
					return false
				end
			elseif not at[name] then
				return false
			end
		end
	end
	return true
end

local function stop(player: Player, kind: string, text: string?)
	active[player] = nil
	Carry.clear(player.Character)
	remote:FireClient(player, { type = kind, text = text })
end

local function pickFar(list: { BasePart }, from: Vector3, near: number, far: number): BasePart?
	local good: { BasePart } = {}
	for _, p in list do
		local d = (p.Position - from).Magnitude / SPM
		if p:IsDescendantOf(workspace) and d > near and d < far then
			table.insert(good, p)
		end
	end
	return if #good > 0 then good[rng:NextInteger(1, #good)] else nil
end

local function enter(player: Player, a: Active): boolean
	local step = a.job.steps[a.index]
	local at = stations(a.shop)
	local target: BasePart? = nil
	local kept = if step.keep then a.deadline else nil
	a.deadline = kept
	a.quiz = nil
	a.minTime = math.max(MIN_STEP, (step.hold or 0) * 0.8)
	local text = step.text
	if step.station == "table*" then
		local tables: { string } = {}
		for name in at do
			if string.sub(name, 1, 5) == "table" and name ~= a.lastTable then
				table.insert(tables, name)
			end
		end
		table.sort(tables)
		local name = if #tables > 0 then tables[rng:NextInteger(1, #tables)] else "table1"
		a.lastTable = name
		target = at[name]
		text = string.sub(name, 6) .. "번 " .. text
	elseif step.station then
		target = at[step.station]
	elseif step.to == "room" then
		local list: { Model } = {}
		for _, m in shops[tostring(step.room)] or {} do
			if m ~= a.shop and not a.seen[m] then
				table.insert(list, m)
			end
		end
		if #list > 0 then
			local m = list[rng:NextInteger(1, #list)]
			a.seen[m] = true
			target = stations(m).counter
			text = string.gsub(m.Name, "^강남초 ", "") .. " " .. text
		end
	else
		local from = a.shop:GetPivot().Position
		if step.to == "lobby" then
			target = pickFar(lobbies, from, 50, 320) or pickFar(lobbies, from, 20, 2000)
		else
			local list: { BasePart } = {}
			for _, m in shops[tostring(a.shop:GetAttribute("shopFit"))] or {} do
				local counter = if m ~= a.shop then stations(m).counter else nil
				if counter then
					table.insert(list, counter)
				end
			end
			target = pickFar(list, from, 40, 2000)
		end
		if target then
			local m = (target.Position - from).Magnitude / SPM
			a.minTime = m / FASTEST
			a.deadline = workspace:GetServerTimeNow() + 30 + m * 1.5 / WALK
			a.bonus = 25
			local owner = target:FindFirstAncestorOfClass("Model")
			if owner then
				text = owner.Name .. " · " .. text
			end
		end
	end
	if not target then
		return false
	end
	if step.time then
		a.deadline = workspace:GetServerTimeNow() + step.time
		a.bonus = step.time * 0.35
	end
	if step.quiz then
		a.quiz = Quiz.make(step.quiz, rng)
	end
	a.target = target
	a.drop = CFrame.new(target.Position - Vector3.new(0, 0.2 * SPM, 0))
	a.stepAt = os.clock()
	remote:FireClient(player, {
		type = "step",
		title = a.job.title,
		text = text,
		action = step.action,
		hold = step.hold or (if step.gauge then 0 else 0.3),
		index = a.index,
		total = #a.job.steps,
		position = target.Position,
		deadline = a.deadline,
		gauge = step.gauge,
		touch = step.touch,
		quiz = if a.quiz then { text = a.quiz.text, choices = a.quiz.choices } else nil,
	})
	return true
end

local function begin(player: Player, id: string)
	local offer = offers[player]
	local root = rootOf(player)
	local job = Jobs.get(id)
	if active[player] or not offer or not root or not job or os.clock() - offer.at > 60 then
		return
	end
	if (root.Position - offer.counter.Position).Magnitude > REACH * 1.5 then
		return
	end
	local kind = offer.shop:GetAttribute("shopFit")
	if
		type(kind) ~= "string"
		or not table.find(job.kinds, kind)
		or not canDo(job, stations(offer.shop))
	then
		return
	end
	offers[player] = nil
	local a: Active = {
		job = job,
		shop = offer.shop,
		index = 1,
		target = nil,
		drop = CFrame.identity,
		stepAt = 0,
		minTime = MIN_STEP,
		deadline = nil,
		lastTable = nil,
		seen = {},
		quiz = nil,
		bonus = 25,
	}
	active[player] = a
	if not enter(player, a) then
		stop(player, "fail", "지금은 할 수 없는 일입니다.")
	end
end

local function finish(player: Player, a: Active, late: boolean, early: boolean)
	local wage = a.job.wage
	if late then
		wage = math.floor(wage / 2 / 100) * 100
	elseif early then
		wage += 2000
	end
	local extra = if late then 0 else MissionBoard.finish(player, a.job.id)
	wage += extra
	active[player] = nil
	rest[player] = os.clock() + REST
	Carry.clear(player.Character)
	local paid = CommerceService.payMission(
		player,
		a.job.title,
		wage,
		a.shop.Name,
		HttpService:GenerateGUID(false)
	)
	if not late then
		ProgressService.mission(player)
	end
	remote:FireClient(player, {
		type = "done",
		title = a.job.title,
		text = if late
			then "시간을 넘겨 절반만 받았습니다"
			elseif extra > 0 then "오늘의 미션을 해냈습니다"
			elseif early then "빨리 와서 웃돈을 받았습니다"
			else "수고하셨습니다",
		wage = if paid then wage else 0,
	})
end

-- 끝낸 자리의 효과는 둘레 사람 모두에게 보인다
local function effect(player: Player, a: Active, kind: string, good: boolean)
	local at = (a.target :: BasePart).Position
	local ring = stations(a.shop).ring
	for _, other in Players:GetPlayers() do
		local r = rootOf(other)
		if other == player or (r and (r.Position - at).Magnitude < 80 * SPM) then
			remote:FireClient(other, {
				type = "fx",
				kind = kind,
				at = at,
				good = good,
				shop = a.shop,
				ring = if ring then ring.Position else nil,
				from = player.Character,
			})
		end
	end
end

-- given: 퀴즈는 고른 번호, 힘 조절은 표시의 자리(-1 … 1)
local function advance(player: Player, given: unknown)
	local a = active[player]
	local root = rootOf(player)
	if not a or not root or not a.target or not player.Character then
		return
	end
	local step = a.job.steps[a.index]
	if os.clock() - a.stepAt < a.minTime then
		return
	end
	local gap = (root.Position - a.target.Position) * Vector3.new(1, 0.5, 1)
	if gap.Magnitude > REACH then
		return
	end
	if a.quiz then
		if given ~= a.quiz.answer then
			local was = a.quiz.choices[a.quiz.answer]
			a.quiz = Quiz.make(step.quiz :: string, rng)
			a.stepAt = os.clock()
			remote:FireClient(player, {
				type = "retry",
				text = "아깝습니다! 답은 "
					.. was
					.. " 입니다. 새 문제를 풀어 보세요",
				quiz = { text = a.quiz.text, choices = a.quiz.choices },
			})
			return
		end
	elseif step.gauge then
		if type(given) ~= "number" or not (math.abs(given) <= GAUGE) then
			a.stepAt = os.clock()
			effect(player, a, step.effect or "miss", false)
			remote:FireClient(
				player,
				{ type = "retry", text = "아깝습니다! 다시 해 보세요" }
			)
			return
		end
	end
	if step.effect then
		effect(player, a, step.effect, true)
	end
	if step.drop then
		Carry.drop(player.Character, a.drop, a.shop)
	end
	if step.take then
		Carry.hold(player.Character, step.take)
	end
	local late, early = false, false
	if a.deadline then
		local left = a.deadline - workspace:GetServerTimeNow()
		late, early = left < 0, left > a.bonus
	end
	a.index += 1
	if a.index > #a.job.steps then
		finish(player, a, late, early)
	elseif not enter(player, a) then
		stop(player, "fail", "길을 찾지 못해 일을 멈췄습니다.")
	end
end

local function offer(player: Player, shop: Model, counter: BasePart)
	if active[player] then
		remote:FireClient(player, { type = "busy", text = "하던 일을 먼저 끝내세요." })
		return
	end
	if (rest[player] or 0) > os.clock() then
		return
	end
	local kind = shop:GetAttribute("shopFit")
	local at = stations(shop)
	local list: { any } = {}
	for _, job in Jobs.forKind(tostring(kind)) do
		if canDo(job, at) then
			table.insert(
				list,
				{ id = job.id, title = job.title, about = job.about, wage = job.wage }
			)
		end
	end
	if #list > 0 then
		offers[player] = { shop = shop, counter = counter, at = os.clock() }
		remote:FireClient(player, {
			type = "offer",
			shop = shop.Name,
			jobs = list,
			school = shop:GetAttribute("schoolRoom") == true,
		})
	end
end

-- 반환: 일할 수 있는 가게 수
function MissionService.start(remotes: Instance, district: Instance): number
	local r = Instance.new("RemoteEvent")
	r.Name = "Mission"
	r.Parent = remotes
	remote = r

	local count = 0
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") and string.find(d.Name, "^LobbyDoorGlass") then
			table.insert(lobbies, d)
		end
	end
	for _, shop in district:GetChildren() do
		local kind = shop:GetAttribute("shopFit")
		if shop:IsA("Model") and type(kind) == "string" then
			local at = stations(shop)
			local able = false
			local counter = at.counter or at.tools
			for _, job in Jobs.forKind(kind) do
				if canDo(job, at) then
					able = true
					if counter then
						MissionBoard.add(job, shop, counter.Position)
					end
				end
			end
			if able and counter then
				shops[kind] = shops[kind] or {}
				table.insert(shops[kind], shop)
				count += 1
				local spot = Instance.new("Attachment")
				spot.Name = "JobSpot"
				spot.Position = Vector3.new(0, 0.9 * SPM, 0)
				spot.Parent = counter
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "JobPrompt"
				prompt.ObjectText = "아르바이트"
				prompt.ActionText = "일하기"
				if shop:GetAttribute("schoolRoom") then
					prompt.ObjectText = "학교 미션"
					prompt.ActionText = "해 보기"
				end
				prompt.KeyboardKeyCode = Enum.KeyCode.F
				prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
				prompt.MaxActivationDistance = 2.6 * SPM
				prompt.RequiresLineOfSight = false
				prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
				prompt.Parent = spot
				prompt.Triggered:Connect(function(player)
					offer(player, shop, counter)
				end)
			end
		end
	end

	MissionBoard.build(function(player)
		if active[player] then
			remote:FireClient(
				player,
				{ type = "busy", text = "하던 일을 먼저 끝내세요." }
			)
			return
		end
		remote:FireClient(player, {
			type = "offer",
			shop = "오늘의",
			jobs = MissionBoard.list(player),
			school = true,
		})
	end)

	r.OnServerEvent:Connect(function(player: Player, action: unknown, id: unknown)
		local now = os.clock()
		if now - (lastCall[player] or 0) < 0.15 then
			return
		end
		lastCall[player] = now
		if action == "step" then
			advance(player, id)
		elseif action == "start" and type(id) == "string" and #id < 40 then
			begin(player, id)
		elseif action == "cancel" and active[player] then
			rest[player] = now + REST
			stop(player, "cancel", "일을 그만두었습니다.")
		end
	end)

	local function watch(player: Player)
		player.CharacterRemoving:Connect(function()
			if active[player] then
				stop(player, "fail", "쓰러져서 일을 끝내지 못했습니다.")
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		active[player], offers[player], rest[player], lastCall[player] = nil, nil, nil, nil
		MissionBoard.forget(player)
	end)
	return count
end

return MissionService
