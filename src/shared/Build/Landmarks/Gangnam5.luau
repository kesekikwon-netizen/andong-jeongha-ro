--!strict
-- 강남5길 남측 구간 건물(53·55·59·61번지).
-- 근거: 네이버 거리뷰 2026-04-10 (NtLzmEwhg3·VU3SzQhssX·FMgQSkUcul·cY9U_Z2skN·JrXqPnxlSm·DKmIzAha9C·
-- OWIqlXTy2y·2z304DNrKn·e_5uf5p_Wp·wpE2r_rzlm). 전화번호·인물·차량번호·상표 도안은 옮기지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WOOD = Enum.Material.WoodPlanks

local Gangnam5 = {}

-- Dress.open 이 남기는 키트 간판·어닝·옥탑(ShopSign/SubShopSign/VerticalSign/Awning/Stairhouse)을
-- 추가로 걷어 내 오표기 간판이나 1층 지붕 위 공중 옥탑이 튀어나오지 않게 한다. (실내·출입문은 보존)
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

-- 투명 유리창 뒤로 키트 전면 껍데기(ShellFrontPier*/ShellFrontHeader)가 비치지 않도록 제거
local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

-- 오블라디 양면 검은 지주간판(동·서 도로 방향을 바라봄, 전화번호 제외)
local function obladiStandSign(f: Dress.Face, u: number, w: number)
	local postLook: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	for _, dw in { -0.34, 0.34 } do
		Dress.box(f, "SignLeg", u, 1.55, w + dw, 0.08, 3.1, 0.08, postLook, true)
	end
	Dress.box(f, "StandSignBody", u, 2.35, w, 0.12, 1.95, 0.76, { color = rgb(28, 30, 34) }, true)
	for _, yaw in { -math.pi / 2, math.pi / 2 } do
		local sideFace: Dress.Face = {
			cf = f.cf * CFrame.new(Vector3.new(u, 0, w) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 0.76,
			parent = f.parent,
		}
		Dress.sign(sideFace, 0, 2.35, 0.08, 0.68, 1.82, rgb(28, 30, 34), {
			{ text = "BISTRO", color = rgb(224, 224, 220), y = 0.1, sy = 0.1 },
			{
				text = "오\n블\n라\n디",
				color = WHITE,
				x = 0.34,
				y = 0.56,
				sx = 0.46,
				sy = 0.68,
				thick = 0.025,
			},
			{
				text = "W\nI\nN\nE\n&amp;\nP\nA\nS\nT\nA",
				color = rgb(206, 208, 212),
				x = 0.78,
				y = 0.56,
				sx = 0.26,
				sy = 0.68,
			},
		})
	end
end

-- 넓은 석재·타일 판 줄눈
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

-- 지정한 수평 방향(dirXZ)을 향하는 면을 정면(N)으로 잡고, 좌(L)·우(R)·뒤(B)와 폭·깊이를 돌려준다.
-- BuildingPlacement 에 quarterTurn 이 없는 건물도 도로(강남5길 북쪽 -Z) 쪽으로 정면을 맞추기 위해 사용한다.
local function orientNorth(
	b: Dress.Building
): (Dress.Face, Dress.Face, Dress.Face, Dress.Face, number, number)
	local ring = { b.front, b.right, b.back, b.left }
	local best = 1
	local bestDot = -2
	for i, face in ring do
		local n = face.cf.ZVector
		local dot = -n.Z -- 북쪽(-Z)과 가장 가까운 바깥 법선
		if dot > bestDot then
			bestDot = dot
			best = i
		end
	end
	local N = ring[best]
	local R = ring[(best % 4) + 1]
	local B = ring[((best + 1) % 4) + 1]
	local L = ring[((best + 2) % 4) + 1]
	return N, L, R, B, N.width, R.width
end

-- 유리 전면(멀리언 포함). solid 면 뒤가 벽이라 불투명 유리로, 아니면 투과 유리로 깐다.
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
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, 0.14, w, h, 0.03, { color = tint, reflect = 0.14 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.45)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, 0.17, 0.06, h, 0.07, fl)
	end
	for _, v in { v0 + 0.03, v1 - 0.03 } do
		Dress.box(f, "ShopMullion", mid, v, 0.17, w, 0.06, 0.07, fl)
	end
end

-- ============================================================================
-- 공용 고디테일 파사드 헬퍼 툴킷 (builder-north / builder-south 공용)
-- 규칙:
--   * Dress.weld 는 동일 색·재질 #pieces >= 2 만 합치며 look.color 는 반드시 Color3,
--     Parent 와 CanCollide 를 명시 설정.
--   * WindowGlass / LandmarkSign / LandmarkBlade / FrontCollider / ShopPane / Entrance* 용접 금지.
--   * ShopFloor 출입문 ±1.35m, w = 0..2.5m 구역에 CanCollide=true 장애물 배치 금지.
--   * granite_panel 외벽은 자체 600mm 줄눈 PBR 이 있으므로 wallJoints/joints 호출 금지.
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

local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

-- SurfaceGui 캔버스 높이를 보정(TextScaled 100 px 상한 방지) + 영문 라벨 BuilderSans ExtraBold 전환
local function fitSignCanvas(
	p: BasePart,
	su: number,
	sv: number,
	labels: { Dress.Label },
	targetH: number?,
	noRichText: boolean?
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
					if noRichText then
						desc.RichText = false
					end
					local plain = string.gsub(desc.Text, "<[^>]+>", "")
					local ascii, total = 0, 0
					for idx = 1, #plain do
						local byteVal = string.byte(plain, idx)
						if byteVal > 32 then
							total += 1
							if byteVal < 128 then
								ascii += 1
							end
						end
					end
					if total > 0 and ascii / total >= 0.65 then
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
-- orientNorth(b) 기준 건물에서는 opts.faces = { front = N, left = L, right = R, back = B } 를 넘긴다.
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
			local tLook: Dress.Look = { color = cs.tableCol or rgb(96, 68, 48), material = WOOD }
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

-- 61 강남왕족발 · BIGSTAR PIZZA · Ellina: 중회색 화강석 3층 상가주택
-- 근거: NtLzmEwhg366xuHFdAnhyA(173°) · VU3SzQhssXf4yVACI8-vKw(173°) · 2z304DNrKnojgUljfIXxXQ(83°)
Gangnam5["강남5길 61"] = function(model: Model)
	local _ = joints -- granite_panel 자체 600mm 줄눈 PBR 사용(수동 joints 호출 금지)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	stripExtra(model)
	local N, L, R, B, NW, ND = orientNorth(b)
	local h, TOP = NW / 2, 10.6
	local stone: Dress.Look = { color = rgb(156, 152, 150), family = "granite_panel" }
	local plinthLook: Dress.Look = { color = rgb(72, 72, 76), family = "granite_panel" }
	local trim: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local sillCol = rgb(134, 130, 128)
	local stainCol = rgb(112, 108, 106)
	local maroonFrame = rgb(138, 36, 48)
	local frame3F = rgb(58, 62, 66)
	local glassObs = rgb(98, 118, 122)

	-- 상층 본체(2~3층): granite_panel 자체 줄눈 사용(수동 joints 금지)
	Dress.mass(N, "Body", -h, h, 3.45, TOP, 0, ND, stone)

	-- 1층 외벽: 키트 출입문(b.front, 보통 서측 골목 R)은 반드시 비워 통과 가능하게 유지
	local frontIsNorth = (N == b.front)
	local door = b.doorU or 0
	clearDoorAisle(model, b.front, door)
	if frontIsNorth then
		Dress.wall(N, "Stone1F", -h, h, 0, 3.45, 0.14, stone, {
			{ u0 = -h + 0.4, u1 = -0.25, v0 = 0.14, v1 = 2.5 },
			{ u0 = 0.16, u1 = h - 0.5, v0 = 0.02, v1 = 2.28 },
		})
	else
		Dress.wall(N, "Stone1F", -h, h, 0, 3.45, 0.14, stone)
	end
	for _, sideFace in { L, R, B } do
		if sideFace == b.front then
			-- 서쪽 골목 기존 키트 출입문 개구부 보존(doors2 통과 보장)
			local d0 = math.clamp(door - 0.95, -sideFace.width / 2 + 0.2, sideFace.width / 2 - 2.1)
			local d1 = d0 + 1.9
			Dress.wall(
				sideFace,
				"Stone1F",
				-sideFace.width / 2,
				sideFace.width / 2,
				0,
				3.45,
				0.12,
				stone,
				{
					{ u0 = d0, u1 = d1, v0 = 0.02, v1 = 2.48 },
				}
			)
			doorDetail(sideFace, (d0 + d1) * 0.5, {
				width = 1.88,
				height = 2.45,
				wOff = 0.13,
				frameCol = rgb(52, 56, 62),
				handleCol = rgb(210, 214, 218),
				walkable = true,
				double = true,
				stepH = 0.06,
				matCol = rgb(48, 52, 58),
			})
		else
			Dress.wall(
				sideFace,
				"Stone1F",
				-sideFace.width / 2,
				sideFace.width / 2,
				0,
				3.45,
				0.12,
				stone
			)
		end
	end

	-- 1층 좌측 석재 기둥 하부 걸레받이 + 도로명주소판 61(밀착)
	Dress.box(N, "PlinthL", -h + 0.2, 0.08, 0.09, 0.4, 0.16, 0.18, plinthLook)
	flushPlate(N, -h + 0.2, 0.14, "61", 1.88)

	-- 1층 왼쪽(동, u < 0): 강남 王 족발
	local j0, j1 = -h + 0.4, -0.25
	local jm, jw = (j0 + j1) * 0.5, j1 - j0
	local redJokbal = rgb(142, 26, 30)
	local alumCol = rgb(144, 140, 134)

	-- 하부 진회색 기단턱
	Dress.box(N, "JokbalPlinth", jm, 0.07, 0.11, jw + 0.06, 0.14, 0.22, plinthLook)

	-- 점포 유리 전면 + 실내 깊이감
	if frontIsNorth then
		glazing(N, j0, j1, 0.14, 2.48, 4, alumCol, rgb(96, 86, 78), false)
	else
		Dress.box(
			N,
			"JokbalBack",
			jm,
			1.31,
			0.146,
			jw - 0.04,
			2.34,
			0.012,
			{ color = rgb(40, 30, 24) }
		)
		Dress.box(N, "JokbalGlow", jm, 2.26, 0.157, jw - 0.35, 0.12, 0.008, {
			color = rgb(236, 192, 124),
			material = Enum.Material.Neon,
		})
		Dress.box(
			N,
			"JokbalCounter",
			jm - 0.9,
			0.65,
			0.157,
			2.1,
			0.82,
			0.008,
			{ color = rgb(72, 50, 36) }
		)
		local paneJ = Dress.box(N, "JokbalPane", jm, 1.31, 0.17, jw - 0.04, 2.34, 0.01, {
			color = rgb(98, 86, 76),
		})
		paneJ.Transparency = 0.42
		paneJ.CastShadow = false
		local jmLook: Dress.Look = { color = alumCol, material = METAL }
		local jFixedEnd = -2.54
		local jFixedMid, jFixedW = (j0 + jFixedEnd) * 0.5, jFixedEnd - j0
		local jmPieces: { BasePart } = {
			Dress.box(N, "JmTop", jFixedMid, 2.46, 0.192, jFixedW, 0.06, 0.044, jmLook),
			Dress.box(N, "JmBot", jFixedMid, 0.16, 0.192, jFixedW, 0.06, 0.044, jmLook),
			Dress.box(N, "JmMid", jFixedMid, 1.72, 0.192, jFixedW, 0.04, 0.044, jmLook),
			Dress.box(N, "JmVL", j0, 1.31, 0.192, 0.055, 2.34, 0.044, jmLook),
			Dress.box(N, "JmVM", jFixedMid, 1.31, 0.192, 0.055, 2.34, 0.044, jmLook),
			Dress.box(N, "JmVR", jFixedEnd, 1.31, 0.192, 0.055, 2.34, 0.044, jmLook),
			Dress.box(N, "JmEdgeR", j1, 1.31, 0.192, 0.055, 2.34, 0.044, jmLook),
		}
		safeWeld(N, jmPieces, "JokbalMullions", jmLook, false, false)
	end

	-- 강남 王 족발 상단 입체 간판(요리사 캐릭터·전화번호 제외, 글자 높이 76%, canvasH=108)
	signBox(N, jm, 3.06, 0.19, jw, 0.96, rgb(94, 22, 26), redJokbal, {
		{
			text = "강남",
			color = WHITE,
			x = 0.22,
			sx = 0.38,
			sy = 0.76,
			stroke = rgb(72, 12, 16),
			thick = 0.03,
		},
		{
			text = "족발",
			color = WHITE,
			x = 0.79,
			sx = 0.38,
			sy = 0.76,
			stroke = rgb(72, 12, 16),
			thick = 0.03,
		},
	}, { depth = 0.22, trim = 0.055, trimCol = rgb(108, 24, 28), lit = true, canvasH = 108 })
	-- 중앙 흰 원형 메달 + 진홍 '王'
	local kingDisc = Dress.box(
		N,
		"JokbalKingDisc",
		jm + 0.03,
		3.06,
		0.398,
		0.016,
		0.66,
		0.66,
		{ color = rgb(246, 242, 234) }
	)
	kingDisc.Shape = Enum.PartType.Cylinder
	kingDisc.CFrame = N.cf
		* CFrame.new(Vector3.new(jm + 0.03, 3.06, 0.398) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local kingSign = Dress.sign(N, jm + 0.03, 3.06, 0.416, 0.56, 0.56, nil, {
		{ text = "王", color = rgb(152, 24, 28), sy = 0.8, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(
		kingSign,
		0.56,
		0.56,
		{ { text = "王", color = rgb(152, 24, 28), sy = 0.8 } },
		104
	)
	-- 간판 하단 금빛 몰딩 띠(SignBezel 하단 2.525 바로 아래 밀착)
	Dress.box(N, "JokbalGoldBar", jm, 2.49, 0.29, jw + 0.11, 0.06, 0.24, {
		color = rgb(216, 178, 56),
		material = METAL,
	})

	-- 왼쪽 쇼윈도 할인 포스터 + 음식 접시 기하 도형 포스터(사진·캐릭터·전화번호 제외)
	windowSticker(N, -3.88, 1.56, 0.22, 2.08, 0.44, rgb(236, 198, 52), {
		{
			text = "방문포장시\n2,000원 할인",
			color = rgb(142, 22, 26),
			sy = 0.82,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 104, solidGlass = true })
	windowSticker(N, -3.88, 0.8, 0.22, 2.08, 1.0, rgb(142, 24, 28), {
		{
			text = "강남 王 족발 · 보쌈",
			color = rgb(250, 228, 168),
			y = 0.86,
			sy = 0.22,
			thick = 0.02,
		},
	}, { lit = false, canvasH = 104, solidGlass = true })
	-- 기하학적 음식 접시·반찬·채소 도형(포스터 전면 0.2325 바깥 w=0.238~0.248, 4파트)
	local platter = Dress.box(
		N,
		"FoodPlatterDisc",
		-4.12,
		0.92,
		0.238,
		0.012,
		0.62,
		0.62,
		{ color = rgb(246, 242, 232) },
		false
	)
	platter.Shape = Enum.PartType.Cylinder
	platter.CastShadow = false
	platter.CFrame = N.cf
		* CFrame.new(Vector3.new(-4.12, 0.92, 0.238) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local meatLook: Dress.Look = { color = rgb(142, 72, 42) }
	safeWeld(N, {
		Dress.box(N, "FoodSlice1", -4.12, 0.98, 0.246, 0.42, 0.14, 0.012, meatLook),
		Dress.box(N, "FoodSlice2", -4.12, 0.84, 0.246, 0.36, 0.12, 0.012, meatLook),
	}, "FoodMeatShapes", meatLook, false, false)
	local sideBowl = Dress.box(
		N,
		"FoodSideBowl",
		-3.36,
		0.84,
		0.238,
		0.012,
		0.28,
		0.28,
		{ color = rgb(242, 236, 224) },
		false
	)
	sideBowl.Shape = Enum.PartType.Cylinder
	sideBowl.CastShadow = false
	sideBowl.CFrame = N.cf
		* CFrame.new(Vector3.new(-3.36, 0.84, 0.238) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local garnish = Dress.box(
		N,
		"FoodGarnish",
		-3.68,
		1.06,
		0.246,
		0.24,
		0.16,
		0.012,
		{ color = rgb(74, 148, 62) },
		false
	)
	garnish.CastShadow = false

	-- 오른쪽 양개 유리문 디테일 + 하단 진홍 시트지(전화번호 제외, 중간바 1.00 아래·손잡이 뒤 깔끔 배치)
	doorDetail(N, -1.48, {
		width = 2.12,
		height = 2.34,
		wOff = 0.2,
		frameCol = alumCol,
		handleCol = rgb(212, 214, 218),
		walkable = false,
		double = true,
		stepH = 0.08,
		noMat = true,
		leafCol = rgb(96, 86, 78),
	})
	for _, du in { -2.02, -0.94 } do
		windowSticker(N, du, 0.625, 0.232, 0.9, 0.71, rgb(156, 26, 32), {
			{ text = "강남 王 족발", color = rgb(250, 232, 178), sy = 0.44, thick = 0.02 },
		}, { lit = false, canvasH = 104, solidGlass = true })
	end

	-- 1층 오른쪽(서, u > 0): BIGSTAR PIZZA(밝은 빨강 간판 + 코발트 남색 기둥·틀)
	local p0, p1 = -0.1, h - 0.18
	local pm, pw = (p0 + p1) * 0.5, p1 - p0
	local navyShop = rgb(24, 46, 118)
	local redPizza = rgb(196, 32, 38)
	local navyLook: Dress.Look = { color = navyShop, material = METAL }

	-- 양쪽 코발트 남색 기둥 + 상단 헤더 프레임(용접 1파트, PizzaGoldBar 하단 2.46 아래 2.23..2.45)
	local pizzaFramePieces: { BasePart } = {
		Dress.box(N, "PzPierL", p0 + 0.13, 1.225, 0.19, 0.26, 2.45, 0.16, navyLook),
		Dress.box(N, "PzPierR", p1 - 0.16, 1.225, 0.19, 0.32, 2.45, 0.16, navyLook),
		Dress.box(N, "PzHead", pm, 2.34, 0.19, pw, 0.22, 0.16, navyLook),
	}
	safeWeld(N, pizzaFramePieces, "PizzaFrame", navyLook, false, true)

	-- BIGSTAR PIZZA 밝은 빨강 전면 간판 + 좌측 기하 원형 배지 + 하단 노란 금띠(상표 별·전화 제외)
	signBox(N, pm, 3.06, 0.19, pw - 0.1, 0.96, rgb(32, 40, 62), redPizza, {
		{
			text = "AMERICAN STYLE",
			color = rgb(248, 238, 212),
			x = 0.56,
			y = 0.2,
			sx = 0.72,
			sy = 0.22,
		},
		{
			text = "BIGSTAR PIZZA",
			color = WHITE,
			x = 0.56,
			y = 0.64,
			sx = 0.84,
			sy = 0.68,
			stroke = rgb(104, 14, 18),
			thick = 0.03,
		},
	}, { depth = 0.22, trim = 0.055, trimCol = rgb(36, 44, 66), lit = true, canvasH = 112 })
	-- SignPart 전면(0.39) 바깥 좌측 중립 기하 동심원 배지(상표 별 도안 제외)
	local badgeU = p0 + 0.58
	for _, ring in
		{
			{ name = "PizzaBadgeOut", w = 0.402, d = 0.56, col = navyShop },
			{ name = "PizzaBadgeMid", w = 0.41, d = 0.38, col = WHITE },
			{ name = "PizzaBadgeIn", w = 0.418, d = 0.2, col = redPizza },
		}
	do
		local disc = Dress.box(N, ring.name, badgeU, 3.06, ring.w, 0.012, ring.d, ring.d, {
			color = ring.col,
		}, false)
		disc.Shape = Enum.PartType.Cylinder
		disc.CastShadow = false
		disc.CFrame = N.cf
			* CFrame.new(Vector3.new(badgeU, 3.06, ring.w) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
	end
	Dress.box(N, "PizzaGoldBar", pm, 2.49, 0.29, pw + 0.04, 0.06, 0.24, {
		color = rgb(232, 194, 46),
		material = METAL,
	})

	-- BIGSTAR PIZZA 유리 전면(실내 테이블·조명 깊이감 + 중앙 양개 출입문 + 빨강 가로띠)
	local gp0, gp1 = p0 + 0.26, p1 - 0.32
	local gpm, gpw = (gp0 + gp1) * 0.5, gp1 - gp0
	local pizzaDoorU = if frontIsNorth then math.clamp(door, gp0 + 1.0, gp1 - 1.0) else gpm
	if frontIsNorth then
		if pizzaDoorU - 0.95 > gp0 + 0.2 then
			glazing(N, gp0, pizzaDoorU - 0.95, 0.06, 2.24, 2, navyShop, rgb(76, 98, 122), false)
		end
		if gp1 > pizzaDoorU + 0.95 + 0.2 then
			glazing(N, pizzaDoorU + 0.95, gp1, 0.06, 2.24, 2, navyShop, rgb(76, 98, 122), false)
		end
	else
		Dress.box(N, "PizzaBack", gpm, 1.15, 0.146, gpw, 2.18, 0.012, { color = rgb(30, 36, 48) })
		Dress.box(N, "PizzaGlow", gpm, 2.08, 0.157, gpw - 0.4, 0.12, 0.008, {
			color = rgb(240, 208, 154),
			material = Enum.Material.Neon,
		})
		for _, tu in { gpm - 1.45, gpm + 1.2 } do
			Dress.box(
				N,
				"PizzaTable",
				tu,
				0.56,
				0.157,
				0.85,
				0.72,
				0.008,
				{ color = rgb(72, 62, 54) }
			)
		end
		local paneP = Dress.box(N, "PizzaPane", gpm, 1.15, 0.17, gpw, 2.18, 0.01, {
			color = rgb(68, 92, 118),
		})
		paneP.Transparency = 0.4
		paneP.CastShadow = false
		local pmPieces: { BasePart } = {}
		local leftBay0, leftBay1 = gp0, pizzaDoorU - 0.93
		local rightBay0, rightBay1 = pizzaDoorU + 0.93, gp1
		for _, bay in { { leftBay0, leftBay1 }, { rightBay0, rightBay1 } } do
			local bm, bw = (bay[1] + bay[2]) * 0.5, bay[2] - bay[1]
			if bw > 0.2 then
				table.insert(
					pmPieces,
					Dress.box(N, "PmTop", bm, 2.22, 0.192, bw, 0.06, 0.044, navyLook)
				)
				table.insert(
					pmPieces,
					Dress.box(N, "PmBot", bm, 0.08, 0.192, bw, 0.06, 0.044, navyLook)
				)
				table.insert(
					pmPieces,
					Dress.box(N, "PmVL", bay[1], 1.15, 0.192, 0.055, 2.18, 0.044, navyLook)
				)
				table.insert(
					pmPieces,
					Dress.box(N, "PmVR", bay[2], 1.15, 0.192, 0.055, 2.18, 0.044, navyLook)
				)
			end
		end
		safeWeld(N, pmPieces, "PizzaMullions", navyLook, false, false)
	end

	doorDetail(N, pizzaDoorU, {
		width = 1.86,
		height = 2.2,
		wOff = 0.2,
		frameCol = navyShop,
		handleCol = rgb(216, 220, 224),
		walkable = frontIsNorth,
		double = true,
		stepH = 0.06,
		matCol = rgb(36, 38, 42),
		leafCol = rgb(72, 96, 122),
	})

	-- 유리문 가로 빨간 띠(BIGSTAR PIZZA: w=0.232, v=1.32 로 DoorLeaf 앞·HbPush 위·HbBar 뒤 이격)
	local hasMenuBoard = not frontIsNorth or math.abs((p1 - 0.68) - pizzaDoorU) > 1.1
	local rightStripeEnd = if hasMenuBoard then p1 - 1.08 else gp1 - 0.03
	if pizzaDoorU - 0.98 > gp0 + 0.35 then
		local lw = (pizzaDoorU - 0.98) - (gp0 + 0.03)
		windowSticker(N, gp0 + 0.03 + lw * 0.5, 1.32, 0.232, lw, 0.14, redPizza, {
			{ text = "BIGSTAR PIZZA", color = WHITE, sy = 0.72, thick = 0.018 },
		}, { lit = false, canvasH = 104, solidGlass = true })
	end
	if rightStripeEnd > pizzaDoorU + 0.98 + 0.35 then
		local rw = rightStripeEnd - (pizzaDoorU + 0.98)
		windowSticker(N, pizzaDoorU + 0.98 + rw * 0.5, 1.32, 0.232, rw, 0.14, redPizza, {
			{ text = "BIGSTAR", color = WHITE, sy = 0.72, thick = 0.018 },
		}, { lit = false, canvasH = 104, solidGlass = true })
	end
	if not frontIsNorth then
		for _, leafSign in { -0.47, 0.47 } do
			windowSticker(N, pizzaDoorU + leafSign, 1.32, 0.232, 0.82, 0.14, redPizza, {
				{ text = "BIGSTAR", color = WHITE, sy = 0.72, thick = 0.018 },
			}, { lit = false, canvasH = 104, solidGlass = true })
		end
	end

	-- 오른쪽 세로 메뉴판 + 우측 기둥 TAKE OUT 배지(전화번호 제외)
	if hasMenuBoard then
		menuBoard(N, p1 - 0.68, 1.22, 0.24, 0.66, 1.54, navyShop, WHITE, {
			{ text = "BIGSTAR MENU", color = redPizza, y = 0.12, sy = 0.13, thick = 0.02 },
			{ text = "PIZZA\nPASTA\nSIDE\nDRINK", color = INK, y = 0.56, sy = 0.58 },
		}, { lit = false, canvasH = 128, solidGlass = true })
	end
	windowSticker(N, p1 - 0.16, 1.66, 0.28, 0.26, 0.34, redPizza, {
		{ text = "TAKE\nOUT", color = WHITE, sy = 0.74, thick = 0.02 },
	}, { lit = false, canvasH = 104, solidGlass = true })
	wallUtils(N, {
		wOff = 0.27,
		cctv = { u = p0 + 0.55, v = 2.34, yaw = 16 },
	})

	-- 2층 Ellina 3구역 현수막(비중첩 3패널 밀착 프레임, w=0.145 돌출, 전화번호 제외)
	Dress.box(N, "EllinaBack", 1.485, 6.38, 0.05, 7.75, 1.2, 0.1, {
		color = rgb(148, 152, 160),
		material = METAL,
	})
	local ellinaL = Dress.sign(N, -1.35, 6.38, 0.145, 2.0, 1.12, rgb(240, 242, 248), {
		{ text = "Ellina", color = rgb(40, 54, 106), sy = 0.72, thick = 0.028 },
	}, { lit = true })
	fitSignCanvas(
		ellinaL,
		2.0,
		1.12,
		{ { text = "Ellina", color = rgb(40, 54, 106), sy = 0.72 } },
		108
	)

	local ellinaMidLabels: { Dress.Label } = {
		{
			text = "2학기 내신 완성 방학 특강 반",
			color = rgb(146, 56, 88),
			y = 0.16,
			sx = 0.92,
			sy = 0.2,
		},
		{
			text = "중등 · 고등 내신(교과 · 문법) · 듣기평가\n고3 수능 정시 · 수시 대비반",
			color = rgb(40, 48, 66),
			y = 0.54,
			sx = 0.94,
			sy = 0.44,
		},
		{ text = "2학기 정규반", color = rgb(44, 54, 72), y = 0.86, sx = 0.52, sy = 0.18 },
	}
	local ellinaM = Dress.sign(
		N,
		1.865,
		6.38,
		0.145,
		4.43,
		1.12,
		rgb(224, 234, 214),
		ellinaMidLabels,
		{ lit = true }
	)
	fitSignCanvas(ellinaM, 4.43, 1.12, ellinaMidLabels, 144)

	local ellinaRLabels: { Dress.Label } = {
		{ text = "모집", color = WHITE, y = 0.3, sy = 0.46, thick = 0.025 },
		{ text = "각 교실\n소수반 운영", color = WHITE, y = 0.72, sy = 0.38 },
	}
	local ellinaR = Dress.sign(
		N,
		4.7,
		6.38,
		0.145,
		1.24,
		1.12,
		rgb(214, 98, 146),
		ellinaRLabels,
		{ lit = true }
	)
	fitSignCanvas(ellinaR, 1.24, 1.12, ellinaRLabels, 108)

	-- 2층 왼쪽 4칸 창문(버건디 프레임 + 흰 시트지 w=0.168 돌출, 가려진 2번 칸은 무지 흰 판)
	local w2lU, w2lW = -2.87, 4.5
	Dress.window(N, w2lU, 4.92, w2lW, 1.42, {
		frame = maroonFrame,
		glass = glassObs,
		cols = 4,
		sill = sillCol,
	})
	sillStain(N, w2lU, 4.18, w2lW, stainCol, 0.015)
	local leftPaneW = w2lW / 4 - 0.11
	local leftPanels: { { text: string?, color: Color3, sy: number } } = {
		{ text = "생각이", color = rgb(168, 36, 52), sy = 0.52 },
		{ text = nil, color = rgb(242, 244, 246), sy = 0.5 }, -- 전주·가로수 가림: 추측 금지, 무지 흰 시트
		{ text = "아는 만큼\n세상이\n보여요...", color = rgb(36, 48, 78), sy = 0.72 },
		{
			text = "세계문화유산\n한국역사\n세계지리\n한국지리",
			color = rgb(36, 48, 78),
			sy = 0.78,
		},
	}
	for idx, panel in leftPanels do
		local pu = w2lU - w2lW * 0.5 + w2lW * (idx - 0.5) / 4
		if panel.text then
			windowSticker(N, pu, 4.92, 0.168, leftPaneW, 1.24, rgb(242, 244, 246), {
				{
					text = panel.text,
					color = panel.color,
					sy = panel.sy,
					thick = if idx == 1 then 0.025 else nil,
				},
			}, { lit = false, canvasH = 108 })
		else
			Dress.box(N, "WindowVinylBlank", pu, 4.92, 0.165, leftPaneW, 1.24, 0.022, {
				color = rgb(242, 244, 246),
			})
		end
	end

	-- 2층 오른쪽 4칸 창문(버건디 프레임 + 파스텔 영어교실 카드 4장 w=0.168, 전화번호 제외)
	local w2rU, w2rW = 2.77, 4.7
	Dress.window(N, w2rU, 4.92, w2rW, 1.42, {
		frame = maroonFrame,
		glass = glassObs,
		cols = 4,
		sill = sillCol,
	})
	sillStain(N, w2rU, 4.18, w2rW, stainCol, 0.015)
	local rightPaneW = w2rW / 4 - 0.11
	local pastelCards: { { bg: Color3, labels: { Dress.Label } } } = {
		{
			bg = rgb(236, 210, 224),
			labels = {
				{ text = "Phonics", color = rgb(84, 46, 74), y = 0.36, sy = 0.32, thick = 0.02 },
				{ text = "Letter Land", color = rgb(98, 60, 88), y = 0.68, sy = 0.2 },
			},
		},
		{
			bg = rgb(112, 162, 156),
			labels = {
				{ text = "Song", color = WHITE, y = 0.36, sy = 0.32, thick = 0.02 },
				{ text = "Super Simple", color = rgb(236, 244, 242), y = 0.68, sy = 0.2 },
			},
		},
		{
			bg = rgb(166, 122, 108),
			labels = {
				{ text = "Story\ntelling", color = WHITE, y = 0.38, sy = 0.44, thick = 0.02 },
				{ text = "Hello Reader", color = rgb(244, 232, 224), y = 0.76, sy = 0.2 },
			},
		},
		{
			bg = rgb(176, 214, 242),
			labels = {
				{
					text = "Classic\ntales",
					color = rgb(34, 58, 112),
					y = 0.48,
					sy = 0.48,
					thick = 0.02,
				},
			},
		},
	}
	for idx, card in pastelCards do
		local pu = w2rU - w2rW * 0.5 + w2rW * (idx - 0.5) / 4
		windowSticker(
			N,
			pu,
			4.92,
			0.168,
			rightPaneW,
			1.24,
			card.bg,
			card.labels,
			{ lit = false, canvasH = 108 }
		)
	end

	-- 3층 창문 3개(다크 알루미늄 프레임 + 석재 창대 + 빗물 오염)
	for _, winSpec in
		{
			{ u = -3.65, w = 1.9, cols = 2 },
			{ u = -0.75, w = 1.65, cols = 2 },
			{ u = 2.65, w = 3.25, cols = 3 },
		}
	do
		Dress.window(N, winSpec.u, 8.42, winSpec.w, 1.5, {
			frame = frame3F,
			glass = glassObs,
			cols = winSpec.cols,
			sill = sillCol,
		})
		sillStain(N, winSpec.u, 7.64, winSpec.w, stainCol, 0.015)
	end

	-- 서쪽 틈새(BIGSTAR PIZZA 옆) 밝은 회색 철제 수납장(R Stone1F 바깥 밀착 + 출입문 2.2m 이상 이격 + CanCollide=false)
	if not (R == b.front and math.abs((-ND * 0.5 + 0.45) - door) < 2.2) then
		local cabLook: Dress.Look = { color = rgb(196, 198, 200), material = METAL }
		local cabPieces: { BasePart } = {
			Dress.box(N, "CabBody", h + 0.68, 0.76, -0.42, 1.08, 1.52, 0.84, cabLook),
			Dress.box(N, "CabCap", h + 0.68, 1.55, -0.42, 1.14, 0.08, 0.9, cabLook),
		}
		safeWeld(N, cabPieces, "WestStorageCabinet", cabLook, false, true)
		Dress.box(N, "CabSeam", h + 0.68, 0.76, 0.01, 0.025, 1.44, 0.02, {
			color = rgb(138, 142, 148),
			material = METAL,
		})
	end

	-- 동쪽 골목 벽(L, 59 옆 노출면): 2~3층 창 + 실외기 2대(Body w=0 밀착) + 우수관/가스(Stone1F w=0.12) + 측면문 + 분전함
	for _, v in { 5.05, 8.35 } do
		for _, u in { 3.6, -0.4, -4.4 } do
			Dress.window(L, u, v, 1.4, 1.2, {
				frame = frame3F,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
			sillStain(L, u, v - 0.62, 1.4, stainCol, 0.015)
		end
	end
	acUnit(L, 5.1, 3.95, 0.0, { scale = 0.9, hoseSide = -1 })
	acUnit(L, 5.1, 7.15, 0.0, { scale = 0.9, hoseSide = -1 })
	downpipe(L, 6.65, TOP, rgb(126, 130, 136), { wOff = 0.12 })
	gasMeterPipe(L, 1.8, 8.8, rgb(222, 186, 46), { wOff = 0.12, meterCount = 2 })
	doorDetail(L, 5.6, {
		width = 1.1,
		height = 2.15,
		wOff = 0.14,
		frameCol = frame3F,
		walkable = false,
		solidLeaf = true,
		leafCol = rgb(78, 82, 88),
		stepH = 0,
		noMat = true,
	})
	wallUtils(L, {
		wOff = 0.12,
		meterBox = { u = -2.2, v = 1.45 },
	})
	wallUtils(L, {
		wOff = 0.0,
		vents = {
			{ u = 1.4, v = 4.25 },
			{ u = -2.6, v = 7.55, louver = true },
		},
	})
	Dress.box(L, "AlleyCurb", 2.0, 0.07, 0.45, 2.2, 0.14, 0.18, {
		color = rgb(146, 144, 140),
		material = CONCRETE,
	})

	-- 서쪽 벽(R) 및 후면(B) 창문·설비
	for _, v in { 5.05, 8.35 } do
		for _, u in { -4.2, -0.2, 3.8 } do
			Dress.window(R, u, v, 1.4, 1.2, {
				frame = frame3F,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
			sillStain(R, u, v - 0.62, 1.4, stainCol, 0.015)
		end
		for _, u in { -2.8, 2.8 } do
			Dress.window(B, u, v, 1.6, 1.2, {
				frame = frame3F,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, v - 0.62, 1.6, stainCol, 0.015)
		end
	end
	if not (R == b.front and math.abs(6.65 - door) < 1.6) then
		downpipe(R, 6.65, TOP, rgb(126, 130, 136), { wOff = 0.12 })
	end
	wallUtils(R, {
		wOff = 0.0,
		vents = {
			{ u = -2.2, v = 4.25 },
			{ u = 1.8, v = 7.55 },
		},
	})
	if R == b.front then
		wallUtils(R, {
			wOff = 0.12,
			lamps = { { u = door, v = 2.75 } },
		})
	end
	doorDetail(B, 0, {
		width = 1.15,
		height = 2.15,
		wOff = 0.14,
		frameCol = frame3F,
		walkable = false,
		solidLeaf = true,
		leafCol = rgb(82, 86, 92),
		stepH = 0,
		noMat = true,
	})
	downpipe(B, -h + 0.45, TOP, rgb(126, 130, 136), { wOff = 0.12 })
	wallUtils(B, {
		wOff = 0.0,
		vents = { { u = 0.4, v = 4.25 }, { u = -0.4, v = 7.55, louver = true } },
	})

	-- 옥상 파라펫·처마 띠 및 후퇴 옥상 설비
	Dress.parapet(b, TOP, 0.55, stone, rgb(52, 56, 62))
	Dress.box(N, "RoofTrim", 0, TOP + 0.52, 0.06, NW + 0.16, 0.16, 0.22, trim)
	rooftopGear(b, TOP, {
		faces = { front = N, left = L, right = R, back = B },
		penthouse = {
			u = -2.2,
			d = 10.6,
			su = 3.2,
			sd = 3.4,
			h = 2.35,
			look = stone,
			copingCol = rgb(52, 56, 62),
			doorFace = "right",
		},
		waterTank = { u = 2.5, d = 11.4, radius = 0.68, h = 1.45 },
		vents = { { u = 0.4, d = 8.4, h = 0.7 } },
		roofAC = { { u = 2.4, d = 7.6, count = 2 } },
	})
end

-- 59 (주)세이브 에너지: 따뜻한 짙은 회갈색(토프) 석재 3층 + 1층 개방 필로티 + 4층 개방 옥상테라스
-- 근거: VU3SzQhssXf4yVACI8-vKw(173°) · FMgQSkUculwV42M9Ist0Xw(173°) · cY9U_Z2skNqNDNEbKDbjQw(173°)
Gangnam5["강남5길 59"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.2, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N, L, R, B, NW, ND = orientNorth(b)
	local h, TOP, ROOF_TOP = NW / 2, 10.6, 12.6
	local taupe: Dress.Look = { color = rgb(104, 96, 90), family = "slate_stone" }
	local seamCol = rgb(78, 72, 68)
	local darkMetal: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local pilotiConc: Dress.Look = { color = rgb(148, 146, 142), material = CONCRETE }
	local pilotiWall: Dress.Look = { color = rgb(64, 62, 60), family = "painted_concrete" }
	local pilotiSoffit: Dress.Look = { color = rgb(46, 48, 52), family = "painted_concrete" }
	local sillCol = rgb(134, 128, 122)
	local stainCol = rgb(74, 68, 64)
	local frame = rgb(38, 40, 44)
	local glassObs = rgb(88, 108, 116)
	local door = b.doorU or 3.2
	clearDoorAisle(model, N, door)

	-- 1층 개방 필로티(u = -h..1.80, d = 0..5.5m) 안쪽 키트 잡가구·좌측 StorefrontCollider_1 정리
	-- (우측 door=3.2 실내 로비·ShopFloor·Entrance*·StorefrontCollider_2 는 100% 보존)
	for _, child in model:GetChildren() do
		if child.Name == "Landmark" or not child:IsA("BasePart") then
			continue
		end
		if child.Name == "StorefrontCollider_1" then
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
		local rel = N.cf:ToObjectSpace(child.CFrame)
		local pos = rel.Position / SPM
		if pos.X < 1.8 and pos.Z > -5.6 and pos.Z < 0.35 and pos.Y < 2.95 then
			child:Destroy()
		end
	end

	-- 상층 본체(2~3층) + 미세 가로 벽돌타일 줄눈(창문 개구부 비껴 분리)
	Dress.mass(N, "Body", -h, h, 3.25, TOP, 0, ND, taupe)
	wallJoints(N, -h + 0.08, 3.02, 3.4, 4.16, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	wallJoints(N, 4.28, h - 0.08, 3.4, 4.16, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	wallJoints(N, -h + 0.08, 3.02, 6.18, 7.46, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	wallJoints(N, 4.28, h - 0.08, 6.18, 7.46, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	wallJoints(N, -h + 0.08, h - 0.08, 9.42, TOP - 0.08, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	for _, sideFace in { L, R, B } do
		local sw = sideFace.width * 0.5 - 0.08
		for _, band in { { 3.4, 4.52 }, { 5.78, 7.72 }, { 8.98, TOP - 0.08 } } do
			wallJoints(sideFace, -sw, sw, band[1], band[2], 0.52, 0, seamCol, 0.012, {
				thick = 0.014,
				noVert = true,
			})
		end
	end

	-- 1층: 왼쪽~중앙 실제 깊은 개방 필로티 주차장(d = 0..5.45m) + 오른쪽 로비 현관(door=3.2 통과 보장)
	Dress.wall(N, "PilotiFront", -h, h, 0, 3.25, 0.16, taupe, {
		{ u0 = -h + 0.6, u1 = 1.6, v0 = 0.0, v1 = 2.98 },
		{ u0 = 1.84, u1 = 4.45, v0 = 0.02, v1 = 2.55 },
	})
	-- 필로티 내부 바닥·천장(매입 LED 2개)·좌측벽·로비 격벽(door=3.2 와 1.36m 이격)·후면 설비벽
	Dress.box(N, "PilotiApron", -1.48, 0.03, -2.72, 6.26, 0.06, 5.46, pilotiConc, false)
	Dress.box(N, "PilotiSoffit", -1.48, 2.96, -2.72, 6.26, 0.12, 5.46, pilotiSoffit, true)
	for _, lu in { -2.85, -0.35 } do
		Dress.box(N, "PilotiLED", lu, 2.89, -2.55, 1.05, 0.04, 0.24, {
			color = rgb(248, 224, 178),
			material = Enum.Material.Neon,
		})
	end
	Dress.box(N, "PilotiWallL", -h + 0.52, 1.49, -2.72, 0.18, 2.98, 5.46, pilotiWall, true)
	Dress.box(N, "PilotiDivider", 1.72, 1.49, -2.72, 0.24, 2.98, 5.46, pilotiWall, true)
	Dress.box(N, "PilotiBackWall", -1.48, 1.49, -5.45, 6.44, 2.98, 0.22, pilotiWall, true)
	-- 필로티 안쪽 후면 설비문·배전함·주차 스토퍼
	Dress.box(N, "PilotiBackDoor", -1.65, 1.05, -5.32, 1.02, 2.1, 0.06, {
		color = rgb(76, 80, 86),
		material = METAL,
	})
	Dress.box(N, "PilotiPanel", 0.45, 1.45, -5.3, 0.52, 0.68, 0.12, {
		color = rgb(168, 172, 176),
		material = METAL,
	})
	for _, su in { -3.05, -0.35 } do
		Dress.box(N, "WheelStop", su, 0.08, -4.35, 1.55, 0.12, 0.16, {
			color = rgb(186, 184, 178),
			material = CONCRETE,
		})
	end
	-- 필로티 상단 날렵한 다크 금속 처마 보(로비 격벽 우측 끝 u=1.92 에서 깔끔 종결)
	Dress.box(N, "PilotiCanopy", (-h + 1.9) * 0.5, 3.12, 0.24, h + 1.94, 0.28, 0.48, darkMetal)

	-- 필로티 우측 기둥 옆 주차 자전거(사진 확인, CanCollide=false, door=3.2 와 2m 이상 이격)
	local bikeLook: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	local bikePieces: { BasePart } = {
		Dress.box(N, "BkFrameB", 1.18, 0.52, -1.25, 0.04, 0.04, 0.72, bikeLook),
		Dress.box(N, "BkFrameT", 1.18, 0.78, -1.22, 0.04, 0.04, 0.64, bikeLook),
		Dress.box(N, "BkSeatPost", 1.18, 0.72, -1.52, 0.04, 0.5, 0.04, bikeLook),
		Dress.box(N, "BkFork", 1.18, 0.66, -0.84, 0.04, 0.68, 0.04, bikeLook),
		Dress.box(N, "BkBar", 1.18, 0.98, -0.84, 0.48, 0.035, 0.04, bikeLook),
		Dress.box(N, "BkSeat", 1.18, 0.98, -1.55, 0.14, 0.05, 0.22, bikeLook),
	}
	for _, wz in { -0.82, -1.78 } do
		local wheel = Dress.box(N, "BkWheel", 1.18, 0.32, wz, 0.06, 0.62, 0.62, bikeLook)
		wheel.Shape = Enum.PartType.Cylinder
		table.insert(bikePieces, wheel)
	end
	safeWeld(N, bikePieces, "PilotiBicycle", bikeLook, false, true)

	-- 오른쪽(서) 로비 출입문(door=3.2 통과 보장) + 양옆 유리 사이드라이트 + 상단 현판 + 번호판 59
	glazing(N, 1.84, door - 0.93, 0.06, 2.48, 1, frame, glassObs, false)
	glazing(N, door + 0.93, 4.45, 0.06, 2.48, 1, frame, glassObs, false)
	doorDetail(N, door, {
		width = 1.85,
		height = 2.42,
		wOff = 0.14,
		frameCol = frame,
		handleCol = rgb(206, 210, 214),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 54),
	})
	local lobbyPlaque = Dress.sign(N, door, 2.74, 0.18, 1.55, 0.28, rgb(42, 44, 48), {
		{ text = "(주)세이브 에너지", color = WHITE, sy = 0.64, thick = 0.018 },
	}, { lit = false })
	fitSignCanvas(
		lobbyPlaque,
		1.55,
		0.28,
		{ { text = "(주)세이브 에너지", color = WHITE, sy = 0.64 } },
		104
	)
	flushPlate(N, h - 0.35, 0.16, "59", 1.88)
	wallUtils(N, {
		wOff = 0.16,
		cctv = { u = 1.72, v = 2.86, yaw = -16 },
	})

	-- 보도 우측 끝 검정 주차 방지 볼라드 2개(door=3.2 ±1.35m 바깥 + CanCollide=false)
	streetProps(N, {
		bollards = {
			{ u = 4.68, w = 1.55, col = rgb(36, 38, 42) },
			{ u = 5.04, w = 1.55, col = rgb(36, 38, 42) },
		},
	})

	for _, sideFace in { L, R, B } do
		Dress.wall(
			sideFace,
			"Wall1F",
			-sideFace.width / 2,
			sideFace.width / 2,
			0,
			3.25,
			0.12,
			taupe
		)
	end

	-- 2층 창문 2개 + 실제 확인된 시트지(w=0.168 창틀 바깥 돌출 가시성 확보, 전화번호 제외)
	local w2l = -2.45
	Dress.window(N, w2l, 5.18, 2.6, 1.88, {
		frame = frame,
		glass = glassObs,
		cols = 2,
		rows = 2,
		sill = sillCol,
	})
	sillStain(N, w2l, 4.2, 2.6, stainCol, 0.015)
	windowSticker(N, w2l + 0.62, 5.65, 0.168, 1.18, 0.86, WHITE, {
		{ text = "태양광", color = rgb(196, 32, 38), sy = 0.72, thick = 0.028 },
	}, { lit = false, canvasH = 108 })

	local w2r = 0.85
	Dress.window(N, w2r, 5.18, 2.65, 1.88, {
		frame = frame,
		glass = glassObs,
		cols = 2,
		rows = 2,
		sill = sillCol,
	})
	sillStain(N, w2r, 4.2, 2.65, stainCol, 0.015)
	windowSticker(N, w2r, 5.65, 0.168, 2.48, 0.86, WHITE, {
		{
			text = "신재생에너지 전문기업",
			color = rgb(30, 38, 62),
			y = 0.28,
			sx = 0.94,
			sy = 0.28,
		},
		{
			text = "(주)세이브 에너지",
			color = rgb(22, 34, 72),
			y = 0.7,
			sx = 0.92,
			sy = 0.5,
			thick = 0.028,
		},
	}, { lit = false, canvasH = 120 })

	-- 오른쪽(서) 세로 계단실 통창
	Dress.window(N, 3.65, 5.75, 1.05, 4.25, {
		frame = frame,
		glass = glassObs,
		cols = 1,
		rows = 4,
		sill = sillCol,
	})
	sillStain(N, 3.65, 3.58, 1.05, stainCol, 0.015)

	-- 3층 비대칭 창 구성: 왼쪽 발코니창+검은 철제 난간, 중앙 가로 슬릿창, 우중앙 세로창 + 은색 환기 캡
	Dress.window(N, -3.65, 8.42, 1.68, 1.8, {
		frame = frame,
		glass = glassObs,
		cols = 2,
		rows = 2,
		sill = sillCol,
	})
	sillStain(N, -3.65, 7.48, 1.68, stainCol, 0.015)
	weldRail(N, -3.65, 7.52, 1.8, 0.88, rgb(34, 36, 40), 0.16, "BalconyRail", false)

	Dress.window(N, -0.75, 8.42, 1.25, 0.52, {
		frame = frame,
		glass = glassObs,
		cols = 2,
		sill = sillCol,
	})
	sillStain(N, -0.75, 8.12, 1.25, stainCol, 0.015)

	Dress.window(N, 1.72, 8.65, 0.86, 1.38, {
		frame = frame,
		glass = glassObs,
		cols = 1,
		rows = 2,
		sill = sillCol,
	})
	sillStain(N, 1.72, 7.92, 0.86, stainCol, 0.015)
	wallUtils(N, {
		wOff = 0.0,
		vents = { { u = 2.38, v = 8.92, size = 0.22 } },
	})

	-- 4층 실제 개방 옥상 테라스 가림벽(중앙 테라스 개구부 + 우측 수평 슬롯 실제 관통, 스티커 금지!)
	local wallT = 0.36
	local wz = -wallT * 0.5
	local function addParapetPiece(u0: number, u1: number, v0: number, v1: number, name: string)
		Dress.box(
			N,
			name,
			(u0 + u1) * 0.5,
			(v0 + v1) * 0.5,
			wz,
			u1 - u0,
			v1 - v0,
			wallT,
			taupe,
			true
		)
	end
	addParapetPiece(-h, -0.95, TOP, ROOF_TOP, "TerracePierL")
	addParapetPiece(-0.95, 1.95, TOP, 10.9, "TerraceSill")
	addParapetPiece(-0.95, 1.95, 12.4, ROOF_TOP, "TerraceLintel")
	addParapetPiece(1.95, 3.35, TOP, ROOF_TOP, "TerracePierMid")
	addParapetPiece(3.35, 4.85, TOP, 11.15, "TerraceSlotSill")
	addParapetPiece(3.35, 4.85, 12.15, ROOF_TOP, "TerraceSlotTop")
	addParapetPiece(4.85, h, TOP, ROOF_TOP, "TerracePierR")
	wallJoints(N, -h + 0.08, -1.0, TOP + 0.1, ROOF_TOP - 0.1, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	wallJoints(N, 2.0, 3.3, TOP + 0.1, ROOF_TOP - 0.1, 0.52, 0, seamCol, 0.012, {
		thick = 0.014,
		noVert = true,
	})
	weldRail(N, 0.5, 10.9, 2.86, 0.92, rgb(34, 36, 40), -0.14, "TerraceRail", false)
	weldRail(N, 4.1, 11.15, 1.46, 0.72, rgb(34, 36, 40), -0.14, "TerraceSlotRail", false)
	-- 테라스 방수 바닥 슬래브(전면 가림벽 -0.36 안쪽) + 좌·우측 4.6m 가림벽 반환 + 상단 금속 두겁
	Dress.box(N, "TerraceDeck", 0, TOP + 0.04, -2.48, NW - 0.76, 0.08, 4.2, {
		color = rgb(142, 140, 136),
		material = CONCRETE,
	}, true)
	Dress.box(N, "RoofCopingFront", 0, ROOF_TOP + 0.05, wz, NW + 0.14, 0.1, wallT + 0.12, darkMetal)
	-- 좌(동 L: +u=앞)·우(서 R: -u=앞) 4층 테라스 측면 반환벽 + 후측 일반 파라펫(모서리 겹침 제거)
	local halfD = ND * 0.5
	local sideTerLen = 4.6 - wallT
	local rearParLen = ND - 4.6 - 0.24
	local sideTerMidL = halfD - wallT - sideTerLen * 0.5
	local rearParMidL = -halfD + 0.24 + rearParLen * 0.5
	Dress.box(
		L,
		"TerraceSideL",
		sideTerMidL,
		(TOP + ROOF_TOP) * 0.5,
		wz,
		sideTerLen,
		ROOF_TOP - TOP,
		wallT,
		taupe,
		true
	)
	Dress.box(
		L,
		"TerraceCopingL",
		sideTerMidL,
		ROOF_TOP + 0.05,
		wz,
		sideTerLen,
		0.1,
		wallT + 0.12,
		darkMetal
	)
	Dress.box(
		L,
		"ParapetRearL",
		rearParMidL,
		TOP + 0.24,
		-0.12,
		rearParLen,
		0.48,
		0.24,
		taupe,
		true
	)
	Dress.box(L, "CopingRearL", rearParMidL, TOP + 0.52, -0.12, rearParLen, 0.08, 0.32, darkMetal)

	Dress.box(
		R,
		"TerraceSideR",
		-sideTerMidL,
		(TOP + ROOF_TOP) * 0.5,
		wz,
		sideTerLen,
		ROOF_TOP - TOP,
		wallT,
		taupe,
		true
	)
	Dress.box(
		R,
		"TerraceCopingR",
		-sideTerMidL,
		ROOF_TOP + 0.05,
		wz,
		sideTerLen,
		0.1,
		wallT + 0.12,
		darkMetal
	)
	Dress.box(
		R,
		"ParapetRearR",
		-rearParMidL,
		TOP + 0.24,
		-0.12,
		rearParLen,
		0.48,
		0.24,
		taupe,
		true
	)
	Dress.box(R, "CopingRearR", -rearParMidL, TOP + 0.52, -0.12, rearParLen, 0.08, 0.32, darkMetal)

	Dress.box(B, "ParapetB", 0, TOP + 0.24, -0.12, NW, 0.48, 0.24, taupe, true)
	Dress.box(B, "CopingB", 0, TOP + 0.52, -0.12, NW + 0.08, 0.08, 0.32, darkMetal)

	-- 동쪽(L, 55 옆 노출면): 2~3층 창 + 3층 발코니 난간 + 우수관 + 도시가스 + 틈새 콘크리트 담장·목재 파렛트
	for _, v in { 5.15, 8.35 } do
		for _, u in { 2.4, -2.2 } do
			Dress.window(L, u, v, 1.25, 1.15, {
				frame = frame,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
			sillStain(L, u, v - 0.6, 1.25, stainCol, 0.015)
		end
	end
	weldRail(L, 2.4, 7.75, 1.38, 0.68, rgb(34, 36, 40), 0.16, "EastBalconyRail", false)
	downpipe(L, halfD - 0.35, TOP, rgb(48, 50, 54), { wOff = 0.12 })
	gasMeterPipe(L, -0.35, 8.6, rgb(222, 186, 46), { wOff = 0.12, meterCount = 2 })
	wallUtils(L, {
		wOff = 0.12,
		meterBox = { u = 3.5, v = 1.45 },
	})
	wallUtils(L, {
		wOff = 0.0,
		vents = {
			{ u = 0.6, v = 4.25 },
			{ u = -3.4, v = 7.55, louver = true },
		},
	})
	Dress.box(L, "GapConcreteWall", 0.4, 0.68, 0.55, 5.0, 1.36, 0.18, {
		color = rgb(154, 152, 146),
		material = CONCRETE,
	})
	local palletLook: Dress.Look = { color = rgb(142, 114, 78), material = WOOD }
	local palPieces: { BasePart } = {
		Dress.box(L, "Pal1", 3.65, 0.08, 0.65, 1.1, 0.14, 0.9, palletLook),
		Dress.box(L, "Pal2", 3.65, 0.24, 0.65, 1.1, 0.14, 0.9, palletLook),
	}
	safeWeld(L, palPieces, "TimberPallets", palletLook, false, true)

	-- 서쪽(R, 61 옆 골목 노출면): 2~3층 창 + 우수관 + 분홍색 낮은 담장(골목 통행 방해 없음)
	for _, v in { 5.15, 8.35 } do
		for _, u in { -2.4, 2.4 } do
			Dress.window(R, u, v, 1.25, 1.15, {
				frame = frame,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
			sillStain(R, u, v - 0.6, 1.25, stainCol, 0.015)
		end
	end
	downpipe(R, halfD - 0.35, TOP, rgb(48, 50, 54), { wOff = 0.12 })
	wallUtils(R, {
		wOff = 0.0,
		vents = {
			{ u = -0.5, v = 4.25 },
			{ u = 0.6, v = 7.55 },
		},
	})
	Dress.box(R, "PinkWingWall", -halfD + 2.0, 0.79, 0.14, 3.6, 1.58, 0.2, {
		color = rgb(196, 154, 158),
		family = "painted_concrete",
	})
	Dress.box(R, "PinkWingCap", -halfD + 2.0, 1.61, 0.14, 3.68, 0.07, 0.24, {
		color = rgb(164, 158, 156),
		material = CONCRETE,
	})

	-- 후면(B): 2~3층 창 + 1층 뒷문 + 벽부착 실외기(Body w=0 밀착) + 우수관(Wall1F w=0.12)
	for _, v in { 5.15, 8.35 } do
		for _, u in { -2.4, 2.4 } do
			Dress.window(B, u, v, 1.4, 1.15, {
				frame = frame,
				glass = glassObs,
				cols = 2,
				sill = sillCol,
			})
			sillStain(B, u, v - 0.6, 1.4, stainCol, 0.015)
		end
	end
	doorDetail(B, 0, {
		width = 1.1,
		height = 2.15,
		wOff = 0.14,
		frameCol = frame,
		walkable = false,
		solidLeaf = true,
		leafCol = rgb(68, 72, 78),
		stepH = 0,
		noMat = true,
	})
	acUnit(B, -2.6, 4.05, 0.0, { scale = 0.92 })
	downpipe(B, h - 0.45, TOP, rgb(48, 50, 54), { wOff = 0.12 })
	wallUtils(B, {
		wOff = 0.0,
		vents = { { u = 0.4, v = 4.25 }, { u = -0.4, v = 7.55, louver = true } },
	})

	-- 옥상 후퇴 계단실 옥탑(개방 테라스 뒤) + 물탱크 + 환기구
	rooftopGear(b, TOP, {
		faces = { front = N, left = L, right = R, back = B },
		penthouse = {
			u = 1.2,
			d = 6.8,
			su = 3.5,
			sd = 3.2,
			h = 2.15,
			look = taupe,
			copingCol = rgb(38, 40, 44),
			doorFace = "front",
		},
		waterTank = { u = -2.8, d = 7.6, radius = 0.65, h = 1.4 },
		vents = { { u = -0.6, d = 8.4, h = 0.65 } },
	})
end

-- ============================================================================
-- 55·53 전용 로컬 헬퍼 (builder-south 구역 전용, 상단 공용부 무수정)
-- ============================================================================

-- 3층·측면 실물 알루미늄 미서기창(Dress.window + 용접 외부 드립후드·이중 새시 틀)
local function sashWindow(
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
		innerSashCol: Color3?,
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
	local sashLook: Dress.Look = {
		color = (opts and opts.innerSashCol) or frameCol,
		material = METAL,
	}
	local sashPieces: { BasePart } = {
		Dress.box(
			f,
			"SwHood",
			u,
			v + sv * 0.5 + 0.085,
			wWall + 0.085,
			su + 0.22,
			0.045,
			0.14,
			sashLook
		),
	}
	if cols == 2 then
		-- 미서기 우측 짝 단차 프레임(입체감)
		local paneW = su * 0.5 - 0.04
		local rightU = u + su * 0.25
		table.insert(
			sashPieces,
			Dress.box(
				f,
				"SwTop",
				rightU,
				v + sv * 0.5 - 0.03,
				wWall + 0.11,
				paneW,
				0.04,
				0.03,
				sashLook
			)
		)
		table.insert(
			sashPieces,
			Dress.box(
				f,
				"SwBot",
				rightU,
				v - sv * 0.5 + 0.03,
				wWall + 0.11,
				paneW,
				0.04,
				0.03,
				sashLook
			)
		)
		table.insert(
			sashPieces,
			Dress.box(f, "SwMid", u + 0.03, v, wWall + 0.115, 0.045, sv - 0.04, 0.035, sashLook)
		)
	end
	safeWeld(f, sashPieces, "WindowSashTrim", sashLook, false, false)
	if opts and opts.stainCol then
		sillStain(f, u, v - sv * 0.5 - 0.12, su, opts.stainCol, wWall + 0.014)
	end
end

-- 원통 금속 지붕 주방 배기 연도 + 지붕 플래싱 칼라 + 우천 갓(용접)
local function roofFlue(
	f: Dress.Face,
	u: number,
	d: number,
	baseV: number,
	height: number,
	col: Color3
)
	local flueLook: Dress.Look = { color = col, material = METAL }
	local pipe =
		Dress.box(f, "RoofFluePipe", u, baseV + height * 0.5, -d, height, 0.24, 0.24, flueLook)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame = f.cf
		* CFrame.new(Vector3.new(u, baseV + height * 0.5, -d) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	local capPieces: { BasePart } = {}
	local collar = Dress.box(f, "RfCollar", u, baseV + 0.08, -d, 0.16, 0.36, 0.36, flueLook)
	collar.Shape = Enum.PartType.Cylinder
	collar.CFrame = f.cf
		* CFrame.new(Vector3.new(u, baseV + 0.08, -d) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	table.insert(capPieces, collar)

	local capLow = Dress.box(f, "RfCapLow", u, baseV + height + 0.1, -d, 0.05, 0.44, 0.44, flueLook)
	capLow.Shape = Enum.PartType.Cylinder
	capLow.CFrame = f.cf
		* CFrame.new(Vector3.new(u, baseV + height + 0.1, -d) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	table.insert(capPieces, capLow)

	local capTop =
		Dress.box(f, "RfCapTop", u, baseV + height + 0.15, -d, 0.06, 0.24, 0.24, flueLook)
	capTop.Shape = Enum.PartType.Cylinder
	capTop.CFrame = f.cf
		* CFrame.new(Vector3.new(u, baseV + height + 0.15, -d) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	table.insert(capPieces, capTop)

	for _, sideSign in { -1, 1 } do
		table.insert(
			capPieces,
			Dress.box(
				f,
				"RfLeg",
				u + sideSign * 0.1,
				baseV + height + 0.05,
				-d,
				0.025,
				0.12,
				0.025,
				flueLook
			)
		)
	end
	safeWeld(f, capPieces, "RoofFlueCap", flueLook, false, true)
end

-- 소형 도로변 라바콘(비충돌, 2파트 용접)
local function curbCone(
	f: Dress.Face,
	u: number,
	w: number,
	bodyCol: Color3,
	stripeCol: Color3,
	baseCol: Color3?,
	baseV: number?
)
	local y0 = baseV or 0
	local baseLook: Dress.Look = { color = baseCol or rgb(34, 36, 40) }
	local bodyLook: Dress.Look = { color = bodyCol }
	local stripeLook: Dress.Look = { color = stripeCol }
	Dress.box(f, "ConeBase", u, y0 + 0.025, w, 0.34, 0.05, 0.34, baseLook, false)
	local conePieces: { BasePart } = {
		Dress.box(f, "CnLo", u, y0 + 0.15, w, 0.22, 0.22, 0.22, bodyLook),
		Dress.box(f, "CnMid", u, y0 + 0.34, w, 0.16, 0.2, 0.16, bodyLook),
		Dress.box(f, "CnHi", u, y0 + 0.5, w, 0.1, 0.16, 0.1, bodyLook),
	}
	safeWeld(f, conePieces, "CurbCone", bodyLook, false, false)
	Dress.box(f, "ConeStripe", u, y0 + 0.34, w, 0.175, 0.08, 0.175, stripeLook, false)
end

-- 업소용 스테인리스 야외 개수대 싱크 테이블(강남5길 53 동측 실측, 1파트 용접)
local function stainlessSinkTable(f: Dress.Face, u: number, w: number)
	local ssLook: Dress.Look = { color = rgb(186, 190, 194), material = METAL }
	local pieces: { BasePart } = {
		-- 상판·깊은 싱크볼·등받이
		Dress.box(f, "SkBasin", u, 0.72, w, 1.24, 0.24, 0.62, ssLook),
		Dress.box(f, "SkRim", u, 0.85, w, 1.28, 0.04, 0.66, ssLook),
		Dress.box(f, "SkSplash", u, 0.94, w - 0.31, 1.28, 0.16, 0.035, ssLook),
		-- 하부 선반
		Dress.box(f, "SkShelf", u, 0.24, w, 1.18, 0.035, 0.56, ssLook),
		-- 수전(구스넥 수도꼭지)
		Dress.box(f, "SkTapV", u - 0.12, 1.02, w - 0.26, 0.032, 0.28, 0.032, ssLook),
		Dress.box(f, "SkTapH", u - 0.12, 1.14, w - 0.18, 0.032, 0.032, 0.18, ssLook),
		Dress.box(f, "SkTapTip", u - 0.12, 1.1, w - 0.1, 0.032, 0.08, 0.032, ssLook),
	}
	for _, lx in { -0.57, 0.57 } do
		for _, lz in { -0.26, 0.26 } do
			table.insert(
				pieces,
				Dress.box(f, "SkLeg", u + lx, 0.42, w + lz, 0.045, 0.84, 0.045, ssLook)
			)
		end
	end
	safeWeld(f, pieces, "OutdoorSinkTable", ssLook, true, true)
	-- 어두운 싱크볼 안쪽 음영판
	Dress.box(
		f,
		"SinkBasinWell",
		u - 0.14,
		0.865,
		w,
		0.62,
		0.015,
		0.48,
		{ color = rgb(98, 102, 108), material = METAL },
		false
	)
end

-- 공용 obladiStandSign 을 호출한 뒤 양면 CanvasSize 보정(TextScaled 100px 상한 대응) + 금속 캡·기초 보강
local function obladiStandSignUpgraded(f: Dress.Face, u: number, w: number)
	local childrenBefore = #f.parent:GetChildren()
	obladiStandSign(f, u, w)
	local allChildren = f.parent:GetChildren()
	local standLabels: { Dress.Label } = {
		{ text = "BISTRO", color = rgb(224, 224, 220), y = 0.1, sy = 0.1 },
		{ text = "오\n블\n라\n디", color = WHITE, x = 0.34, y = 0.56, sx = 0.46, sy = 0.68 },
		{
			text = "W\nI\nN\nE\n&amp;\nP\nA\nS\nT\nA",
			color = rgb(206, 208, 212),
			x = 0.78,
			y = 0.56,
			sx = 0.26,
			sy = 0.68,
		},
	}
	for idx = childrenBefore + 1, #allChildren do
		local child = allChildren[idx]
		if child:IsA("BasePart") and child.Name == "LandmarkSign" then
			-- 4행 세로 한글(sy=0.68)이 100px 상한에 잘리지 않도록 hPx=340 -> 행당 57px, 폭 127px
			fitSignCanvas(child, 0.68, 1.82, standLabels, 340)
		end
	end
	local trimLook: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	local trimPieces: { BasePart } = {
		Dress.box(f, "PsCapT", u, 3.35, w, 0.17, 0.055, 0.82, trimLook),
		Dress.box(f, "PsCapB", u, 1.35, w, 0.17, 0.055, 0.82, trimLook),
		Dress.box(f, "PsCross", u, 0.62, w, 0.055, 0.055, 0.64, trimLook),
	}
	safeWeld(f, trimPieces, "StandSignTrim", trimLook, false, true)
	local footLook: Dress.Look = { color = rgb(146, 144, 138), material = CONCRETE }
	local footPieces: { BasePart } = {
		Dress.box(f, "PsFootL", u, 0.07, w - 0.34, 0.2, 0.14, 0.2, footLook),
		Dress.box(f, "PsFootR", u, 0.07, w + 0.34, 0.2, 0.14, 0.2, footLook),
	}
	safeWeld(f, footPieces, "StandSignFoot", footLook, false, false)
end

-- 55 롯데리아 · ZUMBA(줌바댄스 / ZZIN fitness):
-- 1·2층 중회색 화강석(수동 줄눈 금지) + 3층 차분한 청록 세로 징크패널 + 우측 진차콜 계단실 타워
-- 근거: cY9U_Z2skNqNDNEbKDbjQw(173°) · FMgQSkUculwV42M9Ist0Xw(173°) · JrXqPnxlSmJ2UODPaKFXew(173°) ·
-- DKmIzAha9CVp2cnOhEm5lQ(173°)
Gangnam5["강남5길 55"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 1.7, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N, L, R, B, NW, ND = orientNorth(b)
	local h, TOP = NW * 0.5, 10.5
	local seam = h - 2.35
	local lm, lw = (-h + seam) * 0.5, seam + h

	-- 음영 실측 톤(화강석 자체 600mm PBR 줄눈 사용, 수동 wallJoints 금지)
	local midGranite: Dress.Look = { color = rgb(162, 160, 158), family = "granite_panel" }
	local basePlinth: Dress.Look = { color = rgb(70, 70, 74), family = "granite_panel" }
	local towerStone: Dress.Look = { color = rgb(96, 100, 106), family = "granite_panel" }
	local seafoamPanel: Dress.Look = { color = rgb(98, 140, 132), family = "metal_panel" }
	local sideConcrete: Dress.Look = { color = rgb(174, 174, 172), family = "painted_concrete" }
	local darkCap: Dress.Look = { color = rgb(54, 58, 64), material = METAL }
	local redTrim = rgb(186, 32, 38)
	local darkFrame = rgb(44, 48, 54)
	local whiteFrame = rgb(236, 238, 240)
	local glassMed = rgb(80, 98, 104)

	local door = b.doorU or 1.7
	clearDoorAisle(model, N, door)

	-- 1) 본체 매스: 2층 중회색 화강석(4.08..6.25), 3층 세로 징크(6.25..10.50), 우측 진차콜 계단실 타워(4.08..11.55)
	Dress.mass(N, "Body2F", -h, seam, 4.08, 6.25, 0, ND, midGranite)
	Dress.mass(N, "Body3F", -h, seam, 6.25, TOP, 0, ND, seafoamPanel)
	-- 3층 정면 청록 징크판 약간 돌출(+6cm) + 세로 입상 줄눈(금속 패널 전용)
	Dress.box(N, "TealFrontClad", lm, (6.25 + TOP) * 0.5, 0.03, lw, TOP - 6.25, 0.06, seafoamPanel)
	wallJoints(N, -h + 0.12, seam - 0.12, 6.26, TOP - 0.04, 0, 0.55, rgb(72, 108, 100), 0.066)
	-- 1·2층 경계 수평 석재 물끊기 띠(계단실 하단 포함 연속 마감)
	Dress.box(
		N,
		"StoneBelt1F",
		lm,
		4.08,
		0.09,
		lw + 0.06,
		0.08,
		0.2,
		{ color = rgb(138, 136, 134), family = "granite_panel" }
	)
	Dress.box(
		N,
		"TowerBelt1F",
		(seam + h) * 0.5,
		4.08,
		0.09,
		h - seam + 0.04,
		0.08,
		0.2,
		{ color = rgb(82, 86, 92), family = "granite_panel" }
	)

	-- 우측 진차콜 계단실 타워(4.08..11.55) + 전방·좌측 돌출 진회색 처마 캡
	Dress.mass(N, "StairTower", seam, h, 4.08, 11.55, 0, ND, towerStone)
	local capU0, capU1 = seam - 0.36, h + 0.12
	Dress.box(
		N,
		"StairTowerCap",
		(capU0 + capU1) * 0.5,
		11.58,
		-(ND - 0.24) * 0.5,
		capU1 - capU0,
		0.24,
		ND + 0.42,
		darkCap
	)
	Dress.box(
		N,
		"StairTowerSoffit",
		(capU0 + capU1) * 0.5,
		11.42,
		0.14,
		capU1 - capU0,
		0.08,
		0.28,
		{ color = rgb(38, 42, 46), material = METAL }
	)

	-- 2) 1층 전면 외벽(0..4.08, 두께 0.14): 롯데리아 출입문 door=1.7 ±0.95m 통과 개방 유지
	Dress.wall(N, "Wall1F", -h, h, 0, 4.08, 0.14, midGranite, {
		{ u0 = -h + 0.35, u1 = door - 0.95, v0 = 0.14, v1 = 2.6 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.56 },
		{ u0 = door + 0.95, u1 = seam - 0.3, v0 = 0.14, v1 = 2.6 },
		{ u0 = seam + 0.42, u1 = h - 0.36, v0 = 0.04, v1 = 2.46 },
	})
	-- 1층 하단 진회색 화강석 걸레받이(출입문 ±0.95m 제외)
	Dress.box(
		N,
		"PlinthL",
		(-h + (door - 0.95)) * 0.5,
		0.075,
		0.145,
		(door - 0.95) - -h,
		0.15,
		0.03,
		basePlinth
	)
	Dress.box(
		N,
		"PlinthR",
		((door + 0.95) + seam) * 0.5,
		0.075,
		0.145,
		seam - (door + 0.95),
		0.15,
		0.03,
		basePlinth
	)

	-- 동(L)·서(R)·남(B) 외벽(w=0..0.06 단일 면 정렬)
	for _, sideFace in { L, R, B } do
		Dress.wall(
			sideFace,
			"Side1F",
			-sideFace.width * 0.5,
			sideFace.width * 0.5,
			0,
			3.5,
			0.06,
			sideConcrete
		)
		Dress.box(
			sideFace,
			"SideUpper",
			0,
			(3.5 + TOP) * 0.5,
			0.03,
			sideFace.width,
			TOP - 3.5,
			0.06,
			sideConcrete
		)
	end
	-- 측면 하단 진회색 걸레받이(L u=-2.4, B u=-4.2 서비스문 폭 제외해 Z-파이팅 방지)
	Dress.box(R, "SidePlinth", 0, 0.12, 0.065, R.width, 0.24, 0.02, basePlinth)
	Dress.box(
		L,
		"SidePlinthL",
		(-ND * 0.5 - 2.92) * 0.5,
		0.12,
		0.065,
		ND * 0.5 - 2.92,
		0.24,
		0.02,
		basePlinth
	)
	Dress.box(
		L,
		"SidePlinthR",
		(-1.88 + ND * 0.5) * 0.5,
		0.12,
		0.065,
		ND * 0.5 + 1.88,
		0.24,
		0.02,
		basePlinth
	)
	Dress.box(
		B,
		"SidePlinthL",
		(-NW * 0.5 - 4.72) * 0.5,
		0.12,
		0.065,
		NW * 0.5 - 4.72,
		0.24,
		0.02,
		basePlinth
	)
	Dress.box(
		B,
		"SidePlinthR",
		(-3.68 + NW * 0.5) * 0.5,
		0.12,
		0.065,
		NW * 0.5 + 3.68,
		0.24,
		0.02,
		basePlinth
	)
	-- 동측(L) 북쪽 모서리 3층 청록 징크 감싸기(1.6m) + 세로 줄눈
	Dress.box(
		L,
		"TealReturn",
		L.width * 0.5 - 0.8,
		(6.25 + TOP) * 0.5,
		0.075,
		1.6,
		TOP - 6.25,
		0.03,
		seafoamPanel
	)
	wallJoints(
		L,
		L.width * 0.5 - 1.54,
		L.width * 0.5 - 0.06,
		6.26,
		TOP - 0.04,
		0,
		0.55,
		rgb(72, 108, 100),
		0.094
	)
	-- 서측(R) 북쪽 모서리 계단실 타워 진차콜 화강석 꺾임
	Dress.box(
		R,
		"TowerReturnR",
		-R.width * 0.5 + 1.15,
		(4.08 + TOP) * 0.5,
		0.072,
		2.3,
		TOP - 4.08,
		0.025,
		towerStone
	)

	-- 3) 1층 롯데리아 전면 유리창 + 빨간 상인방 띠 + 따뜻한 실내 조명·메뉴바 + 통과형 출입문
	glazing(N, -h + 0.35, -4.95, 0.14, 2.58, 1, darkFrame, rgb(76, 56, 52), true)
	glazing(N, -4.95, door - 0.95, 0.14, 2.58, 3, darkFrame, rgb(88, 96, 98), false)
	glazing(N, door + 0.95, seam - 0.3, 0.14, 2.58, 2, darkFrame, rgb(88, 96, 98), false)
	-- 실내 상부 붉은 메뉴 보드 띠 + 은은한 따뜻한 천장 조명(유리 너머 실물 깊이감, 출입문 door-0.95=+0.75 이내 한정, 비충돌)
	Dress.box(
		N,
		"InteriorMenuBar",
		-2.15,
		2.22,
		-0.55,
		5.2,
		0.32,
		0.08,
		{ color = rgb(188, 36, 42) },
		false
	)
	Dress.box(
		N,
		"InteriorWarmGlow",
		-2.15,
		2.46,
		-0.62,
		5.3,
		0.08,
		0.14,
		{ color = rgb(255, 224, 174), material = Enum.Material.Neon },
		false
	)
	-- 빨간 수평 캐노피 띠
	Dress.box(N, "RedFasciaBar", lm, 2.66, 0.2, lw - 0.5, 0.16, 0.14, {
		color = redTrim,
		material = METAL,
	})
	-- 롯데리아 통과형 출입문 디테일(빨간 프레임·손잡이·낮은 비충돌 문턱·매트, 상단 RedFasciaBar v=2.58 이격)
	doorDetail(N, door, {
		width = 1.88,
		height = 2.48,
		wOff = 0.14,
		frameCol = redTrim,
		handleCol = rgb(214, 218, 222),
		matCol = rgb(44, 46, 52),
		stepH = 0.05,
		stepCol = rgb(146, 144, 140),
		walkable = true,
		double = true,
	})
	-- 고정 우측 유리창 좌측 칸([2.65, 3.525]) 중앙에 붙인 OPEN 시트지(멀리언 u=3.525 및 통과 개구부 완전 이격)
	windowSticker(N, door + 1.39, 1.48, 0.15, 0.68, 0.32, nil, {
		{ text = "OPEN", color = WHITE, sy = 0.72, stroke = INK, thick = 0.025 },
	}, { lit = false, canvasH = 104 })
	-- 좌측 불투명 포스터 유리 하단 깔끔한 홍보 시트(상표·전화번호 제외)
	windowSticker(N, -5.82, 1.38, 0.22, 1.36, 1.52, rgb(172, 34, 40), {
		{ text = "BURGER", color = rgb(252, 234, 184), y = 0.34, sy = 0.34, thick = 0.025 },
		{ text = "CAFE · SET", color = WHITE, y = 0.72, sy = 0.24 },
	}, { lit = false, solidGlass = true, canvasH = 112 })

	-- 4) 1층 화강석 파사드 입체 백판 + 짙은 코발트 블루-화이트 LOTTERIA / 롯데리아(w=0.14..0.21 밀착 돌출)
	local lotBlue = rgb(22, 62, 144)
	local lotLeftLabels: { Dress.Label } = {
		{
			text = "LOTTERIA",
			color = lotBlue,
			sy = 0.8,
			stroke = WHITE,
			thick = 0.032,
		},
	}
	local lotteriaLeft = Dress.sign(N, -3.65, 3.46, 0.175, 4.95, 0.84, WHITE, lotLeftLabels, {
		lit = true,
	})
	lotteriaLeft.Size = Vector3.new(4.95, 0.84, 0.07) * SPM
	lotteriaLeft.CFrame = N.cf * CFrame.new(Vector3.new(-3.65, 3.46, 0.175) * SPM)
	fitSignCanvas(lotteriaLeft, 4.95, 0.84, lotLeftLabels, 112)

	-- 중앙 빨간 정사각 포인트 패널(상표 L 도안 제외, 중립 흰 대각 바 포인트)
	Dress.box(
		N,
		"LotteriaAccent",
		-0.68,
		3.46,
		0.185,
		0.62,
		0.62,
		0.09,
		{ color = rgb(206, 32, 38), material = METAL }
	)
	local accentRimLook: Dress.Look = { color = rgb(146, 22, 28), material = METAL }
	safeWeld(N, {
		Dress.box(N, "LaT", -0.68, 3.78, 0.19, 0.66, 0.03, 0.1, accentRimLook),
		Dress.box(N, "LaB", -0.68, 3.14, 0.19, 0.66, 0.03, 0.1, accentRimLook),
		Dress.box(N, "LaL", -1.0, 3.46, 0.19, 0.03, 0.64, 0.1, accentRimLook),
		Dress.box(N, "LaR", -0.36, 3.46, 0.19, 0.03, 0.64, 0.1, accentRimLook),
	}, "LotteriaAccentRim", accentRimLook, false, false)

	local lotRightLabels: { Dress.Label } = {
		{
			text = "롯데리아",
			color = lotBlue,
			sy = 0.8,
			stroke = WHITE,
			thick = 0.032,
		},
	}
	local lotteriaRight = Dress.sign(N, 1.72, 3.46, 0.175, 3.75, 0.84, WHITE, lotRightLabels, {
		lit = true,
	})
	lotteriaRight.Size = Vector3.new(3.75, 0.84, 0.07) * SPM
	lotteriaRight.CFrame = N.cf * CFrame.new(Vector3.new(1.72, 3.46, 0.175) * SPM)
	fitSignCanvas(lotteriaRight, 3.75, 0.84, lotRightLabels, 112)

	-- LOTTERIA 좌측 하단 가로 파란 도로명 표지판('강남5길 55', 비점등, w=0.14 밀착)
	local addrBarLabels: { Dress.Label } = {
		{ text = "강남5길 55", color = WHITE, sy = 0.74, thick = 0.014 },
	}
	local addrBar = Dress.sign(
		N,
		-4.65,
		2.88,
		0.16,
		1.24,
		0.24,
		rgb(28, 58, 108),
		addrBarLabels,
		{ lit = false }
	)
	addrBar.Size = Vector3.new(1.24, 0.24, 0.04) * SPM
	addrBar.CFrame = N.cf * CFrame.new(Vector3.new(-4.65, 2.88, 0.16) * SPM)
	fitSignCanvas(addrBar, 1.24, 0.24, addrBarLabels, 96)

	-- 5) 우측 계단실: 1층 유리 현관 + 인터폰 + 건물번호판 55 + 2~3층 진차콜 타워 커튼월(cols=2, rows=8)
	local su = (seam + h) * 0.5
	local sw = h - seam - 0.76
	doorDetail(N, su, {
		width = sw,
		height = 2.42,
		wOff = 0.14,
		frameCol = rgb(216, 218, 222),
		leafCol = rgb(84, 104, 112),
		handleCol = rgb(208, 212, 216),
		stepH = 0.06,
		stepCol = rgb(146, 144, 140),
		noMat = true,
		walkable = false,
		double = true,
	})
	-- 계단실 인터폰 + 우편함 + 밀착 건물번호판 55
	Dress.box(
		N,
		"IntercomBox",
		seam + 0.22,
		1.38,
		0.165,
		0.18,
		0.26,
		0.05,
		{ color = rgb(52, 56, 62), material = METAL }
	)
	flushPlate(N, seam + 0.22, 0.14, "55", 1.88)

	-- 상층 계단실 세로 커튼월(진차콜 외곽 프레임 + 은회색 세로·가로 멀리언 + 중간 층슬래브 암영)
	local cwH = 6.7
	local cwV = 7.55
	local cwW = h - seam - 0.78
	local cwOuterLook: Dress.Look = { color = rgb(48, 52, 58), material = METAL }
	safeWeld(N, {
		Dress.box(N, "CwT", su, cwV + cwH * 0.5 + 0.04, 0.035, cwW + 0.16, 0.08, 0.07, cwOuterLook),
		Dress.box(N, "CwB", su, cwV - cwH * 0.5 - 0.04, 0.035, cwW + 0.16, 0.08, 0.07, cwOuterLook),
		Dress.box(N, "CwL", su - cwW * 0.5 - 0.04, cwV, 0.035, 0.08, cwH, 0.07, cwOuterLook),
		Dress.box(N, "CwR", su + cwW * 0.5 + 0.04, cwV, 0.035, 0.08, cwH, 0.07, cwOuterLook),
	}, "StairCurtainFrame", cwOuterLook, false, true)
	Dress.box(
		N,
		"WindowGlass",
		su,
		cwV,
		0.055,
		cwW,
		cwH,
		0.03,
		{ color = rgb(84, 102, 108), reflect = 0.18 }
	)
	local mullLook: Dress.Look = { color = rgb(186, 190, 194), material = METAL }
	local cwMullPieces: { BasePart } = {
		Dress.box(N, "CmV", su, cwV, 0.082, 0.055, cwH, 0.05, mullLook),
	}
	for rowIdx = 1, 7 do
		local rv = (cwV - cwH * 0.5) + cwH * rowIdx / 8
		table.insert(cwMullPieces, Dress.box(N, "CmH", su, rv, 0.082, cwW, 0.048, 0.05, mullLook))
	end
	safeWeld(N, cwMullPieces, "StairCurtainMullions", mullLook, false, false)
	-- 계단실 층간 참 암영 띠(실내 깊이 힌트)
	for _, slabV in { 6.25, 9.55 } do
		Dress.box(
			N,
			"StairSlabHint",
			su,
			slabV,
			0.074,
			cwW - 0.06,
			0.24,
			0.012,
			{ color = rgb(58, 64, 70) }
		)
	end

	-- 6) 2층 줌바댄스 8칸 흰색 포스터 창문 행(w=0.168 창틀 바깥 돌출: 연두 원형 마크 + '줌·바·댄·스' + 'ZUMBA' + 하단 크림슨 띠)
	local z0, z1 = -h + 0.42, seam - 0.32
	local zw = z1 - z0
	Dress.window(N, (z0 + z1) * 0.5, 5.15, zw, 1.62, {
		frame = darkFrame,
		glass = glassMed,
		cols = 8,
		sill = rgb(144, 142, 138),
	})
	sillStain(N, (z0 + z1) * 0.5, 4.24, zw, rgb(116, 114, 110), 0.015)

	local zumbaLime = rgb(162, 212, 48)
	local baySpecs: { { ch: string?, col: Color3?, sy: number?, mark: boolean? } } = {
		{ ch = nil, col = nil },
		{ ch = nil, col = nil, mark = true },
		{ ch = "줌", col = rgb(42, 138, 62), sy = 0.78 },
		{ ch = "바", col = rgb(196, 44, 62), sy = 0.78 },
		{ ch = "댄", col = rgb(176, 48, 128), sy = 0.78 },
		{ ch = "스", col = rgb(214, 92, 42), sy = 0.78 },
		{ ch = "ZUMBA", col = rgb(42, 138, 62), sy = 0.46 },
		{ ch = nil, col = nil },
	}
	local bayW = zw / 8
	for idx, spec in baySpecs do
		local cu = z0 + bayW * (idx - 0.5)
		local cardW = bayW - 0.12
		if spec.ch and spec.col then
			windowSticker(N, cu, 5.3, 0.168, cardW, 1.14, rgb(242, 244, 244), {
				{
					text = spec.ch,
					color = spec.col,
					sy = spec.sy or 0.76,
					stroke = WHITE,
					thick = 0.028,
				},
			}, { lit = false, canvasH = 108 })
		else
			Dress.box(
				N,
				"ZumbaFrostPanel",
				cu,
				5.3,
				0.168,
				cardW,
				1.14,
				0.025,
				{ color = rgb(242, 244, 244) },
				false
			)
			if spec.mark then
				local ringOut = Dress.box(
					N,
					"ZumbaBayMarkOut",
					cu,
					5.3,
					0.184,
					0.01,
					0.64,
					0.64,
					{ color = rgb(36, 40, 46) },
					false
				)
				ringOut.Shape = Enum.PartType.Cylinder
				ringOut.CastShadow = false
				ringOut.CFrame = N.cf
					* CFrame.new(Vector3.new(cu, 5.3, 0.184) * SPM)
					* CFrame.Angles(0, math.pi * 0.5, 0)
				local ringIn = Dress.box(
					N,
					"ZumbaBayMarkIn",
					cu,
					5.3,
					0.19,
					0.01,
					0.56,
					0.56,
					{ color = zumbaLime },
					false
				)
				ringIn.Shape = Enum.PartType.Cylinder
				ringIn.CastShadow = false
				ringIn.CFrame = N.cf
					* CFrame.new(Vector3.new(cu, 5.3, 0.19) * SPM)
					* CFrame.Angles(0, math.pi * 0.5, 0)
			end
		end
		windowSticker(N, cu, 4.55, 0.168, cardW, 0.26, rgb(198, 38, 66), {
			{ text = "ZUMBA", color = WHITE, sy = 0.72, thick = 0.018 },
		}, { lit = false, canvasH = 104 })
	end

	-- 7) 3층 대형 흰색 ZUMBA / ZZIN fitness 간판 + 좌측 입체 연두 원형 마크(SignPart 전면 0.31 바깥, 전화·실루엣 제외)
	signBox(N, lm, 7.08, 0.14, 10.6, 1.24, rgb(186, 192, 194), rgb(242, 244, 244), {
		{ text = "ZUMBA", color = INK, x = 0.46, sx = 0.46, sy = 0.82, thick = 0.032 },
		{
			text = "ZZIN fitness",
			color = rgb(42, 92, 58),
			x = 0.82,
			sx = 0.28,
			sy = 0.46,
			thick = 0.018,
		},
	}, {
		depth = 0.16,
		trim = 0.045,
		trimCol = rgb(146, 152, 156),
		lit = true,
		canvasH = 112,
	})
	local markU = lm - 4.15
	local zMarkOut = Dress.box(
		N,
		"ZumbaMarkRim",
		markU,
		7.08,
		0.32,
		0.016,
		0.94,
		0.94,
		{ color = rgb(36, 40, 46) },
		false
	)
	zMarkOut.Shape = Enum.PartType.Cylinder
	zMarkOut.CastShadow = false
	zMarkOut.CFrame = N.cf
		* CFrame.new(Vector3.new(markU, 7.08, 0.32) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local zMarkIn = Dress.box(
		N,
		"ZumbaMarkDisc",
		markU,
		7.08,
		0.33,
		0.016,
		0.82,
		0.82,
		{ color = zumbaLime },
		false
	)
	zMarkIn.Shape = Enum.PartType.Cylinder
	zMarkIn.CastShadow = false
	zMarkIn.CFrame = N.cf
		* CFrame.new(Vector3.new(markU, 7.08, 0.33) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	local swirlLook: Dress.Look = { color = rgb(36, 40, 46) }
	local sw1 = Dress.box(N, "ZSw1", markU - 0.04, 7.18, 0.342, 0.42, 0.08, 0.012, swirlLook)
	sw1.CFrame = N.cf
		* CFrame.new(Vector3.new(markU - 0.04, 7.18, 0.342) * SPM)
		* CFrame.Angles(0, 0, math.rad(28))
	local sw2 = Dress.box(N, "ZSw2", markU + 0.04, 6.96, 0.342, 0.42, 0.08, 0.012, swirlLook)
	sw2.CFrame = N.cf
		* CFrame.new(Vector3.new(markU + 0.04, 6.96, 0.342) * SPM)
		* CFrame.Angles(0, 0, math.rad(-22))
	safeWeld(N, { sw1, sw2 }, "ZumbaMarkSwirl", swirlLook, false, false)

	for _, wu in { -5.5, -2.65, 0.2, 3.05 } do
		sashWindow(N, wu, 8.85, 1.35, 1.15, 0.06, whiteFrame, rgb(78, 96, 102), {
			cols = 2,
			sillCol = rgb(186, 190, 192),
			innerSashCol = rgb(216, 220, 224),
		})
	end

	-- 8) 노출된 동측 벽(L, 53번지 자갈 마당에서 정면 노출) + 서측(R) + 남측(B) 창·설비
	-- 동측(L): 2·3층 흰 틀 미서기창, 1층 후측 흰 철문, 지상 실외기 2 + 벽부 실외기 1, PVC 우수관(수직+수평), 가스관·계량기, 환기후드, 경계 연석
	for _, lv in { 5.15, 8.85 } do
		for _, lu in { -2.1, 1.8 } do
			sashWindow(L, lu, lv, 1.35, 1.12, 0.06, whiteFrame, glassMed, {
				cols = 2,
				sillCol = rgb(156, 156, 154),
				stainCol = rgb(124, 124, 122),
				innerSashCol = rgb(210, 214, 216),
			})
		end
	end
	doorDetail(L, -2.4, {
		width = 0.96,
		height = 2.08,
		wOff = 0.06,
		frameCol = rgb(192, 194, 196),
		leafCol = rgb(224, 226, 224),
		handleCol = rgb(142, 146, 152),
		solidLeaf = true,
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.06,
	})
	acUnit(L, 0.55, 0.37, 0.06, { ground = true, scale = 1.0, hoseSide = 1 })
	acUnit(L, 1.75, 0.37, 0.06, { ground = true, scale = 1.0, hoseSide = -1 })
	acUnit(L, -0.35, 4.15, 0.06, { ground = false, scale = 0.92, hoseSide = 1 })
	downpipe(L, 3.0, TOP - 0.1, rgb(146, 150, 156), { wOff = 0.06 })
	downpipe(L, -4.35, TOP - 0.1, rgb(146, 150, 156), { wOff = 0.06 })
	-- 동측 수평 PVC 배수 지관(남측 우수관 -4.35 ~ 북측 우수관 +3.00 연결, TealReturn [3.15..4.75] 회피)
	local pvcLook: Dress.Look = { color = rgb(154, 158, 164), material = METAL }
	safeWeld(L, {
		Dress.box(L, "PvcRun", -0.675, 3.55, 0.11, 7.35, 0.075, 0.075, pvcLook),
		Dress.box(L, "PvcCl1", -2.8, 3.55, 0.09, 0.06, 0.11, 0.09, pvcLook),
		Dress.box(L, "PvcCl2", -0.675, 3.55, 0.09, 0.06, 0.11, 0.09, pvcLook),
		Dress.box(L, "PvcCl3", 1.45, 3.55, 0.09, 0.06, 0.11, 0.09, pvcLook),
	}, "EastHorizontalPVC", pvcLook, false, false)
	gasMeterPipe(L, -3.55, 7.6, rgb(222, 186, 46), { wOff = 0.06, meterCount = 2 })
	wallUtils(L, {
		wOff = 0.06,
		vents = {
			{ u = 2.55, v = 3.25, size = 0.28 },
			{ u = -0.95, v = 7.25, size = 0.22, louver = true },
		},
		meterBox = { u = -1.15, v = 1.52 },
	})
	-- 동측 53번지 자갈 마당 경계 낮은 콘크리트 연석(서비스문 DoorStep [0.05..0.91] 및 실외기 완전 이격)
	Dress.box(
		L,
		"EastBoundaryCurb",
		0,
		0.14,
		1.15,
		ND - 0.4,
		0.28,
		0.22,
		{ color = rgb(154, 152, 148), material = CONCRETE },
		false
	)

	-- 서측(R) · 후면(B) 창문 및 설비
	for _, sv in { 5.15, 8.85 } do
		for _, ru in { -1.6, 2.2 } do
			Dress.window(R, ru, sv, 1.3, 1.1, {
				frame = darkFrame,
				glass = glassMed,
				cols = 2,
				w = 0.06,
				sill = rgb(152, 152, 150),
			})
		end
		for _, bu in { -3.8, 0, 3.8 } do
			Dress.window(B, bu, sv, 1.4, 1.1, {
				frame = darkFrame,
				glass = glassMed,
				cols = 2,
				w = 0.06,
				sill = rgb(152, 152, 150),
			})
		end
	end
	downpipe(R, 4.2, TOP - 0.1, rgb(128, 132, 138), { wOff = 0.06 })
	downpipe(B, 6.4, TOP - 0.1, rgb(128, 132, 138), { wOff = 0.06 })
	doorDetail(B, -4.2, {
		width = 0.96,
		height = 2.08,
		wOff = 0.06,
		frameCol = darkFrame,
		leafCol = rgb(126, 130, 136),
		solidLeaf = true,
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.06,
	})
	acUnit(B, 2.8, 0.355, 0.06, { ground = true, scale = 0.95 })

	-- 9) 전면 좌측 낮은 자연석 옹벽 + 상단 난간(PAIRS2/55 좌측 도로변 실측, CanCollide=false) + CCTV + 라바콘
	local swU = -h - 2.35
	Dress.box(
		N,
		"LeftStoneRetainingWall",
		swU,
		0.39,
		1.65,
		3.2,
		0.78,
		0.28,
		{ color = rgb(138, 134, 128), material = Enum.Material.Cobblestone },
		false
	)
	Dress.box(
		N,
		"LeftStoneWallCap",
		swU,
		0.82,
		1.65,
		3.26,
		0.08,
		0.34,
		{ color = rgb(166, 164, 160), material = Enum.Material.Slate },
		false
	)
	weldRail(N, swU, 0.86, 3.12, 0.42, rgb(52, 56, 62), 1.65, "StoneWallRail", false)
	wallUtils(N, {
		wOff = 0.14,
		cctv = { u = -1.65, v = 2.84, yaw = -16 },
	})
	curbCone(N, 4.42, 0.45, rgb(214, 48, 42), rgb(240, 240, 236))

	-- 10) 옥상 파라펫(계단실 타워 제외) + 옥상 설비(물탱크·실외기·환기구)
	Dress.box(N, "Parapet", lm, TOP + 0.18, -0.07, lw, 0.36, 0.26, seafoamPanel, true)
	Dress.box(
		N,
		"Coping",
		lm,
		TOP + 0.4,
		-0.07,
		lw + 0.08,
		0.08,
		0.32,
		{ color = rgb(52, 92, 86), material = METAL }
	)
	Dress.box(B, "Parapet", -lm, TOP + 0.18, -0.1, lw, 0.36, 0.2, sideConcrete, true)
	Dress.box(L, "Parapet", 0, TOP + 0.18, -0.1, ND - 0.4, 0.36, 0.2, sideConcrete, true)
	rooftopGear(b, TOP, {
		faces = { front = N, left = L, right = R, back = B },
		waterTank = {
			u = -2.4,
			d = ND * 0.62,
			style = "cyl",
			radius = 0.68,
			h = 1.45,
			standH = 0.55,
		},
		roofAC = { { u = 1.2, d = ND * 0.58, count = 2 } },
		vents = {
			{ u = -4.8, d = ND * 0.55, h = 0.65 },
			{ u = -0.4, d = ND * 0.72, h = 0.75 },
		},
	})
end

-- 53 오블라디(OBLADI OBLADA BISTRO WINE & PASTA) + 강남5길 쪽 자갈 주차마당
-- 근거: e_5uf5p_WpMIFpARJ21Kzg(353°) · wpE2r_rzlmAgxZunc0FGcw(353°) · DKmIzAha9CVp2cnOhEm5lQ(173°) ·
-- OWIqlXTy2ytsOPx9eXI9vQ(173°) · AsV_3FuJ4w35WpCKjcBR_Q(353°).
-- 동일 주소 '강남5길 53' 모델이 둘(vw-202-014815 본필지 + vw-203-048498 소멸 별관) 있으므로 둘 다 처리한다.
local function buildObladiMain(model: Model)
	local b = Dress.open(model, { doorAt = 0.0, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	-- vw-202-014815: F = 남쪽(강남6길 정면, W=13.4m), D = 31.1m(남쪽 0..12.2m 본채, 북쪽 12.2..31.1m 자갈 마당)
	local F, L, R = b.front, b.left, b.right
	local h = b.W * 0.5
	local HOUSE_D = 12.2
	local halfD = b.D * 0.5
	local EAVE, RISE = 3.55, 1.65

	local stucco: Dress.Look = { color = rgb(224, 222, 214), family = "dryvit" }
	local corniceLook: Dress.Look = { color = rgb(212, 210, 202), family = "painted_concrete" }
	local roofLook: Dress.Look = { color = rgb(104, 108, 112), family = "roof_metal" }
	local cedarLook: Dress.Look = { color = rgb(138, 84, 46), material = WOOD }
	local bronzeWood = rgb(66, 48, 36)
	local darkFrame = rgb(46, 50, 56)
	local glassMed = rgb(78, 92, 96)
	local door = b.doorU or 0.0
	clearDoorAisle(model, F, door)

	-- 1) 오블라디 단층 박공 본채(d = 0 .. 12.2m, 남측 출입문 door=0 ±0.95m 통과 개방, 동·서 외벽 0.18m 모서리 완전 마감)
	Dress.wall(F, "StuccoFront", -h - 0.18, h + 0.18, 0, EAVE, 0.16, stucco, {
		{ u0 = -h + 0.35, u1 = -1.45, v0 = 0.55, v1 = 2.75 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
	})
	-- 전면 벽·유리 충돌체(출입문 ±0.95m 만 개방, ShellFrontPier 제거분 보완)
	for _, seg in { { -h - 0.18, door - 0.95 }, { door + 0.95, h + 0.18 } } do
		local c = Dress.box(
			F,
			"FrontCollider",
			(seg[1] + seg[2]) * 0.5,
			1.4,
			0.05,
			seg[2] - seg[1],
			2.8,
			0.16,
			stucco,
			true
		)
		c.Transparency = 1
		c.CastShadow = false
		c.CanQuery = false
	end

	-- 남·북 박공벽(외벽면 및 ±(h+0.18) 모서리 완전 밀착) + 수평 돌출 처마 띠몰딩 + 경사 금속지붕(1.0m 리브) + 용마루 캡
	local gableSouthFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, 0.16 * SPM),
		width = b.W + 0.36,
		parent = F.parent,
	}
	Dress.gable(gableSouthFace, "GableSouth", EAVE, b.W + 0.36, RISE, 0.22, stucco)
	Dress.box(F, "SouthCorniceBand", 0, EAVE - 0.1, 0.18, b.W + 0.44, 0.12, 0.24, corniceLook)
	Dress.box(
		F,
		"SouthCorniceCap",
		0,
		EAVE - 0.025,
		0.18,
		b.W + 0.46,
		0.03,
		0.26,
		{ color = rgb(104, 108, 112), material = METAL }
	)

	local rearFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -HOUSE_D * SPM) * CFrame.Angles(0, math.pi, 0),
		width = b.W,
		parent = F.parent,
	}
	Dress.wall(rearFace, "StuccoNorth", -h - 0.18, h + 0.18, 0, EAVE, 0.2, stucco)
	local gableNorthFace: Dress.Face = {
		cf = rearFace.cf * CFrame.new(0, 0, 0.2 * SPM),
		width = b.W + 0.36,
		parent = rearFace.parent,
	}
	Dress.gable(gableNorthFace, "GableNorth", EAVE, b.W + 0.36, RISE, 0.22, stucco)
	Dress.box(rearFace, "NorthCorniceBand", 0, EAVE - 0.1, 0.2, b.W + 0.44, 0.12, 0.24, corniceLook)

	Dress.pitched(F, b.W, HOUSE_D, EAVE, RISE, 0.55, roofLook, 1.0)
	Dress.box(
		F,
		"RoofRidgeCap",
		0,
		EAVE + RISE + 0.14,
		-HOUSE_D * 0.5,
		0.32,
		0.1,
		HOUSE_D + 1.15,
		{ color = rgb(78, 82, 88), material = METAL }
	)

	-- 동·서 외벽(본채 구간 0..12.2m) + 처마 물받이(경사 처마 하단 v=3.36, w=0.52 정렬)
	Dress.wall(R, "StuccoEast", -halfD, -halfD + HOUSE_D, 0, EAVE, 0.18, stucco)
	Dress.wall(L, "StuccoWest", halfD - HOUSE_D, halfD, 0, EAVE, 0.18, stucco)
	local gutterLook: Dress.Look = { color = rgb(94, 98, 104), material = METAL }
	Dress.box(
		R,
		"EastGutter",
		-halfD + HOUSE_D * 0.5,
		EAVE - 0.19,
		0.52,
		HOUSE_D + 1.06,
		0.1,
		0.12,
		gutterLook
	)
	Dress.box(
		L,
		"WestGutter",
		halfD - HOUSE_D * 0.5,
		EAVE - 0.19,
		0.52,
		HOUSE_D + 1.06,
		0.1,
		0.12,
		gutterLook
	)

	-- 지붕 위 은색 원통 주방 연도 2기(경사 지붕면 높이 EAVE+RISE-|u|*RISE/h 에 정확히 안착)
	local slope = RISE / h
	roofFlue(F, -1.2, 5.2, EAVE + RISE - 1.2 * slope - 0.05, 1.65, rgb(168, 172, 176))
	roofFlue(F, 1.8, 8.8, EAVE + RISE - 1.8 * slope - 0.05, 1.45, rgb(168, 172, 176))

	-- 2) 남쪽 정면(F, 강남6길):
	-- 좌측 파노라마 창(4분할 + 상부 수평 트랜섬 레일 + 콘크리트 창대)
	local winU0, winU1 = -h + 0.35, -1.45
	local winMid, winW = (winU0 + winU1) * 0.5, winU1 - winU0
	glazing(F, winU0, winU1, 0.58, 2.72, 4, bronzeWood, glassMed, false)
	-- 상부 가로 트랜섬(상단 0.48m 분할)
	Dress.box(
		F,
		"WindowTransom",
		winMid,
		2.24,
		0.17,
		winW,
		0.06,
		0.075,
		{ color = bronzeWood, material = WOOD }
	)
	Dress.box(F, "WindowSill", winMid, 0.52, 0.2, winW + 0.18, 0.1, 0.22, {
		color = rgb(172, 170, 164),
		material = CONCRETE,
	})
	sillStain(F, winMid, 0.46, winW, rgb(138, 134, 126), 0.165)

	-- 파란 건물번호판 53 (창과 목재 출입문 사이 기둥 u=-1.20 밀착)
	flushPlate(F, -1.2, 0.16, "53", 1.88)

	-- 중앙 허니시더 목재 출입문(door=0.0 ±0.95m 통과 개방) + 우측 고정 목재 유리 사이드라이트(u=+0.95..+1.75)
	local doorWoodPieces: { BasePart } = {
		Dress.box(F, "DwL", door - 0.96, 1.28, 0.18, 0.11, 2.54, 0.12, cedarLook),
		Dress.box(F, "DwR", door + 0.96, 1.28, 0.18, 0.11, 2.54, 0.12, cedarLook),
		Dress.box(F, "DwHead", door, 2.56, 0.18, 2.04, 0.12, 0.12, cedarLook),
		Dress.box(F, "DwTransom", door, 2.24, 0.18, 1.86, 0.065, 0.08, cedarLook),
		-- 우측 고정 목재 사이드라이트 프레임
		Dress.box(F, "SlOuter", 1.75, 1.28, 0.18, 0.1, 2.54, 0.12, cedarLook),
		Dress.box(F, "SlHead", 1.36, 2.56, 0.18, 0.86, 0.12, 0.12, cedarLook),
		Dress.box(F, "SlTransom", 1.36, 2.24, 0.18, 0.74, 0.065, 0.08, cedarLook),
		Dress.box(F, "SlKick", 1.36, 0.26, 0.18, 0.76, 0.44, 0.08, cedarLook),
	}
	safeWeld(F, doorWoodPieces, "CedarStorefrontFrame", cedarLook, false, true)
	-- 통과 출입문 황동 세로 손잡이(비충돌) + 따뜻한 실내 문턱등
	local brassLook: Dress.Look = { color = rgb(196, 162, 86), material = METAL }
	safeWeld(F, {
		Dress.box(F, "BrBar", door + 0.78, 1.12, 0.24, 0.03, 0.62, 0.03, brassLook),
		Dress.box(F, "BrT", door + 0.78, 1.38, 0.21, 0.025, 0.025, 0.06, brassLook),
		Dress.box(F, "BrB", door + 0.78, 0.86, 0.21, 0.025, 0.025, 0.06, brassLook),
	}, "DoorBrassHandle", brassLook, false, false)
	Dress.box(
		F,
		"EntryWarmGlow",
		door,
		2.38,
		-0.45,
		1.45,
		0.08,
		0.14,
		{ color = rgb(255, 218, 158), material = Enum.Material.Neon },
		false
	)
	-- 우측 고정 사이드라이트 유리판 + 흰색 영업시간 비닐 레터링(고정 유리 위 부착, 통로 침범 없음)
	Dress.box(
		F,
		"ShopGlass",
		1.36,
		1.48,
		0.175,
		0.72,
		1.98,
		0.03,
		{ color = rgb(72, 84, 88), reflect = 0.14 }
	)
	windowSticker(F, 1.36, 1.46, 0.22, 0.66, 1.24, nil, {
		{ text = "OB LA DI, OB LA DA", color = WHITE, y = 0.13, sy = 0.11 },
		{ text = "오블라디", color = WHITE, y = 0.29, sy = 0.17, thick = 0.018 },
		{ text = "WINE &amp; MUSIC PUB", color = rgb(232, 232, 228), y = 0.45, sy = 0.1 },
		{
			text = "OPEN AM 11:30\nCLOSE PM 11:00\nBreak time 2:30~5:00",
			color = rgb(234, 234, 230),
			y = 0.74,
			sy = 0.36,
		},
	}, { lit = false, solidGlass = true, canvasH = 190 })

	-- 출입문·사이드라이트 앞 판석 디딤돌(u=-1.12..+1.84, 화단 +1.86 과 이격, 총 높이 0.14m, CanCollide=false)
	Dress.box(
		F,
		"FlagstoneStep",
		0.36,
		0.07,
		0.46,
		2.96,
		0.14,
		0.84,
		{ color = rgb(146, 140, 132), family = "slate_stone" },
		false
	)

	-- 무광 검정 플랫 밸런스 천막(ribbedAwning) + 흰색 밸런스 레터링(높이 70%)
	ribbedAwning(F, 0.38, 2.98, 3.22, 0.8, 0.26, rgb(24, 26, 30), rgb(44, 46, 52))
	local awningLabels: { Dress.Label } = {
		{ text = "BISTRO 오블라디 wine &amp; pasta", color = WHITE, sy = 0.7, thick = 0.018 },
	}
	local awningSign =
		Dress.sign(F, 0.38, 2.59, 0.835, 2.96, 0.25, nil, awningLabels, { lit = true })
	fitSignCanvas(awningSign, 2.96, 0.25, awningLabels, 96)

	-- 작은 검정 돌출 OPEN 표지판(u=+2.06)
	signBox(
		F,
		2.06,
		2.16,
		0.19,
		0.44,
		0.24,
		rgb(28, 30, 34),
		rgb(24, 26, 30),
		{ { text = "OPEN", color = WHITE, sy = 0.72 } },
		{ depth = 0.06, trim = 0.02, lit = true, canvasH = 96 }
	)

	-- 우측 입체 돌출 정사각 흰색 OBLADI OBLADA 부조 간판(상표 보행 실루엣 제외 -> 미니멀 암색 가로 바)
	Dress.box(
		F,
		"ObladiReliefPanel",
		3.55,
		1.85,
		0.21,
		1.86,
		1.86,
		0.1,
		{ color = rgb(232, 232, 228), family = "painted_concrete" }
	)
	Dress.box(F, "ObladiDivider", 3.55, 1.46, 0.268, 1.24, 0.048, 0.016, { color = INK })
	local reliefLabels: { Dress.Label } = {
		{ text = "OBLADI\nOBLADA", color = INK, y = 0.33, sy = 0.48, thick = 0.032 },
		{ text = "Life Goes On", color = rgb(44, 46, 50), y = 0.84, sy = 0.16, thick = 0.014 },
	}
	local reliefSign =
		Dress.sign(F, 3.55, 1.85, 0.275, 1.76, 1.76, nil, reliefLabels, { lit = true })
	fitSignCanvas(reliefSign, 1.76, 1.76, reliefLabels, 180)

	-- 부조 간판 상단 원형 검정 스포트라이트 1기
	local spotLook: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local spotPieces: { BasePart } = {
		Dress.box(F, "SpBase", 3.55, 3.12, 0.18, 0.1, 0.12, 0.04, spotLook),
		Dress.box(F, "SpArm", 3.55, 3.12, 0.32, 0.035, 0.035, 0.26, spotLook),
	}
	local spotHead = Dress.box(F, "SpHead", 3.55, 3.06, 0.45, 0.16, 0.14, 0.14, spotLook)
	spotHead.Shape = Enum.PartType.Cylinder
	spotHead.CFrame = F.cf
		* CFrame.new(Vector3.new(3.55, 3.06, 0.45) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
		* CFrame.Angles(0, 0, -0.45)
	table.insert(spotPieces, spotHead)
	safeWeld(F, spotPieces, "SignSpotlight", spotLook, false, false)
	Dress.box(
		F,
		"SignSpotBulb",
		3.55,
		3.01,
		0.46,
		0.09,
		0.04,
		0.09,
		{ color = rgb(255, 228, 174), material = Enum.Material.Neon },
		false
	)

	-- 우측 낮은 콘크리트 화단(u=+1.86..+6.26, 디딤돌 +1.84 및 출입문 ±1.35m 완전 이격, 비충돌) + 흰 화분 1 + 그라스 관목 1
	Dress.box(
		F,
		"FrontPlanterCurb",
		4.06,
		0.14,
		0.4,
		4.4,
		0.28,
		0.48,
		{ color = rgb(156, 154, 148), material = CONCRETE },
		false
	)
	Dress.box(
		F,
		"FrontPlanterSoil",
		4.06,
		0.27,
		0.4,
		4.24,
		0.04,
		0.36,
		{ color = rgb(72, 64, 56) },
		false
	)
	Dress.box(
		F,
		"FrontWhitePot",
		2.68,
		0.41,
		0.42,
		0.28,
		0.26,
		0.28,
		{ color = rgb(236, 236, 232), family = "painted_concrete" },
		false
	)
	Dress.box(F, "FrontPotShrub", 2.68, 0.68, 0.42, 0.36, 0.34, 0.36, {
		color = rgb(68, 102, 54),
		material = Enum.Material.LeafyGrass,
	})
	Dress.box(F, "FrontOrnamentalGrass", 4.15, 0.48, 0.42, 0.92, 0.44, 0.52, {
		color = rgb(116, 94, 62),
		material = Enum.Material.LeafyGrass,
	})

	-- 3) 북쪽 뒷면(rearFace, 강남5길 자갈 주차마당 쪽): 뒷문 좌·우 분할 콘크리트 기초띠, 목재 유리 뒷문+조명, 흰 액자 간판, 좌·우 어두운 창
	local baseStripLook: Dress.Look = { color = rgb(154, 152, 148), material = CONCRETE }
	Dress.box(
		rearFace,
		"NorthBaseStripL",
		(-h - 0.18 - 1.73) * 0.5,
		0.14,
		0.21,
		-1.73 - (-h - 0.18),
		0.28,
		0.04,
		baseStripLook
	)
	Dress.box(
		rearFace,
		"NorthBaseStripR",
		(-0.47 + h + 0.18) * 0.5,
		0.14,
		0.21,
		(h + 0.18) - -0.47,
		0.28,
		0.04,
		baseStripLook
	)
	Dress.window(rearFace, -4.2, 1.68, 1.12, 0.95, {
		frame = darkFrame,
		glass = glassMed,
		cols = 1,
		w = 0.2,
		sill = rgb(166, 164, 158),
	})
	doorDetail(rearFace, -1.1, {
		width = 1.18,
		height = 2.24,
		wOff = 0.2,
		frameCol = rgb(124, 76, 44),
		leafCol = rgb(72, 84, 90),
		handleCol = rgb(196, 166, 94),
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0,
	})
	-- 자갈 마당 상면(v=0.16) 위에 노출되는 콘크리트 디딤판(비충돌)
	Dress.box(
		rearFace,
		"RearDoorThreshold",
		-1.1,
		0.185,
		0.56,
		1.46,
		0.05,
		0.72,
		{ color = rgb(162, 160, 154), material = CONCRETE },
		false
	)
	-- 뒷문 상부 유리창 레터링(손잡이 HbBar u=-0.72, v=0.78..1.46 및 HbPush 회피)
	windowSticker(rearFace, -1.14, 1.68, 0.24, 0.68, 0.46, nil, {
		{ text = "OBLADI\n오블라디", color = WHITE, sy = 0.68, thick = 0.016 },
	}, { lit = false, solidGlass = true, canvasH = 120 })
	wallUtils(rearFace, {
		wOff = 0.2,
		lamps = { { u = -1.1, v = 2.52, col = INK } },
	})
	signBox(rearFace, 0.9, 1.75, 0.24, 1.68, 0.98, rgb(52, 54, 58), rgb(242, 242, 238), {
		{ text = "OBLADI\nOBLADA", color = INK, y = 0.36, sy = 0.52, thick = 0.025 },
		{ text = "BISTRO WINE &amp; MUSIC PUB", color = rgb(58, 60, 64), y = 0.82, sy = 0.18 },
	}, { depth = 0.08, trim = 0.03, lit = true, canvasH = 140 })
	Dress.window(rearFace, 3.3, 1.68, 1.45, 0.85, {
		frame = darkFrame,
		glass = glassMed,
		cols = 2,
		w = 0.2,
		sill = rgb(166, 164, 158),
	})

	-- 4) 동쪽 벽(R, wpE2r_rzlm 실측): 점심식사 현수막(전화번호 제외), 노란 강관 보호대, 흰 철문 + 상부 우회 가스배관 아치·계량기, 스테인리스 야외 개수대, 창·실외기·우수관
	signBox(R, -halfD + 3.65, 2.82, 0.22, 3.85, 0.88, rgb(32, 28, 30), rgb(40, 34, 34), {
		{
			text = '<font color="#E67A68">오블라디 점심식사 OPEN</font>',
			color = rgb(230, 122, 104),
			y = 0.34,
			sy = 0.44,
			thick = 0.02,
		},
		{
			text = "파스타 &amp; 스테이크",
			color = WHITE,
			y = 0.76,
			sy = 0.34,
			thick = 0.018,
		},
	}, { depth = 0.08, trim = 0.035, lit = true, canvasH = 128 })
	-- 하단 붉은 포인트 바(signBox 하단 베젤 v=2.345 바로 아래 밀착)
	Dress.box(
		R,
		"LunchBannerAccent",
		-halfD + 3.65,
		2.31,
		0.22,
		3.92,
		0.07,
		0.08,
		{ color = rgb(186, 44, 48), material = METAL }
	)
	-- 남동 모서리 밝은 노란색 수직 배관 보호대
	Dress.box(
		R,
		"YellowPipeGuard",
		-halfD + 2.05,
		0.59,
		0.25,
		0.22,
		1.18,
		0.16,
		{ color = rgb(228, 192, 28), material = METAL },
		true
	)
	-- 흰색 철제 서비스 도어
	doorDetail(R, -halfD + 3.55, {
		width = 1.12,
		height = 2.06,
		wOff = 0.18,
		frameCol = rgb(198, 196, 190),
		leafCol = rgb(222, 220, 214),
		handleCol = rgb(154, 158, 162),
		solidLeaf = true,
		walkable = false,
		double = false,
		noMat = true,
		stepH = 0.04,
	})
	-- 서비스 도어 위로 꺾여 넘어가는 아연도금 배관 아치(w=0.22 로 gasMeterPipe 입상관과 동일 면 연결) + 회색 가스 계량기함·적색 밸브
	local galvLook: Dress.Look = { color = rgb(168, 172, 176), material = METAL }
	safeWeld(R, {
		Dress.box(R, "GaUp", -halfD + 2.05, 1.7, 0.22, 0.052, 1.08, 0.052, galvLook),
		Dress.box(R, "GaTop", -halfD + 3.55, 2.24, 0.22, 3.05, 0.052, 0.052, galvLook),
		Dress.box(R, "GaDn", -halfD + 5.05, 1.96, 0.22, 0.052, 0.56, 0.052, galvLook),
	}, "EastGasPipeArch", galvLook, false, false)
	gasMeterPipe(
		R,
		-halfD + 5.05,
		1.72,
		rgb(168, 172, 176),
		{ wOff = 0.18, meterV = 1.62, meterCount = 1 }
	)
	-- 업소용 스테인리스 야외 개수대 테이블(가스 입상관 -halfD+5.05 와 충분한 간격 유지)
	stainlessSinkTable(R, -halfD + 5.95, 0.54)
	-- 동측 창문·실외기·우수관
	Dress.window(R, -halfD + 9.2, 1.72, 0.9, 0.92, {
		frame = darkFrame,
		glass = glassMed,
		cols = 1,
		w = 0.18,
		sill = rgb(168, 166, 160),
	})
	acUnit(R, -halfD + 11.4, 0.37, 0.18, { ground = true, scale = 1.0 })
	downpipe(R, -halfD + 11.95, EAVE - 0.12, rgb(138, 142, 148), { wOff = 0.18 })

	-- 5) 서쪽 벽(L, 좁은 골목 쪽 실측): 어두운 창 2개, 지상 실외기 1, 검은 주방 배기 입상덕트, 우수관
	for _, lu in { halfD - 3.6, halfD - 8.2 } do
		Dress.window(L, lu, 1.85, 1.35, 0.9, {
			frame = darkFrame,
			glass = glassMed,
			cols = 2,
			w = 0.18,
			sill = rgb(168, 166, 160),
		})
	end
	acUnit(L, halfD - 10.6, 0.355, 0.18, { ground = true, scale = 0.95 })
	downpipe(L, halfD - 0.55, EAVE - 0.12, rgb(138, 142, 148), { wOff = 0.18 })
	-- 처마 위로 솟은 검은 수직 배기 덕트
	local ventLook: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	safeWeld(L, {
		Dress.box(L, "WvIn", halfD - 6.0, 1.15, 0.24, 0.16, 0.16, 0.16, ventLook),
		Dress.box(L, "WvRiser", halfD - 6.0, 2.7, 0.3, 0.16, 3.16, 0.16, ventLook),
		Dress.box(L, "WvCap", halfD - 6.0, 4.32, 0.3, 0.28, 0.07, 0.28, ventLook),
	}, "WestExhaustStack", ventLook, false, true)

	-- 6) 북쪽 개방 자갈 주차마당(d = 12.2 .. 31.1m) + 사다리꼴 콘크리트 진입로 + 양측 조경석·관목 + 초록 메시 펜스
	local lotD = b.D - HOUSE_D
	Dress.box(
		F,
		"GravelLot",
		0,
		0.08,
		-(HOUSE_D + lotD * 0.5),
		b.W + 0.6,
		0.16,
		lotD,
		{ color = rgb(184, 178, 166), material = Enum.Material.Pebble },
		true
	)
	-- 남측 강남6길 앞마당 자갈(FlagstoneStep v=0.14 아래로 자연스럽게 단차)
	Dress.box(
		F,
		"SouthGravel",
		0,
		0.04,
		0.9,
		b.W + 0.6,
		0.08,
		1.8,
		{ color = rgb(176, 172, 162), material = Enum.Material.Pebble },
		true
	)
	-- 강남5길 보도 접속 넓은 사다리꼴 콘크리트 진입 경사로(내부 z=-29.4..-26.0, 연석 z=-31.1..-29.4 무중첩 맞댐)
	local driveLook: Dress.Look = { color = rgb(192, 188, 178), material = CONCRETE }
	Dress.box(F, "ConcreteDriveInner", 0, 0.09, -(b.D - 3.4), 6.6, 0.16, 3.4, driveLook, true)
	Dress.box(F, "ConcreteDriveCurb", 0, 0.09, -(b.D - 0.85), 7.8, 0.16, 1.7, driveLook, true)

	-- 진입로 양옆 연속 흑회색 조경석 화단열(5기씩, 진입로 ±3.9m 바깥쪽 정렬) + 낮은 관목(LeafyGrass)
	local rng = Random.new(5301)
	local boulderLook: Dress.Look = { color = rgb(102, 96, 88), family = "slate_stone" }
	for _, side in { -1, 1 } do
		for i = 0, 4 do
			local rx = side * (4.2 + i * 0.58)
			local rz = -(b.D - 1.15) + rng:NextNumber(-0.32, 0.32)
			local rock = Dress.box(
				F,
				"LotBoulder",
				rx,
				0.32,
				rz,
				rng:NextNumber(0.62, 0.9),
				rng:NextNumber(0.42, 0.64),
				rng:NextNumber(0.54, 0.78),
				boulderLook,
				true
			)
			rock.CFrame *= CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		end
		Dress.box(F, "LotShrubA", side * 5.05, 0.48, -(b.D - 2.2), 2.1, 0.6, 1.35, {
			color = rgb(88, 106, 56),
			material = Enum.Material.LeafyGrass,
		})
		Dress.box(F, "LotShrubB", side * 5.85, 0.42, -(b.D - 1.7), 1.3, 0.48, 1.05, {
			color = rgb(104, 108, 64),
			material = Enum.Material.LeafyGrass,
		})
	end
	-- 강남5길 보도 경계 소형 노랑/검정 라바콘(ConcreteDriveCurb 모서리 위 v=0.17 안착, 조경석 완전 이격)
	curbCone(F, 3.55, -(b.D - 0.35), rgb(228, 184, 34), rgb(34, 36, 40), nil, 0.17)

	-- 동쪽 경계 초록 메시 펜스(한 칸 용접 후 복제)
	local green: Dress.Look = { color = rgb(44, 134, 78), material = METAL }
	local PANEL = 2.4
	local pieces: { BasePart } = {}
	local function wire(su: number, sv: number, sw: number, u: number, v: number, w: number)
		local p = Dress.box(R, "Wire", u, v, w, su, sv, sw, green)
		table.insert(pieces, p)
	end
	wire(PANEL, 0.045, 0.045, 0, 1.15, 0)
	wire(PANEL, 0.04, 0.04, 0, 0.15, 0)
	wire(0.06, 1.25, 0.06, -PANEL * 0.5, 0.62, 0)
	for i = 1, 11 do
		wire(0.025, 1.0, 0.025, -PANEL * 0.5 + i * PANEL / 12, 0.65, 0)
	end
	local mesh, meshCf = Dress.weld(pieces, "LotMeshFence", green)
	local baseInv = R.cf:Inverse()
	local localMeshCf = baseInv * meshCf
	local count = math.floor(lotD / PANEL)
	for i = 0, count - 1 do
		local c = mesh:Clone()
		c.CFrame = R.cf
			* CFrame.new(Vector3.new(-halfD + HOUSE_D + (i + 0.5) * PANEL, 0.16, 0.25) * SPM)
			* localMeshCf
		c.CanCollide = true
		c.Parent = F.parent
	end
	mesh:Destroy()

	-- 강남6길 쪽 남서 모서리 앞마당 양면 검은 지주간판(CanvasSize 보정·전화번호 제외)
	obladiStandSignUpgraded(F, -h + 0.55, 1.0)
end

-- vw-203-048498: 실물에서는 철거된 북서 별관 자리 -> 가짜 건물을 완전히 비우고,
-- 강남5길 북서 모서리 도로변 검은 지주간판(OWIqlXTy2ytsOPx9eXI9vQ:173 확인)만 세운다.
local function buildObladiLotSign(model: Model)
	local b = Dress.open(model, { everything = true })
	if not b then
		return
	end
	local N = orientNorth(b)
	obladiStandSignUpgraded(N, b.W * 0.5 - 0.7, -0.8)
end

local function isAnnex53(m: Model): boolean
	if m:GetAttribute("blockId") == "vw-203-048498" then
		return true
	end
	local body = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor")
	if body and body:IsA("BasePart") then
		return math.min(body.Size.X, body.Size.Z) < 28 -- 5.2m 별관 vs 13.4m 본필지
	end
	return false
end

Gangnam5["강남5길 53"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남5길 53"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		if isAnnex53(target) then
			buildObladiLotSign(target)
		else
			buildObladiMain(target)
		end
	end
end

return Gangnam5
