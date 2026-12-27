--!strict
-- 강남1길 북측(37·39·45×2·49·55·57) + 88-15·88-21 + 121-5 (9개 주소 키, 10동).
-- Section J 전면 실사 정밀 보수 + EXPERT_FACADE.md 디테일 기준 적용.
-- 근거: 로컬 PAIRS 8건(37·39·49·55·57·88-15·88-21·121-5) + 네이버 거리뷰 26개 파노라마/Level-L 크롭:
--   GXJBwnOgRcvHuniX5wWfEA, O-5_4Dbv6N5mSlrn4OEa7A, 7xHh5ACSV4dJt1k2MECFxw,
--   tuQsgzIeliRgpnmdxFXqag, L-IGZ5r7d70SK9Lq15-ayQ, VfN3M9Yymf7HjFCGPmSsFA,
--   lImydjSFGpGhKpYXI4fmmg, TqC0JsG3b-PaTTmK2W5OhQ,
--   MjVE5qo7v0dj4XJ_SZjUBA, 8FmTyFLxteqEXf1B-0IZSQ, YMYYb5a5rPMMt4oZgVrbxA,
--   afYrq3H7Wt5xqfLWijuf_A, grkR3cBqcdrrq_RCopeUzg, _aPFj9jZTk1VBeNFp5bUPw,
--   tlwaV44JVMkiPqcfpkSOcQ, 21sbxGoy1wHcvtMTRqty3A, 9k8sCjYwyhpzvYvWK-TkoA,
--   RwwcZV4E0rhJyZpxlEQnIQ, yDqQ_Cx5cXv0fg2w1pDjzQ, VCG2y6dRai1s7AOF00qrDg,
--   VTTPpo6yZIk_p2HFNOuj5g, Y84GSjxwzHCSl3XAQSAEKA, DO5d25wAVmXyeMzpfUQN5g,
--   06h_eOIdQpkS-_ZycYuqag, myscE3fF1yimmKG-PKsDnA, OW7JjfxTKKfEdFrPAUOf3g, Zlc_LHdC-STnDtC7pWJDiQ.
-- 규칙: granite_panel 수동 줄눈 0건(d84a1fb 자동 600mm 줄눈 사용), 전화번호/인물/번호판/로고/추정 상호 0건,
--   구형 관목 0건(MeshTemplates.placeShrub 사용), 55·57·88-21 ShopFloor 출입문 완전 통과 유지.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local CHARCOAL = rgb(44, 48, 54)
local SILVER = rgb(188, 194, 200)
local DARK_GLASS = rgb(36, 46, 54)
local TEAL_GLASS = rgb(38, 66, 78)
local METAL = Enum.Material.Metal
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"
local LOOK_CHARCOAL: Dress.Look = { color = CHARCOAL, material = METAL }
local LOOK_SILVER: Dress.Look = { color = SILVER, material = METAL }
local LOOK_WHITE_METAL: Dress.Look = { color = rgb(232, 234, 236), material = METAL }
local LOOK_STAIN: Dress.Look = { color = rgb(92, 88, 84), material = Enum.Material.Concrete }
local LOOK_PVC: Dress.Look = { color = rgb(186, 188, 184), material = Enum.Material.SmoothPlastic }
local LOOK_GAS_YELLOW: Dress.Look = { color = rgb(224, 184, 38), material = METAL }
local LOOK_AC_WHITE: Dress.Look = { color = rgb(222, 224, 220), material = METAL }
local LOOK_CONCRETE_SILL: Dress.Look = { color = rgb(134, 136, 138), family = "painted_concrete" }

local Gangnam1North = {}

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
			marker.Size = V(1, 1, 1)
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

-- ── EXPERT_FACADE 공용 정밀 부품(용접으로 파트 절감 + 실사 디테일 극대화) ──

-- 1) 용접 유리 전면(멀리언 1파트 용접 + 상·하부 프레임; 전면 글자는 wz+0.09 이상 배치해 잘림 방지)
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
	wOff: number?,
	transomV: number?
)
	if u1 - u0 < 0.2 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	local wz = wOff or 0.11
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.22 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.42)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	local pieces: { BasePart } = {}
	for i = 0, cols do
		table.insert(
			pieces,
			Dress.box(f, "M", u0 + w * i / cols, vm, wz + 0.025, 0.055, h, 0.06, fl)
		)
	end
	table.insert(pieces, Dress.box(f, "M", mid, v1 - 0.03, wz + 0.025, w, 0.06, 0.06, fl))
	table.insert(pieces, Dress.box(f, "M", mid, v0 + 0.03, wz + 0.025, w, 0.055, 0.06, fl))
	if transomV then
		table.insert(pieces, Dress.box(f, "M", mid, transomV, wz + 0.025, w, 0.05, 0.055, fl))
	end
	local m = Dress.weld(pieces, "ShopMullions", fl)
	m.CanCollide = false
	m.Parent = f.parent
end

-- 2) 정밀 창호: 외부 틀 + 내부 슬라이딩 새시 + 돌출 창턱 + 창턱 하부 빗물 얼룩 + 선택 방범창
local function richWindow(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3,
		sash: Color3?,
		glass: Color3?,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Dress.Look?,
		stain: boolean?,
		bars: boolean?,
		blind: boolean?,
	}
)
	local w = opts.w or 0
	local cols = opts.cols or 2
	local rows = opts.rows or 1
	local outerL: Dress.Look = { color = opts.frame, material = METAL }
	local innerL: Dress.Look = { color = opts.sash or opts.frame, material = METAL }

	-- 깊은 창틀 리세스 + 반사 유리
	Dress.box(f, "WinFrame", u, v, w + 0.035, su + 0.14, sv + 0.14, 0.08, outerL)
	Dress.box(f, "WindowGlass", u, v, w + 0.068, su, sv, 0.028, {
		color = opts.glass or DARK_GLASS,
		reflect = 0.24,
	})
	if opts.blind then
		Dress.box(f, "WinBlind", u, v + sv * 0.18, w + 0.082, su - 0.12, sv * 0.42, 0.014, {
			color = rgb(216, 214, 206),
		})
	end
	-- 내부 새시 프레임 + 칸살 (1파트 용접)
	local sashP: { BasePart } = {}
	local function addS(pu: number, pv: number, ssu: number, ssv: number)
		table.insert(sashP, Dress.box(f, "S", pu, pv, w + 0.095, ssu, ssv, 0.045, innerL))
	end
	addS(u, v + sv * 0.5 - 0.035, su, 0.055)
	addS(u, v - sv * 0.5 + 0.035, su, 0.055)
	addS(u - su * 0.5 + 0.035, v, 0.055, sv)
	addS(u + su * 0.5 - 0.035, v, 0.055, sv)
	for i = 1, cols - 1 do
		addS(u - su * 0.5 + su * i / cols, v, 0.05, sv)
	end
	for r = 1, rows - 1 do
		addS(u, v - sv * 0.5 + sv * r / rows, su, 0.05)
	end
	local sashU = Dress.weld(sashP, "WinSash", innerL)
	sashU.CanCollide = false
	sashU.Parent = f.parent

	-- 외부 상인방/창턱 + 빗물 얼룩 2줄
	local sillL = opts.sill or LOOK_CONCRETE_SILL
	Dress.box(f, "WinSill", u, v - sv * 0.5 - 0.09, w + 0.09, su + 0.26, 0.09, 0.18, sillL)
	if opts.stain ~= false then
		for _, sx in { -su * 0.44, su * 0.44 } do
			local st = Dress.box(
				f,
				"SillStain",
				u + sx,
				v - sv * 0.5 - 0.34,
				w + 0.015,
				0.10,
				0.42,
				0.012,
				LOOK_STAIN
			)
			st.Transparency = 0.58
			st.CastShadow = false
		end
	end
	if opts.bars then
		local bp: { BasePart } = {}
		local nBars = math.max(3, math.floor(su / 0.18))
		for i = 0, nBars do
			local bu = u - su * 0.48 + (su * 0.96) * i / nBars
			table.insert(
				bp,
				Dress.box(f, "B", bu, v, w + 0.135, 0.022, sv - 0.04, 0.022, LOOK_SILVER)
			)
		end
		for _, bv in { v - sv * 0.28, v + sv * 0.28 } do
			table.insert(bp, Dress.box(f, "B", u, bv, w + 0.135, su, 0.024, 0.024, LOOK_SILVER))
		end
		local bU = Dress.weld(bp, "WinBars", LOOK_SILVER)
		bU.CanCollide = false
		bU.Parent = f.parent
	end
end

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이) + 순수 ASCII 영문만 BuilderSans ExtraBold(한글 CJK 글꼴 보존!)
local function fitSignCanvas(signPart: Instance?, canvasH: number, opts: { noRichText: boolean? }?)
	if not signPart then
		return
	end
	local sg = signPart:FindFirstChildWhichIsA("SurfaceGui", true)
	if not sg then
		return
	end
	local host = sg.Parent
	local hPx = math.clamp(math.floor(canvasH + 0.5), 92, 320)
	if host and host:IsA("BasePart") then
		local oldH = sg.CanvasSize.Y
		local aspect = math.max(0.4, host.Size.X / math.max(0.05, host.Size.Y))
		local wPx = math.clamp(math.floor(hPx * aspect + 0.5), 92, 2048)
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
			if #plain > 0 and not string.find(plain, "[\128-\255]") then
				desc.FontFace =
					Font.new(FONT_LATIN_BOLD, Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal)
			end
		end
	end
end

-- 3) 3D 프레임 간판 + 선택 상단 구즈넥 조명등(용접)
local function framedSign(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	board: Color3?,
	labels: { Dress.Label },
	opts: {
		frameCol: Color3?,
		lamps: number?,
		lit: boolean?,
	}?
): Part
	local o = opts or {}
	local signPart = Dress.sign(f, u, v, w, su, sv, board, labels, { lit = o.lit })
	if board then
		local fl: Dress.Look = { color = o.frameCol or CHARCOAL, material = METAL }
		local fp: { BasePart } = {}
		table.insert(
			fp,
			Dress.box(f, "F", u, v + sv * 0.5 + 0.025, w + 0.01, su + 0.10, 0.05, 0.13, fl)
		)
		table.insert(
			fp,
			Dress.box(f, "F", u, v - sv * 0.5 - 0.025, w + 0.01, su + 0.10, 0.05, 0.13, fl)
		)
		table.insert(
			fp,
			Dress.box(f, "F", u - su * 0.5 - 0.025, v, w + 0.01, 0.05, sv + 0.10, 0.13, fl)
		)
		table.insert(
			fp,
			Dress.box(f, "F", u + su * 0.5 + 0.025, v, w + 0.01, 0.05, sv + 0.10, 0.13, fl)
		)
		local fU = Dress.weld(fp, "SignFrame", fl)
		fU.CanCollide = false
		fU.Parent = f.parent
	end
	if o.lamps and o.lamps > 0 then
		local lp: { BasePart } = {}
		local n = o.lamps
		for i = 1, n do
			local lu = u - su * 0.42 + (su * 0.84) * (i - 0.5) / n
			table.insert(
				lp,
				Dress.box(
					f,
					"L",
					lu,
					v + sv * 0.5 + 0.14,
					w + 0.22,
					0.04,
					0.04,
					0.48,
					LOOK_CHARCOAL
				)
			)
			table.insert(
				lp,
				Dress.box(
					f,
					"L",
					lu,
					v + sv * 0.5 + 0.10,
					w + 0.46,
					0.16,
					0.07,
					0.12,
					LOOK_CHARCOAL
				)
			)
		end
		local lU = Dress.weld(lp, "SignLamps", LOOK_CHARCOAL)
		lU.CanCollide = false
		lU.Parent = f.parent
	end
	return signPart
end

-- 4) 리브·줄무늬 포함 빗면 어닝
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	baseCol: Color3,
	stripeCol: Color3?,
	stripeCount: number?
)
	Dress.awning(f, u, v, su, out, drop, baseCol)
	local n = stripeCount or math.max(4, math.floor(su / 0.52))
	local col = stripeCol or Color3.new(baseCol.R * 0.78, baseCol.G * 0.78, baseCol.B * 0.78)
	local sl: Dress.Look = { color = col, material = Enum.Material.Fabric }
	local slopeLen = math.sqrt(out * out + drop * drop)
	local pitch = math.atan2(drop, out)
	local sw = if stripeCol then (su / (n * 2)) else 0.045
	local pieces: { BasePart } = {}
	for i = 0, n - 1 do
		local suPos = u - su * 0.5 + (i + 0.5) * (su / n)
		local rib =
			Dress.box(f, "AwS", suPos, v - drop * 0.5 + 0.025, out * 0.5, sw, 0.02, slopeLen, sl)
		rib.CFrame = f.cf
			* CFrame.new(V(suPos, v - drop * 0.5 + 0.025, out * 0.5) * SPM)
			* CFrame.Angles(pitch, 0, 0)
		table.insert(pieces, rib)
		table.insert(
			pieces,
			Dress.box(f, "AwV", suPos, v - drop - 0.13, out + 0.02, sw, 0.28, 0.016, sl)
		)
	end
	local uMesh = Dress.weld(pieces, "AwningRibs", sl)
	uMesh.CanCollide = false
	uMesh.Parent = f.parent
end

-- 5) 용접 철제 발코니 난간 (직선 또는 돌출 박스형)
local function julietRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3?,
	wOff: number?,
	railName: string?,
	depthOut: number?
)
	local iron: Dress.Look = { color = color or CHARCOAL, material = METAL }
	local wz = wOff or 0.16
	local dep = depthOut or 0.0
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, pw: number, su: number, sv: number, sw: number)
		table.insert(pieces, Dress.box(f, "R", pu, pv, pw, su, sv, sw, iron))
	end
	add(u, v0 + 0.03, wz + dep, width, 0.04, 0.04)
	add(u, v0 + h - 0.03, wz + dep, width, 0.048, 0.048)
	local posts = math.max(4, math.floor(width / 0.24))
	for i = 0, posts do
		add(u - width / 2 + width * i / posts, v0 + h / 2, wz + dep, 0.024, h, 0.024)
	end
	if dep > 0.05 then
		for _, s in { -1, 1 } do
			local sx = u + s * width * 0.5
			add(sx, v0 + 0.03, wz + dep * 0.5, 0.04, 0.04, dep)
			add(sx, v0 + h - 0.03, wz + dep * 0.5, 0.048, 0.048, dep)
			add(sx, v0 + h * 0.5, wz + dep * 0.5, 0.024, h, 0.024)
		end
	end
	local rail = Dress.weld(pieces, railName or "JulietRail", iron)
	rail.CanCollide = false
	rail.Parent = f.parent
end

-- 6) 상세 출입문(비통과 계단실/주택 현관용; 문틀·손잡이·푸시플레이트·발판·매트·도어클로저·인터폰)
local function doorDetail(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3?,
		leaf: Color3?,
		glazed: boolean?,
		double: boolean?,
		step: boolean?,
		mat: Color3?,
		intercom: boolean?,
		mailbox: boolean?,
		canopy: boolean?,
	}?
)
	local o = opts or {}
	local fl: Dress.Look = { color = o.frame or CHARCOAL, material = METAL }
	local ll: Dress.Look = {
		color = o.leaf or rgb(42, 46, 52),
		material = METAL,
		reflect = if o.glazed then 0.22 else 0.06,
	}
	Dress.box(f, "DoorFrame", u, v0 + sv * 0.5, w, su + 0.14, sv + 0.08, 0.10, fl)
	Dress.box(f, "DoorLeaf", u, v0 + sv * 0.5, w + 0.02, su - 0.06, sv - 0.04, 0.05, ll)
	if o.glazed then
		Dress.box(f, "DoorGlass", u, v0 + sv * 0.54, w + 0.045, su - 0.28, sv - 0.42, 0.02, {
			color = DARK_GLASS,
			reflect = 0.28,
		})
	end
	if o.double then
		Dress.box(f, "DoorMeet", u, v0 + sv * 0.5, w + 0.055, 0.045, sv - 0.06, 0.04, fl)
		for _, s in { -0.10, 0.10 } do
			Dress.box(f, "DoorHandle", u + s, v0 + 1.05, w + 0.09, 0.032, 0.46, 0.05, LOOK_SILVER)
		end
	else
		Dress.box(
			f,
			"DoorHandle",
			u + su * 0.34,
			v0 + 1.02,
			w + 0.09,
			0.032,
			0.38,
			0.05,
			LOOK_SILVER
		)
		Dress.box(
			f,
			"PushPlate",
			u + su * 0.34,
			v0 + 1.02,
			w + 0.055,
			0.12,
			0.34,
			0.014,
			LOOK_SILVER
		)
	end
	Dress.box(f, "DoorCloser", u, v0 + sv - 0.10, w + 0.065, 0.26, 0.06, 0.05, LOOK_SILVER)
	if o.step then
		Dress.box(
			f,
			"DoorStep",
			u,
			v0 + 0.07,
			w + 0.22,
			su + 0.28,
			0.14,
			0.42,
			LOOK_CONCRETE_SILL,
			true
		)
	end
	if o.mat then
		Dress.box(f, "DoorMat", u, v0 + 0.02, w + 0.34, math.min(su, 1.25), 0.025, 0.48, {
			color = o.mat,
			material = Enum.Material.Fabric,
		})
	end
	if o.intercom then
		Dress.box(
			f,
			"Intercom",
			u + su * 0.5 + 0.18,
			v0 + 1.38,
			w + 0.05,
			0.14,
			0.22,
			0.04,
			LOOK_CHARCOAL
		)
	end
	if o.mailbox then
		Dress.box(
			f,
			"Mailbox",
			u - su * 0.5 - 0.22,
			v0 + 1.36,
			w + 0.08,
			0.26,
			0.34,
			0.12,
			LOOK_SILVER
		)
	end
	if o.canopy then
		Dress.box(f, "DoorCanopy", u, v0 + sv + 0.10, w + 0.36, su + 0.42, 0.08, 0.72, fl)
	end
end

-- 7) 통과 상가 출입문 주변 트림(문 개구부 [door-0.95..door+0.95] 완전 개방 유지!)
local function walkableShopDoorTrim(
	f: Dress.Face,
	door: number,
	frameCol: Color3,
	matCol: Color3,
	wOff: number?
)
	local wz = wOff or 0.14
	local fl: Dress.Look = { color = frameCol, material = METAL }
	Dress.box(f, "ShopDoorJambL", door - 0.96, 1.26, wz, 0.07, 2.50, 0.09, fl)
	Dress.box(f, "ShopDoorJambR", door + 0.96, 1.26, wz, 0.07, 2.50, 0.09, fl)
	Dress.box(f, "ShopDoorHead", door, 2.51, wz, 1.98, 0.08, 0.10, fl)
	Dress.box(f, "ShopDoorMat", door, 0.018, wz + 0.24, 1.22, 0.022, 0.48, {
		color = matCol,
		material = Enum.Material.Fabric,
	})
end

-- 8) 한국형 에어컨 실외기(팬 그릴 + 벽 브래킷/벽돌 받침 + 배관 호스)
local function acUnit(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	opts: { bracket: boolean?, brickFeet: boolean?, hoseDir: number? }?
)
	local o = opts or {}
	local bodyH = 0.62
	local bodyY = v0 + (if o.brickFeet then 0.12 else 0) + bodyH * 0.5
	Dress.box(f, "ACBody", u, bodyY, w + 0.18, 0.80, bodyH, 0.34, LOOK_AC_WHITE, true)
	local fan = Dress.box(f, "ACFan", u - 0.14, bodyY, w + 0.355, 0.03, 0.44, 0.44, LOOK_CHARCOAL)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(f, "ACBadge", u + 0.24, bodyY + 0.14, w + 0.355, 0.16, 0.08, 0.015, {
		color = rgb(164, 170, 176),
	})
	if o.bracket then
		for _, s in { -0.28, 0.28 } do
			Dress.box(f, "ACBracket", u + s, v0 - 0.03, w + 0.18, 0.05, 0.05, 0.38, LOOK_CHARCOAL)
			Dress.box(f, "ACBracketV", u + s, v0 - 0.18, w + 0.03, 0.05, 0.32, 0.05, LOOK_CHARCOAL)
		end
	elseif o.brickFeet then
		local brk: Dress.Look = { color = rgb(146, 78, 58), family = "brick_red" }
		for _, s in { -0.26, 0.26 } do
			Dress.box(f, "ACBrickFoot", u + s, v0 + 0.06, w + 0.18, 0.18, 0.12, 0.32, brk, true)
		end
	end
	local hd = o.hoseDir or 1
	Dress.box(f, "ACHoseV", u + hd * 0.44, bodyY + 0.18, w + 0.08, 0.05, 0.62, 0.05, LOOK_PVC)
	Dress.box(f, "ACHoseH", u + hd * 0.38, bodyY - 0.12, w + 0.12, 0.16, 0.05, 0.05, LOOK_PVC)
end

-- 9) 우·오수관 + 가스배관/계량기 + 통신함 + 원형 벤트캡 + CCTV
local function mepStack(
	f: Dress.Face,
	uPipe: number,
	v0: number,
	v1: number,
	opts: {
		w: number?,
		pipeCol: Color3?,
		gasU: number?,
		cableU: number?,
		cctvU: number?,
		cctvV: number?,
		ventU: number?,
		ventV: number?,
	}?
)
	local o = opts or {}
	local wz = (o.w or 0) + 0.06
	local pl: Dress.Look = { color = o.pipeCol or rgb(118, 122, 126), material = METAL }
	local h = v1 - v0
	local pipe = Dress.box(f, "Downpipe", uPipe, v0 + h * 0.5, wz, h, 0.09, 0.09, pl)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "PipeHopper", uPipe, v1 - 0.16, wz + 0.02, 0.20, 0.22, 0.16, pl)
	for y = v0 + 1.4, v1 - 1.0, 2.4 do
		Dress.box(f, "PipeClamp", uPipe, y, wz - 0.01, 0.14, 0.05, 0.08, LOOK_CHARCOAL)
	end
	if o.gasU then
		local gPipe = Dress.box(
			f,
			"GasRiser",
			o.gasU,
			v0 + h * 0.42,
			wz,
			h * 0.84,
			0.055,
			0.055,
			LOOK_GAS_YELLOW
		)
		gPipe.Shape = Enum.PartType.Cylinder
		gPipe.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		Dress.box(f, "GasMeter", o.gasU + 0.16, v0 + 1.55, wz + 0.04, 0.22, 0.26, 0.14, LOOK_SILVER)
	end
	if o.cableU then
		Dress.box(f, "CableBox", o.cableU, v0 + 1.75, wz + 0.03, 0.34, 0.44, 0.12, LOOK_WHITE_METAL)
	end
	if o.cctvU then
		local cv = o.cctvV or 3.15
		Dress.box(f, "CCTVArm", o.cctvU, cv, wz + 0.10, 0.05, 0.05, 0.22, LOOK_WHITE_METAL)
		Dress.box(f, "CCTVCam", o.cctvU, cv - 0.04, wz + 0.20, 0.09, 0.09, 0.20, LOOK_WHITE_METAL)
	end
	if o.ventU then
		local vv = o.ventV or 2.85
		local vent = Dress.box(f, "VentCap", o.ventU, vv, wz + 0.02, 0.08, 0.18, 0.18, LOOK_SILVER)
		vent.Shape = Enum.PartType.Cylinder
		vent.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
end

-- 10) 옥상 설비(계단탑 + 스테인리스 물탱크 + 환기구; 파라펫 뒤로 후퇴 배치)
local function roofGear(
	b: Dress.Building,
	topY: number,
	opts: {
		wallLook: Dress.Look,
		stairU: number?,
		tankU: number?,
		tankD: number?,
	}
)
	local F = b.front
	if opts.stairU then
		local su = opts.stairU
		local sw, sd, sh = 2.6, 3.2, 2.35
		local d0 = math.max(2.6, b.D - 4.2)
		Dress.mass(
			F,
			"RoofStairHead",
			su - sw * 0.5,
			su + sw * 0.5,
			topY,
			topY + sh,
			d0,
			d0 + sd,
			opts.wallLook
		)
		Dress.box(
			F,
			"RoofStairCap",
			su,
			topY + sh + 0.08,
			-(d0 + sd * 0.5),
			sw + 0.22,
			0.16,
			sd + 0.22,
			LOOK_CHARCOAL
		)
		Dress.box(F, "RoofStairDoor", su, topY + 1.05, -d0 + 0.04, 0.92, 2.02, 0.05, LOOK_CHARCOAL)
	end
	local tu = opts.tankU or (if opts.stairU and opts.stairU > 0 then -b.W * 0.24 else b.W * 0.24)
	local td = opts.tankD or (b.D * 0.62)
	Dress.box(F, "WaterTankBase", tu, topY + 0.28, -td, 1.35, 0.52, 1.35, LOOK_CHARCOAL)
	local tank = Dress.box(F, "WaterTank", tu, topY + 1.32, -td, 1.56, 1.32, 1.32, LOOK_SILVER)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local stack = Dress.box(
		F,
		"RoofVentPipe",
		tu + 1.35,
		topY + 0.58,
		-td + 0.8,
		1.12,
		0.14,
		0.14,
		LOOK_SILVER
	)
	stack.Shape = Enum.PartType.Cylinder
	stack.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
end

-- 11) 실사 화분(MeshTemplates.placeShrub 사용, 구형 관목 0건)
local function pottedPlant(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	potCol: Color3,
	kind: MeshTemplates.ShrubKind,
	leafCol: Color3,
	scale: number?
)
	local sc = scale or 1.0
	local potH = 0.34 * sc
	local potW = 0.36 * sc
	local pot = Dress.box(f, "PlantPot", u, v0 + potH * 0.5, w, potH, potW, potW, {
		color = potCol,
		material = Enum.Material.Plastic,
	})
	pot.Shape = Enum.PartType.Cylinder
	pot.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local wp = (f.cf * (V(u, v0 + potH - 0.02, w) * SPM)) / SPM
	MeshTemplates.placeShrub(f.parent, {
		positionM = wp,
		sizeM = V(0.42 * sc, 0.44 * sc, 0.42 * sc),
		yawRad = u * 1.3,
		kind = kind,
		color = leafCol,
		role = "LandmarkShrub",
		name = "PotFoliage",
		canCollide = false,
		castShadow = false,
	})
end

-- 12) 비-화강석 외벽 전용 용접 줄눈(dryvit/metal_panel/concrete/tile 전용! granite_panel 절대 금지!)
local function weldedSeams(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	wOff: number,
	stepU: number?,
	stepV: number?,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local w = u1 - u0
	local h = v1 - v0
	local uMid, vMid = (u0 + u1) * 0.5, (v0 + v1) * 0.5
	if stepU and stepU > 0 then
		local n = math.floor(w / stepU)
		for i = 1, n - 1 do
			table.insert(
				pieces,
				Dress.box(f, "J", u0 + i * stepU, vMid, wOff, 0.024, h, 0.022, look)
			)
		end
	end
	if stepV and stepV > 0 then
		local n = math.floor(h / stepV)
		for i = 1, n - 1 do
			table.insert(
				pieces,
				Dress.box(f, "J", uMid, v0 + i * stepV, wOff, w, 0.024, 0.022, look)
			)
		end
	end
	if #pieces >= 2 then
		local uMesh = Dress.weld(pieces, name, look)
		uMesh.CanCollide = false
		uMesh.CastShadow = false
		uMesh.Parent = f.parent
	elseif #pieces == 1 then
		pieces[1].Name = name
		pieces[1].CanCollide = false
	end
end

-- 13) 롤러 셔터 어셈블리(상단 셔터박스 + 양측 레일 + 용접 가로 주름 슬랫 + 선택 컬러 안전띠)
local function shutterAssembly(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	su: number,
	sv: number,
	opts: { color: Color3?, stripes: { { frac: number, col: Color3 } }? }?
)
	local o = opts or {}
	local baseL: Dress.Look = { color = o.color or rgb(186, 186, 182), material = METAL }
	Dress.box(f, "ShutterHood", u, v0 + sv + 0.12, w + 0.05, su + 0.14, 0.24, 0.18, LOOK_CHARCOAL)
	Dress.box(f, "ShutterBack", u, v0 + sv * 0.5, w, su, sv, 0.04, baseL)
	local tracks: { BasePart } = {}
	table.insert(
		tracks,
		Dress.box(
			f,
			"T",
			u - su * 0.5 - 0.03,
			v0 + sv * 0.5,
			w + 0.03,
			0.06,
			sv,
			0.08,
			LOOK_CHARCOAL
		)
	)
	table.insert(
		tracks,
		Dress.box(
			f,
			"T",
			u + su * 0.5 + 0.03,
			v0 + sv * 0.5,
			w + 0.03,
			0.06,
			sv,
			0.08,
			LOOK_CHARCOAL
		)
	)
	table.insert(tracks, Dress.box(f, "T", u, v0 + 0.04, w + 0.04, su, 0.07, 0.07, LOOK_CHARCOAL))
	local tU = Dress.weld(tracks, "ShutterTracks", LOOK_CHARCOAL)
	tU.CanCollide = false
	tU.Parent = f.parent
	local slats: { BasePart } = {}
	local slatL: Dress.Look = { color = rgb(146, 146, 142), material = METAL }
	for y = v0 + 0.16, v0 + sv - 0.08, 0.14 do
		table.insert(slats, Dress.box(f, "S", u, y, w + 0.032, su - 0.04, 0.025, 0.024, slatL))
	end
	if #slats >= 2 then
		local sU = Dress.weld(slats, "ShutterSlats", slatL)
		sU.CanCollide = false
		sU.CastShadow = false
		sU.Parent = f.parent
	end
	if o.stripes then
		for idx, st in o.stripes do
			Dress.box(
				f,
				"ShutterStripe_" .. tostring(idx),
				u,
				v0 + sv * st.frac,
				w + 0.042,
				su - 0.04,
				0.09,
				0.016,
				{ color = st.col, material = METAL }
			)
		end
	end
end

-- =============================================================================
-- 1) 강남1길 37 (향나무집): 강남2길 모서리 2층 베이지-토프 드라이비트 + 우측(남) 상단만 차콜 금속 옥탑!
-- 실사 대조(PAIRS/37 + GXJBwn:82 + O-5_4D:82 + 7xHh5A:172):
--   - 우측 1~2층은 검정이 아닌 본체와 동일한 베이지 드라이비트 + 1층 어두운 진입 캐노피 + 3층(6.6~9.1m)만 리브 차콜 금속탑!
--   - 1층 좌·우 분리된 2개의 버건디 빗면 어닝 + 벽돌 기단 + 좌측 코너 흰 입간판('향나무집') + 2층 소형 에어컨창 추가!
-- =============================================================================
Gangnam1North["강남1길 37"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP, TOWER_H = b.W / 2, 6.6, 9.0
	local stucco: Dress.Look = { color = rgb(158, 152, 134), family = "dryvit" }
	local stuccoSeam: Dress.Look = { color = rgb(128, 122, 106), family = "dryvit" }
	local towerMetal: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local towerRib: Dress.Look = { color = rgb(34, 38, 44), material = METAL }
	local brickBase: Dress.Look = { color = rgb(124, 92, 78), family = "brick_beige" }
	local burgundy = rgb(164, 30, 34)
	local split = h - 2.65

	-- 본체 전체 1~2층 따뜻한 올리브-베이지 드라이비트 + 우측 상단(6.6~9.0m)만 차콜 세로골 금속탑!
	Dress.mass(F, "BodyMain", -h, h, 0, TOP, 0, b.D, stucco)
	Dress.mass(F, "StairPenthouse", split, h, TOP, TOWER_H, -0.14, b.D, towerMetal)
	weldedSeams(F, "DryvitSeamsF", -h + 0.1, h - 0.1, 3.6, TOP - 0.1, 0.015, 3.2, 3.0, stuccoSeam)
	weldedSeams(
		F,
		"TowerRibsF",
		split + 0.08,
		h - 0.08,
		TOP + 0.05,
		TOWER_H - 0.08,
		0.16,
		0.42,
		nil,
		towerRib
	)
	weldedSeams(
		R,
		"TowerRibsR",
		-R.width * 0.5 + 0.1,
		R.width * 0.5 - 0.1,
		TOP + 0.05,
		TOWER_H - 0.08,
		0.02,
		0.52,
		nil,
		towerRib
	)

	-- 1층 적갈색 벽돌 기단 + 기둥(서면·북면)
	Dress.box(F, "BaseBrickFL", (-h + -2.8) * 0.5, 0.48, 0.05, -2.8 + h, 0.96, 0.10, brickBase)
	Dress.box(F, "CornerPierL", -h + 0.28, 1.65, 0.07, 0.56, 3.3, 0.14, brickBase)
	Dress.box(F, "CornerPierM", -2.56, 1.65, 0.07, 0.52, 3.3, 0.14, brickBase)
	Dress.box(F, "CornerPierR", split - 0.20, 1.65, 0.07, 0.44, 3.3, 0.14, brickBase)
	Dress.box(L, "BaseBrickL", 0, 0.52, 0.05, L.width, 1.04, 0.10, brickBase)

	-- 1층 향나무집 전면: 좌측 창 + 우측 출입구 쇼윈도 + 분리된 2개의 빗면 버건디 리브 어닝 + 프레임 흰 간판
	glazing(F, -h + 0.58, -2.84, 0.96, 2.48, 2, INK, DARK_GLASS, true, 0.10, 2.05)
	Dress.box(
		F,
		"InnerBlindL",
		(-h + 0.58 - 2.84) * 0.5,
		1.38,
		0.125,
		2.5,
		0.65,
		0.015,
		{ color = rgb(212, 206, 194) }
	)
	glazing(F, -2.28, split - 0.44, 0.10, 2.48, 3, INK, DARK_GLASS, true, 0.10, 2.05)
	Dress.box(F, "ShopDoorHandle37", -0.65, 1.06, 0.16, 0.032, 0.44, 0.045, LOOK_SILVER)
	Dress.box(F, "ShopStep37", -0.65, 0.04, 0.24, 1.72, 0.14, 0.44, LOOK_CONCRETE_SILL, true)
	Dress.box(
		F,
		"BaseBrickStep37",
		(-h + -2.6) * 0.5,
		0.06,
		0.16,
		-2.6 + h,
		0.16,
		0.22,
		brickBase,
		true
	)
	Dress.box(
		F,
		"ShopMat37",
		-0.65,
		0.12,
		0.24,
		1.05,
		0.02,
		0.34,
		{ color = rgb(54, 54, 58), material = Enum.Material.Fabric }
	)
	-- 2개 분리 붉은 빗면 어닝(실물 GXJBwn:82 대조, 깊이 0.72m)
	ribbedAwning(F, (-h + 0.55 - 2.8) * 0.5, 2.74, 2.88, 0.72, 0.26, burgundy, rgb(126, 20, 26), 6)
	ribbedAwning(
		F,
		(-2.28 + split - 0.40) * 0.5,
		2.74,
		5.48,
		0.72,
		0.26,
		burgundy,
		rgb(126, 20, 26),
		11
	)
	local signMid37 = (-2.28 + split - 0.40) * 0.5
	fitSignCanvas(
		framedSign(F, signMid37, 3.30, 0.20, 5.35, 1.06, WHITE, {
			{ text = "향나무집", color = INK, y = 0.56, sy = 0.58, thick = 0.03 },
			{
				text = "들깨수제비 · 칼국수 · 국밥 전문점",
				color = rgb(72, 68, 64),
				y = 0.88,
				sy = 0.18,
			},
		}, { frameCol = CHARCOAL, lamps = 3 }),
		128
	)
	-- 간판 상단 기하학 한옥 기와지붕 장식(PAIRS2/37 실측, 로고/문자 0건)
	local ornP37: { BasePart } = {}
	table.insert(ornP37, Dress.box(F, "O", signMid37, 3.69, 0.265, 1.02, 0.04, 0.02, LOOK_CHARCOAL))
	table.insert(
		ornP37,
		Dress.box(F, "O", signMid37, 3.60, 0.265, 1.38, 0.045, 0.02, LOOK_CHARCOAL)
	)
	for _, ou in { -0.42, -0.14, 0.14, 0.42 } do
		table.insert(
			ornP37,
			Dress.box(F, "O", signMid37 + ou, 3.645, 0.265, 0.04, 0.09, 0.02, LOOK_CHARCOAL)
		)
	end
	local ornU37 = Dress.weld(ornP37, "HanokRoofOrn37", LOOK_CHARCOAL)
	ornU37.CanCollide = false
	ornU37.Parent = F.parent

	-- 우측 계단실 베이(1~2층 베이지 벽 + 1층 어두운 돌출 차양 아래 현관 + 2층 가로창 2개)
	local twU = (split + h) * 0.5
	Dress.box(F, "EntryCanopy37", twU, 2.72, 0.24, h - split, 0.28, 0.56, LOOK_CHARCOAL)
	doorDetail(
		F,
		twU,
		0.0,
		0.04,
		1.68,
		2.46,
		{ frame = INK, leaf = rgb(34, 38, 42), glazed = true, step = true, intercom = true }
	)
	richWindow(F, twU, 4.18, 1.48, 1.05, { frame = INK, glass = DARK_GLASS, cols = 2 })
	richWindow(F, twU, 5.88, 1.48, 0.88, { frame = INK, glass = DARK_GLASS, cols = 2 })

	-- 2층 서면: 좌측 프랑스 발코니 창문+돌출 슬래브+철제 난간 + 중앙 소형 에어컨 배관창(실물 핵심!) + 우측 2연 슬라이딩 창
	richWindow(
		F,
		-4.18,
		5.16,
		1.98,
		1.92,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	Dress.box(F, "BalconySlab37", -4.18, 4.18, 0.16, 2.34, 0.10, 0.30, LOOK_CONCRETE_SILL)
	julietRail(F, -4.18, 4.24, 2.28, 0.98, INK, 0.14, "JulietRail37", 0.24)
	richWindow(F, -2.02, 5.38, 0.62, 0.78, { frame = CHARCOAL, glass = DARK_GLASS, cols = 1 })
	Dress.box(F, "SmallWinPipe37", -2.02, 5.10, 0.11, 0.18, 0.18, 0.08, LOOK_WHITE_METAL)
	richWindow(
		F,
		0.35,
		5.26,
		2.25,
		1.24,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)

	-- 북측면(강남2길, L — 7xHh5A:172 실측): 코너 붉은 어닝 감싸기 + 입간판 + 작은 흰 돌출간판 + 1층 넓은 창 + 흰 향나무집 간판 + 2층 창/난간 + AC
	glazing(L, -0.4, L.width * 0.5 - 0.55, 1.04, 2.48, 3, INK, DARK_GLASS, true, 0.10, 2.05)
	ribbedAwning(L, 2.0, 2.74, 4.55, 0.68, 0.25, burgundy, rgb(126, 20, 26), 9)
	fitSignCanvas(
		Dress.blade(L, L.width * 0.5 - 0.12, 2.86, 0.44, 0.44, WHITE, {
			{ text = "향나무집", color = INK, sy = 0.58 },
		}),
		96
	)
	fitSignCanvas(
		framedSign(L, L.width * 0.5 - 1.45, 3.24, 0.18, 2.1, 0.68, WHITE, {
			{ text = "향나무집", color = INK, sy = 0.64, thick = 0.025 },
		}, { frameCol = CHARCOAL }),
		108
	)
	-- 북서 코너 흰 입간판('향나무집', 보도 내측 L면 w=0.42 배치)
	Dress.box(
		L,
		"CornerStandBase37",
		L.width * 0.5 - 0.52,
		0.46,
		0.44,
		0.68,
		0.88,
		0.10,
		LOOK_CHARCOAL,
		true
	)
	fitSignCanvas(
		Dress.sign(L, L.width * 0.5 - 0.52, 0.46, 0.50, 0.62, 0.80, WHITE, {
			{ text = "향나무집", color = INK, sy = 0.58 },
		}, { lit = false }),
		108
	)
	richWindow(
		L,
		2.1,
		5.18,
		1.75,
		1.55,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2, stain = false }
	)
	julietRail(L, 2.1, 4.40, 1.98, 0.86, INK, 0.14, "JulietRailL37", 0.18)
	richWindow(
		L,
		-1.5,
		5.38,
		1.10,
		0.68,
		{ frame = CHARCOAL, glass = DARK_GLASS, cols = 1, stain = false }
	)
	acUnit(L, -2.8, 3.85, 0.04, { bracket = true, hoseDir = -1 })
	mepStack(
		L,
		-L.width * 0.5 + 0.35,
		0.0,
		TOP,
		{ gasU = -L.width * 0.5 + 0.85, ventU = -0.2, ventV = 5.45 }
	)

	-- 남측면(R — O-5_4D:82 실측): 1층 작은 보조창 + 2층 창 + 지붕 흑철 난간 + 배관
	richWindow(
		R,
		-1.2,
		5.20,
		1.65,
		1.15,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2, stain = false }
	)
	richWindow(
		R,
		2.2,
		2.10,
		1.10,
		0.80,
		{ frame = CHARCOAL, glass = DARK_GLASS, cols = 1, stain = false }
	)
	julietRail(R, 0, TOP + 0.08, R.width - 0.8, 0.82, INK, 0.08, "SouthRoofRail37")
	mepStack(
		R,
		-R.width * 0.5 + 0.35,
		0.0,
		TOP,
		{ cableU = 0.8, cctvU = -R.width * 0.5 + 0.9, cctvV = 2.9 }
	)

	-- 단차 지붕 코핑 + 옥상 설비 + 주소판 37 + CCTV
	Dress.box(
		F,
		"MainCoping37",
		(-h + split) * 0.5,
		TOP + 0.11,
		-b.D * 0.5,
		split + h + 0.18,
		0.22,
		b.D + 0.18,
		LOOK_CHARCOAL
	)
	Dress.box(
		F,
		"TowerCoping37",
		twU,
		TOWER_H + 0.11,
		-b.D * 0.5 + 0.07,
		h - split + 0.20,
		0.22,
		b.D + 0.32,
		LOOK_CHARCOAL
	)
	roofGear(b, TOP, { wallLook = stucco, tankU = -2.8, tankD = b.D * 0.65 })
	mepStack(F, -h + 0.14, 0.0, TOP, { cctvU = split - 0.55, cctvV = 2.95 })
	Dress.plate(F, split - 0.18, "37")
end

-- =============================================================================
-- 2) 강남1길 39 (등대 회초밥): 강남3길 모서리 짙은 회색 화강석 3층 + 남서 45° 모깎기 + 좌측 3층 어두운 커튼월 계단실.
-- 실사 대조(PAIRS/39 + tuQsgz:82 + L-IGZ5:82 + VfN3M9:352):
--   - 벽색 실물 톤(rgb 114,118,124 granite_panel, 수동 줄눈 0건!)으로 하향 교정.
--   - 좌측 계단실: 밝은 청색 판 -> 3×7 어두운 브론즈 멀리언 격자 + 짙은 반사유리 + 리세스 흑철 현관 + 상단 '39' 번호판.
--   - 2층 짙은 차콜 프레임 창 + 3층 흰 내부 새시/짙은 외틀 창 구분 + 남면 2층 벽걸이 AC + 지상 AC 3기 + 조약돌 기단!
-- =============================================================================
Gangnam1North["강남1길 39"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, rh, TOP = b.W / 2, R.width / 2, 10.4
	-- AUDIT.md L102 & PAIRS2/39 실측: 짙은 회색 타일(rgb 96,96,98) + 바다 필름 전창 + 파란 감싸기 간판·기하학 해양 도형 + 흰 AC
	local stone: Dress.Look = { color = rgb(96, 96, 98), family = "tile_large" }
	local trimBand: Dress.Look = { color = rgb(78, 80, 82), family = "tile_large" }
	local cobble: Dress.Look = { color = rgb(104, 96, 86), family = "slate_stone" }
	local signTop = rgb(206, 210, 216)
	local signStripe = rgb(24, 96, 178)
	local deepSea = rgb(24, 68, 138)
	local skySea = rgb(88, 146, 206)
	local cut = 2.2

	-- 남서 모깎기 본체 + 층간 몰딩 띠 + 1층 하단 자연석 조약돌 기단(tuQsgz·VfN3M9 실측)
	local sw = Dress.cutMass(R, "BodyMain", -rh, rh, 0, TOP, b.W, cut, stone)
	for _, bv in { 3.56, 6.96 } do
		Dress.box(F, "BandF", -cut * 0.5, bv, 0.04, b.W - cut, 0.14, 0.08, trimBand)
		Dress.box(R, "BandR", cut * 0.5, bv, 0.04, R.width - cut, 0.14, 0.08, trimBand)
		Dress.box(sw, "BandSW", 0, bv, 0.04, sw.width, 0.14, 0.08, trimBand)
	end
	Dress.box(
		F,
		"CobblePlinthF",
		(-h + 2.7 + h - cut) * 0.5,
		0.20,
		0.09,
		b.W - cut - 2.6,
		0.40,
		0.18,
		cobble
	)
	Dress.box(R, "CobblePlinthR", 1.5, 0.20, 0.14, 4.6, 0.40, 0.28, cobble)

	-- 좌측(북, -u) 3층 어두운 브론즈 커튼월 계단실(3열 × 7단 용접 멀리언) + 1층 리세스 현관 + '39'
	local stU = -h + 1.32
	Dress.box(F, "StairFrameRecess", stU, 6.82, 0.04, 2.48, 6.85, 0.08, LOOK_CHARCOAL)
	Dress.box(
		F,
		"StairBayGlass",
		stU,
		6.82,
		0.07,
		2.28,
		6.68,
		0.04,
		{ color = rgb(36, 52, 58), reflect = 0.30 }
	)
	local stP: { BasePart } = {}
	for i = 0, 3 do
		table.insert(
			stP,
			Dress.box(
				F,
				"M",
				stU - 1.14 + 2.28 * i / 3,
				6.82,
				0.10,
				0.055,
				6.68,
				0.06,
				LOOK_CHARCOAL
			)
		)
	end
	for r = 0, 7 do
		table.insert(
			stP,
			Dress.box(F, "M", stU, 3.48 + 6.68 * r / 7, 0.10, 2.28, 0.06, 0.06, LOOK_CHARCOAL)
		)
	end
	local stU_mesh = Dress.weld(stP, "StairCurtainGrid", LOOK_CHARCOAL)
	stU_mesh.CanCollide = false
	stU_mesh.Parent = F.parent
	doorDetail(F, stU, 0.0, 0.04, 2.02, 2.48, {
		frame = INK,
		leaf = rgb(30, 34, 38),
		glazed = true,
		double = true,
		step = true,
		intercom = true,
	})
	Dress.sign(F, stU - 0.65, 2.86, 0.12, 0.42, 0.22, rgb(28, 58, 104), {
		{ text = "39", color = WHITE, sy = 0.80 },
	}, { lit = false })

	-- 1층 등대 회초밥 전면(서·남서·남 전창 파란 바다 시트 + 좌창 등대 실루엣 + 감싸기 파란 띠 간판·기하학 물고기/파도 장식, 전화번호·로고 0건)
	local fGlassMid = (-h + 2.72 + h - cut - 0.18) * 0.5
	local fGlassW = b.W - cut - 2.94
	glazing(
		F,
		-h + 2.72,
		h - cut - 0.18,
		0.40,
		2.52,
		3,
		CHARCOAL,
		rgb(32, 56, 86),
		true,
		0.10,
		2.06
	)
	Dress.box(F, "SeaSkyF", fGlassMid, 1.94, 0.142, fGlassW, 0.96, 0.018, { color = skySea })
	Dress.box(
		F,
		"SeaHorizonF",
		fGlassMid,
		1.44,
		0.145,
		fGlassW,
		0.08,
		0.018,
		{ color = rgb(186, 214, 238) }
	)
	Dress.box(F, "SeaSheetF", fGlassMid, 0.92, 0.142, fGlassW, 0.98, 0.018, { color = deepSea })
	-- 좌측 유리창 기하학 등대 실루엣(PAIRS2/39 실측, 무상표)
	local lhU = -h + 4.05
	Dress.box(
		F,
		"LighthouseBase39",
		lhU,
		1.18,
		0.155,
		0.62,
		0.96,
		0.016,
		{ color = rgb(182, 178, 174) }
	)
	Dress.box(
		F,
		"LighthouseTop39",
		lhU,
		1.80,
		0.155,
		0.42,
		0.34,
		0.016,
		{ color = rgb(214, 214, 210) }
	)
	Dress.box(
		F,
		"LighthouseCap39",
		lhU,
		2.04,
		0.155,
		0.48,
		0.16,
		0.016,
		{ color = rgb(118, 56, 52) }
	)
	glazing(
		sw,
		-sw.width * 0.5 + 0.18,
		sw.width * 0.5 - 0.18,
		0.10,
		2.52,
		2,
		CHARCOAL,
		rgb(32, 56, 86),
		true,
		0.10,
		2.06
	)
	Dress.box(sw, "SeaSkySW", 0, 1.88, 0.142, sw.width - 0.40, 1.12, 0.018, { color = skySea })
	Dress.box(sw, "SeaSheetSW", 0, 0.78, 0.142, sw.width - 0.40, 1.16, 0.018, { color = deepSea })
	Dress.box(sw, "EntryHandle39", 0.12, 1.04, 0.17, 0.032, 0.42, 0.045, LOOK_SILVER)
	Dress.box(
		sw,
		"EntryMat39",
		0,
		0.02,
		0.34,
		1.15,
		0.024,
		0.44,
		{ color = rgb(44, 48, 56), material = Enum.Material.Fabric }
	)

	-- 감싸기 간판 3면(파란 하단 띠 + 큰 글자 62~68% + 좌측 기하학 물고기·파도 도형, 전화번호·상표 0건)
	local fSignU = (-h + 2.72 + h - cut) * 0.5
	local fSignW = b.W - cut - 2.66
	fitSignCanvas(
		framedSign(F, fSignU, 3.06, 0.22, fSignW, 0.94, signTop, {
			{
				text = '<font color="#1A222E">등대</font> <font color="#C82828">회</font><font color="#1A222E">초밥</font>',
				color = INK,
				x = 0.58,
				y = 0.43,
				sy = 0.68,
				thick = 0.03,
			},
		}, { frameCol = CHARCOAL, lamps = 4 }),
		116
	)
	Dress.box(
		F,
		"SignBlueTrimF",
		fSignU,
		2.68,
		0.28,
		fSignW + 0.04,
		0.22,
		0.03,
		{ color = signStripe }
	)
	-- 좌측 기하학 해양 도형(파도 + 황금 물고기 형태, 무상표)
	local fishU = fSignU - fSignW * 0.37
	Dress.box(
		F,
		"CartoonWave39",
		fishU,
		2.86,
		0.285,
		1.38,
		0.22,
		0.02,
		{ color = rgb(36, 118, 198) }
	)
	local fBody = Dress.box(
		F,
		"CartoonFish39",
		fishU + 0.06,
		3.16,
		0.29,
		0.56,
		0.38,
		0.02,
		{ color = rgb(232, 186, 46) }
	)
	fBody.CFrame *= CFrame.Angles(0, 0, math.rad(16))
	local fTail = Dress.box(
		F,
		"CartoonFin39",
		fishU - 0.26,
		3.12,
		0.29,
		0.24,
		0.28,
		0.02,
		{ color = rgb(24, 48, 92) }
	)
	fTail.CFrame *= CFrame.Angles(0, 0, math.rad(45))

	fitSignCanvas(
		framedSign(sw, 0, 3.06, 0.22, sw.width - 0.08, 0.94, signTop, {
			{
				text = '<font color="#1A222E">등대</font> <font color="#C82828">회</font><font color="#1A222E">초밥</font>',
				color = INK,
				y = 0.42,
				sy = 0.62,
				thick = 0.025,
			},
		}, { frameCol = CHARCOAL }),
		112
	)
	Dress.box(
		sw,
		"SignBlueTrimSW",
		0,
		2.68,
		0.28,
		sw.width - 0.04,
		0.22,
		0.03,
		{ color = signStripe }
	)

	fitSignCanvas(
		framedSign(R, -rh + cut + 1.55, 3.06, 0.22, 3.08, 0.94, signTop, {
			{
				text = '<font color="#1A222E">등대</font> <font color="#C82828">회</font><font color="#1A222E">초밥</font>',
				color = INK,
				y = 0.42,
				sy = 0.64,
				thick = 0.025,
			},
		}, { frameCol = CHARCOAL, lamps = 2 }),
		112
	)
	Dress.box(
		R,
		"SignBlueTrimR",
		-rh + cut + 1.55,
		2.68,
		0.28,
		3.12,
		0.22,
		0.03,
		{ color = signStripe }
	)

	-- 남서 모서리 세로 돌출 간판('등대 회초밥', 전화번호 제외)
	fitSignCanvas(
		Dress.blade(R, -rh + cut + 0.12, 6.25, 0.52, 3.45, signTop, {
			{
				text = '<font color="#1A222E">등\n대</font>\n<font color="#C82828">회</font>\n<font color="#1A222E">초\n밥</font>',
				color = INK,
				sy = 0.80,
				thick = 0.02,
			},
		}),
		176
	)

	-- 서면(F) 흰 실외기 1기 + 흰색 루버 장비함 2기(PAIRS2/39 실측) + 남면(강남3길, R) 바다필름 창 + 지상 흰 실외기 2기 + 2층 흰 실외기 1기
	acUnit(F, h - cut - 1.05, 0.0, 0.06, { brickFeet = true, hoseDir = 1 })
	for _, bu in { -2.4, -1.25 } do
		Dress.box(F, "FrontPropBox39", bu, 0.34, 0.24, 0.92, 0.64, 0.34, LOOK_AC_WHITE, true)
		Dress.box(F, "FrontPropVent39", bu, 0.36, 0.415, 0.72, 0.36, 0.015, LOOK_CHARCOAL)
	end
	richWindow(
		R,
		1.65,
		1.55,
		3.35,
		1.48,
		{ frame = CHARCOAL, sash = WHITE, glass = deepSea, cols = 3, rows = 2 }
	)
	Dress.box(R, "SeaSkyR", 1.65, 1.92, 0.11, 3.24, 0.64, 0.015, { color = skySea })
	acUnit(R, 0.55, 0.0, 0.10, { brickFeet = true, hoseDir = -1 })
	acUnit(R, 2.15, 0.0, 0.10, { brickFeet = true, hoseDir = 1 })
	acUnit(R, 2.25, 4.15, 0.04, { bracket = true, hoseDir = 1 })

	-- 2층(짙은 차콜 프레임) & 3층(흰 내부 새시 + 짙은 외틀, 실물 tuQsgz:82 정밀 구분!)
	richWindow(
		F,
		-1.75,
		5.15,
		1.98,
		1.38,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		F,
		2.05,
		5.15,
		2.08,
		1.38,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		sw,
		0,
		5.15,
		sw.width - 0.52,
		1.38,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		R,
		-0.75,
		5.15,
		2.25,
		1.38,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		R,
		2.85,
		5.15,
		2.10,
		1.38,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = DARK_GLASS, cols = 2 }
	)

	richWindow(
		F,
		-1.75,
		8.48,
		1.92,
		1.35,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		F,
		2.05,
		8.48,
		1.98,
		1.35,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		sw,
		0,
		8.48,
		sw.width - 0.65,
		1.35,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 1 }
	)
	richWindow(
		R,
		-0.75,
		8.48,
		2.15,
		1.35,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		R,
		2.85,
		8.48,
		2.00,
		1.35,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	for _, lv in { 5.15, 8.48 } do
		richWindow(
			L,
			-1.6,
			lv,
			1.85,
			1.25,
			{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2, stain = false }
		)
		richWindow(
			L,
			1.8,
			lv,
			1.85,
			1.25,
			{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2, stain = false }
		)
	end

	-- 배관·가스·CCTV·옥상 모깎기 코핑·옥상 설비
	mepStack(
		R,
		rh - 0.35,
		0.0,
		TOP,
		{ gasU = rh - 0.85, cableU = rh - 1.35, cctvU = -rh + cut + 0.55, cctvV = 2.60 }
	)
	mepStack(L, -L.width * 0.5 + 0.35, 0.0, TOP, {})
	Dress.cutMass(R, "RoofParapet", -rh, rh, TOP, TOP + 0.38, b.W, cut, stone)
	Dress.cutMass(R, "RoofCap", -rh, rh, TOP + 0.38, TOP + 0.48, b.W, cut, LOOK_CHARCOAL)
	roofGear(b, TOP + 0.1, { wallLook = stone, stairU = -h + 1.8, tankU = 2.1, tankD = b.D * 0.62 })
end

-- =============================================================================
-- 3+4) 강남1길 45 (중복 이름 2동: vw-055-047335 북측 + vw-054-016357 남측).
-- 실사 대조(lImydjSFGpGhKpYXI4fmmg:82 · TqC0JsG3b-PaTTmK2W5OhQ:82 · VfN3M9Yymf7HjFCGPmSsFA:82/:172):
--   - 북측(vw-055): 세로골 회색 컨테이너 + 콘크리트 받침블록 + 북면 방범창 2개(우측 내부 노란 공지판) + 철문 +
--     NW 코너 파란 '45' 주소판 + 서측 경사 잔디 둔덕/녹색 그물 울타리 + 자연 풀숲(placeShrub).
--   - 남측(vw-054): 잔디 공터 + 도로변 검은 철제 분리수거함 보관대 + 상단 강재 포스트 안내 배너(비판독 빈판) +
--     남측 뚜껑 달린 녹색 분리수거통 3개 + 콘크리트 바닥판.
-- =============================================================================
local function buildContainer45North(model: Model)
	local b = safeOpen(model, { everything = true }, V(-1, 0, 0))
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h = b.W / 2
	local grassPad: Dress.Look = { color = rgb(94, 112, 60), material = Enum.Material.Grass }
	local soilBerm: Dress.Look = { color = rgb(104, 92, 68), material = Enum.Material.Ground }
	local containerLook: Dress.Look = { color = rgb(116, 122, 130), family = "metal_panel" }
	local ribDark: Dress.Look = { color = rgb(88, 94, 102), material = METAL }
	local trimSteel: Dress.Look = { color = rgb(72, 78, 86), material = METAL }
	local netGreen: Dress.Look = { color = rgb(58, 106, 62), material = METAL }

	-- 필지 바닥 잔디 + 서측 완만한 흙·잔디 둑(필지 내측 d>=0.20 엄수)
	Dress.mass(F, "LotGround", -h + 0.10, h - 0.10, 0, 0.08, 0.16, b.D - 0.10, grassPad)
	Dress.mass(F, "LotBerm", -h + 0.35, h - 0.35, 0.08, 0.36, 0.65, 2.75, soilBerm)
	-- 북동쪽 회색 세로골 컨테이너 본체 + 콘크리트 받침 블록 4개
	local cu0, cu1, cd0, cd1, ch = -3.85, -0.55, 2.85, 8.85, 2.72
	for _, bu in { cu0 + 0.35, cu1 - 0.35 } do
		for _, bd in { cd0 + 0.45, cd1 - 0.45 } do
			Dress.box(
				F,
				"ContainerBlock",
				bu,
				0.14,
				-bd,
				0.38,
				0.24,
				0.38,
				LOOK_CONCRETE_SILL,
				true
			)
		end
	end
	Dress.mass(F, "ContainerBody", cu0, cu1, 0.22, ch, cd0, cd1, containerLook)
	Dress.box(
		F,
		"ContainerRoof",
		(cu0 + cu1) * 0.5,
		ch + 0.07,
		-(cd0 + cd1) * 0.5,
		cu1 - cu0 + 0.16,
		0.14,
		cd1 - cd0 + 0.16,
		trimSteel
	)
	-- 용접 세로 골판 리브(서면 + 북면)
	weldedSeams(
		F,
		"ContainerRibsF",
		cu0 + 0.12,
		cu1 - 0.12,
		0.26,
		ch - 0.06,
		-cd0 + 0.02,
		0.28,
		nil,
		ribDark
	)
	local northInset = h + cu0
	local cMidD = b.D * 0.5 - (cd0 + cd1) * 0.5
	local cLen = cd1 - cd0
	weldedSeams(
		L,
		"ContainerRibsL",
		cMidD - cLen * 0.48,
		cMidD + cLen * 0.48,
		0.26,
		ch - 0.06,
		-northInset + 0.02,
		0.30,
		nil,
		ribDark
	)
	-- 컨테이너 코너 강재 기둥 4개 + 북면 방범창 2개(우측 내부 노란 공지판) + 철문 + NW 코너 '45' 주소판
	for _, cu in { cu0 + 0.05, cu1 - 0.05 } do
		Dress.box(
			F,
			"ContainerPostF",
			cu,
			(0.22 + ch) * 0.5,
			-cd0 + 0.04,
			0.11,
			ch - 0.20,
			0.11,
			trimSteel
		)
	end
	richWindow(L, cMidD + 1.15, 1.62, 1.48, 0.96, {
		frame = SILVER,
		glass = DARK_GLASS,
		cols = 2,
		w = -northInset,
		bars = true,
		stain = false,
	})
	-- w-NCuSWAi:192 실측: 우측 방범창 외측 노란 안내 현수막 + 앞 흰색 '외부차량 주차금지' 입간판 + 노란 드럼통(필지 내측 w<=-0.35 엄수!)
	Dress.sign(L, cMidD + 1.15, 1.38, -northInset + 0.19, 1.34, 0.72, rgb(230, 198, 36), {
		{
			text = "물건 상·하차 구역",
			color = rgb(184, 34, 34),
			y = 0.28,
			sy = 0.34,
			thick = 0.02,
		},
		{ text = "다른곳에 주차 부탁드립니다", color = INK, y = 0.70, sy = 0.34 },
	}, { lit = false })
	Dress.sign(L, cMidD - 0.15, 0.50, -northInset + 0.52, 0.68, 0.86, WHITE, {
		{ text = "외부차량\n주차금지", color = rgb(36, 46, 62), sy = 0.72, thick = 0.02 },
	}, { lit = false })
	local drum45 = Dress.box(
		L,
		"YellowDrum45",
		cMidD + 0.62,
		0.32,
		-northInset + 0.44,
		0.56,
		0.40,
		0.40,
		{ color = rgb(224, 182, 34), material = Enum.Material.Plastic },
		true
	)
	drum45.Shape = Enum.PartType.Cylinder
	drum45.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	pottedPlant(
		L,
		cMidD - 1.15,
		0.08,
		-northInset + 0.42,
		rgb(164, 82, 54),
		"pot_plant",
		rgb(64, 102, 46),
		0.78
	)
	richWindow(L, cMidD - 0.72, 1.62, 1.18, 0.96, {
		frame = SILVER,
		glass = DARK_GLASS,
		cols = 2,
		w = -northInset,
		bars = true,
		stain = false,
	})
	doorDetail(
		L,
		cMidD - 2.15,
		0.22,
		-northInset + 0.02,
		0.92,
		2.02,
		{ frame = CHARCOAL, leaf = rgb(94, 100, 108) }
	)
	Dress.sign(F, cu0 + 0.26, 2.02, -cd0 + 0.07, 0.32, 0.32, rgb(28, 58, 104), {
		{ text = "45", color = WHITE },
	}, { lit = false })

	-- 서쪽 도로변 녹색 메쉬/파이프 임시 울타리(용접 1파트) + 자연 풀·잡초 관목(placeShrub)
	local posts: { BasePart } = {}
	for i = 0, 5 do
		local pu = -h + 0.45 + (b.W - 0.90) * i / 5
		table.insert(posts, Dress.box(F, "P", pu, 0.56, -0.35, 0.055, 1.06, 0.055, trimSteel))
	end
	table.insert(posts, Dress.box(F, "R", 0, 0.92, -0.35, b.W - 0.85, 0.032, 0.032, trimSteel))
	table.insert(posts, Dress.box(F, "R", 0, 0.48, -0.35, b.W - 0.85, 0.028, 0.028, trimSteel))
	local fence = Dress.weld(posts, "LotFence", trimSteel)
	fence.CanCollide = false
	fence.Parent = F.parent
	local net = Dress.box(F, "LotGreenNet", 0, 0.52, -0.38, b.W - 0.95, 0.86, 0.015, netGreen)
	net.Transparency = 0.48
	for _, fu in { -2.8, -0.6, 1.6, 3.2 } do
		local wp = (F.cf * (V(fu, 0.32, -1.65) * SPM)) / SPM
		MeshTemplates.placeShrub(F.parent, {
			positionM = wp,
			sizeM = V(0.85, 0.42, 0.75),
			yawRad = fu,
			kind = "fern",
			color = rgb(86, 114, 52),
			role = "LandmarkShrub",
			name = "LotWeeds",
			canCollide = false,
			castShadow = false,
		})
	end
end

local function buildLot45South(model: Model)
	local b = safeOpen(model, { everything = true }, V(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	local grassPad: Dress.Look = { color = rgb(94, 112, 60), material = Enum.Material.Grass }
	local binBox: Dress.Look = { color = rgb(40, 44, 50), material = METAL }
	local greenBin: Dress.Look = { color = rgb(48, 78, 54), material = Enum.Material.SmoothPlastic }
	local lidDark: Dress.Look = { color = rgb(36, 58, 42), material = Enum.Material.SmoothPlastic }

	Dress.mass(F, "LotGround", -h + 0.10, h - 0.10, 0, 0.08, 0.16, b.D - 0.10, grassPad)
	Dress.box(
		F,
		"WasteConcretePad",
		0.0,
		0.04,
		-0.82,
		math.min(3.8, b.W - 0.2),
		0.12,
		1.05,
		LOOK_CONCRETE_SILL,
		true
	)
	-- 검은 철제 분리수거함 2구 보관대 + 상단 강재 포스트 안내 현수막(TqC0JsG3b:88 실측: '쓰레기 배출 금지!!', 빈판 0건!)
	Dress.box(F, "WasteEnclosure", -0.78, 0.56, -0.85, 2.04, 1.02, 0.74, binBox, true)
	Dress.box(F, "WasteDivider", -0.78, 0.56, -0.47, 0.05, 0.98, 0.04, LOOK_SILVER)
	Dress.box(F, "WasteBannerPostL", -1.72, 1.15, -0.85, 0.055, 2.18, 0.055, LOOK_CHARCOAL)
	Dress.box(F, "WasteBannerPostR", 0.16, 1.15, -0.85, 0.055, 2.18, 0.055, LOOK_CHARCOAL)
	Dress.sign(F, -0.78, 1.76, -0.80, 1.96, 0.62, rgb(228, 224, 210), {
		{
			text = "쓰레기 배출 금지!!",
			color = rgb(196, 36, 38),
			y = 0.42,
			sy = 0.54,
			thick = 0.025,
		},
		{ text = "지정시간 외 배출금지", color = rgb(36, 94, 146), y = 0.82, sy = 0.24 },
	}, { lit = false })
	-- 남측 뚜껑 달린 녹색 수거통 3개(lImydj/TqC0Js 실측, u=0.68..1.56 필지 내측)
	for i = 0, 2 do
		local bu = 0.68 + i * 0.44
		Dress.box(
			F,
			"RecycleBin_" .. tostring(i + 1),
			bu,
			0.46,
			-0.76,
			0.36,
			0.78,
			0.42,
			greenBin,
			true
		)
		Dress.box(F, "RecycleLid_" .. tostring(i + 1), bu, 0.87, -0.76, 0.40, 0.07, 0.46, lidDark)
	end
	for _, fu in { -1.4, 0.0, 1.4 } do
		local wp = (F.cf * (V(fu, 0.08, -2.65) * SPM)) / SPM
		MeshTemplates.placeShrub(F.parent, {
			positionM = wp,
			sizeM = V(0.75, 0.36, 0.75),
			yawRad = fu * 2.1,
			kind = "fern",
			color = rgb(88, 116, 54),
			role = "LandmarkShrub",
			name = "LotWeeds",
			canCollide = false,
			castShadow = false,
		})
	end
end

local function isSouthLot45(m: Model): boolean
	if m:GetAttribute("blockId") == "vw-054-016357" then
		return true
	end
	local body = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor")
	if body and body:IsA("BasePart") then
		return math.min(body.Size.X, body.Size.Z) / SPM < 5.5
	end
	return false
end

Gangnam1North["강남1길 45"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 45"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		if isSouthLot45(target) then
			buildLot45South(target)
		else
			buildContainer45North(target)
		end
	end
end

-- =============================================================================
-- 5) 강남1길 49 (헤븐트리 바스 & 키친 · 명품 푸르넷 & 전과목): 강남4길 모서리 3층.
-- 실사 대조(PAIRS/49 + MjVE5q:82 + 8FmTyF:82 + YMYYb5:352):
--   - 1층 서면 쇼윈도: 흰 불투명 판 -> 어두운 반사 유리 + 내부 LED 천장등 줄 + 진회색 상단 간판 띠('헤븐트리 바스 & 키친')!
--   - 1층 화강석 중회색(rgb 142,146,150, 수동 줄눈 0건!) + 2~3층 깊은 올리브 드라이비트(rgb 126,130,88).
--   - 2층 서면: 정사각 창 3개 -> 가로 1개 와이드 리본창! 3층 서면: 좌측 1개 사각창 + 우측 작은 환기창! 전면 옥상 철책 제거!
--   - 남면(강남4길): 5단 화강석 넓은 계단 + 양측 스테인리스 난간 + 리세스 정문 + 흰 박스 간판 + 2층 곡선 장식 난간 + '명품 푸르넷 & 전과목'!
-- =============================================================================
Gangnam1North["강남1길 49"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, rh, TOP = b.W / 2, R.width / 2, 10.2
	-- AUDIT.md L103 & PAIRS2/49 실측: 연회색 화강석 위 올리브-머스타드 드라이비트 + 갈색 간판바 흰글씨 + 조명 쇼윈도 진열대!
	local stone1F: Dress.Look = { color = rgb(164, 166, 168), family = "granite_panel" }
	local olive: Dress.Look = { color = rgb(130, 128, 78), family = "dryvit" }
	local oliveSeam: Dress.Look = { color = rgb(104, 102, 62), family = "dryvit" }
	local brownBar: Dress.Look = { color = rgb(78, 56, 48), material = METAL }
	local purunetGreen = rgb(36, 118, 92)

	-- 1층 연회색 화강석(서면 쇼윈도 깊이 0.85m 실제 리세스!) + 2~3층 올리브-머스타드 드라이비트 + 돌출 처마 + 옥탑
	Dress.mass(F, "Body1F_Back", -h, h, 0, 3.65, 0.85, b.D, stone1F)
	Dress.mass(F, "Body1F_Left", -h, -5.65, 0, 3.65, 0, 0.85, stone1F)
	Dress.mass(F, "Body1F_Right", 2.25, h, 0, 3.65, 0, 0.85, stone1F)
	Dress.mass(F, "Body1F_Sill", -5.65, 2.25, 0, 1.02, 0, 0.85, stone1F)
	Dress.mass(F, "Body1F_Head", -5.65, 2.25, 2.92, 3.65, 0, 0.85, stone1F)
	Dress.mass(F, "BodyUpper", -h, h, 3.65, TOP, 0, b.D, olive)
	weldedSeams(F, "OliveSeamsF", -h + 0.1, h - 0.1, 3.8, TOP - 0.1, 0.015, 3.6, 3.2, oliveSeam)
	weldedSeams(R, "OliveSeamsR", -rh + 0.1, rh - 0.1, 3.8, TOP - 0.1, 0.015, 3.6, 3.2, oliveSeam)
	Dress.box(F, "RoofOverhang", 0, TOP + 0.15, -b.D * 0.5, b.W + 0.65, 0.30, b.D + 0.65, olive)
	Dress.box(
		F,
		"RoofSoffitTrim",
		0,
		TOP + 0.31,
		-b.D * 0.5,
		b.W + 0.70,
		0.08,
		b.D + 0.70,
		LOOK_CHARCOAL
	)
	roofGear(b, TOP + 0.30, { wallLook = olive, stairU = -2.2, tankU = 2.8, tankD = b.D * 0.65 })

	-- 서면(강남1길, F): 밝게 조명된 욕실·주방 전시 쇼윈도(2줄 Neon 천장 형광등 + 세면대/싱크대/거울 진열대 + 투명 유리!)
	local showWall: Dress.Look =
		{ color = rgb(214, 214, 210), material = Enum.Material.SmoothPlastic }
	Dress.box(F, "ShowroomBack", -1.7, 1.97, -0.82, 7.85, 1.88, 0.05, showWall)
	Dress.box(F, "ShowroomCeil", -1.7, 2.89, -0.42, 7.85, 0.05, 0.82, showWall)
	for _, lz in { -0.26, -0.58 } do
		for _, lu in { -4.4, -2.0, 0.5 } do
			Dress.box(F, "ShowroomTube", lu, 2.84, lz, 1.85, 0.045, 0.055, {
				color = rgb(248, 252, 255),
				material = Enum.Material.Neon,
			})
		end
	end
	for idx, vu in { -4.45, -1.85, 0.65 } do
		local cabCol = if idx == 2 then rgb(78, 74, 70) else rgb(186, 178, 166)
		Dress.box(F, "DisplayVanity_" .. tostring(idx), vu, 1.36, -0.54, 1.55, 0.70, 0.48, {
			color = cabCol,
			material = Enum.Material.SmoothPlastic,
		})
		Dress.box(F, "DisplayBasin_" .. tostring(idx), vu, 1.77, -0.52, 0.68, 0.12, 0.36, {
			color = rgb(242, 244, 246),
			material = Enum.Material.SmoothPlastic,
		})
		Dress.box(
			F,
			"DisplayFaucet_" .. tostring(idx),
			vu,
			1.92,
			-0.64,
			0.05,
			0.22,
			0.05,
			LOOK_SILVER
		)
		Dress.box(F, "DisplayMirror_" .. tostring(idx), vu, 2.28, -0.78, 0.96, 0.68, 0.03, {
			color = rgb(196, 210, 222),
			reflect = 0.28,
		})
	end
	local clearShow = Dress.box(F, "ShowroomClearGlass", -1.7, 1.97, 0.08, 7.8, 1.90, 0.025, {
		color = rgb(184, 202, 212),
		material = Enum.Material.SmoothPlastic,
		reflect = 0.14,
	})
	clearShow.Transparency = 0.72
	local smP: { BasePart } = {}
	for i = 0, 4 do
		table.insert(
			smP,
			Dress.box(F, "M", -5.6 + 7.8 * i / 4, 1.97, 0.11, 0.06, 1.90, 0.065, LOOK_CHARCOAL)
		)
	end
	table.insert(smP, Dress.box(F, "M", -1.7, 2.89, 0.11, 7.8, 0.065, 0.065, LOOK_CHARCOAL))
	table.insert(smP, Dress.box(F, "M", -1.7, 1.05, 0.11, 7.8, 0.06, 0.065, LOOK_CHARCOAL))
	local smU = Dress.weld(smP, "ShowroomMullions49", LOOK_CHARCOAL)
	smU.CanCollide = false
	smU.Parent = F.parent
	Dress.box(F, "ShowroomSillF", -1.7, 0.96, 0.12, 7.95, 0.10, 0.18, LOOK_CHARCOAL)
	-- 갈색 간판 바 + 좌측 원형 기하학 나무 엠블럼 + 큰 흰 글씨('헤븐트리 바스 & 키친', 전화 0건)
	Dress.box(F, "DarkSignBandF", -0.95, 3.28, 0.14, 7.1, 0.56, 0.10, brownBar)
	local tBadge = Dress.box(
		F,
		"TreeBadge49",
		-4.45,
		3.32,
		0.18,
		0.08,
		0.86,
		0.86,
		{ color = rgb(196, 192, 198), material = METAL }
	)
	tBadge.Shape = Enum.PartType.Cylinder
	tBadge.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(F, "TreeTrunk49", -4.45, 3.16, 0.23, 0.08, 0.34, 0.02, brownBar)
	Dress.box(F, "TreeCrown49", -4.45, 3.44, 0.23, 0.42, 0.28, 0.02, { color = rgb(86, 62, 68) })
	fitSignCanvas(
		Dress.sign(F, -0.75, 3.28, 0.21, 6.25, 0.52, nil, {
			{ text = "헤븐트리 바스 & 키친", color = WHITE, sy = 0.78, thick = 0.03 },
		}),
		112,
		{ noRichText = true }
	)
	-- 우측 소형 하부 환기창 + 우측 끝 모서리 리세스 진입부('푸르넷' 녹색 시트, 8FmTyF:82 실측)
	richWindow(F, 3.45, 1.48, 0.88, 0.52, { frame = CHARCOAL, glass = DARK_GLASS, cols = 1 })
	Dress.box(
		F,
		"CornerRecessF",
		h - 0.75,
		1.48,
		0.06,
		1.32,
		2.48,
		0.06,
		{ color = DARK_GLASS, reflect = 0.22 }
	)
	fitSignCanvas(
		Dress.sign(F, h - 0.75, 1.78, 0.12, 0.76, 0.34, purunetGreen, {
			{ text = "푸르넷", color = WHITE, sy = 0.72 },
		}),
		92
	)
	-- 2~3층 서면 실측 창호 배치(PAIRS/49: 2층 중앙 가로 1개 와이드 창, 3층 좌측 1개 사각창 + 우측 작은 환기창!)
	richWindow(F, -1.15, 5.25, 3.85, 1.18, { frame = CHARCOAL, glass = DARK_GLASS, cols = 2 })
	richWindow(F, -2.25, 8.65, 1.32, 1.28, { frame = CHARCOAL, glass = DARK_GLASS, cols = 1 })
	richWindow(
		F,
		1.05,
		8.85,
		0.72,
		0.54,
		{ frame = CHARCOAL, glass = DARK_GLASS, cols = 1, stain = false }
	)
	mepStack(F, h - 1.65, 0.0, TOP, { pipeCol = CHARCOAL, cctvU = 2.4, cctvV = 3.1 })

	-- 남면(강남4길, R — YMYYb5:352 실측): 5단 화강석 계단 + 양측 스테인리스 핸드레일 + 리세스 정문 + 흰 박스 간판
	local stepBase = -1.65
	for s = 0, 4 do
		local sy = 0.16 * (s + 1)
		local depth = 1.42 - s * 0.25
		Dress.box(
			R,
			"SouthStep_" .. tostring(s + 1),
			stepBase,
			sy - 0.08,
			depth * 0.5,
			4.15,
			0.16,
			depth,
			LOOK_CONCRETE_SILL,
			true
		)
	end
	for _, sgn in { -1, 1 } do
		local hu = stepBase + sgn * 2.02
		local hrP: { BasePart } = {}
		table.insert(hrP, Dress.box(R, "P", hu, 0.52, 1.32, 0.045, 0.88, 0.045, LOOK_SILVER))
		table.insert(hrP, Dress.box(R, "P", hu, 1.02, 0.22, 0.045, 0.92, 0.045, LOOK_SILVER))
		local bar = Dress.box(R, "B", hu, 1.12, 0.78, 0.045, 0.045, 1.24, LOOK_SILVER)
		bar.CFrame *= CFrame.Angles(math.rad(28), 0, 0)
		table.insert(hrP, bar)
		local hrU = Dress.weld(hrP, "StepHandrail", LOOK_SILVER)
		hrU.CanCollide = false
		hrU.Parent = R.parent
	end
	glazing(R, -rh + 0.45, rh - 1.55, 0.82, 2.75, 4, CHARCOAL, DARK_GLASS, true, 0.08)
	fitSignCanvas(
		Dress.sign(
			R,
			-rh + 1.05,
			1.88,
			0.16,
			0.76,
			0.34,
			purunetGreen,
			{ { text = "푸르넷", color = WHITE, sy = 0.72 } }
		),
		92
	)
	fitSignCanvas(
		Dress.sign(
			R,
			-0.35,
			1.88,
			0.16,
			0.76,
			0.34,
			purunetGreen,
			{ { text = "푸르넷", color = WHITE, sy = 0.72 } }
		),
		92
	)
	Dress.box(R, "SouthEntryDoorHandle", stepBase, 1.72, 0.16, 0.036, 0.48, 0.05, LOOK_SILVER)
	doorDetail(
		R,
		rh - 0.78,
		0.0,
		0.04,
		1.12,
		2.38,
		{ frame = CHARCOAL, leaf = rgb(44, 48, 54), glazed = true, intercom = true, mailbox = true }
	)
	fitSignCanvas(
		framedSign(R, -1.55, 3.24, 0.22, 6.2, 0.88, WHITE, {
			{
				text = "헤븐트리 바스 & 키친",
				color = rgb(42, 44, 52),
				y = 0.42,
				sy = 0.56,
				thick = 0.025,
			},
			{ text = "욕실전문점", color = rgb(92, 94, 98), y = 0.80, sy = 0.22 },
		}, { frameCol = CHARCOAL, lamps = 3 }),
		124,
		{ noRichText = true }
	)
	-- 남면 2~3층 발코니 난간 + '명품 푸르넷 & 전과목' 상단 간판 + 녹색 푸르넷 창 시트
	for _, lv in { 5.25, 8.45 } do
		richWindow(R, -1.35, lv, 6.4, 1.58, { frame = CHARCOAL, glass = DARK_GLASS, cols = 4 })
		julietRail(R, -1.35, lv - 0.88, 6.8, 0.96, rgb(52, 46, 44), 0.16, "JulietRailR49", 0.32)
	end
	Dress.box(R, "PurunetBand49", -1.35, 6.66, 0.16, 6.85, 0.72, 0.12, { color = rgb(72, 62, 50) })
	fitSignCanvas(
		Dress.sign(R, -1.35, 6.66, 0.24, 6.45, 0.62, nil, {
			{
				text = '<font color="#D85838">명품</font> <font color="#48A8D8">푸르넷</font> <font color="#E6C642">&amp;</font> <font color="#D85838">전과목</font>',
				color = WHITE,
				sy = 0.72,
				thick = 0.025,
			},
		}),
		116
	)
	fitSignCanvas(
		Dress.sign(
			R,
			-2.55,
			5.75,
			0.18,
			1.15,
			0.36,
			purunetGreen,
			{ { text = "푸르넷", color = WHITE, sy = 0.72 } }
		),
		92
	)
	fitSignCanvas(
		Dress.sign(
			R,
			-0.55,
			5.75,
			0.18,
			1.15,
			0.36,
			purunetGreen,
			{ { text = "푸르넷", color = WHITE, sy = 0.72 } }
		),
		92
	)
	acUnit(R, rh - 1.05, 4.35, 0.04, { bracket = true, hoseDir = 1 })
	acUnit(R, rh - 1.05, 7.55, 0.04, { bracket = true, hoseDir = 1 })
	mepStack(R, rh - 0.18, 0.0, TOP, { gasU = rh - 1.55, cableU = rh - 1.25 })

	-- 북면(L) 실측 창호 + AC + 주소판 49
	for _, lv in { 5.20, 8.45 } do
		richWindow(
			L,
			-2.2,
			lv,
			1.75,
			1.22,
			{ frame = CHARCOAL, glass = DARK_GLASS, cols = 2, stain = false }
		)
		richWindow(
			L,
			2.0,
			lv,
			1.75,
			1.22,
			{ frame = CHARCOAL, glass = DARK_GLASS, cols = 2, stain = false }
		)
	end
	acUnit(L, 3.6, 4.35, 0.04, { bracket = true, hoseDir = -1 })
	acUnit(L, 3.6, 7.55, 0.04, { bracket = true, hoseDir = -1 })
	Dress.plate(R, -rh + 0.55, "49")
end

-- =============================================================================
-- 6) 강남1길 55 (라온. · 세종 공인중개사 사무소): 강남4길 남쪽 모서리 중회색 화강석 3층(실내 office doorAt=1.8 보존!).
-- 실사 대조(PAIRS/55 + afYrq3:82 + YMYYb5:172 + grkR3c:82):
--   - 벽색 실물 톤(rgb 148,152,158 granite_panel, 수동 줄눈 0건!).
--   - 좌측 라온.: 14줄 가파른 흑백 세로줄무늬 빗면 어닝(북면 감싸기) + 짙은 적색 내부 간판 '라온.' + 빨간 문틀 + 북면 원형 '라온' 돌출간판 + AC 2단!
--   - 중앙 세종 공인중개사 사무소: 짙은 로열블루 프레임 간판(인물·전화 0건!) + 하단 '안동·신도청 / 아파트분양권 전문 / 경매·상가중개' 띠 +
--     좌·우 세로 파란 기둥 배너('부동산무료상담', '투자상담') + 하부 매물 카드(전화 0건) + 통과 출입문(door=1.8)!
--   - 우측: 노란 프레임 빈 간판 + 리세스 현관 + 좁은 짙은 청록 1×6 계단실 통유리 + 2층 짙은 청록 6연 커튼월 + 3층 흰 새시 창!
-- =============================================================================
Gangnam1North["강남1길 55"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 1.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(148, 152, 158), family = "granite_panel" }
	local trimBand: Dress.Look = { color = rgb(116, 120, 126), family = "granite_panel" }
	local blueSign = rgb(24, 54, 146)
	local navyBand = rgb(18, 36, 78)
	local yellowSign = rgb(214, 184, 38)
	local redFrame = rgb(176, 26, 32)
	local crimsonFascia = rgb(134, 22, 26)
	local door = b.doorU or 1.8
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", r0, r1, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.35, u1 = -3.45, v0 = 0.06, v1 = 2.48 },
		{ u0 = -3.10, u1 = door - 0.95, v0 = 0.06, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.25, v0 = 0.06, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width * 0.5, f.width * 0.5, 0, 3.4, 0.10, stone)
	end
	-- 3층 하부 수평 석재 띠 몰딩
	Dress.box(F, "Band3F", 0, 6.72, 0.04, b.W, 0.14, 0.08, trimBand)
	Dress.box(L, "Band3FL", 0, 6.72, 0.04, L.width, 0.14, 0.08, trimBand)

	-- (1) 좌측 라온.: 빨간 창틀 + 의류 디스플레이 백라이트 + 적색 내부 간판 '라온.' + 가파른 14줄 흑백 세로줄무늬 어닝 + 북면 감싸기 + 원형 돌출 '라온'
	glazing(F, -h + 0.35, -3.45, 0.06, 2.18, 3, redFrame, rgb(38, 34, 36), false, 0.10)
	for _, du in { -6.7, -5.2 } do
		Dress.box(F, "RaonDisplay_" .. tostring(math.abs(du)), du, 1.05, -0.35, 0.78, 1.18, 0.04, {
			color = rgb(198, 188, 174),
		})
	end
	fitSignCanvas(
		Dress.sign(F, -5.55, 2.26, 0.18, 4.1, 0.40, crimsonFascia, {
			{ text = "라온.", color = WHITE, x = 0.62, sy = 0.72, thick = 0.025 },
		}),
		104
	)
	ribbedAwning(F, -5.55, 3.50, 4.55, 0.85, 0.72, WHITE, INK, 14)
	ribbedAwning(L, L.width * 0.5 - 1.55, 3.50, 2.95, 0.72, 0.72, WHITE, INK, 9)
	fitSignCanvas(
		Dress.blade(L, L.width * 0.5 - 0.18, 2.36, 0.48, 0.48, rgb(28, 30, 34), {
			{ text = "라온", color = WHITE, sy = 0.64 },
		}),
		92
	)
	acUnit(L, L.width * 0.5 - 1.15, 0.35, 0.06, { bracket = true, hoseDir = -1 })
	acUnit(L, L.width * 0.5 - 2.15, 0.35, 0.06, { bracket = true, hoseDir = 1 })

	-- (2) 중앙 세종 공인중개사 사무소(door=1.8 통과 보존! 대형 적·백 '세종' + '공인중개사 사무소', 인물·전화 0건!)
	glazing(F, -3.10, door - 0.95, 0.06, 2.48, 2, CHARCOAL, rgb(42, 58, 76), false, 0.10)
	glazing(F, door + 0.95, r1 - 0.25, 0.06, 2.48, 1, CHARCOAL, rgb(42, 58, 76), false, 0.10)
	walkableShopDoorTrim(F, door, CHARCOAL, rgb(44, 52, 62), 0.12)
	fitSignCanvas(
		framedSign(F, 0.42, 3.12, 0.24, 7.15, 0.98, blueSign, {
			{
				text = '<font color="#E64638">세</font><font color="#F4F4F4">종</font>',
				color = WHITE,
				x = 0.22,
				y = 0.46,
				sx = 0.34,
				sy = 0.78,
				thick = 0.036,
			},
			{
				text = "공인중개사 사무소",
				color = WHITE,
				x = 0.68,
				y = 0.46,
				sx = 0.58,
				sy = 0.62,
				thick = 0.028,
			},
		}, { frameCol = SILVER, lamps = 3 }),
		124
	)
	Dress.box(
		F,
		"SejongBottomStrip",
		0.42,
		2.69,
		0.30,
		7.10,
		0.12,
		0.02,
		{ color = rgb(216, 218, 222) }
	)
	-- 상단 네이비 창문 안내띠(Level-L 실측: '안동·신도청 | 아파트분양권 전문' / '정직 · 신뢰중개', 전화 0건) + 좌·우 세로 파란 기둥 배너
	fitSignCanvas(
		Dress.sign(F, -1.15, 2.28, 0.20, 3.85, 0.32, navyBand, {
			{
				text = "안동·신도청  |  아파트분양권 전문",
				color = rgb(218, 226, 240),
				sy = 0.68,
			},
		}),
		96
	)
	fitSignCanvas(
		Dress.sign(F, 2.85, 2.28, 0.20, 1.85, 0.32, navyBand, {
			{ text = "정직 · 신뢰중개", color = WHITE, sy = 0.68 },
		}),
		96
	)
	fitSignCanvas(
		Dress.sign(F, -3.26, 1.48, 0.20, 0.34, 1.48, blueSign, {
			{ text = "무\n료\n상\n담", color = rgb(246, 218, 62), sy = 0.78 },
		}),
		144
	)
	fitSignCanvas(
		Dress.sign(F, 3.92, 1.48, 0.20, 0.34, 1.48, blueSign, {
			{ text = "투\n자\n상\n담", color = rgb(246, 218, 62), sy = 0.78 },
		}),
		144
	)
	-- 유리창 전창 매물 포스터(PAIRS2/55 실측: door=1.8 개방 유지, 전화번호 0건)
	fitSignCanvas(
		Dress.sign(F, -2.25, 1.54, 0.20, 1.38, 0.62, WHITE, {
			{ text = "토지 · 상가 · 주택", color = rgb(28, 64, 144), y = 0.34, sy = 0.38 },
			{ text = "매매 · 임대", color = rgb(192, 34, 38), y = 0.74, sy = 0.36 },
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, -2.25, 0.82, 0.20, 1.38, 0.56, rgb(228, 236, 244), {
			{ text = "아파트 분양권", color = rgb(24, 58, 138), sy = 0.62 },
		}, { lit = false }),
		104
	)
	fitSignCanvas(
		Dress.sign(F, -0.15, 1.46, 0.20, 1.18, 0.72, rgb(242, 240, 234), {
			{ text = "땅", color = rgb(192, 34, 38), y = 0.38, sy = 0.52, thick = 0.025 },
			{ text = "상가 · 원룸", color = INK, y = 0.78, sy = 0.26 },
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, 3.22, 1.42, 0.20, 0.92, 0.82, WHITE, {
			{ text = "신도청\n매물상담", color = rgb(24, 58, 138), sy = 0.68 },
		}, { lit = false }),
		112
	)

	-- (3) 우측 노란 간판(Part 3: 빈 노란판 0건! 건물 2·3층 진입 안내 + 우측 기하학 인물 실루엣 + 원형 2F 돌출간판) + 계단실 리세스 출입문 + 청록 계단 통유리
	fitSignCanvas(
		framedSign(F, 5.95, 3.12, 0.22, 3.72, 0.96, yellowSign, {
			{ text = "2F · 3F", color = rgb(62, 54, 36), x = 0.36, sy = 0.60, thick = 0.025 },
		}, { frameCol = CHARCOAL }),
		108
	)
	-- 노란 간판 우측 기하학 실루엣 장식(Level-L 실측, 무상표)
	Dress.box(F, "YellowFigHead55", 6.82, 3.28, 0.29, 0.14, 0.14, 0.015, LOOK_CHARCOAL)
	Dress.box(F, "YellowFigBody55", 6.82, 3.04, 0.29, 0.10, 0.32, 0.015, LOOK_CHARCOAL)
	Dress.box(F, "YellowFigBar55", 6.82, 3.10, 0.29, 0.42, 0.04, 0.015, LOOK_CHARCOAL)
	Dress.blade(F, 4.45, 2.28, 0.44, 0.44, rgb(28, 68, 148), {
		{ text = "2F", color = WHITE, sy = 0.64 },
	})
	doorDetail(F, 5.95, 0.0, 0.06, 2.05, 2.48, {
		frame = CHARCOAL,
		leaf = rgb(36, 40, 44),
		glazed = true,
		double = true,
		intercom = true,
		mailbox = true,
	})
	local turqGlass = rgb(46, 118, 148)
	Dress.box(F, "StairFrame55", 6.05, 6.95, 0.04, 1.62, 6.55, 0.08, LOOK_CHARCOAL)
	Dress.box(
		F,
		"StairGlass55",
		6.05,
		6.95,
		0.07,
		1.46,
		6.40,
		0.04,
		{ color = turqGlass, reflect = 0.34 }
	)
	local stP: { BasePart } = {}
	for r = 0, 6 do
		table.insert(
			stP,
			Dress.box(F, "M", 6.05, 3.75 + 6.40 * r / 6, 0.10, 1.46, 0.06, 0.06, LOOK_CHARCOAL)
		)
	end
	local stU = Dress.weld(stP, "StairMullions55", LOOK_CHARCOAL)
	stU.CanCollide = false
	stU.Parent = F.parent

	-- 2층 전폭 선명한 청록(turquoise) 7연 커튼월(-h+0.25..+5.15, AUDIT.md L104 실측!) + 북면 감싸기 + 3층 흰 새시 창 3개
	richWindow(
		F,
		-1.30,
		5.15,
		12.90,
		2.12,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = turqGlass, cols = 7, rows = 2 }
	)
	richWindow(
		L,
		L.width * 0.5 - 1.55,
		5.15,
		2.85,
		2.12,
		{ frame = CHARCOAL, sash = CHARCOAL, glass = turqGlass, cols = 2, rows = 2 }
	)
	richWindow(
		F,
		-5.45,
		8.55,
		1.78,
		1.38,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		F,
		-1.15,
		8.55,
		2.85,
		1.38,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 3 }
	)
	richWindow(
		F,
		2.55,
		8.55,
		1.78,
		1.38,
		{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)

	-- 북면(L)·남면(R) 실측 창호·실외기·배관·화분(PAIRS/57 좌측 실측)
	for _, lv in { 5.20, 8.55 } do
		richWindow(
			L,
			-2.0,
			lv,
			2.0,
			1.32,
			{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
		)
	end
	acUnit(R, -1.8, 3.65, 0.04, { bracket = true, hoseDir = -1 })
	acUnit(R, -1.8, 6.85, 0.04, { bracket = true, hoseDir = -1 })
	mepStack(R, -R.width * 0.5 + 0.35, 0.0, TOP, { gasU = 1.2, cableU = 2.0 })
	mepStack(L, -L.width * 0.5 + 0.35, 0.0, TOP, { cctvU = L.width * 0.5 - 0.65, cctvV = 3.55 })
	for idx, pu in { -2.8, -1.6, -0.4 } do
		pottedPlant(
			R,
			pu,
			0.0,
			0.28,
			rgb(126, 74, 52),
			"pot_plant",
			rgb(62, 102, 46),
			if idx == 1 then 1.05 else 0.85
		)
	end

	Dress.parapet(b, TOP, 0.44, stone, CHARCOAL)
	roofGear(b, TOP, { wallLook = stone, stairU = 5.2, tankU = -3.2, tankD = b.D * 0.55 })
	Dress.plate(F, h - 0.42, "55")
end

-- =============================================================================
-- 7) 강남1길 57 (비어오크 BEER OAK): 강남5길 사거리 모서리 중회색 화강석 3층(실내 restaurant doorAt=1.6 보존!).
-- 실사 대조(PAIRS/57 + tlwaV4:82 + 21sbxG:82 + 9k8sCj:352 + grkR3c:82):
--   - 벽색 실물 중회색(rgb 144,148,154 granite_panel, 수동 줄눈 0건!) + 뚜렷한 수평 돌출 띠 몰딩(3.55/6.75/10.15m).
--   - 좌측 계단실: 2열 × 6단 어두운 청록 커튼월 격자 + 리세스 유리 현관 + '57' 주소판.
--   - 1층 비어오크: 'BEER OAK' 창문 글자를 w=0.21 로 앞당겨 멀리언 절단 버그 완전 해결!
--     남면(R) + 모깎기(sw) 짙은 회색 간판 띠 위에 붉은 입체 채널글자 '비 어 오 크' + 좌측 'OAK' 원형 엠블럼 + 상단 조명등!
--   - 2~3층 짙은 청록 리본창 + 3층 우측 돌출 은색 줄리엣 발코니(깊이 0.45m)!
-- =============================================================================
Gangnam1North["강남1길 57"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 1.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, rh, TOP = b.W / 2, R.width / 2, 10.4
	-- AUDIT.md L105 & PAIRS2/57 실측: 밝은 그늘 백색 패널 + 부드러운 원형 모서리 + 3층 곡선 발코니 난간 + 코너 붉은 '비어오크' + 1층 유리 포스터!
	local stone: Dress.Look = { color = rgb(176, 178, 180), family = "granite_panel" }
	local bandLook: Dress.Look = { color = rgb(120, 124, 128), family = "granite_panel" }
	local redSign = rgb(196, 36, 40)
	local amberPanel = rgb(186, 134, 48)
	local door = b.doorU or 1.6
	clearDoorAisle(model, F, door)
	local r0, r1 = roomSpanU(b)
	local fillerW = math.max(0.2, h - r1)
	local cut = math.min(1.5, math.max(0.2, fillerW - 0.05))
	local sw1F = Dress.cutMass(R, "FillerE", -rh, rh, 0, 3.4, fillerW, cut, stone)
	Dress.cutMass(R, "UpperBody", -rh, rh, 3.4, TOP, b.W, cut, stone)

	Dress.wall(F, "Front1F", -h, r1, 0, 3.4, 0.14, stone, {
		{ u0 = -3.7, u1 = door - 0.95, v0 = 0.06, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.15, v0 = 0.06, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	Dress.wall(L, "Side1FL", -L.width * 0.5, L.width * 0.5, 0, 3.4, 0.10, stone)
	Dress.wall(B, "Side1FB", -B.width * 0.5, B.width * 0.5, 0, 3.4, 0.10, stone)

	-- 부드러운 원형 남서 코너 드럼(F/R 양면에 G1 접선, 외곽 돌출 0!) + 층간 수평 띠 몰딩
	local drumH = TOP + 0.36 - 3.4
	local cornerDrum = Dress.box(
		F,
		"RoundedCorner57",
		h - cut,
		3.4 + drumH * 0.5,
		-cut,
		drumH,
		cut * 2,
		cut * 2,
		stone,
		true
	)
	cornerDrum.Shape = Enum.PartType.Cylinder
	cornerDrum.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local capDrum = Dress.box(
		F,
		"RoundedCornerCap57",
		h - cut,
		TOP + 0.43,
		-cut,
		0.14,
		cut * 2 + 0.04,
		cut * 2 + 0.04,
		LOOK_CHARCOAL
	)
	capDrum.Shape = Enum.PartType.Cylinder
	capDrum.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, bv in { 3.55, 6.75, 10.12 } do
		Dress.box(F, "RevealF", -cut * 0.5, bv, 0.06, b.W - cut, 0.14, 0.12, bandLook)
		Dress.box(R, "RevealR", cut * 0.5, bv, 0.06, R.width - cut, 0.14, 0.12, bandLook)
		local bandDrum = Dress.box(
			F,
			"RevealDrum57",
			h - cut,
			bv,
			-cut,
			0.14,
			cut * 2 + 0.10,
			cut * 2 + 0.10,
			bandLook
		)
		bandDrum.Shape = Enum.PartType.Cylinder
		bandDrum.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 좌측(북, -u) 2열 × 6단 짙은 청록 계단실 통유리 + 1층 리세스 현관 + '57'
	local stU = -h + 1.48
	Dress.box(F, "StairFrame57", stU, 6.92, 0.04, 2.22, 6.50, 0.08, LOOK_CHARCOAL)
	Dress.box(
		F,
		"StairGlass57",
		stU,
		6.92,
		0.07,
		2.04,
		6.34,
		0.04,
		{ color = TEAL_GLASS, reflect = 0.30 }
	)
	local stP: { BasePart } = {}
	for i = 0, 2 do
		table.insert(
			stP,
			Dress.box(
				F,
				"M",
				stU - 1.02 + 2.04 * i / 2,
				6.92,
				0.10,
				0.055,
				6.34,
				0.06,
				LOOK_CHARCOAL
			)
		)
	end
	for r = 0, 6 do
		table.insert(
			stP,
			Dress.box(F, "M", stU, 3.75 + 6.34 * r / 6, 0.10, 2.04, 0.06, 0.06, LOOK_CHARCOAL)
		)
	end
	local stU_mesh = Dress.weld(stP, "StairGrid57", LOOK_CHARCOAL)
	stU_mesh.CanCollide = false
	stU_mesh.Parent = F.parent
	doorDetail(F, stU, 0.0, 0.06, 1.92, 2.48, {
		frame = CHARCOAL,
		leaf = rgb(36, 40, 44),
		glazed = true,
		double = true,
		intercom = true,
		mailbox = true,
	})

	-- 1층 비어오크 전면(door=1.6 통과 유지 + 1층 유리 호프/맥주 포스터 + 코너 감싸는 붉은 '비어오크' 간판!)
	glazing(F, -3.7, door - 0.95, 0.06, 2.48, 2, INK, rgb(28, 30, 34), false, 0.10, 2.08)
	glazing(F, door + 0.95, r1 - 0.15, 0.06, 2.48, 2, INK, rgb(28, 30, 34), false, 0.10, 2.08)
	walkableShopDoorTrim(F, door, INK, rgb(42, 44, 48), 0.12)
	-- 1층 유리 포스터(PAIRS2/57 실측: 황금 맥주잔/거품 도형 포스터 + 'BEER OAK' / '생맥주 · 안주', door=1.6 이격!)
	for pIdx, pu in { -3.05, 3.65 } do
		Dress.box(F, "PubPosterAmber_" .. tostring(pIdx), pu, 0.88, 0.17, 0.92, 1.18, 0.016, {
			color = amberPanel,
		})
		Dress.box(F, "PubPosterFoam_" .. tostring(pIdx), pu, 1.54, 0.175, 0.92, 0.24, 0.016, {
			color = rgb(238, 234, 222),
		})
	end
	fitSignCanvas(
		Dress.sign(F, -1.45, 1.18, 0.21, 2.15, 0.54, nil, {
			{ text = "BEER   OAK", color = WHITE, sy = 0.72, thick = 0.025 },
		}),
		108
	)
	fitSignCanvas(
		Dress.sign(F, 3.65, 1.12, 0.21, 1.18, 0.44, rgb(34, 28, 26), {
			{ text = "생맥주 · 안주", color = rgb(246, 212, 92), sy = 0.66 },
		}),
		96
	)
	Dress.box(F, "FrontCanopy57", 0.55, 2.74, 0.20, 8.6, 0.16, 0.36, LOOK_CHARCOAL)
	-- 서면 남서 코너 감싸기 붉은 '비어오크' 간판(FrontCanopy57 2.82 위 · RevealF 3.48 아래 정확 안착!)
	local fCornU = h - cut - 1.15
	Dress.box(F, "SignBackF57", fCornU, 3.14, 0.18, 2.35, 0.66, 0.18, LOOK_CHARCOAL)
	fitSignCanvas(
		Dress.sign(F, fCornU + 0.08, 3.15, 0.29, 2.10, 0.62, nil, {
			{ text = "비어오크", color = redSign, sy = 0.76, stroke = WHITE, thick = 0.034 },
		}),
		116
	)
	local badgeF57 = Dress.box(
		F,
		"OakBadgeF57",
		fCornU - 1.56,
		3.15,
		0.24,
		0.06,
		0.58,
		0.58,
		{ color = redSign, material = METAL }
	)
	badgeF57.Shape = Enum.PartType.Cylinder
	badgeF57.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	fitSignCanvas(
		Dress.sign(F, fCornU - 1.56, 3.15, 0.29, 0.50, 0.30, nil, {
			{ text = "OAK", color = WHITE, sy = 0.72, thick = 0.02 },
		}),
		92
	)

	glazing(R, -rh + cut + 0.20, rh - 1.10, 0.08, 2.48, 4, INK, rgb(28, 30, 34), true, 0.10, 2.08)
	for rIdx, ru in { -2.35, 2.95 } do
		Dress.box(R, "PubAccentR" .. tostring(rIdx), ru, 0.88, 0.15, 0.95, 1.18, 0.015, {
			color = amberPanel,
		})
		Dress.box(R, "PubFoamR" .. tostring(rIdx), ru, 1.54, 0.155, 0.95, 0.24, 0.015, {
			color = rgb(238, 234, 222),
		})
	end
	fitSignCanvas(
		Dress.sign(R, 0.45, 1.18, 0.21, 2.35, 0.52, nil, {
			{ text = "BEER   OAK", color = WHITE, sy = 0.70, thick = 0.024 },
		}),
		108
	)
	-- 남면·모깎기면 돌출 짙은 파시아 + 붉은 입체 채널글자 '비 어 오 크' + 좌측 'OAK' 엠블럼 + 4구 간판등(전화번호 제외)
	Dress.box(R, "SignBackR57", 0.45, 3.04, 0.18, 7.2, 0.96, 0.18, LOOK_CHARCOAL)
	fitSignCanvas(
		Dress.sign(R, 0.95, 3.06, 0.30, 4.95, 0.86, nil, {
			{ text = "비 어 오 크", color = redSign, sy = 0.80, stroke = WHITE, thick = 0.042 },
		}),
		116
	)
	local badge = Dress.box(
		R,
		"OakBadge57",
		-2.25,
		3.06,
		0.28,
		0.06,
		0.68,
		0.68,
		{ color = redSign, material = METAL }
	)
	badge.Shape = Enum.PartType.Cylinder
	badge.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	fitSignCanvas(
		Dress.sign(R, -2.25, 3.06, 0.33, 0.62, 0.34, nil, {
			{ text = "OAK", color = WHITE, sy = 0.72, thick = 0.02 },
		}),
		92
	)
	local rLamps: { BasePart } = {}
	for i = 0, 3 do
		local lu = -1.6 + i * 1.65
		table.insert(rLamps, Dress.box(R, "L", lu, 3.58, 0.34, 0.04, 0.04, 0.46, LOOK_CHARCOAL))
		table.insert(rLamps, Dress.box(R, "L", lu, 3.54, 0.56, 0.16, 0.07, 0.12, LOOK_CHARCOAL))
	end
	local rLampsU = Dress.weld(rLamps, "SignLampsR57", LOOK_CHARCOAL)
	rLampsU.CanCollide = false
	rLampsU.Parent = R.parent

	Dress.box(sw1F, "SignBackSW57", 0, 3.04, 0.16, sw1F.width, 0.96, 0.16, LOOK_CHARCOAL)
	fitSignCanvas(
		Dress.sign(sw1F, 0, 3.06, 0.27, sw1F.width - 0.10, 0.78, nil, {
			{ text = "비어오크", color = redSign, sy = 0.76, stroke = WHITE, thick = 0.036 },
		}),
		116
	)

	-- 2~3층 연속 청록 리본창 + 원형 코너 곡면 유리 드럼 + 3층 우측 곡선형(bowed) 은색 줄리엣 발코니!
	richWindow(
		F,
		0.75,
		5.15,
		8.65,
		1.62,
		{ frame = CHARCOAL, sash = SILVER, glass = TEAL_GLASS, cols = 5 }
	)
	local glDrum2 = Dress.box(
		F,
		"CornerGlass2F_57",
		h - cut,
		5.15,
		-cut,
		1.62,
		cut * 2 + 0.08,
		cut * 2 + 0.08,
		{ color = TEAL_GLASS, reflect = 0.26 }
	)
	glDrum2.Shape = Enum.PartType.Cylinder
	glDrum2.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	richWindow(
		R,
		cut * 0.5,
		5.15,
		R.width - cut - 1.15,
		1.62,
		{ frame = CHARCOAL, sash = SILVER, glass = TEAL_GLASS, cols = 5 }
	)
	richWindow(
		F,
		0.75,
		8.45,
		8.45,
		1.48,
		{ frame = CHARCOAL, sash = WHITE, glass = TEAL_GLASS, cols = 5 }
	)
	-- 3층 곡선형(bowed 5-segment arc) 은색 발코니 난간 + 곡선 바닥턱(PAIRS2/57 & AUDIT.md L105 실측!)
	local bMid, bHalf, bBase, bH = 2.95, 1.32, 7.62, 0.92
	local bPieces: { BasePart } = {}
	local nSegs = 5
	local function bowPt(t: number): (number, number)
		local ang = -math.pi / 3 + (2 * math.pi / 3) * t
		local px = bMid + bHalf * (math.sin(ang) / math.sin(math.pi / 3))
		local pz = 0.14 + 0.42 * ((math.cos(ang) - 0.5) / 0.5)
		return px, pz
	end
	for s = 0, nSegs - 1 do
		local x0, z0 = bowPt(s / nSegs)
		local x1, z1 = bowPt((s + 1) / nSegs)
		local mx, mz = (x0 + x1) * 0.5, (z0 + z1) * 0.5
		local segLen = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) + 0.03
		local yaw = -math.atan2(z1 - z0, x1 - x0)
		for _, rv in { bBase + 0.04, bBase + bH - 0.03 } do
			local bar = Dress.box(F, "CR", mx, rv, mz, segLen, 0.044, 0.044, LOOK_SILVER)
			bar.CFrame = F.cf * CFrame.new(V(mx, rv, mz) * SPM) * CFrame.Angles(0, yaw, 0)
			table.insert(bPieces, bar)
		end
		local rim = Dress.box(F, "CT", mx, bBase - 0.02, mz, segLen, 0.07, 0.08, LOOK_SILVER)
		rim.CFrame = F.cf * CFrame.new(V(mx, bBase - 0.02, mz) * SPM) * CFrame.Angles(0, yaw, 0)
		table.insert(bPieces, rim)
	end
	table.insert(
		bPieces,
		Dress.box(F, "CB", bMid, bBase - 0.02, 0.24, 2.42, 0.07, 0.22, LOOK_SILVER)
	)
	for p = 0, 10 do
		local px, pz = bowPt(p / 10)
		table.insert(
			bPieces,
			Dress.box(F, "CP", px, bBase + bH * 0.5, pz, 0.024, bH, 0.024, LOOK_SILVER)
		)
	end
	local curvedRail57 = Dress.weld(bPieces, "JulietRail57", LOOK_SILVER)
	curvedRail57.CanCollide = false
	curvedRail57.Parent = F.parent
	local glDrum3 = Dress.box(
		F,
		"CornerGlass3F_57",
		h - cut,
		8.45,
		-cut,
		1.48,
		cut * 2 + 0.08,
		cut * 2 + 0.08,
		{ color = TEAL_GLASS, reflect = 0.26 }
	)
	glDrum3.Shape = Enum.PartType.Cylinder
	glDrum3.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	richWindow(
		R,
		cut * 0.5,
		8.45,
		R.width - cut - 1.35,
		1.48,
		{ frame = CHARCOAL, sash = WHITE, glass = TEAL_GLASS, cols = 4 }
	)

	-- 북면(L) 창호 + 배관·실외기·옥상 설비 + 주소판 57
	for _, lv in { 5.15, 8.45 } do
		richWindow(
			L,
			-2.0,
			lv,
			1.85,
			1.25,
			{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
		)
		richWindow(
			L,
			1.8,
			lv,
			1.85,
			1.25,
			{ frame = CHARCOAL, sash = WHITE, glass = DARK_GLASS, cols = 2 }
		)
	end
	acUnit(L, -3.4, 3.65, 0.04, { bracket = true, hoseDir = 1 })
	mepStack(R, rh - 0.32, 0.0, TOP, { gasU = rh - 0.78, cctvU = -rh + cut + 0.5, cctvV = 2.65 })
	mepStack(L, -L.width * 0.5 + 0.35, 0.0, TOP, {})
	Dress.cutMass(R, "RoofParapet", -rh, rh, TOP, TOP + 0.36, b.W, cut, stone)
	Dress.cutMass(R, "RoofCap", -rh, rh, TOP + 0.36, TOP + 0.50, b.W, cut, LOOK_CHARCOAL)
	roofGear(b, TOP + 0.1, { wallLook = stone, stairU = -h + 1.8, tankU = 2.4, tankD = b.D * 0.58 })
	Dress.plate(F, -4.05, "57")
end

-- =============================================================================
-- 8) 강남1길 88-15 (스터디카페 합격 · Kim & English): 북향 3층 1층 개방 필로티 + 우측 차콜 세로골 금속탑.
-- 실사 대조(PAIRS/88-15 + RwwcZV:172 + yDqQ_C:172 + VCG2y6:172):
--   - 2층 전면 대대적 수정: 실물은 넓은 창이 아니라 솔리드 화강석 벽(자동 600mm 줄눈) + 우측 끝 작은 사각창 1개 +
--     중앙 2단 다크 차콜 간판('초등 중등 영어전문' / 'Kim & English', 전화번호 0건)!
--   - 좌측 기둥 상단 돌출 간판('Kim') + 기둥 내측 안내판 3장 + 필로티 붉은 블록 바닥 위 흰 주차선 2면·카스토퍼·주황 라바콘 1개!
--   - 필로티 안쪽 중회색 화강석 벽 + 4연 유리창('The Premium Study Cafe 합격' w=-3.42 전면 밀착) + 우측 리세스 유리 출입문!
--   - 우측 차콜 금속탑: 용접 세로 입면 줄눈 + 2~3층 큰 코너 유리창 + 굵은 흰 세로 간판 2줄!
-- =============================================================================
Gangnam1North["강남1길 88-15"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(0, 0, -1))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.6
	-- AUDIT.md L200 & PAIRS2/88-15 실측: 어두운 금속 건물 + 전면 +0.14m 돌출 매달린 연회색 화강석 블록 + 다크 명판 글씨 + 붉은 블록 주차장
	local stone: Dress.Look = { color = rgb(154, 158, 162), family = "granite_panel" }
	local darkStone: Dress.Look = { color = rgb(52, 56, 62), family = "slate_stone" }
	local charcoal: Dress.Look = { color = rgb(38, 42, 48), family = "metal_panel" }
	local seamDark: Dress.Look = { color = rgb(26, 30, 36), material = METAL }
	local paver: Dress.Look = { color = rgb(138, 76, 64), family = "paving_block" }
	local signSlate = rgb(52, 54, 60)
	local split = h - 2.75
	local leftMid = (-h + split) * 0.5
	local leftW = split + h

	-- 좌·중앙 2~3층 전방 +0.14m 돌출 매달린 연회색 화강석 블록(자동 600mm 줄눈) + 우측 전고 세로골 다크 금속 탑
	Dress.mass(F, "UpperBody", -h, split, 3.35, TOP, -0.14, b.D, stone)
	local dripStain =
		Dress.box(F, "OverhangStain88", leftMid, 3.48, 0.15, leftW - 0.1, 0.24, 0.015, LOOK_STAIN)
	dripStain.Transparency = 0.54
	dripStain.CastShadow = false
	Dress.mass(F, "CharcoalTower", split, h, 0, TOP + 0.35, -0.35, b.D, charcoal)
	weldedSeams(F, "TowerSeamsF", split + 0.1, h - 0.1, 0.1, TOP + 0.25, 0.365, 0.55, 2.4, seamDark)
	weldedSeams(
		R,
		"TowerSeamsR",
		-R.width * 0.5 + 0.1,
		R.width * 0.5 - 0.1,
		0.1,
		TOP + 0.25,
		0.02,
		0.85,
		2.4,
		seamDark
	)

	-- 1층 개방 필로티: 좌측 전깊이(d=0..3.60) 어두운 석재 벽 + 상단 돌출 'Kim' 간판 + 후퇴 보 + 접지된 붉은 블록 바닥 + 흰 주차선·카스토퍼·라바콘 2기
	Dress.mass(F, "PilotiWallL", -h, -h + 0.68, 0, 3.36, 0, 3.60, darkStone)
	Dress.box(F, "PilotiHeader", leftMid, 3.16, -0.26, leftW, 0.52, 0.56, darkStone)
	fitSignCanvas(
		Dress.sign(F, -h + 0.65, 3.38, 0.22, 1.32, 0.46, rgb(42, 44, 50), {
			{ text = "Kim", color = WHITE, x = 0.26, sy = 0.68, thick = 0.02 },
		}),
		96
	)
	-- 좌측 기둥 안쪽 벽 작은 안내 명판 3장
	for i = 0, 2 do
		Dress.box(
			F,
			"NoticePlaque_" .. tostring(i + 1),
			-h + 0.70,
			1.72,
			-1.15 - i * 0.32,
			0.02,
			0.22,
			0.24,
			{ color = WHITE }
		)
	end
	Dress.box(F, "PilotiFloor", leftMid, 0.03, -1.80, leftW - 0.06, 0.10, 3.60, paver, true)
	Dress.box(F, "PilotiCurb", leftMid, 0.05, -0.04, leftW, 0.14, 0.16, LOOK_CONCRETE_SILL, true)
	-- 필로티 주차 구획선 + 카스토퍼 2개 + 주황/흑백 라바콘 2기(PAIRS2/88-15 실측)
	for _, lu in { -h + 1.05, leftMid - 0.25, split - 1.15 } do
		Dress.box(F, "PilotiParkLine", lu, 0.088, -1.85, 0.09, 0.012, 3.15, { color = WHITE })
	end
	for _, wu in { leftMid - 1.45, leftMid + 0.95 } do
		Dress.box(F, "PilotiWheelStop", wu, 0.13, -3.10, 1.55, 0.10, 0.15, LOOK_CHARCOAL, true)
	end
	local cone = Dress.box(
		F,
		"PilotiCone",
		split - 0.95,
		0.38,
		-1.45,
		0.64,
		0.16,
		0.16,
		{ color = rgb(218, 68, 36), material = Enum.Material.Plastic }
	)
	cone.Shape = Enum.PartType.Cylinder
	cone.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local cone2 = Dress.box(
		F,
		"PilotiConeL",
		-h + 2.35,
		0.32,
		-2.15,
		0.50,
		0.14,
		0.14,
		{ color = rgb(44, 46, 52), material = Enum.Material.Plastic }
	)
	cone2.Shape = Enum.PartType.Cylinder
	cone2.CFrame *= CFrame.Angles(0, 0, math.pi / 2)

	-- 필로티 안쪽 중회색 화강석 로비벽 + 4연 유리창('The Premium Study Cafe 합격') + 우측 리세스 계단실 현관
	Dress.mass(F, "LobbyCore", -h + 0.06, split, 0, 3.35, 3.60, b.D, stone)
	glazing(F, -h + 1.15, split - 1.45, 0.08, 2.52, 4, INK, rgb(28, 32, 36), true, -3.56, 2.08)
	fitSignCanvas(
		Dress.sign(F, (-h + 1.15 + split - 1.45) * 0.5, 1.42, -3.42, 4.25, 0.62, nil, {
			{
				text = "The Premium Study Cafe",
				color = WHITE,
				x = 0.35,
				y = 0.45,
				sy = 0.52,
			},
			{ text = "합 격", color = WHITE, x = 0.80, y = 0.52, sy = 0.78, thick = 0.028 },
		}),
		116
	)
	doorDetail(
		F,
		split - 0.68,
		0.0,
		-3.58,
		1.12,
		2.48,
		{ frame = CHARCOAL, leaf = rgb(34, 38, 42), glazed = true, intercom = true }
	)

	-- 2층: 돌출 화강석 블록(w=+0.14) 정면에 2단 다크 명판('초등 | 중등 | 영어전문' / 'Kim & English', 전화번호 0건!) + 우측 작은 사각창 1개!
	fitSignCanvas(
		framedSign(F, leftMid - 0.45, 5.26, 0.24, 4.45, 0.60, signSlate, {
			{
				text = "초 등  |  중 등  |  영어전문",
				color = WHITE,
				sy = 0.72,
				thick = 0.025,
			},
		}, { frameCol = CHARCOAL }),
		108
	)
	fitSignCanvas(
		framedSign(F, leftMid - 0.45, 4.62, 0.24, 4.45, 0.56, rgb(64, 68, 74), {
			{ text = "Kim & English", color = WHITE, sy = 0.72, thick = 0.02 },
		}, { frameCol = CHARCOAL }),
		108,
		{ noRichText = true }
	)
	richWindow(
		F,
		split - 0.78,
		5.25,
		1.24,
		1.18,
		{ frame = CHARCOAL, glass = DARK_GLASS, cols = 1, w = 0.14 }
	)

	-- 3층: 넓은 3연 창 + 우측 루버 환기창(돌출면 w=0.14 정합)
	richWindow(
		F,
		leftMid - 0.45,
		8.65,
		4.65,
		1.55,
		{ frame = CHARCOAL, sash = SILVER, glass = DARK_GLASS, cols = 3, w = 0.14 }
	)
	Dress.box(F, "VentGrille3F", split - 0.78, 8.65, 0.20, 1.18, 1.48, 0.08, LOOK_CHARCOAL)

	-- 우측 차콜 탑: 2~3층 대형 코너 다크 유리창 + 대형 흰 세로 간판 2줄('스터디카페 합격' / '킴앤잉글리쉬 영어')
	Dress.box(
		F,
		"TowerCornerGlass",
		split + 1.38,
		7.05,
		0.37,
		2.32,
		5.25,
		0.04,
		{ color = rgb(34, 44, 52), reflect = 0.28 }
	)
	fitSignCanvas(
		Dress.sign(F, split + 0.78, 7.05, 0.42, 0.92, 4.85, nil, {
			{ text = "스\n터\n디\n카\n페\n합\n격", color = WHITE, sy = 0.92, thick = 0.028 },
		}),
		184
	)
	fitSignCanvas(
		Dress.sign(F, split + 1.92, 7.05, 0.42, 0.92, 4.85, nil, {
			{
				text = "킴\n앤\n잉\n글\n리\n쉬\n영\n어",
				color = WHITE,
				sy = 0.92,
				thick = 0.028,
			},
		}),
		184
	)

	-- 좌(L)·우(R) 창호 + 배관·실외기·옥상 파라펫·설비 + 주소판 88-15
	for _, lv in { 5.35, 8.65 } do
		richWindow(L, -2.5, lv, 1.95, 1.32, { frame = CHARCOAL, glass = DARK_GLASS, cols = 2 })
		richWindow(L, 2.2, lv, 1.95, 1.32, { frame = CHARCOAL, glass = DARK_GLASS, cols = 2 })
		richWindow(R, -2.2, lv, 1.95, 1.32, { frame = CHARCOAL, glass = DARK_GLASS, cols = 2 })
	end
	acUnit(L, 0.0, 4.15, 0.04, { bracket = true, hoseDir = 1 })
	mepStack(L, -L.width * 0.5 + 0.35, 0.0, TOP, { gasU = -L.width * 0.5 + 0.85 })
	mepStack(R, R.width * 0.5 - 0.35, 0.0, TOP, {})
	Dress.box(F, "ParapetF", leftMid, TOP + 0.22, 0.04, leftW, 0.44, 0.20, stone, true)
	Dress.box(F, "ParapetB", leftMid, TOP + 0.22, -b.D + 0.10, leftW, 0.44, 0.20, stone, true)
	Dress.box(L, "ParapetL", 0, TOP + 0.22, -0.10, L.width - 0.40, 0.44, 0.20, stone, true)
	Dress.box(F, "CopingF", leftMid, TOP + 0.46, 0.04, leftW + 0.08, 0.08, 0.30, LOOK_CHARCOAL)
	Dress.box(
		F,
		"TowerCap",
		(split + h) * 0.5,
		TOP + 0.41,
		-b.D * 0.5 + 0.175,
		h - split + 0.12,
		0.12,
		b.D + 0.42,
		LOOK_CHARCOAL
	)
	roofGear(b, TOP, { wallLook = stone, stairU = split + 1.2, tankU = -2.2, tankD = b.D * 0.62 })
	Dress.plate(F, -h + 0.34, "88-15")
end

-- =============================================================================
-- 9) 강남1길 88-21 (강남분식): 북향 단층 차콜 세로골 금속패널 + 정면 박공 흑색 지붕(실내 snack doorAt=2.5 보존!).
-- 실사 대조(PAIRS/88-21 + VTTPpo:172 + Y84GSj:172 + DO5d25:172):
--   - 박공·외벽 전체 용접 세로골 강판 리브 + 전폭 돌출 흑색 처마 캐노피 띠(v=2.66) + 박공 원형 환기캡 3개!
--   - 좌측 주방 강철문 + 작은 흰 2연 창 + 콘크리트 계단 턱!
--   - 우측 상가 통유리(door=2.5 통과 유지! |doorAt|>=2.4 준수) + w=0.21 전면 시트('강남분식', 깔끔한 노란 메뉴판, 빈 사진카드 3장) +
--     상단 적색 라이트박스('강남분식' + 상단 노랑-빨강 줄무늬 어닝띠, 전화번호·그림 0건)!
--   - 전면 콘크리트 마당 흰 주차 구획선 + 접이식 벤치 아래 종이상자 2개 + 흰 원통 쓰레기통 + 좌·우측 AC/배관/가스계량기!
-- =============================================================================
Gangnam1North["강남1길 88-21"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.5 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 3.35, 1.48
	local darkMetal: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local ribLook: Dress.Look = { color = rgb(24, 26, 30), material = METAL }
	local roofDark: Dress.Look = { color = rgb(32, 34, 38), family = "roof_metal" }
	local redSign = rgb(194, 32, 40)
	local yellowStripe = rgb(242, 206, 56)
	local door = b.doorU or 2.5
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, EAVE, darkMetal)

	-- 1층 실내(ShopFloor) 기준 외벽 + 정면/후면 박공 + 세로골 지붕 + 전폭 돌출 처마 캐노피 띠
	Dress.wall(F, "Front1F", -h - 0.22, h + 0.22, 0, EAVE, 0.18, darkMetal, {
		{ u0 = -1.10, u1 = door - 0.95, v0 = 0.06, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.35, v0 = 0.06, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkMetal)
	for _, f in { L, R, B } do
		Dress.wall(
			f,
			"Side1F",
			-f.width * 0.5 - 0.22,
			f.width * 0.5 + 0.22,
			0,
			EAVE,
			0.24,
			darkMetal
		)
	end
	Dress.gable(F, "GableF", EAVE, b.W + 0.44, RISE, 0.24, darkMetal)
	Dress.gable(B, "GableB", EAVE, b.W + 0.44, RISE, 0.24, darkMetal)
	Dress.pitched(F, b.W + 0.44, b.D + 0.44, EAVE, RISE, 0.36, roofDark, 0.95)
	Dress.box(L, "EaveTrimL", 0, EAVE - 0.04, 0.26, L.width + 0.52, 0.14, 0.06, LOOK_WHITE_METAL)
	Dress.box(R, "EaveTrimR", 0, EAVE - 0.04, 0.26, R.width + 0.52, 0.14, 0.06, LOOK_WHITE_METAL)

	-- 세로골 강판 리브(전면·좌·우 벽 + 박공부) + 전폭 돌출 처마 캐노피(v=2.66, out=0.42m) + 박공 원형 벤트캡 3개
	weldedSeams(F, "FrontRibsLeft", -h - 0.12, -1.22, 0.10, EAVE - 0.06, 0.20, 0.36, nil, ribLook)
	weldedSeams(
		F,
		"FrontRibsUpper",
		-h - 0.12,
		h + 0.12,
		2.75,
		EAVE + 0.65,
		0.20,
		0.38,
		nil,
		ribLook
	)
	weldedSeams(
		R,
		"SideRibsR",
		-R.width * 0.48,
		R.width * 0.48,
		0.10,
		EAVE - 0.06,
		0.26,
		0.44,
		nil,
		ribLook
	)
	weldedSeams(
		L,
		"SideRibsL",
		-L.width * 0.48,
		L.width * 0.48,
		0.10,
		EAVE - 0.06,
		0.26,
		0.44,
		nil,
		ribLook
	)
	Dress.box(F, "FullCanopyLedge", 0, 2.66, 0.34, b.W + 0.48, 0.18, 0.44, LOOK_CHARCOAL)
	for _, vu in { -2.4, -0.4, 1.4 } do
		local vcap = Dress.box(F, "GableVentCap", vu, 3.24, 0.24, 0.08, 0.18, 0.18, LOOK_CHARCOAL)
		vcap.Shape = Enum.PartType.Cylinder
		vcap.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end

	-- 좌측 주방 철제 보조문 + 작은 흰 2연 창 + 좌측 콘크리트 단차 턱(PAIRS/88-21 실측)
	doorDetail(F, -4.65, 0.10, 0.16, 0.96, 2.15, { frame = CHARCOAL, leaf = rgb(34, 36, 40) })
	richWindow(
		F,
		-2.95,
		1.88,
		0.94,
		0.56,
		{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2, w = 0.18, stain = false }
	)
	Dress.box(F, "LeftPorchSlab", -3.45, 0.05, 0.52, 4.6, 0.10, 0.72, LOOK_CONCRETE_SILL, true)

	-- 우측 상가 통유리 + 통과 출입문(door=2.5) + w=0.21 전면 시트('강남분식', 실사 노란 메뉴판, 음식 포스터 4장 — 빈판 0건!)
	glazing(F, -1.10, door - 0.95, 0.06, 2.48, 2, INK, DARK_GLASS, false, 0.10, 2.08)
	glazing(F, door + 0.95, h - 0.35, 0.06, 2.48, 2, INK, DARK_GLASS, false, 0.10, 2.08)
	walkableShopDoorTrim(F, door, INK, rgb(34, 118, 62), 0.12)
	fitSignCanvas(
		Dress.sign(F, -0.42, 1.66, 0.21, 0.78, 0.52, redSign, {
			{ text = "강남분식", color = WHITE, sy = 0.68, thick = 0.022 },
		}),
		96
	)
	-- Level-L 실측 노란 메뉴 포스터(빈 노란판 0건! 전화번호·가격 제외)
	fitSignCanvas(
		Dress.sign(F, 0.58, 1.62, 0.21, 0.64, 0.92, yellowStripe, {
			{ text = "강남분식", color = redSign, y = 0.14, sy = 0.20, thick = 0.02 },
			{
				text = "떡볶이 · 순대\n김밥 · 튀김\n오뎅 · 라면",
				color = INK,
				y = 0.60,
				sy = 0.62,
			},
		}, { lit = false }),
		136
	)
	-- 우측 유리 메뉴 포스터 4장(2×2, 빈 베이지판 0건!)
	local posters88 = {
		{ 3.92, 1.72, "떡볶이", rgb(208, 68, 42), WHITE },
		{ 4.62, 1.72, "순 대", rgb(156, 72, 48), WHITE },
		{ 3.92, 1.24, "튀 김", rgb(224, 174, 52), INK },
		{ 4.62, 1.24, "김 밥", rgb(64, 118, 62), WHITE },
	}
	for _, ps in posters88 do
		fitSignCanvas(
			Dress.sign(F, ps[1], ps[2], 0.21, 0.58, 0.40, ps[4], {
				{ text = ps[3], color = ps[5], sy = 0.66, thick = 0.02 },
			}, { lit = false }),
			96
		)
	end

	-- 우측 상단 빨간 라이트박스 간판('강남분식' + 용접 노랑·빨강 어닝띠 2파트 + 용접 아이콘 2파트!)
	fitSignCanvas(
		framedSign(F, 3.45, 3.38, 0.32, 3.40, 1.18, redSign, {
			{
				text = "강남분식",
				color = WHITE,
				stroke = INK,
				y = 0.66,
				sy = 0.52,
				thick = 0.032,
			},
		}, { frameCol = WHITE, lamps = 2 }),
		132
	)
	local scYelP: { BasePart } = {}
	local scRedP: { BasePart } = {}
	for i = 0, 7 do
		local su = 1.96 + i * 0.42
		if i % 2 == 0 then
			table.insert(
				scYelP,
				Dress.box(F, "SY", su, 3.86, 0.39, 0.38, 0.18, 0.02, { color = yellowStripe })
			)
		else
			table.insert(
				scRedP,
				Dress.box(F, "SR", su, 3.86, 0.39, 0.38, 0.18, 0.02, { color = redSign })
			)
		end
	end
	local scYelU = Dress.weld(scYelP, "SignScallopsYellow", { color = yellowStripe })
	scYelU.CanCollide = false
	scYelU.Parent = F.parent
	local scRedU = Dress.weld(scRedP, "SignScallopsRed", { color = redSign })
	scRedU.CanCollide = false
	scRedU.Parent = F.parent
	local icCreamP: { BasePart } = {}
	local icAmberP: { BasePart } = {}
	local creamIconCol = rgb(242, 232, 208)
	local amberIconCol = rgb(236, 176, 62)
	for i = 0, 3 do
		if i % 2 == 0 then
			table.insert(
				icCreamP,
				Dress.box(
					F,
					"IC",
					2.55 + i * 0.56,
					3.64,
					0.39,
					0.38,
					0.20,
					0.016,
					{ color = creamIconCol }
				)
			)
		else
			table.insert(
				icAmberP,
				Dress.box(
					F,
					"IA",
					2.55 + i * 0.56,
					3.64,
					0.39,
					0.38,
					0.20,
					0.016,
					{ color = amberIconCol }
				)
			)
		end
	end
	local icCreamU = Dress.weld(icCreamP, "SignIconsCream", { color = creamIconCol })
	icCreamU.CanCollide = false
	icCreamU.Parent = F.parent
	local icAmberU = Dress.weld(icAmberP, "SignIconsAmber", { color = amberIconCol })
	icAmberU.CanCollide = false
	icAmberU.Parent = F.parent

	-- 전면 마당 실측 소품(door=2.5 완전 이격!): 스테인리스 벤치 + 아래 박스 2개 + 흰 쓰레기통 + 콘크리트 앞마당 + 흰 주차구획선 + 서측 자갈 주차 마당 & 흰 세단!
	local benchU = h - 1.15
	Dress.box(F, "FrontBenchTop", benchU, 0.44, 0.46, 1.32, 0.05, 0.42, LOOK_SILVER, true)
	for _, lx in { -0.54, 0.54 } do
		Dress.box(F, "FrontBenchLeg", benchU + lx, 0.22, 0.46, 0.04, 0.42, 0.38, LOOK_SILVER)
	end
	Dress.box(
		F,
		"SupplyBox1",
		benchU - 0.18,
		0.16,
		0.46,
		0.42,
		0.28,
		0.32,
		{ color = rgb(166, 128, 86), material = Enum.Material.Cardboard }
	)
	Dress.box(
		F,
		"SupplyBox2",
		benchU + 0.26,
		0.14,
		0.46,
		0.34,
		0.24,
		0.30,
		{ color = rgb(156, 118, 78), material = Enum.Material.Cardboard }
	)
	local bin = Dress.box(
		F,
		"FrontWhiteBin",
		h - 0.22,
		0.28,
		0.46,
		0.52,
		0.34,
		0.34,
		LOOK_WHITE_METAL,
		true
	)
	bin.Shape = Enum.PartType.Cylinder
	bin.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	-- 전면 콘크리트 마당 + 흰 주차 구획선 + 우측(서측 +u) 자갈 주차장 & 흰 세단(PAIRS2/88-21 & AUDIT.md L200 실측!)
	Dress.box(F, "FrontConcreteApron88", 1.85, -0.01, 1.85, 5.4, 0.04, 2.85, {
		color = rgb(154, 152, 146),
		family = "concrete_warm",
	})
	Dress.box(F, "YardParkLineF", 1.85, 0.015, 3.15, 4.45, 0.015, 0.10, { color = WHITE })
	Dress.box(F, "YardParkLineL", -0.35, 0.015, 1.85, 0.10, 0.015, 2.65, { color = WHITE })
	Dress.box(F, "YardParkLineR", 4.05, 0.015, 1.85, 0.10, 0.015, 2.65, { color = WHITE })
	Dress.box(F, "GravelLot88_21", h + 2.25, 0.01, -4.2, 4.20, 0.06, 10.6, {
		color = rgb(142, 134, 118),
		material = Enum.Material.Pebble,
	})
	if Vehicles.hasMesh("sedan", 3) then
		local carCF88 = F.cf
			* CFrame.new(V(h + 2.35, 0.04, -2.8) * SPM)
			* CFrame.Angles(0, math.pi, 0)
		local gravelCar = Vehicles.parkedVehicle("sedan", 1468, carCF88, F.parent, 3)
		gravelCar.Name = "GravelLotCar88_21"
	end

	-- 서측면(R — DO5d25:172)·동측면(L — Y84GSj:172)·후면(B) 창호 + AC + 배관 + 주소판 88-21
	richWindow(
		R,
		-2.1,
		1.88,
		1.55,
		1.08,
		{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2, w = 0.22 }
	)
	richWindow(
		R,
		1.9,
		1.88,
		1.55,
		1.08,
		{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2, w = 0.22 }
	)
	acUnit(R, 0.0, 0.0, 0.24, { brickFeet = true, hoseDir = 1 })
	mepStack(
		R,
		R.width * 0.5 - 0.35,
		0.0,
		EAVE,
		{ pipeCol = CHARCOAL, gasU = -3.8, ventU = -0.2, ventV = 2.65 }
	)
	acUnit(L, 1.8, 0.0, 0.24, { brickFeet = true, hoseDir = -1 })
	mepStack(
		L,
		-L.width * 0.5 + 0.35,
		0.0,
		EAVE,
		{ pipeCol = CHARCOAL, gasU = -1.2, cableU = -0.4 }
	)
	Dress.plate(F, h - 0.14, "88-21")
end

-- =============================================================================
-- 10) 강남1길 121-5 (미랜 Green Store): 강남7길 모서리 2층 연회색 가로띠 타일 + 1층 남측 노출콘크리트 차고/대문.
-- 실사 대조(PAIRS/121-5 + 06h_eO:262 + myscE3:262 + OW7Jjf:172 + Zlc_LH:262):
--   - 1층 차고/대문 외벽: 타일 -> 거친 노출 콘크리트(painted_concrete) + 뒤쪽 경사 청회색 차고지붕!
--   - 차고 셔터: 단색 판 -> 용접 주름 셔터 + 파랑·노랑 가로 줄무늬 + 앞 화분 6개(placeShrub pot_plant)!
--   - 검정 대문: 단색 사각형 -> 이중 문틀 + 상·하단 용접 은색 장식 필리그리 격자 + 쌍 크롬 손잡이 + 좌측 우편함/인터폰 + 상부 매립 AC!
--   - 우측 실외기: 빈 흰 상자 -> 빨간 벽돌 2개 받침 + 검은 팬 그릴 + 드레인 호스!
--   - 북동 코너 '미랜 Green Store': 흰 프레임 연두 간판(전화·로고 0건) + 원형 코너 돌출간판 + 노랑-연두 줄무늬 어닝 + 화분 3개!
--   - 북면(강남7길, R): 흰 철제 쪽문(손잡이/잠금장치) + 노란 가스배관 보호박스 + 가스관 + 빗물 얼룩 창호!
-- =============================================================================
Gangnam1North["강남1길 121-5"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(1, 0, 0))
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h, rh, TOP = b.W / 2, R.width / 2, 7.05
	local tileLight: Dress.Look = { color = rgb(156, 158, 162), family = "tile_large" }
	local tileBand: Dress.Look = { color = rgb(116, 114, 112), family = "painted_concrete" }
	local concreteWall: Dress.Look = { color = rgb(138, 136, 132), family = "painted_concrete" }
	local greenSign = rgb(122, 168, 62)
	local gateBlack: Dress.Look = { color = rgb(30, 32, 36), material = METAL }
	local garageSplit = -h + 2.75
	local mainSpan = h - garageSplit
	local mainMidF = (garageSplit + h) * 0.5

	-- 본체(2층 타일) + 남측 1층 노출 콘크리트 차고 + 경사 청회색 차고지붕(PAIRS/121-5 실측!)
	Dress.mass(F, "BodyMain", garageSplit, h, 0, TOP, 0, b.D, tileLight)
	Dress.mass(F, "Garage1F", -h, garageSplit, 0, 2.95, 0, b.D, concreteWall)
	local gRoof = Dress.box(
		F,
		"GarageSlopedRoof",
		(-h + garageSplit) * 0.5,
		3.12,
		-b.D * 0.48,
		garageSplit + h - 0.12,
		0.12,
		b.D - 0.2,
		{
			color = rgb(66, 86, 108),
			family = "roof_metal",
		}
	)
	gRoof.CFrame *= CFrame.Angles(0, 0, math.rad(-7))
	-- 대문 구역 1층 낡은 콘크리트 포털 프레임(PAIRS2/121-5 실측)
	Dress.box(F, "GateConcretePortal", -2.35, 1.38, 0.05, 2.38, 2.76, 0.10, concreteWall)
	-- 특징적인 진회색 가로 띠(painted_concrete — granite_panel 수동 줄눈 0건!)
	for _, bv in { 2.65, 3.60, 5.55, 6.82 } do
		Dress.box(F, "TileBandF", mainMidF, bv, 0.03, mainSpan + 0.04, 0.22, 0.06, tileBand)
		Dress.box(R, "TileBandR", 0, bv, 0.03, R.width + 0.04, 0.22, 0.06, tileBand)
		Dress.box(B, "TileBandB", -mainMidF, bv, 0.03, mainSpan + 0.04, 0.22, 0.06, tileBand)
	end

	-- 동면(강남1길, F): 주름 롤러 셔터(빨강·파랑·노랑 가로줄!) + 앞 화분 9개(AUDIT.md L200 실측!)
	shutterAssembly(F, (-h + garageSplit) * 0.5, 0.06, 0.06, 2.15, 2.36, {
		color = rgb(190, 186, 176),
		stripes = {
			{ frac = 0.14, col = rgb(216, 186, 44) },
			{ frac = 0.26, col = rgb(52, 92, 148) },
			{ frac = 0.52, col = rgb(216, 186, 44) },
			{ frac = 0.64, col = rgb(52, 92, 148) },
			{ frac = 0.90, col = rgb(168, 52, 46) },
		},
	})
	local potCols = {
		rgb(194, 196, 194),
		rgb(36, 98, 148),
		rgb(48, 112, 158),
		rgb(202, 204, 200),
		rgb(154, 62, 48),
		rgb(198, 200, 196),
		rgb(122, 58, 46),
		rgb(138, 134, 128),
		rgb(112, 108, 102),
	}
	for i = 0, 8 do
		pottedPlant(
			F,
			-h + 0.20 + i * 0.295,
			0.0,
			0.28,
			potCols[i + 1],
			"pot_plant",
			rgb(66, 108, 48),
			0.74
		)
	end

	-- 검정 장식 이중 철제 대문(용접 금빛 장식 부조 격자 + 쌍 크롬 손잡이 + 좌측 우편함/인터폰 + 상단 매립 AC + 우측 벽돌발 AC)
	local goldRelief: Dress.Look = { color = rgb(184, 156, 98), material = METAL }
	Dress.box(F, "GateFrame", -2.35, 1.24, 0.10, 1.98, 2.34, 0.07, gateBlack)
	Dress.box(F, "GateCenterSeam", -2.35, 1.24, 0.14, 0.036, 2.30, 0.025, goldRelief)
	local filP: { BasePart } = {}
	for _, sx in { -0.48, 0.48 } do
		for _, sv in { 0.65, 1.78 } do
			local cx = -2.35 + sx
			table.insert(
				filP,
				Dress.box(F, "G", cx, sv + 0.28, 0.145, 0.64, 0.032, 0.022, goldRelief)
			)
			table.insert(
				filP,
				Dress.box(F, "G", cx, sv - 0.28, 0.145, 0.64, 0.032, 0.022, goldRelief)
			)
			table.insert(
				filP,
				Dress.box(F, "G", cx - 0.30, sv, 0.145, 0.032, 0.58, 0.022, goldRelief)
			)
			table.insert(
				filP,
				Dress.box(F, "G", cx + 0.30, sv, 0.145, 0.032, 0.58, 0.022, goldRelief)
			)
			table.insert(filP, Dress.box(F, "G", cx, sv, 0.145, 0.58, 0.026, 0.02, goldRelief))
			table.insert(filP, Dress.box(F, "G", cx, sv, 0.145, 0.026, 0.52, 0.02, goldRelief))
			table.insert(
				filP,
				Dress.box(F, "G", cx - 0.15, sv, 0.145, 0.022, 0.52, 0.02, goldRelief)
			)
			table.insert(
				filP,
				Dress.box(F, "G", cx + 0.15, sv, 0.145, 0.022, 0.52, 0.02, goldRelief)
			)
			-- 금빛 대각 장식 문양(PAIRS2/121-5 부조 질감)
			for _, ang in { math.rad(38), math.rad(-38) } do
				local diag = Dress.box(F, "GD", cx, sv, 0.145, 0.62, 0.022, 0.018, goldRelief)
				diag.CFrame *= CFrame.Angles(0, 0, ang)
				table.insert(filP, diag)
			end
		end
		Dress.box(F, "GateHandle", -2.35 + sx * 0.24, 1.05, 0.16, 0.035, 0.44, 0.04, LOOK_SILVER)
	end
	local filU = Dress.weld(filP, "GateFiligree", goldRelief)
	filU.CanCollide = false
	filU.Parent = F.parent
	Dress.box(F, "GateStep", -2.35, 0.04, 0.24, 2.15, 0.14, 0.38, LOOK_CONCRETE_SILL, true)
	Dress.box(F, "GateMailbox", -3.42, 1.62, 0.14, 0.24, 0.30, 0.10, LOOK_SILVER)
	Dress.box(F, "GateIntercom", -3.42, 1.24, 0.13, 0.14, 0.20, 0.05, LOOK_CHARCOAL)
	acUnit(F, -2.35, 2.86, -0.18, { hoseDir = 1 }) -- 대문 위 처마 매립 실외기
	acUnit(F, -0.35, 0.0, 0.12, { brickFeet = true, hoseDir = -1 }) -- 우측 빨간 벽돌 받침 실외기
	Dress.plate(F, -1.16, "121-5")

	-- 북동 코너 '미랜 Green Store' 쇼윈도 + 흰 프레임 감싸기 연두 간판 + 잎 장식 + 코너 원형 돌출간판 + 노랑-연두 줄무늬 어닝(전화·로고 0건)
	glazing(F, 0.15, h - 0.35, 0.08, 2.48, 3, INK, DARK_GLASS, true, 0.10, 2.04)
	Dress.box(F, "ShopHandle121", 2.15, 1.05, 0.16, 0.032, 0.44, 0.045, LOOK_SILVER)
	fitSignCanvas(
		framedSign(F, 3.05, 3.12, 0.22, 6.2, 0.94, greenSign, {
			{
				text = "친환경 음식물 처리기",
				color = rgb(44, 68, 28),
				x = 0.56,
				y = 0.22,
				sy = 0.20,
			},
			{
				text = "미랜 Green Store",
				color = WHITE,
				x = 0.56,
				y = 0.62,
				sy = 0.62,
				thick = 0.028,
			},
		}, { frameCol = WHITE, lamps = 2 }),
		124
	)
	-- 좌측 기하학 잎사귀 장식(용접 1파트, 무상표)
	local leafCol121 = rgb(164, 206, 98)
	local leafP121: { BasePart } = {}
	for _, ang in { math.rad(28), math.rad(-28) } do
		local lf = Dress.box(F, "L", 0.52, 3.12, 0.285, 0.22, 0.54, 0.016, { color = leafCol121 })
		lf.CFrame *= CFrame.Angles(0, 0, ang)
		table.insert(leafP121, lf)
	end
	local leafU121 = Dress.weld(leafP121, "LeafOrn121", { color = leafCol121 })
	leafU121.CanCollide = false
	leafU121.Parent = F.parent
	-- 코너 원형 흰 돌출간판(myscE3:262 실측)
	fitSignCanvas(
		Dress.blade(R, -rh + 0.14, 2.38, 0.44, 0.44, WHITE, {
			{ text = "미랜", color = greenSign, sy = 0.64 },
		}),
		96
	)
	glazing(R, -rh + 0.35, -1.65, 0.08, 2.48, 2, INK, DARK_GLASS, true, 0.10, 2.04)
	ribbedAwning(R, -3.9, 2.68, 4.45, 0.66, 0.28, rgb(218, 210, 52), greenSign, 8)
	fitSignCanvas(
		framedSign(R, -3.9, 3.12, 0.22, 4.6, 0.94, greenSign, {
			{ text = "미랜 Green Store", color = WHITE, sy = 0.64, thick = 0.025 },
		}, { frameCol = WHITE }),
		116
	)
	for i = 0, 2 do
		pottedPlant(
			R,
			-rh + 0.55 + i * 0.62,
			0.0,
			0.36,
			rgb(146, 78, 54),
			"pot_plant",
			rgb(64, 106, 46),
			0.92
		)
	end

	-- 북면(강남7길, R — OW7Jjf:172 실측): 콘크리트 기단 + 1층 창 + 흰 철제 쪽문 + 노란 가스관 보호박스 + 가스관 + 2층 창 3개
	Dress.box(R, "NorthBaseCurb", 1.2, 0.18, 0.04, R.width - 2.4, 0.36, 0.08, concreteWall)
	richWindow(
		R,
		-0.15,
		1.38,
		1.22,
		1.08,
		{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	doorDetail(R, 1.85, 0.0, 0.06, 0.96, 2.08, { frame = SILVER, leaf = WHITE })
	Dress.box(R, "YellowGasGuard", 4.55, 0.48, 0.16, 0.38, 0.92, 0.28, LOOK_GAS_YELLOW, true)
	mepStack(R, rh - 0.32, 0.0, TOP, { gasU = 4.55, cableU = 3.25 })
	for _, ru in { -3.8, -0.15, 2.25 } do
		richWindow(
			R,
			ru,
			5.02,
			1.68,
			1.38,
			{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2 }
		)
	end

	-- 동면(F) 2층 창 2개 + 배관 + 옥상 파라펫·코핑·설비
	richWindow(
		F,
		-1.75,
		5.02,
		1.98,
		1.46,
		{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	richWindow(
		F,
		3.15,
		5.02,
		2.02,
		1.46,
		{ frame = WHITE, sash = WHITE, glass = DARK_GLASS, cols = 2 }
	)
	mepStack(F, garageSplit + 0.12, 0.0, TOP, { pipeCol = SILVER, cctvU = 0.05, cctvV = 2.88 })

	local cope: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
	Dress.box(F, "ParapetF", mainMidF, TOP + 0.20, -0.10, mainSpan, 0.40, 0.20, tileLight, true)
	Dress.box(
		F,
		"ParapetB",
		mainMidF,
		TOP + 0.20,
		-b.D + 0.10,
		mainSpan,
		0.40,
		0.20,
		tileLight,
		true
	)
	Dress.box(R, "ParapetR", 0, TOP + 0.20, -0.10, R.width - 0.40, 0.40, 0.20, tileLight, true)
	Dress.box(
		F,
		"ParapetS",
		garageSplit + 0.10,
		TOP + 0.20,
		-b.D * 0.5,
		0.20,
		0.40,
		b.D - 0.40,
		tileLight,
		true
	)
	Dress.box(F, "CopingF", mainMidF, TOP + 0.44, -0.10, mainSpan + 0.08, 0.08, 0.30, cope)
	Dress.box(F, "CopingB", mainMidF, TOP + 0.44, -b.D + 0.10, mainSpan + 0.08, 0.08, 0.30, cope)
	Dress.box(R, "CopingR", 0, TOP + 0.44, -0.10, R.width + 0.08, 0.08, 0.30, cope)
	Dress.box(
		F,
		"CopingS",
		garageSplit + 0.10,
		TOP + 0.44,
		-b.D * 0.5,
		0.30,
		0.08,
		b.D + 0.08,
		cope
	)
	Dress.box(
		F,
		"GarageCoping",
		(-h + garageSplit) * 0.5,
		3.00,
		-b.D * 0.5,
		garageSplit + h + 0.08,
		0.12,
		b.D + 0.08,
		concreteWall
	)
	roofGear(b, TOP, { wallLook = tileLight, stairU = -0.8, tankU = 2.8, tankD = b.D * 0.60 })
end

return Gangnam1North
