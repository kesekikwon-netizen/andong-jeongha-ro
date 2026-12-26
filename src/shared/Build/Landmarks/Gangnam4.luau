--!strict
-- 강남4길 전체 상가·다가구 18동(2·8·10·12·13·14·16·18·20·25·27·28·29·30·33·34·38·40번지).
-- 근거: 네이버 거리뷰 2026-04-10 (nmyCEPALk4·OhrCjxNEq4·kT27jy4BUS·XKyq3tPnI1·y15peSk-Xv·
-- Sd_3lGj67k·MZalrQbcbD·_seLC6ykpN·_W4DHfPauh·rcHduw_d8Q·wJJEwJkdpU·oDAdFjtq_h·XuaNqOQ6bt·
-- mE7TZ6bNOd·83HXVHZeLx·N2kvKcAmVc·uwBrVCY4Ql·Wt-MdhZSK9·kfNG5lVkmX·NaIBg0VFXa·zTIR4_tv_1).
-- 전화번호·인물·차량번호·URL·상표 도안은 옮기지 않는다. 파트 예산 절감을 위해 PBR MaterialVariant 를 쓰고
-- 반복 난간은 Dress.weld 로 합친다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks

local Gangnam4 = {}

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

-- noSign=true / piloti=true 건물에서도 base=0 및 정면 방향을 정확히 잡는 안전 오픈 래퍼
local function safeOpen(
	model: Model,
	opts: { everything: boolean?, doorAt: number?, noRoofGear: boolean? },
	fallbackDir: Vector3?
): Dress.Building?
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

-- 경량 유리 전면(최소 멀리언으로 파트 절약)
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

-- 용접 철제 발코니 난간(1파트)
local function julietRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3?
)
	local iron: Dress.Look = { color = color or rgb(38, 40, 44), material = METAL }
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailPiece", pu, pv, 0.15, su, sv, 0.038, iron))
	end
	add(u, v0 + 0.03, width, 0.04)
	add(u, v0 + h - 0.03, width, 0.045)
	local posts = math.max(4, math.floor(width / 0.26))
	for i = 0, posts do
		add(u - width / 2 + width * i / posts, v0 + h / 2, 0.025, h)
	end
	local rail = Dress.weld(pieces, "BalconyRail", iron)
	rail.Parent = f.parent
end

-- 2 대변회집: 좌측(동,-u) 1층 어두운 박공지붕 횟집('대변회집' + 노란 띠) + 우측(서,+u) 2층 연회색 주택부.
-- 근거: nmyCEPALk4jkaR-r6M1fzA(173°)
Gangnam4["강남4길 2"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.6
	local stucco: Dress.Look = { color = rgb(188, 188, 186), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local door = b.doorU or -2.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stucco)

	-- 왼쪽(동, -u)은 1층 대변회집 + 어두운 지붕, 오른쪽(서, +u)은 2층 연회색 주택부
	local split = h - 3.2
	Dress.mass(F, "Annex2F", split, h, 3.4, TOP, 0, b.D, stucco)
	Dress.box(
		F,
		"ShopRoof",
		(-h + split) / 2,
		3.85,
		-b.D / 2,
		split + h + 0.2,
		0.85,
		b.D + 0.2,
		roofDark,
		true
	)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stucco, {
		{ u0 = -h + 0.25, u1 = door - 0.95, v0 = 0.12, v1 = 2.4 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = door + 0.95, u1 = split - 0.2, v0 = 0.12, v1 = 2.4 },
	})
	addFrontColliders(F, r0, r1, door, 2.5, stucco)
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stucco)
	end

	-- 대변회집 흰 간판 + 노란 어닝 띠 + 유리 전면(전화번호 제외)
	local sm, sw = (-h + split) / 2, split + h - 0.35
	glazing(F, -h + 0.25, door - 0.95, 0.12, 2.4, 2, INK, rgb(48, 62, 68), false)
	glazing(F, door + 0.95, split - 0.2, 0.12, 2.4, 2, INK, rgb(48, 62, 68), false)
	Dress.sign(F, sm, 3.22, 0.24, sw, 0.86, WHITE, {
		{ text = "대변회집", color = rgb(24, 54, 128), sy = 0.72, thick = 0.03 },
	})
	Dress.sign(F, sm, 2.58, 0.28, sw + 0.1, 0.36, rgb(236, 206, 44), {
		{
			text = '<font color="#1E46A0">연어회·초밥·회</font> <font color="#C8282E">포장</font> 합니다',
			color = rgb(24, 54, 128),
			sy = 0.74,
			thick = 0.02,
		},
	})
	-- 오른쪽 2층 주택 창 + 현관 + 주소판 2
	Dress.box(F, "AnnexDoor", h - 1.6, 1.25, 0.14, 1.4, 2.4, 0.04, { color = rgb(58, 64, 68) })
	Dress.window(F, h - 1.6, 4.95, 1.5, 1.25, { frame = WHITE, glass = rgb(62, 82, 92) })
	Dress.box(F, "AnnexRoof", h - 1.6, TOP + 0.2, -b.D / 2, 3.4, 0.36, b.D + 0.2, roofDark)
	Dress.plate(F, split + 0.15, "2")
end

-- 8 Sun Beauty 선뷰티: 1층 장밋빛 베이지 석재 점포 + 흰 어닝, 2~3층 적벽돌 주거 + 발코니 난간.
-- 근거: OhrCjxNEq4fN9bdh8gqMSQ(173°)
Gangnam4["강남4길 8"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, -1))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.2
	local pinkStone: Dress.Look = { color = rgb(186, 152, 140), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(162, 108, 92), family = "brick_red" }
	local frame, glass = WHITE, rgb(64, 82, 92)

	Dress.mass(F, "Ground1F", -h, h, 0, 3.8, 0, b.D, pinkStone)
	Dress.mass(F, "UpperBody", -h + 0.25, h - 0.25, 3.8, TOP, 0.4, b.D, brick)
	glazing(F, -3.4, 3.4, 0.15, 2.55, 3, rgb(232, 232, 230), rgb(212, 218, 222), true)
	Dress.sign(F, 0, 0.92, 0.18, 2.6, 0.72, WHITE, {
		{ text = "Sun Beauty\n선뷰티", color = rgb(86, 76, 82), sy = 0.66 },
	})
	Dress.awning(F, 0, 2.86, 7.6, 0.75, 0.28, rgb(238, 236, 232))
	Dress.box(F, "BalconySlab", 0, 3.9, 0.3, b.W - 0.4, 0.16, 0.75, pinkStone)
	julietRail(F, 0, 3.98, b.W - 0.8, 0.88, rgb(120, 122, 126))
	for _, v in { 5.4, 8.4 } do
		Dress.window(F, -2.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.window(L, 0, 5.4, 1.8, 1.2, { frame = frame, glass = glass })
	Dress.window(R, 0, 5.4, 1.8, 1.2, { frame = frame, glass = glass })
	Dress.parapet(b, TOP, 0.4, brick, rgb(84, 72, 68))
	Dress.plate(F, h - 0.55, "8")
end

-- 10 대안 & 케이디건설 · KM Interior: 1층 검은 화강석 + 좌측 붉은 띠 간판 + 우측 계단 입구, 2~3층 밝은 거친 석재.
-- 근거: kT27jy4BUSd5kY-Eh9CKYQ(173°) · XKyq3tPnI1z6ilj13u8IjA(173°)
Gangnam4["강남4길 10"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local roughStone: Dress.Look = { color = rgb(214, 214, 214), family = "granite_panel" }
	local blackStone: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local redAccent = rgb(196, 44, 48)
	local frame, glass = WHITE, rgb(64, 88, 102)

	Dress.mass(F, "Body1F", -h, h, 0, 3.3, 0, b.D, blackStone)
	Dress.mass(F, "BodyUpper", -h, h, 3.3, TOP, 0, b.D, roughStone)
	-- 왼쪽(동, -u) 점포 유리 + 붉은 띠 간판, 오른쪽(서, +u) 계단실 개구부 + 번호판 10
	glazing(F, -h + 0.35, 2.0, 0.1, 2.55, 3, INK, rgb(42, 46, 50), true)
	Dress.box(F, "StairRecess", h - 1.35, 1.32, 0.08, 1.9, 2.6, 0.04, { color = rgb(44, 46, 50) })
	Dress.sign(F, -1.3, 2.86, 0.2, 6.4, 0.42, redAccent, {
		{
			text = "대안 &amp; 케이디건설  ·  KM Interior",
			color = WHITE,
			sy = 0.68,
			thick = 0.02,
		},
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -2.4, v, 2.2, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.4, v, 2.4, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, roughStone, rgb(76, 78, 82))
	Dress.plate(F, h - 2.55, "10")
end

-- 12 디자인 원(one): 연회색 화강석 3층 + 우측(서,+u) 파란 유리 계단실, 좌측 1층 큰 흰 간판 + 청록 유리 틀.
-- 근거: XKyq3tPnI1z6ilj13u8IjA(173°) · y15peSk-XvkHxXhxqjVIQw(173°)
Gangnam4["강남4길 12"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(198, 196, 194), family = "granite_panel" }
	local teal = rgb(28, 148, 166)
	local frame, glass = WHITE, rgb(72, 114, 134)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	-- 오른쪽(서, +u) 파란 유리 계단실, 왼쪽(동, -u) 디자인 원 흰 간판 + 청록 유리 전면
	Dress.box(F, "StairGlass", h - 1.15, 6.8, 0.06, 1.7, 6.4, 0.05, {
		color = rgb(62, 118, 156),
		reflect = 0.24,
	})
	glazing(F, -h + 0.35, h - 2.5, 0.14, 2.48, 4, teal, rgb(52, 74, 84), true)
	Dress.box(F, "WoodStep", -1.1, 0.07, 0.35, 8.2, 0.14, 0.55, {
		color = rgb(74, 72, 66),
		material = WOOD,
	}, true)
	Dress.box(F, "SignBox", -1.1, 3.22, 0.22, 8.4, 1.25, 0.22, { color = WHITE })
	Dress.sign(F, -1.1, 3.22, 0.35, 8.2, 1.15, WHITE, {
		{ text = "one", color = teal, x = 0.84, sx = 0.22, sy = 0.56, thick = 0.03 },
		{
			text = "디자인 원  |  간판 현수막 실내사인물",
			color = rgb(44, 48, 54),
			x = 0.38,
			sx = 0.66,
			sy = 0.28,
		},
	})
	for _, v in { 5.3, 8.5 } do
		Dress.window(F, -1.1, v, 5.2, 1.45, { frame = frame, glass = glass, cols = 4 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(84, 86, 90))
	Dress.plate(F, h - 2.15, "12")
end

-- 13 붉은 벽돌 단층 경로당/주택(Park_254_2 남서 컷아웃 안, 모든 돌출 <= 0.35m 엄수).
-- 근거: y15peSk-XvkHxXhxqjVIQw(353°)
Gangnam4["강남4길 13"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, 1))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 3.3, 1.45
	local redBrick: Dress.Look = { color = rgb(146, 66, 56), family = "brick_red" }
	local roofLook: Dress.Look = { color = rgb(98, 54, 46), material = Enum.Material.Slate }
	local frame, glass = rgb(216, 218, 220), rgb(56, 72, 84)

	Dress.mass(F, "Body", -h, h, 0, EAVE, 0, b.D, redBrick)
	Dress.gable(L, "GableL", EAVE, b.D, RISE, 0.2, redBrick)
	Dress.gable(R, "GableR", EAVE, b.D, RISE, 0.2, redBrick)
	Dress.pitched(L, b.D, b.W, EAVE, RISE, 0.35, roofLook)
	-- 정면(남) 방범창 2개 + 측면 창
	for _, u in { -2.8, 2.8 } do
		Dress.window(F, u, 1.75, 2.2, 1.35, { frame = frame, glass = glass, cols = 2 })
		julietRail(F, u, 1.1, 2.1, 1.28, rgb(186, 188, 192))
	end
	Dress.window(L, 0, 1.75, 1.8, 1.25, { frame = frame, glass = glass })
	Dress.window(R, 0, 1.75, 1.8, 1.25, { frame = frame, glass = glass })
	Dress.window(B, 0, 1.75, 2.0, 1.25, { frame = frame, glass = glass })
	Dress.plate(F, -h + 0.55, "13")
end

-- 14 회갈색 화강석 3층 빌라 + 1층 필로티(녹색 에폭시 바닥 + 검은 화강석 파시아).
-- 근거: Sd_3lGj67kbVFHuaXVdwLA(173°) · y15peSk-XvkHxXhxqjVIQw(173°)
Gangnam4["강남4길 14"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, -1))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(156, 152, 148), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	local frame, glass = rgb(52, 56, 62), rgb(64, 104, 138)

	-- 2~3층 본체 + 1층 필로티 기둥 + 녹색 에폭시 주차장 바닥
	Dress.mass(F, "UpperBody", -h, h, 3.2, TOP, 0, b.D, stone)
	Dress.box(F, "PilotiFascia", 0, 3.45, 0.08, b.W + 0.12, 0.72, 0.22, blackGranite)
	Dress.box(F, "GreenFloor", 0, 0.04, -b.D / 2, b.W - 0.3, 0.08, b.D - 0.2, {
		color = rgb(44, 112, 72),
		material = Enum.Material.Concrete,
	}, true)
	for _, du in { -h + 0.4, 0, h - 0.4 } do
		Dress.box(F, "PilotiPier", du, 1.6, -0.45, 0.52, 3.2, 0.52, blackGranite, true)
	end
	Dress.mass(F, "LobbyBack", -h + 0.3, h - 0.3, 0, 3.2, b.D - 2.4, b.D, stone)
	Dress.sign(F, -h + 0.7, 2.7, 0.22, 0.9, 0.6, rgb(236, 206, 48), {
		{ text = "임대", color = rgb(196, 36, 42), sy = 0.72, thick = 0.025 },
	}, { lit = false })
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -1.6, v, 2.2, 1.45, { frame = frame, glass = glass, cols = 2 })
		julietRail(F, -1.6, v - 0.78, 2.4, 0.55)
		Dress.window(F, 2.3, v, 1.35, 1.15, { frame = frame, glass = glass, cols = 1 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(64, 66, 70))
	Dress.plate(F, -h + 0.4, "14")
end

-- 16 Repit 레삐 미용재료: 1층 검은 화강석 + 유리 이중문, 좌측(동) 우드 계단실, 2층 회갈색 화강석 + 우드 루버.
-- 근거: MZalrQbcbD4wQoZLuFtyNw(173°)
Gangnam4["강남4길 16"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local stone: Dress.Look = { color = rgb(134, 130, 128), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(40, 42, 46), family = "slate_stone" }
	local woodLook: Dress.Look = { color = rgb(142, 92, 56), material = WOOD }
	local frame, glass = rgb(52, 56, 62), rgb(74, 114, 134)

	Dress.mass(F, "Body1F", -h, h, 0, 3.5, 0, b.D, blackGranite)
	Dress.mass(F, "Body2F", -h, h, 3.5, TOP, 0, b.D, stone)
	-- 좌측(동, +u on North? Wait: standing North looking South: LEFT in photo = EAST (-u), RIGHT = WEST (+u)!)
	-- 사진상 왼쪽(동, +u? 아니, 북쪽에서 남쪽 볼 때 화면 왼쪽은 동쪽(-u), 오른쪽은 서쪽(+u)!)
	-- 실제 사진 MZalrQbcbD4wQoZLuFtyNw:173: 화면 왼쪽 끝 = 우드 계단실 + 번호판 16, 중앙~우측 = Repit 레삐 유리문
	local split = -h + 1.85
	Dress.box(F, "WoodStair", (-h + split) / 2, TOP / 2, 0.08, 1.85, TOP, 0.14, woodLook)
	Dress.window(
		F,
		(-h + split) / 2,
		5.1,
		1.25,
		2.2,
		{ frame = INK, glass = glass, cols = 1, w = 0.14 }
	)
	glazing(F, split + 0.35, h - 0.35, 0.1, 2.55, 4, rgb(174, 178, 182), rgb(118, 128, 130), true)
	Dress.sign(F, -0.8, 1.55, 0.18, 2.2, 0.72, rgb(228, 232, 232), {
		{ text = "Repit 레삐\n미용재료", color = rgb(48, 72, 96), sy = 0.56 },
	})
	Dress.window(F, 0.4, 5.25, 4.2, 1.45, { frame = frame, glass = glass, cols = 3 })
	-- 2층 우측 우드 세로 루버 포인트(용접)
	local slats: { BasePart } = {}
	for i = 0, 6 do
		table.insert(
			slats,
			Dress.box(F, "Slat", 3.2 + i * 0.28, 5.25, 0.1, 0.12, 2.1, 0.08, woodLook)
		)
	end
	local slatU = Dress.weld(slats, "WoodAccent", woodLook)
	slatU.Parent = F.parent
	Dress.parapet(b, TOP, 0.4, stone, rgb(56, 58, 62))
	Dress.plate(F, split - 0.15, "16")
end

-- 18 올드림: 1층 개방 필로티 + 상부 돌출 회색 사선 징크 매스 + 코발트블루·골드옐로우 포인트.
-- 근거: _seLC6ykpN39x4F3GiFgQQ(173°)
Gangnam4["강남4길 18"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local darkGray: Dress.Look = { color = rgb(94, 98, 104), family = "slate_stone" }
	local zinc: Dress.Look = { color = rgb(124, 128, 134), material = METAL }
	local blueAcc: Dress.Look = { color = rgb(34, 96, 198), material = METAL }
	local yellowAcc: Dress.Look = { color = rgb(218, 178, 42), material = METAL }

	Dress.mass(F, "UpperBody", -h, h, 3.2, TOP, 0, b.D, darkGray)
	-- 1층 필로티 기둥 3개 + 뒤쪽 '올드림' 현관
	for _, du in { -h + 0.5, -1.6, 2.2, h - 0.5 } do
		Dress.box(F, "PilotiPier", du, 1.6, -0.5, 0.48, 3.2, 0.48, darkGray, true)
	end
	Dress.mass(F, "LobbyCore", -h + 0.4, h - 0.4, 0, 3.2, 3.6, b.D, darkGray)
	Dress.sign(F, 0, 2.55, -3.5, 2.8, 0.44, rgb(32, 34, 38), {
		{ text = "올 드 림", color = WHITE, sy = 0.72 },
	})
	-- 상부 파란 띠·노란 날개 + 돌출 사선 징크 박스
	Dress.box(F, "BlueRibbon", 0, 3.45, 0.25, b.W + 0.2, 0.52, 0.55, blueAcc)
	Dress.box(F, "BlueWingR", h - 0.55, 5.4, 0.28, 1.1, 3.8, 0.5, blueAcc)
	Dress.box(F, "YellowWingL", -h + 0.55, 5.4, 0.28, 1.1, 3.8, 0.5, yellowAcc)
	Dress.box(F, "ZincVolume", 0, 5.65, 0.22, b.W - 2.6, 3.1, 0.42, zinc)
	Dress.window(F, -2.1, 8.6, 2.4, 1.4, { frame = INK, glass = rgb(62, 92, 118), cols = 2 })
	Dress.window(F, 2.1, 8.6, 2.4, 1.4, { frame = INK, glass = rgb(62, 92, 118), cols = 2 })
	Dress.parapet(b, TOP, 0.42, darkGray, rgb(52, 54, 58))
	Dress.plate(F, -1.6, "18")
end

-- 20 쟈스민 / 네일어때 · Léon PUB & BAR: 모서리 회색 화강석 3층.
-- 북쪽(강남4길): 거친 분홍빛 석재 포티코('쟈스민') + 금색 현관문; 동쪽(교차 골목, b.front): '네일어때'(통과 출입문) + 'Léon PUB & BAR'.
-- 근거: _W4DHfPauh8qIaYocnMXMA(173°) · rcHduw_d8QwwwlediDrbag(263°)
Gangnam4["강남4길 20"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- b.front (동쪽 교차 골목, 폭 12.5m)
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local nh, eh, TOP = N.width / 2, E.width / 2, 10.4
	local stone: Dress.Look = { color = rgb(166, 162, 160), family = "granite_panel" }
	local roughPink: Dress.Look =
		{ color = rgb(172, 134, 122), material = Enum.Material.Cobblestone }
	local frame, glass = WHITE, rgb(64, 104, 136)
	local door = b.doorU or -2.8
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(N, "UpperBody", -nh, nh, 3.4, TOP, 0, E.width, stone)
	if E == b.front then
		Dress.wall(E, "East1F", -eh, eh, 0, 3.4, 0.14, stone, {
			{ u0 = r0 + 0.3, u1 = door - 0.95, v0 = 0.1, v1 = 2.45 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = -0.35, v0 = 0.1, v1 = 2.45 },
			{ u0 = 0.25, u1 = eh - 1.4, v0 = 0.1, v1 = 2.45 },
		})
		addFrontColliders(E, r0, r1, door, 2.52, stone)
		glazing(E, r0 + 0.3, door - 0.95, 0.1, 2.45, 1, WHITE, rgb(206, 212, 210), false)
		glazing(E, door + 0.95, -0.35, 0.1, 2.45, 1, WHITE, rgb(206, 212, 210), false)
		glazing(E, 0.25, eh - 1.4, 0.1, 2.45, 2, INK, rgb(36, 40, 44), false)
	else
		Dress.wall(E, "East1F", -eh, eh, 0, 3.4, 0.14, stone)
		glazing(E, -eh + 0.5, -0.35, 0.1, 2.45, 2, WHITE, rgb(206, 212, 210), true)
		glazing(E, 0.25, eh - 1.4, 0.1, 2.45, 2, INK, rgb(36, 40, 44), true)
	end
	for _, f in { N, W, S } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 북쪽 면(강남4길): 돌출 거친 석재 포티코('쟈스민') + 금색 현관문 + 2~3층 파란 유리창
	Dress.box(N, "JasminePortico", 0.3, 1.85, 0.2, 3.4, 3.7, 0.36, roughPink, true)
	Dress.box(N, "GoldEntry", 0.3, 1.25, 0.38, 1.9, 2.35, 0.05, {
		color = rgb(146, 118, 52),
		material = METAL,
	})
	Dress.sign(N, 0.3, 2.86, 0.42, 1.65, 0.44, rgb(42, 38, 36), {
		{ text = "쟈 스 민", color = rgb(236, 224, 198), sy = 0.7 },
	})
	Dress.window(N, 0.3, 5.2, 2.6, 1.6, { frame = INK, glass = glass, cols = 2 })
	Dress.window(N, 0.3, 8.4, 2.6, 1.6, { frame = INK, glass = glass, cols = 2 })
	Dress.plate(N, -1.6, "20")

	-- 동쪽 면(교차 골목): 왼쪽(남, -u) '네일어때' 흰 점포 + 오른쪽(북, +u) 'Léon PUB & BAR' 검은 점포 + 초록 어닝
	Dress.sign(E, (-eh + 0.15) / 2, 2.88, 0.22, eh - 0.9, 0.68, WHITE, {
		{ text = "네일어때", color = INK, sy = 0.72, thick = 0.03 },
	})
	Dress.awning(E, (0.25 + eh - 1.4) / 2, 2.75, eh - 1.6, 0.72, 0.28, rgb(28, 78, 54))
	Dress.sign(E, (0.25 + eh - 1.4) / 2, 3.16, 0.2, eh - 1.8, 0.58, rgb(42, 44, 48), {
		{ text = "Léon", color = WHITE, y = 0.38, sy = 0.48 },
		{ text = "PUB &amp; BAR", color = rgb(204, 206, 208), y = 0.78, sy = 0.24 },
	})
	for _, v in { 5.25, 8.45 } do
		Dress.window(E, -2.6, v, 2.6, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(E, 1.8, v, 3.2, 1.4, { frame = frame, glass = glass, cols = 3 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
end

-- 25 KB손해보험: 모서리 3층(분홍 베이지 화강석 상부 + 검은 화강석 하부, 갈색/금색 KB손해보험 감싸기 간판).
-- 근거: wJJEwJkdpUsyuQ8i_WYvJw(83°) · oDAdFjtq_he4M_GSpWc-Dg(353°)
Gangnam4["강남4길 25"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- b.front (서쪽 교차 골목, 폭 13.5m)
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남4길, 폭 10.6m)
	local wh, sh, TOP = W.width / 2, S.width / 2, 10.4
	local pinkStone: Dress.Look = { color = rgb(198, 184, 178), family = "granite_panel" }
	local blackStone: Dress.Look = { color = rgb(44, 46, 52), family = "slate_stone" }
	local kbBrown = rgb(118, 92, 66)
	local kbGold = rgb(236, 186, 44)
	local goldFrame, glass = rgb(156, 134, 68), rgb(64, 88, 98)
	local door = b.doorU or -2.6
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, blackStone)

	Dress.mass(W, "UpperBody", -wh, wh, 3.4, TOP, 0, S.width, pinkStone)
	if W == b.front then
		Dress.wall(W, "Black1F", -wh, wh, 0, 3.4, 0.14, blackStone, {
			{ u0 = -wh + 0.4, u1 = door - 0.95, v0 = 0.1, v1 = 2.48 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = r1 - 0.4, v0 = 0.1, v1 = 2.48 },
		})
		addFrontColliders(W, r0, r1, door, 2.52, blackStone)
		glazing(W, -wh + 0.4, door - 0.95, 0.1, 2.48, 2, INK, rgb(212, 214, 212), false)
		glazing(W, door + 0.95, r1 - 0.4, 0.1, 2.48, 3, INK, rgb(212, 214, 212), false)
	else
		Dress.wall(W, "Black1F", -wh, wh, 0, 3.4, 0.14, blackStone)
	end
	Dress.wall(S, "Black1FS", -sh, sh, 0, 3.4, 0.14, blackStone)
	for _, f in { faceToward(b, Vector3.new(1, 0, 0)), faceToward(b, Vector3.new(0, 0, -1)) } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, blackStone)
	end
	if r1 < wh - 0.25 then
		glazing(W, r1 + 0.08, wh - 0.35, 0.1, 2.48, 1, INK, rgb(212, 214, 212), true)
	end
	glazing(S, -sh + 0.6, sh - 1.2, 0.1, 2.48, 3, INK, rgb(212, 214, 212), true)
	-- 감싸기 갈색 KB손해보험 간판(URL·전화번호 제외)
	Dress.sign(W, -0.5, 3.05, 0.24, 10.6, 0.86, kbBrown, {
		{ text = "KB손해보험", color = WHITE, sy = 0.64, thick = 0.025 },
	})
	Dress.box(W, "KBGoldW", -0.5, 3.5, 0.26, 10.6, 0.08, 0.06, { color = kbGold })
	Dress.sign(S, -0.3, 3.05, 0.24, sh * 1.65, 0.86, kbBrown, {
		{ text = "KB손해보험", color = WHITE, x = 0.42, sx = 0.62, sy = 0.64, thick = 0.025 },
		{ text = "정하대리점", color = kbGold, x = 0.82, sx = 0.26, sy = 0.34 },
	})
	Dress.box(S, "KBGoldS", -0.3, 3.5, 0.26, sh * 1.65, 0.08, 0.06, { color = kbGold })
	for _, v in { 5.2, 8.4 } do
		Dress.window(W, -3.2, v, 2.4, 1.4, { frame = goldFrame, glass = glass, cols = 2 })
		Dress.window(W, 2.6, v, 2.4, 1.4, { frame = goldFrame, glass = glass, cols = 2 })
		Dress.window(S, 0, v, 3.4, 1.4, { frame = goldFrame, glass = glass, cols = 3 })
	end
	Dress.parapet(b, TOP, 0.42, pinkStone, rgb(92, 84, 80))
	Dress.plate(S, -sh + 0.45, "25")
end

-- 27 대구 왕 뽈찜 안동정하점: 회색 화강석 3층 + 1층 선명한 노란 간판 + 갈색 석재 기둥.
-- 근거: mE7TZ6bNOdk8zGOtllH6Mw(353°)
Gangnam4["강남4길 27"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -1.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(164, 162, 166), family = "granite_panel" }
	local brownPier: Dress.Look = { color = rgb(156, 120, 104), family = "granite_panel" }
	local yellowSign = rgb(240, 204, 34)
	local frame, glass = WHITE, rgb(64, 86, 98)
	local door = b.doorU or -1.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Pier1F", -h, h, 0, 3.4, 0.16, brownPier, {
		{ u0 = -h + 0.85, u1 = door - 0.95, v0 = 0.08, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.85, v0 = 0.08, v1 = 2.45 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, brownPier)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, -h + 0.85, door - 0.95, 0.08, 2.45, 2, INK, rgb(42, 40, 38), false)
	glazing(F, door + 0.95, h - 0.85, 0.08, 2.45, 3, INK, rgb(42, 40, 38), false)
	-- 노란 대형 간판('대구 왕 뽈찜 안동정하점', 전화번호·상표그림 제외)
	Dress.box(F, "YellowCase", 0, 3.12, 0.22, b.W - 0.2, 1.15, 0.2, { color = rgb(196, 164, 28) })
	Dress.sign(F, 0, 3.12, 0.34, b.W - 0.35, 1.04, yellowSign, {
		{ text = "대구", color = rgb(24, 52, 114), x = 0.24, sx = 0.28, sy = 0.74, thick = 0.03 },
		{
			text = "왕",
			color = WHITE,
			x = 0.44,
			sx = 0.14,
			sy = 0.68,
			stroke = rgb(196, 36, 42),
			thick = 0.04,
		},
		{ text = "뽈찜", color = rgb(24, 52, 114), x = 0.64, sx = 0.28, sy = 0.74, thick = 0.03 },
		{ text = "안동정하점", color = INK, x = 0.88, sx = 0.2, sy = 0.34 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -2.5, v, 2.4, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.5, v, 2.4, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
	Dress.plate(F, -h + 0.42, "27")
end

-- 28 라벤다빌 / DESIGN 81 · 인카금융서비스(주): 모서리 베이지 화강석 3층.
-- 서쪽(교차 골목, b.front): 'DESIGN 81' + 'INCAR 인카금융서비스(주)' 빨간 어닝(통과 출입문); 북쪽(강남4길): '라벤다빌'.
-- 근거: rcHduw_d8QwwwlediDrbag(83°) · XuaNqOQ6btl5057uKPh-AQ(173°)
Gangnam4["강남4길 28"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- b.front (서쪽 교차 골목, 폭 13.8m)
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local wh, nh, TOP = W.width / 2, N.width / 2, 10.4
	local beige: Dress.Look = { color = rgb(212, 200, 192), family = "granite_panel" }
	local brownBrick: Dress.Look = { color = rgb(134, 98, 86), family = "brick_red" }
	local frame, glass = WHITE, rgb(68, 92, 104)
	local door = b.doorU or 2.6
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, beige)

	Dress.mass(W, "UpperBody", -wh, wh, 3.4, TOP, 0, N.width, beige)
	if W == b.front then
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, beige, {
			{ u0 = -wh + 0.5, u1 = -0.45, v0 = 0.1, v1 = 2.48 },
			{ u0 = 0.35, u1 = door - 0.95, v0 = 0.1, v1 = 2.48 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = r1 - 0.25, v0 = 0.1, v1 = 2.48 },
		})
		addFrontColliders(W, r0, r1, door, 2.52, beige)
		glazing(W, -wh + 0.5, -0.45, 0.1, 2.48, 2, INK, rgb(48, 50, 52), false)
		glazing(W, 0.35, door - 0.95, 0.1, 2.48, 1, INK, rgb(52, 64, 78), false)
		glazing(W, door + 0.95, r1 - 0.25, 0.1, 2.48, 1, INK, rgb(52, 64, 78), false)
		if r1 < wh - 0.55 then
			glazing(W, r1 + 0.08, wh - 0.5, 0.1, 2.48, 1, INK, rgb(52, 64, 78), true)
		end
	else
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, beige)
		glazing(W, -wh + 0.5, -0.45, 0.1, 2.48, 2, INK, rgb(48, 50, 52), true)
		glazing(W, 0.35, wh - 0.5, 0.1, 2.48, 3, INK, rgb(52, 64, 78), true)
	end
	for _, f in { N, E, S } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, beige)
	end

	-- 서쪽 면(교차 골목): 왼쪽(북, -u) 'DESIGN 81', 오른쪽(남, +u) 'INCAR 인카금융서비스(주)' + 빨간 어닝
	Dress.sign(W, (-wh + 0.05) / 2, 3.02, 0.22, 1.15, 0.9, rgb(38, 40, 44), {
		{ text = "DESIGN\n81", color = WHITE, sy = 0.68, thick = 0.02 },
	})
	Dress.awning(W, (0.35 + wh - 0.5) / 2, 2.66, wh - 0.9, 0.75, 0.28, rgb(196, 36, 44))
	Dress.sign(W, (0.35 + wh - 0.5) / 2, 3.16, 0.24, wh - 0.9, 0.86, WHITE, {
		{
			text = '<font color="#1E4B98">INCAR</font>  인카금융서비스(주)',
			color = rgb(36, 44, 62),
			sy = 0.56,
			thick = 0.025,
		},
	})
	-- 북쪽 면(강남4길): 왼쪽(동, -u) 갈색 벽돌 '라벤다빌' 현관 + 오른쪽(서, +u) DESIGN 81 쇼윈도
	Dress.box(N, "LavenderBay", -nh + 2.2, 2.2, 0.08, 4.1, 4.4, 0.14, brownBrick)
	Dress.box(N, "LavenderDoor", -nh + 2.2, 1.25, 0.16, 1.9, 2.4, 0.05, {
		color = rgb(146, 118, 52),
		material = METAL,
	})
	Dress.sign(N, -nh + 2.2, 2.88, 0.18, 2.2, 0.44, rgb(42, 36, 34), {
		{ text = "라 벤 다 빌", color = rgb(236, 224, 198), sy = 0.68 },
	})
	glazing(N, -0.4, nh - 0.5, 0.8, 2.45, 3, INK, rgb(46, 48, 52), true)
	for _, v in { 5.2, 8.4 } do
		Dress.window(W, -2.8, v, 2.0, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(W, 2.6, v, 2.2, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(N, 1.8, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, beige, rgb(84, 78, 74))
	Dress.plate(N, -nh + 0.4, "28")
end

-- 29 엘리제 · 의성마늘치킨: 회색 화강석 3층, 왼쪽 갈색 석재 현관('엘리제'), 오른쪽 검은 파시아 '의성마늘치킨'.
-- 근거: 83HXVHZeLxr3v_hY9WvE0g(353°) · Wt-MdhZSK9ClYth9pAFIEw(353°)
Gangnam4["강남4길 29"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 0.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(164, 164, 168), family = "granite_panel" }
	local brownStone: Dress.Look = { color = rgb(146, 118, 104), family = "granite_panel" }
	local frame, glass = WHITE, rgb(64, 86, 98)
	local door = b.doorU or 0.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.16, brownStone, {
		{ u0 = -2.4, u1 = door - 0.95, v0 = 0.08, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.35, v0 = 0.08, v1 = 2.45 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, brownStone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	-- 왼쪽 엘리제 입구 + 오른쪽 의성마늘치킨(캐릭터·전화번호 제외)
	Dress.box(F, "ElizeEntry", -h + 1.45, 1.3, 0.14, 1.6, 2.5, 0.04, { color = rgb(44, 42, 42) })
	Dress.sign(F, -h + 1.45, 2.86, 0.2, 1.5, 0.38, rgb(52, 48, 46), {
		{ text = "엘리제", color = WHITE, sy = 0.72 },
	})
	glazing(F, -2.4, door - 0.95, 0.08, 2.45, 2, INK, rgb(36, 38, 42), false)
	glazing(F, door + 0.95, h - 0.35, 0.08, 2.45, 2, INK, rgb(36, 38, 42), false)
	local cm, cw = (-2.4 + h - 0.2) / 2, h + 2.2
	Dress.box(F, "ChickenFascia", cm, 3.05, 0.22, cw, 0.92, 0.22, { color = rgb(44, 42, 46) })
	Dress.sign(F, cm, 3.05, 0.35, cw - 0.3, 0.76, nil, {
		{
			text = '<font color="#3868C8">의성마늘</font><font color="#E04438">치킨</font>',
			color = WHITE,
			sy = 0.76,
			thick = 0.03,
		},
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -2.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
	Dress.plate(F, -2.85, "29")
end

-- 30 천년전통찻집: 연회색 금속패널 1층(높은 파라펫) + 진초록 차양 + 좌측 세로 '천년전통찻집' 간판.
-- 근거: mE7TZ6bNOdk8zGOtllH6Mw(173°)
Gangnam4["강남4길 30"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 5.2
	local panel: Dress.Look = { color = rgb(186, 190, 194), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, panel)
	glazing(F, -h + 1.0, h - 1.0, 0.15, 2.45, 4, rgb(42, 62, 52), rgb(44, 62, 54), true)
	Dress.awning(F, 0, 2.86, b.W - 1.4, 0.8, 0.32, rgb(32, 74, 58))
	-- 왼쪽(동, -u) 세로 간판('천년전통찻집') + 입구 화단 관목
	Dress.blade(F, -h + 0.3, 2.35, 0.56, 2.9, rgb(76, 46, 36), {
		{
			text = "천\n년\n전\n통\n찻\n집",
			color = rgb(242, 224, 186),
			sy = 0.88,
			thick = 0.02,
		},
	})
	for _, su in { -2.8, 2.8 } do
		Dress.box(F, "TeaShrub", su, 0.45, 0.45, 1.2, 0.85, 0.55, {
			color = rgb(62, 96, 46),
			material = Enum.Material.LeafyGrass,
		})
	end
	Dress.parapet(b, TOP, 0.45, panel, rgb(88, 92, 96))
	Dress.plate(F, h - 0.5, "30")
end

-- 33 안동 돼지국밥 정하점: 모서리 회색 화강석 2층, 남·동 감싸기 흰 간판('안동 돼지국밥 정하점') + 파란 어닝.
-- 근거: uwBrVCY4Ql6hvHK7JLo8uA(353°) · N2kvKcAmVcP9zDTOsRplBA(263°) · zTIR4_tv_1Hc509DuGud2w(263°)
Gangnam4["강남4길 33"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- 동(교차 골목, b.front, 폭 14.5m)
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남4길, 폭 10.7m)
	local eh, sh, TOP = E.width / 2, S.width / 2, 7.2
	local stone: Dress.Look = { color = rgb(186, 188, 192), family = "granite_panel" }
	local frame, glass = WHITE, rgb(64, 96, 112)
	local door = b.doorU or 2.6
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(E, "UpperBody", -eh, eh, 3.4, TOP, 0, S.width, stone)
	if E == b.front then
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone, {
			{ u0 = r0 + 0.25, u1 = door - 0.95, v0 = 0.85, v1 = 2.45 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		})
		addFrontColliders(E, r0, r1, door, 2.52, stone)
		if r0 > -eh + 0.6 then
			glazing(E, -eh + 0.5, r0 - 0.05, 0.85, 2.45, 1, INK, rgb(184, 198, 196), true)
		end
		glazing(E, r0 + 0.25, door - 0.95, 0.85, 2.45, 2, INK, rgb(184, 198, 196), false)
	else
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone)
	end
	Dress.wall(S, "Stone1FS", -sh, sh, 0, 3.4, 0.14, stone)
	for _, f in { faceToward(b, Vector3.new(-1, 0, 0)), faceToward(b, Vector3.new(0, 0, -1)) } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(S, -sh + 1.0, sh - 1.0, 0.1, 2.45, 3, rgb(186, 188, 192), rgb(64, 68, 72), true)
	Dress.awning(S, 0, 2.68, S.width - 0.6, 0.78, 0.3, rgb(28, 66, 152))
	-- 남·동 흰 간판('안동 돼지국밥 정하점', 캐릭터·전화번호 제외)
	Dress.sign(S, 0, 3.22, 0.24, S.width - 0.4, 0.92, WHITE, {
		{
			text = '<font color="#C82C2E">안동</font> 돼지국밥',
			color = INK,
			x = 0.44,
			sx = 0.7,
			sy = 0.64,
			thick = 0.03,
		},
		{ text = "정하점", color = rgb(44, 52, 62), x = 0.86, sx = 0.2, sy = 0.34 },
	})
	Dress.sign(E, -1.6, 3.22, 0.24, 8.6, 0.92, WHITE, {
		{
			text = '<font color="#C82C2E">안동</font> 돼지국밥 정하점',
			color = INK,
			sy = 0.62,
			thick = 0.03,
		},
	})
	Dress.window(S, 0, 5.2, 4.4, 1.55, { frame = frame, glass = glass, cols = 3 })
	julietRail(S, 0, 4.45, 4.6, 0.82, rgb(168, 172, 178))
	Dress.window(E, -2.5, 5.2, 3.0, 1.45, { frame = frame, glass = glass, cols = 2 })
	Dress.window(E, 4.4, 5.2, 2.6, 1.9, { frame = frame, glass = glass, cols = 2 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	Dress.plate(S, -sh + 0.5, "33")
end

-- 34 정마루: 회색 화강석 3층 + 2~3층 금색 창틀, 1층 검은 파시아 중앙 흰 간판 '정마루'.
-- 근거: Wt-MdhZSK9ClYth9pAFIEw(173°)
Gangnam4["강남4길 34"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.4 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(168, 168, 172), family = "granite_panel" }
	local goldFrame, glass = rgb(162, 138, 66), rgb(64, 82, 92)
	local door = b.doorU or -2.4
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.4, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.4, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, -h + 0.4, door - 0.95, 0.08, 2.48, 2, INK, rgb(42, 46, 50), false)
	glazing(F, door + 0.95, h - 0.4, 0.08, 2.48, 3, INK, rgb(42, 46, 50), false)
	Dress.box(F, "BlackBand", 0, 2.98, 0.2, b.W, 0.72, 0.18, { color = rgb(36, 38, 42) })
	Dress.sign(F, 0, 2.98, 0.32, 2.8, 0.62, WHITE, {
		{ text = "정 마 루", color = INK, sy = 0.72, thick = 0.03 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -2.5, v, 2.3, 1.4, { frame = goldFrame, glass = glass, cols = 2 })
		Dress.window(F, 2.4, v, 2.3, 1.4, { frame = goldFrame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	Dress.plate(F, h - 0.45, "34")
end

-- 38 속초생선찜: 회색 화강석 3층, 1층 검은 파시아 '속초생선찜' + 하단 파란 시트지 전면.
-- 근거: kfNG5lVkmXbW_CkSGXgRcA(173°)
Gangnam4["강남4길 38"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(164, 162, 166), family = "granite_panel" }
	local frame, glass = WHITE, rgb(64, 88, 102)
	local door = b.doorU or 2.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = r0 + 0.35, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, r0 + 0.35, door - 0.95, 0.08, 2.48, 3, INK, rgb(44, 62, 84), false)
	glazing(F, door + 0.95, r1 - 0.35, 0.08, 2.48, 2, INK, rgb(44, 62, 84), false)
	-- 하단 파란 시트지 띠(문 구간 제외)
	Dress.box(
		F,
		"BlueDecalL",
		(r0 + 0.35 + door - 0.95) / 2,
		0.72,
		0.16,
		(door - 0.95) - (r0 + 0.35) - 0.1,
		1.15,
		0.02,
		{
			color = rgb(36, 98, 186),
		}
	)
	Dress.box(
		F,
		"BlueDecalR",
		(door + 0.95 + r1 - 0.35) / 2,
		0.72,
		0.16,
		(r1 - 0.35) - (door + 0.95) - 0.1,
		1.15,
		0.02,
		{
			color = rgb(36, 98, 186),
		}
	)
	Dress.box(F, "DarkFascia", 0, 2.98, 0.2, b.W, 0.78, 0.2, { color = rgb(44, 44, 48) })
	Dress.sign(F, 0, 2.98, 0.32, 5.2, 0.66, nil, {
		{
			text = "속초생선찜",
			color = WHITE,
			sy = 0.74,
			stroke = rgb(196, 52, 48),
			thick = 0.03,
		},
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 0, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 3.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
	Dress.plate(F, r1 - 0.15, "38")
end

-- 40 찐짬뽕 · 와우궁 양평해장국 정하점: 분홍빛 회색 화강석 3층 + 우측(서, +u) 파란 계단실 통유리.
-- 근거: NaIBg0VFXaZNFLJnClroLA(173°)
Gangnam4["강남4길 40"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(194, 182, 180), family = "granite_panel" }
	local frame, glass = WHITE, rgb(64, 102, 134)
	local door = b.doorU or 2.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = r0 + 0.35, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 2.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, r0 + 0.35, door - 0.95, 0.08, 2.48, 3, INK, rgb(52, 46, 44), false)
	glazing(F, door + 0.95, h - 2.35, 0.08, 2.48, 2, INK, rgb(52, 46, 44), false)
	if r0 > -h + 0.5 then
		glazing(F, -h + 0.35, r0 - 0.05, 0.08, 2.48, 1, INK, rgb(52, 46, 44), true)
	end
	-- 화면 왼쪽(동, -u): '찐짬뽕' 흰 간판; 화면 오른쪽(서, +u): '와우궁 양평해장국 정하점' 노란/빨간 간판
	Dress.sign(F, -4.1, 3.06, 0.26, 4.8, 0.96, WHITE, {
		{ text = "찐짬뽕", color = rgb(36, 42, 74), sy = 0.72, thick = 0.03 },
	})
	Dress.sign(F, 1.5, 3.06, 0.26, 6.2, 0.96, rgb(188, 34, 38), {
		{
			text = "와우궁",
			color = rgb(242, 212, 54),
			x = 0.18,
			sx = 0.26,
			sy = 0.64,
			thick = 0.025,
		},
		{ text = "양평해장국", color = WHITE, x = 0.56, sx = 0.48, sy = 0.68, thick = 0.03 },
		{ text = "정하점", color = rgb(242, 212, 54), x = 0.88, sx = 0.18, sy = 0.44 },
	})
	-- 오른쪽(서, +u) 파란 유리 계단실 통유리 + 주소판 40
	Dress.box(F, "StairGlass", h - 1.15, 6.8, 0.06, 1.8, 6.8, 0.05, {
		color = rgb(68, 122, 162),
		reflect = 0.24,
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.8, v, 2.6, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 0.8, v, 3.0, 1.45, { frame = frame, glass = glass, cols = 3 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(76, 74, 78))
	Dress.plate(F, h - 2.15, "40")
end

return Gangnam4
