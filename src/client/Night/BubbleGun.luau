--!strict
-- 무지개 방울총 쏘기. 누르고 있는 동안 방울이 끝없이 나가고, 맞은 좀비만 서버에 알린다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Weapons = require(ReplicatedStorage.Shared.Night.Weapons)
local Duel = require(script.Parent.Duel)
local Fx = require(script.Parent.Fx)
local Sky = require(script.Parent.Sky)
local Sounds = require(script.Parent.Sounds)
local Zombies = require(script.Parent.Zombies)

local BubbleGun = {}

type Shot = {
	part: Part,
	pos: Vector3,
	vel: Vector3,
	born: number,
	mine: boolean,
	size: number,
	spec: Weapons.Weapon,
	hue: number,
	shell: BasePart?,
}

local player = Players.LocalPlayer
local POOL = 120
local SPM = Config.StudsPerMeter
-- 이어 맞힐수록 총소리가 노래처럼 올라간다
local TUNE = { 1, 1.122, 1.26, 1.498, 1.682, 1.498, 1.26, 1.122 }
local note = 0

local pool: { Part } = {}
local shots: { Shot } = {}
local holding = false
local nextShot = 0
local hue = 0
local combo, comboAt = 0, 0
local event: RemoteEvent
local feed: UnreliableRemoteEvent
local onCombo: ((number) -> ())? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local function gun(of: Player): Tool?
	local char = of.Character
	local tool = char and char:FindFirstChild(Rules.GUN_NAME)
	return if tool and tool:IsA("Tool") then tool else nil
end

local function muzzle(tool: Tool): Vector3?
	local handle = tool:FindFirstChild("Handle")
	local m = handle and handle:FindFirstChild("Muzzle")
	return if m and m:IsA("Attachment") then m.WorldPosition else nil
end

local function launch(
	from: Vector3,
	dir: Vector3,
	mine: boolean,
	size: number,
	spec: Weapons.Weapon
)
	local part = table.remove(pool)
	if not part then
		return
	end
	hue = (hue + 0.083) % 1
	part.Color = Color3.fromHSV(hue, 0.7, 1)
	part.Size = Vector3.one * size
	part.CFrame = CFrame.new(from)
	part.Transparency = 0.1
	local trail = part:FindFirstChildOfClass("Trail")
	if trail then
		trail:Clear()
		trail.Lifetime = spec.trail
		-- 방울 색에서 시작해 무지개를 한 바퀴 도는 긴 꼬리
		local keys = {}
		for k = 0, 6 do
			table.insert(
				keys,
				ColorSequenceKeypoint.new(k / 6, Color3.fromHSV((hue + k / 7) % 1, 0.75, 1))
			)
		end
		trail.Color = ColorSequence.new(keys)
		trail.Enabled = true
		local dust = part:FindFirstChildOfClass("ParticleEmitter")
		if dust then
			dust.Color = trail.Color
			dust.Enabled = true
			dust.Size = NumberSequence.new(size * 0.42, 0)
		end
	end
	local shell = part:FindFirstChild("Shell")
	if shell and shell:IsA("BasePart") then
		shell.Color = spec.color -- 겉막은 등급 색, 속과 꼬리는 무지개
		shell.Size = Vector3.one * size * 1.6
		shell.Transparency = 0.62
	end
	table.insert(shots, {
		part = part,
		pos = from,
		vel = dir * spec.speed,
		born = os.clock(),
		mine = mine,
		size = size,
		spec = spec,
		hue = hue,
		shell = if shell and shell:IsA("BasePart") then shell else nil,
	})
end

local function retire(i: number)
	local s = table.remove(shots, i) :: Shot
	-- 꼬리가 다 사라진 뒤에 치운다
	s.part.Transparency = 1
	local shell = s.part:FindFirstChild("Shell")
	if shell and shell:IsA("BasePart") then
		shell.Transparency = 1
	end
	local dust = s.part:FindFirstChildOfClass("ParticleEmitter")
	if dust then
		dust.Enabled = false
	end
	task.delay(s.spec.trail + 0.05, function()
		local trail = s.part:FindFirstChildOfClass("Trail")
		if trail then
			trail.Enabled = false
		end
		s.part.CFrame = CFrame.new(0, -500, 0)
		if shell and shell:IsA("BasePart") then
			shell.CFrame = s.part.CFrame
		end
		table.insert(pool, s.part)
	end)
end

-- 창(가게·일거리)이 열려 있으면 마우스를 풀어 준다
local function windowOpen(): boolean
	local gui = player:FindFirstChild("PlayerGui")
	local closet = gui and gui:FindFirstChild("RoWardrobe")
	if closet and closet:IsA("ScreenGui") and closet.Enabled then
		return true
	end
	for screen, window in { RoInteractionPanel = "Dim", RoMission = "Offer" } do
		local g = gui and gui:FindFirstChild(screen)
		local w = g and g:FindFirstChild(window, true)
		if w and w:IsA("GuiObject") and w.Visible then
			return true
		end
	end
	return false
end

-- 총을 들고 있는 동안: 조준점은 화면 가운데, 캐릭터는 늘 화면 앞쪽을 본다
local function ready(): (Tool?, BasePart?, Humanoid?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local tool = gun(player)
	if tool and hum and hum.Health > 0 and root and root:IsA("BasePart") then
		return tool, root, hum
	end
	return nil, nil, nil
end

local locked = false
local function face()
	local tool, root, hum = ready()
	local cam = workspace.CurrentCamera
	local on = tool ~= nil and not (hum :: Humanoid).Sit and not windowOpen()
	if on and cam then
		local look = cam.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.05 then
			local r, h = root :: BasePart, hum :: Humanoid
			h.AutoRotate = false
			r.CFrame = CFrame.lookAt(r.Position, r.Position + flat)
			h.CameraOffset = Vector3.new(1.9, 0.6, 0)
		end
		if UserInputService.MouseEnabled then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
	elseif locked then
		if UserInputService.MouseEnabled then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		local char = player.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		if h then
			h.AutoRotate = true
			h.CameraOffset = Vector3.zero
		end
	end
	locked = on
end

function BubbleGun.aiming(): boolean
	return locked
end

local function shoot()
	local tool, root = ready()
	local cam = workspace.CurrentCamera
	if not tool or not root or not cam or (player:GetAttribute("NightHearts") or 1) == 0 then
		return
	end
	local from = muzzle(tool)
	if not from then
		return
	end
	rayParams.FilterDescendantsInstances = { player.Character :: any }
	-- 화면 가운데 앞쪽. 카메라와 캐릭터 사이에 있는 것은 건너뛴다.
	local v = cam.ViewportSize
	local ray = cam:ViewportPointToRay(v.X / 2, v.Y / 2)
	local dir = ray.Direction.Unit
	local origin = ray.Origin + dir * math.max(0, (root.Position - ray.Origin):Dot(dir) + 2)
	local help = if UserInputService.MouseEnabled then math.rad(2.5) else math.rad(9)
	local target = Zombies.aim(origin, dir, help, Rules.GUN_RANGE)
		or Duel.aim(origin, dir, help * 0.7, Rules.GUN_RANGE)
		or Sky.aim(origin, dir, math.rad(5), Rules.GUN_RANGE * 1.6, Rules.GUN_SPEED)
	if not target then
		local hit = workspace:Raycast(origin, dir * 260, rayParams)
		target = if hit then hit.Position else origin + dir * 260
	end
	if workspace:Raycast(root.Position, from - root.Position, rayParams) then
		from = root.Position
	end
	-- 바로 앞이 막혀 있어도 뒤나 옆으로 나가지 않는다
	local to = (target :: Vector3) - from
	local way = if to.Magnitude > 3 and to.Unit:Dot(dir) > 0.7 then to.Unit else dir
	local id = (tool:GetAttribute(Weapons.ATTR) or 1) :: number
	local spec = Weapons.of(id)
	local size = spec.size * (1 + math.min(combo, 30) * 0.02)
	local right = way:Cross(Vector3.yAxis)
	right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
	local up = right:Cross(way)
	for k = 1, spec.count do
		local off = k - (spec.count + 1) / 2
		if spec.spread == 0 then
			launch(from + right * off * 0.9, way, true, size, spec)
		else
			launch(
				from,
				CFrame.fromAxisAngle(up, -off * spec.spread):VectorToWorldSpace(way),
				true,
				size,
				spec
			)
		end
	end
	note = note % #TUNE + 1
	Sounds.here("shoot" .. id, TUNE[note])
	if id >= 3 then
		Sounds.here("shoot1", TUNE[note] * (if id == 4 then 0.6 else 1.2))
	end
	if id == 5 and note % 4 == 1 then
		Sounds.here("sparkle")
	end
	Fx.burst("muzzle", from, way, if id == 4 then 34 else 5 + id * 2)
	Fx.ring(from, way, 0.6, if id == 4 then 9 else 2.4 + id * 0.5, 0.2, spec.color)
	Fx.flash(from, spec.color, spec.flash * 0.7, if id == 4 then 5 else 1.6, 0.12)
	Fx.shake(from, if id == 4 then 0.45 else 0.04)
	feed:FireServer(from + way * 60)
end

-- 터지는 방울(전설·신화)
local function burst(s: Shot, at: Vector3)
	if s.spec.blast > 0 then
		Fx.blast(at, s.spec.blast * SPM * 0.8, s.hue)
		Sounds.at("burst", at, if s.spec.home then 1.5 else 0.9)
		if not s.spec.home then
			Fx.shake(at, 0.55)
		end
	end
end

local function step(dt: number)
	local now = os.clock()
	if combo > 0 and now - comboAt > 4 then
		combo = 0
		if onCombo then
			onCombo(0)
		end
	end
	local held = if holding and now >= nextShot then gun(player) else nil
	if held then
		local gap = 1 / Weapons.of(held:GetAttribute(Weapons.ATTR)).rate
		nextShot = math.max(nextShot + gap, now)
		nextShot = if nextShot <= now then now + gap else nextShot
		shoot()
	end
	for i = #shots, 1, -1 do
		local s = shots[i]
		local age = now - s.born
		if s.spec.home and age > 0.08 then
			-- 가까운 좀비 쪽으로 휘어 간다
			local _, at = Zombies.around(s.pos, 14 * SPM)
			if at then
				local want = (at - s.pos).Unit * s.spec.speed
				s.vel = s.vel:Lerp(want, math.min(1, dt * 7)).Unit * s.spec.speed
			end
		end
		local to = s.pos + s.vel * dt
		local a = Zombies.hitTest(s.pos, to, s.size * 0.5)
		if a then
			Zombies.nudge(a, s.vel.Unit, s.part.Color)
			Sounds.at("hit", to)
			Sounds.at("tick", to, 1 + math.min(combo, 20) * 0.03)
			Fx.burst("splash", to, -s.vel.Unit, s.spec.splash)
			Fx.ring(to, -s.vel.Unit, 1, s.spec.ring, 0.36, s.part.Color)
			Fx.flash(to, s.spec.color, s.spec.flash, 3, 0.2)
			if s.mine then
				Fx.shake(to, 0.06 + s.spec.power * 0.02)
			end
			burst(s, to)
			if s.mine then
				event:FireServer("hit", a.id)
			end
			retire(i)
			continue
		end
		local friend = if s.mine then Duel.hitTest(s.pos, to, s.size * 0.5) else nil
		if friend and Duel.canFight() then
			event:FireServer("duel", friend.UserId)
			Sounds.at("hit", to)
			Fx.burst("splash", to, -s.vel.Unit, s.spec.splash)
			Fx.ring(to, -s.vel.Unit, 1, s.spec.ring, 0.36, s.part.Color)
			burst(s, to)
			retire(i)
			continue
		end
		local rock = Sky.hitTest(s.pos, to, s.size * 0.5)
		if rock then
			if s.mine then
				event:FireServer("meteor", rock)
			end
			burst(s, to)
			Fx.burst("splash", to, -s.vel.Unit, 22)
			retire(i)
			continue
		end
		local wall = workspace:Raycast(s.pos, to - s.pos, rayParams)
		if wall then
			-- 벽과 길에 무지개 비눗물이 번쩍이며 번진다
			Fx.burst("splash", wall.Position, wall.Normal, math.ceil(s.spec.splash * 0.6))
			Fx.ring(wall.Position, wall.Normal, 0.6, s.spec.ring * 0.8, 0.5, s.part.Color)
			Sounds.at("wall", wall.Position)
			burst(s, wall.Position)
			if s.mine and s.spec.blast > 0 then
				-- 바로 맞지 않아도 터지는 둘레의 좀비는 덮인다
				local id = Zombies.around(wall.Position, s.spec.blast * SPM)
				if id then
					event:FireServer("hit", id)
				end
			end
			retire(i)
		elseif age > Rules.GUN_RANGE / s.spec.speed * 1.5 then
			retire(i)
		else
			s.pos = to
			s.part.CFrame = CFrame.new(to + Vector3.new(0, math.sin(age * 14 + i) * 0.25, 0))
			if s.shell then
				s.shell.CFrame = s.part.CFrame
			end
		end
	end
end

function BubbleGun.hold(on: boolean)
	holding = on
end

function BubbleGun.combo(): number
	return combo
end

function BubbleGun.start(e: RemoteEvent, f: UnreliableRemoteEvent, comboChanged: (number) -> ())
	event, feed, onCombo = e, f, comboChanged
	local folder = Instance.new("Folder")
	folder.Name = "NightBubbles"
	for _ = 1, POOL do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
		p.Size = Vector3.one
		p.CFrame = CFrame.new(0, -500, 0)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.6, 0), Vector3.new(0, -0.6, 0)
		a0.Parent, a1.Parent = p, p
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.42
		trail.FaceCamera = true
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.LightInfluence = 0
		trail.LightEmission = 1
		trail.Transparency = NumberSequence.new(0.05, 1)
		trail.Enabled = false
		trail.Parent = p
		local dust = Instance.new("ParticleEmitter")
		dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		dust.Rate = 26
		dust.Lifetime = NumberRange.new(0.25, 0.5)
		dust.Speed = NumberRange.new(0, 3)
		dust.LightEmission = 1
		dust.Size = NumberSequence.new(0.42, 0)
		dust.Enabled = false
		dust.Parent = p
		local shell = p:Clone()
		shell:ClearAllChildren()
		shell.Name = "Shell"
		shell.Parent = p
		p.Parent = folder
		table.insert(pool, p)
	end
	folder.Parent = workspace

	UserInputService.InputBegan:Connect(function(input, processed)
		if
			input.KeyCode == Enum.KeyCode.ButtonR2
			or (not processed and input.UserInputType == Enum.UserInputType.MouseButton1)
		then
			holding = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonR2
		then
			holding = false
		end
	end)
	feed.OnClientEvent:Connect(function(action: string, userId: any, to: any)
		if action ~= "shot" then
			return
		end
		local other = Players:GetPlayerByUserId(userId)
		local tool = other and gun(other)
		local from = tool and muzzle(tool)
		if from and (to - from).Magnitude > 1 then
			local spec = Weapons.of((tool :: Tool):GetAttribute(Weapons.ATTR))
			launch(from, (to - from).Unit, false, spec.size, spec)
		end
	end)
	event.OnClientEvent:Connect(function(action: string, _: any, _: any, _: any, byUser: any)
		if action == "float" and byUser == player.UserId then
			combo += 1
			comboAt = os.clock()
			if onCombo then
				onCombo(combo)
			end
		end
	end)
	RunService:BindToRenderStep("BubbleGunFace", Enum.RenderPriority.Camera.Value + 5, face)
	RunService.RenderStepped:Connect(step)
end

return BubbleGun
