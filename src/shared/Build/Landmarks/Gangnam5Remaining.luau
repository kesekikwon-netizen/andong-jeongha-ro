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
local GLASS_TEAL = rgb(68, 118, 124)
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

-- ── 3) 강남5길 62: 맛닭꼬 (연베이지 석재 3층 + 적색 어닝 + 3층 콘크리트 난간 + 반원 아치 옥탑) ──
Gangnam5Remaining["강남5길 62"] = function(model: Model)
	local doorU = 0.0
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(198, 194, 188), family = "granite_panel" }
	local trim: Dress.Look = { color = rgb(156, 152, 146), family = "painted_concrete" }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	finishGround(model, b, hasInt, doorU, stone, {
		{ u0 = -h + 0.35, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.35, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -h + 0.35, doorU - 0.95, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.35, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	Dress.awning(F, 0, 2.7, b.W - 0.4, 0.42, 0.44, rgb(186, 36, 44))
	Dress.sign(F, 0, 3.42, 0.16, b.W - 0.6, 0.88, rgb(196, 192, 186), {
		{
			text = "맛닭꼬",
			color = rgb(164, 28, 34),
			x = 0.38,
			sx = 0.48,
			sy = 0.64,
			thick = 0.03,
		},
		{
			text = "베이크치킨 전문점",
			color = rgb(72, 42, 36),
			x = 0.78,
			sx = 0.36,
			sy = 0.32,
		},
	})
	-- 2층 전면 6칸 청색 리본창 + 3층 발코니 난간 + 옥상 중앙 반원 아치 돔
	Dress.window(F, 0, 5.45, b.W - 0.9, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 5 })
	Dress.box(F, "Cornice2F", 0, 6.72, 0.12, b.W + 0.16, 0.24, 0.24, trim)
	Dress.window(F, 0, 8.35, b.W - 1.8, 1.4, { frame = WHITE, glass = GLASS_DARK, cols = 4 })
	weldedRail(F, "BalconyBalustrade", 0, 7.05, 0.18, b.W - 0.6, 1.05, 14, trim)
	Dress.box(F, "ArchDome", 0, TOP + 0.72, -0.35, 2.1, 1.15, 0.7, stone)
	Dress.box(F, "ArchHole", 0, TOP + 0.68, 0.03, 1.1, 0.8, 0.1, { color = rgb(94, 98, 104) })
	sideWins({ L, R, B }, { 5.3, 8.3 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, stone, rgb(118, 114, 110))
	Dress.plate(F, -h + 0.35, "62")
end

-- ── 4) 강남5길 60: 강남 고깃집 (흑색 사이딩 2층 + 상단 우드 루버 띠 + 회백색 어닝) ──
Gangnam5Remaining["강남5길 60"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.2
	local darkSiding: Dress.Look = { color = rgb(40, 42, 46), family = "metal_panel" }
	local woodCrown: Dress.Look = { color = rgb(156, 110, 68), family = "wood_slat" }
	local darkWood: Dress.Look = { color = rgb(78, 56, 42), family = "wood_slat" }

	Dress.mass(F, "Body", -h, h, 0, TOP - 1.1, 0, b.D, darkSiding)
	Dress.mass(F, "WoodCrown", -h, h, TOP - 1.1, TOP, 0, b.D, woodCrown)
	Dress.box(L, "WestWoodWall", 0, (TOP - 1.1) / 2, 0.03, b.D, TOP - 1.1, 0.05, darkWood)
	-- 1층 회백색 어닝 + 4칸 유리창 + '강남 고깃집' 백색 간판
	shopGlass(F, -h + 0.4, h - 0.4, 0.08, 2.45, 4, INK, GLASS_DARK, false)
	Dress.awning(F, 0, 2.68, b.W - 0.3, 0.42, 0.44, rgb(222, 224, 226))
	Dress.sign(F, -0.3, 3.32, 0.14, b.W - 1.2, 0.82, rgb(40, 42, 46), {
		{ text = "강남 고깃집", color = WHITE, sy = 0.68, thick = 0.025 },
	})
	-- 2층 비대칭 흰 프레임 창문 2개
	Dress.window(F, -1.85, 5.15, 2.35, 1.55, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, 2.15, 5.35, 2.45, 1.05, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	sideWins({ L, R, B }, { 4.9 }, WHITE, GLASS_DARK)
	Dress.parapet(b, TOP, 0.28, woodCrown, rgb(62, 46, 36))
	Dress.plate(F, -h + 0.35, "60")
end

-- ── 5) 강남5길 58: 강남한의원 · 태양광 전문기업 (분홍회색 타일 3층 + 주황 1층 간판) ──
Gangnam5Remaining["강남5길 58"] = function(model: Model)
	local doorU = 0.0
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local roseTile: Dress.Look = { color = rgb(186, 168, 166), family = "tile_large" }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, roseTile)
	finishGround(model, b, hasInt, doorU, roseTile, {
		{ u0 = -3.7, u1 = doorU - 0.95, v0 = 0.1, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 3.0, v0 = 0.1, v1 = 2.55 },
	})
	shopGlass(F, -3.7, doorU - 0.95, 0.1, 2.52, 2, rgb(76, 56, 48), rgb(172, 152, 128), hasInt)
	shopGlass(F, doorU + 0.95, 3.0, 0.1, 2.52, 2, rgb(76, 56, 48), rgb(172, 152, 128), hasInt)
	-- 1층 주황 '강남한의원' 간판 + 우측 보라색 보조 간판
	Dress.sign(F, -0.35, 3.22, 0.16, 6.8, 0.96, rgb(198, 92, 52), {
		{ text = "강남한의원", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	Dress.sign(F, 4.05, 3.22, 0.14, 2.0, 0.92, rgb(142, 62, 108), {
		{ text = "교통사고\n한방치료", color = WHITE, sy = 0.66 },
	})
	-- 2층 '태양광 전문기업' + 3층 리본창
	Dress.window(
		F,
		-0.2,
		5.15,
		6.6,
		1.55,
		{ frame = rgb(62, 66, 72), glass = GLASS_TEAL, cols = 3 }
	)
	Dress.sign(F, -0.2, 6.42, 0.14, 6.6, 0.92, rgb(224, 232, 240), {
		{ text = "태양광 전문기업", color = rgb(36, 54, 118), sy = 0.58, thick = 0.025 },
	})
	Dress.window(F, -0.2, 8.45, 6.6, 1.5, { frame = rgb(62, 66, 72), glass = GLASS_BLUE, cols = 3 })
	sideWins({ L, R, B }, { 5.2, 8.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, roseTile, rgb(92, 84, 82))
	Dress.plate(F, -h + 0.45, "58")
end

-- ── 6) 강남5길 54: 방가전 (회색 석재 + 2~3층 전면 청색 커튼월 + 적색 어닝 + 흰 간판) ──
Gangnam5Remaining["강남5길 54"] = function(model: Model)
	local doorU = 0.2
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local greyStone: Dress.Look = { color = rgb(192, 194, 196), family = "granite_panel" }
	local silverFrame: Dress.Look = { color = rgb(196, 202, 208), material = METAL }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyStone)
	finishGround(model, b, hasInt, doorU, greyStone, {
		{ u0 = -h + 0.6, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.6, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -h + 0.6, doorU - 0.95, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.6, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	Dress.awning(F, -0.1, 2.68, b.W - 0.8, 0.42, 0.44, rgb(154, 28, 38))
	Dress.sign(F, -0.1, 3.48, 0.18, b.W - 0.9, 1.05, rgb(244, 242, 242), {
		{ text = "방 가 전", color = INK, x = 0.46, sx = 0.64, sy = 0.66, thick = 0.03 },
		{ text = "전 · 국수", color = rgb(98, 42, 46), x = 0.86, sx = 0.22, sy = 0.3 },
	})
	-- 2~3층 시그니처 대형 청색 반사 유리 커튼월 + 우측 세로 간판
	weldedCurtain(
		F,
		"BlueCurtain",
		-0.3,
		7.1,
		0.08,
		b.W - 2.4,
		6.2,
		6,
		4,
		silverFrame,
		rgb(78, 128, 168)
	)
	Dress.sign(F, h - 0.55, 6.3, 0.14, 0.82, 3.2, rgb(242, 240, 240), {
		{ text = "방\n가\n전", color = INK, sy = 0.78, thick = 0.025 },
	})
	sideWins({ L, R, B }, { 5.2, 8.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, greyStone, rgb(92, 96, 102))
	Dress.plate(F, -h + 0.38, "54")
end

-- ── 7) 강남5길 52: 아이스크림 좋아해? (회갈색 석재 3층 + 흑색 간판 + 노랑 POP 쇼윈도) ──
Gangnam5Remaining["강남5길 52"] = function(model: Model)
	local doorU = 0.3
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local putty: Dress.Look = { color = rgb(176, 174, 170), family = "granite_panel" }
	local band: Dress.Look = { color = rgb(62, 66, 72), material = METAL }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, putty)
	finishGround(model, b, hasInt, doorU, putty, {
		{ u0 = -h + 0.35, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.35, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -h + 0.35, doorU - 0.95, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.35, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	-- 좌측 황색 POP 시트 + 우측 흑색 '아이스크림 좋아해?' 간판
	Dress.sign(F, -2.55, 1.45, 0.16, 3.2, 1.55, rgb(236, 206, 62), {
		{ text = "전 품목 50~80% SALE", color = INK, y = 0.25, sy = 0.24, thick = 0.02 },
		{
			text = "아이스크림 할인점",
			color = rgb(164, 38, 62),
			y = 0.68,
			sy = 0.32,
			thick = 0.025,
		},
	})
	Dress.sign(F, 1.85, 3.15, 0.18, 5.4, 0.95, INK, {
		{
			text = "아이스크림 좋아해?",
			color = rgb(246, 224, 102),
			sy = 0.56,
			thick = 0.025,
		},
	})
	-- 2~3층 수평 띠 + 창 구성('상가 임대' 시트 포함)
	Dress.box(F, "Band2F", 0, 6.82, 0.08, b.W + 0.08, 0.18, 0.14, band)
	Dress.window(F, -3.55, 5.2, 1.6, 1.3, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	Dress.window(F, -0.85, 5.2, 2.0, 1.6, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
	Dress.sign(F, -0.85, 5.2, 0.11, 1.6, 1.25, rgb(124, 154, 134), {
		{ text = "상가\n임대", color = WHITE, sy = 0.62, thick = 0.02 },
	})
	Dress.window(F, 2.45, 5.2, 3.6, 1.6, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	Dress.window(F, -2.1, 8.35, 2.8, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	weldedRail(F, "Rail3F", -2.1, 7.65, 0.14, 2.8, 0.68, 8, { color = WHITE, material = METAL })
	Dress.window(F, 1.8, 8.35, 1.5, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	sideWins({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, putty, rgb(64, 68, 74))
	Dress.plate(F, -h + 0.35, "52")
end

-- ── 8) 강남5길 50: DAY ROSE · 배기지 머리 (밝은 회색 타일 3층 + 좌 꽃집·우 미용실 분할) ──
Gangnam5Remaining["강남5길 50"] = function(model: Model)
	local doorU = -1.6
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local lightTile: Dress.Look = { color = rgb(186, 184, 182), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, lightTile)
	finishGround(model, b, hasInt, doorU, lightTile, {
		{ u0 = -h + 0.3, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = -0.05, v0 = 0.08, v1 = 2.55 },
	})
	-- 좌측 DAY ROSE 꽃집(흑색 간판 + 버건디 어닝) + 우측 배기지 머리(백색 간판 + 커튼 쇼윈도)
	shopGlass(F, -h + 0.3, doorU - 0.95, 0.1, 2.52, 1, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, -0.05, 0.1, 2.52, 1, INK, GLASS_DARK, hasInt)
	shopGlass(F, 0.42, h - 0.3, 0.1, 2.52, 2, rgb(188, 186, 192), rgb(216, 214, 222), false, 0.16)
	Dress.awning(F, -1.95, 2.66, 3.8, 0.4, 0.42, rgb(122, 24, 34))
	Dress.sign(F, -1.95, 3.22, 0.18, 3.8, 0.88, INK, {
		{ text = "DAY ROSE", color = WHITE, sy = 0.56, thick = 0.025 },
	})
	Dress.sign(F, 2.1, 3.22, 0.18, 3.6, 0.88, rgb(238, 236, 240), {
		{ text = "배기지 머리", color = rgb(144, 48, 96), sy = 0.58, thick = 0.025 },
	})
	-- 2~3층 5칸 수평 리본창
	Dress.window(F, 0, 5.25, b.W - 0.7, 1.45, { frame = WHITE, glass = GLASS_TEAL, cols = 5 })
	Dress.window(F, 0, 8.35, b.W - 0.7, 1.45, { frame = WHITE, glass = GLASS_TEAL, cols = 5 })
	sideWins({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_TEAL)
	Dress.parapet(b, TOP, 0.36, lightTile, rgb(86, 88, 92))
	Dress.plate(F, 0.18, "50")
end

-- ── 9) 강남5길 49: 강남 짬뽕 (은회색 석재 3층 필로티 + 흑색 지붕 처마 + 대칭 3창) ──
Gangnam5Remaining["강남5길 49"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local silverStone: Dress.Look = { color = rgb(190, 194, 198), family = "granite_panel" }
	local pierRed: Dress.Look = { color = rgb(134, 88, 80), family = "granite_panel" }
	local eaveDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }

	-- 2~3층 본체 + 1층 필로티 기둥·안쪽 홀(개방감 유지)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, silverStone)
	Dress.mass(F, "PilotiBack", -h + 0.5, h - 0.5, 0, 3.4, 3.2, b.D, pierRed)
	Dress.box(F, "PierL", -h + 0.55, 1.7, -1.6, 1.1, 3.4, 3.2, pierRed, true)
	Dress.box(F, "PierR", h - 0.55, 1.7, -1.6, 1.1, 3.4, 3.2, pierRed, true)
	Dress.box(F, "PierM", 1.85, 1.7, -1.6, 0.72, 3.4, 3.2, pierRed, true)
	-- 1층 흑색 '강남 짬뽕' 간판 + 안쪽 출입문
	Dress.sign(F, -0.3, 3.18, 0.16, b.W - 0.6, 0.86, rgb(34, 36, 40), {
		{ text = "강남 짬뽕", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	shopGlass(F, -h + 1.2, 1.4, 0.08, 2.55, 3, INK, GLASS_DARK, false, -3.1)
	-- 2~3층 대칭 3창(좌·중·우) + 상단 흑색 캔틸레버 처마
	for _, lv in { 5.3, 8.35 } do
		Dress.window(F, -3.7, lv, 1.8, 1.35, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
		Dress.window(F, -0.1, lv, 3.2, 1.35, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
		Dress.window(F, 3.7, lv, 1.8, 1.35, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
	end
	Dress.box(F, "RoofEave", 0, TOP + 0.2, 0.14, b.W + 0.45, 0.32, 0.52, eaveDark)
	sideWins({ L, R, B }, { 5.3, 8.3 }, WHITE, GLASS_TEAL)
	Dress.parapet(b, TOP, 0.36, silverStone, rgb(36, 38, 42))
	Dress.plate(F, -h + 0.45, "49")
end

-- ── 10) 강남5길 48: 사이 · 지코바치킨 (회색 석재 2층 + 진갈색 박공 다락 + 적색 어닝) ──
Gangnam5Remaining["강남5길 48"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 6.9, 1.65
	local stone: Dress.Look = { color = rgb(188, 186, 182), family = "granite_panel" }
	local gableDark: Dress.Look = { color = rgb(52, 44, 42), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(44, 42, 44), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, EAVE, 0, b.D, stone)
	Dress.gable(F, "GableF", EAVE, b.W, RISE, 0.22, gableDark)
	Dress.gable(B, "GableB", EAVE, b.W, RISE, 0.22, gableDark)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.2, roofDark)
	Dress.window(F, 2.4, EAVE + 0.52, 1.15, 0.55, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	-- 1층 좌 '사이' + 우 '지코바치킨' 분할 상가 + 적색 어닝
	shopGlass(F, -h + 0.3, -0.2, 0.08, 2.45, 2, INK, GLASS_DARK, false)
	shopGlass(F, 0.2, h - 0.3, 0.08, 2.45, 2, rgb(176, 34, 38), rgb(138, 28, 34), false)
	Dress.awning(F, -2.6, 2.66, 4.9, 0.4, 0.42, rgb(166, 30, 36))
	Dress.awning(F, 2.6, 2.66, 4.9, 0.4, 0.42, rgb(196, 36, 42))
	Dress.sign(F, -2.6, 3.28, 0.16, 4.9, 0.88, rgb(194, 192, 188), {
		{ text = "사  이", color = INK, sy = 0.62, thick = 0.03 },
	})
	Dress.sign(F, 2.6, 3.28, 0.16, 4.9, 0.88, rgb(246, 240, 236), {
		{ text = "지코바치킨", color = rgb(196, 34, 38), sy = 0.64, thick = 0.03 },
	})
	-- 2층 6칸 전면 리본창
	Dress.window(F, 0, 5.15, b.W - 0.8, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 6 })
	sideWins({ L, R, B }, { 5.0 }, WHITE, GLASS_TEAL)
	Dress.plate(F, -h + 0.35, "48")
end

-- ── 11) 강남5길 47: 무봉가 국밥과 보쌈 (연회색 타일 3층 + 황토색 띠 간판, 북향 doorAt=-3.6) ──
Gangnam5Remaining["강남5길 47"] = function(model: Model)
	local doorU = -3.6
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.3
	local greyTile: Dress.Look = { color = rgb(186, 188, 190), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyTile)
	finishGround(model, b, hasInt, doorU, greyTile, {
		{ u0 = -h + 0.4, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.4, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -h + 0.4, doorU - 0.95, 0.1, 2.52, 1, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.4, 0.1, 2.52, 4, INK, GLASS_DARK, hasInt)
	-- 1층 황토색 '무봉가 국밥과 보쌈' 띠 간판 + 좌측 메뉴판 + 우측 돌출 간판
	Dress.sign(F, -4.3, 3.16, 0.16, 2.8, 0.94, rgb(42, 34, 30), {
		{ text = "국밥 · 보쌈", color = rgb(246, 214, 128), sy = 0.54, thick = 0.02 },
	})
	Dress.sign(F, 1.4, 3.16, 0.16, 8.4, 0.94, rgb(226, 174, 58), {
		{ text = "무봉가 국밥과 보쌈", color = rgb(62, 32, 22), sy = 0.62, thick = 0.03 },
	})
	Dress.blade(F, h - 0.35, 5.4, 0.62, 2.4, rgb(216, 168, 62), {
		{ text = "무\n봉\n가", color = rgb(58, 30, 22), sy = 0.78, thick = 0.025 },
	})
	-- 2~3층 6칸 청록 리본창
	Dress.window(F, 0, 5.3, b.W - 0.9, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 6 })
	Dress.window(F, 0, 8.4, b.W - 0.9, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 6 })
	sideWins({ L, R, B }, { 5.3, 8.4 }, WHITE, GLASS_TEAL)
	Dress.parapet(b, TOP, 0.38, greyTile, rgb(92, 96, 100))
	Dress.plate(F, h - 0.45, "47")
end

-- ── 12) 강남5길 46: 크린토피아 · 엘리트부동산 (코너 3층: F=동 doorAt=3.4, L=남 강남5길) ──
Gangnam5Remaining["강남5길 46"] = function(model: Model)
	local doorU = 3.4
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.0
	local taupeStone: Dress.Look = { color = rgb(182, 174, 170), family = "granite_panel" }
	local redGranite: Dress.Look = { color = rgb(138, 92, 78), family = "granite_panel" }
	local roofSlate: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local blueSign = rgb(24, 64, 148)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, taupeStone)
	Dress.box(F, "MansardCap", 0, TOP + 0.52, -b.D / 2, b.W + 0.16, 1.04, b.D + 0.16, roofSlate)
	finishGround(model, b, hasInt, doorU, redGranite, {
		{ u0 = -5.0, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.4, v0 = 0.08, v1 = 2.55 },
	})
	-- F(동면, 옆길): 좌 남동 코너 청색 '엘리트부동산' + 우 백색 '엘리트 공인중개사'
	shopGlass(F, -5.0, doorU - 0.95, 0.1, 2.52, 3, blueSign, rgb(42, 76, 134), hasInt)
	shopGlass(F, doorU + 0.95, h - 0.4, 0.1, 2.52, 2, rgb(76, 52, 48), GLASS_DARK, hasInt)
	Dress.sign(F, -4.1, 3.22, 0.16, 5.2, 1.05, blueSign, {
		{ text = "엘리트부동산", color = WHITE, y = 0.38, sy = 0.44, thick = 0.03 },
		{ text = "공인중개사 사무소", color = rgb(246, 214, 72), y = 0.78, sy = 0.24 },
	})
	Dress.sign(F, 2.5, 3.22, 0.16, 7.6, 1.05, rgb(240, 238, 236), {
		{
			text = "엘리트 공인중개사",
			color = rgb(192, 34, 42),
			y = 0.42,
			sy = 0.48,
			thick = 0.03,
		},
		{ text = "아파트 · 상가 · 토지", color = INK, y = 0.8, sy = 0.22 },
	})
	Dress.window(F, -2.2, 5.4, 3.2, 1.4, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	Dress.window(F, 2.6, 5.4, 3.2, 1.4, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	Dress.window(F, 0, 8.3, 6.2, 1.4, { frame = WHITE, glass = GLASS_TEAL, cols = 4 })

	-- L(남면, 강남5길 정면, 폭 10.1m): 좌 '크린토피아' + 우 '엘리트부동산' (Side1F 두께 0.12 바깥 배치)
	shopGlass(L, -4.7, 0.6, 0.1, 2.52, 3, rgb(44, 108, 168), GLASS_DARK, false, 0.15)
	shopGlass(L, 0.9, 4.7, 0.1, 2.52, 2, blueSign, rgb(42, 76, 134), false, 0.15)
	Dress.sign(L, -2.05, 3.22, 0.19, 5.3, 1.05, rgb(186, 216, 236), {
		{ text = "크린토피아", color = rgb(24, 62, 128), y = 0.4, sy = 0.48, thick = 0.03 },
		{ text = "세탁편의점", color = rgb(36, 72, 118), y = 0.8, sy = 0.24 },
	})
	Dress.sign(L, 2.8, 3.22, 0.19, 4.0, 1.05, blueSign, {
		{ text = "엘리트부동산", color = WHITE, y = 0.38, sy = 0.44, thick = 0.03 },
		{ text = "공인중개사 사무소", color = rgb(246, 214, 72), y = 0.78, sy = 0.24 },
	})
	Dress.window(L, -2.1, 5.35, 3.6, 1.4, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	Dress.window(L, 2.4, 5.35, 2.6, 1.4, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
	Dress.window(L, -2.3, 8.25, 2.2, 1.35, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
	Dress.window(L, 2.1, 8.25, 3.2, 1.35, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	sideWins({ R, B }, { 5.3, 8.2 }, WHITE, GLASS_TEAL)
	Dress.plate(L, 4.5, "46")
end

-- ── 13) 강남5길 45: 영일만횟집 · 세무사 김선웅 사무소 (코너 3층: F=동, R=북 아치 청색 계단탑) ──
Gangnam5Remaining["강남5길 45"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local greyStone: Dress.Look = { color = rgb(192, 194, 196), family = "granite_panel" }
	local redGranite: Dress.Look = { color = rgb(138, 92, 82), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, redGranite)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyStone)

	-- R(북면, 강남5길 정면, 폭 11.0m): 우측 3.5층 아치 청색 유리 계단탑 + 좌측 횟집·세무사
	weldedCurtain(R, "ArchStair", 3.9, 5.9, 0.1, 2.6, 10.8, 3, 6, frameW, rgb(64, 128, 176))
	Dress.box(R, "StairArchCap", 3.9, 11.45, -0.6, 2.8, 0.65, 1.5, greyStone)
	shopGlass(R, -5.1, 2.2, 0.1, 2.55, 4, rgb(52, 88, 128), rgb(52, 116, 168), false)
	Dress.sign(R, -1.45, 3.35, 0.16, 7.5, 1.15, rgb(188, 206, 224), {
		{
			text = "물회 · 횟밥 · 활어회 전문점",
			color = rgb(44, 72, 118),
			y = 0.22,
			sy = 0.22,
		},
		{ text = "영일만횟집", color = rgb(164, 48, 56), y = 0.66, sy = 0.56, thick = 0.03 },
	})
	Dress.sign(R, -1.45, 5.55, 0.16, 7.4, 1.05, rgb(36, 86, 164), {
		{ text = "세무사 김선웅 사무소", color = WHITE, sy = 0.56, thick = 0.025 },
	})
	Dress.window(R, -1.45, 8.45, 7.2, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 4 })

	-- F(동면, 옆길, 폭 11.7m): 넓은 '영일만횟집' 간판 + 바다색 수족관 창
	shopGlass(F, -h + 0.5, h - 0.5, 0.1, 2.55, 4, rgb(52, 88, 128), rgb(52, 116, 168), false)
	Dress.sign(F, -0.4, 3.35, 0.16, b.W - 1.2, 1.15, rgb(188, 206, 224), {
		{
			text = "물회 · 횟밥 · 활어회 전문점",
			color = rgb(44, 72, 118),
			y = 0.22,
			sy = 0.22,
		},
		{ text = "영일만횟집", color = rgb(164, 48, 56), y = 0.66, sy = 0.56, thick = 0.03 },
	})
	Dress.window(F, 0, 5.4, b.W - 1.4, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 5 })
	Dress.window(F, 0, 8.45, b.W - 1.4, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 5 })
	sideWins({ L, B }, { 5.4, 8.4 }, WHITE, GLASS_TEAL)
	Dress.parapet(b, TOP, 0.38, greyStone, rgb(88, 92, 98))
	Dress.plate(R, -5.0, "45")
end

-- ── 14) 강남5길 40: 24시 편의점 · 그린 부동산 (코너 3층: F=서 doorAt=2.8, R=남 청록 계단탑) ──
Gangnam5Remaining["강남5길 40"] = function(model: Model)
	local doorU = 2.8
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.3
	local lightStone: Dress.Look = { color = rgb(196, 198, 198), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }
	local cyanBlue = rgb(44, 148, 212)
	local royalBlue = rgb(24, 76, 168)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, lightStone)
	finishGround(model, b, hasInt, doorU, lightStone, {
		{ u0 = -6.4, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 5.0, v0 = 0.08, v1 = 2.55 },
	})
	-- F(서면, 옆길): 남서 코너 편의점 출입구(갈색 어닝 + 24시 편의점) + 2층 파랑/노랑 '그린 부동산'
	shopGlass(F, -6.4, doorU - 0.95, 0.1, 2.52, 3, rgb(172, 178, 184), GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, 5.0, 0.1, 2.52, 1, rgb(172, 178, 184), GLASS_DARK, hasInt)
	Dress.awning(F, 2.6, 2.68, 5.6, 0.42, 0.44, rgb(64, 52, 46))
	Dress.sign(F, 2.4, 3.28, 0.16, 6.2, 0.92, WHITE, {
		{ text = "24시 편의점", color = royalBlue, y = 0.44, sy = 0.56, thick = 0.03 },
		{ text = "안동정하점", color = cyanBlue, y = 0.84, sy = 0.22 },
	})
	Dress.sign(F, -3.4, 3.28, 0.16, 5.2, 0.72, cyanBlue, {
		{ text = "안동정하점", color = WHITE, sy = 0.52, thick = 0.02 },
	})
	Dress.sign(F, 2.6, 5.35, 0.16, 6.4, 1.55, royalBlue, {
		{ text = "그린 부동산", color = WHITE, x = 0.66, sx = 0.56, sy = 0.64, thick = 0.03 },
		{
			text = "아파트\n원룸\n상가",
			color = rgb(246, 224, 68),
			x = 0.18,
			sx = 0.3,
			sy = 0.78,
		},
	})
	Dress.window(F, -3.2, 5.35, 4.6, 1.45, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	Dress.window(F, 0, 8.35, b.W - 1.6, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 6 })

	-- R(남면, 강남5길 정면, 폭 11.8m): 좌 편의점 쇼윈도 + 우측 세로 청록 유리 계단탑 (Side1F 0.12 바깥)
	weldedCurtain(R, "EastStair", 4.3, 5.25, 0.15, 2.2, 9.6, 2, 6, frameW, GLASS_TEAL)
	shopGlass(R, -5.5, 2.6, 0.1, 2.52, 4, rgb(172, 178, 184), rgb(176, 198, 212), false, 0.15)
	Dress.sign(R, -1.5, 3.28, 0.19, 7.8, 0.92, WHITE, {
		{ text = "24시 편의점", color = royalBlue, sy = 0.58, thick = 0.03 },
	})
	Dress.sign(R, -3.4, 5.35, 0.16, 4.4, 1.48, royalBlue, {
		{ text = "그린 부동산", color = rgb(246, 224, 68), sy = 0.56, thick = 0.03 },
	})
	Dress.window(R, 0.8, 5.35, 3.2, 1.45, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
	Dress.window(R, -1.4, 8.35, 7.6, 1.48, { frame = WHITE, glass = GLASS_TEAL, cols = 5 })
	sideWins({ L, B }, { 5.3, 8.3 }, WHITE, GLASS_TEAL)
	Dress.parapet(b, TOP, 0.38, lightStone, rgb(88, 92, 98))
	Dress.plate(R, 3.0, "40")
end

-- ── 15) 강남5길 39: 뚜레쥬르 베이커리 · 제니스 (은회색 3층 + 좌측 청색 계단탑 + 진녹/흑색 코너 간판) ──
Gangnam5Remaining["강남5길 39"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local silverPanel: Dress.Look = { color = rgb(186, 190, 194), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }
	local forestGreen = rgb(32, 76, 62)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverPanel)
	-- 좌측(동) 풀높이 청색 유리 계단탑
	weldedCurtain(F, "EastStair", -h + 1.05, 5.3, 0.08, 1.9, 10.1, 2, 6, frameW, rgb(58, 124, 174))
	-- 1층 진녹색 베이커리 쇼윈도·간판 + 2층 흑색 '제니스' (F + R 서쪽 코너 래핑)
	shopGlass(F, -1.8, h - 0.2, 0.1, 2.52, 3, forestGreen, rgb(174, 146, 108), false)
	Dress.sign(F, 1.1, 3.16, 0.16, 6.2, 0.92, forestGreen, {
		{
			text = "뚜레쥬르 베이커리",
			color = rgb(242, 232, 206),
			sy = 0.56,
			thick = 0.025,
		},
	})
	Dress.sign(F, 1.1, 5.25, 0.16, 6.1, 1.15, rgb(32, 34, 38), {
		{ text = "제 니 스", color = WHITE, y = 0.56, sy = 0.58, thick = 0.03 },
		{ text = "BEER · WHISKY", color = rgb(188, 192, 196), y = 0.18, sy = 0.18 },
	})
	Dress.window(F, -0.5, 8.4, 1.65, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, 2.4, 8.4, 1.65, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 2 })

	-- R(서면 코너 래핑)
	shopGlass(R, -b.D / 2 + 0.3, -0.4, 0.1, 2.52, 2, forestGreen, rgb(174, 146, 108), false)
	Dress.sign(R, -2.9, 3.16, 0.16, 5.0, 0.92, forestGreen, {
		{ text = "뚜레쥬르", color = rgb(242, 232, 206), sy = 0.56, thick = 0.025 },
	})
	Dress.sign(R, -2.9, 5.25, 0.16, 4.9, 1.15, rgb(32, 34, 38), {
		{ text = "제니스", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	sideWins({ L, R, B }, { 8.4 }, WHITE, GLASS_DARK)
	Dress.parapet(b, TOP, 0.38, silverPanel, rgb(54, 58, 64))
	Dress.plate(F, h - 0.35, "39")
end

-- ── 16) 강남5길 38: 천우축산 · 천우정육식당 (비대칭 쌍박공 지붕 3층 석재) ──
Gangnam5Remaining["강남5길 38"] = function(model: Model)
	local doorU = -0.3
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, MAIN_H, LOW_H = b.W / 2, 9.8, 6.8
	local stone: Dress.Look = { color = rgb(192, 190, 186), family = "granite_panel" }
	local roofGrey: Dress.Look = { color = rgb(88, 92, 96), material = METAL }

	-- 좌측 주 3층 매스 + 우측 2층 단차 매스 + 3층 지붕 발코니 기둥 + 시그니처 쌍박공 지붕
	Dress.mass(F, "MainBody", -h, 1.5, 3.4, MAIN_H, 0, b.D, stone)
	Dress.mass(F, "EastWing", 1.5, h, 3.4, LOW_H, 0, b.D, stone)
	Dress.mass(F, "EastTerraceBack", 1.5, h, LOW_H, LOW_H + 1.05, 1.8, b.D, stone)
	Dress.box(F, "TerracePostR", h - 0.16, LOW_H + 0.525, -0.16, 0.28, 1.05, 0.28, stone, true)
	local mainF: Dress.Face = {
		cf = F.cf * CFrame.new(V(-1.45, 0, 0) * SPM),
		width = 5.9,
		parent = F.parent,
	}
	local subF: Dress.Face = {
		cf = F.cf * CFrame.new(V(2.95, 0, 0) * SPM),
		width = 2.9,
		parent = F.parent,
	}
	Dress.gable(mainF, "MainGable", MAIN_H, 5.9, 1.55, 0.22, stone)
	Dress.pitched(mainF, 5.9, b.D, MAIN_H, 1.55, 0.18, roofGrey)
	Dress.gable(subF, "SubGable", LOW_H + 1.05, 2.9, 0.95, 0.2, stone)
	Dress.pitched(subF, 2.9, b.D, LOW_H + 1.05, 0.95, 0.15, roofGrey)
	weldedRail(F, "BalconyRail", 2.95, LOW_H + 0.05, 0.14, 2.6, 0.95, 8, {
		color = INK,
		material = METAL,
	})

	finishGround(model, b, hasInt, doorU, stone, {
		{ u0 = -h + 0.3, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.3, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -h + 0.3, doorU - 0.95, 0.1, 2.52, 2, rgb(164, 34, 38), GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.3, 0.1, 2.52, 2, rgb(164, 34, 38), GLASS_DARK, hasInt)
	Dress.sign(F, -1.45, 3.3, 0.16, 5.4, 1.0, rgb(232, 232, 230), {
		{ text = "천우축산", color = rgb(24, 52, 118), sy = 0.68, thick = 0.03 },
	})
	Dress.box(F, "RedTrim", -1.45, 2.74, 0.18, 5.4, 0.16, 0.12, { color = rgb(176, 32, 38) })
	Dress.sign(F, 2.85, 3.08, 0.16, 2.8, 0.78, rgb(154, 28, 34), {
		{ text = "천우정육식당", color = WHITE, sy = 0.56, thick = 0.025 },
	})
	Dress.window(F, -1.45, 5.3, 4.2, 1.42, { frame = WHITE, glass = GLASS_TEAL, cols = 3 })
	Dress.window(F, 2.95, 5.3, 2.0, 1.42, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, -1.45, 8.2, 3.2, 1.42, { frame = WHITE, glass = GLASS_TEAL, cols = 2 })
	sideWins({ L, R, B }, { 5.2 }, WHITE, GLASS_TEAL)
	Dress.plate(F, -h + 0.32, "38")
end

-- ── 17) 강남5길 37: 코로 안동정하점 · 강남 스킨 & 바디 (연회색 3층 + 동측 계단탑, 북향 doorAt=2.8) ──
Gangnam5Remaining["강남5길 37"] = function(model: Model)
	local doorU = 2.8
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(194, 192, 188), family = "granite_panel" }
	local eaveDark: Dress.Look = { color = rgb(48, 38, 34), material = METAL }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	finishGround(model, b, hasInt, doorU, stone, {
		{ u0 = -3.4, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.35, v0 = 0.08, v1 = 2.55 },
	})
	-- 좌측(동) 세로 청색 유리 계단탑 (Wall1F 두께 0.14 바깥 배치)
	weldedCurtain(F, "EastStair", -h + 1.05, 5.4, 0.17, 1.9, 9.8, 2, 6, frameW, GLASS_BLUE)
	-- 1층 흑색 이자카야 전면 + '코로 안동정하점' & '퓨전주점' 간판
	shopGlass(F, -3.4, doorU - 0.95, 0.1, 2.52, 3, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.35, 0.1, 2.52, 1, INK, GLASS_DARK, hasInt)
	Dress.sign(F, -1.2, 3.3, 0.16, 4.4, 1.05, rgb(242, 238, 236), {
		{ text = "코로", color = rgb(186, 34, 42), x = 0.36, sx = 0.56, sy = 0.64, thick = 0.03 },
		{ text = "안동정하점", color = INK, x = 0.78, sx = 0.36, sy = 0.28 },
	})
	Dress.sign(F, 3.25, 3.3, 0.16, 4.3, 1.05, rgb(124, 34, 38), {
		{
			text = "퓨전주점 · 타코야키",
			color = rgb(246, 214, 108),
			sy = 0.52,
			thick = 0.025,
		},
	})
	-- 2층 분홍 띠 '강남 스킨 & 바디' + 2~3층 청색 리본창 + 갈색 지붕 처마
	Dress.window(F, 1.0, 5.2, 8.2, 1.48, { frame = WHITE, glass = GLASS_BLUE, cols = 5 })
	Dress.sign(F, 0.6, 6.26, 0.14, 6.8, 0.68, rgb(224, 152, 174), {
		{ text = "강남 스킨 &amp; 바디", color = WHITE, sy = 0.56, thick = 0.025 },
	})
	Dress.window(F, 1.0, 8.35, 8.4, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 5 })
	Dress.box(F, "RoofEave", 0, TOP + 0.18, 0.16, b.W + 0.35, 0.28, 0.48, eaveDark)
	sideWins({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, stone, rgb(48, 38, 34))
	Dress.plate(F, h - 0.4, "37")
end

-- ── 18) 강남5길 36: 새마을금고 · 필라테스 (회갈색 모던 벽돌 3층 + 2층 가로 루버 + 남색 1층) ──
Gangnam5Remaining["강남5길 36"] = function(model: Model)
	local doorU = -0.8
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 11.0
	local darkBrick: Dress.Look = { color = rgb(112, 104, 98), family = "slate_stone" }
	local louverLook: Dress.Look = { color = rgb(88, 80, 74), material = METAL }
	local navyBank = rgb(24, 58, 118)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, darkBrick)
	finishGround(model, b, hasInt, doorU, darkBrick, {
		{ u0 = -h + 0.45, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.45, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -h + 0.45, doorU - 0.95, 0.1, 2.52, 2, navyBank, rgb(38, 62, 92), hasInt)
	shopGlass(F, doorU + 0.95, h - 0.45, 0.1, 2.52, 3, navyBank, rgb(38, 62, 92), hasInt)
	-- 1층 남색 '새마을금고 안동강남지점' 간판 (상표 로고 제외)
	Dress.sign(F, -0.4, 3.12, 0.16, b.W - 1.0, 0.95, navyBank, {
		{ text = "새마을금고", color = WHITE, x = 0.42, sx = 0.54, sy = 0.62, thick = 0.03 },
		{ text = "안동강남지점", color = rgb(194, 214, 242), x = 0.82, sx = 0.3, sy = 0.3 },
	})
	-- 2층 시그니처 가로 루버 스크린 + '필라테스' + 우측 분홍 '스킨아트'
	weldedRail(F, "Louver2F", -1.1, 4.3, 0.16, 8.2, 2.1, 8, louverLook, true)
	Dress.sign(F, -0.8, 6.85, 0.16, 4.6, 0.82, rgb(112, 104, 98), {
		{ text = "필라테스", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	Dress.sign(F, h - 1.1, 6.0, 0.16, 1.6, 2.5, rgb(224, 152, 168), {
		{ text = "스킨아트", color = WHITE, y = 0.22, sy = 0.24, thick = 0.02 },
		{ text = "피부관리", color = WHITE, y = 0.66, sy = 0.2 },
	})
	-- 3층 리세스 테라스 창
	Dress.window(F, -1.8, 8.9, 5.2, 1.5, { frame = INK, glass = GLASS_DARK, cols = 4 })
	Dress.window(F, 3.2, 8.9, 2.8, 1.5, { frame = INK, glass = GLASS_DARK, cols = 2 })
	sideWins({ L, R, B }, { 5.4, 8.8 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.42, darkBrick, rgb(44, 42, 42))
	Dress.plate(F, h - 0.38, "36")
end

-- ── 19) 강남5길 35: 이디야 커피 (회갈색 세라믹 타일 3층 + 좌측 계단실 + 남색 카페 간판) ──
Gangnam5Remaining["강남5길 35"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local taupeTile: Dress.Look = { color = rgb(154, 140, 134), family = "tile_large" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, taupeTile)
	-- 좌측(동) 세로 청색 유리 계단실
	weldedCurtain(F, "EastStair", -h + 1.0, 5.2, 0.08, 1.8, 9.6, 2, 5, frameW, GLASS_BLUE)
	-- 1층 좌 '이디야 커피' 남색 간판 + 우 공실 유리 상가(간판 없음)
	shopGlass(F, -4.6, 0.8, 0.08, 2.55, 3, INK, rgb(76, 62, 52), false)
	shopGlass(F, 1.2, h - 0.4, 0.08, 2.55, 3, INK, GLASS_DARK, false)
	Dress.sign(F, -1.9, 3.16, 0.16, 5.6, 0.9, rgb(24, 48, 102), {
		{ text = "이디야 커피", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	-- 2~3층 비대칭 흰 프레임 창 구성
	Dress.window(F, -3.2, 5.25, 3.2, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, 1.2, 5.25, 2.4, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, 5.4, 5.25, 1.3, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	Dress.window(F, -4.1, 8.35, 1.4, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	Dress.window(F, -0.2, 8.35, 4.4, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	Dress.window(F, 5.2, 8.35, 1.5, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	sideWins({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, taupeTile, rgb(58, 52, 48))
	Dress.plate(F, h - 0.45, "35")
end

-- ── 20) 강남5길 34: 성모한의원 (연분홍 베이지 석재 3층 + 진홍색 1층 간판 + 5칸 리본창) ──
Gangnam5Remaining["강남5길 34"] = function(model: Model)
	local doorU = -0.5
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.3
	local warmStone: Dress.Look = { color = rgb(194, 178, 172), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, warmStone)
	finishGround(model, b, hasInt, doorU, warmStone, {
		{ u0 = doorU + 0.95, u1 = h - 0.35, v0 = 0.4, v1 = 2.45 },
	})
	-- 좌측 백색 셔터(Wall1F 0.14 바깥) + 중앙 한의원 출입구 + 우측 파란 어닝·진료실 창
	Dress.box(
		F,
		"ShutterL",
		-3.4,
		1.35,
		0.16,
		2.5,
		2.5,
		0.06,
		{ color = rgb(224, 226, 228), material = METAL }
	)
	shopGlass(F, doorU + 0.95, h - 0.35, 0.42, 2.42, 2, INK, GLASS_DARK, hasInt)
	Dress.awning(F, 2.7, 2.55, 4.1, 0.36, 0.38, rgb(42, 62, 114))
	Dress.sign(F, 0, 3.24, 0.18, b.W - 0.4, 0.98, rgb(192, 42, 68), {
		{ text = "성모한의원", color = WHITE, sy = 0.64, thick = 0.03 },
	})
	Dress.window(F, 0, 5.3, b.W - 0.9, 1.48, { frame = INK, glass = GLASS_TEAL, cols = 5 })
	Dress.window(F, 0, 8.4, b.W - 0.9, 1.48, { frame = WHITE, glass = GLASS_BLUE, cols = 5 })
	sideWins({ L, R, B }, { 5.3, 8.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, warmStone, rgb(52, 48, 48))
	Dress.plate(F, -h + 0.35, "34")
end

-- ── 21) 강남5길 31: 맛나면 돼지 · 줌바댄스 (회색 판넬 4층 + 좌측 청색 계단탑, 북향 doorAt=4.0) ──
Gangnam5Remaining["강남5길 31"] = function(model: Model)
	local doorU = 4.0
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 13.4
	local greyPanel: Dress.Look = { color = rgb(184, 186, 188), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, greyPanel)
	finishGround(model, b, hasInt, doorU, greyPanel, {
		{ u0 = -4.4, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = h - 0.45, v0 = 0.08, v1 = 2.55 },
	})
	-- 좌측(동) 4층 청색 유리 계단탑 (Wall1F 두께 0.14 바깥 배치)
	weldedCurtain(F, "EastStair", -h + 1.15, 6.8, 0.17, 2.0, 12.6, 2, 7, frameW, GLASS_BLUE)
	-- 1층 흑색 프레임 고깃집 + 백색 '맛나면 돼지' 간판
	shopGlass(F, -4.4, doorU - 0.95, 0.1, 2.52, 4, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, h - 0.45, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	Dress.sign(F, 1.2, 3.35, 0.18, 11.4, 1.25, WHITE, {
		{ text = "맛나면 돼지", color = INK, x = 0.42, sx = 0.62, sy = 0.66, thick = 0.03 },
		{
			text = "숯불구이전문점",
			color = rgb(164, 34, 42),
			x = 0.84,
			sx = 0.28,
			sy = 0.28,
		},
	})
	-- 2층 댄스 배너 + '줌바 & 핏합' + 3층 리본창 + 4층 흑색 '줌바댄스' 간판
	Dress.window(F, 1.2, 5.2, 11.0, 1.35, { frame = WHITE, glass = GLASS_TEAL, cols = 5 })
	Dress.sign(F, 1.2, 5.15, 0.14, 10.6, 0.62, rgb(236, 240, 244), {
		{
			text = "다이어트댄스 · 방송댄스 · K-pop댄스",
			color = rgb(44, 58, 92),
			sy = 0.56,
		},
	})
	Dress.sign(F, 1.2, 6.55, 0.16, 11.0, 1.05, rgb(242, 244, 246), {
		{ text = "줌바 &amp; 핏합", color = INK, sy = 0.62, thick = 0.03 },
	})
	Dress.window(F, 1.2, 8.65, 11.0, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 5 })
	Dress.sign(F, 1.2, 11.55, 0.18, 11.0, 1.35, rgb(42, 46, 52), {
		{ text = "줌 바 댄 스", color = rgb(212, 228, 188), sy = 0.64, thick = 0.03 },
	})
	sideWins({ L, R, B }, { 5.4, 8.6, 11.5 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, greyPanel, rgb(58, 62, 68))
	Dress.plate(F, h - 0.45, "31")
end

-- ── 22) 강남5길 29: 삼산회관 · 아라 (연베이지 석재 3층 + 우측 곡면 청색 유리 계단탑) ──
Gangnam5Remaining["강남5길 29"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(190, 184, 180), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	-- 우측(서) 시그니처 반원 돌출 청색 유리 계단탑 + 1층 '아라' 간판
	Dress.box(F, "StairBay", h - 1.15, 5.5, 0.18, 2.0, 10.2, 0.36, {
		color = rgb(56, 118, 154),
		reflect = 0.24,
	})
	weldedCurtain(F, "StairBands", h - 1.15, 5.5, 0.35, 1.95, 10.0, 2, 7, frameW, rgb(56, 118, 154))
	Dress.sign(F, h - 1.15, 2.65, 0.42, 1.9, 0.82, WHITE, {
		{ text = "아라", color = rgb(44, 88, 62), sy = 0.62, thick = 0.025 },
	})
	-- 좌측·중앙 1층 '삼산회관' 크림 간판 + 원목 창살 전면
	shopGlass(F, -h + 0.3, 2.9, 0.08, 2.48, 4, rgb(68, 52, 42), rgb(62, 52, 46), false)
	Dress.sign(F, -1.2, 3.22, 0.18, 8.2, 1.02, rgb(242, 240, 236), {
		{ text = "삼 산 회 관", color = rgb(34, 78, 156), sy = 0.66, thick = 0.03 },
	})
	-- 2~3층 청색 4칸 창 + 2층 '아라' 녹색 글자 띠
	Dress.window(F, -1.2, 5.35, 7.2, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 4 })
	Dress.sign(F, -1.2, 6.45, 0.14, 3.2, 0.62, rgb(190, 184, 180), {
		{ text = "아 라", color = rgb(42, 116, 62), sy = 0.64, thick = 0.025 },
	})
	Dress.window(F, -1.2, 8.45, 7.2, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 4 })
	sideWins({ L, R, B }, { 5.3, 8.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, stone, rgb(78, 76, 74))
	Dress.plate(F, -h + 0.35, "29")
end

-- ── 23) 강남5길 28: 모정 왕소금구이 (무광 흑색 금속판넬 1층 고깃집, doorAt=-0.5) ──
Gangnam5Remaining["강남5길 28"] = function(model: Model)
	local doorU = -0.5
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.6
	local blackMetal: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }

	Dress.mass(F, "UpperFascia", -h, h, 3.2, TOP, 0, b.D, blackMetal)
	finishGround(model, b, hasInt, doorU, blackMetal, {
		{ u0 = -6.0, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.6 },
		{ u0 = doorU + 0.95, u1 = 5.2, v0 = 0.08, v1 = 2.6 },
	}, 3.2)
	shopGlass(F, -6.0, doorU - 0.95, 0.1, 2.55, 3, INK, rgb(64, 54, 46), hasInt)
	shopGlass(F, doorU + 0.95, 5.2, 0.1, 2.55, 3, INK, rgb(64, 54, 46), hasInt)
	Dress.box(F, "CanopyBox", 0, 3.85, 0.2, b.W + 0.12, 1.1, 0.4, blackMetal)
	Dress.sign(F, -0.4, 3.85, 0.42, 7.4, 0.88, rgb(36, 38, 42), {
		{ text = "모정 왕소금구이", color = rgb(238, 232, 218), sy = 0.64, thick = 0.03 },
	})
	sideWins({ L, R, B }, { 1.7 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.26, blackMetal, rgb(28, 30, 34))
	Dress.plate(F, -h + 0.42, "28")
end

-- ── 24) 강남5길 26: 나무그늘 · 강남서점 (분홍회색 화강석 3층 + 3분할 1층 + 6칸 청록창) ──
Gangnam5Remaining["강남5길 26"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local mauveStone: Dress.Look = { color = rgb(186, 176, 174), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, mauveStone)
	-- 1층 3분할: 좌 '나무그늘' + 중앙 '강남서점' + 우 '모바일 통신'
	shopGlass(F, -h + 0.25, -3.25, 0.08, 2.48, 1, INK, GLASS_DARK, false)
	shopGlass(F, -3.05, 1.35, 0.08, 2.48, 3, INK, GLASS_DARK, false)
	shopGlass(F, 1.55, h - 0.25, 0.08, 2.48, 2, INK, GLASS_DARK, false)
	Dress.sign(F, -4.3, 3.2, 0.16, 2.1, 0.92, rgb(172, 154, 104), {
		{ text = "나무그늘", color = rgb(44, 48, 36), sy = 0.56, thick = 0.025 },
	})
	Dress.sign(F, -0.85, 3.2, 0.16, 4.4, 0.92, rgb(164, 138, 152), {
		{ text = "강남서점", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	Dress.sign(F, 3.45, 3.2, 0.16, 3.8, 0.92, rgb(42, 44, 48), {
		{ text = "모바일 통신", color = WHITE, sy = 0.54, thick = 0.025 },
	})
	Dress.window(F, 0, 5.35, b.W - 0.8, 1.5, { frame = INK, glass = GLASS_TEAL, cols = 6 })
	Dress.window(F, 0, 8.45, b.W - 0.8, 1.5, { frame = INK, glass = GLASS_TEAL, cols = 6 })
	sideWins({ L, R, B }, { 5.3, 8.4 }, INK, GLASS_TEAL)
	Dress.parapet(b, TOP, 0.36, mauveStone, rgb(72, 68, 68))
	Dress.plate(F, -h + 0.35, "26")
end

-- ── 25) 강남5길 25: 숯송이구이 (단층 흑회색 판넬 고깃집 + 전면 목재 비닐 차양 테라스) ──
Gangnam5Remaining["강남5길 25"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.2
	local darkPanel: Dress.Look = { color = rgb(44, 46, 50), family = "metal_panel" }
	local woodBeam: Dress.Look = { color = rgb(146, 102, 64), family = "wood_slat" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, darkPanel)
	-- 1층 목재 차양 지붕 + 테라스 창살 + 흑적색 '숯송이구이' 간판
	shopGlass(F, -h + 0.4, h - 0.4, 0.12, 2.38, 5, rgb(88, 62, 44), rgb(78, 68, 62), false)
	Dress.box(F, "PatioCanopy", 0, 2.52, 0.24, b.W - 0.3, 0.14, 0.48, woodBeam)
	Dress.sign(F, -4.1, 3.25, 0.18, 2.4, 0.96, rgb(142, 42, 48), {
		{ text = "갈매기살\n막창", color = WHITE, sy = 0.62 },
	})
	Dress.sign(F, 1.1, 3.25, 0.18, 7.8, 0.96, rgb(46, 36, 40), {
		{ text = "숯송이구이", color = rgb(246, 232, 206), sy = 0.66, thick = 0.03 },
	})
	sideWins({ L, R, B }, { 1.65 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.24, darkPanel, rgb(32, 34, 38))
	Dress.plate(F, -h + 0.38, "25")
end

-- ── 26) 강남5길 20-26: 부성빌딩 (법무법인 태유·변호사 윤수빈·변호사 김지혜·시온산성교회, 5층 doorAt=-7.2) ──
Gangnam5Remaining["강남5길 20-26"] = function(model: Model)
	local doorU = -7.2
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 16.5
	local puttyStone: Dress.Look = { color = rgb(198, 190, 178), family = "granite_panel" }
	local creamStone: Dress.Look = { color = rgb(208, 198, 184), family = "granite_panel" }
	local brownBand: Dress.Look = { color = rgb(132, 92, 78), family = "granite_panel" }
	local frameW: Dress.Look = { color = WHITE, material = METAL }

	-- 좌·중·우 3분할 5층 오피스 본체
	Dress.mass(F, "BodyL", -h, 1.4, 3.4, TOP, 0, b.D, puttyStone)
	Dress.mass(F, "BodyR", 1.4, h, 3.4, TOP, 0, b.D, creamStone)
	finishGround(model, b, hasInt, doorU, puttyStone, {
		{ u0 = -13.1, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = -3.6, v0 = 0.08, v1 = 2.55 },
	})
	-- 좌측 베이(u = -13.4..-3.4): 1층 도장·법률, 2층 보라 '변호사 윤수빈', 3층 흑색 '법무법인 태유'
	shopGlass(F, -13.1, doorU - 0.95, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, -3.6, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	Dress.sign(F, -8.4, 3.15, 0.16, 9.2, 0.85, rgb(238, 236, 234), {
		{ text = "도장 · 복사 · 법률사무소", color = INK, sy = 0.52, thick = 0.025 },
	})
	Dress.window(F, -8.4, 5.1, 8.4, 1.45, { frame = INK, glass = GLASS_TEAL, cols = 4 })
	Dress.sign(F, -8.4, 6.45, 0.16, 8.6, 1.02, rgb(104, 58, 126), {
		{ text = "변호사 윤수빈", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	Dress.window(F, -8.4, 8.35, 8.4, 1.45, { frame = INK, glass = GLASS_DARK, cols = 4 })
	Dress.sign(F, -8.4, 9.85, 0.16, 8.6, 1.15, rgb(42, 44, 48), {
		{ text = "법무법인 태유", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	Dress.window(F, -8.4, 11.9, 8.4, 1.45, { frame = INK, glass = GLASS_DARK, cols = 4 })
	Dress.window(F, -8.4, 14.6, 8.4, 1.45, { frame = INK, glass = GLASS_DARK, cols = 4 })

	-- 중앙 로비·청록 계단실 커튼월(u = -3.4..1.4) + '부성빌딩'
	weldedCurtain(F, "CenterLobby", -1.0, 9.9, 0.1, 4.4, 12.6, 3, 7, frameW, rgb(106, 154, 146))
	Dress.sign(F, -1.0, 3.3, 0.16, 4.2, 0.72, rgb(186, 178, 172), {
		{ text = "부성빌딩", color = INK, sy = 0.62, thick = 0.03 },
	})
	shopGlass(F, -2.6, 0.6, 0.08, 2.7, 2, INK, GLASS_DARK, false, 0.16)

	-- 우측 베이(u = 1.4..13.4): 갈색 띠 + 노랑 '변호사 김지혜 법률사무소' + 3층 '시온산성교회'
	shopGlass(F, 2.0, 12.8, 0.08, 2.65, 5, INK, GLASS_DARK, false, 0.16)
	Dress.sign(F, 7.4, 3.4, 0.18, 11.4, 1.05, rgb(242, 214, 54), {
		{ text = "변호사 김지혜 법률사무소", color = INK, sy = 0.56, thick = 0.03 },
	})
	for _, lv in { 6.6, 10.2, 13.4 } do
		Dress.box(F, "BrownBand", 7.4, lv, 0.06, 11.8, 0.42, 0.1, brownBand)
	end
	Dress.window(F, 7.4, 5.2, 10.6, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 5 })
	Dress.sign(F, 7.4, 7.95, 0.18, 9.8, 1.15, rgb(48, 56, 68), {
		{ text = "시온산성교회", color = rgb(242, 218, 108), sy = 0.64, thick = 0.03 },
	})
	Dress.window(F, 7.4, 11.7, 10.6, 1.5, { frame = INK, glass = GLASS_DARK, cols = 5 })
	Dress.window(F, 7.4, 14.6, 10.6, 1.5, { frame = INK, glass = GLASS_DARK, cols = 5 })
	sideWins({ L, R, B }, { 5.2, 8.4, 11.7, 14.6 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.42, creamStone, rgb(64, 68, 74))
	Dress.plate(F, -3.1, "20-26")
end

-- ── 27) 강남5길 20-20: 변호사 이상호 · 대한법률구조공단 · ABC 당구클럽 (4층 3단 오피스) ──
Gangnam5Remaining["강남5길 20-20"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 13.8
	local darkWing: Dress.Look = { color = rgb(92, 90, 88), family = "slate_stone" }
	local beigeStone: Dress.Look = { color = rgb(194, 188, 178), family = "granite_panel" }
	local perfWhite: Dress.Look = { color = rgb(228, 230, 234), family = "metal_panel" }

	-- 좌 흑회색 계단동 + 중앙 베이지 석재 본관 + 우 백색 타공패널 날개
	Dress.mass(F, "WingL", -h, -6.6, 0, TOP, 0, b.D, darkWing)
	Dress.mass(F, "CenterBody", -6.6, 5.6, 0, TOP, 0, b.D, beigeStone)
	Dress.mass(F, "WingR", 5.6, h, 3.4, TOP, 0, b.D, perfWhite)
	Dress.mass(F, "WingRBase", 5.6, h, 0, 3.4, 0, b.D, beigeStone)

	-- 중앙 1층 좌 '변호사 이상호' + 우 넓은 전시 유리창
	shopGlass(F, -6.2, -1.2, 0.08, 2.55, 2, INK, GLASS_DARK, false)
	shopGlass(F, -0.4, 5.2, 0.08, 2.55, 3, INK, GLASS_DARK, false)
	Dress.sign(F, -3.7, 3.2, 0.16, 5.2, 0.85, rgb(44, 42, 40), {
		{ text = "변호사 이상호", color = rgb(236, 212, 132), sy = 0.58, thick = 0.03 },
	})
	-- 2층 민트 리본창 + '대한법률구조공단 안동출장소'
	Dress.window(F, -0.5, 5.35, 11.4, 1.55, { frame = WHITE, glass = GLASS_TEAL, cols = 6 })
	Dress.sign(F, -0.5, 6.72, 0.14, 11.2, 0.88, rgb(194, 188, 178), {
		{ text = "대한법률구조공단 안동출장소", color = INK, sy = 0.54, thick = 0.03 },
	})
	-- 3층 'ABC 당구클럽 3F' + 5색 당구공 원판 시트 + 4층 창
	Dress.window(F, -0.5, 8.95, 11.4, 1.6, { frame = INK, glass = GLASS_DARK, cols = 6 })
	local balls: { Color3 } = {
		rgb(212, 46, 52),
		rgb(46, 112, 192),
		rgb(236, 198, 48),
		rgb(48, 146, 82),
		rgb(228, 114, 42),
	}
	for i, bc in balls do
		Dress.box(F, "BallDot", 0.3 + (i - 1) * 1.05, 9.25, 0.12, 0.56, 0.56, 0.04, { color = bc })
	end
	Dress.sign(F, -0.5, 10.45, 0.16, 10.6, 0.92, rgb(48, 52, 58), {
		{ text = "ABC 당구클럽 3F", color = WHITE, sy = 0.62, thick = 0.03 },
	})
	Dress.window(F, -0.5, 12.3, 11.4, 1.35, { frame = INK, glass = GLASS_DARK, cols = 6 })
	-- 우측 백색 타공패널 1층 유리 + 좌측 날개 창
	shopGlass(F, 6.2, h - 0.6, 0.08, 2.55, 2, INK, GLASS_DARK, false)
	Dress.window(F, -9.2, 5.35, 2.2, 1.4, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, -9.2, 8.95, 2.2, 1.4, { frame = INK, glass = GLASS_DARK, cols = 2 })
	sideWins({ L, R, B }, { 5.3, 8.9, 12.2 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.38, beigeStone, rgb(54, 58, 64))
	Dress.plate(F, h - 0.85, "20-20")
end

-- ── 28) 강남5길 15: 안동헬스 · 독도 해물 알찜 · 모바일 스퀘어 (2층 흑청록 유리 코너 + 동측 박공 타워) ──
Gangnam5Remaining["강남5길 15"] = function(model: Model)
	local doorU = -2.5
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local darkAlum: Dress.Look = { color = rgb(40, 42, 46), family = "metal_panel" }
	local frameD: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local tealGlass = rgb(44, 96, 102)

	-- F=남(실내 출입문 doorU=-2.5), B=북(강남5길 정면), L=서(강남1길 코너), R=동
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, darkAlum)
	finishGround(model, b, hasInt, doorU, darkAlum, {
		{ u0 = -8.1, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 3.0, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -8.1, doorU - 0.95, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, 3.0, 0.1, 2.52, 2, INK, GLASS_DARK, hasInt)

	-- B(북면, 강남5길, 폭 17.3m): 동쪽(-u) 흑색 박공 타워 + 중앙 '독도 해물 알찜' + 서쪽(+u) 코너 유리 (Side1F 0.12 바깥)
	Dress.box(B, "EastTower", -h + 1.5, 4.6, -1.6, 3.0, 9.2, 3.2, darkAlum, true)
	Dress.sign(B, -h + 1.5, 5.4, 0.18, 2.2, 4.6, rgb(36, 38, 42), {
		{ text = "안\n동\n헬\n스", color = rgb(212, 216, 220), sy = 0.82, thick = 0.025 },
	})
	weldedCurtain(B, "GymGlassN", 1.5, 4.9, 0.08, 13.6, 2.4, 7, 2, frameD, tealGlass)
	Dress.sign(B, 1.5, 6.72, 0.16, 13.8, 1.02, rgb(36, 38, 42), {
		{ text = "PREMIUM FITNESS", color = rgb(186, 192, 198), y = 0.18, sy = 0.18 },
		{ text = "안동헬스", color = WHITE, y = 0.62, sy = 0.56, thick = 0.03 },
	})
	shopGlass(B, -5.2, 0.3, 0.08, 2.48, 3, INK, GLASS_DARK, false, 0.15)
	Dress.sign(B, -2.45, 3.16, 0.19, 5.6, 0.95, WHITE, {
		{ text = "독도 해물 알찜", color = rgb(28, 46, 108), sy = 0.58, thick = 0.03 },
	})
	shopGlass(B, 0.6, h - 0.3, 0.08, 2.48, 4, INK, tealGlass, false, 0.15)
	Dress.sign(B, 4.4, 3.16, 0.19, 7.6, 0.88, rgb(48, 52, 58), {
		{ text = "모바일 스퀘어", color = WHITE, sy = 0.56, thick = 0.025 },
	})

	-- L(서면, 강남1길 코너, 폭 13.1m): 2층 '안동헬스' 유리 + 1층 '모바일 스퀘어' (Side1F 0.12 바깥)
	weldedCurtain(L, "GymGlassW", 0, 4.9, 0.08, b.D - 0.8, 2.4, 6, 2, frameD, tealGlass)
	Dress.sign(L, 0, 6.72, 0.16, b.D - 0.6, 1.02, rgb(36, 38, 42), {
		{ text = "PREMIUM FITNESS", color = rgb(186, 192, 198), y = 0.18, sy = 0.18 },
		{ text = "안동헬스", color = WHITE, y = 0.62, sy = 0.56, thick = 0.03 },
	})
	shopGlass(L, -b.D / 2 + 0.4, b.D / 2 - 0.4, 0.08, 2.48, 5, INK, tealGlass, false, 0.15)
	Dress.sign(L, 0, 3.16, 0.19, b.D - 0.6, 0.88, rgb(48, 52, 58), {
		{
			text = "모바일 스퀘어 · 통신 대리점",
			color = WHITE,
			sy = 0.52,
			thick = 0.025,
		},
	})
	sideWins({ F, R }, { 5.1 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.32, darkAlum, rgb(28, 30, 34))
	Dress.plate(B, h - 0.45, "15")
end

-- ── 29) 강남5길 9: 꾸석지 돌판 한우 (무광 흑색 2층 판넬 홀 + 크림 대형 간판 + 적색 어닝, 서향 doorAt=5.2) ──
Gangnam5Remaining["강남5길 9"] = function(model: Model)
	local doorU = 5.2
	local b, hasInt = openModel(model, { doorAt = doorU })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local blackHall: Dress.Look = { color = rgb(32, 34, 38), family = "metal_panel" }
	local yellowTrim: Dress.Look = { color = rgb(228, 178, 36), material = METAL }

	-- F=서(옆 진입로, doorAt=5.2 실내 통과), L=북(강남5길 정면, 폭 18.9m)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, blackHall)
	finishGround(model, b, hasInt, doorU, blackHall, {
		{ u0 = -3.4, u1 = doorU - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = doorU + 0.95, u1 = 7.6, v0 = 0.08, v1 = 2.55 },
	})
	shopGlass(F, -3.4, doorU - 0.95, 0.1, 2.52, 2, rgb(228, 178, 36), GLASS_DARK, hasInt)
	shopGlass(F, doorU + 0.95, 7.6, 0.1, 2.52, 2, rgb(228, 178, 36), GLASS_DARK, hasInt)
	Dress.box(F, "SideDoorFrame", doorU, 2.66, 0.16, 2.2, 0.18, 0.16, yellowTrim)

	-- L(북면, 강남5길 정면, 폭 18.9m): 대형 크림 '꾸석지 돌판 한우' 간판 + 적색 어닝 + 황금 메뉴 띠 + 우측 노랑 문틀 (Side1F 0.12 바깥)
	Dress.sign(L, -2.0, 4.05, 0.19, 12.6, 1.55, rgb(228, 218, 202), {
		{
			text = "꾸석지 돌판 한우",
			color = INK,
			x = 0.42,
			sx = 0.72,
			sy = 0.68,
			thick = 0.03,
		},
		{
			text = "육회비빔밥",
			color = rgb(176, 32, 38),
			x = 0.87,
			sx = 0.22,
			sy = 0.44,
			thick = 0.025,
		},
	})
	Dress.awning(L, -2.2, 2.82, 12.2, 0.42, 0.44, rgb(192, 34, 42))
	shopGlass(L, -8.2, 3.8, 0.1, 2.55, 6, rgb(172, 124, 52), rgb(164, 126, 62), false, 0.15)
	Dress.sign(L, -2.2, 1.72, 0.2, 11.4, 0.72, rgb(224, 176, 48), {
		{
			text = "한우 등심 · 갈비살 · 육회비빔밥",
			color = rgb(72, 32, 24),
			sy = 0.56,
			thick = 0.025,
		},
	})
	-- 우측 출입구 노랑 프레임 알코브
	shopGlass(L, 5.2, 8.4, 0.08, 2.55, 2, rgb(228, 178, 36), GLASS_DARK, false, 0.15)
	Dress.box(L, "MainDoorTop", 6.8, 2.65, 0.18, 3.4, 0.16, 0.16, yellowTrim)
	sideWins({ R, B }, { 4.8 }, INK, GLASS_DARK)
	Dress.parapet(b, TOP, 0.28, blackHall, rgb(24, 26, 30))
	Dress.plate(L, 8.8, "9")
end

return Gangnam5Remaining
