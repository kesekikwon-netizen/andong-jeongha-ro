--!strict
-- PlaygroundClient: 놀이터 탑승 입력(Input Action System) + 한국어 HUD + 모바일 터치 버튼 +
-- Commit 3 폴리시(Animator 포즈, Audio API 3D 사운드, ParticleEmitter 착지·모래 VFX).
-- 서버 권한 상태(Remotes.Interaction "playgroundState"/"playgroundEvent")만 받아 표시·입력한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local PlaygroundTypes = require(ReplicatedStorage.Shared.Build.Playground.PlaygroundTypes)

local PlaygroundClient = {}

export type RideHudState = {
	equipId: string,
	equipKind: string,
	label: string,
	seatIndex: number?,
	seatCapacity: number?,
}

type AudioRig = {
	emitter: Instance,
	player: Instance,
	wire: Instance,
	anchor: BasePart?,
}

-- Commit 3 애니메이션 자산 ID (업로드 전 nil → 서버 PlaygroundPose Motor6D 폴백 활성)
local POSE_ANIM_IDS: { [string]: string? } = {
	TubeSlide = nil,
	WaveSlide = nil,
	ToddlerSlide = nil,
	NormalSwing = nil,
	BasketSwing = nil,
	ToddlerSwing = nil,
	Seesaw = nil,
	MerryGoRound = nil,
	SpringRider = nil,
	ZipLine = nil,
}

-- Commit 3 Audio API 자산 ID (업로드 전 nil → 안전 노옵, ID 주입 즉시 3D AudioEmitter 재생)
local SOUND_ASSET_IDS: { [string]: string? } = {
	slideStart = nil,
	slideLanded = nil,
	swingMount = nil,
	swingDismount = nil,
	merryPush = nil,
	zipStart = nil,
	zipLanded = nil,
	trampolineBounce = nil,
	sandScoop = nil,
}

local PUMP_KINDS: { [string]: boolean } = {
	NormalSwing = true,
	BasketSwing = true,
	ToddlerSwing = true,
	Seesaw = true,
	MerryGoRound = true,
	SpringRider = true,
}

local player = Players.LocalPlayer

local started = false
local interactRemote: RemoteEvent? = nil
local currentRide: RideHudState? = nil
local lastSentAxis = 0
local lastResonantActive = false
local lastAxisSentAt = 0
local keepaliveAcc = 0

local screenGui: ScreenGui? = nil
local hudCard: Frame? = nil
local titleLabel: TextLabel? = nil
local hintLabel: TextLabel? = nil
local touchHolder: Frame? = nil
local pumpBtn: TextButton? = nil
local dismountBtn: TextButton? = nil

local inputContext: Instance? = nil
local connections: { RBXScriptConnection } = {}
local activeAnimTrack: AnimationTrack? = nil
local trackCache: { [Animator]: { [string]: AnimationTrack } } = {}
local activeAudioRig: AudioRig? = nil
local listenerNodes: { Instance } = {}
local activeVfxParts: { [BasePart]: boolean } = {}

-- ── Commit 3: Animator 포즈 (Humanoid:LoadAnimation 금지) ────

local function stopRidePose()
	if activeAnimTrack then
		pcall(function()
			activeAnimTrack:Stop(0.15)
		end)
		activeAnimTrack = nil
	end
end

local function playRidePose(equipKind: string)
	stopRidePose()
	local animId = POSE_ANIM_IDS[equipKind]
	if not animId or animId == "" then
		return
	end
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if not hum then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local perAnimator = trackCache[animator]
	if not perAnimator then
		perAnimator = {}
		trackCache[animator] = perAnimator
	end
	local track = perAnimator[equipKind]
	if not track then
		local anim = Instance.new("Animation")
		anim.Name = "PlaygroundPose_" .. equipKind
		anim.AnimationId = animId
		local ok, loaded = pcall(function()
			return animator:LoadAnimation(anim)
		end)
		anim:Destroy()
		if not ok or not loaded then
			return
		end
		track = loaded
		track.Looped = true
		perAnimator[equipKind] = track
	end
	activeAnimTrack = track
	pcall(function()
		track:Play(0.15)
	end)
end

-- ── Commit 3: Audio API (AudioListener + AudioPlayer -> Wire -> AudioEmitter) ─

local function ensureAudioListener()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if cam:FindFirstChildOfClass("AudioListener") ~= nil then
		return
	end
	pcall(function()
		local listener: any = Instance.new("AudioListener" :: any)
		listener.Name = "PlaygroundAudioListener"
		listener.Parent = cam

		local output: any = Instance.new("AudioDeviceOutput" :: any)
		output.Name = "PlaygroundAudioOutput"
		output.Parent = listener

		local wire: any = Instance.new("Wire" :: any)
		wire.Name = "PlaygroundListenerWire"
		wire.SourceInstance = listener
		wire.TargetInstance = output
		wire.Parent = listener

		table.insert(listenerNodes, listener)
	end)
end

local function cleanupAudioRig()
	if activeAudioRig then
		local rig = activeAudioRig
		activeAudioRig = nil
		pcall(function()
			rig.wire:Destroy()
			rig.player:Destroy()
			rig.emitter:Destroy()
			if rig.anchor then
				rig.anchor:Destroy()
			end
		end)
	end
end

local function playSpatialAudio(eventName: string, worldPos: Vector3?)
	local assetId = SOUND_ASSET_IDS[eventName]
	if not assetId or assetId == "" then
		return
	end
	ensureAudioListener()
	cleanupAudioRig()

	local ok = pcall(function()
		local hostPart: BasePart? = nil
		local tempAnchor: BasePart? = nil
		if worldPos then
			local p = Instance.new("Part")
			p.Name = "PlaygroundAudioAnchor"
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
			p.Transparency = 1
			p.Size = Vector3.new(0.2, 0.2, 0.2)
			p.Position = worldPos
			p.Parent = workspace
			hostPart = p
			tempAnchor = p
		else
			local char = player.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if root and root:IsA("BasePart") then
				hostPart = root
			end
		end
		if not hostPart then
			return
		end

		local emitter: any = Instance.new("AudioEmitter" :: any)
		emitter.Name = "PlaygroundAudioEmitter"
		emitter.Parent = hostPart

		local audioPlayer: any = Instance.new("AudioPlayer" :: any)
		audioPlayer.Name = "PlaygroundAudioPlayer"
		audioPlayer.Asset = assetId
		audioPlayer.Parent = emitter

		local wire: any = Instance.new("Wire" :: any)
		wire.Name = "PlaygroundAudioWire"
		wire.SourceInstance = audioPlayer
		wire.TargetInstance = emitter
		wire.Parent = emitter

		activeAudioRig = {
			emitter = emitter,
			player = audioPlayer,
			wire = wire,
			anchor = tempAnchor,
		}
		audioPlayer:Play()
	end)
	if not ok then
		cleanupAudioRig()
	end
end

-- ── Commit 3: ParticleEmitter 착지·모래·트램펄린 VFX ─────────

local function emitPlaygroundParticles(pos: Vector3, style: "landing" | "sand" | "bounce")
	local part = Instance.new("Part")
	part.Name = "PlaygroundVfxBurst"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.new(0.4, 0.2, 0.4)
	part.Position = pos
	part.Parent = workspace
	activeVfxParts[part] = true

	local pe = Instance.new("ParticleEmitter")
	pe.Enabled = false
	pe.LightEmission = 0.05
	pe.SpreadAngle = Vector2.new(65, 65)
	pe.Drag = 3.5

	if style == "sand" then
		pe.Color = ColorSequence.new(Color3.fromRGB(228, 204, 152), Color3.fromRGB(196, 170, 122))
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		pe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		pe.Lifetime = NumberRange.new(0.35, 0.65)
		pe.Speed = NumberRange.new(4, 9)
		pe.Acceleration = Vector3.new(0, -24, 0)
		pe.Parent = part
		pe:Emit(18)
	elseif style == "bounce" then
		pe.Color = ColorSequence.new(Color3.fromRGB(246, 224, 118), Color3.fromRGB(118, 214, 246))
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(1, 0.08),
		})
		pe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		pe.Lifetime = NumberRange.new(0.28, 0.5)
		pe.Speed = NumberRange.new(5, 11)
		pe.Acceleration = Vector3.new(0, -10, 0)
		pe.Parent = part
		pe:Emit(14)
	else
		pe.Color = ColorSequence.new(Color3.fromRGB(242, 242, 238), Color3.fromRGB(214, 218, 222))
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.4),
			NumberSequenceKeypoint.new(1, 0.85),
		})
		pe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		pe.Lifetime = NumberRange.new(0.3, 0.55)
		pe.Speed = NumberRange.new(2, 6)
		pe.Acceleration = Vector3.new(0, 1.5, 0)
		pe.Parent = part
		pe:Emit(12)
	end

	task.delay(0.85, function()
		activeVfxParts[part] = nil
		if part.Parent then
			part:Destroy()
		end
	end)
end

-- ── 서버 전송 헬퍼 ────────────────────────────────────────────

local function sendPlayground(payload: { [string]: any })
	if not interactRemote then
		return
	end
	interactRemote:FireServer(PlaygroundTypes.INTERACTION_KIND, payload)
end

local function sendPumpAxis(axis: number, force: boolean)
	if not currentRide or not PUMP_KINDS[currentRide.equipKind] then
		return
	end
	local clamped = math.clamp(axis, -1, 1)
	local now = os.clock()
	if
		not force
		and clamped ~= 0
		and (now - lastAxisSentAt < 0.05 or math.abs(clamped - lastSentAxis) < 0.05)
	then
		return
	end
	lastSentAxis = clamped
	lastAxisSentAt = now
	sendPlayground({
		op = "input",
		equipId = currentRide.equipId,
		axis = clamped,
	})
end

local function sendResonantPump(active: boolean)
	if not currentRide or not PUMP_KINDS[currentRide.equipKind] then
		return
	end
	lastResonantActive = active
	lastAxisSentAt = os.clock()
	sendPlayground({
		op = "pump",
		equipId = currentRide.equipId,
		axis = if active then 1 else 0,
	})
end

local function sendDismount()
	if not currentRide then
		return
	end
	sendPlayground({
		op = "dismount",
		equipId = currentRide.equipId,
	})
end

-- ── HUD 뷰 (상태와 분리, 해상도 독립 Scale + UISizeConstraint) ─

local function hintTextFor(ride: RideHudState): string
	local touch = UserInputService.TouchEnabled
	local kind = ride.equipKind
	if kind == "BasketSwing" then
		return if touch
			then "바구니 그네 · 밀기 버튼으로 흔들기 · 내리기"
			else "바구니 그네: W/S 밀기 · Space 내리기"
	elseif kind == "NormalSwing" or kind == "ToddlerSwing" then
		return if touch
			then "그네 타기: 밀기 버튼 · 내리기"
			else "그네 타기: W/S 밀기 · Space 내리기"
	elseif kind == "Seesaw" then
		return if touch
			then "시소 타기: 밀기 버튼으로 흔들기 · 내리기"
			else "시소 타기: W/S 흔들기 · Space 내리기"
	elseif kind == "MerryGoRound" then
		return if touch
			then "회전무대: 밀기 버튼으로 돌리기 · 내리기"
			else "회전무대: W/S 돌리기 · 바깥 친구가 밀어줄 수 있어요 · Space 내리기"
	elseif kind == "SpringRider" then
		return if touch
			then "스프링 놀이: 밀기 버튼 · 내리기"
			else "스프링 놀이: W/S 앞뒤 흔들기 · Space 내리기"
	elseif kind == "TubeSlide" or kind == "WaveSlide" or kind == "ToddlerSlide" then
		return if touch
			then "미끄럼틀 활강 중 · 착지 패드까지 이동합니다"
			else "미끄럼틀 타는 중 · 착지까지 기다리거나 Space 내리기"
	elseif kind == "ZipLine" then
		return if touch
			then "짚라인 활강 중 · 내리기 버튼으로 놓기"
			else "짚라인 타는 중 · Space 로 중간에 놓기"
	end
	return if touch then "놀이 중 · 내리기 버튼" else "놀이 중 · Space 내리기"
end

local function renderHud()
	local ride = currentRide
	if not hudCard or not titleLabel or not hintLabel or not touchHolder or not pumpBtn then
		return
	end
	if not ride then
		hudCard.Visible = false
		touchHolder.Visible = false
		if inputContext then
			pcall(function()
				(inputContext :: any).Enabled = false
			end)
		end
		return
	end

	titleLabel.Text = ride.label
	hintLabel.Text = hintTextFor(ride)
	hudCard.Visible = true

	local canPump = PUMP_KINDS[ride.equipKind] == true
	touchHolder.Visible = UserInputService.TouchEnabled
	pumpBtn.Visible = canPump

	if inputContext then
		pcall(function()
			(inputContext :: any).Enabled = true
		end)
	end
end

local function buildHud(playerGui: PlayerGui)
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoPlaygroundHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 55
	gui.Parent = playerGui
	screenGui = gui

	local card, _ = Theme.glassCard(gui)
	card.Name = "RidePrompt"
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.fromScale(0.5, 0.91)
	card.Size = UDim2.fromScale(0.36, 0.085)
	card.Visible = false

	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(250, 56)
	sizeLimit.MaxSize = Vector2.new(440, 74)
	sizeLimit.Parent = card

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = card

	local title = Instance.new("TextLabel")
	title.Name = "EquipTitle"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromScale(0, 0)
	title.Size = UDim2.fromScale(1, 0.48)
	title.FontFace = Theme.FONT
	title.TextScaled = true
	title.TextColor3 = Theme.TEXT
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Text = ""
	title.Parent = card
	local titleLim = Instance.new("UITextSizeConstraint")
	titleLim.MinTextSize = 13
	titleLim.MaxTextSize = 18
	titleLim.Parent = title

	local hint = Instance.new("TextLabel")
	hint.Name = "RideHint"
	hint.BackgroundTransparency = 1
	hint.Position = UDim2.fromScale(0, 0.52)
	hint.Size = UDim2.fromScale(1, 0.48)
	hint.FontFace = Theme.FONT
	hint.TextScaled = true
	hint.TextColor3 = Theme.TEXT_DIM
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.Text = ""
	hint.Parent = card
	local hintLim = Instance.new("UITextSizeConstraint")
	hintLim.MinTextSize = 11
	hintLim.MaxTextSize = 14
	hintLim.Parent = hint

	local bottomInset = 0
	pcall(function()
		local g = GuiService :: any
		if g.GetBottomInset then
			local v = g:GetBottomInset()
			if type(v) == "number" then
				bottomInset = v
			end
		end
	end)

	local holder = Instance.new("Frame")
	holder.Name = "TouchRideControls"
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = UDim2.new(1, -16, 1, -(bottomInset + 96))
	holder.Size = UDim2.fromOffset(156, 72)
	holder.BackgroundTransparency = 1
	holder.Visible = false
	holder.Parent = gui

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 12)
	layout.Parent = holder

	local pump = Theme.button(holder, "밀기", true)
	pump.Name = "TouchPumpButton"
	pump.Size = UDim2.fromOffset(72, 72)
	pump.LayoutOrder = 1
	local pCorner = pump:FindFirstChildOfClass("UICorner")
	if pCorner then
		pCorner.CornerRadius = UDim.new(1, 0)
	end

	local dismount = Theme.button(holder, "내리기", false)
	dismount.Name = "TouchDismountButton"
	dismount.Size = UDim2.fromOffset(68, 68)
	dismount.LayoutOrder = 2
	local dCorner = dismount:FindFirstChildOfClass("UICorner")
	if dCorner then
		dCorner.CornerRadius = UDim.new(1, 0)
	end

	hudCard = card
	titleLabel = title
	hintLabel = hint
	touchHolder = holder
	pumpBtn = pump
	dismountBtn = dismount
end

-- ── Input Action System (키보드 · 게임패드 · 터치 단일 계층) ──

local function setupInputActions(playerGui: PlayerGui)
	local ok = pcall(function()
		local actionTypeEnum: any = (Enum :: any).InputActionType

		local ctx: any = Instance.new("InputContext" :: any)
		ctx.Name = "PlaygroundRideContext"
		ctx.Enabled = false
		ctx.Priority = 100
		ctx.Sink = false
		ctx.Parent = playerGui
		inputContext = ctx

		local pumpAction: any = Instance.new("InputAction" :: any)
		pumpAction.Name = "SwingPump"
		pumpAction.Type = actionTypeEnum.Direction1D
		pumpAction.Parent = ctx

		local wsBind: any = Instance.new("InputBinding" :: any)
		wsBind.Name = "KeyboardWS"
		wsBind.Up = Enum.KeyCode.W
		wsBind.Down = Enum.KeyCode.S
		wsBind.Parent = pumpAction

		local arrowBind: any = Instance.new("InputBinding" :: any)
		arrowBind.Name = "KeyboardArrows"
		arrowBind.Up = Enum.KeyCode.Up
		arrowBind.Down = Enum.KeyCode.Down
		arrowBind.Parent = pumpAction

		local dpadBind: any = Instance.new("InputBinding" :: any)
		dpadBind.Name = "GamepadDPad"
		dpadBind.Up = Enum.KeyCode.DPadUp
		dpadBind.Down = Enum.KeyCode.DPadDown
		dpadBind.Parent = pumpAction

		local triggerBind: any = Instance.new("InputBinding" :: any)
		triggerBind.Name = "GamepadTriggers"
		triggerBind.Up = Enum.KeyCode.ButtonR2
		triggerBind.Down = Enum.KeyCode.ButtonL2
		triggerBind.Parent = pumpAction

		local stickAction: any = Instance.new("InputAction" :: any)
		stickAction.Name = "SwingStick"
		stickAction.Type = actionTypeEnum.Direction2D
		stickAction.Parent = ctx

		local stickBind: any = Instance.new("InputBinding" :: any)
		stickBind.Name = "GamepadThumbstick1"
		stickBind.KeyCode = Enum.KeyCode.Thumbstick1
		stickBind.Parent = stickAction

		local touchPumpAction: any = Instance.new("InputAction" :: any)
		touchPumpAction.Name = "TouchPump"
		touchPumpAction.Type = actionTypeEnum.Bool
		touchPumpAction.Parent = ctx

		if pumpBtn then
			local touchPumpBind: any = Instance.new("InputBinding" :: any)
			touchPumpBind.Name = "TouchPumpUI"
			touchPumpBind.UIButton = pumpBtn
			touchPumpBind.Parent = touchPumpAction
		end

		local dismountAction: any = Instance.new("InputAction" :: any)
		dismountAction.Name = "RideDismount"
		dismountAction.Type = actionTypeEnum.Bool
		dismountAction.Parent = ctx

		for _, item in
			{
				{ name = "KeyboardSpace", key = Enum.KeyCode.Space },
				{ name = "GamepadB", key = Enum.KeyCode.ButtonB },
			}
		do
			local b: any = Instance.new("InputBinding" :: any)
			b.Name = item.name
			b.KeyCode = item.key
			b.Parent = dismountAction
		end

		if dismountBtn then
			local touchDismountBind: any = Instance.new("InputBinding" :: any)
			touchDismountBind.Name = "TouchDismountUI"
			touchDismountBind.UIButton = dismountBtn
			touchDismountBind.Parent = dismountAction
		end

		local function recomputeAxis()
			local v1 = pumpAction:GetState()
			local axis1 = if type(v1) == "number" then v1 else 0
			local v2 = stickAction:GetState()
			local axis2 = if typeof(v2) == "Vector2" then v2.Y else 0
			local combined = if math.abs(axis1) >= math.abs(axis2) then axis1 else axis2
			sendPumpAxis(combined, false)
		end

		table.insert(
			connections,
			(pumpAction.StateChanged :: RBXScriptSignal):Connect(recomputeAxis)
		)
		table.insert(
			connections,
			(stickAction.StateChanged :: RBXScriptSignal):Connect(recomputeAxis)
		)
		table.insert(
			connections,
			(touchPumpAction.StateChanged :: RBXScriptSignal):Connect(function(active: unknown)
				sendResonantPump(active == true)
			end)
		)
		table.insert(
			connections,
			(dismountAction.Pressed :: RBXScriptSignal):Connect(function()
				sendDismount()
			end)
		)
	end)

	if not ok then
		warn("[ro] PlaygroundClient: InputContext unavailable, using UserInputService fallback")
	end

	-- 모든 Roblox 런타임에서 W/S/화살표 펌프·Space 하차가 100% 반응하도록 UserInputService 폴백을 상시 병행한다.
	local function syncKeyboardAxis()
		if not currentRide or not PUMP_KINDS[currentRide.equipKind] then
			return
		end
		local fwd = UserInputService:IsKeyDown(Enum.KeyCode.W)
			or UserInputService:IsKeyDown(Enum.KeyCode.Up)
		local back = UserInputService:IsKeyDown(Enum.KeyCode.S)
			or UserInputService:IsKeyDown(Enum.KeyCode.Down)
		local axis = (if fwd then 1 else 0) - (if back then 1 else 0)
		sendPumpAxis(axis, axis == 0 and math.abs(lastSentAxis) > 0.05)
	end

	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if processed or not currentRide then
				return
			end
			local kc = input.KeyCode
			if kc == Enum.KeyCode.Space or kc == Enum.KeyCode.ButtonB then
				sendDismount()
			elseif
				kc == Enum.KeyCode.W
				or kc == Enum.KeyCode.S
				or kc == Enum.KeyCode.Up
				or kc == Enum.KeyCode.Down
			then
				syncKeyboardAxis()
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if not currentRide then
				return
			end
			local kc = input.KeyCode
			if
				kc == Enum.KeyCode.W
				or kc == Enum.KeyCode.S
				or kc == Enum.KeyCode.Up
				or kc == Enum.KeyCode.Down
			then
				syncKeyboardAxis()
			end
		end)
	)
end

local function applyClientTrampolineBounce(bounceVy: number, maxHoriz: number)
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local rootInst = char:FindFirstChild("HumanoidRootPart")
	local root = if rootInst and rootInst:IsA("BasePart") then rootInst :: BasePart else nil
	if not hum or not root or hum.Health <= 0 then
		return
	end
	local vY = math.clamp(bounceVy, 20, 122)
	local capH = math.clamp(maxHoriz, 6, 24)
	local cur = root.AssemblyLinearVelocity
	local horiz = Vector3.new(cur.X, 0, cur.Z)
	if horiz.Magnitude > capH then
		horiz = horiz.Unit * capH
	end
	hum.Sit = false
	root.Anchored = false
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	root.AssemblyLinearVelocity = Vector3.new(horiz.X, vY, horiz.Z)
	-- 착지 프레임 바닥 마찰에 속도가 흡수되지 않도록 1프레임 뒤 보강
	RunService.Stepped:Once(function()
		if root.Parent and hum.Parent and hum.Health > 0 then
			local vNow = root.AssemblyLinearVelocity
			if vNow.Y < vY * 0.55 then
				hum:ChangeState(Enum.HumanoidStateType.Freefall)
				root.AssemblyLinearVelocity = Vector3.new(horiz.X, vY, horiz.Z)
			end
		end
	end)
end

-- ── 서버 상태·이벤트 수신 ─────────────────────────────────────

local function parsePos(raw: unknown): Vector3?
	if typeof(raw) ~= "table" then
		return nil
	end
	local p = raw :: { any }
	if type(p[1]) == "number" and type(p[2]) == "number" and type(p[3]) == "number" then
		return Vector3.new(p[1], p[2], p[3])
	end
	return nil
end

local function onServerMessage(action: unknown, payload: unknown)
	if typeof(action) ~= "string" or typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { [string]: any }

	if action == "playgroundState" then
		if data.active == true and typeof(data.equipId) == "string" then
			local equipKind = if typeof(data.equipKind) == "string"
				then data.equipKind :: string
				else "Playground"
			local label = if typeof(data.label) == "string" and data.label ~= ""
				then data.label :: string
				else equipKind
			currentRide = {
				equipId = data.equipId :: string,
				equipKind = equipKind,
				label = label,
				seatIndex = if type(data.seatIndex) == "number" then data.seatIndex else nil,
				seatCapacity = if type(data.seatCapacity) == "number"
					then data.seatCapacity
					else nil,
			}
			lastSentAxis = 0
			lastResonantActive = false
			keepaliveAcc = 0
			playRidePose(equipKind)
			renderHud()
		else
			currentRide = nil
			lastSentAxis = 0
			lastResonantActive = false
			keepaliveAcc = 0
			stopRidePose()
			renderHud()
		end
		return
	end

	if action == "playgroundEvent" then
		local evName = if typeof(data.event) == "string" then data.event :: string else ""
		local pos = parsePos(data.position)
		if
			evName == "trampolineBounce"
			and data.forRider == true
			and type(data.bounceVy) == "number"
		then
			local maxH = if type(data.maxHoriz) == "number" then data.maxHoriz :: number else 18
			applyClientTrampolineBounce(data.bounceVy :: number, maxH)
		end
		if evName ~= "" then
			playSpatialAudio(evName, pos)
		end
		if pos then
			if evName == "slideLanded" or evName == "zipLanded" then
				emitPlaygroundParticles(pos, "landing")
			elseif evName == "sandScoop" then
				emitPlaygroundParticles(pos, "sand")
			elseif evName == "trampolineBounce" then
				emitPlaygroundParticles(pos, "bounce")
			end
		end
	end
end

-- ── 시작 / 정리 ───────────────────────────────────────────────

function PlaygroundClient.start(remote: RemoteEvent)
	if started then
		PlaygroundClient.Cleanup()
	end
	started = true
	interactRemote = remote

	local playerGui = player:WaitForChild("PlayerGui", 15) :: PlayerGui?
	if not playerGui then
		started = false
		return
	end

	ensureAudioListener()
	buildHud(playerGui)
	setupInputActions(playerGui)

	table.insert(connections, remote.OnClientEvent:Connect(onServerMessage))
	-- W/S 또는 모바일 "밀기" 길게 누를 때 서버 2.5초 입력 타임아웃을 막는 1.0초 keepalive
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			if not currentRide or not PUMP_KINDS[currentRide.equipKind] then
				keepaliveAcc = 0
				return
			end
			if not lastResonantActive and math.abs(lastSentAxis) <= 0.05 then
				keepaliveAcc = 0
				return
			end
			keepaliveAcc += dt
			if keepaliveAcc >= 1.0 then
				keepaliveAcc = 0
				if lastResonantActive then
					sendResonantPump(true)
				else
					sendPumpAxis(lastSentAxis, true)
				end
			end
		end)
	)
	table.insert(
		connections,
		player.CharacterRemoving:Connect(function()
			currentRide = nil
			lastSentAxis = 0
			lastResonantActive = false
			keepaliveAcc = 0
			trackCache = {}
			stopRidePose()
			cleanupAudioRig()
			renderHud()
		end)
	)
end

function PlaygroundClient.Cleanup()
	started = false
	currentRide = nil
	lastSentAxis = 0
	lastResonantActive = false
	keepaliveAcc = 0
	stopRidePose()
	cleanupAudioRig()

	for _, c in connections do
		c:Disconnect()
	end
	connections = {}

	for part in activeVfxParts do
		if part.Parent then
			part:Destroy()
		end
	end
	activeVfxParts = {}

	for _, node in listenerNodes do
		if node.Parent then
			node:Destroy()
		end
	end
	listenerNodes = {}

	if inputContext then
		inputContext:Destroy()
		inputContext = nil
	end
	if screenGui then
		screenGui:Destroy()
		screenGui = nil
	end

	hudCard = nil
	titleLabel = nil
	hintLabel = nil
	touchHolder = nil
	pumpBtn = nil
	dismountBtn = nil
	trackCache = {}
	interactRemote = nil
end

PlaygroundClient.stop = PlaygroundClient.Cleanup

return PlaygroundClient
