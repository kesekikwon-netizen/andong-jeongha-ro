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
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

local Gangnam3 = {}

local EXTRA_STRIP = {
	"^ShopSign",
	"^SubShopSign",
	"^VerticalSign",
	"^Awning",
	"^Stairhouse",
	"^BuildingNameplate",
	"^RoofSign",
	"^RoofBillboard",
	"^CurtainWall",
	"^Upper_",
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

-- Shophouse 키트 잔재(CurtainWall*·Upper_* 창 격자 폴더·RoofSign*·RoofBillboard*)는
-- BasePart 뿐 아니라 Model/Folder 로도 생성되므로 세 종류 모두 제거한다(ShopFloor 내부는 보존).
local function stripExtra(model: Model)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" then
			continue
		end
		if not (d:IsA("BasePart") or d:IsA("Model") or d:IsA("Folder")) then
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
		for _, pat in EXTRA_STRIP do
			if string.find(d.Name, pat) then
				d:Destroy()
				break
			end
		end
	end
end

-- fl=1 또는 필로티 하부가 뜬 VWorld Body 를 지면까지 보정해 safeOpen 의 치수/기준면을 안정화한다.
local function ensureFullBody(model: Model)
	local body = model:FindFirstChild("Body")
	if body and body:IsA("BasePart") then
		local bot = (body.Position.Y - body.Size.Y * 0.5) / SPM
		if bot > 0.25 and bot < 1.0 then
			local top = (body.Position.Y + body.Size.Y * 0.5) / SPM
			body.Size = Vector3.new(body.Size.X, top * SPM, body.Size.Z)
			body.CFrame = CFrame.new(body.Position.X, top * 0.5 * SPM, body.Position.Z)
				* body.CFrame.Rotation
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

-- ============================================================================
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
			for _, desc in child:GetDescendants() do
				if desc:IsA("TextLabel") then
					local plain = string.gsub(desc.Text, "<[^>]+>", "")
					if #plain > 0 and not string.find(plain, "[\128-\255]") then
						desc.FontFace = Font.new(
							FONT_LATIN_BOLD,
							Enum.FontWeight.ExtraBold,
							Enum.FontStyle.Normal
						)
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
	ensureFullBody = ensureFullBody,
	julietRail = julietRail,
	WOOD = WOOD,
}

-- 4 MINI MINI: 크림 석회석 3층(fl=1 보정) + 양쪽 창 검정 경사 후드·X격자 바구니 난간 + 둥근 원목 'MINI MINI' 간판 + 6칸 짙은 파랑 폴딩도어 + 좌측 경사 백색 담장·초록 우체통·자전거 2대 + 갈색 블록 주차 마당.
-- 근거: 55xPKv2p9NX4PuUeeUIWiQ(172°), PAIRS2/Gangnam3__강남3길_4.jpg, AUDIT.md L150
Gangnam3["강남3길 4"] = function(model: Model)
	ensureFullBody(model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.4
	local limestone: Dress.Look = { color = rgb(218, 210, 198), family = "granite_panel" }
	local hoodBlack: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local frame, glass = rgb(34, 38, 44), rgb(38, 54, 68)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, limestone)

	-- 우측(+u) 파란 유리 계단실 커튼월(2×5 멀리언) + 1층 좁은 캐노피 린텔 + 하부 어두운 출입부
	Dress.window(F, h - 0.78, 6.2, 1.38, 6.4, {
		frame = INK,
		glass = rgb(44, 78, 112),
		cols = 2,
		rows = 5,
		w = 0.03,
	})
	Dress.box(F, "StairLintel4", h - 0.78, 2.86, 0.14, 1.56, 0.14, 0.28, {
		color = rgb(134, 128, 120),
		family = "painted_concrete",
	})
	Dress.box(F, "RightRecessDoor4", h - 0.78, 1.28, 0.06, 1.36, 2.48, 0.06, {
		color = rgb(24, 30, 38),
	})

	-- 1층 전면: 좌측 끝 좁은 파랑 통로문 + 중앙 6칸 짙은 파랑 폴딩도어 + 우측 상가 유리문('MINI MINI') + 번호판 4
	Dress.box(F, "LeftBlueDoor4", -h + 0.42, 1.28, 0.08, 0.62, 2.48, 0.06, {
		color = rgb(32, 62, 92),
		reflect = 0.14,
	})
	glazing(F, -h + 1.05, h - 2.65, 0.05, 2.52, 6, rgb(24, 34, 48), rgb(24, 38, 52), true)
	-- 폴딩도어 유리 위 아기자기한 백색 작은 꽃·별 데칼(비상표 기하 점)
	local dotLook: Dress.Look = { color = rgb(236, 234, 232) }
	local dotPieces: { BasePart } = {}
	for _, dp in
		{
			{ -3.2, 1.45 },
			{ -2.4, 0.92 },
			{ -1.5, 1.68 },
			{ -0.6, 1.12 },
			{ 0.3, 1.55 },
			{ 1.2, 0.88 },
			{ 1.85, 1.42 },
		}
	do
		table.insert(
			dotPieces,
			Dress.box(F, "FlDot", dp[1], dp[2], 0.145, 0.08, 0.08, 0.012, dotLook)
		)
	end
	safeWeld(F, dotPieces, "FoldingDoorDots", dotLook, false, false)
	doorDetail(F, h - 2.25, {
		width = 0.82,
		height = 2.46,
		wOff = 0.14,
		frameCol = rgb(28, 34, 42),
		walkable = false,
		double = false,
		stepH = 0,
		noMat = true,
	})
	windowSticker(F, h - 2.25, 1.52, 0.18, 0.66, 0.28, nil, {
		{ text = "MINI MINI", color = WHITE, sy = 0.72 },
	}, { lit = false, canvasH = 104 })
	flushPlate(F, h - 1.55, 0.0, "4", 1.95)

	-- 둥근 타원형(스타디움) 원목 'MINI MINI' 간판(어두운 테두리 + 양끝 원통 + 중앙 중립 기하 도형!)
	local oakLook: Dress.Look = { color = rgb(206, 184, 150), material = WOOD }
	local rimLook: Dress.Look = { color = rgb(44, 38, 34), material = METAL }
	local sU, sV = 1.25, 3.08
	local rimPieces: { BasePart } = {
		Dress.box(F, "OrRimM", sU, sV, 0.11, 2.1, 0.62, 0.08, rimLook),
	}
	local oakPieces: { BasePart } = {
		Dress.box(F, "OrOakM", sU, sV, 0.14, 2.06, 0.54, 0.08, oakLook),
	}
	for _, eSign in { -1, 1 } do
		local rc = Dress.box(F, "OrRimC", sU + eSign * 1.05, sV, 0.11, 0.08, 0.62, 0.62, rimLook)
		rc.Shape = Enum.PartType.Cylinder
		rc.CFrame = F.cf
			* CFrame.new(Vector3.new(sU + eSign * 1.05, sV, 0.11) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		table.insert(rimPieces, rc)
		local oc = Dress.box(F, "OrOakC", sU + eSign * 1.03, sV, 0.14, 0.08, 0.54, 0.54, oakLook)
		oc.Shape = Enum.PartType.Cylinder
		oc.CFrame = F.cf
			* CFrame.new(Vector3.new(sU + eSign * 1.03, sV, 0.14) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		table.insert(oakPieces, oc)
	end
	safeWeld(F, rimPieces, "OvalSignRim4", rimLook, false, true)
	safeWeld(F, oakPieces, "OvalSignOak4", oakLook, false, true)
	local miniSign = Dress.sign(F, sU, sV, 0.195, 2.38, 0.44, nil, {
		{ text = "MINI", color = INK, x = 0.22, sx = 0.36, sy = 0.72, thick = 0.025 },
		{ text = "MINI", color = INK, x = 0.78, sx = 0.36, sy = 0.72, thick = 0.025 },
	}, { lit = true })
	fitSignCanvas(miniSign, 2.38, 0.44, { { text = "MINI  MINI", color = INK, sy = 0.72 } }, 104)
	-- 중앙 중립 기하 도형(2개의 작은 어두운 원)
	for _, mu in { sU - 0.14, sU + 0.14 } do
		local md = Dress.box(F, "SignMotif4", mu, sV, 0.195, 0.02, 0.18, 0.18, rimLook, false)
		md.Shape = Enum.PartType.Cylinder
		md.CFrame = F.cf
			* CFrame.new(Vector3.new(mu, sV, 0.195) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
	end
	wallUtils(F, {
		wOff = 0.0,
		cctv = { u = -h + 0.35, v = 3.52, yaw = 18 },
		lamps = { { u = 3.15, v = 3.55 } },
	})

	-- 2~3층 양쪽 창 + 검정 경사 후드 + 검정 X격자 철제 바구니 발코니 난간!
	local function addHoodAndXBasket(
		wu: number,
		wv: number,
		ww: number,
		wh: number,
		deepBasket: boolean
	)
		-- 경사 검정 금속 후드
		local hd = Dress.box(F, "WinHood4", 0, 0, 0, ww + 0.2, 0.14, 0.38, hoodBlack, false)
		hd.CFrame = F.cf
			* CFrame.new(Vector3.new(wu, wv + wh * 0.5 + 0.14, 0.18) * SPM)
			* CFrame.Angles(0.22, 0, 0)
		-- 검정 X격자 바구니 난간
		local bh = if deepBasket then 0.94 else 0.36
		local bd = if deepBasket then 0.32 else 0.24
		local bv0 = wv - wh * 0.5 - 0.04
		local bw = ww + 0.18
		local bPieces: { BasePart } = {
			Dress.box(F, "XbTop", wu, bv0 + bh, bd, bw, 0.04, 0.04, hoodBlack),
			Dress.box(F, "XbBot", wu, bv0, bd, bw, 0.04, 0.04, hoodBlack),
			Dress.box(
				F,
				"XbSideL",
				wu - bw * 0.5,
				bv0 + bh * 0.5,
				bd * 0.5,
				0.04,
				bh,
				bd,
				hoodBlack
			),
			Dress.box(
				F,
				"XbSideR",
				wu + bw * 0.5,
				bv0 + bh * 0.5,
				bd * 0.5,
				0.04,
				bh,
				bd,
				hoodBlack
			),
		}
		local cells = if deepBasket then 6 else 5
		local cellW = bw / cells
		local diagL = math.sqrt(cellW * cellW + bh * bh)
		local diagAng = math.atan2(bh, cellW)
		for ci = 0, cells - 1 do
			local cx = wu - bw * 0.5 + (ci + 0.5) * cellW
			for _, sSign in { -1, 1 } do
				local xb = Dress.box(F, "XbDiag", 0, 0, 0, diagL, 0.022, 0.025, hoodBlack)
				xb.CFrame = F.cf
					* CFrame.new(Vector3.new(cx, bv0 + bh * 0.5, bd) * SPM)
					* CFrame.Angles(0, 0, sSign * diagAng)
				table.insert(bPieces, xb)
			end
		end
		safeWeld(F, bPieces, "XLatticeBasket4", hoodBlack, false, true)
	end
	for _, v in { 5.35, 8.45 } do
		Dress.window(F, -2.15, v, 1.95, 1.35, { frame = frame, glass = glass, cols = 2 })
		addHoodAndXBasket(-2.15, v, 1.95, 1.35, false)
		Dress.window(F, 1.15, v, 3.05, 1.72, { frame = frame, glass = glass, cols = 3 })
		addHoodAndXBasket(1.15, v, 3.05, 1.72, true)
	end

	-- 전면 갈색 블록 포장 마당(w=0.05..4.35, CanCollide=false) + 흰 주차 구획선 2줄
	Dress.box(F, "BrownPaving4", 0, 0.012, 2.2, b.W - 0.1, 0.025, 4.3, {
		color = rgb(122, 98, 86),
		material = Enum.Material.Brick,
	}, false)
	for _, lu in { -1.65, 1.55 } do
		Dress.box(F, "BayLine4", lu, 0.032, 2.2, 0.1, 0.012, 4.1, { color = WHITE }, false)
	end

	-- 좌측(-h-0.12) 백색 경사 담장 + 황흑 줄무늬 앞기둥 + 초록 타원 우체통('MINI MINI') + 기대 세운 자전거 2대!
	local wallWLook: Dress.Look = { color = rgb(228, 226, 220), family = "painted_concrete" }
	local gwPieces: { BasePart } = {
		Dress.box(F, "GwHi", -h - 0.12, 1.18, 0.55, 0.22, 2.36, 1.1, wallWLook),
		Dress.box(F, "GwMid", -h - 0.12, 0.72, 1.95, 0.22, 1.44, 1.75, wallWLook),
		Dress.box(F, "GwLow", -h - 0.12, 0.54, 3.45, 0.22, 1.08, 1.4, wallWLook),
		Dress.box(F, "GwPier", -h - 0.12, 0.56, 4.2, 0.34, 1.12, 0.34, wallWLook),
	}
	safeWeld(F, gwPieces, "WhiteGardenWall4", wallWLook, true, true)
	local capPieces: { BasePart } = {
		Dress.box(F, "GcHi", -h - 0.12, 2.38, 0.55, 0.28, 0.06, 1.14, hoodBlack),
		Dress.box(F, "GcMid", -h - 0.12, 1.46, 1.95, 0.28, 0.06, 1.78, hoodBlack),
		Dress.box(F, "GcLow", -h - 0.12, 1.1, 3.45, 0.28, 0.06, 1.44, hoodBlack),
		Dress.box(F, "GcPier", -h - 0.12, 1.14, 4.2, 0.4, 0.06, 0.4, hoodBlack),
	}
	safeWeld(F, capPieces, "GardenWallCap4", hoodBlack, false, true)
	-- 앞기둥 황흑 경고 줄무늬
	Dress.box(F, "PierStripeY", -h - 0.12, 0.56, 4.38, 0.26, 1.02, 0.02, {
		color = rgb(224, 188, 36),
	}, false)
	Dress.box(F, "PierStripeB", -h - 0.12, 0.56, 4.395, 0.1, 1.02, 0.02, {
		color = INK,
	}, false)
	-- 초록 원통 우체통 포스트('MINI MINI')
	local mbGreen: Dress.Look = { color = rgb(38, 86, 52), material = METAL }
	local mbPieces: { BasePart } = {
		Dress.box(F, "MbLeg1", -h - 0.12, 1.24, 4.08, 0.05, 0.24, 0.05, mbGreen),
		Dress.box(F, "MbLeg2", -h - 0.12, 1.24, 4.26, 0.05, 0.24, 0.05, mbGreen),
		Dress.box(F, "MbBox", -h - 0.12, 1.5, 4.17, 0.34, 0.36, 0.54, mbGreen),
	}
	safeWeld(F, mbPieces, "GreenMailboxPost4", mbGreen, false, true)
	local mbSign = Dress.sign(F, -h - 0.12, 1.5, 4.46, 0.32, 0.24, rgb(228, 220, 198), {
		{ text = "MINI MINI", color = INK, sy = 0.68 },
	}, { lit = false })
	fitSignCanvas(mbSign, 0.32, 0.24, { { text = "MINI MINI", color = INK, sy = 0.68 } }, 104)
	-- 기대 세운 자전거 2대(w=0.85, 2.45 → Body w=0 및 상호 바퀴 완전 회피, CanCollide=false)
	for bIdx, bSpec in { { w = 0.85, c = rgb(186, 44, 42) }, { w = 2.45, c = rgb(224, 184, 44) } } do
		local bkLook: Dress.Look = { color = bSpec.c, material = METAL }
		local bPieces: { BasePart } = {
			Dress.box(F, "BkFr", -h + 0.24, 0.54, bSpec.w, 0.12, 0.44, 0.88, bkLook),
			Dress.box(F, "BkHb", -h + 0.24, 0.86, bSpec.w + 0.34, 0.44, 0.04, 0.04, bkLook),
		}
		for _, dw in { -0.44, 0.44 } do
			local wh = Dress.box(F, "BkWh", -h + 0.24, 0.28, bSpec.w + dw, 0.08, 0.54, 0.54, bkLook)
			wh.Shape = Enum.PartType.Cylinder
			table.insert(bPieces, wh)
		end
		safeWeld(F, bPieces, "ParkedBike4_" .. tostring(bIdx), bkLook, false, true)
	end

	Dress.window(L, 0, 5.35, 1.4, 1.2, { frame = frame, glass = glass })
	Dress.window(R, 0, 5.35, 1.4, 1.2, { frame = frame, glass = glass })
	downpipe(F, -h + 0.12, TOP, rgb(86, 90, 94), { wOff = 0.0 })
	Dress.parapet(b, TOP, 0.42, limestone, rgb(56, 58, 62))
end

-- 5 미술로 생각하기: 음영 중회색 화강석 3층(fl=1 보정) + 좌측 짙은 계단실 + 2단 검정 어닝 + 은회색 바·원형 흰 엠블럼·'미술로 생각하기 안동학원' + 높은 목재 테라스·벤치·4단 계단·15개 꽃화분(w<=1.90m 엄수!).
-- 근거: RHwKNitH5m1FU1QI8idBoA(352°), PAIRS2/Gangnam3__강남3길_5.jpg, AUDIT.md L151
Gangnam3["강남3길 5"] = function(model: Model)
	ensureFullBody(model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(138, 138, 142), family = "granite_panel" }
	local darkBay: Dress.Look = { color = rgb(68, 70, 74), family = "granite_panel" }
	local frame, glass = INK, rgb(44, 62, 72)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	-- 좌측 짙은 회색 계단실 베이(-h..-h+1.85) + 계단실 유리 + 좌측 소형 검정 어닝
	Dress.box(F, "LeftDarkBay5", -h + 0.92, TOP * 0.5, 0.04, 1.85, TOP, 0.08, darkBay)
	Dress.window(F, -h + 0.92, 6.4, 1.48, 6.2, {
		frame = INK,
		glass = rgb(44, 72, 88),
		cols = 2,
		rows = 4,
		w = 0.08,
	})
	ribbedAwning(F, -h + 0.92, 2.66, 1.72, 0.72, 0.24, rgb(28, 30, 34), rgb(44, 46, 50))

	-- 1층 전면 유리창(테라스 데크 v=0.52 위) + 우측 유리 출입문(v=0.52 데크 위 안착! '미술로 생각하기')
	glazing(F, -h + 1.9, h - 0.25, 0.52, 2.65, 4, rgb(32, 30, 30), rgb(26, 30, 34), true)
	local doorFace5: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0.52 * SPM, 0),
		width = b.W,
		parent = F.parent,
	}
	doorDetail(doorFace5, h - 0.88, {
		width = 1.12,
		height = 2.08,
		wOff = 0.15,
		frameCol = INK,
		walkable = false,
		double = false,
		stepH = 0,
		noMat = true,
	})
	windowSticker(F, h - 0.88, 1.72, 0.19, 0.9, 0.28, nil, {
		{ text = "미술로 생각하기", color = rgb(228, 232, 234), sy = 0.72 },
	}, { lit = false, canvasH = 104 })

	-- 2단 단차 매트블랙 리브 어닝(좌측 테라스 v=2.74, 우측 출입문 약간 높은 v=2.90!)
	ribbedAwning(F, -0.05, 2.74, h * 2 - 3.7, 0.92, 0.28, rgb(26, 28, 30), rgb(42, 44, 48))
	ribbedAwning(F, h - 0.98, 2.9, 1.65, 0.92, 0.28, rgb(26, 28, 30), rgb(42, 44, 48))

	-- 은회색 가로 바 + 둥근 흰 원형 엠블럼 + 컬러풀/굵은 '미술로 생각하기' + '안동학원'(전화번호·캐릭터 제외!)
	Dress.box(F, "SignBar5", 0.95, 3.42, 0.08, 6.65, 0.44, 0.12, {
		color = rgb(184, 188, 194),
		material = METAL,
	})
	local embRim = Dress.box(F, "EmblemRim5", -1.15, 3.42, 0.15, 0.06, 0.92, 0.92, {
		color = rgb(72, 76, 82),
		material = METAL,
	}, false)
	embRim.Shape = Enum.PartType.Cylinder
	embRim.CFrame = F.cf
		* CFrame.new(Vector3.new(-1.15, 3.42, 0.15) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local embDisc = Dress.box(F, "EmblemWhite5", -1.15, 3.42, 0.175, 0.05, 0.84, 0.84, {
		color = WHITE,
	}, false)
	embDisc.Shape = Enum.PartType.Cylinder
	embDisc.CFrame = F.cf
		* CFrame.new(Vector3.new(-1.15, 3.42, 0.175) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	-- 원형 엠블럼 위 중립 컬러 팔레트 점 4개 + 문구
	for _, dot in
		{
			{ -1.32, 3.5, rgb(214, 72, 62) },
			{ -1.12, 3.58, rgb(236, 186, 44) },
			{ -0.96, 3.48, rgb(54, 146, 188) },
			{ -1.14, 3.34, rgb(86, 168, 78) },
		}
	do
		local pDot = Dress.box(F, "PalDot5", dot[1], dot[2], 0.21, 0.02, 0.14, 0.14, {
			color = dot[3],
		}, false)
		pDot.Shape = Enum.PartType.Cylinder
		pDot.CFrame = F.cf
			* CFrame.new(Vector3.new(dot[1], dot[2], 0.21) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
	end
	local artSign = Dress.sign(F, 1.48, 3.42, 0.155, 4.1, 0.52, nil, {
		{
			text = '<font color="#2A6EA8">미</font><font color="#2B3038">술로</font> <font color="#B8443C">생</font><font color="#2B3038">각하기</font>',
			color = INK,
			sy = 0.78,
			thick = 0.032,
		},
	}, { lit = true })
	fitSignCanvas(
		artSign,
		4.1,
		0.52,
		{ { text = "미술로 생각하기", color = INK, sy = 0.78 } },
		112
	)
	local subSign5 = Dress.sign(F, 3.88, 3.42, 0.155, 0.92, 0.28, nil, {
		{ text = "안동학원", color = rgb(44, 48, 54), sy = 0.72 },
	}, { lit = false })
	fitSignCanvas(subSign5, 0.92, 0.28, { { text = "안동학원", color = INK, sy = 0.72 } }, 104)

	-- 높은 어두운 목재 테라스 데크 + 낮은 난간 + 나무 벤치 2개 + 우측 4단 넓은 목재 계단 + 15개 꽃화분(w<=1.90m 엄수!)
	local deckWood: Dress.Look = { color = rgb(68, 52, 42), material = WOOD }
	local benchWood: Dress.Look = { color = rgb(134, 88, 58), material = WOOD }
	local deckPieces: { BasePart } = {
		Dress.box(F, "DeckFloor", -0.05, 0.26, 0.62, h * 2 - 3.9, 0.52, 1.18, deckWood),
		Dress.box(F, "DeckRailT", -0.05, 0.9, 1.16, h * 2 - 3.9, 0.06, 0.06, deckWood),
		Dress.box(F, "DeckRailM", -0.05, 0.7, 1.16, h * 2 - 3.9, 0.04, 0.04, deckWood),
	}
	for pIdx = 0, 5 do
		local pu = -h + 1.95 + (h * 2 - 4.0) * pIdx / 5
		table.insert(
			deckPieces,
			Dress.box(F, "DeckPost", pu, 0.72, 1.16, 0.06, 0.42, 0.06, deckWood)
		)
	end
	for sIdx = 1, 4 do
		local sv = 0.52 - (sIdx - 1) * 0.12
		local sw = if sIdx == 1 then 0.33 else 0.48 + (sIdx - 1) * 0.34
		local sz = if sIdx == 1 then 0.66 else 0.34
		table.insert(
			deckPieces,
			Dress.box(F, "DeckStp", h - 1.12, sv * 0.5, sw, 1.8, sv, sz, deckWood)
		)
	end
	safeWeld(F, deckPieces, "TerraceDeckAndSteps5", deckWood, false, true)
	Dress.box(
		F,
		"StepMat5",
		h - 1.12,
		0.015,
		1.78,
		1.05,
		0.02,
		0.45,
		{ color = rgb(44, 46, 50) },
		false
	)
	-- 테라스 위 따뜻한 나무 벤치 2개
	local bnPieces: { BasePart } = {}
	for _, bu in { -1.85, -0.35 } do
		table.insert(bnPieces, Dress.box(F, "BnSeat5", bu, 0.78, 0.72, 1.25, 0.06, 0.42, benchWood))
		table.insert(bnPieces, Dress.box(F, "BnBack5", bu, 0.98, 0.54, 1.25, 0.28, 0.05, benchWood))
		table.insert(
			bnPieces,
			Dress.box(F, "BnLegL", bu - 0.5, 0.65, 0.72, 0.07, 0.26, 0.38, benchWood)
		)
		table.insert(
			bnPieces,
			Dress.box(F, "BnLegR", bu + 0.5, 0.65, 0.72, 0.07, 0.26, 0.38, benchWood)
		)
	end
	safeWeld(F, bnPieces, "TerraceBenches5", benchWood, false, true)
	-- 3그루 원뿔 상록수 + 12개 알록달록 꽃화분(전부 LeafyGrass, w <= 1.88m → Gangnam3Street 콘 회피!)
	streetProps(F, {
		pots = {
			{
				u = 1.18,
				w = 1.44,
				potCol = rgb(216, 212, 208),
				leafCol = rgb(46, 86, 38),
				size = 0.92,
			},
			{
				u = 1.66,
				w = 1.44,
				potCol = rgb(216, 212, 208),
				leafCol = rgb(52, 92, 42),
				size = 0.96,
			},
			{
				u = 2.14,
				w = 1.44,
				potCol = rgb(216, 212, 208),
				leafCol = rgb(44, 82, 36),
				size = 0.92,
			},
			{
				u = -2.25,
				w = 1.56,
				potCol = rgb(228, 228, 226),
				leafCol = rgb(232, 232, 224),
				size = 0.44,
			},
			{
				u = -1.65,
				w = 1.58,
				potCol = rgb(146, 82, 58),
				leafCol = rgb(62, 98, 46),
				size = 0.4,
			},
			{
				u = -1.05,
				w = 1.62,
				potCol = rgb(186, 48, 46),
				leafCol = rgb(236, 198, 52),
				size = 0.42,
			},
			{
				u = -0.45,
				w = 1.68,
				potCol = rgb(232, 230, 226),
				leafCol = rgb(156, 88, 178),
				size = 0.44,
			},
			{
				u = 0.15,
				w = 1.62,
				potCol = rgb(228, 228, 226),
				leafCol = rgb(238, 204, 58),
				size = 0.42,
			},
			{
				u = 0.65,
				w = 1.68,
				potCol = rgb(142, 86, 62),
				leafCol = rgb(216, 112, 148),
				size = 0.44,
			},
			{
				u = 1.15,
				w = 1.82,
				potCol = rgb(232, 230, 226),
				leafCol = rgb(236, 198, 52),
				size = 0.4,
			},
			{
				u = 1.72,
				w = 1.82,
				potCol = rgb(228, 228, 226),
				leafCol = rgb(142, 82, 168),
				size = 0.42,
			},
			{
				u = 2.28,
				w = 1.78,
				potCol = rgb(232, 230, 226),
				leafCol = rgb(236, 202, 54),
				size = 0.42,
			},
			{
				u = h + 0.05,
				w = 0.72,
				potCol = rgb(62, 86, 128),
				leafCol = rgb(224, 178, 48),
				size = 0.48,
			},
			{
				u = h + 0.15,
				w = 1.24,
				potCol = rgb(78, 92, 64),
				leafCol = rgb(152, 84, 174),
				size = 0.46,
			},
			{
				u = h + 0.22,
				w = 1.72,
				potCol = rgb(224, 222, 218),
				leafCol = rgb(234, 196, 52),
				size = 0.44,
			},
		},
	})

	-- 2~3층 창(PAIRS2_5.jpg 실측: 3층에만 은색 난간, 2층엔 난간 없음!) + 우측 골목 창 + 선홈통 + 번호판 5
	for _, v in { 5.25, 8.4 } do
		Dress.window(F, -0.78, v, 2.2, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.48, v, 2.25, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	weldRail(F, -0.78, 7.64, 2.32, 0.82, rgb(186, 188, 192), 0.14, "Rail3FL5")
	weldRail(F, 2.48, 7.64, 2.38, 0.82, rgb(186, 188, 192), 0.14, "Rail3FR5")
	Dress.window(R, -2.5, 5.25, 1.8, 1.2, { frame = frame, glass = glass, cols = 2 })
	Dress.window(R, -2.5, 8.4, 1.8, 1.2, { frame = frame, glass = glass, cols = 2 })
	downpipe(R, -b.D * 0.5 + 0.2, TOP, rgb(104, 108, 114), { wOff = 0.0 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(56, 58, 62))
	flushPlate(F, -h + 0.35, 0.08, "5", 2.05)
end

-- 9 아가페교회: 음영 중회색 화강석 3층 + 돌출 화강석 포털 프레임 & 진입 계단 + 중앙 크롬 프레임 이중문·짙은 녹색 필름 + 얇은 흑색 바 위 돌출 연보라·백색 3D '아가페교회' + 우측 적갈색 칠판 입간판.
-- 근거: lVRWjhGO-GsBB54Vp8i55w(352°), PAIRS2/Gangnam3__강남3길_9.jpg, AUDIT.md L152
Gangnam3["강남3길 9"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local chrome: Dress.Look = { color = rgb(184, 188, 194), material = METAL, reflect = 0.25 }
	local frame, glass = WHITE, rgb(52, 74, 86)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)

	-- 1층 돌출 화강석 포털 프레임(w=0..0.28) + 전폭 화강석 계단(v=0..0.22, w=0..0.52)
	Dress.box(F, "PortalPierL9", -h + 0.42, 1.46, 0.14, 0.84, 2.92, 0.28, stone, true)
	Dress.box(F, "PortalPierR9", h - 0.42, 1.46, 0.14, 0.84, 2.92, 0.28, stone, true)
	Dress.box(F, "PortalLintel9", 0, 2.9, 0.15, b.W, 0.32, 0.3, stone, true)
	Dress.box(F, "GraniteStep9", 0, 0.11, 0.26, b.W - 1.5, 0.22, 0.52, {
		color = rgb(132, 134, 138),
		family = "painted_concrete",
	}, false)

	-- 중앙 크롬 프레임 양개 유리문 + 짙은 숲녹색 프라이버시 유리(4칸) + 백색 글씨!
	glazing(F, -h + 0.84, h - 0.84, 0.22, 2.74, 4, chrome.color, rgb(28, 46, 38), true)
	local doorFace9: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0.22 * SPM, 0),
		width = b.W,
		parent = F.parent,
	}
	doorDetail(doorFace9, 0, {
		width = 2.48,
		height = 1.96,
		wOff = 0.15,
		frameCol = chrome.color,
		handleCol = rgb(36, 38, 42),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	Dress.box(F, "ChromeTransom9", 0, 2.18, 0.155, 2.52, 0.06, 0.06, chrome, false)
	windowSticker(F, 0, 2.46, 0.15, 2.38, 0.42, nil, {
		{ text = "하나님은 사랑이시라", color = rgb(238, 240, 238), sy = 0.76 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, -0.62, 1.2, 0.19, 1.08, 0.24, nil, {
		{ text = "환영합니다 Welcome", color = WHITE, sy = 0.72 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, 0.62, 1.2, 0.19, 1.08, 0.24, nil, {
		{ text = "아가페교회", color = WHITE, sy = 0.74 },
	}, { lit = false, canvasH = 104 })
	windowSticker(F, -2.85, 1.38, 0.15, 1.95, 0.92, nil, {
		{
			text = "아가페교회\n하나님이 우리를 사랑하시는 사랑을\n우리가 알고 믿었노니\n하나님은 사랑이시라",
			color = rgb(232, 234, 232),
			sy = 0.78,
		},
	}, { lit = false, canvasH = 160 })
	windowSticker(F, 2.15, 1.25, 0.15, 1.55, 0.34, nil, {
		{ text = "Agape Church", color = rgb(232, 234, 232), sy = 0.72 },
	}, { lit = false, canvasH = 104 })

	-- 얇은 흑색 백킹 바(sv=0.38) + 바 위로 솟는 돌출 연보라·백색 3D '아가페교회'(sv=0.68)!
	Dress.box(F, "ChurchBar9", -0.65, 3.36, 0.1, 5.4, 0.38, 0.18, {
		color = rgb(26, 28, 32),
		material = METAL,
	})
	local churchSub = Dress.sign(F, -2.42, 3.36, 0.205, 1.68, 0.28, nil, {
		{ text = "대한예수교장로회", color = rgb(224, 226, 232), sy = 0.76 },
	}, { lit = true })
	fitSignCanvas(
		churchSub,
		1.68,
		0.28,
		{ { text = "대한예수교장로회", color = WHITE, sy = 0.76 } },
		104
	)
	-- 연보라·백색 3D 글자 백킹 + 전면
	local churchMain = Dress.sign(F, 0.55, 3.46, 0.225, 3.55, 0.68, nil, {
		{ text = "아가페교회", color = rgb(192, 194, 242), sy = 0.84, thick = 0.042 },
	}, { lit = true })
	fitSignCanvas(
		churchMain,
		3.55,
		0.68,
		{ { text = "아가페교회", color = rgb(192, 194, 242), sy = 0.84 } },
		112
	)

	-- 우측 화강석 계단 위 적갈색 원목 테두리 A-프레임 칠판 입간판('아가페 교회 / 주일예배 11:00', v=0.22 위 안착!)
	local cbFace: Dress.Face = {
		cf = F.cf * CFrame.new(Vector3.new(2.95, 0.22, 0.34) * SPM),
		width = 0.6,
		parent = F.parent,
	}
	local cbWood: Dress.Look = { color = rgb(142, 54, 34), material = WOOD }
	local cbPieces: { BasePart } = {
		Dress.box(cbFace, "CbL", -0.27, 0.42, 0.04, 0.05, 0.84, 0.04, cbWood),
		Dress.box(cbFace, "CbR", 0.27, 0.42, 0.04, 0.05, 0.84, 0.04, cbWood),
		Dress.box(cbFace, "CbT", 0, 0.82, 0.04, 0.58, 0.05, 0.04, cbWood),
		Dress.box(cbFace, "CbB", 0, 0.16, 0.04, 0.54, 0.04, 0.04, cbWood),
		Dress.box(cbFace, "CbBackL", -0.27, 0.42, -0.14, 0.04, 0.82, 0.04, cbWood),
		Dress.box(cbFace, "CbBackR", 0.27, 0.42, -0.14, 0.04, 0.82, 0.04, cbWood),
	}
	safeWeld(cbFace, cbPieces, "ChalkboardFrame9", cbWood, false, true)
	local cbSign = Dress.sign(cbFace, 0, 0.5, 0.07, 0.48, 0.62, rgb(36, 38, 42), {
		{ text = "아가페 교회\n주일예배 11:00", color = rgb(236, 236, 232), sy = 0.72 },
	}, { lit = false })
	fitSignCanvas(
		cbSign,
		0.48,
		0.62,
		{ { text = "아가페 교회\n주일예배 11:00", color = WHITE, sy = 0.72 } },
		120
	)

	for _, v in { 5.25, 8.4 } do
		Dress.window(F, 0, v, 8.8, 1.55, { frame = frame, glass = glass, cols = 5 })
	end
	Dress.window(L, 2.5, 5.25, 1.6, 1.2, { frame = frame, glass = glass })
	Dress.window(L, 2.5, 8.4, 1.6, 1.2, { frame = frame, glass = glass })
	downpipe(F, -h + 0.12, TOP, rgb(104, 108, 114), { wOff = 0.0, vBot = 3.08 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	flushPlate(F, -h + 0.42, 0.28, "9", 2.05)
end

-- 11 주식회사 예환 YEHWAN (ShopFloor 보존 door=0.2, fl=1 보정!): 좌측 흑색 슬레이트 계단탑·자체 출입문 + 우측 코발트블루 수직 프레임 + 1층 하부 65% 백색 불투명 필름 + 5줄 흰 주차 구획선 & 강철 배수판.
-- 근거: IcqxptDJLtSrWgUyk0BnJw(352°), PAIRS2/Gangnam3__강남3길_11.jpg, AUDIT.md L153
Gangnam3["강남3길 11"] = function(model: Model)
	ensureFullBody(model)
	local b = safeOpen(model, { doorAt = 0.2 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(144, 146, 150), family = "granite_panel" }
	local darkSlate: Dress.Look = { color = rgb(42, 46, 52), family = "painted_concrete" }
	local blueTrim: Dress.Look = { color = rgb(22, 58, 114), material = METAL }
	local frame, glass = rgb(138, 144, 150), rgb(54, 96, 128)
	local door = b.doorU or 0.2
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 좌측 흑색 슬레이트 계단탑(v=3.1..TOP, w=0..0.16 → Front1F 0.14 앞 깔끔 노출, 가로 홈줄눈!)
	Dress.box(
		F,
		"LeftDarkCol",
		-h + 0.72,
		(3.1 + TOP) * 0.5,
		0.08,
		1.45,
		TOP - 3.1,
		0.16,
		darkSlate
	)
	wallJoints(
		F,
		-h + 0.04,
		-h + 1.4,
		3.2,
		TOP - 0.1,
		0.45,
		0,
		rgb(24, 26, 30),
		0.165,
		{ noVert = true }
	)
	-- 우측 코발트블루 수직 프레임 + 가로 패널 줄눈 + CCTV
	Dress.box(F, "RightBlueCol", h - 0.32, TOP * 0.5, 0.08, 0.65, TOP, 0.16, blueTrim)
	wallJoints(
		F,
		h - 0.62,
		h - 0.02,
		0.4,
		TOP - 0.1,
		0.9,
		0,
		rgb(14, 38, 78),
		0.165,
		{ noVert = true }
	)
	wallUtils(F, { wOff = 0.16, cctv = { u = h - 0.32, v = 3.48, yaw = -18 } })

	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 1.52, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.72, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 좌측 계단실 자체 현관문(-h+0.75) + CCTV 안내판 + 번호판 11
	doorDetail(F, -h + 0.75, {
		width = 0.84,
		height = 2.34,
		wOff = 0.15,
		frameCol = rgb(44, 48, 52),
		walkable = false,
		double = false,
		stepH = 0,
		matCol = rgb(44, 46, 50),
	})
	local cctvPlate11 = Dress.sign(F, -h + 0.18, 1.65, 0.155, 0.24, 0.3, rgb(196, 42, 42), {
		{ text = "CCTV\n작동중", color = WHITE, sy = 0.74 },
	}, { lit = false })
	fitSignCanvas(
		cctvPlate11,
		0.24,
		0.3,
		{ { text = "CCTV\n작동중", color = WHITE, sy = 0.74 } },
		104
	)
	flushPlate(F, -h + 1.36, 0.14, "11", 2.05)

	-- 1층 점포 유리 + 하부 65% 백색 불투명 프라이버시 필름(door=0.2 ±0.95 개방 유지!)
	local lb0, lb1 = -h + 1.52, door - 0.95
	local rb0, rb1 = door + 0.95, h - 0.72
	glazing(F, lb0, lb1, 0.08, 2.48, 2, rgb(122, 128, 134), rgb(84, 102, 114), false)
	glazing(F, rb0, rb1, 0.08, 2.48, 2, rgb(122, 128, 134), rgb(84, 102, 114), false)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.44,
		wOff = 0.15,
		frameCol = rgb(44, 48, 52),
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	for _, span in { { lb0 + 0.06, lb1 - 0.06 }, { rb0 + 0.06, rb1 - 0.06 } } do
		if span[2] - span[1] > 0.2 then
			local film = Dress.box(
				F,
				"WhiteFilm11",
				(span[1] + span[2]) * 0.5,
				0.88,
				0.145,
				span[2] - span[1],
				1.56,
				0.015,
				{ color = rgb(218, 224, 226) },
				false
			)
			film.Transparency = 0.16
		end
	end

	-- 연보라-백색 전폭 간판('YEHWAN' 영문 + '주식회사 예환' + 기하 산 마크 + 우측 산림용역업, 전화/팩스 제외!)
	signBox(F, 0.4, 3.04, 0.15, 6.9, 0.92, rgb(156, 154, 168), rgb(212, 210, 224), {
		{
			text = "YEHWAN",
			color = rgb(36, 40, 48),
			x = 0.21,
			sx = 0.15,
			sy = 0.38,
			thick = 0.025,
		},
		{
			text = "주식회사 예환",
			color = rgb(36, 40, 48),
			x = 0.465,
			sx = 0.33,
			sy = 0.64,
			thick = 0.028,
		},
		{
			text = "산림용역업 · 각종인허가\n산지복구 설계 및 감리",
			color = rgb(54, 58, 66),
			x = 0.81,
			sx = 0.32,
			sy = 0.54,
		},
	}, { depth = 0.14, canvasH = 112 })
	-- 좌측 단순 기하 산 실루엣 마크(SignPart 앞면 w=0.31 바깥 w=0.325 에 선명히 노출!)
	local mtnLook: Dress.Look = { color = rgb(48, 64, 58), material = METAL }
	local mtnPieces: { BasePart } = {}
	for _, mt in { { -2.72, 0.24 }, { -2.44, 0.34 } } do
		local tr = Dress.box(F, "MtnPk", 0, 0, 0, mt[2], mt[2], 0.02, mtnLook)
		tr.CFrame = F.cf
			* CFrame.new(Vector3.new(mt[1], 3.12, 0.325) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.25)
		table.insert(mtnPieces, tr)
	end
	safeWeld(F, mtnPieces, "MountainMark11", mtnLook, false, false)

	-- 2~3층 은색 프레임 5칸 창 + 하단 가로 호퍼 트랜섬 바!
	local hopBarLook: Dress.Look = { color = frame, material = METAL }
	local hopPieces: { BasePart } = {}
	for _, v in { 5.15, 8.35 } do
		Dress.window(F, 0.4, v, 6.7, 1.68, { frame = frame, glass = glass, cols = 5 })
		table.insert(
			hopPieces,
			Dress.box(F, "HopBar11", 0.4, v - 0.46, 0.13, 6.66, 0.06, 0.06, hopBarLook)
		)
	end
	safeWeld(F, hopPieces, "HopperTransoms11", hopBarLook, false, false)

	-- 콘크리트 주차 마당: 5줄 백색 구획선 + 전면 경계선 + 흑색 강철 맨홀판 + 좌측 배수 그레이팅(전부 CanCollide=false!)
	local bayPieces: { BasePart } = {
		Dress.box(F, "BayFront11", 0, 0.015, 2.75, b.W - 0.1, 0.012, 0.1, { color = WHITE }),
	}
	for _, lu in { -4.25, -2.15, -0.05, 2.05, 4.15 } do
		table.insert(
			bayPieces,
			Dress.box(F, "BayLine11", lu, 0.015, 1.4, 0.1, 0.012, 2.7, { color = WHITE })
		)
	end
	safeWeld(F, bayPieces, "FiveBayLines11", { color = WHITE }, false, false)
	Dress.box(F, "SteelCoverPlate11", -2.85, 0.014, 2.15, 1.15, 0.014, 0.85, {
		color = rgb(34, 36, 40),
		material = METAL,
	}, false)
	Dress.box(F, "TrenchGrate11", -3.95, 0.014, 1.65, 0.38, 0.014, 1.25, {
		color = rgb(74, 78, 84),
		material = METAL,
	}, false)

	-- 좌측 측면 전면 모서리 분할 배수관(간판·파사드 무간섭)
	downpipe(L, b.D * 0.5 - 0.25, 3.4, rgb(104, 108, 114), { wOff = 0.1 })
	downpipe(L, b.D * 0.5 - 0.25, TOP, rgb(104, 108, 114), { wOff = 0.0, vBot = 3.55 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(56, 62, 72))
end

-- 13 짙은 회색 매끈한 석재 패널 3층 빌라 + 좌측 3층 전고 돌출 문주 포털 프레임 + 2.2m 후퇴 1층 로비·주차부 + 적갈색 벽돌 바닥 + 빨강 '주차금지' 원형 표지판.
-- 근거: y8TIdgup0Oig7bppFfY6kw(353°) · i92jBGAUfRgeMFa-c9CLHA(353°), PAIRS2/Gangnam3__강남3길_13.jpg, AUDIT.md L154
Gangnam3["강남3길 13"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.6
	-- 거친 slate_stone 대신 매끈한 짙은 회색 석재 패널(granite_panel, 0 수동 줄눈!)
	local darkPanel: Dress.Look = { color = rgb(90, 92, 96), family = "granite_panel" }
	local frame, glass = INK, rgb(52, 74, 88)

	-- 상부 본체(v=3.2..TOP) + 후퇴 1층 코어(d=2.2..b.D) + 우측 1층 코너 기둥
	Dress.mass(F, "UpperBody", -h, h, 3.2, TOP, 0, b.D, darkPanel)
	Dress.mass(F, "LobbyCore", -h + 0.15, h - 0.15, 0, 3.2, 2.2, b.D, darkPanel)
	Dress.box(F, "RightCornerCol13", h - 0.34, 1.65, -0.25, 0.65, 3.3, 0.6, darkPanel, true)

	-- 좌측 3층 전고(0..TOP) 웅장한 돌출 문주(게이트) 포털 프레임(-h..-0.25, w=+0.35 돌출!)
	Dress.box(F, "PortalPierL13", -h + 0.58, TOP * 0.5, -0.92, 1.15, TOP, 2.55, darkPanel, true)
	Dress.box(F, "PortalPierR13", -0.82, TOP * 0.5, -0.92, 1.15, TOP, 2.55, darkPanel, true)
	for _, bv in { 3.2, 6.45, TOP - 0.52 } do
		Dress.box(
			F,
			"PortalBeam13",
			(-h - 0.25) * 0.5,
			bv,
			0.0,
			h - 0.25,
			0.68,
			0.7,
			darkPanel,
			true
		)
	end
	flushPlate(F, -0.82, 0.35, "13", 2.05)

	-- 2.2m 후퇴 1층 로비 양개 유리문(크롬 손잡이 + 매트) & 우측 3칸 브론즈 유리창
	local recFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -2.28 * SPM),
		width = b.W,
		parent = F.parent,
	}
	doorDetail(recFace, -2.62, {
		width = 2.15,
		height = 2.48,
		wOff = 0.14,
		frameCol = rgb(38, 36, 36),
		handleCol = rgb(212, 216, 222),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	Dress.box(
		F,
		"LobbyMat13",
		-2.62,
		0.035,
		-1.62,
		1.35,
		0.02,
		0.65,
		{ color = rgb(36, 38, 42) },
		false
	)
	glazing(recFace, -0.1, h - 0.72, 0.15, 2.52, 3, rgb(52, 46, 44), rgb(34, 44, 52), true)

	-- 1층 후퇴부 + 전면 마당 연속 적갈색 인터로킹 벽돌 바닥(w=-2.2..+1.25, CanCollide=false!)
	Dress.box(F, "RedBrickFloor13", 0, 0.012, -0.48, b.W, 0.025, 3.45, {
		color = rgb(108, 62, 52),
		material = Enum.Material.Brick,
	}, false)

	-- 2~3층 창: 포털 안쪽 2×2 격자 계단창(UpperBody w=0.0 밀착, 포털 +0.35 뒤 후퇴!) + 우측 3칸 창 & 검정 난간
	for _, v in { 5.05, 8.25 } do
		Dress.window(F, -2.62, v, 1.95, 1.72, {
			frame = rgb(146, 150, 156),
			glass = glass,
			cols = 2,
			rows = 2,
			w = 0.0,
		})
	end
	for _, v in { 5.15, 8.35 } do
		Dress.window(F, 2.15, v, 4.35, 1.52, { frame = frame, glass = glass, cols = 3 })
		weldRail(F, 2.15, v - 0.8, 4.5, 0.72, rgb(34, 36, 40), 0.14, "Rail13")
	end

	-- 좌측 앞 모서리 빨강 원형 '주차금지' 독립 스탠드 표지판(CanCollide=false)
	local coneBase = Dress.box(F, "RedStandBase13", -h - 0.25, 0.24, 1.35, 0.48, 0.36, 0.36, {
		color = rgb(212, 62, 36),
		material = Enum.Material.SmoothPlastic,
	}, false)
	coneBase.Shape = Enum.PartType.Cylinder
	coneBase.CFrame = F.cf
		* CFrame.new(Vector3.new(-h - 0.25, 0.24, 1.35) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local discRim = Dress.box(F, "RedStandRim13", -h - 0.25, 0.68, 1.35, 0.05, 0.4, 0.4, {
		color = rgb(212, 62, 36),
	}, false)
	discRim.Shape = Enum.PartType.Cylinder
	discRim.CFrame = F.cf
		* CFrame.new(Vector3.new(-h - 0.25, 0.68, 1.35) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local np13 = Dress.sign(F, -h - 0.25, 0.68, 1.385, 0.32, 0.32, WHITE, {
		{ text = "주차금지", color = rgb(192, 38, 36), sy = 0.72, thick = 0.015 },
	}, { lit = false })
	np13.Size = Vector3.new(0.32, 0.32, 0.025) * SPM
	np13.CFrame = F.cf * CFrame.new(Vector3.new(-h - 0.25, 0.68, 1.385) * SPM)
	fitSignCanvas(
		np13,
		0.32,
		0.32,
		{ { text = "주차금지", color = rgb(192, 38, 36), sy = 0.72 } },
		104
	)

	Dress.window(L, 1.8, 5.15, 1.4, 1.3, { frame = frame, glass = glass })
	Dress.window(L, 1.8, 8.35, 1.4, 1.3, { frame = frame, glass = glass })
	downpipe(L, b.D * 0.5 - 0.28, TOP, rgb(68, 72, 76), { wOff = 0.0 })
	Dress.parapet(b, TOP, 0.42, darkPanel, rgb(44, 46, 50))
end

-- 17 유영설비: 1층 광택 흑갈색 화강석·시공 안내 포스터 + 전폭 2.1m 돌출 베이지 벽돌 2층 발코니 파라펫 + 좌측 끝 연두 '유영설비' 간판 + 파랑 천막·화분·위성접시 + 5분할 아치형 붉은 밑면 지붕 + 마당 박스·10개 화분(w<=3.4m 엄수!).
-- 근거: 0J4OFNjJvBBtdoXPJANTBg(352°) · 9_f2ThcuEz89r5SUdH6gtA(353°), PAIRS2/Gangnam3__강남3길_17.jpg, AUDIT.md L155
Gangnam3["강남3길 17"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local darkStone: Dress.Look = { color = rgb(38, 34, 34), family = "granite_panel" }
	local beigeBrick: Dress.Look = { color = rgb(172, 146, 114), family = "brick_beige" }
	local taupeStucco: Dress.Look = { color = rgb(144, 128, 118), family = "painted_concrete" }
	local copingGray: Dress.Look = { color = rgb(172, 170, 166), family = "painted_concrete" }

	-- 1층 광택 흑갈색 화강석(granite_panel 자동 줄눈) + 후퇴 2층 먼지빛 회갈 스터코(w=-0.55..-b.D)
	Dress.mass(F, "Body1F", -h, h, 0, 3.05, 0, b.D, darkStone)
	Dress.mass(F, "Body2F", -h + 0.15, h - 0.15, 3.05, TOP, 0.55, b.D, taupeStucco)

	-- 1층 점포 유리: 좌측 시공 포스터 2장 + 중앙 4칸 양개문 + 우측 기둥 번호판 17 + 우측 끝 주거 유리문
	glazing(F, -h + 0.35, -1.45, 0.08, 2.65, 3, rgb(134, 132, 128), rgb(34, 42, 46), true)
	windowSticker(F, -3.95, 1.48, 0.15, 1.12, 1.55, rgb(232, 234, 232), {
		{
			text = "전문건설업\n가스시설시공업\n난방시공업",
			color = rgb(44, 48, 56),
			sy = 0.72,
		},
	}, { lit = false, canvasH = 148 })
	windowSticker(F, -2.55, 1.48, 0.15, 1.12, 1.55, rgb(232, 234, 232), {
		{
			text = "가스 설비\n수도 설비\n보일러 설비\n보일러 배관",
			color = rgb(44, 48, 56),
			sy = 0.74,
		},
	}, { lit = false, canvasH = 160 })
	glazing(F, -1.25, 2.95, 0.06, 2.65, 4, rgb(148, 146, 142), rgb(32, 42, 46), true)
	doorDetail(F, 0.85, {
		width = 1.95,
		height = 2.38,
		wOff = 0.15,
		frameCol = rgb(148, 146, 142),
		handleCol = rgb(212, 216, 222),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	flushPlate(F, 3.25, 0.0, "17", 1.95)
	Dress.box(F, "Intercom17", 3.25, 1.45, 0.03, 0.16, 0.24, 0.04, {
		color = rgb(186, 190, 194),
		material = METAL,
	}, false)
	doorDetail(F, h - 0.92, {
		width = 1.05,
		height = 2.48,
		wOff = 0.03,
		frameCol = rgb(72, 68, 66),
		walkable = false,
		double = false,
		stepH = 0,
		noMat = true,
	})

	-- 전폭 돌출 2층 베이지 벽돌 발코니 파라펫(총 깊이 2.1m: w=-0.55..+1.58!) + 회색 물끊기 슬래브 + 수직 신축줄눈 4줄
	Dress.box(F, "BalcSlab17", 0, 3.03, 0.52, b.W + 0.12, 0.16, 2.18, copingGray, true)
	Dress.box(F, "BalcWall17", 0, 3.69, 1.46, b.W + 0.1, 1.18, 0.24, beigeBrick, true)
	Dress.box(F, "BalcSideL17", -h, 3.69, 0.52, 0.22, 1.18, 2.1, beigeBrick, true)
	Dress.box(F, "BalcSideR17", h, 3.69, 0.52, 0.22, 1.18, 2.1, beigeBrick, true)
	Dress.box(F, "BalcCoping17", 0, 4.32, 1.46, b.W + 0.14, 0.09, 0.3, copingGray)
	local expPieces: { BasePart } = {}
	for _, eu in { -2.6, 0, 2.6, 4.4 } do
		table.insert(
			expPieces,
			Dress.box(F, "ExpSlit", eu, 3.69, 1.59, 0.035, 1.16, 0.02, { color = rgb(58, 52, 48) })
		)
	end
	safeWeld(F, expPieces, "ParapetExpJoints17", { color = rgb(58, 52, 48) }, false, false)

	-- 좌측 끝에만 부착된 연두 '유영설비' 간판(BalcWall17 w=1.58 밀착 + 흰 테두리 + 68% 굵은 글자, 전화번호 제외!)
	signBox(F, -h + 1.98, 3.68, 1.64, 3.85, 1.04, WHITE, rgb(154, 186, 102), {
		{ text = "전문건설업", color = rgb(242, 246, 224), y = 0.22, sy = 0.24 },
		{
			text = "유 영 설 비",
			color = rgb(246, 250, 228),
			y = 0.62,
			sy = 0.66,
			thick = 0.035,
		},
	}, { depth = 0.14, trim = 0.05, canvasH = 120 })

	-- 발코니 장식 원형 링 난간 + 파랑 천막·선반 + 테라스 화분 6개 + 우측 모서리 흰 위성접시!
	local railCol = rgb(138, 142, 148)
	weldRail(F, 0, 4.36, b.W - 0.1, 0.78, railCol, 1.48, "BalcRail17")
	-- 파랑 방수천막 + 테라스 수납적재(하단 v=3.11 BalcSlab17 바닥까지 단단히 지지!)
	Dress.box(F, "BlueTarpL17", -2.2, 4.12, 0.9, 4.2, 2.02, 0.85, {
		color = rgb(44, 118, 164),
		material = Enum.Material.Fabric,
	}, false)
	Dress.box(F, "BlueTarpM17", 1.1, 4.18, 0.86, 2.1, 2.14, 0.78, {
		color = rgb(52, 128, 174),
		material = Enum.Material.Fabric,
	}, false)
	Dress.box(F, "SatDishMast17", h - 0.55, 4.78, 1.44, 0.05, 0.86, 0.05, {
		color = railCol,
		material = METAL,
	}, false)
	local dish17 = Dress.box(F, "SatDish17", h - 0.55, 5.18, 1.35, 0.08, 0.72, 0.72, {
		color = WHITE,
		material = METAL,
	}, false)
	dish17.Shape = Enum.PartType.Cylinder
	dish17.CFrame = F.cf
		* CFrame.new(Vector3.new(h - 0.55, 5.18, 1.35) * SPM)
		* CFrame.Angles(0, math.pi * 0.42, 0.22)
	-- 테라스 화분 6개(LeafyGrass, BalcCoping17 w=1.46, v=4.365 위 직접 안착!)
	local terFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 4.365 * SPM, 0),
		width = b.W,
		parent = F.parent,
	}
	streetProps(terFace, {
		pots = {
			{
				u = -3.6,
				w = 1.46,
				potCol = rgb(146, 86, 62),
				leafCol = rgb(54, 92, 42),
				size = 0.48,
			},
			{
				u = -1.2,
				w = 1.46,
				potCol = rgb(78, 82, 86),
				leafCol = rgb(62, 98, 46),
				size = 0.52,
			},
			{
				u = 0.8,
				w = 1.46,
				potCol = rgb(212, 210, 206),
				leafCol = rgb(58, 94, 44),
				size = 0.5,
			},
			{
				u = 2.4,
				w = 1.46,
				potCol = rgb(142, 84, 58),
				leafCol = rgb(52, 88, 40),
				size = 0.54,
			},
			{
				u = 3.4,
				w = 1.46,
				potCol = rgb(198, 196, 192),
				leafCol = rgb(64, 102, 48),
				size = 0.52,
			},
			{
				u = 4.2,
				w = 1.46,
				potCol = rgb(138, 82, 58),
				leafCol = rgb(56, 90, 42),
				size = 0.48,
			},
		},
	})

	-- 후퇴 2층 창: 좌·우 미닫이창 + 중앙 3개 좁은 세로 슬릿창!
	Dress.window(
		F,
		-2.95,
		5.55,
		2.2,
		1.45,
		{ frame = INK, glass = rgb(52, 64, 72), cols = 2, w = -0.55 }
	)
	Dress.window(
		F,
		2.45,
		5.55,
		2.2,
		1.45,
		{ frame = INK, glass = rgb(52, 64, 72), cols = 2, w = -0.55 }
	)
	for _, su in { -0.55, 0, 0.55 } do
		Dress.window(
			F,
			su,
			6.15,
			0.34,
			1.15,
			{ frame = INK, glass = rgb(36, 44, 52), cols = 1, w = -0.55 }
		)
	end

	-- 5분할 아치형 지붕 캐노피(상면 청회 금속 + 하면 짙은 버건디 레드 곡면 소핏!)
	local archTopLook: Dress.Look = { color = rgb(52, 74, 96), material = METAL }
	local archRedLook: Dress.Look = { color = rgb(146, 36, 40), material = METAL }
	local topPieces: { BasePart } = {}
	local redPieces: { BasePart } = {}
	local archSpan = b.W + 0.25
	local segN = 5
	for i = 1, segN do
		local x0 = -archSpan * 0.5 + archSpan * (i - 1) / segN
		local x1 = -archSpan * 0.5 + archSpan * i / segN
		local xm = (x0 + x1) * 0.5
		local y0 = 7.05 + 0.78 * (1 - (x0 / (archSpan * 0.5)) ^ 2)
		local y1 = 7.05 + 0.78 * (1 - (x1 / (archSpan * 0.5)) ^ 2)
		local ym = (y0 + y1) * 0.5
		local sLen = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.08
		local sAng = math.atan2(y1 - y0, x1 - x0)
		local tp = Dress.box(F, "ArchTp", 0, 0, 0, sLen, 0.14, 2.35, archTopLook)
		tp.CFrame = F.cf
			* CFrame.new(Vector3.new(xm, ym + 0.12, 0.58) * SPM)
			* CFrame.Angles(0, 0, sAng)
		table.insert(topPieces, tp)
		local rp = Dress.box(F, "ArchRd", 0, 0, 0, sLen, 0.1, 2.25, archRedLook)
		rp.CFrame = F.cf * CFrame.new(Vector3.new(xm, ym, 0.58) * SPM) * CFrame.Angles(0, 0, sAng)
		table.insert(redPieces, rp)
	end
	safeWeld(F, topPieces, "ArchCanopyTop17", archTopLook, true, true)
	safeWeld(F, redPieces, "ArchCanopySoffit17", archRedLook, false, true)

	-- 마당: 흰 주차 구획선 + 좌측 택배 박스·AC 실외기 + 우측 10개 화분 군락(전부 w <= 3.35m → Gangnam3Street StreetPot 회피!)
	for _, lu in { -4.2, -0.6, 3.1 } do
		Dress.box(F, "YardLine17", lu, 0.015, 1.75, 0.1, 0.012, 3.1, { color = WHITE }, false)
	end
	acUnit(F, -2.85, 0.335, 0.04, { ground = true, scale = 0.88 })
	local boxLook: Dress.Look = { color = rgb(156, 128, 96), family = "painted_concrete" }
	local clutterPieces: { BasePart } = {
		Dress.box(F, "Carton1", -1.85, 0.25, 0.52, 0.85, 0.5, 0.48, boxLook),
		Dress.box(F, "Carton2", -2.55, 0.22, 0.72, 0.45, 0.44, 0.42, boxLook),
		Dress.box(F, "Carton3", -3.45, 0.24, 0.62, 0.52, 0.48, 0.44, boxLook),
	}
	safeWeld(F, clutterPieces, "DeliveryCartons17", boxLook, false, true)
	streetProps(F, {
		pots = {
			{
				u = 3.72,
				w = 0.82,
				potCol = rgb(218, 216, 212),
				leafCol = rgb(52, 88, 40),
				size = 0.44,
			},
			{
				u = 4.18,
				w = 1.15,
				potCol = rgb(146, 84, 58),
				leafCol = rgb(58, 94, 44),
				size = 0.52,
			},
			{
				u = 4.65,
				w = 1.48,
				potCol = rgb(78, 82, 86),
				leafCol = rgb(48, 84, 38),
				size = 0.48,
			},
			{
				u = 3.95,
				w = 1.85,
				potCol = rgb(224, 222, 218),
				leafCol = rgb(62, 98, 46),
				size = 0.46,
			},
			{
				u = 4.48,
				w = 2.18,
				potCol = rgb(138, 80, 56),
				leafCol = rgb(54, 90, 42),
				size = 0.54,
			},
			{
				u = 4.95,
				w = 2.45,
				potCol = rgb(186, 184, 178),
				leafCol = rgb(64, 102, 48),
				size = 0.5,
			},
			{
				u = 4.25,
				w = 2.78,
				potCol = rgb(222, 220, 216),
				leafCol = rgb(52, 88, 40),
				size = 0.44,
			},
			{
				u = 4.78,
				w = 3.02,
				potCol = rgb(142, 82, 58),
				leafCol = rgb(58, 94, 44),
				size = 0.48,
			},
			{
				u = 5.18,
				w = 3.25,
				potCol = rgb(216, 214, 210),
				leafCol = rgb(62, 98, 46),
				size = 0.44,
			},
			{
				u = 5.05,
				w = 1.85,
				potCol = rgb(88, 76, 68),
				leafCol = rgb(46, 82, 36),
				size = 0.56,
			},
		},
	})
	acUnit(b.right, -b.D * 0.5 + 0.55, 0.341, 0.04, { ground = true, scale = 0.9 })
end

-- 21 아뜨라움(ATRAUM) · 헬스벨 스토리 (ShopFloor 보존 door=2.8!):
-- 음영 짙은 회색 화강석 상부 + 광택 흑갈색 화강석 1층 기둥/인방 + 좌측 밀착 백색 윈도우 필름('아뜨라움') & 정사각 흰 'ATRAUM' + 우측 갈색 어닝·연두 바·돌출 백/초록 3D '헬스벨 스토리' + 파랑 X-배너(w=0.42) + 2층 흰·금 난간 & 벽부착 AC!
-- 근거: OOHzlU0my0J4A06TZFSZ8g(351°), PAIRS2/Gangnam3__강남3길_21.jpg, AUDIT.md L156
Gangnam3["강남3길 21"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(118, 114, 118), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(48, 42, 42), family = "granite_panel" }
	local frame, glass = WHITE, rgb(54, 88, 118)
	local door = b.doorU or 2.8
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, darkGranite)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, darkGranite, {
		{ u0 = -h + 0.35, u1 = -0.35, v0 = 0.12, v1 = 2.52 },
		{ u0 = 0.35, u1 = door - 0.95, v0 = 0.12, v1 = 2.52 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
		{ u0 = door + 0.95, u1 = r1 - 0.25, v0 = 0.12, v1 = 2.52 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkGranite)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, darkGranite)
	end

	-- 좌측 점포: ATRAUM 아뜨라움 (정사각 흰 간판 + 3칸 브론즈 프레임·창틀 안 밀착 백색 불투명 필름 + 3번째 칸 청록 유리문!)
	local bronzeCol = rgb(78, 66, 56)
	glazing(F, -h + 0.35, -0.35, 0.12, 2.52, 3, bronzeCol, rgb(42, 48, 52), false)
	local aSpan = -0.35 - (-h + 0.35)
	local aBay = aSpan / 3
	local aB1 = -h + 0.35 + aBay * 0.5
	local aB2 = -h + 0.35 + aBay * 1.5
	local aB3 = -h + 0.35 + aBay * 2.5
	-- 상부 투명 채광창 구분 가로바(v=2.02)
	Dress.box(F, "AtraumTransom", (-h + 0.35 - 0.35) * 0.5, 2.02, 0.15, aSpan, 0.05, 0.06, {
		color = bronzeCol,
		material = METAL,
	}, false)
	-- 1·2칸 밀착 백색 불투명 윈도우 필름(전화번호·타사 상표 제외!)
	windowSticker(F, aB1, 1.07, 0.145, aBay - 0.1, 1.84, rgb(236, 238, 236), {
		{
			text = "아뜨라움\n건강기능식품\n자연유래",
			color = rgb(52, 54, 58),
			sy = 0.62,
		},
	}, { lit = false, canvasH = 148 })
	windowSticker(F, aB2, 1.07, 0.145, aBay - 0.1, 1.84, rgb(236, 238, 236), {
		{
			text = "자연을 섭취하는 가장 쉬운 방법",
			color = rgb(72, 74, 78),
			y = 0.36,
			sy = 0.16,
		},
		{ text = "아뜨라움", color = rgb(36, 38, 42), y = 0.58, sy = 0.28, thick = 0.02 },
	}, { lit = false, canvasH = 148 })
	-- 3칸 브론즈 유리문 + 청록 반투명 띠('ATRAUM')
	doorDetail(F, aB3, {
		width = aBay - 0.08,
		height = 1.98,
		wOff = 0.15,
		frameCol = bronzeCol,
		walkable = false,
		double = false,
		stepH = 0,
		noMat = true,
	})
	windowSticker(F, aB3, 1.44, 0.19, aBay - 0.22, 0.96, rgb(42, 92, 84), {
		{ text = "ATRAUM", color = WHITE, sy = 0.42, thick = 0.02 },
	}, { lit = false, canvasH = 120 })
	-- 정사각 매트화이트 'ATRAUM' 간판(미니멀 기하 A-아치 + wide-tracked ATRAUM)
	signBox(F, -2.15, 3.22, 0.2, 1.95, 1.05, rgb(218, 218, 216), WHITE, {
		{ text = "A", color = INK, y = 0.3, sy = 0.38, thick = 0.025 },
		{ text = "ATRAUM", color = INK, y = 0.72, sy = 0.38, thick = 0.02 },
	}, { depth = 0.16, trim = 0.025, canvasH = 128 })

	-- 우측 점포: 헬스벨 스토리 (통과 출입문 door=2.8 보존! 갈색 어닝 + 연두 백킹 바 + 돌출 백/초록 3D 글자 + 하부 백색·연두 띠 필름!)
	glazing(F, 0.35, door - 0.95, 0.12, 2.52, 1, bronzeCol, rgb(62, 74, 78), false)
	glazing(F, door + 0.95, r1 - 0.25, 0.12, 2.52, 1, bronzeCol, rgb(62, 74, 78), false)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.46,
		wOff = 0.15,
		frameCol = bronzeCol,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- door ±0.95 바깥 좌·우 유리창에만 하부 백색 필름 + 연두 가로 띠('헬스벨스토리')
	for _, hSpan in { { 0.38, door - 0.98 }, { door + 0.98, r1 - 0.28 } } do
		if hSpan[2] - hSpan[1] > 0.25 then
			local hm, hw = (hSpan[1] + hSpan[2]) * 0.5, hSpan[2] - hSpan[1]
			Dress.box(F, "HbWhiteFilm", hm, 0.58, 0.145, hw, 0.92, 0.015, {
				color = rgb(232, 236, 234),
			}, false)
			windowSticker(F, hm, 1.12, 0.15, hw, 0.16, rgb(96, 186, 68), {
				{ text = "헬스벨스토리", color = WHITE, sy = 0.76 },
			}, { lit = false, canvasH = 104 })
		end
	end
	if r1 - 0.28 - (door + 0.98) > 0.6 then
		local rMid = (door + 0.98 + r1 - 0.28) * 0.5
		windowSticker(F, rMid, 1.72, 0.15, r1 - 0.34 - (door + 1.0), 0.78, rgb(32, 68, 72), {
			{ text = "건강기능식품\n상담 판매점", color = WHITE, sy = 0.72 },
		}, { lit = false, canvasH = 120 })
	end
	-- 갈색 플랫 어닝(하단 2.44m 확보 → door=2.8 통행 여유!)
	ribbedAwning(F, 3.1, 2.74, 5.45, 0.72, 0.3, rgb(58, 46, 40), rgb(42, 34, 30))
	-- 얇은 밝은 연두 백킹 바 + 돌출 대형 백색·에메랄드 3D 글자 '헬스벨 스토리'(전화번호 제외!)
	Dress.box(F, "HbLimeBar21", 3.1, 3.2, 0.16, 4.95, 0.22, 0.08, {
		color = rgb(88, 198, 72),
		material = METAL,
	})
	local hbSign = Dress.sign(F, 3.05, 3.3, 0.23, 4.35, 0.64, nil, {
		{
			text = '<font color="#FFFFFF">헬스벨</font> <font color="#8CF298">스토리</font>',
			color = WHITE,
			sy = 0.82,
			thick = 0.04,
		},
	}, { lit = true })
	fitSignCanvas(
		hbSign,
		4.35,
		0.64,
		{ { text = "헬스벨 스토리", color = WHITE, sy = 0.82 } },
		112
	)

	-- 중앙 기둥 앞 파랑 X-배너('83.3% / 탈모효과인증', u=+0.20, w=0.42 → door=2.8 및 Gangnam3Street 전신주 w≈1.95m 완전 회피!)
	Dress.box(
		F,
		"BannerStand21",
		0.2,
		0.04,
		0.42,
		0.58,
		0.08,
		0.32,
		{ color = rgb(44, 48, 54) },
		false
	)
	local xBan = Dress.sign(F, 0.2, 0.96, 0.42, 0.62, 1.72, rgb(28, 62, 136), {
		{ text = "83.3%", color = WHITE, y = 0.28, sy = 0.26, thick = 0.025 },
		{ text = "탈모효과인증", color = rgb(198, 224, 250), y = 0.52, sy = 0.18 },
	}, { lit = false })
	fitSignCanvas(
		xBan,
		0.62,
		1.72,
		{ { text = "83.3%\n탈모효과인증", color = WHITE, sy = 0.5 } },
		240
	)
	flushPlate(F, 0, 0.14, "21", 2.15)

	-- 2~3층 백색 창 + 2층 우측 흰·금 장식 방범창 + 벽부착 AC 실외기(UpperBody w=0.0 밀착!)
	for _, v in { 5.2, 8.4 } do
		Dress.window(F, -3.1, v, 3.4, 1.48, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.8, v, 3.6, 1.48, { frame = frame, glass = glass, cols = 3 })
	end
	weldRail(F, 2.8, 4.46, 3.72, 0.82, WHITE, 0.14, "Rail2FR21")
	-- 2층 우측 난간 내부 금색 장식 다이아몬드 포인트
	local goldAcc: Dress.Look = { color = rgb(196, 168, 84), material = METAL }
	local gPieces: { BasePart } = {}
	for gi = -3, 3 do
		local gd = Dress.box(F, "GoldDia", 0, 0, 0, 0.18, 0.18, 0.025, goldAcc)
		gd.CFrame = F.cf
			* CFrame.new(Vector3.new(2.8 + gi * 0.48, 4.86, 0.162) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.25)
		table.insert(gPieces, gd)
	end
	safeWeld(F, gPieces, "RailGoldAccents21", goldAcc, false, false)
	acUnit(F, 4.95, 4.78, 0.0, { ground = false, scale = 0.88 })

	downpipe(L, b.D * 0.5 - 0.25, 3.4, rgb(86, 90, 94), { wOff = 0.1 })
	downpipe(L, b.D * 0.5 - 0.25, TOP, rgb(86, 90, 94), { wOff = 0.0, vBot = 3.55 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 72, 74))
end

-- ============================================================================
-- Batch 2 (강남3길 25~35) 전용 보조 헬퍼 (L2561 이하 머지 안전 경계 유지)
-- ============================================================================

-- 두꺼운 돌출 석재 창테/처마 후드 + 미닫이 창(27·28·30·32·35 실측)
local function surroundWinB2(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	frameCol: Color3,
	glassCol: Color3,
	surCol: Color3,
	cols: number,
	opts: {
		hoodOnly: boolean?,
		border: number?,
		stain: boolean?,
		wOff: number?,
	}?
)
	local z = (opts and opts.wOff) or 0.0
	local bd = (opts and opts.border) or 0.14
	local surLook: Dress.Look = { color = surCol, family = "granite_panel" }
	if opts and opts.hoodOnly then
		Dress.box(
			f,
			"WindowHood",
			u,
			v + sv * 0.5 + bd * 0.5 + 0.05,
			z + 0.1,
			su + bd * 2 + 0.16,
			bd,
			0.2,
			surLook
		)
	else
		local pieces: { BasePart } = {
			Dress.box(
				f,
				"WsT",
				u,
				v + sv * 0.5 + bd * 0.5 + 0.04,
				z + 0.08,
				su + bd * 2 + 0.12,
				bd,
				0.16,
				surLook
			),
			Dress.box(
				f,
				"WsB",
				u,
				v - sv * 0.5 - bd * 0.5 - 0.04,
				z + 0.09,
				su + bd * 2 + 0.18,
				bd,
				0.18,
				surLook
			),
			Dress.box(
				f,
				"WsL",
				u - su * 0.5 - bd * 0.5 - 0.04,
				v,
				z + 0.08,
				bd,
				sv + 0.1,
				0.16,
				surLook
			),
			Dress.box(
				f,
				"WsR",
				u + su * 0.5 + bd * 0.5 + 0.04,
				v,
				z + 0.08,
				bd,
				sv + 0.1,
				0.16,
				surLook
			),
		}
		safeWeld(f, pieces, "WindowSurround", surLook, false, true)
	end
	Dress.window(f, u, v, su, sv, { frame = frameCol, glass = glassCol, cols = cols, w = z })
	if opts and opts.stain then
		sillStain(
			f,
			u,
			v - sv * 0.5 - (if opts.hoodOnly then 0.06 else bd + 0.08),
			su,
			nil,
			z + 0.014
		)
	end
end

-- 1층 돌출 외장(w1F)과 상부 본체(w=0) 단차에 맞춘 분할 우수관(매몰·부유 방지)
local function splitDownpipeB2(
	f: Dress.Face,
	u: number,
	topV: number,
	vSplit: number,
	w1F: number,
	col: Color3?
)
	local pipeCol = col or rgb(138, 142, 148)
	downpipe(f, u, vSplit, pipeCol, { wOff = w1F, vBot = 0.14 })
	downpipe(f, u, topV, pipeCol, { wOff = 0.0, vBot = vSplit + 0.12 })
	Dress.box(
		f,
		"DpOffset",
		u,
		vSplit + 0.06,
		w1F * 0.5 + 0.04,
		0.095,
		0.14,
		math.abs(w1F) + 0.12,
		{ color = pipeCol, material = METAL }
	)
end

-- 용접 경량 주차 자전거(35 좌측 성인 MTB + 어린이 파란 자전거, CanCollide=false)
local function bicycleB2(
	f: Dress.Face,
	u: number,
	w: number,
	baseY: number,
	wheelDia: number,
	frameCol: Color3,
	yawDeg: number
)
	local bf: Dress.Face = {
		cf = f.cf
			* CFrame.new(Vector3.new(u, baseY, w) * SPM)
			* CFrame.Angles(0, math.rad(yawDeg), 0),
		width = 2.0,
		parent = f.parent,
	}
	local r = wheelDia * 0.5
	local wb = wheelDia * 1.48
	local tireLook: Dress.Look = { color = rgb(32, 34, 38), material = Enum.Material.Rubber }
	local frameLook: Dress.Look = { color = frameCol, material = METAL }
	local wheelPieces: { BasePart } = {}
	for _, wx in { -wb * 0.5, wb * 0.5 } do
		local wh = Dress.box(bf, "BkWh", wx, r, 0, 0.055, wheelDia, wheelDia, tireLook)
		wh.Shape = Enum.PartType.Cylinder
		wh.CFrame = bf.cf
			* CFrame.new(Vector3.new(wx, r, 0) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		table.insert(wheelPieces, wh)
	end
	safeWeld(bf, wheelPieces, "BikeWheels", tireLook, false, true)

	local frPieces: { BasePart } = {
		Dress.box(bf, "BkTop", 0, wheelDia * 0.96, 0, wb * 0.62, 0.04, 0.04, frameLook),
		Dress.box(
			bf,
			"BkSeatTube",
			-wb * 0.14,
			wheelDia * 0.78,
			0,
			0.04,
			wheelDia * 0.72,
			0.04,
			frameLook
		),
		Dress.box(
			bf,
			"BkFork",
			wb * 0.42,
			wheelDia * 0.88,
			0,
			0.045,
			wheelDia * 0.95,
			0.05,
			frameLook
		),
		Dress.box(
			bf,
			"BkBar",
			wb * 0.42,
			wheelDia * 1.38,
			0,
			0.04,
			0.04,
			wheelDia * 0.78,
			frameLook
		),
		Dress.box(bf, "BkSaddle", -wb * 0.18, wheelDia * 1.2, 0, 0.22, 0.05, 0.12, frameLook),
	}
	local downTube =
		Dress.box(bf, "BkDown", wb * 0.16, wheelDia * 0.72, 0, wb * 0.62, 0.04, 0.04, frameLook)
	downTube.CFrame = bf.cf
		* CFrame.new(Vector3.new(wb * 0.16, wheelDia * 0.72, 0) * SPM)
		* CFrame.Angles(0, 0, 0.55)
	table.insert(frPieces, downTube)
	safeWeld(bf, frPieces, "BikeFrame", frameLook, false, true)
end

-- 25 샤인 옷방: 모서리 대형 짙은 현무암 애슐라 블록(1.2x0.6m 매끄러운 블록+줄눈, 거친 slate_stone 금지!) 3층 +
-- 서측 후퇴 5분할 다크 목재 창(상부 크림색 주름 커튼+따뜻한 갈색 유리) + 남서 코너 백색 하우징 세로 '샤인 옷방' 간판.
-- 근거: toi-3O8uNR8jN4dJClRQ0A(82°) · LOo5UXcoMeG7s5SBTbIuiw(353°) · Znq5E3nmmNCqmuFAFNjZXQ(353°) · PAIRS2/25
Gangnam3["강남3길 25"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남3길, 폭 10.1m)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- 서(교차 골목, 폭 12.2m, PAIRS2 주 시야)
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local sh, wh, TOP = S.width / 2, W.width / 2, 10.4
	-- 매끄러운 대형 현무암 애슐라 석재(거친 암석 노이즈 slate_stone 대신 Concrete + 1.2x0.6m 엇갈림 줄눈!)
	local basaltAshlar: Dress.Look = { color = rgb(82, 86, 92), material = Enum.Material.Concrete }
	local zincRoof: Dress.Look = { color = rgb(42, 46, 52), material = METAL }
	local timberLook: Dress.Look = { color = rgb(44, 34, 28), material = WOOD }
	local curtainCream: Dress.Look = { color = rgb(228, 224, 212), material = Enum.Material.Fabric }
	local frame, glass = rgb(36, 38, 42), rgb(52, 86, 114)

	Dress.mass(S, "Body", -sh, sh, 0, TOP, 0, W.width, basaltAshlar)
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
	-- 대형 1.2 x 0.6m 현무암 블록 엇갈림 줄눈(granite_panel 아닌 Concrete 벽이므로 wallJoints 정당 적용!)
	wallJoints(W, -wh + 0.04, wh - 0.04, 0.2, TOP - 0.06, 0.6, 1.2, rgb(116, 120, 126), 0.01, {
		stagger = true,
		thick = 0.022,
	})
	wallJoints(S, -sh + 0.04, sh - 0.04, 0.2, TOP - 0.06, 0.6, 1.2, rgb(116, 120, 126), 0.01, {
		stagger = true,
		thick = 0.022,
	})

	-- 서쪽(W, PAIRS2 정면): 후퇴 5분할 다크 목재 창(u=-1.65..+3.65, 상부 크림 커튼+하부 따뜻한 갈색 유리) + 돌출 2층 창대 띠
	local winL, winR = -1.65, 3.65
	local winMid, winW = (winL + winR) * 0.5, winR - winL
	-- 외곽 흑갈색 목재 창틀 리빌 + 5분할 세로 목재 멀리언(용접)
	local wFramePieces: { BasePart } = {
		Dress.box(W, "WfTop", winMid, 2.42, 0.05, winW + 0.16, 0.1, 0.14, timberLook),
		Dress.box(W, "WfBot", winMid, 0.42, 0.05, winW + 0.16, 0.1, 0.14, timberLook),
		Dress.box(W, "WfMid", winMid, 1.96, 0.05, winW, 0.06, 0.08, timberLook),
	}
	for i = 0, 5 do
		local mu = winL + winW * i / 5
		table.insert(
			wFramePieces,
			Dress.box(W, "WfMul", mu, 1.42, 0.05, 0.075, 1.98, 0.1, timberLook)
		)
	end
	safeWeld(W, wFramePieces, "TimberWindowFrameW", timberLook, false, true)
	-- 하부 따뜻한 앰버-브라운 반사유리 + 상부 주름 크림 커튼 5칸
	Dress.box(W, "WarmGlassW", winMid, 1.21, 0.025, winW - 0.04, 1.5, 0.03, {
		color = rgb(48, 36, 26),
		reflect = 0.18,
	})
	Dress.box(W, "CurtainTopW", winMid, 2.16, 0.03, winW - 0.06, 0.36, 0.025, curtainCream)
	local pleatPieces: { BasePart } = {}
	for pIdx = 1, 24 do
		local pu = winL + winW * pIdx / 25
		table.insert(
			pleatPieces,
			Dress.box(
				W,
				"CPleat",
				pu,
				2.16,
				0.046,
				0.02,
				0.34,
				0.015,
				{ color = rgb(198, 192, 180) }
			)
		)
	end
	safeWeld(W, pleatPieces, "CurtainPleatsW", { color = rgb(198, 192, 180) }, false, false)

	-- 서쪽 2~3층 창 + 2층 돌출 흑철 창대/인방 띠(PAIRS2/25 상단 실측) + 하부 콘크리트 기단
	Dress.box(W, "Ledge2FW", 0, 4.34, 0.1, W.width - 0.1, 0.18, 0.2, zincRoof)
	for _, v in { 5.25, 8.4 } do
		Dress.window(W, -2.8, v, 2.8, 1.55, { frame = frame, glass = glass, cols = 2 })
		Dress.window(W, 2.6, v, 2.8, 1.55, { frame = frame, glass = glass, cols = 2 })
		sillStain(W, -2.8, v - 0.8, 2.8)
		sillStain(W, 2.6, v - 0.8, 2.8)
	end
	Dress.box(
		W,
		"BasePlinthW",
		0,
		0.09,
		0.06,
		W.width,
		0.18,
		0.12,
		{ color = rgb(146, 144, 140), material = Enum.Material.Concrete },
		false
	)
	wallUtils(W, { wOff = 0.0, cctv = { u = wh - 0.22, v = 2.72, yaw = -24 } })
	flushPlate(W, -wh + 0.55, 0.0, "25", 2.1)

	-- 남서 코너 백색 외곽 하우징 + 흑색 전면 세로 돌출 간판('샤인 옷방', 전화번호 제외, PAIRS2/25 핵심 특징!)
	rectBlade(S, -sh + 0.16, 3.92, 0.56, 1.52, rgb(26, 28, 32), {
		{ text = "샤\n인\n옷\n방", color = WHITE, sy = 0.86, thick = 0.028 },
	}, { frameCol = WHITE, lit = true, canvasH = 220 })

	-- 남쪽(S, 강남3길 10.1m): 1층 4분할 목재 쇼윈도(상부 크림 커튼+따뜻한 갈색 유리) + 2~3층 4분할 창 + 슬림 난간
	local sL, sR = -sh + 0.55, sh - 0.55
	local sMid, sW = (sL + sR) * 0.5, sR - sL
	Dress.box(S, "WarmGlassS", sMid, 1.24, 0.04, sW, 2.15, 0.03, {
		color = rgb(44, 34, 26),
		reflect = 0.16,
	})
	Dress.box(S, "CurtainTopS", sMid, 2.26, 0.05, sW - 0.08, 0.34, 0.025, curtainCream)
	local sFramePieces: { BasePart } = {
		Dress.box(S, "SfTop", sMid, 2.5, 0.07, sW + 0.14, 0.1, 0.12, timberLook),
		Dress.box(S, "SfMid", sMid, 2.06, 0.07, sW, 0.055, 0.08, timberLook),
	}
	for i = 0, 4 do
		table.insert(
			sFramePieces,
			Dress.box(S, "SfMul", sL + sW * i / 4, 1.3, 0.07, 0.075, 2.42, 0.1, timberLook)
		)
	end
	safeWeld(S, sFramePieces, "TimberWindowFrameS", timberLook, false, true)
	doorDetail(S, 0, {
		walkable = false,
		width = 1.65,
		height = 2.38,
		wOff = 0.09,
		frameCol = timberLook.color,
		leafCol = rgb(46, 36, 28),
		stepH = 0.08,
		noMat = true,
	})
	Dress.box(S, "Ledge2FS", 0.2, 4.34, 0.1, S.width - 0.5, 0.18, 0.2, zincRoof)
	for _, v in { 5.25, 8.4 } do
		Dress.window(S, 0, v, 6.8, 1.55, { frame = frame, glass = glass, cols = 4 })
		weldRail(S, 0, v - 0.82, 7.0, 0.68, rgb(42, 46, 52), 0.15, "BasaltRailS", false)
	end
	-- 동/북 측면 창 + 남동 모서리 우수관 + 옥상
	for _, v in { 5.25, 8.4 } do
		Dress.window(E, 0, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(N, 0, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	downpipe(E, -E.width * 0.5 + 0.22, TOP, rgb(48, 52, 58), { wOff = 0.0 })
	rooftopGear(b, TOP + 1.1, {
		faces = { front = S, right = W, back = N, left = E },
		vents = { { u = -1.8, d = 5.6 }, { u = 2.0, d = 7.4 } },
	})
end

-- 27 푸짐한 술상 (ShopFloor walkable door=0.8 보존!): 음영 중회색 화강석 4층 + 1층 흑갈색 화강석 인방/기둥 +
-- 선명한 백색 '푸짐한 술상 [樂]' 간판(빈 흰판 수정!) + 금색 발코니 동자 + 우측 청색 계단유리 +
-- 초록색 페인트 측마당·연두 철망 울타리 + 후퇴 실외기 알코브.
-- 근거: EwOqjSHBRCrxIRlefoIrvg(355°) · Znq5E3nmmNCqmuFAFNjZXQ(353°) · PAIRS2/27
Gangnam3["강남3길 27"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 0.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 13.6
	local stone: Dress.Look = { color = rgb(134, 132, 136), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(46, 40, 42), family = "granite_panel" }
	local brownStone: Dress.Look = { color = rgb(112, 86, 76), family = "granite_panel" }
	local goldLook: Dress.Look = { color = rgb(196, 166, 76), material = METAL }
	local silverLook: Dress.Look = { color = rgb(186, 190, 194), material = METAL }
	local frame, glass = WHITE, rgb(56, 98, 136)
	local door = b.doorU or 0.8
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, darkGranite)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, darkGranite, {
		{ u0 = -2.45, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 1.55, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkGranite)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 좌측 갈색 석재 주거 현관('마르샤')
	Dress.box(F, "EntryFrame", -h + 0.95, 1.45, 0.15, 1.65, 2.78, 0.1, brownStone)
	doorDetail(F, -h + 0.95, {
		walkable = false,
		width = 1.25,
		height = 2.34,
		wOff = 0.21,
		frameCol = rgb(44, 40, 40),
		leafCol = rgb(46, 52, 58),
		stepH = 0.06,
		noMat = true,
	})
	signBox(F, -h + 0.95, 2.68, 0.22, 0.95, 0.3, rgb(44, 38, 38), rgb(52, 46, 46), {
		{ text = "마르샤", color = rgb(232, 224, 206), sy = 0.72 },
	}, { lit = false, depth = 0.06, trim = 0.02, canvasH = 104 })

	-- 중앙 식당 전면(door=0.8 통과 보존!) + 하부 황·적 실내 배너 힌트
	glazing(F, -2.45, door - 0.95, 0.08, 2.48, 2, rgb(44, 40, 40), rgb(40, 42, 46), false)
	glazing(F, door + 0.95, h - 1.55, 0.08, 2.48, 2, rgb(44, 40, 40), rgb(40, 42, 46), false)
	doorDetail(F, door, {
		walkable = true,
		width = 1.86,
		frameCol = rgb(44, 40, 40),
		matCol = rgb(52, 54, 58),
		stepH = 0.06,
	})
	Dress.box(
		F,
		"ShopBannerL",
		(-2.45 + door - 0.95) * 0.5,
		0.72,
		0.155,
		(door - 0.95) - -2.45 - 0.14,
		0.48,
		0.015,
		{ color = rgb(206, 166, 36) },
		false
	)
	Dress.box(
		F,
		"ShopBannerR",
		(door + 0.95 + h - 1.55) * 0.5,
		0.72,
		0.155,
		(h - 1.55) - (door + 0.95) - 0.14,
		0.48,
		0.015,
		{ color = rgb(186, 42, 44) },
		false
	)

	-- 백색 대형 붓글씨 간판('푸짐한 술상' + 붉은 사각 인장 '樂', 빈 흰판 완전 수정, 마르샤 이격 & 27 기둥 정렬!)
	local sm, sw = 0.25, 6.0
	signBox(F, sm, 3.16, 0.24, sw, 1.04, rgb(56, 52, 52), rgb(238, 234, 226), {
		{ text = "푸짐한 술상", color = INK, x = 0.42, sx = 0.72, sy = 0.74, thick = 0.038 },
	}, { depth = 0.18, trimCol = rgb(72, 66, 66), canvasH = 128 })
	-- signBox 전면 w = 0.24 + 0.09 + 0.09 = 0.42 → 붉은 인장은 w=0.432 에 밀착 배치(매몰 0!)
	local sealU = sm + sw * 0.36
	Dress.box(F, "RedSeal27", sealU, 3.14, 0.432, 0.58, 0.58, 0.02, { color = rgb(184, 38, 44) })
	local sealLbl: { Dress.Label } = { { text = "樂", color = WHITE, sy = 0.78, thick = 0.025 } }
	local sealTxt = Dress.sign(F, sealU, 3.14, 0.448, 0.5, 0.5, nil, sealLbl)
	fitSignCanvas(sealTxt, 0.5, 0.5, sealLbl, 104)

	-- 우측 흑갈색 기둥(27 번호판) + 우측 실외기 알코브(지상 실외기 2단 + 빨간 간이 의자, door=0.8 과 2.5m 이상 이격!)
	flushPlate(F, h - 1.35, 0.14, "27", 1.95)
	acUnit(F, h - 0.65, 0.341, 0.16, { ground = true, scale = 0.9, doubleStack = true })
	Dress.box(F, "RedStool27", h - 1.32, 0.24, 0.52, 0.34, 0.46, 0.34, {
		color = rgb(186, 42, 44),
	}, false)

	-- 초록 페인트 측마당 + 밝은 연두색 철망 경계 울타리(w <= 2.15m 로 Gangnam3Street StreetPot w=2.55m 완전 회피!)
	local greenYard = Dress.box(
		F,
		"GreenSideYard27",
		h - 0.55,
		0.015,
		0.55,
		1.8,
		0.03,
		3.15,
		{ color = rgb(68, 114, 88), material = Enum.Material.Concrete },
		false
	)
	greenYard.CastShadow = false
	local fenceLook: Dress.Look = { color = rgb(78, 174, 86), material = METAL }
	local fencePieces: { BasePart } = {
		Dress.box(F, "FnTop", h + 0.32, 1.1, 0.1, 0.04, 0.045, 4.0, fenceLook),
		Dress.box(F, "FnMid", h + 0.32, 0.58, 0.1, 0.035, 0.035, 4.0, fenceLook),
		Dress.box(F, "FnBot", h + 0.32, 0.08, 0.1, 0.04, 0.04, 4.0, fenceLook),
	}
	for idx = 0, 14 do
		local fw = -1.9 + 4.0 * idx / 14
		local thick = if idx % 3 == 0 then 0.045 else 0.02
		table.insert(
			fencePieces,
			Dress.box(F, "FnBar", h + 0.32, 0.59, fw, thick, 1.06, thick, fenceLook)
		)
	end
	safeWeld(F, fencePieces, "GreenMeshFence27", fenceLook, false, true)

	-- 우측 코너 수직 파란 유리 계단탑(2~4층) + 2~4층 돌출 석재 창후드 + 은색 외곽/금색 동자 발코니 난간!
	Dress.box(F, "StairGlass27", h - 0.36, 8.5, 0.05, 0.64, TOP - 3.6, 0.04, {
		color = rgb(52, 116, 168),
		reflect = 0.24,
	})
	local stMullPieces: { BasePart } = {
		Dress.box(
			F,
			"SmL",
			h - 0.68,
			8.5,
			0.075,
			0.05,
			TOP - 3.6,
			0.05,
			{ color = INK, material = METAL }
		),
		Dress.box(
			F,
			"SmR",
			h - 0.04,
			8.5,
			0.075,
			0.05,
			TOP - 3.6,
			0.05,
			{ color = INK, material = METAL }
		),
	}
	for row = 0, 5 do
		table.insert(
			stMullPieces,
			Dress.box(F, "SmH", h - 0.36, 4.1 + row * 1.65, 0.075, 0.68, 0.05, 0.05, {
				color = INK,
				material = METAL,
			})
		)
	end
	safeWeld(F, stMullPieces, "StairMullions27", { color = INK, material = METAL }, false, false)

	for _, v in { 5.25, 8.45, 11.65 } do
		surroundWinB2(F, -1.85, v, 2.85, 1.48, frame, glass, rgb(52, 48, 50), 2, {
			hoodOnly = true,
			stain = true,
		})
		-- 은색 외곽 레일 + 금색 장식 내부 동자(PAIRS2/27 실측!)
		local railW = 3.0
		local railPieces: { BasePart } = {
			Dress.box(F, "SrTop", -1.85, v - 0.06, 0.16, railW, 0.045, 0.045, silverLook),
			Dress.box(F, "SrBot", -1.85, v - 0.74, 0.16, railW, 0.045, 0.045, silverLook),
			Dress.box(
				F,
				"SrPL",
				-1.85 - railW * 0.5,
				v - 0.4,
				0.16,
				0.045,
				0.72,
				0.045,
				silverLook
			),
			Dress.box(
				F,
				"SrPR",
				-1.85 + railW * 0.5,
				v - 0.4,
				0.16,
				0.045,
				0.72,
				0.045,
				silverLook
			),
		}
		safeWeld(F, railPieces, "BalconySilverOuter", silverLook, false, true)
		local goldPieces: { BasePart } = {}
		for gIdx = 1, 11 do
			local gu = -1.85 - railW * 0.46 + railW * 0.92 * (gIdx - 1) / 10
			table.insert(
				goldPieces,
				Dress.box(F, "GbBar", gu, v - 0.4, 0.16, 0.028, 0.64, 0.028, goldLook)
			)
			table.insert(
				goldPieces,
				Dress.box(F, "GbRing", gu, v - 0.4, 0.16, 0.12, 0.12, 0.025, goldLook)
			)
		end
		safeWeld(F, goldPieces, "BalconyGoldBalusters", goldLook, false, false)

		surroundWinB2(F, 1.85, v, 2.05, 1.48, frame, glass, rgb(52, 48, 50), 2, {
			hoodOnly = true,
			stain = true,
		})
		Dress.window(b.left, 0, v, 2.2, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	splitDownpipeB2(b.left, b.D * 0.5 - 0.25, TOP - 0.1, 3.46, 0.1)
	wallUtils(F, { wOff = 0.0, vents = { { u = 0.1, v = 4.2, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.42, stone, rgb(64, 66, 70))
	rooftopGear(b, TOP, {
		penthouse = { u = -1.8, d = 7.2, su = 2.8, sd = 3.2, h = 2.45, look = stone },
		waterTank = { u = 2.0, d = 7.6, radius = 0.66, h = 1.45 },
		guardrail = { height = 0.88 },
		vents = { { u = 0, d = 5.2 } },
	})
end

-- 28 바른 밀면&돈까스 (ShopFloor walkable door=2.4 보존!): 음영 회갈 화강석 4층 + 전폭 흑갈색 대리석 인방('성목') +
-- 머스타드 '바른 밀면&돈까스' 간판(&amp; 리터럴 완전 수정!) + 브론즈 창틀 + 좌측 후퇴 현관·실외기·계단유리 +
-- 좌측 낮은 콘크리트 경계 담장(Gangnam3Street Shop28Forecourt 중복 금지!).
-- 근거: EwOqjSHBRCrxIRlefoIrvg(175°) · PAIRS2/28
Gangnam3["강남3길 28"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.4 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 13.6
	local stone: Dress.Look = { color = rgb(136, 130, 134), family = "granite_panel" }
	local darkMarble: Dress.Look = { color = rgb(44, 36, 38), family = "granite_panel" }
	local bronzeFrame = rgb(156, 122, 66)
	local mustard = rgb(218, 184, 46)
	local frame, glass = rgb(52, 48, 48), rgb(56, 76, 88)
	local door = b.doorU or 2.4
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, darkMarble)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, darkMarble, {
		{ u0 = -1.65, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 1.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkMarble)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 전폭 흑갈색 대리석 돌출 인방 + 좌측 건물명 석판('성 목')
	Dress.box(F, "MarbleLintel28", 0, 2.95, 0.18, b.W + 0.08, 0.86, 0.18, darkMarble)
	signBox(F, -3.15, 3.72, 0.05, 0.76, 0.34, rgb(38, 32, 34), rgb(46, 40, 42), {
		{ text = "성 목", color = rgb(218, 214, 210), sy = 0.72 },
	}, { lit = false, depth = 0.08, trim = 0.025, canvasH = 104 })

	-- 좌측 주거 현관 알코브 + 28 번호판 + 현관 위 벽부 실외기(PAIRS2/28 좌측 실측)
	doorDetail(F, -3.6, {
		walkable = false,
		width = 1.45,
		height = 2.34,
		wOff = 0.15,
		frameCol = rgb(42, 36, 36),
		leafCol = rgb(48, 52, 58),
		stepH = 0.06,
		noMat = true,
	})
	flushPlate(F, -h + 0.28, 0.14, "28", 1.98)
	acUnit(F, -h + 0.92, 2.92, 0.27, { scale = 0.84, hoseSide = -1 })

	-- 브론즈 창틀 메인 점포(door=2.4 통과 보존!) + 우측 세로 노란 메뉴판 + 최우측 주방 흰 창
	glazing(F, -1.65, door - 0.95, 0.08, 2.48, 2, bronzeFrame, rgb(52, 48, 42), false)
	glazing(F, door + 0.95, h - 1.35, 0.08, 2.48, 1, bronzeFrame, rgb(52, 48, 42), false)
	doorDetail(F, door, {
		walkable = true,
		width = 1.86,
		frameCol = bronzeFrame,
		matCol = rgb(48, 48, 52),
		stepH = 0.06,
	})
	Dress.window(F, h - 0.72, 1.65, 0.92, 1.05, {
		frame = WHITE,
		glass = rgb(58, 66, 72),
		cols = 2,
		w = 0.14,
	})
	-- 우측 세로 노란 메뉴 입간판(u=3.84, CanCollide=false, door=2.4 & 주방창 완전 회피)
	local standMenu = Dress.sign(F, 3.84, 0.92, 0.28, 0.44, 1.42, mustard, {
		{
			text = "물밀면\n비빔밀면\n수제돈까스",
			color = rgb(48, 38, 32),
			sy = 0.76,
			thick = 0.02,
		},
	}, { lit = false })
	standMenu.Size = Vector3.new(0.44, 1.42, 0.06) * SPM
	standMenu.CFrame = F.cf * CFrame.new(Vector3.new(3.84, 0.92, 0.28) * SPM)
	fitSignCanvas(standMenu, 0.44, 1.42, {
		{
			text = "물밀면\n비빔밀면\n수제돈까스",
			color = rgb(48, 38, 32),
			sy = 0.76,
		},
	}, 140)

	-- 머스타드 '바른 밀면&돈까스' 간판(RichText=false 로 '&amp;' 리터럴 완전 제거! 중앙 붉은 그릇 아이콘 포함)
	local barunPart = signBox(F, 2.05, 2.96, 0.28, 5.95, 0.66, rgb(44, 36, 38), mustard, {
		{ text = "바른    밀면&돈까스", color = rgb(48, 38, 32), sy = 0.74, thick = 0.032 },
	}, { depth = 0.14, trim = 0.035, canvasH = 120 })
	for _, desc in barunPart:GetDescendants() do
		if desc:IsA("TextLabel") then
			desc.RichText = false
		end
	end
	-- signBox 전면 w = 0.28 + 0.07 + 0.09 = 0.44 → 중앙 그릇 마크 w=0.452 밀착
	local bowlU = 1.02
	local bowl = Dress.box(
		F,
		"BarunBowl",
		bowlU,
		2.94,
		0.452,
		0.022,
		0.34,
		0.34,
		{ color = rgb(186, 42, 40) }
	)
	bowl.Shape = Enum.PartType.Cylinder
	bowl.CFrame = F.cf
		* CFrame.new(Vector3.new(bowlU, 2.94, 0.452) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	-- 좌측 다단 청색 계단유리 + 2~4층 두꺼운 흑갈색 돌출 창테 창문
	Dress.box(F, "StairGlass28", -h + 0.85, 8.5, 0.05, 1.35, TOP - 3.6, 0.04, {
		color = rgb(62, 118, 162),
		reflect = 0.24,
	})
	local stMull28: { BasePart } = {
		Dress.box(
			F,
			"Sm28L",
			-h + 0.18,
			8.5,
			0.075,
			0.05,
			TOP - 3.6,
			0.05,
			{ color = INK, material = METAL }
		),
		Dress.box(
			F,
			"Sm28R",
			-h + 1.52,
			8.5,
			0.075,
			0.05,
			TOP - 3.6,
			0.05,
			{ color = INK, material = METAL }
		),
	}
	for row = 0, 5 do
		table.insert(
			stMull28,
			Dress.box(F, "Sm28H", -h + 0.85, 4.1 + row * 1.65, 0.075, 1.38, 0.05, 0.05, {
				color = INK,
				material = METAL,
			})
		)
	end
	safeWeld(F, stMull28, "StairMullions28", { color = INK, material = METAL }, false, false)
	for _, v in { 5.25, 8.45, 11.65 } do
		surroundWinB2(F, 0.15, v, 2.75, 1.48, frame, glass, rgb(54, 46, 48), 2, { stain = true })
		surroundWinB2(F, 3.75, v, 2.15, 1.48, frame, glass, rgb(54, 46, 48), 2, { stain = true })
		Dress.window(b.right, 0, v, 2.2, 1.35, { frame = frame, glass = glass, cols = 2 })
	end

	-- 좌측 경계 낮은 콘크리트 담장(Gangnam3Street Shop28Forecourt 위 y=0.174..1.05, 바닥 중복 금지!)
	Dress.box(
		F,
		"LowYardWall28",
		-h - 0.12,
		0.6,
		2.1,
		0.2,
		0.92,
		4.2,
		{ color = rgb(156, 152, 146), material = Enum.Material.Concrete },
		true
	)

	splitDownpipeB2(b.right, -b.D * 0.5 + 0.25, TOP - 0.1, 3.46, 0.1)
	wallUtils(F, { wOff = 0.0, vents = { { u = -1.65, v = 4.2, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.42, stone, rgb(64, 66, 70))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.2, d = 7.4, su = 2.8, sd = 3.2, h = 2.45, look = stone },
		waterTank = { u = 2.2, d = 7.8, radius = 0.66, h = 1.45 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.2, d = 5.4 } },
	})
end

-- 29 시골밥상: 음영 중회색 화강석 2층 + 돌출 크림 간판(좌 솥밥 그림·중 '시 골 밥 상'·우 수묵 소나무) +
-- 정확히 2개의 가는 강관 기둥 + 하부 분홍 꽃 시트지 & 메뉴 포스터 + 빨간 카펫 계단·초록 인조잔디·의자 3개·주차금지 콘 2기.
-- 근거: BfEQFJnEpqpT0KVpzse38w(354°) · PAIRS2/29 (Gangnam3Street 전신주 w≈1.4m 회피: w<=1.15m!)
Gangnam3["강남3길 29"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local stone: Dress.Look = { color = rgb(148, 150, 152), family = "granite_panel" }
	local steelLook: Dress.Look = { color = rgb(148, 154, 158), material = METAL }
	local bronzeFrame = rgb(48, 44, 42)
	local creamBoard = rgb(228, 224, 214)

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	glazing(F, -h + 0.58, h - 0.58, 0.14, 2.58, 4, bronzeFrame, rgb(42, 46, 50), true)
	doorDetail(F, 0, {
		walkable = false,
		width = 2.35,
		height = 2.36,
		wOff = 0.16,
		frameCol = bronzeFrame,
		leafCol = rgb(36, 40, 44),
		stepH = 0,
		noMat = true,
	})
	-- 출입문 내부 '영업중' 발광 배지
	windowSticker(F, -0.58, 1.65, 0.22, 0.72, 0.34, rgb(24, 28, 42), {
		{ text = "영업중", color = rgb(246, 78, 72), sy = 0.74, thick = 0.02 },
	}, { lit = true, solidGlass = true })

	-- 좌·우 유리 하단 분홍 꽃 시트지(v=0.18..1.18) + 상단 붉은 띠 + 중단 4칸 음식 메뉴 포스터(전화번호 제외!)
	for _, bay in { { u0 = -h + 0.65, u1 = -1.32 }, { u0 = 1.32, u1 = h - 0.65 } } do
		local span = bay.u1 - bay.u0 - 0.1
		local mid = (bay.u0 + bay.u1) * 0.5
		Dress.box(
			F,
			"PinkFlowerFilm",
			mid,
			0.68,
			0.21,
			span,
			0.98,
			0.014,
			{ color = rgb(214, 168, 184) }
		)
		-- 꽃잎 포인트 블록(용접)
		local flLook: Dress.Look = { color = rgb(174, 112, 134) }
		local flPieces: { BasePart } = {}
		for idx = 0, 5 do
			local fu = mid - span * 0.38 + span * 0.76 * idx / 5
			local fv = 0.44 + (idx % 2) * 0.38
			table.insert(flPieces, Dress.box(F, "FlP", fu, fv, 0.222, 0.22, 0.22, 0.012, flLook))
		end
		safeWeld(F, flPieces, "PinkFloralMotif", flLook, false, false)
		Dress.box(
			F,
			"PinkTopRibbon",
			mid,
			1.22,
			0.218,
			span,
			0.12,
			0.015,
			{ color = rgb(146, 36, 48) }
		)
		windowSticker(F, mid, 1.22, 0.23, span * 0.9, 0.12, nil, {
			{ text = "산채비빔밥 · 시골정식 · 청국장", color = WHITE, sy = 0.8 },
		}, { lit = false, solidGlass = true })
		-- 중단 메뉴 포스터(아침식사 예약가능 + 4색 요리 썸네일)
		menuBoard(F, mid, 1.62, 0.22, span * 0.88, 0.56, rgb(74, 72, 70), rgb(232, 228, 222), {
			{
				text = "아침식사 예약가능!",
				color = rgb(156, 34, 42),
				y = 0.22,
				sy = 0.34,
				thick = 0.02,
			},
		}, { lit = false, solidGlass = true })
		local dishCols =
			{ rgb(176, 82, 54), rgb(148, 166, 78), rgb(198, 148, 72), rgb(122, 66, 52) }
		for dIdx, dCol in dishCols do
			local du = mid - span * 0.3 + span * 0.6 * (dIdx - 1) / 3
			Dress.box(F, "MenuThumb29", du, 1.5, 0.252, span * 0.17, 0.24, 0.012, { color = dCol })
		end
	end

	-- 돌출 캐노피 간판(좌 솥밥 그림 + 중 '시 골 밥 상' 붓글씨 + 우 수묵 수풀, 전화번호 제외) + 정확히 2개 가는 강관 기둥(w=0.65)!
	Dress.box(F, "SignCanopy29", 0, 3.45, 0.38, b.W + 0.1, 1.18, 0.76, { color = creamBoard })
	Dress.box(
		F,
		"CanopyRimT",
		0,
		4.04,
		0.76,
		b.W + 0.12,
		0.04,
		0.05,
		{ color = rgb(62, 60, 58), material = METAL }
	)
	Dress.box(
		F,
		"CanopyRimB",
		0,
		2.86,
		0.76,
		b.W + 0.12,
		0.04,
		0.05,
		{ color = rgb(62, 60, 58), material = METAL }
	)
	local sigLbl: { Dress.Label } = {
		{
			text = "시 골 밥 상",
			color = rgb(36, 34, 32),
			x = 0.48,
			sx = 0.62,
			sy = 0.74,
			thick = 0.04,
		},
	}
	local sigPart = Dress.sign(F, 0, 3.45, 0.78, b.W, 1.1, creamBoard, sigLbl)
	fitSignCanvas(sigPart, b.W, 1.1, sigLbl, 128)
	-- sigPart 전면 w = 0.78 + 0.05 = 0.83 → 좌 솥밥 원형 그림 & 우 수묵 덤불 w = 0.842 밀착!
	local potU = -h + 0.92
	local potOuter = Dress.box(
		F,
		"StonePotOuter",
		potU,
		3.45,
		0.842,
		0.022,
		0.96,
		0.96,
		{ color = rgb(44, 46, 50) }
	)
	potOuter.Shape = Enum.PartType.Cylinder
	potOuter.CFrame = F.cf
		* CFrame.new(Vector3.new(potU, 3.45, 0.842) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local potRice = Dress.box(
		F,
		"StonePotRice",
		potU,
		3.42,
		0.854,
		0.016,
		0.68,
		0.68,
		{ color = rgb(212, 208, 198) }
	)
	potRice.Shape = Enum.PartType.Cylinder
	potRice.CFrame = F.cf
		* CFrame.new(Vector3.new(potU, 3.42, 0.854) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local bushLook: Dress.Look = { color = rgb(64, 66, 68) }
	local bushPieces: { BasePart } = {
		Dress.box(F, "InkB1", h - 0.85, 3.56, 0.842, 1.35, 0.28, 0.018, bushLook),
		Dress.box(F, "InkB2", h - 0.65, 3.28, 0.842, 1.05, 0.24, 0.018, bushLook),
		Dress.box(F, "InkB3", h - 1.15, 3.74, 0.842, 0.75, 0.22, 0.018, bushLook),
		Dress.box(F, "InkB4", h - 0.45, 3.8, 0.842, 0.68, 0.34, 0.018, bushLook),
	}
	safeWeld(F, bushPieces, "SignInkBush", bushLook, false, false)
	-- 정확히 2개의 가는 스틸 기둥(u=-2.15, +2.05, w=0.65, Gangnam3Street 전신주 w≈1.4m 완전 이격!)
	for _, pu in { -2.15, 2.05 } do
		local col =
			Dress.box(F, "ThinSteelColumn", pu, 1.43, 0.65, 2.86, 0.085, 0.085, steelLook, true)
		col.Shape = Enum.PartType.Cylinder
		col.CFrame = F.cf
			* CFrame.new(Vector3.new(pu, 1.43, 0.65) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end

	-- 3단 콘크리트 계단 + 붉은 카펫 러너 + 우측 초록 인조잔디·의자 3개 + 빨간 주차금지 콘 2기(전부 w<=1.15m!)
	local carpetLook: Dress.Look = { color = rgb(138, 38, 46), material = Enum.Material.Fabric }
	for sIdx = 1, 3 do
		local sv = sIdx * 0.08
		local sw = 1.05 - (sIdx - 1) * 0.32
		Dress.box(F, "EntryStep29", 0, sv - 0.04, sw * 0.5, 3.15, 0.08, sw, {
			color = rgb(146, 144, 140),
			material = Enum.Material.Concrete,
		}, false)
		Dress.box(F, "RedCarpet29", 0, sv + 0.008, sw - 0.14, 1.85, 0.016, 0.24, carpetLook, false)
	end
	local turf = Dress.box(
		F,
		"GreenTurf29",
		(1.7 + h - 0.25) * 0.5,
		0.014,
		0.58,
		(h - 0.25) - 1.7,
		0.025,
		1.06,
		{ color = rgb(46, 128, 54), material = Enum.Material.Grass },
		false
	)
	turf.CastShadow = false
	-- 우측 의자 3개(용접)
	local chLook: Dress.Look = { color = rgb(46, 40, 38), material = Enum.Material.SmoothPlastic }
	local chPieces: { BasePart } = {}
	for _, cu in { 2.35, 3.15, 3.95 } do
		table.insert(chPieces, Dress.box(F, "ChSeat", cu, 0.44, 0.46, 0.42, 0.045, 0.4, chLook))
		table.insert(chPieces, Dress.box(F, "ChBack", cu, 0.68, 0.28, 0.42, 0.42, 0.045, chLook))
		table.insert(
			chPieces,
			Dress.box(F, "ChLegL", cu - 0.17, 0.22, 0.46, 0.04, 0.44, 0.36, chLook)
		)
		table.insert(
			chPieces,
			Dress.box(F, "ChLegR", cu + 0.17, 0.22, 0.46, 0.04, 0.44, 0.36, chLook)
		)
	end
	safeWeld(F, chPieces, "PatioChairs29", chLook, false, true)
	-- 빨간 주차금지 라바콘 2기(u=-2.85, +1.82, w=1.12, 계단·전신주 회피, CanCollide=false) + 좌측 소형 LeafyGrass 관목
	for _, ku in { -2.85, 1.82 } do
		local cBase = Dress.box(
			F,
			"NoParkBase",
			ku,
			0.28,
			1.12,
			0.56,
			0.32,
			0.32,
			{ color = rgb(208, 76, 78) },
			false
		)
		cBase.Shape = Enum.PartType.Cylinder
		cBase.CFrame = F.cf
			* CFrame.new(Vector3.new(ku, 0.28, 1.12) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		local cDisc = Dress.box(
			F,
			"NoParkDisc",
			ku,
			0.72,
			1.12,
			0.04,
			0.32,
			0.32,
			{ color = rgb(208, 76, 78) },
			false
		)
		cDisc.Shape = Enum.PartType.Cylinder
		cDisc.CFrame = F.cf
			* CFrame.new(Vector3.new(ku, 0.72, 1.12) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		local cTxt = Dress.sign(F, ku, 0.72, 1.148, 0.26, 0.22, nil, {
			{ text = "주차\n금지", color = rgb(246, 224, 72), sy = 0.76 },
		}, { lit = false })
		fitSignCanvas(
			cTxt,
			0.26,
			0.22,
			{ { text = "주차\n금지", color = rgb(246, 224, 72), sy = 0.76 } },
			104
		)
	end
	Dress.box(F, "LeftShrub29", -3.95, 0.34, 0.62, 0.65, 0.62, 0.58, {
		color = rgb(58, 98, 46),
		material = Enum.Material.LeafyGrass,
	}, false)

	-- 2층 5분할 실버 프레임 통창 + 측면 + 옥상
	Dress.window(F, 0, 5.45, b.W - 0.9, 1.85, {
		frame = rgb(136, 142, 146),
		glass = rgb(68, 108, 126),
		cols = 5,
	})
	sillStain(F, 0, 4.5, b.W - 0.9)
	downpipe(b.right, -b.D * 0.5 + 0.25, TOP - 0.1, rgb(134, 138, 144), { wOff = 0.0 })
	Dress.parapet(b, TOP, 0.4, stone, rgb(74, 76, 80))
	rooftopGear(b, TOP, {
		vents = { { u = -2.0, d = 7.4 }, { u = 2.0, d = 11.2 } },
		roofAC = { { u = 1.8, d = 8.4, count = 2 } },
	})
	flushPlate(F, -h + 0.28, 0.0, "29", 1.98)
end

-- 30 안동 안심한우 (ShopFloor walkable door=2.4 보존!): 음영 회색 화강석 3층 + 흑갈색 1층 기둥/우측 '나이스' 현관 +
-- 은색 테두리 흑색 간판(금색 '名品' 원형 링 + '안동 안심 [한우]' 흰 구름 패치, URL/전화 제외!) +
-- 우측 코인 블록 청색 계단탑 + 백색 창틀·청색 유리(돌출 석재 창테) + 좌측 백색 하우징 세로 간판.
-- 근거: BfEQFJnEpqpT0KVpzse38w(174°) · PAIRS2/30 (Gangnam3Street Shop30Forecourt 중복 금지!)
Gangnam3["강남3길 30"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.4 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(138, 134, 140), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(48, 40, 42), family = "granite_panel" }
	local quoinLook: Dress.Look = { color = rgb(104, 100, 106), family = "granite_panel" }
	local frame, glass = WHITE, rgb(70, 120, 156)
	local door = b.doorU or 2.4
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, darkGranite)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, darkGranite, {
		{ u0 = -h + 0.4, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 2.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkGranite)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, -h + 0.4, door - 0.95, 0.08, 2.48, 3, rgb(42, 38, 38), rgb(38, 48, 46), false)
	glazing(F, door + 0.95, h - 2.35, 0.08, 2.48, 1, rgb(42, 38, 38), rgb(38, 48, 46), false)
	doorDetail(F, door, {
		walkable = true,
		width = 1.86,
		frameCol = rgb(42, 38, 38),
		matCol = rgb(52, 54, 58),
		stepH = 0.06,
	})
	-- 좌측 유리 소형 금색 원형 '명품' 스티커
	local mDisc = Dress.box(
		F,
		"MyungSticker",
		0.72,
		1.45,
		0.165,
		0.015,
		0.38,
		0.38,
		{ color = rgb(188, 154, 72) }
	)
	mDisc.Shape = Enum.PartType.Cylinder
	mDisc.CFrame = F.cf
		* CFrame.new(Vector3.new(0.72, 1.45, 0.165) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	-- 우측 '나 이 스' 주거 로비 현관 + 30 번호판
	doorDetail(F, h - 1.1, {
		walkable = false,
		width = 1.55,
		height = 2.34,
		wOff = 0.15,
		frameCol = rgb(44, 38, 38),
		leafCol = rgb(48, 60, 68),
		stepH = 0.06,
		noMat = true,
	})
	signBox(F, h - 1.1, 2.68, 0.18, 1.55, 0.34, rgb(42, 36, 38), rgb(48, 42, 44), {
		{ text = "나 이 스", color = rgb(214, 212, 210), sy = 0.7 },
	}, { lit = false, depth = 0.08, trim = 0.025, canvasH = 104 })
	flushPlate(F, h - 2.18, 0.14, "30", 1.98)

	-- 은색 상·하 테두리 흑색 간판(금색 원형 링 '名品' + 백색 '안동 안심' + 백색 구름 '한우', URL/전화 제외!)
	local sm, sw = -1.0, b.W - 2.35
	signBox(F, sm, 3.16, 0.24, sw, 1.04, rgb(218, 222, 226), rgb(28, 30, 34), {
		{
			text = "축산물 도·소매센터",
			color = rgb(212, 214, 218),
			x = 0.12,
			sx = 0.2,
			sy = 0.28,
		},
		{ text = "안동 안심", color = WHITE, x = 0.49, sx = 0.32, sy = 0.72, thick = 0.036 },
	}, { depth = 0.18, trim = 0.055, trimCol = rgb(218, 222, 226), canvasH = 128 })
	-- signBox 전면 w = 0.24 + 0.09 + 0.09 = 0.42 → 금색 원형 링('名品') & 백색 구름('한우') w = 0.432 밀착!
	local ringU = sm - sw * 0.21
	local gOuter = Dress.box(
		F,
		"GoldRingOut",
		ringU,
		3.16,
		0.432,
		0.024,
		0.74,
		0.74,
		{ color = rgb(198, 174, 118) }
	)
	gOuter.Shape = Enum.PartType.Cylinder
	gOuter.CFrame = F.cf
		* CFrame.new(Vector3.new(ringU, 3.16, 0.432) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local gInner = Dress.box(
		F,
		"GoldRingIn",
		ringU,
		3.16,
		0.445,
		0.016,
		0.56,
		0.56,
		{ color = rgb(34, 34, 38) }
	)
	gInner.Shape = Enum.PartType.Cylinder
	gInner.CFrame = F.cf
		* CFrame.new(Vector3.new(ringU, 3.16, 0.445) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local ringTxt = Dress.sign(F, ringU, 3.16, 0.456, 0.46, 0.46, nil, {
		{ text = "名品", color = rgb(232, 210, 152), sy = 0.68, thick = 0.02 },
	})
	fitSignCanvas(
		ringTxt,
		0.46,
		0.46,
		{ { text = "名品", color = rgb(232, 210, 152), sy = 0.68 } },
		104
	)

	local cloudU = sm + sw * 0.22
	local cPatch = Dress.box(
		F,
		"HanwooCloud",
		cloudU,
		3.16,
		0.432,
		0.022,
		0.8,
		0.8,
		{ color = rgb(236, 234, 228) }
	)
	cPatch.Shape = Enum.PartType.Cylinder
	cPatch.CFrame = F.cf
		* CFrame.new(Vector3.new(cloudU, 3.16, 0.432) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local cTxt = Dress.sign(F, cloudU, 3.16, 0.448, 0.72, 0.64, nil, {
		{ text = "한우", color = INK, sy = 0.76, thick = 0.032 },
	})
	fitSignCanvas(cTxt, 0.72, 0.64, { { text = "한우", color = INK, sy = 0.76 } }, 104)
	-- 우단 기하학 소 실루엣(비상표)
	Dress.box(
		F,
		"SteerSil",
		sm + sw * 0.42,
		3.12,
		0.432,
		0.72,
		0.44,
		0.018,
		{ color = rgb(214, 214, 212) }
	)

	-- 좌측 백색 금속 하우징 세로 돌출 간판('안동 안심한우')
	rectBlade(F, -h + 0.18, 6.2, 0.66, 2.75, rgb(32, 34, 38), {
		{ text = "안\n동\n안\n심\n한\n우", color = WHITE, sy = 0.86, thick = 0.028 },
	}, { frameCol = WHITE, lit = true, canvasH = 260 })

	-- 우측 파란 계단유리 + 교차 석재 코인 블록 + 2~3층 백색 창틀·청색 유리(흑갈 돌출 창테) + 2층 창문형 에어컨
	Dress.box(F, "StairGlass30", h - 1.05, 6.95, 0.05, 1.55, 6.8, 0.04, {
		color = rgb(66, 124, 168),
		reflect = 0.24,
	})
	local stMull30: { BasePart } = {
		Dress.box(
			F,
			"Sm30L",
			h - 1.82,
			6.95,
			0.075,
			0.05,
			6.8,
			0.05,
			{ color = INK, material = METAL }
		),
		Dress.box(
			F,
			"Sm30R",
			h - 0.28,
			6.95,
			0.075,
			0.05,
			6.8,
			0.05,
			{ color = INK, material = METAL }
		),
		Dress.box(
			F,
			"Sm30M",
			h - 1.05,
			6.95,
			0.075,
			0.045,
			6.8,
			0.05,
			{ color = INK, material = METAL }
		),
	}
	for row = 0, 4 do
		table.insert(
			stMull30,
			Dress.box(F, "Sm30H", h - 1.05, 4.1 + row * 1.45, 0.075, 1.58, 0.05, 0.05, {
				color = INK,
				material = METAL,
			})
		)
	end
	safeWeld(F, stMull30, "StairMullions30", { color = INK, material = METAL }, false, false)
	local quoinPieces: { BasePart } = {}
	for qIdx = 0, 6 do
		local qv = 3.9 + qIdx * 0.94
		local qLen = if qIdx % 2 == 0 then 0.34 else 0.22
		table.insert(
			quoinPieces,
			Dress.box(F, "QnL", h - 1.98, qv, 0.05, qLen, 0.44, 0.08, quoinLook)
		)
		table.insert(
			quoinPieces,
			Dress.box(F, "QnR", h - 0.14, qv, 0.05, qLen, 0.44, 0.08, quoinLook)
		)
	end
	safeWeld(F, quoinPieces, "StairQuoins30", quoinLook, false, false)

	for _, v in { 5.25, 8.4 } do
		for _, wu in { -3.65, -0.75, 2.05 } do
			surroundWinB2(F, wu, v, 2.15, 1.48, frame, glass, rgb(54, 46, 48), 2, { stain = true })
		end
		Dress.window(b.left, 0, v, 2.2, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	-- 우측 2층 창 좌하단 소형 창문형 에어컨 박스
	Dress.box(
		F,
		"WindowAC30",
		1.35,
		4.82,
		0.14,
		0.44,
		0.36,
		0.22,
		{ color = rgb(230, 232, 234), material = METAL }
	)

	-- Gangnam3Street Shop30Forecourt(top=0.174m) 위 얇은 흰 주차선 2줄(바닥 중복 금지, door=2.4 회피!)
	for _, lu in { -3.8, -0.9 } do
		local bayLine = Dress.box(
			F,
			"BayLine30",
			lu,
			0.184,
			2.35,
			0.1,
			0.008,
			3.8,
			{ color = rgb(224, 222, 216) },
			false
		)
		bayLine.CastShadow = false
	end

	acUnit(b.right, -b.D * 0.5 + 0.85, 2.95, 0.1, { scale = 0.88 })
	splitDownpipeB2(b.left, b.D * 0.5 - 0.25, TOP - 0.1, 3.46, 0.1)
	wallUtils(F, { wOff = 0.0, vents = { { u = -2.2, v = 4.2, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.42, stone, rgb(64, 66, 70))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.2, d = 7.4, su = 3.0, sd = 3.2, h = 2.45, look = stone },
		waterTank = { u = 2.2, d = 7.8, radius = 0.66, h = 1.45 },
		guardrail = { height = 0.88 },
		vents = { { u = 0, d = 5.4 } },
	})
end

-- 32 어탕칼국수 / 모던: 모서리 음영 중회색 화강석 3층(코너 플루티드 필라스터) +
-- 북측(강남3길): 1m급 초대형 붓글씨 '어탕칼국수'(좌 '眞'·우 '麵' 적색 인장 + 상단 투광등 7기) +
-- 5분할 유리 연속 빨간 띠·목재 데크·분홍 의자 4개·그레이 주차선·카스토퍼 4조·우측 낮은 콘크리트 담장
-- (Gangnam3Street Shop32BrickApron + 라바콘 3기 중복 금지!) + 동측 '모던' 빌라.
-- 근거: EIkIT1EN6flSbCy0KvYaew(173°) · _glccA2l0fI11PvJmj1R0w(263°) · PAIRS2/32
Gangnam3["강남3길 32"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local N = faceToward(b, Vector3.new(0, 0, -1)) -- 북(강남3길, 폭 10.0m, PAIRS2 정면)
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- 동(교차 골목, 폭 13.8m, '모던' 빌라)
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local nh, TOP = N.width / 2, 10.6
	local stone: Dress.Look = { color = rgb(142, 140, 146), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(46, 38, 40), family = "granite_panel" }
	local pilasterLook: Dress.Look = { color = rgb(68, 68, 72), family = "granite_panel" }
	local crimson = rgb(186, 36, 42)
	local frame, glass = WHITE, rgb(64, 108, 148)

	Dress.mass(N, "Body", -nh, nh, 0, TOP, 0, E.width, stone)
	-- 북측 상부 양 모서리 세로 홈 어두운 필라스터(PAIRS2/32 실측!)
	for _, side in { -1, 1 } do
		local pu = side * (nh - 0.26)
		Dress.box(
			N,
			"FlutedPilaster",
			pu,
			(3.6 + TOP) * 0.5,
			0.04,
			0.52,
			TOP - 3.6,
			0.1,
			pilasterLook
		)
		local flPieces: { BasePart } = {}
		for _, off in { -0.14, 0, 0.14 } do
			table.insert(
				flPieces,
				Dress.box(
					N,
					"PFlute32",
					pu + off,
					(3.6 + TOP) * 0.5,
					0.095,
					0.04,
					TOP - 3.65,
					0.025,
					{
						color = rgb(36, 36, 40),
					}
				)
			)
		end
		safeWeld(N, flPieces, "PilasterFlutes32", { color = rgb(36, 36, 40) }, false, false)
	end

	-- 1층 흑갈색 화강석 기둥 4본 + 5분할 유리 전면 + 연속 빨간 시트 띠 + 흰 문구 + 중앙 양개문
	glazing(N, -nh + 0.5, nh - 0.5, 0.12, 2.52, 5, INK, rgb(34, 36, 40), true)
	for _, pu in { -nh + 0.28, -1.55, 1.55, nh - 0.28 } do
		Dress.box(N, "Pier1F32", pu, 1.3, 0.09, 0.44, 2.6, 0.18, darkGranite)
		for _, bv in { 0.85, 1.7 } do
			Dress.box(
				N,
				"PierRib32",
				pu,
				bv,
				0.185,
				0.45,
				0.035,
				0.02,
				{ color = rgb(146, 148, 152), material = METAL }
			)
		end
	end
	doorDetail(N, 0, {
		walkable = false,
		width = 2.45,
		height = 2.38,
		wOff = 0.16,
		frameCol = INK,
		leafCol = rgb(38, 42, 46),
		stepH = 0,
		noMat = true,
	})
	-- 유리 3구간 빨간 띠 시트지(v=0.92..1.10, 흑갈 기둥 -1.55/+1.55 사이 깔끔 분리!) + 흰 문구
	for _, seg in { { -4.42, -1.8 }, { -1.3, 1.3 }, { 1.8, 4.42 } } do
		Dress.box(
			N,
			"RedGlassStrip32",
			(seg[1] + seg[2]) * 0.5,
			1.01,
			0.22,
			seg[2] - seg[1],
			0.18,
			0.014,
			{ color = crimson }
		)
	end
	windowSticker(N, -3.1, 1.01, 0.232, 2.5, 0.18, nil, {
		{ text = "어탕칼국수", color = WHITE, sy = 0.78, thick = 0.02 },
	}, { lit = false, solidGlass = true })
	windowSticker(N, 0, 1.01, 0.232, 2.35, 0.18, nil, {
		{ text = "어탕은 사계절 건강보양식", color = WHITE, sy = 0.72, thick = 0.018 },
	}, { lit = false, solidGlass = true })
	windowSticker(N, 3.1, 1.01, 0.232, 2.5, 0.18, nil, {
		{ text = "어탕칼국수", color = WHITE, sy = 0.78, thick = 0.02 },
	}, { lit = false, solidGlass = true })
	windowSticker(N, -3.1, 1.72, 0.225, 2.6, 0.44, nil, {
		{ text = '"딱" 하나 잘하는 집', color = WHITE, sy = 0.64 },
	}, { lit = false, solidGlass = true })

	-- 1m급 초대형 붓글씨 백색 간판('어탕칼국수' + 좌 '眞' · 우 '麵' 적색 인장, 전화번호 858.0921 제외!) + 상단 투광등 7기!
	local signW32 = N.width + 0.08
	signBox(N, 0, 3.22, 0.24, signW32, 1.24, rgb(54, 56, 62), WHITE, {
		{ text = "어탕칼국수", color = INK, x = 0.44, sx = 0.58, sy = 0.82, thick = 0.044 },
		{
			text = "행복하다 면\n안동본점",
			color = rgb(58, 62, 68),
			x = 0.9,
			sx = 0.16,
			sy = 0.46,
		},
	}, { depth = 0.18, trim = 0.045, trimCol = rgb(54, 56, 62), canvasH = 136 })
	-- signBox 전면 w = 0.24 + 0.09 + 0.09 = 0.42 → 좌 '眞' · 우 세로선 & '麵' 인장 w = 0.432 밀착!
	local jinU = -signW32 * 0.39
	Dress.box(N, "SealJin32", jinU, 3.32, 0.432, 0.34, 0.34, 0.02, { color = crimson })
	local jinTxt = Dress.sign(N, jinU, 3.32, 0.448, 0.28, 0.28, nil, {
		{ text = "眞", color = WHITE, sy = 0.78 },
	})
	fitSignCanvas(jinTxt, 0.28, 0.28, { { text = "眞", color = WHITE, sy = 0.78 } }, 104)
	Dress.box(
		N,
		"RedDivider32",
		signW32 * 0.24,
		3.22,
		0.432,
		0.035,
		1.12,
		0.016,
		{ color = crimson }
	)
	local myeonU = signW32 * 0.285
	Dress.box(N, "SealMyeon32", myeonU, 3.3, 0.432, 0.44, 0.44, 0.02, { color = crimson })
	local myeonTxt = Dress.sign(N, myeonU, 3.3, 0.448, 0.38, 0.38, nil, {
		{ text = "麵", color = WHITE, sy = 0.78 },
	})
	fitSignCanvas(myeonTxt, 0.38, 0.38, { { text = "麵", color = WHITE, sy = 0.78 } }, 104)
	-- 상단 투광등 7기(PAIRS2/32 핵심 특징!)
	local lampList32: { { u: number, v: number, col: Color3?, bulbCol: Color3? } } = {}
	for idx = -3, 3 do
		table.insert(
			lampList32,
			{ u = idx * 1.4, v = 3.94, col = WHITE, bulbCol = rgb(255, 240, 206) }
		)
	end
	wallUtils(N, { wOff = 0.0, lamps = lampList32 })

	-- 갈색 목재 입구 데크(-4.20..+1.80, 좌측 실외기와 8cm 이격!) + 분홍 플라스틱 의자 4개 + 좌측 실외기 + 번호판 32
	Dress.box(N, "WoodDeck32", -1.2, 0.21, 0.52, 6.0, 0.08, 0.92, {
		color = rgb(112, 62, 46),
		material = WOOD,
	}, false)
	local pinkLook: Dress.Look =
		{ color = rgb(214, 114, 140), material = Enum.Material.SmoothPlastic }
	local pinkPieces: { BasePart } = {}
	for _, cu in { -3.95, -3.35, -2.75, -2.15 } do
		table.insert(pinkPieces, Dress.box(N, "PkSeat", cu, 0.66, 0.48, 0.42, 0.045, 0.4, pinkLook))
		table.insert(pinkPieces, Dress.box(N, "PkBack", cu, 0.9, 0.3, 0.42, 0.42, 0.045, pinkLook))
		table.insert(
			pinkPieces,
			Dress.box(N, "PkLegL", cu - 0.17, 0.45, 0.48, 0.04, 0.42, 0.36, pinkLook)
		)
		table.insert(
			pinkPieces,
			Dress.box(N, "PkLegR", cu + 0.17, 0.45, 0.48, 0.04, 0.42, 0.36, pinkLook)
		)
	end
	safeWeld(N, pinkPieces, "PinkChairs32", pinkLook, false, true)
	acUnit(N, -nh + 0.36, 0.515, 0.18, { ground = true, scale = 0.88 })
	flushPlate(N, -nh + 0.28, 0.18, "32", 2.02)

	-- Gangnam3Street Shop32BrickApron(top=0.178m) + 3 라바콘(w≈2.55m) 보완: 회색 주차선 4줄 + 카스토퍼 4조 + 우측 낮은 담장!
	for _, su in { -4.3, -1.5, 1.3, 4.1 } do
		local st = Dress.box(
			N,
			"BayStripe32",
			su,
			0.186,
			2.7,
			0.24,
			0.008,
			3.4,
			{ color = rgb(186, 182, 176) },
			false
		)
		st.CastShadow = false
	end
	for _, wu in { -2.9, -0.1, 2.7, 4.4 } do
		Dress.box(N, "WheelStop32", wu, 0.23, 1.75, 0.58, 0.1, 0.14, {
			color = INK,
			material = Enum.Material.Rubber,
		}, false)
	end
	Dress.box(
		N,
		"LowYardWall32",
		nh + 0.12,
		0.68,
		2.2,
		0.2,
		1.02,
		4.4,
		{ color = rgb(164, 162, 158), material = Enum.Material.Concrete },
		true
	)

	-- 북측 2~3층 두꺼운 흑갈 돌출 창테 창문(좌·우 2분할 + 중앙 정사각 창)
	for _, v in { 5.25, 8.4 } do
		surroundWinB2(N, -2.95, v, 2.35, 1.48, frame, glass, rgb(54, 46, 48), 2, { stain = true })
		surroundWinB2(N, 0, v + 0.1, 0.8, 0.8, frame, glass, rgb(54, 46, 48), 1, { border = 0.11 })
		surroundWinB2(N, 2.95, v, 2.35, 1.48, frame, glass, rgb(54, 46, 48), 2, { stain = true })
	end

	-- 동쪽 면(E, 교차 골목): '모던' 빌라 현관(검은 띠·리브 어닝·따뜻한 토프 '모 던' 간판·창테) + 번호판 32
	Dress.box(E, "ModernBand", 0, 3.35, 0.05, E.width, 0.56, 0.08, darkGranite)
	Dress.box(E, "ModernBay", -1.4, 2.4, 0.08, 3.2, 4.8, 0.14, darkGranite)
	doorDetail(E, -1.4, {
		walkable = false,
		width = 2.05,
		height = 2.35,
		wOff = 0.16,
		frameCol = INK,
		leafCol = rgb(36, 56, 92),
		stepH = 0.08,
	})
	ribbedAwning(E, -1.4, 2.78, 3.25, 0.72, 0.28, rgb(32, 34, 38), rgb(52, 54, 60))
	signBox(E, -1.4, 3.85, 0.18, 1.95, 1.15, rgb(56, 54, 52), rgb(172, 162, 146), {
		{ text = "모  던", color = WHITE, sy = 0.62, thick = 0.03 },
	}, { depth = 0.12, canvasH = 112 })
	surroundWinB2(E, -1.4, 6.2, 2.2, 2.1, INK, glass, rgb(54, 46, 48), 2)
	for _, v in { 5.25, 8.4 } do
		surroundWinB2(E, 3.1, v, 2.2, 1.4, frame, glass, rgb(54, 46, 48), 2, { stain = true })
		Dress.window(S, 0, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(W, 0, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	downpipe(E, E.width * 0.5 - 0.22, TOP - 0.1, rgb(92, 96, 102), { wOff = 0.0 })
	wallUtils(E, { wOff = 0.0, vents = { { u = 3.1, v = 4.2, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.42, stone, rgb(58, 60, 66))
	rooftopGear(b, TOP, {
		faces = { front = N, right = E, back = S, left = W },
		penthouse = { u = -1.6, d = 7.4, su = 2.8, sd = 3.2, h = 2.45, look = stone },
		waterTank = { u = 2.2, d = 7.8, radius = 0.66, h = 1.45 },
		guardrail = { height = 0.88 },
		vents = { { u = 0, d = 5.2 } },
	})
	flushPlate(E, -3.15, 0.0, "32", 1.98)
end

-- 35 밝은 백회색 스타코 3층 + 단차형 적갈색 고벽돌 아치 띠 + 2단 흑색 캐노피 +
-- 우측 개방형 적벽돌 바닥 주차장('임대') + 2~3층 비대칭 창(어두운 창테+수평 안전바) + 좌측 주차 자전거 2대!
-- 근거: Zj-58CcIyo6xwaKVjnMBLw(353°) · PAIRS2/35
Gangnam3["강남3길 35"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stucco: Dress.Look = { color = rgb(218, 220, 224), family = "painted_concrete" }
	local oldBrick: Dress.Look = { color = rgb(132, 84, 70), family = "brick_red" }
	local darkCanopy: Dress.Look = { color = rgb(28, 30, 34), material = METAL }
	local barLook: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local frame, glass = rgb(172, 176, 180), rgb(46, 56, 66)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stucco)
	-- 단차형 적갈색 고벽돌 아치/인방 띠(좌측 점포 위 v=2.85..4.12 높게 + 우측 차고 위 v=2.65..3.42 낮게!)
	Dress.box(
		F,
		"BrickBandL",
		(-h - 0.04 + 0.75) * 0.5,
		3.485,
		0.08,
		0.75 + h + 0.04,
		1.27,
		0.16,
		oldBrick
	)
	Dress.box(
		F,
		"BrickBandR",
		(0.75 + h + 0.04) * 0.5,
		3.035,
		0.08,
		h + 0.04 - 0.75,
		0.77,
		0.16,
		oldBrick
	)
	-- 2단 단차 흑색 금속 캐노피(좌측 v=2.92 / 우측 v=2.74)
	Dress.box(
		F,
		"CanopyBarL",
		(-h - 0.18 + 0.85) * 0.5,
		2.92,
		0.28,
		0.85 + h + 0.18,
		0.28,
		0.56,
		darkCanopy
	)
	Dress.box(
		F,
		"CanopyBarR",
		(0.85 + h + 0.14) * 0.5,
		2.74,
		0.28,
		h + 0.14 - 0.85,
		0.26,
		0.56,
		darkCanopy
	)

	-- 1층 좌측 고벽돌 기둥·어두운 유리 점포 + 중앙 벽돌 기둥(35 번호판) + 우측 3.4m 개방 주차장
	Dress.mass(F, "LeftShop1F", -h, 0.52, 0, 2.85, 0, b.D, oldBrick)
	Dress.mass(F, "RightBack1F", 0.52, h, 0, 3.4, 3.4, b.D, stucco)
	Dress.box(F, "RightGaragePier", h - 0.31, 1.325, -0.31, 0.62, 2.65, 0.62, oldBrick, true)
	Dress.box(F, "GarageSoffit", (0.52 + h) * 0.5, 2.6, -1.7, h - 0.52, 0.14, 3.4, {
		color = rgb(44, 46, 50),
		family = "painted_concrete",
	}, true)
	-- 좌측 점포 2분할 다크 프레임 유리 + 중간 트랜섬 + 손잡이 + 콘크리트 입구 패드·매트 + 백색 안내판
	glazing(F, -h + 0.58, -0.18, 0.06, 2.68, 2, rgb(32, 34, 38), rgb(26, 30, 34), true)
	Dress.box(
		F,
		"ShopTransom35",
		(-h + 0.58 - 0.18) * 0.5,
		1.25,
		0.155,
		-0.18 - (-h + 0.58),
		0.055,
		0.06,
		{ color = rgb(32, 34, 38), material = METAL }
	)
	doorDetail(F, -1.15, {
		walkable = false,
		width = 1.45,
		height = 2.48,
		wOff = 0.16,
		frameCol = rgb(32, 34, 38),
		leafCol = rgb(24, 28, 32),
		stepH = 0,
		noMat = true,
	})
	Dress.box(F, "EntryPad35", (-h + 0.5) * 0.5, 0.015, 0.72, 0.5 + h, 0.03, 1.45, {
		color = rgb(186, 184, 180),
		material = Enum.Material.Concrete,
	}, false)
	Dress.box(F, "EntryMat35", -1.25, 0.038, 0.45, 0.92, 0.02, 0.52, {
		color = rgb(78, 80, 84),
		material = Enum.Material.Fabric,
	}, false)
	Dress.box(
		F,
		"LeftPlaque35",
		-h + 0.28,
		1.48,
		0.01,
		0.34,
		0.26,
		0.02,
		{ color = rgb(228, 226, 224) }
	)
	flushPlate(F, 0.18, 0.0, "35", 2.02)

	-- 우측 개방 차고 내부 후면 유리 + 노란 '임 대' 간판 + 적갈색 벽돌 진입 바닥!
	local garBack: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -3.4 * SPM),
		width = F.width,
		parent = F.parent,
	}
	glazing(garBack, 0.65, h - 0.75, 0.95, 2.35, 2, rgb(32, 34, 38), rgb(28, 32, 38), true)
	local rentPart = Dress.sign(F, 2.45, 2.02, -3.26, 1.18, 0.56, rgb(236, 204, 42), {
		{ text = "임 대", color = rgb(196, 34, 40), sy = 0.74, thick = 0.032 },
	}, { lit = false })
	fitSignCanvas(
		rentPart,
		1.18,
		0.56,
		{ { text = "임 대", color = rgb(196, 34, 40), sy = 0.74 } },
		112
	)
	local garFloor = Dress.box(
		F,
		"GarageBrickFloor35",
		(0.5 + h) * 0.5,
		0.015,
		-0.98,
		h - 0.5,
		0.03,
		4.85,
		{ color = rgb(122, 74, 62), material = Enum.Material.Brick },
		false
	)
	garFloor.CastShadow = false

	-- 2~3층 비대칭 창문(두꺼운 암회색 돌출 창테 + 하부 수평 안전바 난간!)
	local winSpecs35 = {
		{ u = -1.7, v = 5.65, su = 3.65, sv = 1.85, cols = 3, bars = 3 },
		{ u = 2.65, v = 4.55, su = 2.25, sv = 1.45, cols = 2, bars = 2 },
		{ u = -1.7, v = 8.85, su = 3.65, sv = 1.85, cols = 3, bars = 2 },
		{ u = 2.65, v = 7.95, su = 2.25, sv = 1.45, cols = 2, bars = 2 },
	}
	for _, ws in winSpecs35 do
		surroundWinB2(F, ws.u, ws.v, ws.su, ws.sv, frame, glass, rgb(88, 92, 96), ws.cols, {
			border = 0.15,
			stain = true,
		})
		local barPieces: { BasePart } = {
			Dress.box(
				F,
				"HbL",
				ws.u - ws.su * 0.5,
				ws.v - ws.sv * 0.25,
				0.14,
				0.035,
				ws.sv * 0.42,
				0.035,
				barLook
			),
			Dress.box(
				F,
				"HbR",
				ws.u + ws.su * 0.5,
				ws.v - ws.sv * 0.25,
				0.14,
				0.035,
				ws.sv * 0.42,
				0.035,
				barLook
			),
		}
		for bIdx = 0, ws.bars - 1 do
			local bv = ws.v - ws.sv * 0.42 + bIdx * 0.2
			table.insert(
				barPieces,
				Dress.box(F, "HbRun", ws.u, bv, 0.15, ws.su + 0.06, 0.03, 0.03, barLook)
			)
		end
		safeWeld(F, barPieces, "HorizontalWinBars35", barLook, false, false)
	end

	-- 좌측 부지 경계 콘크리트 턱 + 주차 자전거 2대(성인 은흑 MTB + 파란 어린이 자전거, PAIRS2/35 실측!)
	Dress.box(F, "LeftKerb35", -h - 0.65, 0.09, 0.78, 1.4, 0.18, 1.55, {
		color = rgb(176, 178, 180),
		material = Enum.Material.Concrete,
	}, false)
	bicycleB2(F, -h - 0.92, 0.78, 0.18, 0.62, rgb(146, 150, 156), 68)
	bicycleB2(F, -h - 0.28, 0.62, 0.18, 0.44, rgb(36, 92, 184), 82)

	-- 측면 창·우수관·옥상
	for _, v in { 5.4, 8.5 } do
		Dress.window(b.left, 0, v, 2.0, 1.25, { frame = frame, glass = glass, cols = 2 })
		Dress.window(b.right, 0, v, 2.0, 1.25, { frame = frame, glass = glass, cols = 2 })
	end
	downpipe(b.left, b.D * 0.5 - 0.25, TOP - 0.1, rgb(124, 128, 134), { wOff = 0.0 })
	wallUtils(F, { wOff = 0.0, vents = { { u = 0.82, v = 4.6, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.4, stucco, rgb(58, 60, 66))
	rooftopGear(b, TOP, {
		penthouse = { u = -1.6, d = 8.4, su = 2.6, sd = 3.0, h = 2.35, look = stucco },
		waterTank = { u = 1.8, d = 9.0, radius = 0.64, h = 1.4 },
		vents = { { u = 0, d = 6.0 } },
	})
end

return Gangnam3
