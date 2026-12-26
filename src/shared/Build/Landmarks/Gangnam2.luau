--!strict
-- 강남2길 비아파트 상가·오피스·다가구 11동 (10·14·16·20·22·26·28·32·36·54·64).
-- 강남2길 60-16(apartment)은 제외한다.
-- 근거: 네이버 거리뷰 (p9IgjB6KkO·XBRhADjHC2·Dsz6cMBXs7·Dkkot4DBA_·CXuj5mPQwy·
-- 654aWiJyCV·0iVLMRinOw·Oo5s9KDpLR·zVgymLGkzt·kPPjMWBNXK·pbc4lrnkgT·mUE297ntqM·
-- ChQHfjbt9H·gE2sn_0sMc·-Mb0jm16AO·YC3fkXPlYI·1Ofi5pOWH6·tffQWSgEw4·r-4_cTuhMX·
-- FAdfVuzdNF·dONVmCVM0m·rDXdPGzXqg·UujytnIHiR·9pZmOsoAGm·cLsbz0aEG0·D2A0Dxyy_I).
-- 전화번호·인물·차량번호·URL·정치현수막·상표 도안은 옮기지 않는다.
-- PBR MaterialVariant 와 Dress.weld(창 격자·세로줄·난간)를 써서 파트 예산을 낮춘다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal

local Gangnam2 = {}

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

-- 축정렬 원점에서 멀티 바 격자를 1파트로 용접해 배치(실패 시 단선 폴백)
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
		addPiece(Vector3.new(barT, height + barT, depth), Vector3.new(px, 0, 0))
	end
	for j = 0, rows do
		local py = -height * 0.5 + height * j / rows
		addPiece(Vector3.new(width + barT, barT, depth), Vector3.new(0, py, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(Vector3.new(u, v, w) * SPM) * center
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

-- 2파트 창(WindowGlass + 용접 멀리언 격자): NightLights 호환 유지 + 대형 커튼월·리본창 파트 절약
local function gridWindow(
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
	}
)
	local w = opts.w or 0
	Dress.box(f, "WindowGlass", u, v, w + 0.075, su, sv, 0.03, {
		color = opts.glass or rgb(58, 92, 112),
		reflect = 0.18,
	})
	weldedGrid(
		f,
		"WindowGrid",
		u,
		v,
		w + 0.1,
		su,
		sv,
		opts.cols or 2,
		opts.rows or 1,
		0.06,
		{ color = opts.frame, material = METAL }
	)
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
	weldedGrid(
		f,
		"ShopMullion",
		mid,
		vm,
		if solid then 0.18 else 0.15,
		w,
		h,
		math.max(1, cols),
		1,
		0.05,
		{ color = frame, material = METAL }
	)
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
	local ok, rail = pcall(Dress.weld, pieces, railName or "BalconyRail", iron)
	if ok and rail then
		rail.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, railName or "BalconyRail", u, v0 + h - 0.03, z, width, 0.05, 0.05, iron)
	end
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
		if math.abs(doorTarget) >= 2.4 and math.abs(door) < 2.4 then
			if r1 - 1.05 >= 2.4 then
				door = math.min(r1 - 1.05, 2.8)
			elseif r0 + 1.05 <= -2.4 then
				door = math.max(r0 + 1.05, -2.8)
			end
		end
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

-- 용접 세로 골패널 리브(1파트)
local function verticalSeams(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	step: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local n = math.max(2, math.floor((u1 - u0) / step))
	local span = u1 - u0
	local vh = v1 - v0
	for i = 0, n do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = Vector3.new(0.045, vh, 0.05) * SPM
		p.Position = Vector3.new(-span * 0.5 + span * i / n, 0, 0) * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, "VerticalSeams", look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf
			* CFrame.new(Vector3.new((u0 + u1) / 2, (v0 + v1) / 2, 0.04) * SPM)
			* center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
	end
end

-- 1. 강남2길 10: 2층 높이 검정 세로 골강판 상가 '변호사 안형진 법률사무소'.
-- 근거: p9IgjB6KkO2ACqy9fPAhkg(173°), XBRhADjHC2N10GL67xdUhQ(173°·263°), Dsz6cMBXs7rQkGun_kscKw(173°)
Gangnam2["강남2길 10"] = function(model: Model)
	local panel: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local seamLook: Dress.Look = { color = rgb(34, 38, 44), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 6.2, 3.4, panel)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 6.5

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, panel)
	Dress.parapet(b, TOP, 0.35, panel, rgb(76, 80, 86))
	verticalSeams(F, -h + 0.35, h - 0.35, 3.55, TOP + 0.25, 0.95, seamLook)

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
		2.48,
		panel,
		rgb(36, 40, 44),
		rgb(48, 66, 70)
	)
	-- 우측(+u, 서쪽) 파란 간판 '변호사 안형진 법률사무소' (전화·팩스 제외)
	local s0, s1 = -0.35, h - 0.35
	Dress.sign(F, (s0 + s1) / 2, 2.98, 0.24, s1 - s0, 0.86, rgb(36, 98, 178), {
		{
			text = '변호사 <font color="#F2D04A">안형진</font> 법률사무소',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
end

-- 2. 강남2길 14: 단층 크림 사이딩 박공 상가 '태양광 LED 전문기업'.
-- 근거: Dkkot4DBA_qdHI0v-9Pnpg(173°), XBRhADjHC2N10GL67xdUhQ(173°)
Gangnam2["강남2길 14"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(230, 222, 198), family = "dryvit" }
	local plinth: Dress.Look = { color = rgb(92, 86, 80), family = "slate_stone" }
	local roofMetal: Dress.Look = { color = rgb(58, 64, 68), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, -3.1, 3.4, siding)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.4

	Dress.pitched(F, b.W, b.D, TOP, 1.45, 0.12, roofMetal)
	Dress.gable(F, "FrontGable", TOP, b.W, 1.45, 0.16, siding)
	Dress.gable(b.back, "BackGable", TOP, b.W, 1.45, 0.16, siding)
	-- 하단 석재 걸레받이(좌측 출입문 구간 제외)
	Dress.box(F, "BasePlinth", 1.85, 0.22, 0.16, h + 0.3, 0.44, 0.08, plinth)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-0.55,
		h - 0.65,
		0.72,
		2.38,
		siding,
		INK,
		rgb(46, 56, 60)
	)
	-- 좌측(-u) 출입구 청록 차양 + 양옆 가느다란 기둥
	local doorMid = -3.1
	if not hasShop then
		glazing(F, doorMid - 0.85, doorMid + 0.85, 0.04, 2.32, 2, INK, rgb(44, 54, 58), true)
	end
	local tealCanopy: Dress.Look = { color = rgb(44, 96, 98), material = METAL }
	Dress.box(F, "EntryCanopy", doorMid, 2.52, 0.36, 2.55, 0.16, 0.72, tealCanopy)
	for _, s in { -1.15, 1.15 } do
		Dress.box(F, "CanopyPost", doorMid + s, 1.24, 0.66, 0.07, 2.48, 0.07, tealCanopy)
	end
	-- 우측 창 상단 벽면 간판 '태양광 LED 전문기업'
	Dress.sign(F, 2.15, 2.86, 0.2, 5.1, 0.54, nil, {
		{
			text = "태양광 LED 전문기업",
			color = rgb(118, 42, 36),
			stroke = WHITE,
			sy = 0.76,
			thick = 0.03,
		},
	})
end

-- 3. 강남2길 16: 단층 베이지 평지붕 카센터 '태영카써비스'.
-- 근거: CXuj5mPQwy3ltD2Lkl2TQw(173°), Dkkot4DBA_qdHI0v-9Pnpg(173°)
Gangnam2["강남2길 16"] = function(model: Model)
	local wall: Dress.Look = { color = rgb(218, 214, 200), family = "painted_concrete" }
	local bayDark: Dress.Look = { color = rgb(34, 36, 40) }
	local liftBlue: Dress.Look = { color = rgb(46, 86, 134), material = METAL }
	local trimGreen: Dress.Look = { color = rgb(52, 92, 68), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 2.8, 3.5, wall)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.5

	Dress.parapet(b, TOP, 0.72, wall, rgb(128, 126, 120))
	-- 우측(+u) 사무실 유리창 + 좌측(-u) 개방형 정비 베이
	frontShopWall(
		F,
		h,
		3.5,
		hasShop,
		r0,
		r1,
		door,
		0.35,
		h - 0.45,
		0.14,
		2.42,
		wall,
		INK,
		rgb(52, 64, 70)
	)
	local bayU0, bayU1 = -h + 0.45, -0.55
	local bayMid, bayW = (bayU0 + bayU1) / 2, bayU1 - bayU0
	Dress.box(F, "ServiceBay", bayMid, 1.48, 0.165, bayW, 2.92, 0.06, bayDark)
	Dress.box(F, "BayHeader", bayMid, 2.98, 0.18, bayW + 0.16, 0.12, 0.10, {
		color = rgb(62, 66, 70),
		material = METAL,
	})
	for _, du in { -1.15, 1.15 } do
		Dress.box(F, "LiftPost", bayMid + du, 1.35, 0.20, 0.16, 2.6, 0.06, liftBlue)
	end
	-- 상단 전체 폭 간판 '태 영 카 써 비 스' + 사무실 소형 간판 '태영카써비스 경정비'
	Dress.box(F, "FasciaTrim", 0, 3.46, 0.2, b.W - 0.2, 0.07, 0.08, trimGreen)
	Dress.sign(F, 0, 3.88, 0.22, b.W - 0.25, 0.68, rgb(206, 202, 190), {
		{ text = "태  영  카  써  비  스", color = rgb(44, 78, 58), sy = 0.7, thick = 0.03 },
	})
	Dress.sign(F, (0.35 + h - 0.45) / 2, 2.78, 0.24, 4.1, 0.46, WHITE, {
		{
			text = '<font color="#2B5298">태영카써비스</font> 경정비',
			color = INK,
			sy = 0.72,
			thick = 0.02,
		},
	})
end

-- 4. 강남2길 20: 3층 연회색 화강석 상가(좌 유리 계단탑 + 이룸학원 세로간판 + 2층 우측 석재 액자 패널).
-- 근거: 654aWiJyCV50LehMbV49Cg(173°), kPPjMWBNXK4AhvN-W6Pv7Q(263°)
Gangnam2["강남2길 20"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(186, 186, 188), family = "granite_panel" }
	local trimStone: Dress.Look = { color = rgb(156, 156, 160), family = "granite_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 2.6, 3.4, stone)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local towerU1 = -h + 2.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(134, 136, 140))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		towerU1 + 0.35,
		h - 1.3,
		0.14,
		2.45,
		stone,
		INK,
		rgb(48, 60, 66)
	)
	-- 우측 끝 좁은 통로 음영
	Dress.box(
		F,
		"PassageAlcove",
		h - 0.65,
		1.3,
		0.165,
		0.95,
		2.6,
		0.05,
		{ color = rgb(36, 38, 42) }
	)
	-- 좌측 유리 계단탑 + 세로 파란 간판 '이룸학원'
	Dress.box(
		F,
		"StairDoor",
		(-h + towerU1) / 2,
		1.25,
		0.165,
		1.65,
		2.42,
		0.04,
		{ color = rgb(44, 58, 64), reflect = 0.12 }
	)
	gridWindow(F, (-h + towerU1) / 2, 6.4, 1.85, 6.8, {
		frame = rgb(212, 216, 220),
		glass = rgb(72, 104, 118),
		cols = 2,
		rows = 5,
		w = 0.09,
	})
	Dress.blade(F, -h + 0.14, 7.6, 0.58, 3.6, rgb(32, 68, 128), {
		{ text = "이\n룸\n학\n원", color = WHITE, sy = 0.78 },
	})
	-- 2층: 좌 3칸 창 + 우 석재 액자 부조 패널
	gridWindow(F, -0.35, 5.15, 4.1, 1.65, {
		frame = rgb(216, 220, 224),
		glass = rgb(74, 114, 128),
		cols = 3,
	})
	Dress.box(F, "ReliefFrame", 3.55, 5.15, 0.08, 1.85, 1.75, 0.1, trimStone)
	Dress.box(F, "ReliefCenter", 3.55, 5.15, 0.12, 1.45, 1.35, 0.04, stone)
	-- 3층: 좌 4칸 창 + 우 2칸 창
	gridWindow(F, -0.35, 8.45, 4.2, 1.55, {
		frame = WHITE,
		glass = rgb(72, 108, 122),
		cols = 4,
	})
	gridWindow(F, 3.55, 8.45, 1.65, 1.25, {
		frame = WHITE,
		glass = rgb(72, 108, 122),
		cols = 2,
	})
end

-- 5. 강남2길 22: 3층 따뜻한 회갈색 화강석 모서리 상가 '칠성 꽃 도매'(우 유리 계단탑 + 동측 코너창).
-- 근거: 0iVLMRinOwjttEXPNI46Zg(173°), Oo5s9KDpLRrFm7DFo2xI3w(173°), zVgymLGkztTsNM-AvYq56Q(262°)
Gangnam2["강남2길 22"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(176, 168, 164), family = "granite_panel" }
	local b, hasShop, r0, r1, door = openGround(model, -2.6, 3.4, stone)
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, hl, TOP = b.W / 2, L.width / 2, 10.2
	local towerU0 = h - 2.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(134, 128, 126))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		towerU0 - 0.35,
		0.14,
		2.48,
		stone,
		INK,
		rgb(46, 58, 62)
	)
	-- 1층 '칠성 꽃 도매' 간판 + 파란 건물번호판 22
	local sm, sw = (-h + 0.3 + towerU0 - 0.35) / 2, (towerU0 - 0.35) - (-h + 0.3)
	Dress.sign(F, sm, 2.94, 0.24, sw, 0.72, rgb(238, 240, 228), {
		{
			text = '<font color="#4684B4">칠성</font> <font color="#C8524E">꽃</font> <font color="#529442">도매</font>',
			color = INK,
			sy = 0.72,
			thick = 0.03,
		},
	})
	Dress.plate(F, towerU0 - 0.25, "22")
	-- 북동 코너 흰 세로 간판(실물 노후·판독 불가 → 빈 흰 판)
	Dress.blade(F, -h + 0.14, 6.2, 0.56, 2.8, rgb(232, 234, 232), {})
	-- 우측(+u, 서쪽) 유리 계단탑
	Dress.box(
		F,
		"StairDoor",
		(towerU0 + h - 0.15) / 2,
		1.25,
		0.165,
		1.65,
		2.42,
		0.04,
		{ color = rgb(44, 56, 62), reflect = 0.12 }
	)
	gridWindow(F, (towerU0 + h - 0.15) / 2, 6.45, 1.85, 6.9, {
		frame = WHITE,
		glass = rgb(72, 108, 124),
		cols = 2,
		rows = 6,
		w = 0.09,
	})
	-- 2·3층 정면 창(좌 코너 어두운 틀 + 중 흰 틀)
	gridWindow(F, -3.55, 5.15, 2.45, 1.55, { frame = INK, glass = rgb(46, 54, 60), cols = 2 })
	gridWindow(F, 0.2, 5.15, 1.85, 1.35, { frame = WHITE, glass = rgb(62, 78, 86), cols = 2 })
	gridWindow(F, -3.3, 8.45, 2.85, 1.55, { frame = WHITE, glass = rgb(52, 66, 74), cols = 3 })
	gridWindow(F, 0.2, 8.45, 1.85, 1.35, { frame = WHITE, glass = rgb(62, 78, 86), cols = 2 })
	-- 동쪽 골목면(L, +u 가 북쪽 코너): 1층 쇼윈도·간판 띠 + 2·3층 코너 리본창 + 남쪽 보조창
	glazing(L, 0.8, hl - 0.35, 0.14, 2.48, 3, INK, rgb(44, 54, 58), true)
	Dress.box(L, "CornerFascia", (0.8 + hl - 0.2) / 2, 2.94, 0.16, hl - 1.0, 0.68, 0.08, {
		color = rgb(238, 240, 228),
	})
	for _, v in { 5.15, 8.45 } do
		gridWindow(L, hl - 2.6, v, 4.4, 1.55, {
			frame = INK,
			glass = rgb(44, 52, 58),
			cols = 3,
		})
	end
	glazing(L, -hl + 1.0, -hl + 3.6, 0.45, 2.0, 2, INK, rgb(48, 62, 66), true)
	gridWindow(L, -hl + 2.3, 4.95, 1.65, 1.15, { frame = WHITE, glass = rgb(62, 78, 86), cols = 2 })
end

-- 6. 강남2길 26: 3층 베이지 화강석 코너 카페 건물(남색 띠 간판 + 청록 리본창 + 북서 유리 계단탑).
-- 근거: kPPjMWBNXK4AhvN-W6Pv7Q(173°), pbc4lrnkgTFjhnVrvlOuLQ(173°), 0iVLMRinOwjttEXPNI46Zg(83°)
Gangnam2["강남2길 26"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(186, 180, 174), family = "granite_panel" }
	local navy = rgb(38, 52, 108)
	local tealGlass = rgb(62, 112, 114)
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, stone)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, hr, TOP = b.W / 2, R.width / 2, 10.4
	local towerU0 = h - 2.55

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.52, stone, rgb(138, 134, 130))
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
		2.5,
		stone,
		rgb(96, 92, 86),
		rgb(186, 182, 172)
	)
	-- 1층 남색 카페 띠 간판(불확실 로고 생략, 판독 확실한 영문만 유지) + 번호판 26
	local sm, sw = (-h + 0.2 + towerU0 - 0.2) / 2, (towerU0 - 0.2) - (-h + 0.2)
	Dress.sign(F, sm, 2.94, 0.24, sw, 0.56, navy, {
		{ text = "class", color = WHITE, x = 0.16, sx = 0.24, sy = 0.52 },
		{ text = "COFFEE", color = WHITE, x = 0.78, sx = 0.34, sy = 0.62 },
	})
	Dress.plate(F, h - 0.25, "26")
	-- 우측(+u, 북서 모서리) 청록 유리 계단탑
	Dress.box(
		F,
		"StairDoor",
		(towerU0 + h - 0.45) / 2,
		1.25,
		0.165,
		1.55,
		2.42,
		0.04,
		{ color = rgb(52, 84, 88), reflect = 0.14 }
	)
	gridWindow(F, (towerU0 + h - 0.45) / 2, 6.55, 1.75, 7.1, {
		frame = INK,
		glass = tealGlass,
		cols = 2,
		rows = 6,
		w = 0.09,
	})
	-- 2·3층 청록 가로 리본창
	for _, v in { 5.2, 8.55 } do
		gridWindow(F, sm, v, sw - 0.3, 1.68, {
			frame = INK,
			glass = tealGlass,
			cols = 4,
			rows = 2,
		})
	end
	-- 서쪽 골목면(R, -u 가 북쪽 코너): 1층 카페 창·남색 띠 + 2·3층 긴 청록 리본창
	glazing(R, -hr + 0.35, 2.2, 0.14, 2.5, 4, rgb(96, 92, 86), rgb(186, 182, 172), true)
	Dress.sign(R, (-hr + 0.2 + 2.3) / 2, 2.94, 0.24, 2.3 - (-hr + 0.2), 0.56, navy, {
		{ text = "class", color = WHITE, x = 0.18, sx = 0.24, sy = 0.52 },
		{ text = "COFFEE", color = WHITE, x = 0.8, sx = 0.34, sy = 0.62 },
	})
	for _, v in { 5.2, 8.55 } do
		gridWindow(R, -1.8, v, 8.8, 1.68, {
			frame = INK,
			glass = tealGlass,
			cols = 5,
			rows = 2,
		})
		gridWindow(R, 4.4, v, 2.2, 1.45, {
			frame = INK,
			glass = tealGlass,
			cols = 2,
		})
	end
end

-- 7. 강남2길 28: 3층 진회색 필로티 다가구 '청솔'(좌 하늘색 유리 계단탑 + 우 필로티 주차장 + 3층 줄리엣 발코니).
-- 근거: mUE297ntqMiIQwr9ehQe-Q(173°), pbc4lrnkgTFjhnVrvlOuLQ(173°)
Gangnam2["강남2길 28"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.11, 0, -0.99))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.0
	local darkStone: Dress.Look = { color = rgb(88, 92, 98), family = "slate_stone" }
	local trimDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local split = -h + 2.25

	-- 좌측(-u) 유리 계단탑 + 우측 필로티 개방 주차장(PilotiSlab + LobbyCore 3.6..b.D + PilotiPierR) + 2~3층 본체
	Dress.mass(F, "StairTower", -h, split, 0, TOP, 0, b.D, darkStone)
	Dress.mass(F, "LobbyCore", split, h, 0, 3.4, 3.6, b.D, darkStone)
	Dress.mass(F, "PilotiSlab", split, h, 3.2, 3.55, 0, 3.6, darkStone)
	Dress.box(F, "PilotiPierR", h - 0.34, 1.7, -0.34, 0.68, 3.4, 0.68, darkStone, true)
	Dress.mass(F, "UpperBody", split, h, 3.55, TOP, 0, b.D, darkStone)
	Dress.parapet(b, TOP, 1.1, darkStone, rgb(54, 58, 64))

	-- 좌측 계단탑 1층 현관(미판독 현판 생략) + 2~3층 파란 유리창
	Dress.box(
		F,
		"TowerDoor",
		(-h + split) / 2,
		1.25,
		0.11,
		1.65,
		2.42,
		0.05,
		{ color = rgb(36, 44, 52), reflect = 0.12 }
	)
	gridWindow(F, (-h + split) / 2, 6.75, 1.85, 7.6, {
		frame = rgb(30, 32, 36),
		glass = rgb(62, 118, 162),
		cols = 2,
		rows = 6,
	})
	-- 필로티 상인방 흰 간판 '청솔' (우측 극소 부제 미판독 → 생략)
	local pm = (split + h) / 2
	Dress.sign(F, pm, 3.68, 0.2, 2.05, 0.44, WHITE, {
		{ text = "청솔", color = rgb(68, 74, 82), sy = 0.68 },
	})
	-- 2층 창 2개 + 수평 띠 몰딩
	Dress.box(F, "FloorLedge", pm, 6.82, 0.12, h - split - 0.1, 0.16, 0.2, trimDark)
	for _, u in { split + 1.85, h - 1.55 } do
		gridWindow(F, u, 5.25, 1.95, 1.55, {
			frame = INK,
			glass = rgb(58, 108, 148),
			cols = 2,
		})
	end
	-- 3층 4칸 창 + 실제 3층 주거용 철제 줄리엣 발코니 난간(BalconyRail)
	gridWindow(F, pm, 8.45, 4.9, 1.65, {
		frame = INK,
		glass = rgb(58, 108, 148),
		cols = 4,
	})
	julietRail(F, pm, 7.62, 2.65, 0.92, rgb(28, 30, 34), 0.18, "BalconyRail")
	-- 상단 파라펫 장식 정사각 통풍홈 2×4 (1파트 용접)
	local vents: { BasePart } = {}
	for row = 0, 1 do
		for col = 0, 3 do
			local vp = Instance.new("Part")
			vp.Anchored = true
			vp.Size = Vector3.new(0.24, 0.24, 0.06) * SPM
			vp.Position = Vector3.new((col - 1.5) * 0.52, (row - 0.5) * 0.44, 0) * SPM
			vp.Parent = F.parent
			table.insert(vents, vp)
		end
	end
	local ventLook: Dress.Look = { color = rgb(40, 42, 46) }
	local ok, ventGrid, ventCenter = pcall(Dress.weld, vents, "ParapetAccent", ventLook)
	if ok and ventGrid then
		ventGrid.CanCollide = false
		ventGrid.CFrame = F.cf
			* CFrame.new(Vector3.new(split + 1.43, TOP + 0.56, 0.06) * SPM)
			* ventCenter
		ventGrid.Parent = F.parent
	else
		for _, vp in vents do
			if vp.Parent then
				vp:Destroy()
			end
		end
	end
end

-- 8. 강남2길 32: 3층 연회색 화강석 상가 '법무사 서정대 사무소'(좌 유리 계단탑 + 노란 세로/가로 간판 + 우 통로).
-- 근거: ChQHfjbt9HKYHFwfLKE9mQ(173°), mUE297ntqMiIQwr9ehQe-Q(173°), gE2sn_0sMc1PQTsx-QMKKg(173°)
Gangnam2["강남2길 32"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(176, 178, 182), family = "granite_panel" }
	local yellow = rgb(236, 206, 46)
	local b, hasShop, r0, r1, door = openGround(model, -2.45, 3.4, stone)
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.2
	local towerU1 = -h + 2.15
	local shopU0, shopU1 = towerU1 + 0.1, 3.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(132, 134, 138))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		shopU0,
		shopU1,
		0.92,
		2.48,
		stone,
		INK,
		rgb(52, 74, 96)
	)
	-- 상가 창 하단 청색 필름 띠(문 구간 제외, Front1F 0.14 바깥에 배치, Glass 뒤에 SurfaceGui 없음)
	local filmLo = door + 0.98
	if shopU1 - filmLo > 0.3 then
		Dress.box(
			F,
			"WindowBlueFilm",
			(filmLo + shopU1) / 2,
			0.52,
			0.165,
			shopU1 - filmLo,
			0.78,
			0.04,
			{
				color = rgb(38, 62, 136),
			}
		)
	end
	-- 우측(+u) 차량·보행 통로 음영 + 번호판 32
	Dress.box(F, "RightPassage", 4.45, 1.32, 0.165, 1.5, 2.64, 0.05, {
		color = rgb(34, 36, 40),
	})
	Dress.plate(F, h - 0.23, "32")
	-- 좌측(-u) 유리 계단탑 + 노란 세로 간판 '법무사 서정대 사무소' (전화번호 제외)
	Dress.box(
		F,
		"StairDoor",
		(-h + towerU1) / 2,
		1.25,
		0.165,
		1.55,
		2.42,
		0.04,
		{ color = rgb(44, 56, 62), reflect = 0.12 }
	)
	gridWindow(F, (-h + towerU1) / 2, 6.45, 1.65, 6.8, {
		frame = WHITE,
		glass = rgb(68, 96, 108),
		cols = 2,
		rows = 5,
		w = 0.09,
	})
	Dress.blade(F, -h + 0.14, 6.2, 0.56, 3.6, yellow, {
		{ text = "법무사\n서정대\n사무소", color = INK, sy = 0.76 },
	})
	-- 1층 노란 가로 간판 + 하단 적색 포인트 띠(전화·팩스 제외)
	local sm, sw = (shopU0 + shopU1) / 2, shopU1 - shopU0 - 0.3
	Dress.sign(F, sm, 2.98, 0.24, sw, 0.76, yellow, {
		{
			text = "법무사 서정대 사무소",
			color = rgb(28, 38, 68),
			sy = 0.72,
			thick = 0.03,
		},
	})
	Dress.box(F, "SignRedTrim", sm, 2.54, 0.24, sw, 0.12, 0.08, { color = rgb(192, 52, 46) })
	-- 2층 5칸 가로 리본창 + 3층 2개 창
	gridWindow(F, 1.0, 5.25, 7.9, 1.45, { frame = WHITE, glass = rgb(72, 108, 120), cols = 5 })
	gridWindow(F, -0.35, 8.45, 3.5, 1.55, { frame = WHITE, glass = rgb(72, 108, 120), cols = 3 })
	gridWindow(F, 3.55, 8.45, 2.2, 1.25, { frame = WHITE, glass = rgb(72, 108, 120), cols = 2 })
	-- 동측 공터 방향(L) 소형 측면창
	for _, v in { 5.25, 8.45 } do
		gridWindow(L, 0.5, v, 2.0, 1.2, { frame = WHITE, glass = rgb(66, 94, 106), cols = 2 })
	end
end

-- 9. 강남2길 36: 3층 연회색 화강석 상가 '변호사 김희수 법률사무소'(좌 유리 계단탑 + 남색 간판 + 우 통로).
-- 근거: -Mb0jm16AOu-k2OuhGJt3Q(173°), YC3fkXPlYIKcATmoSOG9Sg(173°), gE2sn_0sMc1PQTsx-QMKKg(173°)
Gangnam2["강남2길 36"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(178, 180, 184), family = "granite_panel" }
	local navy = rgb(30, 44, 78)
	local b, hasShop, r0, r1, door = openGround(model, 2.45, 3.4, stone)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 10.2
	local towerU1 = -h + 2.55
	local shopU0, shopU1 = towerU1 + 0.4, h - 2.15

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(134, 136, 140))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		shopU0,
		shopU1,
		0.14,
		2.48,
		stone,
		INK,
		rgb(48, 60, 68)
	)
	-- 좌측 유리 계단탑 + 번호판 36 + 우측 통로 음영
	Dress.box(
		F,
		"StairDoor",
		(-h + towerU1) / 2,
		1.25,
		0.165,
		1.85,
		2.42,
		0.04,
		{ color = rgb(44, 56, 62), reflect = 0.12 }
	)
	gridWindow(F, (-h + towerU1) / 2, 6.45, 2.0, 6.8, {
		frame = WHITE,
		glass = rgb(72, 104, 118),
		cols = 2,
		rows = 5,
		w = 0.09,
	})
	Dress.plate(F, towerU1 + 0.18, "36")
	Dress.box(F, "RightPassage", h - 1.15, 1.32, 0.165, 1.55, 2.64, 0.05, {
		color = rgb(34, 36, 40),
	})
	-- 1층 남색 간판 '변호사 김희수 법률사무소' (전화·팩스 제외)
	local sm, sw = (shopU0 + shopU1) / 2, shopU1 - shopU0 + 0.1
	Dress.sign(F, sm, 2.96, 0.24, sw, 0.82, navy, {
		{ text = "변호사 김희수 법률사무소", color = WHITE, sy = 0.68, thick = 0.03 },
	})
	-- 2층 4칸 가로 리본창 + 3층 2개 창
	gridWindow(F, 1.05, 5.25, 7.6, 1.45, { frame = WHITE, glass = rgb(74, 110, 124), cols = 4 })
	gridWindow(F, -0.35, 8.45, 3.5, 1.55, { frame = WHITE, glass = rgb(74, 110, 124), cols = 3 })
	gridWindow(F, 3.55, 8.45, 2.2, 1.25, { frame = WHITE, glass = rgb(74, 110, 124), cols = 2 })
	-- 서측 공터 방향(R) 소형 측면창
	for _, v in { 5.25, 8.45 } do
		gridWindow(R, -0.5, v, 2.0, 1.2, { frame = WHITE, glass = rgb(66, 94, 106), cols = 2 })
	end
end

-- 10. 강남2길 54: 4층 대형 코너 오피스 빌딩 '법조타운'(동·북 양면 도로, 북동 청록 커튼월 + 법무·변호사 간판).
-- 주: rot=-83.2, facing="north" → b.front=동쪽(강남2길 남북지선, 25.2m), N=북쪽(강남2길 본선, 18.4m).
-- 근거: 1Ofi5pOWH61iZl84bGcroA(173°), tffQWSgEw42s6KLCkz7yCg(173°), r-4_cTuhMX_ZgcFUo-YXaA(173°),
-- FAdfVuzdNFQAbOP14lkcDQ(264°), dONVmCVM0maQrsOpUzmdtA(264°), rDXdPGzXqggr4NxXRsJUHw(264°)
Gangnam2["강남2길 54"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(206, 208, 210), family = "granite_panel" }
	local bronze = rgb(66, 60, 56)
	local navy = rgb(38, 56, 114)
	local royalBlue = rgb(34, 92, 174)
	local tealGlass = rgb(62, 122, 138)
	local b, hasShop, r0, r1, door = openGround(model, 9.2, 3.6, stone)
	if not b then
		return
	end
	local E = b.front -- 동면(25.2m): -u=남(계단탑), +u=북(북동 커튼월 코너)
	local N = faceToward(b, Vector3.new(0, 0, -1)) -- 북면(18.4m): -u=동(북동 커튼월), +u=서(계단탑)
	local he, hn, TOP = E.width / 2, N.width / 2, 13.8

	Dress.mass(E, "UpperBody", -he, he, 3.6, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(124, 128, 134))

	-- 동면(E) 1층: 남쪽 계단탑 현관 + 3개 점포(행정사 남규덕·KT telecop·법무사 권기원)
	frontShopWall(
		E,
		he,
		3.6,
		hasShop,
		r0,
		r1,
		door,
		-he + 4.1,
		he - 0.5,
		0.14,
		2.52,
		stone,
		INK,
		rgb(46, 62, 68)
	)
	local seU = -he + 1.95
	Dress.box(E, "StairDoorE", seU, 1.28, 0.165, 2.35, 2.48, 0.04, {
		color = rgb(44, 58, 66),
		reflect = 0.14,
	})
	Dress.sign(E, seU, 2.96, 0.24, 3.1, 0.56, bronze, {
		{ text = "법 조 타 운", color = rgb(232, 224, 210), sy = 0.68 },
	})
	gridWindow(E, seU, 8.7, 2.8, 9.6, {
		frame = INK,
		glass = rgb(58, 114, 146),
		cols = 2,
		rows = 6,
	})
	Dress.sign(E, -5.4, 3.0, 0.24, 5.4, 0.84, rgb(28, 84, 58), {
		{
			text = '행정사 <font color="#E6C256">남규덕</font> 사무소',
			color = WHITE,
			sy = 0.62,
			thick = 0.03,
		},
	})
	Dress.sign(E, -0.35, 3.0, 0.24, 4.2, 0.84, rgb(234, 236, 238), {
		{
			text = '<font color="#C83630">kt</font> telecop',
			color = INK,
			sy = 0.66,
			thick = 0.02,
		},
	})
	Dress.sign(E, 5.6, 3.0, 0.24, 7.2, 0.84, navy, {
		{ text = "법무사 권기원 사무소", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	-- 동면(E) 2~4층 중앙 리본창 + 북동 코너 4층 커튼월('영창필름') + 세로 간판
	for _, v in { 5.3, 8.7, 12.1 } do
		gridWindow(E, -0.15, v, 15.6, 1.92, { frame = INK, glass = tealGlass, cols = 8 })
	end
	gridWindow(E, he - 2.1, 8.7, 3.7, 9.8, {
		frame = INK,
		glass = tealGlass,
		cols = 3,
		rows = 6,
	})
	Dress.sign(E, he - 2.2, 6.95, 0.24, 3.2, 0.72, WHITE, {
		{ text = "영창필름", color = INK, sy = 0.68, thick = 0.02 },
	})
	Dress.blade(E, he - 0.14, 5.6, 0.58, 3.4, navy, {
		{ text = "법무사\n권기원\n사무소", color = WHITE, sy = 0.74 },
	})

	-- 북면(N, 강남2길 본선): 좌 북동 커튼월 + 중 '변호사 강성구 / 법무법인 소예 / 변호사 황재선' + 우 '법조타운' 계단탑
	glazing(N, -hn + 0.4, hn - 3.35, 0.14, 2.52, 7, INK, rgb(46, 62, 68), true)
	Dress.sign(N, -hn + 1.9, 3.0, 0.24, 3.2, 0.84, navy, {
		{ text = "법무사 권기원", color = WHITE, sy = 0.58, thick = 0.02 },
	})
	gridWindow(N, -hn + 1.9, 8.7, 3.2, 9.8, {
		frame = INK,
		glass = tealGlass,
		cols = 2,
		rows = 6,
	})
	Dress.sign(N, 0.4, 3.0, 0.24, 10.0, 0.86, royalBlue, {
		{ text = "법률사무소 변호사 강성구", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	for _, v in { 5.3, 8.7, 12.1 } do
		gridWindow(N, 0.4, v, 10.2, 1.92, { frame = INK, glass = tealGlass, cols = 6 })
	end
	Dress.sign(N, -1.85, 7.0, 0.24, 5.6, 1.02, WHITE, {
		{ text = "법무법인 소예", color = navy, sy = 0.68, thick = 0.03 },
	})
	Dress.sign(N, 3.25, 7.0, 0.24, 4.3, 1.02, royalBlue, {
		{ text = "변호사 황재선", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	local nwU = hn - 1.65
	Dress.box(N, "StairDoorN", nwU, 1.28, 0.11, 2.25, 2.48, 0.05, {
		color = rgb(44, 58, 66),
		reflect = 0.14,
	})
	Dress.sign(N, nwU, 2.96, 0.24, 2.75, 0.56, bronze, {
		{ text = "법 조 타 운", color = rgb(232, 224, 210), sy = 0.68 },
	})
	gridWindow(N, nwU, 8.7, 2.55, 9.6, {
		frame = INK,
		glass = rgb(58, 114, 146),
		cols = 2,
		rows = 6,
	})
	Dress.blade(N, hn - 0.14, 5.6, 0.58, 3.2, navy, {
		{ text = "변호사\n강성구", color = WHITE, sy = 0.76 },
	})
end

-- 11. 강남2길 64: 3층 대칭 밝은 회색 화강석 사옥 '법무사 박세동 / 변호사 권영법'(중앙 돌출 기둥·캐노피 + 동·서 측면창).
-- 근거: UujytnIHiRDXLAtr7QXvbA(173°), 9pZmOsoAGm7PG4OZ1BICaA(173°), cLsbz0aEG0V2yXdv9u0JAQ(173°),
-- FAdfVuzdNFQAbOP14lkcDQ(84°), D2A0Dxyy_ILysUCkyq7bOQ(173°)
Gangnam2["강남2길 64"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(208, 210, 212), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(62, 66, 70), family = "slate_stone" }
	local navy = rgb(36, 48, 86)
	local tealGlass = rgb(68, 118, 116)
	local gold = rgb(222, 168, 66)
	local b, hasShop, r0, r1, door = openGround(model, 2.5, 3.6, stone)
	if not b then
		return
	end
	local F, R, L = b.front, b.right, b.left
	local h, TOP = b.W / 2, 10.8

	Dress.mass(F, "UpperBody", -h, h, 3.6, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.52, stone, rgb(126, 130, 134))
	frontShopWall(
		F,
		h,
		3.6,
		hasShop,
		r0,
		r1,
		door,
		-3.4,
		3.4,
		0.14,
		2.52,
		stone,
		INK,
		rgb(52, 74, 78)
	)
	-- 중앙 출입부 좌우 수직 석재 기둥 + 어두운 평캐노피(돌출 0.84m <= 0.90m) + 낮은 석재 기단 계단
	for _, s in { -4.35, 4.35 } do
		Dress.box(F, "CenterPier", s, TOP / 2, 0.14, 1.05, TOP, 0.28, stone)
	end
	Dress.box(F, "EntryCanopy", 0, 2.74, 0.42, 7.2, 0.24, 0.84, {
		color = rgb(44, 46, 50),
		material = METAL,
	})
	Dress.box(F, "EntryStep", 0, 0.18, 0.32, 7.4, 0.36, 0.64, darkBase)
	-- 중앙부 간판: 1층 '변호사 권영법', 2층 유리 '법무사 박세동', 3층 금색 입체문자 '법무사 박세동' (전화번호 제외)
	Dress.sign(F, 0, 2.38, 0.27, 4.6, 0.48, rgb(32, 38, 52), {
		{ text = "변호사 권영법", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	gridWindow(F, 0, 5.2, 6.5, 1.92, { frame = INK, glass = tealGlass, cols = 4 })
	Dress.sign(F, 0, 5.25, 0.22, 4.6, 0.56, rgb(224, 232, 230), {
		{ text = "법무사  박세동", color = INK, sy = 0.72, thick = 0.02 },
	})
	Dress.sign(F, 0, 7.12, 0.22, 5.4, 0.72, nil, {
		{ text = "법무사 박세동", color = gold, stroke = INK, sy = 0.78, thick = 0.04 },
	})
	gridWindow(F, 0, 8.9, 6.5, 1.92, { frame = INK, glass = tealGlass, cols = 5 })
	-- 좌·우 대칭 날개 1~3층 청록 가로창
	for _, wu in { -8.35, 8.35 } do
		glazing(F, wu - 3.1, wu + 3.1, 0.72, 2.52, 4, INK, tealGlass, true)
		Dress.box(F, "WingPlinth", wu, 0.36, 0.14, 6.4, 0.72, 0.16, darkBase)
		for _, v in { 5.2, 8.9 } do
			gridWindow(F, wu, v, 6.2, 1.92, {
				frame = INK,
				glass = tealGlass,
				cols = 4,
				rows = 2,
			})
		end
	end
	-- 동·서 코너 남색 세로 간판
	Dress.blade(F, -h + 0.14, 2.7, 0.56, 2.6, navy, {
		{ text = "변호사\n권영법", color = WHITE, sy = 0.76 },
	})
	Dress.blade(F, h - 0.14, 5.6, 0.56, 3.2, navy, {
		{ text = "법무사\n박세동", color = WHITE, sy = 0.76 },
	})
	-- 서쪽 지선 도로면(R, x=391 방향): 1~3층 청록 창 + '변호사 권영법 / 법무사 박세동 사무소'
	glazing(R, -4.4, 4.4, 0.14, 2.52, 5, INK, tealGlass, true)
	Dress.sign(R, -1.5, 2.86, 0.24, 4.6, 0.56, rgb(32, 38, 52), {
		{ text = "변호사 권영법", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	gridWindow(R, 0, 5.2, 8.4, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	Dress.sign(R, 0.6, 5.25, 0.22, 4.8, 0.56, rgb(32, 38, 46), {
		{ text = "법무사 박세동 사무소", color = WHITE, sy = 0.68, thick = 0.02 },
	})
	Dress.sign(R, -1.6, 7.12, 0.22, 4.8, 0.68, nil, {
		{ text = "법무사 박세동", color = gold, stroke = INK, sy = 0.76, thick = 0.04 },
	})
	gridWindow(R, 0, 8.9, 8.4, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	-- 동쪽 모서리면(L, x=423 방향): 1~3층 청록 창
	glazing(L, -3.9, 3.9, 0.72, 2.52, 4, INK, tealGlass, true)
	for _, v in { 5.2, 8.9 } do
		gridWindow(L, 0, v, 7.8, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	end
end

return Gangnam2
