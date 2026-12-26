--!strict
-- 원화(₩) 상거래·게임 이벤트 요청 게이트. 클라이언트 요청을 검증한다(andong-server-authority).
--  - 접속 플레이어 확인 + 전역 토큰 버킷 레이트 리밋을 모든 로직보다 먼저 적용
--  - 액션·인자 런타임 타입, NaN/Inf, 테이블 깊이, 허용 키 화이트리스트, 제어문자 검증
--  - 상태 변경 액션별 쿨다운(요청 스팸 방지)
--  - 캐릭터와 점포의 거리 검증(≤ 6m; 스터드 환산은 ShopRegistry 가 담당)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ShopRegistry = require(script.Parent.ShopRegistry)

local RequestGate = {}

RequestGate.MAX_DISTANCE_METERS = 6
RequestGate.COOLDOWN_SECONDS = 1.5
RequestGate.MAX_REQUEST_ID_LENGTH = 64
RequestGate.MAX_PRODUCT_ID_LENGTH = 64
RequestGate.MAX_SHOP_KEY_LENGTH = 96
RequestGate.MAX_ARGS_DEPTH = 2
RequestGate.MAX_ARGS_KEYS = 8
RequestGate.GLOBAL_BURST = 15
RequestGate.GLOBAL_REFILL_PER_SEC = 10
RequestGate.GAME_EVENT_BURST = 6
RequestGate.GAME_EVENT_REFILL_PER_SEC = 3

local ACTION_LABELS: { [string]: { string } } = {
	GetSnapshot = {},
	GetShop = { "shopKey" },
	Buy = { "shopKey", "productId", "requestId" },
	UseItem = { "productId", "requestId" },
	WorkShift = { "shopKey", "productId", "requestId" },
}

local ACTION_ALLOWED_KEYS: { [string]: { [string]: boolean } } = {
	GetSnapshot = {},
	GetShop = { shopKey = true },
	Buy = { shopKey = true, productId = true, requestId = true },
	UseItem = { productId = true, requestId = true },
	WorkShift = { shopKey = true, productId = true, requestId = true },
}

export type GateResult = { ok: boolean, error: string? }

type RateBucket = {
	tokens: number,
	lastRefill: number,
}

local lastRequestAt: { [number]: { [string]: number } } = {}
local commerceBuckets: { [number]: RateBucket } = {}
local gameEventBuckets: { [number]: RateBucket } = {}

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

-- 테이블 깊이·키 개수·비정상 값(NaN/Inf/함수/userdata)을 재귀 검증한다.
local function isSafeValue(v: unknown, depth: number): boolean
	local t = typeof(v)
	if t == "string" then
		return true
	elseif t == "boolean" then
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

local function hasControlChars(s: string): boolean
	return string.find(s, "[%z\1-\31]") ~= nil
end

-- 같은 플레이어가 같은 상태 변경 액션을 쿨다운 이내에 반복하면 거절.
local function checkCooldown(userId: number, action: string, now: number): boolean
	local perPlayer = lastRequestAt[userId]
	if perPlayer then
		local last = perPlayer[action]
		if last and now - last < RequestGate.COOLDOWN_SECONDS then
			return false
		end
	else
		perPlayer = {}
		lastRequestAt[userId] = perPlayer
	end
	perPlayer[action] = now
	return true
end

function RequestGate.resetForPlayer(player: Player): ()
	local userId = player.UserId
	lastRequestAt[userId] = nil
	commerceBuckets[userId] = nil
	gameEventBuckets[userId] = nil
end

-- 상거래 RemoteFunction 검증 본체.
-- 접속 확인 + 전역 레이트 리밋을 모든 인자 파싱·조회 로직보다 먼저 수행한다.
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
	if not fields or not allowedKeys then
		return { ok = false, error = "gate" }
	end
	if typeof(args) ~= "table" then
		return { ok = false, error = "gate" }
	end

	-- 테이블 크기·깊이·허용 키 화이트리스트·NaN/Inf 검사
	local keyCount = 0
	for k, v in args :: { [any]: any } do
		keyCount += 1
		if keyCount > RequestGate.MAX_ARGS_KEYS then
			return { ok = false, error = "gate" }
		end
		if type(k) ~= "string" or not allowedKeys[k] then
			return { ok = false, error = "gate" }
		end
		if not isSafeValue(v, 1) then
			return { ok = false, error = "gate" }
		end
	end

	-- 필수 문자열 인자·길이·제어문자 검증
	for _, field in fields do
		local v = (args :: { [string]: any })[field]
		if type(v) ~= "string" or #v == 0 or hasControlChars(v) then
			return { ok = false, error = "gate" }
		end
	end

	local requestId = (args :: { [string]: any }).requestId
	local productId = (args :: { [string]: any }).productId
	local shopKey = (args :: { [string]: any }).shopKey
	if
		(
			requestId ~= nil
			and (type(requestId) ~= "string" or #requestId > RequestGate.MAX_REQUEST_ID_LENGTH)
		)
		or (productId ~= nil and (type(productId) ~= "string" or #productId > RequestGate.MAX_PRODUCT_ID_LENGTH))
		or (
			shopKey ~= nil
			and (type(shopKey) ~= "string" or #shopKey > RequestGate.MAX_SHOP_KEY_LENGTH)
		)
	then
		return { ok = false, error = "gate" }
	end

	-- 상태 변경 액션 쿨다운(조회는 위 전역 버킷이 제한한다)
	if action ~= "GetSnapshot" and action ~= "GetShop" then
		if not checkCooldown(userId, action, now) then
			return { ok = false, error = "cooldown" }
		end
	end

	-- 거리 검증(점포 대상 액션만; fail-closed)
	if action == "Buy" or action == "WorkShift" then
		local ok = ShopRegistry.withinRange(
			shopKey :: string,
			player.Character,
			RequestGate.MAX_DISTANCE_METERS
		)
		if not ok then
			return { ok = false, error = "distance" }
		end
	end

	return { ok = true }
end

-- Remotes.GameEvent 수신 검증(Ping 반사 DoS·로그 스팸 차단).
function RequestGate.checkGameEvent(player: Player, action: unknown, payload: unknown): boolean
	if not isConnectedPlayer(player) then
		return false
	end
	if
		not consumeToken(
			gameEventBuckets,
			player.UserId,
			RequestGate.GAME_EVENT_BURST,
			RequestGate.GAME_EVENT_REFILL_PER_SEC,
			os.clock()
		)
	then
		return false
	end
	if type(action) ~= "string" or #action == 0 or #action > 32 then
		return false
	end
	if action == "Ping" then
		if type(payload) ~= "number" then
			return false
		end
		if payload ~= payload or math.abs(payload) == math.huge then
			return false
		end
		if payload < 0 or payload > 1e15 then
			return false
		end
		return true
	end
	return false
end

RequestGate._Config = Config

return RequestGate
