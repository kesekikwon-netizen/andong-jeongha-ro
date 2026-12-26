--!strict
-- 강남1길 남단 동측 구간(화성드림파크 정문 동쪽) 상가 6동: 109·113·115·119·123·124번지.
-- 근거: 네이버 거리뷰 2026-04-10 (ZryAbn557s·naydO3b8jS·S5gLlzSrsX·7K3QRcFGmr·oUcolWI8Dm·
-- fVlVVFkkW0·fFKFaJRXhP·MmpngJNHMm). 전화번호·인물·차량번호·URL·상표 도안은 옮기지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks

local SouthRoadNorth = {}

-- Dress.open 이 남기는 키트 간판·어닝·옥탑 등을 정리(실내·출입문은 보존)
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

-- 투명 유리창 뒤 키트 전면 기둥/상인방 제거
local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

-- doorAt 으로 옮긴 출입문 통로(문 중심 ±1.35m, 안쪽 4.2m) 안의 기존 가구·좌석 정리
local KEEP_INTERIOR = {
	"^ShopFloor$",
	"^ShopCeiling$",
	"^ShopLining",
	"^CeilingLight",
	"^Shell",
	"^Entrance",
	"^StorefrontCollider",
}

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

-- Shophouse 실내(최대 12×12m)가 차지하는 b.front 기준 u 구간 [r0, r1] 을 ShopFloor 로 판별한다.
-- (facing="north" 건물은 Dress +u 가 키트 -X 방향이라 실내가 [+h-12, +h] 쪽에 놓인다)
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

-- Shophouse 실내 최대 크기(12×12m)를 넘는 건물에서 Dress.open 이 걷어 낸 GroundFillerE/B 를
-- 실제 실내 바깥쪽에만 단단한 1층 벽 덩어리로 보완해 구멍과 실내 침범을 모두 막는다.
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

-- 출입문(door ± 0.95m) 바깥쪽 투명 충돌벽 보완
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

-- 지정한 월드 수평 방향(dirXZ)에 가장 가까운 바깥 법선을 가진 면을 돌려준다.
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

-- 넓은 석재 판 줄눈
local function joints(f: Dress.Face, v0: number, v1: number, dv: number, du: number, color: Color3)
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "Joint", 0, v, 0.004, f.width, 0.018, 0.012, { color = color })
		for u = -f.width / 2 + 0.45 + (row % 2) * du / 2, f.width / 2 - 0.15, du do
			if v + dv <= v1 + 0.1 then
				Dress.box(f, "Joint", u, v + dv / 2, 0.004, 0.018, dv, 0.012, { color = color })
			end
		end
		row += 1
	end
end

-- 1층 유리 전면(멀리언 포함)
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
	if u1 - u0 < 0.15 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, 0.14, w, h, 0.03, { color = tint, reflect = 0.14 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, 0.17, 0.06, h, 0.07, fl)
	end
	for _, v in { v0 + 0.03, v1 - 0.03 } do
		Dress.box(f, "ShopMullion", mid, v, 0.17, w, 0.06, 0.07, fl)
	end
end

-- 용접 철제 발코니 난간(Juliet rail)
local function julietRail(f: Dress.Face, u: number, v0: number, width: number, h: number)
	local iron: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, su: number, sv: number)
		local p = Dress.box(f, "RailPiece", pu, pv, 0.16, su, sv, 0.04, iron)
		table.insert(pieces, p)
	end
	add(u, v0 + 0.03, width, 0.045)
	add(u, v0 + h - 0.03, width, 0.05)
	add(u, v0 + h * 0.5, width, 0.03)
	local posts = math.max(5, math.floor(width / 0.22))
	for i = 0, posts do
		add(u - width / 2 + width * i / posts, v0 + h / 2, 0.028, h)
	end
	local rail = Dress.weld(pieces, "BalconyRail", iron)
	rail.Parent = f.parent
end

-- 109 Greco 그레꼬 · 강주희피아노: 밝은 회백색 화강석 3층, 왼쪽 녹색 계단실 통유리,
-- 1층 핫핑크 Greco 돌출 간판 + 목재 전면 데크(출입문 중앙 개방), 2층 핫핑크 피아노 건반 현수막.
-- 근거: ZryAbn557sxabN9TGTsprA(353°) · naydO3b8jSEB0iNye3TqVQ(353°)
SouthRoadNorth["강남1길 109"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 0.4, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.5
	local stone: Dress.Look = { color = rgb(216, 214, 210), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local pink = rgb(232, 62, 118)
	local greenFrame, greenGlass = rgb(54, 78, 70), rgb(78, 114, 106)
	local door = b.doorU or 0.4
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	-- 상층 본체 및 줄눈
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	for _, f in { F, L, R, B } do
		joints(f, 3.6, TOP - 0.15, 0.85, 1.45, rgb(168, 166, 162))
	end

	-- 1층 외벽: Greco 유리·출입문(door=0.4) 개구부(왼쪽→오른쪽 정렬)
	local g0, g1 = -2.95, 4.15
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = g0, u1 = door - 0.95, v0 = 0.18, v1 = 2.52 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
		{ u0 = door + 0.95, u1 = g1, v0 = 0.18, v1 = 2.52 },
	})
	addFrontColliders(F, -h, math.min(-h + 12.0, h), door, 2.55, stone)
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 왼쪽(서) 계단실 통유리 커튼월 + 1층 현관 유리문 + 주소판 109
	local su, sw = (-h - 3.35) / 2, -3.35 - -h - 0.25
	Dress.box(F, "LobbyGlass", su, 1.38, 0.15, sw, 2.55, 0.04, {
		color = rgb(44, 66, 62),
		reflect = 0.14,
	})
	Dress.box(F, "LobbyHeader", su, 2.68, 0.18, sw + 0.12, 0.1, 0.1, {
		color = greenFrame,
		material = METAL,
	})
	Dress.sign(F, su + 0.45, 1.48, 0.2, 0.62, 1.15, pink, {
		{ text = "강주희\n피아노", color = WHITE, y = 0.42, sy = 0.56, thick = 0.02 },
	})
	Dress.box(F, "StairCurtain", su, 6.75, 0.06, sw, 6.7, 0.05, {
		color = greenGlass,
		reflect = 0.22,
	})
	for i = 0, 3 do
		Dress.box(
			F,
			"StairMullion",
			su - sw / 2 + sw * i / 3,
			6.75,
			0.1,
			0.055,
			6.7,
			0.06,
			{ color = greenFrame, material = METAL }
		)
	end
	for k = 0, 6 do
		Dress.box(F, "StairMullion", su, 3.5 + k * 1.08, 0.1, sw, 0.055, 0.06, {
			color = greenFrame,
			material = METAL,
		})
	end
	Dress.plate(F, -3.15, "109")

	-- 1층 중앙 Greco 유리 전면 + 핫핑크 간판 + 어두운 띠('Fusion Family ResHOF')
	glazing(F, g0, door - 0.95, 0.18, 2.5, 2, INK, rgb(56, 48, 52), false)
	glazing(F, door + 0.95, g1, 0.18, 2.5, 2, INK, rgb(56, 48, 52), false)
	-- 유리 안쪽 붉은/자주 포스터(인물·전화번호 제외)
	Dress.sign(F, g0 + 0.8, 1.4, 0.2, 1.05, 1.25, rgb(146, 28, 58), {
		{ text = "그레꼬", color = WHITE, sy = 0.34, thick = 0.02 },
	})
	Dress.sign(F, g1 - 0.85, 1.4, 0.2, 1.1, 1.25, rgb(146, 28, 58), {
		{ text = "그레꼬", color = WHITE, sy = 0.34, thick = 0.02 },
	})
	-- 어두운 상부 처마 띠
	local gm, gw = (g0 + g1) / 2, g1 - g0
	Dress.box(F, "GrecoFascia", gm, 2.74, 0.22, gw + 0.3, 0.44, 0.26, dark)
	Dress.sign(F, gm, 2.74, 0.37, gw - 0.4, 0.34, nil, {
		{ text = "Fusion Family ResHOF", color = WHITE, sy = 0.72 },
	})
	-- 핫핑크 돌출 사각 간판('Greco 그레꼬')
	Dress.box(F, "GrecoCase", gm, 3.68, 0.24, gw - 0.9, 1.32, 0.2, { color = rgb(186, 44, 92) })
	Dress.sign(F, gm, 3.68, 0.36, gw - 1.0, 1.24, pink, {
		{
			text = "Greco",
			color = WHITE,
			x = 0.5,
			y = 0.48,
			sx = 0.72,
			sy = 0.62,
			stroke = rgb(120, 24, 58),
			thick = 0.03,
		},
		{ text = "그레꼬", color = WHITE, x = 0.78, y = 0.82, sx = 0.22, sy = 0.2 },
	})

	-- 목재 전면 데크 + 용접 목재 난간(출입문 door±1.05 구간은 완전히 비워 통과 보장)
	local deckLook: Dress.Look = { color = rgb(118, 78, 50), material = WOOD }
	Dress.box(F, "WoodDeck", gm, 0.08, 0.54, gw + 0.25, 0.16, 0.96, deckLook, true)
	Dress.box(F, "WelcomeMat", door, 0.17, 0.54, 1.25, 0.02, 0.7, {
		color = rgb(44, 132, 68),
		material = Enum.Material.Fabric,
	})
	local railParts: { BasePart } = {}
	local function rseg(u0: number, u1: number)
		local len = u1 - u0
		if len < 0.2 then
			return
		end
		local mid = (u0 + u1) / 2
		table.insert(
			railParts,
			Dress.box(F, "DeckRail", mid, 0.88, 0.98, len, 0.06, 0.08, deckLook)
		)
		table.insert(
			railParts,
			Dress.box(F, "DeckRail", mid, 0.34, 0.98, len, 0.05, 0.06, deckLook)
		)
		local n = math.max(2, math.floor(len / 0.28))
		for i = 0, n do
			local pu = u0 + len * i / n
			table.insert(
				railParts,
				Dress.box(F, "DeckSlat", pu, 0.56, 0.98, 0.055, 0.72, 0.055, deckLook)
			)
		end
	end
	rseg(g0 - 0.08, door - 1.05)
	rseg(door + 1.05, g1 + 0.08)
	for _, endU in { g0 - 0.08, g1 + 0.08 } do
		table.insert(
			railParts,
			Dress.box(F, "DeckSide", endU, 0.88, 0.54, 0.07, 0.06, 0.92, deckLook)
		)
		table.insert(
			railParts,
			Dress.box(F, "DeckSide", endU, 0.56, 0.54, 0.055, 0.72, 0.055, deckLook)
		)
	end
	local deckRail = Dress.weld(railParts, "WoodDeckRail", deckLook)
	deckRail.CanCollide = true
	deckRail.Parent = F.parent

	-- 1층 맨 오른쪽 어두운 필로티/출입 홈(실내 벽 침범 없이 외면 장식)
	local pMid, pW = (g1 + h) / 2, h - g1 - 0.2
	Dress.box(F, "SidePassage", pMid, 1.35, 0.14, pW, 2.7, 0.04, { color = rgb(44, 46, 52) })

	-- 2층 창문 + 핫핑크 '강주희피아노' 현수막 + 하단 흑백 피아노 건반 띠(전화번호 제외)
	Dress.window(F, 1.45, 5.15, 7.6, 1.45, {
		frame = greenFrame,
		glass = greenGlass,
		cols = 4,
	})
	local bm, bw = 1.5, h - -3.0 - 0.15
	Dress.sign(F, bm, 6.22, 0.13, bw, 0.94, pink, {
		{
			text = "강주희피아노",
			color = WHITE,
			x = 0.42,
			y = 0.44,
			sx = 0.62,
			sy = 0.54,
			thick = 0.025,
		},
		{
			text = "입시반 · 성인반 · 1:1 개인과외",
			color = WHITE,
			x = 0.82,
			y = 0.44,
			sx = 0.28,
			sy = 0.24,
		},
	})
	-- 건반 흰 띠 + 용접 검은 건반
	Dress.box(F, "PianoWhiteBar", bm, 5.78, 0.15, bw, 0.2, 0.04, { color = WHITE })
	local keyParts: { BasePart } = {}
	local keyX = bm - bw / 2 + 0.18
	local keyIdx = 0
	while keyX < bm + bw / 2 - 0.16 do
		if keyIdx % 7 ~= 2 and keyIdx % 7 ~= 6 then
			table.insert(
				keyParts,
				Dress.box(F, "PianoKey", keyX, 5.83, 0.175, 0.075, 0.11, 0.02, dark)
			)
		end
		keyX += 0.16
		keyIdx += 1
	end
	if #keyParts >= 2 then
		local keys = Dress.weld(keyParts, "PianoKeys", dark)
		keys.Parent = F.parent
	end

	-- 3층 창문
	Dress.window(F, -0.45, 8.45, 3.2, 1.5, { frame = greenFrame, glass = greenGlass, cols = 3 })
	Dress.window(F, 3.65, 8.45, 3.2, 1.5, { frame = greenFrame, glass = greenGlass, cols = 3 })

	-- 측면·후면 창 및 파라펫
	for _, v in { 5.2, 8.45 } do
		for _, f in { L, R } do
			for _, u in { -3.4, 2.8 } do
				Dress.window(f, u, v, 1.6, 1.2, { frame = greenFrame, glass = greenGlass })
			end
		end
		for _, u in { -3.0, 2.8 } do
			Dress.window(B, u, v, 1.8, 1.2, { frame = greenFrame, glass = greenGlass })
		end
	end
	Dress.parapet(b, TOP, 0.45, stone, rgb(76, 78, 82))
end

-- 113 강한영어 · 손주연헤어 · 정수학/MENSA KOREA: 따뜻한 베이지 석재(사선 V홈 줄눈) 3층,
-- 1층 왼쪽 돌쌓기 벽 + 파란 현관문('강한영어')·오른쪽 '손주연헤어' 유리 전면, 3층 왼쪽 철제 난간.
-- 근거: S5gLlzSrsXd7Q8slrsJs9g(353°) · ZryAbn557sxabN9TGTsprA(353°)
SouthRoadNorth["강남1길 113"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.25, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(198, 186, 172), family = "granite_panel" }
	local cream: Dress.Look = { color = rgb(234, 230, 222), family = "granite_panel" }
	local rustic: Dress.Look = { color = rgb(192, 178, 154), material = Enum.Material.Sandstone }
	local blueDoor: Dress.Look = { color = rgb(44, 62, 84), material = METAL }
	local frame, glass = rgb(224, 224, 222), rgb(72, 92, 98)
	local door = b.doorU or -0.25
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	-- 상층 본체 + 베이지 석재 가로 줄눈 + 정면 특징 사선(45°) V홈 줄눈
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	for _, f in { L, R, B } do
		joints(f, 3.6, TOP - 0.2, 0.9, 1.5, rgb(154, 144, 132))
	end
	-- 정면 사선 홈(건물 외곽 [uMin..uMax]×[vMin..vMax] 안에 정확히 잘라 용접)
	local grooveLook: Dress.Look = { color = rgb(156, 146, 134) }
	local grooves: { BasePart } = {}
	local ang = math.rad(38)
	local dx, dy = math.sin(ang), math.cos(ang)
	local uMin, uMax, vMin, vMax = -h + 0.12, h - 0.12, 3.56, TOP - 0.14
	for i = -4, 6 do
		local u0, v0 = i * 1.85, 6.9
		-- 매개변수선 (u0 + t*dx, v0 + t*dy) 를 사각형에 클리핑
		local t0, t1 = -1e6, 1e6
		local tu0, tu1 = (uMin - u0) / dx, (uMax - u0) / dx
		t0, t1 = math.max(t0, math.min(tu0, tu1)), math.min(t1, math.max(tu0, tu1))
		local tv0, tv1 = (vMin - v0) / dy, (vMax - v0) / dy
		t0, t1 = math.max(t0, math.min(tv0, tv1)), math.min(t1, math.max(tv0, tv1))
		if t1 - t0 > 0.35 then
			local tm = (t0 + t1) * 0.5
			local g = Dress.box(
				F,
				"DiagGroove",
				u0 + tm * dx,
				v0 + tm * dy,
				0.008,
				0.032,
				t1 - t0,
				0.014,
				grooveLook
			)
			g.CFrame *= CFrame.Angles(0, 0, -ang)
			table.insert(grooves, g)
		end
	end
	if #grooves >= 2 then
		local diag = Dress.weld(grooves, "DiagonalGrooves", grooveLook)
		diag.Parent = F.parent
	end
	-- 정면 층간 띠
	for _, v in { 3.48, 6.9, TOP - 0.08 } do
		Dress.box(F, "Band", 0, v, 0.03, b.W + 0.08, 0.1, 0.08, cream)
	end

	-- 1층 외벽(왼쪽→오른쪽: 강한영어 파란 출입문 door=-0.25 + 오른쪽 손주연헤어 통유리)
	local s0, s1 = 1.25, h - 0.25
	Dress.wall(F, "Wall1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = s0, u1 = s1, v0 = 0.08, v1 = 2.52 },
	})
	addFrontColliders(F, -h, math.min(-h + 12.0, h), door, 2.55, stone)
	for _, f in { L, R, B } do
		Dress.wall(f, "Wall1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 상단 크림 석재 파시아 띠: 왼쪽 '검증된 실력 강영한 원장 직접 강의' / 오른쪽 '손주연헤어'
	Dress.box(F, "FasciaBand", 0, 3.04, 0.18, b.W + 0.16, 0.72, 0.24, cream)
	Dress.sign(F, -2.75, 3.04, 0.32, 5.8, 0.6, cream.color, {
		{
			text = "검증된 실력",
			color = rgb(94, 88, 52),
			x = 0.18,
			y = 0.24,
			sx = 0.28,
			sy = 0.24,
		},
		{
			text = "강영한 원장 직접 강의",
			color = rgb(78, 74, 46),
			y = 0.66,
			sx = 0.9,
			sy = 0.46,
			thick = 0.022,
		},
	})
	Dress.sign(F, (s0 + s1) / 2, 3.04, 0.32, s1 - s0 - 0.2, 0.62, nil, {
		{ text = "손주연헤어", color = rgb(44, 42, 42), sy = 0.76, thick = 0.03 },
	})

	-- 1층 왼쪽: 계단실 어두운 통로 + 붉은 2F 표지 + 낮은 목재 데크 + 돌쌓기 벽('강한영어')
	Dress.box(F, "StairRecess", -h + 0.8, 1.34, 0.14, 1.45, 2.6, 0.04, { color = rgb(36, 38, 42) })
	Dress.box(F, "LeftPorch", -h + 0.85, 0.07, 0.62, 2.2, 0.14, 1.15, {
		color = rgb(118, 86, 62),
		material = WOOD,
	}, true)
	Dress.sign(F, -h + 1.48, 1.25, 0.2, 0.42, 1.45, rgb(166, 38, 44), {
		{ text = "2F", color = rgb(246, 224, 160), y = 0.22, sy = 0.24, thick = 0.02 },
	})
	local st0, st1 = -4.45, door - 0.95
	local stm, stw = (st0 + st1) / 2, st1 - st0
	Dress.box(F, "RusticStone", stm, 1.34, 0.17, stw, 2.62, 0.08, rustic)
	for v = 0.35, 2.45, 0.28 do
		Dress.box(F, "StoneCourse", stm, v, 0.215, stw, 0.016, 0.01, { color = rgb(148, 136, 114) })
	end
	Dress.sign(F, stm, 1.98, 0.23, 2.25, 0.56, nil, {
		{
			text = '<font color="#486832">강한</font><font color="#746232">영어</font>',
			color = rgb(72, 96, 48),
			sy = 0.84,
			thick = 0.03,
		},
	})
	-- 강한영어 출입문(door=-0.25) 파란 문틀(통과 개방 유지)
	for _, du in { -0.98, 0.98 } do
		Dress.box(F, "DoorJamb", door + du, 1.28, 0.19, 0.1, 2.54, 0.1, blueDoor)
	end
	Dress.box(F, "DoorHead", door, 2.54, 0.19, 2.06, 0.14, 0.1, blueDoor)
	Dress.plate(F, 0.96, "113")

	-- 1층 오른쪽: 손주연헤어 통유리 + 작은 화분 2개
	glazing(F, s0, s1, 0.08, 2.52, 4, rgb(44, 46, 50), rgb(52, 62, 60), false)
	Dress.sign(F, s0 + 1.55, 1.42, 0.2, 0.52, 1.4, nil, {
		{ text = "손\n주\n연\n헤\n어", color = rgb(230, 232, 230), sy = 0.88 },
	})
	for i = 0, 1 do
		local pu = s1 - 0.55 - i * 0.55
		Dress.box(F, "PlanterPot", pu, 0.24, 0.44, 0.36, 0.44, 0.36, {
			color = rgb(164, 154, 140),
			material = Enum.Material.Sandstone,
		})
		Dress.box(F, "PlanterLeaf", pu, 0.62, 0.44, 0.42, 0.42, 0.42, {
			color = rgb(72, 114, 52),
			material = Enum.Material.LeafyGrass,
		})
	end

	-- 2층 창문 2개('정수학' / 'MENSA KOREA', 전화번호 제외) + 우측 작은 세로 창
	Dress.window(F, -2.85, 5.25, 2.85, 1.48, { frame = frame, glass = glass, cols = 3 })
	Dress.sign(F, -2.85, 5.25, 0.11, 2.68, 1.32, WHITE, {
		{
			text = "정 수학",
			color = rgb(196, 44, 48),
			x = 0.42,
			sx = 0.52,
			sy = 0.56,
			thick = 0.025,
		},
		{ text = "MENSA\nKOREA", color = rgb(162, 42, 48), x = 0.82, sx = 0.26, sy = 0.46 },
	})
	Dress.window(F, 2.15, 5.25, 3.05, 1.48, { frame = frame, glass = glass, cols = 3 })
	Dress.sign(F, 2.15, 5.25, 0.11, 2.88, 1.32, WHITE, {
		{
			text = "정\n수학",
			color = rgb(196, 44, 48),
			x = 0.24,
			sx = 0.34,
			sy = 0.56,
			thick = 0.02,
		},
		{ text = "MENSA\nKOREA", color = rgb(162, 42, 48), x = 0.76, sx = 0.34, sy = 0.46 },
	})
	Dress.window(F, 4.95, 5.42, 0.72, 1.05, { frame = frame, glass = glass, cols = 1 })

	-- 3층 창문 + 왼쪽 철제 발코니 난간
	Dress.window(F, -2.65, 8.6, 3.4, 1.6, { frame = frame, glass = glass, cols = 3 })
	julietRail(F, -2.65, 7.72, 3.7, 0.86)
	Dress.window(F, 2.35, 8.6, 2.8, 1.55, { frame = frame, glass = glass, cols = 3 })

	-- 측면·후면 창 및 파라펫
	for _, v in { 5.25, 8.55 } do
		for _, f in { L, R } do
			for _, u in { -3.0, 2.6 } do
				Dress.window(f, u, v, 1.5, 1.2, { frame = frame, glass = glass })
			end
		end
		for _, u in { -2.8, 2.8 } do
			Dress.window(B, u, v, 1.7, 1.2, { frame = frame, glass = glass })
		end
	end
	Dress.parapet(b, TOP, 0.45, stone, rgb(92, 88, 84))
end

-- 115 합기도선무관 안동본관: 짙은 흑회색 석재 외벽 + 2~3층 대형 청색 반사 유리 커튼월 +
-- 왼쪽 계단실 흰 금속 캐노피 + 1층 넓은 흰 간판('합기도선무관 안동본관').
-- 근거: 7K3QRcFGmrjrTqOLRMSR-g(353°) · oUcolWI8DmF6IO9xTaHdNQ(353°)
SouthRoadNorth["강남1길 115"] = function(model: Model)
	-- RoadviewShops 에 noSign=true 로 등록되어 Storefront_1 이 없으므로 임시 마커를 넣어
	-- Dress.open 이 지면 기준(base=0)과 남향 정면을 정확히 잡게 한다(open 안에서 즉시 정리됨).
	local body = model:FindFirstChild("Body")
	if
		body
		and body:IsA("BasePart")
		and not model:FindFirstChild("Storefront_1")
		and not model:FindFirstChild("ShellFrontHeader")
	then
		local marker = Instance.new("Part")
		marker.Name = "Storefront_1"
		marker.Anchored = true
		marker.Size = Vector3.new(1, 1, 1)
		marker.CFrame = body.CFrame * CFrame.new(0, 0, body.Size.Z * 0.5)
		marker.Parent = model
	end
	local b = Dress.open(model, { everything = true, noRoofGear = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local blackStone: Dress.Look = { color = rgb(44, 46, 52), family = "slate_stone" }
	local sideStone: Dress.Look = { color = rgb(88, 90, 96), family = "granite_panel" }
	local silver: Dress.Look = { color = rgb(224, 228, 232), material = METAL }
	local darkMetal: Dress.Look = { color = rgb(36, 38, 44), material = METAL }

	-- 본체(1~3층 흑회색 석재, 측면은 회색 석재)
	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, blackStone)
	for _, f in { L, R, B } do
		Dress.box(f, "SideSkin", 0, TOP / 2, 0.02, f.width, TOP, 0.04, sideStone)
		joints(f, 1.0, TOP - 0.2, 0.9, 1.6, rgb(64, 66, 72))
	end
	joints(F, 3.6, TOP - 0.2, 0.95, 1.5, rgb(28, 30, 34))

	-- 2~3층 대형 청색 반사 유리 커튼월(5×4 검은 멀리언)
	local cw0, cw1 = -3.75, 4.95
	local cwm, cww = (cw0 + cw1) / 2, cw1 - cw0
	Dress.box(F, "CurtainGlass", cwm, 6.82, 0.08, cww, 6.15, 0.06, {
		color = rgb(62, 108, 156),
		reflect = 0.28,
	})
	for i = 0, 5 do
		Dress.box(F, "CurtainBar", cw0 + cww * i / 5, 6.82, 0.13, 0.075, 6.22, 0.08, darkMetal)
	end
	for j = 0, 4 do
		Dress.box(F, "CurtainBar", cwm, 3.74 + j * 1.54, 0.13, cww + 0.08, 0.075, 0.08, darkMetal)
	end

	-- 왼쪽(서) 계단실 돌출부 + 밝은 흰/은색 1층 입구 캐노피 + 주소판 115
	local canopyU = -h + 1.05
	Dress.box(F, "StairDoor", canopyU, 1.35, 0.06, 1.65, 2.55, 0.04, {
		color = rgb(48, 56, 64),
		reflect = 0.14,
	})
	Dress.box(F, "EntryCanopyRoof", canopyU, 2.66, 0.56, 2.15, 0.16, 1.05, silver)
	for _, du in { -0.95, 0.95 } do
		Dress.box(F, "CanopyPost", canopyU + du, 1.34, 0.98, 0.07, 2.62, 0.07, silver, true)
	end
	Dress.plate(F, -4.02, "115")

	-- 1층 합기도선무관 안동본관 흰 간판 + 어두운 통유리 전면 + 도장 문구(전화번호·상표 로고 제외)
	local d0, d1 = -3.82, 5.1
	local dm, dw = (d0 + d1) / 2, d1 - d0
	Dress.box(F, "SignCase", dm, 3.16, 0.18, dw + 0.1, 0.94, 0.2, { color = rgb(216, 218, 222) })
	Dress.sign(F, dm, 3.16, 0.3, dw, 0.86, WHITE, {
		{ text = "●", color = rgb(204, 42, 44), x = 0.06, sx = 0.08, sy = 0.56 },
		{
			text = '<font color="#D22E34">합기도</font><font color="#1E3C8C">선무관</font> <font color="#222428">안동본관</font>',
			color = INK,
			x = 0.5,
			sx = 0.78,
			sy = 0.64,
			thick = 0.03,
		},
		{ text = "○", color = rgb(52, 56, 62), x = 0.94, sx = 0.08, sy = 0.56 },
	})
	glazing(F, d0, d1, 0.08, 2.64, 5, INK, rgb(32, 38, 42), true)
	-- 상단 띠('선무관 수련실') + 하단 흰 띠('호신술 · 낙법 · 무기술 · 선법 · 발차기')
	Dress.sign(F, dm - 1.5, 2.18, 0.2, 2.2, 0.42, nil, {
		{ text = "선무관 수련실", color = rgb(236, 232, 186), sy = 0.74 },
	})
	Dress.sign(F, dm - 1.5, 0.96, 0.2, 1.45, 1.15, WHITE, {
		{ text = "합기도\n전문도장", color = INK, sy = 0.58, thick = 0.02 },
	})
	Dress.sign(F, dm + 2.0, 1.32, 0.2, 4.4, 0.32, rgb(238, 238, 240), {
		{
			text = "호신술  ·  낙법  ·  무기술  ·  선법  ·  발차기",
			color = INK,
			sy = 0.68,
		},
	})
	-- 1층 유리 왼쪽 작은 나무 벤치
	Dress.box(F, "DojangBench", d0 + 0.55, 0.38, 0.42, 1.1, 0.08, 0.36, {
		color = rgb(138, 96, 58),
		material = WOOD,
	}, true)
	for _, du in { -0.42, 0.42 } do
		Dress.box(F, "BenchLeg", d0 + 0.55 + du, 0.19, 0.42, 0.07, 0.36, 0.32, darkMetal)
	end

	-- 측면·후면 창 및 파라펫
	for _, v in { 5.2, 8.4 } do
		for _, f in { L, R } do
			for _, u in { -3.0, 2.6 } do
				Dress.window(f, u, v, 1.4, 1.2, { frame = INK, glass = rgb(58, 86, 108), w = 0.04 })
			end
		end
		for _, u in { -2.8, 2.8 } do
			Dress.window(B, u, v, 1.6, 1.2, { frame = INK, glass = rgb(58, 86, 108), w = 0.04 })
		end
	end
	Dress.parapet(b, TOP, 0.48, blackStone, rgb(32, 34, 38))
end

-- 119 운동화 이불세탁 · 휴 Hair Salon: 강남1길 × 강남8길 모서리 회백색 화강석 3층.
-- RoadviewShops 에 quarterTurn=1 이 걸려 b.front 는 동쪽(강남8길)을 향하고,
-- 강남1길 쪽 남쪽 면은 faceToward 로 찾아 정확히 배치한다.
-- 근거: oUcolWI8DmF6IO9xTaHdNQ(353°) · fVlVVFkkW0dNh_XP4msX5Q(353°) · fFKFaJRXhPtqFTO7od5Eew(353°)
SouthRoadNorth["강남1길 119"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -3.4, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남1길, 폭 12.6m)
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- 동(강남8길, b.front, 폭 12.2m)
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local sw, ew, TOP = S.width, E.width, 10.6
	local sh, eh = sw / 2, ew / 2
	local stone: Dress.Look = { color = rgb(206, 206, 208), family = "granite_panel" }
	local charcoal: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local frame, greenGlass = rgb(58, 66, 68), rgb(82, 118, 114)
	local hasDoor = b.doorU ~= nil
	local door = b.doorU or -3.4
	if hasDoor then
		clearDoorAisle(model, b.front, door)
		sealRoomFillers(b, 3.4, stone)
	end

	-- 상층 본체(2~3층) + 줄눈
	Dress.mass(S, "Body", -sh, sh, 3.4, TOP, 0, ew, stone)
	for _, f in { S, E, W, N } do
		joints(f, 3.6, TOP - 0.15, 0.85, 1.45, rgb(160, 160, 164))
	end

	-- 1층 외벽: 동쪽(E == b.front)은 휴 헤어 출입문 개방 유지, 남쪽(S)은 세탁·헤어 쇼윈도
	if hasDoor and E == b.front then
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone, {
			{ u0 = -eh + 0.35, u1 = door - 0.95, v0 = 0.08, v1 = 2.52 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
			{ u0 = door + 0.95, u1 = -0.35, v0 = 0.08, v1 = 2.52 },
		})
		addFrontColliders(E, -eh, math.min(-eh + 12.0, eh), door, 2.55, stone)
	else
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone)
	end
	for _, f in { S, W, N } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.14, stone)
	end

	-- 남쪽 면(강남1길) 1층 왼쪽: '운동화 이불세탁'(전화번호·URL 제외)
	local l0, l1 = -sh + 0.35, -0.32
	local lm, lw = (l0 + l1) / 2, l1 - l0
	glazing(S, l0, l1, 0.08, 2.48, 3, rgb(48, 52, 56), rgb(44, 52, 56), true)
	Dress.box(S, "LaundryCase", lm, 3.12, 0.2, lw + 0.08, 1.18, 0.2, { color = rgb(222, 224, 228) })
	Dress.sign(S, lm, 3.12, 0.32, lw, 1.1, WHITE, {
		{
			text = '<font color="#D63A2E">운동화</font> <font color="#2A8C64">이불세탁</font>',
			color = INK,
			y = 0.46,
			sx = 0.9,
			sy = 0.56,
			thick = 0.028,
		},
		{ text = "정하점", color = rgb(78, 82, 86), x = 0.86, y = 0.84, sx = 0.2, sy = 0.18 },
	})
	Dress.sign(S, lm, 2.22, 0.2, lw - 0.1, 0.36, rgb(168, 34, 42), {
		{
			text = "운동화 · 이불 · 어린이집 이불 단독세탁",
			color = WHITE,
			sy = 0.64,
		},
	})
	Dress.sign(S, lm - 0.9, 1.18, 0.2, 2.1, 0.34, rgb(28, 86, 134), {
		{ text = "운동화 이불세탁", color = WHITE, sy = 0.7 },
	})
	-- 중앙 기둥 주소판 119
	Dress.plate(S, 0.02, "119")

	-- 남쪽 면 1층 오른쪽: '휴 Hair Salon'(전화번호 제외)
	local r0, r1 = 0.38, sh - 0.2
	local rm, rw = (r0 + r1) / 2, r1 - r0
	glazing(S, r0, r1, 0.08, 2.48, 3, INK, rgb(34, 38, 42), true)
	Dress.box(S, "SalonStep", rm, 0.06, 0.24, rw + 0.16, 0.12, 0.42, {
		color = rgb(144, 144, 146),
		material = Enum.Material.Concrete,
	}, true)
	Dress.box(S, "SalonCase", rm, 3.12, 0.2, rw + 0.12, 1.18, 0.2, charcoal)
	Dress.sign(S, rm, 3.12, 0.32, rw, 1.1, rgb(42, 44, 48), {
		{ text = "휴", color = rgb(232, 232, 236), x = 0.28, sx = 0.32, sy = 0.72, thick = 0.03 },
		{ text = "Hair Salon", color = rgb(216, 218, 222), x = 0.68, sx = 0.54, sy = 0.36 },
	})
	Dress.sign(S, rm + 0.9, 1.48, 0.2, 1.25, 0.58, nil, {
		{ text = "휴 헤어", color = rgb(210, 212, 216), sy = 0.72 },
	})

	-- 동쪽 면(강남8길, b.front): 남쪽 모서리 '휴 Hair Salon' 연결 간판 + 통과 출입문(door=-3.4)
	if hasDoor and E == b.front then
		glazing(E, -eh + 0.35, door - 0.95, 0.08, 2.5, 1, INK, rgb(42, 48, 52), false)
		glazing(E, door + 0.95, -0.35, 0.08, 2.5, 2, INK, rgb(42, 48, 52), false)
	else
		glazing(E, -eh + 0.35, -0.35, 0.08, 2.5, 3, INK, rgb(42, 48, 52), true)
	end
	local em, ewShop = (-eh - 0.3) / 2, -0.3 - -eh
	Dress.box(E, "EastSalonCase", em, 3.12, 0.2, ewShop + 0.12, 1.18, 0.2, charcoal)
	Dress.sign(E, em, 3.12, 0.32, ewShop - 0.1, 1.1, rgb(42, 44, 48), {
		{ text = "휴", color = rgb(232, 232, 236), x = 0.28, sx = 0.3, sy = 0.72, thick = 0.03 },
		{ text = "Hair Salon", color = rgb(216, 218, 222), x = 0.68, sx = 0.54, sy = 0.36 },
	})
	Dress.blade(E, -eh + 0.24, 4.45, 0.55, 0.55, rgb(40, 42, 46), {
		{ text = "휴\n헤어", color = WHITE, sy = 0.76 },
	})
	-- 동쪽 북반부 주거 현관
	Dress.box(E, "SideEntry", 2.8, 1.3, 0.14, 1.6, 2.4, 0.04, {
		color = rgb(62, 68, 72),
		reflect = 0.12,
	})

	-- 2~3층 창문(남쪽 2층 3칸 녹색 띠창 2개 + 3층 철제 발코니 난간 2개)
	Dress.window(S, -3.15, 5.15, 4.8, 1.48, { frame = frame, glass = greenGlass, cols = 3 })
	Dress.window(S, 3.15, 5.15, 4.8, 1.48, { frame = frame, glass = greenGlass, cols = 3 })
	Dress.window(S, -3.15, 8.45, 3.4, 1.55, { frame = frame, glass = greenGlass, cols = 3 })
	julietRail(S, -3.15, 7.6, 3.7, 0.85)
	Dress.window(S, 3.15, 8.45, 3.4, 1.55, { frame = frame, glass = greenGlass, cols = 3 })
	julietRail(S, 3.15, 7.6, 3.7, 0.85)

	for _, v in { 5.15, 8.45 } do
		Dress.window(E, -3.1, v, 3.6, 1.45, { frame = frame, glass = greenGlass, cols = 3 })
		Dress.window(E, 2.8, v, 2.8, 1.45, { frame = frame, glass = greenGlass, cols = 2 })
		for _, f in { W, N } do
			for _, u in { -3.0, 2.8 } do
				Dress.window(f, u, v, 1.6, 1.25, { frame = frame, glass = greenGlass })
			end
		end
	end
	Dress.parapet(b, TOP, 0.45, stone, rgb(76, 78, 84))
end

-- 123 CU 편의점: 강남1길 × 강남8길 북동 모서리 연회색 석재 3층(서쪽 강남8길 면은 갈색 벽돌),
-- 1층 보라+라임색 CU 감싸기 간판 + 남서 모서리 출입문 + 점포 앞 음료 상자·안전고깔.
-- 근거: fFKFaJRXhPtqFTO7od5Eew(353°) · MmpngJNHMmcvoA_MmTavCQ(353°)
SouthRoadNorth["강남1길 123"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -6.2, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.6
	local stone: Dress.Look = { color = rgb(196, 198, 202), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(146, 106, 84), material = Enum.Material.Brick }
	local purple = rgb(104, 62, 162)
	local lime = rgb(142, 206, 58)
	local frame, glass = rgb(52, 56, 62), rgb(64, 82, 92)
	local door = b.doorU or -6.2
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	-- 상층 본체 + 서쪽(강남8길) 갈색 벽돌 외장
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(L, "WestBrick", 0, (3.4 + TOP) / 2, 0.025, b.D, TOP - 3.4, 0.05, brick)
	for _, f in { F, R, B } do
		joints(f, 3.6, TOP - 0.15, 0.85, 1.5, rgb(150, 152, 156))
	end

	-- 1층 외벽: 서쪽 모서리 CU 출입문(door=-6.2) + 12m 실내 통유리(-5.25..+3.45)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 3.45, v0 = 0.12, v1 = 2.48 },
	})
	addFrontColliders(F, -h, -h + 12.0, door, 2.55, stone)
	Dress.wall(L, "WestBrick1F", -k, k, 0, 3.4, 0.14, brick)
	for _, f in { R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 CU 통유리(실내 mart 가 비치는 투과 구간 + 오른쪽 보조 쇼윈도) + 흰 서리 띠('CU')
	glazing(F, door + 0.95, 3.45, 0.12, 2.48, 5, rgb(92, 96, 102), rgb(92, 112, 122), false)
	glazing(F, 3.65, 5.75, 0.12, 2.48, 2, rgb(92, 96, 102), rgb(62, 74, 82), true)
	Dress.sign(F, -1.0, 1.15, 0.2, 8.2, 0.34, rgb(238, 240, 242), {
		{ text = "CU", color = purple, x = 0.18, sx = 0.14, sy = 0.74, thick = 0.025 },
		{ text = "CU", color = purple, x = 0.5, sx = 0.14, sy = 0.74, thick = 0.025 },
		{ text = "CU", color = purple, x = 0.82, sx = 0.14, sy = 0.74, thick = 0.025 },
	})
	-- 오른쪽 계단실 출입문
	Dress.box(F, "StairEntry", 7.1, 1.3, 0.14, 1.7, 2.5, 0.04, {
		color = rgb(48, 54, 62),
		reflect = 0.12,
	})
	Dress.plate(F, -7.55, "123")

	-- 보라 + 라임색 CU 감싸기 간판(남쪽 + 서쪽 강남8길 모서리)
	local s0, s1 = -h - 0.12, 5.95
	local sm, sw = (s0 + s1) / 2, s1 - s0
	Dress.box(F, "CUPurple", sm, 3.04, 0.24, sw, 0.88, 0.24, { color = purple })
	Dress.box(F, "CULime", sm - 0.8, 2.9, 0.37, sw - 2.4, 0.32, 0.06, { color = lime })
	Dress.sign(F, -h + 0.95, 3.06, 0.38, 1.65, 0.74, purple, {
		{
			text = "CU",
			color = WHITE,
			sy = 0.76,
			stroke = lime,
			thick = 0.03,
		},
	})
	-- 서쪽(L, 강남8길) 연결 간판 + 측면 유리창
	local lw0, lw1 = k - 5.2, k + 0.12
	local lwm, lww = (lw0 + lw1) / 2, lw1 - lw0
	Dress.box(L, "CUPurpleW", lwm, 3.04, 0.24, lww, 0.88, 0.24, { color = purple })
	Dress.box(L, "CULimeW", lwm, 2.9, 0.37, lww - 0.6, 0.32, 0.06, { color = lime })
	Dress.sign(L, k - 0.95, 3.06, 0.38, 1.55, 0.74, purple, {
		{ text = "CU", color = WHITE, sy = 0.76, stroke = lime, thick = 0.03 },
	})
	glazing(L, k - 4.8, k - 0.4, 0.12, 2.48, 3, rgb(92, 96, 102), rgb(64, 78, 86), true)

	-- 점포 앞 실물 소품: 초록·보라 음료 상자 적재 + 주황 안전고깔(출입문 ±1.4m·보도 비침범)
	for i, c in { rgb(34, 118, 72), rgb(96, 58, 152) } do
		local cu = -4.25 + (i - 1) * 1.45
		Dress.box(F, "MilkCrate", cu, 0.26, 0.44, 0.42, 0.46, 0.36, { color = c }, true)
		if i == 1 then
			Dress.box(F, "MilkCrateTop", cu, 0.68, 0.44, 0.4, 0.38, 0.34, { color = c })
		end
	end
	for _, cu in { -7.7, -3.55 } do
		Dress.box(F, "StoreCone", cu, 0.32, 0.44, 0.24, 0.62, 0.24, {
			color = rgb(224, 76, 34),
		})
	end

	-- 2~3층 창문(큰 창 2개 + 중앙 작은 환기창) + 우측 배수관
	for _, v in { 5.35, 8.65 } do
		Dress.window(F, -4.15, v, 2.25, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, -0.7, v + 0.1, 0.75, 0.72, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.65, v, 2.35, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 6.75, v, 1.4, 1.35, { frame = frame, glass = glass, cols = 2 })
		for _, u in { -2.8, 2.4 } do
			Dress.window(L, u, v, 1.45, 1.25, { frame = frame, glass = glass, w = 0.05 })
			Dress.window(R, u, v, 1.45, 1.25, { frame = frame, glass = glass })
		end
		for _, u in { -4.4, 0, 4.4 } do
			Dress.window(B, u, v, 1.6, 1.25, { frame = frame, glass = glass })
		end
	end
	Dress.box(F, "DrainPipe", 5.85, 5.2, 0.12, 0.1, 9.8, 0.1, {
		color = rgb(62, 64, 68),
		material = METAL,
	})
	Dress.parapet(b, TOP, 0.45, stone, rgb(76, 78, 84))
end

-- 124 봄여름 호프/레스토랑: 강남1길 × 강남8길 남동 모서리 2층 상가.
-- 서쪽(강남8길, b.front) 면이 짙은 세로줄 숯갈색 주출입구('봄여름 호프/레스토랑' + 발광 '봄여름레스토랑' +
-- 통과 출입문 door=-3.0), 북쪽(강남1길) 면이 적갈색 벽돌 + 2층 파란 유리 띠창 + 1층 가로창·화단·실외기·돌출간판.
-- 근거: fFKFaJRXhPtqFTO7od5Eew(83°·173°) · MmpngJNHMmcvoA_MmTavCQ(173°)
SouthRoadNorth["강남1길 124"] = function(model: Model)
	-- doorAt=-3.0: ShopFloor([-5.7,+6.3]) 안에 놓이며 ShopPlan.enrich 의 ShopSeat(±0.8m)를 회피한다
	local b = Dress.open(model, { doorAt = -3.0, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N = faceToward(b, Vector3.new(0, 0, -1)) -- 북(강남1길, 폭 13.4m, +u=서쪽 모서리)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- 서(강남8길, b.front, 폭 12.6m, -u=북쪽 모서리)
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local nw, ww, TOP = N.width, W.width, 7.2
	local nh, wh = nw / 2, ww / 2
	local darkStone: Dress.Look = { color = rgb(78, 70, 64), family = "slate_stone" }
	local redBrick: Dress.Look = { color = rgb(146, 96, 80), material = Enum.Material.Brick }
	local darkWood: Dress.Look = { color = rgb(54, 40, 34), material = WOOD }
	local maroon = rgb(122, 34, 44)
	local frame, glass = rgb(54, 46, 44), rgb(52, 62, 68)
	local blueGlass = rgb(68, 108, 146)
	local door = b.doorU or -3.0
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, redBrick)

	-- 2층 본체(적갈색 벽돌 바탕 + 서쪽 주출입면 짙은 세로줄 숯갈색 외장)
	Dress.mass(N, "Body", -nh, nh, 3.4, TOP, 0, ww, redBrick)
	Dress.box(W, "WestDarkClad", 0, (3.4 + TOP) / 2, 0.03, ww, TOP - 3.4, 0.06, darkStone)
	for u = -wh + 0.55, wh - 0.4, 0.65 do
		Dress.box(W, "VertGroove", u, (3.4 + TOP) / 2, 0.064, 0.018, TOP - 3.4, 0.01, {
			color = rgb(54, 48, 44),
		})
	end

	-- 1층 외벽: 서쪽(W == b.front, 강남8길)은 '봄여름' 주출입문(door=-3.0)과 유리창 개방 유지
	local f0, f1 = -5.4, 2.2
	if W == b.front then
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, darkStone, {
			{ u0 = f0, u1 = door - 0.95, v0 = 0.12, v1 = 2.42 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = f1, v0 = 0.12, v1 = 2.42 },
		})
		addFrontColliders(W, r0, r1, door, 2.55, darkStone)
	else
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, darkStone)
	end
	for _, f in { N, S, E } do
		Dress.wall(f, "Brick1F", -f.width / 2, f.width / 2, 0, 3.4, 0.14, redBrick)
	end

	-- 서쪽 면(강남8길, b.front): '봄여름 호프/레스토랑' 사각 간판 + 발광 '봄여름레스토랑' 띠 + 목재 창살 전면
	local fm, fw = (f0 + f1) / 2, f1 - f0
	if W == b.front then
		glazing(W, f0, door - 0.95, 0.12, 2.42, 1, rgb(48, 34, 30), rgb(44, 36, 36), false)
		glazing(W, door + 0.95, f1, 0.12, 2.42, 3, rgb(48, 34, 30), rgb(44, 36, 36), false)
	else
		glazing(W, f0, f1, 0.12, 2.42, 4, rgb(48, 34, 30), rgb(44, 36, 36), true)
	end
	Dress.box(W, "TransomBox", fm, 2.66, 0.18, fw + 0.2, 0.42, 0.18, darkWood)
	Dress.sign(W, fm, 2.66, 0.29, fw - 0.2, 0.34, rgb(32, 26, 26), {
		{
			text = '<font color="#40C86C">봄여름</font><font color="#EC444C">레스토랑</font>',
			color = WHITE,
			sy = 0.82,
			thick = 0.025,
		},
	}, { lit = true })
	-- 상단 사각 짙은 간판('봄여름 호프 / 레스토랑', 전화번호·상표 로고 제외)
	Dress.box(W, "MainSignCase", fm + 0.2, 4.75, 0.2, 2.65, 2.05, 0.2, { color = rgb(46, 44, 48) })
	Dress.sign(W, fm + 0.2, 4.75, 0.32, 2.52, 1.92, rgb(56, 54, 58), {
		{
			text = '<font color="#C8503C">●</font> <font color="#58984C">●</font> <font color="#D69438">●</font>',
			color = WHITE,
			y = 0.22,
			sy = 0.16,
		},
		{ text = "봄여름", color = rgb(236, 232, 224), y = 0.54, sy = 0.38, thick = 0.028 },
		{ text = "호프 / 레스토랑", color = rgb(206, 202, 196), y = 0.82, sy = 0.16 },
	})
	Dress.window(W, 3.1, 5.85, 1.55, 0.42, { frame = frame, glass = glass, cols = 2, w = 0.06 })
	Dress.box(W, "HoursBoard", -5.88, 1.38, 0.18, 0.62, 0.9, 0.04, { color = rgb(222, 224, 228) })

	-- 북쪽 면(강남1길, +u = 서쪽 강남8길 모서리): 적갈색 벽돌 + 2층 파란 유리 띠창 +
	-- 1층 가로창('봄여름') + 낮은 벽돌 화단·관목 + 실외기 2대 + 북서 모서리 검은 돌출 간판 + 주소판 124
	Dress.window(N, 0.2, 5.15, 9.6, 1.55, { frame = frame, glass = blueGlass, cols = 6 })
	glazing(N, -3.2, 3.8, 1.15, 2.55, 4, rgb(48, 36, 32), rgb(48, 56, 62), true)
	Dress.sign(N, 0.3, 1.85, 0.2, 2.2, 0.52, nil, {
		{ text = "봄여름", color = rgb(236, 232, 224), sy = 0.8, thick = 0.025 },
	})
	-- 낮은 적갈색 벽돌 화단(w <= 0.56m: 강남1길 남측 보도 +7.55 와 0.19m 이상 이격) + 관목 + 실외기 2대
	Dress.box(N, "BrickPlanter", 0.4, 0.3, 0.32, 6.2, 0.6, 0.48, redBrick, true)
	for i = 0, 4 do
		Dress.box(N, "PlanterShrub", -2.1 + i * 1.25, 0.72, 0.34, 0.92, 0.56, 0.44, {
			color = if i % 2 == 0 then rgb(68, 108, 48) else rgb(84, 122, 54),
			material = Enum.Material.LeafyGrass,
		})
	end
	for _, au in { -4.4, -5.35 } do
		Dress.box(N, "ACUnit", au, 0.52, 0.34, 0.78, 0.62, 0.34, {
			color = rgb(226, 226, 222),
			material = METAL,
		}, true)
	end
	Dress.blade(N, nh - 0.35, 4.35, 0.65, 0.65, rgb(42, 40, 44), {
		{ text = "봄여름", color = WHITE, sy = 0.48, thick = 0.02 },
	})
	Dress.plate(N, nh - 0.85, "124")

	-- 남·동 측면 2층 창 + 남쪽 자주색 측면 어닝 및 파라펫
	Dress.awning(S, -1.2, 2.92, 5.4, 0.85, 0.34, maroon)
	for _, f in { S, E } do
		for _, u in { -2.8, 2.6 } do
			Dress.window(f, u, 5.15, 1.6, 1.3, { frame = frame, glass = glass })
		end
	end
	Dress.parapet(b, TOP, 0.42, redBrick, rgb(52, 48, 46))
end

return SouthRoadNorth
