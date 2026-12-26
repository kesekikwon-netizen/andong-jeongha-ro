--!strict
-- 강남10길 전 14동 (3·6·8·10·12·16·18·19-2·19-4·19-6·19-10·19-12·19-16·30번지, BACKLOG B7 Batch 7).
-- 근거: 네이버 거리뷰 (2026-12-27 열람)
--   BgtFirKXDE·8m3t5rmOXU·MuZ9GA9Akt·Hf5S0xzEKM·UPncLXyuHs·bI90gj2PVj·fVeymkLwy0·3TTuBb6NKY·
--   NGQkakviV6·aJTu22up66·JukwE9rc-Z·YAf0uF2Ib4·5bNBb8zO_i·_Wmdu5uOOJ·m3gCqofJWQ·DSeAYIdPqF·
--   EkT_ZKUmf5·0CCCZkW-5W·4qNTgg-m0W·8SLLzf-MQa·oEEe3m2me6·Hd70A3Mk3n·03Dm5tdi64.
-- RoadviewShops/BuildingPlacement 의 quarterTurn·facing·noSign 적용 후 실측 정면 방향에 맞춰 배치한다.
-- 전화번호·인물·차량번호·상표 도안은 옮기지 않으며, 비실내 주택 파트는 RoomShell 오작동 방지를 위해 "Body" 이름을 쓰지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local GLASS_BLUE = rgb(62, 114, 152)
local GLASS_DARK = rgb(44, 58, 66)

local Gangnam10 = {}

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

local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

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
			pos.X + hx > doorU - 1.30
			and pos.X - hx < doorU + 1.30
			and pos.Z + hz > -4.0
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- noSign=true / piloti=true 건물에서도 정확한 도로 방향(facingDir)과 base=0 을 보장하는 안전 오픈 래퍼
local function safeOpen(
	model: Model,
	opts: {
		everything: boolean?,
		doorAt: number?,
		noRoofGear: boolean?,
		facing: Vector3?,
	}
): Dress.Building?
	local body = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local pilotiFacing: Vector3? = nil
	if not hasMark and body and body:IsA("BasePart") then
		local bodyBot = (body.Position.Y - body.Size.Y * 0.5) / SPM
		local dir = opts.facing or body.CFrame.ZVector
		if bodyBot > 1.0 then
			pilotiFacing = dir
		else
			local marker = Instance.new("Part")
			marker.Name = "Storefront_1"
			marker.Anchored = true
			marker.Size = V(1, 1, 1)
			local signZ = if body.CFrame.ZVector:Dot(dir) >= 0 then 1 else -1
			marker.CFrame = body.CFrame * CFrame.new(0, 0, signZ * body.Size.Z * 0.5)
			marker.Parent = model
		end
	end
	return Dress.open(model, {
		everything = opts.everything,
		doorAt = opts.doorAt,
		noRoofGear = if opts.noRoofGear ~= nil then opts.noRoofGear else true,
		pilotiFacing = pilotiFacing,
	})
end

local function roomSpanU(b: Dress.Building): (number, number)
	local h = b.W / 2
	if b.W <= 12.05 then
		return -h, h
	end
	local sf = b.model:FindFirstChild("ShopFloor")
	if sf and sf:IsA("BasePart") then
		local relX = b.front.cf:PointToObjectSpace(sf.Position).X / SPM
		if relX > 0.05 then
			return h - 12.0, h
		end
	end
	return -h, -h + 12.0
end

local function sealRoomFillers(
	b: Dress.Building,
	floorH: number,
	look: Dress.Look
): (number, number)
	local h = b.W / 2
	local r0, r1 = roomSpanU(b)
	if r0 > -h + 0.05 then
		Dress.mass(b.front, "FillerL", -h, r0, 0, floorH, 0, b.D, look)
	end
	if r1 < h - 0.05 then
		Dress.mass(b.front, "FillerE", r1, h, 0, floorH, 0, b.D, look)
	end
	if b.D > 12.05 then
		Dress.mass(b.front, "FillerB", r0, r1, 0, floorH, 12.0, b.D, look)
	end
	return r0, r1
end

local function addFrontColliders(
	f: Dress.Face,
	u0: number,
	u1: number,
	door: number,
	top: number,
	look: Dress.Look
)
	for _, seg in { { u0, door - 0.95 }, { door + 0.95, u1 } } do
		if seg[2] - seg[1] > 0.15 then
			local c = Dress.box(
				f,
				"FrontCollider",
				(seg[1] + seg[2]) / 2,
				top / 2,
				0.04,
				seg[2] - seg[1],
				top,
				0.14,
				look,
				true
			)
			c.Transparency = 1
			c.CastShadow = false
			c.CanQuery = false
		end
	end
end

-- 1층 실내(ShopFloor) 보존 또는 비실내 통 몸통 자동 분기.
-- skipFront: 상가 정면(F)에 자체 창호·개구부를 넣을 때 기본 Front1F 생략.
local function openGround(
	model: Model,
	doorTarget: number,
	floorH: number,
	look: Dress.Look,
	facingDir: Vector3?,
	skipFront: boolean?
): (Dress.Building?, boolean, number, number, number)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop
		then safeOpen(model, { doorAt = doorTarget, facing = facingDir })
		else safeOpen(model, { everything = true, facing = facingDir })
	if not b then
		return nil, false, 0, 0, doorTarget
	end
	local h = b.W / 2
	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		local r0, r1 = sealRoomFillers(b, floorH, look)
		local door = math.clamp(b.doorU or doorTarget, r0 + 1.05, r1 - 1.05)
		clearDoorAisle(model, b.front, door)
		if not skipFront then
			Dress.wall(b.front, "Front1F", r0, r1, 0, floorH, 0.14, look, {
				{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			})
			addFrontColliders(b.front, r0, r1, door, 2.52, look)
		end
		Dress.wall(b.left, "SideL1F", -b.left.width / 2, b.left.width / 2, 0, floorH, 0.12, look)
		Dress.wall(b.right, "SideR1F", -b.right.width / 2, b.right.width / 2, 0, floorH, 0.12, look)
		Dress.wall(b.back, "SideB1F", -b.back.width / 2, b.back.width / 2, 0, floorH, 0.12, look)
		return b, true, r0, r1, door
	else
		Dress.mass(b.front, "Ground1F", -h, h, 0, floorH, 0, b.D, look)
		return b, false, -h, h, doorTarget
	end
end

-- 용접 철제 난간·울타리·창살(1파트, F2 빨래줄 오부착 방지를 위해 BalconyRail 이름 미사용)
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v0: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	horiz: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailBar", pu, pv, w, su, sv, 0.036, look))
	end
	if horiz then
		local rows = math.max(3, bars)
		for i = 0, rows - 1 do
			addP(u, v0 + 0.06 + (height - 0.12) * i / (rows - 1), width, 0.04)
		end
		for _, sx in { -width / 2, 0, width / 2 } do
			addP(u + sx, v0 + height / 2, 0.05, height)
		end
	else
		addP(u, v0 + 0.04, width, 0.04)
		addP(u, v0 + height - 0.03, width, 0.045)
		local n = math.max(3, bars)
		for i = 0, n do
			addP(u - width / 2 + width * i / n, v0 + height / 2, 0.028, height)
		end
	end
	local rail = Dress.weld(pieces, name, look)
	rail.CanCollide = false
	rail.Parent = f.parent
end

local function winBox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	h: number,
	frameCol: Color3,
	tint: Color3,
	cols: number?,
	wOff: number?
)
	local z = wOff or 0.04
	Dress.box(
		f,
		"WinFrame",
		u,
		v,
		z,
		w + 0.10,
		h + 0.10,
		0.08,
		{ color = frameCol, material = METAL }
	)
	Dress.box(f, "WinGlass", u, v, z + 0.035, w, h, 0.02, { color = tint, reflect = 0.16 })
	local n = cols or 2
	for i = 1, n - 1 do
		Dress.box(
			f,
			"WinMullion",
			u - w / 2 + w * i / n,
			v,
			z + 0.045,
			0.05,
			h,
			0.03,
			{ color = frameCol, material = METAL }
		)
	end
end

local function addPlate(f: Dress.Face, u: number, v: number, num: string, wOff: number?)
	Dress.sign(f, u, v, wOff or 0.07, 0.44, 0.24, rgb(28, 66, 128), {
		{ text = num, color = WHITE, sy = 0.84 },
	}, { lit = false })
end

local function addCoping(b: Dress.Building, topY: number, look: Dress.Look)
	local F = b.front
	local h = b.W / 2
	Dress.mass(F, "RoofCoping", -h - 0.06, h + 0.06, topY, topY + 0.18, -0.06, b.D + 0.06, look)
end

-- 3층 화강석 다가구(강남10길 6·10·12: quarterTurn=1 로 F=ESE 강남10길 정면!)
local function buildGraniteVilla3F(
	model: Model,
	cfg: {
		num: string,
		lobbyName: string,
		checkerCol: Color3,
		mullionCol: Color3,
		glassCol: Color3,
		hasHeaderAc: boolean?,
	}
)
	local stone: Dress.Look = { color = rgb(146, 146, 148), family = "granite_panel" }
	local darkBelt: Dress.Look = { color = rgb(58, 58, 62), family = "slate_stone" }
	local checker: Dress.Look = { color = cfg.checkerCol, family = "granite_panel" }
	local b = openGround(model, 0, 3.4, stone, V(0.93, 0, 0.36))
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local TOP = 10.2
	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, stone)
	addCoping(b, TOP, darkBelt)

	-- 정면(F=ESE, 강남10길): 1층 체커 화강석 + 짙은 띠 + 우측 로비·계단실 수직 통창
	Dress.box(F, "Belt1F", 0, 3.36, 0.05, b.W + 0.08, 0.36, 0.10, darkBelt)
	for row = 0, 2 do
		for col = 0, 2 do
			if (row + col) % 2 == 0 then
				Dress.box(
					F,
					"CheckTile",
					-h + 1.0 + col * 2.1,
					0.72 + row * 0.92,
					0.02,
					1.02,
					0.82,
					0.04,
					checker
				)
			end
		end
	end
	winBox(F, -h + 1.5, 1.82, 1.65, 1.35, WHITE, GLASS_DARK, 2)
	winBox(F, -h + 5.0, 1.82, 1.30, 1.35, WHITE, GLASS_DARK, 2)
	local stairU = h - 1.35
	Dress.box(F, "StairBayFrame", stairU, 6.75, 0.05, 2.05, 6.55, 0.10, darkBelt)
	Dress.box(
		F,
		"StairBayGlass",
		stairU,
		6.75,
		0.095,
		1.68,
		6.30,
		0.03,
		{ color = cfg.glassCol, reflect = 0.28 }
	)
	for f = 0, 4 do
		Dress.box(F, "StairTransom", stairU, 3.8 + f * 1.45, 0.115, 1.74, 0.09, 0.05, {
			color = cfg.mullionCol,
			material = METAL,
		})
	end
	Dress.box(F, "LobbyPortal", stairU, 1.42, 0.09, 2.20, 2.84, 0.18, darkBelt, true)
	Dress.box(
		F,
		"LobbyDoor",
		stairU,
		1.18,
		0.185,
		1.55,
		2.24,
		0.03,
		{ color = GLASS_DARK, reflect = 0.24 }
	)
	Dress.box(F, "LobbyCanopy", stairU, 2.92, 0.28, 2.35, 0.14, 0.56, darkBelt)
	Dress.sign(F, stairU, 2.66, 0.20, 1.45, 0.32, rgb(42, 42, 46), {
		{ text = cfg.lobbyName, color = rgb(232, 214, 174), sy = 0.78 },
	}, { lit = true })
	addPlate(F, h - 0.28, 2.18, cfg.num, 0.20)
	if cfg.hasHeaderAc then
		Dress.box(F, "LobbyHeaderAc", stairU - 0.55, 3.38, 0.18, 0.72, 0.48, 0.34, {
			color = WHITE,
			material = METAL,
		})
	end
	-- 2~3층 창호 + 백색 추락방지 난간
	for _, vy in { 5.2, 8.6 } do
		for _, ux in { -h + 1.55, -h + 4.75 } do
			winBox(F, ux, vy, 1.55, 1.25, WHITE, GLASS_DARK, 2)
			weldedRail(F, "WindowGuard", ux, vy - 0.62, 0.12, 1.60, 0.48, 7, {
				color = rgb(228, 230, 232),
				material = METAL,
			})
		end
		winBox(F, -h + 6.75, vy + 0.10, 0.62, 0.82, WHITE, GLASS_DARK, 1)
	end
	for _, sideF in { R, L } do
		for _, vy in { 5.2, 8.6 } do
			winBox(sideF, -2.6, vy, 1.4, 1.15, WHITE, GLASS_DARK, 2)
			winBox(sideF, 2.6, vy, 1.4, 1.15, WHITE, GLASS_DARK, 2)
		end
	end
	winBox(B, 0, 5.2, 1.5, 1.15, WHITE, GLASS_DARK, 2)
	winBox(B, 0, 8.6, 1.5, 1.15, WHITE, GLASS_DARK, 2)
end

-- 1. 강남10길 6: 3층 회색 화강석 + 적갈색 체커 1층 + '겔로스' 로비 (F=ESE)
Gangnam10["강남10길 6"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "6",
		lobbyName = "겔로스",
		checkerCol = rgb(142, 102, 92),
		mullionCol = rgb(52, 56, 62),
		glassCol = rgb(48, 78, 88),
	})
end

-- 2. 강남10길 8: 2층 적벽돌 단독주택 + 2층 발코니 철제 페르골라 + 슬레이트 박공 (F=ESE)
Gangnam10["강남10길 8"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(154, 90, 74), family = "brick_red" }
	local trim: Dress.Look = { color = rgb(198, 192, 184), family = "painted_concrete" }
	local slate: Dress.Look = { color = rgb(78, 76, 80), family = "slate_stone" }
	local iron: Dress.Look = { color = rgb(46, 50, 54), material = METAL }
	local b = openGround(model, -2.8, 3.4, brick, V(0.93, 0, 0.38))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	Dress.mass(F, "Upper2F", -h, h, 3.4, 6.8, 0.8, b.D, brick)
	Dress.box(F, "TerraceSlab", 0, 3.44, 0.25, b.W + 0.16, 0.22, 0.90, trim)
	Dress.box(F, "TerraceParapet", 0, 4.02, 0.56, b.W + 0.08, 0.95, 0.24, brick)
	Dress.box(F, "TerraceCap", 0, 4.54, 0.56, b.W + 0.18, 0.10, 0.34, trim)
	local pPieces: { BasePart } = {}
	for _, px in { -h + 0.4, 0, h - 0.4 } do
		table.insert(pPieces, Dress.box(F, "PergPost", px, 5.45, 0.58, 0.08, 1.85, 0.08, iron))
	end
	table.insert(pPieces, Dress.box(F, "PergBeamF", 0, 6.38, 0.58, b.W, 0.08, 0.08, iron))
	for i = 0, 5 do
		local ux = -h + 0.5 + (b.W - 1.0) * i / 5
		table.insert(pPieces, Dress.box(F, "PergRafter", ux, 6.40, -0.35, 0.06, 0.07, 1.95, iron))
	end
	local perg = Dress.weld(pPieces, "RoofPergola", iron)
	perg.CanCollide = false
	perg.Parent = F.parent
	local roofF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -0.8) * SPM),
		width = b.W,
		parent = F.parent,
	}
	Dress.gable(roofF, "GableF", 6.8, b.W * 0.72, 1.75, 0.24, brick)
	Dress.gable(B, "GableB", 6.8, b.W * 0.72, 1.75, 0.24, brick)
	Dress.pitched(roofF, b.W * 0.72, b.D - 0.8, 6.8, 1.75, 0.25, slate)
	winBox(F, 1.5, 1.75, 2.35, 1.45, WHITE, GLASS_DARK, 3)
	winBox(F, -2.4, 1.75, 1.65, 1.35, WHITE, GLASS_DARK, 2)
	winBox(F, -1.6, 5.2, 2.0, 1.30, WHITE, GLASS_DARK, 2, -0.76)
	winBox(F, 2.2, 5.2, 1.8, 1.30, WHITE, GLASS_DARK, 2, -0.76)
	for _, sf in { L, R, B } do
		winBox(sf, 0, 5.2, 1.6, 1.20, WHITE, GLASS_DARK, 2)
	end
	addPlate(F, h - 0.55, 2.35, "8")
end

-- 3. 강남10길 3: 1층 연회색 강판·사이딩 작업장(quarterTurn=1: L=WNW 강남10길 주황·차콜 파시아, F=SSW 강남11길 청회색 사이딩)
Gangnam10["강남10길 3"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(188, 194, 202), family = "painted_concrete" }
	local charcoal: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local orange: Dress.Look = { color = rgb(224, 134, 40), material = METAL }
	local shutter: Dress.Look = { color = rgb(128, 132, 138), family = "metal_panel" }
	local b = openGround(model, 0, 4.3, siding, V(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local hl = L.width / 2
	addCoping(b, 4.3, charcoal)
	-- 서측 강남10길 정면(L=WNW, 폭 13.4m): 주황+차콜 상부 파시아 + 회색 차양 + 셔터
	Dress.box(L, "FasciaL", -hl * 0.48, 3.68, 0.07, L.width * 0.48, 0.92, 0.14, orange)
	Dress.box(L, "FasciaR", hl * 0.48, 3.68, 0.07, L.width * 0.52, 0.92, 0.14, charcoal)
	Dress.sign(L, hl * 0.48, 3.68, 0.16, L.width * 0.46, 0.64, nil, {
		{ text = "배터리 전문점", color = WHITE, sy = 0.72 },
	}, { lit = true })
	Dress.box(L, "WorkCanopy", 0, 2.95, 0.36, L.width + 0.16, 0.18, 0.72, charcoal)
	Dress.box(L, "WorkShutter", -1.4, 1.45, 0.04, 4.6, 2.75, 0.08, shutter)
	winBox(L, 3.6, 1.72, 2.4, 1.45, WHITE, GLASS_DARK, 2)
	addPlate(L, hl - 0.55, 2.45, "3")
	-- 남서측 강남11길 변(F=SSW, 폭 7.9m): 청회색 사이딩 + 큰 미서기 창
	winBox(F, 0.2, 1.75, 2.6, 1.65, WHITE, GLASS_DARK, 2)
	winBox(B, 0, 1.75, 2.0, 1.35, WHITE, GLASS_DARK, 2)
	winBox(R, 0, 1.75, 2.2, 1.35, WHITE, GLASS_DARK, 2)
end

-- 4. 강남10길 10: 3층 회색 화강석 + 차콜 체커 1층 + 금색 멀리언 블루 계단실 + '오아시스' (F=ESE)
Gangnam10["강남10길 10"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "10",
		lobbyName = "오아시스",
		checkerCol = rgb(68, 70, 76),
		mullionCol = rgb(196, 168, 86),
		glassCol = GLASS_BLUE,
	})
end

-- 5. 강남10길 12: 3층 회색 화강석 + 차콜 체커 1층 + 금색 멀리언 계단실 + '에이스' (F=ESE)
Gangnam10["강남10길 12"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "12",
		lobbyName = "에이스",
		checkerCol = rgb(68, 70, 76),
		mullionCol = rgb(196, 168, 86),
		glassCol = rgb(124, 152, 164),
		hasHeaderAc = true,
	})
end

-- 6. 강남10길 16: 2층 모던 노출콘크리트 카페 '카페, 맛있는식탁' (quarterTurn=1: F=ESE 강남10길, ShopFloor 실내 보존!)
Gangnam10["강남10길 16"] = function(model: Model)
	local conc: Dress.Look = { color = rgb(212, 212, 208), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(78, 80, 86), family = "slate_stone" }
	local darkMetal: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.4, conc, V(0.93, 0, 0.36), true)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2 -- 5.35m (W=10.7m <= 12m: 전폭 실내)
	local TOP = 7.0

	-- 1층 정면(F=ESE): 좌측 넓은 카페 통유리 + 우측 출입문(door ≈ 3.2) 완전 개방
	if hasShop then
		local g0 = math.max(-h + 0.50, r0 + 0.25)
		local g1 = math.min(door - 1.10, r1 - 0.25)
		local holes: { Dress.Hole } = {}
		if g1 - g0 > 0.4 then
			table.insert(holes, { u0 = g0, u1 = g1, v0 = 0.30, v1 = 2.65 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.65 })
		Dress.wall(F, "CafeFront1F", r0, r1, 0, 3.4, 0.14, conc, holes)
		addFrontColliders(F, r0, r1, door, 2.65, conc)
		if g1 - g0 > 0.4 then
			Dress.pane(F, (g0 + g1) / 2, 1.48, g1 - g0, 2.34, GLASS_DARK, 0.42)
			Dress.box(
				F,
				"CafePlinth",
				(g0 + g1) / 2,
				0.15,
				0.18,
				g1 - g0 + 0.10,
				0.30,
				0.14,
				plinth,
				true
			)
			for i = 0, 3 do
				Dress.box(
					F,
					"CafeMullion",
					g0 + (g1 - g0) * i / 3,
					1.48,
					0.16,
					0.06,
					2.36,
					0.06,
					darkMetal
				)
			end
		end
	else
		winBox(F, -1.1, 1.48, b.W * 0.62, 2.34, INK, GLASS_DARK, 4)
		winBox(F, h - 1.75, 1.35, 1.75, 2.40, INK, GLASS_DARK, 2)
		Dress.box(F, "CafePlinth", -1.1, 0.15, 0.08, b.W * 0.62, 0.30, 0.16, plinth, true)
	end
	-- 2층 노출콘크리트 본체 + 직접 도장 상호 '카페, 맛있는식탁' + 좌측 개방 테라스 + 중앙 와이드 창 + 옥상 파이프 난간
	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, conc)
	addCoping(b, TOP, darkMetal)
	Dress.sign(F, -0.45, 3.65, 0.08, 4.8, 0.72, nil, {
		{ text = "카페, 맛있는식탁", color = rgb(44, 46, 50), sy = 0.82 },
	}, { lit = true })
	Dress.box(
		F,
		"TerraceRecess",
		-h + 1.85,
		5.25,
		0.03,
		2.85,
		2.35,
		0.06,
		{ color = rgb(138, 142, 146) }
	)
	weldedRail(F, "TerraceRail", -h + 1.85, 4.15, 0.10, 2.85, 0.92, 10, darkMetal)
	winBox(F, -0.1, 5.35, 3.00, 1.85, INK, GLASS_DARK, 3)
	weldedRail(F, "CenterGuard", -0.1, 4.45, 0.12, 3.00, 0.58, 10, darkMetal)
	winBox(F, h - 1.55, 5.85, 1.60, 1.35, INK, GLASS_DARK, 2)
	weldedRail(F, "RoofRail", -0.8, TOP + 0.18, 0.08, 4.4, 0.95, 12, darkMetal, true)
	addPlate(F, h - 0.55, 2.15, "16", if hasShop then 0.20 else 0.07)
	for _, sf in { R, L, B } do
		winBox(sf, 0, 5.2, 1.8, 1.35, INK, GLASS_DARK, 2)
	end
end

-- 7. 강남10길 18: 1층 연회색 수평 사이딩 + 크림·황토 미장 + 적갈색 처마 저경사 박공지붕 (quarterTurn=1: F=ESE, L=SSW)
Gangnam10["강남10길 18"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(198, 202, 206), family = "painted_concrete" }
	local cream: Dress.Look = { color = rgb(216, 208, 182), family = "dryvit" }
	local ochre: Dress.Look = { color = rgb(206, 184, 134), family = "dryvit" }
	local roofCol: Dress.Look = { color = rgb(118, 48, 44), family = "slate_stone" }
	local b = openGround(model, -2.5, 3.5, siding, V(0.94, 0, 0.34))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	-- 동측 도로면(F=ESE): 우측 회색 사이딩(창 1 + 실외기 2) + 좌측 크림/황토 투톤 벽
	Dress.box(F, "WingCream", -h + 2.2, 2.35, 0.03, 4.2, 1.55, 0.06, cream)
	Dress.box(F, "WingOchre", -h + 2.2, 0.85, 0.03, 4.2, 1.45, 0.06, ochre)
	winBox(F, 1.65, 1.85, 2.25, 1.30, WHITE, GLASS_DARK, 2)
	Dress.box(
		F,
		"AcUnit1",
		h - 0.85,
		0.45,
		0.17,
		0.82,
		0.72,
		0.34,
		{ color = WHITE, material = METAL }
	)
	Dress.box(
		F,
		"AcUnit2",
		h - 1.85,
		0.35,
		0.15,
		0.68,
		0.52,
		0.30,
		{ color = WHITE, material = METAL }
	)
	-- 남서측 골목면(L=SSW): 크림·황토 투톤 + 번지판 18
	Dress.box(L, "SouthCream", 0, 2.35, 0.02, L.width - 0.4, 1.55, 0.04, cream)
	Dress.box(L, "SouthOchre", 0, 0.85, 0.02, L.width - 0.4, 1.45, 0.04, ochre)
	addPlate(L, L.width / 2 - 0.55, 1.65, "18", 0.09)
	-- 저경사 박공지붕(F·B 삼각 박공, 용마루 ESE-WNW)
	Dress.gable(F, "GableE", 3.5, b.W, 1.45, 0.24, siding)
	Dress.gable(B, "GableW", 3.5, b.W, 1.45, 0.24, siding)
	Dress.pitched(F, b.W, b.D, 3.5, 1.50, 0.22, roofCol)
	winBox(R, 0, 1.80, 1.8, 1.15, WHITE, GLASS_DARK, 2)
end

-- 8. 강남10길 19-16: 3층 회색 화강석 + 흑색 체커 포인트 + 원형 포트홀 + 블루 계단실 + '벨' (quarterTurn=1: L=NNW 강남10길, B=ENE 강남11길)
Gangnam10["강남10길 19-16"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(154, 152, 156), family = "granite_panel" }
	local blackGran: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local shutter: Dress.Look = { color = rgb(206, 206, 202), family = "metal_panel" }
	local b = openGround(model, 0, 3.4, stone, V(-0.90, 0, 0.44))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local h = b.W / 2
	local hl = L.width / 2
	local TOP = 9.8
	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, stone)
	addCoping(b, TOP, blackGran)

	-- 북서측 강남10길 정면(L=NNW, 폭 15.1m): 흑색 체커 + 금색 '벨' + 원형 포트홀 창 + 블루 계단실
	for row = 0, 6 do
		for col = 0, 1 do
			if (row + col) % 2 == 0 then
				Dress.box(
					L,
					"BlackCheckL",
					-hl + 1.8 + col * 0.95,
					1.0 + row * 1.25,
					0.025,
					0.85,
					0.85,
					0.05,
					blackGran
				)
			end
		end
	end
	Dress.sign(L, -hl + 2.25, 4.45, 0.08, 0.64, 0.64, rgb(42, 40, 38), {
		{ text = "벨", color = rgb(214, 182, 108), sy = 0.82 },
	}, { lit = true })
	winBox(L, -0.8, 1.75, 2.2, 1.30, WHITE, GLASS_DARK, 2)
	weldedRail(
		L,
		"WinGuard1F",
		-0.8,
		1.12,
		0.12,
		2.25,
		0.48,
		8,
		{ color = rgb(162, 166, 170), material = METAL }
	)
	winBox(L, -0.8, 5.10, 2.2, 1.35, WHITE, GLASS_DARK, 2)
	winBox(L, -0.8, 8.20, 2.2, 1.35, WHITE, GLASS_DARK, 2)
	local port = Dress.box(
		L,
		"PortholeFrame",
		2.0,
		2.25,
		0.04,
		0.12,
		1.10,
		1.10,
		{ color = WHITE, material = METAL }
	)
	port.Shape = Enum.PartType.Cylinder
	port.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	winBox(L, hl - 2.0, 5.85, 2.55, 5.20, rgb(48, 54, 62), GLASS_BLUE, 2)
	addPlate(L, hl - 0.55, 2.35, "19-16")
	-- 동북측 강남11길 변(B=ENE, 폭 11.5m): 1층 차고 셔터 + 2~3층 창 + 흑색 코너 체커
	Dress.box(B, "GarageShutter", -2.2, 1.45, 0.04, 3.6, 2.65, 0.08, shutter)
	winBox(B, 1.8, 2.25, 1.85, 1.25, WHITE, GLASS_DARK, 2)
	winBox(B, 1.8, 5.20, 1.85, 1.25, WHITE, GLASS_DARK, 2)
	winBox(B, 1.8, 8.20, 1.85, 1.25, WHITE, GLASS_DARK, 2)
	for i = 0, 5 do
		Dress.box(B, "CornerCheckR", -h + 0.55, 1.2 + i * 1.45, 0.025, 0.65, 0.72, 0.05, blackGran)
	end
	winBox(R, 0, 5.2, 1.8, 1.2, WHITE, GLASS_DARK, 2)
	winBox(F, 0, 5.2, 1.8, 1.2, WHITE, GLASS_DARK, 2)
end

-- 9. 강남10길 19-12: 1층 적주황 벽돌 단독주택 + 곡선형 벽돌 파라펫 + 옥상 태양광 캐노피 + 흰 철제 담장 (quarterTurn=1: F=NNW)
Gangnam10["강남10길 19-12"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(172, 92, 62), family = "brick_red" }
	local creamBrick: Dress.Look = { color = rgb(196, 174, 134), family = "brick_beige" }
	local trim: Dress.Look = { color = rgb(232, 230, 224), family = "painted_concrete" }
	local solar: Dress.Look = { color = rgb(30, 38, 52), family = "metal_panel" }
	local b = openGround(model, 0, 3.8, brick, V(-0.40, 0, -0.92))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	Dress.box(F, "CorniceTrim", 0, 3.05, 0.14, b.W + 0.24, 0.16, 0.34, trim)
	Dress.box(F, "UpperBrickBand", 0, 3.52, 0.12, b.W + 0.18, 0.72, 0.28, brick)
	Dress.box(F, "CreamInlay", 1.45, 1.45, 0.025, 1.35, 2.35, 0.05, creamBrick)
	winBox(F, 1.45, 2.32, 1.25, 0.78, WHITE, GLASS_DARK, 2, 0.06)
	addPlate(F, -h + 0.45, 2.15, "19-12")
	for _, px in { -2.2, 2.2 } do
		Dress.box(
			F,
			"SolarPost",
			px,
			4.35,
			-1.6,
			0.10,
			1.10,
			0.10,
			{ color = INK, material = METAL }
		)
	end
	local panel = Dress.box(F, "SolarPanel", 0, 4.95, -1.6, 5.4, 0.09, 2.8, solar)
	panel.CFrame *= CFrame.Angles(math.rad(-14), 0, 0)
	Dress.box(F, "YardWallBase", -0.35, 0.36, 0.24, b.W - 0.85, 0.72, 0.20, brick, true)
	for _, px in { -h + 0.3, -0.35, h - 1.0 } do
		Dress.box(F, "YardPier", px, 0.78, 0.24, 0.44, 1.56, 0.32, brick, true)
	end
	weldedRail(
		F,
		"LotFence",
		-0.35,
		0.74,
		0.24,
		b.W - 1.5,
		0.72,
		15,
		{ color = WHITE, material = METAL }
	)
	Dress.box(
		F,
		"Mailbox",
		-h + 0.3,
		1.15,
		0.44,
		0.26,
		0.34,
		0.12,
		{ color = rgb(196, 46, 42), material = METAL }
	)
	for _, sf in { L, R, B } do
		winBox(sf, 0, 1.85, 1.6, 1.15, WHITE, GLASS_DARK, 2)
	end
end

-- 10. 강남10길 19-10: 2층 회색 화강석 1층 + 진갈색 벽돌 2층 + 은색 차고 셔터 + 흑금 대문 (quarterTurn=1: F=NNW)
Gangnam10["강남10길 19-10"] = function(model: Model)
	local gran: Dress.Look = { color = rgb(164, 166, 170), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(104, 82, 74), family = "brick_red" }
	local shutter: Dress.Look = { color = rgb(198, 200, 204), family = "metal_panel" }
	local darkMeta: Dress.Look = { color = rgb(38, 40, 46), family = "metal_panel" }
	local b = openGround(model, 0, 3.4, gran, V(-0.23, 0, -0.97))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.6
	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, darkBrick)
	addCoping(b, TOP, darkMeta)
	Dress.box(F, "GarageShutter", 1.85, 1.55, 0.04, 4.8, 2.75, 0.08, shutter)
	Dress.box(
		F,
		"ShutterStripe",
		1.85,
		1.40,
		0.085,
		4.78,
		0.12,
		0.02,
		{ color = rgb(224, 186, 48) }
	)
	Dress.box(F, "GatePortalL", -h + 0.55, 1.45, 0.22, 0.65, 2.90, 0.45, gran, true)
	Dress.box(F, "GatePortalR", -h + 3.45, 1.45, 0.22, 0.65, 2.90, 0.45, gran, true)
	Dress.box(F, "GateLint", -h + 2.0, 2.96, 0.22, 3.65, 0.36, 0.50, gran)
	Dress.box(F, "OrnateGate", -h + 2.0, 1.38, 0.22, 2.25, 2.52, 0.08, darkMeta, true)
	Dress.box(
		F,
		"GateGoldTrim",
		-h + 2.0,
		1.38,
		0.27,
		1.65,
		1.65,
		0.03,
		{ color = rgb(186, 152, 74), material = METAL }
	)
	addPlate(F, -h + 3.45, 2.38, "19-10", 0.46)
	winBox(F, 1.85, 5.10, 2.1, 1.35, WHITE, GLASS_DARK, 2)
	winBox(F, -2.4, 5.10, 1.8, 1.35, WHITE, GLASS_DARK, 2)
	for _, sf in { L, R, B } do
		winBox(sf, 0, 5.10, 1.8, 1.25, WHITE, GLASS_DARK, 2)
	end
end

-- 11. 강남10길 19-6: 1층 진적벽돌 박공지붕 단독주택 + 반원 아치 박공창 + 적벽돌 담장·청동 대문 (quarterTurn=1: F=N)
Gangnam10["강남10길 19-6"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(142, 78, 72), family = "brick_red" }
	local roofSlate: Dress.Look = { color = rgb(52, 54, 60), family = "slate_stone" }
	local bronze: Dress.Look = { color = rgb(94, 74, 54), material = METAL }
	local b = openGround(model, 0, 3.4, brick, V(-0.11, 0, -0.99))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local porticoF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0.3, 0, 0.02) * SPM),
		width = 6.2,
		parent = F.parent,
	}
	Dress.gable(porticoF, "FrontGable", 3.4, 6.2, 1.85, 0.24, brick)
	Dress.pitched(porticoF, 6.2, 4.4, 3.4, 1.90, 0.24, roofSlate)
	Dress.gable(L, "MainGableL", 3.4, b.D, 1.75, 0.24, brick)
	Dress.gable(R, "MainGableR", 3.4, b.D, 1.75, 0.24, brick)
	Dress.pitched(L, b.D, b.W, 3.4, 1.75, 0.22, roofSlate)
	local arch = Dress.box(
		F,
		"ArchWin",
		0.3,
		4.22,
		0.04,
		0.08,
		1.05,
		1.05,
		{ color = WHITE, material = METAL }
	)
	arch.Shape = Enum.PartType.Cylinder
	arch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	winBox(F, 0.3, 1.75, 2.35, 1.75, WHITE, GLASS_DARK, 3)
	winBox(F, 2.35, 1.75, 0.95, 1.55, WHITE, GLASS_DARK, 1)
	winBox(F, -1.85, 1.75, 0.95, 1.55, WHITE, GLASS_DARK, 1)
	Dress.box(
		F,
		"WoodDoor",
		-3.45,
		1.25,
		0.04,
		1.10,
		2.20,
		0.08,
		{ color = rgb(104, 68, 44), family = "wood_slat" }
	)
	Dress.box(F, "WallL", -h + 1.4, 0.58, 0.52, 2.6, 1.16, 0.28, brick, true)
	Dress.box(F, "WallR", h - 1.4, 0.58, 0.52, 2.6, 1.16, 0.28, brick, true)
	Dress.box(F, "GatePierL", -1.85, 0.85, 0.52, 0.52, 1.70, 0.44, brick, true)
	Dress.box(F, "GatePierR", 1.85, 0.85, 0.52, 0.52, 1.70, 0.44, brick, true)
	weldedRail(F, "LotFenceGate", 0, 0.16, 0.52, 3.2, 1.35, 14, bronze)
	weldedRail(F, "LotFenceL", -h + 1.4, 1.18, 0.52, 2.4, 0.48, 8, bronze)
	weldedRail(F, "LotFenceR", h - 1.4, 1.18, 0.52, 2.4, 0.48, 8, bronze)
	addPlate(F, -1.85, 1.35, "19-6", 0.76)
	for _, sf in { L, R, B } do
		winBox(sf, 0, 1.75, 1.6, 1.2, WHITE, GLASS_DARK, 2)
	end
end

-- 12. 강남10길 19-4: 2층 베이지 벽돌 단독주택 + 우측 곡면형 돌출 발코니 + 좌측 와이드 코너창 + 베이지 벽돌 담장 (quarterTurn=1: F=N)
Gangnam10["강남10길 19-4"] = function(model: Model)
	local beigeBrick: Dress.Look = { color = rgb(206, 184, 152), family = "brick_beige" }
	local trim: Dress.Look = { color = rgb(236, 234, 228), family = "painted_concrete" }
	local roofGrey: Dress.Look = { color = rgb(104, 102, 100), family = "slate_stone" }
	local iron: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	local b = openGround(model, 0, 3.4, beigeBrick, V(-0.11, 0, -0.99))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.8
	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, beigeBrick)
	Dress.box(F, "SlabBand", 0, 3.42, 0.14, b.W + 0.22, 0.22, 0.34, trim)
	Dress.box(F, "BayDrum", h - 2.35, 5.45, 0.32, 4.1, 1.45, 0.65, beigeBrick)
	Dress.box(F, "BaySlab", h - 2.35, 4.66, 0.36, 4.25, 0.16, 0.74, trim)
	Dress.box(F, "BayCap", h - 2.35, 6.22, 0.36, 4.25, 0.14, 0.74, trim)
	winBox(F, -2.0, 5.05, 4.2, 2.20, rgb(188, 192, 196), GLASS_DARK, 3)
	winBox(F, h - 2.35, 2.15, 2.4, 1.30, WHITE, GLASS_DARK, 2)
	weldedRail(
		F,
		"WinGrille1F",
		h - 2.35,
		1.50,
		0.12,
		2.45,
		1.28,
		10,
		{ color = rgb(186, 190, 194), material = METAL }
	)
	local peakF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -1.2) * SPM),
		width = b.W * 0.76,
		parent = F.parent,
	}
	Dress.gable(peakF, "RoofGableF", TOP, b.W * 0.76, 1.35, 0.24, beigeBrick)
	Dress.gable(B, "RoofGableB", TOP, b.W * 0.76, 1.35, 0.24, beigeBrick)
	Dress.pitched(peakF, b.W * 0.76, b.D - 1.2, TOP, 1.38, 0.24, roofGrey)
	Dress.box(F, "YardWall", 0, 0.50, 0.52, b.W, 1.00, 0.26, beigeBrick, true)
	for _, px in { -h + 0.35, 0.2, h - 0.35 } do
		Dress.box(F, "YardPier", px, 0.74, 0.52, 0.52, 1.48, 0.40, beigeBrick, true)
	end
	weldedRail(F, "LotFence", 0, 1.02, 0.52, b.W - 0.8, 0.52, 18, iron)
	addPlate(F, -h + 0.35, 1.22, "19-4", 0.74)
	for _, sf in { L, R, B } do
		winBox(sf, 0, 5.05, 1.8, 1.25, WHITE, GLASS_DARK, 2)
	end
end

-- 13. 강남10길 19-2: 코너 2층 아이보리 벽돌 + 진갈색 벽돌 옹벽 담장 + 원목 루버 발코니 (F=W, L=N)
Gangnam10["강남10길 19-2"] = function(model: Model)
	local ivory: Dress.Look = { color = rgb(218, 212, 200), family = "brick_beige" }
	local retain: Dress.Look = { color = rgb(112, 82, 72), family = "brick_red" }
	local wood: Dress.Look = { color = rgb(122, 86, 62), family = "wood_slat" }
	local iron: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local b = openGround(model, 2.6, 3.4, retain, V(-0.99, 0, 0.12))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.8
	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, ivory)
	addCoping(b, TOP, iron)
	Dress.box(
		F,
		"RetainCapF",
		0,
		2.52,
		0.08,
		b.W + 0.12,
		0.12,
		0.24,
		{ color = rgb(198, 194, 186), family = "painted_concrete" }
	)
	Dress.box(
		L,
		"RetainCapL",
		0,
		2.52,
		0.08,
		L.width + 0.12,
		0.12,
		0.24,
		{ color = rgb(198, 194, 186), family = "painted_concrete" }
	)
	weldedRail(F, "LotFenceF", -1.4, 2.58, 0.12, b.W * 0.56, 0.86, 14, iron)
	weldedRail(L, "LotFenceL", 0, 2.58, 0.12, L.width - 0.8, 0.86, 16, iron)
	Dress.box(F, "WoodBalcF", -1.5, 4.08, 0.12, 4.6, 1.05, 0.24, wood)
	weldedRail(F, "TerraceRailF", -1.5, 4.62, 0.20, 4.6, 0.42, 12, iron)
	winBox(F, -1.5, 5.45, 3.6, 1.50, INK, GLASS_DARK, 3)
	winBox(L, -2.0, 5.20, 3.8, 1.25, INK, GLASS_DARK, 2)
	weldedRail(F, "RoofRailF", 0, TOP + 0.18, 0.08, b.W * 0.72, 0.92, 16, iron)
	Dress.box(L, "CornerDoor", L.width / 2 - 1.2, 1.22, 0.04, 1.15, 2.25, 0.08, iron)
	addPlate(L, L.width / 2 - 0.45, 2.15, "19-2")
	for _, sf in { R, B } do
		winBox(sf, 0, 5.15, 1.8, 1.25, INK, GLASS_DARK, 2)
	end
end

-- 14. 강남10길 30: 2층 적주황 벽돌 단독주택 + 테라코타 박공 지붕 + 2층 차콜 선룸 + 백색 포치 캐노피 (fac=north: F=WNW, R=SSW 정하로, B=ESE)
Gangnam10["강남10길 30"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(172, 96, 68), family = "brick_red" }
	local terraRoof: Dress.Look = { color = rgb(154, 72, 56), family = "slate_stone" }
	local porch: Dress.Look = { color = rgb(196, 212, 224), family = "painted_concrete" }
	local sunFrame: Dress.Look = { color = rgb(64, 70, 78), family = "metal_panel" }
	local b = openGround(model, -2.6, 3.3, brick, V(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.6
	Dress.mass(F, "Upper2F", -h, h, 3.3, TOP, 0, b.D, brick)
	-- 테라코타 박공지붕(F·B 삼각 박공, 경사면이 남서 정하로 R 을 향함)
	Dress.gable(F, "GableF", TOP, b.W, 1.90, 0.24, brick)
	Dress.gable(B, "GableB", TOP, b.W, 1.90, 0.24, brick)
	Dress.pitched(F, b.W, b.D, TOP, 1.94, 0.26, terraRoof)
	-- 남서측 정하로 정면(R=SSW): 2층 돌출 차콜 프레임 유리 선룸 + 작은 삼각 박공 + 1층 연청백 포치 캐노피
	Dress.box(R, "SunroomBox", -1.4, 4.95, 0.28, 4.6, 2.35, 0.56, sunFrame)
	winBox(R, -1.4, 5.10, 4.1, 1.65, rgb(64, 70, 78), rgb(118, 144, 162), 4, 0.54)
	local sunF: Dress.Face = {
		cf = R.cf * CFrame.new(V(-1.4, 0, 0.56) * SPM),
		width = 4.8,
		parent = R.parent,
	}
	Dress.gable(sunF, "SunGable", 6.12, 4.8, 1.15, 0.56, sunFrame)
	Dress.box(R, "PorchCanopy", 1.8, 3.18, 0.35, 4.4, 0.22, 0.70, porch)
	winBox(R, 1.8, 1.72, 2.2, 1.35, WHITE, GLASS_DARK, 2)
	winBox(R, 2.2, 5.00, 1.9, 1.30, WHITE, GLASS_DARK, 2)
	addPlate(R, R.width / 2 - 0.55, 2.35, "30")
	for _, sf in { F, L, B } do
		winBox(sf, 0, 5.00, 1.8, 1.25, WHITE, GLASS_DARK, 2)
		winBox(sf, 0, 1.75, 1.6, 1.20, WHITE, GLASS_DARK, 2)
	end
end

return Gangnam10
