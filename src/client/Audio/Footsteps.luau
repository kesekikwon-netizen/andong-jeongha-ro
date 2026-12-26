--!strict
-- 표면 재질별 발소리 컨트롤러 (Audio API 전용).
--
-- - Locomotion/Tuning 의 실측 보폭(StrideWalk / StrideRun)에 동기화해 발소리 재생.
-- - AudioPlayer → AudioEqualizer(표면별 음색 보정) → AudioEmitter 배선, 모든 Wire·연결 정리 경로 보유.
-- - 리스폰 시 이전 캐릭터 연결·인스턴스를 즉시 해제하고 새 캐릭터에 안전하게 재부착한다.
-- - Roblox 기본 캐릭터 HumanoidRootPart.Running 레거시 Sound 는 음소거해 이중 발소리를 막는다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Catalog = require(ReplicatedStorage.Shared.Audio.Catalog)
local SoundGraph = require(ReplicatedStorage.Shared.Audio.SoundGraph)
local Bounds = require(ReplicatedStorage.Shared.Locomotion.Bounds)
local Tuning = require(ReplicatedStorage.Shared.Locomotion.Tuning)

local Footsteps = {}

local started = false
local connections: { RBXScriptConnection } = {}
local charConnections: { RBXScriptConnection } = {}
local stepPlayer: AudioPlayer? = nil
local stepEq: AudioEqualizer? = nil
local stepEmitter: AudioEmitter? = nil
local stepWireA: Wire? = nil
local stepWireB: Wire? = nil
local stepCount = 0
local stopToken = 0
local distAcc = 0
local lastPos: Vector3? = nil

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function clearRig()
	stopToken += 1
	for _, c in charConnections do
		c:Disconnect()
	end
	table.clear(charConnections)
	if stepWireA then
		stepWireA:Destroy()
		stepWireA = nil
	end
	if stepWireB then
		stepWireB:Destroy()
		stepWireB = nil
	end
	if stepPlayer then
		stepPlayer:Destroy()
		stepPlayer = nil
	end
	if stepEq then
		stepEq:Destroy()
		stepEq = nil
	end
	if stepEmitter then
		stepEmitter:Destroy()
		stepEmitter = nil
	end
	lastPos = nil
	distAcc = 0
end

local function muteLegacyRunning(char: Model)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	for _, child in root:GetChildren() do
		if child:IsA("Sound") and child.Name == "Running" then
			child.Volume = 0
		end
	end
	table.insert(
		charConnections,
		root.ChildAdded:Connect(function(child: Instance)
			if child:IsA("Sound") and child.Name == "Running" then
				child.Volume = 0
			end
		end)
	)
end

local function attachRig(char: Model)
	clearRig()
	local root = char:WaitForChild("HumanoidRootPart", 8)
	if not started or not char.Parent or not root or not root:IsA("BasePart") then
		return
	end
	muteLegacyRunning(char)

	local emitter = Instance.new("AudioEmitter")
	emitter.Name = "RoFootstepEmitter"
	SoundGraph.configureEmitterRange(emitter, 4, 48)
	emitter.Parent = root

	local eq = Instance.new("AudioEqualizer")
	eq.Name = "RoFootstepEQ"
	eq.LowGain = 0
	eq.MidGain = 0
	eq.HighGain = 0
	eq.Parent = root

	local player = Instance.new("AudioPlayer")
	player.Name = "RoFootstepPlayer"
	player.Asset = Catalog.SOURCES.stepPavingA.id
	player.Looping = false
	player.AutoLoad = true
	player.Volume = 0.22
	player.Parent = root

	stepWireA = SoundGraph.wire(player, eq, root)
	stepWireB = SoundGraph.wire(eq, emitter, root)
	stepPlayer = player
	stepEq = eq
	stepEmitter = emitter
end

local function sampleSurface(char: Model, rootPos: Vector3): Catalog.SurfaceKind
	rayParams.FilterDescendantsInstances = { char }
	local down = workspace:Raycast(rootPos, Vector3.new(0, -6.5, 0), rayParams)
	local up = workspace:Raycast(rootPos + Vector3.new(0, 2, 0), Vector3.new(0, 40, 0), rayParams)
	local indoor = Bounds.verdict(rootPos, if up then up.Distance else nil).indoor
	if down then
		return Catalog.classifySurface(down.Material, indoor)
	end
	return if indoor then "wood" else "paving"
end

local function playStep(surface: Catalog.SurfaceKind, running: boolean)
	local p = stepPlayer
	if not p or not p.Parent then
		return
	end
	stepCount += 1
	stopToken += 1
	local myToken = stopToken

	local keys = Catalog.SURFACE_STEPS[surface] or Catalog.SURFACE_STEPS.paving
	local key = keys[(stepCount - 1) % #keys + 1]
	local entry = Catalog.SOURCES[key] or Catalog.SOURCES.stepFallback

	if p.Asset ~= entry.id then
		p.Asset = entry.id
	end
	if stepEq then
		stepEq.LowGain = entry.eqLowDb or 0
		stepEq.MidGain = entry.eqMidDb or 0
		stepEq.HighGain = entry.eqHighDb or 0
	end

	local basePitch = entry.playbackPitch or 1.0
	local pitchJitter = 0.94 + ((stepCount * 37) % 13) * 0.01
	p.PlaybackSpeed = basePitch * (if running then pitchJitter * 1.07 else pitchJitter)
	p.Volume = entry.baseVolume * (if running then 1.22 else 0.92)

	-- 긴 소스에서 발소리 구간만 짧게 추출 재생
	local startOffset = if entry.durationSec > 10 then (stepCount * 1.7) % 8 else 0
	pcall(function()
		p.TimePosition = startOffset
		p:Play()
	end)

	local win = entry.clipWindowSec
	if win and win > 0 then
		task.delay(win, function()
			if stopToken == myToken and p.Parent then
				pcall(function()
					p:Stop()
				end)
			end
		end)
	end
end

function Footsteps.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true

	local lp = Players.LocalPlayer
	if not lp then
		return
	end

	table.insert(
		connections,
		lp.CharacterAdded:Connect(function(char: Model)
			task.spawn(attachRig, char)
		end)
	)
	table.insert(
		connections,
		lp.CharacterRemoving:Connect(function()
			clearRig()
		end)
	)
	if lp.Character then
		task.spawn(attachRig, lp.Character)
	end

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function()
			local char = lp.Character
			if not char then
				lastPos = nil
				return
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")
			if not hum or not root or not root:IsA("BasePart") then
				lastPos = nil
				return
			end

			local pos = root.Position
			if not lastPos then
				lastPos = pos
				return
			end
			local prev = lastPos :: Vector3
			lastPos = pos

			local state = hum:GetState()
			local grounded = state == Enum.HumanoidStateType.Running
				or state == Enum.HumanoidStateType.Landed
			if not grounded or hum.FloorMaterial == Enum.Material.Air then
				distAcc = 0
				return
			end

			local horiz = Vector3.new(pos.X - prev.X, 0, pos.Z - prev.Z).Magnitude
			if horiz < 0.01 or horiz > 12 then
				return
			end
			distAcc += horiz

			local running = hum.WalkSpeed > (Tuning.WALK + Tuning.RUN) * 0.5
			local strideAttr = hum:GetAttribute(if running then "StrideRun" else "StrideWalk")
			local stride = if type(strideAttr) == "number" and strideAttr > 0.5
				then strideAttr :: number
				elseif running then Tuning.STRIDE_RUN
				else Tuning.STRIDE

			if distAcc >= stride then
				distAcc -= stride
				playStep(sampleSurface(char, pos), running)
			end
		end)
	)
end

function Footsteps.stop()
	if not started then
		return
	end
	started = false
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	clearRig()
end

return Footsteps
