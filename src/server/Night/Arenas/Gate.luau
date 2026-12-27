--!strict
-- 맵을 오가는 방울 문: 무지개 테와 도는 소용돌이, 이름표. 받침 가운데의 F 단추로 떠난다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Kit = require(script.Parent.Kit)

local Gate = {}

local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local PEARL = rgb(246, 243, 238)

local function line(parent: Instance, words: string, color: Color3, y: number, h: number)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, h)
	l.Position = UDim2.fromScale(0, y)
	l.FontFace = Theme.FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeColor3 = rgb(20, 22, 34)
	l.TextStrokeTransparency = 0.2
	l.Text = words
	l.Parent = parent
end

-- cf: 문 앞바닥의 가운데, 앞(-Z)이 다가오는 쪽
function Gate.build(
	folder: Instance,
	cf: CFrame,
	color: Color3,
	title: string,
	top: string,
	note: string,
	action: string,
	onUse: (Player) -> ()
)
	local k = Kit.new(folder, cf.Position, 7)
	k.base = cf
	k:tube(0, 0, 0, 5, 0.25, PEARL)
	k:tube(0, 0.2, 0, 4.6, 0.1, color, { mat = Kit.NEON, solid = false })
	for i = 0, 27 do
		local a, b = i / 28 * math.pi * 2, (i + 1) / 28 * math.pi * 2
		k:bar(
			Vector3.new(math.cos(a) * 2, 2.5 + math.sin(a) * 2.2, 0),
			Vector3.new(math.cos(b) * 2, 2.5 + math.sin(b) * 2.2, 0),
			0.26,
			color:Lerp(Color3.fromHSV(i / 28, 0.5, 1), 0.45),
			{ mat = Kit.NEON, solid = false }
		)
	end
	local film =
		k:ball(0, 2.5, 0, 3.8, color, { mat = Kit.NEON, clear = 0.6, solid = false }, 4.2, 0.12)
	Kit.light(film, color, 9, 1.2)
	-- 안에서 도는 소용돌이
	local whirl = k:at(0, 2.5, 0, 0, "Whirl")
	for arm = 0, 3 do
		for i = 1, 6 do
			local a = arm / 4 * math.pi * 2 + i * 0.42
			whirl:ball(
				math.cos(a) * i * 0.28,
				math.sin(a) * i * 0.28,
				-0.12,
				0.42 - i * 0.04,
				color:Lerp(WHITE, 0.3 + i * 0.08),
				{ mat = Kit.NEON, clear = 0.15, solid = false }
			)
		end
	end
	whirl:move(1.6, 0, Vector3.zAxis)

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(15, 6.4)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
	tag.MaxDistance = 260
	tag.LightInfluence = 0
	line(tag, top, color:Lerp(WHITE, 0.25), 0, 0.28)
	line(tag, title, WHITE, 0.28, 0.42)
	line(tag, note, rgb(226, 232, 244), 0.72, 0.26)
	tag.Parent = film

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = title
	prompt.ActionText = action
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = film
	prompt.Triggered:Connect(onUse)
end

return Gate
