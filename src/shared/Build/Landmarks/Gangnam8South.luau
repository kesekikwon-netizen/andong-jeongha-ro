--!strict
-- 강남8길 남측 21동 (47-11·53·15·58·47-10·56·47-7·19·49·52·23·47-3·27·45·46·35·41·42-1·42·40·34, BACKLOG B7 Batch 3).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   서측 골목: qTEMGr6AfBthxlrl6J6fgA, Bck60F-UP9hDu0o1y0eegg, HkYW4UwYgAu5fh0jhqiENw,
--     jRsDIJN_h8uoE0v8J1y0Hw, LlP4jLFpQ5VMO6JOV8s8Fg, Y65sSN6dVdSZBZbdKk583g,
--     nlQxV7fxocyuhmmwLUlmHQ, X8g06MQTvyUzdi-YTOiOSA, dJSLWjerHDp9Ffb9bVktRA
--   중앙 골목: IxQW_hpKzRk6_EZBcvB1HQ, q5cYtKdI1Y5PRRhu3VkwGQ, 38phBezP26dEcx_8W1SVwg,
--     ODtdqMbfDv3eq3Bu8bJzaw, 4KQ2Y3qIuIE7O158-4ilBQ, Pcd8q-cBDmm4CnvRKJkiYw
--   동측 사선 골목: UN1Lq5SY05oTd3OCR4z1kw, kvTUhZClMpKvSicqzyeNmg, zPYdqJjF3b7VdvaGizCfUw,
--     l4CzrOF3bT95SkVLAuOyfA, 4YwYihiw_lMHP9frk0ckFA, MPBbGf6YTpwYkx08cK7khg,
--     vuyRwCpYLCZBYwm3SF0rqQ, ruASqVhXlK7WwFMs7HIHbA, COQRGu2Pe65iC0DSXRgtMw,
--     CT1byLlTG6vycirFs0F-Pg
--   남측 횡단 골목: 0jAzilTL2-y63Q3vRpU03Q, QlVpRzxDItIbWBtxdQTcdw, RabY3m1TqUW-49zo-EobmA.
-- 전화번호·인물 사진·차량번호·URL·제3자 로고는 옮기지 않는다(HANDOVER §3).

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local GLASS_BLUE = rgb(62, 108, 144)
local GLASS_DARK = rgb(44, 56, 66)
local GLASS_GREEN = rgb(58, 96, 86)

local DIR_E = V(1, 0, 0)
local DIR_W = V(-1, 0, 0)
local DIR_S = V(0, 0, 1)
local DIR_N = V(0, 0, -1)

local Gangnam8South: { [string]: (Model) -> () } = {}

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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 안쪽 3.8m)를 막는 실내 가구만 치운다.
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

-- 필로티·비상가(noSign)·비실내·실내 상가를 모두 지면 base=0 기준으로 안전하게 연다.
local function openModel(
	model: Model,
	opts: { doorAt: number?, everything: boolean?, facing: Vector3 }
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
			pilotiFacing = opts.facing,
		}),
			false
	end
	if not hasMark then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		tmp.Position = body.Position + opts.facing * 10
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

-- 1층 실내 유무 분기: ShopFloor가 있으면 통로 정리·동적 필러·좌우 충돌벽·측면 마감을 적용하고
-- 유효 실내 폭 [bu0, bu1]을 돌려준다.
local function finishGround(
	model: Model,
	b: Dress.Building,
	doorU: number,
	groundH: number,
	sideLook: Dress.Look,
	coreLook: Dress.Look
): (boolean, number, number)
	stripExtra(model)
	local shopFloor = model:FindFirstChild("ShopFloor")
	local h = b.W * 0.5
	if shopFloor and shopFloor:IsA("BasePart") then
		stripShellFront(model)
		clearDoorAisle(model, b.front, doorU)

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
			Dress.mass(b.front, "FillerL", -h, roomU0, 0, groundH, 0, b.D, coreLook)
		end
		if roomU1 < h - 0.06 then
			Dress.mass(b.front, "FillerE", roomU1, h, 0, groundH, 0, b.D, coreLook)
		end
		local bu0 = math.max(-h, roomU0)
		local bu1 = math.min(h, roomU1)
		if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
			Dress.mass(b.front, "FillerB", bu0, bu1, 0, groundH, roomD, b.D, coreLook)
		end

		local invLook: Dress.Look = { color = WHITE }
		for _, seg in { { bu0, doorU - 0.95 }, { doorU + 0.95, bu1 } } do
			if seg[2] - seg[1] > 0.08 then
				local col = Dress.box(
					b.front,
					"FrontCollider",
					(seg[1] + seg[2]) * 0.5,
					groundH * 0.5,
					-0.1,
					seg[2] - seg[1],
					groundH,
					0.2,
					invLook,
					true
				)
				col.Transparency = 1
				col.CastShadow = false
				col.CanQuery = false
			end
		end

		for _, sf in { b.left, b.right, b.back } do
			Dress.wall(
				sf,
				"GroundWrap",
				-sf.width * 0.5,
				sf.width * 0.5,
				0,
				groundH,
				0.08,
				sideLook
			)
		end
		return true, bu0, bu1
	end

	Dress.mass(b.front, "GroundCore", -h, h, 0, groundH, 0, b.D, coreLook)
	return false, -h, h
end

-- 커튼월·계단실·다칸 창문 멀리언 격자를 1파트로 합친다.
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
		addPiece(V(barT, height + barT, depth), V(px, 0, 0))
	end
	for j = 0, rows do
		local py = -height * 0.5 + height * j / rows
		addPiece(V(width + barT, barT, depth), V(0, py, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v, w, width, barT, depth, look)
	end
end

-- 실내 구간 [bu0, bu1] 내부로 안전하게 클램프한 쇼윈도 유리(유리 1 + 용접 프레임 1 = 2파트).
local function shopPane(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	hasInterior: boolean,
	bu0: number,
	bu1: number,
	tint: Color3,
	frameCol: Color3,
	wOff: number?
)
	local cu0 = if hasInterior then math.max(u0, bu0 + 0.08) else u0
	local cu1 = if hasInterior then math.min(u1, bu1 - 0.08) else u1
	if cu1 - cu0 < 0.25 then
		return
	end
	local mid, su = (cu0 + cu1) * 0.5, cu1 - cu0
	local cy, sv = (v0 + v1) * 0.5, v1 - v0
	local wz = wOff or 0.05
	if hasInterior then
		local pane = Dress.pane(f, mid, cy, su, sv, tint, 0.5)
		pane.CFrame = f.cf * CFrame.new(V(mid, cy, wz) * SPM)
	else
		Dress.box(f, "WindowGlass", mid, cy, wz, su, sv, 0.04, {
			color = tint,
			reflect = 0.2,
		}, true)
	end
	local cols = math.clamp(math.floor(su / 1.5), 1, 4)
	weldedGrid(
		f,
		"ShopMullions",
		mid,
		cy,
		wz + 0.04,
		su,
		sv,
		cols,
		1,
		0.06,
		{ color = frameCol, material = METAL }
	)
end

-- 경량 창문(1칸: 틀+유리=2파트, 다칸: 유리+용접격자=2파트, 선택 창대 +1). 유리 이름은 NightLights용 WindowGlass 유지.
local function leanWin(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	frameCol: Color3,
	glassCol: Color3,
	w: number?,
	cols: number?,
	sillCol: Color3?
)
	local wz = w or 0
	local fr: Dress.Look = { color = frameCol, material = METAL }
	local nCols = cols or 1
	if nCols >= 2 then
		Dress.box(f, "WindowGlass", u, v, wz + 0.04, su, sv, 0.04, {
			color = glassCol,
			reflect = 0.18,
		})
		weldedGrid(f, "WinFrame", u, v, wz + 0.065, su + 0.06, sv + 0.06, nCols, 1, 0.065, fr)
	else
		Dress.box(f, "Frame", u, v, wz + 0.035, su + 0.12, sv + 0.12, 0.07, fr)
		Dress.box(f, "WindowGlass", u, v, wz + 0.065, su, sv, 0.03, {
			color = glassCol,
			reflect = 0.18,
		})
	end
	if sillCol then
		Dress.box(
			f,
			"Sill",
			u,
			v - sv * 0.5 - 0.09,
			wz + 0.075,
			su + 0.22,
			0.08,
			0.14,
			{ color = sillCol, family = "granite_panel" }
		)
	end
end

-- 측·후면 절약형 창문(창당 2파트).
local function sideWins(
	faces: { Dress.Face },
	levels: { number },
	frameCol: Color3,
	glassCol: Color3,
	ks: { number }?
)
	local offsets = ks or { -0.26, 0.26 }
	for _, f in faces do
		for _, lv in levels do
			for _, k in offsets do
				leanWin(f, f.width * k, lv, 1.25, 1.15, frameCol, glassCol, 0, 1)
			end
		end
	end
end

-- 반복 난간을 1파트 UnionOperation 으로 합친다.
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
	solid: boolean?,
	horizBars: number?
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
	if horizBars and horizBars >= 2 then
		for i = 0, horizBars - 1 do
			local py = 0.08 + (height - 0.14) * i / (horizBars - 1)
			addPiece(V(width, 0.045, 0.045), V(0, py, 0))
		end
		local posts = math.max(2, bars)
		for i = 0, posts do
			local px = -width * 0.5 + width * i / posts
			addPiece(V(0.055, height, 0.055), V(px, height * 0.5, 0))
		end
	else
		addPiece(V(width, 0.055, 0.055), V(0, height - 0.04, 0))
		addPiece(V(width, 0.05, 0.05), V(0, 0.1, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width * 0.5 + width * i / count
			local bw = if i == 0 or i == count then 0.06 else 0.032
			addPiece(V(bw, height, bw), V(px, height * 0.5, 0))
		end
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = solid == true
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v + height - 0.04, w, width, 0.06, 0.06, look, solid)
	end
end

-- 커튼월 1세트 = 유리 1 + 용접 격자 1 = 2파트.
local function curtainBay(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	cols: number,
	rows: number,
	frameCol: Color3,
	glassCol: Color3,
	reflect: number?
)
	Dress.box(
		f,
		"WindowGlass",
		u,
		v,
		w,
		su,
		sv,
		0.04,
		{ color = glassCol, reflect = reflect or 0.3 },
		true
	)
	weldedGrid(
		f,
		"CurtainGrid",
		u,
		v,
		w + 0.035,
		su,
		sv,
		cols,
		rows,
		0.06,
		{ color = frameCol, material = METAL }
	)
end

-- 수평 루버 스크린(42·40번지 붉은 세로 루버 포인트 등)을 1파트 UnionOperation 으로 합친다.
local function weldedLouvers(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	depth: number,
	slats: number,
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
	addPiece(V(0.07, height, depth), V(-width * 0.5 + 0.035, 0, 0))
	addPiece(V(0.07, height, depth), V(width * 0.5 - 0.035, 0, 0))
	local count = math.max(3, slats)
	for i = 0, count - 1 do
		local py = -height * 0.5 + 0.08 + (height - 0.16) * i / (count - 1)
		addPiece(V(width, 0.06, depth), V(0, py, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v, w, width, height, depth, look)
	end
end

-- 원형 부조 링(47-10 남측벽 원형 장식)을 1파트 UnionOperation 으로 합친다.
local function weldedRing(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	radius: number,
	ringT: number,
	depth: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local segs = 12
	local segLen = 2 * math.pi * radius / segs + ringT * 0.45
	for i = 0, segs - 1 do
		local a = (i + 0.5) * 2 * math.pi / segs
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(segLen, ringT, depth) * SPM
		p.CFrame = CFrame.new(V(math.cos(a) * radius, math.sin(a) * radius, 0) * SPM)
			* CFrame.Angles(0, 0, a + math.pi * 0.5)
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v, w, radius * 2, radius * 2, depth, look)
	end
end

-- 평지붕 4면 파라펫(네 면 벽 4 + 용접 두겁돌 1 + 지붕 바닥 1 = 6파트).
local function cleanParapet(
	b: Dress.Building,
	top: number,
	ph: number,
	look: Dress.Look,
	copingCol: Color3
)
	local h = b.W * 0.5
	local capLook: Dress.Look = { color = copingCol, material = METAL }
	for _, f in { b.front, b.back, b.left, b.right } do
		local span = if f == b.front or f == b.back then f.width else f.width - 0.36
		Dress.box(f, "Parapet", 0, top + ph * 0.5, -0.1, span, ph, 0.2, look, true)
	end
	local pieces: { BasePart } = {}
	local function addCap(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = b.folder
		table.insert(pieces, p)
	end
	local cy = top + ph + 0.04
	addCap(V(b.W + 0.08, 0.08, 0.26), V(0, cy, -0.1))
	addCap(V(b.W + 0.08, 0.08, 0.26), V(0, cy, -b.D + 0.1))
	addCap(V(0.26, 0.08, b.D - 0.36), V(-h + 0.1, cy, -b.D * 0.5))
	addCap(V(0.26, 0.08, b.D - 0.36), V(h - 0.1, cy, -b.D * 0.5))
	local ok, ring, center = pcall(Dress.weld, pieces, "RoofCoping", capLook)
	if ok and ring then
		ring.CanCollide = false
		ring.CFrame = b.front.cf * center
		ring.Parent = b.folder
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
	end
	Dress.mass(b.front, "RoofFloor", -h + 0.2, h - 0.2, top - 0.1, top + 0.04, 0.2, b.D - 0.2, {
		color = rgb(118, 120, 122),
		material = CONCRETE,
	})
end

-- 필로티 주차장 기본 1층(바닥 + 뒷벽 + 좌/우 로비 코어 + 전면·중간 기둥 = 7~8파트).
local function pilotiBase(
	b: Dress.Building,
	pillarLook: Dress.Look,
	coreLook: Dress.Look,
	lobbySide: number, -- -1 좌측 로비, 1 우측 로비, 0 중앙/후면 코어
	lobbyW: number,
	padCol: Color3?,
	doorTint: Color3?
)
	local F = b.front
	local h = b.W * 0.5
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D * 0.5, b.W - 0.08, 0.08, b.D - 0.08, {
		color = padCol or rgb(142, 140, 136),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "PilotiBackCore", -h, h, 0, 3.4, b.D - 2.3, b.D, coreLook)
	if lobbySide < 0 then
		Dress.mass(F, "LobbyCore", -h, -h + lobbyW, 0, 3.4, 0.06, b.D - 2.3, coreLook)
		Dress.box(F, "LobbyDoor", -h + lobbyW * 0.5, 1.25, -0.02, lobbyW - 0.75, 2.3, 0.05, {
			color = doorTint or GLASS_DARK,
			reflect = 0.24,
		})
	elseif lobbySide > 0 then
		Dress.mass(F, "LobbyCore", h - lobbyW, h, 0, 3.4, 0.06, b.D - 2.3, coreLook)
		Dress.box(F, "LobbyDoor", h - lobbyW * 0.5, 1.25, -0.02, lobbyW - 0.75, 2.3, 0.05, {
			color = doorTint or GLASS_DARK,
			reflect = 0.24,
		})
	end
	local pL = if lobbySide < 0 then -h + lobbyW + 0.3 else -h + 0.35
	local pR = if lobbySide > 0 then h - lobbyW - 0.3 else h - 0.35
	for _, pu in { pL, pR } do
		Dress.box(F, "PilotiPier", pu, 1.7, -0.35, 0.55, 3.4, 0.62, pillarLook, true)
		Dress.box(F, "PilotiPierMid", pu, 1.7, -b.D * 0.5, 0.5, 3.4, 0.55, pillarLook, true)
	end
end

-- ── 1) 강남8길 47-11: 304 AVENUE (3층 필로티, 회색 화강석 + 갈색 벽돌 포인트 + 주황 1층 파시아) ──
Gangnam8South["강남8길 47-11"] = function(model: Model)
	local b = openModel(model, { facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(172, 174, 178), family = "granite_panel" }
	local pierDark: Dress.Look = { color = rgb(108, 110, 114), family = "slate_stone" }
	local brick: Dress.Look = { color = rgb(154, 108, 86), family = "brick_beige" }
	local orange: Dress.Look = { color = rgb(208, 84, 52), material = METAL }

	pilotiBase(b, pierDark, stone, 1, 2.6, rgb(176, 152, 136))
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 주황 파시아(동측 정면 + 남측 모서리 감싸기: L면 앞쪽 = +b.D/2)
	Dress.box(F, "OrangeFascia", 0, 3.38, 0.14, b.W + 0.14, 0.32, 0.28, orange, true)
	Dress.box(L, "OrangeFasciaS", b.D * 0.5 - 1.8, 3.38, 0.12, 3.6, 0.32, 0.22, orange)

	-- 2~3층 정면 갈색 벽돌 세로 필라스터 + 304 AVENUE 현판 + 우측 창·장식
	for _, pu in { -0.4, 2.55, 5.45 } do
		Dress.box(F, "BrickPier", pu, 6.9, 0.08, 0.85, 6.8, 0.14, brick)
	end
	Dress.box(L, "BrickPierS", b.D * 0.5 - 1.1, 6.9, 0.08, 0.9, 6.8, 0.14, brick)
	Dress.sign(F, -3.15, 4.75, 0.12, 3.5, 0.82, nil, {
		{ text = "304 AVENUE", color = INK, sx = 0.94, sy = 0.86, thick = 0.03 },
	}, { lit = false })
	-- 중앙 우측 2층 어두운 장식 릴리프 & 창
	Dress.box(F, "DecoBar", 1.08, 4.7, 0.08, 1.8, 0.9, 0.06, {
		color = rgb(72, 74, 78),
		material = METAL,
	})
	for _, lv in { 5.9, 8.6 } do
		leanWin(F, -3.15, lv, 1.95, 1.35, WHITE, GLASS_BLUE, 0.03, 2)
		leanWin(F, 1.08, lv, 1.85, 1.35, WHITE, GLASS_BLUE, 0.03, 2)
		leanWin(F, 4.05, lv, 1.55, 1.35, WHITE, GLASS_BLUE, 0.03, 2)
	end
	sideWins({ L }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, { -0.22, 0.22 })
	sideWins({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.42, stone, rgb(86, 88, 92))
	Dress.plate(F, -h + 0.55, "47-11")
end

-- ── 2) 강남8길 53: 짙은 회갈색 고벽돌 2층 단독주택(비대칭 경사지붕·철제 아치 대문·현관 계단) ──
Gangnam8South["강남8길 53"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W * 0.5
	local darkBrick: Dress.Look = { color = rgb(88, 84, 80), family = "slate_stone" }
	local trimBlk: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local roofMetal: Dress.Look = { color = rgb(44, 46, 52), family = "roof_metal" }

	-- 1층 본체(전면 2.0m 안쪽으로 후퇴해 담장·현관 마당 공간 확보) + 2층 비대칭 매스
	local peakU0, peakU1 = 1.2, h - 0.5
	local peakU, peakW = (peakU0 + peakU1) * 0.5, peakU1 - peakU0
	local peakD0, peakRun = 2.4, b.D - 4.0
	Dress.mass(F, "House1F", -h, h, 0, 3.6, 2.0, b.D, darkBrick)
	Dress.mass(F, "House2FMain", -1.4, h - 0.2, 3.6, 6.9, 2.2, b.D - 0.6, darkBrick)
	Dress.mass(F, "House2FPeak", peakU0, peakU1, 6.9, 8.0, peakD0, peakD0 + peakRun, darkBrick)

	-- 비대칭 금속 처마 파시아 & 경사 지붕(House2FPeak 중심 정렬)
	Dress.box(F, "PorchCanopy", 1.6, 3.55, -0.95, 7.6, 0.34, 2.1, trimBlk, true)
	Dress.box(F, "PorchPost", 4.9, 1.8, -0.2, 0.16, 3.4, 0.16, trimBlk, true)
	Dress.box(
		F,
		"EaveMain",
		(-1.4 + (h - 0.2)) * 0.5,
		6.95,
		-(2.2 + b.D - 0.6) * 0.5,
		(h - 0.2) + 1.4 + 0.16,
		0.24,
		(b.D - 0.6) - 2.2 + 0.16,
		trimBlk
	)
	local peakFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(peakU, 0, -peakD0) * SPM),
		width = peakW,
		parent = F.parent,
	}
	local peakBack: Dress.Face = {
		cf = F.cf
			* CFrame.new(V(peakU, 0, -(peakD0 + peakRun)) * SPM)
			* CFrame.Angles(0, math.pi, 0),
		width = peakW,
		parent = F.parent,
	}
	Dress.pitched(peakFace, peakW, peakRun, 8.0, 1.05, 0.16, roofMetal)
	Dress.gable(peakFace, "PeakGableF", 8.0, peakW, 1.05, 0.2, darkBrick)
	Dress.gable(peakBack, "PeakGableB", 8.0, peakW, 1.05, 0.2, darkBrick)

	-- 전면 고벽돌 담장(좌측 출입문 구간 비우고 우측 담장) + 철제 아치 대문 + 계단 + 빨간 우체통
	Dress.mass(F, "YardWallR", -2.4, h, 0, 2.1, 0, 0.32, darkBrick)
	Dress.mass(F, "YardWallL", -h, -4.4, 0, 2.1, 0, 0.32, darkBrick)
	Dress.box(F, "GateStep", -3.4, 0.22, -0.25, 2.0, 0.44, 0.85, {
		color = rgb(166, 166, 162),
		family = "painted_concrete",
	}, true)
	weldedRail(F, "IronGate", -3.4, 0.44, -0.1, 1.65, 1.68, 7, trimBlk, true)
	Dress.box(F, "Mailbox", -2.2, 1.15, 0.14, 0.22, 0.34, 0.16, {
		color = rgb(186, 42, 38),
		material = METAL,
	})

	-- 창호
	leanWin(F, 2.2, 1.85, 2.8, 1.6, INK, GLASS_DARK, -1.98, 2)
	leanWin(F, 2.6, 5.3, 2.4, 1.45, INK, GLASS_DARK, -2.18, 2)
	leanWin(F, -3.6, 1.95, 1.4, 1.2, INK, GLASS_DARK, -1.98, 1)
	sideWins({ L, R }, { 2.0, 5.2 }, INK, GLASS_DARK, { -0.18, 0.26 })
	sideWins({ B }, { 2.0, 5.2 }, INK, GLASS_DARK, { 0 })
	Dress.plate(F, -2.15, "53")
end

-- ── 3) 강남8길 15: 단층 경량철골/패널 모던 저층 건물(거리뷰 신축 기초→완성형 단층 매스) ──
Gangnam8South["강남8길 15"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 4.0
	local wall: Dress.Look = { color = rgb(212, 214, 216), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(146, 148, 150), family = "painted_concrete" }
	local steel: Dress.Look = { color = rgb(62, 66, 72), family = "metal_panel" }

	Dress.mass(F, "Plinth", -h, h, 0, 0.45, 0, b.D, plinth)
	Dress.mass(F, "GroundCore", -h, h, 0.45, TOP, 0, b.D, wall)
	Dress.box(F, "RoofFasciaF", 0, TOP - 0.16, 0.1, b.W + 0.16, 0.32, 0.2, steel)
	for _, pu in { -h + 0.25, -1.7, 1.9, h - 0.25 } do
		Dress.box(F, "SteelBay", pu, 2.2, 0.06, 0.18, 3.5, 0.12, steel)
	end
	-- 출입문 & 전면 수평창
	Dress.box(F, "EntryFrame", -3.4, 1.55, 0.06, 1.45, 2.2, 0.1, steel)
	Dress.box(F, "WindowGlass", -3.4, 1.55, 0.1, 1.25, 2.0, 0.04, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	leanWin(F, 0.1, 2.15, 2.7, 1.4, INK, GLASS_BLUE, 0.04, 2)
	leanWin(F, 3.6, 2.15, 2.6, 1.4, INK, GLASS_BLUE, 0.04, 2)
	sideWins({ L, R }, { 2.15 }, INK, GLASS_BLUE)
	sideWins({ B }, { 2.15 }, INK, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.3, steel, rgb(58, 62, 68))
end

-- ── 4) 강남8길 58: 구이랑 쌈밥 (3층 실내 상가, 좌측 청색 유리 계단탑 + 분홍베이지 화강석) ──
Gangnam8South["강남8길 58"] = function(model: Model)
	local doorU = -2.4
	local b = openModel(model, { doorAt = doorU, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(196, 172, 160), family = "granite_panel" }
	local band: Dress.Look = { color = rgb(164, 146, 138), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(36, 38, 42), family = "tile_dark" }

	local hasInt, bu0, bu1 = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 좌측(북측) 청색 곡면풍 유리 계단탑 + 1층 주거 현관(출입문 -2.4±0.95 바깥쪽 [-5.33,-3.48] 정렬)
	local stU = -h + 0.95
	Dress.box(F, "StairCore1F", stU, 1.7, 0.08, 1.85, 3.4, 0.24, stone, true)
	Dress.box(F, "StairLobbyGlass", stU, 1.25, 0.22, 1.25, 2.25, 0.04, {
		color = GLASS_DARK,
		reflect = 0.26,
	})
	Dress.box(F, "StairBand", stU, 3.45, 0.24, 1.98, 0.65, 0.34, {
		color = rgb(214, 198, 184),
		family = "granite_panel",
	})
	curtainBay(F, stU, 6.95, 0.22, 1.75, 6.2, 3, 5, rgb(42, 58, 76), rgb(48, 118, 172), 0.38)

	-- 1층 식당 전면: 출입문(-2.4) + 우측 쇼윈도(-1.35..+5.0) + 구이랑 쌈밥 간판(전화번호·음식사진 제외)
	local shopHoles: { Dress.Hole } = {
		{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = -1.35, u1 = h - 0.35, v0 = 0.32, v1 = 2.48 },
	}
	Dress.wall(F, "ShopFront1F", -h + 1.9, h, 0, 3.4, 0.14, dark, shopHoles)
	shopPane(F, -1.35, h - 0.35, 0.32, 2.48, hasInt, bu0, bu1, rgb(76, 86, 92), INK, 0.06)
	Dress.box(F, "AwningStrip", 1.05, 2.55, 0.2, 8.35, 0.16, 0.28, dark)
	Dress.sign(F, 1.05, 3.16, 0.22, 8.35, 0.92, rgb(242, 240, 236), {
		{ text = "구이랑 쌈밥", color = INK, sx = 0.86, sy = 0.78, thick = 0.03 },
	})

	-- 2~3층 정면 수평 띠 + 흰 틀 창문 3열
	Dress.box(F, "Belt2F", 1.05, 6.75, 0.06, 8.5, 0.28, 0.1, band)
	for _, lv in { 5.2, 8.4 } do
		for _, wu in { -1.65, 1.15, 3.75 } do
			leanWin(F, wu, lv, 1.6, 1.3, WHITE, GLASS_BLUE, 0.04, 2)
		end
	end
	sideWins({ L, R }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.4, stone, rgb(88, 84, 82))
	Dress.plate(F, -h + 0.28, "58")
end

-- ── 5) 강남8길 47-10: 로뎀 RODEM (3층 noSign 부분 필로티, 회색 석재 + 주황 현관 + 남측 원형 링 3개) ──
Gangnam8South["강남8길 47-10"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(182, 184, 186), family = "granite_panel" }
	local midGray: Dress.Look = { color = rgb(138, 140, 144), family = "granite_panel" }
	local orange: Dress.Look = { color = rgb(214, 82, 42), material = METAL }

	-- 1층 부분 필로티: 좌측(-h..-1.8) 개방 주차(적갈색 바닥), 중앙 로비, 우측(+2.0..h) 실벽
	Dress.box(F, "ParkPad", -4.4, 0.04, -b.D * 0.5, 5.1, 0.08, b.D - 0.1, {
		color = rgb(166, 78, 66),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "BackCore1F", -h, -1.8, 0, 3.4, b.D - 2.2, b.D, midGray)
	Dress.mass(F, "RightCore1F", -1.8, h, 0, 3.4, 0, b.D, stone)
	Dress.box(F, "PilotiPierL", -h + 0.35, 1.7, -0.35, 0.55, 3.4, 0.62, stone, true)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 중앙 진회색 수직 계단실 띠 + 1층 주황 포티코 현관 + 로뎀 RODEM
	Dress.box(F, "CenterBay", 0.1, 6.9, 0.06, 3.9, 7.0, 0.12, midGray)
	Dress.box(F, "OrangeTop", 0.1, 2.75, 0.16, 4.15, 0.32, 0.28, orange, true)
	Dress.box(F, "OrangeL", -1.82, 1.35, 0.16, 0.32, 2.7, 0.28, orange, true)
	Dress.box(F, "OrangeR", 2.02, 1.35, 0.16, 0.32, 2.7, 0.28, orange, true)
	Dress.box(F, "LobbyGlass", 0.1, 1.28, 0.06, 3.35, 2.45, 0.04, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.sign(F, 0.1, 3.72, 0.15, 2.4, 0.92, nil, {
		{ text = "로뎀", color = INK, y = 0.38, sx = 0.72, sy = 0.58, thick = 0.025 },
		{ text = "RODEM", color = INK, y = 0.78, sx = 0.56, sy = 0.24, thick = 0.015 },
	}, { lit = false })

	-- 정면 창문(우측 1층 방범창 + 2~3층)
	leanWin(F, 4.5, 1.85, 2.1, 1.4, INK, GLASS_DARK, 0.04, 2)
	for _, lv in { 5.2, 8.4 } do
		leanWin(F, -4.4, lv, 1.85, 1.45, INK, GLASS_DARK, 0.04, 2)
		leanWin(F, 0.1, lv, 2.1, 1.35, INK, GLASS_DARK, 0.12, 2)
		leanWin(F, 4.5, lv, 1.85, 1.45, WHITE, GLASS_DARK, 0.04, 2)
	end

	-- 남측(R=S) 벽: 세로 3단 원형 링 장식 + 돌출 사각 간판 '로뎀 RODEM' (yard_090 비침범)
	for _, rv in { 2.1, 5.4, 8.6 } do
		weldedRing(R, "SouthRing", -1.8, rv, 0.07, 0.78, 0.18, 0.1, midGray)
	end
	Dress.blade(R, -0.35, 3.4, 0.34, 0.72, WHITE, {
		{ text = "로뎀\nRODEM", color = INK, sx = 0.84, sy = 0.82, thick = 0.015 },
	})
	sideWins({ L }, { 5.2, 8.4 }, INK, GLASS_DARK, { 0 })
	sideWins({ B }, { 5.2, 8.4 }, INK, GLASS_DARK, { 0 })
	cleanParapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	Dress.plate(F, -h + 0.35, "47-10")
end

-- ── 6) 강남8길 56: 1층 다크 우드 수직 판재 + 빨간 문/흰 셔터 + 2~3층 연회색 석재 패널 ──
Gangnam8South["강남8길 56"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.2
	local woodDark: Dress.Look = { color = rgb(78, 52, 36), family = "wood_slat" }
	local stone: Dress.Look = { color = rgb(188, 190, 192), family = "granite_panel" }
	local whiteShut: Dress.Look = { color = rgb(232, 232, 228), family = "metal_panel" }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, woodDark)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 전면: 좌측 수평창 + 우측 빨간 격자 출입문 + 우끝 흰 셔터 박스
	leanWin(F, -2.1, 1.55, 2.7, 1.35, WHITE, GLASS_DARK, 0.05, 2)
	Dress.box(F, "RedDoorFrame", 1.75, 1.18, 0.07, 1.1, 2.25, 0.1, {
		color = rgb(168, 42, 38),
		material = METAL,
	})
	Dress.box(F, "WindowGlass", 1.75, 1.35, 0.12, 0.85, 1.5, 0.03, {
		color = rgb(224, 218, 212),
		reflect = 0.14,
	})
	Dress.box(F, "WhiteShutter", 3.65, 1.7, 0.08, 2.1, 3.3, 0.14, whiteShut, true)
	Dress.box(F, "FloorBand1", 0, 3.45, 0.08, b.W + 0.1, 0.18, 0.16, {
		color = rgb(118, 120, 124),
		material = METAL,
	})

	-- 2~3층 정면 & 측면 창
	leanWin(F, -1.4, 5.2, 2.1, 1.45, WHITE, GLASS_BLUE, 0.04, 2)
	leanWin(F, 2.55, 5.55, 1.35, 0.85, WHITE, GLASS_DARK, 0.04, 2)
	leanWin(F, -1.6, 8.3, 2.0, 1.4, INK, GLASS_BLUE, 0.04, 2)
	leanWin(F, 2.1, 8.3, 1.8, 1.4, INK, GLASS_BLUE, 0.04, 2)
	sideWins({ L, R }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.4, stone, rgb(76, 78, 82))
end

-- ── 7) 강남8길 47-7: 3층 필로티, 흑갈 화강석 1층 + 분홍회색 정면 + 남측 하늘백벽 금색 마름모 2개 ──
Gangnam8South["강남8길 47-7"] = function(model: Model)
	local b = openModel(model, { facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local darkStone: Dress.Look = { color = rgb(56, 50, 54), family = "slate_stone" }
	local frontStone: Dress.Look = { color = rgb(184, 178, 180), family = "granite_panel" }
	local sideBlue: Dress.Look = { color = rgb(202, 212, 224), family = "painted_concrete" }
	local tealCrown: Dress.Look = { color = rgb(48, 114, 128), family = "metal_panel" }
	local goldTile: Dress.Look = { color = rgb(206, 172, 62), material = METAL }

	pilotiBase(b, darkStone, frontStone, 1, 2.4, rgb(92, 128, 106))
	Dress.box(F, "PilotiLintel", 0, 3.25, 0.1, b.W + 0.14, 0.72, 0.22, darkStone, true)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, frontStone)

	-- 남측(L=S) 특유의 연청백 패널 + 노란 마름모 타일 포인트 2개(L면 앞쪽 = +b.D/2)
	Dress.wall(L, "SouthWrap", -b.D * 0.5, b.D * 0.5, 3.4, TOP, 0.08, sideBlue)
	for _, dv in { 5.5, 8.3 } do
		local dPart = Dress.box(L, "GoldDiamond", 0, 0, 0, 0.62, 0.62, 0.08, goldTile)
		dPart.CFrame = L.cf
			* CFrame.new(V(b.D * 0.5 - 2.3, dv, 0.11) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.25)
	end

	-- 2~3층 정면 흰 창틀 + 청록색 경사형 처마 띠
	for _, lv in { 5.2, 8.4 } do
		leanWin(F, -2.55, lv, 2.25, 1.45, WHITE, GLASS_BLUE, 0.04, 2)
		leanWin(F, 2.55, lv, 2.25, 1.45, WHITE, GLASS_BLUE, 0.04, 2)
	end
	sideWins({ L, R }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { 0.18 })
	sideWins({ B }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { 0 })
	Dress.box(F, "TealCorniceF", 0, TOP + 0.3, 0.12, b.W + 0.18, 0.52, 0.22, tealCrown)
	Dress.box(L, "TealCorniceS", 0, TOP + 0.3, 0.12, b.D + 0.12, 0.52, 0.18, tealCrown)
	cleanParapet(b, TOP, 0.48, frontStone, rgb(48, 114, 128))
	Dress.plate(F, -h + 0.42, "47-7")
end

-- ── 8) 강남8길 19: 정화중화요리 (2층 실내 식당, 베이지 자연석 외벽 + 붉은 간판·세로간판) ──
Gangnam8South["강남8길 19"] = function(model: Model)
	local doorU = 2.55
	local b = openModel(model, { doorAt = doorU, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 7.1
	local roughStone: Dress.Look = { color = rgb(198, 174, 146), family = "brick_beige" }
	local sideStucco: Dress.Look = { color = rgb(192, 184, 168), family = "dryvit" }
	local redBoard = rgb(156, 34, 34)
	local goldInk = rgb(246, 224, 152)

	local hasInt, bu0, bu1 = finishGround(model, b, doorU, 3.4, sideStucco, sideStucco)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, sideStucco)
	-- 정면 2층 자연석 마감 + 좌측(북측) 앞모서리 감싸기(L면 앞쪽 = +b.D/2)
	Dress.wall(F, "Stone2F", -h, h, 3.4, TOP, 0.1, roughStone)
	Dress.box(L, "CornerStoneN", b.D * 0.5 - 1.0, TOP * 0.5, 0.08, 2.0, TOP, 0.12, roughStone)

	-- 1층 전면 자연석 벽 + 실내 폭[-5.5, 6.5] 내부 쇼윈도 2칸 + 출입문(+2.55) + 우측 계단실
	local holes: { Dress.Hole } = {
		{ u0 = -5.25, u1 = -2.35, v0 = 0.55, v1 = 2.48 },
		{ u0 = -1.65, u1 = 1.35, v0 = 0.55, v1 = 2.48 },
		{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.48 },
	}
	Dress.wall(F, "Stone1F", -h, 4.35, 0, 3.4, 0.14, roughStone, holes)
	shopPane(F, -5.25, -2.35, 0.55, 2.48, hasInt, bu0, bu1, GLASS_GREEN, INK, 0.06)
	shopPane(F, -1.65, 1.35, 0.55, 2.48, hasInt, bu0, bu1, GLASS_GREEN, INK, 0.06)

	-- 우측(남측) 주택 계단실 출입문(불투명) + 수직 계단창
	Dress.box(F, "StairBay1F", 5.42, 1.7, 0.08, 2.15, 3.4, 0.18, roughStone, true)
	Dress.box(F, "StairDoor", 5.25, 1.22, 0.18, 1.35, 2.25, 0.04, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	curtainBay(F, 5.25, 5.25, 0.12, 1.2, 3.3, 1, 4, rgb(68, 72, 76), GLASS_GREEN, 0.28)

	-- 붉은 가로 간판 '定和 정화중화요리' + 좌측 세로 돌출간판(전화번호 제외)
	Dress.sign(F, -0.75, 3.12, 0.24, 10.1, 0.96, redBoard, {
		{ text = "定和", color = goldInk, x = 0.16, y = 0.5, sx = 0.2, sy = 0.72, thick = 0.02 },
		{
			text = "정화중화요리",
			color = WHITE,
			x = 0.62,
			y = 0.5,
			sx = 0.66,
			sy = 0.78,
			thick = 0.03,
		},
	})
	Dress.blade(F, -h + 0.28, 4.85, 0.35, 2.5, redBoard, {
		{
			text = "정\n화\n중\n화\n요\n리",
			color = WHITE,
			sx = 0.74,
			sy = 0.9,
			thick = 0.015,
		},
	})

	-- 2층 창문 & 측면 창
	leanWin(F, -3.5, 5.25, 2.6, 1.5, rgb(86, 74, 62), GLASS_BLUE, 0.1, 3, rgb(176, 160, 140))
	leanWin(F, -0.45, 5.25, 0.95, 1.35, rgb(86, 74, 62), GLASS_DARK, 0.1, 1, rgb(176, 160, 140))
	leanWin(F, 2.25, 5.25, 2.15, 1.45, rgb(86, 74, 62), GLASS_BLUE, 0.1, 2, rgb(176, 160, 140))
	sideWins({ L }, { 2.0, 5.15 }, WHITE, GLASS_DARK, { -0.22, 0.22 })
	sideWins({ R }, { 5.15 }, WHITE, GLASS_DARK, { 0 })
	cleanParapet(b, TOP, 0.45, roughStone, rgb(68, 56, 48))
	Dress.plate(F, h - 0.32, "19")
end

-- ── 9) 강남8길 49: 암갈색 벽돌 단차형 1층 모던 주택(검정 처마·콘크리트 기단) ──
Gangnam8South["강남8길 49"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W * 0.5
	local brownBrick: Dress.Look = { color = rgb(104, 84, 72), family = "brick_red" }
	local plinth: Dress.Look = { color = rgb(146, 146, 144), family = "painted_concrete" }
	local blkMetal: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }

	-- 회색 콘크리트 기단 + 좌측 고층(5.4m) & 우측 저층(3.7m) 단차 벽돌 매스
	Dress.mass(F, "Plinth", -h, h, 0, 0.55, 0, b.D, plinth)
	Dress.mass(F, "MainBrick", -h, 1.6, 0.55, 5.4, 0, b.D, brownBrick)
	Dress.mass(F, "LowWing", 1.6, h, 0.55, 3.7, 0, b.D, brownBrick)

	-- 검정 금속 지붕 두겁·처마 띠(yard_090 북측 비침범 <= 0.12m)
	Dress.box(F, "CapHighF", -h * 0.5 + 0.8, 5.42, 0.04, h + 1.72, 0.24, 0.24, blkMetal)
	Dress.box(F, "CapLowF", 1.6 + (h - 1.6) * 0.5, 3.72, 0.04, h - 1.52, 0.22, 0.24, blkMetal)
	Dress.box(L, "CapHighN", 0, 5.42, 0.04, b.D + 0.12, 0.24, 0.2, blkMetal)
	Dress.box(R, "CapLowS", 0, 3.72, 0.04, b.D + 0.12, 0.22, 0.2, blkMetal)
	Dress.box(F, "RoofHigh", -h * 0.5 + 0.8, 5.38, -b.D * 0.5, h + 1.5, 0.12, b.D - 0.1, {
		color = rgb(94, 96, 98),
		material = CONCRETE,
	})
	Dress.box(F, "RoofLow", 1.6 + (h - 1.6) * 0.5, 3.68, -b.D * 0.5, h - 1.7, 0.12, b.D - 0.1, {
		color = rgb(94, 96, 98),
		material = CONCRETE,
	})

	-- 검정 수평 루버 창·현관·선홈통
	Dress.box(F, "Downspout", 1.55, 2.7, 0.08, 0.08, 5.2, 0.08, blkMetal)
	leanWin(F, -2.1, 1.85, 1.65, 0.65, INK, rgb(32, 34, 38), 0.04, 1)
	leanWin(F, -2.1, 4.15, 2.1, 0.9, INK, GLASS_DARK, 0.04, 2)
	leanWin(F, 3.65, 2.1, 1.45, 0.72, INK, rgb(32, 34, 38), 0.04, 1)
	sideWins({ L }, { 2.1 }, INK, GLASS_DARK, { -0.22, 0.22 })
	sideWins({ R }, { 2.0 }, INK, GLASS_DARK, { -0.2, 0.2 })
	sideWins({ B }, { 2.0 }, INK, GLASS_DARK, { 0 })
end

-- ── 10) 강남8길 52: 3층 1층 황토벽돌 + 2~3층 연분홍회색 석재 + 긴 남측 창호 입면 ──
Gangnam8South["강남8길 52"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.2
	local yellowBrick: Dress.Look = { color = rgb(192, 174, 134), family = "brick_beige" }
	local upperStone: Dress.Look = { color = rgb(198, 192, 188), family = "granite_panel" }
	local tanAccent: Dress.Look = { color = rgb(186, 154, 130), family = "granite_panel" }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, yellowBrick)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, upperStone)

	-- 2층 하부 따뜻한 베이지 수평 띠 + 우측 모서리 세로 포인트 띠
	Dress.box(F, "Belt2F", 0, 3.68, 0.08, b.W + 0.14, 0.52, 0.16, tanAccent)
	Dress.box(F, "CornerStrip", h - 0.55, 6.8, 0.08, 1.1, 6.7, 0.12, tanAccent)
	Dress.box(R, "Belt2FS", 0, 3.68, 0.06, b.D + 0.08, 0.48, 0.12, tanAccent)

	-- 정면 창
	leanWin(F, -1.6, 1.8, 1.65, 1.2, WHITE, GLASS_DARK, 0.04, 2)
	Dress.box(F, "EntryDoor", 2.2, 1.2, 0.06, 1.25, 2.25, 0.06, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	for _, lv in { 5.3, 8.4 } do
		leanWin(F, -1.5, lv, 1.8, 1.35, WHITE, GLASS_BLUE, 0.04, 2)
		leanWin(F, 1.6, lv, 1.5, 1.35, WHITE, GLASS_BLUE, 0.04, 2)
	end

	-- 긴 남측(R=S, D=15.1m) 공터 향한 3열 창호
	for _, lv in { 5.3, 8.4 } do
		for _, k in { -0.32, 0.0, 0.32 } do
			leanWin(R, R.width * k, lv, 1.65, 1.25, WHITE, GLASS_BLUE, 0.03, 1)
		end
	end
	leanWin(R, -R.width * 0.28, 1.85, 1.65, 1.15, WHITE, GLASS_BLUE, 0.03, 1)
	leanWin(R, R.width * 0.28, 1.85, 1.65, 1.15, WHITE, GLASS_BLUE, 0.03, 1)
	sideWins({ L }, { 5.3, 8.4 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.4, upperStone, rgb(92, 88, 86))
end

-- ── 11) 강남8길 23: 미미식품(주) 안동영업소 (3층 실내 사무/도소매, 회색 석재 + 녹색 계단실 + 3층 철제 난간) ──
Gangnam8South["강남8길 23"] = function(model: Model)
	local doorU = -2.55
	local b = openModel(model, { doorAt = doorU, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(184, 186, 190), family = "granite_panel" }
	local trimStone: Dress.Look = { color = rgb(156, 158, 164), family = "granite_panel" }
	local navy = rgb(28, 42, 92)

	local hasInt, bu0, bu1 = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 전면: 실내 폭[-5.7, 6.3] 안쪽 쇼윈도 + 출입문(-2.55) + 원주형 석재 기둥 + 우측 주거 현관
	local holes: { Dress.Hole } = {
		{ u0 = -5.45, u1 = -3.65, v0 = 0.3, v1 = 2.45 },
		{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = -1.35, u1 = 3.55, v0 = 0.3, v1 = 2.45 },
	}
	Dress.wall(F, "Front1F", -h, 3.85, 0, 3.4, 0.14, stone, holes)
	shopPane(F, -5.45, -3.65, 0.3, 2.45, hasInt, bu0, bu1, GLASS_GREEN, rgb(42, 68, 56), 0.06)
	shopPane(F, -1.35, 3.55, 0.3, 2.45, hasInt, bu0, bu1, GLASS_GREEN, rgb(42, 68, 56), 0.06)
	Dress.box(F, "MidColumn", -1.48, 1.32, 0.16, 0.24, 2.65, 0.36, trimStone, true)

	-- 우측(남측) 녹색 유리 계단실 + 1층 주거 현관(불투명)
	Dress.box(F, "StairBay1F", 5.1, 1.7, 0.08, 2.5, 3.4, 0.2, stone, true)
	Dress.box(F, "StairDoor", 5.15, 1.22, 0.2, 1.45, 2.25, 0.04, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	curtainBay(F, 5.1, 6.95, 0.14, 2.05, 6.2, 2, 5, rgb(44, 62, 56), GLASS_GREEN, 0.34)

	-- 1층 상단 남색 간판 '미미식품(주) 안동영업소 / 태성식품' + 좌측 흰판 '돈가스·냉면 소매'(로고·전화번호 제외)
	Dress.sign(F, -4.95, 3.12, 0.22, 2.6, 1.02, WHITE, {
		{
			text = "돈가스·냉면 소매",
			color = INK,
			y = 0.62,
			sx = 0.9,
			sy = 0.4,
			thick = 0.02,
		},
	})
	Dress.sign(F, 0.12, 3.12, 0.22, 7.5, 1.02, navy, {
		{
			text = "원액류 / 양념소스 / 분말류 / 덮밥류 / 찌개류",
			color = WHITE,
			x = 0.5,
			y = 0.2,
			sx = 0.92,
			sy = 0.22,
			thick = 0.015,
		},
		{
			text = "미미식품(주)",
			color = WHITE,
			x = 0.36,
			y = 0.62,
			sx = 0.62,
			sy = 0.48,
			thick = 0.025,
		},
		{
			text = "안동영업소\n태성식품",
			color = WHITE,
			x = 0.82,
			y = 0.64,
			sx = 0.28,
			sy = 0.52,
			thick = 0.015,
		},
	})

	-- 2층 석재 몰딩 차양 + 창문 3개, 3층 창문 + 흑색 철제 난간
	for _, wu in { -4.45, -1.55, 1.55 } do
		local ww = if wu == -1.55 then 0.95 else 1.85
		leanWin(F, wu, 5.15, ww, 1.35, WHITE, GLASS_DARK, 0.04, if ww > 1.2 then 2 else 1)
		Dress.box(F, "WinHood", wu, 6.18, 0.14, ww + 0.32, 0.26, 0.22, trimStone)
	end
	leanWin(F, -3.5, 8.35, 1.9, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
	leanWin(F, 1.2, 8.35, 1.9, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
	weldedRail(F, "BalconyRail3F", -1.2, 7.05, 0.14, 7.6, 0.88, 20, {
		color = INK,
		material = METAL,
	})
	sideWins({ L, R }, { 5.2, 8.35 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.44, stone, rgb(76, 80, 84))
	Dress.plate(F, 4.05, "23")
end

-- ── 12) 강남8길 47-3: 적갈색 벽돌 1층 단독주택(어두운 슁글 박공지붕·흰 처마 띠) ──
Gangnam8South["강남8길 47-3"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_S })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 3.65
	local redBrick: Dress.Look = { color = rgb(138, 72, 58), family = "brick_red" }
	local plinth: Dress.Look = { color = rgb(156, 156, 152), family = "painted_concrete" }
	local whiteTrim: Dress.Look = { color = WHITE, family = "painted_concrete" }
	local roofShingle: Dress.Look = { color = rgb(72, 58, 54), family = "roof_shingle" }

	Dress.mass(F, "Plinth", -h, h, 0, 0.45, 0, b.D, plinth)
	Dress.mass(F, "GroundCore", -h, h, 0.45, TOP, 0, b.D, redBrick)

	-- 흰 처마 띠 + 동·서 박공벽 & 남·북 경사 슁글 지붕(over=0.22m로 yard_012/yard_078 비침범)
	Dress.box(F, "EaveF", 0, TOP - 0.08, 0.08, b.W + 0.24, 0.18, 0.2, whiteTrim)
	Dress.box(B, "EaveB", 0, TOP - 0.08, 0.08, b.W + 0.24, 0.18, 0.2, whiteTrim)
	Dress.pitched(R, b.D, b.W, TOP, 1.65, 0.22, roofShingle)
	Dress.gable(R, "GableE", TOP, b.D, 1.65, 0.22, redBrick)
	Dress.gable(L, "GableW", TOP, b.D, 1.65, 0.22, redBrick)

	-- 출입문 & 흰 틀 창호
	Dress.box(F, "EntryDoor", -2.4, 1.48, 0.05, 1.2, 2.05, 0.08, {
		color = rgb(76, 56, 46),
		material = METAL,
	})
	leanWin(F, 0.6, 1.95, 2.2, 1.25, WHITE, GLASS_DARK, 0.04, 2)
	leanWin(F, 3.8, 1.95, 1.65, 1.25, WHITE, GLASS_DARK, 0.04, 2)
	sideWins({ L, R }, { 1.95 }, WHITE, GLASS_DARK, { -0.22, 0.22 })
	sideWins({ B }, { 1.95 }, WHITE, GLASS_DARK, { -0.24, 0.24 })
end

-- ── 13) 강남8길 27: ELITE (4층 필로티, 황토 거친 화강석 1층 + 분홍회색 석재 2~4층 + 황동 창틀) ──
Gangnam8South["강남8길 27"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 13.4
	local ochreStone: Dress.Look = { color = rgb(154, 132, 106), family = "granite_panel" }
	local friezeStone: Dress.Look = { color = rgb(168, 138, 126), family = "slate_stone" }
	local upperStone: Dress.Look = { color = rgb(184, 168, 160), family = "granite_panel" }
	local sideStucco: Dress.Look = { color = rgb(198, 196, 194), family = "dryvit" }
	local goldFrame = rgb(196, 174, 84)

	pilotiBase(b, ochreStone, ochreStone, -1, 2.35, rgb(148, 118, 106))
	Dress.box(F, "StoneFrieze", 0, 3.25, 0.1, b.W + 0.14, 0.74, 0.2, friezeStone, true)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, upperStone)

	-- 2층 우측 하단 붉은 입체글자 ELITE
	Dress.sign(F, 3.65, 4.02, 0.12, 1.7, 0.52, nil, {
		{ text = "ELITE", color = rgb(176, 48, 42), sx = 0.92, sy = 0.88, thick = 0.025 },
	}, { lit = false })

	-- 2~4층 황동빛 창틀(좌·중·우 3열)
	for _, lv in { 5.2, 8.4, 11.5 } do
		leanWin(F, -3.05, lv, 1.85, 1.45, goldFrame, GLASS_BLUE, 0.04, 2)
		leanWin(F, -0.35, lv, 0.95, 1.35, goldFrame, GLASS_BLUE, 0.04, 1)
		leanWin(F, 2.85, lv, 1.95, 1.45, goldFrame, GLASS_BLUE, 0.04, 2)
	end

	-- 남측(R=S) 연회색 스터코 + 창문 + 발코니 난간
	Dress.wall(R, "SouthStucco", -b.D * 0.5, b.D * 0.5, 3.4, TOP, 0.06, sideStucco)
	for _, lv in { 5.2, 8.4, 11.5 } do
		leanWin(R, -2.6, lv, 1.7, 1.3, WHITE, GLASS_BLUE, 0.06, 1)
		leanWin(R, 2.6, lv, 1.7, 1.3, WHITE, GLASS_BLUE, 0.06, 1)
	end
	weldedRail(R, "SouthRail3F", 0, 7.25, 0.12, 3.8, 0.85, 10, {
		color = rgb(94, 98, 104),
		material = METAL,
	})
	sideWins({ L }, { 5.2, 11.5 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.42, upperStone, rgb(86, 82, 80))
	Dress.plate(F, -h + 0.35, "27")
end

-- ── 14) 강남8길 45: 적주황 벽돌 3층 다가구(우측 모서리 필로티 차고 + 갈색 석재 띠 + 둥근 현관 캐노피) ──
Gangnam8South["강남8길 45"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_E })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.2
	local brick: Dress.Look = { color = rgb(182, 102, 76), family = "brick_red" }
	local dado: Dress.Look = { color = rgb(138, 114, 94), family = "granite_panel" }
	local terracotta: Dress.Look = { color = rgb(164, 68, 48), family = "painted_concrete" }
	local brownTrim = rgb(78, 56, 46)

	-- 1층: 좌~중앙(-h..+2.8) 실벽, 우측(+2.8..+h) 모서리 개방 차고(테라코타 천장)
	Dress.mass(F, "Solid1F", -h, 2.8, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "GarageBack", 2.8, h, 0, 3.4, b.D - 2.2, b.D, brick)
	Dress.box(F, "GaragePad", 5.2, 0.04, -b.D * 0.5, 4.7, 0.08, b.D - 0.1, {
		color = rgb(166, 166, 164),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "GarageCeiling", 5.2, 3.26, -b.D * 0.42, 4.7, 0.14, b.D - 2.2, terracotta)
	Dress.box(F, "CornerPier", h - 0.45, 1.7, -0.45, 0.9, 3.4, 0.9, brick, true)

	-- 좌측 하부 석재 부조 띠 + 중앙 로비 출입문·갈색 캐노피
	Dress.box(F, "StoneDado", -4.1, 0.72, 0.08, 6.9, 1.15, 0.14, dado)
	Dress.box(F, "LobbyDoor", 1.25, 1.25, 0.06, 1.55, 2.35, 0.06, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.box(F, "LobbyHood", 1.25, 2.6, 0.18, 2.1, 0.34, 0.3, {
		color = brownTrim,
		material = METAL,
	})

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, brick)
	-- 2~3층 정면·북측 갈색 틀 사각 창호
	leanWin(F, -4.6, 2.15, 1.65, 1.15, brownTrim, GLASS_DARK, 0.04, 2)
	leanWin(F, -1.6, 2.15, 1.15, 1.15, brownTrim, GLASS_DARK, 0.04, 1)
	for _, lv in { 5.2, 8.35 } do
		leanWin(F, -4.8, lv, 1.85, 1.35, brownTrim, GLASS_DARK, 0.04, 2)
		leanWin(F, 0.2, lv, 1.75, 1.35, brownTrim, GLASS_DARK, 0.04, 2)
		leanWin(F, 4.9, lv, 1.75, 1.35, brownTrim, GLASS_DARK, 0.04, 2)
	end
	sideWins({ R }, { 5.2, 8.35 }, brownTrim, GLASS_DARK, { -0.22, 0.22 })
	sideWins({ L }, { 5.2, 8.35 }, brownTrim, GLASS_DARK, { 0 })
	cleanParapet(b, TOP, 0.42, brick, brownTrim)
	Dress.plate(F, 2.32, "45")
end

-- ── 15) 강남8길 46: 연미색 수평 사이딩 2층 주택(어두운 박공지붕·청색 창틀·2층 반원형 발코니) ──
Gangnam8South["강남8길 46"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 6.7
	local siding: Dress.Look = { color = rgb(224, 222, 212), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(52, 56, 62), family = "roof_shingle" }
	local blueTrim = rgb(62, 102, 148)
	local balconStone: Dress.Look = { color = rgb(194, 174, 160), family = "granite_panel" }

	Dress.mass(F, "Plinth", -h, h, 0, 0.35, 0, b.D, {
		color = rgb(156, 156, 154),
		family = "painted_concrete",
	})
	Dress.mass(F, "Body", -h, h, 0.35, TOP, 0, b.D, siding)

	-- 어두운 박공지붕(over=0.18m로 yard_079 동측 비침범)
	Dress.pitched(F, b.W, b.D, TOP, 1.75, 0.18, roofDark)
	Dress.gable(F, "GableW", TOP, b.W, 1.75, 0.22, siding)
	Dress.gable(B, "GableE", TOP, b.W, 1.75, 0.22, siding)

	-- 좌측 2층 돌출 반원형풍 발코니 + 검은 철제 난간
	Dress.box(F, "BalconyApron", -2.3, 3.65, 0.16, 2.3, 0.72, 0.32, balconStone, true)
	weldedRail(F, "BalconyRail", -2.3, 4.02, 0.3, 2.3, 0.9, 10, {
		color = INK,
		material = METAL,
	})

	-- 특유의 청색 테두리 창호(정면·측면)
	leanWin(F, -2.55, 1.85, 1.65, 1.35, blueTrim, GLASS_DARK, 0.04, 2)
	leanWin(F, -0.35, 1.85, 0.95, 1.15, blueTrim, GLASS_DARK, 0.04, 1)
	leanWin(F, 2.95, 1.85, 1.75, 1.3, blueTrim, GLASS_DARK, 0.04, 2)
	leanWin(F, -2.3, 5.05, 1.55, 1.35, blueTrim, GLASS_DARK, 0.04, 2)
	leanWin(F, 2.95, 5.05, 1.85, 1.35, blueTrim, GLASS_DARK, 0.04, 2)
	sideWins({ L, R }, { 2.0, 5.0 }, blueTrim, GLASS_DARK, { -0.28, 0.24 })
	Dress.plate(F, 1.45, "46")
end

-- ── 16) 강남8길 35: 적벽돌 + 청기와(코발트 블루) 2층 단독주택(흰 곡면 발코니 띠·남측 쌍아치 대문) ──
Gangnam8South["강남8길 35"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 6.8
	local brick: Dress.Look = { color = rgb(176, 98, 76), family = "brick_red" }
	local whiteSlab: Dress.Look = { color = WHITE, family = "dryvit" }
	local blueTile: Dress.Look = { color = rgb(36, 74, 162), family = "roof_tile" }
	local steelLook: Dress.Look = { color = rgb(198, 204, 210), material = METAL }
	local gateBrown: Dress.Look = { color = rgb(94, 68, 52), material = METAL }

	-- 1층 본체 + 2층 약간 후퇴한 적벽돌 본체(발코니 띠 표현)
	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "Upper2F", -h + 0.28, h - 0.28, 3.4, TOP, 0.35, b.D, brick)

	-- 흰 콘크리트 발코니 처마 띠(서측 정면 + 남측 감싸기) + 스테인리스 난간
	Dress.box(F, "BalconyBandW", 0, 3.42, 0.14, b.W + 0.24, 0.44, 0.36, whiteSlab, true)
	Dress.box(R, "BalconyBandS", -1.4, 3.42, 0.14, b.D - 2.6, 0.44, 0.32, whiteSlab, true)
	weldedRail(F, "RailW", 0, 3.65, 0.26, b.W - 0.4, 0.88, 12, steelLook, false, 3)
	weldedRail(R, "RailS", -2.2, 3.65, 0.26, b.D * 0.55, 0.88, 8, steelLook, false, 3)

	-- 남측(R=S) 우측 돌출 2층 흰 곡면 관머리와 하부 적벽돌 아치 대문 + 35 번호판
	Dress.box(R, "PedimentBand", 3.6, TOP + 0.22, 0.14, 4.2, 0.42, 0.28, whiteSlab)
	Dress.box(R, "GateWall", 0.5, 1.3, 0.14, 7.6, 2.55, 0.24, brick, true)
	Dress.box(R, "GateMain", 1.8, 1.15, 0.24, 3.2, 2.0, 0.08, gateBrown)
	Dress.box(R, "GateSide", -1.65, 1.15, 0.24, 1.3, 1.95, 0.08, gateBrown)
	Dress.plate(R, -3.55, "35")

	-- 청기와(코발트 블루) 경사지붕 + 흰 처마(Upper2F 정렬)
	local roofFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -0.35) * SPM),
		width = b.W - 0.56,
		parent = F.parent,
	}
	Dress.box(F, "WhiteEaveW", 0, TOP, -0.22, b.W - 0.1, 0.22, 0.26, whiteSlab)
	Dress.pitched(roofFace, b.W - 0.56, b.D - 0.35, TOP + 0.08, 1.45, 0.22, blueTile)
	Dress.gable(roofFace, "GableW", TOP + 0.08, b.W - 0.56, 1.45, 0.2, brick)
	Dress.gable(B, "GableE", TOP + 0.08, b.W - 0.56, 1.45, 0.2, brick)

	-- 창호
	leanWin(F, -2.5, 1.9, 2.2, 1.25, INK, GLASS_DARK, 0.04, 2)
	leanWin(F, 2.7, 1.9, 2.0, 1.25, INK, GLASS_DARK, 0.04, 2)
	leanWin(F, -2.2, 5.15, 2.2, 1.45, INK, GLASS_DARK, -0.3, 2)
	leanWin(F, 2.4, 5.15, 2.2, 1.45, INK, GLASS_DARK, -0.3, 2)
	leanWin(R, 3.6, 5.15, 2.4, 1.45, INK, GLASS_DARK, 0.04, 2)
	sideWins({ L }, { 1.95, 5.15 }, INK, GLASS_DARK, { -0.24, 0.24 })
end

-- ── 17) 강남8길 41: 적주황 벽돌 3층 다가구(1층 남측 개방 주차 베이 + 동측 베이지 석재 '9' 계단탑) ──
Gangnam8South["강남8길 41"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_S })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.2
	local brick: Dress.Look = { color = rgb(180, 94, 68), family = "brick_red" }
	local stoneTower: Dress.Look = { color = rgb(176, 164, 152), family = "granite_panel" }
	local tanStone = rgb(166, 146, 128)
	local darkMetal: Dress.Look = { color = rgb(58, 56, 58), material = METAL }

	-- 1층 남측 개방 주차 베이(적갈색 콘크리트 바닥 + 좌우 벽돌 기둥 + 안쪽 회색 벽)
	Dress.box(F, "ParkSlab", 0, 0.04, -2.6, b.W - 0.1, 0.08, 5.0, {
		color = rgb(146, 74, 70),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "GroundBack", -h, h, 0, 3.4, 3.2, b.D, brick)
	Dress.box(F, "PierL", -h + 0.65, 1.7, -0.45, 1.3, 3.4, 0.9, brick, true)
	Dress.box(F, "PierR", h - 0.65, 1.7, -0.45, 1.3, 3.4, 0.9, brick, true)
	Dress.box(F, "GarageLintel", 0, 2.75, 0.04, b.W - 2.3, 0.16, 0.22, darkMetal)
	Dress.box(F, "BackWall1F", 0, 1.7, -3.15, b.W - 2.4, 3.3, 0.12, {
		color = rgb(156, 152, 148),
		family = "painted_concrete",
	})
	leanWin(F, -2.0, 2.1, 1.6, 0.72, INK, GLASS_DARK, -3.05, 1)
	leanWin(F, 2.0, 2.1, 1.6, 0.72, INK, GLASS_DARK, -3.05, 1)

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, brick)
	-- 2~3층 남측 정면 창호(베이지 석재 창대 포함)
	for _, lv in { 5.2, 8.35 } do
		leanWin(F, -2.7, lv, 2.0, 1.4, INK, GLASS_BLUE, 0.04, 2, tanStone)
		leanWin(F, 2.7, lv, 2.0, 1.4, INK, GLASS_BLUE, 0.04, 2, tanStone)
	end

	-- 동측(R=E) 베이지 석재 돌출 계단탑 + '9' 장식 마크 + 청색 수직 유리(북측 +u) + 현관 캐노피 + 41 번호판
	Dress.box(R, "EastTower", 0.2, 5.1, 0.14, 3.6, 10.2, 0.28, stoneTower, true)
	curtainBay(R, 2.45, 6.6, 0.1, 1.1, 6.8, 1, 5, INK, GLASS_BLUE, 0.34)
	Dress.box(R, "EastCanopy", 0.35, 2.62, 0.3, 3.9, 0.24, 0.32, darkMetal)
	Dress.box(R, "EastLobbyDoor", 0.95, 1.25, 0.26, 1.35, 2.3, 0.04, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	Dress.sign(R, 0.2, 8.75, 0.3, 1.5, 1.65, nil, {
		{ text = "9", color = rgb(72, 74, 78), sx = 0.72, sy = 0.88, thick = 0.03 },
	}, { lit = false })
	Dress.plate(R, 0.05, "41")

	sideWins({ L }, { 5.2, 8.35 }, INK, GLASS_BLUE, { -0.22, 0.22 })
	sideWins({ B }, { 5.2, 8.35 }, INK, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.42, brick, rgb(84, 62, 54))
end

-- ── 18) 강남8길 42-1: 인향 (3층 noSign 부분 필로티, 연베이지 변색벽돌 + 좌측 청색 유리 계단탑) ──
Gangnam8South["강남8길 42-1"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.2
	local brick: Dress.Look = { color = rgb(190, 166, 132), family = "brick_beige" }
	local stairStone: Dress.Look = { color = rgb(186, 184, 182), family = "granite_panel" }
	local soffitGray: Dress.Look = { color = rgb(104, 100, 98), family = "metal_panel" }

	-- 1층 부분 필로티: 좌측(-h..-3.55) 현관 로비, 중앙·우측 개방 주차(후면 벽돌 코어)
	Dress.box(F, "ParkPad", 1.3, 0.04, -b.D * 0.5, 9.7, 0.08, b.D - 0.1, {
		color = rgb(156, 132, 114),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "LobbyCore", -h, -3.55, 0, 3.4, 0, b.D, stairStone)
	Dress.mass(F, "PilotiBack", -3.55, h, 0, 3.4, b.D - 2.6, b.D, brick)
	Dress.box(F, "PilotiPierR", h - 0.4, 1.7, -0.4, 0.6, 3.4, 0.65, brick, true)
	Dress.box(F, "Fascia1F", 0, 3.35, 0.12, b.W + 0.14, 0.34, 0.24, soffitGray, true)

	-- 좌측 현관문 + '인향' 명패 + 청색 유리 계단탑
	Dress.box(F, "LobbyDoor", -4.9, 1.18, 0.06, 1.85, 2.25, 0.05, {
		color = rgb(38, 72, 102),
		reflect = 0.28,
	})
	Dress.sign(F, -4.9, 2.75, 0.12, 1.35, 0.72, rgb(32, 22, 20), {
		{ text = "인향", color = rgb(236, 226, 206), sx = 0.8, sy = 0.78, thick = 0.02 },
	}, { lit = false })

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, brick)
	Dress.box(F, "StairTowerFrame", -4.9, 6.8, 0.05, 2.7, 6.8, 0.1, stairStone)
	curtainBay(F, -4.9, 6.85, 0.12, 2.15, 6.2, 2, 4, rgb(42, 54, 68), rgb(46, 106, 152), 0.36)

	-- 2~3층 정면 흰 창틀
	leanWin(F, -1.55, 5.2, 2.1, 1.4, WHITE, GLASS_DARK, 0.04, 2)
	leanWin(F, 0.85, 5.2, 0.9, 0.85, WHITE, GLASS_DARK, 0.04, 1)
	leanWin(F, 3.65, 5.2, 2.1, 1.4, WHITE, GLASS_DARK, 0.04, 2)
	leanWin(F, -1.2, 8.35, 2.4, 1.45, WHITE, GLASS_BLUE, 0.04, 2)
	leanWin(F, 2.85, 8.35, 2.4, 1.45, WHITE, GLASS_BLUE, 0.04, 2)
	sideWins({ L, R }, { 5.2, 8.35 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.4, brick, rgb(92, 88, 84))
end

-- ── 19) 강남8길 42: 모네 A (4층 noSign 부분 필로티, 베이지갈색 벽돌 + 좌측 흑석 계단탑 + 우측 붉은 루버) ──
Gangnam8South["강남8길 42"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 13.4
	local brick: Dress.Look = { color = rgb(176, 152, 124), family = "brick_beige" }
	local slate: Dress.Look = { color = rgb(78, 82, 88), family = "slate_stone" }
	local redLouver: Dress.Look = { color = rgb(174, 42, 38), material = METAL }

	-- 1층 부분 필로티: 좌측(-h..-2.8) 흑석 현관 로비, 우측 개방 주차(어두운 인방보)
	Dress.mass(F, "LobbyCore", -h, -2.8, 0, 3.4, 0, b.D, slate)
	Dress.box(F, "ParkPad", 1.9, 0.04, -b.D * 0.5, 9.2, 0.08, b.D - 0.1, {
		color = rgb(168, 166, 162),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "PilotiBack", -2.8, h, 0, 3.4, b.D - 2.6, b.D, brick)
	Dress.box(F, "PilotiPierR", h - 0.45, 1.7, -0.45, 0.72, 3.4, 0.72, brick, true)
	Dress.box(F, "GarageBeam", 1.9, 3.05, 0.06, 9.2, 0.24, 0.24, {
		color = rgb(44, 46, 50),
		material = METAL,
	})

	-- 좌측 '모네 A' 은색 입체문자 캐노피 + 흑석 유리 계단탑
	Dress.box(F, "LobbyDoor", -4.7, 1.2, 0.06, 2.2, 2.3, 0.05, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.sign(F, -4.7, 2.68, 0.22, 3.5, 0.52, rgb(56, 58, 64), {
		{ text = "모네 A", color = rgb(232, 236, 240), sx = 0.68, sy = 0.76, thick = 0.02 },
	}, { lit = false })

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, brick)
	Dress.box(F, "StairTower", -4.7, 8.4, 0.06, 3.8, 10.0, 0.12, slate)
	curtainBay(F, -4.7, 8.4, 0.15, 2.4, 9.2, 2, 6, INK, rgb(58, 86, 98), 0.34)

	-- 2~4층 정면 창호 + 우측 3~4층 붉은 수직 루버 포인트
	for _, lv in { 5.2, 8.4, 11.4 } do
		leanWin(F, -0.35, lv, 1.9, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
		if lv < 7.0 then
			leanWin(F, 3.4, lv, 1.9, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
		else
			leanWin(F, 2.35, lv, 1.5, 1.35, WHITE, GLASS_BLUE, 0.04, 2)
		end
	end
	weldedLouvers(F, "RedLouverBox", 4.95, 9.8, 0.14, 1.75, 5.4, 0.22, 16, redLouver)

	sideWins({ R }, { 5.2, 8.4, 11.4 }, WHITE, GLASS_BLUE, { -0.22, 0.22 })
	sideWins({ L }, { 5.2, 11.4 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.42, brick, rgb(76, 74, 72))
	Dress.plate(F, -2.52, "42")
end

-- ── 20) 강남8길 40: 3층 필로티, 황갈색 벽돌 + 주황 안쪽 로비벽 + 좌측 붉은 루버 포인트 ──
Gangnam8South["강남8길 40"] = function(model: Model)
	local b = openModel(model, { facing = DIR_N })
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W * 0.5, 10.4
	local brick: Dress.Look = { color = rgb(172, 136, 104), family = "brick_beige" }
	local orangeWall: Dress.Look = { color = rgb(208, 134, 60), family = "painted_concrete" }
	local redLouver: Dress.Look = { color = rgb(174, 42, 38), material = METAL }

	-- 1층 개방 필로티 + 우측(서측) 주황빛 안쪽 로비 벽면
	pilotiBase(b, brick, orangeWall, 1, 2.7, rgb(178, 178, 174))
	Dress.box(F, "MidPier", -0.8, 1.7, -0.35, 0.55, 3.4, 0.62, brick, true)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, brick)

	-- 좌측(동측) 모서리 붉은 루버 포인트 + 2~3층 정면 창호
	weldedLouvers(F, "RedLouverE", -h + 1.05, 6.9, 0.14, 1.65, 5.8, 0.22, 16, redLouver)
	for _, lv in { 5.2, 8.4 } do
		leanWin(F, -2.6, lv, 2.0, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
		leanWin(F, 1.5, lv, 2.0, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
		leanWin(F, 5.1, lv, 1.8, 1.4, WHITE, GLASS_BLUE, 0.04, 2)
	end

	-- 서측(R=W, lot_315_15 향함 — 돌출 최소화) & 동·남측 창호
	sideWins({ R }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { -0.3, 0.0, 0.3 })
	sideWins({ L }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { 0 })
	cleanParapet(b, TOP, 0.42, brick, rgb(84, 72, 64))
	Dress.plate(F, h - 2.95, "40")
end

-- ── 21) 강남8길 34: 좋은 이웃 어울림 (3층 회갈 화강석 + 흑석 필로티 + 중앙 청록 계단탑 + 옥상 갈색 파고라 띠) ──
Gangnam8South["강남8길 34"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_N })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(178, 172, 170), family = "granite_panel" }
	local darkStone: Dress.Look = { color = rgb(46, 48, 52), family = "slate_stone" }
	local frameStone: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local roofBrown: Dress.Look = { color = rgb(78, 56, 44), family = "metal_panel" }

	-- 1층 흑색 화강석 필로티(중앙 현관 로비 + 좌우 개방 주차, 폭 7.1m 비례 맞춤)
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D * 0.5, b.W - 0.08, 0.08, b.D - 0.08, {
		color = rgb(142, 142, 138),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 2.3, b.D, darkStone)
	Dress.box(F, "PilotiLint", 0, 3.12, -0.08, b.W, 0.56, 0.36, darkStone, true)
	Dress.box(F, "PierL", -h + 0.3, 1.7, -0.32, 0.52, 3.4, 0.58, darkStone, true)
	Dress.box(F, "PierR", h - 0.3, 1.7, -0.32, 0.52, 3.4, 0.58, darkStone, true)

	-- 중앙 현관 포털 + '좋은 이웃 어울림' 흑석 명패 + 34 번호판
	Dress.mass(F, "CenterLobby", -1.15, 1.15, 0, 3.4, 0.12, b.D - 2.3, darkStone)
	Dress.box(F, "LobbyDoor", -0.1, 1.15, 0.06, 1.3, 2.2, 0.04, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.box(F, "PlaqueRim", 0, 2.86, 0.12, 2.45, 0.88, 0.14, frameStone)
	Dress.sign(F, 0, 2.86, 0.2, 2.22, 0.68, rgb(34, 36, 40), {
		{
			text = "좋은 이웃",
			color = WHITE,
			x = 0.24,
			y = 0.26,
			sx = 0.42,
			sy = 0.26,
			thick = 0.015,
		},
		{
			text = "어울림",
			color = WHITE,
			x = 0.68,
			y = 0.62,
			sx = 0.52,
			sy = 0.52,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.plate(F, 0.96, "34")

	-- 2~3층 회갈 화강석 본체 + 중앙 청록 유리 계단탑(지붕 위로 약간 돌출) + 대칭 창호
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "StairTowerTop", 0, TOP + 0.55, -1.2, 2.0, 1.1, 2.4, stone, true)
	curtainBay(F, 0, 7.1, 0.1, 1.65, 7.3, 2, 5, INK, GLASS_GREEN, 0.36)
	for _, lv in { 5.2, 8.4 } do
		leanWin(F, -h * 0.64, lv, 1.55, 1.35, INK, GLASS_DARK, 0.04, 2)
		leanWin(F, h * 0.64, lv, 1.55, 1.35, INK, GLASS_DARK, 0.04, 2)
	end

	-- 측면·후면 창호(d3_025/yard_044/lot_315_15 초근접 -> 돌출 <= 0.10m 엄수)
	sideWins({ L, R }, { 5.2, 8.4 }, INK, GLASS_DARK, { 0 })

	-- 옥상 평지붕 파라펫 + 특유의 어두운 갈색 파고라 처마 띠(측면 돌출 0.06m 이내)
	cleanParapet(b, TOP, 0.4, stone, rgb(78, 56, 44))
	Dress.box(F, "CrownF", 0, TOP + 0.95, -0.08, b.W + 0.12, 0.22, 0.24, roofBrown)
	Dress.box(B, "CrownB", 0, TOP + 0.95, -0.08, b.W + 0.12, 0.22, 0.24, roofBrown)
	Dress.box(L, "CrownE", 0, TOP + 0.95, -0.08, b.D + 0.12, 0.22, 0.24, roofBrown)
	Dress.box(R, "CrownW", 0, TOP + 0.95, -0.08, b.D + 0.12, 0.22, 0.24, roofBrown)
	for _, sx in { -h + 0.22, h - 0.22 } do
		Dress.box(F, "CrownPost", sx, TOP + 0.68, -0.14, 0.14, 0.56, 0.14, roofBrown)
	end
end

return Gangnam8South
