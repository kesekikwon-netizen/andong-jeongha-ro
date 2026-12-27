--!strict
-- 모바일 터치 버튼: 세이프에어리어 대응 달리기·점프 버튼(≥44px).
-- 데스크톱에서는 만들지 않는다. 점프는 휴머노이드 점프, 달리기는 토글.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Tuning = require(ReplicatedStorage.Shared.Locomotion.Tuning)
local Booster = require(script.Parent.Parent.Night.Booster)

local MobileButtons = {}

local player = Players.LocalPlayer

local BTN = 64 -- 44px 최소 기준을 넉넉히 넘긴다
local MARGIN = 12

function MobileButtons.start()
	if not UserInputService.TouchEnabled then
		return
	end
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

	local gui = Instance.new("ScreenGui")
	gui.Name = "RoMobileButtons"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 45
	gui.Parent = playerGui

	local _, bottomRight = GuiService:GetGuiInset()
	local rightInset = bottomRight.X
	local bottomInset = bottomRight.Y

	local running = false

	-- 우하단: 점프
	local jump = Instance.new("TextButton")
	jump.Name = "Jump"
	jump.AnchorPoint = Vector2.new(1, 1)
	jump.Position = UDim2.new(1, -(MARGIN + rightInset), 1, -(bottomInset + MARGIN))
	jump.Size = UDim2.fromOffset(BTN, BTN)
	jump.BackgroundColor3 = Color3.fromRGB(26, 29, 37)
	jump.BackgroundTransparency = 0.3
	jump.FontFace = Font.new("rbxasset://fonts/families/NotoSansKR.json")
	jump.TextSize = 24
	jump.TextColor3 = Color3.fromRGB(238, 240, 244)
	jump.Text = "⤒"
	jump.Parent = gui
	local jcorner = Instance.new("UICorner")
	jcorner.CornerRadius = UDim.new(1, 0)
	jcorner.Parent = jump
	local jstroke = Instance.new("UIStroke")
	jstroke.Color = Color3.fromRGB(255, 255, 255)
	jstroke.Transparency = 0.85
	jstroke.Parent = jump

	-- 점프 왼쪽: 달리기 토글
	local run = Instance.new("TextButton")
	run.Name = "Run"
	run.AnchorPoint = Vector2.new(1, 1)
	run.Position = UDim2.new(1, -(MARGIN * 2 + BTN + rightInset), 1, -(bottomInset + MARGIN))
	run.Size = UDim2.fromOffset(BTN, BTN)
	run.BackgroundColor3 = Color3.fromRGB(26, 29, 37)
	run.BackgroundTransparency = 0.3
	run.FontFace = Font.new("rbxasset://fonts/families/NotoSansKR.json")
	run.TextSize = 18
	run.TextColor3 = Color3.fromRGB(238, 240, 244)
	run.Text = "달리기"
	run.Parent = gui
	local rcorner = Instance.new("UICorner")
	rcorner.CornerRadius = UDim.new(1, 0)
	rcorner.Parent = run
	local rstroke = Instance.new("UIStroke")
	rstroke.Color = Color3.fromRGB(255, 255, 255)
	rstroke.Transparency = 0.85
	rstroke.Parent = run

	local function humanoid(): Humanoid?
		local char = player.Character
		if not char then
			return nil
		end
		return char:FindFirstChildOfClass("Humanoid")
	end

	jump.Activated:Connect(function()
		local h = humanoid()
		if h and h.Health > 0 then
			h.Jump = true
			Booster.jump()
		end
	end)

	run.Activated:Connect(function()
		running = not running
		local h = humanoid()
		if h then
			h.WalkSpeed = if running then Tuning.RUN else Tuning.WALK
		end
		run.BackgroundColor3 = if running
			then Color3.fromRGB(64, 132, 251)
			else Color3.fromRGB(26, 29, 37)
	end)

	-- 캐릭터 재스폰 시 토글 상태 복원
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		local h = humanoid()
		if h then
			h.WalkSpeed = if running then Tuning.RUN else Tuning.WALK
		end
	end)
end

return MobileButtons
