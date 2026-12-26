--!strict
-- 상단 한국어 HUD: 원화 지갑(₩), 현재 구역·시각, 응답속도, 상호작용 안내.
-- 모바일 세이프에어리어(GuiService 인셋)를 반영해 코너 여백을 잡는다.
-- 지갑 숫자는 leaderstats.Coins(서버 권위)를 따르고, 상거래 이벤트는 Commerce 리모트를 본다.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayCycle = require(ReplicatedStorage.Shared.DayCycle)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)

local Hud = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local function formatClock(clockHours: number): (string, number)
	local normalized = clockHours % 24
	local totalMinutes = math.floor(normalized * 60 + 1e-4) % (24 * 60)
	local hh = totalMinutes // 60
	local mm = totalMinutes % 60
	return string.format("%s · %02d:%02d", Strings.hudZoneName, hh, mm), totalMinutes
end

local function safeAreaInsets(): (number, number, number, number)
	local topLeft, bottomRight = GuiService:GetGuiInset()
	local topbar = GuiService.TopbarInset
	local top = math.max(topLeft.Y, topbar.Max.Y)
	return top, topLeft.X, bottomRight.X, bottomRight.Y
end

-- 코너 카드(글래스). 텍스트 1장.
local function cornerCard(
	parent: Instance,
	name: string,
	anchor: Vector2,
	pos: UDim2
): (Frame, TextLabel)
	local card, _ = Theme.glassCard(parent)
	card.Name = name
	card.AnchorPoint = anchor
	card.Position = pos
	card.AutomaticSize = Enum.AutomaticSize.XY
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = card
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Theme.FONT
	label.TextSize = Theme.SIZE_BODY
	label.TextColor3 = Theme.TEXT
	label.Text = "..."
	label.Parent = card
	return card, label
end

function Hud.start(gameEvent: RemoteEvent)
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RoHud"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 30
	screenGui.Parent = playerGui

	local top, left, right, bottom = safeAreaInsets()

	-- 좌상단: 원화 지갑
	local _, walletText =
		cornerCard(screenGui, "Wallet", Vector2.new(0, 0), UDim2.fromOffset(left + 12, top + 12))
	walletText.TextColor3 = Theme.MONEY

	-- 우상단: 구역·시각 카드
	local _, zoneText =
		cornerCard(screenGui, "Zone", Vector2.new(1, 0), UDim2.new(1, -(right + 12), 0, top + 12))
	zoneText.TextXAlignment = Enum.TextXAlignment.Right

	-- 우하단: 응답속도
	local _, pingText = cornerCard(
		screenGui,
		"Ping",
		Vector2.new(1, 1),
		UDim2.new(1, -(right + 12), 1, -(bottom + 12))
	)
	pingText.TextSize = Theme.SIZE_SMALL
	pingText.TextColor3 = Theme.TEXT_DIM

	-- 좌하단: 상호작용 안내(최근 이벤트 문구)
	local _, hintText =
		cornerCard(screenGui, "Hint", Vector2.new(0, 1), UDim2.new(0, left + 12, 1, -(bottom + 12)))
	hintText.TextSize = Theme.SIZE_SMALL
	hintText.TextColor3 = Theme.TEXT_DIM
	hintText.Text = Strings.hudHint

	-- 지갑: leaderstats.Coins 따르기
	local function watchCoins()
		local stats = player:FindFirstChild("leaderstats")
		local coins = if stats then stats:FindFirstChild("Coins") else nil
		if coins and coins:IsA("IntValue") then
			walletText.Text = Theme.won(coins.Value)
			coins.Changed:Connect(function(v: number)
				walletText.Text = Theme.won(v)
			end)
		end
	end
	if player:FindFirstChild("leaderstats") then
		watchCoins()
	else
		player.ChildAdded:Connect(function(child)
			if child.Name == "leaderstats" then
				watchCoins()
			end
		end)
	end

	-- 구역·시각: Lighting.ClockTime 및 ClockOverride/TimePreset 변경 시 즉시 동기화(지연 0프레임, 변경 시에만 갱신)
	local lastClockText = ""
	local function applyClock(clockHours: number)
		if clockHours ~= clockHours or math.abs(clockHours) == math.huge then
			return
		end
		local text, totalMinutes = formatClock(clockHours)
		if text ~= lastClockText then
			lastClockText = text
			zoneText.Text = text
			zoneText:SetAttribute("ClockMinutes", totalMinutes)
		end
	end

	local function applyResolvedClock()
		applyClock(DayCycle.resolveClock(workspace:GetServerTimeNow()))
	end

	if
		workspace:GetAttribute("ClockOverride") ~= nil
		or workspace:GetAttribute("TimePreset") ~= nil
	then
		applyResolvedClock()
	else
		applyClock(Lighting.ClockTime)
	end

	local clockConn = Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
		applyClock(Lighting.ClockTime)
	end)
	local overrideConn = workspace:GetAttributeChangedSignal("ClockOverride"):Connect(function()
		applyResolvedClock()
	end)
	local presetConn = workspace:GetAttributeChangedSignal("TimePreset"):Connect(function()
		applyResolvedClock()
	end)

	screenGui.Destroying:Connect(function()
		clockConn:Disconnect()
		overrideConn:Disconnect()
		presetConn:Disconnect()
	end)

	task.spawn(function()
		while screenGui.Parent do
			task.wait(0.5)
			if not screenGui.Parent then
				break
			end
			applyClock(Lighting.ClockTime)
		end
	end)

	-- 핑(Ping/Pong) + 지갑 즉시 갱신(WalletUpdated)
	gameEvent.OnClientEvent:Connect(function(action: unknown, payload: unknown)
		if action == "Pong" and type(payload) == "number" then
			pingText.Text =
				string.format("%s %dms", Strings.hudPing, math.floor(os.clock() * 1000 - payload))
		elseif
			action == "WalletUpdated"
			and type(payload) == "table"
			and type((payload :: any).walletKrw) == "number"
		then
			walletText.Text = Theme.won((payload :: any).walletKrw :: number)
		end
	end)
end

return Hud
