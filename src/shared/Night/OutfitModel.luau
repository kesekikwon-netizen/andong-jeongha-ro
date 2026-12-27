--!strict
-- 외형을 R15 캐릭터에 입힌다: 몸 색을 옷 색으로 바꾸고, 옷깃·모자·날개 같은 조각을 부품으로 붙인다.
-- 앞은 -Z. 도는 조각(별, 고리)은 WeaponModel.SPIN 꼬리표로 각 화면이 돌린다.

local CollectionService = game:GetService("CollectionService")

local Outfits = require(script.Parent.Outfits)
local WeaponModel = require(script.Parent.WeaponModel)

local OutfitModel = {}
OutfitModel.NAME = "NightOutfit"

local SMOOTH, NEON, METAL, FABRIC, GLASS =
	Enum.Material.SmoothPlastic,
	Enum.Material.Neon,
	Enum.Material.Metal,
	Enum.Material.SmoothPlastic, -- 천 재질은 결이 굵고 색을 어둡게 해서 쓰지 않는다
	Enum.Material.Glass
local B, C, R = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
local rgb = Color3.fromRGB
local WHITE, INK, GOLD = rgb(250, 247, 240), rgb(30, 32, 40), rgb(255, 202, 84)
local UP = CFrame.Angles(0, 0, math.rad(90))
local ALONG = CFrame.Angles(0, math.rad(90), 0)

local WORN = {
	[Enum.AccessoryType.Hat] = true,
	[Enum.AccessoryType.Face] = true,
	[Enum.AccessoryType.Neck] = true,
	[Enum.AccessoryType.Shoulder] = true,
	[Enum.AccessoryType.Front] = true,
	[Enum.AccessoryType.Back] = true,
	[Enum.AccessoryType.Waist] = true,
	[Enum.AccessoryType.TShirt] = true,
	[Enum.AccessoryType.Shirt] = true,
	[Enum.AccessoryType.Pants] = true,
	[Enum.AccessoryType.Jacket] = true,
	[Enum.AccessoryType.Sweater] = true,
	[Enum.AccessoryType.Shorts] = true,
	[Enum.AccessoryType.LeftShoe] = true,
	[Enum.AccessoryType.RightShoe] = true,
	[Enum.AccessoryType.DressSkirt] = true,
}

local function dark(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), k)
end
local function hue(k: number): Color3
	return Color3.fromHSV(k % 1, 0.65, 1)
end

function OutfitModel.clear(char: Model)
	local old = char:FindFirstChild(OutfitModel.NAME)
	if old then
		old:Destroy()
	end
end

function OutfitModel.wear(char: Model, id: number)
	local outfit = Outfits.LIST[id]
	local function limb(name: string): BasePart
		return char:FindFirstChild(name) :: BasePart
	end
	if not outfit or not limb("UpperTorso") or not limb("Head") then
		return
	end
	OutfitModel.clear(char)
	for _, d in char:GetChildren() do
		local cloth = d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic")
		if cloth or (d:IsA("Accessory") and WORN[d.AccessoryType]) then
			d:Destroy()
		end
	end
	local skin = limb("Head").Color
	local function paint(names: { string }, color: Color3)
		for _, n in names do
			local p = limb(n)
			if p then
				p.Color = color
				p.Material = SMOOTH
				if p:IsA("MeshPart") then
					p.TextureID = ""
				end
			end
		end
	end
	local colors = char:FindFirstChildOfClass("BodyColors")
	if colors then
		colors:Destroy()
	end
	paint({ "UpperTorso" }, outfit.top)
	paint({ "LowerTorso", "LeftUpperLeg", "RightUpperLeg" }, outfit.bottom)
	paint({ "LeftUpperArm", "RightUpperArm" }, if outfit.sleeve == "none" then skin else outfit.top)
	paint({ "LeftLowerArm", "RightLowerArm" }, if outfit.sleeve == "long" then outfit.top else skin)
	paint({ "LeftHand", "RightHand" }, skin)
	paint({ "LeftLowerLeg", "RightLowerLeg" }, if outfit.leg == "long" then outfit.bottom else skin)
	paint({ "LeftFoot", "RightFoot" }, outfit.shoe)

	local model = Instance.new("Model")
	model.Name = OutfitModel.NAME

	local function add(
		on: BasePart,
		shape: Enum.PartType,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material?,
		clear: number?
	): (Part, Weld)
		local p = Instance.new("Part")
		p.Name = "Piece"
		p.Shape = shape
		p.Size = size
		p.Color = color
		p.Material = material or SMOOTH
		p.Transparency = clear or 0
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.CFrame = on.CFrame * cf
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = on, p
		w.C0 = cf
		w.Parent = p
		p.Parent = model
		return p, w
	end
	local function spin(w: Weld, center: CFrame, angle: number, tail: CFrame, rate: number)
		w.C0 = center * CFrame.Angles(0, 0, angle) * tail
		w:SetAttribute("Center", center)
		w:SetAttribute("Angle", angle)
		w:SetAttribute("Tail", tail)
		w:SetAttribute("Rate", rate)
		CollectionService:AddTag(w, WeaponModel.SPIN)
	end

	local head, chest, hips = limb("Head"), limb("UpperTorso"), limb("LowerTorso")
	local h, t, l = head.Size, chest.Size, hips.Size
	local wide = math.clamp(math.max(h.X, h.Z), 1.1, 1.6) -- 머리 너비
	local top = h.Y / 2
	-- 머리카락이 있으면 모자가 묻히지 않게 조금 크고 높게 쓴다
	for _, d in char:GetChildren() do
		if d:IsA("Accessory") and d.AccessoryType == Enum.AccessoryType.Hair then
			wide *= 1.26
			top += 0.16
			break
		end
	end
	local front, back = -t.Z / 2, t.Z / 2
	local function on(y: number, z: number?, x: number?): CFrame
		return CFrame.new(x or 0, y, z or 0)
	end
	-- 옆이 둥근 띠(몸통이나 머리를 두른다)
	local function band(
		p: BasePart,
		y: number,
		high: number,
		color: Color3,
		m: Enum.Material?,
		grow: number?
	)
		local g = grow or 0.08
		add(p, B, Vector3.new(p.Size.X + g, high, p.Size.Z + g), on(y), color, m)
	end
	local function disc(
		p: BasePart,
		y: number,
		d: number,
		high: number,
		color: Color3,
		m: Enum.Material?,
		tilt: CFrame?
	)
		return add(p, C, Vector3.new(high, d, d), on(y) * (tilt or CFrame.identity) * UP, color, m)
	end
	local function eachLimb(names: { string }, fn: (BasePart, number) -> ())
		for _, n in names do
			local p = limb(n)
			if p then
				fn(p, if n:find("Left") then -1 else 1)
			end
		end
	end
	local function hoop(
		p: BasePart,
		center: CFrame,
		r: number,
		thick: number,
		n: number,
		rate: number,
		color: (number) -> Color3
	)
		local side = 2 * r * math.tan(math.pi / n) + thick * 0.4
		for i = 1, n do
			local a = i / n * math.pi * 2
			local tail = CFrame.new(r, 0, 0)
			local _, w = add(p, B, Vector3.new(thick, side, thick), center, color(i / n), NEON)
			if rate == 0 then
				w.C0 = center * CFrame.Angles(0, 0, a) * tail
			else
				spin(w, center, a, tail, rate)
			end
		end
	end
	-- 별: 겹쳐 돌린 네모 둘
	local function star(p: BasePart, cf: CFrame, size: number, color: Color3)
		for i = 0, 2 do
			add(
				p,
				B,
				Vector3.new(size, size * 0.36, 0.1),
				cf * CFrame.Angles(0, 0, i * math.rad(60)),
				color,
				NEON
			)
		end
	end
	local function cone(
		p: BasePart,
		y: number,
		d: number,
		high: number,
		n: number,
		color: Color3,
		lean: number?
	)
		for i = 0, n - 1 do
			disc(
				p,
				y + high * (i + 0.5) / n,
				d * (1 - i / n) + 0.06,
				high / n + 0.02,
				color,
				FABRIC,
				CFrame.new((lean or 0) * (i / n) ^ 2, 0, 0)
			)
		end
	end

	local make: { [string]: (Outfits.Piece) -> () } = {}

	-- ── 몸통 ──
	function make.stripe(p)
		for i = -1, 1 do
			band(chest, i * t.Y * 0.28, t.Y * 0.13, p.color)
		end
	end
	function make.checks(p)
		for i = -1, 1 do
			band(chest, i * t.Y * 0.3, 0.09, p.color)
			for _, s in { -1, 1 } do
				add(
					chest,
					B,
					Vector3.new(0.09, t.Y * 0.98, 0.05),
					on(0, s * (back + 0.03), i * t.X * 0.3),
					p.color
				)
			end
		end
	end
	function make.dots(p)
		for i = 0, 5 do
			for _, s in { -1, 1 } do
				add(
					chest,
					C,
					Vector3.new(0.06, 0.34, 0.34),
					on((i % 3 - 1) * t.Y * 0.3, s * (back + 0.02), (i // 3 - 0.5) * t.X * 0.5)
						* ALONG,
					p.color
				)
			end
		end
	end
	function make.zip(p)
		add(chest, B, Vector3.new(0.09, t.Y, 0.06), on(0, front - 0.03), p.color, METAL)
		band(chest, t.Y * 0.46, 0.18, p.color, FABRIC, 0.12)
		band(chest, -t.Y * 0.46, 0.14, p.color, FABRIC, 0.12)
	end
	function make.buttons(p)
		for i = -1, 1 do
			add(
				chest,
				C,
				Vector3.new(0.07, 0.17, 0.17),
				on(i * t.Y * 0.28, front - 0.03) * ALONG,
				p.color
			)
		end
	end
	function make.pocket(p)
		add(
			chest,
			B,
			Vector3.new(t.X * 0.55, t.Y * 0.3, 0.1),
			on(-t.Y * 0.22, front - 0.04),
			p.color,
			FABRIC
		)
	end
	function make.belly(p)
		add(
			chest,
			B,
			Vector3.new(t.X * 0.62, t.Y * 0.8, 0.1),
			on(-0.04, front - 0.03),
			p.color,
			FABRIC
		)
	end
	function make.number(p)
		add(chest, B, Vector3.new(0.14, 0.7, 0.05), on(0, front - 0.02, 0.25), p.color)
		for i = -1, 1 do
			add(chest, B, Vector3.new(0.4, 0.13, 0.05), on(i * 0.28, front - 0.02, -0.2), p.color)
		end
		add(chest, B, Vector3.new(0.13, 0.62, 0.05), on(0, front - 0.02, -0.34), p.color)
	end
	function make.star(p)
		star(chest, on(0.12, front - 0.05), 0.85, p.color)
	end
	function make.bolt(p)
		add(
			chest,
			B,
			Vector3.new(0.26, 0.75, 0.08),
			on(0.2, front - 0.04, 0.1) * CFrame.Angles(0, 0, -0.5),
			p.color,
			NEON
		)
		add(
			chest,
			B,
			Vector3.new(0.26, 0.75, 0.08),
			on(-0.25, front - 0.04, -0.1) * CFrame.Angles(0, 0, -0.5),
			p.color,
			NEON
		)
	end
	function make.cross(p)
		add(chest, B, Vector3.new(0.62, 0.2, 0.06), on(0.2, front - 0.03), p.color)
		add(chest, B, Vector3.new(0.2, 0.62, 0.06), on(0.2, front - 0.03), p.color)
	end
	function make.panel(p)
		add(chest, B, Vector3.new(t.X * 0.6, t.Y * 0.5, 0.12), on(0.05, front - 0.05), INK, METAL)
		for i = 0, 2 do
			add(
				chest,
				B,
				Vector3.new(0.28, 0.16, 0.06),
				on(0.2 - i * 0.24, front - 0.13, (i - 1) * 0.3),
				if i == 1 then WHITE else p.color,
				NEON
			)
		end
	end
	function make.straps(p)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(0.24, t.Y * 0.98, t.Z + 0.12),
				on(0.02, 0, s * t.X * 0.27),
				p.color,
				FABRIC
			)
			add(
				chest,
				C,
				Vector3.new(0.08, 0.2, 0.2),
				on(t.Y * 0.1, front - 0.08, s * t.X * 0.27) * ALONG,
				GOLD,
				METAL
			)
		end
		add(
			chest,
			B,
			Vector3.new(t.X * 0.66, t.Y * 0.5, t.Z + 0.1),
			on(-t.Y * 0.24),
			p.color,
			FABRIC
		)
	end
	function make.vest(p)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(t.X * 0.34, t.Y * 0.96, t.Z + 0.14),
				on(0, 0, s * t.X * 0.35),
				p.color,
				FABRIC
			)
			add(
				chest,
				B,
				Vector3.new(0.34, 0.24, 0.08),
				on(-0.3, front - 0.1, s * t.X * 0.34),
				dark(p.color, 0.2),
				FABRIC
			)
		end
	end
	function make.apron(p)
		add(
			chest,
			B,
			Vector3.new(t.X * 0.66, t.Y * 0.8, 0.1),
			on(-t.Y * 0.06, front - 0.05),
			p.color,
			FABRIC
		)
		add(hips, B, Vector3.new(l.X * 0.96, 1.1, 0.1), on(-0.35, -l.Z / 2 - 0.08), p.color, FABRIC)
		band(chest, -t.Y * 0.42, 0.12, dark(p.color, 0.25), FABRIC, 0.14)
		add(
			hips,
			B,
			Vector3.new(0.5, 0.34, 0.06),
			on(-0.4, -l.Z / 2 - 0.15),
			dark(p.color, 0.15),
			FABRIC
		)
	end
	function make.quilt(p)
		for i = -1, 1 do
			add(
				chest,
				B,
				Vector3.new(t.X + 0.3, t.Y * 0.29, t.Z + 0.34),
				on(i * t.Y * 0.32),
				p.color,
				FABRIC
			)
		end
		eachLimb({ "LeftUpperArm", "RightUpperArm" }, function(a)
			add(a, B, a.Size * Vector3.new(1.22, 0.42, 1.22), on(a.Size.Y * 0.22), p.color, FABRIC)
			add(a, B, a.Size * Vector3.new(1.22, 0.42, 1.22), on(-a.Size.Y * 0.24), p.color, FABRIC)
		end)
	end
	local function flaps(color: Color3, long: number)
		add(
			chest,
			B,
			Vector3.new(t.X + 0.16, t.Y * 0.98, t.Z * 0.72),
			on(0, t.Z * 0.2),
			color,
			FABRIC
		)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(t.X * 0.33, t.Y * 0.98, t.Z + 0.16),
				on(0, 0, s * t.X * 0.37),
				color,
				FABRIC
			)
			add(
				chest,
				B,
				Vector3.new(0.3, 0.62, 0.08),
				on(t.Y * 0.22, front - 0.12, s * 0.3) * CFrame.Angles(0, 0, s * 0.4),
				dark(color, 0.16),
				FABRIC
			)
		end
		add(
			hips,
			B,
			Vector3.new(l.X + 0.2, long, 0.14),
			on(-long * 0.4, l.Z / 2 + 0.12) * CFrame.Angles(-0.12, 0, 0),
			color,
			FABRIC
		)
	end
	function make.coat(p)
		flaps(p.color, 1.5)
	end
	function make.raincoat(p)
		add(chest, B, Vector3.new(t.X + 0.2, t.Y, t.Z + 0.2), on(0), p.color, SMOOTH)
		for i = 0, 2 do
			add(
				hips,
				B,
				Vector3.new(l.X + 0.24 + i * 0.16, 0.34, l.Z + 0.24 + i * 0.16),
				on(0.1 - i * 0.3),
				p.color
			)
		end
		add(chest, B, Vector3.new(0.08, t.Y, 0.05), on(0, front - 0.13), WHITE)
	end
	function make.jeogori(p)
		local trim = p.second or p.color
		add(
			chest,
			B,
			Vector3.new(t.X + 0.12, t.Y * 0.72, t.Z + 0.12),
			on(t.Y * 0.14),
			p.color,
			FABRIC
		)
		-- 동정(흰 깃)과 고름
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(0.17, 0.85, 0.07),
				on(t.Y * 0.24, front - 0.09, s * 0.17) * CFrame.Angles(0, 0, s * 0.38),
				if s == 1 then WHITE else trim,
				FABRIC
			)
		end
		add(
			chest,
			B,
			Vector3.new(0.17, 1.25, 0.06),
			on(-t.Y * 0.22, front - 0.12, 0.12) * CFrame.Angles(0, 0, 0.1),
			trim,
			FABRIC
		)
		add(
			chest,
			B,
			Vector3.new(0.17, 0.95, 0.06),
			on(-t.Y * 0.14, front - 0.11, 0.32) * CFrame.Angles(0, 0, 0.24),
			trim,
			FABRIC
		)
		eachLimb({ "LeftLowerArm", "RightLowerArm" }, function(a)
			add(
				a,
				B,
				Vector3.new(a.Size.X + 0.2, 0.26, a.Size.Z + 0.2),
				on(-a.Size.Y * 0.36),
				trim,
				FABRIC
			)
		end)
	end
	function make.knight(p)
		local trim = p.second or GOLD
		add(
			chest,
			B,
			Vector3.new(t.X + 0.16, t.Y * 0.78, t.Z + 0.22),
			on(t.Y * 0.1),
			p.color,
			METAL
		)
		add(chest, B, Vector3.new(0.14, t.Y * 0.8, 0.12), on(t.Y * 0.1, front - 0.14), trim, METAL)
		for i = 0, 2 do
			add(
				chest,
				B,
				Vector3.new(t.X * 0.66 - i * 0.2, 0.16, t.Z + 0.24),
				on(-t.Y * 0.2 - i * 0.18),
				dark(p.color, 0.1 + i * 0.08),
				METAL
			)
		end
		eachLimb({ "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg" }, function(a)
			add(a, B, a.Size * Vector3.new(1.16, 0.62, 1.16), on(-a.Size.Y * 0.05), p.color, METAL)
			add(
				a,
				B,
				Vector3.new(a.Size.X * 1.22, 0.12, a.Size.Z * 1.22),
				on(a.Size.Y * 0.26),
				trim,
				METAL
			)
		end)
	end
	function make.sash(p)
		add(
			chest,
			B,
			Vector3.new(0.34, t.Y * 1.5, t.Z + 0.12),
			on(0) * CFrame.Angles(0, 0, 0.78),
			p.color,
			FABRIC
		)
	end
	function make.reflect(p)
		band(chest, -0.1, 0.17, p.color, NEON, 0.1)
		eachLimb({ "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg" }, function(a)
			band(a, 0, 0.13, p.color, NEON, 0.06)
		end)
	end
	function make.belt(p)
		band(hips, l.Y * 0.3, 0.24, p.color, FABRIC, 0.14)
		add(hips, B, Vector3.new(0.36, 0.3, 0.1), on(l.Y * 0.3, -l.Z / 2 - 0.1), GOLD, METAL)
	end
	function make.medal(p)
		add(chest, C, Vector3.new(0.08, 0.36, 0.36), on(0.05, front - 0.08) * ALONG, p.color, METAL)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(0.07, 0.8, 0.05),
				on(t.Y * 0.27, front - 0.05, s * 0.2) * CFrame.Angles(0, 0, -s * 0.45),
				p.color,
				METAL
			)
		end
	end
	-- ── 목 ──
	function make.collar(p)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(0.2, 1.1, 0.07),
				on(t.Y * 0.16, front - 0.05, s * 0.2) * CFrame.Angles(0, 0, s * 0.35),
				dark(p.color, 0.08),
				FABRIC
			)
		end
	end
	function make.tie(p)
		add(chest, B, Vector3.new(0.2, 0.8, 0.07), on(0.1, front - 0.05), p.color, FABRIC)
		add(
			chest,
			B,
			Vector3.new(0.27, 0.18, 0.09),
			on(t.Y * 0.38, front - 0.06),
			dark(p.color, 0.2),
			FABRIC
		)
	end
	function make.bow(p)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(0.32, 0.26, 0.1),
				on(t.Y * 0.38, front - 0.08, s * 0.2) * CFrame.Angles(0, 0, s * 0.25),
				p.color,
				FABRIC
			)
		end
		add(chest, R, Vector3.one * 0.17, on(t.Y * 0.38, front - 0.12), dark(p.color, 0.25))
	end
	function make.scarf(p)
		disc(chest, t.Y / 2 + 0.02, 1.35, 0.34, p.color, FABRIC)
		add(chest, B, Vector3.new(0.34, 1.0, 0.14), on(0.05, front - 0.1, 0.34), p.color, FABRIC)
		add(chest, B, Vector3.new(0.36, 0.14, 0.15), on(-0.4, front - 0.1, 0.34), WHITE, FABRIC)
	end
	function make.scarfwing(p)
		disc(chest, t.Y / 2 + 0.02, 1.35, 0.36, p.color, FABRIC)
		for i = 0, 3 do
			for _, s in { -1, 1 } do
				add(
					chest,
					B,
					Vector3.new(0.4 - i * 0.05, 0.1, 0.8),
					on(t.Y * 0.4 - i * 0.12, back + 0.4 + i * 0.7, s * (0.25 + i * 0.12))
						* CFrame.Angles(0.2, s * 0.15, 0),
					p.color:Lerp(WHITE, i * 0.12),
					FABRIC
				)
			end
		end
	end
	-- ── 허리 아래 ──
	local function skirt(color: Color3, n: number, high: number, grow: number)
		for i = 0, n - 1 do
			disc(
				hips,
				l.Y * 0.35 - i * high,
				l.X + 0.15 + i * grow,
				high + 0.02,
				if i % 2 == 0 then color else color:Lerp(WHITE, 0.14),
				FABRIC
			)
		end
	end
	function make.skirt(p)
		skirt(p.color, 6, 0.24, 0.26)
	end
	function make.tutu(p)
		for i = 0, 2 do
			disc(
				hips,
				l.Y * 0.2 - i * 0.12,
				l.X + 1.5 - i * 0.25,
				0.07,
				p.color:Lerp(WHITE, i * 0.2),
				FABRIC
			)
		end
	end
	function make.sidestripe(p)
		eachLimb(
			{ "LeftUpperLeg", "RightUpperLeg", "LeftUpperArm", "RightUpperArm" },
			function(a, s)
				add(
					a,
					B,
					Vector3.new(0.05, a.Size.Y * 0.96, 0.2),
					on(0, 0, s * (a.Size.X / 2 + 0.01)),
					p.color
				)
			end
		)
	end
	function make.kneepad(p)
		eachLimb({ "LeftLowerLeg", "RightLowerLeg", "LeftLowerArm", "RightLowerArm" }, function(a)
			add(a, R, Vector3.new(0.6, 0.6, 0.6), on(a.Size.Y * 0.32, -a.Size.Z * 0.24), p.color)
		end)
	end
	function make.cuffs(p)
		eachLimb({ "LeftLowerArm", "RightLowerArm" }, function(a)
			band(a, -a.Size.Y * 0.36, 0.2, p.color, FABRIC, 0.1)
		end)
	end
	function make.pads(p)
		eachLimb({ "LeftUpperArm", "RightUpperArm" }, function(a, s)
			add(a, R, Vector3.one * 1.35, on(a.Size.Y * 0.34, 0, s * 0.1), p.color, METAL)
			add(
				a,
				C,
				Vector3.new(0.14, 1.42, 1.42),
				on(a.Size.Y * 0.2, 0, s * 0.1) * UP,
				dark(p.color, 0.3),
				METAL
			)
			add(
				a,
				B,
				Vector3.new(0.5, 0.16, 0.6),
				on(a.Size.Y * 0.62, 0, s * 0.42) * CFrame.Angles(0, 0, s * 0.5),
				p.color:Lerp(WHITE, 0.4),
				NEON
			)
		end)
	end
	-- ── 등 ──
	function make.backpack(p)
		add(
			chest,
			B,
			Vector3.new(t.X * 0.72, t.Y * 0.95, 0.62),
			on(0, back + 0.33),
			p.color,
			FABRIC
		)
		add(
			chest,
			B,
			Vector3.new(t.X * 0.5, t.Y * 0.4, 0.2),
			on(-t.Y * 0.18, back + 0.7),
			dark(p.color, 0.18),
			FABRIC
		)
		for _, s in { -1, 1 } do
			add(
				chest,
				B,
				Vector3.new(0.2, t.Y * 0.85, t.Z + 0.1),
				on(0.1, 0, s * t.X * 0.3),
				dark(p.color, 0.25),
				FABRIC
			)
		end
	end
	function make.satchel(p)
		add(
			chest,
			B,
			Vector3.new(0.18, t.Y * 1.5, t.Z + 0.12),
			on(0) * CFrame.Angles(0, 0, -0.78),
			dark(p.color, 0.2),
			FABRIC
		)
		add(hips, B, Vector3.new(0.4, 0.75, 0.95), on(-0.1, 0, l.X / 2 + 0.25), p.color, FABRIC)
	end
	function make.tank(p)
		for _, s in { -1, 1 } do
			add(
				chest,
				C,
				Vector3.new(1.5, 0.55, 0.55),
				on(0, back + 0.32, s * 0.32) * UP,
				p.color,
				METAL
			)
			add(chest, R, Vector3.one * 0.55, on(0.75, back + 0.32, s * 0.32), p.color, METAL)
		end
		band(chest, 0, 0.14, INK, FABRIC, 0.1)
	end
	function make.jet(p)
		for _, s in { -1, 1 } do
			add(
				chest,
				C,
				Vector3.new(1.7, 0.66, 0.66),
				on(0, back + 0.4, s * 0.42) * UP,
				p.color,
				METAL
			)
			add(
				chest,
				C,
				Vector3.new(0.3, 0.8, 0.8),
				on(-0.95, back + 0.4, s * 0.42) * UP,
				INK,
				METAL
			)
			add(
				chest,
				C,
				Vector3.new(0.4, 0.5, 0.5),
				on(-1.2, back + 0.4, s * 0.42) * UP,
				rgb(255, 160, 60),
				NEON
			)
		end
	end
	function make.cape(p)
		for i = 0, 4 do
			add(
				chest,
				B,
				Vector3.new(t.X * (0.9 + i * 0.1), 0.78, 0.1),
				on(t.Y * 0.36 - i * 0.68, back + 0.14 + i * 0.13) * CFrame.Angles(-0.18, 0, 0),
				dark(p.color, i * 0.05),
				FABRIC
			)
		end
		for _, s in { -1, 1 } do
			add(
				chest,
				R,
				Vector3.one * 0.28,
				on(t.Y * 0.42, front - 0.04, s * t.X * 0.36),
				GOLD,
				METAL
			)
		end
	end
	function make.quiver(p)
		local lean = on(0.15, back + 0.3) * CFrame.Angles(0, 0, -0.45)
		add(chest, C, Vector3.new(1.6, 0.55, 0.55), lean * UP, p.color, FABRIC)
		for i = -1, 1 do
			add(chest, B, Vector3.new(0.07, 0.9, 0.07), lean * CFrame.new(i * 0.14, 1.0, 0), WHITE)
			add(
				chest,
				B,
				Vector3.new(0.2, 0.26, 0.05),
				lean * CFrame.new(i * 0.14, 1.4, 0),
				hue(0.3 + i * 0.2)
			)
		end
	end
	function make.blades(p)
		for _, s in { -1, 1 } do
			local lean = on(0.1, back + 0.2) * CFrame.Angles(0, 0, s * 0.62)
			add(chest, B, Vector3.new(0.2, 2.3, 0.09), lean, p.color, METAL)
			add(chest, B, Vector3.new(0.56, 0.12, 0.16), lean * CFrame.new(0, 1.2, 0), GOLD, METAL)
			add(chest, B, Vector3.new(0.16, 0.55, 0.16), lean * CFrame.new(0, 1.5, 0), INK)
		end
	end
	function make.fish(p)
		local lean = on(0, back + 0.22) * CFrame.Angles(0, 0, 0.7)
		add(chest, B, Vector3.new(0.6, 1.7, 0.24), lean, p.color, METAL)
		add(
			chest,
			B,
			Vector3.new(0.3, 1.6, 0.27),
			lean * CFrame.new(0.2, 0, 0),
			rgb(52, 84, 120),
			METAL
		)
		add(
			chest,
			B,
			Vector3.new(0.85, 0.34, 0.16),
			lean * CFrame.new(0, -1.0, 0),
			rgb(52, 84, 120),
			METAL
		)
		add(chest, R, Vector3.one * 0.17, lean * CFrame.new(-0.1, 0.62, 0.12), INK)
	end
	function make.key(p)
		add(chest, C, Vector3.new(0.7, 0.18, 0.18), on(0, back + 0.35) * ALONG, p.color, METAL)
		for _, s in { -1, 1 } do
			add(
				chest,
				C,
				Vector3.new(0.14, 0.7, 0.7),
				on(0, back + 0.72, s * 0.36) * ALONG,
				p.color,
				METAL
			)
		end
	end
	function make.balloons(p)
		for i, c in { p.color, rgb(255, 212, 74), rgb(134, 200, 246) } do
			local x = (i - 2) * 0.85
			add(
				chest,
				R,
				Vector3.new(1.15, 1.15, 1.15),
				on(3.6 + (i % 2) * 0.5, back + 0.5, x),
				c,
				SMOOTH,
				0.1
			)
			add(
				chest,
				B,
				Vector3.new(0.04, 3, 0.04),
				on(1.7, back + 0.4, x * 0.5) * CFrame.Angles(0, 0, -x * 0.13),
				WHITE
			)
		end
	end
	function make.shell(p)
		add(chest, R, Vector3.one * 2.5, on(-0.1, back + 0.25), p.color)
		for i = 0, 6 do
			local a = i / 6 * math.pi * 2
			local r = if i == 6 then 0 else 0.68
			add(
				chest,
				C,
				Vector3.new(0.14, 0.62, 0.62),
				on(-0.1 + math.sin(a) * r, back + (if i == 6 then 1.48 else 1.27), math.cos(a) * r)
					* ALONG,
				GOLD,
				METAL
			)
		end
	end
	function make.spikes(p)
		for i = 0, 3 do
			add(
				chest,
				B,
				Vector3.new(0.18, 0.5, 0.5),
				on(t.Y * 0.42 - i * 0.48, back + 0.12) * CFrame.Angles(math.rad(45), 0, 0),
				p.color
			)
		end
		for i = 0, 1 do
			add(
				head,
				B,
				Vector3.new(0.18, 0.46, 0.46),
				on(top - i * 0.45, wide * (0.18 + i * 0.3)) * CFrame.Angles(math.rad(45), 0, 0),
				p.color
			)
		end
	end
	function make.fin(p)
		add(
			chest,
			B,
			Vector3.new(0.2, 0.95, 0.95),
			on(0.25, back + 0.2) * CFrame.Angles(math.rad(38), 0, 0),
			p.color
		)
		add(
			head,
			B,
			Vector3.new(0.18, 0.7, 0.7),
			on(top + 0.1, 0.1) * CFrame.Angles(math.rad(38), 0, 0),
			p.color
		)
	end
	function make.tail(p)
		local n = if p.style == "dino" then 6 else 5
		for i = 0, n - 1 do
			local d = if p.style == "fox"
				then 0.4 + math.sin((i + 0.5) / n * math.pi) * 0.75
				elseif p.style == "dino" then 1.15 - i * 0.18
				else 0.3
			local y = if p.style == "dino" then -0.15 - i * 0.12 else i * i * 0.1
			local last = i == n - 1 and p.style == "fox"
			add(
				hips,
				R,
				Vector3.one * d,
				on(y, l.Z / 2 + 0.15 + i * 0.36),
				if last then WHITE else p.color
			)
		end
	end
	function make.wings(p)
		local style = p.style or "bird"
		for _, s in { -1, 1 } do
			local root = on(t.Y * 0.18, back + 0.16, s * 0.25)
			if style == "bee" then
				for i = 0, 1 do
					add(chest, R, Vector3.one * 0.3, root, p.color)
					add(
						chest,
						C,
						Vector3.new(0.07, 1.7 - i * 0.6, 1.7 - i * 0.6),
						root
							* CFrame.Angles(0, s * -0.45, 0)
							* CFrame.new(s * (0.95 - i * 0.1), 0.35 - i * 1.0, 0)
							* ALONG,
						p.color,
						GLASS,
						0.35
					)
				end
			elseif style == "butterfly" or style == "galaxy" then
				local big = if style == "galaxy" then 1.45 else 1.1
				for i = 0, 6 do
					local a = math.rad(-52 + i * 19)
					local len = (if i > 2 then 2.6 else 1.7) * big
					local c = if style == "galaxy"
						then hue(0.55 + i * 0.07)
						else p.color:Lerp(WHITE, i * 0.08)
					add(
						chest,
						B,
						Vector3.new(len, 0.5 * big, 0.08),
						root
							* CFrame.Angles(0, -s * 0.42, 0)
							* CFrame.Angles(0, 0, s * a)
							* CFrame.new(s * len / 2, 0, 0),
						c,
						NEON,
						0.22
					)
					add(
						chest,
						R,
						Vector3.one * 0.26 * big,
						root
							* CFrame.Angles(0, -s * 0.42, 0)
							* CFrame.Angles(0, 0, s * a)
							* CFrame.new(s * len, 0, 0),
						GOLD,
						NEON
					)
				end
			elseif style == "dragon" then
				for i = 0, 3 do
					local a = math.rad(48 - i * 26)
					local len = 3.1 - i * 0.42
					local lean = root * CFrame.Angles(0, -s * 0.4, 0) * CFrame.Angles(0, 0, s * a)
					add(
						chest,
						B,
						Vector3.new(len, 0.16, 0.16),
						lean * CFrame.new(s * len / 2, 0, 0),
						GOLD,
						METAL
					)
					add(
						chest,
						B,
						Vector3.new(len * 0.86, 0.72, 0.07),
						lean * CFrame.new(s * len * 0.45, -0.36, 0),
						p.color:Lerp(INK, i * 0.1),
						SMOOTH,
						0.08
					)
				end
			else
				-- 깃털(새, 나뭇잎)
				for i = 0, 7 do
					local a = math.rad(62 - i * 15)
					local len = 2.9 - i * 0.24
					add(
						chest,
						B,
						Vector3.new(len, 0.36, 0.1),
						root
							* CFrame.Angles(0, -s * (0.36 + i * 0.015), 0)
							* CFrame.Angles(0, 0, s * a)
							* CFrame.new(s * len / 2, 0, i * 0.02),
						p.color:Lerp(
							if style == "leaf" then WHITE else dark(p.color, 0.5),
							(i % 3) * 0.16
						),
						if outfit.grade >= 4 then NEON else SMOOTH,
						if outfit.grade >= 4 then 0.12 else 0
					)
				end
			end
		end
	end
	-- ── 머리 ──
	function make.cap(p)
		local brim = p.second or p.color
		disc(head, top - 0.05, wide * 1.12, 0.42, p.color, FABRIC)
		add(head, R, Vector3.one * wide * 1.02, on(top - 0.12), p.color, FABRIC)
		add(
			head,
			B,
			Vector3.new(wide * 0.95, 0.09, 0.62),
			on(top - 0.2, -wide * 0.72),
			brim,
			FABRIC
		)
	end
	function make.bucket(p)
		disc(head, top + 0.12, wide * 1.06, 0.5, p.color, FABRIC)
		disc(head, top - 0.14, wide * 1.28, 0.14, p.color, FABRIC)
		disc(head, top - 0.26, wide * 1.5, 0.12, p.color, FABRIC)
	end
	function make.beanie(p)
		add(head, R, Vector3.one * wide * 1.16, on(top - 0.16), p.color, FABRIC)
		disc(head, top - 0.24, wide * 1.2, 0.26, p.second or p.color, FABRIC)
		add(head, R, Vector3.one * 0.42, on(top + 0.5), p.second or WHITE, FABRIC)
	end
	function make.beret(p)
		disc(head, top + 0.06, wide * 1.36, 0.28, p.color, FABRIC, CFrame.Angles(0, 0, 0.16))
		add(head, B, Vector3.new(0.08, 0.2, 0.08), on(top + 0.28), p.color)
	end
	function make.nightcap(p)
		cone(head, top - 0.16, wide * 1.1, 1.3, 5, p.color, 0.7)
		disc(head, top - 0.18, wide * 1.18, 0.2, WHITE, FABRIC)
		add(head, R, Vector3.one * 0.36, on(top + 1.1, 0, 0.72), WHITE, FABRIC)
	end
	function make.straw(p)
		disc(head, top - 0.1, wide * 2.0, 0.1, p.color, FABRIC)
		disc(head, top + 0.12, wide * 1.06, 0.44, p.color, FABRIC)
		disc(head, top - 0.02, wide * 1.1, 0.14, rgb(196, 70, 60), FABRIC)
	end
	function make.cowboy(p)
		disc(head, top - 0.08, wide * 1.9, 0.1, p.color, FABRIC)
		disc(head, top + 0.2, wide * 1.02, 0.6, p.color, FABRIC)
		disc(head, top + 0.02, wide * 1.06, 0.13, INK, FABRIC)
		for _, s in { -1, 1 } do
			add(
				head,
				B,
				Vector3.new(0.1, 0.34, wide * 1.3),
				on(top + 0.06, 0, s * wide * 0.88) * CFrame.Angles(0, 0, -s * 0.35),
				p.color,
				FABRIC
			)
		end
	end
	function make.tophat(p)
		disc(head, top - 0.02, wide * 1.6, 0.1, p.color, FABRIC)
		disc(head, top + 0.5, wide * 0.96, 0.95, p.color, FABRIC)
		disc(head, top + 0.14, wide * 1.0, 0.2, p.second or WHITE, FABRIC)
	end
	function make.gat(p)
		-- 갓: 넓은 양태와 높은 대우, 갓끈
		add(head, C, Vector3.new(0.06, wide * 2.5, wide * 2.5), on(top) * UP, p.color, SMOOTH, 0.18)
		disc(head, top + 0.42, wide * 0.86, 0.8, p.color, SMOOTH)
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				add(
					head,
					R,
					Vector3.one * 0.12,
					on(top - 0.25 - i * 0.24, -0.05, s * wide * 0.52),
					if i % 2 == 0 then rgb(206, 120, 70) else INK
				)
			end
		end
	end
	function make.chef(p)
		disc(head, top + 0.06, wide * 1.04, 0.34, p.color, FABRIC)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			add(
				head,
				R,
				Vector3.one * 0.72,
				on(top + 0.5, math.sin(a) * 0.36, math.cos(a) * 0.36),
				p.color,
				FABRIC
			)
		end
		add(head, R, Vector3.one * 0.85, on(top + 0.66), p.color, FABRIC)
	end
	function make.helmet(p)
		add(head, R, Vector3.one * wide * 1.24, on(top - 0.16), p.color)
		disc(head, top - 0.22, wide * 1.3, 0.12, p.second or p.color)
		add(head, B, Vector3.new(0.24, 0.16, wide * 1.2), on(top + 0.4), p.second or WHITE)
	end
	function make.bubblehelm(p)
		add(head, R, Vector3.one * wide * 1.85, on(0.08), p.color, GLASS, 0.72)
		disc(head, -top + 0.02, wide * 1.4, 0.22, rgb(204, 212, 226), METAL)
	end
	function make.witch(p)
		disc(head, top - 0.06, wide * 2.0, 0.1, p.color, FABRIC)
		cone(head, top - 0.04, wide * 1.06, 1.9, 7, p.color, 0.5)
		disc(head, top + 0.1, wide * 1.12, 0.2, p.second or GOLD, METAL)
	end
	function make.pirate(p)
		disc(head, top + 0.04, wide * 1.06, 0.4, p.color, FABRIC)
		add(
			head,
			B,
			Vector3.new(wide * 1.9, 0.7, 0.14),
			on(top + 0.2, -wide * 0.52) * CFrame.Angles(0.2, 0, 0),
			p.color,
			FABRIC
		)
		add(
			head,
			B,
			Vector3.new(wide * 1.9, 0.08, 0.17),
			on(top + 0.55, -wide * 0.46),
			p.second or GOLD,
			METAL
		)
		add(head, R, Vector3.one * 0.32, on(top + 0.22, -wide * 0.62), WHITE)
	end
	function make.crown(p)
		disc(head, top + 0.02, wide * 1.0, 0.24, p.color, METAL)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local tip = on(top + 0.3, math.sin(a) * wide * 0.44, math.cos(a) * wide * 0.44)
			add(head, B, Vector3.new(0.18, 0.44, 0.18), tip, p.color, METAL)
			add(head, R, Vector3.one * 0.2, tip * CFrame.new(0, 0.28, 0), hue(i / 8), NEON)
		end
	end
	function make.pumpkin(p)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			add(
				head,
				R,
				Vector3.new(0.95, 0.95, 0.95),
				on(top + 0.25, math.sin(a) * 0.36, math.cos(a) * 0.36),
				p.color
			)
		end
		add(
			head,
			B,
			Vector3.new(0.18, 0.5, 0.18),
			on(top + 0.85) * CFrame.Angles(0, 0, 0.2),
			rgb(66, 120, 60)
		)
	end
	function make.ears(p)
		for _, s in { -1, 1 } do
			local inner = p.color:Lerp(rgb(255, 170, 190), 0.6)
			if p.style == "rabbit" then
				add(
					head,
					B,
					Vector3.new(0.34, 1.35, 0.18),
					on(top + 0.6, 0, s * 0.3) * CFrame.Angles(0, 0, -s * 0.14),
					p.color,
					FABRIC
				)
				add(
					head,
					B,
					Vector3.new(0.18, 1.05, 0.05),
					on(top + 0.6, -0.1, s * 0.3) * CFrame.Angles(0, 0, -s * 0.14),
					inner,
					FABRIC
				)
			elseif p.style == "bear" then
				add(
					head,
					C,
					Vector3.new(0.24, 0.58, 0.58),
					on(top + 0.14, 0, s * wide * 0.4) * ALONG,
					p.color,
					FABRIC
				)
				add(
					head,
					C,
					Vector3.new(0.26, 0.32, 0.32),
					on(top + 0.14, -0.03, s * wide * 0.4) * ALONG,
					inner,
					FABRIC
				)
			elseif p.style == "frog" then
				add(head, R, Vector3.one * 0.55, on(top + 0.14, -0.2, s * 0.36), p.color)
				add(head, R, Vector3.one * 0.38, on(top + 0.18, -0.33, s * 0.36), WHITE)
				add(head, R, Vector3.one * 0.18, on(top + 0.2, -0.5, s * 0.36), INK)
			elseif p.style == "chick" then
				add(
					head,
					B,
					Vector3.new(0.14, 0.5, 0.14),
					on(top + 0.2, 0, s * 0.09) * CFrame.Angles(0, 0, -s * 0.35),
					p.color
				)
			else
				-- 고양이, 여우: 세모 귀
				add(
					head,
					B,
					Vector3.new(0.44, 0.44, 0.2),
					on(top + 0.06, 0, s * wide * 0.36) * CFrame.Angles(0, 0, math.rad(45)),
					p.color,
					FABRIC
				)
				add(
					head,
					B,
					Vector3.new(0.26, 0.26, 0.22),
					on(top + 0.08, -0.03, s * wide * 0.36) * CFrame.Angles(0, 0, math.rad(45)),
					inner,
					FABRIC
				)
			end
		end
	end
	function make.antlers(p)
		for _, s in { -1, 1 } do
			local lean = on(top + 0.35, 0, s * 0.4) * CFrame.Angles(0, 0, -s * 0.45)
			add(head, B, Vector3.new(0.15, 1.1, 0.15), lean, p.color)
			for i = 0, 2 do
				add(
					head,
					B,
					Vector3.new(0.12, 0.55, 0.12),
					lean * CFrame.new(s * 0.2, -0.05 + i * 0.3, 0) * CFrame.Angles(0, 0, -s * 0.9),
					p.color
				)
			end
		end
	end
	function make.antenna(p)
		for _, s in { -1, 1 } do
			add(
				head,
				B,
				Vector3.new(0.08, 0.7, 0.08),
				on(top + 0.28, -0.1, s * 0.28) * CFrame.Angles(0, 0, -s * 0.3),
				p.color
			)
			add(
				head,
				R,
				Vector3.one * 0.27,
				on(top + 0.65, -0.1, s * 0.4),
				if p.color == INK then GOLD else p.color,
				NEON
			)
		end
	end
	function make.horn(p)
		cone(head, top - 0.05, 0.42, 1.1, 5, p.color)
	end
	function make.halo(p)
		hoop(
			head,
			on(top + 0.75) * CFrame.Angles(math.rad(90), 0, 0),
			0.85,
			0.12,
			14,
			1.2,
			function(k)
				return p.color:Lerp(WHITE, 0.4 * math.abs(k * 2 - 1))
			end
		)
	end
	function make.plume(p)
		for i = 0, 4 do
			add(
				head,
				B,
				Vector3.new(0.26, 1.3 - i * 0.1, 0.09),
				on(top + 0.6 - i * 0.05, 0.25 + i * 0.2) * CFrame.Angles(0.35 + i * 0.25, 0, 0),
				p.color:Lerp(GOLD, i * 0.18),
				NEON
			)
		end
	end
	function make.ribbon(p)
		for _, s in { -1, 1 } do
			add(
				head,
				B,
				Vector3.new(0.5, 0.4, 0.17),
				on(top + 0.02, 0, wide * 0.28 + s * 0.27) * CFrame.Angles(0, 0, s * 0.35),
				p.color,
				FABRIC
			)
		end
		add(
			head,
			R,
			Vector3.one * 0.22,
			on(top + 0.02, -0.05, wide * 0.28),
			dark(p.color, 0.2),
			FABRIC
		)
	end
	function make.bun(p)
		add(head, R, Vector3.one * 0.6, on(top + 0.1, 0.1), rgb(70, 46, 36))
		disc(head, top - 0.05, 0.62, 0.12, p.color, FABRIC)
	end
	function make.flower(p)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			add(
				head,
				R,
				Vector3.one * 0.26,
				on(top * 0.5 + math.sin(a) * 0.19, -0.1 + math.cos(a) * 0.19, wide * 0.53),
				p.color
			)
		end
		add(head, R, Vector3.one * 0.2, on(top * 0.5, -0.1, wide * 0.58), GOLD)
	end
	function make.flowercrown(p)
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2
			add(
				head,
				R,
				Vector3.one * 0.32,
				on(top - 0.12, math.sin(a) * wide * 0.52, math.cos(a) * wide * 0.52),
				if i % 3 == 0 then WHITE elseif i % 3 == 1 then p.color else GOLD
			)
		end
		disc(head, top - 0.14, wide * 1.02, 0.12, rgb(86, 150, 80), FABRIC)
	end
	function make.candy(p)
		add(head, C, Vector3.new(0.2, 0.8, 0.8), on(top + 0.3, 0, -wide * 0.3) * ALONG, p.color)
		add(head, C, Vector3.new(0.22, 0.45, 0.45), on(top + 0.3, 0, -wide * 0.3) * ALONG, WHITE)
	end
	function make.band(p)
		disc(head, top - 0.24, wide * 1.06, 0.2, p.color, FABRIC)
	end
	function make.bandana(p)
		disc(head, top - 0.22, wide * 1.08, 0.24, p.color, FABRIC)
		for _, s in { -1, 1 } do
			add(
				head,
				B,
				Vector3.new(0.18, 0.08, 0.7),
				on(top - 0.3, wide * 0.8, s * 0.12) * CFrame.Angles(-0.3, s * 0.2, 0),
				p.color,
				FABRIC
			)
		end
	end
	function make.hoodie(p)
		add(
			chest,
			R,
			Vector3.new(1.2, 1.2, 1.2),
			on(t.Y * 0.42, back + 0.1),
			dark(p.color, 0.1),
			FABRIC
		)
		for _, s in { -1, 1 } do
			add(chest, B, Vector3.new(0.05, 0.5, 0.05), on(t.Y * 0.2, front - 0.06, s * 0.2), WHITE)
		end
	end
	function make.glasses(p)
		for _, s in { -1, 1 } do
			add(
				head,
				C,
				Vector3.new(0.06, 0.4, 0.4),
				on(0.1, -h.Z / 2 - 0.05, s * 0.25) * ALONG,
				p.color
			)
			add(
				head,
				C,
				Vector3.new(0.07, 0.3, 0.3),
				on(0.1, -h.Z / 2 - 0.06, s * 0.25) * ALONG,
				rgb(196, 226, 246),
				GLASS,
				0.4
			)
		end
		add(head, B, Vector3.new(0.14, 0.06, 0.06), on(0.12, -h.Z / 2 - 0.06), p.color)
	end
	function make.goggles(p)
		disc(head, top - 0.24, wide * 1.06, 0.16, INK, FABRIC)
		for _, s in { -1, 1 } do
			add(
				head,
				C,
				Vector3.new(0.2, 0.44, 0.44),
				on(top - 0.2, -wide * 0.52, s * 0.26) * ALONG,
				INK
			)
			add(
				head,
				C,
				Vector3.new(0.22, 0.32, 0.32),
				on(top - 0.2, -wide * 0.53, s * 0.26) * ALONG,
				p.color,
				NEON,
				0.1
			)
		end
	end
	function make.visor(p)
		add(head, B, Vector3.new(wide * 1.02, 0.28, 0.18), on(0.12, -h.Z / 2 - 0.02), p.color, NEON)
		disc(head, 0.12, wide * 1.05, 0.2, INK, METAL)
	end
	function make.headphones(p)
		for _, s in { -1, 1 } do
			add(head, C, Vector3.new(0.24, 0.58, 0.58), on(0.02, 0, s * wide * 0.54), p.color)
			add(head, B, Vector3.new(0.12, 0.72, 0.2), on(top * 0.72, 0, s * wide * 0.53), INK)
		end
		add(head, B, Vector3.new(wide * 1.12, 0.12, 0.2), on(top + 0.14), INK)
	end
	function make.mask(p)
		-- 하회탈: 옆머리에 비스듬히 건 웃는 탈
		local tilt = on(top - 0.1, -wide * 0.3, wide * 0.5) * CFrame.Angles(0, -0.7, -0.2)
		add(head, R, Vector3.new(0.9, 0.9, 0.9), tilt, p.color)
		for _, s in { -1, 1 } do
			add(
				head,
				B,
				Vector3.new(0.24, 0.05, 0.08),
				tilt * CFrame.new(s * 0.18, 0.1, -0.42) * CFrame.Angles(0, 0, -s * 0.3),
				INK
			)
			add(
				head,
				R,
				Vector3.one * 0.14,
				tilt * CFrame.new(s * 0.26, -0.08, -0.36),
				rgb(224, 110, 90)
			)
		end
		add(
			head,
			B,
			Vector3.new(0.34, 0.08, 0.08),
			tilt * CFrame.new(0, -0.22, -0.38),
			rgb(170, 50, 50)
		)
	end
	function make.ribbons(p)
		eachLimb({ "LeftLowerArm", "RightLowerArm" }, function(a)
			for i = 0, 3 do
				add(
					a,
					B,
					Vector3.new(0.3, 0.55, 0.08),
					on(-a.Size.Y * 0.4 - i * 0.45, 0.05 * i) * CFrame.Angles(i * 0.12, 0, 0),
					if i % 2 == 0 then p.color else WHITE,
					FABRIC
				)
			end
		end)
	end
	-- ── 기운 ──
	function make.crystal(p)
		for _, s in { -1, 1 } do
			for i = 0, 2 do
				add(
					chest,
					B,
					Vector3.new(0.26, 1.0 - i * 0.2, 0.26),
					on(t.Y * 0.5 - i * 0.2, back + 0.2 + i * 0.12, s * (0.35 + i * 0.35))
						* CFrame.Angles(0.4, 0, -s * (0.3 + i * 0.3)),
					p.color:Lerp(WHITE, 0.25),
					NEON,
					0.12
				)
			end
		end
	end
	function make.orbs(p)
		for i = 0, 4 do
			local _, w = add(
				chest,
				R,
				Vector3.one * (0.34 + (i % 2) * 0.14),
				CFrame.identity,
				p.color:Lerp(hue(i / 5), 0.35),
				NEON
			)
			spin(
				w,
				on(0) * CFrame.Angles(math.rad(80), 0, 0),
				i / 5 * math.pi * 2,
				CFrame.new(2.5, 0, 0),
				1.5
			)
		end
	end

	for _, piece in outfit.pieces do
		local fn = make[piece.kind]
		if fn then
			fn(piece)
		else
			warn("[ro] outfit piece missing:", piece.kind)
		end
	end

	-- 등급의 기운: 희귀 반짝임, 영웅 빛, 전설 짙은 기운, 신화 무지개
	local g = outfit.grade
	if g >= 2 then
		local tint = ({
			[2] = rgb(140, 200, 255),
			[3] = rgb(200, 150, 255),
			[4] = rgb(255, 214, 110),
			[5] = rgb(255, 150, 214),
			[6] = rgb(130, 244, 224),
		})[g]
		local spark = Instance.new("ParticleEmitter")
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Rate = ({ [2] = 2, [3] = 7, [4] = 16, [5] = 30, [6] = 22 })[g]
		spark.Lifetime = NumberRange.new(0.7, 1.5)
		spark.Speed = NumberRange.new(0.5, 2)
		spark.SpreadAngle = Vector2.new(180, 180)
		spark.LightEmission = 0.7
		spark.Size = NumberSequence.new(0.14 + g * 0.05, 0)
		spark.Color = if g == 5
			then ColorSequence.new({
				ColorSequenceKeypoint.new(0, hue(0.9)),
				ColorSequenceKeypoint.new(0.4, hue(0.14)),
				ColorSequenceKeypoint.new(0.7, hue(0.45)),
				ColorSequenceKeypoint.new(1, hue(0.7)),
			})
			else ColorSequence.new(tint, WHITE)
		local cloud = add(chest, B, Vector3.new(3, 5, 3), on(-0.6), tint, SMOOTH, 1)
		spark.Parent = cloud
		if g >= 3 then
			local light = Instance.new("PointLight")
			light.Color = tint
			light.Range = 5 + g * 2
			light.Brightness = 0.25 + g * 0.12
			light.Parent = cloud
		end
		if g >= 4 then
			local foot = limb("LeftFoot")
			local floor = if foot
				then hips.CFrame:PointToObjectSpace(foot.Position).Y - foot.Size.Y / 2 + 0.18
				else -2
			-- 발밑의 도는 무늬
			hoop(hips, on(floor) * CFrame.Angles(math.rad(90), 0, 0), 2.0, 0.1, 16, 0.9, function(k)
				return if g >= 5 then hue(k) else tint:Lerp(WHITE, 0.5 * math.abs(k * 2 - 1))
			end)
			if g >= 5 then
				hoop(
					hips,
					on(floor + 0.1) * CFrame.Angles(math.rad(90), 0, 0),
					2.6,
					0.14,
					8,
					-1.4,
					function(k)
						return hue(k + 0.5)
					end
				)
			end
		end
	end
	model.Parent = char
end

return OutfitModel
