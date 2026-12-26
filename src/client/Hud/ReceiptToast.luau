--!strict
-- 한국형 영수증 토스트: 구매·사용·지급 결과를 상단 중앙 카드로 잠깐 보여준다.
-- Commerce 리모트의 결과 브로드캐스트와 알바 임금 등을 표시한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)

local ReceiptToast = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local stack: Frame? = nil

local function ensure()
	if stack then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoToasts"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 70
	gui.Parent = playerGui

	local topLeft = GuiService:GetGuiInset()
	local topInset = math.max(topLeft.Y, GuiService.TopbarInset.Max.Y)

	local holder = Instance.new("Frame")
	holder.Name = "Stack"
	holder.AnchorPoint = Vector2.new(0.5, 0)
	holder.Position = UDim2.new(0.5, 0, 0, topInset + 8)
	holder.Size = UDim2.fromOffset(320, 400)
	holder.BackgroundTransparency = 1
	holder.Parent = gui

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = holder
	stack = holder
end

-- 토스트 1장: 제목 + 내용(원화 강조 가능).
function ReceiptToast.show(title: string, body: string, money: number?)
	ensure()
	if not stack then
		return
	end
	local card, _ = Theme.glassCard(stack)
	card.Name = "Toast"
	card.Size = UDim2.new(1, 0, 0, 62)
	card.BackgroundTransparency = 0.12

	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(14, 8)
	t.Size = UDim2.new(1, -28, 0, 22)
	t.FontFace = Theme.FONT
	t.TextSize = Theme.SIZE_BODY
	t.TextColor3 = Theme.TEXT
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = title
	t.Parent = card

	local b = Instance.new("TextLabel")
	b.Name = "Body"
	b.BackgroundTransparency = 1
	b.Position = UDim2.fromOffset(14, 32)
	b.Size = UDim2.new(1, -28, 0, 22)
	b.FontFace = Theme.FONT
	b.TextSize = Theme.SIZE_SMALL
	b.TextColor3 = if money ~= nil then Theme.MONEY else Theme.TEXT_DIM
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Text = if money ~= nil then string.format("%s %s", body, Theme.won(money)) else body
	b.Parent = card

	-- 슬라이드 인 + 3초 후 페이드아웃
	card.Position = UDim2.fromOffset(0, -70)
	TweenService
		:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0, 0),
		})
		:Play()

	task.delay(3, function()
		if not card.Parent then
			return
		end
		local fade = TweenService:Create(card, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		fade.Completed:Connect(function()
			card:Destroy()
		end)
		fade:Play()
		for _, d in card:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			end
		end
	end)
end

-- GameEvent 영수증("Receipt") 및 일반 안내("Notice") 이벤트 구독.
function ReceiptToast.start()
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild(Config.RemoteFolderName, 30)
		if not remotes then
			return
		end
		local gameEvent = remotes:WaitForChild(Config.GameEventName, 30)
		if not (gameEvent and gameEvent:IsA("RemoteEvent")) then
			return
		end
		gameEvent.OnClientEvent:Connect(function(action: unknown, payload: unknown)
			if action == "Receipt" and type(payload) == "table" then
				local rec = (payload :: any).receipt
				if type(rec) ~= "table" then
					return
				end
				local recAction = (rec :: any).action
				local label = tostring((rec :: any).label or "")
				local amount = if type((rec :: any).amountKrw) == "number"
					then (rec :: any).amountKrw :: number
					else 0
				local title = if recAction == "Buy"
					then Strings.toastBought
					elseif recAction == "WorkShift" then Strings.toastShiftPay
					elseif recAction == "UseItem" then Strings.toastUsed
					else Strings.toastEarned

				if amount > 0 then
					ReceiptToast.show(title, string.format("%s · 지출", label), amount)
				elseif amount < 0 then
					ReceiptToast.show(
						title,
						string.format("%s · 급여 수입", label),
						math.abs(amount)
					)
				else
					ReceiptToast.show(title, if label ~= "" then label else Strings.invTitle)
				end
			elseif action == "Notice" then
				if type(payload) == "table" then
					local noticeTitle = tostring((payload :: any).title or Strings.appName)
					local noticeBody =
						tostring((payload :: any).message or (payload :: any).body or "")
					local noticeMoney = if type((payload :: any).amountKrw) == "number"
						then (payload :: any).amountKrw :: number
						else nil
					ReceiptToast.show(noticeTitle, noticeBody, noticeMoney)
				elseif type(payload) == "string" then
					ReceiptToast.show(Strings.appName, payload)
				end
			end
		end)
	end)
end

return ReceiptToast
