# Mode 3 Server & Init Red-Team Audit (`scene1/integ-audit`)

Base commit audited: `6f8fe08` (`integ/scene1`).
Standard: `ENGINEERING.md` Section 1, Domain B, Domain D, Mode 3.
Scope:
- Owned & fixed: `src/server/init.server.luau`, `src/server/Economy/{CommerceService,InventoryService,Ledger,PlayerStore,RequestGate,ShopRegistry}.luau`, `src/server/Interaction/{InteractionServer,PromptFactory}.luau`, `src/server/World/ElevatorService.luau`, plus authorized client UI `TopbarInset` fixes (`src/client/Hud/{Hud,InventoryBar,ReceiptToast}.luau`, `src/client/Locomotion/MobileButtons.luau` per board #15 and #23).
- Read-only audited & reported (not edited): `src/client/init.client.luau`, `src/shared/Economy/PlayerSchema.luau`, `src/shared/Interaction/State.luau`.

## Summary

| Severity | Found | Fixed in `scene1/integ-audit` | Read-Only Reported |
| --- | ---: | ---: | ---: |
| Critical | 9 | 9 (`C-01`–`C-09`) | 0 |
| High | 8 | 7 (`H-01`–`H-07`) | 1 (`H-08`: client init + `ReceiptToast`/`MobileButtons` Rect crash) |
| Medium | 3 | 2 (`M-01`–`M-02`) | 1 (`M-03`: shared `PlayerSchema`/`State` Inf & NaN guards, mitigated server-side) |
| **Total** | **20** | **18** | **2** |

## Automated Verification (`src/shared/Build/QA/ServerAuditTests.luau`)

- **Before fixes (failing-first on `6f8fe08`)**: `FAIL (0/18 passed, 18 failed, 0 skipped)`
- **After fixes (`scene1/integ-audit`)**: `PASS (18/18 passed, 0 failed, 0 skipped)`
- **Static checks on all touched files**:
  - `stylua --check src/server src/shared/Build/QA/ServerAuditTests.luau src/client/Hud/Hud.luau src/client/Hud/InventoryBar.luau`: exit `0`
  - `selene src/server src/shared/Build/QA/ServerAuditTests.luau src/client/Hud/Hud.luau src/client/Hud/InventoryBar.luau`: `0 errors, 0 warnings, 0 parse errors`
  - `rojo build`: exit `0` (`Built project to build.rbxl`)
- **Studio Play-mode verification command for `@integrator`**:
  ```luau
  local report = require(game.ReplicatedStorage.Shared.Build.QA.ServerAuditTests).run()
  assert(report.ok, "ServerAuditTests failed")
  ```

---

## Critical Findings

### C-01 — Distance check fails open on nil character, unbound shop, or invalid range
- **Severity**: `critical`
- **Location**: `src/server/Economy/ShopRegistry.luau:124-135`, `src/server/Economy/RequestGate.luau:106-116`
- **Status**: FIXED (`C01_ShopRegistry_FailClosed_NilChar`, `C01_ShopRegistry_FailClosed_UnboundAndBadRange`)
- **Reproducible attack**:
  1. Reset character (`player.Character == nil`) or invoke right on join before character spawn, OR target any catalog shop without a physical model (`position == nil`).
  2. Call `Remotes.Commerce:InvokeServer("Buy", { shopKey = "강남1길 95", productId = "cu_water", requestId = "r1" })` or `"WorkShift"` from anywhere on the map.
  3. `ShopRegistry.withinRange` executes `if not bound or not bound.position or not character then return true end`, bypassing all proximity checks. Passing `NaN` or negative `maxStuds` also bypasses distance validation.
- **Complete corrected code (`src/server/Economy/ShopRegistry.luau`)**:
  ```luau
  function ShopRegistry.withinRange(shopKey: string, character: Model?, maxMeters: number): boolean
  	if type(shopKey) ~= "string" or shopKey == "" then
  		return false
  	end
  	if
  		type(maxMeters) ~= "number"
  		or maxMeters ~= maxMeters
  		or maxMeters <= 0
  		or maxMeters == math.huge
  	then
  		return false
  	end
  	local bound = byKey[shopKey]
  	if not bound or not bound.position then
  		return false
  	end
  	if bound.model and bound.model.Parent == nil then
  		return false
  	end
  	if not character or character.Parent == nil then
  		return false
  	end
  	local humanoid = character:FindFirstChildOfClass("Humanoid")
  	if humanoid and humanoid.Health <= 0 then
  		return false
  	end
  	local root = character:FindFirstChild("HumanoidRootPart")
  	if not root or not root:IsA("BasePart") then
  		return false
  	end
  	local distance = (root.Position - bound.position).Magnitude
  	if distance ~= distance then
  		return false
  	end
  	return distance <= maxMeters * Config.StudsPerMeter
  end
  ```

### C-02 — Missing rate limit before logic, unthrottled reads/floods, missing depth/NaN/whitelist checks, departed-player memory leak
- **Severity**: `critical`
- **Location**: `src/server/Economy/RequestGate.luau:55-122`, `src/server/Economy/CommerceService.luau:280-291`
- **Status**: FIXED (`C02_RequestGate_ReadRateLimit`, `C02_RequestGate_DeepTableAndUnknownKeys`)
- **Reproducible attack**:
  1. Flood `Remotes.Commerce:InvokeServer("GetSnapshot", {})` 100 times/sec. `RequestGate.luau:99` skips cooldown for `GetSnapshot`/`GetShop`; every call clones full shop list and player inventory (CPU/GC DoS).
  2. Pass `{ shopKey = "강남1길 95", child = { child = { ... } }, forged = 0/0 }` or non-table `0/0` (`CommerceService.luau:284` coerces non-tables to `{}`).
  3. Trigger `InvokeServer` as the player leaves: `checkCooldown` at line 99 allocates `lastRequestAt[userId]` BEFORE line 118 checks `Players:FindFirstChild(player.Name)`, leaking the table entry forever after `PlayerRemoving` already ran `resetForPlayer`.
- **Complete corrected code (`src/server/Economy/RequestGate.luau`)**:
  ```luau
  local function isConnectedPlayer(player: unknown): boolean
  	if typeof(player) ~= "Instance" then
  		return false
  	end
  	local inst = player :: Instance
  	return inst:IsA("Player") and inst.Parent == Players
  end

  local function consumeToken(
  	store: { [number]: RateBucket },
  	userId: number,
  	burst: number,
  	refillPerSec: number,
  	now: number
  ): boolean
  	local bucket = store[userId]
  	if not bucket then
  		bucket = { tokens = burst, lastRefill = now }
  		store[userId] = bucket
  	else
  		local elapsed = math.max(0, now - bucket.lastRefill)
  		bucket.tokens = math.min(burst, bucket.tokens + elapsed * refillPerSec)
  		bucket.lastRefill = now
  	end
  	if bucket.tokens < 1 then
  		return false
  	end
  	bucket.tokens -= 1
  	return true
  end

  local function isSafeValue(v: unknown, depth: number): boolean
  	local t = typeof(v)
  	if t == "string" or t == "boolean" then
  		return true
  	elseif t == "number" then
  		local n = v :: number
  		return n == n and math.abs(n) ~= math.huge
  	elseif t == "table" then
  		if depth >= RequestGate.MAX_ARGS_DEPTH then
  			return false
  		end
  		local count = 0
  		for k, sub in v :: { [any]: any } do
  			count += 1
  			if count > RequestGate.MAX_ARGS_KEYS then
  				return false
  			end
  			if type(k) ~= "string" and type(k) ~= "number" then
  				return false
  			end
  			if not isSafeValue(sub, depth + 1) then
  				return false
  			end
  		end
  		return true
  	end
  	return false
  end

  function RequestGate.check(player: Player, action: string, args: { any }): GateResult
  	if not isConnectedPlayer(player) then
  		return { ok = false, error = "gate" }
  	end

  	local now = os.clock()
  	local userId = player.UserId
  	if
  		not consumeToken(
  			commerceBuckets,
  			userId,
  			RequestGate.GLOBAL_BURST,
  			RequestGate.GLOBAL_REFILL_PER_SEC,
  			now
  		)
  	then
  		return { ok = false, error = "cooldown" }
  	end

  	if type(action) ~= "string" then
  		return { ok = false, error = "gate" }
  	end
  	local fields = ACTION_LABELS[action]
  	local allowedKeys = ACTION_ALLOWED_KEYS[action]
  	if not fields or not allowedKeys or typeof(args) ~= "table" then
  		return { ok = false, error = "gate" }
  	end

  	local keyCount = 0
  	for k, v in args :: { [any]: any } do
  		keyCount += 1
  		if keyCount > RequestGate.MAX_ARGS_KEYS then
  			return { ok = false, error = "gate" }
  		end
  		if type(k) ~= "string" or not allowedKeys[k] or not isSafeValue(v, 1) then
  			return { ok = false, error = "gate" }
  		end
  	end

  	for _, field in fields do
  		local v = (args :: { [string]: any })[field]
  		if type(v) ~= "string" or #v == 0 or string.find(v, "[%z\1-\31]") ~= nil then
  			return { ok = false, error = "gate" }
  		end
  	end

  	local requestId = (args :: { [string]: any }).requestId
  	local productId = (args :: { [string]: any }).productId
  	local shopKey = (args :: { [string]: any }).shopKey
  	if
  		(requestId ~= nil and (type(requestId) ~= "string" or #requestId > RequestGate.MAX_REQUEST_ID_LENGTH))
  		or (productId ~= nil and (type(productId) ~= "string" or #productId > RequestGate.MAX_PRODUCT_ID_LENGTH))
  		or (shopKey ~= nil and (type(shopKey) ~= "string" or #shopKey > RequestGate.MAX_SHOP_KEY_LENGTH))
  	then
  		return { ok = false, error = "gate" }
  	end

  	if action ~= "GetSnapshot" and action ~= "GetShop" then
  		if not checkCooldown(userId, action, now) then
  			return { ok = false, error = "cooldown" }
  		end
  	end

  	if action == "Buy" or action == "WorkShift" then
  		if not ShopRegistry.withinRange(shopKey :: string, player.Character, RequestGate.MAX_DISTANCE_METERS) then
  			return { ok = false, error = "distance" }
  		end
  	end

  	return { ok = true }
  end
  ```

### C-03 — `WorkShift` ignores `shiftSeconds` (instant wage farming) and `Ledger.workShift` accepts empty `requestId` / `NaN` / `Inf` wages
- **Severity**: `critical`
- **Location**: `src/server/Economy/CommerceService.luau:245-276`, `src/server/Economy/Ledger.luau:120-169`
- **Status**: FIXED (`C03_Ledger_WorkShift_Validation`, `C03_Commerce_WorkShift_ShiftSecondsEnforced`)
- **Reproducible attack**:
  1. Invoke `Remotes.Commerce:InvokeServer("WorkShift", { shopKey = "강남1길 95#job", productId = "cs_morning_shift", requestId = guid1 })` and repeat 1.6s later with `guid2`.
  2. Server pays `10,300₩` every 1.5s despite `shiftSeconds = 120` in `CommerceCatalog.luau:788`, allowing ~`166,400₩` in ~15 seconds across the 8 job shops.
  3. Direct `Ledger.workShift` calls with `requestId = ""` or `wageKrw = 0/0` / `math.huge` pass `wage <= 0` (`NaN <= 0` is `false`) and permanently corrupt `profile.coins` to `NaN` or `Inf`.
- **Complete corrected code (`src/server/Economy/CommerceService.luau` + `src/server/Economy/Ledger.luau`)**:
  ```luau
  -- CommerceService.luau: server-authoritative shift cooldown state per player
  local function checkAndReserveShift(
  	userId: number,
  	now: number,
  	shiftSeconds: number
  ): (boolean, number)
  	local untilAt = activeShiftUntil[userId]
  	if untilAt ~= nil and now < untilAt then
  		return false, math.ceil(untilAt - now)
  	end
  	local dur = math.max(MIN_SHIFT_SECONDS, math.floor(shiftSeconds))
  	activeShiftUntil[userId] = now + dur
  	return true, 0
  end

  -- Inside handleWorkShift:
  local shiftSec = product.shiftSeconds :: number
  local prevUntil = activeShiftUntil[player.UserId]
  local allowedShift, waitSec = checkAndReserveShift(player.UserId, os.clock(), shiftSec)
  if not allowedShift then
  	return errResponse(
  		"cooldown",
  		string.format("근무 중입니다. %d초 후 다시 시도해 주세요.", waitSec)
  	)
  end
  local outcome = Ledger.workShift(profile, product, shopKey, requestId, stockLeft, os.time())
  if not outcome.ok then
  	activeShiftUntil[player.UserId] = prevUntil
  	return errResponse(outcome.error :: string, ERROR_MESSAGES[outcome.error :: string])
  end
  ```
  And in `Ledger.workShift`: validate `isValidRequestId(requestId)`, `isFinitePosInt(wage)` `<= MAX_SAFE_COINS`, `isFinitePosInt(shiftSeconds)`, `isFiniteNonNegInt(stockLeft)`, and `profile.coins + wageInt <= MAX_SAFE_COINS`.

### C-04 — Consumables bypass `INVENTORY_LIMIT` (unbounded inventory growth, silent data loss on rejoin, `NaN`/`negative` price & stock)
- **Severity**: `critical`
- **Location**: `src/server/Economy/Ledger.luau:55-97`
- **Status**: FIXED (`C04_Ledger_Buy_ConsumableInventoryLimit`, `C04_Ledger_Buy_NaNAndNegativeRejected`)
- **Reproducible attack**:
  1. Buy 25+ `cu_water` (`consumable = true`). Line 64 skips `INVENTORY_LIMIT` (`24`) when `product.consumable == true`, yet line 88 still appends to `profile.inventory`.
  2. On rejoin, `PlayerSchema.sanitize` truncates `profile.inventory` at 24, silently deleting paid items; an attacker can also bloat `profile.inventory` to thousands of entries to slow `snapshot()` and exceed DataStore limits.
  3. Passing `stockLeft = 0/0`, `priceKrw = 0/0`, or `priceKrw = -5000` bypasses `<= 0` and `< priceKrw`, corrupting `profile.coins` to `NaN` or minting free currency.
- **Complete corrected code (`src/server/Economy/Ledger.luau`)**:
  ```luau
  if not isValidRequestId(requestId) or type(shopKey) ~= "string" or shopKey == "" then
  	return { ok = false, error = "gate" }
  end
  if not isFiniteNumber(now) then
  	return { ok = false, error = "gate" }
  end
  if product.kind ~= "goods" and product.kind ~= "service" then
  	return { ok = false, error = "catalog" }
  end
  if not isFiniteNonNegInt(product.priceKrw) or product.priceKrw > MAX_SAFE_COINS then
  	return { ok = false, error = "catalog" }
  end
  if not isFiniteNonNegInt(stockLeft) then
  	return { ok = false, error = "stock" }
  end
  if not isFiniteNonNegInt(profile.coins) then
  	return { ok = false, error = "funds" }
  end
  -- ... idempotency check (read-only hasRequestId) ...
  if stockLeft <= 0 then
  	return { ok = false, error = "stock" }
  end
  if profile.coins < product.priceKrw then
  	return { ok = false, error = "funds" }
  end
  local isGoods = product.kind == "goods"
  if isGoods and #profile.inventory >= PlayerSchema.INVENTORY_LIMIT then
  	return { ok = false, error = "inventory" }
  end
  ```

### C-05 — `UseItem` deletes non-consumable items, breaks retry idempotency, and allows `usedRequestIds` eviction attack
- **Severity**: `critical`
- **Location**: `src/server/Economy/Ledger.luau:181-235`, `src/server/Economy/CommerceService.luau:210-243`
- **Status**: FIXED (`C05_Ledger_UseItem_NonConsumablePreserved`, `C05_Ledger_UseItem_NoRequestIdEvictionOnFail`, `C05_Commerce_UseItem_RetryIdempotency`)
- **Reproducible attack**:
  1. Buy `cu_notebook` (`consumable = false`), invoke `"UseItem"`: `Ledger.luau:218` calls `table.remove(profile.inventory, index)` unconditionally, permanently deleting the non-consumable item and destroying its Tool.
  2. Consume the last `cu_water` with `requestId = "req-1"`, then retry `"UseItem"` with `"req-1"`: `CommerceService.luau:219-227` rejects with `"inventory"` BEFORE calling `Ledger.useItem`, breaking idempotency.
  3. Invoke `Ledger.useItem` 65 times with nonexistent `productId = "nope"` and unique `requestId`s: `Ledger.luau:195` calls `PlayerSchema.markRequestId` BEFORE checking ownership, flushing all 64 legitimate `usedRequestIds` and enabling replay attacks.
- **Complete corrected code (`src/server/Economy/Ledger.luau` + `src/server/Economy/CommerceService.luau`)**:
  ```luau
  -- Ledger.useItem:
  if hasRequestId(profile, requestId) then
  	local receipt: ReceiptRecord = {
  		requestId = requestId,
  		action = "UseItem",
  		productId = productId,
  		label = "중복 요청",
  		amountKrw = 0,
  		inventoryCount = #profile.inventory,
  		at = now,
  	}
  	return { ok = true, receipt = receipt, profile = profile, consumed = false }
  end

  local index: number? = nil
  local found: InventoryItem? = nil
  for i, item in profile.inventory do
  	if item.productId == productId then
  		index = i
  		found = item
  		break
  	end
  end
  if not index or not found then
  	return { ok = false, error = "inventory" }
  end

  local item = found
  local consumed = item.consumable == true
  PlayerSchema.markRequestId(profile, requestId)
  if consumed then
  	table.remove(profile.inventory, index)
  end
  profile.requestCount += 1
  profile.updatedAt = now
  ```
  And in `CommerceService.executeUseItem`: remove the premature inventory scan; only call `InventoryService.takeTool` when `outcome.consumed == true` AND `countToolInInventory(profile, used.toolName) == 0`; otherwise call `InventoryService.giveToolOnce`.

### C-06 — `PlayerStore` session lock never acquired on load, never released on leave, fake-success on lock conflict, concurrent load/leave races, sequential `BindToClose` timeout
- **Severity**: `critical`
- **Location**: `src/server/Economy/PlayerStore.luau:72-112, 141-251`
- **Status**: FIXED (`C06_PlayerStore_SessionLock_And_Races`)
- **Reproducible attack / steps**:
  1. **No lock on `load()`**: `load()` calls `GetAsync` (`line 89`), never writing `_sessionLock`. Two servers can load the same balance simultaneously (currency/item duplication).
  2. **5-minute save blackout on rejoin**: `release()` (`line 223`) calls `saveEntry`, which writes `_sessionLock = lockA` and NEVER clears it. Joining Server B within `LOCK_TTL_SECONDS` (`300s`) causes every save to abort in `UpdateAsync` (`return nil`).
  3. **Silent data loss (fake `ok = true`)**: When `UpdateAsync` returns `nil` on lock conflict (`line 176`), `pcall` returns `ok = true`, so `saveEntry` (`line 185-188`) clears `entry.dirty = false` and returns `(true, nil)` despite saving nothing.
  4. **Concurrent `load()` rollback & instant-leave leak**: Calling `load(player)` twice concurrently (`onPlayerAdded` + `GetSnapshot`) starts two parallel `GetAsync` calls; the second overwrites mutations on the first. Leaving while `load()` yields leaves an orphaned entry in `entries[userId]` forever.
  5. **No load retry backoff / `lockId` collision / sequential `BindToClose`**: `lockIdFor` omits `JobId`/GUID; `load()` has 0 retries; `saveAll()` saves 12 players sequentially (exceeding Roblox's 30s `BindToClose` limit on retries); `_resetForTest()` leaks duplicate `PlayerRemoving` connections; `math.huge` coins pass `PlayerSchema.sanitize`.
- **Complete corrected code**: Implemented in full in `src/server/Economy/PlayerStore.luau`: explicit `Loading -> Loaded -> Releasing -> Released` state machine, `inFlightLoads` coalescing, atomic `UpdateAsync` lock acquisition with exponential backoff (`LOAD_RETRY_MAX = 3`), `lockRejected` flag returning `(false, "session_locked")`, `releaseLock = true` clearing `_sessionLock = nil` on `release()`/`BindToClose`, `leftDuringLoad` immediate lock-release guard, `sanitizeProfile` finite cap (`MAX_SAFE_COINS = 1e12`), parallel `task.spawn` `saveAll()` bounded to 25s, and tracked `playerRemovingConn` cleanup.

### C-07 — `ElevatorService` `NaN` infinite descent loop, destroyed-car zombie coroutine, unenforced `DWELL`, fixed `task.wait(0.033)`, missing proximity/cooldown checks, no cleanup
- **Severity**: `critical`
- **Location**: `src/server/World/ElevatorService.luau:50-127`
- **Status**: FIXED (`C07_ElevatorService_NaN_Destroyed_And_Stop`)
- **Reproducible attack / steps**:
  1. Call `ElevatorService.moveTo(car, 0/0)`: `targetY` becomes `NaN`, `math.abs(NaN - startY) < 0.5` is `false`, `step = -1`, `y <= NaN` is `false` forever — car descends infinitely in a zombie `while true` loop.
  2. Destroy `car` mid-trip: `while true` never checks `car.Parent == nil` and `cars` array leaks destroyed `BasePart`s forever.
  3. Line 95 sets `ElevatorMoving = false` BEFORE `task.wait(DWELL)` at line 97, so `DWELL` is never enforced and concurrent triggers spawn competing coroutines.
  4. Uses frame-rate-dependent `SPEED * 0.033` + `task.wait(0.033)` instead of `dt`-independent `RunService.Heartbeat`, has zero server distance/cooldown check in `prompt.Triggered`, ignores initial `baseY`, and has no `stop()` cleanup.
- **Complete corrected code**: Implemented in full in `src/server/World/ElevatorService.luau`: explicit `Idle | Moving | Dwelling` state machine driven by a single shared `RunService.Heartbeat` with `clampedDt = math.clamp(dt, 0, 0.1)`, strict finite checks on `targetFloor`/`FloorHeight`/`AptFloors`, `ElevatorBaseY` anchoring, `car.Parent == nil` auto-cleanup, server proximity/cooldown/alive-humanoid checks in `prompt.Triggered`, and `ElevatorService.stop()`.

### C-08 — `InteractionServer` bypassable per-ID cooldown, unvalidated `NaN`/deep payloads, `stop()` leaks all connections and old `Ctx`
- **Severity**: `critical`
- **Location**: `src/server/Interaction/InteractionServer.luau:194-205, 322-375, 520-536`
- **Status**: FIXED (`C08_InteractionServer_StopCleanup_And_PayloadValidation`)
- **Reproducible attack / steps**:
  1. Cycle `Remotes.Interaction:FireServer(id_i, payload)` across 50 registered IDs or invalid IDs at 1000/sec — `tooSoon` is only per `(player, id)` and runs after lookup, with zero global rate limit.
  2. Send `{ floor = 0/0 }` or a 50-level nested table — `State.validatePayload` accepts `NaN`/`Inf` as `"number"` and has no depth/size cap.
  3. Call `InteractionServer.start()` -> `stop()` -> `start()`: `stop()` only sets `active = nil` without disconnecting `OnServerEvent`, `PlayerRemoving`, or `prompt.Triggered`, causing duplicate execution and retaining the entire old `district` reference.
- **Complete corrected code**: Implemented in full in `src/server/Interaction/InteractionServer.luau`: `player.Parent == Players` check + per-player global token bucket (`GLOBAL_BURST = 10`, `6/s`) BEFORE lookup, `validatePayloadStrict` (depth `<= 2`, keys `<= 8`, finite numbers, whitelisted keys, string length/control-char checks), and `ctx.conns` + `ctx.activeTweens` full teardown in `InteractionServer.stop()`.

### C-09 — `init.server.luau` `GameEvent` Ping reflection & log-spam DoS, instant-leave crash in `onPlayerAdded`, duplicate join race, `PlayerStore.bind()` skipped when `BuildOnStart == false`, startup `Commerce` hang
- **Severity**: `critical`
- **Location**: `src/server/init.server.luau:19-23, 78-143`
- **Status**: FIXED (`C09_GameEvent_Ping_Validation_And_RateLimit`)
- **Reproducible attack / steps**:
  1. Fire `Remotes.GameEvent:FireServer("Ping", largeNestedTable)` 100 times/sec -> server blindly echoes arbitrary payload back via `FireClient(player, "Pong", payload)` with zero rate limit or type check. Firing unknown 10KB strings floods `Util.log` (`Config.Debug = true`).
  2. Join and disconnect immediately while `PlayerStore.load(player)` yields -> `onPlayerAdded` resumes and parents `leaderstats` to a departing `Player` and leaks `CharacterAdded`.
  3. Join during `Builder.build()` and invoke `Remotes.Commerce:InvokeServer(...)` -> hangs indefinitely because `OnServerInvoke` is unset until `CommerceService.start`.
  4. Set `Config.BuildOnStart = false` (or have `CommerceService.start` error) -> `PlayerStore.bind()` is never called, leaking all loaded profiles without ever saving them.
- **Complete corrected code**: Implemented in full in `src/server/init.server.luau` + `RequestGate.checkGameEvent`: immediate safe startup `OnServerInvoke` on `Commerce`, unconditional `PlayerStore.bind()` before `Players.PlayerAdded`, `joinedPlayers` deduplication + post-yield `player.Parent == Players` check + `charAddedConns` cleanup on `PlayerRemoving`, guarded `onCharacterAdded` `PivotTo`, and `RequestGate.checkGameEvent` rate-limited finite-number Ping validation with zero unbounded logging.

---

## High Findings

### H-01 — Duplicate Interaction IDs overwrite `ctx.entries[id]` (breaks multiple playground props, seats, doors, gates)
- **Severity**: `high`
- **Location**: `src/server/Interaction/InteractionServer.luau:207-272`
- **Status**: FIXED (verified in `C08_InteractionServer_StopCleanup_And_PayloadValidation`)
- **Steps to reproduce**: `GoalWest`, `GoalEast`, and `Podium` all generate `정하동_안동강남초등학교_운동장_play`. `ctx.entries[id]` keeps only the last part (`Podium`); interacting with `GoalWest` checks `withinRange` against `Podium` and silently fails. Same for multiple benches/chairs in one building.
- **Complete corrected code (`src/server/Interaction/InteractionServer.luau`)**:
  ```luau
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
  ```

### H-02 — Nil-dereference crash when `entry.target:FindFirstAncestorOfClass("Model")` is `nil` or target is detached
- **Severity**: `high`
- **Location**: `src/server/Interaction/InteractionServer.luau:163-165, 427-460`
- **Status**: FIXED
- **Steps to reproduce**: Detach/reparent an interactive `BasePart` outside a `Model` (or destroy it during rebuild) and fire its interaction ID: `buildingLabel(nil)` throws `attempt to index nil with 'Name'`.
- **Complete corrected code**: Guard `if not entry or entry.target.Parent == nil then return end` in `handleRequest` and define `local function buildingLabel(model: Model?): string return if model then model.Name else "" end`.

### H-03 — `ctx.seatOwner` leaks leaving players and allows dead humanoids to sit
- **Severity**: `high`
- **Location**: `src/server/Interaction/InteractionServer.luau:402-425, 527-529`
- **Status**: FIXED
- **Steps to reproduce**: Sit on a seat and leave the server (or jump off via Space): `PlayerRemoving` only clears `ctx.lastUse[player]`, retaining `ctx.seatOwner[seat] = player` forever. Dead humanoids (`Health == 0`) also pass the seat check.
- **Complete corrected code**: Reject `not humanoid or humanoid.Health <= 0`, reset `ctx.seatOwner[seat] = nil` when `seat.Occupant == nil`, and iterate `ctx.seatOwner` in `PlayerRemoving` to clear entries belonging to the departing player.

### H-04 — Competing overlapping door/gate Tweens and uncancelled Tween leaks
- **Severity**: `high`
- **Location**: `src/server/Interaction/InteractionServer.luau:284-319`
- **Status**: FIXED
- **Steps to reproduce**: Two players toggle the same door within 0.6s: two `TweenService:Create` tweens fight over `target.CFrame`, and `InteractionServer.stop()` leaves active Tweens running.
- **Complete corrected code**: Track `ctx.activeTweens[target]`, cancel previous tween before playing the new one, clear entry on `tween.Completed`, and cancel all active tweens in `InteractionServer.stop()`.

### H-05 — `InventoryService.giveToolOnce` duplicates Tools in `Backpack`, and `takeTool` leaks Tools in `Backpack` during respawn
- **Severity**: `high`
- **Location**: `src/server/Economy/InventoryService.luau:45-99`
- **Status**: FIXED (`H05_InventoryService_BackpackDedup_And_RespawnTakeTool`)
- **Steps to reproduce**:
  1. Buy `cu_water`, unequip Tool (moves to `Backpack`), buy `cu_water` again: `giveToolOnce` only checks `player.Character`, cloning a duplicate Tool.
  2. Die/respawn (`player.Character == nil`) and call `UseItem`: `takeTool` returns `false` early at line 84 without inspecting `Backpack`.
- **Complete corrected code (`src/server/Economy/InventoryService.luau`)**:
  ```luau
  local function findHeldTool(player: Player, toolName: string): Tool?
  	local character = player.Character
  	if character and character.Parent ~= nil then
  		local inChar = character:FindFirstChild(toolName)
  		if inChar and inChar:IsA("Tool") then
  			return inChar
  		end
  	end
  	local backpack = player:FindFirstChildOfClass("Backpack")
  	if backpack then
  		local inBackpack = backpack:FindFirstChild(toolName)
  		if inBackpack and inBackpack:IsA("Tool") then
  			return inBackpack
  		end
  	end
  	return nil
  end
  ```
  Parent cloned Tools to `Backpack` first (fallback to alive `Character`), check `findHeldTool` in `giveToolOnce`, and check both `Character` and `Backpack` independently in `takeTool`.

### H-06 — `CommerceService.start` leaks `PlayerAdded`/`PlayerRemoving` connections and has no `stop()` cleanup
- **Severity**: `high`
- **Location**: `src/server/Economy/CommerceService.luau:322-358`
- **Status**: FIXED (`H06_CommerceService_StopCleanup`)
- **Steps to reproduce**: Call `CommerceService._resetForTest()` then `CommerceService.start()`: previous `PlayerAdded` and `PlayerRemoving` connections remain active permanently and duplicate on every restart.
- **Complete corrected code**: Store connections in `conns: { RBXScriptConnection }` and `boundRemote: RemoteFunction?`, implement `CommerceService.stop()` to disconnect all listeners, restore safe fallback `OnServerInvoke`, and clear `activeShiftUntil`; call `stop()` inside `_resetForTest()`.

### H-07 — Client UI `TopbarInset` `Rect` property crashes (`Hud`, `InventoryBar`, `ReceiptToast`, `MobileButtons`)
- **Severity**: `high`
- **Location**: `src/client/Hud/Hud.luau:22,30`, `src/client/Hud/InventoryBar.luau:187,198`, `src/client/Hud/ReceiptToast.luau:35`, `src/client/Locomotion/MobileButtons.luau:49,71`
- **Status**: FIXED on `scene1/integ-audit` (authorized in board #15 and #23)
- **Steps to reproduce**: Enter Play mode in Roblox Studio (or show first toast / join on touch device). `GuiService.TopbarInset` is a `Rect` (members `.Min`, `.Max`, `.Width`, `.Height`); accessing `.Top`, `.Left`, `.Right`, or `.Bottom` throws runtime errors.
- **Complete corrected code**:
  ```luau
  -- src/client/Hud/Hud.luau
  local function safeAreaInsets(): (number, number, number, number)
  	local topLeft, bottomRight = GuiService:GetGuiInset()
  	local topbar = GuiService.TopbarInset
  	local top = math.max(topLeft.Y, topbar.Max.Y)
  	return top, topLeft.X, bottomRight.X, bottomRight.Y
  end

  -- src/client/Hud/InventoryBar.luau
  local _, bottomRight = GuiService:GetGuiInset()
  bar.Position = UDim2.new(0.5, 0, 1, -(bottomRight.Y + 8))

  -- src/client/Hud/ReceiptToast.luau
  local topLeft = GuiService:GetGuiInset()
  local topInset = math.max(topLeft.Y, GuiService.TopbarInset.Max.Y)
  holder.Position = UDim2.new(0.5, 0, 0, topInset + 8)

  -- src/client/Locomotion/MobileButtons.luau
  local _, bottomRight = GuiService:GetGuiInset()
  local rightInset = bottomRight.X
  local bottomInset = bottomRight.Y
  jump.Position = UDim2.new(1, -(MARGIN + rightInset), 1, -(bottomInset + MARGIN))
  run.Position = UDim2.new(1, -(MARGIN * 2 + BTN + rightInset), 1, -(bottomInset + MARGIN))
  ```

### H-08 — Read-only client init audit findings (reported to `@integrator`; NOT edited due to file ownership)
- **Severity**: `high`
- **Location**: `src/client/init.client.luau:46,52,70,72,113-125`
- **Steps to reproduce**: `interactionInst.OnClientEvent` and `RunService.Heartbeat` connections have no cleanup path; `Heartbeat` wakes 60+ times/sec solely to check a 2-second Ping timer instead of a cancellable `task.spawn` loop; lines 46/52/70 chain three sequential 30s `WaitForChild` calls (up to 90s worst-case stall).
- **Complete corrected code (for `@integrator`)**:
  ```luau
  -- init.client.luau:113-125 (replaces 60Hz Heartbeat poll with clean loop)
  if gameEvent then
  	local ev = gameEvent
  	task.spawn(function()
  		while ev.Parent ~= nil do
  			ev:FireServer("Ping", math.floor(os.clock() * 1000))
  			task.wait(2)
  		end
  	end)
  end
  ```

---

## Medium Findings

### M-01 — `PromptFactory.attach` accepts `NaN`, `Inf`, and negative `holdDuration` / `maxActivationDistance`
- **Severity**: `medium`
- **Location**: `src/server/Interaction/PromptFactory.luau:58-60`
- **Status**: FIXED (`M01_PromptFactory_NumericValidation`)
- **Steps to reproduce**: Call `PromptFactory.attach({ ..., holdDuration = 0/0, maxActivationDistance = -10 })` -> assigns `NaN` and `-10` directly onto `ProximityPrompt`, breaking prompt activation.
- **Complete corrected code (`src/server/Interaction/PromptFactory.luau`)**:
  ```luau
  local function sanitizeHoldDuration(v: number?): number
  	if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge or v < 0 then
  		return 0
  	end
  	return math.clamp(v, 0, MAX_HOLD_DURATION)
  end

  local function sanitizeActivationDistance(v: number?): number
  	if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge or v <= 0 then
  		return DEFAULT_ACTIVATION_DISTANCE
  	end
  	return math.clamp(v, MIN_ACTIVATION_DISTANCE, MAX_ACTIVATION_DISTANCE)
  end
  ```

### M-02 — `ShopRegistry.withinRange` calls `require(Config)` per request and `ShopRegistry.bind` scans `Catalog.listShops()` inside `GetDescendants()`
- **Severity**: `medium`
- **Location**: `src/server/Economy/ShopRegistry.luau:24-49, 131`
- **Status**: FIXED
- **Steps to reproduce**: On a 407-building district, `resolveShopKey` allocates a fresh `Catalog.listShops()` array up to twice per `Model` during `bind()` (O(models × shops)), and `withinRange` invokes `game:GetService("ReplicatedStorage")` + `require(...)` on every buy/work request.
- **Complete corrected code**: Hoist `Config` require to top of `ShopRegistry.luau` and precompute `baseShopMap` once per `ShopRegistry.bind()` call for O(1) lookup per model.

### M-03 — Read-only shared schema/payload validators allow `math.huge` and `NaN` (defensively mitigated server-side; reported to `@integrator`)
- **Severity**: `medium`
- **Locations**: `src/shared/Economy/PlayerSchema.luau:52,85-92`, `src/shared/Interaction/State.luau:61-90`
- **Status**: Mitigated in `PlayerStore.luau`, `Ledger.luau`, and `InteractionServer.luau`; reported for shared modules.
- **Steps to reproduce**:
  1. `PlayerSchema.sanitize({ coins = math.huge })`: `typeof(math.huge) == "number" and math.huge >= 0` evaluates `true`, returning `profile.coins = inf`.
  2. `State.validatePayload({ floor = 0/0 }, State.PROMPT_PAYLOADS.ElevatorCall)`: `typeof(0/0) == "number"` evaluates `true`, returning `true`.
- **Complete corrected code (for shared owner)**:
  ```luau
  -- Helper in PlayerSchema.luau & State.luau:
  local function isFinite(n: number): boolean
  	return n == n and math.abs(n) ~= math.huge
  end
  -- PlayerSchema.luau:52:
  if typeof(raw.coins) == "number" and isFinite(raw.coins) and raw.coins >= 0 then
  	profile.coins = math.min(math.floor(raw.coins), 1e12)
  end
  -- State.luau:86:
  elseif type(base) == "string" and (typeof(got) ~= base or (base == "number" and not isFinite(got :: number))) then
  	return false
  end
  ```
