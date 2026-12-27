--!strict
-- 실측 외관을 손으로 짓기 위한 도구. 공용 상가 키트가 만든 외장을 걷어 내고(실내·출입문은 남긴다)
-- 건물 면 좌표(미터)로 벽·창·간판을 붙인다.
--
-- 면 좌표: u = 그 면을 마주 보고 선 사람의 오른쪽, v = 지면에서 위, w = 벽에서 바깥쪽.

local CollectionService = game:GetService("CollectionService")

local MaterialSpecs = require(script.Parent.Parent.Parent.Data.MaterialSpecs)
local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local Dress = {}

local SPM = Config.StudsPerMeter
local BACK = Enum.NormalId.Back -- 부품의 +Z = 벽 바깥쪽
local NIGHT_SIGN_TAG = "NightSign"

local SPEC_BY_NAME: { [string]: any } = {}
for _, spec in MaterialSpecs.list() do
	SPEC_BY_NAME[(spec :: any).name] = spec
end

export type Face = {
	cf: CFrame, -- 원점 = 면 아래 가운데(지면)
	width: number,
	parent: Instance,
}
export type Hole = { u0: number, u1: number, v0: number, v1: number }
export type Building = {
	model: Model,
	folder: Folder,
	front: Face,
	right: Face,
	left: Face,
	back: Face,
	W: number,
	D: number,
	doorU: number?,
}

-- 남길 것: 실내(Shop·Shell·가구), 출입문, 충돌체. 걷어 낼 것만 적는다.
local STRIP_FOLDERS = {
	"FacadeRelief",
	"Scene1Shopfront",
	"Scene1Signs",
	"ShopfrontDepth",
	"^Window_",
	"^PitchedRoof",
	"^WindowGrid",
	"RoofRelief",
	"^Balcony$",
}
local STRIP_PARTS = {
	"^Body$",
	"^GroundBody$",
	"^CorniceTrim",
	"^Parapet",
	"^RoofCap",
	"^FloorBand",
	"^StoneFrame",
	"^StoneRevealBand",
	"^Storefront",
	"^WoodSlat",
	"^Mullion",
	"^WindowBand",
	"^InteriorBacking",
	"^RoomHint",
	"^GroundFiller",
	"^ACPipeCover",
	"^DrainPipe",
	"^ElectricMeter",
	"^RoadCone",
	"^AddressPlate",
	"^Spire",
	"^Stairwell",
	"^StairInterior",
	"^PanelJoint",
	"^GasPipe",
	"^GasMeter",
	"^Deck",
	"^WallAC",
}

local function matches(name: string, patterns: { string }): boolean
	for _, p in patterns do
		if string.find(name, p) then
			return true
		end
	end
	return false
end

-- everything = 실내가 없는 건물: 키트 부품을 모두 걷어 낸다.
-- mirrorDoor = 실물 출입문이 키트와 반대쪽일 때 문과 충돌체를 좌우로 뒤집는다.
-- doorAt = 실물 출입문 자리(앞면 u). 문을 옮기고 양옆 충돌체를 다시 잰다.
local PILOTI_M = 3.4 -- 필로티 층 높이(본체 바닥에서 땅까지)

function Dress.open(
	model: Model,
	opts: {
		everything: boolean?,
		mirrorDoor: boolean?,
		doorAt: number?,
		noRoofGear: boolean?,
		pilotiFacing: Vector3?, -- 가게 앞면이 없는 필로티 건물: 정면이 보는 쪽
	}
): Building?
	-- 단층 건물에는 Body 가 없다: 바닥판이 건물 크기를 준다
	local body = model:FindFirstChild("Body") or model:FindFirstChild("ShopFloor")
	local mark = model:FindFirstChild("Storefront_1") or model:FindFirstChild("ShellFrontHeader")
	if not body or not body:IsA("BasePart") then
		return nil
	end
	local toFront = opts.pilotiFacing
	if mark and mark:IsA("BasePart") then
		toFront = mark.Position - body.Position
	end
	if not toFront then
		return nil
	end
	local floorPart = model:FindFirstChild("ShopFloor") or model:FindFirstChild("GroundBody")
	local base = body.Position.Y - body.Size.Y / 2
	if floorPart and floorPart:IsA("BasePart") then
		base = floorPart.Position.Y - floorPart.Size.Y / 2
	end
	if opts.pilotiFacing and not floorPart then
		base -= PILOTI_M * SPM
	end
	local side = math.sign(body.CFrame:VectorToObjectSpace(toFront).Z)
	local n = body.CFrame.ZVector * side
	local u = (-n):Cross(Vector3.yAxis)
	local origin = Vector3.new(body.Position.X, base, body.Position.Z)
	local frame = CFrame.fromMatrix(origin, u, Vector3.yAxis, n)
	local W, D = body.Size.X / SPM, body.Size.Z / SPM

	local doorU: number? = nil
	local door = model:FindFirstChild("EntranceDoorGlass")
	if door and door:IsA("BasePart") then
		local at = frame:PointToObjectSpace(door.Position).X / SPM
		doorU = if opts.mirrorDoor then -at else at
	end

	local shift = if opts.doorAt and doorU then opts.doorAt - doorU else nil
	if shift then
		doorU = opts.doorAt
	end
	for _, d in model:GetChildren() do
		if shift and d:IsA("BasePart") then
			local rel = frame:ToObjectSpace(d.CFrame)
			if string.find(d.Name, "^Entrance") then
				d.CFrame = frame * (CFrame.new(shift * SPM, 0, 0) * rel)
			elseif string.find(d.Name, "^StorefrontCollider") then
				-- 문에서 먼 끝은 그대로, 문 쪽 끝만 따라 옮긴다
				local s = if rel.X < (doorU :: number - shift) * SPM then -1 else 1
				local far = rel.X + s * d.Size.X / 2
				local near = rel.X - s * d.Size.X / 2 + shift * SPM
				if (far - near) * s > 0.2 then
					d.Size = Vector3.new(math.abs(far - near), d.Size.Y, d.Size.Z)
					d.CFrame = frame * (CFrame.new((far + near) / 2, rel.Y, rel.Z) * rel.Rotation)
				else
					d:Destroy()
					continue
				end
			end
		end
		local gone = opts.everything
			or (d:IsA("BasePart") and d.Name ~= "StorefrontCollider_1" and d.Name ~= "StorefrontCollider_2" and matches(
				d.Name,
				STRIP_PARTS
			))
			or (not d:IsA("BasePart") and matches(d.Name, STRIP_FOLDERS))
			or (opts.noRoofGear and (d.Name == "StairPenthouse" or d.Name == "WaterTank"))
		if gone and (d:IsA("BasePart") or d:IsA("Model") or d:IsA("Folder")) then
			d:Destroy()
		elseif
			opts.mirrorDoor
			and d:IsA("BasePart")
			and (string.find(d.Name, "^Entrance") or string.find(d.Name, "^StorefrontCollider"))
		then
			local rel = frame:ToObjectSpace(d.CFrame)
			d.CFrame = frame * (CFrame.new(-rel.X, rel.Y, rel.Z) * rel.Rotation)
		end
	end

	-- 세부 부품은 DetailProps 안에 묶여 있다. 계량기·물받이 같은 옆벽 소품만 남긴다.
	local details = model:FindFirstChild("DetailProps")
	if details then
		for _, d in details:GetChildren() do
			if d.Name ~= "AlleyMicroDetails" and d.Name ~= "ACOutdoorUnit" then
				d:Destroy()
			end
		end
	end

	local folder = Instance.new("Folder")
	folder.Name = "Landmark"
	folder.Parent = model
	local function face(angle: number, width: number, depth: number): Face
		return {
			cf = frame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, depth / 2 * SPM),
			width = width,
			parent = folder,
		}
	end
	return {
		model = model,
		folder = folder,
		front = face(0, W, D),
		right = face(math.pi / 2, D, W),
		left = face(-math.pi / 2, D, W),
		back = face(math.pi, W, D),
		W = W,
		D = D,
		doorU = doorU,
	}
end

export type Look = { color: Color3, family: string?, material: Enum.Material?, reflect: number? }

-- 유리는 실제 창처럼 어두운 회색에 가깝게: 하늘을 되비추면 파랗게 뜨므로 채도와 반사를 낮춘다
local GLASS_REFLECT = 0.4
local function glassTone(c: Color3): Color3
	local grey = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	return c:Lerp(Color3.new(grey, grey, grey), 0.55):Lerp(Color3.new(0.04, 0.045, 0.05), 0.4)
end

local function paint(p: BasePart, look: Look)
	local reflect = look.reflect or 0
	p.Color = if reflect > 0.05 then glassTone(look.color) else look.color
	local spec = if look.family then SPEC_BY_NAME[look.family] else nil
	if spec then
		p.Material = spec.BaseMaterial
		p.MaterialVariant = spec.variant or ""
	else
		p.Material = look.material or Enum.Material.SmoothPlastic
	end
	p.Reflectance = reflect * GLASS_REFLECT
end

-- 상자 하나. (u, v, w) = 중심
function Dress.box(
	f: Face,
	name: string,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	sw: number,
	look: Look,
	solid: boolean?
): Part
	local isShrub = sv >= 0.12
		and (
			look.material == Enum.Material.LeafyGrass
			or (
				look.material == Enum.Material.Grass
				and (
					string.find(name, "Shrub") ~= nil
					or string.find(name, "Bush") ~= nil
					or string.find(name, "Plant") ~= nil
					or string.find(name, "Hedge") ~= nil
				)
			)
		)
	if isShrub then
		-- BACKLOG F3: 구형 SpecialMesh 관목 대신 실제 1파트 PBR 소형 식생 메시를 배치한다.
		local cf = f.cf * CFrame.new(Vector3.new(u, v, w) * SPM)
		local centerM = cf.Position / SPM
		local lookVec = cf.LookVector
		local yawRad = math.atan2(-lookVec.X, -lookVec.Z)
		local placed = MeshTemplates.placeShrub(f.parent, {
			positionM = Vector3.new(centerM.X, centerM.Y - sv * 0.5, centerM.Z),
			sizeM = Vector3.new(su, sv, sw),
			yawRad = yawRad,
			color = look.color,
			role = "LandmarkShrub",
			name = name,
			canCollide = solid == true,
			castShadow = math.min(su, sv) > 0.35,
		})
		if placed then
			-- 호출자 호환용(예: DreamParkGate 의 leaf.Shape, Gangnam6 의 shrub.CastShadow) 비부착 더미 Part 반환
			local compat = Instance.new("Part")
			compat.Name = name
			compat.Anchored = true
			compat.Size = Vector3.new(su, sv, sw) * SPM
			compat.CFrame = cf
			return compat
		end
	end

	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CastShadow = math.min(su, sv) > 0.25 or sw > 0.4
	p.Size = Vector3.new(su, sv, sw) * SPM
	p.CFrame = f.cf * CFrame.new(Vector3.new(u, v, w) * SPM)
	paint(p, look)
	p.Parent = f.parent
	return p
end

-- 벽 한 겹(두께 t, 벽면 바깥으로). 구멍은 서로 겹치지 않고 왼쪽부터 차례로 적는다.
function Dress.wall(
	f: Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	t: number,
	look: Look,
	holes: { Hole }?
)
	local function slab(a: number, b: number, c: number, d: number)
		if b - a > 0.02 and d - c > 0.02 then
			Dress.box(f, name, (a + b) / 2, (c + d) / 2, t / 2, b - a, d - c, t, look)
		end
	end
	local at = u0
	for _, h in holes or {} do
		slab(at, h.u0, v0, v1)
		slab(h.u0, h.u1, v0, h.v0)
		slab(h.u0, h.u1, h.v1, v1)
		at = h.u1
	end
	slab(at, u1, v0, v1)
end

-- 창: 틀 + 유리 + 세로살(cols)·가로살(rows). 유리 이름은 NightLights 가 밤에 켜는 이름이다.
function Dress.window(
	f: Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3,
		glass: Color3?,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Color3?,
	}
)
	local w = opts.w or 0
	local fr: Look = { color = opts.frame, material = Enum.Material.Metal }
	Dress.box(f, "Frame", u, v, w + 0.04, su + 0.14, sv + 0.14, 0.08, fr)
	Dress.box(f, "WindowGlass", u, v, w + 0.075, su, sv, 0.03, {
		color = opts.glass or Color3.fromRGB(58, 92, 112),
		reflect = 0.18,
	})
	for i = 1, (opts.cols or 2) - 1 do
		Dress.box(
			f,
			"Mullion",
			u - su / 2 + su * i / (opts.cols or 2),
			v,
			w + 0.1,
			0.06,
			sv,
			0.05,
			fr
		)
	end
	for i = 1, (opts.rows or 1) - 1 do
		Dress.box(
			f,
			"Mullion",
			u,
			v - sv / 2 + sv * i / (opts.rows or 1),
			w + 0.1,
			su,
			0.05,
			0.05,
			fr
		)
	end
	if opts.sill then
		Dress.box(
			f,
			"Sill",
			u,
			v - sv / 2 - 0.11,
			w + 0.09,
			su + 0.3,
			0.09,
			0.18,
			{ color = opts.sill, family = "granite_panel" }
		)
	end
end

local function gui(
	p: BasePart,
	side: Enum.NormalId,
	wM: number,
	hM: number,
	build: (Frame, number) -> (),
	board: Color3?
)
	local k = math.min(500, 1000 / math.max(wM, hM))
	local g = Instance.new("SurfaceGui")
	g.Name = "Sign"
	g.Face = side
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(math.floor(wM * k), math.floor(hM * k))
	g.LightInfluence = 0.75
	-- 큰 간판은 먼 거리(약 224m)에서도 글자가 보인다
	g.MaxDistance = if math.max(wM, hM) >= 2 then 800 else 300
	g.ZOffset = 0.05
	local root = Instance.new("Frame")
	root.Name = if board then "NightBoard" else "Root"
	root.BorderSizePixel = 0
	if board then
		root.BackgroundColor3 = board
	end
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = g
	build(root, k)
	g.Parent = p
end

export type Label = {
	text: string, -- RichText 허용
	color: Color3,
	x: number?, -- 0..1 가운데
	y: number?,
	sx: number?,
	sy: number?,
	stroke: Color3?,
	thick: number?,
}

local function label(root: Frame, k: number, l: Label, hM: number)
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(l.x or 0.5, l.y or 0.5)
	t.Size = UDim2.fromScale(l.sx or 0.92, l.sy or 0.86)
	t.RichText = true
	t.Text = l.text
	t.TextScaled = true
	t.TextColor3 = l.color
	t.FontFace = Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
	local s = Instance.new("UIStroke")
	s.Color = l.stroke or l.color
	-- 획 두께는 글자 크기를 넘지 못한다: 작은 글씨가 뭉개지지 않게 글자 높이를 어림해 자른다
	local plain = string.gsub(l.text, "<[^>]+>", "")
	local rows, longest = 0, 1
	for row in string.gmatch(plain, "[^\n]+") do
		rows += 1
		longest = math.max(longest, utf8.len(row) or 1)
	end
	local em = (l.sy or 0.86) * hM / math.max(rows, 1)
	local canvas = root:FindFirstAncestorWhichIsA("SurfaceGui")
	if canvas then
		em = math.min(em, (l.sx or 0.92) * canvas.CanvasSize.X / k / (longest * 0.8))
	end
	s.Thickness = math.min(
		l.thick or math.min(0.02, hM * 0.03),
		em * (if l.stroke then 0.09 else 0.035)
	) * k
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	t.Parent = root
end

-- 판 위의 글자. board 가 없으면 벽에 바로 붙은 글자(투명 판).
-- 상가 Landmark 안의 간판은 NightSign 태그를 달아 NightLights 가 야간에 판과 글자를 점등한다.
function Dress.sign(
	f: Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	board: Color3?,
	labels: { Label },
	opts: { lit: boolean? }?
): Part
	local p = Dress.box(f, "LandmarkSign", u, v, w, su, sv, if board then 0.1 else 0.02, {
		color = board or Color3.new(1, 1, 1),
	})
	if not board then
		p.Transparency = 1
		p.CastShadow = false
	end
	p:SetAttribute("customSign", true)
	local isLit = if opts and opts.lit ~= nil
		then opts.lit
		else (
			f.parent.Name == "Landmark"
			and not (su <= 0.42 and sv <= 0.42)
			and not (v < 1.1 and w > 0.45)
		)
	local backlitBoard = if isLit then board else nil
	if isLit then
		CollectionService:AddTag(p, NIGHT_SIGN_TAG)
		if board then
			p:SetAttribute("NightBoard", true)
		end
	end
	gui(p, BACK, su, sv, function(root, k)
		for _, l in labels do
			label(root, k, l, sv)
		end
	end, backlitBoard)
	return p
end

-- 파란 건물번호판
function Dress.plate(f: Face, u: number, text: string)
	Dress.sign(
		f,
		u,
		1.9,
		0.18,
		0.3,
		0.3,
		Color3.fromRGB(28, 58, 104),
		{ { text = text, color = Color3.fromRGB(246, 246, 246) } },
		{ lit = false }
	)
end

-- 안이 들여다보이는 유리
function Dress.pane(
	f: Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	tint: Color3,
	t: number
): Part
	local p = Dress.box(f, "ShopPane", u, v, 0.05, su, sv, 0.03, {
		color = tint,
		material = Enum.Material.Glass,
		reflect = 0.08,
	})
	p.Transparency = t
	p.CastShadow = false
	return p
end

-- 박공지붕 두 면. f 는 박공(세모)이 보이는 면, run 은 그 면에서 안쪽으로 들어간 길이
function Dress.pitched(
	f: Face,
	span: number,
	run: number,
	v: number,
	rise: number,
	over: number,
	look: Look,
	ribStep: number?
)
	local a = math.atan2(rise, span / 2)
	local reach = span / 2 + over
	for _, s in { -1, 1 } do
		local at = f.cf
			* CFrame.new(
				Vector3.new(s * reach / 2, v + rise - reach / 2 * math.tan(a) + 0.07, -run / 2)
					* SPM
			)
			* CFrame.Angles(0, 0, -s * a)
		local slab =
			Dress.box(f, "RoofSlab", 0, 0, 0, reach / math.cos(a), 0.12, run + over * 2, look, true)
		slab.CFrame = at
		slab.CastShadow = true
		if ribStep then
			for w = -run / 2 - over + 0.05, run / 2 + over, ribStep do
				local rib = Dress.box(f, "RoofRib", 0, 0, 0, reach / math.cos(a), 0.05, 0.06, look)
				rib.CFrame = at * CFrame.new(0, 0.08 * SPM, w * SPM)
			end
		end
	end
end

-- 벽에서 튀어나온 세로 간판(양면). depth = 벽에서 나온 폭
function Dress.blade(
	f: Face,
	u: number,
	v: number,
	depth: number,
	height: number,
	board: Color3,
	labels: { Label }
): Part
	local p = Dress.box(f, "LandmarkBlade", u, v, 0.18 + depth / 2, 0.16, height, depth, {
		color = board,
	})
	p:SetAttribute("NightBoard", true)
	CollectionService:AddTag(p, NIGHT_SIGN_TAG)
	for _, side in { Enum.NormalId.Right, Enum.NormalId.Left } do
		gui(p, side, depth, height, function(root, k)
			for _, l in labels do
				label(root, k, l, depth)
			end
		end, board)
	end
	local steel: Look = { color = Color3.fromRGB(90, 92, 96), material = Enum.Material.Metal }
	for _, dv in { -height * 0.36, height * 0.36 } do
		Dress.box(f, "BladeArm", u, v + dv, 0.1, 0.05, 0.05, 0.2, steel)
	end
	return p
end

-- 빗면 천막: 벽 쪽이 높고 바깥이 낮다. 앞자락과 양옆 삼각 자락까지.
function Dress.awning(
	f: Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3
)
	local len = math.sqrt(out * out + drop * drop)
	local cloth: Look = { color = color, material = Enum.Material.Fabric }
	local p = Dress.box(f, "AwningCloth", u, v - drop / 2, out / 2, su, 0.04, len, cloth)
	p.CFrame = f.cf
		* CFrame.new(Vector3.new(u, v - drop / 2, out / 2) * SPM)
		* CFrame.Angles(math.atan2(drop, out), 0, 0)
	p.CastShadow = true
	Dress.box(f, "AwningValance", u, v - drop - 0.13, out, su, 0.28, 0.03, cloth)
	for _, s in { -1, 1 } do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "AwningSide"
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanTouch = false
		wedge.Size = Vector3.new(0.03, drop, out) * SPM
		wedge.CFrame = f.cf
			* CFrame.new(Vector3.new(u + s * su / 2, v - drop / 2, out / 2) * SPM)
			* CFrame.Angles(0, math.pi, 0)
		paint(wedge, cloth)
		wedge.Parent = f.parent
	end
end

-- 건물 덩어리(면 좌표 앞면 기준: 앞에서 안쪽으로 d0..d1)
function Dress.mass(
	f: Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	d0: number,
	d1: number,
	look: Look
): Part
	return Dress.box(
		f,
		name,
		(u0 + u1) / 2,
		(v0 + v1) / 2,
		-(d0 + d1) / 2,
		u1 - u0,
		v1 - v0,
		d1 - d0,
		look,
		true
	)
end

-- 앞면 왼쪽 모서리를 45도로 깎은 덩어리. 깎인 면의 좌표계를 돌려준다. c = 깎은 길이
function Dress.cutMass(
	f: Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	depth: number,
	c: number,
	look: Look
): Face
	Dress.mass(f, name, u0 + c, u1, v0, v1, 0, c, look)
	Dress.mass(f, name, u0, u1, v0, v1, c, depth, look)
	local prism = Instance.new("WedgePart")
	prism.Name = name
	prism.Anchored = true
	prism.CanTouch = false
	prism.Size = Vector3.new(v1 - v0, c, c) * SPM
	prism.CFrame = f.cf
		* CFrame.fromMatrix(
			Vector3.new(u0 + c / 2, (v0 + v1) / 2, -c / 2) * SPM,
			Vector3.yAxis,
			Vector3.zAxis,
			Vector3.xAxis
		)
	paint(prism, look)
	prism.Parent = f.parent
	return {
		cf = f.cf
			* CFrame.new(Vector3.new(u0 + c / 2, 0, -c / 2) * SPM)
			* CFrame.Angles(0, -math.pi / 4, 0),
		width = c * math.sqrt(2),
		parent = f.parent,
	}
end

-- 박공벽: 폭 su, 높이 rise 의 삼각형 벽(두께 t)
function Dress.gable(
	f: Face,
	name: string,
	v: number,
	su: number,
	rise: number,
	t: number,
	look: Look
)
	for _, s in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Anchored = true
		w.CanTouch = false
		w.Size = Vector3.new(t, rise, su / 2) * SPM
		w.CFrame = f.cf
			* CFrame.new(Vector3.new(s * su / 4, v + rise / 2, -t / 2) * SPM)
			* CFrame.Angles(0, -s * math.pi / 2, 0)
		paint(w, look)
		w.Parent = f.parent
	end
end

-- 골판 외벽의 가로 골
function Dress.ribs(
	f: Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	step: number,
	look: Look
)
	for i = 0, math.floor((v1 - v0) / step) - 1 do
		Dress.box(
			f,
			"Rib",
			(u0 + u1) / 2,
			v0 + (i + 0.5) * step,
			0.03,
			u1 - u0,
			step * 0.5,
			0.06,
			look
		)
	end
end

-- 여러 부품을 한 파트로 합친다(원래 부품은 없앤다). 합친 파트와 그 중심을 돌려준다.
function Dress.weld(pieces: { BasePart }, name: string, look: Look): (UnionOperation, CFrame)
	local first = table.remove(pieces, 1) :: BasePart
	local u = first:UnionAsync(pieces, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	first:Destroy()
	for _, p in pieces do
		p:Destroy()
	end
	u.Name = name
	u.UsePartColor = true
	paint(u, look)
	u.Anchored = true
	u.CanTouch = false
	return u, u.CFrame
end

-- 흰 말뚝 담 한 칸(길이 4.5m, 원점 = 바닥 가운데, 길이는 X 방향)
Dress.PICKET_PANEL = 4.5
function Dress.picketPanel(parent: Instance): (UnionOperation, CFrame)
	local PANEL = Dress.PICKET_PANEL
	local white = Color3.fromRGB(236, 238, 236)
	local pieces: { BasePart } = {}
	local function piece(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Color = white
		p.Parent = parent
		table.insert(pieces, p)
	end
	piece(Vector3.new(PANEL, 0.09, 0.05), Vector3.new(0, 0.95, 0))
	piece(Vector3.new(PANEL, 0.09, 0.05), Vector3.new(0, 0.35, 0))
	local count = 22
	for i = 1, count do
		piece(
			Vector3.new(0.1, if i % 11 == 0 then 1.4 else 1.22, 0.05),
			Vector3.new(-PANEL / 2 + (i - 0.5) * PANEL / count, 0.66, 0.045)
		)
	end
	return Dress.weld(pieces, "WhitePicketFence", { color = white })
end

-- 옥상 난간벽 네 면과 두겁돌
function Dress.parapet(b: Building, v: number, h: number, look: Look, coping: Color3)
	for _, f in { b.front, b.back, b.left, b.right } do
		local long = if f == b.front or f == b.back then f.width else f.width - 0.4
		Dress.box(f, "Parapet", 0, v + h / 2, -0.1, long, h, 0.2, look, true)
		Dress.box(
			f,
			"Coping",
			0,
			v + h + 0.04,
			-0.1,
			long + 0.08,
			0.08,
			0.32,
			{ color = coping, material = Enum.Material.Metal }
		)
	end
end

return Dress
