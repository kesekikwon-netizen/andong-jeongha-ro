--!strict
-- 원화(₩) 상거래 서비스. Remotes.Commerce(RemoteFunction) 와 Remotes.GameEvent(RemoteEvent) 배선.
-- 클라이언트 요청 액션:
--   "GetSnapshot"  → 지갑·인벤토리·점포 목록
--   "GetShop"      → 한 점포의 상품 목록(서버 세션 재고 포함)
--   "Buy"          → 구매(원장 원자 처리)
--   "UseItem"      → 소지품 사용(소모품만 사라짐 + 마지막 동일 Tool 회수, 비소모품 유지)
--   "WorkShift"    → 아르바이트 교대 완료(서버 권위 shiftSeconds 쿨다운 강제 + 급여 지급)
-- 서버 → 클라이언트 이벤트(GameEvent):
--   "WalletUpdated" {walletKrw}
--   "InventoryUpdated" {inventory}
--   "Receipt" {receipt}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Economy.Catalog)
local EconomyTypes = require(ReplicatedStorage.Shared.Economy.EconomyTypes)
local PlayerSchema = require(ReplicatedStorage.Shared.Economy.PlayerSchema)
local InventoryService = require(script.Parent.InventoryService)
local Ledger = require(script.Parent.Ledger)
local PlayerStore = require(script.Parent.PlayerStore)
local RequestGate = require(script.Parent.RequestGate)
local ShopRegistry = require(script.Parent.ShopRegistry)

export type PlayerProfile = PlayerSchema.PlayerProfile
export type CommerceResponse = EconomyTypes.CommerceResponse
export type ReceiptRecord = EconomyTypes.ReceiptRecord

local CommerceService = {}

local MIN_SHIFT_SECONDS = 10

-- 서버 세션 재고(카탈로그 stock 은 초기값, 이 테이블은 현재 남은 수량)
local sessionStock: { [string]: number } = {}
-- 플레이어별 아르바이트 교대 쿨다운 만료 시각(os.clock() 기준, shiftSeconds 강제)
local activeShiftUntil: { [number]: number } = {}
local started = false
local conns: { RBXScriptConnection } = {}
local boundRemote: RemoteFunction? = nil

local function stockKey(shopKey: string, productId: string): string
	return shopKey .. "|" .. productId
end

local function getStock(shopKey: string, productId: string, initial: number): number
	local key = stockKey(shopKey, productId)
	local current = sessionStock[key]
	if current == nil then
		sessionStock[key] = initial
		return initial
	end
	return current
end

local function setStock(shopKey: string, productId: string, value: number): ()
	sessionStock[stockKey(shopKey, productId)] = value
end

local function countToolInInventory(profile: PlayerProfile, toolName: string): number
	local n = 0
	for _, item in profile.inventory do
		if item.toolName == toolName then
			n += 1
		end
	end
	return n
end

-- ── 이벤트 발송 ─────────────────────────────────────────────────────────────

local gameEvent: RemoteEvent? = nil

local function getGameEvent(): RemoteEvent?
	if gameEvent and gameEvent.Parent ~= nil then
		return gameEvent
	end
	gameEvent = nil
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		return nil
	end
	local found = remotes:FindFirstChild("GameEvent")
	if found and found:IsA("RemoteEvent") then
		gameEvent = found
		return found
	end
	return nil
end

local function fire(player: Player, action: string, payload: any): ()
	if player.Parent ~= Players then
		return
	end
	local ev = getGameEvent()
	if ev then
		ev:FireClient(player, action, payload)
	end
end

local function notifyWallet(player: Player, profile: PlayerProfile): ()
	if player.Parent ~= Players then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local coins = if leaderstats then leaderstats:FindFirstChild("Coins") else nil
	if coins and coins:IsA("IntValue") then
		coins.Value = profile.coins
	end
	fire(player, "WalletUpdated", { walletKrw = profile.coins })
end

local function notifyInventory(player: Player, profile: PlayerProfile): ()
	fire(player, "InventoryUpdated", { inventory = InventoryService.snapshot(profile) })
end

local function notifyReceipt(player: Player, receipt: ReceiptRecord): ()
	fire(player, "Receipt", { receipt = receipt })
end

-- ── 응답 조립 ───────────────────────────────────────────────────────────────

local function okResponse(profile: PlayerProfile, receipt: ReceiptRecord?): CommerceResponse
	local response: CommerceResponse = {
		ok = true,
		walletKrw = profile.coins,
		inventory = InventoryService.snapshot(profile),
		receipt = receipt,
	}
	return response
end

local function errResponse(errorCode: string, message: string?): CommerceResponse
	return { ok = false, error = errorCode, message = message }
end

local ERROR_MESSAGES: { [string]: string } = {
	gate = "요청을 처리할 수 없습니다.",
	cooldown = "잠시 후 다시 시도해 주세요.",
	distance = "점포 가까이로 이동해 주세요.",
	catalog = "상품 정보를 찾을 수 없습니다.",
	funds = "잔액이 부족합니다.",
	stock = "재고가 부족합니다.",
	inventory = "가방이 가득 찼습니다.",
	internal = "처리 중 문제가 생겼습니다.",
}

-- ── 교대 쿨다운 상태 머신 ──────────────────────────────────────────────────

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

-- ── 액션 처리 ──────────────────────────────────────────────────────────────

type GateArgs = {
	shopKey: string?,
	productId: string?,
	requestId: string?,
}

local function handleGetSnapshot(player: Player): CommerceResponse
	local profile = PlayerStore.load(player)
	if player.Parent ~= Players then
		return errResponse("gate")
	end
	local response = okResponse(profile)
	local shops: { any } = {}
	for _, shop in Catalog.listShops() do
		table.insert(shops, {
			shopKey = shop.shopKey,
			displayName = shop.displayName,
			address = shop.address,
			kindLabel = shop.kindLabel,
			verified = shop.verified,
		})
	end
	(response :: any).shops = shops
	return response
end

local function handleGetShop(player: Player, args: GateArgs): CommerceResponse
	local shopKey = args.shopKey
	if type(shopKey) ~= "string" then
		return errResponse("catalog")
	end
	local shop = Catalog.getShop(shopKey)
	if not shop then
		return errResponse("catalog", "점포를 찾을 수 없습니다.")
	end
	local profile = PlayerStore.load(player)
	if player.Parent ~= Players then
		return errResponse("gate")
	end
	local products: { any } = {}
	for _, product in shop.products do
		table.insert(products, {
			productId = product.productId,
			name = product.name,
			priceKrw = product.priceKrw,
			stock = getStock(shop.shopKey, product.productId, product.stock),
			unit = product.unit,
			category = product.category,
			kind = product.kind,
			wageKrw = product.wageKrw,
			shiftSeconds = product.shiftSeconds,
			priceSource = product.priceSource,
			priceVerified = product.priceVerified,
		})
	end
	local response = okResponse(profile);
	(response :: any).shop = {
		shopKey = shop.shopKey,
		displayName = shop.displayName,
		address = shop.address,
		kindLabel = shop.kindLabel,
		verified = shop.verified,
		products = products,
	}
	return response
end

local function handleBuy(player: Player, args: GateArgs): CommerceResponse
	local profile = PlayerStore.load(player)
	if player.Parent ~= Players then
		return errResponse("gate")
	end
	local shopKey = args.shopKey
	local productId = args.productId
	local requestId = args.requestId
	if type(shopKey) ~= "string" or type(productId) ~= "string" or type(requestId) ~= "string" then
		return errResponse("gate")
	end

	local product, shop = Catalog.getProduct(shopKey, productId)
	if not product or not shop then
		return errResponse("catalog", "상품을 찾을 수 없습니다.")
	end
	if product.kind == "job" then
		return errResponse("catalog", "이 상품은 구매할 수 없습니다.")
	end

	local stockLeft = getStock(shopKey, productId, product.stock)
	local outcome = Ledger.buy(profile, product, shopKey, requestId, stockLeft, os.time())
	if not outcome.ok then
		return errResponse(outcome.error :: string, ERROR_MESSAGES[outcome.error :: string])
	end

	if product.kind == "goods" then
		local after = (outcome.receipt :: ReceiptRecord).stockAfter
		if type(after) == "number" then
			setStock(shopKey, productId, after :: number)
		end
	end
	if product.kind == "goods" and product.toolName then
		InventoryService.giveToolOnce(player, product.toolName)
	end

	PlayerStore.markDirty(player)
	local receipt = outcome.receipt :: ReceiptRecord
	notifyWallet(player, profile)
	notifyInventory(player, profile)
	notifyReceipt(player, receipt)
	return okResponse(profile, receipt)
end

local function executeUseItem(
	player: Player?,
	profile: PlayerProfile,
	productId: string,
	requestId: string
): CommerceResponse
	-- 인벤토리 사전 조회를 제거해 Ledger.useItem 의 멱등 검사가 항상 먼저 돌게 한다.
	local outcome = Ledger.useItem(profile, productId, requestId, os.time())
	if not outcome.ok then
		local code = outcome.error :: string
		local msg = if code == "inventory"
			then "가지고 있지 않습니다."
			else ERROR_MESSAGES[code]
		return errResponse(code, msg)
	end

	local used = outcome.usedItem
	if player and used and used.toolName then
		if outcome.consumed == true then
			-- 같은 Tool 을 가진 잔여 소지품이 0개일 때만 Tool 을 회수한다.
			if countToolInInventory(profile, used.toolName) == 0 then
				InventoryService.takeTool(player, used.toolName)
			end
		else
			-- 비소모품은 회수하지 않고 Tool 을 유지·보장한다.
			InventoryService.giveToolOnce(player, used.toolName)
		end
	end

	local receipt = outcome.receipt :: ReceiptRecord
	if player then
		PlayerStore.markDirty(player)
		notifyInventory(player, profile)
		notifyReceipt(player, receipt)
	end
	return okResponse(profile, receipt)
end

local function handleUseItem(player: Player, args: GateArgs): CommerceResponse
	local profile = PlayerStore.load(player)
	if player.Parent ~= Players then
		return errResponse("gate")
	end
	local productId = args.productId
	local requestId = args.requestId
	if type(productId) ~= "string" or type(requestId) ~= "string" then
		return errResponse("gate")
	end
	return executeUseItem(player, profile, productId, requestId)
end

local function handleWorkShift(player: Player, args: GateArgs): CommerceResponse
	local profile = PlayerStore.load(player)
	if player.Parent ~= Players then
		return errResponse("gate")
	end
	local shopKey = args.shopKey
	local productId = args.productId
	local requestId = args.requestId
	if type(shopKey) ~= "string" or type(productId) ~= "string" or type(requestId) ~= "string" then
		return errResponse("gate")
	end

	local product, shop = Catalog.getProduct(shopKey, productId)
	if not product or not shop then
		return errResponse("catalog", "일자리를 찾을 수 없습니다.")
	end
	if product.kind ~= "job" or type(product.shiftSeconds) ~= "number" then
		return errResponse("catalog", "일자리를 찾을 수 없습니다.")
	end

	local shiftSec = product.shiftSeconds :: number
	local prevUntil = activeShiftUntil[player.UserId]
	local allowedShift, waitSec = checkAndReserveShift(player.UserId, os.clock(), shiftSec)
	if not allowedShift then
		return errResponse(
			"cooldown",
			string.format("근무 중입니다. %d초 후 다시 시도해 주세요.", waitSec)
		)
	end

	local stockLeft = getStock(shopKey, productId, product.stock)
	local outcome = Ledger.workShift(profile, product, shopKey, requestId, stockLeft, os.time())
	if not outcome.ok then
		activeShiftUntil[player.UserId] = prevUntil
		return errResponse(outcome.error :: string, ERROR_MESSAGES[outcome.error :: string])
	end

	local receipt = outcome.receipt :: ReceiptRecord
	if type(receipt.stockAfter) == "number" then
		setStock(shopKey, productId, receipt.stockAfter :: number)
	end

	PlayerStore.markDirty(player)
	notifyWallet(player, profile)
	notifyReceipt(player, receipt)
	return okResponse(profile, receipt)
end

-- 미션 급여. 금액은 서버의 MissionService 만 정한다.
function CommerceService.payMission(
	player: Player,
	title: string,
	wage: number,
	shopKey: string,
	requestId: string
): boolean
	local profile = PlayerStore.load(player)
	if player.Parent ~= Players then
		return false
	end
	local product: EconomyTypes.ShopProduct = {
		productId = "mission",
		name = title,
		priceKrw = 0,
		stock = 1,
		unit = "회",
		category = "알바",
		kind = "job",
		priceSource = "estimate",
		priceVerified = false,
		wageKrw = wage,
		shiftSeconds = MIN_SHIFT_SECONDS,
	}
	local outcome = Ledger.workShift(profile, product, shopKey, requestId, 1, os.time())
	if not outcome.ok then
		return false
	end
	PlayerStore.markDirty(player)
	notifyWallet(player, profile)
	return true
end

-- ── RemoteFunction 바인딩 ──────────────────────────────────────────────────

local function onInvoke(player: Player, action: unknown, args: unknown): CommerceResponse
	if type(action) ~= "string" then
		return errResponse("gate")
	end
	local normalizedArgs: any = if args == nil and action == "GetSnapshot" then {} else args

	local gate = RequestGate.check(player, action :: string, normalizedArgs)
	if not gate.ok then
		return errResponse(gate.error :: string, ERROR_MESSAGES[gate.error :: string])
	end

	local typedArgs = normalizedArgs :: GateArgs
	local ok, response: CommerceResponse = pcall(function(): CommerceResponse
		if action == "GetSnapshot" then
			return handleGetSnapshot(player)
		elseif action == "GetShop" then
			return handleGetShop(player, typedArgs)
		elseif action == "Buy" then
			return handleBuy(player, typedArgs)
		elseif action == "UseItem" then
			return handleUseItem(player, typedArgs)
		elseif action == "WorkShift" then
			return handleWorkShift(player, typedArgs)
		end
		return errResponse("gate")
	end)
	if not ok then
		warn("[Commerce] invoke failed:", response)
		return errResponse("internal")
	end
	return response
end

-- ── 시작·정지 ──────────────────────────────────────────────────────────────

function CommerceService.start(remotes: Instance, district: Instance?): number
	if started then
		return ShopRegistry.count()
	end
	started = true

	local existing = remotes:FindFirstChild("Commerce")
	local remote: RemoteFunction
	if existing and existing:IsA("RemoteFunction") then
		remote = existing
	else
		local created = Instance.new("RemoteFunction")
		created.Name = "Commerce"
		created.Parent = remotes
		remote = created
	end
	boundRemote = remote
	remote.OnServerInvoke = onInvoke

	if district then
		ShopRegistry.bind(district)
	end

	PlayerStore.bind()

	table.insert(
		conns,
		Players.PlayerAdded:Connect(function(player)
			RequestGate.resetForPlayer(player)
			activeShiftUntil[player.UserId] = nil
		end)
	)
	table.insert(
		conns,
		Players.PlayerRemoving:Connect(function(player)
			RequestGate.resetForPlayer(player)
			activeShiftUntil[player.UserId] = nil
		end)
	)

	print(string.format("[Commerce] service started: %d shops bound", ShopRegistry.count()))
	return ShopRegistry.count()
end

function CommerceService.stop(): ()
	for _, conn in conns do
		conn:Disconnect()
	end
	table.clear(conns)
	if boundRemote and boundRemote.Parent ~= nil then
		boundRemote.OnServerInvoke = function(): CommerceResponse
			return errResponse("internal", "상거래 서비스가 준비 중입니다.")
		end
	end
	boundRemote = nil
	table.clear(activeShiftUntil)
	started = false
	gameEvent = nil
end

-- 검수용: 세션 재고·상태 초기화.
function CommerceService._resetForTest(): ()
	CommerceService.stop()
	table.clear(sessionStock)
end

-- 검수용: 교대 쿨다운 상태 머신 직접 검증 헬퍼.
function CommerceService._checkShiftCooldownForTest(
	userId: number,
	now: number,
	shiftSeconds: number
): boolean
	local ok = checkAndReserveShift(userId, now, shiftSeconds)
	return ok
end

function CommerceService._clearShiftCooldownForTest(userId: number): ()
	activeShiftUntil[userId] = nil
end

function CommerceService._useItemForProfileForTest(
	player: Player?,
	profile: PlayerProfile,
	productId: string,
	requestId: string
): CommerceResponse
	return executeUseItem(player, profile, productId, requestId)
end

return CommerceService
