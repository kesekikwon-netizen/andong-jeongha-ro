--!strict
-- 강남7길 동측 17개 건물(15-5·15-8·15-10·15-11·21·23-8·23-9·23-10·23-11·26·31·33·36·37·38·40·42).
-- 근거: AUDIT.md Part 2 + PAIRS2(10동) + 네이버 거리뷰 2각도 전수 조사(17/17동, g7e_s1..s6).
-- 전화번호·얼굴·차량번호·URL·상표 로고·무문구 색판 0건. Dress.weld 순수 Color3 + 건물당 <420 파트.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local CONCRETE = Enum.Material.Concrete
local SMOOTH = Enum.Material.SmoothPlastic
local GLASS_BLUE = rgb(58, 108, 146)
local GLASS_DARK = rgb(44, 58, 66)
local NIGHT_SIGN_TAG = "NightSign"

local Gangnam7East = {}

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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 깊이 3.8m) 가구 정리
local function clearDoorAisle(model: Model, face: Dress.Face, doorU: number)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" or not d:IsA("BasePart") then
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
			pos.X + hx > doorU - 1.25
			and pos.X - hx < doorU + 1.25
			and pos.Z + hz > -3.8
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- 실내 상가 전면 키트 껍데기 제거 + 출입문 바깥 충돌벽 보완 + 12m 초과 룸 외부 필러 밀폐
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

-- 필로티·비상가·실내 상가를 모두 지면 base=0 기준으로 안전하게 열기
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

-- 용접 난간(반복 살을 Union 1파트로 합침, 순수 Color3)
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
	solid: boolean?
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
	addP(V(width, 0.055, 0.055), V(0, height - 0.03, 0))
	addP(V(width, 0.05, 0.05), V(0, 0.12, 0))
	local count = math.max(2, bars)
	for i = 0, count do
		local px = -width / 2 + width * i / count
		local bw = if i == 0 or i == count then 0.055 else 0.03
		addP(V(bw, height, bw), V(px, height / 2, 0))
	end
	local mesh, center =
		Dress.weld(pieces, name, { color = look.color, material = look.material or METAL })
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 X자 목재 데크 난간(38 고마담 · 21 청량왕족발 실측, 1파트)
local function weldedXDeckRail(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bays: number,
	color: Color3,
	solid: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3, rz: number?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.CFrame = CFrame.new(pos * SPM) * CFrame.Angles(0, 0, rz or 0)
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addP(V(width, 0.065, 0.075), V(0, height - 0.03, 0))
	addP(V(width, 0.055, 0.065), V(0, 0.10, 0))
	local bw = width / bays
	local innerH = height - 0.16
	local dLen = math.sqrt(bw * bw + innerH * innerH)
	local dAng = math.atan2(innerH, bw)
	for i = 0, bays do
		local px = -width * 0.5 + bw * i
		addP(V(0.075, height, 0.075), V(px, height * 0.5, 0))
		if i < bays then
			local cx = px + bw * 0.5
			local cy = 0.10 + innerH * 0.5
			addP(V(dLen, 0.042, 0.042), V(cx, cy, 0), dAng)
			addP(V(dLen, 0.042, 0.042), V(cx, cy, 0), -dAng)
		end
	end
	local mesh, center = Dress.weld(pieces, name, { color = color, material = WOOD })
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 백색 가로 사이딩 요철(1파트 용접, 순수 Color3)
local function weldedSiding(
	face: Dress.Face,
	name: string,
	v0: number,
	v1: number,
	step: number,
	color: Color3
)
	local pieces: { BasePart } = {}
	local py = v0
	while py <= v1 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(face.width - 0.06, 0.042, 0.028) * SPM
		p.Position = V(0, py, 0.016) * SPM
		p.Parent = face.parent
		table.insert(pieces, p)
		py += step
	end
	if #pieces >= 2 then
		local mesh, center = Dress.weld(pieces, name, { color = color, material = CONCRETE })
		mesh.CanCollide = false
		mesh.CastShadow = false
		mesh.CFrame = face.cf * center
		mesh.Parent = face.parent
	end
end

-- 원형 전면 간판(PartType.Cylinder Size.X = 두께, SurfaceGui Front/Right 매핑)
local function roundWallSign(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	dia: number,
	rimCol: Color3,
	boardCol: Color3,
	labels: { Dress.Label },
	lit: boolean?
)
	local rim = Dress.box(f, name .. "Rim", u, v, w, 0.07, dia + 0.08, dia + 0.08, {
		color = rimCol,
		material = METAL,
	})
	rim.Shape = Enum.PartType.Cylinder
	rim.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * CFrame.Angles(0, math.pi / 2, 0)
	local disc = Dress.box(f, name, u, v, w + 0.018, 0.06, dia, dia, {
		color = boardCol,
		material = SMOOTH,
	})
	disc.Shape = Enum.PartType.Cylinder
	disc.CFrame = f.cf * CFrame.new(V(u, v, w + 0.018) * SPM) * CFrame.Angles(0, math.pi / 2, 0)
	if lit ~= false then
		disc:SetAttribute("NightBoard", true)
		CollectionService:AddTag(disc, NIGHT_SIGN_TAG)
	end
	Dress.sign(f, u, v, w + 0.056, dia * 0.82, dia * 0.78, nil, labels, {
		lit = if lit ~= nil then lit else true,
	})
end

-- 접지 실외기(원형 팬 그릴 PartType.Cylinder 포함, 상표 로고 0건)
local function addAC(f: Dress.Face, u: number, vBase: number, w: number)
	Dress.box(f, "ACUnit", u, vBase + 0.36, w, 0.84, 0.72, 0.34, {
		color = rgb(198, 200, 202),
		material = METAL,
	}, true)
	local fan = Dress.box(f, "ACFan", u - 0.14, vBase + 0.38, w + 0.18, 0.024, 0.48, 0.48, {
		color = rgb(52, 56, 62),
		material = METAL,
	})
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame = f.cf
		* CFrame.new(V(u - 0.14, vBase + 0.38, w + 0.18) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
end

-- 접지 원통형 주황 라바콘(PartType.Cylinder Size.X = 높이)
local function addCone(f: Dress.Face, u: number, w: number)
	Dress.box(f, "ConeBase", u, 0.02, w, 0.30, 0.08, 0.30, { color = rgb(36, 38, 42) })
	local body =
		Dress.box(f, "ConeBody", u, 0.34, w, 0.62, 0.20, 0.20, { color = rgb(224, 78, 34) })
	body.Shape = Enum.PartType.Cylinder
	body.CFrame = f.cf * CFrame.new(V(u, 0.34, w) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	local band = Dress.box(f, "ConeBand", u, 0.42, w, 0.12, 0.215, 0.215, { color = WHITE })
	band.Shape = Enum.PartType.Cylinder
	band.CFrame = f.cf * CFrame.new(V(u, 0.42, w) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
end

-- 면 기준 실제 PBR 화분 + 관목 배치(구형·LeafyGrass 0건)
local function addPot(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	potCol: Color3,
	potH: number,
	shrubH: number,
	kind: MeshTemplates.ShrubKind
)
	Dress.box(f, "Pot", u, vBase + potH * 0.5, w, potH * 0.9, potH, potH * 0.9, {
		color = potCol,
		material = CONCRETE,
	})
	local cf = f.cf * CFrame.new(V(u, vBase + potH - 0.02, w) * SPM)
	local lv = cf.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = cf.Position / SPM,
		sizeM = V(shrubH * 0.92, shrubH, shrubH * 0.92),
		yawRad = math.atan2(-lv.X, -lv.Z),
		kind = kind,
		color = rgb(62, 108, 48),
		role = "LandmarkPotPlant",
		name = "PotShrub",
		canCollide = false,
		castShadow = false,
	})
end

-- 간결한 상가 쇼윈도(프레임 + 유리 + 멀리언)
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
	local wz = wOff or 0.1
	if transparent then
		Dress.pane(f, mid, cy, w, ch, tint, 0.44)
	else
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "Mullion", u0 + w * i / cols, cy, wz + 0.03, 0.06, ch, 0.06, flook)
	end
	Dress.box(f, "MullionH", mid, v1 - 0.03, wz + 0.03, w, 0.06, 0.06, flook)
end

-- 측면·후면 간결 창문(파트 절약: 면당 층별 2창)
local function sideWins(faces: { Dress.Face }, levels: { number }, frame: Color3, glass: Color3)
	for _, f in faces do
		for _, lv in levels do
			for _, k in { -0.26, 0.24 } do
				Dress.window(f, f.width * k, lv, 1.35, 1.2, {
					frame = frame,
					glass = glass,
					cols = 1,
				})
			end
		end
	end
end

-- 필로티 주차장 기본 1층(기둥 + 뒷벽·계단 코어 + 어두운 천장 + 선택적 바닥색·주차선)
local function pilotiBase(
	b: Dress.Building,
	pillarLook: Dress.Look,
	coreLook: Dress.Look,
	lobbySide: number,
	lobbyW: number,
	padColor: Color3?
)
	local F = b.front
	local h = b.W / 2
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D / 2, b.W - 0.1, 0.08, b.D - 0.1, {
		color = padColor or rgb(138, 136, 132),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "PilotiCeiling", 0, 3.36, -b.D * 0.45, b.W - 0.2, 0.08, b.D * 0.85, {
		color = rgb(36, 38, 42),
		material = CONCRETE,
	})
	Dress.mass(F, "PilotiBackCore", -h, h, 0, 3.4, b.D - 2.4, b.D, coreLook)
	if lobbySide < 0 then
		Dress.mass(F, "LobbyCore", -h, -h + lobbyW, 0, 3.4, 0.04, b.D - 2.4, coreLook)
		Dress.box(F, "LobbyDoor", -h + lobbyW / 2, 1.25, -0.01, lobbyW - 0.7, 2.35, 0.04, {
			color = GLASS_DARK,
			reflect = 0.22,
		})
	elseif lobbySide > 0 then
		Dress.mass(F, "LobbyCore", h - lobbyW, h, 0, 3.4, 0.04, b.D - 2.4, coreLook)
		Dress.box(F, "LobbyDoor", h - lobbyW / 2, 1.25, -0.01, lobbyW - 0.7, 2.35, 0.04, {
			color = GLASS_DARK,
			reflect = 0.22,
		})
	end
	local pL = if lobbySide < 0 then -h + lobbyW + 0.25 else -h + 0.35
	local pR = if lobbySide > 0 then h - lobbyW - 0.25 else h - 0.35
	for _, pu in { pL, pR } do
		Dress.box(F, "PilotiPier", pu, 1.7, -0.35, 0.55, 3.4, 0.65, pillarLook, true)
		Dress.box(F, "PilotiPierMid", pu, 1.7, -b.D * 0.48, 0.5, 3.4, 0.55, pillarLook, true)
	end
end

-- =============================================================================
-- 1) 강남7길 15-11: 연베이지 화강석 2층 + 흑색 1층('빵꾸똥꾸 문구야' · '셀프 문구점 오피스 25') + 노란 문틀(doorAt=3.45)
-- 근거: g7e_s1 (cG7rWLqQ:277 + yuL3nMAe:235)
-- =============================================================================
Gangnam7East["강남7길 15-11"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 3.45 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local door = b.doorU or 3.45
	local stone: Dress.Look = { color = rgb(186, 174, 168), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, dark)
	end

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, dark, {
		{ u0 = -4.5, u1 = 2.0, v0 = 0.12, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.42 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 쇼윈도 + 초록 상단 띠 + 간판 2개(55–80% 가독, 전화번호·캐릭터 제외) + 노란 문틀(door=3.45 개방)
	shopGlass(F, -4.5, 2.0, 0.12, 2.45, 3, INK, rgb(92, 96, 62), hasInt, 0.06)
	Dress.box(F, "AwningStrip", -1.25, 2.52, 0.24, 6.6, 0.16, 0.34, {
		color = rgb(48, 128, 66),
		material = METAL,
	})
	Dress.sign(F, -2.0, 3.06, 0.26, 4.7, 0.76, WHITE, {
		{
			text = "우리동네 1등 무인문구점",
			color = rgb(78, 80, 86),
			y = 0.18,
			sy = 0.22,
		},
		{
			text = "<b>빵꾸똥꾸 문구야</b>",
			color = rgb(36, 40, 48),
			y = 0.64,
			sx = 0.94,
			sy = 0.72,
			thick = 0.028,
		},
	})
	Dress.sign(F, 1.55, 3.06, 0.26, 2.25, 0.76, rgb(196, 36, 44), {
		{
			text = "<b>셀프 문구점\n오피스 25</b>",
			color = WHITE,
			sx = 0.92,
			sy = 0.76,
			thick = 0.024,
		},
	})
	local yelFrame: Dress.Look = { color = rgb(232, 184, 42), material = METAL }
	Dress.box(F, "DoorFrameL", door - 0.92, 1.22, 0.14, 0.08, 2.4, 0.1, yelFrame)
	Dress.box(F, "DoorFrameR", door + 0.92, 1.22, 0.14, 0.08, 2.4, 0.1, yelFrame)
	Dress.box(F, "DoorFrameT", door, 2.4, 0.14, 1.9, 0.08, 0.1, yelFrame)

	-- 2층 창 + 용접 스테인리스 가드레일(GuardRail2F, BalconyRail 금지!) + 지붕 처마
	Dress.window(F, -3.1, 5.2, 1.75, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 0.55, 5.15, 2.55, 1.65, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	weldedRail(F, "GuardRail2F", 0.55, 4.32, 0.22, 2.75, 0.85, 10, {
		color = rgb(198, 202, 208),
		material = METAL,
	}, false)
	Dress.window(F, 3.45, 5.3, 1.6, 1.8, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	sideWins({ L, R, B }, { 5.2 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, stone, rgb(56, 58, 64))
	Dress.plate(F, 4.65, "15-11")
end

-- =============================================================================
-- 2) 강남7길 15-5 월남선생: 진회색 현무암 슬레이트 3층 모던 코너 건물(동측 R 정면 + 남측 F 캐노피)
-- 근거: g7e_s1 (2H7VDpV-:244 + rbFVfkOk:287)
-- =============================================================================
Gangnam7East["강남7길 15-5"] = function(model: Model)
	local b, hasInt = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local slate: Dress.Look = { color = rgb(78, 82, 88), family = "slate_stone" }
	local trim: Dress.Look = { color = rgb(44, 46, 52), material = METAL }

	if hasInt then
		prepareInterior(model, b, b.doorU or 3.5, slate)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, slate)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, slate)

	-- 동측면 R(w=9.6, 골목 정면): 월남선생 통유리 + 크림 간판 + 우측 계단 로비·2단 화강석 계단·세로 청색 계단창
	shopGlass(R, -4.3, 1.6, 0.12, 2.5, 4, rgb(42, 34, 28), rgb(52, 46, 38), false, 0.08)
	Dress.sign(R, -1.6, 3.12, 0.22, 4.6, 0.78, rgb(228, 224, 206), {
		{
			text = "<b>월남선생</b>  베트남 쌀국수",
			color = rgb(42, 34, 26),
			sx = 0.94,
			sy = 0.74,
			thick = 0.028,
		},
	})
	Dress.box(R, "LobbyGlass", 3.15, 1.35, 0.08, 2.0, 2.45, 0.05, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.box(R, "LobbyStep1", 3.15, 0.12, 0.28, 2.15, 0.24, 0.44, {
		color = rgb(148, 148, 146),
		family = "granite_panel",
	}, true)
	Dress.box(R, "LobbyStep2", 3.15, 0.06, 0.62, 2.15, 0.12, 0.34, {
		color = rgb(148, 148, 146),
		family = "granite_panel",
	}, true)
	Dress.window(R, -2.5, 5.4, 2.1, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.window(R, -2.5, 8.6, 2.1, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.window(R, 3.15, 6.8, 1.05, 5.2, { frame = INK, glass = GLASS_BLUE, cols = 1, rows = 3 })
	Dress.plate(R, 4.45, "15-5")

	-- 남측면 F(w=14.5): 돌출 1층 캐노피 + 모서리 간판 + 옥상 용접 철제 난간 + 실외기
	Dress.box(F, "SouthCanopy", 0.5, 3.25, 0.35, 11.8, 0.28, 0.7, slate)
	Dress.sign(F, 5.4, 3.25, 0.74, 2.4, 0.48, rgb(228, 224, 206), {
		{
			text = "<b>월남선생</b>",
			color = rgb(42, 34, 26),
			sx = 0.92,
			sy = 0.78,
			thick = 0.024,
		},
	})
	addAC(F, 3.6, 0.02, 0.22)
	for _, lv in { 5.4, 8.6 } do
		for _, su in { -4.2, 0.4, 4.8 } do
			Dress.window(F, su, lv, 2.0, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "RoofRail", 0, TOP + 0.35, -0.1, b.W - 0.8, 0.9, 18, trim, false)
	sideWins({ L, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, slate, rgb(44, 46, 52))
end

-- =============================================================================
-- 3) 강남7길 15-8 로얄 빌리지: 1층 흑색 화강석 필로티·금색 로비문 + 2~3층 삼각 박공창·코너 콰인
-- 근거: g7e_s2 (0bIyFUER:81 + cG7rWLqQ:123)
-- =============================================================================
Gangnam7East["강남7길 15-8"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(156, 154, 152), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(54, 56, 60), family = "slate_stone" }
	local brickIn: Dress.Look = { color = rgb(138, 86, 68), family = "brick_red" }
	local goldM: Dress.Look = { color = rgb(194, 162, 76), material = METAL }
	local timber: Dress.Look = { color = rgb(72, 50, 38), material = WOOD }

	pilotiBase(b, darkBase, brickIn, -1, 2.75)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 1층 흑색 화강석 파시아 + 'Royal Village 로얄 빌리지' + 금색 로비 문틀 + 벽등 2개
	Dress.box(F, "PilotiFascia", 0, 3.02, 0.1, b.W + 0.1, 0.82, 0.24, darkBase)
	Dress.sign(F, -4.0, 3.04, 0.24, 2.25, 0.48, rgb(48, 50, 54), {
		{ text = "Royal Village", color = rgb(212, 208, 198), y = 0.38, sx = 0.92, sy = 0.50 },
		{ text = "로얄 빌리지", color = rgb(196, 192, 184), y = 0.78, sx = 0.82, sy = 0.28 },
	}, { lit = false })
	for _, du in { -0.92, 0.92 } do
		Dress.box(F, "GoldDoorJamb", -h + 1.38 + du, 1.25, 0.04, 0.07, 2.4, 0.08, goldM)
	end
	Dress.box(F, "GoldDoorTop", -h + 1.38, 2.42, 0.04, 1.92, 0.07, 0.08, goldM)
	for _, lu in { 0.3, 3.2 } do
		Dress.box(F, "WallLantern", lu, 2.95, 0.26, 0.16, 0.28, 0.16, {
			color = rgb(172, 166, 154),
			material = METAL,
		})
	end

	-- 2~3층 창 + 시그니처 삼각 창문 페디먼트 + 우측 어두운 코너 콰인(g7e_s2 TL 실측!)
	for _, lv in { 5.35, 8.45 } do
		Dress.window(F, -3.5, lv, 0.85, 1.1, { frame = INK, glass = GLASS_BLUE, cols = 1 })
		Dress.box(F, "WinPedimentS", -3.5, lv + 0.72, 0.08, 1.15, 0.22, 0.14, darkBase)
		Dress.window(F, 0.9, lv, 2.5, 1.55, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		Dress.box(F, "WinPedimentL", 0.9, lv + 0.94, 0.08, 2.85, 0.24, 0.14, darkBase)
	end
	for qi = 0, 2 do
		Dress.box(F, "QuoinBar", h - 0.38, 5.45 + qi * 0.42, 0.06, 0.72, 0.14, 0.10, darkBase)
	end
	Dress.box(F, "RoofEave", 0, TOP + 0.18, 0.25, b.W + 0.5, 0.28, 0.9, timber)
	sideWins({ L, R, B }, { 5.3, 8.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, rgb(66, 48, 38))
	Dress.plate(F, 4.9, "15-8")
end

-- =============================================================================
-- 4) 강남7길 15-10 디어제이: 1층 검은 통유리 카페 + 퍼걸러·입간판·화분 + 2층 회색 석재 8칸 가로 띠창
-- 근거: g7e_s2 (cG7rWLqQ:71 + yuL3nMAe:110)
-- =============================================================================
Gangnam7East["강남7길 15-10"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local stone: Dress.Look = { color = rgb(150, 152, 156), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local steel: Dress.Look = { color = rgb(44, 46, 50), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, dark)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	shopGlass(F, -4.9, 4.7, 0.1, 2.85, 5, INK, rgb(56, 52, 46), false, 0.08)
	Dress.box(F, "RightWing", h - 0.18, TOP / 2 + 0.25, 0.18, 0.48, TOP + 0.65, 0.48, dark)
	-- 앞마당 검은 철제 퍼걸러 프레임 + 목재 A-보드 '디어제이 / 어! 카페다' + 화분(g7e_s2 BR 실측, 도로 +4m 이격!)
	for _, pu in { -4.6, -1.6, 1.4, 4.4 } do
		Dress.box(F, "PergolaPost", pu, 1.48, 2.05, 0.06, 2.96, 0.06, steel)
	end
	Dress.box(F, "PergolaBeam", -0.1, 2.94, 2.05, 9.1, 0.06, 0.06, steel)
	Dress.sign(F, -3.9, 0.64, 2.25, 0.62, 1.18, rgb(228, 222, 206), {
		{ text = "디어제이", color = INK, y = 0.22, sy = 0.22 },
		{
			text = "<b>어!\n카페다</b>",
			color = rgb(58, 46, 38),
			y = 0.62,
			sy = 0.56,
			thick = 0.024,
		},
	}, { lit = false })
	for _, pu in { -2.8, -1.1, 2.2, 3.5 } do
		addPot(F, pu, 0, 1.85, rgb(146, 102, 74), 0.34, 0.52, "pot_plant")
	end
	Dress.window(F, -0.2, 5.4, 9.2, 1.08, { frame = WHITE, glass = GLASS_BLUE, cols = 8 })
	sideWins({ L, R, B }, { 5.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, dark, INK)
	Dress.plate(F, 5.0, "15-10")
end

-- =============================================================================
-- 5) 강남7길 23-11 유쾌한집: 금장 테두리 검은 간판(금·백 글씨) + 금색 1층 프레임 + 녹색 주차 마당·흰 선(doorAt=-0.35)
-- 근거: AUDIT.md L174 + PAIRS2/23-11 (e8cbpHSF:263) + g7e_s4 (BYEsy-xy:298)
-- =============================================================================
Gangnam7East["강남7길 23-11"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = -0.35 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -0.35
	local stone: Dress.Look = { color = rgb(156, 150, 152), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(40, 42, 46), family = "slate_stone" }
	local goldCol = rgb(198, 168, 86)
	local goldLook: Dress.Look = { color = goldCol, material = METAL }
	local bronze = rgb(142, 128, 86)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, dark)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, dark, {
		{ u0 = -4.6, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 2.75, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- AUDIT.md L174: 금색 1층 창·문틀 + 금색 테두리 검은 간판('유쾌한 집 · 육회하는 집') + 녹색 주차 마당·흰 선!
	shopGlass(F, -4.6, door - 0.95, 0.08, 2.48, 2, goldCol, rgb(42, 40, 38), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.75, 0.08, 2.48, 2, goldCol, rgb(42, 40, 38), hasInt, 0.06)
	-- 통과형 출입문 금색 문틀(door=-0.35 100% 개방!)
	Dress.box(F, "GoldDoorL", door - 0.95, 1.25, 0.14, 0.07, 2.46, 0.08, goldLook)
	Dress.box(F, "GoldDoorR", door + 0.95, 1.25, 0.14, 0.07, 2.46, 0.08, goldLook)
	Dress.box(F, "GoldDoorTop", door, 2.46, 0.14, 1.98, 0.07, 0.08, goldLook)
	Dress.box(F, "GoldTransomBand", -0.92, 2.18, 0.16, 7.35, 0.06, 0.05, goldLook)
	-- 금장 테두리 검은 간판 + '유쾌한 집 / 육회하는 집'(55–80%, 전화번호 제외)
	Dress.box(F, "SignGoldFrame", -0.9, 3.12, 0.21, 7.76, 0.94, 0.08, goldLook)
	Dress.sign(F, -0.9, 3.12, 0.28, 7.56, 0.80, rgb(28, 30, 34), {
		{
			text = '<b>유쾌한 집</b>  <font color="#E2C272">육회하는 집</font>',
			color = WHITE,
			sx = 0.94,
			sy = 0.78,
			thick = 0.028,
		},
	})
	Dress.blade(F, -5.2, 4.3, 0.56, 2.2, WHITE, {
		{
			text = "육회·뭉티기\n유쾌한집",
			color = INK,
			sx = 0.88,
			sy = 0.78,
			thick = 0.02,
		},
	})
	Dress.box(F, "LobbyDoor", 4.2, 1.25, 0.18, 1.55, 2.35, 0.04, {
		color = GLASS_DARK,
		reflect = 0.18,
	})
	Dress.box(F, "LobbyGoldTop", 4.2, 2.44, 0.19, 1.66, 0.08, 0.08, goldLook)
	Dress.sign(F, 4.2, 2.96, 0.24, 1.65, 0.38, rgb(42, 44, 48), {
		{ text = "월송 빌라트", color = rgb(228, 214, 178), sx = 0.92, sy = 0.72 },
	}, { lit = false })
	-- 녹색 도장 전면·좌측 주차 마당 + 흰 주차선(PAIRS2/23-11 실측, front_to_road=+3.24m -> w<=2.2m 안전!)
	Dress.box(F, "GreenYardPad", -0.8, 0.005, 1.12, b.W + 0.8, 0.09, 2.16, {
		color = rgb(74, 128, 96),
		family = "painted_concrete",
	})
	Dress.box(F, "GreenYardLineF", -0.8, 0.055, 2.12, b.W + 0.6, 0.01, 0.10, { color = WHITE })
	Dress.box(F, "GreenYardLineL", -5.2, 0.055, 1.12, 0.10, 0.01, 2.04, { color = WHITE })
	-- 좌측 접이식 의자 + 하얀 통(출입문 비간섭)
	Dress.box(
		F,
		"ShopChair",
		-4.45,
		0.24,
		0.55,
		0.42,
		0.48,
		0.42,
		{ color = rgb(138, 114, 88), material = WOOD }
	)
	local bucket =
		Dress.box(F, "WhiteBucket", -3.92, 0.22, 0.62, 0.44, 0.32, 0.32, { color = WHITE })
	bucket.Shape = Enum.PartType.Cylinder
	bucket.CFrame = F.cf * CFrame.new(V(-3.92, 0.22, 0.62) * SPM) * CFrame.Angles(0, 0, math.pi / 2)

	-- 2~3층 브론즈 틀 창 + 우측 세로 계단창
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -2.5, lv, 2.2, 1.45, { frame = bronze, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 1.35, lv, 1.4, 1.45, { frame = bronze, glass = GLASS_BLUE, cols = 2 })
	end
	Dress.window(F, 4.45, 6.9, 0.9, 5.4, { frame = bronze, glass = GLASS_BLUE, cols = 1, rows = 4 })
	sideWins({ L, R, B }, { 5.4, 8.6 }, bronze, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, stone, INK)
	Dress.plate(F, 3.25, "23-11")
end

-- =============================================================================
-- 6) 강남7길 23-9: 연회색 미장 3층 + 1·2층 흰 블라인드(reflect 미사용으로 밝은 백색 유지!) + 갈색 2단 계단
-- 근거: AUDIT.md L174 + PAIRS2/23-9 (BYEsy-xy:263) + g7e_s4 (uO6qJAO8:285)
-- =============================================================================
Gangnam7East["강남7길 23-9"] = function(model: Model)
	local b, hasInt = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stucco: Dress.Look = { color = rgb(192, 196, 198), family = "painted_concrete" }
	local shutter: Dress.Look = { color = rgb(138, 134, 126), material = METAL }
	local blindLook: Dress.Look = { color = rgb(236, 238, 234), material = SMOOTH }

	if hasInt then
		prepareInterior(model, b, b.doorU or -0.4, stucco)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stucco)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stucco)

	-- 1층 좌측 셔터·파란 기단 + 중앙 은색틀 매입 상가(흰 블라인드!) + 우측 계단 현관·2단 갈색 원목 계단
	Dress.box(F, "ShutterL", -4.1, 1.38, 0.08, 2.5, 2.08, 0.06, shutter)
	Dress.box(
		F,
		"ShutterBaseBlue",
		-4.1,
		0.24,
		0.09,
		2.52,
		0.48,
		0.06,
		{ color = rgb(44, 72, 124), material = METAL }
	)
	shopGlass(F, -2.1, 1.15, 0.16, 2.48, 2, rgb(156, 160, 164), rgb(82, 96, 94), false, 0.08)
	Dress.box(
		F,
		"ShopStep",
		-0.48,
		0.08,
		0.26,
		3.35,
		0.16,
		0.42,
		{ color = rgb(158, 160, 162), material = CONCRETE },
		true
	)
	-- 1층·2층 창 안쪽 밝은 흰 블라인드(reflect=0 으로 glassTone 암화 회피! PAIRS2/23-9 실측)
	Dress.box(F, "WhiteBlind1F", -0.48, 1.48, 0.105, 3.05, 1.92, 0.015, blindLook)
	Dress.box(F, "LobbyGlass", 3.55, 1.28, 0.08, 2.35, 2.32, 0.05, {
		color = rgb(48, 72, 74),
		reflect = 0.22,
	})
	Dress.box(F, "EntryStepTop", 3.55, 0.12, 0.30, 2.65, 0.24, 0.42, {
		color = rgb(78, 46, 38),
		material = WOOD,
	}, true)
	Dress.box(F, "EntryStepBot", 3.55, 0.06, 0.56, 2.65, 0.12, 0.28, {
		color = rgb(68, 40, 34),
		material = WOOD,
	}, true)

	-- 2~3층 흰 창 + 2층 흰 블라인드 + 우측 대형 청록 계단 유리창
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -4.1, lv, 1.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, -0.5, lv, 2.5, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		if lv == 5.4 then
			Dress.box(F, "WhiteBlind2F", -0.5, lv, 0.092, 2.32, 1.28, 0.012, blindLook)
		end
		Dress.window(F, 3.55, lv, 2.45, 2.0, {
			frame = INK,
			glass = rgb(62, 102, 106),
			cols = 2,
			rows = 2,
		})
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stucco, rgb(92, 96, 100))
	Dress.plate(F, 1.75, "23-9")
end

-- =============================================================================
-- 7) 강남7길 21 청량 왕 족발: 노후·얼룩진 백색 가로 사이딩 + 2장 기하 음식판·미닫이창 + 원형팬 실외기 + 동측 R X자 목재 데크
-- 근거: AUDIT.md L175 + PAIRS2/21 (OW7JjfxT:351) + g7e_s5 (zNf5QuHG:248)
-- =============================================================================
Gangnam7East["강남7길 21"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.05
	local siding: Dress.Look = { color = rgb(216, 214, 208), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(138, 132, 122), material = CONCRETE }
	local trimBlue: Dress.Look = { color = rgb(42, 86, 134), material = METAL }
	local woodDark: Dress.Look = { color = rgb(118, 72, 38), material = WOOD }

	Dress.mass(F, "Plinth", -h, h, 0, 0.38, 0, b.D, plinth)
	Dress.mass(F, "MainMass", -h, h, 0.38, TOP, 0, b.D, siding)
	for _, f in { F, R, L, B } do
		Dress.box(f, "TopTrim", 0, TOP + 0.06, 0.04, f.width + 0.08, 0.14, 0.18, trimBlue)
	end
	weldedSiding(F, "SidingRibsF", 0.48, 3.92, 0.19, rgb(186, 184, 178))
	weldedSiding(R, "SidingRibsR", 0.48, 3.92, 0.19, rgb(186, 184, 178))
	-- AUDIT.md L175: 사이딩 노후·빗물 얼룩 띠(하단·창 아래 녹얼룩)
	local stainF = Dress.box(F, "SidingWeatherStain", 3.5, 0.48, 0.036, 7.2, 0.46, 0.012, {
		color = rgb(118, 92, 66),
		material = CONCRETE,
	})
	stainF.Transparency = 0.54
	stainF.CastShadow = false

	-- 남측면 F 좌측: 갈색 원목 미닫이 출입구 + 짙은 어닝 + '오뎅·우동·튀김' 밸런스 + 둥근 붉은 돌출간판
	Dress.box(F, "WoodEntry", -1.1, 1.22, 0.08, 2.2, 2.24, 0.08, woodDark)
	for _, du in { -0.52, 0.52 } do
		Dress.box(F, "DoorPane", -1.1 + du, 1.56, 0.13, 0.84, 1.08, 0.03, {
			color = rgb(44, 38, 34),
			reflect = 0.18,
		})
	end
	Dress.box(F, "WoodStep", -1.1, 0.11, 0.24, 2.25, 0.22, 0.44, woodDark, true)
	Dress.awning(F, -1.1, 2.66, 2.5, 0.54, 0.34, rgb(48, 40, 38))
	Dress.sign(F, -1.1, 2.19, 0.59, 2.32, 0.26, nil, {
		{ text = "오뎅  ·  우동  ·  튀김", color = WHITE, sy = 0.74 },
	}, { lit = false })
	Dress.blade(F, 0.24, 2.86, 0.44, 0.56, rgb(196, 42, 46), {
		{ text = "족발", color = WHITE, sy = 0.72, thick = 0.025 },
	})

	-- 중앙~우측(u=0.4..6.9): 3연 은색 틀 + 하단 미닫이 창 + 상단 파란 판 1개 + 음식 사진형 기하 패널 2개(AUDIT.md L175!)
	local winFrame: Dress.Look = { color = rgb(168, 172, 178), material = METAL }
	Dress.box(F, "ShopWinFrame", 3.65, 1.62, 0.08, 6.72, 1.52, 0.08, winFrame)
	for _, su in { 1.45, 3.65, 5.85 } do
		Dress.box(F, "SlideWinGlass", su, 1.08, 0.125, 2.02, 0.36, 0.03, {
			color = rgb(52, 62, 68),
			reflect = 0.18,
		})
		Dress.box(F, "SlideWinMid", su, 1.08, 0.145, 0.05, 0.36, 0.04, winFrame)
	end
	for _, mu in { 2.55, 4.75 } do
		Dress.box(F, "WinMullion", mu, 1.62, 0.135, 0.08, 1.48, 0.06, winFrame)
	end
	Dress.sign(F, 1.45, 1.84, 0.16, 2.06, 0.94, rgb(44, 114, 172), {
		{
			text = "더 산뜻하고\n더 깔끔해진 맛",
			color = WHITE,
			sx = 0.92,
			sy = 0.68,
			thick = 0.02,
		},
	}, { lit = false })
	-- 2장 음식 사진형 기하 패널(족발 접시 + 녹색 소주병 기하 도형, 상표 로고·전화번호 0건!)
	for _, fspec in { { 3.65, "청량 왕 족발" }, { 5.85, "왕족발 · 보쌈" } } do
		local fu = fspec[1] :: number
		local flbl = fspec[2] :: string
		Dress.box(
			F,
			"FoodBoardBg",
			fu,
			1.84,
			0.145,
			2.06,
			0.94,
			0.025,
			{ color = rgb(62, 28, 24), material = SMOOTH }
		)
		local platter = Dress.box(
			F,
			"FoodPlatter",
			fu - 0.12,
			1.76,
			0.168,
			0.015,
			0.62,
			0.62,
			{ color = rgb(232, 224, 212) }
		)
		platter.Shape = Enum.PartType.Cylinder
		platter.CFrame = F.cf
			* CFrame.new(V(fu - 0.12, 1.76, 0.168) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		local meat = Dress.box(
			F,
			"FoodMeat",
			fu - 0.12,
			1.76,
			0.178,
			0.014,
			0.46,
			0.46,
			{ color = rgb(156, 78, 42) }
		)
		meat.Shape = Enum.PartType.Cylinder
		meat.CFrame = F.cf
			* CFrame.new(V(fu - 0.12, 1.76, 0.178) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		Dress.box(
			F,
			"FoodBottle",
			fu + 0.62,
			1.72,
			0.17,
			0.16,
			0.48,
			0.015,
			{ color = rgb(44, 134, 62) }
		)
		Dress.box(
			F,
			"FoodBottleNeck",
			fu + 0.62,
			2.02,
			0.17,
			0.07,
			0.16,
			0.015,
			{ color = rgb(36, 114, 52) }
		)
		Dress.sign(F, fu, 2.16, 0.19, 1.92, 0.28, nil, {
			{
				text = flbl,
				color = rgb(248, 226, 146),
				sx = 0.92,
				sy = 0.78,
				stroke = INK,
				thick = 0.02,
			},
		}, { lit = false })
	end
	-- 지면 실외기(원형 팬 그릴 PartType.Cylinder, 상표 로고 제외!)
	addAC(F, 1.55, 0.0, 0.24)

	-- 동측면 R(w=11.5, g7e_s5 TL 실측): 남반 '청량 왕 족발' + 북반 X자 난간 목재 데크·계단
	shopGlass(R, -4.4, -0.8, 0.1, 2.38, 3, rgb(172, 40, 46), rgb(56, 44, 42), false, 0.08)
	Dress.sign(R, -2.6, 3.18, 0.16, 5.2, 1.05, rgb(236, 236, 232), {
		{
			text = '<b><font color="#1E8A44">청량</font> <font color="#C42830">왕</font> <font color="#1E8A44">족발</font></b>',
			color = rgb(30, 138, 68),
			sx = 0.94,
			sy = 0.78,
			thick = 0.03,
		},
	})
	Dress.plate(R, -0.35, "21")
	Dress.blade(R, 0.55, 2.25, 0.42, 0.76, rgb(188, 36, 42), {
		{ text = "청량\n족발", color = WHITE, sy = 0.76, thick = 0.02 },
	})
	Dress.window(
		R,
		1.65,
		1.78,
		2.25,
		1.32,
		{ frame = rgb(92, 72, 58), glass = GLASS_DARK, cols = 2 }
	)
	Dress.box(R, "WoodDeck", 4.15, 0.42, 0.48, 2.85, 0.84, 0.96, woodDark, true)
	for si = 1, 3 do
		Dress.box(
			R,
			"DeckStep" .. tostring(si),
			2.48 - si * 0.22,
			0.14 * (4 - si),
			0.72,
			0.24,
			0.28 * (4 - si),
			0.48,
			woodDark
		)
	end
	Dress.box(R, "ResDoor", 3.85, 1.88, 0.08, 1.05, 2.05, 0.06, {
		color = rgb(146, 144, 140),
		material = METAL,
	})
	Dress.window(R, 5.05, 1.98, 0.72, 0.82, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	weldedXDeckRail(R, "DeckRail", 4.15, 0.84, 0.92, 2.82, 0.78, 3, rgb(92, 54, 34), false)
	sideWins({ L, B }, { 1.8 }, rgb(164, 168, 174), GLASS_DARK)
end

-- =============================================================================
-- 8) 강남7길 23-10: 백색 가로 사이딩 주택 + 남측(R) 긴 베란다·녹색 마당·흰 메쉬 대문·함석 창고·흰 포대/말통 벽
-- 근거: AUDIT.md L174 + PAIRS2/23-10 (BYEsy-xy:83) + g7e_s5 (e8cbpHSF:95)
-- =============================================================================
Gangnam7East["강남7길 23-10"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 3.85
	local siding: Dress.Look = { color = rgb(228, 228, 224), family = "painted_concrete" }
	local trimDark: Dress.Look = { color = rgb(52, 46, 44), material = METAL }
	local tinRoof: Dress.Look = { color = rgb(104, 108, 114), material = METAL }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, siding)
	weldedSiding(F, "SidingRibsF", 0.25, TOP - 0.15, 0.20, rgb(198, 198, 194))
	for _, wu in { -1.45, 1.55 } do
		Dress.window(F, wu, 1.75, 1.25, 1.45, { frame = rgb(54, 46, 44), glass = GLASS_BLUE })
	end
	Dress.box(F, "RoofCap", 0, TOP + 0.08, 0.04, b.W + 0.16, 0.18, 0.2, trimDark)

	-- 남측면 R(12m 개방 마당 쪽, PAIRS2/23-10 실측!): 긴 처마 베란다 + 녹색 바닥 + 함석 창고 + 흰 메쉬 대문 + 흰 포대/말통 벽
	local verRoof = Dress.box(R, "VerandahRoof", 0, 2.58, 0.72, R.width - 0.4, 0.10, 1.48, trimDark)
	verRoof.CFrame = R.cf * CFrame.new(V(0, 2.58, 0.72) * SPM) * CFrame.Angles(0.14, 0, 0)
	for i = -2, 2 do
		Dress.box(R, "VerandahPost", i * 3.4, 1.26, 1.38, 0.08, 2.52, 0.08, trimDark)
	end
	-- 녹색 도장 마당 바닥(R 전면 도로변 -u 쪽: -R.width/2 .. -0.45, 흰 철망 대문 바로 안쪽!)
	local yardU = -R.width * 0.5 + 3.8
	Dress.box(R, "GreenYardFloor", yardU, 0.02, 3.6, 7.6, 0.08, 7.2, {
		color = rgb(72, 134, 92),
		family = "painted_concrete",
	}, true)
	-- 어두운 함석 지붕 마당 창고(R 도로변 우측 대문 바로 안쪽: -6.05..-1.65)
	local shedU = -R.width * 0.5 + 4.2
	Dress.box(R, "YardShedBody", shedU, 1.15, 5.4, 4.4, 2.3, 3.0, {
		color = rgb(96, 102, 108),
		material = METAL,
	}, true)
	for _, s in { -1, 1 } do
		local sr =
			Dress.box(R, "YardShedRoof", shedU, 2.52, 5.4 + s * 0.85, 4.7, 0.08, 1.85, tinRoof)
		sr.CFrame = R.cf
			* CFrame.new(V(shedU, 2.52, 5.4 + s * 0.85) * SPM)
			* CFrame.Angles(s * 0.26, 0, 0)
	end
	-- 도로변 흰 철망 대문·울타리(F 연장 u=+h..+h+7.2, w=0.85 -> 도로와 +1.85m 이격!) + 안쪽 흰 포대/말통 벽(1파트 용접!)
	weldedRail(
		F,
		"WhiteMeshGateL",
		h + 1.4,
		0.02,
		0.85,
		2.6,
		1.42,
		10,
		{ color = WHITE, material = METAL },
		true
	)
	weldedRail(
		F,
		"WhiteMeshGateR",
		h + 4.4,
		0.02,
		0.85,
		2.6,
		1.42,
		10,
		{ color = WHITE, material = METAL },
		true
	)
	Dress.box(
		F,
		"MeshPostRedBox",
		h + 0.2,
		1.05,
		0.92,
		0.24,
		0.34,
		0.16,
		{ color = rgb(196, 42, 46), material = METAL }
	)
	local sackPieces: { BasePart } = {}
	for row = 0, 3 do
		for col = 0, 4 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.38, 0.30, 0.34) * SPM
			p.Position = V((col - 2) * 0.40, 0.18 + row * 0.31, 0) * SPM
			p.Parent = F.parent
			table.insert(sackPieces, p)
		end
	end
	local sackWall, sCenter =
		Dress.weld(sackPieces, "WhiteSackWall", { color = rgb(236, 236, 232), material = SMOOTH })
	sackWall.CanCollide = true
	sackWall.CFrame = F.cf * CFrame.new(V(h + 5.8, 0, 0.45) * SPM) * sCenter
	sackWall.Parent = F.parent

	sideWins({ L, R, B }, { 1.8 }, rgb(54, 46, 44), GLASS_BLUE)
	Dress.parapet(b, TOP, 0.22, siding, rgb(52, 46, 44))
	Dress.plate(F, -3.25, "23-10")
end

-- =============================================================================
-- 9) 강남7길 23-8 취향마라: 1m 진홍 간판 + 갈색 어닝 + 크림 타일 프레임 차고·청황 줄 흰 셔터(doorAt=0.2)
-- 근거: AUDIT.md L176 + PAIRS2/23-8 (bsVaw6xx:83) + g7e_s5 (uO6qJAO8:107)
-- =============================================================================
Gangnam7East["강남7길 23-8"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 0.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.2
	local door = b.doorU or 0.2
	local stone: Dress.Look = { color = rgb(188, 184, 178), family = "granite_panel" }
	local creamTile: Dress.Look = { color = rgb(196, 186, 176), family = "granite_panel" }
	local red = rgb(204, 30, 56)
	local dark: Dress.Look = { color = rgb(40, 42, 46), family = "slate_stone" }

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	end
	Dress.mass(F, "UpperBody", -h, 3.1, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -3.8, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 2.8, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 좌측 계단 현관 + 중앙 '취향 마라' 1m 진홍 간판 + 갈색 어닝(door=0.2 개방) + 우측 크림 타일 프레임 차고·청황 줄 흰 셔터!
	Dress.box(F, "LobbyDoor", -5.4, 1.25, 0.18, 1.85, 2.38, 0.04, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	Dress.window(F, -5.4, 5.25, 1.85, 2.2, { frame = INK, glass = GLASS_BLUE, cols = 1, rows = 2 })
	shopGlass(F, -3.8, door - 0.95, 0.08, 2.48, 2, INK, rgb(42, 38, 38), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.8, 0.08, 2.48, 2, INK, rgb(42, 38, 38), hasInt, 0.06)
	Dress.awning(F, door + 0.45, 2.58, 3.2, 0.62, 0.26, rgb(76, 46, 42))
	Dress.sign(F, -0.5, 3.16, 0.24, 6.8, 1.02, red, {
		{
			text = "<b>취향 마라</b>",
			color = WHITE,
			x = 0.42,
			sx = 0.58,
			sy = 0.78,
			thick = 0.032,
		},
		{
			text = "마라탕 맛있는 집\n안동정하점",
			color = rgb(252, 232, 232),
			x = 0.84,
			sx = 0.28,
			sy = 0.58,
		},
	})
	Dress.blade(F, 2.95, 5.2, 0.48, 2.2, red, {
		{ text = "<b>취\n향\n마\n라</b>", color = WHITE, sy = 0.80, thick = 0.022 },
	})
	-- 우측 단층 차고: 크림 타일 프레임 + 몰딩 처마 + 청·황 가로줄 흰 이중 셔터 + 우측 끝 좁은 갈색 문(PAIRS2/23-8!)
	Dress.box(F, "GarageFrameTop", 4.9, 3.04, 0.20, 3.6, 0.72, 0.14, creamTile)
	Dress.box(F, "GarageCornice", 4.9, 3.44, 0.26, 3.74, 0.12, 0.24, creamTile)
	Dress.box(F, "GarageShutter", 4.72, 1.38, 0.18, 2.82, 2.52, 0.05, {
		color = rgb(232, 232, 228),
		material = METAL,
	})
	Dress.box(
		F,
		"ShutterMidBar",
		4.72,
		1.38,
		0.215,
		0.07,
		2.52,
		0.03,
		{ color = rgb(146, 148, 152), material = METAL }
	)
	Dress.box(
		F,
		"ShutterStripeBlue",
		4.72,
		1.72,
		0.21,
		2.78,
		0.09,
		0.02,
		{ color = rgb(62, 138, 206), material = METAL }
	)
	Dress.box(
		F,
		"ShutterStripeYel",
		4.72,
		1.16,
		0.21,
		2.78,
		0.09,
		0.02,
		{ color = rgb(232, 198, 44), material = METAL }
	)
	Dress.box(
		F,
		"GarageSideDoor",
		6.38,
		1.12,
		0.18,
		0.46,
		2.18,
		0.05,
		{ color = rgb(118, 108, 102), material = METAL }
	)
	Dress.mass(F, "GarageRoof", 3.1, h, 3.4, 3.65, 0, b.D, dark)

	-- 2층 4칸 넓은 창 + 2층 매스([-h, 3.1]) 전용 파라펫
	Dress.window(F, -0.6, 5.4, 5.8, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 4 })
	sideWins({ L }, { 5.4 }, WHITE, GLASS_BLUE)
	Dress.window(B, 1.8, 5.4, 1.8, 1.25, { frame = WHITE, glass = GLASS_BLUE })
	local bodyW = 3.1 + h
	local bodyMid = (-h + 3.1) / 2
	Dress.box(F, "ParapetF", bodyMid, TOP + 0.18, -0.1, bodyW, 0.36, 0.2, stone, true)
	Dress.box(F, "ParapetB", bodyMid, TOP + 0.18, -b.D + 0.1, bodyW, 0.36, 0.2, stone, true)
	Dress.box(F, "ParapetL", -h + 0.1, TOP + 0.18, -b.D / 2, 0.2, 0.36, b.D - 0.4, stone, true)
	Dress.box(F, "ParapetR", 3.0, TOP + 0.18, -b.D / 2, 0.2, 0.36, b.D - 0.4, stone, true)
	Dress.plate(F, -4.25, "23-8")
end

-- =============================================================================
-- 10) 강남7길 31 나현식당 · 국빈: 적벽돌 3층 + 짙은 녹색 목재 1층·창틀 + 노란 '나현식당'·틸 어닝·화분열
-- 근거: g7e_s3 (4-KW5k9N:331 + zNf5QuHG:91)
-- =============================================================================
Gangnam7East["강남7길 31"] = function(model: Model)
	local b, hasInt = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 9.8
	local brick: Dress.Look = { color = rgb(156, 88, 68), family = "brick_red" }
	local greenWood: Dress.Look = { color = rgb(44, 62, 50), material = WOOD }
	local greenTrim = rgb(40, 58, 48)

	if hasInt then
		prepareInterior(model, b, b.doorU or -2.6, brick)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, greenWood)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)

	-- 서측면 F(w=12.0): 좌측 나현식당(노란 간판 + 틸 어닝 + 목재 계단 + 화분 5개 + 콘) + 우측 局彬 국빈(흰 간판 + 블라인드)
	shopGlass(F, -5.4, -0.4, 0.08, 2.25, 3, greenTrim, rgb(52, 48, 44), false, 0.08)
	Dress.awning(F, -2.9, 2.55, 5.3, 0.72, 0.26, rgb(24, 134, 168))
	Dress.sign(F, -2.9, 3.12, 0.18, 5.3, 0.76, rgb(238, 232, 166), {
		{
			text = "<b>나현식당</b>",
			color = rgb(42, 86, 52),
			x = 0.36,
			sx = 0.56,
			sy = 0.80,
			thick = 0.028,
		},
		{ text = "보리밥\n닭개장", color = INK, x = 0.8, sx = 0.28, sy = 0.74 },
	})
	Dress.box(
		F,
		"WoodStep31",
		-2.9,
		0.08,
		0.34,
		5.1,
		0.16,
		0.52,
		{ color = rgb(118, 68, 42), material = WOOD },
		true
	)
	for _, pu in { -4.8, -3.4, -2.0, -0.8 } do
		addPot(F, pu, 0.16, 0.42, rgb(146, 82, 58), 0.26, 0.42, "pot_plant")
	end
	addCone(F, -4.3, 0.78)
	shopGlass(F, 0.3, 5.3, 0.22, 2.35, 2, greenTrim, rgb(186, 168, 132), false, 0.08)
	Dress.box(
		F,
		"Blind31",
		2.8,
		1.32,
		0.10,
		4.8,
		1.85,
		0.015,
		{ color = rgb(214, 202, 168), material = SMOOTH }
	)
	Dress.sign(F, 2.8, 2.92, 0.18, 2.2, 0.48, WHITE, {
		{ text = "<b>局彬  국빈</b>", color = INK, sx = 0.90, sy = 0.74, thick = 0.02 },
	})
	for _, lv in { 5.4, 8.2 } do
		for _, wu in { -3.8, -0.6, 2.6, 4.9 } do
			Dress.window(F, wu, lv, if wu == 4.9 then 1.05 else 2.0, 1.45, {
				frame = greenTrim,
				glass = GLASS_BLUE,
				cols = if wu == 4.9 then 1 else 2,
			})
		end
	end
	Dress.plate(F, 5.55, "31")

	-- 남측면 R(w=14.7, g7e_s3 TL): 적벽돌 상층 + 녹색 목재 1층 + 갈색 처마 + 좌측 파란 어닝
	Dress.awning(R, -1.2, 2.45, 5.6, 0.82, 0.28, rgb(76, 54, 44))
	Dress.awning(R, -5.2, 2.45, 2.4, 0.72, 0.26, rgb(34, 86, 168))
	for _, lv in { 5.4, 8.2 } do
		for _, wu in { -4.6, -1.2, 2.8 } do
			Dress.window(R, wu, lv, 1.65, 1.25, { frame = greenTrim, glass = GLASS_BLUE })
		end
	end
	sideWins({ L, B }, { 5.4, 8.2 }, greenTrim, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.35, brick, greenTrim)
end

-- =============================================================================
-- 11) 강남7길 26 Honey Bear · 더 온 찜질 · 로사 헤어비스: 둥근 크림 곰 간판 + 노란 목재 점포틀 + 우측 마당·배수구(doorAt=4.55)
-- 근거: AUDIT.md L176 + PAIRS2/26 (06h_eOId:83) + g7e_s5 (4-KW5k9N:197)
-- =============================================================================
Gangnam7East["강남7길 26"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 4.55 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 4.55
	local stone: Dress.Look = { color = rgb(182, 180, 174), family = "granite_panel" }
	local whiteBox: Dress.Look = { color = rgb(242, 242, 240), family = "painted_concrete" }
	local yellow = rgb(232, 176, 36)
	local yelWood: Dress.Look = { color = yellow, material = WOOD }

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "West1F", -h, 1.7, 0, 3.4, 0.16, stone, {
		{ u0 = -5.45, u1 = 1.2, v0 = 0.08, v1 = 2.55 },
	})
	Dress.wall(F, "HoneyBox", 1.7, h, 0, 3.55, 0.2, whiteBox, {
		{ u0 = 2.0, u1 = door - 0.95, v0 = 0.1, v1 = 2.38 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.38 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- Honey Bear: 노란 목재 창·출입문틀(door=4.55 개방!) + 원형 크림 곰 간판(PartType.Cylinder, &amp; 이스케이프!) + 우측 배수구 마당
	shopGlass(F, 2.0, door - 0.95, 0.1, 2.38, 1, yellow, rgb(54, 48, 42), hasInt, 0.08)
	Dress.box(F, "HoneyDoorL", door - 0.95, 1.20, 0.16, 0.08, 2.38, 0.10, yelWood)
	Dress.box(F, "HoneyDoorR", door + 0.95, 1.20, 0.16, 0.08, 2.38, 0.10, yelWood)
	Dress.box(F, "HoneyDoorT", door, 2.38, 0.16, 1.98, 0.08, 0.10, yelWood)
	Dress.box(F, "HoneyBench", 2.8, 0.22, 0.36, 1.45, 0.4, 0.35, yelWood, true)
	roundWallSign(
		F,
		"HoneyBearRoundSign",
		3.85,
		2.98,
		0.24,
		0.92,
		rgb(176, 46, 42),
		rgb(246, 236, 206),
		{
			{
				text = "<b>Honey Bear</b>",
				color = rgb(98, 54, 34),
				y = 0.36,
				sx = 0.90,
				sy = 0.38,
				thick = 0.02,
			},
			{
				text = "Desserts &amp; Baking",
				color = rgb(124, 76, 46),
				y = 0.72,
				sx = 0.88,
				sy = 0.22,
			},
		},
		true
	)
	-- 우측(+u) 콘크리트 진입 마당 + 철제 배수구 맨홀(AUDIT.md L176: yard to the right with a drain!)
	Dress.box(F, "RightDriveYard", h + 1.45, 0.01, -b.D * 0.35, 2.8, 0.08, b.D * 0.85, {
		color = rgb(156, 154, 148),
		material = CONCRETE,
	}, true)
	Dress.box(F, "YardDrainGrate", h + 1.35, 0.058, 0.35, 0.76, 0.02, 0.52, {
		color = rgb(78, 66, 62),
		material = METAL,
	})
	shopGlass(F, -5.45, 1.2, 0.08, 2.55, 3, rgb(128, 128, 124), rgb(64, 72, 74), hasInt, 0.06)
	Dress.box(F, "CornerBayF", -3.4, 6.75, 0.12, 6.0, 5.4, 0.08, {
		color = rgb(72, 128, 146),
		reflect = 0.28,
	})
	Dress.sign(F, -3.4, 5.8, 0.2, 4.6, 0.66, nil, {
		{ text = "<b>로사 헤어비스</b>", color = WHITE, sx = 0.92, sy = 0.78, thick = 0.024 },
	})
	Dress.window(F, 3.2, 5.4, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 3.2, 8.6, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })

	-- 북측면 L(w=13.8, g7e_s5 BR 실측): 로사 헤어비스 + 더 온 찜질(온도계 기하 마크 + 원형 3종 배지 + 실외기) + 코너 유리
	Dress.box(L, "RosaEntry", -4.8, 1.25, 0.14, 2.2, 2.4, 0.05, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	Dress.sign(L, -4.8, 2.95, 0.22, 2.6, 0.66, rgb(218, 206, 214), {
		{
			text = "<b>로사 헤어비스</b>",
			color = rgb(44, 40, 48),
			y = 0.42,
			sx = 0.92,
			sy = 0.56,
			thick = 0.022,
		},
		{ text = "ROSA HAIR BIS", color = rgb(92, 84, 96), y = 0.80, sx = 0.84, sy = 0.24 },
	})
	shopGlass(L, -2.7, 2.2, 0.12, 2.5, 3, rgb(138, 142, 144), rgb(92, 108, 104), false, 0.14)
	Dress.sign(L, -0.25, 3.12, 0.22, 5.1, 0.96, rgb(92, 138, 118), {
		{
			text = "<b>더 온 찜질</b>",
			color = WHITE,
			y = 0.42,
			sx = 0.84,
			sy = 0.62,
			thick = 0.028,
		},
		{
			text = "더 따뜻하게, 더 건강하게, 더 나답게",
			color = rgb(230, 242, 236),
			y = 0.80,
			sx = 0.88,
			sy = 0.20,
		},
	})
	for _, bspec in
		{
			{ -1.9, rgb(198, 52, 46), "체온" },
			{ -0.45, rgb(44, 98, 176), "영양" },
			{ 0.95, rgb(52, 144, 72), "수분" },
		}
	do
		roundWallSign(
			L,
			"OnBadge",
			bspec[1] :: number,
			1.15,
			0.18,
			0.48,
			bspec[2] :: Color3,
			WHITE,
			{
				{
					text = "<b>" .. (bspec[3] :: string) .. "</b>",
					color = bspec[2] :: Color3,
					sy = 0.64,
				},
			},
			false
		)
	end
	addAC(L, -1.75, 0.0, 0.36)
	shopGlass(L, 2.5, 6.4, 0.12, 2.5, 2, rgb(128, 128, 124), rgb(64, 72, 74), false, 0.14)
	Dress.box(L, "CornerBayL", 4.6, 6.75, 0.12, 4.6, 5.4, 0.08, {
		color = rgb(72, 128, 146),
		reflect = 0.28,
	})
	Dress.plate(L, -3.2, "26")
	sideWins({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, rgb(92, 94, 98))
end

-- =============================================================================
-- 12) 강남7길 33: 동측 도로 정면(facing=V(1,0,0) FIX!) — 긴 콘크리트·벽돌 대문 캐노피 + 원형 고리 손잡이 양개·쪽 붉은 철문 + 옹벽 + 갈색 벽돌 주택
-- 근거: AUDIT.md L177 + PAIRS2/33 (QfLrgRpX:290) + g7e_s6 (f3zOIf5X:265)
-- =============================================================================
Gangnam7East["강남7길 33"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.05
	local brick: Dress.Look = { color = rgb(128, 72, 56), family = "brick_red" }
	local trimW: Dress.Look = { color = rgb(236, 234, 230), family = "painted_concrete" }
	local redGate: Dress.Look = { color = rgb(118, 28, 30), material = METAL }
	local silver: Dress.Look = { color = rgb(196, 200, 204), material = METAL }
	local retainCol: Dress.Look = { color = rgb(156, 154, 148), material = CONCRETE }

	-- 갈색 적벽돌 1층 본체 + 흰 처마 띠 + 어두운 지붕 갓 + 현관문·창
	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, brick)
	for _, f in { F, L } do
		Dress.box(f, "WhiteCornice", 0, 3.15, 0.12, f.width + 0.16, 0.34, 0.28, trimW)
	end
	Dress.box(F, "RoofTrim", 0, TOP + 0.12, 0.04, b.W + 0.24, 0.24, 0.28, {
		color = rgb(48, 50, 54),
		material = METAL,
	})
	Dress.box(F, "PorchDoor", 1.1, 1.35, 0.08, 1.15, 2.2, 0.06, {
		color = rgb(118, 72, 42),
		material = WOOD,
	})
	Dress.window(F, -1.6, 1.85, 2.2, 1.35, { frame = WHITE, glass = GLASS_DARK, cols = 2 })

	-- AUDIT.md L177 & PAIRS2/33 실측: 도로변(gw=0.34, 대각 도로 +0.10m+ 안전 이격!) 긴 콘크리트·벽돌 대문 캐노피 + 양개 붉은 철문(은색 원형 고리 손잡이!) + 쪽문 + 콘크리트 옹벽!
	local gw = 0.34
	Dress.box(F, "GateCanopyBeam", -1.45, 2.48, gw, 5.95, 0.34, 0.48, trimW, true)
	Dress.box(F, "GateCanopyBrick", -1.45, 2.68, gw, 5.88, 0.18, 0.44, brick)
	-- 벽돌 기둥 3개(좌, 중, 우) + 양개 붉은 대문 + 우측 붉은 쪽문
	for _, pu in { -4.18, -0.35, 1.25 } do
		Dress.box(F, "GatePillarBase", pu, 0.16, gw, 0.48, 0.32, 0.38, trimW, true)
		Dress.box(F, "GatePillar", pu, 1.32, gw, 0.44, 2.04, 0.36, brick, true)
	end
	Dress.box(F, "RedDoubleGate", -2.26, 1.15, gw, 3.32, 2.24, 0.08, redGate, true)
	Dress.box(F, "GateMidSeam", -2.26, 1.15, gw + 0.045, 0.04, 2.22, 0.02, { color = INK })
	Dress.box(F, "RedSideGate", 0.45, 1.12, gw, 1.10, 2.18, 0.08, redGate, true)
	-- 원형 은색 고리 손잡이 3개(양개문 2 + 쪽문 1, PartType.Cylinder Size.X = 두께!)
	for _, hu in { -2.56, -1.96, 0.72 } do
		local ring = Dress.box(F, "GateRingHandle", hu, 1.16, gw + 0.06, 0.03, 0.20, 0.20, silver)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = F.cf
			* CFrame.new(V(hu, 1.16, gw + 0.06) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
	end
	-- 우측(북쪽) 얼룩진 콘크리트 옹벽(GatePillar +1.47 에 0mm 밀착!) + 33 번호판(기둥 정면 w=gw+0.24)
	Dress.box(F, "RetainingWall33", 2.96, 0.88, gw, 2.98, 1.76, 0.26, retainCol, true)
	Dress.box(F, "RetainingCap33", 2.96, 1.80, gw, 3.04, 0.08, 0.32, trimW)
	Dress.sign(F, 1.25, 1.88, gw + 0.24, 0.32, 0.32, rgb(28, 58, 104), {
		{ text = "33", color = WHITE, sy = 0.74 },
	}, { lit = false })
	sideWins({ L, R, B }, { 1.7 }, WHITE, GLASS_DARK)
	Dress.parapet(b, TOP, 0.26, brick, rgb(52, 54, 58))
end

-- =============================================================================
-- 13) 강남7길 37 VENETIAN 베네치아: 체크 화강석 필로티·적갈색 벽돌 바닥 + 세로 골 코너 기둥 + 'VENETIAN 베네치아'
-- 근거: g7e_s3 (lXCNdgVF:288 + ZD4Iuwcg:253)
-- =============================================================================
Gangnam7East["강남7길 37"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(138, 144, 152), family = "slate_stone" }
	local dark: Dress.Look = { color = rgb(52, 54, 58), family = "slate_stone" }
	local tan: Dress.Look = { color = rgb(174, 148, 122), family = "granite_panel" }

	pilotiBase(b, dark, dark, -1, 2.5, rgb(124, 88, 78))
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 적갈색 블록 주차 앞마당 + 흰 주차선(g7e_s3 BR 실측, 대각 도로 +0.28m+ 이격!)
	Dress.box(F, "BrickYard37", 0, 0.01, 0.78, b.W - 0.2, 0.08, 1.50, {
		color = rgb(118, 84, 74),
		family = "paving_block",
	})
	for _, lu in { -2.2, 0.6, 3.4 } do
		Dress.box(F, "YardBayLine37", lu, 0.055, 0.78, 0.09, 0.01, 1.42, { color = WHITE })
	end
	-- 1층 흑/베이지 교차 파시아 띠 + 'VENETIAN 베네치아' + 좌·우 세로 홈 코너 필라스터 + 노란 가스관 보호대
	Dress.box(F, "PilotiBand", 0, 3.05, 0.1, b.W + 0.08, 0.72, 0.22, dark)
	for i = 0, 3 do
		Dress.box(F, "TanCheck", -3.9 + i * 2.6, 3.05, 0.22, 1.2, 0.56, 0.04, tan)
	end
	Dress.sign(F, -1.6, 3.74, 0.18, 4.4, 0.62, nil, {
		{
			text = "<b>VENETIAN</b>  베네치아",
			color = rgb(36, 38, 44),
			sx = 0.94,
			sy = 0.78,
			stroke = WHITE,
			thick = 0.025,
		},
	}, { lit = false })
	for _, pu in { -h + 0.45, h - 0.45 } do
		Dress.box(F, "CornerPilaster", pu, 7.0, 0.14, 0.85, 7.1, 0.26, dark)
	end
	Dress.box(
		F,
		"GasGuard37",
		-h + 0.22,
		0.78,
		0.24,
		0.16,
		1.45,
		0.16,
		{ color = rgb(228, 188, 36), material = METAL }
	)
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -1.6, lv, 2.3, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 2.1, lv, 2.3, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, INK)
	Dress.plate(F, -4.8, "37")
end

-- =============================================================================
-- 14) 강남7길 36 LIME 라임: 암회색 타일·파란 미러 띠창 + 좌측 노란 'LIME 라임' 현관탑 + 오목 주차 베이·흰 선·자갈 공터
-- 근거: AUDIT.md L177 + PAIRS2/36 (QfLrgRpX:110) + g7e_s6 (f3zOIf5X:138)
-- =============================================================================
Gangnam7East["강남7길 36"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local darkTile: Dress.Look = { color = rgb(104, 108, 114), family = "slate_stone" }
	local midStone: Dress.Look = { color = rgb(156, 158, 162), family = "granite_panel" }
	local yellowLime: Dress.Look = { color = rgb(232, 206, 42), family = "metal_panel" }
	local roofRed: Dress.Look = { color = rgb(138, 42, 46), material = METAL }

	pilotiBase(b, darkTile, darkTile, -1, 2.65, rgb(172, 176, 180))
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, darkTile)

	-- 좌측(-u) 돌출 현관탑 + 노란 'LIME 라임' 간판 + 기하 라임 원판 + 청색 계단창(g7e_s6 TR 실측!)
	local towU = -h + 1.45
	Dress.box(F, "LimeTowerFrame", towU, TOP * 0.5, 0.14, 2.75, TOP, 0.28, darkTile)
	Dress.box(F, "LimeTowerInset", towU, 5.2, 0.24, 2.15, 2.4, 0.12, midStone)
	Dress.window(
		F,
		towU,
		5.2,
		1.35,
		1.25,
		{ frame = INK, glass = rgb(44, 114, 178), cols = 1, w = 0.30 }
	)
	Dress.box(
		F,
		"LimeDoorGlass",
		towU,
		1.22,
		0.26,
		1.95,
		2.38,
		0.05,
		{ color = GLASS_DARK, reflect = 0.22 }
	)
	Dress.sign(F, towU, 2.94, 0.32, 2.35, 1.05, yellowLime.color, {
		{ text = "<b>LIME</b>", color = INK, y = 0.68, sx = 0.72, sy = 0.38, thick = 0.025 },
		{ text = "라임", color = INK, x = 0.86, y = 0.86, sx = 0.24, sy = 0.16 },
	}, { lit = true })
	-- 상부 기하 라임 슬라이스 원판(PartType.Cylinder Size.X = 두께)
	local limeSlice = Dress.box(F, "LimeSliceDisc", towU, 3.16, 0.38, 0.02, 0.42, 0.42, {
		color = rgb(134, 198, 72),
		material = SMOOTH,
	})
	limeSlice.Shape = Enum.PartType.Cylinder
	limeSlice.CFrame = F.cf
		* CFrame.new(V(towU, 3.16, 0.38) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	Dress.window(
		L,
		L.width * 0.5 - 0.65,
		6.2,
		0.95,
		5.6,
		{ frame = INK, glass = rgb(44, 126, 196), cols = 1, rows = 4 }
	)

	-- 우측 2층 파란 미러 띠창(AUDIT.md L177: blue mirror band!) + 3층 노란 띠/박스 + 오목 주차 베이·흰 선·자갈 공터
	Dress.window(F, 1.65, 5.3, 4.9, 1.35, { frame = INK, glass = rgb(42, 134, 212), cols = 2 })
	Dress.box(F, "YellowBand3F", 1.65, 6.95, 0.14, 5.4, 0.36, 0.22, yellowLime)
	Dress.box(F, "YellowBoxR", 1.65, 8.75, 0.16, 5.4, 2.45, 0.26, yellowLime)
	Dress.window(F, 1.65, 8.75, 2.2, 1.3, { frame = WHITE, glass = GLASS_BLUE, cols = 2, w = 0.30 })
	-- 우측 오목 콘크리트 주차 베이 + 흰 주차선 + 황흑 가드 + 자갈 공터 마진(PAIRS2/36 실측, 도로 +0.8m 이격!)
	Dress.box(F, "SunkenBayPad", h + 1.15, 0.01, -b.D * 0.25, 2.25, 0.08, b.D * 0.85, {
		color = rgb(172, 176, 180),
		family = "painted_concrete",
	}, true)
	Dress.box(
		F,
		"SunkenBayLineL",
		h + 0.12,
		0.055,
		-b.D * 0.25,
		0.09,
		0.01,
		b.D * 0.80,
		{ color = WHITE }
	)
	Dress.box(
		F,
		"SunkenBayLineR",
		h + 2.18,
		0.055,
		-b.D * 0.25,
		0.09,
		0.01,
		b.D * 0.80,
		{ color = WHITE }
	)
	Dress.box(
		F,
		"SunkenBayCurb",
		h + 2.34,
		0.26,
		-b.D * 0.25,
		0.20,
		0.52,
		b.D * 0.85,
		{ color = rgb(138, 140, 142), material = CONCRETE },
		true
	)
	Dress.box(
		F,
		"CurbGuardYel",
		h + 2.34,
		0.28,
		1.55,
		0.24,
		0.44,
		0.18,
		{ color = rgb(232, 188, 34) }
	)
	Dress.box(F, "GravelLotRight", h + 4.45, 0.005, -b.D * 0.25, 3.85, 0.07, b.D * 0.85, {
		color = rgb(162, 152, 134),
		material = Enum.Material.Pebble,
	})
	Dress.box(F, "RoofRedFrame", 0, TOP + 0.55, 0.1, b.W + 0.16, 0.24, 0.36, roofRed)
	for _, pu in { -h + 0.2, h - 0.2 } do
		Dress.box(F, "RoofRedPost", pu, TOP + 0.28, 0.1, 0.22, 0.56, 0.26, roofRed)
	end
	sideWins({ L, B }, { 5.3, 8.6 }, WHITE, GLASS_BLUE)
	sideWins({ R }, { 5.3, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.35, darkTile, rgb(138, 42, 46))
	Dress.plate(F, -h + 0.28, "36")
end

-- =============================================================================
-- 15) 강남7길 38 고마담 치킨강정: 회색 마름모 체크 벽돌 상층 + 적·흑 붓글씨 흰 간판 + X자 목재 데크 난간 + 붉은 집기(doorAt=2.4)
-- 근거: AUDIT.md L178 + PAIRS2/38 (lXCNdgVF:109) + g7e_s6 (f3zOIf5X:80)
-- =============================================================================
Gangnam7East["강남7길 38"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 2.4 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local door = b.doorU or 2.4
	local diamondBrick: Dress.Look = { color = rgb(118, 122, 128), family = "tile_small" }
	local lightStone: Dress.Look = { color = rgb(174, 176, 178), family = "granite_panel" }
	local deckWood: Dress.Look = { color = rgb(86, 54, 38), material = WOOD }
	local maroon = rgb(132, 34, 42)

	if hasInt then
		prepareInterior(model, b, door, lightStone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, lightStone)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, diamondBrick)
	-- AUDIT.md L178: 2층 회색 마름모 체크 벽돌 텍스처 강조(1파트 용접!)
	local patPieces: { BasePart } = {}
	for row = 0, 4 do
		local py = 4.05 + row * 0.72
		for col = -4, 4 do
			local px = col * 1.05 + (row % 2) * 0.52
			local inWinL = px > -3.6 and px < -1.5 and py > 4.6 and py < 6.2
			local inWinR = px > -0.5 and px < 2.0 and py > 4.6 and py < 6.2
			if not inWinL and not inWinR and math.abs(px) < h - 0.35 then
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = V(0.38, 0.38, 0.016) * SPM
				p.CFrame = CFrame.new(V(px, py, 0.012) * SPM) * CFrame.Angles(0, 0, math.pi / 4)
				p.Parent = F.parent
				table.insert(patPieces, p)
			end
		end
	end
	if #patPieces >= 2 then
		local pm, pc = Dress.weld(
			patPieces,
			"DiamondBrickPattern",
			{ color = rgb(72, 76, 82), material = CONCRETE }
		)
		pm.CanCollide = false
		pm.CastShadow = false
		pm.CFrame = F.cf * pc
		pm.Parent = F.parent
	end

	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.16, lightStone, {
		{ u0 = -4.6, u1 = door - 0.95, v0 = 0.1, v1 = 2.42 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.42 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, lightStone)
	end

	-- 1층 고마담 치킨강정: 흰 간판(적·흑 붓글씨, 전화번호 제외) + 자주 어닝 + X자 목재 데크 난간 + 붉은 집기·의자·콘(door=2.4 개방!)
	shopGlass(F, -4.6, door - 0.95, 0.1, 2.42, 3, INK, rgb(48, 38, 38), hasInt, 0.06)
	Dress.awning(F, -0.7, 2.68, 8.1, 0.78, 0.26, maroon)
	Dress.sign(F, -0.7, 3.24, 0.24, 8.1, 0.92, WHITE, {
		{ text = "고추·마늘 담은 치킨", color = rgb(118, 42, 46), y = 0.20, sy = 0.22 },
		{
			text = '<i><b><font color="#C4242E">고마담</font> 치킨강정</b></i>',
			color = rgb(32, 38, 54),
			y = 0.64,
			sx = 0.90,
			sy = 0.72,
			thick = 0.03,
		},
	})
	Dress.blade(F, -4.95, 4.9, 0.48, 2.3, WHITE, {
		{
			text = "<b>고마담\n치킨\n강정</b>",
			color = rgb(38, 40, 52),
			sy = 0.80,
			thick = 0.022,
		},
	})
	Dress.box(F, "WoodDeck", -1.78, 0.07, 0.52, 5.85, 0.14, 0.92, deckWood, true)
	weldedXDeckRail(F, "DeckRailX", -1.78, 0.14, 0.96, 5.78, 0.72, 5, rgb(86, 54, 38), true)
	-- 데크 위 붉은 메뉴 스탠드·스툴 + 앞쪽 주황 콘·녹색 상자(PAIRS2/38 실측, 무문구 판 0건, door=2.4 [1.45..3.35] 완전 비간섭!)
	Dress.sign(F, -2.15, 0.62, 0.42, 0.82, 0.92, rgb(196, 44, 48), {
		{ text = "<b>고마담 치킨</b>", color = WHITE, y = 0.28, sx = 0.92, sy = 0.36 },
		{
			text = "옛날통닭\n치킨강정",
			color = rgb(252, 232, 168),
			y = 0.72,
			sx = 0.88,
			sy = 0.46,
		},
	}, { lit = false })
	for _, su in { -1.35, -0.72, -0.10, 0.52 } do
		Dress.box(
			F,
			"RedStool",
			su,
			0.34,
			0.46,
			0.34,
			0.40,
			0.34,
			{ color = rgb(198, 42, 46), material = SMOOTH }
		)
	end
	Dress.box(F, "GreenCrate38", -2.25, 0.18, 1.24, 0.44, 0.36, 0.36, { color = rgb(44, 118, 72) })
	addCone(F, -0.85, 1.26)
	Dress.box(
		F,
		"GreenMat38",
		door,
		0.02,
		0.56,
		1.35,
		0.025,
		0.64,
		{ color = rgb(52, 128, 66), material = Enum.Material.Fabric }
	)

	-- 우측 주택 현관 + 3단 화강석 계단 + 2층 흰 틀 창
	Dress.box(F, "HouseDoor", 4.25, 1.38, 0.18, 1.1, 2.24, 0.05, {
		color = rgb(44, 34, 32),
		material = WOOD,
	})
	for si = 1, 3 do
		Dress.box(
			F,
			"HouseStep" .. tostring(si),
			4.25,
			0.07 * (4 - si),
			0.18 + si * 0.22,
			1.28,
			0.14 * (4 - si),
			0.24,
			{
				color = rgb(156, 158, 160),
				family = "granite_panel",
			},
			true
		)
	end
	Dress.window(F, -2.55, 5.4, 1.75, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 0.75, 5.4, 2.35, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	sideWins({ L, R, B }, { 5.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, diamondBrick, INK)
	Dress.plate(F, 4.85, "38")
end

-- =============================================================================
-- 16) 강남7길 40: 주황 U프레임(패널 줄눈!) + 짙은 회색 창 + 주황 간판 + 연두황 주차 바닥 + 우측 대형 스텐 연도 파이프 2줄
-- 근거: AUDIT.md L178 + PAIRS2/40 (ZD4Iuwcg:109) + g7e_s6 (lXCNdgVF:77)
-- =============================================================================
Gangnam7East["강남7길 40"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local orangeAcc: Dress.Look = { color = rgb(224, 84, 44), family = "metal_panel" }
	local darkGrayWin = rgb(44, 48, 54)
	local parkYelGreen = rgb(192, 186, 98)

	pilotiBase(b, stone, stone, -1, 2.7, parkYelGreen)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 연두황 주차장 앞마당 + 흰 주차선 + 검노 휠스토퍼(AUDIT.md L178 & PAIRS2/40 실측, front_to_road=+2.90m -> w<=2.0m 안전!)
	Dress.box(F, "ParkApron40", 1.2, 0.01, 0.98, 6.1, 0.08, 1.92, {
		color = parkYelGreen,
		family = "painted_concrete",
	}, true)
	for _, lu in { -1.65, 1.25, 4.15 } do
		Dress.box(F, "ParkLine40", lu, 0.055, 0.98, 0.09, 0.01, 1.84, { color = WHITE })
	end
	Dress.box(F, "WheelStop40", 0.1, 0.09, -1.8, 1.35, 0.10, 0.14, { color = rgb(228, 188, 36) })

	-- 좌측 계단실 주황 간판(상표 로고·브랜드명 제외) + 우측 2~3층 주황 U프레임(패널 줄눈 1파트 용접!)
	Dress.box(F, "LobbyCanopy", -3.05, 2.9, 0.18, 2.55, 0.92, 0.28, orangeAcc)
	Dress.sign(F, -3.05, 2.9, 0.34, 2.1, 0.56, nil, {
		{ text = "<b>40 빌라</b>", color = WHITE, sx = 0.88, sy = 0.78, thick = 0.026 },
	}, { lit = false })
	Dress.box(F, "OrangeBot", 1.4, 3.55, 0.16, 5.8, 0.48, 0.26, orangeAcc)
	Dress.box(F, "OrangeL", -1.35, 7.1, 0.16, 0.48, 7.1, 0.26, orangeAcc)
	Dress.box(F, "OrangeR", 4.15, 7.1, 0.16, 0.48, 7.1, 0.26, orangeAcc)
	-- 주황 프레임 패널 줄눈(AUDIT.md L178: orange frame with panel joints!)
	local jPieces: { BasePart } = {}
	for _, ju in { -1.35, 4.15 } do
		for jv = 4.2, 9.8, 1.12 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.50, 0.024, 0.02) * SPM
			p.Position = V(ju, jv, 0.296) * SPM
			p.Parent = F.parent
			table.insert(jPieces, p)
		end
	end
	for _, bx in { -0.4, 0.8, 2.0, 3.2 } do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(0.024, 0.50, 0.02) * SPM
		p.Position = V(bx, 3.55, 0.296) * SPM
		p.Parent = F.parent
		table.insert(jPieces, p)
	end
	local jMesh, jCenter =
		Dress.weld(jPieces, "OrangePanelJoints", { color = rgb(92, 34, 18), material = METAL })
	jMesh.CanCollide = false
	jMesh.CastShadow = false
	jMesh.CFrame = F.cf * jCenter
	jMesh.Parent = F.parent

	-- 짙은 회색 프레임 창문 + 우측 골목 대형 스테인리스 연도 파이프 2줄(AUDIT.md L178: large flue pipes!) + 실외기
	for _, lv in { 5.4, 8.6 } do
		Dress.window(
			F,
			-3.05,
			lv,
			1.35,
			1.15,
			{ frame = darkGrayWin, glass = GLASS_DARK, cols = 1 }
		)
		Dress.window(F, 0.25, lv, 1.45, 1.35, { frame = darkGrayWin, glass = GLASS_DARK, cols = 1 })
		Dress.window(F, 2.6, lv, 1.35, 0.92, { frame = darkGrayWin, glass = GLASS_DARK, cols = 1 })
	end
	local steelPipe: Dress.Look = { color = rgb(206, 210, 216), material = METAL, reflect = 0.04 }
	for _, fu in { h + 0.36, h + 0.82 } do
		local flue = Dress.box(F, "LargeFluePipe", fu, 6.2, -1.85, 8.6, 0.30, 0.30, steelPipe)
		flue.Shape = Enum.PartType.Cylinder
		flue.CFrame = F.cf * CFrame.new(V(fu, 6.2, -1.85) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	end
	addAC(F, h + 0.58, 0.02, -0.35)
	sideWins({ L, R, B }, { 5.4, 8.6 }, darkGrayWin, GLASS_DARK)
	Dress.parapet(b, TOP, 0.36, stone, rgb(224, 84, 44))
	Dress.plate(F, -4.15, "40")
end

-- =============================================================================
-- 17) 강남7길 42 BALLY 발리: 좌측 'BALLY 발리' 현관 로비 + 연두황 필로티 바닥·흰 선 + 2~3층 청색 유리 커튼월·백색 석재 틀
-- 근거: g7e_s4 (Mmjmq9on:101 + o5m1UDcG:140)
-- =============================================================================
Gangnam7East["강남7길 42"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(214, 216, 220), family = "granite_panel" }
	local lobbyGray: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local blueGlass: Dress.Look = { color = rgb(48, 128, 196), reflect = 0.30 }
	local mullion: Dress.Look = { color = rgb(34, 42, 54), material = METAL }
	local parkYelGreen = rgb(192, 186, 98)

	pilotiBase(b, lobbyGray, lobbyGray, -1, 2.65, parkYelGreen)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 연두황 주차 앞마당 + 흰 주차선(g7e_s4 TL/TR 실측, front_to_road=+3.34m -> w<=2.0m 안전!)
	Dress.box(F, "ParkApron42", 1.15, 0.01, 1.0, 6.1, 0.08, 1.96, {
		color = parkYelGreen,
		family = "painted_concrete",
	}, true)
	for _, lu in { -1.65, 1.25, 4.15 } do
		Dress.box(F, "ParkLine42", lu, 0.055, 1.0, 0.09, 0.01, 1.88, { color = WHITE })
	end
	-- 좌측 회색 석재 'BALLY 발리' 현관 로비 + 청색 계단창(g7e_s4 TR 실측!)
	local lobU = -h + 1.32
	Dress.box(F, "BallyFrame", lobU, TOP * 0.5, 0.10, 2.65, TOP, 0.20, lobbyGray)
	Dress.box(
		F,
		"BallyDoor",
		lobU,
		1.22,
		0.22,
		1.95,
		2.38,
		0.04,
		{ color = GLASS_DARK, reflect = 0.22 }
	)
	Dress.sign(F, lobU, 2.94, 0.26, 2.25, 0.92, rgb(188, 190, 194), {
		{
			text = "<b>BALLY</b>",
			color = rgb(52, 46, 42),
			y = 0.54,
			sx = 0.84,
			sy = 0.56,
			thick = 0.025,
		},
		{ text = "발리", color = rgb(72, 66, 62), x = 0.86, y = 0.84, sx = 0.24, sy = 0.18 },
	}, { lit = false })
	Dress.window(
		F,
		lobU,
		6.8,
		1.65,
		5.8,
		{ frame = INK, glass = rgb(48, 128, 196), cols = 2, rows = 4, w = 0.20 }
	)

	-- 우측 2~3층 전면 청색 유리 커튼월 + 용접 멀리언(1파트) + 백색 외곽 틀
	local cwW = b.W - 3.1
	local cwMid = 1.25
	Dress.box(F, "CurtainGlass", cwMid, 7.0, 0.08, cwW, 6.7, 0.05, blueGlass)
	local mPieces: { BasePart } = {}
	for i = 0, 3 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(0.06, 6.75, 0.06) * SPM
		p.Position = V(-cwW * 0.5 + cwW * i / 3, 0, 0) * SPM
		p.Parent = F.parent
		table.insert(mPieces, p)
	end
	for j = 0, 4 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(cwW, 0.06, 0.06) * SPM
		p.Position = V(0, -3.35 + j * 1.675, 0) * SPM
		p.Parent = F.parent
		table.insert(mPieces, p)
	end
	local cGrid, cCenter = Dress.weld(mPieces, "CurtainGrid42", mullion)
	cGrid.CanCollide = false
	cGrid.CFrame = F.cf * CFrame.new(V(cwMid, 7.0, 0.12) * SPM) * cCenter
	cGrid.Parent = F.parent
	Dress.box(F, "FrameBot", cwMid, 3.52, 0.14, cwW + 0.24, 0.34, 0.24, stone)
	sideWins({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, stone, rgb(76, 80, 86))
	Dress.plate(F, -h + 0.28, "42")
end

return Gangnam7East
