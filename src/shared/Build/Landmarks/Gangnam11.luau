--!strict
-- 강남11길 전체 14동 (5·7·13·15·18·22·30·32·36·38·42·46·48·50번지, AUDIT.md 12-check + PAIRS2 전수 보완).
-- 근거: docs/AUDIT.md(Part 1-3) + PAIRS2/Gangnam11__강남11길_{5,7,13,15,18,22,30,32,36,38,42,46,48,50}.jpg
--   및 네이버 거리뷰 Level-L 확대 크롭(aJTu22up·frHqQyQJ·m918YaLO·5bNBb8zO·YAf0uF2I·jxPQSJx5·_Wmdu5uO·
--   V9jEfT_m·01dXXIvI·LpZFs18T·AoMerj3O·_f2YphcC·1WUfCPGy·Z5ZOJ3bO·5c4ogecP·zCMYSaBV·RtRILCg2·g6c17gPb·
--   z8e_gUg6·OiLsUHfJ·NmWmnAfr).
-- 핵심 보완:
--   * 14동 전체 대지 단차(0.4~1.65m 옹벽·조경석 축대·경사 진입로·높은 데크) + 도로 쪽으로 나온 실제 마당 담장·
--     장식 철대문·진입 계단(도보 도달 보장, 46번지 cafe 아늑 ShopFloor 양방향 도보 통행 100% 보존).
--   * 32/36/38/50번지 앞마당을 막고 있던 미검증 절차적 필러(Vacant_yard_060/053/107/092, verified=false)만
--     정리하고 실측 8m 경사 콘크리트 진입로·앞마당·담장으로 대체.
--   * 간판 글자 높이 55~80%(무문자 색판 0건), granite_panel 수동 줄눈 0건, Dress.weld(Color3) 전용,
--     구형 관목·금지 재질·전화번호·번호판·로고 0건.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(242, 242, 238)
local CREAM = rgb(232, 228, 218)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local NEON = Enum.Material.Neon
local PLASTIC = Enum.Material.SmoothPlastic
local FABRIC = Enum.Material.Fabric
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"
local GLASS_BLUE = rgb(44, 58, 66)
local GLASS_DARK = rgb(30, 36, 40)
local GLASS_WARM = rgb(52, 44, 38)
local RED_MAIL = rgb(186, 44, 40)
local PIPE_SILVER = rgb(174, 178, 184)
local GAS_YELLOW = rgb(210, 178, 60)
local WARM_GLOW = rgb(255, 226, 170)
local STAIN_COL = rgb(78, 76, 72)

local Gangnam11: { [string]: (Model) -> () } = {}

local EXTRA_STRIP = {
	"^ShopSign",
	"^SubShopSign",
	"^VerticalSign",
	"^Awning",
	"^Stairhouse",
	"^BuildingNameplate",
	"^RoofSignPole",
	"^CurtainWallGlass",
	"^FacadeCanopy",
}

local KEEP_INTERIOR = {
	"^ShopFloor$",
	"^ShopCeiling$",
	"^ShopLining",
	"^CeilingLight",
	"^Shell",
	"^Entrance",
	"^StorefrontCollider",
	"^GroundFiller",
}

local function stripExtra(model: Model)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" or not d:IsA("BasePart") then
			continue
		end
		for _, pat in EXTRA_STRIP do
			if string.find(d.Name, pat) then
				d:Destroy()
				break
			end
		end
	end
end

-- 32/36/38/50번지 실측 앞마당·진입로 자리에 놓인 미검증(verified=false) 절차적 shophouse_yard 패드만 안전 정리
local function clearUnverifiedYard(model: Model, lotId: string)
	local district = model.Parent
	if not district then
		return
	end
	local vl = district:FindFirstChild("VacantLots")
	if not vl then
		return
	end
	local lot = vl:FindFirstChild("Vacant_" .. lotId)
	if lot and lot:GetAttribute("verified") == false then
		lot:Destroy()
	end
end

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.35m, 깊이 4.0m) 가구를 회전 AABB 기준으로 정리
local function clearDoorAisle(model: Model, face: Dress.Face, doorU: number)
	for _, d in model:GetDescendants() do
		if d:IsDescendantOf(face.parent) or not d:IsA("BasePart") then
			continue
		end
		local parent = d.Parent
		if parent and parent.Name == "DetailProps" then
			continue
		end
		local keep = false
		for _, pat in KEEP_INTERIOR do
			if string.find(d.Name, pat) then
				keep = true
				break
			end
		end
		if keep then
			continue
		end
		local rel = face.cf:ToObjectSpace(d.CFrame)
		local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
		local hy = (math.abs(rx.Y) * sx + math.abs(ry.Y) * sy + math.abs(rz.Y) * sz) / SPM
		local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
		local pos = rel.Position / SPM
		if
			pos.X + hx > doorU - 1.35
			and pos.X - hx < doorU + 1.35
			and pos.Z + hz > -4.0
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- 실내 상가 전면 키트 껍데기 제거 + 출입문 바깥 충돌벽(CanQuery=false) + 룸 외부 필러 동적 밀폐
local function prepareInterior(
	model: Model,
	b: Dress.Building,
	doorU: number,
	fillerLook: Dress.Look
)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
	local h = b.W / 2
	local bu0, bu1 = -h, h
	local shopFloor = model:FindFirstChild("ShopFloor")
	if shopFloor and shopFloor:IsA("BasePart") then
		local rel = b.front.cf:ToObjectSpace(shopFloor.CFrame)
		local sx, sy, sz = shopFloor.Size.X * 0.5, shopFloor.Size.Y * 0.5, shopFloor.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
		local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
		local pos = rel.Position / SPM
		local roomU0 = pos.X - hx - 0.2
		local roomU1 = pos.X + hx + 0.2
		local roomD = -(pos.Z - hz) + 0.2
		if roomU0 > -h + 0.06 then
			Dress.mass(b.front, "FillerL", -h, roomU0, 0, 3.4, 0, b.D, fillerLook)
		end
		if roomU1 < h - 0.06 then
			Dress.mass(b.front, "FillerE", roomU1, h, 0, 3.4, 0, b.D, fillerLook)
		end
		bu0 = math.max(-h, roomU0)
		bu1 = math.min(h, roomU1)
		if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
			Dress.mass(b.front, "FillerB", bu0, bu1, 0, 3.4, roomD, b.D, fillerLook)
		end
	end
	for _, seg in { { bu0, doorU - 0.95 }, { doorU + 0.95, bu1 } } do
		if seg[2] - seg[1] > 0.05 then
			local c = Dress.box(
				b.front,
				"FrontCollider",
				(seg[1] + seg[2]) / 2,
				1.7,
				0.05,
				seg[2] - seg[1],
				3.4,
				0.16,
				{ color = WHITE },
				true
			)
			c.Transparency = 1
			c.CastShadow = false
			c.CanQuery = false
		end
	end
	clearDoorAisle(model, b.front, doorU)
end

-- 필로티·비상가(noSign)·실내 상가를 모두 지면 base=0 기준으로 안전하게 열기
local function openModel(
	model: Model,
	opts: { doorAt: number?, everything: boolean?, facing: Vector3? }
): (Dress.Building?, boolean)
	local hasInterior = model:FindFirstChild("ShopFloor") ~= nil
	local isKitPiloti = model:FindFirstChild("PilotiSlab") ~= nil
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local body = model:FindFirstChild("Body") or model:FindFirstChild("ShopFloor")
	if not body or not body:IsA("BasePart") then
		return nil, false
	end
	if isKitPiloti then
		return Dress.open(model, {
			everything = true,
			noRoofGear = true,
			pilotiFacing = opts.facing or -body.CFrame.ZVector,
		}),
			false
	end
	if not hasMark then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		tmp.Position = body.Position + (opts.facing or body.CFrame.ZVector) * 10
		tmp.Parent = model
		return Dress.open(model, { everything = true, noRoofGear = true }), false
	end
	if not hasInterior and opts.everything then
		return Dress.open(model, { everything = true, noRoofGear = true }), false
	end
	local b = Dress.open(model, {
		doorAt = if hasInterior then opts.doorAt else nil,
		noRoofGear = true,
	})
	if b then
		stripExtra(model)
	end
	return b, hasInterior
end

-- ── 고밀도 실측 건축 디테일 공용 헬퍼 ──────────────────────────────────────────

-- 면 좌표(u, vBottom, w)에 실사 1파트 PBR 소형 식생 메시(MeshTemplates.placeShrub) 배치 (구형 관목 0건)
local function placeShrubOnFace(
	f: Dress.Face,
	name: string,
	u: number,
	vBottom: number,
	w: number,
	su: number,
	sv: number,
	sw: number,
	color: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local cf = f.cf * CFrame.new(V(u, vBottom, w) * SPM)
	local posM = cf.Position / SPM
	local lookVec = cf.LookVector
	local yawRad = math.atan2(-lookVec.X, -lookVec.Z)
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = V(su, sv, sw),
		yawRad = yawRad,
		color = color,
		kind = kind,
		role = "LandmarkShrub",
		name = name,
		canCollide = false,
		castShadow = math.min(su, sv) > 0.35,
	})
end

-- 화분 + 실사 PBR 식생(테라코타/자기/흑토 화분)
local function pottedPlant(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	potW: number,
	potH: number,
	potCol: Color3,
	leafCol: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local potLook: Dress.Look = { color = potCol, material = CONCRETE }
	Dress.box(f, "PlantPot", u, v0 + potH * 0.45, w, potW, potH * 0.9, potW, potLook)
	Dress.box(f, "PotRim", u, v0 + potH * 0.92, w, potW + 0.05, 0.06, potW + 0.05, potLook)
	Dress.box(
		f,
		"PotSoil",
		u,
		v0 + potH - 0.02,
		w,
		potW - 0.04,
		0.03,
		potW - 0.04,
		{ color = rgb(72, 58, 44), material = Enum.Material.Ground }
	)
	placeShrubOnFace(
		f,
		"PotFoliage",
		u,
		v0 + potH - 0.02,
		w,
		potW * 1.45,
		potH * 1.35 + 0.16,
		potW * 1.45,
		leafCol,
		kind or "boxwood"
	)
end

-- 용접 직선 난간·피켓 펜스(1파트 Union, picketOver>0 이면 피켓이 상단 가로바 위로 돌출)
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	horiz: boolean?,
	solid: boolean?,
	picketOver: number?
)
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	if horiz then
		local rows = math.max(3, bars)
		local boardH = if picketOver then picketOver else 0.055
		for i = 0, rows - 1 do
			local py = 0.10 + (height - 0.18) * i / (rows - 1)
			addP(V(width, boardH, 0.045), V(0, py, 0))
		end
		for _, px in { -width / 2, 0, width / 2 } do
			addP(V(0.06, height, 0.06), V(px, height / 2, 0))
		end
	else
		local over = picketOver or 0
		addP(V(width, 0.05, 0.05), V(0, height - 0.03 - over, 0))
		addP(V(width, 0.045, 0.045), V(0, 0.12, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width / 2 + width * i / count
			local bw = if i == 0 or i == count then 0.055 else 0.03
			addP(V(bw, height, bw), V(px, height / 2, 0))
		end
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 X자 격자·대문 난간(1파트 Union, barThick 조절 가능)
local function weldedLattice(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bays: number,
	look: Dress.Look,
	solid: boolean?,
	barThick: number?
)
	local bt = barThick or 0.055
	local dt = bt * 0.72
	local pieces: { BasePart } = {}
	local function addBox(size: Vector3, pos: Vector3, roll: number?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		local cf = CFrame.new(pos * SPM)
		if roll then
			cf *= CFrame.Angles(0, 0, roll)
		end
		p.CFrame = cf
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addBox(V(width, bt, bt), V(0, height - bt * 0.5, 0))
	addBox(V(width, bt * 0.9, bt * 0.9), V(0, bt * 0.8, 0))
	local count = math.max(1, bays)
	local bw = width / count
	local diagLen = math.sqrt(bw * bw + (height - bt * 2) * (height - bt * 2))
	local ang = math.atan2(height - bt * 2, bw)
	for i = 0, count do
		local px = -width / 2 + bw * i
		addBox(V(bt, height, bt), V(px, height / 2, 0))
	end
	for i = 0, count - 1 do
		local cx = -width / 2 + bw * (i + 0.5)
		addBox(V(diagLen, dt, dt), V(cx, height / 2, 0), ang)
		addBox(V(diagLen, dt, dt), V(cx, height / 2, 0), -ang)
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 정밀 45° 다이아몬드 목재 격자(18·22·30·46 실측! 직사각 프레임 내부로 정확히 클리핑, 1파트 Union)
local function weldedDiamondLattice(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	step: number,
	look: Dress.Look,
	solid: boolean?
)
	local pieces: { BasePart } = {}
	local ft = 0.055
	local lt = 0.026
	local function addBox(size: Vector3, pos: Vector3, roll: number?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		local cf = CFrame.new(pos * SPM)
		if roll then
			cf *= CFrame.Angles(0, 0, roll)
		end
		p.CFrame = cf
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	-- 외곽 사각 프레임
	addBox(V(width, ft, ft), V(0, height - ft * 0.5, 0))
	addBox(V(width, ft, ft), V(0, ft * 0.5, 0))
	addBox(V(ft, height, ft), V(-width * 0.5 + ft * 0.5, height * 0.5, 0))
	addBox(V(ft, height, ft), V(width * 0.5 - ft * 0.5, height * 0.5, 0))
	-- 내부 45° 교차 격자 (+1, -1 기울기, 박스 [0..width] x [0..height] 정확 클리핑)
	local sp = math.max(0.18, step)
	local c = -width + sp * 0.5
	while c < height do
		local x0 = math.max(0.03, -c + 0.03)
		local x1 = math.min(width - 0.03, height - c - 0.03)
		if x1 - x0 > 0.06 then
			local y0 = x0 + c
			local y1 = x1 + c
			local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
			addBox(
				V(len, lt, lt),
				V((x0 + x1) * 0.5 - width * 0.5, (y0 + y1) * 0.5, 0),
				math.pi / 4
			)
		end
		c += sp
	end
	local c2 = sp * 0.5
	while c2 < width + height do
		local x0 = math.max(0.03, c2 - height + 0.03)
		local x1 = math.min(width - 0.03, c2 - 0.03)
		if x1 - x0 > 0.06 then
			local y0 = -x0 + c2
			local y1 = -x1 + c2
			local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
			addBox(
				V(len, lt, lt),
				V((x0 + x1) * 0.5 - width * 0.5, (y0 + y1) * 0.5, 0),
				-math.pi / 4
			)
		end
		c2 += sp
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 한국형 장식 철제 아치 대문 / 타원·스크롤 장식 난간(5·7·18·22 실측, 구형 0건, 1파트 Union)
local function weldedOrnamentalIron(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	look: Dress.Look,
	opts: {
		archRise: number?,
		spindles: number?,
		midBar: boolean?,
		scrollBandY: number?,
		scrollH: number?,
		doubleLeaf: boolean?,
		solid: boolean?,
	}?
)
	local archRise = if opts and opts.archRise then opts.archRise else 0
	local spindles = if opts and opts.spindles
		then opts.spindles
		else math.max(8, math.round(width * 5.5))
	local scrollY = if opts and opts.scrollBandY then opts.scrollBandY else height * 0.55
	local scrollH = if opts and opts.scrollH then opts.scrollH else math.min(0.42, height * 0.42)
	local pieces: { BasePart } = {}
	local function addBox(size: Vector3, pos: Vector3, roll: number?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		local cf = CFrame.new(pos * SPM)
		if roll then
			cf *= CFrame.Angles(0, 0, roll)
		end
		p.CFrame = cf
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	local function topAt(x: number): number
		if archRise <= 0.01 then
			return height
		end
		local t = math.clamp(x / (width * 0.5), -1, 1)
		return (height - archRise) + archRise * math.sqrt(math.max(0, 1 - t * t))
	end
	-- 하단 가로바 + 옵션 중간 가로바
	addBox(V(width, 0.05, 0.05), V(0, 0.08, 0))
	if opts and opts.midBar then
		addBox(V(width, 0.045, 0.045), V(0, height * 0.46, 0))
	end
	if opts and opts.doubleLeaf then
		addBox(V(0.055, topAt(0) - 0.06, 0.055), V(0, topAt(0) * 0.5, 0))
	end
	-- 상단 아치(분할 현) 또는 직선 상단바
	if archRise > 0.01 then
		local segs = 10
		for i = 0, segs - 1 do
			local x0 = -width * 0.5 + width * i / segs
			local x1 = -width * 0.5 + width * (i + 1) / segs
			local y0, y1 = topAt(x0), topAt(x1)
			local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.02
			addBox(
				V(len, 0.055, 0.055),
				V((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0),
				math.atan2(y1 - y0, x1 - x0)
			)
		end
	else
		addBox(V(width, 0.05, 0.05), V(0, height - 0.025, 0))
	end
	-- 수직 살대 (아치 윤곽선 아래로 정확히 절단)
	for i = 0, spindles do
		local x = -width * 0.5 + width * i / spindles
		local yt = topAt(x)
		local bw = if i == 0 or i == spindles then 0.055 else 0.026
		addBox(V(bw, yt - 0.05, bw), V(x, yt * 0.5 + 0.02, 0))
	end
	-- 마름모·타원 스크롤 장식 링 (구형 0건, 4각 교차 바)
	local ringStep = math.max(0.28, width / math.max(3, math.floor(width / 0.34)))
	local rx = -width * 0.5 + ringStep * 0.5
	while rx <= width * 0.5 - ringStep * 0.35 do
		local maxY = topAt(rx) - 0.14
		if scrollY + scrollH * 0.45 < maxY then
			local d = scrollH * 0.65
			addBox(V(d, 0.024, 0.024), V(rx, scrollY, 0), math.rad(48))
			addBox(V(d, 0.024, 0.024), V(rx, scrollY, 0), math.rad(-48))
			addBox(V(ringStep * 0.52, 0.022, 0.022), V(rx, scrollY + scrollH * 0.28, 0))
			addBox(V(ringStep * 0.52, 0.022, 0.022), V(rx, scrollY - scrollH * 0.28, 0))
		end
		rx += ringStep
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = opts ~= nil and opts.solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 외벽 사이딩·셔터·옹벽 줄눈(주의: granite_panel에는 절대 사용 금지 — 자체 600mm 줄눈 사용!)
local function weldedJoints(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number?,
	w: number,
	color: Color3
)
	local width = u1 - u0
	if width < 0.4 or v1 - v0 < 0.3 then
		return
	end
	local pieces: { BasePart } = {}
	local look: Dress.Look = { color = color }
	local mid = (u0 + u1) / 2
	local row = 0
	local v = v0
	while v <= v1 + 0.01 do
		table.insert(pieces, Dress.box(f, "JointP", mid, v, w, width, 0.02, 0.016, look))
		if du and du > 0.2 and v + dv <= v1 + 0.05 then
			local u = u0 + 0.35 + (row % 2) * du * 0.5
			while u < u1 - 0.15 do
				table.insert(
					pieces,
					Dress.box(f, "JointP", u, v + dv * 0.5, w, 0.02, dv, 0.016, look)
				)
				u += du
			end
		end
		v += dv
		row += 1
	end
	if #pieces >= 2 then
		local uMesh = Dress.weld(pieces, name, look)
		uMesh.CanCollide = false
		uMesh.CastShadow = false
		uMesh.Parent = f.parent
	end
end

-- 창틀 아래 미세 빗물 얼룩
local function sillStain(f: Dress.Face, u: number, vBottom: number, width: number, w: number?)
	local wz = (w or 0) + 0.008
	for _, s in { -0.44, 0.44 } do
		local st = Dress.box(
			f,
			"SillStain",
			u + width * s,
			vBottom - 0.22,
			wz,
			0.14,
			0.38,
			0.012,
			{ color = STAIN_COL }
		)
		st.Transparency = 0.72
		st.CastShadow = false
	end
end

-- 창 + 화강석 창대 + 빗물 얼룩 + 옵션 방범창
local function windowRich(
	f: Dress.Face,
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
		stain: boolean?,
		grille: Color3?,
	}
)
	Dress.window(f, u, v, su, sv, {
		frame = opts.frame,
		glass = opts.glass or GLASS_DARK,
		cols = opts.cols or 2,
		rows = opts.rows or 1,
		w = opts.w,
		sill = opts.sill or rgb(166, 164, 158),
	})
	if opts.stain ~= false then
		sillStain(f, u, v - sv * 0.5 - 0.12, su, opts.w)
	end
	if opts.grille then
		weldedRail(
			f,
			"WindowGrille",
			u,
			v - sv * 0.5,
			(opts.w or 0) + 0.12,
			su - 0.06,
			sv - 0.04,
			math.max(4, math.round(su * 4.5)),
			{ color = opts.grille, material = METAL },
			false
		)
	end
end

-- 한국형 출입문 풀 어셈블리(문틀·문짝·유리창·손잡이·푸시플레이트·디지털 도어락·문턱)
local function doorDetail(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	dw: number,
	dh: number,
	frameCol: Color3,
	leafCol: Color3,
	opts: {
		glass: boolean?,
		mat: boolean?,
		pushPlate: boolean?,
		keypad: boolean?,
	}?
)
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	local lfLook: Dress.Look = { color = leafCol, material = METAL }
	local steel: Dress.Look = { color = rgb(202, 206, 212), material = METAL }
	Dress.box(
		f,
		"DoorFrameL",
		u - dw / 2 - 0.04,
		v0 + dh / 2,
		w + 0.04,
		0.08,
		dh + 0.08,
		0.12,
		frLook
	)
	Dress.box(
		f,
		"DoorFrameR",
		u + dw / 2 + 0.04,
		v0 + dh / 2,
		w + 0.04,
		0.08,
		dh + 0.08,
		0.12,
		frLook
	)
	Dress.box(f, "DoorHeader", u, v0 + dh + 0.04, w + 0.04, dw + 0.16, 0.08, 0.12, frLook)
	Dress.box(f, "DoorThreshold", u, v0 + 0.02, w + 0.05, dw + 0.12, 0.04, 0.16, steel)
	Dress.box(f, "DoorLeaf", u, v0 + dh / 2, w + 0.02, dw, dh, 0.06, lfLook)
	if not opts or opts.glass ~= false then
		Dress.box(
			f,
			"DoorInsetGlass",
			u,
			v0 + dh * 0.58,
			w + 0.055,
			dw * 0.56,
			dh * 0.54,
			0.02,
			{ color = GLASS_DARK, reflect = 0.22 }
		)
	end
	Dress.box(f, "DoorHandle", u + dw * 0.36, v0 + 1.05, w + 0.09, 0.04, 0.32, 0.06, steel)
	if not opts or opts.pushPlate ~= false then
		Dress.box(f, "DoorPushPlate", u + dw * 0.36, v0 + 1.05, w + 0.058, 0.11, 0.42, 0.015, steel)
	end
	if not opts or opts.keypad ~= false then
		Dress.box(f, "DoorKeypad", u + dw * 0.36, v0 + 1.32, w + 0.075, 0.08, 0.19, 0.04, {
			color = INK,
			material = METAL,
		})
	end
	if opts and opts.mat then
		Dress.box(
			f,
			"DoorMat",
			u,
			v0 + 0.015,
			w + 0.36,
			math.min(dw, 1.1),
			0.025,
			0.54,
			{ color = rgb(52, 54, 58), material = FABRIC },
			false
		)
	end
end

-- 한국형 롤러 셔터 풀 어셈블리(상단 셔터박스 + 좌우 가이드 레일 + 리브 + 하단 고무바 + 손잡이)
local function shutterDetail(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	sw: number,
	sh: number,
	slatCol: Color3,
	hoodCol: Color3?,
	stripeColors: { { number | Color3 } }?
)
	local slatLook: Dress.Look = { color = slatCol, family = "metal_panel" }
	local trackLook: Dress.Look = { color = hoodCol or rgb(134, 138, 144), material = METAL }
	Dress.box(f, "ShutterLeaf", u, v0 + sh / 2, w, sw, sh, 0.06, slatLook)
	Dress.box(f, "ShutterHood", u, v0 + sh + 0.14, w + 0.06, sw + 0.16, 0.28, 0.2, trackLook)
	Dress.box(
		f,
		"ShutterTrackL",
		u - sw / 2 - 0.03,
		v0 + sh / 2,
		w + 0.04,
		0.07,
		sh,
		0.1,
		trackLook
	)
	Dress.box(
		f,
		"ShutterTrackR",
		u + sw / 2 + 0.03,
		v0 + sh / 2,
		w + 0.04,
		0.07,
		sh,
		0.1,
		trackLook
	)
	Dress.box(f, "ShutterSeal", u, v0 + 0.03, w + 0.03, sw, 0.06, 0.06, { color = INK })
	Dress.box(
		f,
		"ShutterHandle",
		u,
		v0 + 0.62,
		w + 0.05,
		0.48,
		0.05,
		0.05,
		{ color = PIPE_SILVER, material = METAL }
	)
	weldedJoints(
		f,
		"ShutterRibs",
		u - sw / 2 + 0.06,
		u + sw / 2 - 0.06,
		v0 + 0.18,
		v0 + sh - 0.14,
		0.15,
		nil,
		w + 0.036,
		slatCol:Lerp(INK, 0.28)
	)
	if stripeColors then
		for _, st in stripeColors do
			Dress.box(
				f,
				"ShutterStripe",
				u,
				v0 + (st[1] :: number),
				w + 0.044,
				sw - 0.08,
				0.065,
				0.02,
				{ color = st[2] :: Color3 }
			)
		end
	end
end

-- 한국형 에어컨 실외기 + L브래킷 + 팬 그릴 + 냉매 배관 호스
local function acUnit(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	hasBrackets: boolean?,
	hoseH: number?
)
	local bodyLook: Dress.Look = { color = rgb(224, 224, 220), material = METAL }
	local darkLook: Dress.Look = { color = rgb(48, 52, 56), material = METAL }
	local hoseLook: Dress.Look = { color = rgb(206, 204, 198), material = CONCRETE }
	Dress.box(f, "ACBody", u, v, w + 0.18, 0.84, 0.62, 0.34, bodyLook)
	local fan = Dress.box(f, "ACFan", u - 0.14, v, w + 0.355, 0.03, 0.44, 0.44, darkLook)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(f, "ACPanel", u + 0.26, v, w + 0.355, 0.22, 0.46, 0.02, {
		color = rgb(194, 196, 200),
		material = METAL,
	})
	if hasBrackets ~= false then
		for _, s in { -0.3, 0.3 } do
			Dress.box(f, "ACBracketH", u + s, v - 0.34, w + 0.18, 0.05, 0.05, 0.36, darkLook)
			Dress.box(f, "ACBracketV", u + s, v - 0.52, w + 0.03, 0.05, 0.34, 0.05, darkLook)
		end
	end
	local hh = hoseH or 0.9
	Dress.box(f, "ACHose", u + 0.48, v + hh * 0.35, w + 0.08, 0.07, hh, 0.07, hoseLook)
	Dress.box(f, "ACGrommet", u + 0.48, v + hh * 0.8, w + 0.04, 0.12, 0.12, 0.08, darkLook)
end

-- 도시가스 배관 + 계량기 + 밸브
local function gasPipeAndMeter(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	w: number,
	yellow: boolean?
)
	local pLook: Dress.Look =
		{ color = if yellow then GAS_YELLOW else PIPE_SILVER, material = METAL }
	local boxLook: Dress.Look = { color = rgb(204, 202, 196), material = METAL }
	local h = v1 - v0
	Dress.box(f, "GasPipe", u, (v0 + v1) / 2, w + 0.04, 0.05, h, 0.05, pLook)
	Dress.box(f, "GasMeter", u + 0.2, v0 + 1.45, w + 0.09, 0.28, 0.34, 0.16, boxLook)
	Dress.box(f, "GasDial", u + 0.2, v0 + 1.48, w + 0.175, 0.16, 0.11, 0.02, { color = WHITE })
	Dress.box(f, "GasValve", u + 0.08, v0 + 1.15, w + 0.06, 0.16, 0.04, 0.05, {
		color = rgb(194, 50, 40),
		material = METAL,
	})
end

-- 우수 선홈통(수직 배수관 + 상단 깔때기 + 고정밴드 + 하단 엘보)
local function downpipe(f: Dress.Face, u: number, v0: number, v1: number, w: number, color: Color3?)
	local look: Dress.Look = { color = color or rgb(62, 66, 72), material = METAL }
	local h = v1 - v0
	Dress.box(f, "Downpipe", u, (v0 + v1) / 2, w + 0.05, 0.09, h, 0.09, look)
	Dress.box(f, "PipeHopper", u, v1 - 0.1, w + 0.08, 0.18, 0.2, 0.16, look)
	Dress.box(f, "PipeElbow", u, v0 + 0.12, w + 0.12, 0.1, 0.12, 0.18, look)
	for _, frac in { 0.25, 0.55, 0.82 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, w + 0.04, 0.14, 0.04, 0.11, look)
	end
end

-- 벽등·문주등·데크 볼라드 조명(globe 는 구형 금지 → 단차 원기둥 유리등)
local function wallLantern(f: Dress.Face, u: number, v: number, w: number, style: string?)
	local dark: Dress.Look = { color = INK, material = METAL }
	local glow: Dress.Look = { color = WARM_GLOW, material = NEON }
	if style == "globe" then
		Dress.box(f, "LampPedestal", u, v + 0.06, w, 0.18, 0.12, 0.18, dark)
		local orb = Dress.box(f, "PierGlobeLamp", u, v + 0.24, w, 0.26, 0.30, 0.30, {
			color = rgb(232, 218, 152),
			material = NEON,
		})
		orb.Shape = Enum.PartType.Cylinder
		orb.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		local cap = Dress.box(f, "PierGlobeCap", u, v + 0.38, w, 0.05, 0.22, 0.22, {
			color = rgb(224, 206, 134),
			material = PLASTIC,
		})
		cap.Shape = Enum.PartType.Cylinder
		cap.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	elseif style == "post" then
		Dress.box(f, "DeckLampPost", u, v + 0.18, w, 0.09, 0.36, 0.09, dark)
		Dress.box(f, "DeckLampGlow", u, v + 0.42, w, 0.14, 0.18, 0.14, glow)
		Dress.box(f, "DeckLampCap", u, v + 0.53, w, 0.18, 0.04, 0.18, dark)
	else
		Dress.box(f, "LanternArm", u, v + 0.06, w + 0.06, 0.06, 0.06, 0.12, dark)
		Dress.box(f, "LanternHood", u, v + 0.11, w + 0.14, 0.18, 0.05, 0.18, dark)
		Dress.box(f, "LanternGlow", u, v - 0.02, w + 0.14, 0.12, 0.2, 0.12, glow)
	end
end

-- 환기 후드 캡 / 보일러 연통 캡
local function ventCap(f: Dress.Face, u: number, v: number, w: number)
	local st: Dress.Look = { color = PIPE_SILVER, material = METAL }
	local cap = Dress.box(f, "VentCap", u, v, w + 0.06, 0.12, 0.2, 0.2, st)
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
end

-- 전기·통신 단자함 + 전선관
local function cableBox(f: Dress.Face, u: number, v: number, w: number)
	local boxLook: Dress.Look = { color = rgb(194, 196, 200), material = METAL }
	Dress.box(f, "CableBox", u, v, w + 0.07, 0.28, 0.38, 0.14, boxLook)
	Dress.box(f, "CableConduit", u, v - 0.45, w + 0.03, 0.04, 0.6, 0.04, {
		color = rgb(138, 142, 148),
		material = METAL,
	})
end

-- 소형 방범 CCTV 카메라
local function cctvCam(f: Dress.Face, u: number, v: number, w: number)
	Dress.box(
		f,
		"CCTVBracket",
		u,
		v,
		w + 0.08,
		0.04,
		0.04,
		0.16,
		{ color = WHITE, material = METAL }
	)
	Dress.box(
		f,
		"CCTVBody",
		u,
		v - 0.03,
		w + 0.2,
		0.09,
		0.09,
		0.22,
		{ color = WHITE, material = METAL }
	)
	Dress.box(f, "CCTVLens", u, v - 0.03, w + 0.31, 0.06, 0.06, 0.02, { color = INK })
end

-- 리브가 붙은 경사 어닝(깊이 0.6~1.2m 실측 대응)
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3,
	ribs: number?
)
	Dress.awning(f, u, v, su, out, drop, color)
	local armLook: Dress.Look = { color = rgb(58, 62, 68), material = METAL }
	local n = math.max(2, ribs or math.round(su / 1.6))
	local ang = math.atan2(drop, out)
	local len = math.sqrt(out * out + drop * drop)
	for i = 0, n do
		local ru = u - su / 2 + su * i / n
		local rib =
			Dress.box(f, "AwningRib", ru, v - drop / 2 - 0.04, out / 2, 0.035, 0.04, len, armLook)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop / 2 - 0.04, out / 2) * SPM)
			* CFrame.Angles(ang, 0, 0)
	end
end

-- 한국형 도로명주소 건물번호판(강남11길 + 번지, Part 3 55~80% 규칙 준수)
local function addrPlate(f: Dress.Face, u: number, v: number, w: number, numText: string)
	Dress.sign(f, u, v, w, 0.36, 0.34, rgb(28, 62, 118), {
		{ text = "강남11길", color = WHITE, y = 0.22, sy = 0.24 },
		{ text = numText, color = WHITE, y = 0.66, sy = 0.60, thick = 0.02 },
	}, { lit = false })
end

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이) + 순수 ASCII 영문만 BuilderSans ExtraBold(한글 CJK 글꼴 보존!)
local function fitSignCanvas(signPart: Instance?, canvasH: number, opts: { noRichText: boolean? }?)
	if not signPart then
		return
	end
	local hPx = math.clamp(math.floor(canvasH + 0.5), 92, 320)
	for _, sg in signPart:GetDescendants() do
		if not sg:IsA("SurfaceGui") then
			continue
		end
		local host = sg.Parent
		if host and host:IsA("BasePart") then
			local oldH = sg.CanvasSize.Y
			local faceW = if sg.Face == Enum.NormalId.Left
					or sg.Face == Enum.NormalId.Right
				then host.Size.Z
				else host.Size.X
			local aspect = math.max(0.4, faceW / math.max(0.05, host.Size.Y))
			local wPx = math.clamp(math.floor(hPx * aspect + 0.5), 92, 2048)
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(wPx, hPx)
			local ratio = hPx / math.max(oldH, 1)
			for _, desc in sg:GetDescendants() do
				if desc:IsA("UIStroke") then
					desc.Thickness = math.max(1, desc.Thickness * ratio)
				end
			end
		end
		for _, desc in sg:GetDescendants() do
			if desc:IsA("TextLabel") then
				if opts and opts.noRichText then
					desc.RichText = false
				end
				desc.TextScaled = true
				local plain = string.gsub(desc.Text, "<[^>]+>", "")
				if #plain > 0 and not string.find(plain, "[\128-\255]") then
					desc.FontFace =
						Font.new(FONT_LATIN_BOLD, Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal)
				end
			end
		end
	end
end

-- 양면 원형 돌출 간판(cafe 아늑 코너 원형 간판)
local function roundPoleBlade(
	f: Dress.Face,
	u: number,
	v0: number,
	vDisc: number,
	w: number,
	dia: number,
	boardCol: Color3,
	labels: { Dress.Label }
)
	local poleH = vDisc - v0
	local poleLook: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "BladePole", u, v0 + poleH / 2, w, 0.075, poleH, 0.075, poleLook)
	Dress.box(f, "BladeRim", u, vDisc, w, 0.14, dia + 0.08, dia + 0.08, poleLook).Shape =
		Enum.PartType.Cylinder
	local disc = Dress.box(f, "LandmarkRoundBlade", u, vDisc, w, 0.16, dia, dia, {
		color = boardCol,
	})
	disc.Shape = Enum.PartType.Cylinder
	for _, s in { -1, 1 } do
		fitSignCanvas(
			Dress.sign({
				cf = disc.CFrame * CFrame.Angles(0, s * math.pi / 2, 0),
				width = dia,
				parent = f.parent,
			}, 0, 0, 0.09, dia * 0.84, dia * 0.72, nil, labels, { lit = true }),
			108
		)
	end
end

-- 옥상 물탱크
local function rooftopTank(f: Dress.Face, u: number, topY: number, depth: number)
	local steel: Dress.Look = { color = rgb(192, 196, 202), material = METAL }
	local stand: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	Dress.box(f, "TankStand", u, topY + 0.2, -depth, 1.05, 0.4, 1.05, stand)
	local tank = Dress.box(f, "WaterTank", u, topY + 1.0, -depth, 1.2, 1.05, 1.05, steel)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
end

-- 상가 쇼윈도(투시/불투명 + 프레임)
local function shopGlass(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	transparent: boolean,
	wOff: number?
)
	local mid, w = (u0 + u1) / 2, u1 - u0
	local cy, ch = (v0 + v1) / 2, v1 - v0
	local wz = wOff or 0.08
	if transparent then
		Dress.pane(f, mid, cy, w, ch, tint, 0.42)
	else
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "Mullion", u0 + w * i / cols, cy, wz + 0.03, 0.055, ch, 0.06, flook)
	end
	Dress.box(f, "MullionH", mid, v1 - 0.03, wz + 0.03, w, 0.055, 0.06, flook)
	Dress.box(f, "MullionKick", mid, v0 + 0.06, wz + 0.03, w, 0.12, 0.06, flook)
end

-- 지정 u 위치에 박공 삼각벽 배치
local function gableAt(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	d: number,
	su: number,
	rise: number,
	t: number,
	look: Dress.Look
)
	local sub: Dress.Face = {
		cf = f.cf * CFrame.new(V(u, 0, -d) * SPM),
		width = su,
		parent = f.parent,
	}
	Dress.gable(sub, name, v, su, rise, t, look)
end

-- 측면·후면 실측 디테일(창+창대+얼룩+실외기+배관+환기캡+선홈통)
local function dressBackAndSides(
	faces: { Dress.Face },
	levels: { number },
	frame: Color3,
	glass: Color3,
	topY: number,
	opts: { skipAC: boolean?, skipGas: boolean?, pipeCol: Color3? }?
)
	for idx, f in faces do
		for _, lv in levels do
			for _, k in { -0.26, 0.24 } do
				windowRich(f, f.width * k, lv, 1.38, 1.18, {
					frame = frame,
					glass = glass,
					cols = 2,
					stain = true,
				})
			end
		end
		if idx == 1 then
			downpipe(f, -f.width * 0.44, 0.08, topY - 0.1, 0, opts and opts.pipeCol)
			if not opts or not opts.skipGas then
				gasPipeAndMeter(f, f.width * 0.4, 0.15, math.min(topY - 0.5, 4.8), 0, true)
			end
			cableBox(f, -f.width * 0.34, 1.5, 0)
		elseif idx == 2 then
			if not opts or not opts.skipAC then
				acUnit(f, -f.width * 0.18, 0.72, 0, true, 1.1)
			end
			ventCap(f, f.width * 0.34, 2.55, 0)
			downpipe(f, f.width * 0.45, 0.08, topY - 0.1, 0, opts and opts.pipeCol)
		else
			ventCap(f, -f.width * 0.32, 2.55, 0)
			if not opts or not opts.skipAC then
				acUnit(f, f.width * 0.22, 0.72, 0, true, 0.9)
			end
		end
	end
end

-- ============================================================================
-- 1) 강남11길 5: 풍화된 황갈색 벽돌 2층 주택 + 도로 쪽(w=2.15m) 아치형 벽돌 대문·흰 장식 양개 철대문 +
--    차고 위 흰 타원형 장식 테라스 난간 + 배후 대형 창 콘크리트 박스 + 0.55m 상승 대지·화강석 진입 계단
-- 근거: AUDIT.md L60 + PAIRS2/Gangnam11__강남11길_5.jpg (frHqQyQJG45_1ISUx2Zn0w:20)
-- ============================================================================
Gangnam11["강남11길 5"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.37, 0, 0.93) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local VB = 0.55 -- 대지 상승 높이 (0.55m)
	local brick: Dress.Look = { color = rgb(142, 118, 94), family = "brick_beige" }
	local brickDark: Dress.Look = { color = rgb(104, 84, 68), family = "brick_beige" }
	local accentBand: Dress.Look = { color = rgb(68, 58, 52), family = "slate_stone" }
	local stucco: Dress.Look = { color = rgb(206, 198, 184), family = "dryvit" }
	local concBox: Dress.Look = { color = rgb(156, 152, 144), family = "painted_concrete" }
	local concDark: Dress.Look = { color = rgb(124, 120, 114), family = "painted_concrete" }
	local trimStone: Dress.Look = { color = rgb(186, 182, 174), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(52, 48, 44), material = METAL }
	local silver: Dress.Look = { color = rgb(204, 208, 212), material = METAL }
	local whiteIron: Dress.Look = { color = rgb(232, 232, 228), material = METAL }

	-- 0.55m 상승 대지 기단 + 좌측 2층 황갈색 벽돌 본채 + 우측 풍화 콘크리트 선룸 박스
	Dress.mass(F, "PlotBase", -h, h, -0.04, VB, 0, b.D, concDark)
	Dress.mass(F, "Body1F", -h, h, VB, VB + 3.15, 0, b.D, brick)
	Dress.mass(F, "UpperLeft", -h, 0.25, VB + 3.15, VB + 5.75, 1.1, b.D, brick)
	Dress.mass(F, "UpperSunroom", 0.25, 4.95, VB + 3.15, VB + 5.65, 0.4, b.D, concBox)
	-- 좌측 2층 박공 삼각벽(크림 스터코) + 처마 박공지붕
	gableAt(F, "GableLeftF", (-h + 0.25) / 2, VB + 5.75, 1.1, h + 0.25, 1.45, 0.24, stucco)
	gableAt(B, "GableLeftB", (h - 0.25) / 2, VB + 5.75, 0, h + 0.25, 1.45, 0.24, stucco)
	local roofFaceL: Dress.Face = {
		cf = F.cf * CFrame.new(V((-h + 0.25) / 2, 0, -1.1) * SPM),
		width = h + 0.25,
		parent = F.parent,
	}
	Dress.pitched(roofFaceL, h + 0.25, b.D - 1.1, VB + 5.75, 1.45, 0.30, roofDark)
	-- 우측 콘크리트 박스 상부 띠 + 3분할 대형 슬라이딩 창(PAIRS2 5 실측: 좁은 좌우 + 넓은 중앙!) + 타원형 장식 난간
	Dress.box(F, "SunroomFascia", 2.6, VB + 5.35, -0.35, 4.76, 0.62, 0.14, concDark)
	Dress.box(
		F,
		"SunroomCap",
		2.6,
		VB + 5.72,
		-(0.4 + b.D) / 2,
		4.82,
		0.16,
		b.D - 0.3,
		roofDark,
		true
	)
	windowRich(F, 2.6, VB + 4.32, 4.15, 1.48, {
		frame = WHITE,
		glass = GLASS_BLUE,
		cols = 3,
		w = -0.38,
	})
	weldedOrnamentalIron(F, "RoofRailSun", 2.6, VB + 5.80, -0.36, 4.55, 0.92, silver, {
		spindles = 16,
		scrollBandY = 0.46,
		scrollH = 0.56,
	})
	Dress.box(F, "RoofAntennaPole", 3.8, VB + 6.9, -3.2, 0.05, 2.1, 0.05, silver)
	rooftopTank(F, 2.0, VB + 5.8, b.D - 2.2)

	-- 좌측 현관 아치 포털(PAIRS2 5 실측: 어두운 가로 장식띠 3줄 + 아치 곡면 + 깊은 현관 포치)
	Dress.box(F, "ArchPierL", -3.45, VB + 1.5, 0.18, 0.46, 3.0, 0.36, brick)
	Dress.box(F, "ArchPierR", -1.25, VB + 1.5, 0.18, 0.46, 3.0, 0.36, brick)
	Dress.box(F, "ArchHeader", -2.35, VB + 3.05, 0.18, 2.66, 0.58, 0.36, brick)
	for _, vy in { 0.85, 1.55, 2.25 } do
		Dress.box(F, "PorchDarkBandL", -3.45, VB + vy, 0.365, 0.48, 0.12, 0.03, accentBand)
		Dress.box(F, "PorchDarkBandR", -1.25, VB + vy, 0.365, 0.48, 0.12, 0.03, accentBand)
	end
	Dress.box(F, "PorchArchBand", -2.35, VB + 2.86, 0.365, 2.68, 0.14, 0.03, accentBand)
	doorDetail(F, -2.35, VB, 0.02, 1.28, 2.24, WHITE, rgb(216, 214, 210), {
		glass = true,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	windowRich(F, -4.95, VB + 1.65, 1.55, 1.32, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 3,
		rows = 3,
	})
	windowRich(F, -3.2, VB + 4.55, 2.2, 1.12, {
		frame = WHITE,
		glass = GLASS_BLUE,
		cols = 3,
		w = -1.08,
	})

	-- 도로 쪽 마당 담장·아치형 대문·차고(w = 2.15m! 기존 0.34m 평면 밀착 결함 해결!)
	local YW = 2.15
	-- 좌측 담장 + 마당 진입 계단(0 -> 0.55m, 3단 화강석)
	Dress.box(F, "YardWallPlinthL", -4.45, 0.14, YW, 3.5, 0.36, 0.24, concDark, true)
	Dress.box(F, "YardWallL", -4.45, 1.18, YW, 3.5, 1.76, 0.22, brick, true)
	Dress.box(F, "YardWallCapL", -4.45, 2.10, YW, 3.58, 0.10, 0.28, brickDark)
	Dress.box(
		F,
		"YardFloorL",
		-3.4,
		VB * 0.5 - 0.02,
		YW * 0.5,
		5.2,
		VB + 0.04,
		YW - 0.1,
		concBox,
		true
	)
	for i = 0, 2 do
		Dress.box(
			F,
			"YardEntryStep",
			-1.45,
			0.08 + i * 0.18,
			YW - 0.25 - i * 0.34,
			2.1,
			0.18,
			0.34,
			trimStone,
			true
		)
	end
	-- 아치형 벽돌 대문 포털(u = -2.65 .. -0.25, 실제 분할 벽돌 아치 + 흰 장식 양개 철대문!)
	Dress.box(F, "GatePierL", -2.72, 1.42, YW, 0.44, 2.92, 0.30, brick, true)
	Dress.box(F, "GatePierR", -0.18, 1.42, YW, 0.44, 2.92, 0.30, brick, true)
	Dress.box(F, "GateSpandrel", -1.45, 2.66, YW, 2.98, 0.48, 0.28, brick)
	Dress.box(F, "GateArchCap", -1.45, 2.94, YW, 3.06, 0.10, 0.34, brickDark)
	-- 분할 아치 벽돌 테두리 5세그먼트
	for i = 0, 4 do
		local a0 = math.rad(160 - i * 35)
		local a1 = math.rad(160 - (i + 1) * 35)
		local am = (a0 + a1) * 0.5
		local rx = -1.45 + math.cos(am) * 1.12
		local ry = 1.98 + math.sin(am) * 0.48
		local seg = Dress.box(F, "GateArchVoussoir", rx, ry, YW + 0.04, 0.54, 0.18, 0.26, brickDark)
		seg.CFrame *= CFrame.Angles(0, 0, am - math.pi * 0.5)
	end
	weldedOrnamentalIron(F, "LotFenceGate", -1.45, 0.04, YW + 0.02, 2.16, 2.38, whiteIron, {
		archRise = 0.42,
		spindles = 14,
		midBar = true,
		scrollBandY = 1.45,
		scrollH = 0.44,
		doubleLeaf = true,
		solid = true,
	})
	Dress.box(F, "GateMailboxW", -1.92, 1.56, YW + 0.08, 0.30, 0.24, 0.10, whiteIron)
	addrPlate(F, -2.72, 1.92, YW + 0.17, "5")

	-- 우측 도로변 차고(w = 0..YW) + 롤러 셔터 + 차고 위 테라스 슬래브 + 흰/은색 타원형 장식 테라스 난간!
	Dress.box(F, "GaragePierR", 5.85, 1.42, YW, 0.50, 2.92, 0.36, brick, true)
	Dress.box(F, "GarageFascia", 2.95, 2.54, YW, 6.18, 0.72, 0.32, brick, true)
	Dress.box(F, "GarageWallCap", 2.95, 2.94, YW, 6.26, 0.09, 0.38, brickDark)
	Dress.box(F, "GarageDeck", 2.95, 2.86, YW * 0.5, 6.1, 0.20, YW, concBox, true)
	Dress.box(F, "GarageSideR", 5.95, 1.42, YW * 0.5, 0.32, 2.92, YW, brick, true)
	shutterDetail(F, 2.88, 0.04, YW - 0.14, 5.25, 2.14, rgb(176, 174, 170), rgb(124, 122, 118))
	weldedOrnamentalIron(F, "TerraceRail2F", 2.95, 2.98, YW - 0.02, 5.75, 0.94, silver, {
		spindles = 20,
		scrollBandY = 0.46,
		scrollH = 0.54,
	})
	-- 담장 뒤 봄 관목
	placeShrubOnFace(
		F,
		"LilacShrub",
		-4.8,
		1.65,
		YW - 0.55,
		1.4,
		1.5,
		1.1,
		rgb(148, 108, 152),
		"azalea"
	)
	placeShrubOnFace(
		F,
		"YardBushL",
		-5.6,
		1.45,
		YW - 0.55,
		0.95,
		0.9,
		0.85,
		rgb(82, 118, 60),
		"boxwood"
	)
	cctvCam(F, -0.18, 2.75, YW + 0.14)
	dressBackAndSides({ L, B, R }, { VB + 1.65, VB + 4.5 }, WHITE, GLASS_BLUE, VB + 5.75)
end

-- ============================================================================
-- 2) 강남11길 7: 풍화 갈색 벽돌 2층 주택(0.95m 상승 대지) + 깊은 검은 처마 대형 외쪽 경사지붕 +
--    5분할 곡면 흰 발코니·검은 장식 철제 난간 + 3연 암갈색 계단형 벽돌 마름모 +
--    경사 콘크리트 기단(좌 0.95m -> 우 1.35m) 위 황금빛 장식 펜스·벽돌 담장·좌측 양개 차량대문
-- 근거: AUDIT.md L61 + PAIRS2/Gangnam11__강남11길_7.jpg (m918YaLOUFuy2RdC68Jn-w:20)
-- ============================================================================
Gangnam11["강남11길 7"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.35, 0, 0.94) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local VB = 0.95 -- 상승 대지 높이 (0.95m)
	local TOP = VB + 6.05 -- 7.00m
	local brick: Dress.Look = { color = rgb(122, 88, 76), family = "brick_red" }
	local brickCap: Dress.Look = { color = rgb(94, 66, 56), family = "brick_red" }
	local diamond: Dress.Look = { color = rgb(44, 38, 36), family = "slate_stone" }
	local bandW: Dress.Look = { color = rgb(230, 230, 224), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(28, 32, 36), material = METAL }
	local gateDark: Dress.Look = { color = rgb(36, 40, 44), material = METAL }
	local gateTrim: Dress.Look = { color = rgb(192, 194, 198), material = METAL }
	local railGold: Dress.Look = { color = rgb(194, 174, 96), material = METAL }
	local plinth: Dress.Look = { color = rgb(138, 138, 134), family = "painted_concrete" }
	local lawnLook: Dress.Look = { color = rgb(96, 114, 62), material = Enum.Material.Grass }

	-- 0.95m 상승 기단 + 풍화 갈색 벽돌 본채(좌측 현관 포치 살짝 후퇴)
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, plinth)
	Dress.mass(F, "HouseMassL", -h, 0.2, VB, TOP, 0.45, b.D, brick)
	Dress.mass(F, "HouseMassR", 0.2, h, VB, TOP, 0, b.D, brick)
	-- 대형 외쪽 경사지붕 + 깊은 검은 처마(PAIRS2 7 실측: 1.25m 돌출 흑색 처마, 처마 앞끝이 TOP+0.15m에 정합!)
	local shedRoof = Dress.box(
		F,
		"ShedRoofMain",
		0,
		TOP + 0.72,
		-b.D * 0.5 + 0.35,
		b.W + 0.85,
		0.32,
		b.D + 1.55,
		roofDark,
		true
	)
	shedRoof.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	Dress.box(F, "DeepBlackFascia", 0, TOP + 0.14, 1.05, b.W + 0.85, 0.26, 0.14, roofDark)
	Dress.box(F, "DeepBlackSoffit", 0, TOP + 0.04, 0.45, b.W + 0.72, 0.12, 1.22, roofDark)
	Dress.box(F, "RoofChimney", 1.2, TOP + 0.85, -3.2, 0.55, 0.9, 0.55, brick)
	rooftopTank(F, -2.6, TOP + 0.45, b.D - 2.4)

	-- 우측 상단 3연 계단형 암갈색 벽돌 마름모 패턴(PAIRS2 7 실측: 5단 계단형 벽돌 모자이크!)
	for _, du in { 1.65, 3.45, 5.25 } do
		for _, row in
			{
				{ dy = 0.36, w = 0.22 },
				{ dy = 0.18, w = 0.60 },
				{ dy = 0.00, w = 0.96 },
				{ dy = -0.18, w = 0.60 },
				{ dy = -0.36, w = 0.22 },
			}
		do
			Dress.box(
				F,
				"BrickDiamondRow",
				du,
				TOP - 1.05 + row.dy,
				0.03,
				row.w,
				0.16,
				0.05,
				diamond
			)
		end
		Dress.box(F, "BrickDiamondCenter", du, TOP - 1.05, 0.055, 0.34, 0.24, 0.04, brick)
	end

	-- 좌측 2층 5분할 곡면 흰 발코니 + 검은 타원·스크롤 철제 난간(깊은 검은 처마 바로 아래!)
	Dress.box(F, "BalconySlabC", -3.15, VB + 3.22, 0.55, 2.75, 0.38, 0.95, bandW)
	for _, s in { -1, 1 } do
		local w1 = Dress.box(
			F,
			"BalconyCurve1",
			-3.15 + s * 1.92,
			VB + 3.22,
			0.36,
			1.38,
			0.38,
			0.86,
			bandW
		)
		w1.CFrame *= CFrame.Angles(0, -s * math.rad(16), 0)
		local w2 = Dress.box(
			F,
			"BalconyCurve2",
			-3.15 + s * 2.82,
			VB + 3.22,
			0.06,
			0.72,
			0.38,
			0.72,
			bandW
		)
		w2.CFrame *= CFrame.Angles(0, -s * math.rad(34), 0)
	end
	weldedOrnamentalIron(F, "PorchRail2FC", -3.15, VB + 3.40, 0.94, 2.72, 1.06, gateDark, {
		spindles = 12,
		scrollBandY = 0.54,
		scrollH = 0.64,
	})
	for _, s in { -1, 1 } do
		local sub: Dress.Face = {
			cf = F.cf
				* CFrame.new(V(-3.15 + s * 1.92, 0, 0.72) * SPM)
				* CFrame.Angles(0, -s * math.rad(16), 0),
			width = 1.4,
			parent = F.parent,
		}
		weldedOrnamentalIron(sub, "PorchRail2FW", 0, VB + 3.40, 0, 1.38, 1.06, gateDark, {
			spindles = 6,
			scrollBandY = 0.54,
			scrollH = 0.64,
		})
	end
	windowRich(
		F,
		-3.15,
		VB + 4.65,
		3.3,
		1.55,
		{ frame = INK, glass = GLASS_DARK, cols = 3, w = -0.43 }
	)

	-- 1층(v = VB = 0.95m 상승!) 좌측 창·현관·우측 대형 3연 거실창(좁은 좌우 + 넓은 중앙!)
	windowRich(
		F,
		-3.65,
		VB + 1.65,
		2.25,
		1.25,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.43 }
	)
	doorDetail(F, -0.75, VB + 0.08, -0.43, 1.24, 2.28, rgb(146, 144, 140), rgb(96, 92, 90), {
		glass = false,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	wallLantern(F, -1.65, VB + 2.35, -0.40)
	windowRich(F, 3.45, VB + 1.92, 4.45, 2.28, { frame = WHITE, glass = GLASS_DARK, cols = 3 })

	-- 도로 쪽(w = 3.40m!) 경사 콘크리트 기단 + 잔디 마당 + 적벽돌 담장·계단형 기둥 + 노란 장식 철제 펜스 + 좌측 차량대문
	local YW = 3.40
	-- 상승 잔디 앞마당(w = 0..YW, 높이 0.95m) + 대문 안쪽 진입 계단(0 -> 0.95m, 5단 콘크리트)
	Dress.box(
		F,
		"FrontYardFill",
		1.1,
		VB * 0.5 - 0.02,
		YW * 0.5,
		10.9,
		VB + 0.04,
		YW - 0.12,
		plinth,
		true
	)
	Dress.box(F, "FrontYardLawn", 1.1, VB + 0.04, YW * 0.5, 10.6, 0.06, YW - 0.25, lawnLook, false)
	for i = 0, 4 do
		Dress.box(
			F,
			"YardEntryStep",
			-4.85,
			0.09 + i * 0.19,
			YW - 0.35 - i * 0.42,
			1.95,
			0.19,
			0.44,
			plinth,
			true
		)
	end
	-- 경사 콘크리트 옹벽 기단(PAIRS2 7 실측: 좌측 0.92m -> 우측 1.34m 완만한 경사 + 배수공 + 좌측 흰 코너 기단!)
	for i = 0, 4 do
		local sx = -3.1 + i * 2.15
		local sh = 0.94 + i * 0.10
		Dress.box(F, "SlopePlinthSeg", sx, sh * 0.5 - 0.02, YW, 2.20, sh + 0.04, 0.26, plinth, true)
	end
	-- 배수 위프홀(PAIRS2 7 우측 하단 실측)
	local weep =
		Dress.box(F, "PlinthWeepHole", 5.85, 0.55, YW + 0.14, 0.04, 0.12, 0.12, { color = INK })
	weep.Shape = Enum.PartType.Cylinder
	weep.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	-- 적벽돌 담장 + 3개 계단형 벽돌 기둥 + 황금빛 장식 철제 펜스 패널 2스팬
	Dress.box(F, "BrickWallLow", 1.15, 1.48, YW, 10.7, 0.72, 0.22, brick, true)
	for _, pu in { -4.05, 1.05, 6.35 } do
		Dress.box(F, "WallPier", pu, 1.24, YW, 0.58, 2.52, 0.28, brick, true)
		Dress.box(F, "WallPierCap1", pu, 2.54, YW, 0.64, 0.10, 0.34, brickCap)
		Dress.box(F, "WallPierCap2", pu, 2.64, YW, 0.46, 0.09, 0.26, brickCap)
	end
	Dress.box(F, "PierWhiteBase", -4.05, 0.24, YW + 0.02, 0.62, 0.52, 0.30, bandW)
	weldedOrnamentalIron(F, "LotFenceL", -1.50, 1.82, YW, 4.45, 0.72, railGold, {
		spindles = 16,
		scrollBandY = 0.44,
		scrollH = 0.36,
	})
	weldedOrnamentalIron(F, "LotFenceR", 3.70, 1.82, YW, 4.65, 0.72, railGold, {
		spindles = 17,
		scrollBandY = 0.44,
		scrollH = 0.36,
	})
	for _, su in { -2.2, -0.5, 2.5, 4.8 } do
		placeShrubOnFace(
			F,
			"YardShrub",
			su,
			VB + 0.06,
			YW - 0.75,
			1.2,
			0.78,
			0.85,
			rgb(84, 114, 58),
			"boxwood"
		)
	end
	-- 좌측 은회색 테두리 + 흑색 하단 패널 + 금빛 스크롤 상부 양개 차량대문(w = YW!)
	Dress.box(F, "DriveGateFrameL", -5.95, 1.14, YW, 1.35, 2.18, 0.08, gateTrim, true)
	Dress.box(F, "DriveGateFrameR", -4.58, 1.14, YW, 1.35, 2.18, 0.08, gateTrim, true)
	Dress.box(F, "DriveGatePanelL", -5.95, 0.72, YW + 0.02, 1.14, 1.02, 0.06, gateDark)
	Dress.box(F, "DriveGatePanelR", -4.58, 0.72, YW + 0.02, 1.14, 1.02, 0.06, gateDark)
	weldedOrnamentalIron(F, "DriveGateScroll", -5.26, 1.28, YW + 0.02, 2.56, 0.88, railGold, {
		spindles = 10,
		scrollBandY = 0.44,
		scrollH = 0.52,
		doubleLeaf = true,
	})
	Dress.box(F, "GateMailbox", -4.05, 1.48, YW + 0.16, 0.28, 0.34, 0.12, {
		color = rgb(164, 166, 170),
		material = METAL,
	})
	addrPlate(F, -4.05, 1.98, YW + 0.16, "7")
	cctvCam(F, 6.35, 2.68, YW + 0.12)
	downpipe(F, 6.35, 0.1, TOP, 0.02, INK)
	dressBackAndSides({ L, R, B }, { VB + 1.85, VB + 4.7 }, WHITE, GLASS_BLUE, TOP)
end

-- ============================================================================
-- 3) 강남11길 13: 갈색 벽돌(rgb 118,80,70) 0.65m 상승 대지 + 2층 셋백 +
--    9m 폭 진녹색 리브 어닝(0.85m 돌출) + 좌측 개방 현관 포치·4단 계단·난간 + 원목 작업벤치 테이블·화분
-- 주의: R(SSE) 은 강남11길 15 와 0.22m 간극 → R 돌출 0.04m 이하.
-- 근거: AUDIT.md L62 + PAIRS2/Gangnam11__강남11길_13.jpg (5bNBb8zO_iBOMYN-00G9lw:52)
-- ============================================================================
Gangnam11["강남11길 13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, B = b.front, b.left, b.back
	local h = b.W / 2
	local VB = 0.65 -- 상승 대지 높이 (0.65m)
	local brick: Dress.Look = { color = rgb(118, 80, 70), family = "brick_red" }
	local plinthLook: Dress.Look = { color = rgb(124, 122, 118), family = "painted_concrete" }
	local slabW: Dress.Look = { color = rgb(224, 222, 218), family = "painted_concrete" }
	local woodTable: Dress.Look = { color = rgb(156, 112, 66), family = "wood_slat" }
	local greenAwning = rgb(18, 82, 64)
	local silver: Dress.Look = { color = PIPE_SILVER, material = METAL }

	-- 0.65m 상승 기단 + 1층 본채(좌측 현관 포치는 문이 가리지 않도록 상부 캔틸레버 캐노피만 돌출!) + 2층 셋백 2단
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, plinthLook)
	Dress.mass(F, "Body1F", -h, h, VB, VB + 3.65, 0, b.D, brick)
	Dress.mass(F, "Upper2F", -4.4, 3.6, VB + 3.65, VB + 5.75, 1.3, b.D - 0.5, brick)
	Dress.mass(F, "Upper2FLeft", -4.4, 0.5, VB + 5.75, VB + 6.35, 1.8, b.D - 1.4, brick)
	-- 흰 수평 슬래브 띠 + 좌측 캔틸레버 현관 처마 캐노피(PAIRS2 13 실측: 현관문이 정면에서 선명하게 보임!)
	Dress.box(F, "SlabBand1", 0.95, VB + 2.95, 0.08, b.W - 2.0, 0.32, 0.16, slabW)
	Dress.box(F, "SlabBand2", -0.4, VB + 4.95, -1.24, 8.1, 0.28, 0.14, slabW)
	Dress.box(F, "EntryHoodBrick", -4.85, VB + 3.85, 0.26, 2.0, 0.72, 0.62, brick)
	Dress.box(F, "EntryHoodWhite", -4.85, VB + 3.16, 0.28, 2.04, 0.66, 0.66, slabW)

	-- 9.0m 폭 진녹색 리브 어닝(0.85m 돌출! PAIRS2 13 실측 좌·우 2연속 스팬)
	ribbedAwning(F, -1.65, VB + 2.46, 2.75, 0.85, 0.26, greenAwning, 3)
	ribbedAwning(F, 2.65, VB + 2.46, 6.25, 0.85, 0.26, greenAwning, 5)

	-- 우측 대형 3연 거실창 + 좌측 세로 방범창 + 현관문 풀 어셈블리(문 노출 100%!) + 4단 콘크리트 계단 + 손잡이 난간
	windowRich(F, 2.15, VB + 1.48, 4.35, 1.48, { frame = WHITE, glass = GLASS_DARK, cols = 3 })
	windowRich(F, -3.25, VB + 1.52, 0.66, 1.24, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 1,
		grille = INK,
	})
	doorDetail(F, -4.85, VB, 0.02, 1.26, 2.34, rgb(28, 46, 40), rgb(34, 58, 48), {
		glass = true,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	-- 좌측 4단 콘크리트 진입 계단(0 -> 0.65m, w = 0.04..1.24m, 도보 완전 도달!) + 스테인리스 경사 난간
	for i = 0, 3 do
		Dress.box(
			F,
			"EntryStep",
			-4.85,
			0.08 + i * 0.16,
			1.10 - i * 0.28,
			1.62,
			0.16,
			0.30,
			plinthLook,
			true
		)
	end
	Dress.box(F, "StairPostBot", -4.02, 0.45, 1.18, 0.05, 0.90, 0.05, silver)
	Dress.box(F, "StairPostTop", -4.02, VB + 0.45, 0.22, 0.05, 0.90, 0.05, silver)
	local sRail =
		Dress.box(F, "StairHandrail", -4.02, 0.45 + VB * 0.5 + 0.42, 0.70, 0.05, 0.05, 1.22, silver)
	sRail.CFrame *= CFrame.Angles(math.atan2(VB, 0.96), 0, 0)
	wallLantern(F, -3.98, VB + 2.25, 0.05)

	-- 우측 원목 작업벤치 테이블(상판+4다리+하단 선반) + 봄 진달래/라일락 화단 + 화분 + 가느다란 흰 접힌 파라솔
	Dress.box(F, "PatioTableTop", 3.35, 0.86, 0.58, 2.15, 0.07, 0.68, woodTable, true)
	Dress.box(F, "PatioTableShelf", 3.35, 0.28, 0.58, 1.95, 0.05, 0.54, woodTable)
	for _, lx in { 2.38, 4.32 } do
		for _, lz in { 0.30, 0.86 } do
			Dress.box(F, "PatioTableLeg", lx, 0.42, lz, 0.07, 0.86, 0.07, woodTable)
		end
	end
	placeShrubOnFace(
		F,
		"TableLilac",
		1.35,
		0.02,
		0.55,
		1.15,
		1.15,
		0.85,
		rgb(146, 114, 152),
		"azalea"
	)
	pottedPlant(F, 0.55, 0.02, 0.45, 0.34, 0.34, rgb(146, 86, 62), rgb(82, 120, 56), "boxwood")
	pottedPlant(F, 1.95, 0.02, 0.45, 0.28, 0.28, rgb(174, 166, 156), rgb(88, 128, 64), "pot_plant")
	-- 가느다란 흰 접힌 파라솔(PAIRS2 13 좌측 실측 — 회색 기둥 금지!)
	Dress.box(F, "ParasolPole", -2.15, 0.92, 0.42, 0.035, 1.85, 0.035, silver)
	local pCloth = Dress.box(F, "ParasolFolded", -2.15, 1.18, 0.42, 0.85, 0.14, 0.14, {
		color = WHITE,
		material = FABRIC,
	})
	pCloth.Shape = Enum.PartType.Cylinder
	pCloth.CFrame *= CFrame.Angles(0, 0, math.pi / 2)

	gasPipeAndMeter(F, -5.55, 0.15, VB + 2.8, 0.02, true)
	addrPlate(F, -3.95, VB + 2.02, 0.08, "13")
	-- 옥상 파라펫(R 면 외측 돌출 0m) + 물탱크
	local capLook: Dress.Look = { color = rgb(98, 62, 52), material = METAL }
	for _, pf in { F, B, L, b.right } do
		local long = if pf == F or pf == B then pf.width - 0.04 else pf.width - 0.4
		Dress.box(pf, "Parapet", 0, VB + 3.82, -0.1, long, 0.32, 0.2, brick, true)
		Dress.box(pf, "Coping", 0, VB + 4.02, -0.1, long, 0.08, 0.2, capLook)
	end
	rooftopTank(F, 1.6, VB + 5.78, b.D - 2.6)
	dressBackAndSides({ L, B }, { VB + 1.6 }, WHITE, GLASS_BLUE, VB + 4.0)
end

-- ============================================================================
-- 4) 강남11길 15: 도로변(w=2.65m) 밝은 골판 금속 리브 차고 + 좌측 대형 경사 태양열 온수기(삼각 강철 트러스·
--    은색 단열 배관) + 우측 짙은 목재 미닫이 대문·강철 램프 + 배후 회색 주택 경사지붕군
-- 주의: L(NNW) 은 강남11길 13 과 0.22m 간극 → L 돌출 0.04m 이하.
-- 근거: AUDIT.md L63 + PAIRS2/Gangnam11__강남11길_15.jpg (YAf0uF2Ib4BeQj537pGt8Q:60)
-- ============================================================================
Gangnam11["강남11길 15"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h = b.W / 2
	local GW = 2.65 -- 도로변 전면 차고·대문 돌출 위치 (도로까지 4.6m 여유!)
	local GTOP = 3.15
	local corrugated: Dress.Look = { color = rgb(206, 206, 202), family = "metal_panel" }
	local sidingW: Dress.Look = { color = rgb(216, 214, 208), family = "dryvit" }
	local darkGate: Dress.Look = { color = rgb(34, 28, 24), family = "wood_slat" }
	local roofGray: Dress.Look = { color = rgb(52, 56, 64), family = "metal_panel" }
	local roofBlueGray: Dress.Look = { color = rgb(44, 58, 76), family = "metal_panel" }
	local solarBlue: Dress.Look = { color = rgb(32, 44, 66), material = METAL, reflect = 0.24 }
	local silver: Dress.Look = { color = rgb(194, 198, 204), material = METAL }
	local concretePlinth: Dress.Look = { color = rgb(142, 138, 132), family = "painted_concrete" }

	-- 배후 본채(w = 0..-b.D) + 회색 금속 경사지붕군(PAIRS2 15 실측: 차고 뒤로 보이는 회색·청회색 주택 지붕들!)
	Dress.mass(F, "HouseCore", -h, h, -0.04, 3.65, 0.2, b.D, sidingW)
	Dress.mass(F, "RearUpperWall", -3.8, 3.8, 3.65, 4.95, 2.2, b.D - 0.6, {
		color = rgb(192, 194, 196),
		family = "painted_concrete",
	})
	windowRich(
		F,
		-0.4,
		4.35,
		1.85,
		0.85,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -2.18 }
	)
	Dress.box(F, "RearRoofMain", 0, 5.12, -b.D * 0.5 - 1.0, 8.2, 0.24, b.D - 1.6, roofGray, true)
	local rearSlopeR =
		Dress.box(F, "RearRoofSlopeR", 3.6, 4.65, -4.5, 4.6, 0.20, 4.2, roofBlueGray, true)
	rearSlopeR.CFrame *= CFrame.Angles(math.rad(14), 0, math.rad(-10))
	Dress.box(F, "RearRoofGableL", -4.2, 4.15, -3.5, 3.8, 0.20, 4.4, roofGray, true)

	-- 도로변(w = 0..GW) 차고 지붕·기단·밝은 골판 금속 전면 차고벽(수평 리브 촘촘히 용접!)
	Dress.box(
		F,
		"GarageRoofDeck",
		0,
		GTOP,
		GW * 0.5 - 0.1,
		b.W - 0.08,
		0.22,
		GW + 0.3,
		roofGray,
		true
	)
	Dress.box(F, "GarageSideR", h - 0.14, GTOP * 0.5, GW * 0.5, 0.24, GTOP, GW, sidingW, true)
	Dress.box(F, "GarageCurb", -2.7, 0.16, GW, 7.55, 0.40, 0.34, concretePlinth, true)
	-- 좌측 2연 밝은 골판 금속 차고벽(수평 리브 간격 0.12m!) + 중앙 선홈통 + 상단 아연도금 처마
	Dress.box(F, "CorrugatedWall", -2.7, 1.68, GW, 7.45, 2.66, 0.14, corrugated, true)
	weldedJoints(
		F,
		"CorrugatedRibs",
		-6.35,
		0.95,
		0.44,
		2.94,
		0.12,
		nil,
		GW + 0.082,
		rgb(146, 148, 152)
	)
	Dress.box(F, "GarageCenterSeam", -2.7, 1.68, GW + 0.08, 0.08, 2.66, 0.06, silver)
	downpipe(F, -2.7, 0.14, 3.05, GW + 0.08, PIPE_SILVER)
	Dress.box(F, "GarageEaveTrim", -2.7, 3.06, GW + 0.08, 7.62, 0.16, 0.24, silver)
	addrPlate(F, 0.62, 2.18, GW + 0.10, "15")

	-- 우측 짙은 목재 미닫이 대문 + 강철 포털 프레임 + 상부 개방 틈(안쪽 마당 창 보임) + 진입 계단 + 붉은 강철 램프!
	Dress.box(F, "GatePostL", 1.15, 1.52, GW, 0.12, 3.04, 0.14, silver, true)
	Dress.box(F, "GatePostR", 6.18, 1.52, GW, 0.14, 3.04, 0.14, silver, true)
	Dress.box(F, "GateHeader", 3.68, 3.02, GW, 5.18, 0.16, 0.20, silver)
	Dress.box(F, "CourtyardBackWall", 3.68, 1.65, 0.06, 5.1, 3.0, 0.14, {
		color = rgb(196, 186, 166),
		family = "dryvit",
	})
	windowRich(
		F,
		4.65,
		2.35,
		1.65,
		0.95,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = 0.12, stain = false }
	)
	Dress.box(F, "WoodGateLeaf", 3.66, 1.38, GW - 0.02, 4.88, 2.22, 0.08, darkGate, true)
	weldedJoints(
		F,
		"WoodGatePlanks",
		1.32,
		6.02,
		0.34,
		2.44,
		2.08,
		0.24,
		GW + 0.028,
		rgb(20, 16, 14)
	)
	Dress.box(F, "GateTrack", 3.66, 2.54, GW + 0.02, 5.02, 0.07, 0.09, silver)
	-- 대문 아래 콘크리트 계단 + 우측 붉은 강철 차량 램프(w = GW..3.88m) + 빨간 코너 수거함
	Dress.box(F, "GateStep", 2.95, 0.10, GW + 0.22, 3.4, 0.24, 0.44, concretePlinth, true)
	local ramp = Dress.box(F, "DriveSteelRamp", 5.38, 0.13, GW + 0.62, 1.48, 0.07, 1.24, {
		color = rgb(118, 56, 48),
		material = METAL,
	}, true)
	ramp.CFrame *= CFrame.Angles(math.rad(11), 0, 0)
	Dress.box(F, "RedBin", 6.32, 0.56, GW + 0.16, 0.32, 0.78, 0.28, {
		color = RED_MAIL,
		material = METAL,
	})

	-- 좌측 지붕 위 대형 경사 태양열 온수기(PAIRS2 15 실측: w=0.1..2.3m, 42° 급경사, 개방 강철 삼각 트러스 + 은색 배관 2줄!)
	local sU0, sU1 = -5.45, -1.65
	local sUm = (sU0 + sU1) * 0.5
	for _, bx in { -5.35, -4.15, -2.95, -1.75 } do
		Dress.box(F, "SolarLegF", bx, GTOP + 0.30, GW - 0.38, 0.06, 0.60, 0.06, silver)
		Dress.box(F, "SolarLegB", bx, GTOP + 1.15, 0.42, 0.06, 2.24, 0.06, silver)
		local diag = Dress.box(
			F,
			"SolarDiag",
			bx,
			GTOP + 0.72,
			(GW - 0.38 + 0.42) * 0.5,
			0.045,
			0.045,
			2.15,
			silver
		)
		diag.CFrame *= CFrame.Angles(math.rad(28), 0, 0)
		local strut = Dress.box(
			F,
			"SolarStrut",
			bx,
			GTOP + 1.26,
			(GW - 0.38 + 0.42) * 0.5,
			0.05,
			0.05,
			2.45,
			silver
		)
		strut.CFrame *= CFrame.Angles(math.rad(42), 0, 0)
	end
	for _, cx in { -4.9, -3.55, -2.2 } do
		local col =
			Dress.box(F, "SolarCollector", cx, GTOP + 1.28, 1.38, 1.22, 0.08, 2.38, solarBlue)
		col.CFrame *= CFrame.Angles(math.rad(42), 0, 0)
		Dress.box(F, "SolarFrame", cx, GTOP + 1.28, 1.38, 1.26, 0.05, 2.44, silver).CFrame =
			col.CFrame
	end
	local tank = Dress.box(F, "SolarTank", sUm, GTOP + 2.26, 0.45, 3.85, 0.62, 0.62, silver)
	tank.Shape = Enum.PartType.Cylinder
	-- 은색 호일 보온 배관 2가닥(좌측 탱크 끝에서 아래로 루프)
	for _, px in { -5.58, -5.36 } do
		Dress.box(F, "SolarFlexPipe", px, GTOP + 1.18, 0.65, 0.11, 2.28, 0.11, silver)
	end
	-- 우측 지붕 태양광 PV 3열
	for _, px in { 1.2, 2.9, 4.6 } do
		local pv = Dress.box(F, "SolarPV", px, GTOP + 0.44, 0.45, 1.55, 0.06, 2.6, solarBlue)
		pv.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
	end
	dressBackAndSides({ R, B }, { 1.72 }, WHITE, GLASS_DARK, 3.65)
end

-- ============================================================================
-- 5) 강남11길 18: 1.65m 자연 조경석 경사 축대 위 2층 주택 + 3단 정밀 다이아몬드 목재 격자 펜스 +
--    목재 데크(y=1.95m) + 검은 스크롤 장식 철제 난간 + 좌측 7단 콘크리트 진입 계단
-- 주의: B(WSW) 는 d3_083 인접 → B 돌출 0.04m 이하.
-- 근거: AUDIT.md L64 + PAIRS2/Gangnam11__강남11길_18.jpg (jxPQSJx5kN6t-rsiHqA2cg:244)
-- ============================================================================
Gangnam11["강남11길 18"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.91, 0, -0.42) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local VB = 1.65 -- 1.65m 경사 대지 상승!
	local TOP = VB + 5.15 -- 6.80m
	local brick: Dress.Look = { color = rgb(154, 126, 102), family = "brick_beige" }
	local grayStone: Dress.Look = { color = rgb(94, 98, 104), family = "granite_panel" }
	local plinthStone: Dress.Look = { color = rgb(78, 80, 82), family = "slate_stone" }
	local boulderA: Dress.Look = { color = rgb(96, 98, 100), family = "slate_stone" }
	local boulderB: Dress.Look = { color = rgb(78, 80, 78), family = "slate_stone" }
	local woodDark: Dress.Look = { color = rgb(104, 72, 46), family = "wood_slat" }
	local woodPost: Dress.Look = { color = rgb(86, 56, 34), family = "wood_slat" }
	local roofDark: Dress.Look = { color = rgb(34, 38, 44), material = METAL }
	local ironDark: Dress.Look = { color = rgb(30, 32, 36), material = METAL }
	local stepConc: Dress.Look = { color = rgb(146, 144, 140), family = "painted_concrete" }

	-- 1.65m 하부 조경석 축대 기단 + 좌측 황갈색 벽돌 본채 + 우측 풍화 암회색 화강석 증축부
	Dress.mass(F, "StonePlinth", -h, h, -0.04, VB, 0, b.D, plinthStone)
	Dress.mass(F, "BrickWing", -h, -0.9, VB, TOP, 0.35, b.D, brick)
	Dress.mass(F, "GrayWing", -0.9, h, VB, TOP, 0, b.D - 1.2, grayStone)
	-- 경사 자연 조경석 축대(w = 0.2..2.22m, 2단 경사 적층 16개 각진 자연석 + 틈새 고사리/이끼!)
	local lowerRocks = { -4.2, -3.05, -1.9, -0.65, 0.55, 1.75, 2.95, 4.15 }
	for i, bx in lowerRocks do
		local bw = 1.18 + (i % 2) * 0.22
		local bh = 0.88 + (i % 3) * 0.14
		local rock = Dress.box(
			F,
			"SlopeBoulderLo",
			bx,
			bh * 0.5 - 0.04,
			1.62 + (i % 2) * 0.18,
			bw,
			bh,
			0.88,
			if i % 2 == 0 then boulderA else boulderB,
			true
		)
		rock.CFrame *= CFrame.Angles(
			math.rad(-6),
			math.rad((i * 11) % 19 - 9),
			math.rad((i * 7) % 11 - 5)
		)
	end
	local upperRocks = { -4.0, -2.85, -0.45, 0.78, 2.02, 3.25, 4.25 }
	for i, bx in upperRocks do
		local bw = 1.15 + (i % 2) * 0.20
		local bh = 0.82 + (i % 3) * 0.12
		local rock = Dress.box(
			F,
			"SlopeBoulderHi",
			bx,
			0.92 + bh * 0.42,
			0.92 + (i % 2) * 0.16,
			bw,
			bh,
			0.84,
			if i % 2 == 0 then boulderB else boulderA,
			true
		)
		rock.CFrame *= CFrame.Angles(
			math.rad(-8),
			math.rad((i * 13) % 17 - 8),
			math.rad((i * 5) % 9 - 4)
		)
	end
	for _, mx in { -3.5, 0.1, 1.4, 2.7, 3.9 } do
		placeShrubOnFace(F, "RockFern", mx, 0.72, 1.45, 0.72, 0.45, 0.52, rgb(76, 108, 52), "fern")
	end

	-- 깊은 암회색 처마 지붕 + 후면 태양광
	Dress.box(
		F,
		"RoofEaveL",
		(-h - 0.9) / 2,
		TOP + 0.16,
		-(0.35 + b.D) / 2 + 0.35,
		h - 0.4,
		0.28,
		b.D + 0.65,
		roofDark,
		true
	)
	Dress.box(
		F,
		"RoofCapR",
		(-0.9 + h) / 2,
		TOP + 0.14,
		-(b.D - 1.2) / 2 + 0.2,
		h + 1.1,
		0.24,
		b.D - 0.8,
		roofDark,
		true
	)
	local pv = Dress.box(B, "SolarBack", 0.6, TOP + 0.42, -2.5, 3.6, 0.06, 2.2, {
		color = rgb(34, 46, 68),
		material = METAL,
		reflect = 0.2,
	})
	pv.CFrame *= CFrame.Angles(math.rad(16), 0, 0)

	-- 우측 회색 석재 전면(v = VB = 1.65m 상승!): 대형 흰 프레임 슬라이딩 유리문 + 2층 창 + 어닝 + 실외기
	windowRich(F, 1.95, VB + 1.45, 3.35, 2.22, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	windowRich(F, 1.95, VB + 3.85, 2.65, 1.25, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	ribbedAwning(F, 1.95, VB + 2.82, 4.1, 0.75, 0.22, rgb(42, 44, 48), 4)
	acUnit(F, 4.18, VB + 3.82, 0.02, true, 0.7)
	wallLantern(F, -0.35, VB + 1.95, 0.04)

	-- 시그니처 3단 정밀 다이아몬드 목재 격자 펜스 + 1.95m 목재 데크 + 검은 스크롤 장식 철제 난간(PAIRS2 18 실측!)
	local DW = 1.92
	Dress.box(F, "DeckFloor", 1.95, 1.92, DW * 0.5, 5.55, 0.14, DW + 0.12, woodDark, true)
	Dress.box(F, "DeckFascia", 1.95, 1.90, DW + 0.04, 5.62, 0.16, 0.08, woodPost)
	for _, px in { -0.78, 0.98, 2.75, 4.55 } do
		Dress.box(F, "DeckPost", px, 1.52, DW + 0.02, 0.13, 3.12, 0.13, woodPost, true)
	end
	-- Tier 3 (상단 데크 스커트 정밀 다이아몬드 격자: y = 1.32..1.84m)
	weldedDiamondLattice(F, "DeckLatticeT3", 1.90, 1.32, DW, 5.32, 0.52, 0.20, woodDark, false)
	-- Tier 2 (중단 조경석 경사 정밀 다이아몬드 격자: y = 0.70..1.20m)
	weldedDiamondLattice(F, "DeckLatticeT2", 1.90, 0.70, DW, 5.32, 0.50, 0.20, woodDark, false)
	-- 데크 위 검은 스크롤 장식 철제 난간(y = 1.98..3.06m, 1파트 Union!)
	weldedOrnamentalIron(F, "PorchRailDeck", 1.90, 1.98, DW + 0.02, 5.32, 1.08, ironDark, {
		spindles = 18,
		scrollBandY = 0.54,
		scrollH = 0.64,
	})

	-- 좌측 7단 콘크리트 진입 계단(u = -1.78, w = 2.15 -> 0.25m, 0 -> 1.65m 도보 완전 도달!) + 현관문 + 1단 앞쪽 격자대문(Tier 1)
	for i = 0, 6 do
		Dress.box(
			F,
			"PathStair",
			-1.78,
			0.12 + i * 0.23,
			2.05 - i * 0.28,
			1.35,
			0.24,
			0.30,
			stepConc,
			true
		)
	end
	doorDetail(F, -1.78, VB, -0.32, 1.12, 2.18, INK, rgb(76, 54, 42), { glass = true, mat = false })
	windowRich(
		F,
		-3.25,
		VB + 1.35,
		1.55,
		1.15,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.32 }
	)
	windowRich(
		F,
		-3.25,
		VB + 3.65,
		1.65,
		1.2,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.32 }
	)
	-- Tier 1 (도로변 좌측 목재 다이아몬드 격자 대문 + 천연 원목 번호판 게시판 + 빨간 우체통, w = 2.22m)
	Dress.box(F, "GatePostL", -3.95, 0.78, 2.22, 0.12, 1.62, 0.12, woodPost, true)
	Dress.box(F, "GatePostR", -2.32, 0.88, 2.22, 0.13, 1.82, 0.13, woodPost, true)
	weldedDiamondLattice(F, "LotFenceGateT1", -3.14, 0.24, 2.22, 1.56, 1.12, 0.20, woodDark, false)
	Dress.box(F, "WoodBoardSign", -4.42, 0.88, 2.22, 0.96, 0.84, 0.08, {
		color = rgb(168, 128, 82),
		family = "wood_slat",
	})
	Dress.box(F, "MailboxRed", -4.72, 1.25, 2.28, 0.24, 0.34, 0.14, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(F, -4.35, 0.94, 2.29, "18")
	dressBackAndSides({ L, R }, { VB + 1.4, VB + 3.6 }, WHITE, GLASS_BLUE, TOP)
	windowRich(B, 2.6, VB + 1.4, 1.35, 1.15, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	windowRich(B, 2.6, VB + 3.6, 1.35, 1.15, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	ventCap(B, -2.2, VB + 1.2, 0)
end

-- ============================================================================
-- 6) 강남11길 22: 1.2m 상승 대지 회갈색 벽돌 1층+다락 박공주택 + 회색 스탠딩심 금속 박공지붕 +
--    도로변(w=2.20m) 자연석(잡석) 대문 프레임·차고 셔터·흰 장식 아치 양개 철대문 + 정밀 다이아몬드 목재 난간
-- 근거: AUDIT.md L65 + PAIRS2/Gangnam11__강남11길_22.jpg (jxPQSJx5kN6t-rsiHqA2cg:154)
-- ============================================================================
Gangnam11["강남11길 22"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local VB = 1.20 -- 상승 대지 높이 (1.20m)
	local TOP = VB + 3.65 -- 4.85m
	local grayBrick: Dress.Look = { color = rgb(104, 102, 102), family = "brick_beige" }
	local rubbleA: Dress.Look = { color = rgb(124, 98, 76), family = "slate_stone" }
	local rubbleB: Dress.Look = { color = rgb(104, 82, 64), family = "slate_stone" }
	local stoneCap: Dress.Look = { color = rgb(146, 126, 104), family = "granite_panel" }
	local roofGray: Dress.Look = { color = rgb(54, 58, 64), family = "metal_panel" }
	local shutterPale = rgb(218, 220, 222)
	local woodBrown: Dress.Look = { color = rgb(108, 72, 48), family = "wood_slat" }
	local whiteIron: Dress.Look = { color = rgb(232, 232, 228), material = METAL }

	-- 1.2m 상승 기단 + 상부 회갈색 벽돌 본체
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, rubbleB)
	Dress.mass(F, "UpperBody", -h, h, VB, TOP, 0.25, b.D, grayBrick)
	-- NNW(R)·SSE(L) 박공벽 + 촘촘한 회색 스탠딩심 금속 박공지붕(ribStep = 0.65m! PAIRS2 22 실측!)
	local roofSpan = R.width - 0.25
	local roofR: Dress.Face = {
		cf = R.cf * CFrame.new(V(0.125, 0, 0) * SPM),
		width = roofSpan,
		parent = R.parent,
	}
	local roofL: Dress.Face = {
		cf = L.cf * CFrame.new(V(-0.125, 0, 0) * SPM),
		width = roofSpan,
		parent = L.parent,
	}
	Dress.gable(roofR, "GableR", TOP, roofSpan, 2.05, 0.25, grayBrick)
	Dress.gable(roofL, "GableL", TOP, roofSpan, 2.05, 0.25, grayBrick)
	Dress.pitched(roofR, roofSpan, b.W, TOP, 2.05, 0.26, roofGray, 0.65)
	Dress.box(F, "RoofGutterF", 0, TOP - 0.04, 0.02, b.W + 0.4, 0.10, 0.12, roofGray)

	-- 도로변(w = 2.20m!) 거친 잡석(Rubble Stone) 옹벽·차고 프레임·흰 장식 아치 양개 철대문 + 상부 목재 다이아몬드 테라스
	local YW = 2.20
	Dress.box(F, "TerraceSlab", 0, 2.22, YW * 0.5, b.W, 0.24, YW, stoneCap, true)
	Dress.box(F, "RubbleSideL", -h + 0.18, 1.12, YW * 0.5, 0.36, 2.32, YW, rubbleA, true)
	Dress.box(F, "RubbleSideR", h - 0.18, 1.12, YW * 0.5, 0.36, 2.32, YW, rubbleA, true)
	-- 전면 잡석 차고 포털(좌·중·우 두꺼운 잡석 기둥 + 상인방 + 입체 잡석 릴리프!)
	Dress.box(F, "RubblePierL", -3.45, 1.14, YW, 0.60, 2.36, 0.42, rubbleA, true)
	Dress.box(F, "RubblePierM", 0.22, 1.14, YW, 0.62, 2.36, 0.42, rubbleA, true)
	Dress.box(F, "RubblePierR", 3.45, 1.14, YW, 0.60, 2.36, 0.42, rubbleA, true)
	Dress.box(F, "RubbleLintel", 0, 2.18, YW, b.W + 0.06, 0.36, 0.46, rubbleB, true)
	for i = 0, 7 do
		local sx = -3.3 + i * 0.94
		Dress.box(
			F,
			"RubbleRelief",
			sx,
			2.18 + ((i % 2) - 0.5) * 0.06,
			YW + 0.23,
			0.48 + (i % 3) * 0.10,
			0.22,
			0.06,
			if i % 2 == 0 then rubbleA else rubbleB
		)
	end
	-- 좌측 연회색 차고 롤러 셔터(주황빛 띠 1줄, PAIRS2 22 실측!) + 우측 목재 문 + 흰 장식 아치 양개 대문!
	shutterDetail(F, -1.62, 0.04, YW - 0.08, 3.06, 1.94, shutterPale, rgb(146, 154, 162), {
		{ 0.55, rgb(194, 134, 88) },
	})
	wallLantern(F, -3.45, 1.98, YW + 0.22)
	wallLantern(F, 0.22, 1.98, YW + 0.22)
	doorDetail(
		F,
		1.85,
		0.08,
		YW - 0.35,
		1.08,
		1.92,
		INK,
		rgb(88, 58, 38),
		{ glass = false, mat = false }
	)
	weldedOrnamentalIron(F, "LotFenceGate", 1.85, 0.04, YW + 0.22, 2.62, 1.92, whiteIron, {
		archRise = 0.26,
		spindles = 16,
		midBar = true,
		scrollBandY = 1.12,
		scrollH = 0.44,
		doubleLeaf = true,
		solid = true,
	})
	Dress.box(F, "GateMailbox", 3.45, 1.38, YW + 0.26, 0.26, 0.32, 0.12, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(F, 3.45, 1.84, YW + 0.26, "22")
	-- 잡석 옹벽 위 정밀 다이아몬드 목재 격자 테라스 난간 + 기둥 5개 + 전면·박공면 창
	for _, pu in { -3.55, -1.78, 0, 1.78, 3.55 } do
		Dress.box(F, "DeckPost", pu, 2.86, YW - 0.06, 0.11, 1.06, 0.11, woodBrown)
	end
	weldedDiamondLattice(
		F,
		"PorchRailFront",
		0,
		2.38,
		YW - 0.06,
		b.W - 0.24,
		0.92,
		0.22,
		woodBrown,
		false
	)
	placeShrubOnFace(
		F,
		"TerraceBush",
		2.4,
		2.36,
		YW - 0.45,
		1.1,
		0.65,
		0.65,
		rgb(82, 114, 56),
		"boxwood"
	)
	windowRich(
		F,
		-1.55,
		VB + 2.55,
		2.05,
		0.98,
		{ frame = INK, glass = GLASS_DARK, cols = 2, w = -0.24 }
	)
	windowRich(
		F,
		1.65,
		VB + 2.55,
		1.65,
		0.98,
		{ frame = INK, glass = GLASS_DARK, cols = 2, w = -0.24 }
	)
	windowRich(R, 0.125, VB + 2.55, 2.25, 1.12, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(R, 0.125, TOP + 0.72, 1.25, 0.78, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	downpipe(F, -3.52, 0.1, TOP, 0.04, INK)
	dressBackAndSides({ L, B }, { VB + 2.5 }, INK, GLASS_DARK, TOP)
end

-- ============================================================================
-- 7) 강남11길 30: 코너 모던 밝은 회색 판석 2층 빌라 + 삼색 줄무늬 셔터(청·황·적 + 상단 통풍 슬롯) +
--    2단 정밀 다이아몬드 목재 격자 테라스 + 몰딩 자연석(크레이지스톤) 옹벽 + 촘촘한 흑색 피켓 펜스
-- 근거: AUDIT.md L65 + PAIRS2/Gangnam11__강남11길_30.jpg (V9jEfT:248, AoMerj:352)
-- ============================================================================
Gangnam11["강남11길 30"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local hl = L.width / 2 -- 6.75m
	local panelLight: Dress.Look = { color = rgb(198, 198, 196), family = "granite_panel" }
	local crazyWall: Dress.Look = { color = rgb(156, 152, 142), family = "painted_concrete" }
	local crazyStone: Dress.Look = { color = rgb(174, 168, 154), family = "slate_stone" }
	local crazyMortar: Dress.Look = { color = rgb(98, 94, 86), family = "painted_concrete" }
	local retainCap: Dress.Look = { color = rgb(134, 130, 122), family = "painted_concrete" }
	local trimDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local goldBar: Dress.Look = { color = rgb(200, 174, 98), material = METAL, reflect = 0.28 }
	local redCanopy: Dress.Look = { color = rgb(164, 30, 38), material = METAL }
	local woodDark: Dress.Look = { color = rgb(62, 38, 28), family = "wood_slat" }

	-- L(SSE) 좌표계 기준 3단 비대칭 모던 매스(granite_panel 자체 600mm 줄눈 사용!)
	Dress.mass(L, "WingLeft1F", -hl, -3.0, -0.04, 3.6, 0.3, F.width, panelLight)
	Dress.mass(L, "MainCenter", -3.0, 2.4, -0.04, 6.4, 0.1, F.width, panelLight)
	Dress.mass(L, "TowerBack1F", 2.4, hl, -0.04, 2.45, 0, F.width, panelLight)
	Dress.mass(L, "TowerPorchBackWall", 2.4, hl, 2.45, 4.65, 3.4, F.width, panelLight)
	Dress.mass(L, "TowerUpperTop", 2.4, hl, 4.65, 7.3, 0, F.width, panelLight)
	Dress.box(F, "PorchColR", -0.52, 3.55, -0.15, 0.24, 2.2, 0.24, trimDark, true)
	Dress.box(L, "TowerPostL", 2.55, 2.325, -0.15, 0.28, 4.65, 0.28, trimDark, true)
	Dress.box(L, "TowerPostR", hl - 0.16, 2.325, -0.15, 0.28, 4.65, 0.28, trimDark, true)
	Dress.box(L, "TowerSoffit", 4.55, 4.6, -1.7, 4.2, 0.12, 3.4, woodDark)
	for _, du in { 3.55, 5.55 } do
		Dress.box(
			L,
			"SoffitLight",
			du,
			4.53,
			-1.65,
			0.18,
			0.03,
			0.18,
			{ color = WARM_GLOW, material = NEON }
		)
	end
	local roofC =
		Dress.box(L, "RoofMid", -0.3, 6.58, -F.width / 2, 5.7, 0.22, F.width + 0.3, trimDark, true)
	roofC.CFrame *= CFrame.Angles(0, 0, math.rad(-5))
	local roofT = Dress.box(
		L,
		"RoofTower",
		4.58,
		7.46,
		-F.width / 2,
		4.55,
		0.24,
		F.width + 0.3,
		trimDark,
		true
	)
	roofT.CFrame *= CFrame.Angles(0, 0, math.rad(-6))
	Dress.box(
		L,
		"RoofLeft1F",
		-4.85,
		3.7,
		-(0.3 + F.width) / 2,
		3.9,
		0.18,
		F.width - 0.1,
		trimDark,
		true
	)

	-- L(SSE) 정면 디테일(현관 + 빨간 캐노피 2개 + 창 + 금색 벽등 바)
	doorDetail(L, -1.9, 0.12, -0.12, 1.32, 2.32, INK, rgb(94, 58, 36), {
		glass = true,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	Dress.box(L, "RedCanopyDoor", -1.9, 2.66, 0.14, 1.7, 0.24, 0.44, redCanopy)
	windowRich(L, 0.75, 1.48, 2.52, 1.96, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.08 })
	Dress.box(L, "RedCanopyWin", 0.75, 2.62, 0.14, 2.84, 0.22, 0.42, redCanopy)
	windowRich(L, -0.45, 4.75, 0.64, 1.46, { frame = INK, glass = GLASS_DARK, cols = 1, w = -0.08 })
	windowRich(L, 0.65, 4.75, 0.64, 1.46, { frame = INK, glass = GLASS_DARK, cols = 1, w = -0.08 })
	windowRich(L, 4.65, 5.35, 2.18, 1.42, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(L, -4.65, 1.85, 1.62, 1.16, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.28 })
	for _, g in
		{
			{ -5.85, 2.25, 0.92, -0.26 },
			{ -5.5, 2.25, 0.92, -0.26 },
			{ -2.2, 5.1, 1.15, -0.06 },
			{ -1.35, 4.1, 0.85, -0.06 },
			{ 3.3, 5.7, 1.1, 0.04 },
			{ 5.9, 4.2, 0.9, 0.04 },
		}
	do
		Dress.box(L, "GoldBar", g[1], g[2], g[4], 0.16, g[3], 0.05, goldBar)
		Dress.box(L, "GoldBarGlow", g[1], g[2] - g[3] * 0.44, g[4] + 0.02, 0.1, 0.08, 0.03, {
			color = WARM_GLOW,
			material = NEON,
		})
	end

	-- F(ENE) 동측 도로면(PAIRS2 30 실측!): 삼색 줄무늬 셔터 + 흰 셔터 후드 + 상단 통풍 슬롯 +
	--   2단 정밀 다이아몬드 흑갈색 목재 테라스 + 우측 크림 패널·갈색 2연 창 + 실외기(펜스 뒤 배치!)
	shutterDetail(F, -2.18, 0.04, 0.06, 2.88, 2.28, rgb(216, 218, 220), rgb(224, 226, 228), {
		{ 0.72, rgb(184, 46, 46) },
		{ 1.28, rgb(222, 184, 48) },
		{ 1.80, rgb(64, 126, 184) },
	})
	-- 셔터 상단 통풍 슬롯(PAIRS2 30 실측!)
	for i = 0, 5 do
		Dress.box(
			F,
			"ShutterSlot",
			-3.1 + i * 0.36,
			2.08,
			0.105,
			0.16,
			0.035,
			0.015,
			{ color = INK }
		)
	end
	-- 2단 정밀 다이아몬드 흑갈색 목재 격자 테라스(PAIRS2 30 실측: 기존 성긴 X 제거!)
	weldedDiamondLattice(F, "PorchLatticeLo", -2.18, 2.54, 0.06, 3.04, 0.56, 0.18, woodDark, false)
	weldedDiamondLattice(F, "PorchLatticeHi", -2.18, 3.14, 0.06, 3.04, 0.54, 0.18, woodDark, false)
	Dress.box(F, "PorchMidRail", -2.18, 3.12, 0.08, 3.08, 0.07, 0.09, woodDark)
	-- 우측 크림 세로 골판 스크린 + 흑갈색 2연 창(PAIRS2 30 실측: 거슬리는 흰 창대·녹색 바 제거!)
	Dress.box(F, "EastCreamScreen", 1.85, 2.48, 0.05, 1.48, 1.32, 0.06, {
		color = rgb(224, 222, 214),
		family = "metal_panel",
	})
	windowRich(F, 1.85, 3.44, 1.42, 0.62, {
		frame = rgb(52, 40, 34),
		glass = GLASS_DARK,
		cols = 2,
		sill = rgb(52, 40, 34),
		stain = false,
	})
	windowRich(F, -2.18, 5.75, 2.2, 1.35, { frame = INK, glass = GLASS_DARK, cols = 2 })
	-- 실외기를 펜스 뒤쪽(w = 0.24)으로 넣어 펜스 앞으로 튀어나오지 않게 정리!
	acUnit(F, 0.45, 1.72, 0.06, false, 0.75)

	-- 몰딩 크레이지스톤(Crazy-Stone) 프리캐스트 옹벽 + 촘촘한 흑색 피켓 펜스(F: w=0.82m, L: w=2.25m!)
	local function crazyStoneWall(
		face: Dress.Face,
		uCenter: number,
		wallW: number,
		wallH: number,
		wPos: number,
		nameTag: string
	)
		Dress.box(
			face,
			"CrazyBase_" .. nameTag,
			uCenter,
			wallH * 0.5 - 0.02,
			wPos,
			wallW,
			wallH + 0.04,
			0.24,
			crazyWall,
			true
		)
		Dress.box(
			face,
			"CrazyCap_" .. nameTag,
			uCenter,
			wallH + 0.04,
			wPos,
			wallW + 0.08,
			0.12,
			0.30,
			retainCap,
			true
		)
		-- 프리캐스트 패널 세로 줄눈 + 몰딩 불규칙 크레이지스톤 릴리프(1파트 용접!)
		local pieces: { BasePart } = {}
		local u0 = uCenter - wallW * 0.5 + 0.16
		local u1 = uCenter + wallW * 0.5 - 0.16
		local row = 0
		local vy = 0.24
		while vy < wallH - 0.16 do
			local ux = u0 + (row % 2) * 0.22
			while ux < u1 - 0.18 do
				local sw = 0.34 + ((math.floor(ux * 7 + row * 3)) % 3) * 0.09
				local sh = 0.24 + ((math.floor(ux * 5 + row)) % 2) * 0.06
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = V(sw, sh, 0.045) * SPM
				p.CFrame = CFrame.new(V(ux + sw * 0.5 - uCenter, vy, 0) * SPM)
				p.Parent = face.parent
				table.insert(pieces, p)
				ux += sw + 0.07
			end
			vy += 0.34
			row += 1
		end
		if #pieces >= 2 then
			local mesh, center = Dress.weld(pieces, "CrazyRelief_" .. nameTag, crazyStone)
			mesh.CanCollide = false
			mesh.CFrame = face.cf * CFrame.new(V(uCenter, 0, wPos + 0.125) * SPM) * center
			mesh.Parent = face.parent
		end
		-- 패널 구분 세로 기둥선
		local px = uCenter - wallW * 0.5 + 1.35
		while px < uCenter + wallW * 0.5 - 0.5 do
			Dress.box(
				face,
				"CrazySeam",
				px,
				wallH * 0.5,
				wPos + 0.12,
				0.05,
				wallH,
				0.04,
				crazyMortar
			)
			px += 1.35
		end
	end

	-- 동측(F) 몰딩 크레이지스톤 옹벽(w = 0.78m) + 촘촘한 흑색 피켓 펜스(피켓 상단 돌출!)
	crazyStoneWall(F, 1.85, 4.25, 1.38, 0.78, "F")
	weldedRail(F, "LotFenceF", 1.85, 1.44, 0.78, 4.18, 0.96, 34, trimDark, false, false, 0.10)
	Dress.box(F, "EastYardSlab", 1.85, 0.68, 0.38, 4.15, 1.38, 0.72, crazyWall, true)

	-- 남측(L) 도로변(w = 2.25m!) 몰딩 크레이지스톤 옹벽 + 촘촘한 흑색 피켓 펜스 + 장식 대문 + 상승 마당
	local LW = 2.25
	crazyStoneWall(L, 1.45, L.width - 2.7, 1.34, LW, "L")
	weldedRail(
		L,
		"LotFenceL",
		1.45,
		1.40,
		LW,
		L.width - 2.75,
		0.94,
		72,
		trimDark,
		false,
		false,
		0.10
	)
	Dress.box(
		L,
		"SouthYardFill",
		1.45,
		0.42,
		LW * 0.5,
		L.width - 2.8,
		0.88,
		LW - 0.1,
		crazyWall,
		true
	)
	Dress.box(L, "GatePostL", -6.55, 0.96, LW, 0.16, 1.96, 0.16, trimDark, true)
	Dress.box(L, "GatePostR", -3.95, 0.96, LW, 0.16, 1.96, 0.16, trimDark, true)
	weldedOrnamentalIron(L, "LotFenceGate", -5.25, 0.06, LW, 2.45, 1.72, trimDark, {
		spindles = 14,
		midBar = true,
		scrollBandY = 1.05,
		scrollH = 0.42,
		doubleLeaf = true,
		solid = true,
	})
	Dress.box(L, "GatePostbox", -3.55, 1.45, LW + 0.14, 0.24, 0.32, 0.12, {
		color = rgb(72, 74, 78),
		material = METAL,
	})
	placeShrubOnFace(
		L,
		"YardAzalea",
		-6.0,
		0.1,
		LW - 0.65,
		0.95,
		0.72,
		0.8,
		rgb(184, 86, 124),
		"azalea"
	)
	placeShrubOnFace(
		L,
		"YardPineBush",
		1.2,
		0.86,
		LW - 0.85,
		1.35,
		1.45,
		1.1,
		rgb(64, 102, 56),
		"pine_dwarf"
	)
	placeShrubOnFace(
		L,
		"YardShrubR",
		4.1,
		0.86,
		LW - 0.85,
		1.25,
		0.92,
		0.9,
		rgb(86, 124, 62),
		"boxwood"
	)
	addrPlate(L, -5.75, 1.55, -0.26, "30")
	downpipe(L, -3.05, 0.1, 6.4, -0.06, INK)
	windowRich(R, -4.4, 5.1, 1.48, 1.16, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(R, 0.3, 4.9, 1.48, 1.16, { frame = INK, glass = GLASS_DARK, cols = 2 })
	dressBackAndSides({ B }, { 1.95 }, INK, GLASS_DARK, 6.4)
	gasPipeAndMeter(R, 3.2, 0.15, 4.2, 0, true)
end

-- ============================================================================
-- 8) 강남11길 32: 1.10m 상승 대지 + 8.2m 경사 콘크리트 진입로(WedgePart 성토+경사 슬래브,
--    미검증 Vacant_yard_060 정리!) + 4연 회색 리브 차고문·수평 손잡이·우측 흰 쪽문 +
--    2층 흑색 금속 스크린 테라스 난간·높은 반투명 퍼골라 캐노피 + 우측 진입 계단
-- 주의: L(WSW) 은 36 과 0.30m 간극 → L 돌출 0.04m 이하.
-- 근거: AUDIT.md L66 + PAIRS2/Gangnam11__강남11길_32.jpg (_f2YphcCV8mLPIuzYozo0Q:354)
-- ============================================================================
Gangnam11["강남11길 32"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	-- 앞마당 8m 경사 진입로 자리에 놓인 미검증 절차적 필러(하얀 큐브·잡초) 정리!
	clearUnverifiedYard(model, "yard_060")
	local F, R, B = b.front, b.right, b.back
	local h = b.W / 2
	local VB = 1.10 -- 상승 대지 높이 (1.10m)
	local bodyBlue: Dress.Look = { color = rgb(198, 206, 214), family = "dryvit" }
	local darkMetal: Dress.Look = { color = rgb(32, 36, 42), family = "metal_panel" }
	local darkScreen: Dress.Look = { color = rgb(26, 28, 32), material = METAL }
	local shutterGray = rgb(134, 138, 144)
	local driveConc: Dress.Look = { color = rgb(104, 102, 98), family = "painted_concrete" }
	local curbConc: Dress.Look = { color = rgb(146, 144, 140), family = "painted_concrete" }
	local silver: Dress.Look = { color = PIPE_SILVER, material = METAL }
	local palletWood: Dress.Look = { color = rgb(156, 128, 88), family = "wood_slat" }

	-- 1.10m 상승 기단 + 1층 차고부(VB..VB+3.55) + 2층 셋백 주거 본체(깊이 2.6m 셋백해 흑색 테라스·캐노피 강조!)
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, driveConc)
	Dress.mass(F, "Garage1F", -h, h, VB, VB + 3.55, 0, b.D, darkMetal)
	Dress.mass(F, "House2F", -h, h, VB + 3.55, VB + 6.55, 2.4, b.D, bodyBlue)
	Dress.box(
		F,
		"RoofCap2F",
		0,
		VB + 6.66,
		-b.D * 0.5 - 1.2,
		b.W + 0.08,
		0.22,
		b.D - 2.2,
		darkMetal,
		true
	)

	-- 8.2m 경사 콘크리트 진입로(PAIRS2 32 실측: w=8.2m y=0.16 -> w=0.0m y=1.10m, 틈 0 WedgePart 성토!)
	local driveLen = 8.20
	local driveRise = VB - 0.16 -- 0.94m
	Dress.box(
		F,
		"DriveCurbBase",
		0.0,
		0.06,
		driveLen * 0.5,
		b.W - 0.15,
		0.20,
		driveLen + 0.15,
		driveConc,
		true
	)
	local wedge = Instance.new("WedgePart")
	wedge.Name = "DriveSlopeEmbank"
	wedge.Anchored = true
	wedge.CanCollide = true
	wedge.Size = V(b.W - 0.2, driveRise, driveLen) * SPM
	-- WedgePart 고점은 로컬 +Z → pi 회전해 건물쪽(-Z)이 높고 도로쪽(+Z)이 낮도록 정렬!
	wedge.CFrame = F.cf
		* CFrame.new(V(0, 0.16 + driveRise * 0.5, driveLen * 0.5) * SPM)
		* CFrame.Angles(0, math.pi, 0)
	wedge.Color = driveConc.color
	wedge.Material = CONCRETE
	wedge.Parent = F.parent
	-- 도로 경계 화강석 턱 + 좌측 경계 옹벽·세워둔 목재 팔레트(PAIRS2 32 좌하단 실측!)
	Dress.box(
		F,
		"DriveStreetCurb",
		0.0,
		0.12,
		driveLen + 0.12,
		b.W - 0.1,
		0.24,
		0.24,
		curbConc,
		true
	)
	Dress.box(
		F,
		"DriveSideCurbL",
		-h + 0.18,
		0.45,
		driveLen * 0.5,
		0.26,
		0.96,
		driveLen,
		curbConc,
		true
	)
	-- 좌측 입구 세워둔 목재 팔레트 1조
	local pal =
		Dress.box(F, "LeanPallet", -3.45, 0.68, driveLen - 0.55, 1.35, 1.15, 0.14, palletWood)
	pal.CFrame *= CFrame.Angles(math.rad(-10), 0, 0)
	placeShrubOnFace(
		F,
		"DriveBushL",
		-4.45,
		0.25,
		driveLen - 1.5,
		0.95,
		0.72,
		0.8,
		rgb(186, 98, 128),
		"azalea"
	)
	-- 우측 경사 진입 계단 + 흑색 철제 난간(PAIRS2 32 우측 실측!)
	for i = 0, 5 do
		Dress.box(
			F,
			"RightDriveStep",
			4.65,
			0.18 + i * 0.16,
			3.8 - i * 0.58,
			0.95,
			0.18,
			0.60,
			{ color = rgb(94, 68, 48), family = "wood_slat" },
			true
		)
	end
	for _, rp in { { 3.80, 0.24 }, { 2.35, 0.64 }, { 0.90, 1.04 } } do
		Dress.box(F, "RightStepPost", 5.05, rp[2] + 0.44, rp[1], 0.05, 0.92, 0.05, darkScreen)
	end
	local rRail = Dress.box(F, "RightStepRail", 5.05, 1.52, 2.35, 0.05, 0.05, 3.15, darkScreen)
	rRail.CFrame *= CFrame.Angles(math.atan2(0.80, 2.90), 0, 0)

	-- 1층 4연 연속 회색 가로리브 차고 섹션(PAIRS2 32 실측: 두꺼운 검은 기둥 대신 얇은 세로 조인트 + 중앙 쌍손잡이 + 우측 흰 쪽문!)
	Dress.box(F, "GarageSectionWall", -0.1, VB + 1.48, 0.06, b.W - 0.36, 2.92, 0.10, {
		color = shutterGray,
		family = "metal_panel",
	})
	weldedJoints(
		F,
		"GarageHorizRibs",
		-h + 0.22,
		h - 0.22,
		VB + 0.14,
		VB + 2.86,
		0.14,
		nil,
		0.12,
		rgb(86, 90, 96)
	)
	for _, su in { -2.35, -0.05, 2.25 } do
		Dress.box(F, "GarageBayDivider", su, VB + 1.48, 0.125, 0.08, 2.92, 0.06, darkMetal)
	end
	-- 중앙 2문 수평 크롬 바 손잡이(PAIRS2 32 실측!)
	Dress.box(F, "GaragePullBarL", -1.18, VB + 1.05, 0.15, 1.85, 0.05, 0.06, silver)
	Dress.box(F, "GaragePullBarR", 1.12, VB + 1.05, 0.15, 1.85, 0.05, 0.06, silver)
	doorDetail(F, 3.68, VB + 0.04, 0.10, 0.96, 2.18, rgb(176, 178, 182), rgb(228, 230, 232), {
		glass = false,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	-- 깊은 암회색 스탠딩심 금속 파시아 띠(0.84m 높이, 살짝 돌출!)
	Dress.box(F, "FasciaBand", 0, VB + 3.22, 0.18, b.W + 0.12, 0.84, 0.28, darkMetal)
	weldedJoints(
		F,
		"FasciaSeams",
		-h + 0.2,
		h - 0.2,
		VB + 2.84,
		VB + 3.60,
		0.74,
		0.55,
		0.326,
		rgb(18, 20, 24)
	)

	-- 2층 짙은 흑색 금속 프라이버시 스크린 난간 + 높은 아치/경사 반투명 퍼골라 캐노피(PAIRS2 32 실측!)
	Dress.box(F, "TerraceScreenPanel", 0, VB + 4.30, 0.22, b.W - 0.24, 1.32, 0.04, darkScreen).Transparency =
		0.22
	weldedRail(F, "TerraceRail2F", 0, VB + 3.64, 0.22, b.W - 0.18, 1.38, 32, darkMetal, false)
	for _, pu in { -4.2, -1.4, 1.4, 4.2 } do
		Dress.box(F, "PergolaPost", pu, VB + 5.65, 0.22, 0.11, 2.35, 0.11, darkMetal)
	end
	Dress.box(F, "PergolaBeam", 0, VB + 6.76, 0.24, 8.75, 0.14, 0.16, darkMetal)
	for i = 0, 6 do
		local ru = -4.2 + i * 1.4
		local rafter =
			Dress.box(F, "PergolaRafter", ru, VB + 6.84, -0.95, 0.06, 0.09, 2.6, darkMetal)
		rafter.CFrame *= CFrame.Angles(math.rad(8), 0, 0)
	end
	local canopy = Dress.box(F, "PergolaCanopy", 0, VB + 6.94, -0.95, 8.7, 0.06, 2.65, {
		color = rgb(172, 162, 146),
		material = PLASTIC,
		reflect = 0.14,
	})
	canopy.Transparency = 0.38
	canopy.CFrame *= CFrame.Angles(math.rad(8), 0, 0)

	-- 2층 셋백 창 + 번호판 32 + 위성접시 + 벽등
	windowRich(
		F,
		-2.05,
		VB + 5.15,
		2.25,
		1.42,
		{ frame = INK, glass = GLASS_BLUE, cols = 2, w = -2.38 }
	)
	windowRich(
		F,
		2.05,
		VB + 5.15,
		2.25,
		1.42,
		{ frame = INK, glass = GLASS_BLUE, cols = 2, w = -2.38 }
	)
	local dish = Dress.box(F, "SatDish", -4.45, VB + 5.1, 0.26, 0.08, 0.56, 0.56, {
		color = WHITE,
		material = METAL,
	})
	dish.Shape = Enum.PartType.Cylinder
	dish.CFrame *= CFrame.Angles(0, math.rad(62), 0)
	wallLantern(F, 4.35, VB + 2.45, 0.14)
	addrPlate(F, -2.18, VB + 1.56, 0.16, "32")
	dressBackAndSides({ R, B }, { VB + 4.95 }, INK, GLASS_BLUE, VB + 6.65)
end

-- ============================================================================
-- 9) 강남11길 36: 0.85m 상승 대지 베이지-브라운 스터코·벽돌 포치 2층 주택 + 흰 넓은 가로판 2층 난간 +
--    도로변(w=5.2m, 미검증 Vacant_yard_053 정리!) 얼룩진 콘크리트 대문 포털·구체 문주등·풍화 녹색 목재 X대문
-- 주의: R(E) 은 32 와 0.30m 간극 → R 돌출 0.04m 이하.
-- 근거: AUDIT.md L67 + PAIRS2/Gangnam11__강남11길_36.jpg (Z5ZOJ3bOtCRmZ5_p5PUOqw:353)
-- ============================================================================
Gangnam11["강남11길 36"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.13, 0, 0.99) })
	if not b then
		return
	end
	clearUnverifiedYard(model, "yard_053")
	local F, L = b.front, b.left
	local h = b.W / 2
	local VB = 0.85 -- 상승 대지 높이 (0.85m)
	local TOP = VB + 6.45 -- 7.30m
	local stucco: Dress.Look = { color = rgb(168, 158, 142), family = "dryvit" }
	local pilasterCol: Dress.Look = { color = rgb(146, 134, 118), family = "dryvit" }
	local brick: Dress.Look = { color = rgb(106, 74, 66), family = "brick_red" }
	local concreteStain: Dress.Look = { color = rgb(146, 142, 134), family = "painted_concrete" }
	local yellowBase: Dress.Look = { color = rgb(186, 172, 118), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(38, 42, 46), material = METAL }
	local greenWood: Dress.Look = { color = rgb(94, 110, 88), family = "wood_slat" }
	local brickInfill: Dress.Look = { color = rgb(138, 86, 66), family = "brick_red" }
	local yardSoil: Dress.Look = { color = rgb(84, 76, 62), material = Enum.Material.Ground }

	-- 0.85m 상승 기단 + 좌측 스터코 본체(수직 필라스터 트림) + 중앙 벽돌 아치 포치 + 우측 1/2층 거실·선룸
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, concreteStain)
	Dress.mass(F, "BodyLeft", -h, -2.0, VB, TOP, 0, b.D, stucco)
	Dress.mass(F, "BodyMid", -2.0, 1.6, VB, VB + 3.45, 0.15, b.D, brick)
	Dress.mass(F, "BodyMid2F", -2.0, 5.5, VB + 3.45, TOP, 1.1, b.D, stucco)
	Dress.mass(F, "BodyRight1F", 1.6, h, VB, VB + 3.45, 0.15, b.D, brick)
	for _, pu in { -5.8, -2.2 } do
		Dress.box(F, "CornerPilaster", pu, VB + 3.2, 0.04, 0.34, 6.3, 0.10, pilasterCol)
	end
	Dress.box(
		F,
		"RoofCap",
		0,
		TOP + 0.14,
		-b.D * 0.5 + 0.15,
		b.W + 0.25,
		0.24,
		b.D + 0.45,
		roofDark,
		true
	)
	Dress.box(F, "RoofGutter", 0, TOP - 0.02, 0.25, b.W + 0.2, 0.08, 0.10, roofDark)

	-- 창 + 중앙 아치 흰 현관 포치(5단 콘크리트 계단!) + 2층 시그니처 넓은 흰 5단 가로판 발코니 난간
	windowRich(
		F,
		-4.0,
		VB + 1.75,
		1.85,
		1.48,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, stain = false }
	)
	windowRich(
		F,
		-4.0,
		VB + 4.95,
		1.85,
		1.48,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, stain = false }
	)
	Dress.box(F, "ArchFrame", -0.2, VB + 1.46, -0.08, 1.95, 2.65, 0.10, { color = CREAM })
	doorDetail(F, -0.2, VB + 0.06, -0.04, 1.32, 2.28, WHITE, rgb(228, 228, 224), {
		glass = true,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	for i = 0, 4 do
		Dress.box(
			F,
			"PorchStep",
			-0.2,
			0.08 + i * 0.17,
			1.45 - i * 0.30,
			2.15,
			0.17,
			0.32,
			concreteStain,
			true
		)
	end
	wallLantern(F, -1.42, VB + 2.35, -0.08)
	windowRich(
		F,
		3.75,
		VB + 1.72,
		3.65,
		2.12,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.12, stain = false }
	)
	windowRich(
		F,
		1.85,
		VB + 4.95,
		5.45,
		1.78,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 4, w = -1.08, stain = false }
	)
	weldedRail(F, "TerraceRail2F", 3.55, VB + 3.45, -0.08, 4.65, 1.08, 5, {
		color = WHITE,
		material = PLASTIC,
	}, true, false, 0.11)

	-- 도로변(w = 5.20m!) 얼룩진 콘크리트 대문 포털 + 노란 기단·구체 문주등 + 풍화 녹색 목재 X대문(벽돌 채움)
	local YW = 5.20
	Dress.box(F, "YardFloorPad", 0, 0.04, YW * 0.5, b.W - 0.3, 0.16, YW, yardSoil, true)
	Dress.box(F, "YardWalkStone", -0.2, 0.08, 3.15, 2.2, 0.10, 3.8, concreteStain, true)
	Dress.box(F, "YellowPlinthL", -4.45, 0.58, YW, 2.75, 1.24, 0.28, yellowBase, true)
	-- 좌측 얼룩진 콘크리트 문주(상단 따뜻한 크림색 구체 문주등 — PartType.Cylinder 조합!)
	Dress.box(F, "GatePierL", -3.05, 1.22, YW, 0.48, 2.52, 0.38, concreteStain, true)
	Dress.box(F, "GatePierLCap", -3.05, 2.52, YW, 0.58, 0.14, 0.44, concreteStain)
	Dress.box(F, "GatePierBaseY", -3.05, 0.62, YW + 0.02, 0.52, 1.28, 0.40, yellowBase)
	wallLantern(F, -3.05, 2.60, YW, "globe")
	-- 중앙 풍화 녹색 목재 X자 양개 대문(내부 붉은 벽돌슬랫 채움, PAIRS2 36 실측!)
	Dress.box(F, "GateBrickFill", -0.78, 0.86, YW - 0.03, 3.85, 1.48, 0.08, brickInfill)
	weldedLattice(F, "LotFenceWood", -0.78, 0.08, YW + 0.03, 3.98, 1.58, 2, greenWood, true, 0.085)
	-- 우측 두꺼운 얼룩진 콘크리트 대문 포털 프레임(u = 1.45..4.85) + 녹색 쪽문 + 번호판 36
	Dress.box(F, "PortalPierL", 1.48, 1.30, YW, 0.48, 2.68, 0.44, concreteStain, true)
	Dress.box(F, "PortalPierR", 4.78, 1.30, YW, 0.48, 2.68, 0.44, concreteStain, true)
	Dress.box(F, "PortalLintel", 3.13, 2.48, YW, 3.82, 0.34, 0.48, concreteStain, true)
	Dress.box(F, "SideGateFill", 3.13, 0.84, YW - 0.03, 2.65, 1.42, 0.06, {
		color = rgb(76, 56, 46),
		family = "wood_slat",
	})
	weldedLattice(F, "SidePedGate", 3.13, 0.08, YW + 0.03, 2.75, 1.52, 2, greenWood, true, 0.075)
	addrPlate(F, 3.13, 1.72, YW + 0.14, "36")
	-- 마당 내 정원 관목(출입 통로 u=-1.3..+0.9 비워둠!)
	placeShrubOnFace(
		F,
		"YardTreeBush1",
		3.95,
		0.1,
		2.6,
		1.85,
		2.35,
		1.35,
		rgb(62, 96, 54),
		"pine_dwarf"
	)
	placeShrubOnFace(F, "YardBushL", -3.85, 0.1, 2.8, 1.55, 1.65, 1.15, rgb(86, 112, 58), "boxwood")
	placeShrubOnFace(F, "YardFern", 2.15, 0.1, 3.6, 1.1, 0.72, 0.85, rgb(78, 112, 54), "fern")
	-- 우측 마당 키 큰 한국 소나무(1WUfCPGy 2nd angle 실측!)
	local pinePos = (F.cf * CFrame.new(V(4.1, 0.08, 2.8) * SPM)).Position / SPM
	MeshTemplates.place(
		"Tree_Pine",
		F.parent,
		{
			positionM = pinePos,
			targetHeightM = 5.6,
			yawRad = 0.9,
			role = "LandmarkTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)
	downpipe(F, -5.85, 0.1, TOP, 0.04, INK)
	rooftopTank(F, -3.2, TOP + 0.24, b.D - 2.4)
	dressBackAndSides({ L }, { VB + 1.75, VB + 4.9 }, WHITE, GLASS_BLUE, TOP)
end

-- ============================================================================
-- 10) 강남11길 38: 0.95m 상승 대지 흰 가로 사이딩 주택 + 어두운 경사지붕군 + 반투명 캐노피 +
--     도로변(w=5.40m, 미검증 Vacant_yard_107 정리!) 2단 쪼갠 블록(Split-Face) 옹벽 위
--     2m 적갈색(녹슨 갈색) 금속 세로줄눈 담장·아치형 대문·빨간 POST 우체통·지붕 달린 38 번호판
-- 근거: AUDIT.md L67 + PAIRS2/Gangnam11__강남11길_38.jpg (5c4ogecPGObaiGdPt5H3Xg:352)
-- ============================================================================
Gangnam11["강남11길 38"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.12, 0, 0.99) })
	if not b then
		return
	end
	clearUnverifiedYard(model, "yard_107")
	local F, L, R = b.front, b.left, b.right
	local h = b.W / 2
	local VB = 0.95 -- 상승 대지 높이 (0.95m)
	local sidingW: Dress.Look = { color = rgb(228, 226, 220), family = "wood_slat" }
	local roofDark: Dress.Look = { color = rgb(34, 38, 44), material = METAL }
	local rustMetal: Dress.Look = { color = rgb(112, 54, 34), family = "metal_panel" }
	local rustCap: Dress.Look = { color = rgb(84, 38, 22), material = METAL }
	local blockHi: Dress.Look = { color = rgb(176, 176, 172), family = "painted_concrete" }
	local blockLo: Dress.Look = { color = rgb(154, 154, 150), family = "painted_concrete" }
	local curbLow: Dress.Look = { color = rgb(164, 162, 158), family = "painted_concrete" }

	-- 0.95m 상승 기단 + 좌측 높은 흰 사이딩 윙 + 우측 낮은 단층 본채 + 어두운 경사지붕(PAIRS2 38 실측!)
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, curbLow)
	Dress.mass(F, "WingLeft", -h, -1.6, VB, VB + 3.65, 0.1, b.D, sidingW)
	Dress.mass(F, "WingRight", -1.6, h, VB, VB + 3.15, 0.5, b.D, sidingW)
	weldedJoints(
		F,
		"LapSidingL",
		-h + 0.1,
		-1.7,
		VB + 0.35,
		VB + 3.45,
		0.24,
		nil,
		-0.09,
		rgb(188, 186, 180)
	)
	weldedJoints(
		F,
		"LapSidingR",
		-1.5,
		h - 0.1,
		VB + 0.35,
		VB + 2.95,
		0.24,
		nil,
		-0.49,
		rgb(188, 186, 180)
	)
	-- 어두운 경사 지붕 2단(PAIRS2 38 실측: 처마 앞끝이 벽 상단 VB+3.65/VB+3.15m에 정합, 관통 0!)
	local roofL = Dress.box(
		F,
		"RoofLeft",
		(-h - 1.6) / 2,
		VB + 4.48,
		-(0.1 + b.D) / 2 + 0.25,
		4.65,
		0.26,
		b.D + 0.55,
		roofDark,
		true
	)
	roofL.CFrame *= CFrame.Angles(math.rad(10), 0, 0)
	local roofR = Dress.box(
		F,
		"RoofRight",
		(-1.6 + h) / 2,
		VB + 4.10,
		-(0.5 + b.D) / 2 + 0.15,
		7.8,
		0.26,
		b.D + 0.1,
		roofDark,
		true
	)
	roofR.CFrame *= CFrame.Angles(math.rad(12), 0, 0)
	-- 창 + 서까래 반투명 파티오 캐노피(서까래 7본 1파트 용접, CanCollide=false)
	windowRich(F, -3.75, VB + 2.15, 1.92, 1.26, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 2,
		w = -0.08,
		stain = false,
	})
	windowRich(
		F,
		2.0,
		VB + 1.85,
		3.62,
		1.86,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.48, stain = false }
	)
	windowRich(
		F,
		-0.5,
		VB + 2.15,
		1.02,
		0.72,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.48, stain = false }
	)
	local rafterLook: Dress.Look = { color = WHITE, material = METAL }
	local rafters: { BasePart } = {}
	for i = 0, 6 do
		table.insert(
			rafters,
			Dress.box(
				F,
				"CanopyRafter",
				-1.2 + i * 1.12,
				VB + 2.84,
				0.15,
				0.05,
				0.06,
				1.35,
				rafterLook
			)
		)
	end
	local rafterU = Dress.weld(rafters, "CanopyRafters", rafterLook)
	rafterU.CanCollide = false
	rafterU.CanQuery = false
	rafterU.Parent = F.parent
	Dress.box(
		F,
		"CanopyBeam",
		2.1,
		VB + 2.83,
		0.78,
		6.85,
		0.08,
		0.08,
		{ color = WHITE, material = METAL }
	)
	local canopy = Dress.box(F, "PatioCanopy", 2.1, VB + 2.90, 0.15, 6.85, 0.05, 1.38, {
		color = rgb(212, 220, 226),
		material = PLASTIC,
		reflect = 0.12,
	})
	canopy.Transparency = 0.42

	-- 도로변(w = 5.40m!) 2단 쪼갠 블록(Split-Face) 옹벽 위 2m 적갈색(녹슨 갈색) 금속 세로줄눈 담장 + 아치형 금속 대문!
	local YW = 5.40
	Dress.box(
		F,
		"YardTerraceFill",
		0.65,
		VB * 0.5 - 0.02,
		YW * 0.5,
		10.2,
		VB + 0.04,
		YW - 0.12,
		curbLow,
		true
	)
	Dress.box(F, "CurbPlinth", 0.65, 0.14, YW, 10.35, 0.36, 0.30, curbLow, true)
	-- 2단 엇갈림 쪼갠 블록(Split-Face) 옹벽(y = 0.30..1.04m, 각 블록 요철·음영 재현; 비충돌 베벨만 단별 1파트 용접!)
	for row = 0, 1 do
		local vy = 0.48 + row * 0.36
		local ux = -4.25 + row * 0.38
		local bevelLook = if row == 0 then blockHi else blockLo
		local bevels: { BasePart } = {}
		while ux < 5.45 do
			local bw = math.min(0.76, 5.75 - ux)
			if bw > 0.25 then
				Dress.box(
					F,
					"SplitFaceBlock",
					ux + bw * 0.5,
					vy,
					YW + 0.02,
					bw - 0.04,
					0.32,
					0.30,
					if row == 0 then blockLo else blockHi,
					true
				)
				table.insert(
					bevels,
					Dress.box(
						F,
						"SplitFaceBevel",
						ux + bw * 0.5,
						vy,
						YW + 0.175,
						bw - 0.12,
						0.24,
						0.04,
						bevelLook
					)
				)
			end
			ux += 0.82
		end
		if #bevels >= 2 then
			local bevelU = Dress.weld(bevels, "SplitFaceBevels_" .. tostring(row), bevelLook)
			bevelU.CanCollide = false
			bevelU.CanQuery = false
			bevelU.Parent = F.parent
		end
	end
	-- 2m 높이 적갈색(녹슨 갈색) 금속 세로줄눈 담장(y = 1.02..2.52m, 전체 2.52m, metal_panel!)
	Dress.box(F, "RustMetalFence", 0.65, 1.78, YW, 10.25, 1.52, 0.10, rustMetal, true)
	Dress.box(F, "RustFenceCap", 0.65, 2.56, YW, 10.32, 0.07, 0.14, rustCap)
	-- 세로 금속 패널 이음매(0.45m 간격)
	weldedJoints(
		F,
		"RustPanelSeams",
		-4.3,
		5.6,
		1.06,
		2.48,
		1.40,
		0.45,
		YW + 0.056,
		rgb(76, 34, 20)
	)
	-- 좌측 콘크리트 문주 + 아치형 적갈색 금속 대문(u = -5.6..-4.4, w = YW, 원형 아치 크라운!)
	Dress.box(F, "GatePierConcr", -4.32, 0.52, YW, 0.36, 1.12, 0.32, curbLow, true)
	Dress.box(F, "RustGateLeaf", -5.12, 0.98, YW, 1.38, 2.00, 0.10, rustMetal, true)
	local gateArch = Dress.box(F, "RustGateArch", -5.12, 1.96, YW, 0.094, 1.38, 1.38, rustMetal)
	gateArch.Shape = Enum.PartType.Cylinder
	gateArch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(
		F,
		"RustGateLatch",
		-4.55,
		1.18,
		YW + 0.07,
		0.06,
		0.18,
		0.06,
		{ color = INK, material = METAL }
	)
	-- 지붕 달린 38 번호판 + 빨간 'POST' 우체통(Part 3 55~80% 글자 높이!)
	for _, s in { -1, 1 } do
		local hood =
			Dress.box(F, "PlateHood", -4.02 + s * 0.12, 2.02, YW + 0.10, 0.30, 0.04, 0.18, rustCap)
		hood.CFrame *= CFrame.Angles(0, 0, -s * math.rad(28))
	end
	addrPlate(F, -4.02, 1.66, YW + 0.09, "38")
	Dress.box(F, "MailboxRed", -3.28, 1.88, YW + 0.12, 0.36, 0.44, 0.20, {
		color = RED_MAIL,
		material = METAL,
	})
	fitSignCanvas(
		Dress.sign(F, -3.28, 1.94, YW + 0.23, 0.30, 0.16, nil, {
			{ text = "POST", color = WHITE, sy = 0.72 },
		}, { lit = false }),
		92
	)
	placeShrubOnFace(
		F,
		"YardPineL",
		-5.1,
		VB + 0.1,
		2.4,
		1.6,
		2.2,
		1.3,
		rgb(56, 94, 50),
		"pine_dwarf"
	)
	downpipe(F, -1.58, 0.1, VB + 3.6, -0.05, INK)
	dressBackAndSides({ L, R }, { VB + 1.85 }, WHITE, GLASS_DARK, VB + 3.6)
end

-- ============================================================================
-- 11) 강남11길 42: 0.95m 높은 짙은 갈색 목재 데크(w=2.90m) + 데크 속 5단 진입 계단 + 페스툰 줄전구 +
--     3면 6각형(Hexagonal) 짙은 갈색 목재 포치·적갈색 아스팔트 슁글 모임지붕 + 배후 이중 흰 박공 본채
-- 근거: AUDIT.md L68 + PAIRS2/Gangnam11__강남11길_42.jpg (zCMYSaBVpJMA-n3L3pUUeQ:352)
-- ============================================================================
Gangnam11["강남11길 42"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.12, 0, 0.99) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local VB = 0.95 -- 높은 데크·대지 높이 (0.95m)
	local TOP = VB + 3.45 -- 4.40m
	local sidingW: Dress.Look = { color = rgb(232, 230, 224), family = "wood_slat" }
	local espresso: Dress.Look = { color = rgb(58, 38, 30), family = "wood_slat" }
	local roofMain: Dress.Look = { color = rgb(48, 42, 40), material = METAL }
	local porchRoof: Dress.Look = { color = rgb(112, 48, 38), family = "roof_tile" }
	local deckDark: Dress.Look = { color = rgb(48, 36, 32), family = "wood_slat" }
	local ironDark: Dress.Look = { color = rgb(30, 32, 36), material = METAL }

	-- 0.95m 상승 기단 + 흰 가로 사이딩 본체 + 메인 박공지붕 + 전면 이중 박공(PAIRS2 42 실측!)
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, deckDark)
	Dress.mass(F, "HouseMass", -h, h, VB, TOP, 0, b.D, sidingW)
	weldedJoints(
		F,
		"LapSidingF",
		-h + 0.1,
		h - 0.1,
		VB + 0.35,
		TOP - 0.15,
		0.24,
		nil,
		0.01,
		rgb(192, 190, 184)
	)
	Dress.gable(F, "GableF", TOP, b.W, 2.1, 0.24, sidingW)
	Dress.gable(B, "GableB", TOP, b.W, 2.1, 0.24, sidingW)
	Dress.pitched(F, b.W, b.D, TOP, 2.1, 0.28, roofMain)
	local peakVent = Dress.box(F, "GableRoundVent", -0.8, TOP + 1.32, 0.06, 0.10, 0.44, 0.44, {
		color = rgb(48, 38, 34),
		material = METAL,
	})
	peakVent.Shape = Enum.PartType.Cylinder
	peakVent.CFrame *= CFrame.Angles(0, math.pi / 2, 0)

	-- 진짜 3면 6각형(Hexagonal) 짙은 갈색 목재 포치(w <= 1.25m, 계단 상부 랜딩과 >= 0.56m 이격!) + 적갈색 슁글 모임지붕!
	Dress.box(F, "HexPorchCore", 0.15, VB + 1.25, 0.36, 4.75, 2.50, 0.72, espresso, true)
	Dress.box(F, "HexPorchFront", 0.15, VB + 1.25, 0.92, 2.28, 2.50, 0.52, espresso, true)
	for _, s in { -1, 1 } do
		local cheekFace: Dress.Face = {
			cf = F.cf
				* CFrame.new(V(0.15 + s * 1.88, 0, 0.78) * SPM)
				* CFrame.Angles(0, s * math.rad(36), 0),
			width = 1.60,
			parent = F.parent,
		}
		Dress.box(cheekFace, "HexCheekWall", 0, VB + 1.25, 0, 1.56, 2.50, 0.22, espresso, true)
		Dress.box(
			cheekFace,
			"HexCornerTrim",
			s * 0.76,
			VB + 1.25,
			0.10,
			0.13,
			2.50,
			0.06,
			{ color = WHITE }
		)
		windowRich(cheekFace, 0, VB + 1.38, 1.02, 1.32, {
			frame = WHITE,
			glass = GLASS_DARK,
			cols = 2,
			rows = 3,
			w = 0.10,
			stain = false,
		})
		-- 6각형 포치 좌우 경사 적갈색 슁글 지붕면
		local roofWing =
			Dress.box(cheekFace, "HexRoofWing", 0, VB + 2.86, -0.35, 1.98, 0.16, 1.52, porchRoof)
		roofWing.CFrame *= CFrame.Angles(math.rad(26), 0, 0)
	end
	for _, cu in { -0.99, 1.29 } do
		Dress.box(F, "HexFrontTrim", cu, VB + 1.25, 1.20, 0.13, 2.50, 0.06, { color = WHITE })
	end
	windowRich(F, 0.15, VB + 1.42, 1.48, 1.38, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 3,
		rows = 3,
		w = 1.18,
		stain = false,
	})
	-- 6각형 포치 중앙 전면 적갈색 슁글 경사지붕 + 정상 캡
	local frontHip =
		Dress.box(F, "HexRoofFront", 0.15, VB + 2.92, 0.80, 2.62, 0.16, 1.62, porchRoof)
	frontHip.CFrame *= CFrame.Angles(math.rad(26), 0, 0)
	Dress.box(F, "HexRoofRidge", 0.15, VB + 3.36, 0.30, 2.35, 0.22, 0.64, porchRoof)
	addrPlate(F, 1.36, VB + 1.45, 1.22, "42")

	-- 좌측 보조 창 + 처마 아래·난간 페스툰/로프 줄전구(총 13개 1파트 용접, CanCollide=false)
	windowRich(
		F,
		-3.55,
		VB + 1.32,
		1.02,
		1.26,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 3, stain = false }
	)
	local bulbLook: Dress.Look = { color = WARM_GLOW, material = NEON }
	local bulbs: { BasePart } = {}
	for _, bp in
		{
			{ -2.35, 0.72 },
			{ -1.40, 1.18 },
			{ -0.45, 1.28 },
			{ 0.55, 1.28 },
			{ 1.50, 1.18 },
			{ 2.45, 0.72 },
		}
	do
		table.insert(
			bulbs,
			Dress.box(F, "EaveFestoonBulb", bp[1], VB + 2.42, bp[2], 0.08, 0.10, 0.08, bulbLook)
		)
	end

	-- 도로변(w = 3.30m, SOUTH_WEST 여유 >= 0.7m!) 0.95m 높은 짙은 갈색 목재 데크 + 우측 개방 5단 계단 + 랜딩!
	local DW = 3.30
	-- 좌측 데크 본체(u = -4.35..+0.35) + 우측 데크 확장 날개(u = +2.25..+6.45, ZK00yfK-rT 실측!) + 뒷 랜딩
	Dress.box(F, "DeckLeft", -2.0, VB * 0.5 - 0.02, DW * 0.5, 4.70, VB + 0.04, DW, deckDark, true)
	Dress.box(F, "DeckRight", 4.35, VB * 0.5 - 0.02, DW * 0.5, 4.20, VB + 0.04, DW, deckDark, true)
	Dress.box(
		F,
		"DeckRearBridge",
		1.30,
		VB * 0.5 - 0.02,
		0.98,
		2.0,
		VB + 0.04,
		1.96,
		deckDark,
		true
	)
	Dress.box(F, "DeckHatchDoor", -0.85, 0.34, DW + 0.02, 0.85, 0.62, 0.04, espresso)
	-- 우측 데크 위 짙은 원목 피크닉 테이블 + 벤치 2조(ZK00yfK-rT 2nd angle 실측!)
	Dress.box(F, "DeckPicnicTop", 4.35, VB + 0.72, 1.85, 1.55, 0.07, 0.72, espresso, true)
	for _, lx in { 3.78, 4.92 } do
		Dress.box(F, "DeckPicnicLeg", lx, VB + 0.36, 1.85, 0.09, 0.68, 0.64, deckDark, true)
	end
	for _, bw in { 1.32, 2.38 } do
		Dress.box(F, "DeckPicnicBench", 4.35, VB + 0.42, bw, 1.55, 0.07, 0.28, espresso, true)
	end
	-- 데크 속에 깎아 넣은 5단 짙은 목재 진입 계단(u = +0.35..+2.25, w = 3.16 -> 1.89m, 0 -> 0.95m!)
	for i = 0, 4 do
		Dress.box(
			F,
			"DeckStep",
			1.30,
			0.09 + i * 0.19,
			3.16 - i * 0.28,
			1.90,
			0.19,
			0.30,
			deckDark,
			true
		)
	end
	-- 데크 둘레 가느다란 검은 철제 난간 + 4기 사각 목재 볼라드 조명 포스트 + 줄전구(PAIRS2 42 실측!)
	weldedRail(F, "PorchRailDeckL", -2.0, VB, DW - 0.04, 4.60, 0.86, 12, ironDark, false)
	weldedRail(F, "PorchRailDeckR", 4.35, VB, DW - 0.04, 4.10, 0.86, 11, ironDark, false)
	for _, lu in { -4.25, 0.32, 2.28, 6.35 } do
		Dress.box(F, "LanternTallPost", lu, VB + 0.45, DW - 0.02, 0.11, 0.92, 0.11, deckDark, true)
		wallLantern(F, lu, VB + 0.84, DW - 0.02, "post")
	end
	-- 난간 위 로프 라이트 줄전구 7개(처마 전구 6개와 함께 1파트 용접)
	for i = 0, 6 do
		table.insert(
			bulbs,
			Dress.box(
				F,
				"RopeLightBulb",
				-3.9 + i * 0.68,
				VB + 0.76,
				DW - 0.02,
				0.075,
				0.09,
				0.075,
				bulbLook
			)
		)
	end
	local bulbsU = Dress.weld(bulbs, "FestoonBulbs", bulbLook)
	bulbsU.CanCollide = false
	bulbsU.CanQuery = false
	bulbsU.Parent = F.parent
	-- 좌측 데크 위 에어컨 실외기 + 우측 계단 옆 빨간 우체통 + 좌측 화분·관목
	acUnit(F, -2.95, VB + 0.34, 1.35, false, 0.65)
	Dress.box(F, "MailboxRed", 2.48, 0.82, DW + 0.06, 0.30, 0.24, 0.16, {
		color = RED_MAIL,
		material = METAL,
	})
	pottedPlant(F, -4.65, 0.02, 2.15, 0.34, 0.32, rgb(124, 96, 76), rgb(82, 120, 56), "boxwood")
	placeShrubOnFace(
		F,
		"SideAzalea",
		-5.1,
		0.02,
		1.45,
		1.35,
		1.05,
		0.95,
		rgb(164, 96, 134),
		"azalea"
	)
	downpipe(F, -5.25, 0.1, TOP, 0.02, WHITE)
	dressBackAndSides({ L, R }, { VB + 1.75 }, WHITE, GLASS_DARK, TOP)
end

-- ============================================================================
-- 12) 강남11길 46: 스타 상가 'cafe 아늑' (ShopFloor 실내 양방향 도보 통행 100% 보존!)
--     - 좌측 0.88m 높은 마호가니 목재 데크(w=3.30m, 하부 정밀 다이아몬드 격자 2연·벽등·CCTV 표지)
--     - 우측 6단 넓은 마호가니 진입 계단(w=3.30->1.50m, 단차 0.147m) + 상부 베란다 +
--       출입문 안쪽 3단 하강 포치 계단(단차 0.28m <= 0.45m!) → ShopFloor 완전 도보 연결!
--     - 넓은 흑색 스탠딩심 캐노피(w=2.10m) 위 대형 흰 글자 'cafe 아늑'(55~80%, 전화번호 0건) +
--       2층 이중 정밀 다이아몬드 하프팀버 격자 + 흑백 스트라이프 처마 어닝 +
--       우측 경사지붕 흰 클랩보드 타워 + 흰/크림 피라미드 파라솔·노란 테이블·의자·벤치
-- 근거: AUDIT.md L68 + Part 3 간판 규칙 + PAIRS2/Gangnam11__강남11길_46.jpg (RtRILCg2:354)
-- ============================================================================
Gangnam11["강남11길 46"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 1.1 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.75
	local door = b.doorU or 1.1
	local sidingW: Dress.Look = { color = rgb(234, 234, 230), family = "wood_slat" }
	local roofGray: Dress.Look = { color = rgb(86, 90, 96), family = "metal_panel" }
	local fasciaDark: Dress.Look = { color = rgb(28, 30, 34), family = "metal_panel" }
	local deckWood: Dress.Look = { color = rgb(92, 48, 32), family = "wood_slat" }
	local latticeWood: Dress.Look = { color = rgb(118, 78, 52), family = "wood_slat" }
	local cafeYellow: Dress.Look = { color = rgb(222, 192, 44), material = METAL }
	local parasolCream: Dress.Look = { color = rgb(236, 232, 224), material = FABRIC }

	-- 1층 실내(ShopFloor) 보존 + door(u=1.1) 직선 통로 확보
	if hasInt then
		prepareInterior(model, b, door, sidingW)
	else
		Dress.mass(F, "GroundCore", -h, h, -0.04, 3.4, 0, b.D, sidingW)
	end
	-- 2층 좌측 박공 본체(-h..1.7) + 우측 돌출 흰 클랩보드 타워(1.7..h, 경사 박공/모임지붕!)
	Dress.mass(F, "UpperMain", -h, 1.7, 3.4, 5.15, 0.2, b.D, sidingW)
	Dress.mass(F, "UpperRightBay", 1.7, h, 3.4, TOP, 0, b.D - 0.5, sidingW)
	weldedJoints(
		F,
		"CafeSidingR",
		1.8,
		h - 0.1,
		3.6,
		TOP - 0.15,
		0.24,
		nil,
		0.01,
		rgb(194, 194, 190)
	)
	-- 우측 흰 클랩보드 타워 경사 처마 박공/모임지붕(PAIRS2 46 우상단 실측 — 평지붕 결함 해결!)
	gableAt(F, "TowerGableF", (1.7 + h) * 0.5, TOP, 0, h - 1.7, 1.05, 0.22, sidingW)
	local tRoofFace: Dress.Face = {
		cf = F.cf * CFrame.new(V((1.7 + h) * 0.5, 0, 0) * SPM),
		width = h - 1.7,
		parent = F.parent,
	}
	Dress.pitched(tRoofFace, h - 1.7, b.D - 0.4, TOP, 1.05, 0.28, roofGray)
	Dress.box(
		F,
		"TowerEaveW",
		(1.7 + h) * 0.5,
		TOP - 0.04,
		0.22,
		h - 1.35,
		0.14,
		0.44,
		{ color = WHITE }
	)

	-- 좌측 박공지붕 + 반원 다락창 + 연속 흑백 스트라이프 처마 어닝 밸런스(PAIRS2 46 실측!)
	gableAt(F, "CafeGableF", -1.9, 5.15, 0.2, 7.2, 1.95, 0.24, sidingW)
	gableAt(B, "CafeGableB", 1.9, 5.15, 0, 7.2, 1.95, 0.24, sidingW)
	for _, s in { -1, 1 } do
		local span = 7.6
		local rise = 2.05
		local ang = math.atan2(rise, span / 2)
		local len = math.sqrt((span / 2) * (span / 2) + rise * rise)
		local slab = Dress.box(F, "GableRoof", 0, 0, 0, len, 0.12, b.D + 0.1, roofGray, true)
		slab.CFrame = F.cf
			* CFrame.new(V(-1.9 + s * span / 4, 5.15 + rise / 2 + 0.08, -(0.2 + b.D) / 2) * SPM)
			* CFrame.Angles(0, 0, -s * ang)
	end
	local fanFrame = Dress.box(F, "FanlightFrame", -1.9, 5.52, -0.14, 0.08, 1.42, 1.42, {
		color = WHITE,
		material = METAL,
	})
	fanFrame.Shape = Enum.PartType.Cylinder
	fanFrame.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local fanGlass = Dress.box(F, "FanlightGlass", -1.9, 5.52, -0.11, 0.04, 1.24, 1.24, {
		color = GLASS_BLUE,
		reflect = 0.18,
	})
	fanGlass.Shape = Enum.PartType.Cylinder
	fanGlass.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(F, "FanlightBaseMask", -1.9, 5.12, -0.1, 1.58, 0.58, 0.12, sidingW)
	-- 연속 흑백 줄무늬 어닝 밸런스(색상별 2파트 용접, CanCollide=false)
	local stripeWhite: Dress.Look = { color = WHITE }
	local stripeDarkP: { BasePart } = {}
	local stripeLightP: { BasePart } = {}
	for i = 0, 27 do
		local sx = -5.15 + i * 0.24
		local isDark = i % 2 == 0
		local st = Dress.box(
			F,
			"StripeAwning",
			sx,
			5.12,
			0.18,
			0.24,
			0.24,
			0.58,
			if isDark then fasciaDark else stripeWhite
		)
		st.CFrame *= CFrame.Angles(math.rad(20), 0, 0)
		table.insert(if isDark then stripeDarkP else stripeLightP, st)
	end
	local stripeDarkU = Dress.weld(stripeDarkP, "StripeAwningDark", fasciaDark)
	stripeDarkU.CanCollide = false
	stripeDarkU.CanQuery = false
	stripeDarkU.Parent = F.parent
	local stripeLightU = Dress.weld(stripeLightP, "StripeAwningLight", stripeWhite)
	stripeLightU.CanCollide = false
	stripeLightU.CanQuery = false
	stripeLightU.Parent = F.parent

	-- 1층 정면 벽 개구부(출입문 u=0.15..2.05, v=0.02..2.75 완전 개방!) + 따뜻한 카페 투시 유리창
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, sidingW, {
		{ u0 = -4.2, u1 = door - 0.95, v0 = 0.12, v1 = 2.65 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.75 },
		{ u0 = door + 0.95, u1 = 4.6, v0 = 0.12, v1 = 2.65 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, sidingW)
	end
	local glassW = if hasInt then 0.08 else 0.165
	shopGlass(F, -4.2, door - 0.95, 0.12, 2.65, 3, INK, GLASS_WARM, hasInt, glassW)
	shopGlass(F, door + 0.95, 4.6, 0.12, 2.65, 2, INK, GLASS_WARM, hasInt, glassW)

	-- 넓은 흑색 스탠딩심 캐노피(w = 0..2.12m, 높이 0.78m, 하단 y = 3.16m로 0.88m 데크 위 머리높이 2.28m 확보!)
	local CW = 2.12
	Dress.box(F, "CafeCanopyRoof", -1.05, 3.55, CW * 0.5, 7.90, 0.78, CW, fasciaDark)
	weldedJoints(F, "CanopyRibs", -4.85, 2.80, 3.20, 3.90, 0.68, 0.42, CW + 0.015, rgb(16, 18, 22))
	Dress.box(F, "CanopyTrimT", -1.05, 3.96, CW * 0.5, 7.98, 0.06, CW + 0.08, {
		color = rgb(52, 54, 58),
		material = METAL,
	})
	Dress.box(F, "CanopyPostL", -4.75, 2.02, CW - 0.12, 0.14, 2.30, 0.14, fasciaDark)
	Dress.box(F, "CanopyPostM", -0.15, 2.02, CW - 0.12, 0.14, 2.30, 0.14, fasciaDark)
	Dress.box(F, "CanopyPostR", 2.75, 1.58, CW - 0.12, 0.14, 3.20, 0.14, fasciaDark)
	for _, lu in { -3.2, -1.2, 1.1 } do
		Dress.box(F, "CanopySpot", lu, 3.15, CW * 0.55, 0.18, 0.03, 0.18, {
			color = WARM_GLOW,
			material = NEON,
		})
	end
	-- 대형 흰색 'cafe 아늑' 간판(Part 3 55~80% 규칙: sy=0.74, sv=0.72, 전화번호 제외!)
	fitSignCanvas(
		Dress.sign(F, -1.15, 3.55, CW + 0.06, 4.65, 0.72, nil, {
			{ text = "cafe 아늑", color = WHITE, sy = 0.74, thick = 0.028 },
		}, { lit = true }),
		132
	)
	-- 남서 코너 양면 원형 흰색 돌출 간판 '아늑'(sy = 0.62)
	roundPoleBlade(F, -5.25, 0.1, 2.55, 1.85, 0.72, WHITE, {
		{ text = "아늑", color = INK, y = 0.46, sy = 0.62, thick = 0.024 },
	})

	-- 2층 이중 정밀 다이아몬드 하프팀버 목재 격자(y = 3.98..5.08m, CafeCanopyRoof [-5.00..+2.90] 안쪽에 완전히 정렬!)
	weldedDiamondLattice(F, "HalfTimberLo", -1.65, 3.98, 1.55, 6.60, 0.54, 0.19, latticeWood, false)
	weldedDiamondLattice(F, "HalfTimberHi", -1.65, 4.54, 1.55, 6.60, 0.54, 0.19, latticeWood, false)
	Dress.box(F, "HalfTimberMidBar", -1.65, 4.53, 1.58, 6.66, 0.07, 0.08, latticeWood)
	for _, pu in { -4.92, -1.65, 1.62 } do
		Dress.box(F, "HalfTimberPost", pu, 4.53, 1.55, 0.10, 1.14, 0.10, latticeWood)
	end
	Dress.box(F, "HalfTimberReturnL", -4.92, 4.53, 0.68, 0.10, 1.12, 1.78, latticeWood)
	windowRich(
		F,
		3.65,
		5.45,
		0.86,
		1.38,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 3, stain = false }
	)
	windowRich(
		F,
		3.65,
		3.72,
		0.80,
		0.84,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 2, stain = false }
	)
	wallLantern(F, 3.65, 6.26, 0.04)

	-- 좌측 0.88m 높은 마호가니 목재 데크(w = 0..3.30m!) + 우측 6단 넓은 마호가니 계단 + 3단 실내 하강 계단(도보 100% 통과!)
	local DW = 3.30
	local DH = 0.88
	Dress.box(
		F,
		"CafeDeckMain",
		-2.50,
		DH * 0.5 - 0.02,
		DW * 0.5,
		5.45,
		DH + 0.04,
		DW,
		deckWood,
		true
	)
	-- 하부 정밀 다이아몬드 격자 환기구 2연 + 벽등 + CCTV 안내판
	weldedDiamondLattice(
		F,
		"DeckSkirtL",
		-3.85,
		0.10,
		DW + 0.02,
		1.45,
		0.62,
		0.16,
		latticeWood,
		false
	)
	weldedDiamondLattice(
		F,
		"DeckSkirtR",
		-2.15,
		0.10,
		DW + 0.02,
		1.45,
		0.62,
		0.16,
		latticeWood,
		false
	)
	Dress.box(F, "DeckBulkheadLight", -0.82, 0.62, DW + 0.04, 0.20, 0.12, 0.08, {
		color = WHITE,
		material = NEON,
	})
	fitSignCanvas(
		Dress.sign(F, -0.18, 0.62, DW + 0.04, 0.34, 0.24, WHITE, {
			{ text = "CCTV", color = rgb(44, 48, 54), sy = 0.68 },
		}, { lit = false }),
		92
	)
	weldedRail(F, "PorchRailCafe", -2.50, DH, DW - 0.04, 5.35, 0.82, 12, fasciaDark, false)
	-- 6단 넓은 마호가니 진입 계단(u = +0.25..+2.75, w = 3.30 -> 1.50m, 단차 0.147m!)
	for i = 0, 5 do
		Dress.box(
			F,
			"CafeWideStep",
			1.50,
			0.075 + i * 0.147,
			3.15 - i * 0.30,
			2.55,
			0.147,
			0.32,
			deckWood,
			true
		)
	end
	-- 상부 베란다 랜딩(y=0.88m, w=1.08..1.52m) + 출입문(u=0.15..2.05) 안쪽 3단 완만 하강 계단(단차 0.28m <= 0.45m!)
	Dress.box(
		F,
		"CafeStairLanding",
		1.50,
		DH * 0.5 - 0.02,
		1.30,
		2.55,
		DH + 0.04,
		0.46,
		deckWood,
		true
	)
	Dress.box(
		F,
		"CafePorchCheekR",
		2.42,
		DH * 0.5 - 0.02,
		0.58,
		0.72,
		DH + 0.04,
		1.02,
		deckWood,
		true
	)
	for i = 0, 2 do
		local sh = 0.60 - i * 0.27
		Dress.box(
			F,
			"CafePorchDropStep",
			door,
			sh * 0.5 - 0.02,
			0.92 - i * 0.30,
			1.88,
			sh + 0.04,
			0.32,
			deckWood,
			true
		)
	end
	-- 계단 좌측 경사 철제 난간 + 수직 지주 3기(부유 0!)
	Dress.box(F, "CafeStairPostBot", 0.22, 0.42, 3.25, 0.05, 0.88, 0.05, fasciaDark)
	Dress.box(F, "CafeStairPostMid", 0.22, 0.82, 2.35, 0.05, 0.90, 0.05, fasciaDark)
	Dress.box(F, "CafeStairPostTop", 0.22, DH + 0.40, 1.50, 0.05, 0.84, 0.05, fasciaDark)
	local stairR =
		Dress.box(F, "CafeStairHandrail", 0.22, 0.44 + 0.82, 2.38, 0.05, 0.05, 1.98, fasciaDark)
	stairR.CFrame *= CFrame.Angles(math.atan2(DH, 1.75), 0, 0)

	-- 좌측 경계 흰색 정밀 다이아몬드 프라이버시 격자 펜스(PAIRS2 46 좌측 실측!)
	local leftFence: Dress.Face = {
		cf = F.cf * CFrame.new(V(-5.22, 0, DW * 0.5) * SPM) * CFrame.Angles(0, math.pi / 2, 0),
		width = DW,
		parent = F.parent,
	}
	weldedDiamondLattice(leftFence, "LotFenceWhiteSide", 0, DH, 0, DW - 0.1, 1.42, 0.18, {
		color = WHITE,
		material = PLASTIC,
	}, false)

	-- 높은 데크(y=0.88m) 위 흰/크림 피라미드 파라솔(캐노피 3단 1파트 용접, CanCollide=false) + 노란 야외 테이블·의자 2·노란 수납벤치!
	Dress.box(F, "ParasolPole", -3.15, DH + 1.12, 1.85, 0.06, 2.24, 0.06, fasciaDark)
	local parasolTopU = Dress.weld({
		Dress.box(F, "ParasolCanopy", -3.15, DH + 2.15, 1.85, 2.65, 0.14, 2.15, parasolCream),
		Dress.box(F, "ParasolPeak1", -3.15, DH + 2.29, 1.85, 1.85, 0.14, 1.48, parasolCream),
		Dress.box(F, "ParasolPeak2", -3.15, DH + 2.42, 1.85, 0.95, 0.12, 0.76, parasolCream),
	}, "ParasolTop", parasolCream)
	parasolTopU.CanCollide = false
	parasolTopU.CanQuery = false
	parasolTopU.Parent = F.parent
	Dress.box(F, "YellowTableTop", -2.25, DH + 0.70, 1.75, 0.76, 0.05, 0.68, cafeYellow)
	Dress.box(F, "YellowTableLeg", -2.25, DH + 0.35, 1.75, 0.07, 0.68, 0.07, cafeYellow)
	for _, cu in { -2.85, -1.65 } do
		Dress.box(F, "YellowChairSeat", cu, DH + 0.44, 1.78, 0.38, 0.04, 0.38, cafeYellow)
		Dress.box(F, "YellowChairBack", cu, DH + 0.70, 1.60, 0.38, 0.48, 0.04, cafeYellow)
		Dress.box(F, "YellowChairLegs", cu, DH + 0.22, 1.78, 0.34, 0.42, 0.34, cafeYellow)
	end
	Dress.box(F, "YellowBenchBox", -4.15, DH + 0.28, 1.75, 0.96, 0.56, 0.48, cafeYellow)
	pottedPlant(F, -4.85, DH, 2.65, 0.34, 0.32, rgb(62, 64, 68), rgb(88, 128, 62), "pot_plant")

	-- 우측 계단 옆 정원 언덕·갈색 격자 펜스·빨간 기둥 우체통·화분 + 번호판 46
	Dress.box(F, "RightGardenSlope", 4.15, 0.32, 1.65, 2.55, 0.68, 2.65, {
		color = rgb(78, 104, 52),
		material = Enum.Material.Grass,
	}, true)
	weldedDiamondLattice(
		F,
		"RightStepLattice",
		4.15,
		0.66,
		0.95,
		2.45,
		0.78,
		0.20,
		latticeWood,
		false
	)
	Dress.box(
		F,
		"MailPost",
		3.15,
		0.54,
		2.95,
		0.06,
		1.08,
		0.06,
		{ color = RED_MAIL, material = METAL }
	)
	Dress.box(
		F,
		"MailboxRed",
		3.15,
		1.00,
		2.95,
		0.28,
		0.32,
		0.18,
		{ color = RED_MAIL, material = METAL }
	)
	pottedPlant(F, 3.85, 0.02, 3.05, 0.34, 0.32, rgb(156, 86, 58), rgb(82, 122, 58), "boxwood")
	placeShrubOnFace(
		F,
		"RightCornerBush",
		4.45,
		0.66,
		1.85,
		1.35,
		1.15,
		1.1,
		rgb(74, 114, 54),
		"boxwood"
	)
	addrPlate(F, 4.95, 2.0, 0.16, "46")
	cctvCam(F, 2.95, 3.15, CW)
	downpipe(F, 5.25, 0.1, TOP, 0.04, WHITE)
	dressBackAndSides({ R }, { 4.85 }, WHITE, GLASS_BLUE, TOP)
	windowRich(
		L,
		0,
		4.35,
		1.38,
		1.08,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, stain = false }
	)
	acUnit(L, -2.6, 0.75, 0.12, true, 1.0)
	gasPipeAndMeter(B, -2.5, 0.15, 3.2, 0.12, true)
end

-- ============================================================================
-- 13) 강남11길 48: 0.65m 상승 대지 흑갈색 벽돌 1층 주택 + 돌출 흰 코니스 띠·깊은 갈색 기와 처마 +
--     도로변(w=3.00m) 1.95m 흑갈색 벽돌 담장 + 깊은 흰 슬래브 지붕 아래 후퇴한 검은 대문(w=1.15m)
-- 주의: L(W) 은 강남11길 50 과 0.60m 간극 → L 돌출 0.08m 이하.
-- 근거: AUDIT.md L69 + PAIRS2/Gangnam11__강남11길_48.jpg (g6c17gPbHrc8cft-r_nN2Q:354)
-- ============================================================================
Gangnam11["강남11길 48"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local VB = 0.65 -- 상승 대지 높이 (0.65m)
	local darkBrick: Dress.Look = { color = rgb(54, 46, 44), family = "brick_red" }
	local whiteBand: Dress.Look = { color = rgb(228, 228, 224), family = "painted_concrete" }
	local driveConc: Dress.Look = { color = rgb(144, 140, 134), family = "painted_concrete" }
	local brownTile: Dress.Look = { color = rgb(114, 62, 42), family = "roof_tile" }
	local eaveSoffit: Dress.Look = { color = rgb(62, 42, 34), material = METAL }
	local gateBlack: Dress.Look = { color = rgb(28, 30, 34), material = METAL }
	local bronze: Dress.Look = { color = rgb(176, 152, 108), material = METAL }

	-- 0.65m 상승 기단 + 좌측 높은 흑갈색 벽돌 + 우측 단차 볼륨
	Dress.mass(F, "HousePlinth", -h, h, -0.04, VB, 0, b.D, whiteBand)
	Dress.mass(F, "BodyLeft", -h, 0.35, VB, VB + 4.85, 0, b.D, darkBrick)
	Dress.mass(F, "BodyRight", 0.35, h, VB, VB + 4.55, 0.35, b.D, darkBrick)
	-- 뚜렷한 돌출 흰 수평 코니스 띠(PAIRS2 48 실측: 0.35m 전방 돌출!) + 깊은 갈색 기와 처마!
	Dress.box(F, "WhiteCorniceL", (-h + 0.35) / 2, VB + 3.48, 0.18, h + 0.52, 0.38, 0.38, whiteBand)
	Dress.box(F, "WhiteCorniceR", (0.35 + h) / 2, VB + 3.28, -0.18, h - 0.25, 0.32, 0.34, whiteBand)
	Dress.box(L, "WhiteBandSide", 0, VB + 3.48, 0.04, b.D, 0.38, 0.08, whiteBand)
	-- 깊은 갈색 기와 경사 처마(좌·우 2단, 0.58m 돌출!) + 옥상 태양광
	local eaveL = Dress.box(
		F,
		"BrownTileEaveL",
		(-h + 0.35) / 2,
		VB + 4.98,
		-b.D * 0.5 + 0.30,
		h + 0.95,
		0.24,
		b.D + 0.72,
		brownTile,
		true
	)
	eaveL.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	Dress.box(F, "EaveSoffitL", (-h + 0.35) / 2, VB + 4.82, 0.32, h + 0.85, 0.12, 0.66, eaveSoffit)
	local eaveR = Dress.box(
		F,
		"BrownTileEaveR",
		(0.35 + h) / 2,
		VB + 4.68,
		-(0.35 + b.D) / 2 + 0.26,
		h + 0.15,
		0.24,
		b.D + 0.35,
		brownTile,
		true
	)
	eaveR.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	Dress.box(F, "EaveSoffitR", (0.35 + h) / 2, VB + 4.52, -0.02, h + 0.08, 0.12, 0.62, eaveSoffit)
	local pv = Dress.box(F, "RoofSolar", 1.8, VB + 4.98, -2.8, 3.2, 0.06, 1.8, {
		color = rgb(36, 48, 68),
		material = METAL,
		reflect = 0.22,
	})
	pv.CFrame *= CFrame.Angles(math.rad(14), 0, 0)

	-- 1층 좌측 흰 방범창 + 우측 넓은 3연 창 + 마당 녹색 차양 + 브래킷 위성접시(부유 0!)
	windowRich(F, -2.55, VB + 2.25, 2.25, 1.38, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 2,
		grille = WHITE,
	})
	windowRich(
		F,
		2.65,
		VB + 2.38,
		3.35,
		1.52,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.32 }
	)
	local greenCanopy = Dress.box(F, "YardCanopy", -0.6, VB + 1.48, 0.95, 3.4, 0.05, 1.85, {
		color = rgb(78, 124, 88),
		material = PLASTIC,
	})
	greenCanopy.Transparency = 0.45
	greenCanopy.CFrame *= CFrame.Angles(math.rad(8), 0, 0)
	Dress.box(
		F,
		"SatBracket",
		5.15,
		VB + 3.65,
		-0.10,
		0.28,
		0.06,
		0.36,
		{ color = PIPE_SILVER, material = METAL }
	)
	local sat = Dress.box(F, "SatDish", 5.25, VB + 3.72, 0.06, 0.08, 0.68, 0.68, {
		color = WHITE,
		material = METAL,
	})
	sat.Shape = Enum.PartType.Cylinder
	sat.CFrame *= CFrame.Angles(0, math.rad(55), 0)

	-- 도로변(w = 3.00m!) 1.95m 흑갈색 벽돌 담장 + 깊은 흰 슬래브 지붕 아래 후퇴한 검은 철대문(w = 1.15m!)
	local YW = 3.00
	Dress.box(
		F,
		"YardFloorL",
		-2.35,
		VB * 0.5 - 0.02,
		YW * 0.5,
		5.8,
		VB + 0.04,
		YW - 0.1,
		driveConc,
		true
	)
	Dress.box(F, "YardPlinth", -2.4, 0.16, YW, 5.85, 0.40, 0.24, whiteBand, true)
	Dress.box(F, "YardWall", -2.4, 1.14, YW, 5.85, 1.58, 0.22, darkBrick, true)
	Dress.box(F, "YardCap", -2.4, 1.98, YW, 5.98, 0.12, 0.28, whiteBand)
	-- 우측 깊은 포털(전면 기둥 w = 3.00m, 상부 흰 슬래브+벽돌 파시아 w = 0.90..3.18m, 후퇴 대문 w = 1.15m!)
	Dress.box(F, "GatePierL", 0.72, 1.24, YW, 0.56, 2.56, 0.52, darkBrick, true)
	Dress.box(F, "GatePierR", 4.98, 1.24, YW, 0.68, 2.56, 0.52, darkBrick, true)
	Dress.box(F, "PortalSideWallL", 0.72, 1.24, 2.02, 0.34, 2.56, 1.95, darkBrick, true)
	Dress.box(F, "PortalSideWallR", 4.98, 1.24, 2.02, 0.34, 2.56, 1.95, darkBrick, true)
	-- 상부 흰 슬래브 + 벽돌 밴드 + 하부 흰 처마(PAIRS2 48 실측!)
	Dress.box(F, "PortalSlabTop", 2.86, 2.84, 2.04, 5.18, 0.18, 2.32, whiteBand, true)
	Dress.box(F, "PortalBrickBand", 2.86, 2.54, 2.04, 5.02, 0.44, 2.22, darkBrick, true)
	Dress.box(F, "PortalSlabBot", 2.86, 2.26, 2.04, 5.12, 0.16, 2.28, whiteBand, true)
	-- 후퇴 진입로 바닥 + 1.85m 후퇴한 검은 대문(w = 1.15m!) + 빨간 우체통·브론즈 원형 링 2기
	Dress.box(F, "RecessDrivePad", 2.86, 0.06, 2.15, 3.95, 0.20, 2.25, driveConc, true)
	Dress.box(F, "GateBlack", 2.86, 1.14, 1.15, 3.82, 2.14, 0.08, gateBlack, true)
	Dress.box(
		F,
		"MailboxRed",
		1.75,
		1.56,
		1.22,
		0.28,
		0.32,
		0.12,
		{ color = RED_MAIL, material = METAL }
	)
	for _, vy in { 1.18, 0.76 } do
		local ring = Dress.box(F, "GateRing", 2.38, vy, 1.21, 0.04, 0.22, 0.22, bronze)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	Dress.box(F, "GateIntercom", 0.72, 1.58, YW + 0.27, 0.14, 0.22, 0.05, {
		color = PIPE_SILVER,
		material = METAL,
	})
	addrPlate(F, 4.98, 1.92, YW + 0.28, "48")
	-- 담장 뒤 봄 관목 + 앞쪽 화분 열(w = YW + 0.24)
	placeShrubOnFace(
		F,
		"YardBush48",
		-3.2,
		VB + 0.05,
		1.85,
		1.35,
		1.65,
		1.1,
		rgb(124, 78, 92),
		"azalea"
	)
	for _, ps in
		{
			{ -4.85, 0.30, 0.30, rgb(154, 88, 60), rgb(78, 118, 56) },
			{ -4.32, 0.34, 0.34, rgb(64, 62, 60), rgb(88, 126, 62) },
			{ 4.95, 0.38, 0.36, rgb(76, 80, 84), rgb(82, 122, 58) },
		}
	do
		pottedPlant(
			F,
			ps[1] :: number,
			0.02,
			YW + 0.24,
			ps[2] :: number,
			ps[3] :: number,
			ps[4] :: Color3,
			ps[5] :: Color3,
			"boxwood"
		)
	end
	downpipe(F, -5.2, 0.1, VB + 4.35, 0.04, INK)
	dressBackAndSides({ R, B }, { VB + 1.95 }, WHITE, GLASS_DARK, VB + 4.4)
end

-- ============================================================================
-- 14) 강남11길 50: 흰 가로 클랩보드 사이딩 + 적갈색 벽돌 기단(0.95m) + 적갈색 스페인 기와 서측 박공지붕
--     (지붕 밖으로 튀어나온 부유 들보 완전 제거!) + 좌측 후퇴 현관 포치·기와 처마 +
--     가느다란 흑색 철제 X펜스(w=0.75m 서측, w=2.80m 남측 — 미검증 Vacant_yard_092 정리!) + 노출 은색 배관
-- 주의: B(E) 는 48 과 0.60m 간극 → B 돌출 0.08m 이하.
-- 근거: AUDIT.md L69 + PAIRS2/Gangnam11__강남11길_50.jpg (OiLsUHfJzNGKPgad-cfnhg:106)
-- ============================================================================
Gangnam11["강남11길 50"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.99, 0, 0.11) })
	if not b then
		return
	end
	clearUnverifiedYard(model, "yard_092")
	local F, L, R, B = b.front, b.left, b.right, b.back
	local hf = F.width / 2 -- 4.20m (서측 도로면 반폭)
	local TOP = 3.35
	local clapboardW: Dress.Look = { color = rgb(206, 206, 204), family = "wood_slat" }
	local brickWarm: Dress.Look = { color = rgb(122, 68, 54), family = "brick_red" }
	local roofTile: Dress.Look = { color = rgb(138, 70, 48), family = "roof_tile" }
	local trimDark: Dress.Look = { color = rgb(44, 32, 26), material = METAL }
	local curbStone: Dress.Look = { color = rgb(136, 134, 128), family = "painted_concrete" }
	local gravelBed: Dress.Look = { color = rgb(124, 120, 114), material = Enum.Material.Pebble }
	local fenceBlack: Dress.Look = { color = rgb(28, 30, 34), material = METAL }
	local pipeLook: Dress.Look = { color = PIPE_SILVER, material = METAL }

	-- 본채: 좌측(북서) 현관 알코브 1.05m 후퇴 + 우측 본채(적갈색 벽돌 0.95m 기단 + 흰 가로 클랩보드!)
	Dress.mass(F, "HouseMain", -1.65, hf, -0.04, TOP, 0, R.width, clapboardW)
	Dress.mass(F, "HouseRecessNW", -hf, -1.65, -0.04, TOP, 1.05, R.width, clapboardW)
	Dress.box(F, "RecessSoffit", -2.92, TOP - 0.08, -0.52, 2.60, 0.18, 1.12, clapboardW)
	-- 적갈색 벽돌 기단(0..0.95m, 본채·후퇴부 모두 적용!) + 가로 클랩보드 줄눈
	Dress.box(F, "BrickBaseMain", (-1.65 + hf) * 0.5, 0.46, 0.03, hf + 1.68, 0.96, 0.06, brickWarm)
	Dress.box(
		F,
		"BrickBaseRecess",
		(-hf - 1.65) * 0.5,
		0.46,
		-1.02,
		hf - 1.62,
		0.96,
		0.06,
		brickWarm
	)
	Dress.box(F, "BrickBaseSide", -1.68, 0.46, -0.52, 0.06, 0.96, 1.08, brickWarm)
	weldedJoints(
		F,
		"ClapboardF",
		-1.55,
		hf - 0.1,
		1.15,
		TOP - 0.12,
		0.26,
		nil,
		0.012,
		rgb(168, 168, 166)
	)

	-- 진짜 서측(F)·동측(B) 적갈색 스페인 기와 박공지붕(PAIRS2 50 실측! 공중에 뜨던 부유 들보 완전 제거!)
	Dress.gable(F, "GableW", TOP, F.width, 1.75, 0.24, clapboardW)
	Dress.gable(B, "GableE", TOP, F.width, 1.75, 0.24, clapboardW)
	Dress.pitched(F, F.width, R.width, TOP, 1.75, 0.26, roofTile, 0.85)
	-- 서측 박공 처마를 정확히 감싸는 암갈색 바지보드(bargeboard, 지붕 경사와 100% 일치!)
	local gAng = math.atan2(1.75, hf)
	local gLen = math.sqrt(hf * hf + 1.75 * 1.75) + 0.26
	for _, s in { -1, 1 } do
		local barge = Dress.box(
			F,
			"WestBargeboard",
			s * hf * 0.5,
			TOP + 0.88,
			0.22,
			gLen,
			0.20,
			0.10,
			trimDark
		)
		barge.CFrame *= CFrame.Angles(0, 0, -s * gAng)
	end
	-- 우측 남향 도머(스페인 기와 박공 도머)
	Dress.box(F, "DormerBox", 1.85, TOP + 0.82, -1.95, 1.45, 0.96, 1.35, clapboardW)
	windowRich(F, 1.85, TOP + 0.92, 0.68, 0.52, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 2,
		w = -1.26,
		stain = false,
	})
	Dress.box(F, "DormerRoof", 1.85, TOP + 1.42, -1.95, 1.78, 0.22, 1.65, roofTile)

	-- 좌측(북서) 후퇴 현관 알코브(w = -1.05m) + 적갈색 스페인 기와 현관 지붕 + 곡면 투명 도어 캐노피!
	local porchTile = Dress.box(F, "WestPorchRoof", -2.92, 3.08, -0.35, 2.55, 0.20, 1.55, roofTile)
	porchTile.CFrame *= CFrame.Angles(math.rad(15), 0, 0)
	Dress.box(F, "WestPorchFascia", -2.92, 2.86, 0.36, 2.60, 0.16, 0.10, trimDark)
	doorDetail(F, -2.55, 0.04, -1.03, 0.98, 2.08, trimDark.color, rgb(74, 48, 36), {
		glass = true,
		mat = false,
	})
	local doorCanopy = Dress.box(F, "DoorPolyCanopy", -2.55, 2.34, -0.78, 1.24, 0.04, 0.48, {
		color = rgb(206, 218, 226),
		material = PLASTIC,
	})
	doorCanopy.Transparency = 0.42
	doorCanopy.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
	-- 서벽 노출 은색 수평 가스배관 + 양단 드롭 + 클램프 4 + 원형 환기캡 2기 + 좌측 계량기함(PAIRS2 50 실측!)
	Dress.box(F, "WestGasHoriz", 0.32, 2.28, 0.05, 3.75, 0.045, 0.045, pipeLook)
	Dress.box(F, "WestGasDropL", -1.52, 1.98, 0.05, 0.045, 0.62, 0.045, pipeLook)
	Dress.box(F, "WestGasDropR", 2.18, 2.08, 0.05, 0.045, 0.42, 0.045, pipeLook)
	for _, cu in { -0.9, 0.0, 0.9, 1.75 } do
		Dress.box(F, "WestGasClamp", cu, 2.28, 0.035, 0.06, 0.08, 0.07, trimDark)
	end
	ventCap(F, -0.45, 2.82, 0.02)
	ventCap(F, 2.25, 2.94, 0.02)
	cableBox(F, -1.82, 1.65, -0.98)
	downpipe(F, -3.95, 0.08, 2.86, 0.28, trimDark.color)
	downpipe(F, 3.85, 0.08, 3.12, 0.06, trimDark.color)

	-- 서측(F) 도로변(w = 0.72m) 가느다란 흑색 철제 X펜스(rod = 0.026m!) + 좌측 현관 소형 쪽문 + 자갈 화단
	local FW = 0.72
	Dress.box(F, "WestGravelBed", 0.9, 0.04, FW * 0.5, 5.8, 0.16, FW, gravelBed, true)
	Dress.box(F, "CurbW", 0, 0.12, FW, F.width + 0.16, 0.28, 0.14, curbStone, true)
	weldedLattice(F, "LotFenceWMain", 0.85, 0.26, FW, 6.45, 0.92, 6, fenceBlack, false, 0.026)
	weldedLattice(F, "LotFenceWGate", -3.15, 0.26, FW, 1.55, 0.92, 2, fenceBlack, false, 0.026)

	-- 남측(R) 정면 + 도로 쪽 앞마당(w = 2.80m!, Vacant_yard_092 정리 완료!)
	Dress.box(R, "BrickPorchL", -3.25, 1.62, 0.04, 2.35, 3.24, 0.08, brickWarm)
	doorDetail(R, -2.85, 0.1, 0.06, 1.12, 2.18, trimDark.color, rgb(74, 48, 36), {
		glass = true,
		mat = false,
		keypad = true,
	})
	wallLantern(R, -2.05, 2.35, 0.08)
	windowRich(R, 0.1, 1.62, 2.48, 1.78, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.box(R, "BrickPierR", 3.15, 1.62, 0.04, 2.55, 3.24, 0.08, brickWarm)
	windowRich(R, 3.15, 2.45, 0.84, 0.5, { frame = WHITE, glass = GLASS_DARK, cols = 2, w = 0.08 })
	local RW = 2.80
	Dress.box(R, "SouthYardPad", 0, 0.06, RW * 0.5, R.width + 0.1, 0.20, RW, gravelBed, true)
	Dress.box(R, "CurbS", 0, 0.16, RW, R.width + 0.2, 0.36, 0.18, curbStone, true)
	weldedLattice(R, "LotFenceS", 0.35, 0.34, RW, R.width - 0.6, 0.92, 7, fenceBlack, false, 0.026)
	Dress.box(R, "GatePierSW", -4.15, 0.72, RW, 0.36, 1.48, 0.28, curbStone, true)
	Dress.box(R, "MailboxRed", -4.15, 1.12, RW + 0.16, 0.28, 0.32, 0.16, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(R, -4.15, 2.02, 0.10, "50")
	placeShrubOnFace(
		R,
		"RedPlumShrub",
		-2.95,
		0.16,
		1.55,
		1.75,
		1.95,
		1.15,
		rgb(146, 52, 74),
		"azalea"
	)
	placeShrubOnFace(
		R,
		"WhiteBlossomShrub",
		1.45,
		0.16,
		1.45,
		1.45,
		1.15,
		0.95,
		rgb(102, 132, 80),
		"boxwood"
	)
	dressBackAndSides({ L }, { 1.75 }, WHITE, GLASS_DARK, TOP)
	windowRich(B, 0, 1.75, 1.38, 1.15, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
end

return Gangnam11
