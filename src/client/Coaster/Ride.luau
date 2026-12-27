--!strict
-- 롤러코스터를 탄 사람의 화면과 소리. 머리가 차와 함께 기울고 흔들리며, 빠를수록 시야가 넓어지고
-- 바람 줄기가 스치고, 레일·바람·비명 소리가 속도를 따라간다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Audio.Catalog)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Track = require(ReplicatedStorage.Shared.Coaster.Track)

local Ride = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new
local STEP = "CoasterRideCamera"
local EYE = 1.02 -- m, 앉는 면에서 눈까지

export type State = {
	s: number,
	car: number,
	speed: number, -- m/s
	here: boolean,
	clock: number,
	seatRest: CFrame,
}

local state: State? = nil
local on = false
local outside = false -- 밖에서 보기
local steady = false -- 흔들림 끔
local look = Vector2.zero -- 사용자가 돌린 시선(라디안). 저절로 되돌리지 않는다
local aim = Vector2.zero -- 화면에 부드럽게 반영된 시선
local zoom = 11 -- 밖에서 볼 때 거리(m)
local sway = Vector3.zero -- 관성으로 밀린 머리(m)
local frame = CFrame.identity -- 부드럽게 따라가는 차의 방향
local lens = 74
local punch = 0
local oldSpeed = 0
local oldS = 0
local shownG = 1
local keep: { fov: number, min: number, max: number, camera: Enum.CameraType }? = nil
local cleanup: { Instance } = {}
local links: { RBXScriptConnection } = {}
local sounds: { [string]: Sound } = {}
local streaks: ParticleEmitter? = nil
local streakPart: Part? = nil
local blur: BlurEffect? = nil
local tone: ColorCorrectionEffect? = nil
local speedText: TextLabel? = nil
local lineText: TextLabel? = nil
local vignette: Frame? = nil

-- 선로의 어느 지점에서 무슨 소리와 충격을 낼지
type Cue = { s: number, sound: string, volume: number, punch: number }
local cues: { Cue } = {}
do
	local function cue(name: string, ahead: number, sound: string, volume: number, kick: number)
		table.insert(
			cues,
			{ s = Track.mark(name) + ahead, sound = sound, volume = volume, punch = kick }
		)
	end
	cue("drop", 2, "coasterCrowdB", 0.75, 2)
	cue("drop", 26, "coasterPassB", 0.8, 6)
	cue("loop1", 0, "coasterPassA", 0.8, 4)
	cue("loop1", 26, "coasterCrowdA", 0.6, 0)
	cue("roll1", 4, "coasterPassB", 0.7, 3)
	cue("roll1", 34, "coasterCrowdC", 0.55, 0)
	cue("loop2", 0, "coasterPassA", 0.8, 4)
	cue("loop2", 30, "coasterCrowdA", 0.6, 0)
	cue("launch", -2, "coasterHiss", 0.8, 0)
	cue("launch", 3, "coasterLaunch", 1, 16)
	cue("launch", 8, "coasterCrowdB", 0.8, 0)
	cue("topHat", 6, "coasterCrowdC", 0.65, 0)
	cue("topHat", 26, "coasterPassB", 0.8, 4)
end

local function make(class: string, parent: Instance, props: { [string]: any }): any
	local x: any = Instance.new(class :: any)
	for k, v in props do
		x[k] = v
	end
	x.Parent = parent
	table.insert(cleanup, x)
	return x
end

local function buildSounds(gui: Instance)
	for _, key in
		{
			"coasterRail",
			"coasterChain",
			"coasterWind",
			"coasterRumble",
			"coasterHiss",
			"coasterLaunch",
			"coasterPassA",
			"coasterPassB",
			"coasterCrowdA",
			"coasterCrowdB",
			"coasterCrowdC",
		}
	do
		local e = (Catalog.SOURCES :: any)[key]
		sounds[key] =
			make("Sound", gui, { Name = key, SoundId = e.id, Looped = e.looped, Volume = 0 })
		if e.looped then
			sounds[key]:Play()
		end
	end
end

local function buildScreen()
	local gui = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), {
		Name = "CoasterRide",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 40,
	})
	-- 가장자리를 어둡게: 빠를수록 가운데로 눈이 모인다
	local edge = make("Frame", gui, {
		Name = "Edge",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	})
	for _, spec in
		{
			{ UDim2.fromScale(0.24, 1), UDim2.fromScale(0, 0), 0 },
			{ UDim2.fromScale(0.24, 1), UDim2.fromScale(0.76, 0), 180 },
		}
	do
		local f = make("Frame", edge, {
			Size = spec[1],
			Position = spec[2],
			BackgroundColor3 = Color3.new(),
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
		})
		make("UIGradient", f, {
			Rotation = spec[3],
			Transparency = NumberSequence.new(0, 1),
		})
	end
	vignette = edge

	local card = Theme.glassCard(gui)
	card.Name = "Speed"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, 12)
	card.Size = UDim2.fromOffset(330, 74)
	table.insert(cleanup, card)
	local big = Theme.label(card, "0", 34)
	big.Size = UDim2.new(1, -20, 0, 40)
	big.Position = UDim2.fromOffset(10, 5)
	big.TextXAlignment = Enum.TextXAlignment.Center
	speedText = big
	local small = Theme.label(card, "", 14)
	small.Size = UDim2.new(1, -20, 0, 20)
	small.Position = UDim2.fromOffset(10, 47)
	small.TextXAlignment = Enum.TextXAlignment.Center
	lineText = small

	local function button(text: string, order: number, act: (TextButton) -> ())
		local b = Theme.button(gui, text)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, (order - 2.5) * 112, 0, 94)
		b.Size = UDim2.fromOffset(106, 38)
		b.TextSize = 14
		b.BackgroundTransparency = 0.25
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		end
		b.Activated:Connect(function()
			act(b)
		end)
	end
	button("시점 (V)", 1, function()
		outside = not outside
	end)
	button("앞 보기 (C)", 2, function()
		look = Vector2.zero
	end)
	button(if steady then "흔들림 끔" else "흔들림 켬", 3, function(b)
		steady = not steady
		b.Text = if steady then "흔들림 끔" else "흔들림 켬"
	end)
	button("내리기", 4, function()
		local character = Players.LocalPlayer.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			hum.Sit = false
		end
	end)
	buildSounds(gui)
end

local function buildAir()
	local p = make("Part", workspace, {
		Name = "CoasterAir",
		Size = V(34, 22, 1),
		Transparency = 1,
		Anchored = true,
		CanCollide = false,
		CanTouch = false,
		CanQuery = false,
	})
	streakPart = p
	streaks = make("ParticleEmitter", p, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(235, 246, 255)),
		LightInfluence = 0.4,
		LightEmission = 0.35,
		LockedToPart = true,
		EmissionDirection = Enum.NormalId.Back,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = NumberSequence.new(0.16),
		Squash = NumberSequence.new(2.6),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.55),
			NumberSequenceKeypoint.new(1, 0.85),
		}),
		Lifetime = NumberRange.new(0.32),
		Speed = NumberRange.new(120),
		SpreadAngle = Vector2.zero,
		Rate = 0,
	})
	blur = make("BlurEffect", Lighting, { Name = "CoasterBlur", Size = 0 })
	tone = make("ColorCorrectionEffect", Lighting, { Name = "CoasterTone" })
end

local function hideHead(hide: boolean)
	local character = Players.LocalPlayer.Character
	if not character then
		return
	end
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Head" or d.Parent:IsA("Accessory")) then
			d.LocalTransparencyModifier = if hide then 1 else 0
		end
	end
end

local stick = Vector2.zero

local function turning(): boolean
	return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

local function turn(x: number, y: number)
	-- 좌우는 한 바퀴, 위아래는 거의 수직까지
	look = Vector2.new(
		(look.X + x + math.pi) % (2 * math.pi) - math.pi,
		math.clamp(look.Y + y, -1.35, 1.35)
	)
end

local function begin()
	on = true
	local cam = workspace.CurrentCamera
	local player = Players.LocalPlayer
	keep = {
		fov = cam.FieldOfView,
		min = player.CameraMinZoomDistance,
		max = player.CameraMaxZoomDistance,
		camera = cam.CameraType,
	}
	look, aim, sway = Vector2.zero, Vector2.zero, Vector3.zero
	punch, oldSpeed, lens = 0, 0, 74
	frame = CFrame.identity
	buildScreen()
	buildAir()
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		-- 실수로 뛰어내리지 않게 한다. 내리기는 버튼으로
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
	table.insert(
		links,
		UserInputService.InputChanged:Connect(function(input, used)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseWheel and not used then
				zoom = math.clamp(zoom - input.Position.Z * 1.5, 5, 30)
			elseif
				(kind == Enum.UserInputType.MouseMovement and turning())
				or (kind == Enum.UserInputType.Touch and not used)
			then
				turn(-input.Delta.X * 0.006, -input.Delta.Y * 0.005)
			elseif
				kind == Enum.UserInputType.Gamepad1
				and input.KeyCode == Enum.KeyCode.Thumbstick2
			then
				stick = Vector2.new(input.Position.X, input.Position.Y)
			end
		end)
	)
	table.insert(
		links,
		UserInputService.InputBegan:Connect(function(input, used)
			if used then
				return
			end
			if input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.ButtonY then
				outside = not outside
			elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.ButtonR3 then
				look = Vector2.zero
			end
		end)
	)
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 20, function(dt)
		Ride.draw(math.min(dt, 0.1))
	end)
end

function Ride.stop()
	if not on then
		return
	end
	on = false
	state = nil
	RunService:UnbindFromRenderStep(STEP)
	for _, c in links do
		c:Disconnect()
	end
	table.clear(links)
	for _, x in cleanup do
		x:Destroy()
	end
	table.clear(cleanup)
	table.clear(sounds)
	hideHead(false)
	stick = Vector2.zero
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	local cam = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		cam.CameraSubject = hum
	end
	if keep then
		cam.FieldOfView = keep.fov
	end
	cam.CameraType = Enum.CameraType.Custom
end

function Ride.follow(next: State)
	state = next
	if not on then
		oldS = next.s
		begin()
	end
end

local function level(name: string, target: number, dt: number)
	local s = sounds[name]
	if s then
		s.Volume += (target - s.Volume) * math.min(1, dt * 7)
	end
end

local function noise(seed: number, t: number): number
	return math.noise(t, seed, seed * 0.37)
end

function Ride.draw(dt: number)
	local st = state
	if not st or dt <= 0 then
		return
	end
	local v = st.speed
	local pace = math.clamp(v / 38, 0, 1)
	local here = st.s - (st.car - 1) * Track.CAR_PITCH
	local at = Track.at(here)

	-- 몸에 걸리는 힘(m/s2), 차 기준 좌표
	local span = 3
	local bend = (Track.at(here + span).LookVector - Track.at(here - span).LookVector) / (2 * span)
	local push = bend * v * v + at.LookVector * ((v - oldSpeed) / dt) + V(0, 9.81, 0)
	oldSpeed = v
	local feel = at:VectorToObjectSpace(push)
	shownG += (feel.Y / 9.81 - shownG) * math.min(1, dt * 6)

	-- 머리는 힘 반대쪽으로 조금 밀린다. 프레임이 떨어져도 넘치지 않는 지수 완화만 쓴다
	local want = V(
		math.clamp(-feel.X * 0.004, -0.09, 0.09),
		math.clamp((9.81 - feel.Y) * 0.0025, -0.08, 0.06),
		math.clamp(-feel.Z * 0.004, -0.05, 0.08)
	)
	local calm = if steady or GuiService.ReducedMotionEnabled then 0 else 1
	sway = sway:Lerp(want * calm, 1 - math.exp(-dt * 6))

	-- 떨림: 빠를수록 잘게
	local t = os.clock()
	local rough = calm * (0.06 + 0.5 * pace * pace) * (if st.here then 0 else 1)
	local jitter = V(noise(1, t * 17), noise(2, t * 19), 0) * 0.022 * rough
	local wobble =
		CFrame.Angles(noise(4, t * 11) * 0.006 * rough, 0, noise(6, t * 9) * 0.01 * rough)

	-- 지나온 구간의 신호
	for _, c in cues do
		if oldS < c.s and here >= c.s and here - oldS < 30 then
			local s = sounds[c.sound]
			if s then
				s.Volume = c.volume
				s.PlaybackSpeed = 0.94 + math.random() * 0.12
				s:Play()
			end
			punch = math.max(punch, c.punch)
		end
	end
	oldS = here
	punch *= math.exp(-dt * 1.7)

	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	-- 차가 도는 방향을 살짝 늦게 따라가 화면이 튀지 않게 한다
	local face = Track.at(here + 2 + v * 0.12).Rotation
	frame = if frame == CFrame.identity
		then face
		else frame:Lerp(face, 1 - math.exp(-dt * 14)).Rotation
	if stick.Magnitude > 0.15 then
		turn(-stick.X * dt * 2.6, stick.Y * dt * 2)
	end
	-- 내가 돌린 시선은 차를 기준으로 그대로 머문다
	local gap = Vector2.new((look.X - aim.X + math.pi) % (2 * math.pi) - math.pi, look.Y - aim.Y)
	aim += gap * (1 - math.exp(-dt * 22))
	local head = CFrame.Angles(0, aim.X, 0) * CFrame.Angles(aim.Y, 0, 0)
	local view: CFrame
	if outside then
		local pivot = (at * CFrame.new(0, 1.4 * SPM, 0)).Position
		view = CFrame.new(pivot) * frame * head * CFrame.new(0, 0.12 * zoom * SPM, zoom * SPM)
	else
		local eye = (at * CFrame.new(st.seatRest.Position + V(0, EYE, -0.06) * SPM)).Position
		view = CFrame.new(eye) * frame * CFrame.new((sway + jitter) * SPM) * head * wobble
	end
	cam.CFrame = view
	cam.Focus = at
	UserInputService.MouseBehavior = if UserInputService:IsMouseButtonPressed(
			Enum.UserInputType.MouseButton2
		)
		then Enum.MouseBehavior.LockCurrentPosition
		else Enum.MouseBehavior.Default
	hideHead(not outside)

	-- 원근감: 빠를수록 넓은 시야, 발사 때 한 번 더
	local dive = math.clamp(-at.LookVector.Y, 0, 1)
	local target = 72
		+ (if calm == 0 then 0.4 else 1) * (24 * pace ^ 1.3 + 5 * dive * pace + punch * 0.7)
	lens += (target - lens) * math.min(1, dt * 5)
	cam.FieldOfView = math.clamp(lens, 60, 116)

	if streakPart and streaks then
		streakPart.CFrame = view * CFrame.new(0, 0, -30)
		streaks.Rate = if v > 12 and not outside then 20 + 130 * pace * (0.3 + 0.7 * calm) else 0
		streaks.Speed = NumberRange.new(50 + v * 4)
	end
	if blur then
		blur.Size = calm * math.clamp((pace - 0.7) * 4 + punch * 0.15, 0, 3)
	end
	if tone then
		tone.Contrast = 0.1 * pace
		tone.Saturation = 0.12 * pace - math.clamp((shownG - 3.5) * 0.12, 0, 0.3)
	end
	if vignette then
		for _, f in vignette:GetChildren() do
			if f:IsA("Frame") then
				f.BackgroundTransparency = 1 - 0.45 * pace * (0.4 + 0.6 * calm)
			end
		end
	end

	-- 소리는 속도를 따라 커지고 높아진다
	local lifting = not st.here and here > Track.mark("lift") and here < Track.mark("crest")
	level("coasterRail", if st.here then 0 else 0.1 + 0.85 * pace, dt)
	level("coasterWind", if st.here then 0 else 1.1 * pace ^ 1.6, dt)
	level("coasterRumble", if st.here then 0 else 0.12 + 0.5 * pace, dt)
	level("coasterChain", if lifting then 0.75 else 0, dt)
	if sounds.coasterRail then
		sounds.coasterRail.PlaybackSpeed = 0.62 + v / 46
		sounds.coasterWind.PlaybackSpeed = 0.72 + v / 60
		sounds.coasterRumble.PlaybackSpeed = 0.7 + v / 70
	end

	if speedText and lineText then
		speedText.Text = if st.here
			then string.format("%d초 뒤 출발", math.max(0, math.ceil(st.clock)))
			else string.format("%d km/h", math.floor(v * 3.6 + 0.5))
		lineText.Text = if st.here
			then "마우스 오른쪽 버튼을 누르고 끌면 마음대로 둘러봅니다"
			else string.format("높이 %d m   ·   %.1f G", at.Position.Y / SPM, shownG)
	end
end

return Ride
