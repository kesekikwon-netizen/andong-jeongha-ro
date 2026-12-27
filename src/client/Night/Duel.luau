--!strict
-- 대결 화면: 방울이 다른 플레이어에게 맞았는지 보고, 덮이는 만큼 커지는 방울을 씌운다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rules = require(ReplicatedStorage.Shared.Night.Rules)

local Duel = {}

local me = Players.LocalPlayer
local balls: { [Player]: Part } = {}

local function rootOf(p: Player): BasePart?
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- 대결할 수 있는 상대의 몸 가운데(돔 안이나 갇힌 사람은 빼고)
local function open(p: Player): Vector3?
	if p == me or workspace:GetAttribute("NightPhase") ~= "night" then
		return nil
	end
	if ((p:GetAttribute("NightHearts") or 0) :: number) <= 0 then
		return nil
	end
	local root = rootOf(p)
	return if root and not Rules.isSafe(root.Position) then root.Position else nil
end

local function outside(): boolean
	local root = rootOf(me)
	return root ~= nil and not Rules.isSafe(root.Position)
end

function Duel.hitTest(from: Vector3, to: Vector3, radius: number): Player?
	local d = to - from
	local dd = math.max(d:Dot(d), 1e-6)
	for _, p in Players:GetPlayers() do
		local at = open(p)
		if at then
			local t = math.clamp((at - from):Dot(d) / dd, 0, 1)
			local off = from + d * t - at
			if
				Vector3.new(off.X, 0, off.Z).Magnitude < 1.8 + radius
				and math.abs(off.Y) < 3 + radius
			then
				return p
			end
		end
	end
	return nil
end

function Duel.aim(origin: Vector3, dir: Vector3, angle: number, range: number): Vector3?
	if not outside() then
		return nil
	end
	local best, bestA = nil, angle
	for _, p in Players:GetPlayers() do
		local at = open(p)
		local d = if at then at - origin else nil
		if d and d.Magnitude < range then
			local a = math.acos(math.clamp(d.Unit:Dot(dir), -1, 1))
			if a < bestA then
				best, bestA = at, a
			end
		end
	end
	return best
end

function Duel.canFight(): boolean
	return outside()
end

function Duel.start()
	local folder = Instance.new("Folder")
	folder.Name = "NightDuel"
	folder.Parent = workspace
	RunService.PreRender:Connect(function()
		for _, p in Players:GetPlayers() do
			local wrap = (p:GetAttribute("NightWrap") or 0) :: number
			local root = rootOf(p)
			local ball = balls[p]
			if wrap > 0 and root then
				if not ball then
					ball = Instance.new("Part")
					ball.Shape = Enum.PartType.Ball
					ball.Anchored = true
					ball.CanCollide, ball.CanQuery, ball.CanTouch = false, false, false
					ball.CastShadow = false
					ball.Material = Enum.Material.SmoothPlastic
					ball.Parent = folder
					balls[p] = ball
				end
				local b = ball :: Part
				b.Color = Color3.fromHSV(os.clock() * 0.4 % 1, 0.5, 1)
				b.Transparency = 0.82 - wrap * 0.35
				b.Size = Vector3.one * (4 + wrap * 4.5)
				b.CFrame = root.CFrame
			elseif ball then
				ball:Destroy()
				balls[p] = nil
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if balls[p] then
			balls[p]:Destroy()
			balls[p] = nil
		end
	end)
end

return Duel
