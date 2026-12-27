--!strict
-- 커스텀 한글 ProximityPrompt 카드. 기본 프롬프트를 숨기고 한국형 다크 글래스 카드로 다시 그린다.
-- 카드는 누를 수 있어 휴대폰에서도 쓰이고, 누르고 있는 동안 아래 막대가 차오른다.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)

local PromptStyler = {}

type Card = {
	frame: Frame,
	key: TextLabel,
	object: TextLabel,
	action: TextLabel,
	bar: Frame,
	prompt: ProximityPrompt?,
	heldAt: number?,
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local function label(parent: Instance, name: string, size: number, color: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.FontFace = Theme.FONT
	t.TextSize = size
	t.TextColor3 = color
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Parent = parent
	return t
end

local function makeCard(screenGui: ScreenGui): Card
	local frame = Theme.glassCard(screenGui)
	frame.Name = "PromptCard"
	frame.Size = UDim2.fromOffset(190, 56)
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Visible = false
	frame.ZIndex = 50

	local key = label(frame, "Key", 15, Color3.new(1, 1, 1))
	key.BackgroundTransparency = 0
	key.BackgroundColor3 = Theme.ACCENT
	key.Size = UDim2.fromOffset(30, 30)
	key.Position = UDim2.new(0, 10, 0.5, -15)
	key.TextXAlignment = Enum.TextXAlignment.Center
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = key

	local object = label(frame, "Object", Theme.SIZE_SMALL, Theme.TEXT_DIM)
	object.Position = UDim2.fromOffset(50, 6)
	object.Size = UDim2.new(1, -58, 0, 18)
	local action = label(frame, "Action", Theme.SIZE_BODY, Theme.TEXT)
	action.Position = UDim2.fromOffset(50, 25)
	action.Size = UDim2.new(1, -58, 0, 22)

	local bar = Instance.new("Frame")
	bar.Name = "Hold"
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = Theme.ACCENT
	bar.Position = UDim2.new(0, 10, 1, -5)
	bar.Size = UDim2.new()
	bar.Parent = frame

	local card: Card = {
		frame = frame,
		key = key,
		object = object,
		action = action,
		bar = bar,
		prompt = nil,
		heldAt = nil,
	}
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.BackgroundTransparency = 1
	tap.Text = ""
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 51
	tap.Parent = frame
	tap.InputBegan:Connect(function(input)
		if
			card.prompt
			and (
				input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1
			)
		then
			local held = card.prompt
			held:InputHoldBegin()
			local ended: RBXScriptConnection
			ended = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					ended:Disconnect()
					held:InputHoldEnd()
				end
			end)
		end
	end)
	return card
end

local function keyText(prompt: ProximityPrompt): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "탭"
	elseif last == Enum.UserInputType.Gamepad1 then
		return string.gsub(prompt.GamepadKeyCode.Name, "^Button", "")
	end
	return prompt.KeyboardKeyCode.Name
end

local function anchorOf(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent and parent:IsA("Model") then
		return parent:GetPivot().Position
	end
	return nil
end

function PromptStyler.start()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RoPrompts"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.DisplayOrder = 40
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- 화면에 뜬 프롬프트마다 카드 1장(사라지면 다음 프롬프트가 다시 쓴다)
	local cards: { Card } = {}

	local function find(prompt: ProximityPrompt?): Card?
		for _, c in cards do
			if c.prompt == prompt then
				return c
			end
		end
		return nil
	end

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		prompt.Style = Enum.ProximityPromptStyle.Custom
		if not anchorOf(prompt) then
			return
		end
		local card = find(prompt) or find(nil)
		if not card then
			card = makeCard(screenGui)
			table.insert(cards, card)
		end
		card.prompt = prompt
		card.heldAt = nil
		card.key.Text = keyText(prompt)
		-- Definitions 의 안내는 ObjectText 가 동작("가게 보기")이고 ActionText 는 키 글자뿐이다
		local verb = prompt.ActionText
		local named = verb ~= "" and verb ~= prompt.KeyboardKeyCode.Name
		card.object.Text = if named then prompt.ObjectText else ""
		card.action.Text = if named
			then verb
			elseif prompt.ObjectText ~= "" then prompt.ObjectText
			else Strings.promptOpen
		card.action.Position = UDim2.fromOffset(50, if named then 25 else 17)
	end)

	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		local card = find(prompt)
		if card then
			card.prompt = nil
			card.heldAt = nil
			card.frame.Visible = false
		end
	end)

	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt)
		local card = find(prompt)
		if card then
			card.heldAt = os.clock()
		end
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt: ProximityPrompt)
		local card = find(prompt)
		if card then
			card.heldAt = nil
		end
	end)

	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		for _, c in cards do
			local prompt = c.prompt
			local world = prompt and anchorOf(prompt)
			if not prompt or not world then
				c.frame.Visible = false
				continue
			end
			local point, onScreen = cam:WorldToViewportPoint(world)
			c.frame.Visible = onScreen and point.Z > 0
			if c.frame.Visible then
				c.frame.Position = UDim2.fromOffset(point.X, point.Y - screenGui.AbsolutePosition.Y)
				local done = if c.heldAt and prompt.HoldDuration > 0
					then math.clamp((os.clock() - c.heldAt) / prompt.HoldDuration, 0, 1)
					else 0
				c.bar.Size = UDim2.new(done, -20 * done, 0, 3)
			end
		end
	end)
end

return PromptStyler
