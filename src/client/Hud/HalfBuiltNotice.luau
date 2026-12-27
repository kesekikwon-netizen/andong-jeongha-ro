--!strict
-- 지도를 짓는 도중에 스튜디오에서 실행했을 때의 안내. 서버가 workspace 속성 HalfBuilt 를 켠다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local HalfBuiltNotice = {}

local shown = false

local function show()
	if shown or not workspace:GetAttribute("HalfBuilt") then
		return
	end
	shown = true
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoHalfBuiltNotice"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local note = Instance.new("TextLabel")
	note.AnchorPoint = Vector2.new(0.5, 0)
	note.Position = UDim2.fromScale(0.5, 0.12)
	note.Size = UDim2.new(0.9, 0, 0, 96)
	note.BackgroundColor3 = Color3.fromRGB(176, 40, 32)
	note.FontFace = Theme.FONT
	note.TextSize = 22
	note.TextWrapped = true
	note.TextColor3 = Color3.new(1, 1, 1)
	note.Text =
		"지도를 짓는 도중에 실행되어 건물과 롤러코스터가 빠져 있습니다.\n정지를 누르고 2분 뒤에 다시 실행해 주세요."
	note.Parent = gui
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(760, 96)
	limit.Parent = note
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = note
end

function HalfBuiltNotice.start()
	workspace:GetAttributeChangedSignal("HalfBuilt"):Connect(show)
	show()
end

return HalfBuiltNotice
