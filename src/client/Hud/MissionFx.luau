--!strict
-- 미션을 끝낸 자리의 효과: 거품, 색종이, 가락, 자유투의 공, 무대의 막과 조명.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Parent.Night.Fx)
local Sounds = require(script.Parent.Parent.Night.Sounds)

local MissionFx = {}

local SPM = Config.StudsPerMeter
local SHOW = 45 -- 막이 열려 있는 시간(초)
local rng = Random.new()

local function bit(size: Vector3, at: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.Position = at
	p.Parent = workspace
	return p
end

local function fly(p: Part, to: Vector3, seconds: number, more: { [string]: any })
	more.Position = to
	TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad), more):Play()
	Debris:AddItem(p, seconds + 0.05)
end

-- 떠오르는 거품
local function bubbles(at: Vector3, n: number, hue: number?)
	for i = 1, n do
		task.delay(i * 0.05, function()
			local r = rng:NextNumber(0.25, 0.9)
			local color = Color3.fromHSV(hue or rng:NextNumber(), 0.55, 1)
			local p = bit(Vector3.one * r, at, color, Enum.PartType.Ball)
			p.Material = Enum.Material.Glass
			p.Transparency = 0.35
			local side =
				Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(2, 6), rng:NextNumber(-2, 2))
			fly(p, at + side, rng:NextNumber(1, 2), { Transparency = 1 })
		end)
	end
end

local function confetti(at: Vector3)
	for _ = 1, 36 do
		local color = Color3.fromHSV(rng:NextNumber(), 0.7, 1)
		local p = bit(Vector3.new(0.26, 0.02, 0.18), at + Vector3.yAxis * 3, color)
		local way = rng:NextUnitVector() * rng:NextNumber(2, 6)
		fly(p, at + Vector3.new(way.X, rng:NextNumber(-1, 4), way.Z), rng:NextNumber(0.9, 1.8), {
			Orientation = way * 300,
			Transparency = 0.6,
		})
	end
end

-- 도 = 1. 온음계의 반음 수
local TUNES = {
	tune1 = { 0, 4, 7, 12, 7, 4 },
	tune2 = { 2, 5, 9, 14, 9, 5 },
	tune3 = { 7, 11, 14, 12, 7, 4, 0 },
}
local function play(notes: { number }, at: Vector3)
	for i, n in notes do
		task.delay((i - 1) * 0.17, function()
			Sounds.at("tick", at, 2 ^ (n / 12) * 0.7)
			local a = i / #notes * math.pi * 2
			local p = bit(
				Vector3.one * 0.45,
				at + Vector3.yAxis * 1.2,
				Color3.fromHSV(i / #notes, 0.65, 1),
				Enum.PartType.Ball
			)
			fly(p, at + Vector3.new(math.cos(a) * 2, 5, math.sin(a) * 2), 1.1, { Transparency = 1 })
		end)
	end
end

-- 농구공이 포물선으로 날아가 들어가거나 테두리에 맞고 튄다
local function shoot(from: Vector3, ring: Vector3, good: boolean)
	local ball =
		bit(Vector3.one * 0.24 * SPM, from, Color3.fromRGB(222, 116, 44), Enum.PartType.Ball)
	local aim = if good then ring else ring + (from - ring).Unit * 0.7 + Vector3.yAxis * 0.4
	local flat = (from - ring) * Vector3.new(1, 0, 1)
	local floor = ring.Y - 2.45 * SPM
	local start = os.clock()
	local scored = false
	local loop: RBXScriptConnection
	loop = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - start) / 0.85
		if t < 1 then
			ball.Position = from:Lerp(aim, t) + Vector3.new(0, 4 * t * (1 - t) * 2.1 * SPM, 0)
		else
			if not scored then
				scored = true
				if good then
					Sounds.at("sparkle", ring, 1.2)
					Fx.ring(ring, Vector3.yAxis, 1, 7, 0.45, Color3.fromRGB(255, 206, 80))
					confetti(ring - Vector3.yAxis * 3)
				else
					Sounds.at("wall", ring)
				end
			end
			-- 떨어져 두 번 튄다
			local u = (t - 1) * 0.85
			local side = if good then Vector3.zero else flat.Unit * u * 1.6 * SPM
			local fall = math.sqrt(2 * (aim.Y - floor) / 60)
			local y = if u < fall
				then aim.Y - 30 * u * u
				else floor + math.abs(math.sin((u - fall) * 7)) * 3 * math.max(
					0,
					1.2 - (u - fall)
				)
			ball.Position = Vector3.new(aim.X, y, aim.Z) + side
			if u > fall + 1.2 then
				loop:Disconnect()
				ball:Destroy()
			end
		end
	end)
end

-- 막: 양옆으로 걷혔다가 얼마 뒤 다시 닫힌다
local moving = false
local function curtain(shop: Instance)
	if moving then
		return
	end
	moving = true
	for _, p in shop:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "StageCurtain" then
			local side = (p:GetAttribute("Side") or 1) :: number
			local cf, size = p.CFrame, p.Size
			local slim = Vector3.new(size.X * 0.14, size.Y, size.Z * 2)
			local info = TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			TweenService:Create(p, info, {
				Size = slim,
				CFrame = cf * CFrame.new(side * (size.X - slim.X) / 2, 0, 0),
			}):Play()
			task.delay(SHOW, function()
				TweenService:Create(p, info, { Size = size, CFrame = cf }):Play()
			end)
		end
	end
	task.delay(SHOW + 3, function()
		moving = false
	end)
end

local function lamps(shop: Instance)
	for _, d in shop:GetDescendants() do
		if d:IsA("SpotLight") and d.Parent and d.Parent.Name == "StageLamp" then
			d.Enabled = true
			task.delay(SHOW, function()
				d.Enabled = false
			end)
		end
	end
end

function MissionFx.play(data: any)
	local at: Vector3 = data.at
	local kind: string = data.kind
	local tune = TUNES[kind]
	if kind == "shot" then
		local head = data.from and data.from:FindFirstChild("Head")
		if data.ring then
			shoot(if head then head.Position + Vector3.yAxis else at, data.ring, data.good)
		end
	elseif not data.good then
		Sounds.at("wall", at, 0.8)
	elseif tune then
		play(tune, at)
	elseif kind == "dust" then
		Sounds.at("dash", at, 1.4)
		bubbles(at, 6, 0.12)
	elseif kind == "bubbles" then
		Sounds.at("float", at)
		bubbles(at, 14, 0.58)
	elseif kind == "foam" then
		Sounds.at("pop", at)
		Sounds.at("sparkle", at)
		bubbles(at, 50)
	elseif kind == "whistle" then
		Sounds.at("tick", at, 2)
	elseif kind == "cheer" then
		Sounds.at("sparkle", at)
		confetti(at)
	elseif kind == "curtain" and data.shop then
		Sounds.at("dash", at, 0.6)
		curtain(data.shop)
	elseif kind == "lamps" and data.shop then
		Sounds.at("tick", at, 0.9)
		lamps(data.shop)
	end
end

return MissionFx
