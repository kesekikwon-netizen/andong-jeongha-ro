--!strict
-- 실측 이동 컨트롤러: Shift 달리기 토글, 실측 속도 적용, 실내 카메라 클램프.
-- Config.WalkSpeed(기본 16)는 건드리지 않고 캐릭터에만 실측값을 적용한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Tuning = require(ReplicatedStorage.Shared.Locomotion.Tuning)
local Bounds = require(ReplicatedStorage.Shared.Locomotion.Bounds)

local Controller = {}

local player = Players.LocalPlayer

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = { player.Character or workspace }
rayParams.IgnoreWater = true

local running = false
local connections: { RBXScriptConnection } = {}

local function humanoid(): Humanoid?
	local char = player.Character
	if not char then
		return nil
	end
	return char:FindFirstChildOfClass("Humanoid")
end

local function applySpeed()
	local h = humanoid()
	if not h then
		return
	end
	h.WalkSpeed = if running then Tuning.RUN else Tuning.WALK
	h.UseJumpPower = true
	h.JumpPower = Tuning.JUMP
end

-- 머리 위 지붕 검사(실내 판정). 레이 길이 40 studs.
local function ceilingDistance(headPos: Vector3): number?
	rayParams.FilterDescendantsInstances = { player.Character or workspace }
	local result = workspace:Raycast(headPos, Vector3.new(0, 40, 0), rayParams)
	if result then
		return (result.Position - headPos).Magnitude
	end
	return nil
end

function Controller.start()
	-- Shift 달리기 토글(누르는 동안 달리기; 키 반복 이벤트 무시)
	connections = {
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then
				return
			end
			if
				input.KeyCode == Enum.KeyCode.LeftShift
				or input.KeyCode == Enum.KeyCode.RightShift
			then
				running = true
				applySpeed()
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if
				input.KeyCode == Enum.KeyCode.LeftShift
				or input.KeyCode == Enum.KeyCode.RightShift
			then
				running = false
				applySpeed()
			end
		end),
	}

	-- 캐릭터 스폰 시 실측 속도 적용 + 보폭(발소리 간격) 동기화용 속성 기록
	player.CharacterAdded:Connect(function(char)
		local h = char:WaitForChild("Humanoid", 10) :: Humanoid?
		if h then
			h.WalkSpeed = Tuning.WALK
			h.UseJumpPower = true
			h.JumpPower = Tuning.JUMP
			h:SetAttribute("StrideWalk", Tuning.STRIDE)
			h:SetAttribute("StrideRun", Tuning.STRIDE_RUN)
		end
	end)
	if player.Character then
		applySpeed()
	end

	-- 실내 진입 시 카메라 클램프(초당 10회 검사면 충분)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local char = player.Character
		local head = if char then char:FindFirstChild("Head") else nil
		local cam = workspace.CurrentCamera
		if not head or not head:IsA("BasePart") or not cam then
			return
		end
		local v = Bounds.verdict(head.Position, ceilingDistance(head.Position))
		local current = (cam.CFrame.Position - head.Position).Magnitude
		if v.indoor and current > v.maxZoom then
			-- 실내 최대 줌으로 부드럽게 당긴다
			cam.CFrame = CFrame.new(
				head.Position + (cam.CFrame.Position - head.Position).Unit * v.maxZoom
			) * (cam.CFrame - cam.CFrame.Position)
		end
	end)
end

function Controller.stop()
	for _, c in connections do
		c:Disconnect()
	end
	connections = {}
end

return Controller
