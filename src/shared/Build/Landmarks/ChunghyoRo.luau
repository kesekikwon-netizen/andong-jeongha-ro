--!strict
-- 충효로 전체 상가·근린 23동 (21개 주소 키: 4468·4465·4462·4459·4454×2·4452×2·4450·
-- 4447·4445·4439·4440·4433·4430·4428·4426·4424·4422·4429·4425·4423·4421).
-- 근거: 네이버 거리뷰 (K3lCastjvx·cXLHtI2BJq·yft87tuAMz·a4U0kls-9b·hyrDV0TqZz·mlr5f9bL9_·
-- PQm_bp0jl7·TkRXxTHelQ·P6JbzmUZrW·Xodpb8fRTw·Mzvn1DQ1l-·oYPthpxX52·pwBKHBMzFR·Bt31wspCfL·
-- WCJywYz96b·8BLOLYXAMy·u9Mb8M-zUC·PXRwM01Dbe·7DZPJmDCKB·8A756XW4vF·vW9xCuHCOr·QWdxzGYupe·
-- 9qhihkZ5-d·kBTd8gTV4P·r_R1zJwuWP·hcoN0LIqdl·mu4VbuNvOy·XkJKeQyR-I·yofagB7jdq·1dfvPtO3BJ·
-- DAb-qVTGfw·aQwxfIDcMD·7teMeLb6he).
-- 전화번호·인물·차량번호·URL·상표 도안은 옮기지 않는다.
-- PBR MaterialVariant 를 쓰고 반복 난간·울타리는 Dress.weld 로 합쳐 파트 예산을 낮춘다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal

local ChunghyoRo = {}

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
		Dress.box(f, "ShopGlass", mid, vm, 0.165, w, h, 0.03, { color = tint, reflect = 0.12 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local mw = if solid then 0.18 else 0.15
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, mw, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, mw, w, 0.055, 0.06, fl)
end

-- 용접 철제·목재 난간/울타리(1파트, 용도에 따라 이름 지정)
local function weldRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3,
	wOff: number?,
	railName: string?
)
	local iron: Dress.Look = { color = color, material = METAL }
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
	local rail = Dress.weld(pieces, railName or "YardFence", iron)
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

-- 정렬된 비중첩 개구부로 1층 정면 벽과 유리창을 채운다(FillerE 위는 불투명 유리).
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

-- ============================================================================
-- 공용 고디테일 파사드 헬퍼 툴킷 (builder-north / builder-south 공용)
-- 규칙:
--   * Dress.weld 는 동일 색·재질 #pieces >= 2 만 합치며 Parent 와 CanCollide 를 명시 설정.
--   * WindowGlass / LandmarkSign / LandmarkBlade / FrontCollider / ShopPane / Entrance* 절대 용접 금지.
--   * ShopFloor 출입문 ±1.35m, w = 0..2.5m 구역에 CanCollide=true 장애물 배치 금지.
-- ============================================================================

local function safeWeld(
	f: Dress.Face,
	pieces: { BasePart },
	name: string,
	look: Dress.Look,
	solid: boolean?,
	castShadow: boolean?
): BasePart?
	local n = #pieces
	if n == 0 then
		return nil
	end
	if n == 1 then
		local single = pieces[1]
		single.Name = name
		single.CanCollide = solid == true
		if castShadow ~= nil then
			single.CastShadow = castShadow
		end
		single.Parent = f.parent
		return single
	end
	local batch = table.clone(pieces)
	local ok, union = pcall(Dress.weld, batch, name, look)
	if ok and union then
		union.CanCollide = solid == true
		union.CastShadow = if castShadow ~= nil then castShadow else (solid == true)
		union.Parent = f.parent
		return union
	end
	for _, piece in pieces do
		if piece.Parent then
			piece.CanCollide = solid == true
		end
	end
	return pieces[1]
end

-- SurfaceGui 캔버스 높이를 104 px 기준으로 보정(TextScaled 100 px 상한 때문에 정사각·세로형 간판 글씨가 작아지는 현상 방지)
local function fitSignCanvas(
	p: BasePart,
	su: number,
	sv: number,
	labels: { Dress.Label },
	targetH: number?
)
	local idealH = targetH
	if not idealH then
		local cap = 340
		for _, item in labels do
			local rows = 1
			for _ in string.gmatch(item.text, "\n") do
				rows += 1
			end
			local sy = math.clamp(item.sy or 0.86, 0.22, 1.0)
			local est = math.floor(96 * rows / sy + 0.5)
			if est < cap then
				cap = est
			end
		end
		idealH = math.clamp(cap, 104, 340)
	end
	local hPx = math.clamp(math.floor((idealH :: number) + 0.5), 96, 360)
	local wPx = math.clamp(math.floor(hPx * su / math.max(sv, 0.1) + 0.5), 64, 1024)
	for _, child in p:GetChildren() do
		if child:IsA("SurfaceGui") then
			local oldH = child.CanvasSize.Y
			if oldH > hPx or targetH ~= nil then
				local ratio = hPx / math.max(oldH, 1)
				child.CanvasSize = Vector2.new(wPx, hPx)
				for _, desc in child:GetDescendants() do
					if desc:IsA("UIStroke") then
						desc.Thickness = math.max(1, desc.Thickness * ratio)
					end
				end
			end
		end
	end
end

-- 두께·오목 금속 베젤 프레임·야간 점등(Dress.sign)을 갖춘 입체 전면 간판(총 3파트)
local function signBox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	caseCol: Color3,
	boardCol: Color3?,
	labels: { Dress.Label },
	opts: {
		depth: number?,
		trim: number?,
		trimCol: Color3?,
		lit: boolean?,
		canvasH: number?,
	}?
): Part
	local depth = (opts and opts.depth) or 0.18
	local trim = (opts and opts.trim) or 0.055
	local caseLook: Dress.Look = { color = caseCol, material = METAL }
	local bezelLook: Dress.Look = { color = (opts and opts.trimCol) or caseCol, material = METAL }

	Dress.box(f, "SignCase", u, v, w, su + trim * 2, sv + trim * 2, depth, caseLook)

	local faceW = w + depth * 0.5 + (if boardCol then 0.04 else 0.015)
	local signPart = Dress.sign(
		f,
		u,
		v,
		faceW,
		su,
		sv,
		boardCol,
		labels,
		if opts and opts.lit ~= nil then { lit = opts.lit } else nil
	)
	fitSignCanvas(signPart, su, sv, labels, opts and opts.canvasH)

	local frontOut = faceW + (if boardCol then 0.05 else 0.01) + 0.025
	local backIn = w + depth * 0.5 - 0.01
	local bzDepth = math.max(0.04, frontOut - backIn)
	local bzW = (frontOut + backIn) * 0.5
	local bezelPieces: { BasePart } = {
		Dress.box(
			f,
			"BzT",
			u,
			v + sv * 0.5 + trim * 0.5,
			bzW,
			su + trim * 2,
			trim,
			bzDepth,
			bezelLook
		),
		Dress.box(
			f,
			"BzB",
			u,
			v - sv * 0.5 - trim * 0.5,
			bzW,
			su + trim * 2,
			trim,
			bzDepth,
			bezelLook
		),
		Dress.box(f, "BzL", u - su * 0.5 - trim * 0.5, v, bzW, trim, sv, bzDepth, bezelLook),
		Dress.box(f, "BzR", u + su * 0.5 + trim * 0.5, v, bzW, trim, sv, bzDepth, bezelLook),
	}
	safeWeld(f, bezelPieces, "SignBezel", bezelLook, false, true)
	return signPart
end

-- 양면 원형 돌출 간판 + 금속 테두리 + 용접 벽면 브래킷
local function roundBlade(
	f: Dress.Face,
	u: number,
	v: number,
	d: number,
	board: Color3,
	labels: { Dress.Label },
	opts: {
		rimCol: Color3?,
		armCol: Color3?,
		wOff: number?,
		lit: boolean?,
		canvasH: number?,
	}?
): Part
	local wBase = (opts and opts.wOff) or 0.24
	local centerW = wBase + d * 0.5
	local rimLook: Dress.Look =
		{ color = (opts and opts.rimCol) or rgb(54, 58, 64), material = METAL }
	local armLook: Dress.Look =
		{ color = (opts and opts.armCol) or rgb(110, 114, 120), material = METAL }

	local rim = Dress.box(f, "RoundBladeRim", u, v, centerW, 0.13, d + 0.055, d + 0.055, rimLook)
	rim.Shape = Enum.PartType.Cylinder
	local disc = Dress.box(f, "RoundBlade", u, v, centerW, 0.18, d, d, { color = board })
	disc.Shape = Enum.PartType.Cylinder

	local armPieces: { BasePart } = {
		Dress.box(f, "RbPlate", u, v, 0.04, 0.14, 0.26, 0.05, armLook),
		Dress.box(f, "RbArmT", u, v + d * 0.18, wBase * 0.55, 0.045, 0.045, wBase + 0.08, armLook),
		Dress.box(f, "RbArmB", u, v - d * 0.18, wBase * 0.55, 0.045, 0.045, wBase + 0.08, armLook),
	}
	safeWeld(f, armPieces, "RoundBladeArm", armLook, false, false)

	local isLit = if opts and opts.lit ~= nil then opts.lit else true
	for _, sideSign in { -1, 1 } do
		local sidePart = Dress.sign({
			cf = disc.CFrame * CFrame.Angles(0, sideSign * math.pi * 0.5, 0),
			width = d,
			parent = f.parent,
		}, 0, 0, 0.095, d * 0.82, d * 0.68, nil, labels, { lit = isLit })
		fitSignCanvas(sidePart, d * 0.82, d * 0.68, labels, (opts and opts.canvasH) or 104)
	end
	return disc
end

-- 양면 직사각 돌출 간판 + 용접 금속 테두리·브래킷
local function rectBlade(
	f: Dress.Face,
	u: number,
	v: number,
	depth: number,
	height: number,
	board: Color3,
	labels: { Dress.Label },
	opts: {
		frameCol: Color3?,
		lit: boolean?,
		canvasH: number?,
	}?
): Part
	local frameLook: Dress.Look = {
		color = (opts and opts.frameCol) or rgb(68, 72, 78),
		material = METAL,
	}
	local bladePart: Part
	if opts and opts.lit == false then
		bladePart = Dress.box(
			f,
			"LandmarkBlade",
			u,
			v,
			0.18 + depth * 0.5,
			0.16,
			height,
			depth,
			{ color = board }
		)
		for _, sideSign in { -1, 1 } do
			local faceSign = Dress.sign({
				cf = bladePart.CFrame * CFrame.Angles(0, sideSign * math.pi * 0.5, 0),
				width = depth,
				parent = f.parent,
			}, 0, 0, 0.085, depth * 0.92, height * 0.92, nil, labels, { lit = false })
			fitSignCanvas(faceSign, depth * 0.92, height * 0.92, labels, opts and opts.canvasH)
		end
	else
		bladePart = Dress.blade(f, u, v, depth, height, board, labels)
		fitSignCanvas(bladePart, depth, height, labels, opts and opts.canvasH)
	end

	local centerW = 0.18 + depth * 0.5
	local framePieces: { BasePart } = {
		Dress.box(
			f,
			"BlCapT",
			u,
			v + height * 0.5 + 0.025,
			centerW,
			0.19,
			0.05,
			depth + 0.06,
			frameLook
		),
		Dress.box(
			f,
			"BlCapB",
			u,
			v - height * 0.5 - 0.025,
			centerW,
			0.19,
			0.05,
			depth + 0.06,
			frameLook
		),
		Dress.box(f, "BlEdge", u, v, 0.18 + depth + 0.025, 0.19, height + 0.08, 0.05, frameLook),
		Dress.box(f, "BlPlate", u, v, 0.04, 0.18, math.min(height * 0.85, 1.4), 0.05, frameLook),
	}
	if opts and opts.lit == false then
		table.insert(
			framePieces,
			Dress.box(f, "BlArmT", u, v + height * 0.34, 0.1, 0.05, 0.05, 0.2, frameLook)
		)
		table.insert(
			framePieces,
			Dress.box(f, "BlArmB", u, v - height * 0.34, 0.1, 0.05, 0.05, 0.2, frameLook)
		)
	end
	safeWeld(f, framePieces, "RectBladeFrame", frameLook, false, true)
	return bladePart
end

-- 유리 바깥 시트지·창문 글자·영업시간 스티커(ShopPane w>=0.14, 불투명 유리 w>=0.22 강제, 기본 lit=false)
local function windowSticker(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	boardCol: Color3?,
	labels: { Dress.Label },
	opts: {
		lit: boolean?,
		canvasH: number?,
		solidGlass: boolean?,
	}?
): Part
	local minW = if opts and opts.solidGlass then 0.22 else 0.14
	local safeW = math.max(w, minW)
	local p =
		Dress.sign(f, u, v, safeW, su, sv, boardCol, labels, { lit = (opts and opts.lit) == true })
	if boardCol ~= nil then
		p.Size = Vector3.new(su, sv, 0.025) * SPM
		p.CFrame = f.cf * CFrame.new(Vector3.new(u, v, safeW) * SPM)
		p.CastShadow = false
	end
	fitSignCanvas(p, su, sv, labels, opts and opts.canvasH)
	return p
end

-- 액자형 메뉴판·가격표·안내판(유리 바깥 안전 배치, 기본 lit=false, 2파트)
local function menuBoard(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	frameCol: Color3,
	boardCol: Color3,
	labels: { Dress.Label },
	opts: {
		lit: boolean?,
		canvasH: number?,
		solidGlass: boolean?,
	}?
): Part
	local minW = if opts and opts.solidGlass then 0.22 else 0.14
	local safeW = math.max(w, minW)
	local fl: Dress.Look = { color = frameCol, material = METAL }
	local trim = 0.035
	local framePieces: { BasePart } = {
		Dress.box(f, "MbBack", u, v, safeW - 0.01, su + trim * 2, sv + trim * 2, 0.03, fl),
		Dress.box(
			f,
			"MbT",
			u,
			v + sv * 0.5 + trim * 0.5,
			safeW + 0.015,
			su + trim * 2,
			trim,
			0.03,
			fl
		),
		Dress.box(
			f,
			"MbB",
			u,
			v - sv * 0.5 - trim * 0.5,
			safeW + 0.015,
			su + trim * 2,
			trim,
			0.03,
			fl
		),
		Dress.box(f, "MbL", u - su * 0.5 - trim * 0.5, v, safeW + 0.015, trim, sv, 0.03, fl),
		Dress.box(f, "MbR", u + su * 0.5 + trim * 0.5, v, safeW + 0.015, trim, sv, 0.03, fl),
	}
	safeWeld(f, framePieces, "MenuFrame", fl, false, false)
	local p = Dress.sign(
		f,
		u,
		v,
		safeW + 0.012,
		su,
		sv,
		boardCol,
		labels,
		{ lit = (opts and opts.lit) == true }
	)
	p.Size = Vector3.new(su, sv, 0.025) * SPM
	p.CFrame = f.cf * CFrame.new(Vector3.new(u, v, safeW + 0.012) * SPM)
	p.CastShadow = false
	fitSignCanvas(p, su, sv, labels, opts and opts.canvasH)
	return p
end

-- 현실적 출입문 디테일: 프레임·도어클로저·손잡이·푸시/킥플레이트·매트·낮은 문턱(전부 CanCollide=false!)
local function doorDetail(
	f: Dress.Face,
	u: number,
	opts: {
		width: number?,
		height: number?,
		wOff: number?,
		frameCol: Color3?,
		handleCol: Color3?,
		matCol: Color3?,
		noMat: boolean?,
		stepH: number?,
		stepCol: Color3?,
		double: boolean?,
		walkable: boolean?,
		leafCol: Color3?,
		solidLeaf: boolean?,
	}?
)
	local dw = (opts and opts.width) or 1.85
	local dh = (opts and opts.height) or 2.42
	local wOff = (opts and opts.wOff) or 0.14
	local frameLook: Dress.Look = { color = (opts and opts.frameCol) or INK, material = METAL }
	local handleLook: Dress.Look = {
		color = (opts and opts.handleCol) or rgb(208, 212, 216),
		material = METAL,
	}
	local isWalkable = if opts and opts.walkable ~= nil then opts.walkable else true
	local isDouble = if opts and opts.double ~= nil then opts.double else (dw >= 1.45)

	local framePieces: { BasePart } = {
		Dress.box(f, "DjL", u - dw * 0.5, dh * 0.5, wOff + 0.02, 0.07, dh, 0.09, frameLook),
		Dress.box(f, "DjR", u + dw * 0.5, dh * 0.5, wOff + 0.02, 0.07, dh, 0.09, frameLook),
		Dress.box(f, "DhHead", u, dh + 0.04, wOff + 0.03, dw + 0.14, 0.09, 0.11, frameLook),
		Dress.box(
			f,
			"DhCloser",
			u + (if isDouble then 0.28 else dw * 0.22),
			dh - 0.06,
			wOff + 0.08,
			0.28,
			0.07,
			0.07,
			frameLook
		),
		Dress.box(
			f,
			"DhArm",
			u + (if isDouble then 0.14 else dw * 0.12),
			dh - 0.03,
			wOff + 0.09,
			0.22,
			0.025,
			0.05,
			frameLook
		),
	}
	if not isWalkable then
		if opts and opts.solidLeaf then
			Dress.box(
				f,
				"DoorLeaf",
				u,
				dh * 0.5,
				wOff,
				dw - 0.08,
				dh - 0.04,
				0.055,
				{ color = (opts and opts.leafCol) or rgb(72, 76, 82), material = METAL },
				false
			)
		else
			Dress.box(
				f,
				"DoorLeaf",
				u,
				dh * 0.5,
				wOff,
				dw - 0.08,
				dh - 0.04,
				0.04,
				{ color = (opts and opts.leafCol) or rgb(42, 54, 62), reflect = 0.16 },
				false
			)
			table.insert(
				framePieces,
				Dress.box(f, "DhMid", u, dh * 0.44, wOff + 0.02, dw - 0.08, 0.055, 0.06, frameLook)
			)
		end
		if isDouble then
			table.insert(
				framePieces,
				Dress.box(f, "DhStile", u, dh * 0.5, wOff + 0.02, 0.05, dh - 0.04, 0.065, frameLook)
			)
		end
	end
	safeWeld(f, framePieces, "DoorFrame", frameLook, false, false)

	local hwPieces: { BasePart } = {}
	local function addPullBar(pu: number)
		table.insert(
			hwPieces,
			Dress.box(f, "HbBar", pu, 1.12, wOff + 0.085, 0.03, 0.68, 0.03, handleLook)
		)
		table.insert(
			hwPieces,
			Dress.box(f, "HbTop", pu, 1.4, wOff + 0.05, 0.025, 0.025, 0.07, handleLook)
		)
		table.insert(
			hwPieces,
			Dress.box(f, "HbBot", pu, 0.84, wOff + 0.05, 0.025, 0.025, 0.07, handleLook)
		)
		table.insert(
			hwPieces,
			Dress.box(f, "HbPush", pu, 1.12, wOff + 0.032, 0.1, 0.26, 0.015, handleLook)
		)
	end
	if isWalkable then
		if isDouble then
			addPullBar(u - dw * 0.42)
			addPullBar(u + dw * 0.42)
			table.insert(
				hwPieces,
				Dress.box(
					f,
					"HbKickL",
					u - dw * 0.36,
					0.1,
					wOff + 0.035,
					0.24,
					0.18,
					0.02,
					handleLook
				)
			)
			table.insert(
				hwPieces,
				Dress.box(
					f,
					"HbKickR",
					u + dw * 0.36,
					0.1,
					wOff + 0.035,
					0.24,
					0.18,
					0.02,
					handleLook
				)
			)
		else
			addPullBar(u + dw * 0.36)
			table.insert(
				hwPieces,
				Dress.box(
					f,
					"HbKick",
					u + dw * 0.3,
					0.1,
					wOff + 0.035,
					0.26,
					0.18,
					0.02,
					handleLook
				)
			)
		end
	else
		if isDouble then
			addPullBar(u - 0.13)
			addPullBar(u + 0.13)
		else
			addPullBar(u + dw * 0.32)
		end
		table.insert(
			hwPieces,
			Dress.box(f, "HbKick", u, 0.12, wOff + 0.035, dw - 0.14, 0.22, 0.02, handleLook)
		)
	end
	safeWeld(f, hwPieces, "DoorHardware", handleLook, false, false)

	local stepH = if opts and opts.stepH ~= nil then math.min(opts.stepH, 0.14) else 0.08
	if stepH > 0.01 then
		Dress.box(
			f,
			"DoorStep",
			u,
			stepH * 0.5,
			wOff + 0.42,
			dw + 0.32,
			stepH,
			0.86,
			{ color = (opts and opts.stepCol) or rgb(168, 166, 160), family = "granite_panel" },
			false
		)
	end
	if not (opts and opts.noMat) then
		local matY = (if stepH > 0.01 then stepH else 0) + 0.012
		Dress.box(
			f,
			"DoorMat",
			u,
			matY,
			wOff + 0.46,
			math.min(dw - 0.15, 1.28),
			0.022,
			0.68,
			{ color = (opts and opts.matCol) or rgb(52, 56, 62), material = Enum.Material.Fabric },
			false
		)
	end
end

-- 롤러 셔터 하우징 박스 + 양측 가이드 레일(Dress.weld 1파트, 옵션으로 닫힌 셔터판 추가)
local function shutterBox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	col: Color3,
	opts: {
		trackDrop: number?,
		closedDrop: number?,
		depth: number?,
		height: number?,
	}?
)
	local look: Dress.Look = { color = col, material = METAL }
	local bh = (opts and opts.height) or 0.34
	local bd = (opts and opts.depth) or 0.28
	local trackDrop = (opts and opts.trackDrop) or 2.45
	local pieces: { BasePart } = {
		Dress.box(f, "ShBox", u, v, w + bd * 0.5, su + 0.12, bh, bd, look),
		Dress.box(f, "ShLip", u, v - bh * 0.5 - 0.03, w + 0.06, su, 0.06, 0.06, look),
		Dress.box(
			f,
			"ShTrkL",
			u - su * 0.5 - 0.03,
			v - bh * 0.5 - trackDrop * 0.5,
			w + 0.05,
			0.06,
			trackDrop,
			0.08,
			look
		),
		Dress.box(
			f,
			"ShTrkR",
			u + su * 0.5 + 0.03,
			v - bh * 0.5 - trackDrop * 0.5,
			w + 0.05,
			0.06,
			trackDrop,
			0.08,
			look
		),
	}
	safeWeld(f, pieces, "ShutterBox", look, false, true)

	local closedDrop = opts and opts.closedDrop
	if closedDrop and closedDrop > 0.2 then
		local topY = v - bh * 0.5
		Dress.box(
			f,
			"ShutterLeaf",
			u,
			topY - closedDrop * 0.5,
			w + 0.04,
			su - 0.02,
			closedDrop,
			0.04,
			look,
			false
		)
		local slatLook: Dress.Look = {
			color = col:Lerp(INK, 0.25),
			material = METAL,
		}
		local slats: { BasePart } = {}
		local slatCount = math.min(18, math.max(3, math.floor(closedDrop / 0.16)))
		for idx = 1, slatCount do
			local sy = topY - closedDrop * idx / (slatCount + 1)
			table.insert(
				slats,
				Dress.box(f, "ShSlat", u, sy, w + 0.065, su - 0.06, 0.018, 0.018, slatLook)
			)
		end
		safeWeld(f, slats, "ShutterSlats", slatLook, false, false)
	end
end

-- Dress.awning + 하부 용접 구조 리브·지지 브래킷(옵션으로 앞자락 스트라이프)
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	col: Color3,
	stripeOrFrameCol: Color3?,
	opts: {
		stripeCol: Color3?,
	}?
)
	Dress.awning(f, u, v, su, out, drop, col)
	local frameLook: Dress.Look = {
		color = stripeOrFrameCol or rgb(54, 58, 64),
		material = METAL,
	}
	local slopeLen = math.sqrt(out * out + drop * drop)
	local pitch = math.atan2(drop, out)
	local pieces: { BasePart } = {
		Dress.box(f, "AwWallBar", u, v - 0.04, 0.04, su, 0.05, 0.05, frameLook),
		Dress.box(f, "AwFrontBar", u, v - drop - 0.03, out - 0.04, su, 0.045, 0.045, frameLook),
	}
	local ribCount = math.clamp(math.floor(su / 1.15) + 1, 2, 10)
	for idx = 0, ribCount - 1 do
		local ru = u - su * 0.48 + (su * 0.96) * idx / (ribCount - 1)
		local rafter = Dress.box(
			f,
			"AwRib",
			ru,
			v - drop * 0.5 - 0.04,
			out * 0.5,
			0.035,
			0.04,
			slopeLen - 0.04,
			frameLook
		)
		rafter.CFrame = f.cf
			* CFrame.new(Vector3.new(ru, v - drop * 0.5 - 0.04, out * 0.5) * SPM)
			* CFrame.Angles(pitch, 0, 0)
		table.insert(pieces, rafter)
		if idx == 0 or idx == ribCount - 1 or idx == math.floor(ribCount * 0.5) then
			local strut = Dress.box(
				f,
				"AwStrut",
				ru,
				v - drop - 0.14,
				out * 0.42,
				0.03,
				0.03,
				out * 0.85,
				frameLook
			)
			strut.CFrame = f.cf
				* CFrame.new(Vector3.new(ru, v - drop - 0.14, out * 0.42) * SPM)
				* CFrame.Angles(-0.22, 0, 0)
			table.insert(pieces, strut)
		end
	end
	safeWeld(f, pieces, "AwningRibs", frameLook, false, false)

	local stripeCol = opts and opts.stripeCol
	if stripeCol then
		local stripeLook: Dress.Look = { color = stripeCol, material = Enum.Material.Fabric }
		local stripes: { BasePart } = {}
		local count = math.clamp(math.floor(su / 0.55), 3, 18)
		local step = su / count
		for idx = 0, count - 1, 2 do
			local suPos = u - su * 0.5 + (idx + 0.5) * step
			table.insert(
				stripes,
				Dress.box(
					f,
					"AwStripe",
					suPos,
					v - drop - 0.13,
					out + 0.02,
					step * 0.48,
					0.26,
					0.015,
					stripeLook
				)
			)
		end
		safeWeld(f, stripes, "AwningStripes", stripeLook, false, false)
	end
end

-- 외벽 패널·석재·벽돌·드라이비트 줄눈 그리드를 면당 1개(대형은 청크) UnionOperation 으로 용접
local function wallJoints(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	col: Color3,
	wOff: number?,
	opts: {
		thick: number?,
		stagger: boolean?,
		noVert: boolean?,
	}?
)
	if u1 - u0 < 0.2 or v1 - v0 < 0.2 then
		return
	end
	local z = wOff or 0.012
	local th = (opts and opts.thick) or 0.018
	local look: Dress.Look = { color = col }
	local midU = (u0 + u1) * 0.5
	local spanU = u1 - u0
	local spanV = v1 - v0
	local pieces: { BasePart } = {}

	local function flush(tagIdx: number)
		if #pieces > 0 then
			local labelName = if tagIdx == 1
				then "WallJoints"
				else "WallJoints_" .. tostring(tagIdx)
			safeWeld(f, pieces, labelName, look, false, false)
			pieces = {}
		end
	end

	local chunkIdx = 1
	local row = 0
	if dv > 0.08 then
		local vv = v0 + dv
		while vv < v1 - 0.04 do
			table.insert(pieces, Dress.box(f, "Jh", midU, vv, z, spanU, th, 0.012, look))
			if opts and opts.stagger and not (opts and opts.noVert) and du > 0.1 then
				local segTop = math.min(vv + dv, v1)
				local segH = segTop - vv
				if segH > 0.06 then
					local uu = u0 + ((row % 2) * du * 0.5) + du * 0.5
					while uu < u1 - 0.06 do
						table.insert(
							pieces,
							Dress.box(f, "Jv", uu, (vv + segTop) * 0.5, z, th, segH, 0.012, look)
						)
						if #pieces >= 50 then
							flush(chunkIdx)
							chunkIdx += 1
						end
						uu += du
					end
				end
			end
			if #pieces >= 50 then
				flush(chunkIdx)
				chunkIdx += 1
			end
			row += 1
			vv += dv
		end
	end

	if not (opts and opts.stagger) and not (opts and opts.noVert) and du > 0.1 then
		local uu = u0 + du
		while uu < u1 - 0.06 do
			table.insert(pieces, Dress.box(f, "Jv", uu, (v0 + v1) * 0.5, z, th, spanV, 0.012, look))
			if #pieces >= 50 then
				flush(chunkIdx)
				chunkIdx += 1
			end
			uu += du
		end
	end
	flush(chunkIdx)
end

-- 창대 아래 빗물 오염 자국(용접 1파트, 반투명 풍화 표현)
local function sillStain(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	col: Color3?,
	wOff: number?
)
	local stainCol = col or rgb(96, 92, 84)
	local look: Dress.Look = { color = stainCol, family = "painted_concrete" }
	local z = wOff or 0.014
	local pieces: { BasePart } = {
		Dress.box(f, "StL", u - su * 0.44, v - 0.24, z, 0.16, 0.44, 0.008, look),
		Dress.box(f, "StR", u + su * 0.44, v - 0.22, z, 0.16, 0.4, 0.008, look),
		Dress.box(f, "StTop", u, v - 0.05, z, su * 0.96, 0.08, 0.008, look),
	}
	if su >= 1.6 then
		table.insert(pieces, Dress.box(f, "StMid", u, v - 0.16, z, 0.14, 0.28, 0.008, look))
	end
	local uPart = safeWeld(f, pieces, "SillStain", look, false, false)
	if uPart then
		uPart.Transparency = 0.45
	end
end

-- 에어컨 실외기 + 팬 그릴 + 벽면 L브래킷/바닥 받침 + 단열 냉매배관(벽부착 CanCollide=false, 지면만 옵션 true)
local function acUnit(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	opts: {
		ground: boolean?,
		bodyCol: Color3?,
		scale: number?,
		hoseSide: number?,
		hoseLen: number?,
		doubleStack: boolean?,
	}?
)
	local sc = (opts and opts.scale) or 1.0
	local isGround = (opts and opts.ground) == true
	local bodyCol = (opts and opts.bodyCol) or rgb(228, 226, 220)
	local bodyLook: Dress.Look = { color = bodyCol, material = METAL }
	local grilleLook: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local brkLook: Dress.Look = { color = rgb(110, 114, 120), material = METAL }
	local hoseLook: Dress.Look = { color = rgb(212, 206, 194) }
	local hs = (opts and opts.hoseSide) or 1
	local bw, bh, bd = 0.82 * sc, 0.58 * sc, 0.34 * sc
	local stacks = if opts and opts.doubleStack then 2 else 1

	local bodyPieces: { BasePart } = {}
	local grillePieces: { BasePart } = {}
	local brkPieces: { BasePart } = {}
	local hosePieces: { BasePart } = {}

	for layer = 0, stacks - 1 do
		local lv = v + layer * (bh + 0.14 * sc)
		local cw = w + bd * 0.5
		table.insert(bodyPieces, Dress.box(f, "AcBox", u, lv, cw, bw, bh, bd, bodyLook))
		table.insert(
			bodyPieces,
			Dress.box(
				f,
				"AcLid",
				u,
				lv + bh * 0.5 + 0.015,
				cw,
				bw + 0.03,
				0.03,
				bd + 0.03,
				bodyLook
			)
		)
		local fanU = u - bw * 0.14 * hs
		local fanR = bh * 0.76
		table.insert(
			grillePieces,
			Dress.box(f, "AcFan", fanU, lv, cw + bd * 0.5 + 0.01, fanR, fanR, 0.025, grilleLook)
		)
		table.insert(
			grillePieces,
			Dress.box(
				f,
				"AcBarH",
				fanU,
				lv,
				cw + bd * 0.5 + 0.026,
				fanR + 0.04,
				0.025,
				0.018,
				grilleLook
			)
		)
		table.insert(
			grillePieces,
			Dress.box(
				f,
				"AcBarV",
				fanU,
				lv,
				cw + bd * 0.5 + 0.026,
				0.025,
				fanR + 0.04,
				0.018,
				grilleLook
			)
		)
		for _, bs in { -0.32, 0.32 } do
			local bu = u + bw * bs
			if isGround and layer == 0 then
				table.insert(
					brkPieces,
					Dress.box(
						f,
						"AcPad",
						bu,
						lv - bh * 0.5 - 0.04,
						cw,
						0.1,
						0.08,
						bd + 0.04,
						brkLook
					)
				)
			else
				table.insert(
					brkPieces,
					Dress.box(
						f,
						"AcBrkH",
						bu,
						lv - bh * 0.5 - 0.025,
						cw,
						0.045,
						0.045,
						bd + 0.06,
						brkLook
					)
				)
				table.insert(
					brkPieces,
					Dress.box(
						f,
						"AcBrkV",
						bu,
						lv - bh * 0.5 - 0.16,
						w + 0.025,
						0.045,
						0.3,
						0.045,
						brkLook
					)
				)
			end
		end
		local pipeU = u + hs * (bw * 0.5 + 0.05)
		table.insert(
			hosePieces,
			Dress.box(
				f,
				"AcHoseIn",
				pipeU,
				lv - bh * 0.18,
				w + bd * 0.32,
				0.065,
				0.065,
				bd * 0.65,
				hoseLook
			)
		)
	end

	local hoseDrop = (opts and opts.hoseLen) or (if stacks == 2 then bh + 0.55 else 0.52)
	local pipeU = u + hs * (bw * 0.5 + 0.07)
	table.insert(
		hosePieces,
		Dress.box(
			f,
			"AcHoseRun",
			pipeU,
			v + (stacks - 1) * bh * 0.45,
			w + 0.04,
			0.065,
			hoseDrop,
			0.065,
			hoseLook
		)
	)

	safeWeld(f, bodyPieces, "ACUnit", bodyLook, isGround, true)
	safeWeld(f, grillePieces, "ACGrille", grilleLook, false, false)
	safeWeld(f, brkPieces, "ACBracket", brkLook, false, false)
	safeWeld(f, hosePieces, "ACHose", hoseLook, false, false)
end

-- 도시가스 배관(노랑/회색 입상관) + 용접 계량기함 + 차단 밸브(3파트)
local function gasMeterPipe(
	f: Dress.Face,
	u: number,
	vTop: number,
	col: Color3?,
	opts: {
		wOff: number?,
		meterV: number?,
		meterCount: number?,
	}?
)
	local pipeLook: Dress.Look = { color = col or rgb(222, 186, 46), material = METAL }
	local boxLook: Dress.Look = { color = rgb(184, 188, 190), material = METAL }
	local valveLook: Dress.Look = { color = rgb(188, 44, 44), material = METAL }
	local z = (opts and opts.wOff) or 0.08
	local meterV = (opts and opts.meterV) or 1.48
	local count = math.clamp((opts and opts.meterCount) or 1, 1, 4)

	local pipePieces: { BasePart } = {
		Dress.box(
			f,
			"GpRiser",
			u,
			vTop * 0.5,
			z + 0.04,
			0.048,
			math.max(0.4, vTop - 0.06),
			0.048,
			pipeLook
		),
		Dress.box(f, "GpTop", u, vTop - 0.08, z, 0.048, 0.048, 0.14, pipeLook),
	}
	local cv = 0.8
	while cv < vTop - 0.3 do
		table.insert(
			pipePieces,
			Dress.box(f, "GpClamp", u, cv, z + 0.025, 0.085, 0.03, 0.06, pipeLook)
		)
		cv += 1.85
	end
	if count > 1 then
		table.insert(
			pipePieces,
			Dress.box(
				f,
				"GpMani",
				u + (count - 1) * 0.14,
				meterV + 0.22,
				z + 0.05,
				count * 0.28,
				0.04,
				0.04,
				pipeLook
			)
		)
	end
	safeWeld(f, pipePieces, "GasPipe", pipeLook, false, false)

	local meterPieces: { BasePart } = {}
	for idx = 0, count - 1 do
		local mu = u + idx * 0.28 + 0.16
		table.insert(
			meterPieces,
			Dress.box(f, "GmBox", mu, meterV, z + 0.08, 0.22, 0.28, 0.15, boxLook)
		)
		table.insert(
			meterPieces,
			Dress.box(f, "GmDial", mu, meterV + 0.03, z + 0.16, 0.12, 0.08, 0.02, boxLook)
		)
	end
	safeWeld(f, meterPieces, "GasMeterBox", boxLook, false, false)

	local valvePieces: { BasePart } = {
		Dress.box(f, "GvBody", u, meterV - 0.3, z + 0.055, 0.075, 0.08, 0.06, valveLook),
		Dress.box(f, "GvHandle", u + 0.05, meterV - 0.3, z + 0.08, 0.11, 0.025, 0.025, valveLook),
	}
	safeWeld(f, valvePieces, "GasValve", valveLook, false, false)
end

-- 우수관(선홈통) + 상단 집수 호퍼 + 벽면 클램프 + 하단 토출 엘보(용접 1파트)
local function downpipe(
	f: Dress.Face,
	u: number,
	vTop: number,
	col: Color3?,
	opts: {
		wOff: number?,
		vBot: number?,
		diameter: number?,
	}?
)
	local look: Dress.Look = { color = col or rgb(138, 142, 148), material = METAL }
	local z = (opts and opts.wOff) or 0.06
	local vBot = (opts and opts.vBot) or 0.18
	local dia = (opts and opts.diameter) or 0.095
	local runH = math.max(0.4, vTop - vBot - 0.14)
	local pieces: { BasePart } = {
		Dress.box(f, "DpPipe", u, vBot + runH * 0.5, z + dia * 0.5, dia, runH, dia, look),
		Dress.box(f, "DpHopper", u, vTop - 0.12, z + dia * 0.75, dia * 2.2, 0.24, dia * 1.8, look),
		Dress.box(f, "DpElbow", u, vBot, z + dia * 1.15, dia * 1.05, dia * 1.05, dia * 1.5, look),
	}
	local cv = vBot + 0.9
	while cv < vTop - 0.5 do
		table.insert(
			pieces,
			Dress.box(f, "DpClamp", u, cv, z + dia * 0.4, dia + 0.045, 0.035, dia + 0.03, look)
		)
		cv += 2.2
	end
	safeWeld(f, pieces, "Downpipe", look, false, false)
end

-- 외벽 설비 묶음: 환기 후드/루버, 전기·통신 계량기함, CCTV 카메라, 외벽 등기구(Neon)
local function wallUtils(
	f: Dress.Face,
	opts: {
		wOff: number?,
		vents: { { u: number, v: number, size: number?, louver: boolean? } }?,
		meterBox: { u: number, v: number, su: number?, sv: number?, col: Color3? }?,
		cctv: { u: number, v: number, yaw: number? }?,
		lamps: { { u: number, v: number, col: Color3?, bulbCol: Color3? } }?,
	}
)
	local z = opts.wOff or 0.06
	if opts.vents and #opts.vents > 0 then
		local vLook: Dress.Look = { color = rgb(186, 190, 194), material = METAL }
		local vPieces: { BasePart } = {}
		for _, vt in opts.vents do
			local sz = vt.size or 0.24
			table.insert(
				vPieces,
				Dress.box(f, "VtPlate", vt.u, vt.v, z + 0.02, sz, sz, 0.04, vLook)
			)
			if vt.louver then
				for idx = -1, 1 do
					table.insert(
						vPieces,
						Dress.box(
							f,
							"VtLouv",
							vt.u,
							vt.v + idx * sz * 0.26,
							z + 0.05,
							sz * 0.82,
							0.025,
							0.04,
							vLook
						)
					)
				end
			else
				table.insert(
					vPieces,
					Dress.box(
						f,
						"VtHood",
						vt.u,
						vt.v + sz * 0.08,
						z + sz * 0.34,
						sz * 0.88,
						sz * 0.72,
						sz * 0.6,
						vLook
					)
				)
			end
		end
		safeWeld(f, vPieces, "WallVents", vLook, false, false)
	end

	if opts.meterBox then
		local mb = opts.meterBox
		local mLook: Dress.Look = { color = mb.col or rgb(194, 196, 194), material = METAL }
		local msu, msv = mb.su or 0.44, mb.sv or 0.58
		local mPieces: { BasePart } = {
			Dress.box(f, "EbBox", mb.u, mb.v, z + 0.09, msu, msv, 0.16, mLook),
			Dress.box(f, "EbDoor", mb.u, mb.v, z + 0.175, msu - 0.04, msv - 0.04, 0.025, mLook),
			Dress.box(
				f,
				"EbPipe",
				mb.u - msu * 0.25,
				mb.v + msv * 0.5 + 0.35,
				z + 0.04,
				0.04,
				0.7,
				0.04,
				mLook
			),
		}
		safeWeld(f, mPieces, "CableBox", mLook, false, false)
	end

	if opts.cctv then
		local cam = opts.cctv
		local cLook: Dress.Look = { color = rgb(232, 234, 236), material = METAL }
		local yaw = math.rad(cam.yaw or 18)
		local camPieces: { BasePart } = {
			Dress.box(f, "CamBase", cam.u, cam.v, z + 0.025, 0.1, 0.12, 0.04, cLook),
			Dress.box(f, "CamArm", cam.u, cam.v, z + 0.15, 0.035, 0.035, 0.24, cLook),
		}
		local body =
			Dress.box(f, "CamBody", cam.u, cam.v - 0.03, z + 0.32, 0.095, 0.095, 0.24, cLook)
		body.CFrame = f.cf
			* CFrame.new(Vector3.new(cam.u, cam.v - 0.03, z + 0.32) * SPM)
			* CFrame.Angles(-0.24, yaw, 0)
		table.insert(camPieces, body)
		safeWeld(f, camPieces, "CCTV", cLook, false, false)
		local lens = Dress.box(
			f,
			"CCTVLens",
			cam.u,
			cam.v - 0.06,
			z + 0.43,
			0.075,
			0.075,
			0.03,
			{ color = INK, material = METAL }
		)
		lens.CFrame = f.cf
			* CFrame.new(Vector3.new(cam.u, cam.v - 0.06, z + 0.43) * SPM)
			* CFrame.Angles(-0.24, yaw, 0)
	end

	if opts.lamps and #opts.lamps > 0 then
		local firstLamp = opts.lamps[1]
		local fixLook: Dress.Look = { color = firstLamp.col or INK, material = METAL }
		local bulbLook: Dress.Look = {
			color = firstLamp.bulbCol or rgb(255, 226, 170),
			material = Enum.Material.Neon,
		}
		local fixPieces: { BasePart } = {}
		local bulbPieces: { BasePart } = {}
		for _, lp in opts.lamps do
			table.insert(
				fixPieces,
				Dress.box(f, "LpBase", lp.u, lp.v, z + 0.03, 0.09, 0.16, 0.05, fixLook)
			)
			table.insert(
				fixPieces,
				Dress.box(f, "LpArm", lp.u, lp.v + 0.04, z + 0.12, 0.04, 0.04, 0.16, fixLook)
			)
			table.insert(
				fixPieces,
				Dress.box(f, "LpCap", lp.u, lp.v + 0.06, z + 0.22, 0.18, 0.05, 0.18, fixLook)
			)
			table.insert(
				bulbPieces,
				Dress.box(f, "LpBulb", lp.u, lp.v - 0.04, z + 0.22, 0.12, 0.16, 0.12, bulbLook)
			)
		end
		safeWeld(f, fixPieces, "WallLampFixture", fixLook, false, false)
		safeWeld(f, bulbPieces, "WallLampBulb", bulbLook, false, false)
	end
end

-- 옥상 설비: 계단실 옥탑(문·두겁돌), 물탱크+철제 가대, 용접 옥상 난간, 환기구, 옥상 실외기
local function rooftopGear(
	b: Dress.Building,
	topV: number,
	opts: {
		penthouse: {
			u: number?,
			d: number?,
			su: number?,
			sd: number?,
			h: number?,
			look: Dress.Look?,
			copingCol: Color3?,
			doorFace: string?,
		}?,
		waterTank: {
			u: number?,
			d: number?,
			style: string?,
			col: Color3?,
			radius: number?,
			h: number?,
			standH: number?,
		}?,
		guardrail: {
			height: number?,
			col: Color3?,
			inset: number?,
			sides: { string }?,
		}?,
		vents: { { u: number, d: number, h: number?, r: number? } }?,
		roofAC: { { u: number, d: number, count: number? } }?,
	}
)
	local F = b.front
	if opts.penthouse then
		local ph = opts.penthouse
		local pu = ph.u or (-b.W * 0.24)
		local pd = ph.d or (b.D * 0.62)
		local psu = ph.su or math.min(3.4, b.W * 0.34)
		local psd = ph.sd or math.min(3.8, b.D * 0.34)
		local phH = ph.h or 2.65
		local phLook: Dress.Look = ph.look
			or { color = rgb(192, 190, 186), family = "painted_concrete" }
		local copLook: Dress.Look = { color = ph.copingCol or rgb(78, 82, 88), material = METAL }

		Dress.box(F, "StairHead", pu, topV + phH * 0.5, -pd, psu, phH, psd, phLook, true)
		Dress.box(
			F,
			"StairHeadCap",
			pu,
			topV + phH + 0.08,
			-pd,
			psu + 0.16,
			0.16,
			psd + 0.16,
			copLook
		)
		local doorFace = ph.doorFace or "front"
		local du, dw, dsu, dsw = pu, -pd + psd * 0.5 + 0.03, 0.95, 0.06
		if doorFace == "back" then
			dw = -pd - psd * 0.5 - 0.03
		elseif doorFace == "right" then
			du = pu + psu * 0.5 + 0.03
			dw = -pd
			dsu, dsw = 0.06, 0.95
		elseif doorFace == "left" then
			du = pu - psu * 0.5 - 0.03
			dw = -pd
			dsu, dsw = 0.06, 0.95
		end
		Dress.box(
			F,
			"StairHeadDoor",
			du,
			topV + 1.05,
			dw,
			dsu,
			2.05,
			dsw,
			{ color = rgb(88, 94, 102), material = METAL }
		)
	end

	if opts.waterTank then
		local wt = opts.waterTank
		local tu = wt.u or (b.W * 0.24)
		local td = wt.d or (b.D * 0.68)
		local r = wt.radius or 0.72
		local th = wt.h or 1.55
		local standH = wt.standH or 0.65
		local steelLook: Dress.Look = { color = rgb(92, 96, 104), material = METAL }

		local standPieces: { BasePart } = {
			Dress.box(
				F,
				"WtTopF",
				tu,
				topV + standH,
				-td + r * 0.65,
				r * 1.5,
				0.06,
				0.06,
				steelLook
			),
			Dress.box(
				F,
				"WtTopB",
				tu,
				topV + standH,
				-td - r * 0.65,
				r * 1.5,
				0.06,
				0.06,
				steelLook
			),
			Dress.box(
				F,
				"WtTopL",
				tu - r * 0.65,
				topV + standH,
				-td,
				0.06,
				0.06,
				r * 1.5,
				steelLook
			),
			Dress.box(
				F,
				"WtTopR",
				tu + r * 0.65,
				topV + standH,
				-td,
				0.06,
				0.06,
				r * 1.5,
				steelLook
			),
		}
		for _, sx in { -0.65, 0.65 } do
			for _, sz in { -0.65, 0.65 } do
				table.insert(
					standPieces,
					Dress.box(
						F,
						"WtLeg",
						tu + sx * r,
						topV + standH * 0.5,
						-td + sz * r,
						0.06,
						standH,
						0.06,
						steelLook
					)
				)
			end
		end
		safeWeld(F, standPieces, "WaterTankStand", steelLook, false, true)

		if wt.style == "panel" then
			local tankLook: Dress.Look = { color = wt.col or rgb(228, 230, 224), material = METAL }
			Dress.box(
				F,
				"WaterTank",
				tu,
				topV + standH + th * 0.5 + 0.03,
				-td,
				r * 2.0,
				th,
				r * 2.0,
				tankLook,
				true
			)
		else
			local tankLook: Dress.Look = { color = wt.col or rgb(194, 198, 204), material = METAL }
			local cyl = Dress.box(
				F,
				"WaterTank",
				tu,
				topV + standH + th * 0.5 + 0.03,
				-td,
				th,
				r * 2.0,
				r * 2.0,
				tankLook,
				true
			)
			cyl.Shape = Enum.PartType.Cylinder
			cyl.CFrame = F.cf
				* CFrame.new(Vector3.new(tu, topV + standH + th * 0.5 + 0.03, -td) * SPM)
				* CFrame.Angles(0, 0, math.pi * 0.5)
			local cap = Dress.box(
				F,
				"WaterTankCap",
				tu,
				topV + standH + th + 0.1,
				-td,
				0.14,
				r * 0.72,
				r * 0.72,
				tankLook
			)
			cap.Shape = Enum.PartType.Cylinder
			cap.CFrame = F.cf
				* CFrame.new(Vector3.new(tu, topV + standH + th + 0.1, -td) * SPM)
				* CFrame.Angles(0, 0, math.pi * 0.5)
		end
	end

	if opts.guardrail then
		local gr = opts.guardrail
		local gh = gr.height or 0.92
		local gCol = gr.col or rgb(116, 120, 126)
		local inset = gr.inset or 0.18
		local sideMap: { [string]: Dress.Face } = {
			front = b.front,
			back = b.back,
			left = b.left,
			right = b.right,
		}
		local sides = gr.sides or { "front", "back", "left", "right" }
		local gLook: Dress.Look = { color = gCol, material = METAL }
		for _, sideKey in sides do
			local sf = sideMap[sideKey]
			if sf then
				local span = math.max(1.2, sf.width - inset * 2)
				local gPieces: { BasePart } = {
					Dress.box(sf, "RgTop", 0, topV + gh, -inset, span, 0.045, 0.045, gLook),
					Dress.box(sf, "RgMid", 0, topV + gh * 0.5, -inset, span, 0.035, 0.035, gLook),
				}
				local postN = math.clamp(math.floor(span / 1.4), 2, 16)
				for idx = 0, postN do
					local pu = -span * 0.5 + span * idx / postN
					table.insert(
						gPieces,
						Dress.box(sf, "RgPost", pu, topV + gh * 0.5, -inset, 0.04, gh, 0.04, gLook)
					)
				end
				safeWeld(sf, gPieces, "RoofGuardrail", gLook, false, false)
			end
		end
	end

	if opts.vents and #opts.vents > 0 then
		local vLook: Dress.Look = { color = rgb(164, 168, 174), material = METAL }
		local vPieces: { BasePart } = {}
		for _, rv in opts.vents do
			local vh = rv.h or 0.72
			local vr = rv.r or 0.14
			table.insert(
				vPieces,
				Dress.box(F, "RvPipe", rv.u, topV + vh * 0.5, -rv.d, vr * 2, vh, vr * 2, vLook)
			)
			table.insert(
				vPieces,
				Dress.box(F, "RvCap", rv.u, topV + vh + 0.06, -rv.d, vr * 3.2, 0.1, vr * 3.2, vLook)
			)
		end
		safeWeld(F, vPieces, "RoofVents", vLook, false, true)
	end

	if opts.roofAC and #opts.roofAC > 0 then
		local acLook: Dress.Look = { color = rgb(216, 218, 214), material = METAL }
		local topGrille: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
		local acPieces: { BasePart } = {}
		local grPieces: { BasePart } = {}
		for _, rac in opts.roofAC do
			local cnt = math.clamp(rac.count or 2, 1, 4)
			for idx = 0, cnt - 1 do
				local au = rac.u + (idx - (cnt - 1) * 0.5) * 1.15
				table.insert(
					acPieces,
					Dress.box(F, "RacBox", au, topV + 0.52, -rac.d, 0.92, 0.92, 0.65, acLook)
				)
				table.insert(
					grPieces,
					Dress.box(F, "RacTop", au, topV + 0.99, -rac.d, 0.64, 0.04, 0.48, topGrille)
				)
			end
		end
		safeWeld(F, acPieces, "RoofAC", acLook, false, true)
		safeWeld(F, grPieces, "RoofACGrille", topGrille, false, false)
	end
end

-- 점포 앞 실물 소품(사진에 실제 보이는 것만 배치! 출입문 통로 보호를 위해 기본 CanCollide=false)
-- 화분 잎은 반드시 LeafyGrass 로 두어 MeshTemplates.placeShrub 실제 식생 메시를 생성(구체 금지).
local function streetProps(
	f: Dress.Face,
	spec: {
		pots: {
			{
				u: number,
				w: number?,
				potCol: Color3?,
				leafCol: Color3?,
				size: number?,
			}
		}?,
		crates: {
			{
				u: number,
				w: number?,
				col: Color3?,
				stack: number?,
			}
		}?,
		aFrames: {
			{
				u: number,
				w: number?,
				yaw: number?,
				boardCol: Color3?,
				frameCol: Color3?,
				labels: { Dress.Label },
				su: number?,
				sv: number?,
			}
		}?,
		cafeSets: {
			{
				u: number,
				w: number?,
				tableCol: Color3?,
				chairCol: Color3?,
			}
		}?,
		mailboxes: {
			{
				u: number,
				v: number?,
				w: number?,
				col: Color3?,
			}
		}?,
		bollards: {
			{
				u: number,
				w: number?,
				col: Color3?,
			}
		}?,
		tires: {
			{
				u: number,
				w: number?,
				stack: number?,
			}
		}?,
	}
)
	if spec.pots then
		for _, pt in spec.pots do
			local sz = pt.size or 1.0
			local pw = pt.w or 0.52
			local potH = 0.34 * sz
			local potW = 0.32 * sz
			Dress.box(
				f,
				"PlantPot",
				pt.u,
				potH * 0.5,
				pw,
				potW,
				potH,
				potW,
				{ color = pt.potCol or rgb(166, 98, 72), family = "painted_concrete" },
				false
			)
			local leafH = math.max(0.28, 0.54 * sz)
			Dress.box(
				f,
				"PotShrub",
				pt.u,
				potH + leafH * 0.45,
				pw,
				0.44 * sz,
				leafH,
				0.44 * sz,
				{ color = pt.leafCol or rgb(68, 108, 56), material = Enum.Material.LeafyGrass },
				false
			)
		end
	end

	if spec.crates then
		for _, cr in spec.crates do
			local cw = cr.w or 0.55
			local stack = math.clamp(cr.stack or 1, 1, 3)
			local cLook: Dress.Look = { color = cr.col or rgb(46, 98, 168) }
			local cPieces: { BasePart } = {}
			for layer = 0, stack - 1 do
				local cy = 0.16 + layer * 0.31
				table.insert(cPieces, Dress.box(f, "CrBody", cr.u, cy, cw, 0.52, 0.28, 0.38, cLook))
				table.insert(
					cPieces,
					Dress.box(f, "CrRim", cr.u, cy + 0.13, cw, 0.55, 0.04, 0.41, cLook)
				)
			end
			safeWeld(f, cPieces, "PlasticCrate", cLook, false, true)
		end
	end

	if spec.aFrames then
		for _, af in spec.aFrames do
			local aw = af.w or 0.72
			local su = af.su or 0.54
			local sv = af.sv or 0.86
			local yaw = math.rad(af.yaw or 0)
			local fLook: Dress.Look = { color = af.frameCol or rgb(48, 50, 54), material = METAL }
			local localFace: Dress.Face = {
				cf = f.cf * CFrame.new(Vector3.new(af.u, 0, aw) * SPM) * CFrame.Angles(0, yaw, 0),
				width = su,
				parent = f.parent,
			}
			local legPieces: { BasePart } = {}
			for _, sideX in { -su * 0.5, su * 0.5 } do
				local legF = Dress.box(
					localFace,
					"AfLegF",
					sideX,
					sv * 0.52,
					0.09,
					0.035,
					sv + 0.14,
					0.035,
					fLook
				)
				legF.CFrame = localFace.cf
					* CFrame.new(Vector3.new(sideX, sv * 0.52, 0.09) * SPM)
					* CFrame.Angles(-0.18, 0, 0)
				table.insert(legPieces, legF)
				local legB = Dress.box(
					localFace,
					"AfLegB",
					sideX,
					sv * 0.52,
					-0.09,
					0.035,
					sv + 0.14,
					0.035,
					fLook
				)
				legB.CFrame = localFace.cf
					* CFrame.new(Vector3.new(sideX, sv * 0.52, -0.09) * SPM)
					* CFrame.Angles(0.18, 0, 0)
				table.insert(legPieces, legB)
			end
			table.insert(
				legPieces,
				Dress.box(localFace, "AfTop", 0, sv + 0.05, 0, su + 0.04, 0.04, 0.05, fLook)
			)
			safeWeld(localFace, legPieces, "AFrameStand", fLook, false, true)

			local boardFace: Dress.Face = {
				cf = localFace.cf
					* CFrame.new(Vector3.new(0, sv * 0.55, 0.1) * SPM)
					* CFrame.Angles(-0.18, 0, 0),
				width = su,
				parent = f.parent,
			}
			local signPart = Dress.sign(
				boardFace,
				0,
				0,
				0.02,
				su - 0.04,
				sv - 0.08,
				af.boardCol or WHITE,
				af.labels,
				{ lit = false }
			)
			signPart.Size = Vector3.new(su - 0.04, sv - 0.08, 0.025) * SPM
			signPart.CFrame = boardFace.cf * CFrame.new(0, 0, 0.02 * SPM)
			fitSignCanvas(signPart, su - 0.04, sv - 0.08, af.labels, 104)
		end
	end

	if spec.cafeSets then
		for _, cs in spec.cafeSets do
			local tw = cs.w or 0.92
			local tLook: Dress.Look =
				{ color = cs.tableCol or rgb(96, 68, 48), material = Enum.Material.WoodPlanks }
			local cLook: Dress.Look = { color = cs.chairCol or rgb(52, 54, 58), material = METAL }
			local top = Dress.box(f, "CafeTableTop", cs.u, 0.72, tw, 0.04, 0.68, 0.68, tLook, false)
			top.Shape = Enum.PartType.Cylinder
			top.CFrame = f.cf
				* CFrame.new(Vector3.new(cs.u, 0.72, tw) * SPM)
				* CFrame.Angles(0, 0, math.pi * 0.5)
			local tPieces: { BasePart } = {
				Dress.box(f, "CtPole", cs.u, 0.36, tw, 0.055, 0.7, 0.055, cLook),
				Dress.box(f, "CtBaseX", cs.u, 0.025, tw, 0.46, 0.04, 0.05, cLook),
				Dress.box(f, "CtBaseZ", cs.u, 0.025, tw, 0.05, 0.04, 0.46, cLook),
			}
			for _, sideSign in { -1, 1 } do
				local cu = cs.u + sideSign * 0.58
				table.insert(tPieces, Dress.box(f, "ChSeat", cu, 0.44, tw, 0.38, 0.04, 0.38, cLook))
				table.insert(
					tPieces,
					Dress.box(f, "ChBack", cu + sideSign * 0.17, 0.66, tw, 0.04, 0.4, 0.36, cLook)
				)
				for _, lx in { -0.15, 0.15 } do
					for _, lz in { -0.15, 0.15 } do
						table.insert(
							tPieces,
							Dress.box(f, "ChLeg", cu + lx, 0.22, tw + lz, 0.03, 0.44, 0.03, cLook)
						)
					end
				end
			end
			safeWeld(f, tPieces, "CafeSetFrame", cLook, false, true)
		end
	end

	if spec.mailboxes then
		for _, mb in spec.mailboxes do
			local mLook: Dress.Look = { color = mb.col or rgb(196, 42, 46), material = METAL }
			local mv = mb.v or 1.32
			local mw = mb.w or 0.16
			local mbPieces: { BasePart } = {
				Dress.box(f, "MbBody", mb.u, mv, mw + 0.07, 0.26, 0.36, 0.14, mLook),
				Dress.box(f, "MbLid", mb.u, mv + 0.19, mw + 0.09, 0.29, 0.04, 0.18, mLook),
				Dress.box(f, "MbSlot", mb.u, mv + 0.1, mw + 0.15, 0.18, 0.03, 0.025, mLook),
			}
			safeWeld(f, mbPieces, "WallMailbox", mLook, false, false)
		end
	end

	if spec.bollards then
		local bPieces: { BasePart } = {}
		local firstBol = spec.bollards[1]
		local bLook: Dress.Look = {
			color = (firstBol and firstBol.col) or rgb(164, 168, 174),
			material = METAL,
		}
		for _, bl in spec.bollards do
			local post = Dress.box(f, "BolPost", bl.u, 0.4, bl.w or 0.95, 0.8, 0.11, 0.11, bLook)
			post.Shape = Enum.PartType.Cylinder
			post.CFrame = f.cf
				* CFrame.new(Vector3.new(bl.u, 0.4, bl.w or 0.95) * SPM)
				* CFrame.Angles(0, 0, math.pi * 0.5)
			table.insert(bPieces, post)
		end
		safeWeld(f, bPieces, "Bollards", bLook, false, true)
	end

	if spec.tires then
		local tLook: Dress.Look = { color = rgb(36, 38, 42) }
		for _, tr in spec.tires do
			local tw = tr.w or 0.65
			local stack = math.clamp(tr.stack or 3, 1, 5)
			local tPieces: { BasePart } = {}
			for layer = 0, stack - 1 do
				local ty = 0.11 + layer * 0.22
				local tire = Dress.box(f, "Tire", tr.u, ty, tw, 0.21, 0.62, 0.62, tLook)
				tire.Shape = Enum.PartType.Cylinder
				tire.CFrame = f.cf
					* CFrame.new(Vector3.new(tr.u, ty, tw) * SPM)
					* CFrame.Angles(0, 0, math.pi * 0.5)
				table.insert(tPieces, tire)
			end
			safeWeld(f, tPieces, "TireStack", tLook, false, true)
		end
	end
end

-- Stage A 공용 헬퍼 레지스트리(builder-north / builder-south 분기 독립 컴파일·selene 무경고 유지)
local _FACADE_KIT: { [string]: any } = {
	safeWeld = safeWeld,
	fitSignCanvas = fitSignCanvas,
	signBox = signBox,
	roundBlade = roundBlade,
	rectBlade = rectBlade,
	windowSticker = windowSticker,
	menuBoard = menuBoard,
	doorDetail = doorDetail,
	shutterBox = shutterBox,
	ribbedAwning = ribbedAwning,
	wallJoints = wallJoints,
	sillStain = sillStain,
	acUnit = acUnit,
	gasMeterPipe = gasMeterPipe,
	downpipe = downpipe,
	wallUtils = wallUtils,
	rooftopGear = rooftopGear,
	streetProps = streetProps,
}

-- 1. 충효로 4468: 4층 회색 석재 블록 호텔 'hotel yam'(비대칭 파라펫 + 쌍둥이 아치 불투명 베이 + 북면 로비 + 동면 드라이브인 + 남면 옥상 간판).
-- 근거: K3lCastjvx(83°), cXLHtI2BJq(83°), Xx6IfOSdVw(172°), RRDI3dH6OV(172°), slJeTilfav(263°), yft87tuAMz(83°)
ChunghyoRo["충효로 4468"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 14.0
	local stone1F: Dress.Look = { color = rgb(138, 134, 134), family = "granite_panel" }
	local stoneUp: Dress.Look = { color = rgb(156, 152, 152), family = "granite_panel" }
	local plinthLook: Dress.Look = { color = rgb(74, 72, 76), family = "granite_panel" }
	local beltLook: Dress.Look = { color = rgb(122, 118, 120), family = "granite_panel" }
	local archTrim: Dress.Look = { color = rgb(74, 70, 72), family = "slate_stone" }
	local copingCol = rgb(48, 50, 54)
	local darkMetal: Dress.Look = { color = rgb(46, 48, 52), material = METAL }

	-- 좌우 돌출 윙(북측 좌윙 +0.55m 높은 비대칭 파라펫) + 중앙 후퇴부(d=0.9, v=13.4)
	Dress.mass(F, "LeftWing1F", -h, -2.2, 0, 3.6, 0, b.D, stone1F)
	Dress.mass(F, "RightWing1F", 2.2, h, 0, 3.6, 0, b.D, stone1F)
	Dress.mass(F, "LeftWingUp", -h, -2.2, 3.6, TOP + 0.55, 0, b.D, stoneUp)
	Dress.mass(F, "RightWingUp", 2.2, h, 3.6, TOP, 0, b.D, stoneUp)
	Dress.mass(F, "CenterCore", -2.2, 2.2, 0, 13.4, 0.9, b.D, stoneUp)

	local topCorniceLook: Dress.Look = { color = rgb(66, 64, 66), family = "slate_stone" }
	local copingLook: Dress.Look = { color = copingCol, material = METAL }
	local wingSpan = h - 2.2
	-- 윙별 단차 파라펫·두겁돌·상단 코니스(중앙 후퇴부 브릿지 금지!)
	Dress.box(
		F,
		"LeftParapetF",
		(-h - 2.2) * 0.5,
		TOP + 0.775,
		-0.1,
		wingSpan,
		0.45,
		0.22,
		stoneUp,
		true
	)
	Dress.box(
		F,
		"LeftCopingF",
		(-h - 2.2) * 0.5,
		TOP + 1.04,
		-0.1,
		wingSpan + 0.08,
		0.08,
		0.32,
		copingLook
	)
	Dress.box(
		F,
		"LeftTopCorniceF",
		(-h - 2.2) * 0.5,
		TOP + 0.42,
		0.09,
		wingSpan + 0.12,
		0.26,
		0.18,
		topCorniceLook
	)
	Dress.box(
		F,
		"RightParapetF",
		(2.2 + h) * 0.5,
		TOP + 0.225,
		-0.1,
		wingSpan,
		0.45,
		0.22,
		stoneUp,
		true
	)
	Dress.box(
		F,
		"RightCopingF",
		(2.2 + h) * 0.5,
		TOP + 0.49,
		-0.1,
		wingSpan + 0.08,
		0.08,
		0.32,
		copingLook
	)
	Dress.box(
		F,
		"RightTopCorniceF",
		(2.2 + h) * 0.5,
		TOP - 0.13,
		0.09,
		wingSpan + 0.12,
		0.26,
		0.18,
		topCorniceLook
	)
	Dress.box(F, "CenterParapetF", 0, 13.625, -1.0, 4.4, 0.45, 0.22, stoneUp, true)
	Dress.box(F, "CenterCopingF", 0, 13.89, -1.0, 4.48, 0.08, 0.32, copingLook)
	Dress.box(F, "CenterTopCorniceF", 0, 13.27, -0.82, 4.48, 0.26, 0.18, topCorniceLook)
	Dress.box(L, "ParapetL", 0, TOP + 0.775, -0.1, b.D, 0.45, 0.22, stoneUp, true)
	Dress.box(L, "CopingL", 0, TOP + 1.04, -0.1, b.D + 0.08, 0.08, 0.32, copingLook)
	Dress.box(L, "TopCorniceL", 0, TOP + 0.42, 0.09, b.D + 0.12, 0.26, 0.18, topCorniceLook)
	Dress.box(R, "ParapetR", 0, TOP + 0.225, -0.1, b.D, 0.45, 0.22, stoneUp, true)
	Dress.box(R, "CopingR", 0, TOP + 0.49, -0.1, b.D + 0.08, 0.08, 0.32, copingLook)
	Dress.box(R, "TopCorniceR", 0, TOP - 0.13, 0.09, b.D + 0.12, 0.26, 0.18, topCorniceLook)
	Dress.box(
		B,
		"ParapetBN",
		(2.2 + h) * 0.5,
		TOP + 0.775,
		-0.1,
		wingSpan,
		0.45,
		0.22,
		stoneUp,
		true
	)
	Dress.box(
		B,
		"CopingBN",
		(2.2 + h) * 0.5,
		TOP + 1.04,
		-0.1,
		wingSpan + 0.08,
		0.08,
		0.32,
		copingLook
	)
	Dress.box(
		B,
		"TopCorniceBN",
		(2.2 + h) * 0.5,
		TOP + 0.42,
		0.09,
		wingSpan + 0.12,
		0.26,
		0.18,
		topCorniceLook
	)
	Dress.box(
		B,
		"ParapetBS",
		(-h + 2.2) * 0.5,
		TOP + 0.225,
		-0.1,
		h + 2.2,
		0.45,
		0.22,
		stoneUp,
		true
	)
	Dress.box(B, "CopingBS", (-h + 2.2) * 0.5, TOP + 0.49, -0.1, h + 2.28, 0.08, 0.32, copingLook)
	Dress.box(
		B,
		"TopCorniceBS",
		(-h + 2.2) * 0.5,
		TOP - 0.13,
		0.09,
		h + 2.28,
		0.26,
		0.18,
		topCorniceLook
	)

	-- 전 면 기단·1/2층 돌출 코니스 띠(granite_panel 은 600mm 줄눈 자동 렌더링 → 수동 wallJoints 생략)
	for _, sf in { F, L, R, B } do
		Dress.box(sf, "Plinth", 0, 0.18, 0.04, sf.width, 0.36, 0.08, plinthLook)
		Dress.box(sf, "BeltCornice", 0, 3.74, 0.1, sf.width + 0.12, 0.38, 0.2, beltLook)
	end

	-- 전면(F) 양측 대형 아치형 불투명 회청 유리 베이(좌측 더 높음)
	local archSpecs = {
		{ u = -5.6, topV = 13.5 },
		{ u = 5.6, topV = 12.9 },
	}
	for _, asp in archSpecs do
		local botV = 4.2
		local rectTop = asp.topV - 1.35
		local rectH = rectTop - botV
		local midV = (botV + rectTop) * 0.5
		local surPieces: { BasePart } = {
			Dress.box(F, "ArL", asp.u - 1.68, midV, 0.09, 0.26, rectH, 0.18, archTrim),
			Dress.box(F, "ArR", asp.u + 1.68, midV, 0.09, 0.26, rectH, 0.18, archTrim),
			Dress.box(F, "ArSill", asp.u, botV - 0.12, 0.13, 3.75, 0.24, 0.26, archTrim),
			Dress.box(F, "ArCr1", asp.u, rectTop + 0.28, 0.09, 3.35, 0.42, 0.18, archTrim),
			Dress.box(F, "ArCr2", asp.u, rectTop + 0.72, 0.09, 2.75, 0.44, 0.18, archTrim),
			Dress.box(F, "ArCr3", asp.u, rectTop + 1.12, 0.09, 1.9, 0.38, 0.18, archTrim),
		}
		safeWeld(F, surPieces, "ArchSurround", archTrim, false, true)
		Dress.box(
			F,
			"ArchInfill",
			asp.u,
			(botV + asp.topV - 0.35) * 0.5,
			0.05,
			2.98,
			(asp.topV - 0.35) - botV,
			0.04,
			{ color = rgb(142, 146, 150), reflect = 0.08 }
		)
		local gridPieces: { BasePart } = {
			Dress.box(F, "AgV", asp.u, midV + 0.35, 0.085, 0.06, rectH + 0.8, 0.05, darkMetal),
		}
		for rIdx = 1, 5 do
			local rv = botV + rectH * rIdx / 5.5
			table.insert(
				gridPieces,
				Dress.box(F, "AgH", asp.u, rv, 0.085, 3.0, 0.06, 0.05, darkMetal)
			)
		end
		safeWeld(F, gridPieces, "ArchGrid", darkMetal, false, false)
		sillStain(F, asp.u, botV - 0.24, 3.4, rgb(104, 100, 102), 0.015)
	end

	-- 전면 중앙(F) 1층 드라이브인 입구 + 녹색 에폭시 바닥 + 후퇴 캐노피 + 'hotel yam'(BeltCornice 앞 w=0.22!) + 중앙 수직 청유리
	Dress.box(F, "DrivePortal", 0, 1.4, -0.88, 4.8, 2.78, 0.12, { color = rgb(34, 38, 42) })
	Dress.box(F, "DriveEpoxy", 0, 0.025, 0.2, 4.8, 0.04, 2.3, {
		color = rgb(44, 108, 86),
		family = "painted_concrete",
	})
	Dress.box(F, "PortalCanopy", 0, 3.35, -0.4, 4.9, 0.4, 1.0, beltLook)
	Dress.sign(F, 0, 3.72, 0.22, 3.3, 0.64, nil, {
		{ text = 'hotel <font color="#E8B828">yam</font>', color = WHITE, sy = 0.78, thick = 0.03 },
	})
	local driveBanner = Dress.sign(F, 0, 2.05, -0.78, 4.2, 1.05, rgb(208, 210, 212), {
		{ text = 'hotel <font color="#D4A424">yam</font>', color = rgb(98, 100, 104), sy = 0.56 },
	}, { lit = false })
	fitSignCanvas(driveBanner, 4.2, 1.05, {
		{ text = 'hotel <font color="#D4A424">yam</font>', color = rgb(98, 100, 104), sy = 0.56 },
	}, 112)
	Dress.window(F, 0, 4.65, 1.8, 0.85, {
		frame = INK,
		glass = rgb(42, 54, 64),
		cols = 2,
		w = -0.86,
	})
	Dress.window(F, 0, 9.6, 1.7, 4.6, {
		frame = INK,
		glass = rgb(78, 164, 216),
		cols = 1,
		rows = 3,
		w = -0.86,
	})
	Dress.plate(F, -h + 0.8, "4468")
	wallUtils(F, { wOff = -0.82, cctv = { u = -2.1, v = 2.95, yaw = 14 } })

	-- 전면 화단 + 원뿔형 상록 관목 6그루(PlanterBed 위에 LeafyGrass 직접 식재) + 좌측 볼라드
	for _, bed in { { -6.25, 6.5 }, { 6.25, 6.5 } } do
		Dress.box(F, "PlanterBed", bed[1], 0.22, 0.62, bed[2], 0.44, 0.82, plinthLook, false)
	end
	for _, con in
		{
			{ u = -8.4, h = 1.45, w = 0.92, col = rgb(42, 68, 38) },
			{ u = -6.2, h = 1.75, w = 1.02, col = rgb(46, 74, 40) },
			{ u = -4.1, h = 1.35, w = 0.88, col = rgb(40, 64, 36) },
			{ u = 4.1, h = 1.4, w = 0.9, col = rgb(42, 68, 38) },
			{ u = 6.2, h = 1.65, w = 0.98, col = rgb(46, 72, 40) },
			{ u = 8.4, h = 1.3, w = 0.85, col = rgb(40, 66, 36) },
		}
	do
		Dress.box(
			F,
			"ConiferShrub",
			con.u,
			0.44 + con.h * 0.5,
			0.62,
			con.w,
			con.h,
			con.w,
			{ color = con.col, material = Enum.Material.LeafyGrass },
			false
		)
	end
	streetProps(F, {
		bollards = { { u = -4.2, w = 1.45, col = rgb(224, 186, 42) } },
	})

	-- 북측면(L, 강남14길 29.7m): 북서 계단탑 + 로비 현관 + 1층 5베이 러스티케이트 창 + 2~4층 객실창
	Dress.window(L, 12.6, 8.7, 2.3, 10.2, {
		frame = INK,
		glass = rgb(78, 164, 216),
		cols = 2,
		rows = 6,
		w = 0.04,
	})
	doorDetail(L, 12.6, {
		width = 1.9,
		height = 2.35,
		wOff = 0.08,
		frameCol = INK,
		walkable = false,
		double = true,
		stepH = 0.14,
	})
	Dress.box(L, "LobbyCanopy", 12.6, 2.86, 0.48, 2.8, 0.24, 0.96, darkMetal)
	signBox(L, 12.6, 2.94, 1.03, 2.55, 0.48, rgb(28, 30, 34), rgb(28, 30, 34), {
		{ text = 'hotel <font color="#E8B828">yam</font>', color = WHITE, sy = 0.72 },
	}, { depth = 0.14 })
	windowSticker(L, 12.6, 1.6, 0.16, 1.15, 0.3, nil, {
		{ text = "hotel yam", color = rgb(238, 210, 118), sy = 0.78 },
	}, { lit = false })
	wallUtils(L, {
		wOff = 0.06,
		cctv = { u = 11.3, v = 2.8, yaw = -18 },
		lamps = { { u = 11.4, v = 2.2 }, { u = 13.8, v = 2.2 } },
	})
	local pilPieces: { BasePart } = {}
	for _, pu in { -14.0, -9.0, -4.0, 1.0, 6.0, 10.8 } do
		table.insert(pilPieces, Dress.box(L, "RustPil", pu, 1.85, 0.09, 0.85, 3.3, 0.14, stone1F))
	end
	safeWeld(L, pilPieces, "NorthPilasters", stone1F, false, true)
	local bayUs = { -11.5, -6.5, -1.5, 3.5, 8.5 }
	for _, bu in bayUs do
		Dress.window(L, bu, 1.95, 3.2, 1.35, {
			frame = rgb(56, 60, 66),
			glass = rgb(46, 58, 62),
			cols = 2,
			w = 0.04,
		})
	end
	local nTrimPieces: { BasePart } = {}
	for _, fv in { 6.2, 9.4, 12.2 } do
		for _, bu in bayUs do
			Dress.window(L, bu, fv, 1.65, 1.35, {
				frame = WHITE,
				glass = rgb(52, 68, 78),
				cols = 2,
				w = 0.04,
			})
			table.insert(
				nTrimPieces,
				Dress.box(L, "NtSill", bu, fv - 0.78, 0.11, 2.02, 0.16, 0.2, archTrim)
			)
			table.insert(
				nTrimPieces,
				Dress.box(L, "NtHead", bu, fv + 0.78, 0.1, 2.0, 0.14, 0.18, archTrim)
			)
		end
	end
	safeWeld(L, nTrimPieces, "NorthWinTrims", archTrim, false, false)
	downpipe(L, -14.5, TOP, rgb(126, 130, 136))

	-- 남측면(R, 29.7m): 2~4층 객실창 + 옥상 황금색 'hotel yam' 채널 간판(서측 충효로 모서리 -u=-9.5!)
	for _, fv in { 6.2, 9.4, 12.2 } do
		for _, ru in { -10.5, -3.5, 3.5, 10.5 } do
			Dress.window(R, ru, fv, 1.75, 1.35, {
				frame = rgb(78, 76, 78),
				glass = rgb(52, 68, 78),
				cols = 2,
				w = 0.04,
			})
		end
	end
	Dress.sign(R, -9.5, TOP + 0.75, 0.12, 4.4, 0.88, nil, {
		{ text = 'hotel <font color="#E8B828">yam</font>', color = WHITE, sy = 0.8, thick = 0.04 },
	})

	-- 동측 후면(B, 20.0m): 드라이브인 출입구 + 고무 커튼 띠 + 녹색 램프 + 'P' / '높이 제한 2.2m' + 실외기
	Dress.box(B, "RearDriveOpen", 3.5, 1.3, -0.05, 6.8, 2.55, 0.2, { color = rgb(28, 32, 36) })
	Dress.box(B, "RearEpoxy", 3.5, 0.025, 0.9, 6.8, 0.04, 1.7, {
		color = rgb(44, 114, 86),
		family = "painted_concrete",
	})
	local bafflePieces: { BasePart } = {}
	for bIdx = 0, 6 do
		table.insert(
			bafflePieces,
			Dress.box(B, "Baffle", 0.5 + bIdx * 1.0, 1.48, 0.08, 0.42, 2.05, 0.04, darkMetal)
		)
	end
	safeWeld(B, bafflePieces, "RubberBaffles", darkMetal, false, false)
	signBox(B, 8.8, 3.1, 0.09, 0.72, 0.72, rgb(42, 44, 48), rgb(42, 44, 48), {
		{ text = '<font color="#F0C030">P</font>', color = WHITE, sy = 0.78, thick = 0.03 },
	}, { canvasH = 104 })
	windowSticker(B, 3.5, 2.85, 0.15, 2.25, 0.3, rgb(220, 218, 212), {
		{ text = "높이 제한 2.2m", color = INK, sy = 0.76 },
	}, { lit = false, canvasH = 104 })
	Dress.window(B, -4.5, 8.2, 2.6, 6.6, {
		frame = archTrim.color,
		glass = rgb(138, 144, 148),
		cols = 2,
		rows = 4,
		w = 0.05,
	})
	Dress.window(B, 5.5, 8.2, 1.7, 6.4, {
		frame = INK,
		glass = rgb(78, 164, 216),
		cols = 1,
		rows = 4,
		w = 0.05,
	})
	acUnit(B, -8.4, 0.37, 0.02, { ground = true })
	downpipe(B, -9.6, TOP, rgb(126, 130, 136))
	wallUtils(B, { wOff = 0.06, meterBox = { u = -7.1, v = 1.45 } })
	streetProps(B, {
		pots = {
			{
				u = -5.8,
				w = 0.55,
				potCol = plinthLook.color,
				leafCol = rgb(56, 86, 44),
				size = 1.1,
			},
			{
				u = -3.8,
				w = 0.55,
				potCol = plinthLook.color,
				leafCol = rgb(52, 82, 42),
				size = 1.0,
			},
		},
	})
	rooftopGear(b, TOP, {
		penthouse = { u = -3.5, d = 15.0, su = 4.2, sd = 4.6, h = 2.6, look = stoneUp },
		vents = { { u = 4.5, d = 11.0 }, { u = 4.5, d = 18.0 } },
	})
end

-- 2. 충효로 4465: 2층 비대칭 2:1 현대 상가 'S빌딩'(좌 emart24·PASTA e PIZZA Vincero, 우 강남해피동물병원·혜윰필라테스, 서후면 강남2길 제2상가).
-- 근거: yft87tuAMz(263°), a4U0kls-9b(263°), 4lFR1kyjH1(84°), W8TzyOFNfC(84°)
ChunghyoRo["충효로 4465"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 8.2
	local ivory: Dress.Look = { color = rgb(174, 168, 162), family = "granite_panel" }
	local sideStone: Dress.Look = { color = rgb(168, 164, 158), family = "granite_panel" }
	local charcoal: Dress.Look = { color = rgb(44, 46, 52), family = "metal_panel" }
	local whiteRear: Dress.Look = { color = rgb(232, 230, 224), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, 6.8, 0, b.D, ivory)
	Dress.mass(F, "CrownMass", -h, h, 6.8, TOP, 0, b.D, charcoal)
	Dress.parapet(b, TOP, 0.32, charcoal, rgb(36, 38, 42))
	-- 상단 차콜 금속 크라운만 세로 리브 적용(ivory granite_panel 은 600mm 자동 줄눈 사용)
	wallJoints(F, -h + 0.1, h - 0.1, 6.82, TOP - 0.05, 0, 0.28, rgb(26, 28, 32), 0.018)

	-- 비대칭 2:1 분할: 우중심(u=+1.85) 차콜 계단실 포털 + 'S빌딩' + 번호판 4465
	local stairU = 1.85
	Dress.box(F, "CenterStair", stairU, 3.4, 0.08, 1.25, 6.8, 0.16, {
		color = rgb(42, 44, 50),
		family = "slate_stone",
	})
	doorDetail(F, stairU, {
		width = 1.12,
		height = 2.42,
		wOff = 0.16,
		frameCol = INK,
		walkable = false,
		double = false,
		stepH = 0.1,
	})
	signBox(F, stairU, 2.95, 0.2, 1.14, 0.36, rgb(38, 40, 44), rgb(38, 40, 44), {
		{ text = "S빌딩", color = WHITE, sy = 0.76 },
	}, { depth = 0.1, canvasH = 104 })
	Dress.plate(F, 1.38, "4465")

	-- 좌측 62%(-h+0.35..+1.15): 1층 emart24(반투명 유리로 내부 난색 글로우 투과!) + 차콜 리브 어닝 + 벽돌 단상, 2층 Vincero PASTA e PIZZA
	local l0, l1 = -h + 0.35, 1.15
	local lm, lw = (l0 + l1) * 0.5, l1 - l0
	Dress.box(F, "EmartBack", lm, 1.37, 0.04, lw, 2.3, 0.04, { color = rgb(34, 32, 30) })
	Dress.box(F, "EmartWarmGlow", lm, 1.45, 0.09, lw - 0.6, 1.45, 0.04, {
		color = rgb(252, 224, 156),
		material = Enum.Material.Neon,
	})
	local emGlass = Dress.box(F, "EmartFrontGlass", lm, 1.37, 0.165, lw, 2.3, 0.025, {
		color = rgb(44, 48, 52),
		reflect = 0.12,
	})
	emGlass.Transparency = 0.35
	emGlass.CastShadow = false
	local emMuls: { BasePart } = {
		Dress.box(
			F,
			"EmMulTop",
			lm,
			2.49,
			0.18,
			lw,
			0.055,
			0.06,
			{ color = INK, material = METAL }
		),
	}
	for mIdx = 0, 6 do
		table.insert(
			emMuls,
			Dress.box(F, "EmMulV", l0 + lw * mIdx / 6, 1.37, 0.18, 0.055, 2.3, 0.06, {
				color = INK,
				material = METAL,
			})
		)
	end
	safeWeld(F, emMuls, "EmartMullions", { color = INK, material = METAL }, false, false)
	doorDetail(F, -5.2, {
		width = 1.65,
		height = 2.28,
		wOff = 0.18,
		frameCol = INK,
		walkable = false,
		double = true,
		stepH = 0.1,
	})
	ribbedAwning(F, lm, 2.62, lw, 0.72, 0.3, rgb(34, 36, 40), rgb(52, 54, 60))
	signBox(F, lm, 3.04, 0.08, lw, 0.68, rgb(34, 36, 40), rgb(34, 36, 40), {
		{
			text = '<font color="#F2B824">emart</font><font color="#F4F4F4">24</font>',
			color = WHITE,
			sy = 0.74,
			thick = 0.03,
		},
	})
	Dress.box(F, "EmartYellowLine", lm, 2.68, 0.2, lw + 0.08, 0.055, 0.04, {
		color = rgb(242, 184, 36),
	})
	Dress.window(F, lm, 4.85, lw, 2.0, {
		frame = rgb(38, 40, 44),
		glass = rgb(56, 68, 78),
		cols = 6,
		rows = 3,
		w = 0.05,
	})
	Dress.box(F, "VinceroOval", lm - 2.35, 6.32, 0.03, 1.48, 0.62, 0.06, {
		color = rgb(124, 45, 70),
		material = METAL,
	})
	Dress.sign(F, lm - 2.35, 6.32, 0.07, 1.38, 0.46, nil, {
		{ text = "Vincero", color = WHITE, sy = 0.76 },
	})
	Dress.sign(F, lm + 1.0, 6.32, 0.04, 4.6, 0.68, nil, {
		{ text = "PASTA e PIZZA", color = rgb(34, 36, 42), sy = 0.78, thick = 0.03 },
	})
	-- PAIRS 실측: 출입문(-5.2) 우측 붉은 벽돌 단상(u=-4.2..+0.2) + 외부 보도 화단(w=1.45)
	Dress.box(F, "BrickDeck", -2.0, 0.2, 0.54, 4.4, 0.4, 0.96, {
		color = rgb(118, 62, 52),
		family = "brick_red",
	})
	streetProps(F, {
		aFrames = {
			{
				u = 0.55,
				w = 0.68,
				boardCol = rgb(238, 234, 224),
				frameCol = rgb(146, 84, 48),
				su = 0.54,
				sv = 1.25,
				labels = {
					{ text = "PASTA\nPIZZA", color = rgb(124, 45, 70), sy = 0.72, thick = 0.02 },
				},
			},
		},
		pots = {
			{
				u = -5.6,
				w = 1.45,
				potCol = rgb(92, 88, 84),
				leafCol = rgb(68, 96, 44),
				size = 0.85,
			},
			{
				u = -3.2,
				w = 1.45,
				potCol = rgb(92, 88, 84),
				leafCol = rgb(68, 96, 44),
				size = 0.85,
			},
			{
				u = -1.0,
				w = 1.45,
				potCol = rgb(92, 88, 84),
				leafCol = rgb(68, 96, 44),
				size = 0.85,
			},
		},
	})

	-- 우측 32%(+2.55..h-0.35): 1층 강남해피동물병원, 2층 HYEUM 혜윰필라테스
	local r0, r1 = 2.55, h - 0.35
	local rm, rw = (r0 + r1) * 0.5, r1 - r0
	glazing(F, r0, r1, 0.14, 2.52, 4, INK, rgb(68, 76, 82), true)
	Dress.box(
		F,
		"ClinicFrost",
		rm,
		1.05,
		0.2,
		rw - 0.1,
		0.95,
		0.015,
		{ color = rgb(234, 238, 240) }
	)
	doorDetail(F, 3.3, {
		width = 1.08,
		height = 2.35,
		wOff = 0.18,
		frameCol = INK,
		walkable = false,
		double = false,
		stepH = 0.08,
	})
	Dress.sign(F, rm, 3.04, 0.04, rw, 0.56, nil, {
		{
			text = '<font color="#2B6CB0">강남</font><font color="#D97724">해피</font><font color="#2C7A7B">동물병원</font>',
			color = INK,
			sy = 0.76,
			thick = 0.02,
		},
	})
	local pierDecal = Dress.sign(F, h - 0.22, 1.45, 0.02, 0.26, 1.55, nil, {
		{ text = "강\n남\n해\n피\n동\n물\n병\n원", color = rgb(64, 68, 74), sy = 0.9 },
	}, { lit = false })
	fitSignCanvas(
		pierDecal,
		0.26,
		1.55,
		{ { text = "강\n남\n해\n피\n동\n물\n병\n원", color = rgb(64, 68, 74), sy = 0.9 } },
		260
	)
	Dress.window(F, rm, 4.85, rw, 2.0, {
		frame = rgb(38, 40, 44),
		glass = rgb(52, 64, 74),
		cols = 4,
		rows = 2,
		w = 0.05,
	})
	Dress.box(F, "HyeumBadge", r0 + 0.55, 6.32, 0.03, 0.78, 0.56, 0.06, {
		color = rgb(168, 100, 150),
		material = METAL,
	})
	Dress.sign(F, r0 + 0.55, 6.32, 0.07, 0.7, 0.36, nil, {
		{ text = "HYEUM", color = WHITE, sy = 0.74 },
	})
	Dress.sign(F, rm + 0.45, 6.32, 0.04, rw - 0.85, 0.6, nil, {
		{ text = "혜윰필라테스", color = rgb(44, 42, 48), sy = 0.78, thick = 0.02 },
	})
	downpipe(F, -h + 0.12, 6.8, rgb(86, 90, 96))
	downpipe(F, h - 0.12, 6.8, rgb(86, 90, 96))
	wallUtils(F, {
		wOff = 0.1,
		cctv = { u = -0.8, v = 2.45, yaw = -14 },
		lamps = { { u = -4.2, v = 2.52 }, { u = -1.2, v = 2.52 }, { u = stairU, v = 2.6 } },
	})

	-- 서후면(B, 강남2길 제2상가!): 백색 가로 패널 + emart 24 돌출 + 빈체로 파스타 2F 원형 + 크림 차양 + 야외 테이블
	Dress.box(B, "RearWhiteClad", 0, 3.4, 0.06, b.W, 6.8, 0.1, whiteRear)
	wallJoints(
		B,
		-h + 0.1,
		h - 0.1,
		0.2,
		6.7,
		0.45,
		0,
		rgb(186, 184, 178),
		0.115,
		{ noVert = true }
	)
	Dress.box(B, "RearDarkStore", 3.7, 1.35, 0.1, 6.4, 2.7, 0.08, {
		color = rgb(40, 42, 46),
		family = "slate_stone",
	})
	Dress.window(
		B,
		-4.6,
		4.9,
		1.8,
		1.15,
		{ frame = WHITE, glass = rgb(52, 66, 76), cols = 2, w = 0.11 }
	)
	Dress.window(
		B,
		-2.0,
		4.9,
		1.8,
		1.15,
		{ frame = WHITE, glass = rgb(52, 66, 76), cols = 2, w = 0.11 }
	)
	Dress.window(B, 0.5, 5.2, 1.6, 1.12, {
		frame = INK,
		glass = rgb(50, 62, 72),
		cols = 2,
		rows = 2,
		w = 0.11,
	})
	Dress.window(
		B,
		3.3,
		5.0,
		0.85,
		1.15,
		{ frame = WHITE, glass = rgb(52, 66, 76), cols = 1, w = 0.11 }
	)
	doorDetail(B, -4.8, {
		width = 1.0,
		height = 2.15,
		wOff = 0.11,
		frameCol = rgb(62, 66, 72),
		walkable = false,
		double = false,
		solidLeaf = true,
		noMat = true,
	})
	doorDetail(B, 0.35, {
		width = 1.05,
		height = 2.25,
		wOff = 0.14,
		frameCol = INK,
		walkable = false,
		double = false,
		stepH = 0.08,
	})
	glazing(B, 1.4, h - 0.4, 0.25, 2.45, 4, INK, rgb(44, 48, 54), true)
	ribbedAwning(B, 4.05, 2.95, 5.4, 1.5, 0.44, rgb(224, 212, 182), rgb(138, 134, 128))
	signBox(B, 0.35, 3.08, 0.23, 1.16, 1.08, rgb(32, 34, 38), rgb(32, 34, 38), {
		{ text = '<font color="#F2B824">emart\n24</font>', color = WHITE, sy = 0.82, thick = 0.03 },
	}, { depth = 0.26, canvasH = 180 })
	local roundDisk = Dress.box(B, "VinceroRound", 1.95, 5.05, 0.15, 0.08, 1.56, 1.56, {
		color = rgb(242, 240, 236),
		material = METAL,
	})
	roundDisk.Shape = Enum.PartType.Cylinder
	roundDisk.CFrame = B.cf
		* CFrame.new(Vector3.new(1.95, 5.05, 0.15) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local roundSign = Dress.sign(B, 1.95, 5.05, 0.2, 1.32, 1.24, nil, {
		{ text = "빈체로\n파스타\n2F", color = INK, sy = 0.86, thick = 0.02 },
	})
	fitSignCanvas(
		roundSign,
		1.32,
		1.24,
		{ { text = "빈체로\n파스타\n2F", color = INK, sy = 0.86 } },
		240
	)
	menuBoard(B, 5.05, 5.05, 0.14, 3.1, 1.45, rgb(64, 62, 60), rgb(228, 222, 214), {
		{ text = "PASTA e PIZZA\nVincero", color = rgb(94, 52, 44), sy = 0.72, thick = 0.02 },
	}, { lit = false })
	acUnit(B, 0.08, 4.24, 0.11, { scale = 0.78, hoseSide = -1 })
	acUnit(B, 0.92, 4.24, 0.11, { scale = 0.78, hoseSide = 1 })
	downpipe(B, -h + 0.2, 6.8, rgb(146, 150, 156), { wOff = 0.11 })
	downpipe(B, h - 0.2, 6.8, rgb(146, 150, 156), { wOff = 0.11 })
	wallUtils(B, { wOff = 0.11, meterBox = { u = -3.8, v = 1.6 } })
	-- 노란 세로 A프레임 입간판: 거리뷰 원거리 판독 불가 → 빈 노란 판
	streetProps(B, {
		cafeSets = {
			{ u = 3.8, w = 1.35, tableCol = WHITE, chairCol = rgb(232, 232, 228) },
			{ u = 5.4, w = 1.35, tableCol = WHITE, chairCol = rgb(232, 232, 228) },
		},
		aFrames = {
			{ u = 2.6, w = 1.7, boardCol = rgb(238, 198, 44), labels = {} },
		},
		pots = {
			{
				u = 6.5,
				w = 0.95,
				potCol = rgb(88, 86, 82),
				leafCol = rgb(62, 102, 48),
				size = 0.95,
			},
		},
	})

	-- 좌우 측면 + 옥상 설비(granite_panel 은 600mm 자동 줄눈)
	for _, sf in { L, R } do
		Dress.box(sf, "SideClad", 0, 3.4, 0.04, sf.width, 6.8, 0.08, sideStone)
		Dress.window(
			sf,
			-2.5,
			4.9,
			1.6,
			1.15,
			{ frame = INK, glass = rgb(52, 66, 76), cols = 2, w = 0.08 }
		)
		Dress.window(
			sf,
			2.5,
			4.9,
			1.6,
			1.15,
			{ frame = INK, glass = rgb(52, 66, 76), cols = 2, w = 0.08 }
		)
	end
	rooftopGear(b, TOP, {
		penthouse = { u = 1.85, d = 10.5, su = 2.8, sd = 3.2, h = 2.2, look = charcoal },
		roofAC = { { u = -3.0, d = 8.5, count = 2 } },
		vents = { { u = -4.5, d = 12.0 }, { u = 4.5, d = 12.0 } },
	})
end

-- 3. 충효로 4462: 4층 청색 반사유리 커튼월 오피스 '인카금융서비스(주)' + 옥상 태양광 어레이 + L자 동후면 '아리랑 장례문화'.
-- 근거: hyrDV0TqZz(83°), mlr5f9bL9_(83°), PQm_bp0jl7(83°), aUkbN3aKyF(263°), yRdp9SrBwb(263°), vbN3CeoljR(263°)
ChunghyoRo["충효로 4462"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 14.0
	local stone: Dress.Look = { color = rgb(164, 166, 170), family = "granite_panel" }
	local spandrelLook: Dress.Look = { color = rgb(54, 72, 90), material = METAL }
	local whiteBand: Dress.Look = { color = rgb(230, 232, 234), family = "dryvit" }
	local solarLook: Dress.Look = { color = rgb(32, 42, 56), material = METAL, reflect = 0.16 }
	local steelLook: Dress.Look = { color = rgb(62, 68, 76), material = METAL }

	-- L자 매스: 전면 본체(d=0..16.8) + 동북측 돌출 윙(F u=-h..-1.5, d=16.8..b.D) → 동남측 실제 주차 중정 형성!
	local rearSplit = -1.5
	local cutD = math.max(12.0, b.D - 8.5)
	Dress.mass(F, "MainBlock", -h, h, 0, TOP, 0, cutD, stone)
	Dress.mass(F, "NorthRearWing", -h, rearSplit, 0, TOP, cutD, b.D, stone)
	-- L자 옥상 파라펫
	Dress.box(F, "ParapetF", 0, TOP + 0.28, -0.1, b.W, 0.55, 0.22, stone, true)
	Dress.box(F, "CopingF", 0, TOP + 0.58, -0.1, b.W + 0.1, 0.08, 0.34, steelLook)
	Dress.box(L, "ParapetL", 0, TOP + 0.28, -0.1, b.D, 0.55, 0.22, stone, true)
	Dress.box(L, "CopingL", 0, TOP + 0.58, -0.1, b.D + 0.1, 0.08, 0.34, steelLook)
	Dress.box(R, "ParapetR", -(b.D - cutD) * 0.5, TOP + 0.28, -0.1, cutD, 0.55, 0.22, stone, true)
	Dress.box(B, "ParapetBN", (1.5 + h) * 0.5, TOP + 0.28, -0.1, h - 1.5, 0.55, 0.22, stone, true)

	-- 전면(F): 양쪽 석재 기둥(1.6m, granite_panel 자동 줄눈) + 층별 청색 반사 커튼월 + 알루미늄 스팬드럴 띠
	local cwW = b.W - 3.2
	for _, fv in { 1.75, 5.2, 8.7, 12.2 } do
		Dress.window(F, 0, fv, cwW, 2.85, {
			frame = rgb(74, 86, 98),
			glass = rgb(72, 156, 218),
			cols = 8,
			rows = 1,
			w = 0.06,
		})
	end
	for _, sv in { 3.48, 6.95, 10.45 } do
		Dress.box(F, "Spandrel", 0, sv, 0.1, cwW + 0.1, 0.58, 0.12, spandrelLook)
	end
	-- 1층 우측 백색 불투명 시트 + 청색 띠(연속 유지) + 좌측 '임대' 우측 로비 출입문(PAIRS 실측 u=-5.2)
	Dress.box(F, "FrostFilm", 6.1, 1.2, 0.195, 8.6, 1.25, 0.02, { color = rgb(236, 240, 244) })
	Dress.box(F, "BlueAccentLine", 6.1, 1.25, 0.21, 8.6, 0.09, 0.015, { color = rgb(36, 92, 178) })
	doorDetail(F, -5.2, {
		width = 1.9,
		height = 2.45,
		wOff = 0.19,
		frameCol = rgb(62, 70, 78),
		walkable = false,
		double = true,
		stepH = 0.12,
	})
	Dress.sign(F, 2.2, 7.25, 0.22, 10.8, 1.05, nil, {
		{ text = "INCAR  인카금융서비스(주)", color = WHITE, sy = 0.74, thick = 0.03 },
	})
	windowSticker(F, -8.6, 1.65, 0.21, 2.55, 1.42, rgb(28, 30, 34), {
		{ text = '<font color="#F2D028">임대</font>', color = WHITE, sy = 0.76, thick = 0.04 },
	}, { lit = false, canvasH = 112 })
	Dress.plate(F, -h + 0.8, "4462")

	-- 옥상 남향 경사 태양광 어레이 2조(Z축 -25° 회전: 북고·남저 톱니 삼각 실루엣!) + 좌측 피뢰침 마스트
	for _, su in { -6.0, 5.2 } do
		local panel =
			Dress.box(F, "SolarArray", su, TOP + 1.72, -4.4, 7.2, 0.12, 3.0, solarLook, true)
		panel.CFrame = F.cf
			* CFrame.new(Vector3.new(su, TOP + 1.72, -4.4) * SPM)
			* CFrame.Angles(0, 0, math.rad(-25))
		local trussPieces: { BasePart } = {}
		for _, pz in { -3.2, -5.6 } do
			table.insert(
				trussPieces,
				Dress.box(F, "SolLegN", su - 3.0, TOP + 1.48, pz, 0.09, 2.95, 0.09, steelLook)
			)
			table.insert(
				trussPieces,
				Dress.box(F, "SolLegM", su, TOP + 0.84, pz, 0.09, 1.68, 0.09, steelLook)
			)
			table.insert(
				trussPieces,
				Dress.box(F, "SolLegS", su + 3.0, TOP + 0.22, pz, 0.09, 0.44, 0.09, steelLook)
			)
			table.insert(
				trussPieces,
				Dress.box(F, "SolTie", su - 1.5, TOP + 0.9, pz, 3.0, 0.07, 0.07, steelLook)
			)
		end
		safeWeld(F, trussPieces, "SolarFrame", steelLook, false, true)
	end
	Dress.box(F, "LightningMast", -10.8, TOP + 1.6, -1.8, 0.07, 3.2, 0.07, steelLook)

	-- 북측면(L, 주차장 개방면 25.3m): 전면 35% 코너 커튼월 + 후면 화강석 리본창 + 동북 모서리 청색 블랭크 간판
	for _, fv in { 1.75, 5.2, 8.7, 12.2 } do
		Dress.window(L, 8.0, fv, 7.8, 2.8, {
			frame = rgb(74, 86, 98),
			glass = rgb(72, 156, 218),
			cols = 4,
			w = 0.05,
		})
	end
	for _, fv in { 5.2, 8.7, 12.2 } do
		Dress.window(L, -4.2, fv, 13.4, 1.75, {
			frame = INK,
			glass = rgb(48, 104, 148),
			cols = 4,
			w = 0.04,
		})
	end
	-- 동북 모서리 원거리 사선 간판: 판독 불가 → 빈 청색 간판(벽면 밀착 w=0.08)
	signBox(
		L,
		-11.5,
		3.2,
		0.08,
		0.56,
		1.85,
		rgb(42, 86, 152),
		rgb(42, 86, 152),
		{},
		{ lit = false }
	)
	downpipe(L, -12.3, TOP, rgb(126, 132, 138))

	-- 남측면(R): 화강석 + 계단실 창
	for _, fv in { 5.2, 8.7, 12.2 } do
		Dress.window(R, -2.5, fv, 2.4, 1.65, { frame = INK, glass = rgb(52, 92, 124), cols = 2 })
	end

	-- 동후면(B, 강남14길 L자!): 북측 돌출 윙('아리랑 장례문화') + 남측 후퇴 주차 중정('INCAR' 후면 로비)
	local wingMid = (1.5 + h) * 0.5
	local wingW = h - 1.5
	for _, fv in { 5.2, 8.7, 12.2 } do
		Dress.window(B, wingMid, fv, wingW - 2.2, 2.55, {
			frame = rgb(74, 86, 98),
			glass = rgb(72, 156, 218),
			cols = 5,
			w = 0.05,
		})
	end
	glazing(B, 2.2, h - 0.9, 0.14, 2.65, 5, rgb(148, 152, 158), rgb(46, 86, 108), true)
	doorDetail(B, 6.2, {
		width = 1.08,
		height = 2.25,
		wOff = 0.18,
		frameCol = rgb(186, 190, 196),
		walkable = false,
		double = false,
		stepH = 0.08,
	})
	Dress.box(B, "ArirangDoorHood", 6.2, 2.42, 0.34, 1.38, 0.16, 0.42, {
		color = rgb(192, 194, 198),
		material = METAL,
	})
	signBox(B, 6.5, 3.12, 0.09, 6.1, 0.78, rgb(198, 202, 208), WHITE, {
		{
			text = '<font color="#CC2828">아리</font><font color="#E6A820">랑</font>  <font color="#222428">장례문화</font>',
			color = INK,
			sy = 0.76,
			thick = 0.03,
		},
	})
	signBox(B, 2.45, 3.12, 0.09, 1.85, 0.78, rgb(42, 54, 78), rgb(238, 240, 244), {
		{
			text = "후불제 상조회사\n장례의전행사(상담)\n예복대여, 유골함",
			color = rgb(34, 48, 78),
			sy = 0.86,
		},
	}, { lit = false })
	menuBoard(B, 8.6, 1.55, 0.22, 1.15, 1.65, rgb(186, 192, 196), WHITE, {
		{
			text = '<font color="#2C6E49">우리동네힐링샵</font>\n독소배출·피부상담\n통증상담',
			color = rgb(44, 54, 50),
			sy = 0.82,
		},
	}, { lit = false })
	windowSticker(B, 6.2, 1.45, 0.22, 0.82, 0.32, nil, {
		{ text = "우리동네힐링샵", color = WHITE, sy = 0.72 },
	}, { lit = false, solidGlass = true })
	downpipe(B, h - 0.2, TOP, rgb(134, 138, 144))
	streetProps(B, {
		pots = {
			{ u = 7.9, w = 0.45, potCol = WHITE, leafCol = rgb(62, 104, 48), size = 0.85 },
			{
				u = 10.1,
				w = 0.45,
				potCol = rgb(184, 186, 188),
				leafCol = rgb(58, 98, 44),
				size = 0.9,
			},
			{ u = 11.4, w = 0.45, potCol = WHITE, leafCol = rgb(64, 106, 50), size = 0.82 },
		},
	})

	-- 동남측 후퇴 주차 중정 윙(B 에서 안쪽 cutD 깊이)
	local recShift = b.D - cutD
	local BRec: Dress.Face = {
		cf = B.cf * CFrame.new(0, 0, -recShift * SPM),
		width = b.W,
		parent = B.parent,
	}
	local recMid, recW = (-h + 1.5) * 0.5, 1.5 + h
	Dress.box(B, "RearCourtyardPad", recMid, 0.025, -recShift * 0.5, recW - 0.2, 0.05, recShift, {
		color = rgb(164, 144, 134),
		family = "paving_block",
	})
	for _, bv in { 3.65, 7.15, 10.65, 13.7 } do
		Dress.box(BRec, "WhiteBand", recMid, bv, 0.06, recW, 0.85, 0.12, whiteBand)
	end
	for _, fv in { 5.4, 8.9, 12.2 } do
		Dress.window(BRec, recMid, fv, recW - 1.2, 1.85, {
			frame = INK,
			glass = rgb(68, 134, 164),
			cols = 5,
			w = 0.04,
		})
	end
	doorDetail(BRec, -5.5, {
		width = 2.1,
		height = 2.38,
		wOff = 0.08,
		frameCol = rgb(172, 176, 182),
		walkable = false,
		double = true,
		stepH = 0.1,
	})
	signBox(BRec, -5.5, 3.25, 0.09, 5.4, 0.65, rgb(184, 190, 198), rgb(244, 246, 248), {
		{
			text = "INCAR  인카금융서비스(주)",
			color = rgb(32, 68, 128),
			sy = 0.72,
			thick = 0.02,
		},
	})
	wallUtils(BRec, { wOff = 0.08, cctv = { u = -3.8, v = 2.8, yaw = 18 } })
	-- 북측 윙 내측 리턴벽(중정 쪽): 3개 층 청록 리본창 + 백색 스팬드럴 띠(b1_extra R2R 실측)
	local WingInner: Dress.Face = {
		cf = B.cf
			* CFrame.new(1.5 * SPM, 0, (-recShift * 0.5) * SPM)
			* CFrame.Angles(0, -math.pi * 0.5, 0),
		width = recShift,
		parent = B.parent,
	}
	for _, bv in { 3.65, 7.15, 10.65, 13.7 } do
		Dress.box(WingInner, "InnerWhiteBand", 0, bv, 0.06, recShift - 0.2, 0.85, 0.12, whiteBand)
	end
	for _, fv in { 5.4, 8.9, 12.2 } do
		Dress.window(WingInner, 0, fv, recShift - 1.4, 1.85, {
			frame = INK,
			glass = rgb(68, 134, 164),
			cols = 3,
			w = 0.04,
		})
	end
	-- 중정 남측(BRec 좌측 끝 u=-11.4) 백색 스팬드럴(w=0.12) 위 적층 실외기 3대 + 지상 2대(v=0.37 밀착)
	for _, av in { 3.72, 7.22, 10.72 } do
		acUnit(BRec, -11.4, av, 0.12, { scale = 0.88 })
	end
	acUnit(BRec, -11.4, 0.37, 0.04, { ground = true })
	acUnit(BRec, -10.3, 0.37, 0.04, { ground = true })

	-- 전면 보도 조경석·표지석·낮은 회양목 화단(PAIRS 실측) + 옥상 계단실
	local rockLook: Dress.Look = { color = rgb(52, 54, 56), family = "slate_stone" }
	local rockPieces: { BasePart } = {
		Dress.box(F, "Rk1", -11.4, 0.25, 0.55, 0.72, 0.48, 0.55, rockLook),
		Dress.box(F, "Rk2", -10.5, 0.22, 0.65, 0.65, 0.42, 0.52, rockLook),
		Dress.box(F, "Rk3", -9.2, 0.2, 0.62, 0.6, 0.38, 0.48, rockLook),
		Dress.box(F, "Rk4", -7.8, 0.22, 0.6, 0.68, 0.42, 0.5, rockLook),
	}
	safeWeld(F, rockPieces, "FrontGardenRocks", rockLook, false, true)
	Dress.box(F, "CornerStele", -11.5, 0.95, 0.58, 0.42, 1.45, 0.28, {
		color = rgb(168, 166, 162),
		family = "granite_panel",
	})
	streetProps(F, {
		pots = {
			{
				u = -8.5,
				w = 0.95,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(68, 102, 42),
				size = 0.9,
			},
			{
				u = -5.0,
				w = 0.95,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(68, 102, 42),
				size = 0.9,
			},
			{
				u = 2.2,
				w = 0.95,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(68, 102, 42),
				size = 0.9,
			},
			{
				u = 6.5,
				w = 0.95,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(68, 102, 42),
				size = 0.9,
			},
		},
	})
	rooftopGear(b, TOP, {
		penthouse = { u = -5.5, d = 12.0, su = 3.6, sd = 4.0, h = 2.5, look = stone },
		vents = { { u = 2.5, d = 11.5 } },
	})
end

-- 4. 충효로 4459 (ShopFloor 보존!): 2층 양면 상가(서면 F=권쉐프 우렁각시 장어총각 + SPOON THE TABLE 박공, 동면 B=권쉐프 + 꿈의궁전 가요방 전면 24m).
-- 근거: TkRXxTHelQ(84°), gNYlWRvNJN(84°), P6JbzmUZrW(263°), zFG3cO80FM(263°), 8Vh2yTxhBN(263°)
ChunghyoRo["충효로 4459"] = function(model: Model)
	local mauve: Dress.Look = { color = rgb(154, 136, 148), family = "metal_panel" }
	local mauveEast: Dress.Look = { color = rgb(142, 126, 146), family = "metal_panel" }
	local mint2F: Dress.Look = { color = rgb(166, 198, 174), family = "painted_concrete" }
	local cream: Dress.Look = { color = rgb(224, 214, 194), family = "painted_concrete" }
	local east2F: Dress.Look = { color = rgb(198, 194, 184), family = "metal_panel" }
	local roofTile: Dress.Look = { color = rgb(52, 50, 54), family = "slate_stone" }
	local woodTrim: Dress.Look = { color = rgb(138, 88, 52), family = "wood_slat" }
	local b, hasShop, _, _, door = openGround(model, -5.4, 3.4, mauve)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.8
	local split = 0.6 -- 서면 -12..+0.6 2층(권쉐프/궁전노래방), 서면 +0.6..+12 앞쪽 6.5m 1층 박공(SPOON THE TABLE)
	local spoonD = math.min(6.5, b.D * 0.5)

	-- 2층 매스: 북측 전 깊이(d=0..b.D) + 남측 동반부(d=spoonD..b.D) → 동면(B) 전체 24m 2층!
	Dress.mass(F, "UpperNorth", -h, split, 3.4, TOP, 0, b.D, mint2F)
	Dress.mass(F, "UpperEastSouth", split, h, 3.4, TOP, spoonD, b.D, east2F)
	Dress.box(F, "NorthParapetW", (-h + split) * 0.5, TOP + 0.28, -0.1, split + h, 0.56, 0.22, {
		color = rgb(228, 226, 218),
		family = "painted_concrete",
	}, true)
	Dress.box(B, "EastParapet", 0, TOP + 0.25, -0.1, b.W, 0.5, 0.22, east2F, true)

	-- 서면 북측 1층(권쉐프, ShopFloor walkable 보존!): 실물대로 출입문(-5.4) + 흰틀 창(-1.2) 외에는 솔리드 연보라 사이딩!
	if hasShop then
		local holes: { Dress.Hole } = {
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		}
		Dress.wall(F, "Front1F", -h, split, 0, 3.4, 0.14, mauve, holes)
	else
		Dress.wall(F, "Front1F", -h, split, 0, 3.4, 0.14, mauve)
	end
	-- 출입문(-6.35..-4.45)·흰창(-2.15..-0.25) 회피 분할 사이딩 줄눈
	wallJoints(
		F,
		-9.5,
		door - 1.02,
		0.2,
		2.75,
		0.26,
		0,
		rgb(124, 108, 120),
		0.148,
		{ noVert = true }
	)
	wallJoints(
		F,
		door + 1.02,
		-2.2,
		0.2,
		2.75,
		0.26,
		0,
		rgb(124, 108, 120),
		0.148,
		{ noVert = true }
	)
	wallJoints(
		F,
		-0.2,
		split - 0.08,
		0.2,
		2.75,
		0.26,
		0,
		rgb(124, 108, 120),
		0.148,
		{ noVert = true }
	)
	Dress.box(F, "UtilBooth", -10.55, 1.3, 0.42, 1.9, 2.6, 0.85, {
		color = rgb(132, 134, 138),
		family = "metal_panel",
	})
	Dress.window(F, -1.2, 1.45, 1.8, 1.25, {
		frame = WHITE,
		glass = rgb(48, 58, 66),
		cols = 2,
		w = 0.14,
	})
	-- 기와 차양(기와 골 용접) + walkable 출입문 디테일
	local cano = Dress.box(F, "GiwaCanopy", door, 2.66, 0.5, 3.6, 0.12, 0.92, roofTile)
	cano.CFrame = F.cf * CFrame.new(Vector3.new(door, 2.66, 0.5) * SPM) * CFrame.Angles(0.32, 0, 0)
	local tileRibs: { BasePart } = {}
	for tIdx = 0, 10 do
		local tu = door - 1.68 + tIdx * 0.336
		local rBox = Dress.box(F, "GiwaRib", tu, 2.74, 0.5, 0.07, 0.08, 0.94, roofTile)
		rBox.CFrame = F.cf
			* CFrame.new(Vector3.new(tu, 2.74, 0.5) * SPM)
			* CFrame.Angles(0.32, 0, 0)
		table.insert(tileRibs, rBox)
	end
	safeWeld(F, tileRibs, "GiwaCanopyRibs", roofTile, false, true)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.4,
		wOff = 0.14,
		frameCol = INK,
		walkable = true,
		stepH = 0.08,
	})
	signBox(F, (-h + split) * 0.5, 3.25, 0.22, 11.4, 0.92, rgb(92, 70, 98), rgb(122, 94, 128), {
		{
			text = '<font color="#C83868">권쉐프</font>  우렁각시 장어총각',
			color = WHITE,
			sy = 0.68,
			thick = 0.03,
		},
	})
	menuBoard(F, -7.2, 1.42, 0.18, 0.58, 1.42, rgb(76, 56, 52), rgb(236, 230, 218), {
		{
			text = "우렁쌈밥\n장어구이\n장어탕",
			color = rgb(54, 42, 38),
			sy = 0.84,
			thick = 0.02,
		},
	}, { lit = false })
	-- 서면 북측 2층 창 + 옥상 '궁전노래방' / '궁전 가요방' 간판
	Dress.window(F, -5.5, 4.65, 9.8, 1.05, {
		frame = rgb(52, 82, 64),
		glass = rgb(52, 66, 74),
		cols = 5,
		w = 0.04,
	})
	signBox(F, -8.6, 6.95, 0.09, 5.4, 0.92, rgb(186, 188, 192), rgb(240, 240, 236), {
		{ text = "궁전노래방", color = rgb(38, 46, 78), sy = 0.74, thick = 0.03 },
	})
	signBox(F, -2.2, 7.75, 0.08, 7.6, 1.15, rgb(56, 48, 92), rgb(68, 56, 118), {
		{
			text = '<font color="#F4D848">궁전 가요방</font>  궁전노래방',
			color = WHITE,
			sy = 0.68,
			thick = 0.03,
		},
	})
	local bbPieces: { BasePart } = {}
	for _, bu in { -5.4, -2.2, 1.0 } do
		table.insert(
			bbPieces,
			Dress.box(F, "BbPost", bu, 7.35, -0.05, 0.08, 1.4, 0.08, {
				color = rgb(92, 96, 102),
				material = METAL,
			})
		)
	end
	safeWeld(
		F,
		bbPieces,
		"RoofBillboardFrame",
		{ color = rgb(92, 96, 102), material = METAL },
		false,
		false
	)

	-- 서면 북측 야외 목재 피크닉 테이블 + 정자 퍼걸러(출입문 door=-5.4 ±1.35m 완전 회피, CanCollide=false!)
	local woodProp: Dress.Look = { color = rgb(112, 84, 62), family = "wood_slat" }
	local picnicPieces: { BasePart } = {
		Dress.box(F, "PicTop", -8.3, 0.72, 1.55, 1.45, 0.07, 0.72, woodProp),
		Dress.box(F, "PicBnF", -8.3, 0.42, 2.02, 1.45, 0.06, 0.28, woodProp),
		Dress.box(F, "PicBnB", -8.3, 0.42, 1.08, 1.45, 0.06, 0.28, woodProp),
		Dress.box(F, "PicLegL", -8.85, 0.36, 1.55, 0.08, 0.72, 1.1, woodProp),
		Dress.box(F, "PicLegR", -7.75, 0.36, 1.55, 0.08, 0.72, 1.1, woodProp),
	}
	safeWeld(F, picnicPieces, "PicnicTable", woodProp, false, true)
	local pergPieces: { BasePart } = {}
	for _, px in { -3.45, -1.35 } do
		for _, pz in { 0.85, 2.45 } do
			table.insert(
				pergPieces,
				Dress.box(F, "PgPost", px, 1.22, pz, 0.11, 2.44, 0.11, woodProp)
			)
		end
	end
	for sIdx = 0, 5 do
		table.insert(
			pergPieces,
			Dress.box(F, "PgSlat", -2.4, 2.46, 0.9 + sIdx * 0.3, 2.4, 0.07, 0.12, woodProp)
		)
	end
	table.insert(pergPieces, Dress.box(F, "PgSeat", -2.4, 0.46, 1.65, 1.7, 0.08, 0.82, woodProp))
	safeWeld(F, pergPieces, "TimberPergola", woodProp, false, true)
	acUnit(F, -9.4, 0.42, 0.16, { ground = false, scale = 0.86 })

	-- 서면 남측 1층 박공(SPOON THE TABLE, u=split..h, d=0..spoonD, gableF w=+0.14 밀착!)
	local spMid, spW = (split + h) * 0.5, h - split
	Dress.wall(F, "SpoonWallF", split, h, 0, 3.45, 0.14, cream)
	Dress.box(F, "SpoonPlinth", spMid, 0.18, 0.15, spW, 0.36, 0.06, {
		color = rgb(176, 172, 162),
		family = "painted_concrete",
	})
	-- 출입문·창 회피 분할 크림 사이딩 줄눈
	wallJoints(
		F,
		split + 0.1,
		h - 0.1,
		2.8,
		3.4,
		0.22,
		0,
		rgb(186, 176, 158),
		0.148,
		{ noVert = true }
	)
	wallJoints(
		F,
		split + 0.1,
		h - 2.6,
		0.38,
		1.12,
		0.22,
		0,
		rgb(186, 176, 158),
		0.148,
		{ noVert = true }
	)
	local gableF: Dress.Face = {
		cf = F.cf * CFrame.new(spMid * SPM, 0, 0.14 * SPM),
		width = spW,
		parent = F.parent,
	}
	Dress.gable(gableF, "SpoonGableF", 3.45, spW, 1.45, 0.2, cream)
	Dress.pitched(gableF, spW, spoonD + 0.14, 3.45, 1.45, 0.28, roofTile, 0.75)
	-- 갈색 목재 박공 경사 트림(rake boards)
	local rakeAng = math.atan2(1.45, spW * 0.5)
	local rakeLen = math.sqrt((spW * 0.5 + 0.3) ^ 2 + 1.45 ^ 2)
	for _, sSign in { -1, 1 } do
		local rk = Dress.box(
			gableF,
			"SpoonRake",
			sSign * (spW * 0.25 + 0.1),
			3.45 + 0.72,
			0.04,
			rakeLen,
			0.22,
			0.09,
			woodTrim
		)
		rk.CFrame = gableF.cf
			* CFrame.new(Vector3.new(sSign * (spW * 0.25 + 0.1), 3.45 + 0.72, 0.04) * SPM)
			* CFrame.Angles(0, 0, -sSign * rakeAng)
	end
	glazing(F, split + 0.4, h - 2.6, 1.15, 2.75, 4, INK, rgb(42, 48, 54), true)
	doorDetail(F, h - 1.45, {
		width = 2.05,
		height = 2.48,
		wOff = 0.15,
		frameCol = INK,
		walkable = false,
		double = true,
		stepH = 0.08,
	})
	ribbedAwning(F, h - 1.45, 2.72, 2.55, 0.72, 0.32, rgb(36, 78, 62), rgb(44, 52, 48), {
		stripeCol = WHITE,
	})
	-- SPOON THE TABLE 간판군(박공 w=0.14 면에 밀착!)
	local spBadge = Dress.box(F, "SpoonBadge", spMid, 4.35, 0.18, 0.08, 0.98, 1.04, {
		color = rgb(242, 244, 248),
		material = METAL,
	})
	spBadge.Shape = Enum.PartType.Cylinder
	spBadge.CFrame = F.cf
		* CFrame.new(Vector3.new(spMid, 4.35, 0.18) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local spBadgeText = Dress.sign(F, spMid, 4.35, 0.23, 0.9, 0.78, nil, {
		{
			text = '<font color="#2B5288">브런치\n스테이크</font>',
			color = INK,
			sy = 0.84,
			thick = 0.02,
		},
	})
	fitSignCanvas(
		spBadgeText,
		0.9,
		0.78,
		{ { text = "브런치\n스테이크", color = INK, sy = 0.84 } },
		180
	)
	Dress.sign(F, spMid, 3.45, 0.19, 6.4, 0.68, nil, {
		{
			text = '<font color="#2E7D52">SPOON</font> <font color="#282A2E">THE</font> <font color="#B83B3B">TABLE</font>',
			color = INK,
			sy = 0.8,
			thick = 0.03,
		},
	})
	windowSticker(F, 5.1, 2.42, 0.22, 7.1, 0.62, rgb(28, 54, 78), {
		{
			text = '<font color="#A8D8F0">안동 속의 작은 유럽,</font>\n스푼 더 테이블!',
			color = WHITE,
			sy = 0.86,
		},
	}, { lit = false, solidGlass = true })
	local spoonMenus = {
		{ u = 2.5, txt = "SPOON THE TABLE\n스테이크 STEAK" },
		{ u = 5.1, txt = "SPOON THE TABLE\n파스타 PASTA" },
		{ u = 7.7, txt = "SPOON THE TABLE\n피자 PIZZA" },
	}
	for _, sm in spoonMenus do
		menuBoard(F, sm.u, 0.65, 0.16, 2.15, 0.9, rgb(28, 54, 78), rgb(244, 242, 236), {
			{ text = sm.txt, color = rgb(34, 48, 72), sy = 0.74, thick = 0.02 },
		}, { lit = false })
	end
	streetProps(F, {
		aFrames = {
			{
				u = 8.8,
				w = 0.85,
				boardCol = rgb(36, 40, 44),
				frameCol = rgb(98, 68, 46),
				labels = { { text = "SPOON\nTHE TABLE", color = WHITE, sy = 0.74 } },
			},
		},
	})
	downpipe(F, split - 0.1, 6.8, rgb(134, 138, 142))
	downpipe(F, h - 0.15, 3.45, rgb(134, 138, 142))

	-- 동면(B, 충효로 대로 24m 전폭!): 기단은 계단실(-9.6) 회피(-6.5..h), 궁전·권쉐프 간판 u=-6.5 빈틈없이 맞물림!
	Dress.box(B, "EastStonePlinth", 2.75, 0.28, 0.18, 18.5, 0.56, 0.24, {
		color = rgb(112, 108, 102),
		family = "slate_stone",
	})
	weldRail(B, 2.65, 0.56, 17.7, 0.65, rgb(56, 86, 52), 0.26, "PlanterRail")
	Dress.box(B, "EastStairWall", -9.25, 1.75, 0.08, 5.5, 3.5, 0.14, {
		color = rgb(56, 46, 54),
		family = "slate_stone",
	})
	Dress.box(B, "East1FMain", 2.75, 1.75, 0.08, 18.5, 3.5, 0.14, mauveEast)
	Dress.box(B, "East2FClad", 0, 5.15, 0.06, b.W, 3.3, 0.12, east2F)
	wallJoints(B, -h + 0.1, h - 0.1, 3.55, 6.75, 0, 0.36, rgb(156, 152, 144), 0.125)

	doorDetail(B, -9.6, {
		width = 1.4,
		height = 2.25,
		wOff = 0.15,
		frameCol = INK,
		walkable = false,
		double = false,
		stepH = 0.1,
	})
	signBox(B, -9.2, 3.05, 0.22, 5.3, 1.12, rgb(36, 28, 34), rgb(48, 38, 44), {
		{
			text = '궁전 <font color="#E0C478">가요방</font>  2F',
			color = WHITE,
			sy = 0.64,
			thick = 0.03,
		},
	})
	rectBlade(B, -h + 0.18, 3.6, 0.55, 3.2, rgb(46, 56, 98), {
		{ text = "우\n렁\n각\n시\n장\n어", color = WHITE, sy = 0.88, thick = 0.02 },
	})
	Dress.plate(B, -7.2, "4459")
	signBox(B, 2.75, 3.05, 0.22, 18.3, 1.12, rgb(84, 70, 108), rgb(108, 92, 134), {
		{
			text = '<font color="#C83868">권쉐프</font>  우렁각시 장어총각',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
	menuBoard(B, -4.2, 1.52, 0.18, 3.7, 1.05, rgb(92, 86, 82), rgb(232, 228, 220), {
		{
			text = '<font color="#C43030">축 개시</font>  다슬기탕 8.0\n된장찌개 8.0 / 장어탕 10.0',
			color = INK,
			sy = 0.78,
			thick = 0.02,
		},
	}, { lit = false })
	for _, eu in { 1.5, 6.2, 10.2 } do
		Dress.window(B, eu, 1.55, 2.7, 1.25, {
			frame = rgb(42, 92, 168),
			glass = rgb(46, 62, 74),
			cols = 2,
			w = 0.14,
		})
		windowSticker(B, eu, 1.25, 0.27, 2.3, 0.34, WHITE, {
			{ text = "우렁각시 장어총각", color = rgb(78, 52, 96), sy = 0.74 },
		}, { lit = false, solidGlass = true })
	end
	for _, wSpec in
		{
			{ u = -9.2, su = 2.6, c = 2 },
			{ u = -3.0, su = 4.2, c = 3 },
			{ u = 3.2, su = 4.2, c = 3 },
			{ u = 9.2, su = 4.2, c = 3 },
		}
	do
		Dress.window(B, wSpec.u, 4.75, wSpec.su, 1.4, {
			frame = rgb(56, 86, 68),
			glass = rgb(62, 78, 84),
			cols = wSpec.c,
			w = 0.12,
		})
	end
	windowSticker(B, 9.2, 4.75, 0.26, 2.2, 0.44, WHITE, {
		{ text = "궁전노래방", color = rgb(40, 48, 72), sy = 0.76 },
	}, { lit = false, solidGlass = true })
	Dress.sign(B, 2.2, 6.08, 0.15, 10.6, 0.96, nil, {
		{
			text = '<font color="#283448">꿈의궁전</font> <font color="#E6B830">가요방</font>',
			color = WHITE,
			sy = 0.8,
			thick = 0.04,
		},
	})
	wallUtils(B, {
		wOff = 0.14,
		lamps = {
			{ u = -3.5, v = 3.72 },
			{ u = 0.0, v = 3.72 },
			{ u = 3.5, v = 3.72 },
			{ u = 7.0, v = 3.72 },
			{ u = 10.2, v = 3.72 },
		},
	})
	downpipe(B, -6.8, TOP, rgb(124, 128, 134), { wOff = 0.14 })
	downpipe(B, h - 0.18, TOP, rgb(124, 128, 134), { wOff = 0.14 })
	gasMeterPipe(B, -h + 0.35, 3.6, rgb(222, 186, 46), { wOff = 0.14 })
	gasMeterPipe(R, 0.5, 4.2, rgb(222, 186, 46))
	Dress.box(L, "SouthSideCream", 0, 1.72, 0.06, L.width, 3.45, 0.1, cream)
	rooftopGear(b, TOP, {
		vents = { { u = -6.0, d = 6.5 }, { u = -2.0, d = 9.5 } },
	})
end

-- 5 & 6. 충효로 4454 (2동 중복명!): 현대 블루핸즈 정하점(HYUNDAI / bluehands 정하점 — 로고·전화번호 제외)
--   vw-281-097666 (서측 충효로·북측 강남5길 단층 정비동: 북면 오픈 정비베이 4칸!)
--   vw-280-011875 (동측 강남14길·북측 강남5길 2층 고객휴게실 커튼월 + 단차 파라펫 + 남측 골목 설비)
-- 근거: Xodpb8fRTw(90°), TTLGwYT-h5(175°), H1BvaZocR8(175°), Mzvn1DQ1l-(266°), vP3x074mVb(266°)
local function build4454_Front(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 4.6
	local silverClad: Dress.Look = { color = rgb(184, 188, 192), family = "metal_panel" }
	local satinFascia: Dress.Look = { color = rgb(206, 210, 214), material = METAL }
	local skyStripe: Dress.Look = { color = rgb(44, 118, 178), material = METAL }
	local darkBayCol: Dress.Look = { color = rgb(48, 52, 58), material = METAL }
	local bayBackLook: Dress.Look = { color = rgb(28, 32, 36), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverClad)
	Dress.parapet(b, TOP, 0.42, silverClad, rgb(78, 82, 88))

	-- 서면(F, 충효로 6.3m): 북서 코너 유리 사무실 + 우측 세로골 은회색 벽·콘크리트 화단 + HYUNDAI / bluehands 정하점
	wallJoints(F, -0.35, h - 0.1, 0.95, 3.12, 0, 0.45, rgb(142, 146, 152), 0.014)
	Dress.box(F, "FasciaBandF", 0, 3.65, 0.06, b.W + 0.08, 1.0, 0.12, satinFascia)
	Dress.box(F, "SkyAccentF", 0, 3.14, 0.12, b.W + 0.1, 0.09, 0.05, skyStripe)
	glazing(F, -h + 0.3, -0.55, 0.15, 2.65, 3, rgb(36, 40, 46), rgb(44, 54, 62), true)
	doorDetail(F, -1.7, {
		width = 1.08,
		height = 2.35,
		wOff = 0.18,
		frameCol = rgb(36, 40, 46),
		walkable = false,
		double = false,
		stepH = 0.08,
	})
	-- H 로고·전화번호 제외
	signBox(F, -1.35, 3.66, 0.16, 3.05, 0.66, rgb(24, 50, 98), rgb(28, 56, 108), {
		{ text = "HYUNDAI", color = WHITE, sy = 0.72, thick = 0.03 },
	}, { depth = 0.12 })
	signBox(F, 1.65, 3.66, 0.14, 2.55, 0.56, rgb(186, 192, 198), rgb(206, 210, 214), {
		{
			text = '<font color="#224C8A">bluehands</font>\n<font color="#48505C">정하점</font>',
			color = INK,
			sy = 0.76,
			thick = 0.02,
		},
	}, { depth = 0.08 })
	Dress.plate(F, -h + 0.22, "4454")
	Dress.box(F, "FrontPlanter", 1.32, 0.38, 0.34, 3.35, 0.76, 0.56, {
		color = rgb(164, 166, 168),
		family = "painted_concrete",
	})
	streetProps(F, {
		pots = {
			{
				u = 0.25,
				w = 0.88,
				potCol = rgb(146, 148, 150),
				leafCol = rgb(68, 100, 44),
				size = 0.85,
			},
			{
				u = 1.32,
				w = 0.88,
				potCol = rgb(146, 148, 150),
				leafCol = rgb(68, 100, 44),
				size = 0.88,
			},
			{
				u = 2.4,
				w = 0.88,
				potCol = rgb(146, 148, 150),
				leafCol = rgb(68, 100, 44),
				size = 0.85,
			},
		},
	})
	wallUtils(F, { wOff = 0.04, meterBox = { u = 1.4, v = 1.65, su = 0.42, sv = 0.55 } })
	downpipe(F, h - 0.16, TOP, rgb(138, 142, 148))

	-- 북면(L, 강남5길 15.4m 메인 정비 전면!): 오픈 정비베이 4칸 + 셔터박스 + 번호 1~4 + 대형 HYUNDAI / bluehands 정하점
	local hl = L.width * 0.5
	Dress.box(L, "FasciaBandL", 0, 3.72, 0.06, L.width + 0.08, 1.1, 0.12, satinFascia)
	Dress.box(L, "SkyAccentL", 0, 3.16, 0.12, L.width + 0.1, 0.09, 0.05, skyStripe)
	Dress.box(L, "BayEavesCanopy", 0, 3.04, 0.32, L.width - 0.2, 0.12, 0.62, {
		color = rgb(38, 72, 116),
		material = METAL,
	})
	local bayCenters = { -5.05, -1.65, 1.75, 5.15 }
	local colPieces: { BasePart } = {}
	local lightPieces: { BasePart } = {}
	for _, cu in { -6.75, -3.35, 0.05, 3.45, 6.85 } do
		table.insert(
			colPieces,
			Dress.box(L, "BayCol", cu, 1.48, 0.08, 0.26, 2.96, 0.22, darkBayCol)
		)
	end
	safeWeld(L, colPieces, "ServiceBayColumns", darkBayCol, false, true)
	for bIdx, bu in bayCenters do
		Dress.box(L, "BayInterior", bu, 1.42, 0.03, 3.08, 2.82, 0.08, bayBackLook)
		shutterBox(L, bu, 2.78, 0.06, 3.02, rgb(156, 160, 166), { trackDrop = 2.55, height = 0.3 })
		table.insert(
			lightPieces,
			Dress.box(L, "BayLight", bu, 2.56, 0.14, 2.2, 0.06, 0.08, {
				color = rgb(236, 244, 255),
				material = Enum.Material.Neon,
			})
		)
		windowSticker(L, bu, 3.04, 0.65, 0.44, 0.24, rgb(28, 50, 92), {
			{ text = tostring(bIdx), color = WHITE, sy = 0.8 },
		}, { lit = false, canvasH = 104 })
	end
	safeWeld(L, lightPieces, "BayShopLights", {
		color = rgb(236, 244, 255),
		material = Enum.Material.Neon,
	}, false, false)
	signBox(L, -1.6, 3.74, 0.18, 5.2, 0.84, rgb(22, 48, 96), rgb(24, 54, 106), {
		{ text = "HYUNDAI", color = WHITE, sy = 0.76, thick = 0.03 },
	}, { depth = 0.14 })
	signBox(L, 4.2, 3.74, 0.16, 4.6, 0.76, rgb(186, 192, 198), rgb(208, 212, 216), {
		{
			text = '<font color="#1E4B8E">bluehands</font>\n<font color="#444C58">정하점</font>',
			color = INK,
			sy = 0.76,
			thick = 0.02,
		},
	}, { depth = 0.1 })
	wallUtils(L, { wOff = 0.08, cctv = { u = hl - 0.4, v = 3.12, yaw = -22 } })
	downpipe(L, -hl + 0.18, TOP, rgb(138, 142, 148))
	wallJoints(
		R,
		-R.width * 0.48,
		R.width * 0.48,
		0.3,
		TOP - 0.2,
		0,
		0.55,
		rgb(142, 146, 152),
		0.012
	)
	rooftopGear(b, TOP, {
		vents = { { u = -1.2, d = 6.5 }, { u = 1.4, d = 11.5 } },
	})
end

local function build4454_Rear(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right -- F=동(강남14길), R=북(강남5길 고객휴게실), L=남(골목)
	local h, TOP = b.W / 2, 7.0
	local silverPanel: Dress.Look = { color = rgb(192, 196, 200), family = "metal_panel" }
	local southGrey: Dress.Look = { color = rgb(142, 146, 152), family = "metal_panel" }
	local navyCanopy: Dress.Look = { color = rgb(34, 62, 108), material = METAL }

	-- 2층 본체 + 북동 반부 +0.85m 단차 파라펫 크라운
	Dress.mass(F, "LoungeBody", -h, h, 0, TOP, 0, b.D, silverPanel)
	Dress.mass(F, "SteppedCrown", -h, h, TOP, TOP + 0.85, 0, b.D * 0.52, silverPanel)
	Dress.parapet(b, TOP, 0.32, silverPanel, rgb(112, 116, 122))
	Dress.box(F, "SteppedCap", 0, TOP + 0.9, -b.D * 0.26, b.W + 0.1, 0.1, b.D * 0.54, {
		color = rgb(112, 116, 122),
		material = METAL,
	})

	-- 동면(F, 강남14길 7.9m): 세로골 은회색 패널 + 2층 어두운 틀 창 2개 + 북동 코너 유리 현관 + 타이어 적재
	Dress.box(F, "RearPlinth", 0, 0.22, 0.04, b.W, 0.44, 0.08, {
		color = rgb(112, 114, 118),
		family = "painted_concrete",
	})
	wallJoints(F, -h + 0.1, h - 0.1, 0.5, TOP + 0.7, 0, 0.28, rgb(154, 158, 164), 0.014)
	Dress.window(F, -1.7, 5.65, 1.35, 1.1, {
		frame = rgb(42, 44, 48),
		glass = rgb(48, 58, 66),
		cols = 2,
		w = 0.04,
	})
	Dress.window(F, 2.3, 5.65, 1.25, 1.0, {
		frame = rgb(42, 44, 48),
		glass = rgb(48, 58, 66),
		cols = 2,
		rows = 2,
		w = 0.04,
	})
	glazing(F, 1.9, h - 0.25, 0.12, 2.55, 2, rgb(36, 40, 46), rgb(88, 158, 162), true)
	-- 북동 코너 소형 붉은 안전 명판: 원거리 판독 불가 → 빈 빨간 명판(벽면 밀착 w=0.03)
	signBox(F, h - 0.4, 2.75, 0.03, 0.35, 0.35, rgb(164, 34, 38), rgb(186, 38, 42), {}, {
		lit = false,
		depth = 0.06,
	})
	downpipe(F, -h + 0.2, TOP, rgb(138, 142, 148))
	downpipe(F, h - 0.2, TOP + 0.85, rgb(138, 142, 148))
	wallUtils(F, { wOff = 0.04, meterBox = { u = -2.2, v = 1.6 } })
	streetProps(F, {
		tires = { { u = h - 0.2, w = 0.65, stack = 2 } },
	})

	-- 북면(R, 강남5길 8.0m): 동측 반부(-u=-1.1, 단차 크라운 아래!) 2층 청록 커튼월 고객휴게실 + 짙은 청색 캐노피
	wallJoints(
		R,
		-R.width * 0.48,
		R.width * 0.48,
		0.4,
		TOP - 0.2,
		0,
		0.3,
		rgb(154, 158, 164),
		0.014
	)
	Dress.window(R, -1.1, 4.35, 4.6, 2.55, {
		frame = rgb(36, 40, 46),
		glass = rgb(88, 158, 162),
		cols = 4,
		rows = 2,
		w = 0.05,
	})
	glazing(R, -3.4, 1.2, 0.14, 2.55, 4, rgb(36, 40, 46), rgb(88, 158, 162), true)
	doorDetail(R, -1.1, {
		width = 1.65,
		height = 2.35,
		wOff = 0.18,
		frameCol = rgb(36, 40, 46),
		walkable = false,
		double = true,
		stepH = 0.1,
	})
	Dress.box(R, "LoungeCanopy", -1.1, 2.75, 0.6, 5.4, 0.24, 1.18, navyCanopy)
	-- 북동 모서리 원거리 안전/주차 안내판: 판독 불가 → 빈 명판(u=-3.45, w=0.03 밀착)
	signBox(
		R,
		-3.45,
		2.75,
		0.03,
		0.38,
		0.32,
		rgb(186, 42, 46),
		WHITE,
		{},
		{ lit = false, depth = 0.06 }
	)
	wallUtils(R, {
		wOff = 0.06,
		cctv = { u = 1.4, v = 2.65, yaw = -18 },
		lamps = { { u = -2.4, v = 2.6 }, { u = 0.2, v = 2.6 } },
	})

	-- 남측 골목(L, 8.0m): 가로골 회색 사이딩 + 2층 흰틀 창 2개 + 실외기 + 동측 전면 모서리(+3.4) PVC 우수관 + 린투
	Dress.box(L, "SouthSiding", 0, TOP * 0.5, 0.04, L.width, TOP, 0.08, southGrey)
	wallJoints(
		L,
		-L.width * 0.48,
		L.width * 0.48,
		0.3,
		TOP - 0.2,
		0.24,
		0,
		rgb(104, 108, 114),
		0.085,
		{
			noVert = true,
		}
	)
	Dress.window(
		L,
		-2.2,
		5.15,
		1.8,
		1.15,
		{ frame = WHITE, glass = rgb(48, 58, 66), cols = 2, w = 0.08 }
	)
	Dress.window(
		L,
		1.4,
		5.15,
		1.4,
		1.15,
		{ frame = WHITE, glass = rgb(48, 58, 66), cols = 2, w = 0.08 }
	)
	acUnit(L, -1.8, 3.35, 0.09, { scale = 0.9, hoseSide = -1 })
	downpipe(L, 3.4, TOP, rgb(156, 160, 166), { wOff = 0.08 })
	Dress.box(L, "SouthLeanTo", 0.4, 1.05, 0.55, 3.4, 2.1, 0.95, {
		color = rgb(56, 58, 62),
		family = "metal_panel",
	})
	rooftopGear(b, TOP, {
		vents = { { u = -1.5, d = 5.5 } },
	})
end

ChunghyoRo["충효로 4454"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "충효로 4454"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if bid == "vw-280-011875" then
			build4454_Rear(target)
		elseif bid == "vw-281-097666" then
			build4454_Front(target)
		else
			local body = target:FindFirstChild("Body")
			if body and body:IsA("BasePart") and body.Position.X / SPM > 490 then
				build4454_Rear(target)
			else
				build4454_Front(target)
			end
		end
	end
end

-- 7 & 8. 충효로 4452 (2동 중복명!):
--   vw-278-015344 (서측 충효로변 2층 분홍 스타코 '조명전시장 / 7080 그날' + 2층 3창 + 동후면 '동경 노래방&주점')
--   vw-279-047165 (동측 강남14길변 단층 연세이지 별관 + 노란 커튼 창 + 목재 울타리 + 남측 린투)
-- 근거: Xodpb8fRTw(90°), oYPthpxX52(90°), Bt31wspCfL(90°), pwBKHBMzFR(267°), 9rPiilVnn5(268°)
local function build4452_Front(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 8.45
	local pinkStucco: Dress.Look = { color = rgb(198, 150, 160), family = "painted_concrete" }
	local cobaltFrame = rgb(32, 68, 152)
	local yellowSign = rgb(226, 182, 54)
	local maroonTrim: Dress.Look = { color = rgb(118, 54, 60), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, pinkStucco)
	Dress.parapet(b, TOP, 0.35, pinkStucco, rgb(226, 224, 222))
	Dress.box(F, "BasePlinth", 0, 0.15, 0.04, b.W, 0.3, 0.08, {
		color = rgb(142, 144, 148),
		family = "painted_concrete",
	})

	-- 전면 1층 좌/중앙: 코발트 블루 쇼윈도(반투명 유리로 내부 샹들리에 투과!) + '주택조명·상업조명·특수조명 / 조명전시장'
	local sw0, sw1 = -5.45, 2.45
	local swMid, swW = (sw0 + sw1) * 0.5, sw1 - sw0
	Dress.box(
		F,
		"BlueDado",
		swMid,
		0.26,
		0.14,
		swW + 0.1,
		0.34,
		0.08,
		{ color = cobaltFrame, material = METAL }
	)
	Dress.box(
		F,
		"WhiteHeadTrim",
		swMid,
		2.58,
		0.14,
		swW + 0.1,
		0.14,
		0.08,
		{ color = rgb(218, 222, 228), material = METAL }
	)
	Dress.box(F, "ShowroomBack", swMid, 1.47, 0.04, swW, 2.1, 0.04, { color = rgb(28, 30, 36) })
	-- 쇼룸 내부 걸이 샹들리에·조명등 점광원(용접 1파트, 반투명 유리 뒤에서 점등!)
	local lampDots: { BasePart } = {}
	for lIdx = 0, 7 do
		table.insert(
			lampDots,
			Dress.box(
				F,
				"ShowLamp",
				-4.85 + lIdx * 0.96,
				2.02 - (lIdx % 2) * 0.22,
				0.09,
				0.22,
				0.22,
				0.03,
				{
					color = rgb(255, 234, 174),
					material = Enum.Material.Neon,
				}
			)
		)
	end
	safeWeld(F, lampDots, "ShowroomChandeliers", {
		color = rgb(255, 234, 174),
		material = Enum.Material.Neon,
	}, false, false)
	local swGlass = Dress.box(F, "ShowroomGlass", swMid, 1.47, 0.165, swW, 2.1, 0.025, {
		color = rgb(42, 48, 56),
		reflect = 0.12,
	})
	swGlass.Transparency = 0.35
	swGlass.CastShadow = false
	local swMuls: { BasePart } = {
		Dress.box(
			F,
			"SwMulT",
			swMid,
			2.49,
			0.18,
			swW,
			0.055,
			0.06,
			{ color = cobaltFrame, material = METAL }
		),
	}
	for mIdx = 0, 4 do
		table.insert(
			swMuls,
			Dress.box(F, "SwMulV", sw0 + swW * mIdx / 4, 1.47, 0.18, 0.055, 2.1, 0.06, {
				color = cobaltFrame,
				material = METAL,
			})
		)
	end
	safeWeld(F, swMuls, "ShowroomMullions", { color = cobaltFrame, material = METAL }, false, false)
	doorDetail(F, -2.4, {
		width = 1.15,
		height = 2.28,
		wOff = 0.18,
		frameCol = cobaltFrame,
		walkable = false,
		double = false,
		stepH = 0.1,
	})
	windowSticker(F, 0.2, 1.78, 0.23, 4.4, 0.34, nil, {
		{ text = "주택조명  상업조명  특수조명  LED제품", color = WHITE, sy = 0.74 },
	}, { lit = false, solidGlass = true })
	-- 1층 상단 빨간 띠 + 메인 간판(벽면 밀착 w=0.07; 앞 1글자 벚꽃 가림 → 검증된 '조명전시장'만 표기)
	signBox(F, -1.5, 3.55, 0.07, 8.1, 0.34, rgb(148, 28, 36), rgb(176, 36, 46), {
		{ text = "주택조명 · 상업조명 · 특수조명", color = WHITE, sy = 0.74 },
	}, { depth = 0.14 })
	signBox(F, -1.5, 3.02, 0.07, 8.1, 0.72, rgb(164, 34, 42), rgb(232, 224, 224), {
		{ text = "조명전시장", color = rgb(28, 32, 44), sy = 0.78, thick = 0.04 },
	}, { depth = 0.14 })

	-- 전면 1층 우측: 닫힌 회색 롤러 셔터(u=3.85, su=1.54) + 아치형 '7080 그날' + 양측 세로 기둥(2.76/4.92) → 우측 설비와 완전 분리!
	shutterBox(F, 3.85, 2.58, 0.06, 1.54, rgb(194, 198, 202), {
		trackDrop = 2.45,
		closedDrop = 2.38,
		height = 0.28,
	})
	signBox(F, 3.85, 2.98, 0.06, 1.85, 0.64, rgb(186, 146, 40), yellowSign, {
		{
			text = '<font color="#B82C2C">7080\n그날</font>',
			color = INK,
			sy = 0.84,
			thick = 0.03,
		},
	}, { depth = 0.12, canvasH = 160 })
	for _, pu in { 2.76, 4.92 } do
		signBox(F, pu, 1.38, 0.05, 0.32, 2.32, rgb(186, 146, 40), yellowSign, {
			{
				text = '<font color="#B82C2C">7\n0\n8\n0\n그\n날</font>',
				color = INK,
				sy = 0.9,
				thick = 0.02,
			},
		}, { depth = 0.1, canvasH = 340 })
	end
	Dress.plate(F, 5.65, "4452")

	-- 전면 2층: 창 3개(흰틀 + 버건디 외부 몰딩 + 창대 오염) + 대형 옥상 노란 간판(벽면 밀착 w=0.08)
	local win2Trims: { BasePart } = {}
	for _, wu in { -3.8, -0.3, 3.2 } do
		Dress.window(F, wu, 5.15, 1.85, 1.38, {
			frame = rgb(238, 238, 234),
			glass = rgb(78, 86, 84),
			cols = 2,
			w = 0.05,
		})
		table.insert(win2Trims, Dress.box(F, "W2Head", wu, 5.95, 0.09, 2.1, 0.16, 0.14, maroonTrim))
		table.insert(win2Trims, Dress.box(F, "W2Sill", wu, 4.35, 0.1, 2.12, 0.16, 0.18, maroonTrim))
		sillStain(F, wu, 4.28, 1.9, rgb(154, 114, 124), 0.014)
	end
	safeWeld(F, win2Trims, "Win2FTrims", maroonTrim, false, false)
	signBox(F, -0.2, 7.62, 0.08, 10.6, 1.28, rgb(186, 84, 42), rgb(228, 178, 56), {
		{
			text = "내 생에 가장\n아름다운 추억",
			color = rgb(42, 36, 30),
			x = 0.18,
			sx = 0.3,
			sy = 0.72,
		},
		{
			text = '<font color="#2B4824">7080</font> <font color="#26282C">그날</font>',
			color = INK,
			x = 0.64,
			sx = 0.62,
			sy = 0.8,
			thick = 0.04,
		},
	}, { depth = 0.16 })
	-- 우측(남) 모서리 2층 세로 돌출 간판(PAIRS 4450.jpg 확인, 원거리 사선 판독 불가 → 빈 크림 간판)
	rectBlade(F, h - 0.15, 6.2, 0.44, 3.2, rgb(226, 220, 208), {}, { lit = false })

	-- 전면 설비·소품: 우측 배관(5.26)·실외기(5.64)·계량기(5.60, v=1.32)·번호판(5.65, v=1.9) 겹침 0!
	acUnit(F, 5.64, 0.52, 0.04, { ground = false, scale = 0.72, hoseSide = -1 })
	acUnit(F, -5.65, 0.58, 0.04, { ground = false, scale = 0.78, bodyCol = rgb(198, 200, 198) })
	downpipe(F, 5.26, TOP, rgb(232, 234, 236))
	wallUtils(F, {
		wOff = 0.04,
		meterBox = { u = 5.6, v = 1.32, su = 0.34, sv = 0.42 },
		lamps = {
			{ u = -4.2, v = 8.32 },
			{ u = -1.4, v = 8.32 },
			{ u = 1.4, v = 8.32 },
			{ u = 4.2, v = 8.32 },
		},
	})
	streetProps(F, {
		pots = {
			{
				u = -4.0,
				w = 0.95,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(64, 98, 42),
				size = 0.85,
			},
			{
				u = -1.2,
				w = 0.95,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(64, 98, 42),
				size = 0.85,
			},
			{ u = 4.1, w = 0.95, potCol = rgb(52, 54, 58), leafCol = rgb(64, 98, 42), size = 0.72 },
		},
	})

	-- 동후면(B, 4452 후면 단층 별관 뒤로 솟는 2층 분홍 벽 + '동경 노래방&주점' 실제 위치, w=0.09 밀착!)
	Dress.window(
		B,
		0.4,
		5.2,
		1.55,
		1.25,
		{ frame = WHITE, glass = rgb(54, 86, 78), cols = 2, w = 0.04 }
	)
	Dress.window(
		B,
		-3.6,
		4.9,
		0.7,
		1.2,
		{ frame = INK, glass = rgb(48, 58, 66), cols = 1, w = 0.04 }
	)
	signBox(B, -0.4, 7.42, 0.09, 7.4, 1.15, rgb(186, 146, 162), rgb(44, 48, 86), {
		{
			text = '<font color="#E6C84C">동경</font> <font color="#F4F4F4">노래방&amp;주점</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
	gasMeterPipe(B, -4.2, 6.2, rgb(156, 160, 164))
	downpipe(B, 5.4, TOP, rgb(156, 160, 164))

	-- 좌우 측면 창
	for _, sf in { L, R } do
		Dress.window(sf, -4.0, 5.15, 1.2, 1.0, { frame = WHITE, glass = rgb(58, 70, 78), cols = 2 })
		Dress.window(sf, 4.0, 5.15, 1.2, 1.0, { frame = WHITE, glass = rgb(58, 70, 78), cols = 2 })
	end
	rooftopGear(b, TOP, {
		waterTank = {
			u = 2.5,
			d = 14.5,
			style = "cylinder",
			col = rgb(196, 200, 206),
			radius = 0.68,
			h = 1.4,
		},
		vents = { { u = -3.2, d = 11.0 } },
	})
end

local function build4452_Rear(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right -- F=동(강남14길), L=남(마당 린투), R=북
	local h, TOP = b.W / 2, 3.55
	local sageWall: Dress.Look = { color = rgb(202, 204, 186), family = "painted_concrete" }
	local roofMetal: Dress.Look = { color = rgb(54, 52, 50), family = "roof_metal" }

	-- 1층 연세이지 별관 + 완만한 단경사 금속 지붕(동경 간판은 뒤편 2층 4452 Front 동후면에 실제 위치)
	Dress.mass(F, "AnnexBody", -h, h, 0, TOP, 0, b.D, sageWall)
	Dress.box(F, "BasePlinth", 0, 0.18, 0.03, b.W, 0.36, 0.06, {
		color = rgb(154, 154, 148),
		family = "painted_concrete",
	})
	wallJoints(
		F,
		-h + 0.1,
		h - 0.1,
		0.4,
		TOP - 0.2,
		1.15,
		0,
		rgb(164, 166, 150),
		0.012,
		{ noVert = true }
	)
	local roofSlab = Dress.box(
		F,
		"SlopedRoof",
		0,
		TOP + 0.12,
		-b.D * 0.5,
		b.W + 0.35,
		0.18,
		b.D + 0.45,
		roofMetal,
		true
	)
	roofSlab.CFrame = F.cf
		* CFrame.new(Vector3.new(0, TOP + 0.12, -b.D * 0.5) * SPM)
		* CFrame.Angles(0.05, 0, 0)
	-- 동면 중앙 좌측 창(머스타드 노란 커튼) + 목재 마당 울타리 + 정원 관목 + 백색 PVC 우수관
	Dress.window(F, -0.35, 1.55, 1.55, 1.05, {
		frame = rgb(236, 236, 234),
		glass = rgb(176, 152, 58),
		cols = 2,
		w = 0.04,
	})
	sillStain(F, -0.35, 0.98, 1.55, rgb(152, 154, 138), 0.012)
	weldRail(F, 0, 0.04, b.W - 0.15, 1.04, rgb(72, 58, 50), 0.55, "YardFence")
	downpipe(F, -h + 0.25, TOP, rgb(228, 230, 232))
	wallUtils(F, { wOff = 0.04, meterBox = { u = -2.8, v = 1.45, su = 0.36, sv = 0.46 } })
	streetProps(F, {
		pots = {
			{
				u = 2.1,
				w = 0.26,
				potCol = rgb(104, 88, 72),
				leafCol = rgb(96, 114, 54),
				size = 1.15,
			},
		},
		tires = { { u = -1.2, w = 0.26, stack = 2 } },
	})

	-- 남측면(L): 어두운 금속 린투 캐노피 + 유틸리티 문 + 보조 창
	local leanRoof = Dress.box(L, "LeanToRoof", 0, 2.42, 0.9, L.width - 0.6, 0.1, 1.85, roofMetal)
	leanRoof.CFrame = L.cf * CFrame.new(Vector3.new(0, 2.42, 0.9) * SPM) * CFrame.Angles(0.14, 0, 0)
	local postPieces: { BasePart } = {}
	for _, pu in { -3.1, 0, 3.1 } do
		table.insert(postPieces, Dress.box(L, "LtPost", pu, 1.15, 1.72, 0.08, 2.3, 0.08, roofMetal))
	end
	safeWeld(L, postPieces, "LeanToPosts", roofMetal, false, true)
	doorDetail(L, 0.0, {
		width = 0.98,
		height = 2.05,
		wOff = 0.04,
		frameCol = rgb(58, 52, 48),
		leafCol = rgb(78, 62, 52),
		walkable = false,
		double = false,
		solidLeaf = true,
		noMat = true,
	})
	Dress.window(
		L,
		1.8,
		1.55,
		1.0,
		0.85,
		{ frame = WHITE, glass = rgb(54, 64, 72), cols = 2, w = 0.04 }
	)
	wallUtils(R, { wOff = 0.04, vents = { { u = 0, v = 2.4, size = 0.26, louver = true } } })
end

ChunghyoRo["충효로 4452"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "충효로 4452"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if bid == "vw-279-047165" then
			build4452_Rear(target)
		elseif bid == "vw-278-015344" then
			build4452_Front(target)
		else
			local body = target:FindFirstChild("Body")
			if body and body:IsA("BasePart") and body.Position.X / SPM > 490 then
				build4452_Rear(target)
			else
				build4452_Front(target)
			end
		end
	end
end

-- 9. 충효로 4450 (C4 검증 출입문 보존!): 단층 에스프레소 갈색 외벽 + 크림 가로사이딩 박공 '한우 셀마카세' + 남서 모서리 대형 세로 지주 간판 + 16.7m 노출 남측면.
-- facing="north" 이므로 doorAt = 2.45 (|doorAt|>=2.4, [-2.70, +2.70] 내부) + clearDoorAisle.
-- 근거: oYPthpxX52(90°), Bt31wspCfL(90°), mIWRDHZg83(90°), 9rPiilVnn5(268°)
ChunghyoRo["충효로 4450"] = function(model: Model)
	local darkBrown: Dress.Look = { color = rgb(46, 36, 34), family = "slate_stone" }
	local creamSiding: Dress.Look = { color = rgb(214, 210, 198), family = "painted_concrete" }
	local lightRoof: Dress.Look = { color = rgb(162, 166, 170), family = "roof_metal" }
	local rakeLook: Dress.Look = { color = rgb(44, 36, 34), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 2.45, 3.4, darkBrown)
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back -- F=서(충효로 7.5m), R=남(16.7m 완전 노출!), B=동(후면)
	local h, EAVE, RISE = b.W / 2, 3.65, 1.45

	-- 3.4..3.65 처마 띠 보강 + 크림색 가로사이딩 삼각 박공 + 짙은 갈색 경사 트림 + 골강판 지붕
	Dress.mass(F, "EaveBand", -h, h, 3.4, EAVE, 0, b.D, darkBrown)
	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.2, creamSiding)
	Dress.gable(B, "BackGable", EAVE, b.W, RISE, 0.2, creamSiding)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.3, lightRoof, 0.85)
	local gabLines: { BasePart } = {}
	for gIdx = 1, 5 do
		local frac = gIdx / 6
		local gw = b.W * (1 - frac) - 0.16
		if gw > 0.3 then
			table.insert(
				gabLines,
				Dress.box(F, "GbLap", 0, EAVE + RISE * frac, 0.015, gw, 0.02, 0.014, {
					color = rgb(172, 168, 156),
				})
			)
		end
	end
	safeWeld(F, gabLines, "GableLapLines", { color = rgb(172, 168, 156) }, false, false)
	local rakeAng = math.atan2(RISE, h)
	local rakeLen = math.sqrt((h + 0.32) ^ 2 + RISE ^ 2)
	for _, sSign in { -1, 1 } do
		local rk = Dress.box(
			F,
			"GableRake",
			sSign * (h * 0.5 + 0.08),
			EAVE + RISE * 0.5 + 0.04,
			0.12,
			rakeLen,
			0.22,
			0.09,
			rakeLook
		)
		rk.CFrame = F.cf
			* CFrame.new(
				Vector3.new(sSign * (h * 0.5 + 0.08), EAVE + RISE * 0.5 + 0.04, 0.12) * SPM
			)
			* CFrame.Angles(0, 0, -sSign * rakeAng)
	end
	Dress.box(F, "EaveFasciaTrim", 0, EAVE + 0.04, 0.08, b.W + 0.24, 0.16, 0.18, rakeLook)

	-- 전면(F) 1층 유리·C4 walkable 출입문(door=2.45) + 버건디 어닝 'OPEN 한우 셀프오마카세' + '한우 셀마카세'
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.3,
		h - 0.3,
		0.14,
		2.45,
		darkBrown,
		INK,
		rgb(40, 44, 48)
	)
	-- 멀리언 크림슨 포인트 띠
	local crimTrim: Dress.Look = { color = rgb(146, 26, 40), material = METAL }
	local crimPieces: { BasePart } = {
		Dress.box(F, "CrL", -h + 0.16, 1.35, 0.16, 0.12, 2.4, 0.04, crimTrim),
		Dress.box(F, "CrR", h - 0.16, 1.35, 0.16, 0.12, 2.4, 0.04, crimTrim),
	}
	safeWeld(F, crimPieces, "CrimsonPierTrims", crimTrim, false, false)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.4,
		wOff = 0.14,
		frameCol = INK,
		walkable = true,
		stepH = 0.08,
	})
	ribbedAwning(F, 0, 2.52, b.W - 0.45, 0.72, 0.3, rgb(164, 42, 60), rgb(44, 36, 38))
	windowSticker(F, 0, 2.1, 0.74, b.W - 0.65, 0.25, rgb(168, 42, 62), {
		{ text = "OPEN   한우 셀프오마카세", color = WHITE, sy = 0.76, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	signBox(F, 0, 3.08, 0.2, b.W - 0.6, 1.02, rgb(42, 24, 28), rgb(142, 24, 38), {
		{
			text = '<font color="#F4ECE8">한우</font>  셀마카세',
			color = WHITE,
			x = 0.48,
			sx = 0.82,
			sy = 0.72,
			thick = 0.03,
		},
		{
			text = "일반음식점",
			color = WHITE,
			x = 0.91,
			y = 0.16,
			sx = 0.16,
			sy = 0.2,
		},
	}, { depth = 0.16 })
	windowSticker(F, -1.8, 1.45, 0.19, 1.15, 0.55, nil, {
		{ text = "한우 셀프\n오마카세", color = WHITE, sy = 0.82 },
	}, { lit = false })
	Dress.plate(F, -h + 0.22, "4450")

	-- 남서 모서리 대형 버건디 세로 지주 간판(u=+3.95, w=0.08 기둥에 rectBlade 브래킷 밀착, door=2.45 와 1.50m 이격 + CanCollide=false!)
	Dress.box(F, "PylonPost", h + 0.2, 2.85, 0.08, 0.14, 5.7, 0.14, rakeLook, false)
	rectBlade(F, h + 0.2, 4.25, 0.62, 2.85, rgb(122, 22, 36), {
		{ text = "한\n우\n셀\n마\n카\n세", color = WHITE, sy = 0.88, thick = 0.02 },
	}, { frameCol = rgb(44, 24, 28) })

	-- 전면 좌측 실외기 + 붉은 드럼 화분 4개(전부 door=2.45 ±1.35m 완전 회피, CanCollide=false!)
	acUnit(F, -h + 0.12, 0.45, 0.18, { ground = false, scale = 0.85, hoseSide = 1 })
	streetProps(F, {
		pots = {
			{
				u = -3.1,
				w = 0.44,
				potCol = rgb(168, 36, 44),
				leafCol = rgb(58, 102, 44),
				size = 1.25,
			},
			{
				u = -2.1,
				w = 0.44,
				potCol = rgb(168, 36, 44),
				leafCol = rgb(62, 106, 46),
				size = 1.15,
			},
			{
				u = -0.8,
				w = 0.44,
				potCol = rgb(168, 36, 44),
				leafCol = rgb(56, 98, 42),
				size = 1.2,
			},
			{
				u = 0.4,
				w = 0.44,
				potCol = rgb(168, 36, 44),
				leafCol = rgb(60, 104, 46),
				size = 1.15,
			},
		},
	})

	-- 노출 남측면(R, 16.7m!): 에스프레소 갈색 사이딩 + 창 3개 + 주방문 + 배기 후드 + 가스관·우수관 + 코너 버건디 리턴
	wallJoints(
		R,
		-R.width * 0.48,
		R.width * 0.48,
		0.2,
		EAVE - 0.1,
		0.24,
		0,
		rgb(32, 24, 22),
		0.125,
		{
			noVert = true,
		}
	)
	Dress.box(R, "SouthBurgundyReturn", -R.width * 0.5 + 1.1, 3.08, 0.16, 2.2, 0.96, 0.1, {
		color = rgb(142, 24, 38),
		material = METAL,
	})
	for _, su in { -5.5, -1.5, 2.5 } do
		Dress.window(
			R,
			su,
			1.65,
			2.1,
			1.15,
			{ frame = INK, glass = rgb(44, 52, 58), cols = 2, w = 0.12 }
		)
		sillStain(R, su, 1.0, 2.1, rgb(30, 22, 20), 0.128)
	end
	doorDetail(R, 6.2, {
		width = 1.0,
		height = 2.1,
		wOff = 0.12,
		frameCol = rgb(68, 72, 78),
		leafCol = rgb(118, 122, 128),
		walkable = false,
		double = false,
		solidLeaf = true,
		noMat = true,
	})
	gasMeterPipe(R, 4.5, 3.45, rgb(222, 186, 46), { wOff = 0.12 })
	downpipe(R, -R.width * 0.5 + 0.25, EAVE, rgb(76, 78, 82), { wOff = 0.12 })
	downpipe(R, R.width * 0.5 - 0.25, EAVE, rgb(76, 78, 82), { wOff = 0.12 })
	wallUtils(R, {
		wOff = 0.12,
		vents = {
			{ u = 3.6, v = 2.45, size = 0.32 },
			{ u = 5.2, v = 2.45, size = 0.32 },
		},
		lamps = {
			{ u = -6.8, v = 2.6 },
			{ u = -3.4, v = 2.6 },
			{ u = 0.6, v = 2.6 },
		},
	})

	-- 동후면(B): 연회색 외벽 + 주방 창 2개 + 후면 철문
	Dress.box(B, "RearWall", 0, EAVE * 0.5, 0.08, b.W, EAVE, 0.12, {
		color = rgb(186, 186, 182),
		family = "painted_concrete",
	})
	Dress.window(
		B,
		-2.0,
		1.7,
		1.2,
		0.9,
		{ frame = WHITE, glass = rgb(52, 62, 70), cols = 2, w = 0.14 }
	)
	Dress.window(
		B,
		2.0,
		1.7,
		1.2,
		0.9,
		{ frame = WHITE, glass = rgb(52, 62, 70), cols = 2, w = 0.14 }
	)
	doorDetail(B, 0.0, {
		width = 1.0,
		height = 2.05,
		wOff = 0.14,
		frameCol = rgb(88, 92, 98),
		leafCol = rgb(124, 128, 134),
		walkable = false,
		double = false,
		solidLeaf = true,
		noMat = true,
	})
end

-- 10. 충효로 4447 (ShopFloor 보존!): 2층 가로골 은회색·검정 금속 파사드 '미가회초밥 / 물푸레노래마을 / 유나전기'(경사 동면 크라운 + 서측 1/3 오픈 캐노피 데크 + 서면 배너).
-- facing="north", b.W=20.4 -> [r0, r1]=[-1.8, +10.2] (center +4.2), doorAt=1.6 (|1.6-4.2|=2.6>=2.4).
-- 근거: WCJywYz96b(180°), nZ1jHW4_VI(175°), 8BLOLYXAMy(277°), AyUy0_F5dR(80°)
ChunghyoRo["충효로 4447"] = function(model: Model)
	local silverSiding: Dress.Look = { color = rgb(168, 172, 178), family = "metal_panel" }
	local blackMetal: Dress.Look = { color = rgb(30, 32, 36), family = "metal_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 1.6, 3.4, silverSiding)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back -- F=북, L=동(충효로), R=서(강남1길), B=남
	local h, TOP = b.W / 2, 7.8
	local deckSplit = 6.0 -- -10.2..+6.0 2층·상부 크라운 본채, +6.0..+10.2 서측 오픈 캔틸레버 데크!

	-- 2층 동측 본채 + 동측 전고 검정 코너 + 전면 밀착 검정 크라운(w=0.14) + 서측 캔틸레버 지붕 데크
	Dress.mass(F, "Upper2FEast", -h, deckSplit, 3.4, 5.9, 0, b.D, silverSiding)
	Dress.mass(F, "BlackCrownMain", -h, deckSplit, 5.9, TOP, 0, b.D, blackMetal)
	Dress.box(
		F,
		"BlackCrownFascia",
		(-h + deckSplit) * 0.5,
		6.85,
		0.07,
		deckSplit + h,
		TOP - 5.9,
		0.14,
		blackMetal
	)
	Dress.box(F, "EastBlackCorner", -8.3, TOP * 0.5, 0.08, 3.8, TOP, 0.16, blackMetal)
	-- 서측 오픈 캔틸레버 검정 지붕판 + 코너 철골 기둥
	Dress.mass(F, "WestCantileverRoof", deckSplit, h, 6.45, 7.45, 0, b.D, blackMetal)
	local colPieces: { BasePart } = {
		Dress.box(F, "DeckColF", h - 0.3, 4.95, -0.3, 0.24, 3.1, 0.24, blackMetal),
		Dress.box(F, "DeckColB", h - 0.3, 4.95, -b.D + 0.3, 0.24, 3.1, 0.24, blackMetal),
		Dress.box(
			F,
			"DeckBeam",
			(deckSplit + h) * 0.5,
			6.35,
			-0.22,
			h - deckSplit,
			0.24,
			0.24,
			blackMetal
		),
	}
	safeWeld(F, colPieces, "WestDeckColumns", blackMetal, false, true)
	-- 동면(L) 사다리꼴 경사 파라펫(EastBlackWall 앞면 +0.15m 밀착!)
	local slopeWedge = Instance.new("WedgePart")
	slopeWedge.Name = "EastSlopedCrown"
	slopeWedge.Anchored = true
	slopeWedge.CanCollide = false
	slopeWedge.CanTouch = false
	slopeWedge.Color = blackMetal.color
	slopeWedge.Material = Enum.Material.Metal
	slopeWedge.Size = Vector3.new(b.W * 0.45, 0.75, L.width) * SPM
	slopeWedge.CFrame = L.cf
		* CFrame.new(Vector3.new(0, TOP + 0.375, -b.W * 0.225 + 0.15) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	slopeWedge.Parent = L.parent

	-- 북면(F) 1층: walkable ShopFloor 출입문(door=1.6) + 우측 흰틀 정사각 창 3개 + 가로골 리브
	if hasShop then
		local holes: { Dress.Hole } = {}
		if door - 1.05 - (r0 + 0.25) > 0.35 then
			table.insert(holes, { u0 = r0 + 0.25, u1 = door - 1.05, v0 = 0.45, v1 = 2.38 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 })
		local winSpans = { { 3.65, 5.25 }, { 5.85, 7.45 }, { 8.05, 9.65 } }
		for _, ws in winSpans do
			if ws[1] > door + 1.05 and ws[2] < r1 - 0.15 then
				table.insert(holes, { u0 = ws[1], u1 = ws[2], v0 = 1.08, v1 = 2.4 })
			end
		end
		Dress.wall(F, "Silver1FL", -6.4, r0, 0, 3.4, 0.14, silverSiding)
		Dress.wall(F, "Front1F", r0, h, 0, 3.4, 0.14, silverSiding, holes)
		if door - 1.05 - (r0 + 0.25) > 0.35 then
			glazing(F, r0 + 0.25, door - 1.05, 0.45, 2.38, 1, INK, rgb(42, 52, 60), false)
		end
		for _, ws in winSpans do
			if ws[1] > door + 1.05 and ws[2] < r1 - 0.15 then
				local wu = (ws[1] + ws[2]) * 0.5
				local wsu = ws[2] - ws[1]
				Dress.pane(F, wu, 1.74, wsu, 1.32, rgb(42, 52, 60), 0.38)
				local wfLook: Dress.Look = { color = rgb(232, 234, 236), material = METAL }
				local wfPieces: { BasePart } = {
					Dress.box(F, "WfT", wu, 2.4, 0.15, wsu + 0.1, 0.07, 0.07, wfLook),
					Dress.box(F, "WfB", wu, 1.08, 0.15, wsu + 0.1, 0.07, 0.07, wfLook),
					Dress.box(F, "WfL", ws[1], 1.74, 0.15, 0.07, 1.32, 0.07, wfLook),
					Dress.box(F, "WfR", ws[2], 1.74, 0.15, 0.07, 1.32, 0.07, wfLook),
					Dress.box(F, "WfM", wu, 1.74, 0.15, 0.055, 1.32, 0.06, wfLook),
					Dress.box(F, "WfH", wu, 1.38, 0.15, wsu, 0.05, 0.06, wfLook),
				}
				safeWeld(F, wfPieces, "SquareWinFrame", wfLook, false, false)
			end
		end
	else
		glazing(F, -1.5, door - 1.05, 0.45, 2.38, 1, INK, rgb(42, 52, 60), true)
		for _, wu in { 4.45, 6.65, 8.85 } do
			Dress.window(F, wu, 1.74, 1.6, 1.32, {
				frame = rgb(232, 234, 236),
				glass = rgb(42, 52, 60),
				cols = 2,
				rows = 2,
				w = 0.14,
			})
		end
	end
	-- 출입문(door±1.0)·좌측 유리·정사각 3창을 완전 회피해 분할 시공한 은회색 가로골 리브
	local silRibCol = rgb(126, 130, 136)
	wallJoints(F, -6.3, r0 + 0.2, 0.18, 3.35, 0.18, 0, silRibCol, 0.148, { noVert = true })
	wallJoints(F, r0 + 0.2, h - 0.1, 2.52, 3.35, 0.18, 0, silRibCol, 0.148, { noVert = true })
	wallJoints(F, door + 1.0, h - 0.1, 0.18, 1.0, 0.18, 0, silRibCol, 0.148, { noVert = true })
	for _, pier in { { door + 1.0, 3.58 }, { 5.32, 5.78 }, { 7.52, 7.98 }, { 9.72, h - 0.1 } } do
		if pier[2] - pier[1] > 0.22 then
			wallJoints(F, pier[1], pier[2], 1.0, 2.52, 0.18, 0, silRibCol, 0.148, { noVert = true })
		end
	end
	wallJoints(
		F,
		-h + 0.1,
		-6.45,
		0.18,
		TOP - 0.1,
		0.2,
		0,
		rgb(18, 20, 22),
		0.168,
		{ noVert = true }
	)
	wallJoints(
		F,
		-6.35,
		deckSplit - 0.1,
		5.95,
		TOP - 0.1,
		0.2,
		0,
		rgb(18, 20, 22),
		0.148,
		{ noVert = true }
	)

	-- 출입구 붉은 포티코 '회초밥 味家'(좌 -0.84 / 우 +0.84 겹침 0!) + 내부 붉은 LED '수산' + walkable doorDetail
	Dress.box(F, "EntryPortico", door, 2.82, 0.42, 3.6, 0.48, 0.82, {
		color = rgb(176, 38, 36),
		material = METAL,
	})
	Dress.sign(F, door - 0.84, 2.82, 0.85, 1.68, 0.42, rgb(176, 38, 36), {
		{ text = "회초밥", color = WHITE, sy = 0.74, thick = 0.02 },
	})
	Dress.sign(F, door + 0.84, 2.82, 0.85, 1.68, 0.42, rgb(232, 226, 218), {
		{ text = "味家", color = rgb(168, 40, 40), sy = 0.78, thick = 0.02 },
	})
	windowSticker(F, door, 2.38, 0.22, 1.55, 0.32, rgb(32, 24, 26), {
		{ text = '<font color="#FF4848">수산</font>', color = WHITE, sy = 0.76 },
	}, { lit = true, canvasH = 104 })
	doorDetail(F, door, {
		width = 1.85,
		height = 2.4,
		wOff = 0.14,
		frameCol = INK,
		walkable = true,
		stepH = 0.12,
		stepCol = rgb(44, 46, 50),
	})

	-- 2층 리본창 + '유나전기' 유리 시트지 + 상단 검정 파사드 '미가회초밥 / 물푸레노래마을'(BlackCrownFascia 앞 w=0.18 밀착!)
	Dress.window(F, -0.3, 4.65, 11.8, 1.85, {
		frame = rgb(212, 216, 220),
		glass = rgb(68, 86, 94),
		cols = 6,
		rows = 2,
		w = 0.05,
	})
	windowSticker(F, -5.3, 5.05, 0.19, 1.65, 0.52, nil, {
		{ text = "유나전기", color = rgb(228, 232, 236), sy = 0.78 },
	}, { lit = false })
	Dress.sign(F, -4.6, 6.95, 0.18, 6.2, 1.32, nil, {
		{
			text = '<font color="#D96B48">미가</font><font color="#F4ECE0">회초밥</font>',
			color = WHITE,
			sy = 0.8,
			thick = 0.04,
		},
	})
	Dress.sign(F, 2.3, 6.95, 0.18, 6.4, 1.32, nil, {
		{
			text = '<font color="#4ED0A8">물푸레</font><font color="#E66C54">노래마을</font>',
			color = WHITE,
			sy = 0.78,
			thick = 0.04,
		},
	})
	-- 1층 좌측 음식 사진 포스터 + '2F 물푸레 노래마을' 명판 + 구즈넥 벽등 + 번호판 4447
	menuBoard(F, -4.2, 1.65, 0.18, 2.35, 1.9, rgb(44, 38, 42), rgb(56, 48, 54), {
		{
			text = '<font color="#E65448">미가회초밥 점심특선</font>\n회밥 · 물회',
			color = WHITE,
			sy = 0.68,
			thick = 0.02,
		},
	}, { lit = false })
	menuBoard(F, -8.2, 1.75, 0.2, 1.32, 0.92, rgb(52, 54, 58), rgb(22, 24, 28), {
		{
			text = '<font color="#E8B848">2F 물푸레\n노래마을</font>',
			color = WHITE,
			sy = 0.78,
		},
	}, { lit = false })
	Dress.plate(F, -6.8, "4447")
	wallUtils(F, { wOff = 0.16, lamps = { { u = -8.2, v = 2.55 } } })
	downpipe(F, -h + 0.2, TOP, rgb(48, 50, 56), { wOff = 0.16 })
	acUnit(F, -7.2, 0.45, 0.2, { ground = false, scale = 0.88 })
	acUnit(F, -5.2, 0.45, 0.2, { ground = false, scale = 0.88 })

	-- 북면 조경석·관목 + 나무 벤치 2개 + 휴지통(전부 door=1.6 ±1.35m 완전 회피, CanCollide=false!)
	local basaltLook: Dress.Look = { color = rgb(46, 48, 50), family = "slate_stone" }
	local rockPieces: { BasePart } = {}
	for _, rx in { -8.8, -6.0, 3.8, 6.2, 8.6 } do
		table.insert(rockPieces, Dress.box(F, "Bslt", rx, 0.26, 0.56, 0.88, 0.52, 0.65, basaltLook))
	end
	safeWeld(F, rockPieces, "BasaltRocks", basaltLook, false, true)
	local benchLook: Dress.Look = { color = rgb(118, 92, 68), family = "wood_slat" }
	local benchPieces: { BasePart } = {}
	for _, bx in { -6.8, 5.2 } do
		table.insert(
			benchPieces,
			Dress.box(F, "BnSeat", bx, 0.44, 1.25, 1.55, 0.07, 0.45, benchLook)
		)
		table.insert(
			benchPieces,
			Dress.box(F, "BnBack", bx, 0.72, 1.05, 1.55, 0.34, 0.06, benchLook)
		)
		table.insert(
			benchPieces,
			Dress.box(F, "BnLegL", bx - 0.62, 0.22, 1.25, 0.08, 0.44, 0.42, benchLook)
		)
		table.insert(
			benchPieces,
			Dress.box(F, "BnLegR", bx + 0.62, 0.22, 1.25, 0.08, 0.44, 0.42, benchLook)
		)
	end
	safeWeld(F, benchPieces, "WoodBenches", benchLook, false, true)
	local bin = Dress.box(F, "TrashBin", -5.2, 0.38, 1.05, 0.74, 0.34, 0.34, {
		color = rgb(186, 190, 196),
		material = METAL,
	})
	bin.Shape = Enum.PartType.Cylinder
	bin.CFrame = F.cf
		* CFrame.new(Vector3.new(-5.2, 0.38, 1.05) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	streetProps(F, {
		pots = {
			{
				u = -8.4,
				w = 0.58,
				potCol = basaltLook.color,
				leafCol = rgb(56, 78, 42),
				size = 0.95,
			},
			{ u = 4.4, w = 0.58, potCol = basaltLook.color, leafCol = rgb(58, 82, 44), size = 1.0 },
			{
				u = 7.4,
				w = 0.58,
				potCol = basaltLook.color,
				leafCol = rgb(54, 76, 40),
				size = 1.05,
			},
			{ u = 9.4, w = 0.58, potCol = basaltLook.color, leafCol = rgb(56, 78, 42), size = 0.9 },
		},
	})

	-- 동측 충효로변(L, 11.1m): 검정 가로골 벽 + '물푸레노래마을' + 남동 외부계단 녹백 줄무늬 어닝 + 소형 주차 부스
	Dress.box(L, "EastBlackWall", 0, TOP * 0.5, 0.08, L.width, TOP, 0.14, blackMetal)
	wallJoints(L, -L.width * 0.48, L.width * 0.48, 0.2, TOP - 0.1, 0.2, 0, rgb(18, 20, 22), 0.155, {
		noVert = true,
	})
	Dress.sign(L, 0.4, 6.25, 0.22, 6.8, 1.15, nil, {
		{
			text = '<font color="#4ED0A8">물푸레</font><font color="#F4F4F4">노래마을</font>',
			color = WHITE,
			sy = 0.76,
			thick = 0.03,
		},
	})
	-- 동측 충효로변(L, 11.1m): 북측(+2.4) 외부계단·녹백 어닝, 남동 모서리(-4.6) 주차 부스 완전 분리!
	ribbedAwning(L, 2.4, 3.45, 2.2, 1.15, 0.42, rgb(42, 118, 86), rgb(44, 52, 48), {
		stripeCol = WHITE,
	})
	Dress.box(L, "EastStairSteps", 2.4, 1.15, 0.65, 1.65, 2.2, 0.95, {
		color = rgb(138, 140, 142),
		family = "painted_concrete",
	}, false)
	Dress.box(L, "EastKiosk", -4.6, 1.05, 1.45, 1.75, 2.05, 1.35, {
		color = rgb(216, 218, 220),
		family = "metal_panel",
	}, false)

	-- 서측 강남1길변(R, 11.1m): 가로골 은회색 벽 + 흰 철문 + 상부 창 + 대형 '회밥·물회' 배너 + 실외기·우수관
	Dress.box(R, "WestSilverWall", 0, 1.8, 0.08, R.width, 3.6, 0.14, silverSiding)
	wallJoints(R, -R.width * 0.48, R.width * 0.48, 0.18, 3.55, 0.18, 0, rgb(126, 130, 136), 0.155, {
		noVert = true,
	})
	doorDetail(R, 0.2, {
		width = 1.05,
		height = 2.05,
		wOff = 0.15,
		frameCol = rgb(196, 198, 202),
		leafCol = rgb(232, 234, 236),
		walkable = false,
		double = false,
		solidLeaf = true,
		noMat = true,
	})
	Dress.window(
		R,
		3.4,
		2.05,
		1.55,
		0.85,
		{ frame = WHITE, glass = rgb(52, 64, 72), cols = 2, w = 0.15 }
	)
	signBox(R, 0, 3.25, 0.2, 9.8, 0.96, rgb(28, 30, 34), rgb(36, 40, 46), {
		{
			text = '<font color="#E65448">미가회초밥 점심특선</font>   회밥 · 물회',
			color = WHITE,
			sy = 0.68,
			thick = 0.03,
		},
	}, { lit = false, depth = 0.1 })
	acUnit(R, -4.8, 0.42, 0.16, { ground = false, scale = 0.86 })
	downpipe(R, -5.1, 6.5, rgb(146, 150, 156), { wOff = 0.15 })
	Dress.box(B, "SouthSilverClad", 0, 1.75, 0.04, b.W, 3.5, 0.08, {
		color = rgb(138, 142, 148),
		family = "metal_panel",
	})
end

-- 11. 충효로 4445: 4층+옥탑 대형 학원·갈비 복합상가 '명륜진사갈비 / 오투입시학원 / 해피훈교육 / 확인영어 / 브레인스쿨' + 서후면 대형 배기덕트·실외기 6대.
-- 근거: u9Mb8M-zUC(280°), bfpJnQBxyv(280°), xT-qc284Yj(95°), bfB34i131M(95°)
ChunghyoRo["충효로 4445"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back -- F=동(충효로 21.0m), B=서(강남1길), R=북, L=남
	local h, TOP = b.W / 2, 14.4
	local stone: Dress.Look = { color = rgb(164, 166, 168), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(32, 30, 32), family = "slate_stone" }
	local walnutWood: Dress.Look = { color = rgb(52, 42, 34), family = "wood_slat" }
	local rearConc: Dress.Look = { color = rgb(168, 168, 164), family = "painted_concrete" }
	local tealGlass = rgb(88, 158, 162)

	-- 4층 본체(granite_panel 은 600mm 자동 줄눈 → 수동 wallJoints 생략!) + 파라펫(14.4..15.0m)
	Dress.mass(F, "Ground1F", -h, h, 0, 3.8, 0, b.D, darkBase)
	Dress.mass(F, "UpperBody", -h, h, 3.8, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.58, stone, rgb(56, 60, 66))

	-- 동면(F) 우측(북) 4층 청록 유리 계단탑(u=+6.2..+10.2) + 1층 '오투입시학원' 로비
	glazing(F, 6.3, 10.1, 0.1, 2.65, 3, INK, rgb(42, 54, 62), true)
	doorDetail(F, 8.2, {
		width = 1.75,
		height = 2.42,
		wOff = 0.18,
		frameCol = INK,
		walkable = false,
		double = true,
		stepH = 0.08,
	})
	signBox(F, 8.2, 3.12, 0.09, 3.8, 0.56, rgb(24, 26, 30), rgb(30, 32, 36), {
		{ text = "오투입시학원", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	Dress.window(F, 8.2, 9.0, 3.6, 10.2, {
		frame = INK,
		glass = tealGlass,
		cols = 2,
		rows = 6,
		w = 0.06,
	})
	for _, lv in { 7.3, 10.8 } do
		Dress.box(F, "TowerLanding", 8.2, lv, 0.12, 3.8, 0.52, 0.12, stone)
	end
	Dress.plate(F, 5.8, "4445")

	-- 동면(F) 좌/중앙 1층 '명륜진사갈비': 반투명 유리로 내부 호박색 글로우 투과 + 목재 격자 살창 + 전면 목재 데크 + 골드 간판(w=0.09 밀착)
	local mainL, mainR = -9.8, 5.4
	local mainMid, mainW = (mainL + mainR) * 0.5, mainR - mainL
	Dress.box(F, "GalbiBack", mainMid, 1.46, 0.04, mainW, 2.38, 0.04, { color = rgb(28, 24, 22) })
	Dress.box(F, "GalbiAmberGlow", mainMid, 1.85, 0.09, mainW - 1.2, 0.95, 0.03, {
		color = rgb(248, 198, 122),
		material = Enum.Material.Neon,
	})
	local gbGlass = Dress.box(F, "GalbiGlass", mainMid, 1.46, 0.165, mainW, 2.38, 0.025, {
		color = rgb(44, 38, 34),
		reflect = 0.1,
	})
	gbGlass.Transparency = 0.35
	gbGlass.CastShadow = false
	local slatPieces: { BasePart } = {
		Dress.box(F, "WdTop", mainMid, 2.62, 0.2, mainW, 0.06, 0.08, walnutWood),
	}
	for sIdx = 0, 18 do
		local su = mainL + mainW * sIdx / 18
		if math.abs(su - -3.8) > 0.95 then
			table.insert(
				slatPieces,
				Dress.box(F, "WdSlat", su, 1.46, 0.2, 0.07, 2.38, 0.08, walnutWood)
			)
		end
	end
	safeWeld(F, slatPieces, "GalbiWoodLattice", walnutWood, false, true)
	Dress.box(F, "FrontWoodDeck", mainMid, 0.16, 0.65, mainW, 0.32, 1.15, walnutWood, false)
	doorDetail(F, -3.8, {
		width = 1.85,
		height = 2.4,
		wOff = 0.18,
		frameCol = walnutWood.color,
		handleCol = rgb(206, 178, 108),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	Dress.box(F, "DeckDoorMat", -3.8, 0.332, 0.64, 1.28, 0.022, 0.68, {
		color = rgb(52, 56, 62),
		material = Enum.Material.Fabric,
	}, false)
	signBox(F, -2.8, 3.22, 0.09, 12.6, 0.96, rgb(146, 122, 74), rgb(26, 24, 26), {
		{
			text = '<font color="#C8A86B">MYEONG RYUN JINSA PORK RIBS</font>\n<font color="#EED298">명륜진사갈비</font>',
			color = WHITE,
			sy = 0.84,
			thick = 0.03,
		},
	})

	-- 동면(F) 2·3·4층 대형 청록 리본창 + 전 층 실제 학원 간판·시트지(전화번호·로고 제외)
	Dress.window(
		F,
		mainMid,
		5.55,
		mainW,
		2.55,
		{ frame = INK, glass = tealGlass, cols = 8, rows = 2, w = 0.05 }
	)
	windowSticker(F, -6.2, 5.95, 0.19, 5.4, 1.25, rgb(242, 244, 246), {
		{
			text = '<font color="#3A8C54">오투</font> <font color="#C83438">입시</font> <font color="#3A8C54">학원</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	}, { lit = false })
	windowSticker(F, -0.8, 5.95, 0.19, 4.2, 1.25, rgb(242, 244, 246), {
		{
			text = "초등부 · 중등부 · 고등부",
			color = rgb(43, 56, 76),
			sy = 0.66,
			thick = 0.02,
		},
	}, { lit = false })
	windowSticker(F, 3.4, 5.95, 0.19, 3.6, 1.25, rgb(242, 244, 246), {
		{
			text = '<font color="#C83438">단과\n전문</font>',
			color = INK,
			sy = 0.82,
			thick = 0.03,
		},
	}, { lit = false })
	windowSticker(F, mainMid, 4.55, 0.19, 14.4, 0.44, rgb(36, 40, 46), {
		{
			text = "수학 · 단과반 · 영재원 · 특목고 · 한문 · 한국사 · 과학논술 · 국어과 · 영어과",
			color = WHITE,
			sy = 0.7,
		},
	}, { lit = false, canvasH = 104 })

	Dress.window(
		F,
		mainMid,
		9.05,
		mainW,
		2.55,
		{ frame = INK, glass = tealGlass, cols = 8, rows = 2, w = 0.05 }
	)
	windowSticker(F, -6.2, 9.45, 0.19, 5.8, 1.25, rgb(242, 244, 246), {
		{
			text = '<font color="#2868A8">해피</font> <font color="#2E8B57">훈</font> <font color="#2868A8">교육</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	}, { lit = false })
	windowSticker(F, 1.4, 9.45, 0.19, 7.4, 1.25, rgb(242, 244, 246), {
		{
			text = '<font color="#C83438">확인</font> <font color="#2654A4">영어</font>  <font color="#C83438">단과전문</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	}, { lit = false })
	windowSticker(F, mainMid, 8.05, 0.19, 14.4, 0.42, rgb(42, 46, 52), {
		{
			text = "개인별 맞춤학습 · 창의력 영재반 · 특목고 준비반 · IBT 토플 · NEW 영작",
			color = WHITE,
			sy = 0.7,
		},
	}, { lit = false, canvasH = 104 })

	Dress.window(
		F,
		mainMid,
		12.55,
		mainW,
		2.55,
		{ frame = INK, glass = tealGlass, cols = 8, rows = 2, w = 0.05 }
	)
	signBox(F, -4.6, 12.65, 0.2, 9.3, 1.15, rgb(30, 74, 158), rgb(246, 246, 248), {
		{
			text = '<font color="#283448">영재교육원</font>  <font color="#1E4A9E">브레인스쿨</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	})
	signBox(F, 2.8, 12.65, 0.2, 4.7, 1.15, rgb(186, 46, 52), rgb(246, 246, 248), {
		{
			text = "실물중심 사고력 · 창의 센터",
			color = rgb(40, 52, 72),
			sy = 0.62,
			thick = 0.02,
		},
	})

	acUnit(F, -9.8, 0.52, 0.18, { ground = false, scale = 0.9 })
	downpipe(F, -h + 0.18, TOP, rgb(124, 128, 134))
	wallUtils(F, {
		wOff = 0.14,
		cctv = { u = -1.2, v = 2.68, yaw = 14 },
		lamps = { { u = -7.2, v = 2.68 }, { u = -2.8, v = 2.68 }, { u = 1.6, v = 2.68 } },
	})
	-- 전면 데크 앞 홍보 배너 스탠드(데크 밖 w=1.40, 판독 불가 → 빈 장식 보드) + 회양목 화단
	streetProps(F, {
		aFrames = {
			{
				u = -4.8,
				w = 1.4,
				boardCol = rgb(38, 56, 94),
				frameCol = INK,
				su = 0.56,
				sv = 1.25,
				labels = {},
			},
		},
		pots = {
			{
				u = -7.2,
				w = 1.45,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(64, 98, 40),
				size = 0.9,
			},
			{
				u = -1.2,
				w = 1.45,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(64, 98, 40),
				size = 0.9,
			},
			{
				u = 4.5,
				w = 1.45,
				potCol = rgb(98, 100, 104),
				leafCol = rgb(64, 98, 40),
				size = 0.9,
			},
		},
	})

	-- 서후면(B, 강남1길 주차장 전면!): 풍화 콘크리트(3층 위 솔리드 콘크리트!) + 캐노피 '명륜진사갈비' + 쌍배기덕트 + 실외기 6대!
	Dress.box(B, "RearConcWall", 0, TOP * 0.5, 0.05, b.W, TOP, 0.08, rearConc)
	Dress.box(B, "RearDark1F", 0, 1.9, 0.07, b.W, 3.8, 0.08, {
		color = rgb(92, 94, 98),
		family = "painted_concrete",
	})
	wallJoints(B, -h + 0.2, h - 0.2, 4.0, TOP - 0.3, 3.4, 4.8, rgb(128, 128, 124), 0.095)
	Dress.window(
		B,
		1.5,
		7.4,
		15.2,
		2.1,
		{ frame = WHITE, glass = rgb(54, 72, 82), cols = 6, w = 0.09 }
	)
	sillStain(B, -2.5, 6.2, 6.2, rgb(122, 122, 118), 0.098)
	sillStain(B, 4.8, 6.2, 5.4, rgb(122, 122, 118), 0.098)
	windowSticker(B, -1.2, 7.4, 0.23, 6.2, 1.2, rgb(242, 244, 246), {
		{
			text = '<font color="#2868A8">해피 훈 교육</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	}, { lit = false, solidGlass = true })
	windowSticker(B, 5.2, 7.4, 0.23, 5.4, 1.2, rgb(242, 244, 246), {
		{
			text = '<font color="#C83438">확인</font> <font color="#2654A4">영어</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	}, { lit = false, solidGlass = true })
	-- 후면 대형 콘크리트 캐노피 + 남색 '명륜진사갈비' 간판 + 로비·서비스 문
	Dress.box(B, "RearCanopy", -1.2, 3.2, 0.72, 5.6, 0.36, 1.38, {
		color = rgb(104, 106, 110),
		family = "painted_concrete",
	})
	signBox(B, -0.8, 3.55, 1.38, 4.2, 0.72, rgb(22, 42, 78), rgb(28, 52, 92), {
		{ text = "명륜진사갈비", color = WHITE, sy = 0.72, thick = 0.03 },
	}, { depth = 0.12 })
	doorDetail(B, -1.2, {
		width = 1.65,
		height = 2.38,
		wOff = 0.11,
		frameCol = INK,
		walkable = false,
		double = true,
		stepH = 0.1,
	})
	doorDetail(B, -5.8, {
		width = 1.05,
		height = 2.15,
		wOff = 0.11,
		frameCol = rgb(72, 76, 82),
		leafCol = rgb(112, 116, 122),
		walkable = false,
		double = false,
		solidLeaf = true,
		noMat = true,
	})
	-- 시그니처 대형 아연도금 은색 주방 배기덕트(캐노피 -4.0..+1.6 우측 밖 u=+1.85/+2.40 나란히 수직 상승!)
	local ductLook: Dress.Look = { color = rgb(176, 180, 184), family = "metal_panel" }
	local ductPieces: { BasePart } = {
		Dress.box(B, "DkHoriz", 1.0, 2.55, 0.36, 3.2, 0.44, 0.44, ductLook),
		Dress.box(B, "DkVertR", 1.85, 9.0, 0.36, 0.44, 13.3, 0.44, ductLook),
		Dress.box(B, "DkCapR", 1.85, 15.72, 0.36, 0.66, 0.14, 0.66, ductLook),
		Dress.box(B, "DkVertL", 2.4, 8.6, 0.36, 0.38, 12.4, 0.38, ductLook),
		Dress.box(B, "DkCapL", 2.4, 14.88, 0.36, 0.56, 0.12, 0.56, ductLook),
	}
	for dv = 4.2, 13.8, 2.4 do
		table.insert(ductPieces, Dress.box(B, "DkBrkR", 1.85, dv, 0.24, 0.54, 0.07, 0.4, ductLook))
		table.insert(ductPieces, Dress.box(B, "DkBrkL", 2.4, dv, 0.24, 0.48, 0.07, 0.4, ductLook))
	end
	safeWeld(B, ductPieces, "KitchenExhaustDuct", ductLook, false, true)
	-- 후면 실외기 6대(덕트 +2.40 우측 밖 u=3.6/5.8/8.0, 지상 v=0.35 지면 밀착 + 벽부착 w=0.09 밀착) + 가스·우수관 + 파란 크레이트
	for _, au in { 3.6, 5.8, 8.0 } do
		acUnit(B, au, 0.35, 0.11, { ground = true, scale = 0.92 })
		acUnit(B, au, 4.65, 0.09, { ground = false, scale = 0.88 })
	end
	gasMeterPipe(B, -8.4, 12.0, rgb(222, 186, 46), { wOff = 0.11, meterCount = 3 })
	downpipe(B, -h + 0.25, TOP, rgb(142, 146, 152), { wOff = 0.11 })
	downpipe(B, h - 0.25, TOP, rgb(142, 146, 152), { wOff = 0.11 })
	wallUtils(B, { wOff = 0.11, meterBox = { u = -7.2, v = 1.6 } })
	streetProps(B, {
		crates = {
			{ u = 9.0, w = 0.58, col = rgb(48, 92, 162), stack = 2 },
			{ u = 9.6, w = 0.58, col = rgb(218, 222, 226), stack = 1 },
		},
	})

	-- 남·북 측면(L, R): 화강석 + 3개 층 청록 리본창
	for _, sf in { L, R } do
		for _, fv in { 5.55, 9.05, 12.55 } do
			Dress.window(
				sf,
				0,
				fv,
				10.0,
				1.9,
				{ frame = INK, glass = tealGlass, cols = 5, w = 0.04 }
			)
		end
	end

	-- 옥상 계단실 옥탑(서북측 d=b.D-2.4 → 서후면 B w=0 밀착!) + 물탱크·환기구·난간
	rooftopGear(b, TOP, {
		penthouse = {
			u = 6.2,
			d = b.D - 2.4,
			su = 4.4,
			sd = 4.8,
			h = 3.4,
			look = rearConc,
			doorFace = "front",
		},
		waterTank = {
			u = -4.5,
			d = 14.5,
			style = "panel",
			col = rgb(226, 228, 224),
			radius = 1.1,
			h = 1.6,
		},
		guardrail = { height = 0.9, sides = { "left", "right" } },
		vents = { { u = -1.5, d = 9.5 }, { u = 2.0, d = 9.5 } },
	})
	-- 옥탑 서면(B u=-6.2, w=0.07 밀착!) '오투 학원' 간판(전화번호 제외)
	signBox(B, -6.2, TOP + 2.0, 0.07, 2.6, 1.85, rgb(186, 194, 208), rgb(228, 234, 244), {
		{
			text = '<font color="#264C8E">오투\n학원</font>',
			color = INK,
			sy = 0.84,
			thick = 0.03,
		},
	}, { depth = 0.14, canvasH = 190 })
end

-- ============================================================================
-- 남측 12동 전용 파사드 보조 헬퍼 (4439..4421 전용, 북측 구간과 무충돌)
-- ============================================================================

-- 내부 슬라이딩 섀시·보안 그릴·하단 불투명 띠·창대 오염을 갖춘 고디테일 창문
-- WindowGlass 는 절대 용접하지 않는다.
local function sashWindow(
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
		sashCol: Color3?,
		grilleCol: Color3?,
		grilleRows: number?,
		frostCol: Color3?,
		frostFrac: number?,
		stain: boolean?,
		stainCol: Color3?,
	}
)
	local wBase = opts.w or 0
	local cols = opts.cols or 2
	local rows = opts.rows or 1
	Dress.window(f, u, v, su, sv, {
		frame = opts.frame,
		glass = opts.glass,
		cols = cols,
		rows = rows,
		w = wBase,
		sill = opts.sill,
	})
	if opts.sashCol then
		local sashLook: Dress.Look = { color = opts.sashCol, material = METAL }
		local sashPieces: { BasePart } = {}
		local cellW = su / cols
		local cellH = sv / rows
		for ci = 0, cols - 1 do
			local cu = u - su * 0.5 + (ci + 0.5) * cellW
			for ri = 0, rows - 1 do
				local cv = v - sv * 0.5 + (ri + 0.5) * cellH
				local sw = cellW - 0.1
				local sh = cellH - 0.1
				if sw > 0.18 and sh > 0.18 then
					table.insert(
						sashPieces,
						Dress.box(
							f,
							"WsT",
							cu,
							cv + sh * 0.5,
							wBase + 0.092,
							sw,
							0.032,
							0.03,
							sashLook
						)
					)
					table.insert(
						sashPieces,
						Dress.box(
							f,
							"WsB",
							cu,
							cv - sh * 0.5,
							wBase + 0.092,
							sw,
							0.032,
							0.03,
							sashLook
						)
					)
					table.insert(
						sashPieces,
						Dress.box(
							f,
							"WsL",
							cu - sw * 0.5,
							cv,
							wBase + 0.092,
							0.032,
							sh,
							0.03,
							sashLook
						)
					)
					table.insert(
						sashPieces,
						Dress.box(
							f,
							"WsR",
							cu + sw * 0.5,
							cv,
							wBase + 0.092,
							0.032,
							sh,
							0.03,
							sashLook
						)
					)
				end
			end
		end
		safeWeld(f, sashPieces, "WindowSash", sashLook, false, false)
	end
	if opts.grilleCol then
		local gLook: Dress.Look = { color = opts.grilleCol, material = METAL }
		local gRows = math.clamp(opts.grilleRows or 5, 2, 12)
		local gPieces: { BasePart } = {}
		for gi = 1, gRows do
			local gv = v - sv * 0.5 + sv * gi / (gRows + 1)
			table.insert(
				gPieces,
				Dress.box(f, "WgBar", u, gv, wBase + 0.094, su - 0.08, 0.036, 0.025, gLook)
			)
		end
		safeWeld(f, gPieces, "WindowGrille", gLook, false, false)
	end
	if opts.frostCol then
		local frac = math.clamp(opts.frostFrac or 0.42, 0.15, 0.75)
		local fh = sv * frac
		local frost = Dress.box(
			f,
			"WindowFrost",
			u,
			v - sv * 0.5 + fh * 0.5 + 0.02,
			wBase + 0.096,
			su - 0.06,
			fh,
			0.014,
			{ color = opts.frostCol }
		)
		frost.Transparency = 0.14
		frost.CastShadow = false
	end
	if opts.stain then
		sillStain(f, u, v - sv * 0.5 - 0.12, su, opts.stainCol, wBase + 0.015)
	end
end

-- 한옥 처마(검은 기와 빗면 + 서까래 목재 용접)
local function hanokEaves(
	f: Dress.Face,
	u0: number,
	u1: number,
	vTop: number,
	wWall: number,
	proj: number,
	drop: number,
	tileLook: Dress.Look,
	woodLook: Dress.Look
)
	local span = u1 - u0
	local midU = (u0 + u1) * 0.5
	local len = math.sqrt(proj * proj + drop * drop)
	local pitch = math.atan2(drop, proj)
	local slab = Dress.box(
		f,
		"HanokEaveTile",
		midU,
		vTop - drop * 0.5,
		wWall + proj * 0.5,
		span + 0.24,
		0.1,
		len + 0.12,
		tileLook
	)
	slab.CFrame = f.cf
		* CFrame.new(Vector3.new(midU, vTop - drop * 0.5, wWall + proj * 0.5) * SPM)
		* CFrame.Angles(pitch, 0, 0)
	slab.CastShadow = true
	-- 기와 골 리브(용접 1파트)
	local ribPieces: { BasePart } = {}
	local ribN = math.clamp(math.floor(span / 0.42), 4, 24)
	for ri = 0, ribN do
		local ru = u0 - 0.06 + (span + 0.12) * ri / ribN
		local rib = Dress.box(
			f,
			"HkRib",
			ru,
			vTop - drop * 0.5 + 0.06,
			wWall + proj * 0.5,
			0.055,
			0.055,
			len + 0.08,
			tileLook
		)
		rib.CFrame = f.cf
			* CFrame.new(Vector3.new(ru, vTop - drop * 0.5 + 0.06, wWall + proj * 0.5) * SPM)
			* CFrame.Angles(pitch, 0, 0)
		table.insert(ribPieces, rib)
	end
	safeWeld(f, ribPieces, "HanokEaveRibs", tileLook, false, false)
	-- 하부 노출 서까래 목재(용접 1파트)
	local rafterPieces: { BasePart } = {
		Dress.box(
			f,
			"HkPlate",
			midU,
			vTop - drop - 0.04,
			wWall + proj * 0.85,
			span,
			0.08,
			0.08,
			woodLook
		),
	}
	local rafN = math.clamp(math.floor(span / 0.45), 4, 22)
	for rf = 0, rafN do
		local ru = u0 + 0.1 + (span - 0.2) * rf / rafN
		local raf = Dress.box(
			f,
			"HkRaf",
			ru,
			vTop - drop * 0.5 - 0.08,
			wWall + proj * 0.5,
			0.07,
			0.08,
			len,
			woodLook
		)
		raf.CFrame = f.cf
			* CFrame.new(Vector3.new(ru, vTop - drop * 0.5 - 0.08, wWall + proj * 0.5) * SPM)
			* CFrame.Angles(pitch, 0, 0)
		table.insert(rafterPieces, raf)
	end
	safeWeld(f, rafterPieces, "HanokRafters", woodLook, false, false)
end

-- 한옥 기와 담장 두겁(양경사 기와 + 용마루 용접 1파트)
local function tileWallCap(
	f: Dress.Face,
	u0: number,
	u1: number,
	vBase: number,
	wOff: number,
	tileLook: Dress.Look
)
	local span = u1 - u0
	local midU = (u0 + u1) * 0.5
	local capPieces: { BasePart } = {
		Dress.box(f, "TcBase", midU, vBase + 0.06, wOff, span + 0.16, 0.1, 0.46, tileLook),
		Dress.box(f, "TcRidge", midU, vBase + 0.19, wOff, span + 0.2, 0.12, 0.14, tileLook),
	}
	for _, sSide in { -1, 1 } do
		local slope = Dress.box(
			f,
			"TcSlope",
			midU,
			vBase + 0.13,
			wOff + sSide * 0.12,
			span + 0.18,
			0.06,
			0.28,
			tileLook
		)
		slope.CFrame = f.cf
			* CFrame.new(Vector3.new(midU, vBase + 0.13, wOff + sSide * 0.12) * SPM)
			* CFrame.Angles(sSide * 0.38, 0, 0)
		table.insert(capPieces, slope)
	end
	safeWeld(f, capPieces, "TileWallCoping", tileLook, false, true)
end

-- 식당 주방 원형 스테인리스 배기 송풍기 + 수평 엘보 덕트(용접 1파트)
local function exhaustBlower(f: Dress.Face, u: number, v: number, wOff: number)
	local ductLook: Dress.Look = { color = rgb(158, 162, 166), material = METAL }
	local pieces: { BasePart } = {}
	local drum = Dress.box(f, "EbDrum", u, v, wOff + 0.26, 0.42, 0.52, 0.52, ductLook)
	drum.Shape = Enum.PartType.Cylinder
	table.insert(pieces, drum)
	table.insert(pieces, Dress.box(f, "EbWall", u, v, wOff + 0.08, 0.42, 0.42, 0.18, ductLook))
	table.insert(
		pieces,
		Dress.box(f, "EbPipe", u + 0.36, v + 0.12, wOff + 0.22, 0.54, 0.24, 0.24, ductLook)
	)
	table.insert(
		pieces,
		Dress.box(f, "EbCap", u + 0.65, v + 0.12, wOff + 0.22, 0.08, 0.28, 0.28, ductLook)
	)
	safeWeld(f, pieces, "KitchenExhaust", ductLook, false, true)
end

-- 20 kg 백색 LPG 가스통 2기 + 동관 매니폴드·레귤레이터(충효로 4423 실물 소품)
local function lpgTankPair(f: Dress.Face, u: number, wOff: number)
	local tankLook: Dress.Look = { color = rgb(218, 220, 224), material = METAL }
	local redLook: Dress.Look = { color = rgb(186, 46, 48), material = METAL }
	local pipeLook: Dress.Look = { color = rgb(166, 134, 86), material = METAL }
	local tankPieces: { BasePart } = {}
	local valvePieces: { BasePart } = {}
	local lineLen = math.max(0.14, wOff - 0.06)
	local pipePieces: { BasePart } = {
		Dress.box(f, "LpReg", u, 1.22, 0.06, 0.16, 0.16, 0.12, pipeLook),
		Dress.box(f, "LpLine", u, 1.22, 0.06 + lineLen * 0.5, 0.44, 0.03, lineLen, pipeLook),
	}
	for _, du in { -0.19, 0.19 } do
		local cyl = Dress.box(f, "LpCyl", u + du, 0.47, wOff, 0.94, 0.31, 0.31, tankLook)
		cyl.Shape = Enum.PartType.Cylinder
		cyl.CFrame = f.cf
			* CFrame.new(Vector3.new(u + du, 0.47, wOff) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(tankPieces, cyl)
		local collar = Dress.box(f, "LpCol", u + du, 1.01, wOff, 0.16, 0.2, 0.2, tankLook)
		collar.Shape = Enum.PartType.Cylinder
		collar.CFrame = f.cf
			* CFrame.new(Vector3.new(u + du, 1.01, wOff) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(tankPieces, collar)
		table.insert(
			valvePieces,
			Dress.box(f, "LpVal", u + du, 1.11, wOff, 0.08, 0.08, 0.08, redLook)
		)
		table.insert(
			pipePieces,
			Dress.box(f, "LpDrop", u + du, 1.17, wOff, 0.025, 0.12, 0.025, pipeLook)
		)
	end
	safeWeld(f, tankPieces, "LPGTanks", tankLook, false, true)
	safeWeld(f, valvePieces, "LPGValves", redLook, false, false)
	safeWeld(f, pipePieces, "LPGManifold", pipeLook, false, false)
end

-- 벽면 밀착 파란 건물번호판(wWall=0 벽에서 뜨지 않도록 wWall+0.03 배치)
local function flushPlate(f: Dress.Face, u: number, wWall: number, text: string)
	Dress.sign(f, u, 1.9, wWall + 0.03, 0.3, 0.3, rgb(28, 58, 104), {
		{ text = text, color = WHITE },
	}, { lit = false })
end

-- 둥근 아치형 자립 입간판 파일런(충효로 4424 한국타이어 실물 표지)
local function standPylon(
	f: Dress.Face,
	u: number,
	wOff: number,
	su: number,
	sv: number,
	sd: number,
	boardCol: Color3,
	baseCol: Color3,
	labels: { Dress.Label },
	lit: boolean
)
	local baseLook: Dress.Look = { color = baseCol, material = METAL }
	local bodyLook: Dress.Look = { color = boardCol }
	Dress.box(f, "PylonBase", u, 0.14, wOff, su + 0.1, 0.28, sd + 0.1, baseLook, false)
	local straightH = math.max(0.5, sv - su * 0.5)
	Dress.box(f, "PylonBody", u, 0.28 + straightH * 0.5, wOff, su, straightH, sd, bodyLook, false)
	local cap = Dress.box(f, "PylonCap", u, 0.28 + straightH, wOff, sd, su, su, bodyLook, false)
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame = f.cf
		* CFrame.new(Vector3.new(u, 0.28 + straightH, wOff) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local signCenterV = 0.28 + sv * 0.46
	local faceFront = Dress.sign(
		f,
		u,
		signCenterV,
		wOff + sd * 0.5 + 0.015,
		su * 0.84,
		sv * 0.78,
		nil,
		labels,
		{ lit = lit }
	)
	fitSignCanvas(faceFront, su * 0.84, sv * 0.78, labels, 104)
	local backFace: Dress.Face = {
		cf = f.cf
			* CFrame.new(Vector3.new(u, 0, wOff - sd * 0.5) * SPM)
			* CFrame.Angles(0, math.pi, 0),
		width = su,
		parent = f.parent,
	}
	local faceBack = Dress.sign(
		backFace,
		0,
		signCenterV,
		0.015,
		su * 0.84,
		sv * 0.78,
		nil,
		labels,
		{ lit = lit }
	)
	fitSignCanvas(faceBack, su * 0.84, sv * 0.78, labels, 104)
end

-- 12. 충효로 4439: 전통 한옥 한정식 '경복궁' (좌측 60% 2단 팔작지붕 한옥 + 우측 40% 적벽돌 진입마당·경복궁 바위 + 강남1길 서측 배면).
-- 근거: PXRwM01DbeQ5TVWQrGkcBw(288°), IdI66lLZgM_aBt5zmVbxmw(288°), vsY4r4L5Z7tmGja6bgvSqQ(108°)
ChunghyoRo["충효로 4439"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0.93, 0, 0.36))
	if not b then
		return
	end
	local F, B, L = b.front, b.back, b.left
	local h, EAVE, RISE = b.W / 2, 5.6, 2.1
	local plaster: Dress.Look = { color = rgb(234, 230, 220), family = "dryvit" }
	local timber: Dress.Look = { color = rgb(72, 48, 34), family = "wood_slat" }
	local tileRoof: Dress.Look = { color = rgb(46, 48, 54), family = "slate_stone" }
	local darkBrick: Dress.Look = { color = rgb(68, 70, 74), family = "brick_red" }
	local lowPlaster: Dress.Look = { color = rgb(220, 222, 224), family = "dryvit" }
	local redPave: Dress.Look = { color = rgb(154, 102, 92), family = "paving_block" }
	local boulderLook: Dress.Look = { color = rgb(82, 84, 88), family = "slate_stone" }

	-- 좌측 60% 한옥 본채(u = -7.5..+2.2, d = 3.6..21.2) + 북측 후면 별동(u = +2.2..+7.5, d = 13.0..21.2)
	local hx0, hx1 = -h + 0.2, 2.2
	local hxMid, hxW = (hx0 + hx1) * 0.5, hx1 - hx0
	local setback = 3.6
	Dress.mass(F, "HanokBody", hx0, hx1, 0, EAVE, setback, b.D - 0.4, plaster)
	Dress.mass(F, "NorthRearWing", hx1, h - 0.2, 0, 5.4, 13.0, b.D - 0.4, plaster)

	-- 한옥 본채 목조 기둥·인방 프레임(용접 1파트)
	local framePieces: { BasePart } = {}
	for _, postU in { hx0 + 0.08, -5.0, hxMid, -0.3, hx1 - 0.08 } do
		table.insert(
			framePieces,
			Dress.box(F, "HkPost", postU, EAVE * 0.5, -setback + 0.04, 0.22, EAVE, 0.14, timber)
		)
	end
	for _, beamV in { 0.24, 3.36, EAVE - 0.08 } do
		table.insert(
			framePieces,
			Dress.box(F, "HkBeam", hxMid, beamV, -setback + 0.05, hxW + 0.1, 0.2, 0.16, timber)
		)
	end
	safeWeld(F, framePieces, "HanokTimberFrame", timber, false, true)

	-- 1·2층 사이 하단 기와 처마 + 우측 마당쪽 처마
	hanokEaves(F, hx0 - 0.15, hx1 + 0.15, 3.52, -setback, 0.85, 0.34, tileRoof, timber)
	local innerCourtR: Dress.Face = {
		cf = F.cf
			* CFrame.new(Vector3.new(hx1, 0, -8.3) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0),
		width = 9.4,
		parent = F.parent,
	}
	hanokEaves(innerCourtR, -4.6, 4.6, 3.52, 0, 0.78, 0.32, tileRoof, timber)
	-- 우측 안마당 한옥 주출입구(격자 목조 미닫이문 + 디딤돌)
	doorDetail(innerCourtR, -1.6, {
		width = 2.05,
		height = 2.25,
		wOff = 0.06,
		frameCol = rgb(74, 50, 36),
		handleCol = rgb(186, 152, 82),
		stepH = 0.14,
		stepCol = rgb(138, 134, 128),
		walkable = false,
		double = true,
	})

	-- 상단 2단 팔작지붕 박공·기와 지붕·용마루·박공 목조 원형 장식(현판)
	local gableFront: Dress.Face = {
		cf = F.cf * CFrame.new(Vector3.new(hxMid, 0, -setback) * SPM),
		width = hxW,
		parent = F.parent,
	}
	local gableBack: Dress.Face = {
		cf = B.cf * CFrame.new(Vector3.new(-hxMid, 0, -0.4) * SPM),
		width = hxW,
		parent = B.parent,
	}
	Dress.gable(gableFront, "FrontGable", EAVE, hxW, RISE, 0.24, plaster)
	Dress.gable(gableBack, "BackGable", EAVE, hxW, RISE, 0.24, plaster)
	Dress.pitched(gableFront, hxW, b.D - setback - 0.4, EAVE, RISE, 0.62, tileRoof, 0.48)
	-- 용마루(지붕 마루대 + 양끝 치미 장식)
	local ridgePieces: { BasePart } = {
		Dress.box(
			gableFront,
			"HkRidge",
			0,
			EAVE + RISE + 0.22,
			-(b.D - setback - 0.4) * 0.5,
			0.34,
			0.32,
			b.D - setback + 0.9,
			tileRoof
		),
		Dress.box(gableFront, "HkFinF", 0, EAVE + RISE + 0.44, 0.52, 0.42, 0.32, 0.28, tileRoof),
		Dress.box(
			gableFront,
			"HkFinB",
			0,
			EAVE + RISE + 0.44,
			-(b.D - setback) - 0.12,
			0.42,
			0.32,
			0.28,
			tileRoof
		),
	}
	safeWeld(gableFront, ridgePieces, "HanokRidge", tileRoof, false, true)
	-- 박공 중앙 팔각·원형 목조 장식(짙은 밤색 테두리 + 청록·금빛 중앙)
	local medRing = Dress.box(
		F,
		"GableMedallionRim",
		hxMid,
		EAVE + 0.84,
		-setback + 0.08,
		0.12,
		0.88,
		0.88,
		timber
	)
	medRing.Shape = Enum.PartType.Cylinder
	medRing.CFrame = F.cf
		* CFrame.new(Vector3.new(hxMid, EAVE + 0.84, -setback + 0.08) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local medCore = Dress.box(
		F,
		"GableMedallionCore",
		hxMid,
		EAVE + 0.84,
		-setback + 0.12,
		0.08,
		0.56,
		0.56,
		{ color = rgb(74, 108, 72) }
	)
	medCore.Shape = Enum.PartType.Cylinder
	medCore.CFrame = F.cf
		* CFrame.new(Vector3.new(hxMid, EAVE + 0.84, -setback + 0.12) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	-- 북측 후면 별동 기와 지붕
	local northRoofF: Dress.Face = {
		cf = F.cf * CFrame.new(Vector3.new((hx1 + h - 0.2) * 0.5, 0, -13.0) * SPM),
		width = h - 0.2 - hx1,
		parent = F.parent,
	}
	Dress.pitched(northRoofF, h - 0.2 - hx1, b.D - 13.4, 5.4, 1.35, 0.35, tileRoof, 0.52)

	-- 전면(F) 한옥 창(2층 3분할 목조창 + 1층 목조창 2개)
	sashWindow(F, hxMid, 4.62, 3.4, 1.25, {
		frame = rgb(74, 52, 38),
		glass = rgb(68, 92, 86),
		cols = 3,
		w = -setback,
		sashCol = rgb(228, 226, 220),
		sill = rgb(138, 92, 74),
		stain = true,
	})
	for _, w1u in { -5.3, -0.3 } do
		sashWindow(F, w1u, 1.65, 2.2, 1.25, {
			frame = rgb(74, 52, 38),
			glass = rgb(64, 84, 82),
			cols = 2,
			w = -setback,
			sashCol = rgb(220, 218, 212),
		})
	end

	-- 우측 40% 적벽돌 진입마당(CanCollide=false 얇은 포장판) + 양측 화강석 연석 테두리 + 안마당 한옥 처마등
	Dress.box(
		F,
		"BrickDriveway",
		(1.4 + h - 0.1) * 0.5,
		0.03,
		-6.5,
		h - 1.5,
		0.06,
		13.0,
		redPave,
		false
	)
	local curbLook: Dress.Look = { color = rgb(164, 162, 158), family = "granite_panel" }
	Dress.box(F, "DriveCurbL", 1.38, 0.08, -6.5, 0.22, 0.16, 12.6, curbLook, false)
	Dress.box(F, "DriveCurbR", 4.25, 0.08, -6.5, 0.22, 0.16, 12.6, curbLook, false)
	wallUtils(innerCourtR, { lamps = { { u = -1.6, v = 2.65, col = rgb(72, 48, 34) } } })
	-- 2층 한옥 창 하부 적벽돌 허리띠 + 박공 처마 목재 도리·공포 장식
	Dress.box(F, "Hanok2FSillBand", hxMid, 3.74, -setback + 0.03, 3.6, 0.34, 0.06, {
		color = rgb(148, 86, 68),
		family = "brick_red",
	})
	local bracketPieces: { BasePart } = {}
	for _, bu in { hx0 + 0.5, -5.0, hxMid, -0.3, hx1 - 0.5 } do
		table.insert(
			bracketPieces,
			Dress.box(F, "HkCorbel", bu, EAVE - 0.22, -setback + 0.22, 0.16, 0.18, 0.42, timber)
		)
	end
	safeWeld(F, bracketPieces, "HanokEaveCorbels", timber, false, true)

	-- 전면(F) 짙은 회흑색 벽돌 기와 담장 + 대문 기둥 + 우측 흰 회벽 담장 + 경복궁 자연석 바위
	Dress.box(
		F,
		"CourtyardWallL",
		(-h + 0.1 + 1.25) * 0.5,
		0.72,
		-0.35,
		h + 1.15,
		1.44,
		0.34,
		darkBrick,
		true
	)
	wallJoints(F, -h + 0.1, 1.25, 0.08, 1.4, 0.12, 0.28, rgb(48, 50, 54), -0.17, { stagger = true })
	tileWallCap(F, -h + 0.1, 1.25, 1.44, -0.35, tileRoof)

	-- 대문 기둥 2기(피라미드 기와갓 + 갓등)
	local pierLampBulbs: { BasePart } = {}
	for _, pierU in { 1.35, 4.25 } do
		Dress.box(F, "GatePier", pierU, 0.89, -0.35, 0.56, 1.78, 0.56, darkBrick, true)
		Dress.box(F, "GatePierCap", pierU, 1.84, -0.35, 0.7, 0.14, 0.7, tileRoof)
		Dress.box(F, "GatePierTop", pierU, 1.94, -0.35, 0.44, 0.1, 0.44, tileRoof)
		table.insert(
			pierLampBulbs,
			Dress.box(F, "GateLantern", pierU, 2.08, -0.35, 0.18, 0.2, 0.18, {
				color = rgb(255, 224, 162),
				material = Enum.Material.Neon,
			})
		)
	end
	safeWeld(
		F,
		pierLampBulbs,
		"GateLanterns",
		{ color = rgb(255, 224, 162), material = Enum.Material.Neon },
		false,
		false
	)

	-- 우측 흰 회벽 낮은 담장 + 기와 두겁
	Dress.box(
		F,
		"CourtyardWallR",
		(4.45 + h - 0.1) * 0.5,
		0.56,
		-0.35,
		h - 4.55,
		1.12,
		0.32,
		lowPlaster,
		true
	)
	tileWallCap(F, 4.45, h - 0.1, 1.12, -0.35, tileRoof)

	-- 상징적인 우측 '경복궁' 자연석 화강암 표지석 + 소나무/회양목 식재
	local rockPieces: { BasePart } = {
		Dress.box(F, "RkMain", 5.65, 1.18, -1.55, 2.35, 1.48, 1.1, boulderLook),
		Dress.box(F, "RkShoulderL", 4.75, 0.92, -1.5, 0.85, 1.02, 0.92, boulderLook),
		Dress.box(F, "RkShoulderR", 6.65, 0.84, -1.62, 0.78, 0.88, 0.96, boulderLook),
		Dress.box(F, "RkCrown", 5.5, 1.92, -1.6, 1.35, 0.34, 0.78, boulderLook),
	}
	safeWeld(F, rockPieces, "GyeongbokBoulder", boulderLook, true, true)
	local boulderSign = Dress.sign(F, 5.55, 1.38, -0.98, 1.75, 0.58, nil, {
		{ text = "경복궁", color = rgb(234, 228, 212), sy = 0.78, thick = 0.03 },
	}, { lit = false })
	fitSignCanvas(
		boulderSign,
		1.75,
		0.58,
		{ { text = "경복궁", color = rgb(234, 228, 212) } },
		104
	)
	-- 우측 바위 뒤 소나무·상록수 + 좌측 보도변 회양목 생울타리(LeafyGrass -> 실제 1파트 식생 메시)
	for _, pineU in { 4.85, 6.25 } do
		Dress.box(
			F,
			"PineFoliage",
			pineU,
			1.95,
			-2.55,
			1.65,
			2.35,
			1.65,
			{ color = rgb(44, 72, 42), material = Enum.Material.LeafyGrass },
			false
		)
	end
	for _, hedgeU in { -6.1, -4.3, -2.5, -0.7 } do
		Dress.box(
			F,
			"SidewalkHedge",
			hedgeU,
			0.34,
			0.42,
			1.55,
			0.62,
			0.55,
			{ color = rgb(64, 98, 40), material = Enum.Material.LeafyGrass },
			false
		)
	end

	-- 전면(F) 대형 흰 마당 간판(전화번호·원형 엠블럼 제외) + 연두색 수상 배너 + 4439 번호판
	local postLook: Dress.Look = { color = rgb(52, 54, 58), material = METAL }
	local signPosts: { BasePart } = {
		Dress.box(F, "SpL", -6.5, 1.8, -1.65, 0.1, 3.6, 0.1, postLook),
		Dress.box(F, "SpR", 0.6, 1.8, -1.65, 0.1, 3.6, 0.1, postLook),
	}
	safeWeld(F, signPosts, "YardSignPosts", postLook, false, true)
	signBox(F, -3.0, 3.04, -1.55, 8.6, 1.4, rgb(58, 60, 64), rgb(236, 234, 228), {
		{
			text = "경복궁",
			color = rgb(43, 92, 78),
			x = 0.22,
			y = 0.42,
			sx = 0.36,
			sy = 0.58,
			thick = 0.03,
		},
		{
			text = "Kyeongbok Palace",
			color = rgb(88, 92, 86),
			x = 0.22,
			y = 0.8,
			sx = 0.34,
			sy = 0.2,
		},
		{
			text = "갈비살 · 보리굴비 · 육회비빔밥\n숯불구이전문점",
			color = rgb(74, 68, 62),
			x = 0.68,
			y = 0.52,
			sx = 0.56,
			sy = 0.66,
		},
	}, { trimCol = rgb(66, 68, 72) })
	signBox(F, -2.8, 1.82, -1.55, 6.2, 0.56, rgb(64, 108, 46), rgb(186, 198, 72), {
		{
			text = '<font color="#1E3A68">2025 대한민국 소상공인대회</font> <font color="#9E2424">중소벤처기업부장관상 수상</font>',
			color = rgb(30, 58, 104),
			sy = 0.72,
			thick = 0.02,
		},
	}, { lit = false, depth = 0.1, trim = 0.04 })
	Dress.sign(F, 4.25, 1.32, -0.04, 0.3, 0.3, rgb(28, 58, 104), {
		{ text = "4439", color = WHITE },
	}, { lit = false })

	-- 서측 배면(B, 강남1길 15.4m 전체 실측 외관!): 기와 담장 + 수직 세장 창 2개 + 2층 발코니 난간 + 주방 배기 송풍기 3기 + 배면 간판
	Dress.box(B, "RearBrickWall", 0, 0.72, 0.55, b.W - 0.2, 1.44, 0.34, darkBrick, true)
	wallJoints(
		B,
		-h + 0.1,
		h - 0.1,
		0.08,
		1.4,
		0.12,
		0.28,
		rgb(48, 50, 54),
		0.73,
		{ stagger = true }
	)
	tileWallCap(B, -h + 0.1, h - 0.1, 1.44, 0.55, tileRoof)

	-- 배면 좌측(-u, 북측) 좌단 소처마 + 수직 슬릿 창 2개(보 절단 방지 분리!) + 대형 흰 '경복궁' 배면 간판 + 구즈넥 조명 2기
	hanokEaves(B, -h + 0.2, -6.8, 3.45, -0.4, 0.55, 0.24, tileRoof, timber)
	local rearBeamPieces: { BasePart } = {
		Dress.box(B, "RbSeg1", -5.22, 3.28, -0.36, 4.55, 0.18, 0.14, timber),
		Dress.box(B, "RbSeg2", -1.68, 3.28, -0.36, 0.95, 0.18, 0.14, timber),
		Dress.box(B, "RbSeg3", -0.25, 3.28, -0.36, 0.3, 0.18, 0.14, timber),
	}
	safeWeld(B, rearBeamPieces, "RearTimberBeam", timber, false, true)
	for _, slitU in { -2.55, -0.8 } do
		sashWindow(B, slitU, 3.4, 0.54, 3.55, {
			frame = rgb(54, 42, 34),
			glass = rgb(58, 84, 108),
			cols = 1,
			rows = 3,
			w = -0.38,
		})
	end
	signBox(B, -5.0, 2.38, -0.31, 4.2, 1.48, rgb(76, 74, 70), rgb(232, 230, 224), {
		{ text = "경복궁", color = rgb(43, 92, 78), y = 0.28, sy = 0.36, thick = 0.03 },
		{ text = "Gyeongbok Palace", color = rgb(88, 92, 86), y = 0.52, sy = 0.14 },
		{
			text = "갈비살 · 보리굴비 · 육회비빔밥\n숯불구이전문점",
			color = rgb(82, 74, 66),
			y = 0.78,
			sy = 0.3,
		},
	})
	wallUtils(B, {
		wOff = -0.38,
		lamps = {
			{ u = -6.1, v = 3.55, col = INK },
			{ u = -3.9, v = 3.55, col = INK },
		},
	})
	-- 배면 우측(+u, 남측) 2층 테라스 통창·철제 난간 + 1층 스테인리스 주방 배기 송풍기 3기
	sashWindow(B, 3.9, 4.45, 3.6, 2.05, {
		frame = INK,
		glass = rgb(68, 92, 102),
		cols = 3,
		w = -0.38,
		stain = true,
	})
	Dress.box(B, "RearBalconyDeck", 3.9, 3.24, -0.1, 6.4, 0.14, 0.65, plaster, false)
	weldRail(B, 3.9, 3.3, 6.2, 0.95, INK, 0.18, "RearTerraceRail")
	for _, exU in { 1.8, 4.0, 6.2 } do
		exhaustBlower(B, exU, 2.42, -0.36)
	end
	sashWindow(
		B,
		4.6,
		1.35,
		1.8,
		1.05,
		{ frame = rgb(74, 52, 38), glass = rgb(66, 84, 92), cols = 2, w = -0.38 }
	)

	-- 우수관(한옥 처마 모서리 + 배면·측면)
	downpipe(F, hx0 + 0.08, EAVE, rgb(66, 48, 38), { wOff = -setback + 0.04 })
	downpipe(F, hx1 - 0.08, EAVE, rgb(66, 48, 38), { wOff = -setback + 0.04 })
	downpipe(B, h - 0.32, EAVE, rgb(66, 48, 38), { wOff = -0.36 })
	sashWindow(
		L,
		-2.5,
		4.6,
		2.2,
		1.25,
		{ frame = rgb(74, 52, 38), glass = rgb(68, 90, 88), cols = 2, w = -0.2 }
	)
	sashWindow(
		L,
		3.5,
		4.6,
		2.2,
		1.25,
		{ frame = rgb(74, 52, 38), glass = rgb(48, 64, 62), cols = 2, w = -0.2 }
	)
end

-- 13. 충효로 4440: 2층 경사 스탠딩심 차콜 맨사드 지붕 + 짙은 갈색 2층 흰 창 3개 + '스모프 양념통닭'(분리된 붉은 차양 2개).
-- 근거: 7DZPJmDCKB52eli0Lkzk9g(108°), 8A756XW4vFYXS7ePD-_JwQ(108°), UnoTd_6kHnpSdT7mlyzmag(108°)
ChunghyoRo["충효로 4440"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h = b.W / 2
	local darkBase: Dress.Look = { color = rgb(42, 38, 40), family = "slate_stone" }
	local brown2F: Dress.Look = { color = rgb(62, 46, 44), family = "brick_red" }
	local mansardMetal: Dress.Look = { color = rgb(38, 40, 46), family = "metal_panel" }
	local mansardRibLook: Dress.Look = { color = rgb(28, 30, 36), material = METAL }
	local sideMetal: Dress.Look = { color = rgb(44, 46, 52), family = "metal_panel" }

	-- 1층(0..3.85) + 2층 갈색 띠벽(3.85..5.45) + 맨사드 지붕 코어(5.45..7.15, 전면 0.85m 후퇴)
	Dress.mass(F, "Base1F", -h, h, 0, 3.85, 0, b.D, darkBase)
	Dress.mass(F, "Band2F", -h, h, 3.85, 5.45, 0, b.D, brown2F)
	Dress.mass(F, "MansardCore", -h, h, 5.45, 7.15, 0.85, b.D, mansardMetal)
	wallJoints(F, -h + 0.05, h - 0.05, 3.9, 5.42, 0.2, 0, rgb(42, 30, 28), 0.015, { noVert = true })

	-- 전면 경사 스탠딩심 금속 맨사드 지붕(v = 5.45..7.15, w = +0.05 -> -0.85)
	local mH, mIn = 1.7, 0.9
	local mLen = math.sqrt(mH * mH + mIn * mIn)
	local mTilt = math.atan2(mIn, mH)
	local mansardSlope = Dress.box(
		F,
		"MansardSlope",
		0,
		5.45 + mH * 0.5,
		0.05 - mIn * 0.5,
		b.W + 0.08,
		mLen,
		0.1,
		mansardMetal,
		true
	)
	mansardSlope.CFrame = F.cf
		* CFrame.new(Vector3.new(0, 5.45 + mH * 0.5, 0.05 - mIn * 0.5) * SPM)
		* CFrame.Angles(-mTilt, 0, 0)
	local mRibs: { BasePart } = {
		Dress.box(F, "MnRidge", 0, 7.18, -0.85, b.W + 0.14, 0.1, 0.18, mansardRibLook),
		Dress.box(F, "MnEave", 0, 5.45, 0.06, b.W + 0.12, 0.08, 0.12, mansardRibLook),
	}
	local seamU = -h + 0.22
	while seamU < h - 0.1 do
		local seam = Dress.box(
			F,
			"MnSeam",
			seamU,
			5.45 + mH * 0.5,
			0.05 - mIn * 0.5 + 0.055,
			0.04,
			mLen,
			0.045,
			mansardRibLook
		)
		seam.CFrame = F.cf
			* CFrame.new(Vector3.new(seamU, 5.45 + mH * 0.5, 0.05 - mIn * 0.5 + 0.055) * SPM)
			* CFrame.Angles(-mTilt, 0, 0)
		table.insert(mRibs, seam)
		seamU += 0.42
	end
	safeWeld(F, mRibs, "MansardStandingSeams", mansardRibLook, false, true)
	for _, cheekSide in { -1, 1 } do
		local cheek = Instance.new("WedgePart")
		cheek.Name = "MansardCheek"
		cheek.Anchored = true
		cheek.CanCollide = false
		cheek.CanTouch = false
		cheek.Size = Vector3.new(0.12, mH, mIn) * SPM
		cheek.CFrame = F.cf
			* CFrame.new(
				Vector3.new(cheekSide * (h - 0.06), 5.45 + mH * 0.5, 0.05 - mIn * 0.5) * SPM
			)
			* CFrame.Angles(0, math.pi, 0)
		cheek.Color = mansardMetal.color
		cheek.Material = METAL
		cheek.Parent = F.parent
	end

	-- 2층 분리된 흰 프레임 정사각 창 3개(좌측 2개 밀착 + 우측 1개) + 창대 오염 + 맨사드 하부 물받이 홈통
	Dress.box(
		F,
		"MansardGutter",
		0,
		5.42,
		0.1,
		b.W + 0.14,
		0.1,
		0.14,
		{ color = rgb(30, 32, 36), material = METAL }
	)
	for _, w2u in { -2.25, -0.65, 2.35 } do
		sashWindow(F, w2u, 4.65, 1.15, 0.95, {
			frame = rgb(238, 240, 242),
			glass = rgb(66, 82, 94),
			cols = 2,
			sill = rgb(224, 226, 228),
			sashCol = rgb(232, 234, 236),
			stain = true,
			stainCol = rgb(44, 34, 32),
		})
	end

	-- 1층 어두운 유리 전면 + 하단 파랑·흰 가로 띠 + 출입문
	Dress.box(F, "FrontStoop", 0, 0.07, 0.36, b.W, 0.14, 0.72, {
		color = rgb(134, 134, 132),
		family = "painted_concrete",
	}, false)
	glazing(F, -h + 0.35, h - 0.35, 0.14, 2.42, 4, rgb(30, 32, 36), rgb(62, 74, 84), true)
	-- 하단 로열블루 + 화이트 수평 킥플레이트(좌·우 쇼윈도, ShopMullion 0.21 바깥 배치)
	local stripeBlue: Dress.Look = { color = rgb(36, 78, 152) }
	for _, seg in { { -3.4, -1.1 }, { 0.42, 3.4 } } do
		local su = seg[2] - seg[1]
		local cu = (seg[1] + seg[2]) * 0.5
		Dress.box(F, "KickBlue", cu, 0.3, 0.222, su, 0.34, 0.02, stripeBlue)
		Dress.box(F, "KickWhite", cu, 0.44, 0.236, su, 0.07, 0.015, { color = WHITE })
	end
	doorDetail(F, -0.35, {
		width = 1.4,
		height = 2.28,
		wOff = 0.18,
		frameCol = rgb(30, 32, 36),
		handleCol = rgb(212, 214, 218),
		stepH = 0,
		noMat = true,
		walkable = false,
		double = false,
	})
	Dress.box(F, "StoopDoorMat", -0.35, 0.152, 0.48, 1.15, 0.024, 0.56, {
		color = rgb(52, 56, 62),
		material = Enum.Material.Fabric,
	}, false)

	-- 분리된 장미빛 붉은 차양 2개(좌·우 독립 배치)
	ribbedAwning(F, -1.75, 2.68, 3.25, 0.72, 0.3, rgb(188, 66, 78), rgb(52, 54, 58))
	ribbedAwning(F, 1.75, 2.68, 3.25, 0.72, 0.3, rgb(188, 66, 78), rgb(52, 54, 58))

	-- 간판 7종(마스코트·전화번호 제외)
	signBox(F, 0, 3.48, 0.09, 6.9, 0.68, rgb(42, 76, 146), rgb(240, 242, 246), {
		{
			text = '<font color="#1E58B0">스모프</font> <font color="#C82834">양념통닭</font>',
			color = rgb(200, 40, 52),
			sy = 0.78,
			thick = 0.03,
		},
	}, { trimCol = rgb(184, 38, 48) })
	signBox(F, 0, 2.93, 0.09, 6.9, 0.24, rgb(146, 26, 36), rgb(176, 32, 42), {
		{ text = "SMOPER CHICKEN        안동강남점", color = WHITE, sy = 0.72 },
	}, { depth = 0.18, trim = 0.03 })
	windowSticker(F, 1.75, 1.48, 0.22, 2.1, 1.15, nil, {
		{
			text = "후라이드  양념\n간장  땡초  마늘",
			color = WHITE,
			sy = 0.76,
			thick = 0.02,
		},
	}, { solidGlass = true })
	windowSticker(F, -2.35, 1.48, 0.22, 1.6, 0.95, nil, {
		{ text = "양념통닭\n치킨전문", color = WHITE, sy = 0.76, thick = 0.02 },
	}, { solidGlass = true })
	windowSticker(F, -0.35, 1.42, 0.22, 0.45, 0.24, rgb(28, 30, 34), {
		{ text = "OPEN", color = rgb(242, 198, 72), sy = 0.76 },
	}, { solidGlass = true })
	flushPlate(F, -3.58, 0, "4440")
	-- 좌측 보도 파란 자립 안내판(판독 불가 -> 빈 파란 안내판)
	Dress.box(F, "CurbBlueStand", -3.45, 0.68, 0.88, 0.36, 1.14, 0.08, {
		color = rgb(36, 78, 152),
		material = METAL,
	}, false)
	Dress.box(F, "CurbBlueBase", -3.45, 0.07, 0.88, 0.44, 0.14, 0.34, {
		color = rgb(44, 46, 52),
		material = METAL,
	}, false)

	-- 전면 하부 소형 흰 화분가드 패널 7개(용접 1파트) + 우측 바닥 에어컨 실외기 + 조명·CCTV·우수관
	local guardLook: Dress.Look = { color = rgb(236, 236, 234) }
	local guardPieces: { BasePart } = {}
	for _, gu in { -2.85, -2.45, -2.05, 0.55, 0.95, 1.35, 1.75 } do
		table.insert(
			guardPieces,
			Dress.box(F, "CgPanel", gu, 0.4, 0.34, 0.24, 0.52, 0.08, guardLook)
		)
	end
	safeWeld(F, guardPieces, "CurbWhitePanels", guardLook, false, true)
	acUnit(F, 2.85, 0.48, 0.18, { ground = true, scale = 0.9 })
	downpipe(F, -h + 0.14, 5.45, rgb(42, 44, 48))
	downpipe(F, h - 0.14, 5.45, rgb(42, 44, 48))
	wallUtils(F, {
		cctv = { u = 3.2, v = 2.72, yaw = -20 },
		lamps = {
			{ u = -2.4, v = 3.98, col = WHITE },
			{ u = 0, v = 3.98, col = WHITE },
			{ u = 2.4, v = 3.98, col = WHITE },
		},
	})

	-- 북측 노출 골목면(L, 23.7m) + 남측(R) 금속 외장·창·가스배관
	Dress.wall(L, "NorthClad", -L.width / 2, L.width / 2, 0, 5.45, 0.08, sideMetal)
	wallJoints(
		L,
		-L.width / 2 + 0.1,
		L.width / 2 - 0.1,
		0.2,
		5.4,
		0.28,
		0,
		rgb(32, 34, 40),
		0.09,
		{ noVert = true }
	)
	for _, lu in { -6.0, 0, 6.0 } do
		sashWindow(
			L,
			lu,
			4.65,
			1.2,
			0.95,
			{ frame = WHITE, glass = rgb(66, 82, 92), cols = 2, w = 0.08 }
		)
	end
	doorDetail(L, -9.5, {
		width = 1.05,
		height = 2.1,
		wOff = 0.08,
		frameCol = rgb(52, 54, 58),
		solidLeaf = true,
		leafCol = rgb(58, 62, 68),
		walkable = false,
		double = false,
		noMat = true,
	})
	gasMeterPipe(L, 7.8, 5.1, rgb(222, 186, 46), { wOff = 0.08, meterCount = 2 })
	downpipe(L, -L.width / 2 + 0.4, 5.45, rgb(48, 50, 56), { wOff = 0.08 })
	Dress.wall(R, "SouthClad", -R.width / 2, R.width / 2, 0, 5.45, 0.08, sideMetal)
	downpipe(R, R.width / 2 - 0.4, 5.45, rgb(48, 50, 56), { wOff = 0.08 })
	wallUtils(L, {
		wOff = 0.08,
		vents = { { u = -3.0, v = 2.6, louver = true }, { u = 3.0, v = 2.6 } },
		meterBox = { u = 8.6, v = 1.55 },
	})
	for _, bu in { -1.6, 1.6 } do
		sashWindow(
			b.back,
			bu,
			4.65,
			1.35,
			0.95,
			{ frame = WHITE, glass = rgb(44, 54, 62), cols = 2 }
		)
	end
	rooftopGear(b, 7.15, {
		vents = { { u = -1.6, d = 8.5 }, { u = 1.6, d = 14.5 } },
		roofAC = { { u = 0, d = 11.5, count = 2 } },
	})
end

-- 14. 충효로 4433: 2층 가로 골 은회색 금속패널 '대흥종합자재 / 영남농자재' + 좌측 '미원비료' 세로 돌출 + 파란 탱크 + 서측 짙은 컨테이너 별관.
-- 근거: QWdxzGYupeJGWTupScLbPQ(290°), kBTd8gTV4PXK4GZJvjFK7Q(290°), j6BW6JUp_ghGmAmhScfRMw(108°)
ChunghyoRo["충효로 4433"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0.94, 0, 0.35))
	if not b then
		return
	end
	local F, B, L = b.front, b.back, b.left
	local h, TOP = b.W / 2, 7.2
	local silverMetal: Dress.Look = { color = rgb(192, 196, 198), family = "metal_panel" }
	local darkAnnex: Dress.Look = { color = rgb(56, 60, 66), family = "metal_panel" }
	local blueEave: Dress.Look = { color = rgb(44, 88, 134), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverMetal)
	Dress.parapet(b, TOP, 0.4, silverMetal, rgb(144, 148, 152))
	-- 가로 골 금속 사이딩 리브(정면 F + 노출 남측면 L + 배면 B 상부)
	wallJoints(
		F,
		-h + 0.05,
		h - 0.05,
		0.2,
		TOP - 0.1,
		0.16,
		0,
		rgb(148, 152, 156),
		0.015,
		{ noVert = true }
	)
	wallJoints(
		L,
		-L.width / 2 + 0.1,
		L.width / 2 - 0.1,
		0.2,
		TOP - 0.1,
		0.16,
		0,
		rgb(148, 152, 156),
		0.015,
		{ noVert = true }
	)

	-- 정면(F) 창: 2층 흰 프레임 2분할 미닫이창 2개 + 1층 우측 흰 프레임 2분할 창 1개(좌측은 자재 적재 벽면)
	for _, w2u in { -1.95, 1.95 } do
		sashWindow(F, w2u, 5.15, 1.85, 1.1, {
			frame = rgb(238, 240, 242),
			glass = rgb(72, 92, 98),
			cols = 2,
			sill = rgb(214, 218, 222),
			sashCol = rgb(228, 232, 236),
			stain = true,
		})
	end
	sashWindow(F, 2.05, 1.65, 1.95, 1.15, {
		frame = rgb(238, 240, 242),
		glass = rgb(68, 82, 92),
		cols = 2,
		sill = rgb(214, 218, 222),
		sashCol = rgb(228, 232, 236),
		stain = true,
	})

	-- 정면(F) 간판 6종(전화번호 제외)
	signBox(F, -0.92, 6.52, 0.09, 5.65, 1.08, rgb(76, 94, 128), rgb(218, 222, 226), {
		{
			text = '<font color="#A24242">대흥</font><font color="#365A92">종합</font><font color="#A24242">자재</font>',
			color = rgb(162, 66, 66),
			y = 0.42,
			sy = 0.62,
			thick = 0.03,
		},
	}, { trimCol = rgb(88, 102, 132) })
	Dress.box(
		F,
		"DaeheungNavyBar",
		-0.92,
		6.08,
		0.282,
		5.62,
		0.16,
		0.02,
		{ color = rgb(64, 88, 126) }
	)
	signBox(F, 2.98, 6.52, 0.09, 1.75, 1.08, rgb(58, 74, 108), rgb(78, 96, 134), {
		{
			text = "철물·공구\n안전용품\n청소도구",
			color = WHITE,
			sy = 0.84,
			thick = 0.02,
		},
	})
	signBox(F, 0, 3.88, 0.09, 6.85, 0.92, rgb(24, 92, 44), rgb(32, 118, 56), {
		{
			text = "우림산업(주) 미원비료경북총판",
			color = rgb(230, 244, 232),
			y = 0.22,
			sy = 0.24,
		},
		{ text = "영남농자재", color = WHITE, y = 0.66, sy = 0.58, thick = 0.04 },
	})
	signBox(F, 0, 3.1, 0.08, 6.85, 0.42, rgb(44, 108, 52), rgb(188, 214, 72), {
		{
			text = "최고 품질의 과일생산은 미원비료를 사용합니다",
			color = rgb(30, 74, 44),
			sy = 0.72,
		},
	}, { lit = false, depth = 0.16, trim = 0.035 })
	rectBlade(F, -h + 0.09, 4.95, 0.48, 2.65, rgb(28, 112, 52), {
		{ text = "미\n원\n비\n료", color = rgb(242, 216, 56), sy = 0.88, thick = 0.03 },
	}, { frameCol = rgb(24, 86, 42) })
	flushPlate(F, 3.82, 0, "4433")

	-- 전면 콘크리트 하역 마당 + 우측 로열블루 대형 플라스틱 탱크/상자 + 좌측 갈색 포대·롤 + 흰 비료포대
	Dress.box(F, "SupplyForecourt", 0, 0.03, 1.15, b.W, 0.06, 2.3, {
		color = rgb(162, 164, 164),
		family = "painted_concrete",
	}, false)
	sillStain(F, 0, TOP - 0.08, b.W - 0.4, rgb(124, 128, 132), 0.015)
	streetProps(F, {
		crates = {
			{ u = -0.35, w = 0.85, col = rgb(232, 234, 232), stack = 2 },
			{ u = 0.25, w = 0.85, col = rgb(228, 230, 226), stack = 1 },
		},
	})
	local tankBlue: Dress.Look = { color = rgb(36, 86, 178) }
	local tankPieces: { BasePart } = {}
	for _, tu in { 2.85, 3.48 } do
		for layer = 0, 1 do
			local tv = 0.36 + layer * 0.64
			table.insert(
				tankPieces,
				Dress.box(F, "BtBody", tu, tv, 1.12, 0.58, 0.6, 0.56, tankBlue)
			)
			table.insert(
				tankPieces,
				Dress.box(F, "BtRim", tu, tv + 0.29, 1.12, 0.61, 0.05, 0.59, tankBlue)
			)
		end
	end
	safeWeld(F, tankPieces, "BlueSupplyTanks", tankBlue, false, true)
	local sackBrown: Dress.Look = { color = rgb(132, 98, 66), material = Enum.Material.Fabric }
	local sackPieces: { BasePart } = {}
	for rowI = 0, 1 do
		for colI = 0, 3 - rowI do
			local su = -3.2 + colI * 0.68 + rowI * 0.34
			local sv = 0.34 + rowI * 0.56
			local roll = Dress.box(F, "AgRoll", su, sv, 0.88, 0.72, 0.56, 0.56, sackBrown)
			roll.Shape = Enum.PartType.Cylinder
			roll.CFrame = F.cf
				* CFrame.new(Vector3.new(su, sv, 0.88) * SPM)
				* CFrame.Angles(0, math.pi * 0.5, 0)
			table.insert(sackPieces, roll)
		end
	end
	safeWeld(F, sackPieces, "AgSupplyRolls", sackBrown, false, true)

	-- 남측 완전 노출 야드면(L, 21.2m): 창고 셔터 베이 + 사무실 출입문 + 2층 흰 창 3개 + '안전·철물·공구' 보조 간판
	shutterBox(L, -2.0, 2.75, 0.04, 4.6, rgb(144, 148, 154), { closedDrop = 2.55, trackDrop = 2.6 })
	doorDetail(L, 6.5, {
		width = 1.15,
		height = 2.25,
		wOff = 0.06,
		frameCol = WHITE,
		walkable = false,
		double = false,
	})
	sashWindow(
		L,
		4.6,
		1.65,
		1.65,
		1.1,
		{ frame = WHITE, glass = rgb(48, 58, 64), cols = 2, sill = rgb(214, 218, 222) }
	)
	for _, lu in { -6.0, 0, 6.0 } do
		sashWindow(
			L,
			lu,
			5.15,
			1.6,
			1.05,
			{ frame = WHITE, glass = rgb(52, 66, 72), cols = 2, sill = rgb(214, 218, 222) }
		)
	end
	signBox(L, 4.5, 3.45, 0.09, 3.8, 0.85, rgb(38, 44, 52), rgb(46, 54, 62), {
		{
			text = '<font color="#F0DC52">안전</font> · 철물 · 공구',
			color = WHITE,
			sy = 0.68,
			thick = 0.03,
		},
	})
	streetProps(L, {
		crates = {
			{ u = 1.5, w = 0.95, col = rgb(228, 230, 228), stack = 2 },
			{ u = 3.2, w = 0.95, col = rgb(224, 226, 224), stack = 2 },
		},
	})

	-- 서측 배면(B, 강남1길): 하부 짙은 차콜 세로 골 컨테이너 별관 + 흰 창 2개 + 녹색 방범문 + 상부 은색 가로 골 + 파란 지붕 처마
	Dress.box(B, "RearDarkAnnex", 0, 1.45, 0.14, b.W, 2.9, 0.28, darkAnnex, true)
	wallJoints(B, -h + 0.08, h - 0.08, 0.1, 2.85, 0, 0.24, rgb(38, 42, 48), 0.29)
	wallJoints(
		B,
		-h + 0.08,
		h - 0.08,
		3.0,
		TOP - 0.1,
		0.16,
		0,
		rgb(148, 152, 156),
		0.015,
		{ noVert = true }
	)
	Dress.box(B, "RearBlueEave", 0, TOP - 0.05, 0.14, b.W + 0.16, 0.28, 0.28, blueEave)
	for _, bu in { -2.4, 0.4 } do
		sashWindow(
			B,
			bu,
			1.55,
			1.25,
			0.85,
			{ frame = WHITE, glass = rgb(44, 52, 58), cols = 2, w = 0.28 }
		)
	end
	doorDetail(B, 3.1, {
		width = 1.0,
		height = 2.12,
		wOff = 0.28,
		frameCol = rgb(44, 102, 58),
		solidLeaf = true,
		leafCol = rgb(52, 114, 66),
		walkable = false,
		double = false,
		noMat = true,
	})

	-- 설비: 우수관·투광등·전기함·CCTV
	downpipe(F, h - 0.14, TOP, rgb(154, 158, 164))
	downpipe(B, -h + 0.18, TOP, rgb(154, 158, 164))
	downpipe(B, h - 0.18, TOP, rgb(154, 158, 164))
	wallUtils(F, {
		lamps = {
			{ u = -2.0, v = TOP + 0.12, col = INK },
			{ u = 1.5, v = TOP + 0.12, col = INK },
		},
	})
	wallUtils(L, {
		meterBox = { u = 8.5, v = 1.6 },
		cctv = { u = 9.8, v = 3.25, yaw = 22 },
		lamps = {
			{ u = -2.0, v = 3.6, col = INK },
			{ u = 4.5, v = 4.15, col = INK },
		},
		vents = { { u = -7.5, v = 2.4, louver = true } },
	})
	rooftopGear(b, TOP, {
		waterTank = { u = 1.6, d = 14.5, radius = 0.65, h = 1.4 },
		vents = { { u = -1.8, d = 8.0 }, { u = -1.8, d = 15.0 } },
	})
end

-- 15. 충효로 4430: 은회색 가로 골 금속패널 정비소 '애니카랜드'(서면 좌·중 무창 통벽, 정비 베이는 남측 노출 코너면 R!).
-- 근거: 9qhihkZ5-dTlIqO49mq9rw(110°), kBTd8gTV4PXK4GZJvjFK7Q(110°), r_R1zJwuWPAHdNnhCUWcLw(110°), xlB5q_biX6MWPpVBGEWRlg(290°)
ChunghyoRo["충효로 4430"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.93, 0, -0.36))
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h, hr, TOP = b.W / 2, R.width / 2, 5.65
	local silverPanel: Dress.Look = { color = rgb(174, 178, 184), family = "metal_panel" }
	local rearSilver: Dress.Look = { color = rgb(188, 192, 196), family = "metal_panel" }
	local plinthLook: Dress.Look = { color = rgb(122, 124, 128), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverPanel)
	Dress.parapet(b, TOP, 0.35, silverPanel, rgb(64, 68, 74))
	Dress.box(F, "PlinthF", 0, 0.16, 0.04, b.W, 0.32, 0.08, plinthLook)
	-- PlinthR 은 남측 출입문(-7.5) 및 정비 베이(0.5, 5.8) 구간을 비우고 분할 배치
	for _, seg in { { -hr, -8.2 }, { -6.8, -1.7 }, { 2.7, 3.6 }, { 8.0, hr } } do
		Dress.box(
			R,
			"PlinthR",
			(seg[1] + seg[2]) * 0.5,
			0.16,
			0.04,
			seg[2] - seg[1],
			0.32,
			0.08,
			plinthLook
		)
	end
	-- 가로 골 금속 패널 줄눈(정면 F + 남측 코너 R)
	wallJoints(
		F,
		-h + 0.06,
		h - 0.06,
		0.36,
		4.45,
		0.14,
		0,
		rgb(134, 138, 144),
		0.015,
		{ noVert = true }
	)
	wallJoints(
		R,
		-hr + 0.06,
		hr - 0.06,
		0.36,
		4.45,
		0.14,
		0,
		rgb(134, 138, 144),
		0.015,
		{ noVert = true }
	)

	-- 정면(F) 좌·중은 실물대로 무창 은색 가로골 통벽 + 중앙 상부 짙은 환기 슬롯 1개만 배치
	Dress.box(
		F,
		"VentRevealSlot",
		-0.3,
		3.92,
		0.08,
		2.6,
		0.38,
		0.08,
		{ color = rgb(38, 42, 46), material = METAL }
	)
	-- 정면(F) 우측 사무실 2층 창 + 1층 창 + 빛바랜 테라코타-살몬 차양
	sashWindow(F, 3.35, 3.85, 2.45, 1.05, {
		frame = rgb(34, 38, 42),
		glass = rgb(66, 82, 92),
		cols = 2,
		sashCol = rgb(228, 230, 232),
		sill = rgb(118, 122, 126),
	})
	sashWindow(F, 3.35, 1.65, 2.45, 1.15, {
		frame = rgb(34, 38, 42),
		glass = rgb(62, 76, 86),
		cols = 2,
		sill = rgb(118, 122, 126),
	})
	ribbedAwning(F, 3.35, 2.48, 3.4, 0.72, 0.34, rgb(176, 124, 108), rgb(74, 64, 62))

	-- 정면(F) 간판 4종(상표 도안·전화번호 제외)
	local redW = h - 4.62
	Dress.box(F, "RedLeftCap", -h + redW * 0.5, 5.05, 0.135, redW, 1.05, 0.27, {
		color = rgb(186, 36, 44),
		material = METAL,
	})
	signBox(F, 0.76, 5.05, 0.09, 10.65, 1.05, rgb(18, 92, 56), rgb(24, 118, 72), {
		{
			text = "애니카랜드",
			color = WHITE,
			x = 0.5,
			y = 0.5,
			sx = 0.44,
			sy = 0.76,
			thick = 0.04,
		},
		{
			text = "정하점 · 수입차 엔진오일",
			color = rgb(232, 246, 238),
			x = 0.84,
			y = 0.5,
			sx = 0.28,
			sy = 0.38,
		},
	}, { trimCol = rgb(34, 134, 84) })
	-- 좌측 흰 사각 포인트 패널(상표 도안 없음)
	Dress.box(
		F,
		"FasciaWhiteAccent",
		-3.15,
		5.05,
		0.275,
		1.7,
		0.5,
		0.03,
		{ color = rgb(238, 240, 242) }
	)
	-- 남서 모서리 짙은 차콜 세로 돌출 간판(사선 판독 불가 -> 무지 다크 메탈 박스)
	rectBlade(F, h - 0.1, 3.85, 0.55, 2.15, rgb(32, 34, 38), {}, {
		frameCol = rgb(24, 26, 30),
		lit = false,
	})
	flushPlate(F, h - 0.3, 0, "4430")

	-- 전면 남서 모서리 회색 뚜껑 쓰레기통 2개(용접 1파트) + 우수관·CCTV
	local binBodyLook: Dress.Look = { color = rgb(176, 178, 174) }
	local binLidLook: Dress.Look = { color = rgb(118, 122, 126) }
	local binBodies: { BasePart } = {}
	local binLids: { BasePart } = {}
	for _, bu in { 4.65, 5.32 } do
		table.insert(
			binBodies,
			Dress.box(F, "WbBody", bu, 0.42, 0.45, 0.5, 0.72, 0.44, binBodyLook)
		)
		table.insert(binLids, Dress.box(F, "WbLid", bu, 0.8, 0.45, 0.54, 0.08, 0.48, binLidLook))
	end
	safeWeld(F, binBodies, "CornerWasteBins", binBodyLook, false, true)
	safeWeld(F, binLids, "CornerWasteLids", binLidLook, false, false)
	downpipe(F, h - 0.4, TOP, rgb(124, 128, 134))
	wallUtils(F, {
		cctv = { u = h - 0.35, v = 4.2, yaw = -25 },
		vents = { { u = -4.2, v = 2.8, louver = true }, { u = -4.2, v = 1.2 } },
		lamps = {
			{ u = -2.5, v = TOP + 0.08, col = INK },
			{ u = 1.0, v = TOP + 0.08, col = INK },
			{ u = 4.5, v = TOP + 0.08, col = INK },
		},
	})
	Dress.box(F, "FrontApron", 0, 0.03, 0.9, b.W, 0.06, 1.8, {
		color = rgb(156, 158, 160),
		family = "painted_concrete",
	}, false)

	-- 남측 노출 코너면(R, 21.0m): 좌측 사무실 창·출입구 + 우측 실제 자동차 정비 베이 2개(Garages.luau 호환 ServiceBay/LiftPost) + 코너 간판 2개 + 타이어 범퍼
	glazing(R, -9.2, -5.2, 0.14, 2.35, 3, rgb(34, 38, 42), rgb(64, 78, 88), true)
	doorDetail(R, -7.5, {
		width = 1.25,
		height = 2.28,
		wOff = 0.18,
		frameCol = rgb(34, 38, 42),
		walkable = false,
		double = false,
	})
	ribbedAwning(R, -7.5, 2.48, 3.2, 0.72, 0.34, rgb(176, 124, 108), rgb(74, 64, 62))
	sashWindow(R, -7.5, 3.85, 2.6, 1.05, {
		frame = rgb(34, 38, 42),
		glass = rgb(66, 82, 92),
		cols = 2,
		sashCol = rgb(228, 230, 232),
	})
	for _, bayU in { 0.5, 5.8 } do
		Dress.box(R, "ServiceBay", bayU, 1.65, 0.08, 4.4, 3.25, 0.12, { color = rgb(22, 24, 28) })
		Dress.box(
			R,
			"ShutterHousing",
			bayU,
			3.48,
			0.14,
			4.52,
			0.34,
			0.28,
			{ color = rgb(148, 152, 158), material = METAL }
		)
		Dress.box(
			R,
			"LiftPost",
			bayU - 1.35,
			1.25,
			0.14,
			0.16,
			2.4,
			0.12,
			{ color = rgb(44, 88, 164), material = METAL }
		)
		Dress.box(
			R,
			"LiftPost",
			bayU + 1.35,
			1.25,
			0.14,
			0.16,
			2.4,
			0.12,
			{ color = rgb(44, 88, 164), material = METAL }
		)
	end
	signBox(R, -7.2, 4.95, 0.09, 5.6, 1.02, rgb(48, 52, 58), rgb(236, 238, 240), {
		{ text = "애니카랜드", color = rgb(24, 118, 72), y = 0.38, sy = 0.56, thick = 0.03 },
		{ text = "수입차 · 국산차 정비", color = rgb(44, 48, 54), y = 0.8, sy = 0.24 },
	})
	signBox(R, 3.2, 3.92, 0.06, 4.2, 0.55, rgb(20, 96, 58), rgb(24, 118, 72), {
		{ text = "자동차 종합정비", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false, depth = 0.12 })
	acUnit(R, -10.0, 0.34, 0.1, { ground = true, scale = 0.9 })
	wallUtils(R, { lamps = { { u = -7.5, v = 2.85, col = INK } } })
	streetProps(R, {
		tires = {
			{ u = -4.5, w = 2.2, stack = 1 },
			{ u = -1.5, w = 2.2, stack = 1 },
			{ u = 1.5, w = 2.2, stack = 1 },
			{ u = 4.5, w = 2.2, stack = 1 },
		},
	})

	-- 동측 배면(B, 강남14길): 세로 골 은백색 창고 벽 + 단차 부속 창고 + 흰 후문
	Dress.wall(B, "RearVerticalClad", -h, h, 0, TOP, 0.08, rearSilver)
	wallJoints(B, -h + 0.1, h - 0.1, 0.2, TOP - 0.1, 0, 0.3, rgb(146, 150, 156), 0.09)
	Dress.box(B, "RearStorageAnnex", 2.2, 1.7, 0.55, 6.2, 3.4, 1.1, rearSilver, true)
	doorDetail(B, -2.8, {
		width = 1.15,
		height = 2.15,
		wOff = 0.1,
		frameCol = rgb(144, 148, 154),
		solidLeaf = true,
		leafCol = rgb(232, 234, 236),
		walkable = false,
		double = false,
		noMat = true,
	})
	gasMeterPipe(B, -5.2, TOP - 0.6, rgb(222, 186, 46), { wOff = 0.09 })
	rooftopGear(b, TOP, {
		vents = { { u = -3.2, d = 9.5 }, { u = 2.8, d = 14.0 } },
		roofAC = { { u = 2.4, d = 6.5, count = 2 } },
	})
end

-- 16. 충효로 4428: 3층 짙은 토프 베이지 화강석 코너 상가 '안동 아구찜'(실내 restaurant 보존!).
-- facing="north", b.W=15.0 -> [r0, r1]=[-4.5, +7.5] (center +1.5), doorAt=4.2 (|4.2-1.5|=2.7>=2.4).
-- 주의: granite_panel 에 수동 wallJoints 절대 금지(자동 600mm 줄눈 내장).
-- 근거: hcoN0LIqdlstglwTpCAkag(105°), mu4VbuNvOy9Qf-rjJ268-Q(20°), 7teMeLb6heMJc4dmc6e6eg(20°)
ChunghyoRo["충효로 4428"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(166, 154, 144), family = "granite_panel" }
	local beltLook: Dress.Look = { color = rgb(142, 132, 122), family = "granite_panel" }
	local bronzeFrame = rgb(44, 40, 38)
	local b, hasShop, r0, r1, door = openGround(model, 4.2, 3.45, stone)
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.45, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(104, 96, 88))
	Dress.box(F, "BeltLedgeF", 0, 3.66, 0.08, b.W + 0.12, 0.12, 0.16, beltLook)
	Dress.box(R, "BeltLedgeR", 0, 3.66, 0.08, R.width + 0.12, 0.12, 0.16, beltLook)

	-- 1층 정면(F) 실내 통과 보존! (door = 4.2 ± 1.35m 구역 CanCollide=true 장애물 금지)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.4,
		h - 0.25,
		0.12,
		2.52,
		stone,
		bronzeFrame,
		rgb(34, 40, 44)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.46,
		wOff = 0.15,
		frameCol = bronzeFrame,
		handleCol = rgb(216, 220, 224),
		stepH = 0.08,
		stepCol = rgb(148, 144, 138),
		walkable = true,
		double = true,
	})
	-- 1층 좌측 상가 불투명 흰 하부 패널(v = 0.12..1.05, door 와 완전히 분리된 좌측) + 상단 트랜섬 바
	local leftPanelLook: Dress.Look = { color = rgb(232, 232, 228) }
	Dress.box(F, "LeftBasePanels", -3.75, 0.58, 0.19, 6.6, 0.92, 0.03, leftPanelLook, false)
	Dress.box(
		F,
		"LeftTransomBar",
		-3.75,
		2.15,
		0.19,
		6.6,
		0.06,
		0.05,
		{ color = bronzeFrame, material = METAL }
	)

	-- 2·3층 정면(F) 실측 비대칭 창 그리드
	sashWindow(F, -3.8, 5.25, 5.6, 1.85, {
		frame = bronzeFrame,
		glass = rgb(70, 90, 100),
		cols = 3,
		sashCol = rgb(198, 202, 206),
		sill = rgb(138, 128, 120),
		stain = true,
	})
	sashWindow(F, 3.6, 5.15, 1.05, 0.45, {
		frame = bronzeFrame,
		glass = rgb(64, 80, 90),
		cols = 1,
		sill = rgb(138, 128, 120),
	})
	sashWindow(F, 6.3, 4.95, 1.35, 1.45, {
		frame = bronzeFrame,
		glass = rgb(68, 88, 98),
		cols = 2,
		sashCol = rgb(214, 216, 218),
		sill = rgb(138, 128, 120),
		stain = true,
	})
	sashWindow(F, -3.8, 8.45, 5.6, 1.75, {
		frame = bronzeFrame,
		glass = rgb(70, 90, 100),
		cols = 3,
		sashCol = rgb(198, 202, 206),
		sill = rgb(138, 128, 120),
		stain = true,
	})
	sashWindow(F, 5.2, 8.45, 3.4, 1.25, {
		frame = bronzeFrame,
		glass = rgb(70, 90, 100),
		cols = 3,
		sashCol = rgb(224, 226, 228),
		sill = rgb(138, 128, 120),
		stain = true,
	})

	-- 정면(F) 간판 5종(전화번호 제외) + 좌/우 상가 분할 석재 기둥(PAIRS/4428 번호판 받침)
	Dress.box(F, "CenterDividePier", 0, 1.72, 0.14, 0.42, 3.44, 0.14, stone, false)
	signBox(F, 3.75, 3.06, 0.22, 7.3, 0.94, rgb(88, 162, 214), rgb(226, 238, 248), {
		{ text = "전문점", color = rgb(58, 88, 120), x = 0.14, y = 0.46, sx = 0.22, sy = 0.36 },
		{
			text = "안동 아구찜",
			color = rgb(30, 62, 138),
			x = 0.56,
			y = 0.5,
			sx = 0.66,
			sy = 0.74,
			thick = 0.04,
		},
	}, { trimCol = rgb(88, 162, 214) })
	Dress.box(
		F,
		"FasciaWaveAccent",
		7.15,
		3.06,
		0.415,
		0.45,
		0.86,
		0.03,
		{ color = rgb(88, 162, 214) }
	)
	rectBlade(F, h - 0.15, 6.25, 0.52, 2.65, rgb(242, 244, 246), {
		{ text = "안\n동\n아\n구\n찜", color = rgb(30, 62, 138), sy = 0.86, thick = 0.03 },
	}, { frameCol = rgb(88, 162, 214) })
	menuBoard(F, 1.65, 1.25, 0.2, 1.75, 1.35, rgb(186, 184, 180), rgb(238, 236, 234), {
		{ text = "안동아구찜", color = rgb(196, 40, 40), y = 0.28, sy = 0.42, thick = 0.02 },
	})
	Dress.box(
		F,
		"FoodPanelAccentF",
		1.65,
		0.96,
		0.236,
		1.4,
		0.55,
		0.012,
		{ color = rgb(188, 66, 62) }
	)
	menuBoard(F, 6.25, 1.35, 0.2, 1.35, 1.65, rgb(186, 184, 180), rgb(242, 242, 240), {
		{ text = "포장 · 배달", color = rgb(196, 40, 40), sy = 0.62, thick = 0.03 },
	})
	flushPlate(F, 0, 0.21, "4428")

	-- 남측 충효로 코너면(R, 11.8m): 1층 식당 모서리창 + 사무실 불투명창 + 우측 계단실 철문 + 대형 바닥 실외기 & 상부 벽부 실외기
	glazing(R, -hr + 0.3, -0.6, 0.12, 2.52, 3, bronzeFrame, rgb(64, 78, 86), true)
	sashWindow(R, 1.75, 1.45, 3.7, 2.0, {
		frame = bronzeFrame,
		glass = rgb(66, 80, 90),
		cols = 3,
		w = 0.12,
		frostCol = rgb(232, 234, 236),
		frostFrac = 0.48,
	})
	doorDetail(R, 4.75, {
		width = 1.35,
		height = 2.3,
		wOff = 0.14,
		frameCol = bronzeFrame,
		solidLeaf = true,
		leafCol = rgb(62, 52, 46),
		stepH = 0.12,
		walkable = false,
		double = false,
		noMat = true,
	})
	-- 남측 2·3층 비대칭 계단실 창 + 넓은 3분할 창 + 우측 2층 불투명 장식패널
	sashWindow(
		R,
		-3.2,
		5.05,
		1.35,
		1.35,
		{ frame = bronzeFrame, glass = rgb(68, 88, 98), cols = 2, sill = rgb(138, 128, 120) }
	)
	sashWindow(R, 1.3, 5.25, 4.6, 1.65, {
		frame = bronzeFrame,
		glass = rgb(70, 90, 100),
		cols = 3,
		sashCol = rgb(224, 226, 228),
		sill = rgb(138, 128, 120),
		stain = true,
	})
	Dress.box(
		R,
		"South2FFrostPanel",
		4.95,
		5.25,
		0.08,
		1.0,
		1.55,
		0.06,
		{ color = rgb(218, 218, 214) }
	)
	sashWindow(
		R,
		-3.4,
		8.25,
		1.65,
		1.55,
		{ frame = bronzeFrame, glass = rgb(68, 88, 98), cols = 2, sill = rgb(138, 128, 120) }
	)
	sashWindow(R, 1.3, 8.45, 4.6, 1.55, {
		frame = bronzeFrame,
		glass = rgb(70, 90, 100),
		cols = 3,
		sashCol = rgb(224, 226, 228),
		sill = rgb(138, 128, 120),
		stain = true,
	})
	-- 남측(R) 간판 3종
	signBox(R, -3.15, 3.06, 0.21, 5.5, 0.94, rgb(88, 162, 214), rgb(226, 238, 248), {
		{ text = "안동 아구찜", color = rgb(30, 62, 138), sy = 0.72, thick = 0.04 },
	}, { trimCol = rgb(88, 162, 214) })
	menuBoard(R, -2.0, 1.35, 0.22, 1.45, 1.55, rgb(186, 184, 180), rgb(242, 242, 240), {
		{ text = "포장 · 배달", color = rgb(196, 40, 40), sy = 0.62, thick = 0.03 },
	}, { solidGlass = true })
	menuBoard(R, -4.2, 1.25, 0.22, 1.55, 1.25, rgb(186, 184, 180), rgb(238, 236, 234), {
		{ text = "안동아구찜", color = rgb(196, 40, 40), y = 0.28, sy = 0.42, thick = 0.02 },
	}, { solidGlass = true })
	Dress.box(
		R,
		"FoodPanelAccentR",
		-4.2,
		0.98,
		0.256,
		1.25,
		0.5,
		0.012,
		{ color = rgb(188, 66, 62) }
	)

	-- 설비 & 실물 소품(F 출입문 door=4.2 ±1.35m 완전 비움!)
	local acStandLook: Dress.Look = { color = rgb(110, 114, 120), material = METAL }
	local standLegs: { BasePart } = {
		Dress.box(R, "AcStL", 2.32, 0.15, 0.34, 0.05, 0.3, 0.42, acStandLook),
		Dress.box(R, "AcStR", 2.98, 0.15, 0.34, 0.05, 0.3, 0.42, acStandLook),
	}
	safeWeld(R, standLegs, "ACGroundStand", acStandLook, false, true)
	acUnit(R, 2.65, 0.74, 0.14, { ground = true, scale = 1.25 })
	acUnit(R, 4.85, 2.95, 0.12, { scale = 0.85 })
	downpipe(R, hr - 0.25, TOP, rgb(124, 126, 130), { wOff = 0.12 })
	downpipe(F, -h + 0.18, TOP, rgb(124, 126, 130), { wOff = 0.14 })
	wallUtils(F, {
		wOff = 0.14,
		cctv = { u = h - 0.35, v = 3.55, yaw = -24 },
		lamps = {
			{ u = 1.6, v = 3.62, col = INK },
			{ u = 5.8, v = 3.62, col = INK },
		},
	})
	wallUtils(R, {
		wOff = 0.12,
		meterBox = { u = 5.45, v = 1.45 },
		lamps = {
			{ u = -4.2, v = 3.62, col = INK },
			{ u = -1.8, v = 3.62, col = INK },
		},
	})
	streetProps(F, {
		pots = {
			{ u = -6.2, w = 0.38, potCol = rgb(228, 228, 224), size = 0.85 },
			{ u = -5.2, w = 0.38, potCol = rgb(172, 102, 74), size = 0.85 },
			{ u = -1.4, w = 0.38, potCol = rgb(228, 228, 224), size = 0.85 },
			{ u = 6.9, w = 0.38, potCol = rgb(228, 228, 224), size = 0.8 },
		},
	})
	streetProps(R, {
		crates = { { u = 3.6, w = 0.45, col = rgb(228, 192, 44), stack = 1 } },
		mailboxes = { { u = 3.92, v = 1.38, w = 0.14, col = rgb(176, 180, 186) } },
	})
	-- 동측면(B) 창·가스배관 + 옥상 계단옥탑·물탱크·난간
	for _, bv in { 5.25, 8.45 } do
		sashWindow(
			B,
			-2.2,
			bv,
			2.2,
			1.45,
			{ frame = bronzeFrame, glass = rgb(48, 64, 72), cols = 2 }
		)
		sashWindow(
			B,
			2.2,
			bv,
			2.2,
			1.45,
			{ frame = bronzeFrame, glass = rgb(48, 64, 72), cols = 2 }
		)
	end
	gasMeterPipe(B, -5.8, TOP - 0.8, rgb(222, 186, 46), { wOff = 0.12 })
	rooftopGear(b, TOP, {
		penthouse = { u = 3.2, d = b.D * 0.65, su = 3.2, sd = 3.4, h = 2.4, look = stone },
		waterTank = { u = -3.4, d = b.D * 0.68, radius = 0.68, h = 1.45 },
		guardrail = { height = 0.88, sides = { "back", "left" } },
	})
end

-- 17. 충효로 4426: 2층 짙은 차콜 가로 랩사이딩 박공 + 흰 박공/처마 트림 + 흰 세로 '에뜨 / 한복, 은' + 우측 부티크 캐노피 & 원형 돌출간판.
-- 근거: XkJKeQyR-I7Y90ofZ2G_Cw(19°), 7teMeLb6heMJc4dmc6e6eg(20°)
ChunghyoRo["충효로 4426"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, EAVE, RISE = b.W / 2, 5.95, 1.45
	local lapDark: Dress.Look = { color = rgb(36, 38, 44), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(34, 36, 42), family = "roof_metal" }
	local whiteTrim: Dress.Look = { color = rgb(238, 240, 242), material = METAL }
	local plinthLook: Dress.Look = { color = rgb(174, 176, 178), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, EAVE, 0, b.D, lapDark)
	Dress.box(F, "BasePlinth", 0, 0.19, 0.04, b.W, 0.38, 0.08, plinthLook)
	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.18, lapDark)
	Dress.gable(b.back, "BackGable", EAVE, b.W, RISE, 0.18, lapDark)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.28, roofDark)
	-- 가로 랩사이딩 줄눈
	wallJoints(
		F,
		-h + 0.06,
		h - 0.06,
		0.42,
		EAVE - 0.1,
		0.2,
		0,
		rgb(24, 26, 30),
		0.015,
		{ noVert = true }
	)
	wallJoints(
		L,
		-L.width / 2 + 0.1,
		L.width / 2 - 0.1,
		0.42,
		EAVE - 0.1,
		0.2,
		0,
		rgb(24, 26, 30),
		0.015,
		{ noVert = true }
	)
	wallJoints(
		R,
		-R.width / 2 + 0.1,
		R.width / 2 - 0.1,
		0.42,
		EAVE - 0.1,
		0.2,
		0,
		rgb(24, 26, 30),
		0.015,
		{ noVert = true }
	)

	-- 선명한 흰 박공 경사 레이크 트림 + 흰 수평 처마 띠(실물 핵심 포인트)
	local rakeAngle = math.atan2(RISE, h)
	local rakeLen = math.sqrt(h * h + RISE * RISE) + 0.32
	local trimPieces: { BasePart } = {
		Dress.box(F, "WhEaveLine", 0, EAVE - 0.04, 0.1, b.W + 0.18, 0.09, 0.1, whiteTrim),
	}
	for _, rSide in { -1, 1 } do
		local rake = Dress.box(
			F,
			"WhRake",
			rSide * h * 0.5,
			EAVE + RISE * 0.5 + 0.04,
			0.12,
			rakeLen,
			0.11,
			0.12,
			whiteTrim
		)
		rake.CFrame = F.cf
			* CFrame.new(Vector3.new(rSide * h * 0.5, EAVE + RISE * 0.5 + 0.04, 0.12) * SPM)
			* CFrame.Angles(0, 0, -rSide * rakeAngle)
		table.insert(trimPieces, rake)
	end
	safeWeld(F, trimPieces, "WhiteGableTrim", whiteTrim, false, true)

	-- 2층 전면 6분할 흰 프레임 리본창(흰 슬라이딩 섀시 + 가로 바)
	sashWindow(F, 0, 4.55, b.W - 0.6, 1.55, {
		frame = rgb(238, 240, 242),
		glass = rgb(68, 84, 96),
		cols = 6,
		sashCol = rgb(232, 234, 236),
		sill = rgb(224, 226, 228),
	})
	Dress.box(F, "Ribbon2FTransom", 0, 4.95, 0.11, b.W - 0.64, 0.045, 0.04, whiteTrim)

	-- 1층 좌·중 쇼윈도(3분할 + 내부 쉬어 화이트 커튼 힌트 + 콘크리트 주차 마당) + 우측 후퇴 부티크 입구 & 검정 돌출 금속 캐노피
	Dress.box(F, "BoutiqueForecourt", 0, 0.03, 1.25, b.W, 0.06, 2.5, {
		color = rgb(176, 174, 170),
		family = "painted_concrete",
	}, false)
	glazing(F, -h + 0.3, 1.35, 0.38, 2.65, 3, rgb(32, 34, 38), rgb(64, 76, 86), true)
	for _, drapeU in { -4.2, -2.1, 0.0 } do
		local drape = Dress.box(
			F,
			"SheerDrape",
			drapeU,
			1.5,
			0.192,
			0.65,
			2.05,
			0.01,
			{ color = rgb(224, 222, 218) }
		)
		drape.Transparency = 0.68
		drape.CastShadow = false
	end
	Dress.box(
		F,
		"ShowTransom",
		-1.9,
		2.05,
		0.2,
		6.45,
		0.055,
		0.04,
		{ color = rgb(164, 168, 174), material = METAL }
	)
	glazing(F, 1.65, h - 0.4, 0.1, 2.65, 3, rgb(146, 150, 156), rgb(62, 74, 84), true)
	doorDetail(F, 3.25, {
		width = 1.25,
		height = 2.48,
		wOff = 0.18,
		frameCol = rgb(164, 168, 174),
		handleCol = WHITE,
		stepH = 0.08,
		walkable = false,
		double = false,
	})
	Dress.box(F, "BoutiqueCanopy", 3.35, 2.86, 0.24, 3.65, 0.42, 0.5, {
		color = rgb(30, 32, 36),
		material = METAL,
	}, false)
	local canopyBulbs: { BasePart } = {}
	for _, bu in { 2.1, 3.35, 4.6 } do
		table.insert(
			canopyBulbs,
			Dress.box(F, "CbLamp", bu, 2.64, 0.34, 0.12, 0.03, 0.12, {
				color = rgb(255, 232, 184),
				material = Enum.Material.Neon,
			})
		)
	end
	safeWeld(
		F,
		canopyBulbs,
		"CanopyDownlights",
		{ color = rgb(255, 232, 184), material = Enum.Material.Neon },
		false,
		false
	)

	-- 간판 8종(전화번호·인물 사진 제외)
	signBox(F, 0, EAVE + 0.62, 0.07, 1.25, 1.28, rgb(42, 44, 48), rgb(240, 240, 238), {
		{ text = "에뜨\n한복, 은", color = rgb(36, 38, 42), sy = 0.78, thick = 0.02 },
	}, { depth = 0.14, trim = 0.04 })
	local canSignL = Dress.sign(F, 2.45, 2.86, 0.51, 1.65, 0.34, nil, {
		{ text = "에뜨스튜디오", color = WHITE, sy = 0.68 },
	})
	fitSignCanvas(canSignL, 1.65, 0.34, { { text = "에뜨스튜디오", color = WHITE } }, 104)
	local canSignR = Dress.sign(F, 4.35, 2.86, 0.51, 1.65, 0.34, nil, {
		{ text = "에뜨앤파티", color = WHITE, sy = 0.68 },
	})
	fitSignCanvas(canSignR, 1.65, 0.34, { { text = "에뜨앤파티", color = WHITE } }, 104)
	roundBlade(F, h - 0.1, 3.62, 0.88, rgb(242, 242, 240), {
		{ text = "에뜨 앤 파티", color = rgb(72, 54, 68), y = 0.34, sy = 0.34, thick = 0.02 },
		{
			text = "한복대여전문점",
			color = rgb(184, 50, 68),
			y = 0.7,
			sy = 0.3,
			thick = 0.02,
		},
	}, { rimCol = rgb(44, 46, 52), armCol = rgb(36, 38, 42) })
	menuBoard(F, 4.45, 1.35, 0.22, 1.05, 1.55, rgb(184, 178, 174), rgb(232, 224, 218), {
		{
			text = "한복대여점\n2층으로 올라오세요\n돌잔치·결혼식·행사",
			color = rgb(74, 58, 68),
			sy = 0.76,
		},
	}, { solidGlass = true })
	windowSticker(F, 2.1, 1.45, 0.22, 0.88, 0.52, nil, {
		{ text = "에뜨 앤 파티", color = WHITE, sy = 0.68 },
	}, { solidGlass = true })
	flushPlate(F, h - 0.18, 0, "4426")

	-- 설비 & 전면 소품 + 측면 창
	wallUtils(F, {
		cctv = { u = 4.8, v = 2.58, yaw = -18 },
		lamps = {
			{ u = -3.8, v = 3.45, col = INK },
			{ u = 0, v = 3.45, col = INK },
			{ u = 3.8, v = 3.45, col = INK },
		},
	})
	downpipe(F, -h + 0.14, EAVE, rgb(32, 34, 38))
	downpipe(R, R.width / 2 - 0.14, EAVE, rgb(32, 34, 38))
	acUnit(L, 4.8, 0.34, 0.02, { ground = true, scale = 0.9 })
	-- 빈 흰 A프레임 이젤 + 우측 입구 화분
	streetProps(F, {
		aFrames = {
			{
				u = 1.0,
				w = 1.35,
				yaw = 14,
				boardCol = rgb(238, 238, 236),
				frameCol = rgb(164, 166, 168),
				labels = {},
			},
		},
		pots = {
			{
				u = 5.02,
				w = 0.45,
				potCol = rgb(224, 220, 216),
				leafCol = rgb(72, 114, 58),
				size = 0.9,
			},
		},
	})
	for _, sideF in { L, R } do
		sashWindow(
			sideF,
			-2.8,
			4.55,
			1.2,
			0.95,
			{ frame = WHITE, glass = rgb(66, 82, 92), cols = 2 }
		)
		sashWindow(
			sideF,
			2.8,
			4.55,
			1.2,
			0.95,
			{ frame = WHITE, glass = rgb(66, 82, 92), cols = 2 }
		)
	end
	for _, bu in { -2.6, 2.6 } do
		sashWindow(
			b.back,
			bu,
			4.55,
			1.65,
			1.1,
			{ frame = WHITE, glass = rgb(66, 82, 92), cols = 2 }
		)
	end
	doorDetail(b.back, 0, {
		width = 1.05,
		height = 2.15,
		wOff = 0.06,
		frameCol = rgb(52, 54, 58),
		solidLeaf = true,
		leafCol = rgb(72, 74, 78),
		walkable = false,
		double = false,
		noMat = true,
	})
	gasMeterPipe(b.back, -4.6, 5.4, rgb(222, 186, 46))
	wallUtils(b.back, { vents = { { u = 3.8, v = 2.4, louver = true } } })
end

-- 18. 충효로 4424: 3층 세로 골 검정 금속패널 전면 + 개방 2베이 타이어 정비소 'HANKOOK 한국타이어' + 2층 흰 창 2개 + 동측 노출 적벽돌 벽 + 자립 파일런·타이어.
-- 근거: XkJKeQyR-I7Y90ofZ2G_Cw(19°), yofagB7jdquRchcZsR0pzw(21°), 1dfvPtO3BJIMQAF5g7DypQ(25°)
ChunghyoRo["충효로 4424"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h, hr, TOP = b.W / 2, R.width / 2, 10.4
	local darkMetal: Dress.Look = { color = rgb(40, 40, 44), family = "metal_panel" }
	local redBrick: Dress.Look = { color = rgb(154, 88, 66), family = "brick_red" }
	local eastLower: Dress.Look = { color = rgb(208, 210, 212), family = "painted_concrete" }
	local whiteSlab: Dress.Look = { color = rgb(222, 222, 220), family = "painted_concrete" }
	local crimsonCanopy: Dress.Look = { color = rgb(132, 34, 42), material = METAL }

	-- Interior/Garages.luau 호환: 통 Body + TireBay 마커(Garages.luau 가 자동으로 뚫고 실내·셔터·리프트를 배치한다!)
	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, darkMetal)
	Dress.box(F, "TireBay", 0, 1.65, 0.08, 8.6, 3.2, 0.14, { color = rgb(24, 26, 30) })
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(36, 36, 40))

	-- 전면(F 상부 2·3층)·서측(L) 세로 골 금속 리브(베이 전면은 비움)
	wallJoints(F, -h + 0.08, h - 0.08, 4.35, TOP - 0.1, 0, 0.28, rgb(26, 26, 30), 0.015)
	wallJoints(
		L,
		-L.width / 2 + 0.1,
		L.width / 2 - 0.1,
		0.2,
		TOP - 0.1,
		0,
		0.28,
		rgb(26, 26, 30),
		0.015
	)
	Dress.box(F, "TireApron", 0, 0.03, 1.35, b.W, 0.06, 2.7, {
		color = rgb(166, 164, 158),
		family = "painted_concrete",
	}, false)

	-- 1층 크림슨 하부 데크 + 경사 캔틸레버 캐노피 'HANKOOK driving emotion / 한국타이어 정하 대리점'(오렌지 스우시 로고·전화번호 제외)
	Dress.box(F, "CanopyDeck", 0, 3.62, 0.68, b.W + 0.3, 0.14, 1.38, crimsonCanopy, false)
	Dress.box(
		F,
		"CanopyTopRoof",
		0,
		4.84,
		0.65,
		b.W + 0.3,
		0.12,
		1.32,
		{ color = rgb(62, 64, 70), material = METAL }
	)
	signBox(F, -1.55, 4.25, 1.15, 7.6, 1.12, rgb(198, 200, 204), rgb(226, 228, 232), {
		{ text = "HANKOOK", color = rgb(34, 36, 40), y = 0.38, sy = 0.56, thick = 0.04 },
		{ text = "driving emotion", color = rgb(82, 86, 94), y = 0.78, sy = 0.22 },
	}, { depth = 0.16, trim = 0.04 })
	-- 중앙 오렌지·검정 사선 슬래시 포인트(캐노피 베젤 1.345 바깥 배치)
	local slashO = Dress.box(F, "CanopyOrangeSlash", 2.48, 4.25, 1.365, 0.18, 1.1, 0.03, {
		color = rgb(218, 86, 34),
		material = METAL,
	})
	slashO.CFrame = F.cf
		* CFrame.new(Vector3.new(2.48, 4.25, 1.365) * SPM)
		* CFrame.Angles(0, 0, math.rad(-18))
	local slashK = Dress.box(F, "CanopyBlackSlash", 2.32, 4.25, 1.365, 0.14, 1.1, 0.03, {
		color = INK,
		material = METAL,
	})
	slashK.CFrame = F.cf
		* CFrame.new(Vector3.new(2.32, 4.25, 1.365) * SPM)
		* CFrame.Angles(0, 0, math.rad(-18))
	signBox(F, 4.0, 4.25, 1.15, 2.85, 1.12, rgb(118, 120, 126), rgb(154, 156, 162), {
		{
			text = "한국타이어\n정하 대리점",
			color = rgb(34, 36, 40),
			sy = 0.68,
			thick = 0.02,
		},
	}, { depth = 0.16, trim = 0.04 })

	-- 2층 흰 프레임 2분할 창 2개(v=5.62, CanopyTopRoof 4.90 위 여유 확보!) + 3층 좌측 흰 창
	for _, w2u in { -1.95, 1.95 } do
		sashWindow(F, w2u, 5.62, 1.75, 1.15, {
			frame = rgb(236, 238, 240),
			glass = rgb(72, 92, 102),
			cols = 2,
			sashCol = rgb(228, 230, 232),
			sill = rgb(198, 202, 206),
		})
	end
	sashWindow(F, -2.85, 8.95, 1.45, 1.05, {
		frame = rgb(236, 238, 240),
		glass = rgb(72, 90, 100),
		cols = 2,
		sashCol = rgb(228, 230, 232),
		sill = rgb(198, 202, 206),
	})

	-- 2·3층 연보라 가로 배너 '한복대여점 한복, 은'(전화번호·인물 사진 제외) + 번호판 4424
	signBox(F, 0, 7.22, 0.09, 9.8, 1.48, rgb(188, 178, 194), rgb(222, 214, 228), {
		{
			text = "한복대여점",
			color = rgb(82, 70, 88),
			x = 0.28,
			y = 0.52,
			sx = 0.34,
			sy = 0.44,
		},
		{
			text = "한복, 은",
			color = rgb(46, 38, 52),
			x = 0.68,
			y = 0.5,
			sx = 0.48,
			sy = 0.66,
			thick = 0.04,
		},
	}, { trimCol = rgb(214, 186, 202) })
	flushPlate(F, h - 0.25, 0, "4424")

	-- 전면 좌측 상징적 둥근 흰 자립 '한국타이어' 파일런 + 타이어 더미 + 캐노피 투광등 5기 + 상단 조명 3기
	standPylon(F, -4.55, 1.35, 0.62, 2.05, 0.34, rgb(242, 242, 240), rgb(44, 46, 50), {
		{ text = "한\n국\n타\n이\n어", color = rgb(58, 54, 56), sy = 0.88, thick = 0.03 },
	}, true)
	streetProps(F, {
		tires = {
			{ u = -5.15, w = 1.45, stack = 4 },
			{ u = -4.75, w = 1.92, stack = 3 },
			{ u = 5.15, w = 1.15, stack = 2 },
		},
		crates = { { u = 4.65, w = 1.05, col = rgb(186, 44, 48), stack = 1 } },
	})
	wallUtils(F, {
		wOff = 1.15,
		lamps = {
			{ u = -4.2, v = 4.96, col = INK },
			{ u = -2.1, v = 4.96, col = INK },
			{ u = 0, v = 4.96, col = INK },
			{ u = 2.1, v = 4.96, col = INK },
			{ u = 4.2, v = 4.96, col = INK },
		},
	})
	wallUtils(F, {
		wOff = 0.16,
		lamps = {
			{ u = -3.2, v = 8.12, col = INK },
			{ u = 0, v = 8.12, col = INK },
			{ u = 3.2, v = 8.12, col = INK },
		},
	})
	downpipe(F, -h + 0.14, TOP, rgb(32, 34, 38))

	-- 동측 노출면(R, 4422 주차마당 방향!) & 배면(B): 따뜻한 적벽돌 2·3층 + 흰 수평 슬래브 띠 + 연회색 1층 + 알루미늄 창!
	Dress.wall(R, "EastLower1F", -hr, hr, 0, 3.85, 0.08, eastLower)
	Dress.wall(R, "EastBrick23F", -hr, hr, 3.85, TOP, 0.08, redBrick)
	wallJoints(
		R,
		-hr + 0.08,
		hr - 0.08,
		3.9,
		TOP - 0.1,
		0.22,
		0.45,
		rgb(112, 62, 48),
		0.095,
		{ stagger = true }
	)
	Dress.box(R, "EastSlabBand1", 0, 3.85, 0.09, R.width + 0.06, 0.28, 0.12, whiteSlab)
	Dress.box(R, "EastSlabBand2", 0, 7.15, 0.09, R.width + 0.06, 0.26, 0.12, whiteSlab)
	for _, ev in { 5.45, 8.65 } do
		for _, eu in { -2.2, 2.6 } do
			sashWindow(R, eu, ev, 1.8, 1.08, {
				frame = rgb(198, 202, 206),
				glass = rgb(52, 66, 74),
				cols = 2,
				w = 0.08,
				sill = rgb(212, 212, 210),
				stain = true,
			})
		end
	end
	doorDetail(R, 2.8, {
		width = 1.05,
		height = 2.15,
		wOff = 0.09,
		frameCol = rgb(124, 128, 134),
		solidLeaf = true,
		leafCol = rgb(172, 176, 180),
		walkable = false,
		double = false,
		noMat = true,
	})
	acUnit(R, -hr + 0.65, 0.34, 0.08, { ground = true, scale = 0.9 })
	gasMeterPipe(R, 4.4, 7.0, rgb(222, 186, 46), { wOff = 0.09 })
	downpipe(R, hr - 0.2, TOP, rgb(138, 142, 148), { wOff = 0.08 })
	Dress.wall(B, "NorthBrickWall", -h, h, 0, TOP, 0.08, redBrick)
	for _, bv in { 5.45, 8.65 } do
		sashWindow(
			B,
			-2.4,
			bv,
			1.8,
			1.08,
			{ frame = rgb(198, 202, 206), glass = rgb(52, 66, 74), cols = 2, w = 0.08 }
		)
		sashWindow(
			B,
			2.4,
			bv,
			1.8,
			1.08,
			{ frame = rgb(198, 202, 206), glass = rgb(52, 66, 74), cols = 2, w = 0.08 }
		)
	end
	rooftopGear(b, TOP, {
		waterTank = { u = 2.8, d = 8.4, radius = 0.68, h = 1.45 },
		vents = { { u = -2.6, d = 6.5 } },
		guardrail = { height = 0.88, sides = { "back", "right" } },
	})
end

-- 19. 충효로 4422: 단층 십자박공 복합 주택(좌측 68% 짙은 갈색 랩사이딩 측면박공 + 우측 32% 돌출 연회색 전면박공 + 흰 트림).
-- 근거: yofagB7jdquRchcZsR0pzw(21°), 1dfvPtO3BJIMQAF5g7DypQ(25°), a6UhQ9uKIrN5-mua3SJvyg(20°)
ChunghyoRo["충효로 4422"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = faceToward(b, Vector3.new(-0.35, 0, 0.94))
	local L = faceToward(b, Vector3.new(-0.94, 0, -0.35))
	local R = faceToward(b, Vector3.new(0.94, 0, 0.35))
	local B = faceToward(b, Vector3.new(0.35, 0, -0.94))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, EAVE = fw / 2, 3.05
	local splitU = 2.0 -- 좌(-h..+2.0) 짙은 갈색 본채, 우(+2.0..+h) 돌출 연회색 전면박공 별채
	local brownSiding: Dress.Look = { color = rgb(58, 50, 48), family = "metal_panel" }
	local paleGray: Dress.Look = { color = rgb(194, 196, 198), family = "painted_concrete" }
	local roofBrown: Dress.Look = { color = rgb(56, 50, 52), family = "roof_shingle" }
	local roofDark: Dress.Look = { color = rgb(48, 48, 52), family = "roof_metal" }
	local whiteTrim: Dress.Look = { color = rgb(238, 240, 242), material = METAL }
	local plinthLook: Dress.Look = { color = rgb(148, 150, 152), family = "painted_concrete" }

	-- 좌측 68% 짙은 갈색 수평 랩사이딩 본채 + 측면박공(용마루가 충효로와 평행!)
	local leftW = splitU + h
	local leftMid = (-h + splitU) * 0.5
	Dress.mass(F, "LeftBrownWing", -h, splitU, 0, EAVE, 0, fd, brownSiding)
	Dress.box(F, "LeftPlinth", leftMid, 0.16, 0.04, leftW, 0.32, 0.08, plinthLook)
	wallJoints(
		F,
		-h + 0.06,
		splitU - 0.06,
		0.36,
		EAVE - 0.08,
		0.18,
		0,
		rgb(40, 34, 32),
		0.015,
		{ noVert = true }
	)
	-- 측면박공 지붕(좌측만 처마 돌출, 우측은 splitU+0.04 에서 깔끔하게 마감해 RightGrayWing 관통 방지!)
	local mainRise = 1.45
	local halfFd = fd * 0.5 + 0.32
	local sidePitch = math.atan2(mainRise, fd * 0.5)
	local slopeLen =
		math.sqrt((fd * 0.5 + 0.32) ^ 2 + (mainRise * (fd * 0.5 + 0.32) / (fd * 0.5)) ^ 2)
	local leftRoofU0, leftRoofU1 = -h - 0.32, splitU + 0.04
	local leftRoofMid, leftRoofW = (leftRoofU0 + leftRoofU1) * 0.5, leftRoofU1 - leftRoofU0
	for _, sDir in { -1, 1 } do
		local roofMidZ = -fd * 0.5 + sDir * halfFd * 0.5
		local roofMidY = EAVE + mainRise - (halfFd * 0.5) * math.tan(sidePitch) + 0.06
		local rSlab = Dress.box(
			F,
			"SideGableRoof",
			leftRoofMid,
			roofMidY,
			roofMidZ,
			leftRoofW,
			0.12,
			slopeLen,
			roofBrown,
			true
		)
		rSlab.CFrame = F.cf
			* CFrame.new(Vector3.new(leftRoofMid, roofMidY, roofMidZ) * SPM)
			* CFrame.Angles(sDir * sidePitch, 0, 0)
	end
	Dress.gable(L, "WestSideGable", EAVE, fd, mainRise, 0.18, brownSiding)
	local gutU0, gutU1 = -h - 0.28, splitU - 0.02
	Dress.box(
		F,
		"FrontEaveGutter",
		(gutU0 + gutU1) * 0.5,
		EAVE - 0.04,
		0.32,
		gutU1 - gutU0,
		0.1,
		0.12,
		{
			color = rgb(44, 42, 44),
			material = METAL,
		}
	)

	-- 우측 32% 돌출(+0.55m) 연회색 전면박공 별채 + 선명한 흰 레이크·처마 트림
	local rightW = h - splitU
	local rightMid = (splitU + h) * 0.5
	local wingRise = 1.25
	local proj = 0.55
	Dress.mass(F, "RightGrayWing", splitU, h, 0, EAVE, -proj, fd, paleGray)
	Dress.box(F, "RightPlinth", rightMid, 0.16, proj + 0.03, rightW, 0.32, 0.06, plinthLook)
	local wingF: Dress.Face = {
		cf = F.cf * CFrame.new(Vector3.new(rightMid, 0, proj) * SPM),
		width = rightW,
		parent = F.parent,
	}
	local wingB: Dress.Face = {
		cf = B.cf * CFrame.new(Vector3.new(-rightMid, 0, 0) * SPM),
		width = rightW,
		parent = B.parent,
	}
	Dress.gable(wingF, "RightFrontGable", EAVE, rightW, wingRise, 0.18, paleGray)
	Dress.gable(wingB, "RightBackGable", EAVE, rightW, wingRise, 0.18, paleGray)
	Dress.pitched(wingF, rightW, fd + proj, EAVE, wingRise, 0.28, roofDark)
	local wAngle = math.atan2(wingRise, rightW * 0.5)
	local wRakeLen = math.sqrt((rightW * 0.5) ^ 2 + wingRise ^ 2) + 0.32
	local wTrimPieces: { BasePart } = {
		Dress.box(wingF, "WgEave", 0, EAVE - 0.04, 0.08, rightW + 0.2, 0.1, 0.1, whiteTrim),
		Dress.box(
			wingF,
			"WgCorL",
			-rightW * 0.5 + 0.05,
			EAVE * 0.5,
			0.04,
			0.1,
			EAVE,
			0.08,
			whiteTrim
		),
		Dress.box(
			wingF,
			"WgCorR",
			rightW * 0.5 - 0.05,
			EAVE * 0.5,
			0.04,
			0.1,
			EAVE,
			0.08,
			whiteTrim
		),
	}
	for _, rSide in { -1, 1 } do
		local wRake = Dress.box(
			wingF,
			"WgRake",
			rSide * rightW * 0.25,
			EAVE + wingRise * 0.5 + 0.04,
			0.1,
			wRakeLen,
			0.12,
			0.12,
			whiteTrim
		)
		wRake.CFrame = wingF.cf
			* CFrame.new(
				Vector3.new(rSide * rightW * 0.25, EAVE + wingRise * 0.5 + 0.04, 0.1) * SPM
			)
			* CFrame.Angles(0, 0, -rSide * wAngle)
		table.insert(wTrimPieces, wRake)
	end
	safeWeld(wingF, wTrimPieces, "RightWingWhiteTrim", whiteTrim, false, true)

	-- 창문·현관문: 좌측 3분할 흰 창 + 흰 주택 현관문(세로 유리창 포함), 우측 돌출부 4분할 흰 창
	sashWindow(F, -1.95, 1.65, 2.55, 1.35, {
		frame = rgb(238, 240, 242),
		glass = rgb(68, 82, 92),
		cols = 3,
		sashCol = rgb(228, 230, 232),
		sill = rgb(198, 200, 202),
		stain = true,
	})
	doorDetail(F, 0.65, {
		width = 1.15,
		height = 2.15,
		wOff = 0.08,
		frameCol = rgb(164, 166, 170),
		solidLeaf = true,
		leafCol = rgb(236, 238, 240),
		stepH = 0.14,
		stepCol = rgb(168, 170, 172),
		walkable = false,
		double = false,
	})
	Dress.box(F, "DoorGlassInsert", 0.65, 1.32, 0.12, 0.24, 0.95, 0.02, {
		color = rgb(186, 202, 212),
		reflect = 0.15,
	})
	sashWindow(F, rightMid, 1.65, math.min(2.65, rightW - 0.8), 1.35, {
		frame = rgb(238, 240, 242),
		glass = rgb(68, 82, 92),
		cols = 4,
		w = proj,
		sashCol = rgb(228, 230, 232),
		sill = rgb(214, 216, 218),
	})

	-- 번호판 4422(단독/별관, 상업 간판 없음) + 주차 마당 + 좌측 에어컨·파란 상자·우편함·현관등·우수관·측면 창
	Dress.box(F, "HouseForecourt", 0, 0.03, 1.3, fw, 0.06, 2.6, {
		color = rgb(172, 170, 166),
		family = "painted_concrete",
	}, false)
	flushPlate(F, 1.45, 0, "4422")
	acUnit(F, -5.1, 0.4, 0.09, { ground = true, scale = 0.9 })
	streetProps(F, {
		crates = { { u = -3.4, w = 0.42, col = rgb(36, 82, 168), stack = 1 } },
		mailboxes = { { u = 1.42, v = 1.3, w = 0.04, col = rgb(176, 180, 184) } },
	})
	downpipe(F, -h + 0.16, EAVE, rgb(92, 94, 98))
	downpipe(F, splitU - 0.08, EAVE, rgb(92, 94, 98))
	wallUtils(F, {
		lamps = { { u = 0.65, v = 2.45, col = INK } },
		meterBox = { u = -4.2, v = 1.5, su = 0.34, sv = 0.46 },
	})
	sashWindow(L, 0, 1.6, 1.3, 1.0, { frame = WHITE, glass = rgb(68, 82, 92), cols = 2 })
	gasMeterPipe(L, 2.8, 2.8, rgb(222, 186, 46))
	sashWindow(R, 0, 1.6, 1.3, 1.0, { frame = WHITE, glass = rgb(68, 82, 92), cols = 2 })
	sashWindow(B, -2.6, 1.6, 1.65, 1.05, { frame = WHITE, glass = rgb(68, 82, 92), cols = 2 })
	sashWindow(B, 3.2, 1.6, 1.45, 1.05, { frame = WHITE, glass = rgb(68, 82, 92), cols = 2 })
	doorDetail(B, 0, {
		width = 1.05,
		height = 2.1,
		wOff = 0.06,
		frameCol = rgb(138, 140, 144),
		solidLeaf = true,
		leafCol = rgb(214, 216, 218),
		walkable = false,
		double = false,
		noMat = true,
	})
end

-- 20. 충효로 4429: 3층 비대칭 경사지붕 + 코발트블루 북서 코너탑 + 동측 흰 스타코 계단실·셔터 카페 'CAFFÈ LATERRE'(실내 cafe 보존!).
-- facing="north", b.W=14.8 -> [r0, r1]=[-4.6, +7.4] (center +1.4), doorAt=4.2 (|4.2-1.4|=2.8>=2.4).
-- 주의: 1층 lightStone(granite_panel) 에 수동 wallJoints 절대 금지!
-- 근거: DAb-qVTGfw0YqADucF65uw(205°), UCo9jAm0yjo-A_DTCl-x6w(110°), CCUBIUZiw-Np22le2I--7g(290°)
ChunghyoRo["충효로 4429"] = function(model: Model)
	local lightStone: Dress.Look = { color = rgb(168, 166, 162), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(76, 76, 80), family = "granite_panel" }
	local darkRibMetal: Dress.Look = { color = rgb(40, 44, 50), family = "metal_panel" }
	local cobaltTower: Dress.Look = { color = rgb(38, 102, 148), family = "metal_panel" }
	local whiteStucco: Dress.Look = { color = rgb(232, 232, 230), family = "dryvit" }
	local roofDark: Dress.Look = { color = rgb(36, 40, 46), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, 4.2, 3.55, lightStone)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h, hr, hl = b.W / 2, R.width / 2, L.width / 2
	local TOP = 9.95

	-- 2·3층 매스 분리: 전면 좌·중 차콜 금속패널(d=0..5.8) + 북서 코발트블루 코너탑(u=+4.2..+h, d=0..3.55, v=3.55..10.6) + 남서/동측 흰 스타코 윙
	Dress.mass(F, "UpperCharcoal", -h, 4.2, 3.55, TOP, 0, 5.8, darkRibMetal)
	Dress.mass(F, "UpperSouthWhite", -h, h, 3.55, 9.25, 5.8, b.D, whiteStucco)
	Dress.mass(F, "UpperCharcoalR", 4.2, h, 3.55, TOP, 3.55, 5.8, darkRibMetal)
	Dress.mass(F, "CobaltCornerTower", 4.2, h, 3.55, 10.6, 0, 3.55, cobaltTower)
	-- 세로 스탠딩심 줄눈(금속패널 구간에만! 1층 화강석에는 미사용)
	wallJoints(F, -h + 0.08, 4.12, 3.65, TOP - 0.1, 0, 0.48, rgb(26, 30, 34), 0.015)
	wallJoints(F, 4.28, h - 0.08, 8.95, 10.52, 0, 0.32, rgb(26, 78, 118), 0.015)
	wallJoints(R, -hr + 0.08, -0.58, 8.95, 10.52, 0, 0.32, rgb(26, 78, 118), 0.015)
	-- 코발트 코너탑 최상단 미세 표식은 거리뷰 판독 불가 -> 깔끔한 코발트 리브 금속 크라운 유지

	-- 비대칭 경사 3층 지붕 피크(peak at d=4.35m, v=11.45m; 전면 d=0 v=9.95, 후면 d=b.D v=9.25)
	local peakD, peakV = 4.35, 11.45
	local frontRun = peakD
	local frontRise = peakV - TOP
	local frontPitch = math.atan2(frontRise, frontRun)
	local frontLen = math.sqrt(frontRun * frontRun + frontRise * frontRise) + 0.3
	local fRoof = Dress.box(
		F,
		"AsymRoofFront",
		-1.72,
		(TOP + peakV) * 0.5 + 0.06,
		-frontRun * 0.5,
		11.84,
		0.12,
		frontLen,
		roofDark,
		true
	)
	fRoof.CFrame = F.cf
		* CFrame.new(Vector3.new(-1.72, (TOP + peakV) * 0.5 + 0.06, -frontRun * 0.5) * SPM)
		* CFrame.Angles(frontPitch, 0, 0)
	-- 코발트 코너탑 뒤쪽(d = 3.55..4.35, u = +4.2..+h) 지붕 연속 구간
	local tailRun = peakD - 3.55
	local tailMidV = TOP + (3.55 + tailRun * 0.5) / frontRun * frontRise + 0.06
	local fRoofTail = Dress.box(
		F,
		"AsymRoofFrontTail",
		5.8,
		tailMidV,
		-3.55 - tailRun * 0.5,
		3.32,
		0.12,
		tailRun / math.cos(frontPitch) + 0.16,
		roofDark,
		true
	)
	fRoofTail.CFrame = F.cf
		* CFrame.new(Vector3.new(5.8, tailMidV, -3.55 - tailRun * 0.5) * SPM)
		* CFrame.Angles(frontPitch, 0, 0)
	local backRun = b.D - peakD
	local backRise = peakV - 9.25
	local backPitch = math.atan2(backRise, backRun)
	local backLen = math.sqrt(backRun * backRun + backRise * backRise) + 0.3
	local bRoof = Dress.box(
		F,
		"AsymRoofBack",
		-0.07,
		(9.25 + peakV) * 0.5 + 0.06,
		-peakD - backRun * 0.5,
		b.W + 0.38,
		0.12,
		backLen,
		roofDark,
		true
	)
	bRoof.CFrame = F.cf
		* CFrame.new(Vector3.new(-0.07, (9.25 + peakV) * 0.5 + 0.06, -peakD - backRun * 0.5) * SPM)
		* CFrame.Angles(-backPitch, 0, 0)
	-- 서측(R)·동측(L) 비대칭 지붕 박공 채움(하부 매스·코발트탑과 0 Z-fighting 비중첩 분할!)
	local rPeakU = peakD - hr -- +0.30 (d=4.35)
	local rTowBackU = 3.55 - hr -- -0.50 (d=3.55, CobaltCornerTower 뒤)
	local rWhiteSeamU = 5.8 - hr -- +1.75 (d=5.8, UpperCharcoalR / UpperSouthWhite 경계)
	local vAtTowBack = TOP + (3.55 / frontRun) * frontRise -- 11.174
	local vAtWhiteSeam = peakV - ((5.8 - peakD) / backRun) * backRise -- 10.60
	-- R 1) 코발트탑 뒤(-0.50..+0.30): 하부 사각 + 상부 쐐기
	Dress.box(
		R,
		"PeakRectF",
		(rTowBackU + rPeakU) * 0.5,
		(TOP + vAtTowBack) * 0.5,
		-0.1,
		rPeakU - rTowBackU,
		vAtTowBack - TOP,
		0.2,
		darkRibMetal,
		false
	)
	local rWedgeF = Instance.new("WedgePart")
	rWedgeF.Name = "PeakCheekF"
	rWedgeF.Anchored = true
	rWedgeF.CanCollide = false
	rWedgeF.CanTouch = false
	rWedgeF.Size = Vector3.new(0.2, peakV - vAtTowBack, rPeakU - rTowBackU) * SPM
	rWedgeF.CFrame = R.cf
		* CFrame.new(
			Vector3.new((rTowBackU + rPeakU) * 0.5, (vAtTowBack + peakV) * 0.5, -0.1) * SPM
		)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	rWedgeF.Color = darkRibMetal.color
	rWedgeF.Material = METAL
	rWedgeF.Parent = R.parent
	-- R 2) 중앙 차콜 뒤(+0.30..+1.75): UpperCharcoalR(9.95) 위 사각 + 쐐기
	Dress.box(
		R,
		"PeakRectMid",
		(rPeakU + rWhiteSeamU) * 0.5,
		(TOP + vAtWhiteSeam) * 0.5,
		-0.1,
		rWhiteSeamU - rPeakU,
		vAtWhiteSeam - TOP,
		0.2,
		darkRibMetal,
		false
	)
	local rWedgeMid = Instance.new("WedgePart")
	rWedgeMid.Name = "PeakCheekMid"
	rWedgeMid.Anchored = true
	rWedgeMid.CanCollide = false
	rWedgeMid.CanTouch = false
	rWedgeMid.Size = Vector3.new(0.2, peakV - vAtWhiteSeam, rWhiteSeamU - rPeakU) * SPM
	rWedgeMid.CFrame = R.cf
		* CFrame.new(
			Vector3.new((rPeakU + rWhiteSeamU) * 0.5, (vAtWhiteSeam + peakV) * 0.5, -0.1) * SPM
		)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	rWedgeMid.Color = darkRibMetal.color
	rWedgeMid.Material = METAL
	rWedgeMid.Parent = R.parent
	-- R 3) 남서 흰 스타코 윙(+1.75..+hr): UpperSouthWhite(9.25) 위 흰 쐐기
	local rWedgeB = Instance.new("WedgePart")
	rWedgeB.Name = "PeakCheekB"
	rWedgeB.Anchored = true
	rWedgeB.CanCollide = false
	rWedgeB.CanTouch = false
	rWedgeB.Size = Vector3.new(0.2, vAtWhiteSeam - 9.25, hr - rWhiteSeamU) * SPM
	rWedgeB.CFrame = R.cf
		* CFrame.new(Vector3.new((rWhiteSeamU + hr) * 0.5, (9.25 + vAtWhiteSeam) * 0.5, -0.1) * SPM)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	rWedgeB.Color = whiteStucco.color
	rWedgeB.Material = Enum.Material.SmoothPlastic
	rWedgeB.Parent = R.parent
	-- L(동측 흰 스타코 w=0..0.14 면과 완벽 밀착: center w=0.07, sw=0.14!)
	local lPeakU = hl - peakD -- -0.30
	local lSeamU = hl - 5.8 -- -1.75
	local lWedgeB = Instance.new("WedgePart")
	lWedgeB.Name = "EastPeakCheekB"
	lWedgeB.Anchored = true
	lWedgeB.CanCollide = false
	lWedgeB.CanTouch = false
	lWedgeB.Size = Vector3.new(0.14, vAtWhiteSeam - 9.25, lSeamU + hl) * SPM
	lWedgeB.CFrame = L.cf
		* CFrame.new(Vector3.new((-hl + lSeamU) * 0.5, (9.25 + vAtWhiteSeam) * 0.5, 0.07) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	lWedgeB.Color = whiteStucco.color
	lWedgeB.Material = Enum.Material.SmoothPlastic
	lWedgeB.Parent = L.parent
	Dress.box(
		L,
		"EastPeakRectMid",
		(lSeamU + lPeakU) * 0.5,
		(TOP + vAtWhiteSeam) * 0.5,
		0.07,
		lPeakU - lSeamU,
		vAtWhiteSeam - TOP,
		0.14,
		whiteStucco,
		false
	)
	local lWedgeMid = Instance.new("WedgePart")
	lWedgeMid.Name = "EastPeakCheekMid"
	lWedgeMid.Anchored = true
	lWedgeMid.CanCollide = false
	lWedgeMid.CanTouch = false
	lWedgeMid.Size = Vector3.new(0.14, peakV - vAtWhiteSeam, lPeakU - lSeamU) * SPM
	lWedgeMid.CFrame = L.cf
		* CFrame.new(Vector3.new((lSeamU + lPeakU) * 0.5, (vAtWhiteSeam + peakV) * 0.5, 0.07) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	lWedgeMid.Color = whiteStucco.color
	lWedgeMid.Material = Enum.Material.SmoothPlastic
	lWedgeMid.Parent = L.parent
	local lWedgeF = Instance.new("WedgePart")
	lWedgeF.Name = "EastPeakCheekF"
	lWedgeF.Anchored = true
	lWedgeF.CanCollide = false
	lWedgeF.CanTouch = false
	lWedgeF.Size = Vector3.new(0.14, frontRise, hl - lPeakU) * SPM
	lWedgeF.CFrame = L.cf
		* CFrame.new(Vector3.new((lPeakU + hl) * 0.5, TOP + frontRise * 0.5, 0.07) * SPM)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	lWedgeF.Color = whiteStucco.color
	lWedgeF.Material = Enum.Material.SmoothPlastic
	lWedgeF.Parent = L.parent
	-- 남측·코발트탑 파라펫 두겁
	Dress.box(
		F,
		"TowerCap",
		5.8,
		10.65,
		-1.78,
		3.28,
		0.1,
		3.62,
		{ color = rgb(28, 78, 118), material = METAL }
	)

	-- 1층 정면(F) 실내 통과 보존! (door = 4.2 ±1.35m 비움)
	frontShopWall(
		F,
		h,
		3.55,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.3,
		0.12,
		2.75,
		lightStone,
		rgb(28, 30, 34),
		rgb(34, 42, 48)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.52,
		wOff = 0.15,
		frameCol = rgb(32, 30, 30),
		handleCol = rgb(216, 218, 222),
		stepH = 0.08,
		stepCol = rgb(168, 166, 162),
		walkable = true,
		double = true,
	})
	-- 1층 하단 짙은 석재 걸레받이(door ±1.35m 완전 비움, CanCollide=false)
	Dress.box(
		F,
		"BaseCourseFL",
		(-h - 0.35) * 0.5,
		0.12,
		0.15,
		h - 0.35,
		0.24,
		0.04,
		darkBase,
		false
	)
	Dress.box(
		F,
		"BaseCourseFR",
		(door + 1.45 + h) * 0.5,
		0.12,
		0.15,
		h - (door + 1.45),
		0.24,
		0.04,
		darkBase,
		false
	)
	Dress.box(R, "BaseCourseR", 0, 0.12, 0.13, R.width, 0.24, 0.04, darkBase, false)
	-- 1층 좌측 4분할 불투명 흰 하부 패널 4장 + 얇은 회백 스트라이프 고정 처마
	local whitePanelLook: Dress.Look = { color = rgb(228, 228, 226) }
	for pi = 0, 3 do
		local pu = -6.95 + (pi + 0.5) * 1.6
		Dress.box(F, "CafeLeftWhitePanel", pu, 0.8, 0.19, 1.48, 1.1, 0.03, whitePanelLook, false)
	end
	ribbedAwning(F, -3.8, 2.84, 6.5, 0.38, 0.14, rgb(56, 62, 66), rgb(44, 48, 52), {
		stripeCol = rgb(226, 228, 230),
	})
	-- 1층 우측 짙은 포레스트 틸 차양 + 상단 석재 빗물 얼룩(Front1F 0.14 바깥 0.148 배치)
	ribbedAwning(F, 3.5, 2.82, 7.2, 0.68, 0.3, rgb(32, 82, 78), rgb(38, 42, 46))
	sillStain(F, 0, 3.52, b.W - 0.6, rgb(124, 120, 114), 0.148)

	-- 2·3층 정면(F) 창 + 북서 코너 2·3층 통유리 커튼월(glassTone 자동 암화 반영)
	for _, fv in { 5.45, 8.45 } do
		sashWindow(F, -1.55, fv, 10.6, 1.85, {
			frame = INK,
			glass = rgb(68, 122, 164),
			cols = 4,
			sill = rgb(36, 40, 46),
		})
	end
	sashWindow(F, 5.75, 6.3, 2.7, 4.9, {
		frame = rgb(28, 42, 54),
		glass = rgb(72, 148, 212),
		cols = 2,
		rows = 4,
	})

	-- 정면(F) 간판 6종(돌출 검정 박스 없이 석재 위 직접 3D 메탈 채널 글자!)
	local chSignF = Dress.sign(F, 3.4, 3.16, 0.16, 5.8, 0.52, nil, {
		{ text = "CAFFÈ LATERRE", color = rgb(46, 48, 52), sy = 0.78, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(chSignF, 5.8, 0.52, { { text = "CAFFÈ LATERRE", color = rgb(46, 48, 52) } }, 104)
	menuBoard(F, -0.15, 3.16, 0.16, 0.68, 0.48, rgb(72, 74, 78), rgb(232, 232, 230), {
		{ text = "CAFFÈ\nLATERRE", color = rgb(46, 48, 52), sy = 0.78 },
	})
	windowSticker(F, 1.4, 1.48, 0.16, 0.72, 0.72, nil, {
		{ text = "CAFFÈ\nLATERRE", color = WHITE, sy = 0.64 },
	})
	windowSticker(F, 2.75, 1.42, 0.16, 0.92, 0.42, nil, {
		{ text = "카페라떼르\nCAFFÈ LATERRE", color = WHITE, sy = 0.74 },
	})
	windowSticker(F, 6.1, 1.48, 0.16, 0.68, 0.68, nil, {
		{ text = "CAFFÈ\nLATERRE", color = WHITE, sy = 0.64 },
	})
	Dress.plate(F, h - 0.22, "4429")
	-- 정면 맨좌측 아연도금 노출 우수관 + 전기 접속함
	downpipe(F, -h + 0.15, TOP, rgb(168, 172, 178), { diameter = 0.11, wOff = 0.14 })
	wallUtils(F, { wOff = 0.14, meterBox = { u = -h + 0.28, v = 1.25, su = 0.3, sv = 0.42 } })

	-- 서측 코너면(R, 강남9길 8.1m): 선명한 틸그린 차양 + 코발트 코너 커튼월 + 중앙 차콜창 + 우측 흰 스타코 창 + 남서 화단
	glazing(R, -hr + 0.35, hr - 0.55, 0.12, 2.65, 4, rgb(28, 30, 34), rgb(64, 78, 86), true)
	ribbedAwning(R, 0.2, 2.82, 6.8, 0.85, 0.34, rgb(24, 108, 104), rgb(38, 42, 46))
	local chSignR = Dress.sign(R, -0.2, 3.16, 0.14, 5.6, 0.48, nil, {
		{ text = "CAFFÈ LATERRE", color = rgb(46, 48, 52), sy = 0.76, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(chSignR, 5.6, 0.48, { { text = "CAFFÈ LATERRE", color = rgb(46, 48, 52) } }, 104)
	sashWindow(R, -2.25, 6.3, 3.0, 4.9, {
		frame = rgb(28, 42, 54),
		glass = rgb(72, 148, 212),
		cols = 2,
		rows = 4,
	})
	for _, rv in { 5.3, 8.2 } do
		sashWindow(R, 0.65, rv, 1.55, 1.45, { frame = INK, glass = rgb(66, 98, 122), cols = 2 })
	end
	sashWindow(
		R,
		2.9,
		5.2,
		1.25,
		0.95,
		{ frame = INK, glass = rgb(66, 82, 92), cols = 2, sill = rgb(206, 206, 204), stain = true }
	)
	sashWindow(
		R,
		2.9,
		7.9,
		1.25,
		0.95,
		{ frame = INK, glass = rgb(66, 82, 92), cols = 2, sill = rgb(206, 206, 204), stain = true }
	)
	wallUtils(R, {
		wOff = 0.12,
		cctv = { u = -hr + 0.35, v = 3.25, yaw = 25 },
		lamps = {
			{ u = -2.0, v = 2.6, col = INK },
			{ u = 1.6, v = 2.6, col = INK },
		},
	})
	Dress.box(R, "SWShrubBed", 2.6, 0.34, 0.52, 1.8, 0.64, 0.65, {
		color = rgb(88, 72, 48),
		material = Enum.Material.LeafyGrass,
	}, false)

	-- 동측면(L, 강남10길 8.1m): 전면 밝은 흰 스타코 + 수직 코발트블루 계단실 커튼월(스타코 9.25 내부 수납!) + 1층 로비문 + 우측 차고 셔터
	Dress.wall(L, "EastWhiteStuccoB", -hl, -1.75, 0, 9.25, 0.14, whiteStucco)
	Dress.wall(L, "EastWhiteStuccoF", -1.75, hl, 0, TOP, 0.14, whiteStucco)
	sashWindow(L, -1.75, 6.22, 1.85, 5.85, {
		frame = rgb(36, 48, 60),
		glass = rgb(72, 148, 212),
		cols = 2,
		rows = 6,
		w = 0.14,
	})
	doorDetail(L, -1.75, {
		width = 1.35,
		height = 2.35,
		wOff = 0.16,
		frameCol = INK,
		walkable = false,
		double = false,
	})
	Dress.box(
		L,
		"EastLobbyHood",
		-1.75,
		2.65,
		0.46,
		1.95,
		0.14,
		0.72,
		{ color = rgb(44, 48, 54), material = METAL }
	)
	shutterBox(L, 1.95, 2.75, 0.14, 3.4, rgb(104, 108, 114), { closedDrop = 2.55, trackDrop = 2.6 })
	sashWindow(
		L,
		1.95,
		5.4,
		1.45,
		1.0,
		{ frame = INK, glass = rgb(66, 82, 92), cols = 2, w = 0.14, stain = true }
	)
	sashWindow(
		L,
		1.95,
		8.2,
		1.45,
		1.0,
		{ frame = INK, glass = rgb(66, 82, 92), cols = 2, w = 0.14, stain = true }
	)
	downpipe(L, -hl + 0.25, 9.2, rgb(164, 168, 174), { wOff = 0.14 })
	wallUtils(L, { wOff = 0.14, lamps = { { u = 3.5, v = 5.2, col = INK } } })
	-- 남측 배면(B) 흰 스타코 + 창·가스배관
	Dress.wall(B, "SouthBackStucco", -h, h, 0, 9.25, 0.14, whiteStucco)
	for _, bu in { -3.8, 3.8 } do
		sashWindow(
			B,
			bu,
			5.3,
			1.8,
			1.2,
			{ frame = INK, glass = rgb(68, 84, 94), cols = 2, w = 0.14 }
		)
		sashWindow(
			B,
			bu,
			8.1,
			1.8,
			1.2,
			{ frame = INK, glass = rgb(68, 84, 94), cols = 2, w = 0.14 }
		)
	end
	gasMeterPipe(B, -6.2, 8.6, rgb(222, 186, 46), { wOff = 0.14 })
end

-- 21. 충효로 4425: 3층 노출콘크리트+짙은 초콜릿 갈색(v=5.45 분할선!) + 2층 비대칭 5창(노란 돌출틀 2개) + 3층 클레어스토리 3개 + 필로티.
-- 주의: concrete(granite_panel) 에 수동 wallJoints 절대 금지! (갈색 금속패널 상부에만 적용)
-- 근거: 7teMeLb6heMJc4dmc6e6eg(200°), XkJKeQyR-I7Y90ofZ2G_Cw(200°), PAIRS/4425 & 4423
ChunghyoRo["충효로 4425"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0.35, 0, -0.94))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local concrete: Dress.Look = { color = rgb(162, 162, 160), family = "granite_panel" }
	local darkBrown: Dress.Look = { color = rgb(54, 38, 36), family = "metal_panel" }
	local yellowBox: Dress.Look = { color = rgb(218, 176, 32), material = METAL }
	local splitV = 5.45 -- 핵심 실측 분할선: 2층 5개 창문 중간을 가로질러 상단 절반이 갈색 패널 안에 걸침!

	-- 1층 좌측(-6.4..-1.1) 필로티 개방 주차(기둥 2개 w=-0.28 전면 밀착 + 천장 LED + 경사 진입로) + 우측(-1.1..+6.4) 로비
	Dress.mass(F, "PilotiBackCore", -h, -1.1, 0, 3.45, 5.2, b.D, concrete)
	Dress.box(F, "PilotiColL", -5.95, 1.725, -0.28, 0.56, 3.45, 0.56, concrete, true)
	Dress.box(F, "PilotiColR", -1.35, 1.725, -0.28, 0.56, 3.45, 0.56, concrete, true)
	Dress.box(F, "PilotiApron", -3.75, 0.04, 1.1, 5.3, 0.08, 2.2, {
		color = rgb(146, 148, 150),
		family = "painted_concrete",
	}, false)
	local pilotiLeds: { BasePart } = {
		Dress.box(
			F,
			"PlLed1",
			-4.6,
			3.4,
			-2.4,
			1.1,
			0.04,
			0.45,
			{ color = rgb(248, 242, 224), material = Enum.Material.Neon }
		),
		Dress.box(
			F,
			"PlLed2",
			-2.6,
			3.4,
			-2.4,
			1.1,
			0.04,
			0.45,
			{ color = rgb(248, 242, 224), material = Enum.Material.Neon }
		),
	}
	safeWeld(
		F,
		pilotiLeds,
		"PilotiCeilingLEDs",
		{ color = rgb(248, 242, 224), material = Enum.Material.Neon },
		false,
		false
	)
	doorDetail(F, -4.2, {
		width = 1.05,
		height = 2.15,
		wOff = -5.18,
		frameCol = rgb(62, 64, 68),
		solidLeaf = true,
		leafCol = rgb(124, 128, 132),
		walkable = false,
		double = false,
		noMat = true,
	})
	Dress.mass(F, "RightLobby1F", -1.1, h, 0, 3.45, 0, b.D, concrete)
	doorDetail(F, -0.1, {
		width = 1.8,
		height = 2.42,
		wOff = 0.04,
		frameCol = rgb(52, 44, 40),
		handleCol = rgb(212, 214, 218),
		stepH = 0.08,
		walkable = false,
		double = true,
	})
	sashWindow(F, 3.35, 1.45, 4.6, 1.95, {
		frame = rgb(52, 44, 40),
		glass = rgb(66, 78, 88),
		cols = 3,
		frostCol = rgb(228, 230, 232),
		frostFrac = 0.28,
		sill = rgb(146, 146, 144),
	})

	-- 2층 하부 노출콘크리트(3.45..5.45) + 2층 상부·3층 짙은 초콜릿 갈색 금속패널(5.45..10.2)
	Dress.mass(F, "Concrete2FLow", -h, h, 3.45, splitV, 0, b.D, concrete)
	Dress.mass(F, "Brown23FTop", -h, h, splitV, TOP, 0, b.D, darkBrown)
	Dress.parapet(b, TOP, 0.42, darkBrown, rgb(42, 32, 30))
	wallJoints(F, -h + 0.08, h - 0.08, splitV + 0.06, TOP - 0.08, 0, 0.65, rgb(38, 26, 24), 0.015)

	-- 2층 실측 5개 비대칭 창(전부 v=5.45 분할선을 가로질러 배치!)
	local function addYellowFrame(
		centerU: number,
		centerV: number,
		outerW: number,
		outerH: number,
		innerCols: number
	)
		local th = 0.22
		local yfPieces: { BasePart } = {
			Dress.box(
				F,
				"YfT",
				centerU,
				centerV + outerH * 0.5 - th * 0.5,
				0.12,
				outerW,
				th,
				0.24,
				yellowBox
			),
			Dress.box(
				F,
				"YfB",
				centerU,
				centerV - outerH * 0.5 + th * 0.5,
				0.12,
				outerW,
				th,
				0.24,
				yellowBox
			),
			Dress.box(
				F,
				"YfL",
				centerU - outerW * 0.5 + th * 0.5,
				centerV,
				0.12,
				th,
				outerH - th * 2,
				0.24,
				yellowBox
			),
			Dress.box(
				F,
				"YfR",
				centerU + outerW * 0.5 - th * 0.5,
				centerV,
				0.12,
				th,
				outerH - th * 2,
				0.24,
				yellowBox
			),
		}
		safeWeld(F, yfPieces, "YellowBoxFrame", yellowBox, false, true)
		sashWindow(F, centerU, centerV, outerW - th * 2 - 0.04, outerH - th * 2 - 0.04, {
			frame = INK,
			glass = rgb(78, 128, 178),
			cols = innerCols,
			w = 0.04,
		})
	end
	addYellowFrame(-4.5, 5.55, 2.65, 1.42, 2)
	sashWindow(
		F,
		-2.15,
		5.62,
		0.68,
		1.3,
		{ frame = rgb(32, 34, 38), glass = rgb(78, 128, 178), cols = 1 }
	)
	sashWindow(F, -0.25, 5.25, 1.88, 1.98, {
		frame = rgb(32, 34, 38),
		glass = rgb(78, 128, 178),
		cols = 2,
		rows = 2,
		sill = rgb(146, 146, 144),
	})
	sashWindow(
		F,
		1.55,
		5.62,
		0.68,
		1.3,
		{ frame = rgb(32, 34, 38), glass = rgb(78, 128, 178), cols = 1 }
	)
	addYellowFrame(4.15, 5.55, 3.7, 1.42, 3)

	-- 3층 저고도 클레어스토리 가로 띠창 3개(v = 8.95, 높이 0.62m)
	sashWindow(F, -4.5, 8.95, 2.2, 0.62, { frame = INK, glass = rgb(78, 128, 178), cols = 2 })
	sashWindow(F, -0.25, 8.95, 1.4, 0.62, { frame = INK, glass = rgb(78, 128, 178), cols = 1 })
	sashWindow(F, 4.15, 8.95, 3.2, 0.62, { frame = INK, glass = rgb(78, 128, 178), cols = 3 })

	-- 번호판 4425(기둥 전면 w=0 밀착, 보안 스티커 제외) + 우편함(w=0.04) + 필로티 CCTV/내벽 계량기함
	flushPlate(F, -1.35, 0, "4425")
	streetProps(F, {
		mailboxes = { { u = -0.95, v = 1.45, w = 0.04, col = rgb(44, 46, 50) } },
	})
	wallUtils(F, {
		wOff = 0,
		cctv = { u = -1.4, v = 3.52, yaw = 18 },
	})
	wallUtils(F, {
		wOff = -5.2,
		meterBox = { u = -2.2, v = 1.55, col = rgb(186, 188, 190) },
	})

	-- 동측(L, 4423 사이 녹색 철망 울타리!)·서측(R)·배면(B) 창·실외기·가스배관·우수관·옥상 설비
	Dress.box(
		L,
		"EastCurb",
		1.5,
		0.14,
		0.35,
		6.2,
		0.28,
		0.22,
		{ color = rgb(146, 148, 150), family = "painted_concrete" },
		false
	)
	weldRail(L, 1.5, 0.28, 6.2, 1.15, rgb(56, 134, 64), 0.35, "EastGapFence")
	for _, sideF in { L, R } do
		sashWindow(
			sideF,
			-1.8,
			5.55,
			1.6,
			1.05,
			{ frame = INK, glass = rgb(68, 92, 114), cols = 2 }
		)
		sashWindow(sideF, 2.0, 8.85, 1.6, 0.72, { frame = INK, glass = rgb(68, 92, 114), cols = 2 })
	end
	downpipe(L, -4.4, TOP, rgb(124, 128, 134))
	downpipe(R, 4.4, TOP, rgb(124, 128, 134))
	for _, bv in { 5.45, 8.65 } do
		sashWindow(B, -2.8, bv, 2.4, 1.15, { frame = INK, glass = rgb(68, 92, 114), cols = 2 })
		sashWindow(B, 2.8, bv, 2.4, 1.15, { frame = INK, glass = rgb(68, 92, 114), cols = 2 })
	end
	acUnit(B, -4.4, 4.2, 0, { scale = 0.9 })
	acUnit(B, -4.4, 7.4, 0, { scale = 0.9 })
	gasMeterPipe(B, 5.4, TOP - 0.8, rgb(222, 186, 46))
	rooftopGear(b, TOP, {
		penthouse = { u = -0.25, d = b.D * 0.68, su = 2.8, sd = 3.2, h = 2.1, look = darkBrown },
		vents = { { u = 3.2, d = b.D * 0.55 }, { u = -3.8, d = b.D * 0.6 } },
	})
end

-- 22. 충효로 4423: 2층 4구역 비대칭 노출콘크리트 카페(좌 셔터+LPG통 2기 / 돌출 계단실 포티코+옥상 실외기+파란 계단유리 / 3단 계단 후퇴 CAFE 입구 / 2분할 쇼윈도+창턱 화분 2개).
-- 주의: concrete(granite_panel) 에 수동 wallJoints 절대 금지!
-- 근거: XkJKeQyR-I7Y90ofZ2G_Cw(200°), yofagB7jdquRchcZsR0pzw(200°), PAIRS/4423 & 4421
ChunghyoRo["충효로 4423"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0.37, 0, -0.93))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local concrete: Dress.Look = { color = rgb(164, 162, 160), family = "granite_panel" }
	local darkPlinth: Dress.Look = { color = rgb(76, 76, 80), family = "granite_panel" }
	local recessWall: Dress.Look = { color = rgb(146, 146, 144), family = "painted_concrete" }
	local stepLook: Dress.Look = { color = rgb(112, 114, 118), family = "painted_concrete" }
	local bronzeFrame = rgb(48, 44, 42)

	-- 1구역: 맨좌측 단차 낮은 1층 창고 베이(u = -h..-4.75, v = 0..3.15)
	Dress.mass(F, "LeftServiceBay", -h, -4.75, 0, 3.15, 0, b.D, concrete)
	Dress.box(
		F,
		"LeftBayCoping",
		(-h - 4.75) * 0.5,
		3.2,
		-b.D * 0.5,
		h - 4.75 + 0.1,
		0.1,
		b.D + 0.1,
		{
			color = rgb(122, 124, 128),
			material = METAL,
		}
	)
	shutterBox(
		F,
		-5.65,
		2.52,
		0.04,
		1.65,
		rgb(184, 188, 192),
		{ closedDrop = 2.35, trackDrop = 2.38 }
	)
	lpgTankPair(F, -6.22, 0.42)

	-- 2~4구역 주 2층 본체(u = -4.75..+h): 중앙 CAFE 입구(u = -2.15..+1.35, v = 0..2.95) 만 d=0.95 후퇴!
	Dress.mass(F, "StairBase1F", -4.75, -2.15, 0, 2.95, 0, b.D, concrete)
	Dress.mass(F, "CafeRecessBack", -2.15, 1.35, 0, 2.95, 0.95, b.D, recessWall)
	Dress.mass(F, "RightShowroom1F", 1.35, h, 0, 2.95, 0, b.D, concrete)
	Dress.box(
		F,
		"ShowroomPlinth",
		(1.35 + h) * 0.5,
		0.14,
		0.04,
		h - 1.35,
		0.28,
		0.08,
		darkPlinth,
		false
	)
	Dress.mass(F, "Main2FBody", -4.75, h, 2.95, TOP, 0, b.D, concrete)
	-- 주 2층 파라펫(u = -4.75..+h 구간)
	local mainW, mainMid = h + 4.75, (-4.75 + h) * 0.5
	local copLook: Dress.Look = { color = rgb(122, 124, 128), material = METAL }
	Dress.box(F, "MainParapetF", mainMid, TOP + 0.22, -0.1, mainW, 0.44, 0.2, concrete, true)
	Dress.box(F, "MainCopingF", mainMid, TOP + 0.48, -0.1, mainW + 0.08, 0.08, 0.3, copLook)
	Dress.box(F, "MainParapetB", mainMid, TOP + 0.22, -b.D + 0.1, mainW, 0.44, 0.2, concrete, true)
	Dress.box(F, "MainCopingB", mainMid, TOP + 0.48, -b.D + 0.1, mainW + 0.08, 0.08, 0.3, copLook)
	Dress.box(F, "MainParapetL", -4.65, TOP + 0.22, -b.D * 0.5, 0.2, 0.44, b.D, concrete, true)
	Dress.box(F, "MainParapetR", h - 0.1, TOP + 0.22, -b.D * 0.5, 0.2, 0.44, b.D, concrete, true)

	-- 2구역: 돌출 콘크리트 계단실 포티코(w = 0..+0.68, v = 0..3.35) + 스테인리스 난간 + 포티코 옥상 에어컨 + 2층 수직 코발트블루 계단실 창
	Dress.box(F, "PorticoPierL", -4.55, 1.38, 0.34, 0.4, 2.75, 0.68, concrete, true)
	Dress.box(F, "PorticoPierR", -2.35, 1.38, 0.34, 0.4, 2.75, 0.68, concrete, true)
	Dress.box(F, "PorticoSlab", -3.45, 3.05, 0.34, 2.6, 0.6, 0.72, concrete, true)
	Dress.box(F, "PorticoSteps", -3.45, 0.14, 0.32, 1.9, 0.28, 0.58, stepLook, false)
	doorDetail(F, -3.45, {
		width = 1.65,
		height = 2.45,
		wOff = 0.06,
		frameCol = bronzeFrame,
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	-- 포티코 옥상 스테인리스 안전난간 + 흰 에어컨 실외기!
	weldRail(F, -3.45, 3.35, 2.52, 0.72, rgb(168, 172, 178), 0.62, "PorticoRail")
	acUnit(F, -3.55, 3.71, 0.06, { ground = true, scale = 0.95 })
	sashWindow(F, -3.45, 5.4, 2.15, 3.95, {
		frame = rgb(34, 40, 48),
		glass = rgb(68, 134, 206),
		cols = 2,
		rows = 3,
	})

	-- 3구역: 3단 넓직한 계단 + 0.95m 후퇴 CAFE 입구 + 천장 매립등 + 작은 나무 벤치·보라 꽃화분
	for stepIdx = 0, 2 do
		local stH = 0.16 * (stepIdx + 1)
		local stZ = 0.15 - stepIdx * 0.35
		Dress.box(F, "CafeStep", -0.42, stH * 0.5, stZ, 3.35, stH, 0.38, stepLook, false)
	end
	-- 후퇴 유리를 w=-0.92 에 배치하기 위한 전용 Face(u1=0.46: CafeBoardBackPier +0.48 앞 비움)
	local recessF: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -0.92 * SPM),
		width = 3.5,
		parent = F.parent,
	}
	glazing(recessF, -2.05, 0.46, 0.48, 2.72, 3, bronzeFrame, rgb(64, 72, 78), true)
	doorDetail(recessF, -0.45, {
		width = 1.55,
		height = 2.24,
		wOff = 0.18,
		frameCol = bronzeFrame,
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	Dress.box(F, "CafeSoffitLed", -0.45, 2.92, -0.46, 0.32, 0.04, 0.32, {
		color = rgb(255, 232, 184),
		material = Enum.Material.Neon,
	})
	-- 계단 좌측 작은 목재 벤치 + 보라색 꽃 화분
	Dress.box(F, "StepBench", -1.78, 0.58, -0.35, 0.58, 0.32, 0.32, {
		color = rgb(162, 128, 94),
		material = Enum.Material.WoodPlanks,
	}, false)
	Dress.box(
		F,
		"StepFlowerPot",
		-1.85,
		0.28,
		0.08,
		0.24,
		0.24,
		0.24,
		{ color = rgb(138, 128, 146) },
		false
	)
	Dress.box(F, "StepFlower", -1.85, 0.52, 0.08, 0.34, 0.32, 0.34, {
		color = rgb(118, 62, 142),
		material = Enum.Material.LeafyGrass,
	}, false)

	-- 4구역: 우측 2분할 카페 쇼윈도(하단 반투명 어두운 시트지 + 내부 따뜻한 펜던트등 힌트 + 콘크리트 창턱 위 소형 화분 2개!)
	sashWindow(F, 4.0, 1.62, 4.25, 1.92, {
		frame = bronzeFrame,
		glass = rgb(66, 72, 76),
		cols = 2,
		frostCol = rgb(62, 66, 70),
		frostFrac = 0.42,
		sill = rgb(164, 164, 162),
	})
	local pendBulbs: { BasePart } = {}
	for _, pu in { 2.7, 4.0, 5.3 } do
		table.insert(
			pendBulbs,
			Dress.box(F, "CafePend", pu, 2.28, 0.092, 0.14, 0.16, 0.02, {
				color = rgb(255, 216, 144),
				material = Enum.Material.Neon,
			})
		)
	end
	safeWeld(
		F,
		pendBulbs,
		"CafeWindowPendants",
		{ color = rgb(255, 216, 144), material = Enum.Material.Neon },
		false,
		false
	)
	-- 창턱 위 작은 화분 2개(sill top 0.595 위 밀착 안착!)
	for _, potSpec in
		{ { u = 2.15, col = rgb(236, 236, 234) }, { u = 2.48, col = rgb(146, 134, 162) } }
	do
		Dress.box(
			F,
			"SillPot",
			potSpec.u,
			0.675,
			0.14,
			0.16,
			0.16,
			0.16,
			{ color = potSpec.col },
			false
		)
		Dress.box(F, "SillPlant", potSpec.u, 0.835, 0.14, 0.22, 0.22, 0.22, {
			color = rgb(72, 114, 58),
			material = Enum.Material.LeafyGrass,
		}, false)
	end

	-- 2층 비대칭 흰 프레임 창 3개(3분할 + 2분할 + 1분할 정사각)
	sashWindow(F, -0.65, 5.45, 2.65, 1.15, {
		frame = rgb(238, 240, 242),
		glass = rgb(70, 90, 100),
		cols = 3,
		sashCol = rgb(228, 230, 232),
		sill = rgb(162, 162, 160),
		stain = true,
	})
	sashWindow(F, 2.85, 5.45, 1.75, 1.15, {
		frame = rgb(238, 240, 242),
		glass = rgb(70, 90, 100),
		cols = 2,
		sashCol = rgb(228, 230, 232),
		sill = rgb(162, 162, 160),
		stain = true,
	})
	sashWindow(F, 5.35, 5.45, 0.95, 0.95, {
		frame = rgb(238, 240, 242),
		glass = rgb(70, 90, 100),
		cols = 1,
		sill = rgb(162, 162, 160),
		stain = true,
	})

	-- 간판 6종(필기체 소제목 판독 불가 -> 'CAFE' 깔끔 표기, 보안 스티커 제외)
	-- 1. 인방 하부 매달린 검정 금속 CAFE 간판 + 본체(Main2FBody) 고정 수평 브래킷
	local hangPieces: { BasePart } = {
		Dress.box(F, "HrVL", 0.86, 2.98, 0.24, 0.03, 0.28, 0.03, { color = INK, material = METAL }),
		Dress.box(F, "HrVR", 1.38, 2.98, 0.24, 0.03, 0.28, 0.03, { color = INK, material = METAL }),
		Dress.box(F, "HrHL", 0.86, 3.1, 0.13, 0.04, 0.04, 0.26, { color = INK, material = METAL }),
		Dress.box(F, "HrHR", 1.38, 3.1, 0.13, 0.04, 0.04, 0.26, { color = INK, material = METAL }),
	}
	safeWeld(F, hangPieces, "HangSignBrackets", { color = INK, material = METAL }, false, false)
	signBox(F, 1.12, 2.48, 0.24, 0.72, 0.88, rgb(22, 24, 28), rgb(28, 30, 34), {
		{ text = "CAFE", color = WHITE, sy = 0.58, thick = 0.02 },
	}, { depth = 0.08, trim = 0.03, canvasH = 104 })
	-- 2. 후퇴 입구 우측 내벽 받침 기둥 + 금색 테두리 세로 검정 CAFE 보드(벽면 밀착)
	Dress.box(F, "CafeBoardBackPier", 0.96, 1.72, -0.61, 0.96, 2.48, 0.7, recessWall, true)
	signBox(F, 0.96, 1.52, -0.22, 0.92, 1.88, rgb(214, 182, 92), rgb(24, 26, 30), {
		{ text = "CAFE", color = rgb(230, 200, 120), sy = 0.32, thick = 0.02 },
	}, { depth = 0.08, trim = 0.04, canvasH = 128 })
	-- 3~4. 출입문 좌·우 유리 CAFE 시트지
	windowSticker(recessF, -0.85, 1.58, 0.22, 0.62, 0.34, nil, {
		{ text = "CAFE", color = WHITE, sy = 0.68 },
	}, { solidGlass = true })
	windowSticker(recessF, -0.05, 1.58, 0.22, 0.62, 0.34, nil, {
		{ text = "CAFE", color = WHITE, sy = 0.68 },
	}, { solidGlass = true })
	-- 5. 번호판 4423(벽면 밀착) + 6. 계단실 포티코 슬래브 정면 브러시드 메탈 무지 명판
	flushPlate(F, 1.48, 0, "4423")
	Dress.box(F, "LobbyMetalPlaque", -3.45, 3.05, 0.71, 1.55, 0.24, 0.04, {
		color = rgb(186, 188, 192),
		material = METAL,
	})

	-- 측면 창·우수관·옥상 설비
	downpipe(F, h - 0.15, TOP, rgb(124, 128, 134))
	downpipe(B, -h + 0.35, TOP, rgb(124, 128, 134))
	for _, sideF in { L, R } do
		sashWindow(
			sideF,
			-2.5,
			5.45,
			1.65,
			1.05,
			{ frame = WHITE, glass = rgb(70, 90, 100), cols = 2 }
		)
		sashWindow(
			sideF,
			2.5,
			5.45,
			1.65,
			1.05,
			{ frame = WHITE, glass = rgb(70, 90, 100), cols = 2 }
		)
	end
	for _, bu in { -2.6, 2.6 } do
		sashWindow(B, bu, 5.45, 1.85, 1.1, { frame = WHITE, glass = rgb(70, 90, 100), cols = 2 })
	end
	acUnit(B, 4.4, 4.2, 0, { scale = 0.9 })
	gasMeterPipe(B, -5.2, TOP - 0.6, rgb(222, 186, 46))
	rooftopGear(b, TOP, {
		penthouse = { u = -3.45, d = b.D * 0.62, su = 2.6, sd = 3.2, h = 2.0, look = concrete },
		waterTank = { u = 2.8, d = b.D * 0.68, radius = 0.65, h = 1.4 },
		vents = { { u = 2.5, d = b.D * 0.45 } },
	})
end

-- 23. 충효로 4421: 3층 연회색 화강석 상가 '한림조경개발(주) / 지구환경건설(주)' + 북측/서측 실내 통과 보존!
-- 주의: granite_panel 에 수동 wallJoints 절대 금지! 가짜 EastShutter 제거 -> 코발트블루 수평 보안그릴 유리창 + 동측 코너면 구현!
-- 근거: yofagB7jdquRchcZsR0pzw(200°), 1dfvPtO3BJIMQAF5g7DypQ(205°), a6UhQ9uKIrN5-mua3SJvyg(205°), m-5Yhbank0vHRaawUSYvIA(290°)
ChunghyoRo["충효로 4421"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(166, 164, 160), family = "granite_panel" }
	local silverFrame = rgb(174, 178, 184)
	local bronzeFrame = rgb(44, 48, 52)
	local greenGlass = rgb(54, 118, 96)
	local tealGlass = rgb(84, 132, 144)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop then safeOpen(model, {}) else safeOpen(model, { everything = true })
	if not b then
		return
	end
	local N = faceToward(b, Vector3.new(0.37, 0, -0.93))
	local S = faceToward(b, Vector3.new(-0.37, 0, 0.93))
	local E = faceToward(b, Vector3.new(0.93, 0, 0.37))
	local W = faceToward(b, Vector3.new(-0.93, 0, -0.37))
	local hn, he, TOP = N.width / 2, E.width / 2, 10.4
	local towerU0 = hn - 3.6 -- +4.3 (우측 에메랄드-틸 계단실 커튼월 탑)
	local doorN = 0.8
	local doorW = math.clamp(b.doorU or 0, -b.W / 2 + 1.1, b.W / 2 - 1.1)

	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		for _, child in model:GetChildren() do
			if not child:IsA("BasePart") then
				continue
			end
			if string.find(child.Name, "^ShellSide") or string.find(child.Name, "^ShopLining") then
				local rel = N.cf:PointToObjectSpace(child.Position) / SPM
				if rel.Z > -0.65 then
					child:Destroy()
				end
			end
		end
		-- 동측 FillerB(깊이 12m 바깥 3.8m 구간 = N 의 -7.9..-4.1)만 메움
		if b.D > 12.05 then
			Dress.mass(b.front, "FillerB", -b.W / 2, b.W / 2, 0, 3.45, 12.0, b.D, stone)
		end
		clearDoorAisle(model, N, doorN)
		Dress.wall(N, "NorthFront1F", -hn, hn, 0, 3.45, 0.14, stone, {
			{ u0 = -3.8, u1 = doorN - 0.95, v0 = 0.14, v1 = 2.52 },
			{ u0 = doorN - 0.95, u1 = doorN + 0.95, v0 = 0.02, v1 = 2.52 },
			{ u0 = doorN + 0.95, u1 = towerU0 - 0.35, v0 = 0.14, v1 = 2.52 },
		})
		addFrontColliders(N, -hn, hn, doorN, 2.52, stone)
		-- 중앙 1층 밝은 실버 알루미늄 프레임 투명 유리창(통과 가능 doorN 보존!)
		glazing(N, -3.8, doorN - 0.95, 0.14, 2.52, 2, silverFrame, rgb(48, 62, 68), false)
		glazing(N, doorN + 0.95, towerU0 - 0.35, 0.14, 2.52, 2, silverFrame, rgb(48, 62, 68), false)
		-- 서쪽(b.front) 원래 문 자리도 막지 않도록 개구부 유지
		clearDoorAisle(model, b.front, doorW)
		Dress.wall(b.front, "WestSide1F", -b.W / 2, b.W / 2, 0, 3.45, 0.14, stone, {
			{ u0 = doorW - 0.95, u1 = doorW + 0.95, v0 = 0.02, v1 = 2.48 },
		})
		addFrontColliders(b.front, -b.W / 2, b.W / 2, doorW, 2.52, stone)
		Dress.wall(S, "South1F", -S.width / 2, S.width / 2, 0, 3.45, 0.12, stone)
		Dress.wall(E, "East1F", -E.width / 2, E.width / 2, 0, 3.45, 0.12, stone)
	else
		Dress.mass(N, "Ground1F", -hn, hn, 0, 3.45, 0, W.width, stone)
		glazing(N, -3.8, towerU0 - 0.35, 0.14, 2.52, 4, silverFrame, rgb(48, 62, 68), true)
	end

	Dress.mass(N, "UpperBody", -hn, hn, 3.45, TOP, 0, W.width, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(106, 110, 116))

	-- 중앙 1층 통과 출입문 디테일(CanCollide=false, 밝은 실버 프레임) + 포레스트 그린 수평 반투명 시트 띠(v=1.08..1.34)
	doorDetail(N, doorN, {
		width = 1.85,
		height = 2.48,
		wOff = 0.15,
		frameCol = silverFrame,
		handleCol = rgb(224, 228, 232),
		stepH = 0.1,
		stepCol = rgb(164, 166, 164),
		walkable = true,
		double = true,
	})
	windowSticker(N, -1.98, 1.21, 0.16, 3.55, 0.28, rgb(42, 108, 72), {
		{ text = "한림조경개발(주)", color = WHITE, sy = 0.68 },
	})
	Dress.box(
		N,
		"GreenFrostStripeR",
		2.85,
		1.21,
		0.16,
		2.1,
		0.28,
		0.02,
		{ color = rgb(42, 108, 72) },
		false
	)

	-- 좌측 1층(N u = -7.35..-4.05): 가짜 셔터 제거 -> 실제 3분할 유리창 + 코발트블루 수평 보안그릴!
	sashWindow(N, -5.7, 1.44, 3.3, 2.15, {
		frame = bronzeFrame,
		glass = rgb(64, 78, 90),
		cols = 3,
		w = 0.14,
		grilleCol = rgb(38, 72, 148),
		grilleRows = 6,
		sill = rgb(156, 158, 156),
	})
	-- 좌측 하단 회양목 화단 2기(doorN=0.8 과 3.3m 이상 이격, CanCollide=false, LeafyGrass 실제 메시)
	Dress.box(
		N,
		"HedgeCurbL",
		-5.7,
		0.12,
		0.52,
		2.95,
		0.24,
		0.68,
		{ color = rgb(146, 148, 146), family = "granite_panel" },
		false
	)
	Dress.box(N, "BoxwoodHedgeL", -5.7, 0.48, 0.52, 2.8, 0.52, 0.58, {
		color = rgb(56, 88, 36),
		material = Enum.Material.LeafyGrass,
	}, false)
	Dress.box(
		N,
		"HedgeCurbC",
		-3.15,
		0.12,
		0.52,
		1.38,
		0.24,
		0.68,
		{ color = rgb(146, 148, 146), family = "granite_panel" },
		false
	)
	Dress.box(N, "BoxwoodHedgeC", -3.15, 0.48, 0.52, 1.25, 0.52, 0.58, {
		color = rgb(56, 88, 36),
		material = Enum.Material.LeafyGrass,
	}, false)

	-- 우측 1층 계단실 로비 입구 + 상단 트랜섬 나란한 검정 현판 2기('한림조경개발(주)' + '지구환경건설(주)') + 4421 번호판
	glazing(N, towerU0 + 0.15, hn - 0.35, 0.12, 2.82, 2, bronzeFrame, rgb(64, 80, 90), true)
	doorDetail(N, 5.9, {
		width = 2.05,
		height = 2.22,
		wOff = 0.18,
		frameCol = bronzeFrame,
		stepH = 0.1,
		walkable = false,
		double = true,
	})
	Dress.box(N, "LobbyVestibuleLed", 5.9, 2.74, 0.24, 0.45, 0.04, 0.18, {
		color = rgb(255, 236, 198),
		material = Enum.Material.Neon,
	})
	signBox(N, 5.15, 2.58, 0.22, 1.45, 0.38, INK, rgb(28, 30, 34), {
		{ text = "한림조경개발(주)", color = WHITE, sy = 0.66 },
	}, { depth = 0.1, trim = 0.03 })
	signBox(N, 6.68, 2.58, 0.22, 1.45, 0.38, INK, rgb(28, 30, 34), {
		{ text = "지구환경건설(주)", color = WHITE, sy = 0.66 },
	}, { depth = 0.1, trim = 0.03 })
	menuBoard(N, -3.92, 1.55, 0.16, 0.2, 0.65, rgb(124, 122, 118), rgb(186, 184, 178), {
		{ text = "한\n림", color = rgb(44, 46, 48), sy = 0.78 },
	})
	Dress.plate(N, towerU0 - 0.28, "4421")

	-- 2층 좌측 '지구환경건설' & 중앙 '한림조경개발(주)': 두꺼운 돌출 박스 없이 짙은 녹색 유리 바깥 직접 흰 시트지 글자(전화·팩스 제외!)
	sashWindow(N, -5.7, 5.55, 3.3, 1.8, {
		frame = bronzeFrame,
		glass = greenGlass,
		cols = 3,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	windowSticker(N, -5.7, 5.58, 0.16, 3.1, 1.25, nil, {
		{ text = "지구환경건설", color = WHITE, y = 0.28, sy = 0.44, thick = 0.02 },
		{
			text = "가축분뇨처리시설 설계시공\n수질관리관",
			color = rgb(228, 240, 236),
			y = 0.74,
			sy = 0.4,
		},
	})
	sashWindow(N, -0.1, 5.55, 7.2, 1.8, {
		frame = bronzeFrame,
		glass = greenGlass,
		cols = 4,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	windowSticker(N, -0.1, 5.6, 0.16, 5.8, 1.25, nil, {
		{ text = "한림조경개발(주)", color = WHITE, y = 0.34, sy = 0.55, thick = 0.03 },
		{
			text = "조경식재공사업 · 조경시설물설치공사업",
			color = rgb(228, 240, 236),
			y = 0.76,
			sy = 0.26,
		},
	})

	-- 3층 청록 반사유리 창 + 우측 2·3층 깊은 에메랄드-틸 수직 계단실 커튼월
	sashWindow(N, -5.7, 8.75, 3.3, 1.65, {
		frame = bronzeFrame,
		glass = tealGlass,
		cols = 3,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	sashWindow(N, -0.1, 8.75, 7.2, 1.65, {
		frame = bronzeFrame,
		glass = tealGlass,
		cols = 4,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	sashWindow(N, 5.9, 6.85, 3.15, 6.55, {
		frame = rgb(32, 38, 42),
		glass = rgb(54, 138, 142),
		cols = 2,
		rows = 6,
	})

	-- 동측 노출 코너면(E, 11.1m): 1·2·3층 창 + 1층 파란 블라인드 + 2층 감싸는 '한림조경개발(주)' 시트지!
	sashWindow(E, 2.8, 1.55, 2.4, 1.35, {
		frame = bronzeFrame,
		glass = rgb(66, 126, 208),
		cols = 2,
		w = 0.12,
		grilleCol = rgb(44, 78, 148),
		grilleRows = 4,
		sill = rgb(162, 162, 158),
	})
	sashWindow(E, -2.4, 1.55, 1.8, 1.25, {
		frame = bronzeFrame,
		glass = rgb(68, 84, 94),
		cols = 2,
		w = 0.12,
		sill = rgb(162, 162, 158),
	})
	sashWindow(E, 2.8, 5.55, 2.4, 1.65, {
		frame = bronzeFrame,
		glass = greenGlass,
		cols = 2,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	windowSticker(E, 2.8, 5.58, 0.16, 2.2, 0.95, nil, {
		{ text = "한림조경개발(주)", color = WHITE, sy = 0.56, thick = 0.02 },
	})
	sashWindow(E, -2.4, 5.55, 1.8, 1.55, {
		frame = bronzeFrame,
		glass = greenGlass,
		cols = 2,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	sashWindow(E, 2.8, 8.75, 2.4, 1.55, {
		frame = bronzeFrame,
		glass = tealGlass,
		cols = 2,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	sashWindow(E, -2.4, 8.75, 1.8, 1.55, {
		frame = bronzeFrame,
		glass = tealGlass,
		cols = 2,
		sill = rgb(162, 162, 158),
		stain = true,
	})
	downpipe(E, -he + 0.25, TOP, rgb(138, 142, 148), { wOff = 0.12 })

	-- 남측 배면(S) 창·실외기 2기(w=0 밀착)·가스배관 + 서측(W) 간극 우수관·전기함(doorW 통로 이격!) + 옥상 계단옥탑·물탱크
	for _, sv in { 5.55, 8.75 } do
		sashWindow(
			S,
			-2.8,
			sv,
			3.6,
			1.5,
			{ frame = bronzeFrame, glass = rgb(68, 92, 102), cols = 3 }
		)
		sashWindow(
			S,
			2.8,
			sv,
			3.6,
			1.5,
			{ frame = bronzeFrame, glass = rgb(68, 92, 102), cols = 3 }
		)
	end
	acUnit(S, -5.8, 4.2, 0, { scale = 0.95 })
	acUnit(S, -5.8, 7.5, 0, { scale = 0.95 })
	gasMeterPipe(S, 6.4, TOP - 0.8, rgb(222, 186, 46), { wOff = 0.12 })
	downpipe(W, -W.width / 2 + 0.25, TOP, rgb(138, 142, 148), { wOff = 0.14 })
	wallUtils(W, { wOff = 0.14, meterBox = { u = -W.width / 2 + 0.95, v = 1.55 } })
	rooftopGear(b, TOP, {
		penthouse = { u = 0, d = 2.4, su = 3.2, sd = 3.4, h = 2.45, look = stone },
		waterTank = { u = 0, d = 11.2, radius = 0.7, h = 1.5 },
		guardrail = { height = 0.88, sides = { "back", "right" } },
	})
end

return ChunghyoRo
