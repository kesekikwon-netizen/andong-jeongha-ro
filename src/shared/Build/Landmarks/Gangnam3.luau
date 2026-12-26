--!strict
-- 강남3길 전체 상가·다가구 14동(4·5·9·11·13·17·21·25·27·28·29·30·32·35번지).
-- 근거: 네이버 거리뷰 2026-04-10 (55xPKv2p9N·RHwKNitH5m·lVRWjhGO-G·IcqxptDJLt·y8TIdgup0O·
-- i92jBGAUfR·0J4OFNjJvB·9_f2ThcuEz·OOHzlU0my0·toi-3O8uNR·LOo5UXcoMe·Znq5E3nmmN·EwOqjSHBRC·
-- BfEQFJnEpq·_glccA2l0f·EIkIT1EN6f·Zj-58CcIyo).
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

local Gangnam3 = {}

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

-- 4 MINI MINI: 밝은 백색 콘크리트 3층(VWorld 1층→실물 3층 보정), 우측 파란 유리 계단실, 2~3층 검은 발코니 난간.
-- 근거: 55xPKv2p9NX4PuUeeUIWiQ(173°)
Gangnam3["강남3길 4"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local whiteStucco: Dress.Look = { color = rgb(232, 230, 224), family = "painted_concrete" }
	local frame, glass = INK, rgb(48, 66, 78)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, whiteStucco)
	glazing(F, -h + 0.45, h - 1.75, 0.1, 2.48, 4, INK, rgb(36, 44, 52), true)
	Dress.sign(F, 1.35, 3.04, 0.22, 2.45, 0.48, rgb(228, 218, 198), {
		{ text = "MINI MINI", color = INK, sy = 0.66, thick = 0.025 },
	})
	Dress.box(F, "StairGlass", h - 0.75, 5.4, 0.06, 1.25, 6.2, 0.05, {
		color = rgb(58, 92, 122),
		reflect = 0.22,
	})
	Dress.window(F, -2.0, 8.4, 2.6, 1.55, { frame = frame, glass = glass, cols = 2 })
	julietRail(F, -2.0, 7.62, 2.8, 0.8)
	Dress.window(F, 1.15, 5.2, 2.6, 1.55, { frame = frame, glass = glass, cols = 2 })
	julietRail(F, 1.15, 4.42, 2.8, 0.8)
	Dress.window(F, -2.1, 5.2, 1.6, 1.35, { frame = frame, glass = glass, cols = 2 })
	Dress.parapet(b, TOP, 0.42, whiteStucco, rgb(64, 66, 70))
	Dress.plate(F, h - 1.5, "4")
end

-- 5 미술로 생각하기: 짙은 회색 석재 3층(VWorld 1층→실물 3층 보정), 왼쪽 파란 유리 계단실, 1층 검은 차양.
-- 근거: RHwKNitH5m1FU1QI8idBoA(353°)
Gangnam3["강남3길 5"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(146, 146, 148), family = "granite_panel" }
	local frame, glass = INK, rgb(56, 76, 86)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.box(F, "StairGlass", -h + 0.95, 5.2, 0.06, 1.55, 7.6, 0.05, {
		color = rgb(54, 86, 102),
		reflect = 0.22,
	})
	glazing(F, -h + 2.0, h - 0.35, 0.14, 2.48, 3, INK, rgb(38, 42, 46), true)
	Dress.box(F, "WoodStep", 0.85, 0.07, 0.36, 7.4, 0.14, 0.56, {
		color = rgb(94, 72, 54),
		material = WOOD,
	}, true)
	Dress.awning(F, 0.85, 2.66, 7.2, 0.72, 0.26, rgb(32, 34, 38))
	Dress.sign(F, 0.85, 3.16, 0.22, 5.8, 0.54, nil, {
		{ text = "미술로 생각하기", color = INK, sy = 0.76, thick = 0.025 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -0.8, v, 2.1, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.5, v, 2.2, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	julietRail(F, -0.8, 7.6, 2.3, 0.82, rgb(186, 188, 192))
	julietRail(F, 2.5, 7.6, 2.4, 0.82, rgb(186, 188, 192))
	Dress.parapet(b, TOP, 0.42, stone, rgb(56, 58, 62))
	Dress.plate(F, -h + 0.35, "5")
end

-- 9 아가페교회: 밝은 회색 화강석 3층, 1층 검은 간판 '대한예수교장로회 아가페교회' + 2~3층 넓은 창.
-- 근거: lVRWjhGO-GsBB54Vp8i55w(353°)
Gangnam3["강남3길 9"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(188, 190, 194), family = "granite_panel" }
	local frame, glass = WHITE, rgb(66, 86, 94)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	glazing(F, -h + 0.7, h - 0.7, 0.1, 2.55, 4, rgb(64, 68, 72), rgb(44, 52, 54), true)
	Dress.sign(F, -0.4, 2.2, 0.18, 2.8, 0.34, nil, {
		{ text = "하나님은 사랑이시라", color = rgb(232, 234, 232), sy = 0.74 },
	})
	Dress.box(F, "ChurchCase", -0.6, 3.16, 0.22, 5.8, 0.62, 0.22, { color = rgb(34, 36, 40) })
	Dress.sign(F, -0.6, 3.16, 0.35, 5.6, 0.52, rgb(34, 36, 40), {
		{
			text = "대한예수교장로회",
			color = rgb(216, 218, 222),
			x = 0.2,
			sx = 0.32,
			sy = 0.36,
		},
		{ text = "아가페교회", color = WHITE, x = 0.66, sx = 0.62, sy = 0.78, thick = 0.03 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, 0, v, 8.4, 1.55, { frame = frame, glass = glass, cols = 5 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	Dress.plate(F, -h + 0.45, "9")
end

-- 11 주식회사 예환 YEHWAN: 연회색 석재 3층 + 좌측 숯회색 기둥 + 우측 코발트블루 모서리 띠, 1층 연보라 간판.
-- 근거: IcqxptDJLtSrWgUyk0BnJw(353°)
Gangnam3["강남3길 11"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 0.2 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(192, 196, 198), family = "granite_panel" }
	local darkPier: Dress.Look = { color = rgb(52, 56, 64), family = "slate_stone" }
	local blueTrim: Dress.Look = { color = rgb(28, 76, 134), material = METAL }
	local frame, glass = rgb(58, 66, 74), rgb(64, 106, 136)
	local door = b.doorU or 0.2
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "LeftDarkCol", -h + 0.65, TOP / 2, 0.06, 1.3, TOP, 0.12, darkPier)
	Dress.box(F, "RightBlueCol", h - 0.35, TOP / 2, 0.06, 0.7, TOP, 0.12, blueTrim)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 1.4, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.85, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, -h + 1.4, door - 0.95, 0.08, 2.48, 2, rgb(146, 152, 158), rgb(118, 136, 146), false)
	glazing(F, door + 0.95, h - 0.85, 0.08, 2.48, 2, rgb(146, 152, 158), rgb(118, 136, 146), false)
	-- 연보라 간판('주식회사 예환 YEHWAN', 전화/팩스 제외)
	Dress.sign(F, 0.35, 3.04, 0.22, 6.8, 0.86, rgb(216, 212, 226), {
		{
			text = "주식회사 예환",
			color = rgb(44, 48, 56),
			x = 0.38,
			sx = 0.48,
			sy = 0.56,
			thick = 0.025,
		},
		{
			text = "산림용역업\n산지복구 설계 및 감리",
			color = rgb(62, 66, 74),
			x = 0.8,
			sx = 0.34,
			sy = 0.44,
		},
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, 0.35, v, 6.4, 1.55, { frame = frame, glass = glass, cols = 4 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(56, 62, 72))
	Dress.plate(F, -h + 1.55, "11")
end

-- 13 짙은 회색 석재 모던 3층 빌라 + 1층 돌출 사각 프레임 필로티·현관.
-- 근거: y8TIdgup0Oig7bppFfY6kw(353°) · i92jBGAUfRgeMFa-c9CLHA(353°)
Gangnam3["강남3길 13"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local slate: Dress.Look = { color = rgb(104, 106, 110), family = "slate_stone" }
	local frame, glass = INK, rgb(56, 76, 86)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, slate)
	-- 1층 돌출 석재 기둥 프레임 + 왼쪽 어두운 현관 + 오른쪽 개방 주차부
	for _, du in { -h + 0.45, -1.4, h - 0.45 } do
		Dress.box(F, "FramePier", du, 1.7, 0.12, 0.78, 3.4, 0.6, slate, true)
	end
	Dress.box(F, "FrameBeam", 0, 3.35, 0.12, b.W, 0.56, 0.6, slate)
	Dress.mass(F, "LobbyCore", -h + 0.3, h - 0.3, 0, 3.4, 2.4, b.D, slate)
	Dress.box(F, "LobbyGlass", -3.1, 1.32, -2.35, 2.4, 2.5, 0.05, {
		color = rgb(44, 54, 62),
		reflect = 0.16,
	})
	Dress.window(F, -3.1, 6.8, 2.0, 5.2, { frame = frame, glass = glass, cols = 2, rows = 3 })
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, 1.7, v, 4.4, 1.5, { frame = frame, glass = glass, cols = 3 })
		julietRail(F, 1.7, v - 0.8, 4.6, 0.72)
	end
	Dress.parapet(b, TOP, 0.42, slate, rgb(48, 50, 54))
	Dress.plate(F, -1.4, "13")
end

-- 17 유영설비: 황토 베이지 벽돌 2층 + 상단 아치형 붉은 밑면 지붕 캐노피 + 1층 연두 간판 '유영설비'.
-- 근거: 0J4OFNjJvBBtdoXPJANTBg(353°) · 9_f2ThcuEz89r5SUdH6gtA(353°)
Gangnam3["강남3길 17"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local beigeBrick: Dress.Look = { color = rgb(174, 148, 118), family = "brick_beige" }
	local darkTrim: Dress.Look = { color = rgb(42, 44, 48), material = METAL }

	Dress.mass(F, "Body1F", -h, h, 0, 3.6, 0, b.D, beigeBrick)
	Dress.mass(F, "Body2F", -h + 0.5, h - 0.5, 3.6, TOP, 1.4, b.D, beigeBrick)
	-- 2층 테라스 난간 + 상단 아치형 붉은 밑면 지붕 캐노피
	julietRail(F, 0, 3.65, b.W - 0.6, 0.86, rgb(138, 142, 146))
	Dress.box(F, "ArchRoofTop", 0, TOP + 0.35, -0.8, b.W + 0.25, 0.28, 2.8, darkTrim)
	Dress.box(F, "ArchSoffit", 0, TOP + 0.16, -0.8, b.W - 0.2, 0.14, 2.6, {
		color = rgb(156, 36, 38),
	})
	glazing(F, -h + 0.45, h - 0.55, 0.1, 2.55, 4, rgb(48, 62, 60), rgb(44, 58, 56), true)
	Dress.sign(F, -2.15, 3.18, 0.22, 4.8, 0.96, rgb(152, 186, 98), {
		{ text = "유영설비", color = rgb(246, 248, 224), sy = 0.68, thick = 0.03 },
	})
	Dress.window(
		F,
		-1.8,
		5.2,
		2.2,
		1.4,
		{ frame = INK, glass = rgb(52, 64, 72), cols = 2, w = -1.4 }
	)
	Dress.window(
		F,
		1.8,
		5.2,
		2.2,
		1.4,
		{ frame = INK, glass = rgb(52, 64, 72), cols = 2, w = -1.4 }
	)
	Dress.plate(F, h - 0.35, "17")
end

-- 21 아뜨라움(ATRAUM) · 헬스벨 스토리: 회갈색 화강석 3층, 1층 좌측 흰 간판 'ATRAUM' + 우측 초록 '헬스벨 스토리'(통과 출입문).
-- 근거: OOHzlU0my0J4A06TZFSZ8g(353°)
Gangnam3["강남3길 21"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(146, 140, 138), family = "granite_panel" }
	local frame, glass = WHITE, rgb(64, 102, 136)
	local door = b.doorU or 2.8
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.35, u1 = -0.35, v0 = 0.1, v1 = 2.48 },
		{ u0 = 0.35, u1 = door - 0.95, v0 = 0.1, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.25, v0 = 0.1, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	-- 왼쪽: ATRAUM 아뜨라움(전화번호 제외)
	glazing(F, -h + 0.35, -0.35, 0.1, 2.48, 3, rgb(64, 62, 58), rgb(212, 214, 212), false)
	Dress.sign(F, -2.5, 3.16, 0.22, 2.2, 0.78, WHITE, {
		{ text = "ATRAUM", color = INK, sy = 0.44, thick = 0.02 },
	})
	Dress.sign(F, -3.0, 1.25, 0.18, 2.2, 1.45, WHITE, {
		{ text = "아뜨라움", color = INK, sy = 0.36, thick = 0.02 },
	})
	-- 오른쪽: 헬스벨 스토리 + 갈색 어닝 + 통과 출입문(door=2.8)
	glazing(F, 0.35, door - 0.95, 0.1, 2.48, 1, rgb(68, 56, 48), rgb(78, 92, 92), false)
	glazing(F, door + 0.95, r1 - 0.25, 0.1, 2.48, 1, rgb(68, 56, 48), rgb(78, 92, 92), false)
	Dress.awning(F, 3.1, 2.75, h - 0.8, 0.75, 0.28, rgb(86, 62, 52))
	Dress.sign(F, 3.1, 3.22, 0.24, h - 0.9, 0.56, rgb(38, 40, 44), {
		{ text = "헬스벨 스토리", color = rgb(88, 206, 98), sy = 0.76, thick = 0.025 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.1, v, 3.4, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.8, v, 3.6, 1.45, { frame = frame, glass = glass, cols = 3 })
	end
	julietRail(F, 2.8, 4.45, 3.8, 0.78, rgb(186, 188, 192))
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 72, 74))
	Dress.plate(F, 0, "21")
end

-- 25 샤인 옷방: 모서리 짙은 흑회색 석재 3층 + 상단 사선 징크 파라펫 + 남쪽 '샤인 옷방' 세로 간판.
-- 근거: toi-3O8uNR8jN4dJClRQ0A(83°) · LOo5UXcoMeG7s5SBTbIuiw(353°) · Znq5E3nmmNCqmuFAFNjZXQ(353°)
Gangnam3["강남3길 25"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남3길, 폭 10.1m)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- 서(교차 골목, 폭 12.2m)
	local sh, wh, TOP = S.width / 2, W.width / 2, 10.4
	local darkSlate: Dress.Look = { color = rgb(78, 82, 88), family = "slate_stone" }
	local zincRoof: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local frame, glass = INK, rgb(56, 92, 122)

	Dress.mass(S, "Body", -sh, sh, 0, TOP, 0, W.width, darkSlate)
	Dress.box(
		S,
		"ZincCrown",
		0,
		TOP + 0.55,
		-W.width / 2,
		S.width + 0.1,
		1.1,
		W.width + 0.1,
		zincRoof,
		true
	)
	-- 남쪽(강남3길) 1층 쇼윈도 + 왼쪽 '샤인 옷방' 세로 간판(전화번호 제외) + 2~3층 큰 창
	glazing(S, -sh + 0.5, sh - 0.5, 0.1, 2.48, 4, INK, rgb(36, 40, 44), true)
	Dress.blade(S, -sh + 0.18, 4.4, 0.52, 1.35, rgb(32, 34, 38), {
		{ text = "샤\n인\n옷\n방", color = WHITE, sy = 0.86, thick = 0.02 },
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(S, 0, v, 6.8, 1.55, { frame = frame, glass = glass, cols = 4 })
		julietRail(S, 0, v - 0.82, 7.0, 0.65, rgb(146, 150, 156))
	end
	-- 서쪽(교차 골목) 1층 가로 창 + 상부 창 + 번호판 25
	glazing(W, -2.8, 2.8, 0.8, 2.48, 4, INK, rgb(42, 46, 52), true)
	Dress.window(W, -2.8, 5.2, 2.4, 1.4, { frame = frame, glass = glass, cols = 2 })
	Dress.window(W, 2.8, 5.2, 2.4, 1.4, { frame = frame, glass = glass, cols = 2 })
	Dress.plate(W, -wh + 0.5, "25")
end

-- 27 푸짐한 술상: 회색 화강석 4층 + 왼쪽 갈색 석재 현관('마르샤') + 오른쪽 크림 간판 '푸짐한 술상'.
-- 근거: EwOqjSHBRCrxIRlefoIrvg(353°) · Znq5E3nmmNCqmuFAFNjZXQ(353°)
Gangnam3["강남3길 27"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 0.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 13.6
	local stone: Dress.Look = { color = rgb(164, 162, 166), family = "granite_panel" }
	local brownStone: Dress.Look = { color = rgb(142, 114, 102), family = "granite_panel" }
	local frame, glass = WHITE, rgb(64, 102, 134)
	local door = b.doorU or 0.8
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -2.2, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	-- 왼쪽 갈색 석재 현관('마르샤')
	Dress.box(F, "EntryFrame", -h + 1.15, 1.45, 0.15, 1.9, 2.8, 0.1, brownStone)
	Dress.box(F, "EntryDoor", -h + 1.15, 1.25, 0.21, 1.35, 2.35, 0.04, { color = rgb(44, 42, 42) })
	-- 오른쪽 '푸짐한 술상' 크림 간판(전화번호 제외) + 통과 출입문
	glazing(F, -2.2, door - 0.95, 0.08, 2.48, 2, INK, rgb(42, 44, 46), false)
	glazing(F, door + 0.95, h - 0.35, 0.08, 2.48, 2, INK, rgb(42, 44, 46), false)
	local sm, sw = (-2.2 + h - 0.2) / 2, h + 2.0
	Dress.sign(F, sm, 3.12, 0.24, sw, 0.96, rgb(236, 228, 218), {
		{ text = "푸짐한 술상", color = INK, x = 0.44, sx = 0.72, sy = 0.66, thick = 0.03 },
		{
			text = "樂",
			color = WHITE,
			x = 0.86,
			sx = 0.14,
			sy = 0.54,
			stroke = rgb(186, 44, 52),
			thick = 0.04,
		},
	})
	for _, v in { 5.2, 8.4, 11.6 } do
		Dress.window(F, -1.8, v, 2.6, 1.45, { frame = frame, glass = glass, cols = 2 })
		julietRail(F, -1.8, v - 0.76, 2.8, 0.68, rgb(186, 188, 192))
		Dress.window(F, 2.2, v, 2.2, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
	Dress.plate(F, h - 0.35, "27")
end

-- 28 바른 밀면&돈까스: 회색 화강석 4층 + 동측(-u) 계단실 유리, 서측(+u) 노란 간판 '바른 밀면&돈까스'.
-- 근거: EwOqjSHBRCrxIRlefoIrvg(173°)
Gangnam3["강남3길 28"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.4 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 13.6
	local stone: Dress.Look = { color = rgb(164, 162, 166), family = "granite_panel" }
	local frame, glass = rgb(58, 56, 54), rgb(64, 82, 92)
	local door = b.doorU or 2.4
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -1.6, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	-- 왼쪽(동, -u) 계단실 유리 + 오른쪽(서, +u) 노란 '바른 밀면&돈까스' 간판
	Dress.box(F, "StairGlass", -h + 0.95, 7.2, 0.06, 1.45, 9.6, 0.05, {
		color = rgb(72, 114, 142),
		reflect = 0.22,
	})
	glazing(F, -1.6, door - 0.95, 0.08, 2.48, 2, rgb(124, 92, 48), rgb(56, 52, 44), false)
	glazing(F, door + 0.95, h - 0.35, 0.08, 2.48, 2, rgb(124, 92, 48), rgb(56, 52, 44), false)
	Dress.box(F, "DarkBand", 1.5, 2.98, 0.2, 7.2, 0.68, 0.18, { color = rgb(44, 42, 44) })
	Dress.sign(F, 2.1, 2.98, 0.32, 5.4, 0.56, rgb(232, 198, 42), {
		{ text = "바른 밀면&amp;돈까스", color = rgb(52, 42, 34), sy = 0.72, thick = 0.028 },
	})
	for _, v in { 5.2, 8.4, 11.6 } do
		Dress.window(F, 0.3, v, 2.6, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 3.6, v, 2.2, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
	Dress.plate(F, -h + 1.85, "28")
end

-- 29 시골밥상: 밝은 회색 2층 식당, 넓은 크림색 돌출 간판('시골밥상') + 금속 기둥 4개 + 2층 통창.
-- 근거: BfEQFJnEpqpT0KVpzse38w(353°)
Gangnam3["강남3길 29"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local stone: Dress.Look = { color = rgb(196, 198, 198), family = "granite_panel" }
	local silver: Dress.Look = { color = rgb(168, 174, 178), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	glazing(F, -h + 0.5, h - 0.5, 0.1, 2.55, 4, INK, rgb(44, 46, 48), true)
	-- 넓은 돌출 간판('시골밥상', 전화번호 제외) + 앞쪽 강관 기둥 4개
	Dress.box(F, "SignCanopy", 0, 3.35, 0.32, b.W + 0.2, 1.15, 0.62, { color = rgb(228, 224, 214) })
	Dress.sign(F, 0, 3.35, 0.65, b.W - 0.1, 1.04, rgb(232, 226, 216), {
		{ text = "시 골 밥 상", color = rgb(52, 46, 42), sy = 0.72, thick = 0.03 },
	})
	for _, pu in { -h + 0.55, -1.75, 1.75, h - 0.55 } do
		Dress.box(F, "CanopyPost", pu, 1.4, 0.52, 0.09, 2.8, 0.09, silver, true)
	end
	Dress.window(F, 0, 5.45, b.W - 1.2, 1.85, {
		frame = rgb(58, 66, 72),
		glass = rgb(78, 114, 128),
		cols = 5,
	})
	Dress.parapet(b, TOP, 0.4, stone, rgb(84, 86, 90))
	Dress.plate(F, -h + 0.35, "29")
end

-- 30 안동 안심한우: 회색 화강석 3층 + 서측(+u) 파란 유리 계단실, 1층 검은 간판 '안동 안심한우' + 동측 세로 간판.
-- 근거: BfEQFJnEpqpT0KVpzse38w(173°)
Gangnam3["강남3길 30"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.4 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(168, 168, 174), family = "granite_panel" }
	local frame, glass = WHITE, rgb(66, 94, 112)
	local door = b.doorU or 2.4
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.4, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 2.2, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, -h + 0.4, door - 0.95, 0.08, 2.48, 3, INK, rgb(40, 42, 46), false)
	glazing(F, door + 0.95, h - 2.2, 0.08, 2.48, 1, INK, rgb(40, 42, 46), false)
	-- 검은 가로 간판('안동 안심한우', URL·전화번호 제외) + 왼쪽(동, -u) 세로 간판
	local sm, sw = (-h + 0.25 + h - 2.1) / 2, b.W - 2.35
	Dress.box(F, "HanwooCase", sm, 3.12, 0.22, sw + 0.12, 0.96, 0.2, { color = rgb(36, 38, 42) })
	Dress.sign(F, sm, 3.12, 0.34, sw, 0.86, rgb(32, 34, 38), {
		{
			text = "축산물 도·소매센터",
			color = rgb(206, 208, 212),
			x = 0.16,
			sx = 0.26,
			sy = 0.28,
		},
		{
			text = "안동 안심한우",
			color = WHITE,
			x = 0.58,
			sx = 0.56,
			sy = 0.68,
			thick = 0.03,
		},
	})
	Dress.blade(F, -h + 0.2, 6.2, 0.62, 2.6, rgb(36, 38, 42), {
		{ text = "안\n동\n안\n심\n한\n우", color = WHITE, sy = 0.86, thick = 0.025 },
	})
	-- 오른쪽(서, +u) 파란 계단실 유리 + 2~3층 창문
	Dress.box(F, "StairGlass", h - 1.05, 6.8, 0.06, 1.65, 6.8, 0.05, {
		color = rgb(64, 114, 152),
		reflect = 0.24,
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.4, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, -0.4, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.5, v, 2.0, 1.4, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 82))
	Dress.plate(F, h - 2.0, "30")
end

-- 32 어탕칼국수 / 모던: 모서리 3층(회색·흑색 투톤 화강석).
-- 북쪽(강남3길): 큰 흰 간판 '어탕칼국수' + 어두운 식당 전면; 동쪽(교차 골목): '모던' 빌라 현관 + 검은 어닝.
-- 근거: EIkIT1EN6flSbCy0KvYaew(173°) · _glccA2l0fI11PvJmj1R0w(263°)
Gangnam3["강남3길 32"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local N = faceToward(b, Vector3.new(0, 0, -1)) -- 북(강남3길, 폭 10.0m)
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- 동(교차 골목, 폭 13.8m)
	local nh, TOP = N.width / 2, 10.6
	local stone: Dress.Look = { color = rgb(172, 174, 178), family = "granite_panel" }
	local darkStone: Dress.Look = { color = rgb(58, 60, 66), family = "slate_stone" }
	local frame, glass = WHITE, rgb(64, 102, 134)

	Dress.mass(N, "Body", -nh, nh, 0, TOP, 0, E.width, stone)
	-- 북쪽 면(강남3길): 대형 흰 간판 '어탕칼국수'(전화번호 제외) + 어두운 다분할 유리 식당 전면
	glazing(N, -nh + 0.35, nh - 0.35, 0.1, 2.48, 5, INK, rgb(36, 38, 42), true)
	Dress.box(N, "EotangCase", 0, 3.16, 0.24, N.width + 0.12, 1.15, 0.22, { color = WHITE })
	Dress.sign(N, 0, 3.16, 0.37, N.width - 0.1, 1.04, WHITE, {
		{ text = "어탕칼국수", color = INK, x = 0.44, sx = 0.68, sy = 0.72, thick = 0.03 },
		{
			text = "행복한끼 면\n안동본점",
			color = rgb(64, 68, 74),
			x = 0.86,
			sx = 0.22,
			sy = 0.36,
		},
	})
	for _, v in { 5.2, 8.4 } do
		Dress.window(N, -2.9, v, 2.3, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(N, 0, v + 0.1, 0.75, 0.75, { frame = frame, glass = glass, cols = 1 })
		Dress.window(N, 2.9, v, 2.3, 1.4, { frame = frame, glass = glass, cols = 2 })
	end
	-- 동쪽 면(교차 골목): '모던' 빌라 현관(검은 띠·검은 어닝 + 베이지 명판) + 번호판 32
	Dress.box(E, "ModernBand", 0, 3.35, 0.05, E.width, 0.56, 0.08, darkStone)
	Dress.box(E, "ModernBay", -1.4, 2.4, 0.08, 3.2, 4.8, 0.14, darkStone)
	Dress.box(E, "ModernDoor", -1.4, 1.25, 0.16, 2.1, 2.35, 0.04, {
		color = rgb(36, 56, 92),
		reflect = 0.16,
	})
	Dress.awning(E, -1.4, 2.75, 3.2, 0.68, 0.26, rgb(32, 34, 38))
	Dress.sign(E, -1.4, 3.85, 0.18, 1.85, 1.15, rgb(172, 162, 146), {
		{ text = "모  던", color = WHITE, sy = 0.52, thick = 0.025 },
	})
	Dress.window(E, -1.4, 6.2, 2.2, 2.1, { frame = INK, glass = glass, cols = 2 })
	for _, v in { 5.2, 8.4 } do
		Dress.window(E, 3.1, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(58, 60, 66))
	Dress.plate(E, -3.15, "32")
end

-- 35 연회색 스타코 3층 + 1층 적벽돌 띠 + 좌측 공실 유리 점포 + 우측 주차 개방부.
-- 근거: Zj-58CcIyo6xwaKVjnMBLw(353°)
Gangnam3["강남3길 35"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stucco: Dress.Look = { color = rgb(206, 208, 212), family = "painted_concrete" }
	local redBrick: Dress.Look = { color = rgb(146, 92, 74), family = "brick_red" }
	local darkCanopy: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local frame, glass = rgb(52, 54, 58), rgb(56, 68, 76)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stucco)
	Dress.box(F, "BrickBand", 0, 3.35, 0.06, b.W + 0.08, 1.05, 0.12, redBrick)
	Dress.box(F, "CanopyBar", 0, 2.86, 0.28, b.W + 0.16, 0.18, 0.56, darkCanopy)
	-- 1층 좌측 어두운 유리 점포 + 우측 주차 개방부(필로티 깊이 3.2m)
	Dress.mass(F, "LeftShop1F", -h, 0.35, 0, 3.4, 0, b.D, redBrick)
	Dress.mass(F, "RightBack1F", 0.35, h, 0, 3.4, 3.2, b.D, stucco)
	Dress.box(F, "RightPier", h - 0.35, 1.7, -0.35, 0.55, 3.4, 0.55, redBrick, true)
	glazing(F, -h + 0.55, -0.35, 0.1, 2.55, 2, INK, rgb(34, 38, 42), true)
	Dress.sign(F, 2.1, 2.2, -3.1, 1.15, 0.52, rgb(236, 206, 44), {
		{ text = "임대", color = rgb(196, 36, 42), sy = 0.72, thick = 0.025 },
	}, { lit = false })
	-- 2~3층 비대칭 창문(사진 실측)
	Dress.window(F, -1.65, 6.2, 3.6, 1.85, { frame = frame, glass = glass, cols = 3 })
	Dress.window(F, 2.75, 5.15, 2.1, 1.35, { frame = frame, glass = glass, cols = 2 })
	Dress.window(F, 2.75, 8.2, 2.1, 1.5, { frame = frame, glass = glass, cols = 2 })
	Dress.parapet(b, TOP, 0.4, stucco, rgb(64, 66, 70))
	Dress.plate(F, 0.05, "35")
end

return Gangnam3
