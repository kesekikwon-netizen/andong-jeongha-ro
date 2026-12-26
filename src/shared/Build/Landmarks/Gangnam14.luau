--!strict
-- 강남14길 상가·모텔·시설 13동 (16·28·34×2·52×2·56·62·65·66×2·76·81).
-- 근거: 네이버 거리뷰 (DFuepqQzoZ·aUkbN3aKyF·xZonsIN3rr·yYu9y4k1dB·cXLHtI2BJq·
-- FwxvzuvHTj·DkbEvRsCXN·8Vh2yTxhBN·vbN3CeoljR·a4IdsDXOhO·SIn3x9H34L·ZyBL5Yr19N·
-- H1BvaZocR8·xwyhg0mijO·6YkZTBCyrF·sQYj2TuaSD·TnXF9A21GP·744SlLGg3L·zlxBF5lT-T·
-- Bt31wspCfL·oYPthpxX52·oCJQwE2NQc·mia_Z0C7Ad·lNmk7o_s65·vrmXM1Bte-·lZaIAylA91·
-- DIwzSWXf7W·h38ILhsmmR·gfSByPoVsL·rVRjs8y3Pq·xlB5q_biX6·zuiAo_q71s·m_3rSVwqzB·
-- RVfULeQuxw·Wc12EAxakF).
-- 전화번호·인물·차량번호·URL·상표 도안·구형 관목은 넣지 않는다.
-- PBR MaterialVariant 와 Dress.weld 를 사용해 동당 ~30~48파트로 유지한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal

local Gangnam14 = {}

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
	if opts.everything then
		model:SetAttribute("interior", nil)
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
	solid: boolean?,
	wOff: number?
)
	if u1 - u0 < 0.2 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	local wz = wOff or (if solid then 0.165 else 0.12)
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.12 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	local mw = if solid then wz + 0.02 else wz + 0.03
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, mw, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, mw, w, 0.055, 0.06, fl)
end

-- 1층 실내(ShopFloor) 유무에 따라 실내 보존 또는 통 몸통을 자동 선택한다.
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

-- 비중첩 개구부로 1층 정면 벽과 유리창을 채운다(FillerE 위는 불투명 유리).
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

-- 모텔 1층 드라이브인 주차장 입구(어두운 개구 + 수직 줄무늬 가림막, 용접 1파트).
-- 개방 출입구(doorU)와 겹치면 불투명 배경을 생략하고 상단 2.15m 이상에만 커튼 자락을 달아 통행을 100% 보장한다.
local function garageCurtain(
	f: Dress.Face,
	u: number,
	w: number,
	h: number,
	stripeA: Color3,
	stripeB: Color3,
	openDoorU: number?
)
	local blockedByDoor = openDoorU ~= nil
		and math.abs((openDoorU :: number) - u) < (w * 0.5 + 1.05)
	if not blockedByDoor then
		Dress.box(f, "GarageVoid", u, h / 2, 0.165, w, h, 0.04, { color = rgb(16, 18, 22) })
	end
	local stripH = if blockedByDoor then 0.42 else 1.42
	local stripY = h - stripH * 0.5
	local strips = math.max(4, math.floor(w / 0.42))
	local sw = w / strips
	local piecesA: { BasePart } = {}
	local piecesB: { BasePart } = {}
	for i = 0, strips - 1 do
		local pu = u - w / 2 + (i + 0.5) * sw
		local list = if i % 2 == 0 then piecesA else piecesB
		table.insert(
			list,
			Dress.box(f, "Strip", pu, stripY, 0.195, sw * 0.88, stripH, 0.03, {
				color = if i % 2 == 0 then stripeA else stripeB,
			})
		)
	end
	if #piecesA > 0 then
		local uA = Dress.weld(piecesA, "GarageCurtainA", { color = stripeA })
		uA.Parent = f.parent
	end
	if #piecesB > 0 then
		local uB = Dress.weld(piecesB, "GarageCurtainB", { color = stripeB })
		uB.Parent = f.parent
	end
end

-- 동일 이름 형제 모델을 빠짐없이 찾아 처리하는 헬퍼
local function dressAll(model: Model, name: string, fn: (Model) -> ())
	local parent = model.Parent
	if parent then
		for _, sibling in parent:GetChildren() do
			if
				sibling:IsA("Model")
				and sibling.Name == name
				and not sibling:FindFirstChild("Landmark")
			then
				fn(sibling)
			end
		end
	elseif not model:FindFirstChild("Landmark") then
		fn(model)
	end
end

local function modelPosM(m: Model): Vector3
	local ref = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor") or m.PrimaryPart
	if ref and ref:IsA("BasePart") then
		return ref.Position / SPM
	end
	local cf = m:GetBoundingBox()
	return cf.Position / SPM
end

-- 1. 강남14길 16 (vw-020-000001): 서측(충효로) 2층 '우진모터스' 정비공장 + 동측(강남14길) 1층 차콜 금속패널 부속동.
-- 근거: DFuepqQzoZ:269 · aUkbN3aKyF:289 · xZonsIN3rr:248 · yYu9y4k1dB:77 · cXLHtI2BJq:70
Gangnam14["강남14길 16"] = function(model: Model)
	local annexDark: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local mainCream: Dress.Look = { color = rgb(214, 212, 206), family = "stucco_cream" }
	local roofMetal: Dress.Look = { color = rgb(58, 62, 68), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, -2.2, 3.6, annexDark)
	if not b then
		return
	end
	local F = b.front
	local Wf = faceToward(b, Vector3.new(-1, 0, 0))
	local h = b.W / 2
	local splitD = math.min(6.4, b.D * 0.34)
	local mainTop = 7.4

	-- 서측(충효로 면) 2층 우진모터스 본동 + 동측 1층 차콜 금속패널 작업동
	Dress.mass(F, "MainShopUpper", -h, h, 3.6, mainTop, splitD, b.D, mainCream)
	Dress.box(
		F,
		"MainRoofCap",
		0,
		mainTop + 0.14,
		-(splitD + b.D) / 2,
		b.W + 0.2,
		0.28,
		b.D - splitD + 0.2,
		roofMetal,
		true
	)
	Dress.box(
		F,
		"AnnexRoofCap",
		0,
		3.72,
		-splitD / 2,
		b.W + 0.16,
		0.16,
		splitD + 0.16,
		roofMetal,
		true
	)

	-- 동측(강남14길) 1층 정면: ShopFloor 보존 + 작은 흰색 슬라이딩 창 2개 + 실외기
	if hasShop then
		frontShopWall(
			F,
			h,
			3.6,
			true,
			r0,
			r1,
			door,
			-h + 0.6,
			h - 0.6,
			1.15,
			2.25,
			annexDark,
			WHITE,
			rgb(52, 66, 78)
		)
	else
		for _, wu in { -2.4, 2.2 } do
			Dress.window(
				F,
				wu,
				1.72,
				1.45,
				1.05,
				{ frame = WHITE, glass = rgb(52, 66, 78), cols = 2 }
			)
		end
	end
	Dress.box(F, "ACUnit", h - 1.0, 0.55, 0.26, 0.82, 0.72, 0.36, {
		color = rgb(218, 220, 218),
		material = METAL,
	})

	-- 서측(충효로 면) 우진모터스 입면: 상부 '공임 우진모터스' 간판(전화번호·브랜드 로고 제외) + 정비 셔터
	local wh = Wf.width / 2
	Dress.wall(Wf, "WestCream1F", -wh, wh, 0, 3.6, 0.14, mainCream)
	Dress.box(Wf, "ServiceBay", -wh * 0.25, 1.55, 0.16, wh * 0.95, 2.95, 0.08, {
		color = rgb(46, 50, 56),
		material = METAL,
	})
	Dress.window(Wf, wh * 0.55, 1.75, 2.8, 1.65, {
		frame = INK,
		glass = rgb(56, 72, 84),
		cols = 2,
		w = 0.08,
	})
	Dress.sign(Wf, 0, 5.25, 0.20, Wf.width - 0.9, 2.05, rgb(236, 236, 232), {
		{ text = "공임", color = INK, x = 0.24, y = 0.52, sx = 0.42, sy = 0.78, thick = 0.04 },
		{
			text = "우진모터스",
			color = INK,
			x = 0.72,
			y = 0.52,
			sx = 0.50,
			sy = 0.62,
			thick = 0.03,
		},
	})
	Dress.sign(Wf, wh * 0.35, mainTop + 0.58, 0.16, 4.6, 0.72, nil, {
		{ text = "우진모터스", color = rgb(44, 48, 54), sy = 0.82, thick = 0.03 },
	})
	Dress.plate(F, -h + 0.55, "16")
end

-- 2. 강남14길 28 (vw-021-000001): 3층 '갤럭시모텔 (1실 1주차 무인텔)' 흰색 스타코 + 검정 기단·수직 강조 기둥.
-- 근거: FwxvzuvHTj:262 · DkbEvRsCXN:255 · 8Vh2yTxhBN:97 · vbN3CeoljR:230 · a4IdsDXOhO:295 · H1BvaZocR8:339
Gangnam14["강남14길 28"] = function(model: Model)
	local blackBase: Dress.Look = { color = rgb(32, 34, 38), family = "slate_stone" }
	local whiteWall: Dress.Look = { color = rgb(238, 238, 236), family = "stucco_cream" }
	local charPanel: Dress.Look = { color = rgb(48, 52, 58), family = "metal_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.4, blackBase)
	if not b then
		return
	end
	local F = b.front
	local Sf = faceToward(b, Vector3.new(0, 0, 1))
	local Wf = faceToward(b, Vector3.new(-1, 0, 0))
	local Nf = faceToward(b, Vector3.new(0, 0, -1))
	local h, TOP = b.W / 2, 10.4

	-- 2~3층 흰색 본체 + 옥상 파라펫
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, whiteWall)
	Dress.parapet(b, TOP, 0.45, charPanel, rgb(36, 38, 42))

	-- 동측(강남14길) 1층: 검정 화강석 기단 + 중앙 드라이브인 무인텔 입구 + '1실 1주차 무인텔' / '갤럭시' 간판
	if hasShop then
		frontShopWall(
			F,
			h,
			3.4,
			true,
			r0,
			r1,
			door,
			-h + 0.8,
			h - 0.8,
			0.18,
			2.42,
			blackBase,
			INK,
			rgb(38, 46, 54)
		)
	end
	garageCurtain(
		F,
		-0.6,
		5.2,
		2.55,
		rgb(36, 38, 44),
		rgb(64, 68, 76),
		if hasShop then door else nil
	)
	Dress.sign(F, -0.6, 2.98, 0.24, 5.6, 0.56, rgb(24, 26, 30), {
		{ text = "1실 1주차 무인텔", color = rgb(148, 206, 250), sy = 0.72, thick = 0.025 },
	})
	Dress.sign(F, 3.4, 2.98, 0.24, 2.4, 0.54, rgb(86, 46, 52), {
		{ text = "모텔 출입구", color = WHITE, sy = 0.68, thick = 0.02 },
	})
	Dress.sign(F, 2.8, 1.95, 0.20, 1.8, 0.46, nil, {
		{ text = "갤럭시", color = rgb(210, 178, 126), sy = 0.76, thick = 0.025 },
	})

	-- 동측 2~3층: 중앙·양측 수직 창열 + 세로 유리 계단창
	for _, v in { 5.4, 8.6 } do
		for _, wu in { -7.2, -3.4, 0.2, 4.2, 7.6 } do
			Dress.window(F, wu, v, 1.35, 1.25, { frame = INK, glass = rgb(58, 76, 88), cols = 2 })
		end
	end
	for _, su in { -9.4, 9.4 } do
		Dress.box(F, "AccentCol", su, 6.9, 0.10, 1.35, 6.8, 0.14, charPanel)
		Dress.box(F, "StairGlass", su, 6.9, 0.19, 0.72, 6.4, 0.04, {
			color = rgb(62, 86, 102),
			reflect = 0.22,
		})
	end

	-- 남측(강남5길 공터 방향, xwyhg0mijO:8): 흰벽 사이 3줄 짙은 차콜 수직띠 + 4열 창 + 옥상 '갤럭시모텔' 간판
	local sh = Sf.width / 2
	for _, cu in { -sh * 0.60, 0, sh * 0.60 } do
		Dress.box(Sf, "SouthBand", cu, 6.9, 0.09, 2.2, 6.9, 0.12, charPanel)
	end
	for _, v in { 5.4, 8.6 } do
		for _, wu in { -sh * 0.78, -sh * 0.30, sh * 0.30, sh * 0.78 } do
			Dress.window(Sf, wu, v, 1.5, 1.25, { frame = INK, glass = rgb(56, 72, 84), cols = 2 })
		end
	end
	Dress.sign(Sf, 0, TOP + 1.05, 0.10, 7.4, 1.15, rgb(42, 44, 50), {
		{ text = "갤럭시모텔", color = WHITE, sy = 0.76, thick = 0.03 },
	})

	-- 서측(충효로 면, 8Vh2yTxhBN:97): 검정 기단 + X자 금속 포인트 패널 + 수평 줄눈
	local wh = Wf.width / 2
	Dress.box(Wf, "WestFeature", wh * 0.38, 6.9, 0.11, 4.4, 6.8, 0.14, charPanel)
	for _, v in { 5.4, 8.6 } do
		Dress.window(
			Wf,
			-wh * 0.45,
			v,
			1.5,
			1.25,
			{ frame = INK, glass = rgb(56, 72, 84), cols = 2 }
		)
	end
	for _, v in { 5.4, 8.6 } do
		Dress.window(Nf, -2.5, v, 1.5, 1.25, { frame = INK, glass = rgb(56, 72, 84), cols = 2 })
		Dress.window(Nf, 2.5, v, 1.5, 1.25, { frame = INK, glass = rgb(56, 72, 84), cols = 2 })
	end
	Dress.plate(F, -h + 0.55, "28")
end

-- 3+4. 강남14길 34 (중복 2동: vw-022-000002 북측 + vw-023-000003 남측).
-- 실물(SIn3x9H34L·ZyBL5Yr19N·H1BvaZocR8·xwyhg0mijO·6YkZTBCyrF)에서는 건물이 철거된 풀·자갈 나대지이며,
-- 북서쪽 구석에만 검은 창고 컨테이너 1동이 놓여 있어 갤럭시모텔 남면 조망이 시원하게 열려 있다.
local function buildClearedLot34North(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	local earthPad: Dress.Look = { color = rgb(106, 118, 72), material = Enum.Material.Grass }
	local gravelStrip: Dress.Look = { color = rgb(146, 142, 134), material = Enum.Material.Pebble }
	local containerLook: Dress.Look = { color = rgb(48, 52, 58), family = "metal_panel" }
	local curbLook: Dress.Look = { color = rgb(182, 182, 178), family = "concrete_warm" }

	Dress.mass(F, "LotGround", -h + 0.1, h - 0.1, 0, 0.07, 0.1, b.D - 0.1, earthPad)
	Dress.mass(F, "LotGravel", -h + 1.2, h - 1.2, 0.06, 0.09, 1.0, b.D * 0.48, gravelStrip)
	-- 서쪽 끝 소형 다크그레이 창고 컨테이너 (6YkZTBCyrF:98)
	local cu0, cu1 = -h + 0.8, -h + 4.4
	local cd0, cd1 = b.D - 6.8, b.D - 1.0
	Dress.mass(F, "LotContainer", cu0, cu1, 0.07, 2.65, cd0, cd1, containerLook)
	Dress.window(
		b.back,
		-(cu0 + cu1) * 0.5,
		1.55,
		1.15,
		0.78,
		{ frame = WHITE, glass = rgb(52, 62, 70), cols = 2, w = -1.0 }
	)
	-- 북측 갤럭시모텔 경계 낮은 화단 옹벽
	Dress.box(b.right, "NorthLotCurb", 0, 0.34, -0.25, b.D - 0.8, 0.68, 0.24, curbLook, true)
end

local function buildClearedLot34South(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, 1))
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	local earthPad: Dress.Look = { color = rgb(110, 120, 76), material = Enum.Material.Grass }
	local concretePad: Dress.Look = { color = rgb(164, 162, 156), family = "concrete_warm" }

	Dress.mass(F, "LotGround", -h + 0.1, h - 0.1, 0, 0.07, 0.1, b.D - 0.1, earthPad)
	Dress.box(F, "UtilityPedestal", 2.8, 0.58, -1.6, 0.95, 1.12, 0.62, concretePad, true)
end

Gangnam14["강남14길 34"] = function(model: Model)
	dressAll(model, "강남14길 34", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-023-000003" or (bid ~= "vw-022-000002" and modelPosM(m).Z > -142.5) then
			buildClearedLot34South(m)
		else
			buildClearedLot34North(m)
		end
	end)
end

-- 5+6. 강남14길 52 (중복 2동: vw-011-015343 서측 전용 자갈주차장 + vw-012-047164 동측 자갈주차장 옆 은회색 창고).
-- 이웃 충효로 4450(z=-71.9)이 '한우 셀마가게'이며 그 바로 남쪽(z=-63.6)이 개방된 전용 자갈주차장이다.
-- 근거: TnXF9A21GP:255 · 744SlLGg3L:285 · zlxBF5lT-T:240 · Bt31wspCfL:70 · oYPthpxX52:120
local function buildParkingLot52West(model: Model)
	local gravelPad: Dress.Look = { color = rgb(138, 136, 132), material = Enum.Material.Pebble }
	local curbLook: Dress.Look = { color = rgb(186, 184, 178), family = "concrete_warm" }
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	Dress.mass(F, "ParkingGravel", -h + 0.1, h - 0.1, 0, 0.08, 0.1, b.D - 0.1, gravelPad)
	Dress.box(F, "ParkingCurbN", -h + 0.25, 0.16, -b.D / 2, 0.24, 0.24, b.D - 0.4, curbLook, true)
	Dress.box(F, "ParkingCurbS", h - 0.25, 0.16, -b.D / 2, 0.24, 0.24, b.D - 0.4, curbLook, true)
	Dress.box(F, "SignPost", -h + 0.9, 0.54, -0.62, 0.08, 1.0, 0.08, curbLook, true)
	Dress.sign(F, -h + 0.9, 0.82, -0.53, 0.68, 0.86, WHITE, {
		{ text = "전용\n주차장", color = rgb(164, 38, 38), sy = 0.78, thick = 0.02 },
	}, { lit = false })
end

local function buildShed52East(model: Model)
	local shedMetal: Dress.Look = { color = rgb(164, 170, 176), family = "metal_panel" }
	local roofMetal: Dress.Look = { color = rgb(124, 130, 136), family = "roof_metal" }
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 2.75
	Dress.mass(F, "ShedBody", -h, h, 0, TOP, 0, b.D, shedMetal)
	Dress.gable(F, "ShedGableF", TOP, b.W, 0.72, 0.18, shedMetal)
	Dress.gable(b.back, "ShedGableB", TOP, b.W, 0.72, 0.18, shedMetal)
	Dress.pitched(F, b.W, b.D, TOP, 0.72, 0.22, roofMetal)
	Dress.box(F, "ShedDoor", -1.2, 1.05, 0.08, 1.05, 2.05, 0.06, {
		color = rgb(118, 124, 130),
		material = METAL,
	})
	Dress.window(F, 1.4, 1.55, 1.25, 0.85, { frame = WHITE, glass = rgb(58, 70, 78), cols = 2 })
	Dress.plate(F, -h + 0.45, "52")
end

Gangnam14["강남14길 52"] = function(model: Model)
	dressAll(model, "강남14길 52", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-011-015343" or (bid ~= "vw-012-047164" and modelPosM(m).X < 488) then
			buildParkingLot52West(m)
		else
			buildShed52East(m)
		end
	end)
end

-- 7. 강남14길 56 (vw-013-014822): 4층 클래식 크림 석재·스타코 '올인 MOTEL (ALL IN)'.
-- 근거: oCJQwE2NQc:256 · mia_Z0C7Ad:287 · Bt31wspCfL:70 · zlxBF5lT-T:240
Gangnam14["강남14길 56"] = function(model: Model)
	local baseStone: Dress.Look = { color = rgb(164, 150, 144), family = "granite_panel" }
	local upperCream: Dress.Look = { color = rgb(224, 220, 212), family = "stucco_cream" }
	local trimCream: Dress.Look = { color = rgb(202, 198, 190), family = "stone_light" }
	local fasciaBlack: Dress.Look = { color = rgb(26, 28, 32), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 5.2, 3.6, baseStone)
	if not b then
		return
	end
	local F = b.front
	local Wf = faceToward(b, Vector3.new(-1, 0, 0))
	local Nf = faceToward(b, Vector3.new(0, 0, -1))
	local Sf = faceToward(b, Vector3.new(0, 0, 1))
	local h, TOP = b.W / 2, 13.6

	Dress.mass(F, "UpperBody", -h, h, 3.6, TOP, 0, b.D, upperCream)
	Dress.parapet(b, TOP, 0.55, upperCream, rgb(144, 142, 138))

	-- 동측(강남14길) 1층: 핑크베이지 석재 기단 + 검정 간판 띠('올인 MOTEL' + 'ALL IN') + 드라이브인 커튼
	if hasShop then
		frontShopWall(
			F,
			h,
			3.6,
			true,
			r0,
			r1,
			door,
			-h + 0.6,
			h - 0.6,
			0.18,
			2.48,
			baseStone,
			INK,
			rgb(44, 58, 68)
		)
	end
	Dress.box(F, "FasciaBand", 0, 3.16, 0.18, b.W + 0.08, 0.82, 0.16, fasciaBlack)
	garageCurtain(
		F,
		-0.8,
		4.8,
		2.65,
		rgb(34, 88, 102),
		rgb(44, 114, 128),
		if hasShop then door else nil
	)
	Dress.sign(F, -0.8, 3.16, 0.28, 6.2, 0.68, rgb(24, 26, 30), {
		{
			text = '<font color="#F6F6F2">올인</font> <font color="#E6BA3C">MOTEL</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
	Dress.sign(F, h - 3.0, 3.16, 0.28, 3.4, 0.64, rgb(24, 26, 30), {
		{ text = "ALL IN", color = rgb(232, 228, 218), sy = 0.66, thick = 0.025 },
	})

	-- 동측 2~4층: 클래식 몰딩 수평 띠 + 필라스터 + 4열 창문
	for _, lv in { 6.8, 10.1, 13.3 } do
		Dress.box(F, "CorniceBand", 0, lv, 0.12, b.W + 0.1, 0.18, 0.16, trimCream)
	end
	for _, pu in { -h + 0.45, -3.6, 3.6, h - 0.45 } do
		Dress.box(F, "Pilaster", pu, 8.6, 0.11, 0.55, 9.8, 0.14, trimCream)
	end
	for _, v in { 5.2, 8.5, 11.8 } do
		for _, wu in { -6.8, -1.8, 1.8, 6.8 } do
			Dress.window(F, wu, v, 1.55, 1.45, {
				frame = WHITE,
				glass = rgb(58, 76, 88),
				cols = 2,
				sill = rgb(188, 184, 176),
			})
		end
	end

	-- 서측(충효로 면, Bt31wspCfL:70): 전체 높이 유리 타워 + 세로 'ALL IN' + 옥상 'MOTEL'
	Dress.box(Wf, "WestTowerGlass", -1.4, 6.9, 0.12, 3.2, 12.6, 0.08, {
		color = rgb(66, 92, 112),
		reflect = 0.22,
	})
	Dress.sign(Wf, 1.8, 7.6, 0.18, 1.4, 7.8, nil, {
		{ text = "A\nL\nL\n\nI\nN", color = rgb(58, 64, 74), sy = 0.90, thick = 0.02 },
	})
	Dress.sign(Wf, 0, TOP + 1.05, 0.12, 5.4, 1.15, rgb(44, 48, 54), {
		{ text = "MOTEL", color = WHITE, sy = 0.74, thick = 0.03 },
	})
	for _, fSide in { Nf, Sf } do
		for _, v in { 5.2, 8.5, 11.8 } do
			Dress.window(
				fSide,
				-2.6,
				v,
				1.45,
				1.35,
				{ frame = WHITE, glass = rgb(58, 76, 88), cols = 2 }
			)
			Dress.window(
				fSide,
				2.6,
				v,
				1.45,
				1.35,
				{ frame = WHITE, glass = rgb(58, 76, 88), cols = 2 }
			)
		end
	end
	Dress.plate(F, -h + 0.55, "56")
end

-- 8. 강남14길 62 (vw-014-098609): 3층 '뉴필 MOTEL (NEW 필 모텔 1실 1주차 P)'.
-- 근거: lNmk7o_s65:280 · vrmXM1Bte-:257
Gangnam14["강남14길 62"] = function(model: Model)
	local darkBase: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local midGray: Dress.Look = { color = rgb(88, 90, 94), family = "granite_panel" }
	local b, hasShop, r0, r1, door = openGround(model, -6.2, 3.5, darkBase)
	if not b then
		return
	end
	local F = b.front
	local Nf = faceToward(b, Vector3.new(0, 0, -1))
	local Sf = faceToward(b, Vector3.new(0, 0, 1))
	local h, TOP = b.W / 2, 10.6

	Dress.mass(F, "UpperBody", -h, h, 3.5, TOP, 0, b.D, midGray)
	Dress.parapet(b, TOP, 0.48, midGray, rgb(52, 54, 58))

	-- 1층 검정 석재 기단 + 중앙 드라이브인 주차장(흑백 가림막) + '뉴필 MOTEL 1실 1주차 P' 간판
	if hasShop then
		frontShopWall(
			F,
			h,
			3.5,
			true,
			r0,
			r1,
			door,
			-h + 0.6,
			h - 0.6,
			0.18,
			2.45,
			darkBase,
			INK,
			rgb(38, 48, 56)
		)
	end
	garageCurtain(
		F,
		-0.4,
		6.2,
		2.55,
		rgb(232, 232, 228),
		rgb(28, 30, 34),
		if hasShop then door else nil
	)
	Dress.sign(F, -0.4, 3.04, 0.24, 7.6, 0.68, rgb(24, 26, 30), {
		{
			text = '<font color="#F4F4F2">뉴필</font> <font color="#D6483C">MOTEL</font>',
			color = WHITE,
			x = 0.30,
			sy = 0.70,
			thick = 0.03,
		},
		{
			text = '<font color="#E6C282">1실 1주차</font> <font color="#D6483C">P</font>',
			color = WHITE,
			x = 0.76,
			sy = 0.64,
			thick = 0.025,
		},
	})

	-- 2~3층 중앙 대형 블루 반사 커튼월 유리 + 우측(+u 북) 베이지 대형 간판 'NEW 필 모텔 / MOTEL / 1실 1주차'
	glazing(F, -4.4, 3.6, 3.85, TOP - 0.35, 4, INK, rgb(64, 112, 152), true, 0.14)
	for _, hv in { 5.9, 8.1 } do
		Dress.box(F, "CurtainSpandrel", -0.4, hv, 0.18, 8.0, 0.16, 0.06, {
			color = INK,
			material = METAL,
		})
	end
	Dress.sign(F, h - 2.6, 7.1, 0.18, 3.6, 5.4, rgb(164, 146, 130), {
		{
			text = '<font color="#1E3C72">NEW</font>\n<font color="#224682">필</font><font color="#F4F4F2">모텔</font>\nMOTEL\n1실 1주차',
			color = rgb(36, 34, 34),
			sy = 0.82,
			thick = 0.025,
		},
	})
	-- 좌측(-u 남) 날개 창
	for _, v in { 5.4, 8.6 } do
		Dress.window(
			F,
			-h + 2.2,
			v,
			1.45,
			1.35,
			{ frame = INK, glass = rgb(58, 88, 114), cols = 2 }
		)
	end
	for _, fSide in { Nf, Sf } do
		for _, v in { 5.4, 8.6 } do
			Dress.window(
				fSide,
				-3.5,
				v,
				1.6,
				1.35,
				{ frame = INK, glass = rgb(58, 88, 114), cols = 2 }
			)
			Dress.window(
				fSide,
				3.5,
				v,
				1.6,
				1.35,
				{ frame = INK, glass = rgb(58, 88, 114), cols = 2 }
			)
		end
	end
	Dress.plate(F, -h + 0.55, "62")
end

-- 9. 강남14길 65 (vw-015-000001): 1층 가로 리브 쿨그레이 샌드위치패널 소형 사무동(간판 없음).
-- 근거: DIwzSWXf7W:106 · gfSByPoVsL:30
Gangnam14["강남14길 65"] = function(model: Model)
	local panelGray: Dress.Look = { color = rgb(134, 142, 152), family = "metal_panel" }
	local trimDark: Dress.Look = { color = rgb(74, 80, 88), material = METAL }
	local b, hasShop, r0, r1, door =
		openGround(model, 2.4, 3.45, panelGray, Vector3.new(-0.32, 0, 0.95))
	if not b then
		return
	end
	local F = b.front
	local Wf = faceToward(b, Vector3.new(-1, 0, 0))
	local h, TOP = b.W / 2, 3.45

	Dress.box(F, "RoofCap", 0, TOP + 0.14, -b.D / 2, b.W + 0.2, 0.28, b.D + 0.2, trimDark, true)
	if hasShop then
		frontShopWall(
			F,
			h,
			TOP,
			true,
			r0,
			r1,
			door,
			-h + 0.7,
			h - 0.7,
			1.25,
			2.25,
			panelGray,
			WHITE,
			rgb(58, 72, 84)
		)
	else
		for _, wu in { -1.65, 1.65 } do
			Dress.window(
				F,
				wu,
				1.75,
				1.25,
				0.92,
				{ frame = WHITE, glass = rgb(58, 72, 84), cols = 2 }
			)
		end
	end
	for _, wu in { -2.6, 2.2 } do
		Dress.window(Wf, wu, 1.75, 1.45, 0.98, { frame = WHITE, glass = rgb(58, 72, 84), cols = 2 })
	end
	Dress.box(F, "ACUnit", -h + 0.85, 0.48, 0.24, 0.78, 0.64, 0.34, {
		color = rgb(218, 220, 218),
		material = METAL,
	})
	Dress.plate(Wf, -Wf.width / 2 + 0.55, "65")
end

-- 10+11. 강남14길 66 (중복 2동: vw-017-014821 3층 성곽풍 'MOTEL IRIS' + vw-016-046548 서측 마당·틴팅 파빌리온).
-- 근거: lZaIAylA91:268 · DIwzSWXf7W:305 · h38ILhsmmR:91 · h38ILhsmmR:75 · h38ILhsmmR:108
local function buildMotelIris66(model: Model)
	local castleWhite: Dress.Look = { color = rgb(228, 226, 220), family = "stucco_cream" }
	local trimStone: Dress.Look = { color = rgb(196, 192, 184), family = "stone_light" }
	local plinthBrown: Dress.Look = { color = rgb(118, 92, 84), family = "granite_panel" }
	local domeRed: Dress.Look = { color = rgb(134, 56, 48), family = "roof_metal" }
	local b, hasShop, r0, r1, door =
		openGround(model, -2.6, 3.5, castleWhite, Vector3.new(-0.93, 0, -0.37))
	if not b then
		return
	end
	local Wf = b.front -- 서면(충효로 쪽 성곽 정면)
	local Ef = b.back -- 동면(강남14길 쪽 드라이브인 입구)
	local Sf = faceToward(b, Vector3.new(0, 0, 1))
	local Nf = faceToward(b, Vector3.new(0, 0, -1))
	local h, TOP = b.W / 2, 10.6

	Dress.mass(Wf, "CastleUpper", -h, h, 3.5, TOP, 0, b.D, castleWhite)
	if hasShop then
		frontShopWall(
			Wf,
			h,
			3.5,
			true,
			r0,
			r1,
			door,
			-h + 1.2,
			h - 1.2,
			0.95,
			2.35,
			castleWhite,
			WHITE,
			rgb(58, 76, 92)
		)
	end

	-- 용접 성가퀴(배틀먼트) 파라펫 — 서·동 양면 각 1파트
	for _, f in { Wf, Ef } do
		local pieces: { BasePart } = {}
		table.insert(
			pieces,
			Dress.box(f, "Base", 0, TOP + 0.34, -0.14, f.width, 0.68, 0.28, castleWhite)
		)
		local merlons = math.max(6, math.floor(f.width / 1.35))
		for i = 0, merlons - 1 do
			local mu = -f.width / 2 + (i + 0.5) * (f.width / merlons)
			table.insert(
				pieces,
				Dress.box(f, "Merlon", mu, TOP + 0.88, -0.14, 0.72, 0.44, 0.30, castleWhite)
			)
		end
		local batt = Dress.weld(pieces, "RoofBattlement", castleWhite)
		batt.Parent = f.parent
	end

	-- 서면(충효로) 양끝 성곽 탑 + 붉은 갈색 계단식 돔 지붕(구형 0건)
	for _, s in { -1, 1 } do
		local tu = s * (h - 1.55)
		Dress.box(Wf, "CastleTurret", tu, TOP + 1.15, -1.55, 3.1, 2.3, 3.1, castleWhite, true)
		Dress.box(Wf, "TurretTrim", tu, TOP + 2.38, -1.55, 3.3, 0.22, 3.3, trimStone)
		-- 2단 테이퍼 붉은 금속 돔 캡
		Dress.box(Wf, "TurretDomeA", tu, TOP + 2.86, -1.55, 2.0, 0.76, 2.0, domeRed)
		Dress.box(Wf, "TurretDomeB", tu, TOP + 3.50, -1.55, 1.05, 0.54, 1.05, domeRed)
		Dress.box(Wf, "TurretSpire", tu, TOP + 4.02, -1.55, 0.24, 0.52, 0.24, domeRed)
	end

	-- 서면(충효로) 2~3층 아치형 창 4열
	for _, v in { 5.4, 8.6 } do
		for _, wu in { -6.4, -2.2, 2.2, 6.4 } do
			Dress.window(Wf, wu, v, 1.45, 1.55, {
				frame = WHITE,
				glass = rgb(58, 76, 92),
				cols = 2,
				sill = rgb(196, 192, 184),
			})
		end
	end

	-- 동면(강남14길, lZaIAylA91:268 & DIwzSWXf7W:305):
	-- 좌(남) 유리 계단탑 + 세로 'IRIS' / 중앙 'MOTEL IRIS' + 우(북) '모텔 주차장' 드라이브인
	local eh = Ef.width / 2
	Dress.box(Ef, "StairTowerGlass", -eh + 1.8, 5.4, 0.14, 3.0, 10.2, 0.08, {
		color = rgb(62, 102, 134),
		reflect = 0.24,
	})
	Dress.sign(Ef, -eh + 4.1, 7.6, 0.18, 1.15, 4.2, nil, {
		{ text = "I\nR\nI\nS", color = rgb(124, 52, 46), sy = 0.88, thick = 0.025 },
	})
	Dress.box(Ef, "EastFascia", 1.8, 3.04, 0.16, Ef.width - 4.0, 0.84, 0.16, trimStone)
	Dress.sign(Ef, -0.8, 3.04, 0.26, 5.2, 0.68, rgb(214, 210, 202), {
		{ text = "MOTEL  IRIS", color = rgb(98, 44, 40), sy = 0.68, thick = 0.03 },
	})
	Dress.sign(Ef, 5.4, 3.04, 0.26, 4.8, 0.68, rgb(214, 210, 202), {
		{ text = "모텔  주차장", color = rgb(98, 44, 40), sy = 0.68, thick = 0.03 },
	})
	garageCurtain(Ef, 5.4, 4.6, 2.52, rgb(32, 86, 114), rgb(228, 228, 224))
	glazing(Ef, -3.2, 1.8, 0.18, 2.42, 3, WHITE, rgb(48, 62, 74), true)
	for _, pu in { -3.5, 2.3, 8.2 } do
		Dress.box(Ef, "Plinth", pu, 0.42, 0.16, 0.72, 0.84, 0.24, plinthBrown)
	end
	for _, v in { 5.4, 8.6 } do
		for _, wu in { -0.8, 3.4, 7.2 } do
			Dress.window(Ef, wu, v, 1.5, 1.5, { frame = WHITE, glass = rgb(58, 76, 92), cols = 2 })
		end
	end
	for _, fSide in { Nf, Sf } do
		for _, v in { 5.4, 8.6 } do
			Dress.window(
				fSide,
				0,
				v,
				1.5,
				1.45,
				{ frame = WHITE, glass = rgb(58, 76, 92), cols = 2 }
			)
		end
	end
	Dress.plate(Ef, -eh + 0.55, "66")
end

local function buildIrisForecourt66(model: Model)
	-- vw-016-046548 (465.4, 3.7): 모텔 아이리스 서측 충효로 앞마당(북측 개방 포장 마당 + 남측 1층 다크 틴팅 파빌리온)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.28, 0, 0.96))
	if not b then
		return
	end
	local F = b.front -- 남향
	local Wf = faceToward(b, Vector3.new(-1, 0, 0))
	local h = b.W / 2
	local paveLook: Dress.Look = { color = rgb(166, 162, 156), family = "paving_block" }
	local curbLook: Dress.Look = { color = rgb(212, 210, 204), family = "concrete_warm" }
	local shopDark: Dress.Look = { color = rgb(36, 40, 46), family = "metal_panel" }

	-- 북측 대부분은 낮게 비워 충효로에서 모텔 아이리스 성곽 정면이 완전히 보이게 유지
	Dress.mass(F, "ForecourtPave", -h + 0.1, h - 0.1, 0, 0.08, 0.1, b.D - 0.1, paveLook)
	Dress.box(Wf, "ForecourtCurb", 0, 0.28, -0.35, Wf.width - 0.8, 0.52, 0.26, curbLook, true)
	-- 남단 1층 소형 다크 카케어 파빌리온 ('버텍스 VERTEX', 깊이 5.2m)
	Dress.mass(F, "TintPavilion", -h + 0.4, h - 0.4, 0.08, 3.85, 0.3, 5.4, shopDark)
	glazing(F, -h + 0.8, h - 0.8, 0.22, 2.65, 3, INK, rgb(42, 54, 68), true, -0.26)
	Dress.sign(Wf, Wf.width / 2 - 2.85, 3.35, -0.34, 5.0, 0.72, rgb(28, 92, 168), {
		{ text = "버텍스  VERTEX", color = WHITE, sy = 0.70, thick = 0.025 },
	})
end

Gangnam14["강남14길 66"] = function(model: Model)
	dressAll(model, "강남14길 66", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-016-046548" or (bid ~= "vw-017-014821" and modelPosM(m).X < 472) then
			buildIrisForecourt66(m)
		else
			buildMotelIris66(m)
		end
	end)
end

-- 12. 강남14길 76 (vw-018-013302): 5층 'H MOTEL' (1층 적갈색 석재 기단 + 2~5층 다크 슬레이트·브라운 페디먼트 창틀).
-- 근거: rVRjs8y3Pq:270 · xlB5q_biX6:328 · zuiAo_q71s:248 · m_3rSVwqzB:305 · Wc12EAxakF:242
Gangnam14["강남14길 76"] = function(model: Model)
	local baseBrown: Dress.Look = { color = rgb(138, 100, 92), family = "granite_panel" }
	local upperSlate: Dress.Look = { color = rgb(72, 72, 76), family = "slate_stone" }
	local trimBrown: Dress.Look = { color = rgb(118, 86, 76), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, 5.4, 3.7, baseBrown)
	if not b then
		return
	end
	local F = b.front
	local Sf = faceToward(b, Vector3.new(0, 0, 1))
	local Nf = faceToward(b, Vector3.new(0, 0, -1))
	local h, TOP = b.W / 2, 16.8

	Dress.mass(F, "UpperBody", -h, h, 3.7, TOP, 0, b.D, upperSlate)
	Dress.parapet(b, TOP, 0.55, upperSlate, rgb(52, 50, 52))

	-- 동측(강남14길) 1층: 적갈색 석재 + 'P 주차장' 드라이브인 + 'H MOTEL' + '모텔입구' + 남측 보라 현수막 보드(전화번호 제외)
	if hasShop then
		frontShopWall(
			F,
			h,
			3.7,
			true,
			r0,
			r1,
			door,
			-h + 0.8,
			h - 0.8,
			0.2,
			2.48,
			baseBrown,
			INK,
			rgb(44, 52, 60)
		)
	end
	garageCurtain(
		F,
		-2.4,
		4.4,
		2.55,
		rgb(38, 96, 82),
		rgb(26, 42, 46),
		if hasShop then door else nil
	)
	Dress.sign(F, -2.4, 3.12, 0.24, 3.6, 0.56, rgb(34, 30, 32), {
		{
			text = '<font color="#D84646">P</font> <font color="#F4F4F2">주차장</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.025,
		},
	})
	Dress.sign(F, 2.2, 2.25, 0.22, 3.0, 0.72, nil, {
		{ text = "H MOTEL", color = rgb(212, 178, 134), sy = 0.72, thick = 0.025 },
	})
	Dress.sign(F, 6.2, 3.12, 0.24, 3.2, 0.56, rgb(32, 30, 32), {
		{ text = "모텔입구", color = WHITE, sy = 0.70, thick = 0.025 },
	})
	Dress.sign(F, -h + 3.2, 1.95, 0.20, 4.2, 2.05, rgb(92, 82, 162), {
		{
			text = "Best of the Best\nH MOTEL\n펜션형 객실",
			color = WHITE,
			sy = 0.74,
			thick = 0.025,
		},
	})

	-- 2~5층 창 4열 + 특징적인 적갈색 삼각 페디먼트 상인방
	for _, v in { 5.4, 8.6, 11.8, 15.0 } do
		for _, wu in { -7.6, -2.5, 2.5, 7.6 } do
			Dress.window(F, wu, v, 1.65, 1.32, { frame = WHITE, glass = rgb(58, 70, 82), cols = 2 })
			Dress.box(F, "WindowHood", wu, v + 0.82, 0.14, 1.92, 0.24, 0.18, trimBrown)
		end
	end
	for _, fSide in { Sf, Nf } do
		for _, v in { 5.4, 8.6, 11.8, 15.0 } do
			Dress.window(
				fSide,
				-3.2,
				v,
				1.55,
				1.32,
				{ frame = WHITE, glass = rgb(58, 70, 82), cols = 2 }
			)
			Dress.window(
				fSide,
				3.2,
				v,
				1.55,
				1.32,
				{ frame = WHITE, glass = rgb(58, 70, 82), cols = 2 }
			)
		end
	end
	Dress.sign(F, 0, TOP + 1.05, 0.10, 6.2, 1.08, rgb(42, 38, 42), {
		{ text = "H MOTEL", color = WHITE, sy = 0.76, thick = 0.03 },
	})
	Dress.plate(F, h - 0.55, "76")
end

-- 13. 강남14길 81 (vw-019-016367): 4층 모던 회색 석재 + 3열 청록 반사 커튼월 유리 상가(noSign=true, 우측 셔터·지하주차).
-- 근거: xlB5q_biX6:105 · RVfULeQuxw:212 · Wc12EAxakF:242
Gangnam14["강남14길 81"] = function(model: Model)
	local lightStone: Dress.Look = { color = rgb(196, 198, 200), family = "granite_panel" }
	local spandrel: Dress.Look = { color = rgb(44, 52, 62), material = METAL }
	local shutterLook: Dress.Look = { color = rgb(216, 218, 216), family = "metal_panel" }
	local b, hasShop, r0, r1, door =
		openGround(model, -2.8, 3.5, lightStone, Vector3.new(-0.93, 0, -0.36))
	if not b then
		return
	end
	local F = b.front -- 서면(강남14길)
	local Nf = faceToward(b, Vector3.new(0, 0, -1)) -- 북면(강남13길 모서리)
	local Sf = faceToward(b, Vector3.new(0, 0, 1))
	local h, TOP = b.W / 2, 13.6

	Dress.mass(F, "UpperBody", -h, h, 3.5, TOP, 0, b.D, lightStone)
	Dress.parapet(b, TOP, 0.45, lightStone, rgb(124, 128, 134))

	if hasShop then
		frontShopWall(
			F,
			h,
			3.5,
			true,
			r0,
			r1,
			door,
			-h + 0.5,
			h - 0.5,
			0.18,
			2.48,
			lightStone,
			INK,
			rgb(52, 92, 118)
		)
	end
	-- 서면 1층 남측(+u) 개방형 주차 베이 + 우측 흰색 롤업 셔터 차고
	Dress.box(F, "ParkingBayVoid", 2.4, 1.38, 0.165, 3.4, 2.72, 0.05, { color = rgb(22, 24, 28) })
	Dress.box(F, "WhiteShutter", h - 1.55, 1.42, 0.17, 2.5, 2.78, 0.06, shutterLook)

	-- 서면 2~4층 3열 수직 청록 커튼월 유리 + 다크 수평 스팬드럴
	for _, cu in { -4.4, -0.4, 3.8 } do
		glazing(F, cu - 1.35, cu + 1.35, 3.65, TOP - 0.25, 2, INK, rgb(56, 108, 146), true, 0.13)
	end
	for _, hv in { 6.7, 10.1 } do
		Dress.box(F, "HorizSpandrel", 0, hv, 0.18, b.W - 0.4, 0.28, 0.08, spandrel)
	end

	-- 북면(강남13길 모서리, RVfULeQuxw:212): 1층 계단 출입구 + 코너 커튼월
	local nh = Nf.width / 2
	Dress.box(Nf, "NorthStairEntry", -nh + 2.4, 1.35, 0.10, 2.2, 2.65, 0.08, {
		color = rgb(26, 28, 32),
	})
	glazing(Nf, nh - 3.6, nh - 0.4, 3.65, TOP - 0.25, 2, INK, rgb(56, 108, 146), true, 0.13)
	for _, v in { 5.3, 8.6, 11.9 } do
		Dress.window(Sf, -2.5, v, 1.6, 1.4, { frame = INK, glass = rgb(56, 108, 146), cols = 2 })
		Dress.window(Sf, 2.5, v, 1.6, 1.4, { frame = INK, glass = rgb(56, 108, 146), cols = 2 })
	end
	Dress.plate(F, -0.2, "81")
end

return Gangnam14
