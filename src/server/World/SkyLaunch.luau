--!strict
-- 하늘성 유리관: 바닥에서 누르면 관을 타고 성 위로 솟는다.

local RunService = game:GetService("RunService")

local SkyLaunch = {}

local RISE = 1.5 -- 초
local STEP_IN = 0.45

function SkyLaunch.start(district: Instance): boolean
	local model = district:FindFirstChild("SkyLauncher", true)
	local pad = model and model:FindFirstChild("LaunchPad")
	local top = pad and pad:FindFirstChild("LaunchTop")
	local land = pad and pad:FindFirstChild("LaunchLand")
	if
		not (
			pad
			and pad:IsA("BasePart")
			and top
			and top:IsA("Attachment")
			and land
			and land:IsA("Attachment")
		)
	then
		return false
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LaunchPrompt"
	prompt.ObjectText = "하늘성 발사관"
	prompt.ActionText = "하늘성으로 발사"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad
	local flying: { [Model]: boolean } = {}
	prompt.Triggered:Connect(function(player: Player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		if
			not (character and root and root:IsA("BasePart") and hum)
			or hum.Health <= 0
			or hum.SeatPart
		then
			return
		end
		if flying[character] or root.Anchored then
			return
		end
		flying[character] = true
		root.Anchored = true
		local face = (land.WorldPosition - top.WorldPosition) * Vector3.new(1, 0, 1)
		local from = Vector3.new(top.WorldPosition.X, pad.Position.Y + 3.2, top.WorldPosition.Z)
		local t = 0
		while t < RISE + STEP_IN and character.Parent do
			t += RunService.Heartbeat:Wait()
			local pos: Vector3
			if t < RISE then
				local q = math.clamp(t / RISE, 0, 1)
				pos = from:Lerp(top.WorldPosition, 1 - (1 - q) ^ 2.4)
			else
				pos = top.WorldPosition:Lerp(
					land.WorldPosition,
					math.clamp((t - RISE) / STEP_IN, 0, 1)
				)
			end
			root.CFrame = CFrame.lookAlong(pos, face.Unit)
		end
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		flying[character] = nil
	end)
	return true
end

return SkyLaunch
