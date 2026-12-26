--!strict
-- 상점 모달: 상점별 품목·가격·재고·구매, 아르바이트 UI.
-- 데이터는 CommerceService.GetShop (실패 시 Shared.Economy.Catalog 폴백)을 소비하고,
-- 상거래 호출은 Remotes.Commerce(RemoteFunction):InvokeServer 규격을 따른다.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)
local InteractionPanel = require(script.Parent.InteractionPanel)
local ReceiptToast = require(script.Parent.ReceiptToast)

local ShopModal = {}

-- 공유 계약: Shared.Economy.Catalog 를 직접 소비한다(폴백용).
local Catalog: any = nil
do
	local ok, result = pcall(function()
		return require(ReplicatedStorage.Shared.Economy.Catalog)
	end)
	if ok then
		Catalog = result
	end
end

-- 상거래 RemoteFunction 찾기(없으면 nil).
local function commerceRemote(): RemoteFunction?
	local remotes = ReplicatedStorage:FindFirstChild(Config.RemoteFolderName)
	if remotes then
		local remote = remotes:FindFirstChild(Config.CommerceRemoteName)
		if remote and remote:IsA("RemoteFunction") then
			return remote
		end
	end
	return nil
end

-- 서버 GetShop 우선 조회 → 실패 시 Shared.Economy.Catalog 폴백.
local function fetchShop(shopKey: string, commerce: RemoteFunction?): any
	if shopKey == "" then
		return nil
	end
	if commerce then
		local okCall, res = pcall(function()
			return commerce:InvokeServer("GetShop", { shopKey = shopKey })
		end)
		if
			okCall
			and type(res) == "table"
			and (res :: any).ok == true
			and type((res :: any).shop) == "table"
		then
			return (res :: any).shop
		end
	end
	if type(Catalog) == "table" and type((Catalog :: any).getShop) == "function" then
		return (Catalog :: any).getShop(shopKey)
	end
	return nil
end

-- 점포 기본 상품 + 연관 알바(#job) 항목을 표시 목록으로 합친다.
local function collectProducts(def: any, shopKey: string, commerce: RemoteFunction?): { any }
	local out: { any } = {}
	if def and type(def.products) == "table" then
		for _, prod in def.products do
			if type(prod) == "table" then
				local entry = table.clone(prod)
				entry._shopKey = def.shopKey or shopKey
				table.insert(out, entry)
			end
		end
	end
	if shopKey ~= "" and not string.find(shopKey, "#", 1, true) then
		local jobShop = fetchShop(shopKey .. "#job", commerce)
		if jobShop and type(jobShop.products) == "table" then
			for _, jobProd in jobShop.products do
				if type(jobProd) == "table" then
					local entry = table.clone(jobProd)
					entry._shopKey = jobShop.shopKey or (shopKey .. "#job")
					table.insert(out, entry)
				end
			end
		end
	end
	return out
end

local currentShopId: string? = nil

-- 품목 행 1개: 구매(goods/service) 또는 아르바이트(job).
local function itemRow(
	parent: Instance,
	item: any,
	commerce: RemoteFunction?,
	onUpdated: () -> ()
): Frame
	local isJob = item.kind == "job"
	local row, _ = Theme.glassCard(parent)
	row.Name = "Item_" .. tostring(item.productId or item.name)
	row.Size = UDim2.new(1, 0, 0, 60)
	row.BackgroundTransparency = 0.55

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Name"
	nameLabel.BackgroundTransparency = 1
	nameLabel.Position = UDim2.fromOffset(12, 8)
	nameLabel.Size = UDim2.new(1, -156, 0, 22)
	nameLabel.FontFace = Theme.FONT
	nameLabel.TextSize = Theme.SIZE_BODY
	nameLabel.TextColor3 = Theme.TEXT
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.Text = tostring(item.name or "")
	nameLabel.Parent = row

	local priceLabel = Instance.new("TextLabel")
	priceLabel.Name = "Price"
	priceLabel.BackgroundTransparency = 1
	priceLabel.Position = UDim2.fromOffset(12, 32)
	priceLabel.Size = UDim2.new(1, -156, 0, 20)
	priceLabel.FontFace = Theme.FONT
	priceLabel.TextSize = Theme.SIZE_SMALL
	priceLabel.TextColor3 = Theme.MONEY
	priceLabel.TextXAlignment = Enum.TextXAlignment.Left
	if isJob then
		local wageText = Theme.won(item.wageKrw or 0)
		local sec = if type(item.shiftSeconds) == "number" then item.shiftSeconds else nil
		priceLabel.Text = if sec
			then string.format("급여 %s (%d초)", wageText, sec)
			else string.format("급여 %s", wageText)
	else
		local unit = if type(item.unit) == "string" and item.unit ~= "" then item.unit else "개"
		priceLabel.Text = string.format("%s / %s", Theme.won(item.priceKrw or 0), unit)
	end
	priceLabel.Parent = row

	local stockLabel = Instance.new("TextLabel")
	stockLabel.Name = "Stock"
	stockLabel.BackgroundTransparency = 1
	stockLabel.AnchorPoint = Vector2.new(1, 0)
	stockLabel.Position = UDim2.new(1, -104, 0, 10)
	stockLabel.Size = UDim2.fromOffset(56, 18)
	stockLabel.FontFace = Theme.FONT
	stockLabel.TextSize = Theme.SIZE_SMALLER
	stockLabel.TextColor3 = Theme.TEXT_DIM
	stockLabel.TextXAlignment = Enum.TextXAlignment.Right
	stockLabel.Text = if type(item.stock) == "number"
		then string.format("%s %d", Strings.shopStockLeft, item.stock)
		else ""
	stockLabel.Parent = row

	local outOfStock = type(item.stock) == "number" and item.stock <= 0
	local btnLabel = if outOfStock
		then Strings.shopSoldOut
		elseif isJob then Strings.shopWorkStart
		else Strings.shopBuy

	local actionBtn = Theme.button(row, btnLabel, not outOfStock)
	actionBtn.Name = if isJob then "Work" else "Buy"
	actionBtn.AnchorPoint = Vector2.new(1, 0.5)
	actionBtn.Position = UDim2.new(1, -10, 0.5, 0)
	actionBtn.Size = UDim2.fromOffset(88, 44)
	actionBtn.Parent = row
	if outOfStock then
		actionBtn.BackgroundColor3 = Theme.BG_RAISED
		actionBtn.Active = false
	end

	local busy = false
	actionBtn.Activated:Connect(function()
		if busy or outOfStock then
			return
		end
		local remote = commerce or commerceRemote()
		local targetShopKey = if type(item._shopKey) == "string" and item._shopKey ~= ""
			then item._shopKey :: string
			else (currentShopId or "")
		local productId = item.productId
		if not remote or targetShopKey == "" or type(productId) ~= "string" then
			return
		end

		busy = true
		local reqId = HttpService:GenerateGUID(false)
		local actionName = if isJob then "WorkShift" else "Buy"
		local okCall, res = pcall(function()
			return remote:InvokeServer(actionName, {
				shopKey = targetShopKey,
				productId = productId,
				requestId = reqId,
			})
		end)
		busy = false

		if okCall and type(res) == "table" and (res :: any).ok == true then
			onUpdated()
		else
			local msg = if okCall
					and type(res) == "table"
					and type((res :: any).message) == "string"
				then (res :: any).message :: string
				else Strings.commerceError(
					if okCall and type(res) == "table" then (res :: any).error else nil
				)
			ReceiptToast.show(Strings.toastFail, msg)
		end
	end)
	return row
end

-- 상점 모달 열기. payload: { shopId?, label?, kind? }
function ShopModal.open(payload: { [string]: any })
	local shopId = if type(payload.shopId) == "string" then payload.shopId else ""
	currentShopId = shopId
	local commerce = commerceRemote()
	local def = fetchShop(shopId, commerce)
	local titleText = if def and type(def.displayName) == "string"
		then def.displayName :: string
		elseif type(payload.label) == "string" then payload.label :: string
		else Strings.shopTitle

	InteractionPanel.open("shop", {
		label = titleText,
	}, function(content)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = "Items"
		scroll.BackgroundTransparency = 1
		scroll.Size = UDim2.fromScale(1, 1)
		scroll.CanvasSize = UDim2.new()
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.ScrollBarThickness = 4
		scroll.BorderSizePixel = 0
		scroll.Parent = content
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = scroll

		local function render(shopData: any)
			for _, child in scroll:GetChildren() do
				if not child:IsA("UIListLayout") then
					child:Destroy()
				end
			end

			if not shopData then
				local note = Theme.label(
					scroll,
					if shopId ~= "" then Strings.shopEmpty else Strings.shopLoading,
					Theme.SIZE_BODY,
					Theme.TEXT_DIM
				)
				note.Size = UDim2.new(1, 0, 0, 40)
				return
			end

			local products = collectProducts(shopData, shopId, commerce)
			if #products == 0 then
				local empty =
					Theme.label(scroll, Strings.shopEmpty, Theme.SIZE_BODY, Theme.TEXT_DIM)
				empty.Size = UDim2.new(1, 0, 0, 40)
				return
			end

			for idx, product in products do
				local row = itemRow(scroll, product, commerce, function()
					local fresh = fetchShop(shopId, commerce or commerceRemote())
					render(fresh or shopData)
				end)
				row.LayoutOrder = idx
			end
		end

		render(def)
	end)
end

return ShopModal
