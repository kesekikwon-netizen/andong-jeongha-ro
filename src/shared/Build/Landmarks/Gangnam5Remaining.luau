--!strict
-- 강남5길 잔여 29동 (113-14×2·62·60·58·54·52·50·49·48·47·46·45·40·39·38·37·36·35·34·31·29·28·26·25·20-26·20-20·15·9, BACKLOG B7 Batch 5).
-- 근거: 네이버 거리뷰(2026-12-27 열람, 31개 파노라마):
--   SOTv8kD1n7·Ve2mOS_Gw_·uh1g-jmi_Q·6BqO3Aglw4·80r8TnTgFq·3n0WXNKkTx·0acf_hx6z_·iUJhjDW_Wg·
--   DfYC4G_06k·TNDqt8Bw8O·cMpj84m26W·nSPqmUaUfw·O8BlHYOwJX·NtLzmEwhg3·VU3SzQhssX·FMgQSkUcul·
--   cY9U_Z2skN·JrXqPnxlSm·DKmIzAha9C·OWIqlXTy2y·7XzJOlGxSa·7c3fvPC9pH·BNIrXV-aDo·Nr5NrM7fKO·
--   6VALHBrAYI·bxh1jQ7L4q·VWpLr0IWkh·g7NvSfyC1z·ZUwiR2YMPs·8r-hvPTf8d·mioVNeEyMJ·pq8xrmyZ1h·
--   RVKEaJkmDG·vTK161t9VK.
-- 전화번호·얼굴·차량번호·URL·상표 로고·정치현수막은 옮기지 않는다(HANDOVER §3).
-- PBR MaterialVariant + Dress.weld 로 파트 수를 절약하고 모든 ShopFloor 실내 출입문을 보존한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local GLASS_BLUE = rgb(62, 114, 154)
local GLASS_DARK = rgb(44, 58, 66)

local Gangnam5Remaining = {}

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
	"^GroundFiller",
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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 깊이 3.8m) 가구를 회전 AABB 기준으로 정리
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

-- 실내 상가 전면 키트 껍데기 제거 + 출입문 양옆 충돌벽 + 12m 초과 룸 외부 필러 동적 밀폐
local function prepareInterior(
	model: Model,
	b: Dress.Building,
	doorU: number,
	fillerLook: Dress.Look
)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
	local h = b.W / 2
	local bu0, bu1 = -h, h
	local shopFloor = model:FindFirstChild("ShopFloor")
	if shopFloor and shopFloor:IsA("BasePart") then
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
			Dress.mass(b.front, "FillerL", -h, roomU0, 0, 3.4, 0, b.D, fillerLook)
		end
		if roomU1 < h - 0.06 then
			Dress.mass(b.front, "FillerE", roomU1, h, 0, 3.4, 0, b.D, fillerLook)
		end
		bu0 = math.max(-h, roomU0)
		bu1 = math.min(h, roomU1)
		if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
			Dress.mass(b.front, "FillerB", bu0, bu1, 0, 3.4, roomD, b.D, fillerLook)
		end
	end
	for _, seg in { { bu0, doorU - 0.95 }, { doorU + 0.95, bu1 } } do
		if seg[2] - seg[1] > 0.05 then
			local c = Dress.box(
				b.front,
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
	clearDoorAisle(model, b.front, doorU)
end

-- 필로티·비상가(noSign)·실내 상가를 모두 지면 base=0 기준으로 안전하게 열기
local function openModel(
	model: Model,
	opts: { doorAt: number?, everything: boolean?, facing: Vector3? }
): (Dress.Building?, boolean)
	local hasInterior = model:FindFirstChild("ShopFloor") ~= nil
	local isKitPiloti = model:FindFirstChild("PilotiSlab") ~= nil
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local body = model:FindFirstChild("Body") or model:FindFirstChild("ShopFloor")
	if not body or not body:IsA("BasePart") then
		return nil, false
	end
	if isKitPiloti then
		return Dress.open(model, {
			everything = true,
			noRoofGear = true,
			pilotiFacing = opts.facing or -body.CFrame.ZVector,
		}),
			false
	end
	if not hasMark then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		tmp.Position = body.Position + (opts.facing or body.CFrame.ZVector) * 10
		tmp.Parent = model
		return Dress.open(model, { everything = true, noRoofGear = true }), false
	end
	if not hasInterior and opts.everything then
		return Dress.open(model, { everything = true, noRoofGear = true }), false
	end
	local b = Dress.open(model, {
		doorAt = if hasInterior then opts.doorAt else nil,
		noRoofGear = true,
	})
	if b then
		stripExtra(model)
	end
	return b, hasInterior
end

-- 1층 마감 공용 헬퍼: 실내가 있으면 개구부 벽+필러+충돌체, 없으면 GroundCore 통몸통
local function finishGround(
	model: Model,
	b: Dress.Building,
	hasInt: boolean,
	doorU: number,
	baseLook: Dress.Look,
	holes: { Dress.Hole }?,
	vTop: number?
)
	local h = b.W / 2
	local top = vTop or 3.4
	if hasInt then
		prepareInterior(model, b, doorU, baseLook)
		local openHoles: { Dress.Hole } = {}
		if holes then
			for _, hl in holes do
				table.insert(openHoles, hl)
			end
		end
		table.insert(openHoles, { u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.55 })
		table.sort(openHoles, function(a: Dress.Hole, bh: Dress.Hole)
			return a.u0 < bh.u0
		end)
		Dress.wall(b.front, "Wall1F", -h, h, 0, top, 0.14, baseLook, openHoles)
		for _, f in { b.left, b.right, b.back } do
			Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, top, 0.12, baseLook)
		end
	else
		Dress.mass(b.front, "GroundCore", -h, h, 0, top, 0, b.D, baseLook)
	end
end

-- 용접 난간·루버(반복 살을 Union 1파트로 합침)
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
	horiz: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	if horiz then
		local rows = math.max(3, bars)
		for i = 0, rows - 1 do
			local py = 0.08 + (height - 0.14) * i / (rows - 1)
			addP(V(width, 0.045, 0.045), V(0, py, 0))
		end
		for _, px in { -width / 2, 0, width / 2 } do
			addP(V(0.055, height, 0.055), V(px, height / 2, 0))
		end
	else
		addP(V(width, 0.055, 0.055), V(0, height - 0.03, 0))
		addP(V(width, 0.05, 0.05), V(0, 0.12, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width / 2 + width * i / count
			local bw = if i == 0 or i == count then 0.055 else 0.035
			addP(V(bw, height, bw), V(px, height / 2, 0))
		end
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 커튼월 멀리언 격자(유리 1파트 + 멀리언 Union 1파트 = 총 2파트)
local function weldedCurtain(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	cols: number,
	rows: number,
	frameLook: Dress.Look,
	glassColor: Color3
)
	Dress.box(
		f,
		name .. "Glass",
		u,
		v,
		w,
		width,
		height,
		0.05,
		{ color = glassColor, reflect = 0.22 }
	)
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	for i = 0, cols do
		local px = -width / 2 + width * i / cols
		addP(V(0.06, height, 0.07), V(px, 0, 0))
	end
	for j = 0, rows do
		local py = -height / 2 + height * j / rows
		addP(V(width, 0.06, 0.07), V(0, py, 0))
	end
	local mesh, center = Dress.weld(pieces, name .. "Grid", frameLook)
	mesh.CanCollide = false
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w + 0.04) * SPM) * center
	mesh.Parent = f.parent
end

-- 간결한 상가 쇼윈도(멀리언 1파트 용접 + 유리 1파트 = 총 2파트)
local function shopGlass(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	transparent: boolean,
	wOff: number?
)
	local mid, w = (u0 + u1) / 2, u1 - u0
	local cy, ch = (v0 + v1) / 2, v1 - v0
	local wz = wOff or 0.1
	if w <= 0.15 or ch <= 0.15 then
		return
	end
	if transparent then
		Dress.pane(f, mid, cy, w, ch, tint, 0.44)
	else
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	end
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	local cCount = math.max(1, cols)
	for i = 0, cCount do
		addP(V(0.06, ch, 0.06), V(-w / 2 + w * i / cCount, 0, 0))
	end
	addP(V(w, 0.06, 0.06), V(0, ch / 2 - 0.03, 0))
	addP(V(w, 0.05, 0.06), V(0, -ch / 2 + 0.03, 0))
	local flook: Dress.Look = { color = frame, material = METAL }
	local mesh, center = Dress.weld(pieces, "ShopFrame", flook)
	mesh.CanCollide = false
	mesh.CFrame = f.cf * CFrame.new(V(mid, cy, wz + 0.03) * SPM) * center
	mesh.Parent = f.parent
end

-- 측면·후면 간결 단창(틀은 면당 1파트 용접, WindowGlass 는 야간 점등 유지)
local function sideWins(faces: { Dress.Face }, levels: { number }, frame: Color3, glass: Color3)
	local frLook: Dress.Look = { color = frame, material = METAL }
	local glLook: Dress.Look = { color = glass, reflect = 0.18 }
	for _, f in faces do
		local framePieces: { BasePart } = {}
		for _, lv in levels do
			for _, k in { -0.25, 0.25 } do
				local u = f.width * k
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = V(1.49, 1.34, 0.07) * SPM
				p.Position = V(u, lv, 0.04) * SPM
				p.Parent = f.parent
				table.insert(framePieces, p)
				Dress.box(f, "WindowGlass", u, lv, 0.075, 1.35, 1.2, 0.03, glLook)
			end
		end
		if #framePieces >= 2 then
			local mesh, center = Dress.weld(framePieces, "SideFrames", frLook)
			mesh.CanCollide = false
			mesh.CFrame = f.cf * center
			mesh.Parent = f.parent
		elseif #framePieces == 1 then
			framePieces[1]:Destroy()
		end
	end
end

-- ============================================================================
-- 공용 고디테일 파사드 헬퍼 툴킷 (builder-north / builder-south 공용)
-- 규칙:
--   * Dress.weld 는 동일 색·재질 #pieces >= 2 만 합치며 look.color 는 반드시 Color3,
--     Parent 와 CanCollide 를 명시 설정.
--   * WindowGlass / LandmarkSign / LandmarkBlade / FrontCollider / ShopPane / Entrance* 용접 금지.
--   * ShopFloor 출입문 ±1.35m, w = 0..2.5m 구역에 CanCollide=true 장애물 배치 금지.
--   * granite_panel 외벽은 자체 600mm 줄눈 PBR 이 있으므로 wallJoints 호출 금지.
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

-- SurfaceGui 캔버스 높이를 보정(TextScaled 100 px 상한으로 인해 메인 간판 글자가 작아지는 현상 방지)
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
	local wPx = math.clamp(math.floor(hPx * su / math.max(sv, 0.1) + 0.5), 64, 2048)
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

-- 외벽 밀착 파란 건물번호판(Dress.plate 의 고정 w=0.18 떠 있음 방지, lit=false)
local function flushPlate(f: Dress.Face, u: number, wWall: number, text: string, v: number?): Part
	local labels: { Dress.Label } = { { text = text, color = WHITE } }
	local p = Dress.sign(
		f,
		u,
		v or 1.9,
		wWall + 0.03,
		0.3,
		0.3,
		rgb(28, 58, 104),
		labels,
		{ lit = false }
	)
	fitSignCanvas(p, 0.3, 0.3, labels, 104)
	return p
end

-- 용접 철제 난간/울타리(1파트, 기본 CanCollide=false)
local function weldRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3,
	wOff: number?,
	railName: string?,
	solid: boolean?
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
	for idx = 0, posts do
		add(u - width / 2 + width * idx / posts, v0 + h / 2, 0.025, h)
	end
	safeWeld(f, pieces, railName or "BalconyRail", iron, solid == true, true)
end

-- 두께·오목 금속 베젤 프레임·야간 점등(Dress.sign)을 갖춘 입체 전면 간판(총 3파트)
-- 주의: SignCase 는 [w - depth/2, w + depth/2] 를 점유. w=0 외벽 밀착 시 w = depth * 0.5 권장.
-- 메인 점포 간판 주 텍스트는 sy >= 0.55(간판 높이의 55~75%)를 유지한다.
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
-- 주의: 후퇴된 벽면(w < 0.14) 간판에는 사용하지 말고 Dress.sign + fitSignCanvas 를 직접 호출할 것.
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
				{ color = (opts and opts.leafCol) or rgb(96, 128, 146), reflect = 0.16 },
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
			{ color = (opts and opts.stepCol) or rgb(156, 152, 148), family = "granite_panel" },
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

-- 외벽 패널·드라이비트·타일·금속패널 줄눈 그리드를 면당 1개(대형은 청크) UnionOperation 으로 용접.
-- 주의: granite_panel 벽은 자체 600mm 줄눈 PBR 이 있으므로 wallJoints 호출 금지!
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
-- 주의: ground=true 시 AcPad 바닥이 y=0 에 닿도록 v = 0.29 * scale + 0.08 (scale=1 -> v=0.37) 권장.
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

-- 옥상 설비: 계단실 옥탑(문·두겁돌), 물탱크+철제 가대, 용접 옥상 난간, 환기구, 옥상 실외기.
-- 기준 면이 b.front 와 다를 때는 opts.faces = { front = ..., left = ..., right = ..., back = ... } 를 넘긴다.
local function rooftopGear(
	b: Dress.Building,
	topV: number,
	opts: {
		faces: {
			front: Dress.Face,
			left: Dress.Face,
			right: Dress.Face,
			back: Dress.Face,
		}?,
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
	local F = if opts.faces then opts.faces.front else b.front
	local W = if opts.faces then opts.faces.front.width else b.W
	local D = if opts.faces then opts.faces.right.width else b.D

	if opts.penthouse then
		local ph = opts.penthouse
		local pu = ph.u or (-W * 0.24)
		local pd = ph.d or (D * 0.62)
		local psu = ph.su or math.min(3.4, W * 0.34)
		local psd = ph.sd or math.min(3.8, D * 0.34)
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
		local tu = wt.u or (W * 0.24)
		local td = wt.d or (D * 0.68)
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
		local sideMap: { [string]: Dress.Face } = if opts.faces
			then {
				front = opts.faces.front,
				back = opts.faces.back,
				left = opts.faces.left,
				right = opts.faces.right,
			}
			else {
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
			local tLook: Dress.Look = {
				color = cs.tableCol or rgb(96, 68, 48),
				material = Enum.Material.WoodPlanks,
			}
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
	flushPlate = flushPlate,
	weldRail = weldRail,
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

-- ── 1~2) 강남5길 113-14 (안동시립어린이도서관: 서관 vw-397-000001 + 동관 출입동 vw-396-000002) ──
local function buildLibraryWest(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 11.0
	local champagne: Dress.Look = { color = rgb(196, 194, 190), family = "metal_panel" }
	local greyStone: Dress.Look = { color = rgb(186, 188, 192), family = "granite_panel" }
	local amber: Dress.Look = { color = rgb(228, 166, 48), family = "metal_panel" }
	local darkBase: Dress.Look = { color = rgb(58, 62, 68), family = "slate_stone" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	-- 3층 본체(서면 샴페인 금속패널 + 북쪽 연회색 석재 + 동쪽 광장면 황색 프레임 + 아치 지붕)
	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, champagne)
	Dress.box(F, "NorthStoneBand", -12.2, TOP / 2, 0.04, 8.2, TOP, 0.08, greyStone)
	-- 서면(F) 세로 청색 계단실 커튼월 + 소형 리듬 창문 + 목재/유리 진입 캐노피
	weldedCurtain(F, "WestStair", -11.4, 5.8, 0.08, 2.3, 8.6, 2, 5, frameW, GLASS_BLUE)
	for _, wu in { -5.2, -1.6, 2.4, 6.2, 10.4 } do
		Dress.window(F, wu, 4.9, 1.3, 1.5, { frame = INK, glass = GLASS_BLUE, cols = 1 })
		Dress.window(F, wu, 8.4, 1.3, 1.5, { frame = INK, glass = GLASS_BLUE, cols = 1 })
	end
	Dress.box(
		F,
		"WestCanopy",
		-5.6,
		3.15,
		0.32,
		5.2,
		0.18,
		0.64,
		{ color = rgb(146, 112, 74), family = "wood_slat" }
	)
	shopGlass(F, -7.8, -3.4, 0.1, 2.7, 3, INK, GLASS_DARK, false, 0.08)

	-- 동면(B, 어린이도서관 광장 쪽): 황금빛 주황 금속 프레임 + 2~3층 대형 청색 커튼월 + 아치 지붕
	Dress.box(B, "AmberFrame", 0, 6.9, 0.08, b.W - 2.4, 7.6, 0.16, amber)
	weldedCurtain(B, "PlazaCurtain", 0, 6.9, 0.14, b.W - 4.6, 5.8, 10, 3, frameW, GLASS_BLUE)
	Dress.box(B, "PlazaBase", 0, 1.65, 0.06, b.W - 1.2, 3.3, 0.12, darkBase)
	shopGlass(B, -9.5, 9.5, 0.1, 2.75, 6, INK, GLASS_DARK, false, 0.1)
	-- 옥상 아치형 태양광 캐노피(콤팩트 돌출)
	Dress.box(
		F,
		"ArchRoof",
		0,
		TOP + 0.85,
		-b.D / 2,
		b.W - 4.0,
		0.55,
		b.D - 3.6,
		{ color = rgb(164, 172, 180), material = METAL }
	)
	sideWins({ L, R }, { 4.9, 8.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, champagne, rgb(92, 96, 102))
end

local function buildLibraryEast(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.74, 0, -0.67) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 11.0
	local whitePanel: Dress.Look = { color = rgb(242, 244, 246), family = "metal_panel" }
	local amber: Dress.Look = { color = rgb(228, 166, 48), family = "metal_panel" }
	local navy: Dress.Look = { color = rgb(44, 52, 64), family = "metal_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	-- 본체: 좌측 황색/네이비 진입부 + 우측 백색 경사 매스 돌출 프레임
	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, whitePanel)
	Dress.box(F, "AmberWing", -h + 2.8, 6.8, 0.08, 5.6, 7.6, 0.16, amber)
	weldedCurtain(F, "LeftCurtain", -h + 2.8, 6.8, 0.14, 4.4, 5.8, 3, 3, frameW, GLASS_BLUE)

	-- 우측 2~3층 백색 프레임 + 1~2층 청색 유리 + 3층 수평 창 + '강남5길 113-14'
	Dress.box(F, "WhiteCrown", 3.1, 8.6, 0.16, 8.0, 5.4, 0.3, whitePanel)
	Dress.window(F, 3.1, 9.2, 5.8, 1.35, { frame = INK, glass = GLASS_DARK, cols = 4 })
	Dress.sign(F, 3.1, 7.25, 0.34, 5.4, 0.9, rgb(242, 244, 246), {
		{ text = "강남5길 113-14", color = rgb(52, 58, 66), sy = 0.56, thick = 0.025 },
	})
	weldedCurtain(F, "RightGlass", 3.1, 3.1, 0.08, 6.8, 5.2, 4, 2, frameW, GLASS_BLUE)

	-- 1층 출입구 캐노피 + '안동시립어린이도서관' 간판
	Dress.box(F, "EntryCanopy", -1.4, 3.35, 0.24, 6.8, 0.85, 0.46, navy)
	Dress.sign(F, -1.4, 3.35, 0.49, 6.4, 0.72, WHITE, {
		{
			text = "안동시립어린이도서관",
			color = rgb(36, 48, 72),
			sy = 0.62,
			thick = 0.025,
		},
	})
	shopGlass(F, -4.4, 1.6, 0.08, 2.8, 4, INK, GLASS_DARK, false, 0.1)

	-- 옥상 아치형 지붕 크라운 + 측면 창
	Dress.box(
		F,
		"RoofCrown",
		0,
		TOP + 0.65,
		-b.D / 2,
		b.W - 2.6,
		0.45,
		b.D - 3.0,
		{ color = rgb(164, 172, 180), material = METAL }
	)
	sideWins({ L, R, B }, { 4.9, 8.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, whitePanel, rgb(88, 92, 98))
	Dress.plate(F, -h + 0.35, "113-14")
end

local function isLibraryEast(m: Model): boolean
	if m:GetAttribute("blockId") == "vw-396-000002" then
		return true
	end
	if m:GetAttribute("blockId") == "vw-397-000001" then
		return false
	end
	local body = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor")
	if body and body:IsA("BasePart") then
		return math.max(body.Size.X, body.Size.Z) / SPM < 22
	end
	return false
end

Gangnam5Remaining["강남5길 113-14"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남5길 113-14"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		if isLibraryEast(target) then
			buildLibraryEast(target)
		else
			buildLibraryWest(target)
		end
	end
end

-- ── 3) 강남5길 62: 맛닭꼬 (중회색 화강석 3층 + 숯검정 간판 + 적색 어닝 + 3층 개방 발코니 + 반원 아치 옥탑) ──
Gangnam5Remaining["강남5길 62"] = function(model: Model)
	local doorU = 0.0
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(148, 144, 140), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(118, 114, 110), family = "granite_panel" }
	local trim: Dress.Look = { color = rgb(138, 134, 130), family = "painted_concrete" }
	local sillCol = rgb(134, 130, 126)
	local stainCol = rgb(108, 104, 100)
	local glassBlue = rgb(96, 146, 192)
	local glassDark = rgb(84, 102, 110)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	-- 2층 본체(전체 깊이) + 3층 후퇴 본체(전면 d=0..1.25m 실제 개방 발코니 테라스!)
	local BAL_D = 1.25
	Dress.mass(F, "Body2F", -h, h, 3.4, 6.85, 0, b.D, stone)
	Dress.mass(F, "Body3F", -h, h, 6.85, TOP, BAL_D, b.D, stone)
	-- 3층 개방 발코니 좌·우 측면 날개벽 + 방수 바닥 슬래브 + 천장 슬래브 + 후퇴 창문
	Dress.box(F, "BalWingL", -h + 0.19, 8.525, -BAL_D * 0.5, 0.38, TOP - 6.85, BAL_D, stone, true)
	Dress.box(F, "BalWingR", h - 0.19, 8.525, -BAL_D * 0.5, 0.38, TOP - 6.85, BAL_D, stone, true)
	Dress.box(F, "BalDeck", 0, 6.89, -BAL_D * 0.5, b.W - 0.76, 0.08, BAL_D, {
		color = rgb(142, 140, 136),
		material = Enum.Material.Concrete,
	}, true)
	Dress.box(F, "BalSoffit", 0, TOP - 0.14, -BAL_D * 0.5, b.W - 0.76, 0.28, BAL_D, stone, true)
	local balFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -BAL_D) * SPM),
		width = b.W - 0.8,
		parent = F.parent,
	}
	Dress.window(balFace, 0, 8.42, b.W - 1.7, 1.5, {
		frame = WHITE,
		glass = glassDark,
		cols = 4,
		sill = sillCol,
	})
	-- 3층 개방 발코니 전면 하단 턱 + 내부 석재 기둥 3개(양끝 날개벽과 합쳐 5기둥) + 수평 파이프 난간 4칸
	Dress.box(F, "BalCurb", 0, 7.05, -0.18, b.W - 0.76, 0.4, 0.36, stone, true)
	local innerSpan = b.W - 0.76
	local bayW = innerSpan / 4
	local railLook: Dress.Look = { color = rgb(194, 198, 204), material = METAL }
	for idx = 1, 3 do
		local pu = -innerSpan * 0.5 + bayW * idx
		Dress.box(F, "BalPier", pu, 7.82, -0.18, 0.36, 1.14, 0.36, stone, true)
	end
	for idx = 1, 4 do
		local u0 = -innerSpan * 0.5 + bayW * (idx - 1) + (if idx == 1 then 0.02 else 0.19)
		local u1 = -innerSpan * 0.5 + bayW * idx - (if idx == 4 then 0.02 else 0.19)
		weldedRail(F, "BalRail", (u0 + u1) * 0.5, 7.25, -0.16, u1 - u0, 1.02, 4, railLook, true)
	end

	-- 1층 마감(doorU=0.0 walkable ShopFloor 보존)
	finishGround(model, b, hasInt, doorU, stone, {
		{ u0 = -h + 0.4, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.4, v0 = 0.1, v1 = 2.55 },
	})
	Dress.box(F, "PlinthL", -h + 0.2, 0.08, frontWOff + 0.015, 0.4, 0.16, 0.03, plinth)
	Dress.box(F, "PlinthR", h - 0.2, 0.08, frontWOff + 0.015, 0.4, 0.16, 0.03, plinth)
	shopGlass(F, -h + 0.4, doorU - 0.95, 0.1, 2.52, 2, INK, glassDark, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.4, 0.1, 2.52, 2, INK, glassDark, hasInt)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.46,
		wOff = frontWOff,
		frameCol = INK,
		handleCol = rgb(214, 218, 222),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})

	-- 1층 적색 어닝 + MATDACCO CHICKEN 앞자락 + 숯검정 '맛닭꼬' 간판 + 우측 적색 배지 3개(전화번호·캐릭터 제외)
	ribbedAwning(F, 0, 2.74, b.W - 0.5, 0.54, 0.44, rgb(186, 34, 40), rgb(44, 46, 50))
	local awnText = Dress.sign(F, -2.1, 2.18, 0.57, 4.1, 0.22, nil, {
		{ text = "MATDACCO CHICKEN", color = WHITE, sy = 0.72, thick = 0.018 },
	}, { lit = false })
	fitSignCanvas(
		awnText,
		4.1,
		0.22,
		{ { text = "MATDACCO CHICKEN", color = WHITE, sy = 0.72 } },
		104
	)

	local signW = frontWOff + 0.08
	signBox(F, 0, 3.35, signW, b.W - 0.56, 0.96, rgb(30, 32, 36), rgb(36, 38, 42), {
		{ text = "맛닭꼬", color = WHITE, x = 0.31, sx = 0.4, sy = 0.7, thick = 0.028 },
	}, { depth = 0.2, trim = 0.05, trimCol = rgb(44, 46, 52), lit = true })
	local badgeW = signW + 0.21
	Dress.box(F, "RedAccentSq", -4.08, 3.35, badgeW, 0.44, 0.48, 0.025, {
		color = rgb(196, 36, 40),
	})
	local rightBadges: { { u: number, text: string } } = {
		{ u = 1.48, text = "직접 구워\n맛있는 치킨" },
		{ u = 2.66, text = "건강한\n오븐구이" },
		{ u = 3.84, text = "안동강남점" },
	}
	for _, bg in rightBadges do
		local bp = Dress.sign(F, bg.u, 3.35, badgeW + 0.005, 1.04, 0.7, rgb(188, 34, 38), {
			{ text = bg.text, color = WHITE, sy = 0.68, thick = 0.02 },
		}, { lit = true })
		bp.Size = V(1.04, 0.7, 0.025) * SPM
		bp.CFrame = F.cf * CFrame.new(V(bg.u, 3.35, badgeW + 0.005) * SPM)
		fitSignCanvas(bp, 1.04, 0.7, { { text = bg.text, color = WHITE, sy = 0.68 } }, 104)
	end
	wallUtils(F, {
		wOff = 0.0,
		lamps = {
			{ u = -3.6, v = 4.06 },
			{ u = -1.2, v = 4.06 },
			{ u = 1.2, v = 4.06 },
			{ u = 3.6, v = 4.06 },
		},
	})

	-- 1층 쇼윈도 포스터(출입문 ±0.95m 바깥) + 도로명주소판 62
	windowSticker(F, -1.28, 1.18, 0.18, 0.38, 1.52, rgb(32, 34, 38), {
		{ text = "T\nA\nK\nE\nO\nU\nT", color = WHITE, sy = 0.84, thick = 0.015 },
	}, { lit = false, canvasH = 140 })
	menuBoard(F, 1.58, 1.18, 0.18, 0.88, 1.52, rgb(42, 44, 48), WHITE, {
		{ text = "MENU", color = rgb(188, 34, 38), y = 0.14, sy = 0.16, thick = 0.02 },
		{
			text = "오리지널\n현미베이크\n로스트치킨",
			color = INK,
			y = 0.58,
			sy = 0.58,
		},
	}, { lit = false, canvasH = 128 })
	windowSticker(F, 4.02, 1.18, 0.18, 0.76, 1.52, rgb(36, 38, 42), {
		{
			text = "신선한\n국내산\n냉장육\n100% 다릿살",
			color = rgb(246, 212, 68),
			sy = 0.78,
			thick = 0.018,
		},
	}, { lit = false, canvasH = 128 })
	flushPlate(F, -h + 0.24, frontWOff, "62", 1.88)

	-- 2층 하부 짙은 화강석 띠 + 5칸 백색 프레임 청색 리본창 + 수평 석재 처마띠
	Dress.box(F, "BandUnder2F", 0, 4.46, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(F, 0, 5.45, b.W - 0.82, 1.55, {
		frame = WHITE,
		glass = glassBlue,
		cols = 5,
		rows = 2,
		sill = sillCol,
	})
	sillStain(F, 0, 4.64, b.W - 0.82, stainCol, 0.034)
	Dress.box(F, "Cornice2F", 0, 6.72, 0.1, b.W + 0.16, 0.22, 0.22, trim)

	-- 옥상 파라펫 + 시그니처 중앙 반원 아치 석재 크라운(파라펫 상단 위로만 돌출)
	Dress.parapet(b, TOP, 0.44, stone, rgb(104, 100, 98))
	Dress.box(F, "ArchBase", 0, TOP + 0.68, -0.23, 1.68, 0.48, 0.42, stone, true)
	local archCrown = Dress.box(F, "ArchDome", 0, TOP + 1.06, -0.22, 0.44, 1.24, 1.24, stone, true)
	archCrown.Shape = Enum.PartType.Cylinder
	archCrown.CFrame = F.cf
		* CFrame.new(V(0, TOP + 1.06, -0.22) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local oculus = Dress.box(F, "ArchOculus", 0, TOP + 1.06, 0.02, 0.04, 0.74, 0.74, {
		color = rgb(44, 48, 54),
		material = METAL,
	})
	oculus.Shape = Enum.PartType.Cylinder
	oculus.CFrame = F.cf
		* CFrame.new(V(0, TOP + 1.06, 0.02) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	-- 보도 앞 주차 흑색 배달 스쿠터(doorU=0.0 ±1.35m 바깥, CanCollide=false)
	local scLook: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local scPieces: { BasePart } = {
		Dress.box(F, "ScDeck", -2.35, 0.44, 1.55, 1.45, 0.34, 0.46, scLook),
		Dress.box(F, "ScFront", -1.78, 0.78, 1.55, 0.28, 0.64, 0.42, scLook),
		Dress.box(F, "ScSeat", -2.42, 0.76, 1.55, 0.62, 0.14, 0.36, scLook),
		Dress.box(F, "ScBox", -3.02, 0.94, 1.55, 0.46, 0.42, 0.44, scLook),
		Dress.box(F, "ScBar", -1.76, 1.06, 1.55, 0.06, 0.05, 0.68, scLook),
	}
	for _, sx in { -1.72, -2.92 } do
		local sw = Dress.box(F, "ScWhl", sx, 0.22, 1.55, 0.12, 0.44, 0.44, scLook)
		sw.Shape = Enum.PartType.Cylinder
		sw.CFrame = F.cf * CFrame.new(V(sx, 0.22, 1.55) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
		table.insert(scPieces, sw)
	end
	safeWeld(F, scPieces, "DeliveryScooter", scLook, false, true)

	-- 측면·후면 창·설비·옥상
	for _, lv in { 5.3, 8.3 } do
		for _, sf in { L, R } do
			for _, u in { -3.8, 0.2, 3.8 } do
				Dress.window(sf, u, lv, 1.45, 1.25, {
					frame = WHITE,
					glass = glassBlue,
					cols = 2,
					sill = sillCol,
				})
				sillStain(sf, u, lv - 0.64, 1.45, stainCol, 0.015)
			end
		end
		for _, u in { -2.4, 2.4 } do
			Dress.window(B, u, lv, 1.55, 1.25, {
				frame = WHITE,
				glass = glassBlue,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, lv - 0.64, 1.55, stainCol, 0.015)
		end
	end
	downpipe(R, -b.D * 0.5 + 0.55, 3.4, rgb(124, 128, 134), { wOff = sideWOff })
	downpipe(R, -b.D * 0.5 + 0.55, TOP, rgb(124, 128, 134), { wOff = 0.0, vBot = 3.55 })
	acUnit(R, 2.1, 4.05, 0.0, { scale = 0.92 })
	wallUtils(R, { wOff = 0.0, vents = { { u = -1.8, v = 4.25 }, { u = 2.1, v = 7.35 } } })
	downpipe(L, b.D * 0.5 - 0.55, 3.4, rgb(124, 128, 134), { wOff = sideWOff })
	downpipe(L, b.D * 0.5 - 0.55, TOP, rgb(124, 128, 134), { wOff = 0.0, vBot = 3.55 })
	gasMeterPipe(L, 1.8, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	wallUtils(L, { wOff = sideWOff, meterBox = { u = -1.8, v = 1.45 } })
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.2,
			d = 10.6,
			su = 3.0,
			sd = 3.4,
			h = 2.25,
			look = stone,
			doorFace = "right",
		},
		waterTank = { u = 2.4, d = 11.4, radius = 0.65, h = 1.4 },
		vents = { { u = 0.2, d = 8.5, h = 0.65 } },
	})
end

-- ── 4) 강남5길 60: 강남 고깃집 (흑색 수평 사이딩 2층 + 상단 우드 루버 띠 + 분리 회백 어닝 2개 + 실외기) ──
Gangnam5Remaining["강남5길 60"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.3
	local darkSiding: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local woodCrown: Dress.Look = { color = rgb(154, 108, 66), family = "wood_slat" }
	local darkWood: Dress.Look = { color = rgb(78, 56, 42), family = "wood_slat" }
	local glassObs = rgb(88, 108, 114)
	local sillCol = rgb(216, 218, 220)

	Dress.mass(F, "Body", -h, h, 0, 6.15, 0, b.D, darkSiding)
	Dress.mass(F, "WoodCrown", -h, h, 6.15, TOP, 0, b.D, woodCrown)
	Dress.box(L, "WestWoodWall", 0, 3.075, 0.03, b.D, 6.15, 0.05, darkWood)
	-- 흑색 수평 사이딩 줄눈(창문 비껴 분리) + 상단 우드 크라운 수평 루버 줄눈
	wallJoints(F, -h + 0.06, h - 0.06, 2.8, 4.18, 0.28, 0, rgb(22, 24, 28), 0.012, {
		thick = 0.012,
		noVert = true,
	})
	wallJoints(F, -h + 0.06, h - 0.06, 6.22, TOP - 0.06, 0.2, 0, rgb(104, 72, 44), 0.012, {
		thick = 0.014,
		noVert = true,
	})

	-- 1층 하부 콘크리트 기단 + 좌측 4칸 따뜻한 목재 실내 쇼윈도 + 우측 양개 출입문
	Dress.box(F, "BaseCurb", 0, 0.08, 0.05, b.W, 0.16, 0.1, {
		color = rgb(76, 76, 80),
		material = Enum.Material.Concrete,
	})
	Dress.box(F, "GrillBack", -2.2, 1.32, 0.015, 4.4, 2.3, 0.012, { color = rgb(52, 34, 24) })
	Dress.box(F, "GrillGlow", -2.2, 2.22, 0.026, 4.0, 0.12, 0.008, {
		color = rgb(238, 186, 116),
		material = Enum.Material.Neon,
	})
	for _, sl in { -3.5, -2.2, -0.9 } do
		Dress.box(F, "GrillTable", sl, 0.62, 0.025, 0.95, 0.8, 0.008, { color = rgb(94, 52, 34) })
	end
	local paneG = Dress.box(F, "GrillPane", -2.2, 1.32, 0.04, 4.4, 2.3, 0.01, {
		color = rgb(86, 72, 62),
	})
	paneG.Transparency = 0.38
	paneG.CastShadow = false
	local frameLook: Dress.Look = { color = INK, material = METAL }
	local gmPieces: { BasePart } = {
		Dress.box(F, "GmTop", -2.2, 2.45, 0.06, 4.46, 0.06, 0.05, frameLook),
		Dress.box(F, "GmBot", -2.2, 0.18, 0.06, 4.46, 0.06, 0.05, frameLook),
	}
	for idx = 0, 4 do
		table.insert(
			gmPieces,
			Dress.box(F, "GmV", -4.4 + 4.4 * idx / 4, 1.32, 0.06, 0.055, 2.3, 0.05, frameLook)
		)
	end
	safeWeld(F, gmPieces, "GrillMullions", frameLook, false, false)

	doorDetail(F, 2.65, {
		width = 1.56,
		height = 2.42,
		wOff = 0.08,
		frameCol = INK,
		handleCol = rgb(210, 214, 218),
		walkable = false,
		double = true,
		stepH = 0.08,
		noMat = true,
		leafCol = rgb(82, 92, 98),
	})
	windowSticker(F, 3.04, 1.64, 0.14, 0.5, 0.24, rgb(36, 38, 42), {
		{ text = "OPEN", color = WHITE, sy = 0.72, thick = 0.018 },
	}, { lit = false, canvasH = 104 })

	-- 분리된 회백색 어닝 2개(좌 식사창 위 + 우 출입구 위, 중앙 기둥 이격)
	ribbedAwning(F, -2.2, 2.72, 4.55, 0.52, 0.42, rgb(212, 214, 218), rgb(52, 56, 62))
	ribbedAwning(F, 2.45, 2.72, 4.0, 0.52, 0.42, rgb(212, 214, 218), rgb(52, 56, 62))

	-- 1층 '강남 고깃집' 백색 캘리그래피(돼지 아이콘 제외) + 우측 '생삼겹 전문·닭매운탕' 명패(전화번호 제외) + 조명 3구
	local mainSign = Dress.sign(F, -1.65, 3.38, 0.05, 5.1, 0.96, nil, {
		{ text = "강남 고깃집", color = WHITE, sy = 0.72, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(mainSign, 5.1, 0.96, { { text = "강남 고깃집", color = WHITE, sy = 0.72 } })
	signBox(F, 3.05, 3.38, 0.07, 2.38, 0.72, rgb(30, 32, 36), rgb(38, 40, 44), {
		{ text = "생삼겹 전문\n닭매운탕", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { depth = 0.14, trim = 0.04, lit = false, canvasH = 112 })
	wallUtils(F, {
		wOff = 0.0,
		lamps = {
			{ u = -3.4, v = 3.95 },
			{ u = -1.65, v = 3.95 },
			{ u = 0.15, v = 3.95 },
		},
	})
	flushPlate(F, -h + 0.25, 0.0, "60", 1.9)

	-- 1층 전면 실외기 2대(BaseCurb 바깥 밀착) + 택배 박스 2개(문턱 이격) + 우측 끝 노랑 세로 입간판
	acUnit(F, 0.62, 0.37, 0.11, { ground = true, scale = 1.0, doubleStack = true, hoseSide = -1 })
	acUnit(F, -0.35, 0.306, 0.11, { ground = true, scale = 0.78, hoseSide = 1 })
	local boxLook: Dress.Look = { color = rgb(168, 134, 92) }
	local boxPieces: { BasePart } = {
		Dress.box(F, "Box1", 1.2, 0.2, 0.42, 0.32, 0.4, 0.34, boxLook),
		Dress.box(F, "Box2", 1.53, 0.18, 0.42, 0.3, 0.36, 0.32, boxLook),
	}
	safeWeld(F, boxPieces, "DeliveryBoxes", boxLook, false, true)
	-- 우측 끝 노랑·적색 세로 메뉴 입간판
	local bannerFrame: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	Dress.box(F, "MenuStandBase", 4.05, 0.04, 0.56, 0.84, 0.08, 0.42, bannerFrame)
	local standSign = Dress.sign(F, 4.05, 0.88, 0.58, 0.78, 1.56, rgb(236, 204, 48), {
		{
			text = "얼큰\n닭매운탕",
			color = rgb(186, 28, 32),
			x = 0.28,
			sx = 0.44,
			sy = 0.82,
			thick = 0.02,
		},
		{
			text = "냉동\n삼겹살",
			color = INK,
			x = 0.74,
			sx = 0.44,
			sy = 0.82,
			thick = 0.02,
		},
	}, { lit = false })
	standSign.Size = V(0.78, 1.56, 0.04) * SPM
	standSign.CFrame = F.cf * CFrame.new(V(4.05, 0.88, 0.58) * SPM)
	fitSignCanvas(
		standSign,
		0.78,
		1.56,
		{ { text = "얼큰\n닭매운탕", color = rgb(186, 28, 32), sy = 0.82 } },
		140
	)

	-- 2층 비대칭 백색 프레임 창 2개 + 측면·후면·옥상
	Dress.window(F, -2.05, 5.05, 2.35, 1.55, {
		frame = WHITE,
		glass = glassObs,
		cols = 2,
		sill = sillCol,
	})
	Dress.window(F, 2.15, 5.3, 2.55, 1.05, {
		frame = WHITE,
		glass = glassObs,
		cols = 2,
		sill = sillCol,
	})
	local Lwood: Dress.Face = {
		cf = L.cf * CFrame.new(V(0, 0, 0.055) * SPM),
		width = L.width,
		parent = L.parent,
	}
	for _, sf in { Lwood, R, B } do
		for _, u in { -2.4, 2.4 } do
			Dress.window(sf, u, 4.95, 1.35, 1.15, {
				frame = WHITE,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
		end
	end
	downpipe(L, b.D * 0.5 - 0.35, TOP, rgb(44, 46, 50), { wOff = 0.05 })
	downpipe(R, -b.D * 0.5 + 0.35, TOP, rgb(44, 46, 50), { wOff = 0.0 })
	gasMeterPipe(L, -2.4, 5.8, rgb(222, 186, 46), { wOff = 0.05, meterCount = 1 })
	wallUtils(
		R,
		{ wOff = 0.0, vents = { { u = 1.6, v = 4.25 }, { u = -2.2, v = 4.25, louver = true } } }
	)
	Dress.parapet(b, TOP, 0.28, woodCrown, rgb(62, 46, 36))
	rooftopGear(b, TOP, {
		waterTank = { u = -2.2, d = 8.4, radius = 0.62, h = 1.35 },
		vents = { { u = 1.8, d = 7.2, h = 0.65 } },
	})
end

-- ── 5) 강남5길 58: 강남한의원 · 태양광 전문기업 (주)임카 (분홍회색 타일 3층 + 우측 개방 차량 통로 포털 + 세로 돌출 간판) ──
Gangnam5Remaining["강남5길 58"] = function(model: Model)
	local doorU = 0.0
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, _, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local roseTile: Dress.Look = { color = rgb(162, 146, 146), family = "tile_large" }
	local seamCol = rgb(124, 110, 110)
	local plum = rgb(106, 46, 86)
	local terracotta = rgb(194, 88, 48)
	local frameDark = rgb(58, 62, 68)
	local sillCol = rgb(138, 126, 126)
	local stainCol = rgb(112, 98, 98)
	local glassTeal = rgb(88, 128, 124)
	local glassBlue = rgb(94, 138, 178)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0
	local splitU = 2.3 -- 좌측 3층 주건물(-h..2.30) vs 우측 개방 통로 포털(2.30..h)

	-- 2~3층 주 본체(좌측 -h..2.30 만 점유, 우측 2.30..h 는 실제 개방 통로 상공!)
	Dress.mass(F, "Body", -h, splitU, 3.4, TOP, 0, b.D, roseTile)
	-- 타일 수평 줄눈(창문 비껴 분리)
	for _, band in { { 3.5, 4.28 }, { 6.95, 7.68 }, { 9.3, TOP - 0.1 } } do
		wallJoints(F, -h + 0.08, splitU - 0.08, band[1], band[2], 0.52, 0, seamCol, 0.012, {
			thick = 0.014,
			noVert = true,
		})
	end

	-- 1층 좌측 한의원(doorU=0.0 walkable ShopFloor 보존) + 우측 실제 개방 통로 포털(u=2.30..h)
	if hasInt then
		prepareInterior(model, b, doorU, roseTile)
		-- 우측 개방 통로(u > splitU)를 막는 FillerE 제거 + FillerB 는 [-h..splitU] 안으로 제한
		for _, child in b.folder:GetChildren() do
			if child.Name == "FillerE" or child.Name == "FillerB" then
				child:Destroy()
			end
		end
		local sf58 = model:FindFirstChild("ShopFloor")
		if sf58 and sf58:IsA("BasePart") then
			local rel = F.cf:ToObjectSpace(sf58.CFrame)
			local sx, sy, sz = sf58.Size.X * 0.5, sf58.Size.Y * 0.5, sf58.Size.Z * 0.5
			local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
			local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
			local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
			local pos = rel.Position / SPM
			local bu0 = math.max(-h, pos.X - hx - 0.2)
			local bu1 = math.min(splitU, pos.X + hx + 0.2)
			local roomD = -(pos.Z - hz) + 0.2
			if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
				Dress.mass(F, "FillerB", bu0, bu1, 0, 3.4, roomD, b.D, roseTile)
			end
		end
		-- 우측 개방 통로(u > 2.30)의 가구·우측 FrontCollider 정리(한의원 doorU=0.0 통로는 보존)
		for _, child in model:GetChildren() do
			if child.Name == "Landmark" or not child:IsA("BasePart") then
				continue
			end
			if child.Name == "StorefrontCollider_2" then
				child:Destroy()
				continue
			end
			local keep = false
			for _, pat in KEEP_INTERIOR do
				if string.find(child.Name, pat) then
					keep = true
					break
				end
			end
			if keep then
				continue
			end
			local rel = F.cf:ToObjectSpace(child.CFrame)
			local pos = rel.Position / SPM
			if pos.X > splitU - 0.05 and pos.Z > -b.D and pos.Z < 0.35 and pos.Y < 3.0 then
				child:Destroy()
			end
		end
		-- 우측 FrontCollider 를 splitU 까지만 남기고 개방 통로는 실제로 열기
		for _, child in b.folder:GetChildren() do
			if child.Name == "FrontCollider" and child:IsA("BasePart") then
				local rel = F.cf:ToObjectSpace(child.CFrame)
				if rel.Position.X / SPM > doorU then
					child:Destroy()
				end
			end
		end
		local rightCol = Dress.box(
			F,
			"FrontCollider",
			(doorU + 0.95 + splitU) * 0.5,
			1.7,
			0.05,
			splitU - (doorU + 0.95),
			3.4,
			0.16,
			{ color = WHITE },
			true
		)
		rightCol.Transparency = 1
		rightCol.CastShadow = false
		rightCol.CanQuery = false
		Dress.wall(F, "Wall1F", -h, splitU, 0, 3.4, 0.14, roseTile, {
			{ u0 = -4.55, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
			{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.55 },
			{ u0 = doorU + 0.95, u1 = splitU - 0.25, v0 = 0.1, v1 = 2.55 },
		})
		Dress.wall(L, "Side1F", -L.width / 2, L.width / 2, 0, 3.4, 0.12, roseTile)
		Dress.wall(B, "Side1F", -splitU, h, 0, 3.4, 0.12, roseTile)
	else
		Dress.mass(F, "GroundCore", -h, splitU, 0, 3.4, 0, b.D, roseTile)
	end
	-- 우측 개방 통로 격벽(u=2.30, doorU=0.0 과 2.30m 이격) + 바닥 콘크리트 + 우측 포털 기둥 + 상부 보
	Dress.box(F, "PortalInnerWall", splitU - 0.1, 1.7, -b.D * 0.5, 0.2, 3.4, b.D, roseTile, true)
	Dress.box(F, "PortalApron", (splitU + h) * 0.5, 0.03, -b.D * 0.5, h - splitU, 0.06, b.D, {
		color = rgb(148, 146, 142),
		material = Enum.Material.Concrete,
	}, false)
	Dress.box(F, "PortalPierR", h - 0.22, 3.45, -0.32, 0.44, 6.9, 0.64, roseTile, true)
	Dress.box(F, "PortalPierCap", h - 0.22, 6.96, -0.32, 0.52, 0.12, 0.72, {
		color = rgb(78, 74, 74),
		material = METAL,
	})
	Dress.box(
		F,
		"PortalBridge",
		(splitU + h) * 0.5,
		3.25,
		-1.2,
		h - splitU,
		0.82,
		2.4,
		roseTile,
		true
	)

	-- 1층 한의원 쇼윈도·출입문·주황 간판·포털 보라 간판·세로 돌출 간판(전화번호·로고 제외)
	shopGlass(F, -4.55, doorU - 0.95, 0.1, 2.52, 2, rgb(76, 56, 48), rgb(164, 148, 128), hasInt)
	shopGlass(
		F,
		doorU + 0.95,
		splitU - 0.25,
		0.1,
		2.52,
		1,
		rgb(76, 56, 48),
		rgb(164, 148, 128),
		hasInt
	)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.46,
		wOff = frontWOff,
		frameCol = rgb(72, 54, 46),
		handleCol = rgb(210, 214, 218),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(54, 48, 48),
	})
	-- 하단 보라색 한방치료 포스터(좌측 2칸 멀리언 -2.75 비껴 2매 분리 + 우측 1매)
	windowSticker(F, -3.65, 0.68, 0.18, 1.56, 0.96, plum, {
		{ text = "침 · 추나", color = WHITE, sy = 0.48, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, -1.85, 0.68, 0.18, 1.56, 0.96, plum, {
		{ text = "한약 · 약침", color = WHITE, sy = 0.48, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, 1.5, 0.68, 0.18, 0.96, 0.96, plum, {
		{ text = "한방\n치료", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { lit = false, canvasH = 104 })

	local mainW = frontWOff + 0.08
	signBox(
		F,
		(-h + splitU) * 0.5,
		3.22,
		mainW,
		splitU + h - 0.36,
		1.04,
		rgb(142, 62, 34),
		terracotta,
		{
			{ text = "강남한의원", color = WHITE, sy = 0.68, thick = 0.03 },
		},
		{ depth = 0.18, trim = 0.05, lit = true }
	)
	signBox(F, (splitU + h) * 0.5, 3.22, 0.09, h - splitU - 0.08, 1.02, rgb(78, 34, 62), plum, {
		{
			text = "침·추나·한약·약침\n교통사고 한방치료\n실비보험 혜택",
			color = WHITE,
			sy = 0.78,
			thick = 0.018,
		},
	}, { depth = 0.18, trim = 0.045, lit = true, canvasH = 160 })
	rectBlade(F, h - 0.14, 5.35, 0.48, 2.95, rgb(138, 42, 68), {
		{ text = "강\n남\n한\n의\n원", color = WHITE, sy = 0.84, thick = 0.025 },
	}, { frameCol = rgb(78, 34, 52), lit = true, canvasH = 260 })
	flushPlate(F, -h + 0.32, frontWOff, "58", 1.88)
	wallUtils(F, { wOff = 0.0, cctv = { u = splitU + 0.35, v = 2.8, yaw = 14 } })

	-- 2층 3칸 청록 창 + 연하늘색 '태양광 전문기업 (주)임카' 배너(전화번호 제외)
	local bodyMid = (-h + splitU) * 0.5
	Dress.window(F, bodyMid, 5.08, 6.5, 1.48, {
		frame = frameDark,
		glass = glassTeal,
		cols = 3,
		sill = sillCol,
	})
	sillStain(F, bodyMid, 4.3, 6.5, stainCol, 0.015)
	signBox(F, bodyMid, 6.38, 0.08, 6.9, 0.96, rgb(154, 166, 178), rgb(218, 228, 236), {
		{
			text = "태양광 전문기업",
			color = rgb(32, 52, 114),
			y = 0.38,
			sy = 0.56,
			thick = 0.025,
		},
		{ text = "(주)임카", color = rgb(44, 56, 86), y = 0.8, sy = 0.22 },
	}, { depth = 0.16, trim = 0.04, lit = true })

	-- 3층 비대칭 창 2개(좌 1칸 + 우 넓은 2칸, 실물 확인)
	Dress.window(F, -3.45, 8.48, 1.45, 1.42, {
		frame = frameDark,
		glass = glassBlue,
		cols = 1,
		sill = sillCol,
	})
	sillStain(F, -3.45, 7.73, 1.45, stainCol, 0.015)
	Dress.window(F, -0.25, 8.48, 3.55, 1.42, {
		frame = frameDark,
		glass = glassBlue,
		cols = 2,
		sill = sillCol,
	})
	sillStain(F, -0.25, 7.73, 3.55, stainCol, 0.015)

	-- 노출된 우측 내벽(개방 통로로 면함) + 좌측(L)·후면(B) 창·설비 + 주건물 파라펫·옥상
	local innerR: Dress.Face = {
		cf = F.cf * CFrame.new(V(splitU, 0, -b.D * 0.5) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0),
		width = b.D,
		parent = F.parent,
	}
	for _, lv in { 5.15, 8.45 } do
		for _, u in { -3.2, 2.2 } do
			Dress.window(innerR, u, lv, 1.35, 1.2, {
				frame = frameDark,
				glass = glassBlue,
				cols = 2,
				sill = sillCol,
			})
			Dress.window(L, u, lv, 1.35, 1.2, {
				frame = frameDark,
				glass = glassBlue,
				cols = 2,
				sill = sillCol,
			})
		end
		for _, u in { -1.8, 1.8 } do
			Dress.window(B, u + 1.45, lv, 1.35, 1.2, {
				frame = frameDark,
				glass = glassBlue,
				cols = 2,
				sill = sillCol,
			})
		end
	end
	downpipe(innerR, -b.D * 0.5 + 0.5, TOP, rgb(84, 80, 80), { wOff = 0.0 })
	wallUtils(
		innerR,
		{ wOff = 0.0, meterBox = { u = -1.6, v = 1.45 }, vents = { { u = 0.4, v = 4.2 } } }
	)
	downpipe(L, b.D * 0.5 - 0.45, 3.4, rgb(84, 80, 80), { wOff = sideWOff })
	downpipe(L, b.D * 0.5 - 0.45, TOP, rgb(84, 80, 80), { wOff = 0.0, vBot = 3.55 })
	gasMeterPipe(L, 1.2, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	-- 주 본체(-h..splitU) 전용 옥상 파라펫
	local mainWth = splitU + h
	local capLook: Dress.Look = { color = rgb(78, 74, 74), material = METAL }
	Dress.box(F, "ParapetF", bodyMid, TOP + 0.2, -0.12, mainWth, 0.4, 0.24, roseTile, true)
	Dress.box(F, "CopingF", bodyMid, TOP + 0.43, -0.12, mainWth + 0.08, 0.07, 0.3, capLook)
	Dress.box(F, "ParapetB", bodyMid, TOP + 0.2, -b.D + 0.12, mainWth, 0.4, 0.24, roseTile, true)
	Dress.box(F, "CopingB", bodyMid, TOP + 0.43, -b.D + 0.12, mainWth + 0.08, 0.07, 0.3, capLook)
	Dress.box(L, "ParapetL", 0, TOP + 0.2, -0.12, b.D - 0.48, 0.4, 0.24, roseTile, true)
	Dress.box(L, "CopingL", 0, TOP + 0.43, -0.12, b.D - 0.48, 0.07, 0.3, capLook)
	Dress.box(innerR, "ParapetIR", 0, TOP + 0.2, -0.12, b.D - 0.48, 0.4, 0.24, roseTile, true)
	Dress.box(innerR, "CopingIR", 0, TOP + 0.43, -0.12, b.D - 0.48, 0.07, 0.3, capLook)
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.4,
			d = 8.4,
			su = 2.8,
			sd = 3.0,
			h = 2.1,
			look = roseTile,
			doorFace = "right",
		},
		waterTank = { u = 0.6, d = 9.0, radius = 0.62, h = 1.35 },
	})
end

-- ── 6) 강남5길 54: 방가전 민속주점 (중회색 화강석 + 2~3층 전면 청색 커튼월 + 적색 어닝 + 우측 세로 간판) ──
Gangnam5Remaining["강남5길 54"] = function(model: Model)
	local doorU = 0.2
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local greyStone: Dress.Look = { color = rgb(146, 148, 150), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local silverFrame: Dress.Look = { color = rgb(192, 198, 204), material = METAL }
	local sillCol = rgb(134, 136, 138)
	local stainCol = rgb(106, 108, 110)
	local glassBlue = rgb(92, 146, 190)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyStone)
	finishGround(model, b, hasInt, doorU, greyStone, {
		{ u0 = -h + 0.6, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.6, v0 = 0.1, v1 = 2.55 },
	})
	Dress.box(F, "PlinthL", -h + 0.3, 0.08, frontWOff + 0.015, 0.6, 0.16, 0.03, plinth)
	Dress.box(F, "PlinthR", h - 0.3, 0.08, frontWOff + 0.015, 0.6, 0.16, 0.03, plinth)
	shopGlass(F, -h + 0.6, doorU - 0.95, 0.1, 2.52, 2, INK, rgb(76, 86, 94), hasInt)
	shopGlass(F, doorU + 0.95, h - 0.6, 0.1, 2.52, 2, INK, rgb(76, 86, 94), hasInt)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.46,
		wOff = frontWOff,
		frameCol = INK,
		handleCol = rgb(212, 216, 220),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})

	-- 1층 적색 어닝 + 백색 '방 가 전 / 민속주점' 입체 간판(전화번호 제외) + 메뉴 포스터
	ribbedAwning(F, -0.1, 2.72, b.W - 0.85, 0.52, 0.44, rgb(148, 26, 36), rgb(44, 46, 50))
	signBox(
		F,
		-0.1,
		3.46,
		frontWOff + 0.08,
		b.W - 0.9,
		1.08,
		rgb(174, 178, 184),
		rgb(244, 242, 242),
		{
			{ text = "방 가 전", color = INK, x = 0.42, sx = 0.62, sy = 0.72, thick = 0.03 },
			{
				text = "민속주점",
				color = rgb(148, 38, 46),
				x = 0.85,
				sx = 0.24,
				sy = 0.3,
				thick = 0.018,
			},
		},
		{ depth = 0.2, trim = 0.05, lit = true }
	)
	local bgLPaneU = (-h + 0.6) * 0.75 + (doorU - 0.95) * 0.25
	local bgRPaneU = (doorU + 0.95) * 0.75 + (h - 0.6) * 0.25
	windowSticker(F, bgLPaneU, 0.98, 0.18, 1.48, 1.08, rgb(238, 206, 58), {
		{
			text = "해물파전 · 김치전\n동동주 · 막걸리",
			color = INK,
			sy = 0.72,
			thick = 0.018,
		},
	}, { lit = false, canvasH = 112 })
	windowSticker(F, bgRPaneU, 0.98, 0.18, 1.42, 1.08, rgb(238, 206, 58), {
		{ text = "민속주점\n방 가 전", color = rgb(148, 28, 36), sy = 0.72, thick = 0.02 },
	}, { lit = false, canvasH = 112 })
	-- 좌측 기둥 '좋은치과' 소형 안내판(어닝 하단 2.28 아래 밀착) + 번호판 54 + 우측 바닥 실외기(PlinthR 바깥)
	local gapPlaque = Dress.sign(F, -h + 0.28, 1.92, frontWOff + 0.04, 0.48, 0.58, WHITE, {
		{ text = "좋은\n치과", color = rgb(36, 94, 168), sy = 0.72, thick = 0.02 },
	}, { lit = false })
	fitSignCanvas(
		gapPlaque,
		0.48,
		0.58,
		{ { text = "좋은\n치과", color = rgb(36, 94, 168), sy = 0.72 } },
		104
	)
	flushPlate(F, -h + 0.28, frontWOff, "54", 1.36)
	acUnit(F, h - 0.52, 0.348, frontWOff + 0.03, { ground = true, scale = 0.92, hoseSide = -1 })

	-- 2~3층 시그니처 대형 청색 커튼월(층간 스팬드럴 띠 포함) + 우측 석재 기둥 세로 '방가전' 간판
	weldedCurtain(
		F,
		"BlueCurtain",
		-0.45,
		7.12,
		0.06,
		b.W - 2.3,
		6.15,
		5,
		4,
		silverFrame,
		glassBlue
	)
	Dress.box(F, "SpandrelBand", -0.45, 6.75, 0.09, b.W - 2.36, 0.34, 0.04, {
		color = rgb(48, 82, 114),
		reflect = 0.14,
	})
	signBox(F, h - 0.52, 6.95, 0.07, 0.88, 4.3, rgb(172, 176, 182), rgb(242, 240, 240), {
		{ text = "방\n가\n전", color = INK, sy = 0.8, thick = 0.028 },
	}, { depth = 0.14, trim = 0.04, lit = true, canvasH = 280 })

	-- 측면·후면 창·설비·옥상
	for _, lv in { 5.2, 8.4 } do
		for _, sf in { L, R } do
			for _, u in { -4.4, 0.0, 4.4 } do
				Dress.window(sf, u, lv, 1.45, 1.2, {
					frame = WHITE,
					glass = glassBlue,
					cols = 2,
					sill = sillCol,
				})
				sillStain(sf, u, lv - 0.62, 1.45, stainCol, 0.015)
			end
		end
		for _, u in { -2.6, 2.6 } do
			Dress.window(B, u, lv, 1.55, 1.2, {
				frame = WHITE,
				glass = glassBlue,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, lv - 0.62, 1.55, stainCol, 0.015)
		end
	end
	downpipe(R, -b.D * 0.5 + 0.55, 3.4, rgb(84, 88, 94), { wOff = sideWOff })
	downpipe(R, -b.D * 0.5 + 0.55, TOP, rgb(84, 88, 94), { wOff = 0.0, vBot = 3.55 })
	gasMeterPipe(R, -2.0, 8.8, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	wallUtils(R, { wOff = sideWOff, meterBox = { u = 2.0, v = 1.45 } })
	wallUtils(
		R,
		{ wOff = 0.0, vents = { { u = -2.2, v = 4.25 }, { u = 2.2, v = 7.45, louver = true } } }
	)
	downpipe(L, b.D * 0.5 - 0.55, 3.4, rgb(84, 88, 94), { wOff = sideWOff })
	downpipe(L, b.D * 0.5 - 0.55, TOP, rgb(84, 88, 94), { wOff = 0.0, vBot = 3.55 })
	Dress.parapet(b, TOP, 0.42, greyStone, rgb(74, 78, 84))
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.2,
			d = 11.4,
			su = 3.0,
			sd = 3.4,
			h = 2.25,
			look = greyStone,
			doorFace = "right",
		},
		waterTank = { u = 2.4, d = 12.2, radius = 0.66, h = 1.45 },
		vents = { { u = 0.2, d = 9.2, h = 0.65 } },
	})
end

-- ── 7) 강남5길 52: 아이스크림 좋아해? (중회색 화강석 3층 + 흑색 돌출 간판 + 노랑 어닝 + 1.9m 아이스크림 조형물) ──
Gangnam5Remaining["강남5길 52"] = function(model: Model)
	local doorU = 0.3
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local putty: Dress.Look = { color = rgb(148, 146, 142), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(118, 116, 112), family = "granite_panel" }
	local band: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local sillCol = rgb(134, 132, 128)
	local stainCol = rgb(106, 104, 100)
	local glassTeal = rgb(88, 130, 134)
	local glassBlue = rgb(94, 142, 184)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, putty)
	finishGround(model, b, hasInt, doorU, putty, {
		{ u0 = -h + 0.62, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.4, v0 = 0.1, v1 = 2.55 },
	})
	Dress.box(F, "PlinthL", -h + 0.31, 0.08, frontWOff + 0.015, 0.62, 0.16, 0.03, plinth)
	Dress.box(F, "PlinthR", h - 0.2, 0.08, frontWOff + 0.015, 0.4, 0.16, 0.03, plinth)
	shopGlass(F, -h + 0.62, doorU - 0.95, 0.1, 2.52, 2, INK, rgb(76, 86, 94), hasInt)
	shopGlass(F, doorU + 0.95, h - 0.4, 0.1, 2.52, 2, INK, rgb(76, 86, 94), hasInt)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.46,
		wOff = frontWOff,
		frameCol = INK,
		handleCol = rgb(212, 216, 220),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})

	-- 좌측 황색·분홍 POP 쇼윈도(멀리언 비껴 2칸 분리) + 흑색 상단 할인 띠
	local lMid52 = (-h + 0.62 + doorU - 0.95) * 0.5
	local lSpan52 = (doorU - 0.95) - (-h + 0.62)
	local lPaneW52 = lSpan52 * 0.5
	windowSticker(F, lMid52, 2.38, 0.18, lSpan52 - 0.14, 0.24, INK, {
		{
			text = "전 품목 50%~80% SALE",
			color = rgb(246, 214, 62),
			sy = 0.72,
			thick = 0.018,
		},
	}, { lit = false, canvasH = 104 })
	windowSticker(
		F,
		lMid52 - lPaneW52 * 0.5,
		1.24,
		0.18,
		math.min(1.62, lPaneW52 - 0.22),
		1.54,
		rgb(238, 208, 62),
		{
			{ text = "Do you like\nIce cream?", color = INK, y = 0.34, sy = 0.42, thick = 0.02 },
			{
				text = "전품목 SALE",
				color = rgb(184, 34, 62),
				y = 0.78,
				sy = 0.24,
				thick = 0.02,
			},
		},
		{ lit = false, canvasH = 112 }
	)
	windowSticker(
		F,
		lMid52 + lPaneW52 * 0.5,
		1.24,
		0.18,
		math.min(1.62, lPaneW52 - 0.22),
		1.54,
		rgb(240, 174, 192),
		{
			{
				text = "무인\n아이스크림\n할인점",
				color = rgb(62, 34, 48),
				sy = 0.74,
				thick = 0.02,
			},
		},
		{ lit = false, canvasH = 112 }
	)

	-- 우측 돌출 흑색 '아이스크림 좋아해?' 간판 박스 + 하단 노랑 '24H Self Store' 어닝(로고 제외)
	signBox(F, 2.05, 3.24, frontWOff + 0.15, 5.25, 0.98, rgb(24, 26, 30), rgb(28, 30, 34), {
		{
			text = '<font color="#7AC8F4">아이스크림</font> <font color="#F08CA8">좋아해?</font>',
			color = WHITE,
			sy = 0.64,
			thick = 0.025,
		},
	}, { depth = 0.32, trim = 0.05, lit = true })
	ribbedAwning(F, 2.05, 2.68, 5.15, 0.46, 0.34, rgb(232, 198, 48), INK)
	local selfSign = Dress.sign(F, 2.05, 2.22, 0.49, 3.4, 0.22, nil, {
		{ text = "24H Self Store", color = INK, sy = 0.74, thick = 0.018 },
	}, { lit = false })
	fitSignCanvas(selfSign, 3.4, 0.22, { { text = "24H Self Store", color = INK, sy = 0.74 } }, 104)

	-- 시그니처 1.9m 분홍·크림 소프트 아이스크림 콘 조형물(doorU=0.3 ±1.35m 바깥, CanCollide=false)
	local coneLook: Dress.Look = { color = rgb(228, 124, 152) }
	local swirlLook: Dress.Look = { color = rgb(246, 232, 236) }
	local conePieces: { BasePart } = {}
	for _, tier in
		{
			{ v = 0.18, h = 0.36, d = 0.44 },
			{ v = 0.52, h = 0.34, d = 0.56 },
			{ v = 0.85, h = 0.34, d = 0.68 },
		}
	do
		local cPart = Dress.box(F, "ConeT", 3.55, tier.v, 0.68, tier.h, tier.d, tier.d, coneLook)
		cPart.Shape = Enum.PartType.Cylinder
		cPart.CFrame = F.cf
			* CFrame.new(V(3.55, tier.v, 0.68) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(conePieces, cPart)
	end
	safeWeld(F, conePieces, "IceCreamCone", coneLook, false, true)
	local swirlPieces: { BasePart } = {}
	for _, tier in
		{
			{ v = 1.16, h = 0.28, d = 0.72 },
			{ v = 1.42, h = 0.24, d = 0.58 },
			{ v = 1.64, h = 0.22, d = 0.4 },
			{ v = 1.82, h = 0.16, d = 0.2 },
		}
	do
		local sPart = Dress.box(F, "SwirlT", 3.55, tier.v, 0.68, tier.h, tier.d, tier.d, swirlLook)
		sPart.Shape = Enum.PartType.Cylinder
		sPart.CFrame = F.cf
			* CFrame.new(V(3.55, tier.v, 0.68) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(swirlPieces, sPart)
	end
	safeWeld(F, swirlPieces, "IceCreamSwirl", swirlLook, false, true)
	local coneLabel = Dress.sign(F, 3.55, 0.68, 1.04, 0.46, 0.36, nil, {
		{ text = "아이스크림\n좋아해?", color = WHITE, sy = 0.78, thick = 0.015 },
	}, { lit = false })
	fitSignCanvas(
		coneLabel,
		0.46,
		0.36,
		{ { text = "아이스크림\n좋아해?", color = WHITE, sy = 0.78 } },
		104
	)

	-- 보도 원형 꽃 화분 3개(LeafyGrass, doorU=0.3 ±1.35m 바깥) + 좌측 백색 우수관 + 번호판 52
	streetProps(F, {
		pots = {
			{
				u = -3.95,
				w = 1.15,
				potCol = rgb(86, 62, 52),
				leafCol = rgb(148, 128, 62),
				size = 0.95,
			},
			{
				u = -1.95,
				w = 1.15,
				potCol = rgb(86, 62, 52),
				leafCol = rgb(124, 96, 138),
				size = 0.95,
			},
			{
				u = 4.42,
				w = 1.15,
				potCol = rgb(86, 62, 52),
				leafCol = rgb(148, 128, 62),
				size = 0.95,
			},
		},
	})
	downpipe(F, -h + 0.12, 3.4, rgb(232, 234, 236), { wOff = frontWOff })
	downpipe(F, -h + 0.12, 6.7, rgb(232, 234, 236), { wOff = 0.035, vBot = 3.55 })
	downpipe(F, -h + 0.12, TOP, rgb(232, 234, 236), { wOff = 0.0, vBot = 7.0 })
	flushPlate(F, -h + 0.44, frontWOff, "52", 1.9)

	-- 2층 하부 짙은 화강석 띠 + 2~3층 수평 금속 띠 + 창 구성('상가 임대' 시트지, 전화번호 제외) + 3층 백색 발코니 난간
	Dress.box(F, "BandUnder2F", 0, 4.16, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.box(F, "Band2F", 0, 6.82, 0.07, b.W + 0.08, 0.18, 0.14, band)
	Dress.window(F, -3.55, 5.2, 1.6, 1.3, {
		frame = WHITE,
		glass = rgb(84, 104, 112),
		cols = 1,
		sill = sillCol,
	})
	sillStain(F, -3.55, 4.52, 1.6, stainCol, 0.034)
	Dress.window(F, -0.85, 5.2, 2.0, 1.6, {
		frame = WHITE,
		glass = glassTeal,
		cols = 2,
		sill = sillCol,
	})
	sillStain(F, -0.85, 4.38, 2.0, stainCol, 0.034)
	windowSticker(F, -0.85, 5.2, 0.14, 1.6, 1.24, rgb(112, 144, 124), {
		{ text = "상가\n임대", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	Dress.window(F, 2.45, 5.2, 3.6, 1.6, {
		frame = WHITE,
		glass = glassTeal,
		cols = 3,
		sill = sillCol,
	})
	sillStain(F, 2.45, 4.38, 3.6, stainCol, 0.034)

	Dress.window(F, -2.1, 8.35, 2.8, 1.35, {
		frame = WHITE,
		glass = glassBlue,
		cols = 2,
		sill = sillCol,
	})
	sillStain(F, -2.1, 7.64, 2.8, stainCol, 0.015)
	weldRail(F, -2.1, 7.62, 2.88, 0.72, WHITE, 0.16, "Rail3F", false)
	Dress.window(F, 1.8, 8.35, 1.5, 1.35, {
		frame = WHITE,
		glass = glassBlue,
		cols = 1,
		sill = sillCol,
	})
	sillStain(F, 1.8, 7.64, 1.5, stainCol, 0.015)

	-- 측면·후면 창·설비·옥상
	for _, lv in { 5.2, 8.3 } do
		for _, sf in { L, R } do
			for _, u in { -3.4, 0.2, 3.4 } do
				Dress.window(sf, u, lv, 1.4, 1.2, {
					frame = WHITE,
					glass = glassBlue,
					cols = 2,
					sill = sillCol,
				})
				sillStain(sf, u, lv - 0.62, 1.4, stainCol, 0.015)
			end
		end
		for _, u in { -2.4, 2.4 } do
			Dress.window(B, u, lv, 1.5, 1.2, {
				frame = WHITE,
				glass = glassBlue,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, lv - 0.62, 1.5, stainCol, 0.015)
		end
	end
	downpipe(R, -b.D * 0.5 + 0.45, 3.4, rgb(124, 128, 134), { wOff = sideWOff })
	downpipe(R, -b.D * 0.5 + 0.45, TOP, rgb(124, 128, 134), { wOff = 0.0, vBot = 3.55 })
	gasMeterPipe(L, 1.6, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	wallUtils(L, { wOff = sideWOff, meterBox = { u = -2.2, v = 1.45 } })
	wallUtils(R, { wOff = 0.0, vents = { { u = 1.8, v = 4.2 }, { u = -1.8, v = 7.4 } } })
	Dress.parapet(b, TOP, 0.36, putty, rgb(58, 62, 68))
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.0,
			d = 9.6,
			su = 2.8,
			sd = 3.2,
			h = 2.2,
			look = putty,
			doorFace = "right",
		},
		waterTank = { u = 2.2, d = 10.2, radius = 0.64, h = 1.4 },
	})
end

-- ── 8) 강남5길 50: DAY ROSE · 바가지 머리 (중회색 화강석 3층 + 좌 꽃집·중 계단실·우 미용실 분할) ──
Gangnam5Remaining["강남5길 50"] = function(model: Model)
	local doorU = -1.6
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local lightTile: Dress.Look = { color = rgb(146, 144, 142), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(116, 114, 112), family = "granite_panel" }
	local sillCol = rgb(134, 132, 130)
	local stainCol = rgb(106, 104, 102)
	local glassTeal = rgb(88, 132, 134)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, lightTile)
	finishGround(model, b, hasInt, doorU, lightTile, {
		{ u0 = -h + 0.3, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
	})
	Dress.box(F, "PlinthL", -h + 0.15, 0.08, frontWOff + 0.015, 0.3, 0.16, 0.03, plinth)

	-- 좌측 DAY ROSE 꽃집(doorU=-1.6 walkable + 버건디 어닝 + 흑색 입체 간판 + 화분)
	shopGlass(F, -h + 0.3, doorU - 0.95, 0.1, 2.52, 1, INK, rgb(76, 86, 94), hasInt)
	doorDetail(F, doorU, {
		width = 1.84,
		height = 2.44,
		wOff = frontWOff,
		frameCol = INK,
		handleCol = rgb(212, 216, 220),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})
	ribbedAwning(F, -2.02, 2.68, 3.82, 0.46, 0.4, rgb(122, 24, 34), INK)
	signBox(F, -2.02, 3.22, frontWOff + 0.08, 3.84, 0.88, rgb(22, 24, 28), INK, {
		{ text = "DAY ROSE", color = WHITE, sy = 0.64, thick = 0.025 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	streetProps(F, {
		pots = {
			{
				u = -3.45,
				w = 0.48,
				potCol = rgb(168, 114, 86),
				leafCol = rgb(66, 112, 58),
				size = 0.92,
			},
			{
				u = -3.9,
				w = 0.48,
				potCol = rgb(146, 86, 78),
				leafCol = rgb(84, 124, 68),
				size = 0.82,
			},
		},
	})

	-- 중앙 후퇴 계단실 출입문 + 석재 기둥 정중앙 도로명주소판 50
	doorDetail(F, 0.12, {
		width = 0.78,
		height = 2.4,
		wOff = frontWOff + 0.02,
		frameCol = rgb(52, 56, 62),
		handleCol = rgb(206, 210, 214),
		walkable = false,
		double = false,
		stepH = 0.06,
		noMat = true,
		leafCol = rgb(68, 86, 94),
	})
	flushPlate(F, -0.46, frontWOff, "50", 1.88)

	-- 우측 '바가지 머리' 미용실(오타 '배기지' 수정! 화이트 시어 커튼 + 하단 띠 + 우측 기둥 세로 간판, 전화번호 제외)
	local salU1 = h - 0.56
	local salMid = (0.58 + salU1) * 0.5
	local salW = salU1 - 0.58
	shopGlass(F, 0.58, salU1, 0.1, 2.52, 2, rgb(192, 194, 198), rgb(208, 212, 218), false, 0.16)
	-- 하부 반투명 시어 커튼(ShopGlass 0.175 바깥, ShopFrame 0.19~0.22 안쪽)
	local curtain = Dress.box(F, "SalonCurtain", salMid, 0.92, 0.18, salW - 0.12, 1.38, 0.012, {
		color = rgb(244, 244, 246),
	})
	curtain.Transparency = 0.24
	curtain.CastShadow = false
	signBox(F, 2.1, 3.22, frontWOff + 0.08, 3.6, 0.88, rgb(182, 184, 188), rgb(240, 238, 242), {
		{ text = "바가지 머리", color = rgb(84, 36, 68), sy = 0.66, thick = 0.028 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	windowSticker(F, salMid, 0.48, 0.235, salW - 0.18, 0.44, rgb(242, 238, 240), {
		{ text = "바가지 머리", color = rgb(146, 36, 68), sy = 0.66, thick = 0.02 },
	}, { lit = false, canvasH = 104, solidGlass = true })
	local pierSign = Dress.sign(
		F,
		h - 0.34,
		1.48,
		frontWOff + 0.04,
		0.32,
		1.88,
		rgb(242, 238, 242),
		{
			{ text = "바\n가\n지\n머\n리", color = rgb(146, 36, 68), sy = 0.84, thick = 0.02 },
		},
		{ lit = false }
	)
	fitSignCanvas(
		pierSign,
		0.32,
		1.88,
		{ { text = "바\n가\n지\n머\n리", color = rgb(146, 36, 68), sy = 0.84 } },
		160
	)
	downpipe(F, h - 0.05, 3.4, rgb(44, 46, 50), { wOff = frontWOff })
	downpipe(F, h - 0.05, TOP, rgb(44, 46, 50), { wOff = 0.035, vBot = 3.55 })

	-- 2층 하부 짙은 화강석 띠 + 2~3층 5칸 백색 프레임 청록 리본창(2층 좌끝 전화번호는 개인정보 규칙상 완전 생략)
	Dress.box(F, "BandUnder2F", 0, 4.24, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(F, 0, 5.25, b.W - 0.72, 1.45, {
		frame = WHITE,
		glass = glassTeal,
		cols = 5,
		sill = sillCol,
	})
	sillStain(F, 0, 4.48, b.W - 0.72, stainCol, 0.034)
	Dress.window(F, 0, 8.35, b.W - 0.72, 1.45, {
		frame = WHITE,
		glass = glassTeal,
		cols = 5,
		sill = sillCol,
	})
	sillStain(F, 0, 7.58, b.W - 0.72, stainCol, 0.015)

	-- 측면·후면 창·설비·우측 골목 목재 대문·옥상
	for _, lv in { 5.2, 8.3 } do
		for _, sf in { L, R } do
			for _, u in { -3.2, 2.4 } do
				Dress.window(sf, u, lv, 1.35, 1.2, {
					frame = WHITE,
					glass = glassTeal,
					cols = 2,
					sill = sillCol,
				})
				sillStain(sf, u, lv - 0.62, 1.35, stainCol, 0.015)
			end
		end
		for _, u in { -2.0, 2.0 } do
			Dress.window(B, u, lv, 1.4, 1.2, {
				frame = WHITE,
				glass = glassTeal,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
	end
	gasMeterPipe(L, 1.4, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	wallUtils(L, { wOff = sideWOff, meterBox = { u = -2.4, v = 1.45 } })
	wallUtils(R, { wOff = 0.0, vents = { { u = -1.2, v = 4.25 }, { u = 1.2, v = 7.45 } } })
	Dress.box(R, "AlleyWoodGate", -b.D * 0.5 + 1.2, 0.9, 0.52, 0.08, 1.8, 0.96, {
		color = rgb(134, 96, 62),
		material = Enum.Material.WoodPlanks,
	})
	Dress.parapet(b, TOP, 0.36, lightTile, rgb(74, 76, 80))
	rooftopGear(b, TOP, {
		penthouse = {
			u = -1.6,
			d = 8.6,
			su = 2.6,
			sd = 3.0,
			h = 2.15,
			look = lightTile,
			doorFace = "right",
		},
		waterTank = { u = 1.8, d = 9.2, radius = 0.62, h = 1.35 },
	})
end

-- ── 9) 강남5길 49: 강남 짬뽕 (중회색 화강석 3층 + 깊은 개방 1층 필로티(d=3.8m) 안쪽 간판 + 보도 흰 세로 지주간판) ──
Gangnam5Remaining["강남5길 49"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local PILOTI_D = 3.8
	local silverStone: Dress.Look = { color = rgb(148, 150, 154), family = "granite_panel" }
	local pierStone: Dress.Look = { color = rgb(112, 78, 70), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(118, 120, 124), family = "granite_panel" }
	local eaveDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local sillCol = rgb(138, 140, 144)
	local stainCol = rgb(108, 110, 114)
	local glassTeal = rgb(88, 126, 128)

	-- 2~3층 본체(전체 깊이) + 1층 깊은 개방 필로티(d=0..3.8m 개방, d=3.8..b.D 후면 본체)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, silverStone)
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, PILOTI_D, b.D, pierStone)
	-- 필로티 전면 모서리 기둥 + 우중 구조 기둥 + 바닥 포장 + 천장 소핏·LED 2등
	Dress.box(F, "PierL", -h + 0.45, 1.7, -0.45, 0.9, 3.4, 0.9, pierStone, true)
	Dress.box(F, "PierR", h - 0.45, 1.7, -0.45, 0.9, 3.4, 0.9, pierStone, true)
	Dress.box(F, "PierM", 2.35, 1.7, -0.48, 0.56, 3.4, 0.56, pierStone, true)
	Dress.box(F, "PilotiApron", 0, 0.03, -PILOTI_D * 0.5, b.W, 0.06, PILOTI_D, {
		color = rgb(156, 150, 144),
		material = Enum.Material.Concrete,
	}, false)
	Dress.box(F, "PilotiSoffit", 0, 3.34, -PILOTI_D * 0.5, b.W - 0.2, 0.12, PILOTI_D, {
		color = rgb(52, 54, 58),
		family = "painted_concrete",
	}, true)
	for _, lu in { -2.4, 0.4 } do
		Dress.box(F, "PilotiLED", lu, 3.27, -1.85, 1.2, 0.04, 0.24, {
			color = rgb(252, 234, 190),
			material = Enum.Material.Neon,
		})
	end

	-- d=3.8m 후퇴 내벽 기준면(innerF): 실제 안쪽 벽에 '강남 짬뽕' 간판 + 따뜻한 식당 쇼윈도·출입문 밀착!
	local innerF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -PILOTI_D) * SPM),
		width = b.W,
		parent = F.parent,
	}
	signBox(innerF, -0.75, 2.8, 0.08, 7.8, 0.82, rgb(26, 28, 32), rgb(34, 36, 40), {
		{ text = "강남 짬뽕", color = WHITE, sy = 0.7, thick = 0.03 },
	}, { depth = 0.16, trim = 0.045, lit = true })
	Dress.box(innerF, "JjamRedAccent", -0.65, 2.94, 0.265, 0.26, 0.24, 0.02, {
		color = rgb(206, 42, 46),
	})
	-- 안쪽 식당 유리창(따뜻한 실내 조명 + 메뉴 포스터) + 중앙 출입문(signBox 하단 2.345 아래 밀착)
	Dress.box(innerF, "RestBack", -0.75, 1.18, 0.015, 7.6, 2.16, 0.012, { color = rgb(56, 38, 28) })
	Dress.box(innerF, "RestGlow", -0.75, 2.1, 0.026, 7.0, 0.12, 0.008, {
		color = rgb(248, 208, 134),
		material = Enum.Material.Neon,
	})
	local rPane = Dress.box(innerF, "RestPane", -0.75, 1.18, 0.04, 7.6, 2.16, 0.01, {
		color = rgb(94, 82, 70),
	})
	rPane.Transparency = 0.36
	rPane.CastShadow = false
	doorDetail(innerF, 0.35, {
		width = 1.78,
		height = 2.24,
		wOff = 0.08,
		frameCol = INK,
		handleCol = rgb(212, 216, 220),
		walkable = false,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
		leafCol = rgb(92, 80, 68),
	})
	windowSticker(innerF, -2.55, 1.28, 0.14, 2.2, 1.15, rgb(236, 198, 72), {
		{
			text = "짜장면 · 짬뽕\n탕수육 전문",
			color = rgb(146, 28, 32),
			sy = 0.72,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 112 })
	flushPlate(F, -h + 0.45, 0.0, "49", 1.9)

	-- 보도 좌측(동) 둥근 상단 백색 세로 입간판(지주형 '강남 짬뽕', 전화번호 제외, CanCollide=false)
	local pyU, pyW = -4.25, 1.45
	Dress.box(F, "PylonBase", pyU, 0.08, pyW, 0.68, 0.16, 0.42, { color = INK, material = METAL })
	Dress.box(F, "PylonBody", pyU, 1.02, pyW, 0.6, 1.72, 0.32, { color = rgb(242, 242, 240) })
	local pyCap =
		Dress.box(F, "PylonCap", pyU, 1.88, pyW, 0.32, 0.6, 0.6, { color = rgb(242, 242, 240) })
	pyCap.Shape = Enum.PartType.Cylinder
	pyCap.CFrame = F.cf * CFrame.new(V(pyU, 1.88, pyW) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
	for _, sideYaw in { 0, math.pi } do
		local pyFace: Dress.Face = {
			cf = F.cf * CFrame.new(V(pyU, 0, pyW) * SPM) * CFrame.Angles(0, sideYaw, 0),
			width = 0.6,
			parent = F.parent,
		}
		local pySign = Dress.sign(pyFace, 0, 1.04, 0.17, 0.52, 1.62, nil, {
			{ text = "강\n남\n짬\n뽕", color = rgb(164, 30, 34), sy = 0.84, thick = 0.025 },
		}, { lit = true })
		fitSignCanvas(
			pySign,
			0.52,
			1.62,
			{ { text = "강\n남\n짬\n뽕", color = rgb(164, 30, 34), sy = 0.84 } },
			220
		)
	end

	-- 2층 하부 짙은 화강석 띠 + 2~3층 실물 비대칭 3창 리듬(2F: 좌3·중2·우2 / 3F: 좌2·중3·우2) + 흑색 캔틸레버 처마
	Dress.box(F, "BandUnder2F", 0, 4.3, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	for _, spec in
		{
			{ u = -2.85, v = 5.28, w = 2.75, cols = 3 },
			{ u = 0.65, v = 5.28, w = 1.45, cols = 2 },
			{ u = 3.55, v = 5.28, w = 1.55, cols = 2 },
			{ u = -3.65, v = 8.35, w = 1.55, cols = 2 },
			{ u = -0.15, v = 8.35, w = 2.95, cols = 3 },
			{ u = 3.55, v = 8.35, w = 1.55, cols = 2 },
		}
	do
		Dress.window(F, spec.u, spec.v, spec.w, 1.35, {
			frame = WHITE,
			glass = glassTeal,
			cols = spec.cols,
			sill = sillCol,
		})
		sillStain(F, spec.u, spec.v - 0.7, spec.w, stainCol, if spec.v < 6.0 then 0.034 else 0.015)
	end
	Dress.box(F, "RoofEave", 0, TOP + 0.18, 0.16, b.W + 0.44, 0.32, 0.54, eaveDark)

	-- 노출된 동측(L, 53 자갈마당 방향)·서측(R)·후면(B) 창·설비·옥상
	for _, lv in { 5.28, 8.35 } do
		for _, sf in { L, R } do
			for _, u in { -2.4, 2.2 } do
				Dress.window(sf, u, lv, 1.4, 1.2, {
					frame = WHITE,
					glass = glassTeal,
					cols = 2,
					sill = sillCol,
				})
				sillStain(sf, u, lv - 0.62, 1.4, stainCol, 0.015)
			end
		end
		for _, u in { -2.6, 2.6 } do
			Dress.window(B, u, lv, 1.5, 1.2, {
				frame = WHITE,
				glass = glassTeal,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, lv - 0.62, 1.5, stainCol, 0.015)
		end
	end
	acUnit(L, -0.2, 4.05, 0.0, { scale = 0.92 })
	downpipe(L, b.D * 0.5 - 0.35, TOP, rgb(84, 88, 94), { wOff = 0.0 })
	gasMeterPipe(L, -3.6, 8.6, rgb(222, 186, 46), { wOff = 0.0, meterCount = 2 })
	wallUtils(
		L,
		{ wOff = 0.0, meterBox = { u = 0.2, v = 1.45 }, vents = { { u = 0.0, v = 7.45 } } }
	)
	downpipe(R, -b.D * 0.5 + 0.35, TOP, rgb(84, 88, 94), { wOff = 0.0 })
	Dress.parapet(b, TOP, 0.36, silverStone, rgb(36, 38, 42))
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.2,
			d = 7.6,
			su = 3.0,
			sd = 3.0,
			h = 2.2,
			look = silverStone,
			doorFace = "right",
		},
		waterTank = { u = 2.4, d = 8.0, radius = 0.64, h = 1.38 },
	})
end

-- ── 10) 강남5길 48: 사이 · 지코바치킨 (중회색 화강석 2층 + 화강석 박공·짙은 갈색 처마·다락창 2개 + 스쿠터) ──
Gangnam5Remaining["강남5길 48"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 6.85, 1.7
	local stone: Dress.Look = { color = rgb(148, 146, 144), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(118, 116, 114), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(44, 38, 38), material = METAL }
	local sillCol = rgb(134, 132, 130)
	local stainCol = rgb(106, 104, 102)
	local glassTeal = rgb(88, 116, 118)

	-- 2층 본체 + 중회색 화강석 박공 삼각형(실물 확인!) + 두꺼운 짙은 에스프레소 갈색 경사 처마
	Dress.mass(F, "Body", -h, h, 0, EAVE, 0, b.D, stone)
	Dress.gable(F, "GableF", EAVE, b.W, RISE, 0.22, stone)
	Dress.gable(B, "GableB", EAVE, b.W, RISE, 0.22, stone)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.34, roofDark, 1.1)
	-- 박공 좌·우 경사 두꺼운 갈색 처마 보강(정면에서 묵직한 삼각 테두리 강조)
	local slopeA = math.atan2(RISE, h)
	local slopeLen = math.sqrt(h * h + RISE * RISE) + 0.42
	for _, sideSign in { -1, 1 } do
		local barge = Dress.box(F, "GableBarge", 0, 0, 0, slopeLen, 0.26, 0.44, roofDark)
		barge.CFrame = F.cf
			* CFrame.new(V(sideSign * (h * 0.5 + 0.14), EAVE + RISE * 0.5 + 0.08, 0.16) * SPM)
			* CFrame.Angles(0, 0, -sideSign * slopeA)
	end
	-- 대칭 다락창 2개(박공 삼각 내부 안전 배치: ±2.15, 상단 7.49 < 경사지붕 7.68)
	for _, au in { -2.15, 2.15 } do
		Dress.window(F, au, EAVE + 0.34, 0.96, 0.46, {
			frame = WHITE,
			glass = rgb(78, 92, 98),
			cols = 2,
			sill = sillCol,
		})
	end

	-- 1층 좌 '사이' + 우 '지코바치킨' 분할 상가 + 적색 리브 어닝 2개
	shopGlass(F, -h + 0.35, -0.25, 0.1, 2.48, 2, INK, rgb(64, 72, 78), false)
	doorDetail(F, -1.65, {
		width = 1.15,
		height = 2.38,
		wOff = 0.12,
		frameCol = INK,
		walkable = false,
		double = false,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})
	ribbedAwning(F, -2.6, 2.68, 4.85, 0.48, 0.42, rgb(154, 26, 34), INK)
	local saiSign = Dress.sign(F, -2.6, 3.3, 0.05, 4.5, 0.88, nil, {
		{ text = "사  이", color = INK, sy = 0.68, thick = 0.032 },
	}, { lit = true })
	fitSignCanvas(saiSign, 4.5, 0.88, { { text = "사  이", color = INK, sy = 0.68 } })

	shopGlass(F, 0.25, h - 0.35, 0.1, 2.48, 2, rgb(176, 32, 38), rgb(118, 34, 38), false)
	doorDetail(F, 1.45, {
		width = 1.12,
		height = 2.38,
		wOff = 0.12,
		frameCol = rgb(176, 32, 38),
		walkable = false,
		double = false,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})
	ribbedAwning(F, 2.6, 2.6, 4.85, 0.48, 0.4, rgb(196, 34, 40), INK)
	signBox(F, 2.6, 3.3, 0.09, 4.85, 0.94, rgb(186, 30, 36), rgb(246, 242, 238), {
		{ text = "양념치킨전문점", color = INK, y = 0.2, sy = 0.18 },
		{ text = "지코바치킨", color = rgb(196, 34, 38), y = 0.64, sy = 0.62, thick = 0.03 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	local branchBar = Dress.sign(F, 2.6, 2.7, 0.14, 4.85, 0.15, rgb(196, 34, 40), {
		{ text = "강남점", color = WHITE, sy = 0.74, thick = 0.015 },
	}, { lit = false })
	branchBar.Size = V(4.85, 0.15, 0.04) * SPM
	branchBar.CFrame = F.cf * CFrame.new(V(2.6, 2.7, 0.14) * SPM)
	fitSignCanvas(branchBar, 4.85, 0.15, { { text = "강남점", color = WHITE, sy = 0.74 } }, 104)
	windowSticker(F, 3.78, 1.48, 0.18, 1.8, 0.48, rgb(186, 30, 36), {
		{ text = "지코바치킨", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { lit = false, canvasH = 104 })

	-- 우측 끝 무지 백색 세로 돌출 간판(사각 각도 판독 불가 -> 추측 금지, 무지 판) + 보도 배달 스쿠터
	rectBlade(F, h - 0.1, 5.4, 0.45, 2.5, rgb(238, 240, 242), {}, { lit = false })
	local scLook: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local scPieces: { BasePart } = {
		Dress.box(F, "ScDeck", 2.85, 0.42, 1.15, 1.38, 0.32, 0.44, scLook),
		Dress.box(F, "ScFront", 2.3, 0.76, 1.15, 0.26, 0.62, 0.4, scLook),
		Dress.box(F, "ScSeat", 2.92, 0.74, 1.15, 0.58, 0.14, 0.36, scLook),
	}
	for _, sx in { 2.26, 3.4 } do
		local sw = Dress.box(F, "ScWhl", sx, 0.21, 1.15, 0.11, 0.42, 0.42, scLook)
		sw.Shape = Enum.PartType.Cylinder
		sw.CFrame = F.cf * CFrame.new(V(sx, 0.21, 1.15) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
		table.insert(scPieces, sw)
	end
	safeWeld(F, scPieces, "ChickenScooter", scLook, false, true)
	Dress.box(F, "ScooterTailBox", 3.48, 0.94, 1.15, 0.44, 0.42, 0.42, {
		color = rgb(236, 200, 46),
	})
	flushPlate(F, -h + 0.35, 0.0, "48", 1.9)

	-- 2층 하부 짙은 화강석 띠 + 6칸 백색 프레임 리본창 + 측면·후면·설비
	Dress.box(F, "BandUnder2F", 0, 4.18, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(F, 0, 5.15, b.W - 0.8, 1.48, {
		frame = WHITE,
		glass = glassTeal,
		cols = 6,
		sill = sillCol,
	})
	sillStain(F, 0, 4.38, b.W - 0.8, stainCol, 0.034)
	for _, sf in { L, R } do
		for _, u in { -3.2, 2.6 } do
			Dress.window(sf, u, 5.05, 1.4, 1.2, {
				frame = WHITE,
				glass = glassTeal,
				cols = 2,
				sill = sillCol,
			})
			sillStain(sf, u, 4.42, 1.4, stainCol, 0.015)
		end
	end
	for _, u in { -2.4, 2.4 } do
		Dress.window(B, u, 5.05, 1.5, 1.2, {
			frame = WHITE,
			glass = glassTeal,
			cols = 2,
			sill = sillCol,
		})
	end
	local gateFace: Dress.Face = {
		cf = L.cf
			* CFrame.new(V(b.D * 0.5 - 1.1, 0, 0.72) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0),
		width = 1.44,
		parent = L.parent,
	}
	weldRail(gateFace, 0, 0.02, 1.44, 1.85, rgb(42, 44, 48), 0.0, "AlleyIronGate", false)
	acUnit(L, 0.2, 4.05, 0.0, { scale = 0.9 })
	downpipe(L, b.D * 0.5 - 0.35, EAVE, rgb(84, 86, 90), { wOff = 0.0 })
	downpipe(R, -b.D * 0.5 + 0.35, EAVE, rgb(84, 86, 90), { wOff = 0.0 })
	gasMeterPipe(L, -2.8, 6.2, rgb(222, 186, 46), { wOff = 0.0, meterCount = 2 })
end

-- ── 11) 강남5길 47: 무봉가 국밥과 보쌈 (중회색 화강석 3층 + 황토색 띠 간판 + 좌측 철제 대문 + 우측 돌출 간판) ──
Gangnam5Remaining["강남5길 47"] = function(model: Model)
	local doorU = -3.6
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.3
	local greyTile: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(116, 118, 122), family = "granite_panel" }
	local sillCol = rgb(134, 136, 140)
	local stainCol = rgb(106, 108, 112)
	local glassTeal = rgb(84, 126, 124)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	local rgU0, rgU1 = doorU + 1.35, h - 0.4
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyTile)
	finishGround(model, b, hasInt, doorU, greyTile, {
		{ u0 = -h + 0.4, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
		{ u0 = rgU0, u1 = rgU1, v0 = 0.1, v1 = 2.55 },
	})
	Dress.box(F, "PlinthL", -h + 0.2, 0.08, frontWOff + 0.015, 0.4, 0.16, 0.03, plinth)
	Dress.box(F, "PlinthR", h - 0.2, 0.08, frontWOff + 0.015, 0.4, 0.16, 0.03, plinth)
	shopGlass(F, -h + 0.4, doorU - 0.95, 0.1, 2.52, 1, INK, rgb(76, 84, 88), hasInt)
	shopGlass(F, rgU0, rgU1, 0.1, 2.52, 4, INK, rgb(76, 84, 88), hasInt)
	-- 좌측 매트블랙 단철 대문 프레임(walkable doorU=-3.6 통과 유지, 좌측 장식 창살은 문 폭 바깥)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.46,
		wOff = frontWOff,
		frameCol = rgb(34, 36, 40),
		handleCol = rgb(206, 184, 124),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(42, 68, 46),
	})
	weldRail(
		F,
		-5.18,
		0.12,
		1.12,
		2.34,
		rgb(34, 36, 40),
		frontWOff + 0.06,
		"WroughtIronGateL",
		false
	)

	-- 1층 좌측 다크 '국밥·보쌈' 간판 + 우측 황토색 '무봉가 국밥과 보쌈' 입체 간판(로고·전화번호 제외) + 우측 돌출 간판
	signBox(F, -4.32, 3.18, frontWOff + 0.08, 3.1, 0.96, rgb(32, 24, 20), rgb(42, 32, 28), {
		{ text = "국밥 · 보쌈", color = rgb(246, 214, 128), sy = 0.58, thick = 0.025 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	signBox(F, 1.55, 3.18, frontWOff + 0.08, 8.35, 0.96, rgb(142, 98, 36), rgb(224, 170, 54), {
		{ text = "무봉가 국밥과 보쌈", color = rgb(56, 28, 20), sy = 0.68, thick = 0.03 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	rectBlade(F, h - 0.15, 6.25, 0.65, 2.95, rgb(222, 168, 56), {
		{ text = "무\n봉\n가\n국\n밥", color = rgb(56, 28, 20), sy = 0.84, thick = 0.025 },
	}, { frameCol = rgb(138, 96, 36), lit = true, canvasH = 260 })
	wallUtils(F, {
		wOff = 0.0,
		lamps = {
			{ u = -1.6, v = 3.84 },
			{ u = 0.6, v = 3.84 },
			{ u = 2.8, v = 3.84 },
			{ u = 4.8, v = 3.84 },
		},
	})
	-- 1층 유리 프로모션 포스터(4칸 멀리언 비껴 2·4번 유리칸 정중앙 배치) + 기둥 정중앙 번호판 47
	local rgPane = (rgU1 - rgU0) / 4
	local rgStW = math.max(1.2, rgPane - 0.26)
	windowSticker(F, rgU0 + rgPane * 1.5, 1.42, 0.18, rgStW, 1.24, rgb(124, 34, 32), {
		{
			text = "진한 사골\n국밥 전문",
			color = rgb(248, 224, 152),
			sy = 0.7,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 112 })
	windowSticker(F, rgU0 + rgPane * 3.5, 1.42, 0.18, rgStW, 1.24, rgb(42, 32, 28), {
		{ text = "한방 수육\n보쌈", color = rgb(246, 214, 128), sy = 0.7, thick = 0.02 },
	}, { lit = false, canvasH = 112 })
	flushPlate(F, doorU + 1.15, frontWOff, "47", 1.9)

	-- 2층 하부 짙은 화강석 띠 + 2~3층 6칸 백색 프레임 청록 리본창 + 측면·후면·설비·옥상
	Dress.box(F, "BandUnder2F", 0, 4.3, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(F, 0, 5.3, b.W - 0.9, 1.48, {
		frame = WHITE,
		glass = glassTeal,
		cols = 6,
		sill = sillCol,
	})
	sillStain(F, 0, 4.52, b.W - 0.9, stainCol, 0.034)
	Dress.window(F, 0, 8.4, b.W - 0.9, 1.48, {
		frame = WHITE,
		glass = glassTeal,
		cols = 6,
		sill = sillCol,
	})
	sillStain(F, 0, 7.62, b.W - 0.9, stainCol, 0.015)
	for _, lv in { 5.3, 8.4 } do
		for _, sf in { L, R } do
			for _, u in { -3.6, 0.0, 3.6 } do
				Dress.window(sf, u, lv, 1.4, 1.2, {
					frame = WHITE,
					glass = glassTeal,
					cols = 2,
					sill = sillCol,
				})
				sillStain(sf, u, lv - 0.62, 1.4, stainCol, 0.015)
			end
		end
		for _, u in { -3.2, 0.0, 3.2 } do
			Dress.window(B, u, lv, 1.5, 1.2, {
				frame = WHITE,
				glass = glassTeal,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, lv - 0.62, 1.5, stainCol, 0.015)
		end
	end
	downpipe(F, -h + 0.14, 3.4, rgb(124, 128, 134), { wOff = frontWOff })
	downpipe(F, -h + 0.14, TOP, rgb(124, 128, 134), { wOff = 0.035, vBot = 3.55 })
	downpipe(L, b.D * 0.5 - 0.45, 3.4, rgb(124, 128, 134), { wOff = sideWOff })
	downpipe(L, b.D * 0.5 - 0.45, TOP, rgb(124, 128, 134), { wOff = 0.0, vBot = 3.55 })
	acUnit(L, 2.2, 4.08, 0.0, { scale = 0.92 })
	gasMeterPipe(L, -2.0, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	wallUtils(R, { wOff = 0.0, vents = { { u = -1.8, v = 4.25 }, { u = 1.8, v = 7.45 } } })
	Dress.parapet(b, TOP, 0.38, greyTile, rgb(78, 82, 86))
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.4,
			d = 9.8,
			su = 3.2,
			sd = 3.4,
			h = 2.25,
			look = greyTile,
			doorFace = "right",
		},
		waterTank = { u = 2.6, d = 10.6, radius = 0.66, h = 1.45 },
	})
end

-- ── 12) 강남5길 46: 크린토피아 · 엘리트부동산 · 엘리트 공인중개사 (경사 맨사드 지붕 + 동측 유리 캐노피 doorAt=3.4) ──
Gangnam5Remaining["강남5길 46"] = function(model: Model)
	local doorU = 3.4
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.0
	local taupeStone: Dress.Look = { color = rgb(146, 138, 134), family = "granite_panel" }
	local redGranite: Dress.Look = { color = rgb(106, 70, 62), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(116, 108, 104), family = "granite_panel" }
	local roofSlate: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local blueSign = rgb(24, 62, 146)
	local sillCol = rgb(136, 128, 124)
	local stainCol = rgb(108, 100, 96)
	local glassTeal = rgb(88, 128, 130)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, taupeStone)
	-- 경사 짙은 숯회색 맨사드 지붕(4면 28° 안쪽 경사 + 상부 평지붕 + 수직 이음 리브)
	local manH, manIn = 1.15, 0.62
	local manTilt = math.atan2(manIn, manH)
	local manLen = math.sqrt(manH * manH + manIn * manIn)
	for _, mf in { F, L, R, B } do
		local slope =
			Dress.box(mf, "MansardSlope", 0, 0, 0, mf.width + 0.18, manLen, 0.14, roofSlate, true)
		slope.CFrame = mf.cf
			* CFrame.new(V(0, TOP + manH * 0.5, -manIn * 0.5) * SPM)
			* CFrame.Angles(-manTilt, 0, 0)
	end
	Dress.box(
		F,
		"MansardTopDeck",
		0,
		TOP + manH - 0.04,
		-b.D * 0.5,
		b.W - manIn * 1.8,
		0.12,
		b.D - manIn * 1.8,
		roofSlate,
		true
	)

	finishGround(model, b, hasInt, doorU, redGranite, {
		{ u0 = -5.4, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.4, v0 = 0.1, v1 = 2.55 },
	})
	-- F(동면, 옆길, 폭 13.6m): 좌 청색 '엘리트부동산' + 우 백색 '엘리트 공인중개사' + doorU=3.4 유리 캐노피
	shopGlass(F, -5.4, doorU - 0.95, 0.1, 2.52, 3, blueSign, rgb(76, 108, 152), hasInt)
	shopGlass(F, doorU + 0.95, h - 0.4, 0.1, 2.52, 2, rgb(64, 48, 44), rgb(78, 92, 98), hasInt)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.48,
		wOff = frontWOff,
		frameCol = rgb(52, 42, 38),
		handleCol = rgb(212, 216, 220),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})
	-- doorU=3.4 상부 캔틸레버 다크 스틸·유리 로비 캐노피(사진 확인, CanCollide=false)
	local canLook: Dress.Look = { color = rgb(40, 44, 48), material = METAL }
	local canPieces: { BasePart } = {
		Dress.box(F, "CnWall", doorU, 2.7, frontWOff + 0.03, 2.52, 0.08, 0.06, canLook),
		Dress.box(F, "CnFront", doorU, 2.66, frontWOff + 0.86, 2.52, 0.08, 0.06, canLook),
		Dress.box(F, "CnSideL", doorU - 1.24, 2.68, frontWOff + 0.44, 0.06, 0.08, 0.86, canLook),
		Dress.box(F, "CnSideR", doorU + 1.24, 2.68, frontWOff + 0.44, 0.06, 0.08, 0.86, canLook),
	}
	for _, rodU in { doorU - 0.92, doorU + 0.92 } do
		local rod = Dress.box(F, "CnRod", rodU, 2.94, frontWOff + 0.44, 0.03, 0.03, 0.94, canLook)
		rod.CFrame = F.cf
			* CFrame.new(V(rodU, 2.94, frontWOff + 0.44) * SPM)
			* CFrame.Angles(-0.52, 0, 0)
		table.insert(canPieces, rod)
	end
	safeWeld(F, canPieces, "LobbyCanopyFrame", canLook, false, true)
	local canGlass =
		Dress.box(F, "LobbyCanopyGlass", doorU, 2.68, frontWOff + 0.44, 2.42, 0.025, 0.8, {
			color = rgb(62, 82, 94),
		})
	canGlass.Transparency = 0.36
	canGlass.CastShadow = false

	-- F 간판(등록번호·개인 실명·전화번호 전부 제외) + 매물 시트 + 실외기 2대·노랑 통 2개(doorU=3.4 ±1.35m 바깥)
	signBox(F, -4.05, 3.22, frontWOff + 0.08, 5.25, 1.05, rgb(18, 46, 112), blueSign, {
		{ text = "엘리트부동산", color = WHITE, y = 0.36, sy = 0.56, thick = 0.03 },
		{ text = "공인중개사 사무소", color = rgb(246, 214, 72), y = 0.8, sy = 0.24 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	signBox(F, 2.55, 3.22, frontWOff + 0.08, 7.6, 1.05, rgb(174, 172, 170), rgb(240, 238, 236), {
		{ text = "아파트 · 상가 · 토지", color = INK, y = 0.2, sy = 0.2 },
		{
			text = "엘리트 공인중개사 사무소",
			color = rgb(192, 34, 42),
			y = 0.62,
			sy = 0.56,
			thick = 0.028,
		},
	}, { depth = 0.18, trim = 0.045, lit = true })
	windowSticker(F, -4.09, 1.48, 0.18, 2.36, 1.28, rgb(28, 74, 158), {
		{ text = "아파트 · 상가\n토지 · 원룸", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { lit = false, canvasH = 112 })
	windowSticker(F, -2.42, 1.48, 0.18, 0.44, 1.28, rgb(196, 36, 42), {
		{ text = "신\n속\n중\n개", color = WHITE, sy = 0.82, thick = 0.02 },
	}, { lit = false, canvasH = 128 })
	windowSticker(F, -1.16, 1.48, 0.18, 1.78, 1.28, rgb(76, 148, 206), {
		{
			text = "아파트 · 상가 · 토지",
			color = WHITE,
			y = 0.24,
			sy = 0.22,
			thick = 0.018,
		},
		{ text = "성실 책임 중개", color = rgb(238, 246, 252), y = 0.72, sy = 0.24 },
	}, { lit = false, canvasH = 112 })
	acUnit(F, -2.35, 0.348, frontWOff, { ground = true, scale = 0.92, hoseSide = -1 })
	acUnit(F, 0.62, 0.348, frontWOff, { ground = true, scale = 0.92, hoseSide = -1 })
	streetProps(F, {
		crates = {
			{ u = -0.65, w = 0.48, col = rgb(232, 192, 46), stack = 2 },
		},
	})
	wallUtils(F, { wOff = frontWOff, cctv = { u = 2.05, v = 2.66, yaw = 14 } })

	Dress.box(F, "BandUnder2FF", 0, 4.44, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(
		F,
		-2.2,
		5.4,
		3.2,
		1.42,
		{ frame = WHITE, glass = glassTeal, cols = 3, sill = sillCol }
	)
	sillStain(F, -2.2, 4.66, 3.2, stainCol, 0.034)
	Dress.window(
		F,
		2.6,
		5.4,
		3.2,
		1.42,
		{ frame = WHITE, glass = glassTeal, cols = 3, sill = sillCol }
	)
	sillStain(F, 2.6, 4.66, 3.2, stainCol, 0.034)
	Dress.window(
		F,
		0,
		8.3,
		6.2,
		1.42,
		{ frame = WHITE, glass = glassTeal, cols = 4, sill = sillCol }
	)
	sillStain(F, 0, 7.56, 6.2, stainCol, 0.015)

	-- L(남면, 강남5길, 폭 10.1m): 좌 '크린토피아' + 청록 하단 바 + 우 '엘리트부동산' + 번호판 46
	shopGlass(L, -4.65, 0.55, 0.1, 2.52, 3, rgb(44, 108, 168), rgb(92, 114, 128), false, 0.15)
	shopGlass(L, 0.85, 4.65, 0.1, 2.52, 2, blueSign, rgb(64, 98, 148), false, 0.15)
	signBox(L, -2.05, 3.24, sideWOff + 0.08, 5.2, 1.02, rgb(124, 168, 204), rgb(186, 216, 236), {
		{ text = "크린토피아", color = rgb(24, 62, 128), sy = 0.64, thick = 0.03 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	local cleanBar = Dress.sign(L, -2.05, 2.6, sideWOff + 0.18, 5.2, 0.15, rgb(38, 162, 214), {
		{ text = "Cleaning 세탁편의점", color = WHITE, sy = 0.72, thick = 0.018 },
	}, { lit = false })
	cleanBar.Size = V(5.2, 0.15, 0.04) * SPM
	cleanBar.CFrame = L.cf * CFrame.new(V(-2.05, 2.6, sideWOff + 0.18) * SPM)
	fitSignCanvas(
		cleanBar,
		5.2,
		0.15,
		{ { text = "Cleaning 세탁편의점", color = WHITE, sy = 0.72 } },
		104
	)
	windowSticker(L, -3.78, 1.32, 0.23, 1.48, 1.48, WHITE, {
		{
			text = "세탁편의점\n운동화·이불",
			color = rgb(24, 68, 138),
			sy = 0.68,
			thick = 0.018,
		},
	}, { lit = false, canvasH = 104, solidGlass = true })

	signBox(L, 2.75, 3.24, sideWOff + 0.08, 4.15, 1.02, rgb(18, 46, 112), blueSign, {
		{ text = "엘리트부동산", color = WHITE, y = 0.36, sy = 0.56, thick = 0.03 },
		{ text = "공인중개사 사무소", color = rgb(246, 214, 72), y = 0.8, sy = 0.24 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	windowSticker(L, 1.8, 1.32, 0.23, 1.66, 1.48, rgb(28, 74, 158), {
		{
			text = "아파트 · 토지\n매매 · 임대",
			color = WHITE,
			sy = 0.68,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 104, solidGlass = true })
	windowSticker(L, 3.7, 1.32, 0.23, 1.66, 1.48, rgb(28, 74, 158), {
		{
			text = "원룸 · 상가\n책임 중개",
			color = WHITE,
			sy = 0.68,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 104, solidGlass = true })
	flushPlate(L, 4.75, sideWOff, "46", 1.9)

	Dress.box(L, "BandUnder2FL", 0, 4.4, 0.015, b.D - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(
		L,
		-2.1,
		5.35,
		3.6,
		1.4,
		{ frame = WHITE, glass = glassTeal, cols = 3, sill = sillCol }
	)
	sillStain(L, -2.1, 4.62, 3.6, stainCol, 0.034)
	Dress.window(
		L,
		2.4,
		5.35,
		2.6,
		1.4,
		{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
	)
	sillStain(L, 2.4, 4.62, 2.6, stainCol, 0.034)
	Dress.window(
		L,
		-2.3,
		8.25,
		2.2,
		1.35,
		{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
	)
	sillStain(L, -2.3, 7.55, 2.2, stainCol, 0.015)
	Dress.window(
		L,
		2.1,
		8.25,
		3.2,
		1.35,
		{ frame = WHITE, glass = glassTeal, cols = 3, sill = sillCol }
	)
	sillStain(L, 2.1, 7.55, 3.2, stainCol, 0.015)

	-- R·B 창·우수관·가스·옥상
	for _, lv in { 5.3, 8.25 } do
		for _, u in { -2.4, 2.4 } do
			Dress.window(
				R,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
			)
			sillStain(R, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
		for _, u in { -3.2, 0.0, 3.2 } do
			Dress.window(
				B,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
			)
			sillStain(B, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
	end
	downpipe(L, -b.D * 0.5 + 0.2, 3.4, rgb(84, 82, 82), { wOff = sideWOff })
	downpipe(L, -b.D * 0.5 + 0.2, TOP, rgb(84, 82, 82), { wOff = 0.035, vBot = 3.55 })
	downpipe(R, b.D * 0.5 - 0.35, 3.4, rgb(84, 82, 82), { wOff = sideWOff })
	downpipe(R, b.D * 0.5 - 0.35, TOP, rgb(84, 82, 82), { wOff = 0.0, vBot = 3.55 })
	gasMeterPipe(R, -1.6, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	wallUtils(B, { wOff = 0.0, vents = { { u = -1.6, v = 4.25 }, { u = 1.6, v = 7.45 } } })
	rooftopGear(b, TOP + manH, {
		waterTank = { u = -2.4, d = 6.2, radius = 0.64, h = 1.38 },
		vents = { { u = 2.0, d = 5.4, h = 0.62 } },
	})
end

-- ── 13) 강남5길 45: 영일만횟집 · 세무사 김선웅 사무소 (코너 3층 + 야외 파란 수족관·어닝 + NE 세로 세무사 돌출간판 + 3.5층 아치 계단탑) ──
Gangnam5Remaining["강남5길 45"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local greyStone: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local redGranite: Dress.Look = { color = rgb(112, 76, 68), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(116, 118, 122), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }
	local royalBlue = rgb(34, 76, 154)
	local aquaTankBlue: Dress.Look = { color = rgb(32, 92, 178), material = METAL }
	local sillCol = rgb(134, 136, 140)
	local stainCol = rgb(106, 108, 112)
	local glassTeal = rgb(86, 128, 132)

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, redGranite)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyStone)

	-- R(북면, 강남5길, 폭 11.0m): 우측 3.5층 아치 청색 계단탑 + 좌측 영일만횟집·세무사 + 야외 파란 수족관·어닝 + NE 세로 간판
	weldedCurtain(R, "ArchStair", 3.9, 6.2, 0.08, 2.6, 7.4, 3, 5, frameW, rgb(84, 146, 196))
	Dress.box(R, "StairArchLintel", 3.9, 10.65, -0.67, 2.6, 1.5, 1.36, greyStone, true)
	local stairCrown =
		Dress.box(R, "StairArchCap", 3.9, 11.4, -0.65, 1.4, 2.6, 2.6, greyStone, true)
	stairCrown.Shape = Enum.PartType.Cylinder
	stairCrown.CFrame = R.cf
		* CFrame.new(V(3.9, 11.4, -0.65) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	doorDetail(R, 3.9, {
		width = 1.65,
		height = 2.38,
		wOff = 0.1,
		frameCol = rgb(54, 58, 64),
		walkable = false,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})

	-- R 1층 횟집 유리창(멀리언 비껴 3칸 구성 + 좌우 화강석 기둥 세로 띠 + 바닥 실외기 2대)
	shopGlass(R, -3.65, 1.85, 0.1, 2.55, 3, rgb(52, 88, 128), rgb(74, 132, 182), false)
	windowSticker(R, -2.73, 1.48, 0.18, 1.62, 1.24, rgb(42, 108, 174), {
		{ text = "물회 · 횟밥\n활어회 전문", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	windowSticker(R, 0.93, 1.48, 0.18, 1.62, 1.24, rgb(42, 108, 174), {
		{
			text = "영일만횟집\n자연산 활어",
			color = rgb(246, 224, 142),
			sy = 0.72,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 104 })
	local pillarL = Dress.sign(R, -3.92, 1.4, 0.05, 0.42, 1.85, rgb(184, 42, 48), {
		{ text = "활\n어\n회\n전\n문", color = WHITE, sy = 0.84, thick = 0.018 },
	}, { lit = false })
	fitSignCanvas(
		pillarL,
		0.42,
		1.85,
		{ { text = "활\n어\n회\n전\n문", color = WHITE, sy = 0.84 } },
		160
	)
	local pillarR = Dress.sign(R, 2.14, 1.4, 0.05, 0.42, 1.85, royalBlue, {
		{ text = "세\n무\n상\n담", color = WHITE, sy = 0.84, thick = 0.018 },
	}, { lit = false })
	fitSignCanvas(
		pillarR,
		0.42,
		1.85,
		{ { text = "세\n무\n상\n담", color = WHITE, sy = 0.84 } },
		140
	)
	acUnit(R, -2.25, 0.348, 0.04, { ground = true, scale = 0.92, hoseSide = 1 })
	acUnit(R, 0.45, 0.348, 0.04, { ground = true, scale = 0.92, hoseSide = -1 })

	-- R NE 코너 계단식 야외 파란 활어 수족관 + 파란 어닝(pillarL [-4.13,-3.71] 비껴 배치, CanCollide=false)
	local tankPieces: { BasePart } = {
		Dress.box(R, "AqBase1", -4.85, 0.42, 0.56, 1.3, 0.84, 0.86, aquaTankBlue),
		Dress.box(R, "AqBase2", -4.85, 1.24, 0.4, 1.3, 0.22, 0.58, aquaTankBlue),
	}
	safeWeld(R, tankPieces, "AquariumStandR", aquaTankBlue, false, true)
	local water1 = Dress.box(R, "AqWater1", -4.85, 0.98, 0.56, 1.2, 0.38, 0.76, {
		color = rgb(72, 168, 214),
	})
	water1.Transparency = 0.32
	water1.CastShadow = false
	local water2 = Dress.box(R, "AqWater2", -4.85, 1.56, 0.4, 1.2, 0.42, 0.5, {
		color = rgb(72, 168, 214),
	})
	water2.Transparency = 0.32
	water2.CastShadow = false
	ribbedAwning(R, -4.85, 2.52, 1.36, 0.85, 0.38, rgb(32, 92, 178), rgb(44, 48, 54))

	-- R 1층 '영일만횟집 (원계)' + 2층 4칸 백색 창문 + 2~3층 스팬드럴 '세무사 김선웅 사무소' + 우측 서브판 + 3층 분리 2창 + NE 돌출간판
	signBox(R, -1.45, 3.35, 0.09, 7.5, 1.18, rgb(146, 158, 172), rgb(186, 202, 218), {
		{
			text = "물회 · 횟밥 · 활어회 전문점",
			color = rgb(44, 72, 118),
			y = 0.2,
			sy = 0.2,
		},
		{
			text = '<font color="#2A7A4E">영일만</font><font color="#B83640">횟집</font> <font color="#465872">(원계)</font>',
			color = INK,
			y = 0.66,
			sy = 0.62,
			thick = 0.028,
		},
	}, { depth = 0.18, trim = 0.045, lit = true })
	Dress.box(R, "BandUnder2FR", -1.45, 4.18, 0.015, 7.2, 0.28, 0.03, bandUnder)
	Dress.window(
		R,
		-1.45,
		4.85,
		6.8,
		1.18,
		{ frame = WHITE, glass = glassTeal, cols = 4, sill = sillCol }
	)
	sillStain(R, -1.45, 4.22, 6.8, stainCol, 0.034)
	signBox(R, -2.25, 6.25, 0.09, 5.4, 1.1, rgb(24, 56, 122), royalBlue, {
		{ text = "세무사 김선웅 사무소", color = WHITE, sy = 0.6, thick = 0.025 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	signBox(R, 1.4, 6.25, 0.09, 1.72, 1.1, rgb(174, 178, 184), WHITE, {
		{
			text = "세무상담\n신고대리\n이의신청",
			color = rgb(28, 56, 118),
			sy = 0.78,
			thick = 0.02,
		},
	}, { depth = 0.18, trim = 0.04, lit = true, canvasH = 140 })
	rectBlade(R, -5.35, 7.45, 0.58, 4.6, royalBlue, {
		{ text = "세\n무\n사\n김\n선\n웅", color = WHITE, sy = 0.86, thick = 0.025 },
	}, { frameCol = rgb(24, 56, 122), lit = true, canvasH = 300 })
	flushPlate(R, 2.48, 0.0, "45", 1.9)
	for _, w3u in { -3.1, 0.3 } do
		Dress.window(
			R,
			w3u,
			8.55,
			2.4,
			1.44,
			{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
		)
		sillStain(R, w3u, 7.8, 2.4, stainCol, 0.015)
	end

	-- F(동면, 옆길, 폭 11.7m): 넓은 '영일만횟집' 간판 + 구즈넥 조명 2개 + 2층 '세무사' 창 시트 + 수족관·실외기 2대
	shopGlass(F, -h + 0.5, h - 1.4, 0.1, 2.55, 4, rgb(52, 88, 128), rgb(74, 132, 182), false)
	local fPane45 = (b.W - 1.9) / 4
	local fU045 = -h + 0.5
	windowSticker(F, fU045 + fPane45 * 1.5, 1.48, 0.18, fPane45 - 0.26, 1.24, rgb(42, 108, 174), {
		{ text = "물회 · 횟밥\n활어회 전문점", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, fU045 + fPane45 * 2.5, 1.48, 0.18, fPane45 - 0.26, 1.24, rgb(42, 108, 174), {
		{ text = "영일만횟집\n(원계)", color = rgb(246, 224, 142), sy = 0.72, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	signBox(F, -0.3, 3.35, 0.09, b.W - 1.2, 1.18, rgb(146, 158, 172), rgb(186, 202, 218), {
		{
			text = "물회 · 횟밥 · 활어회 전문점",
			color = rgb(44, 72, 118),
			y = 0.2,
			sy = 0.2,
		},
		{
			text = '<font color="#2A7A4E">영일만</font><font color="#B83640">횟집</font> <font color="#465872">(원계)</font>',
			color = INK,
			y = 0.66,
			sy = 0.62,
			thick = 0.028,
		},
	}, { depth = 0.18, trim = 0.045, lit = true })
	wallUtils(F, {
		wOff = 0.0,
		lamps = {
			{ u = -3.2, v = 4.12 },
			{ u = 2.6, v = 4.12 },
		},
	})
	-- F NE 코너 연결 수족관 + 바닥 실외기 2대
	Dress.box(F, "AqBaseF", h - 0.85, 0.45, 0.5, 1.2, 0.9, 0.72, aquaTankBlue)
	local waterF = Dress.box(F, "AqWaterF", h - 0.85, 1.12, 0.5, 1.12, 0.44, 0.64, {
		color = rgb(72, 168, 214),
	})
	waterF.Transparency = 0.32
	waterF.CastShadow = false
	acUnit(F, 1.4, 0.348, 0.04, { ground = true, scale = 0.92, hoseSide = -1 })
	acUnit(F, 3.15, 0.348, 0.04, { ground = true, scale = 0.92, hoseSide = -1 })

	Dress.box(F, "BandUnder2FF", 0, 4.44, 0.015, b.W - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(
		F,
		0,
		5.4,
		b.W - 1.4,
		1.48,
		{ frame = WHITE, glass = glassTeal, cols = 5, sill = sillCol }
	)
	sillStain(F, 0, 4.63, b.W - 1.4, stainCol, 0.034)
	local f2Pane45 = (b.W - 1.4) / 5
	windowSticker(F, -f2Pane45, 5.4, 0.14, f2Pane45 - 0.22, 1.24, royalBlue, {
		{ text = "세무사", color = WHITE, sy = 0.62, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	Dress.window(
		F,
		0,
		8.45,
		b.W - 1.4,
		1.48,
		{ frame = WHITE, glass = glassTeal, cols = 5, sill = sillCol }
	)
	sillStain(F, 0, 7.68, b.W - 1.4, stainCol, 0.015)

	-- L·B 창·우수관·가스·옥상
	for _, lv in { 5.4, 8.45 } do
		for _, u in { -2.8, 2.8 } do
			Dress.window(
				L,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
			)
			sillStain(L, u, lv - 0.62, 1.4, stainCol, 0.015)
			Dress.window(
				B,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
			)
			sillStain(B, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
	end
	downpipe(L, b.D * 0.5 - 0.35, TOP, rgb(88, 92, 98), { wOff = 0.0 })
	gasMeterPipe(L, -0.4, 8.6, rgb(222, 186, 46), { wOff = 0.0, meterCount = 2 })
	downpipe(B, -h + 0.35, TOP, rgb(88, 92, 98), { wOff = 0.0 })
	Dress.parapet(b, TOP, 0.38, greyStone, rgb(76, 80, 86))
	rooftopGear(b, TOP, {
		waterTank = { u = -2.4, d = 7.4, radius = 0.66, h = 1.45 },
		vents = { { u = 1.2, d = 6.2, h = 0.65 } },
	})
end

-- ── 14) 강남5길 40: GS25 안동법원점 · 그린 부동산 (PAIRS 검증! 중회색 화강석 + 2층 창 내부 비닐 + SW 세로 돌출간판) ──
Gangnam5Remaining["강남5길 40"] = function(model: Model)
	local doorU = 2.8
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.3
	local lightStone: Dress.Look = { color = rgb(146, 142, 138), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(116, 112, 108), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }
	local cyanBlue = rgb(36, 154, 214)
	local royalBlue = rgb(24, 78, 172)
	local yellowVinyl = rgb(242, 222, 58)
	local sillCol = rgb(134, 130, 126)
	local stainCol = rgb(106, 102, 98)
	local glassTeal = rgb(88, 130, 134)
	local sideWOff = if hasInt then 0.12 else 0.0
	local frontWOff = if hasInt then 0.14 else 0.0

	-- SW 라운드 코너 석재 드럼(Body·Wall1F·Side1F·Parapet 모서리를 swR=0.48 만큼 노치하여 0..TOP 전 높이 노출!)
	local swR = 0.48
	local swCx, swCz = h - swR, -swR
	Dress.mass(F, "Body", -h, h - swR, 3.4, TOP, 0, b.D, lightStone)
	Dress.mass(F, "BodyBack", h - swR, h, 3.4, TOP, swR, b.D, lightStone)
	local swCorner = Dress.box(
		F,
		"RoundedCornerSW",
		swCx,
		TOP * 0.5,
		swCz,
		TOP,
		swR * 2,
		swR * 2,
		lightStone,
		true
	)
	swCorner.Shape = Enum.PartType.Cylinder
	swCorner.CFrame = F.cf
		* CFrame.new(V(swCx, TOP * 0.5, swCz) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local bandArcR = swR + frontWOff + 0.08
	local bandLook: Dress.Look = { color = WHITE, material = METAL }
	local cyanArcLook: Dress.Look = { color = cyanBlue, material = METAL }
	local swBandPieces: { BasePart } = {}
	local swCyanPieces: { BasePart } = {}
	local segAngle = math.pi / 6
	local bandChord = 2 * bandArcR * math.sin(segAngle * 0.5)
	local cyanArcR = swR + frontWOff + 0.15
	local cyanChord = 2 * cyanArcR * math.sin(segAngle * 0.5)
	for seg = 1, 3 do
		local th = (seg - 0.5) * segAngle
		local bp = Dress.box(F, "SwBandSeg", 0, 0, 0, bandChord, 0.94, 0.18, bandLook)
		bp.CFrame = F.cf
			* CFrame.new(
				V(swCx + bandArcR * math.cos(th), 3.28, swCz + bandArcR * math.sin(th)) * SPM
			)
			* CFrame.Angles(0, math.pi * 0.5 - th, 0)
		table.insert(swBandPieces, bp)
		local cp = Dress.box(F, "SwCyanSeg", 0, 0, 0, cyanChord, 0.07, 0.18, cyanArcLook)
		cp.CFrame = F.cf
			* CFrame.new(
				V(swCx + cyanArcR * math.cos(th), 2.72, swCz + cyanArcR * math.sin(th)) * SPM
			)
			* CFrame.Angles(0, math.pi * 0.5 - th, 0)
		table.insert(swCyanPieces, cp)
	end
	safeWeld(F, swBandPieces, "CurvedGsBandSW", bandLook, false, true)
	safeWeld(F, swCyanPieces, "CurvedGsCyanRing", cyanArcLook, false, true)

	-- 1층 마감(SW 코너 h-swR..h / -b.D/2..-b.D/2+swR 노치하여 RoundedCornerSW 가 1층에서도 깔끔히 노출!)
	if hasInt then
		prepareInterior(model, b, doorU, lightStone)
		local fe = b.folder:FindFirstChild("FillerE")
		if fe and fe:IsA("BasePart") then
			local relFe = F.cf:ToObjectSpace(fe.CFrame)
			local feHalfX = fe.Size.X * 0.5 / SPM
			local feU0 = relFe.Position.X / SPM - feHalfX
			fe:Destroy()
			if feU0 < h - swR - 0.04 then
				Dress.mass(F, "FillerE", feU0, h - swR, 0, 3.4, 0, b.D, lightStone)
			end
			Dress.mass(F, "FillerEBack", math.max(feU0, h - swR), h, 0, 3.4, swR, b.D, lightStone)
		end
		Dress.wall(F, "Wall1F", -h, h - swR, 0, 3.4, 0.14, lightStone, {
			{ u0 = -6.2, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
			{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.55 },
			{ u0 = doorU + 0.95, u1 = 5.1, v0 = 0.1, v1 = 2.55 },
		})
		Dress.wall(L, "Side1F", -L.width / 2, L.width / 2, 0, 3.4, 0.12, lightStone)
		Dress.wall(R, "Side1F", -R.width / 2 + swR, R.width / 2, 0, 3.4, 0.12, lightStone)
		Dress.wall(B, "Side1F", -B.width / 2, B.width / 2, 0, 3.4, 0.12, lightStone)
	else
		Dress.mass(F, "GroundCore", -h, h - swR, 0, 3.4, 0, b.D, lightStone)
		Dress.mass(F, "GroundCoreBack", h - swR, h, 0, 3.4, swR, b.D, lightStone)
	end
	Dress.box(F, "PlinthL", -h + 0.3, 0.08, frontWOff + 0.015, 0.6, 0.16, 0.03, plinth)
	local plR1 = h - swR
	Dress.box(
		F,
		"PlinthR",
		(5.1 + plR1) * 0.5,
		0.08,
		frontWOff + 0.015,
		plR1 - 5.1,
		0.16,
		0.03,
		plinth
	)

	-- F(서면, 옆길, doorU=2.8 walkable GS25 출입구): 은색 체크무늬 경사 문턱 + 짙은 초콜릿 리브 어닝(0.85m) + GS25 간판
	shopGlass(F, -6.2, doorU - 0.95, 0.1, 2.52, 3, rgb(168, 174, 180), rgb(84, 96, 104), hasInt)
	shopGlass(F, doorU + 0.95, 5.1, 0.1, 2.52, 1, rgb(168, 174, 180), rgb(84, 96, 104), hasInt)
	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.46,
		wOff = frontWOff,
		frameCol = rgb(168, 174, 180),
		handleCol = rgb(214, 218, 222),
		walkable = true,
		double = true,
		stepH = 0.12,
		stepCol = rgb(176, 180, 186),
		matCol = rgb(44, 48, 52),
	})
	ribbedAwning(F, 2.7, 2.74, 5.4, 0.85, 0.44, rgb(56, 44, 38), INK)
	wallUtils(F, { wOff = frontWOff, cctv = { u = 1.35, v = 2.58, yaw = 16 } })

	-- GS25 간판(상표 스우시 제외, 글자 68% 높이, SW 코너 접선 h-0.48 에 정렬) + 좌측 청록 '안동법원점' 바
	local gsFRight = h - swR - 0.075
	local gsFMid = (-0.7 + gsFRight) * 0.5
	local gsFW = gsFRight + 0.7
	signBox(F, gsFMid, 3.28, frontWOff + 0.08, gsFW, 0.94, rgb(196, 200, 206), WHITE, {
		{ text = "Lifestyle Platform", color = cyanBlue, x = 0.2, y = 0.24, sx = 0.34, sy = 0.2 },
		{
			text = '<font color="#144A9A">GS</font><font color="#229AD6">25</font>',
			color = royalBlue,
			x = 0.62,
			y = 0.56,
			sx = 0.54,
			sy = 0.68,
			thick = 0.032,
		},
	}, { depth = 0.18, trim = 0.045, lit = true })
	Dress.box(F, "GsCyanStripF", gsFMid, 2.72, frontWOff + 0.15, gsFW + 0.05, 0.07, 0.18, {
		color = cyanBlue,
		material = METAL,
	})
	signBox(F, -3.4, 3.28, frontWOff + 0.08, 5.2, 0.56, rgb(24, 118, 172), cyanBlue, {
		{ text = "안동법원점", color = WHITE, sy = 0.58, thick = 0.022 },
	}, { depth = 0.18, trim = 0.04, lit = true })

	-- F 보도 실물 소품(doorU=2.8 ±1.35m = [1.45, 4.15] 완전히 바깥 + CanCollide=false): 흰 쓰레기통 + 파란 우유상자 + 소형 원형 표지
	local bin = Dress.box(F, "SidewalkBin", 1.15, 0.34, 0.45, 0.68, 0.42, 0.42, {
		color = rgb(236, 238, 240),
		material = METAL,
	})
	bin.Shape = Enum.PartType.Cylinder
	bin.CFrame = F.cf * CFrame.new(V(1.15, 0.34, 0.45) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
	streetProps(F, {
		crates = {
			{ u = 4.5, w = 0.48, col = rgb(36, 98, 188), stack = 2 },
		},
	})
	roundBlade(F, -0.35, 1.96, 0.36, cyanBlue, {
		{ text = "GS25", color = WHITE, sy = 0.48, thick = 0.015 },
	}, { rimCol = WHITE, wOff = frontWOff + 0.08, lit = false, canvasH = 104 })

	-- F 2층 하부 짙은 화강석 띠(SW 라운드 코너 h-swR 까지만) + 풀높이 백색 프레임 창문 + 내부 파랑/노랑 '그린 부동산' 시트지
	Dress.box(
		F,
		"BandUnder2FF",
		(-h + 0.08 + h - swR) * 0.5,
		4.3,
		0.015,
		b.W - 0.08 - swR,
		0.34,
		0.03,
		bandUnder
	)
	local w2rU, w2rW = 2.6, 6.4
	Dress.window(
		F,
		w2rU,
		5.38,
		w2rW,
		1.64,
		{ frame = WHITE, glass = glassTeal, cols = 4, sill = sillCol }
	)
	sillStain(F, w2rU, 4.53, w2rW, stainCol, 0.034)
	local paneW40 = w2rW / 4 - 0.12
	windowSticker(F, w2rU - w2rW * 0.5 + w2rW * 0.125, 5.38, 0.14, paneW40, 1.46, yellowVinyl, {
		{ text = "아파트\n단독주택\n원룸", color = royalBlue, sy = 0.78, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, w2rU - w2rW * 0.5 + w2rW * 0.375, 5.38, 0.14, paneW40, 1.46, royalBlue, {
		{ text = "그린\n부동산", color = WHITE, sy = 0.74, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	-- 3번 칸은 PAIRS2 실물과 동일하게 투명 유리 유지! 4번 칸 노랑 시트지:
	windowSticker(F, w2rU - w2rW * 0.5 + w2rW * 0.875, 5.38, 0.14, paneW40, 1.46, yellowVinyl, {
		{
			text = "아파트\n단독주택\n원룸\n전·답·묘터",
			color = royalBlue,
			sy = 0.8,
			thick = 0.018,
		},
	}, { lit = false, canvasH = 104 })
	Dress.window(
		F,
		-3.2,
		5.38,
		4.6,
		1.64,
		{ frame = WHITE, glass = glassTeal, cols = 3, sill = sillCol }
	)
	sillStain(F, -3.2, 4.53, 4.6, stainCol, 0.034)
	Dress.window(
		F,
		0,
		8.35,
		b.W - 1.6,
		1.48,
		{ frame = WHITE, glass = glassTeal, cols = 6, sill = sillCol }
	)
	sillStain(F, 0, 7.58, b.W - 1.6, stainCol, 0.015)

	-- SW 코너 대형 세로 '그린부동산 / GS25' 돌출 간판(노치 경계 h-swR 안쪽 Body 에 밀착 고정!)
	rectBlade(F, h - swR - 0.1, 6.8, 0.64, 5.8, royalBlue, {
		{ text = "그\n린\n부\n동\n산", color = WHITE, y = 0.34, sy = 0.58, thick = 0.025 },
		{ text = "GS\n25", color = rgb(148, 224, 252), y = 0.82, sy = 0.26, thick = 0.025 },
	}, { frameCol = rgb(20, 54, 128), lit = true, canvasH = 340 })

	-- R(남면, 강남5길, 폭 11.8m): 좌 GS25 + 2층 창 내부 그린부동산 비닐 + 우측 다크 화강석 '건누리빌' 계단 포털(1F 3.42까지) + 2~3층 Body 밀착 계단실 통유리
	Dress.box(R, "EastPortalJambL", 3.4, 1.21, sideWOff + 0.03, 0.34, 2.42, 0.08, plinth)
	Dress.box(R, "EastPortalJambR", 5.2, 1.21, sideWOff + 0.03, 0.34, 2.42, 0.08, plinth)
	Dress.box(R, "EastPortalHead", 4.3, 2.92, sideWOff + 0.03, 2.14, 1.0, 0.08, plinth)
	local bldgPlate = Dress.sign(R, 4.3, 2.86, sideWOff + 0.1, 1.38, 0.28, rgb(32, 34, 38), {
		{ text = "건누리빌", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	fitSignCanvas(
		bldgPlate,
		1.38,
		0.28,
		{ { text = "건누리빌", color = WHITE, sy = 0.72 } },
		104
	)
	weldedCurtain(R, "EastStair", 4.3, 6.5, 0.04, 2.2, 6.16, 2, 5, frameW, glassTeal)
	doorDetail(R, 4.3, {
		width = 1.45,
		height = 2.38,
		wOff = sideWOff + 0.04,
		frameCol = rgb(148, 154, 160),
		walkable = false,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
	})
	shopGlass(
		R,
		-b.D * 0.5 + swR + 0.06,
		2.42,
		0.1,
		2.52,
		4,
		rgb(168, 174, 180),
		rgb(142, 166, 178),
		false,
		0.15
	)
	local gsRLeft = -b.D * 0.5 + swR + 0.075
	local gsRMid = (gsRLeft + 2.42) * 0.5
	local gsRW = 2.42 - gsRLeft
	signBox(R, gsRMid, 3.28, sideWOff + 0.08, gsRW, 0.94, rgb(196, 200, 206), WHITE, {
		{
			text = '<font color="#144A9A">GS</font><font color="#229AD6">25</font>',
			color = royalBlue,
			x = 0.34,
			sx = 0.44,
			sy = 0.68,
			thick = 0.032,
		},
		{
			text = "안동법원점",
			color = cyanBlue,
			x = 0.78,
			sx = 0.36,
			sy = 0.38,
			thick = 0.02,
		},
	}, { depth = 0.18, trim = 0.045, lit = true })
	Dress.box(R, "GsCyanStripR", gsRMid, 2.72, sideWOff + 0.15, gsRW + 0.05, 0.07, 0.18, {
		color = cyanBlue,
		material = METAL,
	})
	windowSticker(R, 1.43, 1.56, 0.23, 1.35, 0.92, WHITE, {
		{ text = "1000원", color = rgb(186, 36, 42), y = 0.36, sy = 0.42, thick = 0.02 },
		{ text = "행사상품", color = INK, y = 0.76, sy = 0.24 },
	}, { lit = false, canvasH = 104, solidGlass = true })
	local greenPier = Dress.sign(R, 2.68, 1.35, sideWOff + 0.04, 0.36, 1.88, royalBlue, {
		{ text = "그\n린\n부\n동\n산", color = WHITE, sy = 0.84, thick = 0.018 },
	}, { lit = false })
	fitSignCanvas(
		greenPier,
		0.36,
		1.88,
		{ { text = "그\n린\n부\n동\n산", color = WHITE, sy = 0.84 } },
		160
	)
	flushPlate(R, 3.06, sideWOff, "40", 1.9)

	local b2r0, b2r1 = -b.D * 0.5 + swR, 2.7
	Dress.box(
		R,
		"BandUnder2FR",
		(b2r0 + b2r1) * 0.5,
		4.3,
		0.015,
		b2r1 - b2r0,
		0.34,
		0.03,
		bandUnder
	)
	local r2U, r2W = -1.6, 6.8
	Dress.window(
		R,
		r2U,
		5.38,
		r2W,
		1.6,
		{ frame = WHITE, glass = glassTeal, cols = 4, sill = sillCol }
	)
	sillStain(R, r2U, 4.55, r2W, stainCol, 0.034)
	local rPaneW = r2W / 4 - 0.12
	windowSticker(R, r2U - r2W * 0.5 + r2W * 0.125, 5.38, 0.14, rPaneW, 1.42, yellowVinyl, {
		{ text = "아파트\n단독주택\n원룸", color = royalBlue, sy = 0.78, thick = 0.02 },
	}, { lit = false, canvasH = 104 })
	windowSticker(R, r2U - r2W * 0.5 + r2W * 0.375, 5.38, 0.14, rPaneW, 1.42, royalBlue, {
		{ text = "그린\n부동산", color = WHITE, sy = 0.74, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	Dress.window(
		R,
		-1.4,
		8.35,
		7.6,
		1.48,
		{ frame = WHITE, glass = glassTeal, cols = 5, sill = sillCol }
	)
	sillStain(R, -1.4, 7.58, 7.6, stainCol, 0.015)

	-- L·B 창·우수관·가스·옥상
	for _, lv in { 5.35, 8.35 } do
		for _, u in { -2.8, 2.8 } do
			Dress.window(
				L,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
			)
			sillStain(L, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
		for _, u in { -3.2, 0.0, 3.2 } do
			Dress.window(
				B,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassTeal, cols = 2, sill = sillCol }
			)
			sillStain(B, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
	end
	downpipe(L, b.D * 0.5 - 0.35, 3.4, rgb(124, 128, 134), { wOff = sideWOff })
	downpipe(L, b.D * 0.5 - 0.35, TOP, rgb(124, 128, 134), { wOff = 0.0, vBot = 3.55 })
	gasMeterPipe(L, -0.6, 8.6, rgb(222, 186, 46), { wOff = sideWOff, meterCount = 2 })
	downpipe(B, -h + 0.35, 3.4, rgb(124, 128, 134), { wOff = sideWOff })
	downpipe(B, -h + 0.35, TOP, rgb(124, 128, 134), { wOff = 0.0, vBot = 3.55 })
	wallUtils(B, { wOff = 0.0, vents = { { u = -1.6, v = 4.25 }, { u = 1.6, v = 7.45 } } })
	-- SW 라운드 코너를 노치해 맞춘 4면 파라펫·코핑 + 곡면 ParapetSW/CopingSW(나머지 3코너도 무겹침)
	local capLook40: Dress.Look = { color = rgb(78, 82, 86), material = METAL }
	Dress.box(F, "ParapetF", -swR * 0.5, TOP + 0.19, -0.12, b.W - swR, 0.38, 0.24, lightStone, true)
	Dress.box(F, "CopingF", -swR * 0.5, TOP + 0.41, -0.12, b.W - swR, 0.06, 0.3, capLook40)
	Dress.box(
		R,
		"ParapetR",
		(swR - 0.24) * 0.5,
		TOP + 0.19,
		-0.12,
		b.D - swR - 0.24,
		0.38,
		0.24,
		lightStone,
		true
	)
	Dress.box(
		R,
		"CopingR",
		(swR - 0.24) * 0.5,
		TOP + 0.41,
		-0.12,
		b.D - swR - 0.24,
		0.06,
		0.3,
		capLook40
	)
	Dress.box(L, "ParapetL", 0, TOP + 0.19, -0.12, b.D - 0.48, 0.38, 0.24, lightStone, true)
	Dress.box(L, "CopingL", 0, TOP + 0.41, -0.12, b.D - 0.48, 0.06, 0.3, capLook40)
	Dress.box(B, "ParapetB", 0, TOP + 0.19, -0.12, b.W, 0.38, 0.24, lightStone, true)
	Dress.box(B, "CopingB", 0, TOP + 0.41, -0.12, b.W + 0.06, 0.06, 0.3, capLook40)
	local parSW =
		Dress.box(F, "ParapetSW", swCx, TOP + 0.19, swCz, 0.38, swR * 2, swR * 2, lightStone, true)
	parSW.Shape = Enum.PartType.Cylinder
	parSW.CFrame = F.cf
		* CFrame.new(V(swCx, TOP + 0.19, swCz) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local copSW = Dress.box(
		F,
		"CopingSW",
		swCx,
		TOP + 0.41,
		swCz,
		0.06,
		swR * 2 + 0.06,
		swR * 2 + 0.06,
		capLook40
	)
	copSW.Shape = Enum.PartType.Cylinder
	copSW.CFrame = F.cf
		* CFrame.new(V(swCx, TOP + 0.41, swCz) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	rooftopGear(b, TOP, {
		penthouse = {
			u = -2.4,
			d = 8.4,
			su = 3.0,
			sd = 3.0,
			h = 2.2,
			look = lightStone,
			doorFace = "right",
		},
		waterTank = { u = 2.2, d = 8.8, radius = 0.64, h = 1.4 },
	})
end

-- ── 15) 강남5길 39: TOUS les JOURS Cafe · 제니스 (중회색 화강석 3층 + 진녹·샴페인골드 베이커리 + 서측 크림벽돌 확장) ──
Gangnam5Remaining["강남5길 39"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local silverPanel: Dress.Look = { color = rgb(148, 150, 154), family = "granite_panel" }
	local bandUnder: Dress.Look = { color = rgb(118, 120, 124), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }
	local forestGreen = rgb(24, 66, 54)
	local forestLook: Dress.Look = { color = forestGreen, material = METAL }
	local goldTrim: Dress.Look = { color = rgb(198, 172, 114), material = METAL }
	local creamBrick: Dress.Look = { color = rgb(198, 182, 156), family = "brick_beige" }
	local sillCol = rgb(136, 138, 142)
	local stainCol = rgb(106, 108, 112)
	local glassDark = rgb(82, 98, 106)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverPanel)

	-- F(북면, 강남5길, 폭 8.6m): 좌측 2~3층 청색 유리 계단탑(1층 출입문 상단부터) + 1층 TOUS les JOURS + 2층 제니스 + 3층 2창
	weldedCurtain(F, "EastStair", -h + 1.05, 6.4, 0.06, 1.9, 7.8, 2, 5, frameW, rgb(78, 140, 188))
	doorDetail(F, -h + 1.05, {
		width = 1.32,
		height = 2.34,
		wOff = 0.08,
		frameCol = rgb(44, 48, 52),
		walkable = false,
		double = false,
		stepH = 0.06,
		matCol = rgb(44, 48, 52),
		leafCol = rgb(62, 84, 96),
	})
	windowSticker(F, -h + 1.05, 1.64, 0.14, 0.84, 0.34, nil, {
		{ text = "제니스", color = WHITE, sy = 0.72, thick = 0.018 },
	}, { lit = false, canvasH = 104 })

	-- F 1층 진녹색 베이커리 쇼윈도(하부 웨인스콧 + 따뜻한 빵 진열장 깊이감) + 샴페인골드 테두리 'TOUS les JOURS Cafe'
	Dress.box(F, "BakeryWainscotF", 1.15, 0.28, 0.05, 6.0, 0.56, 0.1, forestLook)
	Dress.box(F, "BakeryBackF", 1.15, 1.56, 0.015, 5.9, 2.0, 0.012, { color = rgb(64, 46, 30) })
	Dress.box(F, "BakeryGlowF", 1.15, 2.42, 0.026, 5.4, 0.12, 0.008, {
		color = rgb(252, 214, 138),
		material = Enum.Material.Neon,
	})
	Dress.box(
		F,
		"BakeryDisplayF",
		1.15,
		0.96,
		0.025,
		4.8,
		0.72,
		0.008,
		{ color = rgb(138, 96, 56) }
	)
	local paneBF = Dress.box(F, "BakeryPaneF", 1.15, 1.56, 0.04, 5.9, 2.0, 0.01, {
		color = rgb(118, 98, 72),
	})
	paneBF.Transparency = 0.38
	paneBF.CastShadow = false
	local bmPieces: { BasePart } = {
		Dress.box(F, "BmTopF", 1.15, 2.54, 0.06, 6.0, 0.06, 0.05, forestLook),
		Dress.box(F, "BmBotF", 1.15, 0.58, 0.06, 6.0, 0.06, 0.05, forestLook),
	}
	for idx = 0, 3 do
		table.insert(
			bmPieces,
			Dress.box(F, "BmVF", -1.8 + 5.9 * idx / 3, 1.56, 0.06, 0.06, 2.0, 0.05, forestLook)
		)
	end
	safeWeld(F, bmPieces, "BakeryMullionsF", forestLook, false, false)

	signBox(F, 1.1, 3.16, 0.09, 6.1, 0.88, rgb(18, 48, 40), forestGreen, {
		{
			text = 'TOUS les JOURS <font color="#D87838">Cafe</font>',
			color = rgb(238, 224, 184),
			sy = 0.58,
			thick = 0.022,
		},
	}, { depth = 0.18, trim = 0.045, trimCol = rgb(198, 172, 114), lit = true })
	Dress.box(F, "GoldRailFTop", 1.1, 3.68, 0.16, 6.22, 0.05, 0.18, goldTrim)
	Dress.box(F, "GoldRailFBot", 1.1, 2.64, 0.16, 6.22, 0.05, 0.18, goldTrim)

	-- F 2층 흑색 '제니스' + 3층 2창 + 번호판 39
	signBox(F, 1.1, 5.25, 0.09, 5.9, 1.18, rgb(22, 24, 28), rgb(28, 30, 34), {
		{
			text = "BEER\nWHISKY",
			color = rgb(186, 190, 196),
			x = 0.13,
			y = 0.28,
			sx = 0.18,
			sy = 0.28,
		},
		{
			text = "제 니 스",
			color = WHITE,
			x = 0.56,
			y = 0.56,
			sx = 0.64,
			sy = 0.64,
			thick = 0.03,
		},
	}, { depth = 0.18, trim = 0.045, lit = true })
	Dress.box(F, "BandUnder3FF", 1.1, 7.1, 0.015, b.W - 2.3, 0.34, 0.03, bandUnder)
	Dress.window(
		F,
		-1.25,
		8.4,
		1.65,
		1.45,
		{ frame = WHITE, glass = glassDark, cols = 2, sill = sillCol }
	)
	sillStain(F, -1.25, 7.64, 1.65, stainCol, 0.015)
	Dress.window(
		F,
		2.15,
		8.4,
		1.65,
		1.45,
		{ frame = WHITE, glass = glassDark, cols = 2, sill = sillCol }
	)
	sillStain(F, 2.15, 7.64, 1.65, stainCol, 0.015)
	flushPlate(F, h - 0.35, 0.0, "39", 1.9)

	-- R(서면, 옆길, 폭 11.1m: -u=북 코너 베이커리, +u=남 크림베이지 벽돌 확장 'GRAIN DE CAFE')
	local halfD = b.D * 0.5
	-- 북측 절반(-5.55..+0.45): 테라코타 어닝 + 목재 코너 출입구 + 진녹색 쇼윈도 + TOUS les JOURS 래핑
	Dress.box(R, "BakeryWainscotR", -1.6, 0.28, 0.05, 4.1, 0.56, 0.1, forestLook)
	Dress.box(R, "BakeryBackR", -1.6, 1.56, 0.015, 4.0, 2.0, 0.012, { color = rgb(64, 46, 30) })
	Dress.box(R, "BakeryGlowR", -1.6, 2.42, 0.026, 3.6, 0.12, 0.008, {
		color = rgb(252, 214, 138),
		material = Enum.Material.Neon,
	})
	local paneBR = Dress.box(R, "BakeryPaneR", -1.6, 1.56, 0.04, 4.0, 2.0, 0.01, {
		color = rgb(118, 98, 72),
	})
	paneBR.Transparency = 0.38
	paneBR.CastShadow = false
	local bmPiecesR: { BasePart } = {
		Dress.box(R, "BmTopR", -1.6, 2.54, 0.06, 4.1, 0.06, 0.05, forestLook),
		Dress.box(R, "BmBotR", -1.6, 0.58, 0.06, 4.1, 0.06, 0.05, forestLook),
	}
	for idx = 0, 3 do
		table.insert(
			bmPiecesR,
			Dress.box(R, "BmVR", -3.6 + 4.0 * idx / 3, 1.56, 0.06, 0.06, 2.0, 0.05, forestLook)
		)
	end
	safeWeld(R, bmPiecesR, "BakeryMullionsR", forestLook, false, false)
	doorDetail(R, -4.55, {
		width = 1.65,
		height = 2.42,
		wOff = 0.08,
		frameCol = rgb(104, 72, 48),
		handleCol = rgb(206, 178, 114),
		walkable = false,
		double = true,
		stepH = 0.06,
		matCol = rgb(52, 44, 38),
		leafCol = rgb(98, 76, 54),
	})
	ribbedAwning(R, -4.55, 2.58, 2.0, 0.65, 0.32, rgb(148, 86, 58), rgb(52, 42, 38))
	wallUtils(R, { wOff = 0.06, cctv = { u = -3.45, v = 2.46, yaw = -16 } })

	signBox(R, -2.55, 3.16, 0.09, 5.85, 0.88, rgb(18, 48, 40), forestGreen, {
		{
			text = 'TOUS les JOURS <font color="#D87838">Cafe</font>',
			color = rgb(238, 224, 184),
			sy = 0.58,
			thick = 0.022,
		},
	}, { depth = 0.18, trim = 0.045, trimCol = rgb(198, 172, 114), lit = true })
	Dress.box(R, "GoldRailRTop", -2.55, 3.68, 0.16, 5.95, 0.05, 0.18, goldTrim)
	Dress.box(R, "GoldRailRBot", -2.55, 2.64, 0.16, 5.95, 0.05, 0.18, goldTrim)

	-- R 남측 절반(+0.45..+5.55): 크림베이지 벽돌 외장 + GRAIN DE CAFE 액자 포스터 2장 + 노출 은색 우수관
	Dress.box(
		R,
		"CreamBrickWall",
		(0.45 + halfD) * 0.5,
		1.82,
		0.04,
		halfD - 0.45,
		3.64,
		0.08,
		creamBrick
	)
	menuBoard(R, 1.85, 1.5, 0.14, 1.18, 1.92, rgb(232, 232, 230), rgb(176, 154, 148), {
		{ text = "GRAIN DE CAFE", color = WHITE, y = 0.22, sy = 0.18, thick = 0.018 },
		{ text = "FRESH\nROASTED", color = rgb(246, 238, 230), y = 0.64, sy = 0.34 },
	}, { lit = false, canvasH = 128 })
	menuBoard(R, 3.45, 1.5, 0.14, 1.18, 1.92, rgb(232, 232, 230), rgb(238, 234, 236), {
		{ text = "COFFEE\n&amp;\nBAKERY", color = rgb(72, 54, 48), sy = 0.62, thick = 0.018 },
	}, { lit = false, canvasH = 128 })
	downpipe(R, 0.54, 3.64, rgb(168, 172, 178), { wOff = 0.08 })
	downpipe(R, 0.54, TOP, rgb(168, 172, 178), { wOff = 0.035, vBot = 3.79 })

	-- R 2층 흑색 '제니스' 간판(2F 창문 -1.85 와 25 cm 이격) + 다크 바 창 + 3층 3칸 리본창
	signBox(R, -3.8, 5.65, 0.09, 3.3, 1.05, rgb(22, 24, 28), rgb(28, 30, 34), {
		{ text = "제니스", color = WHITE, sy = 0.66, thick = 0.03 },
	}, { depth = 0.18, trim = 0.045, lit = true })
	Dress.window(
		R,
		0.2,
		5.25,
		3.8,
		1.38,
		{ frame = WHITE, glass = glassDark, cols = 3, sill = sillCol }
	)
	sillStain(R, 0.2, 4.52, 3.8, stainCol, 0.015)
	windowSticker(R, 0.2, 5.25, 0.14, 1.14, 0.88, nil, {
		{ text = "제 니 스", color = WHITE, sy = 0.68, thick = 0.022 },
	}, { lit = false, canvasH = 104 })
	Dress.box(R, "BandUnder3FR", 0, 7.1, 0.015, b.D - 0.16, 0.34, 0.03, bandUnder)
	Dress.window(
		R,
		-2.2,
		8.4,
		4.6,
		1.45,
		{ frame = WHITE, glass = glassDark, cols = 3, sill = sillCol }
	)
	sillStain(R, -2.2, 7.64, 4.6, stainCol, 0.015)
	Dress.window(
		R,
		2.8,
		8.4,
		2.2,
		1.45,
		{ frame = WHITE, glass = glassDark, cols = 2, sill = sillCol }
	)
	sillStain(R, 2.8, 7.64, 2.2, stainCol, 0.015)

	-- L·B 창·우수관·가스·옥상
	for _, lv in { 5.25, 8.4 } do
		for _, u in { -2.6, 2.6 } do
			Dress.window(
				L,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassDark, cols = 2, sill = sillCol }
			)
			sillStain(L, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
		for _, u in { -2.0, 2.0 } do
			Dress.window(
				B,
				u,
				lv,
				1.4,
				1.2,
				{ frame = WHITE, glass = glassDark, cols = 2, sill = sillCol }
			)
			sillStain(B, u, lv - 0.62, 1.4, stainCol, 0.015)
		end
	end
	downpipe(L, b.D * 0.5 - 0.35, TOP, rgb(124, 128, 134), { wOff = 0.0 })
	gasMeterPipe(B, -2.4, 8.6, rgb(222, 186, 46), { wOff = 0.0, meterCount = 2 })
	wallUtils(B, { wOff = 0.0, vents = { { u = 0.4, v = 4.25 }, { u = -0.4, v = 7.45 } } })
	Dress.parapet(b, TOP, 0.38, silverPanel, rgb(54, 58, 64))
	rooftopGear(b, TOP, {
		penthouse = {
			u = -1.6,
			d = 7.4,
			su = 2.6,
			sd = 2.8,
			h = 2.15,
			look = silverPanel,
			doorFace = "right",
		},
		waterTank = { u = 1.8, d = 8.0, radius = 0.62, h = 1.35 },
	})
end

-- ============================================================================
-- Batch 2 (강남5길 38..9) 전용 로컬 헬퍼 (builder-south 구역 전용, 상단 공용부 무수정)
-- ============================================================================

-- 상층 알루미늄 미서기창(Dress.window + 용접 드립후드·이중 새시·옵션 빗물 오염·난간)
local function sashWin(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	wWall: number,
	frameCol: Color3,
	glassCol: Color3,
	opts: {
		cols: number?,
		rows: number?,
		sillCol: Color3?,
		stainCol: Color3?,
		innerCol: Color3?,
		railCol: Color3?,
		railH: number?,
	}?
)
	local cols = (opts and opts.cols) or 2
	Dress.window(f, u, v, su, sv, {
		frame = frameCol,
		glass = glassCol,
		cols = cols,
		rows = opts and opts.rows,
		w = wWall,
		sill = opts and opts.sillCol,
	})
	local trimCol = (opts and opts.innerCol) or frameCol
	local trimLook: Dress.Look = { color = trimCol, material = METAL }
	local trimPieces: { BasePart } = {
		Dress.box(
			f,
			"SwHood",
			u,
			v + sv * 0.5 + 0.085,
			wWall + 0.085,
			su + 0.22,
			0.045,
			0.14,
			trimLook
		),
	}
	if cols >= 2 then
		local paneW = su / cols - 0.04
		local rightU = u + su * 0.5 - paneW * 0.5 - 0.02
		table.insert(
			trimPieces,
			Dress.box(
				f,
				"SwTop",
				rightU,
				v + sv * 0.5 - 0.03,
				wWall + 0.11,
				paneW,
				0.038,
				0.028,
				trimLook
			)
		)
		table.insert(
			trimPieces,
			Dress.box(
				f,
				"SwBot",
				rightU,
				v - sv * 0.5 + 0.03,
				wWall + 0.11,
				paneW,
				0.038,
				0.028,
				trimLook
			)
		)
	end
	safeWeld(f, trimPieces, "SashTrim", trimLook, false, false)
	if opts and opts.stainCol then
		sillStain(f, u, v - sv * 0.5 - 0.12, su, opts.stainCol, wWall + 0.014)
	end
	if opts and opts.railCol then
		weldRail(
			f,
			u,
			v - sv * 0.5,
			su + 0.14,
			(opts and opts.railH) or 0.65,
			opts.railCol,
			wWall + 0.14,
			"WinSafetyRail",
			false
		)
	end
end

-- 외벽 석재·금속 위 직접 부착 3D 채널 문자(간판 박스 없음, fitSignCanvas 보정)
local function directLetters(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	labels: { Dress.Label },
	opts: { lit: boolean?, canvasH: number? }?
): Part
	local isLit = if opts and opts.lit ~= nil then opts.lit else true
	local p = Dress.sign(f, u, v, w, su, sv, nil, labels, { lit = isLit })
	fitSignCanvas(p, su, sv, labels, opts and opts.canvasH)
	return p
end

-- 영롱쌓기(투공 벽돌 스크린): 어두운 음영 배경 + 용접 가로·세로 벽돌 격자(총 2파트)
local function breezeScreen(
	f: Dress.Face,
	u: number,
	v: number,
	wWall: number,
	su: number,
	sv: number,
	brickCol: Color3,
	rows: number,
	cols: number
)
	Dress.box(
		f,
		"BreezeShadow",
		u,
		v,
		wWall + 0.02,
		su,
		sv,
		0.04,
		{ color = rgb(32, 30, 30) },
		false
	)
	local bLook: Dress.Look = { color = brickCol, family = "slate_stone" }
	local pieces: { BasePart } = {}
	for r = 0, rows do
		local rv = v - sv * 0.5 + sv * r / rows
		table.insert(pieces, Dress.box(f, "BzH", u, rv, wWall + 0.065, su, 0.065, 0.11, bLook))
	end
	for c = 0, cols do
		local cu = u - su * 0.5 + su * c / cols
		table.insert(pieces, Dress.box(f, "BzV", cu, v, wWall + 0.065, 0.065, sv, 0.11, bLook))
	end
	safeWeld(f, pieces, "BreezeBlockScreen", bLook, false, true)
end

-- 원통형 반원 돌출 유리 계단탑(Cylinder 유리 + 용접 수평 강철 띠·세로 프레임·캡)
local function cylinderTurret(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	radius: number,
	glassCol: Color3,
	bandCol: Color3,
	rings: number
)
	local ch = v1 - v0
	local vm = (v0 + v1) * 0.5
	local glassLook: Dress.Look = { color = glassCol, reflect = 0.24 }
	local cyl =
		Dress.box(f, "WindowGlass", u, vm, 0.02, ch, radius * 2, radius * 2, glassLook, false)
	cyl.Shape = Enum.PartType.Cylinder
	cyl.CFrame = f.cf * CFrame.new(V(u, vm, 0.02) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)

	local bandLook: Dress.Look = { color = bandCol, material = METAL }
	local bandPieces: { BasePart } = {}
	for i = 0, rings do
		local rv = v0 + ch * i / rings
		local ring = Dress.box(
			f,
			"TurRing",
			u,
			rv,
			0.02,
			0.075,
			radius * 2 + 0.08,
			radius * 2 + 0.08,
			bandLook
		)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = f.cf * CFrame.new(V(u, rv, 0.02) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(bandPieces, ring)
	end
	for _, ang in { -0.85, 0, 0.85 } do
		local mu = u + math.sin(ang) * (radius + 0.02)
		local mw = 0.02 + math.cos(ang) * (radius + 0.02)
		table.insert(bandPieces, Dress.box(f, "TurMull", mu, vm, mw, 0.055, ch, 0.055, bandLook))
	end
	safeWeld(f, bandPieces, "TurretBands", bandLook, false, true)
end

-- 실물 보도 화분대(받침+원통 화분+LeafyGrass 관목+상부 꽃 색감, 비충돌)
local function flowerUrn(f: Dress.Face, u: number, w: number, potCol: Color3, flowerCol: Color3)
	local pLook: Dress.Look = { color = potCol, family = "painted_concrete" }
	local pieces: { BasePart } = {}
	local base = Dress.box(f, "UrnBase", u, 0.08, w, 0.16, 0.44, 0.44, pLook)
	base.Shape = Enum.PartType.Cylinder
	base.CFrame = f.cf * CFrame.new(V(u, 0.08, w) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
	table.insert(pieces, base)
	local bowl = Dress.box(f, "UrnBowl", u, 0.34, w, 0.36, 0.68, 0.68, pLook)
	bowl.Shape = Enum.PartType.Cylinder
	bowl.CFrame = f.cf * CFrame.new(V(u, 0.34, w) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
	table.insert(pieces, bowl)
	safeWeld(f, pieces, "StreetFlowerUrn", pLook, false, true)
	Dress.box(
		f,
		"UrnShrub",
		u,
		0.64,
		w,
		0.62,
		0.32,
		0.62,
		{ color = flowerCol, material = Enum.Material.LeafyGrass },
		false
	)
end

-- 이자카야 붉은 제등(초롱) 행렬(용접 와이어 + Neon 붉은 원통 제등, 비충돌)
local function paperLanternRow(
	f: Dress.Face,
	u0: number,
	u1: number,
	v: number,
	w: number,
	count: number
)
	local wireLook: Dress.Look = { color = INK, material = METAL }
	local lantLook: Dress.Look = { color = rgb(212, 46, 38), material = Enum.Material.Neon }
	local wirePieces: { BasePart } = {
		Dress.box(f, "LnCord", (u0 + u1) * 0.5, v + 0.22, w, u1 - u0, 0.025, 0.025, wireLook),
	}
	local lanternPieces: { BasePart } = {}
	for i = 1, count do
		local lu = u0 + (u1 - u0) * (i - 0.5) / count
		table.insert(
			wirePieces,
			Dress.box(f, "LnCapT", lu, v + 0.16, w, 0.12, 0.04, 0.12, wireLook)
		)
		table.insert(
			wirePieces,
			Dress.box(f, "LnCapB", lu, v - 0.16, w, 0.12, 0.04, 0.12, wireLook)
		)
		local body = Dress.box(f, "LnBody", lu, v, w, 0.28, 0.2, 0.2, lantLook)
		body.Shape = Enum.PartType.Cylinder
		body.CFrame = f.cf * CFrame.new(V(lu, v, w) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(lanternPieces, body)
	end
	safeWeld(f, wirePieces, "LanternWire", wireLook, false, false)
	safeWeld(f, lanternPieces, "PaperLanterns", lantLook, false, false)
end

-- 전면 고상 목재 데크 + 세로 목재 난간 + 측면 계단(비충돌 안전, 15·9번지 실측)
local function woodPatioDeck(
	f: Dress.Face,
	u0: number,
	u1: number,
	wBase: number,
	deckH: number,
	depth: number,
	railH: number,
	woodCol: Color3,
	stepSide: number?
)
	local woodLook: Dress.Look = { color = woodCol, family = "wood_slat" }
	local darkWood: Dress.Look = { color = woodCol:Lerp(INK, 0.25), family = "wood_slat" }
	local midU, spanU = (u0 + u1) * 0.5, u1 - u0
	local cw = wBase + depth * 0.5
	Dress.box(f, "PatioDeckSlab", midU, deckH * 0.5, cw, spanU, deckH, depth, darkWood, false)
	-- 앞·좌·우 세로 목재 살 난간(계단 쪽 개구부 1.05m 비움)
	local railU0 = if stepSide == -1 then u0 + 1.05 else u0
	local railU1 = if stepSide == 1 then u1 - 1.05 else u1
	local railW = railU1 - railU0
	if railW > 0.6 then
		local rPieces: { BasePart } = {
			Dress.box(
				f,
				"DrTop",
				(railU0 + railU1) * 0.5,
				deckH + railH - 0.04,
				wBase + depth - 0.05,
				railW,
				0.075,
				0.075,
				woodLook
			),
			Dress.box(
				f,
				"DrBot",
				(railU0 + railU1) * 0.5,
				deckH + 0.1,
				wBase + depth - 0.05,
				railW,
				0.06,
				0.06,
				woodLook
			),
		}
		local posts = math.clamp(math.floor(railW / 0.22), 6, 48)
		for idx = 0, posts do
			local pu = railU0 + railW * idx / posts
			local pw = if idx == 0 or idx == posts or idx % 8 == 0 then 0.075 else 0.036
			table.insert(
				rPieces,
				Dress.box(
					f,
					"DrPost",
					pu,
					deckH + railH * 0.5,
					wBase + depth - 0.05,
					pw,
					railH,
					pw,
					woodLook
				)
			)
		end
		-- 양 끝 측면 난간
		for _, sideEnd in { -1, 1 } do
			if sideEnd ~= stepSide then
				local su = if sideEnd == -1 then u0 + 0.05 else u1 - 0.05
				table.insert(
					rPieces,
					Dress.box(
						f,
						"DrSideT",
						su,
						deckH + railH - 0.04,
						cw,
						0.065,
						0.07,
						depth,
						woodLook
					)
				)
				for j = 1, 4 do
					local zw = wBase + depth * j / 5
					table.insert(
						rPieces,
						Dress.box(
							f,
							"DrSideP",
							su,
							deckH + railH * 0.5,
							zw,
							0.04,
							railH,
							0.04,
							woodLook
						)
					)
				end
			end
		end
		safeWeld(f, rPieces, "PatioDeckRail", woodLook, false, true)
	end
	if stepSide then
		local stU = if stepSide == 1 then u1 - 0.52 else u0 + 0.52
		local stPieces: { BasePart } = {
			Dress.box(
				f,
				"St1",
				stU,
				deckH * 0.35,
				wBase + depth + 0.24,
				1.0,
				deckH * 0.7,
				0.48,
				woodLook
			),
			Dress.box(
				f,
				"St2",
				stU,
				deckH * 0.18,
				wBase + depth + 0.52,
				1.0,
				deckH * 0.36,
				0.28,
				woodLook
			),
		}
		safeWeld(f, stPieces, "PatioSteps", woodLook, false, true)
	end
end

-- 야외 베이지 대형 파라솔 + 원목 테이블(28번지 앞마당 실측, 비충돌)
local function patioUmbrella(f: Dress.Face, u: number, w: number, canopyCol: Color3)
	local poleLook: Dress.Look = { color = rgb(54, 52, 50), material = METAL }
	local fabricLook: Dress.Look = { color = canopyCol, material = Enum.Material.Fabric }
	local pPieces: { BasePart } = {
		Dress.box(f, "UmBase", u, 0.05, w, 0.56, 0.1, 0.56, poleLook),
		Dress.box(f, "UmPole", u, 1.25, w, 0.065, 2.4, 0.065, poleLook),
	}
	safeWeld(f, pPieces, "UmbrellaPole", poleLook, false, true)
	local cPieces: { BasePart } = {}
	for i = 0, 5 do
		local ang = i * math.pi / 3
		local panel = Dress.box(f, "UmPan", u, 2.32, w, 1.18, 0.045, 1.32, fabricLook)
		panel.CFrame = f.cf
			* CFrame.new(V(u, 2.32, w) * SPM)
			* CFrame.Angles(0, ang, 0)
			* CFrame.new(0, 0, 0.62 * SPM)
			* CFrame.Angles(0.32, 0, 0)
		table.insert(cPieces, panel)
	end
	safeWeld(f, cPieces, "UmbrellaCanopy", fabricLook, false, true)
end

-- ── 16) 강남5길 38: 천우축산 · 천우정육식당 (음영 중회색 화강석 + 우측 후퇴 2·3층 발코니·원형 다락창, doorAt=-0.3) ──
Gangnam5Remaining["강남5길 38"] = function(model: Model)
	local doorU = -0.3
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, MAIN_H = b.W * 0.5, 9.6
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	-- 음영 실측 화강석(자체 600mm PBR 줄눈, 수동 wallJoints 금지) + 우측 윙 따뜻한 베이지 석재
	local stone: Dress.Look = { color = rgb(156, 152, 150), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(72, 70, 72), family = "granite_panel" }
	local tanStone: Dress.Look = { color = rgb(166, 152, 138), family = "granite_panel" }
	local roofGrey: Dress.Look = { color = rgb(76, 80, 86), family = "roof_metal" }
	local glassMed = rgb(82, 106, 112)
	local redTrim = rgb(176, 28, 34)

	-- 1) 좌측 주 3층 매스(-4.4..+1.35) + 우측 후퇴 윙(+1.35..+4.4, 1·2·3층 실제 단차·오픈 발코니)
	Dress.mass(F, "MainBody", -h, 1.35, 3.65, MAIN_H, 0, b.D, stone)
	-- 우측 윙 2층 후퇴(d=1.6..b.D) + 2층 오픈 발코니 데크(d=0.6..1.6) + 3층 후퇴(d=1.1..b.D) + 3층 발코니
	Dress.mass(F, "EastWing2F", 1.35, h, 3.5, 6.85, 1.6, b.D, tanStone)
	Dress.box(F, "EastBalcSlab2F", 2.88, 3.52, -1.1, 3.05, 0.22, 1.1, tanStone, true)
	Dress.mass(F, "EastWing3F", 1.35, h, 6.85, 8.4, 1.1, b.D, tanStone)
	Dress.box(F, "EastBalcSlab3F", 2.88, 6.85, -0.6, 3.05, 0.22, 1.1, tanStone, true)
	-- 좌·우 비대칭 지붕: 좌측 메인 박공(MAIN_H=9.6) + 우측 윙 메인 처마(9.6)에서 동쪽(+u)으로 한 방향 경사지는 연속 외쪽지붕
	local mainW = 1.35 + h
	local mainMid = (-h + 1.35) * 0.5
	local mainF: Dress.Face = {
		cf = F.cf * CFrame.new(V(mainMid, 0, 0) * SPM),
		width = mainW,
		parent = F.parent,
	}
	Dress.gable(mainF, "MainGable", MAIN_H, mainW, 1.55, 0.22, stone)
	Dress.pitched(mainF, mainW, b.D, MAIN_H, 1.55, 0.2, roofGrey, 1.0)
	local subW = h - 1.35
	local subMid = (1.35 + h) * 0.5
	local shedBaseV = 8.4
	local shedRise = 1.2
	local shedWedge = Instance.new("WedgePart")
	shedWedge.Name = "EastShedGable"
	shedWedge.Anchored = true
	shedWedge.CanCollide = true
	shedWedge.CanTouch = false
	shedWedge.Size = V(0.22, shedRise, subW) * SPM
	shedWedge.CFrame = F.cf
		* CFrame.new(V(subMid, shedBaseV + shedRise * 0.5, -0.36) * SPM)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	shedWedge.Color = tanStone.color
	shedWedge.Material = Enum.Material.Limestone
	shedWedge.Parent = F.parent
	local shedAng = math.atan2(shedRise, subW)
	local shedRun = subW + 0.22
	local shedLen = shedRun / math.cos(shedAng)
	local shedRoof = Dress.box(
		F,
		"EastShedRoof",
		subMid + 0.08,
		shedBaseV + shedRise * 0.5 + 0.04,
		-(b.D + 0.25) * 0.5,
		shedLen,
		0.14,
		b.D - 0.05,
		roofGrey,
		true
	)
	shedRoof.CFrame = F.cf
		* CFrame.new(V(subMid + 0.08, shedBaseV + shedRise * 0.5 + 0.04, -(b.D + 0.25) * 0.5) * SPM)
		* CFrame.Angles(0, 0, -shedAng)
	-- 우측 경사벽 좌측 상부 시그니처 원형 크림 다락창(PAIRS2/36 좌측 실측)
	local portholeF = Dress.box(
		F,
		"PortholeFrame",
		1.88,
		8.92,
		-0.23,
		0.14,
		0.62,
		0.62,
		{ color = rgb(228, 224, 214), material = METAL }
	)
	portholeF.Shape = Enum.PartType.Cylinder
	portholeF.CFrame = F.cf
		* CFrame.new(V(1.88, 8.92, -0.23) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local portholeG = Dress.box(
		F,
		"WindowGlass",
		1.88,
		8.92,
		-0.185,
		0.08,
		0.48,
		0.48,
		{ color = glassMed, reflect = 0.2 }
	)
	portholeG.Shape = Enum.PartType.Cylinder
	portholeG.CFrame = F.cf
		* CFrame.new(V(1.88, 8.92, -0.185) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	-- 2·3층 우측 오픈 발코니 검은 철제 난간 + 3층 외쪽지붕 돌출 받침기둥 2 + 후퇴 발코니 창·문
	weldRail(F, subMid, 3.63, subW - 0.18, 0.88, INK, -0.58, "EastBalcRail2F", false)
	weldRail(F, subMid, 6.96, subW - 0.18, 0.88, INK, -0.12, "EastBalcRail3F", false)
	for _, cpU in { 1.46, h - 0.12 } do
		Dress.box(F, "BalcPost3F", cpU, 7.68, -0.22, 0.22, 1.44, 0.22, tanStone, true)
	end
	local eastRec2F: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -1.6) * SPM),
		width = b.W,
		parent = F.parent,
	}
	Dress.window(
		eastRec2F,
		subMid - 0.5,
		5.15,
		1.25,
		1.65,
		{ frame = INK, glass = glassMed, cols = 1 }
	)
	Dress.window(
		eastRec2F,
		subMid + 0.72,
		5.55,
		0.95,
		0.85,
		{ frame = INK, glass = glassMed, cols = 1 }
	)
	local eastRec3F: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -1.1) * SPM),
		width = b.W,
		parent = F.parent,
	}
	Dress.window(
		eastRec3F,
		subMid - 0.15,
		7.68,
		2.15,
		1.28,
		{ frame = WHITE, glass = glassMed, cols = 2 }
	)

	-- 2) 1층: 좌측 천우축산(doorU=-0.3 통과 개방) + 우측 후퇴 천우정육식당(d=1.6m 자갈/석재 주차공간)
	if hasInt then
		prepareInterior(model, b, doorU, stone)
		local sc2 = model:FindFirstChild("StorefrontCollider_2")
		if sc2 then
			sc2:Destroy()
		end
		for _, ch in b.folder:GetChildren() do
			if ch.Name == "FrontCollider" and ch:IsA("BasePart") then
				if F.cf:PointToObjectSpace(ch.Position).X / SPM > doorU then
					ch:Destroy()
				end
			end
		end
		local fcR0, fcR1 = doorU + 0.95, 1.35
		if fcR1 - fcR0 > 0.05 then
			local fcR = Dress.box(
				F,
				"FrontCollider",
				(fcR0 + fcR1) * 0.5,
				1.7,
				0.05,
				fcR1 - fcR0,
				3.4,
				0.16,
				{ color = WHITE },
				true
			)
			fcR.Transparency = 1
			fcR.CastShadow = false
			fcR.CanQuery = false
		end
		local fillerE = b.folder:FindFirstChild("FillerE")
		if fillerE then
			fillerE:Destroy()
			Dress.mass(F, "FillerEastRecessed", 1.35, h, 0, 3.4, 1.6, b.D, tanStone)
		end
		Dress.wall(F, "Wall1F", -h, 1.35, 0, 3.65, 0.14, stone, {
			{ u0 = -3.45, u1 = doorU - 0.95, v0 = 0.72, v1 = 2.25 },
			{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.45 },
		})
		-- 우측 후퇴 1층 식당 벽면(w=-1.6, 상단 EastBalcSlab2F v=3.41 하부 이격) + 좌측 꺾임벽
		Dress.box(F, "EastReturnWall1F", 1.35, 1.7, -0.8, 0.14, 3.4, 1.6, stone, true)
		Dress.box(F, "EastBackWall1F", subMid, 1.7, -1.68, subW, 3.4, 0.16, tanStone, true)
		for _, sf in { L, B } do
			Dress.wall(sf, "Side1F", -sf.width * 0.5, sf.width * 0.5, 0, 3.65, 0.12, stone)
		end
		Dress.wall(R, "Side1F", -R.width * 0.5 + 1.6, R.width * 0.5, 0, 3.4, 0.12, tanStone)
	else
		Dress.mass(F, "GroundCoreL", -h, 1.35, 0, 3.65, 0, b.D, stone)
		Dress.mass(F, "GroundCoreR", 1.35, h, 0, 3.4, 1.6, b.D, tanStone)
	end
	-- 좌측 천우축산 걸레받이(출입문 제외) + 정육 쇼윈도 + 좌·우 세로 가격표 + 통과 출입문
	Dress.box(
		F,
		"PlinthL",
		(-h + (doorU - 0.95)) * 0.5,
		0.1,
		w1F + 0.01,
		(doorU - 0.95) - -h,
		0.2,
		0.03,
		plinth
	)
	shopGlass(F, -3.45, doorU - 0.95, 0.72, 2.25, 2, rgb(58, 54, 52), rgb(64, 52, 48), hasInt)
	windowSticker(F, -2.35, 1.48, 0.18, 1.95, 1.18, nil, {
		{
			text = "한우 · 한돈",
			color = WHITE,
			y = 0.3,
			sy = 0.34,
			stroke = INK,
			thick = 0.024,
		},
		{
			text = "정육판매장",
			color = rgb(246, 214, 148),
			y = 0.7,
			sy = 0.38,
			stroke = redTrim,
			thick = 0.028,
		},
	}, { lit = false, canvasH = 112 })
	menuBoard(F, -3.92, 1.22, w1F + 0.02, 0.58, 1.05, rgb(146, 36, 42), WHITE, {
		{ text = "국내산 한우\n등심 · 안심\n채끝 · 갈비", color = INK, sy = 0.72 },
	}, { lit = false, canvasH = 112 })
	menuBoard(F, 1.02, 1.16, w1F + 0.02, 0.5, 0.96, rgb(146, 36, 42), WHITE, {
		{ text = "국내산 한돈\n삼겹살\n목살 · 항정", color = INK, sy = 0.72 },
	}, { lit = false, canvasH = 112 })
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.4,
		wOff = w1F,
		frameCol = redTrim,
		handleCol = rgb(212, 216, 220),
		matCol = rgb(52, 46, 44),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	-- 빨강·흰색 스트라이프 리브 어닝(천우축산)
	ribbedAwning(F, mainMid, 2.74, mainW - 0.36, 0.72, 0.34, redTrim, rgb(52, 54, 58), {
		stripeCol = WHITE,
	})
	-- 화강석 위 직접 부착 3D 청·적 채널 문자 '천우축산' (흰 박스 없음!)
	directLetters(F, mainMid, 3.24, w1F + 0.03, 4.75, 0.88, {
		{
			text = '<font color="#1E3C88">천우</font><font color="#B8242C">축산</font>',
			color = rgb(30, 60, 136),
			sy = 0.74,
			stroke = WHITE,
			thick = 0.018,
		},
	}, { lit = true, canvasH = 112 })

	-- 우측 후퇴 천우정육식당 간판·출입문·메뉴 포스터·자갈 주차장 패드(w=-1.6)
	signBox(eastRec2F, subMid, 2.94, 0.08, subW - 0.14, 0.78, rgb(124, 22, 28), rgb(164, 26, 32), {
		{ text = "천우정육식당", color = WHITE, sy = 0.72, thick = 0.028 },
	}, { depth = 0.14, trim = 0.035, lit = true, canvasH = 104 })
	doorDetail(eastRec2F, subMid - 0.15, {
		width = 1.38,
		height = 2.38,
		wOff = 0.02,
		frameCol = rgb(138, 32, 36),
		leafCol = rgb(72, 64, 58),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.05,
	})
	menuBoard(
		eastRec2F,
		subMid + 0.92,
		1.35,
		0.06,
		0.78,
		1.35,
		rgb(164, 28, 34),
		rgb(244, 236, 228),
		{
			{
				text = "생삼겹살\n한우구이\n육회·냉면",
				color = rgb(132, 24, 30),
				sy = 0.72,
			},
		},
		{ lit = false, canvasH = 112 }
	)
	-- 우측 앞 주차 베이 석재 포장 패드 + 동측 0.22m 경계 연석(비충돌, 출입문 doorU=-0.3 ±1.35m 완전 이격)
	Dress.box(
		F,
		"EastForecourtPaving",
		subMid,
		0.03,
		-0.75,
		subW - 0.06,
		0.06,
		1.7,
		{ color = rgb(146, 140, 132), material = Enum.Material.Pebble },
		false
	)
	Dress.box(
		F,
		"EastPlotCurb",
		h - 0.08,
		0.11,
		0.45,
		0.18,
		0.22,
		1.55,
		{ color = rgb(148, 146, 142), material = Enum.Material.Concrete },
		false
	)

	-- 3) 2·3층 흰 프레임 3칸 미서기창 + 좌측 세로 적색 돌출간판 + 번호판 38 + 화분대 2 + 측면 설비
	sashWin(F, mainMid, 5.25, 4.15, 1.48, 0, WHITE, glassMed, {
		cols = 3,
		sillCol = rgb(148, 146, 142),
		stainCol = rgb(116, 114, 110),
		innerCol = rgb(218, 222, 226),
	})
	sashWin(F, mainMid, 8.35, 3.65, 1.38, 0, WHITE, glassMed, {
		cols = 3,
		sillCol = rgb(148, 146, 142),
		stainCol = rgb(116, 114, 110),
		innerCol = rgb(218, 222, 226),
	})
	rectBlade(F, -h + 0.06, 4.75, 0.48, 2.7, rgb(164, 28, 34), {
		{ text = "천\n우\n정\n육\n식\n당", color = WHITE, sy = 0.88, thick = 0.025 },
	}, { frameCol = rgb(114, 22, 26), lit = true, canvasH = 300 })
	flushPlate(F, 1.02, w1F, "38", 1.88)
	flowerUrn(F, -2.25, 2.05, rgb(84, 68, 62), rgb(124, 58, 92))
	flowerUrn(F, 2.95, 2.05, rgb(84, 68, 62), rgb(214, 184, 62))
	-- 우측 외쪽지붕 후면 삼각벽 마감(d=b.D)
	local shedWedgeB = Instance.new("WedgePart")
	shedWedgeB.Name = "EastShedGableB"
	shedWedgeB.Anchored = true
	shedWedgeB.CanCollide = true
	shedWedgeB.CanTouch = false
	shedWedgeB.Size = V(0.22, shedRise, subW) * SPM
	shedWedgeB.CFrame = F.cf
		* CFrame.new(V(subMid, shedBaseV + shedRise * 0.5, -b.D + 0.11) * SPM)
		* CFrame.Angles(0, -math.pi * 0.5, 0)
	shedWedgeB.Color = tanStone.color
	shedWedgeB.Material = Enum.Material.Limestone
	shedWedgeB.Parent = F.parent

	sideWins({ L }, { 5.2, 8.2 }, WHITE, glassMed)
	for _, ru in { -2.2, 2.6 } do
		Dress.window(R, ru, 5.2, 1.35, 1.2, { frame = WHITE, glass = glassMed, cols = 2 })
		Dress.window(R, ru, 7.62, 1.35, 1.0, { frame = WHITE, glass = glassMed, cols = 2 })
	end
	for _, bu in { -2.85, 1.5 } do
		Dress.window(B, bu, 5.2, 1.35, 1.2, { frame = WHITE, glass = glassMed, cols = 2 })
	end
	Dress.window(B, 1.5, 8.2, 1.35, 1.2, { frame = WHITE, glass = glassMed, cols = 2 })
	Dress.window(B, -2.85, 7.62, 1.35, 1.0, { frame = WHITE, glass = glassMed, cols = 2 })
	downpipe(L, b.D * 0.5 - 0.45, 3.65, rgb(126, 130, 136), { wOff = wSide1F })
	downpipe(L, b.D * 0.5 - 0.45, MAIN_H - 0.1, rgb(126, 130, 136), { wOff = 0, vBot = 3.8 })
	acUnit(L, -2.2, 0.37, wSide1F, { ground = true })
	gasMeterPipe(R, -b.D * 0.5 + 2.8, 6.4, rgb(222, 186, 46), { wOff = wSide1F })
end

-- ── 17) 강남5길 37: 타코로 안동정하점 · 강남 스킨 & 바디 (음영 화강석 3층 + 흑색 2·3층 창 + 제등, doorAt=2.8) ──
Gangnam5Remaining["강남5길 37"] = function(model: Model)
	local doorU = 2.8
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.6
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local stone: Dress.Look = { color = rgb(156, 154, 152), family = "granite_panel" }
	local eaveDark: Dress.Look = { color = rgb(48, 38, 34), material = METAL }
	local frameD: Dress.Look = { color = rgb(42, 46, 52), material = METAL }
	local glassSky = rgb(84, 126, 152)

	Dress.mass(F, "Body", -h, h, 3.78, TOP, 0, b.D, stone)
	finishGround(model, b, hasInt, doorU, stone, {
		{ u0 = -3.45, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.4, v0 = 0.08, v1 = 2.55 },
	}, 3.78)

	-- 1) 좌측(동) 흑색 프레임 청색 계단탑(v=3.8..10.3) + 1층 리세스 계단실 출입문·번호판 37
	weldedCurtain(F, "EastStair", -h + 1.05, 7.05, 0.04, 1.88, 6.4, 2, 5, frameD, glassSky)
	doorDetail(F, -h + 1.05, {
		width = 1.42,
		height = 2.42,
		wOff = w1F,
		frameCol = rgb(42, 46, 52),
		leafCol = rgb(62, 74, 82),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.06,
	})
	flushPlate(F, -3.72, w1F, "37", 1.88)

	-- 2) 1층 3구간 간판(생맥주 1,900원 / 수제 타코야끼 퓨전주점 타코로 안동정하점 / 데바사키 900원·수제 타코야키 800원)
	signBox(F, -4.6, 3.22, w1F + 0.08, 2.15, 1.02, rgb(124, 34, 38), rgb(242, 232, 214), {
		{ text = "생맥주", color = rgb(186, 34, 40), y = 0.28, sy = 0.34, thick = 0.025 },
		{ text = "1,900원", color = rgb(214, 108, 24), y = 0.72, sy = 0.44, thick = 0.03 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	signBox(F, -1.2, 3.22, w1F + 0.08, 4.35, 1.02, rgb(156, 34, 42), rgb(244, 240, 236), {
		{ text = "수제 타코야끼 퓨전주점", color = rgb(88, 36, 40), y = 0.18, sy = 0.2 },
		{
			text = "타코로",
			color = rgb(192, 30, 38),
			x = 0.42,
			y = 0.62,
			sx = 0.56,
			sy = 0.68,
			thick = 0.032,
		},
		{ text = "안동정하점", color = INK, x = 0.84, y = 0.72, sx = 0.28, sy = 0.26 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	signBox(F, 3.35, 3.22, w1F + 0.08, 4.45, 1.02, rgb(32, 24, 24), rgb(40, 28, 28), {
		{
			text = '<font color="#F6B82E">데바사키 900원</font>',
			color = rgb(246, 184, 46),
			y = 0.32,
			sy = 0.4,
			thick = 0.026,
		},
		{
			text = '<font color="#FCE068">수제 타코야키 800원</font>',
			color = rgb(252, 224, 104),
			y = 0.74,
			sy = 0.38,
			thick = 0.026,
		},
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })

	-- 3) 1층 이자카야 전면 유리·통과 출입문(doorU=2.8)·붉은 제등 6기·흰 화분 4·우측 배너
	shopGlass(F, -3.45, doorU - 0.95, 0.1, 2.52, 3, INK, rgb(56, 48, 46), hasInt)
	shopGlass(F, doorU + 0.95, h - 0.4, 0.1, 2.52, 1, INK, rgb(56, 48, 46), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.48,
		wOff = w1F,
		frameCol = INK,
		handleCol = rgb(198, 168, 92),
		matCol = rgb(44, 34, 34),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	paperLanternRow(F, -3.15, 5.05, 2.38, w1F + 0.24, 6)
	streetProps(F, {
		pots = {
			{ u = -1.45, w = 0.42, potCol = WHITE, leafCol = rgb(62, 102, 52), size = 0.85 },
			{ u = -0.58, w = 0.42, potCol = WHITE, leafCol = rgb(68, 108, 56), size = 0.9 },
			{ u = 0.3, w = 0.42, potCol = WHITE, leafCol = rgb(62, 102, 52), size = 0.85 },
			{ u = 1.12, w = 0.42, potCol = WHITE, leafCol = rgb(72, 112, 58), size = 0.9 },
		},
		aFrames = {
			{
				u = 5.15,
				w = 0.56,
				yaw = -12,
				boardCol = rgb(186, 40, 56),
				frameCol = WHITE,
				su = 0.52,
				sv = 1.12,
				labels = {
					{
						text = "수제 타코야키\n데바사키\n생맥주",
						color = WHITE,
						sy = 0.72,
						thick = 0.02,
					},
				},
			},
		},
	})

	-- 4) 2·3층 흑색 프레임 연속 5칸 청색 창 + 2층 콤팩트 분홍 '강남 스킨 & 바디' + 상단 갈색 처마
	sashWin(F, 1.0, 5.12, 8.2, 1.5, 0, rgb(42, 46, 52), glassSky, {
		cols = 5,
		rows = 2,
		sillCol = rgb(138, 136, 134),
		stainCol = rgb(110, 108, 106),
	})
	signBox(F, -0.7, 6.36, 0.07, 4.7, 0.64, rgb(186, 118, 142), rgb(218, 146, 168), {
		{ text = "강남 스킨 &amp; 바디", color = WHITE, sy = 0.7, thick = 0.024 },
	}, { depth = 0.14, trim = 0.03, lit = true, canvasH = 104 })
	sashWin(F, 1.0, 8.38, 8.35, 1.54, 0, rgb(42, 46, 52), glassSky, {
		cols = 5,
		rows = 2,
		sillCol = rgb(138, 136, 134),
		stainCol = rgb(110, 108, 106),
	})
	Dress.box(F, "RoofEave", 0, TOP + 0.18, 0.16, b.W + 0.36, 0.28, 0.48, eaveDark)
	sideWins({ L, R, B }, { 5.2, 8.3 }, rgb(42, 46, 52), glassSky)
	downpipe(R, -b.D * 0.5 + 0.5, 3.78, rgb(122, 126, 132), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.5, TOP - 0.1, rgb(122, 126, 132), { wOff = 0, vBot = 3.93 })
	acUnit(R, -b.D * 0.5 + 1.4, 2.35, wSide1F, { scale = 0.85 })
	Dress.parapet(b, TOP, 0.36, stone, rgb(48, 38, 34))
end

-- ── 18) 강남5길 36: MG새마을금고 · 필라테스 · 스킨아트 (회갈색 벽돌 3층 + 2·3층 영롱쌓기 스크린, doorAt=-0.8) ──
Gangnam5Remaining["강남5길 36"] = function(model: Model)
	local doorU = -0.8
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 11.2
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local darkBrick: Dress.Look = { color = rgb(108, 98, 92), family = "slate_stone" }
	local bandDark: Dress.Look = { color = rgb(62, 56, 54), material = METAL }
	local navyBank = rgb(24, 54, 114)
	local cyanBank = rgb(32, 118, 188)

	Dress.mass(F, "Body", -h, h, 4.2, TOP, 0, b.D, darkBrick)
	finishGround(model, b, hasInt, doorU, darkBrick, {
		{ u0 = -h + 0.5, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.45 },
		{ u0 = doorU + 0.95, u1 = 3.25, v0 = 0.08, v1 = 2.45 },
	}, 4.2)

	-- 1) 1층 새마을금고 남색/청색 파사드 + 상부 연도대상 현수막 + 우측 리세스 계단실 출입문
	shopGlass(F, -h + 0.5, doorU - 0.95, 0.1, 2.42, 2, navyBank, rgb(58, 78, 102), hasInt)
	shopGlass(F, doorU + 0.95, 3.25, 0.1, 2.42, 2, navyBank, rgb(58, 78, 102), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.26,
		wOff = w1F,
		frameCol = navyBank,
		handleCol = rgb(214, 218, 222),
		matCol = rgb(36, 54, 88),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	-- 남색 1층 캐노피 띠(doorDetail 상단 2.345 ~ MG새마을금고 하단 베젤 2.445 사이 무중첩 배치)
	Dress.box(
		F,
		"BankCanopy",
		-1.05,
		2.39,
		w1F + 0.28,
		8.8,
		0.08,
		0.56,
		{ color = rgb(22, 48, 102), material = METAL }
	)
	-- 좌측 남색 'MG새마을금고' + 우측 청록 '안동 | 강남지점'(무중첩 나란히 배치)
	signBox(F, -2.05, 2.94, w1F + 0.08, 6.45, 0.92, rgb(18, 42, 92), navyBank, {
		{ text = "MG새마을금고", color = WHITE, sy = 0.68, thick = 0.03 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 104 })
	signBox(F, 2.28, 2.94, w1F + 0.08, 2.02, 0.92, rgb(24, 92, 152), cyanBank, {
		{ text = "안동 | 강남지점", color = WHITE, sy = 0.56, thick = 0.02 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 104 })
	-- 상단 짙은 남색 수상 현수막(v=3.80)
	local awardLabels: { Dress.Label } = {
		{
			text = "2024 경북 새마을금고 경영평가 연도대상",
			color = rgb(198, 222, 248),
			y = 0.3,
			sy = 0.34,
		},
		{
			text = "뉴스타트 최우수상 수상",
			color = WHITE,
			y = 0.72,
			sy = 0.4,
			thick = 0.022,
		},
	}
	local awardPart = Dress.sign(
		F,
		-0.95,
		3.8,
		w1F + 0.04,
		8.55,
		0.68,
		rgb(20, 44, 94),
		awardLabels,
		{ lit = false }
	)
	awardPart.Size = V(8.55, 0.68, 0.04) * SPM
	awardPart.CFrame = F.cf * CFrame.new(V(-0.95, 3.8, w1F + 0.04) * SPM)
	fitSignCanvas(awardPart, 8.55, 0.68, awardLabels, 112)

	-- 우측 좁고 깊은 계단실 출입문(u=+4.65) + 번호판 36(기둥 우측 이격)
	Dress.box(
		F,
		"StairRecessFrame",
		4.65,
		2.05,
		w1F + 0.02,
		1.56,
		4.05,
		0.06,
		{ color = rgb(36, 34, 34) }
	)
	doorDetail(F, 4.65, {
		width = 1.34,
		height = 2.42,
		wOff = w1F + 0.03,
		frameCol = INK,
		leafCol = rgb(52, 60, 68),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.05,
	})
	flushPlate(F, h - 0.22, w1F, "36", 1.9)

	-- 2) 좌측 모서리 세로 돌출 'MG 새마을금고' + 2·3층 시그니처 영롱쌓기 벽돌 스크린 + 층간 띠
	rectBlade(F, -h + 0.14, 6.45, 0.54, 3.8, navyBank, {
		{ text = "MG\n새\n마\n을\n금\n고", color = WHITE, sy = 0.88, thick = 0.025 },
	}, { frameCol = rgb(18, 42, 92), lit = true, canvasH = 320 })
	Dress.box(F, "SlabBand2F", 0, 4.24, 0.08, b.W + 0.12, 0.16, 0.18, bandDark)
	Dress.box(F, "SlabBand3F", 0, 7.66, 0.08, b.W + 0.12, 0.16, 0.18, bandDark)

	breezeScreen(F, -0.95, 5.42, 0, 8.2, 1.72, rgb(104, 94, 88), 7, 16)
	-- 2층 중앙 벽돌 직접 부착 흰 3D '필라테스' + 원형 크림 포인트(Cylinder)
	local pDot = Dress.box(
		F,
		"PilatesDot",
		-3.08,
		6.86,
		0.05,
		0.06,
		0.56,
		0.56,
		{ color = rgb(232, 220, 198) }
	)
	pDot.Shape = Enum.PartType.Cylinder
	pDot.CFrame = F.cf * CFrame.new(V(-3.08, 6.86, 0.05) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
	directLetters(F, -0.65, 6.86, 0.06, 4.1, 0.82, {
		{ text = "필라테스", color = WHITE, sy = 0.74, stroke = INK, thick = 0.02 },
	}, { lit = true, canvasH = 104 })
	-- 2층 우측 3단 간판(스킨아트 / 분홍 필라테스 / 피부관리실, 전화번호 제외)
	signBox(F, 4.75, 7.05, 0.06, 1.68, 0.52, rgb(146, 134, 128), rgb(216, 206, 198), {
		{ text = "스킨아트", color = rgb(58, 44, 42), sy = 0.66, thick = 0.022 },
	}, { depth = 0.12, trim = 0.025, lit = true, canvasH = 96 })
	signBox(F, 4.75, 6.18, 0.06, 1.68, 0.88, rgb(172, 86, 108), rgb(212, 114, 136), {
		{ text = "필라테스", color = WHITE, sy = 0.64, thick = 0.022 },
	}, { depth = 0.12, trim = 0.025, lit = true, canvasH = 104 })
	signBox(F, 4.75, 5.14, 0.06, 1.68, 0.86, rgb(186, 184, 182), rgb(240, 238, 236), {
		{ text = "피부관리실", color = rgb(68, 62, 62), sy = 0.58, thick = 0.018 },
	}, { depth = 0.12, trim = 0.025, lit = false, canvasH = 104 })

	-- 3층 영롱쌓기 스크린 2구간 + 상부 리세스 창
	breezeScreen(F, -3.25, 9.15, 0, 3.45, 1.72, rgb(104, 94, 88), 7, 8)
	breezeScreen(F, 1.85, 9.15, 0, 3.45, 1.72, rgb(104, 94, 88), 7, 8)
	Dress.window(F, -0.7, 9.25, 1.35, 1.35, { frame = INK, glass = rgb(62, 74, 82), cols = 1 })
	Dress.window(F, 4.75, 9.25, 1.45, 1.35, { frame = INK, glass = rgb(62, 74, 82), cols = 1 })

	-- 동측(36↔34 사이) 0.85m 콘크리트 경계담장 + 전면 주차구획선(비충돌, doorU=-0.8 통과 보존)
	Dress.box(
		R,
		"EastGapDividerWall",
		-b.D * 0.5 - 0.85,
		0.425,
		wSide1F + 0.16,
		1.8,
		0.85,
		0.22,
		{ color = rgb(146, 142, 138), material = Enum.Material.Concrete },
		false
	)
	Dress.box(
		F,
		"ForecourtParkingLine",
		2.85,
		0.015,
		1.15,
		0.1,
		0.02,
		1.85,
		{ color = rgb(232, 232, 228) },
		false
	)
	sideWins({ L, R, B }, { 5.4, 9.0 }, INK, rgb(62, 74, 82))
	downpipe(R, -b.D * 0.5 + 0.55, 4.2, rgb(86, 82, 80), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(86, 82, 80), { wOff = 0, vBot = 4.35 })
	wallUtils(F, { wOff = w1F, cctv = { u = 3.55, v = 2.65, yaw = -18 } })
	Dress.parapet(b, TOP, 0.42, darkBrick, rgb(44, 42, 42))
end

-- ── 19) 강남5길 35: EDIYA COFFEE (갈회색 대형 타일 2·3층 + 1층 화강석 + 대형 2층 5칸 블루 커튼창) ──
Gangnam5Remaining["강남5길 35"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local darkTaupeTile: Dress.Look = { color = rgb(104, 88, 82), family = "tile_large" }
	local lowerGranite: Dress.Look = { color = rgb(156, 142, 138), family = "granite_panel" }
	local frameD: Dress.Look = { color = rgb(38, 42, 48), material = METAL }
	local ediyaNavy = rgb(24, 52, 114)
	local glassSky = rgb(84, 134, 166)

	-- 1) 2·3층 짙은 갈회색 대형 타일(타일 줄눈 용접) + 1층 우측 따뜻한 화강석(수동 줄눈 금지)
	Dress.mass(F, "BodyUpper", -h, h, 3.65, TOP, 0, b.D, darkTaupeTile)
	Dress.mass(F, "GroundCore", -h, h, 0, 3.65, 0, b.D, lowerGranite)
	wallJoints(F, -h + 2.1, h - 0.1, 3.7, TOP - 0.1, 0.68, 1.35, rgb(74, 62, 58), 0.012)

	-- 2) 좌측(동) 흑색 프레임 계단실 + 1층 리세스 현관(상단 간판 가림·판독불가 -> 정직한 무지 미색판)
	weldedCurtain(F, "EastStair", -h + 0.95, 6.85, 0.05, 1.75, 6.4, 2, 5, frameD, glassSky)
	doorDetail(F, -h + 0.95, {
		width = 1.48,
		height = 2.45,
		wOff = 0,
		frameCol = rgb(38, 42, 48),
		leafCol = rgb(58, 72, 82),
		walkable = false,
		double = true,
		noMat = true,
		stepH = 0.05,
	})
	-- 판독불가 좌측 계단실 상단 무지 간판(발명 금지)
	Dress.box(
		F,
		"BlankStairFascia",
		-h + 0.95,
		3.12,
		0.08,
		1.72,
		0.72,
		0.14,
		{ color = rgb(216, 214, 208) }
	)

	-- 3) 1층 좌측 EDIYA COFFEE (영문 간판 + 남색 어닝 + 따뜻한 카페 내부 + 입간판)
	shopGlass(F, -5.0, 0.65, 0.08, 2.52, 3, rgb(42, 40, 38), rgb(96, 84, 66), false, 0.04)
	Dress.box(
		F,
		"EdiyaWarmGlow",
		-2.2,
		2.4,
		0.12,
		5.4,
		0.07,
		0.03,
		{ color = rgb(255, 222, 166), material = Enum.Material.Neon },
		false
	)
	signBox(F, -2.2, 3.16, 0.09, 5.72, 0.92, rgb(18, 38, 86), ediyaNavy, {
		{ text = "EDIYA COFFEE", color = WHITE, sy = 0.7, thick = 0.03 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 104 })
	ribbedAwning(F, -2.2, 2.68, 5.65, 0.72, 0.3, rgb(22, 44, 96), rgb(38, 44, 54))
	local edVal = Dress.sign(F, -2.2, 2.25, 0.75, 4.6, 0.22, nil, {
		{ text = "EDIYA COFFEE", color = WHITE, sy = 0.72 },
	}, { lit = false })
	fitSignCanvas(edVal, 4.6, 0.22, { { text = "EDIYA COFFEE", color = WHITE, sy = 0.72 } }, 96)
	streetProps(F, {
		aFrames = {
			{
				u = -4.65,
				w = 0.56,
				yaw = 8,
				boardCol = WHITE,
				frameCol = rgb(164, 168, 174),
				su = 0.56,
				sv = 1.18,
				labels = {
					{ text = "EDIYA\nCOFFEE\nMENU", color = ediyaNavy, sy = 0.66, thick = 0.02 },
				},
			},
		},
	})

	-- 4) 1층 우측 공실 유리 상가(임대 포스터 2장 + 번호판 35)
	shopGlass(F, 1.05, h - 0.55, 0.08, 2.52, 3, rgb(48, 50, 54), rgb(64, 76, 84), false, 0.04)
	windowSticker(F, 2.65, 1.32, 0.14, 0.55, 0.72, rgb(244, 238, 224), {
		{ text = "임 대", color = rgb(192, 34, 42), sy = 0.64, thick = 0.025 },
	}, { lit = false, canvasH = 96 })
	windowSticker(F, 5.35, 1.32, 0.14, 0.68, 0.78, rgb(206, 42, 48), {
		{ text = "점포\n임대", color = WHITE, sy = 0.7, thick = 0.022 },
	}, { lit = false, canvasH = 104 })
	flushPlate(F, h - 0.25, 0, "35", 1.9)

	-- 5) 2층 좌측 대형 5칸 흑색 프레임 블루 커튼창 + 우측 흰 프레임 2칸 창 둘 + 3층 흰 프레임 3창
	Dress.window(F, -2.05, 5.28, 6.2, 1.85, {
		frame = rgb(40, 44, 50),
		glass = glassSky,
		cols = 5,
		rows = 2,
		sill = rgb(88, 76, 72),
	})
	sashWin(F, 2.7, 5.42, 1.85, 1.34, 0, WHITE, glassSky, { cols = 2, sillCol = rgb(88, 76, 72) })
	sashWin(F, 5.25, 5.42, 1.85, 1.34, 0, WHITE, glassSky, { cols = 2, sillCol = rgb(88, 76, 72) })
	sashWin(F, -3.75, 8.42, 1.55, 1.32, 0, WHITE, glassSky, { cols = 2, sillCol = rgb(88, 76, 72) })
	sashWin(F, -0.1, 8.42, 4.35, 1.32, 0, WHITE, glassSky, { cols = 3, sillCol = rgb(88, 76, 72) })
	sashWin(F, 5.1, 8.42, 1.38, 1.32, 0, WHITE, glassSky, { cols = 1, sillCol = rgb(88, 76, 72) })

	-- 6) 측면·후면 창 + 서측 골목 우수관·실외기·상부 청색 측면 돌출간판 + 경사 진입 연석 + 옥상 태양광 가대
	sideWins({ L, R, B }, { 5.3, 8.4 }, WHITE, glassSky)
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(92, 86, 84), { wOff = 0 })
	acUnit(R, -b.D * 0.5 + 2.6, 0.37, 0, { ground = true })
	-- 서측 골목 상부 청색 측면 돌출간판(PAIRS2/35 각도상 글자 판독불가 -> 정직한 무지 청색 돌출판+브래킷, 발명 금지)
	Dress.box(
		R,
		"AlleyBlueBlade",
		-b.D * 0.5 + 0.45,
		7.65,
		0.4,
		0.16,
		1.95,
		0.44,
		{ color = rgb(32, 68, 136), material = METAL }
	)
	safeWeld(R, {
		Dress.box(R, "AbArmT", -b.D * 0.5 + 0.45, 8.28, 0.1, 0.05, 0.05, 0.2, frameD),
		Dress.box(R, "AbArmB", -b.D * 0.5 + 0.45, 7.02, 0.1, 0.05, 0.05, 0.2, frameD),
	}, "AlleyBladeArms", frameD, false, false)
	Dress.box(
		R,
		"AlleyRampCurb",
		-b.D * 0.5 + 2.8,
		0.18,
		0.52,
		5.4,
		0.36,
		0.22,
		{ color = rgb(148, 146, 142), material = Enum.Material.Concrete },
		false
	)
	Dress.parapet(b, TOP, 0.36, darkTaupeTile, rgb(54, 48, 46))
	rooftopGear(b, TOP, {
		vents = { { u = -3.2, d = b.D * 0.65, h = 0.68 }, { u = 2.8, d = b.D * 0.68, h = 0.62 } },
	})
	-- 옥상 후퇴 경사 태양광 패널(g5r_b2_mid_real R2R 실측)
	local solar = Dress.box(
		F,
		"RoofSolarPanel",
		0.4,
		TOP + 0.95,
		-b.D * 0.56,
		5.6,
		0.08,
		2.2,
		{ color = rgb(36, 56, 88), material = METAL, reflect = 0.18 },
		false
	)
	solar.CFrame = F.cf
		* CFrame.new(V(0.4, TOP + 0.95, -b.D * 0.56) * SPM)
		* CFrame.Angles(0.32, 0, 0)
end

-- ── 20) 강남5길 34: 성모한의원 (음영 장미회색 화강석 3층 + 2연 백색 셔터 + 좌측 세로 돌출간판, doorAt=-0.5) ──
Gangnam5Remaining["강남5길 34"] = function(model: Model)
	local doorU = -0.5
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.3
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local warmStone: Dress.Look = { color = rgb(156, 140, 136), family = "granite_panel" }
	local roseCrimson = rgb(184, 52, 76)
	local glassMed = rgb(80, 108, 118)

	Dress.mass(F, "Body", -h, h, 3.78, TOP, 0, b.D, warmStone)
	finishGround(model, b, hasInt, doorU, warmStone, {
		{ u0 = doorU + 0.95, u1 = h - 0.35, v0 = 0.52, v1 = 2.42 },
	}, 3.78)

	-- 1) 1층 좌측 2연 백색 롤러셔터 + 번호판 34 + 안내판 + 중앙 원목 한의원 통과문 + 알루미늄 경사로
	shutterBox(F, -4.42, 2.52, w1F, 1.06, rgb(224, 226, 228), {
		closedDrop = 2.34,
		depth = 0.16,
		height = 0.24,
	})
	shutterBox(F, -2.48, 2.52, w1F, 1.6, rgb(224, 226, 228), {
		closedDrop = 2.34,
		depth = 0.16,
		height = 0.24,
	})
	flushPlate(F, -3.58, w1F, "34", 1.88)
	menuBoard(F, -2.42, 1.82, w1F + 0.11, 0.56, 0.42, roseCrimson, WHITE, {
		{ text = "진료안내\n평일·토요", color = roseCrimson, sy = 0.72 },
	}, { lit = false, canvasH = 96 })

	doorDetail(F, doorU, {
		width = 1.86,
		height = 2.4,
		wOff = w1F,
		frameCol = rgb(58, 38, 32),
		handleCol = rgb(196, 162, 86),
		stepH = 0,
		noMat = true,
		walkable = true,
		double = true,
	})
	-- 실버 알루미늄 출입 경사로(높이 0.07m <= 0.14m, CanCollide=false)
	local ramp = Dress.box(
		F,
		"EntryRamp",
		doorU,
		0.035,
		w1F + 0.44,
		1.82,
		0.07,
		0.84,
		{ color = rgb(192, 196, 202), material = METAL },
		false
	)
	ramp.CFrame = F.cf * CFrame.new(V(doorU, 0.035, w1F + 0.44) * SPM) * CFrame.Angles(0.06, 0, 0)

	-- 2) 1층 우측 남색 어닝 + 진료실 창 + 저상 목재 화단(LeafyGrass) + 테라코타 화분 3 + 화분대 2
	shopGlass(F, doorU + 0.95, h - 0.35, 0.54, 2.4, 2, INK, rgb(64, 76, 84), hasInt)
	ribbedAwning(F, 2.7, 2.66, 4.18, 0.65, 0.28, rgb(30, 46, 98), rgb(44, 50, 62))
	Dress.box(
		F,
		"ClinicPlanterBox",
		2.85,
		0.24,
		w1F + 0.32,
		3.55,
		0.48,
		0.46,
		{ color = rgb(88, 62, 46), family = "wood_slat" },
		false
	)
	Dress.box(
		F,
		"ClinicPlanterShrub",
		2.85,
		0.66,
		w1F + 0.32,
		3.4,
		0.44,
		0.42,
		{ color = rgb(62, 98, 48), material = Enum.Material.LeafyGrass },
		false
	)
	streetProps(F, {
		pots = {
			{ u = -4.65, w = 0.42, potCol = rgb(164, 96, 68), size = 0.78 },
			{ u = -3.95, w = 0.42, potCol = rgb(146, 88, 64), size = 0.72 },
			{ u = -3.3, w = 0.42, potCol = rgb(164, 96, 68), size = 0.75 },
		},
	})
	flowerUrn(F, -2.5, 2.0, rgb(124, 114, 108), rgb(224, 192, 48))
	flowerUrn(F, 3.6, 2.0, rgb(124, 114, 108), rgb(216, 152, 42))

	-- 3) 1층 장미빛 진홍 '성 모 한 의 원' 간판(천사·전화 제외) + 좌측 세로 돌출간판
	signBox(F, 0, 3.24, w1F + 0.08, b.W - 0.36, 1.02, rgb(144, 38, 58), roseCrimson, {
		{ text = "✿", color = rgb(248, 224, 232), x = 0.12, sx = 0.1, sy = 0.64 },
		{
			text = "성 모 한 의 원",
			color = WHITE,
			x = 0.56,
			sx = 0.76,
			sy = 0.7,
			thick = 0.03,
		},
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 104 })
	rectBlade(F, -h + 0.08, 5.45, 0.52, 3.2, rgb(186, 58, 72), {
		{ text = "성\n모\n한\n의\n원", color = WHITE, sy = 0.88, thick = 0.025 },
	}, { frameCol = rgb(142, 40, 54), lit = true, canvasH = 300 })

	-- 4) 2층 흑색 5칸 창 + 3층 흰색 6칸 미서기창 + 동측 노출벽 설비
	sashWin(F, 0, 5.3, b.W - 0.88, 1.5, 0, rgb(44, 46, 50), glassMed, {
		cols = 5,
		sillCol = rgb(138, 126, 122),
		stainCol = rgb(112, 100, 98),
	})
	sashWin(F, 0, 8.42, b.W - 0.88, 1.52, 0, WHITE, rgb(84, 126, 156), {
		cols = 6,
		sillCol = rgb(138, 126, 122),
		stainCol = rgb(112, 100, 98),
		innerCol = rgb(216, 220, 224),
	})
	sideWins({ L, R, B }, { 5.3, 8.4 }, WHITE, glassMed)
	downpipe(R, -b.D * 0.5 + 0.55, 3.78, rgb(126, 124, 122), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(126, 124, 122), { wOff = 0, vBot = 3.93 })
	acUnit(R, -b.D * 0.5 + 2.4, 0.37, wSide1F, { ground = true })
	gasMeterPipe(R, -b.D * 0.5 + 4.2, 6.8, rgb(222, 186, 46), { wOff = wSide1F })
	-- 동측 후면 0.85m 석재·콘크리트 마당 담장(PAIRS2/34 우측 실측)
	Dress.box(
		R,
		"EastYardWall",
		-b.D * 0.5 + 1.8,
		0.425,
		wSide1F + 1.25,
		3.2,
		0.85,
		0.24,
		{ color = rgb(144, 140, 134), family = "granite_panel" },
		false
	)
	Dress.parapet(b, TOP, 0.38, warmStone, rgb(52, 48, 48))
end

-- ── 21) 강남5길 31: 맛나면 돈 돼지 · 줌바 & 핏합 · 줌바댄스 (계단탑 우측/+u 정상 배치, doorAt=4.0) ──
Gangnam5Remaining["강남5길 31"] = function(model: Model)
	local doorU = 4.0
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 13.4
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local greyStone: Dress.Look = { color = rgb(154, 156, 160), family = "granite_panel" }
	local frameD: Dress.Look = { color = rgb(40, 44, 50), material = METAL }
	local glassSky = rgb(80, 124, 152)

	Dress.mass(F, "Body", -h, h, 3.98, TOP, 0, b.D, greyStone)
	finishGround(model, b, hasInt, doorU, greyStone, {
		{ u0 = -h + 0.45, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 5.05, v0 = 0.08, v1 = 2.55 },
	}, 3.98)

	-- 1) 우측(+u 서쪽, u=+5.45..+7.45) 실물 풀높이 흑색 프레임 청색 계단탑(Body v=3.98 상부 w=0.05 + 1층 트랜섬 w1F 밀착)
	weldedCurtain(F, "WestStair", h - 0.95, 8.51, 0.05, 1.72, 8.98, 2, 7, frameD, glassSky)
	weldedCurtain(F, "WestStair1F", h - 0.95, 3.24, w1F + 0.02, 1.64, 1.24, 2, 1, frameD, glassSky)
	doorDetail(F, h - 0.95, {
		width = 1.48,
		height = 2.42,
		wOff = w1F,
		frameCol = rgb(40, 44, 50),
		leafCol = rgb(58, 76, 90),
		walkable = false,
		double = true,
		noMat = true,
		stepH = 0.05,
	})
	flushPlate(F, 5.26, w1F, "31", 1.88)

	-- 2) 1층 고깃집 흑색 6칸 접이식 유리 + 통과문(doorU=4.0) + 유리 세로 캘리그래피·포스터
	shopGlass(F, -h + 0.45, doorU - 0.95, 0.1, 2.52, 5, INK, rgb(52, 46, 46), hasInt)
	shopGlass(F, doorU + 0.95, 5.05, 0.1, 2.52, 1, INK, rgb(52, 46, 46), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.48,
		wOff = w1F,
		frameCol = INK,
		handleCol = rgb(208, 212, 216),
		matCol = rgb(42, 40, 40),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	for _, cal in
		{
			{ u = -5.995, t = "국\n내\n산\n삼\n겹\n살" },
			{ u = -3.985, t = "숙\n성\n갈\n비\n살" },
			{ u = -1.975, t = "항\n정\n살\n가\n브\n리" },
		}
	do
		windowSticker(F, cal.u, 1.38, 0.18, 0.55, 1.48, nil, {
			{ text = cal.t, color = WHITE, sy = 0.86, stroke = INK, thick = 0.018 },
		}, { lit = false, canvasH = 220 })
	end
	menuBoard(F, 2.045, 1.32, 0.19, 1.55, 1.45, INK, rgb(42, 32, 32), {
		{ text = "맛나면\n돈 돼지", color = rgb(246, 214, 168), sy = 0.72, thick = 0.025 },
	}, { lit = false, canvasH = 128 })

	-- 3) 1층 흑백 대형 '맛나면 돈 돼지' 간판(좌·우 흑색 날개 + 중앙 백색 붓글씨 + 적색 '돈' 도장, 돼지 캐릭터 제외)
	local mainSpanU = -1.05
	signBox(F, -6.28, 3.3, w1F + 0.08, 1.4, 1.24, rgb(22, 24, 28), rgb(28, 30, 34), {
		{ text = "국내산\n암돼지", color = rgb(224, 216, 204), sy = 0.56 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	signBox(F, -1.55, 3.3, w1F + 0.08, 7.9, 1.24, INK, WHITE, {
		{ text = "맛나면", color = INK, x = 0.28, sx = 0.44, sy = 0.74, thick = 0.035 },
		{
			text = "돈",
			color = WHITE,
			x = 0.58,
			sx = 0.16,
			sy = 0.66,
			stroke = rgb(196, 36, 42),
			thick = 0.04,
		},
		{ text = "돼지", color = INK, x = 0.82, sx = 0.3, sy = 0.74, thick = 0.035 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	signBox(F, 3.68, 3.3, w1F + 0.08, 2.35, 1.24, rgb(22, 24, 28), rgb(28, 30, 34), {
		{
			text = "숯불구이\n전문점",
			color = rgb(244, 128, 114),
			y = 0.36,
			sy = 0.46,
			thick = 0.02,
		},
		{ text = "강남점", color = WHITE, y = 0.78, sy = 0.3 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })

	-- 4) 2층 4칸 댄스 창문 시트 + 2·3층 '줌바 & 핏합' + 3층 비대칭 흰 소형창 5개 + 4층 흑색 '줌바댄스' + 우측 세로 돌출간판
	Dress.window(F, mainSpanU, 5.2, 11.4, 1.42, { frame = WHITE, glass = glassSky, cols = 4 })
	local dItems: { { t: string, c: Color3 } } = {
		{ t = "줌바댄스", c = rgb(196, 42, 92) },
		{ t = "다이어트댄스", c = rgb(44, 72, 138) },
		{ t = "방송댄스", c = rgb(172, 48, 108) },
		{ t = "K-pop댄스", c = rgb(42, 62, 114) },
	}
	for idx, di in dItems do
		local du = (mainSpanU - 5.7) + 11.4 * (idx - 0.5) / 4
		windowSticker(F, du, 5.45, 0.15, 2.68, 0.78, rgb(242, 244, 246), {
			{ text = di.t, color = di.c, sy = 0.68, thick = 0.022 },
		}, { lit = false, canvasH = 104 })
	end

	signBox(F, mainSpanU, 6.72, 0.08, 11.4, 1.22, rgb(186, 188, 194), rgb(242, 244, 246), {
		{
			text = "줌바 &amp; 핏합",
			color = rgb(52, 46, 74),
			y = 0.4,
			sy = 0.64,
			thick = 0.032,
		},
		{
			text = "ZUMBA &amp; FITHOP 조이댄스핏",
			color = rgb(72, 76, 86),
			y = 0.84,
			sy = 0.22,
		},
	}, { depth = 0.16, trim = 0.04, lit = true, canvasH = 112 })

	-- 3층 비대칭 흰색 프레임 소형창 5개(PAIRS2/31 실측!)
	sashWin(F, -4.85, 8.95, 1.05, 0.52, 0, WHITE, glassSky, { cols = 1 })
	sashWin(F, -2.75, 8.75, 1.28, 1.12, 0, WHITE, glassSky, { cols = 2 })
	sashWin(F, -0.55, 8.98, 0.68, 0.62, 0, WHITE, glassSky, { cols = 1 })
	sashWin(F, 1.45, 8.75, 1.38, 1.12, 0, WHITE, glassSky, { cols = 2 })
	sashWin(F, 3.82, 8.75, 2.25, 1.12, 0, WHITE, glassSky, { cols = 3 })

	-- 4층 상단 흑색 '줌 바 댄 스' 현수막(전화번호·로고 제외)
	signBox(F, mainSpanU, 11.48, 0.09, 11.4, 1.48, rgb(24, 26, 30), rgb(34, 38, 44), {
		{ text = "줌 바 댄 스", color = rgb(184, 218, 122), sy = 0.72, thick = 0.032 },
	}, { depth = 0.18, trim = 0.04, lit = true, canvasH = 112 })

	-- 우측 세로 백색 돌출간판 '줌바 & 핏합' + 2층 우측 기둥 세로 안내판(Wall1F v=3.98 상부 Body w=0 밀착)
	rectBlade(F, 5.28, 9.55, 0.58, 4.2, rgb(242, 244, 246), {
		{ text = "줌\n바\n&amp;\n핏\n합", color = rgb(44, 48, 62), sy = 0.88, thick = 0.025 },
	}, { frameCol = rgb(134, 138, 146), lit = true, canvasH = 340 })
	signBox(F, 5.26, 5.15, 0.06, 0.72, 2.08, rgb(184, 188, 194), rgb(242, 244, 246), {
		{ text = "줌바\n핏합", color = rgb(172, 46, 86), sy = 0.72, thick = 0.02 },
	}, { depth = 0.1, trim = 0.025, lit = false, canvasH = 180 })

	-- 5) 동측 노출벽(L, 29번지 사이 골목) + 골목 노랑/검정 볼라드 2기 + 서·후면 창·설비
	sideWins({ L, R, B }, { 5.4, 8.7, 11.5 }, WHITE, glassSky)
	downpipe(L, b.D * 0.5 - 0.55, 3.98, rgb(124, 128, 134), { wOff = wSide1F })
	downpipe(L, b.D * 0.5 - 0.55, TOP - 0.1, rgb(124, 128, 134), { wOff = 0, vBot = 4.13 })
	acUnit(L, 2.4, 0.37, wSide1F, { ground = true })
	streetProps(L, {
		bollards = {
			{ u = b.D * 0.5 - 0.45, w = 0.65, col = rgb(226, 188, 36) },
			{ u = b.D * 0.5 - 1.15, w = 0.65, col = rgb(36, 38, 42) },
		},
	})
	Dress.parapet(b, TOP, 0.38, greyStone, rgb(52, 56, 62))
end

-- ── 22) 강남5길 29: 삼산회관 · 아라 (음영 화강석 3층 + 우측 진짜 원통 곡면 유리 계단탑 + 원목 창살) ──
Gangnam5Remaining["강남5길 29"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.6
	local stone: Dress.Look = { color = rgb(156, 146, 142), family = "granite_panel" }
	local glassSky = rgb(80, 128, 154)
	local woodLook: Dress.Look = { color = rgb(104, 72, 48), family = "wood_slat" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)

	-- 1) 우측(서) 시그니처 반원 원통형 청회색 유리 계단탑(Cylinder + 수평 흑색 강철 띠 7단) + 1층 '아라' 캐노피·짙은 녹색 문
	cylinderTurret(F, h - 1.15, 3.14, 10.52, 1.0, rgb(76, 128, 152), rgb(44, 48, 54), 7)
	signBox(F, h - 1.15, 2.74, 0.14, 2.15, 0.72, rgb(212, 210, 206), rgb(244, 242, 238), {
		{ text = "아라", color = rgb(38, 92, 56), sy = 0.72, thick = 0.028 },
	}, { depth = 0.24, trim = 0.035, lit = true, canvasH = 104 })
	doorDetail(F, h - 1.15, {
		width = 1.65,
		height = 2.25,
		wOff = 0.02,
		frameCol = rgb(30, 56, 44),
		leafCol = rgb(36, 68, 52),
		handleCol = rgb(196, 172, 108),
		solidLeaf = true,
		walkable = false,
		double = true,
		noMat = true,
		stepH = 0.06,
	})

	-- 2) 좌·중앙 1층 '삼산회관' 크림 간판 + 원목 창살·하부 원목 다도 패널 + 입간판 + 번호판 29
	shopGlass(F, -h + 0.3, 2.9, 0.78, 2.48, 4, rgb(88, 60, 42), rgb(72, 60, 50), false, 0.04)
	-- 하부 전통 원목 다도 패널(창틀 하부 v=0.04..0.76 무중첩 배치)
	Dress.box(F, "WoodDado", -1.15, 0.4, 0.06, 8.1, 0.72, 0.06, woodLook, false)
	windowSticker(F, 2.22, 1.52, 0.14, 0.65, 1.28, nil, {
		{ text = "삼\n산\n회\n관", color = WHITE, sy = 0.84, stroke = INK, thick = 0.02 },
	}, { lit = false, canvasH = 180 })
	signBox(F, -1.2, 3.24, 0.09, 8.35, 1.04, rgb(186, 184, 178), rgb(242, 240, 234), {
		{ text = "김치요리전문점", color = INK, x = 0.11, y = 0.18, sx = 0.2, sy = 0.18 },
		{
			text = "삼 산 회 관",
			color = rgb(30, 72, 154),
			x = 0.48,
			y = 0.54,
			sx = 0.68,
			sy = 0.7,
			thick = 0.032,
		},
		{ text = "(주)Tabakorea", color = INK, x = 0.88, y = 0.82, sx = 0.2, sy = 0.18 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 112 })
	flushPlate(F, 3.21, 0, "29", 1.85)
	streetProps(F, {
		aFrames = {
			{
				u = -4.65,
				w = 0.52,
				yaw = 10,
				boardCol = rgb(244, 236, 234),
				frameCol = rgb(176, 36, 42),
				su = 0.54,
				sv = 1.12,
				labels = {
					{
						text = "불오븐\n쭈꾸미",
						color = rgb(176, 34, 40),
						sy = 0.68,
						thick = 0.025,
					},
				},
			},
		},
	})

	-- 3) 2·3층 흰색 프레임 3칸 블루 미서기창 + 2층 흑색 트림 바 위 3D 녹색 '아 라' + 좌측 2단 돌출간판
	sashWin(F, -1.2, 5.25, 7.25, 1.5, 0, WHITE, glassSky, {
		cols = 3,
		sillCol = rgb(138, 130, 126),
		stainCol = rgb(112, 104, 100),
		innerCol = rgb(218, 222, 226),
	})
	Dress.box(
		F,
		"AraBlackBar",
		-1.2,
		6.26,
		0.06,
		7.35,
		0.24,
		0.1,
		{ color = rgb(34, 36, 40), material = METAL }
	)
	directLetters(F, -1.2, 6.72, 0.08, 3.0, 0.62, {
		{ text = "아 라", color = rgb(36, 122, 56), sy = 0.76, stroke = WHITE, thick = 0.016 },
	}, { lit = true, canvasH = 104 })
	sashWin(F, -1.2, 8.45, 7.25, 1.5, 0, WHITE, glassSky, {
		cols = 3,
		sillCol = rgb(138, 130, 126),
		stainCol = rgb(112, 104, 100),
		innerCol = rgb(218, 222, 226),
	})
	rectBlade(F, -h + 0.08, 4.65, 0.46, 2.15, rgb(30, 68, 146), {
		{ text = "삼\n산\n회\n관", color = WHITE, sy = 0.88, thick = 0.025 },
	}, { frameCol = rgb(22, 48, 106), lit = true, canvasH = 260 })
	rectBlade(F, -h + 0.08, 6.95, 0.46, 1.48, rgb(242, 240, 236), {
		{ text = "아\n라", color = rgb(36, 112, 56), sy = 0.82, thick = 0.025 },
	}, { frameCol = rgb(156, 154, 150), lit = true, canvasH = 180 })

	sideWins({ L, R, B }, { 5.3, 8.4 }, WHITE, glassSky)
	downpipe(L, b.D * 0.5 - 0.55, TOP - 0.1, rgb(124, 122, 120), { wOff = 0 })
	Dress.parapet(b, TOP, 0.38, stone, rgb(74, 72, 70))
end

-- ── 23) 강남5길 28: 모정 왕소금구이 (세로 골판 흑색 1층 고깃집 + 앞마당 석조 담장·베이지 파라솔 + 2층 후면, doorAt=-0.5) ──
Gangnam5Remaining["강남5길 28"] = function(model: Model)
	local doorU = -0.5
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 4.68
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local blackMetal: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local silverCap: Dress.Look = { color = rgb(188, 192, 196), material = METAL }
	local yardStone: Dress.Look = { color = rgb(142, 138, 132), family = "granite_panel" }

	-- 1) 1층 무광 흑색 본체 + 상단 세로 골판 파사드(수직 리브 용접) + 후면 2층 단차 매스
	Dress.mass(F, "UpperFascia", -h, h, 3.2, TOP, 0, b.D, blackMetal)
	Dress.mass(F, "RearUpper2F", -h + 0.5, 1.8, TOP, 6.85, 3.8, b.D, {
		color = rgb(62, 64, 68),
		family = "painted_concrete",
	})
	Dress.box(
		F,
		"RearUpperCap",
		-2.1,
		6.92,
		-(3.8 + b.D) * 0.5,
		h + 1.4,
		0.14,
		b.D - 3.6,
		blackMetal
	)
	-- 후면 2층 소형 창 2개
	local rearUpperF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -3.8) * SPM),
		width = b.W,
		parent = F.parent,
	}
	Dress.window(
		rearUpperF,
		-3.6,
		5.75,
		1.35,
		0.95,
		{ frame = INK, glass = rgb(62, 76, 84), cols = 2 }
	)
	Dress.window(
		rearUpperF,
		-0.4,
		5.75,
		1.35,
		0.95,
		{ frame = INK, glass = rgb(62, 76, 84), cols = 2 }
	)

	finishGround(model, b, hasInt, doorU, blackMetal, {
		{ u0 = -5.75, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.6 },
		{ u0 = doorU + 0.95, u1 = 5.8, v0 = 0.08, v1 = 2.6 },
	}, 3.2)

	-- 전면 상부 세로 골판 파사드 돌출 패널 + 수직 골판 리브 + 은회색 두겁 띠
	Dress.box(F, "FasciaPanel", 0, 3.94, w1F + 0.14, b.W + 0.12, 1.48, 0.28, blackMetal)
	wallJoints(F, -h + 0.1, h - 0.1, 3.24, 4.64, 0, 0.24, rgb(22, 24, 28), w1F + 0.286)
	Dress.box(F, "SilverRoofEdge", 0, 4.71, w1F + 0.16, b.W + 0.22, 0.08, 0.34, silverCap)
	-- 전면 어두운 돌출 처마 캐노피
	Dress.box(F, "FrontCanopy", 0, 2.74, w1F + 0.34, b.W + 0.08, 0.14, 0.68, blackMetal)

	-- 2) '모정 왕소금구이' 직접 부착 크림 붓글씨 + 상부 스포트라이트 4기 + 통과형 1층 유리·출입문(doorU=-0.5)
	directLetters(F, -0.25, 3.92, w1F + 0.305, 7.6, 1.06, {
		{ text = "모정 왕소금구이", color = rgb(240, 234, 222), sy = 0.68, thick = 0.03 },
	}, { lit = true, canvasH = 112 })
	wallUtils(F, {
		wOff = w1F + 0.28,
		lamps = {
			{ u = -3.2, v = 4.6, col = INK },
			{ u = -1.1, v = 4.6, col = INK },
			{ u = 1.0, v = 4.6, col = INK },
			{ u = 3.1, v = 4.6, col = INK },
		},
	})
	shopGlass(F, -5.75, doorU - 0.95, 0.1, 2.55, 3, INK, rgb(74, 62, 52), hasInt)
	shopGlass(F, doorU + 0.95, 5.8, 0.1, 2.55, 3, INK, rgb(74, 62, 52), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.5,
		wOff = w1F,
		frameCol = INK,
		handleCol = rgb(208, 212, 216),
		matCol = rgb(44, 42, 42),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	windowSticker(F, 1.34, 1.48, 0.18, 0.62, 0.32, nil, {
		{ text = "OPEN", color = WHITE, sy = 0.72, stroke = INK, thick = 0.022 },
	}, { lit = false, canvasH = 96 })
	flushPlate(F, -h + 0.32, w1F, "28", 1.88)

	-- 3) 앞마당 석조 담장(우측 u=+1.35..+6.45, doorU=-0.5 ±1.35m 완전 이격) + 좌측 대형 베이지 파라솔·야외 테이블
	Dress.box(F, "YardWallR", 3.9, 0.44, 1.65, 5.1, 0.88, 0.28, yardStone, true)
	Dress.box(F, "YardWallCapR", 3.9, 0.91, 1.65, 5.2, 0.07, 0.34, {
		color = rgb(166, 162, 156),
		family = "granite_panel",
	})
	for _, pu in { 1.42, 6.38 } do
		Dress.box(F, "YardPillarR", pu, 0.5, 1.65, 0.36, 1.0, 0.36, yardStone, true)
	end
	-- 좌측 앞마당 베이지 대형 파라솔(비충돌, doorU=-0.5 와 3.7m 이격) + 낮은 석재 경계석
	patioUmbrella(F, -4.25, 1.55, rgb(186, 172, 152))
	Dress.box(F, "YardCurbL", -4.45, 0.26, 1.65, 3.8, 0.52, 0.24, yardStone, false)
	streetProps(F, {
		cafeSets = {
			{ u = -4.25, w = 1.55, tableCol = rgb(108, 76, 52), chairCol = rgb(44, 46, 50) },
		},
		crates = {
			{ u = 2.35, w = 1.12, col = rgb(46, 98, 168), stack = 2 },
			{ u = 3.02, w = 1.12, col = rgb(186, 46, 48), stack = 2 },
		},
	})

	for _, sf in { L, R, B } do
		for _, k in { -0.25, 0.25 } do
			Dress.window(
				sf,
				sf.width * k,
				1.75,
				1.35,
				1.2,
				{ frame = INK, glass = rgb(62, 74, 80), cols = 2, w = wSide1F }
			)
		end
	end
	downpipe(R, -b.D * 0.5 + 0.45, 3.2, rgb(54, 56, 60), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.45, TOP - 0.1, rgb(54, 56, 60), { wOff = 0, vBot = 3.35 })
	Dress.parapet(b, TOP, 0.26, blackMetal, rgb(28, 30, 34))
	rooftopGear(b, TOP, {
		vents = {
			{ u = 2.8, d = b.D * 0.55, h = 0.85, r = 0.18 },
			{ u = 4.2, d = b.D * 0.65, h = 0.78 },
		},
	})
end

-- ── 24) 강남5길 26: 나무그늘 · 강남서점 · kt (음영 분홍회색 화강석 3층 + 3층 흰 난간 + 6칸 흰 미서기창) ──
Gangnam5Remaining["강남5길 26"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local mauveStone: Dress.Look = { color = rgb(156, 146, 144), family = "granite_panel" }
	local sideConcrete: Dress.Look = { color = rgb(146, 146, 144), family = "painted_concrete" }
	local glassMed = rgb(78, 112, 122)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, mauveStone)
	-- 서측(L, 28번지 앞마당에서 전면 노출) 회색 미장 외벽 + 비대칭 2·3층 어두운 창·우수관
	Dress.box(L, "WestConcreteClad", 0, TOP * 0.5, 0.02, b.D, TOP, 0.04, sideConcrete)
	for _, lv in { 5.3, 8.4 } do
		Dress.window(
			L,
			3.8,
			lv,
			1.35,
			1.25,
			{ frame = rgb(48, 52, 56), glass = glassMed, cols = 2, w = 0.04 }
		)
		Dress.window(
			L,
			0.2,
			lv,
			0.95,
			1.65,
			{ frame = rgb(48, 52, 56), glass = glassMed, cols = 1, w = 0.04 }
		)
		Dress.window(
			L,
			-3.4,
			lv,
			1.35,
			1.25,
			{ frame = rgb(48, 52, 56), glass = glassMed, cols = 2, w = 0.04 }
		)
	end
	downpipe(L, b.D * 0.5 - 0.55, TOP - 0.1, rgb(116, 118, 122), { wOff = 0.04 })

	-- 1) 1층 3분할 점포: 좌 '나무그늘'(리세스 계단·점포문) + 중앙 '강남서점'(내부 간판) + 우 'kt'(오렌지 포인트·부분 시트)
	-- 좌측 리세스 계단·점포 출입부(번호판 26 과 무중첩 이격)
	Dress.box(F, "LeftRecessBack", -4.25, 1.35, 0.02, 1.8, 2.65, 0.04, { color = rgb(36, 34, 34) })
	doorDetail(F, -4.25, {
		width = 1.44,
		height = 2.42,
		wOff = 0.03,
		frameCol = INK,
		leafCol = rgb(52, 58, 64),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.05,
	})
	flushPlate(F, -5.38, 0, "26", 1.88)

	shopGlass(F, -3.08, 1.35, 0.08, 2.52, 3, INK, rgb(58, 64, 70), false, 0.04)
	-- 강남서점 유리 안쪽 조명 간판 힌트(2번 창칸 중앙 정렬)
	windowSticker(F, -0.865, 2.12, 0.14, 1.32, 0.36, rgb(32, 46, 74), {
		{ text = "강남서점", color = rgb(212, 232, 250), sy = 0.72 },
	}, { lit = false, canvasH = 96 })
	shopGlass(F, 1.55, h - 0.25, 0.08, 2.52, 2, INK, rgb(64, 78, 86), false, 0.04)
	-- kt 매장 부분 불투명 하부 패널 + 유리 상단 '우리동네' 시트지
	Dress.box(
		F,
		"KtFrostedLower",
		2.55,
		0.68,
		0.12,
		1.85,
		1.15,
		0.025,
		{ color = rgb(224, 226, 228) },
		false
	)
	windowSticker(F, 2.55, 2.18, 0.14, 1.35, 0.32, nil, {
		{ text = "우리동네", color = WHITE, sy = 0.7, stroke = INK, thick = 0.018 },
	}, { lit = false, canvasH = 96 })

	-- 1층 3개 간판(전화번호·통신사 로고 제외)
	signBox(F, -4.35, 3.22, 0.09, 2.25, 0.96, rgb(134, 130, 82), rgb(174, 168, 108), {
		{ text = "나무그늘", color = rgb(38, 62, 34), sy = 0.68, thick = 0.028 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 104 })
	signBox(F, -0.88, 3.22, 0.09, 4.48, 0.96, rgb(136, 112, 124), rgb(174, 146, 158), {
		{ text = "강남서점", color = WHITE, sy = 0.7, thick = 0.03 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 104 })
	signBox(F, 3.5, 3.22, 0.09, 4.02, 0.96, rgb(32, 34, 38), rgb(44, 46, 52), {
		{ text = "▪", color = rgb(224, 118, 42), x = 0.22, sx = 0.12, sy = 0.56 },
		{ text = "kt", color = WHITE, x = 0.56, sx = 0.44, sy = 0.72, thick = 0.032 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 104 })

	-- 2) 2·3층 흰색 프레임 6칸 미서기창 + 3층 중앙 흰색 철제 안전난간(PAIRS2/26 실측!)
	sashWin(F, 0, 5.35, b.W - 0.75, 1.5, 0, WHITE, glassMed, {
		cols = 6,
		sillCol = rgb(138, 130, 128),
		stainCol = rgb(112, 104, 102),
		innerCol = rgb(216, 220, 224),
	})
	sashWin(F, 0, 8.45, b.W - 0.75, 1.5, 0, WHITE, glassMed, {
		cols = 6,
		sillCol = rgb(138, 130, 128),
		stainCol = rgb(112, 104, 102),
		innerCol = rgb(216, 220, 224),
	})
	weldRail(F, -0.65, 7.68, 4.4, 0.68, WHITE, 0.14, "Rail3F", false)

	-- 3) 전면 화분 3개 + 보도 화분대 + 후·동면 창
	streetProps(F, {
		pots = {
			{ u = -5.1, w = 0.45, potCol = rgb(154, 102, 74), size = 0.8 },
			{ u = 1.55, w = 0.45, potCol = WHITE, size = 0.85 },
			{ u = 4.95, w = 0.45, potCol = rgb(136, 134, 130), size = 0.85 },
		},
	})
	flowerUrn(F, -3.2, 2.0, rgb(124, 114, 108), rgb(222, 152, 42))
	sideWins({ R, B }, { 5.3, 8.4 }, WHITE, glassMed)
	Dress.parapet(b, TOP, 0.36, mauveStone, rgb(68, 66, 68))
end

-- ── 25) 강남5길 25: 숯송이구이 (전면 개방 목재 퍼걸러 테라스·비닐 방풍·장작더미 + 2층 후퇴 주택부) ──
Gangnam5Remaining["강남5길 25"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W * 0.5
	local darkHall: Dress.Look = { color = rgb(40, 42, 46), family = "metal_panel" }
	local woodLook: Dress.Look = { color = rgb(138, 96, 62), family = "wood_slat" }
	local stucco2F: Dress.Look = { color = rgb(184, 184, 180), family = "painted_concrete" }
	local redCrown: Dress.Look = { color = rgb(116, 46, 48), material = METAL }

	-- 1) 1층 후면 주방·홀(d=3.1..b.D, v=0..3.6) + 2층 후퇴 주택(d=3.6..b.D, v=3.6..6.85) + 적갈색 루버 크라운
	Dress.mass(F, "Hall1F", -h, h, 0, 3.6, 3.1, b.D, darkHall)
	Dress.mass(F, "Upper2F", -h + 0.3, h - 0.3, 3.6, 6.85, 3.6, b.D, stucco2F)
	local upper2F: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -3.6) * SPM),
		width = b.W - 0.6,
		parent = F.parent,
	}
	for _, wu in { -3.2, 0.15, 3.45 } do
		sashWin(upper2F, wu, 4.92, 1.85, 1.25, 0, WHITE, rgb(82, 108, 118), { cols = 2 })
	end
	Dress.box(upper2F, "CrownBack", 0, 6.45, 0.04, b.W - 0.5, 0.82, 0.12, redCrown)
	weldedRail(upper2F, "CrownLouver", 0, 6.08, 0.12, b.W - 0.55, 0.74, 5, {
		color = rgb(138, 56, 56),
		material = METAL,
	}, true)

	-- 2) 전면 개방 목재 퍼걸러 테라스(d=0..3.1): 경사 목재 지붕 + 목재 기둥 5 + 좌측 반투명 비닐 방풍막 + 우측 인조잔디·장작더미
	local roofSlab =
		Dress.box(F, "PergolaRoof", 0, 2.74, -1.55, b.W - 0.12, 0.14, 3.32, woodLook, true)
	roofSlab.CFrame = F.cf * CFrame.new(V(0, 2.74, -1.55) * SPM) * CFrame.Angles(0.08, 0, 0)
	local postPieces: { BasePart } = {
		Dress.box(F, "PgBeam", 0, 2.58, -0.1, b.W - 0.16, 0.14, 0.14, woodLook),
	}
	for _, pu in { -5.25, -2.6, 0.0, 2.05, 5.25 } do
		table.insert(postPieces, Dress.box(F, "PgPost", pu, 1.3, -0.1, 0.12, 2.6, 0.12, woodLook))
	end
	safeWeld(F, postPieces, "PergolaFrame", woodLook, false, true)

	-- 좌측 70% 반투명 겨울 방풍 비닐막(내부 테이블 실루엣)
	local vinyl = Dress.box(F, "VinylWindbreak", -1.65, 1.32, -0.12, 7.25, 2.48, 0.03, {
		color = rgb(168, 184, 194),
		material = Enum.Material.Glass,
	}, false)
	vinyl.Transparency = 0.56
	vinyl.CastShadow = false
	Dress.box(
		F,
		"VinylBaseCurb",
		-1.65,
		0.12,
		-0.12,
		7.25,
		0.24,
		0.08,
		{ color = rgb(146, 144, 140) },
		false
	)

	-- 우측 30% 인조잔디 바닥 + 원목 출입문·내부 '숯송이' 명패 + 참나무 장작더미
	Dress.box(
		F,
		"GreenTurfPorch",
		3.65,
		0.03,
		-1.55,
		3.65,
		0.06,
		3.1,
		{ color = rgb(68, 108, 52), material = Enum.Material.Grass },
		false
	)
	local hallFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -3.1) * SPM),
		width = b.W,
		parent = F.parent,
	}
	doorDetail(hallFace, 2.75, {
		width = 1.48,
		height = 2.38,
		wOff = 0.02,
		frameCol = rgb(124, 82, 48),
		leafCol = rgb(86, 62, 44),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.05,
	})
	signBox(hallFace, 2.75, 2.15, 0.06, 1.32, 0.36, rgb(76, 50, 32), rgb(118, 78, 46), {
		{ text = "숯송이", color = rgb(252, 232, 186), sy = 0.72, thick = 0.02 },
	}, { depth = 0.08, trim = 0.02, lit = true, canvasH = 96 })
	-- 우측 참나무 장작 더미(용접)
	local logLook: Dress.Look = { color = rgb(122, 86, 54), family = "wood_slat" }
	local logPieces: { BasePart } = {}
	for row = 0, 4 do
		for col = 0, 2 do
			table.insert(
				logPieces,
				Dress.box(
					F,
					"FwLog",
					4.45 + col * 0.32,
					0.14 + row * 0.19,
					-0.65,
					0.28,
					0.16,
					0.85,
					logLook
				)
			)
		end
	end
	safeWeld(F, logPieces, "FirewoodStack", logLook, false, true)
	streetProps(F, {
		aFrames = {
			{
				u = 1.95,
				w = 0.45,
				yaw = -8,
				boardCol = rgb(72, 48, 34),
				frameCol = rgb(138, 96, 62),
				su = 0.48,
				sv = 0.88,
				labels = {
					{
						text = "숯송이구이\n갈매기·막창",
						color = rgb(250, 232, 190),
						sy = 0.68,
					},
				},
			},
		},
	})

	-- 3) 1층 처마 위 지지보 + 3구간 간판('갈매기살 | 막창' / '숯송이구이' / '예약문의', 전화 제외) + 스테인리스 연도
	Dress.box(F, "SignMountBar", 0.05, 2.71, 0.04, 10.4, 0.16, 0.16, {
		color = rgb(34, 36, 40),
		material = METAL,
	})
	signBox(F, -3.95, 3.32, 0.09, 2.32, 1.02, rgb(96, 28, 34), rgb(134, 42, 48), {
		{ text = "갈매기살\n막창", color = WHITE, sy = 0.68, thick = 0.022 },
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 112 })
	signBox(F, 0.15, 3.32, 0.09, 5.62, 1.02, rgb(24, 24, 28), rgb(34, 32, 36), {
		{ text = "숯송이구이", color = rgb(246, 234, 212), sy = 0.72, thick = 0.032 },
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 112 })
	-- 우측 버건디 '예약문의' 간판(실물 표기 유지, 전화번호 제외)
	signBox(F, 4.15, 3.32, 0.09, 2.15, 1.02, rgb(96, 28, 34), rgb(134, 42, 48), {
		{ text = "예약문의", color = WHITE, sy = 0.56, thick = 0.022 },
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 112 })
	local chimney = Dress.box(
		F,
		"GrillChimney",
		-2.42,
		3.85,
		-0.42,
		2.2,
		0.22,
		0.22,
		{ color = rgb(164, 168, 174), material = METAL }
	)
	chimney.Shape = Enum.PartType.Cylinder
	chimney.CFrame = F.cf
		* CFrame.new(V(-2.42, 3.85, -0.42) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	flushPlate(F, 5.25, -0.04, "25", 1.88)
	-- 1층 후면 홀(d=3.1..b.D) 및 2층 후퇴 주택부(d=3.6..b.D) 측·후면 실측 창(개방 퍼걸러 구간 제외)
	for _, lu in { -2.4, -0.2 } do
		Dress.window(L, lu, 1.75, 1.35, 1.2, { frame = INK, glass = rgb(62, 74, 80), cols = 2 })
	end
	for _, ru in { 0.2, 2.4 } do
		Dress.window(R, ru, 1.75, 1.35, 1.2, { frame = INK, glass = rgb(62, 74, 80), cols = 2 })
	end
	for _, bu in { -2.6, 2.6 } do
		Dress.window(B, bu, 1.75, 1.35, 1.2, { frame = INK, glass = rgb(62, 74, 80), cols = 2 })
		Dress.window(
			B,
			bu,
			4.92,
			1.45,
			1.15,
			{ frame = WHITE, glass = rgb(82, 108, 118), cols = 2 }
		)
	end
	Dress.window(
		L,
		-1.6,
		4.92,
		1.45,
		1.15,
		{ frame = WHITE, glass = rgb(82, 108, 118), cols = 2, w = -0.3 }
	)
	Dress.window(
		R,
		1.6,
		4.92,
		1.45,
		1.15,
		{ frame = WHITE, glass = rgb(82, 108, 118), cols = 2, w = -0.3 }
	)
end

-- ── 26) 강남5길 20-26: 부성빌딩 (변호사 윤수빈·법무법인 태유·변호사 김지혜·시온산성교회, 5층 doorAt=-7.2) ──
Gangnam5Remaining["강남5길 20-26"] = function(model: Model)
	local doorU = -7.2
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 16.5
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	-- 음영 실측 화강석(수동 줄눈 금지) + 우측 따뜻한 갈적색 화강석 띠
	local puttyStone: Dress.Look = { color = rgb(162, 154, 144), family = "granite_panel" }
	local warmStone: Dress.Look = { color = rgb(168, 160, 150), family = "granite_panel" }
	local brownBand: Dress.Look = { color = rgb(122, 86, 74), family = "granite_panel" }
	local frameD: Dress.Look = { color = rgb(40, 46, 52), material = METAL }
	local glassSky = rgb(78, 128, 166)

	Dress.mass(F, "BodyL", -h, 1.4, 4.05, TOP, 0, b.D, puttyStone)
	Dress.mass(F, "BodyR", 1.4, h, 4.05, TOP, 0, b.D, warmStone)
	finishGround(model, b, hasInt, doorU, puttyStone, {
		{ u0 = -12.35, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = -3.6, v0 = 0.08, v1 = 2.55 },
	}, 4.05)

	-- 1) 좌측 베이(u = -13.4..-3.4, 통과문 doorU=-7.2 보존): 도장·복사 / 변호사 윤수빈 / 법무법인 태유
	shopGlass(F, -12.35, doorU - 0.95, 0.1, 2.52, 2, INK, rgb(64, 72, 78), hasInt)
	shopGlass(F, doorU + 0.95, -3.6, 0.1, 2.52, 2, INK, rgb(64, 72, 78), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.48,
		wOff = w1F,
		frameCol = INK,
		handleCol = rgb(208, 212, 216),
		matCol = rgb(44, 46, 50),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	windowSticker(F, -11.3, 1.38, 0.18, 1.15, 0.92, rgb(242, 240, 236), {
		{ text = "도장\n복사", color = rgb(186, 36, 42), sy = 0.72, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, -4.26, 1.38, 0.18, 1.15, 0.92, rgb(32, 46, 86), {
		{ text = "태유", color = WHITE, sy = 0.68, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	acUnit(F, -12.85, 0.347, w1F, { ground = true, scale = 0.92, doubleStack = true })

	signBox(F, -8.4, 3.18, w1F + 0.08, 9.2, 0.88, rgb(188, 186, 182), rgb(240, 238, 236), {
		{ text = "도장 · 복사 · 법률사무소", color = INK, sy = 0.62, thick = 0.025 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 104 })
	sashWin(
		F,
		-8.4,
		5.15,
		8.4,
		1.48,
		0,
		rgb(44, 48, 54),
		glassSky,
		{ cols = 4, sillCol = rgb(142, 136, 128) }
	)
	windowSticker(F, -8.4, 5.15, 0.15, 7.6, 0.92, rgb(64, 118, 86), {
		{ text = "변호사 윤수빈 법률사무소", color = WHITE, sy = 0.66, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	signBox(F, -8.4, 6.48, 0.08, 8.6, 1.06, rgb(74, 32, 92), rgb(98, 44, 118), {
		{ text = "변호사 윤수빈", color = WHITE, sy = 0.7, thick = 0.03 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	sashWin(F, -8.4, 8.38, 8.4, 1.48, 0, rgb(44, 48, 54), rgb(68, 82, 92), { cols = 4 })
	signBox(F, -8.4, 9.88, 0.09, 8.6, 1.18, rgb(24, 26, 30), rgb(34, 36, 42), {
		{
			text = "법무법인 태유",
			color = WHITE,
			x = 0.4,
			sx = 0.62,
			sy = 0.68,
			thick = 0.032,
		},
		{
			text = "민사·형사\n가사·행정",
			color = rgb(206, 212, 222),
			x = 0.84,
			sx = 0.24,
			sy = 0.66,
		},
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 112 })
	sashWin(F, -8.4, 11.95, 8.4, 1.48, 0, rgb(44, 48, 54), rgb(68, 82, 92), { cols = 4 })
	sashWin(F, -8.4, 14.65, 8.4, 1.48, 0, rgb(44, 48, 54), rgb(68, 82, 92), { cols = 4 })

	-- 2) 중앙 로비·청록 계단탑(u = -3.4..+1.4, 흑색 프레임!) + 3D 금속 '부성빌딩' + '점포임대 5층·4층'
	weldedCurtain(F, "CenterLobby", -1.0, 10.2, 0.05, 4.4, 12.2, 3, 7, frameD, rgb(78, 128, 124))
	directLetters(F, -1.0, 3.3, w1F + 0.03, 3.6, 0.62, {
		{
			text = "부성빌딩",
			color = rgb(44, 42, 42),
			sy = 0.76,
			stroke = WHITE,
			thick = 0.015,
		},
	}, { lit = true, canvasH = 104 })
	doorDetail(F, -1.0, {
		width = 2.45,
		height = 2.55,
		wOff = w1F,
		frameCol = INK,
		leafCol = rgb(52, 64, 72),
		walkable = false,
		double = true,
		noMat = true,
		stepH = 0.06,
	})
	signBox(F, -1.0, 5.75, 0.12, 1.95, 2.15, rgb(176, 36, 44), rgb(246, 242, 242), {
		{ text = "점포임대", color = rgb(196, 32, 42), y = 0.3, sy = 0.38, thick = 0.025 },
		{ text = "5층 · 4층", color = INK, y = 0.72, sy = 0.34, thick = 0.022 },
	}, { depth = 0.08, trim = 0.025, lit = false, canvasH = 160 })
	menuBoard(F, -2.65, 1.42, w1F + 0.02, 0.56, 1.45, rgb(164, 42, 58), WHITE, {
		{ text = "법무법인\n태유\n윤수빈", color = INK, sy = 0.74 },
	}, { lit = false, canvasH = 128 })
	menuBoard(F, 0.75, 1.42, w1F + 0.02, 0.62, 1.45, rgb(36, 52, 92), WHITE, {
		{ text = "변호사\n김지혜\n시온교회", color = INK, sy = 0.74 },
	}, { lit = false, canvasH = 128 })
	flushPlate(F, -3.26, w1F, "20-26", 1.9)

	-- 3) 우측 베이(u = +1.4..+13.4, PAIRS2/20-26 정면!): 선명한 노랑 '변호사 김지혜' + 분할 2층 창 + '시온산성교회'
	shopGlass(F, 2.25, 12.85, 0.24, 2.65, 5, INK, rgb(76, 62, 48), false, w1F + 0.02)
	-- 2단 콘크리트 진입 계단(비충돌, 우측 비통과 구간)
	Dress.box(F, "LawSteps", 7.55, 0.12, w1F + 0.38, 10.6, 0.24, 0.72, {
		color = rgb(154, 150, 144),
		family = "granite_panel",
	}, false)
	for _, pu in { 5.43, 9.67 } do
		windowSticker(F, pu, 1.38, w1F + 0.1, 1.45, 0.72, rgb(34, 32, 34), {
			{
				text = "변호사 김지혜\n법률사무소",
				color = WHITE,
				sy = 0.74,
				thick = 0.018,
			},
		}, { lit = false, solidGlass = true, canvasH = 112 })
	end
	-- 선명한 노랑 1층 간판('변호사 김지혜 법률사무소', 좌측 세로배너 u=1.75 ±0.46=[1.29,2.21] 와 무중첩 이격!)
	signBox(F, 7.75, 3.42, w1F + 0.09, 10.8, 1.12, rgb(198, 172, 32), rgb(242, 212, 42), {
		{
			text = "변호사 김지혜",
			color = INK,
			x = 0.42,
			sx = 0.66,
			sy = 0.72,
			thick = 0.035,
		},
		{
			text = "법률사무소",
			color = rgb(44, 42, 40),
			x = 0.86,
			sx = 0.24,
			sy = 0.38,
			thick = 0.022,
		},
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 112 })
	-- 좌측 기둥 노란 세로 배너('변호사 김지혜', Wall1F v=4.05 상부만 기둥 백킹 배치로 Z-파이팅 방지)
	Dress.box(F, "LawPillarBack", 1.75, 4.425, 0.07, 0.96, 0.75, 0.14, warmStone)
	signBox(F, 1.75, 2.68, 0.2, 0.86, 4.1, rgb(198, 172, 32), rgb(242, 212, 42), {
		{ text = "변\n호\n사\n김\n지\n혜", color = INK, sy = 0.88, thick = 0.028 },
	}, { depth = 0.12, trim = 0.03, lit = true, canvasH = 340 })

	-- 우측 갈색 화강석 수평 띠 3단
	for _, lv in { 6.55, 10.2, 13.4 } do
		Dress.box(F, "BrownBand", 7.4, lv, 0.06, 11.9, 0.44, 0.12, brownBand)
	end
	-- 2층 2개 분할 창(PAIRS2/20-26 실측: 좌 3칸 + 화강석 기둥 + 우 2칸!)
	sashWin(F, 4.85, 5.28, 4.35, 1.5, 0, WHITE, glassSky, {
		cols = 3,
		sillCol = rgb(142, 136, 128),
		innerCol = rgb(214, 218, 222),
	})
	sashWin(F, 10.65, 5.28, 3.05, 1.5, 0, WHITE, glassSky, {
		cols = 2,
		sillCol = rgb(142, 136, 128),
		innerCol = rgb(214, 218, 222),
	})
	-- 3층 짙은 남색 '시온산성교회' 간판(크림골드 글자, 100% 판독 보장!)
	signBox(F, 7.4, 8.05, 0.09, 10.2, 1.18, rgb(22, 28, 42), rgb(30, 40, 56), {
		{
			text = "대한예수교\n장로회",
			color = rgb(214, 220, 230),
			x = 0.12,
			sx = 0.18,
			sy = 0.56,
		},
		{
			text = "시온산성교회",
			color = rgb(246, 224, 126),
			x = 0.58,
			y = 0.46,
			sx = 0.72,
			sy = 0.7,
			thick = 0.032,
		},
		{
			text = "ZION SAN SUNG CHURCH",
			color = rgb(206, 212, 222),
			x = 0.58,
			y = 0.88,
			sx = 0.44,
			sy = 0.16,
		},
	}, { depth = 0.18, trim = 0.04, lit = true, canvasH = 112 })
	sashWin(F, 7.4, 11.75, 10.6, 1.5, 0, rgb(44, 48, 54), rgb(68, 82, 92), { cols = 5 })
	sashWin(F, 7.4, 14.65, 10.6, 1.5, 0, rgb(44, 48, 54), rgb(68, 82, 92), { cols = 5 })

	sideWins({ L, R, B }, { 5.2, 8.4, 11.7, 14.6 }, rgb(44, 48, 54), rgb(68, 82, 92))
	-- 남측(R, 20-20 사이 골목, PAIRS2/20-26 우측 실측!) 2·3층 캔틸레버 복도 슬래브 + 골목 경계담장
	for _, slV in { 4.1, 7.3, 10.5 } do
		Dress.box(
			R,
			"SouthCorridorSlab",
			-b.D * 0.5 + 3.8,
			slV,
			0.45,
			7.2,
			0.24,
			0.88,
			puttyStone,
			false
		)
	end
	Dress.box(
		R,
		"SouthAlleyWall",
		-b.D * 0.5 + 1.8,
		0.425,
		wSide1F + 0.85,
		3.4,
		0.85,
		0.22,
		{ color = rgb(154, 148, 140), family = "granite_panel" },
		false
	)
	downpipe(R, -b.D * 0.5 + 0.55, 4.05, rgb(124, 120, 116), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(124, 120, 116), { wOff = 0, vBot = 4.2 })
	Dress.parapet(b, TOP, 0.42, warmStone, rgb(60, 64, 70))
end

-- ── 27) 강남5길 20-20: 지엔빌딩 (변호사 이상호 · 대한법률구조공단 · ABC 당구클럽 3F + 좌 경사로 + 우 20-20 큐브) ──
Gangnam5Remaining["강남5길 20-20"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 13.8
	local darkSlate: Dress.Look = { color = rgb(96, 94, 92), family = "slate_stone" }
	local roughDark1F: Dress.Look = { color = rgb(106, 104, 102), family = "slate_stone" }
	local tanStone: Dress.Look = { color = rgb(164, 156, 144), family = "granite_panel" }
	local beigeStone: Dress.Look = { color = rgb(166, 160, 150), family = "granite_panel" }
	local perfWhite: Dress.Look = { color = rgb(206, 208, 212), family = "metal_panel" }
	local glassTeal = rgb(74, 128, 122)

	-- 1) 3분할 본체: 좌 흑회색 슬레이트·가로 루버 날개 / 중앙 음영 베이지 화강석 / 우 백색 타공금속 날개
	Dress.mass(F, "WingL", -h, -6.6, 0, TOP, 0, b.D, darkSlate)
	Dress.mass(F, "CenterBody", -6.6, 5.6, 3.6, TOP, 0, b.D, beigeStone)
	Dress.mass(F, "CenterBaseL", -6.6, -0.9, 0, 3.6, 0, b.D, roughDark1F)
	Dress.mass(F, "CenterBaseR", -0.9, 5.6, 0, 3.6, 0, b.D, tanStone)
	Dress.mass(F, "WingR", 5.6, h, 3.6, TOP, 0, b.D, perfWhite)
	Dress.mass(F, "WingRBase", 5.6, h, 0, 3.6, 0, b.D, tanStone)

	-- 좌측 날개 상부 수평 철제 루버(PAIRS2/20-20 좌측 실측 — 파란 창 없음!)
	wallJoints(
		F,
		-h + 0.15,
		-6.75,
		3.65,
		TOP - 0.15,
		0.22,
		0,
		rgb(56, 54, 54),
		0.015,
		{ noVert = true }
	)
	-- 좌측 날개 1층 '지엔빌딩' 금속 3D 문자 + 콘크리트 경사로·스텐 난간 + 보라색 'ABC 당구클럽 ↑' + 안내판
	directLetters(F, -9.6, 2.95, 0.03, 2.5, 0.52, {
		{
			text = "지엔빌딩",
			color = rgb(186, 168, 134),
			sy = 0.72,
			stroke = INK,
			thick = 0.018,
		},
	}, { lit = false, canvasH = 104 })
	local rampSlab = Dress.box(F, "LeftAccessRamp", -8.35, 0.28, 0.52, 3.4, 0.28, 0.92, {
		color = rgb(156, 154, 150),
		material = Enum.Material.Concrete,
	}, false)
	rampSlab.CFrame = F.cf * CFrame.new(V(-8.35, 0.28, 0.52) * SPM) * CFrame.Angles(0, 0, -0.18)
	-- 좌측 4단 진입 콘크리트 계단(0..0.72m, PAIRS2/20-26 우측 실측) + '지엔빌딩 주차장 입구' 안내판
	local stepLook: Dress.Look = { color = rgb(146, 144, 140), material = Enum.Material.Concrete }
	local stairPieces: { BasePart } = {}
	for st = 1, 4 do
		table.insert(
			stairPieces,
			Dress.box(
				F,
				"Stp",
				-11.35 + st * 0.28,
				st * 0.09,
				0.52,
				0.28,
				st * 0.18,
				0.92,
				stepLook
			)
		)
	end
	safeWeld(F, stairPieces, "LeftEntrySteps", stepLook, false, true)
	weldRail(F, -9.15, 0.48, 4.5, 0.85, rgb(192, 196, 202), 0.94, "RampHandrail", false)
	Dress.box(
		F,
		"ParkingSignPost",
		-11.55,
		0.34,
		0.48,
		0.06,
		0.68,
		0.06,
		{ color = rgb(52, 54, 58), material = METAL },
		false
	)
	menuBoard(F, -11.55, 0.96, 0.48, 0.62, 0.56, rgb(52, 54, 58), rgb(242, 238, 224), {
		{ text = "지엔빌딩\n주차장\n입구", color = INK, sy = 0.78, thick = 0.018 },
	}, { lit = false, canvasH = 112 })
	signBox(F, -8.65, 1.18, 0.06, 1.68, 0.44, rgb(64, 42, 92), rgb(88, 52, 128), {
		{ text = "ABC 당구클럽 ↑", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { depth = 0.08, trim = 0.02, lit = false, canvasH = 96 })
	menuBoard(F, -8.65, 1.98, 0.06, 0.92, 0.96, rgb(74, 76, 82), WHITE, {
		{ text = "3F 당구클럽\n2F 법률구조\n1F 변호사", color = INK, sy = 0.7 },
	}, { lit = false, canvasH = 128 })

	-- 2) 중앙 1층 좌 '변호사 이상호'(어두운 거친 석재 위 3D 직접 문자, 로고 제외) + 2단 화강석 계단 + 우 카페 쇼룸·적벽돌 연석
	shopGlass(F, -6.15, -1.25, 0.2, 2.55, 3, INK, rgb(58, 62, 66), false, 0.04)
	Dress.box(F, "LawSteps2020", -3.7, 0.11, 0.34, 4.8, 0.22, 0.64, {
		color = rgb(146, 144, 140),
		family = "granite_panel",
	}, false)
	directLetters(F, -3.7, 3.22, 0.04, 4.85, 0.84, {
		{
			text = "변호사 이상호",
			color = rgb(246, 224, 154),
			sy = 0.72,
			stroke = INK,
			thick = 0.022,
		},
	}, { lit = true, canvasH = 112 })
	windowSticker(F, -3.7, 1.38, 0.14, 1.25, 0.52, rgb(36, 36, 38), {
		{ text = "변호사 이상호", color = WHITE, sy = 0.66 },
	}, { lit = false, canvasH = 96 })
	shopGlass(F, -0.5, 5.2, 0.22, 2.55, 4, INK, rgb(64, 58, 54), false, 0.04)
	Dress.box(F, "RedBrickCurb", 2.35, 0.11, 0.24, 5.8, 0.22, 0.46, {
		color = rgb(156, 82, 68),
		family = "brick_red",
	}, false)

	-- 3) 중앙 2층 2분할 창(좌 2칸 + 기둥 + 우 3칸) + 화강석 위 3D 직접 부착 '대한법률구조공단 안동출장소'(로고 제외)
	sashWin(F, -4.15, 5.35, 3.9, 1.54, 0, WHITE, glassTeal, {
		cols = 2,
		sillCol = rgb(146, 140, 132),
		innerCol = rgb(216, 220, 224),
	})
	sashWin(F, 1.75, 5.35, 6.2, 1.54, 0, WHITE, glassTeal, {
		cols = 3,
		sillCol = rgb(146, 140, 132),
		innerCol = rgb(216, 220, 224),
	})
	directLetters(F, -0.5, 6.72, 0.04, 10.8, 0.86, {
		{
			text = "대한법률구조공단 안동출장소",
			color = rgb(32, 46, 76),
			sy = 0.66,
			stroke = WHITE,
			thick = 0.015,
		},
	}, { lit = true, canvasH = 112 })

	-- 4) 중앙 3층 7칸 창 + 좌측 2칸 안내 시트 + 우측 5칸 진짜 원형 당구공 5개(Cylinder!) + 3D 'ABC 당구클럽 3F'
	Dress.window(F, -0.5, 8.95, 11.4, 1.6, { frame = INK, glass = rgb(52, 58, 64), cols = 7 })
	windowSticker(F, -5.35, 8.95, 0.14, 1.48, 1.38, rgb(34, 38, 44), {
		{ text = "국제식 대대\n아스트로 쿠션", color = WHITE, sy = 0.66 },
	}, { lit = false, canvasH = 112 })
	windowSticker(F, -3.72, 8.95, 0.14, 1.48, 1.38, rgb(34, 38, 44), {
		{ text = "학생할인\n최고급 시설", color = rgb(246, 224, 112), sy = 0.66 },
	}, { lit = false, canvasH = 112 })
	local ballColors: { Color3 } = {
		rgb(212, 46, 52),
		rgb(46, 112, 192),
		rgb(236, 198, 48),
		rgb(48, 146, 82),
		rgb(228, 114, 42),
	}
	for idx, bc in ballColors do
		local bu = -2.1 + (idx - 1) * 1.62
		local disc =
			Dress.box(F, "BilliardBall", bu, 9.05, 0.135, 0.05, 0.72, 0.72, { color = bc }, false)
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = F.cf
			* CFrame.new(V(bu, 9.05, 0.135) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
	end
	directLetters(F, -0.5, 10.55, 0.04, 9.8, 0.92, {
		{
			text = "ABC 당구클럽 3F",
			color = WHITE,
			sy = 0.7,
			stroke = rgb(36, 48, 72),
			thick = 0.028,
		},
	}, { lit = true, canvasH = 112 })
	Dress.window(F, -0.5, 12.35, 11.4, 1.35, { frame = INK, glass = rgb(58, 68, 76), cols = 6 })

	-- 5) 우측 타공금속 날개(미세 격자 줄눈 + 연분홍 '임대' 현수막 + 1층 쇼룸·흰 화분 3 + 점등 흰 큐브 '20-20')
	wallJoints(F, 5.7, h - 0.1, 3.7, TOP - 0.1, 0.85, 0.85, rgb(174, 178, 184), 0.012)
	local rentLabels: { Dress.Label } = {
		{ text = "임  대", color = rgb(164, 52, 92), sy = 0.68, thick = 0.025 },
	}
	local rentSign =
		Dress.sign(F, 8.75, 5.48, 0.06, 5.2, 1.52, rgb(236, 212, 224), rentLabels, { lit = false })
	rentSign.Size = V(5.2, 1.52, 0.04) * SPM
	rentSign.CFrame = F.cf * CFrame.new(V(8.75, 5.48, 0.06) * SPM)
	fitSignCanvas(rentSign, 5.2, 1.52, rentLabels, 112)
	shopGlass(F, 6.2, h - 0.5, 0.12, 2.55, 2, INK, rgb(54, 56, 60), false, 0.04)
	streetProps(F, {
		pots = {
			{ u = 9.15, w = 0.38, potCol = WHITE, size = 0.78 },
			{ u = 9.75, w = 0.38, potCol = WHITE, size = 0.82 },
			{ u = 10.35, w = 0.38, potCol = WHITE, size = 0.76 },
		},
	})
	-- 우측 기둥 점등 백색 정사각 큐브 간판 '20-20'
	Dress.box(F, "Cube2020", 10.45, 2.88, 0.34, 0.68, 0.68, 0.68, { color = WHITE })
	local cubeLabels: { Dress.Label } = { { text = "20-20", color = INK, sy = 0.58, thick = 0.02 } }
	local cubeSign = Dress.sign(F, 10.45, 2.88, 0.7, 0.62, 0.62, nil, cubeLabels, { lit = true })
	fitSignCanvas(cubeSign, 0.62, 0.62, cubeLabels, 104)

	sideWins({ L, R, B }, { 5.3, 8.9, 12.3 }, INK, rgb(58, 68, 76))
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(134, 138, 144), { wOff = 0 })
	Dress.parapet(b, TOP, 0.38, beigeStone, rgb(54, 58, 64))
end

-- ── 28) 강남5길 15: 안동헬스 · 독도 해물 알찜 · olleh/T world/U+ SQUARE (동측 박공타워 + 북측 목재데크 + 코너 둥근기둥, doorAt=-2.5) ──
Gangnam5Remaining["강남5길 15"] = function(model: Model)
	local doorU = -2.5
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 7.4
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local darkAlum: Dress.Look = { color = rgb(34, 36, 40), family = "metal_panel" }
	local towerStucco: Dress.Look = { color = rgb(178, 180, 182), family = "painted_concrete" }
	local roofGrey: Dress.Look = { color = rgb(72, 76, 82), family = "roof_metal" }
	local frameD: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local forestTeal = rgb(32, 72, 64)
	local tealGlass = rgb(54, 112, 128)
	local champBorder = rgb(216, 212, 204)

	-- F=남(실내 출입문 doorU=-2.5 보존), B=북(강남5길 정면), L=서(강남1길 코너), R=동
	Dress.mass(F, "Body", -h, h, 3.72, TOP, 0, b.D, darkAlum)
	finishGround(model, b, hasInt, doorU, darkAlum, {
		{ u0 = -8.1, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 3.0, v0 = 0.08, v1 = 2.55 },
	}, 3.72)
	shopGlass(F, -8.1, doorU - 0.95, 0.1, 2.52, 2, INK, rgb(58, 66, 72), hasInt)
	shopGlass(F, doorU + 0.95, 3.0, 0.1, 2.52, 2, INK, rgb(58, 66, 72), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.48,
		wOff = w1F,
		frameCol = INK,
		handleCol = rgb(208, 212, 216),
		matCol = rgb(44, 46, 50),
		stepH = 0.05,
		walkable = true,
		double = true,
	})

	-- 1) 북면(B) 동측(-u) 4층 연회색 스투코 박공 계단타워(Side1F 0.12 바깥 +0.13 돌출로 Body/Side1F Z-파이팅 완전 방지!)
	local twU = -h + 1.44
	Dress.box(B, "EastTowerMass", twU, 4.2, -1.58, 3.14, 8.4, 3.42, towerStucco, true)
	local towerFace: Dress.Face = {
		cf = B.cf * CFrame.new(V(twU, 0, 0.13) * SPM),
		width = 3.14,
		parent = B.parent,
	}
	Dress.gable(towerFace, "EastTowerGable", 8.4, 3.14, 1.35, 0.24, towerStucco)
	Dress.pitched(towerFace, 3.14, 3.42, 8.4, 1.35, 0.18, roofGrey)
	-- 암색 세로 유리 샤프트 + 좌·우 수직 백색 캘리그래피('누가 헬스를/피티를 함부로 하는가')
	Dress.box(B, "TowerShaftGlass", twU, 5.72, 0.15, 1.54, 5.15, 0.06, {
		color = rgb(36, 40, 44),
		reflect = 0.18,
	})
	windowSticker(B, twU - 0.36, 5.72, 0.22, 0.62, 4.9, nil, {
		{
			text = "누\n가\n헬\n스\n를\n함\n부\n로\n하\n는\n가",
			color = WHITE,
			sy = 0.92,
		},
	}, { lit = false, solidGlass = true, canvasH = 340 })
	windowSticker(B, twU + 0.36, 5.72, 0.22, 0.62, 4.9, nil, {
		{
			text = "누\n가\n피\n티\n를\n함\n부\n로\n하\n는\n가",
			color = WHITE,
			sy = 0.92,
		},
	}, { lit = false, solidGlass = true, canvasH = 340 })
	-- 타워 1층 콘크리트 캐노피 + 리세스 계단문 + 캐노피 상부 흰 실외기 1기
	Dress.box(B, "TowerCanopy", twU, 2.66, 0.48, 2.75, 0.22, 0.72, {
		color = rgb(146, 148, 150),
		family = "painted_concrete",
	})
	doorDetail(B, twU, {
		width = 1.48,
		height = 2.42,
		wOff = 0.13,
		frameCol = INK,
		leafCol = rgb(48, 56, 64),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.05,
	})
	acUnit(B, twU + 0.2, 3.105, 0.14, { ground = true, scale = 0.88 })

	-- 2) 북서(B +h / L -b.D/2) 둥근 코너 기둥(AUDIT.md 'rounded corner') + 2층 양면 'PREMIUM FITNESS 안동헬스'
	local cornerCol =
		Dress.box(B, "RoundedCornerCol", h + 0.02, 3.7, 0.02, 7.4, 0.44, 0.44, darkAlum)
	cornerCol.Shape = Enum.PartType.Cylinder
	cornerCol.CFrame = B.cf
		* CFrame.new(V(h + 0.02, 3.7, 0.02) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	weldedCurtain(B, "GymGlassN", 1.5, 4.9, 0.05, 13.4, 2.42, 6, 2, frameD, tealGlass)
	signBox(B, 1.5, 6.72, 0.09, 13.4, 1.14, rgb(28, 30, 34), rgb(28, 30, 34), {
		{ text = "PREMIUM FITNESS", color = rgb(214, 192, 132), y = 0.2, sy = 0.2 },
		{ text = "안동헬스", color = WHITE, y = 0.64, sy = 0.64, thick = 0.032 },
	}, { depth = 0.16, trim = 0.04, trimCol = champBorder, lit = true, canvasH = 112 })

	-- 북면(B) 1층 좌 '독도 해물 알찜' + 고상 원목 데크·난간·계단 + 좌측 접이식 은색 사다리
	shopGlass(B, -5.4, 0.35, 0.42, 2.52, 3, INK, rgb(52, 62, 68), false, wSide1F + 0.03)
	signBox(B, -2.52, 3.16, wSide1F + 0.08, 5.72, 1.0, rgb(216, 218, 222), WHITE, {
		{
			text = '독도 해물 <font color="#C82834">알</font> 찜',
			color = rgb(28, 46, 108),
			sy = 0.68,
			thick = 0.032,
		},
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	woodPatioDeck(B, -5.4, 0.35, wSide1F, 0.42, 1.32, 0.92, rgb(64, 42, 34), 1)
	-- 좌측 소형 은색 알루미늄 사다리(PAIRS2/9 우측 실측, 비충돌)
	local ladLook: Dress.Look = { color = rgb(196, 200, 206), material = METAL }
	safeWeld(B, {
		Dress.box(B, "LdL", -5.58, 0.62, 1.48, 0.04, 1.24, 0.04, ladLook),
		Dress.box(B, "LdR", -5.18, 0.62, 1.48, 0.04, 1.24, 0.04, ladLook),
		Dress.box(B, "LdS1", -5.38, 0.32, 1.48, 0.4, 0.035, 0.04, ladLook),
		Dress.box(B, "LdS2", -5.38, 0.64, 1.48, 0.4, 0.035, 0.04, ladLook),
		Dress.box(B, "LdS3", -5.38, 0.96, 1.48, 0.4, 0.035, 0.04, ladLook),
	}, "DeckStepLadder", ladLook, false, false)

	-- 북면(B) 1층 우 숲청록 'olleh T world' + 불투명 백색 하단 시트 + 번호판 15(우측 기둥 무중첩 이격)
	shopGlass(B, 0.55, h - 0.72, 0.08, 2.52, 4, INK, tealGlass, false, wSide1F + 0.03)
	Dress.box(
		B,
		"TelecomFrostN",
		4.24,
		0.95,
		wSide1F + 0.052,
		6.9,
		1.65,
		0.012,
		{ color = rgb(232, 234, 236) },
		false
	)
	signBox(B, 4.45, 3.16, wSide1F + 0.08, 7.6, 1.0, rgb(22, 52, 46), forestTeal, {
		{ text = "olleh   T world", color = WHITE, sy = 0.62, thick = 0.028 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })
	flushPlate(B, h - 0.38, wSide1F, "15", 1.9)

	-- 3) 서면(L, 강남1길 코너, PAIRS2/15 정면!): 'PREMIUM FITNESS 안동헬스' + 노랑 2층 글자 + 숲청록 'olleh T world U+ SQUARE' (정치현수막·인물 제외!)
	weldedCurtain(L, "GymGlassW", 0, 4.9, 0.05, b.D - 0.7, 2.42, 6, 2, frameD, tealGlass)
	windowSticker(L, 2.35, 4.92, 0.14, 2.8, 1.85, nil, {
		{
			text = "헬스 / PT\n다이어트\n체형교정",
			color = rgb(246, 208, 62),
			sy = 0.78,
			stroke = INK,
			thick = 0.025,
		},
	}, { lit = false, canvasH = 160 })
	-- 서면 2층 우측 끝 소형 흑색 철제 설비 발코니 케이지 + 하부 수직 철제 사다리(PAIRS2/15 우측 실측)
	Dress.box(L, "WestAcCageSlab", 5.5, 3.85, 0.35, 1.45, 0.08, 0.68, frameD, false)
	weldRail(L, 5.5, 3.89, 1.42, 1.35, rgb(42, 44, 48), 0.66, "WestAcCageRail", false)
	local wlPieces: { BasePart } = {
		Dress.box(L, "WlL", 5.95, 2.0, wSide1F + 0.14, 0.035, 3.7, 0.035, frameD),
		Dress.box(L, "WlR", 6.32, 2.0, wSide1F + 0.14, 0.035, 3.7, 0.035, frameD),
	}
	for rung = 1, 10 do
		table.insert(
			wlPieces,
			Dress.box(
				L,
				"WlRg",
				6.135,
				0.25 + rung * 0.33,
				wSide1F + 0.14,
				0.38,
				0.03,
				0.03,
				frameD
			)
		)
	end
	safeWeld(L, wlPieces, "WestWallLadder", frameD, false, false)

	signBox(L, 0, 6.72, 0.09, b.D - 0.55, 1.14, rgb(28, 30, 34), rgb(28, 30, 34), {
		{ text = "PREMIUM FITNESS", color = rgb(214, 192, 132), y = 0.2, sy = 0.2 },
		{ text = "안동헬스", color = WHITE, y = 0.64, sy = 0.64, thick = 0.032 },
	}, { depth = 0.16, trim = 0.04, trimCol = champBorder, lit = true, canvasH = 112 })

	shopGlass(
		L,
		-b.D * 0.5 + 0.35,
		b.D * 0.5 - 0.35,
		0.08,
		2.52,
		5,
		INK,
		tealGlass,
		false,
		wSide1F + 0.03
	)
	Dress.box(
		L,
		"TelecomFrostW",
		1.2,
		0.95,
		wSide1F + 0.052,
		8.8,
		1.65,
		0.012,
		{ color = rgb(232, 234, 236) },
		false
	)
	signBox(L, -0.35, 3.16, wSide1F + 0.08, b.D - 1.35, 1.0, rgb(22, 52, 46), forestTeal, {
		{ text = "olleh   T world   U+ SQUARE", color = WHITE, sy = 0.56, thick = 0.028 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })

	sideWins({ F }, { 5.15 }, INK, rgb(58, 68, 74))
	for _, ru in { -3.8, 0.4 } do
		Dress.window(R, ru, 5.15, 1.35, 1.2, { frame = INK, glass = rgb(58, 68, 74), cols = 2 })
	end
	-- 동측 골목(R, 15↔9 사이, PAIRS2/9 중앙 실측!) 타워 계단 소형 창 3개(돌출 동측면 w=0.13 밀착)
	for _, tv in { 4.2, 6.2, 7.6 } do
		Dress.window(
			R,
			b.D * 0.5 - 1.65,
			tv,
			0.85,
			0.72,
			{ frame = INK, glass = rgb(58, 68, 74), cols = 1, w = 0.13 }
		)
	end
	downpipe(R, -b.D * 0.5 + 0.55, 3.72, rgb(52, 56, 62), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(52, 56, 62), { wOff = 0, vBot = 3.87 })
	Dress.parapet(b, TOP, 0.32, darkAlum, rgb(24, 26, 30))
end

-- ── 29) 강남5길 9: 꾸석지 돌판 한우 (세로 골판 흑색 홀 + 크림 대형 간판 + 고상 목재데크 + 7노랑배너 + 노랑 알코브, doorAt=5.2) ──
Gangnam5Remaining["강남5길 9"] = function(model: Model)
	local doorU = 5.2
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 7.4
	local hL = b.D * 0.5
	local w1F = if hasInt then 0.14 else 0
	local wSide1F = if hasInt then 0.12 else 0

	local blackHall: Dress.Look = { color = rgb(30, 32, 36), family = "metal_panel" }
	local kraftCream = rgb(212, 194, 172)
	local yellowPortal: Dress.Look = { color = rgb(228, 182, 36), material = METAL }

	-- F=서(옆 진입로, doorAt=5.2 실내 통과 보존), L=북(강남5길 주 정면, 폭 18.9m)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, blackHall)
	finishGround(model, b, hasInt, doorU, blackHall, {
		{ u0 = -3.4, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 7.6, v0 = 0.08, v1 = 2.55 },
	})

	-- 북면(L) 상부 흑색 골판판넬(w=0..0.12 단일 면 정렬 -> 간판 단차 제거) + 전 면 수직 골판 리브 용접
	Dress.box(
		L,
		"NorthUpperClad",
		0,
		(3.4 + TOP) * 0.5,
		wSide1F * 0.5,
		b.D,
		TOP - 3.4,
		wSide1F,
		blackHall
	)
	wallJoints(L, -hL + 0.12, hL - 0.12, 0.2, TOP - 0.1, 0, 0.26, rgb(18, 20, 24), wSide1F + 0.008)
	wallJoints(F, -h + 0.12, h - 0.12, 3.45, TOP - 0.1, 0, 0.26, rgb(18, 20, 24), 0.01)

	-- 1) 서면(F, doorAt=5.2 통과 개방) 노랑 출입문틀 + 측면 간판
	shopGlass(F, -3.4, doorU - 0.95, 0.1, 2.52, 2, rgb(228, 182, 36), rgb(52, 48, 46), hasInt)
	shopGlass(F, doorU + 0.95, 7.6, 0.1, 2.52, 2, rgb(228, 182, 36), rgb(52, 48, 46), hasInt)
	doorDetail(F, doorU, {
		width = 1.88,
		height = 2.48,
		wOff = w1F,
		frameCol = rgb(228, 182, 36),
		handleCol = rgb(216, 218, 222),
		matCol = rgb(164, 34, 38),
		stepH = 0.05,
		walkable = true,
		double = true,
	})
	signBox(F, 2.1, 4.32, 0.09, 9.6, 1.48, rgb(164, 146, 126), kraftCream, {
		{
			text = '꾸석지 <font color="#B8242C">돌판</font> 한우',
			color = INK,
			sy = 0.72,
			thick = 0.032,
		},
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 112 })

	-- 2) 북면(L, 강남5길 주 정면, PAIRS2/9!): 3분할 크림 대형 간판(전화번호 제외!)
	signBox(L, -7.82, 4.35, wSide1F + 0.09, 2.38, 1.64, rgb(164, 146, 126), kraftCream, {
		{ text = "진짜 100%\n1등급 이상 한우", color = INK, y = 0.34, sy = 0.38 },
		{ text = "₩9800", color = rgb(184, 30, 36), y = 0.76, sy = 0.38, thick = 0.028 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 128 })
	signBox(L, -1.55, 4.35, wSide1F + 0.09, 9.85, 1.72, rgb(164, 146, 126), kraftCream, {
		{
			text = '꾸석지 <font color="#B8242C">돌판</font> 한우',
			color = INK,
			sy = 0.74,
			thick = 0.035,
		},
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 116 })
	signBox(L, 4.65, 4.35, wSide1F + 0.09, 2.38, 1.64, rgb(164, 146, 126), kraftCream, {
		{ text = "육회비빔밥", color = INK, y = 0.34, sy = 0.32, thick = 0.024 },
		{ text = "₩7800", color = rgb(184, 30, 36), y = 0.74, sy = 0.4, thick = 0.028 },
	}, { depth = 0.18, trim = 0.035, lit = true, canvasH = 128 })

	-- 3) 북면 1층 선명한 빨간 리브 어닝 + 7개 노랑 세로 한우 부위 배너(인물 배너 제외!) + 고상 원목 데크·난간
	ribbedAwning(L, -2.2, 2.96, 12.6, 0.72, 0.34, rgb(186, 32, 38), rgb(44, 46, 52))
	shopGlass(L, -8.4, 4.0, 0.32, 2.55, 6, rgb(76, 48, 34), rgb(64, 52, 42), false, wSide1F + 0.03)
	local beefCuts: { string } = {
		"마\n늘\n소\n갈\n비",
		"차\n돌\n박\n이",
		"치\n마\n살",
		"갈\n비\n살",
		"업\n진\n살",
		"한\n우\n등\n심",
		"부\n채\n살",
	}
	for idx, cutText in beefCuts do
		local bu = -7.35 + (idx - 1) * 1.68
		windowSticker(L, bu, 1.72, wSide1F + 0.135, 1.12, 1.52, rgb(232, 198, 42), {
			{ text = cutText, color = rgb(168, 28, 34), sy = 0.88, thick = 0.024 },
		}, { lit = false, solidGlass = true, canvasH = 220 })
	end
	woodPatioDeck(L, -8.55, 4.05, wSide1F, 0.32, 1.32, 0.85, rgb(82, 48, 32), 1)

	-- 4) 북면 우측 깊게 들어간 노랑 테두리 출입 알코브(u=+5.5..+7.9) + 내부 황금 원형 네온링 + 빨간 매트 + A프레임 입간판 + 우측 돌출간판
	local vestU = 6.7
	Dress.box(
		L,
		"VestibuleDarkBack",
		vestU,
		1.32,
		wSide1F + 0.02,
		2.25,
		2.58,
		0.06,
		{ color = rgb(22, 20, 20) }
	)
	safeWeld(L, {
		Dress.box(L, "VpT", vestU, 2.66, wSide1F + 0.14, 2.48, 0.12, 0.28, yellowPortal),
		Dress.box(L, "VpL", vestU - 1.18, 1.32, wSide1F + 0.14, 0.12, 2.64, 0.28, yellowPortal),
		Dress.box(L, "VpR", vestU + 1.18, 1.32, wSide1F + 0.14, 0.12, 2.64, 0.28, yellowPortal),
	}, "YellowVestibuleFrame", yellowPortal, false, true)
	-- 알코브 내부 황금 원형 링 조명(PAIRS2/9 좌측 실측!)
	local halo = Dress.box(
		L,
		"VestibuleHalo",
		vestU,
		1.52,
		wSide1F + 0.08,
		0.05,
		0.72,
		0.72,
		{ color = rgb(246, 192, 68), material = Enum.Material.Neon },
		false
	)
	halo.Shape = Enum.PartType.Cylinder
	halo.CFrame = L.cf
		* CFrame.new(V(vestU, 1.52, wSide1F + 0.08) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local haloIn = Dress.box(
		L,
		"VestibuleHaloInner",
		vestU,
		1.52,
		wSide1F + 0.095,
		0.05,
		0.54,
		0.54,
		{ color = rgb(24, 22, 22) },
		false
	)
	haloIn.Shape = Enum.PartType.Cylinder
	haloIn.CFrame = L.cf
		* CFrame.new(V(vestU, 1.52, wSide1F + 0.095) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	Dress.box(L, "VestibuleRedMat", vestU, 0.015, wSide1F + 0.45, 1.25, 0.03, 0.72, {
		color = rgb(176, 32, 36),
		material = Enum.Material.Fabric,
	}, false)
	streetProps(L, {
		aFrames = {
			{
				u = 5.05,
				w = 0.68,
				yaw = 0,
				boardCol = WHITE,
				frameCol = rgb(32, 62, 128),
				su = 0.52,
				sv = 1.05,
				labels = {
					{
						text = "진짜 한우가\n아닐시\n1000배 보상",
						color = rgb(176, 32, 38),
						sy = 0.72,
						thick = 0.022,
					},
				},
			},
		},
	})
	rectBlade(L, hL - 0.25, 4.9, 0.54, 3.6, kraftCream, {
		{ text = "꾸\n석\n지\n한\n우", color = INK, sy = 0.86, thick = 0.028 },
	}, { frameCol = rgb(44, 42, 40), lit = true, canvasH = 300 })
	flushPlate(L, hL - 0.75, wSide1F, "9", 1.88)

	sideWins({ R, B }, { 4.8 }, INK, rgb(58, 66, 72))
	downpipe(R, -b.D * 0.5 + 0.55, 3.4, rgb(44, 46, 50), { wOff = wSide1F })
	downpipe(R, -b.D * 0.5 + 0.55, TOP - 0.1, rgb(44, 46, 50), { wOff = 0, vBot = 3.55 })
	Dress.parapet(b, TOP, 0.28, blackHall, rgb(24, 26, 30))
	rooftopGear(b, TOP, {
		vents = {
			{ u = -3.2, d = b.D * 0.55, h = 0.88, r = 0.18 },
			{ u = 1.8, d = b.D * 0.65, h = 0.82, r = 0.16 },
		},
	})
end

return Gangnam5Remaining
