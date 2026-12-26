--!strict
-- 플레이어 프로필 영속 저장. DataStoreService + Studio 비인가/오프라인 폴백.
-- - 저장 키: "profile_" .. UserId
-- - 명시적 상태 머신: Loading → Loaded → Releasing → Released
-- - 세션 잠금: load() 에서 UpdateAsync 로 원자 획득, release()/BindToClose 에서 해제
-- - 지수 백오프 재시도(load·save 공통), 동시 load 합류(in-flight coalescing),
--   로딩 중 즉시 퇴장 누수 방지, BindToClose 병렬 제한 시간 저장.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PlayerSchema = require(ReplicatedStorage.Shared.Economy.PlayerSchema)

export type PlayerProfile = PlayerSchema.PlayerProfile
export type EntryState = "Loading" | "Loaded" | "Releasing" | "Released"

local PlayerStore = {}

local STORE_NAME = "PlayerCommerceProfile_v1"
local LOCK_TTL_SECONDS = 300
local LOAD_RETRY_MAX = 3
local SAVE_RETRY_MAX = 3
local RETRY_BASE_DELAY = 0.5
local BIND_TO_CLOSE_DEADLINE_SECONDS = 25
local MAX_SAFE_COINS = 1e12

type Entry = {
	profile: PlayerProfile,
	sessionLock: string,
	fallback: boolean,
	dirty: boolean,
	state: EntryState,
}

type InFlightLoad = {
	done: boolean,
	profile: PlayerProfile?,
}

local entries: { [number]: Entry } = {}
local inFlightLoads: { [number]: InFlightLoad } = {}
local activeReleases: { [number]: boolean } = {}
local leftDuringLoad: { [number]: boolean } = {}

local store: any = nil
local testStoreOverride: any = nil
local storeUsable = false
local playerRemovingConn: RBXScriptConnection? = nil
local closeBound = false
local bound = false

local function isFiniteNonNeg(n: unknown): boolean
	if type(n) ~= "number" then
		return false
	end
	return n == n and math.abs(n) ~= math.huge and n >= 0
end

-- PlayerSchema.migrate 결과에서 Inf/NaN 등 경계 오염을 한 번 더 차단한다.
local function sanitizeProfile(profile: PlayerProfile): PlayerProfile
	if not isFiniteNonNeg(profile.coins) or profile.coins > MAX_SAFE_COINS then
		profile.coins = PlayerSchema.DEFAULT_COINS
	else
		profile.coins = math.floor(profile.coins)
	end
	if not isFiniteNonNeg(profile.requestCount) or profile.requestCount > MAX_SAFE_COINS then
		profile.requestCount = 0
	else
		profile.requestCount = math.floor(profile.requestCount)
	end
	local now = os.time()
	if not isFiniteNonNeg(profile.createdAt) or profile.createdAt <= 0 then
		profile.createdAt = now
	else
		profile.createdAt = math.floor(profile.createdAt)
	end
	if not isFiniteNonNeg(profile.updatedAt) or profile.updatedAt <= 0 then
		profile.updatedAt = now
	else
		profile.updatedAt = math.floor(profile.updatedAt)
	end
	while #profile.inventory > PlayerSchema.INVENTORY_LIMIT do
		table.remove(profile.inventory)
	end
	return profile
end

local function isPlayerConnected(player: any): boolean
	if typeof(player) == "Instance" then
		return (player :: Instance):IsA("Player") and (player :: Instance).Parent == Players
	end
	if type(player) == "table" then
		return player.Parent == Players
	end
	return false
end

local function resolveStore(): (any?, string?)
	if testStoreOverride ~= nil then
		return testStoreOverride, nil
	end
	if store then
		return store, nil
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if not ok then
		return nil,
			if RunService:IsStudio()
				then "studio datastore unauthorized"
				else "datastore unavailable"
	end
	store = result
	return store, nil
end

local function probeStore(): boolean
	if testStoreOverride ~= nil then
		return true
	end
	if storeUsable then
		return true
	end
	if not RunService:IsStudio() then
		storeUsable = true
		return true
	end
	local ds = resolveStore()
	if not ds then
		return false
	end
	local ok = pcall(function()
		return ds:GetAsync("__probe__")
	end)
	storeUsable = ok
	return ok
end

local function newLockId(): string
	local job = if type(game.JobId) == "string" and game.JobId ~= "" then game.JobId else "studio"
	local guid = HttpService:GenerateGUID(false)
	return string.format("%s:%s", job, guid)
end

-- UpdateAsync 로 세션 잠금을 해제한다(로딩 직후 퇴장한 플레이어 정리용).
local function releaseLockOnly(ds: any, userId: number, lockId: string): ()
	pcall(function()
		ds:UpdateAsync("profile_" .. tostring(userId), function(old: any)
			if typeof(old) ~= "table" then
				return nil
			end
			if old._sessionLock ~= lockId then
				return nil
			end
			old._sessionLock = nil
			old._sessionLockAt = nil
			return old
		end)
	end)
end

-- ── 로드 ───────────────────────────────────────────────────────────────────

function PlayerStore.load(player: Player): PlayerProfile
	local userId = player.UserId
	local existing = entries[userId]
	if existing and existing.state == "Loaded" then
		return existing.profile
	end

	-- 동시 load 호출 합류(중복 UpdateAsync 및 구버전 덮어쓰기 차단)
	local inflight = inFlightLoads[userId]
	if inflight then
		while not inflight.done do
			task.wait(0.01)
		end
		local after = entries[userId]
		if after then
			return after.profile
		end
		if inflight.profile then
			return inflight.profile
		end
		return sanitizeProfile(PlayerSchema.default())
	end

	local tracker: InFlightLoad = { done = false, profile = nil }
	inFlightLoads[userId] = tracker
	leftDuringLoad[userId] = nil

	local lockId = newLockId()
	local raw: any = nil
	local fallback = not probeStore()
	local acquiredLock = false

	if not fallback then
		local ds = resolveStore()
		if ds then
			local attempt = 0
			local loadedOk = false
			while attempt < LOAD_RETRY_MAX do
				attempt += 1
				local lockConflict = false
				local ok, result = pcall(function()
					return ds:UpdateAsync("profile_" .. tostring(userId), function(old: any)
						local now = os.time()
						if typeof(old) == "table" and old._sessionLock ~= nil then
							local lockedAt = tonumber(old._sessionLockAt) or 0
							if now - lockedAt < LOCK_TTL_SECONDS and old._sessionLock ~= lockId then
								lockConflict = true
								return nil
							end
						end
						local base: { [string]: any } = if typeof(old) == "table"
							then table.clone(old)
							else PlayerSchema.toData(PlayerSchema.default())
						base._sessionLock = lockId
						base._sessionLockAt = now
						return base
					end)
				end)
				if ok and not lockConflict then
					raw = result
					loadedOk = true
					acquiredLock = true
					break
				end
				if attempt < LOAD_RETRY_MAX then
					task.wait(RETRY_BASE_DELAY * (2 ^ (attempt - 1)))
				end
			end
			if not loadedOk then
				-- 장애 또는 다른 라이브 세션이 잠금 보유 → 읽기 전용 폴백(타 세션 덮어쓰기 금지)
				fallback = true
			end
		else
			fallback = true
		end
	end

	local profile = sanitizeProfile(PlayerSchema.migrate(raw))
	tracker.profile = profile

	-- 로딩 yield 중 플레이어가 이미 퇴장했다면 엔트리를 남기지 않고 잠금만 즉시 반납한다.
	if leftDuringLoad[userId] or not isPlayerConnected(player) then
		leftDuringLoad[userId] = nil
		if acquiredLock then
			local ds = resolveStore()
			if ds then
				releaseLockOnly(ds, userId, lockId)
			end
		end
		tracker.done = true
		inFlightLoads[userId] = nil
		return profile
	end

	local entry: Entry = {
		profile = profile,
		sessionLock = lockId,
		fallback = fallback,
		dirty = false,
		state = "Loaded",
	}
	entries[userId] = entry
	tracker.done = true
	inFlightLoads[userId] = nil
	return profile
end

-- ── 조회 ───────────────────────────────────────────────────────────────────

function PlayerStore.get(player: Player): PlayerProfile?
	local entry = entries[player.UserId]
	return if entry then entry.profile else nil
end

function PlayerStore.markDirty(player: Player)
	local entry = entries[player.UserId]
	if entry and entry.state == "Loaded" then
		entry.dirty = true
	end
end

function PlayerStore.isFallback(player: Player): boolean
	local entry = entries[player.UserId]
	return if entry then entry.fallback else true
end

-- ── 저장 ───────────────────────────────────────────────────────────────────

local function saveEntry(userId: number, entry: Entry, releaseLock: boolean): (boolean, string?)
	if entry.fallback then
		return true, nil -- 메모리 폴백: 원격 저장을 수행하지 않아 타 세션 덮어쓰기를 방지
	end
	local ds = resolveStore()
	if not ds then
		return false, "datastore unavailable"
	end

	sanitizeProfile(entry.profile)
	entry.profile.updatedAt = os.time()
	local data = PlayerSchema.toData(entry.profile)

	local attempt = 0
	while attempt < SAVE_RETRY_MAX do
		attempt += 1
		local lockRejected = false
		local ok, err = pcall(function()
			ds:UpdateAsync("profile_" .. tostring(userId), function(old: any)
				local now = os.time()
				if typeof(old) == "table" and old._sessionLock ~= nil then
					local lockedAt = tonumber(old._sessionLockAt) or 0
					if
						now - lockedAt < LOCK_TTL_SECONDS
						and old._sessionLock ~= entry.sessionLock
					then
						lockRejected = true
						return nil
					end
				end
				if releaseLock then
					data._sessionLock = nil
					data._sessionLockAt = nil
				else
					data._sessionLock = entry.sessionLock
					data._sessionLockAt = now
				end
				return data
			end)
		end)
		if lockRejected then
			-- 다른 활성 세션이 잠금을 보유 중: 거짓 성공을 돌려주지 않고 dirty 를 유지한다.
			return false, "session_locked"
		end
		if ok then
			entry.dirty = false
			return true, nil
		end
		if attempt < SAVE_RETRY_MAX then
			task.wait(RETRY_BASE_DELAY * (2 ^ (attempt - 1)))
		else
			return false, tostring(err)
		end
	end
	return false, "unreachable"
end

function PlayerStore.save(player: Player): (boolean, string?)
	local entry = entries[player.UserId]
	if not entry then
		return false, "not loaded"
	end
	return saveEntry(player.UserId, entry, false)
end

-- 모든 남은 프로필을 병렬 저장하고 세션 잠금을 해제한다(BindToClose 30초 제한 대비).
function PlayerStore.saveAll(): number
	local snapshot: { { userId: number, entry: Entry } } = {}
	for userId, entry in entries do
		if entry.state ~= "Released" then
			entry.state = "Releasing"
			table.insert(snapshot, { userId = userId, entry = entry })
		end
	end

	local remaining = #snapshot
	local saved = 0
	for _, item in snapshot do
		task.spawn(function()
			local ok = saveEntry(item.userId, item.entry, true)
			if ok then
				saved += 1
			end
			item.entry.state = "Released"
			if entries[item.userId] == item.entry then
				entries[item.userId] = nil
			end
			remaining -= 1
		end)
	end

	local deadline = os.clock() + BIND_TO_CLOSE_DEADLINE_SECONDS
	while (remaining > 0 or next(activeReleases) ~= nil) and os.clock() < deadline do
		task.wait(0.05)
	end
	return saved
end

-- ── 정리 ───────────────────────────────────────────────────────────────────

function PlayerStore.release(player: Player): ()
	local userId = player.UserId
	if inFlightLoads[userId] then
		leftDuringLoad[userId] = true
	end
	local entry = entries[userId]
	if not entry or entry.state == "Releasing" or entry.state == "Released" then
		return
	end
	entry.state = "Releasing"
	entries[userId] = nil
	activeReleases[userId] = true
	pcall(saveEntry, userId, entry, true)
	entry.state = "Released"
	activeReleases[userId] = nil
end

-- ── 안전 저장 바인딩 ───────────────────────────────────────────────────────

function PlayerStore.bind(): ()
	if bound then
		return
	end
	bound = true

	if playerRemovingConn then
		playerRemovingConn:Disconnect()
		playerRemovingConn = nil
	end
	playerRemovingConn = Players.PlayerRemoving:Connect(function(player)
		PlayerStore.release(player)
	end)

	if not closeBound then
		closeBound = true
		game:BindToClose(function()
			pcall(function()
				PlayerStore.saveAll()
			end)
		end)
	end
end

-- 테스트·검수용: 결정적 단위 테스트를 위한 목 DataStore 주입(nil 로 복원).
function PlayerStore._setStoreForTest(mockStore: any?): ()
	testStoreOverride = mockStore
end

-- 테스트·검수용: 내부 상태 초기화(리스너 중복 누적 방지 포함).
function PlayerStore._resetForTest(): ()
	if playerRemovingConn then
		playerRemovingConn:Disconnect()
		playerRemovingConn = nil
	end
	table.clear(entries)
	table.clear(inFlightLoads)
	table.clear(activeReleases)
	table.clear(leftDuringLoad)
	store = nil
	testStoreOverride = nil
	storeUsable = false
	bound = false
end

return PlayerStore
