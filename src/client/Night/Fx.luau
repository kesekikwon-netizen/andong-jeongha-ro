--!strict
-- 밤의 번쩍임: 불꽃·연기·비눗물 터짐, 빛, 충격 고리, 화면 흔들림. 만들어 둔 것을 돌려 쓴다.

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local spot: Part
local shake = 0

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 165)),
	ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 214, 90)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(110, 235, 190)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 150, 255)),
})
local HOT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 190)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 160, 50)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 40, 20)),
})

local function size(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

-- kind 별 한 번 터지는 입자
local BURST: { [string]: { [string]: any } } = {
	splash = {
		Texture = SPARK,
		Color = RAINBOW,
		Lifetime = NumberRange.new(0.35, 0.95),
		Speed = NumberRange.new(14, 46),
		Drag = 4,
		LightEmission = 0.55,
		Size = size(1.7, 0),
		SpreadAngle = Vector2.new(80, 80),
	},
	muzzle = {
		Texture = SPARK,
		Color = RAINBOW,
		Lifetime = NumberRange.new(0.12, 0.32),
		Speed = NumberRange.new(10, 30),
		LightEmission = 0.55,
		Size = size(1.3, 0),
		SpreadAngle = Vector2.new(40, 40),
	},
	fire = {
		Texture = FIRE,
		Color = HOT,
		Lifetime = NumberRange.new(0.4, 1.0),
		Speed = NumberRange.new(20, 60),
		Drag = 4,
		LightEmission = 1,
		Size = size(7, 1),
		Rotation = NumberRange.new(0, 360),
		SpreadAngle = Vector2.new(180, 180),
	},
	smoke = {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(120, 104, 96), Color3.fromRGB(50, 48, 54)),
		Lifetime = NumberRange.new(1.4, 3.2),
		Speed = NumberRange.new(10, 34),
		Drag = 3,
		LightEmission = 0,
		Size = size(5, 14),
		Transparency = NumberSequence.new(0.35, 1),
		Rotation = NumberRange.new(0, 360),
		SpreadAngle = Vector2.new(180, 180),
	},
	ember = {
		Texture = SPARK,
		Color = HOT,
		Lifetime = NumberRange.new(0.8, 2.2),
		Speed = NumberRange.new(30, 85),
		Acceleration = Vector3.new(0, -70, 0),
		LightEmission = 1,
		Size = size(1.1, 0),
		SpreadAngle = Vector2.new(75, 75),
	},
	glass = {
		Texture = SPARK,
		Color = ColorSequence.new(Color3.fromRGB(190, 235, 255)),
		Lifetime = NumberRange.new(0.6, 1.4),
		Speed = NumberRange.new(14, 40),
		Acceleration = Vector3.new(0, -60, 0),
		LightEmission = 0.6,
		Size = size(0.5, 0.15),
		SpreadAngle = Vector2.new(70, 70),
	},
}

local emitters: { [string]: { Attachment } } = {}
local turn: { [string]: number } = {}

function Fx.burst(kind: string, at: Vector3, normal: Vector3?, count: number)
	local ring = emitters[kind]
	turn[kind] = turn[kind] % #ring + 1
	local a = ring[turn[kind]]
	local up = normal or Vector3.yAxis
	a.WorldCFrame = CFrame.lookAt(at, at + up) * CFrame.Angles(math.rad(-90), 0, 0)
	local e = a:FindFirstChildOfClass("ParticleEmitter")
	if e then
		e:Emit(count)
	end
end

-- 계속 타는 불·연기(피해 자리용). 부모와 함께 사라진다.
function Fx.burning(parent: BasePart, scale: number)
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = FIRE
	fire.Color = HOT
	fire.Lifetime = NumberRange.new(0.5, 1.1)
	fire.Speed = NumberRange.new(4, 10)
	fire.Rate = 16
	fire.LightEmission = 1
	fire.Size = size(2.2 * scale, 0.3)
	fire.Rotation = NumberRange.new(0, 360)
	fire.EmissionDirection = Enum.NormalId.Top
	fire.Acceleration = Vector3.new(0, 10, 0)
	fire.Parent = parent
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = SMOKE
	smoke.Color = ColorSequence.new(Color3.fromRGB(70, 60, 60), Color3.fromRGB(30, 30, 36))
	smoke.Lifetime = NumberRange.new(3, 5.5)
	smoke.Speed = NumberRange.new(5, 10)
	smoke.Rate = 5
	smoke.Size = size(3 * scale, 13 * scale)
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.Acceleration = Vector3.new(2, 7, 0)
	smoke.Parent = parent
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 60)
	light.Range = 26 * scale
	light.Brightness = 2.4
	light.Parent = parent
end

-- 퍼지는 고리(한꺼번에 26개까지)
local rings, lights = 0, 0
function Fx.ring(
	at: Vector3,
	normal: Vector3,
	from: number,
	to: number,
	seconds: number,
	color: Color3
)
	if rings >= 26 then
		return
	end
	rings += 1
	task.delay(seconds, function()
		rings -= 1
	end)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.25
	p.Size = Vector3.new(0.12, from, from)
	p.CFrame = CFrame.lookAt(at + normal * 0.1, at + normal) * CFrame.Angles(0, math.rad(90), 0)
	p.Parent = workspace
	TweenService
		:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.05, to, to),
			Transparency = 1,
		})
		:Play()
	Debris:AddItem(p, seconds + 0.05)
end

function Fx.flash(at: Vector3, color: Color3, range: number, power: number, seconds: number)
	if lights >= 5 then
		return
	end
	lights += 1
	task.delay(seconds, function()
		lights -= 1
	end)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = spot
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(range, 60)
	l.Brightness = power
	l.Parent = a
	TweenService:Create(l, TweenInfo.new(seconds), { Brightness = 0 }):Play()
	Debris:AddItem(a, seconds + 0.05)
end

-- 방울이 크게 터지는 모습: 부푸는 막 두 겹, 엇갈린 고리 셋, 비눗물, 빛
local blasts = 0
function Fx.blast(at: Vector3, radius: number, hue: number)
	Fx.burst("splash", at, Vector3.yAxis, math.floor(8 + radius * 1.2))
	Fx.flash(at, Color3.fromHSV(hue, 0.5, 1), radius * 2.2, 3.5, 0.3)
	if blasts >= 8 then
		return
	end
	blasts += 1
	task.delay(0.45, function()
		blasts -= 1
	end)
	for i = 0, 1 do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromHSV((hue + i * 0.2) % 1, 0.6, 1)
		p.Transparency = 0.45 + i * 0.2
		p.Size = Vector3.one * radius * 0.3
		p.Position = at
		p.Parent = workspace
		TweenService:Create(
			p,
			TweenInfo.new(0.32 + i * 0.12, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = Vector3.one * radius * (1.5 + i * 0.5), Transparency = 1 }
		):Play()
		Debris:AddItem(p, 0.5)
	end
	for i = 0, 2 do
		local tilt = CFrame.Angles(i * 1.05, i * 2.1, 0).LookVector
		Fx.ring(
			at,
			tilt,
			radius * 0.3,
			radius * 2.2,
			0.45,
			Color3.fromHSV((hue + i / 3) % 1, 0.7, 1)
		)
	end
end

function Fx.shake(at: Vector3, power: number)
	local cam = workspace.CurrentCamera
	if cam then
		local d = (cam.CFrame.Position - at).Magnitude
		shake = math.min(2.2, shake + power * math.clamp(1 - d / 380, 0, 1) ^ 2)
	end
end

function Fx.start()
	spot = Instance.new("Part")
	spot.Name = "NightFx"
	spot.Anchored = true
	spot.CanCollide = false
	spot.CanQuery = false
	spot.CanTouch = false
	spot.Transparency = 1
	spot.Size = Vector3.one
	spot.CFrame = CFrame.identity
	for kind, props in BURST do
		emitters[kind] = {}
		turn[kind] = 0
		for i = 1, 6 do
			local a = Instance.new("Attachment")
			local e = Instance.new("ParticleEmitter")
			e.Enabled = false
			e.EmissionDirection = Enum.NormalId.Top
			for k, v in props do
				(e :: any)[k] = v
			end
			e.Parent = a
			a.Parent = spot
			emitters[kind][i] = a
		end
	end
	spot.Parent = workspace
	RunService:BindToRenderStep("NightShake", Enum.RenderPriority.Camera.Value + 8, function(dt)
		if shake > 0.01 then
			local cam = workspace.CurrentCamera
			local t = os.clock() * 34
			if cam then
				cam.CFrame *= CFrame.Angles(
					math.noise(t, 0) * 0.05 * shake,
					math.noise(0, t) * 0.05 * shake,
					math.noise(t, t) * 0.06 * shake
				)
			end
			shake *= math.exp(-3.2 * dt)
		end
	end)
end

return Fx
