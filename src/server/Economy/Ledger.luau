--!strict
-- 원화(₩) 거래 원장. 순수·원자적 함수만 둔다.
-- - 지갑 증감, 재고 감소, 인벤토리 반영을 한 번에 한다(부분 반영 없음).
-- - requestId 로 같은 지급의 중복 처리를 막는다(멱등). 실패한 요청은 usedRequestIds 를 오염시키지 않는다.
-- - 모든 숫자 인자에 대해 NaN/Inf/음수/소수 검증을 수행한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyTypes = require(ReplicatedStorage.Shared.Economy.EconomyTypes)
local PlayerSchema = require(ReplicatedStorage.Shared.Economy.PlayerSchema)

export type PlayerProfile = PlayerSchema.PlayerProfile
export type ShopProduct = EconomyTypes.ShopProduct
export type ReceiptRecord = EconomyTypes.ReceiptRecord
export type InventoryItem = EconomyTypes.InventoryItem

local Ledger = {}

local MAX_SAFE_COINS = 1e12
local MAX_REQUEST_ID_LENGTH = 64

-- ── 내부 유틸 ───────────────────────────────────────────────────────────────

local function cloneInventory(inventory: { InventoryItem }): { InventoryItem }
	local out: { InventoryItem } = {}
	for i, item in inventory do
		out[i] = table.clone(item)
	end
	return out
end

local function isFiniteNumber(n: unknown): boolean
	if type(n) ~= "number" then
		return false
	end
	return n == n and math.abs(n) ~= math.huge
end

local function isFiniteNonNegInt(n: unknown): boolean
	if not isFiniteNumber(n) then
		return false
	end
	local num = n :: number
	return num >= 0 and math.floor(num) == num
end

local function isFinitePosInt(n: unknown): boolean
	return isFiniteNonNegInt(n) and (n :: number) > 0
end

local function isValidRequestId(requestId: unknown): boolean
	return type(requestId) == "string" and #requestId > 0 and #requestId <= MAX_REQUEST_ID_LENGTH
end

-- 읽기 전용 멱등 조회(실패 경로에서 usedRequestIds 링버퍼가 밀려나는 것을 막는다).
local function hasRequestId(profile: PlayerProfile, requestId: string): boolean
	for _, id in profile.usedRequestIds do
		if id == requestId then
			return true
		end
	end
	return false
end

-- ── 구매 ───────────────────────────────────────────────────────────────────

export type BuyOutcome = {
	ok: boolean,
	error: string?,
	receipt: ReceiptRecord?,
	profile: PlayerProfile?,
}

-- 상품 구매: 입력 검증 → 멱등 확인 → 잔액·재고·인벤토리 한도 확인 → 원자 반영.
function Ledger.buy(
	profile: PlayerProfile,
	product: ShopProduct,
	shopKey: string,
	requestId: string,
	stockLeft: number,
	now: number
): BuyOutcome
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

	-- 이미 처리한 요청이면 재고/잔액과 무관하게 멱등 성공을 돌려준다.
	if hasRequestId(profile, requestId) then
		local receipt: ReceiptRecord = {
			requestId = requestId,
			action = "Buy",
			shopKey = shopKey,
			productId = product.productId,
			label = string.format("%s (중복 요청)", product.name),
			amountKrw = 0,
			stockAfter = stockLeft,
			inventoryCount = #profile.inventory,
			at = now,
		}
		return { ok = true, receipt = receipt, profile = profile }
	end

	if stockLeft <= 0 then
		return { ok = false, error = "stock" }
	end
	if profile.coins < product.priceKrw then
		return { ok = false, error = "funds" }
	end
	-- goods(소모품 포함)는 전부 인벤토리에 들어가므로 INVENTORY_LIMIT 을 동일하게 적용한다.
	local isGoods = product.kind == "goods"
	if isGoods and #profile.inventory >= PlayerSchema.INVENTORY_LIMIT then
		return { ok = false, error = "inventory" }
	end

	PlayerSchema.markRequestId(profile, requestId)
	profile.coins -= product.priceKrw
	local stockAfter = stockLeft - 1

	if isGoods then
		table.insert(profile.inventory, {
			productId = product.productId,
			shopKey = shopKey,
			name = product.name,
			toolName = product.toolName,
			consumable = product.consumable == true,
			acquiredAt = now,
		})
	end
	profile.requestCount += 1
	profile.updatedAt = now

	local receipt: ReceiptRecord = {
		requestId = requestId,
		action = "Buy",
		shopKey = shopKey,
		productId = product.productId,
		label = string.format("%s %d원 (%s)", product.name, product.priceKrw, product.unit),
		amountKrw = product.priceKrw,
		stockAfter = stockAfter,
		inventoryCount = #profile.inventory,
		at = now,
	}
	return { ok = true, receipt = receipt, profile = profile }
end

-- ── 아르바이트 ─────────────────────────────────────────────────────────────

export type WorkOutcome = {
	ok: boolean,
	error: string?,
	receipt: ReceiptRecord?,
	profile: PlayerProfile?,
}

-- 교대 완료: wageKrw 를 지급한다. 중복 requestId 는 무시(멱등).
function Ledger.workShift(
	profile: PlayerProfile,
	product: ShopProduct,
	shopKey: string,
	requestId: string,
	stockLeft: number,
	now: number
): WorkOutcome
	if not isValidRequestId(requestId) or type(shopKey) ~= "string" or shopKey == "" then
		return { ok = false, error = "gate" }
	end
	if not isFiniteNumber(now) then
		return { ok = false, error = "gate" }
	end
	if product.kind ~= "job" then
		return { ok = false, error = "catalog" }
	end
	local wage = product.wageKrw
	local shiftSeconds = product.shiftSeconds
	if
		not isFinitePosInt(wage)
		or (wage :: number) > MAX_SAFE_COINS
		or not isFinitePosInt(shiftSeconds)
	then
		return { ok = false, error = "catalog" }
	end
	if not isFiniteNonNegInt(stockLeft) then
		return { ok = false, error = "stock" }
	end
	if not isFiniteNonNegInt(profile.coins) then
		return { ok = false, error = "funds" }
	end

	if hasRequestId(profile, requestId) then
		local receipt: ReceiptRecord = {
			requestId = requestId,
			action = "WorkShift",
			shopKey = shopKey,
			productId = product.productId,
			label = string.format("%s (중복 요청)", product.name),
			amountKrw = 0,
			stockAfter = stockLeft,
			inventoryCount = #profile.inventory,
			at = now,
		}
		return { ok = true, receipt = receipt, profile = profile }
	end

	if stockLeft <= 0 then
		return { ok = false, error = "stock" }
	end
	local wageInt = wage :: number
	if profile.coins + wageInt > MAX_SAFE_COINS then
		return { ok = false, error = "funds" }
	end

	PlayerSchema.markRequestId(profile, requestId)
	profile.coins += wageInt
	profile.requestCount += 1
	profile.updatedAt = now

	local receipt: ReceiptRecord = {
		requestId = requestId,
		action = "WorkShift",
		shopKey = shopKey,
		productId = product.productId,
		label = string.format("%s 급여 %d원", product.name, wageInt),
		amountKrw = -wageInt, -- 수입은 음수(영수증 관례)
		stockAfter = stockLeft - 1,
		inventoryCount = #profile.inventory,
		at = now,
	}
	return { ok = true, receipt = receipt, profile = profile }
end

-- ── 소비 ───────────────────────────────────────────────────────────────────

export type UseOutcome = {
	ok: boolean,
	error: string?,
	receipt: ReceiptRecord?,
	profile: PlayerProfile?,
	usedItem: InventoryItem?,
	consumed: boolean?,
}

-- 소지품 사용: consumable == true 인 물건만 인벤토리에서 제거된다.
-- 비소모품은 인벤토리에 남기고 usedItem 만 반환한다(호출자가 Tool 장착/지급 유지).
function Ledger.useItem(
	profile: PlayerProfile,
	productId: string,
	requestId: string,
	now: number
): UseOutcome
	if not isValidRequestId(requestId) or type(productId) ~= "string" or productId == "" then
		return { ok = false, error = "gate" }
	end
	if not isFiniteNumber(now) then
		return { ok = false, error = "gate" }
	end

	-- 읽기 전용 멱등 검사 먼저 수행: 실패한 요청은 usedRequestIds 에 넣지 않는다.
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

	local receipt: ReceiptRecord = {
		requestId = requestId,
		action = "UseItem",
		productId = productId,
		label = string.format("%s 사용", item.name),
		amountKrw = 0,
		inventoryCount = #profile.inventory,
		at = now,
	}
	return {
		ok = true,
		receipt = receipt,
		profile = profile,
		usedItem = item,
		consumed = consumed,
	}
end

-- ── 조회 ───────────────────────────────────────────────────────────────────

-- 지갑 확인(바뀌지 않음).
function Ledger.balance(profile: PlayerProfile): number
	return profile.coins
end

-- 인벤토리 복사본(표시용).
function Ledger.inventorySnapshot(profile: PlayerProfile): { InventoryItem }
	return cloneInventory(profile.inventory)
end

-- 검수용: 재고 없음·잔액 부족 등 모든 거절 경로를 노출한다.
Ledger.ERRORS = {
	CATALOG = "catalog",
	GATE = "gate",
	STOCK = "stock",
	FUNDS = "funds",
	INVENTORY = "inventory",
}

return Ledger
