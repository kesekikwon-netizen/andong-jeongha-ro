--!strict
-- 강남6길 동측 15동 (15·18·19·23·24·26·28·31·32·35·37·38·39·42·43번지, BACKLOG B7 Batch 1).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   강남6길: e_5uf5p_WpMIFpARJ21Kzg, wpE2r_rzlmAgxZunc0FGcw, mgwCUBVL4yZnFwGW3kswnw,
--     WligtCx8vR-I8xKC5AJb9w, upr1Tl3qU1boR2O23aHhGQ, 2weqjLI1Rb3PK2762jnsDQ,
--     aVONkDGUS681-Mj9nDTLgA, HYzt6Fuyhv-RR-S-WN9RQg, IVXOjAqmHdTmTejj_8rGQw,
--     0ACWaJCaubgI9CApdenfDw, fG54TuS0hVQdImOqgnDlqQ, 6C9cRxutoaixAIwdjXKW7g,
--     rSuITwEReTHRs3dTQYh9ww, Tm-e9KjyJl7YWNXqCoeRtw, CDOwENyteIU84mZ2QiH4RA
--   교차골목·강남1길: 4KEm-ULa6O9synDZiRJQaA, cG7rWLqQ5Mn_Jh91qJElxg, pLDmbCj0J0yPugJdpfLDrw,
--     3pr23d2N_GOX2jy4xdsQfg, xzXNiiQFVM56MnyTs11_sg, o5m1UDcG5yHtXRTfTdzIAw,
--     KT0vThm3bKOaNagTfCGh3A, 09UI226LZgBOMIFT9NJTOw, fP70o24fWrt9xS40mbU2Vg, uypUbpHROyJUbhmpsc1q0A.
-- 전화번호·인물 사진·차량번호·URL·제3자 로고는 옮기지 않는다(HANDOVER §3).

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WOOD = Enum.Material.WoodPlanks

local Gangnam6East = {}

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

local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 안쪽 3.8m)를 막는 실내 가구만 치운다.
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

-- noSign=true 비필로티 건물(강남6길 18·38): 임시 Storefront_1 로 정면만 알려 base=0 유지.
local function openNoSign(model: Model, dir: Vector3): Dress.Building?
	local body = model:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		return nil
	end
	local temp = Instance.new("Part")
	temp.Name = "Storefront_1"
	temp.Anchored = true
	temp.Size = V(1, 1, 1)
	temp.Position = body.Position + dir * 10
	temp.Parent = model
	return Dress.open(model, { everything = true, noRoofGear = true })
end

-- 1층 실내 유무 분기: 실내(ShopFloor)가 있으면 통로 확보·충돌벽·폭/깊이 Filler 보강,
-- 없으면 GroundCore 통 몸통으로 메워 빈 껍데기를 없앤다.
local function finishGround(
	model: Model,
	b: Dress.Building,
	doorU: number?,
	groundH: number,
	sideLook: Dress.Look,
	coreLook: Dress.Look
): boolean
	stripExtra(model)
	local shopFloor = model:FindFirstChild("ShopFloor")
	local h = b.W * 0.5
	if shopFloor and shopFloor:IsA("BasePart") then
		stripShellFront(model)
		local door = doorU or b.doorU or 0
		clearDoorAisle(model, b.front, door)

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
			Dress.mass(b.front, "FillerL", -h, roomU0, 0, groundH, 0, b.D, coreLook)
		end
		if roomU1 < h - 0.06 then
			Dress.mass(b.front, "FillerE", roomU1, h, 0, groundH, 0, b.D, coreLook)
		end
		local bu0 = math.max(-h, roomU0)
		local bu1 = math.min(h, roomU1)
		if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
			Dress.mass(b.front, "FillerB", bu0, bu1, 0, groundH, roomD, b.D, coreLook)
		end

		local invLook: Dress.Look = { color = WHITE }
		for _, seg in { { bu0, door - 0.95 }, { door + 0.95, bu1 } } do
			if seg[2] - seg[1] > 0.08 then
				local col = Dress.box(
					b.front,
					"FrontCollider",
					(seg[1] + seg[2]) * 0.5,
					groundH * 0.5,
					-0.1,
					seg[2] - seg[1],
					groundH,
					0.2,
					invLook,
					true
				)
				col.Transparency = 1
				col.CastShadow = false
				col.CanQuery = false
			end
		end

		for _, sf in { b.left, b.right, b.back } do
			Dress.wall(
				sf,
				"GroundWrap",
				-sf.width * 0.5,
				sf.width * 0.5,
				0,
				groundH,
				0.08,
				sideLook
			)
		end
		return true
	end

	Dress.mass(b.front, "GroundCore", -h, h, 0, groundH, 0, b.D, coreLook)
	return false
end

-- 실내 상가는 반투명 유리, 비실내 상가는 불투명 반사유리(solid=true)로 마감한다.
local function shopGlass(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	hasInterior: boolean,
	tint: Color3,
	wOff: number?
)
	if hasInterior then
		local pane = Dress.pane(f, u, v, su, sv, tint, 0.55)
		if wOff then
			pane.CFrame = f.cf * CFrame.new(V(u, v, wOff) * SPM)
		end
	else
		Dress.box(
			f,
			"WindowGlass",
			u,
			v,
			wOff or 0.06,
			su,
			sv,
			0.04,
			{ color = tint, reflect = 0.2 },
			true
		)
	end
end

-- 반복 세로살 또는 가로살 난간을 1파트 UnionOperation 으로 합친다.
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
	solid: boolean?,
	horizBars: number?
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
	if horizBars and horizBars >= 2 then
		for i = 0, horizBars - 1 do
			local py = 0.08 + (height - 0.14) * i / (horizBars - 1)
			addPiece(V(width, 0.045, 0.045), V(0, py, 0))
		end
		local posts = math.max(2, bars)
		for i = 0, posts do
			local px = -width * 0.5 + width * i / posts
			addPiece(V(0.055, height, 0.055), V(px, height * 0.5, 0))
		end
	else
		addPiece(V(width, 0.055, 0.055), V(0, height - 0.04, 0))
		addPiece(V(width, 0.05, 0.05), V(0, 0.1, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width * 0.5 + width * i / count
			local bw = if i == 0 or i == count then 0.06 else 0.032
			addPiece(V(bw, height, bw), V(px, height * 0.5, 0))
		end
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = solid == true
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v + height - 0.04, w, width, 0.06, 0.06, look, solid)
	end
end

-- 커튼월·대형 유리창 멀리언 격자를 1파트 UnionOperation 으로 합쳐 파트 수를 줄인다.
local function weldedGrid(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	cols: number,
	rows: number,
	barT: number,
	look: Dress.Look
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
	local depth = barT + 0.02
	for i = 0, cols do
		local px = -width * 0.5 + width * i / cols
		addPiece(V(barT, height + barT, depth), V(px, 0, 0))
	end
	for j = 0, rows do
		local py = -height * 0.5 + height * j / rows
		addPiece(V(width + barT, barT, depth), V(0, py, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v + height * 0.5, w, width, barT, depth, look)
	end
end

-- 커튼월 1세트 = 유리 1 + 용접 격자 1 = 2파트.
local function curtainBay(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	cols: number,
	rows: number,
	frameCol: Color3,
	glassCol: Color3,
	reflect: number?
)
	Dress.box(
		f,
		"WindowGlass",
		u,
		v,
		w,
		su,
		sv,
		0.04,
		{ color = glassCol, reflect = reflect or 0.28 },
		true
	)
	weldedGrid(
		f,
		"CurtainGrid",
		u,
		v,
		w + 0.035,
		su,
		sv,
		cols,
		rows,
		0.065,
		{ color = frameCol, material = METAL }
	)
end

-- 평지붕 4면 파라펫(네 면 벽 4 + 용접 두겁돌 1 + 지붕 바닥 1 = 6파트, 옥상 안쪽 개방 유지).
local function cleanParapet(
	b: Dress.Building,
	top: number,
	ph: number,
	look: Dress.Look,
	copingCol: Color3
)
	local h = b.W * 0.5
	local capLook: Dress.Look = { color = copingCol, material = METAL }
	for _, f in { b.front, b.back, b.left, b.right } do
		local span = if f == b.front or f == b.back then f.width else f.width - 0.36
		Dress.box(f, "Parapet", 0, top + ph * 0.5, -0.1, span, ph, 0.2, look, true)
	end
	-- 네 변 두겁돌을 1파트 UnionOperation 으로 합쳐 가운데 지붕 바닥이 그대로 보이게 한다.
	local pieces: { BasePart } = {}
	local function addCap(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = b.folder
		table.insert(pieces, p)
	end
	local cy = top + ph + 0.04
	addCap(V(b.W + 0.12, 0.08, 0.3), V(0, cy, -0.1))
	addCap(V(b.W + 0.12, 0.08, 0.3), V(0, cy, -b.D + 0.1))
	addCap(V(0.3, 0.08, b.D - 0.36), V(-h + 0.1, cy, -b.D * 0.5))
	addCap(V(0.3, 0.08, b.D - 0.36), V(h - 0.1, cy, -b.D * 0.5))
	local ok, ring, center = pcall(Dress.weld, pieces, "RoofCoping", capLook)
	if ok and ring then
		ring.CanCollide = false
		ring.CFrame = b.front.cf * center
		ring.Parent = b.folder
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
	end
	Dress.mass(b.front, "RoofFloor", -h + 0.2, h - 0.2, top - 0.1, top + 0.04, 0.2, b.D - 0.2, {
		color = rgb(118, 120, 122),
		material = CONCRETE,
	})
end

-- ── 1) 강남6길 15: 보담 · (주)바른씨드 (3층 회색 화강석 + 검은 1층 파시아 + 상부 차콜 경사 파라펫) ──
Gangnam6East["강남6길 15"] = function(model: Model)
	local doorU = 2.0
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.2
	local stone: Dress.Look = { color = rgb(156, 156, 158), family = "granite_panel" }
	local darkFascia: Dress.Look = { color = rgb(30, 32, 36), family = "tile_dark" }
	local zinc: Dress.Look = { color = rgb(52, 56, 62), family = "metal_panel" }
	local frameCol = rgb(44, 46, 52)
	local glassCol = rgb(62, 84, 88)

	local hasInterior = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 전면: 검은 기단·파시아 + 좌측 3칸 흰 작업실 창 + 중앙 (주)바른씨드 + 우측 보담 유리문
	local holes: { Dress.Hole } = {
		{ u0 = -4.25, u1 = -1.25, v0 = 0.05, v1 = 2.55 },
		{ u0 = 0.2, u1 = h - 0.55, v0 = 0.02, v1 = 2.58 },
	}
	Dress.wall(F, "GroundWall", -h, h, 0, 3.4, 0.14, darkFascia, holes)
	Dress.box(F, "BlackFascia", 0, 3.16, 0.14, b.W + 0.16, 0.88, 0.26, darkFascia, true)
	-- 좌측 3칸 흰 프레임 창
	Dress.box(F, "WorkshopWall", -2.75, 1.3, 0.08, 3.0, 2.5, 0.08, {
		color = rgb(228, 228, 226),
		family = "painted_concrete",
	}, true)
	curtainBay(F, -2.75, 1.5, 0.14, 2.75, 1.55, 3, 1, rgb(230, 232, 234), rgb(44, 48, 52), 0.14)
	-- 중앙 세로 현판 (주)바른씨드
	Dress.sign(F, -0.68, 1.38, 0.2, 0.62, 2.15, WHITE, {
		{ text = "(주)\n바\n른\n씨\n드", color = INK, sx = 0.78, sy = 0.8, thick = 0.02 },
	}, { lit = false })
	-- 우측 보담 쇼윈도 & 출입구
	if hasInterior then
		shopGlass(F, 0.62, 1.3, 0.84, 2.5, true, rgb(76, 84, 88))
		shopGlass(F, 3.78, 1.3, 1.62, 2.5, true, rgb(76, 84, 88))
	else
		shopGlass(F, 2.4, 1.3, 4.4, 2.5, false, rgb(58, 66, 70))
	end
	Dress.sign(F, 2.65, 3.18, 0.32, 4.15, 0.72, rgb(242, 242, 240), {
		{
			text = "떡공방 / 수제 디저트",
			color = rgb(94, 92, 90),
			x = 0.28,
			y = 0.34,
			sx = 0.44,
			sy = 0.24,
		},
		{ text = "보담", color = INK, x = 0.74, y = 0.52, sx = 0.42, sy = 0.8, thick = 0.028 },
	})
	Dress.plate(F, h - 0.3, "15")

	-- 2·3층 창 + 3층 수평 난간 + 상단 차콜 징크 파라펫(도로쪽 경사띠)
	Dress.window(F, -2.9, 5.4, 2.1, 1.45, { frame = frameCol, glass = glassCol, cols = 2 })
	Dress.window(F, 0.35, 5.4, 2.1, 1.45, { frame = frameCol, glass = glassCol, cols = 2 })
	Dress.window(F, 3.1, 5.55, 0.85, 0.85, { frame = frameCol, glass = glassCol, cols = 1 })
	Dress.window(F, -1.6, 8.65, 3.2, 1.45, { frame = frameCol, glass = glassCol, cols = 2 })
	Dress.window(F, 2.3, 8.65, 1.6, 1.35, { frame = frameCol, glass = glassCol, cols = 2 })
	weldedRail(
		F,
		"Rail3F",
		-1.6,
		7.9,
		0.14,
		3.3,
		0.75,
		8,
		{ color = rgb(172, 176, 180), material = METAL },
		false
	)

	-- 서측면(L, 골목면) 창
	for _, wv in { 5.4, 8.5 } do
		Dress.window(L, -1.6, wv, 2.2, 1.35, { frame = frameCol, glass = glassCol, cols = 2 })
		Dress.window(L, 2.4, wv, 1.8, 1.35, { frame = frameCol, glass = glassCol, cols = 2 })
	end
	Dress.window(R, 0, 5.4, 1.6, 1.2, { frame = frameCol, glass = glassCol, cols = 2 })

	-- 옥상 차콜 금속 경사 파라펫 띠
	cleanParapet(b, TOP, 0.9, zinc, rgb(42, 44, 48))
end

-- ── 2) 강남6길 18: 하늘마루 · 에꼴드 피아노 학원 (noSign=true 3층 코너, 피아노 건반 창 + 옥상 틀 난간) ──
Gangnam6East["강남6길 18"] = function(model: Model)
	local b = openNoSign(model, V(0, 0, -1))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.2
	local pinkStone: Dress.Look = { color = rgb(166, 152, 150), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(44, 46, 52), family = "tile_dark" }
	local warmPortal: Dress.Look = { color = rgb(156, 132, 114), family = "granite_panel" }
	local railLook: Dress.Look = { color = rgb(62, 74, 66), material = METAL }
	local bronzeFrame = rgb(98, 86, 68)
	local yellowGlass = rgb(128, 136, 98)

	-- 1층 통 몸통(비실내) + 2~3층 본체(서측면 R 포함 갈분홍 화강석 통일, mgwCU:166·4KEm:88 실측!)
	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkGranite)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, pinkStone)
	Dress.box(F, "MidBand", 0, 3.62, 0.08, b.W + 0.08, 0.36, 0.16, {
		color = rgb(192, 188, 184),
		family = "granite_panel",
	})
	Dress.box(R, "MidBandR", 0, 2.72, 0.06, R.width + 0.04, 0.24, 0.12, {
		color = rgb(186, 180, 178),
		family = "granite_panel",
	})

	-- 1층 좌측(-u, 동측): 하늘마루 현관 포털 + 번호판 18 + 2~3층 파란 유리 계단실
	local lobU = -5.55
	Dress.box(F, "LobbyPortal", lobU, 1.55, 0.1, 2.85, 3.1, 0.18, warmPortal, true)
	Dress.sign(F, lobU, 2.75, 0.21, 2.5, 0.44, rgb(146, 122, 102), {
		{ text = "하늘마루", color = rgb(72, 54, 40), sx = 0.76, sy = 0.76, thick = 0.02 },
	}, { lit = false })
	Dress.box(F, "LobbyDoor", lobU, 1.18, 0.2, 2.05, 2.3, 0.05, {
		color = rgb(58, 76, 62),
		reflect = 0.2,
	}, true)
	Dress.plate(F, lobU + 1.55, "18")
	curtainBay(F, lobU, 6.85, 0.08, 2.3, 6.2, 2, 4, rgb(156, 134, 88), rgb(52, 124, 178), 0.34)

	-- 1층 중앙~우측: 에꼴드 피아노 학원 흰 유리창 + 건반 무늬 창(실측 mgwCU:166)
	Dress.sign(F, 0.15, 1.48, 0.14, 3.6, 2.35, rgb(236, 236, 238), {
		{
			text = "에꼴드 피아노 학원",
			color = INK,
			x = 0.26,
			y = 0.48,
			sx = 0.42,
			sy = 0.32,
		},
		{
			text = "ECOLE DE PIANO",
			color = rgb(52, 56, 62),
			x = 0.74,
			y = 0.48,
			sx = 0.42,
			sy = 0.28,
		},
	}, { lit = false })
	Dress.sign(F, 4.45, 1.48, 0.14, 4.3, 2.35, rgb(236, 236, 238), {
		{ text = "에꼴드 피아노", color = rgb(44, 48, 54), y = 0.82, sx = 0.76, sy = 0.22 },
	}, { lit = false })
	-- 용접 검정 피아노 건반 패턴(1파트)
	do
		local keyPieces: { BasePart } = {}
		local keyLook: Dress.Look = { color = INK }
		for _, kv in { 0.82, 1.12, 1.58, 1.88, 2.18 } do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(2.15, 0.12, 0.025) * SPM
			p.Position = V(3.65, kv, 0.2) * SPM
			p.Parent = F.parent
			table.insert(keyPieces, p)
		end
		local ok, km, kc = pcall(Dress.weld, keyPieces, "PianoKeys18", keyLook)
		if ok and km then
			km.CanCollide = false
			km.CFrame = F.cf * kc
			km.Parent = F.parent
		else
			for _, p in keyPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end
	-- 중앙 세로 돌출간판(에꼴드 피아노 학원, v=5.7 높이라 도로 간섭 없음)
	Dress.blade(F, -3.55, 5.7, 0.56, 3.4, rgb(236, 234, 228), {
		{
			text = "에\n꼴\n드\n피\n아\n노\n학\n원",
			color = INK,
			sx = 0.72,
			sy = 0.8,
			thick = 0.02,
		},
	})

	-- 2·3층 창(황록색 반사유리)
	for _, wv in { 5.45, 8.55 } do
		Dress.window(
			F,
			-0.45,
			wv,
			2.4,
			1.45,
			{ frame = bronzeFrame, glass = yellowGlass, cols = 2 }
		)
		Dress.window(F, 4.35, wv, 2.4, 1.45, { frame = bronzeFrame, glass = yellowGlass, cols = 2 })
	end

	-- 서측면(R, 골목면 4KEm:88 실측): 1층 작은 흰 피아노 창 3개(빈 판 제거 -> 라벨 표기) + 상단 에꼴드 피아노 간판 + 2·3층 창
	Dress.sign(R, 2.2, 2.85, 0.14, 3.6, 0.52, rgb(32, 34, 38), {
		{ text = "에꼴드 피아노 학원", color = WHITE, sx = 0.88, sy = 0.76 },
	})
	for idx, ru in { -2.2, 0.0, 2.2 } do
		local wtxt = if idx == 2 then "에꼴드 피아노" else "ECOLE\nPIANO"
		Dress.sign(R, ru, 1.35, 0.11, 1.05, 1.55, rgb(232, 232, 234), {
			{ text = wtxt, color = rgb(52, 56, 62), sx = 0.82, sy = 0.56 },
		}, { lit = false })
	end
	for _, wv in { 5.45, 8.55 } do
		Dress.window(R, -1.5, wv, 1.8, 1.35, { frame = bronzeFrame, glass = yellowGlass, cols = 2 })
		Dress.window(R, 2.4, wv, 1.2, 0.9, { frame = bronzeFrame, glass = yellowGlass, cols = 1 })
	end
	Dress.window(L, 0, 5.45, 1.6, 1.2, { frame = bronzeFrame, glass = yellowGlass, cols = 2 })

	-- 옥상 시그니처 녹회색 철재 격자 퍼걸러 파라펫(4면 weldedRail)
	cleanParapet(b, TOP, 0.45, pinkStone, rgb(120, 122, 124))
	weldedRail(F, "RoofPergolaF", 0, TOP + 0.45, -0.1, b.W - 0.3, 1.05, 5, railLook, false, 3)
	weldedRail(b.back, "RoofPergolaB", 0, TOP + 0.45, -0.1, b.W - 0.3, 1.05, 5, railLook, false, 3)
	weldedRail(R, "RoofPergolaR", 0, TOP + 0.45, -0.1, b.D - 0.3, 1.05, 4, railLook, false, 3)
	weldedRail(L, "RoofPergolaL", 0, TOP + 0.45, -0.1, b.D - 0.3, 1.05, 4, railLook, false, 3)
end

-- ── 3) 강남6길 19: 조원경 첼로 · umoo (2층 밝은 은회색 화강석 + 2층 전면 통난간 + 우측 통로) ──
Gangnam6East["강남6길 19"] = function(model: Model)
	local doorU = -0.4
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W * 0.5, 7.0
	local stone: Dress.Look = { color = rgb(186, 188, 190), family = "granite_panel" }
	local darkSteel: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local railLook: Dress.Look = { color = rgb(164, 168, 174), material = METAL }

	local hasInterior = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 전면: 좌측 조원경 첼로 + 중앙 umoo(통행 출입구) + 우측 음영 통로
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.35, u1 = -2.25, v0 = 0.05, v1 = 2.65 },
		{ u0 = -1.85, u1 = 2.15, v0 = 0.02, v1 = 2.65 },
		{ u0 = 2.75, u1 = h - 0.55, v0 = 0.05, v1 = 2.65 },
	})
	-- 좌측 조원경 첼로 쇼윈도 & 간판 + 서측 코너 세로 간판
	shopGlass(F, -4.08, 1.35, 3.65, 2.55, false, rgb(62, 66, 70))
	Dress.sign(F, -4.08, 3.25, 0.22, 3.6, 0.92, rgb(242, 240, 238), {
		{
			text = "조원경\n첼로",
			color = rgb(26, 46, 98),
			sx = 0.82,
			sy = 0.8,
			thick = 0.025,
		},
	})
	Dress.blade(F, -h + 0.08, 4.1, 0.55, 2.4, WHITE, {
		{
			text = "조\n원\n경\n첼\n로",
			color = rgb(26, 46, 98),
			sx = 0.72,
			sy = 0.8,
			thick = 0.02,
		},
	})
	-- 중앙 umoo (출입문 양옆 투명 유리 + 흰 박스 간판 + 건물번호판 19)
	if hasInterior then
		shopGlass(F, -1.6, 1.35, 0.45, 2.55, true, rgb(78, 92, 96))
		shopGlass(F, 1.35, 1.35, 1.55, 2.55, true, rgb(78, 92, 96))
	else
		shopGlass(F, 0.15, 1.35, 3.95, 2.55, false, rgb(64, 76, 80))
	end
	Dress.sign(F, 1.32, 1.45, 0.12, 1.35, 1.1, nil, {
		{ text = "Unfold\nMoments\nOf\nOriginality", color = WHITE, sx = 0.88, sy = 0.78 },
	}, { lit = false })
	Dress.sign(F, -0.25, 3.45, 0.24, 2.35, 0.88, rgb(244, 244, 242), {
		{ text = "umoo", color = INK, y = 0.42, sx = 0.78, sy = 0.56, thick = 0.025 },
		{
			text = "Highend Interior Design",
			color = rgb(88, 90, 94),
			y = 0.78,
			sx = 0.84,
			sy = 0.18,
		},
	})
	Dress.plate(F, -2.05, "19")
	-- 우측 통로 개구부(깊은 음영 벽면)
	Dress.box(
		F,
		"PassageDark",
		4.2,
		1.35,
		-0.35,
		2.95,
		2.6,
		0.06,
		{ color = rgb(34, 36, 40) },
		true
	)
	Dress.box(F, "PassageFrame", 4.2, 2.68, 0.14, 3.1, 0.12, 0.16, darkSteel)

	-- 2층 전면 통유리 띠창 + 전폭 은색 세로살 난간(1파트)
	curtainBay(F, 0, 5.25, 0.07, b.W - 1.2, 1.95, 6, 1, rgb(52, 56, 62), rgb(64, 96, 108), 0.24)
	weldedRail(F, "GuardRail2F", 0, 4.15, 0.2, b.W - 0.6, 1.05, 22, railLook, false)
	Dress.window(
		L,
		0,
		5.2,
		2.2,
		1.35,
		{ frame = rgb(62, 66, 72), glass = rgb(68, 94, 104), cols = 2 }
	)
	cleanParapet(b, TOP, 0.5, stone, rgb(146, 148, 150))
end

-- ── 4) 강남6길 23: 소담 CAFE SODAM (2층 중회색 화강석 코너, 완만한 아치 2칸 + 계단 + 회색 블라인드 + 소형 하늘색 배너 + 동측 버건디 어닝) ──
Gangnam6East["강남6길 23"] = function(model: Model)
	local doorU = 2.6
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W * 0.5, 7.2
	local stone: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local archTrim: Dress.Look = { color = rgb(124, 126, 132), family = "granite_panel" }
	local blindLook: Dress.Look = { color = rgb(104, 108, 112), material = METAL }
	local glassCol = rgb(78, 114, 118)

	local hasInterior = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 전면(F=S): 중회색 석재 완만한 아치 개구부 2칸(좌 u=-3.05, 우 u=+2.80 출입구 + 비충돌 화강석 계단)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.24, stone, {
		{ u0 = -5.15, u1 = -0.95, v0 = 0.05, v1 = 2.54 },
		{ u0 = 0.65, u1 = 4.95, v0 = 0.02, v1 = 2.54 },
	})
	-- 완만한 5분할 석재 아치 테두리(벽면 밀착) + 매입 화강석 계단(통행 보장)
	for _, au in { -3.05, 2.8 } do
		Dress.box(F, "ArchStep", au, 0.06, 0.22, 4.35, 0.12, 0.44, archTrim, false)
		for _, seg in
			{
				{ -1.78, 2.46, 0.88, 0.18 },
				{ -0.92, 2.58, 0.92, 0.09 },
				{ 0.0, 2.62, 0.96, 0.0 },
				{ 0.92, 2.58, 0.92, -0.09 },
				{ 1.78, 2.46, 0.88, -0.18 },
			}
		do
			local sp =
				Dress.box(F, "ArchSeg", au + seg[1], seg[2], 0.12, seg[3], 0.14, 0.26, archTrim)
			sp.CFrame = F.cf
				* CFrame.new(V(au + seg[1], seg[2], 0.12) * SPM)
				* CFrame.Angles(0, 0, seg[4])
		end
	end
	shopGlass(F, -3.05, 1.32, 4.15, 2.42, hasInterior, rgb(56, 62, 66), -0.06)
	if hasInterior then
		shopGlass(F, 1.15, 1.32, 0.98, 2.42, true, rgb(56, 62, 66), -0.06)
		shopGlass(F, 4.25, 1.32, 1.38, 2.42, true, rgb(56, 62, 66), -0.06)
	else
		shopGlass(F, 2.8, 1.32, 4.25, 2.42, false, rgb(56, 62, 66), -0.06)
	end
	-- 유리 뒤 가로 회색 블라인드(용접 1파트씩, 출입문 doorU=2.6±0.95 완전 회피!)
	for idx, span in { { -3.05, 3.85 }, { 4.25, 1.25 } } do
		local bPieces: { BasePart } = {}
		for bi = 0, 9 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(span[2], 0.06, 0.025) * SPM
			p.Position = V(span[1], 0.56 + bi * 0.18, -0.14) * SPM
			p.Parent = F.parent
			table.insert(bPieces, p)
		end
		local ok, bm, bc = pcall(Dress.weld, bPieces, "GreyBlinds23_" .. tostring(idx), blindLook)
		if ok and bm then
			bm.CanCollide = false
			bm.CFrame = F.cf * bc
			bm.Parent = F.parent
		else
			for _, p in bPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end
	-- 중앙 기둥 소형 돌출간판(빈 판 금지 -> 소담) + 우측 아치 내 소형 하늘색 입간판 배너(벽면 파란 글씨 없음!)
	Dress.blade(F, -0.15, 3.05, 0.42, 1.05, rgb(216, 214, 228), {
		{ text = "소\n담", color = rgb(44, 42, 52), sx = 0.68, sy = 0.72, thick = 0.015 },
	})
	Dress.box(F, "BannerStand23", 0.92, 0.04, 0.24, 0.52, 0.08, 0.34, {
		color = rgb(48, 52, 56),
		material = METAL,
	})
	Dress.sign(F, 0.92, 0.78, 0.22, 0.54, 1.28, rgb(138, 198, 232), {
		{
			text = "눈\n꽃\n빙\n수\n개시",
			color = rgb(24, 54, 128),
			sx = 0.68,
			sy = 0.74,
			thick = 0.018,
		},
	}, { lit = false })

	-- 2층 전면 흰 틀 연속 띠창
	curtainBay(F, 0, 5.15, 0.08, b.W - 0.9, 1.85, 4, 1, WHITE, glassCol, 0.24)

	-- 동측면(R=E, 골목면 pLDmb:289 실측): 소담 CAFE SODAM 검정 간판 + 버건디 어닝 + 카페 유리 + 2층 띠창
	Dress.sign(R, -2.4, 3.45, 0.22, 4.8, 0.84, rgb(32, 34, 38), {
		{
			text = "소담",
			color = rgb(238, 224, 206),
			x = 0.28,
			sx = 0.44,
			sy = 0.78,
			thick = 0.022,
		},
		{ text = "CAFE\nSODAM", color = rgb(210, 214, 218), x = 0.68, sx = 0.44, sy = 0.64 },
	})
	Dress.awning(R, -2.4, 2.88, 6.2, 0.55, 0.26, rgb(148, 28, 38))
	curtainBay(R, -2.4, 1.35, 0.08, 5.8, 2.45, 4, 1, rgb(42, 44, 48), rgb(44, 52, 56), 0.18)
	curtainBay(R, -1.6, 5.15, 0.08, 8.6, 1.85, 4, 1, WHITE, glassCol, 0.24)
	cleanParapet(b, TOP, 0.45, stone, rgb(128, 130, 134))
end

-- ── 5) 강남6길 24: 안동 푸줏간 · 한솔 미장원 (2층 갈분홍 벽돌 코너 + 0.5m 흰 화단 + 검은 테 메뉴판 + 소형 반원 차양 + 회색 붓글씨 + 상좌 밝은 클랩보드) ──
Gangnam6East["강남6길 24"] = function(model: Model)
	local doorU = 3.2
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W * 0.5, 6.9
	local brick: Dress.Look = { color = rgb(154, 96, 84), family = "brick_red" }
	local whiteSid: Dress.Look = { color = rgb(224, 222, 216), family = "painted_concrete" }
	local grooveLook: Dress.Look = { color = rgb(176, 174, 168), family = "painted_concrete" }
	local trimDark: Dress.Look = { color = rgb(44, 40, 38), material = METAL }
	local glassCol = rgb(62, 86, 94)

	local hasInterior = finishGround(model, b, doorU, 3.4, brick, brick)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	-- 동북 코너(-u, L 인접) 2층 밝은 수평 클랩보드 마감(PAIRS2/24 + xzXNi:273 실측)
	Dress.box(F, "WhiteCornerF", -h + 1.45, 5.15, 0.06, 2.9, 3.45, 0.12, whiteSid)
	Dress.box(L, "WhiteUpperL", 0, 5.15, 0.06, L.width, 3.45, 0.12, whiteSid)
	do
		local cPieces: { BasePart } = {}
		for ci = 0, 12 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(2.86, 0.025, 0.02) * SPM
			p.Position = V(-h + 1.45, 3.6 + ci * 0.26, 0.13) * SPM
			p.Parent = F.parent
			table.insert(cPieces, p)
		end
		local ok, cm, cc = pcall(Dress.weld, cPieces, "ClapboardF24", grooveLook)
		if ok and cm then
			cm.CanCollide = false
			cm.CFrame = F.cf * cc
			cm.Parent = F.parent
		else
			for _, p in cPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 1층 전면(F=N): 좌측 적벽돌 진열창 + 0.5m 높이 흰 화단 + 검은 테 메뉴판 + 소형 반원 차양 + 회색 붓글씨 '안동 푸줏간'
	Dress.wall(F, "Brick1F", -h, h, 0, 3.4, 0.14, brick, {
		{ u0 = -h + 0.85, u1 = -1.65, v0 = 0.72, v1 = 2.5 },
		{ u0 = 0.35, u1 = 4.55, v0 = 0.02, v1 = 2.55 },
	})
	-- 전면 좌측 0.5m 높이 흰 플랜터 트로프(벽돌 띠 + 흰 마감 + 흙 + 소형 관목, PAIRS2/24 실측!)
	Dress.box(F, "PlanterTrough", -3.35, 0.25, 0.34, 6.4, 0.5, 0.54, {
		color = rgb(232, 230, 226),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "PlanterBrickBand", -3.35, 0.44, 0.35, 6.44, 0.14, 0.56, brick)
	Dress.box(F, "PlanterCap", -3.35, 0.53, 0.35, 6.5, 0.06, 0.6, {
		color = WHITE,
		family = "granite_panel",
	})
	Dress.box(F, "PlanterSoil", -3.35, 0.55, 0.34, 6.1, 0.06, 0.4, {
		color = rgb(78, 58, 44),
		material = Enum.Material.Ground,
	})
	for _, su in { -5.4, -3.6, -1.5 } do
		local wp = (F.cf * CFrame.new(V(su, 0.56, 0.34) * SPM)).Position / SPM
		MeshTemplates.placeShrub(F.parent, {
			positionM = wp,
			sizeM = V(0.55, 0.42, 0.42),
			kind = "pot_plant",
			color = rgb(76, 114, 54),
			role = "LandmarkVegetation",
			name = "TroughShrub24",
			canCollide = false,
			castShadow = false,
		})
	end
	shopGlass(F, -3.88, 1.62, 4.4, 1.72, false, rgb(52, 54, 56))
	Dress.box(F, "LeftWinFrame", -3.88, 2.48, 0.14, 4.46, 0.08, 0.08, trimDark)
	-- 검은 테두리 세로 메뉴판(PAIRS2/24 실측: 검은 프레임 + 2열 정육 메뉴 + 하단 검정 띠)
	Dress.box(F, "MenuFrame24", -1.1, 1.72, 0.15, 0.88, 1.68, 0.06, trimDark)
	Dress.sign(F, -1.1, 1.78, 0.2, 0.78, 1.42, rgb(240, 238, 232), {
		{
			text = "갈비살 · 등심\n육회 · 뭉티기\n국거리 · 불고기\n삼겹살 · 목살",
			color = INK,
			sx = 0.88,
			sy = 0.8,
			thick = 0.015,
		},
	}, { lit = false })
	Dress.sign(F, -1.1, 0.96, 0.2, 0.78, 0.22, INK, {
		{ text = "한우·한돈 정육", color = WHITE, sx = 0.86, sy = 0.72 },
	}, { lit = false })
	-- 중앙~우측 안동 푸줏간 흰 간판 + 회색 붓글씨 + 상단 조명 암 2개 + 소형 반원 아치 차양(doorU=3.2 위, 간판 하단 2.94m와 +4cm 이격!)
	Dress.sign(F, 2.05, 3.46, 0.22, 5.8, 1.04, rgb(240, 238, 236), {
		{
			text = "안동",
			color = rgb(68, 66, 70),
			x = 0.16,
			y = 0.3,
			sx = 0.22,
			sy = 0.36,
			thick = 0.02,
		},
		{
			text = "푸줏간",
			color = rgb(54, 54, 60),
			x = 0.58,
			y = 0.54,
			sx = 0.68,
			sy = 0.78,
			thick = 0.03,
		},
	})
	for _, lu in { 0.8, 3.2 } do
		Dress.box(F, "SignLampArm24", lu, 4.08, 0.34, 0.035, 0.035, 0.44, {
			color = rgb(186, 190, 194),
			material = METAL,
		})
	end
	-- 출입문 위 소형 반원형(아치형) 차양(PAIRS2/24 실측, Cylinder Y=Z=0.44m, 문 상단 2.48m 위 정렬!) + 비충돌 2단 화강석 계단
	local archAwning = Dress.box(F, "HalfRoundAwning24", doorU, 2.68, 0.34, 2.35, 0.44, 0.44, {
		color = rgb(58, 56, 60),
		material = METAL,
	})
	archAwning.Shape = Enum.PartType.Cylinder
	archAwning.CFrame = F.cf * CFrame.new(V(doorU, 2.68, 0.34) * SPM)
	Dress.box(F, "AwningTrim24", doorU, 2.48, 0.56, 2.42, 0.06, 0.08, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(F, "DoorStep24", doorU, 0.08, 0.34, 2.6, 0.16, 0.56, {
		color = rgb(146, 146, 144),
		family = "granite_panel",
	}, false)
	if hasInterior then
		shopGlass(F, 1.3, 1.3, 1.88, 2.48, true, rgb(48, 52, 56))
		shopGlass(F, 4.35, 1.3, 0.38, 2.48, true, rgb(48, 52, 56))
	else
		shopGlass(F, 2.45, 1.3, 4.15, 2.48, false, rgb(48, 52, 56))
	end
	Dress.sign(F, 1.3, 1.85, 0.12, 1.45, 0.56, rgb(34, 34, 38), {
		{ text = "한우전문 · 돼지전문", color = WHITE, sx = 0.88, sy = 0.66 },
	}, { lit = false })
	-- 우측 끝 축산물 도·소매 간판(전화번호 제외)
	Dress.sign(F, 5.65, 3.36, 0.2, 2.2, 0.78, rgb(240, 238, 236), {
		{ text = "축산물 도·소매", color = INK, sx = 0.86, sy = 0.62 },
	})
	-- 동북 코너 세로 간판(푸줏간)
	Dress.blade(F, -h + 0.12, 4.15, 0.56, 2.35, rgb(48, 40, 36), {
		{ text = "푸\n줏\n간", color = rgb(242, 234, 218), sx = 0.74, sy = 0.8, thick = 0.02 },
	})

	-- 2층 창
	Dress.window(F, -1.6, 5.35, 1.9, 1.35, { frame = WHITE, glass = glassCol, cols = 2 })
	Dress.window(F, 3.6, 5.35, 1.9, 1.35, { frame = WHITE, glass = glassCol, cols = 2 })

	-- 동측면(L=E, 골목면): 한솔 미장원 간판(+u=북 코너) + 캐노피 + 유리문 + 2층 창
	Dress.sign(L, 2.35, 3.05, 0.22, 4.8, 0.82, rgb(34, 32, 38), {
		{
			text = "한솔 미장원",
			color = rgb(238, 198, 92),
			sx = 0.82,
			sy = 0.72,
			thick = 0.02,
		},
	})
	Dress.box(L, "SalonCanopy", 2.35, 2.52, 0.26, 4.8, 0.1, 0.45, trimDark)
	curtainBay(L, 2.35, 1.28, 0.08, 4.3, 2.35, 3, 1, rgb(88, 92, 96), rgb(64, 78, 86), 0.2)
	Dress.window(L, -2.4, 1.45, 2.1, 1.25, { frame = WHITE, glass = glassCol, cols = 2 })
	Dress.window(L, -2.4, 5.2, 2.1, 1.3, { frame = WHITE, glass = glassCol, cols = 2 })
	Dress.window(L, 2.4, 5.2, 1.8, 1.3, { frame = WHITE, glass = glassCol, cols = 2 })
	cleanParapet(b, TOP, 0.4, brick, rgb(84, 74, 70))
end

-- ── 6) 강남6길 26: 양푼이 내담 대구뽈찜·탕·아구찜 (F=W, L=N! 매우 짙은 목재 샬레형 + 붓글씨 흰 간판 + 2층 하늘색 커튼 + 목재 울타리·통 + 북측 주황 계단벽) ──
Gangnam6East["강남6길 26"] = function(model: Model)
	local doorU = -1.6
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=W(서측 골목 정면, +u=남 -u=북), L=N(북측 강남6길, -u=동 +u=서)
	local h, TOP = b.W * 0.5, 8.6
	local darkWood: Dress.Look = { color = rgb(36, 28, 24), family = "wood_slat" }
	local orangeWood: Dress.Look = { color = rgb(174, 94, 68), material = WOOD }
	local stoneBase: Dress.Look = { color = rgb(156, 154, 150), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(40, 42, 46), family = "roof_metal" }
	local railWood: Dress.Look = { color = rgb(54, 40, 30), material = WOOD }

	local hasInterior = finishGround(model, b, doorU, 3.4, darkWood, darkWood)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, darkWood)
	-- 경사 박공지붕(F 면 처마, L 면 박공)
	Dress.gable(L, "GableN", TOP, b.D, 1.9, 0.22, darkWood)
	Dress.gable(b.right, "GableS", TOP, b.D, 1.9, 0.22, darkWood)
	Dress.pitched(L, b.D, b.W, TOP, 1.9, 0.32, roofDark)

	-- 1층 서측 정면(F=W): 매우 짙은 목재 기둥·처마·창 + 통행 출입구 + 흰 주간판 '양푼이 대구뽈찜·탕·아구찜'
	Dress.wall(F, "Wood1F", -h, h, 0, 3.4, 0.14, darkWood, {
		{ u0 = -5.6, u1 = 4.2, v0 = 0.02, v1 = 2.6 },
	})
	if hasInterior then
		shopGlass(F, -4.1, 1.32, 2.95, 2.5, true, rgb(56, 46, 40))
		shopGlass(F, 1.75, 1.32, 4.8, 2.5, true, rgb(56, 46, 40))
	else
		shopGlass(F, -0.7, 1.32, 9.7, 2.5, false, rgb(44, 38, 34))
	end
	-- 1층 간판 아래 짙은 목재 경사 처마 띠(PAIRS2/26 실측)
	Dress.box(F, "PorchEave26", -0.8, 2.78, 0.32, 9.6, 0.18, 0.56, darkWood, true)
	Dress.sign(F, -0.8, 3.46, 0.22, 9.5, 1.04, rgb(244, 242, 238), {
		{
			text = "양푼이 내담",
			color = rgb(146, 42, 34),
			x = 0.15,
			y = 0.5,
			sx = 0.24,
			sy = 0.58,
			thick = 0.02,
		},
		{
			text = "대구뽈찜·탕·아구찜",
			color = INK,
			x = 0.62,
			y = 0.44,
			sx = 0.68,
			sy = 0.72,
			thick = 0.032,
		},
		{
			text = "Braised Spicy Seafood   안동본점",
			color = rgb(78, 74, 72),
			x = 0.62,
			y = 0.84,
			sx = 0.64,
			sy = 0.18,
		},
	})
	-- 전면 목재 테라스 난간 + 앞쪽 나무통·배달 바구니(출입문 doorU=-1.6 좌우 분할, 비간섭!)
	weldedRail(F, "DeckRailL", -4.1, 0.05, 0.36, 2.9, 0.98, 8, railWood, false)
	weldedRail(F, "DeckRailR", 1.75, 0.05, 0.36, 4.7, 0.98, 12, railWood, false)
	-- 테라스 통·바구니 소품(PAIRS2/26 실측: 출입문 -1.6±0.95 바깥쪽 u=-4.5/-3.7, +1.8/+2.5)
	for _, br in
		{
			{ -4.65, 0.44, 0.52, rgb(76, 52, 36) },
			{ -3.85, 0.42, 0.52, rgb(42, 86, 138) },
			{ 2.15, 0.44, 0.52, rgb(76, 52, 36) },
			{ 2.85, 0.42, 0.52, rgb(76, 52, 36) },
		}
	do
		local barrel = Dress.box(F, "FrontBarrel26", br[1], br[2], br[3], 0.82, 0.48, 0.48, {
			color = br[4],
			material = WOOD,
		}, true)
		barrel.Shape = Enum.PartType.Cylinder
		barrel.CFrame = F.cf
			* CFrame.new(V(br[1], br[2], br[3]) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end
	Dress.box(F, "YellowCrate26", -4.25, 0.24, 0.22, 0.52, 0.34, 0.36, {
		color = rgb(232, 186, 42),
	})
	-- 북서 코너 세로 간판 마루애
	Dress.blade(F, -h + 0.12, 5.2, 0.52, 2.2, rgb(42, 36, 32), {
		{ text = "마\n루\n애", color = rgb(236, 214, 152), sx = 0.72, sy = 0.8, thick = 0.02 },
	})
	-- 2층 세로형 짙은 목재 틀 창 4칸 + 창 내부 연하늘색 커튼(reflect=0.04로 glassTone 암화 회피, PAIRS2/26 실측!)
	for i = 0, 3 do
		local wu = -4.2 + i * 2.55
		Dress.box(F, "WinFrame26", wu, 5.65, 0.06, 1.16, 1.72, 0.08, darkWood)
		Dress.box(F, "Curtain2F26", wu, 5.65, 0.095, 1.0, 1.56, 0.025, {
			color = rgb(154, 196, 214),
			reflect = 0.04,
		})
	end

	-- 북측면(L=N, 강남6길면): 하단 석재 기단 + 주황 목재 사이딩 외부계단벽 + 2층 마루애포차 발코니
	Dress.box(L, "NorthStoneBase", 0, 0.46, 0.1, L.width - 0.8, 0.92, 0.18, stoneBase, true)
	Dress.box(L, "OrangeSidingE", -2.5, 2.35, 0.1, 5.2, 2.9, 0.16, orangeWood, true)
	local stairWedge = Instance.new("WedgePart")
	stairWedge.Name = "OrangeStairWall"
	stairWedge.Anchored = true
	stairWedge.CanCollide = true
	stairWedge.CanTouch = false
	stairWedge.Size = V(0.16, 2.9, 5.4) * SPM
	stairWedge.CFrame = L.cf
		* CFrame.new(V(2.8, 2.35, 0.1) * SPM)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	stairWedge.Color = orangeWood.color
	stairWedge.Material = WOOD
	stairWedge.Parent = b.folder
	Dress.box(L, "SideWoodDoor", 1.8, 1.35, 0.19, 1.15, 2.1, 0.06, railWood, true)
	Dress.plate(L, -2.1, "26")
	weldedRail(L, "NorthGuardRail", -2.5, 3.85, 0.24, 5.1, 0.95, 14, railWood, false)
	Dress.sign(L, 2.6, 5.35, 0.18, 2.4, 0.95, rgb(242, 240, 236), {
		{ text = "마루애포차", color = INK, sx = 0.84, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.window(
		L,
		-2.5,
		6.2,
		2.2,
		1.4,
		{ frame = rgb(36, 32, 30), glass = rgb(72, 108, 118), cols = 2 }
	)
	Dress.window(L, 2.6, 6.2, 2.0, 1.4, { frame = WHITE, glass = rgb(72, 108, 118), cols = 2 })
end

-- ── 7) 강남6길 28: 화장품도매 중앙유통 (3층 보라 대형 파시아 1m 글자 + 컬러 그래픽 포스터 패널 + 양측 흰·적 세로 간판) ──
Gangnam6East["강남6길 28"] = function(model: Model)
	local b = Dress.open(model, { noRoofGear = true })
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W * 0.5, 10.6
	local beige: Dress.Look = { color = rgb(168, 162, 158), family = "granite_panel" }
	local purpleBoard = rgb(64, 42, 74)

	local hasInterior = finishGround(model, b, b.doorU, 3.4, beige, beige)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, beige)

	-- 1층 전면(F=N, 도로 이격 타이트 -> w <= 0.20m): 1.44m 높이 보라 간판 + 1m급 대형 흰 글씨 '화장품도매'(전화·인물 없음)
	Dress.sign(F, -0.4, 3.24, 0.16, b.W - 1.1, 1.44, purpleBoard, {
		{
			text = "화장품도매",
			color = WHITE,
			x = 0.44,
			y = 0.46,
			sx = 0.72,
			sy = 0.8,
			thick = 0.036,
		},
		{
			text = "피부가\n바뀌는 시간",
			color = rgb(246, 224, 198),
			x = 0.87,
			y = 0.28,
			sx = 0.22,
			sy = 0.34,
		},
		{
			text = "중앙유통",
			color = rgb(232, 224, 238),
			x = 0.76,
			y = 0.84,
			sx = 0.26,
			sy = 0.2,
		},
	})
	-- 쇼윈도(인물 사진·전화번호·빈 판 0건: 컬러 코스메틱 그래픽 포스터 패널 3장 + 출입문 doorU 완전 비간섭!)
	local du28 = b.doorU or 0
	if hasInterior then
		local lW = (du28 - 0.95) - -4.98
		if lW > 0.2 then
			shopGlass(F, (-4.98 + du28 - 0.95) * 0.5, 1.32, lW, 2.48, true, rgb(48, 54, 62))
		end
		local rW = 3.78 - (du28 + 0.95)
		if rW > 0.2 then
			shopGlass(F, (du28 + 0.95 + 3.78) * 0.5, 1.32, rW, 2.48, true, rgb(48, 54, 62))
		end
	else
		shopGlass(F, -0.6, 1.32, 8.75, 2.48, false, rgb(48, 54, 62))
	end
	local posters = {
		{ -4.25, rgb(224, 178, 192), "기초 화장품\n스킨 · 로션", rgb(74, 36, 62) },
		{ -3.02, rgb(196, 174, 212), "마스크팩\n헤어 · 바디", rgb(54, 32, 74) },
		{ -1.78, rgb(234, 212, 184), "화장품\n도 · 소매", rgb(68, 44, 38) },
	}
	for _, ps in posters do
		Dress.sign(F, ps[1], 1.3, 0.12, 1.12, 1.98, ps[2], {
			{ text = ps[3], color = ps[4], sx = 0.86, sy = 0.56, thick = 0.018 },
		}, { lit = false })
	end
	-- 양옆 세로 흰 간판 + 선명한 적홍색 글씨 '화장품도매'(PAIRS2/28 실측: 양측 모두 노출!)
	for _, pu in { -5.35, 4.15 } do
		Dress.sign(F, pu, 1.32, 0.18, 0.72, 2.42, WHITE, {
			{
				text = "화\n장\n품\n도\n매",
				color = rgb(162, 26, 56),
				sx = 0.74,
				sy = 0.8,
				thick = 0.024,
			},
		}, { lit = false })
	end
	-- 우측 끝(+u, 서측 코너): 번호판 28(v=1.9) 아래 국제드림항공여행사(겹침 없음)
	Dress.sign(F, 5.55, 0.96, 0.16, 0.72, 1.48, WHITE, {
		{
			text = "국\n제\n드\n림\n항\n공\n여\n행\n사",
			color = rgb(26, 62, 134),
			sx = 0.72,
			sy = 0.8,
			thick = 0.015,
		},
	}, { lit = false })
	Dress.plate(F, 5.55, "28")

	-- 2~3층 전폭 푸른 반사유리 커튼월(2파트) + 양옆 석재 기둥
	curtainBay(F, 0, 7.05, 0.07, b.W - 1.3, 6.2, 6, 4, rgb(42, 46, 52), rgb(52, 118, 166), 0.34)
	Dress.window(R, 2.5, 5.4, 1.6, 1.3, { frame = INK, glass = rgb(58, 96, 124), cols = 2 })
	Dress.window(R, 2.5, 8.6, 1.6, 1.3, { frame = INK, glass = rgb(58, 96, 124), cols = 2 })
	cleanParapet(b, TOP, 0.5, beige, rgb(138, 136, 134))
end

-- ── 8) 강남6길 31: 한우공방 정하누 (3층 회분홍 화강석 + 좌측 개방 통로·담장 + 좁은 흑석 포털·유리문 + 우측 흰 상가·회색 글씨·노란 상자) ──
Gangnam6East["강남6길 31"] = function(model: Model)
	local doorU = 1.2
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W * 0.5, 10.4
	local pinkGray: Dress.Look = { color = rgb(158, 146, 146), family = "granite_panel" }
	local blackStone: Dress.Look = { color = rgb(36, 36, 40), family = "tile_dark", reflect = 0.05 }
	local glassCol = rgb(78, 108, 118)

	local hasInterior = finishGround(model, b, doorU, 3.4, pinkGray, pinkGray)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, pinkGray)

	-- 1층 전면: 좌측(-h..-4.85) 개방 통로+담장, 중앙좌(-4.85..-2.95) 좁은 흑석 포털+유리문, 우측(-2.95..5.25) 한우공방 정하누
	Dress.wall(F, "Black1F", -h, h, 0, 3.4, 0.14, blackStone, {
		{ u0 = -h + 0.08, u1 = -4.85, v0 = 0.02, v1 = 2.58 },
		{ u0 = -4.55, u1 = -3.35, v0 = 0.05, v1 = 2.45 },
		{ u0 = -2.95, u1 = 5.25, v0 = 0.02, v1 = 2.62 },
	})
	-- 좌측 개방 통로 얕은 매입 바닥 + 낮은 콘크리트 경계벽 + 어두운 후면 벽(z=-0.38..+0.35, ShopFloor 실내 비침범!)
	local passW = -4.85 - (-h + 0.08)
	local passU = (-h + 0.08 - 4.85) * 0.5
	Dress.box(F, "OpenPassageFloor31", passU, 0.04, 0.0, passW, 0.08, 0.72, {
		color = rgb(154, 150, 144),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "OpenPassageWall31", -h + 0.16, 0.56, 0.0, 0.18, 1.12, 0.72, {
		color = rgb(146, 144, 140),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "OpenPassageBack31", passU, 1.32, -0.38, passW, 2.58, 0.06, {
		color = rgb(44, 46, 50),
		family = "painted_concrete",
	}, true)
	-- 좁은 흑석 포털 내 유리문 + 은색 손잡이 바 + 번호판 31(ADT 마크 미배치)
	Dress.box(
		F,
		"LobbyGlass",
		-3.95,
		1.25,
		0.06,
		1.16,
		2.38,
		0.04,
		{ color = rgb(44, 52, 56), reflect = 0.22 },
		true
	)
	Dress.box(F, "LobbyDoorBar", -3.95, 1.18, 0.1, 1.1, 0.04, 0.04, {
		color = rgb(196, 200, 204),
		material = METAL,
	})
	Dress.plate(F, -4.68, "31")
	-- 우측 흰 상가 쇼윈도(밝은 흰 블라인드 마감 + 검은 허리 띠 + 통행 출입문 doorU=1.2 확보!)
	if hasInterior then
		shopGlass(F, -1.35, 1.32, 3.15, 2.55, true, rgb(228, 228, 232))
		shopGlass(F, 3.7, 1.32, 3.05, 2.55, true, rgb(228, 228, 232))
	else
		shopGlass(F, 1.15, 1.32, 8.15, 2.55, false, rgb(228, 228, 232))
	end
	Dress.sign(F, -1.55, 0.92, 0.14, 2.65, 0.14, INK, {
		{ text = "한우공방 정하누", color = WHITE, sx = 0.72, sy = 0.74 },
	}, { lit = false })
	-- 노란 플라스틱 박스 2단 + 빨간 주차금지 볼라드(PAIRS2/31 실측, doorU=1.2와 2.4m+ 이격!)
	for ci = 0, 1 do
		Dress.box(F, "YellowCrate31", -2.35, 0.18 + ci * 0.28, 0.34, 0.56, 0.26, 0.38, {
			color = rgb(232, 178, 36),
		}, true)
	end
	local cone31 = Dress.box(F, "NoParkCone31", -1.45, 0.36, 0.36, 0.72, 0.26, 0.26, {
		color = rgb(208, 62, 46),
	})
	cone31.Shape = Enum.PartType.Cylinder
	cone31.CFrame = F.cf
		* CFrame.new(V(-1.45, 0.36, 0.36) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	-- 중앙 흰 기둥 세로 간판 & 흰 주간판 '한우공방 정하누'(회색 글씨, 전화번호 제외)
	Dress.sign(F, -0.32, 1.32, 0.16, 0.56, 2.45, WHITE, {
		{
			text = "한\n우\n공\n방\n정\n하\n누",
			color = rgb(62, 62, 66),
			sx = 0.72,
			sy = 0.8,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(F, 1.15, 3.35, 0.22, 8.35, 1.08, rgb(242, 240, 240), {
		{
			text = "Korean beef experts",
			color = rgb(98, 96, 98),
			x = 0.22,
			y = 0.22,
			sx = 0.36,
			sy = 0.2,
		},
		{
			text = "한우공방  정하누",
			color = rgb(52, 52, 58),
			x = 0.54,
			y = 0.58,
			sx = 0.84,
			sy = 0.72,
			thick = 0.028,
		},
	})
	-- 서측 코너 돌출 세로 간판(높이 5.4m, lot_280_13 이격 1.38m 확보)
	Dress.blade(F, -h + 0.08, 5.4, 0.6, 3.1, WHITE, {
		{
			text = "한\n우\n공\n방\n정\n하\n누",
			color = rgb(52, 52, 58),
			sx = 0.72,
			sy = 0.8,
			thick = 0.02,
		},
	})

	-- 2·3층 창
	for _, wv in { 5.45, 8.6 } do
		Dress.window(F, -4.6, wv, 0.95, 1.25, { frame = WHITE, glass = glassCol, cols = 1 })
		Dress.window(F, -0.5, wv, 3.0, 1.5, { frame = WHITE, glass = glassCol, cols = 3 })
		Dress.window(F, 3.6, wv, 2.8, 1.5, { frame = WHITE, glass = glassCol, cols = 2 })
	end
	Dress.window(L, 0, 5.45, 1.8, 1.3, { frame = WHITE, glass = glassCol, cols = 2 })
	Dress.window(L, 0, 8.6, 1.8, 1.3, { frame = WHITE, glass = glassCol, cols = 2 })
	cleanParapet(b, TOP, 0.5, pinkGray, rgb(134, 130, 130))
end

-- ── 9) 강남6길 32: 성원빌 · 양푼이고을 (3층 회색 화강석 코너, 동측 골목 L=E 가 주 식당 정면) ──
Gangnam6East["강남6길 32"] = function(model: Model)
	local b = Dress.open(model, { noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=N(강남6길, +u=서 성원빌, -u=동 양푼이고을), L=E(골목면, +u=북 코너)
	local h, TOP = b.W * 0.5, 10.4
	local grayStone: Dress.Look = { color = rgb(156, 156, 160), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 42, 46), family = "tile_dark" }
	local rosePortal: Dress.Look = { color = rgb(164, 134, 120), family = "granite_panel" }
	local woodDark: Dress.Look = { color = rgb(58, 42, 34), material = WOOD }
	local glassCol = rgb(72, 108, 126)

	finishGround(model, b, b.doorU, 3.4, grayStone, grayStone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, grayStone)

	-- 전면(F=N, 도로 이격 타이트 → w <= 0.22m): 좌측 양푼이고을 초록 시트창 + 우측 성원빌 현관·계단실
	Dress.box(F, "DarkFrameF", -2.1, 1.7, 0.08, 9.6, 3.35, 0.14, darkBase, true)
	Dress.sign(F, -2.1, 1.42, 0.17, 7.6, 2.25, rgb(48, 148, 72), {
		{
			text = "양푼이고을   돼지숯불갈비",
			color = rgb(246, 224, 82),
			y = 0.34,
			sx = 0.88,
			sy = 0.34,
			thick = 0.02,
		},
		{
			text = "점심특선 · 냉면 · 국수",
			color = WHITE,
			y = 0.72,
			sx = 0.78,
			sy = 0.24,
		},
	}, { lit = false })
	-- 우측(+u) 성원빌 현관 포털 + 번호판 32 + 파란 유리 계단실
	local lobU = 4.55
	Dress.box(F, "SeongwonPortal", lobU, 1.55, 0.1, 2.9, 3.1, 0.18, rosePortal, true)
	Dress.sign(F, lobU, 2.78, 0.21, 2.4, 0.42, rgb(148, 118, 104), {
		{ text = "성원빌", color = rgb(62, 44, 34), sx = 0.68, sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.box(
		F,
		"SeongwonDoor",
		lobU,
		1.18,
		0.2,
		2.1,
		2.3,
		0.05,
		{ color = rgb(44, 62, 54), reflect = 0.22 },
		true
	)
	Dress.plate(F, lobU - 1.65, "32")
	curtainBay(F, lobU, 6.85, 0.08, 2.35, 6.2, 2, 4, rgb(44, 48, 54), rgb(50, 120, 174), 0.34)
	for _, wv in { 5.45, 8.6 } do
		Dress.window(F, -4.4, wv, 2.3, 1.45, { frame = WHITE, glass = glassCol, cols = 2 })
		Dress.window(F, -0.4, wv, 1.4, 1.25, { frame = WHITE, glass = glassCol, cols = 1 })
	end

	-- 동측면(L=E, 주 식당 정면 '양푼이고을'): 어두운 처마 + 주간판 + 소형 메뉴판 3 + 목재 테라스 난간
	Dress.box(L, "RestCanopy", 0, 3.15, 0.24, L.width - 0.8, 0.22, 0.48, woodDark, true)
	Dress.sign(L, 0.2, 3.72, 0.22, 8.4, 0.92, rgb(32, 34, 38), {
		{
			text = "양푼이고을",
			color = WHITE,
			x = 0.44,
			y = 0.5,
			sx = 0.68,
			sy = 0.76,
			thick = 0.025,
		},
		{
			text = "숯불구이전문점",
			color = rgb(232, 218, 194),
			x = 0.84,
			y = 0.68,
			sx = 0.26,
			sy = 0.26,
		},
	})
	for i, menu in { "돼지왕갈비", "양푼이동태탕", "돼지짜글이" } do
		Dress.sign(L, -2.6 + (i - 1) * 2.8, 4.45, 0.14, 2.2, 0.44, rgb(228, 228, 226), {
			{ text = menu, color = INK, sx = 0.86, sy = 0.72 },
		}, { lit = false })
	end
	curtainBay(L, 0, 1.45, 0.08, L.width - 1.4, 2.55, 5, 1, rgb(42, 36, 32), rgb(52, 46, 42), 0.16)
	weldedRail(L, "RestDeckRail", 0, 0.08, 0.36, L.width - 1.6, 0.9, 18, woodDark, false)
	-- 북동 코너(+u_L) 세로 돌출간판 양푼이고을
	Dress.blade(L, L.width * 0.5 - 0.15, 4.65, 0.56, 2.6, WHITE, {
		{ text = "양\n푼\n이\n고\n을", color = INK, sx = 0.72, sy = 0.8, thick = 0.02 },
	})
	for _, wv in { 5.65, 8.65 } do
		Dress.window(L, -2.5, wv, 2.2, 1.4, { frame = WHITE, glass = glassCol, cols = 2 })
		Dress.window(L, 2.3, wv, 2.2, 1.4, { frame = WHITE, glass = glassCol, cols = 2 })
	end
	cleanParapet(b, TOP, 0.5, grayStone, rgb(134, 136, 140))
end

-- ── 10) 강남6길 35: TeaTime COFFEE (3층 밝은 회색 화강석 + 전폭 진청 간판·빨간 원형 마크 + 빨간 스캘럽 어닝 + 양측 파란 기둥 + 대형 쇼윈도) ──
Gangnam6East["강남6길 35"] = function(model: Model)
	local doorU = -2.2
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W * 0.5, 10.2
	local lightStone: Dress.Look = { color = rgb(172, 174, 178), family = "granite_panel" }
	local cobalt = rgb(30, 72, 158)
	local crimson = rgb(176, 26, 38)
	local skyGlass = rgb(92, 146, 178)

	local hasInterior = finishGround(model, b, doorU, 3.4, lightStone, lightStone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, lightStone)

	-- 1층 전면: 좌·중 TeaTime COFFEE(출입문 + 큰 통유리창) + 우측 계단실 현관
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, lightStone, {
		{ u0 = -5.1, u1 = 2.85, v0 = 0.02, v1 = 2.62 },
		{ u0 = 3.55, u1 = 5.35, v0 = 0.05, v1 = 2.55 },
	})
	-- 전폭 진청 메인 간판(흰 글씨 'TeaTime' + 중앙 빨간 원형 마크 + 'COFFEE' + '정하점', PAIRS2/35 실측!)
	Dress.sign(F, -1.1, 3.52, 0.22, 9.0, 1.24, cobalt, {
		{
			text = "TeaTime",
			color = WHITE,
			x = 0.23,
			y = 0.48,
			sx = 0.38,
			sy = 0.68,
			thick = 0.028,
		},
		{
			text = "COFFEE",
			color = WHITE,
			x = 0.72,
			y = 0.48,
			sx = 0.4,
			sy = 0.68,
			thick = 0.028,
		},
		{ text = "정하점", color = rgb(232, 238, 248), x = 0.9, y = 0.84, sx = 0.16, sy = 0.22 },
	})
	-- 간판 중앙 빨간 원형 마크(Sign 전면 w=0.27 앞쪽 w=0.285 배치!)
	local redCircle = Dress.box(F, "RedCircle35", -1.45, 3.52, 0.285, 0.025, 0.74, 0.74, {
		color = crimson,
	})
	redCircle.Shape = Enum.PartType.Cylinder
	redCircle.CFrame = F.cf
		* CFrame.new(V(-1.45, 3.52, 0.285) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	Dress.box(F, "RedCircleAccent35", -1.45, 3.52, 0.302, 0.26, 0.28, 0.015, { color = WHITE })
	-- 빨간 스캘럽 어닝 + 흰 밸런스 글씨 'TeaTime COFFEE'(AwningValance v=2.33..2.61, w=0.635 전면 정렬!)
	Dress.awning(F, -1.1, 2.86, 8.85, 0.62, 0.26, crimson)
	Dress.sign(F, 1.45, 2.47, 0.65, 3.2, 0.22, nil, {
		{ text = "TeaTime COFFEE", color = WHITE, sx = 0.9, sy = 0.76 },
	}, { lit = false })
	-- 용접 스캘럽 물결 밑단(1파트, AwningValance 하단 2.33 아래 v=2.30 걸침 -> Z-fighting 제거!)
	do
		local scPieces: { BasePart } = {}
		local scLook: Dress.Look = { color = crimson }
		for si = 0, 15 do
			local su = -5.3 + si * 0.56
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.46, 0.1, 0.03) * SPM
			p.Position = V(su, 2.3, 0.62) * SPM
			p.Parent = F.parent
			table.insert(scPieces, p)
		end
		local ok, sm, sc = pcall(Dress.weld, scPieces, "AwningScallop35", scLook)
		if ok and sm then
			sm.CanCollide = false
			sm.CFrame = F.cf * sc
			sm.Parent = F.parent
		else
			for _, p in scPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end
	-- 양측 진청 기둥 + 흰 세로 글씨 '무인카페 / TeaTime COFFEE'(PAIRS2/35 실측: 좌·우 양쪽 모두!)
	for _, cu in { -5.35, 3.12 } do
		Dress.sign(F, cu, 1.32, 0.2, 0.56, 2.52, cobalt, {
			{
				text = "무\n인\n카\n페",
				color = WHITE,
				y = 0.44,
				sx = 0.72,
				sy = 0.66,
				thick = 0.02,
			},
			{ text = "TeaTime\nCOFFEE", color = WHITE, y = 0.86, sx = 0.84, sy = 0.16 },
		})
	end
	-- 우측 기둥 상단 원형 돌출 간판(PAIRS2/35 실측, 붉은 원형 센터 마크 포함!)
	local rndBlade = Dress.box(F, "RoundBlade35", 3.45, 2.28, 0.42, 0.14, 0.56, 0.56, {
		color = WHITE,
		material = METAL,
	})
	rndBlade.Shape = Enum.PartType.Cylinder
	rndBlade.CFrame = F.cf * CFrame.new(V(3.45, 2.28, 0.42) * SPM)
	local rndCenter = Dress.box(F, "RoundBladeRed35", 3.45, 2.28, 0.42, 0.155, 0.38, 0.38, {
		color = crimson,
	})
	rndCenter.Shape = Enum.PartType.Cylinder
	rndCenter.CFrame = F.cf * CFrame.new(V(3.45, 2.28, 0.42) * SPM)
	-- 대형 1층 통유리창(doorU=-2.2 통행 유지, 우측 큰 단일 유리창!)
	if hasInterior then
		shopGlass(F, -4.15, 1.3, 1.85, 2.52, true, rgb(64, 78, 86))
		shopGlass(F, 0.82, 1.3, 4.05, 2.52, true, rgb(64, 78, 86))
	else
		shopGlass(F, -1.1, 1.3, 7.9, 2.52, false, rgb(52, 64, 72))
	end
	Dress.sign(F, 0.82, 1.48, 0.11, 2.8, 0.7, nil, {
		{ text = "Café  우리 지금, 커피 한잔해요", color = WHITE, sx = 0.92, sy = 0.66 },
	}, { lit = false })
	-- 우측 계단실 현관 + 계단창
	Dress.box(
		F,
		"StairDoor",
		4.45,
		1.28,
		0.08,
		1.75,
		2.48,
		0.05,
		{ color = rgb(52, 64, 72), reflect = 0.18 },
		true
	)
	curtainBay(F, 4.45, 5.2, 0.08, 1.85, 2.0, 2, 2, rgb(76, 118, 162), skyGlass, 0.28)
	curtainBay(F, 4.45, 8.5, 0.08, 1.85, 1.8, 2, 2, rgb(76, 118, 162), skyGlass, 0.28)

	-- 2·3층 좌·중 연속 띠창
	curtainBay(F, -1.1, 5.35, 0.08, 8.0, 1.65, 5, 1, WHITE, skyGlass, 0.26)
	curtainBay(F, -1.1, 8.55, 0.08, 8.0, 1.65, 5, 1, WHITE, skyGlass, 0.26)
	Dress.window(L, 0, 5.35, 2.0, 1.3, { frame = WHITE, glass = skyGlass, cols = 2 })
	Dress.window(L, 0, 8.55, 2.0, 1.3, { frame = WHITE, glass = skyGlass, cols = 2 })
	cleanParapet(b, TOP, 0.45, lightStone, rgb(146, 148, 152))
end

-- ── 11) 강남6길 37: 청송 건강원 · 이뻐지개 (3층 은회색 화강석 + 2·3층 가로 안전난간 + 우측 계단실) ──
Gangnam6East["강남6길 37"] = function(model: Model)
	local b = Dress.open(model, { noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W * 0.5, 10.2
	local silverStone: Dress.Look = { color = rgb(192, 196, 198), family = "granite_panel" }
	local railLook: Dress.Look = { color = rgb(174, 178, 184), material = METAL }
	local tealGlass = rgb(88, 138, 146)

	finishGround(model, b, b.doorU, 3.4, silverStone, silverStone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, silverStone)

	-- 1층 좌측 청송 건강원 + 중앙 이뻐지개 + 우측 현관(번호판 37) & 계단실
	Dress.sign(F, -3.55, 3.12, 0.18, 3.7, 0.82, WHITE, {
		{
			text = '<font color="#1E5CA8">청송</font> <font color="#B82C32">건강원</font>',
			color = INK,
			sx = 0.86,
			sy = 0.76,
			thick = 0.022,
		},
	})
	curtainBay(F, -3.55, 1.35, 0.08, 3.5, 2.45, 3, 1, rgb(42, 46, 52), rgb(44, 62, 64), 0.2)

	Dress.sign(F, 0.55, 3.12, 0.18, 3.7, 0.82, WHITE, {
		{ text = "이뻐지개", color = rgb(52, 42, 36), sx = 0.78, sy = 0.76, thick = 0.025 },
	})
	curtainBay(F, 0.55, 1.35, 0.08, 3.5, 2.45, 3, 1, rgb(186, 188, 190), rgb(64, 86, 90), 0.22)

	local lobU = 4.15
	Dress.box(
		F,
		"LobbyGlass",
		lobU,
		1.35,
		0.08,
		2.1,
		2.55,
		0.05,
		{ color = rgb(44, 64, 68), reflect = 0.22 },
		true
	)
	Dress.plate(F, lobU - 1.32, "37")
	curtainBay(F, lobU, 6.8, 0.08, 2.35, 6.4, 2, 4, rgb(64, 72, 78), tealGlass, 0.34)

	-- 2·3층 창 + 가로 안전난간(층당 1파트 weldedRail)
	for _, wv in { 5.45, 8.55 } do
		Dress.window(F, -3.55, wv, 3.1, 1.5, { frame = WHITE, glass = tealGlass, cols = 3 })
		Dress.window(F, 0.55, wv, 3.1, 1.5, { frame = WHITE, glass = tealGlass, cols = 3 })
		weldedRail(F, "SafetyRail", -1.5, wv - 0.78, 0.16, 7.4, 0.78, 4, railLook, false, 4)
	end
	Dress.window(L, 0, 5.45, 1.8, 1.3, { frame = WHITE, glass = tealGlass, cols = 2 })
	Dress.window(L, 0, 8.55, 1.8, 1.3, { frame = WHITE, glass = tealGlass, cols = 2 })
	cleanParapet(b, TOP, 0.45, silverStone, rgb(154, 158, 162))
end

-- ── 12) 강남6길 38: 대가 메기불고기 매운탕 찜 (noSign=true 단층, 0.8m 담장 위 생울타리·관목 + 흰 함석지붕 갈색 현관 오두막 + 빛바랜 적백 지붕 간판 + 벽돌 코너 쿽인) ──
Gangnam6East["강남6길 38"] = function(model: Model)
	local b = openNoSign(model, V(0, 0, -1))
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=N(강남6길, +u=서 목재포치·38, -u=동 생울타리·대가), R=W(골목면)
	local h, TOP = b.W * 0.5, 3.85
	local peach: Dress.Look = { color = rgb(196, 158, 138), family = "dryvit" }
	local quoinBrick: Dress.Look = { color = rgb(156, 88, 72), family = "brick_red" }
	local fadedRedBoard = rgb(198, 146, 140)
	local creamBoard = rgb(232, 222, 206)
	local darkWood: Dress.Look = { color = rgb(78, 52, 36), material = WOOD }
	local whiteTin: Dress.Look = { color = rgb(234, 236, 238), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(58, 60, 66), family = "roof_metal" }

	Dress.mass(F, "GroundCore", -h, h, 0, TOP, 0, b.D, peach)
	-- 완만한 단층 지붕(파라펫 뒤)
	cleanParapet(b, TOP, 0.35, peach, rgb(124, 118, 112))
	Dress.mass(F, "RoofRaise", -h + 0.6, h - 0.6, TOP + 0.1, TOP + 0.65, 1.0, b.D - 0.8, roofDark)

	-- 우측 코너·창 좌우 적벽돌 쿽인(Brick Quoins, PAIRS2/38 실측!)
	do
		local qPieces: { BasePart } = {}
		for _, qu in { h - 0.18, 5.2 } do
			for qi = 0, 5 do
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = V(0.32, 0.36, 0.08) * SPM
				p.Position = V(qu, 0.32 + qi * 0.58, 0.04) * SPM
				p.Parent = F.parent
				table.insert(qPieces, p)
			end
		end
		local ok, qm, qc = pcall(Dress.weld, qPieces, "BrickQuoins38", quoinBrick)
		if ok and qm then
			qm.CanCollide = false
			qm.CFrame = F.cf * qc
			qm.Parent = F.parent
		else
			for _, p in qPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 전면(F=N): 상부 긴 빛바랜 적백 지붕 간판 '대가 메기불고기 매운탕 찜'(좌측 크림 + 우측 빛바랜 적색, 전화번호 제외!)
	Dress.sign(F, -4.45, 3.68, 0.2, 4.2, 1.22, creamBoard, {
		{
			text = "대  가",
			color = rgb(48, 48, 50),
			sx = 0.84,
			sy = 0.78,
			thick = 0.03,
		},
	})
	Dress.sign(F, 0.85, 3.68, 0.2, 6.4, 1.22, fadedRedBoard, {
		{
			text = "메기 · 쏘가리 · 잡고기 · 잉어",
			color = rgb(94, 52, 52),
			y = 0.18,
			sx = 0.86,
			sy = 0.2,
		},
		{
			text = "메기불고기 매운탕 찜",
			color = rgb(138, 28, 34),
			y = 0.58,
			sx = 0.92,
			sy = 0.62,
			thick = 0.028,
		},
	})
	-- 전면 창·출입문 + 좌측 0.82m 담장 위 풍성한 생울타리·관목 화단(placeShrub, 구형·LeafyGrass 금지!)
	Dress.window(
		F,
		-3.8,
		1.85,
		2.4,
		1.35,
		{ frame = rgb(58, 54, 52), glass = rgb(56, 72, 78), cols = 2 }
	)
	Dress.window(
		F,
		-0.4,
		1.85,
		2.2,
		1.35,
		{ frame = rgb(58, 54, 52), glass = rgb(56, 72, 78), cols = 2 }
	)
	Dress.sign(F, -0.4, 2.05, 0.12, 1.9, 0.54, nil, {
		{
			text = "포장됩니다\n민물고기전문",
			color = rgb(42, 96, 178),
			sx = 0.88,
			sy = 0.76,
		},
	}, { lit = false })
	Dress.box(
		F,
		"HedgeWall",
		-4.1,
		0.41,
		0.46,
		6.3,
		0.82,
		0.26,
		{ color = rgb(210, 200, 184), family = "painted_concrete" },
		true
	)
	Dress.box(F, "HedgeSoil38", -4.1, 0.78, 0.26, 6.1, 0.14, 0.34, {
		color = rgb(78, 58, 44),
		material = Enum.Material.Ground,
	})
	for si = 0, 5 do
		local su = -6.7 + si * 1.04
		local shH = if si % 2 == 0 then 0.92 else 1.08
		local wp = (F.cf * CFrame.new(V(su, 0.8, 0.38) * SPM)).Position / SPM
		MeshTemplates.placeShrub(F.parent, {
			positionM = wp,
			sizeM = V(1.18, shH, 0.72),
			kind = if si % 2 == 0 then "hedge" else "boxwood",
			color = if si % 2 == 0 then rgb(52, 82, 42) else rgb(64, 96, 48),
			role = "LandmarkVegetation",
			name = "HedgeShrub38",
			canCollide = false,
			castShadow = true,
		})
	end

	-- 우측(+u) 특징적 갈색 목재 현관 오두막 + 흰 함석 경사 박공지붕 + 콘크리트 계단 + 번호판 38(PAIRS2/38 실측!)
	local pu = 3.85
	Dress.box(F, "PorchBack", pu, 1.25, 0.08, 2.2, 2.35, 0.06, { color = rgb(52, 42, 34) }, true)
	Dress.box(F, "PorchDoorWood", pu, 1.18, 0.44, 1.48, 2.15, 0.08, darkWood, true)
	for _, s in { -1, 1 } do
		Dress.box(F, "PorchSideHut", pu + s * 1.02, 1.15, 0.36, 0.16, 2.25, 0.66, darkWood, true)
		-- 흰 골함석 경사 지붕 슬래브(좌·우 2면 박공)
		local roofSl = Dress.box(
			F,
			"WhiteTinRoof38",
			pu + s * 0.72,
			2.58,
			0.42,
			1.56,
			0.08,
			1.12,
			whiteTin,
			true
		)
		roofSl.CFrame = F.cf
			* CFrame.new(V(pu + s * 0.72, 2.58, 0.42) * SPM)
			* CFrame.Angles(0, 0, -s * 0.36)
	end
	Dress.box(F, "PorchGableTrim", pu, 2.28, 0.94, 2.2, 0.12, 0.08, darkWood)
	Dress.box(F, "PorchSteps38", pu + 0.25, 0.14, 0.72, 2.4, 0.28, 0.48, {
		color = rgb(156, 152, 146),
		family = "painted_concrete",
	}, false)
	Dress.window(
		F,
		6.05,
		1.75,
		1.4,
		1.25,
		{ frame = rgb(62, 58, 54), glass = rgb(64, 82, 88), cols = 1 }
	)
	Dress.plate(F, h - 0.45, "38")
	-- 좌측 끝 세로 간판(전면 코너에 밀착)
	Dress.blade(F, -h + 0.15, 2.75, 0.52, 2.4, creamBoard, {
		{
			text = "메\n기\n불\n고\n기",
			color = rgb(148, 38, 42),
			sx = 0.72,
			sy = 0.8,
			thick = 0.02,
		},
	})

	-- 서측면(R=W, 골목면 o5m1U:95 실측): 상단 간판 + 방범창 + 나무 창고
	Dress.sign(R, 0.4, 3.55, 0.18, 6.8, 0.96, fadedRedBoard, {
		{
			text = "메기불고기 매운탕 찜",
			color = rgb(142, 32, 36),
			sx = 0.88,
			sy = 0.68,
			thick = 0.022,
		},
	})
	Dress.window(
		R,
		0.8,
		1.85,
		1.65,
		1.25,
		{ frame = rgb(164, 168, 174), glass = rgb(62, 74, 82), cols = 2 }
	)
	Dress.box(R, "SideShed", -2.8, 1.15, 0.18, 1.8, 2.2, 0.34, peach, true)
end

-- ── 13) 강남6길 39: 행복빌 · FROM HAIR · GOD SALAD (3층 체크무늬 기둥 + 2개 간판(어두운/흰) + 흰 틀 상가 + 목재 울타리 + 2·3층 전 창 난간) ──
Gangnam6East["강남6길 39"] = function(model: Model)
	local doorU = -0.4
	local b = Dress.open(model, { doorAt = doorU, noRoofGear = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W * 0.5, 10.3
	local taupe: Dress.Look = { color = rgb(174, 162, 156), family = "granite_panel" }
	local quoinDark: Dress.Look = { color = rgb(52, 50, 56), family = "slate_stone" }
	local brownStone: Dress.Look = { color = rgb(104, 80, 70), family = "granite_panel" }
	local redCornice: Dress.Look = { color = rgb(142, 46, 38), family = "metal_panel" }
	local railDark: Dress.Look = { color = rgb(54, 58, 64), material = METAL }
	local whiteFrameLook: Dress.Look = { color = WHITE, material = METAL }
	local woodDeckLook: Dress.Look = { color = rgb(74, 48, 34), material = WOOD }
	local glassCol = rgb(74, 114, 128)

	local hasInterior = finishGround(model, b, doorU, 3.4, taupe, taupe)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, taupe)

	-- 시그니처 체크무늬(바둑판) 어두운 쿽인 블록(좌측 계단실 양옆 + 우측 끝, 1파트 용접!)
	do
		local pieces: { BasePart } = {}
		for _, cu in { -h + 0.24, -2.35, h - 0.24 } do
			for row = 0, 11 do
				local shift = if row % 2 == 0 then -0.12 else 0.12
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = V(0.24, 0.52, 0.08) * SPM
				p.Position = V(cu + shift, 3.72 + row * 0.54, 0.04) * SPM
				p.Parent = F.parent
				table.insert(pieces, p)
			end
		end
		local ok, mesh, center = pcall(Dress.weld, pieces, "CheckerQuoins", quoinDark)
		if ok and mesh then
			mesh.CanCollide = false
			mesh.CFrame = F.cf * center
			mesh.Parent = F.parent
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 1층 좌측 행복빌 현관 + 계단실 유리, 중앙 FROM HAIR(어두운 간판 + 흰 틀 상가), 우측 GOD SALAD(흰 간판 + 흰 틀 + 목재 데크·울타리)
	Dress.wall(F, "GroundWall", -h, h, 0, 3.4, 0.14, taupe, {
		{ u0 = -4.95, u1 = -2.85, v0 = 0.05, v1 = 2.45 },
		{ u0 = -1.95, u1 = 1.15, v0 = 0.02, v1 = 2.65 },
		{ u0 = 1.65, u1 = 5.1, v0 = 0.05, v1 = 2.65 },
	})
	-- 행복빌 현관 + 39 번호판
	Dress.box(F, "HaengbokPortal", -3.9, 2.72, 0.14, 2.35, 0.56, 0.22, brownStone, true)
	Dress.sign(F, -3.9, 2.74, 0.27, 1.6, 0.34, rgb(42, 36, 34), {
		{ text = "행복빌", color = WHITE, sx = 0.78, sy = 0.76, thick = 0.02 },
	})
	Dress.box(
		F,
		"HaengbokDoor",
		-3.9,
		1.24,
		0.08,
		2.05,
		2.4,
		0.05,
		{ color = rgb(44, 58, 62), reflect = 0.2 },
		true
	)
	Dress.plate(F, -4.95, "39")
	curtainBay(F, -3.9, 6.8, 0.08, 2.1, 6.4, 2, 4, WHITE, rgb(76, 126, 146), 0.32)

	-- 중앙 FROM HAIR: 어두운 갈색 파시아 띠 + 소형 밝은 현판 + 흰색 상가 프레임(doorU=-0.4 통행 보장!)
	Dress.box(F, "DarkFascia39", -0.4, 3.05, 0.18, 3.55, 0.64, 0.24, brownStone, true)
	Dress.sign(F, -0.4, 3.05, 0.33, 2.45, 0.42, rgb(242, 240, 238), {
		{ text = "FROM HAIR", color = INK, sx = 0.8, sy = 0.72, thick = 0.022 },
	})
	Dress.box(F, "ShopWhiteTopL", -0.4, 2.64, 0.14, 3.16, 0.1, 0.12, whiteFrameLook)
	Dress.box(F, "ShopWhiteSideL", -1.94, 1.32, 0.14, 0.1, 2.62, 0.12, whiteFrameLook)
	Dress.box(F, "ShopWhiteSideR", 1.14, 1.32, 0.14, 0.1, 2.62, 0.12, whiteFrameLook)
	if hasInterior then
		shopGlass(F, -1.65, 1.32, 0.55, 2.55, true, rgb(70, 74, 78))
		shopGlass(F, 0.85, 1.32, 0.55, 2.55, true, rgb(70, 74, 78))
	else
		shopGlass(F, -0.4, 1.32, 3.05, 2.55, false, rgb(62, 66, 70))
	end

	-- 우측 GOD SALAD: 흰 캔틸레버 간판 + 흰 프레임 상가 + 목재 데크 + 갈색 목재 울타리(PAIRS2/39 실측!)
	Dress.sign(F, 3.4, 3.08, 0.24, 3.85, 0.68, WHITE, {
		{ text = "GOD SALAD", color = INK, sx = 0.78, sy = 0.72, thick = 0.028 },
	})
	Dress.box(F, "SaladWhiteFrameT", 3.4, 2.64, 0.14, 3.5, 0.1, 0.12, whiteFrameLook)
	Dress.box(F, "SaladWhiteDoor", 2.08, 1.32, 0.14, 0.76, 2.54, 0.08, whiteFrameLook)
	shopGlass(F, 3.72, 1.32, 2.65, 2.52, false, rgb(74, 68, 56))
	Dress.box(F, "SaladDeck39", 3.4, 0.1, 0.42, 3.4, 0.2, 0.68, woodDeckLook, true)
	weldedRail(F, "SaladRail", 3.4, 0.2, 0.66, 3.3, 0.76, 12, woodDeckLook, false)

	-- 2·3층 창 + 2층·3층 EVERY 창에 금속 난간 부착(PAIRS2/39 실측!) + 상부 적갈색 처마띠
	for _, wv in { 5.45, 8.65 } do
		Dress.window(F, -0.5, wv, 2.2, 1.5, { frame = WHITE, glass = glassCol, cols = 2 })
		Dress.window(F, 3.2, wv, 2.2, 1.5, { frame = WHITE, glass = glassCol, cols = 2 })
	end
	weldedRail(F, "GuardRail2FL", -0.5, 4.65, 0.22, 2.38, 0.88, 9, railDark, false)
	weldedRail(F, "GuardRail2FR", 3.2, 4.65, 0.22, 2.38, 0.88, 9, railDark, false)
	weldedRail(F, "GuardRail3FL", -0.5, 7.82, 0.22, 2.38, 0.88, 9, railDark, false)
	weldedRail(F, "GuardRail3FR", 3.2, 7.82, 0.22, 2.38, 0.88, 9, railDark, false)
	Dress.window(L, 0, 5.45, 1.6, 1.25, { frame = WHITE, glass = glassCol, cols = 2 })
	Dress.box(F, "RedRoofFascia", 0, TOP + 0.34, 0.16, b.W + 0.35, 0.68, 0.42, redCornice, true)
	cleanParapet(b, TOP, 0.55, taupe, rgb(48, 44, 46))
end

-- ── 14) 강남6길 42: daol 다올 · 동탄순대국 · 연탄석쇠구이 (강남6길×강남1길 남서 코너 3층) ──
Gangnam6East["강남6길 42"] = function(model: Model)
	local b = Dress.open(model, { noRoofGear = true })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right -- F=N(강남6길, +u=서 다올현관), L=E(강남1길, +u=북 코너), R=W(골목)
	local h, TOP = b.W * 0.5, 10.4
	local grayStone: Dress.Look = { color = rgb(156, 150, 150), family = "granite_panel" }
	local brickBase: Dress.Look = { color = rgb(124, 80, 70), family = "brick_red" }
	local roseStone: Dress.Look = { color = rgb(154, 126, 118), family = "granite_panel" }
	local darkChar: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local creamFascia = rgb(244, 240, 232)
	local glassCol = rgb(66, 98, 108)

	finishGround(model, b, b.doorU, 3.4, brickBase, brickBase)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, grayStone)

	-- 전면(F=N, 강남6길): 좌측 동탄순대국·연탄석쇠구이 코너 + 우측(+u) 다올 현관·계단실
	Dress.sign(F, -1.9, 3.22, 0.22, 7.8, 0.96, creamFascia, {
		{
			text = "동탄순대국   연탄석쇠구이",
			color = rgb(72, 34, 28),
			sx = 0.9,
			sy = 0.62,
			thick = 0.025,
		},
	})
	curtainBay(F, -1.9, 1.42, 0.08, 7.2, 2.38, 4, 1, rgb(62, 42, 38), rgb(76, 54, 40), 0.18)
	-- 우측 다올 현관 + 3단 계단(w <= 0.35m) + 스테인드글라스풍 계단실 창
	local lobU = 3.95
	Dress.box(F, "DaolPortal", lobU, 1.55, 0.1, 2.85, 3.1, 0.18, roseStone, true)
	Dress.sign(F, lobU, 2.85, 0.21, 2.2, 0.4, rgb(124, 96, 88), {
		{ text = "다올", color = WHITE, sx = 0.62, sy = 0.72, thick = 0.02 },
	})
	Dress.box(
		F,
		"DaolDoor",
		lobU,
		1.18,
		0.2,
		2.0,
		2.3,
		0.05,
		{ color = rgb(44, 62, 54), reflect = 0.2 },
		true
	)
	Dress.box(
		F,
		"DaolSteps",
		lobU,
		0.18,
		0.28,
		2.4,
		0.36,
		0.34,
		{ color = rgb(146, 144, 142), family = "granite_panel" },
		true
	)
	curtainBay(F, lobU, 6.8, 0.08, 2.15, 6.1, 2, 4, rgb(164, 134, 72), rgb(64, 114, 146), 0.32)

	-- 북동 코너 2~3층 세로 검정 간판 'daol 다올' (F 좌측 + L 우측)
	Dress.sign(F, -4.15, 6.85, 0.16, 1.15, 4.4, rgb(34, 36, 40), {
		{ text = "d\na\no\nl", color = WHITE, y = 0.44, sx = 0.68, sy = 0.72, thick = 0.02 },
		{ text = "다올", color = rgb(212, 214, 218), y = 0.88, sx = 0.68, sy = 0.14 },
	})
	Dress.sign(L, L.width * 0.5 - 1.3, 6.85, 0.16, 1.15, 4.4, rgb(34, 36, 40), {
		{ text = "d\na\no\nl", color = WHITE, y = 0.44, sx = 0.68, sy = 0.72, thick = 0.02 },
		{ text = "다올", color = rgb(212, 214, 218), y = 0.88, sx = 0.68, sy = 0.14 },
	})

	-- 동측면(L=E, 강남1길 정면): 동탄순대국·연탄석쇠구이 간판 + 남측 버건디 어닝 + 코너 난간
	Dress.sign(L, 0, 3.22, 0.22, L.width - 0.5, 0.96, creamFascia, {
		{
			text = "동탄순대국     연탄석쇠구이",
			color = rgb(72, 34, 28),
			sx = 0.9,
			sy = 0.62,
			thick = 0.025,
		},
	})
	Dress.awning(L, -2.8, 2.66, 5.2, 0.48, 0.22, rgb(118, 26, 36))
	curtainBay(L, 0, 1.42, 0.08, L.width - 1.4, 2.38, 5, 1, rgb(62, 42, 38), rgb(76, 54, 40), 0.18)
	weldedRail(L, "CornerRailL", 2.8, 0.08, 0.3, 4.4, 0.85, 12, darkChar, false)

	-- 2·3층 창 + 3층 장식 난간
	for _, wv in { 5.45, 8.6 } do
		Dress.window(F, -0.8, wv, 2.4, 1.4, { frame = WHITE, glass = glassCol, cols = 2 })
		Dress.window(L, -3.4, wv, 2.2, 1.4, { frame = WHITE, glass = glassCol, cols = 2 })
		Dress.window(L, 0.4, wv, 2.4, 1.4, { frame = WHITE, glass = glassCol, cols = 2 })
	end
	weldedRail(F, "GuardRailF3", -0.8, 7.82, 0.18, 2.5, 0.86, 9, darkChar, false)
	weldedRail(L, "GuardRailL3", 0.4, 7.82, 0.18, 2.5, 0.86, 9, darkChar, false)

	-- 서측면(R=W, 골목면): 밝은 외벽 + 붉은 사선 포인트 띠 + 소형 창
	Dress.wall(R, "WestWall", -R.width * 0.5, R.width * 0.5, 3.4, TOP, 0.06, {
		color = rgb(198, 192, 186),
		family = "painted_concrete",
	})
	for _, sOff in { -1.2, 0.6 } do
		local stripe = Dress.box(R, "RedDiag", sOff, 6.9, 0.09, 0.48, 5.6, 0.04, brickBase)
		stripe.CFrame *= CFrame.Angles(0, 0, 0.52)
	end
	Dress.window(R, 3.1, 5.45, 1.4, 1.25, { frame = WHITE, glass = glassCol, cols = 1 })
	Dress.window(R, 3.1, 8.55, 1.4, 1.25, { frame = WHITE, glass = glassCol, cols = 1 })
	cleanParapet(b, TOP, 0.5, grayStone, rgb(42, 44, 48))
end

-- ── 15) 강남6길 43: 롤링라이스 · 영진에셋 (강남6길×강남1길 북서 코너 3층 밝은 회백 화강석) ──
Gangnam6East["강남6길 43"] = function(model: Model)
	local b = Dress.open(model, { noRoofGear = true })
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=S(강남6길, +u=동 코너), R=E(강남1길, -u=남 코너, +u=북 의류매장)
	local h, TOP = b.W * 0.5, 10.5
	local paleStone: Dress.Look = { color = rgb(206, 208, 210), family = "granite_panel" }
	local walnut: Dress.Look = { color = rgb(104, 58, 34), family = "wood_slat" }
	local darkRail: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local skyBlue = rgb(46, 118, 182)
	local tealGlass = rgb(52, 96, 114)

	finishGround(model, b, b.doorU, 3.4, paleStone, paleStone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, paleStone)

	-- 전면(F=S, 강남6길): 좌측 파란 유리 계단실 + 중앙 흰 셔터 + 우측 파란 롤링라이스 간판
	Dress.box(
		F,
		"StairDoor",
		-4.65,
		1.32,
		0.08,
		1.9,
		2.55,
		0.05,
		{ color = rgb(40, 56, 66), reflect = 0.22 },
		true
	)
	curtainBay(F, -4.65, 6.75, 0.08, 2.1, 6.8, 2, 5, rgb(36, 40, 46), rgb(48, 104, 148), 0.34)
	Dress.box(F, "ShutterBay", -1.65, 1.32, 0.08, 2.95, 2.5, 0.06, {
		color = rgb(232, 234, 236),
		family = "metal_panel",
	}, true)
	Dress.sign(F, 2.85, 3.22, 0.2, 5.8, 0.72, skyBlue, {
		{
			text = "롤링라이스  김밥/카페/분식",
			color = WHITE,
			sx = 0.9,
			sy = 0.66,
			thick = 0.02,
		},
	})
	curtainBay(F, 2.85, 1.35, 0.08, 5.4, 2.48, 4, 1, rgb(42, 46, 52), rgb(44, 56, 64), 0.2)

	-- 2층 띠창 + 영진에셋(유리 앞 w=0.14) & 3층 창 + 어두운 난간
	curtainBay(F, 1.25, 5.45, 0.08, 8.2, 1.7, 5, 1, rgb(36, 40, 46), tealGlass, 0.28)
	Dress.sign(F, 1.45, 5.45, 0.15, 7.4, 0.92, nil, {
		{
			text = "영    진    에    셋",
			color = rgb(198, 224, 242),
			sx = 0.9,
			sy = 0.72,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.window(F, -0.8, 8.65, 3.6, 1.6, { frame = rgb(44, 48, 54), glass = tealGlass, cols = 3 })
	Dress.window(F, 3.5, 8.65, 3.6, 1.6, { frame = rgb(44, 48, 54), glass = tealGlass, cols = 3 })
	weldedRail(F, "GuardRailF3", 1.35, 7.8, 0.18, 8.2, 0.92, 24, darkRail, false)

	-- 동측면(R=E, 강남1길 정면 uypUb:267 실측): 남측(-u) 흰 롤링라이스 + 북측(+u) 갈색 목재 파시아 + 목재 데크·격자 난간
	Dress.sign(R, -2.7, 3.22, 0.2, 5.4, 0.78, WHITE, {
		{
			text = "롤링라이스  김밥/카페/비어",
			color = INK,
			sx = 0.9,
			sy = 0.72,
			thick = 0.022,
		},
	})
	curtainBay(R, -2.7, 1.35, 0.08, 5.1, 2.48, 4, 1, rgb(42, 46, 52), rgb(48, 58, 64), 0.2)

	Dress.box(R, "BoutiqueFascia", 2.75, 3.22, 0.16, 5.2, 0.78, 0.26, walnut, true)
	curtainBay(R, 2.75, 1.38, 0.08, 4.85, 2.42, 3, 1, rgb(42, 44, 48), rgb(52, 60, 66), 0.2)
	Dress.sign(R, 1.65, 1.72, 0.15, 0.95, 0.42, rgb(182, 42, 48), {
		{ text = "SALE", color = WHITE, sx = 0.86, sy = 0.78, thick = 0.02 },
	}, { lit = false })
	-- 목재 데크 + 사선 격자(lattice) 난간(uypUb:267 실측!)
	Dress.box(R, "BoutiqueDeck43", 3.1, 0.12, 0.36, 4.2, 0.24, 0.68, walnut, true)
	weldedRail(R, "BoutiqueDeckRail", 3.1, 0.24, 0.62, 4.1, 0.88, 12, walnut, false, 3)

	-- 동측면 2·3층 창 + 2층 영진에셋
	curtainBay(R, -2.6, 5.45, 0.08, 5.0, 1.65, 3, 1, rgb(36, 40, 46), tealGlass, 0.28)
	Dress.sign(R, -2.6, 5.45, 0.15, 4.4, 0.85, nil, {
		{ text = "영 진 에 셋", color = rgb(198, 224, 242), sx = 0.88, sy = 0.7, thick = 0.02 },
	}, { lit = false })
	curtainBay(R, 2.75, 5.45, 0.08, 4.8, 1.65, 3, 1, rgb(36, 40, 46), tealGlass, 0.28)
	Dress.window(R, -2.6, 8.65, 2.4, 1.5, { frame = rgb(44, 48, 54), glass = tealGlass, cols = 2 })
	Dress.window(R, 2.75, 8.65, 2.4, 1.5, { frame = rgb(44, 48, 54), glass = tealGlass, cols = 2 })

	cleanParapet(b, TOP, 0.5, paleStone, rgb(46, 48, 54))
end

return Gangnam6East
