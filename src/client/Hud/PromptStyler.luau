--!strict
-- 커스텀 한글 ProximityPrompt UI. 기본 프롬프트를 숨기고 Prompts 경로의
-- 프롬프트(한국어 ObjectText)를 감지해 한국형 다크 글래스 카드로 다시 그린다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Strings = require(ReplicatedStorage.Shared.Ui.Strings)

local PromptStyler = {}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

-- 월드 → 화면 좌표. 카메라 뒤면 nil.
local function toScreen(worldPos: Vector3): (Vector3?, boolean)
	local cam = workspace.CurrentCamera
	if not cam then
		return nil, false
	end
	local point, onScreen = cam:WorldToViewportPoint(worldPos)
	if not onScreen then
		return nil, false
	end
	return Vector2.new(point.X, point.Y), point.Z > 0
end

-- 프롬프트 표시 카드 1장을 만든다.
local function makeCard(screenGui: ScreenGui): (Frame, TextLabel, TextLabel)
	local card, _ = Theme.glassCard(screenGui)
	card.Name = "PromptCard"
	card.Archivable = false
	card.Size = UDim2.fromOffset(220, 64)
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Visible = false
	card.ZIndex = 50

	local key = Instance.new("TextLabel")
	key.Name = "Key"
	key.BackgroundColor3 = Theme.ACCENT
	key.Size = UDim2.fromOffset(28, 28)
	key.Position = UDim2.new(0, 10, 0.5, -14)
	key.FontFace = Theme.FONT
	key.TextSize = 15
	key.TextColor3 = Color3.fromRGB(255, 255, 255)
	key.Text = "E"
	key.Parent = card
	local kcorner = Instance.new("UICorner")
	kcorner.CornerRadius = UDim.new(0, 6)
	kcorner.Parent = key

	local obj = Instance.new("TextLabel")
	obj.Name = "Object"
	obj.BackgroundTransparency = 1
	obj.Position = UDim2.fromOffset(48, 8)
	obj.Size = UDim2.new(1, -58, 0, 24)
	obj.FontFace = Theme.FONT
	obj.TextSize = Theme.SIZE_BODY
	obj.TextColor3 = Theme.TEXT
	obj.TextXAlignment = Enum.TextXAlignment.Left
	obj.TextTruncate = Enum.TextTruncate.AtEnd
	obj.Parent = card

	local act = Instance.new("TextLabel")
	act.Name = "Action"
	act.BackgroundTransparency = 1
	act.Position = UDim2.new(0, 48, 1, -28)
	act.Size = UDim2.new(1, -58, 0, 20)
	act.FontFace = Theme.FONT
	act.TextSize = Theme.SIZE_SMALL
	act.TextColor3 = Theme.TEXT_DIM
	act.TextXAlignment = Enum.TextXAlignment.Left
	act.TextTruncate = Enum.TextTruncate.AtEnd
	act.Parent = card

	return card, obj, act
end

function PromptStyler.start()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RoPrompts"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.DisplayOrder = 40
	screenGui.Parent = playerGui

	-- 표시 중인 프롬프트 → 카드 1:1. PromptShown/PromptHidden 이벤트 기반(매 프레임 전체 순회 금지).
	local cards: { Frame } = {}

	local function cardFor(): (Frame, TextLabel, TextLabel)
		for _, c in cards do
			if not c.Visible then
				local obj = c:FindFirstChild("Object") :: TextLabel
				local act = c:FindFirstChild("Action") :: TextLabel
				return c, obj, act
			end
		end
		local card, obj, act = makeCard(screenGui)
		table.insert(cards, card)
		return card, obj, act
	end

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		-- 기본 UI 대신 커스텀 카드로 그린다
		prompt.Style = Enum.ProximityPromptStyle.Custom
		local parent = prompt.Parent
		if not parent or not parent:IsA("BasePart") then
			return
		end
		local card, obj, act = cardFor()
		obj.Text = prompt.ObjectText
		act.Text = if prompt.ActionText ~= ""
			then string.format("[%s] %s", prompt.KeyboardKeyCode.Name, prompt.ActionText)
			else string.format("[%s] %s", prompt.KeyboardKeyCode.Name, Strings.promptOpen)
		card:SetAttribute("PromptId", prompt:GetAttribute("InteractionId"))
		card.Visible = true
		card:SetAttribute("AnchorWorld", parent.Position.X)
		card:SetAttribute("AnchorWorldY", parent.Position.Y)
		card:SetAttribute("AnchorWorldZ", parent.Position.Z)
	end)

	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		for _, c in cards do
			if c:GetAttribute("PromptId") == prompt:GetAttribute("InteractionId") then
				c.Visible = false
			end
		end
	end)

	-- 표시 중 카드의 위치를 매 프레임 월드 좌표로 추적한다(카드 수는 화면에 뜬 것만).
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		for _, c in cards do
			if not c.Visible then
				continue
			end
			local wx, wy, wz =
				c:GetAttribute("AnchorWorld"),
				c:GetAttribute("AnchorWorldY"),
				c:GetAttribute("AnchorWorldZ")
			if type(wx) ~= "number" or type(wy) ~= "number" or type(wz) ~= "number" then
				continue
			end
			local pos, onScreen = toScreen(Vector3.new(wx, wy, wz))
			if not pos then
				c.Visible = false
			else
				c.Position = UDim2.fromOffset(pos.X, pos.Y + (onScreen and 0 or 0))
			end
		end
	end)
end

return PromptStyler
