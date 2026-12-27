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
local WOOD = Enum.Material.WoodPlanks
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

local Gangnam2 = {}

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
		noRichText: boolean?,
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
	fitSignCanvas(p, su, sv, labels, opts and opts.canvasH, opts and opts.noRichText)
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
	gridWindow = gridWindow,
	verticalSeams = verticalSeams,
	WOOD = WOOD,
}

-- 1. 강남2길 10 (ShopFloor 보존 door=6.2, fl=1 보정!): 2층 촘촘한 흑색 세로 스탠딩심 홀 + 1.30m 대형 파란 '변호사 안형진 법률사무소' + 4m 폭 녹색 유리창·안내 포스터 + 조약돌 기단.
-- 근거: p9IgjB6KkO2ACqy9fPAhkg(173°), XBRhADjHC2N10GL67xdUhQ(173°·263°), Dsz6cMBXs7rQkGun_kscKw(173°), PAIRS2/Gangnam2__강남2길_10.jpg
Gangnam2["강남2길 10"] = function(model: Model)
	ensureFullBody(model)
	local panel: Dress.Look = { color = rgb(42, 46, 52), family = "metal_panel" }
	local seamLook: Dress.Look = { color = rgb(28, 32, 38), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 6.2, 3.4, panel)
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 6.55

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, panel)
	Dress.parapet(b, TOP, 0.38, panel, rgb(76, 80, 86))
	-- 0.42m 촘촘한 세로 스탠딩심 리브(전면 F + 측면 L/R)
	verticalSeams(F, -h + 0.22, h - 0.22, 2.75, TOP + 0.32, 0.42, seamLook)
	verticalSeams(L, -L.width * 0.48, L.width * 0.48, 2.75, TOP + 0.32, 0.48, seamLook)
	verticalSeams(R, -R.width * 0.48, R.width * 0.48, 2.75, TOP + 0.32, 0.48, seamLook)

	-- 1층 4m 폭 짙은 녹색 유리 베이 + 은회색 슬림 알루미늄 프레임(door=6.2 개방 보존!) + 조약돌 기단(door ±1.05 회피!)
	local silverFrame = rgb(148, 152, 156)
	local greenGlass = rgb(38, 68, 62)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.45,
		h - 0.45,
		0.24,
		2.62,
		panel,
		silverFrame,
		greenGlass
	)
	local plinthLook: Dress.Look = { color = rgb(64, 66, 68), family = "slate_stone" }
	if door - 1.05 > -h + 0.1 then
		local pw = (door - 1.05) - -h
		Dress.box(F, "RubblePlinthL10", -h + pw * 0.5, 0.12, 0.16, pw, 0.24, 0.08, plinthLook)
	end
	if h - (door + 1.05) > 0.1 then
		local pw = h - (door + 1.05)
		Dress.box(
			F,
			"RubblePlinthR10",
			door + 1.05 + pw * 0.5,
			0.12,
			0.16,
			pw,
			0.24,
			0.08,
			plinthLook
		)
	end
	-- 좌측 사무실 출입문(비통과) + 우측 통과 출입문(door=6.2)
	doorDetail(F, -6.8, {
		width = 1.65,
		height = 2.38,
		wOff = 0.17,
		frameCol = silverFrame,
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	doorDetail(F, door, {
		width = 1.85,
		height = 2.46,
		wOff = 0.15,
		frameCol = silverFrame,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- 우측 베이 백색·네이비 법률사무소 안내 포스터 띠(door=6.2 ±1.05 완전 회피, 전화번호·로고 제외!)
	for _, pSpec in
		{
			{
				u = 1.05,
				top = "대한변호사협회",
				mid = "우수변호사",
				bot = "변호사 안형진",
			},
			{
				u = 3.15,
				top = "형사 · 민사",
				mid = "변호사 안형진",
				bot = "법률사무소",
			},
		}
	do
		windowSticker(F, pSpec.u, 1.38, 0.195, 1.82, 0.68, rgb(236, 238, 240), {
			{ text = pSpec.top, color = rgb(52, 60, 74), y = 0.24, sy = 0.22 },
			{ text = pSpec.mid, color = rgb(28, 42, 78), y = 0.64, sy = 0.44, thick = 0.02 },
		}, { lit = false, canvasH = 128 })
		windowSticker(F, pSpec.u, 0.92, 0.195, 1.82, 0.24, rgb(24, 48, 102), {
			{ text = pSpec.bot, color = WHITE, sy = 0.76 },
		}, { lit = false, canvasH = 104 })
	end

	-- 1.30m 높이 대형 파란 간판('변호사 안형진 법률사무소', w=0..0.24 밀착, 70~75% 글자 높이, 전화·팩스 제외!)
	local s0, s1 = -0.25, h - 0.25
	signBox(F, (s0 + s1) * 0.5, 3.45, 0.12, s1 - s0, 1.3, rgb(30, 82, 158), rgb(38, 102, 186), {
		{
			text = '변호사 <font color="#F4D23C">안형진</font> 법률사무소',
			color = WHITE,
			sy = 0.78,
			thick = 0.04,
		},
	}, { depth = 0.24, canvasH = 136 })
	Dress.box(F, "SmallNameplate10", -h + 0.22, 1.65, 0.155, 0.34, 0.38, 0.03, {
		color = rgb(164, 168, 174),
		material = METAL,
	}, false)
	flushPlate(F, -h + 0.26, 0.14, "10", 2.15)
	downpipe(L, L.width * 0.5 - 0.25, 3.4, rgb(56, 60, 66), { wOff = 0.12 })
	downpipe(L, L.width * 0.5 - 0.25, TOP, rgb(56, 60, 66), { wOff = 0.0, vBot = 3.55 })
	downpipe(R, -R.width * 0.5 + 0.25, 3.4, rgb(56, 60, 66), { wOff = 0.12 })
	downpipe(R, -R.width * 0.5 + 0.25, TOP, rgb(56, 60, 66), { wOff = 0.0, vBot = 3.55 })
end

-- 2. 강남2길 14 (ShopFloor 보존 door=-3.1!): 크림 가로 클랩보드 목재 박공 상가 + 돌출 어두운 처마 + 벽면 직접 붉은 3D '태양광·LED·전문기업' + 곡면 청록 캐노피 + 차 테이블·테라코타 화분(Gangnam2Street Shop14Apron 중복 금지!).
-- 근거: Dkkot4DBA_qdHI0v-9Pnpg(173°), XBRhADjHC2N10GL67xdUhQ(173°), PAIRS2/Gangnam2__강남2길_14.jpg
Gangnam2["강남2길 14"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(228, 218, 192), family = "painted_concrete" }
	local roofMetal: Dress.Look = { color = rgb(54, 60, 66), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, -3.1, 3.4, siding)
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP, RISE = b.W / 2, 3.4, 1.45

	-- 어두운 금속 박공 지붕(전면 0.40m 돌출!) + 박공 삼각벽 + 경사 박공 보드(bargeboards) + 크림 가로 랩사이딩 줄눈!
	Dress.pitched(F, b.W, b.D, TOP, RISE, 0.4, roofMetal)
	Dress.gable(F, "FrontGable", TOP, b.W, RISE, 0.16, siding)
	Dress.gable(b.back, "BackGable", TOP, b.W, RISE, 0.16, siding)
	local gAng = math.atan2(RISE, h)
	local gLen = math.sqrt((h + 0.36) ^ 2 + RISE ^ 2)
	local bargePieces: { BasePart } = {}
	for _, sSign in { -1, 1 } do
		local br = Dress.box(F, "Barge14", 0, 0, 0, gLen, 0.14, 0.16, roofMetal)
		br.CFrame = F.cf
			* CFrame.new(Vector3.new(sSign * h * 0.5, TOP + RISE * 0.5 + 0.04, 0.34) * SPM)
			* CFrame.Angles(0, 0, -sSign * gAng)
		table.insert(bargePieces, br)
	end
	safeWeld(F, bargePieces, "GableBarge14", roofMetal, false, true)
	-- 크림 가로 클랩보드 줄눈(전면 상·하 + 측면)
	wallJoints(
		F,
		-h + 0.08,
		h - 0.08,
		2.52,
		TOP - 0.06,
		0.2,
		0,
		rgb(186, 174, 148),
		0.15,
		{ noVert = true }
	)
	wallJoints(F, -0.45, h - 0.08, 0.2, 0.85, 0.2, 0, rgb(186, 174, 148), 0.15, { noVert = true })
	wallJoints(
		L,
		-L.width * 0.48,
		L.width * 0.48,
		0.2,
		TOP - 0.1,
		0.22,
		0,
		rgb(186, 174, 148),
		0.13,
		{ noVert = true }
	)
	wallJoints(
		R,
		-R.width * 0.48,
		R.width * 0.48,
		0.2,
		TOP - 0.1,
		0.22,
		0,
		rgb(186, 174, 148),
		0.13,
		{ noVert = true }
	)

	-- 우측 넓은 쇼윈도 + 좌측 통과 출입문(door=-3.1 보존!)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-0.45,
		h - 0.65,
		0.85,
		2.42,
		siding,
		INK,
		rgb(36, 46, 52)
	)
	local doorMid = door
	if not hasShop then
		glazing(F, doorMid - 0.85, doorMid + 0.85, 0.04, 2.38, 2, INK, rgb(42, 52, 56), true)
	end
	doorDetail(F, doorMid, {
		width = 1.85,
		height = 2.44,
		wOff = 0.15,
		frameCol = INK,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- 좌측 출입문 위 3분할 곡면 아치 청록 캐노피(양 기둥 door ±1.42m → ±1.35m 통행로 완전 회피!)
	local tealCanopy: Dress.Look = { color = rgb(42, 116, 110), material = METAL }
	local tealTrim: Dress.Look = { color = rgb(228, 234, 232), material = METAL }
	local canPieces: { BasePart } = {}
	local canW = 2.88
	for sIdx = 1, 3 do
		local a0 = (sIdx - 1) * (math.pi * 0.5) / 3
		local a1 = sIdx * (math.pi * 0.5) / 3
		local am = (a0 + a1) * 0.5
		local r = 0.72
		local chord = 2 * r * math.sin((a1 - a0) * 0.5) + 0.04
		local seg = Dress.box(F, "CanSeg14", 0, 0, 0, canW, chord, 0.045, tealCanopy)
		seg.CFrame = F.cf
			* CFrame.new(
				Vector3.new(doorMid, 2.42 + r * math.sin(am), 0.14 + r * math.cos(am)) * SPM
			)
			* CFrame.Angles(-am, 0, 0)
		table.insert(canPieces, seg)
	end
	for _, sSign in { -1, 1 } do
		table.insert(
			canPieces,
			Dress.box(
				F,
				"CanPost14",
				doorMid + sSign * 1.42,
				1.24,
				0.78,
				0.065,
				2.48,
				0.065,
				tealCanopy
			)
		)
	end
	safeWeld(F, canPieces, "CurvedTealCanopy14", tealCanopy, false, true)
	Dress.box(F, "CanTrim14", doorMid, 2.44, 0.87, canW + 0.04, 0.06, 0.04, tealTrim, false)
	flushPlate(F, doorMid + 1.56, 0.14, "14", 1.95)

	-- 우측 창 상단 벽면 직접 부착 대형 붉은 3D 글자 '태양광·LED·전문기업'(배경판 없음!) + 투광등 폴
	local ledSign = Dress.sign(F, 2.25, 2.88, 0.18, 5.35, 0.68, nil, {
		{
			text = "태양광·LED·전문기업",
			color = rgb(154, 34, 32),
			stroke = WHITE,
			sy = 0.8,
			thick = 0.036,
		},
	}, { lit = true })
	fitSignCanvas(
		ledSign,
		5.35,
		0.68,
		{ { text = "태양광·LED·전문기업", color = rgb(154, 34, 32), sy = 0.8 } },
		128
	)
	wallUtils(F, { wOff = 0.14, lamps = { { u = -0.35, v = 3.22 } } })

	-- Shop14Apron(Gangnam2Street top=0.32m) 위 테라코타 대형 화분 2개 + 야외 목재 차 테이블 2세트 + 우측 조경석(door=-3.1 회피, CanCollide=false!)
	local apronFace14: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0.32 * SPM, 0),
		width = b.W,
		parent = F.parent,
	}
	streetProps(apronFace14, {
		pots = {
			{
				u = -1.25,
				w = 0.65,
				potCol = rgb(138, 76, 52),
				leafCol = rgb(46, 86, 38),
				size = 0.92,
			},
			{
				u = 4.65,
				w = 0.65,
				potCol = rgb(138, 76, 52),
				leafCol = rgb(48, 90, 40),
				size = 0.94,
			},
			{
				u = 4.05,
				w = 1.15,
				potCol = rgb(104, 102, 98),
				leafCol = rgb(58, 94, 44),
				size = 0.68,
			},
		},
	})
	local teaWood: Dress.Look = { color = rgb(124, 84, 56), material = WOOD }
	local teaPieces: { BasePart } = {}
	for _, tu in { 1.15, 2.85 } do
		table.insert(
			teaPieces,
			Dress.box(apronFace14, "TeaTop", tu, 0.62, 0.85, 0.68, 0.05, 0.56, teaWood)
		)
		table.insert(
			teaPieces,
			Dress.box(apronFace14, "TeaLegL", tu - 0.26, 0.31, 0.85, 0.06, 0.62, 0.44, teaWood)
		)
		table.insert(
			teaPieces,
			Dress.box(apronFace14, "TeaLegR", tu + 0.26, 0.31, 0.85, 0.06, 0.62, 0.44, teaWood)
		)
		for _, su in { -0.52, 0.52 } do
			table.insert(
				teaPieces,
				Dress.box(apronFace14, "TeaStool", tu + su, 0.2, 0.85, 0.28, 0.4, 0.28, teaWood)
			)
		end
	end
	safeWeld(apronFace14, teaPieces, "OutdoorTeaTables14", teaWood, false, true)
	downpipe(R, -R.width * 0.5 + 0.22, TOP, rgb(86, 90, 94), { wOff = 0.12 })
end

-- 3. 강남2길 16 (Garages.luau ServiceBay + ShopFloor door=2.8 보존, fl=1 보정!):
-- 단층 올리브-베이지 카센터 + 평면 녹색 테두리 파사드·전폭 3D '태 영 카 써 비 스' + 3분할 사무실 상단 간판 + 양 모서리 노랑-빨강 포스트('태영카') + A-보드('타이어/오일').
-- 근거: CXuj5mPQwy3ltD2Lkl2TQw(172°), Dkkot4DBA_qdHI0v-9Pnpg(173°), PAIRS2/Gangnam2__강남2길_16.jpg & _14.jpg
Gangnam2["강남2길 16"] = function(model: Model)
	ensureFullBody(model)
	local wall: Dress.Look = { color = rgb(168, 162, 146), family = "painted_concrete" }
	local bayDark: Dress.Look = { color = rgb(34, 36, 40) }
	local liftBlue: Dress.Look = { color = rgb(46, 86, 134), material = METAL }
	local trimGreen: Dress.Look = { color = rgb(52, 68, 56), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 2.8, 3.5, wall)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 3.5

	Dress.parapet(b, TOP, 0.68, wall, rgb(92, 94, 88))
	-- 우측(+u) 은색 프레임 사무실 유리창(door=2.8 개방 보존!) + 좌측(-u) Garages.luau 개방형 정비 베이!
	local silverFrame = rgb(154, 158, 162)
	frontShopWall(
		F,
		h,
		3.5,
		hasShop,
		r0,
		r1,
		door,
		0.35,
		h - 0.55,
		0.14,
		2.22,
		wall,
		silverFrame,
		rgb(48, 60, 68)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.18,
		wOff = 0.15,
		frameCol = silverFrame,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- Garages.luau 호환 축정렬 ServiceBay & LiftPost 엄격 보존!
	local bayU0, bayU1 = -h + 0.45, -0.55
	local bayMid, bayW = (bayU0 + bayU1) / 2, bayU1 - bayU0
	Dress.box(F, "ServiceBay", bayMid, 1.48, 0.165, bayW, 2.92, 0.06, bayDark)
	Dress.box(F, "BayHeader", bayMid, 2.98, 0.18, bayW + 0.16, 0.12, 0.1, {
		color = rgb(62, 66, 70),
		material = METAL,
	})
	for _, du in { -1.15, 1.15 } do
		Dress.box(F, "LiftPost", bayMid + du, 1.35, 0.2, 0.16, 2.6, 0.06, liftBlue)
	end

	-- 상단 평면 올리브-그레이 파사드(w=0 파라펫 밀착!) + 짙은 녹색 상·하·좌·우 프레임 + 전폭 대형 3D 글자 '태 영 카 써 비 스'!
	local fPieces: { BasePart } = {
		Dress.box(F, "FtBot", 0, 3.3, 0.12, b.W + 0.06, 0.08, 0.16, trimGreen),
		Dress.box(F, "FtTop", 0, 4.14, 0.12, b.W + 0.06, 0.08, 0.16, trimGreen),
		Dress.box(F, "FtL", -h, 3.72, 0.12, 0.08, 0.88, 0.16, trimGreen),
		Dress.box(F, "FtR", h, 3.72, 0.12, 0.08, 0.88, 0.16, trimGreen),
	}
	safeWeld(F, fPieces, "GreenFasciaFrame16", trimGreen, false, true)
	Dress.box(F, "FasciaPanel16", 0, 3.72, 0.08, b.W - 0.12, 0.78, 0.18, {
		color = rgb(164, 162, 152),
		family = "painted_concrete",
	})
	local main16 = Dress.sign(F, 0, 3.72, 0.19, b.W - 0.35, 0.72, nil, {
		{
			text = '<font color="#2E5448">태  영  </font><font color="#B82C2E">카</font><font color="#2B486E">  써  비  스</font>',
			color = rgb(46, 84, 72),
			sy = 0.76,
			thick = 0.04,
		},
	}, { lit = true })
	fitSignCanvas(
		main16,
		b.W - 0.35,
		0.72,
		{ { text = "태  영  카  써  비  스", color = rgb(46, 84, 72), sy = 0.76 } },
		128
	)

	-- 우측 사무실 상단 3분할 간판('타이어/오일' | '태영카서비스' | '경정비', 전화번호 제외!)
	local wallW16 = if hasShop then 0.14 else 0.0
	signBox(F, 0.9, 2.52, wallW16 + 0.08, 0.96, 0.54, rgb(186, 188, 192), WHITE, {
		{ text = "타이어\n오일", color = rgb(30, 44, 82), sy = 0.74, thick = 0.02 },
	}, { depth = 0.16, trim = 0.025, canvasH = 112 })
	signBox(F, 2.68, 2.52, wallW16 + 0.08, 2.48, 0.54, rgb(24, 34, 62), rgb(30, 42, 74), {
		{
			text = '<font color="#E6C846">태영</font><font color="#E03A3A">카</font><font color="#FFFFFF">서비스</font>',
			color = WHITE,
			sy = 0.74,
			thick = 0.028,
		},
	}, { depth = 0.16, trim = 0.025, canvasH = 112 })
	signBox(F, 4.46, 2.52, wallW16 + 0.08, 0.96, 0.54, rgb(186, 188, 192), WHITE, {
		{ text = "경정비", color = rgb(30, 44, 82), sy = 0.68, thick = 0.02 },
	}, { depth = 0.16, trim = 0.025, canvasH = 112 })

	-- 지상 AC 실외기(u=+0.52 → door=2.8 및 ServiceBay 완전 회피!) + 번호판 16
	acUnit(F, 0.52, 0.312, wallW16, { ground = true, scale = 0.8 })
	flushPlate(F, 0.16, wallW16, "16", 1.98)

	-- 양쪽 앞 모서리 노랑-적갈색 세로 포스트(CanCollide=false, ServiceBay 완전 회피!) + 우측 '태영카' 소형 블레이드 + A-보드('타이어/오일')!
	for pIdx, pu in { -h - 0.1, h + 0.1 } do
		local postY = Dress.box(F, "CarPostY_" .. tostring(pIdx), pu, 0.6, 2.25, 1.2, 0.12, 0.12, {
			color = rgb(226, 184, 34),
			material = METAL,
		}, false)
		postY.Shape = Enum.PartType.Cylinder
		postY.CFrame = F.cf
			* CFrame.new(Vector3.new(pu, 0.6, 2.25) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		local postR =
			Dress.box(F, "CarPostR_" .. tostring(pIdx), pu, 2.52, 2.25, 2.65, 0.12, 0.12, {
				color = rgb(122, 56, 44),
				material = METAL,
			}, false)
		postR.Shape = Enum.PartType.Cylinder
		postR.CFrame = F.cf
			* CFrame.new(Vector3.new(pu, 2.52, 2.25) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end
	local blade16 = Dress.sign(F, h + 0.1, 1.95, 2.34, 0.72, 0.38, WHITE, {
		{
			text = '<font color="#2B486E">태영</font><font color="#C8282E">카</font>',
			color = INK,
			sy = 0.78,
			thick = 0.025,
		},
	}, { lit = false })
	fitSignCanvas(blade16, 0.72, 0.38, { { text = "태영카", color = INK, sy = 0.78 } }, 104)
	-- 우측 연석 부근 접이식 A-보드('타이어/오일', u=4.45 → door=2.8 ±1.35 및 ServiceBay 완전 회피!)
	streetProps(F, {
		aFrames = {
			{
				u = 4.45,
				w = 2.55,
				su = 0.58,
				sv = 0.84,
				boardCol = WHITE,
				frameCol = rgb(32, 76, 152),
				labels = {
					{
						text = "타이어\n오일",
						color = rgb(32, 76, 152),
						sy = 0.76,
						thick = 0.024,
					},
				},
			},
		},
	})
	-- 우측 측면 벽(R, PAIRS2/14 좌측에 노출!): 풍화 벽면 글씨 '태영자동차정비' + 배수관
	local sideW16 = if hasShop then 0.12 else 0.0
	local sideSign16 = Dress.sign(R, -R.width * 0.25, 2.65, sideW16 + 0.02, 4.2, 0.62, nil, {
		{ text = "태영자동차정비", color = rgb(58, 66, 62), sy = 0.76, thick = 0.025 },
	}, { lit = false })
	fitSignCanvas(
		sideSign16,
		4.2,
		0.62,
		{ { text = "태영자동차정비", color = INK, sy = 0.76 } },
		112
	)
	downpipe(R, -R.width * 0.5 + 0.25, TOP, rgb(86, 90, 94), { wOff = sideW16 })
end

-- 4. 강남2길 20 (ShopFloor 보존 door=2.6!): 음영 중회색 화강석 3층 + 돌출 2층 인방·갈색 어닝 띠·빈 간판 프레임(AUDIT L167) + 2층 백색 틀 불투명 유리창·부조 액자 + 좌측 '이룸학원' + 우측 R면 긴 2층 리본창!
-- 근거: 654aWiJyCV50LehMbV49Cg(173°), kPPjMWBNXK4AhvN-W6Pv7Q(263°), PAIRS2/Gangnam2__강남2길_20.jpg & _16.jpg
Gangnam2["강남2길 20"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(144, 144, 148), family = "granite_panel" }
	local trimStone: Dress.Look = { color = rgb(124, 124, 128), family = "granite_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 2.6, 3.4, stone)
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.2
	local towerU1 = -h + 2.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(104, 106, 110))
	-- 2층 하단 돌출 화강석 인방(w=0.24) + 따뜻한 흑갈색 어닝·처마 띠(v=2.74) + 빈 간판 프레임(AUDIT L167!)
	local ovU = (towerU1 + h) * 0.5
	local ovW = h - towerU1
	Dress.box(F, "OverhangLintel20", ovU, 3.16, 0.12, ovW, 0.64, 0.24, stone)
	Dress.box(F, "BrownAwningBand20", ovU, 2.74, 0.14, ovW, 0.2, 0.26, {
		color = rgb(78, 58, 48),
		material = METAL,
	})
	-- 빈 간판 고정 프레임(AUDIT L167 "empty sign frame" — 인위적 간판 없이 얇은 빈 레일만 재현!)
	local efLook: Dress.Look = { color = rgb(118, 118, 122), material = METAL }
	local efPieces: { BasePart } = {
		Dress.box(F, "EfTop", ovU, 3.44, 0.25, 4.5, 0.04, 0.03, efLook),
		Dress.box(F, "EfBot", ovU, 2.88, 0.25, 4.5, 0.04, 0.03, efLook),
		Dress.box(F, "EfL", ovU - 2.25, 3.16, 0.25, 0.04, 0.56, 0.03, efLook),
		Dress.box(F, "EfR", ovU + 2.25, 3.16, 0.25, 0.04, 0.56, 0.03, efLook),
	}
	safeWeld(F, efPieces, "EmptySignFrame20", efLook, false, false)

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
		2.48,
		stone,
		rgb(64, 54, 48),
		rgb(42, 52, 58)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.44,
		wOff = 0.15,
		frameCol = rgb(64, 54, 48),
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- 우측 끝 좁은 통로 음영 + 좌측 계단실 현관·번호판 20·우편함 + '이룸학원' 세로 간판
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
	doorDetail(F, (-h + towerU1) / 2, {
		width = 1.65,
		height = 2.42,
		wOff = 0.15,
		frameCol = rgb(54, 58, 62),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	flushPlate(F, -h + 0.28, 0.14, "20", 1.98)
	Dress.box(F, "MailBox20", towerU1 + 0.18, 1.65, 0.18, 0.34, 0.44, 0.08, {
		color = rgb(46, 48, 52),
		material = METAL,
	}, false)
	gridWindow(F, (-h + towerU1) / 2, 6.65, 1.85, 6.3, {
		frame = WHITE,
		glass = rgb(74, 108, 124),
		cols = 2,
		rows = 5,
		w = 0.0,
	})
	rectBlade(F, -h + 0.14, 7.6, 0.58, 3.6, rgb(32, 68, 128), {
		{ text = "이\n룸\n학\n원", color = WHITE, sy = 0.84, thick = 0.025 },
	}, { frameCol = rgb(24, 52, 102), lit = true, canvasH = 280 })

	-- 2층: 백색 프레임 밝은 불투명(프로스트) 3칸 유리창 띠 + 우측 다단 몰딩 석재 부조 액자!
	gridWindow(F, -0.35, 5.2, 4.35, 1.65, {
		frame = WHITE,
		glass = rgb(184, 204, 210),
		cols = 3,
	})
	Dress.box(F, "ReliefOuter20", 3.55, 5.2, 0.06, 1.9, 1.82, 0.12, trimStone)
	Dress.box(F, "ReliefInner20", 3.55, 5.2, 0.11, 1.52, 1.44, 0.06, stone)
	-- 3층: 백색 프레임 4칸 + 2칸 창
	gridWindow(F, -0.35, 8.45, 4.35, 1.55, { frame = WHITE, glass = rgb(68, 104, 120), cols = 4 })
	gridWindow(F, 3.55, 8.45, 1.65, 1.25, { frame = WHITE, glass = rgb(68, 104, 120), cols = 2 })
	-- 우측 측면(R, PAIRS2/16 좌측에 크게 노출!): 실물 2층 긴 수평 리본창 + 하부 어두운 띠!
	gridWindow(R, -1.2, 5.2, 7.4, 1.45, { frame = WHITE, glass = rgb(66, 102, 118), cols = 4 })
	gridWindow(R, -1.2, 8.45, 5.6, 1.35, { frame = WHITE, glass = rgb(66, 102, 118), cols = 3 })
	downpipe(L, L.width * 0.5 - 0.25, 3.4, rgb(104, 108, 114), { wOff = 0.12 })
	downpipe(L, L.width * 0.5 - 0.25, TOP, rgb(104, 108, 114), { wOff = 0.0, vBot = 3.55 })
end

-- 5. 강남2길 22 (ShopFloor 보존 door=-2.6!): 음영 갈회색 화강석 3층 + 1층 청록·크림 컬러 하부 필름 & '칠성 꽃 도매' 랩어라운드 간판 + 북동 세로 '칠성 꽃 도매' 블레이드 + 우측 브론즈 유리 계단탑.
-- 근거: 0iVLMRinOwjttEXPNI46Zg(173°), Oo5s9KDpLRrFm7DFo2xI3w(173°), zVgymLGkztTsNM-AvYq56Q(262°), PAIRS2/Gangnam2__강남2길_22.jpg
Gangnam2["강남2길 22"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(138, 122, 120), family = "granite_panel" }
	local b, hasShop, r0, r1, door = openGround(model, -2.6, 3.4, stone)
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, hl, TOP = b.W / 2, L.width / 2, 10.2
	local towerU0 = h - 2.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.5, stone, rgb(104, 96, 94))
	local bronzeFrame = rgb(54, 48, 46)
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
		bronzeFrame,
		rgb(42, 52, 56)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.44,
		wOff = 0.15,
		frameCol = bronzeFrame,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- 1층 컬러 하부 필름(door=-2.6 ±0.98 회피!): 하단 청록 띠(v=0.14..0.52) + 중단 크림-옐로우 띠(v=0.52..0.98) + 세로 '칠성 꽃 도매' 스티커(전화 제외!)
	for _, fSpan in { { -h + 0.4, door - 1.0 }, { door + 1.0, towerU0 - 0.4 } } do
		if fSpan[2] - fSpan[1] > 0.35 then
			local fm, fw = (fSpan[1] + fSpan[2]) * 0.5, fSpan[2] - fSpan[1]
			Dress.box(F, "TealFilm22", fm, 0.33, 0.185, fw, 0.38, 0.015, {
				color = rgb(72, 182, 188),
			}, false)
			Dress.box(F, "CreamFilm22", fm, 0.75, 0.185, fw, 0.46, 0.015, {
				color = rgb(218, 214, 186),
			}, false)
		end
	end
	if towerU0 - 0.4 - (door + 1.0) > 1.2 then
		windowSticker(F, door + 1.65, 1.48, 0.19, 0.92, 1.38, rgb(42, 34, 38), {
			{
				text = '<font color="#8AD2F4">칠성</font>\n<font color="#F47474">꽃</font>\n<font color="#8CE288">도매</font>',
				color = WHITE,
				sy = 0.84,
				thick = 0.02,
			},
		}, { lit = false, canvasH = 160 })
	end

	-- 1층 풍화 크림-라임 '칠성 꽃 도매' 간판(어두운 하부 소핏 립 + 72% 굵은 글자, 전화 제외!) + 번호판 22 + 북동 세로 블레이드!
	local sm, sw = (-h + 0.3 + towerU0 - 0.35) / 2, (towerU0 - 0.35) - (-h + 0.3)
	Dress.box(F, "FasciaSoffit22", sm, 2.55, 0.14, sw + 0.08, 0.14, 0.24, {
		color = rgb(44, 46, 48),
		material = METAL,
	})
	signBox(F, sm, 3.04, 0.16, sw, 0.86, rgb(174, 180, 158), rgb(218, 224, 196), {
		{
			text = '<font color="#2B6BA8">칠성</font> <font color="#C43838">꽃</font> <font color="#3A8A36">도매</font>',
			color = INK,
			sy = 0.76,
			thick = 0.035,
		},
	}, { depth = 0.16, canvasH = 128 })
	flushPlate(F, towerU0 - 0.25, 0.14, "22", 2.02)
	rectBlade(F, -h + 0.14, 6.2, 0.56, 2.8, rgb(206, 214, 178), {
		{ text = "칠\n성\n꽃\n도\n매", color = rgb(42, 74, 48), sy = 0.86, thick = 0.022 },
	}, { frameCol = rgb(146, 154, 128), lit = true, canvasH = 260 })

	-- 우측(+u, 서쪽) 따뜻한 브론즈-실버 프레임 계단탑 + 깊은 어두운 현관 전실!
	local twM = (towerU0 + h - 0.15) / 2
	Dress.box(F, "StairRecess22", twM, 1.28, 0.14, 1.78, 2.48, 0.08, { color = rgb(24, 26, 28) })
	doorDetail(F, twM, {
		width = 1.65,
		height = 2.42,
		wOff = 0.16,
		frameCol = rgb(134, 126, 114),
		walkable = false,
		double = true,
		stepH = 0,
		noMat = true,
	})
	gridWindow(F, twM, 6.45, 1.85, 6.9, {
		frame = rgb(142, 134, 122),
		glass = rgb(58, 92, 108),
		cols = 2,
		rows = 6,
		w = 0.06,
	})
	-- 2·3층 정면 창 + 짙은 갈색 석재 창대·인방!
	local brownSill: Dress.Look = { color = rgb(92, 82, 80), family = "granite_panel" }
	gridWindow(F, -3.55, 5.15, 2.45, 1.55, { frame = INK, glass = rgb(46, 54, 60), cols = 2 })
	gridWindow(F, 0.2, 5.15, 1.85, 1.35, { frame = WHITE, glass = rgb(62, 78, 86), cols = 2 })
	Dress.box(F, "Sill22A", 0.2, 4.44, 0.06, 1.98, 0.1, 0.14, brownSill, false)
	Dress.box(F, "Head22A", 0.2, 5.88, 0.06, 1.98, 0.1, 0.14, brownSill, false)
	gridWindow(F, -3.3, 8.45, 2.85, 1.55, { frame = WHITE, glass = rgb(52, 66, 74), cols = 3 })
	gridWindow(F, 0.2, 8.45, 1.85, 1.35, { frame = WHITE, glass = rgb(62, 78, 86), cols = 2 })

	-- 동쪽 골목면(L): 1층 쇼윈도 + 컬러 하부 필름 + '칠성 꽃 도매' 랩어라운드 간판(빈 판 해소!) + 2·3층 코너 리본창 + 배수관!
	glazing(L, 0.8, hl - 0.35, 0.14, 2.48, 3, bronzeFrame, rgb(42, 52, 56), true)
	Dress.box(L, "TealFilmL22", (0.8 + hl - 0.35) * 0.5, 0.33, 0.185, hl - 1.2, 0.38, 0.015, {
		color = rgb(72, 182, 188),
	}, false)
	signBox(
		L,
		(0.8 + hl - 0.2) * 0.5,
		3.04,
		0.16,
		hl - 1.0,
		0.84,
		rgb(174, 180, 158),
		rgb(218, 224, 196),
		{
			{
				text = '<font color="#2B6BA8">칠성</font> <font color="#C43838">꽃</font> <font color="#3A8A36">도매</font>',
				color = INK,
				sy = 0.74,
				thick = 0.032,
			},
		},
		{ depth = 0.14, canvasH = 128 }
	)
	for _, v in { 5.15, 8.45 } do
		gridWindow(L, hl - 2.6, v, 4.4, 1.55, { frame = INK, glass = rgb(44, 52, 58), cols = 3 })
	end
	glazing(L, -hl + 1.0, -hl + 3.6, 0.45, 2.0, 2, INK, rgb(48, 62, 66), true)
	gridWindow(L, -hl + 2.3, 4.95, 1.65, 1.15, { frame = WHITE, glass = rgb(62, 78, 86), cols = 2 })
	downpipe(L, -hl + 0.25, 3.4, rgb(86, 90, 94), { wOff = 0.12 })
	downpipe(L, -hl + 0.25, TOP, rgb(86, 90, 94), { wOff = 0.0, vBot = 3.55 })
end

-- 6. 강남2길 26 (ShopFloor 보존 door=-2.5!): 음영 베이지회색 화강석 3층 + 둥근 북서 코너 타워 & 곡면 청록 리본창 + 'class · 화기애애 · coffee' 남색 띠 간판 + 투명 카페 쇼윈도(의자·테이블) + 'COFFEE' 입간판!
-- 근거: kPPjMWBNXK4AhvN-W6Pv7Q(173°), pbc4lrnkgTFjhnVrvlOuLQ(173°), 0iVLMRinOwjttEXPNI46Zg(83°), PAIRS2/Gangnam2__강남2길_26.jpg
Gangnam2["강남2길 26"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(146, 138, 134), family = "granite_panel" }
	local navy = rgb(32, 46, 112)
	local tealGlass = rgb(48, 116, 118)
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, stone)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, hr, TOP = b.W / 2, R.width / 2, 10.4
	local towerU0 = h - 2.55

	-- 본체 + 둥근/모따기 북서 코너 타워(F 우측 끝 +h ↔ R 좌측 끝 -hr 부드럽게 감싸는 3분할 곡면 석재 & 청록 창!)
	Dress.mass(F, "UpperBody", -h, h - 1.4, 3.4, TOP, 0, b.D, stone)
	Dress.mass(F, "UpperBodyBackR", h - 1.4, h, 3.4, TOP, 1.4, b.D, stone)
	-- 북서 코너 둥근 드럼과 단차 없이 만나는 맞춤형 옥상 파라펫
	local cap26: Dress.Look = { color = rgb(104, 100, 98), material = METAL }
	Dress.box(F, "ParapetF26", -0.7, TOP + 0.26, -0.11, b.W - 1.4, 0.52, 0.22, stone, true)
	Dress.box(F, "CopingF26", -0.7, TOP + 0.54, -0.11, b.W - 1.32, 0.06, 0.28, cap26)
	Dress.box(R, "ParapetR26", 0.7, TOP + 0.26, -0.11, b.D - 1.4, 0.52, 0.22, stone, true)
	Dress.box(R, "CopingR26", 0.7, TOP + 0.54, -0.11, b.D - 1.32, 0.06, 0.28, cap26)
	Dress.box(b.left, "ParapetL26", 0, TOP + 0.26, -0.11, b.D, 0.52, 0.22, stone, true)
	Dress.box(b.back, "ParapetB26", 0, TOP + 0.26, -0.11, b.W, 0.52, 0.22, stone, true)
	-- 둥근 북서 코너 드럼(반경 1.42m, 중심 u=h-1.4, d=1.4 → F와 R을 매끄럽게 연결!)
	local cRad = 1.42
	local cxF, czF = h - 1.4, -1.4
	for _, band in { { 3.4, 4.35 }, { 6.08, 7.68 }, { 9.42, TOP + 0.52 } } do
		local bh = band[2] - band[1]
		local bv = (band[1] + band[2]) * 0.5
		local drum = Dress.box(F, "CornerDrum26", cxF, bv, czF, bh, cRad * 2, cRad * 2, stone, true)
		drum.Shape = Enum.PartType.Cylinder
		drum.CFrame = F.cf
			* CFrame.new(Vector3.new(cxF, bv, czF) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end
	-- 2·3층 둥근 코너 청록 곡면 유리창(3분할 각면 창 + 어두운 멀리언!)
	for _, wv in { 5.2, 8.55 } do
		for sIdx = 1, 3 do
			local a0 = (sIdx - 1) * (math.pi * 0.5) / 3
			local a1 = sIdx * (math.pi * 0.5) / 3
			local am = (a0 + a1) * 0.5
			local chord = 2 * cRad * math.sin((a1 - a0) * 0.5) + 0.04
			local wFace: Dress.Face = {
				cf = F.cf * CFrame.new(
					Vector3.new(cxF + cRad * math.sin(am), 0, czF + cRad * math.cos(am)) * SPM
				) * CFrame.Angles(0, am, 0),
				width = chord,
				parent = F.parent,
			}
			gridWindow(wFace, 0, wv, chord, 1.7, {
				frame = INK,
				glass = tealGlass,
				cols = 1,
				rows = 2,
				w = -0.05,
			})
		end
	end

	-- 1층 넓은 투명 카페 디스플레이 창(door=-2.5 개방 보존! 전폭 개구로 좌·우 카페 의자·테이블 모두 선명히 투과!)
	local champFrame = rgb(122, 112, 102)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.35,
		0.14,
		2.5,
		stone,
		champFrame,
		rgb(112, 118, 114)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.46,
		wOff = 0.15,
		frameCol = champFrame,
		walkable = true,
		stepH = 0,
		noMat = true,
	})
	-- 내부 카페 의자·테이블(door=-2.5 에서 >2.5m 떨어짐, CanCollide=false!)
	local cafeIntWood: Dress.Look = { color = rgb(232, 228, 220), material = WOOD }
	local ciPieces: { BasePart } = {}
	for _, cu in { 0.4, 3.7 } do
		table.insert(
			ciPieces,
			Dress.box(F, "CiTbl", cu, 0.72, -0.78, 0.64, 0.05, 0.64, cafeIntWood)
		)
		table.insert(
			ciPieces,
			Dress.box(F, "CiLeg", cu, 0.36, -0.78, 0.08, 0.72, 0.08, cafeIntWood)
		)
		table.insert(
			ciPieces,
			Dress.box(F, "CiChL", cu - 0.52, 0.45, -0.78, 0.36, 0.48, 0.36, cafeIntWood)
		)
		table.insert(
			ciPieces,
			Dress.box(F, "CiChR", cu + 0.52, 0.45, -0.78, 0.36, 0.48, 0.36, cafeIntWood)
		)
	end
	safeWeld(F, ciPieces, "CafeInteriorSets26", cafeIntWood, false, false)
	-- 우측 유리 핑크-크림 배너('화기애애') + 녹색 현관 매트 + 북서 기둥 번호판 26 + 'COFFEE' 세로 입간판!
	windowSticker(F, 1.35, 1.92, 0.19, 1.05, 0.78, rgb(234, 206, 206), {
		{ text = "화기애애\ncafe & class", color = rgb(72, 54, 58), sy = 0.68 },
	}, { lit = false, canvasH = 120, noRichText = true })
	Dress.box(
		F,
		"GreenMat26",
		3.65,
		0.015,
		0.42,
		0.95,
		0.02,
		0.52,
		{ color = rgb(44, 118, 66) },
		false
	)
	flushPlate(F, towerU0 - 0.12, 0.14, "26", 2.02)
	local cofStand = Dress.sign(F, h - 0.55, 0.64, 0.38, 0.46, 1.18, WHITE, {
		{ text = "COFFEE\n화기애애", color = rgb(44, 48, 56), sy = 0.62, thick = 0.02 },
	}, { lit = false })
	fitSignCanvas(
		cofStand,
		0.46,
		1.18,
		{ { text = "COFFEE\n화기애애", color = INK, sy = 0.62 } },
		180
	)

	-- 1층 연속 코발트-네이비 띠 간판('class · 화기애애 · coffee', F ↔ R 랩어라운드, 빈 파란판 완전 해소!)
	signBox(F, -0.1, 2.98, 0.18, b.W - 0.25, 0.52, rgb(24, 34, 88), navy, {
		{ text = "class", color = WHITE, x = 0.14, sx = 0.2, sy = 0.68 },
		{ text = "화기애애", color = WHITE, x = 0.5, sx = 0.36, sy = 0.76, thick = 0.028 },
		{ text = "coffee", color = WHITE, x = 0.86, sx = 0.22, sy = 0.68 },
	}, { depth = 0.14, canvasH = 112 })
	-- 2·3층 F 청록 가로 리본창 + 2층 하부 안전 난간 바
	local sm, sw = (-h + 0.35 + towerU0 - 0.3) * 0.5, (towerU0 - 0.3) - (-h + 0.35)
	for _, v in { 5.2, 8.55 } do
		gridWindow(F, sm, v, sw - 0.2, 1.68, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	end
	weldRail(F, sm, 4.38, sw - 0.25, 0.42, rgb(44, 48, 54), 0.12, "Rail2F26")

	-- 서쪽 골목면(R): 1층 카페 창 + 연속 남색 띠('class · 화기애애 · coffee') + 2·3층 긴 청록 리본창 + 배수관!
	glazing(R, -hr + 0.35, 2.2, 0.14, 2.5, 4, champFrame, rgb(124, 128, 122), true)
	signBox(R, (-hr + 0.2 + 2.3) / 2, 2.98, 0.18, 2.3 - (-hr + 0.2), 0.52, rgb(24, 34, 88), navy, {
		{ text = "class", color = WHITE, x = 0.16, sx = 0.2, sy = 0.68 },
		{ text = "화기애애", color = WHITE, x = 0.5, sx = 0.36, sy = 0.76, thick = 0.028 },
		{ text = "coffee", color = WHITE, x = 0.85, sx = 0.22, sy = 0.68 },
	}, { depth = 0.14, canvasH = 112 })
	for _, v in { 5.2, 8.55 } do
		gridWindow(R, -0.9, v, 6.2, 1.68, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
		gridWindow(R, 4.4, v, 2.2, 1.45, { frame = INK, glass = tealGlass, cols = 2 })
	end
	downpipe(R, hr - 0.25, 3.4, rgb(86, 90, 94), { wOff = 0.12 })
	downpipe(R, hr - 0.25, TOP, rgb(86, 90, 94), { wOff = 0.0, vBot = 3.55 })
end

-- Batch 2 (28·32·36·54·64) 전용 로컬 헬퍼
-- 54번 법조타운 반원통 유리 계단탑(수직 실린더 유리 + 수평/수직 청동 멀리언 링)
local function roundStairColumn(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	dia: number,
	wCenter: number
)
	local hSpan = v1 - v0
	local vMid = (v0 + v1) * 0.5
	local glassLook: Dress.Look = { color = rgb(42, 118, 156), reflect = 0.24 }
	local mullionLook: Dress.Look = { color = rgb(52, 46, 46), material = METAL }

	local shaft = Dress.box(f, "StairCylGlass", u, vMid, wCenter, hSpan, dia, dia, glassLook)
	shaft.Shape = Enum.PartType.Cylinder
	shaft.CFrame = f.cf
		* CFrame.new(Vector3.new(u, vMid, wCenter) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	local ringCount = 6
	local ringDia = dia + 0.06
	for idx = 0, ringCount do
		local rv = v0 + hSpan * idx / ringCount
		local ring =
			Dress.box(f, "StairCylRing", u, rv, wCenter, 0.075, ringDia, ringDia, mullionLook)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = f.cf
			* CFrame.new(Vector3.new(u, rv, wCenter) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end

	local cap = Dress.box(
		f,
		"StairCylCap",
		u,
		v1 + 0.09,
		wCenter,
		0.18,
		dia + 0.14,
		dia + 0.14,
		mullionLook
	)
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame = f.cf
		* CFrame.new(Vector3.new(u, v1 + 0.09, wCenter) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	local rOut = dia * 0.5 + 0.025
	local vertPieces: { BasePart } = {}
	for _, deg in { -50, 0, 50 } do
		local rad = math.rad(deg)
		local pu = u + rOut * math.sin(rad)
		local pw = wCenter + rOut * math.cos(rad)
		local bar = Dress.box(f, "StairCylBar", pu, vMid, pw, 0.055, hSpan, 0.055, mullionLook)
		bar.CFrame = f.cf * CFrame.new(Vector3.new(pu, vMid, pw) * SPM) * CFrame.Angles(0, rad, 0)
		table.insert(vertPieces, bar)
	end
	safeWeld(f, vertPieces, "StairCylMullions", mullionLook, false, false)
end

-- 54번 법조타운 1층 현관(어두운 화강석 캐노피·입체 '법 조 타 운'·양측 흰 안내판·유리 양개문)
local function lawTowerEntrance(f: Dress.Face, u: number, wallW: number)
	local darkGranite: Dress.Look = { color = rgb(52, 46, 46), family = "granite_panel" }
	-- 짙은 갈회색 화강석 현관 캐노피(돌출 0.72m <= 0.90m) + 샴페인 실버 입체 문자
	Dress.box(f, "TowerCanopy", u, 2.98, 0.36, 3.12, 0.62, 0.72, darkGranite)
	local titleLabels: { Dress.Label } = {
		{
			text = "법  조  타  운",
			color = rgb(238, 228, 208),
			stroke = rgb(36, 32, 32),
			sy = 0.72,
			thick = 0.03,
		},
	}
	local titleSign = Dress.sign(f, u, 2.98, 0.74, 2.68, 0.44, nil, titleLabels, { lit = true })
	fitSignCanvas(titleSign, 2.68, 0.44, titleLabels, 104)

	doorDetail(f, u, {
		width = 1.92,
		height = 2.48,
		wOff = wallW,
		frameCol = rgb(52, 46, 46),
		handleCol = rgb(218, 214, 204),
		walkable = false,
		double = true,
		leafCol = rgb(44, 72, 88),
		stepH = 0.08,
		stepCol = rgb(118, 120, 124),
		matCol = rgb(46, 48, 52),
	})

	-- 좌·우 현관 기둥 + 흰색 입주 안내판 액자(lit=false)
	local dirLabelsL: { Dress.Label } = {
		{
			text = "법 조 타 운\n1F 법률사무소\n2F 법무법인\n3F 법무사\n4F 법률사무소",
			color = rgb(30, 40, 66),
			sy = 0.74,
		},
	}
	local dirLabelsR: { Dress.Label } = {
		{
			text = "입 주 안 내\n변호사 · 법무사\n행정사 사무소\n승강기 이용",
			color = rgb(30, 40, 66),
			sy = 0.74,
		},
	}
	local dirW = math.max(wallW + 0.12, 0.22)
	for _, spec in { { s = -1, labels = dirLabelsL }, { s = 1, labels = dirLabelsR } } do
		local pu = u + spec.s * 1.3
		Dress.box(f, "TowerPier", pu, 1.34, wallW + 0.02, 0.54, 2.68, 0.14, darkGranite)
		menuBoard(f, pu, 1.48, dirW, 0.42, 1.42, rgb(52, 46, 46), WHITE, spec.labels, {
			lit = false,
			canvasH = 128,
		})
	end
end

-- 64번 북면 저층 화강석 화단 + 가을 녹색/적갈색 LeafyGrass 관목(CanCollide=false, 구/SpecialMesh 금지)
local function planterTrough(f: Dress.Face, u: number, w: number, su: number, shrubCount: number)
	local troughLook: Dress.Look = { color = rgb(134, 138, 144), family = "granite_panel" }
	local soilLook: Dress.Look = { color = rgb(56, 44, 34), material = Enum.Material.Ground }
	Dress.box(f, "PlanterBox", u, 0.22, w, su, 0.44, 0.52, troughLook, false)
	Dress.box(f, "PlanterSoil", u, 0.43, w, su - 0.14, 0.05, 0.38, soilLook, false)
	local leafCols = {
		rgb(66, 104, 52),
		rgb(154, 84, 42),
		rgb(76, 116, 56),
		rgb(138, 96, 46),
	}
	for idx = 1, shrubCount do
		local frac = if shrubCount == 1 then 0.5 else (idx - 0.5) / shrubCount
		local suPos = u - su * 0.44 + su * 0.88 * frac
		local col = leafCols[((idx - 1) % #leafCols) + 1]
		local shH = 0.52 + (idx % 2) * 0.14
		Dress.box(
			f,
			"PlanterShrub",
			suPos,
			0.44 + shH * 0.5,
			w,
			0.54,
			shH,
			0.44,
			{ color = col, material = Enum.Material.LeafyGrass },
			false
		)
	end
end

-- 7. 강남2길 28: 3층 진회갈색 화강석 필로티 다가구 '청솔 / 베르데'(좌 하늘색 유리 계단탑 + 우 필로티 + 돌출 암갈색 프레임 + 3층 슬릿창·줄리엣 난간).
-- 근거: mUE297ntqMiIQwr9ehQe-Q(173°), pbc4lrnkgTFjhnVrvlOuLQ(173°)
Gangnam2["강남2길 28"] = function(model: Model)
	ensureFullBody(model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.11, 0, -0.99))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.0
	local darkStone: Dress.Look = { color = rgb(96, 88, 96), family = "granite_panel" }
	local frameStone: Dress.Look = { color = rgb(48, 44, 50), family = "granite_panel" }
	local skyGlass = rgb(72, 134, 184)
	local slitGlass = rgb(78, 148, 204)
	local darkFrame = rgb(36, 38, 42)
	local split = -h + 2.25
	local pm = (split + h) * 0.5
	local pw = h - split
	local tu = (-h + split) * 0.5

	-- 좌측(-u) 유리 계단탑 + 우측 개방 필로티(내부 바닥 w=-3.6..0.0, 외부 도로 Piloti28Apron 비침범) + 2~3층 본체
	Dress.mass(F, "StairTower", -h, split, 0, TOP, 0, b.D, darkStone)
	Dress.mass(F, "LobbyCore", split, h, 0, 3.45, 3.6, b.D, darkStone)
	Dress.mass(F, "PilotiSlab", split, h, 3.22, 3.55, 0, 3.6, darkStone)
	Dress.box(F, "PilotiPierR", h - 0.34, 1.7, -0.34, 0.68, 3.4, 0.68, darkStone, true)
	Dress.box(
		F,
		"PilotiFloor",
		pm,
		0.02,
		-1.8,
		pw - 0.04,
		0.04,
		3.56,
		{ color = rgb(138, 136, 134), family = "concrete" },
		true
	)
	-- 필로티 안쪽(w=-3.6) 후면 4칸 유리 로비 + 천장 매입 LED 등 2개
	gridWindow(F, pm, 1.28, pw - 1.2, 2.38, {
		frame = rgb(44, 42, 48),
		glass = rgb(44, 62, 78),
		cols = 4,
		rows = 1,
		w = -3.6,
	})
	for _, lu in { pm - 1.55, pm + 1.55 } do
		Dress.box(
			F,
			"PilotiLED",
			lu,
			3.2,
			-1.8,
			1.15,
			0.04,
			0.22,
			{ color = rgb(255, 234, 192), material = Enum.Material.Neon },
			false
		)
	end
	Dress.mass(F, "UpperBody", split, h, 3.55, TOP, 0, b.D, darkStone)
	Dress.parapet(b, TOP, 1.12, darkStone, rgb(44, 42, 48))

	-- 2~3층을 감싸는 대형 돌출 암갈색 건축 프레임(돌출 0.36~0.40m)
	local frameH = TOP + 1.12 - 3.55
	local frameMidV = 3.55 + frameH * 0.5
	Dress.box(F, "ArchFrameBase", pm, 3.54, 0.16, pw + 0.04, 0.22, 0.32, frameStone)
	Dress.box(F, "ArchFrameBelt", pm, 6.78, 0.2, pw + 0.04, 0.3, 0.4, frameStone)
	Dress.box(F, "ArchFrameTop", pm, TOP + 1.06, 0.2, pw + 0.06, 0.26, 0.4, frameStone)
	Dress.box(F, "ArchFrameL", split + 0.14, frameMidV, 0.18, 0.28, frameH, 0.36, frameStone)
	Dress.box(F, "ArchFrameR", h - 0.14, frameMidV, 0.18, 0.28, frameH, 0.36, frameStone)

	-- 좌측 계단탑 1층 현관문 + 무광 검정 상인방 현판 '베 르 데' + 6단 하늘색 커튼월
	doorDetail(F, tu, {
		width = 1.62,
		height = 2.38,
		wOff = 0.05,
		frameCol = rgb(44, 42, 48),
		handleCol = rgb(206, 210, 214),
		walkable = false,
		double = true,
		leafCol = rgb(52, 74, 92),
		stepH = 0.06,
		noMat = true,
	})
	signBox(
		F,
		tu,
		2.66,
		0.09,
		1.74,
		0.38,
		rgb(34, 34, 38),
		rgb(34, 34, 38),
		{ { text = "베 르 데", color = rgb(222, 226, 232), sy = 0.64 } },
		{ depth = 0.1, trim = 0.025, trimCol = rgb(58, 58, 64), lit = false, canvasH = 104 }
	)
	gridWindow(F, tu, 6.72, 1.85, 7.25, {
		frame = darkFrame,
		glass = skyGlass,
		cols = 2,
		rows = 6,
		w = 0.02,
	})
	flushPlate(F, h - 0.34, 0.0, "28", 2.02)

	-- 필로티 상인방 흰·청 입체 간판 '청 솔' (UpperBody w=0.0 밀착, ArchFrameBase 상단 3.65 위 v=3.95)
	signBox(
		F,
		pm,
		3.95,
		0.07,
		2.25,
		0.5,
		WHITE,
		WHITE,
		{ { text = "청 솔  ", color = rgb(46, 72, 114), sy = 0.68, thick = 0.02 } },
		{ depth = 0.14, trim = 0.035, trimCol = rgb(196, 206, 222), lit = true, canvasH = 104 }
	)
	Dress.box(
		F,
		"SignBlueBar",
		pm + 0.88,
		3.95,
		0.245,
		0.08,
		0.34,
		0.02,
		{ color = rgb(56, 114, 186), material = METAL },
		false
	)

	-- 2층 창 2개 + 창대
	for _, u in { split + 1.9, h - 1.9 } do
		gridWindow(F, u, 5.2, 2.05, 1.55, {
			frame = darkFrame,
			glass = skyGlass,
			cols = 2,
		})
		Dress.box(F, "WinSill", u, 4.39, 0.06, 2.15, 0.06, 0.14, frameStone)
	end

	-- 3층 중앙 3칸 창 + 검정 철제 줄리엣 난간 + 좌·우 세로 하늘색 유리 슬릿창 2개
	gridWindow(F, pm, 8.42, 3.1, 1.65, {
		frame = darkFrame,
		glass = skyGlass,
		cols = 3,
	})
	weldRail(F, pm, 7.6, 3.05, 0.92, rgb(28, 30, 34), 0.18, "BalconyRail", false)
	for _, su in { pm - 2.32, pm + 2.32 } do
		gridWindow(F, su, 8.42, 0.56, 1.65, {
			frame = darkFrame,
			glass = slitGlass,
			cols = 1,
			rows = 2,
		})
	end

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
	local ventLook: Dress.Look = { color = rgb(38, 40, 46) }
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

	-- 측면창 + 측면 우수관 + 2층 CCTV/환기구(UpperBody wOff=0.0 밀착) + 옥상 설비
	for _, sf in { L, R } do
		for _, v in { 5.2, 8.42 } do
			gridWindow(sf, 0, v, 2.2, 1.3, { frame = darkFrame, glass = skyGlass, cols = 2 })
		end
	end
	downpipe(L, L.width * 0.5 - 0.25, TOP + 0.9, rgb(58, 60, 66), { wOff = 0.0 })
	wallUtils(F, {
		wOff = 0.0,
		cctv = { u = split + 0.55, v = 6.32, yaw = 14 },
		vents = { { u = h - 0.65, v = 6.32, size = 0.22 } },
	})
	rooftopGear(b, TOP, {
		penthouse = {
			u = -h + 1.6,
			d = 4.2,
			su = 2.4,
			sd = 3.4,
			h = 2.5,
			look = darkStone,
			copingCol = rgb(44, 42, 48),
			doorFace = "right",
		},
		waterTank = { u = 1.6, d = b.D - 3.2, radius = 0.68, h = 1.45, standH = 0.55 },
		vents = { { u = 0.2, d = 6.5 } },
	})
end

-- 8. 강남2길 32: 3층 중회색 화강석 상가 '법무사 서정대 사무소'(좌 청동문·유리 계단탑 + 노란 입체/세로 간판 + 청·황 법무 창문 시트 + 우 통로).
-- 근거: ChQHfjbt9HKYHFwfLKE9mQ(173°), mUE297ntqMiIQwr9ehQe-Q(173°), gE2sn_0sMc1PQTsx-QMKKg(173°)
Gangnam2["강남2길 32"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local yellow = rgb(236, 206, 42)
	local redStripe = rgb(188, 42, 42)
	local bluePoster = rgb(28, 58, 134)
	local bronzeDoor = rgb(108, 84, 58)
	local shopFrame = rgb(62, 56, 50)
	local b, hasShop, r0, r1, door = openGround(model, -2.45, 3.4, stone)
	if not b then
		return
	end
	local F, L = b.front, b.left
	local h, TOP = b.W / 2, 10.2
	local towerU1 = -h + 2.15
	local tu = (-h + towerU1) * 0.5
	local shopU0, shopU1 = towerU1 + 0.1, 3.35

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(104, 108, 114))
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
		2.42,
		stone,
		shopFrame,
		rgb(48, 68, 88)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.4,
		wOff = 0.14,
		frameCol = shopFrame,
		handleCol = rgb(210, 214, 218),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 56),
	})

	-- 비출입문 쇼윈도우 청·황 법무 안내 시트(ShopPane 0.14 바깥 w=0.17, lit=false, 전화번호 제외)
	local posterLo = door + 1.04
	local posterHi = shopU1 - 0.08
	if posterHi - posterLo > 1.2 then
		local span = posterHi - posterLo
		local mid = (posterLo + posterHi) * 0.5
		windowSticker(F, mid, 1.46, 0.17, span - 0.08, 0.34, yellow, {
			{
				text = "법무사 서정대 사무소",
				color = rgb(20, 40, 86),
				sy = 0.72,
				thick = 0.02,
			},
		}, { lit = false, canvasH = 104 })
		local halfW = span * 0.5 - 0.08
		windowSticker(F, posterLo + span * 0.25, 0.74, 0.17, halfW, 1.04, bluePoster, {
			{
				text = "부동산등기 · 법인등기\n경매 · 공탁 · 가압류",
				color = WHITE,
				sy = 0.72,
			},
		}, { lit = false, canvasH = 128 })
		windowSticker(F, posterLo + span * 0.75, 0.74, 0.17, halfW, 1.04, bluePoster, {
			{
				text = "상속 · 증여 · 개명\n민사 · 가사 · 신청사건",
				color = WHITE,
				sy = 0.72,
			},
		}, { lit = false, canvasH = 128 })
	end

	-- 우측(+u) 음영 통로(화강석 포털 + 깊은 후퇴 배면) + 외벽 밀착 번호판 32
	Dress.box(F, "RightPassageBack", 4.45, 1.32, 0.145, 1.52, 2.62, 0.04, {
		color = rgb(28, 30, 34),
	})
	Dress.box(
		F,
		"RightPassageFrame",
		4.45,
		2.64,
		0.19,
		1.64,
		0.1,
		0.12,
		{ color = rgb(104, 108, 114), material = METAL }
	)
	flushPlate(F, h - 0.28, 0.14, "32", 2.02)

	-- 좌측(-u) 따뜻한 청동 프레임 유리 계단탑 출입문 + 5단 흰색 격자 커튼월
	doorDetail(F, tu, {
		width = 1.56,
		height = 2.4,
		wOff = 0.14,
		frameCol = bronzeDoor,
		handleCol = rgb(214, 218, 222),
		walkable = false,
		double = true,
		leafCol = rgb(62, 82, 96),
		stepH = 0.06,
		noMat = true,
	})
	gridWindow(F, tu, 6.5, 1.72, 6.7, {
		frame = WHITE,
		glass = rgb(62, 92, 108),
		cols = 2,
		rows = 5,
		w = 0.02,
	})

	-- 2개층 노란 세로 돌출 간판 + 하단 적색 포인트 칼라(전화번호 제외)
	rectBlade(
		F,
		-h + 0.14,
		6.72,
		0.66,
		4.1,
		yellow,
		{ { text = "법무사\n서정대\n사무소", color = INK, sy = 0.74, thick = 0.02 } },
		{ frameCol = rgb(186, 158, 28), lit = true, canvasH = 128 }
	)
	Dress.box(
		F,
		"BladeRedCollar",
		-h + 0.14,
		4.45,
		0.18 + 0.33,
		0.18,
		0.36,
		0.68,
		{ color = redStripe, material = METAL },
		false
	)

	-- 1층 노란 입체 가로 간판 + 좌측 청색 육각 배지(SignPart 전면=0.39 -> w=0.408) + 하단 적색 띠(전화 제외)
	local sm, sw = (shopU0 + shopU1) * 0.5, shopU1 - shopU0 - 0.15
	signBox(F, sm, 3.16, 0.21, sw, 0.88, rgb(224, 194, 36), yellow, {
		{
			text = '   법무사 <font color="#142856">서정대</font> 사무소',
			color = INK,
			sy = 0.72,
			thick = 0.02,
		},
	}, { depth = 0.18, trim = 0.04, trimCol = rgb(196, 168, 30), lit = true, canvasH = 128 })
	local badgeU = sm - sw * 0.5 + 0.42
	local badgeOuter = Dress.box(
		F,
		"SignBadgeOuter",
		badgeU,
		3.16,
		0.408,
		0.4,
		0.4,
		0.024,
		{ color = rgb(24, 54, 128), material = METAL },
		false
	)
	badgeOuter.CFrame = F.cf
		* CFrame.new(Vector3.new(badgeU, 3.16, 0.408) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.25)
	Dress.box(
		F,
		"SignBadgeCore",
		badgeU,
		3.16,
		0.422,
		0.18,
		0.18,
		0.014,
		{ color = yellow, material = METAL },
		false
	)
	Dress.box(
		F,
		"SignRedTrim",
		sm,
		2.58,
		0.21,
		sw + 0.08,
		0.16,
		0.18,
		{ color = redStripe, material = METAL },
		false
	)

	-- 2층 5칸 가로 리본창 + 3층 2개 창 + 창대·빗물 얼룩
	gridWindow(F, 1.0, 5.25, 7.9, 1.5, { frame = WHITE, glass = rgb(66, 102, 118), cols = 5 })
	Dress.box(F, "WinSill2F", 1.0, 4.46, 0.06, 8.0, 0.06, 0.14, stone)
	sillStain(F, 1.0, 4.42, 7.6, rgb(92, 92, 96), 0.014)
	gridWindow(F, -0.35, 8.45, 3.5, 1.55, { frame = WHITE, glass = rgb(66, 102, 118), cols = 3 })
	gridWindow(F, 3.55, 8.45, 2.2, 1.3, { frame = WHITE, glass = rgb(66, 102, 118), cols = 2 })
	sillStain(F, -0.35, 7.64, 3.4, rgb(92, 92, 96), 0.014)

	-- 동측(L) 측면창·우수관·계량기함 + 정면 2층 환기구(wOff=0.0) + 옥상 설비
	for _, v in { 5.25, 8.45 } do
		gridWindow(L, 0.5, v, 2.0, 1.25, { frame = WHITE, glass = rgb(64, 92, 106), cols = 2 })
	end
	downpipe(L, L.width * 0.5 - 0.25, 3.4, rgb(118, 122, 128), { wOff = 0.12 })
	downpipe(L, L.width * 0.5 - 0.25, TOP + 0.45, rgb(118, 122, 128), { wOff = 0.0, vBot = 3.55 })
	wallUtils(L, {
		wOff = 0.12,
		meterBox = { u = L.width * 0.5 - 1.2, v = 1.45, su = 0.36, sv = 0.48 },
	})
	wallUtils(F, {
		wOff = 0.0,
		vents = { { u = 4.85, v = 6.55, size = 0.24, louver = true } },
	})
	rooftopGear(b, TOP, {
		penthouse = {
			u = -h + 1.5,
			d = 4.2,
			su = 2.3,
			sd = 3.4,
			h = 2.4,
			look = stone,
			copingCol = rgb(104, 108, 114),
			doorFace = "right",
		},
		waterTank = { u = 2.4, d = b.D - 3.4, radius = 0.68, h = 1.45, standH = 0.55 },
		roofAC = { { u = 0.2, d = 5.5, count = 2 } },
	})
end

-- 9. 강남2길 36: 3층 중회색 화강석 상가 '변호사 김희수 법률사무소'(좌 청동문·유리 계단탑 + 짙은 남색 입체 간판 + 우 통로).
-- 근거: -Mb0jm16AOu-k2OuhGJt3Q(173°), YC3fkXPlYIKcATmoSOG9Sg(173°), gE2sn_0sMc1PQTsx-QMKKg(173°)
Gangnam2["강남2길 36"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local navy = rgb(26, 40, 74)
	local bronzeDoor = rgb(112, 86, 56)
	local shopFrame = rgb(64, 54, 46)
	local b, hasShop, r0, r1, door = openGround(model, 2.45, 3.4, stone)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, TOP = b.W / 2, 10.2
	local towerU1 = -h + 2.55
	local tu = (-h + towerU1) * 0.5
	local shopU0, shopU1 = towerU1 + 0.4, h - 2.15

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(104, 108, 114))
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
		2.46,
		stone,
		shopFrame,
		rgb(46, 58, 66)
	)
	doorDetail(F, door, {
		width = 1.85,
		height = 2.42,
		wOff = 0.14,
		frameCol = shopFrame,
		handleCol = rgb(210, 214, 218),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 54),
	})

	-- 비출입문 상가 유리 시트 '변호사 김희수' + 하단 반투명 프라이버시 띠(lit=false)
	local winHi = door - 1.0
	if winHi - shopU0 > 1.2 then
		local wm = (shopU0 + winHi) * 0.5
		local ww = winHi - shopU0 - 0.14
		windowSticker(F, wm, 1.68, 0.17, math.min(ww, 3.6), 0.44, nil, {
			{
				text = "변호사 김희수",
				color = WHITE,
				stroke = rgb(24, 34, 58),
				sy = 0.72,
				thick = 0.02,
			},
		}, { lit = false, canvasH = 104 })
		local frost = Dress.box(
			F,
			"ShopFrostBand",
			wm,
			0.62,
			0.165,
			ww,
			0.86,
			0.015,
			{ color = rgb(214, 220, 228) },
			false
		)
		frost.Transparency = 0.25
		windowSticker(F, wm, 0.66, 0.18, math.min(ww - 0.1, 3.6), 0.34, nil, {
			{
				text = "법률사무소 · 민사 · 형사 · 가사 · 행정",
				color = navy,
				sy = 0.68,
			},
		}, { lit = false, canvasH = 104 })
	end

	-- 좌측 청동 프레임 계단탑 양개 유리문 + 6단 흰색 격자 커튼월 + 외벽 밀착 번호판 36 + 우측 통로
	doorDetail(F, tu, {
		width = 1.85,
		height = 2.4,
		wOff = 0.14,
		frameCol = bronzeDoor,
		handleCol = rgb(216, 220, 224),
		walkable = false,
		double = true,
		leafCol = rgb(58, 78, 92),
		stepH = 0.06,
		noMat = true,
	})
	gridWindow(F, tu, 6.55, 2.0, 6.8, {
		frame = WHITE,
		glass = rgb(64, 96, 114),
		cols = 2,
		rows = 6,
		w = 0.02,
	})
	flushPlate(F, towerU1 + 0.2, 0.14, "36", 2.02)
	Dress.box(F, "RightPassageBack", h - 1.08, 1.32, 0.145, 1.54, 2.62, 0.04, {
		color = rgb(28, 30, 34),
	})
	Dress.box(
		F,
		"RightPassageFrame",
		h - 1.08,
		2.64,
		0.19,
		1.66,
		0.1,
		0.12,
		{ color = rgb(104, 108, 114), material = METAL }
	)

	-- 1층 짙은 남색 입체 간판 '변호사 김희수 법률사무소' (실버 베젤, 야간 점등, 전화 제외)
	local sm, sw = (shopU0 + shopU1) * 0.5, shopU1 - shopU0 + 0.15
	signBox(
		F,
		sm,
		3.04,
		0.21,
		sw,
		0.94,
		rgb(22, 34, 62),
		navy,
		{ { text = "변호사 김희수 법률사무소", color = WHITE, sy = 0.74, thick = 0.02 } },
		{ depth = 0.18, trim = 0.05, trimCol = rgb(184, 190, 202), lit = true, canvasH = 128 }
	)

	-- 2층 4칸 가로 리본창 + 3층 2개 창 + 창대·빗물 얼룩
	gridWindow(F, 1.05, 5.25, 7.6, 1.5, { frame = WHITE, glass = rgb(66, 102, 118), cols = 4 })
	Dress.box(F, "WinSill2F", 1.05, 4.46, 0.06, 7.7, 0.06, 0.14, stone)
	sillStain(F, 1.05, 4.42, 7.3, rgb(92, 92, 96), 0.014)
	gridWindow(F, -0.35, 8.45, 3.5, 1.55, { frame = WHITE, glass = rgb(66, 102, 118), cols = 3 })
	gridWindow(F, 3.55, 8.45, 2.2, 1.3, { frame = WHITE, glass = rgb(66, 102, 118), cols = 2 })
	sillStain(F, -0.35, 7.64, 3.4, rgb(92, 92, 96), 0.014)

	-- 서측(R) 측면창·우수관 + 정면 2층 환기구(wOff=0.0) + 옥상 설비
	for _, v in { 5.25, 8.45 } do
		gridWindow(R, -0.5, v, 2.0, 1.25, { frame = WHITE, glass = rgb(64, 92, 106), cols = 2 })
	end
	downpipe(R, -R.width * 0.5 + 0.25, 3.4, rgb(118, 122, 128), { wOff = 0.12 })
	downpipe(R, -R.width * 0.5 + 0.25, TOP + 0.45, rgb(118, 122, 128), { wOff = 0.0, vBot = 3.55 })
	wallUtils(F, {
		wOff = 0.0,
		vents = { { u = 4.95, v = 6.55, size = 0.24, louver = true } },
	})
	rooftopGear(b, TOP, {
		penthouse = {
			u = -h + 1.6,
			d = 4.2,
			su = 2.4,
			sd = 3.4,
			h = 2.4,
			look = stone,
			copingCol = rgb(104, 108, 114),
			doorFace = "right",
		},
		waterTank = { u = 2.2, d = b.D - 3.4, radius = 0.68, h = 1.45, standH = 0.55 },
		roofAC = { { u = 0.2, d = 5.5, count = 2 } },
	})
end

-- 10. 강남2길 54: 4층 대형 코너 오피스 '법조타운'(동·북 반원통 유리 계단탑 + 흑갈 화강석 현관 캐노피·안내판 + 전층 입체 법무/변호사 간판).
-- 주: rot=-83.2, facing="north" → b.front=동쪽(강남2길 남북지선, 25.2m), N=북쪽(강남2길 본선, 18.4m).
-- 근거: 1Ofi5pOWH61iZl84bGcroA(173°), tffQWSgEw42s6KLCkz7yCg(173°), r-4_cTuhMX_ZgcFUo-YXaA(173°),
-- FAdfVuzdNFQAbOP14lkcDQ(264°), dONVmCVM0maQrsOpUzmdtA(264°), rDXdPGzXqggr4NxXRsJUHw(264°)
Gangnam2["강남2길 54"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(154, 156, 160), family = "granite_panel" }
	local navy = rgb(34, 52, 108)
	local royalBlue = rgb(34, 86, 168)
	local royalViolet = rgb(78, 56, 126)
	local emerald = rgb(26, 82, 56)
	local tealGlass = rgb(54, 114, 134)
	local bronzeFrame = rgb(52, 46, 46)
	local b, hasShop, r0, r1, door = openGround(model, 9.2, 3.6, stone)
	if not b then
		return
	end
	local E = b.front -- 동면(25.2m): -u=남(계단탑), +u=북(북동 커튼월 코너)
	local N = faceToward(b, Vector3.new(0, 0, -1)) -- 북면(18.4m): -u=동(북동 커튼월), +u=서(계단탑)
	local he, hn, TOP = E.width / 2, N.width / 2, 13.8

	Dress.mass(E, "UpperBody", -he, he, 3.6, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.58, stone, rgb(98, 102, 110))

	-- 동면(E) 1층: 남쪽 반원통 계단탑 현관 + 3개 점포(행정사 남규덕·kt telecop·법무사 권기원, walkable door=9.2 보존)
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
		bronzeFrame,
		rgb(44, 62, 70)
	)
	doorDetail(E, door, {
		width = 1.85,
		height = 2.46,
		wOff = 0.14,
		frameCol = bronzeFrame,
		handleCol = rgb(214, 218, 222),
		walkable = true,
		double = true,
		stepH = 0.06,
		matCol = rgb(44, 48, 54),
	})
	local seU = -he + 1.95
	lawTowerEntrance(E, seU, 0.14)
	roundStairColumn(E, seU, 3.55, TOP, 2.25, -0.26)

	signBox(E, -5.4, 3.04, 0.21, 5.3, 0.92, rgb(20, 66, 44), emerald, {
		{
			text = '행정사 <font color="#E8C658">남규덕</font> 사무소',
			color = WHITE,
			sy = 0.68,
			thick = 0.02,
		},
	}, { depth = 0.18, trim = 0.045, trimCol = rgb(18, 56, 38), lit = true, canvasH = 128 })
	signBox(E, -0.35, 3.04, 0.21, 4.1, 0.92, rgb(204, 208, 214), rgb(238, 240, 242), {
		{
			text = '<font color="#C83630">kt</font> telecop',
			color = INK,
			sy = 0.7,
			thick = 0.02,
		},
	}, { depth = 0.18, trim = 0.045, trimCol = rgb(166, 170, 176), lit = true, canvasH = 128 })
	signBox(
		E,
		5.65,
		3.04,
		0.21,
		7.1,
		0.92,
		rgb(24, 38, 84),
		navy,
		{ { text = "법무사 권기원 사무소", color = WHITE, sy = 0.7, thick = 0.02 } },
		{ depth = 0.18, trim = 0.045, trimCol = rgb(20, 32, 72), lit = true, canvasH = 128 }
	)

	-- 동면(E) 2~4층 중앙 리본창 + 북동 코너 커튼월 + 2층 '영창필름' + 3층 '법조타운' + NE 세로 간판
	for _, v in { 5.3, 8.7, 12.1 } do
		gridWindow(E, -0.15, v, 15.6, 1.88, { frame = INK, glass = tealGlass, cols = 8 })
	end
	gridWindow(E, he - 2.1, 8.7, 3.7, 9.8, {
		frame = INK,
		glass = tealGlass,
		cols = 3,
		rows = 6,
	})
	signBox(
		E,
		he - 2.15,
		7.02,
		0.11,
		3.3,
		0.86,
		rgb(204, 208, 214),
		WHITE,
		{ { text = "영창필름", color = INK, sy = 0.72, thick = 0.02 } },
		{ depth = 0.16, trim = 0.04, trimCol = rgb(164, 170, 180), lit = true, canvasH = 128 }
	)
	signBox(
		E,
		-0.15,
		10.42,
		0.11,
		8.8,
		0.98,
		rgb(58, 42, 98),
		royalViolet,
		{ { text = "법조타운", color = WHITE, sy = 0.72, thick = 0.02 } },
		{ depth = 0.16, trim = 0.045, trimCol = rgb(50, 36, 86), lit = true, canvasH = 128 }
	)
	rectBlade(
		E,
		he - 0.14,
		5.65,
		0.62,
		3.6,
		navy,
		{ { text = "법무사\n권기원\n사무소", color = WHITE, sy = 0.74 } },
		{ frameCol = rgb(24, 38, 82), lit = true, canvasH = 128 }
	)

	-- 북면(N, 강남2길 본선): 좌 북동 커튼월 + 중 1~3층 법무/변호사 입체 간판(무문자 보드 전량 해소) + 우 반원통 계단탑
	glazing(N, -hn + 1.15, hn - 3.55, 0.14, 2.52, 7, bronzeFrame, rgb(44, 62, 70), true)
	acUnit(N, -hn + 0.56, 0.341, 0.12, { ground = true, scale = 0.9, hoseSide = 1 })
	signBox(
		N,
		-hn + 1.9,
		3.04,
		0.12,
		3.2,
		0.92,
		rgb(24, 38, 84),
		navy,
		{ { text = "법무사 권기원", color = WHITE, sy = 0.68, thick = 0.02 } },
		{ depth = 0.18, trim = 0.04, trimCol = rgb(20, 32, 72), lit = true, canvasH = 128 }
	)
	gridWindow(N, -hn + 1.9, 8.7, 3.2, 9.8, {
		frame = INK,
		glass = tealGlass,
		cols = 2,
		rows = 6,
	})
	signBox(
		N,
		0.35,
		3.04,
		0.12,
		10.2,
		0.96,
		rgb(24, 68, 138),
		royalBlue,
		{ { text = "법률사무소 변호사 강성구", color = WHITE, sy = 0.72, thick = 0.02 } },
		{ depth = 0.18, trim = 0.045, trimCol = rgb(20, 56, 118), lit = true, canvasH = 128 }
	)
	windowSticker(
		N,
		0.35,
		1.32,
		0.22,
		6.4,
		0.36,
		navy,
		{ { text = "법률사무소  변호사 강성구", color = WHITE, sy = 0.72 } },
		{ lit = false, solidGlass = true, canvasH = 104 }
	)
	for _, v in { 5.3, 8.7, 12.1 } do
		gridWindow(N, 0.35, v, 10.2, 1.88, { frame = INK, glass = tealGlass, cols = 6 })
	end
	signBox(
		N,
		-2.05,
		7.02,
		0.11,
		5.5,
		1.06,
		rgb(214, 218, 224),
		WHITE,
		{ { text = "법무법인 소예", color = navy, sy = 0.72, thick = 0.02 } },
		{ depth = 0.16, trim = 0.045, trimCol = rgb(164, 170, 180), lit = true, canvasH = 128 }
	)
	signBox(
		N,
		3.15,
		7.02,
		0.11,
		4.45,
		1.06,
		rgb(36, 62, 134),
		rgb(46, 74, 156),
		{ { text = "변호사 황재선", color = WHITE, sy = 0.72, thick = 0.02 } },
		{ depth = 0.16, trim = 0.045, trimCol = rgb(30, 50, 112), lit = true, canvasH = 128 }
	)
	signBox(
		N,
		0.35,
		10.42,
		0.11,
		9.8,
		1.0,
		rgb(58, 42, 98),
		royalViolet,
		{ { text = "법조타운 · 법률사무소", color = WHITE, sy = 0.7, thick = 0.02 } },
		{ depth = 0.16, trim = 0.045, trimCol = rgb(50, 36, 86), lit = true, canvasH = 128 }
	)

	local nwU = hn - 1.65
	lawTowerEntrance(N, nwU, 0.12)
	roundStairColumn(N, nwU, 3.55, TOP, 2.25, -0.26)
	flushPlate(N, 5.82, 0.12, "54", 0.92)
	rectBlade(
		N,
		hn - 0.14,
		5.65,
		0.62,
		3.4,
		navy,
		{ { text = "변호사\n강성구", color = WHITE, sy = 0.76 } },
		{ frameCol = rgb(24, 38, 82), lit = true, canvasH = 128 }
	)

	-- 후면 우수관(Side1F w=0.12 / UpperBody w=0.0 분리) + 동면 2~3층 환기구(wOff=0.0) + 옥상 설비
	downpipe(b.back, -b.back.width * 0.5 + 0.3, 3.6, rgb(118, 122, 128), { wOff = 0.12 })
	downpipe(
		b.back,
		-b.back.width * 0.5 + 0.3,
		TOP + 0.45,
		rgb(118, 122, 128),
		{ wOff = 0.0, vBot = 3.75 }
	)
	downpipe(b.right, b.right.width * 0.5 - 0.3, 3.6, rgb(118, 122, 128), { wOff = 0.12 })
	downpipe(
		b.right,
		b.right.width * 0.5 - 0.3,
		TOP + 0.45,
		rgb(118, 122, 128),
		{ wOff = 0.0, vBot = 3.75 }
	)
	wallUtils(E, {
		wOff = 0.0,
		vents = {
			{ u = -8.45, v = 6.95, size = 0.24, louver = true },
			{ u = -8.45, v = 10.35, size = 0.24, louver = true },
		},
	})
	rooftopGear(b, TOP, {
		penthouse = {
			u = -he + 2.4,
			d = 3.2,
			su = 3.4,
			sd = 3.8,
			h = 2.75,
			look = stone,
			copingCol = rgb(98, 102, 110),
			doorFace = "right",
		},
		waterTank = {
			u = 2.5,
			d = b.D - 4.2,
			style = "panel",
			radius = 0.95,
			h = 1.65,
			standH = 0.55,
		},
		guardrail = {
			height = 0.92,
			col = rgb(104, 108, 114),
			sides = { "back", "right" },
		},
		roofAC = {
			{ u = -2.0, d = 8.5, count = 3 },
			{ u = 5.5, d = 8.5, count = 2 },
		},
	})
end

-- 11. 강남2길 64: 3층 밝은 회색 화강석 사옥 '법무사 박세동 / 변호사 권영법'(북면 0.45m 후퇴 + 3면 곡면 북서 코너 + 청록 창·북면 화단).
-- 주: PAIRS2/64 의 회색 벽은 PerimeterBarrier(Z=-258)로, 본 사옥은 북면 0.45m 후퇴로 양측 보도와 >=0.30m 이격을 확보한다.
-- 근거: UujytnIHiRDXLAtr7QXvbA(173°), 9pZmOsoAGm7PG4OZ1BICaA(173°), cLsbz0aEG0V2yXdv9u0JAQ(173°),
-- FAdfVuzdNFQAbOP14lkcDQ(84°), D2A0Dxyy_ILysUCkyq7bOQ(173°)
Gangnam2["강남2길 64"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(174, 176, 180), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(58, 62, 68), family = "slate_stone" }
	local copingLook: Dress.Look = { color = rgb(104, 108, 114), material = METAL }
	local royalBlue = rgb(28, 56, 138)
	local darkNavy = rgb(26, 36, 62)
	local tealGlass = rgb(44, 108, 108)
	local gold = rgb(228, 178, 68)
	local crimson = rgb(156, 34, 34)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local SETBACK = if hasShop then 0.0 else 0.45

	local b: Dress.Building?
	local r0, r1, door = 0, 0, 2.5
	if hasShop then
		b, hasShop, r0, r1, door = openGround(model, 2.5, 3.6, stone)
	else
		b = safeOpen(model, { everything = true })
	end
	if not b then
		return
	end
	local F0, R, L, BK = b.front, b.right, b.left, b.back
	local F2: Dress.Face = {
		cf = F0.cf * CFrame.new(0, 0, -SETBACK * SPM),
		width = F0.width,
		parent = F0.parent,
	}
	local h, TOP = b.W / 2, 10.8
	local hr, hl = R.width / 2, L.width / 2
	local rad = 2.4
	local parapH = 0.52

	-- 0.45m 북측 후퇴 매스 + 북서(+u=h, 북측) 2.4m 반경 원호 코너 노치
	if hasShop then
		Dress.mass(F0, "UpperBodyE", -h, h - rad, 3.6, TOP, 0, b.D, stone)
		Dress.mass(F0, "UpperBodySW", h - rad, h, 3.6, TOP, rad, b.D, stone)
	else
		Dress.mass(F0, "MainBodyE", -h, h - rad, 0, TOP, SETBACK, b.D, stone)
		Dress.mass(F0, "MainBodySW", h - rad, h, 0, TOP, SETBACK + rad, b.D, stone)
	end

	-- 파라펫(후퇴 경계에 정확히 맞춤: 동·서·남·북 4변 + 옥상 슬래브)
	local parV = TOP + parapH * 0.5
	local parCapV = TOP + parapH + 0.04
	local bodyD = b.D - SETBACK
	Dress.box(F2, "ParapetN", -rad * 0.5, parV, -0.18, b.W - rad, parapH, 0.36, stone)
	Dress.box(
		F2,
		"ParapetCapN",
		-rad * 0.5,
		parCapV,
		-0.18,
		b.W - rad + 0.06,
		0.08,
		0.42,
		copingLook
	)
	Dress.box(BK, "ParapetS", 0, parV, -0.18, BK.width, parapH, 0.36, stone)
	Dress.box(BK, "ParapetCapS", 0, parCapV, -0.18, BK.width + 0.06, 0.08, 0.42, copingLook)
	Dress.box(L, "ParapetE", -SETBACK * 0.5, parV, -0.18, bodyD, parapH, 0.36, stone)
	Dress.box(
		L,
		"ParapetCapE",
		-SETBACK * 0.5,
		parCapV,
		-0.18,
		bodyD + 0.06,
		0.08,
		0.42,
		copingLook
	)
	Dress.box(
		R,
		"ParapetW",
		(SETBACK + rad) * 0.5,
		parV,
		-0.18,
		b.D - SETBACK - rad,
		parapH,
		0.36,
		stone
	)
	Dress.box(
		R,
		"ParapetCapW",
		(SETBACK + rad) * 0.5,
		parCapV,
		-0.18,
		b.D - SETBACK - rad + 0.06,
		0.08,
		0.42,
		copingLook
	)

	-- 3면 라운드 북서 코너(수직 원통 석재 코어 + 15°·45°·75° 3면 청록 곡면창)
	local cornerU = h - rad
	local cornerW = -(SETBACK + rad)
	local coreH = TOP + parapH
	local coreCyl = Dress.box(
		F0,
		"NWCornerCore",
		cornerU,
		coreH * 0.5,
		cornerW,
		coreH,
		rad * 2,
		rad * 2,
		stone,
		true
	)
	coreCyl.Shape = Enum.PartType.Cylinder
	coreCyl.CFrame = F0.cf
		* CFrame.new(Vector3.new(cornerU, coreH * 0.5, cornerW) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local coreCap = Dress.box(
		F0,
		"NWCornerCap",
		cornerU,
		parCapV,
		cornerW,
		0.08,
		rad * 2 + 0.08,
		rad * 2 + 0.08,
		copingLook
	)
	coreCap.Shape = Enum.PartType.Cylinder
	coreCap.CFrame = F0.cf
		* CFrame.new(Vector3.new(cornerU, parCapV, cornerW) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	local facetDist = rad
	for _, deg in { 15, 45, 75 } do
		local th = math.rad(deg)
		local fu = cornerU + facetDist * math.sin(th)
		local fw = cornerW + facetDist * math.cos(th)
		local facetFace: Dress.Face = {
			cf = F0.cf * CFrame.new(Vector3.new(fu, 0, fw) * SPM) * CFrame.Angles(0, th, 0),
			width = 1.28,
			parent = F0.parent,
		}
		Dress.box(facetFace, "CornerPlinth", 0, 0.36, 0.0, 1.26, 0.72, 0.14, darkBase)
		gridWindow(facetFace, 0, 1.62, 1.16, 1.76, {
			frame = INK,
			glass = tealGlass,
			cols = 1,
			rows = 1,
			w = -0.02,
		})
		for _, cv in { 5.2, 8.9 } do
			gridWindow(facetFace, 0, cv, 1.16, 1.92, {
				frame = INK,
				glass = tealGlass,
				cols = 1,
				rows = 2,
				w = -0.02,
			})
		end
	end

	-- 북면(F2) 중앙 출입부: 좌우 석재 기둥 + 유리·철골 캐노피(F2 기준 0.72m / 원경계 0.27m) + 낮은 석재 계단
	frontShopWall(
		F2,
		h,
		3.6,
		hasShop,
		r0,
		r1,
		door,
		-3.4,
		3.4,
		0.14,
		2.48,
		stone,
		INK,
		rgb(46, 78, 82)
	)
	doorDetail(F2, if hasShop then door else 0, {
		width = 1.95,
		height = 2.42,
		wOff = if hasShop then 0.14 else 0.06,
		frameCol = rgb(44, 48, 54),
		handleCol = rgb(214, 218, 222),
		walkable = hasShop,
		double = true,
		leafCol = rgb(46, 78, 82),
		stepH = 0.0,
		matCol = rgb(44, 48, 54),
	})
	for _, s in { -4.35, 4.35 } do
		Dress.box(F2, "CenterPier", s, TOP * 0.5, 0.14, 1.05, TOP, 0.28, stone)
	end
	Dress.box(F2, "EntryCanopy", 0, 2.74, 0.36, 7.2, 0.22, 0.72, {
		color = rgb(44, 48, 54),
		material = METAL,
	})
	for _, tu in { -3.1, 3.1 } do
		local rod = Dress.box(
			F2,
			"CanopyRod",
			tu,
			3.24,
			0.34,
			0.035,
			0.035,
			0.96,
			{ color = rgb(72, 76, 82), material = METAL },
			false
		)
		rod.CFrame = F2.cf
			* CFrame.new(Vector3.new(tu, 3.24, 0.34) * SPM)
			* CFrame.Angles(0.74, 0, 0)
	end
	Dress.box(F2, "EntryStep", 0, 0.14, 0.24, 7.4, 0.28, 0.48, darkBase, false)
	flushPlate(F2, -4.35, 0.28, "64", 1.98)

	-- 중앙부 간판: 1층 캐노피 전면 '변호사 권영법', 2층 유리 '법무사 박세동', 3층 금·적색 입체 '법무사 박세동'(전화 제외)
	signBox(
		F2,
		0,
		2.76,
		0.72,
		4.9,
		0.56,
		rgb(22, 30, 52),
		darkNavy,
		{ { text = "변호사 권영법", color = WHITE, sy = 0.74, thick = 0.02 } },
		{ depth = 0.14, trim = 0.035, trimCol = rgb(146, 152, 164), lit = true, canvasH = 104 }
	)
	gridWindow(F2, 0, 5.2, 6.5, 1.92, { frame = INK, glass = tealGlass, cols = 4 })
	windowSticker(
		F2,
		0,
		5.24,
		0.18,
		4.9,
		0.62,
		rgb(236, 240, 238),
		{ { text = "법무사   박세동", color = INK, sy = 0.72, thick = 0.02 } },
		{ lit = false, solidGlass = true, canvasH = 128 }
	)
	local f3dLabels: { Dress.Label } = {
		{ text = "법무사 박세동", color = gold, stroke = crimson, sy = 0.78, thick = 0.04 },
	}
	local f3dSign = Dress.sign(F2, 0, 7.18, 0.12, 5.8, 0.84, nil, f3dLabels, { lit = true })
	fitSignCanvas(f3dSign, 5.8, 0.84, f3dLabels, 128)
	gridWindow(F2, 0, 8.9, 6.5, 1.92, { frame = INK, glass = tealGlass, cols = 5 })

	-- 북면(F2) 동측 날개(-11.6..-5.2) + 서측 날개(+5.2..+9.6, 북서 라운드 코너와 자연 연결)
	glazing(F2, -11.6, -5.2, 0.72, 2.52, 4, INK, tealGlass, true)
	Dress.box(F2, "WingPlinthE", -8.4, 0.36, 0.1, 6.5, 0.72, 0.16, darkBase)
	for _, v in { 5.2, 8.9 } do
		gridWindow(F2, -8.4, v, 6.4, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	end
	glazing(F2, 5.2, 9.6, 0.72, 2.52, 3, INK, tealGlass, true)
	Dress.box(F2, "WingPlinthW", 7.4, 0.36, 0.1, 4.5, 0.72, 0.16, darkBase)
	for _, v in { 5.2, 8.9 } do
		gridWindow(F2, 7.4, v, 4.4, 1.92, { frame = INK, glass = tealGlass, cols = 3, rows = 2 })
	end
	windowSticker(
		F2,
		7.4,
		5.24,
		0.18,
		4.0,
		0.56,
		rgb(30, 42, 64),
		{ { text = "법무사 박세동 사무소", color = WHITE, sy = 0.7, thick = 0.02 } },
		{ lit = false, solidGlass = true, canvasH = 128 }
	)

	-- 북면 저층 화강석 화단 + LeafyGrass 관목 + 출입구 장식 강철 기둥(F2 w<=0.60, 대지 내)
	planterTrough(F2, -8.4, 0.34, 5.8, 4)
	planterTrough(F2, 7.35, 0.34, 3.8, 3)
	Dress.box(
		F2,
		"EntryAccentPost",
		4.95,
		1.45,
		0.52,
		0.14,
		2.9,
		0.14,
		{ color = rgb(52, 56, 62), material = METAL },
		false
	)

	-- 동·서 코너 돌출 세로 간판(북서: 청색 백테두리 '법무사 박세동 사무소 2층', 북동: 남색 '변호사 권영법')
	rectBlade(
		F2,
		-h + 0.16,
		3.45,
		0.56,
		2.8,
		darkNavy,
		{ { text = "변호사\n권영법", color = WHITE, sy = 0.76 } },
		{ frameCol = rgb(20, 28, 48), lit = true, canvasH = 128 }
	)
	rectBlade(
		F2,
		h - rad - 0.15,
		5.85,
		0.62,
		3.8,
		royalBlue,
		{ { text = "법무사\n박세동\n사무소\n2층", color = WHITE, sy = 0.74 } },
		{ frameCol = WHITE, lit = true, canvasH = 128 }
	)

	-- 서쪽 지선 도로면(R, 북서 라운드 코너 -3.35 남쪽부터 +5.40): 1~3층 청록 창 + 간판
	glazing(R, -3.2, 5.4, 0.72, 2.52, 5, INK, tealGlass, true)
	Dress.box(R, "WestPlinth", 1.1, 0.36, 0.1, 8.7, 0.72, 0.16, darkBase)
	signBox(
		R,
		-0.3,
		2.94,
		0.14,
		4.8,
		0.64,
		rgb(22, 30, 52),
		darkNavy,
		{ { text = "변호사 권영법", color = WHITE, sy = 0.72, thick = 0.02 } },
		{ depth = 0.16, trim = 0.04, trimCol = rgb(146, 152, 164), lit = true, canvasH = 104 }
	)
	gridWindow(R, 1.1, 5.2, 8.6, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	windowSticker(
		R,
		1.1,
		5.24,
		0.18,
		5.6,
		0.62,
		rgb(28, 38, 56),
		{ { text = "법무사 박세동 사무소", color = WHITE, sy = 0.7, thick = 0.02 } },
		{ lit = false, solidGlass = true, canvasH = 128 }
	)
	local r3dLabels: { Dress.Label } = {
		{ text = "법무사 박세동", color = gold, stroke = crimson, sy = 0.76, thick = 0.04 },
	}
	local r3dSign = Dress.sign(R, 0.6, 7.18, 0.12, 5.4, 0.8, nil, r3dLabels, { lit = true })
	fitSignCanvas(r3dSign, 5.4, 0.8, r3dLabels, 128)
	gridWindow(R, 1.1, 8.9, 8.6, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })

	-- 동쪽 측면(L, 후퇴 경계 내): 1~3층 청록 창
	glazing(L, -4.2, 4.6, 0.72, 2.52, 4, INK, tealGlass, true)
	Dress.box(L, "EastPlinth", 0.2, 0.36, 0.1, 8.9, 0.72, 0.16, darkBase)
	for _, v in { 5.2, 8.9 } do
		gridWindow(L, 0.2, v, 8.8, 1.92, { frame = INK, glass = tealGlass, cols = 4, rows = 2 })
	end

	-- 측면 남단 우수관 + 정면 설비(wOff=0.0) + 옥상 설비
	downpipe(R, hr - 0.3, TOP + 0.45, rgb(124, 128, 134), { wOff = 0.0 })
	downpipe(L, -hl + 0.3, TOP + 0.45, rgb(124, 128, 134), { wOff = 0.0 })
	wallUtils(F2, {
		wOff = 0.0,
		cctv = { u = -4.95, v = 3.35, yaw = -16 },
		vents = { { u = -11.75, v = 6.85, size = 0.22, louver = true } },
	})
	rooftopGear(b, TOP, {
		penthouse = {
			u = 0,
			d = b.D - 3.6,
			su = 4.2,
			sd = 3.4,
			h = 2.55,
			look = stone,
			copingCol = rgb(104, 108, 114),
			doorFace = "front",
		},
		waterTank = { u = -6.8, d = b.D - 3.2, radius = 0.72, h = 1.55, standH = 0.55 },
		roofAC = { { u = 6.2, d = 6.8, count = 3 } },
	})
end

return Gangnam2
