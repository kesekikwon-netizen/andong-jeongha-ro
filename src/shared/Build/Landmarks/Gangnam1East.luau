--!strict
-- 강남1길 동·남측 상가·다가구 32동 (127·128·130·132·136·140·143×2·144·150·
-- 133-3·133-4·133-5·133-9·133-11·133-13·133-16·133-17·133-19·133-20×2·133-26×2·
-- 133-32·133-33·145-7·145-10·145-11·145-12·145-15·145-19·145-23).
-- 근거: 네이버 거리뷰 (Uviyhq7WUg·ZvkRi4TJla·VyaSJm6tg7·mR1lc2RuML·wksU9L4mT3·AABfcCb_Hq·
-- i4hr4qOrCb·WYpc-8cdw0·fEFyMY4eNu·d3QnQrYAnG·El6C-G8ibL·I3wcBAqUKV·homCX0ovCE·
-- doMSPX4Ac5·Tv8rXgyypm·GR6qFYZAW6·AhFRx4Mnvq·nZX6de-zX3·P6tJIDQm2v·j6BW6JUp_g·
-- XlomMoKXrz·PhGXFC34Ug·-s2SAgyNXU·0_89gpboMW·MxtixOIhDA·5cPwYm1_Y5·cTVkob_6eU·
-- xT-qc284Yj·mtU_hzj7NH).
-- 전화번호·인물·차량번호·URL·정치현수막·상표 도안은 옮기지 않는다.
-- PBR MaterialVariant 를 쓰고 반복 난간·펜스는 Dress.weld 로 합쳐 파트 예산을 낮춘다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks

local Gangnam1East = {}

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
			pos.X + hx > doorU - 1.35
			and pos.X - hx < doorU + 1.35
			and pos.Z + hz > -4.2
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- 1층 실내(floors==1) 건물은 Shophouse 가 Body 를 만들지 않아 Dress.open 이 12×12m ShopFloor 만 잡는다.
-- ShopFloor + 필러 + 껍데기 벽을 합친 전체 외곽 임시 Body 를 만들어 Dress.open 에 넘긴다(STRIP_PARTS 가 자동 제거).
local function ensureFullBody(model: Model)
	if model:FindFirstChild("Body") then
		return
	end
	local sf = model:FindFirstChild("ShopFloor")
	if not sf or not sf:IsA("BasePart") then
		return
	end
	local parts: { BasePart } = { sf }
	for _, fn in
		{
			"GroundFillerE",
			"GroundFillerB",
			"ShellSideW",
			"ShellSideE",
			"ShellBack",
			"ShellFrontHeader",
		}
	do
		local fp = model:FindFirstChild(fn)
		if fp and fp:IsA("BasePart") then
			table.insert(parts, fp)
		end
	end
	if #parts <= 1 then
		return
	end
	local baseCF = sf.CFrame
	local minX, maxX = math.huge, -math.huge
	local minZ, maxZ = math.huge, -math.huge
	for _, pt in parts do
		local rel = baseCF:ToObjectSpace(pt.CFrame)
		local sx, sy, sz = pt.Size.X * 0.5, pt.Size.Y * 0.5, pt.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz
		local hz = math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz
		minX = math.min(minX, rel.Position.X - hx)
		maxX = math.max(maxX, rel.Position.X + hx)
		minZ = math.min(minZ, rel.Position.Z - hz)
		maxZ = math.max(maxZ, rel.Position.Z + hz)
	end
	local tmp = Instance.new("Part")
	tmp.Name = "Body"
	tmp.Anchored = true
	tmp.Size = Vector3.new(maxX - minX, 0.2 * SPM, maxZ - minZ)
	tmp.CFrame = baseCF * CFrame.new((minX + maxX) * 0.5, 0, (minZ + maxZ) * 0.5)
	tmp.Parent = model
end

-- noSign=true / piloti=true 건물에서도 base=0 및 정면 방향을 정확히 잡는 안전 오픈 래퍼
local function safeOpen(
	model: Model,
	opts: { everything: boolean?, doorAt: number?, noRoofGear: boolean? },
	fallbackDir: Vector3?
): Dress.Building?
	ensureFullBody(model)
	local body = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local pilotiFacing: Vector3? = nil
	if not hasMark and body and body:IsA("BasePart") then
		local bodyBot = (body.Position.Y - body.Size.Y * 0.5) / SPM
		local dir = fallbackDir or body.CFrame.ZVector
		if bodyBot > 1.0 then
			pilotiFacing = dir
		else
			local marker = Instance.new("Part")
			marker.Name = "Storefront_1"
			marker.Anchored = true
			marker.Size = Vector3.new(1, 1, 1)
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
		Dress.mass(b.front, "FillerE", -h, r0, 0, floorH, 0, b.D, look)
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

local function faceToward(b: Dress.Building, dirXZ: Vector3): Dress.Face
	local target = Vector3.new(dirXZ.X, 0, dirXZ.Z).Unit
	local ring = { b.front, b.right, b.back, b.left }
	local best = ring[1]
	local bestDot = -2
	for _, f in ring do
		local n = f.cf.ZVector
		local dot = n.X * target.X + n.Z * target.Z
		if dot > bestDot then
			bestDot = dot
			best = f
		end
	end
	return best
end

local function glazing(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	solid: boolean?
)
	if u1 - u0 < 0.2 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, 0.12, w, h, 0.03, { color = tint, reflect = 0.12 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, 0.15, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, 0.15, w, 0.055, 0.06, fl)
end

-- 용접 철제 발코니·옥상 난간(1파트)
local function julietRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3?,
	wOff: number?,
	railName: string?
)
	local iron: Dress.Look = { color = color or rgb(38, 40, 44), material = METAL }
	local z = wOff or 0.15
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailPiece", pu, pv, z, su, sv, 0.038, iron))
	end
	add(u, v0 + 0.03, width, 0.04)
	add(u, v0 + h - 0.03, width, 0.045)
	local posts = math.max(4, math.floor(width / 0.28))
	for i = 0, posts do
		add(u - width / 2 + width * i / posts, v0 + h / 2, 0.025, h)
	end
	local rail = Dress.weld(pieces, railName or "BalconyRail", iron)
	rail.Parent = f.parent
end

-- 1층 실내 유무(ShopFloor)에 따라 실내 보존 또는 통 몸통을 자동 선택해 1층 기본 골격을 세운다.
local function openGround(
	model: Model,
	doorTarget: number,
	floorH: number,
	look: Dress.Look,
	fallbackDir: Vector3?
): (Dress.Building?, boolean, number, number, number)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop
		then safeOpen(model, { doorAt = doorTarget }, fallbackDir)
		else safeOpen(model, { everything = true }, fallbackDir)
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
		addFrontColliders(b.front, r0, r1, door, 2.52, look)
		for _, sf in { b.left, b.right, b.back } do
			Dress.wall(sf, "Side1F", -sf.width / 2, sf.width / 2, 0, floorH, 0.12, look)
		end
		return b, true, r0, r1, door
	else
		Dress.mass(b.front, "Ground1F", -h, h, 0, floorH, 0, b.D, look)
		return b, false, -h, h, doorTarget
	end
end

-- 정렬된 비중첩 개구부로 1층 정면 벽과 유리창을 깔끔하게 채운다(FillerE 위는 불투명 유리).
local function frontShopWall(
	F: Dress.Face,
	h: number,
	floorH: number,
	hasShop: boolean,
	r0: number,
	r1: number,
	door: number,
	g0: number,
	g1: number,
	v0: number,
	v1: number,
	wallLook: Dress.Look,
	frame: Color3,
	tint: Color3
)
	if hasShop then
		local lo = math.max(g0, r0 + 0.15)
		local hi = math.min(g1, r1 - 0.15)
		local holes: { Dress.Hole } = {}
		if door - 0.95 - lo > 0.35 then
			table.insert(holes, { u0 = lo, u1 = door - 0.95, v0 = v0, v1 = v1 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 })
		if hi - (door + 0.95) > 0.35 then
			table.insert(holes, { u0 = door + 0.95, u1 = hi, v0 = v0, v1 = v1 })
		end
		Dress.wall(F, "Front1F", -h, h, 0, floorH, 0.14, wallLook, holes)
		if door - 0.95 - lo > 0.35 then
			local c = math.max(1, math.round((door - 0.95 - lo) / 1.5))
			glazing(F, lo, door - 0.95, v0, v1, c, frame, tint, false)
		end
		if hi - (door + 0.95) > 0.35 then
			local c = math.max(1, math.round((hi - (door + 0.95)) / 1.5))
			glazing(F, door + 0.95, hi, v0, v1, c, frame, tint, false)
		end
		-- FillerE(실내 바깥) 구간에 걸친 상가 창은 불투명 유리로 깔끔히 마감
		if g0 < r0 - 0.35 then
			local e1 = math.min(g1, r0 - 0.15)
			if e1 - g0 > 0.35 then
				glazing(
					F,
					g0,
					e1,
					v0,
					v1,
					math.max(1, math.round((e1 - g0) / 1.6)),
					frame,
					tint,
					true
				)
			end
		end
		if g1 > r1 + 0.35 then
			local e0 = math.max(g0, r1 + 0.15)
			if g1 - e0 > 0.35 then
				glazing(
					F,
					e0,
					g1,
					v0,
					v1,
					math.max(1, math.round((g1 - e0) / 1.6)),
					frame,
					tint,
					true
				)
			end
		end
	else
		local c = math.max(2, math.round((g1 - g0) / 1.6))
		glazing(F, g0, g1, v0, v1, c, frame, tint, true)
	end
end

-- 1. 강남1길 127: 3층 회색 석재 상가(좌 정하 숯불막창 + 중 CAFE IN 워시킹펭 24시 + 우 유리 계단탑).
-- 근거: Uviyhq7WUg8l-mfTOqXGdA(358°)
Gangnam1East["강남1길 127"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(184, 184, 182), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, 1.8, 3.4, darkBase)
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.2
	local towerU0 = h - 2.6

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(132, 134, 138))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.25,
		towerU0 - 0.25,
		0.14,
		2.48,
		darkBase,
		INK,
		rgb(52, 62, 68)
	)

	-- 좌(-u) 정하 숯불막창 + 중(+u) CAFE IN 워시킹펭 24시 간판
	local mid1, w1 = (-h + 0.25 - 0.9) / 2, -0.9 - (-h + 0.25)
	Dress.sign(F, mid1, 2.94, 0.22, w1, 0.78, WHITE, {
		{ text = "정하 숯불 막창", color = INK, sy = 0.68, thick = 0.03 },
	})
	local mid2, w2 = (-0.55 + towerU0 - 0.25) / 2, (towerU0 - 0.25) - -0.55
	Dress.sign(F, mid2, 2.94, 0.22, w2, 0.78, WHITE, {
		{
			text = 'CAFE IN <font color="#2B6CB0">워시킹펭 24시</font>',
			color = rgb(72, 54, 44),
			sy = 0.62,
			thick = 0.03,
		},
	})
	-- 우측 유리 계단탑 + 2·3층 창·발코니 난간
	Dress.window(F, (towerU0 + h) / 2, 6.7, 2.1, 6.4, {
		frame = rgb(52, 56, 62),
		glass = rgb(74, 104, 114),
		cols = 2,
		rows = 4,
	})
	for _, u in { -4.2, 1.0 } do
		Dress.window(F, u, 4.95, 4.4, 1.55, { frame = INK, glass = rgb(54, 72, 82), cols = 4 })
		Dress.window(F, u, 8.35, 3.2, 1.65, { frame = WHITE, glass = rgb(62, 82, 92), cols = 3 })
	end
	julietRail(F, 1.0, 7.45, 3.4, 0.95, rgb(214, 218, 222))
	-- 서쪽 측면(gap 1.8m) 간결 창
	Dress.window(L, 0, 5.1, 1.8, 1.2, { frame = WHITE, glass = rgb(62, 80, 90), cols = 2 })
end

-- 2. 강남1길 128: 3층 붉은 벽돌 모서리 상가(좌 이박사수학 + 중 해치 초밥&이자카야 + 우 개방 주차 통로).
-- 근거: ZvkRi4TJlaCrN4zJnTy4HA(151°·180°), Uviyhq7WUg8l-mfTOqXGdA(180°)
Gangnam1East["강남1길 128"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(166, 112, 92), family = "brick_red" }
	local woodDark: Dress.Look = { color = rgb(68, 48, 36), material = WOOD }
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, brick)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	Dress.parapet(b, TOP, 0.5, brick, rgb(120, 96, 84))
	-- 좌(-u) 이박사수학 문 + 중 해치 초밥&이자카야 + 우(+u) 개방 주차 통로 표현
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-3.55,
		0.65,
		0.14,
		2.48,
		brick,
		rgb(48, 38, 32),
		rgb(56, 50, 44)
	)
	Dress.box(F, "SubDoor", -4.75, 1.15, 0.14, 1.75, 2.25, 0.06, woodDark)
	-- 우측 주차 통로 어두운 리세스 + 좁은 우측 기둥
	Dress.box(F, "GarageBay", 3.1, 1.55, 0.1, 3.3, 3.1, 0.12, { color = rgb(36, 34, 34) })
	Dress.box(F, "GaragePier", 5.2, 1.7, 0.14, 1.1, 3.4, 0.14, brick)
	Dress.sign(F, -1.45, 2.94, 0.22, 4.3, 0.62, rgb(32, 26, 24), {
		{
			text = "해치 초밥&amp;이자카야",
			color = rgb(236, 224, 198),
			sy = 0.68,
			thick = 0.02,
		},
	})
	Dress.sign(F, -4.75, 5.2, 0.22, 2.15, 3.1, rgb(196, 136, 152), {
		{ text = "이박사수학", color = WHITE, y = 0.22, sy = 0.26, thick = 0.03 },
		{ text = "초·중·고 수학\n개인·소그룹", color = WHITE, y = 0.62, sy = 0.34 },
	})
	Dress.sign(F, 1.0, 2.25, 0.22, 0.45, 0.58, WHITE, {
		{ text = "해치", color = INK, sy = 0.56 },
	})
	for _, u in { -1.4, 1.5 } do
		Dress.window(
			F,
			u,
			5.2,
			1.65,
			1.4,
			{ frame = rgb(58, 52, 48), glass = rgb(58, 66, 72), cols = 2 }
		)
		Dress.window(
			F,
			u,
			8.4,
			1.65,
			1.4,
			{ frame = rgb(58, 52, 48), glass = rgb(58, 66, 72), cols = 2 }
		)
	end
	Dress.window(
		F,
		4.3,
		5.2,
		0.9,
		0.85,
		{ frame = rgb(58, 52, 48), glass = rgb(52, 60, 66), cols = 1 }
	)
end

-- 3. 강남1길 130: 단층 흰 타일 상가 '황해 수육'(어두운 차양 + 2베이 유리 + 좌측 창).
-- 근거: VyaSJm6tg7gBr4TboMLq8A(175°), Uviyhq7WUg8l-mfTOqXGdA(180°)
Gangnam1East["강남1길 130"] = function(model: Model)
	local whiteTile: Dress.Look = { color = rgb(232, 228, 222), family = "tile_large" }
	local darkTrim: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.5, whiteTile)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 4.25

	Dress.parapet(b, 3.5, TOP - 3.5, whiteTile, rgb(120, 122, 126))
	frontShopWall(
		F,
		h,
		3.5,
		hasShop,
		r0,
		r1,
		door,
		-1.8,
		h - 0.35,
		0.14,
		2.48,
		whiteTile,
		INK,
		rgb(44, 52, 58)
	)
	-- 좌(-u) 작은 사각 창 + 우측 황해 수육 어닝 및 간판
	Dress.window(F, -h + 1.85, 1.65, 2.4, 1.15, { frame = INK, glass = rgb(44, 52, 58), cols = 2 })
	Dress.awning(F, 2.1, 2.68, 7.6, 0.65, 0.38, rgb(32, 34, 38))
	Dress.sign(F, 0.6, 3.65, 0.22, 4.4, 0.82, nil, {
		{ text = "황해 수육", color = rgb(148, 124, 72), sy = 0.78, thick = 0.03 },
	})
	Dress.sign(F, 4.4, 3.22, 0.2, 2.5, 0.32, nil, {
		{ text = "소꼬리 · 스지 · 아롱사태", color = rgb(62, 62, 66), sy = 0.76 },
	})
	Dress.box(F, "RoofTrim", 0, TOP + 0.05, 0.16, b.W + 0.1, 0.1, 0.2, darkTrim)
end

-- 4. 강남1길 132: 3층 분홍·회색 화강석 상가(1층 붉은 천막·파사드 식당 + 2층 청색 창 + 3층 키키엔지니어링).
-- 근거: mR1lc2RuML7afe9zMW93mg(158°)
Gangnam1East["강남1길 132"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(176, 162, 160), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(186, 44, 46), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 2.8, 3.4, stone)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stairU0 = h - 2.6

	-- 동쪽 뒷부분(d=7.0..b.D, 강남1길 136 인접 좁은 골목)의 FillerE 를 0.16m 벽으로 후퇴시켜 통로 여유 확보
	if hasShop and r0 > -h + 0.05 then
		local oldFiller = b.folder:FindFirstChild("FillerE")
		if oldFiller then
			oldFiller:Destroy()
		end
		Dress.mass(F, "FillerE", -h, r0, 0, 3.4, 0, 7.0, stone)
		Dress.mass(F, "FillerERear", r0 - 0.16, r0, 0, 3.4, 7.0, b.D, stone)
		for _, child in b.folder:GetChildren() do
			if child.Name == "Side1F" and child:IsA("BasePart") then
				local rel = b.left.cf:PointToObjectSpace(child.Position) / SPM
				if math.abs(rel.Z) < 0.25 then
					child:Destroy()
				end
			end
		end
		Dress.wall(b.left, "Side1F", -b.left.width / 2 + 4.1, b.left.width / 2, 0, 3.4, 0.12, stone)
	end

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(128, 124, 126))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.3,
		stairU0 - 0.25,
		0.14,
		2.48,
		stone,
		rgb(120, 32, 34),
		rgb(52, 58, 62)
	)

	-- 1층 붉은 간판 판 + 적·황 줄무늬 차양(전화번호·판독불가 글자 제외)
	local sm, sw = (-h + 0.25 + stairU0 - 0.15) / 2, (stairU0 - 0.15) - (-h + 0.25)
	Dress.box(F, "RedFascia", sm, 3.15, 0.2, sw, 1.35, 0.14, redBand)
	Dress.awning(F, sm, 2.52, sw, 0.72, 0.42, rgb(192, 46, 42))
	Dress.sign(F, sm - 0.6, 2.15, 0.68, sw * 0.72, 0.36, rgb(178, 38, 40), {
		{ text = "봄! 미나리 메뉴", color = rgb(248, 224, 96), sy = 0.76, thick = 0.02 },
	})
	-- 2층 청색 창 + 3층 키키엔지니어링 간판(전화번호 제외) + 우측 계단탑
	Dress.window(
		F,
		sm,
		5.2,
		sw - 0.3,
		1.85,
		{ frame = rgb(58, 72, 78), glass = rgb(72, 128, 134), cols = 4 }
	)
	Dress.sign(F, sm, 7.65, 0.22, sw, 1.45, rgb(66, 98, 168), {
		{
			text = "키키엔지니어링",
			color = rgb(246, 206, 84),
			y = 0.32,
			sy = 0.42,
			thick = 0.03,
		},
		{ text = "주택전문 · 상가 · 공장 · 창고", color = WHITE, y = 0.74, sy = 0.28 },
	})
	Dress.window(F, (stairU0 + h) / 2, 6.2, 2.0, 5.4, {
		frame = rgb(56, 62, 68),
		glass = rgb(64, 92, 102),
		cols = 2,
		rows = 3,
	})
	Dress.plate(F, stairU0 - 0.1, "132")
end

-- 5. 강남1길 136: 3층 분홍·베이지 화강석 상가 '들풀 주막' + 좌 무지개 셔터.
-- 주: quarterTurn=1 로 b.front=서(1.0m 간극), 실제 도로 정면은 b.left=북(강남1길, 13.0m).
-- 북쪽 도로면에서 실내(ShopFloor)로 바로 출입 가능하게 열고, 서쪽(b.front)도 막지 않는다.
-- 근거: wksU9L4mT3lLokBZv_49ig(183°)
Gangnam1East["강남1길 136"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(194, 182, 178), family = "granite_panel" }
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop then safeOpen(model, {}) else safeOpen(model, { everything = true })
	if not b then
		return
	end
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local hn, TOP = N.width / 2, 10.2

	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		-- 북쪽 도로면(N) 쪽 실내 내벽(ShellSide/ShopLining)을 걷어 내어 도로에서 실내로 바로 진입 가능하게 한다.
		for _, d in model:GetChildren() do
			if not d:IsA("BasePart") then
				continue
			end
			if string.find(d.Name, "^ShellSide") or string.find(d.Name, "^ShopLining") then
				local rel = N.cf:PointToObjectSpace(d.Position) / SPM
				if rel.Z > -0.65 then
					d:Destroy()
				end
			end
		end
		-- 동측 FillerB(깊이 12m 바깥 1m 구간)만 메움
		if b.D > 12.05 then
			Dress.mass(b.front, "FillerB", -b.W / 2, b.W / 2, 0, 3.4, 12.0, b.D, stone)
		end
		local doorN = 1.6
		-- 키트 Entrance* 출입문을 좁은 서측 골목(b.front, 0.9m 간극)에서 실제 강남1길 북측 정면(N, 13.4m 도로)으로 이전한다.
		local oldDoorU = b.doorU or 0
		local oldDoorCF = b.front.cf * CFrame.new(oldDoorU * SPM, 0, 0)
		local newDoorCF = N.cf * CFrame.new(doorN * SPM, 0, 0)
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") then
				if string.find(d.Name, "^Entrance") then
					d.CFrame = newDoorCF * (oldDoorCF:Inverse() * d.CFrame)
				elseif string.find(d.Name, "^StorefrontCollider") then
					d:Destroy()
				end
			end
		end
		clearDoorAisle(model, N, doorN)
		Dress.wall(N, "NorthFront1F", -hn, hn, 0, 3.4, 0.14, stone, {
			{ u0 = -2.2, u1 = doorN - 0.95, v0 = 0.14, v1 = 2.48 },
			{ u0 = doorN - 0.95, u1 = doorN + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = doorN + 0.95, u1 = hn - 1.35, v0 = 0.14, v1 = 2.48 },
		})
		addFrontColliders(N, -hn, hn, doorN, 2.52, stone)
		glazing(N, -2.2, doorN - 0.95, 0.14, 2.48, 2, INK, rgb(56, 72, 68), false)
		glazing(N, doorN + 0.95, hn - 1.35, 0.14, 2.48, 2, INK, rgb(56, 72, 68), false)
		-- 서쪽(b.front, 132 인접 골목)은 외벽 + 충돌체로 깔끔하게 마감
		Dress.wall(b.front, "WestSide1F", -b.W / 2, b.W / 2, 0, 3.4, 0.14, stone)
		local wc = Dress.box(b.front, "WestCollider", 0, 1.7, 0.04, b.W, 3.4, 0.14, stone, true)
		wc.Transparency = 1
		wc.CastShadow = false
		wc.CanQuery = false
		Dress.wall(S, "South1F", -S.width / 2, S.width / 2, 0, 3.4, 0.12, stone)
		Dress.wall(E, "East1F", -E.width / 2, E.width / 2, 0, 3.4, 0.12, stone)
	else
		Dress.mass(N, "Ground1F", -hn, hn, 0, 3.4, 0, W.width, stone)
		glazing(N, -2.2, hn - 1.35, 0.14, 2.48, 4, INK, rgb(56, 72, 68), true)
	end

	Dress.mass(N, "UpperBody", -hn, hn, 3.4, TOP, 0, W.width, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(134, 128, 128))
	-- 좌(-u, 동측) 줄무늬 셔터 별도 점포
	local shU, shW = -hn + 1.85, 2.6
	Dress.box(
		N,
		"ShutterBase",
		shU,
		1.35,
		0.14,
		shW,
		2.55,
		0.06,
		{ color = rgb(224, 224, 222), material = METAL }
	)
	local stripes = { rgb(206, 62, 68), rgb(228, 178, 52), rgb(64, 146, 86), rgb(62, 114, 186) }
	for i, col in stripes do
		Dress.box(
			N,
			"ShutterStripe",
			shU,
			0.55 + (i - 1) * 0.52,
			0.18,
			shW - 0.08,
			0.12,
			0.02,
			{ color = col }
		)
	end
	-- 들풀 주막 흰 간판(전화번호 제외) + 우측 세로 간판
	Dress.sign(N, 1.4, 3.1, 0.24, 7.6, 1.28, WHITE, {
		{ text = "들  풀  주막", color = INK, sy = 0.62, thick = 0.03 },
	})
	Dress.sign(N, hn - 0.65, 2.8, 0.24, 1.15, 1.55, WHITE, {
		{ text = "들\n풀\n주막", color = INK, sy = 0.72, thick = 0.02 },
	})
	-- 2층 넓은 청색 창 + 3층 창
	Dress.window(
		N,
		0,
		5.25,
		N.width - 1.2,
		1.8,
		{ frame = rgb(212, 214, 218), glass = rgb(62, 108, 146), cols = 4 }
	)
	for _, u in { -3.4, 2.6 } do
		Dress.window(N, u, 8.45, 2.8, 1.45, { frame = WHITE, glass = rgb(68, 96, 118), cols = 2 })
	end
end

-- 6. 강남1길 140: 3층 검정 화강석 1층('LOGIN') + 상층 분홍 화강석·노란 패널 + 우측 벽돌·청유리 계단탑('풍경').
-- 근거: AABfcCb_HqF7TIdUUGQK3Q(164°)
Gangnam1East["강남1길 140"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local darkStone: Dress.Look = { color = rgb(44, 42, 42), family = "slate_stone" }
	local pinkStone: Dress.Look = { color = rgb(168, 152, 150), family = "granite_panel" }
	local brickDark: Dress.Look = { color = rgb(104, 88, 86), family = "brick_red" }
	local yellowAccent: Dress.Look = { color = rgb(228, 194, 44), material = METAL }
	local towerU0 = h - 3.3

	Dress.mass(F, "Ground1F", -h, h, 0, 3.6, 0, b.D, darkStone)
	Dress.mass(F, "UpperBody", -h, h, 3.6, TOP, 0, b.D, pinkStone)
	Dress.parapet(b, TOP, 0.5, pinkStone, rgb(92, 88, 90))
	-- 1층 좌·중 LOGIN 유리 점포 + 우측 풍경 현관
	glazing(F, -h + 0.4, towerU0 - 0.3, 0.14, 2.38, 4, INK, rgb(42, 48, 54), true)
	Dress.sign(F, -h + 1.8, 2.95, 0.22, 2.0, 0.55, rgb(212, 214, 218), {
		{ text = "LOGIN", color = rgb(72, 76, 82), sy = 0.66, thick = 0.02 },
	})
	glazing(F, towerU0 + 0.35, h - 0.35, 0.14, 2.55, 2, INK, rgb(44, 54, 62), true)
	Dress.sign(F, (towerU0 + h) / 2, 3.0, 0.22, 1.4, 0.36, nil, {
		{ text = "풍 경", color = rgb(224, 218, 208), sy = 0.72 },
	})
	Dress.plate(F, h - 0.45, "140")
	-- 우측 벽돌 테두리 + 청색 유리 계단탑 + 인접 노란 세로 패널
	Dress.box(F, "TowerFrame", (towerU0 + h) / 2, 6.9, 0.12, 3.25, 6.6, 0.14, brickDark)
	Dress.window(F, (towerU0 + h) / 2, 6.9, 2.1, 6.2, {
		frame = INK,
		glass = rgb(44, 86, 152),
		cols = 2,
		rows = 4,
		w = 0.2,
	})
	Dress.box(F, "YellowStripe", towerU0 - 0.7, 6.9, 0.12, 1.25, 6.4, 0.1, yellowAccent)
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.5, v, 2.4, 1.5, { frame = INK, glass = rgb(52, 88, 138), cols = 2 })
		Dress.window(F, -0.4, v, 2.1, 1.5, { frame = INK, glass = rgb(52, 88, 138), cols = 2 })
	end
end

-- 7 & 8. 강남1길 143 (2동 중복명!):
--   vw-095-015860 (남쪽 코너, GS25, intr=mart)
--   vw-094-015859 (북쪽 인접, 살아있네 아귀 + 스마트독서실, intr=restaurant)
-- 근거: i4hr4qOrCb5Kh3vM50aJ-A(359°), mtU_hzj7NHOn7fFAgvDImg(290°), j6BW6JUp_ghGmAmhScfRMw(293°)
local function build143_GS25(model: Model)
	local stucco: Dress.Look = { color = rgb(184, 184, 182), family = "painted_concrete" }
	local darkBase: Dress.Look = { color = rgb(38, 42, 48), family = "slate_stone" }
	local gsBlue: Dress.Look = { color = rgb(16, 126, 178), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 1.2, 3.4, darkBase)
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=S(200), R=E(110, 145-x 도로변 코너)
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stucco)
	Dress.parapet(b, TOP, 0.55, stucco, rgb(134, 136, 140))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.35,
		0.14,
		2.48,
		darkBase,
		INK,
		rgb(56, 68, 76)
	)
	-- 남쪽 정면 + 동쪽 코너면 연속 GS25 청록 띠간판
	Dress.box(F, "GSBandF", 0, 2.95, 0.2, b.W - 0.1, 0.66, 0.12, darkBase)
	Dress.box(F, "GSLineF", 0, 2.95, 0.27, b.W - 0.2, 0.14, 0.04, gsBlue)
	Dress.sign(F, -0.4, 2.95, 0.3, 2.4, 0.58, rgb(16, 126, 178), {
		{ text = "GS25", color = WHITE, sy = 0.78, thick = 0.03 },
	})
	-- 동쪽 코너면(R): GS25 간판 + 1층 유리 + 2층 대형 창 + 3층 발코니
	glazing(R, -hr + 0.35, hr - 0.35, 0.14, 2.48, 4, INK, rgb(56, 68, 76), true)
	Dress.box(R, "GSBandR", 0, 2.95, 0.2, R.width - 0.1, 0.66, 0.12, darkBase)
	Dress.box(R, "GSLineR", 0, 2.95, 0.27, R.width - 0.2, 0.14, 0.04, gsBlue)
	Dress.sign(R, 0, 2.95, 0.3, 2.4, 0.58, rgb(16, 126, 178), {
		{ text = "GS25", color = WHITE, sy = 0.78, thick = 0.03 },
	})
	for _, f in { F, R } do
		local fw = f.width
		Dress.window(f, 0, 5.15, fw - 1.2, 2.1, { frame = INK, glass = rgb(54, 72, 84), cols = 5 })
		for _, u in { -fw * 0.26, fw * 0.26 } do
			Dress.window(
				f,
				u,
				8.35,
				2.8,
				1.65,
				{ frame = WHITE, glass = rgb(62, 80, 92), cols = 2 }
			)
			julietRail(f, u, 7.45, 3.0, 0.92, rgb(212, 216, 220))
		end
	end
end

local function build143_Agwi(model: Model)
	local stone: Dress.Look = { color = rgb(164, 166, 170), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -2.2, 3.4, darkBase)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local towerU0 = h - 2.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(118, 120, 124))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.3,
		towerU0 - 0.25,
		0.14,
		2.45,
		darkBase,
		INK,
		rgb(44, 52, 58)
	)

	local sm, sw = (-h + 0.25 + towerU0 - 0.2) / 2, (towerU0 - 0.2) - (-h + 0.25)
	Dress.sign(F, sm, 2.96, 0.24, sw, 0.78, rgb(30, 32, 36), {
		{
			text = '<font color="#F04838">살아있네</font> <font color="#F2C844">아귀</font>',
			color = WHITE,
			sy = 0.68,
			thick = 0.03,
		},
	})
	-- 2층 스마트독서실(전화번호 제외) + 3층 짙은 셔터 테두리 창·발코니 + 우측(+u) 청색 유리 계단탑
	Dress.window(F, sm, 5.15, sw - 0.2, 1.65, { frame = INK, glass = rgb(54, 72, 86), cols = 4 })
	Dress.sign(F, sm, 5.3, 0.24, sw * 0.72, 0.44, rgb(46, 56, 74), {
		{ text = "스마트독서실", color = WHITE, sy = 0.74, thick = 0.02 },
	})
	for _, u in { -3.4, 0.7 } do
		Dress.box(F, "ShutterTrim", u, 8.35, 0.12, 3.3, 1.75, 0.06, darkBase)
		Dress.window(
			F,
			u,
			8.35,
			2.4,
			1.55,
			{ frame = WHITE, glass = rgb(62, 80, 92), cols = 2, w = 0.16 }
		)
		julietRail(F, u, 7.48, 2.6, 0.88, rgb(214, 218, 222))
	end
	Dress.window(F, (towerU0 + h) / 2, 6.6, 1.9, 6.4, {
		frame = INK,
		glass = rgb(54, 108, 152),
		cols = 2,
		rows = 4,
	})
	julietRail(F, sm, TOP + 0.5, sw, 0.75, rgb(172, 176, 180), nil, "RoofLattice")
end

Gangnam1East["강남1길 143"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 143"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if bid == "vw-095-015860" then
			build143_GS25(target)
		elseif bid == "vw-094-015859" then
			build143_Agwi(target)
		else
			-- 폴백: 남쪽 정면(GS25) 여부로 구분
			local body = target:FindFirstChild("Body") or target:FindFirstChild("ShopFloor")
			if body and body:IsA("BasePart") and body.Position.Z / SPM > 52 then
				build143_GS25(target)
			else
				build143_Agwi(target)
			end
		end
	end
end

-- 9. 강남1길 144: 2층 노출콘크리트 안동제자교회(우측 2층 돌출 곡면 유리창 + 현관 + 번호판 144).
-- 근거: i4hr4qOrCb5Kh3vM50aJ-A(190°)
Gangnam1East["강남1길 144"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.6
	local concrete: Dress.Look = { color = rgb(166, 166, 162), family = "painted_concrete" }
	local darkEntry: Dress.Look = { color = rgb(44, 42, 42), family = "slate_stone" }

	Dress.mass(F, "ChurchBody", -h, h, 0, TOP, 0, b.D, concrete)
	Dress.parapet(b, TOP, 0.55, concrete, rgb(122, 124, 126))
	-- 좌측(-u) 평면 콘크리트부 1·2층 창
	Dress.window(
		F,
		-h + 2.3,
		5.2,
		3.0,
		1.55,
		{ frame = rgb(52, 56, 62), glass = rgb(62, 86, 94), cols = 2 }
	)
	Dress.window(F, -h + 2.3, 1.6, 3.1, 1.6, { frame = INK, glass = rgb(44, 58, 66), cols = 2 })
	-- 우측(+u) 2층 돌출 반원·다각 커튼월 유리 + 1층 현관 및 안동제자교회 간판
	local bayMid, bayW = 1.65, 7.8
	Dress.box(F, "BayOverhang", bayMid, 5.35, 0.35, bayW, 3.4, 0.7, concrete)
	Dress.window(F, bayMid, 5.35, bayW - 0.5, 2.75, {
		frame = INK,
		glass = rgb(72, 108, 124),
		cols = 5,
		rows = 2,
		w = 0.72,
	})
	Dress.box(F, "EntryRecess", bayMid, 1.65, 0.14, bayW - 0.6, 3.1, 0.1, darkEntry)
	glazing(F, bayMid - 2.4, bayMid + 2.6, 0.14, 2.35, 3, INK, rgb(42, 54, 62), true)
	Dress.sign(F, bayMid + 0.5, 2.98, 0.24, 5.4, 0.72, rgb(34, 34, 38), {
		{ text = "안동제자교회", color = WHITE, sy = 0.72, thick = 0.03 },
	})
	Dress.plate(F, bayMid + bayW / 2 - 0.25, "144")
end

-- 10. 강남1길 150: 단층 연베이지 조립식 패널 건물(좌측 계단식 파라펫 + 철문·반원 차양 + 사각 창 2개).
-- 근거: WYpc-8cdw0_R0-ujU-Eltw(108°)
Gangnam1East["강남1길 150"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.6
	local panel: Dress.Look = { color = rgb(212, 210, 198), family = "painted_concrete" }
	local trim: Dress.Look = { color = rgb(40, 42, 46), material = METAL }

	Dress.mass(F, "PanelBody", -h, h, 0, TOP, 0, b.D, panel)
	Dress.box(F, "RoofFascia", 0, TOP + 0.12, -b.D / 2, b.W + 0.16, 0.24, b.D + 0.16, trim)
	-- 좌측(-u) 높게 올라간 파라펫 삼각 장식벽(도로뷰 확인)
	Dress.box(F, "LeftWingWall", -h + 0.16, TOP + 0.75, -b.D * 0.225, 0.26, 1.5, b.D * 0.45, panel)
	Dress.box(F, "LeftWingCap", -h + 0.16, TOP + 1.52, -b.D * 0.225, 0.3, 0.12, b.D * 0.47, trim)
	-- 중앙 철문 + 어두운 갈색 반원 차양 + 양옆 흰 창 2개
	Dress.box(
		F,
		"SteelDoor",
		-1.45,
		1.05,
		0.12,
		1.15,
		2.1,
		0.06,
		{ color = rgb(164, 166, 168), material = METAL }
	)
	Dress.awning(F, -1.45, 2.38, 2.7, 0.65, 0.35, rgb(64, 48, 42))
	Dress.window(F, -4.1, 1.85, 1.45, 1.05, { frame = WHITE, glass = rgb(54, 66, 72), cols = 2 })
	Dress.window(F, 3.6, 1.85, 1.55, 1.05, { frame = WHITE, glass = rgb(54, 66, 72), cols = 2 })
	-- 패널 세로 몰딩
	for _, u in { -h + 0.2, 0.4, h - 0.2 } do
		Dress.box(F, "PanelMullion", u, TOP / 2, 0.08, 0.1, TOP, 0.08, trim)
	end
end

-- 11. 강남1길 133-3: 2층 흰 타일·회색 띠 + 짙은 금속 박공지붕 'Seafood Restaurant 바다'.
-- 근거: fEFyMY4eNuV4XvrDtWXgrA(275°)
Gangnam1East["강남1길 133-3"] = function(model: Model)
	local tile: Dress.Look = { color = rgb(222, 220, 216), family = "tile_large" }
	local bandGray: Dress.Look = { color = rgb(126, 128, 132), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -1.8, 3.4, tile)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 6.8

	Dress.mass(F, "Upper2F", -h + 0.35, h - 0.35, 3.4, TOP, 0.6, b.D, tile)
	Dress.box(F, "MidBand", 0, 3.65, 0.16, b.W, 0.45, 0.14, bandGray)
	Dress.box(F, "RoofCap", 0, TOP + 0.55, -b.D / 2, b.W - 0.4, 1.1, b.D - 0.4, roofDark)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-3.3,
		h - 0.4,
		0.14,
		2.42,
		tile,
		INK,
		rgb(48, 58, 64)
	)
	-- 좌측(-u) 흰 타일 벽 + 작은 백색 셔터창, 중·우측 회색 차양 + '바다' 간판
	Dress.box(F, "LeftHatch", -h + 1.35, 1.3, 0.14, 1.5, 0.95, 0.06, { color = rgb(232, 232, 228) })
	Dress.awning(F, -1.4, 2.65, 3.8, 0.68, 0.34, rgb(66, 64, 68))
	Dress.awning(F, 3.1, 2.65, 4.4, 0.68, 0.34, rgb(66, 64, 68))
	Dress.sign(F, -1.5, 3.22, 0.24, 2.2, 0.74, rgb(234, 234, 232), {
		{ text = "바다", color = INK, sy = 0.72, thick = 0.03 },
	})
	for _, u in { -2.2, 2.2 } do
		Dress.window(
			F,
			u,
			5.15,
			2.1,
			1.25,
			{ frame = rgb(58, 60, 64), glass = rgb(58, 72, 82), cols = 2 }
		)
	end
end

-- 12. 강남1길 133-4: 33.7m 대형 2층 코너 상가 '일곡빌딩' (bb.q CHICKEN & BEER + 상단 노란 루버).
-- 근거: d3QnQrYAnGZGmRo3IKm3VA(96°·130°), fEFyMY4eNuV4XvrDtWXgrA(96°)
Gangnam1East["강남1길 133-4"] = function(model: Model)
	local darkBase: Dress.Look = { color = rgb(44, 46, 52), family = "slate_stone" }
	local upperGray: Dress.Look = { color = rgb(146, 148, 150), family = "granite_panel" }
	local yellowLouver: Dress.Look = { color = rgb(188, 174, 48), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 8.4, 3.6, darkBase)
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=W(290), R=S(200 코너면)
	local h, hr, TOP = b.W / 2, R.width / 2, 7.6

	Dress.mass(F, "Upper2F", -h, h, 3.6, TOP, 0, b.D, upperGray)
	Dress.parapet(b, TOP, 0.65, upperGray, rgb(64, 66, 70))
	-- 옥상 중앙 돌출 지붕 매스 + 특징적인 상단 노란 가로 루버 밴드
	Dress.mass(
		F,
		"RoofMonitor",
		-h * 0.45,
		h * 0.45,
		TOP + 0.5,
		TOP + 1.9,
		2.2,
		b.D - 2.2,
		darkBase
	)
	for i = 0, 2 do
		local lv = TOP - 0.1 + i * 0.34
		Dress.box(F, "YellowLouverF", 0, lv, 0.22, b.W + 0.1, 0.11, 0.12, yellowLouver)
		Dress.box(R, "YellowLouverR", 0, lv, 0.22, R.width + 0.1, 0.11, 0.12, yellowLouver)
	end
	-- 1층 정면: 실내([r0, r1] = 남측 bb.q 구간)는 투명 유리+출입문, 북측(일곡빌딩)은 불투명 유리
	frontShopWall(
		F,
		h,
		3.6,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.6,
		h - 0.6,
		0.14,
		2.55,
		darkBase,
		INK,
		rgb(48, 56, 64)
	)
	Dress.sign(F, -h + 4.8, 3.05, 0.22, 3.4, 0.58, nil, {
		{ text = "일곡빌딩", color = rgb(212, 214, 218), sy = 0.68 },
	})
	Dress.sign(F, 8.2, 3.08, 0.24, 11.5, 0.84, rgb(32, 34, 38), {
		{
			text = '<font color="#D63238">bb·q</font> CHICKEN &amp; BEER',
			color = WHITE,
			sy = 0.66,
			thick = 0.03,
		},
	})
	-- 2층 연속 대형 가로 창
	for _, u in { -10.5, -1.0, 9.2 } do
		Dress.window(F, u, 5.4, 8.6, 1.85, { frame = INK, glass = rgb(66, 86, 98), cols = 4 })
	end
	-- 남쪽 코너면(R): bb.q 간판 + 유리 + 2층 바바복싱 간판(전화번호 제외)
	glazing(R, -hr + 0.5, hr - 0.5, 0.14, 2.55, 4, INK, rgb(48, 56, 64), true)
	Dress.sign(R, 0, 3.08, 0.24, R.width - 1.4, 0.82, rgb(32, 34, 38), {
		{
			text = '<font color="#D63238">bb·q</font> CHICKEN &amp; BEER',
			color = WHITE,
			sy = 0.66,
			thick = 0.03,
		},
	})
	Dress.window(R, 0, 5.4, R.width - 1.6, 1.85, { frame = INK, glass = rgb(66, 86, 98), cols = 4 })
	Dress.sign(R, 0, 5.75, 0.22, 4.6, 0.72, rgb(38, 66, 128), {
		{ text = "바바복싱", color = WHITE, sy = 0.74, thick = 0.03 },
	})
end

-- 13. 강남1길 133-5: 단층 숯불구이 식당 '이태백 숯불구이'(옥상 검정 세로 난간 간판대 + 목재 처마·난간).
-- 근거: d3QnQrYAnGZGmRo3IKm3VA(288°)
Gangnam1East["강남1길 133-5"] = function(model: Model)
	local darkWall: Dress.Look = { color = rgb(54, 48, 46), family = "slate_stone" }
	local wood: Dress.Look = { color = rgb(138, 86, 52), material = WOOD }
	local b, hasShop, r0, r1, door = openGround(model, -0.6, 3.4, darkWall)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.55

	Dress.parapet(b, TOP, 0.35, darkWall, rgb(46, 44, 44))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.35,
		0.16,
		2.48,
		darkWall,
		rgb(92, 56, 38),
		rgb(52, 54, 52)
	)
	-- 목재 기둥 + 처마 + 출입문 옆 빨간 메뉴 배너(전화번호 제외)
	Dress.box(F, "WoodCanopy", 0, 2.68, 0.35, b.W + 0.1, 0.22, 0.75, wood)
	Dress.sign(F, door, 2.62, 0.75, 2.5, 0.38, rgb(168, 36, 42), {
		{ text = "LA갈비 · 돼지갈비", color = WHITE, sy = 0.74, thick = 0.02 },
	})
	-- 옥상 검은 세로 창살 프레임(1파트 용접) + '이태백 숯불구이' 간판
	julietRail(F, 0, TOP + 0.35, b.W - 0.3, 1.55, rgb(32, 34, 38), 0.14, "RoofLattice")
	Dress.sign(F, 0, TOP + 1.15, 0.24, 7.6, 1.12, nil, {
		{
			text = '이태백 <font color="#E64032">숯불</font><font color="#F2C838">구이</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.04,
		},
	})
	-- 앞 목재 난간(출입문 양옆, 통로 확보)
	if door - 1.15 - (-h + 0.4) > 0.6 then
		julietRail(
			F,
			(-h + 0.4 + door - 1.15) / 2,
			0.05,
			(door - 1.15) - (-h + 0.4),
			0.78,
			rgb(124, 74, 44),
			0.48,
			"PorchRail"
		)
	end
	if h - 0.4 - (door + 1.15) > 0.6 then
		julietRail(
			F,
			(door + 1.15 + h - 0.4) / 2,
			0.05,
			(h - 0.4) - (door + 1.15),
			0.78,
			rgb(124, 74, 44),
			0.48,
			"PorchRail"
		)
	end
end

-- 14. 강남1길 133-9: 3층 회색 석재 상가(1층 좌 '후니고래' + 우 분홍 '에스헤어', 2·3층 어닝 창, 옥상 프레임).
-- 근거: El6C-G8ibLe0AzryriTy7g(300°)
Gangnam1East["강남1길 133-9"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(146, 144, 142), family = "granite_panel" }
	local pink: Dress.Look = { color = rgb(232, 156, 174), material = Enum.Material.SmoothPlastic }
	local towerU0 = h - 1.85

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(78, 78, 82))
	julietRail(F, 0, TOP + 0.45, b.W - 0.4, 0.9, rgb(42, 44, 48), 0.14, "RoofLattice")
	-- 좌(-u) 후니고래 흰 간판 + 유리
	local split = -0.75
	glazing(F, -h + 0.35, split - 0.2, 0.14, 2.38, 3, WHITE, rgb(58, 74, 88), true)
	Dress.sign(
		F,
		(-h + 0.3 + split - 0.1) / 2,
		2.94,
		0.24,
		(split - 0.1) - (-h + 0.3),
		0.72,
		WHITE,
		{
			{ text = "후니고래", color = rgb(36, 76, 152), sy = 0.7, thick = 0.03 },
		}
	)
	-- 우(+u) 에스헤어 분홍 외장 + 간판
	Dress.box(F, "PinkTrim", (split + towerU0) / 2, 1.5, 0.14, towerU0 - split, 3.0, 0.1, pink)
	glazing(F, split + 0.3, towerU0 - 0.3, 0.14, 2.35, 3, rgb(236, 168, 184), rgb(64, 58, 66), true)
	Dress.sign(
		F,
		(split + towerU0) / 2,
		2.94,
		0.24,
		towerU0 - split - 0.15,
		0.72,
		rgb(238, 168, 184),
		{
			{ text = "에스헤어", color = rgb(138, 34, 72), sy = 0.7, thick = 0.03 },
		}
	)
	-- 2·3층 창 + 짙은 차양 + 우측 발코니 + 계단탑
	for _, v in { 5.2, 8.4 } do
		Dress.window(
			F,
			-3.5,
			v,
			2.4,
			1.45,
			{ frame = rgb(52, 58, 60), glass = rgb(56, 76, 84), cols = 2 }
		)
		Dress.awning(F, -3.5, v + 0.92, 2.6, 0.48, 0.24, rgb(44, 46, 50))
		Dress.window(
			F,
			1.2,
			v,
			3.2,
			1.55,
			{ frame = rgb(52, 58, 60), glass = rgb(56, 76, 84), cols = 3 }
		)
		Dress.awning(F, 1.2, v + 0.96, 3.4, 0.48, 0.24, rgb(44, 46, 50))
	end
	julietRail(F, 1.2, 7.55, 3.3, 0.9, rgb(44, 48, 50))
	Dress.window(F, (towerU0 + h) / 2, 6.4, 1.35, 6.2, {
		frame = INK,
		glass = rgb(58, 96, 134),
		cols = 1,
		rows = 4,
	})
end

-- 15. 강남1길 133-11: 회색 석재 상가(1층 검정 파사드 '옐로슈가'·'MAC', 우측 청유리 계단탑, 옥상 난간 프레임).
-- 근거: I3wcBAqUKVop_EBc3BM9fg(284°), homCX0ovCECCWZ6R6I6Htg(275°)
Gangnam1East["강남1길 133-11"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 11.2
	local stone: Dress.Look = { color = rgb(148, 146, 144), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local towerU0 = h - 2.35

	Dress.mass(F, "Ground1F", -h, h, 0, 3.5, 0, b.D, darkBase)
	Dress.mass(F, "UpperBody", -h, h, 3.5, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(78, 78, 82))
	julietRail(F, -1.0, TOP + 0.45, b.W - 2.6, 0.92, rgb(44, 46, 50), 0.14, "RoofLattice")
	-- 1층 검정 파사드 + '옐로슈가' 노란 로고판 + 'MAC' 흰 글자 + 유리
	glazing(F, -h + 0.4, towerU0 - 0.35, 0.14, 2.42, 4, INK, rgb(48, 52, 56), true)
	Dress.sign(F, -3.4, 2.98, 0.24, 2.1, 0.52, rgb(232, 202, 56), {
		{ text = "옐로슈가", color = INK, sy = 0.7, thick = 0.03 },
	})
	Dress.sign(F, 0.8, 2.98, 0.24, 2.6, 0.68, nil, {
		{ text = "MAC", color = WHITE, sy = 0.78, thick = 0.03 },
	})
	-- 2·3층 창 + 짙은 차양 + 발코니 + 우측 청유리 계단탑
	for _, v in { 5.4, 8.9 } do
		Dress.window(F, -3.5, v, 2.5, 1.5, { frame = INK, glass = rgb(54, 72, 82), cols = 2 })
		Dress.awning(F, -3.5, v + 0.94, 2.7, 0.45, 0.22, rgb(42, 44, 48))
		Dress.window(F, 0.85, v, 3.2, 1.6, { frame = INK, glass = rgb(54, 72, 82), cols = 3 })
		Dress.awning(F, 0.85, v + 0.98, 3.4, 0.45, 0.22, rgb(42, 44, 48))
	end
	julietRail(F, 0.85, 8.0, 3.3, 0.9, rgb(44, 48, 52))
	Dress.window(F, (towerU0 + h) / 2, 6.4, 1.75, 7.6, {
		frame = rgb(56, 60, 66),
		glass = rgb(52, 108, 154),
		cols = 2,
		rows = 4,
	})
end

-- 16. 강남1길 133-13: 3층 베이지 석재 상가(1층 '강남노래연습장' + 좌측 흰 셔터 차고 + 우측 출입문).
-- 근거: homCX0ovCECCWZ6R6I6Htg(275°·303°)
Gangnam1East["강남1길 133-13"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(184, 174, 166), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 42, 42), family = "slate_stone" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(124, 118, 114))
	-- 1층 어두운 띠간판 '강남노래연습장' + 좌측 흰 셔터 + 우측 유리 출입구
	Dress.box(F, "ShopBand", 0, 2.95, 0.16, b.W - 0.1, 0.86, 0.12, darkBase)
	Dress.sign(F, 0.2, 2.95, 0.26, b.W - 0.8, 0.72, rgb(146, 140, 134), {
		{ text = "강남노래연습장", color = INK, sy = 0.72, thick = 0.03 },
	})
	Dress.box(
		F,
		"ShutterDoor",
		-2.35,
		1.2,
		0.14,
		3.6,
		2.35,
		0.06,
		{ color = rgb(230, 228, 224), material = METAL }
	)
	glazing(F, 0.6, h - 0.45, 0.14, 2.42, 3, INK, rgb(42, 52, 60), true)
	-- 2층 짙은 반사유리 띠창 + 3층 창
	Dress.window(F, 0, 5.15, b.W - 0.9, 1.8, { frame = INK, glass = rgb(44, 58, 68), cols = 4 })
	Dress.window(F, 0, 8.35, b.W - 1.4, 1.5, { frame = INK, glass = rgb(52, 68, 78), cols = 3 })
end

-- 17. 강남1길 133-16: 대형 단층 안동한우 전문점 '금강옥'(나무 판벽 + 흰 사이딩 + 기와 박공 현관 처마).
-- 근거: I3wcBAqUKVop_EBc3BM9fg(99°)
Gangnam1East["강남1길 133-16"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(232, 228, 220), family = "painted_concrete" }
	local woodWall: Dress.Look = { color = rgb(146, 108, 72), material = WOOD }
	local tileRoof: Dress.Look = { color = rgb(52, 54, 60), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, 2.6, 3.4, siding)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 5.4

	Dress.mass(F, "HighFrieze", -h, h, 3.4, TOP, 0, b.D, siding)
	Dress.parapet(b, TOP, 0.35, siding, rgb(64, 58, 52))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.8,
		h - 0.8,
		0.14,
		2.48,
		siding,
		rgb(62, 48, 38),
		rgb(52, 62, 64)
	)
	-- 상단 나무 판벽 간판대 + 큰 글씨 '금강옥'
	Dress.box(F, "WoodFrieze", 0, 4.45, 0.16, 13.6, 1.55, 0.12, woodWall)
	Dress.sign(F, 0, 4.45, 0.28, 10.4, 1.25, nil, {
		{ text = "금 강 옥", color = rgb(36, 26, 20), sy = 0.82, thick = 0.04 },
	})
	-- 출입문 위 전통 한옥 기와 박공 처마(컴팩트 돌출, 출입문 중앙 정렬)
	Dress.box(F, "PorticoRoof", door, 3.12, 0.42, 4.2, 0.24, 0.85, tileRoof)
	local porticoFace: Dress.Face = {
		cf = F.cf * CFrame.new(door * SPM, 0, 0.78 * SPM),
		width = 4.0,
		parent = F.parent,
	}
	Dress.gable(porticoFace, "PorticoGable", 3.24, 4.0, 0.85, 0.72, tileRoof)
	Dress.sign(F, door, 2.75, 0.62, 3.1, 0.36, rgb(74, 52, 36), {
		{ text = "안동한우전문점", color = WHITE, sy = 0.74, thick = 0.02 },
	})
end

-- 18. 강남1길 133-17: 3층 베이지 석재 상가 '스시 고타야' + 우측 청유리 계단탑 + 옥상 펜트하우스.
-- 근거: doMSPX4Ac5Jblr-WBamImQ(277°)
Gangnam1East["강남1길 133-17"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(186, 174, 166), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -0.8, 3.4, darkBase)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local towerU0 = h - 2.15

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(126, 120, 118))
	Dress.mass(F, "RoofPent", -h + 0.6, towerU0 - 0.4, TOP, TOP + 1.5, 1.8, 6.2, stone)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		towerU0 - 0.3,
		0.14,
		2.45,
		darkBase,
		INK,
		rgb(48, 62, 68)
	)

	local sm, sw = (-h + 0.3 + towerU0 - 0.25) / 2, (towerU0 - 0.25) - (-h + 0.3)
	Dress.sign(F, sm, 2.94, 0.24, sw, 0.68, rgb(42, 42, 46), {
		{ text = "스시 고타야", color = rgb(242, 236, 224), sy = 0.68, thick = 0.03 },
	})
	for _, v in { 5.2, 8.35 } do
		Dress.window(
			F,
			-3.0,
			v,
			2.7,
			1.45,
			{ frame = rgb(62, 66, 72), glass = rgb(66, 98, 122), cols = 2 }
		)
		Dress.window(
			F,
			0.9,
			v,
			2.7,
			1.45,
			{ frame = rgb(62, 66, 72), glass = rgb(66, 98, 122), cols = 2 }
		)
	end
	Dress.window(F, (towerU0 + h) / 2, 6.5, 1.65, 6.8, {
		frame = INK,
		glass = rgb(52, 104, 146),
		cols = 2,
		rows = 4,
	})
end

-- 19. 강남1길 133-19: 3층 회색 석재 상가 '서가참치'(1층 나무 루버·남색 간판 + 2층 피부관리 + 3층 창).
-- 근거: Tv8rXgyypmH2BZ7g6P-6Rg(262°·290°)
Gangnam1East["강남1길 133-19"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(168, 170, 172), family = "granite_panel" }
	local wood: Dress.Look = { color = rgb(124, 82, 48), material = WOOD }
	local b, hasShop, r0, r1, door = openGround(model, -2.4, 3.4, wood)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(124, 126, 130))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.4,
		h - 0.4,
		0.14,
		2.45,
		wood,
		rgb(68, 46, 32),
		rgb(44, 52, 58)
	)
	Dress.box(F, "WoodCanopy", 0, 2.58, 0.28, b.W - 0.3, 0.24, 0.55, wood)
	Dress.sign(F, -0.5, 3.12, 0.24, 5.4, 0.78, rgb(40, 56, 86), {
		{ text = "서가참치", color = WHITE, sy = 0.72, thick = 0.03 },
	})
	-- 2층 창 + 피부관리 시트(전화번호 제외) + 3층 대형 창
	Dress.window(F, 0, 5.25, b.W - 1.2, 1.85, { frame = INK, glass = rgb(52, 68, 78), cols = 4 })
	Dress.sign(F, -2.6, 5.25, 0.22, 3.4, 1.15, WHITE, {
		{ text = "피부관리", color = rgb(52, 56, 62), sy = 0.52, thick = 0.02 },
	})
	Dress.window(
		F,
		0,
		8.45,
		b.W - 1.2,
		1.65,
		{ frame = rgb(58, 64, 68), glass = rgb(62, 102, 108), cols = 4 }
	)
end

-- 20 & 21. 강남1길 133-20 (2동 중복명 — 쌍둥이 3층 베이지 석재+적·회색 세로띠 건물!):
--   vw-350-047322 (북측, '돌소갈비', intr=restaurant)
--   vw-349-047323 (남측, '부광감자탕', intr=None)
-- 근거: GR6qFYZAW6LEioZCIxkBnA(105°), doMSPX4Ac5Jblr-WBamImQ(105°), Tv8rXgyypmH2BZ7g6P-6Rg(100°)
local function build133_20_Twin(
	model: Model,
	shopName: string,
	accentColor: Color3,
	useInterior: boolean
)
	local stone: Dress.Look = { color = rgb(198, 190, 178), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 44, 48), family = "slate_stone" }
	local redStripe: Dress.Look = { color = rgb(156, 86, 72), family = "brick_red" }
	local b: Dress.Building?, hasShop: boolean, r0: number, r1: number, door: number
	if useInterior then
		b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, darkBase)
	else
		b = safeOpen(model, { everything = true }, Vector3.new(-0.93, 0, -0.36))
		hasShop, r0, r1, door = false, 0, 0, 0
	end
	if not b then
		return
	end
	local F = if useInterior then b.front else faceToward(b, Vector3.new(-0.93, 0, -0.36))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, TOP = fw / 2, 10.4

	if not useInterior then
		Dress.mass(F, "Ground1F", -h, h, 0, 3.4, 0, fd, darkBase)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, fd, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(58, 60, 64))
	-- 옥상 검정 파고라 프레임(1파트 용접)
	julietRail(F, 0, TOP + 0.45, fw - 0.5, 0.85, rgb(38, 40, 44), 0.14, "RoofLattice")
	-- 양쪽 모서리 적벽돌·차콜 세로 장식띠(쌍둥이 건물 특징)
	for _, s in { -1, 1 } do
		Dress.box(F, "CornerDark", s * (h - 0.28), 6.9, 0.12, 0.52, 7.0, 0.1, darkBase)
		Dress.box(F, "CornerRed", s * (h - 0.82), 6.9, 0.12, 0.52, 7.0, 0.1, redStripe)
	end
	-- 1층 상가 전면 + 간판(전화번호 제외)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.55,
		h - 0.55,
		0.14,
		2.48,
		darkBase,
		INK,
		rgb(48, 56, 62)
	)
	Dress.sign(F, 0, 2.98, 0.24, fw - 1.6, 0.68, rgb(38, 38, 42), {
		{ text = shopName, color = accentColor, sy = 0.72, thick = 0.03 },
	})
	-- 2·3층 좌우 발코니 창 + 중앙 작은 세로 창 + 발코니 수평 난간
	for _, v in { 5.25, 8.45 } do
		for _, u in { -2.4, 2.4 } do
			Dress.window(F, u, v, 3.1, 1.8, { frame = INK, glass = rgb(52, 72, 82), cols = 2 })
			julietRail(F, u, v - 0.88, 3.2, 0.9, rgb(44, 46, 50))
		end
		Dress.window(F, 0, v, 0.7, 1.3, { frame = INK, glass = rgb(52, 70, 80), cols = 1 })
	end
end

Gangnam1East["강남1길 133-20"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 133-20"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if
			bid == "vw-350-047322"
			or (bid ~= "vw-349-047323" and target:FindFirstChild("ShopFloor") ~= nil)
		then
			build133_20_Twin(target, "돌소갈비", rgb(238, 224, 186), true)
		else
			build133_20_Twin(target, "부광감자탕", rgb(238, 92, 72), false)
		end
	end
end

-- 22 & 23. 강남1길 133-26 (2동 중복명!):
--   vw-351-047323 (남측 단층 주차 캐노피·창고 별관)
--   vw-352-014317 (북측 3층 코너 'z:in window' 쇼룸)
-- 근거: Tv8rXgyypmH2BZ7g6P-6Rg(100°), AhFRx4MnvqGELvGrgOZM7g(172°·210°)
local function build133_26_Annex(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.98, 0, -0.15))
	if not b then
		return
	end
	local F = faceToward(b, Vector3.new(-0.98, 0, -0.15))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h = fw / 2
	local wall: Dress.Look = { color = rgb(198, 200, 198), family = "painted_concrete" }
	local steel: Dress.Look = { color = rgb(44, 48, 52), material = METAL }

	-- 뒤쪽 절반은 단층 창고/관리동, 앞쪽은 철골 주차장 캐노피 + 초록 철망 울타리
	Dress.mass(F, "RearShed", -h + 0.3, h - 0.3, 0, 3.2, fd * 0.48, fd, wall)
	Dress.box(F, "CarportRoof", 0, 2.78, -fd * 0.24, fw - 0.6, 0.14, fd * 0.48, steel)
	for _, u in { -h + 0.8, 0, h - 0.8 } do
		Dress.box(F, "CarportPost", u, 1.38, -0.35, 0.14, 2.76, 0.14, steel, true)
	end
	julietRail(F, -h + 3.2, 0.05, 5.4, 1.15, rgb(46, 136, 78), 0.15, "LotFence")
end

local function build133_26_Zin(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=N(009), R=W(279 코너면)
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2
	local blackGranite: Dress.Look = { color = rgb(30, 32, 36), family = "slate_stone" }
	local lightStone: Dress.Look = { color = rgb(194, 194, 192), family = "granite_panel" }
	local redStrip: Dress.Look = { color = rgb(168, 40, 48), material = METAL }

	Dress.mass(F, "Ground1F", -h, h, 0, 3.6, 0, b.D, blackGranite)
	Dress.mass(F, "UpperBody", -h, h, 3.6, TOP, 0, b.D, lightStone)
	Dress.parapet(b, TOP, 0.5, lightStone, rgb(126, 128, 132))
	-- 1층 북·서 코너 랩 검정 화강석 + 'z:in window' + 대형 쇼룸 유리 + 붉은 포인트 바
	glazing(F, -h + 0.5, h - 0.5, 0.14, 2.48, 5, INK, rgb(46, 58, 66), true)
	Dress.sign(F, 2.8, 3.05, 0.24, 6.2, 0.72, nil, {
		{ text = "z:in window", color = WHITE, sy = 0.76, thick = 0.03 },
	})
	Dress.box(F, "RedBarF", 2.8, 2.52, 0.2, 4.8, 0.1, 0.08, redStrip)
	glazing(R, -hr + 0.5, hr - 0.5, 0.14, 2.48, 3, INK, rgb(46, 58, 66), true)
	Dress.sign(R, -1.2, 3.05, 0.24, 4.6, 0.68, nil, {
		{ text = "z:in window", color = WHITE, sy = 0.74, thick = 0.03 },
	})
	-- 2층 연속 청록 커튼월 + 3층 연회색 석재 창(양 코너면)
	Dress.window(
		F,
		0,
		5.15,
		b.W - 0.8,
		2.15,
		{ frame = rgb(62, 74, 78), glass = rgb(88, 148, 152), cols = 5 }
	)
	Dress.window(
		R,
		0,
		5.15,
		R.width - 0.8,
		2.15,
		{ frame = rgb(62, 74, 78), glass = rgb(88, 148, 152), cols = 3 }
	)
	Dress.window(
		F,
		0,
		8.45,
		b.W - 1.2,
		1.85,
		{ frame = rgb(72, 82, 86), glass = rgb(82, 138, 142), cols = 5 }
	)
	Dress.window(
		R,
		0,
		8.45,
		R.width - 1.2,
		1.85,
		{ frame = rgb(72, 82, 86), glass = rgb(82, 138, 142), cols = 3 }
	)
end

Gangnam1East["강남1길 133-26"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 133-26"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if bid == "vw-351-047323" then
			build133_26_Annex(target)
		elseif bid == "vw-352-014317" then
			build133_26_Zin(target)
		else
			local body = target:FindFirstChild("Body")
			if body and body:IsA("BasePart") and body.Size.Y / SPM < 5.0 then
				build133_26_Annex(target)
			else
				build133_26_Zin(target)
			end
		end
	end
end

-- 24. 강남1길 133-32: 2층 연회색 석재 코너 식당 '1975 팔각정'(와인색 띠간판 + 2층 대형 유리창).
-- 근거: nZX6de-zX3jbfQMWsGnjQw(352°)
Gangnam1East["강남1길 133-32"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(196, 194, 190), family = "granite_panel" }
	local wine: Dress.Look = { color = rgb(72, 34, 38), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -2.8, 3.4, stone)
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=S(173), L=W(263 코너면)
	local h, hl, TOP = b.W / 2, L.width / 2, 7.6

	-- 북측 뒷면(강남5길 15 출입문 u=-2.16 인접): FillerB 를 분할하고 d=10.6..10.8(문 바깥 2.72m)로 후퇴한
	-- 개방 통로 알코브를 만들어 강남5길 15 출입문이 100% 통과 가능하도록 비운다.
	if hasShop and b.D > 12.05 then
		local oldFillerB = b.folder:FindFirstChild("FillerB")
		if oldFillerB then
			oldFillerB:Destroy()
		end
		local alcL, alcR = -4.2, -0.1
		Dress.mass(F, "FillerB_W", r0, alcL, 0, 3.4, 12.0, b.D, stone)
		Dress.mass(F, "FillerB_E", alcR, r1, 0, 3.4, 12.0, b.D, stone)
		Dress.mass(F, "AlcoveBack", alcL, alcR, 0, 3.4, 10.6, 10.8, stone)
		Dress.mass(F, "AlcoveSideW", alcL - 0.16, alcL, 0, 3.4, 10.6, 12.0, stone)
		Dress.mass(F, "AlcoveSideE", alcR, alcR + 0.16, 0, 3.4, 10.6, 12.0, stone)
		-- 알코브 구간(u∈[-4.35, 0.05], d>10.35)의 뒷내벽 라이닝·가구 정리
		local liningB = model:FindFirstChild("ShopLiningBack")
		if liningB then
			liningB:Destroy()
		end
		for _, d in model:GetDescendants() do
			if d:IsDescendantOf(b.folder) or not d:IsA("BasePart") then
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
			local rel = F.cf:ToObjectSpace(d.CFrame)
			local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
			local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
			local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
			local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
			local pos = rel.Position / SPM
			if pos.X + hx > alcL - 0.15 and pos.X - hx < alcR + 0.15 and pos.Z - hz < -10.35 then
				d:Destroy()
			end
		end
		-- 뒷면(B) 외벽 Side1F 도 알코브(u_B = -u_F ∈ [0.1, 4.2])만 비우고 좌우만 마감
		for _, child in b.folder:GetChildren() do
			if child.Name == "Side1F" and child:IsA("BasePart") then
				local rel = b.back.cf:PointToObjectSpace(child.Position) / SPM
				if math.abs(rel.Z) < 0.25 then
					child:Destroy()
				end
			end
		end
		Dress.wall(b.back, "Side1F", -b.back.width / 2, b.back.width / 2, 0, 3.4, 0.12, stone, {
			{ u0 = -alcR, u1 = -alcL, v0 = 0, v1 = 3.4 },
		})
	end

	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(124, 126, 130))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.5,
		h - 0.5,
		0.14,
		2.48,
		stone,
		rgb(58, 42, 40),
		rgb(46, 52, 56)
	)
	-- 와인색 1층 띠간판(남·서 코너 랩) + '1975 팔각정' 팔각 느낌 명판(전화번호 제외)
	Dress.box(F, "WineBandF", 0, 3.05, 0.2, b.W + 0.08, 0.96, 0.14, wine)
	Dress.sign(F, -0.6, 3.05, 0.3, 2.4, 1.05, rgb(236, 226, 206), {
		{ text = "1975", color = rgb(72, 34, 38), y = 0.24, sy = 0.24 },
		{ text = "팔각정", color = rgb(72, 34, 38), y = 0.64, sy = 0.46, thick = 0.03 },
	})
	Dress.sign(F, -4.6, 3.05, 0.29, 4.6, 0.7, nil, {
		{ text = "닭불고기\n석쇠구이전문점", color = rgb(242, 234, 218), sy = 0.66 },
	})
	Dress.window(
		F,
		0,
		5.45,
		b.W - 1.4,
		2.05,
		{ frame = rgb(62, 66, 72), glass = rgb(68, 96, 108), cols = 5 }
	)
	-- 서쪽 코너면(L)
	glazing(L, -hl + 0.5, hl - 0.5, 0.14, 2.48, 3, rgb(58, 42, 40), rgb(46, 52, 56), true)
	Dress.box(L, "WineBandL", 0, 3.05, 0.2, L.width + 0.08, 0.96, 0.14, wine)
	Dress.sign(L, 0, 3.05, 0.29, 5.2, 0.72, nil, {
		{ text = "팔각정 닭불고기", color = rgb(242, 234, 218), sy = 0.7, thick = 0.02 },
	})
	Dress.window(
		L,
		0,
		5.45,
		L.width - 1.4,
		2.05,
		{ frame = rgb(62, 66, 72), glass = rgb(68, 96, 108), cols = 3 }
	)
end

-- 25. 강남1길 133-33: 3층 회색 석재 코너 상가 'PARIS BAGUETTE'(정치 현수막·인물 제외, 깔끔한 석재 창).
-- 근거: P6tJIDQm2vgGBdEQluQEjg(286°)
Gangnam1East["강남1길 133-33"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(184, 184, 182), family = "granite_panel" }
	local navy: Dress.Look = { color = rgb(24, 46, 98), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 4.2, 3.4, stone)
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=E(084), R=N(354 코너)
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2
	local split = -2.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(124, 126, 130))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		split + 0.25,
		h - 0.35,
		0.14,
		2.48,
		stone,
		rgb(24, 46, 98),
		rgb(52, 66, 80)
	)
	-- 좌측(-u) 주택·상가 출입구, 우측(+u) PARIS BAGUETTE 네이비 간판 + 어닝
	glazing(F, -h + 0.45, split - 0.35, 0.14, 2.42, 2, INK, rgb(48, 58, 66), true)
	local bm, bw = (split + 0.15 + h - 0.15) / 2, (h - 0.15) - (split + 0.15)
	Dress.box(F, "NavyBandF", bm, 3.04, 0.2, bw, 0.82, 0.14, navy)
	Dress.sign(F, bm, 3.04, 0.3, bw - 0.5, 0.62, nil, {
		{ text = "PARIS BAGUETTE", color = WHITE, sy = 0.72, thick = 0.03 },
	})
	Dress.awning(F, bm, 2.58, bw - 0.2, 0.68, 0.34, rgb(24, 46, 98))
	-- 북쪽 코너면(R)
	glazing(R, -hr + 0.45, hr - 0.45, 0.14, 2.48, 3, rgb(24, 46, 98), rgb(52, 66, 80), true)
	Dress.box(R, "NavyBandR", 0, 3.04, 0.2, R.width - 0.2, 0.82, 0.14, navy)
	Dress.sign(R, 0, 3.04, 0.3, R.width - 1.2, 0.62, nil, {
		{ text = "PARIS BAGUETTE", color = WHITE, sy = 0.7, thick = 0.03 },
	})
	-- 2·3층 깔끔한 회색 석재 창(현수막 배제)
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -4.4, v, 2.4, 1.5, { frame = INK, glass = rgb(58, 76, 88), cols = 2 })
		Dress.window(F, 2.6, v, 6.2, 1.65, { frame = INK, glass = rgb(58, 76, 88), cols = 4 })
		Dress.window(
			R,
			0,
			v,
			R.width - 2.0,
			1.55,
			{ frame = INK, glass = rgb(58, 76, 88), cols = 3 }
		)
	end
end

-- 26. 강남1길 145-7: 단층 자연석 붙임 식당 '청송약수 삼계탕·닭백숙'(노란 간판 + 청록 차양 + 경사 기와지붕).
-- 근거: XlomMoKXrzOpU0QkXUz6_g(306°), PhGXFC34UgAK8vEhdQYGJg(276°)
Gangnam1East["강남1길 145-7"] = function(model: Model)
	local rubble: Dress.Look = { color = rgb(138, 136, 132), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(54, 52, 54), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -1.6, 3.6, rubble)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 4.4

	Dress.parapet(b, 3.6, TOP - 3.6, rubble, rgb(76, 76, 78))
	-- 뒤쪽 어두운 기와형 경사지붕 매스(앞 파라펫 안쪽으로 들여 배치)
	local roofFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -0.55 * SPM),
		width = b.W - 0.6,
		parent = F.parent,
	}
	Dress.pitched(roofFace, b.W - 0.6, b.D - 1.4, TOP - 0.1, 1.5, 0.18, roofDark)
	frontShopWall(
		F,
		h,
		3.6,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.6,
		h - 0.6,
		0.14,
		2.48,
		rubble,
		rgb(52, 66, 60),
		rgb(52, 72, 76)
	)
	-- 청록 유리 출입구 캐노피 + 노란 간판 '청송약수 삼계탕·닭백숙'(전화번호 제외)
	Dress.awning(F, door, 2.72, 4.8, 0.72, 0.28, rgb(74, 152, 138))
	Dress.sign(F, -0.4, 3.55, 0.26, 7.6, 1.02, rgb(224, 212, 66), {
		{
			text = '<font color="#2B5298">청송약수</font> <font color="#244E36">삼계탕·닭백숙</font>',
			color = rgb(36, 78, 54),
			sy = 0.68,
			thick = 0.03,
		},
	})
end

-- 27. 강남1길 145-10: 4층 필로티 상가 '정민빌딩'(좌 흰 계단탑 + 우 필로티 주차장·CleanUp24 셀프빨래방·골프존파크).
-- 근거: XlomMoKXrzOpU0QkXUz6_g(96°·135°), PhGXFC34UgAK8vEhdQYGJg(96°)
Gangnam1East["강남1길 145-10"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = faceToward(b, Vector3.new(-0.94, 0, -0.35))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, TOP = fw / 2, 13.8
	local darkMetal: Dress.Look = { color = rgb(40, 42, 46), family = "slate_stone" }
	local whiteTower: Dress.Look = { color = rgb(216, 214, 210), family = "granite_panel" }
	local split = -h + 2.55

	-- 좌측(-u) 흰 계단탑('정민빌딩') + 우측 필로티 개방 주차장(LobbyCore 깊이 3.6..fd) + 2~4층 어두운 천공패널
	Dress.mass(F, "StairTower", -h, split, 0, TOP, 0, fd, whiteTower)
	Dress.mass(F, "LobbyCore", split, h, 0, 3.6, 3.6, fd, darkMetal)
	Dress.box(F, "PilotiPierR", h - 0.38, 1.8, -0.38, 0.72, 3.6, 0.72, darkMetal, true)
	Dress.mass(F, "UpperBody", split, h, 3.6, TOP, 0, fd, darkMetal)
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(64, 66, 70))

	-- 좌측 정민빌딩 현관 + 층별 작은 창
	Dress.box(
		F,
		"TowerDoor",
		(-h + split) / 2,
		1.2,
		0.12,
		1.45,
		2.35,
		0.06,
		{ color = rgb(44, 52, 58) }
	)
	Dress.sign(F, (-h + split) / 2, 2.68, 0.2, 1.7, 0.36, rgb(36, 40, 44), {
		{ text = "정민빌딩", color = WHITE, sy = 0.72 },
	})
	for _, v in { 5.2, 8.4, 11.4 } do
		Dress.window(
			F,
			(-h + split) / 2,
			v,
			1.2,
			0.95,
			{ frame = INK, glass = rgb(52, 66, 74), cols = 1 }
		)
	end
	-- 우측 상부 간판 3단(전화번호 제외): 셀프빨래방 / 골프존 투비전 플러스 / 버디버디 GOLFZON PARK
	local pm, pw = (split + h) / 2, h - split - 0.25
	Dress.sign(F, pm, 4.1, 0.24, pw, 1.35, rgb(30, 32, 36), {
		{ text = "CleanUp24 셀프빨래방", color = WHITE, sy = 0.58, thick = 0.03 },
	})
	Dress.sign(F, pm, 6.9, 0.24, pw, 1.65, rgb(66, 162, 54), {
		{ text = "골프존 · 투비전 · 플러스", color = WHITE, sy = 0.56, thick = 0.03 },
	})
	Dress.sign(F, pm, 10.6, 0.24, pw, 2.1, rgb(38, 40, 44), {
		{
			text = '<font color="#E24A38">버디버디</font> GOLFZON PARK',
			color = WHITE,
			sy = 0.52,
			thick = 0.03,
		},
	})
end

-- 28. 강남1길 145-11: 어두운 단층 식당 '못생긴 돼지'(분홍 차양 + 흰 간판 + 경사지붕).
-- 근거: -s2SAgyNXUELn7j2VdFaTA(290°), PhGXFC34UgAK8vEhdQYGJg(276°)
Gangnam1East["강남1길 145-11"] = function(model: Model)
	local darkWall: Dress.Look = { color = rgb(46, 44, 44), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(56, 52, 52), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 0, 3.4, darkWall)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.55

	Dress.pitched(F, b.W, b.D, TOP, 1.35, 0.3, roofDark)
	Dress.gable(F, "FrontGable", TOP, b.W, 1.35, 0.16, darkWall)
	Dress.gable(b.back, "BackGable", TOP, b.W, 1.35, 0.16, darkWall)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.5,
		h - 0.5,
		0.14,
		2.45,
		darkWall,
		INK,
		rgb(48, 52, 54)
	)
	Dress.awning(F, 0, 2.62, 7.6, 0.72, 0.38, rgb(198, 106, 126))
	Dress.sign(F, 0, 3.22, 0.24, 6.2, 0.78, WHITE, {
		{ text = "못생긴 돼지", color = INK, sy = 0.74, thick = 0.03 },
	})
end

-- 29. 강남1길 145-12: 4층 필로티 쌍둥이 상가 '하이방방고 / 집수리연구소'(145-10 좌우 대칭).
-- 근거: PhGXFC34UgAK8vEhdQYGJg(96°), -s2SAgyNXUELn7j2VdFaTA(100°)
Gangnam1East["강남1길 145-12"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = faceToward(b, Vector3.new(-0.94, 0, -0.35))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, TOP = fw / 2, 13.8
	local darkMetal: Dress.Look = { color = rgb(40, 42, 48), family = "slate_stone" }
	local whiteTower: Dress.Look = { color = rgb(216, 214, 210), family = "granite_panel" }
	local split = h - 2.55

	-- 우측(+u) 흰 계단탑 + 좌측 필로티 주차장(LobbyCore 깊이 3.6..fd) + 2~4층 어두운 외장
	Dress.mass(F, "StairTower", split, h, 0, TOP, 0, fd, whiteTower)
	Dress.mass(F, "LobbyCore", -h, split, 0, 3.6, 3.6, fd, darkMetal)
	Dress.box(F, "PilotiPierL", -h + 0.38, 1.8, -0.38, 0.72, 3.6, 0.72, darkMetal, true)
	Dress.mass(F, "UpperBody", -h, split, 3.6, TOP, 0, fd, darkMetal)
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(64, 66, 70))

	-- 우측 계단탑 현관 + 층별 작은 창
	Dress.box(
		F,
		"TowerDoor",
		(split + h) / 2,
		1.2,
		0.12,
		1.45,
		2.35,
		0.06,
		{ color = rgb(44, 52, 58) }
	)
	for _, v in { 5.2, 8.4, 11.4 } do
		Dress.window(
			F,
			(split + h) / 2,
			v,
			1.2,
			0.95,
			{ frame = INK, glass = rgb(52, 66, 74), cols = 1 }
		)
	end
	-- 좌측 3단 간판(전화번호 제외): 집수리연구소 / HIGH GO BANG BANG / 하이방방고
	local pm, pw = (-h + split) / 2, split - -h - 0.25
	Dress.sign(F, pm, 4.15, 0.24, pw, 1.35, rgb(32, 38, 56), {
		{ text = "집수리연구소", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	Dress.sign(F, pm, 7.1, 0.24, pw, 1.65, rgb(242, 240, 236), {
		{
			text = '<font color="#2B4888">HIGH GO</font> BANG BANG',
			color = rgb(44, 46, 52),
			sy = 0.56,
			thick = 0.03,
		},
	})
	Dress.sign(F, pm, 10.6, 0.24, pw, 2.15, rgb(128, 42, 86), {
		{ text = "실내멀티 트램펄린", color = WHITE, y = 0.22, sy = 0.26 },
		{ text = "하이방방고", color = rgb(248, 212, 74), y = 0.66, sy = 0.54, thick = 0.03 },
	})
end

-- 30. 강남1길 145-15: 3층 모던 모텔 '초콜릿 MOTEL'(남측 짙은 마름모 패널+금색 입구, 북측 은회색 패널+주차장).
-- 근거: 0_89gpboMWGiUv1s5Ney0Q(293°), MxtixOIhDAs98UPRlt-CIw(280°)
Gangnam1East["강남1길 145-15"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local blackGranite: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local darkPanel: Dress.Look = { color = rgb(86, 90, 96), family = "granite_panel" }
	local silverPanel: Dress.Look = { color = rgb(198, 202, 208), family = "painted_concrete" }
	local goldTrim: Dress.Look = { color = rgb(176, 154, 96), material = METAL }
	local split = 1.2

	Dress.mass(F, "Ground1F", -h, h, 0, 3.6, 0, b.D, blackGranite)
	Dress.mass(F, "SouthUpper", -h, split, 3.6, TOP, 0, b.D, darkPanel)
	Dress.mass(F, "NorthUpper", split, h, 3.6, TOP, 0, b.D, silverPanel)
	Dress.parapet(b, TOP, 0.45, darkPanel, rgb(64, 66, 70))

	-- 남측(-u) 1층 금색 프레임 현관 + '초콜릿 MOTEL' + 백색 반투명 세로 창 3개
	local entryU = -2.2
	Dress.box(F, "GoldPortal", entryU, 1.45, 0.14, 1.85, 2.75, 0.1, goldTrim)
	Dress.box(
		F,
		"EntryGlass",
		entryU,
		1.38,
		0.2,
		1.55,
		2.55,
		0.04,
		{ color = rgb(34, 40, 46), reflect = 0.15 }
	)
	Dress.sign(F, entryU, 3.05, 0.24, 2.4, 0.58, rgb(28, 26, 26), {
		{ text = "초콜릿 MOTEL", color = rgb(246, 208, 72), sy = 0.66, thick = 0.03 },
	})
	for _, u in { -10.4, -7.8, -5.2 } do
		Dress.box(F, "FrostedSlot", u, 1.2, 0.14, 0.85, 1.55, 0.04, { color = rgb(228, 232, 236) })
	end
	-- 남측 2·3층 파란 세로 유리 기둥 + 사각 창
	Dress.window(
		F,
		-3.0,
		7.1,
		1.8,
		6.2,
		{ frame = INK, glass = rgb(44, 118, 202), cols = 1, rows = 4 }
	)
	for _, v in { 5.4, 8.6 } do
		for _, u in { -9.5, -6.2, -0.2 } do
			Dress.window(F, u, v, 1.35, 1.35, { frame = WHITE, glass = rgb(62, 82, 98), cols = 2 })
		end
	end
	-- 북측(+u) 1층 주차장 출입구 + 노란 'P 주차장 제한높이 2.2m' + 2·3층 금색 세로 띠·사각 창
	local parkU = 7.0
	Dress.box(F, "GarageHole", parkU, 1.25, 0.1, 5.2, 2.5, 0.12, { color = rgb(32, 38, 42) })
	Dress.box(
		F,
		"ShutterHeader",
		parkU,
		2.25,
		0.16,
		5.0,
		0.45,
		0.08,
		{ color = rgb(52, 112, 134), material = METAL }
	)
	Dress.sign(F, parkU, 2.96, 0.24, 3.8, 0.56, rgb(232, 200, 48), {
		{ text = "P 주차장 제한높이 2.2m", color = INK, sy = 0.68, thick = 0.03 },
	})
	Dress.box(F, "GoldAccentCol", h - 2.2, 7.1, 0.12, 2.3, 6.8, 0.08, goldTrim)
	for _, v in { 5.4, 8.6 } do
		Dress.window(F, 4.6, v, 1.4, 1.35, { frame = WHITE, glass = rgb(62, 82, 98), cols = 2 })
	end
end

-- 31. 강남1길 145-19: 2층 흰 스타코 박공 정면 카페·게스트하우스 'C&T guest house / AMUSE'.
-- 근거: 5cPwYm1_Y59AXfFbt9FHZA(295°)
Gangnam1East["강남1길 145-19"] = function(model: Model)
	local whiteStucco: Dress.Look = { color = rgb(236, 234, 230), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -1.2, 3.4, whiteStucco)
	if not b then
		return
	end
	local F = b.front
	local h, EAVE, RISE = b.W / 2, 6.5, 2.0

	Dress.mass(F, "Upper2F", -h, h, 3.4, EAVE, 0, b.D, whiteStucco)
	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.18, whiteStucco)
	Dress.gable(b.back, "BackGable", EAVE, b.W, RISE, 0.18, whiteStucco)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.3, roofDark)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.45,
		h - 1.75,
		0.14,
		2.45,
		whiteStucco,
		INK,
		rgb(52, 62, 68)
	)
	-- 박공 중앙 'C&T guest house' + 2층 대칭 창 + 1층 좌 'AMUSE', 우 'C&T 공유오피스'
	Dress.sign(F, 0, EAVE + 0.72, 0.24, 3.6, 0.95, nil, {
		{ text = "C&amp;T", color = INK, y = 0.36, sy = 0.56, thick = 0.03 },
		{ text = "guest house", color = rgb(58, 60, 66), y = 0.8, sy = 0.26 },
	})
	Dress.window(F, -2.8, 5.15, 1.85, 1.15, { frame = WHITE, glass = rgb(88, 126, 134), cols = 2 })
	Dress.window(F, 2.8, 5.15, 1.85, 1.15, { frame = WHITE, glass = rgb(88, 126, 134), cols = 2 })
	Dress.window(F, 0, 5.35, 0.55, 0.55, { frame = WHITE, glass = rgb(72, 92, 98), cols = 1 })
	Dress.sign(F, -h + 1.15, 2.82, 0.2, 1.45, 0.34, nil, {
		{ text = "AMUSE", color = INK, sy = 0.74 },
	})
	Dress.sign(F, h - 0.95, 1.55, 0.2, 1.25, 0.72, WHITE, {
		{ text = "C&amp;T\n공유오피스", color = rgb(44, 68, 108), sy = 0.62 },
	})
end

-- 32. 강남1길 145-23: 3층 베이지·토프 석재 코너 상가 '경상빌딩'(신사 부대찌개 품격 생갈비 + 2층 코인 노래연습장).
-- 근거: cTVkob_6eUsnAcTzLqguUw(176°), xT-qc284YjWrqiRmulV1BQ(275°)
Gangnam1East["강남1길 145-23"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(164, 152, 146), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -0.8, 3.4, darkBase)
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=N(010), L=E(100 코너면)
	local h, hl, TOP = b.W / 2, L.width / 2, 10.4
	local towerU1 = -h + 4.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(92, 88, 86))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		towerU1 + 0.3,
		h - 0.55,
		0.14,
		2.48,
		darkBase,
		INK,
		rgb(44, 52, 58)
	)
	-- 좌측(-u) 청유리 계단탑 + '경상빌딩' 명판 + 2층 'Pilates Studio ON'
	Dress.box(
		F,
		"TowerDoor",
		(-h + towerU1) / 2,
		1.25,
		0.14,
		1.8,
		2.45,
		0.06,
		{ color = rgb(54, 42, 38) }
	)
	Dress.sign(F, (-h + towerU1) / 2, 2.92, 0.22, 2.4, 0.52, rgb(42, 42, 46), {
		{ text = "경상빌딩", color = rgb(232, 224, 212), sy = 0.72 },
	})
	Dress.window(F, (-h + towerU1) / 2, 6.9, 2.8, 6.4, {
		frame = INK,
		glass = rgb(58, 108, 142),
		cols = 2,
		rows = 4,
	})
	Dress.sign(F, (-h + towerU1) / 2, 5.65, 0.26, 2.6, 1.25, WHITE, {
		{ text = "Pilates Studio ON", color = rgb(48, 64, 96), sy = 0.44, thick = 0.02 },
	})
	-- 중·우측 1층 '신사 부대찌개 품격 생갈비' + 2층 '코인 노래연습장 2F' + 2·3층 창
	local sm, sw = (towerU1 + 0.25 + h - 0.45) / 2, (h - 0.45) - (towerU1 + 0.25)
	Dress.sign(F, sm, 2.98, 0.24, sw, 0.84, rgb(28, 30, 34), {
		{
			text = '신사 <font color="#E64A3B">부대찌개</font> 품격 <font color="#E64A3B">생갈비</font>',
			color = WHITE,
			sy = 0.62,
			thick = 0.03,
		},
	})
	Dress.window(F, sm, 5.2, sw - 0.5, 1.85, { frame = INK, glass = rgb(56, 98, 134), cols = 4 })
	Dress.sign(F, sm, 6.9, 0.24, sw - 0.8, 0.96, nil, {
		{
			text = '<font color="#D84A38">코인</font> 노래연습장 2F',
			color = WHITE,
			sy = 0.72,
			thick = 0.04,
		},
	})
	Dress.window(F, sm, 8.85, sw - 0.5, 1.55, { frame = INK, glass = rgb(56, 98, 134), cols = 4 })
	-- 동쪽 코너면(L): 3층 석재 창 그리드 + 2층 필라테스 배너
	glazing(L, -hl + 0.8, hl - 0.8, 0.14, 2.48, 5, INK, rgb(48, 68, 86), true)
	for _, v in { 5.2, 8.6 } do
		Dress.window(
			L,
			0,
			v,
			L.width - 1.8,
			1.75,
			{ frame = INK, glass = rgb(56, 98, 134), cols = 5 }
		)
	end
	Dress.sign(L, hl - 3.6, 5.65, 0.24, 5.2, 0.95, WHITE, {
		{ text = "Pilates Studio ON", color = rgb(48, 64, 96), sy = 0.54, thick = 0.02 },
	})
end

return Gangnam1East
