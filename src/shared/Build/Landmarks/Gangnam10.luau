--!strict
-- 강남10길 전 14동 (3·6·8·10·12·16·18·19-2·19-4·19-6·19-10·19-12·19-16·30번지 — AUDIT.md 12항목 + Part 3 간판 기준 전면 보수).
-- 근거: 로컬 풀사이즈 PAIRS2/Gangnam10__강남10길_{3,6,8,10,12,16,19-2,19-4,19-6,19-10,19-12,19-16}.jpg (12장)
--   + 네이버 거리뷰 24장면(8m3t5rmOXU · fVeymkLwy0 · 3TTuBb6NKY · 03Dm5tdi64 · m3gCqofJWQ · JukwE9rc-Z ·
--     BgtFirKXDE · MuZ9GA9Akt · Hf5S0xzEKM · UPncLXyuHs · bI90gj2PVj · fBzW4nZ_PJ · 4qNTgg-m0W · 0CCCZkW-5W ·
--     DSeAYIdPqF · EkT_ZKUmf5 · NGQkakviV6 · _Wmdu5uOOJ · oEEe3m2me6).
-- 원칙:
--   - AUDIT.md 핵심 결함 전면 해결: 대지 0.45~2.4m 단차·옹벽·담장·장식 대문·화강석 계단 실물 반영(보행 접근성 100% 확보,
--     강남10길 16 '카페, 맛있는식탁' ShopFloor 실내 보행 100% 보존, Gangnam10Street 차량·화분·전봇대와 0건 충돌).
--   - Part 3 간판 기준: 모든 간판 문자 높이 55~80% 확보, 글자 없는 색판(빈 간판) 0건, 창작 상호·전화·인물·번호판·URL·로고 0건.
--   - granite_panel 수동 줄눈 0건(d84a1fb 자동 600mm 줄눈), Dress.weld look.color 는 엄격히 Color3 만 전달.
--   - "Body"·"BalconyRail*"·구형 관목·Enum.Material.Glass 직접 사용 0건, Cylinder 축(Size.X=길이) 전수 검증.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(240, 240, 236)
local INK = rgb(30, 32, 36)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local CONCRETE = Enum.Material.Concrete
local NEON = Enum.Material.Neon
-- #220 자연 유리 톤(Dress.luau glassTone 과 자연 반사 조화)
local GLASS_BLUE = rgb(84, 134, 174)
local GLASS_DARK = rgb(72, 92, 104)
local GLASS_TEAL = rgb(76, 114, 122)
local WARM_BULB = rgb(255, 224, 168)

local Gangnam10 = {}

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
	opts: {
		everything: boolean?,
		doorAt: number?,
		noRoofGear: boolean?,
		facing: Vector3?,
	}
): Dress.Building?
	local body = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local pilotiFacing: Vector3? = nil
	if not hasMark and body and body:IsA("BasePart") then
		local bodyBot = (body.Position.Y - body.Size.Y * 0.5) / SPM
		local dir = opts.facing or body.CFrame.ZVector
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
		Dress.mass(b.front, "FillerL", -h, r0, 0, floorH, 0, b.D, look)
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

local function openGround(
	model: Model,
	doorTarget: number,
	floorH: number,
	look: Dress.Look,
	facingDir: Vector3?,
	skipFront: boolean?,
	skipMass: boolean?
): (Dress.Building?, boolean, number, number, number)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop
		then safeOpen(model, { doorAt = doorTarget, facing = facingDir })
		else safeOpen(model, { everything = true, facing = facingDir })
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
		if not skipFront then
			Dress.wall(b.front, "Front1F", r0, r1, 0, floorH, 0.14, look, {
				{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			})
			addFrontColliders(b.front, r0, r1, door, 2.52, look)
		end
		Dress.wall(b.left, "SideL1F", -b.left.width / 2, b.left.width / 2, 0, floorH, 0.12, look)
		Dress.wall(b.right, "SideR1F", -b.right.width / 2, b.right.width / 2, 0, floorH, 0.12, look)
		Dress.wall(b.back, "SideB1F", -b.back.width / 2, b.back.width / 2, 0, floorH, 0.12, look)
		return b, true, r0, r1, door
	else
		if not skipMass then
			Dress.mass(b.front, "Ground1F", -h, h, 0, floorH, 0, b.D, look)
		end
		return b, false, -h, h, doorTarget
	end
end

-- 후퇴(setback) 정면 생성: 옹벽/테라스 뒤로 물러선 본체용 Face 반환
local function shiftFace(f: Dress.Face, dz: number, newW: number?): Dress.Face
	return {
		cf = f.cf * CFrame.new(V(0, 0, dz) * SPM),
		width = newW or f.width,
		parent = f.parent,
	}
end

-- ── 정밀 건축 디테일 공용 헬퍼 ──────────────────────────────────────────────

-- 1) 사이딩·노출콘크리트 거푸집·옹벽 밝은 줄눈 전용(granite_panel 에는 절대 미사용!)
local function panelJoints(
	f: Dress.Face,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	color: Color3,
	wOff: number?
)
	local z = wOff or 0.008
	local look: Dress.Look = { color = color }
	local pieces: { BasePart } = {}
	local row = 0
	for v = v0, v1 + 0.02, dv do
		table.insert(pieces, Dress.box(f, "JointH", 0, v, z, f.width - 0.08, 0.022, 0.016, look))
		if du > 0 and v + dv <= v1 + 0.08 then
			local u = -f.width / 2 + 0.55 + (row % 2) * (du * 0.5)
			while u < f.width / 2 - 0.25 do
				table.insert(
					pieces,
					Dress.box(f, "JointV", u, v + dv * 0.5, z, 0.02, dv + 0.02, 0.016, look)
				)
				u += du
			end
		end
		row += 1
	end
	if #pieces >= 2 then
		local ok, u = pcall(Dress.weld, pieces, "PanelJointGrid", look)
		if ok and u then
			u.CanCollide = false
			u.CastShadow = false
			u.Parent = f.parent
		end
	end
end

-- 2) 용접 철제 난간·울타리(1파트, F2 빨래줄 오부착 방지를 위해 고유명만 사용)
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v0: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	horiz: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailBar", pu, pv, w, su, sv, 0.036, look))
	end
	if horiz then
		local rows = math.max(3, bars)
		for i = 0, rows - 1 do
			addP(u, v0 + 0.06 + (height - 0.12) * i / (rows - 1), width, 0.04)
		end
		for _, sx in { -width / 2, 0, width / 2 } do
			addP(u + sx, v0 + height / 2, 0.05, height)
		end
	else
		addP(u, v0 + 0.04, width, 0.04)
		addP(u, v0 + height - 0.03, width, 0.045)
		local n = math.max(3, bars)
		for i = 0, n do
			addP(u - width / 2 + width * i / n, v0 + height / 2, 0.026, height)
		end
	end
	local ok, rail = pcall(Dress.weld, pieces, name, look)
	if ok and rail then
		rail.CanCollide = false
		rail.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v0 + height - 0.03, w, width, 0.05, 0.05, look)
	end
end

-- 3) 장식 아치/다이아몬드 격자 철제 울타리 & 아치형 양개 대문(Dress.weld 1파트, look.color 엄격히 Color3!)
local function ornateFence(
	f: Dress.Face,
	name: string,
	u: number,
	v0: number,
	w: number,
	width: number,
	height: number,
	look: Dress.Look,
	style: "diamond" | "arch_gate" | "scallop"
)
	local pieces: { BasePart } = {}
	local function addBar(pu: number, pv: number, su: number, sv: number, rotZ: number?)
		local p = Dress.box(f, "OrnBar", pu, pv, w, su, sv, 0.036, look)
		if rotZ then
			p.CFrame = f.cf * CFrame.new(V(pu, pv, w) * SPM) * CFrame.Angles(0, 0, rotZ)
		end
		table.insert(pieces, p)
	end

	if style == "diamond" then
		-- ±45° 사선 교차 다이아몬드 격자(19-2 백색 마름모 격자, 16번지 2층 발코니 격자 실측!)
		addBar(u, v0 + 0.03, width, 0.045)
		addBar(u, v0 + height - 0.03, width, 0.045)
		local pitch = 0.24
		local steps = math.max(4, math.floor(width / pitch))
		local diagLen = math.min(height * 1.35, math.sqrt(pitch * pitch + height * height))
		local ang = math.atan2(pitch, height)
		for i = 0, steps - 1 do
			local cx = u - width * 0.5 + (i + 0.5) * (width / steps)
			addBar(cx, v0 + height * 0.5, 0.026, diagLen, ang)
			addBar(cx, v0 + height * 0.5, 0.026, diagLen, -ang)
		end
	elseif style == "arch_gate" then
		-- 상단 곡선 아치형 장식 양개 대문(19-6 청동 아치 대문 · 19-16 백색 장식 대문 실측!)
		local archRise = height * 0.22
		local sideH = height - archRise
		addBar(u, v0 + 0.05, width, 0.05)
		addBar(u, v0 + sideH * 0.52, width, 0.045)
		-- 중앙 문짝 맞닿음 수직 기둥 2개 + 좌우 외곽 기둥
		for _, sx in { -width * 0.5, -0.04, 0.04, width * 0.5 } do
			local ch = if math.abs(sx) < 0.1 then height else sideH
			addBar(u + sx, v0 + ch * 0.5, 0.048, ch)
		end
		-- 아치 상단 곡선 8분절 + 아치 높이에 맞춘 세로 살
		local nSeg = 8
		local prevX, prevY = -width * 0.5, sideH
		for k = 1, nSeg do
			local t = k / nSeg
			local nx = -width * 0.5 + width * t
			local ny = sideH + archRise * math.sin(t * math.pi)
			local mx, my = (prevX + nx) * 0.5, (prevY + ny) * 0.5
			local sl = math.sqrt((nx - prevX) ^ 2 + (ny - prevY) ^ 2) + 0.03
			addBar(u + mx, v0 + my, sl, 0.052, math.atan2(ny - prevY, nx - prevX))
			prevX, prevY = nx, ny
		end
		local nPick = math.max(10, math.floor(width / 0.19))
		for i = 1, nPick - 1 do
			local t = i / nPick
			local px = -width * 0.5 + width * t
			local topY = sideH + archRise * math.sin(t * math.pi)
			addBar(u + px, v0 + topY * 0.5, 0.024, topY)
			if i % 2 == 0 then
				addBar(u + px, v0 + topY - 0.14, 0.10, 0.10, math.rad(45))
			end
		end
	else
		-- 물결 아치 상단 장식 철제 울타리(19-4 · 19-6 · 19-12 · 19-16 담장 상단 실측!)
		addBar(u, v0 + 0.04, width, 0.045)
		addBar(u, v0 + height - 0.12, width, 0.04)
		addBar(u, v0 + height - 0.02, width, 0.038)
		local nPick = math.max(6, math.floor(width / 0.17))
		for i = 0, nPick do
			local px = u - width * 0.5 + width * i / nPick
			addBar(px, v0 + (height - 0.04) * 0.5, 0.024, height - 0.04)
			if i < nPick then
				local mx = px + (width / nPick) * 0.5
				addBar(mx, v0 + height - 0.07, 0.12, 0.10, math.rad(45))
			end
		end
	end

	local ok, welded = pcall(Dress.weld, pieces, name, look)
	if ok and welded then
		welded.CanCollide = style == "arch_gate"
		welded.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v0 + height * 0.5, w, width, height, 0.05, look)
	end
end

-- 4) 경사 계단 핸드레일(16번지 카페 계단 · 로비 계단 실측, Dress.weld 1파트)
local function slopedHandrail(
	f: Dress.Face,
	name: string,
	u: number,
	vBot: number,
	wBot: number,
	vTop: number,
	wTop: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local postH = 0.86
	local dw = wTop - wBot
	local dv = vTop - vBot
	local slopeLen = math.sqrt(dw * dw + dv * dv)
	-- f.cf 기준: +Z = 바깥(wBot > wTop), +Y = 위 -> 경사각은 X축 회전
	local pitch = math.atan2(dv, wBot - wTop)
	local midV = (vBot + vTop) * 0.5
	local midW = (wBot + wTop) * 0.5
	for _, offV in { postH, postH * 0.52 } do
		local bar =
			Dress.box(f, "SlopeBar", u, midV + offV, midW, 0.04, 0.04, slopeLen + 0.06, look)
		bar.CFrame = f.cf * CFrame.new(V(u, midV + offV, midW) * SPM) * CFrame.Angles(pitch, 0, 0)
		table.insert(pieces, bar)
	end
	for i = 0, 2 do
		local t = i / 2
		local pv = vBot + dv * t
		local pw = wBot + dw * t
		table.insert(
			pieces,
			Dress.box(f, "SlopePost", u, pv + postH * 0.5, pw, 0.04, postH, 0.04, look)
		)
	end
	local ok, rail = pcall(Dress.weld, pieces, name, look)
	if ok and rail then
		rail.CanCollide = false
		rail.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
	end
end

-- 5) 입체 창호(외틀 + 자연 반사유리 + 멀리언 + 석재 창대석 + 창대 아래 빗물 얼룩 + 선택 인방)
local function richWindow(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	h: number,
	frameCol: Color3,
	tint: Color3,
	opts: {
		cols: number?,
		rows: number?,
		wOff: number?,
		sillCol: Color3?,
		lintelCol: Color3?,
		stainCol: Color3?,
	}?
)
	local o = opts or {}
	local z = o.wOff or 0.04
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	Dress.box(f, "WinFrame", u, v, z, w + 0.12, h + 0.12, 0.09, frLook)
	Dress.box(f, "WindowGlass", u, v, z + 0.04, w, h, 0.025, { color = tint, reflect = 0.18 })
	local cols = o.cols or 2
	for i = 1, cols - 1 do
		Dress.box(f, "WinMullion", u - w / 2 + w * i / cols, v, z + 0.052, 0.05, h, 0.035, frLook)
	end
	local rows = o.rows or 1
	for j = 1, rows - 1 do
		Dress.box(f, "WinTransom", u, v - h / 2 + h * j / rows, z + 0.052, w, 0.05, 0.035, frLook)
	end
	local sillC = o.sillCol or rgb(172, 170, 166)
	Dress.box(
		f,
		"WinSill",
		u,
		v - h / 2 - 0.09,
		z + 0.05,
		w + 0.24,
		0.08,
		0.17,
		{ color = sillC, family = "granite_panel" }
	)
	local stain = Dress.box(
		f,
		"WinStain",
		u,
		v - h / 2 - 0.20,
		z - 0.025,
		w + 0.14,
		0.16,
		0.012,
		{ color = o.stainCol or rgb(96, 94, 90), material = CONCRETE }
	)
	stain.Transparency = 0.58
	stain.CastShadow = false
	if o.lintelCol then
		Dress.box(
			f,
			"WinLintel",
			u,
			v + h / 2 + 0.09,
			z + 0.03,
			w + 0.22,
			0.09,
			0.12,
			{ color = o.lintelCol, family = "granite_panel" }
		)
	end
end

-- 6) 정밀 출입문 세트
local function richDoor(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	w: number,
	h: number,
	doorLook: Dress.Look,
	frameCol: Color3,
	opts: {
		glass: boolean?,
		double: boolean?,
		handleCol: Color3?,
		matDepth: number?,
		noMat: boolean?,
	}?
)
	local o = opts or {}
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	local hwLook: Dress.Look = { color = o.handleCol or rgb(206, 208, 212), material = METAL }
	Dress.box(f, "DoorFrame", u, vBase + h * 0.5, wOff, w + 0.14, h + 0.10, 0.10, frLook)
	Dress.box(
		f,
		"DoorCloser",
		u + w * 0.22,
		vBase + h - 0.12,
		wOff + 0.06,
		0.26,
		0.07,
		0.06,
		hwLook
	)
	Dress.box(
		f,
		"DoorThreshold",
		u,
		vBase + 0.03,
		wOff + 0.06,
		w + 0.18,
		0.06,
		0.18,
		{ color = rgb(138, 138, 140), family = "granite_panel" }
	)
	if o.glass then
		Dress.box(
			f,
			"DoorGlass",
			u,
			vBase + h * 0.5 + 0.04,
			wOff + 0.045,
			w - 0.12,
			h - 0.18,
			0.03,
			{ color = GLASS_DARK, reflect = 0.22 }
		)
		Dress.box(f, "DoorTransom", u, vBase + h * 0.78, wOff + 0.06, w - 0.06, 0.06, 0.04, frLook)
		Dress.box(f, "DoorKickPlate", u, vBase + 0.14, wOff + 0.06, w - 0.08, 0.22, 0.025, hwLook)
	else
		Dress.box(
			f,
			"DoorLeaf",
			u,
			vBase + h * 0.5,
			wOff + 0.04,
			w - 0.06,
			h - 0.06,
			0.05,
			doorLook
		)
		Dress.box(f, "DoorKickPlate", u, vBase + 0.13, wOff + 0.07, w - 0.14, 0.20, 0.015, hwLook)
	end
	if o.double then
		Dress.box(f, "DoorCenterBar", u, vBase + h * 0.5, wOff + 0.06, 0.06, h - 0.08, 0.04, frLook)
		for _, du in { -0.11, 0.11 } do
			Dress.box(
				f,
				"DoorPushPlate",
				u + du * 1.8,
				vBase + 1.04,
				wOff + 0.065,
				0.10,
				0.34,
				0.015,
				hwLook
			)
			Dress.box(f, "DoorHandle", u + du, vBase + 1.04, wOff + 0.09, 0.035, 0.68, 0.05, hwLook)
		end
	else
		Dress.box(
			f,
			"DoorPushPlate",
			u + w * 0.30,
			vBase + 1.02,
			wOff + 0.072,
			0.11,
			0.32,
			0.015,
			hwLook
		)
		Dress.box(
			f,
			"DoorHandle",
			u + w * 0.34,
			vBase + 1.02,
			wOff + 0.095,
			0.035,
			0.24,
			0.05,
			hwLook
		)
	end
	if not o.noMat then
		local md = o.matDepth or 0.38
		Dress.box(f, "DoorMat", u, vBase + 0.012, wOff + md, math.min(w, 1.18), 0.02, 0.56, {
			color = rgb(62, 58, 54),
			material = Enum.Material.Fabric,
		})
	end
end

-- 7) 실외기 + 팬 그릴 + 벽 브라켓 + 보온 배관
local function acUnitAssembly(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	onBracket: boolean?
)
	local bodyLook: Dress.Look = { color = rgb(216, 218, 216), material = METAL }
	local grilleLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local pipeLook: Dress.Look =
		{ color = rgb(192, 192, 188), material = Enum.Material.SmoothPlastic }
	local hoseLook: Dress.Look = { color = rgb(58, 62, 68), material = Enum.Material.Rubber }
	local z = wOff + 0.17
	Dress.box(f, "ACUnit", u, vBase + 0.30, z, 0.78, 0.58, 0.32, bodyLook)
	Dress.box(f, "ACGrille", u - 0.12, vBase + 0.30, z + 0.165, 0.40, 0.40, 0.02, grilleLook)
	Dress.box(f, "ACFanHub", u - 0.12, vBase + 0.30, z + 0.178, 0.12, 0.12, 0.015, bodyLook)
	Dress.box(f, "ACPipe", u + 0.44, vBase + 0.46, wOff + 0.06, 0.07, 0.64, 0.07, pipeLook)
	Dress.box(f, "ACHose", u + 0.44, vBase + 0.18, wOff + 0.14, 0.05, 0.05, 0.22, hoseLook)
	Dress.box(f, "ACWallSleeve", u + 0.44, vBase + 0.78, wOff + 0.04, 0.12, 0.12, 0.06, pipeLook)
	if onBracket then
		local steel: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
		for _, du in { -0.28, 0.28 } do
			Dress.box(f, "ACBracket", u + du, vBase - 0.02, wOff + 0.16, 0.05, 0.05, 0.34, steel)
			Dress.box(
				f,
				"ACBracketWall",
				u + du,
				vBase - 0.14,
				wOff + 0.03,
				0.05,
				0.26,
				0.05,
				steel
			)
		end
	end
end

-- 8) 외벽 선홈통·도시가스 배관·계량기·통신함 (Downspout Cylinder 축 = Size.X = len 정정!)
local function utilityStack(f: Dress.Face, u: number, v0: number, v1: number, wOff: number)
	local pvc: Dress.Look = { color = rgb(168, 172, 176), material = METAL }
	local gas: Dress.Look = { color = rgb(210, 188, 88), material = METAL }
	local boxLook: Dress.Look = { color = rgb(198, 200, 202), material = METAL }
	local z = wOff + 0.05
	local midV = (v0 + v1) * 0.5
	local len = math.max(1.0, v1 - v0)
	local dp = Dress.box(f, "Downspout", u, midV, z, len, 0.09, 0.09, pvc)
	dp.Shape = Enum.PartType.Cylinder
	dp.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "GasRiser", u + 0.18, math.min(v1 - 0.8, midV), z, 0.04, len * 0.85, 0.04, gas)
	Dress.box(f, "GasMeter", u + 0.22, v0 + 1.42, z + 0.05, 0.22, 0.28, 0.15, boxLook)
	Dress.box(f, "GasMeterDial", u + 0.22, v0 + 1.44, z + 0.13, 0.12, 0.08, 0.02, {
		color = rgb(44, 52, 58),
	})
	Dress.box(f, "CableBox", u - 0.24, v0 + 1.92, z + 0.04, 0.24, 0.30, 0.12, {
		color = rgb(212, 214, 210),
		material = METAL,
	})
	Dress.box(f, "CableConduit", u - 0.24, v0 + 2.45, z, 0.03, 0.80, 0.03, pvc)
	for _, cv in { v0 + 1.1, midV, v1 - 0.9 } do
		Dress.box(f, "PipeClamp", u, cv, z, 0.13, 0.04, 0.11, { color = INK, material = METAL })
	end
end

local function cctvCam(f: Dress.Face, u: number, v: number, wOff: number)
	local body: Dress.Look = { color = rgb(228, 230, 230), material = METAL }
	local dark: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "CCTVBase", u, v, wOff + 0.03, 0.10, 0.10, 0.05, body)
	Dress.box(f, "CCTVArm", u, v - 0.02, wOff + 0.11, 0.04, 0.04, 0.14, dark)
	Dress.box(f, "CCTVBody", u, v - 0.04, wOff + 0.22, 0.11, 0.10, 0.20, body)
	Dress.box(f, "CCTVLens", u, v - 0.05, wOff + 0.325, 0.07, 0.07, 0.02, dark)
end

local function wallLantern(f: Dress.Face, u: number, v: number, wOff: number)
	local dark: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "LampArm", u, v + 0.06, wOff + 0.09, 0.06, 0.08, 0.16, dark)
	Dress.box(f, "LampHood", u, v + 0.12, wOff + 0.17, 0.18, 0.06, 0.18, dark)
	Dress.box(f, "LampGlow", u, v, wOff + 0.17, 0.12, 0.18, 0.12, {
		color = WARM_BULB,
		material = NEON,
	})
end

local function exhaustVent(f: Dress.Face, u: number, v: number, wOff: number)
	local steel: Dress.Look = { color = rgb(188, 192, 196), material = METAL }
	Dress.box(f, "VentFlange", u, v, wOff + 0.015, 0.26, 0.26, 0.02, steel)
	local hood = Dress.box(f, "ExhaustVent", u, v, wOff + 0.05, 0.08, 0.20, 0.20, steel)
	hood.Shape = Enum.PartType.Cylinder
	hood.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
end

local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3
)
	Dress.awning(f, u, v, su, out, drop, color)
	local ribLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	Dress.box(f, "AwningLedger", u, v + 0.02, 0.03, su + 0.06, 0.06, 0.05, ribLook)
	local nRibs = math.max(3, math.floor(su / 0.9) + 1)
	local len = math.sqrt(out * out + drop * drop)
	for i = 0, nRibs - 1 do
		local ru = u - su * 0.48 + su * 0.96 * i / (nRibs - 1)
		local rib = Dress.box(
			f,
			"AwningRib",
			ru,
			v - drop * 0.5 - 0.03,
			out * 0.5,
			0.035,
			0.04,
			len,
			ribLook
		)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop * 0.5 - 0.03, out * 0.5) * SPM)
			* CFrame.Angles(math.atan2(drop, out), 0, 0)
	end
end

local function shutterAssembly(
	f: Dress.Face,
	u: number,
	v0: number,
	wOff: number,
	su: number,
	sv: number,
	shutterLook: Dress.Look,
	boxLook: Dress.Look,
	opts: { yellowStripe: boolean?, centerPier: boolean? }?
)
	local o = opts or {}
	local trackLook: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	Dress.box(f, "ShutterLeaf", u, v0 + sv * 0.5, wOff + 0.04, su, sv, 0.07, shutterLook, true)
	Dress.box(f, "ShutterBox", u, v0 + sv + 0.16, wOff + 0.14, su + 0.20, 0.30, 0.28, boxLook, true)
	Dress.box(f, "ShutterBoxCap", u, v0 + sv + 0.32, wOff + 0.14, su + 0.24, 0.04, 0.32, trackLook)
	for _, s in { -1, 1 } do
		Dress.box(
			f,
			"ShutterTrack",
			u + s * (su * 0.5 + 0.04),
			v0 + sv * 0.5,
			wOff + 0.07,
			0.08,
			sv,
			0.10,
			trackLook
		)
	end
	Dress.box(f, "ShutterBottomBar", u, v0 + 0.06, wOff + 0.09, su, 0.10, 0.04, trackLook)
	Dress.box(f, "ShutterLock", u, v0 + 0.26, wOff + 0.095, 0.18, 0.10, 0.04, {
		color = rgb(202, 206, 210),
		material = METAL,
	})
	if o.centerPier then
		Dress.box(f, "ShutterCenterPier", u, v0 + sv * 0.5, wOff + 0.09, 0.24, sv, 0.12, boxLook)
	end
	local ribPieces: { BasePart } = {}
	local nRibs = math.max(5, math.floor(sv / 0.34))
	for r = 1, nRibs do
		table.insert(
			ribPieces,
			Dress.box(
				f,
				"ShutterRib",
				u,
				v0 + sv * r / (nRibs + 1),
				wOff + 0.085,
				su - 0.06,
				0.025,
				0.02,
				trackLook
			)
		)
	end
	local ok, ribs = pcall(Dress.weld, ribPieces, "ShutterSlats", trackLook)
	if ok and ribs then
		ribs.CanCollide = false
		ribs.CastShadow = false
		ribs.Parent = f.parent
	end
	if o.yellowStripe then
		Dress.box(f, "ShutterStripe", u, v0 + sv * 0.48, wOff + 0.095, su - 0.06, 0.10, 0.02, {
			color = rgb(224, 188, 44),
		})
	end
end

-- 실사 PBR 화분 식생 + 정원 직접 식재 헬퍼(구형 관목 0건!)
local function placeBedShrub(
	f: Dress.Face,
	name: string,
	u: number,
	vBase: number,
	wOff: number,
	sizeM: Vector3,
	kind: MeshTemplates.ShrubKind,
	tint: Color3?
)
	local plantCF = f.cf * CFrame.new(V(u, vBase, wOff) * SPM)
	local posM = plantCF.Position / SPM
	local look = plantCF.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = sizeM,
		yawRad = math.atan2(-look.X, -look.Z) + u * 1.1,
		kind = kind,
		color = tint or rgb(66, 112, 48),
		role = "LandmarkShrub",
		name = name,
		canCollide = false,
		castShadow = sizeM.Y > 0.7,
		sinkM = 0.02,
	})
end

local function placeYardTree(
	f: Dress.Face,
	kind: string,
	u: number,
	vBase: number,
	wOff: number,
	h: number
)
	local cf = f.cf * CFrame.new(V(u, vBase, wOff) * SPM)
	local posM = cf.Position / SPM
	MeshTemplates.place(
		kind,
		f.parent,
		{
			positionM = posM,
			targetHeightM = h,
			yawRad = u * 1.7 + wOff,
			role = "LandmarkTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)
end

local function pottedPlant(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	scale: number,
	potCol: Color3,
	kind: MeshTemplates.ShrubKind?,
	tint: Color3?
)
	local pw = 0.34 * scale
	local ph = 0.32 * scale
	Dress.box(f, "PlantPot", u, vBase + ph * 0.5, wOff, pw, ph, pw, {
		color = potCol,
		material = CONCRETE,
	})
	Dress.box(f, "PotRim", u, vBase + ph - 0.02, wOff, pw + 0.05, 0.05, pw + 0.05, {
		color = potCol,
		material = CONCRETE,
	})
	placeBedShrub(
		f,
		"PotShrub",
		u,
		vBase + ph - 0.02,
		wOff,
		V(0.46 * scale, 0.56 * scale, 0.46 * scale),
		kind or "pot_plant",
		tint or rgb(72, 118, 52)
	)
end

local function signLampRow(
	f: Dress.Face,
	u0: number,
	u1: number,
	v: number,
	wOff: number,
	n: number
)
	local armLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local headLook: Dress.Look = { color = rgb(222, 224, 222), material = METAL }
	for i = 0, n - 1 do
		local lu = u0 + (u1 - u0) * (i + 0.5) / n
		Dress.box(f, "SignLampArm", lu, v, wOff + 0.24, 0.03, 0.03, 0.46, armLook)
		Dress.box(f, "SignLampHead", lu, v - 0.02, wOff + 0.48, 0.22, 0.07, 0.14, headLook)
	end
end

local function addPlate(f: Dress.Face, u: number, v: number, num: string, wOff: number?)
	Dress.sign(f, u, v, wOff or 0.08, 0.42, 0.32, rgb(26, 64, 126), {
		{ text = "강남10길", color = WHITE, y = 0.24, sy = 0.26 },
		{ text = num, color = WHITE, y = 0.66, sy = 0.56, thick = 0.02 },
	}, { lit = false })
end

local function addRoofFinish(
	b: Dress.Building,
	topY: number,
	wallLook: Dress.Look,
	capCol: Color3,
	hasWaterTank: boolean?
)
	Dress.parapet(b, topY, 0.52, wallLook, capCol)
	local capLook: Dress.Look = { color = capCol, material = METAL }
	local steel: Dress.Look = { color = rgb(186, 190, 196), material = METAL }
	local sx = b.W * 0.24
	local sz = -b.D * 0.34
	Dress.box(b.front, "StairHead", sx, topY + 1.15, sz, 2.35, 2.30, 2.55, wallLook, true)
	Dress.box(b.front, "StairHeadCap", sx, topY + 2.36, sz, 2.55, 0.12, 2.75, capLook)
	Dress.box(b.front, "RoofAccessDoor", sx - 0.35, topY + 1.02, sz + 1.29, 0.88, 1.92, 0.06, {
		color = rgb(92, 98, 106),
		material = METAL,
	})
	Dress.box(b.front, "RoofDoorHood", sx - 0.35, topY + 2.04, sz + 1.44, 1.10, 0.08, 0.34, capLook)
	Dress.box(b.front, "StairHeadLouver", sx + 0.58, topY + 1.55, sz + 1.29, 0.62, 0.44, 0.05, {
		color = rgb(62, 66, 72),
		material = METAL,
	})
	if hasWaterTank ~= false then
		local tx = -b.W * 0.22
		local tz = -b.D * 0.62
		for _, lx in { -0.52, 0.52 } do
			for _, lz in { -0.52, 0.52 } do
				Dress.box(
					b.front,
					"TankLeg",
					tx + lx,
					topY + 0.38,
					tz + lz,
					0.08,
					0.76,
					0.08,
					capLook
				)
			end
		end
		Dress.box(b.front, "TankFrame", tx, topY + 0.78, tz, 1.32, 0.08, 1.32, capLook)
		local tank =
			Dress.box(b.front, "WaterTank", tx, topY + 1.56, tz, 1.48, 1.32, 1.32, steel, true)
		tank.Shape = Enum.PartType.Cylinder
		tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		local lid = Dress.box(b.front, "WaterTankLid", tx, topY + 2.34, tz, 0.14, 0.58, 0.58, steel)
		lid.Shape = Enum.PartType.Cylinder
		lid.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	for _, vx in { -b.W * 0.34, b.W * 0.04 } do
		local vp = Dress.box(
			b.front,
			"RoofVentPipe",
			vx,
			topY + 0.45,
			-b.D * 0.48,
			0.90,
			0.11,
			0.11,
			steel
		)
		vp.Shape = Enum.PartType.Cylinder
		vp.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
end

local function pitchedRoofGear(b: Dress.Building, eaveY: number, peakY: number, zOff: number?)
	local dz = zOff or 0
	local gutter: Dress.Look = { color = rgb(78, 82, 88), material = METAL }
	local steel: Dress.Look = { color = rgb(184, 188, 194), material = METAL }
	Dress.box(b.front, "EaveGutterF", 0, eaveY - 0.04, dz + 0.24, b.W + 0.36, 0.09, 0.10, gutter)
	Dress.box(b.back, "EaveGutterB", 0, eaveY - 0.04, 0.24, b.W + 0.36, 0.09, 0.10, gutter)
	local flue = Dress.box(
		b.front,
		"RoofChimney",
		b.W * 0.24,
		peakY - 0.15,
		-b.D * 0.62,
		1.15,
		0.16,
		0.16,
		steel
	)
	flue.Shape = Enum.PartType.Cylinder
	flue.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(b.front, "ChimneyCap", b.W * 0.24, peakY + 0.46, -b.D * 0.62, 0.28, 0.05, 0.28, steel)
	Dress.box(
		b.front,
		"AntennaMast",
		-b.W * 0.22,
		peakY + 0.45,
		-b.D * 0.45,
		0.04,
		1.35,
		0.04,
		steel
	)
	Dress.box(
		b.front,
		"AntennaBoom",
		-b.W * 0.22,
		peakY + 0.96,
		-b.D * 0.45,
		0.86,
		0.03,
		0.03,
		steel
	)
	Dress.box(
		b.front,
		"AntennaCross",
		-b.W * 0.22,
		peakY + 0.96,
		-b.D * 0.45,
		0.03,
		0.03,
		0.62,
		steel
	)
end

-- ── 3층 화강석 다가구 빌라(강남10길 6·10·12: PAIRS2 풀사이즈 실측 전면 보수) ──
-- granite_panel 은 600mm 줄눈 자동 렌더 → 수동 panelJoints 0건!
local function buildGraniteVilla3F(
	model: Model,
	cfg: {
		num: string,
		lobbyName: string,
		checkerCol: Color3,
		fasciaCol: Color3,
		mullionCol: Color3,
		doorFrameCol: Color3,
		glassCol: Color3,
		hasHeaderAc: boolean?,
		hasDoorPosters: boolean?,
		hasSteps: boolean?,
		hasPlantEdge10: boolean?,
		hasDividerRail12: boolean?,
		hasSilverDuct: boolean?,
		fullBrownChecker: boolean?,
		centerCheckerStrip: boolean?,
		hasBlueCornerStrip: boolean?,
	}
)
	-- PAIRS2 실측: 따뜻한 음영 회갈색 화강석(144,140,138) + 1층 짙은 브라운-차콜 석재 띠
	local stone: Dress.Look = { color = rgb(144, 140, 138), family = "granite_panel" }
	local darkBelt: Dress.Look = { color = cfg.fasciaCol, family = "slate_stone" }
	local checker: Dress.Look = { color = cfg.checkerCol, family = "granite_panel" }
	local b = openGround(model, 0, 3.4, stone, V(0.93, 0, 0.36))
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local TOP = 10.2

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, stone)
	addRoofFinish(b, TOP, stone, rgb(74, 72, 74), true)

	-- 수평 층간 석재 벨트(기초 + 1층 상부 두꺼운 다크 브라운 스톤 띠 + 2~3층 몰딩 + 4면 코니스)
	Dress.box(F, "BasePlinth", 0, 0.16, 0.04, b.W + 0.04, 0.32, 0.08, darkBelt)
	Dress.box(F, "Belt1FFascia", 0, 2.98, 0.05, b.W + 0.06, 0.56, 0.10, darkBelt)
	Dress.box(F, "Belt1F", 0, 3.38, 0.08, b.W + 0.12, 0.24, 0.16, darkBelt)
	Dress.box(F, "Belt2F", 0, 6.72, 0.04, b.W + 0.06, 0.16, 0.08, darkBelt)
	Dress.box(F, "BeltTop", 0, TOP - 0.14, 0.05, b.W + 0.08, 0.24, 0.10, darkBelt)
	for _, sf in { R, L, B } do
		Dress.box(sf, "SideBelt1F", 0, 3.38, 0.04, sf.width + 0.06, 0.26, 0.08, darkBelt)
		Dress.box(sf, "SideBeltTop", 0, TOP - 0.14, 0.04, sf.width + 0.06, 0.20, 0.08, darkBelt)
	end

	-- 1층 화강석 체커보드 패턴(PAIRS2/6·10·12 실측 밀도 100% 일치, 순수 Color3 1파트 용접!)
	local checkPieces: { BasePart } = {}
	local checkCol: Dress.Look = { color = cfg.checkerCol }
	if cfg.fullBrownChecker then
		-- 6번지(겔로스): 1층 좌측 전체 4행×6열 적갈/회갈 체커 화강석!
		for row = 0, 3 do
			for col = 0, 5 do
				if (row + col) % 2 == 0 then
					table.insert(
						checkPieces,
						Dress.box(
							F,
							"CheckTile",
							-h + 0.65 + col * 1.24,
							0.56 + row * 0.62,
							0.025,
							1.20,
							0.60,
							0.05,
							checkCol
						)
					)
				end
			end
		end
	elseif cfg.centerCheckerStrip then
		-- 10번지(오아시스): 1층 창 사이 4행×3열 진회/중회 체커 화강석!
		for row = 0, 3 do
			for col = 0, 2 do
				if (row + col) % 2 == 0 then
					table.insert(
						checkPieces,
						Dress.box(
							F,
							"CheckTile",
							-h + 2.85 + col * 0.78,
							0.56 + row * 0.60,
							0.025,
							0.76,
							0.58,
							0.05,
							checkCol
						)
					)
				end
			end
		end
	else
		-- 12번지(에이스): 1층 좌·중 4행×4열 진회/중회 체커 화강석!
		for row = 0, 3 do
			for col = 0, 3 do
				if (row + col) % 2 == 0 then
					table.insert(
						checkPieces,
						Dress.box(
							F,
							"CheckTile",
							-h + 2.55 + col * 0.88,
							0.56 + row * 0.60,
							0.025,
							0.86,
							0.58,
							0.05,
							checkCol
						)
					)
				end
			end
		end
	end
	if #checkPieces >= 2 then
		local okC, chkMesh = pcall(Dress.weld, checkPieces, "CheckTileGrid", checkCol)
		if okC and chkMesh then
			chkMesh.CanCollide = false
			chkMesh.CastShadow = false
			chkMesh.Parent = F.parent
		end
	end

	-- 1층 창호(PAIRS2 실측: 상하 비대칭 분할 흰 틀 창 + 짙은 창대)
	richWindow(F, -h + 1.55, 1.88, 1.92, 1.38, WHITE, GLASS_DARK, {
		cols = 3,
		rows = 2,
		sillCol = rgb(78, 76, 78),
	})
	richWindow(F, -h + 5.25, 1.88, 1.52, 1.38, WHITE, GLASS_DARK, {
		cols = 2,
		rows = 2,
		sillCol = rgb(78, 76, 78),
	})

	-- 우측 계단실 수직 커튼월 통창 + 좌우 석재 퀘인(6번지 적갈 교차, 10·12번지 브라운-골드 프레임!)
	local stairU = h - 1.38
	Dress.box(F, "StairBayFrame", stairU, 6.75, 0.05, 2.18, 6.60, 0.12, darkBelt)
	Dress.box(F, "StairBayGlass", stairU, 6.75, 0.105, 1.76, 6.32, 0.03, {
		color = cfg.glassCol,
		reflect = 0.26,
	})
	local stairMullLook: Dress.Look = { color = cfg.mullionCol, material = METAL }
	local stairMullPieces: { BasePart } = {}
	table.insert(
		stairMullPieces,
		Dress.box(F, "StairVertMullion", stairU, 6.75, 0.125, 0.07, 6.32, 0.05, stairMullLook)
	)
	for f = 0, 5 do
		table.insert(
			stairMullPieces,
			Dress.box(
				F,
				"StairTransom",
				stairU,
				3.65 + f * 1.24,
				0.125,
				1.80,
				0.08,
				0.05,
				stairMullLook
			)
		)
	end
	local okM, stairGrid = pcall(Dress.weld, stairMullPieces, "StairMullionGrid", stairMullLook)
	if okM and stairGrid then
		stairGrid.CanCollide = false
		stairGrid.Parent = F.parent
	end
	if cfg.hasBlueCornerStrip then
		-- 6·12번지 2~3층 좌측(남측) 모서리 선명한 파란 수직 유리 장식 띠(8m3t5rm:308 · yPIWBv:312 실측, reflect <= 0.04)
		Dress.box(F, "BlueCornerFrame", -h + 0.30, 6.72, 0.05, 0.58, 6.40, 0.10, stairMullLook)
		Dress.box(F, "BlueCornerGlass", -h + 0.30, 6.72, 0.105, 0.46, 6.26, 0.03, {
			color = rgb(38, 122, 198),
			reflect = 0.04,
		})
		local barPieces: { BasePart } = {}
		for _, bv in { 5.12, 6.72, 8.32 } do
			table.insert(
				barPieces,
				Dress.box(F, "BlueCornerBar", -h + 0.30, bv, 0.125, 0.56, 0.07, 0.04, stairMullLook)
			)
		end
		local okB, blueBars = pcall(Dress.weld, barPieces, "BlueCornerBars", stairMullLook)
		if okB and blueBars then
			blueBars.CanCollide = false
			blueBars.Parent = F.parent
		end
	end
	for q = 0, 6 do
		if q % 2 == 0 then
			Dress.box(
				F,
				"StairQuoinR",
				stairU + 1.16,
				3.82 + q * 0.94,
				0.04,
				0.38,
				0.54,
				0.08,
				checker
			)
		end
	end
	if cfg.hasSilverDuct then
		-- 6·12번지 1층 상단 흰색/은색 수평 배기 파이프(PAIRS2 실측: 로비 캐노피 위로 가로지름!)
		local duct = Dress.box(F, "LobbySilverDuct", -h + 5.6, 2.86, 0.18, 3.8, 0.18, 0.18, {
			color = rgb(214, 218, 222),
			material = METAL,
		})
		duct.Shape = Enum.PartType.Cylinder
	end

	-- 우측 빌라 매입 로비 현관(어두운 석재 띠 + 금색 틀 매입문 + 68% 크기 현판 + 번호판 + 계단)
	Dress.box(F, "LobbyPortalL", stairU - 1.06, 1.48, 0.12, 0.26, 2.96, 0.26, darkBelt, true)
	Dress.box(F, "LobbyPortalR", stairU + 1.06, 1.48, 0.12, 0.26, 2.96, 0.26, darkBelt, true)
	Dress.box(F, "LobbyHeader", stairU, 2.68, 0.13, 2.38, 0.56, 0.28, darkBelt, true)
	Dress.box(F, "LobbyCanopy", stairU, 2.98, 0.30, 2.48, 0.14, 0.62, darkBelt)
	Dress.box(F, "LobbyDownlight", stairU, 2.89, 0.36, 0.24, 0.04, 0.24, {
		color = WARM_BULB,
		material = NEON,
	})
	local doorBaseY = if cfg.hasSteps then 0.34 else 0.04
	richDoor(F, stairU, doorBaseY, 0.10, 1.76, 2.24, darkBelt, cfg.doorFrameCol, {
		glass = true,
		double = true,
		handleCol = cfg.doorFrameCol,
		matDepth = if cfg.hasSteps then 0.58 else 0.42,
	})
	if cfg.hasSteps then
		for st = 0, 2 do
			Dress.box(
				F,
				"LobbyStep",
				stairU,
				0.06 + st * 0.11,
				0.48 - st * 0.16,
				2.08,
				0.11,
				0.26,
				{ color = rgb(138, 134, 132), family = "granite_panel" },
				true
			)
		end
	end
	if cfg.hasDoorPosters then
		Dress.sign(F, stairU - 0.34, doorBaseY + 1.05, 0.19, 0.54, 0.68, rgb(238, 234, 222), {
			{ text = "빌라 안내\n입주민 전용", color = INK, sy = 0.68 },
		}, { lit = false })
		Dress.sign(F, stairU + 0.34, doorBaseY + 1.15, 0.19, 0.42, 0.48, rgb(232, 208, 72), {
			{ text = "생활안내", color = INK, sy = 0.72 },
		}, { lit = false })
	end
	-- 로비 현판(Part 3 간판 기준: 판 높이 74% 선명한 문자!)
	Dress.sign(F, stairU, 2.68, 0.28, 1.88, 0.40, cfg.fasciaCol, {
		{ text = cfg.lobbyName, color = rgb(236, 222, 184), sy = 0.74, thick = 0.028 },
	}, { lit = true })
	addPlate(F, stairU + 0.98, 2.15, cfg.num, 0.26)
	Dress.sign(F, stairU - 1.06, 2.18, 0.26, 0.26, 0.34, rgb(224, 184, 44), {
		{ text = "CCTV\n작동중", color = INK, sy = 0.72 },
	}, { lit = false })
	Dress.box(F, "IntercomPad", stairU - 1.04, 1.38, 0.26, 0.16, 0.28, 0.05, {
		color = rgb(198, 202, 206),
		material = METAL,
	})
	Dress.box(F, "MailboxBank", stairU - 1.62, 1.32, 0.10, 0.66, 0.56, 0.16, {
		color = rgb(186, 190, 194),
		material = METAL,
	})
	cctvCam(F, stairU - 1.25, 2.95, 0.06)
	wallLantern(F, -h + 0.38, 2.75, 0.05)

	if cfg.hasHeaderAc then
		acUnitAssembly(F, stairU - 0.35, 3.06, 0.08, true)
	end
	if cfg.hasPlantEdge10 then
		-- 10번지(오아시스) 우측 경계 낮은 턱 + 화분 선반대 + 백색 대야 화분 3개(PAIRS2/10 우측 실측, 8번지 포터 회피!)
		Dress.box(F, "PlotEdgeCurb10", h - 0.12, 0.14, 2.65, 0.22, 0.28, 4.90, {
			color = rgb(172, 170, 166),
			material = CONCRETE,
		}, true)
		local rackLook: Dress.Look = { color = rgb(146, 148, 152), material = METAL }
		Dress.box(F, "PlantRackTop", h - 0.18, 0.68, 0.78, 0.42, 0.04, 1.08, rackLook)
		Dress.box(F, "PlantRackMid", h - 0.18, 0.38, 0.78, 0.42, 0.04, 1.08, rackLook)
		for _, rz in { 0.28, 1.28 } do
			Dress.box(F, "PlantRackLeg", h - 0.18, 0.38, rz, 0.38, 0.62, 0.04, rackLook)
		end
		pottedPlant(F, h - 0.18, 0.70, 0.52, 0.56, rgb(168, 88, 62), "pot_plant")
		pottedPlant(F, h - 0.18, 0.70, 1.04, 0.52, rgb(216, 214, 208), "azalea", rgb(202, 84, 112))
		-- 백색 세면대/대야형 화분 3기(PAIRS2/10 우측 하단 실측!)
		for i, wz in { 2.05, 3.15, 4.25 } do
			local basin = Dress.box(F, "WashBasinPot", h - 0.16, 0.38, wz, 0.22, 0.44, 0.44, {
				color = if i == 2 then rgb(188, 52, 46) else rgb(228, 228, 224),
				material = Enum.Material.SmoothPlastic,
			})
			basin.Shape = Enum.PartType.Cylinder
			basin.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
			placeBedShrub(
				F,
				"BasinPlant",
				h - 0.16,
				0.48,
				wz,
				V(0.42, 0.42, 0.42),
				if i == 1 then "fern" else "boxwood",
				rgb(66, 114, 48)
			)
		end
	end
	if cfg.hasDividerRail12 then
		-- 12번지 우측 경계 깔끔한 낮은 콘크리트 담장(PAIRS2/12 실측: 상단 철제 난간 없음!)
		local railFace: Dress.Face = {
			cf = F.cf * CFrame.new(V(h + 0.12, 0, 2.55) * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			width = 4.4,
			parent = F.parent,
		}
		Dress.box(railFace, "PlotLowWall12", 0, 0.28, 0, 4.4, 0.56, 0.20, {
			color = rgb(166, 166, 162),
			material = CONCRETE,
		}, true)
	end

	-- 2~3층 정면 입체 창호 + 백색 추락방지 난간 + 원형 배기구
	for _, vy in { 5.2, 8.55 } do
		for _, ux in { -h + 1.55, -h + 4.75 } do
			richWindow(F, ux, vy, 1.58, 1.28, WHITE, GLASS_DARK, {
				cols = 2,
				sillCol = rgb(164, 162, 160),
				lintelCol = rgb(118, 116, 118),
			})
			weldedRail(F, "WindowGuard", ux, vy - 0.64, 0.15, 1.64, 0.50, 7, {
				color = rgb(228, 230, 232),
				material = METAL,
			})
		end
		richWindow(F, -h + 6.75, vy + 0.12, 0.66, 0.86, WHITE, GLASS_DARK, { cols = 1 })
		exhaustVent(F, -h + 3.22, vy + 0.35, 0.02)
	end

	-- 좌·우·배면 창호 + 배관·실외기·배기구·후면 보조문
	for _, sideF in { R, L } do
		for _, vy in { 1.85, 5.2, 8.55 } do
			richWindow(sideF, -2.6, vy, 1.45, 1.18, WHITE, GLASS_DARK, { cols = 2 })
			richWindow(sideF, 2.6, vy, 1.45, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		end
		exhaustVent(sideF, 0, 5.45, 0.02)
	end
	if cfg.hasBlueCornerStrip then
		utilityStack(L, b.D / 2 - 0.65, 0.2, TOP - 0.3, 0.02)
	else
		utilityStack(F, -h + 0.22, 0.2, TOP - 0.3, 0.02)
	end
	utilityStack(B, -h + 0.45, 0.2, TOP - 0.3, 0.02)
	richDoor(B, 0, 0.04, 0.05, 0.96, 2.08, { color = rgb(92, 96, 102), material = METAL }, INK)
	acUnitAssembly(B, -2.8, 0.12, 0.02, false)
	acUnitAssembly(B, 2.8, 0.12, 0.02, false)
	for _, vy in { 5.2, 8.55 } do
		richWindow(B, -1.8, vy, 1.5, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(B, 1.8, vy, 1.5, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(B, 0, vy + 0.32, 0.02)
	end
	pottedPlant(F, -h + 0.65, 0.0, 0.32, 0.90, rgb(158, 90, 66), "pot_plant")
	pottedPlant(F, stairU - 1.55, 0.0, 0.32, 0.82, rgb(206, 204, 198), "boxwood")
end

-- 1. 강남10길 6: 3층 따뜻한 회갈색 화강석 + 1층 적갈/회갈 체커 + 흰 배기덕트 + '겔로스' 로비
-- 근거: PAIRS2/Gangnam10__강남10길_6.jpg · AUDIT.md
Gangnam10["강남10길 6"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "6",
		lobbyName = "겔로스",
		checkerCol = rgb(138, 92, 82),
		fasciaCol = rgb(62, 50, 48),
		mullionCol = rgb(52, 50, 50),
		doorFrameCol = rgb(176, 146, 68),
		glassCol = rgb(72, 100, 112),
		hasSilverDuct = true,
		fullBrownChecker = true,
		hasBlueCornerStrip = true,
	})
end

-- 2. 강남10길 8: 2층 브라운-핑크 벽돌(rgb 128,92,80) 단독주택 + 전폭 2층 발코니·녹색 지붕 철제 캐노피 + 6m 깊은 앞정원 + 0.45m 기초단차
-- 근거: PAIRS2/Gangnam10__강남10길_8.jpg · AUDIT.md
Gangnam10["강남10길 8"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(128, 92, 80), family = "brick_red" }
	local trim: Dress.Look = { color = rgb(154, 148, 140), family = "painted_concrete" }
	local slate: Dress.Look = { color = rgb(72, 68, 70), family = "slate_stone" }
	local iron: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local ELEV = 0.45
	local b = openGround(model, -2.8, 3.4 + ELEV, brick, V(0.93, 0, 0.38), false, true)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2

	-- 0.45m 높인 화강석/콘크리트 기초 대지 + 1층(0.45..3.65) + 후퇴 2층(3.65..6.85)
	Dress.mass(F, "RaisedPlinth8", -h, h, 0, ELEV, -0.10, b.D, {
		color = rgb(168, 166, 162),
		family = "concrete_warm",
	})
	Dress.mass(F, "Ground1F", -h, h, ELEV, 3.65, 0, b.D, brick)
	Dress.mass(F, "Upper2F", -h, h, 3.65, 6.85, 1.15, b.D, brick)

	-- 전폭 2층 발코니(PAIRS2 실측: 브라운-핑크 벽돌 난간 + 중앙·우측 곡면형 돌출 베이, 흰 가로띠 제거!)
	Dress.box(F, "TerraceSlab", 0, 3.66, 0.30, b.W + 0.24, 0.14, 1.15, trim)
	Dress.box(F, "TerraceParapet", 0, 4.24, 0.68, b.W + 0.14, 0.98, 0.26, brick)
	Dress.box(F, "TerraceBayMid", 0.25, 4.24, 0.84, 3.80, 0.98, 0.22, brick)
	Dress.box(F, "TerraceBayR", 3.95, 4.24, 0.84, 2.75, 0.98, 0.22, brick)
	Dress.box(F, "TerraceCap", 0, 4.77, 0.72, b.W + 0.26, 0.09, 0.44, trim)
	for _, px in { -h + 0.18, -1.75, 2.10, h - 0.18 } do
		Dress.box(F, "TerracePilaster", px, 4.24, 0.76, 0.32, 1.04, 0.24, brick)
	end

	-- 2층 전폭 철제 프레임 + 녹색 반투명 지붕 캐노피(PAIRS2/8 실측: 좌우 처마 돌출 + 경사 지주!)
	local pPieces: { BasePart } = {}
	for _, px in { -h + 0.18, -2.0, 2.0, h - 0.18 } do
		table.insert(pPieces, Dress.box(F, "PergPost", px, 5.72, 0.78, 0.08, 1.88, 0.08, iron))
	end
	table.insert(pPieces, Dress.box(F, "PergBeamF", 0, 6.66, 0.86, b.W + 0.65, 0.09, 0.09, iron))
	for i = 0, 7 do
		local ux = -h - 0.15 + (b.W + 0.30) * i / 7
		table.insert(pPieces, Dress.box(F, "PergRafter", ux, 6.70, -0.15, 0.06, 0.07, 2.35, iron))
	end
	local perg = Dress.weld(pPieces, "RoofPergola", iron)
	perg.CanCollide = false
	perg.Parent = F.parent
	local shade = Dress.box(F, "PergolaCanopy", 0.0, 6.76, -0.10, b.W + 0.65, 0.05, 2.30, {
		color = rgb(44, 96, 62),
		material = Enum.Material.SmoothPlastic,
	})
	shade.Transparency = 0.24
	shade.CastShadow = false

	-- 좌중심 박공 지붕(u=-1.6, 폭 5.6m)
	local roofF: Dress.Face = {
		cf = F.cf * CFrame.new(V(-1.6, 0, -1.15) * SPM),
		width = 5.6,
		parent = F.parent,
	}
	Dress.gable(roofF, "GableF", 6.85, 5.6, 1.72, 0.24, brick)
	Dress.pitched(roofF, 5.6, b.D - 1.15, 6.85, 1.72, 0.26, slate)
	Dress.box(roofF, "RidgeCap", 0, 8.60, -(b.D - 1.15) / 2, 0.24, 0.12, b.D - 0.4, slate)
	pitchedRoofGear(b, 6.85, 8.60, -1.15)

	-- 1층 창·현관·계단 + 2층 후퇴 발코니 창
	richWindow(
		F,
		-3.65,
		ELEV + 1.55,
		1.50,
		1.32,
		WHITE,
		GLASS_DARK,
		{ cols = 2, sillCol = rgb(188, 182, 174) }
	)
	richWindow(F, 0.15, ELEV + 1.58, 2.95, 1.50, WHITE, GLASS_DARK, {
		cols = 3,
		rows = 2,
		sillCol = rgb(188, 182, 174),
	})
	richWindow(
		F,
		3.85,
		ELEV + 1.55,
		1.55,
		1.32,
		WHITE,
		GLASS_DARK,
		{ cols = 2, sillCol = rgb(188, 182, 174) }
	)
	richDoor(
		F,
		-1.95,
		ELEV,
		0.05,
		1.02,
		2.16,
		{ color = rgb(94, 62, 46), material = WOOD },
		WHITE,
		{ handleCol = rgb(206, 184, 112), noMat = true }
	)
	for st = 0, 2 do
		Dress.box(
			F,
			"DoorStep8",
			-1.95,
			0.075 + st * 0.15,
			0.62 - st * 0.22,
			1.42,
			0.15,
			0.24,
			trim,
			true
		)
	end
	Dress.box(F, "HouseMailbox", -1.25, ELEV + 1.38, 0.09, 0.24, 0.32, 0.12, {
		color = rgb(192, 48, 44),
		material = METAL,
	})
	wallLantern(F, -1.15, ELEV + 2.25, 0.04)
	wallLantern(F, 2.35, ELEV + 2.25, 0.04)
	richWindow(F, -1.8, 5.45, 2.15, 1.38, WHITE, GLASS_DARK, { cols = 2, wOff = -1.11 })
	richWindow(F, 2.1, 5.45, 1.95, 1.38, WHITE, GLASS_DARK, { cols = 2, wOff = -1.11 })
	utilityStack(F, h - 0.35, 0.2, 6.6, 0.02)
	acUnitAssembly(F, -h + 1.05, ELEV + 0.05, 0.05, false)
	addPlate(F, h - 0.65, ELEV + 2.35, "8", 0.08)

	-- 6m 깊은 우측 앞정원(PAIRS2/8 + AUDIT.md 실측: 좌측 Drive8Apron/포터 u<-1.1 완전 회피, Garden8Bed y=0.21 위 + Garden8Azalea/Hedge 완전 회피!)
	for _, st in
		{
			{ u = -0.3, w = 2.4, sz = V(0.75, 0.42, 0.62) },
			{ u = 1.2, w = 3.0, sz = V(0.88, 0.48, 0.68) },
			{ u = 2.6, w = 2.2, sz = V(0.78, 0.44, 0.64) },
			{ u = 5.0, w = 1.8, sz = V(0.72, 0.40, 0.58) },
		}
	do
		Dress.box(
			F,
			"GardenBoulder8",
			st.u,
			0.20 + st.sz.Y * 0.42,
			st.w,
			st.sz.X,
			st.sz.Y,
			st.sz.Z,
			{ color = rgb(124, 120, 114), family = "slate_stone" },
			true
		)
	end
	local gardenShrubs: { { u: number, w: number, sz: Vector3, k: MeshTemplates.ShrubKind, c: Color3 } } =
		{
			{ u = -0.2, w = 1.4, sz = V(1.35, 1.05, 1.35), k = "boxwood", c = rgb(58, 104, 44) },
			{ u = 1.2, w = 1.5, sz = V(1.55, 1.25, 1.45), k = "hedge", c = rgb(52, 98, 42) },
			{ u = 2.7, w = 1.3, sz = V(1.45, 1.15, 1.35), k = "azalea", c = rgb(198, 68, 92) },
			{ u = 4.4, w = 1.2, sz = V(1.35, 1.30, 1.35), k = "pine_dwarf", c = rgb(48, 92, 42) },
			{ u = 0.5, w = 2.9, sz = V(1.40, 0.95, 1.30), k = "azalea", c = rgb(208, 76, 98) },
			{ u = 2.3, w = 3.1, sz = V(1.65, 1.08, 1.45), k = "boxwood", c = rgb(62, 108, 46) },
			{ u = 5.3, w = 2.3, sz = V(1.25, 1.20, 1.25), k = "hedge", c = rgb(56, 102, 44) },
		}
	for _, gs in gardenShrubs do
		placeBedShrub(F, "Garden8Shrub", gs.u, 0.20, gs.w, gs.sz, gs.k, gs.c)
	end
	placeYardTree(F, "Tree_Deciduous", 4.3, 0.20, 1.9, 4.1)

	for _, sf in { L, R, B } do
		richWindow(sf, -2.2, 5.4, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 2.2, 5.4, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, ELEV + 1.55, 1.65, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 3.2, ELEV + 2.45, 0.02)
	end
	utilityStack(B, -h + 0.55, 0.2, 6.5, 0.02)
	acUnitAssembly(B, 2.4, 0.15, 0.04, false)
end

-- 3. 강남10길 3: 연보라-회색 수평 랩사이딩(rgb 168,166,178) + 0.85m 콘크리트 옹벽 화단·흰 배수관 + 좌측 파란 지붕 린투 + 'Delkor 델코배터리'
-- 근거: PAIRS2/Gangnam10__강남10길_3.jpg · 8m3t5rmOXU:100 · AUDIT.md
Gangnam10["강남10길 3"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(168, 166, 178), family = "metal_panel" }
	local charcoal: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local orange = rgb(228, 124, 34)
	local shutter: Dress.Look = { color = rgb(146, 150, 156), family = "metal_panel" }
	local tarpLook: Dress.Look = { color = rgb(62, 68, 76), material = Enum.Material.Fabric }
	local b = openGround(model, 0, 5.2, siding, V(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local hl = L.width / 2

	-- 수평 라일락-그레이 랩사이딩 리브(0.24m 간격, 수직선 없이 순수 수평 랩사이딩!)
	for _, sf in { L, F, R, B } do
		panelJoints(sf, 0.3, 5.0, 0.24, 0, rgb(128, 126, 138), 0.008)
	end
	Dress.box(F, "RoofOverhang", 0, 5.30, -b.D / 2, b.W + 0.55, 0.22, b.D + 0.55, charcoal, true)
	Dress.box(F, "RoofTrimCap", 0, 5.44, -b.D / 2, b.W + 0.62, 0.08, b.D + 0.62, {
		color = rgb(92, 96, 104),
		material = METAL,
	})
	for _, rz in { -3.2, -9.8 } do
		local rv = Dress.box(F, "RoofTurbine", 0, 5.64, rz, 0.42, 0.62, 0.62, {
			color = rgb(192, 196, 202),
			material = METAL,
		})
		rv.Shape = Enum.PartType.Cylinder
		rv.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 서측 강남10길 정면(L=WNW, 8m3t5rmOXU:100 실측): 'Delkor | 델코배터리 정진델코' + 작업장 차양 + 좌측 파란 린투
	local signL0, signL1 = -hl + 0.25, -0.4
	local signR0, signR1 = -0.4, hl - 0.25
	Dress.box(L, "SignCaseBack", 0, 4.24, 0.14, L.width - 0.36, 1.16, 0.20, charcoal)
	Dress.box(L, "SignFrameTop", 0, 4.82, 0.22, L.width - 0.32, 0.06, 0.14, {
		color = rgb(78, 82, 88),
		material = METAL,
	})
	Dress.box(L, "SignFrameBot", 0, 3.66, 0.22, L.width - 0.32, 0.06, 0.14, {
		color = rgb(78, 82, 88),
		material = METAL,
	})
	Dress.sign(L, (signL0 + signL1) / 2, 4.24, 0.26, signL1 - signL0, 1.02, orange, {
		{ text = "<i>Delkor</i>", color = INK, sy = 0.72, thick = 0.03 },
	}, { lit = true })
	Dress.sign(L, (signR0 + signR1) / 2, 4.24, 0.26, signR1 - signR0, 1.02, rgb(34, 38, 44), {
		{ text = "델코배터리", color = WHITE, y = 0.38, sy = 0.60, thick = 0.03 },
		{ text = "정진델코", color = rgb(206, 210, 214), y = 0.80, sy = 0.24 },
	}, { lit = true })
	signLampRow(L, -hl + 0.6, hl - 0.6, 4.94, 0.16, 4)

	Dress.box(L, "WorkCanopy", -0.3, 3.36, 0.44, L.width - 0.7, 0.18, 0.88, charcoal)
	Dress.box(L, "CanopyFascia", -0.3, 3.24, 0.86, L.width - 0.7, 0.14, 0.05, shutter)
	for _, pu in { -hl + 0.22, hl - 0.95 } do
		Dress.box(L, "CanopyPost", pu, 1.65, 0.78, 0.12, 3.30, 0.12, charcoal, true)
	end
	shutterAssembly(L, -hl + 2.35, 0.04, 0.04, 3.65, 2.92, shutter, charcoal)
	Dress.box(L, "CurtainRail", 0.78, 3.16, 0.22, 5.45, 0.06, 0.08, charcoal)
	local curtPieces: { BasePart } = {}
	for i = 0, 7 do
		local cu = -1.6 + i * 0.68
		local cz = 0.16 + (i % 2) * 0.09
		table.insert(curtPieces, Dress.box(L, "CurtFold", cu, 1.60, cz, 0.64, 3.08, 0.08, tarpLook))
	end
	local curt = Dress.weld(curtPieces, "WorkCurtain", tarpLook)
	curt.CanCollide = false
	curt.Parent = L.parent
	-- PAIRS2/3.jpg 좌측 끝 실측: 린투 코너 파란 곡면 지붕 차양 + 사무실 문(지붕이 F 좌측에서도 선명히 노출!)
	local blueLean = Dress.box(L, "BlueLeanToRoof", hl - 0.85, 3.05, 0.68, 2.25, 0.10, 1.38, {
		color = rgb(36, 94, 158),
		family = "roof_metal",
	})
	blueLean.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
	Dress.box(L, "BlueLeanPost", hl - 0.08, 1.48, 1.24, 0.10, 2.96, 0.10, charcoal, true)
	ribbedAwning(L, hl - 1.55, 2.78, 2.55, 0.56, 0.34, rgb(42, 92, 152))
	richDoor(
		L,
		hl - 2.15,
		0.04,
		0.05,
		0.98,
		2.12,
		{ color = rgb(36, 78, 128), material = METAL },
		WHITE,
		{ glass = true }
	)
	richWindow(L, hl - 0.92, 1.62, 1.12, 1.32, WHITE, GLASS_TEAL, { cols = 2 })
	addPlate(L, hl - 0.38, 2.86, "3", 0.12)
	cctvCam(L, -hl + 0.55, 3.10, 0.08)
	wallLantern(L, hl - 2.75, 2.55, 0.06)

	-- 남서측 강남11길 면(F=SSW, PAIRS2/3.jpg 정면 실측!): 0.85m 콘크리트 옹벽 + 흙 화단(w=0..1.42m, 도로 <1.89m) + 조밀 관목 + 경사 흰 배수관!
	local retainCol: Dress.Look = { color = rgb(148, 146, 142), family = "concrete_warm" }
	Dress.box(F, "SouthRetainWall", 0, 0.42, 1.32, b.W + 0.16, 0.84, 0.24, retainCol, true)
	Dress.box(F, "SouthRetainSideL", -b.W / 2 - 0.02, 0.42, 0.66, 0.20, 0.84, 1.36, retainCol, true)
	Dress.box(F, "SouthRetainSideR", b.W / 2 + 0.02, 0.42, 0.66, 0.20, 0.84, 1.36, retainCol, true)
	Dress.box(F, "SouthGardenSoil", 0, 0.40, 0.62, b.W - 0.08, 0.78, 1.24, {
		color = rgb(94, 76, 62),
		material = Enum.Material.Ground,
	}, true)
	-- 화단 위 조밀한 관목 + 백색 스티로폼 화분 + 좌측 경사 흰 PVC 배수관(PAIRS2/3.jpg 하단 실측!)
	placeBedShrub(
		F,
		"Garden3Shrub1",
		-1.4,
		0.78,
		0.65,
		V(1.35, 0.88, 1.15),
		"boxwood",
		rgb(62, 102, 46)
	)
	placeBedShrub(
		F,
		"Garden3Shrub2",
		0.1,
		0.78,
		0.68,
		V(1.55, 0.96, 1.18),
		"hedge",
		rgb(74, 108, 48)
	)
	placeBedShrub(
		F,
		"Garden3Shrub3",
		1.7,
		0.78,
		0.64,
		V(1.45, 0.90, 1.12),
		"boxwood",
		rgb(58, 98, 44)
	)
	placeBedShrub(
		F,
		"Garden3Shrub4",
		3.1,
		0.78,
		0.70,
		V(1.20, 0.82, 1.05),
		"azalea",
		rgb(198, 98, 126)
	)
	Dress.box(F, "FoamPlanter3", -2.35, 0.90, 0.78, 0.54, 0.24, 0.36, {
		color = rgb(228, 228, 224),
		material = Enum.Material.SmoothPlastic,
	})
	-- 경사 흰 PVC 배수관(벽 w=+0.12,y=0.96 -> 옹벽 밖 w=+1.48,y=0.36 로 하향 경사, 원통 Cylinder 축=Size.X=길이 정합!)
	local pvcLook: Dress.Look = {
		color = rgb(232, 234, 236),
		material = Enum.Material.SmoothPlastic,
	}
	local drainRun =
		Dress.box(F, "WhiteDrainRun", -b.W / 2 + 0.42, 0.66, 0.80, 1.48, 0.11, 0.11, pvcLook)
	drainRun.Shape = Enum.PartType.Cylinder
	drainRun.CFrame = F.cf
		* CFrame.new(V(-b.W / 2 + 0.42, 0.66, 0.80) * SPM)
		* CFrame.Angles(math.rad(24), math.pi / 2, 0)
	local drainTip =
		Dress.box(F, "WhiteDrainTip", -b.W / 2 + 0.42, 0.22, 1.48, 0.32, 0.11, 0.11, pvcLook)
	drainTip.Shape = Enum.PartType.Cylinder
	drainTip.CFrame = F.cf
		* CFrame.new(V(-b.W / 2 + 0.42, 0.22, 1.48) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)

	-- F면 실측 창호 배치(PAIRS2/3.jpg: 1층 3칸 대형창 + 우측 소형 2칸창, 2층 2칸 대형창 + 우측 상단 소형창)
	richWindow(F, -0.45, 1.98, 3.05, 1.58, WHITE, GLASS_TEAL, {
		cols = 3,
		sillCol = rgb(164, 168, 174),
	})
	richWindow(F, 3.25, 2.28, 0.72, 0.62, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, -1.15, 4.18, 2.55, 1.28, WHITE, GLASS_TEAL, { cols = 2 })
	richWindow(F, 2.15, 4.35, 1.15, 0.56, WHITE, GLASS_DARK, { cols = 2 })
	exhaustVent(F, 2.65, 2.85, 0.04)
	acUnitAssembly(F, -b.W / 2 + 0.78, 0.80, 0.08, false)
	utilityStack(F, b.W / 2 - 0.42, 0.80, 5.05, 0.04)

	-- 동·북면(R·B) 창호 + 보조출입문 + 배관
	richWindow(B, -1.4, 1.85, 2.0, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(B, 1.6, 3.85, 1.8, 1.15, WHITE, GLASS_DARK, { cols = 2 })
	exhaustVent(B, 2.4, 2.2, 0.03)
	richWindow(R, -3.0, 1.85, 2.2, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(R, 3.0, 1.85, 2.2, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richDoor(R, 0, 0.04, 0.05, 1.02, 2.12, charcoal, WHITE)
	utilityStack(R, -hl + 0.55, 0.2, 5.05, 0.03)
end

-- 4. 강남10길 10: 3층 따뜻한 회갈 화강석 + 다크 브라운 1층 띠 + 브라운-골드 계단실 + '오아시스' + 우측 경계 화분/대야 화분
-- 근거: PAIRS2/Gangnam10__강남10길_10.jpg · AUDIT.md
Gangnam10["강남10길 10"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "10",
		lobbyName = "오아시스",
		checkerCol = rgb(62, 60, 62),
		fasciaCol = rgb(60, 50, 48),
		mullionCol = rgb(164, 132, 68),
		doorFrameCol = rgb(172, 140, 68),
		glassCol = GLASS_BLUE,
		hasPlantEdge10 = true,
		centerCheckerStrip = true,
	})
end

-- 5. 강남10길 12: 3층 따뜻한 회갈 화강석 + 다크 브라운 1층 띠 + 브라운-골드 계단실 + 상단 실외기 + '에이스' + 경계 난간벽
-- 근거: PAIRS2/Gangnam10__강남10길_12.jpg · AUDIT.md
Gangnam10["강남10길 12"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "12",
		lobbyName = "에이스",
		checkerCol = rgb(64, 62, 66),
		fasciaCol = rgb(60, 50, 48),
		mullionCol = rgb(164, 132, 68),
		doorFrameCol = rgb(172, 140, 68),
		glassCol = rgb(118, 146, 158),
		hasHeaderAc = true,
		hasDoorPosters = true,
		hasSteps = true,
		hasSilverDuct = true,
		hasDividerRail12 = true,
		hasBlueCornerStrip = true,
	})
end

-- 6. 강남10길 16: 2층 노출콘크리트 카페 '카페, 맛있는식탁' (ShopFloor 실내 보행 100% 보존!)
-- 근거: PAIRS2/Gangnam10__강남10길_16.jpg · AUDIT.md
-- 보수: 노출콘크리트 음영+빗물 얼룩, 2층 좌측 개방 격자 발코니, 중앙 사각 베이창+난간, 검은 경사 계단난간, 둥근 측백 3그루, 자갈 주차장, 가짜 OPEN 제거!
Gangnam10["강남10길 16"] = function(model: Model)
	local conc: Dress.Look = { color = rgb(174, 174, 172), family = "painted_concrete" }
	local concShade: Dress.Look = { color = rgb(146, 148, 148), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(74, 76, 82), family = "slate_stone" }
	local darkMetal: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.4, conc, V(0.93, 0, 0.36), true)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local TOP = 7.0

	-- 1층 정면: 좌측 6칸 카페 통유리 + 0.44m 다크 그레이 벽돌 기단 + 카페 출입문(door≈3.2, 보행 완전 개방!)
	if hasShop then
		local g0 = math.max(-h + 0.45, r0 + 0.25)
		local g1 = math.min(door - 1.05, r1 - 0.25)
		local holes: { Dress.Hole } = {}
		if g1 - g0 > 0.4 then
			table.insert(holes, { u0 = g0, u1 = g1, v0 = 0.44, v1 = 2.68 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.68 })
		Dress.wall(F, "CafeFront1F", r0, r1, 0, 3.4, 0.14, conc, holes)
		addFrontColliders(F, r0, r1, door, 2.68, conc)
		if g1 - g0 > 0.4 then
			Dress.pane(F, (g0 + g1) / 2, 1.56, g1 - g0, 2.22, GLASS_DARK, 0.36)
			Dress.box(
				F,
				"CafePlinth",
				(g0 + g1) / 2,
				0.22,
				0.18,
				g1 - g0 + 0.12,
				0.44,
				0.16,
				plinth,
				true
			)
			for i = 0, 5 do
				Dress.box(
					F,
					"CafeMullion",
					g0 + (g1 - g0) * i / 5,
					1.56,
					0.16,
					0.055,
					2.26,
					0.06,
					darkMetal
				)
			end
			Dress.box(F, "CafeTransom", (g0 + g1) / 2, 2.30, 0.16, g1 - g0, 0.055, 0.06, darkMetal)
			for i = 0, 3 do
				local pu = g0 + (g1 - g0) * (i + 0.5) / 4
				Dress.box(F, "CafePendantCord", pu, 2.48, -0.35, 0.02, 0.44, 0.02, darkMetal)
				Dress.box(F, "CafePendant", pu, 2.22, -0.35, 0.16, 0.14, 0.16, {
					color = WARM_BULB,
					material = NEON,
				})
			end
		end
	else
		richWindow(F, -1.1, 1.56, b.W * 0.62, 2.22, INK, GLASS_DARK, { cols = 5 })
		richWindow(F, h - 1.75, 1.35, 1.75, 2.40, INK, GLASS_DARK, { cols = 2 })
		Dress.box(F, "CafePlinth", -1.1, 0.22, 0.08, b.W * 0.62, 0.44, 0.16, plinth, true)
	end

	-- 카페 출입문 진입 4단 화강석 계단(CanCollide=false 보행 무저항, w=0.18..1.10 -> CafeStep3 w=1.35와 완전 조화!) + 경사 블랙 난간
	for st = 0, 3 do
		Dress.box(
			F,
			"CafeEntryStep",
			door,
			0.04 + st * 0.08,
			1.04 - st * 0.24,
			2.12,
			0.08,
			0.26,
			plinth
		)
	end
	Dress.box(F, "CafeDoorMat", door, 0.22, 0.24, 1.10, 0.02, 0.46, {
		color = rgb(52, 54, 58),
		material = Enum.Material.Fabric,
	})
	slopedHandrail(F, "CafeSlopeRailL", door - 1.10, 0.04, 1.08, 0.34, 0.22, darkMetal)
	slopedHandrail(F, "CafeSlopeRailR", door + 1.10, 0.04, 1.08, 0.34, 0.22, darkMetal)

	-- 우측 별도 주택 로비 현관(PAIRS2/16 우측 실측: 콘크리트 캐노피 + 4단 계단 + 양측 경사 블랙 난간)
	if h - (door + 1.05) >= 1.05 then
		local lobU = h - 0.68
		Dress.box(F, "SideLobbyCanopy", lobU, 2.74, 0.36, 1.48, 0.16, 0.68, conc)
		richDoor(F, lobU, 0.32, 0.15, 0.96, 2.12, darkMetal, INK, {
			glass = true,
			noMat = true,
		})
		for st = 0, 3 do
			Dress.box(
				F,
				"SideLobbyStep",
				lobU,
				0.04 + st * 0.08,
				1.04 - st * 0.24,
				1.34,
				0.08,
				0.26,
				plinth
			)
		end
		slopedHandrail(F, "SideLobbySlopeRail", lobU + 0.66, 0.04, 1.08, 0.34, 0.22, darkMetal)
		Dress.sign(F, lobU, 1.24, 0.225, 0.36, 0.52, rgb(236, 236, 232), {
			{ text = "입주민\n안내", color = INK, sy = 0.68 },
		}, { lit = false })
	end
	-- 좌측 자갈 주차 마진 패드(Car_16 u=-3.09±1.0 우측 빈 구간 u=-1.35, Cafe16Drive y_top=0.17 위 flush, 0건 충돌!)
	local grav = Dress.box(F, "CafeGravelBay", -1.30, 0.185, 1.45, 1.35, 0.03, 2.30, {
		color = rgb(134, 130, 124),
		material = Enum.Material.Pebble,
	}, false)
	grav.CastShadow = false
	-- 둥글게 전정된 황록색 측백나무 3그루(PAIRS2/16 중앙 화단 실측, Cafe16Lawn y=0.19 위, CafeConifer w=3.0 뒤편 w=1.55)
	for i, cu in { -0.25, 0.55, 1.35 } do
		placeBedShrub(
			F,
			"CafeRoundCypress",
			cu,
			0.18,
			1.55,
			V(0.95, 1.32 + (i % 2) * 0.18, 0.95),
			"pine_dwarf",
			rgb(86, 132, 46)
		)
	end

	-- 2층 노출콘크리트 본체 + 거푸집 줄눈 + 수직 빗물 얼룩 + 암금속 '카페, 맛있는식탁' 입체 문자 + 조명 2등
	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, conc)
	panelJoints(F, 3.6, TOP - 0.2, 1.15, 1.85, rgb(138, 140, 138), 0.008)
	for _, sf in { R, L, B } do
		panelJoints(sf, 1.2, TOP - 0.2, 1.15, 2.2, rgb(138, 140, 138), 0.008)
	end
	-- PAIRS2/16 실측: 파라펫·창대 아래 자연스러운 노출콘크리트 수직 빗물 얼룩
	for _, su in { -4.4, -2.6, -0.8, 1.2, 3.0, 4.6 } do
		local dr = Dress.box(F, "ConcRainStain", su, 6.45, 0.015, 0.28, 0.88, 0.012, {
			color = rgb(116, 118, 116),
			material = CONCRETE,
		})
		dr.Transparency = 0.64
		dr.CastShadow = false
	end
	addRoofFinish(b, TOP, conc, rgb(48, 50, 56), true)
	Dress.box(F, "Belt2F", 0, 3.22, 0.10, b.W + 0.08, 0.14, 0.20, conc)
	Dress.sign(F, -0.45, 3.66, 0.12, 4.8, 0.72, nil, {
		{ text = "카페, 맛있는식탁", color = rgb(40, 42, 46), sy = 0.76, thick = 0.032 },
	}, { lit = true })
	signLampRow(F, -2.4, 1.6, 4.14, 0.04, 2)
	addPlate(F, door + 1.14, 2.22, "16", if hasShop then 0.21 else 0.09)
	cctvCam(F, -h + 0.55, 2.98, 0.16)
	wallLantern(F, -h + 0.35, 2.72, 0.14)
	wallLantern(F, door + 1.22, 2.72, 0.14)

	-- 2층 좌측 개방형 격자 발코니(PAIRS2/16 좌상단 실측: 깊은 음영 리세스 + 상부 개방 처마 프레임 + 암회색 다이아몬드 격자 난간!)
	local balcU = -h + 1.92
	Dress.box(F, "BalcVoidBack", balcU, 5.42, 0.03, 2.96, 2.48, 0.08, concShade)
	Dress.box(F, "BalcSoffitBeam", balcU, 6.62, 0.14, 3.06, 0.18, 0.32, conc)
	Dress.box(F, "BalcSidePierL", balcU - 1.50, 5.42, 0.14, 0.26, 2.52, 0.32, conc)
	Dress.box(F, "BalcSidePierR", balcU + 1.50, 5.42, 0.14, 0.26, 2.52, 0.32, conc)
	richWindow(F, balcU, 5.38, 2.15, 1.88, INK, GLASS_DARK, { cols = 2, wOff = 0.06 })
	ornateFence(F, "BalcLatticeL", balcU, 4.22, 0.22, 2.92, 0.94, darkMetal, "diamond")
	wallLantern(F, balcU - 1.05, 5.95, 0.08)

	-- 2층 중앙 사각 돌출/리세스 베이창 + 전폭 블랙 난간 + 우측 계단실 창
	Dress.box(F, "MidBayFrame", -0.1, 5.42, 0.10, 3.24, 2.08, 0.20, conc)
	richWindow(F, -0.1, 5.42, 3.00, 1.86, INK, GLASS_DARK, {
		cols = 3,
		wOff = 0.18,
		sillCol = rgb(146, 148, 150),
	})
	weldedRail(F, "CenterBayRail", -0.1, 4.48, 0.24, 3.04, 0.82, 12, darkMetal)
	richWindow(F, h - 1.48, 5.75, 1.65, 1.38, INK, GLASS_DARK, { cols = 3, rows = 2 })

	-- 1층 화분 + 측·배면 창호·설비
	pottedPlant(F, -h + 0.55, 0.0, 0.36, 0.90, rgb(158, 92, 66), "azalea", rgb(198, 72, 96))
	pottedPlant(F, door - 1.55, 0.0, 0.36, 0.85, rgb(92, 96, 102), "pot_plant")
	utilityStack(L, -3.5, 0.2, TOP - 0.3, 0.02)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.02)
	acUnitAssembly(B, -2.4, 0.12, 0.02, false)
	acUnitAssembly(B, 2.2, 0.12, 0.02, false)
	richDoor(B, 0, 0.04, 0.05, 0.96, 2.08, darkMetal, INK)
	for _, sf in { R, L, B } do
		richWindow(sf, -2.0, 5.2, 1.85, 1.38, INK, GLASS_DARK, { cols = 2 })
		richWindow(sf, 2.2, 5.2, 1.65, 1.38, INK, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.65, 0.02)
	end
end

-- 7. 강남10길 18: 1층 연회색 수평 랩사이딩 + 좌측 크림·황토 미장(가짜 좌측창 제거!) + 회색 스플릿 블록 기단 + 짙은 적갈 박공
-- 근거: fVeymkLwy0:296 · 3TTuBb6NKY:20 · PAIRS2/16 좌측 인접면
Gangnam10["강남10길 18"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(184, 188, 194), family = "metal_panel" }
	local cream: Dress.Look = { color = rgb(206, 198, 174), family = "dryvit" }
	local ochre: Dress.Look = { color = rgb(194, 172, 126), family = "dryvit" }
	local blockPlinth: Dress.Look = { color = rgb(138, 140, 142), family = "slate_stone" }
	local roofCol: Dress.Look = { color = rgb(104, 48, 46), family = "roof_metal" }
	local trimDark: Dress.Look = { color = rgb(58, 62, 68), material = METAL }
	local b = openGround(model, -2.5, 3.5, siding, V(0.94, 0, 0.34))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2

	-- 동측 도로면(F=ESE, fVeymkLwy0:296 실측): 좌측 스플릿 블록 기단(0..0.68) + 크림/황토 무창 벽, 우측 수평 랩사이딩 + 2칸 창 + 쌍실외기 + 2개 환기구
	Dress.box(F, "BaseBlockPlinth", 0, 0.34, 0.04, b.W + 0.06, 0.68, 0.08, blockPlinth)
	Dress.box(F, "WingCream", -h + 2.25, 2.52, 0.03, 4.3, 1.38, 0.06, cream)
	Dress.box(F, "WingOchre", -h + 2.25, 1.24, 0.03, 4.3, 1.18, 0.06, ochre)
	Dress.box(F, "WingDivider", -h + 2.25, 1.83, 0.065, 4.3, 0.07, 0.03, {
		color = rgb(156, 148, 124),
		family = "concrete_warm",
	})
	local lapPieces: { BasePart } = {}
	for i = 0, 10 do
		table.insert(
			lapPieces,
			Dress.box(F, "Lap", 2.05, 0.68 + i * 0.26, 0.05, 6.4, 0.036, 0.035, {
				color = rgb(154, 160, 168),
				material = METAL,
			})
		)
	end
	local laps = Dress.weld(lapPieces, "LapSidingRibs", { color = rgb(154, 160, 168) })
	laps.CanCollide = false
	laps.Parent = F.parent
	richWindow(F, 1.95, 2.05, 2.25, 1.28, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(158, 162, 166),
		wOff = 0.06,
	})
	acUnitAssembly(F, h - 0.85, 0.08, 0.06, false)
	acUnitAssembly(F, h - 1.90, 0.04, 0.06, false)
	exhaustVent(F, 0.35, 2.95, 0.05)
	exhaustVent(F, 3.85, 2.95, 0.05)
	wallLantern(F, -0.55, 2.65, 0.04)

	-- 남서측 골목면(L=SSW)
	Dress.box(L, "SouthPlinth", 0, 0.34, 0.035, L.width - 0.2, 0.68, 0.07, blockPlinth)
	Dress.box(L, "SouthCream", 0, 2.52, 0.025, L.width - 0.3, 1.38, 0.05, cream)
	Dress.box(L, "SouthOchre", 0, 1.24, 0.025, L.width - 0.3, 1.18, 0.05, ochre)
	richDoor(L, -2.2, 0.06, 0.06, 1.02, 2.12, { color = rgb(98, 72, 52), material = WOOD }, WHITE)
	ribbedAwning(L, -2.2, 2.52, 1.65, 0.48, 0.24, rgb(74, 80, 88))
	wallLantern(L, -1.42, 2.25, 0.06)
	richWindow(L, 2.0, 2.02, 2.05, 1.22, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	richWindow(L, 5.2, 2.02, 1.55, 1.12, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	utilityStack(L, -L.width / 2 + 0.45, 0.2, 3.3, 0.04)
	addPlate(L, L.width / 2 - 0.65, 1.82, "18", 0.09)
	pottedPlant(L, -0.75, 0.0, 0.34, 0.88, rgb(158, 92, 66), "pot_plant")
	pottedPlant(L, 0.15, 0.0, 0.34, 0.82, rgb(138, 140, 136), "boxwood")

	-- 저경사 박공지붕 + 짙은 슬레이트 처마 트림 + 북측 16번지 인접면(R)
	Dress.gable(F, "GableE", 3.5, b.W, 1.42, 0.24, siding)
	Dress.gable(B, "GableW", 3.5, b.W, 1.42, 0.24, siding)
	Dress.pitched(F, b.W, b.D, 3.5, 1.46, 0.26, roofCol)
	Dress.box(F, "RidgeCap", 0, 5.02, -b.D / 2, 0.22, 0.12, b.D + 0.52, trimDark)
	pitchedRoofGear(b, 3.5, 5.02)
	Dress.box(R, "NorthCreamWall", 0, 1.75, 0.02, R.width - 0.1, 3.46, 0.04, cream)
	Dress.box(R, "NorthPlinth", 0, 0.34, 0.045, R.width - 0.1, 0.68, 0.05, blockPlinth)
	richWindow(R, -3.2, 1.95, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	richWindow(R, 3.2, 1.95, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	exhaustVent(R, 0, 2.65, 0.03)
	richWindow(B, -2.0, 1.95, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(B, 2.0, 1.95, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2 })
	utilityStack(B, -h + 0.55, 0.2, 3.3, 0.03)
end

-- 8. 강남10길 19-16: 3.5층 성곽 배틀먼트 회색 화강석 빌라 '벨' + 코너/중앙 6행 흑체커 + 파란 린투 + 적벽돌 담장·백색 발루스터·백색 아치 대문 + 측백 3그루 + '우리동네힐링샵'
-- 근거: PAIRS2/Gangnam10__강남10길_19-16.jpg · JukwE9rc-Z:145/:235 · AUDIT.md
Gangnam10["강남10길 19-16"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(122, 124, 128), family = "granite_panel" }
	local blackGran: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local shutter: Dress.Look = { color = rgb(198, 200, 198), family = "metal_panel" }
	local yardBrick: Dress.Look = { color = rgb(138, 76, 62), family = "brick_red" }
	local whitePlaster: Dress.Look = { color = rgb(214, 212, 208), family = "painted_concrete" }
	local whiteIron: Dress.Look = { color = WHITE, material = METAL }
	local b = openGround(model, 0, 3.4, stone, V(-0.90, 0, 0.44))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local h = b.W / 2
	local hl = L.width / 2
	local TOP = 9.8

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 계단식 4층 다락 매스 + 성곽 스타일 배틀먼트(PAIRS2/19-16 상단 실측! 구형 CornerFinial 제거!)
	Dress.mass(F, "Attic4F", -h, h - 2.6, TOP, TOP + 2.35, 0, b.D * 0.72, stone)
	Dress.box(F, "AtticCap", -1.3, TOP + 2.40, -b.D * 0.36, b.W - 2.4, 0.14, b.D * 0.74, blackGran)
	-- 성곽 요철 배틀먼트(Attic4F 정면 + 우측 낮은 단차 파라펫)
	for i = 0, 5 do
		local mu = -h + 0.58 + i * 1.48
		if mu <= h - 2.95 then
			Dress.box(F, "CastleMerlon", mu, TOP + 2.74, -0.18, 0.78, 0.56, 0.36, stone, true)
			Dress.box(F, "CastleMerlonCap", mu, TOP + 3.05, -0.18, 0.84, 0.08, 0.42, blackGran)
		end
	end
	for _, mu in { h - 2.1, h - 0.8 } do
		Dress.box(F, "LowMerlon", mu, TOP + 0.76, -0.18, 0.72, 0.48, 0.36, stone, true)
		Dress.box(F, "LowMerlonCap", mu, TOP + 1.03, -0.18, 0.78, 0.08, 0.42, blackGran)
	end
	-- 좌측 코너 소형 원통형 포탑 장식(구형 Ball 대신 실린더 + 단차 캡!)
	local turret = Dress.box(F, "CornerTurret", -h - 0.08, TOP + 0.62, -0.25, 0.68, 0.56, 0.56, {
		color = rgb(148, 128, 132),
		material = METAL,
	})
	turret.Shape = Enum.PartType.Cylinder
	turret.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local tCap = Dress.box(F, "CornerTurretCap", -h - 0.08, TOP + 1.02, -0.25, 0.16, 0.34, 0.34, {
		color = rgb(132, 114, 118),
		material = METAL,
	})
	tCap.Shape = Enum.PartType.Cylinder
	tCap.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	richWindow(F, 0.65, TOP + 1.18, 1.38, 1.15, WHITE, GLASS_DARK, { cols = 2 })
	addRoofFinish(b, TOP, stone, rgb(42, 44, 48), true)

	-- 남서측(F, PAIRS2/19-16 정면 실측!): 중앙 6행 흑체커 + 좌측 모서리 6행 흑체커 + 파란 린투 창고
	for row = 0, 5 do
		for col = 0, 1 do
			if (row + col) % 2 == 0 then
				Dress.box(
					F,
					"FrontBlackCheck",
					-2.15 + col * 0.96,
					3.55 + row * 0.96,
					0.03,
					0.90,
					0.90,
					0.06,
					blackGran
				)
			end
		end
	end
	for row = 0, 5 do
		Dress.box(
			F,
			"FrontEdgeCheck",
			-h + 0.32,
			3.25 + row * 1.18,
			0.03,
			0.50,
			0.56,
			0.06,
			blackGran
		)
	end
	-- F면 1층 파란 지붕 린투 창고(w=0..0.95) + 실외기
	Dress.box(F, "BlueShedWall", 0.35, 1.25, 0.36, b.W - 1.1, 2.50, 0.72, whitePlaster, true)
	local bRoof = Dress.box(F, "BlueShedRoof", 0.35, 2.66, 0.50, b.W - 0.7, 0.10, 1.02, {
		color = rgb(40, 108, 178),
		family = "roof_metal",
	})
	bRoof.CFrame *= CFrame.Angles(math.rad(10), 0, 0)
	acUnitAssembly(F, 2.95, 2.74, 0.06, false)

	-- F면 2~3층 비대칭 창호
	richWindow(F, 0.75, 4.75, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, 2.95, 4.82, 0.72, 0.68, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, 0.75, 7.65, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, 2.35, 7.72, 0.68, 0.62, WHITE, GLASS_DARK, { cols = 1 })
	richWindow(F, 3.85, 7.55, 0.92, 2.15, WHITE, GLASS_TEAL, { cols = 1, rows = 2 })
	richWindow(F, 3.85, TOP + 0.15, 0.98, 0.88, WHITE, GLASS_DARK, { cols = 1 })

	-- PAIRS2/19-16 앞마당 전면 보수: 좌측 골목변 적벽돌 담장·백색 발루스터 + 백색 장식 아치 양개 대문 + 측백 3그루 + 디딤석!
	-- (F_out = SW(-0.90,+0.44), -h = NNW 강남10길 동지선 -> u=-h+2.05 부터 배치해 도로 아스팔트에서 >=+0.85m 100% 이격!)
	local laneWallFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(-h + 2.05, 0, 2.35) * SPM) * CFrame.Angles(0, -math.pi / 2, 0),
		width = 3.2,
		parent = F.parent,
	}
	Dress.box(laneWallFace, "YardBase1916", 0, 0.24, 0, 3.2, 0.48, 0.30, whitePlaster, true)
	Dress.box(laneWallFace, "YardBrick1916", 0, 0.74, 0, 3.2, 0.56, 0.26, yardBrick, true)
	Dress.box(laneWallFace, "YardCap1916", 0, 1.05, 0, 3.28, 0.06, 0.32, whitePlaster)
	for _, pu in { -1.45, 0.0, 1.45 } do
		Dress.box(laneWallFace, "YardPier1916", pu, 0.76, 0, 0.46, 1.52, 0.38, yardBrick, true)
		Dress.box(laneWallFace, "YardPierCap1916", pu, 1.56, 0, 0.54, 0.08, 0.44, whitePlaster)
	end
	ornateFence(laneWallFace, "WhiteBalustersA", -0.72, 1.08, 0, 1.02, 0.46, whiteIron, "scallop")
	ornateFence(laneWallFace, "WhiteBalustersB", 0.72, 1.08, 0, 1.02, 0.46, whiteIron, "scallop")
	-- 전면 모서리 대형 백색 장식 아치 양개 대문(u=-h+2.05..-h+4.95, w=3.95, 도로 >=+0.85m 완전 이격!)
	Dress.box(F, "GatePier1916L", -h + 2.05, 0.96, 3.95, 0.54, 1.92, 0.54, yardBrick, true)
	Dress.box(F, "GatePier1916LCap", -h + 2.05, 1.96, 3.95, 0.62, 0.09, 0.62, whitePlaster)
	Dress.box(F, "GatePier1916R", -h + 4.95, 0.96, 3.95, 0.54, 1.92, 0.54, yardBrick, true)
	Dress.box(F, "GatePier1916RCap", -h + 4.95, 1.96, 3.95, 0.62, 0.09, 0.62, whitePlaster)
	ornateFence(F, "WhiteOrnateGate1916", -h + 3.50, 0.06, 3.95, 2.36, 1.88, whiteIron, "arch_gate")
	-- 대문 앞 화강석 디딤석 4장 + 마당 안쪽 원뿔 측백나무 3그루 + 관목(PAIRS2/19-16 실측!)
	for r = 0, 1 do
		for c = 0, 1 do
			Dress.box(
				F,
				"GatePaver1916",
				-h + 2.95 + c * 1.10,
				0.02,
				4.45 + r * 0.52,
				0.86,
				0.04,
				0.42,
				{ color = rgb(146, 144, 140), family = "granite_panel" }
			)
		end
	end
	for idx, cu in { -h + 2.85, -h + 4.05, -h + 5.25 } do
		placeBedShrub(
			F,
			"Cypress1916",
			cu,
			0.02,
			1.95,
			V(1.05, 2.35 + (idx % 2) * 0.40, 1.05),
			"pine_dwarf",
			rgb(38, 76, 36)
		)
	end
	placeBedShrub(
		F,
		"YardBush1916",
		-h + 3.15,
		0.02,
		2.95,
		V(1.35, 1.05, 1.35),
		"boxwood",
		rgb(56, 98, 44)
	)

	-- 북서측 강남10길 정면(L=NNW): 흑체커 + 금색 '벨' + 원형 포트홀 + 삼각창 + 코너 선룸 '우리동네힐링샵' (sy=0.60!)
	for row = 0, 6 do
		for col = 0, 1 do
			if (row + col) % 2 == 0 then
				Dress.box(
					L,
					"BlackCheckL",
					-hl + 1.8 + col * 0.95,
					1.0 + row * 1.25,
					0.025,
					0.86,
					0.86,
					0.05,
					blackGran
				)
			end
		end
	end
	for row = 0, 6 do
		if row % 2 == 0 then
			Dress.box(
				L,
				"BlackCheckMid",
				0.95,
				1.0 + row * 1.25,
				0.025,
				0.82,
				0.82,
				0.05,
				blackGran
			)
		end
	end
	Dress.sign(L, -hl + 2.25, 4.45, 0.09, 0.72, 0.72, rgb(36, 34, 32), {
		{ text = "벨", color = rgb(218, 184, 102), sy = 0.76, thick = 0.03 },
	}, { lit = true })
	richWindow(L, -0.8, 1.75, 2.25, 1.32, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(124, 126, 130),
	})
	weldedRail(L, "WinGuard1F", -0.8, 1.10, 0.14, 2.30, 0.52, 8, {
		color = rgb(164, 168, 174),
		material = METAL,
	})
	richWindow(L, -0.8, 5.10, 2.25, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(L, -0.8, 8.20, 2.25, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	exhaustVent(L, -2.55, 5.45, 0.03)
	exhaustVent(L, -2.55, 8.55, 0.03)

	local port = Dress.box(L, "PortholeFrame", 2.0, 2.25, 0.05, 0.12, 1.12, 1.12, {
		color = WHITE,
		material = METAL,
	})
	port.Shape = Enum.PartType.Cylinder
	port.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local portG = Dress.box(L, "PortholeGlass", 2.0, 2.25, 0.095, 0.04, 0.92, 0.92, {
		color = GLASS_BLUE,
		reflect = 0.24,
	})
	portG.Shape = Enum.PartType.Cylinder
	portG.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.gable(
		{ cf = L.cf * CFrame.new(V(2.0, 0, 0.08) * SPM), width = 1.25, parent = L.parent },
		"TriWinFrame",
		7.65,
		1.25,
		1.05,
		0.10,
		{ color = rgb(48, 52, 58), material = METAL }
	)

	richWindow(L, hl - 2.15, 5.95, 2.55, 5.15, rgb(48, 54, 62), GLASS_BLUE, {
		cols = 2,
		rows = 4,
	})
	acUnitAssembly(L, 2.65, 0.10, 0.05, false)
	acUnitAssembly(L, 3.65, 0.10, 0.05, false)
	local boothU = hl - 1.55
	Dress.box(L, "SunroomFrame", boothU, 1.28, 0.30, 2.55, 2.48, 0.56, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(L, "SunroomCanopy", boothU, 2.58, 0.34, 2.68, 0.12, 0.66, {
		color = rgb(44, 118, 198),
		material = Enum.Material.SmoothPlastic,
	})
	Dress.box(L, "SunroomGlassL", boothU - 0.58, 1.88, 0.585, 1.02, 0.96, 0.025, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	Dress.box(L, "SunroomGlassR", boothU + 0.58, 1.88, 0.585, 1.02, 0.96, 0.025, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	Dress.box(L, "SunroomDoorHandle", boothU + 0.16, 1.12, 0.62, 0.03, 0.42, 0.04, {
		color = rgb(206, 210, 214),
		material = METAL,
	})
	Dress.box(L, "SunroomDoorMat", boothU + 0.58, 0.015, 0.72, 0.94, 0.02, 0.34, {
		color = rgb(88, 66, 52),
		material = Enum.Material.Fabric,
	})
	-- Part 3 간판 기준: 불투명 시트지 위 60% 크기 판독 가능 문자(이전 sy=0.26 -> 0.60!)
	Dress.box(L, "SunroomFrostL", boothU - 0.58, 0.74, 0.585, 1.04, 1.18, 0.02, {
		color = rgb(228, 232, 234),
	})
	Dress.box(L, "SunroomFrostR", boothU + 0.58, 0.74, 0.585, 1.04, 1.18, 0.02, {
		color = rgb(228, 232, 234),
	})
	Dress.sign(L, boothU - 0.58, 0.96, 0.61, 1.02, 0.48, rgb(232, 236, 238), {
		{ text = "우리동네힐링샵", color = rgb(44, 52, 58), sy = 0.60, thick = 0.025 },
	}, { lit = false })
	Dress.sign(L, boothU + 0.58, 0.96, 0.61, 1.02, 0.48, rgb(232, 236, 238), {
		{ text = "우리동네힐링샵", color = rgb(44, 52, 58), sy = 0.60, thick = 0.025 },
	}, { lit = false })
	utilityStack(L, hl - 0.10, 0.2, TOP - 0.3, 0.04)
	cctvCam(L, boothU - 1.38, 2.75, 0.06)
	addPlate(L, boothU - 1.48, 2.15, "19-16", 0.09)

	-- 동북측(B) & 남동측(R)
	shutterAssembly(B, -2.2, 0.04, 0.04, 3.65, 2.62, shutter, stone)
	wallLantern(B, -0.15, 2.75, 0.05)
	for _, vy in { 2.25, 5.20, 8.20 } do
		richWindow(B, 1.8, vy, 1.88, 1.28, WHITE, GLASS_DARK, { cols = 2 })
	end
	for i = 0, 5 do
		Dress.box(B, "CornerCheckR", -h + 0.55, 1.2 + i * 1.45, 0.025, 0.68, 0.74, 0.05, blackGran)
	end
	exhaustVent(B, 3.45, 5.55, 0.03)
	for _, sf in { R } do
		richWindow(sf, -2.2, 5.2, 1.65, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 2.2, 5.2, 1.65, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 8.2, 1.85, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.55, 0.02)
	end
	utilityStack(R, -hl + 0.55, 0.2, TOP - 0.3, 0.02)
end

-- 9. 강남10길 19-12: 0.45m 높인 정원 대지 위 적갈벽돌 단독주택 + 3.3m 앞마당·디딤석 + 골목변 벽돌 담장·백색 아치 울타리·백색 대문·빨간 우편함 + 옥상 태양광
-- 근거: PAIRS2/Gangnam10__강남10길_19-12.jpg · m3gCqofJWQ:147 · AUDIT.md (Pot_19_12 w=+1.56 뒤편 w=+1.08 밀착!)
Gangnam10["강남10길 19-12"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(142, 78, 58), family = "brick_red" }
	local creamBrick: Dress.Look = { color = rgb(188, 168, 134), family = "brick_beige" }
	local trim: Dress.Look = { color = rgb(214, 212, 206), family = "painted_concrete" }
	local solar: Dress.Look = { color = rgb(28, 38, 56), family = "metal_panel" }
	local whiteIron: Dress.Look = { color = WHITE, material = METAL }
	local ELEV = 0.45
	local SETBACK = 2.15 -- 본체를 뒤로 2.15m 물려 3.2m 앞마당 확보(Pot_19_12 w=+1.56 회피!)
	local b = openGround(model, 0, 3.85 + ELEV, brick, V(-0.40, 0, -0.92), false, true)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local HF = shiftFace(F, -SETBACK)
	local TOP = ELEV + 3.85

	-- 0.45m 높인 대지 테라스(w=-b.D..+0.82) + 뒤로 물러선 본체(w=-SETBACK..-b.D)
	Dress.mass(F, "Terrace1912", -h, h, 0, ELEV, -0.82, b.D, {
		color = rgb(156, 152, 146),
		family = "concrete_warm",
	})
	Dress.mass(F, "House1912", -h, h, ELEV, TOP, SETBACK, b.D, brick)

	-- 백색 처마 + 상부 적벽돌 파라펫 + 크림벽돌 상감 + 창·현관(HF 기준)
	Dress.box(HF, "CorniceTrim", 0, ELEV + 3.06, 0.15, b.W + 0.28, 0.18, 0.36, trim)
	Dress.box(HF, "UpperBrickBand", 0, ELEV + 3.54, 0.13, b.W + 0.20, 0.74, 0.30, brick)
	Dress.box(HF, "ParapetTopCap", 0, ELEV + 3.95, 0.13, b.W + 0.24, 0.10, 0.34, trim)
	Dress.box(HF, "CreamInlay", 1.45, ELEV + 1.48, 0.025, 1.38, 2.38, 0.05, creamBrick)
	richWindow(HF, 1.45, ELEV + 2.28, 1.28, 0.80, WHITE, GLASS_DARK, { cols = 2, wOff = 0.06 })
	richWindow(HF, -1.65, ELEV + 1.85, 1.65, 1.22, WHITE, GLASS_DARK, { cols = 2 })
	richDoor(
		HF,
		-0.15,
		ELEV + 0.04,
		0.05,
		0.98,
		2.12,
		{ color = rgb(94, 62, 44), material = WOOD },
		WHITE
	)
	wallLantern(HF, -0.85, ELEV + 2.35, 0.04)
	utilityStack(HF, h - 0.35, ELEV + 0.1, TOP - 0.2, 0.03)
	acUnitAssembly(B, -1.8, ELEV + 0.08, 0.04, false)

	-- 옥상 경사 태양광 PV + 태양열 온수탱크(PAIRS2/19-12 좌상단 실측!)
	for _, px in { -2.2, 0, 2.2 } do
		Dress.box(
			HF,
			"SolarPostF",
			px,
			TOP + 0.50,
			-1.15,
			0.09,
			1.05,
			0.09,
			{ color = INK, material = METAL }
		)
		Dress.box(
			HF,
			"SolarPostB",
			px,
			TOP + 0.80,
			-2.65,
			0.09,
			1.65,
			0.09,
			{ color = INK, material = METAL }
		)
	end
	local solarTilt = math.atan2(0.60, 1.50)
	local solarBaseCF = HF.cf
		* CFrame.new(V(0, TOP + 1.325, -1.90) * SPM)
		* CFrame.Angles(solarTilt, 0, 0)
	local pFrame = Dress.box(HF, "SolarFrame", 0, TOP + 1.355, -1.90, 5.72, 0.06, 2.42, {
		color = rgb(186, 190, 196),
		material = METAL,
	})
	pFrame.CFrame = solarBaseCF * CFrame.new(0, 0.03 * SPM, 0)
	local panel = Dress.box(HF, "SolarPanel", 0, TOP + 1.43, -1.90, 5.6, 0.09, 2.30, solar)
	panel.CFrame = solarBaseCF * CFrame.new(0, 0.105 * SPM, 0)
	local stank = Dress.box(HF, "SolarThermalTank", -1.9, TOP + 1.84, -3.35, 1.65, 0.44, 0.44, {
		color = rgb(192, 196, 202),
		material = METAL,
	})
	stank.Shape = Enum.PartType.Cylinder
	Dress.box(HF, "RoofInverter", 2.95, TOP + 0.42, -2.85, 0.48, 0.56, 0.24, {
		color = rgb(208, 212, 214),
		material = METAL,
	})

	-- 골목변 적벽돌 담장 + 백색 기초턱 + 석재 캡 기둥 + 백색 아치 장식 울타리 + 좌측 백색 대문·계단 + 빨간 우편함(w=+0.82, Pot_19_12 +0.27m 이격!)
	local wallW = 0.82
	Dress.box(F, "YardBase1912", 0.72, 0.16, wallW, b.W - 2.1, 0.32, 0.28, trim, true)
	Dress.box(F, "YardWall1912", 0.72, 0.62, wallW, b.W - 2.15, 0.64, 0.24, brick, true)
	Dress.box(F, "YardCap1912", 0.72, 0.97, wallW, b.W - 2.08, 0.06, 0.30, trim)
	for _, px in { -h + 0.32, -h + 1.88, 0.72, h - 0.32 } do
		Dress.box(F, "YardPier1912", px, 0.78, wallW, 0.46, 1.56, 0.36, brick, true)
		Dress.box(F, "YardPierCap1912", px, 1.60, wallW, 0.54, 0.08, 0.42, trim)
	end
	ornateFence(
		F,
		"WhiteFence1912A",
		(-h + 1.88 + 0.72) * 0.5,
		1.00,
		wallW,
		2.75,
		0.52,
		whiteIron,
		"scallop"
	)
	ornateFence(
		F,
		"WhiteFence1912B",
		(0.72 + h - 0.32) * 0.5,
		1.00,
		wallW,
		2.90,
		0.52,
		whiteIron,
		"scallop"
	)
	-- 좌측 백색 아치 정원 대문 + 3단 화강석 진입 계단(보행 접근 100%!) + 빨간 우편함 + 번호판
	ornateFence(F, "WhiteGate1912", -h + 1.10, 0.06, wallW, 1.08, 1.48, whiteIron, "arch_gate")
	for st = 0, 2 do
		Dress.box(
			F,
			"GateStep1912",
			-h + 1.10,
			0.075 + st * 0.15,
			wallW - 0.22 - st * 0.28,
			1.18,
			0.15,
			0.28,
			trim,
			true
		)
	end
	Dress.box(F, "Mailbox1912", -h + 1.88, 1.08, wallW + 0.22, 0.26, 0.36, 0.12, {
		color = rgb(196, 46, 42),
		material = METAL,
	})
	addPlate(F, -h + 0.32, 1.24, "19-12", wallW + 0.20)
	-- 3.2m 앞마당 디딤석 + 화단 식재(m3gCqofJWQ:147 실측!)
	for k = 0, 3 do
		Dress.box(
			F,
			"GardenStepStone1912",
			-h + 1.35 + k * 0.65,
			ELEV + 0.02,
			0.18 - k * 0.52,
			0.62,
			0.04,
			0.46,
			{ color = rgb(138, 136, 132), family = "granite_panel" }
		)
	end
	placeBedShrub(
		F,
		"Garden1912Bush1",
		0.5,
		ELEV,
		-0.35,
		V(1.35, 0.92, 1.25),
		"boxwood",
		rgb(62, 108, 48)
	)
	placeBedShrub(
		F,
		"Garden1912Bush2",
		2.3,
		ELEV,
		-0.45,
		V(1.25, 0.85, 1.20),
		"azalea",
		rgb(202, 76, 102)
	)
	placeBedShrub(
		F,
		"Garden1912Pine",
		3.1,
		ELEV,
		-1.25,
		V(0.95, 1.45, 0.95),
		"pine_dwarf",
		rgb(48, 92, 42)
	)

	for _, sf in { L, R, B } do
		richWindow(sf, -1.8, ELEV + 1.85, 1.55, 1.15, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, ELEV + 1.85, 1.55, 1.15, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, ELEV + 2.55, 0.02)
	end
	utilityStack(B, -h + 0.55, ELEV + 0.1, TOP - 0.1, 0.03)
end

-- 10. 강남10길 19-10: 화강석 프레임 차고(수평 강철 셔터+노란/파란 선+2단 화강석 계단) + 매입 흑금 장식 대문 + 2층 진갈색 벽돌 + 어두운 기와 지붕
-- 근거: PAIRS2/Gangnam10__강남10길_19-10.jpg · PAIRS2/19-12 우측 · AUDIT.md
Gangnam10["강남10길 19-10"] = function(model: Model)
	local gran: Dress.Look = { color = rgb(154, 152, 150), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(94, 70, 62), family = "brick_red" }
	local trim: Dress.Look = { color = rgb(206, 204, 200), family = "painted_concrete" }
	local shutter: Dress.Look = { color = rgb(192, 194, 198), family = "metal_panel" }
	local darkMeta: Dress.Look = { color = rgb(34, 36, 42), family = "metal_panel" }
	local goldMeta: Dress.Look = { color = rgb(188, 152, 68), material = METAL }
	local roofTile: Dress.Look = { color = rgb(52, 54, 58), family = "roof_tile" }
	local b = openGround(model, 0, 3.4, gran, V(-0.23, 0, -0.97))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.7

	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, darkBrick)
	-- PAIRS2/19-10·19-12 실측: 2층 진갈색 벽돌 상단 낮은 흑회색 기와 박공지붕!
	local roofF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -0.9) * SPM),
		width = b.W - 0.6,
		parent = F.parent,
	}
	Dress.gable(roofF, "LowGableF", TOP, b.W - 0.6, 1.35, 0.24, darkBrick)
	Dress.pitched(roofF, b.W - 0.6, b.D - 1.2, TOP, 1.38, 0.24, roofTile)
	Dress.parapet(b, TOP, 0.36, darkBrick, rgb(42, 44, 48))
	Dress.box(F, "FloorCornice", 0, 3.46, 0.12, b.W + 0.22, 0.24, 0.26, trim)

	-- 우측 화강석 프레임 차고(0.42m 깊은 화강석 기둥·상인방 + 2단 화강석 계단 + 수평 강철 셔터 + 노란·파란 안전띠!)
	Dress.box(F, "GarageFrameL", -0.82, 1.65, 0.22, 0.44, 3.30, 0.44, gran, true)
	Dress.box(F, "GarageFrameR", 4.52, 1.65, 0.22, 0.44, 3.30, 0.44, gran, true)
	Dress.box(F, "GarageLintel", 1.85, 3.12, 0.22, 5.78, 0.56, 0.44, gran, true)
	Dress.box(F, "ShutterCurb1", 1.85, 0.10, 0.34, 5.55, 0.20, 0.46, gran, true)
	Dress.box(F, "ShutterCurb2", 1.85, 0.24, 0.20, 5.38, 0.12, 0.24, gran, true)
	shutterAssembly(F, 1.85, 0.30, 0.04, 4.92, 2.52, shutter, gran, {
		yellowStripe = true,
		centerPier = true,
	})
	Dress.box(F, "ShutterBlueStripe", 1.85, 1.62, 0.142, 4.86, 0.06, 0.02, {
		color = rgb(78, 146, 198),
	})
	-- 우측 끝 보행 쪽문 + 노란 도시가스 배관 보호함(PAIRS2/19-10 좌측 끝 실측!)
	Dress.box(F, "SidePedLintel", h - 0.85, 2.58, 0.22, 1.56, 0.28, 0.44, gran, true)
	Dress.box(F, "SidePedDoor", h - 0.85, 1.24, 0.06, 1.02, 2.38, 0.06, darkMeta, true)
	Dress.box(F, "SidePedGold", h - 0.85, 1.24, 0.10, 0.56, 1.82, 0.02, goldMeta)
	Dress.box(F, "GasGuardBox", h - 0.24, 0.56, 0.24, 0.22, 0.88, 0.18, {
		color = rgb(222, 180, 42),
		material = METAL,
	})

	-- 좌측 화강석 대문 포털(깊은 처마·어두운 두겁) + 매입 흑금 장식 양개 대문(PAIRS2/19-12 좌측 실측!)
	Dress.box(F, "GatePortalL", -h + 0.55, 1.48, 0.32, 0.68, 2.96, 0.64, gran, true)
	Dress.box(F, "GatePortalR", -h + 3.65, 1.48, 0.32, 0.68, 2.96, 0.64, gran, true)
	Dress.box(F, "GateLintel", -h + 2.10, 2.98, 0.34, 3.86, 0.38, 0.72, gran, true)
	Dress.box(F, "GateCap", -h + 2.10, 3.22, 0.36, 3.98, 0.09, 0.78, {
		color = rgb(38, 40, 44),
		material = METAL,
	})
	-- 매입 흑금 대문(w=0.14 로 포털 안쪽에 깊이감 있게 매입!) + 금색 부조 프레임·스크롤 + 진입 콘크리트 패드
	Dress.box(F, "GateApronPad", -h + 2.10, 0.04, 0.48, 2.46, 0.08, 0.72, {
		color = rgb(162, 160, 156),
		material = CONCRETE,
	}, true)
	Dress.box(F, "OrnateGate", -h + 2.10, 1.38, 0.14, 2.42, 2.54, 0.08, darkMeta, true)
	for _, du in { -0.84, -0.32, 0.32, 0.84 } do
		Dress.box(F, "GateGoldTrim", -h + 2.10 + du, 1.38, 0.19, 0.38, 2.04, 0.03, goldMeta)
		Dress.box(F, "GateGoldInlay", -h + 2.10 + du, 1.38, 0.21, 0.24, 1.84, 0.02, darkMeta)
		Dress.box(F, "GateGoldScroll", -h + 2.10 + du, 1.38, 0.225, 0.14, 1.24, 0.02, goldMeta)
	end
	Dress.box(F, "GateIntercom", -h + 3.65, 1.42, 0.65, 0.16, 0.28, 0.05, {
		color = rgb(206, 208, 212),
		material = METAL,
	})
	Dress.box(F, "GateMat", -h + 2.10, 0.09, 0.56, 0.96, 0.02, 0.44, {
		color = rgb(46, 48, 52),
		material = Enum.Material.Fabric,
	})
	wallLantern(F, -h + 2.10, 2.74, 0.52)
	addPlate(F, -h + 3.65, 2.42, "19-10", 0.66)

	richWindow(F, 1.85, 5.15, 2.25, 1.42, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(208, 206, 202),
		lintelCol = rgb(208, 206, 202),
	})
	richWindow(F, -2.4, 5.15, 1.95, 1.42, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(208, 206, 202),
		lintelCol = rgb(208, 206, 202),
	})
	exhaustVent(F, -0.25, 5.45, 0.03)
	utilityStack(F, h - 0.35, 0.2, TOP - 0.3, 0.03)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.03)
	acUnitAssembly(B, 2.2, 0.15, 0.03, false)
	acUnitAssembly(B, -2.2, 0.15, 0.03, false)
	for _, sf in { L, R, B } do
		richWindow(sf, -2.2, 5.15, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 2.2, 5.15, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.45, 0.02)
	end
end

-- 11. 강남10길 19-6: 1.20m 높인 콘크리트 테라스 위 핑크-브라운 벽돌 박공 방갈로 + 선버스트 반원 박공창 + 6단 화강석 계단 + 벽돌 담장·장식 철제 패널·청동 아치 양개 대문!
-- 근거: PAIRS2/Gangnam10__강남10길_19-6.jpg · PAIRS2/19-10 중앙 · AUDIT.md (Pot_19_6 w=+2.41 뒤편 w=+1.95 밀착!)
Gangnam10["강남10길 19-6"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(138, 86, 80), family = "brick_red" }
	local wallBrick: Dress.Look = { color = rgb(132, 68, 56), family = "brick_red" }
	local roofSlate: Dress.Look = { color = rgb(48, 50, 56), family = "roof_shingle" }
	local bronze: Dress.Look = { color = rgb(118, 94, 58), material = METAL }
	local iron: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local stoneCap: Dress.Look = { color = rgb(186, 184, 180), family = "granite_panel" }
	local terraceConc: Dress.Look = { color = rgb(164, 162, 158), family = "concrete_warm" }
	local ELEV = 1.20
	local SETBACK = 1.45 -- 본체를 뒤로 1.45m 물려 3.0m 개방 테라스 + 6단 화강석 계단 확보!
	local b = openGround(model, 0, 3.4 + ELEV, brick, V(-0.11, 0, -0.99), false, true)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local HF = shiftFace(F, -SETBACK)
	local HOUSE_TOP = ELEV + 3.4

	-- 1.20m 높이 실물 콘크리트 테라스 대지(w=-b.D..+1.35, 계단 통로 u=-2.55..-0.35 개방, 상단 계단 st=5 와 무간극 연결!)
	Dress.mass(F, "TerraceMain196", -h, h, 0, ELEV, -0.05, b.D, terraceConc)
	Dress.mass(F, "TerraceFrontL", -h, -2.55, 0, ELEV, -1.35, -0.05, terraceConc)
	Dress.mass(F, "TerraceFrontR", -0.35, h, 0, ELEV, -1.35, -0.05, terraceConc)
	-- 6단 넓은 화강석 진입 계단(w=+1.32 -> +0.02, y=0.00 -> 1.20m 보행 100% 가능, TerraceMain196 무간극 연결!)
	for st = 0, 5 do
		Dress.box(
			F,
			"GraniteStep196",
			-1.45,
			0.10 + st * 0.20,
			1.32 - st * 0.26,
			2.22,
			0.20,
			0.28,
			stoneCap,
			true
		)
	end
	-- 테라스 상단 검은 철제 안전 난간(y=1.20..2.02, 계단 입구 제외!)
	weldedRail(
		F,
		"TerraceRail196L",
		(-h + -2.55) * 0.5,
		ELEV,
		1.28,
		(h - 2.55) - 0.12,
		0.82,
		6,
		iron
	)
	weldedRail(
		F,
		"TerraceRail196R",
		(-0.35 + h) * 0.5,
		ELEV,
		1.28,
		(h + 0.35) - 0.16,
		0.82,
		14,
		iron
	)

	-- 1.20m 테라스 위 핑크-브라운 벽돌 방갈로 본체 + 교차 박공(측면 박공 후퇴 정렬!) + 반원 선버스트 팬창
	Dress.mass(F, "Bungalow196", -h, h, ELEV, HOUSE_TOP, SETBACK, b.D, brick)
	local porticoF: Dress.Face = {
		cf = HF.cf * CFrame.new(V(0.55, 0, 0.02) * SPM),
		width = 6.2,
		parent = F.parent,
	}
	Dress.gable(porticoF, "FrontGable", HOUSE_TOP, 6.2, 1.88, 0.24, brick)
	Dress.pitched(porticoF, 6.2, 4.5, HOUSE_TOP, 1.92, 0.26, roofSlate)
	local gableL: Dress.Face = {
		cf = L.cf * CFrame.new(V(-SETBACK * 0.5, 0, 0) * SPM),
		width = b.D - SETBACK,
		parent = F.parent,
	}
	local gableR: Dress.Face = {
		cf = R.cf * CFrame.new(V(SETBACK * 0.5, 0, 0) * SPM),
		width = b.D - SETBACK,
		parent = F.parent,
	}
	Dress.gable(gableL, "MainGableL", HOUSE_TOP, b.D - SETBACK, 1.78, 0.24, brick)
	Dress.gable(gableR, "MainGableR", HOUSE_TOP, b.D - SETBACK, 1.78, 0.24, brick)
	Dress.pitched(gableL, b.D - SETBACK, b.W, HOUSE_TOP, 1.78, 0.24, roofSlate)
	Dress.box(HF, "EaveTrimF", 0, HOUSE_TOP + 0.02, 0.14, b.W + 0.30, 0.12, 0.26, {
		color = rgb(44, 46, 52),
		material = METAL,
	})
	pitchedRoofGear(b, HOUSE_TOP, HOUSE_TOP + 1.88, -SETBACK)

	-- 박공 반원형 선버스트 팬창(PAIRS2/19-6 실측!)
	local arch = Dress.box(HF, "ArchWinFrame", 0.55, HOUSE_TOP + 0.62, 0.05, 0.10, 1.24, 1.24, {
		color = WHITE,
		material = METAL,
	})
	arch.Shape = Enum.PartType.Cylinder
	arch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local archG = Dress.box(HF, "ArchWinGlass", 0.55, HOUSE_TOP + 0.62, 0.095, 0.04, 1.06, 1.06, {
		color = GLASS_DARK,
		reflect = 0.20,
	})
	archG.Shape = Enum.PartType.Cylinder
	archG.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(HF, "ArchHalfMask", 0.55, HOUSE_TOP + 0.28, 0.06, 1.34, 0.66, 0.12, brick)
	Dress.box(HF, "ArchChordSill", 0.55, HOUSE_TOP + 0.62, 0.11, 1.30, 0.08, 0.08, {
		color = WHITE,
		material = METAL,
	})
	for _, deg in { -45, 0, 45 } do
		local sp = Dress.box(HF, "ArchSpoke", 0.55, HOUSE_TOP + 0.86, 0.12, 0.04, 0.52, 0.03, {
			color = WHITE,
			material = METAL,
		})
		sp.CFrame = HF.cf
			* CFrame.new(V(0.55, HOUSE_TOP + 0.62, 0.12) * SPM)
			* CFrame.Angles(0, 0, math.rad(deg))
			* CFrame.new(0, 0.26 * SPM, 0)
	end

	-- 백색 격자 창호 + 좌측 현관문(계단 상단 정렬!) + 실외기
	richWindow(HF, 0.55, ELEV + 1.65, 2.35, 1.76, WHITE, GLASS_DARK, {
		cols = 3,
		rows = 3,
		sillCol = rgb(196, 192, 186),
	})
	richWindow(HF, 2.55, ELEV + 1.65, 0.92, 1.56, WHITE, GLASS_DARK, { cols = 2, rows = 3 })
	richWindow(HF, -1.45, ELEV + 1.65, 0.92, 1.56, WHITE, GLASS_DARK, { cols = 2, rows = 3 })
	richWindow(HF, 4.10, ELEV + 1.92, 1.65, 1.15, WHITE, GLASS_DARK, { cols = 3, rows = 2 })
	richDoor(
		HF,
		-3.15,
		ELEV + 0.02,
		0.05,
		1.12,
		2.20,
		{ color = rgb(94, 58, 38), material = WOOD },
		WHITE,
		{ handleCol = rgb(206, 182, 102) }
	)
	wallLantern(HF, -2.40, ELEV + 2.42, 0.04)
	wallLantern(HF, -3.90, ELEV + 2.42, 0.04)
	acUnitAssembly(HF, 3.85, ELEV + 0.06, 0.06, false)
	utilityStack(HF, h - 0.32, ELEV + 0.1, HOUSE_TOP - 0.1, 0.03)

	-- 골목변 적벽돌 담장 + 회색 콘크리트 기단 + 장식 철제 패널 + 아치형 청동 양개 대문(w=+1.68, Pot_19_6 w=+2.41 뒤편 +0.20m 이격!)
	local wallW = 1.68
	Dress.box(F, "WallBase196L", -h + 0.95, 0.19, wallW, 1.90, 0.38, 0.32, stoneCap, true)
	Dress.box(F, "WallBase196R", 2.75, 0.19, wallW, 5.10, 0.38, 0.32, stoneCap, true)
	Dress.box(F, "Wall196L", -h + 0.95, 0.78, wallW, 1.85, 0.82, 0.28, wallBrick, true)
	Dress.box(F, "Wall196R", 2.75, 0.78, wallW, 5.05, 0.82, 0.28, wallBrick, true)
	Dress.box(F, "WallCap196L", -h + 0.95, 1.22, wallW, 1.92, 0.06, 0.34, stoneCap)
	Dress.box(F, "WallCap196R", 2.75, 1.22, wallW, 5.12, 0.06, 0.34, stoneCap)
	for _, px in { -h + 0.28, -3.15, 0.25, 2.75, h - 0.28 } do
		local ph = if math.abs(px + 3.15) < 0.2 or math.abs(px - 0.25) < 0.2 then 1.92 else 1.72
		Dress.box(F, "GatePier196", px, ph * 0.5, wallW, 0.54, ph, 0.46, wallBrick, true)
		Dress.box(F, "GatePierCap196", px, ph + 0.04, wallW, 0.62, 0.09, 0.54, stoneCap)
	end
	ornateFence(F, "BronzeArchGate196", -1.45, 0.10, wallW, 2.86, 1.72, bronze, "arch_gate")
	ornateFence(
		F,
		"IronPanel196L",
		(-h + 0.28 - 3.15) * 0.5,
		1.25,
		wallW,
		1.32,
		0.50,
		bronze,
		"scallop"
	)
	ornateFence(F, "IronPanel196R1", 1.50, 1.25, wallW, 1.96, 0.50, bronze, "scallop")
	ornateFence(
		F,
		"IronPanel196R2",
		(2.75 + h - 0.28) * 0.5,
		1.25,
		wallW,
		1.72,
		0.50,
		bronze,
		"scallop"
	)
	Dress.box(F, "PierIntercom196", 0.25, 1.32, wallW + 0.24, 0.20, 0.28, 0.06, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(F, "PierMailbox196", 0.25, 0.92, wallW + 0.24, 0.26, 0.32, 0.12, bronze)
	addPlate(F, -3.15, 1.48, "19-6", wallW + 0.24)
	for _, sf in { L, R, B } do
		richWindow(sf, -1.8, ELEV + 1.65, 1.65, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, ELEV + 1.65, 1.65, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, ELEV + 2.40, 0.02)
	end
	utilityStack(B, -h + 0.55, ELEV + 0.1, HOUSE_TOP - 0.1, 0.03)
end

-- 12. 강남10길 19-4: 1.05m 높인 노란 벽돌 2층 단독주택 + 우측 부드러운 곡면 발코니 드럼 + 좌측 은회색 금속 코너 통유리 + 반지하창 + 좌측 계단 + 벽돌 담장·철제 패널!
-- 근거: PAIRS2/Gangnam10__강남10길_19-4.jpg · PAIRS2/19-6 우측 · AUDIT.md (Pot_19_4 w=+1.16 · Pole_spur1 w=+1.77 뒤편 w=+0.72 밀착!)
Gangnam10["강남10길 19-4"] = function(model: Model)
	local beigeBrick: Dress.Look = { color = rgb(186, 162, 126), family = "brick_beige" }
	local wallBrick: Dress.Look = { color = rgb(156, 118, 92), family = "brick_red" }
	local plasterBase: Dress.Look = { color = rgb(198, 180, 162), family = "painted_concrete" }
	local trim: Dress.Look = { color = rgb(216, 214, 210), family = "painted_concrete" }
	local roofGrey: Dress.Look = { color = rgb(88, 86, 84), family = "roof_shingle" }
	local aluCol = rgb(156, 160, 166)
	local iron: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local SETBACK = 1.45 -- 본체 후퇴로 2.17m 앞마당 + 6단 진입 계단 확보(Pot_19_4 w=+1.16 회피!)
	local b = openGround(model, 0, 3.6, beigeBrick, V(-0.11, 0, -0.99), false, true)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local HF = shiftFace(F, -SETBACK)
	local TOP = 7.0

	-- 본체(w=-SETBACK..-b.D): 하단 반지하 기단(0..1.45) + 주층(1.45..4.15) + 2층(4.15..7.0)
	Dress.mass(F, "House194", -h, h, 0, TOP, SETBACK, b.D, beigeBrick)
	Dress.box(HF, "BasementPlaster", 0, 0.72, 0.03, b.W + 0.04, 1.44, 0.06, plasterBase)
	Dress.box(HF, "SlabBandMid", 0, 4.18, 0.14, b.W + 0.24, 0.22, 0.36, trim)
	Dress.box(HF, "SlabBandTop", 0, TOP - 0.10, 0.14, b.W + 0.24, 0.20, 0.34, trim)

	-- 우측 곡면 발코니 드럼(PAIRS2/19-4 우상단 실측: 부드러운 원통 드럼 + 상하 백색 곡면 코니스!)
	local drumU = h - 2.45
	local drumR = 2.05
	local drum =
		Dress.box(HF, "BayDrumCyl", drumU, 5.45, 0.12, 1.56, drumR * 2, drumR * 2, beigeBrick)
	drum.Shape = Enum.PartType.Cylinder
	drum.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local drumBot = Dress.box(
		HF,
		"BayDrumBot",
		drumU,
		4.58,
		0.12,
		0.22,
		drumR * 2 + 0.26,
		drumR * 2 + 0.26,
		trim
	)
	drumBot.Shape = Enum.PartType.Cylinder
	drumBot.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local drumTop = Dress.box(
		HF,
		"BayDrumTop",
		drumU,
		6.28,
		0.12,
		0.18,
		drumR * 2 + 0.26,
		drumR * 2 + 0.26,
		trim
	)
	drumTop.Shape = Enum.PartType.Cylinder
	drumTop.CFrame *= CFrame.Angles(0, 0, math.pi / 2)

	-- 좌측 은회색 금속 대형 코너 선룸 통유리(PAIRS2/19-4 중좌측 실측, richDoor u=-4.65 · wallLantern u=-3.92 완전 이격!)
	Dress.box(HF, "CornerGlazeSlab", -1.65, 1.52, 0.22, 3.90, 0.16, 0.44, trim)
	Dress.box(HF, "CornerGlazeRoof", -1.65, 4.02, 0.24, 4.00, 0.18, 0.48, trim)
	richWindow(HF, -1.65, 2.78, 3.70, 2.28, aluCol, GLASS_TEAL, {
		cols = 3,
		rows = 2,
		wOff = 0.36,
		sillCol = rgb(216, 214, 210),
	})
	-- 우측 창호 + 백색 방범창살 + 반지하 창 + 실외기
	richWindow(HF, drumU, 2.68, 2.45, 1.32, WHITE, GLASS_DARK, { cols = 2 })
	weldedRail(HF, "WinGrille1F", drumU, 2.02, 0.14, 2.50, 1.30, 10, {
		color = rgb(186, 190, 194),
		material = METAL,
	})
	richWindow(HF, -2.55, 0.88, 1.55, 0.72, WHITE, GLASS_DARK, { cols = 2 })
	acUnitAssembly(HF, -0.85, 0.38, 0.06, false)
	richDoor(
		HF,
		-4.65,
		1.25,
		0.05,
		1.02,
		2.12,
		{ color = rgb(186, 178, 166), material = WOOD },
		WHITE
	)
	wallLantern(HF, -3.92, 3.55, 0.05)
	utilityStack(HF, h - 0.28, 0.2, TOP - 0.2, 0.04)

	-- 좌측 끝 6단 화강석 진입 계단(SilverGate194 u=-h+1.24 -> 현관문 직선 정렬!) + 백색 콘크리트 측벽 난간(YardPier194 뒤편 완전 이격!)
	for st = 0, 5 do
		Dress.box(
			F,
			"LeftEntryStep194",
			-h + 1.24,
			0.10 + st * 0.20,
			0.14 - st * 0.28,
			1.24,
			0.20,
			0.30,
			trim,
			true
		)
	end
	Dress.box(F, "LeftStairWall194", -h + 0.42, 0.92, -0.62, 0.22, 1.84, 1.64, trim, true)

	-- 지붕 박공
	local peakF: Dress.Face = {
		cf = HF.cf * CFrame.new(V(0, 0, -1.0) * SPM),
		width = b.W * 0.80,
		parent = F.parent,
	}
	Dress.gable(peakF, "RoofGableF", TOP, b.W * 0.80, 1.38, 0.24, beigeBrick)
	Dress.gable(B, "RoofGableB", TOP, b.W * 0.80, 1.38, 0.24, beigeBrick)
	Dress.pitched(peakF, b.W * 0.80, b.D - SETBACK - 1.0, TOP, 1.40, 0.26, roofGrey)
	pitchedRoofGear(b, TOP, TOP + 1.42, -SETBACK)

	-- 골목변 담장(w=+0.46, Pot_19_4 w=+1.16·Pole_spur1 w=+1.77 뒤편 +0.20m 이격!): 백색 기초턱 + 적갈벽돌 담장 + 기둥 + 흑철 물결 아치 울타리 + 좌측 은색 장식 대문!
	local wallW = 0.46
	Dress.box(F, "YardWhiteBase194", 0.95, 0.18, wallW, b.W - 2.1, 0.36, 0.30, trim, true)
	Dress.box(F, "YardWall194", 0.95, 0.74, wallW, b.W - 2.15, 0.80, 0.26, wallBrick, true)
	Dress.box(F, "YardWallCap194", 0.95, 1.17, wallW, b.W - 2.08, 0.06, 0.32, trim)
	for _, px in { -h + 0.32, -h + 2.15, 0.55, h - 0.32 } do
		Dress.box(F, "YardPier194", px, 0.86, wallW, 0.52, 1.72, 0.42, wallBrick, true)
		Dress.box(F, "YardPierCap194", px, 1.76, wallW, 0.60, 0.08, 0.48, trim)
	end
	ornateFence(F, "SilverGate194", -h + 1.24, 0.08, wallW, 1.32, 1.62, {
		color = rgb(166, 172, 178),
		material = METAL,
	}, "arch_gate")
	ornateFence(
		F,
		"IronFence194A",
		(-h + 2.15 + 0.55) * 0.5,
		1.20,
		wallW,
		3.65,
		0.50,
		iron,
		"scallop"
	)
	ornateFence(
		F,
		"IronFence194B",
		(0.55 + h - 0.32) * 0.5,
		1.20,
		wallW,
		4.42,
		0.50,
		iron,
		"scallop"
	)
	Dress.box(F, "YardMailbox194", 0.55, 1.06, wallW + 0.22, 0.24, 0.30, 0.10, iron)
	addPlate(F, -h + 0.32, 1.38, "19-4", wallW + 0.22)
	-- 앞마당 좌측 날씬한 정원수 + 화단 관목(PAIRS2/19-4 좌측 실측!)
	placeYardTree(F, "Tree_Deciduous", -3.45, 0.02, -0.35, 3.6)
	placeBedShrub(
		F,
		"Yard194Bush",
		1.85,
		0.02,
		-0.38,
		V(1.35, 0.72, 1.15),
		"boxwood",
		rgb(64, 108, 48)
	)

	for _, sf in { L, R, B } do
		richWindow(sf, -1.8, 5.25, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, 5.25, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 2.35, 1.65, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.55, 0.02)
	end
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.2, 0.03)
end

-- 13. 강남10길 19-2: 2.40m 진갈색 벽돌 옹벽(밝은 줄눈!) + 매입 짙은 목재 대문·2단 계단·빨간 우편함 + 상단 흑철 난간·백색 다이아몬드 격자·볼라드등 + 2.4m 테라스 위 접힌 파라솔 + 후퇴 백색 롱브릭 본체·옥탑!
-- 근거: PAIRS2/Gangnam10__강남10길_19-2.jpg · fBzW4nZ_PJ:73 · oEEe3m2me6:82 · AUDIT.md
Gangnam10["강남10길 19-2"] = function(model: Model)
	local ivory: Dress.Look = { color = rgb(206, 202, 194), family = "brick_beige" }
	local retain: Dress.Look = { color = rgb(94, 62, 54), family = "brick_red" }
	local wood: Dress.Look = { color = rgb(86, 48, 32), family = "wood_slat" }
	local capLook: Dress.Look = { color = rgb(182, 178, 172), family = "painted_concrete" }
	local iron: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local whiteIron: Dress.Look = { color = rgb(232, 234, 232), material = METAL }
	local ELEV = 2.40
	local WALL_W = 1.18 -- 골목변 2.4m 옹벽(북단 코너도 동지선에서 +0.32m 이상 안전 이격!)
	local SETBACK = 1.65 -- 백색 롱브릭 상부 본체를 1.65m 뒤로 물려 2.83m 개방 테라스 확보!
	local b = openGround(model, 2.6, 3.4, retain, V(-0.99, 0, 0.12), false, true)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local HF = shiftFace(F, -SETBACK)
	local WF = shiftFace(F, WALL_W)
	local TOP = ELEV + 3.55 -- 5.95m (주층) + 3층 후퇴 옥탑 8.15m

	-- 2.40m 높이 옹벽 테라스 본체(매입 대문 알코브 u=0.95..3.35, w=0.56..1.18 제외!)
	Dress.mass(F, "TerraceCore192", -h, h, 0, ELEV, -0.56, b.D, retain)
	Dress.mass(F, "RetainWallL", -h, 0.95, 0, ELEV, -WALL_W, -0.56, retain)
	Dress.mass(F, "RetainWallR", 3.35, h, 0, ELEV, -WALL_W, -0.56, retain)
	-- 2.4m 브라운 벽돌 옹벽 앞면 밝은 회백색 수평 줄눈(매입 대문 알코브 u=0.95..3.35 제외, 좌·우 벽면에만 적용!)
	local WFL: Dress.Face = {
		cf = WF.cf * CFrame.new(V((-h + 0.95) * 0.5, 0, 0) * SPM),
		width = 0.95 + h,
		parent = F.parent,
	}
	local WFR: Dress.Face = {
		cf = WF.cf * CFrame.new(V((3.35 + h) * 0.5, 0, 0) * SPM),
		width = h - 3.35,
		parent = F.parent,
	}
	panelJoints(WFL, 0.24, ELEV - 0.12, 0.18, 0, rgb(186, 182, 176), 0.008)
	panelJoints(WFR, 0.24, ELEV - 0.12, 0.18, 0, rgb(186, 182, 176), 0.008)
	panelJoints(L, 0.24, ELEV - 0.12, 0.18, 0, rgb(186, 182, 176), 0.008)

	-- 옹벽 기초 콘크리트턱 + 2.4m 상단 캡 + 흑철 난간 + 백색 ±45° 다이아몬드 격자 + 볼라드 조명등 5개(PAIRS2/19-2 실측!)
	Dress.box(
		WF,
		"RetainBaseL",
		(-h + 0.95) * 0.5,
		0.10,
		0.05,
		0.95 + h + 0.08,
		0.20,
		0.12,
		capLook
	)
	Dress.box(WF, "RetainBaseR", (3.35 + h) * 0.5, 0.10, 0.05, h - 3.35 + 0.08, 0.20, 0.12, capLook)
	Dress.box(
		WF,
		"RetainCapL",
		(-h + 0.95) * 0.5,
		ELEV + 0.05,
		0.02,
		0.95 + h + 0.14,
		0.12,
		0.28,
		capLook
	)
	Dress.box(
		WF,
		"RetainCapR",
		(3.35 + h) * 0.5,
		ELEV + 0.05,
		0.02,
		h - 3.35 + 0.14,
		0.12,
		0.28,
		capLook
	)
	Dress.box(
		L,
		"RetainCapLside",
		WALL_W * 0.5,
		ELEV + 0.05,
		0.06,
		L.width + WALL_W + 0.14,
		0.12,
		0.26,
		capLook
	)
	-- 옹벽 위 흑철 프레임 난간 + 백색 마름모 격자(좌측·중앙·우측 전 구간 + 알코브 리턴 난간 2곳!)
	weldedRail(
		WF,
		"TopFenceL",
		(-h + 0.95) * 0.5,
		ELEV + 0.12,
		0.02,
		0.95 + h - 0.20,
		0.96,
		12,
		iron
	)
	ornateFence(
		WF,
		"WhiteLatticeR",
		(3.35 + h) * 0.5,
		ELEV + 0.14,
		-0.02,
		h - 3.55,
		0.86,
		whiteIron,
		"diamond"
	)
	weldedRail(WF, "TopFenceR", (3.35 + h) * 0.5, ELEV + 0.12, 0.02, h - 3.45, 0.96, 8, iron)
	-- 매입 대문 상단 난간 + 백색 다이아몬드 격자 + 좌우 ㄷ자 리턴 난간(테라스 추락 방지 100% 연속!)
	ornateFence(F, "WhiteLatticeGateTop", 2.15, ELEV + 0.14, 0.56, 2.30, 0.86, whiteIron, "diamond")
	weldedRail(F, "TopFenceGate", 2.15, ELEV + 0.12, 0.60, 2.38, 0.96, 6, iron)
	for _, ru in { 0.95, 3.35 } do
		local retFace: Dress.Face = {
			cf = F.cf
				* CFrame.new(V(ru, 0, (0.56 + WALL_W) * 0.5) * SPM)
				* CFrame.Angles(0, math.pi / 2, 0),
			width = WALL_W - 0.56,
			parent = F.parent,
		}
		weldedRail(retFace, "AlcoveReturnRail", 0, ELEV + 0.12, 0, WALL_W - 0.56, 0.96, 3, iron)
	end
	-- 포스트 상단 사각 볼라드 조명등 5기(PAIRS2/19-2 실측!)
	for _, lu in { -h + 0.45, -2.5, 0.85, 3.45, h - 0.35 } do
		Dress.box(WF, "LanternPost", lu, ELEV + 0.68, 0.04, 0.09, 1.12, 0.09, iron)
		Dress.box(WF, "LanternGlow", lu, ELEV + 1.32, 0.04, 0.10, 0.20, 0.10, {
			color = WARM_BULB,
			material = NEON,
		})
		Dress.box(WF, "LanternCap", lu, ELEV + 1.44, 0.04, 0.12, 0.04, 0.12, iron)
	end
	weldedRail(
		L,
		"LotFenceL",
		WALL_W * 0.5,
		ELEV + 0.12,
		0.12,
		L.width + WALL_W - 0.6,
		0.92,
		18,
		iron
	)

	-- 매입 짙은 목재 양개 대문(w=0.56) + 현무암·화강석 2단 진입 계단 + 우측 내벽 빨간 우편함 + 좌측 은색 19-2 번호판
	Dress.box(F, "GateStepBot", 2.15, 0.07, WALL_W + 0.34, 2.48, 0.14, 0.34, {
		color = rgb(40, 44, 48),
		family = "slate_stone",
	}, true)
	Dress.box(F, "GateStepTop", 2.15, 0.18, WALL_W - 0.18, 2.38, 0.16, 0.72, capLook, true)
	richDoor(F, 2.15, 0.26, 0.56, 2.12, 2.10, wood, INK, {
		double = true,
		handleCol = rgb(198, 168, 86),
		noMat = true,
	})
	-- 우측 매입 벽 안쪽 빨간 우편함(PAIRS2/19-2 중앙 우측 실측!)
	Dress.box(F, "RedMailbox192", 3.24, 1.48, 0.88, 0.16, 0.36, 0.26, {
		color = rgb(198, 42, 38),
		material = METAL,
	})
	Dress.sign(WF, 0.56, 2.02, 0.08, 0.34, 0.42, rgb(186, 188, 192), {
		{ text = "강남10길", color = INK, y = 0.28, sy = 0.26 },
		{ text = "19-2", color = INK, y = 0.68, sy = 0.54, thick = 0.02 },
	}, { lit = false })

	-- 2.40m 테라스 위 접힌 진녹색 파라솔(지면 테라스 y=2.40 에 수직 착좌! PAIRS2/19-2 중앙 실측!) + 정원 소나무
	local paraBase =
		Dress.box(F, "ParasolBase", 1.75, ELEV + 0.06, 0.20, 0.12, 0.48, 0.48, iron, true)
	paraBase.Shape = Enum.PartType.Cylinder
	paraBase.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local paraPole = Dress.box(F, "ParasolPole", 1.75, ELEV + 1.15, 0.20, 2.20, 0.06, 0.06, iron)
	paraPole.Shape = Enum.PartType.Cylinder
	paraPole.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local paraCloth = Dress.box(F, "FoldedParasol", 1.75, ELEV + 1.48, 0.20, 1.48, 0.38, 0.38, {
		color = rgb(36, 72, 54),
		material = Enum.Material.Fabric,
	})
	paraCloth.Shape = Enum.PartType.Cylinder
	paraCloth.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	placeBedShrub(
		F,
		"TerracePine192",
		-3.8,
		ELEV,
		0.15,
		V(1.35, 1.75, 1.35),
		"pine_dwarf",
		rgb(48, 88, 42)
	)
	placeBedShrub(
		F,
		"TerraceBush192",
		-1.8,
		ELEV,
		0.15,
		V(1.25, 1.15, 1.25),
		"boxwood",
		rgb(62, 106, 48)
	)

	-- 테라스 뒤편 후퇴 백색 롱브릭 상부 본체(2.40..5.95) + 3층 후퇴 옥탑(5.95..8.15) + 목재 상인방 + 옥상 난간!
	Dress.mass(F, "UpperIvory192", -h, h, ELEV, TOP, SETBACK, b.D, ivory)
	Dress.mass(
		F,
		"Penthouse192",
		-h + 1.2,
		h - 1.2,
		TOP,
		TOP + 2.20,
		SETBACK + 1.8,
		b.D - 0.6,
		ivory
	)
	local pentDepth = b.D - SETBACK - 2.4
	local pentMidZ = -(1.8 + pentDepth * 0.5)
	Dress.box(HF, "PentCap192", 0, TOP + 2.26, pentMidZ, b.W - 2.2, 0.12, pentDepth + 0.2, {
		color = rgb(46, 48, 54),
		material = METAL,
	})
	weldedRail(HF, "RoofRail192", 0, TOP + 0.06, -0.25, b.W - 0.6, 0.92, 18, iron)
	-- 주층 목재 창 상인방 + 현관 포치 + 대형 창
	Dress.box(HF, "WoodLintelL", -2.2, ELEV + 2.75, 0.14, 4.4, 0.28, 0.32, wood)
	Dress.box(HF, "WoodLintelR", 2.4, ELEV + 2.75, 0.14, 3.2, 0.28, 0.32, wood)
	richDoor(HF, 0.35, ELEV + 0.02, 0.05, 1.18, 2.38, wood, INK)
	richWindow(HF, -2.4, ELEV + 1.55, 3.45, 2.10, INK, GLASS_DARK, { cols = 3 })
	richWindow(HF, 2.4, ELEV + 1.55, 2.65, 2.10, INK, GLASS_DARK, { cols = 2 })
	richWindow(shiftFace(HF, -1.8), -1.4, TOP + 1.12, 2.45, 1.48, INK, GLASS_DARK, { cols = 2 })
	richWindow(shiftFace(HF, -1.8), 1.8, TOP + 1.12, 2.15, 1.48, INK, GLASS_DARK, { cols = 2 })

	-- 북측(L) + 측·배면
	richWindow(L, -L.width / 2 + 2.35, 1.38, 3.65, 2.32, INK, GLASS_BLUE, {
		cols = 3,
		wOff = 0.06,
	})
	richDoor(L, L.width / 2 - 1.2, 0.06, 0.05, 1.12, 2.20, iron, INK)
	acUnitAssembly(L, -L.width / 2 + 4.85, 0.12, 0.06, false)
	richWindow(L, -1.6, ELEV + 1.65, 3.85, 1.38, INK, GLASS_BLUE, { cols = 3 })
	richWindow(L, 2.8, ELEV + 1.65, 1.55, 1.28, INK, GLASS_DARK, { cols = 2 })
	addPlate(L, L.width / 2 - 0.48, 2.18, "19-2", 0.09)
	utilityStack(L, -L.width / 2 + 0.35, 0.2, TOP - 0.3, 0.04)
	for _, sf in { R, B } do
		richWindow(sf, -1.8, ELEV + 1.65, 1.75, 1.28, INK, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, ELEV + 1.65, 1.75, 1.28, INK, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 1.35, 1.65, 1.18, INK, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, ELEV + 2.15, 0.02)
	end
end

-- 14. 강남10길 30: 0.55m 콘크리트 기초 위 적갈벽돌 2층 박공 단독주택 + 2층 차콜 선룸·삼각박공 + 청회색 포치 + 측백 5그루(빈 노란 간판 제거!)
-- 근거: 03Dm5tdi64d_eOyycPo5IA:20/:340 · AUDIT.md Part 3
Gangnam10["강남10길 30"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(138, 76, 58), family = "brick_red" }
	local terraRoof: Dress.Look = { color = rgb(144, 62, 48), family = "roof_tile" }
	local porch: Dress.Look = { color = rgb(156, 192, 218), family = "painted_concrete" }
	local sunFrame: Dress.Look = { color = rgb(58, 64, 72), family = "metal_panel" }
	local plinthLook: Dress.Look = { color = rgb(156, 154, 150), family = "concrete_warm" }
	local iron: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local ELEV = 0.55
	local b = openGround(model, -2.6, 3.3 + ELEV, brick, V(-0.94, 0, -0.35), false, true)
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.6 + ELEV

	Dress.mass(F, "RaisedPlinth30", -h, h, 0, ELEV, -0.10, b.D, plinthLook)
	Dress.mass(F, "House30", -h, h, ELEV, TOP, 0, b.D, brick)

	-- 테라코타 기와 박공지붕 + 백색 처마 트림 + 용마루 + 설비
	Dress.gable(F, "GableF", TOP, b.W, 1.92, 0.24, brick)
	Dress.gable(B, "GableB", TOP, b.W, 1.92, 0.24, brick)
	Dress.pitched(F, b.W, b.D, TOP, 1.96, 0.28, terraRoof)
	Dress.box(F, "RoofRidge", 0, TOP + 1.98, -b.D / 2, 0.26, 0.14, b.D + 0.56, terraRoof)
	Dress.box(R, "EaveTrimR", 0, TOP + 0.04, 0.16, R.width + 0.34, 0.12, 0.24, {
		color = WHITE,
		material = METAL,
	})
	pitchedRoofGear(b, TOP, TOP + 1.98)

	-- 남서측 정하로 정면(R=SSW): 2층 차콜 유리 선룸+박공 + 우측 발코니 + 1층 청회색 포치·계단 + 원뿔 측백 5그루
	Dress.box(R, "SunroomBox", -1.45, ELEV + 4.96, 0.30, 4.65, 2.38, 0.60, sunFrame)
	richWindow(R, -1.45, ELEV + 5.10, 4.15, 1.68, rgb(58, 64, 72), GLASS_BLUE, {
		cols = 4,
		wOff = 0.56,
	})
	local sunF: Dress.Face = {
		cf = R.cf * CFrame.new(V(-1.45, 0, 0.60) * SPM),
		width = 4.85,
		parent = R.parent,
	}
	Dress.gable(sunF, "SunGable", ELEV + 6.14, 4.85, 1.18, 0.60, sunFrame)
	Dress.pitched(sunF, 4.85, 0.62, ELEV + 6.14, 1.22, 0.12, sunFrame)
	Dress.box(R, "BalcSlabR", 2.25, ELEV + 3.68, 0.24, 3.6, 0.16, 0.48, {
		color = rgb(176, 174, 170),
		family = "painted_concrete",
	})
	weldedRail(R, "TerraceRailR", 2.25, ELEV + 3.76, 0.44, 3.55, 0.92, 12, iron)
	richWindow(R, 2.25, ELEV + 5.05, 2.15, 1.48, WHITE, GLASS_DARK, { cols = 2 })
	Dress.box(R, "PorchCanopy", 1.85, ELEV + 3.16, 0.36, 4.45, 0.24, 0.72, porch)
	for _, pu in { -0.25, 3.95 } do
		Dress.box(R, "PorchPier", pu, ELEV + 1.54, 0.62, 0.28, 3.08, 0.28, brick, true)
	end
	richDoor(
		R,
		2.55,
		ELEV + 0.04,
		0.05,
		1.12,
		2.20,
		{ color = rgb(44, 62, 78), material = METAL },
		WHITE,
		{ noMat = true }
	)
	for st = 0, 2 do
		Dress.box(
			R,
			"PorchStep30",
			2.55,
			0.09 + st * 0.18,
			0.78 - st * 0.26,
			1.52,
			0.18,
			0.28,
			plinthLook,
			true
		)
	end
	wallLantern(R, 1.65, ELEV + 2.45, 0.04)
	richWindow(R, -1.6, ELEV + 1.72, 2.35, 1.40, WHITE, GLASS_DARK, { cols = 3 })
	richWindow(R, 0.85, ELEV + 1.72, 1.35, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	addPlate(R, R.width / 2 - 0.55, ELEV + 2.38, "30", 0.05)

	-- 동측 박공면(B=ESE, 03Dm5t:344 실측): 돌출 발코니 없는 매끈한 적벽돌 벽 + 실외기·배관
	acUnitAssembly(B, 2.6, ELEV + 0.08, 0.04, false)
	utilityStack(B, h - 0.35, ELEV + 0.1, TOP - 0.2, 0.03)

	-- 앞마당 원뿔형 측백나무 5그루(03Dm5tdi64d:20 실측, PorchStep30 u>=1.79 및 yard_023 완전 이격!)
	for idx, su in { -4.2, -3.0, -1.8, -0.6, 0.6 } do
		placeBedShrub(
			R,
			"Cypress30",
			su,
			0.02,
			0.72,
			V(0.86, 1.45 + (idx % 2) * 0.35, 0.86),
			"pine_dwarf",
			rgb(52, 96, 44)
		)
	end
	for _, sf in { F, L, B } do
		richWindow(sf, -1.8, ELEV + 5.00, 1.75, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, ELEV + 5.00, 1.75, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, ELEV + 1.75, 1.65, 1.20, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, ELEV + 5.35, 0.02)
	end
end

return Gangnam10
