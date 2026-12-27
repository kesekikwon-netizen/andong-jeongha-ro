--!strict
-- 강남1길 98-x 상가열 8동 전면 감사·업그레이드 (BACKLOG J1 Priority #3, EXPERT_FACADE.md + d84a1fb).
-- 대상: 강남1길 98-6 · 98-10 · 98-12 · 98-14 · 98-16 · 98-18 · 98-22 · 98-24.
-- 근거: 네이버 거리뷰 Level-L 확대 크롭(2026-12-27 열람)
--   VHmreWk2n-4mZaZFNnBRSA, 2GW9abIQ4N6FSSaePDSX8w, Rij2cWDn42U2haFZvCsv7A, 22q12Us2S2iKWlTOKwvOhQ,
--   NUzcnzak0iW0KRYVvLK_DA, gejxTprBCAAg5J91_MtEQw, skADvkxtzTbKG5zMXvQkjQ, M42_EaujaIY00QvUDmpemQ,
--   taAruVMXFkuag4SLAYzZGw, ZVxqtR9LvzxU5f5WfEnUoA, 4vEJuplKRc9DwUOWsk2-jg, y9xG-LYXEZ9KFLBxggtmQA,
--   OlskaKQW18_pYBz9Bw9veg, _c554hqX4FB3JsGsTDo_zw.
-- 규칙:
--   * granite_panel 벽체는 d84a1fb 네이티브 600mm 줄눈 사용 → 수동 줄눈 0건(징크/벽돌/목재 사이딩만 용접 리브).
--   * 모든 walkable ShopFloor 출입문 통로(door ± 0.95m, ShopFit/ShopProps 호환) 100% 개방 유지.
--   * 전화번호·인물·차량번호·URL·제3자 로고·LeafyGrass·구형 관목 0건(MeshTemplates.placeShrub 전용).

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new

local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local NEON = Enum.Material.Neon
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"
local GLASS_BLUE = rgb(44, 58, 66)
local GLASS_DARK = rgb(30, 36, 40)
local GLASS_TEAL = rgb(48, 66, 68)
local PIPE_SILVER = rgb(174, 178, 184)
local GAS_YELLOW = rgb(214, 182, 62)
local WARM_GLOW = rgb(255, 228, 174)
local STAIN_COL = rgb(78, 76, 72)

local Gangnam1West: { [string]: (Model) -> () } = {}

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
	"^GroundFiller",
}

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

-- 투명 유리창 뒤로 키트 전면 껍데기(ShellFrontPier*/ShellFrontHeader)가 비치지 않도록 제거하고
-- 출입문(±0.95m) 바깥 전면에 보이지 않는 충돌벽을 보완한다.
local function stripShellFront(model: Model, f: Dress.Face, width: number, doorU: number)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
	local h = width / 2
	for _, seg in { { -h, doorU - 0.95 }, { doorU + 0.95, h } } do
		if seg[2] - seg[1] > 0.05 then
			local c = Dress.box(
				f,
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
end

-- ============================================================================
-- 공용 디테일 헬퍼(EXPERT_FACADE.md — 용접 반복부재 + 실사 PBR 식생 + 설비/옥상)
-- ============================================================================

-- 용접 리브·줄눈(1파트 Union; granite_panel 외벽에는 절대 호출하지 않는다!)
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
	look: Dress.Look,
	thick: number?,
	proj: number?
)
	local pieces: { BasePart } = {}
	local th = thick or 0.022
	local pr = proj or 0.024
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
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.CastShadow = false
	mesh.CFrame = f.cf * CFrame.new(V(midU, midV, wOff) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 직선 난간·펜스(1파트 Union)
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
	horiz: boolean?,
	solid: boolean?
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
			addP(V(width, 0.055, 0.045), V(0, py, 0))
		end
		for _, px in { -width / 2, 0, width / 2 } do
			addP(V(0.055, height, 0.055), V(px, height / 2, 0))
		end
	else
		addP(V(width, 0.055, 0.055), V(0, height - 0.03, 0))
		addP(V(width, 0.05, 0.05), V(0, 0.1, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width / 2 + width * i / count
			local bw = if i == 0 or i == count then 0.055 else 0.032
			addP(V(bw, height, bw), V(px, height / 2, 0))
		end
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 X자 목재 격자 난간(98-16 데크 시그니처, 1파트 Union)
local function weldedLattice(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bays: number,
	look: Dress.Look,
	solid: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3, roll: number?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		local cf = CFrame.new(pos * SPM)
		if roll then
			cf *= CFrame.Angles(0, 0, roll)
		end
		p.CFrame = cf
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addP(V(width, 0.06, 0.06), V(0, height - 0.03, 0))
	addP(V(width, 0.05, 0.05), V(0, 0.08, 0))
	local n = math.max(1, bays)
	local bw = width / n
	local innerH = math.max(0.24, height - 0.14)
	local diagLen = math.sqrt(bw * bw + innerH * innerH)
	local ang = math.atan2(innerH, bw)
	for i = 0, n do
		addP(V(0.055, height, 0.055), V(-width / 2 + bw * i, height / 2, 0))
	end
	for i = 0, n - 1 do
		local cx = -width / 2 + bw * (i + 0.5)
		addP(V(diagLen, 0.036, 0.036), V(cx, height / 2, 0), ang)
		addP(V(diagLen, 0.036, 0.036), V(cx, height / 2, 0), -ang)
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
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
	Dress.box(
		f,
		"PotSoil",
		u,
		v0 + potH - 0.02,
		w,
		potW - 0.04,
		0.03,
		potW - 0.04,
		{ color = rgb(72, 58, 44), material = Enum.Material.Ground }
	)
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

-- 고밀도 창문(창대 + 창대 하단 빗물 얼룩 + 옵션 블라인드/방범창)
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
		blind: Color3?,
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
		sill = o.sill or rgb(168, 166, 162),
	})
	if o.blind then
		Dress.box(
			f,
			"InnerBlind",
			u,
			v + sv * 0.22,
			wOff + 0.075,
			su - 0.14,
			sv * 0.36,
			0.02,
			{ color = o.blind }
		)
	end
	if o.stain == true then
		for _, s in { -1, 1 } do
			local st = Dress.box(
				f,
				"RainStain",
				u + s * (su * 0.44),
				v - sv * 0.5 - 0.34,
				wOff + 0.012,
				0.14,
				0.42,
				0.01,
				{ color = STAIN_COL }
			)
			st.Transparency = 0.72
			st.CastShadow = false
		end
	end
end

-- 상가 유리창(멀리언 + 상단 헤더 + 하단 킥플레이트)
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
	local mid, w = (u0 + u1) / 2, u1 - u0
	local cy, ch = (v0 + v1) / 2, v1 - v0
	local wz = wOff or 0.1
	if solid then
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	else
		Dress.pane(f, mid, cy, w, ch, tint, 0.42)
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, cy, wz + 0.03, 0.055, ch, 0.06, flook)
	end
	Dress.box(f, "ShopMullionTop", mid, v1 - 0.03, wz + 0.03, w, 0.06, 0.06, flook)
	Dress.box(f, "ShopKickplate", mid, v0 + 0.06, wz + 0.03, w, 0.12, 0.06, flook)
end

-- 개방 상가 출입문 풀 트림(door ± 0.95m 100% 통과 가능, CanCollide=false)
local function shopDoorTrim(
	f: Dress.Face,
	doorU: number,
	v0: number,
	v1: number,
	frameCol: Color3,
	opts: {
		matW: number?,
		matY: number?,
		shutter: boolean?,
		wOff: number?,
		openTag: boolean?,
	}?
)
	local o = opts or {}
	local w = o.wOff or 0.06
	local flook: Dress.Look = { color = frameCol, material = METAL }
	local st: Dress.Look = { color = PIPE_SILVER, material = METAL }
	local h = v1 - v0
	for _, s in { -1, 1 } do
		Dress.box(f, "DoorJamb", doorU + s * 0.97, v0 + h / 2, w + 0.03, 0.07, h, 0.12, flook)
	end
	Dress.box(f, "DoorTransom", doorU, v1 + 0.05, w + 0.03, 2.02, 0.1, 0.12, flook)
	Dress.box(f, "DoorThreshold", doorU, v0 + 0.012, w + 0.04, 1.94, 0.024, 0.16, st)
	-- 열린 문짝 측면 손잡이·푸시플레이트(가장자리만 장식, 통로 중앙 ±0.85m 완전 개방)
	Dress.box(f, "DoorHandleBar", doorU + 0.89, v0 + 1.05, w + 0.11, 0.04, 0.56, 0.06, st)
	Dress.box(f, "DoorPushPlate", doorU + 0.89, v0 + 1.05, w + 0.07, 0.08, 0.34, 0.02, st)
	-- 납작한 매트(ShopApron/데크 윗면 위 밀착, 통행 무해)
	local matW = o.matW or 1.35
	local matY = o.matY or 0.152
	Dress.box(f, "DoorMat", doorU, matY, w + 0.44, matW, 0.022, 0.68, {
		color = rgb(44, 46, 50),
		material = Enum.Material.Fabric,
	})
	if o.shutter ~= false then
		Dress.box(f, "ShutterBox", doorU, v1 + 0.14, w + 0.1, 2.04, 0.18, 0.18, {
			color = rgb(186, 188, 192),
			material = METAL,
		})
	end
	if o.openTag then
		Dress.sign(f, doorU - 0.72, v0 + 1.56, w + 0.09, 0.34, 0.2, rgb(36, 40, 44), {
			{ text = "OPEN", color = WHITE, sy = 0.74 },
		}, { lit = false })
	end
end

-- 비개방 계단실·보조 출입문 풀 어셈블리(문틀+문짝+유리창+손잡이+푸시+키패드+매트)
local function closedDoorDetail(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	dw: number,
	dh: number,
	frameCol: Color3,
	leafCol: Color3,
	opts: {
		glass: boolean?,
		keypad: boolean?,
		mat: boolean?,
		matY: number?,
	}?
)
	local o = opts or {}
	local flook: Dress.Look = { color = frameCol, material = METAL }
	local llook: Dress.Look = { color = leafCol, material = METAL }
	local st: Dress.Look = { color = PIPE_SILVER, material = METAL }
	Dress.box(f, "EntryFrameL", u - dw / 2 - 0.04, v0 + dh / 2, w + 0.03, 0.08, dh, 0.12, flook)
	Dress.box(f, "EntryFrameR", u + dw / 2 + 0.04, v0 + dh / 2, w + 0.03, 0.08, dh, 0.12, flook)
	Dress.box(f, "EntryHeader", u, v0 + dh + 0.04, w + 0.03, dw + 0.16, 0.08, 0.12, flook)
	Dress.box(f, "EntryLeaf", u, v0 + dh / 2, w, dw, dh - 0.02, 0.05, llook)
	if o.glass ~= false then
		Dress.box(f, "EntryGlass", u, v0 + dh * 0.56, w + 0.028, dw * 0.74, dh * 0.7, 0.02, {
			color = GLASS_DARK,
			reflect = 0.18,
		})
	end
	Dress.box(f, "EntryHandle", u + dw * 0.34, v0 + 1.05, w + 0.07, 0.04, 0.44, 0.05, st)
	Dress.box(f, "EntryPush", u + dw * 0.34, v0 + 1.05, w + 0.04, 0.09, 0.28, 0.02, st)
	if o.keypad then
		Dress.box(f, "EntryKeypad", u + dw / 2 + 0.16, v0 + 1.28, w + 0.04, 0.13, 0.22, 0.05, {
			color = INK,
			material = METAL,
		})
	end
	if o.mat then
		Dress.box(f, "EntryMat", u, o.matY or 0.152, w + 0.4, dw * 0.86, 0.02, 0.58, {
			color = rgb(48, 50, 54),
			material = Enum.Material.Fabric,
		})
	end
end

-- 리브 + 옵션 줄무늬가 붙은 경사 어닝
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3,
	ribs: number?,
	stripeCol: Color3?
)
	Dress.awning(f, u, v, su, out, drop, color)
	local armLook: Dress.Look = { color = rgb(62, 66, 72), material = METAL }
	local n = math.max(2, ribs or math.round(su / 1.4))
	local ang = math.atan2(drop, out)
	local len = math.sqrt(out * out + drop * drop)
	for i = 0, n do
		local ru = u - su / 2 + su * i / n
		local rib =
			Dress.box(f, "AwningRib", ru, v - drop / 2 - 0.04, out / 2, 0.035, 0.04, len, armLook)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop / 2 - 0.04, out / 2) * SPM)
			* CFrame.Angles(ang, 0, 0)
		if stripeCol and i < n then
			local suMid = ru + (su / n) * 0.5
			local stripe = Dress.box(
				f,
				"AwningStripe",
				suMid,
				v - drop / 2 + 0.018,
				out / 2,
				0.1,
				0.022,
				len - 0.02,
				{ color = stripeCol, material = Enum.Material.Fabric }
			)
			stripe.CFrame = f.cf
				* CFrame.new(V(suMid, v - drop / 2 + 0.018, out / 2) * SPM)
				* CFrame.Angles(ang, 0, 0)
		end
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

-- 입체 간판 박스 + 옵션 상단 투광등(Swan-neck lamps)
local function signBox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	depth: number,
	frameCol: Color3,
	boardCol: Color3?,
	labels: { Dress.Label },
	opts: { lamps: number?, lit: boolean? }?
): Part
	local o = opts or {}
	Dress.box(f, "SignCase", u, v, w + depth / 2, su + 0.08, sv + 0.08, depth, {
		color = frameCol,
		material = METAL,
	})
	local signPart =
		Dress.sign(f, u, v, w + depth + 0.03, su, sv, boardCol, labels, { lit = o.lit })
	if o.lamps and o.lamps > 0 then
		local armLook: Dress.Look = { color = INK, material = METAL }
		for i = 1, o.lamps do
			local lu = u
				- su * 0.36
				+ (if o.lamps > 1 then su * 0.72 * (i - 1) / (o.lamps - 1) else 0)
			Dress.box(
				f,
				"SignLampArm",
				lu,
				v + sv / 2 + 0.14,
				w + depth + 0.24,
				0.035,
				0.035,
				0.46,
				armLook
			)
			Dress.box(
				f,
				"SignLampHead",
				lu,
				v + sv / 2 + 0.08,
				w + depth + 0.45,
				0.14,
				0.08,
				0.14,
				armLook
			)
		end
	end
	return signPart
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
	local bodyLook: Dress.Look = { color = rgb(226, 226, 222), material = METAL }
	local darkLook: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local hoseLook: Dress.Look = { color = rgb(52, 54, 58), material = CONCRETE }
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

-- 한국형 도로명주소 건물번호판(강남1길 + 번지)
local function addrPlate(f: Dress.Face, u: number, v: number, w: number, numText: string)
	Dress.sign(f, u, v, w, 0.36, 0.32, rgb(28, 62, 118), {
		{ text = "강남1길", color = WHITE, y = 0.24, sy = 0.24 },
		{ text = numText, color = WHITE, y = 0.66, sy = 0.56, thick = 0.02 },
	}, { lit = false })
end

-- CCTV 안내 스티커(실물 부착 위치용, 전화번호·로고 0건)
local function cctvPlaque(f: Dress.Face, u: number, v: number, w: number)
	Dress.sign(f, u, v, w, 0.28, 0.22, rgb(216, 178, 44), {
		{ text = "CCTV", color = INK, y = 0.36, sy = 0.46, thick = 0.02 },
		{ text = "작동중", color = INK, y = 0.76, sy = 0.28 },
	}, { lit = false })
end

-- 옥상 설비(계단실 옥탑 + 스텐 원통 물탱크 + 환기 스택 + 옵션 안전난간)
local function rooftopGear(
	f: Dress.Face,
	topY: number,
	depth: number,
	wallLook: Dress.Look,
	opts: {
		stairU: number?,
		tankU: number?,
		skipStair: boolean?,
		railW: number?,
	}?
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
			topY + 2.35,
			depth - 3.6,
			depth - 0.9,
			wallLook
		)
		Dress.box(f, "RoofStairCap", su, topY + 2.42, -(depth - 2.25), 2.86, 0.14, 2.86, stand)
		Dress.box(f, "RoofStairDoor", su, topY + 1.0, -(depth - 3.62), 0.95, 1.95, 0.06, {
			color = rgb(118, 122, 126),
			material = METAL,
		})
	end
	-- 옥상 환기 파이프
	local vent =
		Dress.box(f, "RoofVentStack", tu - 1.35, topY + 0.42, -(depth - 2.2), 0.84, 0.2, 0.2, stand)
	vent.Shape = Enum.PartType.Cylinder
	vent.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	if o.railW then
		weldedRail(
			f,
			"RoofGuardRail",
			0,
			topY + 0.45,
			-0.25,
			o.railW,
			0.85,
			14,
			stand,
			false,
			false
		)
	end
end

-- 측면·후면 고밀도 마감(창+창대+얼룩+실외기+배관+선홈통+환기캡; 좁은 이격면은 실외기 생략 가능)
local function dressSideAndRear(
	faces: { Dress.Face },
	levels: { number },
	frame: Color3,
	glass: Color3,
	topY: number,
	opts: { flushIndex: number?, pipeCol: Color3? }?
)
	local o = opts or {}
	for idx, f in faces do
		for _, lv in levels do
			for _, k in { -0.26, 0.24 } do
				windowRich(
					f,
					f.width * k,
					lv,
					1.38,
					1.2,
					{ frame = frame, glass = glass, cols = 2 }
				)
			end
		end
		local isFlush = o.flushIndex == idx
		downpipe(f, f.width * 0.44, 0.1, topY, 0.12, o.pipeCol or INK)
		ventCap(f, -f.width * 0.36, levels[1] + 0.65, 0)
		if not isFlush then
			if idx == 1 then
				acUnit(f, 0, levels[1] - 0.85, 0, true, 0.95)
				cableBox(f, -f.width * 0.38, 1.65, 0.12)
			elseif idx == 2 then
				gasPipeAndMeter(f, -f.width * 0.4, 0.15, topY - 0.8, 0.12)
			end
		end
	end
end

-- ============================================================================
-- 1) 강남1길 98-6: 회색 세로 골 징크 3층 + 좌측 3단 우드/베이지 포인트 베이 +
--    1층 Tupperware · 우측 계단실 · 접힌 연노랑 파라솔 · 원목 벤치 · 다수 화분 + 2층 와이즈학원
-- 근거: VHmreWk2n-4mZaZFNnBRSA:354, 2GW9abIQ4N6FSSaePDSX8w:354 (crops1 TL)
-- ============================================================================
Gangnam1West["강남1길 98-6"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.35 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -0.35
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local zinc: Dress.Look = { color = rgb(146, 150, 156), family = "metal_panel" }
	local zincRib: Dress.Look = { color = rgb(92, 96, 104), material = METAL }
	local woodMid: Dress.Look = { color = rgb(156, 114, 82), family = "wood_slat" }
	local woodDark: Dress.Look = { color = rgb(62, 46, 38), family = "wood_slat" }
	local oliveStone: Dress.Look = { color = rgb(176, 136, 102), family = "granite_panel" }
	local orangeAcc: Dress.Look = { color = rgb(212, 96, 52), material = METAL }
	local darkBase: Dress.Look = { color = rgb(54, 56, 60), family = "slate_stone" }
	local brickApron: Dress.Look = { color = rgb(134, 88, 70), family = "brick_red" }
	local split = -2.85

	-- 본체(우측 스탠딩심 징크 + 좌측 3단 층별 컬러 베이: 1F 다크우드, 2F 적갈색 우드, 3F 올리브베이지 석재)
	Dress.mass(F, "ZincMass", split, h, 3.4, TOP, 0, b.D, zinc)
	Dress.mass(F, "LeftWood2F", -h, split, 3.4, 6.95, 0.22, b.D, woodMid)
	Dress.mass(F, "LeftStone3F", -h, split, 6.95, TOP, 0.22, b.D, oliveStone)
	Dress.box(F, "LeftSpandrel2F", (-h + split) / 2, 6.95, -0.18, split + h, 0.36, 0.1, darkBase)
	-- 징크 세로 이음매 리브(1파트 Union)
	weldedRibs(
		F,
		"ZincStandingSeams",
		split + 0.12,
		h - 0.12,
		3.48,
		TOP - 0.08,
		nil,
		0.52,
		0.02,
		zincRib,
		0.03,
		0.04
	)

	-- 1층 외벽(Tupperware 쇼윈도·문 + 우측 계단실 입구)
	Dress.wall(F, "Base1F", split, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = -2.6, u1 = door - 0.95, v0 = 0.08, v1 = 2.52 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
		{ u0 = 2.35, u1 = 4.35, v0 = 0.05, v1 = 2.48 },
	})
	Dress.box(F, "LeftBaseWood", (-h + split) / 2, 1.7, -0.06, split + h, 3.4, 0.32, woodDark)
	for _, f in { L, R, B } do
		Dress.wall(f, "SideBase", -f.width / 2, f.width / 2, 0, 3.4, 0.12, darkBase)
	end

	-- 우측 세로 창열 주황·브라운 포인트 패널(crops1 TL 실측: 2~3층 창 사이 주황, 1~2층 창 사이 진갈색)
	Dress.box(F, "OrangeAccPanel", 3.2, 6.9, 0.03, 1.48, 1.32, 0.06, orangeAcc)
	Dress.box(
		F,
		"BrownAccPanel",
		3.2,
		3.65,
		0.03,
		1.48,
		0.95,
		0.06,
		{ color = rgb(98, 56, 42), material = METAL }
	)

	-- 1층 Tupperware 쇼윈도 + 개방 문 트림 + 창문 '타파웨어' 시트 + 내부 분홍 포스터(문구 미판독 → 그래픽)
	glazing(F, -2.6, door - 0.95, 0.08, 2.52, 2, INK, GLASS_DARK, false, 0.06)
	shopDoorTrim(F, door, 0.02, 2.52, INK, { openTag = true, matY = 0.088 })
	fitSignCanvas(
		Dress.sign(F, -1.92, 1.38, 0.14, 0.88, 0.42, nil, {
			{ text = "타파웨어", color = WHITE, sy = 0.72 },
		}, { lit = false }),
		96
	)
	Dress.box(
		F,
		"PinkPosterCard",
		-0.95,
		1.12,
		-0.22,
		0.56,
		0.86,
		0.03,
		{ color = rgb(216, 128, 152) }
	)
	-- 우측 계단실 유리문 + 적갈색 좌측 포인트 기둥 + 벽등 + CCTV
	closedDoorDetail(
		F,
		3.35,
		0.05,
		0.04,
		1.65,
		2.38,
		INK,
		rgb(44, 48, 52),
		{ glass = true, keypad = true, mat = true, matY = 0.088 }
	)
	Dress.box(
		F,
		"StairRedPanel",
		2.05,
		1.25,
		0.06,
		0.48,
		2.42,
		0.08,
		{ color = rgb(156, 62, 46), material = METAL }
	)
	Dress.box(
		F,
		"StairWallDownlight",
		3.35,
		2.68,
		0.12,
		0.24,
		0.06,
		0.24,
		{ color = WARM_GLOW, material = NEON }
	)

	-- 1층 흰 Tupperware 입체 간판 + 2층 짙은 가로 'W 와이즈학원' 간판(전화번호 제외)
	fitSignCanvas(
		signBox(F, -0.45, 3.18, 0.12, 4.3, 0.76, 0.2, rgb(206, 208, 212), rgb(244, 244, 242), {
			{ text = "Tupperware", color = INK, sy = 0.68, thick = 0.03 },
		}, { lit = true }),
		112
	)
	fitSignCanvas(
		signBox(F, -0.4, 6.68, 0.1, 5.1, 0.72, 0.18, rgb(36, 38, 42), rgb(40, 42, 46), {
			{
				text = '<font color="#E47A38">W</font> 와이즈학원',
				color = WHITE,
				sy = 0.76,
				thick = 0.025,
			},
		}, { lit = true }),
		108
	)

	-- 2·3층 창문(창대 + 빗물 얼룩 + 내부 블라인드)
	for _, lv in { 5.15, 8.65 } do
		windowRich(
			F,
			-0.35,
			lv,
			3.3,
			1.55,
			{ frame = INK, glass = GLASS_TEAL, cols = 3, blind = rgb(214, 212, 204) }
		)
		windowRich(F, 3.2, lv, 1.48, 1.55, { frame = INK, glass = GLASS_TEAL, cols = 2 })
		windowRich(F, -4.3, lv, 1.65, 1.45, { frame = INK, glass = GLASS_TEAL, cols = 2, w = -0.2 })
	end

	-- 앞마당 붉은 벽돌 포장(2.6m, Gangnam1WestStreet ShopApron -9.36 과 0겹침) + 실측 소품
	Dress.box(F, "BrickApron", 0, 0.04, 1.32, b.W, 0.07, 2.64, brickApron, true)
	-- 시그니처 접힌 연노랑 캔틸레버 파라솔(crops1 TL 실측, 우측 문 통로 밖 u=2.05)
	Dress.box(F, "ParasolBase", 2.05, 0.14, 1.75, 0.48, 0.14, 0.48, darkBase, true)
	Dress.box(F, "ParasolArm", 1.75, 1.35, 1.75, 0.08, 2.4, 0.08, woodDark)
	Dress.box(F, "ParasolTopArm", 1.9, 2.52, 1.75, 0.42, 0.07, 0.07, woodDark)
	local folded = Dress.box(F, "FoldedYellowParasol", 2.08, 1.38, 1.75, 1.65, 0.34, 0.34, {
		color = rgb(222, 224, 142),
		material = Enum.Material.Fabric,
	})
	folded.Shape = Enum.PartType.Cylinder
	folded.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	-- 원목 벤치 + 실사 화분 군집(MeshTemplates.placeShrub, LeafyGrass 0건!)
	Dress.box(F, "WoodBenchTop", 3.45, 0.44, 1.55, 1.6, 0.07, 0.44, woodDark, true)
	for _, lu in { 2.8, 4.1 } do
		Dress.box(F, "WoodBenchLeg", lu, 0.24, 1.55, 0.07, 0.38, 0.38, woodDark, true)
	end
	for _, ps in
		{
			{ 1.25, 1.92, 0.34, 0.32, rgb(156, 84, 58), rgb(74, 118, 56), "pot_plant" },
			{ 1.68, 2.1, 0.28, 0.28, rgb(64, 66, 70), rgb(86, 126, 62), "boxwood" },
			{ 2.55, 2.12, 0.32, 0.32, rgb(152, 78, 54), rgb(78, 120, 58), "pot_plant" },
			{ 3.05, 2.08, 0.3, 0.28, rgb(164, 92, 66), rgb(92, 132, 64), "fern" },
			{ 4.35, 1.95, 0.36, 0.34, rgb(146, 82, 58), rgb(72, 114, 54), "boxwood" },
			{ 4.82, 1.82, 0.3, 0.3, rgb(68, 70, 74), rgb(84, 122, 60), "pot_plant" },
		}
	do
		pottedPlant(
			F,
			ps[1] :: number,
			0.075,
			ps[2] :: number,
			ps[3] :: number,
			ps[4] :: number,
			ps[5] :: Color3,
			ps[6] :: Color3,
			ps[7] :: MeshTemplates.ShrubKind
		)
	end
	-- 좌측 독립 '와이즈학원' 지주 간판 + 화단 관목
	Dress.box(F, "PylonSign", -5.2, 1.08, 2.0, 0.56, 1.85, 0.16, {
		color = rgb(58, 44, 38),
		material = METAL,
	}, true)
	fitSignCanvas(
		Dress.sign(F, -5.2, 1.28, 2.1, 0.48, 1.15, nil, {
			{ text = "와이즈\n학원", color = WHITE, sy = 0.72, thick = 0.02 },
		}),
		124
	)
	placeShrubOnFace(
		F,
		"LeftBedShrub",
		-4.35,
		0.08,
		1.9,
		1.15,
		0.72,
		0.9,
		rgb(76, 114, 56),
		"boxwood"
	)

	cctvCam(F, 1.65, 3.0, 0.16)
	cctvPlaque(F, 1.95, 1.82, 0.19)
	addrPlate(F, 4.95, 1.95, 0.19, "98-6")
	Dress.parapet(b, TOP, 0.45, zinc, rgb(76, 80, 86))
	rooftopGear(F, TOP, b.D, zinc, { stairU = -3.8, tankU = 2.6 })
	dressSideAndRear({ L, R }, { 5.15, 8.65 }, INK, GLASS_TEAL, TOP)
end

-- ============================================================================
-- 2) 강남1길 98-10: 밝은 크림 2층 + 좌측 회색 granite_panel 계단실 탑 + 옥상 푸른 유리 온실 +
--    황토 노랑 서측 외벽 + 1층 주황 리브 어닝(타코비·아이스크림 할인매장·분홍 뽑기·스낵랙) + 2층 잉글리시아이
-- 근거: Rij2cWDn42U2haFZvCsv7A:353, 22q12Us2S2iKWlTOKwvOhQ:353 (crops1 TR & BL 우측)
-- ============================================================================
Gangnam1West["강남1길 98-10"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.55 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local door = b.doorU or -0.55
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local cream: Dress.Look = { color = rgb(236, 234, 228), family = "dryvit" }
	local sideMustard: Dress.Look = { color = rgb(196, 176, 126), family = "dryvit" }
	local towerGrey: Dress.Look = { color = rgb(120, 124, 128), family = "granite_panel" }
	local steelBlue: Dress.Look = { color = rgb(58, 108, 168), material = METAL }
	local sunGlass: Dress.Look = { color = rgb(72, 134, 192), reflect = 0.28 }
	local split = -3.25

	-- 본체(2층 크림, 서측 L은 실측 황토 노랑 dryvit!) + 좌측 계단실 탑(granite_panel 네이티브 줄눈, 높이 9.2m)
	Dress.mass(F, "UpperCream", split, h, 3.4, TOP, 0, b.D, cream)
	Dress.mass(F, "StairTower", -h, split, 3.4, 9.2, 0, b.D, towerGrey)
	Dress.box(L, "WestYellowClad", 0, 6.3, 0.02, L.width - 0.1, 5.8, 0.06, sideMustard)
	Dress.wall(F, "Tower1F", -h, split, 0, 3.4, 0.18, towerGrey, {
		{ u0 = -5.15, u1 = -3.65, v0 = 0.02, v1 = 2.45 },
	})
	Dress.wall(F, "Cream1F", split, h, 0, 3.4, 0.16, cream, {
		{ u0 = -3.05, u1 = door - 0.95, v0 = 0.05, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = 0.75, u1 = 5.45, v0 = 0.05, v1 = 2.48 },
	})
	Dress.wall(L, "Side1FWest", -L.width / 2, L.width / 2, 0, 3.4, 0.12, sideMustard)
	for _, f in { R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, cream)
	end

	-- 좌측 계단실 탑: 5단 좁은 가로 띠창 + 1층 입구 풀 어셈블리 + 하늘색 '잉글리시아이' 소형 간판 + 안내판
	closedDoorDetail(
		F,
		-4.4,
		0.04,
		0.04,
		1.45,
		2.38,
		INK,
		rgb(42, 46, 52),
		{ glass = true, keypad = true, mat = true }
	)
	fitSignCanvas(
		Dress.sign(F, -4.4, 2.75, 0.24, 1.92, 0.42, rgb(74, 184, 224), {
			{ text = "잉글리시아이", color = WHITE, sy = 0.74, thick = 0.02 },
		}),
		96
	)
	Dress.box(
		F,
		"LobbyNoticeFrame",
		-5.32,
		1.68,
		0.21,
		0.34,
		0.62,
		0.04,
		{ color = rgb(62, 146, 206) }
	)
	for i = 0, 4 do
		windowRich(F, -4.45, 3.95 + i * 0.98, 1.75, 0.36, {
			frame = WHITE,
			glass = GLASS_BLUE,
			cols = 1,
			stain = false,
		})
	end

	-- 1층 좌측 타코비 타코야끼 + 우측 아이스크림 할인매장 + 주황 리브 어닝(crops1 TR 실측!)
	glazing(F, -3.05, door - 0.95, 0.05, 2.48, 2, INK, GLASS_DARK, false, 0.06)
	shopDoorTrim(F, door, 0.02, 2.48, INK, { openTag = false })
	-- 타코비 유리창 원형 그래픽 장식(메뉴 사진 느낌, 문구 창작 없음)
	for _, tu in { -2.55, -1.78 } do
		local disc = Dress.box(
			F,
			"TakoGraphic",
			tu,
			0.95,
			0.09,
			0.03,
			0.72,
			0.72,
			{ color = rgb(146, 48, 38) }
		)
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	glazing(F, 0.75, 5.45, 0.05, 2.48, 4, rgb(42, 128, 196), rgb(64, 108, 146), false, 0.06)
	fitSignCanvas(
		Dress.sign(F, 3.1, 0.68, 0.14, 4.45, 0.78, rgb(46, 142, 212), {
			{ text = "아이스크림 & 세계과자", color = WHITE, sy = 0.44, thick = 0.02 },
		}, { lit = false }),
		104,
		{ noRichText = true }
	)
	fitSignCanvas(
		Dress.sign(F, 3.1, 1.16, 0.15, 4.45, 0.24, rgb(214, 48, 52), {
			{ text = "아이스크림 할인매장", color = WHITE, sy = 0.74 },
		}, { lit = false }),
		96
	)
	ribbedAwning(F, 1.25, 2.86, 8.85, 1.15, 0.36, rgb(228, 122, 54), 6)
	fitSignCanvas(
		signBox(F, -1.1, 3.38, 0.14, 4.15, 0.92, 0.18, rgb(186, 46, 36), rgb(206, 54, 40), {
			{ text = "TAKOBI", color = rgb(246, 226, 140), x = 0.2, sx = 0.28, sy = 0.36 },
			{
				text = "타코비\n타코야끼",
				color = WHITE,
				x = 0.64,
				sx = 0.6,
				sy = 0.84,
				thick = 0.025,
			},
		}, { lit = true }),
		116
	)
	fitSignCanvas(
		signBox(F, 3.3, 3.38, 0.14, 4.45, 0.92, 0.18, rgb(212, 216, 220), rgb(244, 246, 248), {
			{
				text = "아이스크림",
				color = rgb(30, 142, 206),
				y = 0.3,
				sy = 0.4,
				thick = 0.025,
			},
			{ text = "할인매장", color = rgb(218, 46, 44), y = 0.74, sy = 0.44, thick = 0.03 },
		}, { lit = true }),
		116
	)
	-- 좌측 분홍 소형 자판기/뽑기(ShopApron Y=0.14 위에 밀착) + 우측 노랑 스낵 진열대(crops1 TR 실측!)
	Dress.box(F, "PinkKioskBody", -3.15, 0.56, 0.52, 0.54, 0.84, 0.44, {
		color = rgb(228, 142, 178),
		material = METAL,
	}, true)
	Dress.box(F, "PinkKioskTop", -3.15, 1.18, 0.52, 0.52, 0.42, 0.42, {
		color = rgb(216, 232, 242),
		reflect = 0.18,
	})
	Dress.box(F, "SnackRack", 4.92, 0.62, 0.48, 0.72, 0.96, 0.38, {
		color = rgb(232, 198, 56),
		material = METAL,
	}, true)
	for k = 0, 2 do
		Dress.box(F, "SnackShelf", 4.92, 0.36 + k * 0.28, 0.66, 0.64, 0.16, 0.06, {
			color = if k == 1 then rgb(76, 168, 92) else WHITE,
		})
	end

	-- 2층 잉글리시아이 배너 2종 + 창문 커리큘럼 스티커 + 상단 간판 + 우측 실외기(crops1 TR 실측!)
	fitSignCanvas(
		Dress.sign(F, 0.2, 4.22, 0.2, 5.5, 0.64, rgb(86, 176, 234), {
			{ text = "영어 말하기 쾌속 질주", color = WHITE, sy = 0.64, thick = 0.02 },
		}),
		104
	)
	fitSignCanvas(
		Dress.sign(F, 3.85, 4.22, 0.2, 1.9, 0.64, rgb(42, 92, 174), {
			{ text = "신학기\n회원모집", color = WHITE, sy = 0.74, thick = 0.02 },
		}),
		108
	)
	acUnit(F, 5.15, 4.18, 0.04, true, 0.75) -- crops1 TR 우측 2층 발코니 위 실외기!
	windowRich(F, 1.25, 5.48, 8.2, 1.52, { frame = rgb(54, 60, 68), glass = GLASS_BLUE, cols = 5 })
	fitSignCanvas(
		Dress.sign(F, 3.6, 5.48, 0.15, 1.45, 1.12, rgb(42, 128, 198), {
			{
				text = "파닉스\n기초심화\n내신대비",
				color = WHITE,
				sy = 0.82,
				thick = 0.02,
			},
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		signBox(F, 1.25, 6.72, 0.1, 7.6, 0.74, 0.16, rgb(212, 216, 220), rgb(244, 246, 248), {
			{
				text = '<font color="#E6B830">잉글리시</font><font color="#2B8CC8">아이</font>',
				color = rgb(43, 140, 200),
				sy = 0.8,
				stroke = rgb(36, 76, 128),
				thick = 0.025,
			},
		}, { lit = true }),
		116
	)

	-- 옥상 푸른 유리 온실 선룸(3층) + 뒤편 테라코타 소형 지붕(crops1 TR 상단 실측: 선룸 뒤편 d=-4.8 배치!)
	Dress.box(F, "SunroomGlass", 1.25, 7.95, -0.45, 8.7, 1.7, 0.06, sunGlass)
	local sunroomPosts: { BasePart } = {}
	for i = 0, 6 do
		table.insert(
			sunroomPosts,
			Dress.box(F, "SunroomPost", -3.1 + 8.7 * i / 6, 7.95, -0.4, 0.08, 1.75, 0.1, steelBlue)
		)
	end
	local sunroomPostsU = Dress.weld(sunroomPosts, "SunroomPosts", steelBlue)
	sunroomPostsU.CanCollide = false
	sunroomPostsU.Parent = F.parent
	Dress.box(F, "SunroomRoof", 1.25, 8.85, -2.5, 8.9, 0.14, 4.3, steelBlue)
	local backRoofF: Dress.Face = {
		cf = F.cf * CFrame.new(V(1.25, 0, -4.85) * SPM),
		width = 4.4,
		parent = F.parent,
	}
	Dress.pitched(
		backRoofF,
		4.4,
		4.2,
		8.85,
		0.78,
		0.15,
		{ color = rgb(164, 72, 54), family = "roof_tile" }
	)

	cctvCam(F, -3.35, 3.05, 0.18)
	addrPlate(F, -3.55, 1.98, 0.21, "98-10")
	rooftopGear(F, TOP, b.D, cream, { skipStair = true, tankU = 2.8 })
	dressSideAndRear({ L, R }, { 5.2 }, INK, GLASS_BLUE, TOP)
end

-- ============================================================================
-- 3) 강남1길 98-12: 회색 granite_panel 3층(수동 줄눈 0건!) + 1층 필로티 목재 소핏·네오·복권판매점 +
--    2·3층 우측 경사 스탠딩심 차콜 징크 창박스 + 피아노 칸타빌레
-- 주의: L(서측) 은 98-14 와 0.45m 초근접 → L 돌출 <= 0.12m (실외기/배관은 R·B 배치).
-- 근거: 22q12Us2S2iKWlTOKwvOhQ:353, NUzcnzak0iW0KRYVvLK_DA:353 (crops1 BL)
-- ============================================================================
Gangnam1West["강남1길 98-12"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.8 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -0.8
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(124, 122, 118), family = "granite_panel" }
	local charcoal: Dress.Look = { color = rgb(58, 62, 68), family = "metal_panel" }
	local zincRib: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local darkBase: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	local woodSoffit: Dress.Look = { color = rgb(126, 86, 58), family = "wood_slat" }

	-- granite_panel 자체 600mm 줄눈 사용 → 수동 joints() 완전 제거!
	Dress.mass(F, "UpperStone", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = -3.45, u1 = door - 0.95, v0 = 0.05, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = door + 0.95, u1 = 1.9, v0 = 0.05, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 검은 돌출 파시아 + 필로티 천장 목재 소핏·다운라이트(crops1 BL 실측!) + 네오 간판 2개 + 복권판매점 부스
	Dress.box(F, "Fascia1F", 0, 3.3, 0.22, b.W + 0.1, 0.7, 0.42, darkBase)
	Dress.box(F, "PilotiSoffit", 0, 2.92, 0.2, b.W - 0.8, 0.06, 0.36, woodSoffit)
	for _, du in { -2.2, 0.4, 2.8 } do
		Dress.box(
			F,
			"SoffitDownlight",
			du,
			2.88,
			0.22,
			0.16,
			0.02,
			0.16,
			{ color = WARM_GLOW, material = NEON }
		)
	end
	glazing(F, -3.45, door - 0.95, 0.05, 2.55, 2, INK, GLASS_DARK, false, 0.06)
	shopDoorTrim(F, door, 0.02, 2.55, INK, { openTag = false })
	glazing(F, door + 0.95, 1.9, 0.05, 2.55, 2, INK, GLASS_DARK, false, 0.06)
	-- 중앙 백라이트 '네오' + 우측 끝 미니 '네오' 코너 사인(crops1 BL 우측 끝 실측!)
	fitSignCanvas(
		signBox(F, -0.8, 3.3, 0.42, 1.25, 0.54, 0.14, rgb(42, 44, 48), rgb(244, 244, 242), {
			{ text = "네오", color = INK, y = 0.44, sy = 0.62, thick = 0.025 },
			{ text = "NEO", color = rgb(88, 90, 94), y = 0.84, sy = 0.2 },
		}, { lit = true }),
		108
	)
	fitSignCanvas(
		Dress.sign(F, 4.22, 3.3, 0.45, 0.52, 0.46, rgb(244, 244, 242), {
			{ text = "네오", color = INK, sy = 0.68, thick = 0.02 },
		}, { lit = true }),
		96
	)
	-- 우측 '복권판매점' 크림슨 행잉 간판 + 검은 부스 + 소형 세로 포스터(crops1 BL 실측!)
	Dress.box(F, "LottoBooth", 2.85, 1.24, 0.22, 1.48, 2.32, 0.3, {
		color = rgb(38, 40, 44),
		material = METAL,
	}, true)
	fitSignCanvas(
		signBox(F, 2.85, 2.38, 0.34, 1.52, 0.68, 0.14, rgb(168, 28, 34), rgb(196, 36, 40), {
			{ text = "복권판매점", color = WHITE, sy = 0.64, thick = 0.02 },
		}, { lit = true }),
		108
	)
	fitSignCanvas(
		Dress.sign(F, 3.42, 1.48, 0.39, 0.38, 0.66, rgb(212, 42, 46), {
			{ text = "복권\n판매점", color = WHITE, sy = 0.72 },
		}, { lit = false }),
		112
	)

	-- 2·3층 우측 경사 스탠딩심 차콜 징크 창박스(crops1 BL 실측: 아래가 약간 넓은 사다리꼴 + 용접 수직 리브!)
	for _, lv in { 5.65, 9.05 } do
		local bay = Dress.box(F, "ZincBay", 1.78, lv, 0.18, 4.85, 2.18, 0.36, charcoal)
		bay.CFrame *= CFrame.Angles(math.rad(-4), 0, 0)
		weldedRibs(
			F,
			"ZincBaySeams",
			-0.5,
			4.05,
			lv - 1.04,
			lv + 1.04,
			nil,
			0.56,
			0.38,
			zincRib,
			0.03,
			0.03
		)
		windowRich(
			F,
			1.5,
			lv,
			2.85,
			1.32,
			{ frame = INK, glass = GLASS_BLUE, cols = 3, w = 0.38, stain = false }
		)
		windowRich(F, -2.55, lv, 2.35, 1.32, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	fitSignCanvas(
		Dress.sign(F, -2.55, 5.92, 0.14, 2.1, 0.48, nil, {
			{ text = "칸 타 빌 레", color = WHITE, sy = 0.84, thick = 0.02 },
		}, { lit = false }),
		104
	)
	fitSignCanvas(
		Dress.sign(F, 1.5, 5.92, 0.52, 2.4, 0.48, nil, {
			{ text = "피  아  노", color = WHITE, sy = 0.84, thick = 0.02 },
		}, { lit = false }),
		104
	)
	-- 2층 상단 '피아노 CANTABILE' 배지 + 황금색 '칸타빌레 ♪' 입체 간판(전화번호 제외)
	Dress.box(
		F,
		"PianoSignBar",
		-0.05,
		7.35,
		0.14,
		6.7,
		0.54,
		0.16,
		{ color = rgb(34, 36, 40), material = METAL }
	)
	fitSignCanvas(
		Dress.sign(F, -2.6, 7.45, 0.26, 1.28, 0.84, rgb(42, 44, 48), {
			{ text = "피아노\nCANTABILE", color = WHITE, y = 0.44, sy = 0.64 },
			{ text = "||||||||||", color = WHITE, y = 0.88, sy = 0.16 },
		}, { lit = true }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, 0.45, 7.42, 0.26, 3.65, 0.92, nil, {
			{
				text = "칸타빌레 ♪",
				color = rgb(244, 206, 64),
				sy = 0.86,
				stroke = INK,
				thick = 0.03,
			},
		}, { lit = true }),
		124
	)

	cctvCam(F, -3.85, 2.82, 0.16)
	addrPlate(F, 4.25, 2.02, 0.19, "98-12")
	Dress.parapet(b, TOP, 0.45, stone, rgb(70, 72, 76))
	rooftopGear(F, TOP, b.D, stone, { stairU = -2.2, tankU = 2.0 })
	-- L(idx=1) 은 98-14 와 0.45m 초근접이므로 flushIndex=1 로 실외기/배관 생략!
	dressSideAndRear({ L, R }, { 5.65, 9.05 }, INK, GLASS_BLUE, TOP, { flushIndex = 1 })
end

-- ============================================================================
-- 4) 강남1길 98-14 보오그 미용실: 적벽돌 단층 상가 + 자주·크림 줄무늬 리브 어닝 +
--    창문 '보오그 Hairshop' 연속 레터링 띠 + 우측 흰 창·벽돌 화단(실사 PBR 관목)·이발소 회전등·주택 현관
-- 주의: R(동측) 은 98-12 와 0.45m 초근접 → R 돌출 <= 0.12m (실외기/배관은 L·B 배치).
-- 근거: NUzcnzak0iW0KRYVvLK_DA:353, gejxTprBCAAg5J91_MtEQw:353 (crops1 BR)
-- ============================================================================
Gangnam1West["강남1길 98-14"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 0.85 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.05
	local door = b.doorU or 0.85
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local brick: Dress.Look = { color = rgb(146, 86, 68), family = "brick_red" }
	local brickDark: Dress.Look = { color = rgb(112, 64, 50), family = "brick_red" }
	local concreteCap: Dress.Look = { color = rgb(156, 152, 146), family = "painted_concrete" }
	local coping = rgb(48, 50, 54)

	Dress.wall(F, "RedBrick", -h, h, 0, TOP, 0.18, brick, {
		{ u0 = -4.75, u1 = door - 0.95, v0 = 0.08, v1 = 2.38 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.38 },
		{ u0 = 3.75, u1 = 4.95, v0 = 0.02, v1 = 2.28 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "RedBrick", -f.width / 2, f.width / 2, 0, TOP, 0.14, brick)
	end
	Dress.mass(F, "RoofSlab", -h, h, TOP - 0.16, TOP, 0, b.D, {
		color = rgb(124, 122, 118),
		family = "painted_concrete",
	})
	-- 상단 적벽돌 수평 솔저코스 띠 + 용접 벽돌 줄눈(RedBrick t=0.18 바깥 w=0.186!)
	weldedRibs(
		F,
		"BrickSoldierBand",
		-h + 0.1,
		h - 0.1,
		3.68,
		3.92,
		0.22,
		0.45,
		0.186,
		brickDark,
		0.018,
		0.016
	)
	Dress.box(F, "PlinthBrick", 2.75, 0.14, 0.21, 1.95, 0.28, 0.08, brickDark)

	-- 쇼윈도 4베이 + 개방 문 트림 + '보오그 Hairshop' 연속 유리 레터링 띠(crops1 BR 실측!)
	glazing(F, -4.75, door - 0.95, 0.08, 2.38, 4, INK, GLASS_DARK, false, 0.06)
	shopDoorTrim(F, door, 0.02, 2.38, INK, { openTag = true })
	for _, su in { -4.05, -2.55, -1.05 } do
		fitSignCanvas(
			Dress.sign(F, su, 0.92, 0.13, 1.38, 0.24, rgb(32, 34, 38), {
				{ text = "보오그 Hairshop", color = WHITE, sy = 0.68 },
			}, { lit = false }),
			96
		)
	end

	-- 자주·크림 줄무늬 리브 어닝 + '보오그 | 미용실' 다크바 입체 간판(전화번호 제외)
	ribbedAwning(F, -1.55, 2.68, 6.75, 1.02, 0.32, rgb(108, 52, 64), 6, rgb(232, 224, 224))
	Dress.box(
		F,
		"SignBar",
		-1.45,
		3.24,
		0.2,
		4.15,
		0.58,
		0.16,
		{ color = rgb(44, 40, 40), material = METAL }
	)
	fitSignCanvas(
		Dress.sign(F, -2.18, 3.24, 0.31, 2.25, 0.52, nil, {
			{ text = "보오그", color = WHITE, sy = 0.86, thick = 0.03 },
		}, { lit = true }),
		116
	)
	Dress.box(
		F,
		"SignSubFrame",
		-0.35,
		3.24,
		0.3,
		1.18,
		0.38,
		0.04,
		{ color = WHITE, material = METAL }
	)
	fitSignCanvas(
		Dress.sign(F, -0.35, 3.24, 0.33, 1.1, 0.32, rgb(44, 40, 40), {
			{ text = "미용실", color = WHITE, sy = 0.72, thick = 0.02 },
		}, { lit = true }),
		104
	)

	-- 우측 흰 2분할 창(RedBrick t=0.18 바깥 w=0.18!) + 주택/보조 현관 + 적벽돌 화단(실사 PBR 관목, LeafyGrass 0건!) + 콘크리트 화분 블록 + 회전등
	windowRich(F, 2.65, 1.88, 0.78, 0.48, { frame = WHITE, glass = GLASS_BLUE, cols = 2, w = 0.18 })
	closedDoorDetail(
		F,
		4.35,
		0.04,
		0.04,
		1.15,
		2.24,
		INK,
		rgb(72, 42, 36),
		{ glass = false, keypad = true, mat = true }
	)
	-- 화단(ShopApron Y=0.14 위 밀착) + 실사 관목 3주
	Dress.box(F, "BrickPlanter", 2.68, 0.34, 0.44, 1.75, 0.4, 0.54, brick, true)
	Dress.box(F, "PlanterCap", 2.68, 0.55, 0.44, 1.82, 0.05, 0.6, concreteCap)
	placeShrubOnFace(
		F,
		"PlanterShrubL",
		2.22,
		0.54,
		0.44,
		0.62,
		0.48,
		0.46,
		rgb(78, 118, 56),
		"boxwood"
	)
	placeShrubOnFace(
		F,
		"PlanterShrubM",
		2.7,
		0.54,
		0.44,
		0.58,
		0.44,
		0.44,
		rgb(186, 86, 118),
		"azalea"
	)
	placeShrubOnFace(
		F,
		"PlanterShrubR",
		3.16,
		0.54,
		0.44,
		0.56,
		0.42,
		0.44,
		rgb(84, 122, 60),
		"fern"
	)
	for _, pu in { 4.15, 4.65 } do
		pottedPlant(
			F,
			pu,
			0.14,
			0.52,
			0.32,
			0.28,
			rgb(156, 152, 146),
			rgb(82, 118, 58),
			"pot_plant"
		)
	end
	-- 클래식 이발소 회전등(적·백·청 줄무늬 + 크롬 상하 캡)
	local bPole = Dress.box(
		F,
		"BarberPoleCore",
		5.02,
		2.15,
		0.32,
		0.58,
		0.18,
		0.18,
		{ color = WHITE, material = METAL }
	)
	bPole.Shape = Enum.PartType.Cylinder
	bPole.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for k, col in { rgb(206, 42, 46), rgb(38, 92, 178), rgb(206, 42, 46) } do
		local band = Dress.box(
			F,
			"BarberStripe",
			5.02,
			1.96 + (k - 1) * 0.18,
			0.32,
			0.08,
			0.19,
			0.19,
			{ color = col }
		)
		band.Shape = Enum.PartType.Cylinder
		band.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	for _, dy in { -0.32, 0.32 } do
		Dress.box(
			F,
			"BarberCap",
			5.02,
			2.15 + dy,
			0.26,
			0.22,
			0.08,
			0.24,
			{ color = PIPE_SILVER, material = METAL }
		)
	end

	cctvCam(F, 1.92, 2.86, 0.18)
	cctvPlaque(F, 2.02, 1.88, 0.21)
	addrPlate(F, 3.52, 1.96, 0.21, "98-14")
	Dress.parapet(b, TOP, 0.44, brick, coping)
	rooftopGear(F, TOP, b.D, brick, { skipStair = true, tankU = -2.4 })
	-- R(idx=2) 은 98-12 와 0.45m 초근접이므로 flushIndex=2!
	dressSideAndRear({ L, R }, { 1.95 }, WHITE, GLASS_BLUE, TOP, { flushIndex = 2 })
end

-- ============================================================================
-- 5) 강남1길 98-16 달항아리 · Logos 영어연구소: 변색 베이지 벽돌 3층 +
--    1층 원목 파사드·X격자 대형 데크·페스툰 조명 파고라·피크닉 테이블 2조·소나무 +
--    2층 Logos 영어연구소 + 우측 후퇴 2·3층 쌍 자주색 리브 어닝
-- 근거: skADvkxtzTbKG5zMXvQkjQ:353, gejxTprBCAAg5J91_MtEQw:353 (crops2 TL & s1 Row 3 Right)
-- ============================================================================
Gangnam1West["강남1길 98-16"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local door = b.doorU or 3.2
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local brickBeige: Dress.Look = { color = rgb(178, 154, 130), family = "brick_beige" }
	local brickLintel: Dress.Look = { color = rgb(116, 94, 76), family = "brick_beige" }
	local timber: Dress.Look = { color = rgb(62, 42, 32), family = "wood_slat" }
	local deckWood: Dress.Look = { color = rgb(88, 60, 44), family = "wood_slat" }
	local awningBurg = rgb(142, 44, 58)
	local stepU = 1.9

	-- 본체(좌측 돌출 + 우측 1.3m 후퇴 매스, 평지붕 파라펫 + 뒤편 낮은 경사 지붕) + 1층 짙은 원목 외벽
	Dress.mass(F, "UpperMain", -h, stepU, 3.4, TOP, 0, b.D, brickBeige)
	Dress.mass(F, "UpperRecessed", stepU, h, 3.4, TOP, 1.3, b.D, brickBeige)
	Dress.wall(F, "Wood1F", -h, h, 0, 3.4, 0.16, timber, {
		{ u0 = -4.9, u1 = 1.3, v0 = 0.25, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "BrickSide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, brickBeige)
	end
	-- 벽돌 수평 줄눈 & 창 상인방 띠(용접 1파트)
	weldedRibs(
		F,
		"BeigeBrickCourses",
		-h + 0.1,
		stepU - 0.1,
		3.9,
		TOP - 0.4,
		1.15,
		nil,
		0.012,
		brickLintel,
		0.02,
		0.016
	)
	Dress.box(F, "BrickLintel2F", -1.8, 6.55, 0.03, 5.1, 0.16, 0.08, brickLintel)
	Dress.box(F, "BrickLintel3F", -1.8, 9.75, 0.03, 5.1, 0.16, 0.08, brickLintel)

	-- 1층 원목 쇼윈도 + 개방 문 트림 + 2층 처마 목재 가로 난간·페스툰 전구
	glazing(F, -4.9, 1.3, 0.25, 2.55, 4, rgb(46, 32, 24), GLASS_DARK, true, 0.1)
	shopDoorTrim(F, door, 0.02, 2.48, rgb(46, 32, 24), { openTag = true })
	Dress.box(F, "TimberBeam", 0, 2.95, 0.24, b.W + 0.12, 0.28, 0.36, timber)
	weldedRail(F, "DeckUpperBalustrade", -1.8, 3.1, 0.24, 7.2, 0.72, 22, timber, false, false)

	-- 전면 원목 데크(2.8m, ShopApron -7.90 과 0겹침) + 시그니처 X격자 데크 난간 + 서까래 파고라 + 조명
	Dress.box(F, "FrontDeck", 0, 0.07, 1.42, b.W - 0.2, 0.14, 2.8, deckWood, true)
	weldedLattice(F, "DeckFenceLattice", -2.35, 0.14, 2.72, 6.3, 0.84, 7, timber, true)
	for _, pu in { -1.25, 1.25 } do
		Dress.box(F, "PergolaPost", pu, 1.34, 2.62, 0.14, 2.46, 0.14, timber, true)
	end
	Dress.box(F, "PergolaFrontBeam", 0, 2.52, 2.62, 2.85, 0.14, 0.14, timber)
	local pergolaRafters: { BasePart } = {}
	for i = 0, 5 do
		table.insert(
			pergolaRafters,
			Dress.box(F, "PergolaRafter", -1.25 + i * 0.5, 2.58, 1.85, 0.07, 0.1, 1.75, timber)
		)
	end
	local pergolaRaftersU = Dress.weld(pergolaRafters, "PergolaRafters", timber)
	pergolaRaftersU.CanCollide = false
	pergolaRaftersU.Parent = F.parent
	for _, bu in { -0.9, -0.3, 0.3, 0.9 } do
		Dress.box(
			F,
			"FestoonBulb",
			bu,
			2.42,
			2.56,
			0.08,
			0.08,
			0.08,
			{ color = WARM_GLOW, material = NEON }
		)
	end
	-- 원목 피크닉 테이블 2조(좌측 데크 + 우측 소나무 아래, door=3.2 통로 완전 회피!)
	for _, tu in { -2.85, 0.15 } do
		Dress.box(F, "PicnicTable", tu, 0.76, 1.55, 1.35, 0.08, 0.68, deckWood, true)
		for _, lu in { tu - 0.5, tu + 0.5 } do
			Dress.box(F, "PicnicLeg", lu, 0.43, 1.55, 0.08, 0.58, 0.58, deckWood, true)
		end
		for _, sw in { 1.06, 2.04 } do
			Dress.box(F, "PicnicBench", tu, 0.42, sw, 1.35, 0.07, 0.28, deckWood, true)
			for _, lu in { tu - 0.5, tu + 0.5 } do
				Dress.box(F, "PicnicBenchLeg", lu, 0.26, sw, 0.07, 0.24, 0.22, deckWood, true)
			end
		end
	end
	-- 우측 마당 소나무 + 데크 화분(MeshTemplates.placeShrub)
	local pinePos = (F.cf * CFrame.new(V(4.65, 0.15, 1.75) * SPM)).Position / SPM
	MeshTemplates.place(
		"Tree_Pine",
		b.folder,
		{
			positionM = pinePos,
			targetHeightM = 6.2,
			yawRad = 1.2,
			role = "LandmarkTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)
	pottedPlant(F, 1.75, 0.14, 2.35, 0.34, 0.32, rgb(146, 86, 62), rgb(78, 118, 56), "pot_plant")
	placeShrubOnFace(
		F,
		"DeckShrubL",
		-4.75,
		0.15,
		2.15,
		0.95,
		0.78,
		0.8,
		rgb(74, 112, 54),
		"boxwood"
	)

	-- 간판: 1층 '달항아리'(가로+우측 세로) + 2층 'Logos 영어연구소'(전화번호 제외)
	fitSignCanvas(
		Dress.sign(F, 2.85, 2.96, 0.44, 1.8, 0.48, rgb(52, 36, 28), {
			{ text = "달항아리", color = WHITE, sy = 0.76, thick = 0.02 },
		}),
		108
	)
	fitSignCanvas(
		Dress.sign(F, 5.25, 1.55, 0.45, 0.48, 1.55, rgb(52, 36, 28), {
			{ text = "달\n항\n아\n리", color = WHITE, sy = 0.84, thick = 0.02 },
		}),
		148
	)
	windowRich(F, -1.8, 5.55, 4.9, 1.85, { frame = rgb(54, 48, 44), glass = GLASS_TEAL, cols = 3 })
	fitSignCanvas(
		Dress.sign(F, -1.8, 5.82, 0.15, 4.45, 0.88, WHITE, {
			{
				text = '<font color="#B82458">Logos</font>  영어연구소',
				color = INK,
				sy = 0.62,
				thick = 0.025,
			},
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, -1.8, 5.08, 0.15, 4.45, 0.52, rgb(198, 44, 96), {
			{ text = "초등 · 중등 · 고등 · 내신/수능", color = WHITE, sy = 0.62 },
		}, { lit = false }),
		96
	)
	windowRich(F, -1.8, 8.75, 4.9, 1.85, {
		frame = rgb(54, 48, 44),
		glass = GLASS_TEAL,
		cols = 3,
		blind = rgb(146, 138, 118),
	})

	-- 우측 후퇴 2·3층 창 + 쌍 자주색 리브 어닝(crops2 TL 실측: 2층·3층 모두 어닝!) + 2층 테라스 난간
	local FRec: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -1.3 * SPM),
		width = F.width,
		parent = F.parent,
	}
	windowRich(
		FRec,
		3.6,
		5.15,
		2.2,
		1.45,
		{ frame = rgb(54, 48, 44), glass = GLASS_TEAL, cols = 2 }
	)
	ribbedAwning(FRec, 3.6, 6.22, 2.6, 0.72, 0.24, awningBurg, 3)
	weldedRail(F, "TerraceGuard2F", 3.6, 3.45, -0.15, 3.4, 0.92, 10, timber, false, false)
	windowRich(
		FRec,
		3.6,
		8.45,
		2.2,
		1.35,
		{ frame = rgb(54, 48, 44), glass = GLASS_TEAL, cols = 2 }
	)
	ribbedAwning(FRec, 3.6, 9.35, 2.6, 0.72, 0.24, awningBurg, 3)
	acUnit(FRec, 2.25, 4.3, 0.04, true, 0.7)

	cctvCam(F, 1.65, 2.86, 0.22)
	cctvPlaque(F, 4.95, 2.55, 0.22)
	addrPlate(F, 5.15, 2.02, 0.22, "98-16")
	Dress.parapet(b, TOP, 0.46, brickBeige, rgb(64, 52, 46))
	rooftopGear(F, TOP, b.D, brickBeige, { stairU = -2.4, tankU = 2.6 })
	dressSideAndRear({ L, R }, { 5.4, 8.6 }, rgb(54, 48, 44), GLASS_TEAL, TOP)
end

-- ============================================================================
-- 6) 강남1길 98-18 NOAH · 강은숙 피아노: 좌측 푸른 유리 계단실 커튼월 + 거친 돌 요철 테두리 +
--    베이지 granite_panel 3층(수동 줄눈 0건!) + 1층 NOAH 흰 돌출 박스 카페·입간판·테이블 + 2층 강은숙 피아노
-- 근거: M42_EaujaIY00QvUDmpemQ:353, taAruVMXFkuag4SLAYzZGw:352 (crops2 TR)
-- ============================================================================
Gangnam1West["강남1길 98-18"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 2.65 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 2.65
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(218, 214, 206), family = "granite_panel" }
	local roughStone: Dress.Look = { color = rgb(194, 190, 182), family = "slate_stone" }
	local whiteBox: Dress.Look = { color = rgb(242, 242, 240), family = "dryvit" }
	local bronze: Dress.Look = { color = rgb(88, 66, 54), material = METAL }
	local blueGlass: Dress.Look = { color = rgb(44, 86, 114), reflect = 0.28 }
	local woodDeck: Dress.Look = { color = rgb(86, 62, 48), family = "wood_slat" }
	local split = -2.2

	-- granite_panel 자체 600mm 줄눈 사용 → 수동 joints() 완전 제거!
	Dress.mass(F, "UpperStone", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "CafeBox1F", -h, h, 0, 3.6, 0.22, whiteBox, {
		{ u0 = -5.25, u1 = -2.65, v0 = 0.02, v1 = 2.45 },
		{ u0 = -1.75, u1 = door - 0.95, v0 = 0.05, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 5.35, v0 = 0.05, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 좌측 계단실 청색 유리 커튼월 + 브론즈 현관 캐노피 + 현관문 + 목재 데크·벤치
	local stMid = (-h + split) / 2
	Dress.box(F, "StairFrame", stMid, 7.1, 0.06, 3.1, 7.0, 0.1, { color = INK, material = METAL })
	Dress.box(F, "StairGlass", stMid, 7.1, 0.1, 2.95, 6.85, 0.04, blueGlass)
	local stairBarLook: Dress.Look = { color = INK, material = METAL }
	local stairBars: { BasePart } = {}
	for i = 1, 2 do
		table.insert(
			stairBars,
			Dress.box(
				F,
				"StairBarV",
				-h + 0.35 + 2.95 * i / 3,
				7.1,
				0.13,
				0.06,
				6.9,
				0.05,
				stairBarLook
			)
		)
	end
	for j = 0, 5 do
		table.insert(
			stairBars,
			Dress.box(F, "StairBarH", stMid, 4.1 + j * 1.15, 0.13, 2.95, 0.06, 0.05, stairBarLook)
		)
	end
	local stairBarsU = Dress.weld(stairBars, "StairBars", stairBarLook)
	stairBarsU.CanCollide = false
	stairBarsU.Parent = F.parent
	Dress.box(F, "StairCanopy", stMid, 3.15, 0.38, 3.35, 0.62, 0.7, bronze)
	closedDoorDetail(
		F,
		stMid + 0.55,
		0.06,
		0.05,
		1.15,
		2.38,
		INK,
		rgb(42, 46, 52),
		{ glass = true, keypad = true, mat = true }
	)
	Dress.box(
		F,
		"LobbyFrostedPanel",
		stMid - 0.65,
		1.32,
		0.06,
		1.05,
		1.95,
		0.04,
		{ color = rgb(212, 210, 206) }
	)
	Dress.box(F, "StairDeck", stMid, 0.08, 0.95, 3.4, 0.16, 1.85, woodDeck, true)
	Dress.box(F, "StairBench", -5.2, 0.44, 1.05, 0.44, 0.1, 1.65, woodDeck, true)
	for _, bz in { 0.42, 1.68 } do
		Dress.box(F, "StairBenchLeg", -5.2, 0.25, bz, 0.36, 0.3, 0.08, woodDeck, true)
	end

	-- 2~3층 본체 좌·우·상단 거친 돌 테두리 요철 장식(crops2 TR 시그니처, 1파트 용접)
	local roughQuoins: { BasePart } = {}
	for i = 0, 9 do
		local qv = 4.0 + i * 0.66
		local qw = if i % 2 == 0 then 0.56 else 0.42
		table.insert(
			roughQuoins,
			Dress.box(F, "RoughQuoinL", split + qw / 2, qv, 0.06, qw, 0.52, 0.12, roughStone)
		)
		table.insert(
			roughQuoins,
			Dress.box(F, "RoughQuoinR", h - qw / 2, qv, 0.06, qw, 0.52, 0.12, roughStone)
		)
	end
	for i = 0, 10 do
		table.insert(
			roughQuoins,
			Dress.box(
				F,
				"RoughTop",
				split + 0.5 + i * 0.72,
				TOP - 0.28,
				0.06,
				0.56,
				0.42,
				0.12,
				roughStone
			)
		)
	end
	local roughQuoinsU = Dress.weld(roughQuoins, "RoughQuoins", roughStone)
	roughQuoinsU.CanCollide = false
	roughQuoinsU.Parent = F.parent

	-- 1층 NOAH 돌출 흰 파사드 박스 + 실측 텍스트('NOAH', 'Open 09:00 CLOSE 22:00', "Spring is here, it's coffee o'clock !", 'MUSIC HOUSE')
	Dress.box(F, "NoahFasciaBox", 1.78, 3.16, 0.32, 7.82, 0.96, 0.48, whiteBox)
	Dress.box(F, "NoahSideWingR", 5.56, 1.4, 0.32, 0.26, 2.75, 0.48, whiteBox)
	Dress.box(
		F,
		"NoahDarkStrip",
		1.78,
		2.64,
		0.54,
		7.72,
		0.22,
		0.08,
		{ color = rgb(44, 48, 54), material = METAL }
	)
	fitSignCanvas(
		Dress.sign(F, 1.85, 2.94, 0.58, 2.25, 0.52, nil, {
			{ text = "NOAH", color = rgb(54, 58, 64), sy = 0.84, thick = 0.03 },
		}, { lit = true }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, -0.35, 2.64, 0.6, 2.85, 0.18, nil, {
			{ text = "Open 09:00   CLOSE 22:00", color = WHITE, sy = 0.72 },
		}, { lit = false }),
		96
	)
	fitSignCanvas(
		Dress.sign(F, 3.35, 2.64, 0.6, 3.5, 0.18, nil, {
			{ text = "Spring is here, it's coffee o'clock !", color = WHITE, sy = 0.7 },
		}, { lit = false }),
		96
	)
	fitSignCanvas(
		Dress.sign(F, -0.45, 2.38, 0.25, 1.85, 0.2, nil, {
			{ text = "MUSIC HOUSE", color = rgb(62, 64, 68), sy = 0.72 },
		}, { lit = false }),
		92
	)
	-- 1층 투명 쇼윈도 + 개방 문 트림 + 실측 카페 야외 가구(ShopApron Y=0.14 위, door=2.65 ±1.25m 회피!)
	glazing(F, -1.75, door - 0.95, 0.05, 2.48, 3, INK, GLASS_DARK, false, 0.06)
	shopDoorTrim(F, door, 0.02, 2.48, INK, { openTag = false })
	glazing(F, door + 0.95, 5.35, 0.05, 2.48, 2, INK, GLASS_DARK, false, 0.06)
	-- 좌측 세로 그래픽 메뉴 배너 스탠드(미판독 본문 → 깔끔한 그래픽 카드)
	Dress.box(
		F,
		"LeftStandBanner",
		-0.68,
		0.76,
		0.58,
		0.48,
		1.24,
		0.06,
		{ color = rgb(236, 232, 224) }
	)
	Dress.box(F, "LeftStandBand", -0.68, 1.12, 0.62, 0.44, 0.24, 0.02, { color = rgb(206, 98, 72) })
	-- 우측 야외 카페 의자 + 칠판 A자 입간판 + 우측 끝 목재 벤치·화분(crops2 TR 실측!)
	Dress.box(
		F,
		"CafeChairSeat",
		4.12,
		0.58,
		0.68,
		0.42,
		0.05,
		0.42,
		{ color = rgb(224, 206, 134) }
	)
	Dress.box(
		F,
		"CafeChairLeg",
		4.12,
		0.36,
		0.68,
		0.36,
		0.42,
		0.36,
		{ color = INK, material = METAL }
	)
	Dress.box(
		F,
		"EaselBoard",
		4.55,
		0.6,
		1.38,
		0.54,
		0.92,
		0.08,
		{ color = rgb(40, 42, 46), material = METAL },
		true
	)
	fitSignCanvas(
		Dress.sign(F, 4.55, 0.66, 1.43, 0.46, 0.72, nil, {
			{ text = "OPEN", color = WHITE, sy = 0.42, thick = 0.02 },
		}, { lit = false }),
		96
	)
	Dress.box(F, "RightSideBench", 5.25, 0.46, 1.05, 0.46, 0.08, 1.35, woodDeck, true)
	for _, bz in { 0.55, 1.55 } do
		Dress.box(F, "RightSideBenchLeg", 5.25, 0.28, bz, 0.38, 0.28, 0.08, woodDeck, true)
	end
	pottedPlant(F, 5.35, 0.14, 1.88, 0.34, 0.32, rgb(74, 72, 68), rgb(78, 118, 56), "pot_plant")
	pottedPlant(F, -2.05, 0.14, 0.72, 0.32, 0.3, rgb(156, 84, 58), rgb(84, 122, 60), "boxwood")

	-- 2·3층 창문(창대+얼룩) + '강은숙 피아노' 창문 시트(전화번호 제외)
	windowRich(F, 0.3, 5.25, 3.05, 1.48, { frame = INK, glass = GLASS_DARK, cols = 3 })
	fitSignCanvas(
		Dress.sign(F, 0.3, 5.32, 0.15, 2.85, 0.58, nil, {
			{ text = "강 은 숙", color = WHITE, x = 0.38, sx = 0.62, sy = 0.84, thick = 0.025 },
			{ text = "피아노", color = WHITE, x = 0.82, sx = 0.32, sy = 0.54 },
		}, { lit = false }),
		112
	)
	windowRich(F, 3.85, 5.25, 2.15, 1.48, { frame = INK, glass = GLASS_DARK, cols = 2 })
	fitSignCanvas(
		Dress.sign(F, 3.85, 5.3, 0.15, 1.95, 1.18, nil, {
			{
				text = "유·초등부 · 중·고등부\n성인반 · 입시반\n교육상담",
				color = WHITE,
				sy = 0.56,
			},
		}, { lit = false }),
		124
	)
	windowRich(F, 0.3, 8.45, 3.05, 1.48, { frame = INK, glass = GLASS_TEAL, cols = 3 })
	windowRich(F, 3.85, 8.45, 2.15, 1.48, { frame = INK, glass = GLASS_TEAL, cols = 2 })

	cctvCam(F, 5.45, 2.86, 0.35)
	cctvPlaque(F, -2.0, 1.92, 0.24)
	addrPlate(F, 5.56, 2.02, 0.59, "98-18")
	Dress.mass(F, "RoofCap", -h - 0.1, h + 0.1, TOP, TOP + 0.32, -0.35, b.D + 0.1, {
		color = rgb(62, 52, 46),
		material = METAL,
	})
	rooftopGear(F, TOP + 0.32, b.D, stone, { stairU = -3.8, tankU = 2.6 })
	dressSideAndRear({ L, R }, { 5.25, 8.45 }, INK, GLASS_TEAL, TOP)
end

-- ============================================================================
-- 7) 강남1길 98-22 noljak · 피부관리실 Lee's Beauty Care · 권현정 피아노:
--    밝은 회백색 granite_panel 3층(수동 줄눈 0건!) + 4면 돌출 흰 프레임 띠창 +
--    2층 권현정 피아노(그랜드피아노 실루엣·이태리유학 문구) + 1층 쉬폰 커튼·컬러 noljak·빨간 우측 피아노 간판
-- 근거: taAruVMXFkuag4SLAYzZGw:352, ZVxqtR9LvzxU5f5WfEnUoA:352 (crops2 ML)
-- ============================================================================
Gangnam1West["강남1길 98-22"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -1.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -1.6
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(214, 212, 208), family = "granite_panel" }
	local frameW: Dress.Look = { color = rgb(236, 236, 234), family = "painted_concrete" }
	local crimson = rgb(198, 44, 48)

	-- granite_panel 자체 600mm 줄눈 사용 → 수동 joints() 완전 제거!
	Dress.mass(F, "UpperStone", -h, h, 3.4, TOP, 0, b.D, stone)
	if b.D > 12.05 then
		Dress.mass(F, "FillerB", -h, h, 0, 3.4, 12.0, b.D, stone)
	end
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -5.3, u1 = door - 0.95, v0 = 0.06, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = 0.15, u1 = 4.65, v0 = 0.06, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 좌측 noljak 미술교습소 + 개방 문 트림 + 내부 컬러 가랜드 포인트
	glazing(F, -5.3, door - 0.95, 0.06, 2.55, 2, rgb(172, 176, 182), GLASS_TEAL, false, 0.06)
	shopDoorTrim(F, door, 0.02, 2.55, rgb(172, 176, 182), { openTag = true })
	for k, col in { rgb(228, 86, 82), rgb(242, 188, 56), rgb(78, 176, 102), rgb(64, 146, 212) } do
		Dress.box(
			F,
			"ArtBunting",
			-4.85 + (k - 1) * 0.62,
			2.15,
			-0.08,
			0.24,
			0.22,
			0.03,
			{ color = col }
		)
	end
	fitSignCanvas(
		signBox(F, -2.95, 3.28, 0.12, 4.9, 0.92, 0.16, rgb(206, 208, 212), WHITE, {
			{
				text = '<font color="#E04848">n</font><font color="#F0A830">o</font><font color="#48A858">l</font><font color="#3888D0">j</font><font color="#E04848">a</font><font color="#8858B8">k</font>',
				color = INK,
				y = 0.44,
				sy = 0.56,
				thick = 0.025,
			},
			{ text = "놀작마이아트", color = rgb(88, 90, 94), y = 0.84, sy = 0.2 },
		}, { lit = true }),
		112
	)

	-- 1층 우측 피부관리실 Lee's Beauty Care + 좌·우 갈라진 크림 쉬폰 커튼(crops2 ML 실측!) + 화분
	glazing(F, 0.15, 4.65, 0.06, 2.55, 3, rgb(172, 176, 182), rgb(72, 82, 86), true, 0.08)
	Dress.box(F, "SheerCurtainL", 2.22, 1.38, 0.105, 1.22, 2.28, 0.02, {
		color = rgb(232, 228, 220),
		material = Enum.Material.Fabric,
	})
	Dress.box(F, "SheerCurtainR", 3.85, 1.38, 0.105, 1.22, 2.28, 0.02, {
		color = rgb(232, 228, 220),
		material = Enum.Material.Fabric,
	})
	Dress.box(
		F,
		"BeautyDoorHandle",
		1.38,
		1.12,
		0.14,
		0.04,
		0.48,
		0.05,
		{ color = PIPE_SILVER, material = METAL }
	)
	fitSignCanvas(
		signBox(F, 2.4, 3.28, 0.12, 4.65, 0.92, 0.16, rgb(206, 208, 212), WHITE, {
			{
				text = "피부관리실",
				color = rgb(62, 64, 68),
				x = 0.2,
				sx = 0.3,
				y = 0.72,
				sy = 0.24,
			},
			{
				text = "Lee's Beauty Care",
				color = rgb(88, 92, 96),
				x = 0.64,
				sx = 0.58,
				y = 0.56,
				sy = 0.34,
			},
		}, { lit = true }),
		112
	)
	pottedPlant(F, 1.55, 0.14, 0.36, 0.32, 0.3, rgb(156, 86, 60), rgb(78, 118, 56), "pot_plant")
	-- 우측 끝 돌출 크림슨 '권현정 피아노' 간판(crops2 ML 우측 끝 실측!) + 2층 출입구
	fitSignCanvas(
		signBox(F, 5.2, 3.28, 0.16, 1.28, 0.98, 0.18, rgb(162, 32, 36), crimson, {
			{ text = "권현정\n피아노", color = WHITE, y = 0.44, sy = 0.66, thick = 0.02 },
			{ text = "|||||||||", color = WHITE, y = 0.88, sy = 0.14 },
		}, { lit = true }),
		116
	)

	-- 2~3층 4면 돌출 흰 테두리 프레임(하단 FrameBot 포함!) + 6칸 띠창 + '권현정 피아노' 2층 대형 배너(전화번호 제외)
	Dress.box(F, "FrameTop", -0.35, 10.15, 0.14, 10.7, 0.32, 0.32, frameW)
	Dress.box(F, "FrameMid", -0.35, 7.05, 0.14, 10.7, 0.28, 0.32, frameW)
	Dress.box(F, "FrameBot", -0.35, 4.22, 0.14, 10.7, 0.24, 0.32, frameW)
	Dress.box(F, "FrameLeft", -5.58, 7.18, 0.14, 0.26, 6.24, 0.32, frameW)
	Dress.box(F, "FrameRight", 4.88, 7.18, 0.14, 0.26, 6.24, 0.32, frameW)
	windowRich(
		F,
		-0.35,
		5.55,
		10.1,
		1.65,
		{ frame = INK, glass = GLASS_TEAL, cols = 6, stain = false }
	)
	fitSignCanvas(
		Dress.sign(F, -0.35, 5.64, 0.16, 9.8, 1.28, WHITE, {
			{
				text = "권현정 피아노",
				color = rgb(222, 62, 50),
				x = 0.44,
				sx = 0.48,
				sy = 0.62,
				thick = 0.03,
			},
			{
				text = "· 유치부·초등부·중고등부 입시\n· 원장직강\n(피아노전공·이태리유학)",
				color = rgb(58, 60, 66),
				x = 0.84,
				sx = 0.3,
				sy = 0.62,
			},
		}, { lit = false }),
		132
	)
	-- 좌측 그랜드 피아노 기하 실루엣 엠블럼(이모지 대체!) + 하단 빨간 띠
	Dress.box(F, "PianoEmblemBase", -4.45, 5.66, 0.225, 0.86, 0.64, 0.03, { color = INK })
	Dress.box(
		F,
		"PianoEmblemAccent",
		-4.45,
		5.88,
		0.242,
		0.72,
		0.14,
		0.02,
		{ color = rgb(222, 62, 50) }
	)
	Dress.box(F, "PianoEmblemKeys", -4.45, 5.52, 0.242, 0.72, 0.12, 0.02, { color = WHITE })
	Dress.box(F, "PianoRedBar", -0.35, 4.9, 0.17, 9.8, 0.14, 0.08, { color = rgb(222, 62, 50) })
	windowRich(F, -0.35, 8.65, 10.1, 1.65, {
		frame = INK,
		glass = GLASS_TEAL,
		cols = 6,
		blind = rgb(198, 202, 204),
		stain = false,
	})

	cctvCam(F, 4.82, 2.75, 0.16)
	cctvPlaque(F, -0.15, 1.85, 0.19)
	addrPlate(F, 5.25, 2.02, 0.19, "98-22")
	Dress.parapet(b, TOP, 0.5, stone, rgb(92, 96, 100))
	rooftopGear(F, TOP, b.D, stone, { stairU = 3.2, tankU = -2.4 })
	dressSideAndRear({ L, R }, { 5.5, 8.65 }, INK, GLASS_TEAL, TOP)
end

-- ============================================================================
-- 8) 강남1길 98-24 강남점빵 · 마노 · 차수학 · 스마트 해법영어:
--    코너 베이지 granite_panel 3층(수동 줄눈 0건!) + 남서 푸른 유리 커튼월 +
--    R(남측): 강남점빵(분홍 리브 어닝·코너 흑색 세로 기둥 간판·3분할 노란 초등/중등/고등 차수학) +
--             마노(다크우드 사이딩·자주색 리브 어닝·입체 분홍 글자·데크·2층 수학만점 프로젝트·3층 쌍세로창) +
--    F(서측): 남반부 강남점빵·차수학·스마트 해법영어 + 북반부 차수학 입구/간판·대형 실외기·흰 창·2층 수학만점 배너!
-- 주의: VWorld rot=-83.3° + BuildingPlacement 없음 → F=서측(SchoolWest 코너), R=남측(SouthLane 본선)!
-- 근거: 4vEJuplKRc9DwUOWsk2-jg:351, y9xG-LYXEZ9KFLBxggtmQA:352, ZVxqtR9LvzxU5f5WfEnUoA:352,
--       OlskaKQW18_pYBz9Bw9veg:87, _c554hqX4FB3JsGsTDo_zw:84 (crops2 MR/BL/BR & s2 Row 3)
-- ============================================================================
Gangnam1West["강남1길 98-24"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d, TOP = b.W / 2, b.D / 2, 10.6
	local door = b.doorU or 3.6 -- F(서측면) 남서 코너 강남점빵 통유리 출입구
	stripShellFront(model, F, b.W, door)
	clearDoorAisle(model, F, door)

	local stone: Dress.Look = { color = rgb(206, 198, 188), family = "granite_panel" }
	local blueGlass: Dress.Look = { color = rgb(38, 102, 162), reflect = 0.3 }
	local pinkFrame: Dress.Look = { color = rgb(236, 198, 212), family = "painted_concrete" }
	local woodMano: Dress.Look = { color = rgb(72, 46, 34), family = "wood_slat" }
	local yellowSign = rgb(238, 218, 92)

	-- granite_panel 자체 600mm 줄눈 사용 → 수동 joints() 완전 제거!
	local roomEnd = math.min(h - 0.35, -h + 12.0)
	Dress.mass(F, "UpperStone", -h, h, 3.4, TOP, 0, b.D, stone)
	if b.W > 12.05 then
		Dress.mass(F, "FillerE", -h + 12.0, h, 0, 3.4, 0, b.D, stone)
	end
	-- F(서측면): 남서 코너 강남점빵 출입구(u = door ± 0.95 개방) + 북반부 차수학 입구/창
	Dress.wall(F, "StoneWest1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = roomEnd, v0 = 0.1, v1 = 2.48 },
	})
	-- R(남측면, SouthLane 정면): 서쪽 강남점빵 + 동쪽 마노
	Dress.wall(R, "StoneSouth1F", -d, d, 0, 3.4, 0.16, stone, {
		{ u0 = -5.25, u1 = -0.35, v0 = 0.05, v1 = 2.55 },
		{ u0 = 0.15, u1 = 5.15, v0 = 0.05, v1 = 2.55 },
	})
	for _, f in { L, B } do
		Dress.wall(f, "StoneSide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 남서 모서리 2~3층 푸른 유리 커튼월(R 서반부 + F 남반부, 멀리언 면당 1파트 용접)
	local function curtainWall(f: Dress.Face, u0: number, u1: number, cols: number)
		local mid, w = (u0 + u1) / 2, u1 - u0
		Dress.box(f, "CornerGlass", mid, 6.95, 0.08, w, 5.7, 0.05, blueGlass)
		local barLook: Dress.Look = { color = rgb(34, 44, 56), material = METAL }
		local bars: { BasePart } = {}
		for i = 0, cols do
			table.insert(
				bars,
				Dress.box(f, "CornerBarV", u0 + w * i / cols, 6.95, 0.12, 0.06, 5.75, 0.06, barLook)
			)
		end
		for j = 0, 4 do
			table.insert(
				bars,
				Dress.box(f, "CornerBarH", mid, 4.1 + j * 1.42, 0.12, w, 0.06, 0.06, barLook)
			)
		end
		local barsU = Dress.weld(bars, "CornerBars", barLook)
		barsU.CanCollide = false
		barsU.Parent = f.parent
	end
	curtainWall(R, -d, -0.25, 4)
	curtainWall(F, 2.35, h, 3)

	-- R(남측면) 서반부: 강남점빵 분홍 파사드·코너 흑색 세로 기둥 간판·분홍 리브 어닝 + 2층 3분할 노란 초·중·고 배너
	Dress.box(R, "PinkWall", -2.8, 1.35, 0.14, 5.0, 2.6, 0.08, pinkFrame)
	closedDoorDetail(
		R,
		-3.95,
		0.08,
		0.18,
		1.45,
		2.36,
		WHITE,
		rgb(40, 46, 52),
		{ glass = true, mat = true }
	)
	fitSignCanvas(
		Dress.sign(R, -3.95, 2.54, 0.24, 1.35, 0.22, INK, {
			{ text = "강남점빵", color = WHITE, sy = 0.78 },
		}, { lit = false }),
		92
	)
	-- 코너 흑색 세로 기둥 간판 '강남점빵'(crops2 MR 실측!)
	fitSignCanvas(
		Dress.sign(R, -5.06, 1.28, 0.24, 0.42, 1.25, INK, {
			{ text = "강\n남\n점\n빵", color = WHITE, sy = 0.86, thick = 0.02 },
		}, { lit = false }),
		144
	)
	windowRich(
		R,
		-1.65,
		1.55,
		2.05,
		1.45,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = 0.14, stain = false }
	)
	fitSignCanvas(
		Dress.sign(R, -1.65, 1.38, 0.22, 0.46, 0.34, INK, {
			{ text = "강남점빵", color = WHITE, sy = 0.56 },
		}, { lit = false }),
		92
	)
	ribbedAwning(R, -2.8, 2.98, 5.15, 0.95, 0.34, rgb(210, 72, 132), 5)
	fitSignCanvas(
		Dress.sign(R, -4.1, 2.48, 0.98, 1.3, 0.24, nil, {
			{ text = "강남점빵", color = WHITE, sy = 0.84, thick = 0.02 },
		}, { lit = false }),
		92
	)
	-- 2층 3분할 노란 차수학 초·중·고 커리큘럼 배너(crops2 MR 실측!)
	local panelsR = {
		{ -4.5, "초등", "3학년부터 심화\n사고력수학" },
		{ -2.8, "중등", "개념별 맞춤학습\n맞춤과제·기초" },
		{ -1.1, "고등", "수능 1등급 비결\n전 과정 완성!" },
	}
	for _, pr in panelsR do
		fitSignCanvas(
			Dress.sign(R, pr[1] :: number, 4.72, 0.18, 1.62, 1.18, yellowSign, {
				{
					text = pr[2] :: string,
					color = INK,
					x = 0.18,
					sx = 0.3,
					sy = 0.42,
					thick = 0.025,
				},
				{ text = pr[3] :: string, color = INK, x = 0.66, sx = 0.64, sy = 0.56 },
			}, { lit = false }),
			124
		)
	end

	-- R(남측면) 동반부: 마노 다크우드 사이딩·자주색 리브 어닝·입체 분홍 글자·데크·화분 + 2층 차수학 + 3층 쌍세로창
	Dress.box(R, "ManoWood", 2.65, 1.75, 0.18, 5.3, 3.45, 0.14, woodMano)
	weldedRibs(
		R,
		"ManoWoodPlanks",
		0.1,
		5.2,
		0.25,
		3.35,
		0.24,
		nil,
		0.255,
		{ color = rgb(44, 28, 20), material = METAL },
		0.014,
		0.012
	)
	glazing(R, 0.45, 4.85, 0.12, 2.38, 3, INK, GLASS_DARK, true, 0.265)
	ribbedAwning(R, 2.65, 2.74, 5.2, 0.95, 0.34, rgb(162, 50, 72), 5)
	fitSignCanvas(
		Dress.sign(R, 2.65, 2.26, 0.98, 2.6, 0.22, nil, {
			{ text = "마노 (여성의류)", color = rgb(246, 224, 226), sy = 0.72 },
		}, { lit = false }),
		92
	)
	fitSignCanvas(
		Dress.sign(R, 2.65, 3.24, 0.3, 2.4, 0.58, nil, {
			{ text = "마  노", color = rgb(232, 92, 108), sy = 0.84, thick = 0.03 },
		}, { lit = true }),
		112
	)
	-- 마노 앞 낮은 목재 데크·벤치 + 실사 화분(ShopApron Y=0.14 위)
	Dress.box(R, "ManoDeck", 2.65, 0.2, 0.56, 4.85, 0.12, 0.65, woodMano, true)
	pottedPlant(R, 3.85, 0.26, 0.62, 0.3, 0.28, rgb(146, 86, 60), rgb(78, 118, 56), "pot_plant")
	pottedPlant(R, 4.45, 0.26, 0.62, 0.28, 0.26, rgb(66, 68, 72), rgb(88, 126, 62), "fern")
	-- 2층 차수학 노란·흑색 프레임 간판(crops2 BR 실측, 전화번호 제외)
	fitSignCanvas(
		Dress.sign(R, 2.65, 5.42, 0.18, 2.6, 1.34, yellowSign, {
			{
				text = "초·중·고 수학",
				color = WHITE,
				y = 0.14,
				sy = 0.18,
				stroke = INK,
				thick = 0.02,
			},
			{
				text = "꿈을 향한\n수학만점 프로젝트",
				color = INK,
				y = 0.52,
				sy = 0.44,
				thick = 0.025,
			},
			{ text = "정하 캠퍼스", color = rgb(52, 46, 38), y = 0.86, sy = 0.18 },
		}, { lit = false }),
		128
	)
	for _, su in { 1.75, 3.55 } do
		windowRich(R, su, 8.6, 0.56, 2.8, { frame = INK, glass = GLASS_TEAL, cols = 1, rows = 4 })
	end

	-- F(서측면) 남반부: 강남점빵 통유리·개방 문 트림 + 차수학 + 스마트 해법영어(crops2 BL 실측!)
	shopDoorTrim(F, door, 0.02, 2.48, INK, { openTag = false })
	glazing(F, door + 0.95, roomEnd, 0.1, 2.48, 2, INK, GLASS_DARK, false, 0.06)
	fitSignCanvas(
		signBox(F, 4.3, 3.08, 0.12, 2.25, 0.54, 0.14, rgb(186, 188, 192), rgb(236, 236, 234), {
			{ text = "강남점빵", color = INK, sy = 0.68, thick = 0.02 },
		}, { lit = true }),
		108
	)
	fitSignCanvas(
		Dress.sign(F, 4.3, 4.68, 0.18, 3.65, 1.15, yellowSign, {
			{ text = "CHA\nMATH", color = INK, x = 0.14, sx = 0.22, sy = 0.52, thick = 0.02 },
			{
				text = '"수학" 이제\n더욱 재미있게 공부하세요!',
				color = INK,
				x = 0.62,
				sx = 0.68,
				sy = 0.58,
				thick = 0.02,
			},
		}, { lit = false }),
		124
	)
	fitSignCanvas(
		Dress.sign(F, 3.55, 6.28, 0.18, 2.1, 1.35, WHITE, {
			{ text = "SMART HB English", color = rgb(36, 94, 174), y = 0.26, sy = 0.2 },
			{
				text = "스마트 해법영어",
				color = rgb(28, 78, 158),
				y = 0.64,
				sy = 0.44,
				thick = 0.025,
			},
		}, { lit = false }),
		124
	)
	fitSignCanvas(
		Dress.sign(F, 5.4, 6.28, 0.18, 1.55, 1.35, rgb(32, 94, 176), {
			{ text = "파닉스부터\n내신까지\n1:1 맞춤수업", color = WHITE, sy = 0.72 },
		}, { lit = false }),
		124
	)

	-- F(서측면) 북반부(OlskaKQW18:87 & crops2 BL 실측! StoneWest1F t=0.16 바깥 w>=0.16 배치!)
	-- 1층 북단 차수학 출입문 + '영어교습소' + '차수학 정하 캠퍼스' 노란 간판 + 대형 벽걸이 실외기 + 흰 창
	closedDoorDetail(
		F,
		-4.85,
		0.06,
		0.18,
		1.15,
		2.32,
		INK,
		rgb(42, 46, 52),
		{ glass = true, keypad = true, mat = true }
	)
	fitSignCanvas(
		Dress.sign(F, -4.85, 1.18, 0.24, 0.86, 1.12, yellowSign, {
			{
				text = "CHA MATH\n차수학\n정하 캠퍼스",
				color = INK,
				sy = 0.64,
				thick = 0.02,
			},
		}, { lit = false }),
		124
	)
	fitSignCanvas(
		Dress.sign(F, -5.68, 2.86, 0.2, 0.95, 0.72, rgb(224, 232, 240), {
			{ text = "영어교습소", color = rgb(32, 82, 158), sy = 0.56, thick = 0.02 },
		}, { lit = false }),
		104
	)
	fitSignCanvas(
		Dress.sign(F, -3.95, 2.86, 0.2, 2.35, 0.72, yellowSign, {
			{ text = "정하 캠퍼스", color = INK, y = 0.18, sy = 0.18 },
			{ text = "CHA  차수학", color = INK, y = 0.62, sy = 0.54, thick = 0.025 },
		}, { lit = true }),
		116
	)
	acUnit(F, -2.92, 1.98, 0.16, true, 0.95) -- OlskaKQW18:87 실측 대형 벽걸이 실외기!
	glazing(F, -2.25, 1.45, 0.28, 2.32, 2, INK, rgb(228, 228, 226), true, 0.18) -- 흰 시트 가림창(소형 안내문 미판독 → 빈 면)
	-- 2층 북반부 대형 노란 '꿈을 향한 수학만점 프로젝트' 배너 + 2·3층 세로창
	fitSignCanvas(
		Dress.sign(F, -0.75, 5.45, 0.16, 4.45, 1.32, yellowSign, {
			{
				text = "꿈을 향한\n수학만점 프로젝트",
				color = INK,
				sy = 0.66,
				thick = 0.025,
			},
		}, { lit = false }),
		128
	)
	for _, lv in { 5.35, 8.55 } do
		windowRich(F, -4.45, lv, 1.2, 1.45, { frame = INK, glass = GLASS_TEAL, cols = 2 })
	end
	windowRich(F, -0.75, 8.55, 2.8, 1.38, { frame = INK, glass = GLASS_TEAL, cols = 3 })

	cctvCam(F, 2.15, 2.88, 0.16)
	addrPlate(F, h - 0.36, 1.98, 0.19, "98-24")
	addrPlate(L, L.width * 0.42, 1.98, 0.15, "98-24") -- _c554hq:84 북서 코너 도로명판 실측(+u = 서측 F)!
	Dress.parapet(b, TOP, 0.5, stone, rgb(92, 96, 102))
	rooftopGear(F, TOP, b.D, stone, { stairU = -3.4, tankU = 2.4 })
	dressSideAndRear({ L }, { 5.35, 8.55 }, INK, GLASS_TEAL, TOP)
end

return Gangnam1West
