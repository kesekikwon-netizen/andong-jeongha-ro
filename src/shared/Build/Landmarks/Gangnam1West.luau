--!strict
-- 강남1길 98-x 상가열(강남1길 96 서쪽: 98-6·98-10·98-12·98-14·98-16·98-18·98-22·98-24).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   VHmreWk2n-·2GW9abIQ4N·Rij2cWDn42·22q12Us2S2·NUzcnzak0i·gejxTprBCA·skADvkxtzT·
--   M42_EaujaI·taAruVMXFk·ZVxqtR9Lvz·4vEJuplKRc.
-- 전화번호·얼굴·상표 로고는 옮기지 않는다. 모든 실내 상가 출입문 통로와 가구 간격을 확보한다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local BRICK = Enum.Material.Brick
local WOOD = Enum.Material.WoodPlanks

local Gangnam1West = {}

-- 돌판·패널 격자 줄눈
local function joints(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	color: Color3,
	wOff: number?
)
	local w = wOff or 0.004
	local span = u1 - u0
	local mid = (u0 + u1) / 2
	for v = v0, v1, dv do
		Dress.box(f, "Joint", mid, v, w, span, 0.018, 0.012, { color = color })
	end
	local curU = u0 + du
	while curU < u1 - 0.2 do
		Dress.box(f, "Joint", curU, (v0 + v1) / 2, w, 0.018, v1 - v0, 0.012, { color = color })
		curU += du
	end
end

-- doorAt 으로 출입문을 옮긴 건물: 기존 키트 문 위치 기준으로 놓인 실내 가구가
-- 새 출입 통로(문 중심 ±1.25m, 안쪽 3.8m)를 가로막지 않도록 통로 안 가구만 정리한다.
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

-- 투명 유리창 뒤로 키트 전면 껍데기(ShellFrontPier*/ShellFrontHeader)가 비치지 않도록 제거하고
-- 출입문(±0.95m) 바깥 전면에 보이지 않는 충돌벽을 보완한다.
local function stripShellFront(model: Model, f: Dress.Face, width: number, doorU: number)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
	local h = width / 2
	for _, seg in { { -h, doorU - 0.95 }, { doorU + 0.95, h } } do
		if seg[2] - seg[1] > 0.05 then
			local c = Dress.box(
				f,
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
end

-- 용접된 난간/울타리(반복 살을 UnionOperation 1파트로 합침)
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
	local function addPiece(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addPiece(V(width, 0.06, 0.06), V(0, height - 0.04, 0))
	addPiece(V(width, 0.05, 0.05), V(0, 0.12, 0))
	local count = math.max(2, bars)
	for i = 0, count do
		local px = -width / 2 + width * i / count
		local bw = if i == 0 or i == count then 0.06 else 0.032
		addPiece(V(bw, height, bw), V(px, height / 2, 0))
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 기본 상가 유리창(틀 + 반투명/불투명 유리 + 세로 멀리언)
local function glazing(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	solid: boolean?,
	wOff: number?
)
	local mid, w = (u0 + u1) / 2, u1 - u0
	local cy, ch = (v0 + v1) / 2, v1 - v0
	local wz = wOff or 0.12
	if solid then
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.14 })
	else
		Dress.pane(f, mid, cy, w, ch, tint, 0.44)
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, cy, wz + 0.03, 0.06, ch, 0.07, flook)
	end
	for _, bv in { v0 + 0.03, v1 - 0.03 } do
		Dress.box(f, "ShopMullion", mid, bv, wz + 0.03, w, 0.06, 0.07, flook)
	end
end

-- 측면·후면 표준 창문 배치
local function sideWindows(faces: { Dress.Face }, levels: { number }, frame: Color3, glass: Color3)
	for _, f in faces do
		for _, lv in levels do
			for _, k in { -0.28, 0.24 } do
				Dress.window(f, f.width * k, lv, 1.35, 1.2, { frame = frame, glass = glass })
			end
		end
	end
end

-- 1) 강남1길 98-6: 회색 세로 골 징크 3층 + 좌측 우드/그린 포인트 탑, 1층 Tupperware, 2층 와이즈학원
Gangnam1West["강남1길 98-6"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.35 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -0.35
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local zinc: Dress.Look = { color = rgb(142, 146, 152), material = METAL }
	local zincRib: Dress.Look = { color = rgb(98, 102, 108), material = METAL }
	local woodWall: Dress.Look = { color = rgb(168, 128, 92), material = WOOD }
	local woodDark: Dress.Look = { color = rgb(66, 50, 42), material = WOOD }
	local sage: Dress.Look = { color = rgb(156, 168, 138), family = "granite_panel" }
	local ochre: Dress.Look = { color = rgb(192, 168, 128), family = "granite_panel" }
	local orangeAcc: Dress.Look = { color = rgb(208, 102, 58), material = METAL }
	local darkBase: Dress.Look = { color = rgb(58, 58, 62), family = "slate_stone" }
	local glassTint = rgb(58, 86, 84)
	local split = -2.85

	-- 본체(우측 징크 + 좌측 포인트 탑)
	Dress.mass(F, "BodyZinc", split, h, 3.4, TOP, 0, b.D, zinc)
	Dress.mass(F, "BodyLeftWood", -h, split, 3.4, 7.1, 0, b.D, woodWall)
	Dress.mass(F, "BodyLeftTop", -h, split, 7.1, TOP + 0.9, 0, b.D, sage)
	Dress.box(F, "TowerAccent", (-h + split) / 2, 9.5, 0.04, split + h, 1.8, 0.06, ochre)
	-- 1층 외벽(Tupperware 유리 + 우측 계단 입구)
	Dress.wall(F, "Base1F", split, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = -2.6, u1 = door - 0.95, v0 = 0.08, v1 = 2.5 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = 2.55, u1 = 4.35, v0 = 0.05, v1 = 2.45 },
	})
	Dress.box(F, "LeftBaseWood", (-h + split) / 2, 1.7, 0.08, split + h, 3.4, 0.16, woodDark)
	for _, f in { L, R, B } do
		Dress.wall(f, "SideBase", -f.width / 2, f.width / 2, 0, 3.4, 0.12, darkBase)
	end

	-- 징크 세로 이음매 리브(F)
	local ribU = split + 0.35
	while ribU < h - 0.15 do
		Dress.box(F, "ZincRib", ribU, (3.4 + TOP) / 2, 0.025, 0.03, TOP - 3.4, 0.05, zincRib)
		ribU += 0.55
	end
	-- 우측 계단실 창 옆 주황 포인트 띠
	Dress.box(F, "OrangeBand", 2.25, 7.0, 0.04, 0.52, 4.4, 0.06, orangeAcc)

	-- 1층 Tupperware 쇼윈도 + 흰 간판 + 우측 계단실 유리문
	glazing(F, -2.6, door - 0.95, 0.08, 2.5, 2, INK, rgb(44, 60, 58), false, 0.06)
	Dress.sign(F, -1.9, 1.35, 0.14, 0.85, 0.42, nil, {
		{ text = "타파웨어", color = WHITE, sy = 0.72 },
	})
	Dress.box(F, "StairDoor", 3.45, 1.25, 0.06, 1.75, 2.38, 0.04, {
		color = rgb(38, 48, 50),
		reflect = 0.14,
	})
	Dress.box(F, "SignCase1F", -0.45, 3.12, 0.22, 4.4, 0.86, 0.2, {
		color = rgb(214, 216, 218),
		material = METAL,
	})
	Dress.sign(F, -0.45, 3.12, 0.34, 4.3, 0.78, rgb(244, 244, 242), {
		{ text = "Tupperware", color = INK, sy = 0.68, thick = 0.03 },
	})

	-- 2층 와이즈학원 짙은 가로 간판(전화번호 제외) + 창문
	Dress.box(F, "WiseBar", -0.35, 6.72, 0.16, 5.2, 0.78, 0.18, { color = rgb(40, 42, 46) })
	Dress.sign(F, -0.35, 6.72, 0.27, 5.0, 0.7, nil, {
		{
			text = '<font color="#E47A38">W</font> 와이즈학원',
			color = WHITE,
			sy = 0.76,
			thick = 0.025,
		},
	})
	for _, lv in { 5.15, 8.65 } do
		Dress.window(F, -0.35, lv, 3.3, 1.55, { frame = INK, glass = glassTint, cols = 3 })
		Dress.window(F, 3.35, lv, 1.55, 1.55, { frame = INK, glass = glassTint, cols = 2 })
		Dress.window(F, -4.3, lv, 1.65, 1.45, { frame = INK, glass = glassTint, cols = 2 })
	end

	-- 앞마당 붉은 벽돌 포장과 우측 벤치·화분(문 통로 u=-0.35 회피), 좌측 독립 지주 간판
	Dress.box(F, "BrickApron", 0, 0.04, 1.35, b.W, 0.06, 2.7, {
		color = rgb(138, 92, 74),
		material = BRICK,
	})
	Dress.box(F, "Bench", 3.35, 0.42, 1.6, 1.6, 0.08, 0.46, woodDark, true)
	for _, pu in { 1.4, 2.2, 4.5 } do
		Dress.box(F, "Pot", pu, 0.22, 1.9, 0.36, 0.36, 0.36, {
			color = rgb(154, 82, 58),
			material = BRICK,
		})
		Dress.box(F, "PotPlant", pu, 0.6, 1.9, 0.44, 0.54, 0.44, {
			color = rgb(72, 114, 54),
			material = Enum.Material.LeafyGrass,
		})
	end
	Dress.box(F, "PylonSign", -5.25, 1.1, 2.0, 0.56, 1.85, 0.16, {
		color = rgb(58, 44, 38),
		material = METAL,
	}, true)
	Dress.sign(F, -5.25, 1.3, 2.1, 0.48, 1.15, nil, {
		{ text = "와이즈\n학원", color = WHITE, sy = 0.72, thick = 0.02 },
	})

	sideWindows({ L, R, B }, { 5.2, 8.6 }, INK, glassTint)
	Dress.parapet(b, TOP, 0.45, zinc, rgb(76, 80, 86))
	Dress.plate(F, 4.95, "98-6")
end

-- 2) 강남1길 98-10: 밝은 크림 2층 + 좌측 짙은 회색 계단실 탑 + 옥상 푸른 유리 온실 + 주황 어닝(타코비·아이스크림·잉글리시아이)
Gangnam1West["강남1길 98-10"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.55 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local door = b.doorU or -0.55
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local cream: Dress.Look = { color = rgb(236, 234, 228), family = "dryvit" }
	local towerGrey: Dress.Look = { color = rgb(120, 124, 128), family = "granite_panel" }
	local steelBlue: Dress.Look = { color = rgb(62, 114, 174), material = METAL }
	local sunGlass: Dress.Look = { color = rgb(76, 146, 206), reflect = 0.3 }
	local split = -3.25

	-- 본체(2층 크림) + 좌측 계단실 탑(높이 9.0m) + 3층 푸른 유리 선룸
	Dress.mass(F, "Body", split, h, 3.4, TOP, 0, b.D, cream)
	Dress.mass(F, "StairTower", -h, split, 3.4, 9.0, 0, b.D, towerGrey)
	Dress.wall(F, "Tower1F", -h, split, 0, 3.4, 0.18, towerGrey, {
		{ u0 = -5.15, u1 = -3.65, v0 = 0.02, v1 = 2.45 },
	})
	Dress.wall(F, "Cream1F", split, h, 0, 3.4, 0.16, cream, {
		{ u0 = -3.05, u1 = door - 0.95, v0 = 0.05, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = 0.75, u1 = 5.45, v0 = 0.05, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, cream)
	end

	-- 좌측 계단실 탑: 5단 좁은 가로 띠창 + 1층 입구와 하늘색 '잉글리시아이' 소형 간판
	Dress.box(F, "TowerDoor", -4.4, 1.24, 0.05, 1.45, 2.38, 0.04, {
		color = rgb(36, 44, 48),
		reflect = 0.14,
	})
	Dress.sign(F, -4.4, 2.75, 0.24, 1.9, 0.42, rgb(74, 184, 224), {
		{ text = "잉글리시아이", color = WHITE, sy = 0.74, thick = 0.02 },
	})
	for i = 0, 4 do
		Dress.window(F, -4.45, 3.9 + i * 0.98, 1.75, 0.36, {
			frame = WHITE,
			glass = rgb(72, 118, 146),
			cols = 1,
		})
	end

	-- 1층 좌측 타코비 타코야끼 + 우측 아이스크림 할인매장 + 주황 어닝
	glazing(F, -3.05, door - 0.95, 0.05, 2.48, 2, INK, rgb(56, 44, 42), false, 0.06)
	glazing(F, 0.75, 5.45, 0.05, 2.48, 4, rgb(42, 128, 196), rgb(96, 152, 198), false, 0.06)
	Dress.sign(F, 3.1, 0.75, 0.14, 4.3, 0.88, rgb(46, 142, 212), {
		{ text = "아이스크림 &amp; 세계과자", color = WHITE, sy = 0.44, thick = 0.02 },
	})
	Dress.awning(F, 1.25, 2.88, 8.85, 1.15, 0.36, rgb(228, 124, 56))
	Dress.sign(F, -1.1, 3.38, 0.28, 4.15, 0.94, rgb(206, 54, 40), {
		{ text = "TAKOBI", color = rgb(246, 226, 140), x = 0.2, sx = 0.28, sy = 0.36 },
		{
			text = "타코비\n타코야끼",
			color = WHITE,
			x = 0.64,
			sx = 0.6,
			sy = 0.84,
			thick = 0.025,
		},
	})
	Dress.sign(F, 3.3, 3.38, 0.28, 4.45, 0.94, rgb(244, 246, 248), {
		{ text = "아이스크림", color = rgb(30, 142, 206), y = 0.3, sy = 0.4, thick = 0.025 },
		{ text = "할인매장", color = rgb(218, 46, 44), y = 0.74, sy = 0.44, thick = 0.03 },
	})
	-- 좌측 기둥 앞 분홍 소형 자판기
	Dress.box(F, "PinkKiosk", -3.15, 0.68, 0.55, 0.55, 1.32, 0.45, {
		color = rgb(226, 144, 178),
		material = METAL,
	}, true)

	-- 2층 잉글리시아이 배너·창문·상단 간판
	Dress.sign(F, 1.25, 4.18, 0.2, 8.6, 0.66, rgb(48, 148, 220), {
		{
			text = "파닉스 · 기초영어 · 내신대비",
			color = WHITE,
			sy = 0.66,
			thick = 0.02,
		},
	})
	Dress.window(F, 1.25, 5.45, 8.2, 1.55, {
		frame = rgb(54, 60, 68),
		glass = rgb(56, 108, 146),
		cols = 5,
	})
	Dress.sign(F, 1.25, 6.72, 0.22, 7.6, 0.74, rgb(244, 246, 248), {
		{
			text = '<font color="#E6B830">잉글리시</font><font color="#2B8CC8">아이</font>',
			color = rgb(43, 140, 200),
			sy = 0.8,
			stroke = rgb(36, 76, 128),
			thick = 0.025,
		},
	})

	-- 옥상 푸른 유리 온실 선룸(3층 높이)
	Dress.box(F, "SunroomGlass", 1.25, 7.95, -0.5, 8.7, 1.7, 0.06, sunGlass)
	for i = 0, 6 do
		Dress.box(F, "SunroomPost", -3.1 + 8.7 * i / 6, 7.95, -0.45, 0.08, 1.75, 0.1, steelBlue)
	end
	Dress.box(F, "SunroomRoof", 1.25, 8.85, -2.5, 8.9, 0.14, 4.3, steelBlue)

	sideWindows({ L, R, B }, { 5.2 }, INK, rgb(76, 108, 118))
	Dress.plate(F, -3.55, "98-10")
end

-- 3) 강남1길 98-12: 회색 판석 3층 + 2·3층 우측 돌출 차콜 징크 창박스 + 1층 네오·복권판매점, 2층 칸타빌레 피아노
Gangnam1West["강남1길 98-12"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.8 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -0.8
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(112, 114, 118), family = "granite_panel" }
	local charcoal: Dress.Look = { color = rgb(62, 66, 72), material = METAL }
	local darkBase: Dress.Look = { color = rgb(44, 46, 50), family = "tile_dark" }
	local glassTint = rgb(52, 84, 104)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = -3.45, u1 = door - 0.95, v0 = 0.05, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = door + 0.95, u1 = 1.9, v0 = 0.05, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		joints(f, -f.width / 2, f.width / 2, 3.6, TOP - 0.2, 0.9, 1.5, rgb(84, 86, 90))
	end
	joints(F, -h, h, 3.6, TOP - 0.2, 0.9, 1.5, rgb(84, 86, 90))

	-- 1층 검은 파시아 + '네오' 중앙 소형 박스 간판 + 우측 빨간 '복권판매점' 부스
	Dress.box(F, "Fascia1F", 0, 3.3, 0.2, b.W + 0.12, 0.72, 0.34, darkBase)
	glazing(F, -3.45, door - 0.95, 0.05, 2.55, 2, INK, rgb(44, 48, 52), false, 0.06)
	glazing(F, door + 0.95, 1.9, 0.05, 2.55, 2, INK, rgb(44, 48, 52), false, 0.06)
	Dress.sign(F, -0.8, 3.3, 0.4, 1.25, 0.56, rgb(242, 242, 240), {
		{ text = "네오", color = INK, y = 0.46, sy = 0.62, thick = 0.025 },
		{ text = "NEO", color = rgb(90, 92, 96), y = 0.84, sy = 0.2 },
	})
	Dress.box(F, "LottoBooth", 2.9, 1.42, 0.22, 1.55, 2.55, 0.3, {
		color = rgb(40, 42, 46),
		material = METAL,
	}, true)
	Dress.sign(F, 2.9, 2.22, 0.4, 1.55, 0.72, rgb(196, 36, 40), {
		{ text = "복권판매점", color = WHITE, sy = 0.64, thick = 0.02 },
	})

	-- 2·3층 우측 돌출 차콜 징크 창틀 박스 + 창문 + '피아노 칸타빌레' 간판(전화번호 제외)
	for _, lv in { 5.65, 9.05 } do
		Dress.box(F, "ZincBox", 1.75, lv, 0.16, 4.9, 2.15, 0.32, charcoal)
		for i = 0, 5 do
			Dress.box(
				F,
				"ZincBoxRib",
				-0.4 + i * 0.86,
				lv,
				0.33,
				0.03,
				2.1,
				0.04,
				{ color = rgb(40, 42, 46), material = METAL }
			)
		end
		Dress.window(F, 1.5, lv, 2.85, 1.32, { frame = INK, glass = glassTint, cols = 3, w = 0.3 })
		Dress.window(F, -2.55, lv, 2.35, 1.32, { frame = INK, glass = glassTint, cols = 2 })
	end
	Dress.sign(F, -2.55, 5.88, 0.14, 2.1, 0.48, nil, {
		{ text = "칸 타 빌 레", color = WHITE, sy = 0.84, thick = 0.02 },
	})
	Dress.sign(F, 1.5, 5.88, 0.44, 2.4, 0.48, nil, {
		{ text = "피  아  노", color = WHITE, sy = 0.84, thick = 0.02 },
	})
	Dress.box(F, "PianoSignBar", 0.0, 7.35, 0.16, 6.6, 0.56, 0.16, { color = rgb(34, 36, 40) })
	Dress.sign(F, -2.55, 7.45, 0.28, 1.25, 0.84, rgb(42, 44, 48), {
		{ text = "피아노\nCANTABILE", color = WHITE, sy = 0.64 },
	})
	Dress.sign(F, 0.4, 7.42, 0.28, 3.6, 0.92, nil, {
		{
			text = "칸타빌레 𝄞",
			color = rgb(244, 206, 64),
			sy = 0.86,
			stroke = INK,
			thick = 0.03,
		},
	})

	sideWindows({ L, R, B }, { 5.6, 9.0 }, INK, glassTint)
	Dress.parapet(b, TOP, 0.45, stone, rgb(70, 72, 76))
	Dress.plate(F, 4.15, "98-12")
end

-- 4) 강남1길 98-14 보오그 미용실: 적벽돌 단층 상가 + 자주·흰 줄무늬 어닝 + 우측 현관
Gangnam1West["강남1길 98-14"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 0.85 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.05
	local door = b.doorU or 0.85
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local brick: Dress.Look = { color = rgb(154, 90, 70), family = "brick_red" }
	local coping = rgb(52, 54, 58)

	Dress.wall(F, "RedBrick", -h, h, 0, TOP, 0.18, brick, {
		{ u0 = -4.75, u1 = door - 0.95, v0 = 0.08, v1 = 2.38 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.38 },
		{ u0 = 3.75, u1 = 4.95, v0 = 0.02, v1 = 2.28 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "RedBrick", -f.width / 2, f.width / 2, 0, TOP, 0.14, brick)
	end
	Dress.mass(F, "RoofSlab", -h, h, TOP - 0.16, TOP, 0, b.D, {
		color = rgb(124, 122, 118),
		family = "painted_concrete",
	})

	-- 쇼윈도 + 자주색 어닝 + 흰 줄 포인트 + '보오그 미용실' 간판(전화번호 제외)
	glazing(F, -4.75, door - 0.95, 0.08, 2.38, 3, INK, rgb(42, 48, 48), false, 0.06)
	Dress.awning(F, -1.6, 2.7, 6.7, 0.95, 0.3, rgb(112, 54, 66))
	for i = 0, 5 do
		local stripe = Dress.box(
			F,
			"AwningStripe",
			-4.4 + i * 1.12,
			2.56,
			0.48,
			0.12,
			0.05,
			0.96,
			{ color = rgb(236, 232, 232), material = Enum.Material.Fabric }
		)
		stripe.CFrame *= CFrame.Angles(math.atan2(0.3, 0.95), 0, 0)
	end
	Dress.box(F, "SignBar", -1.5, 3.24, 0.24, 4.4, 0.56, 0.16, { color = rgb(52, 46, 44) })
	Dress.sign(F, -1.5, 3.24, 0.34, 4.2, 0.52, nil, {
		{ text = "보오그", color = WHITE, x = 0.36, sx = 0.54, sy = 0.84, thick = 0.025 },
		{ text = "미용실", color = rgb(232, 226, 222), x = 0.78, sx = 0.34, sy = 0.58 },
	})

	-- 우측 작은 창 + 주택 출입구 + 낮은 벽돌 화단 + 이발소 회전등
	Dress.window(F, 2.45, 1.92, 0.72, 0.46, {
		frame = WHITE,
		glass = rgb(72, 82, 86),
		cols = 2,
		w = 0.14,
	})
	Dress.box(F, "SideDoor", 4.35, 1.15, 0.05, 1.15, 2.24, 0.04, {
		color = rgb(74, 42, 36),
		material = WOOD,
	})
	Dress.box(F, "Planter", 2.45, 0.34, 0.42, 1.55, 0.4, 0.52, brick, true)
	Dress.box(F, "PlanterPlant", 2.45, 0.62, 0.42, 1.2, 0.26, 0.34, {
		color = rgb(78, 118, 56),
		material = Enum.Material.LeafyGrass,
	})
	local pole = Dress.box(F, "SalonLight", 5.05, 2.15, 0.36, 0.2, 0.65, 0.2, {
		color = rgb(234, 224, 214),
		material = METAL,
	})
	pole.Shape = Enum.PartType.Cylinder
	pole.CFrame *= CFrame.Angles(0, 0, math.pi / 2)

	Dress.parapet(b, TOP, 0.42, brick, coping)
	Dress.plate(F, 3.35, "98-14")
end

-- 5) 강남1길 98-16 달항아리 · Logos 영어연구소: 변색 베이지 벽돌 3층 + 1층 원목 파사드·대형 데크·파고라·소나무
Gangnam1West["강남1길 98-16"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local door = b.doorU or 3.2
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local brickBeige: Dress.Look = { color = rgb(194, 174, 152), family = "brick_beige" }
	local timber: Dress.Look = { color = rgb(64, 44, 34), material = WOOD }
	local deckWood: Dress.Look = { color = rgb(88, 62, 46), material = WOOD }
	local roofLook: Dress.Look = { color = rgb(58, 68, 62), material = METAL }
	local glassTint = rgb(58, 76, 66)
	local stepU = 1.9 -- 우측 2~3층 물러난 부분 경계

	-- 본체(좌측 전면 돌출 + 우측 1.3m 물러난 매스) + 1층 짙은 원목 외벽
	Dress.mass(F, "BodyMain", -h, stepU, 3.4, TOP, 0, b.D, brickBeige)
	Dress.mass(F, "BodyRecessed", stepU, h, 3.4, TOP, 1.3, b.D, brickBeige)
	Dress.wall(F, "Wood1F", -h, h, 0, 3.4, 0.16, timber, {
		{ u0 = -4.9, u1 = 1.3, v0 = 0.25, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "BrickSide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, brickBeige)
	end

	-- 1층 원목 쇼윈도 + 2층 처마 목재 격자 난간 + 대형 원목 데크·파고라·야외 식탁
	glazing(F, -4.9, 1.3, 0.25, 2.55, 4, rgb(48, 34, 26), rgb(44, 52, 44), true, 0.12)
	Dress.box(F, "TimberBeam", 0, 2.95, 0.24, b.W + 0.12, 0.28, 0.36, timber)
	weldedRail(F, "BalconyLattice", -1.8, 3.1, 0.24, 7.2, 0.72, 24, timber, false)

	-- 전면 원목 데크(높이 0.14m, 보행 턱 0.45m 이내) + 좌측 데크 난간·피크닉 테이블 + 파고라(우측 출입문 door=3.2 개방)
	Dress.box(F, "FrontDeck", 0, 0.07, 1.45, b.W - 0.2, 0.14, 2.8, deckWood, true)
	weldedRail(F, "DeckRailL", -2.4, 0.14, 2.72, 6.2, 0.82, 22, timber, true)
	for _, pu in { -1.2, 1.2 } do
		Dress.box(F, "PergolaPost", pu, 1.32, 2.62, 0.14, 2.45, 0.14, timber, true)
	end
	Dress.box(F, "PergolaTop", 0, 2.52, 1.95, 2.75, 0.14, 1.6, timber)
	Dress.box(F, "PicnicTable", -2.8, 0.76, 1.6, 1.45, 0.08, 0.72, deckWood, true)
	for _, lu in { -3.35, -2.25 } do
		Dress.box(F, "PicnicTableLeg", lu, 0.43, 1.6, 0.08, 0.58, 0.62, deckWood, true)
	end
	for _, sw in { 1.08, 2.12 } do
		Dress.box(F, "PicnicBench", -2.8, 0.42, sw, 1.45, 0.08, 0.3, deckWood, true)
		for _, lu in { -3.35, -2.25 } do
			Dress.box(F, "PicnicBenchLeg", lu, 0.26, sw, 0.08, 0.24, 0.24, deckWood, true)
		end
	end
	-- 우측 마당 소나무(로드뷰 98-16 시그니처, 출입문 u=2.25..4.15 우측 바깥)
	local pinePos = (F.cf * CFrame.new(V(4.65, 0.15, 1.75) * SPM)).Position / SPM
	MeshTemplates.place(
		"Tree_Pine",
		b.folder,
		{
			positionM = pinePos,
			targetHeightM = 6.2,
			yawRad = 1.2,
			role = "LandmarkTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)

	-- 간판: 1층 '달항아리'(가로+우측 세로) + 2층 'Logos 영어연구소'(전화번호 제외)
	Dress.sign(F, 2.9, 2.96, 0.44, 1.75, 0.48, rgb(52, 36, 28), {
		{ text = "달항아리", color = WHITE, sy = 0.76, thick = 0.02 },
	})
	Dress.sign(F, 5.25, 1.55, 0.45, 0.48, 1.55, rgb(52, 36, 28), {
		{ text = "달\n항\n아\n리", color = WHITE, sy = 0.84, thick = 0.02 },
	})
	Dress.window(F, -1.8, 5.55, 4.9, 1.85, {
		frame = rgb(54, 48, 44),
		glass = glassTint,
		cols = 3,
	})
	Dress.sign(F, -1.8, 5.78, 0.14, 4.45, 0.94, WHITE, {
		{
			text = '<font color="#B82458">Logos</font>  영어연구소',
			color = INK,
			sy = 0.62,
			thick = 0.025,
		},
	})
	Dress.sign(F, -1.8, 5.06, 0.14, 4.45, 0.5, rgb(198, 44, 96), {
		{
			text = "초등 · 중등 · 고등 영어전문",
			color = WHITE,
			sy = 0.62,
		},
	})
	Dress.window(F, -1.8, 8.75, 4.9, 1.85, {
		frame = rgb(54, 48, 44),
		glass = glassTint,
		cols = 3,
	})
	-- 우측 물러난 3층 창과 자주색 소형 어닝(후퇴벽 w=-1.3 에 밀착)
	Dress.window(F, 3.6, 8.45, 2.1, 1.3, {
		frame = rgb(54, 48, 44),
		glass = glassTint,
		w = -1.3,
	})
	local FRec: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -1.3 * SPM),
		width = F.width,
		parent = F.parent,
	}
	Dress.awning(FRec, 3.6, 9.25, 2.3, 0.65, 0.22, rgb(144, 48, 62))

	-- 박공 금속 지붕(전·후면 박공벽 폭을 지붕 경간 b.W 에 일치시킴)
	Dress.gable(F, "Gable", TOP - 0.1, b.W, 1.55, 0.2, brickBeige)
	Dress.gable(B, "GableBack", TOP - 0.1, b.W, 1.55, 0.2, brickBeige)
	Dress.pitched(F, b.W, b.D, TOP - 0.1, 1.55, 0.45, roofLook, 1.2)
	sideWindows({ L, R, B }, { 5.4, 8.6 }, rgb(54, 48, 44), glassTint)
	Dress.plate(F, 5.1, "98-16")
end

-- 6) 강남1길 98-18 NOAH · 강은숙 피아노: 좌측 푸른 유리 계단실 커튼월 + 거친 돌 테두리 베이지 석재 3층 + 1층 흰 박스 카페
Gangnam1West["강남1길 98-18"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 2.65 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 2.65
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(220, 216, 208), family = "granite_panel" }
	local roughStone: Dress.Look = { color = rgb(198, 194, 186), material = Enum.Material.Slate }
	local whiteBox: Dress.Look = { color = rgb(242, 242, 240), family = "dryvit" }
	local bronze: Dress.Look = { color = rgb(88, 66, 56), material = METAL }
	local blueGlass: Dress.Look = { color = rgb(54, 102, 134), reflect = 0.3 }
	local glassTint = rgb(58, 86, 92)
	local split = -2.2

	-- 2~3층 본체 + 1층 외벽(우측 NOAH 흰 박스 + 좌측 계단실 현관)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "CafeBox1F", -h, h, 0, 3.6, 0.22, whiteBox, {
		{ u0 = -5.25, u1 = -2.65, v0 = 0.02, v1 = 2.45 },
		{ u0 = -1.75, u1 = door - 0.95, v0 = 0.05, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 5.35, v0 = 0.05, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		joints(f, -f.width / 2, f.width / 2, 3.6, TOP - 0.2, 0.9, 1.5, rgb(176, 172, 164))
	end
	joints(F, split + 0.3, h - 0.3, 3.8, TOP - 0.3, 0.9, 1.4, rgb(176, 172, 164))

	-- 좌측 계단실 청색 유리 커튼월 + 브론즈 현관 + 목재 데크·벤치
	local stMid = (-h + split) / 2
	Dress.box(F, "StairFrame", stMid, 7.1, 0.06, 3.1, 7.0, 0.1, { color = INK, material = METAL })
	Dress.box(F, "StairGlass", stMid, 7.1, 0.1, 2.95, 6.85, 0.04, blueGlass)
	for i = 1, 2 do
		Dress.box(F, "StairBarV", -h + 0.35 + 2.95 * i / 3, 7.1, 0.13, 0.06, 6.9, 0.05, {
			color = INK,
			material = METAL,
		})
	end
	for j = 0, 5 do
		Dress.box(F, "StairBarH", stMid, 4.1 + j * 1.15, 0.13, 2.95, 0.06, 0.05, {
			color = INK,
			material = METAL,
		})
	end
	Dress.box(F, "StairCanopy", stMid, 3.15, 0.35, 3.3, 0.65, 0.65, bronze)
	Dress.box(F, "StairLobbyGlass", stMid, 1.24, 0.05, 2.55, 2.4, 0.04, {
		color = rgb(44, 54, 58),
		reflect = 0.14,
	})
	Dress.box(F, "StairDeck", stMid, 0.08, 0.95, 3.4, 0.16, 1.8, {
		color = rgb(88, 66, 52),
		material = WOOD,
	}, true)
	Dress.box(F, "StairBench", -5.2, 0.44, 1.05, 0.45, 0.1, 1.65, {
		color = rgb(78, 56, 44),
		material = WOOD,
	}, true)

	-- 2~3층 본체 좌·우·상단 거친 돌 테두리 요철 장식(로드뷰 특징)
	for i = 0, 9 do
		local qv = 4.0 + i * 0.66
		local qw = if i % 2 == 0 then 0.56 else 0.42
		Dress.box(F, "RoughQuoinL", split + qw / 2, qv, 0.06, qw, 0.52, 0.12, roughStone)
		Dress.box(F, "RoughQuoinR", h - qw / 2, qv, 0.06, qw, 0.52, 0.12, roughStone)
	end
	for i = 0, 10 do
		Dress.box(
			F,
			"RoughTop",
			split + 0.5 + i * 0.72,
			TOP - 0.28,
			0.06,
			0.56,
			0.42,
			0.12,
			roughStone
		)
	end

	-- 1층 NOAH 카페 흰 파사드·어두운 띠·글자·투명 쇼윈도·A자 입간판(문 우측 밖)
	Dress.box(F, "NoahDarkStrip", 1.8, 2.6, 0.28, 7.6, 0.24, 0.14, {
		color = rgb(48, 52, 58),
		material = METAL,
	})
	Dress.sign(F, 2.1, 3.04, 0.28, 2.6, 0.58, nil, {
		{ text = "NOAH", color = rgb(58, 62, 68), sy = 0.82, thick = 0.025 },
	})
	Dress.sign(F, -0.5, 2.6, 0.37, 2.8, 0.2, nil, {
		{ text = "MUSIC HOUSE  Open 09:00", color = WHITE, sy = 0.74 },
	})
	glazing(F, -1.75, door - 0.95, 0.05, 2.48, 3, INK, rgb(44, 52, 54), false, 0.06)
	glazing(F, door + 0.95, 5.35, 0.05, 2.48, 2, INK, rgb(44, 52, 54), false, 0.06)
	Dress.sign(F, 4.95, 0.54, 1.2, 0.52, 0.84, rgb(44, 46, 50), {
		{ text = "OPEN", color = WHITE, sy = 0.34, thick = 0.02 },
	})

	-- 2·3층 창문 + '강은숙 피아노' 창문 시트(전화번호 제외)
	Dress.window(F, 0.3, 5.25, 3.05, 1.48, { frame = INK, glass = glassTint, cols = 3 })
	Dress.sign(F, 0.3, 5.32, 0.14, 2.85, 0.56, nil, {
		{ text = "강 은 숙 피아노", color = WHITE, sy = 0.78, thick = 0.025 },
	})
	Dress.window(F, 3.85, 5.25, 2.15, 1.48, { frame = INK, glass = glassTint, cols = 2 })
	Dress.sign(F, 3.85, 5.3, 0.14, 1.95, 1.15, nil, {
		{
			text = "유·초등부 · 중·고등부\n성인반 · 입시반",
			color = WHITE,
			sy = 0.52,
		},
	})
	Dress.window(F, 0.3, 8.45, 3.05, 1.48, { frame = INK, glass = glassTint, cols = 3 })
	Dress.window(F, 3.85, 8.45, 2.15, 1.48, { frame = INK, glass = glassTint, cols = 2 })

	-- 옥상 갈색 경사 처마
	Dress.mass(F, "RoofCap", -h - 0.1, h + 0.1, TOP, TOP + 0.3, -0.35, b.D + 0.1, {
		color = rgb(62, 52, 46),
		material = METAL,
	})
	sideWindows({ L, R, B }, { 5.25, 8.45 }, INK, glassTint)
	Dress.plate(F, 5.45, "98-18")
end

-- 7) 강남1길 98-22 noljak · 리즈뷰티케어 · 권현정 피아노: 밝은 회백색 판석 3층 + 돌출 흰 프레임 띠창
Gangnam1West["강남1길 98-22"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -1.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -1.6
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(214, 212, 208), family = "granite_panel" }
	local frameW: Dress.Look = { color = rgb(232, 232, 230), family = "painted_concrete" }
	local glassTint = rgb(82, 134, 140)
	local crimson = rgb(198, 44, 48)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	if b.D > 12.05 then
		Dress.mass(F, "FillerB", -h, h, 0, 3.4, 12.0, b.D, stone)
	end
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -5.3, u1 = door - 0.95, v0 = 0.06, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = 0.15, u1 = 4.65, v0 = 0.06, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		joints(f, -f.width / 2, f.width / 2, 3.6, TOP - 0.2, 0.9, 1.6, rgb(172, 170, 166))
	end
	joints(F, -h, h, 3.6, TOP - 0.2, 0.9, 1.6, rgb(172, 170, 166))

	-- 1층 좌측 noljak 미술교습소 + 우측 피부관리실 Lee's Beauty Care + 우측 끝 빨간 '권현정 피아노' 간판
	glazing(
		F,
		-5.3,
		door - 0.95,
		0.06,
		2.55,
		2,
		rgb(174, 178, 182),
		rgb(118, 136, 138),
		false,
		0.06
	)
	Dress.sign(F, -2.95, 3.28, 0.26, 4.9, 0.92, WHITE, {
		{
			text = '<font color="#E04848">n</font><font color="#F0A830">o</font><font color="#48A858">l</font><font color="#3888D0">j</font><font color="#E04848">a</font><font color="#8858B8">k</font>',
			color = INK,
			y = 0.44,
			sy = 0.56,
			thick = 0.025,
		},
		{ text = "놀작마이아트", color = rgb(90, 92, 96), y = 0.84, sy = 0.2 },
	})
	glazing(F, 0.15, 4.65, 0.06, 2.55, 3, rgb(174, 178, 182), rgb(174, 182, 184), true, 0.1)
	Dress.box(F, "SheerCurtain", 2.95, 1.35, 0.12, 2.8, 2.35, 0.02, {
		color = rgb(228, 224, 214),
		material = Enum.Material.Fabric,
	})
	Dress.sign(F, 2.4, 3.28, 0.26, 4.65, 0.92, WHITE, {
		{
			text = "피부관리실",
			color = rgb(62, 64, 68),
			x = 0.2,
			sx = 0.3,
			y = 0.72,
			sy = 0.24,
		},
		{
			text = "Lee's Beauty Care",
			color = rgb(88, 92, 96),
			x = 0.64,
			sx = 0.58,
			y = 0.56,
			sy = 0.34,
		},
	})
	Dress.sign(F, 5.2, 3.28, 0.3, 1.25, 0.98, crimson, {
		{ text = "권현정\n피아노", color = WHITE, sy = 0.72, thick = 0.02 },
	})

	-- 2~3층 돌출 흰 테두리 프레임 + 6칸 띠창 + '권현정 피아노' 2층 배너(전화번호 제외)
	Dress.box(F, "FrameTop", -0.35, 10.15, 0.14, 10.7, 0.32, 0.32, frameW)
	Dress.box(F, "FrameMid", -0.35, 7.05, 0.14, 10.7, 0.28, 0.32, frameW)
	Dress.box(F, "FrameLeft", -5.58, 7.1, 0.14, 0.26, 6.4, 0.32, frameW)
	Dress.box(F, "FrameRight", 4.88, 7.1, 0.14, 0.26, 6.4, 0.32, frameW)
	Dress.window(F, -0.35, 5.45, 10.1, 1.65, { frame = INK, glass = glassTint, cols = 6 })
	Dress.sign(F, -0.35, 5.54, 0.16, 9.8, 1.28, WHITE, {
		{ text = "🎹", color = INK, x = 0.09, sx = 0.12, sy = 0.72 },
		{
			text = "권현정 피아노",
			color = rgb(222, 64, 52),
			x = 0.44,
			sx = 0.5,
			sy = 0.58,
			thick = 0.025,
		},
		{
			text = "유치부·초등부·중고등부 입시\n원장직강",
			color = rgb(62, 64, 70),
			x = 0.84,
			sx = 0.28,
			sy = 0.5,
		},
	})
	Dress.box(F, "PianoRedBar", -0.35, 4.8, 0.16, 9.8, 0.16, 0.1, { color = rgb(222, 64, 52) })
	Dress.window(F, -0.35, 8.65, 10.1, 1.65, { frame = INK, glass = glassTint, cols = 6 })

	sideWindows({ L, R, B }, { 5.4, 8.6 }, INK, glassTint)
	Dress.parapet(b, TOP, 0.5, stone, rgb(92, 96, 100))
	Dress.plate(F, 5.15, "98-22")
end

-- 8) 강남1길 98-24 강남점빵 · 마노 · 차수학 · 스마트 해법영어
-- 주의: VWorld rot=-83.3° + BuildingPlacement 없음 → F=서측(SchoolWest 코너), R=남측(SouthLane 본선)!
Gangnam1West["강남1길 98-24"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d, TOP = b.W / 2, b.D / 2, 10.6
	local door = b.doorU or 3.6 -- F(서측면) 남서 코너 강남점빵 통유리 출입구
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(206, 198, 188), family = "granite_panel" }
	local blueGlass: Dress.Look = { color = rgb(44, 114, 178), reflect = 0.34 }
	local pinkFrame: Dress.Look = { color = rgb(236, 198, 212), family = "painted_concrete" }
	local woodMano: Dress.Look = { color = rgb(74, 48, 36), material = WOOD }
	local glassTint = rgb(62, 96, 108)

	local roomEnd = math.min(h - 0.35, -h + 12.0)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	if b.W > 12.05 then
		Dress.mass(F, "FillerE", -h + 12.0, h, 0, 3.4, 0, b.D, stone)
	end
	-- F(서측면): 남서 코너 강남점빵 출입구(u = door ±0.95 개방)
	Dress.wall(F, "StoneWest1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = roomEnd, v0 = 0.1, v1 = 2.48 },
	})
	-- R(남측면, SouthLane 정면): 서쪽 강남점빵(-5.3..-0.4) + 동쪽 마노(0.1..5.1)
	Dress.wall(R, "StoneSouth1F", -d, d, 0, 3.4, 0.16, stone, {
		{ u0 = -5.25, u1 = -0.35, v0 = 0.05, v1 = 2.55 },
		{ u0 = 0.15, u1 = 5.15, v0 = 0.05, v1 = 2.55 },
	})
	for _, f in { L, B } do
		Dress.wall(f, "StoneSide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		joints(f, -f.width / 2, f.width / 2, 3.6, TOP - 0.2, 0.9, 1.5, rgb(164, 156, 148))
	end
	joints(F, -h, 2.3, 3.6, TOP - 0.2, 0.9, 1.5, rgb(164, 156, 148))
	joints(R, -0.2, d, 3.6, TOP - 0.2, 0.9, 1.5, rgb(164, 156, 148))

	-- 남서 모서리 2~3층 푸른 유리 커튼월(R 서반부 + F 남반부)
	local function curtainWall(f: Dress.Face, u0: number, u1: number, cols: number)
		local mid, w = (u0 + u1) / 2, u1 - u0
		Dress.box(f, "CornerGlass", mid, 6.95, 0.08, w, 5.7, 0.05, blueGlass)
		for i = 0, cols do
			Dress.box(f, "CornerBarV", u0 + w * i / cols, 6.95, 0.12, 0.06, 5.75, 0.06, {
				color = rgb(34, 44, 56),
				material = METAL,
			})
		end
		for j = 0, 4 do
			Dress.box(f, "CornerBarH", mid, 4.1 + j * 1.42, 0.12, w, 0.06, 0.06, {
				color = rgb(34, 44, 56),
				material = METAL,
			})
		end
	end
	curtainWall(R, -d, -0.25, 4)
	curtainWall(F, 2.35, h, 3)

	-- R(남측면) 서반부: 강남점빵 분홍 프레임·어닝 + 2층 노란 차수학 띠
	Dress.box(R, "PinkWall", -2.8, 1.35, 0.14, 5.0, 2.6, 0.08, pinkFrame)
	Dress.box(R, "ShopDoorS", -3.95, 1.3, 0.19, 1.55, 2.45, 0.04, {
		color = rgb(36, 42, 46),
		reflect = 0.16,
	})
	Dress.window(R, -1.6, 1.38, 2.05, 1.65, {
		frame = WHITE,
		glass = rgb(40, 48, 52),
		cols = 2,
		w = 0.14,
	})
	Dress.awning(R, -2.8, 2.98, 5.15, 0.95, 0.34, rgb(210, 74, 134))
	Dress.sign(R, -4.1, 2.46, 0.98, 1.3, 0.24, nil, {
		{ text = "강남점빵", color = WHITE, sy = 0.84, thick = 0.02 },
	})
	Dress.sign(R, -2.8, 4.72, 0.18, 5.1, 1.18, rgb(238, 218, 104), {
		{
			text = "초등 · 중등 · 고등  사고력수학 · 맞춤과제",
			color = INK,
			sy = 0.44,
			thick = 0.02,
		},
	})

	-- R(남측면) 동반부: 마노 원목 파사드·자주색 어닝·데크 + 2층 차수학 간판 + 3층 쌍세로창
	Dress.box(R, "ManoWood", 2.65, 1.75, 0.18, 5.3, 3.45, 0.14, woodMano)
	Dress.box(R, "ManoGlass", 2.65, 1.25, 0.26, 4.35, 2.25, 0.04, {
		color = rgb(38, 44, 48),
		reflect = 0.16,
	})
	Dress.awning(R, 2.65, 2.75, 5.2, 0.95, 0.34, rgb(166, 56, 78))
	Dress.sign(R, 2.65, 3.24, 0.3, 2.4, 0.56, nil, {
		{ text = "마  노", color = rgb(232, 92, 108), sy = 0.84, thick = 0.025 },
	})
	Dress.box(R, "ManoDeck", 2.65, 0.2, 0.52, 4.8, 0.12, 0.65, woodMano, true)
	Dress.sign(R, 2.65, 5.42, 0.18, 2.55, 1.32, rgb(236, 216, 102), {
		{ text = "초·중·고 수학", color = WHITE, y = 0.16, sy = 0.18 },
		{
			text = "꿈을 향한\n수학만점 프로젝트",
			color = INK,
			y = 0.52,
			sy = 0.44,
			thick = 0.02,
		},
		{ text = "정하 캠퍼스", color = rgb(62, 54, 44), y = 0.86, sy = 0.18 },
	})
	for _, su in { 1.75, 3.55 } do
		Dress.window(R, su, 8.6, 0.52, 2.8, {
			frame = INK,
			glass = glassTint,
			cols = 1,
			rows = 4,
		})
	end

	-- F(서측면) 남반부: 강남점빵 통유리·간판 + 차수학 + 스마트 해법영어(전화번호 제외)
	glazing(F, door + 0.95, roomEnd, 0.1, 2.48, 2, INK, rgb(42, 50, 54), false, 0.06)
	Dress.sign(F, 4.3, 3.08, 0.24, 2.2, 0.54, rgb(236, 236, 234), {
		{ text = "강남점빵", color = INK, sy = 0.68, thick = 0.02 },
	})
	Dress.sign(F, 4.3, 4.68, 0.18, 3.6, 1.15, rgb(46, 48, 52), {
		{
			text = '<font color="#EEDA68">"수학"</font> 이제\n더욱 재미있게 공부하세요!',
			color = WHITE,
			sy = 0.64,
		},
	})
	Dress.sign(F, 4.3, 6.28, 0.18, 3.6, 1.35, rgb(32, 94, 176), {
		{ text = "SMART HB English", color = rgb(214, 232, 250), y = 0.24, sy = 0.22 },
		{ text = "스마트 해법영어", color = WHITE, y = 0.62, sy = 0.42, thick = 0.025 },
	})
	-- F(서측면) 북반부 일반 창문 + L·B 측면 창문
	for _, lv in { 5.35, 8.55 } do
		Dress.window(F, -3.4, lv, 1.6, 1.3, { frame = INK, glass = glassTint })
		Dress.window(F, -0.4, lv, 1.6, 1.3, { frame = INK, glass = glassTint })
	end
	sideWindows({ L, B }, { 5.35, 8.55 }, INK, glassTint)

	Dress.parapet(b, TOP, 0.5, stone, rgb(92, 96, 102))
	Dress.plate(F, h - 0.32, "98-24")
end

return Gangnam1West
