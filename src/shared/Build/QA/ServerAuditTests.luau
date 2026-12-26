--!strict
-- Mode 3 Red-Team Server & Init Audit automated verification suite.
-- Runs cleanly in Roblox Studio (Server context: Play mode runs all tests; Edit mode runs
-- all non-Player tests and reports Play-only tests clearly) and under a Luau mock harness.
-- Restores/cleans every temporary instance and test hook it creates.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EconomyTypes = require(ReplicatedStorage.Shared.Economy.EconomyTypes)
local PlayerSchema = require(ReplicatedStorage.Shared.Economy.PlayerSchema)
local Ids = require(ReplicatedStorage.Shared.Interaction.Ids)

export type TestCaseResult = {
	id: string,
	passed: boolean,
	skipped: boolean,
	detail: string,
}

export type AuditRunReport = {
	ok: boolean,
	passed: number,
	failed: number,
	skipped: number,
	total: number,
	results: { TestCaseResult },
}

local ServerAuditTests = {}

local function getServerRoot(): Instance?
	return ServerScriptService:FindFirstChild("Server")
end

local function makeDeepTable(depth: number): { [string]: any }
	local root: { [string]: any } = {}
	local cur = root
	for _ = 1, depth do
		local nxt: { [string]: any } = {}
		cur.child = nxt
		cur = nxt
	end
	return root
end

local function makeTestCharacter(position: Vector3, withHumanoid: boolean?, health: number?): Model
	local model = Instance.new("Model")
	model.Name = "_AuditTestChar"
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Anchored = true
	hrp.Position = position
	hrp.Parent = model
	if withHumanoid ~= false then
		local hum = Instance.new("Humanoid")
		hum.MaxHealth = 100
		hum.Health = if health ~= nil then health else 100
		hum.Parent = model
	end
	model.PrimaryPart = hrp
	model.Parent = workspace
	return model
end

local function makeTestShopDistrict(shopKey: string, position: Vector3): Folder
	local folder = Instance.new("Folder")
	folder.Name = "_AuditTestDistrict"
	local model = Instance.new("Model")
	model.Name = shopKey
	model:SetAttribute("blockId", shopKey)
	model:SetAttribute("verified", true)
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = Vector3.new(8, 8, 8)
	body.Position = position
	body.Parent = model
	model.PrimaryPart = body
	model.Parent = folder
	folder.Parent = workspace
	return folder
end

local function makeTestProduct(overrides: { [string]: any }): EconomyTypes.ShopProduct
	local base: { [string]: any } = {
		productId = "audit_item",
		name = "Audit Item",
		priceKrw = 1000,
		stock = 10,
		unit = "개",
		category = "편의점",
		kind = "goods",
		priceSource = "estimate",
		priceVerified = false,
		consumable = true,
		toolName = "AuditTool",
	}
	for k, v in overrides do
		base[k] = v
	end
	return base :: any
end

-- Mock DataStore supporting latency, lock inspection, and forced outage simulation.
type MockStoreState = {
	data: { [string]: any },
	getCalls: number,
	updateCalls: number,
	delaySeconds: number,
	failNextUpdates: number,
}

local function makeMockDataStore(): (any, MockStoreState)
	local state: MockStoreState = {
		data = {},
		getCalls = 0,
		updateCalls = 0,
		delaySeconds = 0,
		failNextUpdates = 0,
	}

	local function deepCopy(val: any): any
		if type(val) ~= "table" then
			return val
		end
		local out: { [any]: any } = {}
		for k, v in val do
			out[k] = deepCopy(v)
		end
		return out
	end

	local mock = {}
	function mock:GetAsync(key: string): any
		state.getCalls += 1
		if state.delaySeconds > 0 then
			task.wait(state.delaySeconds)
		end
		return deepCopy(state.data[key])
	end

	function mock:UpdateAsync(key: string, transform: (any) -> any): any
		state.updateCalls += 1
		if state.delaySeconds > 0 then
			task.wait(state.delaySeconds)
		end
		if state.failNextUpdates > 0 then
			state.failNextUpdates -= 1
			error("simulated datastore outage")
		end
		local current = deepCopy(state.data[key])
		local updated = transform(current)
		if updated == nil then
			-- Roblox UpdateAsync aborts write without error when transform returns nil.
			return current
		end
		state.data[key] = deepCopy(updated)
		return deepCopy(updated)
	end

	return mock, state
end

function ServerAuditTests.run(): AuditRunReport
	local results: { TestCaseResult } = {}
	local passedCount = 0
	local failedCount = 0
	local skippedCount = 0

	local function record(id: string, passed: boolean, detail: string, skipped: boolean?)
		local isSkipped = skipped == true
		table.insert(results, {
			id = id,
			passed = passed,
			skipped = isSkipped,
			detail = detail,
		})
		if isSkipped then
			skippedCount += 1
		elseif passed then
			passedCount += 1
		else
			failedCount += 1
		end
	end

	local function runCase(id: string, fn: () -> (boolean, string, boolean?))
		local ok, passOrErr, detail, skipped = pcall(fn)
		if not ok then
			record(id, false, "uncaught error: " .. tostring(passOrErr), false)
			return
		end
		record(id, passOrErr == true, tostring(detail or ""), skipped)
	end

	if not RunService:IsServer() then
		record("ENV_ServerOnly", false, "ServerAuditTests must run on Server", false)
		return {
			ok = false,
			passed = 0,
			failed = 1,
			skipped = 0,
			total = 1,
			results = results,
		}
	end

	local serverRoot = getServerRoot()
	if not serverRoot then
		record("ENV_ServerRoot", false, "ServerScriptService.Server missing", false)
		return {
			ok = false,
			passed = 0,
			failed = 1,
			skipped = 0,
			total = 1,
			results = results,
		}
	end

	local economy = serverRoot:WaitForChild("Economy")
	local interaction = serverRoot:WaitForChild("Interaction")
	local world = serverRoot:WaitForChild("World")

	local CommerceService = require(economy:WaitForChild("CommerceService") :: ModuleScript)
	local InventoryService = require(economy:WaitForChild("InventoryService") :: ModuleScript)
	local Ledger = require(economy:WaitForChild("Ledger") :: ModuleScript)
	local PlayerStore = require(economy:WaitForChild("PlayerStore") :: ModuleScript)
	local RequestGate = require(economy:WaitForChild("RequestGate") :: ModuleScript)
	local ShopRegistry = require(economy:WaitForChild("ShopRegistry") :: ModuleScript)
	local InteractionServer = require(interaction:WaitForChild("InteractionServer") :: ModuleScript)
	local PromptFactory = require(interaction:WaitForChild("PromptFactory") :: ModuleScript)
	local ElevatorService = require(world:WaitForChild("ElevatorService") :: ModuleScript)

	local livePlayer: Player? = Players:GetPlayers()[1]
	local prevDistrict = ShopRegistry.boundDistrict()

	-- ── C-01: ShopRegistry fails closed on nil char, unbound shop, NaN/negative range ──
	runCase("C01_ShopRegistry_FailClosed_NilChar", function()
		local testDistrict = makeTestShopDistrict("강남1길 95", Vector3.new(0, 0, 0))
		ShopRegistry.bind(testDistrict)
		local allowed = ShopRegistry.withinRange("강남1길 95", nil, 6)
		testDistrict:Destroy()
		if prevDistrict then
			ShopRegistry.bind(prevDistrict)
		else
			ShopRegistry._resetForTest()
		end
		if allowed then
			return false, "withinRange returned true when character == nil"
		end
		return true, "nil character rejected"
	end)

	runCase("C01_ShopRegistry_FailClosed_UnboundAndBadRange", function()
		local testDistrict = makeTestShopDistrict("강남1길 95", Vector3.new(0, 0, 0))
		ShopRegistry.bind(testDistrict)
		local nearChar = makeTestCharacter(Vector3.new(1, 0, 0), true, 100)
		local deadChar = makeTestCharacter(Vector3.new(1, 0, 0), true, 0)

		local unboundAllowed = ShopRegistry.withinRange("__nonexistent_shop__", nearChar, 6)
		local noModelAllowed = ShopRegistry.withinRange("vw-194-000001", nearChar, 6)
		local nanAllowed = ShopRegistry.withinRange("강남1길 95", nearChar, 0 / 0)
		local negAllowed = ShopRegistry.withinRange("강남1길 95", nearChar, -5)
		local deadAllowed = ShopRegistry.withinRange("강남1길 95", deadChar, 6)
		local validAllowed = ShopRegistry.withinRange("강남1길 95", nearChar, 6)

		nearChar:Destroy()
		deadChar:Destroy()
		testDistrict:Destroy()
		if prevDistrict then
			ShopRegistry.bind(prevDistrict)
		else
			ShopRegistry._resetForTest()
		end

		if unboundAllowed then
			return false, "unbound shop returned true"
		end
		if noModelAllowed then
			return false, "model-less shop (position == nil) returned true"
		end
		if nanAllowed or negAllowed then
			return false, "NaN or negative maxRange returned true"
		end
		if deadAllowed then
			return false, "dead character (Health == 0) returned true"
		end
		if not validAllowed then
			return false, "valid nearby alive character was wrongly rejected"
		end
		return true, "all fail-closed and valid-range checks passed"
	end)

	-- ── C-02: RequestGate rate limit on reads/flood, deep tables, extra keys, departed leak ──
	runCase("C02_RequestGate_ReadRateLimit", function()
		if not livePlayer then
			return true, "skipped in Edit mode (requires live Player)", true
		end
		local player = livePlayer
		RequestGate.resetForPlayer(player)
		local rejected = false
		for _ = 1, 30 do
			local res = RequestGate.check(player, "GetSnapshot", {})
			if not res.ok and res.error == "cooldown" then
				rejected = true
				break
			end
		end
		RequestGate.resetForPlayer(player)
		if not rejected then
			return false, "30 instant GetSnapshot calls were never rate-limited"
		end
		return true, "GetSnapshot flood throttled"
	end)

	runCase("C02_RequestGate_DeepTableAndUnknownKeys", function()
		if not livePlayer then
			return true, "skipped in Edit mode (requires live Player)", true
		end
		local player = livePlayer
		RequestGate.resetForPlayer(player)
		local deep = makeDeepTable(6)
		deep.shopKey = "강남1길 95"
		local resDeep = RequestGate.check(player, "GetShop", deep)

		local extra = { shopKey = "강남1길 95", forged = 0 / 0 }
		local resExtra = RequestGate.check(player, "GetShop", extra)

		local ctrlChar = { shopKey = "강남1길\00095" }
		local resCtrl = RequestGate.check(player, "GetShop", ctrlChar)
		RequestGate.resetForPlayer(player)

		if resDeep.ok then
			return false, "deep nested table accepted by RequestGate"
		end
		if resExtra.ok then
			return false, "unknown extra key with NaN accepted by RequestGate"
		end
		if resCtrl.ok then
			return false, "control character in shopKey accepted"
		end
		return true, "deep tables, unknown keys, NaN, and control chars rejected"
	end)

	-- ── C-03: Ledger.workShift validation & CommerceService shiftSeconds enforcement ──
	runCase("C03_Ledger_WorkShift_Validation", function()
		local profile = PlayerSchema.default()
		local startCoins = profile.coins
		local jobProd = makeTestProduct({
			productId = "audit_shift",
			kind = "job",
			priceKrw = 0,
			wageKrw = 10300,
			shiftSeconds = 120,
		})

		local emptyReq = Ledger.workShift(profile, jobProd, "shop#job", "", 2, os.time())
		if emptyReq.ok then
			return false, "empty requestId accepted by Ledger.workShift"
		end

		local nanWage = makeTestProduct({
			productId = "audit_shift_nan",
			kind = "job",
			priceKrw = 0,
			wageKrw = 0 / 0,
			shiftSeconds = 120,
		})
		local nanRes = Ledger.workShift(profile, nanWage, "shop#job", "req-nan-1", 2, os.time())
		if nanRes.ok or profile.coins ~= startCoins then
			return false, "NaN wageKrw corrupted coins: " .. tostring(profile.coins)
		end

		local infWage = makeTestProduct({
			productId = "audit_shift_inf",
			kind = "job",
			priceKrw = 0,
			wageKrw = math.huge,
			shiftSeconds = 120,
		})
		local infRes = Ledger.workShift(profile, infWage, "shop#job", "req-inf-1", 2, os.time())
		if infRes.ok or profile.coins ~= startCoins then
			return false, "Inf wageKrw corrupted coins: " .. tostring(profile.coins)
		end

		return true, "workShift rejected empty requestId, NaN, and Inf wages"
	end)

	runCase("C03_Commerce_WorkShift_ShiftSecondsEnforced", function()
		if not livePlayer then
			return true, "skipped in Edit mode (requires live Player)", true
		end
		local player = livePlayer
		local checkFn = (CommerceService :: any)._checkShiftCooldownForTest
		if type(checkFn) ~= "function" then
			return false, "CommerceService has no server-side shiftSeconds enforcement"
		end
		local ok1 = checkFn(player.UserId, 1000, 120)
		local ok2 = checkFn(player.UserId, 1002, 120) -- 2s later (< 120s)
		local ok3 = checkFn(player.UserId, 1125, 120) -- 125s later (>= 120s)
		local clearFn = (CommerceService :: any)._clearShiftCooldownForTest
		if type(clearFn) == "function" then
			clearFn(player.UserId)
		end
		if not ok1 then
			return false, "first shift was wrongly rejected"
		end
		if ok2 then
			return false, "second shift 2s later bypassed 120s shiftSeconds"
		end
		if not ok3 then
			return false, "shift after 120s elapsed was wrongly rejected"
		end
		return true, "server enforces shiftSeconds cooldown across shifts"
	end)

	-- ── C-04: Consumables enforce INVENTORY_LIMIT + NaN/negative price/stock rejected ──
	runCase("C04_Ledger_Buy_ConsumableInventoryLimit", function()
		local profile = PlayerSchema.default()
		profile.coins = 100000
		local prod = makeTestProduct({
			productId = "cu_water",
			priceKrw = 1000,
			consumable = true,
		})
		for i = 1, PlayerSchema.INVENTORY_LIMIT do
			local r =
				Ledger.buy(profile, prod, "강남1길 95", "fill-" .. tostring(i), 50, os.time())
			if not r.ok then
				return false, "failed filling slot " .. tostring(i) .. ": " .. tostring(r.error)
			end
		end
		local over = Ledger.buy(profile, prod, "강남1길 95", "fill-over", 50, os.time())
		if over.ok or #profile.inventory > PlayerSchema.INVENTORY_LIMIT then
			return false,
				string.format(
					"consumable bypassed INVENTORY_LIMIT (count=%d, limit=%d)",
					#profile.inventory,
					PlayerSchema.INVENTORY_LIMIT
				)
		end
		return true, "consumable blocked at INVENTORY_LIMIT"
	end)

	runCase("C04_Ledger_Buy_NaNAndNegativeRejected", function()
		local profile = PlayerSchema.default()
		local startCoins = profile.coins

		local nanStock = Ledger.buy(
			profile,
			makeTestProduct({ priceKrw = 1000 }),
			"강남1길 95",
			"nan-stock",
			0 / 0,
			os.time()
		)
		if nanStock.ok or profile.coins ~= startCoins then
			return false, "NaN stockLeft accepted"
		end

		local nanPrice = Ledger.buy(
			profile,
			makeTestProduct({ priceKrw = 0 / 0 }),
			"강남1길 95",
			"nan-price",
			5,
			os.time()
		)
		if nanPrice.ok or profile.coins ~= startCoins then
			return false, "NaN priceKrw corrupted wallet"
		end

		local negPrice = Ledger.buy(
			profile,
			makeTestProduct({ priceKrw = -5000 }),
			"강남1길 95",
			"neg-price",
			5,
			os.time()
		)
		if negPrice.ok or profile.coins ~= startCoins then
			return false, "negative priceKrw granted free coins"
		end

		return true, "NaN/Inf/negative price and stock rejected"
	end)

	-- ── C-05: Non-consumable preserved + failed UseItem does not pollute usedRequestIds ──
	runCase("C05_Ledger_UseItem_NonConsumablePreserved", function()
		local profile = PlayerSchema.default()
		local notebook = makeTestProduct({
			productId = "cu_notebook",
			name = "노트",
			priceKrw = 1000,
			consumable = false,
			toolName = "Notebook",
		})
		local buyRes = Ledger.buy(profile, notebook, "강남1길 95", "buy-nb-1", 5, os.time())
		if not buyRes.ok then
			return false, "buy setup failed"
		end
		local useRes = Ledger.useItem(profile, "cu_notebook", "use-nb-1", os.time())
		if not useRes.ok then
			return false, "useItem on non-consumable errored: " .. tostring(useRes.error)
		end
		if #profile.inventory ~= 1 then
			return false, "non-consumable item was deleted from inventory"
		end
		return true, "non-consumable item preserved on UseItem"
	end)

	runCase("C05_Ledger_UseItem_NoRequestIdEvictionOnFail", function()
		local profile = PlayerSchema.default()
		local prod = makeTestProduct({ productId = "cu_water", consumable = true })
		Ledger.buy(profile, prod, "강남1길 95", "legit-req-1", 10, os.time())
		for i = 1, PlayerSchema.USED_REQUEST_LIMIT + 5 do
			local failRes =
				Ledger.useItem(profile, "does_not_exist", "spam-" .. tostring(i), os.time())
			if failRes.ok then
				return false, "nonexistent item succeeded"
			end
		end
		local foundLegit = false
		for _, id in profile.usedRequestIds do
			if id == "legit-req-1" then
				foundLegit = true
				break
			end
		end
		if not foundLegit then
			return false, "failed UseItem calls evicted legit-req-1 from usedRequestIds"
		end
		return true, "failed UseItem calls did not pollute usedRequestIds"
	end)

	runCase("C05_Commerce_UseItem_RetryIdempotency", function()
		local profile = PlayerSchema.default()
		local prod = makeTestProduct({ productId = "cu_water", consumable = true })
		Ledger.buy(profile, prod, "강남1길 95", "buy-w-1", 5, os.time())
		-- Simulate CommerceService.handleUseItem path via exported pure helper if present,
		-- or verify Ledger + CommerceService contract directly.
		local useFn = (CommerceService :: any)._useItemForProfileForTest
		if type(useFn) ~= "function" then
			return false,
				"CommerceService pre-checks inventory before Ledger.useItem (breaks retry idempotency)"
		end
		local r1 = useFn(nil, profile, "cu_water", "use-idem-1")
		local r2 = useFn(nil, profile, "cu_water", "use-idem-1")
		if not r1.ok or not r2.ok then
			return false,
				string.format(
					"retry idempotency failed (r1.ok=%s, r2.ok=%s, r2.err=%s)",
					tostring(r1.ok),
					tostring(r2.ok),
					tostring(r2.error)
				)
		end
		return true, "CommerceService UseItem retry is idempotent"
	end)

	-- ── C-06: PlayerStore session locking, lock release, conflict detection, instant leave, Inf coins ──
	runCase("C06_PlayerStore_SessionLock_And_Races", function()
		local setStore = (PlayerStore :: any)._setStoreForTest
		if type(setStore) ~= "function" then
			return false, "PlayerStore lacks injectable store / atomic lock acquisition"
		end

		local mockDs, dsState = makeMockDataStore()
		local testUid = -900001
		local fakePlayer: any = { UserId = testUid, Name = "_AuditP1", Parent = Players }

		-- Seed corrupted Inf coins in store
		dsState.data["profile_" .. tostring(testUid)] = {
			schemaVersion = 1,
			coins = math.huge,
			inventory = {},
			usedRequestIds = {},
			requestCount = 0,
			createdAt = 100,
			updatedAt = 100,
		}

		setStore(mockDs)
		local okTest, testPass, testDetail = pcall(function(): (boolean, string)
			-- 1) load() must acquire _sessionLock via UpdateAsync and sanitize Inf coins
			local prof = PlayerStore.load(fakePlayer)
			local savedRec = dsState.data["profile_" .. tostring(testUid)]
			if
				dsState.updateCalls < 1
				or type(savedRec) ~= "table"
				or savedRec._sessionLock == nil
			then
				return false, "load() did not acquire _sessionLock via UpdateAsync"
			end
			if prof.coins == math.huge or prof.coins ~= prof.coins then
				return false, "Inf coins passed through PlayerStore.load unsanitized"
			end

			-- 2) Lock conflict by another server must return ok = false, "session_locked"
			local originalLock = savedRec._sessionLock
			savedRec._sessionLock = "other-server-lock"
			savedRec._sessionLockAt = os.time()
			PlayerStore.markDirty(fakePlayer)
			local okSave, saveErr = PlayerStore.save(fakePlayer)
			if okSave then
				return false, "save() returned ok=true despite active lock held by another server"
			end
			if saveErr ~= "session_locked" then
				return false, "unexpected lock conflict error: " .. tostring(saveErr)
			end

			-- 3) Restore own lock and release() -> must clear _sessionLock to nil
			savedRec._sessionLock = originalLock
			savedRec._sessionLockAt = os.time()
			PlayerStore.release(fakePlayer)
			local afterRelease = dsState.data["profile_" .. tostring(testUid)]
			if type(afterRelease) == "table" and afterRelease._sessionLock ~= nil then
				return false, "release() did not clear _sessionLock (blocks rejoin saves for 300s)"
			end

			-- 4) Concurrent load() calls must coalesce and never overwrite mutated coins
			local raceUid = -900003
			local racePlayer: any = { UserId = raceUid, Name = "_AuditP3", Parent = Players }
			dsState.data["profile_" .. tostring(raceUid)] = {
				schemaVersion = 1,
				coins = 15000,
				inventory = {},
				usedRequestIds = {},
				requestCount = 0,
				createdAt = 100,
				updatedAt = 100,
			}
			dsState.delaySeconds = 0.05
			local pA: any = nil
			local pB: any = nil
			task.spawn(function()
				pA = PlayerStore.load(racePlayer)
			end)
			task.wait(0.01)
			task.spawn(function()
				pB = PlayerStore.load(racePlayer)
			end)
			local waitedRace = 0
			while (pA == nil or pB == nil) and waitedRace < 1 do
				task.wait(0.02)
				waitedRace += 0.02
			end
			dsState.delaySeconds = 0
			PlayerStore.release(racePlayer)
			if pA == nil or pB == nil or pA ~= pB then
				return false, "concurrent load() returned distinct profile tables (race overwrite)"
			end

			-- 5) Instant leave during yielding load() must NOT leak entry in PlayerStore
			local leaveUid = -900002
			local leavingPlayer: any = { UserId = leaveUid, Name = "_AuditP2", Parent = Players }
			dsState.delaySeconds = 0.05
			local loadDone = false
			task.spawn(function()
				PlayerStore.load(leavingPlayer)
				loadDone = true
			end)
			task.wait(0.01)
			leavingPlayer.Parent = nil
			PlayerStore.release(leavingPlayer)
			local waited = 0
			while not loadDone and waited < 1 do
				task.wait(0.02)
				waited += 0.02
			end
			dsState.delaySeconds = 0
			if PlayerStore.get(leavingPlayer) ~= nil then
				return false, "instant leave during load() leaked profile entry"
			end

			return true,
				"session lock acquire/conflict/release, concurrent load coalesce, Inf sanitization, and instant-leave guard passed"
		end)
		-- Clean up test entries and restore real DataStore handle
		PlayerStore.release(fakePlayer)
		setStore(nil)
		if not okTest then
			return false, "error during PlayerStore test: " .. tostring(testPass)
		end
		return testPass, testDetail
	end)

	-- ── C-07: ElevatorService NaN guard, destroyed-car safety, DWELL, stop() ──
	runCase("C07_ElevatorService_NaN_Destroyed_And_Stop", function()
		if type((ElevatorService :: any).stop) ~= "function" then
			return false, "ElevatorService missing stop() cleanup path"
		end

		local car = Instance.new("Part")
		car.Name = "ElevatorCar"
		car.Anchored = true
		car.Position = Vector3.new(0, 4.5, 0)
		car:SetAttribute("InteractionKind", "ElevatorCar")
		car:SetAttribute("FloorHeight", 10)
		car:SetAttribute("AptFloors", 5)
		car:SetAttribute("ElevatorFloor", 1)
		car.Parent = workspace

		-- NaN targetFloor must be rejected immediately
		ElevatorService.moveTo(car, 0 / 0)
		if car:GetAttribute("ElevatorMoving") == true then
			car:Destroy()
			return false, "NaN targetFloor started infinite elevator descent"
		end

		-- Start valid trip then destroy car mid-trip: must not error or stay moving
		ElevatorService.moveTo(car, 3)
		if car:GetAttribute("ElevatorMoving") ~= true then
			car:Destroy()
			return false, "valid moveTo did not enter Moving state"
		end
		car:Destroy()
		task.wait(0.05)

		-- Start valid short trip and verify Dwelling state holds ElevatorMoving == true
		local shortCar = Instance.new("Part")
		shortCar.Name = "ElevatorCarShort"
		shortCar.Anchored = true
		shortCar.Position = Vector3.new(0, 4.5, 0)
		shortCar:SetAttribute("InteractionKind", "ElevatorCar")
		shortCar:SetAttribute("FloorHeight", 1.0)
		shortCar:SetAttribute("AptFloors", 2)
		shortCar:SetAttribute("ElevatorFloor", 1)
		shortCar.Parent = workspace

		ElevatorService.moveTo(shortCar, 2)
		local waited = 0
		while shortCar:GetAttribute("ElevatorState") == "Moving" and waited < 1.0 do
			task.wait(0.05)
			waited += 0.05
		end
		local stateAfterArrive = shortCar:GetAttribute("ElevatorState")
		local movingDuringDwell = shortCar:GetAttribute("ElevatorMoving")
		-- Re-triggering during Dwell must be ignored
		ElevatorService.moveTo(shortCar, 1)
		local stateAfterRetrigger = shortCar:GetAttribute("ElevatorState")
		shortCar:Destroy()
		task.wait(0.05)

		if
			stateAfterArrive ~= "Dwelling"
			or movingDuringDwell ~= true
			or stateAfterRetrigger ~= "Dwelling"
		then
			return false,
				string.format(
					"elevator did not enforce Dwelling state on arrival (state=%s, moving=%s, after=%s)",
					tostring(stateAfterArrive),
					tostring(movingDuringDwell),
					tostring(stateAfterRetrigger)
				)
		end

		return true,
			"ElevatorService rejected NaN, survived mid-trip Destroy, enforced Dwell, and exposes stop()"
	end)

	-- ── C-08 & H-01 & H-02 & H-04: InteractionServer stop cleanup, unique IDs, nil ancestor, payload ──
	runCase("C08_InteractionServer_StopCleanup_And_PayloadValidation", function()
		local tmpRemotes = Instance.new("Folder")
		tmpRemotes.Name = "_AuditRemotes"
		local tmpDistrict = Instance.new("Folder")
		tmpDistrict.Name = "_AuditDistrict"

		local model = Instance.new("Model")
		model.Name = "AuditSchool"
		model:SetAttribute("blockId", "audit-school-1")
		for _, name in { "GoalWest", "GoalEast", "Podium" } do
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.Position = Vector3.new(0, 2, 0)
			p.Parent = model
		end
		model.Parent = tmpDistrict
		tmpDistrict.Parent = workspace

		local validateFn = (InteractionServer :: any)._validatePayloadForTest
		if type(validateFn) ~= "function" then
			tmpDistrict:Destroy()
			tmpRemotes:Destroy()
			return false, "InteractionServer missing strict NaN/depth payload validation"
		end
		if validateFn({ floor = 0 / 0 }, "ElevatorCall") then
			tmpDistrict:Destroy()
			tmpRemotes:Destroy()
			return false, "NaN payload accepted by InteractionServer"
		end
		if validateFn(makeDeepTable(5), "Door") then
			tmpDistrict:Destroy()
			tmpRemotes:Destroy()
			return false, "deep nested table accepted by InteractionServer"
		end

		local ctx1 = InteractionServer.start(tmpRemotes, tmpDistrict)
		local connCount1 = if type((ctx1 :: any).conns) == "table" then #(ctx1 :: any).conns else 0
		InteractionServer.stop()

		local entriesCount = 0
		local allValidIds = true
		for id in (ctx1 :: any).entries do
			entriesCount += 1
			if not Ids.isValid(id) then
				allValidIds = false
			end
		end

		tmpDistrict:Destroy()
		tmpRemotes:Destroy()

		-- Restore live Studio InteractionServer session if District & Remotes exist
		local liveRemotes = ReplicatedStorage:FindFirstChild("Remotes")
		local liveDistrict = workspace:FindFirstChild("District")
		if
			liveRemotes
			and liveRemotes:IsA("Folder")
			and liveDistrict
			and liveDistrict:IsA("Folder")
		then
			InteractionServer.start(liveRemotes, liveDistrict)
		end

		if connCount1 == 0 then
			return false, "InteractionServer does not track connections for stop() cleanup"
		end
		if entriesCount < 3 then
			return false,
				string.format(
					"duplicate playground IDs overwrote entries (got %d, want 3)",
					entriesCount
				)
		end
		if not allValidIds then
			return false, "generated unique interaction ID violated Ids.isValid"
		end
		return true,
			"InteractionServer tracks connections, rejects NaN/deep payloads, and assigns unique valid IDs"
	end)

	-- ── C-09: GameEvent Ping validation & rate limit ──
	runCase("C09_GameEvent_Ping_Validation_And_RateLimit", function()
		local checkGameEvent = (RequestGate :: any).checkGameEvent
		if type(checkGameEvent) ~= "function" then
			return false,
				"RequestGate.checkGameEvent missing (GameEvent Ping reflection/DoS unguarded)"
		end
		if not livePlayer then
			return true, "skipped Player checks in Edit mode (function exists)", true
		end
		local player = livePlayer
		RequestGate.resetForPlayer(player)

		local tablePing = checkGameEvent(player, "Ping", { huge = "payload" })
		local nanPing = checkGameEvent(player, "Ping", 0 / 0)
		local infPing = checkGameEvent(player, "Ping", math.huge)
		local validPing = checkGameEvent(player, "Ping", 123456)

		local throttled = false
		for _ = 1, 25 do
			if not checkGameEvent(player, "Ping", 123456) then
				throttled = true
				break
			end
		end
		RequestGate.resetForPlayer(player)

		if tablePing or nanPing or infPing then
			return false, "malformed Ping payload (table/NaN/Inf) was accepted"
		end
		if not validPing then
			return false, "valid finite numeric Ping was wrongly rejected"
		end
		if not throttled then
			return false, "25 rapid GameEvent calls were never rate-limited"
		end
		return true, "GameEvent Ping validation and rate limit passed"
	end)

	-- ── H-05: InventoryService Backpack deduplication & respawn takeTool ──
	runCase("H05_InventoryService_BackpackDedup_And_RespawnTakeTool", function()
		if not livePlayer then
			return true, "skipped in Edit mode (requires live Player)", true
		end
		local player = livePlayer
		local toolsFolder = ServerStorage:FindFirstChild("EconomyTools")
		local createdFolder = false
		if not toolsFolder then
			local f = Instance.new("Folder")
			f.Name = "EconomyTools"
			f.Parent = ServerStorage
			toolsFolder = f
			createdFolder = true
		end
		local template = Instance.new("Tool")
		template.Name = "_AuditTool_X"
		template.Parent = toolsFolder

		local backpack = player:FindFirstChildOfClass("Backpack")
		if not backpack then
			template:Destroy()
			if createdFolder and toolsFolder then
				toolsFolder:Destroy()
			end
			return true, "skipped (player has no Backpack)", true
		end

		-- Put 1 copy into Backpack, then call giveToolOnce -> must NOT clone a second copy!
		local existing = template:Clone()
		existing.Parent = backpack

		local prevChar = player.Character
		local tempChar = makeTestCharacter(Vector3.new(0, 5, 0), true, 100)
		player.Character = tempChar

		InventoryService.giveToolOnce(player, "_AuditTool_X")
		local countInBackpack = 0
		for _, c in backpack:GetChildren() do
			if c.Name == "_AuditTool_X" then
				countInBackpack += 1
			end
		end
		local countInChar = 0
		for _, c in tempChar:GetChildren() do
			if c.Name == "_AuditTool_X" then
				countInChar += 1
			end
		end

		-- Now simulate respawn (Character == nil) and call takeTool -> must remove from Backpack!
		player.Character = nil
		local tookDuringRespawn = InventoryService.takeTool(player, "_AuditTool_X")
		local leftInBackpack = backpack:FindFirstChild("_AuditTool_X")

		-- Cleanup
		player.Character = prevChar
		tempChar:Destroy()
		for _, c in backpack:GetChildren() do
			if c.Name == "_AuditTool_X" then
				c:Destroy()
			end
		end
		template:Destroy()
		if createdFolder and toolsFolder then
			toolsFolder:Destroy()
		end

		if countInBackpack + countInChar > 1 then
			return false,
				string.format(
					"giveToolOnce duplicated Tool when already in Backpack (bp=%d, char=%d)",
					countInBackpack,
					countInChar
				)
		end
		if not tookDuringRespawn or leftInBackpack ~= nil then
			return false, "takeTool failed to remove Tool from Backpack when Character == nil"
		end
		return true,
			"InventoryService deduplicates Backpack tools and cleans Backpack during respawn"
	end)

	-- ── H-06: CommerceService.stop() cleanup exists ──
	runCase("H06_CommerceService_StopCleanup", function()
		if type((CommerceService :: any).stop) ~= "function" then
			return false, "CommerceService missing stop() cleanup path"
		end
		return true, "CommerceService.stop() present"
	end)

	-- ── M-01: PromptFactory rejects/sanitizes NaN & negative numbers ──
	runCase("M01_PromptFactory_NumericValidation", function()
		local part = Instance.new("Part")
		part.Name = "_AuditPromptPart"
		part.Anchored = true
		part.Parent = workspace

		local id = Ids.make("AuditBldg", "문", "door")
		local prompt = PromptFactory.attach({
			id = id,
			kind = "Door",
			objectText = "문",
			holdDuration = 0 / 0,
			maxActivationDistance = -10,
			parent = part,
		})
		if not prompt then
			part:Destroy()
			return false, "PromptFactory.attach returned nil for valid target"
		end
		local hd = prompt.HoldDuration
		local dist = prompt.MaxActivationDistance
		part:Destroy()

		if hd ~= hd or hd < 0 then
			return false, "PromptFactory allowed NaN/negative HoldDuration: " .. tostring(hd)
		end
		if dist ~= dist or dist <= 0 then
			return false,
				"PromptFactory allowed NaN/non-positive MaxActivationDistance: " .. tostring(dist)
		end
		return true, "PromptFactory sanitized invalid HoldDuration and MaxActivationDistance"
	end)

	local report: AuditRunReport = {
		ok = failedCount == 0,
		passed = passedCount,
		failed = failedCount,
		skipped = skippedCount,
		total = #results,
		results = results,
	}

	print(
		string.format(
			"[ServerAuditTests] %s (%d/%d passed, %d failed, %d skipped)",
			if report.ok then "PASS" else "FAIL",
			report.passed,
			report.total,
			report.failed,
			report.skipped
		)
	)
	for _, r in results do
		local tag = if r.skipped then "SKIP" elseif r.passed then "PASS" else "FAIL"
		print(string.format("  [%s] %s: %s", tag, r.id, r.detail))
	end

	return report
end

return ServerAuditTests
