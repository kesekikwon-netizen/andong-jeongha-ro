--!strict
-- 하단 인벤토리 바: 보유 물건 슬롯 + 사용 버튼.
-- 데이터는 CommerceService 스냅샷(GetSnapshot)과 GameEvent("InventoryUpdated")를 따르고,
-- 사용 요청은 Remotes.Commerce(RemoteFunction):InvokeServer("UseItem", { productId, requestId }) 규격을 쓴다.

local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local InventoryBar = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local SLOTS = 6
local SLOT = 52

type GroupedItem = {
	productId: string,
	name: string,
	count: number,
	sample: any,
}

local barFrame: Frame? = nil
local renderInventory: ((inv: any) -> ())? = nil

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

local function useItem(productId: string)
	local remote = commerceRemote()
	if not remote then
		return
	end
	local reqId = HttpService:GenerateGUID(false)
	local okCall, res = pcall(function()
		return remote:InvokeServer("UseItem", {
			productId = productId,
			requestId = reqId,
		})
	end)
	if okCall and type(res) == "table" and (res :: any).ok == true then
		local inv = (res :: any).inventory
		if type(inv) == "table" and renderInventory then
			renderInventory(inv)
		end
	end
end

-- 슬롯 1개 그리기.
local function drawSlot(parent: Instance, productId: string, group: GroupedItem)
	local slot = parent:FindFirstChild("Slot_" .. productId) :: Frame?
	if not slot then
		local card, _ = Theme.glassCard(parent)
		card.Name = "Slot_" .. productId
		card.Size = UDim2.fromOffset(SLOT, SLOT)
		card.BackgroundTransparency = 0.35
		slot = card
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, Theme.CORNER_SMALL)
		corner.Parent = card
	end
	local cardFrame = slot :: Frame

	local label = cardFrame:FindFirstChild("Text") :: TextLabel?
	if not label then
		local newLabel = Instance.new("TextLabel")
		newLabel.Name = "Text"
		newLabel.BackgroundTransparency = 1
		newLabel.Size = UDim2.fromScale(1, 0.44)
		newLabel.Position = UDim2.fromScale(0, 0.04)
		newLabel.FontFace = Theme.FONT
		newLabel.TextSize = Theme.SIZE_SMALLER
		newLabel.TextColor3 = Theme.TEXT
		newLabel.TextTruncate = Enum.TextTruncate.AtEnd
		newLabel.Parent = cardFrame
		label = newLabel
	end

	local countLabel = cardFrame:FindFirstChild("Count") :: TextLabel?
	if not countLabel then
		local newCount = Instance.new("TextLabel")
		newCount.Name = "Count"
		newCount.BackgroundTransparency = 1
		newCount.AnchorPoint = Vector2.new(0, 1)
		newCount.Position = UDim2.fromScale(0, 0.66)
		newCount.Size = UDim2.fromScale(1, 0.22)
		newCount.FontFace = Theme.FONT
		newCount.TextSize = Theme.SIZE_SMALLER
		newCount.TextColor3 = Theme.TEXT_DIM
		newCount.Parent = cardFrame
		countLabel = newCount
	end

	local useBtn = cardFrame:FindFirstChild("Use") :: TextButton?
	if not useBtn then
		local newBtn = Instance.new("TextButton")
		newBtn.Name = "Use"
		newBtn.BackgroundColor3 = Theme.ACCENT
		newBtn.AnchorPoint = Vector2.new(0, 1)
		newBtn.Position = UDim2.fromScale(0, 1)
		newBtn.Size = UDim2.fromScale(1, 0.34)
		newBtn.FontFace = Theme.FONT
		newBtn.TextSize = Theme.SIZE_SMALLER
		newBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		newBtn.Text = Strings.invUse
		newBtn.Parent = cardFrame
		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 6)
		btnCorner.Parent = newBtn
		newBtn.Activated:Connect(function()
			useItem(productId)
		end)
	end

	(label :: TextLabel).Text = group.name;
	(countLabel :: TextLabel).Text = string.format("x%d", group.count)
	cardFrame.Visible = true
end

renderInventory = function(inv: any)
	local bar = barFrame
	if not bar or type(inv) ~= "table" then
		return
	end

	-- 기존 슬롯 정리
	for _, child in bar:GetChildren() do
		if child.Name:sub(1, 5) == "Slot_" then
			child:Destroy()
		elseif child.Name:sub(1, 6) == "Holder" then
			for _, sub in child:GetChildren() do
				if sub.Name:sub(1, 5) == "Slot_" then
					sub:Destroy()
				end
			end
		end
	end

	local grouped: { [string]: GroupedItem } = {}
	local order: { string } = {}
	for _, entry in inv do
		if type(entry) ~= "table" or type(entry.productId) ~= "string" then
			continue
		end
		local pid = entry.productId :: string
		local existing = grouped[pid]
		if existing then
			existing.count += 1
		else
			grouped[pid] = {
				productId = pid,
				name = tostring(entry.name or pid),
				count = 1,
				sample = entry,
			}
			table.insert(order, pid)
		end
	end

	for slotIdx, pid in order do
		if slotIdx > SLOTS then
			break
		end
		local holder = bar:FindFirstChild("Holder" .. slotIdx)
		if holder then
			drawSlot(holder, pid, grouped[pid])
		end
	end
end

function InventoryBar.start()
	local _, bottomRight = GuiService:GetGuiInset()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RoInventory"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 35
	screenGui.Parent = playerGui

	local bar, _ = Theme.glassCard(screenGui)
	bar.Name = "Bar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -(bottomRight.Y + 8))
	bar.Size = UDim2.fromOffset(SLOTS * (SLOT + 6) + 6, SLOT + 12)
	bar.BackgroundTransparency = 0.35
	barFrame = bar

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = bar

	for i = 1, SLOTS do
		local holder = Instance.new("Frame")
		holder.Name = "Holder" .. i
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromOffset(SLOT, SLOT)
		holder.LayoutOrder = i
		holder.Parent = bar
		local empty = Theme.glassCard(holder)
		empty.Name = "SlotEmpty"
		empty.Size = UDim2.fromScale(1, 1)
		empty.BackgroundTransparency = 0.6
	end

	-- GameEvent("InventoryUpdated") 구독 + 초기 GetSnapshot 채우기
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild(Config.RemoteFolderName, 30)
		if not remotes then
			return
		end

		local gameEventInst = remotes:WaitForChild(Config.GameEventName, 30)
		if gameEventInst and gameEventInst:IsA("RemoteEvent") then
			gameEventInst.OnClientEvent:Connect(function(action: unknown, payload: unknown)
				if action ~= "InventoryUpdated" or type(payload) ~= "table" then
					return
				end
				if renderInventory then
					renderInventory((payload :: any).inventory)
				end
			end)
		end

		local commerceInst = remotes:WaitForChild(Config.CommerceRemoteName, 30)
		if commerceInst and commerceInst:IsA("RemoteFunction") then
			local okSnap, snap = pcall(function()
				return commerceInst:InvokeServer("GetSnapshot", {})
			end)
			if
				okSnap
				and type(snap) == "table"
				and (snap :: any).ok == true
				and renderInventory
			then
				renderInventory((snap :: any).inventory)
			end
		end
	end)
end

return InventoryBar
