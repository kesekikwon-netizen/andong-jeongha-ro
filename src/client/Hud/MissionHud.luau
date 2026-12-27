--!strict
-- 미션 화면: 일 고르기 창, 할 일 카드(단계·남은 시간·거리), 목표 자리 표시와 프롬프트.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local MissionFx = require(script.Parent.MissionFx)
local ReceiptToast = require(script.Parent.ReceiptToast)

local MissionHud = {}

local SPM = Config.StudsPerMeter
local player = Players.LocalPlayer

local function text(
	parent: Instance,
	size: number,
	color: Color3,
	pos: UDim2,
	box: UDim2
): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = pos
	t.Size = box
	t.FontFace = Theme.FONT
	t.TextSize = size
	t.TextColor3 = color
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true
	t.Parent = parent
	return t
end

local function button(
	parent: Instance,
	label: string,
	color: Color3,
	pos: UDim2,
	size: UDim2
): TextButton
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = color
	b.Position = pos
	b.Size = size
	b.FontFace = Theme.FONT
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = label
	b.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = b
	return b
end

function MissionHud.start(remotes: Instance)
	local remote = remotes:WaitForChild("Mission", 60)
	if not remote or not remote:IsA("RemoteEvent") then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoMission"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 41
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- 할 일 카드(왼쪽)
	local card = Theme.glassCard(gui)
	card.Name = "Task"
	card.Position = UDim2.fromOffset(12, 64)
	card.Size = UDim2.fromOffset(300, 104)
	card.Visible = false
	local title = text(card, 14, Theme.TEXT_DIM, UDim2.fromOffset(14, 8), UDim2.new(1, -80, 0, 18))
	local body = text(card, 17, Theme.TEXT, UDim2.fromOffset(14, 28), UDim2.new(1, -28, 0, 42))
	body.TextYAlignment = Enum.TextYAlignment.Top
	local info = text(card, 14, Theme.MONEY, UDim2.fromOffset(14, 74), UDim2.new(1, -28, 0, 18))
	local quit = button(
		card,
		"그만두기",
		Color3.fromRGB(96, 100, 110),
		UDim2.new(1, -72, 0, 7),
		UDim2.fromOffset(62, 22)
	)
	quit.TextSize = 12
	local barBack = Instance.new("Frame")
	barBack.BorderSizePixel = 0
	barBack.BackgroundColor3 = Color3.fromRGB(70, 74, 82)
	barBack.Position = UDim2.new(0, 14, 1, -8)
	barBack.Size = UDim2.new(1, -28, 0, 3)
	barBack.Parent = card
	local bar = Instance.new("Frame")
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = Theme.ACCENT
	bar.Size = UDim2.fromScale(0, 1)
	bar.Parent = barBack

	-- 목표 자리: 바닥 고리 + 떠 있는 표시 + 프롬프트(내 화면에만)
	local spot = Instance.new("Part")
	spot.Name = "MissionSpot"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanTouch = false
	spot.CanQuery = false
	spot.CastShadow = false
	spot.Shape = Enum.PartType.Cylinder
	spot.Material = Enum.Material.Neon
	spot.Color = Color3.fromRGB(255, 196, 60)
	spot.Transparency = 0.55
	spot.Size = Vector3.new(0.03, 0.34, 0.34) * SPM
	local prompt = Instance.new("ProximityPrompt")
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 2.4 * SPM
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	prompt.Parent = spot
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(120, 46)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 0.55 * SPM, 0)
	sign.AlwaysOnTop = true
	sign.Parent = spot
	local arrow = text(
		sign,
		24,
		Color3.fromRGB(255, 206, 80),
		UDim2.fromOffset(0, 20),
		UDim2.new(1, 0, 0, 24)
	)
	arrow.TextXAlignment = Enum.TextXAlignment.Center
	arrow.Text = "▼"
	local meters = text(sign, 16, Color3.new(1, 1, 1), UDim2.new(), UDim2.new(1, 0, 0, 20))
	meters.TextXAlignment = Enum.TextXAlignment.Center
	meters.TextStrokeTransparency = 0.4

	-- 힘 조절: 가운데 초록 자리를 표시가 오간다
	local gauge = Theme.glassCard(gui)
	gauge.Name = "Gauge"
	gauge.AnchorPoint = Vector2.new(0.5, 0)
	gauge.Position = UDim2.fromScale(0.5, 0.62)
	gauge.Size = UDim2.fromOffset(360, 44)
	gauge.Visible = false
	local function strip(color: Color3, x: number, w: number): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, 0.5)
		f.Size = UDim2.new(w, 0, 0, 14)
		f.Parent = gauge
		return f
	end
	strip(Color3.fromRGB(214, 84, 76), 0.5, 0.9)
	strip(Color3.fromRGB(240, 190, 70), 0.5, 0.56)
	strip(Color3.fromRGB(86, 206, 120), 0.5, 0.9 * 0.3)
	local needle = strip(Color3.new(1, 1, 1), 0.5, 0)
	needle.Size = UDim2.fromOffset(6, 34)
	local gaugeSpeed = 0
	local function gaugeAt(): number
		return math.sin(os.clock() * gaugeSpeed)
	end

	-- 퀴즈 창
	local quiz = Theme.glassCard(gui)
	quiz.Name = "Quiz"
	quiz.BackgroundTransparency = 0.04
	quiz.AnchorPoint = Vector2.new(0.5, 0.5)
	quiz.Position = UDim2.fromScale(0.5, 0.5)
	quiz.Size = UDim2.fromOffset(460, 240)
	quiz.Visible = false
	local question = text(quiz, 22, Theme.TEXT, UDim2.fromOffset(20, 14), UDim2.new(1, -40, 0, 60))
	question.TextXAlignment = Enum.TextXAlignment.Center
	local answers: { TextButton } = {}
	for i = 1, 3 do
		local b = button(
			quiz,
			"",
			Theme.ACCENT,
			UDim2.fromOffset(40, 82 + (i - 1) * 50),
			UDim2.new(1, -80, 0, 42)
		)
		b.TextSize = 18
		b.Activated:Connect(function()
			quiz.Visible = false
			remote:FireServer("step", i)
		end)
		answers[i] = b
	end
	local asked: any = nil
	local shown: any = nil -- 이미 저절로 띄운 문제
	local function ask()
		if asked then
			question.Text = asked.text
			for i, b in answers do
				b.Text = asked.choices[i]
			end
			quiz.Visible = true
		end
	end

	local touching = false
	local touchedAt = 0
	local deadline: number? = nil
	local target: Vector3? = nil

	-- 일하는 동안에는 목표 옆의 다른 안내를 끈다(같은 키가 겹치지 않게)
	local others: { ProximityPrompt }? = nil
	local muted: { ProximityPrompt } = {}
	local function mute(at: Vector3?)
		for _, p in muted do
			p.Enabled = true
		end
		table.clear(muted)
		if not at then
			return
		end
		if not others then
			local found: { ProximityPrompt } = {}
			for _, d in workspace:GetDescendants() do
				if d:IsA("ProximityPrompt") and d ~= prompt then
					table.insert(found, d)
				end
			end
			others = found
		end
		for _, p in others :: { ProximityPrompt } do
			local parent = p.Parent
			local pos = if parent and parent:IsA("BasePart")
				then parent.Position
				elseif parent and parent:IsA("Attachment") then parent.WorldPosition
				else nil
			if pos and p.Enabled and (pos - at).Magnitude < 4 * SPM then
				p.Enabled = false
				table.insert(muted, p)
			end
		end
	end

	local function clear()
		mute(nil)
		card.Visible = false
		gauge.Visible = false
		quiz.Visible = false
		asked = nil
		gaugeSpeed = 0
		touching = false
		spot.Parent = nil
		target = nil
		deadline = nil
	end

	-- 안내판에서 고른 곳까지 길을 알려 준다(그곳에서 F로 시작한다)
	local guiding = false
	local function guide(job: any)
		clear()
		guiding = true
		target = job.at
		title.Text = "오늘의 미션"
		body.Text = job.place .. "에서 " .. string.gsub(job.title, " %(끝냄%)$", "")
		bar.Size = UDim2.fromScale(0, 1)
		prompt.Enabled = false
		spot.CFrame = CFrame.new(job.at) * CFrame.Angles(0, 0, math.pi / 2)
		spot.Parent = workspace
		card.Visible = true
	end

	-- 일 고르기 창
	local list = Theme.glassCard(gui)
	list.Name = "Offer"
	list.BackgroundTransparency = 0.04
	list.AnchorPoint = Vector2.new(0.5, 0.5)
	list.Position = UDim2.fromScale(0.5, 0.5)
	list.Visible = false
	local rows: { Instance } = {}
	local listTitle = text(list, 18, Theme.TEXT, UDim2.fromOffset(18, 12), UDim2.new(1, -90, 0, 26))
	local close = button(
		list,
		"닫기",
		Color3.fromRGB(96, 100, 110),
		UDim2.new(1, -66, 0, 12),
		UDim2.fromOffset(52, 26)
	)
	close.Activated:Connect(function()
		list.Visible = false
	end)

	local function showOffer(shop: string, jobs: { any }, school: boolean)
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
		listTitle.Text = shop .. (if school then " 미션" else " 아르바이트")
		list.Size = UDim2.fromOffset(400, 56 + #jobs * 74)
		for i, job in jobs do
			local row = Instance.new("Frame")
			row.BackgroundTransparency = 1
			row.Position = UDim2.fromOffset(18, 48 + (i - 1) * 74)
			row.Size = UDim2.new(1, -36, 0, 70)
			row.Parent = list
			text(row, 16, Theme.TEXT, UDim2.new(), UDim2.new(1, -90, 0, 22)).Text = job.title
			text(row, 13, Theme.TEXT_DIM, UDim2.fromOffset(0, 22), UDim2.new(1, -90, 0, 34)).Text =
				job.about
			text(row, 14, Theme.MONEY, UDim2.new(1, -80, 0, 2), UDim2.fromOffset(80, 18)).Text =
				Theme.won(job.wage)
			local go = button(
				row,
				if job.at then "안내" else "시작",
				Theme.ACCENT,
				UDim2.new(1, -80, 0, 24),
				UDim2.fromOffset(76, 32)
			)
			go.Activated:Connect(function()
				list.Visible = false
				if job.at then
					guide(job)
				else
					remote:FireServer("start", job.id)
				end
			end)
			table.insert(rows, row)
		end
		list.Visible = true
	end

	prompt.Triggered:Connect(function()
		if asked then
			ask()
		elseif gaugeSpeed > 0 then
			remote:FireServer("step", gaugeAt())
		else
			remote:FireServer("step")
		end
	end)
	quit.Activated:Connect(function()
		if guiding then
			guiding = false
			clear()
		else
			remote:FireServer("cancel")
		end
	end)

	remote.OnClientEvent:Connect(function(data: any)
		if type(data) ~= "table" then
			return
		end
		if data.type == "offer" then
			showOffer(tostring(data.shop), data.jobs, data.school == true)
		elseif data.type == "fx" then
			MissionFx.play(data)
		elseif data.type == "retry" then
			body.Text = data.text
			if data.quiz then
				-- 맞는 답을 읽을 틈을 두고 새 문제를 띄운다
				asked = nil
				task.delay(1.6, function()
					if card.Visible and not asked then
						asked = data.quiz
					end
				end)
			end
		elseif data.type == "step" then
			list.Visible = false
			guiding = false
			target = data.position
			asked = data.quiz
			quiz.Visible = false
			touching = data.touch == true
			-- 뒤로 갈수록 표시가 빨라진다
			gaugeSpeed = if data.gauge then 2.4 + data.index * 0.35 else 0
			-- 껐다 켜야 떠 있던 안내의 글씨가 새 단계로 바뀐다
			prompt.Enabled = false
			task.delay(0.1, function()
				prompt.Enabled = not touching
			end)
			mute(data.position)
			deadline = data.deadline
			title.Text = string.format("%s  %d/%d", data.title, data.index, data.total)
			body.Text = data.text
			bar.Size = UDim2.fromScale((data.index - 1) / data.total, 1)
			prompt.ActionText = data.action
			prompt.ObjectText = data.title
			prompt.HoldDuration = data.hold
			spot.CFrame = CFrame.new(data.position) * CFrame.Angles(0, 0, math.pi / 2)
			spot.Parent = workspace
			card.Visible = true
		elseif data.type == "done" then
			clear()
			ReceiptToast.show(data.title .. " 완료", data.text, data.wage)
		else
			if data.type ~= "busy" then
				clear()
			end
			ReceiptToast.show("아르바이트", tostring(data.text or ""))
		end
	end)

	RunService.Heartbeat:Connect(function()
		if not target then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local d = math.floor(((target :: Vector3) - root.Position).Magnitude / SPM + 0.5)
			if guiding and d <= 3 then
				guiding = false
				clear()
				ReceiptToast.show(
					"오늘의 미션",
					"다 왔습니다. F를 눌러 시작하세요"
				)
				return
			end
			gauge.Visible = gaugeSpeed > 0 and d <= 3
			needle.Position = UDim2.fromScale(0.5 + gaugeAt() * 0.45, 0.5)
			if asked and d <= 3 and shown ~= asked and not quiz.Visible then
				shown = asked
				ask()
			elseif quiz.Visible and d > 5 then
				quiz.Visible = false
			end
			if touching and d <= 3 and os.clock() - touchedAt > 0.5 then
				touchedAt = os.clock()
				remote:FireServer("step")
			end
			meters.Text = d .. " m"
			arrow.Position = UDim2.fromOffset(0, 20 + math.sin(os.clock() * 5) * 3)
			local left = if deadline then deadline - workspace:GetServerTimeNow() else nil
			info.Text = if not left
				then "노란 표시로 가세요 · " .. d .. " m"
				elseif left > 0 then string.format(
					"남은 시간 %d초 · %d m",
					math.ceil(left),
					d
				)
				else string.format("늦었습니다 · %d m", d)
		end
	end)
end

return MissionHud
