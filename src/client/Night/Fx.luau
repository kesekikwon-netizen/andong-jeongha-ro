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

-- 두 점 사이의 번개
function Fx.bolt(a: Vector3, b: Vector3, color: Color3)
	local last = a
	local n = 6
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		if i < n then
			p += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3.4
		end
		local bit = Instance.new("Part")
		bit.Anchored = true
		bit.CanCollide = false
		bit.CanQuery = false
		bit.CanTouch = false
		bit.CastShadow = false
		bit.Material = Enum.Material.Neon
		bit.Color = color:Lerp(Color3.new(1, 1, 1), 0.35)
		bit.Size = Vector3.new(0.3, 0.3, (p - last).Magnitude + 0.2)
		bit.CFrame = CFrame.lookAt((p + last) / 2, p)
		bit.Parent = workspace
		TweenService:Create(
			bit,
			TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Transparency = 1, Size = Vector3.new(0.05, 0.05, bit.Size.Z) }
		):Play()
		Debris:AddItem(bit, 0.3)
		last = p
	end
	Fx.flash(b, color, 16, 3, 0.2)
end

-- 속이 빈 큰 고리: 가는 막대로 둘러 화면을 가리지 않는다
function Fx.hoop(
	at: Vector3,
	tilt: CFrame,
	from: number,
	to: number,
	spin: number,
	seconds: number,
	color: Color3
)
	local n = 18
	for i = 1, n do
		local a = i / n * math.pi * 2
		local function put(r: number, more: number): (CFrame, Vector3)
			local w = a + more
			return CFrame.new(at)
				* tilt
				* CFrame.new(math.cos(w) * r, 0, math.sin(w) * r)
				* CFrame.Angles(0, -w, 0),
				Vector3.new(0.28, 0.28, 2 * math.pi * r / n * 0.8)
		end
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = 0.1
		p.CFrame, p.Size = put(from, 0)
		p.Parent = workspace
		local cf, long = put(to, spin)
		TweenService
			:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = cf,
				Size = long,
				Transparency = 1,
			})
			:Play()
		Debris:AddItem(p, seconds + 0.05)
	end
end

-- 불꽃놀이: 큰 터짐 둘레로 작은 터짐이 이어진다
function Fx.works(at: Vector3, radius: number, hue: number)
	for i = 1, 5 do
		task.delay(0.08 * i, function()
			local a = i / 5 * math.pi * 2
			local p = at
				+ Vector3.new(math.cos(a), 0.4 + math.random() * 0.7, math.sin(a))
					* radius
					* 0.55
			local h = (hue + i / 5) % 1
			Fx.burst("splash", p, Vector3.yAxis, 26)
			local tilt = CFrame.Angles(math.random() * 3, 0, math.random() * 3)
			Fx.hoop(p, tilt, 0.6, radius * 0.45, 0.3, 0.45, Color3.fromHSV(h, 0.7, 1))
		end)
	end
	Fx.burst("ember", at, Vector3.yAxis, 30)
end

-- 소용돌이: 큰 고리들이 돌며 가운데로 빨려 든다
function Fx.vortex(at: Vector3, radius: number, color: Color3)
	for i = 0, 3 do
		task.delay(i * 0.16, function()
			Fx.hoop(
				at + Vector3.new(0, 0.5 + i * 1.1, 0),
				CFrame.Angles(0, i, 0),
				radius * (1 - i * 0.12),
				0.8,
				1.1,
				0.6,
				color:Lerp(Color3.fromHSV(0.62 + i * 0.09, 0.6, 1), 0.5)
			)
		end)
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
	-- 흔들린 시선이 다음 장면에 남으면 카메라가 조금씩 땅이나 하늘로 돌아간다. 먼저 되돌린다.
	local before: CFrame? = nil
	RunService:BindToRenderStep("NightUnshake", Enum.RenderPriority.Camera.Value - 1, function()
		local cam = workspace.CurrentCamera
		if before and cam then
			cam.CFrame = before
		end
		before = nil
	end)
	RunService:BindToRenderStep("NightShake", Enum.RenderPriority.Camera.Value + 8, function(dt)
		if shake > 0.01 then
			local cam = workspace.CurrentCamera
			local t = os.clock() * 34
			if cam then
				before = cam.CFrame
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
