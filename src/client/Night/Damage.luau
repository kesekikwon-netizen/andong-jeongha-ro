--!strict
-- 운석이 남긴 피해. 건물은 외벽에 그을린 구멍이 뚫리고 작은 부품(창·간판·장식)이 튀어 나가며, 도로에는 구덩이가 생긴다.
-- 원래 부품은 이 화면에서만 잠시 숨긴다. 아침이 되면 조각이 되감기로 돌아가고 모두 원래대로 된다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Fx = require(script.Parent.Fx)
local Sounds = require(script.Parent.Sounds)

local SPM = Config.StudsPerMeter
local MAX_MOVING = 60
local MAX_FIRES = 8
local MAX_FULL = 24
local HIDE_LIMIT = 26

local Damage = {}

type Wreck = {
	model: Folder,
	hidden: { BasePart },
	flying: { { part: BasePart, home: CFrame } },
	core: BasePart,
}

local wrecks: { [number]: Wreck } = {}
local moving = 0
local order: { Wreck } = {}
local fires: { BasePart } = {}
local holder: Folder
local overlap = OverlapParams.new()
overlap.MaxParts = 220

local CHAR, ASH, HOTROCK =
	Color3.fromRGB(30, 26, 26), Color3.fromRGB(74, 68, 66), Color3.fromRGB(255, 110, 40)

local function piece(
	parent: Instance,
	sizeOf: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = sizeOf
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local function small(p: BasePart, reach: number): boolean
	local s = p.Size
	local big = math.max(s.X, s.Y, s.Z)
	return big < reach * 1.7 and p.Transparency < 0.95 and p.LocalTransparencyModifier < 0.5
end

-- 튀어 나가는 조각: 진짜 물리로 구르고, 잠시 뒤 멈춘다
local function throw(w: Wreck, p: BasePart, home: CFrame, away: Vector3, power: number)
	table.insert(w.flying, { part = p, home = home })
	if moving >= MAX_MOVING then
		p.CFrame = home * CFrame.new(math.random(-6, 6), 0, math.random(-6, 6))
		p.Transparency = 1
		return
	end
	moving += 1
	p.Anchored = false
	p.CanCollide = true
	p.AssemblyLinearVelocity = away * power * (0.5 + math.random() * 0.9)
		+ Vector3.new(math.random(-14, 14), math.random(8, 30), math.random(-14, 14))
	p.AssemblyAngularVelocity =
		Vector3.new(math.random(-14, 14), math.random(-14, 14), math.random(-14, 14))
	task.delay(4.5 + math.random(), function()
		moving -= 1
		if p.Parent then
			p.Anchored = true
			p.CanCollide = false
		end
	end)
end

function Damage.add(
	id: number,
	at: Vector3,
	normal: Vector3,
	size: number,
	kind: string,
	seed: number,
	fresh: boolean
)
	if wrecks[id] then
		return
	end
	local rng = Random.new(seed)
	local model = Instance.new("Folder")
	model.Name = "Wreck"
	model.Parent = holder
	local reach = size * 1.15 * SPM
	local face = CFrame.lookAt(at, at + normal) -- 앞(-Z)이 벽 바깥
	local w: Wreck = {
		model = model,
		hidden = {},
		flying = {},
		core = piece(
			model,
			Vector3.new(reach * 0.7, reach * 0.7, 0.3),
			face,
			HOTROCK,
			Enum.Material.Neon
		),
	}
	-- 달아오른 속: 모난 판이 아니라 겹친 둥근 불덩이 자국
	w.core.Transparency = 1
	for i = 0, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = if i == 0 then 0 else reach * rng:NextNumber(0.12, 0.42)
		local d = reach * (if i == 0 then 0.62 else rng:NextNumber(0.16, 0.36))
		local spot = piece(
			model,
			Vector3.new(0.3, d, d),
			face
				* CFrame.new(math.cos(a) * r, math.sin(a) * r, -0.02 * i)
				* CFrame.Angles(0, math.rad(90), 0),
			HOTROCK:Lerp(Color3.fromRGB(150, 30, 14), rng:NextNumber(0, 0.7)),
			Enum.Material.Neon
		)
		spot.Shape = Enum.PartType.Cylinder
		spot.Transparency = 0.15
	end
	wrecks[id] = w

	-- 구멍: 겹쳐 놓은 그을린 판이 들쭉날쭉한 테두리를 만든다
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = reach * rng:NextNumber(0.25, 0.5)
		local s = reach * rng:NextNumber(0.7, 1.15)
		piece(
			model,
			Vector3.new(s, s * rng:NextNumber(0.6, 1), 0.16 + i * 0.012),
			face
				* CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)
				* CFrame.Angles(0, 0, rng:NextNumber(0, 3)),
			CHAR,
			Enum.Material.Slate
		)
	end
	-- 갈라진 금
	for _ = 1, 8 do
		local a = rng:NextNumber(0, math.pi * 2)
		local from = reach * rng:NextNumber(0.6, 0.9)
		for step = 0, 2 do
			local len = reach * rng:NextNumber(0.35, 0.6)
			piece(
				model,
				Vector3.new(len, 0.24 - step * 0.07, 0.12),
				face
					* CFrame.Angles(0, 0, a)
					* CFrame.new(from + len / 2, 0, 0)
					* CFrame.Angles(0, 0, rng:NextNumber(-0.4, 0.4)),
				if step == 0 and kind == "road" then HOTROCK else CHAR,
				if step == 0 and kind == "road" then Enum.Material.Neon else Enum.Material.Slate
			)
			from += len * 0.9
			a += rng:NextNumber(-0.22, 0.22)
		end
	end
	-- 테두리에 들린 조각
	local rim = if kind == "road" then 11 else 9
	local sample = workspace:Raycast(at + normal * 2, -normal * 4)
	local skin = if sample and sample.Instance:IsA("BasePart") then sample.Instance.Color else ASH
	for i = 0, rim - 1 do
		local a = i / rim * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local s = reach * rng:NextNumber(0.25, 0.48)
		piece(
			model,
			Vector3.new(s, s * 0.8, reach * 0.14),
			face
				* CFrame.new(math.cos(a) * reach * 0.86, math.sin(a) * reach * 0.86, -reach * 0.08)
				* CFrame.Angles(0, 0, a)
				* CFrame.Angles(0, rng:NextNumber(0.4, 0.9), rng:NextNumber(-0.4, 0.4)),
			skin:Lerp(ASH, 0.45),
			Enum.Material.Concrete
		)
	end

	-- 가까운 작은 부품(창·간판·장식)은 떨어져 나간다
	local away = if kind == "road" then Vector3.yAxis else (normal + Vector3.new(0, 0.35, 0)).Unit
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if district and kind == "building" then
		overlap.FilterType = Enum.RaycastFilterType.Include
		overlap.FilterDescendantsInstances = { district }
		for _, p in workspace:GetPartBoundsInRadius(at, reach, overlap) do
			if #w.hidden >= HIDE_LIMIT then
				break
			end
			if p:IsA("BasePart") and p.Anchored and small(p, reach) then
				table.insert(w.hidden, p)
				p.LocalTransparencyModifier = 1
				if fresh then
					local copy = piece(model, p.Size, p.CFrame, p.Color, p.Material)
					if p:IsA("Part") then
						copy.Shape = p.Shape
					end
					copy.Transparency = p.Transparency
					throw(w, copy, p.CFrame, away, 52)
				end
			end
		end
	end
	if fresh then
		for _ = 1, 9 do
			local s = reach * rng:NextNumber(0.1, 0.26)
			local home = face
				* CFrame.new(
					rng:NextNumber(-0.5, 0.5) * reach,
					rng:NextNumber(-0.5, 0.5) * reach,
					-0.5
				)
			local chunk = piece(
				model,
				Vector3.new(s, s * 0.8, s * 0.7),
				home,
				skin:Lerp(ASH, 0.3),
				Enum.Material.Concrete
			)
			throw(w, chunk, home, away, 64)
		end
	end

	-- 오래된 자리는 그을린 자국만 남기고 잔해를 치운다(긴 밤에도 화면이 느려지지 않게)
	table.insert(order, w)
	if #order > MAX_FULL then
		local old = table.remove(order, 1) :: Wreck
		for i, p in old.model:GetChildren() do
			if i > 15 then
				p:Destroy()
			end
		end
		table.clear(old.flying)
	end
	Fx.burning(w.core, math.clamp(size * 0.55, 0.8, 2))
	table.insert(fires, w.core)
	if #fires > MAX_FIRES then
		local old = table.remove(fires, 1)
		if old then
			old:ClearAllChildren()
		end
	end
end

-- 충돌하는 순간의 번쩍임
function Damage.blast(at: Vector3, normal: Vector3, size: number, kind: string)
	local up = if kind == "road" then Vector3.yAxis else normal
	Fx.flash(at + up * 6, Color3.fromRGB(255, 190, 110), 60, 14, 0.7)
	if kind == "dome" then
		Fx.burst("splash", at, up, 90)
		Fx.ring(at, up, 4, 90, 0.9, Color3.fromRGB(130, 220, 255))
		Sounds.at("pop", at, 0.5)
		return
	end
	Fx.burst("fire", at, up, math.floor(16 * size))
	Fx.burst("ember", at, up, math.floor(26 * size))
	Fx.burst("smoke", at, up, math.floor(9 * size))
	if kind == "building" then
		Fx.burst("glass", at, up, 70)
		Sounds.at("glass", at)
	end
	Fx.ring(at, up, 3, 34 * size, 0.7, Color3.fromRGB(255, 190, 110))
	Fx.shake(at, 0.55 * size)
	Sounds.at("boom", at, 1.3 - size * 0.12)
end

-- 아침: 조각은 되감기로 날아 돌아가고 구멍은 아문다
function Damage.restore(seconds: number)
	local list = wrecks
	wrecks = {}
	table.clear(order)
	table.clear(fires)
	for _, w in list do
		task.delay(math.random() * seconds * 0.45, function()
			w.core:ClearAllChildren()
			local back = seconds * 0.4
			for _, f in w.flying do
				local p = f.part
				p.Anchored = true
				p.CanCollide = false
				TweenService
					:Create(
						p,
						TweenInfo.new(back, Enum.EasingStyle.Back, Enum.EasingDirection.In),
						{
							CFrame = f.home,
						}
					)
					:Play()
			end
			local t = 0
			while t < back do
				t += RunService.Heartbeat:Wait()
			end
			Fx.burst("splash", w.core.Position, w.core.CFrame.LookVector, 40)
			for _, p in w.hidden do
				p.LocalTransparencyModifier = 0
			end
			w.model:Destroy()
		end)
	end
end

function Damage.start()
	holder = Instance.new("Folder")
	holder.Name = "NightDamage"
	holder.Parent = workspace
end

return Damage
