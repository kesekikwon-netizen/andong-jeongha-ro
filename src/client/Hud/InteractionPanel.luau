--!strict
-- 범용 상호작용 모달 호스트. InteractionPanel.open(kind, payload) 로 종류별
-- 콘텐츠를 띄운다. ShopModal·Elevator·Playground·Vending 콘텐츠는 각각의 모듈이
-- InteractionPanel.host() 로 만든 컨테이너에 자식을 채우는 방식으로 협업한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)

local InteractionPanel = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local host: Frame? = nil
local backdrop: TextButton? = nil -- 뒤에 까는 반투명 막, 창과 함께 켜고 끈다
local titleLabel: TextLabel? = nil
local content: Frame? = nil
local openedFor: string? = nil
local onClosed: (() -> ())? = nil

function InteractionPanel.host(): (Frame?, TextLabel?, Frame?)
	return host, titleLabel, content
end

function InteractionPanel.isOpen(): boolean
	return host ~= nil and host.Visible
end

function InteractionPanel.openFor(): string?
	return openedFor
end

-- 모달 컨테이너(한 번만 만들고 재사용).
local function ensure()
	if host then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoInteractionPanel"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 60
	gui.Parent = playerGui

	-- 배경 딤(바깥 클릭으로 닫기)
	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.Size = UDim2.fromScale(1, 1)
	dim.Text = ""
	dim.TextTransparency = 1
	dim.Parent = gui
	backdrop = dim

	local card, _ = Theme.glassCard(dim)
	card.Name = "Host"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(460, 420)
	card.BackgroundTransparency = 0.08
	card.Parent = dim
	host = card

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(Theme.PAD, 10)
	title.Size = UDim2.new(1, -Theme.PAD * 2, 0, 30)
	title.FontFace = Theme.FONT
	title.TextSize = Theme.SIZE_TITLE
	title.TextColor3 = Theme.TEXT
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = Strings.shopTitle
	title.Parent = card
	titleLabel = title

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -Theme.PAD, 0, 10)
	closeBtn.Size = UDim2.fromOffset(Theme.TOUCH_MIN, 32)
	closeBtn.BackgroundColor3 = Theme.BG_RAISED
	closeBtn.FontFace = Theme.FONT
	closeBtn.TextSize = Theme.SIZE_BODY
	closeBtn.TextColor3 = Theme.TEXT
	closeBtn.Text = "✕"
	closeBtn.Parent = card
	local ccorner = Instance.new("UICorner")
	ccorner.CornerRadius = UDim.new(0, Theme.CORNER_SMALL)
	ccorner.Parent = closeBtn
	closeBtn.Activated:Connect(function()
		InteractionPanel.close()
	end)

	local contentFrame = Instance.new("Frame")
	contentFrame.Name = "Content"
	contentFrame.BackgroundTransparency = 1
	contentFrame.Position = UDim2.fromOffset(Theme.PAD, 48)
	contentFrame.Size = UDim2.new(1, -Theme.PAD * 2, 1, -60)
	contentFrame.Parent = card
	content = contentFrame

	dim.Activated:Connect(function()
		InteractionPanel.close()
		if onClosed then
			onClosed()
		end
	end)
end

-- 종류별 열기. payload: { title?, label?, ... }. onOpen(content, payload) 로 콘텐츠를 채운다.
function InteractionPanel.open(
	kind: string,
	payload: { [string]: any }?,
	onOpen: ((Frame, { [string]: any }) -> ())?
)
	ensure()
	openedFor = kind
	if host then
		host.Visible = true
	end
	if backdrop then
		backdrop.Visible = true
	end
	local titleText = if payload and type(payload.label) == "string"
		then payload.label :: string
		else Strings.shopTitle
	if titleLabel then
		titleLabel.Text = titleText
	end
	if content then
		for _, c in content:GetChildren() do
			c:Destroy()
		end
	end
	if onOpen and content then
		onOpen(content, payload or {})
	end
end

function InteractionPanel.close()
	openedFor = nil
	if host then
		host.Visible = false
	end
	if backdrop then
		backdrop.Visible = false
	end
end

function InteractionPanel.onClosed(cb: () -> ())
	onClosed = cb
end

return InteractionPanel
