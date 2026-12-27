--!strict
-- 플레이어 상거래 프로필 스키마와 순차 마이그레이션.
-- 저장 모양(schemaVersion 1):
--   coins       원화 지갑(₩)
--   inventory   소지품 목록(InventoryItem)
--   usedRequestIds  최근 지급 방지 멱등 키(최대 USED_REQUEST_LIMIT 개)
--   requestCount    총 요청 수(통계)
--   nightPoints     밤 사냥으로 모은 방울 점수(누적), nightFloated 띄운 좀비 수(누적)
--   nightLook 입은 외형, nightLooks 얻은 외형 번호 목록(shared/Night/Outfits)
--   nightDay·nightDaily·nightStamps·nightWeapons  하루 몫, 도장, 가진 방울총(shared/Night/Progress)
-- 마이그레이션 규칙: 각 버전 함수는 "그 버전에서 다음 버전으로"만 바꾼다.
-- 오염된 데이터(타입이 다른 필드)는 버리고 기본값으로 되돌린다(부분 저장 방지).

local EconomyTypes = require(script.Parent.EconomyTypes)

export type PlayerProfile = EconomyTypes.PlayerProfile
export type InventoryItem = EconomyTypes.InventoryItem

local PlayerSchema = {}

-- 첫 구매(편의점 생수 1,000원 등)를 바로 해 볼 수 있게 용돈 15,000원.
PlayerSchema.DEFAULT_COINS = 15000
PlayerSchema.SCHEMA_VERSION = 1
PlayerSchema.USED_REQUEST_LIMIT = 64
PlayerSchema.INVENTORY_LIMIT = 24

-- ── 기본 프로필 ─────────────────────────────────────────────────────────────

function PlayerSchema.default(): PlayerProfile
	return {
		schemaVersion = PlayerSchema.SCHEMA_VERSION,
		coins = PlayerSchema.DEFAULT_COINS,
		inventory = {},
		usedRequestIds = {},
		requestCount = 0,
		nightPoints = 0,
		nightFloated = 0,
		nightDay = 0,
		nightDaily = 0,
		nightStamps = 0,
		nightWeapons = 1,
		nightLook = 0,
		nightLooks = {},
		createdAt = os.time(),
		updatedAt = os.time(),
	}
end

-- ── 버전별 마이그레이션 ────────────────────────────────────────────────────
-- MIGRATIONS[v] 는 v 버전 프로필을 v+1 버전으로 올린다. 존재하지 않는 버전은 없다.

local MIGRATIONS: { [number]: (any) -> any } = {
	-- 예시(참고용 주석): schemaVersion 2 가 생기면
	--   [1] = function(old) old.schemaVersion = 2; old.newField = default; return old end
}

-- 어떤 모양이 와도 안전하게 프로필로 만든다. 오염 필드는 버린다.
function PlayerSchema.sanitize(raw: any): PlayerProfile
	local profile: PlayerProfile = PlayerSchema.default()

	if typeof(raw) ~= "table" then
		return profile
	end

	if typeof(raw.coins) == "number" and raw.coins >= 0 then
		profile.coins = math.floor(raw.coins)
	end
	if typeof(raw.inventory) == "table" then
		for _, item in raw.inventory do
			if
				typeof(item) == "table"
				and typeof(item.productId) == "string"
				and typeof(item.shopKey) == "string"
				and typeof(item.name) == "string"
			then
				table.insert(profile.inventory, {
					productId = item.productId :: string,
					shopKey = item.shopKey :: string,
					name = item.name :: string,
					toolName = if typeof(item.toolName) == "string" then item.toolName else nil,
					consumable = item.consumable == true,
					acquiredAt = if typeof(item.acquiredAt) == "number" then item.acquiredAt else 0,
				})
				if #profile.inventory >= PlayerSchema.INVENTORY_LIMIT then
					break
				end
			end
		end
	end
	if typeof(raw.usedRequestIds) == "table" then
		for _, id in raw.usedRequestIds do
			if typeof(id) == "string" and #id > 0 then
				table.insert(profile.usedRequestIds, id)
				if #profile.usedRequestIds >= PlayerSchema.USED_REQUEST_LIMIT then
					break
				end
			end
		end
	end
	if typeof(raw.requestCount) == "number" and raw.requestCount >= 0 then
		profile.requestCount = math.floor(raw.requestCount)
	end
	if typeof(raw.nightPoints) == "number" and raw.nightPoints >= 0 then
		profile.nightPoints = math.floor(raw.nightPoints)
	end
	if typeof(raw.nightFloated) == "number" and raw.nightFloated >= 0 then
		profile.nightFloated = math.floor(raw.nightFloated)
	end
	for _, key in { "nightDay", "nightDaily", "nightStamps", "nightWeapons" } do
		local v = raw[key]
		if typeof(v) == "number" and v >= 0 and v < 2 ^ 31 then
			(profile :: any)[key] = math.floor(v)
		end
	end
	if typeof(raw.nightLook) == "number" and raw.nightLook >= -1 and raw.nightLook <= 1000 then
		profile.nightLook = math.floor(raw.nightLook)
	end
	if typeof(raw.nightLooks) == "table" then
		for _, id in raw.nightLooks do
			if
				typeof(id) == "number"
				and id == math.floor(id)
				and id >= 1
				and id <= 1000
				and not table.find(profile.nightLooks, id)
			then
				table.insert(profile.nightLooks, id)
			end
		end
	end
	if typeof(raw.createdAt) == "number" and raw.createdAt > 0 then
		profile.createdAt = math.floor(raw.createdAt)
	end
	if typeof(raw.updatedAt) == "number" and raw.updatedAt > 0 then
		profile.updatedAt = math.floor(raw.updatedAt)
	end

	return profile
end

-- 저장된 데이터(아무 버전)를 현재 스키마로 올린다.
-- 1) sanitize 로 오염을 제거 2) 버전 순서대로 마이그레이션 3) 현재 버전 부여.
function PlayerSchema.migrate(raw: any): PlayerProfile
	local profile = PlayerSchema.sanitize(raw)
	local version: number
	if typeof(raw) == "table" and typeof(raw.schemaVersion) == "number" then
		version = math.floor(raw.schemaVersion)
	else
		version = PlayerSchema.SCHEMA_VERSION -- 구버전 데이터 중 버전 필드가 없던 시절
	end
	if version < 0 then
		version = 0
	end

	while version < PlayerSchema.SCHEMA_VERSION do
		local step = MIGRATIONS[version]
		if step then
			local ok, migrated = pcall(step, profile)
			if ok and typeof(migrated) == "table" then
				profile = PlayerSchema.sanitize(migrated)
			else
				profile = PlayerSchema.sanitize(profile) -- 마이그레이션 실패 시 안전한 기본값
			end
		end
		version += 1
	end

	profile.schemaVersion = PlayerSchema.SCHEMA_VERSION
	return profile
end

-- DataStore 에 넣을 순수 데이터로 바꾼다(메서드·메타테이블 없는 값만).
function PlayerSchema.toData(profile: PlayerProfile): { [string]: any }
	return {
		schemaVersion = profile.schemaVersion,
		coins = profile.coins,
		inventory = table.clone(profile.inventory),
		usedRequestIds = table.clone(profile.usedRequestIds),
		requestCount = profile.requestCount,
		nightPoints = profile.nightPoints,
		nightFloated = profile.nightFloated,
		nightDay = profile.nightDay,
		nightDaily = profile.nightDaily,
		nightStamps = profile.nightStamps,
		nightWeapons = profile.nightWeapons,
		nightLook = profile.nightLook,
		nightLooks = table.clone(profile.nightLooks),
		createdAt = profile.createdAt,
		updatedAt = profile.updatedAt,
	}
end

-- 멱등 키를 기록하고 "이미 본 키인지"를 반환한다. 이미 보던 키면 true.
-- 기록은 최근 USED_REQUEST_LIMIT 개만 유지한다.
function PlayerSchema.markRequestId(profile: PlayerProfile, requestId: string): boolean
	for _, id in profile.usedRequestIds do
		if id == requestId then
			return true
		end
	end
	table.insert(profile.usedRequestIds, requestId)
	while #profile.usedRequestIds > PlayerSchema.USED_REQUEST_LIMIT do
		table.remove(profile.usedRequestIds, 1)
	end
	return false
end

return PlayerSchema
