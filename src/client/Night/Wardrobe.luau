--!strict
-- 옷장 화면: 등급별 목록에서 고르면 왼쪽에 내 캐릭터가 입어 보고, "입기"를 누르면 입는다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local OutfitModel = require(ReplicatedStorage.Shared.Night.OutfitModel)
local Outfits = require(ReplicatedStorage.Shared.Night.Outfits)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local Wardrobe = {}

local player = Players.LocalPlayer
local GRADES = {
	{ "일반", Color3.fromRGB(214, 222, 234), "처음부터 모두 고를 수 있습니다" },
	{
		"희귀",
		Color3.fromRGB(112, 190, 255),
		"낮의 일거리와 밤의 좀비에게서 나옵니다",
	},
	{ "영웅", Color3.fromRGB(196, 140, 255), "좀비에게서만 나옵니다" },
	{ "전설", Color3.fromRGB(255, 206, 92), "좀비에게서만, 아주 드물게 나옵니다" },
	{
		"신화",
		Color3.fromRGB(255, 134, 200),
		"신화 룰렛이 맞는 순간에만 나옵니다",
	},
	{
		"별",
		Color3.fromRGB(130, 244, 224),
		"레벨 10마다 하나씩 저절로 열립니다",
	},
}
local WIDE, HIGH = 780, 470

local gui: ScreenGui
local grid: ScrollingFrame
local world: WorldModel
local eye: Camera
local nameText: TextLabel
local noteText: TextLabel
local wearButton: TextButton
local tabs: { TextButton } = {}
local tab, chosen = 1, 1
local event: RemoteEvent
local model: Model? = nil
local turn: RBXScriptConnection? = nil

function Wardrobe.grade(id: number): (string, Color3)
	local g = GRADES[Outfits.LIST[id].grade]
	return g[1] :: string, g[2] :: Color3
end

function Wardrobe.isOpen(): boolean
	return gui ~= nil and gui.Enabled
end

local function owned(id: number): boolean
	if Outfits.LIST[id].grade == 1 or player:GetAttribute("NightLookOpen") == true then
		return true
	end
	local need = Outfits.LIST[id].level
	if need then
		return ((player:GetAttribute("NightLevel") or 1) :: number) >= need
	end
	local list = string.split((player:GetAttribute("NightLooks") or "") :: string, ",")
	return table.find(list, tostring(id)) ~= nil
end

local function preview()
	local o = Outfits.LIST[chosen]
	local g = GRADES[o.grade]
	nameText.Text = o.name
	nameText.TextColor3 = g[2] :: Color3
	local mine = owned(chosen)
	noteText.Text = if o.level
		then string.format("별 · 레벨 %d이 되면 저절로 열립니다", o.level)
		else (g[1] :: string) .. " · " .. (g[3] :: string)
	wearButton.Text = if not mine
		then "아직 얻지 못했습니다"
		elseif player:GetAttribute("NightLook") == chosen then "입고 있습니다"
		else "입기"
	wearButton.BackgroundColor3 = if mine then Theme.ACCENT else Theme.BG_RAISED
	if model then
		model:Destroy()
		model = nil
	end
	local char = player.Character
	if not char then
		return
	end
	char.Archivable = true
	local copy = char:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Tool") or d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local root = copy:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
	end
	copy.Parent = world
	copy:PivotTo(CFrame.identity)
	OutfitModel.wear(copy, chosen)
	model = copy
end

local function fill()
	for _, c in grid:GetChildren() do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	for i, b in tabs do
		b.BackgroundColor3 = if i == tab then GRADES[i][2] :: Color3 else Theme.BG_RAISED
		b.TextColor3 = if i == tab then Theme.BG else GRADES[i][2] :: Color3
	end
	grid.CanvasPosition = Vector2.zero
	for _, id in Outfits.ofGrade(tab) do
		local o = Outfits.LIST[id]
		local b = Theme.button(grid, o.name)
		b.LayoutOrder = id
		b.TextSize = Theme.SIZE_SMALL
		b.TextWrapped = true
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextTransparency = if owned(id) then 0 else 0.55
		local inset = Instance.new("UIPadding")
		inset.PaddingLeft = UDim.new(0, 34)
		inset.PaddingRight = UDim.new(0, 4)
		inset.Parent = b
		-- 윗옷·아래옷 색을 보여 주는 작은 네모
		for k, color in { o.top, o.bottom } do
			local chip = Instance.new("Frame")
			chip.Size = UDim2.fromOffset(18, 15)
			chip.Position = UDim2.new(0, -26, 0.5, if k == 1 then -15 else 0)
			chip.BackgroundColor3 = color
			chip.BorderSizePixel = 0
			chip.Parent = b
		end
		local edge = b:FindFirstChildOfClass("UIStroke")
		if edge then
			-- 글자가 아니라 단추 둘레에만 선을 긋는다
			edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		end
		if edge and id == chosen then
			edge.Color = GRADES[tab][2] :: Color3
			edge.Transparency = 0
			edge.Thickness = 2
		end
		b.Activated:Connect(function()
			chosen = id
			for _, other in grid:GetChildren() do
				local s = other:FindFirstChildOfClass("UIStroke")
				if s then
					local on = other == b
					s.Color = if on then GRADES[tab][2] :: Color3 else Theme.BG_STROKE
					s.Transparency = if on then 0 else Theme.STROKE_OPACITY
					s.Thickness = if on then 2 else 1
				end
			end
			preview()
		end)
	end
end

function Wardrobe.close()
	gui.Enabled = false
	if turn then
		turn:Disconnect()
		turn = nil
	end
	if model then
		model:Destroy()
		model = nil
	end
	-- 처음 온 사람이 고르지 않고 닫으면 원래 모습으로 정한다
	if player:GetAttribute("NightLook") == 0 then
		event:FireServer("wear", -1)
	end
end

function Wardrobe.open(grade: number?)
	if gui.Enabled then
		return
	end
	local now = (player:GetAttribute("NightLook") or 0) :: number
	if grade then
		tab = grade
		chosen = Outfits.ofGrade(grade)[1]
	elseif Outfits.LIST[now] then
		chosen = now
		tab = Outfits.LIST[now].grade
	end
	gui.Enabled = true
	fill()
	preview()
	local from = os.clock()
	turn = RunService.RenderStepped:Connect(function()
		local a = math.pi + math.sin((os.clock() - from) * 0.8) * 1.1
		local way = CFrame.Angles(0, a, 0)
		eye.CFrame = CFrame.lookAt(way * Vector3.new(0, 1.4, 10.5), Vector3.new(0, 0.3, 0))
	end)
end

function Wardrobe.start(e: RemoteEvent)
	event = e
	gui = Instance.new("ScreenGui")
	gui.Name = "RoWardrobe"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local card = Theme.glassCard(gui)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(WIDE, HIGH)
	card.BackgroundTransparency = 0.06
	card.Active = true
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local function fit()
		local s = gui.AbsoluteSize
		scale.Scale = math.clamp(math.min(s.X / (WIDE + 24), s.Y / (HIGH + 24)), 0.4, 1.4)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local title = Theme.label(card, "옷장", Theme.SIZE_TITLE)
	title.Position = UDim2.fromOffset(18, 14)
	title.Size = UDim2.fromOffset(200, 26)

	local view = Instance.new("ViewportFrame")
	view.Position = UDim2.fromOffset(16, 50)
	view.Size = UDim2.fromOffset(250, 270)
	view.BackgroundColor3 = Color3.fromRGB(44, 50, 70)
	view.Ambient = Color3.fromRGB(128, 130, 142)
	view.LightColor = Color3.fromRGB(132, 128, 120)
	view.LightDirection = Vector3.new(-0.6, -1, 0.8)
	view.Parent = card
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, Theme.CORNER)
	round.Parent = view
	world = Instance.new("WorldModel")
	world.Parent = view
	eye = Instance.new("Camera")
	eye.FieldOfView = 46
	eye.Parent = view
	view.CurrentCamera = eye

	nameText = Theme.label(card, "", Theme.SIZE_SECTION)
	nameText.Position = UDim2.fromOffset(16, 328)
	nameText.Size = UDim2.fromOffset(250, 22)
	noteText = Theme.label(card, "", Theme.SIZE_SMALL, Theme.TEXT_DIM)
	noteText.Position = UDim2.fromOffset(16, 354)
	noteText.Size = UDim2.fromOffset(250, 34)

	for i, g in GRADES do
		local b = Theme.button(card, (g[1] :: string) .. " " .. #Outfits.ofGrade(i))
		b.Position = UDim2.fromOffset(282 + (i - 1) * 74, 14)
		b.Size = UDim2.fromOffset(69, 36)
		b.Activated:Connect(function()
			tab = i
			chosen = Outfits.ofGrade(i)[1]
			fill()
			preview()
		end)
		tabs[i] = b
	end
	local x = Theme.button(card, "X")
	x.Position = UDim2.fromOffset(WIDE - 50, 14)
	x.Size = UDim2.fromOffset(36, 36)
	x.Modal = true -- 총을 들고 있어도 마우스를 쓸 수 있게 한다
	x.Activated:Connect(Wardrobe.close)

	grid = Instance.new("ScrollingFrame")
	grid.Position = UDim2.fromOffset(282, 60)
	grid.Size = UDim2.fromOffset(WIDE - 298, HIGH - 76)
	grid.BackgroundTransparency = 1
	grid.BorderSizePixel = 0
	grid.ScrollBarThickness = 6
	grid.CanvasSize = UDim2.new()
	grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	grid.Parent = card
	local inset = Instance.new("UIPadding")
	inset.PaddingTop, inset.PaddingLeft = UDim.new(0, 2), UDim.new(0, 2)
	inset.Parent = grid
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(150, 44)
	layout.CellPadding = UDim2.fromOffset(7, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	wearButton = Theme.button(card, "입기", true)
	wearButton.Position = UDim2.fromOffset(16, HIGH - 60)
	wearButton.Size = UDim2.fromOffset(136, Theme.TOUCH_MIN)
	wearButton.Activated:Connect(function()
		if owned(chosen) then
			event:FireServer("wear", chosen)
		end
	end)
	local own = Theme.button(card, "내 원래 모습")
	own.Position = UDim2.fromOffset(160, HIGH - 60)
	own.Size = UDim2.fromOffset(106, Theme.TOUCH_MIN)
	own.TextSize = Theme.SIZE_SMALL
	own.Activated:Connect(function()
		event:FireServer("wear", -1)
		gui.Enabled = false
		Wardrobe.close()
	end)

	UserInputService.InputBegan:Connect(function(input)
		if gui.Enabled and input.KeyCode == Enum.KeyCode.ButtonB then
			Wardrobe.close()
		end
	end)
	player:GetAttributeChangedSignal("NightLook"):Connect(function()
		if gui.Enabled then
			preview()
		end
	end)
	for _, d in card:GetDescendants() do
		if d:IsA("UIStroke") then
			d.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		end
	end
	-- 처음 온 사람에게는 옷장을 먼저 열어 준다
	task.spawn(function()
		while player:GetAttribute("NightLook") == nil or not player.Character do
			task.wait(0.5)
		end
		task.wait(2)
		if player:GetAttribute("NightLook") == 0 then
			Wardrobe.open()
		end
	end)
end

return Wardrobe
