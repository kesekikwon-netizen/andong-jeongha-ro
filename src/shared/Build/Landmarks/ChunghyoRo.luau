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

-- 1. 충효로 4468: 4층 회색 석재 블록 호텔 'HOTEL yam'(양측 대형 아치 유리탑 + 중앙 청유리·주차 입구).
-- 근거: K3lCastjvxr-vvPSpnHh4Q(83°), cXLHtI2BJqlNr_eHPdtabQ(83°)
ChunghyoRo["충효로 4468"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 14.0
	local stone: Dress.Look = { color = rgb(148, 144, 142), family = "granite_panel" }
	local darkTrim: Dress.Look = { color = rgb(44, 46, 50), material = METAL }

	-- 좌우 돌출 윙 + 중앙 후퇴부
	Dress.mass(F, "LeftWing", -h, -2.6, 0, TOP, 0, b.D, stone)
	Dress.mass(F, "RightWing", 2.6, h, 0, TOP, 0, b.D, stone)
	Dress.mass(F, "CenterCore", -2.6, 2.6, 0, TOP - 0.6, 0.9, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(52, 54, 58))
	-- 양측 높은 아치형 다크 유리 베이(프레임 + 상단 아치 캡)
	for _, u in { -5.8, 5.8 } do
		Dress.box(F, "ArchFrame", u, 8.2, 0.08, 3.2, 8.8, 0.14, darkTrim)
		Dress.window(F, u, 7.9, 2.75, 7.8, {
			frame = INK,
			glass = rgb(52, 58, 66),
			cols = 2,
			rows = 4,
			w = 0.12,
		})
		Dress.box(F, "ArchCrown", u, 12.45, 0.12, 2.2, 0.65, 0.12, darkTrim)
	end
	-- 중앙 1층 드라이브인 주차장 입구 + 'HOTEL yam' 간판 + 상부 수직 청유리
	Dress.box(F, "DrivePortal", 0, 1.55, -0.78, 4.6, 2.95, 0.25, { color = rgb(36, 40, 44) })
	Dress.box(F, "PortalApron", 0, 3.15, -0.65, 4.9, 0.35, 0.55, darkTrim)
	Dress.sign(F, 0, 3.72, -0.72, 3.6, 0.68, nil, {
		{
			text = 'HOTEL <font color="#E6B838">yam</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
	Dress.window(F, 0, 9.6, 1.6, 3.4, {
		frame = INK,
		glass = rgb(52, 118, 168),
		cols = 1,
		rows = 2,
		w = -0.82,
	})
	-- 남·북 측면 간결 객실 창
	for _, sf in { L, R } do
		for _, v in { 5.4, 8.8, 12.0 } do
			for _, u in { -8.0, 0, 8.0 } do
				Dress.window(
					sf,
					u,
					v,
					2.1,
					1.45,
					{ frame = INK, glass = rgb(54, 70, 82), cols = 2 }
				)
			end
		end
	end
end

-- 2. 충효로 4465: 2층 현대식 다크·석재 상가 'S빌딩'(좌 emart24·PASTA, 우 강남해피동물병원·혜윰필라테스).
-- 근거: yft87tuAMza2yGjqZAynkQ(263°), a4U0kls-9beHeiFY7rIFNg(263°)
ChunghyoRo["충효로 4465"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.6
	local stone: Dress.Look = { color = rgb(198, 196, 192), family = "granite_panel" }
	local charcoal: Dress.Look = { color = rgb(44, 46, 52), family = "metal_panel" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.box(F, "TopBand", 0, TOP - 0.55, 0.1, b.W + 0.1, 1.1, 0.16, charcoal)
	Dress.parapet(b, TOP, 0.4, charcoal, rgb(42, 44, 48))
	-- 중앙 좁은 계단실 + 'S빌딩'
	Dress.box(F, "CenterStair", 0, 3.8, 0.1, 1.5, 7.6, 0.14, charcoal)
	Dress.sign(F, 0, 3.0, 0.22, 1.35, 0.42, nil, {
		{ text = "S빌딩", color = WHITE, sy = 0.72 },
	})
	-- 좌측(-u, 남): 1층 emart24 노랑·차콜 띠 + 차양 + 유리, 2층 PASTA
	local lm, lw = (-h + 0.35 - 0.9) / 2, -0.9 - (-h + 0.35)
	glazing(F, -h + 0.35, -0.9, 0.14, 2.48, 3, INK, rgb(42, 48, 54), true)
	Dress.awning(F, lm, 2.55, lw, 0.65, 0.28, rgb(36, 38, 42))
	Dress.sign(F, lm, 3.04, 0.24, lw, 0.66, rgb(36, 38, 42), {
		{ text = "emart24", color = rgb(246, 194, 42), sy = 0.72, thick = 0.03 },
	})
	Dress.window(F, lm, 5.1, lw - 0.2, 2.05, { frame = INK, glass = rgb(52, 66, 76), cols = 3 })
	Dress.sign(F, lm, 6.22, 0.22, 3.8, 0.55, nil, {
		{ text = "PASTA", color = WHITE, sy = 0.74, thick = 0.03 },
	})
	-- 우측(+u, 북): 1층 강남해피동물병원, 2층 혜윰필라테스
	local rm, rw = (0.9 + h - 0.35) / 2, (h - 0.35) - 0.9
	glazing(F, 0.9, h - 0.35, 0.14, 2.48, 3, INK, rgb(56, 62, 66), true)
	Dress.sign(F, rm, 3.04, 0.24, rw, 0.66, WHITE, {
		{ text = "강남해피동물병원", color = rgb(44, 96, 148), sy = 0.66, thick = 0.02 },
	})
	Dress.window(F, rm, 5.1, rw - 0.2, 2.05, { frame = INK, glass = rgb(52, 66, 76), cols = 3 })
	Dress.sign(F, rm, 6.22, 0.22, 4.4, 0.58, rgb(214, 212, 216), {
		{ text = "혜윰필라테스", color = rgb(88, 56, 78), sy = 0.68, thick = 0.02 },
	})
end

-- 3. 충효로 4462: 4층 청색 반사유리 커튼월 오피스 '인카금융서비스(주)' + 옥상 경사 루프핀.
-- 근거: hyrDV0TqZzJv5MKNpPaQDQ(83°), mlr5f9bL9_YwmE8fuMjZ4Q(83°), PQm_bp0jl7KvV5uErHYksg(83°)
ChunghyoRo["충효로 4462"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 14.0
	local stone: Dress.Look = { color = rgb(192, 194, 198), family = "granite_panel" }
	local darkMetal: Dress.Look = { color = rgb(46, 52, 60), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(74, 82, 92))
	-- 전면 대형 청색 반사유리 커튼월(양쪽 회색 석재 기둥 1.4m 남김)
	Dress.window(F, 0, 7.2, b.W - 2.8, 12.2, {
		frame = rgb(54, 64, 74),
		glass = rgb(44, 108, 158),
		cols = 8,
		rows = 4,
		w = 0.08,
	})
	Dress.sign(F, 1.8, 7.9, 0.22, 9.8, 1.15, nil, {
		{ text = "인카금융서비스(주)", color = WHITE, sy = 0.72, thick = 0.03 },
	})
	-- 옥상 좌우 경사 루프 핀(도로뷰 특징)
	for _, u in { -5.2, 5.2 } do
		local fin = Dress.box(F, "RoofFin", u, TOP + 1.35, -3.5, 5.2, 1.7, 0.35, darkMetal)
		fin.CFrame *= CFrame.Angles(0, 0, math.rad(-14))
	end
	-- 측면 창(북 L 11.9m 여유)
	for _, v in { 5.2, 8.6, 12.0 } do
		Dress.window(L, -4.5, v, 5.6, 1.65, { frame = INK, glass = rgb(52, 92, 124), cols = 3 })
		Dress.window(L, 4.5, v, 5.6, 1.65, { frame = INK, glass = rgb(52, 92, 124), cols = 3 })
		Dress.window(R, 0, v, 6.2, 1.65, { frame = INK, glass = rgb(52, 92, 124), cols = 3 })
	end
end

-- 4. 충효로 4459: 2층 양면 상가(서면 F=김쉐프 우렁쌈장·장어 + SPOON THE TABLE, 동면 B=수청 민물장어·궁전 가요방).
-- 근거: TkRXxTHelQne8MXPoq21vQ(84°), P6JbzmUZrWBXbBNmmoAiow(263°)
ChunghyoRo["충효로 4459"] = function(model: Model)
	local mauve: Dress.Look = { color = rgb(138, 118, 134), family = "metal_panel" }
	local cream: Dress.Look = { color = rgb(224, 216, 198), family = "painted_concrete" }
	local roofTile: Dress.Look = { color = rgb(56, 52, 54), family = "slate_stone" }
	local greenWall: Dress.Look = { color = rgb(62, 118, 92), family = "painted_concrete" }
	local b, hasShop, r0, r1, door = openGround(model, -5.4, 3.4, mauve)
	if not b then
		return
	end
	local F, B = b.front, b.back -- F=W(262 강남2길 쪽, ShopFloor), B=E(082 충효로 대로 쪽)
	local h, TOP = b.W / 2, 6.8
	local split = 0.6 -- -12..+0.6 북측 2층 본채, +0.6..+12 남측 1층 박공 스푼더테이블

	Dress.mass(F, "UpperNorth", -h, split, 3.4, TOP, 0, b.D, cream)
	Dress.box(F, "NorthParapet", (-h + split) / 2, TOP + 0.25, -b.D / 2, split + h, 0.5, b.D, cream)
	-- 남측 1층 SPOON THE TABLE 크림 외벽 + 완만한 박공지붕
	Dress.box(F, "SouthWallF", (split + h) / 2, 1.7, 0.075, h - split, 3.4, 0.15, cream)
	local gableF: Dress.Face = {
		cf = F.cf * CFrame.new(((split + h) / 2) * SPM, 0, 0),
		width = h - split,
		parent = F.parent,
	}
	local gableB: Dress.Face = {
		cf = B.cf * CFrame.new(-((split + h) / 2) * SPM, 0, 0),
		width = h - split,
		parent = B.parent,
	}
	Dress.gable(gableF, "SpoonGableF", 3.4, h - split, 1.4, 0.18, cream)
	Dress.gable(gableB, "SpoonGableB", 3.4, h - split, 1.4, 0.18, cream)
	Dress.pitched(gableF, h - split, b.D, 3.4, 1.4, 0.25, roofTile)

	-- 서면(F) 1층: 북측 김쉐프 우렁쌈장·장어(실내 통과!) + 남측 SPOON THE TABLE(FillerE 불투명)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.6,
		h - 0.6,
		0.14,
		2.45,
		mauve,
		INK,
		rgb(48, 56, 62)
	)
	Dress.box(F, "TileCanopy", (-h + split) / 2, 2.75, 0.35, split + h - 0.8, 0.28, 0.72, roofTile)
	Dress.sign(F, (-h + split) / 2, 3.12, 0.26, 7.6, 0.78, rgb(104, 72, 118), {
		{ text = "김쉐프 우렁쌈장 · 장어", color = WHITE, sy = 0.68, thick = 0.03 },
	})
	Dress.sign(F, (-h + split) / 2, 5.2, 0.22, 8.2, 0.92, WHITE, {
		{ text = "궁전 노래방", color = rgb(44, 52, 86), sy = 0.72, thick = 0.03 },
	})
	Dress.sign(F, (split + h) / 2, 3.2, 0.24, 6.2, 0.72, rgb(44, 78, 128), {
		{ text = "SPOON THE TABLE  스푼 더 테이블", color = WHITE, sy = 0.62, thick = 0.03 },
	})

	-- 동면(B, 충효로 대로 쪽): 1층 보라 사이딩 + '수청 민물장어', 2층 '궁전 가요방'
	Dress.box(B, "EastDado", 0, 1.7, 0.1, b.W, 3.4, 0.12, mauve)
	Dress.box(B, "EastGreenBand", 0, 0.55, 0.16, b.W - 0.4, 0.9, 0.06, greenWall)
	for _, u in { -7.5, -2.5, 2.5, 7.5 } do
		Dress.window(
			B,
			u,
			1.8,
			2.6,
			1.25,
			{ frame = WHITE, glass = rgb(52, 74, 88), cols = 2, w = 0.14 }
		)
	end
	Dress.sign(B, 3.2, 3.1, 0.22, 8.8, 0.86, rgb(104, 66, 116), {
		{ text = "수청 민물장어", color = WHITE, sy = 0.74, thick = 0.03 },
	})
	Dress.sign(B, 3.2, 5.55, 0.22, 8.4, 0.92, rgb(212, 206, 188), {
		{ text = "궁전 가요방", color = rgb(44, 56, 78), sy = 0.74, thick = 0.03 },
	})
end

-- 5 & 6. 충효로 4454 (2동 중복명!):
--   vw-281-097666 (서측 충효로변 단층 회색 쇼룸·사무동)
--   vw-280-011875 (동측 강남14길변 2층 세로골 은회색 금속패널 창고동)
-- 근거: Xodpb8fRTwU7qdUOLXdBGA(90°), Mzvn1DQ1l-BOo1ziuPx7cw(266°)
local function build4454_Front(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 4.1
	local concrete: Dress.Look = { color = rgb(172, 174, 176), family = "painted_concrete" }
	local darkTrim: Dress.Look = { color = rgb(44, 48, 56), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, concrete)
	Dress.parapet(b, TOP, 0.35, concrete, rgb(82, 86, 92))
	Dress.box(F, "TopTrim", 0, 3.25, 0.14, b.W, 0.55, 0.08, darkTrim)
	glazing(F, -h + 0.5, h - 0.5, 0.14, 2.55, 3, INK, rgb(48, 58, 66), true)
	-- 북측 모서리 창(L, 교차로변)
	glazing(L, -L.width / 2 + 1.2, 0.5, 0.45, 2.5, 3, INK, rgb(48, 58, 66), true)
end

local function build4454_Rear(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 6.8
	local panel: Dress.Look = { color = rgb(168, 170, 172), family = "metal_panel" }

	Dress.mass(F, "WarehouseBody", -h, h, 0, TOP, 0, b.D, panel)
	Dress.parapet(b, TOP, 0.3, panel, rgb(92, 96, 102))
	Dress.window(F, -1.8, 5.45, 1.35, 1.05, { frame = WHITE, glass = rgb(52, 64, 72), cols = 2 })
	Dress.window(F, 2.1, 5.45, 1.35, 1.05, { frame = WHITE, glass = rgb(52, 64, 72), cols = 2 })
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
--   vw-278-015344 (서측 충효로변 2층 분홍 스타코 '7080 그날' + 1층 '조명전시장')
--   vw-279-047165 (동측 강남14길변 단층 연베이지 별관 '노래방&주점' + 목재 울타리)
-- 근거: oYPthpxX52CKlJmG1xij6A(90°), pwBKHBMzFRK5gX1EotyxQg(267°)
local function build4452_Front(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.0
	local pinkStucco: Dress.Look = { color = rgb(198, 152, 158), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, pinkStucco)
	Dress.parapet(b, TOP, 0.45, pinkStucco, rgb(124, 96, 102))
	-- 1층 조명전시장(파란 테두리 쇼윈도 + 우측 셔터)
	glazing(F, -h + 0.55, 2.6, 0.14, 2.48, 4, rgb(42, 76, 148), rgb(52, 62, 76), true)
	Dress.box(F, "RightShutter", 4.35, 1.35, 0.12, 2.45, 2.65, 0.06, {
		color = rgb(196, 198, 200),
		material = METAL,
	})
	Dress.sign(F, -1.2, 3.04, 0.24, 7.6, 0.78, rgb(48, 44, 62), {
		{ text = "조명전시장", color = rgb(246, 232, 168), sy = 0.74, thick = 0.03 },
	})
	-- 2층 창 2개 + 옥상 노란 대형 간판 '7080 그날'
	Dress.window(F, -2.5, 5.15, 2.6, 1.45, { frame = WHITE, glass = rgb(58, 72, 82), cols = 2 })
	Dress.window(F, 2.5, 5.15, 2.6, 1.45, { frame = WHITE, glass = rgb(58, 72, 82), cols = 2 })
	Dress.sign(F, 0, TOP + 0.72, 0.24, b.W - 0.6, 1.35, rgb(224, 178, 62), {
		{ text = "7080 그날", color = rgb(54, 46, 36), sy = 0.76, thick = 0.04 },
	})
end

local function build4452_Rear(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.55
	local sageWall: Dress.Look = { color = rgb(206, 204, 186), family = "painted_concrete" }
	local roofMetal: Dress.Look = { color = rgb(72, 74, 78), material = METAL }

	Dress.mass(F, "AnnexBody", -h, h, 0, TOP, 0, b.D, sageWall)
	Dress.box(F, "RoofCap", 0, TOP + 0.12, -b.D / 2, b.W + 0.16, 0.24, b.D + 0.16, roofMetal)
	Dress.window(F, -0.4, 1.65, 1.5, 1.05, { frame = WHITE, glass = rgb(54, 64, 72), cols = 2 })
	Dress.sign(F, 0, TOP + 0.78, 0.22, b.W - 1.2, 0.92, rgb(188, 152, 166), {
		{ text = "노래방 &amp; 주점", color = WHITE, sy = 0.68, thick = 0.03 },
	})
	weldRail(F, 0, 0.05, b.W - 0.3, 1.05, rgb(76, 62, 54), 0.38, "YardFence")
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

-- 9. 충효로 4450 (C4 검증 출입문!): 단층 어두운 갈색 외벽 + 연회색 박공지붕 '한우 셀마가게' + 분홍 차양.
-- facing="north" 이므로 doorAt = 2.45 (|doorAt|>=2.4, [-2.70, +2.70] 내부) + clearDoorAisle.
-- 근거: Bt31wspCfLXJekaoEDw2yA(90°), oYPthpxX52CKlJmG1xij6A(90°)
ChunghyoRo["충효로 4450"] = function(model: Model)
	local darkBrown: Dress.Look = { color = rgb(62, 48, 44), family = "slate_stone" }
	local lightRoof: Dress.Look = { color = rgb(168, 170, 172), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, 2.45, 3.4, darkBrown)
	if not b then
		return
	end
	local F = b.front
	local h, EAVE, RISE = b.W / 2, 3.4, 1.5

	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.18, lightRoof)
	Dress.gable(b.back, "BackGable", EAVE, b.W, RISE, 0.18, lightRoof)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.25, lightRoof)
	frontShopWall(
		F,
		h,
		EAVE,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.35,
		0.14,
		2.45,
		darkBrown,
		INK,
		rgb(44, 48, 52)
	)
	Dress.awning(F, 0, 2.6, b.W - 0.5, 0.68, 0.32, rgb(186, 86, 102))
	Dress.sign(F, 0, 3.22, 0.24, b.W - 0.4, 0.92, rgb(146, 30, 38), {
		{ text = "한우 셀마가게", color = WHITE, sy = 0.72, thick = 0.03 },
	})
end

-- 10. 충효로 4447: 2층 골함석 사이딩 + 검은 경사 파사드 '미가회초밥 / 물푸레노래마을'(실내 restaurant 보존!).
-- facing="north", b.W=20.4 -> [r0, r1]=[-1.8, +10.2] (center +4.2), doorAt=1.6 (|1.6-4.2|=2.6>=2.4).
-- 근거: WCJywYz96bBCAWWTR-FkGQ(180°), 8BLOLYXAMyZ3Qaa-g4dLiw(277°)
ChunghyoRo["충효로 4447"] = function(model: Model)
	local silverSiding: Dress.Look = { color = rgb(146, 148, 152), family = "metal_panel" }
	local blackFascia: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, 1.6, 3.4, silverSiding)
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=N(005), L=E(095 충효로변)
	local h, TOP = b.W / 2, 7.8

	Dress.mass(F, "Upper2F", -h, h, 3.4, 5.8, 0, b.D, silverSiding)
	Dress.mass(F, "BlackCrown", -h, h, 5.8, TOP, 0, b.D, blackFascia)
	Dress.parapet(b, TOP, 0.4, blackFascia, rgb(42, 44, 48))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.6,
		h - 0.6,
		0.14,
		2.45,
		silverSiding,
		INK,
		rgb(46, 54, 62)
	)
	-- 출입구 붉은 캐노피 '회초밥 味家' + 2층 가로 리본창 + 상단 검정 파사드 '미가회초밥' / '물푸레노래마을'
	Dress.box(F, "EntryPortico", door, 2.82, 0.4, 3.6, 0.48, 0.78, {
		color = rgb(186, 48, 44),
		material = METAL,
	})
	Dress.sign(F, door, 2.82, 0.82, 3.3, 0.38, rgb(228, 224, 216), {
		{ text = "회초밥  味家", color = rgb(156, 36, 36), sy = 0.74, thick = 0.02 },
	})
	Dress.window(F, 0, 4.65, b.W - 1.6, 1.65, { frame = WHITE, glass = rgb(58, 76, 86), cols = 6 })
	Dress.sign(F, -4.6, 6.85, 0.24, 7.6, 1.25, nil, {
		{ text = "미가회초밥", color = WHITE, sy = 0.78, thick = 0.04 },
	})
	Dress.sign(F, 4.6, 6.85, 0.24, 8.2, 1.25, nil, {
		{
			text = '<font color="#54C8A8">물푸레</font>노래마을',
			color = WHITE,
			sy = 0.74,
			thick = 0.04,
		},
	})
	-- 동측 충효로변(L): 검정 파사드 + '물푸레노래마을'
	Dress.box(L, "EastBlackWall", 0, 3.9, 0.08, L.width, TOP, 0.12, blackFascia)
	Dress.sign(L, 0, 6.2, 0.22, 6.8, 1.05, nil, {
		{
			text = '<font color="#54C8A8">물푸레</font>노래마을',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
end

-- 11. 충효로 4445: 3층 대형 회색 석재·학원/갈비 상가 '명륜진사갈비 / 브레인스쿨'(21.0x22.2m).
-- 근거: u9Mb8M-zUC-X5laURBFB0w(280°)
ChunghyoRo["충효로 4445"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 11.2
	local stone: Dress.Look = { color = rgb(192, 194, 196), family = "granite_panel" }
	local darkWood: Dress.Look = { color = rgb(40, 36, 36), family = "slate_stone" }

	Dress.mass(F, "Ground1F", -h, h, 0, 3.6, 0, b.D, darkWood)
	Dress.mass(F, "UpperBody", -h, h, 3.6, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(92, 96, 102))
	-- 1층 명륜진사갈비 넓은 다크 유리 전면 + 금색 간판
	glazing(F, -h + 0.6, h - 0.6, 0.14, 2.55, 6, INK, rgb(48, 44, 42), true)
	Dress.sign(F, -1.5, 3.12, 0.24, 10.6, 0.84, rgb(32, 28, 28), {
		{ text = "명륜진사갈비", color = rgb(232, 198, 128), sy = 0.72, thick = 0.03 },
	})
	-- 2·3층 대형 리본 창 + 브레인스쿨·영어·단과전문 띠간판(전화번호 제외)
	Dress.window(F, 0, 5.45, b.W - 1.4, 2.15, { frame = INK, glass = rgb(58, 92, 102), cols = 6 })
	Dress.sign(F, -3.4, 5.45, 0.22, 5.8, 1.15, WHITE, {
		{ text = "입시 · 단과전문", color = rgb(52, 56, 66), sy = 0.56, thick = 0.02 },
	})
	Dress.window(F, 0, 8.95, b.W - 1.4, 2.15, { frame = INK, glass = rgb(58, 92, 102), cols = 6 })
	Dress.sign(F, -2.5, 9.5, 0.24, 7.6, 0.88, WHITE, {
		{ text = "브레인스쿨", color = rgb(34, 62, 134), sy = 0.72, thick = 0.03 },
	})
	Dress.sign(F, 4.8, 7.75, 0.22, 5.4, 0.84, WHITE, {
		{ text = "영어 · 수학 전문", color = rgb(168, 46, 52), sy = 0.66, thick = 0.02 },
	})
	-- 측면(L) 창
	for _, v in { 5.45, 8.95 } do
		Dress.window(L, 0, v, 8.2, 1.85, { frame = INK, glass = rgb(58, 92, 102), cols = 4 })
	end
end

-- 12. 충효로 4439: 전통 한옥풍 흰 회벽·검은 기와 박공지붕 한정식 '경복궁' + 기와 담장.
-- 근거: PXRwM01DbeQ5TVWQrGkcBw(288°)
ChunghyoRo["충효로 4439"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, EAVE, RISE = b.W / 2, 5.4, 2.2
	local whiteWall: Dress.Look = { color = rgb(228, 224, 214), family = "painted_concrete" }
	local tileRoof: Dress.Look = { color = rgb(48, 50, 56), family = "slate_stone" }
	local stoneWall: Dress.Look = { color = rgb(138, 134, 128), family = "granite_panel" }

	Dress.mass(F, "HanokBody", -h + 0.4, h - 0.4, 0, EAVE, 1.8, b.D, whiteWall)
	local roofF: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -1.8 * SPM),
		width = b.W - 0.8,
		parent = F.parent,
	}
	Dress.gable(roofF, "FrontGable", EAVE, b.W - 0.8, RISE, 0.2, whiteWall)
	Dress.gable(b.back, "BackGable", EAVE, b.W - 0.8, RISE, 0.2, whiteWall)
	Dress.pitched(roofF, b.W - 0.8, b.D - 1.8, EAVE, RISE, 0.45, tileRoof)
	-- 전통 목재 창 + '경복궁' 간판(전화번호 제외)
	for _, u in { -3.8, 0, 3.8 } do
		Dress.window(F, u, 3.2, 2.2, 1.35, {
			frame = rgb(78, 56, 40),
			glass = rgb(52, 62, 68),
			cols = 2,
			w = -1.78,
		})
	end
	Dress.sign(F, 0, 4.65, -1.68, 6.4, 0.82, WHITE, {
		{
			text = "경복궁  한우갈비 · 육회비빔밥",
			color = rgb(54, 42, 34),
			sy = 0.64,
			thick = 0.03,
		},
	})
	-- 앞뜰 낮은 전통 돌담 + 검은 기와 두겁(필지 내 w=-0.45)
	Dress.box(F, "CourtyardWallL", -h + 3.2, 0.72, -0.45, 5.4, 1.44, 0.32, stoneWall, true)
	Dress.box(F, "WallTileL", -h + 3.2, 1.54, -0.45, 5.6, 0.22, 0.46, tileRoof)
	Dress.box(F, "CourtyardWallR", h - 3.2, 0.72, -0.45, 5.4, 1.44, 0.32, stoneWall, true)
	Dress.box(F, "WallTileR", h - 3.2, 1.54, -0.45, 5.6, 0.22, 0.46, tileRoof)
end

-- 13. 충효로 4440: 2층 짙은 차콜 패널 상가 '스모프 양념통닭'(붉은 차양 + 2층 흰 프레임 가로창).
-- 근거: 7DZPJmDCKB52eli0Lkzk9g(108°), 8A756XW4vFYXS7ePD-_JwQ(108°), vW9xCuHCOrPi9I35gSf9zQ(290°)
ChunghyoRo["충효로 4440"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.0
	local darkPanel: Dress.Look = { color = rgb(44, 46, 52), family = "metal_panel" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, darkPanel)
	Dress.parapet(b, TOP, 0.35, darkPanel, rgb(38, 40, 44))
	glazing(F, -h + 0.4, h - 0.4, 0.14, 2.42, 3, INK, rgb(46, 54, 62), true)
	Dress.awning(F, 0, 2.58, b.W - 0.5, 0.68, 0.32, rgb(178, 44, 48))
	Dress.sign(F, 0, 3.16, 0.24, b.W - 0.5, 0.78, rgb(188, 38, 44), {
		{
			text = '<font color="#1E52A4">스모프</font> 양념통닭',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
	Dress.window(F, 0, 5.2, b.W - 1.2, 1.45, { frame = WHITE, glass = rgb(52, 66, 76), cols = 3 })
end

-- 14. 충효로 4433: 2층 연회색 자재상가 '대흥종합자재 / 영남농자재'(전화번호 제외).
-- 근거: QWdxzGYupeJGWTupScLbPQ(290°)
ChunghyoRo["충효로 4433"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.0
	local grayWall: Dress.Look = { color = rgb(198, 200, 196), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, grayWall)
	Dress.parapet(b, TOP, 0.35, grayWall, rgb(118, 122, 126))
	glazing(F, -h + 0.45, h - 0.45, 0.14, 2.48, 3, INK, rgb(52, 60, 66), true)
	Dress.sign(F, 0, 3.65, 0.22, b.W - 0.7, 1.05, rgb(196, 212, 128), {
		{ text = "영남농자재", color = rgb(28, 72, 42), sy = 0.72, thick = 0.03 },
	})
	Dress.sign(F, 0, 5.75, 0.22, b.W - 0.7, 1.25, rgb(124, 152, 82), {
		{ text = "대흥종합자재", color = WHITE, y = 0.42, sy = 0.56, thick = 0.03 },
		{ text = "안전 · 철물 · 공구", color = rgb(242, 244, 224), y = 0.82, sy = 0.24 },
	})
end

-- 15. 충효로 4430: 은회색 가로 금속패널 정비소 '애니카랜드'(녹색 상단 띠간판 + 우측 갈색 차양·사무실).
-- 근거: 9qhihkZ5-dTlIqO49mq9rw(110°), kBTd8gTV4PXK4GZJvjFK7Q(110°)
ChunghyoRo["충효로 4430"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 5.6
	local silverPanel: Dress.Look = { color = rgb(186, 190, 194), family = "metal_panel" }
	local greenFascia: Dress.Look = { color = rgb(36, 122, 74), material = METAL }
	local redCap: Dress.Look = { color = rgb(188, 38, 42), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverPanel)
	Dress.parapet(b, TOP, 0.35, silverPanel, rgb(76, 80, 86))
	-- 상단 녹색 띠간판 + 좌측 빨간 캡(상표 도안·전화번호 제외)
	Dress.box(F, "GreenBand", 0.55, TOP - 0.52, 0.16, b.W - 1.1, 1.05, 0.12, greenFascia)
	Dress.box(F, "RedLeftCap", -h + 0.55, TOP - 0.52, 0.16, 1.1, 1.05, 0.12, redCap)
	Dress.sign(F, 0.4, TOP - 0.52, 0.26, 6.8, 0.78, nil, {
		{ text = "애니카랜드", color = WHITE, sy = 0.78, thick = 0.03 },
	})
	-- 우측 사무실 창·갈색 차양 + 좌측 정비 베이 셔터
	Dress.box(F, "ServiceBay", -2.3, 1.65, 0.12, 6.2, 3.1, 0.08, {
		color = rgb(164, 168, 174),
		material = METAL,
	})
	glazing(F, 2.2, h - 0.55, 0.14, 2.35, 2, INK, rgb(48, 58, 66), true)
	Dress.awning(F, 3.8, 2.68, 3.8, 0.72, 0.35, rgb(138, 102, 86))
	Dress.window(F, 3.8, 3.95, 2.6, 1.05, { frame = INK, glass = rgb(52, 68, 76), cols = 2 })
	-- 남측면(교차로변) 간결 창
	Dress.window(R, 0, 3.6, 4.2, 1.2, { frame = INK, glass = rgb(52, 68, 76), cols = 3 })
end

-- 16. 충효로 4428: 3층 베이지 석재 코너 상가 '안동 아구찜'(실내 restaurant 보존!).
-- facing="north", b.W=15.0 -> [r0, r1]=[-4.5, +7.5] (center +1.5), doorAt=4.2 (|4.2-1.5|=2.7>=2.4).
-- 근거: hcoN0LIqdlstglwTpCAkag(105°), mu4VbuNvOy9Qf-rjJ268-Q(20°)
ChunghyoRo["충효로 4428"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(186, 172, 158), family = "granite_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 4.2, 3.4, stone)
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=W(292), R=S(202 코너면)
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(118, 110, 102))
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
		INK,
		rgb(48, 58, 66)
	)
	-- 1층 코너 '안동 아구찜' 하늘·흰 간판(전화번호 제외) + 모서리 세로 간판
	Dress.sign(F, 3.4, 3.04, 0.24, 7.6, 0.88, rgb(228, 238, 246), {
		{ text = "안동 아구찜", color = rgb(28, 54, 108), sy = 0.72, thick = 0.03 },
	})
	Dress.blade(F, h - 0.18, 5.4, 0.48, 2.6, WHITE, {
		{ text = "안\n동\n아\n구\n찜", color = rgb(28, 54, 108), sy = 0.88, thick = 0.02 },
	})
	-- 남쪽 코너면(R): 1층 유리·우측 현관 + 2·3층 창
	glazing(R, -hr + 0.5, 2.4, 0.14, 2.48, 3, INK, rgb(48, 58, 66), true)
	Dress.box(R, "EastDoor", hr - 1.2, 1.2, 0.12, 1.45, 2.35, 0.06, { color = rgb(64, 58, 54) })
	Dress.sign(R, -hr + 3.2, 3.04, 0.24, 5.6, 0.88, rgb(228, 238, 246), {
		{ text = "안동 아구찜", color = rgb(28, 54, 108), sy = 0.7, thick = 0.03 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.2, v, 5.4, 1.65, { frame = INK, glass = rgb(58, 76, 86), cols = 3 })
		Dress.window(F, 3.8, v, 3.4, 1.55, { frame = INK, glass = rgb(58, 76, 86), cols = 2 })
		Dress.window(R, 0.4, v, 5.2, 1.65, { frame = INK, glass = rgb(58, 76, 86), cols = 3 })
	end
end

-- 17. 충효로 4426: 2층 짙은 남색·차콜 사이딩 박공지붕 상가 '에뜨 한복, 은'.
-- 근거: XkJKeQyR-I7Y90ofZ2G_Cw(19°)
ChunghyoRo["충효로 4426"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F = b.front
	local h, EAVE, RISE = b.W / 2, 6.2, 1.45
	local navySiding: Dress.Look = { color = rgb(44, 48, 56), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(36, 38, 44), family = "roof_metal" }

	Dress.mass(F, "Body", -h, h, 0, EAVE, 0, b.D, navySiding)
	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.18, navySiding)
	Dress.gable(b.back, "BackGable", EAVE, b.W, RISE, 0.18, navySiding)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.28, roofDark)
	-- 1층 다크 프레임 통유리 + 2층 가로 리본창 + 박공 중앙 '에뜨 한복, 은' 명판
	glazing(F, -h + 0.45, h - 0.45, 0.14, 2.55, 4, INK, rgb(42, 48, 54), true)
	Dress.window(F, 0, 4.65, b.W - 1.0, 1.75, { frame = WHITE, glass = rgb(62, 78, 86), cols = 4 })
	Dress.sign(F, 0, EAVE + 0.58, 0.22, 1.65, 0.85, rgb(32, 34, 38), {
		{ text = "에뜨\n한복, 은", color = WHITE, sy = 0.72, thick = 0.02 },
	})
end

-- 18. 충효로 4424: 3층 짙은 골함석 상가 'Hankook 한국타이어'(1층 정비 베이+붉은 차양, 2층 '한복, 은' 배너).
-- 근거: yofagB7jdquRchcZsR0pzw(21°), 1dfvPtO3BJIMQAF5g7DypQ(25°)
ChunghyoRo["충효로 4424"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local darkMetal: Dress.Look = { color = rgb(44, 42, 44), family = "metal_panel" }
	local orangeBar: Dress.Look = { color = rgb(212, 92, 36), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, darkMetal)
	Dress.parapet(b, TOP, 0.35, darkMetal, rgb(36, 36, 40))
	-- 1층 넓은 타이어 정비 베이 + 오렌지·흰 경사 캐노피 'Hankook 한국타이어'(전화번호·도안 제외)
	Dress.box(F, "TireBay", 0, 1.6, 0.08, b.W - 1.2, 3.1, 0.12, { color = rgb(26, 28, 32) })
	Dress.awning(F, 0, 4.15, b.W + 0.2, 0.78, 0.45, rgb(228, 228, 228))
	Dress.box(F, "OrangeTrim", 0, 3.62, 0.8, b.W + 0.16, 0.14, 0.06, orangeBar)
	Dress.sign(F, 0, 3.92, 0.82, b.W - 0.6, 0.56, WHITE, {
		{
			text = '<font color="#222428">Hankook</font> <font color="#D45C24">한국타이어</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	})
	-- 2층 연보라 현수막 '한복대여점 한복, 은'(전화번호 제외) + 3층 작은 흰 창
	Dress.sign(F, 0, 6.45, 0.22, b.W - 1.2, 1.45, rgb(224, 212, 226), {
		{ text = "한복대여점  한복, 은", color = rgb(52, 44, 62), sy = 0.58, thick = 0.03 },
	})
	Dress.window(F, -2.6, 8.65, 1.35, 1.05, { frame = WHITE, glass = rgb(56, 68, 76), cols = 2 })
end

-- 19. 충효로 4422: 단층 어두운 갈색 박공지붕 별관(충효로 남향 정면 정렬).
-- 근거: yofagB7jdquRchcZsR0pzw(21°), 1dfvPtO3BJIMQAF5g7DypQ(25°)
ChunghyoRo["충효로 4422"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = faceToward(b, Vector3.new(-0.35, 0, 0.94))
	local B = faceToward(b, Vector3.new(0.35, 0, -0.94))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, EAVE, RISE = fw / 2, 3.2, 1.35
	local darkBrown: Dress.Look = { color = rgb(54, 48, 46), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(44, 42, 46), family = "roof_metal" }

	Dress.mass(F, "Body", -h, h, 0, EAVE, 0, fd, darkBrown)
	Dress.gable(F, "FrontGable", EAVE, fw, RISE, 0.16, darkBrown)
	Dress.gable(B, "BackGable", EAVE, fw, RISE, 0.16, darkBrown)
	Dress.pitched(F, fw, fd, EAVE, RISE, 0.25, roofDark)
	Dress.window(F, -1.8, 1.65, 1.8, 1.15, { frame = WHITE, glass = rgb(54, 64, 72), cols = 2 })
	Dress.box(F, "EastDoor", 2.8, 1.15, 0.12, 1.65, 2.25, 0.06, { color = WHITE, material = METAL })
end

-- 20. 충효로 4429: 3층 모서리 카페 'CAFFÈ LATERRE'(실내 cafe 보존!).
-- facing="north", b.W=14.8 -> [r0, r1]=[-4.6, +7.4] (center +1.4), doorAt=4.2 (|4.2-1.4|=2.8>=2.4).
-- 근거: DAb-qVTGfw0YqADucF65uw(205°), aQwxfIDcMD9hUNPtK070Uw(200°), r_R1zJwuWPAHdNnhCUWcLw(110°)
ChunghyoRo["충효로 4429"] = function(model: Model)
	local lightStone: Dress.Look = { color = rgb(206, 204, 198), family = "granite_panel" }
	local darkPanel: Dress.Look = { color = rgb(42, 46, 52), family = "metal_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 4.2, 3.5, lightStone)
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=N(020), R=W(290 코너)
	local h, hr, TOP = b.W / 2, R.width / 2, 10.4

	Dress.mass(F, "UpperBody", -h, h, 3.5, TOP, 0, b.D, darkPanel)
	Dress.parapet(b, TOP, 0.45, darkPanel, rgb(36, 40, 46))
	frontShopWall(
		F,
		h,
		3.5,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.5,
		h - 0.5,
		0.14,
		2.58,
		lightStone,
		INK,
		rgb(42, 52, 58)
	)
	Dress.awning(F, 2.8, 2.75, 6.4, 0.68, 0.34, rgb(42, 92, 86))
	Dress.sign(F, 2.8, 3.16, 0.24, 6.2, 0.54, rgb(42, 46, 52), {
		{ text = "CAFFÈ LATERRE", color = rgb(236, 232, 224), sy = 0.72, thick = 0.03 },
	})
	-- 서측 코너면(R)
	glazing(R, -hr + 0.45, hr - 0.45, 0.14, 2.58, 3, INK, rgb(42, 52, 58), true)
	Dress.sign(R, 0, 3.16, 0.24, R.width - 1.2, 0.54, rgb(42, 46, 52), {
		{ text = "CAFFÈ LATERRE", color = rgb(236, 232, 224), sy = 0.68, thick = 0.03 },
	})
	-- 2·3층 다크 블루-그레이 커튼창(북·서 코너)
	for _, v in { 5.4, 8.6 } do
		Dress.window(F, 0, v, b.W - 1.2, 1.85, { frame = INK, glass = rgb(52, 84, 102), cols = 5 })
		Dress.window(
			R,
			0,
			v,
			R.width - 1.2,
			1.85,
			{ frame = INK, glass = rgb(52, 84, 102), cols = 3 }
		)
	end
end

-- 21. 충효로 4425: 3층 모던 노출콘크리트+짙은 갈색 금속패널+노란 창틀(좌측 1층 필로티 개방 주차, ns=1).
-- 근거: 7teMeLb6heMJc4dmc6e6eg(200°)
ChunghyoRo["충효로 4425"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0.35, 0, -0.94))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local concrete: Dress.Look = { color = rgb(184, 182, 178), family = "painted_concrete" }
	local darkBrown: Dress.Look = { color = rgb(58, 44, 42), family = "metal_panel" }
	local yellowFrame = rgb(216, 184, 38)
	local split = -0.6 -- 좌(-6.4..-0.6) 필로티 개방 주차, 우(-0.6..+6.4) 로비 현관

	-- 1층 좌측 필로티 개방 주차(LobbyCore 깊이 3.6..b.D + 좌측 기둥) + 우측 콘크리트 로비
	Dress.mass(F, "LobbyCore", -h, split, 0, 3.4, 3.6, b.D, concrete)
	Dress.box(F, "PilotiPierL", -h + 0.42, 1.7, -0.42, 0.78, 3.4, 0.78, concrete, true)
	Dress.mass(F, "Right1F", split, h, 0, 3.4, 0, b.D, concrete)
	glazing(F, split + 0.55, h - 0.55, 0.14, 2.48, 3, INK, rgb(42, 48, 54), true)
	-- 2층 노출콘크리트 + 3층 짙은 갈색 금속패널
	Dress.mass(F, "Mid2F", -h, h, 3.4, 6.8, 0, b.D, concrete)
	Dress.mass(F, "Top3F", -h, h, 6.8, TOP, 0, b.D, darkBrown)
	Dress.parapet(b, TOP, 0.4, darkBrown, rgb(44, 36, 36))
	-- 특징적인 노란 굵은 창틀 2개 + 중앙 좁은 세로 창 2개(2층) + 3층 작은 창
	for _, u in { -4.2, 3.6 } do
		Dress.box(F, "YellowFrame", u, 5.2, 0.12, 3.55, 1.65, 0.14, {
			color = yellowFrame,
			material = METAL,
		})
		Dress.window(
			F,
			u,
			5.2,
			3.05,
			1.25,
			{ frame = INK, glass = rgb(52, 74, 92), cols = 2, w = 0.14 }
		)
	end
	Dress.window(F, -1.35, 5.2, 0.85, 1.35, { frame = INK, glass = rgb(52, 74, 92), cols = 1 })
	Dress.window(F, 0.55, 5.2, 1.15, 1.35, { frame = INK, glass = rgb(52, 74, 92), cols = 1 })
	Dress.window(F, -4.2, 8.5, 1.6, 0.85, { frame = INK, glass = rgb(48, 66, 82), cols = 2 })
	Dress.window(F, 3.6, 8.5, 1.6, 0.85, { frame = INK, glass = rgb(48, 66, 82), cols = 2 })
end

-- 22. 충효로 4423: 2층 연회색 노출콘크리트 패널 카페 상가(번호판 4423 + 좌측 CAFE 현관).
-- 근거: XkJKeQyR-I7Y90ofZ2G_Cw(200°), yofagB7jdquRchcZsR0pzw(200°)
ChunghyoRo["충효로 4423"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0.37, 0, -0.93))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local concrete: Dress.Look = { color = rgb(192, 190, 186), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, concrete)
	Dress.parapet(b, TOP, 0.4, concrete, rgb(118, 120, 124))
	-- 좌측(-u) CAFE 입구 + 번호판 4423, 우측 넓은 다크 프레임 카페 쇼윈도
	glazing(F, -h + 0.45, -2.9, 0.14, 2.65, 2, INK, rgb(42, 48, 54), true)
	Dress.sign(F, -3.55, 2.55, 0.22, 1.05, 0.68, rgb(34, 36, 40), {
		{ text = "CAFE", color = WHITE, sy = 0.68 },
	})
	Dress.plate(F, -2.55, "4423")
	glazing(F, -2.0, h - 0.5, 0.35, 2.65, 3, INK, rgb(44, 52, 58), true)
	-- 2층 작은 흰 프레임 창 3개
	for _, u in { -4.4, 1.0, 4.6 } do
		Dress.window(F, u, 5.4, 1.65, 1.05, { frame = WHITE, glass = rgb(58, 74, 84), cols = 2 })
	end
end

-- 23. 충효로 4421: 3층 연회색 화강석 상가 '한림조경개발(주)' + 번호판 4421 + 우측 청유리 계단탑.
-- 주: quarterTurn=1 로 b.front=서(1.3m 간극), 실제 충효로 도로 정면은 b.left=북(15.8m).
-- 북쪽 도로면에서 실내(ShopFloor)로 바로 출입 가능하게 열고, 서쪽(b.front)도 막지 않는다.
-- 근거: yofagB7jdquRchcZsR0pzw(200°), 1dfvPtO3BJIMQAF5g7DypQ(205°)
ChunghyoRo["충효로 4421"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(194, 192, 188), family = "granite_panel" }
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop then safeOpen(model, {}) else safeOpen(model, { everything = true })
	if not b then
		return
	end
	local N = faceToward(b, Vector3.new(0.37, 0, -0.93))
	local S = faceToward(b, Vector3.new(-0.37, 0, 0.93))
	local E = faceToward(b, Vector3.new(0.93, 0, 0.37))
	local W = faceToward(b, Vector3.new(-0.93, 0, -0.37))
	local hn, TOP = N.width / 2, 10.4
	local towerU0 = hn - 3.6 -- 우측(+u, 서) 청유리 계단탑

	if hasShop then
		stripExtra(model)
		stripShellFront(model)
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
		-- 동측 FillerB(깊이 12m 바깥 3.8m 구간 = N 의 -7.9..-4.1)만 메움
		if b.D > 12.05 then
			Dress.mass(b.front, "FillerB", -b.W / 2, b.W / 2, 0, 3.4, 12.0, b.D, stone)
		end
		local doorN = 0.8
		clearDoorAisle(model, N, doorN)
		Dress.wall(N, "NorthFront1F", -hn, hn, 0, 3.4, 0.14, stone, {
			{ u0 = -3.8, u1 = doorN - 0.95, v0 = 0.14, v1 = 2.48 },
			{ u0 = doorN - 0.95, u1 = doorN + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = doorN + 0.95, u1 = towerU0 - 0.35, v0 = 0.14, v1 = 2.48 },
		})
		addFrontColliders(N, -hn, hn, doorN, 2.52, stone)
		glazing(N, -3.8, doorN - 0.95, 0.14, 2.48, 2, INK, rgb(48, 62, 68), false)
		glazing(N, doorN + 0.95, towerU0 - 0.35, 0.14, 2.48, 2, INK, rgb(48, 62, 68), false)
		-- 서쪽(b.front) 원래 문 자리도 막지 않도록 개구부 유지
		local doorW = math.clamp(b.doorU or 0, -b.W / 2 + 1.1, b.W / 2 - 1.1)
		clearDoorAisle(model, b.front, doorW)
		Dress.wall(b.front, "WestSide1F", -b.W / 2, b.W / 2, 0, 3.4, 0.14, stone, {
			{ u0 = doorW - 0.95, u1 = doorW + 0.95, v0 = 0.02, v1 = 2.48 },
		})
		addFrontColliders(b.front, -b.W / 2, b.W / 2, doorW, 2.52, stone)
		Dress.wall(S, "South1F", -S.width / 2, S.width / 2, 0, 3.4, 0.12, stone)
		Dress.wall(E, "East1F", -E.width / 2, E.width / 2, 0, 3.4, 0.12, stone)
	else
		Dress.mass(N, "Ground1F", -hn, hn, 0, 3.4, 0, W.width, stone)
		glazing(N, -3.8, towerU0 - 0.35, 0.14, 2.48, 4, INK, rgb(48, 62, 68), true)
	end

	Dress.mass(N, "UpperBody", -hn, hn, 3.4, TOP, 0, W.width, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(120, 122, 126))
	-- 좌측(-u, 동측 FillerB 위) 흰 셔터 + 우측 계단탑 출입구 + 번호판 4421
	Dress.box(N, "EastShutter", -hn + 1.9, 1.3, 0.14, 2.8, 2.45, 0.06, {
		color = rgb(216, 218, 220),
		material = METAL,
	})
	glazing(N, towerU0 + 0.35, hn - 0.45, 0.14, 2.55, 2, INK, rgb(44, 58, 64), true)
	Dress.sign(N, (towerU0 + hn) / 2, 2.62, 0.22, 2.4, 0.42, rgb(38, 42, 46), {
		{ text = "한림조경개발(주)", color = WHITE, sy = 0.68 },
	})
	Dress.plate(N, towerU0 - 0.12, "4421")
	-- 2층 짙은 녹색 창·배너 '한림조경개발(주)'(전화번호 제외) + 3층 창 + 우측 청유리 계단탑
	Dress.window(N, -1.6, 5.35, 8.6, 2.05, { frame = INK, glass = rgb(44, 78, 72), cols = 4 })
	Dress.sign(N, -1.6, 5.45, 0.24, 5.2, 1.25, rgb(42, 74, 68), {
		{ text = "한림조경개발(주)", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	Dress.window(N, -1.6, 8.65, 8.6, 1.65, { frame = INK, glass = rgb(58, 86, 98), cols = 4 })
	Dress.window(N, (towerU0 + hn) / 2, 6.8, 2.6, 6.4, {
		frame = INK,
		glass = rgb(48, 96, 128),
		cols = 2,
		rows = 4,
	})
end

return ChunghyoRo
