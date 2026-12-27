--!strict
-- 새 맵을 짓는 도구. 자리와 크기는 맵 가운데에서 잰 미터이고, y 는 부품의 밑바닥 높이다.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local SPM = Config.StudsPerMeter
local Kit = {}
Kit.__index = Kit

export type Look = {
	mat: Enum.Material?,
	clear: number?,
	solid: boolean?, -- 적지 않으면 단단하다
	turn: CFrame?, -- 부품 가운데를 축으로 돌린다
	shine: number?,
}
type Data = { folder: Instance, base: CFrame, rng: Random }
export type Kit = typeof(setmetatable({} :: Data, Kit))

local NEON = Enum.Material.Neon
local UP = CFrame.Angles(0, 0, math.rad(90))
Kit.NEON = NEON
Kit.TURN = "NightTurn" -- 각 화면(client/Night/Arena)이 돌리거나 둥실거리게 하는 모델

function Kit.new(folder: Instance, center: Vector3, seed: number): Kit
	return setmetatable({ folder = folder, base = CFrame.new(center), rng = Random.new(seed) }, Kit)
end

-- 같은 도구를 다른 자리에서 쓴다. 이름을 주면 모델로 묶는다.
function Kit.at(self: Kit, x: number, y: number, z: number, yaw: number?, name: string?): Kit
	local folder = self.folder
	if name then
		local m = Instance.new("Model")
		m.Name = name
		m.Parent = folder
		folder = m
	end
	local cf = self.base * CFrame.new(x * SPM, y * SPM, z * SPM) * CFrame.Angles(0, yaw or 0, 0)
	return setmetatable({ folder = folder, base = cf, rng = self.rng }, Kit)
end

local function make(
	self: Kit,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	look: Look?
): Part
	local l: Look = look or {}
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored = true
	p.Size = size * SPM
	p.CFrame = self.base * CFrame.new(cf.Position * SPM) * cf.Rotation
	p.Color = color
	p.Material = l.mat or Enum.Material.SmoothPlastic
	p.Transparency = l.clear or 0
	p.Reflectance = l.shine or 0
	local solid = l.solid ~= false
	p.CanCollide = solid
	p.CanQuery = solid
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = self.folder
	return p
end

function Kit.box(
	self: Kit,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	look: Look?
): Part
	local turn = if look and look.turn then look.turn else CFrame.identity
	return make(
		self,
		Enum.PartType.Block,
		Vector3.new(sx, sy, sz),
		CFrame.new(x, y + sy / 2, z) * turn,
		color,
		look
	)
end

-- 세워 둔 원통
function Kit.tube(
	self: Kit,
	x: number,
	y: number,
	z: number,
	d: number,
	h: number,
	color: Color3,
	look: Look?
): Part
	local turn = if look and look.turn then look.turn else CFrame.identity
	return make(
		self,
		Enum.PartType.Cylinder,
		Vector3.new(h, d, d),
		CFrame.new(x, y + h / 2, z) * turn * UP,
		color,
		look
	)
end

-- 공. y 는 가운데 높이, 세 길이를 다르게 주면 달걀꼴
function Kit.ball(
	self: Kit,
	x: number,
	y: number,
	z: number,
	sx: number,
	color: Color3,
	look: Look?,
	sy: number?,
	sz: number?
): Part
	local turn = if look and look.turn then look.turn else CFrame.identity
	local size = Vector3.new(sx, sy or sx, sz or sx)
	local even = size.X == size.Y and size.Y == size.Z
	local p = make(
		self,
		if even then Enum.PartType.Ball else Enum.PartType.Block,
		size,
		CFrame.new(x, y, z) * turn,
		color,
		look
	)
	if not even then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	return p
end

-- 두 점을 잇는 막대
function Kit.bar(self: Kit, a: Vector3, b: Vector3, thick: number, color: Color3, look: Look?): Part
	return make(
		self,
		Enum.PartType.Block,
		Vector3.new(thick, thick, (b - a).Magnitude + thick * 0.6),
		CFrame.lookAt(
			(a + b) / 2,
			b,
			if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		),
		color,
		look
	)
end

-- 걸어 오르는 비탈: 낮은 끝 a 에서 높은 끝 b 까지(윗면이 두 점을 지난다)
function Kit.ramp(self: Kit, a: Vector3, b: Vector3, wide: number, color: Color3, look: Look?): Part
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.15, 0)
	return make(
		self,
		Enum.PartType.Block,
		Vector3.new(wide, 0.3, (b - a).Magnitude + 0.3),
		cf,
		color,
		look
	)
end

function Kit.light(p: BasePart, color: Color3, range: number, power: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = math.min(60, range * SPM)
	l.Brightness = power
	l.Shadows = false
	l.Parent = p
end

-- 각 화면에서 돌거나 둥실거린다. rate: 초당 라디안, bob: 오르내리는 폭(m)
function Kit.move(self: Kit, rate: number, bob: number?, axis: Vector3?)
	local m = self.folder
	if m:IsA("Model") then
		m.WorldPivot = self.base
		m:SetAttribute("Rate", rate)
		m:SetAttribute("Bob", (bob or 0) * SPM)
		m:SetAttribute("Axis", axis or Vector3.yAxis)
		CollectionService:AddTag(m, Kit.TURN)
	end
end

function Kit.words(p: BasePart, face: Enum.NormalId, words: string, color: Color3, scale: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.MaxDistance = 300
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.fromScale(scale or 0.9, scale or 0.9)
	l.FontFace = Theme.FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = words
	l.Parent = gui
	gui.Parent = p
end

-- 바닥과, 밖으로 떨어지지 않게 막는 보이지 않는 벽
function Kit.ground(self: Kit, color: Color3, look: Look?)
	local R = Maps.RADIUS
	self:tube(0, -1.4, 0, R * 2 + 6, 1.4, color, look)
	local n = 36
	local side = 2 * R * math.tan(math.pi / n) + 1
	for i = 1, n do
		local a = i / n * math.pi * 2
		local wall = self:box(
			math.cos(a) * (R + 0.5),
			-2,
			math.sin(a) * (R + 0.5),
			1,
			90,
			side,
			color,
			{ clear = 1, turn = CFrame.Angles(0, -a, 0) }
		)
		wall.CanQuery = false -- 운석과 방울은 지나간다
	end
end

-- 시작 자리: 방울 돔과 돌아가는 문의 받침. 맵마다 색만 다르다.
function Kit.pad(self: Kit, color: Color3)
	local at, r = Maps.PAD, Maps.PAD_RADIUS
	local k = self:at(at.X, 0, at.Z)
	k:tube(0, 0, 0, r * 2, 0.12, Color3.fromRGB(246, 243, 238), { solid = false })
	k:tube(0, 0.04, 0, r * 2 - 1, 0.12, color:Lerp(Color3.new(1, 1, 1), 0.4), { solid = false })
	k:ball(0, 0, 0, r * 2, color:Lerp(Color3.new(1, 1, 1), 0.3), { clear = 0.9, solid = false })
	for i = 0, 35 do
		local a, b = i / 36 * math.pi * 2, (i + 1) / 36 * math.pi * 2
		k:bar(
			Vector3.new(math.cos(a) * r, 0.2, math.sin(a) * r),
			Vector3.new(math.cos(b) * r, 0.2, math.sin(b) * r),
			0.2,
			Color3.fromHSV(i / 36, 0.55, 1),
			{ mat = NEON, solid = false }
		)
	end
	for rib = 0, 7 do
		local yaw = rib / 8 * math.pi * 2
		for i = 0, 7 do
			local function on(u: number): Vector3
				return Vector3.new(
					math.cos(yaw) * math.cos(u),
					math.sin(u),
					math.sin(yaw) * math.cos(u)
				) * r
			end
			k:bar(
				on(i / 8 * math.pi / 2),
				on((i + 1) / 8 * math.pi / 2),
				0.09,
				Color3.fromHSV((rib / 8 + i / 16) % 1, 0.5, 1),
				{ mat = NEON, clear = 0.4, solid = false }
			)
		end
	end
end

return Kit
