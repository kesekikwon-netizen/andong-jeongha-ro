--!strict
-- 운전 조작(운전석에 앉은 사람의 클라이언트에서만 돈다).
-- W/S 또는 화면 스틱 = 가속·제동·후진, A/D = 조향, Shift = 손브레이크, H = 경적, F 또는 Space = 내리기.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local DayCycle = require(ReplicatedStorage.Shared.DayCycle)
local HornSignal = require(ReplicatedStorage.Shared.Drive.HornSignal)
local Tuning = require(ReplicatedStorage.Shared.Drive.Tuning)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local DriveClient = {}

local SPM = Config.StudsPerMeter
local player = Players.LocalPlayer

-- 크리에이터 스토어 무료 음원(2026-12-26 확인). 경적·미끄럼·문은 Pro Sound Effects.
local SOUNDS = {
	engine = "rbxassetid://100103543982989",
	horn = "rbxassetid://9113019260",
	skid = "rbxassetid://9120399077",
	door = "rbxassetid://9113204879",
}

-- 운전 카메라: 차 뒤 위에서 따라간다. 마우스 오른쪽 단추(또는 터치)로 끌면 둘러보고, 달리면 다시 뒤로 온다.
local CAM_BIND = "RoDriveCamera"

local function startCamera(cam: Camera, chassis: BasePart, car: Instance): () -> ()
	local before = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local look = chassis.CFrame.LookVector
	local heading = math.atan2(-look.X, -look.Z)
	local orbit, tilt = 0, 0
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { car, player.Character :: any }

	local moved = UserInputService.InputChanged:Connect(function(input, processed)
		local touch = input.UserInputType == Enum.UserInputType.Touch
		local mouse = input.UserInputType == Enum.UserInputType.MouseMovement
			and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if processed or not (touch or mouse) then
			return
		end
		orbit -= input.Delta.X * 0.006
		tilt = math.clamp(tilt + input.Delta.Y * 0.004, -0.2, 0.9)
	end)

	RunService:BindToRenderStep(CAM_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cf = chassis.CFrame
		local held = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		UserInputService.MouseBehavior = if held
			then Enum.MouseBehavior.LockCurrentPosition
			else Enum.MouseBehavior.Default
		local speed = chassis.AssemblyLinearVelocity:Dot(cf.LookVector) / SPM
		local target = math.atan2(-cf.LookVector.X, -cf.LookVector.Z)
		local diff = (target - heading + math.pi) % (2 * math.pi) - math.pi
		heading += diff * (1 - math.exp(-4.5 * dt))
		if not held and math.abs(speed) > 1.5 then
			local back = math.exp(-1.8 * dt)
			orbit *= back
			tilt *= back
		end
		local focus = cf.Position + Vector3.new(0, 1.1 * SPM, 0)
		local dist = (5.6 + math.clamp(speed, 0, 20) * 0.07) * SPM
		local rot = CFrame.Angles(0, heading + orbit, 0) * CFrame.Angles(-0.2 - tilt, 0, 0)
		local offset = rot:VectorToWorldSpace(Vector3.new(0, 0, dist))
		local hit = workspace:Raycast(focus, offset, ray)
		if hit then
			offset = offset.Unit * math.max(4, hit.Distance - 1.2)
		end
		cam.CFrame = CFrame.lookAt(focus + offset, focus)
		cam.Focus = CFrame.new(focus)
	end)

	return function()
		RunService:UnbindFromRenderStep(CAM_BIND)
		moved:Disconnect()
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		cam.CameraType = before
	end
end

local activeCar: Model? = nil
local activeChassis: BasePart? = nil
local activeHorn: Sound? = nil
local driveHornRemote: RemoteEvent? = nil
local lastHonkAt = -1e9
local honkCount = 0
local hornFlashToken = 0

local speedGui: ScreenGui? = nil
local kindText: TextLabel? = nil
local speedText: TextLabel? = nil
local hornButton: TextButton? = nil

local HORN_IDLE_BG = Color3.fromRGB(36, 44, 58)
local HORN_FLASH_BG = Color3.fromRGB(238, 174, 42)
local HORN_IDLE_TEXT = Color3.fromRGB(234, 238, 244)
local HORN_FLASH_TEXT = Color3.fromRGB(24, 26, 30)

local function ensureHud(): (ScreenGui, TextLabel, TextLabel, TextButton)
	if speedGui and kindText and speedText and hornButton then
		return speedGui, kindText, speedText, hornButton
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "DriveHud"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local card = Theme.glassCard(gui)
	card.Name = "Speed"
	card.AnchorPoint = Vector2.new(1, 1)
	card.Position = UDim2.new(1, -20, 1, -84)
	card.Size = UDim2.fromOffset(204, 122)

	local kindLbl = Instance.new("TextLabel")
	kindLbl.Name = "Kind"
	kindLbl.BackgroundTransparency = 1
	kindLbl.Size = UDim2.new(1, 0, 0, 18)
	kindLbl.Position = UDim2.fromOffset(0, 4)
	kindLbl.FontFace = Theme.FONT
	kindLbl.TextSize = 12
	kindLbl.TextColor3 = Color3.fromRGB(190, 204, 222)
	kindLbl.Text = "자동차"
	kindLbl.Parent = card

	local num = Instance.new("TextLabel")
	num.Name = "Num"
	num.BackgroundTransparency = 1
	num.Size = UDim2.new(1, 0, 0, 48)
	num.Position = UDim2.fromOffset(0, 18)
	num.FontFace = Theme.FONT
	num.TextSize = 44
	num.TextColor3 = Color3.fromRGB(255, 255, 255)
	num.Text = "0"
	num.Parent = card

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.BackgroundTransparency = 1
	hint.Size = UDim2.new(1, 0, 0, 18)
	hint.Position = UDim2.fromOffset(0, 66)
	hint.FontFace = Theme.FONT
	hint.TextSize = 12
	hint.TextColor3 = Color3.fromRGB(214, 218, 224)
	hint.Text = "km/h · F 내리기"
	hint.Parent = card

	local btn = Instance.new("TextButton")
	btn.Name = "HornButton"
	btn.AutoButtonColor = false
	btn.Size = UDim2.new(1, -24, 0, 26)
	btn.Position = UDim2.fromOffset(12, 88)
	btn.BackgroundColor3 = HORN_IDLE_BG
	btn.BackgroundTransparency = 0.15
	btn.FontFace = Theme.FONT
	btn.TextSize = 13
	btn.TextColor3 = HORN_IDLE_TEXT
	btn.Text = "H 경적"
	btn.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn
	btn.Activated:Connect(function()
		DriveClient.honk()
	end)

	gui.Parent = player:WaitForChild("PlayerGui")
	speedGui, kindText, speedText, hornButton = gui, kindLbl, num, btn
	return gui, kindLbl, num, btn
end

local function flashHornHud()
	local btn = hornButton
	if not btn then
		return
	end
	hornFlashToken += 1
	local token = hornFlashToken
	btn.BackgroundColor3 = HORN_FLASH_BG
	btn.TextColor3 = HORN_FLASH_TEXT
	btn.Text = "H 경적 ♪"
	task.delay(0.45, function()
		if hornFlashToken == token and btn.Parent then
			btn.BackgroundColor3 = HORN_IDLE_BG
			btn.TextColor3 = HORN_IDLE_TEXT
			btn.Text = "H 경적"
		end
	end)
end

local function approach(v: number, target: number, step: number): number
	return if v < target then math.min(target, v + step) else math.max(target, v - step)
end

local function setLights(chassis: BasePart, name: string, on: boolean)
	for _, a in chassis:GetChildren() do
		if a.Name == name then
			local light = a:FindFirstChildOfClass("SpotLight")
			if light then
				light.Enabled = on
			end
		end
	end
end

local function sound(
	parent: Instance,
	name: string,
	id: string,
	volume: number,
	looped: boolean
): Sound
	local found = parent:FindFirstChild(name)
	if found and found:IsA("Sound") then
		return found
	end
	local snd = Instance.new("Sound")
	snd.Name = name
	snd.SoundId = id
	snd.Volume = volume
	snd.Looped = looped
	snd.RollOffMaxDistance = 220
	snd.Parent = parent
	return snd
end

-- 진행 방향 바로 앞에 낮은 턱(연석·차막이, 0.25m 이하)만 있으면 참: 살짝 들어 올려 넘는다.
local function climbs(chassis: BasePart, dir: Vector3, ray: RaycastParams): boolean
	local floor = chassis.Position.Y - chassis.Size.Y / 2 - 0.28 * SPM
	local reach = dir * (0.62 * SPM)
	for _, z in { chassis.Size.Z * 0.32 + 0.36 * SPM, -chassis.Size.Z * 0.32 + 0.36 * SPM } do
		for _, sx in { -0.36, 0.36 } do
			local side = chassis.CFrame.RightVector * (chassis.Size.X * sx)
			local at = Vector3.new(chassis.Position.X, floor, chassis.Position.Z)
				+ side
				+ dir * (z - 0.4 * SPM)
			local low = workspace:Raycast(at + Vector3.yAxis * (0.07 * SPM), reach, ray)
			if low and low.Instance.CanCollide then
				return workspace:Raycast(at + Vector3.yAxis * (0.27 * SPM), reach * 1.2, ray) == nil
			end
		end
	end
	return false
end

-- 경적(H 키, HUD 단추, Play 모드 검증 훅 공용). 운전석에 앉아 있을 때만 울린다.
function DriveClient.honk(): boolean
	local chassis = activeChassis
	local hornSound = activeHorn
	local car = activeCar
	if not chassis or not hornSound or not car or not chassis.Parent then
		return false
	end
	local now = os.clock()
	if now - lastHonkAt < HornSignal.COOLDOWN_SEC then
		return false
	end
	lastHonkAt = now
	honkCount += 1

	hornSound.TimePosition = 0
	hornSound:Play()
	car:SetAttribute("LocalHornCount", honkCount)
	car:SetAttribute("LocalHornAt", now)
	flashHornHud()
	HornSignal.emitClientHorn(chassis.Position, car)
	if driveHornRemote then
		driveHornRemote:FireServer()
	end
	return true
end

function DriveClient.state(): {
	driving: boolean,
	carType: string?,
	honkCount: number,
	hornSoundId: string,
	hornLoaded: boolean,
	hornTimeLength: number,
}
	local kindAttr = if activeCar then activeCar:GetAttribute("carType") else nil
	return {
		driving = activeCar ~= nil,
		carType = if type(kindAttr) == "string" then kindAttr else nil,
		honkCount = honkCount,
		hornSoundId = SOUNDS.horn,
		hornLoaded = activeHorn ~= nil and activeHorn.IsLoaded,
		hornTimeLength = if activeHorn then activeHorn.TimeLength else 0,
	}
end

-- 앉은 동안 매 프레임 차체 속도를 정한다. 앉아 있지 않게 되면 끝난다.
local function drive(seat: VehicleSeat, hum: Humanoid)
	local car = seat.Parent
	local chassis = car and car:FindFirstChild("Chassis")
	if not car or not car:IsA("Model") or not chassis or not chassis:IsA("BasePart") then
		return
	end
	local carKindAttr = car:GetAttribute("carType")
	local carKind = if type(carKindAttr) == "string" then carKindAttr else nil
	local driveSpec = Tuning.forKind(carKind)

	local gui, kindLbl, num = ensureHud()
	kindLbl.Text = Tuning.labelFor(carKind)
	gui.Enabled = true
	local cam = workspace.CurrentCamera
	local fov0 = if cam then cam.FieldOfView else Tuning.FOV_BASE
	local steer = 0
	local lampsOn = false
	local engine = sound(chassis, "Engine", SOUNDS.engine, 0.35, true)
	local skid = sound(chassis, "Skid", SOUNDS.skid, 0, true)
	local hornSound = sound(chassis, "Horn", SOUNDS.horn, 0.85, false)
	hornSound.RollOffMode = Enum.RollOffMode.InverseTapered
	hornSound.RollOffMinDistance = 12
	hornSound.RollOffMaxDistance = 260
	activeCar = car
	activeChassis = chassis
	activeHorn = hornSound

	sound(chassis, "Door", SOUNDS.door, 0.6, false):Play()
	engine:Play()
	skid:Play()
	ProximityPromptService.Enabled = false -- 운전 중에는 옆 차·가게 단추를 띄우지 않는다

	local curbRay = RaycastParams.new()
	curbRay.FilterType = Enum.RaycastFilterType.Exclude
	curbRay.FilterDescendantsInstances = { car, player.Character :: any }
	curbRay.RespectCanCollide = true
	local stopCamera = if cam then startCamera(cam, chassis, car) else nil

	while hum.SeatPart == seat and seat.Parent do
		local dt = math.min(RunService.PreSimulation:Wait(), 1 / 20)
		local cf = chassis.CFrame
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		if look.Magnitude < 0.2 then
			continue -- 뒤집힌 순간에는 힘을 주지 않는다
		end
		look = look.Unit
		local right = Vector3.new(-look.Z, 0, look.X)
		local vel = chassis.AssemblyLinearVelocity / SPM
		local fwd, side = vel:Dot(look), vel:Dot(right)
		local throttle, turn = seat.ThrottleFloat, seat.SteerFloat
		local handbrake = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)

		local braking = false
		if handbrake then
			fwd = approach(fwd, 0, driveSpec.brake * 0.7 * dt)
			braking = true
		elseif math.abs(throttle) > 0.05 then
			if fwd * throttle < -0.3 then
				fwd = approach(fwd, 0, driveSpec.brake * dt)
				braking = true
			else
				local top = if throttle > 0 then driveSpec.maxForward else -driveSpec.maxReverse
				local fade = 1 - 0.7 * math.clamp(math.abs(fwd / top), 0, 1)
				fwd = approach(fwd, top * math.abs(throttle), driveSpec.accel * fade * dt)
			end
		else
			fwd = approach(fwd, 0, driveSpec.coast * dt)
		end

		local fast = math.clamp(math.abs(fwd) / driveSpec.maxForward, 0, 1)
		local maxSteer = driveSpec.steerSlow
			+ (driveSpec.steerFast - driveSpec.steerSlow) * math.sqrt(fast)
		steer = approach(steer, turn, driveSpec.steerRate * dt)
		local yaw = -fwd * math.tan(steer * maxSteer) / driveSpec.wheelbase
		if handbrake then
			yaw *= 1.5
		end
		local grip = if handbrake then driveSpec.handbrakeGrip else driveSpec.grip
		side *= math.exp(-grip * dt)

		local flatVel = (look * fwd + right * side) * SPM
		local lift = chassis.AssemblyLinearVelocity.Y
		if math.abs(throttle) > 0.05 and climbs(chassis, look * math.sign(throttle), curbRay) then
			lift = math.max(lift, 1.6 * SPM)
			local push = math.max(math.abs(fwd), 1.4) * math.sign(throttle)
			flatVel = (look * push + right * side) * SPM
		end
		chassis.AssemblyLinearVelocity = Vector3.new(flatVel.X, lift, flatVel.Z)
		-- 앞뒤·좌우 기울기는 서서히 되돌려 세운다
		local tilt = cf.UpVector:Cross(Vector3.yAxis) * 6
		chassis.AssemblyAngularVelocity = Vector3.new(tilt.X, yaw, tilt.Z)

		-- 네 단 변속을 흉내 낸 회전수로 엔진 소리 높이를 정한다
		local gear = math.abs(fwd) % 6 / 6
		engine.PlaybackSpeed = 0.75 + 0.55 * gear + 0.35 * fast + (if throttle > 0 then 0.1 else 0)
		engine.Volume = 0.25 + 0.3 * math.max(fast, math.abs(throttle) * 0.6)
		skid.Volume = math.clamp((math.abs(side) - 1.2) * 0.12, 0, 0.45)

		num.Text = tostring(math.floor(math.abs(fwd) * 3.6 + 0.5))
		if cam then
			local goal = fov0 + (Tuning.FOV_FAST - Tuning.FOV_BASE) * fast
			cam.FieldOfView += (goal - cam.FieldOfView) * math.min(1, dt * 4)
		end
		setLights(chassis, "BrakeGlow", braking)
		local night = DayCycle.nightFactor(DayCycle.resolveClock(workspace:GetServerTimeNow()))
			> 0.35
		if night ~= lampsOn then
			lampsOn = night
			setLights(chassis, "HeadBeam", night)
		end
	end

	ProximityPromptService.Enabled = true
	if stopCamera then
		stopCamera()
	end
	engine:Stop()
	skid:Stop()
	if activeCar == car then
		activeCar = nil
		activeChassis = nil
		activeHorn = nil
	end
	sound(chassis, "Door", SOUNDS.door, 0.6, false):Play()
	gui.Enabled = false
	setLights(chassis, "HeadBeam", false)
	setLights(chassis, "BrakeGlow", false)
	if cam then
		cam.FieldOfView = fov0
	end
end

local function watch(character: Model)
	local hum = character:WaitForChild("Humanoid", 10)
	if not hum or not hum:IsA("Humanoid") then
		return
	end
	local function onSeat()
		local seat = hum.SeatPart
		if seat and seat:IsA("VehicleSeat") and seat.Name == "DriverSeat" then
			drive(seat, hum)
		end
	end
	hum:GetPropertyChangedSignal("SeatPart"):Connect(onSeat)
	onSeat()
end

local function bindHornRemoteAsync()
	task.spawn(function()
		local remotes = ReplicatedStorage:WaitForChild(Config.RemoteFolderName, 30)
		if not remotes then
			return
		end
		local remote = remotes:WaitForChild(HornSignal.REMOTE_NAME, 30)
		if not remote or not remote:IsA("RemoteEvent") then
			return
		end
		driveHornRemote = remote
		remote.OnClientEvent:Connect(
			function(otherCar: unknown, posStuds: unknown, senderUserId: unknown)
				if senderUserId == player.UserId then
					return
				end
				if typeof(posStuds) ~= "Vector3" then
					return
				end
				local carModel = if typeof(otherCar) == "Instance" and otherCar:IsA("Model")
					then otherCar :: Model
					else nil
				if carModel then
					local otherChassis = carModel:FindFirstChild("Chassis")
					if otherChassis and otherChassis:IsA("BasePart") then
						local otherHorn = sound(otherChassis, "Horn", SOUNDS.horn, 0.85, false)
						otherHorn.RollOffMode = Enum.RollOffMode.InverseTapered
						otherHorn.RollOffMinDistance = 12
						otherHorn.RollOffMaxDistance = 260
						otherHorn.TimePosition = 0
						otherHorn:Play()
					end
				end
				HornSignal.emitClientHorn(posStuds :: Vector3, carModel)
			end
		)
	end)
end

function DriveClient.start()
	-- 첫 경적·엔진 재생 시 다운로드 지연을 막기 위해 비동기 프리로드
	task.spawn(function()
		-- 주소 글자만 넘기면 그림으로 읽혀 경고가 나므로 Sound 로 넘긴다
		local list = {}
		for _, id in SOUNDS do
			local s = Instance.new("Sound")
			s.SoundId = id
			table.insert(list, s)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, list)
	end)
	bindHornRemoteAsync()

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		if input.KeyCode == Enum.KeyCode.H then
			if activeChassis then
				DriveClient.honk()
			end
			return
		end
		if input.KeyCode ~= Enum.KeyCode.F then
			return
		end
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		if hum and seat and seat.Name == "DriverSeat" then
			hum.Sit = false
		end
	end)

	-- Studio Play 모드 자동 검증 훅(RoTestHonk 속성 변경 시 운전석에서 경적 발동)
	workspace:GetAttributeChangedSignal(HornSignal.ATTR_TEST_HONK):Connect(function()
		if workspace:GetAttribute(HornSignal.ATTR_TEST_HONK) ~= nil and activeChassis then
			DriveClient.honk()
		end
	end)

	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return DriveClient
