--!strict
-- 서버 상호작용 조정: 지구에 한국어 ProximityPrompt 를 부착하고, 문·게이트·좌석·
-- 엘리베이터·놀이터 요청을 검증·수행하며, 상점/알바/자판기 모달 트리거를 클라이언트에
-- 보낸다. 상거래(Buy/UseItem/WorkShift 결과)는 Remotes.Commerce 계약이 담당하고 이 모듈은
-- 트리거만 한다. 모든 요청은 서버에서 접속·전역 레이트 리밋·페이로드·거리·쿨다운을 검증한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Util = require(ReplicatedStorage.Shared.Util)
local Ids = require(ReplicatedStorage.Shared.Interaction.Ids)
local State = require(ReplicatedStorage.Shared.Interaction.State)
local Definitions = require(ReplicatedStorage.Shared.Interaction.Definitions)
local PromptFactory = require(script.Parent.PromptFactory)
local PlaygroundServer = require(script.Parent.PlaygroundServer)

local InteractionServer = {}

-- 공유 계약: Shared.Economy.Catalog 는 상거래 역할 소유. 통합 전 단독 테스트에서는
-- require 가 실패할 수 있으므로 안전 폴백(nil)으로 두고, 카탈로그를 여기 복제하지 않는다.
local Catalog: any = nil
do
	local ok, result = pcall(function()
		return require(ReplicatedStorage.Shared.Economy.Catalog)
	end)
	if ok then
		Catalog = result
	end
end

local COOLDOWN = State.COOLDOWN_SECONDS
local MAX_DIST = State.MAX_REQUEST_DISTANCE_STUDS
local INTERACT_REMOTE = "Interaction"
local GLOBAL_BURST = 10
local GLOBAL_REFILL_PER_SEC = 6
local MAX_PAYLOAD_DEPTH = 2
local MAX_PAYLOAD_KEYS = 8
local MAX_STRING_LEN = 128

type RateBucket = {
	tokens: number,
	lastRefill: number,
}

type Entry = {
	id: string,
	kind: string,
	target: BasePart,
	shopId: string?,
}

type Ctx = {
	remotes: Folder,
	district: Folder,
	interact: RemoteEvent,
	entries: { [string]: Entry },
	lastUse: { [Player]: { [string]: number } },
	rateBuckets: { [Player]: RateBucket },
	origCFrame: { [BasePart]: CFrame },
	openParts: { [BasePart]: boolean },
	activeTweens: { [BasePart]: Tween },
	seats: { [BasePart]: Seat },
	seatOwner: { [Seat]: Player },
	busy: { [string]: boolean },
	conns: { RBXScriptConnection },
}

local active: Ctx? = nil

-- ── 스캔: 지구 한 바퀴 돌며 상호작용 후보 수집 ─────────────────

type Scan = {
	gates: { BasePart },
	doors: { BasePart },
	counters: { { part: BasePart, shopId: string, kind: string } },
	seats: { BasePart },
	elevators: { BasePart },
	vendings: { BasePart },
	playground: { BasePart },
}

local SEAT_NAMES: { [string]: boolean } = {
	Bench = true,
	WaitingSofa = true,
	CafeChair = true,
	SalonChair = true,
	StudentChair = true,
	OfficeChair = true,
	PianoBench = true,
}

local COUNTER_NAMES: { [string]: boolean } = {
	Checkout = true,
	Counter = true,
	BarCounter = true,
	Reception = true,
	LaundryCounter = true,
	PharmacyCounter = true,
	ReceptionCounter = true,
}

local function scanDistrict(district: Folder): Scan
	local s: Scan = {
		gates = {},
		doors = {},
		counters = {},
		seats = {},
		elevators = {},
		vendings = {},
		playground = {},
	}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local model = d:FindFirstAncestorOfClass("Model")
		local interior = if model then model:GetAttribute("interior") else nil
		local n = d.Name
		if n == "GateBar" then
			table.insert(s.gates, d)
		elseif n == "EntranceDoorGlass" then
			table.insert(s.doors, d)
		elseif n == "Core" and model and string.find(model.Name, "동") ~= nil then
			table.insert(s.elevators, d)
		elseif n == "Fridge" and interior == "mart" then
			table.insert(s.vendings, d)
		elseif n == "GoalWest" or n == "GoalEast" or n == "Podium" then
			table.insert(s.playground, d)
		elseif SEAT_NAMES[n] then
			table.insert(s.seats, d)
		elseif COUNTER_NAMES[n] and type(interior) == "string" and model then
			local blockId = model:GetAttribute("blockId")
			local shopId = model.Name
			if
				type(blockId) == "string"
				and Catalog
				and type(Catalog.getShop) == "function"
				and Catalog.getShop(blockId) ~= nil
			then
				shopId = blockId
			end
			table.insert(s.counters, {
				part = d,
				shopId = shopId,
				kind = tostring(interior),
			})
		end
	end
	return s
end

-- ── 프롬프트 부착 ──────────────────────────────────────────────

local handleRequest: ((Ctx, Player, string, unknown) -> ())? = nil

-- 건물 식별 키: blockId 가 있으면 우선 사용해 동명 주소 건물을 구분한다(Ids 규칙에 맞게 구분자 정규화).
local function buildingKey(model: Model): string
	local blockId = model:GetAttribute("blockId")
	if type(blockId) == "string" and blockId ~= "" then
		return (string.gsub(blockId, "[%s_]+", "-"))
	end
	return (string.gsub(model.Name, "[%s_]+", ""))
end

-- 같은 건물에 동일 기능 파트가 여러 개 있을 때 ID 충돌 덮어쓰기를 막는다(Ids.isValid 유지).
local function uniqueId(ctx: Ctx, building: string, object: string, feature: Ids.Feature): string
	local base = Ids.make(building, object, feature)
	if ctx.entries[base] == nil then
		return base
	end
	local suffix = 2
	while true do
		local candidate = Ids.make(building, string.format("%s-%d", object, suffix), feature)
		if ctx.entries[candidate] == nil then
			return candidate
		end
		suffix += 1
	end
end

local function isManagedByDoorSet(part: BasePart, model: Model): boolean
	if
		part:FindFirstChild("DoorPrompt") ~= nil
		or model:FindFirstChild("DoorPrompt", true) ~= nil
	then
		return true
	end
	if part:GetAttribute("DoorId") ~= nil or model:GetAttribute("DoorId") ~= nil then
		return true
	end
	if part:GetAttribute("gateOpened") == true or model:GetAttribute("gateOpened") == true then
		return true
	end
	return false
end

local function hasElevatorCar(model: Model): boolean
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc:GetAttribute("InteractionKind") == "ElevatorCar" then
			return true
		end
	end
	return false
end

local function buildingLabel(model: Model?): string
	return if model then model.Name else ""
end

local function countPrompts(folder: Instance): number
	local n = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("ProximityPrompt") then
			n += 1
		end
	end
	return n
end

local function attachAll(ctx: Ctx): (number, number)
	local scan = scanDistrict(ctx.district)
	local attached = 0

	local function put(target: BasePart, kind: string, spec: any, id: string, shopId: string?)
		local prompt = PromptFactory.attach({
			id = id,
			kind = kind,
			objectText = spec.objectText,
			actionText = spec.actionText,
			keyboardKeyCode = spec.keyboardKeyCode,
			holdDuration = spec.holdDuration,
			maxActivationDistance = spec.maxActivationDistance,
			requiresLineOfSight = spec.requiresLineOfSight,
			parent = target,
		})
		if prompt then
			ctx.entries[id] = { id = id, kind = kind, target = target, shopId = shopId }
			attached += 1
			local conn = prompt.Triggered:Connect(function(player: Player)
				local handler = handleRequest
				if not handler or active ~= ctx then
					return
				end
				local ok, err = pcall(handler, ctx, player, id, {})
				if not ok then
					Util.log("interaction request failed:", tostring(err))
				end
			end)
			table.insert(ctx.conns, conn)
		end
	end

	-- 1) 학교 교문(자바라 게이트) — DoorSet 이 이미 관리 중이면 건너뛴다
	for _, part in scan.gates do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not isManagedByDoorSet(part, model) then
			local id = uniqueId(ctx, "안동강남초등학교", "정문", "door")
			put(part, "Gate", Definitions.get("Gate"), id)
		end
	end

	-- 2) 상가 출입문: 실내가 있는 상가만(DoorSet 이 이미 관리 중이면 건너뛴다)
	for _, part in scan.doors do
		local model = part:FindFirstAncestorOfClass("Model")
		if
			model
			and type(model:GetAttribute("interior")) == "string"
			and not isManagedByDoorSet(part, model)
		then
			local id = uniqueId(ctx, buildingKey(model), "출입문", "door")
			put(part, "Door", Definitions.get("Door"), id)
		end
	end

	-- 3) 상점 계산대/카운터(실내 있는 상가) — 모달 트리거
	for _, c in scan.counters do
		local model = c.part:FindFirstAncestorOfClass("Model")
		if model then
			local id = uniqueId(ctx, buildingKey(model), "계산대", "shop")
			put(c.part, "ShopCounter", Definitions.get("ShopCounter"), id, c.shopId)
		end
	end

	-- 4) 착석(벤치·의자) — 실내 가구 우선, 파트 예산상 첫 N개
	local SEAT_CAP = 160
	for i, part in scan.seats do
		if i > SEAT_CAP then
			break
		end
		local model = part:FindFirstAncestorOfClass("Model")
		if model then
			local label = if SEAT_NAMES[part.Name] == nil then "좌석" else "벤치"
			local id = uniqueId(ctx, buildingKey(model), label, "seat")
			put(part, "Seat", Definitions.get("Seat"), id)
		end
	end

	-- 5) 엘리베이터(아파트 코어) — ElevatorService 가 카를 직접 관리하면 건너뛴다
	for _, part in scan.elevators do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not hasElevatorCar(model) then
			local id = uniqueId(ctx, buildingKey(model), "엘리베이터", "elevator")
			put(part, "ElevatorCall", Definitions.get("ElevatorCall"), id)
		end
	end

	-- 6) 자판기(마트 냉장고 코너)
	for _, part in scan.vendings do
		local model = part:FindFirstAncestorOfClass("Model")
		if model then
			local id = uniqueId(ctx, buildingKey(model), "자판기", "vending")
			put(part, "Vending", Definitions.get("Vending"), id)
		end
	end

	-- 7) 놀이터(운동장 골대·단상)
	for _, part in scan.playground do
		local model = part:FindFirstAncestorOfClass("Model")
		if model then
			local id = uniqueId(ctx, "안동강남초등학교", "운동장", "play")
			put(part, "Playground", Definitions.get("Playground"), id)
		end
	end

	return attached, countPrompts(ctx.district)
end

-- ── 문·게이트 애니메이션 ──────────────────────────────────────

local function doorTweenInfo(): TweenInfo
	return TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

local function playTrackedTween(ctx: Ctx, target: BasePart, goal: CFrame)
	local prev = ctx.activeTweens[target]
	if prev then
		prev:Cancel()
		ctx.activeTweens[target] = nil
	end
	local tween = TweenService:Create(target, doorTweenInfo(), { CFrame = goal })
	ctx.activeTweens[target] = tween
	tween.Completed:Connect(function()
		if ctx.activeTweens[target] == tween then
			ctx.activeTweens[target] = nil
		end
	end)
	tween:Play()
end

-- 문: 유리 문짝을 옆으로 밀어 연다. 닫을 때 원위치.
local function setDoorOpen(ctx: Ctx, target: BasePart, open: boolean)
	local original = ctx.origCFrame[target]
	if not original then
		ctx.origCFrame[target] = target.CFrame
		original = target.CFrame
	end
	local goal: CFrame
	if open then
		goal = original * CFrame.new(target.Size.X + 0.2, 0, 0)
		ctx.openParts[target] = true
	else
		goal = original
		ctx.openParts[target] = nil
	end
	playTrackedTween(ctx, target, goal)
end

-- 게이트: 자바라 게이트를 땅속으로 걷어 넣는다(실물 교문 개폐 연출).
local function setGateOpen(ctx: Ctx, target: BasePart, open: boolean)
	local original = ctx.origCFrame[target]
	if not original then
		ctx.origCFrame[target] = target.CFrame
		original = target.CFrame
	end
	local goal: CFrame
	if open then
		goal = original * CFrame.new(0, -target.Size.Y - 0.1, 0)
		ctx.openParts[target] = true
	else
		goal = original
		ctx.openParts[target] = nil
	end
	playTrackedTween(ctx, target, goal)
end

-- ── 검증·레이트 리밋 ──────────────────────────────────────────

local function consumeGlobalRate(ctx: Ctx, player: Player, now: number): boolean
	local bucket = ctx.rateBuckets[player]
	if not bucket then
		bucket = { tokens = GLOBAL_BURST, lastRefill = now }
		ctx.rateBuckets[player] = bucket
	else
		local elapsed = math.max(0, now - bucket.lastRefill)
		bucket.tokens = math.min(GLOBAL_BURST, bucket.tokens + elapsed * GLOBAL_REFILL_PER_SEC)
		bucket.lastRefill = now
	end
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function isSafePayloadValue(v: unknown, depth: number): boolean
	local t = typeof(v)
	if t == "boolean" then
		return true
	elseif t == "string" then
		local s = v :: string
		return #s <= MAX_STRING_LEN and string.find(s, "[%z\1-\31]") == nil
	elseif t == "number" then
		local n = v :: number
		return n == n and math.abs(n) ~= math.huge
	elseif t == "table" then
		if depth >= MAX_PAYLOAD_DEPTH then
			return false
		end
		local count = 0
		for k, sub in v :: { [any]: any } do
			count += 1
			if count > MAX_PAYLOAD_KEYS then
				return false
			end
			if type(k) ~= "string" and type(k) ~= "number" then
				return false
			end
			if not isSafePayloadValue(sub, depth + 1) then
				return false
			end
		end
		return true
	end
	return false
end

local function validatePayloadStrict(payload: unknown, kind: string): (boolean, { [string]: any })
	local pl: { [string]: any }
	if payload == nil then
		pl = {}
	elseif type(payload) == "table" then
		pl = payload :: { [string]: any }
	else
		return false, {}
	end

	local spec = State.PROMPT_PAYLOADS[kind]
	local keyCount = 0
	for k, v in pl do
		keyCount += 1
		if keyCount > MAX_PAYLOAD_KEYS then
			return false, {}
		end
		if type(k) ~= "string" then
			return false, {}
		end
		if type(spec) == "table" and (spec :: { [string]: any })[k] == nil then
			return false, {}
		end
		if not isSafePayloadValue(v, 1) then
			return false, {}
		end
	end

	if not State.validatePayload(pl, spec) then
		return false, {}
	end
	return true, pl
end

local function tooSoon(ctx: Ctx, player: Player, id: string, now: number): boolean
	local perPlayer = ctx.lastUse[player]
	if not perPlayer then
		perPlayer = {}
		ctx.lastUse[player] = perPlayer
	end
	local last = perPlayer[id]
	if last and now - last < COOLDOWN then
		return true
	end
	perPlayer[id] = now
	return false
end

local function withinRange(player: Player, target: BasePart, maxStuds: number?): boolean
	local char = player.Character
	if not char or char.Parent == nil then
		return false
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local limit = maxStuds or MAX_DIST
	return (root.Position - target.Position).Magnitude <= limit
end

local function applyDoorState(target: BasePart, open: boolean)
	target:SetAttribute("DoorState", if open then "open" else "closed")
	target:SetAttribute("DoorId", target:GetAttribute("InteractionId"))
end

handleRequest = function(ctx: Ctx, player: Player, action: unknown, payload: unknown)
	if active ~= ctx then
		return
	end
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	local now = os.clock()
	if not consumeGlobalRate(ctx, player, now) then
		return
	end
	if type(action) ~= "string" or #action == 0 or #action > 128 then
		return
	end
	if action == "Playground" then
		PlaygroundServer.handleRemote(player, payload)
		return
	end
	local entry = ctx.entries[action]
	if not entry or entry.target.Parent == nil then
		return
	end
	local spec = Definitions.get(entry.kind :: any)
	if tooSoon(ctx, player, action, now) then
		return
	end
	if not withinRange(player, entry.target, spec.maxActivationDistance + 2) then
		return
	end
	local okPayload, pl = validatePayloadStrict(payload, entry.kind)
	if not okPayload then
		return
	end

	local doorAction = if type(pl.doorAction) == "string" then pl.doorAction else "toggle"

	if entry.kind == "Door" or entry.kind == "Gate" then
		local current = entry.target:GetAttribute("DoorState")
		local open: boolean
		if doorAction == "open" then
			open = true
		elseif doorAction == "close" then
			open = false
		else
			open = State.toggleDoor(current) == "open"
		end
		applyDoorState(entry.target, open)
		if entry.kind == "Gate" then
			setGateOpen(ctx, entry.target, open)
		else
			setDoorOpen(ctx, entry.target, open)
		end
		ctx.interact:FireClient(player, "doorChanged", {
			id = entry.id,
			state = if open then "open" else "closed",
		})
		return
	end

	if entry.kind == "Seat" then
		local seat = ctx.seats[entry.target]
		if not seat or seat.Parent == nil then
			return
		end
		local humanoid = if player.Character and player.Character.Parent ~= nil
			then player.Character:FindFirstChildOfClass("Humanoid")
			else nil
		if not humanoid or humanoid.Health <= 0 then
			return
		end
		local occupant = seat.Occupant
		if occupant == nil then
			ctx.seatOwner[seat] = nil
		end
		if humanoid.SeatPart == seat then
			humanoid.Sit = false
			ctx.seatOwner[seat] = nil
			ctx.interact:FireClient(player, "seatFreed", { id = entry.id })
			return
		end
		if occupant ~= nil and ctx.seatOwner[seat] ~= player then
			return
		end
		seat:Sit(humanoid)
		ctx.seatOwner[seat] = player
		ctx.interact:FireClient(player, "seated", { id = entry.id })
		return
	end

	local label = buildingLabel(entry.target:FindFirstAncestorOfClass("Model"))

	if entry.kind == "Playground" then
		ctx.interact:FireClient(player, "playground", {
			id = entry.id,
			label = label,
		})
		return
	end

	if entry.kind == "ShopCounter" or entry.kind == "WorkShift" then
		ctx.interact:FireClient(player, "openShop", {
			shopId = entry.shopId,
			kind = entry.kind,
			id = entry.id,
			label = label,
		})
		return
	end

	if entry.kind == "ElevatorCall" then
		ctx.interact:FireClient(player, "openElevator", {
			id = entry.id,
			label = label,
		})
		return
	end

	if entry.kind == "Vending" then
		ctx.interact:FireClient(player, "openVending", {
			id = entry.id,
			label = label,
		})
		return
	end
end

-- ── 시작/정지 ─────────────────────────────────────────────────

function InteractionServer.start(remotes: Folder, district: Folder)
	if active then
		InteractionServer.stop()
	end
	local interact = Util.getOrCreate(remotes, INTERACT_REMOTE, "RemoteEvent") :: RemoteEvent
	local ctx: Ctx = {
		remotes = remotes,
		district = district,
		interact = interact,
		entries = {},
		lastUse = {},
		rateBuckets = {},
		origCFrame = {},
		openParts = {},
		activeTweens = {},
		seats = {},
		seatOwner = {},
		busy = {},
		conns = {},
	}
	active = ctx

	for _, d in district:GetDescendants() do
		if d:IsA("Seat") or d:IsA("VehicleSeat") then
			ctx.seats[d :: BasePart] = d :: Seat
		end
	end

	local attached, prompts = attachAll(ctx)
	Util.log(
		string.format(
			"interaction: %d prompts attached, %d total in district (catalog=%s)",
			attached,
			prompts,
			if Catalog then "shared" else "fallback"
		)
	)

	table.insert(
		ctx.conns,
		interact.OnServerEvent:Connect(function(player, action, payload)
			if active ~= ctx then
				return
			end
			local ok, err = pcall(handleRequest, ctx, player, action, payload)
			if not ok then
				Util.log("interaction request failed:", tostring(err))
			end
		end)
	)

	table.insert(
		ctx.conns,
		Players.PlayerRemoving:Connect(function(player)
			ctx.lastUse[player] = nil
			ctx.rateBuckets[player] = nil
			for seat, owner in ctx.seatOwner do
				if owner == player then
					ctx.seatOwner[seat] = nil
				end
			end
		end)
	)

	local okPg, pgErr = pcall(PlaygroundServer.start, interact, district)
	if not okPg then
		Util.log("playground server failed:", tostring(pgErr))
	end

	return ctx
end

function InteractionServer.stop()
	local ctx = active
	pcall(PlaygroundServer.cleanup)
	active = nil
	if not ctx then
		return
	end
	for _, conn in ctx.conns do
		conn:Disconnect()
	end
	table.clear(ctx.conns)
	for _, tween in ctx.activeTweens do
		pcall(function()
			tween:Cancel()
		end)
	end
	table.clear(ctx.activeTweens)
	table.clear(ctx.lastUse)
	table.clear(ctx.rateBuckets)
	table.clear(ctx.seatOwner)
	table.clear(ctx.origCFrame)
	table.clear(ctx.openParts)
end

-- 클라이언트 요청용 조회(테스트·디버그).
function InteractionServer.entryFor(id: string): Entry?
	local ctx = active
	if not ctx then
		return nil
	end
	return ctx.entries[id]
end

-- 검수용: 페이로드 엄격 검증기 노출.
function InteractionServer._validatePayloadForTest(payload: unknown, kind: string): boolean
	local ok = validatePayloadStrict(payload, kind)
	return ok
end

return InteractionServer
