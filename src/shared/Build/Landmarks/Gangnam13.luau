--!strict
-- 강남13길 건물 7동 전면 감사·업그레이드 (BACKLOG J1 + EXPERT_FACADE.md + #220 리뷰 반영).
-- 대상:
--   1~4) 강남13길 36 (×4: 천주교 정하동성당 본당 vw-257 · 전면 교리동 vw-254 · 동측 마당/사목동 vw-256 · 북동 교육동 vw-255)
--   5) 강남13길 35 (한우의 명가 소우촌 동부, vw-253)
--   6) 강남13길 31 (채 움 한식당, vw-252)
--   7) 강남13길 29 (박공 석재 공방·셔터, vw-251)
-- 근거: PAIRS/Gangnam13__강남13길_36.jpg + 네이버 거리뷰 18개 앵글(2026-12-27 열람):
--   xlB5q_biX6MWPpVBGEWRlg, rVRjs8y3PqPc10GSf-HgpA, zuiAo_q71sNMUK14u7q9Sw, O1nPIR_MdNbn_m43INsSbA,
--   gfSByPoVsLklCKRZ4jk15g, vh7AbQwQlBLe5raybuqMoA, nkOiCqgiWKdBBTQyHQeTfg, cJXPv6OfCdvFrxpwMhiMCA,
--   zTYbk1SH__YNiJR7jzeBPw, RVfULeQuxwbf4QjeQUrn0A, j79ZS7LTPQ7Uy80CU7nJYw, Wc12EAxakFrnTCfBqWvw6g,
--   sm1S5o3FcQmIptjQX5aQcA, Z0dQ7Hv-AQ4_4fJq_QvEmA, E5iA6qOagPfnt3cdUagDdA.
-- 규칙(#220):
--   * granite_panel 은 d84a1fb 네이티브 600mm 줄눈 사용 → 수동 줄눈 0건(금속 사이딩/목재 루버/벽돌만 용접 리브).
--   * 그늘 기준 석재 톤(rgb 150~168, 기단 70~78), 간판 글자 높이 55~75%, 자연 유리 틴트(Dress glassTone 자동 보정).
--   * Dress.weld look.color 는 반드시 Color3. LeafyGrass·구형 관목·BalconyRail·전화번호·제3자 로고 0건.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new

local WHITE = rgb(244, 244, 240)
local INK = rgb(30, 32, 36)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local NEON = Enum.Material.Neon
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"
-- #220 규칙: Dress.window / reflect > 0.05 는 glassTone 이 자동 어둡게 보정하므로 사진 본연의 자연 유리색 전달
local GLASS_BLUE = rgb(88, 122, 138)
local GLASS_TEAL = rgb(82, 118, 112)
local GLASS_DARK = rgb(62, 74, 82)
local PIPE_SILVER = rgb(174, 178, 184)
local GAS_YELLOW = rgb(214, 182, 62)
local WARM_GLOW = rgb(255, 228, 174)
local STAIN_COL = rgb(78, 76, 72)

local Gangnam13: { [string]: (Model) -> () } = {}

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
			marker.Size = V(1, 1, 1)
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

-- ============================================================================
-- 공용 디테일 헬퍼(EXPERT_FACADE.md + #220 리뷰 준수)
-- ============================================================================

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이) + 순수 영문 BuilderSans ExtraBold + noRichText 지원
local function fitSignCanvas(signPart: Instance?, canvasH: number, opts: { noRichText: boolean? }?)
	if not signPart then
		return
	end
	local sg = signPart:FindFirstChildWhichIsA("SurfaceGui", true)
	if not sg then
		return
	end
	local host = sg.Parent
	local hPx = math.clamp(math.floor(canvasH + 0.5), 96, 320)
	if host and host:IsA("BasePart") then
		local oldH = sg.CanvasSize.Y
		local aspect = math.max(0.4, host.Size.X / math.max(0.05, host.Size.Y))
		local wPx = math.clamp(math.floor(hPx * aspect + 0.5), 96, 2048)
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.CanvasSize = Vector2.new(wPx, hPx)
		local ratio = hPx / math.max(oldH, 1)
		for _, desc in sg:GetDescendants() do
			if desc:IsA("UIStroke") then
				desc.Thickness = math.max(1, desc.Thickness * ratio)
			end
		end
	end
	for _, desc in sg:GetDescendants() do
		if desc:IsA("TextLabel") then
			if opts and opts.noRichText then
				desc.RichText = false
			end
			desc.TextScaled = true
			local plain = string.gsub(desc.Text, "<[^>]+>", "")
			local ascii, total = 0, 0
			for idx = 1, #plain do
				local bVal = string.byte(plain, idx)
				if bVal > 32 then
					total += 1
					if bVal < 128 then
						ascii += 1
					end
				end
			end
			if total > 0 and ascii / total >= 0.65 then
				desc.FontFace =
					Font.new(FONT_LATIN_BOLD, Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal)
			end
		end
	end
end

-- 용접 리브·줄눈(1파트 Union; granite_panel 외벽에는 절대 호출 금지! look.color 는 반드시 Color3)
local function weldedRibs(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number?,
	du: number?,
	wOff: number,
	color: Color3,
	mat: Enum.Material?,
	thick: number?,
	proj: number?
)
	local pieces: { BasePart } = {}
	local th = thick or 0.02
	local pr = proj or 0.02
	local spanU, spanV = u1 - u0, v1 - v0
	local midU, midV = (u0 + u1) / 2, (v0 + v1) / 2
	if dv and dv > 0 then
		local y = v0
		while y <= v1 + 0.01 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(spanU, th, pr) * SPM
			p.Position = V(0, y - midV, 0) * SPM
			p.Parent = f.parent
			table.insert(pieces, p)
			y += dv
		end
	end
	if du and du > 0 then
		local x = u0 + du * 0.5
		while x <= u1 - 0.08 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(th, spanV, pr) * SPM
			p.Position = V(x - midU, 0, 0) * SPM
			p.Parent = f.parent
			table.insert(pieces, p)
			x += du
		end
	end
	if #pieces == 0 then
		return
	end
	local look: Dress.Look = { color = color, material = mat or METAL }
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.CastShadow = false
	mesh.CFrame = f.cf * CFrame.new(V(midU, midV, wOff) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 창문 방범창(1파트 Union, look.color = Color3)
local function windowGrille(
	f: Dress.Face,
	u: number,
	v: number,
	wOff: number,
	su: number,
	sv: number,
	color: Color3
)
	local pieces: { BasePart } = {}
	local function addP(sz: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sz * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	for _, dy in { -sv * 0.42, 0, sv * 0.42 } do
		addP(V(su, 0.025, 0.025), V(0, dy, 0))
	end
	local cols = math.max(4, math.round(su / 0.18))
	for i = 0, cols do
		addP(V(0.022, sv, 0.022), V(-su / 2 + su * i / cols, 0, 0))
	end
	local mesh, center = Dress.weld(pieces, "SecurityGrille", { color = color, material = METAL })
	mesh.CanCollide = false
	mesh.CastShadow = false
	mesh.CFrame = f.cf * CFrame.new(V(u, v, wOff) * SPM) * center
	mesh.Parent = f.parent
end

-- 성당 경계 녹색 메쉬 펜스(1파트 용접, look.color = Color3, BalconyRail 이름 회피)
local function greenMeshFence(
	f: Dress.Face,
	u0: number,
	u1: number,
	vBase: number,
	wOff: number,
	height: number
)
	local greenCol = rgb(66, 134, 72)
	local green: Dress.Look = { color = greenCol, material = METAL }
	local pieces: { BasePart } = {}
	local w = u1 - u0
	local mid = (u0 + u1) / 2
	local function addP(sz: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sz * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	for _, frac in { 0.06, 0.36, 0.68, 0.96 } do
		addP(V(w, 0.036, 0.032), V(0, height * frac, 0))
	end
	local posts = math.max(4, math.floor(w / 1.8))
	for i = 0, posts do
		addP(V(0.06, height, 0.06), V(-w / 2 + w * i / posts, height / 2, 0))
	end
	local wires = math.max(8, math.floor(w / 0.45))
	for i = 1, wires - 1 do
		addP(V(0.018, height * 0.92, 0.018), V(-w / 2 + w * i / wires, height / 2, 0))
	end
	local fence, center = Dress.weld(pieces, "ChurchFence", green)
	fence.CanCollide = true
	fence.CFrame = f.cf * CFrame.new(V(mid, vBase, wOff) * SPM) * center
	fence.Parent = f.parent
end

-- 실사 PBR 관목·화분 식생(MeshTemplates.placeShrub 전용, 구형/LeafyGrass 0건)
local function placeShrubOnFace(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local wp = (f.cf * CFrame.new(V(u, v, w) * SPM)).Position / SPM
	local look = f.cf.LookVector
	local yaw = math.atan2(look.X, look.Z)
	MeshTemplates.placeShrub(f.parent, {
		positionM = wp,
		sizeM = V(sx, sy, sz),
		yawRad = yaw,
		color = color,
		kind = kind or "boxwood",
		role = "LandmarkFoliage",
		name = name,
		canCollide = false,
		castShadow = sy > 0.45,
	})
end

local function pottedPlant(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	potW: number,
	potH: number,
	potCol: Color3,
	leafCol: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local potLook: Dress.Look = { color = potCol, material = CONCRETE }
	Dress.box(f, "PlantPot", u, v0 + potH * 0.45, w, potW, potH * 0.9, potW, potLook)
	Dress.box(f, "PotRim", u, v0 + potH * 0.92, w, potW + 0.05, 0.05, potW + 0.05, potLook)
	Dress.box(f, "PotSoil", u, v0 + potH - 0.02, w, potW - 0.04, 0.03, potW - 0.04, {
		color = rgb(72, 58, 44),
		material = Enum.Material.Ground,
	})
	placeShrubOnFace(
		f,
		"PotFoliage",
		u,
		v0 + potH - 0.02,
		w,
		potW * 1.4,
		potH * 1.3 + 0.14,
		potW * 1.4,
		leafCol,
		kind or "pot_plant"
	)
end

local function placeTreeOnFace(
	f: Dress.Face,
	kind: string,
	u: number,
	v: number,
	w: number,
	h: number,
	yaw: number
)
	local wp = (f.cf * CFrame.new(V(u, v, w) * SPM)).Position / SPM
	MeshTemplates.place(
		kind,
		f.parent,
		{
			positionM = wp,
			targetHeightM = h,
			yawRad = yaw,
			role = "LandmarkTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)
end

-- 고밀도 창문(창대 + 창대 하단 빗물 얼룩 + 옵션 방범창)
local function windowRich(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3?,
		glass: Color3?,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Color3?,
		stain: boolean?,
		grille: Color3?,
	}?
)
	local o = opts or {}
	local wOff = o.w or 0
	Dress.window(f, u, v, su, sv, {
		frame = o.frame or INK,
		glass = o.glass or GLASS_BLUE,
		cols = o.cols or 2,
		rows = o.rows or 1,
		w = wOff,
		sill = o.sill or rgb(156, 154, 150),
	})
	if o.grille then
		windowGrille(f, u, v, wOff + 0.13, su - 0.06, sv - 0.06, o.grille)
	end
	if o.stain ~= false then
		for _, s in { -1, 1 } do
			local st = Dress.box(
				f,
				"RainStain",
				u + s * (su * 0.44),
				v - sv * 0.5 - 0.34,
				wOff + 0.014,
				0.14,
				0.42,
				0.01,
				{ color = STAIN_COL }
			)
			st.Transparency = 0.7
			st.CastShadow = false
		end
	end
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
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.16 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	local mw = if solid then wz + 0.02 else wz + 0.03
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, mw, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullionTop", mid, v1 - 0.03, mw, w, 0.055, 0.06, fl)
	Dress.box(f, "ShopKickplate", mid, v0 + 0.06, mw, w, 0.12, 0.06, fl)
end

-- 개방 상가 출입문 풀 트림(door ± 0.95m 100% 통과 가능, CanCollide=false)
local function shopDoorTrim(
	f: Dress.Face,
	doorU: number,
	v0: number,
	v1: number,
	frameCol: Color3,
	opts: {
		matY: number?,
		shutter: boolean?,
		wOff: number?,
		openLeafCol: Color3?,
	}?
)
	local o = opts or {}
	local w = o.wOff or 0.08
	local flook: Dress.Look = { color = frameCol, material = METAL }
	local st: Dress.Look = { color = PIPE_SILVER, material = METAL }
	local h = v1 - v0
	for _, s in { -1, 1 } do
		Dress.box(f, "DoorJamb", doorU + s * 0.97, v0 + h / 2, w + 0.03, 0.07, h, 0.14, flook)
	end
	Dress.box(f, "DoorTransom", doorU, v1 + 0.05, w + 0.03, 2.02, 0.1, 0.14, flook)
	Dress.box(f, "DoorThreshold", doorU, v0 + 0.012, w + 0.04, 1.94, 0.024, 0.18, st)
	Dress.box(f, "DoorHandleBar", doorU + 0.89, v0 + 1.05, w + 0.11, 0.04, 0.52, 0.06, st)
	Dress.box(f, "DoorPushPlate", doorU + 0.89, v0 + 1.05, w + 0.07, 0.08, 0.32, 0.02, st)
	if o.openLeafCol then
		-- 문 좌측 안쪽으로 활짝 열린 흰 문짝 장식(통행 방해 0건, CanCollide=false)
		Dress.box(f, "OpenDoorLeaf", doorU - 0.92, v0 + h / 2, w + 0.38, 0.05, h - 0.06, 0.72, {
			color = o.openLeafCol,
			material = METAL,
		})
	end
	Dress.box(f, "DoorMat", doorU, o.matY or 0.04, w + 0.44, 1.32, 0.022, 0.68, {
		color = rgb(44, 46, 50),
		material = Enum.Material.Fabric,
	})
	if o.shutter then
		Dress.box(f, "ShutterBox", doorU, v1 + 0.14, w + 0.1, 2.04, 0.18, 0.18, {
			color = rgb(186, 188, 192),
			material = METAL,
		})
	end
end

-- 비개방 출입문 풀 어셈블리
local function closedDoorDetail(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	dw: number,
	dh: number,
	frameCol: Color3,
	leafCol: Color3,
	opts: { glass: boolean?, keypad: boolean?, mat: boolean? }?
)
	local o = opts or {}
	local flook: Dress.Look = { color = frameCol, material = METAL }
	local llook: Dress.Look = { color = leafCol, material = METAL }
	local st: Dress.Look = { color = PIPE_SILVER, material = METAL }
	Dress.box(f, "EntryFrameL", u - dw / 2 - 0.04, v0 + dh / 2, w + 0.03, 0.08, dh, 0.12, flook)
	Dress.box(f, "EntryFrameR", u + dw / 2 + 0.04, v0 + dh / 2, w + 0.03, 0.08, dh, 0.12, flook)
	Dress.box(f, "EntryHeader", u, v0 + dh + 0.04, w + 0.03, dw + 0.16, 0.08, 0.12, flook)
	Dress.box(f, "EntryLeaf", u, v0 + dh / 2, w, dw, dh - 0.02, 0.05, llook)
	if o.glass then
		Dress.box(f, "EntryGlass", u, v0 + dh * 0.58, w + 0.028, dw * 0.68, dh * 0.64, 0.02, {
			color = GLASS_DARK,
			reflect = 0.18,
		})
	end
	Dress.box(f, "EntryHandle", u + dw * 0.34, v0 + 1.04, w + 0.07, 0.04, 0.38, 0.05, st)
	Dress.box(f, "EntryPush", u + dw * 0.34, v0 + 1.04, w + 0.04, 0.08, 0.24, 0.02, st)
	if o.keypad then
		Dress.box(f, "EntryKeypad", u + dw / 2 + 0.16, v0 + 1.28, w + 0.04, 0.13, 0.22, 0.05, {
			color = INK,
			material = METAL,
		})
	end
	if o.mat then
		Dress.box(f, "EntryMat", u, v0 + 0.015, w + 0.42, dw * 0.88, 0.02, 0.56, {
			color = rgb(48, 50, 54),
			material = Enum.Material.Fabric,
		})
	end
end

-- 3분할 곡면 반원통형 폴리카보네이트 차양(29 공방 출입문 실측, Enum.Material.Glass 미사용)
local function curvedPolyCanopy(
	f: Dress.Face,
	u: number,
	v: number,
	wOff: number,
	su: number,
	out: number,
	color: Color3
)
	local trimLook: Dress.Look = { color = rgb(52, 56, 60), material = METAL }
	local sheetLook: Dress.Look = { color = color, material = Enum.Material.SmoothPlastic }
	local segs = {
		{ dz = out * 0.22, dy = 0.24, ang = math.rad(12), len = out * 0.44 },
		{ dz = out * 0.56, dy = 0.16, ang = math.rad(28), len = out * 0.42 },
		{ dz = out * 0.84, dy = 0.03, ang = math.rad(46), len = out * 0.40 },
	}
	for _, s in segs do
		local p =
			Dress.box(f, "CurvedCanopySeg", u, v + s.dy, wOff + s.dz, su, 0.035, s.len, sheetLook)
		p.CFrame = f.cf * CFrame.new(V(u, v + s.dy, wOff + s.dz) * SPM) * CFrame.Angles(s.ang, 0, 0)
	end
	Dress.box(f, "CurvedCanopyLip", u, v - 0.07, wOff + out * 0.97, su + 0.04, 0.05, 0.05, trimLook)
	for _, side in { -1, 1 } do
		Dress.box(
			f,
			"CurvedCanopyBracket",
			u + side * (su * 0.46),
			v + 0.08,
			wOff + out * 0.46,
			0.04,
			0.06,
			out * 0.92,
			trimLook
		)
	end
end

-- 에어컨 실외기 + L브래킷 + 팬 그릴 + 냉매 배관 호스
local function acUnit(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	hasBrackets: boolean?,
	hoseH: number?
)
	local bodyLook: Dress.Look = { color = rgb(224, 224, 220), material = METAL }
	local darkLook: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local hoseLook: Dress.Look = { color = rgb(56, 58, 62), material = CONCRETE }
	Dress.box(f, "ACBody", u, v, w + 0.18, 0.84, 0.62, 0.34, bodyLook)
	local fan = Dress.box(f, "ACFan", u - 0.14, v, w + 0.355, 0.03, 0.44, 0.44, darkLook)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(f, "ACPanel", u + 0.26, v, w + 0.355, 0.22, 0.46, 0.02, {
		color = rgb(196, 198, 202),
		material = METAL,
	})
	if hasBrackets ~= false then
		for _, s in { -0.3, 0.3 } do
			Dress.box(f, "ACBracketH", u + s, v - 0.34, w + 0.18, 0.05, 0.05, 0.36, darkLook)
			Dress.box(f, "ACBracketV", u + s, v - 0.52, w + 0.03, 0.05, 0.34, 0.05, darkLook)
		end
	end
	local hh = hoseH or 0.9
	Dress.box(f, "ACHose", u + 0.48, v + hh * 0.3, w + 0.08, 0.07, hh, 0.07, hoseLook)
	Dress.box(f, "ACGrommet", u + 0.48, v + hh * 0.75, w + 0.04, 0.12, 0.12, 0.08, darkLook)
end

-- 도시가스 배관 + 계량기 + 밸브
local function gasPipeAndMeter(f: Dress.Face, u: number, v0: number, v1: number, w: number)
	local pLook: Dress.Look = { color = GAS_YELLOW, material = METAL }
	local boxLook: Dress.Look = { color = rgb(206, 204, 198), material = METAL }
	local h = v1 - v0
	Dress.box(f, "GasPipe", u, (v0 + v1) / 2, w + 0.04, 0.05, h, 0.05, pLook)
	Dress.box(f, "GasMeter", u + 0.2, v0 + 1.45, w + 0.09, 0.28, 0.34, 0.16, boxLook)
	Dress.box(f, "GasDial", u + 0.2, v0 + 1.48, w + 0.175, 0.16, 0.11, 0.02, { color = WHITE })
	Dress.box(f, "GasValve", u + 0.08, v0 + 1.15, w + 0.06, 0.16, 0.04, 0.05, {
		color = rgb(198, 52, 42),
		material = METAL,
	})
end

-- 우수 선홈통
local function downpipe(f: Dress.Face, u: number, v0: number, v1: number, w: number, color: Color3?)
	local look: Dress.Look = { color = color or rgb(62, 66, 72), material = METAL }
	local h = v1 - v0
	Dress.box(f, "Downpipe", u, (v0 + v1) / 2, w + 0.05, 0.09, h, 0.09, look)
	Dress.box(f, "PipeHopper", u, v1 - 0.1, w + 0.08, 0.18, 0.2, 0.16, look)
	Dress.box(f, "PipeElbow", u, v0 + 0.14, w + 0.11, 0.1, 0.12, 0.16, look)
	for _, frac in { 0.25, 0.55, 0.82 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, w + 0.04, 0.14, 0.04, 0.11, look)
	end
end

local function ventCap(f: Dress.Face, u: number, v: number, w: number)
	local cap = Dress.box(f, "VentCap", u, v, w + 0.06, 0.12, 0.2, 0.2, {
		color = PIPE_SILVER,
		material = METAL,
	})
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
end

local function cableBox(f: Dress.Face, u: number, v: number, w: number)
	Dress.box(f, "CableBox", u, v, w + 0.07, 0.28, 0.38, 0.14, {
		color = rgb(196, 198, 202),
		material = METAL,
	})
	Dress.box(f, "CableConduit", u, v - 0.45, w + 0.03, 0.04, 0.6, 0.04, {
		color = rgb(138, 142, 148),
		material = METAL,
	})
end

local function cctvCam(f: Dress.Face, u: number, v: number, w: number)
	Dress.box(
		f,
		"CCTVBracket",
		u,
		v,
		w + 0.08,
		0.04,
		0.04,
		0.16,
		{ color = WHITE, material = METAL }
	)
	Dress.box(
		f,
		"CCTVBody",
		u,
		v - 0.03,
		w + 0.2,
		0.09,
		0.09,
		0.22,
		{ color = WHITE, material = METAL }
	)
	Dress.box(f, "CCTVLens", u, v - 0.03, w + 0.31, 0.06, 0.06, 0.02, { color = INK })
end

-- 한국형 도로명주소 건물번호판(강남13길 + 번지)
local function addrPlate(f: Dress.Face, u: number, v: number, w: number, numText: string)
	Dress.sign(f, u, v, w, 0.36, 0.32, rgb(28, 62, 118), {
		{ text = "강남13길", color = WHITE, y = 0.24, sy = 0.24 },
		{ text = numText, color = WHITE, y = 0.66, sy = 0.56, thick = 0.02 },
	}, { lit = false })
end

-- 옥상 설비(계단실 옥탑 + 스텐 원통 물탱크 + 환기 스택)
local function rooftopGear(
	f: Dress.Face,
	topY: number,
	depth: number,
	wallLook: Dress.Look,
	opts: { stairU: number?, tankU: number?, skipStair: boolean? }?
)
	local o = opts or {}
	local steel: Dress.Look = { color = rgb(194, 198, 204), material = METAL }
	local stand: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	local tu = o.tankU or 2.2
	Dress.box(f, "TankStand", tu, topY + 0.2, -(depth - 2.4), 1.1, 0.4, 1.1, stand)
	local tank = Dress.box(f, "WaterTank", tu, topY + 1.0, -(depth - 2.4), 1.25, 1.05, 1.05, steel)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	if not o.skipStair then
		local su = o.stairU or -2.6
		Dress.mass(
			f,
			"RoofStairHead",
			su - 1.35,
			su + 1.35,
			topY,
			topY + 2.3,
			depth - 3.6,
			depth - 0.9,
			wallLook
		)
		Dress.box(f, "RoofStairCap", su, topY + 2.38, -(depth - 2.25), 2.86, 0.14, 2.86, stand)
		Dress.box(f, "RoofStairDoor", su, topY + 0.98, -(depth - 3.62), 0.95, 1.92, 0.06, {
			color = rgb(118, 122, 126),
			material = METAL,
		})
	end
	local vent =
		Dress.box(f, "RoofVentStack", tu - 1.35, topY + 0.42, -(depth - 2.2), 0.84, 0.2, 0.2, stand)
	vent.Shape = Enum.PartType.Cylinder
	vent.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
end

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
			glazing(F, lo, door - 0.95, v0, v1, c, frame, tint, false, 0.06)
		end
		if hi - (door + 0.95) > 0.35 then
			local c = math.max(1, math.round((hi - (door + 0.95)) / 1.5))
			glazing(F, door + 0.95, hi, v0, v1, c, frame, tint, false, 0.06)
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
					true,
					0.155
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
					true,
					0.155
				)
			end
		end
	else
		-- hasShop == false: Ground1F 정면은 w=0.0 이므로 wOff=0.025 로 밀착하고 door ± 0.95 좌우로 분할!
		if door - 0.95 - g0 > 0.35 then
			local c = math.max(1, math.round((door - 0.95 - g0) / 1.5))
			glazing(F, g0, door - 0.95, v0, v1, c, frame, tint, true, 0.025)
		end
		if g1 - (door + 0.95) > 0.35 then
			local c = math.max(1, math.round((g1 - (door + 0.95)) / 1.5))
			glazing(F, door + 0.95, g1, v0, v1, c, frame, tint, true, 0.025)
		end
		Dress.box(F, "PortalDoorGlass", door, 1.24, 0.02, 1.88, 2.42, 0.03, {
			color = GLASS_DARK,
			reflect = 0.18,
		})
	end
end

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

-- ============================================================================
-- 1~4) 강남13길 36 (×4: 천주교 정하동성당 본당·전면 교리동·동측 마당/사목동·북동 교육동)
-- 근거: PAIRS/Gangnam13__강남13길_36.jpg + rVRjs8y3:111 · zuiAo_q7:111 · O1nPIR:110 ·
--       gfSByPoVsL:199 · vh7AbQwQlB:199 · nkOiCqgi:199 · zTYbk1SH:29 · RVfULeQu:24 · j79ZS7LT:18 · Wc12EAxak:16
-- ============================================================================
local CHURCH_SIDING: Dress.Look = { color = rgb(138, 144, 152), family = "metal_panel" }
local CHURCH_HALL_SIDING: Dress.Look = { color = rgb(102, 108, 116), family = "metal_panel" }
local CHURCH_SEAM_COL = rgb(104, 112, 120)
local CHURCH_HALL_SEAM_COL = rgb(76, 82, 90)
local CHURCH_ROOF: Dress.Look = { color = rgb(88, 96, 104), family = "roof_metal" }
local CHURCH_TEAL_ROOF: Dress.Look = { color = rgb(94, 138, 132), family = "roof_metal" }
local CHURCH_PLINTH: Dress.Look = { color = rgb(104, 106, 106), family = "painted_concrete" }
local CROSS_LOOK: Dress.Look = { color = rgb(40, 44, 50), material = METAL }

-- 1) 본당 (vw-257-016368, 17.3×24.2m, F=SSW 강남13길 박공, B=NNE 북측 골목 박공, L=WNW 강남14길, R=ESE 동측 마당)
local function buildChurchSanctuary(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local h, EAVE, RISE = b.W / 2, 5.5, 2.35

	Dress.mass(F, "SanctuaryWall", -h, h, 0, EAVE, 0, b.D, CHURCH_SIDING)
	Dress.box(F, "PlinthF", 0, 0.3, 0.04, b.W + 0.08, 0.6, 0.08, CHURCH_PLINTH)
	Dress.box(B, "PlinthB", 0, 0.3, 0.04, b.W + 0.08, 0.6, 0.08, CHURCH_PLINTH)
	Dress.gable(F, "GableF", EAVE, b.W, RISE, 0.26, CHURCH_SIDING)
	Dress.gable(B, "GableB", EAVE, b.W, RISE, 0.26, CHURCH_SIDING)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.36, CHURCH_ROOF, 1.25)

	-- 4면 금속 가로 사이딩 이음매 리브(각 1파트 Union)
	for _, sf in { F, B, L, R } do
		weldedRibs(
			sf,
			"ChurchSidingSeams",
			-sf.width / 2 + 0.12,
			sf.width / 2 - 0.12,
			0.75,
			EAVE - 0.15,
			0.38,
			nil,
			0.015,
			CHURCH_SEAM_COL,
			METAL,
			0.016,
			0.014
		)
	end
	-- 처마 물받이 홈통
	for _, sf in { L, R } do
		Dress.box(sf, "EaveGutter", 0, EAVE - 0.04, 0.24, sf.width + 0.4, 0.1, 0.12, CHURCH_ROOF)
	end

	-- 시그니처 켈틱 링 십자가(PAIRS 36 & RVfULeQu:24 실측: 교차부 원형 링이 있는 흑철 십자가 + 받침대!)
	Dress.box(F, "CrossPedestal", 0, EAVE + RISE + 0.14, 0.08, 0.32, 0.28, 0.24, CHURCH_SIDING)
	Dress.box(F, "CrossV", 0, EAVE + RISE + 1.1, 0.08, 0.12, 1.95, 0.1, CROSS_LOOK)
	Dress.box(F, "CrossH", 0, EAVE + RISE + 1.42, 0.08, 1.18, 0.12, 0.1, CROSS_LOOK)
	-- 원형 링(8각 용접 링 1파트)
	local ringPieces: { BasePart } = {}
	local rRad = 0.36
	for k = 0, 7 do
		local ang = k * math.pi / 4
		local seg = Instance.new("Part")
		seg.Anchored = true
		seg.Size = V(0.3, 0.06, 0.08) * SPM
		seg.CFrame = CFrame.new(V(math.cos(ang) * rRad, math.sin(ang) * rRad, 0) * SPM)
			* CFrame.Angles(0, 0, ang + math.pi / 2)
		seg.Parent = F.parent
		table.insert(ringPieces, seg)
	end
	local cRing, rCenter =
		Dress.weld(ringPieces, "CrossRing", { color = rgb(40, 44, 50), material = METAL })
	cRing.CanCollide = false
	cRing.CFrame = F.cf * CFrame.new(V(0, EAVE + RISE + 1.42, 0.08) * SPM) * rCenter
	cRing.Parent = F.parent

	-- 남측(F) 박공: '정하동성당' 단일행(Part 5 ~70% 선명한 글씨) + 시그니처 원형 장미창(PAIRS2/36 & RVfULeQu:24 실측!)
	local southChurchSign = Dress.sign(F, 0, EAVE + RISE * 0.62, 0.1, 5.8, 0.86, nil, {
		{ text = "정하동성당", color = rgb(24, 46, 86), sy = 0.78, thick = 0.036 },
	}, { lit = false })
	fitSignCanvas(southChurchSign, 108)
	local oculusFrame = Dress.box(F, "OculusFrame", 0, EAVE + RISE * 0.16, 0.08, 0.14, 1.08, 1.08, {
		color = WHITE,
		material = METAL,
	})
	oculusFrame.Shape = Enum.PartType.Cylinder
	oculusFrame.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local oculusGlass = Dress.box(F, "OculusGlass", 0, EAVE + RISE * 0.16, 0.12, 0.08, 0.88, 0.88, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	oculusGlass.Shape = Enum.PartType.Cylinder
	oculusGlass.CFrame *= CFrame.Angles(0, math.pi / 2, 0)

	-- 북측(B) 박공(gfSByPoVsL:199 · VjXcPzdf:199 실측): 2행 '천주교 / 정하동성당' + 부속 창고 방범창 2개 + 콘크리트 옹벽·녹색 펜스
	local northChurchSign = Dress.sign(B, 0, EAVE + RISE * 0.52, 0.1, 5.8, 1.3, nil, {
		{ text = "천주교", color = rgb(24, 46, 86), y = 0.24, sy = 0.36, thick = 0.03 },
		{ text = "정하동성당", color = rgb(24, 46, 86), y = 0.7, sy = 0.48, thick = 0.036 },
	}, { lit = false })
	fitSignCanvas(northChurchSign, 152)
	Dress.mass(B, "NorthUtilityShed", -h + 0.6, 2.2, 0, 2.85, -1.8, 0, {
		color = rgb(124, 128, 132),
		family = "metal_panel",
	})
	Dress.box(B, "NorthShedRoof", (-h + 2.8) / 2, 2.94, 0.95, h + 1.9, 0.18, 2.15, {
		color = rgb(54, 58, 64),
		family = "roof_metal",
	})
	weldedRibs(
		B,
		"NorthShedSeams",
		-h + 0.7,
		2.1,
		0.2,
		2.75,
		nil,
		0.36,
		1.82,
		rgb(88, 92, 96),
		METAL,
		0.02,
		0.02
	)
	-- VjXcPzdf:199 실측: 북측 컨테이너 창고 백색 2분할 방범창 2개(각 2파트 용접!)
	for _, swu in { -4.2, 0.2 } do
		Dress.box(B, "WindowGlass", swu, 1.78, 1.84, 1.05, 0.85, 0.03, {
			color = GLASS_BLUE,
			reflect = 0.18,
		})
		local wLook: Dress.Look = { color = WHITE, material = METAL }
		local wp: { BasePart } = {
			Dress.box(B, "SwT", swu, 2.22, 1.855, 1.13, 0.06, 0.07, wLook),
			Dress.box(B, "SwB", swu, 1.34, 1.855, 1.13, 0.06, 0.07, wLook),
			Dress.box(B, "SwL", swu - 0.535, 1.78, 1.855, 0.06, 0.88, 0.07, wLook),
			Dress.box(B, "SwR", swu + 0.535, 1.78, 1.855, 0.06, 0.88, 0.07, wLook),
			Dress.box(B, "SwM", swu, 1.78, 1.865, 0.045, 0.85, 0.06, wLook),
		}
		for bi = -2, 2 do
			table.insert(
				wp,
				Dress.box(B, "SwBar", swu + bi * 0.2, 1.78, 1.89, 0.022, 0.82, 0.022, wLook)
			)
		end
		local swMesh = Dress.weld(wp, "NorthShedBarWindow", wLook)
		swMesh.CanCollide = false
		swMesh.Parent = B.parent
	end
	Dress.box(
		B,
		"NorthSanctuaryRetain",
		0.72,
		0.455,
		2.16,
		b.W + 1.52,
		0.99,
		0.26,
		CHURCH_PLINTH,
		true
	)
	Dress.box(B, "NorthSanctuaryCoping", 0.72, 0.97, 2.16, b.W + 1.56, 0.06, 0.3, {
		color = rgb(134, 136, 134),
		material = CONCRETE,
	}, true)
	Dress.box(B, "NorthSanctuaryEarth", 0.72, 0.455, 1.92, b.W + 1.32, 0.99, 0.26, {
		color = rgb(90, 80, 64),
		material = Enum.Material.Ground,
	}, true)
	greenMeshFence(B, -h + 0.1, h + 1.36, 0.98, 2.18, 1.25)

	-- 남측 출입구 현관(개방 포치 캐노피 + 유리문) + 좌우 예배당 창
	glazing(F, -2.2, 2.2, 0.14, 2.65, 2, WHITE, GLASS_BLUE, true, 0.1)
	Dress.box(F, "PorchCanopy", 0, 2.88, 0.45, 5.4, 0.18, 0.9, CHURCH_TEAL_ROOF)
	for _, wu in { -5.4, 5.4 } do
		windowRich(
			F,
			wu,
			2.55,
			1.8,
			1.65,
			{ frame = WHITE, glass = GLASS_BLUE, cols = 2, grille = WHITE }
		)
	end

	-- 동·서 측면 2단 창열(zuiAo_q7:111 · O1nPIR:110 · Wc12EAxak:16 실측: 1층 방범창 4열 + 2층 고측창 4열!)
	for _, sf in { L, R } do
		for _, wu in { -7.6, -2.6, 2.6, 7.6 } do
			windowRich(sf, wu, 1.85, 1.72, 1.18, {
				frame = WHITE,
				glass = GLASS_BLUE,
				cols = 2,
				grille = WHITE,
				stain = false,
			})
			windowRich(sf, wu, 4.45, 1.48, 0.62, {
				frame = WHITE,
				glass = GLASS_BLUE,
				cols = 2,
				stain = false,
			})
		end
		downpipe(sf, sf.width / 2 - 0.35, 0.1, EAVE, 0.04, WHITE)
		downpipe(sf, -sf.width / 2 + 0.35, 0.1, EAVE, 0.04, WHITE)
	end
	-- 서측(L, 강남14길 변 PAIRS2/36 · O1nPIR:110 · gfSByPoVsL:199 실측):
	-- 지상 실외기 2대 + 콘크리트 경계 기단/북측 옹벽 + 녹색 메쉬 펜스 + 밀집 상록 침엽수(소나무·측백) 열식!
	acUnit(L, -3.5, 0.52, 0.04, false, 0.85)
	acUnit(L, 3.2, 0.52, 0.04, false, 0.85)
	gasPipeAndMeter(R, -9.2, 0.15, 4.4, 0.04)
	ventCap(R, 4.2, 3.3, 0.04)
	-- 서측 북단 옹벽(0.95m, 북측 옹벽 내면 B.w=2.03 에 0mm 틈새로 밀착 접합하여 코너 Z-fighting 방지) + 남측 낮은 콘크리트 경계석(0.24m) 위 녹색 메쉬 펜스
	Dress.box(L, "WestNorthRetain", -8.565, 0.455, 1.35, 11.13, 0.99, 0.24, CHURCH_PLINTH, true)
	Dress.box(L, "WestNorthCoping", -8.55, 0.97, 1.35, 11.1, 0.06, 0.28, {
		color = rgb(134, 136, 134),
		material = CONCRETE,
	}, true)
	Dress.box(L, "WestSouthFooting", 4.5, 0.10, 1.35, 15.0, 0.28, 0.24, CHURCH_PLINTH, true)
	greenMeshFence(L, -14.1, -3.0, 0.98, 1.35, 1.25)
	greenMeshFence(L, -3.0, L.width / 2 - 0.1, 0.24, 1.35, 1.25)
	for i, tu in { -9.4, -5.8, -2.2, 1.4, 5.0, 8.6 } do
		local cH = if i % 2 == 0 then 4.9 else 4.5
		placeShrubOnFace(
			L,
			"SanctuaryConifer",
			tu,
			0.02,
			0.72,
			1.68,
			cH,
			1.68,
			if i % 2 == 0 then rgb(36, 66, 34) else rgb(42, 74, 38),
			"pine_dwarf"
		)
	end
	-- 북서 코너 대형 소나무 1주(gfSByPoVsL:199 중앙 실측!)
	placeTreeOnFace(L, "Tree_Pine", -10.8, 0.02, 0.78, 5.8, 0.7)
	addrPlate(F, -h + 0.58, 1.98, 0.14, "36")
end

-- 2) 남서측 전면 교리동 (vw-254-046546, 12.8×4.8m, RVfULeQu:24 · zTYbk1SH:29 실측:
--    어두운 청회색 수평 패널 + 단경사 민트청록 스탠딩심 금속 지붕(박공 없음!) + 방범창 + 코너 대형 측백 2주)
local function buildChurchFrontHall(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.36, 0, 0.93))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 3.35

	Dress.mass(F, "HallWall", -h, h, 0, TOP, 0.35, b.D, CHURCH_HALL_SIDING)
	Dress.box(F, "HallPlinth", 0, 0.22, -0.32, b.W + 0.06, 0.44, 0.08, CHURCH_PLINTH)
	-- 실측(RVfULeQu:24 · zTYbk1SH:29): 남측(F)에서 북측 본당(B) 방향으로 완만히 올라가는 민트청록 단경사 금속 지붕!
	local roofD = b.D - 0.15
	local roofRise = 0.56
	local slopeAng = math.atan2(roofRise, roofD)
	local slopeLen = math.sqrt(roofD * roofD + roofRise * roofRise)
	local roofMidZ = -(0.2 + b.D) * 0.5
	local roofSlab = Dress.box(
		F,
		"HallMonoRoof",
		0,
		TOP + roofRise * 0.5 + 0.06,
		roofMidZ,
		b.W + 0.54,
		0.14,
		slopeLen + 0.36,
		CHURCH_TEAL_ROOF,
		true
	)
	roofSlab.CFrame = F.cf
		* CFrame.new(V(0, TOP + roofRise * 0.5 + 0.06, roofMidZ) * SPM)
		* CFrame.Angles(slopeAng, 0, 0)
	-- 지붕 스탠딩심 리브(1파트 용접, look.color = Color3)
	do
		local seamPieces: { BasePart } = {}
		local x = -h - 0.15
		while x <= h + 0.16 do
			local sp = Instance.new("Part")
			sp.Anchored = true
			sp.Size = V(0.036, 0.045, slopeLen + 0.28) * SPM
			sp.Position = V(x, 0, 0) * SPM
			sp.Parent = F.parent
			table.insert(seamPieces, sp)
			x += 0.95
		end
		local seamMesh, sCenter =
			Dress.weld(seamPieces, "HallRoofSeams", { color = rgb(72, 114, 108), material = METAL })
		seamMesh.CanCollide = false
		seamMesh.CastShadow = false
		seamMesh.CFrame = F.cf
			* CFrame.new(V(0, TOP + roofRise * 0.5 + 0.14, roofMidZ) * SPM)
			* CFrame.Angles(slopeAng, 0, 0)
			* sCenter
		seamMesh.Parent = F.parent
	end
	-- 사방 민트청록 처마 파시아 트림(좌우 측면도 단경사 +slopeAng 동일 각도로 밀착!) + 좌우 지붕 아래 삼각 막음벽
	Dress.box(F, "HallEaveTrimF", 0, TOP + 0.02, -0.14, b.W + 0.56, 0.18, 0.16, CHURCH_TEAL_ROOF)
	for _, side in { -1, 1 } do
		local trim = Dress.box(
			F,
			if side < 0 then "HallEaveTrimL" else "HallEaveTrimR",
			side * (h + 0.24),
			TOP + roofRise * 0.5 + 0.04,
			roofMidZ,
			0.14,
			0.2,
			slopeLen + 0.36,
			CHURCH_TEAL_ROOF
		)
		trim.CFrame = F.cf
			* CFrame.new(V(side * (h + 0.24), TOP + roofRise * 0.5 + 0.04, roofMidZ) * SPM)
			* CFrame.Angles(slopeAng, 0, 0)
		local filler = Instance.new("WedgePart")
		filler.Name = if side < 0 then "HallRoofFillL" else "HallRoofFillR"
		filler.Anchored = true
		filler.CanCollide = false
		filler.CanTouch = false
		filler.Size = V(0.24, roofRise, roofD) * SPM
		filler.CFrame = F.cf
			* CFrame.new(V(side * (h - 0.12), TOP + roofRise * 0.5, -(0.35 + b.D) * 0.5) * SPM)
			* CFrame.Angles(0, math.pi, 0)
		filler.Color = CHURCH_HALL_SIDING.color
		filler.Material = METAL
		filler.Parent = F.parent
	end
	weldedRibs(
		F,
		"HallSidingSeams",
		-h + 0.1,
		h - 0.1,
		0.55,
		TOP - 0.15,
		0.34,
		nil,
		-0.335,
		CHURCH_HALL_SEAM_COL,
		METAL,
		0.014,
		0.014
	)

	-- 전면 창(RVfULeQu:24 실측: 좌측 상단 작은 2연 창 + 우측 대형 방범창 2열!)
	windowRich(
		F,
		-4.6,
		2.38,
		1.25,
		0.62,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.35, stain = false }
	)
	windowRich(
		F,
		-2.5,
		2.38,
		0.95,
		0.62,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 1, w = -0.35, stain = false }
	)
	windowRich(
		F,
		0.55,
		1.55,
		1.75,
		1.15,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.35, grille = WHITE }
	)
	windowRich(
		F,
		4.15,
		1.55,
		1.75,
		1.15,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.35, grille = WHITE }
	)
	windowRich(
		L,
		0,
		1.75,
		1.45,
		0.95,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, grille = WHITE, stain = false }
	)
	closedDoorDetail(
		R,
		0,
		0.05,
		0.04,
		1.05,
		2.15,
		WHITE,
		rgb(94, 102, 110),
		{ glass = true, mat = true }
	)

	-- 우측 코너 '강남13길 36' 번호판 + CCTV + 선홈통 + 우측 하단 수평 배수관(RVfULeQu:24 실측!) + 실외기 + 환기구
	addrPlate(F, h - 0.38, 2.52, -0.31, "36")
	cctvCam(F, -h + 0.45, 2.85, -0.34)
	downpipe(F, -h + 0.15, 0.1, TOP, -0.32, WHITE)
	downpipe(F, h - 0.15, 0.1, TOP, -0.32, WHITE)
	Dress.box(F, "HallLowerDrainPipe", 3.8, 0.24, -0.28, 4.6, 0.09, 0.09, {
		color = rgb(184, 188, 192),
		material = METAL,
	})
	ventCap(F, -0.9, 2.45, -0.34)
	acUnit(L, -1.2, 0.52, 0.04, false, 0.75)

	-- 콘크리트 경계석(0.22m, y=-0.04 접지) 위 전면·서측 녹색 메쉬 펜스 + 지붕 위로 솟은 남서 코너 대형 측백 2주(zTYbk1SH:29 실측!)
	Dress.box(F, "HallFenceFootingF", 0, 0.09, 0.08, b.W, 0.26, 0.22, CHURCH_PLINTH, true)
	Dress.box(L, "HallFenceFootingL", 0, 0.09, 1.45, L.width, 0.26, 0.22, CHURCH_PLINTH, true)
	greenMeshFence(F, -h + 0.1, h - 0.1, 0.22, 0.08, 1.25)
	greenMeshFence(L, -L.width / 2 + 0.1, L.width / 2 - 0.1, 0.22, 1.45, 1.25)
	placeShrubOnFace(
		L,
		"HallCornerConifer1",
		-0.8,
		0.02,
		0.72,
		1.65,
		4.4,
		1.65,
		rgb(32, 58, 30),
		"pine_dwarf"
	)
	placeShrubOnFace(
		L,
		"HallCornerConifer2",
		1.2,
		0.02,
		0.72,
		1.55,
		3.8,
		1.55,
		rgb(32, 58, 30),
		"pine_dwarf"
	)
end

-- 3) 동측 사목관 + 벽돌 성당 마당 (vw-256-046547, 7.9×15.0m, j79ZS7LT:18 · Wc12EAxak:16 실측)
local function buildChurchEastWing(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 3.35
	local yardD = 6.4
	local brickYard: Dress.Look = { color = rgb(124, 84, 76), family = "paving_block" }
	local benchWood: Dress.Look = { color = rgb(132, 86, 52), family = "wood_slat" }
	local ironDark: Dress.Look = { color = INK, material = METAL }

	-- 남측 중앙 붉은 벽돌 진입 보행로 + 좌우 잔디 화단 + 콘크리트 경계석 + 화강석 차량진입차단석(j79ZS7LT:18 실측!)
	local grassYard: Dress.Look = { color = rgb(94, 128, 66), material = Enum.Material.Grass }
	local kerbLook: Dress.Look = { color = rgb(164, 162, 158), material = CONCRETE }
	Dress.mass(F, "ChurchBrickPath", -1.9, 1.9, -0.04, 0.08, 0.08, yardD, brickYard)
	Dress.mass(F, "ChurchLawnL", -h + 0.08, -1.98, -0.04, 0.07, 0.08, yardD, grassYard)
	Dress.mass(F, "ChurchLawnR", 1.98, h - 0.08, -0.04, 0.07, 0.08, yardD, grassYard)
	for _, ku in { -1.94, 1.94 } do
		Dress.box(
			F,
			"PathEdgingKerb",
			ku,
			0.045,
			-(0.08 + yardD) * 0.5,
			0.08,
			0.17,
			yardD - 0.08,
			kerbLook
		)
	end
	Dress.box(F, "YardBollardBlock", 1.35, 0.18, -0.36, 0.58, 0.44, 0.44, {
		color = rgb(174, 174, 170),
		family = "painted_concrete",
	}, true)
	-- 좌우 잔디 가장자리 공원 목재 벤치(용접 2파트로 16→2 파트 절감!)
	local benchWoodP: { BasePart } = {}
	local benchIronP: { BasePart } = {}
	for _, bz in { -1.7, -3.7, -5.4 } do
		table.insert(benchWoodP, Dress.box(F, "YbS", 2.35, 0.46, bz, 1.65, 0.08, 0.46, benchWood))
		table.insert(
			benchWoodP,
			Dress.box(F, "YbB", 2.35, 0.8, bz - 0.2, 1.65, 0.38, 0.06, benchWood)
		)
		for _, lx in { 1.66, 3.04 } do
			table.insert(benchIronP, Dress.box(F, "YbL", lx, 0.28, bz, 0.06, 0.4, 0.42, ironDark))
		end
	end
	table.insert(benchWoodP, Dress.box(F, "YbSL", -2.35, 0.46, -2.9, 1.55, 0.08, 0.46, benchWood))
	table.insert(benchWoodP, Dress.box(F, "YbBL", -2.35, 0.8, -3.1, 1.55, 0.38, 0.06, benchWood))
	for _, lx in { -3.0, -1.7 } do
		table.insert(benchIronP, Dress.box(F, "YbLL", lx, 0.28, -2.9, 0.06, 0.4, 0.42, ironDark))
	end
	local bwMesh = Dress.weld(benchWoodP, "YardBenchWood", benchWood)
	bwMesh.CanCollide = true
	bwMesh.Parent = F.parent
	local biMesh = Dress.weld(benchIronP, "YardBenchLegs", ironDark)
	biMesh.CanCollide = true
	biMesh.Parent = F.parent
	-- j79ZS7LT:18 · Wc12EAxak:16 실측: 쌍둥이 스테인리스 사다리형 트러스 현수막 지주(각 1파트 Dress.weld, Color3) + 안내 현수막(인물·전화번호 제외)
	do
		local trussPieces: { BasePart } = {}
		local th = 3.45
		local function addT(sz: Vector3, pos: Vector3)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			p.Position = pos * SPM
			p.Parent = F.parent
			table.insert(trussPieces, p)
		end
		for _, dx in { -0.14, 0.14 } do
			addT(V(0.055, th, 0.055), V(dx, th * 0.5 - 0.04, 0))
		end
		local ry = 0.25
		while ry <= th - 0.15 do
			addT(V(0.28, 0.036, 0.036), V(0, ry, 0))
			ry += 0.42
		end
		local trussProto, tCenter =
			Dress.weld(trussPieces, "BannerTrussProto", { color = PIPE_SILVER, material = METAL })
		trussProto.CanCollide = true
		for _, pu in { -2.55, 2.55 } do
			local cl = trussProto:Clone()
			cl.Name = "BannerTrussTower"
			cl.CFrame = F.cf * CFrame.new(V(pu, 0, -2.1) * SPM) * tCenter
			cl.Parent = F.parent
		end
		trussProto:Destroy()
	end
	local yardBanner = Dress.sign(F, 0, 2.55, -2.02, 4.75, 1.02, rgb(238, 236, 230), {
		{
			text = "천주교 정하동성당",
			color = rgb(36, 56, 92),
			y = 0.34,
			sy = 0.54,
			thick = 0.03,
		},
		{
			text = "안동교구 순례지 · 성당 마당",
			color = rgb(88, 66, 44),
			y = 0.76,
			sy = 0.28,
		},
	}, { lit = false })
	fitSignCanvas(yardBanner, 128)
	-- 마당 투광 보안등(y=-0.04 접지, 쌍등 헤드, Wc12EAxak:16 실측) + 좌측 낙엽수 1주(j79ZS7LT:18 실측)
	Dress.box(F, "YardLampPole", -3.25, 2.22, -5.4, 0.09, 4.52, 0.09, ironDark, true)
	Dress.box(F, "YardLampCross", -3.25, 4.46, -5.28, 0.52, 0.07, 0.14, ironDark)
	for _, du in { -0.18, 0.18 } do
		Dress.box(F, "YardLampHead", -3.25 + du, 4.42, -5.18, 0.18, 0.12, 0.24, ironDark)
	end
	placeTreeOnFace(F, "Tree_Deciduous", -2.95, 0.04, -4.3, 5.6, 1.1)

	-- 북측 1층 사목관(민트청록 지붕 + 가로 리브 사이딩 + 출입문·캐노피 + 방범창 + 실외기)
	Dress.mass(F, "EastAnnexWall", -h, h, 0, TOP, yardD, b.D, CHURCH_SIDING)
	Dress.box(
		F,
		"EastAnnexRoof",
		0,
		TOP + 0.16,
		-(yardD + b.D) / 2,
		b.W + 0.32,
		0.28,
		b.D - yardD + 0.32,
		CHURCH_TEAL_ROOF,
		true
	)
	weldedRibs(
		F,
		"EastAnnexSeams",
		-h + 0.1,
		h - 0.1,
		0.45,
		TOP - 0.15,
		0.34,
		nil,
		-yardD + 0.015,
		CHURCH_SEAM_COL,
		METAL,
		0.014,
		0.014
	)
	closedDoorDetail(
		F,
		-1.65,
		0.08,
		-yardD + 0.04,
		1.15,
		2.22,
		WHITE,
		rgb(92, 100, 108),
		{ glass = true, mat = true }
	)
	Dress.box(F, "AnnexDoorCanopy", -1.65, 2.54, -yardD + 0.36, 1.75, 0.1, 0.68, CHURCH_TEAL_ROOF)
	windowRich(
		F,
		1.75,
		1.72,
		1.75,
		1.12,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -yardD, grille = WHITE }
	)
	for _, sf in { L, R } do
		windowRich(
			sf,
			-2.8,
			1.72,
			1.45,
			1.05,
			{ frame = WHITE, glass = GLASS_BLUE, cols = 2, grille = WHITE }
		)
	end
	acUnit(F, 3.15, 0.52, -yardD + 0.04, false, 0.75)
	downpipe(F, h - 0.18, 0.1, TOP, -yardD + 0.04, WHITE)
	placeShrubOnFace(
		F,
		"YardGardenBush1",
		-3.1,
		0.08,
		-1.0,
		0.95,
		0.85,
		0.9,
		rgb(74, 112, 54),
		"boxwood"
	)
	placeShrubOnFace(
		F,
		"YardGardenBush2",
		3.1,
		0.08,
		-5.6,
		1.05,
		0.9,
		0.95,
		rgb(186, 86, 118),
		"azalea"
	)
	-- 동측 경계 녹색 펜스(전면은 열린 마당 입구!) + 사목관 출입구 화분 2개 + CCTV
	pottedPlant(
		F,
		-0.55,
		0.08,
		-yardD + 0.36,
		0.34,
		0.32,
		rgb(146, 86, 62),
		rgb(82, 118, 56),
		"pot_plant"
	)
	pottedPlant(
		F,
		-2.75,
		0.08,
		-yardD + 0.36,
		0.32,
		0.3,
		rgb(156, 94, 68),
		rgb(186, 88, 122),
		"azalea"
	)
	cctvCam(F, 0.2, 2.85, -yardD + 0.04)
	-- Wc12EAxak:16 실측: 전면 우측(동반) 녹색 메쉬 펜스(좌측 벽돌 보행로 -1.9..+1.9 완전 개방 유지!) + 동측 경계 펜스
	greenMeshFence(F, 1.98, h - 0.1, 0.04, -0.1, 1.15)
	greenMeshFence(R, -R.width / 2 + 0.2, R.width / 2 - 0.2, 0.02, 0.05, 1.25)
end

-- 4) 북동측 1층 교육동 (vw-255-048522, 11.9×8.7m, vh7AbQwQlB:199 · nkOiCqgi:199 실측: 콘크리트 옹벽 + 녹색 펜스 + 측백나무)
local function buildChurchNEAnnex(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.31, 0, 0.95))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local h, TOP = b.W / 2, 3.65

	Dress.mass(F, "NEAnnexWall", -h, h, 0, TOP, 0.25, b.D - 0.25, CHURCH_SIDING)
	Dress.box(
		F,
		"NEAnnexRoof",
		0,
		TOP + 0.16,
		-b.D / 2,
		b.W + 0.3,
		0.28,
		b.D + 0.1,
		CHURCH_ROOF,
		true
	)
	for _, sf in { F, B } do
		weldedRibs(
			sf,
			"NEAnnexSeams",
			-h + 0.1,
			h - 0.1,
			0.5,
			TOP - 0.15,
			0.34,
			nil,
			-0.235,
			CHURCH_SEAM_COL,
			METAL,
			0.014,
			0.014
		)
	end
	for _, wu in { -3.4, 0, 3.4 } do
		windowRich(
			F,
			wu,
			1.82,
			1.48,
			1.08,
			{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.25, grille = WHITE }
		)
	end
	-- 북측(B, vh7AbQwQlB:199 실측): 비대칭 방범창(좌측 대형 2연창 + 우측 상단 고측창)
	windowRich(
		B,
		-1.9,
		2.15,
		1.65,
		1.12,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.25, grille = WHITE }
	)
	windowRich(
		B,
		1.35,
		2.42,
		1.25,
		0.66,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.25, grille = WHITE, stain = false }
	)
	closedDoorDetail(
		L,
		0,
		0.05,
		0.04,
		1.05,
		2.15,
		WHITE,
		rgb(94, 102, 110),
		{ glass = true, mat = true }
	)
	windowRich(R, 0, 1.82, 1.45, 1.05, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	-- 북측 골목(B, vh7AbQwQlB:199 실측): 1.36m 옹벽(y=-0.04 접지 + 두겁 + 빗물얼룩) + 녹색 펜스 + 테라스 실외기 + 지붕 위로 솟은 측백 4주
	Dress.box(B, "NorthRetainWall", 0, 0.66, 0.16, b.W + 0.08, 1.40, 0.24, CHURCH_PLINTH, true)
	Dress.box(B, "NorthRetainCoping", 0, 1.38, 0.16, b.W + 0.14, 0.06, 0.28, {
		color = rgb(134, 136, 134),
		material = CONCRETE,
	}, true)
	Dress.box(B, "NorthTerraceBed", 0, 0.66, -0.105, b.W, 1.40, 0.3, {
		color = rgb(94, 82, 66),
		material = Enum.Material.Ground,
	}, true)
	for _, su in { -4.6, -2.0, 0.6, 3.2, 4.8 } do
		local st = Dress.box(B, "NERetainStain", su, 0.72, 0.29, 0.46, 1.15, 0.012, {
			color = STAIN_COL,
		})
		st.Transparency = 0.58
		st.CastShadow = false
	end
	greenMeshFence(B, -h + 0.1, h - 0.1, 1.38, 0.18, 1.25)
	acUnit(B, -3.4, 1.72, -0.25, false, 0.7)
	downpipe(B, -h + 0.35, 1.36, TOP, -0.25, WHITE)
	gasPipeAndMeter(L, -2.8, 0.15, 3.2, 0.04)
	for i, tu in { -4.2, -1.6, 1.0, 3.6 } do
		placeShrubOnFace(
			B,
			"NEConifer",
			tu,
			1.36,
			-0.08,
			1.55,
			if i % 2 == 0 then 4.2 else 3.7,
			1.55,
			if i % 2 == 0 then rgb(34, 64, 32) else rgb(40, 72, 36),
			"pine_dwarf"
		)
	end
	placeTreeOnFace(B, "Tree_Deciduous", h - 0.8, 1.36, -0.06, 5.2, 1.4)
end

Gangnam13["강남13길 36"] = function(model: Model)
	dressAll(model, "강남13길 36", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-257-016368" then
			buildChurchSanctuary(m)
		elseif bid == "vw-254-046546" then
			buildChurchFrontHall(m)
		elseif bid == "vw-256-046547" then
			buildChurchEastWing(m)
		elseif bid == "vw-255-048522" then
			buildChurchNEAnnex(m)
		else
			local p = modelPosM(m)
			if p.Z < 58 and p.X < 508 then
				buildChurchSanctuary(m)
			elseif p.Z >= 58 and p.X < 500 then
				buildChurchFrontHall(m)
			elseif p.Z >= 58 then
				buildChurchEastWing(m)
			else
				buildChurchNEAnnex(m)
			end
		end
	end)
end

-- ============================================================================
-- 5) 강남13길 35 (vw-253-022546): 한우의 명가 소우촌 동부
--    그늘진 진회색 화강석(수동 줄눈 0건!) + 1층 경사 개폐 틸트 어닝창 + 우측 서편 깊은 계단/현관 +
--    2층 세로 리브 테라코타 우드 루버 띠 + 동측 측면 실외기 알코브 + 큰 입체 '한우의 명가 소우촌 동부' 간판
-- 근거: RVfULeQuxw:150/:204 · j79ZS7LTPQ:198 · Wc12EAxakF:242 (j1_g13_extra Row 1 & j1_g13_s2 Row 1)
-- ============================================================================
Gangnam13["강남13길 35"] = function(model: Model)
	local stoneGray: Dress.Look = { color = rgb(118, 120, 124), family = "granite_panel" }
	local plinthDark: Dress.Look = { color = rgb(72, 74, 78), family = "granite_panel" }
	local cedarWood: Dress.Look = { color = rgb(176, 102, 62), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, 3.1, 3.45, stoneGray)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0

	-- 2층 화강석 본체(granite_panel 자체 600mm 줄눈 사용 → 수동 줄눈 0건!) + 출입문 좌우 분할 기단띠
	local fw = if hasShop then 0.14 else 0.0
	Dress.mass(F, "UpperStone", -h, h, 3.45, TOP, 0, b.D, stoneGray)
	for _, seg in { { -h - 0.03, door - 1.02 }, { door + 1.02, h + 0.03 } } do
		if seg[2] - seg[1] > 0.1 then
			Dress.box(
				F,
				"BasePlinthF",
				(seg[1] + seg[2]) / 2,
				0.24,
				fw + 0.02,
				seg[2] - seg[1],
				0.48,
				0.05,
				plinthDark
			)
		end
	end
	Dress.parapet(b, TOP, 0.44, stoneGray, rgb(64, 66, 70))

	-- 1층 정면: ShopFloor 보존 + 좌측~중앙 대형 리본창 + 우측(서편 +u) 깊은 출입구
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.5,
		h - 0.5,
		0.88,
		2.38,
		stoneGray,
		INK,
		GLASS_TEAL
	)
	shopDoorTrim(F, door, 0.02, 2.48, INK, { matY = 0.14, shutter = true, wOff = fw })
	-- RVfULeQu:150 실측: 우측 출입구 하단 접지 화강석 디딤돌(y=-0.04..0.14m, CanCollide=false 보행 통행 유지)
	Dress.box(F, "EntryGraniteStep", door, 0.05, fw + 0.34, 2.1, 0.18, 0.68, {
		color = rgb(138, 138, 140),
		family = "granite_panel",
	})
	-- j79ZS7LTPQ:198 시그니처: 1층 리본창 상부 바깥쪽으로 26° 열려 있는 어닝 틸트 상창 4짝!
	local awLook: Dress.Look = { color = GLASS_BLUE, reflect = 0.22 }
	local awFrame: Dress.Look = { color = INK, material = METAL }
	for k = 0, 3 do
		local au = -h + 1.25 + k * 1.48
		if math.abs(au - door) > 1.35 then
			local sash =
				Dress.box(F, "TiltAwningGlass", au, 2.22, fw + 0.11, 1.36, 0.42, 0.04, awLook)
			sash.CFrame *= CFrame.Angles(math.rad(-26), 0, 0)
			local rim = Dress.box(F, "TiltAwningRim", au, 2.04, fw + 0.21, 1.4, 0.05, 0.05, awFrame)
			rim.CFrame *= CFrame.Angles(math.rad(-26), 0, 0)
		end
	end
	-- 우측 출입구 옆 벽걸이 우체통(RVfULeQu:204 좌측 잼 실측!)
	Dress.box(F, "EntryMailbox", door + 1.15, 1.38, fw + 0.08, 0.24, 0.32, 0.14, {
		color = rgb(196, 152, 158),
		material = METAL,
	})

	-- 메인 입체 간판: j79ZS7LT:198 실측(슬림 0.62m 짙은 바 + 바보다 높이 솟은 큰 붉은 '소우촌' 0.84m + '동부' 흑철 인장!)
	Dress.box(
		F,
		"SignBar",
		-0.85,
		2.98,
		fw + 0.12,
		6.2,
		0.62,
		0.22,
		{ color = rgb(34, 36, 40), material = METAL }
	)
	local hanwooSign = Dress.sign(F, -2.65, 2.98, fw + 0.25, 2.25, 0.56, nil, {
		{
			text = "한우의 명가",
			color = rgb(236, 224, 208),
			sy = 0.68,
			thick = 0.028,
		},
	}, { lit = true })
	fitSignCanvas(hanwooSign, 108)
	local souchonSign = Dress.sign(F, -0.25, 2.98, fw + 0.27, 2.35, 0.84, nil, {
		{
			text = "소우촌",
			color = rgb(214, 48, 40),
			sy = 0.84,
			thick = 0.04,
		},
	}, { lit = true })
	fitSignCanvas(souchonSign, 112)
	local seal = Dress.box(F, "DongbuSeal", 1.52, 2.98, fw + 0.24, 0.12, 0.66, 0.66, {
		color = rgb(30, 32, 36),
		material = METAL,
	})
	seal.Shape = Enum.PartType.Cylinder
	seal.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local dongbuSign = Dress.sign(F, 1.52, 2.98, fw + 0.32, 0.56, 0.56, nil, {
		{ text = "동\n부", color = rgb(232, 184, 112), sy = 0.78, thick = 0.022 },
	}, { lit = true })
	fitSignCanvas(dongbuSign, 108)

	-- 2층 세로 루버 테라코타 우드 외장 띠 + 창 좌우 우드 기둥(RVfULeQu:150 실측: 2층 창을 감싸는 세로 테라코타 루버!)
	Dress.box(F, "WoodBandF", -0.8, 4.16, 0.06, b.W - 2.2, 1.02, 0.1, cedarWood)
	weldedRibs(
		F,
		"CedarSlatsF",
		-h + 0.4,
		h - 1.95,
		3.68,
		4.64,
		nil,
		0.18,
		0.115,
		rgb(92, 48, 28),
		METAL,
		0.022,
		0.018
	)
	Dress.box(F, "WoodPierFL", -4.5, 5.415, 0.06, 0.72, 1.49, 0.1, cedarWood)
	Dress.box(F, "WoodPierFR", 3.04, 5.415, 0.06, 0.6, 1.49, 0.1, cedarWood)
	Dress.box(F, "WoodTopBandF", -0.8, 6.44, 0.06, b.W - 2.2, 0.56, 0.1, cedarWood)
	weldedRibs(
		F,
		"CedarTopSlatsF",
		-h + 0.4,
		h - 1.95,
		6.18,
		6.7,
		nil,
		0.18,
		0.115,
		rgb(92, 48, 28),
		METAL,
		0.022,
		0.018
	)
	windowRich(
		F,
		-0.7,
		5.42,
		6.8,
		1.35,
		{ frame = INK, glass = GLASS_TEAL, cols = 3, w = 0.08, stain = false }
	)
	-- 서측(+u) 수직 계단실 창
	windowRich(
		F,
		h - 0.95,
		5.15,
		1.35,
		2.35,
		{ frame = INK, glass = GLASS_BLUE, cols = 1, rows = 2, w = 0.06 }
	)

	-- 동측(L, Wc12EAxak:242 실측): 2층 테라코타 우드 띠 + 창 + 지상 벽걸이 실외기 + 흰 우수관 + NE 코너 35 번호판
	Dress.box(L, "WoodBandL", 0.6, 4.16, 0.06, 6.2, 1.02, 0.1, cedarWood)
	weldedRibs(
		L,
		"CedarSlatsL",
		-2.4,
		3.6,
		3.68,
		4.64,
		nil,
		0.18,
		0.115,
		rgb(92, 48, 28),
		METAL,
		0.022,
		0.018
	)
	windowRich(L, 0.6, 5.42, 4.4, 1.35, { frame = INK, glass = GLASS_TEAL, cols = 2, w = 0.08 })
	acUnit(L, 4.2, 2.25, 0.14, true, 0.85) -- Wc12EAxak:242 좌측 동편 벽걸이 실외기!
	downpipe(L, 5.4, 0.1, TOP, 0.14, WHITE)
	-- 서측(R) · 후면(B) 창문 + 설비 + 옥상 계단실·물탱크
	windowRich(R, 0, 5.42, 3.4, 1.35, { frame = INK, glass = GLASS_TEAL, cols = 2, w = 0.08 })
	gasPipeAndMeter(R, -4.6, 0.15, 5.8, 0.14)
	for _, bu in { -2.8, 2.4 } do
		windowRich(
			B,
			bu,
			5.2,
			1.65,
			1.25,
			{ frame = INK, glass = GLASS_BLUE, cols = 2, stain = false }
		)
	end
	downpipe(B, -h + 0.45, 0.1, TOP, 0.14, INK)

	-- NE 코너 '강남13길 35' 번호판 + CCTV (제3자 방범 브랜드·무문구 적색판 제거 — Part 3 규칙 준수!)
	addrPlate(F, -h + 0.42, 1.65, fw + 0.045, "35")
	cctvCam(F, -h + 0.55, 3.05, fw + 0.02)
	rooftopGear(F, TOP, b.D, stoneGray, { stairU = 3.2, tankU = -2.4 })
end

-- ============================================================================
-- 6) 강남13길 31 (vw-252-011874): 한식당 '채 움'
--    그늘진 밝은 회베이지 granite_panel(수동 줄눈 0건!) + 중앙 개방 출입문(열린 흰 문짝·타일 계단) +
--    직접 부착 조각 글씨 '채 움' + 빈티지 돔 조명 + 실측 메뉴 유리창('고등어 정식'/'안동 찜닭·삼겹살' 노란 메뉴판) +
--    2층 청록 세로창 4열 + 동측 골목(L) 2층 6연 녹색 리본창·1층 4연 흰 창·화분 6개
-- 근거: Wc12EAxakF:196 · sm1S5o3FcQ:169/:198 (j1_g13_s2 Row 2-3 & j1_g13_extra Row 2 Left)
-- ============================================================================
Gangnam13["강남13길 31"] = function(model: Model)
	local lightStone: Dress.Look = { color = rgb(166, 162, 156), family = "granite_panel" }
	local sideStucco: Dress.Look = { color = rgb(172, 156, 134), family = "dryvit" }
	local plinthDark: Dress.Look = { color = rgb(78, 78, 80), family = "granite_panel" }
	local portalDark: Dress.Look = { color = rgb(54, 56, 56), material = METAL }
	local tealFrame = rgb(48, 78, 74)
	-- 실측 중앙 출입구(Wc12EAxak:196: door=0.0!)
	local b, hasShop, r0, r1, door = openGround(model, 0.0, 3.45, lightStone)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0

	-- 2층 화강석 본체(granite_panel 자체 600mm 줄눈 → 수동 줄눈 0건!) + 출입문 좌우 분할 기단띠 + 상단 파라펫
	local fw = if hasShop then 0.14 else 0.0
	Dress.mass(F, "UpperStone", -h, h, 3.45, TOP, 0, b.D, lightStone)
	for _, seg in { { -h - 0.03, door - 1.02 }, { door + 1.02, h + 0.03 } } do
		if seg[2] - seg[1] > 0.1 then
			Dress.box(
				F,
				"PlinthF",
				(seg[1] + seg[2]) / 2,
				0.2,
				fw + 0.02,
				seg[2] - seg[1],
				0.4,
				0.05,
				plinthDark
			)
		end
	end
	Dress.parapet(b, TOP, 0.44, lightStone, rgb(114, 110, 106))

	-- 1층 정면: ShopFloor 보존 + 좌·우 상가창(좌측 0.68 여유로 31 번호판 석재 기둥 확보!) + 중앙 어두운 포털 프레임·열린 흰 문짝
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.68,
		h - 0.55,
		0.16,
		2.42,
		lightStone,
		rgb(64, 66, 64),
		GLASS_TEAL
	)
	Dress.box(F, "PortalHeader", door, 2.6, fw + 0.27, 2.42, 0.22, 0.54, portalDark)
	for _, s in { -1, 1 } do
		Dress.box(F, "PortalSide", door + s * 1.12, 1.32, fw + 0.14, 0.16, 2.62, 0.28, portalDark)
	end
	-- Wc12EAxak:196 실측: 출입구 앞 적갈색/회색 타일 디딤돌(y=-0.04..0.14m, CanCollide=false 보행 통행 유지)
	Dress.box(F, "ShopEntryStep", door, 0.05, fw + 0.36, 2.32, 0.18, 0.68, {
		color = rgb(146, 98, 92),
		family = "paving_block",
	})
	shopDoorTrim(F, door, 0.02, 2.48, rgb(54, 56, 56), {
		matY = 0.145,
		wOff = fw,
		openLeafCol = rgb(236, 236, 234),
	})

	-- 직접 부착 입체 조각 글씨 '채 움'(Part 5 70%+ 선명한 글씨!) + 상단 은색 돔 갓 조명(Wc12EAxak:196 시그니처!)
	local chaeumMain = Dress.sign(F, -0.35, 3.85, 0.12, 4.4, 1.05, nil, {
		{ text = "채   움", color = rgb(36, 34, 32), sy = 0.82, thick = 0.048 },
	}, { lit = true })
	fitSignCanvas(chaeumMain, 112)
	Dress.box(
		F,
		"DomeLampArm",
		-0.55,
		4.42,
		0.24,
		0.05,
		0.05,
		0.48,
		{ color = PIPE_SILVER, material = METAL }
	)
	local dome = Dress.box(F, "DomeLampShade", -0.55, 4.35, 0.5, 0.18, 0.38, 0.38, {
		color = rgb(196, 198, 202),
		material = METAL,
	})
	dome.Shape = Enum.PartType.Cylinder
	dome.CFrame *= CFrame.Angles(0, 0, math.pi / 2)

	-- 좌측(동편 -u) 유리창: ShopMullion 바깥 밀착(posterW, noRichText=true 로 &amp; 리터럴 완전 해소!)
	local posterW = if hasShop then 0.18 else 0.13
	local pMackerel = Dress.sign(F, -3.15, 1.52, posterW, 1.35, 0.26, rgb(42, 44, 48), {
		{ text = "고등어 정식", color = WHITE, sy = 0.74 },
	}, { lit = false })
	fitSignCanvas(pMackerel, 104, { noRichText = true })
	local pMainL = Dress.sign(F, -3.15, 0.88, posterW, 3.1, 0.92, rgb(232, 232, 228), {
		{ text = "닭계장 & 찜닭 전문", color = rgb(52, 54, 58), y = 0.18, sy = 0.22 },
		{
			text = "포근한 엄마의 손맛",
			color = rgb(38, 56, 88),
			y = 0.46,
			sy = 0.28,
			thick = 0.022,
		},
		{ text = "채   움", color = rgb(32, 42, 58), y = 0.8, sy = 0.36, thick = 0.032 },
	}, { lit = false })
	fitSignCanvas(pMainL, 144, { noRichText = true })

	-- 우측(서편 +u) 유리창(Wc12EAxak:196 실측): 베이지 반투명 상단 필름 + '배달도 됩니다' + 흰 메뉴판 2개 + 노란 메뉴판(전화번호 제외!)
	local pDelivery = Dress.sign(F, 3.15, 2.12, posterW, 2.85, 0.28, rgb(156, 138, 114), {
		{ text = "배달도 됩니다", color = rgb(38, 30, 24), sy = 0.72, thick = 0.022 },
	}, { lit = false })
	fitSignCanvas(pDelivery, 104, { noRichText = true })
	local pJjim = Dress.sign(F, 3.15, 1.8, posterW, 1.68, 0.28, rgb(242, 242, 238), {
		{ text = "안동 찜 닭", color = rgb(40, 36, 32), sy = 0.74, thick = 0.026 },
	}, { lit = false })
	fitSignCanvas(pJjim, 104, { noRichText = true })
	local pSamgyeop = Dress.sign(F, 3.15, 1.49, posterW, 1.56, 0.26, rgb(242, 242, 238), {
		{ text = "삼  겹  살", color = rgb(40, 36, 32), sy = 0.74, thick = 0.026 },
	}, { lit = false })
	fitSignCanvas(pSamgyeop, 104, { noRichText = true })
	local pYellow = Dress.sign(F, 3.15, 0.86, posterW, 3.15, 0.96, rgb(236, 202, 42), {
		{
			text = "채  움",
			color = rgb(40, 34, 26),
			x = 0.2,
			sx = 0.32,
			y = 0.42,
			sy = 0.44,
			thick = 0.032,
		},
		{
			text = "닭계장 정식 · 찜닭\n매운 불찜닭 · 삼겹살\n단체 환영 · 포장 가능",
			color = rgb(34, 30, 24),
			x = 0.68,
			sx = 0.62,
			y = 0.52,
			sy = 0.78,
		},
	}, { lit = false })
	fitSignCanvas(pYellow, 148, { noRichText = true })

	-- 2층 좁은 청록 세로창 5열(Wc12EAxak:196 실측: 2단 프레임 + 창대 + 뚜렷한 빗물 얼룩!)
	for _, wu in { -4.35, -2.2, -0.05, 2.1, 4.25 } do
		windowRich(
			F,
			wu,
			5.45,
			0.92,
			1.62,
			{ frame = tealFrame, glass = GLASS_TEAL, cols = 1, rows = 2 }
		)
	end

	-- 동측 골목면(L, sm1S5o3FcQ:169 실측!): Side1F(0.12) 바깥으로 0.03m 돌출(Z-fighting 0건) + 1층 4연 흰 창 + 2층 6연 녹색 리본창 + 화분 6개·사각 플랜터!
	Dress.box(L, "EastStuccoBase", 0, 1.72, 0.08, L.width - 1.4, 3.4, 0.14, sideStucco)
	Dress.box(L, "EastBay2F", 0, 5.15, 0.18, L.width - 1.6, 2.25, 0.36, sideStucco)
	glazing(L, -5.2, 4.8, 1.25, 2.42, 4, WHITE, GLASS_BLUE, true, 0.165)
	glazing(L, -5.4, 5.0, 4.35, 6.05, 6, tealFrame, GLASS_TEAL, true, 0.38)
	downpipe(L, 6.2, 0.1, TOP, 0.14, INK)
	for i, pu in { 0.6, 2.2, 3.8 } do
		pottedPlant(
			L,
			pu,
			-0.02,
			0.36,
			0.3,
			0.30,
			if i % 2 == 0 then rgb(58, 108, 156) else rgb(148, 82, 58),
			rgb(78, 118, 56),
			if i % 3 == 0 then "fern" else "pot_plant"
		)
	end
	-- 동측 골목 흰·청 사각 플랜터 화분(sm1S5o3FcQ:169 우하단 실측, y=-0.02 접지)
	Dress.box(L, "AlleyPlanterBox", 5.15, 0.14, 0.36, 0.72, 0.32, 0.34, {
		color = rgb(216, 222, 226),
		material = CONCRETE,
	})
	placeShrubOnFace(
		L,
		"AlleyPlanterLeaf",
		5.15,
		0.28,
		0.36,
		0.75,
		0.44,
		0.42,
		rgb(76, 118, 56),
		"pot_plant"
	)
	-- 전면 좌측 화분 3개(Wc12EAxak:196 좌하단 실측, y=-0.02 접지!)
	for _, pu in { -4.2, -3.55, -2.9 } do
		pottedPlant(F, pu, -0.02, 0.34, 0.28, 0.28, rgb(86, 78, 72), rgb(76, 116, 56), "pot_plant")
	end

	-- 서측(R) · 후면(B) 창문 + 설비 + 옥상 설비
	glazing(R, -4.4, 4.4, 4.45, 5.95, 4, tealFrame, GLASS_TEAL, true, 0.12)
	acUnit(R, 3.8, 2.25, 0.14, true, 0.85)
	gasPipeAndMeter(R, -5.2, 0.15, 5.8, 0.14)
	for _, bu in { -2.8, 2.6 } do
		windowRich(
			B,
			bu,
			5.25,
			1.65,
			1.25,
			{ frame = tealFrame, glass = GLASS_TEAL, cols = 2, stain = false }
		)
	end
	downpipe(B, -h + 0.45, 0.1, TOP, 0.14, INK)

	-- NE 코너(좌측 -h+0.34) '강남13길 31' 번호판(sm1S5o3FcQ:169 실측!) + CCTV
	addrPlate(F, -h + 0.34, 1.68, fw + 0.045, "31")
	cctvCam(F, h - 0.55, 3.12, fw + 0.02)
	rooftopGear(F, TOP, b.D, lightStone, { stairU = 2.8, tankU = -2.4 })
end

-- ============================================================================
-- 7) 강남13길 29 (vw-251-011873): 1층 저경사 박공 황갈 석재/벽돌 공방
--    변색 석재 조적 + 저경사 스탠딩심 금속 박공지붕 + 우측 대형 흰 롤업 셔터(하단 삼색 줄무늬!) +
--    중앙 갈색 출입문·초록 차양·금색 돔 벽등·29 번호판·방범창 + 좌측 흰 창·CCTV·조경석·관목
-- 근거: Z0dQ7Hv-AQ4_4fJq_QvEmA:200/:290 · sm1S5o3FcQ:198 (j1_g13_s2 Row 3 Right)
-- ============================================================================
Gangnam13["강남13길 29"] = function(model: Model)
	local warmStone: Dress.Look = { color = rgb(154, 134, 108), family = "brick_beige" }
	local roofDark: Dress.Look = { color = rgb(62, 66, 72), family = "roof_metal" }
	local eaveTrim: Dress.Look = { color = rgb(88, 66, 52), material = METAL }
	local shutterWhite: Dress.Look = { color = rgb(224, 224, 220), family = "metal_panel" }
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.65, warmStone)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 3.65, 1.48

	-- 박공벽 + 스탠딩심 금속 박공지붕(ribStep=1.2) + 사면 갈색 박공·처마 트림(Z0dQ7Hv-AQ:200 실측!)
	Dress.gable(F, "WorkshopGableF", EAVE, b.W, RISE, 0.25, warmStone)
	Dress.gable(B, "WorkshopGableB", EAVE, b.W, RISE, 0.25, warmStone)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.28, roofDark, 1.2)
	local bSlope = math.atan2(RISE, h)
	local bLen = math.sqrt(h * h + RISE * RISE) + 0.34
	for _, gf in { F, B } do
		for _, s in { -1, 1 } do
			local barge = Dress.box(
				gf,
				"GableBargeTrim",
				s * h * 0.5,
				EAVE + RISE * 0.5 + 0.08,
				0.22,
				bLen,
				0.14,
				0.14,
				eaveTrim
			)
			barge.CFrame = gf.cf
				* CFrame.new(V(s * h * 0.5, EAVE + RISE * 0.5 + 0.08, 0.22) * SPM)
				* CFrame.Angles(0, 0, -s * bSlope)
		end
	end
	for _, sf in { L, R } do
		Dress.box(sf, "EaveGutter", 0, EAVE - 0.04, 0.22, sf.width + 0.4, 0.1, 0.12, eaveTrim)
	end
	-- 자연석/벽돌 수평 줄눈 + 좌측 하단 콘크리트 기단띠 + 변색 석재 투톤 패치(Z0dQ7Hv-AQ:200 실측!)
	local fw = if hasShop then 0.14 else 0.0
	Dress.box(F, "WorkshopPlinthL", -2.2, 0.19, fw + 0.02, 7.8, 0.46, 0.05, {
		color = rgb(104, 102, 98),
		family = "painted_concrete",
	})
	weldedRibs(
		F,
		"StoneCourseLines",
		-h + 0.15,
		h - 0.15,
		0.45,
		EAVE - 0.2,
		0.46,
		nil,
		fw + 0.012,
		rgb(112, 96, 76),
		CONCRETE,
		0.016,
		0.012
	)
	for _, sp in
		{
			{ -4.8, 2.75, 1.1, 0.42, rgb(134, 112, 86) },
			{ -2.6, 2.95, 1.3, 0.42, rgb(168, 146, 118) },
			{ -2.9, 1.35, 1.2, 0.42, rgb(136, 114, 88) },
			{ -0.4, 3.10, 1.1, 0.42, rgb(166, 144, 116) },
		}
	do
		Dress.box(
			F,
			"StoneTonePatch",
			sp[1] :: number,
			sp[2] :: number,
			fw + 0.016,
			sp[3] :: number,
			sp[4] :: number,
			0.012,
			{ color = sp[5] :: Color3, family = "brick_beige" }
		)
	end

	if hasShop then
		frontShopWall(
			F,
			h,
			EAVE,
			true,
			r0,
			r1,
			door,
			-h + 0.8,
			-0.2,
			1.15,
			2.15,
			warmStone,
			WHITE,
			GLASS_BLUE
		)
		shopDoorTrim(F, door, 0.02, 2.38, INK, { matY = 0.04, wOff = fw })
	else
		-- 좌측(-u) 흰 2분할 작은 창 + 중앙 좌측 방범창(Z0dQ7Hv-AQ:200 실측!)
		windowRich(
			F,
			-4.45,
			1.68,
			0.92,
			0.78,
			{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = fw + 0.02 }
		)
		windowRich(F, -0.95, 1.52, 1.28, 0.88, {
			frame = INK,
			glass = GLASS_DARK,
			cols = 2,
			w = fw + 0.02,
			grille = rgb(58, 66, 74),
		})
	end

	-- 중앙 우측(+u) 갈색 출입문 풀 어셈블리 + 3분할 곡면 초록 폴리카보네이트 차양 + 금색 돔 벽등 + 29 번호판 + 빨간 우체통(Z0dQ7Hv-AQ:200 실측!)
	closedDoorDetail(
		F,
		0.65,
		0.06,
		fw + 0.03,
		0.98,
		2.12,
		rgb(74, 52, 38),
		rgb(138, 84, 50),
		{ glass = false, mat = true }
	)
	curvedPolyCanopy(F, 0.65, 2.34, fw + 0.02, 1.54, 0.68, rgb(36, 94, 68))
	-- 상단 둥근 노랑/금색 벽등
	local lamp = Dress.box(F, "GableDomeLamp", 0.92, 3.22, fw + 0.08, 0.12, 0.24, 0.24, {
		color = WARM_GLOW,
		material = NEON,
	})
	lamp.Shape = Enum.PartType.Cylinder
	lamp.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	addrPlate(F, -0.08, 1.58, fw + 0.045, "29")
	Dress.box(
		F,
		"SmallMailBox",
		-0.08,
		1.18,
		fw + 0.06,
		0.24,
		0.28,
		0.12,
		{ color = rgb(192, 52, 46), material = METAL }
	)

	-- 우측(+u, 서편) 대형 흰색 롤업 셔터(후드+레일+손잡이+용접 수평 골+시그니처 하단 삼색 줄무늬!) + 콘크리트 진입 경사로
	local shU, shW, shH = h - 2.2, 3.85, 2.85
	Dress.box(F, "ShutterLeaf", shU, shH / 2 + 0.04, fw + 0.035, shW, shH, 0.06, shutterWhite)
	Dress.box(
		F,
		"ShutterHood",
		shU,
		shH + 0.18,
		fw + 0.11,
		shW + 0.16,
		0.28,
		0.24,
		{ color = rgb(186, 188, 192), material = METAL }
	)
	for _, s in { -1, 1 } do
		Dress.box(
			F,
			"ShutterTrack",
			shU + s * (shW / 2 + 0.04),
			shH / 2 + 0.04,
			fw + 0.06,
			0.08,
			shH,
			0.1,
			{ color = rgb(146, 148, 152), material = METAL }
		)
	end
	Dress.box(F, "ShutterSeal", shU, 0.05, fw + 0.06, shW, 0.06, 0.06, { color = INK })
	weldedRibs(
		F,
		"ShutterSlats",
		shU - shW / 2 + 0.06,
		shU + shW / 2 - 0.06,
		0.22,
		shH - 0.12,
		0.16,
		nil,
		fw + 0.07,
		rgb(164, 166, 170),
		METAL,
		0.015,
		0.015
	)
	-- Z0dQ7Hv-AQ:200 시그니처 하단 3색 줄무늬(파랑·노랑·빨강)
	for _, st in
		{
			{ 0.34, rgb(196, 56, 52) },
			{ 0.56, rgb(224, 182, 54) },
			{ 0.78, rgb(58, 114, 176) },
		}
	do
		Dress.box(
			F,
			"ShutterStripe",
			shU,
			st[1] :: number,
			fw + 0.076,
			shW - 0.1,
			0.055,
			0.018,
			{ color = st[2] :: Color3 }
		)
	end
	Dress.box(F, "DriveApron", shU, 0.05, 1.05, shW + 0.4, 0.18, 2.0, {
		color = rgb(144, 142, 138),
		family = "painted_concrete",
	}, true)

	-- 셔터 진입 경사로 좌측 연변 자연 조경석(Z0dQ7Hv-AQ:195 실측: y=-0.03 접지, 출입문 u=0.65 & 매트 완전 회피!) + 관목 + CCTV
	for i, bz in { 0.48, 0.9, 1.34, 1.78 } do
		local rk = Dress.box(F, "DriveBoulder", 1.62 + (i % 2) * 0.14, 0.14, bz, 0.48, 0.34, 0.42, {
			color = rgb(144, 140, 134),
			family = "slate_stone",
		}, true)
		rk.CFrame *= CFrame.Angles(0, i * 0.6, 0)
	end
	placeShrubOnFace(
		F,
		"WorkshopBushL",
		-3.4,
		0.02,
		0.48,
		1.15,
		0.92,
		0.85,
		rgb(88, 116, 62),
		"boxwood"
	)
	cctvCam(F, -h + 0.35, EAVE - 0.22, fw + 0.02)

	for _, sf in { L, R } do
		windowRich(sf, -2.6, 1.85, 1.35, 0.95, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		windowRich(sf, 2.4, 1.85, 1.35, 0.95, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		downpipe(sf, sf.width / 2 - 0.35, 0.1, EAVE, 0.08, eaveTrim.color)
	end
	acUnit(L, 0, 1.45, 0.06, true, 0.8)
	gasPipeAndMeter(R, -4.2, 0.15, 3.2, 0.08)
	windowRich(B, -2.4, 1.85, 1.45, 0.98, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	windowRich(B, 2.4, 1.85, 1.45, 0.98, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	ventCap(B, 0, 2.4, 0.08)
	cableBox(B, 4.2, 1.45, 0.08)
end

return Gangnam13
