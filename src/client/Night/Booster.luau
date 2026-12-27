--!strict
-- 밤의 특수 능력: 스페이스바로 이중·삼중 점프, 시프트로 돌진 부스터(세 칸, 좀비를 띄우면 다시 찬다).

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tuning = require(ReplicatedStorage.Shared.Locomotion.Tuning)
local Sounds = require(script.Parent.Sounds)

local Booster = {}

local JUMPS = { 52, 72, 92 } -- 첫·둘째·셋째 점프의 솟는 속도(studs/s)
local NIGHT_RUN = 42
local DASH_SPEED = 110
local DASH_TIME = 0.32
local REFILL = 4.5 -- 부스터 한 칸이 저절로 차는 시간(초)
Booster.MAX = 3

local player = Players.LocalPlayer
local active = false
local used = 0
local charge = Booster.MAX
local lastJump = 0
local dashing = false
local onCharge: ((number) -> ())? = nil

local function parts(): (Humanoid?, BasePart?)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and root:IsA("BasePart") and hum.Health > 0 then
		return hum, root
	end
	return nil, nil
end

local function ring(root: BasePart, color: Color3)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.35
	p.Size = Vector3.new(0.2, 3, 3)
	p.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0))
		* CFrame.Angles(0, 0, math.rad(90))
	p.Parent = workspace
	game:GetService("TweenService")
		:Create(p, TweenInfo.new(0.45), { Size = Vector3.new(0.1, 11, 11), Transparency = 1 })
		:Play()
	Debris:AddItem(p, 0.5)
end

local function grounded(hum: Humanoid): boolean
	return hum.FloorMaterial ~= Enum.Material.Air
end

-- 공중에서 다시 누르면 둘째·셋째 점프
function Booster.jump()
	if not active then
		return
	end
	local hum, root = parts()
	if not hum or not root or hum.Sit or root.Anchored then
		return
	end
	local now = os.clock()
	if now - lastJump < 0.16 then
		return
	end
	if grounded(hum) then
		lastJump = now
		used = 1
		return
	end
	used = math.max(used, 1)
	if used >= #JUMPS then
		return
	end
	used += 1
	lastJump = now
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, JUMPS[used], v.Z)
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	ring(root, Color3.fromHSV(used * 0.3 % 1, 0.6, 1))
	Sounds.here("jump", 0.8 + used * 0.25)
end

function Booster.dash()
	if not active or dashing or charge < 1 then
		return
	end
	local hum, root = parts()
	if not hum or not root or hum.Sit or root.Anchored then
		return
	end
	charge -= 1
	if onCharge then
		onCharge(charge)
	end
	dashing = true
	local dir = if hum.MoveDirection.Magnitude > 0.1
		then hum.MoveDirection.Unit
		else root.CFrame.LookVector
	local hold = Instance.new("Attachment")
	hold.Parent = root
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = hold
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.PlaneVelocity = Vector2.new(dir.X, dir.Z) * DASH_SPEED
	push.MaxForce = 60000
	push.Parent = root
	local tailA, tailB = Instance.new("Attachment"), Instance.new("Attachment")
	tailA.Position, tailB.Position = Vector3.new(0, 1.6, 0), Vector3.new(0, -2, 0)
	tailA.Parent, tailB.Parent = root, root
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = tailA, tailB
	trail.Lifetime = 0.45
	trail.LightEmission = 0.8
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 160)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 225, 100)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 200, 255)),
	})
	trail.Parent = root
	Sounds.here("dash")
	local cam = workspace.CurrentCamera
	local fov = if cam then cam.FieldOfView else 70
	if cam then
		cam.FieldOfView = fov + 12
	end
	task.delay(DASH_TIME, function()
		push:Destroy()
		hold:Destroy()
		dashing = false
		if cam then
			game:GetService("TweenService")
				:Create(cam, TweenInfo.new(0.35), { FieldOfView = fov })
				:Play()
		end
	end)
	Debris:AddItem(trail, 0.8)
	Debris:AddItem(tailA, 0.8)
	Debris:AddItem(tailB, 0.8)
end

function Booster.refill(n: number)
	local before = math.floor(charge)
	charge = math.min(Booster.MAX, charge + n)
	if math.floor(charge) ~= before and onCharge then
		onCharge(math.floor(charge))
	end
end

function Booster.isActive(): boolean
	return active
end

function Booster.setActive(on: boolean)
	active = on
	charge = Booster.MAX
	used = 0
	if onCharge then
		onCharge(charge)
	end
	local hum = parts()
	if hum and not on then
		hum.WalkSpeed = Tuning.WALK
		hum.JumpPower = Tuning.JUMP
	end
end

function Booster.start(chargeChanged: (number) -> ())
	onCharge = chargeChanged
	UserInputService.InputBegan:Connect(function(input, processed)
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			Booster.jump()
		elseif
			not processed
			and (
				input.KeyCode == Enum.KeyCode.LeftShift
				or input.KeyCode == Enum.KeyCode.RightShift
				or input.KeyCode == Enum.KeyCode.ButtonX
			)
		then
			Booster.dash()
		end
	end)
	-- 휴대전화의 기본 점프 단추
	local touchAt = 0
	UserInputService.JumpRequest:Connect(function()
		if UserInputService.TouchEnabled and os.clock() - touchAt > 0.28 then
			Booster.jump()
		end
		touchAt = os.clock()
	end)
	RunService.Heartbeat:Connect(function(dt)
		if not active then
			return
		end
		Booster.refill(dt / REFILL)
		local hum, root = parts()
		if hum and root then
			hum.UseJumpPower = true
			hum.JumpPower = JUMPS[1]
			-- 밤에는 걷기만 해도 달린다
			if hum.WalkSpeed > 0 and hum.WalkSpeed < NIGHT_RUN then
				hum.WalkSpeed = NIGHT_RUN
			end
			if grounded(hum) and os.clock() - lastJump > 0.2 then
				used = 0
			end
		end
	end)
end

return Booster
