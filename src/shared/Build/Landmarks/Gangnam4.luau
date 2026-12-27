--!strict
-- 강남4길 전체 상가·다가구 18동(2·8·10·12·13·14·16·18·20·25·27·28·29·30·33·34·38·40번지).
-- 근거: 네이버 거리뷰 2026-04-10 (nmyCEPALk4·OhrCjxNEq4·kT27jy4BUS·XKyq3tPnI1·y15peSk-Xv·
-- Sd_3lGj67k·MZalrQbcbD·_seLC6ykpN·_W4DHfPauh·rcHduw_d8Q·wJJEwJkdpU·oDAdFjtq_h·XuaNqOQ6bt·
-- mE7TZ6bNOd·83HXVHZeLx·N2kvKcAmVc·uwBrVCY4Ql·Wt-MdhZSK9·kfNG5lVkmX·NaIBg0VFXa·zTIR4_tv_1).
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

local Gangnam4 = {}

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

-- 경량 유리 전면(최소 멀리언으로 파트 절약)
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
	safeWeld(f, pieces, railName or "GuardRail", iron, solid == true, true)
end

-- 2파트 용접 창문(유리 1 + 용접 멀리언·창틀 1, 파트 예산 절감용)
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
	local z = opts.w or 0
	local cols = math.max(1, opts.cols or 2)
	local rows = math.max(1, opts.rows or 1)
	local frameLook: Dress.Look = { color = opts.frame, material = METAL }
	Dress.box(
		f,
		"WindowGlass",
		u,
		v,
		z + 0.03,
		su - 0.08,
		sv - 0.08,
		0.03,
		{ color = opts.glass or rgb(52, 72, 86), reflect = 0.14 }
	)
	local pieces: { BasePart } = {
		Dress.box(f, "GwT", u, v + sv * 0.5 - 0.03, z + 0.05, su, 0.06, 0.07, frameLook),
		Dress.box(f, "GwB", u, v - sv * 0.5 + 0.03, z + 0.05, su, 0.06, 0.07, frameLook),
		Dress.box(f, "GwL", u - su * 0.5 + 0.03, v, z + 0.05, 0.06, sv, 0.07, frameLook),
		Dress.box(f, "GwR", u + su * 0.5 - 0.03, v, z + 0.05, 0.06, sv, 0.07, frameLook),
	}
	for i = 1, cols - 1 do
		table.insert(
			pieces,
			Dress.box(
				f,
				"GwV",
				u - su * 0.5 + su * i / cols,
				v,
				z + 0.05,
				0.045,
				sv,
				0.06,
				frameLook
			)
		)
	end
	for j = 1, rows - 1 do
		table.insert(
			pieces,
			Dress.box(
				f,
				"GwH",
				u,
				v - sv * 0.5 + sv * j / rows,
				z + 0.05,
				su,
				0.045,
				0.06,
				frameLook
			)
		)
	end
	safeWeld(f, pieces, "GridWinFrame", frameLook, false, false)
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
-- 화분 잎은 Grass + "Shrub" 명칭으로 두어 MeshTemplates.placeShrub 실제 식생 메시를 생성(구체 금지).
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
				{ color = pt.leafCol or rgb(68, 108, 56), material = Enum.Material.Grass },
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

-- Batch 1(2..20) 전용: fl=1(강남4길 2)에서도 Body 높이를 보정해 safeOpen 이 안정적으로 동작하도록 보강
local function ensureFullBodyB1(model: Model)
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

-- 2 대변회집 (ShopFloor 보존 door=-2.6!): 좌측(동,-u) 경사 흑색 입면/트러스 처마 횟집('대변회집' + 청색 어닝 + 노란 현수막 + 양측 회 포스터 + 주황·파랑 수족관) + 우측(서,+u) 2층 콘크리트 별관(삼각 고딕 창 후드 + 화장실).
-- 근거: nmyCEPALk4jkaR-r6M1fzA(173°), PAIRS2/Gangnam4__강남4길_2.jpg
Gangnam4["강남4길 2"] = function(model: Model)
	ensureFullBodyB1(model)
	local b = safeOpen(model, { doorAt = -2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.6
	local stucco: Dress.Look = { color = rgb(148, 148, 146), family = "painted_concrete" }
	local darkConcrete: Dress.Look = { color = rgb(118, 118, 116), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local ribDark: Dress.Look = { color = rgb(22, 24, 28), material = METAL }
	local door = b.doorU or -2.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stucco)

	-- 좌측(동, -h..split): 1층 대변회집 + 좌→우로 치솟는 흑색 경사 지붕·세로골 박공 입면·깊은 처마 & 노출 트러스!
	-- 우측(서, split..h): 2층 풍화 회색 콘크리트 별관(삼각 고딕 창 후드 + 돌출 콘크리트 띠 + 화장실)
	local split = h - 3.2
	local sm, sw = (-h + split) / 2, split + h
	Dress.mass(F, "Annex2F", split, h, 3.4, TOP, 0, b.D, stucco)
	Dress.box(
		F,
		"AnnexCornice",
		(split + h) * 0.5,
		3.38,
		0.24,
		h - split + 0.12,
		0.42,
		0.48,
		darkConcrete
	)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stucco, {
		{ u0 = -h + 0.25, u1 = door - 0.95, v0 = 0.12, v1 = 2.4 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = door + 0.95, u1 = split - 0.2, v0 = 0.12, v1 = 2.4 },
	})
	addFrontColliders(F, r0, r1, door, 2.5, stucco)
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stucco)
	end

	-- 대변회집 흑색 경사 지붕(좌 eave 3.88 → 우 peak 5.38) + 세로골 흑색 박공벽 + 깊은 돌출 처마(0.85m) & 노출 트러스
	local eaveL, peakR = 3.88, 5.38
	local slopeAng = math.atan2(peakR - eaveL, sw + 0.55)
	local roofLen = math.sqrt((sw + 0.55) ^ 2 + (peakR - eaveL) ^ 2)
	local pedPieces: { BasePart } = {}
	local nStrips = 14
	local stripW = sw / nStrips
	for i = 0, nStrips - 1 do
		local frac = (i + 0.5) / nStrips
		local su = -h + (i + 0.5) * stripW
		local topH = eaveL + (peakR - eaveL) * frac
		local stripH = math.max(0.2, topH - 3.4)
		table.insert(
			pedPieces,
			Dress.box(
				F,
				"GblP",
				su,
				3.4 + stripH * 0.5,
				-0.05,
				stripW + 0.02,
				stripH,
				0.22,
				roofDark
			)
		)
	end
	safeWeld(F, pedPieces, "ShopGablePediment", roofDark, true, true)
	-- 세로 입면 골 리브(w=0.075) + 깊은 경사 흑색 처마 슬래브 + 하부 노출 철제 트러스 서까래
	local ribPieces: { BasePart } = {}
	for i = 0, 18 do
		local frac = i / 18
		local ru = -h + sw * frac
		local topH = eaveL + (peakR - eaveL) * frac - 0.06
		local rH = math.max(0.18, topH - 3.45)
		table.insert(
			ribPieces,
			Dress.box(F, "GblRib", ru, 3.45 + rH * 0.5, 0.08, 0.035, rH, 0.04, ribDark)
		)
	end
	for i = 0, 5 do
		local frac = i / 5
		local tu = -h + 0.25 + (sw - 0.5) * frac
		local tv = eaveL + (peakR - eaveL) * frac - 0.18
		table.insert(ribPieces, Dress.box(F, "TrussRaf", tu, tv, 0.42, 0.08, 0.14, 0.86, ribDark))
	end
	safeWeld(F, ribPieces, "ShopGableRibsAndTrusses", ribDark, false, true)
	local roofSlab = Dress.box(
		F,
		"ShopSlopedRoof",
		sm - 0.15,
		(eaveL + peakR) * 0.5 + 0.06,
		-b.D * 0.5 + 0.42,
		roofLen,
		0.18,
		b.D + 1.15,
		roofDark,
		true
	)
	roofSlab.CFrame = F.cf
		* CFrame.new(Vector3.new(sm - 0.15, (eaveL + peakR) * 0.5 + 0.06, -b.D * 0.5 + 0.42) * SPM)
		* CFrame.Angles(0, 0, slopeAng)

	-- 1층 유리 전면 + 출입문 디테일(walkable door=-2.6 보존!) + 양측 청색 회 포스터
	glazing(F, -h + 0.25, door - 0.95, 0.12, 2.4, 2, INK, rgb(44, 58, 66), false)
	glazing(F, door + 0.95, split - 0.2, 0.12, 2.4, 2, INK, rgb(44, 58, 66), false)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.42,
		wOff = 0.15,
		frameCol = INK,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- 좌측 회 포스터(u=-4.65) + 우측 사시미 포스터(u=+0.55), 모두 door=-2.6 ±1.35m 완전 회피!
	windowSticker(F, -4.65, 1.32, 0.16, 1.15, 1.85, rgb(24, 62, 134), {
		{
			text = '<font color="#E64642">회</font>\n활어·초밥',
			color = WHITE,
			sy = 0.72,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 128 })
	windowSticker(F, 0.55, 1.32, 0.16, 1.65, 1.85, rgb(22, 58, 128), {
		{
			text = "대변회집",
			color = WHITE,
			y = 0.82,
			sy = 0.26,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 128 })
	local dishDisc = Dress.box(F, "SashimiPlate", 0.55, 1.56, 0.185, 0.02, 0.74, 0.74, {
		color = rgb(216, 152, 140),
	}, false)
	dishDisc.Shape = Enum.PartType.Cylinder
	dishDisc.CFrame = F.cf
		* CFrame.new(Vector3.new(0.55, 1.56, 0.185) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	-- 1.05m 높이 대형 흰 '대변회집' 간판(좌측 파랑 원형 기하 물고기 마크 + 78% 굵은 청/적/청 글자 + 우하단 '대변회초밥')
	signBox(F, sm, 3.28, 0.15, sw - 0.18, 1.05, rgb(186, 188, 192), rgb(242, 242, 240), {
		{
			text = '<font color="#1E46A0">대변</font><font color="#C8282E">회</font><font color="#1E46A0">집</font>',
			color = rgb(30, 70, 160),
			x = 0.52,
			sx = 0.64,
			sy = 0.78,
			thick = 0.036,
		},
		{
			text = "대변회초밥",
			color = rgb(36, 56, 118),
			x = 0.89,
			y = 0.78,
			sx = 0.2,
			sy = 0.26,
			thick = 0.015,
		},
	}, { depth = 0.18, canvasH = 112 })
	-- 좌측 파랑 원형 기하 물고기 마크(SignPart 앞면 w=0.33 바깥 0.345/0.355/0.365 에 선명히 노출!)
	local fishBlue: Dress.Look = { color = rgb(32, 66, 148), material = METAL }
	local fishRing =
		Dress.box(F, "FishMarkRing", -h + 1.05, 3.28, 0.345, 0.025, 0.68, 0.68, fishBlue, false)
	fishRing.Shape = Enum.PartType.Cylinder
	fishRing.CFrame = F.cf
		* CFrame.new(Vector3.new(-h + 1.05, 3.28, 0.345) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local fishCore = Dress.box(F, "FishMarkCore", -h + 1.05, 3.28, 0.355, 0.02, 0.54, 0.54, {
		color = rgb(236, 238, 242),
	}, false)
	fishCore.Shape = Enum.PartType.Cylinder
	fishCore.CFrame = F.cf
		* CFrame.new(Vector3.new(-h + 1.05, 3.28, 0.355) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local fishBody =
		Dress.box(F, "FishMarkBody", -h + 1.02, 3.28, 0.365, 0.34, 0.2, 0.02, fishBlue, false)
	fishBody.CanCollide = false

	-- 코발트 블루 경사 어닝 + 어닝 앞단에 걸린 긴 노란 현수막('연어회 · 초밥 · 회 포장 합니다')
	ribbedAwning(F, sm, 2.74, sw + 0.08, 0.72, 0.34, rgb(28, 78, 152), rgb(22, 54, 112))
	local yellowBanner = Dress.sign(F, sm, 2.38, 0.76, sw + 0.14, 0.56, rgb(236, 206, 36), {
		{
			text = '<font color="#1E46A0">연어회 · 초밥 · 회</font> <font color="#C8282E">포장</font> <font color="#222428">합니다</font>',
			color = rgb(30, 70, 160),
			sy = 0.78,
			thick = 0.028,
		},
	}, { lit = false })
	fitSignCanvas(yellowBanner, sw + 0.14, 0.56, {
		{
			text = "연어회 · 초밥 · 회 포장 합니다",
			color = rgb(30, 70, 160),
			sy = 0.78,
		},
	}, 112)

	-- 주황·파랑 활어 수족관 + 흰 스티로폼 박스(전부 door=-2.6 ±1.35m = [-3.95, -1.25] 완전 회피!)
	local orangeTank = Dress.box(F, "LiveFishTankOrange", -4.82, 0.5, 0.78, 1.0, 0.76, 0.76, {
		color = rgb(218, 120, 28),
		material = Enum.Material.SmoothPlastic,
	}, false)
	orangeTank.Shape = Enum.PartType.Cylinder
	orangeTank.CFrame = F.cf
		* CFrame.new(Vector3.new(-4.82, 0.5, 0.78) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	Dress.box(F, "TankOrangeLid", -4.82, 1.04, 0.78, 0.72, 0.08, 0.72, {
		color = rgb(164, 62, 44),
	}, false)
	Dress.box(F, "LiveFishTankBlue", -0.52, 0.44, 0.78, 1.05, 0.88, 0.82, {
		color = rgb(28, 86, 184),
		material = Enum.Material.SmoothPlastic,
	}, false)
	Dress.box(F, "TankBlueLid", -0.52, 0.94, 0.78, 0.92, 0.12, 0.74, {
		color = rgb(164, 62, 44),
	}, false)
	Dress.box(F, "FoamBox", 0.32, 0.28, 0.68, 0.52, 0.56, 0.48, {
		color = rgb(228, 230, 232),
	}, false)

	-- 우측 2층 회색 콘크리트 별관: 삼각 고딕 페디먼트 창 후드 + 백색 2칸 미닫이창 + 화장실 유리문 + 2단 콘크리트 계단 + AC
	local annU = h - 1.6
	Dress.window(F, annU, 4.82, 1.52, 1.26, {
		frame = rgb(236, 238, 240),
		glass = rgb(54, 66, 74),
		cols = 2,
		w = 0.05,
	})
	-- 삼각 고딕/페디먼트 창 후드(PAIRS2_2.jpg 우측 핵심 실루엣!)
	local hoodLook: Dress.Look = { color = rgb(164, 164, 162), family = "painted_concrete" }
	local hoodW, hoodH = 1.96, 0.68
	local hoodAng = math.atan2(hoodH, hoodW * 0.5)
	local hoodLen = math.sqrt((hoodW * 0.5) ^ 2 + hoodH ^ 2) + 0.08
	local hoodPieces: { BasePart } = {
		Dress.box(F, "GothBase", annU, 5.52, 0.12, hoodW, 0.12, 0.24, hoodLook),
		Dress.box(F, "GothSill", annU, 4.14, 0.1, 1.72, 0.12, 0.2, hoodLook),
	}
	for _, sSign in { -1, 1 } do
		local hr = Dress.box(F, "GothRake", 0, 0, 0, hoodLen, 0.14, 0.24, hoodLook)
		hr.CFrame = F.cf
			* CFrame.new(Vector3.new(annU + sSign * hoodW * 0.25, 5.54 + hoodH * 0.5, 0.12) * SPM)
			* CFrame.Angles(0, 0, -sSign * hoodAng)
		table.insert(hoodPieces, hr)
	end
	safeWeld(F, hoodPieces, "AnnexGothicHood", hoodLook, false, true)
	Dress.box(F, "AnnexDoorFrame", annU, 1.24, 0.14, 1.46, 2.38, 0.08, {
		color = rgb(98, 102, 106),
		material = METAL,
	})
	Dress.box(F, "AnnexDoorGlass", annU, 1.24, 0.16, 1.32, 2.24, 0.04, {
		color = rgb(72, 82, 82),
		reflect = 0.14,
	})
	windowSticker(F, annU - 0.34, 1.42, 0.19, 0.3, 0.92, nil, {
		{ text = "화\n장\n실", color = rgb(232, 234, 232), sy = 0.84 },
	}, { lit = false, canvasH = 180 })
	Dress.box(
		F,
		"AnnexRoof",
		annU,
		TOP + 0.16,
		-b.D / 2,
		h - split + 0.16,
		0.32,
		b.D + 0.16,
		roofDark
	)
	-- 우측 마당 2단 콘크리트 계단(CanCollide=false) + 지상 AC + 벽등 + 배수관 + 주소판 2
	Dress.box(F, "AnnexStep1", 3.35, 0.06, 1.38, 3.6, 0.12, 0.42, darkConcrete, false)
	Dress.box(F, "AnnexStep2", 3.35, 0.14, 0.98, 3.6, 0.16, 0.46, darkConcrete, false)
	acUnit(F, 1.32, 0.306, 0.14, { ground = true, scale = 0.78 })
	flushPlate(F, split + 0.16, 0.14, "2", 2.05)
	wallUtils(F, {
		wOff = 0.06,
		lamps = { { u = -h + 0.55, v = 3.78 }, { u = split - 0.3, v = 3.92 } },
	})
	downpipe(F, h - 0.18, 3.15, rgb(86, 90, 94), { wOff = 0.14 })
	downpipe(F, h - 0.18, TOP, rgb(86, 90, 94), { wOff = 0.0, vBot = 3.62 })
	-- 2nd-angle 08rkm38PEkwE85kyVsUORA 실측: 우측 마당 경계 낮은 콘크리트 기단 + 선명한 녹색 철망 울타리(door=-2.6 완전 이격, CanCollide=false)
	Dress.box(F, "RightYardPlinth", h + 0.85, 0.16, 0.14, 1.5, 0.32, 0.24, darkConcrete, false)
	weldRail(F, h + 0.85, 0.32, 1.48, 1.08, rgb(42, 148, 66), 0.14, "RightYardMeshFence", false)
end

-- 8 Sun Beauty 썬뷰티: 음영 장밋빛 화강석 1층 + 흰 물결 어닝('썬뷰티') + 3칸 백색 프레임 유리창·중앙 흰 필름 + 좌측 8·보안마크 + 우측 계단·검정 난간·화분·파랑 캐노피.
-- 근거: OhrCjxNEq4fN9bdh8gqMSQ(173°), PAIRS2/Gangnam4__강남4길_8.jpg & _10.jpg
Gangnam4["강남4길 8"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, -1))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.2
	local pinkStone: Dress.Look = { color = rgb(160, 126, 122), family = "granite_panel" }
	local pinkLedge: Dress.Look = { color = rgb(134, 104, 102), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(144, 94, 80), family = "brick_red" }
	local frame, glass = rgb(238, 240, 242), rgb(44, 56, 64)

	-- 1층 음영 장밋빛 화강석(granite_panel 자동 줄눈) + 얇은 상부 코니스 + 0.65m 후퇴 2~3층 적벽돌(가짜 상부 철난간 제거!)
	Dress.mass(F, "Ground1F", -h, h, 0, 3.8, 0, b.D, pinkStone)
	Dress.box(F, "Cornice1F", 0, 3.78, 0.05, b.W + 0.12, 0.12, 0.14, pinkLedge)
	Dress.mass(F, "UpperBody", -h + 0.25, h - 0.25, 3.8, TOP, 0.65, b.D, brick)
	-- 2층 발코니 백색 수직 기둥 2개(PAIRS2_8.jpg 상단 실측)
	for _, pu in { -1.65, 1.65 } do
		Dress.box(F, "BalcPost", pu, 4.35, -0.25, 0.1, 1.1, 0.1, {
			color = WHITE,
			material = METAL,
		})
	end

	-- 1층 3칸 백색 알루미늄 프레임 유리 전면(0.45m 분홍 석재 창대 위) + 실내 천장 다운라이트 힌트 + 각 칸 내부 밀착 흰 불투명 필름
	glazing(F, -3.7, 3.7, 0.45, 2.65, 3, frame, rgb(32, 38, 44), true)
	for _, lu in { -2.4, -0.5, 0.5, 2.4 } do
		Dress.box(F, "IntSpot", lu, 2.38, 0.142, 0.16, 0.08, 0.015, {
			color = rgb(246, 232, 198),
			material = Enum.Material.Neon,
		}, false)
	end
	-- 중앙 흰 필름('Sun Beauty / 썬뷰티' + 얇은 네이비 테두리) + 좌 '수강' + 우 '관리'(멀리언 안쪽 w=0.15 밀착, menuBoard w=0.20 깔끔 노출!)
	windowSticker(F, 0, 1.05, 0.15, 2.28, 1.12, rgb(236, 238, 240), {
		{ text = "Sun Beauty\n썬뷰티", color = rgb(58, 60, 74), sy = 0.68, thick = 0.018 },
	}, { lit = false, canvasH = 128 })
	windowSticker(F, -2.48, 1.05, 0.15, 2.22, 1.12, rgb(228, 230, 234), {
		{
			text = '<font color="#B83A3A">수강</font>',
			color = rgb(184, 58, 58),
			y = 0.24,
			sy = 0.28,
		},
		{
			text = "반영구 · 속눈썹\n피부 · 왁싱",
			color = rgb(72, 74, 82),
			y = 0.64,
			sy = 0.44,
		},
	}, { lit = false, canvasH = 136 })
	windowSticker(F, 2.48, 1.05, 0.15, 2.22, 1.12, rgb(228, 230, 234), {
		{
			text = '<font color="#B83A3A">관리</font>',
			color = rgb(184, 58, 58),
			y = 0.24,
			sy = 0.28,
		},
		{
			text = "네일 · 속눈썹\n피부관리",
			color = rgb(72, 74, 82),
			y = 0.64,
			sy = 0.44,
		},
	}, { lit = false, canvasH = 136 })
	-- 좌측 기울인 세로 시술 포스터 보드
	menuBoard(F, -3.12, 1.02, 0.2, 0.62, 1.12, rgb(188, 174, 178), rgb(226, 214, 218), {
		{ text = "Sun\nBeauty", color = rgb(94, 64, 78), sy = 0.62 },
	}, { lit = false, canvasH = 120 })

	-- 백색 물결(스캘럽) 천 어닝('썬뷰티', 전화번호 제외!)
	local awnCol = rgb(236, 234, 230)
	ribbedAwning(F, 0, 2.86, 7.8, 0.82, 0.32, awnCol, rgb(208, 206, 202))
	local scalLook: Dress.Look = { color = awnCol, material = Enum.Material.Fabric }
	local scalPieces: { BasePart } = {}
	for scIdx = 0, 19 do
		local scu = -3.7 + scIdx * (7.4 / 19)
		local tab = Dress.box(F, "ScTab", scu, 2.32, 0.82, 0.025, 0.24, 0.24, scalLook)
		tab.Shape = Enum.PartType.Cylinder
		tab.CFrame = F.cf
			* CFrame.new(Vector3.new(scu, 2.32, 0.82) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		table.insert(scalPieces, tab)
	end
	safeWeld(F, scalPieces, "SunBeautyScallops", scalLook, false, false)
	local valSign = Dress.sign(F, 0, 2.44, 0.84, 4.2, 0.24, nil, {
		{ text = "썬  뷰  티", color = rgb(118, 120, 128), sy = 0.78, thick = 0.015 },
	}, { lit = false })
	fitSignCanvas(
		valSign,
		4.2,
		0.24,
		{ { text = "썬  뷰  티", color = rgb(118, 120, 128), sy = 0.78 } },
		104
	)

	-- 좌측(동, -u) 분홍 석재 기둥: 번호판 8 + 상단 파랑 기하 보안마크(로고 없음!)
	flushPlate(F, -h + 0.55, 0.0, "8", 1.55)
	local secDisc = Dress.box(F, "SecBlueDisc", -h + 0.55, 1.98, 0.03, 0.03, 0.32, 0.32, {
		color = rgb(28, 78, 168),
		material = METAL,
	}, false)
	secDisc.Shape = Enum.PartType.Cylinder
	secDisc.CFrame = F.cf
		* CFrame.new(Vector3.new(-h + 0.55, 1.98, 0.03) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	-- 우측(서, +u, 2번지 사이 통로): 2단 측면 계단 + 검정 파이프 난간 + 소형 도기 화분 6개 + 볼라드 조명 + 우측 통로 파랑 캐노피!
	Dress.box(F, "RightStep1", 4.65, 0.07, 0.62, 1.85, 0.14, 1.24, {
		color = rgb(156, 152, 148),
		family = "painted_concrete",
	}, false)
	Dress.box(F, "RightStep2", 4.65, 0.18, 0.32, 1.85, 0.14, 0.64, {
		color = rgb(146, 142, 138),
		family = "painted_concrete",
	}, false)
	weldRail(F, 4.65, 0.25, 1.75, 0.78, rgb(32, 34, 38), 1.18, "RightStepRail")
	streetProps(F, {
		pots = {
			{
				u = 4.05,
				w = 0.82,
				potCol = rgb(228, 226, 220),
				leafCol = rgb(58, 92, 42),
				size = 0.52,
			},
			{
				u = 4.52,
				w = 0.78,
				potCol = rgb(142, 86, 62),
				leafCol = rgb(64, 98, 46),
				size = 0.48,
			},
			{
				u = 4.95,
				w = 0.86,
				potCol = rgb(74, 76, 80),
				leafCol = rgb(52, 86, 40),
				size = 0.46,
			},
			{
				u = 5.32,
				w = 0.74,
				potCol = rgb(224, 222, 218),
				leafCol = rgb(66, 102, 48),
				size = 0.44,
			},
			{
				u = 4.28,
				w = 0.38,
				potCol = rgb(124, 76, 54),
				leafCol = rgb(56, 88, 42),
				size = 0.44,
			},
			{
				u = 4.88,
				w = 0.42,
				potCol = rgb(198, 196, 192),
				leafCol = rgb(62, 94, 46),
				size = 0.46,
			},
		},
	})
	Dress.box(F, "RightBollardLamp", 5.65, 0.46, 0.58, 0.12, 0.92, 0.12, {
		color = rgb(44, 46, 50),
		material = METAL,
	}, false)
	-- 우측(R) 통로 위 좁은 파랑 지붕 캐노피 + 좌측(L, 10번지 사이 통로) 측면 유리창·흰 콘크리트 캐노피·스텐 난간
	Dress.box(R, "AlleyBlueCanopy", -b.D * 0.22, 2.72, 0.58, 4.8, 0.08, 1.15, {
		color = rgb(36, 72, 128),
		material = METAL,
	}, false)
	Dress.window(L, 2.2, 1.72, 3.2, 1.75, { frame = WHITE, glass = glass, cols = 2, w = 0.05 })
	Dress.box(L, "LeftCanopyHood", 2.2, 2.86, 0.52, 3.8, 0.12, 1.04, {
		color = rgb(228, 228, 226),
		family = "painted_concrete",
	}, false)
	weldRail(L, 2.2, 0.1, 3.6, 0.82, rgb(186, 190, 196), 0.72, "LeftGapRail")

	-- 2nd-angle nmyCEPALk4jkaR-r6M1fzA 실측: 우측 서측 모서리 세로 백색 돌출/스탠드 간판('썬뷰티 · 자연눈썹·속눈썹·네일', 전화번호 제외)
	rectBlade(F, h - 0.25, 2.1, 0.44, 2.35, WHITE, {
		{ text = "썬\n뷰\n티", color = rgb(72, 54, 78), y = 0.36, sy = 0.56, thick = 0.025 },
		{ text = "눈썹·네일", color = rgb(164, 54, 74), y = 0.82, sy = 0.24 },
	}, { frameCol = rgb(146, 148, 154), lit = true, canvasH = 240 })

	for _, v in { 5.4, 8.4 } do
		gridWindow(F, -2.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2, w = -0.6 })
		gridWindow(F, 2.5, v, 2.2, 1.4, { frame = frame, glass = glass, cols = 2, w = -0.6 })
	end
	gridWindow(L, 0, 5.4, 1.8, 1.2, { frame = frame, glass = glass, cols = 2 })
	gridWindow(R, 0, 5.4, 1.8, 1.2, { frame = frame, glass = glass, cols = 2 })
	Dress.parapet(b, TOP, 0.4, brick, rgb(84, 72, 68))
	downpipe(F, h - 0.18, 3.78, rgb(126, 128, 132), { wOff = 0.04 })
end

-- 10 대안 & 케이디건설 · KM Interior: 2~3층 백색 거친 파쇄석(split-face) + 1층 광택 흑색 화강석 + 우측 실제 개방 계단(9단 회색 계단) + 좌측 흰 타일 쇼룸 + 우측 틈새 장독·화분 군락.
-- 근거: kT27jy4BUSd5kY-Eh9CKYQ(173°) · XKyq3tPnI1z6ilj13u8IjA(173°), PAIRS2/Gangnam4__강남4길_10.jpg & _12.jpg
Gangnam4["강남4길 10"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 10.4
	local roughStone: Dress.Look = { color = rgb(196, 196, 194), family = "concrete_warm" }
	local blackStone: Dress.Look = { color = rgb(28, 30, 34), family = "slate_stone" }
	local redAccent = rgb(198, 48, 44)
	local frame, glass = rgb(238, 240, 242), rgb(52, 74, 88)

	-- 1층: 좌측 실제 후퇴 쇼룸(d=0..2.2 개방해 흰 타일 바닥·조명 투과!) + 우측 개방 계단실(u=+2.55..h, d=0..3.6 개방!)
	local stairSplit = 2.55
	Dress.mass(F, "Body1FLeftBack", -h, stairSplit, 0, 3.3, 2.2, b.D, blackStone)
	Dress.mass(F, "Body1FLeftPierL", -h, -h + 0.45, 0, 3.3, 0, 2.2, blackStone)
	Dress.mass(F, "Body1FLeftPierR", 2.05, stairSplit, 0, 3.3, 0, 2.2, blackStone)
	Dress.mass(F, "Body1FLeftHeader", -h, stairSplit, 2.55, 3.3, 0, 2.2, blackStone)
	Dress.mass(F, "Body1FRear", stairSplit, h, 0, 3.3, 3.6, b.D, blackStone)
	Dress.mass(F, "StairSoffit", stairSplit, h, 2.7, 3.3, 0, 3.6, blackStone)
	Dress.mass(F, "BodyUpper", -h, h, 3.3, TOP, 0, b.D, roughStone)
	-- 2~3층 백색 파쇄석(concrete_warm) 거친 가로·세로 줄눈 음영
	wallJoints(F, -h + 0.08, h - 0.08, 3.38, TOP - 0.08, 0.34, 0.72, rgb(156, 156, 154), 0.015)

	-- 좌측(동, -h+0.45..+2.05) 투명 다크 프레임 쇼룸 + 내부 밝은 흰 타일 바닥·은은한 조명 + 전면 2단 흰 타일 계단!
	local shopM, shopW = (-h + 0.45 + 2.05) * 0.5, 2.05 - (-h + 0.45)
	Dress.box(F, "ShowroomFloor", shopM, 0.14, -1.2, shopW - 0.1, 0.24, 2.2, {
		color = rgb(228, 228, 226),
		family = "painted_concrete",
	}, false)
	Dress.box(F, "ShowroomBack", shopM, 1.38, -2.15, shopW - 0.1, 2.42, 0.08, {
		color = rgb(52, 50, 48),
	}, false)
	Dress.box(F, "ShowroomGlow", shopM, 2.25, -1.1, shopW * 0.45, 0.16, 0.45, {
		color = rgb(246, 226, 186),
		material = Enum.Material.Neon,
	}, false)
	local srGlass = Dress.box(F, "ShowroomGlass", shopM, 1.36, 0.08, shopW, 2.42, 0.03, {
		color = rgb(44, 52, 58),
		reflect = 0.14,
	}, true)
	srGlass.Transparency = 0.52
	srGlass.CastShadow = false
	local srMuls: { BasePart } = {
		Dress.box(
			F,
			"SrTop",
			shopM,
			2.55,
			0.1,
			shopW,
			0.06,
			0.06,
			{ color = INK, material = METAL }
		),
	}
	for i = 0, 3 do
		table.insert(
			srMuls,
			Dress.box(
				F,
				"SrV",
				-h + 0.45 + shopW * i / 3,
				1.36,
				0.1,
				0.06,
				2.42,
				0.06,
				{ color = INK, material = METAL }
			)
		)
	end
	safeWeld(F, srMuls, "ShowroomMullions", { color = INK, material = METAL }, false, false)
	-- 좌측 유리 내부 상호 텍스트(XKyq3tPn 실측: 제이디건설!) + 우측 흰 반투명 세로 배너(URL 제외!) + 낮은 나무 화분
	windowSticker(F, -h + 1.05, 1.55, 0.125, 1.15, 0.92, rgb(228, 230, 232), {
		{
			text = "(주)대한\n(주)제이디건설\nKM Interior",
			color = rgb(42, 44, 48),
			sy = 0.74,
		},
	}, { lit = false, solidGlass = true, canvasH = 128 })
	Dress.box(F, "ShowroomBannerFrost", 1.05, 1.32, 0.12, 0.92, 2.18, 0.015, {
		color = rgb(232, 232, 230),
	}, false)
	Dress.box(F, "ShowroomStep1", shopM, 0.06, 0.52, shopW + 0.25, 0.12, 0.34, {
		color = rgb(228, 228, 226),
		family = "painted_concrete",
	}, false)
	Dress.box(F, "ShowroomStep2", shopM, 0.16, 0.2, shopW + 0.25, 0.12, 0.34, {
		color = rgb(236, 236, 234),
		family = "painted_concrete",
	}, false)

	-- 우측(서, +2.55..h) 실제 개방 계단실(9단 상승 회색 콘크리트 계단 + 현관 매트 + 번호판 10 + 안내판)
	local stairMid, stairW = (stairSplit + h) * 0.5, h - stairSplit - 0.12
	local stepLook: Dress.Look = { color = rgb(138, 140, 144), family = "painted_concrete" }
	local stPieces: { BasePart } = {
		Dress.box(F, "StLand", stairMid, 0.08, -0.45, stairW, 0.16, 0.9, stepLook),
	}
	for sIdx = 1, 9 do
		local sy = 0.16 + sIdx * 0.22
		local sz = -0.95 - sIdx * 0.28
		table.insert(
			stPieces,
			Dress.box(F, "StRun", stairMid, sy * 0.5, sz, stairW, sy, 0.28, stepLook)
		)
	end
	safeWeld(F, stPieces, "OpenConcreteStairs", stepLook, false, true)
	Dress.box(
		F,
		"StairMat",
		stairMid,
		0.17,
		-0.42,
		0.72,
		0.02,
		0.48,
		{ color = rgb(44, 46, 50) },
		false
	)
	flushPlate(F, stairSplit - 0.22, 0.02, "10", 1.92)
	Dress.box(
		F,
		"TenantPlaque10",
		stairSplit - 0.22,
		1.56,
		0.02,
		0.3,
		0.34,
		0.02,
		{ color = WHITE },
		false
	)

	-- 선명한 적색 띠 간판('대안 & 제이디건설 · KM Interior') + OhrCjxNE 실측 2층 수직 백색 돌출간판('KM Interior Design Studio') + 좌상단 CCTV
	signBox(F, -1.35, 2.86, 0.08, 6.4, 0.5, rgb(164, 38, 36), redAccent, {
		{
			text = "대안 &amp; 제이디건설  ·  KM Interior",
			color = WHITE,
			sy = 0.74,
			thick = 0.024,
		},
	}, { depth = 0.12, canvasH = 112 })
	rectBlade(F, stairSplit - 0.1, 4.95, 0.52, 2.6, rgb(240, 240, 238), {
		{ text = "KM\nInterior\nDesign\nStudio", color = INK, sy = 0.84, thick = 0.02 },
	}, { frameCol = rgb(146, 148, 152), lit = true, canvasH = 260 })
	wallUtils(F, { wOff = 0.04, cctv = { u = -h + 0.36, v = 3.12, yaw = 18 } })

	-- 우측 틈새(R, 8번지 사이 통로): 갈색 유약 장독(항아리) 7개(색상별 용접으로 4파트 절감!) + 2층 원형 창 2개(OhrCjxNE 실측) + 도기 화분 군락
	local jarCols = { rgb(88, 54, 42), rgb(64, 46, 38), rgb(104, 62, 46) }
	local jarGroups: { { BasePart } } = { {}, {}, {} }
	for jIdx, jd in { -4.4, -3.7, -3.1, -2.4, -1.8, -1.1, -0.4 } do
		local g = (jIdx % 3) + 1
		local rad = 0.24 + (jIdx % 3) * 0.07
		local jh = 0.42 + (jIdx % 3) * 0.14
		local jar = Dress.box(
			R,
			"KimchiJar",
			jd,
			jh * 0.5,
			0.45 + (jIdx % 2) * 0.32,
			jh,
			rad * 2,
			rad * 2,
			{ color = jarCols[g], material = Enum.Material.SmoothPlastic },
			false
		)
		jar.Shape = Enum.PartType.Cylinder
		jar.CFrame = R.cf
			* CFrame.new(Vector3.new(jd, jh * 0.5, 0.45 + (jIdx % 2) * 0.32) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		table.insert(jarGroups[g], jar)
	end
	for g = 1, 3 do
		safeWeld(R, jarGroups[g], "KimchiJars_" .. tostring(g), { color = jarCols[g] }, false, true)
	end
	for _, pu in { -2.4, 0.8 } do
		local port = Dress.box(R, "SidePorthole", pu, 5.2, 0.04, 0.06, 0.72, 0.72, {
			color = glass,
			reflect = 0.16,
		}, false)
		port.Shape = Enum.PartType.Cylinder
		port.CFrame = R.cf
			* CFrame.new(Vector3.new(pu, 5.2, 0.04) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
	end
	streetProps(R, {
		pots = {
			{
				u = -4.1,
				w = 0.88,
				potCol = rgb(138, 140, 144),
				leafCol = rgb(58, 92, 42),
				size = 0.55,
			},
			{
				u = -2.7,
				w = 0.92,
				potCol = rgb(72, 98, 76),
				leafCol = rgb(64, 98, 46),
				size = 0.52,
			},
			{
				u = -1.4,
				w = 0.86,
				potCol = rgb(212, 208, 198),
				leafCol = rgb(54, 86, 40),
				size = 0.48,
			},
			{
				u = -0.1,
				w = 0.95,
				potCol = rgb(146, 146, 144),
				leafCol = rgb(62, 96, 44),
				size = 0.58,
			},
		},
	})

	-- 2~3층 창 3열 배치(gridWindow 로 파트 절감!)
	for _, v in { 5.2, 8.4 } do
		gridWindow(F, -2.8, v, 2.1, 1.45, { frame = frame, glass = glass, cols = 2 })
		gridWindow(F, 0.8, v, 1.9, 1.45, { frame = frame, glass = glass, cols = 2 })
		gridWindow(F, 3.85, v, 1.8, 1.45, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.parapet(b, TOP, 0.42, roughStone, rgb(76, 78, 82))
	downpipe(F, -h + 0.16, TOP, rgb(86, 90, 94), { wOff = 0.04 })
end

-- 12 디자인 원(one): 음영 분홍회색 화강석 3층 + 1.45m 백색 대형 간판(3개 대형 청록 기하 도형 + 'one') + 청록 이중문 + 우측 깊이 후퇴한 출입 통로·주차된 흑색 배달 오토바이 + 후퇴 파랑 계단 유리창 + 우측 틈새 가스배관·'차량서행' 입간판!
-- 근거: XKyq3tPnI1z6ilj13u8IjA(173°) · y15peSk-XvkHxXhxqjVIQw(173°), PAIRS2/Gangnam4__강남4길_12.jpg, AUDIT.md Parts 2 & 3
Gangnam4["강남4길 12"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(158, 150, 148), family = "granite_panel" }
	local teal = rgb(24, 152, 174)
	local tealLook: Dress.Look = { color = teal, material = METAL }
	local frame, glass = rgb(238, 240, 242), rgb(56, 98, 128)

	-- 좌측 본체(-h..+2.55, 전고) + 우측 30%(+2.55..h) 깊이 4.6m 개방 후퇴 로비/오토바이 주차 통로!
	local passSplit = 2.55
	Dress.mass(F, "BodyMain", -h, passSplit, 0, TOP, 0, b.D, stone)
	Dress.mass(F, "BodyUpperR", passSplit, h, 3.2, TOP, 0, b.D, stone)
	Dress.mass(F, "BodyBackR", passSplit, h, 0, 3.2, 4.6, b.D, stone)
	local passM, passW = (passSplit + h) * 0.5, h - passSplit
	Dress.box(F, "PassFloor", passM, 0.03, -2.3, passW, 0.06, 4.6, {
		color = rgb(158, 154, 148),
		family = "painted_concrete",
	}, true)
	-- 우측 후퇴 통로 안쪽 은색 알루미늄 이중 유리 로비문(BodyBackR w=-4.60 면 밀착!) + 주차된 흑색 배달 오토바이(w=-2.35, AUDIT Part 3!)
	local lobbyFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -4.68 * SPM),
		width = b.W,
		parent = F.parent,
	}
	glazing(
		lobbyFace,
		passSplit + 0.25,
		h - 0.25,
		0.08,
		2.38,
		2,
		rgb(174, 178, 184),
		rgb(38, 50, 62),
		true
	)
	-- 흑색 배달 오토바이(좌측 벽 옆 w=-2.35, 본체·바퀴·핸들·사각 배달통 용접, CanCollide=false)
	local bikeLook: Dress.Look = { color = rgb(28, 30, 34), material = METAL }
	local bkU, bkW = passSplit + 0.58, -2.35
	local bkPieces: { BasePart } = {
		Dress.box(F, "BkBody", bkU, 0.56, bkW, 0.44, 0.48, 1.45, bikeLook),
		Dress.box(F, "BkFront", bkU, 0.88, bkW + 0.48, 0.42, 0.52, 0.26, bikeLook),
		Dress.box(F, "BkBar", bkU, 1.12, bkW + 0.52, 0.68, 0.05, 0.06, bikeLook),
		Dress.box(F, "BkBox", bkU, 0.96, bkW - 0.48, 0.52, 0.48, 0.54, bikeLook),
		Dress.box(F, "BkWhF", bkU, 0.26, bkW + 0.56, 0.14, 0.5, 0.5, bikeLook),
		Dress.box(F, "BkWhR", bkU, 0.26, bkW - 0.52, 0.16, 0.5, 0.5, bikeLook),
	}
	safeWeld(F, bkPieces, "ParkedMotorbike12", bikeLook, false, true)

	-- 2~3층 우측 후퇴 청색 반사유리 계단 슬롯(어두운 멀리언 2×6, 평면 박스 금지!)
	Dress.box(
		F,
		"StairSlotBack",
		passM,
		6.8,
		0.01,
		passW - 0.35,
		6.8,
		0.06,
		{ color = rgb(34, 42, 52) }
	)
	Dress.window(F, passM, 6.8, passW - 0.42, 6.65, {
		frame = INK,
		glass = rgb(56, 134, 204),
		cols = 2,
		rows = 6,
		w = 0.04,
	})

	-- 좌측 70%(-h+0.25..+2.15): 청록 금속 프레임 이중 유리문·사이드라이트 + 크롬 손잡이 + 어두운 목재 데크 계단 + 번호판 12
	glazing(F, -h + 0.25, 2.15, 0.14, 2.52, 4, teal, rgb(44, 62, 72), true)
	doorDetail(F, -1.65, {
		width = 1.95,
		height = 2.25,
		wOff = 0.16,
		frameCol = teal,
		handleCol = rgb(212, 214, 218),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	windowSticker(F, -1.65, 1.25, 0.21, 7.2, 0.26, rgb(240, 244, 246), {
		{ text = "design one      design one      design one", color = teal, sy = 0.72 },
	}, { lit = false, solidGlass = true, canvasH = 104 })
	Dress.box(F, "WoodDeckStep", -1.65, 0.07, 0.52, 7.8, 0.14, 1.04, {
		color = rgb(62, 60, 56),
		material = WOOD,
	}, false)
	flushPlate(F, passSplit - 0.18, 0.02, "12", 2.08)

	-- y15peSk 실측: 높이 1.45m 백색 대형 파시아(좌 65% '디자인 원 | 간판 현수막 실내사인물' + 우 35% 3개 청록 기하 도형 & 'one' + 좌측 모서리 랩!)
	local sU, sV, sW, sH = -1.65, 3.58, 7.75, 1.45
	Dress.box(F, "SignBox12", sU, sV, 0.13, sW, sH, 0.24, { color = WHITE })
	Dress.box(
		F,
		"SignTealStripe",
		sU,
		sV - sH * 0.5 + 0.09,
		0.26,
		sW + 0.04,
		0.08,
		0.04,
		tealLook,
		false
	)
	local designOneLbls: { Dress.Label } = {
		{
			text = "디자인 원",
			color = rgb(32, 36, 42),
			x = 0.28,
			y = 0.44,
			sx = 0.48,
			sy = 0.72,
			thick = 0.036,
		},
		{
			text = "|  간판 · 현수막 · 실내사인물",
			color = rgb(62, 74, 84),
			x = 0.74,
			y = 0.48,
			sx = 0.46,
			sy = 0.42,
			thick = 0.018,
		},
	}
	local designOneSign =
		Dress.sign(F, sU - 1.35, sV + 0.04, 0.265, 4.8, 1.15, nil, designOneLbls, {
			lit = true,
		})
	fitSignCanvas(designOneSign, 4.8, 1.15, designOneLbls, 128)
	-- 우측 35%(sU+1.15..sU+3.55): 청록 3D 기하 도형 3개(원·아치+'one'·C링)
	local ringBaseU = sU + 1.45
	local c1 =
		Dress.box(F, "OneCircleL", ringBaseU, sV + 0.06, 0.265, 0.035, 0.62, 0.62, tealLook, false)
	c1.Shape = Enum.PartType.Cylinder
	c1.CFrame = F.cf
		* CFrame.new(Vector3.new(ringBaseU, sV + 0.06, 0.265) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local archPieces: { BasePart } = {}
	local aR = 0.32
	for aIdx = 1, 6 do
		local am = (aIdx - 0.5) * math.pi / 6
		local seg = Dress.box(F, "OneArc", 0, 0, 0, 0.1, 0.22, 0.035, tealLook)
		seg.CFrame = F.cf
			* CFrame.new(
				Vector3.new(
					ringBaseU + 0.88 + aR * math.cos(am),
					sV + 0.04 + aR * math.sin(am),
					0.265
				) * SPM
			)
			* CFrame.Angles(0, 0, am)
		table.insert(archPieces, seg)
	end
	for aIdx = 1, 8 do
		local am = math.pi * 0.28 + (aIdx - 0.5) * (math.pi * 1.44) / 8
		local seg = Dress.box(F, "OneCRing", 0, 0, 0, 0.1, 0.22, 0.035, tealLook)
		seg.CFrame = F.cf
			* CFrame.new(
				Vector3.new(
					ringBaseU + 1.76 + aR * math.cos(am),
					sV + 0.06 + aR * math.sin(am),
					0.265
				) * SPM
			)
			* CFrame.Angles(0, 0, am)
		table.insert(archPieces, seg)
	end
	safeWeld(F, archPieces, "OneTealRings", tealLook, false, false)
	local oneLabel = Dress.sign(F, ringBaseU + 0.88, sV - 0.1, 0.27, 0.82, 0.34, nil, {
		{ text = "one", color = teal, sy = 0.84, thick = 0.028 },
	}, { lit = true })
	fitSignCanvas(oneLabel, 0.82, 0.34, { { text = "one", color = teal, sy = 0.84 } }, 104)

	-- 우측 틈새 벽(R, BodyBackR 1F 벽 구간 u_R >= -1.85 에 밀착!): 가스배관·계량기 + 실외기 2대 + 입구 '차량서행' 표지판 2개!
	gasMeterPipe(R, -1.55, 5.2, rgb(172, 176, 180), { wOff = 0.04, meterCount = 2 })
	acUnit(R, -0.45, 0.318, 0.04, { ground = true, scale = 0.82 })
	acUnit(R, 0.85, 0.318, 0.04, { ground = true, scale = 0.82 })
	for _, cw in { 0.45, 1.35 } do
		local baseT = Dress.box(
			F,
			"SlowTire",
			h + 0.12,
			0.11,
			cw,
			0.2,
			0.54,
			0.54,
			{ color = rgb(34, 36, 40) },
			false
		)
		baseT.Shape = Enum.PartType.Cylinder
		baseT.CFrame = F.cf
			* CFrame.new(Vector3.new(h + 0.12, 0.11, cw) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		local slowSign = Dress.sign(F, h + 0.12, 0.62, cw, 0.34, 0.72, WHITE, {
			{ text = "차\n량\n서\n행", color = rgb(188, 42, 38), sy = 0.88, thick = 0.02 },
		}, { lit = false })
		fitSignCanvas(
			slowSign,
			0.34,
			0.72,
			{ { text = "차\n량\n서\n행", color = rgb(188, 42, 38), sy = 0.88 } },
			180
		)
	end

	for _, v in { 5.45, 8.55 } do
		gridWindow(F, -1.45, v, 5.2, 1.45, { frame = frame, glass = glass, cols = 4 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(84, 86, 90))
	downpipe(F, -h + 0.16, TOP, rgb(118, 122, 126), { wOff = 0.04 })
end

-- 13 적갈색 풍화 벽돌 단층 주택(Park_254_2 남서 컷아웃 안, 모든 돌출 <= 0.35m 엄수!).
-- 전면 경사 박공 지붕(적갈색 기와 + 흰 소핏) + 14가닥 촘촘한 백색 방범창 + 우측 작은 창 + 갈색 선홈통 + TV 안테나.
-- 근거: y15peSk-XvkHxXhxqjVIQw(353°), PAIRS2/Gangnam4__강남4길_13.jpg
Gangnam4["강남4길 13"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, 1))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 3.15, 1.55
	-- 불타는 빨강(146,66,56) → 풍화된 깊은 갈적색 벽돌(102,58,50) + 하부 콘크리트 기초 띠
	local redBrick: Dress.Look = { color = rgb(102, 58, 50), family = "brick_red" }
	local roofLook: Dress.Look = { color = rgb(138, 66, 54), family = "roof_tile" }
	local whiteSoffit: Dress.Look = { color = rgb(232, 232, 228), family = "painted_concrete" }
	local frame, glass = rgb(228, 230, 232), rgb(48, 62, 72)

	Dress.mass(F, "BrickHouseCore", -h, h, 0, EAVE, 0, b.D, redBrick)
	for _, sf in { F, L, R, B } do
		Dress.box(sf, "BaseStrip", 0, 0.12, 0.02, sf.width, 0.24, 0.04, {
			color = rgb(172, 170, 164),
			family = "painted_concrete",
		})
	end
	-- PAIRS2_13.jpg 실측: 남면(F)이 박공 삼각면(좌측 낮고 우측으로 경사 상승) + 적갈색 점토기와 지붕 + 백색 처마 소핏(돌출 <= 0.35m!)
	Dress.gable(F, "GableF", EAVE, b.W, RISE, 0.2, redBrick)
	Dress.gable(B, "GableB", EAVE, b.W, RISE, 0.2, redBrick)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.35, roofLook)
	-- 남면 경사 백색 소핏 보드 + 점토기와 물결 처마 띠(돌출 0.34m)
	local gAng = math.atan2(RISE, h)
	local gLen = math.sqrt((h + 0.32) ^ 2 + RISE ^ 2)
	local sofPieces: { BasePart } = {}
	local tilePieces: { BasePart } = {}
	for _, sSign in { -1, 1 } do
		local sf = Dress.box(F, "WhiteSof", 0, 0, 0, gLen, 0.12, 0.34, whiteSoffit)
		sf.CFrame = F.cf
			* CFrame.new(Vector3.new(sSign * h * 0.5, EAVE + RISE * 0.5 - 0.08, 0.17) * SPM)
			* CFrame.Angles(0, 0, -sSign * gAng)
		table.insert(sofPieces, sf)
		for tIdx = 1, 12 do
			local frac = (tIdx - 0.5) / 12
			local tu = sSign * h * frac
			local tv = EAVE + RISE * (1 - frac) + 0.14
			local tl = Dress.box(F, "ClayTile", 0, 0, 0, 0.32, 0.11, 0.1, roofLook)
			tl.CFrame = F.cf
				* CFrame.new(Vector3.new(tu, tv, 0.29) * SPM)
				* CFrame.Angles(0, 0, -sSign * gAng)
			table.insert(tilePieces, tl)
		end
	end
	safeWeld(F, sofPieces, "WhiteGableSoffit", whiteSoffit, false, true)
	safeWeld(F, tilePieces, "ClayTileEaveEdge", roofLook, false, true)

	-- Sd_3lGj67kbVFHuaXVdwLA 실측 3창 리듬(좌 중간창 + 중앙 소형 상부창 + 우 넓은창, 모두 용접 백색 방범창 + 우측 코너 노란 가스입상관, 돌출 <= 0.35m!)
	gridWindow(F, -3.45, 1.68, 1.55, 1.22, { frame = frame, glass = glass, cols = 2 })
	gridWindow(F, -0.65, 2.02, 0.92, 0.72, { frame = frame, glass = glass, cols = 2 })
	gridWindow(F, 2.65, 1.68, 2.35, 1.32, { frame = frame, glass = glass, cols = 2 })
	local grilleLook: Dress.Look = { color = frame, material = METAL }
	local grPieces: { BasePart } = {}
	for _, gw in
		{
			{ u = -3.45, v = 1.68, su = 1.5, sv = 1.18, bars = 9 },
			{ u = -0.65, v = 2.02, su = 0.88, sv = 0.68, bars = 5 },
			{ u = 2.65, v = 1.68, su = 2.28, sv = 1.26, bars = 13 },
		}
	do
		table.insert(
			grPieces,
			Dress.box(F, "GrT", gw.u, gw.v + gw.sv * 0.5, 0.12, gw.su, 0.03, 0.03, grilleLook)
		)
		table.insert(
			grPieces,
			Dress.box(F, "GrB", gw.u, gw.v - gw.sv * 0.5, 0.12, gw.su, 0.03, 0.03, grilleLook)
		)
		for gIdx = 0, gw.bars do
			table.insert(
				grPieces,
				Dress.box(
					F,
					"GrBar",
					gw.u - gw.su * 0.48 + gw.su * 0.96 * gIdx / gw.bars,
					gw.v,
					0.12,
					0.02,
					gw.sv,
					0.02,
					grilleLook
				)
			)
		end
	end
	safeWeld(F, grPieces, "DenseWhiteGrille", grilleLook, false, false)
	gasMeterPipe(F, h - 0.32, 2.65, rgb(222, 186, 46), { wOff = 0.02, meterCount = 1 })

	-- 갈색 좌측 코너 선홈통 + 좌측 지붕 TV 안테나 마스트(PAIRS2_13.jpg 좌상단!)
	downpipe(F, -h + 0.12, EAVE, rgb(104, 68, 54), { wOff = 0.04 })
	local antLook: Dress.Look = { color = rgb(168, 172, 178), material = METAL }
	local antPieces: { BasePart } = {
		Dress.box(F, "AntMast", -4.2, EAVE + 1.4, -1.8, 0.05, 2.3, 0.05, antLook),
		Dress.box(F, "AntBoom", -4.2, EAVE + 2.35, -1.8, 1.35, 0.035, 0.035, antLook),
		Dress.box(F, "AntEl1", -4.6, EAVE + 2.35, -1.8, 0.03, 0.03, 0.85, antLook),
		Dress.box(F, "AntEl2", -3.8, EAVE + 2.35, -1.8, 0.03, 0.03, 0.65, antLook),
	}
	safeWeld(F, antPieces, "RoofTVAntenna", antLook, false, false)

	Dress.window(L, 0, 1.75, 1.8, 1.25, { frame = frame, glass = glass })
	Dress.window(R, 0, 1.75, 1.8, 1.25, { frame = frame, glass = glass })
	Dress.window(B, 0, 1.75, 2.0, 1.25, { frame = frame, glass = glass })
	flushPlate(F, -h + 0.55, 0.02, "13", 1.85)
end

-- 14 3층 필로티 빌라: 1.2m 광택 흑색 화강석 인방 + 음영 화강석 상부 + 곡선 장식 철제 꽃바구니 난간 + 녹색 에폭시 바닥·흰 주차선 + 노랑 기둥보호대·빨강 입상관·주차금지 스탠드(가짜 노랑 '임대' 제거!).
-- 근거: Sd_3lGj67kbVFHuaXVdwLA(173°) · y15peSk-XvkHxXhxqjVIQw(173°), PAIRS2/Gangnam4__강남4길_14.jpg
Gangnam4["강남4길 14"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, -1))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(148, 144, 142), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(42, 42, 46), family = "slate_stone" }
	local goldTrim: Dress.Look = { color = rgb(176, 148, 72), material = METAL }
	local frame, glass = rgb(48, 52, 58), rgb(52, 108, 158)

	-- 2~3층 본체(v=3.85..TOP) + 1.20m 광택 흑색 화강석 인방(v=2.65..3.85) + 상부 단차 코니스 + 하부 금색 띠!
	Dress.mass(F, "UpperBody", -h, h, 3.85, TOP, 0, b.D, stone)
	Dress.mass(F, "PilotiFascia", -h - 0.06, h + 0.06, 2.65, 3.85, -0.08, b.D, blackGranite)
	Dress.box(F, "FasciaCornice", 0, 3.9, 0.14, b.W + 0.24, 0.1, 0.26, blackGranite)
	Dress.box(F, "SoffitGoldTrim", 0, 2.66, 0.09, b.W + 0.1, 0.05, 0.06, goldTrim)

	-- 녹색 에폭시 필로티 바닥 + 흰 주차 구획선 4줄 + 후면 금색 프레임 유리 로비문
	Dress.box(F, "GreenFloor", 0, 0.04, -b.D * 0.5, b.W - 0.1, 0.08, b.D - 0.1, {
		color = rgb(44, 110, 68),
		family = "painted_concrete",
	}, true)
	local linePieces: { BasePart } = {}
	for _, lu in { -h + 0.18, -h + 2.02, -h + 2.7, 0.25, 2.75, h - 0.2 } do
		table.insert(
			linePieces,
			Dress.box(F, "BayLine", lu, 0.086, -2.8, 0.11, 0.015, 5.4, { color = WHITE })
		)
	end
	safeWeld(F, linePieces, "PilotiWhiteLines", { color = WHITE }, false, false)

	-- 필로티 기둥(좌측 주차칸 -h..-h+2.0 개방 유지: 좌기둥 -h+2.35, 우기둥 h-0.38) + 금색 모서리 몰딩
	local colL = -h + 2.35
	for _, du in { colL, h - 0.38 } do
		Dress.box(F, "PilotiPier", du, 1.33, -0.42, 0.54, 2.66, 0.54, blackGranite, true)
		Dress.box(F, "PierGoldL", du - 0.26, 1.33, -0.15, 0.04, 2.64, 0.04, goldTrim, false)
		Dress.box(F, "PierGoldR", du + 0.26, 1.33, -0.15, 0.04, 2.64, 0.04, goldTrim, false)
	end
	Dress.mass(F, "LobbyBack", -h + 0.3, h - 0.3, 0, 2.66, b.D - 2.6, b.D, stone)
	Dress.box(F, "LobbyGoldDoor", -0.6, 1.24, -(b.D - 2.62), 1.65, 2.35, 0.08, goldTrim)
	Dress.box(F, "LobbyGlassWarm", -0.6, 1.24, -(b.D - 2.57), 1.48, 2.18, 0.04, {
		color = rgb(146, 108, 62),
		reflect = 0.12,
	})

	-- 좌기둥 전면 좌측 노랑 기둥보호대(h=1.18m) + 빨강 배관 입상관(기둥 전면 -0.15 밀착!) & 상단 전방 가지관 + 우측 번호판 14!
	Dress.box(F, "YellowColGuard", colL - 0.1, 0.62, -0.06, 0.22, 1.18, 0.18, {
		color = rgb(232, 194, 34),
		material = Enum.Material.SmoothPlastic,
	}, false)
	local redPipeLook: Dress.Look = { color = rgb(168, 52, 48), material = METAL }
	local rpPieces: { BasePart } = {
		Dress.box(F, "RpVert", colL - 0.12, 1.38, -0.09, 0.075, 2.68, 0.075, redPipeLook),
		Dress.box(F, "RpElbow", colL - 0.12, 2.68, 0.015, 0.085, 0.085, 0.26, redPipeLook),
		Dress.box(F, "RpBranch", colL - 1.22, 2.68, 0.12, 2.25, 0.065, 0.065, redPipeLook),
	}
	safeWeld(F, rpPieces, "RedFirePipeRiser", redPipeLook, false, true)
	local npBase = Dress.box(F, "NoParkBase", -h + 1.18, 0.22, -0.35, 0.44, 0.34, 0.34, {
		color = rgb(206, 62, 46),
		material = Enum.Material.SmoothPlastic,
	}, false)
	npBase.Shape = Enum.PartType.Cylinder
	npBase.CFrame = F.cf
		* CFrame.new(Vector3.new(-h + 1.18, 0.22, -0.35) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local npSign = Dress.sign(F, -h + 1.18, 0.62, -0.35, 0.36, 0.36, WHITE, {
		{ text = "주차금지", color = rgb(188, 36, 36), sy = 0.72, thick = 0.015 },
	}, { lit = false })
	fitSignCanvas(
		npSign,
		0.36,
		0.36,
		{ { text = "주차금지", color = rgb(188, 36, 36), sy = 0.72 } },
		104
	)
	flushPlate(F, colL + 0.1, -0.15, "14", 1.85)

	-- 2~3층 창 + 볼록한 곡선 장식 검정 철제 꽃바구니 난간(PAIRS2_14.jpg 상단 핵심 디테일!)
	local ironLook: Dress.Look = { color = rgb(28, 30, 34), material = METAL }
	for _, v in { 5.4, 8.45 } do
		Dress.window(F, -1.55, v, 2.25, 1.45, { frame = frame, glass = glass, cols = 2 })
		local bPieces: { BasePart } = {
			Dress.box(F, "BkTop", -1.55, v - 0.14, 0.24, 2.48, 0.045, 0.045, ironLook),
			Dress.box(F, "BkBot", -1.55, v - 0.74, 0.16, 2.42, 0.045, 0.045, ironLook),
			Dress.box(F, "BkBelly", -1.55, v - 0.44, 0.29, 2.52, 0.04, 0.04, ironLook),
			Dress.box(F, "BkSideL", -1.55 - 1.24, v - 0.44, 0.14, 0.04, 0.62, 0.28, ironLook),
			Dress.box(F, "BkSideR", -1.55 + 1.24, v - 0.44, 0.14, 0.04, 0.62, 0.28, ironLook),
		}
		for i = 0, 8 do
			local bu = -1.55 - 1.12 + 2.24 * i / 8
			table.insert(
				bPieces,
				Dress.box(F, "BkBar", bu, v - 0.44, 0.25, 0.025, 0.6, 0.04, ironLook)
			)
		end
		safeWeld(F, bPieces, "CurvedIronBasket", ironLook, false, true)
		Dress.window(F, 2.35, v, 1.35, 1.15, { frame = frame, glass = glass, cols = 1 })
	end
	Dress.parapet(b, TOP, 0.42, stone, rgb(64, 66, 70))
	downpipe(F, h - 0.16, TOP, rgb(86, 90, 94), { wOff = 0.0, vBot = 3.98 })
	downpipe(F, h - 0.22, 2.64, rgb(86, 90, 94), { wOff = -0.15 })
end

-- 16 Repit 레삐 미용재료: 좌측(동,-u) 가로목재 필라스터·실제 후퇴 금색 유리 계단문 + 1.2m 광택 흑색 화강석 인방 + 3칸 은색 알루미늄 쇼윈도(백색 불투명 필름 + 전폭 연속 로얄블루 띠 + Repit 레삐) + 전폭 화강석 계단.
-- 근거: MZalrQbcbD4wQoZLuFtyNw(173°), PAIRS2/Gangnam4__강남4길_16.jpg
Gangnam4["강남4길 16"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.2
	local stone: Dress.Look = { color = rgb(144, 140, 138), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(38, 38, 42), family = "slate_stone" }
	local woodLook: Dress.Look = { color = rgb(156, 108, 72), family = "wood_slat" }
	local frame, glass = rgb(48, 52, 58), rgb(62, 98, 122)

	Dress.mass(F, "Body1F", -h, h, 0, 3.75, 0, b.D, blackGranite)
	Dress.mass(F, "Body2F", -h, h, 3.75, TOP, 0, b.D, stone)

	-- 좌측(동, -h..-h+1.95): 가로 판재 캐러멜 목재 기둥 + 실제 후퇴 금색 프레임 유리 계단 출입문 + 2층 2단 갈색 창 + 번호판 16!
	local split = -h + 1.95
	local woodM = (-h + split) * 0.5
	Dress.box(F, "WoodStair", woodM, TOP * 0.5, 0.07, 1.95, TOP, 0.14, woodLook)
	-- 후퇴 계단 출입문(v=0..2.35, 금색 프레임 + 어두운 유리)
	Dress.box(F, "StairDoorGold", woodM - 0.12, 1.18, 0.15, 1.26, 2.34, 0.05, {
		color = rgb(168, 136, 62),
		material = METAL,
	})
	Dress.box(F, "StairDoorGlass", woodM - 0.12, 1.18, 0.168, 1.12, 2.18, 0.03, {
		color = rgb(34, 38, 42),
		reflect = 0.16,
	})
	Dress.window(F, woodM - 0.1, 5.18, 1.38, 2.15, {
		frame = rgb(78, 52, 42),
		glass = glass,
		cols = 1,
		rows = 2,
		w = 0.14,
	})
	flushPlate(F, split - 0.22, 0.14, "16", 1.85)

	-- 1층 3칸 브러시드 실버 알루미늄 점포 전면(좌 와이드 | 중 양개 유리문·크롬 손잡이 | 우 와이드) + 상부 투명 채광창 + 전폭 로얄블루 수평 띠!
	local sf0, sf1 = split + 0.22, h - 0.22
	local sfW = sf1 - sf0
	local bayW = sfW / 3
	local silverFrame = rgb(182, 186, 192)
	glazing(F, sf0, sf1, 0.22, 2.52, 3, silverFrame, rgb(44, 52, 58), true)
	-- 중앙 양개 유리문(크롬 세로 손잡이 + 프레임)
	local midBayU = sf0 + bayW * 1.5
	doorDetail(F, midBayU, {
		width = bayW - 0.12,
		height = 2.12,
		wOff = 0.15,
		frameCol = silverFrame,
		handleCol = rgb(216, 220, 226),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	-- 3칸 전체 중하부 백색 반투명 필름(좌측은 멀리언 안쪽 w=0.155, 중앙은 DoorLeaf 0.17 앞 w=0.18!) + 전폭 연속 로얄블루 수평선(w=0.215!)
	local leftBayU = sf0 + bayW * 0.5
	local rightBayU = sf0 + bayW * 2.5
	windowSticker(F, leftBayU, 1.66, 0.155, bayW - 0.14, 1.02, rgb(212, 220, 224), {
		{
			text = "Repit 레삐\n미용재료",
			color = rgb(36, 44, 58),
			y = 0.36,
			sy = 0.56,
			thick = 0.018,
		},
		{ text = "영업사원 모집", color = rgb(32, 42, 56), y = 0.82, sy = 0.24 },
	}, { lit = false, canvasH = 128 })
	Dress.box(F, "MidFrostFilm", midBayU, 1.52, 0.18, bayW - 0.16, 1.18, 0.015, {
		color = rgb(198, 208, 212),
	}, false)
	Dress.box(F, "RightFrostLower", rightBayU, 0.68, 0.155, bayW - 0.14, 0.86, 0.015, {
		color = rgb(156, 162, 166),
	}, false)
	-- 중앙 양개문 위 2개의 선명한 백색 'Repit 레삐' 명판
	for _, du in { midBayU - bayW * 0.24, midBayU + bayW * 0.24 } do
		windowSticker(F, du, 1.54, 0.18, bayW * 0.38, 0.28, rgb(236, 238, 240), {
			{ text = "Repit 레삐", color = rgb(44, 54, 68), sy = 0.72 },
		}, { lit = false, solidGlass = true, canvasH = 104 })
	end
	-- 전폭 연속 로얄블루 수평선(DhStile 0.2025 앞 w=0.215 에서 3칸 매끄럽게 통과!)
	Dress.box(F, "RepitBlueLine", (sf0 + sf1) * 0.5, 1.08, 0.215, sfW - 0.08, 0.085, 0.02, {
		color = rgb(24, 92, 188),
		material = METAL,
	}, false)

	-- 전폭 화강석 진입 계단(w=0..0.55m, h=0.22m, CanCollide=false)
	Dress.box(F, "GraniteEntryStep", (sf0 + sf1) * 0.5, 0.11, 0.275, sfW + 0.45, 0.22, 0.55, {
		color = rgb(162, 158, 154),
		family = "granite_panel",
	}, false)

	-- 2층 3칸 창 + 우측 프레임에 담긴 따뜻한 목재 세로 루버
	Dress.window(F, 0.2, 5.35, 4.1, 1.45, { frame = frame, glass = glass, cols = 3 })
	Dress.box(F, "WoodAccentFrame", 3.9, 5.35, 0.04, 2.05, 2.22, 0.08, {
		color = rgb(48, 38, 34),
		material = METAL,
	})
	local slats: { BasePart } = {}
	for i = 0, 6 do
		table.insert(
			slats,
			Dress.box(F, "Slat", 3.06 + i * 0.28, 5.35, 0.09, 0.14, 2.08, 0.08, woodLook)
		)
	end
	safeWeld(F, slats, "WoodAccent", woodLook, false, true)
	Dress.parapet(b, TOP, 0.4, stone, rgb(56, 58, 62))
	downpipe(F, h - 0.14, TOP, rgb(86, 90, 94), { wOff = 0.04 })
end

-- 18 올드림: 45° 사선 스탠딩심 돌출 회색 징크 박스 + 줄눈 코발트블루 띠 & 우측 블루 날개 + 좌측 옐로우 날개 + 흰 띠 흑색 필로티 기둥 + 콘크리트 흰 주차선 + 검정 후벽 직접 부착 은색 3D '올 드 림'!
-- 근거: _seLC6ykpN39x4F3GiFgQQ(173°), PAIRS2/Gangnam4__강남4길_18.jpg
Gangnam4["강남4길 18"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local upperGray: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local pierDark: Dress.Look = { color = rgb(54, 56, 60), family = "slate_stone" }
	local bandLight: Dress.Look = { color = rgb(186, 188, 190), family = "granite_panel" }
	local zinc: Dress.Look = { color = rgb(116, 120, 124), family = "metal_panel" }
	local zincSeam: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	local blueAcc: Dress.Look = { color = rgb(22, 108, 206), material = METAL }
	local yellowAcc: Dress.Look = { color = rgb(224, 186, 36), material = METAL }

	Dress.mass(F, "UpperBody", -h, h, 3.2, TOP, 0, b.D, upperGray)
	-- 1층 필로티: 콘크리트 바닥 + 흰 주차 구획선 3줄 + 고무 스토퍼 2개 + 배수 그레이팅 + 흰 띠 두른 흑색 기둥!
	Dress.box(F, "PilotiFloor18", 0, 0.03, -1.8, b.W - 0.1, 0.06, 3.6, {
		color = rgb(156, 152, 146),
		family = "painted_concrete",
	}, true)
	local bayPieces: { BasePart } = {
		Dress.box(F, "BayFrontL", -1.9, 0.068, -0.06, 3.4, 0.015, 0.11, { color = WHITE }),
		Dress.box(F, "BayFrontR", 2.4, 0.068, -0.06, 3.2, 0.015, 0.11, { color = WHITE }),
	}
	for _, lu in { -1.85, 2.05, 4.3 } do
		table.insert(
			bayPieces,
			Dress.box(F, "BayRun", lu, 0.068, -1.75, 0.11, 0.015, 3.4, { color = WHITE })
		)
	end
	safeWeld(F, bayPieces, "PilotiBayLines18", { color = WHITE }, false, false)
	for _, su in { -0.42, 0.42 } do
		Dress.box(
			F,
			"WheelStop18",
			su,
			0.1,
			-2.85,
			0.45,
			0.1,
			0.14,
			{ color = rgb(36, 38, 42) },
			false
		)
	end
	Dress.box(F, "DrainGrate18", 3.35, 0.065, -0.55, 0.42, 0.02, 0.42, {
		color = rgb(62, 66, 70),
		material = METAL,
	}, false)

	for _, du in { -h + 0.45, -1.85, 2.05, h - 0.45 } do
		Dress.box(F, "PilotiPier", du, 1.6, -0.52, 0.5, 3.2, 0.5, pierDark, true)
		Dress.box(F, "PierWhiteBand", du, 1.2, -0.52, 0.52, 0.3, 0.52, bandLight, false)
	end
	flushPlate(F, -1.85, -0.25, "18", 2.35)
	local np18 = Dress.sign(F, 2.05, 1.88, -0.25, 0.42, 0.18, WHITE, {
		{ text = "주차금지", color = rgb(164, 42, 42), sy = 0.78 },
	}, { lit = false })
	fitSignCanvas(
		np18,
		0.42,
		0.18,
		{ { text = "주차금지", color = rgb(164, 42, 42), sy = 0.78 } },
		104
	)

	-- 매트 블랙 후벽 + 벽면 직접 부착 대형 은색 3D 글자 '올   드   림' + 우측 스텐 우편함 열!
	Dress.mass(F, "LobbyCore", -h + 0.4, h - 0.4, 0, 3.2, 3.6, b.D, { color = rgb(24, 26, 28) })
	local oldrim = Dress.sign(F, 0.1, 2.48, -3.56, 4.4, 0.68, nil, {
		{ text = "올   드   림", color = rgb(216, 220, 226), sy = 0.8, thick = 0.032 },
	}, { lit = true })
	fitSignCanvas(oldrim, 4.4, 0.68, { { text = "올   드   림", color = WHITE, sy = 0.8 } }, 112)
	local mbPieces: { BasePart } = {}
	for mIdx = 0, 3 do
		table.insert(
			mbPieces,
			Dress.box(F, "MailRow", 1.75, 1.25 + mIdx * 0.28, -3.52, 0.34, 0.22, 0.12, {
				color = rgb(186, 190, 196),
				material = METAL,
			})
		)
	end
	safeWeld(
		F,
		mbPieces,
		"LobbyMailboxes18",
		{ color = rgb(186, 190, 196), material = METAL },
		false,
		false
	)

	-- 줄눈 코발트블루 패널 띠(v=3.25..3.95, w=+0.58) + 우측 블루 수직 날개 + 좌측 밝은 노랑 수직 날개
	Dress.box(F, "BlueRibbon", 0, 3.6, 0.29, b.W + 0.18, 0.7, 0.58, blueAcc)
	wallJoints(F, -h, h, 3.26, 3.94, 0, 1.22, rgb(16, 72, 148), 0.59)
	Dress.box(F, "BlueWingR", h - 0.52, 5.85, 0.3, 1.04, 4.3, 0.58, blueAcc)
	wallJoints(F, h - 1.02, h, 3.95, 7.95, 1.05, 0, rgb(16, 72, 148), 0.6, { noVert = true })
	Dress.box(F, "YellowWingL", -h + 0.52, 5.975, 0.3, 1.04, 4.05, 0.58, yellowAcc)
	wallJoints(F, -h, -h + 1.02, 3.95, 7.95, 1.05, 0, rgb(172, 142, 24), 0.6, { noVert = true })

	-- 돌출 45° 사선 스탠딩심 회색 징크 박스(v=4.2..7.6, w=0..+0.88, 어두운 하면 소핏 + 깔끔하게 클리핑된 사선 리브!)
	local zW, zH = b.W - 2.3, 3.4
	local zV0, zV1 = 4.2, 7.6
	Dress.box(F, "ZincVolume", 0, (zV0 + zV1) * 0.5, 0.44, zW, zH, 0.88, zinc)
	Dress.box(
		F,
		"ZincSoffitDark",
		0,
		zV0 - 0.04,
		0.44,
		zW - 0.04,
		0.08,
		0.84,
		{ color = rgb(42, 46, 50) }
	)
	local diagPieces: { BasePart } = {}
	local halfZW, halfZH = zW * 0.5 - 0.08, zH * 0.5 - 0.08
	local zMidV = (zV0 + zV1) * 0.5
	local k = -halfZW - halfZH + 0.35
	while k < halfZW + halfZH - 0.2 do
		-- 사선 u + (v - zMidV) = k 를 박스 [-halfZW..halfZW] x [-halfZH..halfZH] 내부로 정확히 클리핑!
		local tMin = math.max(-halfZW, k - halfZH)
		local tMax = math.min(halfZW, k + halfZH)
		if tMax - tMin > 0.25 then
			local uMid = (tMin + tMax) * 0.5
			local vMid = zMidV + k - uMid
			local segLen = (tMax - tMin) * math.sqrt(2)
			local rib = Dress.box(F, "ZnDiag", 0, 0, 0, 0.055, segLen, 0.06, zincSeam)
			rib.CFrame = F.cf
				* CFrame.new(Vector3.new(uMid, vMid, 0.9) * SPM)
				* CFrame.Angles(0, 0, math.pi * 0.25)
			table.insert(diagPieces, rib)
		end
		k += 0.62
	end
	safeWeld(F, diagPieces, "ZincDiagonalSeams", zincSeam, false, false)

	Dress.window(F, -2.1, 8.75, 2.4, 1.4, { frame = INK, glass = rgb(58, 88, 114), cols = 2 })
	Dress.window(F, 2.1, 8.75, 2.4, 1.4, { frame = INK, glass = rgb(58, 88, 114), cols = 2 })
	Dress.parapet(b, TOP, 0.42, upperGray, rgb(52, 54, 58))
end

-- 20 쟈스민 / 네일어때 · Léon PUB & BAR (ShopFloor 보존 door=-2.8 on E!):
-- 북쪽(강남4길): 적층 대형 거친 분홍 파쇄석 블록 + 얇은 흑갈색 화강석 띠('쟈 스 민') + 후퇴 광택 금색 유리 이중문 + 좌측 모서리 상가창 + 2~3층 흰 가로바 청색 띠창!
-- 동쪽(교차 골목, b.front): '네일어때'(통과 출입문) + 'Léon PUB & BAR' + 짙은 녹색 어닝 + 백색 창틀.
-- 근거: _W4DHfPauh8qIaYocnMXMA(173°) · rcHduw_d8QwwwlediDrbag(263°), PAIRS2/Gangnam4__강남4길_20.jpg
Gangnam4["강남4길 20"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- b.front (동쪽 교차 골목, 폭 12.5m)
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local nh, eh, TOP = N.width / 2, E.width / 2, 10.4
	local stone: Dress.Look = { color = rgb(154, 148, 146), family = "granite_panel" }
	local roughPink: Dress.Look = { color = rgb(174, 134, 122), family = "concrete_warm" }
	local darkBand: Dress.Look = { color = rgb(46, 44, 46), family = "slate_stone" }
	local goldBrass: Dress.Look = { color = rgb(192, 158, 66), material = METAL }
	local frame, glass = rgb(238, 240, 242), rgb(52, 104, 154)
	local door = b.doorU or -2.8
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(N, "UpperBody", -nh, nh, 3.4, TOP, 0, E.width, stone)
	if E == b.front then
		Dress.wall(E, "East1F", -eh, eh, 0, 3.4, 0.14, stone, {
			{ u0 = r0 + 0.3, u1 = door - 0.95, v0 = 0.1, v1 = 2.45 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = -0.35, v0 = 0.1, v1 = 2.45 },
			{ u0 = 0.25, u1 = eh - 1.4, v0 = 0.1, v1 = 2.45 },
		})
		addFrontColliders(E, r0, r1, door, 2.52, stone)
		glazing(E, r0 + 0.3, door - 0.95, 0.1, 2.45, 1, frame, rgb(186, 194, 196), false)
		glazing(E, door + 0.95, -0.35, 0.1, 2.45, 1, frame, rgb(186, 194, 196), false)
		glazing(E, 0.25, eh - 1.4, 0.1, 2.45, 2, INK, rgb(34, 38, 42), false)
		doorDetail(E, door, {
			width = 1.85,
			height = 2.44,
			wOff = 0.15,
			frameCol = frame,
			walkable = true,
			stepH = 0,
			noMat = true,
		})
	else
		Dress.wall(E, "East1F", -eh, eh, 0, 3.4, 0.14, stone)
		glazing(E, -eh + 0.5, -0.35, 0.1, 2.45, 2, frame, rgb(186, 194, 196), true)
		glazing(E, 0.25, eh - 1.4, 0.1, 2.45, 2, INK, rgb(34, 38, 42), true)
	end
	for _, f in { N, W, S } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 북쪽 면(N, 강남4길): 대형 적층 분홍 파쇄석 블록 6단 + 교차 흑갈색 화강석 띠('쟈 스 민') + 후퇴 금색 유리 이중문!
	local pU = 0.3
	local pinkPieces: { BasePart } = {}
	local darkPieces: { BasePart } = {}
	for cIdx = 0, 5 do
		local cv = 0.24 + cIdx * 0.56
		if cIdx < 4 then
			-- 좌·우 거친 분홍 블록 기둥(중간 개구부 폭 2.15m 비워 진짜 후퇴 문 형성!)
			table.insert(
				pinkPieces,
				Dress.box(N, "PkL", pU - 1.38, cv, 0.28, 0.62, 0.42, 0.38, roughPink)
			)
			table.insert(
				pinkPieces,
				Dress.box(N, "PkR", pU + 1.38, cv, 0.28, 0.62, 0.42, 0.38, roughPink)
			)
			table.insert(
				darkPieces,
				Dress.box(N, "DkL", pU - 1.38, cv + 0.28, 0.26, 0.6, 0.14, 0.34, darkBand)
			)
			table.insert(
				darkPieces,
				Dress.box(N, "DkR", pU + 1.38, cv + 0.28, 0.26, 0.6, 0.14, 0.34, darkBand)
			)
		else
			-- 상부 인방(전폭 3.38m 분홍 블록 + 흑갈색 띠)
			table.insert(pinkPieces, Dress.box(N, "PkH", pU, cv, 0.28, 3.38, 0.42, 0.38, roughPink))
			table.insert(
				darkPieces,
				Dress.box(N, "DkH", pU, cv + 0.28, 0.26, 3.36, 0.14, 0.34, darkBand)
			)
		end
	end
	-- '쟈 스 민' 흑갈색 중앙 띠판(v=2.86)
	table.insert(
		darkPieces,
		Dress.box(N, "JasmineLintel", pU, 2.86, 0.32, 1.72, 0.48, 0.32, darkBand)
	)
	safeWeld(N, pinkPieces, "JasmineSplitBlocks", roughPink, true, true)
	safeWeld(N, darkPieces, "JasmineDarkBands", darkBand, true, true)

	local jasSign = Dress.sign(N, pU, 2.86, 0.49, 1.62, 0.44, nil, {
		{ text = "쟈 스 민", color = rgb(236, 224, 198), sy = 0.78, thick = 0.024 },
	}, { lit = true })
	fitSignCanvas(jasSign, 1.62, 0.44, { { text = "쟈 스 민", color = WHITE, sy = 0.78 } }, 104)

	-- 후퇴(w=0.14, 포티코 0.47 대비 33cm 후퇴!) 광택 금색 프레임 유리 이중 로비문(PkH 하단 v=2.27 아래 깔끔 정렬!) + 인터폰 + 회색 석재 문턱
	Dress.box(N, "GoldDoorBack", pU, 1.15, 0.12, 2.12, 2.22, 0.04, { color = rgb(24, 26, 28) })
	local gdGlass = Dress.box(N, "GoldDoorGlass", pU, 1.14, 0.17, 1.98, 2.14, 0.03, {
		color = rgb(44, 52, 56),
		reflect = 0.22,
	})
	gdGlass.Transparency = 0.35
	local gdPieces: { BasePart } = {
		Dress.box(N, "GdTop", pU, 2.22, 0.19, 2.1, 0.08, 0.07, goldBrass),
		Dress.box(N, "GdBot", pU, 0.09, 0.19, 2.1, 0.08, 0.07, goldBrass),
		Dress.box(N, "GdL", pU - 1.01, 1.155, 0.19, 0.09, 2.21, 0.07, goldBrass),
		Dress.box(N, "GdR", pU + 1.01, 1.155, 0.19, 0.09, 2.21, 0.07, goldBrass),
		Dress.box(N, "GdMid", pU, 1.155, 0.19, 0.08, 2.18, 0.07, goldBrass),
		Dress.box(N, "GdBarL", pU - 0.14, 1.08, 0.24, 0.03, 0.54, 0.04, goldBrass),
		Dress.box(N, "GdBarR", pU + 0.14, 1.08, 0.24, 0.03, 0.54, 0.04, goldBrass),
	}
	safeWeld(N, gdPieces, "GoldLobbyDoorFrame", goldBrass, false, true)
	Dress.box(N, "Intercom20", pU - 0.86, 1.32, 0.22, 0.14, 0.22, 0.04, {
		color = rgb(196, 200, 204),
		material = METAL,
	}, false)
	Dress.box(N, "LobbyStep20", pU, 0.05, 0.36, 2.28, 0.1, 0.52, {
		color = rgb(154, 150, 146),
		family = "granite_panel",
	}, false)
	wallUtils(N, { wOff = 0.44, cctv = { u = pU - 1.52, v = 2.68, yaw = 22 } })
	flushPlate(N, -1.65, 0.12, "20", 1.85)

	-- 북면 좌측(-nh+0.35..-1.85) 모서리 상가창(PAIRS2_20.jpg 좌측 실측: 하부 화강석 + 다크 유리 + 상부 백색 미닫이 채광창!)
	Dress.box(N, "CornerWainscotN", (-nh + 0.35 - 1.85) * 0.5, 0.34, 0.14, nh - 2.2, 0.68, 0.08, {
		color = rgb(138, 134, 132),
		family = "granite_panel",
	})
	glazing(N, -nh + 0.35, -1.85, 0.68, 2.65, 2, rgb(176, 180, 184), rgb(44, 56, 64), true)
	Dress.box(N, "CornerTransomW", (-nh + 0.35 - 1.85) * 0.5, 2.38, 0.18, nh - 2.35, 0.52, 0.05, {
		color = WHITE,
		material = METAL,
	}, false)
	Dress.box(
		N,
		"CornerTransomGlass",
		(-nh + 0.35 - 1.85) * 0.5,
		2.38,
		0.205,
		nh - 2.55,
		0.38,
		0.02,
		{
			color = rgb(48, 62, 72),
		},
		false
	)

	-- 북면 2~3층 청색 띠창 + 선명한 흰 가로바 & 돌출 석재 창대(PAIRS2_20.jpg 상단!)
	for _, v in { 5.2, 8.4 } do
		Dress.window(N, pU, v, 2.68, 1.55, { frame = INK, glass = glass, cols = 2 })
		Dress.box(N, "WinWhiteBarN", pU, v + 0.24, 0.14, 2.64, 0.075, 0.06, {
			color = WHITE,
			material = METAL,
		}, false)
		Dress.box(N, "WinSillN", pU, v - 0.82, 0.14, 2.82, 0.12, 0.18, {
			color = rgb(196, 194, 190),
			family = "granite_panel",
		}, false)
	end

	-- 동쪽 면(E, 교차 골목): '네일어때' + 'Léon PUB & BAR' + 짙은 녹색 리브 어닝 + 백색 창틀·후드 + 분할 선홈통
	signBox(E, (-eh + 0.15) / 2, 2.88, 0.14, eh - 0.9, 0.68, rgb(212, 214, 218), WHITE, {
		{ text = "네일어때", color = INK, sy = 0.78, thick = 0.032 },
	}, { depth = 0.14, canvasH = 112 })
	ribbedAwning(
		E,
		(0.25 + eh - 1.4) / 2,
		2.75,
		eh - 1.6,
		0.76,
		0.3,
		rgb(28, 78, 54),
		rgb(22, 54, 40)
	)
	signBox(
		E,
		(0.25 + eh - 1.4) / 2,
		3.16,
		0.14,
		eh - 1.8,
		0.62,
		rgb(32, 34, 38),
		rgb(42, 44, 48),
		{
			{ text = "Léon", color = WHITE, y = 0.34, sy = 0.52, thick = 0.025 },
			{ text = "PUB &amp; BAR", color = rgb(214, 216, 218), y = 0.78, sy = 0.28 },
		},
		{ depth = 0.14, canvasH = 112 }
	)
	for _, v in { 5.25, 8.45 } do
		Dress.window(E, -2.6, v, 2.6, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(E, 1.8, v, 3.2, 1.4, { frame = frame, glass = glass, cols = 3 })
	end
	downpipe(E, eh - 0.18, 3.4, rgb(124, 128, 132), { wOff = 0.14 })
	downpipe(E, eh - 0.18, TOP, rgb(124, 128, 132), { wOff = 0.0, vBot = 3.55 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(74, 76, 80))
end

-- ============================================================================
-- Batch 2 (강남4길 25~40) 전용 보조 헬퍼 (L2652 이하 머지 안전 경계 유지)
-- ============================================================================

-- 전면 후퇴 필로티/주차 포어코트가 있는 실내 점포(27·29):
--   * Entrance* 를 -recessD 만큼 뒤로 이동, w=0 의 StorefrontCollider_* 제거,
--   * 후퇴 구간(w = -recessD..0) 실내 소품 정리, 후퇴선(w = -recessD)에 문 폭(±0.95m) 개방 충돌체 배치.
-- 반환: ShopFloor 상면 높이(m), 후퇴 기준 Face(w=0 이 후퇴 점포선).
local function recessShopFrontB2(
	model: Model,
	f: Dress.Face,
	recessD: number,
	uMin: number,
	uMax: number,
	doorU: number,
	colLook: Dress.Look
): (number, Dress.Face)
	local floorTop = 0.08
	local sf = model:FindFirstChild("ShopFloor")
	if sf and sf:IsA("BasePart") then
		floorTop =
			math.clamp(((sf.Position.Y + sf.Size.Y * 0.5) - f.cf.Position.Y) / SPM, 0.02, 0.22)
	end

	for _, d in model:GetDescendants() do
		if d:IsDescendantOf(f.parent) or not d:IsA("BasePart") then
			continue
		end
		if string.find(d.Name, "^Entrance") then
			local rel = f.cf:ToObjectSpace(d.CFrame)
			d.CFrame = f.cf * (CFrame.new(0, 0, -recessD * SPM) * rel)
			continue
		end
		if string.find(d.Name, "^StorefrontCollider") then
			d:Destroy()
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
		local rel = f.cf:ToObjectSpace(d.CFrame)
		local pos = rel.Position / SPM
		local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
		local hy = (math.abs(rx.Y) * sx + math.abs(ry.Y) * sy + math.abs(rz.Y) * sz) / SPM
		local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
		if
			pos.X + hx > uMin - 0.15
			and pos.X - hx < uMax + 0.15
			and pos.Z + hz > -recessD - 0.55
			and pos.Z - hz < 0.35
			and pos.Y - hy < 3.15
		then
			d:Destroy()
		end
	end

	local recFace: Dress.Face = {
		cf = f.cf * CFrame.new(0, 0, -recessD * SPM),
		width = f.width,
		parent = f.parent,
	}
	addFrontColliders(recFace, uMin, uMax, doorU, 2.52, colLook)
	return floorTop, recFace
end

-- 반원 곡면 어닝(25 우측 출입문·30 천년전통찻집 전면): CFrame.Angles(-am, 0, 0)으로 정확한 곡면 법선 유지
local function barrelAwningB2(
	f: Dress.Face,
	u: number,
	vTop: number,
	su: number,
	out: number,
	drop: number,
	fabricCol: Color3,
	ribCol: Color3,
	opts: {
		valanceH: number?,
		trans: number?,
		ribStep: number?,
	}?
)
	local segs = 6
	local valH = (opts and opts.valanceH) or 0.16
	local fabLook: Dress.Look = { color = fabricCol, material = Enum.Material.Fabric }
	local ribLook: Dress.Look = { color = ribCol, material = METAL }
	local fabPieces: { BasePart } = {}
	local ribPieces: { BasePart } = {}

	for idx = 0, segs - 1 do
		local a0 = (math.pi * 0.5) * idx / segs
		local a1 = (math.pi * 0.5) * (idx + 1) / segs
		local am = (a0 + a1) * 0.5
		local y0, z0 = vTop - drop + drop * math.sin(a0), out * math.cos(a0)
		local y1, z1 = vTop - drop + drop * math.sin(a1), out * math.cos(a1)
		local chord = math.sqrt((y1 - y0) ^ 2 + (z1 - z0) ^ 2) + 0.025
		local py, pz = (y0 + y1) * 0.5, (z0 + z1) * 0.5
		local seg = Dress.box(f, "BaSeg", u, py, pz, su, chord, 0.04, fabLook)
		seg.CFrame = f.cf * CFrame.new(Vector3.new(u, py, pz) * SPM) * CFrame.Angles(-am, 0, 0)
		table.insert(fabPieces, seg)
	end
	if valH > 0.02 then
		table.insert(
			fabPieces,
			Dress.box(f, "BaVal", u, vTop - drop - valH * 0.5, out + 0.005, su, valH, 0.03, fabLook)
		)
	end
	local awningPart = safeWeld(f, fabPieces, "BarrelAwning", fabLook, false, true)
	if awningPart and opts and opts.trans then
		awningPart.Transparency = opts.trans
	end

	local ribStep = (opts and opts.ribStep) or 0.95
	local ribCount = math.clamp(math.floor(su / ribStep) + 1, 2, 12)
	table.insert(
		ribPieces,
		Dress.box(f, "BaWallBar", u, vTop - 0.02, 0.03, su, 0.04, 0.04, ribLook)
	)
	table.insert(
		ribPieces,
		Dress.box(f, "BaFrontBar", u, vTop - drop, out - 0.02, su, 0.04, 0.04, ribLook)
	)
	for rIdx = 0, ribCount - 1 do
		local ru = u - su * 0.49 + (su * 0.98) * rIdx / (ribCount - 1)
		for idx = 0, segs - 1 do
			local a0 = (math.pi * 0.5) * idx / segs
			local a1 = (math.pi * 0.5) * (idx + 1) / segs
			local am = (a0 + a1) * 0.5
			local y0, z0 = vTop - drop + drop * math.sin(a0), (out - 0.015) * math.cos(a0)
			local y1, z1 = vTop - drop + drop * math.sin(a1), (out - 0.015) * math.cos(a1)
			local chord = math.sqrt((y1 - y0) ^ 2 + (z1 - z0) ^ 2) + 0.015
			local py, pz = (y0 + y1) * 0.5, (z0 + z1) * 0.5
			local arc = Dress.box(f, "BaRib", ru, py, pz, 0.035, chord, 0.045, ribLook)
			arc.CFrame = f.cf * CFrame.new(Vector3.new(ru, py, pz) * SPM) * CFrame.Angles(-am, 0, 0)
			table.insert(ribPieces, arc)
		end
	end
	safeWeld(f, ribPieces, "BarrelAwningRibs", ribLook, false, false)
end

-- 정육각형 입체 간판(28 DESIGN 81): 0°/60°/120° 3개 직육면체 교차로 정확한 정육각형 형성
local function hexSignB2(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	dia: number,
	bodyCol: Color3,
	rimCol: Color3,
	labels: { Dress.Label }
)
	local depth = 0.14
	local rimLook: Dress.Look = { color = rimCol, material = METAL }
	local bodyLook: Dress.Look = { color = bodyCol, material = METAL }
	local rimDia = dia + 0.055
	local rimW = rimDia / math.sqrt(3)
	local bodyW = dia / math.sqrt(3)
	local rimPieces: { BasePart } = {}
	local bodyPieces: { BasePart } = {}

	for _, deg in { 0, 60, 120 } do
		local rad = math.rad(deg)
		local rp = Dress.box(f, "HexRim", u, v, w - 0.01, rimW, rimDia, depth - 0.01, rimLook)
		rp.CFrame = f.cf * CFrame.new(Vector3.new(u, v, w - 0.01) * SPM) * CFrame.Angles(0, 0, rad)
		table.insert(rimPieces, rp)
		local bp = Dress.box(f, "HexBody", u, v, w + 0.008, bodyW, dia, depth, bodyLook)
		bp.CFrame = f.cf * CFrame.new(Vector3.new(u, v, w + 0.008) * SPM) * CFrame.Angles(0, 0, rad)
		table.insert(bodyPieces, bp)
	end
	safeWeld(f, rimPieces, "HexSignRim", rimLook, false, true)
	safeWeld(f, bodyPieces, "HexSignBody", bodyLook, false, true)

	local sp = Dress.sign(f, u, v, w + depth * 0.5 + 0.018, dia * 0.86, dia * 0.72, nil, labels)
	fitSignCanvas(sp, dia * 0.86, dia * 0.72, labels, 104)
end

-- 도로변 원통형 에어간판(34 정마루 칼국수 · 38 속초생선찜): Y=Z=dia 원형 실린더(구체 금지)
local function inflatableColB2(
	f: Dress.Face,
	u: number,
	w: number,
	totalH: number,
	dia: number,
	spec: {
		bodyCol: Color3,
		baseCol: Color3?,
		steelStand: boolean?,
		bands: { { vRel: number, h: number, col: Color3, text: string?, textCol: Color3? } }?,
		mainText: string,
		mainCol: Color3,
		mainStroke: Color3?,
	}
)
	local baseH = if spec.steelStand then 0.48 else 0.24
	local bodyH = math.max(1.4, totalH - baseH - 0.18)
	local baseLook: Dress.Look = { color = spec.baseCol or rgb(34, 36, 40), material = METAL }

	if spec.steelStand then
		local sw = dia + 0.14
		local stPieces: { BasePart } = {
			Dress.box(f, "InfTop", u, baseH - 0.03, w, sw, 0.05, sw, baseLook),
			Dress.box(f, "InfBot", u, 0.05, w, sw, 0.05, sw, baseLook),
		}
		for _, sx in { -0.45, 0.45 } do
			for _, sz in { -0.45, 0.45 } do
				table.insert(
					stPieces,
					Dress.box(
						f,
						"InfLeg",
						u + sx * sw,
						baseH * 0.5,
						w + sz * sw,
						0.05,
						baseH,
						0.05,
						baseLook
					)
				)
			end
		end
		safeWeld(f, stPieces, "InflatableStand", baseLook, false, true)
	else
		local drum = Dress.box(
			f,
			"InflatableBase",
			u,
			baseH * 0.5,
			w,
			baseH,
			dia + 0.12,
			dia + 0.12,
			baseLook
		)
		drum.Shape = Enum.PartType.Cylinder
		drum.CFrame = f.cf
			* CFrame.new(Vector3.new(u, baseH * 0.5, w) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end

	local bodyY = baseH + bodyH * 0.5
	local body = Dress.box(
		f,
		"InflatableBody",
		u,
		bodyY,
		w,
		bodyH,
		dia,
		dia,
		{ color = spec.bodyCol, material = Enum.Material.Fabric },
		false
	)
	body.Shape = Enum.PartType.Cylinder
	body.CFrame = f.cf
		* CFrame.new(Vector3.new(u, bodyY, w) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	-- 둥근 상단 캡(단차 원기둥 2단, 구체 사용 금지)
	for idx, step in { { dh = 0.08, s = 0.90 }, { dh = 0.08, s = 0.68 } } do
		local cy = baseH + bodyH + (idx - 0.5) * 0.08
		local cap = Dress.box(
			f,
			"InflatableCap",
			u,
			cy,
			w,
			step.dh,
			dia * step.s,
			dia * step.s,
			{ color = spec.bodyCol, material = Enum.Material.Fabric },
			false
		)
		cap.Shape = Enum.PartType.Cylinder
		cap.CFrame = f.cf
			* CFrame.new(Vector3.new(u, cy, w) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end

	if spec.bands then
		for _, bd in spec.bands do
			local bv = baseH + bodyH * bd.vRel
			local band = Dress.box(
				f,
				"InflatableBand",
				u,
				bv,
				w,
				bd.h,
				dia + 0.018,
				dia + 0.018,
				{ color = bd.col, material = Enum.Material.Fabric },
				false
			)
			band.Shape = Enum.PartType.Cylinder
			band.CFrame = f.cf
				* CFrame.new(Vector3.new(u, bv, w) * SPM)
				* CFrame.Angles(0, 0, math.pi * 0.5)
			if bd.text then
				local bLbl: { Dress.Label } = {
					{ text = bd.text, color = bd.textCol or INK, sy = 0.72, thick = 0.02 },
				}
				local bp =
					Dress.sign(f, u, bv, w + dia * 0.5 + 0.025, dia * 0.88, bd.h * 0.88, nil, bLbl)
				fitSignCanvas(bp, dia * 0.88, bd.h * 0.88, bLbl, 104)
			end
		end
	end

	local mainLbl: { Dress.Label } = {
		{
			text = spec.mainText,
			color = spec.mainCol,
			sy = 0.88,
			stroke = spec.mainStroke,
			thick = 0.03,
		},
	}
	local textH = bodyH * (if spec.bands then 0.58 else 0.84)
	for _, yaw in { 0, -math.pi * 0.36, math.pi * 0.36 } do
		local dirFace: Dress.Face = {
			cf = f.cf * CFrame.new(Vector3.new(u, bodyY, w) * SPM) * CFrame.Angles(0, yaw, 0),
			width = dia,
			parent = f.parent,
		}
		local sp = Dress.sign(dirFace, 0, 0, dia * 0.5 + 0.022, dia * 0.78, textH, nil, mainLbl)
		fitSignCanvas(sp, dia * 0.78, textH, mainLbl, 140)
	end
end

-- 기하학 음식 사진 패널·라이트박스(원형 그릇+요리 디스크+상호/메뉴 텍스트, 인물·전화번호 금지)
local function dishCardB2(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	bgCol: Color3,
	bowlCol: Color3,
	soupCol: Color3,
	title: string?,
	titleCol: Color3?,
	lit: boolean?
)
	local card = Dress.box(f, "DishCard", u, v, w, su, sv, 0.03, {
		color = bgCol,
		material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic,
	}, false)
	card.CastShadow = false
	local bowlD = math.min(su * 0.72, sv * (if title then 0.56 else 0.78))
	local bowlV = if title then (v - sv * 0.14) else v
	local rim =
		Dress.box(f, "DishBowl", u, bowlV, w + 0.02, 0.02, bowlD, bowlD, { color = bowlCol })
	rim.Shape = Enum.PartType.Cylinder
	rim.CFrame = f.cf
		* CFrame.new(Vector3.new(u, bowlV, w + 0.02) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local fill = Dress.box(
		f,
		"DishFill",
		u,
		bowlV,
		w + 0.032,
		0.016,
		bowlD * 0.78,
		bowlD * 0.78,
		{ color = soupCol }
	)
	fill.Shape = Enum.PartType.Cylinder
	fill.CFrame = f.cf
		* CFrame.new(Vector3.new(u, bowlV, w + 0.032) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	if title then
		local lbls: { Dress.Label } = {
			{ text = title, color = titleCol or INK, sy = 0.72, thick = 0.02 },
		}
		local lp = Dress.sign(
			f,
			u,
			v + sv * 0.31,
			w + 0.025,
			su * 0.92,
			sv * 0.28,
			nil,
			lbls,
			{ lit = lit == true }
		)
		fitSignCanvas(lp, su * 0.92, sv * 0.28, lbls, 104)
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

-- 25 KB손해보험: 모서리 3층(차분한 분홍빛 토프 화강석 상부 + 서측 검은 화강석/남측 짙은 회색 타일 1층 +
-- 갈색 KB손해보험 정하대리점 감싸기 간판 + 1층 흰색 반투명 보험 시트지 + 우측 반원 어닝).
-- 근거: wJJEwJkdpUsyuQ8i_WYvJw(83°) · oDAdFjtq_he4M_GSpWc-Dg(353°) · PAIRS2/25
Gangnam4["강남4길 25"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- b.front (서쪽 교차 골목, 폭 13.5m)
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남4길, 폭 10.6m)
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local wh, sh, TOP = W.width / 2, S.width / 2, 10.4
	local pinkStone: Dress.Look = { color = rgb(156, 144, 140), family = "granite_panel" }
	local ledgeStone: Dress.Look = { color = rgb(124, 114, 112), family = "granite_panel" }
	local blackStone: Dress.Look = { color = rgb(38, 40, 44), family = "slate_stone" }
	local tile1F: Dress.Look = { color = rgb(92, 94, 100), family = "painted_concrete" }
	local kbBrown = rgb(108, 78, 52)
	local kbDark = rgb(72, 54, 40)
	local kbOrange = rgb(228, 152, 34)
	local kbGold = rgb(238, 192, 54)
	local filmWhite = rgb(236, 236, 232)
	local goldFrame, glass = rgb(144, 122, 64), rgb(56, 76, 86)
	local door = b.doorU or -2.6
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, blackStone)

	Dress.mass(W, "UpperBody", -wh, wh, 3.4, TOP, 0, S.width, pinkStone)
	-- 2층 하부 수평 석재 돌출 띠(W·S 감싸기)
	Dress.box(W, "FloorLedgeW", 0, 3.56, 0.08, W.width + 0.12, 0.14, 0.16, ledgeStone)
	Dress.box(S, "FloorLedgeS", 0, 3.56, 0.08, S.width + 0.12, 0.14, 0.16, ledgeStone)

	local rightShopU1 = math.min(r1 - 0.4, wh - 1.85)
	if W == b.front then
		Dress.wall(W, "Black1F", -wh, wh, 0, 3.4, 0.14, blackStone, {
			{ u0 = -wh + 0.42, u1 = door - 0.95, v0 = 0.1, v1 = 2.48 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = rightShopU1, v0 = 0.1, v1 = 2.48 },
		})
		addFrontColliders(W, r0, r1, door, 2.52, blackStone)
		glazing(W, -wh + 0.42, door - 0.95, 0.1, 2.48, 2, INK, rgb(174, 178, 178), false)
		glazing(W, door + 0.95, rightShopU1, 0.1, 2.48, 3, INK, rgb(174, 178, 178), false)
		doorDetail(W, door, {
			walkable = true,
			width = 1.86,
			frameCol = rgb(52, 44, 38),
			matCol = rgb(62, 58, 56),
			stepH = 0.06,
		})
	else
		Dress.wall(W, "Black1F", -wh, wh, 0, 3.4, 0.14, blackStone)
	end
	-- 남측(강남4길, PAIRS2/25 정면): 짙은 회색 적층 타일 1층 + 엇갈림 줄눈(granite 아님)
	Dress.wall(S, "Tile1FS", -sh, sh, 0, 3.4, 0.14, tile1F)
	wallJoints(S, -sh + 0.05, sh - 0.05, 0.05, 3.35, 0.24, 0.48, rgb(64, 66, 72), 0.15, {
		stagger = true,
		thick = 0.016,
	})
	for _, f in { E, N } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, blackStone)
	end

	-- 서측 1층 수평 연회색 석재 포인트 띠(비개구부 기둥)
	for _, pv in { 0.95, 1.82 } do
		Dress.box(W, "StoneBandL", -wh + 0.21, pv, 0.155, 0.40, 0.04, 0.025, ledgeStone)
		Dress.box(W, "StoneBandR", wh - 0.21, pv, 0.155, 0.40, 0.04, 0.025, ledgeStone)
	end

	-- 서측 우측(주거 보조 출입문) + 소형 짙은 브론즈 반원 어닝(rightShopU1 과 완전 이격)
	local resDoorU = wh - 0.98
	doorDetail(W, resDoorU, {
		walkable = false,
		width = 1.10,
		height = 2.38,
		wOff = 0.15,
		frameCol = rgb(58, 46, 38),
		leafCol = rgb(62, 74, 82),
		stepH = 0.06,
		noMat = true,
	})
	barrelAwningB2(W, resDoorU, 2.72, 1.38, 0.54, 0.36, rgb(76, 56, 44), rgb(52, 42, 36), {
		valanceH = 0.10,
		ribStep = 0.46,
	})

	-- 남측 유리창 + 서·남 1층 비출입문 유리 흰색 불투명 보험 시트지(갈색·주황 수평 띠, 전화번호 금지)
	glazing(S, -sh + 0.85, sh - 1.15, 0.1, 2.48, 3, INK, rgb(186, 188, 186), true)
	local function addKBFilm(
		face: Dress.Face,
		u0: number,
		u1: number,
		solidGlass: boolean,
		topText: string,
		botText: string
	)
		local span = u1 - u0 - 0.12
		if span < 0.7 then
			return
		end
		local mid = (u0 + u1) * 0.5
		local fw = if solidGlass then 0.22 else 0.175
		Dress.box(face, "KBFilmBg", mid, 1.28, fw - 0.008, span, 2.22, 0.012, { color = filmWhite })
		Dress.box(face, "KBFilmBand", mid, 1.32, fw, span, 0.12, 0.014, { color = kbDark })
		Dress.box(face, "KBFilmAccentT", mid, 1.40, fw, span, 0.025, 0.015, { color = kbOrange })
		Dress.box(face, "KBFilmAccentB", mid, 1.24, fw, span, 0.025, 0.015, { color = kbOrange })
		windowSticker(face, mid, 1.88, fw + 0.005, span * 0.9, 0.62, nil, {
			{ text = topText, color = kbDark, sy = 0.62, thick = 0.02 },
		}, { lit = false, solidGlass = solidGlass })
		windowSticker(face, mid, 0.74, fw + 0.005, span * 0.92, 0.72, nil, {
			{ text = botText, color = kbBrown, sy = 0.56 },
		}, { lit = false, solidGlass = solidGlass })
	end
	if W == b.front then
		addKBFilm(
			W,
			-wh + 0.42,
			door - 0.95,
			false,
			"KB손해보험",
			"연금보험 · 저축보험"
		)
		addKBFilm(
			W,
			door + 0.95,
			rightShopU1,
			false,
			"KB손해보험",
			"화재보험 · 간병보험 · 치아보험"
		)
	end
	addKBFilm(
		S,
		-sh + 0.85,
		sh - 1.15,
		true,
		"KB손해보험  정하대리점",
		"운전자보험 · 암보험 · 어린이보험"
	)

	-- 모서리 감싸기 갈색 KB손해보험 간판(기하학 별빛 엠블럼, 상표·전화번호·URL 제외)
	local wSignW = W.width - 0.55
	signBox(W, -0.1, 3.04, 0.22, wSignW, 0.96, kbDark, kbBrown, {
		{ text = "KB손해보험", color = WHITE, x = 0.44, sx = 0.62, sy = 0.72, thick = 0.03 },
		{ text = "정하대리점", color = kbGold, x = 0.84, sx = 0.24, sy = 0.42 },
	}, { depth = 0.18, trimCol = kbDark })
	Dress.box(W, "KBGoldTopW", -0.1, 3.605, 0.26, wSignW + 0.12, 0.055, 0.18, { color = kbOrange })
	local sSignW = S.width - 0.55
	signBox(S, -0.05, 3.04, 0.22, sSignW, 0.96, kbDark, kbBrown, {
		{ text = "KB손해보험", color = WHITE, x = 0.46, sx = 0.58, sy = 0.72, thick = 0.03 },
		{ text = "정하대리점", color = kbGold, x = 0.84, sx = 0.24, sy = 0.40 },
	}, { depth = 0.18, trimCol = kbDark })
	Dress.box(S, "KBGoldTopS", -0.05, 3.605, 0.26, sSignW + 0.12, 0.055, 0.18, { color = kbOrange })
	-- 기하학 주황 별빛 마크(비상표 4방향 교차 도형, signBox 전면 w=0.40 바깥에 밀착)
	for _, spec in { { f = W, u = -wSignW * 0.44 }, { f = S, u = -sSignW * 0.43 } } do
		local burstPieces: { BasePart } = {}
		for _, deg in { 0, 45, 90, 135 } do
			local bar = Dress.box(
				spec.f,
				"KBBurst",
				spec.u,
				3.04,
				0.415,
				0.42,
				0.075,
				0.025,
				{ color = kbOrange, material = Enum.Material.Neon }
			)
			bar.CFrame = spec.f.cf
				* CFrame.new(Vector3.new(spec.u, 3.04, 0.415) * SPM)
				* CFrame.Angles(0, 0, math.rad(deg))
			table.insert(burstPieces, bar)
		end
		safeWeld(
			spec.f,
			burstPieces,
			"SignEmblem",
			{ color = kbOrange, material = Enum.Material.Neon },
			false,
			false
		)
	end

	-- 2~3층 브론즈-골드 창틀 + 창대 오염 + 측면 창
	for _, v in { 5.25, 8.35 } do
		Dress.window(W, -3.4, v, 2.4, 1.45, { frame = goldFrame, glass = glass, cols = 2 })
		Dress.window(W, 2.4, v, 2.4, 1.45, { frame = goldFrame, glass = glass, cols = 2 })
		sillStain(W, -3.4, v - 0.74, 2.4)
		sillStain(W, 2.4, v - 0.74, 2.4)
		Dress.window(S, 0, v, 3.6, 1.45, { frame = goldFrame, glass = glass, cols = 3 })
		sillStain(S, 0, v - 0.74, 3.6)
		Dress.window(E, -2.4, v, 2.0, 1.3, { frame = goldFrame, glass = glass, cols = 2 })
		Dress.window(E, 2.4, v, 2.0, 1.3, { frame = goldFrame, glass = glass, cols = 2 })
		Dress.window(N, 0, v, 2.4, 1.3, { frame = goldFrame, glass = glass, cols = 2 })
	end

	-- 설비·배관·옥상 (2층 환기구는 UpperBody w=0.0 밀착 분리)
	acUnit(S, -sh + 0.52, 0.62, 0.14, { scale = 0.92, hoseSide = -1 })
	splitDownpipeB2(W, wh - 0.18, TOP - 0.1, 3.48, 0.14)
	splitDownpipeB2(S, sh - 0.14, TOP - 0.1, 3.48, 0.14)
	wallUtils(W, {
		wOff = 0.14,
		cctv = { u = -wh + 0.25, v = 2.55, yaw = 24 },
	})
	wallUtils(W, { wOff = 0.0, vents = { { u = wh - 0.55, v = 4.2, size = 0.22 } } })
	wallUtils(E, { wOff = 0.1, meterBox = { u = -2.0, v = 1.45 } })
	wallUtils(E, { wOff = 0.0, vents = { { u = 0, v = 4.2, size = 0.24 } } })
	Dress.parapet(b, TOP, 0.44, pinkStone, rgb(84, 78, 74))
	rooftopGear(b, TOP, {
		faces = { front = W, right = S, back = E, left = N },
		penthouse = { u = 2.6, d = 6.2, su = 3.2, sd = 3.4, h = 2.55, look = pinkStone },
		waterTank = { u = -2.8, d = 7.0, radius = 0.68, h = 1.45 },
		guardrail = { height = 0.88 },
		vents = { { u = -0.4, d = 4.8 }, { u = 1.0, d = 7.4 } },
	})
	flushPlate(S, -sh + 0.42, 0.14, "25", 1.98)
end

-- 27 대구 왕 뽈찜 안동정하점: 회분홍 화강석 3층 + 깊은 1층 후퇴 주차 포어코트(대형 갈색 석재 코너 기둥 2본) +
-- 전면 노란 대형 간판('대구 [왕] 뽈찜 안동정하점') + 2층 노출 가스관.
-- 근거: mE7TZ6bNOdk8zGOtllH6Mw(353°) · PAIRS2/27
Gangnam4["강남4길 27"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -1.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local recessD = 2.8
	local stone: Dress.Look = { color = rgb(144, 134, 134), family = "granite_panel" }
	local brownPier: Dress.Look = { color = rgb(138, 100, 90), family = "granite_panel" }
	local pierBand: Dress.Look = { color = rgb(176, 170, 166), family = "granite_panel" }
	local concFloor: Dress.Look = { color = rgb(128, 126, 122), material = Enum.Material.Concrete }
	local soffitLook: Dress.Look = { color = rgb(104, 102, 100), family = "painted_concrete" }
	local yellowSign = rgb(234, 202, 34)
	local signNavy = rgb(22, 48, 108)
	local signRed = rgb(198, 36, 42)
	local frame, glass = WHITE, rgb(56, 76, 88)
	local door = b.doorU or -1.6
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 1층 깊은 후퇴 주차 포어코트(recessD = 2.8m) + 양측 굵은 갈색 석재 코너 기둥 2본
	local bayL, bayR = -h + 0.96, h - 0.96
	local floorTop, Frec = recessShopFrontB2(model, F, recessD, bayL, bayR, door, brownPier)

	local pierBandPieces: { BasePart } = {}
	for _, side in { -1, 1 } do
		local pu = side * (h - 0.48)
		Dress.box(F, "BrownCornerPier", pu, 1.7, -0.45, 0.96, 3.4, 1.12, brownPier, true)
		for _, bv in { 0.85, 1.70, 2.55 } do
			table.insert(
				pierBandPieces,
				Dress.box(F, "PierBand", pu, bv, 0.125, 0.98, 0.06, 0.025, pierBand)
			)
		end
		-- 후퇴 포어코트 좌·우 측벽(기둥 뒤 ~ 후퇴 점포선 연결)
		Dress.box(
			F,
			"RecessSideWall",
			side * (h - 0.24),
			1.7,
			-(recessD + 0.95) * 0.5,
			0.48,
			3.4,
			recessD - 0.85,
			soffitLook,
			true
		)
	end
	safeWeld(F, pierBandPieces, "CornerPierBands", pierBand, false, false)
	-- 후퇴 주차장 콘크리트 바닥 패드(CanCollide=false, ShopFloor 위 z-fighting 방지) + 천장 소핏·LED 등
	local pad = Dress.box(
		F,
		"ForecourtSlab",
		0,
		floorTop + 0.012,
		-recessD * 0.5,
		bayR - bayL + 0.2,
		0.02,
		recessD + 0.12,
		concFloor,
		false
	)
	pad.CastShadow = false
	Dress.box(
		F,
		"ForecourtCeiling",
		0,
		3.34,
		-recessD * 0.5,
		bayR - bayL + 0.3,
		0.14,
		recessD + 0.16,
		soffitLook,
		true
	)
	for _, lu in { -1.8, 1.8 } do
		Dress.box(
			F,
			"ForecourtLED",
			lu,
			3.26,
			-1.45,
			1.6,
			0.03,
			0.14,
			{ color = rgb(246, 248, 255), material = Enum.Material.Neon },
			false
		)
	end
	-- 우측 주차 구역 고무 카스토퍼 1조(출입문 door=-1.6 에서 3.5m 이상 이격)
	Dress.box(
		F,
		"BayWheelStop",
		2.15,
		floorTop + 0.055,
		-2.15,
		1.55,
		0.09,
		0.15,
		{ color = INK, material = Enum.Material.Rubber },
		false
	)

	-- 후퇴선(w = -2.8) 1층 식당 유리 전면 + 통과 출입문(door=-1.6) + 우측 백라이트 간판 + 파란 드럼통 2개
	Dress.wall(Frec, "RecessFront1F", bayL, bayR, 0, 3.3, 0.12, soffitLook, {
		{ u0 = bayL + 0.12, u1 = door - 0.95, v0 = 0.1, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = bayR - 0.12, v0 = 0.1, v1 = 2.45 },
	})
	glazing(Frec, bayL + 0.12, door - 0.95, 0.1, 2.45, 2, INK, rgb(44, 42, 40), false)
	glazing(Frec, door + 0.95, bayR - 0.12, 0.1, 2.45, 3, INK, rgb(44, 42, 40), false)
	doorDetail(Frec, door, {
		walkable = true,
		width = 1.86,
		frameCol = INK,
		matCol = rgb(58, 56, 54),
		stepH = 0.06,
	})
	-- 후퇴 전면 좌측 음식 사진 패널 + 우측 흰색 백라이트 간판(전화번호 제외)
	if (door - 0.95) - (bayL + 0.12) > 1.0 then
		dishCardB2(
			Frec,
			(bayL + 0.12 + door - 0.95) * 0.5,
			1.22,
			0.17,
			1.15,
			1.35,
			rgb(232, 224, 208),
			rgb(48, 42, 40),
			rgb(192, 58, 36),
			"왕 뽈찜",
			signNavy,
			false
		)
	end
	local rightGlassMid = (door + 0.95 + bayR - 0.12) * 0.5
	local rightGlassW = (bayR - 0.12) - (door + 0.95)
	if rightGlassW > 1.6 then
		menuBoard(
			Frec,
			rightGlassMid + 0.25,
			1.45,
			0.18,
			math.min(2.2, rightGlassW - 0.45),
			1.25,
			rgb(58, 60, 64),
			WHITE,
			{
				{
					text = "대구  왕  뽈찜",
					color = signNavy,
					y = 0.36,
					sy = 0.42,
					thick = 0.025,
				},
				{
					text = "아구찜 · 해물찜 · 알곤이찜",
					color = INK,
					y = 0.76,
					sy = 0.26,
				},
			},
			{ lit = true }
		)
	end
	-- 후퇴 우측 내벽 파란 플라스틱 드럼통 2개(출입문 완전 이격, CanCollide=false)
	for _, dw in { -1.55, -2.18 } do
		local drum = Dress.box(
			F,
			"BlueDrum",
			bayR - 0.34,
			floorTop + 0.38,
			dw,
			0.74,
			0.48,
			0.48,
			{ color = rgb(36, 94, 178) },
			false
		)
		drum.Shape = Enum.PartType.Cylinder
		drum.CFrame = F.cf
			* CFrame.new(Vector3.new(bayR - 0.34, floorTop + 0.38, dw) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end

	-- 전면 노란 대형 파시아 간판('대구 [왕] 뽈찜 안동정하점', 캐릭터·사업자번호·전화번호 제외)
	local signW = b.W - 0.22
	signBox(F, 0, 3.16, 0.22, signW, 1.18, rgb(188, 156, 26), yellowSign, {
		{ text = "대구", color = signNavy, x = 0.25, sx = 0.26, sy = 0.78, thick = 0.035 },
		{ text = "뽈찜", color = signNavy, x = 0.62, sx = 0.26, sy = 0.78, thick = 0.035 },
		{ text = "안동정하점", color = INK, x = 0.88, sx = 0.22, sy = 0.42, thick = 0.02 },
	}, { depth = 0.22, trimCol = rgb(164, 136, 24) })
	-- 좌측 기하학 원형 그릇 엠블럼 + 중앙 빨간 원형 '왕' 배지(signBox 전면 w=0.42 바깥에 밀착, Y=Z 원형 실린더)
	local embU = -signW * 0.41
	local emb = Dress.box(
		F,
		"BowlEmblem",
		embU,
		3.16,
		0.432,
		0.024,
		0.76,
		0.76,
		{ color = rgb(214, 78, 36) }
	)
	emb.Shape = Enum.PartType.Cylinder
	emb.CFrame = F.cf
		* CFrame.new(Vector3.new(embU, 3.16, 0.432) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local embIn = Dress.box(
		F,
		"BowlEmblemIn",
		embU,
		3.16,
		0.446,
		0.016,
		0.52,
		0.52,
		{ color = rgb(246, 232, 198) }
	)
	embIn.Shape = Enum.PartType.Cylinder
	embIn.CFrame = F.cf
		* CFrame.new(Vector3.new(embU, 3.16, 0.446) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	local kingU = -signW * 0.065
	local kingDisc =
		Dress.box(F, "KingCircle", kingU, 3.16, 0.435, 0.028, 0.94, 0.94, { color = signRed })
	kingDisc.Shape = Enum.PartType.Cylinder
	kingDisc.CFrame = F.cf
		* CFrame.new(Vector3.new(kingU, 3.16, 0.435) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local kingLbl: { Dress.Label } = { { text = "왕", color = WHITE, sy = 0.78, thick = 0.03 } }
	local kingTxt = Dress.sign(F, kingU, 3.16, 0.456, 0.72, 0.72, nil, kingLbl)
	fitSignCanvas(kingTxt, 0.72, 0.72, kingLbl, 104)

	-- 2nd-angle XuaNqOQ6 / mE7TZ6bN 실측: 우측 2층 노란 세로 돌출간판('대구 왕 뽈찜 안동정하점') + 좌측 갈색 기둥 '수봉빌' 명판!
	rectBlade(F, h - 0.18, 5.4, 0.54, 2.3, yellowSign, {
		{
			text = "대구\n왕\n뽈찜\n안동정하점",
			color = signNavy,
			sy = 0.88,
			thick = 0.026,
		},
	}, { frameCol = rgb(164, 136, 24), lit = true, canvasH = 240 })
	signBox(F, -h + 0.48, 2.65, 0.14, 0.82, 0.28, rgb(42, 38, 36), rgb(46, 42, 40), {
		{ text = "수봉빌", color = WHITE, sy = 0.74, thick = 0.02 },
	}, { depth = 0.06, trim = 0.02, lit = false, canvasH = 104 })

	-- 2~3층 흰색 창틀(측면 gridWindow 파트 절감!) + 2층 스팬드럴 은색 수평 가스배관
	for _, v in { 5.25, 8.35 } do
		Dress.window(F, -2.55, v, 2.45, 1.45, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.55, v, 2.45, 1.45, { frame = frame, glass = glass, cols = 2 })
		sillStain(F, -2.55, v - 0.74, 2.45)
		sillStain(F, 2.55, v - 0.74, 2.45)
		gridWindow(b.left, 0, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
		gridWindow(b.right, 0, v, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	-- 2층 노출 수평 가스배관(PAIRS2/27 실측)
	Dress.box(
		F,
		"GasPipe2F",
		0.4,
		3.96,
		0.055,
		b.W - 1.2,
		0.05,
		0.05,
		{ color = rgb(186, 190, 194), material = METAL }
	)
	gasMeterPipe(
		b.right,
		-b.D * 0.5 + 0.85,
		4.1,
		rgb(186, 190, 194),
		{ wOff = 0.1, meterCount = 2 }
	)

	-- 우측 갈색 기둥 앞 소형 화분 자루 2개(w <= 0.36, Gangnam4Street 27E 화분 w=0.80 과 완전 이격)
	streetProps(F, {
		pots = {
			{ u = h - 0.72, w = 0.28, potCol = rgb(144, 126, 102), size = 0.72 },
			{ u = h - 0.28, w = 0.28, potCol = rgb(132, 114, 92), size = 0.65 },
		},
	})
	splitDownpipeB2(b.left, b.D * 0.5 - 0.25, TOP - 0.1, 3.48, 0.10)
	wallUtils(F, {
		wOff = 0.11,
		cctv = { u = h - 0.25, v = 2.45, yaw = -22 },
	})
	wallUtils(F, { wOff = 0.0, vents = { { u = 0, v = 4.25, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.44, stone, rgb(74, 76, 80))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.4, d = 7.4, su = 3.0, sd = 3.4, h = 2.55, look = stone },
		waterTank = { u = 2.6, d = 7.6, radius = 0.68, h = 1.48 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.2, d = 5.4 } },
	})
	flushPlate(F, -h + 0.46, 0.11, "27", 1.85)
end

-- 28 라벤다빌 / DESIGN 81 · 인카금융서비스(주): 모서리 3층(분홍 토프 화강석 상부 + 로즈브라운 1층 기둥/인방,
-- 서측 정육각형 'DESIGN 81' 간판 + 'INCAR 인카금융서비스(주)' 빨간 리브 어닝, 북측 갈색 벽돌 '라벤다빌').
-- 근거: rcHduw_d8QwwwlediDrbag(83°) · XuaNqOQ6btl5057uKPh-AQ(173°) · PAIRS2/28
Gangnam4["강남4길 28"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- b.front (서쪽 교차 골목, 폭 13.8m)
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local wh, nh, TOP = W.width / 2, N.width / 2, 10.4
	local beige: Dress.Look = { color = rgb(158, 148, 144), family = "granite_panel" }
	local roseStone: Dress.Look = { color = rgb(136, 96, 86), family = "granite_panel" }
	local dustyInset: Dress.Look = { color = rgb(136, 106, 102), family = "granite_panel" }
	local frame, glass = WHITE, rgb(56, 78, 90)
	local incarBlue = rgb(28, 76, 160)
	local incarRed = rgb(196, 36, 46)
	local door = b.doorU or 2.6
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, roseStone)

	Dress.mass(W, "UpperBody", -wh, wh, 3.4, TOP, 0, N.width, beige)
	-- 2층 우측 로즈 톤 장식 석재 인셋 패널(PAIRS2/28 실측)
	Dress.box(W, "UpperRoseInset", 0.15, 5.25, 0.02, 2.2, 2.35, 0.04, dustyInset)

	if W == b.front then
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, roseStone, {
			{ u0 = -wh + 0.5, u1 = -0.45, v0 = 0.1, v1 = 2.48 },
			{ u0 = 0.35, u1 = door - 0.95, v0 = 0.1, v1 = 2.48 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = r1 - 0.25, v0 = 0.1, v1 = 2.48 },
		})
		addFrontColliders(W, r0, r1, door, 2.52, roseStone)
		glazing(W, -wh + 0.5, -0.45, 0.1, 2.48, 3, INK, rgb(44, 46, 50), false)
		glazing(W, 0.35, door - 0.95, 0.1, 2.48, 1, INK, rgb(52, 64, 78), false)
		glazing(W, door + 0.95, r1 - 0.25, 0.1, 2.48, 1, INK, rgb(52, 64, 78), false)
		if r1 < wh - 0.55 then
			glazing(W, r1 + 0.08, wh - 0.5, 0.1, 2.48, 1, INK, rgb(52, 64, 78), true)
		end
		doorDetail(W, door, {
			walkable = true,
			width = 1.86,
			frameCol = INK,
			matCol = rgb(52, 54, 58),
			stepH = 0.06,
		})
	else
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, roseStone)
		glazing(W, -wh + 0.5, -0.45, 0.1, 2.48, 3, INK, rgb(44, 46, 50), true)
		glazing(W, 0.35, wh - 0.5, 0.1, 2.48, 3, INK, rgb(52, 64, 78), true)
	end
	for _, f in { N, E, S } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, beige)
	end

	-- 좌측 점포('DESIGN 81'): 정육각형 흑색 간판 + 유리 글자 + 보조 문턱
	local d81Mid = (-wh + 0.05) / 2
	hexSignB2(W, d81Mid, 2.98, 0.22, 0.94, rgb(32, 34, 38), rgb(224, 224, 222), {
		{ text = "DESIGN\n81", color = WHITE, sy = 0.72, thick = 0.025 },
	})
	doorDetail(W, -1.15, {
		walkable = false,
		width = 1.12,
		height = 2.38,
		wOff = 0.15,
		frameCol = INK,
		leafCol = rgb(58, 66, 74),
		stepH = 0.08,
		noMat = true,
	})
	windowSticker(W, d81Mid - 0.75, 1.55, 0.165, 2.4, 0.42, nil, {
		{ text = "INTERIOR  DESIGN 81", color = WHITE, sy = 0.64 },
	}, { lit = false })

	-- 우측 점포('INCAR 인카금융서비스(주) 혜원지점'): 흰색 파시아 + 빨간 리브 어닝 + 하단 불투명 시트지
	local incarMid = (0.35 + wh - 0.5) / 2
	local incarW = wh - 0.85
	signBox(W, incarMid, 3.16, 0.22, incarW, 0.90, rgb(64, 68, 76), WHITE, {
		{
			text = '<font color="#1C4DA0">INCAR</font>  인카금융서비스(주)',
			color = rgb(34, 42, 60),
			y = 0.42,
			sy = 0.58,
			thick = 0.025,
		},
		{ text = "혜원지점", color = incarBlue, y = 0.82, sy = 0.24 },
	}, { depth = 0.18 })
	ribbedAwning(W, incarMid, 2.66, incarW + 0.08, 0.84, 0.28, incarRed, rgb(54, 56, 62), {
		stripeCol = WHITE,
	})
	-- 비출입문 유리 하단 흰색+파란 띠 INCAR 시트지
	local function addIncarFilm(u0: number, u1: number, solidGlass: boolean)
		local span = u1 - u0 - 0.1
		if span < 0.55 then
			return
		end
		local mid = (u0 + u1) * 0.5
		local fw = if solidGlass then 0.22 else 0.175
		Dress.box(
			W,
			"IncarFilm",
			mid,
			0.78,
			fw - 0.008,
			span,
			1.24,
			0.012,
			{ color = rgb(236, 238, 240) }
		)
		Dress.box(W, "IncarStripe", mid, 1.38, fw, span, 0.09, 0.014, { color = incarBlue })
		windowSticker(W, mid, 0.82, fw + 0.005, span * 0.86, 0.48, nil, {
			{ text = "INCAR", color = incarBlue, sy = 0.68, thick = 0.02 },
		}, { lit = false, solidGlass = solidGlass })
	end
	if W == b.front then
		addIncarFilm(0.35, door - 0.95, false)
		addIncarFilm(door + 0.95, r1 - 0.25, false)
		if r1 < wh - 0.55 then
			addIncarFilm(r1 + 0.08, wh - 0.5, true)
		end
	end

	-- 북측(강남4길, oDAdFjtq / XuaNqOQ6 실측): 좌측 분홍갈색 화강석·돌출 흑색 캐노피 '라벤다빌' 현관 + 우측 DESIGN 81 유리 글자·세로 돌출간판!
	Dress.box(N, "LavenderBay", -nh + 2.2, 2.2, 0.08, 4.1, 4.4, 0.16, roseStone)
	Dress.box(N, "LavenderCanopy", -nh + 2.2, 2.62, 0.42, 2.65, 0.24, 0.68, {
		color = rgb(36, 38, 42),
		family = "slate_stone",
	})
	doorDetail(N, -nh + 2.2, {
		walkable = false,
		width = 1.9,
		height = 2.4,
		wOff = 0.16,
		frameCol = rgb(104, 84, 38),
		leafCol = rgb(138, 112, 50),
		solidLeaf = true,
		stepH = 0.08,
	})
	signBox(N, -nh + 2.2, 2.92, 0.22, 2.3, 0.48, rgb(36, 32, 30), rgb(44, 38, 36), {
		{ text = "라 벤 다 빌", color = rgb(238, 224, 194), sy = 0.70, thick = 0.02 },
	}, { depth = 0.12 })
	glazing(N, -0.4, nh - 0.5, 0.65, 2.45, 3, INK, rgb(44, 46, 52), true)
	-- oDAdFjtq 실측: 북측 DESIGN 81 쇼윈도 중앙 흰 육각 '디자인 81' + 양측 인테리어 글자 + 북서 모서리 'INTERIOR DESIGN 81' 세로 돌출간판!
	windowSticker(N, (-0.4 + nh - 0.5) * 0.5, 1.62, 0.21, 1.65, 1.22, nil, {
		{ text = "디자인 81", color = WHITE, sy = 0.72, thick = 0.025 },
	}, { lit = false, solidGlass = true, canvasH = 128 })
	windowSticker(N, 0.45, 1.55, 0.21, 1.35, 0.72, nil, {
		{ text = "인테리어\n리모델링", color = rgb(228, 232, 236), sy = 0.74 },
	}, { lit = false, solidGlass = true, canvasH = 112 })
	windowSticker(N, nh - 1.35, 1.55, 0.21, 1.35, 0.72, nil, {
		{ text = "주거·상업\n공간디자인", color = rgb(228, 232, 236), sy = 0.74 },
	}, { lit = false, solidGlass = true, canvasH = 112 })
	rectBlade(N, nh - 0.22, 5.1, 0.52, 2.65, WHITE, {
		{ text = "INTERIOR\nDESIGN\n81", color = INK, sy = 0.84, thick = 0.024 },
	}, { frameCol = rgb(138, 142, 148), lit = true, canvasH = 260 })

	-- 2~3층 비대칭 창(측면·비노출면 gridWindow 파트 절감!) + 스팬드럴 은색 배관 + 설비 + 옥상
	for _, v in { 5.25, 8.35 } do
		Dress.window(W, -3.1, v, 2.1, 1.38, { frame = frame, glass = glass, cols = 2 })
		Dress.window(W, 2.75, v, 2.4, 1.38, { frame = frame, glass = glass, cols = 2 })
		sillStain(W, -3.1, v - 0.71, 2.1)
		sillStain(W, 2.75, v - 0.71, 2.4)
		gridWindow(N, 1.85, v, 2.45, 1.38, { frame = frame, glass = glass, cols = 2 })
		sillStain(N, 1.85, v - 0.71, 2.45)
		gridWindow(E, 0, v, 2.4, 1.32, { frame = frame, glass = glass, cols = 2 })
		gridWindow(S, 0, v, 2.2, 1.32, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.box(
		W,
		"Conduit2F",
		-1.2,
		3.72,
		0.05,
		W.width - 2.6,
		0.045,
		0.045,
		{ color = rgb(182, 186, 190), material = METAL }
	)
	splitDownpipeB2(W, -wh + 0.18, TOP - 0.1, 3.46, 0.14)
	splitDownpipeB2(N, nh - 0.18, TOP - 0.1, 3.46, 0.12)
	acUnit(E, -2.2, 0.347, 0.1, { ground = true, scale = 0.92 })
	wallUtils(W, {
		wOff = 0.14,
		cctv = { u = -wh + 0.24, v = 2.62, yaw = 22 },
	})
	wallUtils(W, { wOff = 0.0, vents = { { u = -0.1, v = 4.18, size = 0.22 } } })
	wallUtils(N, { wOff = 0.16, meterBox = { u = -nh + 0.55, v = 1.25 } })
	Dress.parapet(b, TOP, 0.44, beige, rgb(82, 76, 72))
	rooftopGear(b, TOP, {
		faces = { front = W, right = N, back = E, left = S },
		penthouse = { u = -2.8, d = 6.2, su = 3.2, sd = 3.4, h = 2.55, look = beige },
		waterTank = { u = 2.8, d = 7.2, radius = 0.68, h = 1.48 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.4, d = 5.0 } },
	})
	flushPlate(N, -nh + 0.44, 0.16, "28", 1.98)
end

-- 29 엘리제 · 의성마늘치킨: 차가운 회색 화강석 3층, 좌측 분홍갈색 석재 타워+후퇴 계단실 포털('엘리제'),
-- 우측 깊은 후퇴 주차 포어코트 + 흑색 빔 파시아('의성마늘치킨' 청/적 외곽선 글자).
-- 근거: 83HXVHZeLxr3v_hY9WvE0g(353°) · Wt-MdhZSK9ClYth9pAFIEw(353°) · PAIRS2/29
Gangnam4["강남4길 29"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 0.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local recessD = 2.8
	local stone: Dress.Look = { color = rgb(142, 140, 144), family = "granite_panel" }
	local rustStone: Dress.Look = { color = rgb(148, 110, 98), family = "granite_panel" }
	local darkBand: Dress.Look = { color = rgb(52, 48, 50), material = METAL }
	local concFloor: Dress.Look = { color = rgb(130, 128, 126), material = Enum.Material.Concrete }
	local soffitLook: Dress.Look = { color = rgb(104, 104, 108), family = "painted_concrete" }
	local frame, glass = WHITE, rgb(56, 76, 88)
	local door = b.doorU or 0.6
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 좌측 분홍갈색 석재 계단실 타워(-h..-2.55) + 후퇴 현관 포털('엘리제')
	local divU = -2.55
	local portalL, portalR = -h + 0.66, divU - 0.62
	local portalMid, portalW = (portalL + portalR) * 0.5, portalR - portalL
	local portalD = 1.75
	Dress.box(
		F,
		"TowerPierL",
		(-h + portalL) * 0.5,
		1.7,
		-recessD * 0.5,
		portalL + h,
		3.4,
		recessD + 0.18,
		rustStone,
		true
	)
	Dress.box(
		F,
		"TowerPierR",
		(portalR + divU) * 0.5,
		1.7,
		-recessD * 0.5,
		divU - portalR,
		3.4,
		recessD + 0.18,
		rustStone,
		true
	)
	Dress.box(
		F,
		"TowerHeader",
		(-h + divU) * 0.5,
		2.96,
		-portalD * 0.5,
		divU + h,
		0.88,
		portalD + 0.18,
		rustStone,
		true
	)
	Dress.box(
		F,
		"TowerBack",
		portalMid,
		1.7,
		-recessD + 0.42,
		portalW + 0.1,
		3.4,
		0.9,
		rustStone,
		true
	)
	local stripePieces29: { BasePart } = {}
	for _, bv in { 0.78, 1.56, 2.34 } do
		table.insert(
			stripePieces29,
			Dress.box(
				F,
				"TowerStripeL",
				(-h + portalL) * 0.5,
				bv,
				0.11,
				portalL + h + 0.02,
				0.045,
				0.025,
				darkBand
			)
		)
		table.insert(
			stripePieces29,
			Dress.box(
				F,
				"TowerStripeR",
				(portalR + divU) * 0.5,
				bv,
				0.11,
				divU - portalR + 0.02,
				0.045,
				0.025,
				darkBand
			)
		)
	end
	safeWeld(F, stripePieces29, "TowerStripes29", darkBand, false, false)
	local elizeRec: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -portalD * SPM),
		width = F.width,
		parent = F.parent,
	}
	doorDetail(elizeRec, portalMid, {
		walkable = false,
		width = math.min(1.55, portalW - 0.12),
		height = 2.36,
		wOff = 0.08,
		frameCol = rgb(44, 40, 40),
		leafCol = rgb(58, 66, 72),
		stepH = 0.10,
	})
	Dress.box(
		F,
		"PortalLight",
		portalMid,
		2.5,
		-portalD * 0.5,
		0.85,
		0.03,
		0.14,
		{ color = rgb(255, 236, 198), material = Enum.Material.Neon },
		false
	)
	signBox(
		F,
		portalMid,
		2.94,
		0.15,
		math.min(1.85, divU + h - 0.55),
		0.44,
		rgb(38, 36, 38),
		rgb(48, 44, 46),
		{
			{ text = "엘리제", color = WHITE, sy = 0.72, thick = 0.02 },
		},
		{ depth = 0.12 }
	)

	-- 우측 깊은 후퇴 주차 포어코트(divU..h-0.46, recessD=2.8m) + 후퇴 '의성마늘치킨' 유리 전면(door=0.6)
	local bayR = h - 0.46
	local floorTop, Frec = recessShopFrontB2(model, F, recessD, divU, bayR, door, rustStone)
	Dress.box(F, "RightPier29", h - 0.23, 1.7, -0.45, 0.46, 3.4, 1.05, rustStone, true)
	Dress.box(
		F,
		"RecessWallR29",
		h - 0.22,
		1.7,
		-(recessD + 0.9) * 0.5,
		0.44,
		3.4,
		recessD - 0.85,
		soffitLook,
		true
	)
	local pad = Dress.box(
		F,
		"ForecourtSlab29",
		(divU + bayR) * 0.5,
		floorTop + 0.012,
		-recessD * 0.5,
		bayR - divU + 0.1,
		0.02,
		recessD + 0.12,
		concFloor,
		false
	)
	pad.CastShadow = false
	-- 주차 구획 흰선 2줄
	for _, lu in { -1.9, 3.2 } do
		local line = Dress.box(
			F,
			"ParkingLine29",
			lu,
			floorTop + 0.024,
			-1.35,
			0.10,
			0.006,
			2.35,
			{ color = rgb(224, 224, 220) },
			false
		)
		line.CastShadow = false
	end
	Dress.box(
		F,
		"ForecourtCeil29",
		(divU + bayR) * 0.5,
		3.34,
		-recessD * 0.5,
		bayR - divU + 0.2,
		0.14,
		recessD + 0.16,
		soffitLook,
		true
	)
	for _, lu in { -0.4, 2.8 } do
		Dress.box(
			F,
			"ForecourtLED29",
			lu,
			3.26,
			-1.45,
			1.45,
			0.03,
			0.14,
			{ color = rgb(246, 248, 255), material = Enum.Material.Neon },
			false
		)
	end
	-- 후퇴 우측 내벽 소형 간이 의자 2개(출입문 door=0.6 에서 3.8m 이상 이격)
	local chairLook: Dress.Look = { color = rgb(54, 56, 62), material = METAL }
	local chPieces: { BasePart } = {}
	for _, cw in { -1.35, -2.05 } do
		local cu = bayR - 0.36
		table.insert(
			chPieces,
			Dress.box(F, "ChS", cu, floorTop + 0.42, cw, 0.38, 0.04, 0.38, chairLook)
		)
		table.insert(
			chPieces,
			Dress.box(F, "ChB", cu + 0.16, floorTop + 0.64, cw, 0.04, 0.40, 0.36, chairLook)
		)
		table.insert(
			chPieces,
			Dress.box(
				F,
				"ChL1",
				cu - 0.14,
				floorTop + 0.21,
				cw - 0.14,
				0.035,
				0.42,
				0.035,
				chairLook
			)
		)
		table.insert(
			chPieces,
			Dress.box(
				F,
				"ChL2",
				cu + 0.14,
				floorTop + 0.21,
				cw + 0.14,
				0.035,
				0.42,
				0.035,
				chairLook
			)
		)
	end
	safeWeld(F, chPieces, "BayChairs29", chairLook, false, false)

	-- 후퇴선(w = -2.8) 의성마늘치킨 유리 전면 + 통과 출입문(door=0.6) + OPEN 네온
	Dress.wall(Frec, "RecessFront29", divU, bayR, 0, 3.3, 0.12, soffitLook, {
		{ u0 = divU + 0.12, u1 = door - 0.95, v0 = 0.1, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = bayR - 0.12, v0 = 0.1, v1 = 2.45 },
	})
	glazing(Frec, divU + 0.12, door - 0.95, 0.1, 2.45, 2, INK, rgb(36, 38, 44), false)
	glazing(Frec, door + 0.95, bayR - 0.12, 0.1, 2.45, 2, INK, rgb(36, 38, 44), false)
	doorDetail(Frec, door, {
		walkable = true,
		width = 1.86,
		frameCol = INK,
		matCol = rgb(52, 54, 58),
		stepH = 0.06,
	})
	windowSticker(
		Frec,
		(divU + 0.12 + door - 0.95) * 0.5,
		1.85,
		0.17,
		0.78,
		0.34,
		rgb(28, 30, 36),
		{
			{ text = "OPEN", color = rgb(248, 72, 64), sy = 0.72, thick = 0.02 },
		},
		{ lit = true }
	)
	windowSticker(Frec, (door + 0.95 + bayR - 0.12) * 0.5, 1.15, 0.17, 2.2, 0.58, nil, {
		{
			text = "마늘치킨 · 후라이드 · 양념치킨",
			color = rgb(242, 224, 178),
			sy = 0.58,
		},
	}, { lit = false })

	-- 전면 흑색 빔 파시아('의성마늘치킨' 청/적 외곽선 글자 + 크림-오렌지 하단 띠 + 기하학 수탉 실루엣, 캐릭터 얼굴/전화번호 제외)
	local cm, cw = (divU + h - 0.1) * 0.5, (h - 0.1) - divU
	Dress.box(
		F,
		"ChickenFascia",
		cm,
		3.04,
		0.18,
		cw,
		0.96,
		0.24,
		{ color = rgb(38, 38, 42), material = METAL }
	)
	Dress.box(
		F,
		"ChickenBottomStrip",
		cm,
		2.62,
		0.305,
		cw - 0.04,
		0.12,
		0.025,
		{ color = rgb(216, 176, 134) }
	)
	local chickenLbl: { Dress.Label } = {
		{
			text = '<font color="#3670DA">의성마늘</font><font color="#E43E36">치킨</font>',
			color = WHITE,
			stroke = WHITE,
			sy = 0.80,
			thick = 0.035,
		},
	}
	local chSign = Dress.sign(F, cm + 0.38, 3.08, 0.32, cw - 1.15, 0.76, nil, chickenLbl)
	fitSignCanvas(chSign, cw - 1.15, 0.76, chickenLbl, 120)
	-- 좌측 기하학 흰색/빨간 수탉 심볼(얼굴·만화 제외)
	local symU = divU + 0.56
	local symBody =
		Dress.box(F, "RoosterBody", symU, 3.04, 0.32, 0.025, 0.42, 0.42, { color = WHITE })
	symBody.Shape = Enum.PartType.Cylinder
	symBody.CFrame = F.cf
		* CFrame.new(Vector3.new(symU, 3.04, 0.32) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	Dress.box(F, "RoosterCrest", symU, 3.30, 0.325, 0.22, 0.11, 0.025, { color = rgb(218, 44, 42) })

	-- 2nd-angle mE7TZ6bNOdk8zGOtllH6Mw 실측: 우측 끝 노란 '의성마늘치킨' 에어간판(door=0.6 완전 이격!) + 우측 2층 세로 돌출간판
	inflatableColB2(F, h - 0.48, 0.85, 2.65, 0.56, {
		bodyCol = rgb(242, 206, 44),
		baseCol = rgb(36, 38, 42),
		bands = {
			{
				vRel = 0.86,
				h = 0.28,
				col = rgb(206, 42, 38),
				text = "의성마늘",
				textCol = WHITE,
			},
		},
		mainText = "마\n늘\n치\n킨",
		mainCol = rgb(28, 52, 118),
	})
	rectBlade(F, h - 0.18, 5.25, 0.44, 1.85, rgb(244, 236, 234), {
		{
			text = "의\n성\n마\n늘\n치\n킨",
			color = rgb(198, 42, 38),
			sy = 0.88,
			thick = 0.022,
		},
	}, { frameCol = rgb(186, 62, 58), lit = true, canvasH = 220 })

	-- 2~3층 창(측면 gridWindow 파트 절감!) + 2층 노출 수평 가스관 + 설비 + 옥상 (Gangnam4Street 29W 라바콘 중복 금지)
	for _, v in { 5.25, 8.35 } do
		Dress.window(F, -2.55, v, 2.25, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.55, v, 2.25, 1.4, { frame = frame, glass = glass, cols = 2 })
		sillStain(F, -2.55, v - 0.72, 2.25)
		sillStain(F, 2.55, v - 0.72, 2.25)
		gridWindow(b.left, 0, v, 2.2, 1.32, { frame = frame, glass = glass, cols = 2 })
		gridWindow(b.right, 0, v, 2.2, 1.32, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.box(
		F,
		"GasPipe2F29",
		0,
		3.88,
		0.055,
		b.W - 1.4,
		0.048,
		0.048,
		{ color = rgb(184, 188, 192), material = METAL }
	)
	gasMeterPipe(b.right, -b.D * 0.5 + 0.9, 4.0, rgb(184, 188, 192), { wOff = 0.1, meterCount = 2 })
	splitDownpipeB2(b.right, -b.D * 0.5 + 0.25, TOP - 0.1, 3.46, 0.10)
	wallUtils(F, {
		wOff = 0.09,
		cctv = { u = divU - 0.18, v = 2.48, yaw = 18 },
	})
	wallUtils(F, { wOff = 0.0, vents = { { u = 0.1, v = 4.22, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.44, stone, rgb(74, 76, 80))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.4, d = 7.6, su = 3.0, sd = 3.4, h = 2.55, look = stone },
		waterTank = { u = 2.6, d = 7.8, radius = 0.68, h = 1.48 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.2, d = 5.4 } },
	})
	flushPlate(F, divU - 0.28, 0.12, "29", 1.85)
end

-- 30 천년전통찻집: 차가운 회색 수평 홈 금속패널 1층(높은 파라펫+옥상 투광등 6기) +
-- 전면 반원 반투명 짙은 초록 어닝(흰 아치 리브) + 전면 0.78m 현무암 자연석 화단·4단 돌계단·상록 관목 6주 +
-- 좌측 독립 쌍지주 세로 '천년전통찻집' 간판.
-- 근거: mE7TZ6bNOdk8zGOtllH6Mw(173°) · PAIRS2/30
Gangnam4["강남4길 30"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 5.4
	local panel: Dress.Look = { color = rgb(154, 158, 164), family = "painted_concrete" }
	local rockLook: Dress.Look = { color = rgb(74, 72, 70), material = Enum.Material.Basalt }
	local stepStone: Dress.Look = { color = rgb(118, 114, 108), material = Enum.Material.Slate }
	local soilLook: Dress.Look = { color = rgb(68, 58, 50), material = Enum.Material.Ground }
	local teaFrame = rgb(40, 56, 48)
	local signMaroon = rgb(64, 34, 34)
	local signCream = rgb(242, 224, 186)

	Dress.mass(F, "TeaHouseBody", -h, h, 0, TOP, 0, b.D, panel)
	-- 수평 홈 금속패널 줄눈(비화강석이므로 wallJoints 정당 적용)
	wallJoints(F, -h + 0.06, h - 0.06, 2.7, TOP - 0.1, 0.44, 0, rgb(114, 118, 124), 0.015, {
		noVert = true,
		thick = 0.018,
	})
	for _, sf in { b.left, b.right } do
		wallJoints(
			sf,
			-sf.width * 0.48,
			sf.width * 0.48,
			0.4,
			TOP - 0.1,
			0.44,
			0,
			rgb(114, 118, 124),
			0.015,
			{
				noVert = true,
				thick = 0.016,
			}
		)
	end

	-- 상단 옥상 구스넥 투광등 6기(PAIRS2/30 실측)
	local lampList: { { u: number, v: number, col: Color3?, bulbCol: Color3? } } = {}
	for idx = 0, 5 do
		local lu = -h + 1.0 + (b.W - 2.0) * idx / 5
		table.insert(lampList, { u = lu, v = TOP - 0.16, col = INK, bulbCol = rgb(255, 232, 186) })
	end
	wallUtils(F, { wOff = 0.02, lamps = lampList })

	-- 우상단 흰색 테두리 직사각 간판('천년전통찻집', 전화번호 제외)
	signBox(F, h - 2.15, 4.35, 0.12, 2.75, 0.78, rgb(76, 80, 86), WHITE, {
		{ text = "천년전통찻집", color = rgb(44, 36, 34), sy = 0.68, thick = 0.025 },
	}, { depth = 0.12 })

	-- 1층 유리 전면(0.78m 돌단 위) + 세이지 틸 커튼 힌트 + 출입문 + 흰색 유리 글자
	local stepU = -1.15
	glazing(F, -h + 0.75, h - 0.75, 0.78, 2.72, 4, teaFrame, rgb(48, 72, 64), true)
	Dress.box(F, "TeaCurtainL", -3.1, 1.75, 0.145, 2.2, 1.76, 0.014, { color = rgb(86, 118, 104) })
	Dress.box(F, "TeaCurtainR", 2.1, 1.75, 0.145, 3.6, 1.76, 0.014, { color = rgb(86, 118, 104) })
	local Fterrace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0.78 * SPM, 0),
		width = F.width,
		parent = F.parent,
	}
	doorDetail(Fterrace, stepU, {
		walkable = false,
		width = 1.45,
		height = 1.92,
		wOff = 0.15,
		frameCol = teaFrame,
		leafCol = rgb(52, 74, 64),
		stepH = 0,
		noMat = true,
	})
	windowSticker(F, 2.05, 1.85, 0.22, 3.4, 0.44, nil, {
		{ text = "수제쌍화차 · 십전대보탕 · 대추차", color = WHITE, sy = 0.56 },
	}, { lit = false, solidGlass = true })
	windowSticker(F, -3.1, 1.85, 0.22, 2.1, 0.42, nil, {
		{ text = "천년전통찻집", color = signCream, sy = 0.62 },
	}, { lit = false, solidGlass = true })

	-- 전면 반원 반투명 짙은 초록 배럴 어닝(흰 아치 리브, -am 회전!)
	barrelAwningB2(F, 0, 3.42, b.W - 0.55, 0.96, 0.62, rgb(44, 108, 86), rgb(232, 234, 230), {
		valanceH = 0.16,
		trans = 0.18,
		ribStep = 0.92,
	})

	-- 전면 0.78m 현무암 자연석 화단(w=0..1.32, Gangnam4Street 카스토퍼 across=6.15 회피) + 4단 자연석 계단
	local rockPieces: { BasePart } = {}
	local leftBeds = {
		{ u = -h + 0.85, v = 0.39, w = 0.66, su = 1.65, sv = 0.78, sw = 1.28 },
		{ u = -h + 2.35, v = 0.36, w = 0.64, su = 1.45, sv = 0.72, sw = 1.22 },
		{ u = -h + 1.45, v = 0.28, w = 1.24, su = 1.15, sv = 0.56, sw = 0.38 },
	}
	local rightBeds = {
		{ u = 0.55, v = 0.38, w = 0.66, su = 1.65, sv = 0.76, sw = 1.26 },
		{ u = 2.25, v = 0.40, w = 0.64, su = 1.85, sv = 0.80, sw = 1.24 },
		{ u = 3.95, v = 0.36, w = 0.62, su = 1.65, sv = 0.72, sw = 1.20 },
		{ u = 1.45, v = 0.26, w = 1.24, su = 1.25, sv = 0.52, sw = 0.38 },
		{ u = 3.35, v = 0.28, w = 1.22, su = 1.15, sv = 0.56, sw = 0.36 },
	}
	for _, rk in leftBeds do
		table.insert(
			rockPieces,
			Dress.box(F, "RockL", rk.u, rk.v, rk.w, rk.su, rk.sv, rk.sw, rockLook)
		)
	end
	for _, rk in rightBeds do
		table.insert(
			rockPieces,
			Dress.box(F, "RockR", rk.u, rk.v, rk.w, rk.su, rk.sv, rk.sw, rockLook)
		)
	end
	safeWeld(F, rockPieces, "BasaltBoulderBank", rockLook, false, true)
	Dress.box(F, "SoilBedL", -h + 1.55, 0.76, 0.62, 2.9, 0.08, 1.08, soilLook, false)
	Dress.box(F, "SoilBedR", 2.25, 0.76, 0.62, 4.9, 0.08, 1.08, soilLook, false)

	-- 입구 4단 자연석 계단(u = -1.15, 0 -> 0.78m, 용접 1파트로 3파트 절감!)
	local stepPieces30: { BasePart } = {}
	for st = 1, 4 do
		local sv = st * 0.195
		local sw = 1.38 - (st - 1) * 0.30
		table.insert(
			stepPieces30,
			Dress.box(F, "StoneStep", stepU, sv - 0.09, sw * 0.5, 1.62, 0.18, sw, stepStone, false)
		)
	end
	safeWeld(F, stepPieces30, "TeaStoneSteps", stepStone, false, true)

	-- 상록 관목 6주(Grass + Shrub 명칭 -> MeshTemplates.placeShrub 실제 메시, 구체 금지)
	local shrubs: { { u: number, v: number, w: number, su: number, sv: number, col: Color3 } } = {
		{ u = -h + 1.05, v = 1.48, w = 0.68, su = 1.15, sv = 1.45, col = rgb(52, 86, 44) },
		{ u = -h + 2.35, v = 1.24, w = 0.72, su = 0.95, sv = 0.96, col = rgb(66, 102, 52) },
		{ u = 0.45, v = 1.22, w = 0.72, su = 0.96, sv = 0.94, col = rgb(60, 96, 48) },
		{ u = 1.65, v = 1.65, w = 0.68, su = 1.18, sv = 1.78, col = rgb(48, 82, 42) },
		{ u = 2.95, v = 1.38, w = 0.70, su = 1.05, sv = 1.22, col = rgb(68, 106, 54) },
		{ u = 4.15, v = 1.82, w = 0.66, su = 1.22, sv = 2.08, col = rgb(46, 78, 40) },
	}
	for _, sh in shrubs do
		Dress.box(F, "TeaShrub", sh.u, sh.v, sh.w, sh.su, sh.sv, sh.su * 0.85, {
			color = sh.col,
			material = Enum.Material.Grass,
		}, false)
	end

	-- 좌측 독립 쌍지주 세로 '천년전통찻집' 간판(3.75m 높이, w=1.08, 카스토퍼·에이프런 회피, 전화번호 제외)
	local postU, postW = -h + 0.12, 1.08
	local postLook: Dress.Look = { color = rgb(46, 44, 48), material = METAL }
	local postPieces: { BasePart } = {
		Dress.box(F, "VPostL", postU - 0.36, 1.88, postW, 0.065, 3.76, 0.065, postLook),
		Dress.box(F, "VPostR", postU + 0.36, 1.88, postW, 0.065, 3.76, 0.065, postLook),
		Dress.box(F, "VPostCap", postU, 3.78, postW, 0.84, 0.06, 0.14, postLook),
		Dress.box(F, "VPostBarB", postU, 0.78, postW, 0.78, 0.05, 0.08, postLook),
	}
	safeWeld(F, postPieces, "VerticalSignPosts", postLook, false, true)
	local vBoard = Dress.box(
		F,
		"VerticalSignBoard",
		postU,
		2.26,
		postW,
		0.66,
		2.86,
		0.10,
		{ color = signMaroon, material = METAL },
		false
	)
	local vLbl: { Dress.Label } = {
		{ text = "천\n년\n전\n통\n찻\n집", color = signCream, sy = 0.88, thick = 0.025 },
	}
	for _, yaw in { 0, math.pi } do
		local vf: Dress.Face = {
			cf = vBoard.CFrame * CFrame.Angles(0, yaw, 0),
			width = 0.66,
			parent = F.parent,
		}
		local vs = Dress.sign(vf, 0, 0, 0.058, 0.60, 2.74, nil, vLbl)
		fitSignCanvas(vs, 0.60, 2.74, vLbl, 240)
	end

	-- 측면 설비 + 옥상 + 주소판
	acUnit(b.right, -1.8, 0.347, 0.02, { ground = true, scale = 0.92 })
	downpipe(b.right, -b.D * 0.5 + 0.25, TOP - 0.1, rgb(134, 138, 144), { wOff = 0.02 })
	Dress.parapet(b, TOP, 0.45, panel, rgb(68, 72, 78))
	rooftopGear(b, TOP, {
		vents = { { u = -1.6, d = 5.2 }, { u = 1.8, d = 7.4 } },
		roofAC = { { u = 1.6, d = 6.2, count = 2 } },
	})
	flushPlate(F, h - 0.46, 0.04, "30", 2.18)
end

-- 33 안동 돼지국밥 정하점: 모서리 차가운 회색 화강석 2층, 남·동 감싸기 대형 흰 간판('안동 돼지국밥 정하점') +
-- 선명한 코발트블루 리브 어닝 + 1층 국밥 사진 패널(순대국밥·돼지국밥) + 2층 곡선 안전난간·위성안테나·세로 돌출간판.
-- 근거: uwBrVCY4Ql6hvHK7JLo8uA(353°) · N2kvKcAmVcP9zDTOsRplBA(263°) · zTIR4_tv_1Hc509DuGud2w(263°) · PAIRS2/33
Gangnam4["강남4길 33"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- 동(교차 골목, b.front, 폭 14.5m)
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남4길, 폭 10.7m, PAIRS2/33 주 시야)
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local eh, sh, TOP = E.width / 2, S.width / 2, 7.2
	local stone: Dress.Look = { color = rgb(144, 146, 152), family = "granite_panel" }
	local cobaltBlue = rgb(24, 54, 158)
	local signNavy = rgb(24, 48, 108)
	local frame, glass = WHITE, rgb(56, 82, 98)
	local door = b.doorU or 2.6
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(E, "UpperBody", -eh, eh, 3.4, TOP, 0, S.width, stone)
	if E == b.front then
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone, {
			{ u0 = r0 + 0.25, u1 = door - 0.95, v0 = 0.85, v1 = 2.45 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		})
		addFrontColliders(E, r0, r1, door, 2.52, stone)
		-- zTIR4_tv_1Hc509DuGud2w 실측: 동측(E) 1층 슬라이딩창 흰색 프레임 + 우측 녹색·노랑 트랜섬 띠(door=2.6 보존!)
		if r0 > -eh + 0.6 then
			glazing(E, -eh + 0.5, r0 - 0.05, 0.85, 2.45, 1, WHITE, rgb(164, 178, 178), true)
		end
		glazing(E, r0 + 0.25, door - 0.95, 0.85, 2.45, 2, WHITE, rgb(164, 178, 178), false)
		Dress.box(
			E,
			"EastTransomAccent",
			(r0 + 0.25 + door - 0.95) * 0.5,
			2.34,
			0.17,
			(door - 0.95) - (r0 + 0.25),
			0.18,
			0.02,
			{ color = rgb(52, 134, 72) },
			false
		)
		doorDetail(E, door, {
			walkable = true,
			width = 1.86,
			frameCol = INK,
			matCol = rgb(48, 50, 54),
			stepH = 0.08,
		})
	else
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone)
	end
	Dress.wall(S, "Stone1FS", -sh, sh, 0, 3.4, 0.14, stone)
	for _, f in { W, N } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 남측(강남4길, PAIRS2/33 정면): 어두운 유리 전면 + 중앙 양개 출입문 + 좌/우 국밥 사진 패널(순대국밥·돼지국밥)
	glazing(S, -sh + 0.85, sh - 0.85, 0.14, 2.45, 4, rgb(172, 176, 180), rgb(52, 56, 62), true)
	doorDetail(S, 0, {
		walkable = false,
		width = 1.85,
		height = 2.38,
		wOff = 0.16,
		frameCol = rgb(168, 172, 178),
		leafCol = rgb(58, 66, 74),
		stepH = 0.12,
		matCol = rgb(42, 44, 48),
	})
	dishCardB2(
		S,
		-2.25,
		1.32,
		0.22,
		1.55,
		1.65,
		rgb(228, 228, 224),
		rgb(44, 42, 40),
		rgb(154, 72, 48),
		"순대국밥",
		INK,
		false
	)
	dishCardB2(
		S,
		2.25,
		1.32,
		0.22,
		1.55,
		1.65,
		rgb(228, 228, 224),
		rgb(44, 42, 40),
		rgb(198, 176, 134),
		"돼지국밥",
		INK,
		false
	)
	-- 남측 우측 기둥 수도꼭지 수조 + 파란 고무호스 + 좌측 검정 바구니(PAIRS2/33 실측, CanCollide=false)
	Dress.box(S, "HoseBasin", sh - 0.65, 0.12, 0.32, 0.52, 0.22, 0.44, {
		color = rgb(148, 146, 142),
		material = Enum.Material.Concrete,
	}, false)
	Dress.box(S, "WallFaucet", sh - 0.65, 0.48, 0.24, 0.05, 0.05, 0.18, {
		color = rgb(176, 154, 88),
		material = METAL,
	}, false)
	local hose = Dress.box(S, "BlueHose", sh - 0.62, 0.18, 0.42, 0.06, 0.38, 0.38, {
		color = rgb(44, 96, 176),
	}, false)
	hose.Shape = Enum.PartType.Cylinder
	hose.CFrame = S.cf
		* CFrame.new(Vector3.new(sh - 0.62, 0.18, 0.42) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	Dress.box(
		S,
		"CornerBucket",
		-sh + 0.32,
		0.22,
		0.34,
		0.34,
		0.42,
		0.34,
		{ color = rgb(40, 42, 46) },
		false
	)

	-- 선명한 코발트블루 리브 어닝(PAIRS2/33)
	ribbedAwning(S, 0, 2.66, S.width - 0.42, 0.84, 0.30, cobaltBlue, rgb(44, 52, 74))

	-- 남·동 대형 흰 간판('안동 돼지국밥 정하점', 만화 돼지·전화번호 제외)
	local sSignW = S.width - 0.32
	signBox(S, 0, 3.24, 0.22, sSignW, 1.04, rgb(138, 142, 148), WHITE, {
		{
			text = '<font color="#C8282C">안동</font> 돼지국밥',
			color = INK,
			x = 0.54,
			y = 0.40,
			sx = 0.78,
			sy = 0.68,
			thick = 0.035,
		},
		{
			text = "정하점",
			color = signNavy,
			x = 0.82,
			y = 0.82,
			sx = 0.28,
			sy = 0.32,
			thick = 0.02,
		},
	}, { depth = 0.18 })
	-- 남측 좌측 녹색 원형 배지(비상표 기하학 원형 마크, signBox 전면 w=0.40 바깥에 밀착)
	local badgeU = -sSignW * 0.42
	local badge = Dress.box(
		S,
		"GreenBadge",
		badgeU,
		3.24,
		0.412,
		0.024,
		0.78,
		0.78,
		{ color = rgb(42, 132, 68) }
	)
	badge.Shape = Enum.PartType.Cylinder
	badge.CFrame = S.cf
		* CFrame.new(Vector3.new(badgeU, 3.24, 0.412) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local badgeIn = Dress.box(
		S,
		"GreenBadgeIn",
		badgeU,
		3.24,
		0.426,
		0.016,
		0.56,
		0.56,
		{ color = rgb(240, 236, 224) }
	)
	badgeIn.Shape = Enum.PartType.Cylinder
	badgeIn.CFrame = S.cf
		* CFrame.new(Vector3.new(badgeU, 3.24, 0.426) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)

	signBox(E, -1.2, 3.24, 0.22, 9.4, 1.04, rgb(138, 142, 148), WHITE, {
		{
			text = '<font color="#C8282C">안동</font> 돼지국밥',
			color = INK,
			x = 0.44,
			sx = 0.72,
			sy = 0.68,
			thick = 0.035,
		},
		{ text = "정하점", color = signNavy, x = 0.86, sx = 0.22, sy = 0.40, thick = 0.02 },
	}, { depth = 0.18 })

	-- 2층 창 + 곡선형 은색 안전난간 + 좌측 위성접시 + 우측 흰 세로 돌출간판(PAIRS2/33 실측)
	Dress.window(S, 0, 5.25, 4.5, 1.6, { frame = frame, glass = glass, cols = 3 })
	sillStain(S, 0, 4.44, 4.5)
	weldRail(S, 0, 4.46, 4.7, 0.88, rgb(164, 168, 174), 0.16, "CurvedSafetyRail", false)
	-- 안전난간 중앙 장식 원형 링(용접)
	local ringLook: Dress.Look = { color = rgb(164, 168, 174), material = METAL }
	local ringPieces: { BasePart } = {}
	for idx = -4, 4 do
		local ru = idx * 0.50
		table.insert(
			ringPieces,
			Dress.box(S, "RailDecoT", ru, 5.06, 0.17, 0.22, 0.03, 0.03, ringLook)
		)
		table.insert(
			ringPieces,
			Dress.box(S, "RailDecoB", ru, 4.74, 0.17, 0.22, 0.03, 0.03, ringLook)
		)
	end
	safeWeld(S, ringPieces, "RailDecoRings", ringLook, false, false)
	-- 좌측 흰색 위성 안테나(PAIRS2/33)
	local dishU, dishV = -2.65, 5.18
	local dish = Dress.box(
		S,
		"SatDish",
		dishU,
		dishV,
		0.34,
		0.06,
		0.56,
		0.56,
		{ color = WHITE, material = METAL }
	)
	dish.Shape = Enum.PartType.Cylinder
	dish.CFrame = S.cf
		* CFrame.new(Vector3.new(dishU, dishV, 0.34) * SPM)
		* CFrame.Angles(0.22, math.pi * 0.5 - 0.35, 0)
	Dress.box(S, "SatArm", dishU + 0.08, dishV - 0.05, 0.18, 0.04, 0.04, 0.34, {
		color = rgb(142, 146, 152),
		material = METAL,
	})
	-- 우상단 흰색 세로 돌출간판('돼지국밥')
	rectBlade(S, sh - 0.24, 5.12, 0.56, 2.08, WHITE, {
		{ text = "돼\n지\n국\n밥", color = INK, sy = 0.86, thick = 0.025 },
	}, { frameCol = rgb(146, 150, 156) })

	gridWindow(E, -2.5, 5.2, 3.0, 1.45, { frame = frame, glass = glass, cols = 2 })
	gridWindow(E, 4.4, 5.2, 2.6, 1.85, { frame = frame, glass = glass, cols = 2 })
	sillStain(E, -2.5, 4.46, 3.0)
	gridWindow(W, 0, 5.2, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })
	gridWindow(N, 0, 5.2, 2.4, 1.35, { frame = frame, glass = glass, cols = 2 })

	-- 동측 좌단(남동 모서리 뒤) 실외기(PAIRS2/33 우측 실측, door=2.6 과 8m 이상 이격) + 배관 + 옥상
	acUnit(E, -eh + 0.78, 0.353, 0.14, { ground = true, scale = 0.94, doubleStack = true })
	splitDownpipeB2(E, eh - 0.22, TOP - 0.1, 3.46, 0.14)
	splitDownpipeB2(W, W.width * 0.5 - 0.25, TOP - 0.1, 3.46, 0.10)
	wallUtils(E, { wOff = 0.14, meterBox = { u = eh - 1.2, v = 1.45 } })
	wallUtils(E, { wOff = 0.0, vents = { { u = -0.5, v = 4.15, size = 0.24 } } })
	Dress.parapet(b, TOP, 0.44, stone, rgb(74, 76, 80))
	rooftopGear(b, TOP, {
		faces = { front = E, right = S, back = W, left = N },
		penthouse = { u = 2.8, d = 6.2, su = 3.0, sd = 3.2, h = 2.45, look = stone },
		waterTank = { u = -3.0, d = 6.8, radius = 0.66, h = 1.42 },
		guardrail = { height = 0.86 },
		vents = { { u = 0, d = 5.2 } },
	})
	flushPlate(S, -sh + 0.42, 0.14, "33", 2.08)
end

-- 34 정마루 · 美 STUDIO: 어두운 회색 화강석 3층(우측 짙은 차콜 세로 홈 코너 필라스터) +
-- 2~3층 돌출 흑회색 창테+샴페인골드 창틀 + 1층 흑색 화강석 기둥·인방 + '美 STUDIO' / '정 마 루'(붉은 인장) +
-- 우측 전면 흰색-노랑 띠 대형 '칼국수' 에어간판 + 적갈색 헤링본 포어코트 + 흰 화분 3개.
-- 근거: Wt-MdhZSK9ClYth9pAFIEw(173°) · PAIRS2/34 · AUDIT.md L227
Gangnam4["강남4길 34"] = function(model: Model)
	local b = safeOpen(model, { doorAt = -2.4 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(128, 124, 126), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(40, 38, 42), family = "slate_stone" }
	local darkSurround: Dress.Look = { color = rgb(54, 54, 58), family = "granite_panel" }
	local trimGrey: Dress.Look = { color = rgb(144, 144, 148), material = METAL }
	local silverFrame = rgb(174, 178, 182)
	local goldFrame, glass = rgb(154, 136, 76), rgb(56, 72, 82)
	local door = b.doorU or -2.4
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, blackGranite)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 우측 상부 짙은 차콜 세로 홈 코너 필라스터(PAIRS2/34 실측)
	Dress.box(
		F,
		"CornerPilaster",
		h - 0.34,
		(3.4 + TOP) * 0.5,
		0.04,
		0.68,
		TOP - 3.4,
		0.12,
		darkSurround
	)
	local flutePieces: { BasePart } = {}
	for _, fu in { h - 0.52, h - 0.34, h - 0.16 } do
		table.insert(
			flutePieces,
			Dress.box(
				F,
				"PFlute",
				fu,
				(3.4 + TOP) * 0.5,
				0.105,
				0.045,
				TOP - 3.45,
				0.03,
				{ color = rgb(30, 30, 34) }
			)
		)
	end
	safeWeld(F, flutePieces, "PilasterFlutes", { color = rgb(30, 30, 34) }, false, false)

	-- 1층 흑색 화강석 기둥·인방 + 유리 전면
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, blackGranite, {
		{ u0 = -h + 0.38, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.38, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, blackGranite)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, -h + 0.38, door - 0.95, 0.08, 2.48, 2, silverFrame, rgb(44, 48, 52), false)
	glazing(F, door + 0.95, h - 0.38, 0.08, 2.48, 3, silverFrame, rgb(44, 48, 52), false)
	doorDetail(F, door, {
		walkable = true,
		width = 1.86,
		frameCol = rgb(44, 44, 48),
		matCol = rgb(172, 38, 44),
		stepH = 0.06,
	})

	-- 1층 흑색 화강석 돌출 인방 + 수평 은회색 홈 띠 2줄
	Dress.box(F, "BlackBand", 0, 2.98, 0.18, b.W + 0.08, 0.92, 0.18, blackGranite)
	Dress.box(F, "BlackTrimT", 0, 3.38, 0.275, b.W + 0.08, 0.03, 0.02, trimGrey)
	Dress.box(F, "BlackTrimB", 0, 2.58, 0.275, b.W + 0.08, 0.03, 0.02, trimGrey)

	-- uwBrVCY4 실측: 좌·중앙 넓은 'DRAW 美 STUDIO' + 우측 반부 '정 마 루'(붉은 인장) + 최우측 소형 코너 명판(door=-2.4 완전 보존!)
	local studioW = math.min(3.6, math.max(2.4, h - 1.2))
	signBox(F, -h + studioW * 0.5 + 0.35, 2.98, 0.26, studioW, 0.68, rgb(76, 78, 82), WHITE, {
		{ text = "DRAW 美 STUDIO", color = rgb(48, 50, 56), sy = 0.66, thick = 0.024 },
	}, { depth = 0.12, canvasH = 112 })
	-- 좌측 DRAW 美 STUDIO 수직 블라인드 느낌 유리(문 왼쪽 구간)
	if (door - 0.95) - (-h + 0.38) > 0.8 then
		local blindMid = (-h + 0.38 + door - 0.95) * 0.5
		local blindW = (door - 0.95) - (-h + 0.38) - 0.12
		Dress.box(
			F,
			"StudioBlind",
			blindMid,
			1.28,
			0.165,
			blindW,
			2.22,
			0.015,
			{ color = rgb(198, 200, 198) }
		)
	end
	local mainU = math.min(2.6, h - 1.85)
	signBox(F, mainU, 2.98, 0.28, 2.85, 0.78, rgb(68, 70, 74), WHITE, {
		{ text = "정 마 루", color = INK, sy = 0.74, thick = 0.035 },
	}, { depth = 0.14 })
	-- '정 마 루' 우하단 붉은 정사각 인장 도장 + 우단 소형 코너 명판
	Dress.box(
		F,
		"JeongmaruSeal",
		mainU + 1.18,
		2.74,
		0.448,
		0.14,
		0.14,
		0.014,
		{ color = rgb(188, 36, 40) }
	)
	signBox(F, h - 0.45, 2.98, 0.26, 0.68, 0.56, rgb(36, 38, 42), WHITE, {
		{ text = "정마루", color = INK, sy = 0.68 },
	}, { depth = 0.08, trim = 0.02, lit = false, canvasH = 104 })

	-- 유리 내부 파란 OPEN 네온 + 6종 요리 메뉴판 + 우측 흰색 원통 화분 3개(door=-2.4 완전 이격)
	local menuU = math.min(door + 1.95, h - 2.45)
	windowSticker(F, menuU - 0.15, 1.96, 0.17, 0.72, 0.30, rgb(24, 28, 38), {
		{ text = "OPEN", color = rgb(44, 136, 248), sy = 0.72, thick = 0.02 },
	}, { lit = true })
	menuBoard(F, menuU, 1.04, 0.175, 1.48, 0.94, rgb(62, 64, 68), WHITE, {
		{ text = "칼국수 · 들깨수제비", color = INK, y = 0.28, sy = 0.34, thick = 0.02 },
		{
			text = "콩국수 · 손만두 · 불고기",
			color = rgb(156, 44, 42),
			y = 0.72,
			sy = 0.28,
		},
	}, { lit = false })
	local potSpots: { { u: number, w: number?, potCol: Color3?, leafCol: Color3?, size: number? } } =
		{}
	for idx = 0, 2 do
		local pu = math.min(door + 3.15 + idx * 0.56, h - 1.35 - (2 - idx) * 0.45)
		if pu > door + 1.45 and pu < h - 1.05 then
			table.insert(potSpots, {
				u = pu,
				w = 0.42,
				potCol = WHITE,
				leafCol = rgb(58, 102, 48),
				size = 0.88,
			})
		end
	end
	if #potSpots > 0 then
		streetProps(F, { pots = potSpots })
	end

	-- 우측 전면 상징 대형 에어간판('칼국수' 흰 몸체 + 상/하 노란 띠, CanCollide=false, door=-2.4 완전 이격)
	inflatableColB2(F, h - 0.58, 1.32, 2.95, 0.64, {
		bodyCol = WHITE,
		baseCol = rgb(34, 36, 40),
		bands = {
			{
				vRel = 0.84,
				h = 0.34,
				col = rgb(236, 206, 32),
				text = "들깨칼국수",
				textCol = INK,
			},
			{
				vRel = 0.12,
				h = 0.32,
				col = rgb(236, 206, 32),
				text = "콩국수·불고기",
				textCol = INK,
			},
		},
		mainText = "칼\n국\n수",
		mainCol = rgb(206, 34, 38),
	})
	-- 전면 적갈색 보도블록 포어코트 오버레이(PAIRS2/34 실측, CanCollide=false)
	local paver = Dress.box(
		F,
		"BrickForecourt34",
		0,
		0.014,
		0.95,
		b.W + 0.1,
		0.02,
		1.75,
		{ color = rgb(146, 108, 100), material = Enum.Material.Pavement },
		false
	)
	paver.MaterialVariant = "RoPavingBlock"
	paver.CastShadow = false

	-- 2~3층 샴페인골드 창틀 + 두꺼운 흑회색 돌출 석재 창테(PAIRS2/34 핵심 특징) + 측면 창
	local winSpan = math.min(2.3, (b.W - 2.6) * 0.44)
	local winOffsets = if b.W >= 11.2
		then { -h + 1.75, -0.35, h - 2.35 }
		else { -h + 2.15, h - 2.65 }
	for _, v in { 5.25, 8.35 } do
		for _, wu in winOffsets do
			-- 돌출 흑회색 석재 창테(상/하/좌/우 용접)
			local sPieces: { BasePart } = {
				Dress.box(F, "WsT", wu, v + 0.78, 0.08, winSpan + 0.28, 0.14, 0.16, darkSurround),
				Dress.box(F, "WsB", wu, v - 0.78, 0.08, winSpan + 0.28, 0.14, 0.16, darkSurround),
				Dress.box(
					F,
					"WsL",
					wu - winSpan * 0.5 - 0.07,
					v,
					0.08,
					0.14,
					1.44,
					0.16,
					darkSurround
				),
				Dress.box(
					F,
					"WsR",
					wu + winSpan * 0.5 + 0.07,
					v,
					0.08,
					0.14,
					1.44,
					0.16,
					darkSurround
				),
			}
			safeWeld(F, sPieces, "WindowSurround", darkSurround, false, true)
			Dress.window(F, wu, v, winSpan, 1.42, { frame = goldFrame, glass = glass, cols = 2 })
			sillStain(F, wu, v - 0.86, winSpan)
		end
		gridWindow(b.left, 0, v, 2.2, 1.32, { frame = goldFrame, glass = glass, cols = 2 })
		gridWindow(b.right, 0, v, 2.2, 1.32, { frame = goldFrame, glass = glass, cols = 2 })
	end

	-- 배관·설비·옥상
	splitDownpipeB2(b.left, b.D * 0.5 - 0.25, TOP - 0.1, 3.46, 0.10)
	wallUtils(F, {
		wOff = 0.14,
		cctv = { u = h - 0.22, v = 2.52, yaw = -20 },
	})
	wallUtils(F, { wOff = 0.0, vents = { { u = 0, v = 4.2, size = 0.22 } } })
	wallUtils(b.right, { wOff = 0.1, meterBox = { u = -2.2, v = 1.45 } })
	Dress.parapet(b, TOP, 0.44, stone, rgb(64, 66, 70))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.2, d = 7.4, su = 3.0, sd = 3.2, h = 2.55, look = stone },
		waterTank = { u = 2.4, d = 7.6, radius = 0.66, h = 1.45 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.2, d = 5.4 } },
	})
	flushPlate(F, h - 0.44, 0.16, "34", 1.98)
end

-- 38 속초생선찜: 중회색 화강석 3층(2층 노출 은색 가스관) + 1층 흑갈색 화강석 기둥·인방 +
-- 대형 백색 채널문자 '속초생선찜' + 좌/우 사각 요리 사진 라이트박스 + 코발트블루+라임그린 하단 시트지 +
-- 좌측 전면 대형 빨간 '속초 생선찜' 에어간판(철제 가대) + 목재 피크닉 테이블.
-- 근거: kfNG5lVkmXbW_CkSGXgRcA(173°) · PAIRS2/38
Gangnam4["강남4길 38"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(138, 136, 138), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(40, 36, 40), family = "slate_stone" }
	local silverFrame = rgb(174, 178, 182)
	local cobaltVinyl = rgb(24, 86, 196)
	local limeBand = rgb(124, 184, 54)
	local frame, glass = WHITE, rgb(56, 78, 92)
	local door = b.doorU or 2.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, darkGranite)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, darkGranite, {
		{ u0 = r0 + 0.35, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkGranite)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, r0 + 0.35, door - 0.95, 0.08, 2.48, 4, silverFrame, rgb(42, 60, 82), false)
	glazing(F, door + 0.95, r1 - 0.35, 0.08, 2.48, 2, silverFrame, rgb(42, 60, 82), false)
	-- 은색 수평 중간 트랜섬 바(v = 1.48)
	Dress.box(
		F,
		"TransomL",
		(r0 + 0.35 + door - 0.95) * 0.5,
		1.48,
		0.155,
		(door - 0.95) - (r0 + 0.35),
		0.055,
		0.06,
		{ color = silverFrame, material = METAL }
	)
	Dress.box(
		F,
		"TransomR",
		(door + 0.95 + r1 - 0.35) * 0.5,
		1.48,
		0.155,
		(r1 - 0.35) - (door + 0.95),
		0.055,
		0.06,
		{ color = silverFrame, material = METAL }
	)
	doorDetail(F, door, {
		walkable = true,
		width = 1.86,
		frameCol = silverFrame,
		matCol = rgb(52, 54, 58),
		stepH = 0.06,
	})

	-- 하단 코발트블루 시트지 + 라임그린 상단 물결 띠 + '속초 생선찜' 흰 글자(문 구간 제외, 전화번호 제외)
	local function addFishVinyl(u0: number, u1: number)
		local span = u1 - u0 - 0.1
		if span < 0.7 then
			return
		end
		local mid = (u0 + u1) * 0.5
		Dress.box(F, "BlueDecal", mid, 0.72, 0.165, span, 1.24, 0.015, { color = cobaltVinyl })
		Dress.box(F, "LimeStripe", mid, 1.38, 0.17, span, 0.11, 0.016, { color = limeBand })
		windowSticker(F, mid, 0.74, 0.18, span * 0.9, 0.44, nil, {
			{
				text = "속초  생선찜  ·  가오리찜",
				color = WHITE,
				sy = 0.62,
				thick = 0.02,
			},
		}, { lit = false })
	end
	addFishVinyl(r0 + 0.35, door - 0.95)
	addFishVinyl(door + 0.95, r1 - 0.35)

	-- 1층 흑갈색 화강석 인방 + 대형 백색 채널문자 '속초생선찜' + 좌/우 요리 사진 라이트박스 2개(PAIRS2/38)
	Dress.box(F, "DarkFascia", 0, 2.98, 0.18, b.W + 0.06, 0.92, 0.18, darkGranite)
	local mainLbl: { Dress.Label } = {
		{
			text = "속초생선찜",
			color = WHITE,
			sy = 0.80,
			stroke = rgb(24, 26, 30),
			thick = 0.035,
		},
	}
	local mainSign = Dress.sign(F, 0, 3.00, 0.295, 4.65, 0.78, nil, mainLbl)
	fitSignCanvas(mainSign, 4.65, 0.78, mainLbl, 120)
	dishCardB2(
		F,
		-2.88,
		3.00,
		0.29,
		0.78,
		0.76,
		rgb(236, 224, 218),
		rgb(52, 42, 40),
		rgb(198, 46, 38),
		nil,
		nil,
		true
	)
	dishCardB2(
		F,
		2.88,
		3.00,
		0.29,
		0.78,
		0.76,
		rgb(232, 222, 238),
		rgb(186, 178, 194),
		rgb(146, 98, 168),
		nil,
		nil,
		true
	)

	-- 좌측 전면 대형 빨간 '속초 생선찜' 에어간판(철제 가대, 전화번호 제외) + 소형 목재 피크닉 테이블 + 좌측 카스토퍼 3조
	inflatableColB2(F, -h + 0.56, 1.42, 3.25, 0.72, {
		bodyCol = rgb(206, 32, 38),
		baseCol = rgb(58, 62, 68),
		steelStand = true,
		mainText = "속\n초\n생\n선\n찜",
		mainCol = rgb(246, 214, 42),
		mainStroke = rgb(44, 24, 22),
	})
	-- 소형 목재 피크닉 벤치(u = -h + 1.65, door=2.6 과 5m 이상 이격, CanCollide=false)
	local tabU, tabW = -h + 1.65, 0.92
	local woodLook: Dress.Look = { color = rgb(98, 68, 46), material = WOOD }
	local tabPieces: { BasePart } = {
		Dress.box(F, "PtTop", tabU, 0.68, tabW, 1.08, 0.05, 0.56, woodLook),
		Dress.box(F, "PtSeatF", tabU, 0.40, tabW + 0.40, 1.08, 0.04, 0.22, woodLook),
		Dress.box(F, "PtSeatB", tabU, 0.40, tabW - 0.40, 1.08, 0.04, 0.22, woodLook),
		Dress.box(F, "PtLegL", tabU - 0.42, 0.34, tabW, 0.06, 0.68, 0.88, woodLook),
		Dress.box(F, "PtLegR", tabU + 0.42, 0.34, tabW, 0.06, 0.68, 0.88, woodLook),
	}
	safeWeld(F, tabPieces, "WoodPicnicTable38", woodLook, false, true)
	-- 좌·중앙 고무 카스토퍼 3조(door=2.6 ± 1.35m 완전 회피)
	for _, su in { -2.5, -1.0, 0.5 } do
		if math.abs(su - door) > 1.55 then
			Dress.box(
				F,
				"WheelStop38",
				su,
				0.05,
				0.62,
				0.58,
				0.09,
				0.15,
				{ color = INK, material = Enum.Material.Rubber },
				false
			)
		end
	end

	-- 2~3층 창 + 2층 노출 은색 가스배관 + 설비 + 옥상
	for _, v in { 5.25, 8.35 } do
		Dress.window(F, -3.5, v, 2.25, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 0, v, 2.25, 1.4, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 3.5, v, 2.25, 1.4, { frame = frame, glass = glass, cols = 2 })
		sillStain(F, -3.5, v - 0.72, 2.25)
		sillStain(F, 0, v - 0.72, 2.25)
		sillStain(F, 3.5, v - 0.72, 2.25)
		Dress.window(b.left, 0, v, 2.2, 1.32, { frame = frame, glass = glass, cols = 2 })
		Dress.window(b.right, 0, v, 2.2, 1.32, { frame = frame, glass = glass, cols = 2 })
	end
	Dress.box(
		F,
		"GasPipe2F38",
		-0.8,
		3.86,
		0.055,
		b.W - 2.4,
		0.05,
		0.05,
		{ color = rgb(184, 188, 192), material = METAL }
	)
	gasMeterPipe(b.left, b.D * 0.5 - 0.9, 4.0, rgb(184, 188, 192), { wOff = 0.1, meterCount = 2 })
	splitDownpipeB2(b.left, b.D * 0.5 - 0.25, TOP - 0.1, 3.46, 0.10)
	wallUtils(F, {
		wOff = 0.14,
		cctv = { u = h - 0.24, v = 2.52, yaw = -22 },
	})
	wallUtils(F, { wOff = 0.0, vents = { { u = 1.6, v = 4.2, size = 0.22 } } })
	Dress.parapet(b, TOP, 0.44, stone, rgb(74, 76, 80))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.4, d = 7.4, su = 3.0, sd = 3.4, h = 2.55, look = stone },
		waterTank = { u = 2.6, d = 7.6, radius = 0.68, h = 1.48 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.2, d = 5.2 } },
	})
	flushPlate(F, r1 - 0.18, 0.16, "38", 1.98)
end

-- 40 찐짬뽕 · 와우궁 양평해장국 정하점: 차분한 분홍빛 회색 화강석 3층 + 로즈토프 1층 기둥·인방 +
-- 우측(서, +u) 격자 멀리언 파란 계단실 커튼월 + 좌측 흰 간판('찐짬뽕' 붉은 글자+상단 스포트라이트 3기+3종 요리 시트지) +
-- 우측 3색 분할 배너('와우궁[노랑] | 양평해장국 정하점[빨강] | OPEN 예정[검정]') + 하단 노란 메뉴 시트지.
-- 근거: NaIBg0VFXaZNFLJnClroLA(173°) · PAIRS2/40
Gangnam4["강남4길 40"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(154, 146, 144), family = "granite_panel" }
	local rose1F: Dress.Look = { color = rgb(142, 114, 104), family = "granite_panel" }
	local silverFrame = rgb(176, 180, 186)
	local crimson = rgb(186, 28, 36)
	local vividYellow = rgb(226, 204, 42)
	local frame, glass = WHITE, rgb(58, 96, 134)
	local door = b.doorU or 2.6
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, rose1F)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, rose1F, {
		{ u0 = r0 + 0.35, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 2.35, v0 = 0.08, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, rose1F)
	for _, f in { b.left, b.right, b.back } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end
	glazing(F, r0 + 0.35, door - 0.95, 0.08, 2.48, 3, silverFrame, rgb(48, 44, 44), false)
	glazing(F, door + 0.95, h - 2.35, 0.08, 2.48, 2, silverFrame, rgb(48, 44, 44), false)
	if r0 > -h + 0.5 then
		glazing(F, -h + 0.35, r0 - 0.05, 0.08, 2.48, 2, silverFrame, rgb(48, 44, 44), true)
	end
	doorDetail(F, door, {
		walkable = true,
		width = 1.86,
		frameCol = silverFrame,
		matCol = rgb(58, 56, 54),
		stepH = 0.06,
	})

	-- 좌측 점포('찐짬뽕'): 흰 간판(붉은 '찐짬뽕' + '완전 찐이야~', 전화번호 제외) + 상단 스포트라이트 3기 + 붉은 요리 시트지 3종
	local jjinL, jjinR = -h + 0.25, -1.65
	local jjinMid, jjinW = (jjinL + jjinR) * 0.5, jjinR - jjinL
	signBox(F, jjinMid, 3.12, 0.24, jjinW, 1.04, rgb(134, 130, 128), WHITE, {
		{ text = "완전 찐이야~", color = INK, y = 0.18, sy = 0.22 },
		{ text = "찐짬뽕", color = crimson, y = 0.60, sy = 0.70, thick = 0.035 },
	}, { depth = 0.18 })
	wallUtils(F, {
		wOff = 0.0,
		lamps = {
			{ u = jjinMid - jjinW * 0.34, v = 3.74, col = INK, bulbCol = rgb(255, 236, 198) },
			{ u = jjinMid, v = 3.74, col = INK, bulbCol = rgb(255, 236, 198) },
			{ u = jjinMid + jjinW * 0.34, v = 3.74, col = INK, bulbCol = rgb(255, 236, 198) },
		},
	})
	-- 찐짬뽕 1층 붉은 하단 시트지 + 3종 원형 그릇 카드(찐짬뽕·탕수육·짜장) + 빨간 매트
	local jjinGlassL = -h + 0.45
	local jjinGlassR = -1.78
	local jjinSpan = jjinGlassR - jjinGlassL
	if jjinSpan > 2.4 then
		local cellW = jjinSpan / 3
		local dishSpecs = {
			{ name = "찐짬뽕", soup = rgb(196, 46, 32) },
			{ name = "탕수육", soup = rgb(208, 152, 66) },
			{ name = "짜장", soup = rgb(52, 38, 34) },
		}
		for idx, ds in dishSpecs do
			local du = jjinGlassL + cellW * (idx - 0.5)
			local isSolid = du < r0
			local dw = if isSolid then 0.22 else 0.175
			dishCardB2(
				F,
				du,
				0.78,
				dw,
				cellW - 0.08,
				1.24,
				crimson,
				WHITE,
				ds.soup,
				ds.name,
				WHITE,
				false
			)
		end
		Dress.box(F, "JjinMat", jjinGlassR - 0.42, 0.015, 0.52, 0.88, 0.022, 0.56, {
			color = crimson,
			material = Enum.Material.Fabric,
		}, false)
	end

	-- 우측 점포('와우궁 양평해장국 정하점'): 3색 분할 배너(노랑 '와우궁' | 빨강 '양평해장국 정하점' | 검정 'OPEN 예정', 전화번호 제외)
	local wowL, wowR = -1.52, h - 2.28
	local wowW = wowR - wowL
	local sec1W = wowW * 0.24
	local sec3W = wowW * 0.17
	local sec2W = wowW - sec1W - sec3W
	local sec1U = wowL + sec1W * 0.5
	local sec2U = wowL + sec1W + sec2W * 0.5
	local sec3U = wowR - sec3W * 0.5
	Dress.box(F, "WowCase", (wowL + wowR) * 0.5, 3.12, 0.22, wowW + 0.1, 1.12, 0.18, {
		color = rgb(44, 42, 46),
		material = METAL,
	})
	local s1 = Dress.sign(F, sec1U, 3.12, 0.34, sec1W - 0.03, 1.04, vividYellow, {
		{ text = "와우궁", color = crimson, sy = 0.72, thick = 0.03 },
	})
	fitSignCanvas(
		s1,
		sec1W - 0.03,
		1.04,
		{ { text = "와우궁", color = crimson, sy = 0.72 } },
		120
	)
	local s2Lbl: { Dress.Label } = {
		{
			text = "양평해장국",
			color = WHITE,
			x = 0.39,
			y = 0.42,
			sx = 0.70,
			sy = 0.70,
			thick = 0.035,
		},
		{
			text = "정하동 우체국 뒷편",
			color = rgb(246, 236, 212),
			x = 0.44,
			y = 0.84,
			sx = 0.78,
			sy = 0.22,
		},
	}
	local s2 = Dress.sign(F, sec2U, 3.12, 0.34, sec2W - 0.03, 1.04, crimson, s2Lbl)
	fitSignCanvas(s2, sec2W - 0.03, 1.04, s2Lbl, 120)
	-- 빨강 배너 우측 노란 사각 배지('정하점', s2 전면 w=0.39 바깥에 얇게 밀착)
	local tagU = sec2U + sec2W * 0.37
	local tagS = Dress.sign(F, tagU, 3.18, 0.405, sec2W * 0.22, 0.54, vividYellow, {
		{ text = "정하점", color = crimson, sy = 0.72, thick = 0.025 },
	})
	tagS.Size = Vector3.new(sec2W * 0.22, 0.54, 0.026) * SPM
	tagS.CFrame = F.cf * CFrame.new(Vector3.new(tagU, 3.18, 0.405) * SPM)
	fitSignCanvas(
		tagS,
		sec2W * 0.22,
		0.54,
		{ { text = "정하점", color = crimson, sy = 0.72 } },
		104
	)
	local s3Lbl: { Dress.Label } = {
		{ text = "OPEN", color = vividYellow, y = 0.30, sy = 0.46, thick = 0.025 },
		{ text = "예정", color = WHITE, y = 0.72, sy = 0.46, thick = 0.025 },
	}
	local s3 = Dress.sign(F, sec3U, 3.12, 0.34, sec3W - 0.03, 1.04, rgb(28, 30, 34), s3Lbl)
	fitSignCanvas(s3, sec3W - 0.03, 1.04, s3Lbl, 104)
	-- 우측 소형 암회색 돌출 간판(PAIRS2/40)
	rectBlade(F, wowR + 0.04, 3.04, 0.64, 0.48, rgb(42, 44, 48), {
		{ text = "해장국", color = rgb(242, 224, 174), sy = 0.68 },
	}, { frameCol = INK, lit = false })

	-- 와우궁 1층 하단 노란 메뉴 시트지 + 상단 실내 가격표(문 구간 제외, 전화번호 제외)
	local function addWowYellow(u0: number, u1: number, menuText: string)
		local span = u1 - u0 - 0.1
		if span < 0.65 then
			return
		end
		local mid = (u0 + u1) * 0.5
		Dress.box(F, "WowYellowFilm", mid, 0.70, 0.165, span, 1.18, 0.015, { color = vividYellow })
		windowSticker(F, mid, 0.72, 0.18, span * 0.9, 0.68, nil, {
			{ text = menuText, color = INK, sy = 0.52 },
		}, { lit = false })
	end
	addWowYellow(
		-1.52,
		door - 0.95,
		"선지해장국 · 내장탕\n소머리국밥 · 황태해장국"
	)
	addWowYellow(door + 0.95, h - 2.35, "뼈해장국 · 냉면\n수육 · 전골")
	if (door - 0.95) - -1.52 > 1.4 then
		menuBoard(
			F,
			(-1.52 + door - 0.95) * 0.5,
			1.90,
			0.175,
			1.55,
			0.78,
			rgb(54, 56, 62),
			rgb(36, 38, 44),
			{
				{
					text = "양평해장국  ·  내장탕",
					color = vividYellow,
					y = 0.30,
					sy = 0.34,
				},
				{ text = "소머리국밥  ·  뼈해장국", color = WHITE, y = 0.72, sy = 0.32 },
			},
			{ lit = false }
		)
	end
	-- 와우궁 우측 실외기 1대(PAIRS2/40 실측, 좌측 끝이 door=2.6+1.35m 바깥 보장, w<=0.52로 Gangnam4Street 40E 회피)
	local acU40 = if (h - 2.68) - door >= 1.78 then (h - 2.68) else -1.15
	acUnit(F, acU40, 0.341, 0.16, { ground = true, scale = 0.90 })

	-- 우측(서, +u) 주거 로비 캐노피·유리 현관 + 다층 파란 계단실 커튼월(은색 격자 멀리언 용접)
	local stU = h - 1.15
	Dress.box(F, "LobbyCanopy40", stU, 3.44, 0.28, 2.15, 0.24, 0.56, rose1F)
	doorDetail(F, stU, {
		walkable = false,
		width = 1.65,
		height = 2.42,
		wOff = 0.14,
		frameCol = silverFrame,
		leafCol = rgb(62, 86, 108),
		stepH = 0.08,
		noMat = true,
	})
	Dress.box(F, "StairGlass", stU, 7.0, 0.05, 1.92, 6.7, 0.04, {
		color = rgb(72, 130, 174),
		reflect = 0.26,
	})
	local cwLook: Dress.Look = { color = silverFrame, material = METAL }
	local cwPieces: { BasePart } = {
		Dress.box(F, "CwL", stU - 0.96, 7.0, 0.08, 0.06, 6.75, 0.06, cwLook),
		Dress.box(F, "CwR", stU + 0.96, 7.0, 0.08, 0.06, 6.75, 0.06, cwLook),
		Dress.box(F, "CwMid", stU, 7.0, 0.08, 0.05, 6.75, 0.05, cwLook),
	}
	for row = 0, 5 do
		local rv = 3.68 + row * 1.32
		table.insert(cwPieces, Dress.box(F, "CwH", stU, rv, 0.08, 1.96, 0.055, 0.06, cwLook))
	end
	safeWeld(F, cwPieces, "StairCurtainGrid", cwLook, false, false)

	-- 2~3층 대형 청색 창 + 설비 + 옥상 (Gangnam4Street 40E 벤치·화분·40W 라바콘·카스토퍼와 0건 겹침)
	for _, v in { 5.25, 8.45 } do
		Dress.window(F, -3.9, v, 2.75, 1.62, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 0.65, v, 3.15, 1.62, { frame = frame, glass = glass, cols = 3 })
		sillStain(F, -3.9, v - 0.82, 2.75)
		sillStain(F, 0.65, v - 0.82, 3.15)
		Dress.window(b.left, 0, v, 2.4, 1.38, { frame = frame, glass = glass, cols = 2 })
		Dress.window(b.right, 0, v, 2.4, 1.38, { frame = frame, glass = glass, cols = 2 })
	end
	splitDownpipeB2(b.left, b.D * 0.5 - 0.25, TOP - 0.1, 3.46, 0.10)
	splitDownpipeB2(b.right, -b.D * 0.5 + 0.25, TOP - 0.1, 3.46, 0.10)
	wallUtils(F, {
		wOff = 0.14,
		cctv = { u = -1.58, v = 2.52, yaw = 16 },
	})
	wallUtils(F, { wOff = 0.0, vents = { { u = -1.6, v = 4.25, size = 0.22 } } })
	wallUtils(b.right, { wOff = 0.1, meterBox = { u = -2.2, v = 1.45 } })
	Dress.parapet(b, TOP, 0.44, stone, rgb(76, 74, 78))
	rooftopGear(b, TOP, {
		penthouse = { u = -2.6, d = 7.6, su = 3.2, sd = 3.4, h = 2.6, look = stone },
		waterTank = { u = 2.6, d = 7.8, radius = 0.68, h = 1.48 },
		guardrail = { height = 0.88 },
		vents = { { u = 0.2, d = 5.4 } },
	})
	flushPlate(F, h - 2.22, 0.16, "40", 2.05)
end

return Gangnam4
