--!strict
-- 강남14길 상가·모텔·시설 13동 (16·28·34×2·52×2·56·62·65·66×2·76·81).
-- Section J + EXPERT_FACADE.md + #220 업그레이드:
--   * PAIRS 3장(66·76·81) + 네이버 거리뷰 48장 + Level-L 8크롭 실측 대조.
--   * granite_panel 수동 줄눈 0건(d84a1fb 자동 PBR 줄눈), 그늘 석재·스타코 팔레트, 58~76% 대형 간판,
--     자연 유리 톤(Dress glassTone 호환), 모든 Dress.weld look.color 에 순수 Color3 보장,
--     강남14길 16 ServiceBay(Interior/Garages.luau) 및 모든 ShopFloor 통로 100% 보존,
--     Landmark 내부 "Body" / "BalconyRail" 명칭 0건, 구형 관목 0건(MeshTemplates.placeShrub 전용).
-- 근거 파노: DFuepqQzoZ·aUkbN3aKyF·xZonsIN3rr·yYu9y4k1dB·cXLHtI2BJq·EPVd4mQ7gR·a4U0kls-9b·
--   FwxvzuvHTj·DkbEvRsCXN·8Vh2yTxhBN·vbN3CeoljR·a4IdsDXOhO·SIn3x9H34L·ZyBL5Yr19N·H1BvaZocR8·
--   xwyhg0mijO·6YkZTBCyrF·TnXF9A21GP·744SlLGg3L·mIWRDHZg83·Bt31wspCfL·oCJQwE2NQc·mia_Z0C7Ad·
--   zlxBF5lT-T·u9Mb8M-zUC·vrmXM1Bte-·lNmk7o_s65·bfpJnQBxyv·2J-X4GCX21·8jLzQojrgr·lZaIAylA91·
--   DIwzSWXf7W·h38ILhsmmR·IdI66lLZgM·gfSByPoVsL·zuiAo_q71s·rVRjs8y3Pq·m_3rSVwqzB·8A756XW4vF·
--   PXRwM01Dbe·xlB5q_biX6·RVfULeQuxw·zTYbk1SH__·2yrNOjOd1K·hcoN0LIqdl.
-- 전화번호·인물·차량번호·URL·상표 도안·구형 관목은 넣지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(238, 238, 234)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local FABRIC = Enum.Material.Fabric
local GAS_YELLOW = rgb(218, 174, 38)
local PIPE_GRAY = rgb(146, 150, 156)
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

local Gangnam14 = {}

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
	local refPart = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local pilotiFacing: Vector3? = nil
	if not hasMark and refPart and refPart:IsA("BasePart") then
		local bodyBot = (refPart.Position.Y - refPart.Size.Y * 0.5) / SPM
		local dir = fallbackDir or refPart.CFrame.ZVector
		if bodyBot > 1.0 then
			pilotiFacing = dir
		else
			local marker = Instance.new("Part")
			marker.Name = "Storefront_1"
			marker.Anchored = true
			marker.Size = Vector3.new(1, 1, 1)
			local signZ = if refPart.CFrame.ZVector:Dot(dir) >= 0 then 1 else -1
			marker.CFrame = refPart.CFrame * CFrame.new(0, 0, signZ * refPart.Size.Z * 0.5)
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

-- Dress.weld 안전 래퍼(항상 순수 Color3 look.color 만 전달, 2개 이상이면 용접)
local function weldPieces(
	parent: Instance,
	pieces: { BasePart },
	name: string,
	look: Dress.Look,
	solid: boolean?
)
	if #pieces == 0 then
		return
	end
	if #pieces == 1 then
		pieces[1].Name = name
		pieces[1].CanCollide = solid == true
		return
	end
	local u = Dress.weld(pieces, name, look)
	u.CanCollide = solid == true
	u.Parent = parent
end

-- 용접 난간/철제 프레임(BalconyRail 명칭 금지 → JulietRail / GuardRail / RoofSteelFrame 사용)
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	vBase: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	solid: boolean?,
	horizontal: boolean?
)
	local pieces: { BasePart } = {}
	table.insert(pieces, Dress.box(f, "Top", u, vBase + height, w, width, 0.045, 0.045, look))
	table.insert(pieces, Dress.box(f, "Bot", u, vBase + 0.05, w, width, 0.045, 0.045, look))
	if horizontal then
		for _, s in { -1, 1 } do
			table.insert(
				pieces,
				Dress.box(
					f,
					"Post",
					u + s * width / 2,
					vBase + height / 2,
					w,
					0.05,
					height,
					0.05,
					look
				)
			)
		end
		local count = math.max(1, bars)
		for i = 1, count do
			local py = vBase + height * i / (count + 1)
			table.insert(pieces, Dress.box(f, "Bar", u, py, w, width, 0.032, 0.035, look))
		end
	else
		local count = math.max(2, bars)
		for i = 0, count do
			local pu = u - width / 2 + width * i / count
			local bw = if i == 0 or i == count then 0.048 else 0.026
			table.insert(
				pieces,
				Dress.box(f, "Picket", pu, vBase + height / 2, w, bw, height, bw, look)
			)
		end
	end
	weldPieces(f.parent, pieces, name, look, solid)
end

-- 금속판·골판·수직 플루팅용 용접 줄눈(granite_panel 에는 절대 호출하지 않음!)
local function weldedRibs(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	w: number,
	count: number,
	look: Dress.Look,
	horizontal: boolean?
)
	local pieces: { BasePart } = {}
	local n = math.max(2, count)
	if horizontal then
		local span = u1 - u0
		local midU = (u0 + u1) / 2
		for i = 1, n do
			local py = v0 + (v1 - v0) * (i - 0.5) / n
			table.insert(pieces, Dress.box(f, "RibH", midU, py, w, span, 0.032, 0.024, look))
		end
	else
		local hSpan = v1 - v0
		local midV = (v0 + v1) / 2
		for i = 1, n do
			local pu = u0 + (u1 - u0) * (i - 0.5) / n
			table.insert(pieces, Dress.box(f, "RibV", pu, midV, w, 0.032, hSpan, 0.024, look))
		end
	end
	weldPieces(f.parent, pieces, name, look, false)
end

-- 창문 + 석재 창턱 + 창아래 빗물 얼룩 + 선택형 상인방/아치/바로크 페디먼트
local function win(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	h: number,
	opts: {
		frame: Color3?,
		glass: Color3?,
		cols: number?,
		rows: number?,
		wOff: number?,
		sill: Color3?,
		stain: boolean?,
		hood: ("bar" | "arch" | "baroque")?,
		hoodColor: Color3?,
	}?
)
	local o = opts or {}
	local wz = o.wOff or 0.04
	Dress.window(f, u, v, w, h, {
		frame = o.frame or INK,
		glass = o.glass or rgb(72, 98, 114),
		cols = o.cols or 2,
		rows = o.rows or 1,
		w = wz,
	})
	local sillCol = o.sill or rgb(146, 144, 140)
	Dress.box(f, "WinSill", u, v - h / 2 - 0.04, wz + 0.08, w + 0.16, 0.08, 0.18, {
		color = sillCol,
		material = CONCRETE,
	})
	if o.stain ~= false then
		Dress.box(f, "SillStain", u, v - h / 2 - 0.22, wz + 0.008, w + 0.04, 0.26, 0.012, {
			color = rgb(98, 96, 92),
		})
	end
	if o.hood == "bar" then
		local hc = o.hoodColor or INK
		Dress.box(f, "WinLintel", u, v + h / 2 + 0.09, wz + 0.11, w + 0.26, 0.14, 0.22, {
			color = hc,
			material = METAL,
		})
	elseif o.hood == "arch" then
		local hc = o.hoodColor or rgb(156, 152, 146)
		local hl: Dress.Look = { color = hc, family = "stone_light" }
		Dress.box(f, "ArchBase", u, v + h / 2 + 0.08, wz + 0.10, w + 0.28, 0.13, 0.20, hl)
		Dress.box(f, "ArchCrown", u, v + h / 2 + 0.23, wz + 0.11, w * 0.72, 0.17, 0.20, hl)
		Dress.box(f, "ArchKeystone", u, v + h / 2 + 0.34, wz + 0.13, 0.24, 0.20, 0.22, hl)
	elseif o.hood == "baroque" then
		local hc = o.hoodColor or rgb(138, 96, 86)
		local hl: Dress.Look = { color = hc, family = "stone_light" }
		Dress.box(f, "HoodMold", u, v + h / 2 + 0.09, wz + 0.11, w + 0.32, 0.14, 0.22, hl)
		Dress.box(f, "HoodPediment", u, v + h / 2 + 0.24, wz + 0.12, w * 0.68, 0.18, 0.20, hl)
		Dress.box(f, "HoodFinial", u, v + h / 2 + 0.36, wz + 0.13, 0.34, 0.14, 0.20, hl)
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
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.22 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.42)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	local mw = if solid then wz + 0.025 else wz + 0.03
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, mw, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, mw, w, 0.055, 0.06, fl)
end

-- 상가 출입문 주변 디테일(통행 100% 개방: 문틀·손잡이·푸시플레이트·셔터박스·매트)
local function shopDoorTrim(
	f: Dress.Face,
	doorU: number,
	frameCol: Color3,
	matCol: Color3?,
	shutter: boolean?
)
	local fl: Dress.Look = { color = frameCol, material = METAL }
	local steel: Dress.Look = { color = rgb(206, 210, 214), material = METAL }
	for _, s in { -1, 1 } do
		Dress.box(f, "DoorJamb", doorU + s * 0.96, 1.25, 0.14, 0.065, 2.48, 0.11, fl)
	end
	Dress.box(f, "DoorHead", doorU, 2.49, 0.14, 1.98, 0.08, 0.11, fl)
	Dress.box(f, "DoorHandle", doorU + 0.84, 1.12, 0.18, 0.04, 0.48, 0.05, steel)
	Dress.box(f, "DoorPush", doorU + 0.84, 1.12, 0.14, 0.09, 0.28, 0.015, steel)
	if shutter ~= false then
		Dress.box(f, "ShutterBox", doorU, 2.66, 0.18, 2.04, 0.22, 0.18, {
			color = rgb(58, 62, 68),
			material = METAL,
		})
	end
	local mat = Dress.box(f, "DoorMat", doorU, 0.02, 0.42, 1.25, 0.024, 0.56, {
		color = matCol or rgb(46, 48, 52),
		material = FABRIC,
	})
	mat.CastShadow = false
end

-- 비통행 로비/계단실/후면 출입문(문틀 뒤 + 유리문 앞, 손잡이·중간선대·키패드·매트)
local function richDoor(
	f: Dress.Face,
	u: number,
	w: number,
	h: number,
	frameCol: Color3,
	glassCol: Color3,
	wOff: number?,
	matCol: Color3?
)
	local wz = wOff or 0.14
	local fl: Dress.Look = { color = frameCol, material = METAL }
	Dress.box(f, "EntryFrame", u, h / 2, wz, w + 0.12, h + 0.08, 0.04, fl)
	Dress.box(f, "EntryDoor", u, h / 2, wz + 0.025, w - 0.04, h - 0.04, 0.03, {
		color = glassCol,
		reflect = 0.22,
	})
	if w >= 1.25 then
		Dress.box(f, "EntryStile", u, h / 2, wz + 0.035, 0.05, h - 0.04, 0.035, fl)
	end
	Dress.box(f, "EntryHandle", u + w * 0.24, 1.08, wz + 0.055, 0.04, 0.46, 0.04, {
		color = rgb(206, 210, 214),
		material = METAL,
	})
	Dress.box(f, "EntryKeypad", u - w / 2 - 0.16, 1.28, wz + 0.02, 0.12, 0.20, 0.04, fl)
	local mat = Dress.box(f, "EntryMat", u, 0.02, wz + 0.34, math.min(w, 1.25), 0.024, 0.52, {
		color = matCol or rgb(44, 46, 50),
		material = FABRIC,
	})
	mat.CastShadow = false
end

-- 간판 상단 투광등 암
local function signLamps(
	f: Dress.Face,
	u: number,
	vTop: number,
	w: number,
	span: number,
	count: number
)
	local darkM: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	for i = 1, count do
		local lu = u - span / 2 + span * (i - 0.5) / count
		Dress.box(f, "SignLampArm", lu, vTop + 0.08, w + 0.18, 0.04, 0.04, 0.40, darkM)
		Dress.box(f, "SignLampHead", lu, vTop + 0.04, w + 0.36, 0.16, 0.08, 0.12, darkM)
	end
end

-- 실외기 + L브래킷 + 팬 그릴 + 냉매 호스
local function addACUnit(f: Dress.Face, u: number, v: number, wOff: number?, bracket: boolean?)
	local wz = wOff or 0.04
	local bodyL: Dress.Look = { color = rgb(206, 206, 200), material = METAL }
	local steel: Dress.Look = { color = rgb(86, 90, 96), material = METAL }
	if bracket ~= false then
		for _, s in { -0.28, 0.28 } do
			Dress.box(f, "ACBracket", u + s, v - 0.34, wz + 0.18, 0.05, 0.05, 0.38, steel)
			Dress.box(f, "ACWallBar", u + s, v - 0.50, wz + 0.03, 0.05, 0.34, 0.05, steel)
		end
	end
	Dress.box(f, "ACUnit", u, v, wz + 0.20, 0.80, 0.62, 0.34, bodyL)
	Dress.box(f, "ACFan", u - 0.12, v, wz + 0.38, 0.40, 0.40, 0.02, {
		color = rgb(44, 46, 50),
		material = METAL,
	})
	Dress.box(f, "ACHose", u + 0.44, v - 0.16, wz + 0.06, 0.06, 0.58, 0.06, {
		color = rgb(52, 54, 58),
	})
end

-- 수직 우수관(Cylinder 길이 = Size.X!) + 상부 호퍼 + 고정 클램프 + 하부 엘보
local function addDownpipe(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	color: Color3?,
	wOff: number?
)
	local len = v1 - v0
	if len < 0.5 then
		return
	end
	local wz = (wOff or 0.04) + 0.05
	local pl: Dress.Look = { color = color or PIPE_GRAY, material = METAL }
	local pipe = Dress.box(f, "Downpipe", u, (v0 + v1) / 2, wz, len, 0.09, 0.09, pl)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "PipeHopper", u, v1 - 0.12, wz + 0.02, 0.18, 0.18, 0.16, pl)
	for _, k in { 0.22, 0.55, 0.85 } do
		Dress.box(f, "PipeClamp", u, v0 + len * k, wz - 0.02, 0.13, 0.04, 0.11, {
			color = INK,
			material = METAL,
		})
	end
	Dress.box(f, "PipeElbow", u, v0 + 0.12, wz + 0.08, 0.10, 0.12, 0.18, pl)
end

-- 도시가스 배관 + 보호대 + 가스·전기 계량기 + 통신 단자함
local function addUtilityStack(f: Dress.Face, u: number, v0: number, v1: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.05
	local yel: Dress.Look = { color = GAS_YELLOW, material = METAL }
	local boxL: Dress.Look = { color = rgb(178, 182, 186), material = METAL }
	Dress.box(f, "GasPipe", u, (v0 + v1) / 2, wz, 0.055, v1 - v0, 0.055, yel)
	Dress.box(f, "GasGuard", u, v0 + 0.65, wz + 0.02, 0.12, 1.30, 0.10, yel)
	Dress.box(f, "GasMeter", u + 0.22, v0 + 1.50, wz + 0.06, 0.28, 0.34, 0.18, boxL)
	Dress.box(f, "ElectricMeter", u + 0.56, v0 + 1.60, wz + 0.04, 0.34, 0.44, 0.16, {
		color = rgb(196, 198, 194),
		material = METAL,
	})
	Dress.box(f, "CableBox", u + 0.56, v0 + 2.12, wz + 0.04, 0.26, 0.28, 0.12, {
		color = rgb(158, 162, 168),
		material = METAL,
	})
end

local function addVentCap(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.06
	Dress.box(f, "VentCap", u, v, wz, 0.24, 0.22, 0.14, {
		color = rgb(184, 188, 194),
		material = METAL,
		reflect = 0.20,
	})
end

local function addCCTV(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.14
	Dress.box(f, "CCTVArm", u, v, wz - 0.08, 0.05, 0.05, 0.22, { color = INK, material = METAL })
	Dress.box(f, "CCTVUnit", u, v - 0.02, wz + 0.06, 0.12, 0.12, 0.26, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(f, "CCTVLens", u, v - 0.02, wz + 0.20, 0.08, 0.08, 0.03, { color = INK })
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
			if #plain > 0 and not string.find(plain, "[\128-\255]") then
				desc.FontFace =
					Font.new(FONT_LATIN_BOLD, Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal)
			end
		end
	end
end

-- 접지된 입간판(바닥 v=0 에 받침대 접지)
local function standingSign(
	f: Dress.Face,
	u: number,
	wOff: number,
	su: number,
	sv: number,
	boardCol: Color3,
	frameCol: Color3,
	labels: { Dress.Label }
): Part
	Dress.box(f, "StandBase", u, 0.05, wOff, su + 0.12, 0.10, 0.34, {
		color = frameCol,
		material = METAL,
	}, true)
	Dress.box(f, "StandFrame", u, 0.10 + sv / 2, wOff, su + 0.06, sv + 0.06, 0.10, {
		color = frameCol,
		material = METAL,
	}, true)
	return Dress.sign(f, u, 0.10 + sv / 2, wOff + 0.06, su, sv, boardCol, labels, { lit = false })
end

-- 접지된 주황색 라바콘
local function roadCone(f: Dress.Face, u: number, wOff: number)
	Dress.box(f, "ConeBase", u, 0.025, wOff, 0.34, 0.05, 0.34, { color = rgb(36, 38, 42) })
	local cone = Dress.box(f, "ConeBody", u, 0.34, wOff, 0.58, 0.24, 0.24, {
		color = rgb(224, 78, 34),
	})
	cone.Shape = Enum.PartType.Cylinder
	cone.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "ConeBand", u, 0.36, wOff, 0.26, 0.10, 0.26, { color = WHITE })
end

-- PBR 관목/화분(MeshTemplates.placeShrub 전용, 구형 0건)
local function placeShrubFace(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	sizeM: Vector3,
	col: Color3,
	kind: MeshTemplates.ShrubKind
)
	local posM = (f.cf * CFrame.new(V(u, vBase, w) * SPM)).Position / SPM
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = sizeM,
		yawRad = 0,
		color = col,
		kind = kind,
		role = "Gangnam14Shrub",
		name = "PlanterShrub",
		canCollide = false,
		castShadow = sizeM.Y > 0.45,
	})
end

local function addPotPlant(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	potCol: Color3,
	potH: number,
	folH: number,
	kind: MeshTemplates.ShrubKind
)
	local potW = math.max(0.28, potH * 0.88)
	Dress.box(f, "Pot", u, vBase + potH / 2, w, potW, potH, potW, {
		color = potCol,
		material = CONCRETE,
	})
	placeShrubFace(
		f,
		u,
		vBase + potH - 0.03,
		w,
		V(potW * 1.15, folH, potW * 1.15),
		rgb(66, 98, 52),
		kind
	)
end

-- 사유지 앞마당 전용 수목(유효 템플릿 Tree_Deciduous / Tree_Deciduous__2 만 사용, 도로 가로수 미접촉)
local function placeCourtyardTree(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	kind: string,
	heightM: number,
	yawRad: number
)
	if not MeshTemplates.has(kind) then
		return
	end
	local posM = (f.cf * CFrame.new(V(u, vBase, w) * SPM)).Position / SPM
	MeshTemplates.place(kind, f.parent, {
		positionM = posM,
		targetHeightM = heightM,
		yawRad = yawRad,
		role = "Gangnam14YardTree",
		canCollide = false,
		castShadow = true,
	})
end

-- 옥상 계단탑 + 물탱크(Cylinder Size.X = tankH!) + 환기구
local function addRoofGear(
	b: Dress.Building,
	top: number,
	wallLook: Dress.Look,
	capCol: Color3,
	opts: { stairU: number?, stairD: number?, tankU: number?, tankD: number? }?
)
	local o = opts or {}
	local F = b.front
	local su = o.stairU or (-b.W * 0.25)
	local sd = o.stairD or (b.D * 0.62)
	local sw, sh, sdep = 3.2, 2.35, 3.0
	Dress.box(F, "StairHead", su, top + sh / 2, -sd, sw, sh, sdep, wallLook, true)
	Dress.box(F, "StairHeadCap", su, top + sh + 0.06, -sd, sw + 0.18, 0.12, sdep + 0.18, {
		color = capCol,
		material = METAL,
	})
	Dress.box(F, "StairHeadDoor", su, top + 1.05, -sd + sdep / 2 + 0.02, 0.95, 2.02, 0.04, {
		color = rgb(118, 122, 128),
		material = METAL,
	})

	local tu = o.tankU or (b.W * 0.24)
	local td = o.tankD or (b.D * 0.64)
	local steel: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
	Dress.box(F, "TankBase", tu, top + 0.28, -td, 1.55, 0.56, 1.55, steel, true)
	local tankH, tankD = 1.65, 1.48
	local tank = Dress.box(F, "WaterTank", tu, top + 0.56 + tankH / 2, -td, tankH, tankD, tankD, {
		color = rgb(198, 202, 206),
		material = METAL,
		reflect = 0.22,
	}, true)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(F, "RoofVent", (su + tu) * 0.5, top + 0.36, -sd, 0.56, 0.72, 0.56, steel)
end

-- 1층 실내(ShopFloor) 유무에 따라 실내 보존 또는 통 몸통을 자동 선택한다.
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

-- 비중첩 개구부로 1층 정면 벽과 유리창을 채운다(FillerE 위는 불투명 유리).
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

local function addrPlate(f: Dress.Face, u: number, text: string, wallW: number?)
	local wz = (wallW or 0) + 0.05
	Dress.sign(
		f,
		u,
		1.9,
		wz,
		0.3,
		0.3,
		rgb(28, 58, 104),
		{ { text = text, color = rgb(246, 246, 246) } },
		{ lit = false }
	)
end

-- 모텔 1층 드라이브인 주차장 입구(상단 헤더 + 측면 기둥 + 용접 수직 줄무늬 가림막, 벽면 wallW 기준 밀착)
local function garageCurtain(
	f: Dress.Face,
	u: number,
	w: number,
	h: number,
	stripeA: Color3,
	stripeB: Color3,
	openDoorU: number?,
	wallW: number?
)
	local wz = wallW or 0
	local blockedByDoor = openDoorU ~= nil
		and math.abs((openDoorU :: number) - u) < (w * 0.5 + 1.05)
	if not blockedByDoor then
		Dress.box(f, "GarageVoid", u, h / 2, wz + 0.025, w, h, 0.04, { color = rgb(16, 18, 22) })
	end
	local steel: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	Dress.box(f, "GarageHeader", u, h + 0.06, wz + 0.06, w + 0.18, 0.14, 0.12, steel)
	for _, s in { -1, 1 } do
		Dress.box(f, "GarageJamb", u + s * (w / 2 + 0.06), h / 2, wz + 0.05, 0.12, h, 0.10, steel)
	end
	local stripH = if blockedByDoor then 0.42 else 1.48
	local stripY = h - stripH * 0.5
	local strips = math.max(6, math.floor(w / 0.38))
	local sw = w / strips
	local piecesA: { BasePart } = {}
	local piecesB: { BasePart } = {}
	for i = 0, strips - 1 do
		local pu = u - w / 2 + (i + 0.5) * sw
		local list = if i % 2 == 0 then piecesA else piecesB
		table.insert(
			list,
			Dress.box(f, "Strip", pu, stripY, wz + 0.065, sw * 0.86, stripH, 0.03, {
				color = if i % 2 == 0 then stripeA else stripeB,
			})
		)
	end
	weldPieces(f.parent, piecesA, "GarageCurtainA", { color = stripeA }, false)
	weldPieces(f.parent, piecesB, "GarageCurtainB", { color = stripeB }, false)
end

-- 동일 이름 형제 모델을 빠짐없이 찾아 처리하는 헬퍼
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
-- 1. 강남14길 16 (vw-020-000001): 서측(충효로) 2층 '공임 우진모터스' 정비공장 + 동측(강남14길) 1층 차콜 금속패널 작업동.
-- Garages.luau 가 Wf 의 ServiceBay 파트를 찾아 실제 정비 베이 실내를 뚫어 주므로 ServiceBay + 뒤쪽 고체 벽을 엄격 보존!
-- 근거: DFuepqQzoZ:265 · aUkbN3aKyF:295 · cXLHtI2BJq:70 · yYu9y4k1dB:78 · EPVd4mQ7gR:75 · a4U0kls-9b:65
-- ============================================================================
Gangnam14["강남14길 16"] = function(model: Model)
	local annexDark: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local annexRib: Dress.Look = { color = rgb(36, 40, 46), material = METAL }
	local mainCream: Dress.Look = { color = rgb(186, 184, 178), family = "stucco_cream" }
	local plinthGrey: Dress.Look = { color = rgb(92, 94, 98), family = "concrete_warm" }
	local roofMetal: Dress.Look = { color = rgb(58, 62, 68), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, -2.2, 3.6, annexDark)
	if not b then
		return
	end
	local F = b.front -- 동측(강남14길, W=12.1, +u=N)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(충효로, W=12.1, +u=S)
	local Sf = faceToward(b, V(0, 0, 1)) -- 남측(마당면, D=20.6, +u=E)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북측(D=20.6, +u=W)
	local h = b.W / 2
	local splitD = math.min(6.4, b.D * 0.34)
	local mainTop = 7.4

	-- 서측 2층 본동 + 지붕 마감
	Dress.mass(F, "MainShopUpper", -h, h, 3.6, mainTop, splitD, b.D, mainCream)
	Dress.box(
		F,
		"MainRoofCap",
		0,
		mainTop + 0.14,
		-(splitD + b.D) / 2,
		b.W + 0.22,
		0.28,
		b.D - splitD + 0.22,
		roofMetal,
		true
	)
	Dress.box(
		F,
		"AnnexRoofCap",
		0,
		3.72,
		-splitD / 2,
		b.W + 0.18,
		0.16,
		splitD + 0.18,
		roofMetal,
		true
	)
	Dress.box(F, "AnnexFascia", 0, 3.55, 0.12, b.W + 0.14, 0.24, 0.18, {
		color = rgb(36, 38, 44),
		material = METAL,
	})

	-- 동측(강남14길) 1층 차콜 금속패널 작업동: 수직 골판 리브 + 창/출입문 + 실외기·배수관·계량기
	if hasShop then
		frontShopWall(
			F,
			h,
			3.6,
			true,
			r0,
			r1,
			door,
			-h + 0.6,
			h - 0.6,
			1.15,
			2.25,
			annexDark,
			WHITE,
			rgb(66, 86, 100)
		)
		shopDoorTrim(F, door, rgb(64, 68, 74))
	else
		weldedRibs(F, "AnnexRibsF", -h + 0.2, h - 0.2, 0.35, 3.4, 0.025, 18, annexRib, false)
		for _, wu in { -2.6, 2.2 } do
			win(F, wu, 1.72, 1.48, 1.06, { frame = WHITE, glass = rgb(66, 86, 100), cols = 2 })
		end
	end
	if not hasShop then
		Dress.box(F, "BasePlinthF", 0, 0.16, 0.08, b.W + 0.06, 0.32, 0.12, plinthGrey)
	end
	local fw16 = if hasShop then 0.14 else 0
	addACUnit(F, h - 1.15, 0.56, fw16 + 0.02, false)
	addDownpipe(F, -h + 0.25, 0.08, 3.55, INK, fw16 + 0.02)
	addVentCap(F, 0.0, 2.85, fw16 + 0.02)
	addCCTV(F, h - 0.45, 3.15, fw16 + 0.02)
	addrPlate(F, -h + 0.65, "16", fw16)

	-- 서측(충효로 면) '공임 우진모터스': ServiceBay 보존 + 우측 사무실 창 + 대형 간판 + 상부 '우진 Motors' + 침엽수
	local wh = Wf.width / 2
	Dress.wall(Wf, "WestCream1F", -wh, wh, 0, 3.6, 0.14, mainCream)
	-- Garages.luau 가 자동으로 뚫고 정비 베이 실내를 만드는 핵심 파트(축정렬 Part, 이름 ServiceBay 유지!)
	Dress.box(Wf, "ServiceBay", -wh * 0.22, 1.52, 0.16, 4.4, 2.96, 0.08, {
		color = rgb(44, 48, 54),
		material = METAL,
	})
	-- ServiceBay 우측 끝(+0.87)과 +0.23m 이격한 우측 하부 기단
	Dress.box(Wf, "WestPlinthR", 3.55, 0.34, 0.12, 4.9, 0.68, 0.16, plinthGrey)
	win(Wf, wh * 0.52, 1.78, 2.9, 1.66, {
		frame = INK,
		glass = rgb(70, 92, 108),
		cols = 2,
		wOff = 0.16,
	})
	-- 대형 2층 간판 케이스 + '공임 우진모터스' (전화번호·자동차 브랜드 로고 제외!)
	Dress.box(Wf, "MainSignCase", 0, 5.28, 0.16, Wf.width - 0.6, 2.22, 0.16, {
		color = rgb(92, 96, 102),
		material = METAL,
	})
	local s16Main = Dress.sign(Wf, 0, 5.28, 0.26, Wf.width - 0.85, 2.04, rgb(218, 218, 214), {
		{ text = "공임", color = INK, x = 0.23, y = 0.52, sx = 0.40, sy = 0.78, thick = 0.04 },
		{
			text = "우진모터스",
			color = INK,
			x = 0.72,
			y = 0.52,
			sx = 0.48,
			sy = 0.62,
			thick = 0.03,
		},
	})
	fitSignCanvas(s16Main, 112)
	signLamps(Wf, 0, 6.40, 0.24, Wf.width - 2.4, 4)
	-- 상단 옥상 돌출 간판 '우진 Motors' (yYu9y4k1dB:78 실측)
	Dress.box(Wf, "TopSignPanel", wh * 0.26, mainTop + 0.64, 0.08, 5.4, 0.96, 0.16, {
		color = rgb(214, 214, 210),
		material = METAL,
	})
	local s16Top = Dress.sign(Wf, wh * 0.26, mainTop + 0.64, 0.18, 5.1, 0.78, nil, {
		{ text = "우진  Motors", color = rgb(40, 44, 50), sy = 0.76, thick = 0.03 },
	})
	fitSignCanvas(s16Top, 108)
	-- 우측 화단 소형 측백나무(ServiceBay 앞 비움, 구형 0건)
	for _, pu in { 1.8, 3.3, 4.8 } do
		placeShrubFace(Wf, pu, 0.02, 0.55, V(0.85, 1.35, 0.85), rgb(52, 86, 44), "pine_dwarf")
	end

	-- 남측(Sf, 마당면, +u=E: -10.3..+3.9 본동, +3.9..+10.3 동측 차콜 작업동)
	local sh = Sf.width / 2
	local splitSE = sh - splitD
	Dress.wall(Sf, "SouthCream1F", -sh, splitSE, 0, 3.6, 0.12, mainCream)
	Dress.box(Sf, "YardShutter", -3.4, 1.48, 0.14, 3.6, 2.86, 0.08, {
		color = rgb(138, 142, 148),
		family = "metal_panel",
	})
	Dress.box(Sf, "YardCanopy", -3.4, 3.04, 0.58, 4.1, 0.14, 0.96, {
		color = rgb(58, 62, 68),
		material = METAL,
	})
	for _, wu in { -7.2, -2.6, 1.4 } do
		win(Sf, wu, 5.45, 1.85, 1.28, { frame = INK, glass = rgb(72, 94, 108), cols = 2 })
	end
	local sideW16 = if hasShop then 0.12 else 0
	weldedRibs(
		Sf,
		"AnnexRibsS",
		splitSE + 0.2,
		sh - 0.2,
		0.35,
		3.4,
		sideW16 + 0.025,
		10,
		annexRib,
		false
	)
	richDoor(Sf, splitSE + 2.2, 1.05, 2.12, INK, rgb(64, 82, 96), sideW16 + 0.03)
	win(Sf, sh - 1.6, 1.72, 1.35, 1.02, {
		frame = WHITE,
		glass = rgb(66, 86, 100),
		cols = 2,
		wOff = sideW16 + 0.04,
	})
	addUtilityStack(Sf, -sh + 0.8, 0.08, 5.2, sideW16 + 0.04)
	addDownpipe(Sf, splitSE - 0.25, 0.08, mainTop - 0.1, PIPE_GRAY, sideW16 + 0.04)
	-- 남측 마당 콘크리트 진입 포장(lot_478_n220 공터와 이격) + 정비 작업장 옆 스페어 타이어 2단(aUkbN3aKyF:295 실측, ServiceBay 완전 비움)
	Dress.box(Sf, "YardConcretePad", 1.2, 0.02, 0.48, 11.2, 0.08, 0.96, {
		color = rgb(148, 146, 142),
		family = "concrete_warm",
	})
	for tIdx = 0, 1 do
		local tire = Dress.box(
			Sf,
			"YardTire" .. (tIdx + 1),
			splitSE + 3.45,
			0.17 + tIdx * 0.22,
			0.56,
			0.22,
			0.62,
			0.62,
			{ color = rgb(32, 34, 36) }
		)
		tire.Shape = Enum.PartType.Cylinder
		tire.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 북측(Nf, +u=W: -10.3..-3.9 동측 작업동, -3.9..+10.3 서측 본동)
	local nh = Nf.width / 2
	local splitNW = -nh + splitD
	Dress.wall(Nf, "NorthCream1F", splitNW, nh, 0, 3.6, 0.12, mainCream)
	weldedRibs(
		Nf,
		"AnnexRibsN",
		-nh + 0.2,
		splitNW - 0.2,
		0.35,
		3.4,
		sideW16 + 0.025,
		10,
		annexRib,
		false
	)
	for _, wu in { -0.8, 3.4, 7.6 } do
		win(Nf, wu, 5.45, 1.75, 1.25, { frame = INK, glass = rgb(72, 94, 108), cols = 2 })
	end
	addDownpipe(Nf, nh - 0.35, 0.08, mainTop - 0.1, PIPE_GRAY, 0.06)
	addRoofGear(b, mainTop, mainCream, rgb(58, 62, 68), {
		stairU = -2.8,
		stairD = b.D - 4.2,
		tankU = 2.8,
		tankD = b.D - 4.4,
	})
end

-- ============================================================================
-- 2. 강남14길 28 (vw-021-000001): 3층 '갤럭시모텔 (1실 1주차 무인텔)'.
-- 1층 흑색 연마 화강석(수동 줄눈 0) + 드라이브인 + 객실 쇼케이스 라이트박스 3개 + 상층 굵은 검정 인방/창턱 +
-- 남측 3줄 차콜 수직띠(34 공터 너머 전면 노출) + 서측(충효로) 은색 X자 브레이싱 철골 타워!
-- 근거: FwxvzuvHTj:265 · DkbEvRsCXN:250 · a4IdsDXOhO:295 · 8Vh2yTxhBN:95 · xwyhg0mijO:10 · H1BvaZocR8:340
-- ============================================================================
Gangnam14["강남14길 28"] = function(model: Model)
	local blackBase: Dress.Look =
		{ color = rgb(32, 34, 38), family = "granite_panel", reflect = 0.08 }
	local lightWall: Dress.Look = { color = rgb(198, 200, 198), family = "stucco_cream" }
	local charPanel: Dress.Look = { color = rgb(48, 52, 58), family = "metal_panel" }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.4, blackBase)
	if not b then
		return
	end
	local F = b.front -- 동측(강남14길, W=22.6, +u=N)
	local Sf = faceToward(b, V(0, 0, 1)) -- 남측(공터 노출면, D=26.2, +u=E)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(충효로, W=22.6, +u=S)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북측(D=26.2, +u=W)
	local h, TOP = b.W / 2, 10.4

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, lightWall)
	Dress.parapet(b, TOP, 0.48, charPanel, rgb(34, 36, 40))

	-- 동측(강남14길) 1층: 흑색 화강석 + 드라이브인('1실 1주차 무인텔') + '모텔 출입구' + 객실 라이트박스 3개
	if hasShop then
		frontShopWall(
			F,
			h,
			3.4,
			true,
			r0,
			r1,
			door,
			-h + 0.8,
			h - 0.8,
			0.18,
			2.42,
			blackBase,
			INK,
			rgb(52, 64, 74)
		)
		shopDoorTrim(F, door, rgb(124, 48, 54), rgb(82, 34, 38), false)
	end
	local fw28 = if hasShop then 0.14 else 0
	garageCurtain(
		F,
		-0.6,
		5.4,
		2.56,
		rgb(34, 36, 42),
		rgb(58, 62, 70),
		if hasShop then door else nil,
		fw28
	)
	local s28Drive = Dress.sign(F, -0.6, 3.00, fw28 + 0.055, 5.8, 0.58, rgb(22, 24, 28), {
		{ text = "1실 1주차 무인텔", color = rgb(148, 206, 250), sy = 0.72, thick = 0.025 },
	})
	fitSignCanvas(s28Drive, 108)
	local s28Entry = Dress.sign(F, 3.4, 3.00, fw28 + 0.055, 2.5, 0.56, rgb(92, 44, 52), {
		{ text = "모텔 출입구", color = WHITE, sy = 0.68, thick = 0.02 },
	})
	fitSignCanvas(s28Entry, 108)
	local s28Name = Dress.sign(F, 2.55, 1.92, fw28 + 0.03, 1.75, 0.48, nil, {
		{ text = "갤럭시", color = rgb(212, 178, 124), sy = 0.76, thick = 0.025 },
	})
	fitSignCanvas(s28Name, 108)
	-- 1층 발광 객실 쇼케이스 라이트박스 3개(박스당 단일 발광 패널로 12→3파트 절감!)
	local boxCols = { rgb(66, 88, 138), rgb(134, 68, 112), rgb(78, 116, 136) }
	for bIdx, bu in { -7.4, -4.6, 6.8 } do
		if hasShop and math.abs(bu - door) < 2.15 then
			continue
		end
		Dress.box(F, "ShowcaseFrame", bu, 1.38, fw28 + 0.03, 2.08, 1.34, 0.06, {
			color = INK,
			material = METAL,
		})
		Dress.box(F, "ShowcaseTile", bu, 1.38, fw28 + 0.065, 1.88, 1.14, 0.015, {
			color = boxCols[bIdx],
			material = Enum.Material.Neon,
		})
	end
	addCCTV(F, -3.5, 3.12, fw28 + 0.02)
	addDownpipe(F, -h + 0.25, 0.08, TOP - 0.1, INK, 0.08)
	addDownpipe(F, h - 0.25, 0.08, TOP - 0.1, INK, 0.08)

	-- 동측 2~3층: 굵은 검정 상인방·창턱 창 5열 + 양측 수직 유리 계단슬롯 + 코너 2줄 검정 수평 띠
	for _, v in { 5.45, 8.65 } do
		for _, wu in { -7.0, -3.5, 0.2, 3.9, 7.2 } do
			win(F, wu, v, 1.42, 1.24, {
				frame = INK,
				glass = rgb(70, 96, 112),
				cols = 2,
				sill = rgb(54, 58, 64),
				hood = "bar",
				hoodColor = rgb(44, 48, 54),
			})
		end
	end
	for _, su in { -9.4, 9.4 } do
		Dress.box(F, "AccentCol", su, 6.9, 0.09, 1.42, 6.9, 0.14, charPanel)
		Dress.box(F, "StairGlass", su, 6.9, 0.18, 0.78, 6.5, 0.04, {
			color = rgb(74, 104, 124),
			reflect = 0.24,
		})
		for _, tv in { 4.8, 6.9, 9.0 } do
			Dress.box(F, "StairTransom", su, tv, 0.20, 0.84, 0.12, 0.06, {
				color = INK,
				material = METAL,
			})
		end
	end
	for _, s in { -1, 1 } do
		for _, av in { 6.75, 9.65 } do
			Dress.box(F, "CornerStripe", s * (h - 0.48), av, 0.12, 0.82, 0.12, 0.06, {
				color = INK,
				material = METAL,
			})
		end
	end

	-- 남측(Sf, 34 공터 너머 전면 노출 — xwyhg0mijO:10 실측!): 3줄 차콜 수직띠 + 5열 창 + 옥상 '갤럭시모텔'
	local sh = Sf.width / 2
	Dress.wall(Sf, "SouthPlinth1F", -sh, sh, 0, 3.4, 0.12, blackBase)
	Dress.box(Sf, "SouthCurb", 0, 0.16, 0.16, Sf.width, 0.32, 0.18, {
		color = rgb(134, 134, 130),
		family = "concrete_warm",
	})
	for _, cu in { -sh * 0.56, 0, sh * 0.56 } do
		Dress.box(Sf, "SouthBand", cu, 6.9, 0.08, 2.75, 6.9, 0.12, charPanel)
	end
	for _, v in { 5.45, 8.65 } do
		for _, wu in { -sh * 0.78, -sh * 0.56, -sh * 0.28, 0, sh * 0.28, sh * 0.56, sh * 0.78 } do
			win(Sf, wu, v, 1.38, 1.24, {
				frame = INK,
				glass = rgb(70, 96, 112),
				cols = 2,
				sill = rgb(54, 58, 64),
				hood = "bar",
				hoodColor = rgb(44, 48, 54),
			})
		end
	end
	for _, lu in { -8.5, -2.5, 4.5, 9.5 } do
		Dress.box(Sf, "BaseLouvre", lu, 1.45, 0.16, 1.15, 0.65, 0.06, {
			color = rgb(58, 62, 68),
			material = METAL,
		})
	end
	for _, s in { -1, 1 } do
		for _, av in { 6.75, 9.65 } do
			Dress.box(Sf, "CornerStripeS", s * (sh - 0.52), av, 0.12, 0.88, 0.12, 0.06, {
				color = INK,
				material = METAL,
			})
		end
	end
	-- 옥상 '갤럭시모텔' 간판 + 지지대
	for _, pu in { -3.4, 0, 3.4 } do
		Dress.box(Sf, "RoofSignPost", pu, TOP + 0.55, 0.02, 0.10, 1.10, 0.10, {
			color = INK,
			material = METAL,
		})
	end
	local s28Roof = Dress.sign(Sf, 0, TOP + 1.08, 0.10, 8.2, 1.16, rgb(38, 40, 46), {
		{ text = "갤럭시모텔", color = WHITE, sy = 0.76, thick = 0.03 },
	})
	fitSignCanvas(s28Roof, 116)

	-- 서측(Wf, 충효로 면 — 8Vh2yTxhBN:95 실측!): 우측 블랙 타워 + 은색 대각선 X자 브레이싱!
	local wh = Wf.width / 2
	Dress.wall(Wf, "WestPlinth1F", -wh, wh, 0, 3.4, 0.12, blackBase)
	Dress.box(Wf, "WestRetainWall", 0, 0.44, 0.34, Wf.width, 0.88, 0.24, {
		color = rgb(168, 166, 160),
		family = "concrete_warm",
	}, true)
	local towerU, towerW = wh * 0.42, 5.6
	Dress.box(Wf, "WestFeature", towerU, 6.9, 0.10, towerW, 6.9, 0.14, charPanel)
	-- 실측 X자 대각선 은색 금속 바(2단 X 브레이싱)
	local xLook: Dress.Look = { color = rgb(172, 174, 172), material = METAL }
	for _, xv in { 5.2, 8.5 } do
		for _, s in { -1, 1 } do
			local bar = Dress.box(Wf, "WestXBrace", towerU, xv, 0.20, 5.6, 0.11, 0.06, xLook)
			bar.CFrame *= CFrame.Angles(0, 0, s * math.rad(34))
		end
	end
	for _, v in { 5.45, 8.65 } do
		for _, wu in { -wh * 0.68, -wh * 0.28 } do
			win(Wf, wu, v, 1.48, 1.24, {
				frame = INK,
				glass = rgb(70, 96, 112),
				cols = 2,
				sill = rgb(54, 58, 64),
				hood = "bar",
				hoodColor = rgb(44, 48, 54),
			})
		end
	end
	for _, av in { 6.75, 9.65 } do
		Dress.box(Wf, "CornerStripeW", -wh + 0.52, av, 0.12, 0.88, 0.12, 0.06, {
			color = INK,
			material = METAL,
		})
	end
	-- 사유지 옹벽(WestRetainWall) 위·안쪽 식재만 배치(충효로 보도/연석 생울타리 미접촉)
	for _, hu in { -7.5, -4.5, -1.5, 2.0, 5.5, 8.5 } do
		placeShrubFace(Wf, hu, 0.86, 0.30, V(1.3, 0.56, 0.42), rgb(56, 88, 46), "boxwood")
	end

	-- 북측(Nf) + 옥상 설비
	for _, v in { 5.45, 8.65 } do
		for _, wu in { -8.2, -3.2, 2.2, 7.2 } do
			win(Nf, wu, v, 1.45, 1.24, {
				frame = INK,
				glass = rgb(70, 96, 112),
				cols = 2,
				sill = rgb(54, 58, 64),
				hood = "bar",
			})
		end
	end
	addUtilityStack(Nf, 9.6, 0.08, 6.2, 0.08)
	addDownpipe(Nf, -10.8, 0.08, TOP - 0.1, INK, 0.08)
	addRoofGear(b, TOP, lightWall, rgb(36, 38, 42), { stairU = -6.2, tankU = 5.4 })
	addrPlate(F, -h + 0.65, "28", fw28)
end

-- ============================================================================
-- 3+4. 강남14길 34 (중복 2동: vw-022-000002 북측 + vw-023-000003 남측).
-- 철거된 풀·자갈 나대지 + 북서쪽 다크그레이 골판 창고 컨테이너 1동 + 북측 옹벽 + 전기 단자대.
-- 근거: SIn3x9H34L:265 · ZyBL5Yr19N · H1BvaZocR8:340 · xwyhg0mijO:10 · 6YkZTBCyrF:95
-- ============================================================================
local function buildClearedLot34North(model: Model)
	local b = safeOpen(model, { everything = true }, V(1, 0, 0))
	if not b then
		return
	end
	local F = b.front -- 동측(W=15.5, +u=N)
	local h = b.W / 2
	local earthPad: Dress.Look = { color = rgb(104, 114, 70), material = Enum.Material.Grass }
	local soilPatch: Dress.Look = { color = rgb(124, 114, 94), material = Enum.Material.Ground }
	local gravelStrip: Dress.Look = { color = rgb(138, 134, 126), material = Enum.Material.Pebble }
	local containerLook: Dress.Look = { color = rgb(48, 52, 58), family = "metal_panel" }
	local ribLook: Dress.Look = { color = rgb(38, 42, 48), material = METAL }
	local curbLook: Dress.Look = { color = rgb(164, 162, 156), family = "concrete_warm" }

	Dress.mass(F, "LotGround", -h + 0.1, h - 0.1, 0, 0.07, 0.1, b.D - 0.1, earthPad)
	Dress.mass(F, "LotSoil", -h + 1.5, h - 2.5, 0.06, 0.09, 2.0, b.D * 0.62, soilPatch)
	Dress.mass(F, "LotGravel", -h + 1.2, h - 1.2, 0.07, 0.10, 0.8, b.D * 0.42, gravelStrip)

	-- 서쪽 끝 다크그레이 골판 창고 컨테이너(6YkZTBCyrF:95 실측: 콘크리트 기초블록 + 골판 리브 + 지붕캡 + 창/문)
	local cu0, cu1 = -h + 1.2, -h + 5.0
	local cd0, cd1 = b.D - 7.2, b.D - 1.2
	for _, bx in { cu0 + 0.4, cu1 - 0.4 } do
		for _, bd in { cd0 + 0.4, cd1 - 0.4 } do
			Dress.box(F, "ContainerBlock", bx, 0.14, -bd, 0.36, 0.20, 0.36, curbLook, true)
		end
	end
	Dress.mass(F, "LotContainer", cu0, cu1, 0.22, 2.75, cd0, cd1, containerLook)
	Dress.box(
		F,
		"ContainerRoof",
		(cu0 + cu1) / 2,
		2.80,
		-(cd0 + cd1) / 2,
		(cu1 - cu0) + 0.16,
		0.10,
		(cd1 - cd0) + 0.16,
		{ color = rgb(38, 42, 48), family = "roof_metal" },
		true
	)
	win(b.back, -(cu0 + cu1) * 0.5, 1.62, 1.22, 0.82, {
		frame = WHITE,
		glass = rgb(62, 76, 86),
		cols = 2,
		wOff = -1.16,
		stain = false,
	})
	weldedRibs(
		b.back,
		"ContainerRibsW",
		-cu1 + 0.15,
		-cu0 - 0.15,
		0.35,
		2.65,
		-1.18,
		12,
		ribLook,
		false
	)
	Dress.box(
		F,
		"ContainerDoor",
		(cu0 + cu1) / 2,
		1.28,
		-cd0 + 0.04,
		1.02,
		2.08,
		0.05,
		{ color = rgb(62, 66, 72), material = METAL }
	)

	-- 북측 갤럭시모텔 경계 콘크리트 옹벽 + 두겁 + 경계 목재 말뚝 + 자연 초본(구형 0건)
	Dress.box(b.right, "NorthLotCurb", 0, 0.34, -0.25, b.D - 0.8, 0.68, 0.24, curbLook, true)
	Dress.box(b.right, "NorthLotCap", 0, 0.71, -0.25, b.D - 0.7, 0.07, 0.30, {
		color = rgb(146, 146, 142),
		material = CONCRETE,
	})
	for _, pu in { -5.5, -1.0, 3.5, 6.2 } do
		Dress.box(F, "LotPost", pu, 0.42, -0.45, 0.11, 0.84, 0.11, {
			color = rgb(104, 86, 68),
			material = Enum.Material.Wood,
		})
	end
	for _, su in { -6.0, -2.5, 2.2, 5.4 } do
		placeShrubFace(F, su, 0.08, -1.4, V(1.1, 0.46, 0.9), rgb(86, 102, 58), "fern")
	end
end

local function buildClearedLot34South(model: Model)
	local b = safeOpen(model, { everything = true }, V(0, 0, 1))
	if not b then
		return
	end
	local F = b.front -- 남측(W=26.0, +u=E)
	local h = b.W / 2
	local earthPad: Dress.Look = { color = rgb(108, 118, 74), material = Enum.Material.Grass }
	local gravelPad: Dress.Look = { color = rgb(138, 134, 128), material = Enum.Material.Pebble }
	local concretePad: Dress.Look = { color = rgb(160, 158, 152), family = "concrete_warm" }

	Dress.mass(F, "LotGround", -h + 0.1, h - 0.1, 0, 0.07, 0.1, b.D - 0.1, earthPad)
	Dress.mass(F, "LotGravelS", -h + 2.0, h - 2.0, 0.06, 0.09, 0.5, 2.8, gravelPad)
	-- 콘크리트 전기 단자대 + 계량기함 + 하부 경계석
	Dress.box(F, "PedestalPlinth", 2.8, 0.10, -1.6, 1.18, 0.20, 0.84, concretePad, true)
	Dress.box(F, "UtilityPedestal", 2.8, 0.68, -1.6, 0.92, 1.02, 0.58, {
		color = rgb(174, 176, 174),
		material = METAL,
	}, true)
	Dress.box(F, "PedestalDoor", 2.8, 0.68, -1.30, 0.72, 0.78, 0.03, {
		color = rgb(146, 150, 154),
		material = METAL,
	})
	for _, pu in { -10.0, -5.0, 0.0, 6.5, 10.5 } do
		Dress.box(F, "LotPostS", pu, 0.38, -0.45, 0.11, 0.76, 0.11, {
			color = rgb(104, 86, 68),
			material = Enum.Material.Wood,
		})
	end
	for _, su in { -8.5, -2.0, 5.0, 9.2 } do
		placeShrubFace(F, su, 0.08, -1.2, V(1.2, 0.44, 0.85), rgb(84, 100, 56), "fern")
	end
end

Gangnam14["강남14길 34"] = function(model: Model)
	dressAll(model, "강남14길 34", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-023-000003" or (bid ~= "vw-022-000002" and modelPosM(m).Z > -142.5) then
			buildClearedLot34South(m)
		else
			buildClearedLot34North(m)
		end
	end)
end

-- ============================================================================
-- 5+6. 강남14길 52 (중복 2동: vw-011-015343 서측 전용 자갈주차장 + vw-012-047164 동측 은회색 골판 창고).
-- 근거: TnXF9A21GP:255 · 744SlLGg3L:285 · mIWRDHZg83:85 · Bt31wspCfL:110
-- ============================================================================
local function buildParkingLot52West(model: Model)
	local gravelPad: Dress.Look = { color = rgb(128, 126, 122), material = Enum.Material.Pebble }
	local curbLook: Dress.Look = { color = rgb(168, 166, 160), family = "concrete_warm" }
	local b = safeOpen(model, { everything = true }, V(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front -- 서측(충효로, W=4.9, +u=S)
	local h = b.W / 2
	Dress.mass(F, "ParkingGravel", -h + 0.1, h - 0.1, 0, 0.08, 0.1, b.D - 0.1, gravelPad)
	Dress.box(F, "ParkingCurbN", -h + 0.22, 0.15, -b.D / 2, 0.22, 0.22, b.D - 0.3, curbLook, true)
	Dress.box(F, "ParkingCurbS", h - 0.22, 0.15, -b.D / 2, 0.22, 0.22, b.D - 0.3, curbLook, true)
	-- 주차 스토퍼 블록 3개 + 흰색 PE 방호벽(744SlLGg3L:285 실측)
	for _, wd in { 2.8, 5.8, 8.8 } do
		Dress.box(F, "WheelStop", -h + 0.95, 0.14, -wd, 0.20, 0.12, 1.55, curbLook, true)
	end
	Dress.box(F, "WhiteBarrier", h - 0.72, 0.44, -(b.D - 0.8), 0.95, 0.72, 0.44, {
		color = rgb(218, 218, 214),
	}, true)
	-- 접지된 '전용 주차장' 양면 입간판(744SlLGg3L:285 실측)
	standingSign(b.back, h - 0.85, -0.55, 0.62, 0.84, WHITE, rgb(164, 42, 42), {
		{ text = "전용\n주차장", color = rgb(168, 36, 36), sy = 0.76, thick = 0.025 },
	})
	-- 사유지 자갈주차장 경계 안쪽 관목(충효로 보도 미접촉)
	for _, su in { -1.4, 0.2, 1.5 } do
		placeShrubFace(F, su, 0.08, -0.38, V(0.88, 0.52, 0.44), rgb(56, 88, 46), "boxwood")
	end
end

local function buildShed52East(model: Model)
	local shedMetal: Dress.Look = { color = rgb(154, 160, 166), family = "metal_panel" }
	local ribMetal: Dress.Look = { color = rgb(134, 140, 148), material = METAL }
	local roofMetal: Dress.Look = { color = rgb(116, 122, 128), family = "roof_metal" }
	local b = safeOpen(model, { everything = true }, V(1, 0, 0))
	if not b then
		return
	end
	local F = b.front -- 동측(강남14길, W=6.9, +u=N)
	local L, R, B = b.left, b.right, b.back
	local h, TOP = b.W / 2, 2.75

	Dress.mass(F, "ShedMass", -h, h, 0, TOP, 0, b.D, shedMetal)
	Dress.box(F, "ShedPlinth", 0, 0.12, -b.D / 2, b.W + 0.12, 0.24, b.D + 0.12, {
		color = rgb(146, 146, 142),
		family = "concrete_warm",
	})
	Dress.gable(F, "ShedGableF", TOP, b.W, 0.76, 0.18, shedMetal)
	Dress.gable(B, "ShedGableB", TOP, b.W, 0.76, 0.18, shedMetal)
	Dress.pitched(F, b.W, b.D, TOP, 0.76, 0.24, roofMetal)
	-- 4면 골판 수직 리브(용접)
	weldedRibs(F, "ShedRibsF", -h + 0.2, h - 0.2, 0.26, TOP - 0.1, 0.025, 12, ribMetal, false)
	weldedRibs(B, "ShedRibsB", -h + 0.2, h - 0.2, 0.26, TOP - 0.1, 0.025, 12, ribMetal, false)
	weldedRibs(
		L,
		"ShedRibsL",
		-b.D / 2 + 0.2,
		b.D / 2 - 0.2,
		0.26,
		TOP - 0.1,
		0.025,
		14,
		ribMetal,
		false
	)
	weldedRibs(
		R,
		"ShedRibsR",
		-b.D / 2 + 0.2,
		b.D / 2 - 0.2,
		0.26,
		TOP - 0.1,
		0.025,
		14,
		ribMetal,
		false
	)

	richDoor(F, -1.25, 1.05, 2.08, rgb(86, 92, 98), rgb(78, 92, 102), 0.06)
	win(F, 1.45, 1.58, 1.28, 0.88, { frame = WHITE, glass = rgb(68, 84, 94), cols = 2 })
	win(L, 0, 1.58, 1.25, 0.85, { frame = WHITE, glass = rgb(68, 84, 94), cols = 2 })
	addACUnit(L, -2.6, 0.56, 0.06, false)
	addDownpipe(F, h - 0.2, 0.08, TOP, PIPE_GRAY, 0.06)
	addVentCap(R, 0, 2.15, 0.06)
	for _, su in { -2.4, 0.0, 2.4 } do
		placeShrubFace(R, su, 0.02, 0.48, V(0.95, 0.72, 0.75), rgb(54, 86, 44), "pine_dwarf")
	end
	addrPlate(F, -h + 0.45, "52", 0)
end

Gangnam14["강남14길 52"] = function(model: Model)
	dressAll(model, "강남14길 52", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-011-015343" or (bid ~= "vw-012-047164" and modelPosM(m).X < 488) then
			buildParkingLot52West(m)
		else
			buildShed52East(m)
		end
	end)
end

-- ============================================================================
-- 7. 강남14길 56 (vw-013-014822): 4층 클래식 크림 석재·스타코 '올인 MOTEL (ALL IN)'.
-- 실측 핵심:
--   * 동측(강남14길): 로즈베이지 화강석 기단 + 검정 돌출 캐노피 2개('올인 MOTEL' + 'ALL IN') +
--     청록 드라이브인 커튼 + 아치형 클래식 페디먼트 창 4×3 + 창 사이 8방향 스타버스트 부조 메달리온!
--   * 북측(R): 다크 트림 박공지붕 + 거대 아치형 부조 벽감 속 세로 '모 텔 올 인' + 서코너 유리 계단창!
--   * 서측(충효로): 북쪽 돌출 유리 계단탑(세로 'A L L I N' + 옥상 'MOTEL') + 남쪽 삼각 박공 클래식 본동!
-- 근거: oCJQwE2NQc:255 · mia_Z0C7Ad:295 · zlxBF5lT-T:235 · 744SlLGg3L:215 · u9Mb8M-zUC:85 · Bt31wspCfL:110
-- ============================================================================
Gangnam14["강남14길 56"] = function(model: Model)
	local baseStone: Dress.Look = { color = rgb(154, 140, 134), family = "granite_panel" }
	local upperCream: Dress.Look = { color = rgb(198, 194, 186), family = "stucco_cream" }
	local trimStone: Dress.Look = { color = rgb(174, 170, 164), family = "stone_light" }
	local fasciaBlack: Dress.Look = { color = rgb(26, 28, 32), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 5.2, 3.6, baseStone)
	if not b then
		return
	end
	local F = b.front -- 동측(강남14길, W=20.9, +u=N)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(충효로, W=20.9, +u=S, -u=N!)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북측(D=14.4, +u=W)
	local Sf = faceToward(b, V(0, 0, 1)) -- 남측(D=14.4, +u=E)
	local h, TOP = b.W / 2, 13.6

	Dress.mass(F, "UpperMass", -h, h, 3.6, TOP, 0, b.D, upperCream)
	Dress.parapet(b, TOP, 0.56, upperCream, rgb(42, 46, 52))

	-- 동측(강남14길) 1층: 로즈베이지 화강석 + 검정 돌출 캐노피 2개 + 청록 드라이브인 + 보행 입구 + 입간판·라바콘
	if hasShop then
		frontShopWall(
			F,
			h,
			3.6,
			true,
			r0,
			r1,
			door,
			-h + 0.6,
			h - 0.6,
			0.18,
			2.48,
			baseStone,
			INK,
			rgb(56, 72, 84)
		)
		shopDoorTrim(F, door, INK, rgb(42, 46, 52), false)
	end
	-- 중앙 돌출 캐노피('올인 MOTEL') + 우측 돌출 캐노피('ALL IN', 벽면 fw56 에 밀착)
	local fw56 = if hasShop then 0.14 else 0
	Dress.box(F, "CanopyCenter", -1.2, 3.18, fw56 + 0.24, 7.0, 0.86, 0.50, fasciaBlack)
	Dress.box(F, "CanopyRight", 5.2, 3.18, fw56 + 0.24, 4.4, 0.86, 0.50, fasciaBlack)
	Dress.box(F, "FasciaJoin", 0, 3.36, fw56 + 0.08, b.W + 0.08, 0.34, 0.16, fasciaBlack)
	garageCurtain(
		F,
		-1.2,
		4.9,
		2.64,
		rgb(34, 92, 106),
		rgb(44, 120, 136),
		if hasShop then door else nil,
		fw56
	)
	local s56Main = Dress.sign(F, -1.2, 3.18, fw56 + 0.54, 6.4, 0.68, rgb(22, 24, 28), {
		{
			text = '<font color="#F4F4EE">올인</font>  <font color="#E6BA3C">MOTEL</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.03,
		},
	})
	fitSignCanvas(s56Main, 112)
	local s56Right = Dress.sign(F, 5.2, 3.18, fw56 + 0.54, 3.8, 0.66, rgb(22, 24, 28), {
		{ text = "ALL  IN", color = rgb(228, 224, 214), sy = 0.68, thick = 0.025 },
	})
	fitSignCanvas(s56Right, 108)
	-- 좌측 1층 창 + 입간판('주차장') + 라바콘 2개 + 화단 관목
	if not hasShop or math.abs(-6.6 - door) > 1.95 then
		win(
			F,
			-6.6,
			1.55,
			1.75,
			1.35,
			{ frame = WHITE, glass = rgb(66, 86, 98), cols = 2, wOff = fw56 + 0.03 }
		)
	end
	standingSign(F, -5.0, fw56 + 0.58, 0.52, 0.86, WHITE, rgb(148, 38, 38), {
		{ text = "주\n차\n장", color = rgb(148, 36, 36), sy = 0.78, thick = 0.025 },
	})
	for _, cu in { -8.6, 8.6 } do
		roadCone(F, cu, fw56 + 0.62)
	end
	placeShrubFace(F, 2.2, 0.04, fw56 + 0.44, V(1.1, 0.95, 0.75), rgb(52, 84, 46), "boxwood")
	addCCTV(F, 2.6, 3.12, fw56 + 0.02)

	-- 동측 2~4층: 클래식 몰딩 수평띠 + 5줄 필라스터 + 아치 페디먼트 창 4×3 + 스타버스트 부조 메달리온(mia_Z0C7Ad:295)
	for _, lv in { 6.8, 10.1, 13.35 } do
		Dress.box(F, "CorniceBand", 0, lv, 0.14, b.W + 0.16, 0.22, 0.22, trimStone)
	end
	for _, pu in { -h + 0.45, -4.4, 0, 4.4, h - 0.45 } do
		Dress.box(F, "Pilaster", pu, 8.6, 0.10, 0.52, 9.8, 0.16, trimStone)
	end
	local starLook: Dress.Look = { color = rgb(94, 86, 78), material = METAL }
	for _, v in { 5.2, 8.5, 11.8 } do
		for _, wu in { -7.0, -2.2, 2.2, 7.0 } do
			win(F, wu, v, 1.55, 1.44, {
				frame = WHITE,
				glass = rgb(72, 96, 110),
				cols = 2,
				sill = rgb(164, 160, 152),
				hood = "arch",
				hoodColor = rgb(170, 166, 158),
			})
		end
		-- 창 사이 클래식 8방향 스타버스트 메달리온(용접)
		for _, mu in { -4.4, 0, 4.4 } do
			local pieces: { BasePart } = {}
			for k = 0, 3 do
				local ray = Dress.box(F, "Ray", mu, v, 0.20, 0.58, 0.05, 0.04, starLook)
				ray.CFrame *= CFrame.Angles(0, 0, k * math.pi / 4)
				table.insert(pieces, ray)
			end
			weldPieces(F.parent, pieces, "StarMedallion", starLook, false)
		end
	end

	-- 북측(Nf, 744SlLGg3L:215 실측!): 다크 트림 박공지붕 + 거대 아치 벽감 속 세로 '모 텔 올 인' + 서코너 계단 유리
	local nh = Nf.width / 2
	Dress.wall(Nf, "NorthPlinth1F", -nh, nh, 0, 3.6, 0.12, baseStone)
	Dress.gable(Nf, "NorthGable", TOP, Nf.width, 1.85, 0.22, upperCream)
	Dress.box(Nf, "NorthGableTrim", 0, TOP + 0.08, 0.14, Nf.width + 0.2, 0.22, 0.24, fasciaBlack)
	Dress.box(Nf, "NorthNicheFrame", -0.8, 8.5, 0.10, 5.4, 8.8, 0.16, trimStone)
	Dress.box(Nf, "NorthNicheBack", -0.8, 8.5, 0.15, 4.6, 8.1, 0.08, upperCream)
	local s56North = Dress.sign(Nf, -0.8, 8.5, 0.22, 2.2, 7.4, nil, {
		{ text = "모\n텔\n올\n인", color = rgb(62, 60, 62), sy = 0.88, thick = 0.03 },
	})
	fitSignCanvas(s56North, 168)
	-- 북면 서쪽(+u) 수직 유리 계단창
	glazing(Nf, nh - 2.8, nh - 0.6, 3.8, TOP - 0.2, 2, INK, rgb(76, 108, 128), true, 0.14)
	addDownpipe(Nf, -nh + 0.35, 0.08, TOP - 0.1, PIPE_GRAY, 0.08)
	addUtilityStack(Nf, -nh + 1.2, 0.08, 6.2, 0.08)

	-- 서측(Wf, 충효로 면 — u9Mb8M-zUC:85 실측!, -u=N 북쪽 돌출 계단탑, +u=S 남쪽 삼각 박공 본동!)
	local wh = Wf.width / 2
	Dress.wall(Wf, "WestPlinth1F", -wh, wh, 0, 3.6, 0.12, baseStone)
	-- 북쪽(-u) 돌출 유리 계단탑 + 세로 'A L L I N' + 옥상 'MOTEL'
	Dress.box(
		Wf,
		"WestStairTower",
		-7.4,
		(3.6 + TOP + 1.8) / 2,
		0.08,
		5.4,
		TOP - 1.8,
		0.24,
		upperCream
	)
	Dress.box(Wf, "WestTowerGlass", -8.6, 7.6, 0.22, 2.4, 11.8, 0.06, {
		color = rgb(74, 108, 130),
		reflect = 0.24,
	})
	for _, tv in { 4.2, 6.8, 9.4, 12.0 } do
		Dress.box(Wf, "TowerMullion", -8.6, tv, 0.25, 2.46, 0.10, 0.06, fasciaBlack)
	end
	local s56WestV = Dress.sign(Wf, -6.1, 8.6, 0.24, 1.35, 8.2, nil, {
		{ text = "A\nL\nL\n\nI\nN", color = rgb(58, 64, 72), sy = 0.90, thick = 0.025 },
	})
	fitSignCanvas(s56WestV, 184)
	local s56WestRoof = Dress.sign(Wf, -7.4, TOP + 2.35, 0.18, 5.4, 1.05, rgb(36, 40, 46), {
		{ text = "MOTEL", color = WHITE, sy = 0.76, thick = 0.03 },
	})
	fitSignCanvas(s56WestRoof, 112)
	-- 남쪽(+u) 클래식 삼각 박공(WestStairTower 와 0겹침하도록 남쪽 본동 중심 u=+2.8 면에 배치) + 3×3 아치 창
	local wfWing: Dress.Face = {
		cf = Wf.cf * CFrame.new(V(2.8, 0, 0) * SPM),
		width = 11.4,
		parent = Wf.parent,
	}
	Dress.gable(wfWing, "WestPediment", TOP + 0.4, 11.4, 1.85, 0.22, upperCream)
	for _, v in { 5.2, 8.5, 11.8 } do
		for _, wu in { -2.2, 2.4, 7.0 } do
			win(Wf, wu, v, 1.5, 1.42, {
				frame = WHITE,
				glass = rgb(72, 96, 110),
				cols = 2,
				sill = rgb(164, 160, 152),
				hood = "arch",
			})
		end
	end
	for _, pu in { -7.5, -3.5, 1.5, 6.0 } do
		placeShrubFace(Wf, pu, 0.02, 0.58, V(1.15, 1.45, 1.15), rgb(52, 84, 44), "pine_dwarf")
	end

	-- 남측(Sf) + 옥상 설비
	Dress.wall(Sf, "SouthPlinth1F", -nh, nh, 0, 3.6, 0.12, baseStone)
	for _, v in { 5.2, 8.5, 11.8 } do
		for _, wu in { -3.4, 0.6, 4.4 } do
			win(
				Sf,
				wu,
				v,
				1.45,
				1.36,
				{ frame = WHITE, glass = rgb(72, 96, 110), cols = 2, stain = false }
			)
		end
	end
	addDownpipe(Sf, nh - 0.35, 0.08, TOP - 0.1, PIPE_GRAY, 0.08)
	addRoofGear(b, TOP, upperCream, rgb(42, 46, 52), { stairU = -5.5, tankU = 5.0 })
	addrPlate(F, -h + 0.65, "56", fw56)
end

-- ============================================================================
-- 8. 강남14길 62 (vw-014-098609): 3층 '뉴필 MOTEL (NEW 필 모텔 1실 1주차 P)'.
-- 실측 핵심:
--   * 동측(강남14길): 흑색 연마 화강석 1층 + 흑백 줄무늬 드라이브인 + 녹회색 블록 진입마당 +
--     2~3층 중앙 6열 청색 반사 커튼월 + 우측(+u 북) 아치형 베이지 석재 대형 간판('NEW 필 모텔 / MOTEL / 1실 1주차') +
--     좌측(-u 남) 다크 플루팅 석재 날개 + 남측 소형 흰색 창고.
--   * 서측(충효로, bfpJnQBxyv:78): 다크 차콜 대형 아치 부조 프레임 + 좌측 적색 테두리 '뉴필 모텔 MOTEL' + 우측 'FEEL 모텔 1실 1주차'!
-- 근거: vrmXM1Bte-:260 · lNmk7o_s65:285 · bfpJnQBxyv:78 · u9Mb8M-zUC:85 · 8jLzQojrgr:270
-- ============================================================================
Gangnam14["강남14길 62"] = function(model: Model)
	local darkBase: Dress.Look =
		{ color = rgb(32, 34, 38), family = "granite_panel", reflect = 0.08 }
	local midChar: Dress.Look = { color = rgb(48, 50, 56), family = "slate_stone" }
	local ribDark: Dress.Look = { color = rgb(36, 38, 44), material = METAL }
	local taupeStone: Dress.Look = { color = rgb(162, 146, 132), family = "stone_light" }
	local b, hasShop, r0, r1, door = openGround(model, -6.2, 3.5, darkBase)
	if not b then
		return
	end
	local F = b.front -- 동측(강남14길, W=18.7, +u=N)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(충효로, W=18.7, +u=S)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북측(D=25.4, +u=W)
	local Sf = faceToward(b, V(0, 0, 1)) -- 남측(D=25.4, +u=E)
	local h, TOP = b.W / 2, 10.6

	Dress.mass(F, "UpperMass", -h, h, 3.5, TOP, 0, b.D, midChar)
	Dress.parapet(b, TOP, 0.50, midChar, rgb(32, 34, 38))

	-- 동측(강남14길) 1층: 흑색 화강석 + 흑백 줄무늬 드라이브인 + 보행 출입구 + 녹회색 진입마당 + 노란 안내판 2개
	if hasShop then
		frontShopWall(
			F,
			h,
			3.5,
			true,
			r0,
			r1,
			door,
			-h + 0.6,
			h - 0.6,
			0.18,
			2.45,
			darkBase,
			INK,
			rgb(52, 66, 78)
		)
		shopDoorTrim(F, door, INK, rgb(42, 46, 50), false)
	end
	local fw62 = if hasShop then 0.14 else 0
	garageCurtain(
		F,
		-0.3,
		6.2,
		2.55,
		rgb(228, 228, 224),
		rgb(28, 30, 34),
		if hasShop then door else nil,
		fw62
	)
	-- 녹회색 인터로킹 진입마당(lNmk7o_s65:285 실측)
	Dress.box(F, "DriveApron", -0.3, 0.025, fw62 + 1.10, 6.2, 0.04, 2.2, {
		color = rgb(138, 152, 136),
		family = "paving_block",
	})
	local s62Main = Dress.sign(F, -0.3, 3.04, fw62 + 0.055, 7.6, 0.70, rgb(22, 24, 28), {
		{
			text = '<font color="#F4F4F0">뉴필</font> <font color="#D84A3E">MOTEL</font>',
			color = WHITE,
			x = 0.30,
			sy = 0.72,
			thick = 0.03,
		},
		{
			text = '<font color="#E6C282">1실 1주차</font> <font color="#D84A3E">P</font>',
			color = WHITE,
			x = 0.76,
			sy = 0.66,
			thick = 0.025,
		},
	})
	fitSignCanvas(s62Main, 112)
	-- 양쪽 소형 노란 안내판 + 관목
	for _, yu in { -3.85, 3.35 } do
		standingSign(F, yu, fw62 + 0.32, 0.42, 0.56, rgb(228, 204, 52), INK, {
			{ text = "주차\n안내", color = INK, sy = 0.74, thick = 0.02 },
		})
	end
	for _, su in { 5.4, 7.6 } do
		placeShrubFace(F, su, 0.02, fw62 + 0.44, V(1.1, 0.68, 0.65), rgb(54, 86, 46), "boxwood")
	end
	addCCTV(F, -3.7, 3.10, fw62 + 0.02)

	-- 동측 2~3층: 중앙 6열 청색 반사 커튼월 + 우측(+u 북) 아치형 베이지 석재 대형 간판 + 좌측(-u 남) 플루팅 날개
	glazing(F, -4.2, 3.6, 3.80, TOP - 0.25, 6, INK, rgb(74, 126, 168), true, 0.14)
	for _, hv in { 5.95, 8.15 } do
		Dress.box(F, "CurtainSpandrel", -0.3, hv, 0.18, 7.85, 0.18, 0.06, {
			color = INK,
			material = METAL,
		})
	end
	-- 우측(+u 북) 아치형 상단 베이지 석재 프레임('NEW 필 모텔 / MOTEL / 1실 1주차', 파라펫 아래 깔끔히 수납)
	local archU = h - 2.65
	Dress.box(F, "ArchPanelBase", archU, 6.22, 0.14, 3.85, 5.25, 0.14, taupeStone)
	local archTop = Dress.box(F, "ArchPanelCrown", archU, 8.85, 0.14, 0.14, 3.85, 3.85, taupeStone)
	archTop.Shape = Enum.PartType.Cylinder
	archTop.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local s62Arch = Dress.sign(F, archU, 7.10, 0.23, 3.45, 5.15, nil, {
		{
			text = '<font color="#1E3C72">NEW</font>\n<font color="#224682">필</font><font color="#F4F4F0">모텔</font>\nMOTEL\n1실 1주차',
			color = rgb(34, 32, 32),
			sy = 0.84,
			thick = 0.025,
		},
	})
	fitSignCanvas(s62Arch, 184)
	-- 좌측(-u 남) 다크 플루팅 석재 날개 + 수직 장창 2개(8jLzQojrgr:270 실측)
	weldedRibs(F, "LeftWingRibs", -h + 0.3, -4.5, 3.7, TOP - 0.3, 0.015, 8, ribDark, true)
	for _, wu in { -7.6, -5.8 } do
		win(F, wu, 5.45, 1.12, 1.65, { frame = INK, glass = rgb(72, 112, 146), cols = 1 })
		win(F, wu, 8.65, 1.12, 1.65, { frame = INK, glass = rgb(72, 112, 146), cols = 1 })
	end

	-- 서측(Wf, 충효로 면 — bfpJnQBxyv:78 실측!): 다크 차콜 대형 아치 프레임 + 2개 모텔 간판 + 창 2개
	local wh = Wf.width / 2
	Dress.wall(Wf, "WestPlinth1F", -wh, wh, 0, 3.5, 0.12, darkBase)
	-- 대형 장식 아치 테두리
	Dress.box(Wf, "WestArchTrimTop", 0, TOP - 0.55, 0.10, Wf.width - 1.6, 0.24, 0.14, {
		color = rgb(104, 106, 110),
		material = METAL,
	})
	for _, s in { -1, 1 } do
		Dress.box(Wf, "WestArchTrimSide", s * (wh - 0.85), 6.9, 0.10, 0.24, 6.6, 0.14, {
			color = rgb(104, 106, 110),
			material = METAL,
		})
	end
	for _, v in { 5.6, 8.6 } do
		win(Wf, -0.6, v, 1.45, 1.28, { frame = WHITE, glass = rgb(70, 98, 122), cols = 2 })
	end
	-- 좌측 적색 테두리 '뉴필 모텔 MOTEL' + 우측 'FEEL 모텔 / 1실 1주차'
	Dress.box(Wf, "WestSignFrameL", -5.2, 5.65, 0.14, 2.75, 2.75, 0.12, {
		color = rgb(168, 42, 42),
		material = METAL,
	})
	local s62WestL = Dress.sign(Wf, -5.2, 5.65, 0.22, 2.55, 2.55, rgb(28, 30, 34), {
		{ text = "뉴필\n모텔", color = WHITE, y = 0.36, sy = 0.54, thick = 0.025 },
		{ text = "MOTEL", color = rgb(216, 74, 58), y = 0.80, sy = 0.24, thick = 0.02 },
	})
	fitSignCanvas(s62WestL, 144)
	local s62WestR = Dress.sign(Wf, 5.6, 5.45, 0.18, 2.45, 3.65, rgb(24, 26, 30), {
		{ text = "FEEL\n모텔", color = rgb(146, 198, 242), y = 0.34, sy = 0.42, thick = 0.025 },
		{ text = "1실\n1주차", color = rgb(228, 196, 112), y = 0.76, sy = 0.36, thick = 0.02 },
	})
	fitSignCanvas(s62WestR, 160)
	for _, su in { -6.5, -2.5, 2.0, 6.5 } do
		placeShrubFace(Wf, su, 0.02, 0.52, V(1.3, 0.72, 0.65), rgb(52, 84, 44), "boxwood")
	end

	-- 북측(Nf) & 남측(Sf, 동남 구석 소형 흰 창고 포함 — 8jLzQojrgr:270 실측)
	for _, fSide in { Nf, Sf } do
		for _, v in { 5.45, 8.65 } do
			for _, wu in { -8.0, -2.8, 2.8, 8.0 } do
				win(
					fSide,
					wu,
					v,
					1.55,
					1.35,
					{ frame = INK, glass = rgb(70, 102, 130), cols = 2, stain = false }
				)
			end
		end
	end
	-- 남동 구석 소형 흰 철제 창고(8jLzQojrgr:270)
	Dress.box(Sf, "SouthSideShed", 10.6, 1.05, 0.88, 2.2, 2.1, 1.55, {
		color = rgb(206, 208, 206),
		family = "metal_panel",
	}, true)
	addUtilityStack(Sf, -10.5, 0.08, 6.2, 0.08)
	addDownpipe(F, -h + 0.22, 0.08, TOP - 0.1, INK, 0.08)
	addDownpipe(F, h - 0.22, 0.08, TOP - 0.1, INK, 0.08)
	addRoofGear(b, TOP, midChar, rgb(32, 34, 38), { stairU = -5.2, tankU = 4.6 })
	addrPlate(F, -h + 0.65, "62", fw62)
end

-- ============================================================================
-- 9. 강남14길 65 (vw-015-000001): 1층 가로 리브 쿨블루그레이 샌드위치패널 소형 사무동(간판 없음).
-- 실측 핵심: 가로 골판 리브(4면 용접) + 완만한 외쪽 경사지붕 + 다크 지붕 몰딩/물받이 + 실외기·호스·계량기 + 65 번호판.
-- 근거: DIwzSWXf7W:110 · gfSByPoVsL:35
-- ============================================================================
Gangnam14["강남14길 65"] = function(model: Model)
	local panelGray: Dress.Look = { color = rgb(118, 126, 136), family = "metal_panel" }
	local ribCol: Dress.Look = { color = rgb(94, 102, 112), material = METAL }
	local trimDark: Dress.Look = { color = rgb(74, 114, 152), family = "roof_metal" }
	local plinthLook: Dress.Look = { color = rgb(144, 144, 140), family = "concrete_warm" }
	local b, hasShop, r0, r1, door = openGround(model, 2.4, 3.45, panelGray, V(-0.32, 0, 0.95))
	if not b then
		return
	end
	local F = b.front -- 남측(W=7.5, +u=E)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(강남14길, D=11.4, +u=S)
	local Ef = faceToward(b, V(1, 0, 0)) -- 동측(D=11.4, +u=N)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북측(W=7.5, +u=W)
	local h, TOP = b.W / 2, 3.45

	-- 완만한 외쪽 경사지붕(서측 높고 동측 약간 낮음, DIwzSWXf7W:110 · gfSByPoVsL:35 실측)
	local roof = Dress.box(
		F,
		"MonoPitchRoof",
		0,
		TOP + 0.12,
		-b.D / 2,
		b.W + 0.36,
		0.18,
		b.D + 0.36,
		trimDark,
		true
	)
	roof.CFrame *= CFrame.Angles(0, 0, math.rad(-2.6))
	local sideW65 = if hasShop then 0.12 else 0
	if not hasShop then
		Dress.box(F, "Plinth65", 0, 0.14, -b.D / 2, b.W + 0.12, 0.28, b.D + 0.12, plinthLook)
	end

	-- 4면 가로 리브(용접, Side1F 바깥에 깔끔히 돌출)
	weldedRibs(
		Wf,
		"PanelRibsW",
		-Wf.width / 2 + 0.15,
		Wf.width / 2 - 0.15,
		0.35,
		TOP - 0.15,
		sideW65 + 0.02,
		14,
		ribCol,
		true
	)
	weldedRibs(
		Ef,
		"PanelRibsE",
		-Ef.width / 2 + 0.15,
		Ef.width / 2 - 0.15,
		0.35,
		TOP - 0.15,
		sideW65 + 0.02,
		14,
		ribCol,
		true
	)
	weldedRibs(
		Nf,
		"PanelRibsN",
		-h + 0.15,
		h - 0.15,
		0.35,
		TOP - 0.15,
		sideW65 + 0.02,
		14,
		ribCol,
		true
	)

	if hasShop then
		frontShopWall(
			F,
			h,
			TOP,
			true,
			r0,
			r1,
			door,
			-h + 0.7,
			h - 0.7,
			1.25,
			2.25,
			panelGray,
			WHITE,
			rgb(66, 84, 96)
		)
		shopDoorTrim(F, door, rgb(68, 74, 82))
	else
		weldedRibs(F, "PanelRibsF", -h + 0.15, h - 0.15, 0.35, TOP - 0.15, 0.02, 14, ribCol, true)
		for _, wu in { -1.65, 1.65 } do
			win(F, wu, 1.75, 1.25, 0.92, { frame = WHITE, glass = rgb(66, 84, 96), cols = 2 })
		end
	end
	for _, wu in { -2.8, 2.4 } do
		win(Wf, wu, 1.75, 1.42, 0.96, {
			frame = WHITE,
			glass = rgb(66, 84, 96),
			cols = 2,
			wOff = sideW65 + 0.04,
		})
	end
	richDoor(Ef, 1.8, 1.02, 2.08, rgb(74, 80, 88), rgb(64, 80, 92), sideW65 + 0.03)
	win(Ef, -2.4, 1.75, 1.25, 0.92, {
		frame = WHITE,
		glass = rgb(66, 84, 96),
		cols = 2,
		wOff = sideW65 + 0.04,
	})
	addACUnit(F, -h + 0.92, 0.56, if hasShop then 0.14 else 0.06, false)
	addUtilityStack(Nf, -1.6, 0.08, 2.6, sideW65 + 0.04)
	addDownpipe(Ef, -Ef.width / 2 + 0.22, 0.08, TOP - 0.05, rgb(72, 76, 82), sideW65 + 0.04)
	addVentCap(Wf, 0.0, 2.65, sideW65 + 0.04)
	addrPlate(Wf, -Wf.width / 2 + 0.65, "65", sideW65)
end

-- ============================================================================
-- 10+11. 강남14길 66 (중복 2동: vw-017-014821 3층 성곽풍 'MOTEL IRIS' + vw-016-046548 서측 마당 & '버텍스 VERTEX' 개방형 철골 캐노피).
-- PAIRS/Gangnam14__강남14길_66.jpg 실측 대조 핵심 수정:
--   * MOTEL IRIS(66E): 밝은 흰색(228) → 그늘 석재 회베이지(168,166,160); 우측(+u 남서) 더 높은 성곽 코너탑 +
--     'MOTEL IRIS' 음각 띠 + 좌측(-u 북동) 풀높이 유리 계단탑 + 원통형 계단식 적갈색 양파돔·첨탑;
--     아치 페디먼트 창 3열 + 클래식 필라스터 + 상단 프리즈 부조 글씨('모 텔' / '아 이 리 스') + 1층 경사 반투명 채광 캐노피!
--   * 버텍스 VERTEX(66W): 죽은 검은 박스 → 8개 철골 H기둥으로 지지되는 실제 개방형 카케어 캐노피(#220 #3!) +
--     청색 상부 간판('버텍스 VERTEX') + 다크그린 밸런스('all about your car life' / 'All That') + 우후방 경사 사무실 + 입간판!
-- 근거: PAIRS/66.jpg · h38ILhsmmR:100 · IdI66lLZgM:75 · lZaIAylA91:270 · DIwzSWXf7W:305 · 8A756XW4vF:110
-- ============================================================================
local function buildCastleDome(
	f: Dress.Face,
	tu: number,
	baseV: number,
	depthOff: number,
	scale: number,
	domeLook: Dress.Look,
	finialLook: Dress.Look
)
	-- 원통형 계단식 양파돔 + 뾰족한 첨탑(구형 0건, Cylinder Size.X = height!)
	local tiers = {
		{ h = 0.34, d = 2.15 },
		{ h = 0.56, d = 2.48 },
		{ h = 0.48, d = 1.92 },
		{ h = 0.38, d = 1.18 },
		{ h = 0.32, d = 0.54 },
	}
	local curV = baseV
	for idx, t in tiers do
		local th, td = t.h * scale, t.d * scale
		local c =
			Dress.box(f, "TurretDome" .. idx, tu, curV + th / 2, depthOff, th, td, td, domeLook)
		c.Shape = Enum.PartType.Cylinder
		c.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		curV += th
	end
	local spireH = 0.82 * scale
	local sp = Dress.box(
		f,
		"TurretSpire",
		tu,
		curV + spireH / 2,
		depthOff,
		spireH,
		0.14 * scale,
		0.14 * scale,
		finialLook
	)
	sp.Shape = Enum.PartType.Cylinder
	sp.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
end

local function buildMotelIris66(model: Model)
	local castleStone: Dress.Look = { color = rgb(174, 174, 170), family = "stucco_cream" }
	local trimStone: Dress.Look = { color = rgb(156, 154, 148), family = "stone_light" }
	local whiteHood = rgb(232, 230, 226)
	local whiteSill = rgb(222, 220, 216)
	local plinthBrown: Dress.Look = { color = rgb(104, 78, 72), family = "granite_panel" }
	-- AUDIT.md 실측: 깊은 버건디-적갈 구리(oxblood copper) 양파돔 + 청동 첨탑
	local domeCopper: Dress.Look = { color = rgb(140, 56, 48), material = METAL, reflect = 0.14 }
	local finialCopper: Dress.Look = { color = rgb(92, 54, 42), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -2.6, 3.5, castleStone, V(-0.93, 0, -0.37))
	if not b then
		return
	end
	local Wf = b.front -- 서면(충효로 성곽 정면, W=20.3, +u=SSW 우측 높은 탑, -u=NNE 좌측 유리 계단탑!)
	local Ef = b.back -- 동면(강남14길 드라이브인 입구, W=20.3, +u=NNE 우측 주차장, -u=SSW 좌측 유리 계단탑!)
	local Sf = faceToward(b, V(0, 0, 1))
	local Nf = faceToward(b, V(0, 0, -1))
	local h, TOP = b.W / 2, 10.6

	Dress.mass(Wf, "CastleUpper", -h, h, 3.5, TOP, 0, b.D, castleStone)
	if hasShop then
		frontShopWall(
			Wf,
			h,
			3.5,
			true,
			r0,
			r1,
			door,
			-h + 1.2,
			h - 1.2,
			0.95,
			2.35,
			castleStone,
			WHITE,
			rgb(70, 96, 114)
		)
		shopDoorTrim(Wf, door, rgb(120, 118, 114), rgb(52, 50, 48), false)
	end

	-- 4면 용접 성가퀴(배틀먼트) 파라펫 + 몰딩 처마(전둘레 성가퀴)
	for _, f in { Wf, Ef, Sf, Nf } do
		Dress.box(f, "CastleCornice", 0, TOP - 0.12, 0.14, f.width + 0.24, 0.24, 0.28, trimStone)
		local pieces: { BasePart } = {}
		table.insert(
			pieces,
			Dress.box(f, "Base", 0, TOP + 0.34, -0.14, f.width, 0.68, 0.28, castleStone)
		)
		local merlons = math.max(5, math.floor(f.width / 1.25))
		for i = 0, merlons - 1 do
			local mu = -f.width / 2 + (i + 0.5) * (f.width / merlons)
			table.insert(
				pieces,
				Dress.box(f, "Merlon", mu, TOP + 0.88, -0.14, 0.66, 0.44, 0.30, castleStone)
			)
		end
		weldPieces(f.parent, pieces, "RoofBattlement", castleStone, true)
	end

	-- 서면(Wf, 충효로 — PAIRS2/66.jpg 영웅 입면!):
	-- 1) 좌측(-u NNE) 유리 계단탑 + 4면 성가퀴 + 구리 양파돔
	local leftTU = -h + 1.65
	Dress.box(Wf, "TurretL", leftTU, TOP + 0.45, -1.65, 3.3, 1.35, 3.3, castleStone, true)
	Dress.box(Wf, "TurretLTrim", leftTU, TOP + 1.18, -1.65, 3.5, 0.20, 3.5, trimStone)
	local lPieces: { BasePart } = {}
	for _, s in { -1.15, 0, 1.15 } do
		table.insert(
			lPieces,
			Dress.box(Wf, "LMerlonF", leftTU + s, TOP + 1.46, -0.02, 0.60, 0.38, 0.26, castleStone)
		)
		table.insert(
			lPieces,
			Dress.box(Wf, "LMerlonB", leftTU + s, TOP + 1.46, -3.28, 0.60, 0.38, 0.26, castleStone)
		)
	end
	for _, sd in { -0.65, -2.65 } do
		table.insert(
			lPieces,
			Dress.box(Wf, "LMerlonL", leftTU - 1.52, TOP + 1.46, sd, 0.26, 0.38, 0.60, castleStone)
		)
		table.insert(
			lPieces,
			Dress.box(Wf, "LMerlonR", leftTU + 1.52, TOP + 1.46, sd, 0.26, 0.38, 0.60, castleStone)
		)
	end
	weldPieces(Wf.parent, lPieces, "TurretLBattlement", castleStone, false)
	buildCastleDome(Wf, leftTU, TOP + 1.28, -1.65, 0.86, domeCopper, finialCopper)
	glazing(Wf, -h + 0.35, -h + 2.85, 3.6, TOP - 0.3, 2, INK, rgb(66, 98, 114), true, 0.12)
	-- 2) 우측(+u SSW) 더 높은 사각 성곽 코너탑 + 4면 성가퀴 + 상부 'MOTEL IRIS' 부조 + 높은 구리 양파돔!
	local rightTU = h - 1.85
	Dress.box(Wf, "TurretR", rightTU, TOP + 1.15, -1.85, 3.7, 2.55, 3.7, castleStone, true)
	Dress.box(Wf, "TurretRTrim", rightTU, TOP + 2.48, -1.85, 3.9, 0.24, 3.9, trimStone)
	-- 우측 탑 4면 성가퀴(전둘레)
	local rPieces: { BasePart } = {}
	for _, s in { -1.3, 0, 1.3 } do
		table.insert(
			rPieces,
			Dress.box(Wf, "RMerlonF", rightTU + s, TOP + 2.78, -0.02, 0.66, 0.42, 0.28, castleStone)
		)
		table.insert(
			rPieces,
			Dress.box(Wf, "RMerlonB", rightTU + s, TOP + 2.78, -3.68, 0.66, 0.42, 0.28, castleStone)
		)
	end
	for _, sd in { -0.75, -1.85, -2.95 } do
		table.insert(
			rPieces,
			Dress.box(Wf, "RMerlonL", rightTU - 1.72, TOP + 2.78, sd, 0.28, 0.42, 0.64, castleStone)
		)
		table.insert(
			rPieces,
			Dress.box(Wf, "RMerlonR", rightTU + 1.72, TOP + 2.78, sd, 0.28, 0.42, 0.64, castleStone)
		)
	end
	weldPieces(Wf.parent, rPieces, "TurretRBattlement", castleStone, false)
	local s66Turret = Dress.sign(Wf, rightTU, TOP + 1.85, 0.10, 3.3, 0.64, nil, {
		{ text = "MOTEL IRIS", color = rgb(32, 30, 30), sy = 0.76, thick = 0.025 },
	})
	fitSignCanvas(s66Turret, 108)
	buildCastleDome(Wf, rightTU, TOP + 2.60, -1.85, 0.96, domeCopper, finialCopper)
	-- 3) 층별 아치 창 4열(중앙 3열 + 우측 탑 1열 = 층당 4개, 1·2·3층 흰색 아치 후드, AUDIT.md Part 3 실측!) + 프리즈 '모 텔' / '아 이 리 스'
	local fw66 = if hasShop then 0.14 else 0
	for _, pu in { -6.4, -2.4, 1.8, 5.8 } do
		Dress.box(Wf, "CastlePilasterW", pu, 6.2, 0.11, 0.46, 8.4, 0.16, trimStone)
	end
	for rIdx, v in { 2.85, 5.65, 8.45 } do
		local wOffRow = if rIdx == 1 then fw66 + 0.04 else 0.04
		local whRow = if rIdx == 1 then 1.18 else 1.48
		for _, wu in { -4.4, -0.3, 3.8 } do
			if rIdx == 1 and hasShop and math.abs(wu - door) < 1.85 then
				continue
			end
			win(Wf, wu, v, 1.48, whRow, {
				frame = WHITE,
				glass = rgb(68, 96, 114),
				cols = 2,
				wOff = wOffRow,
				sill = whiteSill,
				hood = "arch",
				hoodColor = whiteHood,
			})
		end
		-- 우측 탑 1~3층 4번째 아치 창(흰색 후드)
		if rIdx > 1 or not hasShop or math.abs(rightTU - door) > 1.85 then
			win(Wf, rightTU, v, 1.32, if rIdx == 1 then 1.18 else 1.44, {
				frame = WHITE,
				glass = rgb(68, 96, 114),
				cols = 2,
				wOff = wOffRow,
				sill = whiteSill,
				hood = "arch",
				hoodColor = whiteHood,
			})
		end
	end
	local s66FriezeL = Dress.sign(Wf, -3.4, TOP - 0.52, 0.14, 2.8, 0.60, nil, {
		{ text = "모 텔", color = rgb(36, 34, 34), sy = 0.78, thick = 0.025 },
	})
	fitSignCanvas(s66FriezeL, 104)
	local s66FriezeR = Dress.sign(Wf, 2.8, TOP - 0.52, 0.14, 4.4, 0.60, nil, {
		{ text = "아 이 리 스", color = rgb(36, 34, 34), sy = 0.78, thick = 0.025 },
	})
	fitSignCanvas(s66FriezeR, 104)
	-- 1층 서측 성곽 앞 경사 흰색 골판 지붕 + 촘촘한 골판 리브(AUDIT.md Part 3 & PAIRS2/66 실측! canopyU1=0.0 으로 66W RaisedOffice +0.34m 이격, +14°: 벽 1.99m < 1층 창턱 2.18m, 도로쪽 1.37m)
	local canopyU0 = if hasShop then math.max(-6.8, door + 1.15) else -6.8
	local canopyU1 = 0.0
	if canopyU1 - canopyU0 > 2.5 then
		local cMid, cW = (canopyU0 + canopyU1) / 2, canopyU1 - canopyU0
		local polyCanopy = Dress.box(Wf, "DrivePolyCanopy", cMid, 1.68, 1.42, cW, 0.08, 2.55, {
			color = rgb(218, 220, 218),
			family = "roof_metal",
		})
		polyCanopy.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
		local ribPieces: { BasePart } = {}
		local nRibs = math.max(10, math.floor(cW / 0.45))
		for i = 0, nRibs do
			local ru = canopyU0 + cW * i / nRibs
			local rb = Dress.box(Wf, "PolyRib", ru, 1.73, 1.42, 0.045, 0.045, 2.55, {
				color = rgb(186, 190, 192),
				material = METAL,
			})
			rb.CFrame *= CFrame.Angles(math.rad(14), 0, 0)
			table.insert(ribPieces, rb)
		end
		weldPieces(Wf.parent, ribPieces, "PolyCanopyRibs", {
			color = rgb(186, 190, 192),
			material = METAL,
		}, false)
	end

	-- 동면(Ef, 강남14길 — lZaIAylA91:270 & DIwzSWXf7W:305 실측!):
	-- 좌(-u SSW) 유리 계단탑 + 세로 'IRIS' / 중앙 아치 로비('MOTEL IRIS') / 우(+u NNE) '모텔 주차장' 드라이브인
	local eh = Ef.width / 2
	Dress.box(Ef, "StairTowerGlass", -eh + 1.7, 5.4, 0.14, 3.0, 10.2, 0.08, {
		color = rgb(68, 108, 138),
		reflect = 0.24,
	})
	for _, tv in { 2.6, 5.4, 8.2 } do
		Dress.box(Ef, "StairMullionE", -eh + 1.7, tv, 0.19, 3.05, 0.10, 0.06, {
			color = INK,
			material = METAL,
		})
	end
	local s66EastV = Dress.sign(Ef, -eh + 4.1, 7.6, 0.18, 1.15, 4.2, nil, {
		{ text = "I\nR\nI\nS", color = rgb(124, 52, 46), sy = 0.88, thick = 0.025 },
	})
	fitSignCanvas(s66EastV, 168)
	local bw66 = if hasShop then 0.12 else 0
	Dress.box(Ef, "EastFascia", 1.8, 3.08, bw66 + 0.10, Ef.width - 4.0, 0.88, 0.20, trimStone)
	local s66EastL = Dress.sign(Ef, -0.8, 3.08, bw66 + 0.22, 5.4, 0.72, nil, {
		{ text = "MOTEL  IRIS", color = rgb(86, 40, 36), sy = 0.72, thick = 0.03 },
	})
	fitSignCanvas(s66EastL, 112)
	local s66EastR = Dress.sign(Ef, 5.5, 3.08, bw66 + 0.22, 5.0, 0.72, nil, {
		{ text = "모 텔  주 차 장", color = rgb(86, 40, 36), sy = 0.72, thick = 0.03 },
	})
	fitSignCanvas(s66EastR, 112)
	garageCurtain(Ef, 5.5, 4.9, 2.52, rgb(32, 88, 114), rgb(224, 224, 220), nil, bw66)
	-- 중앙 아치형 로비 입구 + 양쪽 반원 아치 창 + 화분(Side1F 바깥에 깔끔히 돌출)
	richDoor(Ef, -0.8, 1.55, 2.38, INK, rgb(56, 76, 92), bw66 + 0.02)
	for _, su in { -2.4, 0.8 } do
		win(Ef, su, 1.48, 1.25, 1.42, {
			frame = WHITE,
			glass = rgb(56, 76, 92),
			cols = 1,
			wOff = bw66 + 0.04,
			hood = "arch",
		})
	end
	for _, pu in { -3.5, 2.4, 8.4 } do
		Dress.box(Ef, "Plinth", pu, 0.44, bw66 + 0.12, 0.78, 0.88, 0.24, plinthBrown)
	end
	addPotPlant(Ef, -2.0, 0.02, bw66 + 0.48, rgb(138, 92, 74), 0.34, 0.48, "boxwood")
	addPotPlant(Ef, 0.4, 0.02, bw66 + 0.48, rgb(138, 92, 74), 0.34, 0.48, "boxwood")
	-- 실측 적백 입간판('아이리스 MOTEL / 1실 무인 주차장 입구', lNmk7o_s65:196)
	standingSign(Ef, 9.2, bw66 + 0.65, 0.56, 0.96, WHITE, rgb(156, 40, 40), {
		{
			text = "아이리스\nMOTEL",
			color = rgb(156, 36, 36),
			y = 0.36,
			sy = 0.54,
			thick = 0.025,
		},
		{ text = "주차장 입구", color = INK, y = 0.80, sy = 0.24 },
	})
	for _, pu in { -3.5, 1.3, 5.5, 9.2 } do
		Dress.box(Ef, "CastlePilasterE", pu, 7.0, 0.11, 0.44, 6.8, 0.16, trimStone)
	end
	for _, v in { 5.4, 8.5 } do
		for _, wu in { -1.1, 3.4, 7.3 } do
			win(Ef, wu, v, 1.5, 1.5, {
				frame = WHITE,
				glass = rgb(68, 96, 114),
				cols = 2,
				sill = whiteSill,
				hood = "arch",
				hoodColor = whiteHood,
			})
		end
	end
	addCCTV(Ef, 2.4, 2.92, bw66 + 0.02)
	addDownpipe(Ef, eh - 0.25, 0.08, TOP - 0.1, PIPE_GRAY, 0.08)

	-- 남·북 측면 + 옥상 설비
	for _, fSide in { Nf, Sf } do
		for _, v in { 5.4, 8.5 } do
			for _, wu in { -2.6, 2.6 } do
				win(fSide, wu, v, 1.45, 1.42, {
					frame = WHITE,
					glass = rgb(68, 96, 114),
					cols = 2,
					sill = whiteSill,
					hood = "arch",
					hoodColor = whiteHood,
					stain = false,
				})
			end
		end
	end
	addUtilityStack(Sf, -4.5, 0.08, 6.0, 0.08)
	addRoofGear(b, TOP, castleStone, rgb(124, 122, 118), { stairU = -1.0, tankU = 3.2 })
	addrPlate(Ef, -eh + 0.65, "66", bw66)
end

local function buildIrisForecourt66(model: Model)
	-- vw-016-046548 (465.4, 3.7, W=12.0 D=19.4, F=SSW, L=Wf=충효로 WNW, +u on Wf = SSW!):
	-- PAIRS/66.jpg & IdI66lLZgM:75 실측:
	--   * 북반부(F 깊이 9.8..19.4): 개방 포장 앞마당 + 회양목 생울타리(뒤편 성곽 100% 개방!)
	--   * 남반부(F 깊이 0.3..9.6): 실제 개방형 철골 H기둥 카케어 캐노피('버텍스 VERTEX' / 'all about your car life' / 'All That')!
	local b = safeOpen(model, { everything = true }, V(-0.28, 0, 0.96))
	if not b then
		return
	end
	local F = b.front -- 남향(W=12.0, +u=ESE)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(충효로, D=19.4, +u=SSW, -u=NNE)
	local h = b.W / 2
	local paveLook: Dress.Look = { color = rgb(146, 134, 128), family = "paving_block" }
	local concLook: Dress.Look = { color = rgb(142, 144, 144), family = "concrete_warm" }
	local curbLook: Dress.Look = { color = rgb(174, 172, 166), family = "concrete_warm" }
	local steelDark: Dress.Look = { color = rgb(36, 44, 46), family = "metal_panel" }
	local officeDark: Dress.Look = { color = rgb(34, 38, 44), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 54), family = "roof_metal" }

	-- 북측 개방 경사 앞마당(충효로에서 MOTEL IRIS 성곽 정면 완전 개방 + 일체형 경사 포장·화강석 계단·마당 수목 — AUDIT.md 실측!)
	Dress.mass(F, "ForecourtPave", -h + 0.1, h - 0.1, 0, 0.08, 0.1, b.D - 0.1, paveLook)
	-- 일체형 솔리드 경사 포장(WedgePart π회전: 도로쪽 w=-1.0 y=0.08 → 성곽쪽 w=-10.8 y=0.42, 하부 공백 0!)
	local slopeWedge = Instance.new("WedgePart")
	slopeWedge.Name = "ForecourtSlope"
	slopeWedge.Anchored = true
	slopeWedge.CanTouch = false
	slopeWedge.Color = rgb(146, 134, 128)
	slopeWedge.Material = CONCRETE
	slopeWedge.Size = V(7.0, 0.34, 9.8) * SPM
	slopeWedge.CFrame = Wf.cf * CFrame.new(V(-5.9, 0.25, -5.9) * SPM) * CFrame.Angles(0, math.pi, 0)
	slopeWedge.Parent = Wf.parent
	-- 성곽 진입 화강석 3단 계단(지면 y=0.06 까지 완전 접지, 경사면 u=-2.4 와 비중첩!) + 상부 참(ForecourtLanding)
	for st = 1, 3 do
		local topY = 0.08 + st * 0.11
		local stepH = topY - 0.06
		Dress.box(
			Wf,
			"ForecourtStep" .. st,
			-1.15,
			0.06 + stepH / 2,
			-1.175 - st * 0.45,
			2.50,
			stepH,
			0.45,
			curbLook,
			true
		)
	end
	Dress.box(Wf, "ForecourtLanding", -1.15, 0.24, -6.775, 2.50, 0.36, 8.05, paveLook, true)
	Dress.box(Wf, "ForecourtCurb", -5.9, 0.18, -0.35, 7.0, 0.34, 0.24, curbLook, true)
	-- 사유지 안쪽 화단 생울타리(성곽·흰 골판지붕 앞 연속 회양목 띠!) + 마당 수목 3그루(계단 진입 통로 [-2.4..+0.1] 완전 개방, 충효로 공공 보도·가로수 미접촉!)
	for _, su in { -8.6, -7.2, -5.8, -4.4, -3.0 } do
		placeShrubFace(Wf, su, 0.07, -0.68, V(1.38, 0.68, 0.56), rgb(54, 90, 44), "boxwood")
	end
	placeCourtyardTree(Wf, -7.8, 0.12, -2.8, "Tree_Deciduous", 4.6, 0.8)
	placeCourtyardTree(Wf, -5.2, 0.14, -3.2, "Tree_Deciduous__2", 4.9, 2.1)
	placeCourtyardTree(Wf, -2.9, 0.15, -3.6, "Tree_Deciduous", 4.4, 1.4)

	-- 남반부(F 깊이 0.3..9.4): 실제 개방형 철골 카케어 캐노피(#220 #3 — 닫힌 검은 박스 완전 제거!)
	Dress.mass(F, "ServiceFloor", -h + 0.3, h - 0.3, 0.08, 0.14, 0.3, 9.4, concLook)
	for _, lu in { -2.0, 2.0 } do
		Dress.box(F, "BayGuideLine", lu, 0.15, -4.8, 0.10, 0.015, 7.6, { color = GAS_YELLOW })
	end
	-- 개방형 세차·틴팅 베이 내부 실차 검은 세단 배치(PAIRS2/66 실측!)
	if Vehicles.hasMesh("sedan", 3) then
		local carPos = F.cf
			* CFrame.new(V(-1.6, 0.14, -4.6) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		local bayCar = Vehicles.parkedVehicle("sedan", 1469, carPos, F.parent, 3)
		bayCar.Name = "VertexBayCar"
	end
	-- 철골 H기둥 7개(개방형 베이 전면·중앙 열 — RaisedOffice 내부 매몰 0건!)
	for _, cu in { -h + 0.45, -1.6, 2.2 } do
		for _, cd in { 0.55, 8.95 } do
			Dress.box(F, "CanopyCol", cu, 1.85, -cd, 0.22, 3.45, 0.22, steelDark, true)
		end
	end
	Dress.box(F, "CanopyColSE", h - 0.45, 1.85, -0.55, 0.22, 3.45, 0.22, steelDark, true)
	-- 상부 개방형 철골 캐노피 지붕(v=3.45..4.05) + 실내 천장 LED 조명 바 3개
	Dress.box(F, "CanopyRoof", 0, 3.72, -4.8, b.W - 0.5, 0.56, 9.1, roofDark, true)
	for _, lu in { -3.4, 0.2, 3.4 } do
		Dress.box(F, "BayLight", lu, 3.40, -4.8, 0.22, 0.06, 6.4, {
			color = rgb(236, 242, 248),
			material = Enum.Material.Neon,
		})
	end
	-- 동측 뒤쪽 얇은 작업실 뒷벽(d=0.4..5.2) + 북동 모서리 한 단 높은 경사 사무실(d=5.2..9.3, 비중첩!)
	Dress.mass(F, "RearBayWall", h - 1.35, h - 0.35, 0.14, 3.45, 0.4, 5.2, officeDark)
	Dress.mass(F, "RaisedOffice", 1.2, h - 0.35, 0.14, 4.75, 5.2, 9.3, officeDark)
	local offRoof =
		Dress.box(F, "RaisedOfficeRoof", 3.4, 4.92, -7.25, 5.2, 0.16, 4.4, roofDark, true)
	offRoof.CFrame *= CFrame.Angles(math.rad(-8), 0, 0)
	win(F, 3.2, 1.85, 2.4, 1.65, {
		frame = INK,
		glass = rgb(58, 78, 94),
		cols = 2,
		wOff = -5.15,
		stain = false,
	})

	-- 서측(Wf, 충효로 정면 — PAIRS2/66.jpg & AUDIT.md Part 3 실측! 진입로 오른쪽 남반부 u=+0.3..+9.4 에만 배치, 성곽 정면 완전 개방):
	-- 좌측(u=+0.25..+3.65): 검은 경사 박공 지붕 캐노피 후드 / 우측(u=+3.68..+9.42): 파란 '버텍스 VERTEX' 간판(76% 글자!) / 하단 전폭: 녹색 밸런스('all about your car life' + 컬러 'All That')
	local gableWedge = Instance.new("WedgePart")
	gableWedge.Name = "VertexBlackGable"
	gableWedge.Anchored = true
	gableWedge.CanTouch = false
	gableWedge.Color = rgb(34, 38, 44)
	gableWedge.Material = METAL
	gableWedge.Size = V(4.40, 0.78, 3.40) * SPM
	gableWedge.CFrame = Wf.cf
		* CFrame.new(V(1.95, 4.37, -2.45) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	gableWedge.Parent = Wf.parent
	Dress.box(Wf, "VertexSignCase", 6.55, 3.92, -0.32, 5.75, 0.88, 0.22, {
		color = rgb(22, 74, 142),
		material = METAL,
	})
	local s66Vertex = Dress.sign(Wf, 6.55, 3.92, -0.18, 5.55, 0.78, rgb(28, 94, 174), {
		{
			text = '<font color="#E6F4FF">버텍스</font>  <font color="#FFFFFF">VERTEX</font>',
			color = WHITE,
			sy = 0.76,
			thick = 0.03,
		},
	})
	fitSignCanvas(s66Vertex, 116)
	Dress.box(Wf, "GreenValance", 4.85, 3.12, -0.30, 9.15, 0.64, 0.16, {
		color = rgb(28, 66, 54),
		material = METAL,
	})
	local s66ValL = Dress.sign(Wf, 2.5, 3.12, -0.20, 4.4, 0.50, nil, {
		{ text = "all about your car life", color = rgb(218, 228, 220), sy = 0.68 },
	})
	fitSignCanvas(s66ValL, 96)
	local s66ValR = Dress.sign(Wf, 7.1, 3.12, -0.20, 3.8, 0.56, nil, {
		{
			text = '<font color="#E04E4E">All</font> <font color="#58BCE2">That</font>',
			color = WHITE,
			sy = 0.78,
			thick = 0.025,
		},
	})
	fitSignCanvas(s66ValR, 108)
	-- 앞마당 입간판 + 라바콘 2개
	local s66Stand = standingSign(Wf, 1.0, 0.35, 0.68, 0.96, rgb(218, 218, 214), rgb(64, 68, 74), {
		{ text = "버텍스\n틴팅·세차", color = rgb(26, 78, 148), sy = 0.72, thick = 0.02 },
	})
	fitSignCanvas(s66Stand, 120)
	roadCone(Wf, -0.2, 0.35)
	roadCone(Wf, 9.0, 0.35)
end

Gangnam14["강남14길 66"] = function(model: Model)
	dressAll(model, "강남14길 66", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-016-046548" or (bid ~= "vw-017-014821" and modelPosM(m).X < 472) then
			buildIrisForecourt66(m)
		else
			buildMotelIris66(m)
		end
	end)
end

-- ============================================================================
-- 12. 강남14길 76 (vw-018-013302): 5층 'H MOTEL'.
-- 실측 핵심(PAIRS/76.jpg · rVRjs8y3Pq:275 · m_3rSVwqzB:305 · 8A756XW4vF:110):
--   * 동측(강남14길): 로즈브라운 화강석 1층(수동 줄눈 0) + 남측 돌출 석재 담장 대형 현수막('Best of the Best H MOTEL / 스파·안마기 제공 / 펜션형') +
--     'P 주차장' 드라이브인(바닥 노란 화살표) + 우산형 아치 금속 엠블럼 & 'H MOTEL' + 객실 6구 발광 액자 +
--     '모텔입구' + 자갈 화단·회양목 + 노란 곰 볼라드 2개! 2~5층 다크 차콜 + 3단 적갈색 바로크 창 페디먼트!
--   * 서측(충효로, 8A756XW4vF:110): 북측(-u) 돌출 5층 발코니 탑(로즈테라코타 수직 스팬드럴 + JulietRail + 적색 'H') + 옥상 'MOTEL'!
--   * 남측(Sf, PAIRS/76.jpg): 코너 후퇴 발코니 + 검은 난간(JulietRailS)!
-- 근거: PAIRS/76.jpg · zuiAo_q71s:250 · rVRjs8y3Pq:275 · m_3rSVwqzB:305 · 8A756XW4vF:110 · PXRwM01Dbe:120
-- ============================================================================
Gangnam14["강남14길 76"] = function(model: Model)
	-- AUDIT.md Part 3 & PAIRS2/76 실측: 1층 적갈색 벽돌 기단 + 2단 몰딩 + 3×2m 보라·청색 모텔 간판판 + 남측 녹슨 흰 골판 창고·개나리! (노란 곰돌이 볼라드 완전 제거)
	local baseBrown: Dress.Look = { color = rgb(138, 76, 66), family = "brick_red" }
	local upperSlate: Dress.Look = { color = rgb(74, 76, 80), family = "slate_stone" }
	local sideBeige: Dress.Look = { color = rgb(156, 146, 138), family = "stucco_cream" }
	local roseAccent: Dress.Look = { color = rgb(176, 84, 88), family = "metal_panel" }
	local bronzeLook: Dress.Look = { color = rgb(172, 138, 96), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 5.4, 3.7, baseBrown)
	if not b then
		return
	end
	local F = b.front -- 동측(강남14길, W=21.9, +u=N)
	local Wf = faceToward(b, V(-1, 0, 0)) -- 서측(충효로, W=21.9, +u=S, -u=N!)
	local Sf = faceToward(b, V(0, 0, 1)) -- 남측(D=16.6, +u=E)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북측(D=16.6, +u=W)
	local h, TOP = b.W / 2, 16.8

	Dress.mass(F, "UpperMass", -h, h, 3.7, TOP, 0, b.D, upperSlate)
	Dress.parapet(b, TOP, 0.56, upperSlate, rgb(48, 46, 48))

	-- 동측(강남14길) 1층: 로즈브라운 화강석 + 몰딩 두겁 + 남측 대형 현수막 + 'P 주차장' + 'H MOTEL' + 6구 객실액자 + '모텔입구' + 곰 볼라드
	if hasShop then
		frontShopWall(
			F,
			h,
			3.7,
			true,
			r0,
			r1,
			door,
			-h + 0.8,
			h - 0.8,
			0.20,
			2.48,
			baseBrown,
			INK,
			rgb(52, 62, 72)
		)
		shopDoorTrim(F, door, INK, rgb(44, 42, 44), false)
	end
	local fw76 = if hasShop then 0.14 else 0
	Dress.box(F, "BaseCornice", 0, 3.58, fw76 + 0.10, b.W + 0.24, 0.18, 0.26, {
		color = rgb(104, 72, 64),
		family = "stone_light",
	})
	Dress.box(F, "BaseCorniceTop", 0, 3.74, fw76 + 0.13, b.W + 0.34, 0.16, 0.34, {
		color = rgb(86, 58, 52),
		family = "stone_light",
	})
	garageCurtain(
		F,
		-2.4,
		4.5,
		2.56,
		rgb(36, 98, 84),
		rgb(26, 44, 48),
		if hasShop then door else nil,
		fw76
	)
	-- 주차장 바닥 노란 진입 화살표(m_3rSVwqzB:305 실측)
	Dress.box(
		F,
		"ParkArrowShaft",
		-2.4,
		0.025,
		fw76 + 0.85,
		0.22,
		0.015,
		1.35,
		{ color = GAS_YELLOW }
	)
	Dress.box(
		F,
		"ParkArrowHead",
		-2.4,
		0.025,
		fw76 + 0.24,
		0.58,
		0.015,
		0.26,
		{ color = GAS_YELLOW }
	)
	local s76Park = Dress.sign(F, -2.4, 3.12, fw76 + 0.055, 3.8, 0.58, rgb(32, 28, 30), {
		{
			text = '<font color="#D84646">P</font> <font color="#F4F4F0">주차장</font>',
			color = WHITE,
			sy = 0.74,
			thick = 0.025,
		},
	})
	fitSignCanvas(s76Park, 108)
	-- 중앙 우산/아치형 금속 엠블럼 + 'H MOTEL' + 객실 쇼케이스 발광 띠(6→2파트 통합!) + 적갈색 화강석 단
	Dress.box(F, "UmbrellaStem", 1.25, 2.32, fw76 + 0.035, 0.07, 0.82, 0.06, bronzeLook)
	Dress.box(F, "UmbrellaArc", 1.25, 2.66, fw76 + 0.035, 0.92, 0.22, 0.06, bronzeLook)
	local s76Name = Dress.sign(F, 2.55, 2.18, fw76 + 0.04, 2.55, 0.62, nil, {
		{ text = "H MOTEL", color = rgb(212, 178, 134), sy = 0.74, thick = 0.025 },
	})
	fitSignCanvas(s76Name, 108)
	Dress.box(
		F,
		"PhotoBand",
		1.95,
		1.38,
		fw76 + 0.03,
		3.65,
		0.92,
		0.06,
		{ color = rgb(26, 28, 32) }
	)
	Dress.box(F, "RoomFrame", 1.95, 1.58, fw76 + 0.068, 3.12, 0.32, 0.02, {
		color = rgb(134, 96, 118),
		material = Enum.Material.Neon,
	})
	Dress.box(F, "RoomFrame", 1.95, 1.18, fw76 + 0.068, 3.12, 0.32, 0.02, {
		color = rgb(84, 108, 128),
		material = Enum.Material.Neon,
	})
	Dress.box(F, "ShowcaseLedge", 1.95, 0.44, fw76 + 0.14, 3.85, 0.88, 0.28, baseBrown)
	-- 우측 '모텔입구' + 자갈 화단 + 회양목
	local s76Entry = Dress.sign(F, 6.2, 3.12, fw76 + 0.055, 3.4, 0.58, rgb(32, 28, 30), {
		{ text = "모텔입구", color = WHITE, sy = 0.72, thick = 0.025 },
	})
	fitSignCanvas(s76Entry, 108)
	Dress.box(F, "CobblePlanter", 8.3, 0.22, fw76 + 0.31, 2.8, 0.44, 0.62, {
		color = rgb(148, 146, 142),
		material = Enum.Material.Cobblestone,
	}, true)
	for _, su in { 7.6, 8.9 } do
		placeShrubFace(F, su, 0.42, fw76 + 0.32, V(0.95, 0.65, 0.58), rgb(52, 84, 42), "boxwood")
	end
	-- 남측 3×2m 보라·청색 모텔 간판판(PAIRS2/76 & AUDIT.md Part 3 실측: 적벽돌 위 3×2m, 좌 시안블루 띠 + 보라 상판 + 남색 하단 띠, 0겹침, 사진·전화번호·곰볼라드 0!) + 하부 적색 점검구
	Dress.box(F, "BannerFrame", -h + 2.8, 1.92, fw76 + 0.04, 3.12, 2.12, 0.08, {
		color = rgb(44, 42, 48),
		material = METAL,
	})
	Dress.box(F, "BannerBlueAccent", -h + 1.48, 1.92, fw76 + 0.10, 0.36, 2.00, 0.10, {
		color = rgb(44, 148, 206),
	})
	local s76Purple = Dress.sign(F, -h + 2.98, 2.14, fw76 + 0.10, 2.64, 1.56, rgb(110, 80, 158), {
		{ text = "Best of the Best", color = rgb(214, 224, 242), y = 0.15, sy = 0.18 },
		{ text = "H MOTEL", color = WHITE, y = 0.49, sy = 0.46, thick = 0.03 },
		{
			text = "스파 · 안마기 제공",
			color = rgb(232, 214, 96),
			y = 0.84,
			sy = 0.22,
			thick = 0.02,
		},
	})
	fitSignCanvas(s76Purple, 164)
	local s76Navy = Dress.sign(F, -h + 2.98, 1.14, fw76 + 0.10, 2.64, 0.44, rgb(38, 48, 118), {
		{ text = "펜션형 (각종행사 및 단체)", color = WHITE, sy = 0.68 },
	})
	fitSignCanvas(s76Navy, 96)
	Dress.box(F, "UtilityHatch76", -h + 2.8, 0.02, fw76 + 0.56, 0.92, 0.08, 0.56, {
		color = rgb(146, 54, 48),
		material = METAL,
	})
	addCCTV(F, 4.2, 3.18, fw76 + 0.02)

	-- 동측 2~5층: 4×4 창 + 3단 적갈색 바로크 창 페디먼트 + 옥상 'H MOTEL'
	for _, v in { 5.4, 8.6, 11.8, 15.0 } do
		for _, wu in { -7.6, -2.5, 2.5, 7.6 } do
			win(F, wu, v, 1.65, 1.32, {
				frame = WHITE,
				glass = rgb(70, 86, 100),
				cols = 2,
				sill = rgb(138, 104, 94),
				hood = "baroque",
				hoodColor = rgb(138, 96, 86),
			})
		end
	end
	local s76Roof = Dress.sign(F, 0, TOP + 1.08, 0.10, 6.6, 1.12, rgb(42, 38, 42), {
		{ text = "H  MOTEL", color = WHITE, sy = 0.76, thick = 0.03 },
	})
	fitSignCanvas(s76Roof, 116)

	-- 서측(Wf, 충효로 면 — 8A756XW4vF:110 실측!, -u=N 북측 돌출 5층 테라코타 발코니 탑 + 옥상 'MOTEL'!)
	local wh = Wf.width / 2
	Dress.wall(Wf, "WestBase1F", -wh, wh, 0, 3.7, 0.12, baseBrown)
	local towerU = -wh + 2.6
	Dress.box(
		Wf,
		"WestTower76",
		towerU,
		(3.7 + TOP + 1.6) / 2,
		0.24,
		4.4,
		TOP - 2.1,
		0.52,
		upperSlate
	)
	for _, tv in { 5.4, 8.6, 11.8, 15.0 } do
		Dress.box(Wf, "TowerRosePanel", towerU - 0.9, tv, 0.52, 1.85, 2.25, 0.08, roseAccent)
		Dress.box(
			Wf,
			"TowerAlcove",
			towerU + 1.0,
			tv,
			0.505,
			1.65,
			2.10,
			0.04,
			{ color = rgb(36, 38, 42) }
		)
		weldedRail(Wf, "JulietRailW", towerU + 1.0, tv - 1.02, 0.56, 1.68, 0.88, 7, {
			color = INK,
			material = METAL,
		}, false, false)
	end
	local s76WestH = Dress.sign(Wf, towerU - 0.9, TOP + 0.45, 0.56, 1.75, 2.15, rgb(164, 54, 58), {
		{ text = "H", color = WHITE, sy = 0.82, thick = 0.03 },
	})
	fitSignCanvas(s76WestH, 128)
	for _, v in { 5.4, 8.6, 11.8, 15.0 } do
		for _, wu in { -3.2, 1.2, 5.4, 8.8 } do
			win(Wf, wu, v, 1.48, 1.32, {
				frame = WHITE,
				glass = rgb(70, 86, 100),
				cols = 2,
				sill = rgb(138, 104, 94),
				hood = "baroque",
			})
		end
	end
	local s76WestRoof = Dress.sign(Wf, 3.8, TOP + 1.08, 0.10, 5.2, 1.08, rgb(42, 38, 42), {
		{ text = "MOTEL", color = rgb(212, 118, 98), sy = 0.76, thick = 0.03 },
	})
	fitSignCanvas(s76WestRoof, 116)

	-- 남측(Sf, PAIRS2/76.jpg 코너 발코니 + 수직 유리띠 + 남측 경사면 개나리·흰 골판 컨테이너 창고!) & 북측(Nf)
	Dress.box(Sf, "SouthSideClad", 0, (3.7 + TOP) / 2, 0.03, Sf.width, TOP - 3.7, 0.06, sideBeige)
	-- PAIRS2/76 우상단: 코너 발코니 옆 수직 다크 유리창 열
	glazing(Sf, 1.8, 4.4, 3.85, TOP - 0.35, 2, INK, rgb(58, 72, 84), true, 0.09)
	for _, v in { 5.4, 8.6, 11.8, 15.0 } do
		for _, wu in { -3.8, -0.4 } do
			win(
				Sf,
				wu,
				v,
				1.55,
				1.32,
				{ frame = WHITE, glass = rgb(70, 86, 100), cols = 2, wOff = 0.075 }
			)
		end
		for _, wu in { -3.2, 3.2 } do
			win(
				Nf,
				wu,
				v,
				1.55,
				1.32,
				{ frame = WHITE, glass = rgb(70, 86, 100), cols = 2, stain = false }
			)
		end
		-- 남측 코너 발코니 난간(PAIRS2/76.jpg 실측, JulietRailS 명칭 사용!)
		Dress.box(Sf, "CornerLedgeS", 6.2, v - 0.68, 0.36, 2.4, 0.18, 0.68, sideBeige)
		weldedRail(Sf, "JulietRailS", 6.2, v - 0.59, 0.66, 2.36, 0.86, 9, {
			color = INK,
			material = METAL,
		}, false, false)
	end
	-- AUDIT.md & PAIRS2/76 좌측 실측: 남측 틈새(u_Sf=+5.35..+8.40, w_Sf=+0.30..+8.85 — 4430 +0.35m·Drive76 +0.17m·보도 +1.74m 완전 이격!)
	-- 블록 옹벽 + 잔디 경사 둑(-pi/2 회전: 동측 강남14길 쪽으로 완만히 하강, Drive76 w_Sf<=1.20 및 4430 u_Sf<=5.00 완전 이격!)
	Dress.box(Sf, "RetainBlockWall76", 6.65, 0.80, 0.55, 2.50, 1.68, 0.28, {
		color = rgb(138, 136, 132),
		family = "concrete_warm",
	}, true)
	Dress.box(Sf, "SouthSlopeUpper", 6.65, 0.44, 4.78, 2.58, 0.92, 7.95, {
		color = rgb(86, 102, 54),
		material = Enum.Material.Grass,
	}, true)
	local bankWedge = Instance.new("WedgePart")
	bankWedge.Name = "SouthSlopeBank"
	bankWedge.Anchored = true
	bankWedge.CanTouch = false
	bankWedge.Color = rgb(90, 106, 58)
	bankWedge.Material = Enum.Material.Grass
	bankWedge.Size = V(7.40, 0.92, 0.90) * SPM
	bankWedge.CFrame = Sf.cf
		* CFrame.new(V(8.39, 0.44, 5.05) * SPM)
		* CFrame.Angles(0, -math.pi / 2, 0)
	bankWedge.Parent = Sf.parent
	-- 경사면 황금 개나리(forsythia) 및 녹색 관목(PAIRS2/76 좌측 실측, 구형 0건!)
	placeShrubFace(Sf, 6.75, 0.86, 1.65, V(1.65, 1.48, 1.50), rgb(236, 200, 28), "azalea")
	placeShrubFace(Sf, 7.55, 0.84, 2.55, V(1.52, 1.32, 1.40), rgb(230, 192, 24), "hedge")
	placeShrubFace(Sf, 6.15, 0.86, 2.45, V(1.15, 0.92, 1.05), rgb(64, 96, 46), "boxwood")
	placeShrubFace(Sf, 7.65, 0.84, 1.15, V(1.10, 0.68, 0.95), rgb(74, 104, 52), "fern")
	-- 경사 위 거친 흰색 골판 창고 + 녹물 얼룩(rust streaks) + 어두운 우측 개방 출입구 + 상부 가로 리브 창고(AUDIT.md Part 3 & PAIRS2/76 실측!)
	local contWhite: Dress.Look = { color = rgb(200, 198, 190), family = "metal_panel" }
	local contRib: Dress.Look = { color = rgb(154, 156, 152), material = METAL }
	local contRoof: Dress.Look = { color = rgb(156, 160, 162), family = "roof_metal" }
	local rustDark: Dress.Look = {
		color = rgb(122, 78, 50),
		material = Enum.Material.CorrodedMetal,
	}
	local rustLight: Dress.Look = {
		color = rgb(138, 96, 66),
		material = Enum.Material.CorrodedMetal,
	}
	Dress.box(Sf, "WhiteContainer76", 6.68, 2.18, 6.00, 2.56, 2.56, 5.25, contWhite, true)
	Dress.box(Sf, "WhiteContainerRoof76", 6.68, 3.50, 6.00, 2.68, 0.10, 5.38, contRoof, true)
	-- 강남14길(동측)을 바라보는 컨테이너 정면(u_Sf = +7.96) 거친 골판 리브 + 수직 녹물 얼룩 + 하단 흙튐 + 좌 흰 철문 + 우 어두운 개구부
	local contFace: Dress.Face = {
		cf = Sf.cf * CFrame.new(V(7.96, 0, 6.00) * SPM) * CFrame.Angles(0, math.pi / 2, 0),
		width = 5.25,
		parent = Sf.parent,
	}
	weldedRibs(contFace, "ContainerSeams76", -2.48, 2.48, 0.94, 3.42, 0.025, 22, contRib, false)
	for sIdx, st in
		{
			{ -1.10, 2.75, 0.18, 1.32, rustDark },
			{ -0.42, 2.45, 0.24, 1.92, rustLight },
			{ 0.18, 2.86, 0.16, 1.08, rustDark },
			{ 0.72, 2.52, 0.28, 1.78, rustLight },
			{ 1.24, 2.80, 0.18, 1.22, rustDark },
			{ -2.46, 2.68, 0.18, 1.44, rustLight },
		}
	do
		Dress.box(
			contFace,
			"RustStreak76_" .. sIdx,
			st[1],
			st[2],
			0.036,
			st[3],
			st[4],
			0.014,
			st[5]
		)
	end
	Dress.box(contFace, "RustBase76", 0, 1.08, 0.034, 5.18, 0.34, 0.014, {
		color = rgb(122, 114, 98),
		material = Enum.Material.CorrodedMetal,
	})
	Dress.box(contFace, "ContainerDoor76", -1.75, 1.98, 0.04, 0.96, 2.02, 0.04, {
		color = rgb(206, 208, 204),
		material = METAL,
	})
	Dress.box(contFace, "ContainerDoorFrame76", -1.75, 1.98, 0.03, 1.06, 2.10, 0.03, contRib)
	Dress.box(contFace, "ContainerHandle76", -1.42, 1.94, 0.08, 0.04, 0.16, 0.05, {
		color = INK,
		material = METAL,
	})
	-- 우측(북단, 개나리 바로 옆) 어두운 창고 개구부(PAIRS2/76 실측!)
	Dress.box(contFace, "ContainerAlcove76", 1.98, 2.04, 0.04, 0.92, 2.16, 0.03, {
		color = rgb(24, 24, 26),
	})
	-- 상단 가로 리브 거친 흰색 금속창고 + 풍화 얼룩(PAIRS2/76 컨테이너 위로 솟아 보이는 상부 창고!)
	Dress.box(Sf, "UpperShed76", 6.45, 4.30, 5.65, 2.05, 1.56, 3.95, {
		color = rgb(190, 192, 190),
		family = "metal_panel",
	}, true)
	local upperShedFace: Dress.Face = {
		cf = Sf.cf * CFrame.new(V(7.48, 0, 5.65) * SPM) * CFrame.Angles(0, math.pi / 2, 0),
		width = 3.95,
		parent = Sf.parent,
	}
	weldedRibs(upperShedFace, "UpperShedRibs76", -1.85, 1.85, 3.58, 5.02, 0.025, 12, contRib, true)
	Dress.box(upperShedFace, "UpperShedStain76", 0.92, 4.58, 0.034, 0.88, 0.56, 0.014, {
		color = rgb(124, 118, 110),
		material = Enum.Material.CorrodedMetal,
	})
	addUtilityStack(Sf, -6.4, 0.08, 6.8, 0.08)
	addDownpipe(F, -h + 0.25, 0.08, TOP - 0.1, INK, 0.08)
	addDownpipe(F, h - 0.25, 0.08, TOP - 0.1, INK, 0.08)
	addRoofGear(b, TOP, upperSlate, rgb(48, 46, 48), { stairU = -5.5, tankU = 5.2 })
	addrPlate(F, h - 0.65, "76", fw76)
end

-- ============================================================================
-- 13. 강남14길 81 (vw-019-016367): 4층 수직 플루팅 모던 회색 상가('풍부 한우갈비' + 개방형 1층 주차 베이 +
-- 2~4층 남측 개방형 검은 철골 포털 프레임 + 삼색줄 흰색 롤업 셔터 + 북측 후퇴 계단실).
-- PAIRS/Gangnam14__강남14길_81.jpg 실측 대조 전면 재건축!
-- 근거: PAIRS/81.jpg · xlB5q_biX6:105 · m_3rSVwqzB:135 · RVfULeQuxw:220 · zTYbk1SH__:170 · 2yrNOjOd1K:75 · hcoN0LIqdl:55
-- ============================================================================
Gangnam14["강남14길 81"] = function(model: Model)
	-- AUDIT.md Part 3 & PAIRS2/81 실측: 크림 패널 + 어두운 세로 줄눈 + 2·3층 깊은 청색 유리 + 반쯤 내린 롤러 격자 셔터 + 우측 적벽돌 기둥
	local flutePanel: Dress.Look = { color = rgb(192, 186, 174), family = "concrete_warm" }
	local fluteRib: Dress.Look = { color = rgb(54, 58, 64), material = METAL }
	local plinthConcrete: Dress.Look = { color = rgb(148, 148, 144), family = "concrete_warm" }
	local steelBeam: Dress.Look = { color = rgb(34, 38, 44), material = METAL }
	local brickPier: Dress.Look = { color = rgb(126, 68, 56), family = "brick_red" }
	local shutterWhite: Dress.Look = { color = rgb(198, 198, 194), family = "metal_panel" }
	local tealGlass = rgb(56, 94, 120)
	local deepBlueGlass = rgb(36, 76, 116)

	local b = safeOpen(model, { everything = true }, V(-0.93, 0, -0.36))
	if not b then
		return
	end
	local F = b.front -- 서면(강남14길, W=14.6, +u=SSW 남쪽 셔터/철골, -u=NNE 북쪽 한우갈비 코너!)
	local Nf = faceToward(b, V(0, 0, -1)) -- 북면(강남13길, D=12.3, +u=WNW 서코너 유리, -u=ESE 계단실!)
	local Sf = faceToward(b, V(0, 0, 1)) -- 남면(D=12.3, +u=ESE)
	local Ef = b.back -- 동면(후면, W=14.6, +u=NNE)
	local h, TOP = b.W / 2, 13.6
	local upperSplit = 1.9 -- u = -h..+1.9(9.2m) 4층 본동, u = +1.9..+h(5.4m) 1층 데크 + 2~4층 개방형 검은 철골 프레임!

	-- 1층 본체(실제 개방형 1층 주차 베이 u=-0.1..+4.7, 깊이 0..6.4m 뚫린 3블록 구성!)
	Dress.mass(F, "GroundNorth", -h, -0.1, 0, 3.5, 0, b.D, flutePanel)
	Dress.mass(F, "GroundGarageBack", -0.1, 4.7, 0, 3.5, 6.4, b.D, flutePanel)
	Dress.mass(F, "GroundGarageTop", -0.1, 4.7, 2.74, 3.5, 0, 6.4, flutePanel)
	Dress.mass(F, "GroundSouth", 4.7, h, 0, 3.5, 0, b.D, flutePanel)
	-- 주차 베이 내부 바닥 + 사유지 황토빛(tan) 문턱·진입 포장(Drive81_SetbackPad 와 0겹침!) + 천장 형광등 + 다크 인방·트랙 + 다크 방범 셔터 그릴 + 내부 주차 실차
	Dress.mass(F, "GarageFloor", -0.1, 4.7, 0, 0.06, 0, 6.4, {
		color = rgb(98, 100, 102),
		material = CONCRETE,
	})
	Dress.box(F, "TanGaragePave", 2.3, 0.025, -0.45, 4.78, 0.09, 1.38, {
		color = rgb(156, 134, 112),
		family = "paving_block",
	})
	Dress.box(F, "GarageCeilingLight", 2.3, 2.70, -3.2, 2.4, 0.06, 0.22, {
		color = rgb(236, 240, 244),
		material = Enum.Material.Neon,
	})
	Dress.box(F, "GarageLintel81", 2.3, 2.82, 0.08, 4.96, 0.16, 0.18, steelBeam)
	for _, tu in { -0.06, 4.66 } do
		Dress.box(F, "GarageTrack81", tu, 1.38, 0.06, 0.10, 2.74, 0.12, steelBeam)
	end
	-- 반쯤 내린 금속 롤러 격자 셔터(가로 6줄 + 세로 14줄 교차 격자, 1.66..2.74m — 내부 세단 지붕 1.50m 위 +0.16m 이격!)
	local grilleLook: Dress.Look = { color = rgb(54, 58, 64), material = METAL }
	local gPieces: { BasePart } = {}
	for gi = 0, 5 do
		local py = 1.66 + 1.06 * gi / 5
		table.insert(
			gPieces,
			Dress.box(F, "GrilleH", 2.3, py, 0.08, 4.74, 0.036, 0.036, grilleLook)
		)
	end
	for gj = 0, 14 do
		local pu = -0.04 + 4.68 * gj / 14
		table.insert(
			gPieces,
			Dress.box(F, "GrilleV", pu, 2.19, 0.08, 0.028, 1.06, 0.032, grilleLook)
		)
	end
	weldPieces(F.parent, gPieces, "GarageGrille", grilleLook, false)
	-- 개방형 1층 주차 베이 안쪽 실제 주차 검은 세단(PAIRS2/81 실측: 검은 세단이 후면주차되어 셔터 아래로 보임!)
	if Vehicles.hasMesh("sedan", 3) then
		local carCF = F.cf * CFrame.new(V(2.35, 0.06, -3.20) * SPM) * CFrame.Angles(0, math.pi, 0)
		local garCar = Vehicles.parkedVehicle("sedan", 1484, carCF, F.parent, 3)
		garCar.Name = "GarageParkedCar81"
	end
	-- 주차장 우측(+4.82) 노란 방호 볼라드 + 노란 가스 보호대
	Dress.box(F, "YellowBollard", 4.82, 0.44, 0.22, 0.16, 0.88, 0.16, {
		color = GAS_YELLOW,
		material = METAL,
	}, true)
	Dress.box(F, "GarageGasPipe", 4.82, 1.75, 0.12, 0.06, 2.65, 0.06, {
		color = rgb(186, 190, 194),
		material = METAL,
	})

	-- 1층 좌측(-u 북쪽 코너): '풍부 한우갈비' 검정 루버 입구 + 화분 3개 + 2단 청회색 상가창 2개 + 81 번호판·적색 소화전 표찰
	Dress.box(F, "GalbiSurround", -6.15, 1.72, 0.06, 2.30, 3.44, 0.12, {
		color = rgb(36, 38, 42),
		material = METAL,
	})
	weldedRibs(F, "GalbiLouvres", -4.98, -4.52, 0.12, 3.35, 0.10, 18, steelBeam, true)
	richDoor(F, -6.15, 1.48, 2.28, INK, rgb(44, 52, 56), 0.13)
	local s81Main = Dress.sign(F, -6.15, 2.66, 0.16, 2.05, 0.56, nil, {
		{ text = "풍부 한우갈비", color = rgb(216, 134, 128), sy = 0.72, thick = 0.025 },
	})
	fitSignCanvas(s81Main, 108)
	for idx, pu in { -4.45, -4.05, -3.65 } do
		addPotPlant(F, pu, 0.02, 0.36, rgb(172, 174, 172), 0.26 + idx * 0.03, 0.24, "pot_plant")
	end
	Dress.box(F, "PlinthLeft81", -2.30, 0.36, 0.06, 4.45, 0.72, 0.12, plinthConcrete)
	for _, wu in { -3.55, -1.55 } do
		win(F, wu, 1.98, 1.60, 2.38, {
			frame = INK,
			glass = tealGlass,
			cols = 2,
			rows = 2,
			wOff = 0.06,
			stain = false,
		})
	end
	addrPlate(F, -0.42, "81", 0)
	Dress.box(F, "FireTag", -0.42, 1.56, 0.04, 0.24, 0.24, 0.03, { color = rgb(176, 42, 42) })

	-- 1층 우측(+u 남쪽 끝): 적벽돌 기둥 + 삼색줄(적·황·청) 흰색 롤업 셔터(PAIRS2/81 & AUDIT.md Part 3 실측!)
	Dress.box(F, "ShutterPier", 4.94, 1.72, 0.08, 0.52, 3.44, 0.16, brickPier)
	Dress.box(F, "WhiteShutter", 6.20, 1.44, 0.08, 2.04, 2.74, 0.10, shutterWhite)
	weldedRibs(F, "ShutterSlats", 5.20, 7.20, 0.18, 2.72, 0.14, 14, {
		color = rgb(164, 166, 164),
		material = METAL,
	}, true)
	-- 상징적 삼색 가로줄(적·황·청)
	Dress.box(F, "StripeRed", 6.20, 1.52, 0.155, 2.02, 0.055, 0.02, { color = rgb(192, 48, 48) })
	Dress.box(F, "StripeYel", 6.20, 1.45, 0.155, 2.02, 0.055, 0.02, { color = rgb(224, 186, 46) })
	Dress.box(F, "StripeBlu", 6.20, 1.38, 0.155, 2.02, 0.055, 0.02, { color = rgb(44, 96, 168) })

	-- 2~4층 본동(u = -h .. +1.9 만 고체!): 크림 패널 + 어두운 세로 줄눈 + 깊은 청색 유리 슬롯 + 4줄 검은 수평 H빔!
	Dress.mass(F, "UpperMassNorth", -h, upperSplit, 3.5, TOP, 0, b.D, flutePanel)
	weldedRibs(
		F,
		"FluteRibsF",
		-h + 0.15,
		upperSplit - 0.15,
		3.65,
		TOP - 0.15,
		0.03,
		24,
		fluteRib,
		false
	)
	local slots = {
		{ -h + 0.08, -5.25, 2 },
		{ -4.05, -3.25, 1 },
		{ -1.55, 0.35, 2 },
		{ 1.05, 1.72, 1 },
	}
	for _, sl in slots do
		glazing(F, sl[1], sl[2], 3.62, TOP - 0.18, sl[3], INK, deepBlueGlass, true, 0.11)
	end
	-- 층간 검은 수평 철골 H빔(전면 + 남측 테라스까지 연속!)
	Dress.box(F, "FloorBeam1F", 0, 3.48, 0.16, b.W + 0.10, 0.24, 0.18, steelBeam)
	for _, hv in { 6.75, 10.05, TOP - 0.12 } do
		Dress.box(
			F,
			"FloorBeamUpper",
			(-h + upperSplit) / 2,
			hv,
			0.16,
			upperSplit + h + 0.12,
			0.24,
			0.18,
			steelBeam
		)
	end

	-- 2~4층 남측(+1.9 .. +h) 개방형 옥외 테라스 + 상징적 2층 높이 개방형 검은 철골 포털 프레임 + 대각선 가새(PAIRS/81.jpg!)
	Dress.box(F, "TerraceDeck81", (upperSplit + h) / 2, 3.56, -b.D / 2, h - upperSplit, 0.12, b.D, {
		color = rgb(134, 136, 134),
		material = CONCRETE,
	}, true)
	local frameTop = 11.35
	local frameH = frameTop - 3.55
	local fPieces: { BasePart } = {}
	-- 전면/후면/중앙 검은 철골 기둥
	for _, fu in { upperSplit + 0.15, 4.65, h - 0.12 } do
		for _, fd in { 0.14, 5.8, b.D - 0.14 } do
			table.insert(
				fPieces,
				Dress.box(F, "FrameCol", fu, 3.55 + frameH / 2, -fd, 0.20, frameH, 0.20, steelBeam)
			)
		end
	end
	-- 수평 보(전면·후면·측면, 2층·3층·최상단)
	for _, fv in { 6.75, 10.05, frameTop } do
		for _, fd in { 0.14, b.D - 0.14 } do
			table.insert(
				fPieces,
				Dress.box(
					F,
					"FrameBeamU",
					(upperSplit + h) / 2,
					fv,
					-fd,
					h - upperSplit,
					0.20,
					0.20,
					steelBeam
				)
			)
		end
		for _, fu in { upperSplit + 0.15, h - 0.12 } do
			table.insert(
				fPieces,
				Dress.box(F, "FrameBeamD", fu, fv, -b.D / 2, 0.20, 0.20, b.D, steelBeam)
			)
		end
	end
	-- 상단 코너 45도 대각선 니브레이스(중앙 기둥 (4.65, 10.05) -> 상단 보 (4.65 ± 1.30, 11.35) 정확 연결)
	for _, s in { -1, 1 } do
		local brace = Dress.box(
			F,
			"KneeBrace",
			4.65 + s * 0.65,
			frameTop - 0.65,
			-0.14,
			1.84,
			0.14,
			0.14,
			steelBeam
		)
		brace.CFrame *= CFrame.Angles(0, 0, s * math.pi / 4)
		table.insert(fPieces, brace)
	end
	weldPieces(F.parent, fPieces, "RoofSteelFrame81", steelBeam, true)

	-- 북면(Nf, 강남13길 모서리 — RVfULeQuxw:220 & m_3rSVwqzB:135 실측!):
	-- 우측(+u WNW 코너) 풀높이 깊은 청색 코너 커튼월 + 좌측(-u ESE) 후퇴 계단실 출입구(내부 콘크리트 계단·빨간 우편함!)
	local nh = Nf.width / 2
	weldedRibs(Nf, "FluteRibsN", -nh + 0.15, nh - 3.8, 3.65, TOP - 0.15, 0.03, 16, fluteRib, false)
	glazing(Nf, nh - 3.65, nh - 0.08, 0.12, 3.45, 2, INK, tealGlass, true, 0.12)
	glazing(Nf, nh - 3.65, nh - 0.08, 3.62, TOP - 0.18, 2, INK, deepBlueGlass, true, 0.12)
	for _, hv in { 3.48, 6.75, 10.05, TOP - 0.12 } do
		Dress.box(Nf, "FloorBeamN", 0, hv, 0.16, Nf.width + 0.10, 0.24, 0.18, steelBeam)
	end
	-- 후퇴 계단실 입구 + 내부 계단(전부 NorthStairVoid 바깥에 노출) + 포털 프레임 + 빨간 우편함(RVfULeQuxw:220 실측)
	Dress.box(Nf, "NorthStairVoid", -2.9, 1.38, 0.05, 2.35, 2.72, 0.04, { color = rgb(22, 24, 28) })
	for _, s in { -1, 1 } do
		Dress.box(Nf, "StairJambN", -2.9 + s * 1.24, 1.38, 0.09, 0.14, 2.76, 0.14, flutePanel)
	end
	Dress.box(Nf, "StairHeadN", -2.9, 2.82, 0.09, 2.62, 0.16, 0.14, flutePanel)
	for step = 1, 4 do
		Dress.box(Nf, "StairStepN", -2.9, 0.18 * step, 0.14 - step * 0.015, 2.15, 0.16, 0.04, {
			color = rgb(134, 136, 134),
			material = CONCRETE,
		})
	end
	Dress.box(Nf, "RedMailboxN", -4.25, 1.25, 0.14, 0.26, 0.34, 0.14, {
		color = rgb(178, 52, 56),
		material = METAL,
	})
	for _, v in { 5.2, 8.5, 11.8 } do
		win(Nf, -2.9, v, 1.55, 1.48, { frame = INK, glass = deepBlueGlass, cols = 2 })
	end

	-- 남면(Sf, 1층 측벽 + 2~4층 테라스 노출 측벽) + 동면(Ef, 북쪽 본동 u_Ef = -1.9..+h 영역만 상층 창·설비!) + 옥상
	addVentCap(Sf, 0.0, 2.45, 0.06)
	addACUnit(Sf, 3.2, 1.45, 0.06, true)
	-- 2~4층 본동이 테라스를 향해 노출된 남측 단면 창(u_F = upperSplit, Sf 에서 안쪽 w = -(h - upperSplit))
	local terraceWallFace: Dress.Face = {
		cf = Sf.cf * CFrame.new(V(0, 0, -(h - upperSplit)) * SPM),
		width = b.D,
		parent = Sf.parent,
	}
	for _, v in { 5.2, 8.5, 11.8 } do
		win(terraceWallFace, 0, v, 2.2, 1.45, { frame = INK, glass = deepBlueGlass, cols = 2 })
	end
	-- 동면(Ef, +u = NNE: 북쪽 본동 2~4층은 u_Ef = -upperSplit..+h = -1.9..+7.3!)
	for _, v in { 5.2, 8.5, 11.8 } do
		win(Ef, 0.4, v, 1.65, 1.35, { frame = INK, glass = deepBlueGlass, cols = 2, stain = false })
		win(Ef, 4.4, v, 1.65, 1.35, { frame = INK, glass = deepBlueGlass, cols = 2, stain = false })
	end
	addUtilityStack(Ef, 5.8, 0.08, 6.2, 0.08)
	addDownpipe(Nf, -nh + 0.25, 0.08, TOP - 0.1, INK, 0.08)
	addDownpipe(Ef, h - 0.25, 0.08, TOP - 0.1, INK, 0.08)
	-- 북쪽 본동 옥상 파라펫 + 계단탑·물탱크
	local northW = upperSplit + h
	local northMid = (-h + upperSplit) / 2
	Dress.box(F, "Parapet81F", northMid, TOP + 0.24, -0.10, northW, 0.48, 0.20, flutePanel, true)
	Dress.box(
		F,
		"Parapet81B",
		northMid,
		TOP + 0.24,
		-(b.D - 0.10),
		northW,
		0.48,
		0.20,
		flutePanel,
		true
	)
	Dress.box(F, "Parapet81L", -h + 0.10, TOP + 0.24, -b.D / 2, 0.20, 0.48, b.D, flutePanel, true)
	Dress.box(
		F,
		"Parapet81R",
		upperSplit - 0.10,
		TOP + 0.24,
		-b.D / 2,
		0.20,
		0.48,
		b.D,
		flutePanel,
		true
	)
	addRoofGear(b, TOP, flutePanel, rgb(74, 78, 84), { stairU = -4.2, tankU = -0.2 })
end

return Gangnam14
