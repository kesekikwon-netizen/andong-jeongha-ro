--!strict
-- 밤의 안내판: 남은 시간, 띄운 수와 점수, 연속, 하트, 부스터, 조준점, 큰 알림. 휴대전화에는 발사·부스터 단추.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local DayCycle = require(ReplicatedStorage.Shared.DayCycle)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Progress = require(ReplicatedStorage.Shared.Night.Progress)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local Sounds = require(script.Parent.Sounds)

local NightHud = {}

local gui: ScreenGui
local board: Frame
local clockText: TextLabel
local scoreText: TextLabel
local townText: TextLabel
local growText: TextLabel
local wheelText: TextLabel
local status: Frame
local hearts: { Frame } = {}
local pips: { Frame } = {}
local comboText: TextLabel
local news: TextLabel
local sight: Frame
local touchPad: Frame?
local soundCard: Frame

local PINK, YELLOW, BLUE =
	Color3.fromRGB(255, 118, 158), Color3.fromRGB(255, 214, 92), Color3.fromRGB(112, 206, 255)
local OFF = Color3.fromRGB(70, 76, 92)

local function text(parent: Instance, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.FontFace = Theme.FONT
	l.TextSize = size
	l.TextColor3 = color
	l.Text = ""
	l.Parent = parent
	return l
end

local function round(parent: Instance, r: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = r
	c.Parent = parent
end

local function row(parent: Instance, gap: number, direction: Enum.FillDirection): UIListLayout
	local l = Instance.new("UIListLayout")
	l.FillDirection = direction
	l.Padding = UDim.new(0, gap)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

local function pad(parent: Instance, x: number, y: number)
	local p = Instance.new("UIPadding")
	p.PaddingLeft, p.PaddingRight = UDim.new(0, x), UDim.new(0, x)
	p.PaddingTop, p.PaddingBottom = UDim.new(0, y), UDim.new(0, y)
	p.Parent = parent
end

function NightHud.time(phase: Rules.Phase, clock: number)
	board.Visible = phase ~= "day"
	status.Visible = phase == "night"
	if touchPad then
		touchPad.Visible = phase == "night"
	end
	if phase == "day" then
		return
	end
	local left =
		DayCycle.secondsUntil(clock, if phase == "dusk" then Rules.NIGHT_FROM else Rules.NIGHT_TO)
	local m, s = math.floor(left / 60), math.floor(left % 60)
	clockText.Text = string.format(
		if phase == "dusk" then "좀비가 나오기까지 %d:%02d" else "해 뜰 때까지 %d:%02d",
		m,
		s
	)
	clockText.TextColor3 = if phase == "dusk" then YELLOW else Theme.TEXT
end

function NightHud.score(floated: number, score: number)
	scoreText.Text = string.format("띄운 좀비 %d · 오늘 밤 %d점", floated, score)
end

-- 다른 맵: 이름과 대왕까지 남은 수
function NightHud.arena(name: string, color: Color3, left: number)
	townText.Text = if left > 0
		then string.format("%s · 대왕까지 %d마리", name, left)
		else string.format("%s · 대왕이 나타났습니다!", name)
	townText.TextColor3 = color
end

function NightHud.town(percent: number)
	townText.Text = string.format("정하동 피해 %d%%", percent)
	townText.TextColor3 = Color3.fromRGB(170, 190, 200)
		:Lerp(Color3.fromRGB(255, 84, 60), math.clamp(percent / 60, 0, 1))
end

-- 레벨과 도장, 오늘 채운 몫(낮에도 보인다)
function NightHud.growth(level: number, stamps: number, daily: number, points: number)
	local rank = Maps.rank(points)
	local up = Maps.LIST[rank + 1]
	growText.Text = string.format(
		"%s%s\n레벨 %d · 도장 %d/%d · 오늘 %d/%d",
		Maps.LIST[rank].rank,
		if up then string.format(" · 다음 맵까지 %d점", up.need - points) else "",
		level,
		stamps,
		Progress.STAMPS,
		daily,
		Progress.DAY_GOAL
	)
end

-- 신화 룰렛: 이 숫자가 오늘 밤의 숫자와 같은 순간에 좀비를 띄우면 나온다
function NightHud.wheel(now: number, lucky: number)
	wheelText.Text = string.format("신화 룰렛 %06d · 오늘 밤의 숫자 %06d", now, lucky)
end

function NightHud.hearts(n: number)
	for i, h in hearts do
		h.BackgroundColor3 = if i <= n then PINK else OFF
	end
end

function NightHud.charge(n: number)
	for i, p in pips do
		p.BackgroundColor3 = if i <= n then BLUE else OFF
	end
end

function NightHud.combo(n: number)
	comboText.Visible = n >= 3
	if n >= 3 then
		comboText.Text = string.format("%d번 연속!", n)
		comboText.TextColor3 = Color3.fromHSV(n * 0.06 % 1, 0.55, 1)
		comboText.TextSize = 40
		TweenService
			:Create(comboText, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 28 })
			:Play()
	end
end

local newsId = 0
function NightHud.news(message: string, color: Color3?, seconds: number?)
	newsId += 1
	local id = newsId
	news.Text = message
	news.TextColor3 = color or Theme.TEXT
	news.TextTransparency = 0
	news.TextStrokeTransparency = 0.4
	news.Visible = true
	task.delay(seconds or 4, function()
		if id == newsId then
			local t = TweenService:Create(
				news,
				TweenInfo.new(0.6),
				{ TextTransparency = 1, TextStrokeTransparency = 1 }
			)
			t:Play()
		end
	end)
end

function NightHud.sight(on: boolean)
	if on ~= sight.Visible then
		sight.Visible = on
		UserInputService.MouseIconEnabled = not on
	end
end

local function touchButton(
	parent: Instance,
	label: string,
	size: number,
	pos: UDim2,
	color: Color3
): TextButton
	local b = Instance.new("TextButton")
	b.Name = label
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = pos
	b.Size = UDim2.fromOffset(size, size)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.25
	b.FontFace = Theme.FONT
	b.TextSize = 18
	b.TextColor3 = Color3.fromRGB(30, 26, 40)
	b.Text = label
	b.Parent = parent
	round(b, UDim.new(1, 0))
	return b
end

-- 배경음·효과음 크기 단추(글쇠 M, K 로도 바꾼다)
local function soundButtons()
	local card = Theme.glassCard(gui)
	card.Name = "Sound"
	card.AnchorPoint = Vector2.new(1, 0)
	card.Position = UDim2.new(1, -12, 0.5, -40)
	card.AutomaticSize = Enum.AutomaticSize.XY
	pad(card, 10, 8)
	row(card, 6, Enum.FillDirection.Vertical)
	soundCard = card
	for i, set in { { "music", "배경음", "M" }, { "effects", "효과음", "K" } } do
		local group, name, key = set[1], set[2], set[3]
		local b = Instance.new("TextButton")
		b.Name = group
		b.LayoutOrder = i
		b.Size = UDim2.fromOffset(132, 30)
		b.BackgroundColor3 = Color3.fromRGB(48, 54, 72)
		b.BackgroundTransparency = 0.2
		b.FontFace = Theme.FONT
		b.TextSize = Theme.SIZE_BODY
		b.TextColor3 = Theme.TEXT
		b.Parent = card
		round(b, UDim.new(0, 8))
		local function show(word: string)
			b.Text = string.format("[%s] %s %s", key, name, word)
		end
		show(Sounds.level(group))
		b.Activated:Connect(function()
			show(Sounds.cycle(group))
		end)
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and card.Visible and input.KeyCode.Name == key then
				show(Sounds.cycle(group))
			end
		end)
	end
end

function NightHud.sound(on: boolean)
	soundCard.Visible = on
end

function NightHud.start(hold: (boolean) -> (), dash: () -> ())
	gui = Instance.new("ScreenGui")
	gui.Name = "RoNight"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local topLeft = GuiService:GetGuiInset()
	local top = math.max(topLeft.Y, GuiService.TopbarInset.Max.Y)

	board = Theme.glassCard(gui)
	board.Name = "Board"
	board.AnchorPoint = Vector2.new(0.5, 0)
	board.Position = UDim2.new(0.5, 0, 0, top + 12)
	board.AutomaticSize = Enum.AutomaticSize.XY
	board.Visible = false
	pad(board, 18, 8)
	row(board, 2, Enum.FillDirection.Vertical)
	clockText = text(board, 22, Theme.TEXT)
	clockText.LayoutOrder = 1
	scoreText = text(board, Theme.SIZE_BODY, Theme.TEXT_DIM)
	scoreText.LayoutOrder = 2
	townText = text(board, Theme.SIZE_BODY, Theme.TEXT_DIM)
	townText.LayoutOrder = 3
	wheelText = text(board, Theme.SIZE_SMALL, Color3.fromRGB(255, 170, 210))
	wheelText.LayoutOrder = 4

	local grow = Theme.glassCard(gui)
	grow.Name = "Growth"
	grow.Position = UDim2.fromOffset(10, top + 50)
	grow.AutomaticSize = Enum.AutomaticSize.XY
	pad(grow, 12, 7)
	growText = text(grow, Theme.SIZE_BODY, YELLOW)
	growText.TextXAlignment = Enum.TextXAlignment.Left
	NightHud.growth(1, 0, 0, 0)

	-- 하트와 부스터: 소지품 줄 바로 위
	status = Theme.glassCard(gui)
	status.Name = "Status"
	status.AnchorPoint = Vector2.new(0.5, 1)
	status.Position = UDim2.new(0.5, 0, 1, -92)
	status.AutomaticSize = Enum.AutomaticSize.XY
	status.Visible = false
	pad(status, 14, 8)
	row(status, 7, Enum.FillDirection.Horizontal)
	local lh = text(status, Theme.SIZE_SMALL, Theme.TEXT_DIM)
	lh.Text, lh.LayoutOrder = "하트", 1
	for i = 1, Rules.HEARTS do
		local h = Instance.new("Frame")
		h.Size = UDim2.fromOffset(18, 18)
		h.LayoutOrder = 1 + i
		h.Parent = status
		round(h, UDim.new(1, 0))
		hearts[i] = h
	end
	local lb = text(status, Theme.SIZE_SMALL, Theme.TEXT_DIM)
	lb.Text, lb.LayoutOrder = "  부스터", 10
	for i = 1, 3 do
		local p = Instance.new("Frame")
		p.Size = UDim2.fromOffset(28, 12)
		p.LayoutOrder = 10 + i
		p.Parent = status
		round(p, UDim.new(1, 0))
		pips[i] = p
	end

	comboText = text(gui, 28, YELLOW)
	comboText.Name = "Combo"
	comboText.AnchorPoint = Vector2.new(0.5, 0)
	comboText.Position = UDim2.new(0.5, 0, 0, top + 128)
	comboText.TextStrokeTransparency = 0.4
	comboText.Visible = false

	news = text(gui, 34, Theme.TEXT)
	news.Name = "News"
	news.AutomaticSize = Enum.AutomaticSize.Y
	news.Size = UDim2.new(0.86, 0, 0, 40)
	news.TextWrapped = true
	news.AnchorPoint = Vector2.new(0.5, 0.5)
	news.Position = UDim2.fromScale(0.5, 0.3)
	news.Visible = false

	sight = Instance.new("Frame")
	sight.Name = "Sight"
	sight.AnchorPoint = Vector2.new(0.5, 0.5)
	sight.Size = UDim2.fromOffset(26, 26)
	sight.Position = UDim2.fromScale(0.5, Rules.SIGHT_Y)
	sight.BackgroundTransparency = 1
	sight.Visible = false
	sight.Parent = gui
	round(sight, UDim.new(1, 0))
	local edge = Instance.new("UIStroke")
	edge.Thickness = 3
	edge.Color = Color3.new(1, 1, 1)
	edge.Parent = sight
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, PINK),
		ColorSequenceKeypoint.new(0.5, YELLOW),
		ColorSequenceKeypoint.new(1, BLUE),
	})
	rainbow.Parent = edge

	if UserInputService.TouchEnabled then
		local layer = Instance.new("Frame")
		layer.Name = "Touch"
		layer.BackgroundTransparency = 1
		layer.Size = UDim2.fromScale(1, 1)
		layer.Visible = false
		layer.Parent = gui
		touchPad = layer
		local fire = touchButton(layer, "발사", 92, UDim2.new(1, -24, 1, -170), PINK)
		fire.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then
				hold(true)
			end
		end)
		fire.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then
				hold(false)
			end
		end)
		local boost = touchButton(layer, "부스터", 72, UDim2.new(1, -128, 1, -150), BLUE)
		boost.Activated:Connect(dash)
	end
	soundButtons()
	NightHud.hearts(Rules.HEARTS)
	NightHud.charge(3)
	NightHud.score(0, 0)
end

return NightHud
