--!strict
-- 강남8길 북측 21동 (7·7-4·7-5·7-7·7-9·7-13·7-14·7-15·13·47-13·47-14·47-17·47-18·59·60·64·65·66·68·69·70번지, BACKLOG H6).
-- 근거: 네이버 거리뷰 Level-L 정밀 크롭(2026-12-27 열람)
--   WYpc-8cdw0·w7ZvsQE6si·_NJ5ZS8WwM·SAoBy_YQfX·9PlslmD07S·QaA5Z_jyK7·q4RHsu_w5E·VNnAIIznTb·
--   UN1Lq5SY05·ttf5RJk-EW·BNpIbbhRrz·B1VZm_z7hh·u_mJ5A7ysO·_O6dixffiE·7Rpjl2tJ6J·aQzmi7Z9o4·
--   gvZ4907-MV·ohilaj1wLq·0JDdR6DBrl·7nWWMmYndH·kH2ZYInK9l·43C-RUdyIc·eq3VJWnH2Q·4VmsRPCzSM.
-- 전화번호·얼굴·차량번호·제3자 상표 로고는 옮기지 않는다(HANDOVER §3, EXPERT_FACADE.md).
-- 반복 소형 부재(난간·방범창·대문)는 Dress.weld 로 합치고, 화분 식재는 MeshTemplates.placeShrub 을 사용한다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local GLASS_BLUE = rgb(58, 108, 146)
local GLASS_DARK = rgb(44, 58, 66)
local SILL_GRAY = rgb(168, 166, 162)
local STAIN_COL = rgb(94, 92, 88)
local PIPE_GRAY = rgb(126, 130, 136)
local GAS_YELLOW = rgb(224, 184, 38)
local CONE_ORANGE = rgb(224, 82, 34)

local Gangnam8North = {}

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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 깊이 3.8m) 가구를 회전 AABB 기준으로 정리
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

-- 실내 상가 전면 키트 껍데기 제거 + 출입문 바깥 충돌벽 + 12m 초과 룸 외부 필러(좌·우·뒤) 동적 밀폐
local function prepareInterior(
	model: Model,
	b: Dress.Building,
	doorU: number,
	fillerLook: Dress.Look
)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
	local h = b.W / 2
	local bu0, bu1 = -h, h
	local shopFloor = model:FindFirstChild("ShopFloor")
	if shopFloor and shopFloor:IsA("BasePart") then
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
			Dress.mass(b.front, "FillerL", -h, roomU0, 0, 3.4, 0, b.D, fillerLook)
		end
		if roomU1 < h - 0.06 then
			Dress.mass(b.front, "FillerE", roomU1, h, 0, 3.4, 0, b.D, fillerLook)
		end
		bu0 = math.max(-h, roomU0)
		bu1 = math.min(h, roomU1)
		if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
			Dress.mass(b.front, "FillerB", bu0, bu1, 0, 3.4, roomD, b.D, fillerLook)
		end
	end
	for _, seg in { { bu0, doorU - 0.95 }, { doorU + 0.95, bu1 } } do
		if seg[2] - seg[1] > 0.05 then
			local c = Dress.box(
				b.front,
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
	clearDoorAisle(model, b.front, doorU)
end

-- 필로티·비상가(noSign)·실내 상가를 모두 지면 base=0 기준으로 안전하게 열기
local function openModel(
	model: Model,
	opts: { doorAt: number?, everything: boolean?, facing: Vector3? }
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
			pilotiFacing = opts.facing or -body.CFrame.ZVector,
		}),
			false
	end
	if not hasMark then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		tmp.Position = body.Position + (opts.facing or body.CFrame.ZVector) * 10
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

-- ── H6 공용 외관·디테일 헬퍼(EXPERT_FACADE.md 기준) ──────────────────────

-- 외벽 줄눈(화강석·타일·드라이비트 이음선): 가로줄 + 엇갈린 세로줄
local function panelJoints(
	f: Dress.Face,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	color: Color3,
	wOff: number?
)
	local wz = wOff or 0.008
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "JointH", 0, v, wz, f.width - 0.04, 0.018, 0.012, { color = color })
		if du > 0 and v + dv <= v1 + 0.05 then
			for u = -f.width / 2 + 0.45 + (row % 2) * (du * 0.5), f.width / 2 - 0.15, du do
				Dress.box(f, "JointV", u, v + dv * 0.5, wz, 0.018, dv, 0.012, { color = color })
			end
		end
		row += 1
	end
end

-- 창 + 화강석 창턱 + 창턱 아래 빗물 얼룩(stains under sills)
local function win(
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
		sill: Color3?,
		stain: boolean?,
	}
)
	Dress.window(f, u, v, su, sv, {
		frame = opts.frame,
		glass = opts.glass,
		cols = opts.cols,
		rows = opts.rows,
		w = opts.w,
		sill = opts.sill or SILL_GRAY,
	})
	if opts.stain ~= false then
		local wz = (opts.w or 0) + 0.006
		for _, sx in { -su * 0.44, su * 0.44 } do
			local st = Dress.box(
				f,
				"SillStain",
				u + sx,
				v - sv / 2 - 0.34,
				wz,
				0.14,
				0.34,
				0.008,
				{ color = STAIN_COL }
			)
			st.Transparency = 0.58
			st.CastShadow = false
		end
	end
end

-- 용접 난간(반복 살을 Union 1파트로 합침)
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
	horiz: boolean?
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
			addP(V(width, 0.045, 0.045), V(0, py, 0))
		end
		for _, px in { -width / 2, 0, width / 2 } do
			addP(V(0.055, height, 0.055), V(px, height / 2, 0))
		end
	else
		addP(V(width, 0.055, 0.055), V(0, height - 0.03, 0))
		addP(V(width, 0.05, 0.05), V(0, 0.12, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width / 2 + width * i / count
			local bw = if i == 0 or i == count then 0.055 else 0.03
			addP(V(bw, height, bw), V(px, height / 2, 0))
		end
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 용접 방범창(격자/마름모 바)
local function weldedGrille(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	cols: number,
	color: Color3,
	diamond: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(size: Vector3, pos: Vector3, rz: number?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.CFrame = CFrame.new(pos * SPM) * CFrame.Angles(0, 0, rz or 0)
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addP(V(su, 0.04, 0.04), V(0, sv / 2, 0))
	addP(V(su, 0.04, 0.04), V(0, -sv / 2, 0))
	for i = 0, cols do
		local px = -su / 2 + su * i / cols
		addP(V(0.025, sv, 0.025), V(px, 0, 0))
		if diamond and i < cols then
			local step = su / cols
			local mx = px + step * 0.5
			addP(V(0.02, sv * 0.55, 0.02), V(mx, sv * 0.22, 0.01), 0.52)
			addP(V(0.02, sv * 0.55, 0.02), V(mx, sv * 0.22, 0.01), -0.52)
			addP(V(0.02, sv * 0.55, 0.02), V(mx, -sv * 0.22, 0.01), 0.52)
			addP(V(0.02, sv * 0.55, 0.02), V(mx, -sv * 0.22, 0.01), -0.52)
		end
	end
	local mesh, center = Dress.weld(pieces, name, { color = color, material = METAL })
	mesh.CanCollide = false
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 두께감 있는 간판 케이스 + 야간 점등 면 + 상단 투광등 암
local function fasciaSign(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	caseColor: Color3,
	boardColor: Color3,
	labels: { Dress.Label },
	opts: { lamps: number?, lit: boolean? }?
)
	Dress.box(
		f,
		"SignCase",
		u,
		v,
		w - 0.09,
		su + 0.12,
		sv + 0.1,
		0.22,
		{ color = caseColor, material = METAL }
	)
	Dress.sign(f, u, v, w + 0.04, su, sv, boardColor, labels, {
		lit = if opts and opts.lit ~= nil then opts.lit else true,
	})
	local lamps = if opts and opts.lamps then opts.lamps else 0
	local darkM: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	for i = 1, lamps do
		local lu = u - su / 2 + su * (i - 0.5) / lamps
		Dress.box(f, "SignLampArm", lu, v + sv / 2 + 0.12, w + 0.14, 0.04, 0.04, 0.44, darkM)
		Dress.box(f, "SignLampHead", lu, v + sv / 2 + 0.08, w + 0.34, 0.16, 0.08, 0.12, darkM)
	end
end

-- 상가 출입문 디테일: 틀·손잡이·푸시플레이트·발매트·디딤단·셔터박스(충돌체 비침범)
local function doorTrim(
	f: Dress.Face,
	doorU: number,
	opts: {
		w: number?,
		vTop: number?,
		frame: Color3?,
		handle: Color3?,
		matColor: Color3?,
		shutter: boolean?,
		step: boolean?,
		solidDoor: boolean?,
		wOff: number?,
	}?
)
	local o = opts or {}
	local dw = o.w or 1.9
	local vTop = o.vTop or 2.48
	local wz = o.wOff or 0.09
	local fr: Dress.Look = { color = o.frame or INK, material = METAL }
	local hCol: Dress.Look = { color = o.handle or rgb(206, 210, 214), material = METAL }

	if o.solidDoor then
		Dress.box(f, "DoorGlass", doorU, vTop / 2, wz - 0.02, dw - 0.12, vTop - 0.08, 0.04, {
			color = GLASS_DARK,
			reflect = 0.24,
		})
	end
	for _, s in { -dw / 2 + 0.04, dw / 2 - 0.04 } do
		Dress.box(f, "DoorJamb", doorU + s, vTop / 2, wz, 0.07, vTop, 0.08, fr)
	end
	Dress.box(f, "DoorHeader", doorU, vTop - 0.04, wz, dw, 0.08, 0.08, fr)
	Dress.box(f, "DoorTransom", doorU, vTop - 0.24, wz - 0.01, dw - 0.14, 0.32, 0.04, {
		color = rgb(24, 28, 32),
		reflect = 0.16,
	})
	-- 양문 손잡이 + 푸시플레이트(push plate)
	for _, s in { -0.14, 0.14 } do
		Dress.box(f, "DoorHandle", doorU + s, 1.12, wz + 0.06, 0.035, 0.56, 0.045, hCol)
		Dress.box(f, "PushPlate", doorU + s * 2.1, 1.12, wz + 0.02, 0.12, 0.34, 0.015, hCol)
	end
	-- 출입구 발매트(non-collide)
	local mat = Dress.box(f, "WelcomeMat", doorU, 0.03, wz + 0.42, dw * 0.72, 0.025, 0.62, {
		color = o.matColor or rgb(42, 44, 48),
		material = Enum.Material.Fabric,
	})
	mat.CastShadow = false
	-- 얇은 디딤단(보행 방해 없는 0.06m)
	if o.step ~= false then
		Dress.box(f, "EntryStep", doorU, 0.03, wz + 0.18, dw + 0.24, 0.06, 0.36, {
			color = rgb(164, 162, 158),
			family = "granite_panel",
		})
	end
	-- 셔터박스(roller shutter box)
	if o.shutter then
		Dress.box(f, "ShutterBox", doorU, vTop + 0.16, wz + 0.06, dw + 0.28, 0.26, 0.22, {
			color = rgb(146, 150, 154),
			material = METAL,
		})
	end
end

-- 갈빗대(ribs) 달린 어닝
local function awningRibbed(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3,
	ribCount: number?
)
	Dress.awning(f, u, v, su, out, drop, color)
	local n = ribCount or math.max(3, math.floor(su / 1.1))
	local ribLook: Dress.Look = { color = rgb(54, 58, 64), material = METAL }
	local len = math.sqrt(out * out + drop * drop)
	local pitch = math.atan2(drop, out)
	for i = 0, n do
		local ru = u - su / 2 + su * i / n
		local rib =
			Dress.box(f, "AwningRib", ru, v - drop / 2 - 0.03, out / 2, 0.035, 0.035, len, ribLook)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop / 2 - 0.03, out / 2) * SPM)
			* CFrame.Angles(pitch, 0, 0)
	end
end

-- 에어컨 실외기 + L브래킷 + 팬 그릴 + 냉매 호스(AC outdoor unit on brackets with hoses)
local function addACUnit(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = wOff or 0.02
	local bodyLook: Dress.Look = { color = rgb(214, 212, 206), material = METAL }
	local steel: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
	for _, s in { -0.28, 0.28 } do
		Dress.box(f, "ACBracketH", u + s, v - 0.34, wz + 0.22, 0.04, 0.04, 0.44, steel)
		Dress.box(f, "ACBracketV", u + s, v - 0.48, wz + 0.03, 0.04, 0.32, 0.04, steel)
	end
	Dress.box(f, "ACUnit", u, v, wz + 0.22, 0.78, 0.62, 0.32, bodyLook)
	local fan = Dress.box(f, "ACFan", u - 0.14, v, wz + 0.39, 0.02, 0.44, 0.44, {
		color = rgb(44, 48, 52),
		material = METAL,
	})
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	-- 냉매 호스(검정 보온관)
	Dress.box(f, "ACHose", u + 0.44, v - 0.06, wz + 0.1, 0.055, 0.52, 0.055, {
		color = rgb(48, 50, 54),
	})
	Dress.box(f, "ACHoseIn", u + 0.44, v + 0.2, wz + 0.06, 0.06, 0.06, 0.14, {
		color = rgb(48, 50, 54),
	})
end

-- 도시가스 배관(황색) + 보호대 + 가스계량기 + 전기계량기함
local function addGasUtility(f: Dress.Face, u: number, v0: number, v1: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.05
	local yel: Dress.Look = { color = GAS_YELLOW, material = METAL }
	local boxL: Dress.Look = { color = rgb(174, 178, 182), material = METAL }
	Dress.box(f, "GasPipe", u, (v0 + v1) / 2, wz, 0.055, v1 - v0, 0.055, yel)
	Dress.box(f, "GasGuard", u, v0 + 0.65, wz + 0.02, 0.12, 1.3, 0.1, yel)
	Dress.box(f, "GasMeter", u + 0.18, v0 + 1.55, wz + 0.06, 0.26, 0.34, 0.18, boxL)
	Dress.box(f, "ElectricMeter", u + 0.52, v0 + 1.65, wz + 0.04, 0.34, 0.44, 0.16, {
		color = rgb(196, 198, 194),
		material = METAL,
	})
end

-- 우수관(선홈통) + 고정 밴드 + 하단 엘보
local function addDownpipe(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	color: Color3?,
	wOff: number?
)
	local wz = (wOff or 0.04) + 0.05
	local pl: Dress.Look = { color = color or PIPE_GRAY, material = METAL }
	local pipe = Dress.box(f, "Downpipe", u, (v0 + v1) / 2, wz, v1 - v0, 0.09, 0.09, pl)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, k in { 0.2, 0.55, 0.88 } do
		Dress.box(f, "PipeClamp", u, v0 + (v1 - v0) * k, wz - 0.02, 0.13, 0.04, 0.11, {
			color = INK,
			material = METAL,
		})
	end
	Dress.box(f, "PipeElbow", u, v0 + 0.12, wz + 0.08, 0.1, 0.12, 0.18, pl)
end

-- 스테인리스 후드형 배기구(vent cap)
local function addVentCap(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.02) + 0.06
	Dress.box(f, "VentCap", u, v, wz, 0.24, 0.22, 0.14, {
		color = rgb(188, 192, 198),
		material = METAL,
		reflect = 0.22,
	})
end

-- 통신 단자함(cable box)
local function addCableBox(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.06
	Dress.box(f, "CableBox", u, v, wz, 0.28, 0.36, 0.14, {
		color = rgb(166, 170, 174),
		material = METAL,
	})
	Dress.box(f, "CableConduit", u, v - 0.55, wz - 0.02, 0.04, 0.78, 0.04, {
		color = rgb(98, 102, 108),
		material = METAL,
	})
end

-- 방범 CCTV 카메라(브래킷 + 하우징 + 바이저)
local function addCCTV(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.14
	local whiteM: Dress.Look = { color = rgb(232, 232, 228), material = METAL }
	Dress.box(f, "CCTVArm", u, v, wz - 0.08, 0.05, 0.05, 0.22, { color = INK, material = METAL })
	Dress.box(f, "CCTVBody", u, v - 0.02, wz + 0.06, 0.12, 0.12, 0.26, whiteM)
	Dress.box(f, "CCTVLens", u, v - 0.02, wz + 0.2, 0.08, 0.08, 0.03, { color = INK })
end

-- 스테인리스 우편함 뭉치
local function addMailboxBank(f: Dress.Face, u: number, v: number, count: number, wOff: number?)
	local wz = (wOff or 0.06) + 0.07
	local steel: Dress.Look = { color = rgb(184, 188, 194), material = METAL, reflect = 0.2 }
	for i = 1, count do
		local py = v - (i - 1) * 0.15
		Dress.box(f, "Mailbox", u, py, wz, 0.36, 0.12, 0.14, steel)
		Dress.box(f, "MailSlot", u, py + 0.02, wz + 0.075, 0.26, 0.025, 0.01, { color = INK })
	end
end

-- 화분 + MeshTemplates.placeShrub 실제 식생(구형 관목 금지)
local function addPotPlant(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	potColor: Color3,
	potH: number,
	foliageH: number,
	kind: MeshTemplates.ShrubKind?
)
	local potW = math.max(0.28, potH * 0.85)
	Dress.box(f, "PlantPot", u, vBase + potH / 2, w, potW, potH, potW, {
		color = potColor,
		material = CONCRETE,
	})
	local topCf = f.cf * CFrame.new(V(u, vBase + potH - 0.04, w) * SPM)
	local posM = topCf.Position / SPM
	local lv = topCf.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = V(potW * 1.35, foliageH, potW * 1.35),
		yawRad = math.atan2(-lv.X, -lv.Z),
		kind = kind or "pot_plant",
		role = "LandmarkPotPlant",
		name = "PotFoliage",
		canCollide = false,
		castShadow = false,
	})
end

-- 주황 라바콘(현장 실사 사진에 보이는 위치만 배치)
local function addCone(f: Dress.Face, u: number, w: number)
	Dress.box(f, "ConeBase", u, 0.025, w, 0.34, 0.05, 0.34, { color = CONE_ORANGE })
	Dress.box(f, "ConeBody", u, 0.34, w, 0.18, 0.62, 0.18, { color = CONE_ORANGE })
	Dress.box(f, "ConeStripe", u, 0.42, w, 0.19, 0.14, 0.19, { color = WHITE })
end

-- 옥상 설비: 파라펫 + 계단실 옥탑(stair head) + 스테인리스 물탱크(water tank) + 난간
local function addRoofGear(
	b: Dress.Building,
	top: number,
	bodyLook: Dress.Look,
	copingColor: Color3,
	opts: {
		stairU: number?,
		tankU: number?,
		noStair: boolean?,
		noTank: boolean?,
		rail: boolean?,
	}?
)
	local o = opts or {}
	Dress.parapet(b, top, 0.42, bodyLook, copingColor)
	local F = b.front
	if not o.noStair then
		local su = o.stairU or (-b.W * 0.24)
		local sd = math.min(3.4, b.D * 0.34)
		local sw = math.min(3.0, b.W * 0.28)
		Dress.mass(
			F,
			"StairHead",
			su - sw / 2,
			su + sw / 2,
			top,
			top + 2.45,
			b.D - sd - 0.8,
			b.D - 0.8,
			bodyLook
		)
		Dress.box(
			F,
			"StairHeadCap",
			su,
			top + 2.52,
			-(b.D - sd * 0.5 - 0.8),
			sw + 0.24,
			0.14,
			sd + 0.24,
			{ color = copingColor, material = METAL }
		)
		Dress.box(F, "StairHeadDoor", su, top + 1.05, -(b.D - sd - 0.78), 0.92, 2.02, 0.06, {
			color = rgb(146, 150, 154),
			material = METAL,
		})
	end
	if not o.noTank then
		local tu = o.tankU or (b.W * 0.24)
		local td = -(b.D * 0.62)
		local steel: Dress.Look = { color = rgb(192, 196, 202), material = METAL, reflect = 0.28 }
		Dress.box(F, "TankStand", tu, top + 0.26, td, 1.35, 0.52, 1.35, {
			color = rgb(78, 82, 88),
			material = METAL,
		})
		local tank = Dress.box(F, "WaterTank", tu, top + 1.24, td, 1.55, 1.4, 1.4, steel)
		tank.Shape = Enum.PartType.Cylinder
		tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		Dress.box(F, "TankHatch", tu, top + 2.06, td, 0.46, 0.14, 0.46, steel)
	end
	if o.rail then
		weldedRail(F, "RoofRail", 0, top + 0.42, -0.1, b.W - 0.8, 0.72, 14, {
			color = rgb(172, 176, 182),
			material = METAL,
		}, false)
	end
end

-- 간결한 상가 쇼윈도(프레임 + 유리 + 세로/가로 살)
local function shopGlass(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	transparent: boolean,
	wOff: number?
)
	local mid, w = (u0 + u1) / 2, u1 - u0
	local cy, ch = (v0 + v1) / 2, v1 - v0
	local wz = wOff or 0.1
	if transparent then
		Dress.pane(f, mid, cy, w, ch, tint, 0.44)
	else
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "Mullion", u0 + w * i / cols, cy, wz + 0.03, 0.06, ch, 0.06, flook)
	end
	Dress.box(f, "MullionH", mid, v1 - 0.03, wz + 0.03, w, 0.06, 0.06, flook)
	Dress.box(f, "MullionBot", mid, v0 + 0.03, wz + 0.03, w, 0.06, 0.06, flook)
end

-- 측면·후면 창 + 창턱·얼룩 + 줄눈 + 설비(빈 옆면·뒷면 금지)
local function sideDetail(
	faces: { Dress.Face },
	levels: { number },
	frame: Color3,
	glass: Color3,
	jointCol: Color3?,
	topV: number
)
	for idx, f in faces do
		if jointCol then
			panelJoints(f, 3.6, topV - 0.4, 1.4, 2.8, jointCol, 0.008)
		end
		for _, lv in levels do
			for _, k in { -0.28, 0.24 } do
				win(f, f.width * k, lv, 1.38, 1.22, {
					frame = frame,
					glass = glass,
					cols = 2,
				})
			end
		end
		if idx == 1 then
			addDownpipe(f, -f.width * 0.44, 0.1, topV - 0.2, PIPE_GRAY, 0.02)
			addACUnit(f, f.width * 0.32, (levels[1] or 4.8) - 1.15, 0.02)
		elseif idx == 2 then
			addVentCap(f, f.width * 0.36, (levels[1] or 4.8) + 0.65, 0.02)
			addGasUtility(f, -f.width * 0.42, 0.1, math.min(topV - 0.8, 6.2), 0.02)
		else
			addDownpipe(f, f.width * 0.42, 0.1, topV - 0.2, PIPE_GRAY, 0.02)
			addVentCap(f, -f.width * 0.28, (levels[1] or 4.8) + 0.5, 0.02)
		end
	end
end

-- 1) 강남8길 69: 짙은 적벽돌 2층 단독주택 + 곡면 흰 발코니 띠 + 계단벽 + 남측 크림 별채·청색 지붕
Gangnam8North["강남8길 69"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.8
	local darkBrick: Dress.Look = { color = rgb(98, 56, 46), family = "brick_red" }
	local trimW: Dress.Look = { color = rgb(238, 238, 234), family = "painted_concrete" }
	local creamWall: Dress.Look = { color = rgb(224, 218, 198), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(54, 42, 38), material = METAL }
	local blueTrim: Dress.Look = { color = rgb(44, 114, 166), material = METAL }
	local coping: Dress.Look = { color = rgb(164, 160, 156), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, darkBrick)
	-- 2층 곡면 흰 발코니 띠 + 벽돌 발코니 난간벽 + 짙은 금속 처마 지붕
	Dress.box(F, "WhiteBandF", -1.1, 3.88, 0.26, 6.9, 0.56, 0.54, trimW)
	Dress.box(F, "BalconyWallF", -1.1, 4.66, 0.24, 6.65, 1.02, 0.46, darkBrick)
	Dress.box(F, "BalconyCopingF", -1.1, 5.2, 0.24, 6.76, 0.08, 0.52, coping)
	Dress.box(L, "WhiteBandL", 1.8, 3.88, 0.24, 5.4, 0.56, 0.48, trimW)
	Dress.box(L, "BalconyWallL", 1.8, 4.66, 0.22, 5.2, 1.0, 0.42, darkBrick)
	Dress.box(F, "RoofEave", 0, TOP + 0.16, 0.24, b.W + 0.65, 0.24, 0.92, roofDark)
	Dress.box(L, "RoofEaveL", 0, TOP + 0.16, 0.22, b.D + 0.5, 0.22, 0.72, roofDark)
	-- 동측 외부 경사 계단 벽체(WedgePart 실측 경사) + 갓돌 + 1층 전면 벽돌 담장(콘크리트 기단 포함)
	Dress.box(F, "StairBase", 3.1, 1.2, 0.34, 3.2, 2.4, 0.24, darkBrick, true)
	local stairWedge = Instance.new("WedgePart")
	stairWedge.Name = "StairSlope"
	stairWedge.Anchored = true
	stairWedge.CanCollide = true
	stairWedge.CanTouch = false
	stairWedge.Size = V(0.24, 1.55, 2.2) * SPM
	stairWedge.CFrame = F.cf
		* CFrame.new(V(0.42, 1.98, 0.34) * SPM)
		* CFrame.Angles(0, -math.pi / 2, 0)
	stairWedge.Color = darkBrick.color
	stairWedge.Material = Enum.Material.Brick
	stairWedge.Parent = F.parent
	Dress.box(F, "StairCoping", 3.1, 2.44, 0.34, 3.3, 0.08, 0.3, coping)
	Dress.box(
		F,
		"StairTinyWin",
		3.1,
		1.58,
		0.47,
		0.56,
		0.42,
		0.04,
		{ color = GLASS_DARK, reflect = 0.2 }
	)
	Dress.box(F, "YardWallBase", -2.2, 0.16, 0.36, 5.2, 0.32, 0.24, coping, true)
	Dress.box(F, "YardWall", -2.2, 0.88, 0.36, 5.2, 1.12, 0.22, darkBrick, true)
	Dress.box(F, "YardCoping", -2.2, 1.48, 0.36, 5.3, 0.08, 0.28, coping)
	-- 남측(L) 1층 크림색 패널 별채 + 파란 지붕 테두리 + 벽돌 담장
	Dress.box(L, "SouthAnnex", -1.6, 1.35, 0.22, 5.0, 2.65, 0.42, creamWall, true)
	Dress.box(L, "AnnexRoofTrim", -1.6, 2.74, 0.26, 5.2, 0.16, 0.54, blueTrim)
	Dress.box(L, "AnnexYardWall", -1.6, 0.65, 0.54, 5.1, 1.25, 0.18, darkBrick, true)
	win(L, -3.1, 1.55, 1.15, 0.85, { frame = INK, glass = GLASS_DARK, cols = 1, w = 0.4 })
	-- 창·설비·번호판
	win(F, -0.4, 1.72, 1.78, 1.32, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	win(F, -2.55, 1.72, 0.78, 1.18, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	win(F, 2.8, 5.3, 2.05, 1.36, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	win(F, -1.8, 5.3, 1.85, 1.32, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	addACUnit(L, 0.55, 2.3, 0.04)
	addDownpipe(F, -h + 0.28, 0.1, TOP - 0.1, rgb(64, 60, 58), 0.02)
	addGasUtility(R, -1.8, 0.1, 4.8, 0.02)
	addVentCap(F, 1.4, 4.2, 0.02)
	addMailboxBank(F, 3.85, 1.35, 2, 0.26)
	addCone(F, -4.2, 0.68)
	sideDetail({ L, R, B }, { 1.75, 5.25 }, WHITE, GLASS_BLUE, rgb(76, 44, 38), TOP)
	addRoofGear(b, TOP, darkBrick, rgb(54, 42, 38), { stairU = 1.6, tankU = -2.2 })
	Dress.plate(F, 4.4, "69")
end

-- 2) 강남8길 7-15 모네뜨B: 적벽돌 3층 + 1층 진회색 석재·빨간 처마띠('모네뜨B') + 주차장·화단
Gangnam8North["강남8길 7-15"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local brick: Dress.Look = { color = rgb(148, 102, 86), family = "brick_red" }
	local baseStone: Dress.Look = { color = rgb(98, 92, 92), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(196, 62, 52), material = METAL }
	local silver: Dress.Look = { color = rgb(188, 192, 198), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.2, 0, b.D, baseStone)
	Dress.mass(F, "Body", -h, h, 3.2, TOP, 0, b.D, brick)
	panelJoints(F, 4.0, TOP - 0.4, 1.5, 0, rgb(124, 68, 56), 0.008)
	Dress.box(F, "RedCornice", 0, 3.26, 0.18, b.W + 0.18, 0.28, 0.36, redBand)
	-- 실측 건물명 '모네뜨B'(빨간 처마 위 입체 글자)
	Dress.sign(F, -4.2, 3.28, 0.38, 1.9, 0.34, nil, {
		{ text = "모네뜨B", color = rgb(44, 34, 32), sy = 0.82, stroke = WHITE, thick = 0.015 },
	}, { lit = false })
	-- 좌측 유리 현관 + 손잡이·매트·우편함·안내 스티커
	doorTrim(F, -4.45, { w = 1.65, vTop = 2.45, frame = INK, solidDoor = true })
	addMailboxBank(F, -3.15, 1.55, 4, 0.04)
	Dress.sign(F, -4.8, 1.42, 0.14, 0.44, 0.32, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.76 },
	}, { lit = false })
	Dress.sign(F, -4.1, 1.42, 0.14, 0.46, 0.32, rgb(246, 232, 118), {
		{ text = "분리수거\n안내", color = INK, sy = 0.76 },
	}, { lit = false })
	-- 1층 방범창 달린 창 + 2~3층 창 + 실외기 3대 + 은색 난간
	for _, wu in { -1.5, 1.5, 4.35 } do
		win(F, wu, 1.72, 1.5, 0.96, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
		weldedGrille(F, "Grille1F", wu, 1.72, 0.13, 1.52, 0.96, 6, silver.color, false)
	end
	for _, lv in { 5.2, 8.3 } do
		for _, wu in { -3.85, -0.2, 3.65 } do
			win(F, wu, lv, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "Rail3FL", -2.8, 7.55, 0.16, 3.6, 0.82, 12, silver, false)
	weldedRail(F, "Rail3FR", 2.4, 7.55, 0.16, 3.6, 0.82, 12, silver, false)
	addACUnit(F, 2.85, 1.65, 0.02)
	addACUnit(F, 1.5, 5.1, 0.02)
	addACUnit(F, 4.95, 7.2, 0.02)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addCableBox(F, -2.55, 2.2, 0.02)
	addCCTV(F, -3.5, 2.95, 0.04)
	addCone(F, 2.2, 0.55)
	-- 전면 적벽돌 포장 주차 에이프런(2.6m 깊이) + 좌측 보행로 연석 + 식재 화단(MeshTemplates.placeShrub)
	Dress.box(F, "BrickApron", 0.3, 0.025, 1.35, b.W - 0.8, 0.05, 2.6, {
		color = rgb(164, 96, 76),
		family = "brick_red",
	})
	Dress.box(F, "WalkwayCurb", -3.45, 0.09, 1.35, 0.18, 0.14, 2.55, {
		color = rgb(158, 96, 76),
		family = "brick_red",
	})
	for _, lu in { -2.2, 0.6, 3.4 } do
		Dress.box(F, "ParkingLine", lu, 0.055, 1.35, 0.09, 0.01, 2.45, { color = WHITE })
	end
	Dress.box(F, "WheelStop", 0.8, 0.09, 0.35, 5.2, 0.1, 0.14, { color = rgb(44, 46, 50) })
	Dress.box(F, "PlanterBedCurb", -5.55, 0.14, 1.15, 1.2, 0.24, 2.1, {
		color = rgb(146, 88, 72),
		family = "brick_red",
	})
	addPotPlant(F, -5.55, 0.24, 0.85, rgb(124, 118, 112), 0.14, 0.78, "pine_dwarf")
	addPotPlant(F, -5.55, 0.24, 1.65, rgb(124, 118, 112), 0.14, 0.56, "boxwood")
	sideDetail({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, rgb(126, 70, 56), TOP)
	addRoofGear(b, TOP, brick, rgb(126, 68, 54), { stairU = -3.8, tankU = 2.6 })
	Dress.plate(F, -3.45, "7-15")
end

-- 3) 강남8길 7-13: 진회색 현무암 석재 3층 모던 주택 + 2층 검은 가로 난간 + 3층 청색 창
Gangnam8North["강남8길 7-13"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local slate: Dress.Look = { color = rgb(116, 118, 122), family = "granite_panel" }
	local darkMetal: Dress.Look = { color = rgb(40, 44, 50), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.5, 0, b.D, slate)
	Dress.mass(F, "Body", -h, h, 3.5, TOP, 0, b.D, slate)
	Dress.box(F, "BeltCornice", 0, 3.48, 0.1, b.W + 0.22, 0.16, 0.22, darkMetal)
	-- 좌측 현관 + 계단·핸드레일·캐노피·우편함 + 전면 타일 에이프런
	Dress.box(F, "TileApron", 0, 0.025, 0.95, b.W - 0.2, 0.05, 1.8, {
		color = rgb(156, 158, 162),
		family = "granite_panel",
	})
	doorTrim(F, -4.1, { w = 2.0, vTop = 2.48, frame = INK, solidDoor = true })
	Dress.box(F, "EntryCanopy", -4.1, 2.74, 0.36, 2.55, 0.14, 0.72, darkMetal)
	Dress.box(F, "EntryStep2", -4.1, 0.14, 0.42, 2.2, 0.14, 0.42, {
		color = rgb(146, 148, 152),
		family = "granite_panel",
	})
	weldedRail(F, "StepHandrail", -3.0, 0.2, 0.45, 0.85, 0.82, 3, darkMetal, false)
	addMailboxBank(F, -5.45, 1.48, 4, 0.04)
	Dress.box(F, "DoorNotice1", -3.45, 1.45, 0.12, 0.32, 0.24, 0.015, { color = WHITE })
	-- 1~3층 푸른 창 + 2층 검은 가로 난간
	win(F, 1.2, 1.7, 4.2, 1.9, { frame = INK, glass = GLASS_DARK, cols = 3 })
	win(F, -4.1, 5.4, 2.2, 2.1, { frame = INK, glass = rgb(54, 122, 186), cols = 2 })
	win(F, 1.2, 5.4, 4.2, 1.9, { frame = INK, glass = rgb(54, 122, 186), cols = 3 })
	weldedRail(F, "BalconyRail2F", 1.2, 4.42, 0.24, 4.4, 0.92, 4, darkMetal, true)
	win(F, -1.5, 8.6, 3.0, 1.6, { frame = INK, glass = rgb(54, 122, 186), cols = 2 })
	win(F, 3.4, 8.6, 2.2, 1.6, { frame = INK, glass = rgb(54, 122, 186), cols = 2 })
	addGasUtility(F, -5.85, 0.1, 5.8, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, INK, 0.02)
	addACUnit(F, 4.5, 5.1, 0.02)
	addCCTV(F, -2.7, 2.95, 0.04)
	addVentCap(F, 4.2, 3.1, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, slate, INK, { stairU = -3.6, tankU = 2.4 })
	Dress.plate(F, -5.45, "7-13")
end

-- 4) 강남8길 7-9 강남빌: 적벽돌 3층 + 1층 회색 석재·빨간 처마띠('강남빌') + '외부차량 주차금지'
Gangnam8North["강남8길 7-9"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local brick: Dress.Look = { color = rgb(154, 102, 84), family = "brick_red" }
	local baseStone: Dress.Look = { color = rgb(104, 96, 94), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(196, 62, 52), material = METAL }
	local silver: Dress.Look = { color = rgb(188, 192, 198), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.2, 0, b.D, baseStone)
	Dress.mass(F, "Body", -h, h, 3.2, TOP, 0, b.D, brick)
	panelJoints(F, 4.0, TOP - 0.4, 1.5, 0, rgb(134, 78, 62), 0.008)
	Dress.box(F, "RedCornice", 0, 3.26, 0.18, b.W + 0.18, 0.28, 0.36, redBand)
	-- 실측 건물명 '강남빌' + 경고판 '외부차량 주차금지'
	Dress.sign(F, -4.3, 3.28, 0.38, 1.7, 0.32, nil, {
		{
			text = "강 남 빌",
			color = rgb(238, 236, 232),
			sy = 0.82,
			stroke = INK,
			thick = 0.015,
		},
	}, { lit = false })
	Dress.sign(F, -0.45, 2.08, 0.12, 0.92, 0.56, WHITE, {
		{ text = "외부차량\n주차금지", color = rgb(186, 36, 40), sy = 0.78, thick = 0.02 },
	}, { lit = false })
	-- 좌측 현관 + 우편함 4단 + 방범창 1F 창 + 2~3층 창 + 에어컨 3대
	doorTrim(F, -4.5, { w = 1.65, vTop = 2.45, frame = INK, solidDoor = true })
	addMailboxBank(F, -3.25, 1.55, 4, 0.04)
	Dress.sign(F, -4.5, 1.42, 0.14, 0.48, 0.28, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.74 },
	}, { lit = false })
	for _, wu in { -1.9, 1.45, 4.35 } do
		win(F, wu, 1.68, 1.65, 1.0, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
		weldedGrille(F, "Grille1F", wu, 1.68, 0.13, 1.68, 1.0, 7, silver.color, false)
	end
	for _, lv in { 5.2, 8.3 } do
		for _, wu in { -3.55, 0.0, 3.55 } do
			win(F, wu, lv, 2.1, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "Rail3FL", -2.5, 7.55, 0.16, 3.4, 0.82, 11, silver, false)
	weldedRail(F, "Rail3FR", 2.5, 7.55, 0.16, 3.4, 0.82, 11, silver, false)
	addACUnit(F, -1.65, 5.15, 0.02)
	addACUnit(F, 1.95, 4.65, 0.02)
	addACUnit(F, 3.3, 6.7, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addCCTV(F, -3.6, 2.95, 0.04)
	addCableBox(F, -2.9, 2.25, 0.02)
	-- 적벽돌 전면 주차 에이프런(2.6m 깊이) + 흰 주차선 + 카스토퍼
	Dress.box(F, "BrickApron", 0.4, 0.025, 1.35, b.W - 0.8, 0.05, 2.6, {
		color = rgb(168, 102, 80),
		family = "brick_red",
	})
	for _, lu in { -2.4, 0.4, 3.2 } do
		Dress.box(F, "ParkingLine", lu, 0.055, 1.35, 0.09, 0.01, 2.45, { color = WHITE })
	end
	Dress.box(F, "WheelStop", 0.5, 0.09, 0.35, 5.2, 0.1, 0.14, { color = rgb(44, 46, 50) })
	sideDetail({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, rgb(134, 78, 62), TOP)
	addRoofGear(b, TOP, brick, rgb(128, 72, 56), { stairU = -3.8, tankU = 2.6 })
	Dress.plate(F, -3.45, "7-9")
end

-- 5) 강남8길 70 노블레스: 좌측 회색 석재·주황 포털('노블레스') + 우측 적벽돌 3층(1층 정육점, 북향 룸 doorAt=-2.8)
Gangnam8North["강남8길 70"] = function(model: Model)
	-- 북향 룸([-5.0,+5.0])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.8 배치
	local b, hasInt = openModel(model, { doorAt = -2.8 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -2.8
	local stone: Dress.Look = { color = rgb(118, 122, 128), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(138, 84, 68), family = "brick_red" }
	local darkBase: Dress.Look = { color = rgb(58, 56, 58), family = "granite_panel" }
	local orangePortal: Dress.Look = { color = rgb(182, 74, 46), family = "metal_panel" }
	local split = -0.6

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	end
	Dress.mass(F, "BodyLeft", -h, split, 3.4, TOP, 0, b.D, stone)
	Dress.mass(F, "BodyRight", split, h, 3.4, TOP, 0, b.D, brick)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = -0.35, u1 = 4.55, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, darkBase)
	end
	-- 우측 1층 돌출 화강석 상인방 띠(실측 PAIRS/70)
	Dress.box(F, "RightFrieze", (split + h) / 2, 3.05, 0.22, h - split + 0.06, 0.68, 0.24, darkBase)

	-- 좌측 테라코타 주황 포털 파시아(실측 간판 일부 파손 → 글자 추측 금지, 깔끔한 빈 파시아) + 우편함 6단
	Dress.box(
		F,
		"OrangeCanopy",
		(-h + split) / 2,
		2.98,
		0.24,
		split + h + 0.1,
		0.62,
		0.36,
		orangePortal
	)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	addMailboxBank(F, -0.78, 1.85, 6, 0.16)
	Dress.box(
		F,
		"DoorSticker1",
		door + 0.52,
		1.45,
		0.12,
		0.28,
		0.24,
		0.015,
		{ color = rgb(242, 238, 224) }
	)
	Dress.box(
		F,
		"DoorSticker2",
		door + 0.18,
		1.45,
		0.12,
		0.24,
		0.24,
		0.015,
		{ color = rgb(224, 198, 86) }
	)
	-- 우측 정육/식육 쇼윈도 + 3장 분홍 고기 홍보 포스터(실측 그래픽 패널, 미판독 글자 생략)
	shopGlass(F, -0.35, 4.55, 0.08, 2.48, 4, INK, rgb(56, 38, 42), hasInt, 0.06)
	for _, pu in { 0.45, 2.1, 3.75 } do
		Dress.box(F, "PosterBack", pu, 1.48, 0.11, 1.04, 1.02, 0.02, { color = rgb(36, 28, 32) })
		Dress.box(
			F,
			"PosterGraphic",
			pu,
			1.56,
			0.125,
			0.84,
			0.64,
			0.015,
			{ color = rgb(196, 62, 108) }
		)
		Dress.box(F, "PosterCaption", pu, 1.1, 0.125, 0.82, 0.16, 0.015, { color = WHITE })
	end
	-- 적벽돌 체크 전면 에이프런 + 설비(h=5.0 안쪽 배치)
	Dress.box(F, "CheckApron", -2.2, 0.025, 0.85, 4.8, 0.05, 1.6, {
		color = rgb(164, 96, 74),
		family = "brick_red",
	})
	addACUnit(F, 4.25, 4.8, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addCCTV(F, -0.5, 2.7, 0.18)
	addCableBox(F, -4.35, 1.9, 0.16)
	addVentCap(F, 4.35, 2.8, 0.16)
	for _, lv in { 5.4, 8.6 } do
		win(F, -2.8, lv, 1.9, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 2.2, lv, 2.3, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	sideDetail({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = -2.8, tankU = 2.6, rail = true })
	Dress.plate(F, -0.78, "70")
end

-- 6) 강남8길 7-7 하늘담은아이 어린이집: 1층 적벽돌 + 2~4층 진회색 도장 + 서측 청록 계단벽 + 놀이터·소나무
Gangnam8North["강남8길 7-7"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 13.2
	local brick: Dress.Look = { color = rgb(146, 88, 68), family = "brick_red" }
	local darkStucco: Dress.Look = { color = rgb(82, 86, 92), family = "painted_concrete" }
	local teal: Dress.Look = { color = rgb(28, 146, 168), family = "painted_concrete" }
	local darkMetal: Dress.Look = { color = rgb(40, 42, 46), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, darkStucco)
	panelJoints(F, 3.8, TOP - 0.4, 1.6, 2.6, rgb(62, 66, 72), 0.008)
	Dress.wall(L, "TealTower", -L.width / 2, 0.8, 3.4, TOP, 0.08, teal)
	-- 1층 검은 철제 캐노피 + 기둥·갈빗대 + '하늘담은아이 어린이집' 간판·배너 + '좋은아이 어린이집' 돌출간판
	Dress.box(F, "EntryCanopy", -1.4, 3.18, 0.46, 7.8, 0.16, 0.92, darkMetal)
	for _, pu in { -5.1, -1.4, 2.3 } do
		Dress.box(F, "CanopyPost", pu, 1.6, 0.86, 0.09, 3.16, 0.09, darkMetal)
	end
	fasciaSign(F, -3.1, 2.75, 0.24, 2.6, 0.48, rgb(38, 36, 34), rgb(44, 40, 38), {
		{
			text = "하늘닮은아이 어린이집",
			color = rgb(246, 224, 118),
			sy = 0.72,
			thick = 0.02,
		},
	}, { lamps = 2 })
	Dress.sign(F, -1.6, 1.55, 0.88, 2.4, 0.78, WHITE, {
		{ text = "하늘닮은아이 어린이집", color = rgb(44, 64, 118), y = 0.26, sy = 0.28 },
		{ text = "원 아 모 집", color = rgb(206, 54, 72), y = 0.68, sy = 0.48, thick = 0.02 },
	}, { lit = false })
	Dress.blade(F, -h + 0.1, 4.6, 0.54, 1.75, WHITE, {
		{ text = "좋은아이\n어린이집", color = rgb(36, 76, 138), sy = 0.78, thick = 0.02 },
	})
	-- 출입문 + 계단·미끄럼틀 틀 + 앞마당 왜소나무 식재
	doorTrim(F, 1.8, { w = 1.45, vTop = 2.38, frame = WHITE, solidDoor = true })
	weldedRail(F, "PlaySlideRail", 0.35, 0.55, 0.65, 1.65, 1.25, 6, {
		color = rgb(196, 62, 68),
		material = METAL,
	}, false)
	addPotPlant(F, 4.4, 0.02, 0.85, rgb(124, 92, 68), 0.36, 1.25, "pine_dwarf")
	-- 2층 하부 반투명 띠유리 + 2~4층 넓은 흰 창 + 설비(PAIRS/7-7 실측)
	Dress.box(F, "SubRibbon2F", -1.6, 4.12, 0.06, 4.2, 0.72, 0.04, {
		color = rgb(164, 174, 168),
		reflect = 0.16,
	})
	Dress.box(F, "DarkSlabBand", 0, 3.62, 0.08, b.W + 0.08, 0.26, 0.14, darkMetal)
	for _, lv in { 5.4, 8.4, 11.4 } do
		win(F, -1.6, lv, 4.2, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
		win(F, 3.6, lv, 2.0, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	addACUnit(F, 5.1, 4.9, 0.02)
	addACUnit(F, 5.1, 8.1, 0.02)
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.2, INK, 0.02)
	addGasUtility(R, -2.4, 0.1, 8.4, 0.02)
	addCCTV(F, 0.8, 2.95, 0.04)
	addVentCap(F, -4.6, 6.8, 0.02)
	sideDetail({ L, R, B }, { 5.2, 8.4, 11.4 }, WHITE, GLASS_BLUE, rgb(64, 68, 74), TOP)
	addRoofGear(b, TOP, darkStucco, INK, { stairU = -3.8, tankU = 2.8, rail = true })
	Dress.plate(F, -4.8, "7-7")
end

-- 7) 강남8길 7-5: 백색 드라이비트 2층 모던 단독주택 + 1층 검은 유리 선룸 + 경사 금속 지붕 + 전면 화단
Gangnam8North["강남8길 7-5"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local whiteDry: Dress.Look = { color = rgb(236, 236, 234), family = "dryvit" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local sunGlass: Dress.Look = { color = rgb(30, 38, 46), reflect = 0.34 }
	local lowStone: Dress.Look = { color = rgb(98, 98, 102), family = "brick_beige" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, whiteDry)
	panelJoints(F, 3.2, TOP - 0.4, 1.8, 2.4, rgb(204, 204, 200), 0.008)
	-- 좌측 돌출 타워(높은 1단 경사 지붕) + 우측 낮은 경사 지붕(실측 PAIRS/7-5 비대칭 분할 지붕!)
	Dress.mass(F, "LeftTower", -h, -1.4, TOP, TOP + 1.8, 0, b.D * 0.72, whiteDry)
	local towerRoof = Dress.box(
		F,
		"TowerRoof",
		(-h - 1.4) / 2,
		TOP + 1.92,
		-b.D * 0.36,
		-1.4 + h + 0.45,
		0.16,
		b.D * 0.72 + 0.45,
		roofDark
	)
	towerRoof.CFrame *= CFrame.Angles(0, 0, -0.14)
	local rightRoof = Dress.box(
		F,
		"RightShedRoof",
		(-1.4 + h) / 2,
		TOP + 0.42,
		-b.D * 0.5,
		h + 1.4 + 0.55,
		0.18,
		b.D + 0.45,
		roofDark
	)
	rightRoof.CFrame *= CFrame.Angles(0, 0, -0.18)
	-- 1층 검은 프레임 유리 선룸 + 출입문·디딤단 + 낮은 석재 화단(관목 2주)
	Dress.box(F, "SunroomRoof", 0.2, 2.88, 0.32, 8.45, 0.16, 0.66, roofDark)
	Dress.box(F, "SunroomGlass", 0.2, 1.45, 0.26, 8.2, 2.7, 0.45, sunGlass, true)
	for i = 0, 4 do
		Dress.box(F, "SunPost", -3.9 + i * 2.05, 1.45, 0.51, 0.08, 2.75, 0.08, roofDark)
	end
	Dress.box(F, "SunTransom", 0.2, 2.25, 0.5, 8.2, 0.06, 0.06, roofDark)
	doorTrim(F, -4.6, { w = 1.15, vTop = 2.35, frame = INK, solidDoor = true, wOff = 0.08 })
	Dress.box(F, "PlanterWall", 1.8, 0.28, 0.92, 5.2, 0.52, 0.65, lowStone, true)
	addPotPlant(F, 0.2, 0.52, 0.92, rgb(74, 72, 68), 0.16, 0.72, "boxwood")
	addPotPlant(F, 3.1, 0.52, 0.92, rgb(74, 72, 68), 0.16, 0.85, "pine_dwarf")
	-- 2층 창 + 벽등 + 설비
	win(F, -3.4, 5.5, 1.25, 1.55, { frame = INK, glass = GLASS_DARK, cols = 1 })
	win(F, 1.8, 5.1, 2.1, 1.25, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.box(F, "WallLamp", -3.85, 2.1, 0.12, 0.16, 0.26, 0.14, { color = INK, material = METAL })
	addMailboxBank(F, -5.25, 1.35, 1, 0.06)
	Dress.sign(F, -5.05, 1.62, 0.12, 0.56, 0.2, rgb(44, 48, 52), {
		{ text = "7-5", color = WHITE, sy = 0.78 },
	}, { lit = false })
	addACUnit(R, -1.5, 1.4, 0.02)
	addDownpipe(F, h - 0.18, 0.1, TOP - 0.1, INK, 0.02)
	addGasUtility(L, 1.8, 0.1, 4.5, 0.02)
	addVentCap(F, 4.4, 4.2, 0.02)
	sideDetail({ L, R, B }, { 5.1 }, INK, GLASS_DARK, rgb(206, 206, 202), TOP)
	Dress.plate(F, -5.05, "7-5")
end

-- 8) 강남8길 7 에버빌: 진회색 화강석 3층 + 검은 석재 띠 + '에버빌' 명판 + 마름모 백색 방범창 + 거친돌 코너
Gangnam8North["강남8길 7"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(112, 112, 116), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(52, 54, 58), family = "tile_dark" }
	local quoin: Dress.Look = { color = rgb(156, 152, 146), material = Enum.Material.Slate }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 시그니처 검은 석재 가로 띠(F + R 래핑) + 실측 명판 '에버빌'
	Dress.box(F, "BlackBandF", 0, 3.35, 0.1, b.W + 0.14, 0.56, 0.2, darkBase)
	Dress.box(R, "BlackBandR", 0, 3.35, 0.1, b.D + 0.14, 0.56, 0.2, darkBase)
	Dress.sign(F, 0.45, 2.38, 0.16, 1.38, 0.36, rgb(32, 34, 38), {
		{ text = "에 버 빌", color = WHITE, sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -4.9, 1.48, 0.16, 0.44, 0.36, rgb(186, 42, 48), {
		{ text = "임대\n안내", color = WHITE, sy = 0.74 },
	}, { lit = false })
	-- 1층 마름모 백색 방범창(F + R) + 좌측 현관·우편함
	for _, wu in { -2.15, 2.65 } do
		win(F, wu, 2.1, 1.75, 1.28, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
		weldedGrille(F, "DiamondGrilleF", wu, 2.1, 0.14, 1.75, 1.28, 6, WHITE, true)
	end
	for _, wu in { -3.1, 2.5 } do
		win(R, wu, 2.1, 1.7, 1.28, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
		weldedGrille(R, "DiamondGrilleR", wu, 2.1, 0.14, 1.7, 1.28, 6, WHITE, true)
	end
	doorTrim(F, -4.15, { w = 1.7, vTop = 2.45, frame = INK, solidDoor = true })
	addMailboxBank(F, -5.25, 1.55, 4, 0.04)
	Dress.sign(F, -4.15, 1.42, 0.14, 0.44, 0.28, WHITE, {
		{ text = "CCTV\n녹화중", color = rgb(28, 58, 118), sy = 0.72 },
	}, { lit = false })
	-- 2~3층 창 + 남측 코너 거친돌 교차 콰인(quoins)
	for _, lv in { 5.4, 8.6 } do
		win(R, -3.2, lv, 1.85, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(R, 2.6, lv, 1.85, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(F, -1.8, lv, 2.2, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(F, 2.4, lv, 2.2, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	for qi = 0, 8 do
		local qW = if qi % 2 == 0 then 0.56 else 0.36
		Dress.box(R, "Quoin", -R.width / 2 + qW / 2, 3.9 + qi * 0.74, 0.06, qW, 0.62, 0.1, quoin)
	end
	addGasUtility(R, 4.6, 0.1, 5.2, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addACUnit(R, 0.2, 4.9, 0.02)
	addCCTV(F, -3.1, 2.95, 0.04)
	addCableBox(F, -4.85, 2.35, 0.02)
	sideDetail({ L, B }, { 5.4, 8.6 }, INK, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = -3.4, tankU = 2.6 })
	Dress.plate(F, -4.9, "7")
end

-- 9) 강남8길 68 방앗간: 밝은 은회색 화강석 2층 + 세이지그린 유리 + 금장 철제 대문·입간판·화분(북향 룸 doorAt=-2.6)
Gangnam8North["강남8길 68"] = function(model: Model)
	-- 북향 룸([-5.25,+5.25])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.6 배치
	local b, hasInt = openModel(model, { doorAt = -2.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local door = b.doorU or -2.6
	local stone: Dress.Look = { color = rgb(176, 180, 184), family = "granite_panel" }
	local goldM: Dress.Look = { color = rgb(196, 162, 72), material = METAL }

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -4.65, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = -0.35, u1 = 2.75, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 세이지그린 쇼윈도 + 방앗간 간판(전화번호 제외) + 출입문 디테일 + 셔터박스
	shopGlass(F, -4.65, door - 0.95, 0.08, 2.48, 1, INK, rgb(78, 116, 98), hasInt, 0.06)
	shopGlass(F, -0.35, 2.75, 0.08, 2.48, 2, INK, rgb(78, 116, 98), hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	fasciaSign(F, -1.1, 3.16, 0.28, 6.2, 0.94, rgb(188, 190, 194), rgb(242, 240, 244), {
		{ text = "방 앗 간", color = rgb(46, 44, 58), sy = 0.72, thick = 0.025 },
	}, { lamps = 3 })
	-- 창문 '소매떡 판매' 스티커 + 앞쪽 노란 입간판 '떡 주문 판매'(전화번호 제외)
	Dress.sign(F, 1.25, 1.72, 0.12, 0.72, 0.36, WHITE, {
		{ text = "소매떡\n판매", color = rgb(186, 42, 46), sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.box(
		F,
		"WindowNoticeBlank",
		0.55,
		1.32,
		0.12,
		0.4,
		0.34,
		0.015,
		{ color = rgb(244, 240, 232) }
	)
	Dress.sign(F, -1.35, 0.52, 0.56, 0.54, 0.78, rgb(236, 206, 56), {
		{ text = "떡 주문\n판매", color = rgb(42, 46, 96), sy = 0.68, thick = 0.02 },
	}, { lit = false })
	-- 앞쪽 소품(사진 실측): 주황 라바콘 2개, 흰 사각 화분, 킥보드, 노란 가스관 보호대·계량기·CCTV
	addCone(F, -1.85, 0.58)
	addCone(F, 2.1, 0.58)
	addPotPlant(F, 0.95, 0.02, 0.55, WHITE, 0.46, 0.56, "pot_plant")
	-- 실측 킥보드(좌측 창 앞)
	Dress.box(
		F,
		"ScooterDeck",
		-4.1,
		0.08,
		0.48,
		0.58,
		0.05,
		0.14,
		{ color = INK, material = METAL }
	)
	Dress.box(
		F,
		"ScooterStem",
		-3.86,
		0.48,
		0.48,
		0.04,
		0.76,
		0.04,
		{ color = WHITE, material = METAL }
	)
	Dress.box(
		F,
		"ScooterBar",
		-3.86,
		0.86,
		0.48,
		0.04,
		0.04,
		0.36,
		{ color = INK, material = METAL }
	)
	addGasUtility(F, 2.95, 0.1, 3.2, 0.16)
	addCCTV(F, -4.65, 2.95, 0.18)
	-- 우측 검정+금장 철제 양개 대문 + 파란 경사 차양(h=5.25 안쪽)
	Dress.box(F, "GateCanopy", 4.0, 2.75, 0.36, 2.15, 0.14, 0.72, {
		color = rgb(36, 96, 158),
		material = METAL,
	})
	Dress.box(
		F,
		"YardGate",
		4.0,
		1.2,
		0.19,
		1.95,
		2.32,
		0.07,
		{ color = rgb(34, 38, 46), material = METAL }
	)
	for _, gu in { 3.45, 4.55 } do
		Dress.box(F, "GateGoldTrim", gu, 1.25, 0.24, 0.64, 1.48, 0.02, goldM)
		Dress.box(F, "GateGoldCrest", gu, 2.38, 0.24, 0.76, 0.2, 0.02, goldM)
	end
	win(F, -2.5, 5.4, 2.1, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	win(F, 1.8, 5.4, 2.1, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	addACUnit(F, 4.35, 4.9, 0.02)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.16)
	addVentCap(F, -0.2, 4.5, 0.02)
	sideDetail({ L, R, B }, { 5.4 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, rgb(124, 128, 132), { stairU = 2.4, tankU = -2.4 })
	Dress.plate(F, -0.95, "68")
end

-- 10) 강남8길 65 ROSABLOOM: 은회색 알폴릭 패널 3층 + 주황-적색 가로 띠 + 동측(L) 1층 'ROSABLOOM' 상가
Gangnam8North["강남8길 65"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local silverPanel: Dress.Look = { color = rgb(156, 160, 166), family = "metal_panel" }
	local orangeBand: Dress.Look = { color = rgb(212, 74, 42), material = METAL }
	local silverRail: Dress.Look = { color = rgb(192, 196, 202), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, silverPanel)
	panelJoints(F, 0.8, TOP - 0.3, 0.9, 1.6, rgb(118, 122, 128), 0.008)
	panelJoints(L, 3.6, TOP - 0.3, 0.9, 1.6, rgb(118, 122, 128), 0.008)
	-- 주황 가로 띠 3단(F 북측 + L 동측 도로면 + R 서측 래핑)
	for _, bv in { 0.35, 3.62, 7.1 } do
		Dress.box(F, "OrangeBandF", 0, bv, 0.08, b.W + 0.1, 0.24, 0.14, orangeBand)
		Dress.box(L, "OrangeBandL", 0, bv, 0.08, b.D + 0.1, 0.24, 0.14, orangeBand)
		Dress.box(R, "OrangeBandR", 0, bv, 0.08, b.D + 0.1, 0.24, 0.14, orangeBand)
	end
	-- 동측 도로면(L) 1층 실측 상가 'ROSABLOOM'(보라-분홍 간판 + 청록 프레임 유리 쇼윈도)
	local ls = L.width / 2
	shopGlass(
		L,
		-ls + 0.85,
		ls - 0.85,
		0.08,
		2.65,
		4,
		rgb(42, 86, 92),
		rgb(46, 74, 82),
		false,
		0.06
	)
	doorTrim(
		L,
		0.6,
		{ w = 1.65, vTop = 2.52, frame = rgb(42, 86, 92), shutter = true, wOff = 0.09 }
	)
	fasciaSign(L, 0, 3.12, 0.26, L.width - 1.4, 0.56, rgb(76, 62, 84), rgb(156, 114, 152), {
		{ text = "ROSABLOOM", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lamps = 3 })
	Dress.sign(L, -2.1, 1.52, 0.12, 1.4, 0.32, WHITE, {
		{ text = "ROSABLOOM", color = rgb(94, 58, 92), sy = 0.68 },
	}, { lit = false })
	Dress.box(
		L,
		"DoorDecalBand",
		0.6,
		1.45,
		0.12,
		0.44,
		0.24,
		0.015,
		{ color = rgb(236, 236, 234) }
	)
	-- 북측면(F) 1~3층 창 + 시그니처 주황 눈썹 차양(실측 PAIRS/65) + 안전난간 + 중앙 2단 실외기
	for _, lv in { 1.9, 5.4, 8.6 } do
		win(F, -2.5, lv, 2.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 2.3, lv, 2.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.box(F, "WinVisorL", -2.5, lv + 0.78, 0.12, 2.98, 0.1, 0.24, orangeBand)
		Dress.box(F, "WinVisorR", 2.3, lv + 0.78, 0.12, 2.98, 0.1, 0.24, orangeBand)
		weldedRail(F, "WinRailL", -2.5, lv - 0.72, 0.16, 2.9, 0.65, 10, silverRail, false)
		weldedRail(F, "WinRailR", 2.3, lv - 0.72, 0.16, 2.9, 0.65, 10, silverRail, false)
	end
	for _, lv in { 5.4, 8.6 } do
		win(L, 0, lv, 4.6, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
		weldedRail(L, "WinRailE", 0, lv - 0.72, 0.16, 4.7, 0.65, 14, silverRail, false)
	end
	addACUnit(F, -0.1, 0.55, 0.04)
	addACUnit(F, -0.1, 1.25, 0.04)
	addDownpipe(F, h - 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addGasUtility(F, -h + 0.35, 0.1, 5.6, 0.02)
	addCCTV(L, -ls + 0.6, 2.95, 0.04)
	addCableBox(F, 4.8, 1.85, 0.02)
	addVentCap(L, ls - 0.6, 4.6, 0.02)
	sideDetail({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, rgb(118, 122, 128), TOP)
	addRoofGear(b, TOP, silverPanel, rgb(212, 74, 42), { stairU = -3.4, tankU = 2.8, rail = true })
	Dress.plate(F, -4.9, "65")
	Dress.plate(L, ls - 0.65, "65")
end

-- 11) 강남8길 7-14: 분홍회색 화강석 3층 + 거친 석재 상인방 + 1층 흑색 필로티 주차장·우측 계단 로비
Gangnam8North["강남8길 7-14"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local roseStone: Dress.Look = { color = rgb(158, 146, 144), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(52, 48, 50), family = "granite_panel" }
	local roughFrieze: Dress.Look = { color = rgb(166, 152, 146), material = Enum.Material.Slate }

	-- 1층 부분 필로티(좌·중 개방 주차) + 우측 계단 로비 + 황흑 코너 보호대 + 실측 은회색 기둥 가로띠
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 3.6, b.D, darkGranite)
	Dress.mass(F, "LobbyCore", 2.8, h, 0, 3.4, 0, b.D - 3.6, darkGranite)
	Dress.box(F, "PilotiPierL", -h + 0.45, 1.7, -0.45, 0.85, 3.4, 0.85, darkGranite, true)
	for _, bv in { 1.25, 2.25 } do
		Dress.box(F, "PierBandL", -h + 0.45, bv, 0.02, 0.88, 0.12, 0.04, roseStone)
		Dress.box(F, "PierBandR", 3.25, bv, 0.02, 0.92, 0.12, 0.04, roseStone)
	end
	Dress.box(F, "PilotiPad", -1.9, 0.04, -(b.D - 3.6) / 2, 8.8, 0.08, b.D - 3.6, {
		color = rgb(146, 144, 140),
		family = "painted_concrete",
	}, true)
	for _, gu in { -h + 0.88, 2.78 } do
		Dress.box(F, "HazardStripeY", gu, 0.75, -1.8, 0.04, 0.35, 3.2, { color = GAS_YELLOW })
		Dress.box(F, "HazardStripeB", gu, 0.45, -1.8, 0.04, 0.25, 3.2, { color = INK })
	end
	Dress.box(
		F,
		"DrainGrate",
		-1.9,
		0.085,
		-0.25,
		0.55,
		0.02,
		0.35,
		{ color = rgb(62, 66, 70), material = METAL }
	)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, roseStone)
	-- 거친 석재 상인방 띠 + 우측 유리 로비(황동-금색 프레임 실측 PAIRS/7-14)·우편함·스티커
	Dress.box(F, "StoneLintel", -1.8, 3.22, 0.12, 9.4, 0.9, 0.22, roughFrieze)
	doorTrim(F, 4.75, { w = 2.2, vTop = 2.45, frame = rgb(176, 134, 62), solidDoor = true })
	addMailboxBank(F, 3.25, 1.48, 4, 0.04)
	Dress.sign(F, 4.75, 1.48, 0.14, 0.54, 0.34, WHITE, {
		{ text = "외부인\n출입금지", color = rgb(186, 36, 40), sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, 3.25, 2.38, 0.12, 0.62, 0.28, rgb(44, 44, 48), {
		{ text = "CCTV", color = rgb(236, 206, 56), sy = 0.74 },
	}, { lit = false })
	for _, lv in { 5.4, 8.6 } do
		win(F, -2.2, lv, 2.5, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 1.1, lv, 1.2, 0.95, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
		win(F, 4.75, lv, 2.2, 2.1, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	addGasUtility(F, -h + 0.25, 0.1, 4.2, 0.04)
	addDownpipe(F, h - 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addACUnit(F, -4.5, 5.1, 0.02)
	addCCTV(F, 2.9, 2.95, 0.06)
	addVentCap(F, 0.8, 4.1, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, roseStone, INK, { stairU = 3.8, tankU = -2.4 })
	Dress.plate(F, 3.15, "7-14")
end

-- 12) 강남8길 47-18 가인빌: 은회색 화강석 3층 + 중앙 주황 계단실('가인빌') + 강남재가복지센터·북측 필로티
Gangnam8North["강남8길 47-18"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(184, 188, 192), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 46, 52), family = "granite_panel" }
	local orangeAcc: Dress.Look = { color = rgb(204, 78, 42), family = "metal_panel" }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 중앙 시그니처 주황 계단실 포털 + 실측 명판 '가인빌'(아름다운 사람들이 사는집) + 현관·차양·콘
	local cu = 0.5
	Dress.box(F, "OrangePortal", cu, 5.3, 0.14, 3.45, 10.5, 0.24, orangeAcc)
	Dress.box(
		F,
		"PortalBrow",
		cu,
		2.58,
		0.34,
		2.75,
		0.1,
		0.26,
		{ color = rgb(58, 60, 66), material = METAL }
	)
	doorTrim(F, cu, { w = 2.4, vTop = 2.48, frame = INK, solidDoor = true, wOff = 0.28 })
	Dress.sign(F, cu, 3.08, 0.3, 2.35, 0.62, rgb(42, 42, 46), {
		{ text = "가 인 빌", color = WHITE, y = 0.38, sy = 0.56, thick = 0.02 },
		{
			text = "아름다운 사람들이 사는집",
			color = rgb(222, 224, 228),
			y = 0.78,
			sy = 0.24,
		},
	}, { lit = false })
	win(F, cu + 2.95, 2.6, 1.05, 0.75, { frame = INK, glass = GLASS_DARK, cols = 1 })
	win(F, cu, 5.8, 2.55, 2.6, {
		frame = INK,
		glass = rgb(52, 118, 168),
		cols = 2,
		rows = 2,
		w = 0.22,
	})
	win(F, cu, 9.0, 2.55, 2.1, {
		frame = INK,
		glass = rgb(52, 118, 168),
		cols = 2,
		w = 0.22,
	})
	addCone(F, cu - 0.95, 0.52)
	addMailboxBank(F, cu + 1.15, 1.55, 4, 0.26)
	-- 좌측 1층 창 + 파랑/분홍/노랑 복지센터 간판 3종(전화번호 제외) + 47-18 번호판 + CCTV
	win(F, -3.5, 2.55, 2.55, 1.05, { frame = INK, glass = GLASS_DARK, cols = 2, w = 0.04 })
	Dress.sign(F, -3.5, 1.48, 0.14, 2.45, 1.05, rgb(42, 86, 168), {
		{ text = "강남재가복지센터", color = WHITE, y = 0.28, sy = 0.34, thick = 0.02 },
		{
			text = "슬기로운재가복지센터",
			color = rgb(252, 228, 108),
			y = 0.72,
			sy = 0.32,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(F, -3.5, 0.76, 0.14, 2.45, 0.36, rgb(236, 206, 56), {
		{ text = "요양보호사 수시모집", color = INK, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -5.3, 1.88, 0.14, 0.85, 0.26, rgb(32, 62, 116), {
		{ text = "강남8길", color = WHITE, sy = 0.72 },
	}, { lit = false })
	addCCTV(F, -5.2, 3.05, 0.06)
	-- 북측면(L): 노란 돌출 파시아 '강남재가복지센터' + 대형 노란 안내판 + 우측 복지센터 보드 + 2층 주황 창틀 + 녹색 필로티 램프·화분
	fasciaSign(L, 2.8, 2.85, 0.24, 4.4, 1.12, rgb(44, 46, 52), rgb(236, 206, 56), {
		{
			text = "강남 재가 복지 센터",
			color = rgb(24, 52, 124),
			sy = 0.68,
			thick = 0.025,
		},
	}, { lamps = 2 })
	Dress.sign(L, 2.8, 1.38, 0.14, 3.4, 1.25, rgb(236, 206, 56), {
		{
			text = "방문요양 · 방문목욕\n장기요양등급 신청안내",
			color = rgb(24, 52, 124),
			sy = 0.6,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(L, -3.6, 1.65, 0.14, 1.65, 1.05, rgb(42, 86, 168), {
		{
			text = "강남재가복지센터\n요양보호사 수시모집",
			color = rgb(252, 232, 112),
			sy = 0.64,
		},
	}, { lit = false })
	Dress.box(L, "OrangeWinFrame", -0.8, 5.4, 0.1, 3.2, 1.85, 0.16, orangeAcc)
	win(L, -0.8, 5.4, 2.6, 1.35, { frame = INK, glass = GLASS_BLUE, cols = 2, w = 0.14 })
	Dress.box(L, "GreenRamp", 0.5, 0.04, 0.65, 3.4, 0.08, 1.2, {
		color = rgb(58, 122, 92),
		family = "painted_concrete",
	})
	addGasUtility(L, -1.5, 0.1, 3.8, 0.04)
	addPotPlant(L, -1.0, 0.02, 0.45, rgb(156, 78, 54), 0.32, 0.48, "pot_plant")
	addPotPlant(L, -0.5, 0.02, 0.45, rgb(156, 78, 54), 0.28, 0.42, "pot_plant")
	for _, lv in { 5.4, 8.6 } do
		win(F, -4.6, lv, 2.5, 1.5, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(F, 5.2, lv, 2.2, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addACUnit(F, 5.2, 4.35, 0.02)
	addVentCap(F, 4.2, 3.1, 0.02)
	sideDetail({ R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = cu, tankU = -4.2 })
	Dress.plate(F, -1.45, "47-18")
end

-- 13) 강남8길 66 청원 식육식당: 분홍회색 화강석 3층 + 녹색 기와 처마 + 메뉴판·화분 진열대·벤치(북향 룸 doorAt=-2.45)
Gangnam8North["강남8길 66"] = function(model: Model)
	-- 북향 룸([-4.9,+4.9])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.45 배치
	local b, hasInt = openModel(model, { doorAt = -2.45 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local door = b.doorU or -2.45
	local roseStone: Dress.Look = { color = rgb(158, 142, 142), family = "granite_panel" }
	local tileGreen: Dress.Look = { color = rgb(44, 92, 82), material = Enum.Material.Slate }
	local woodRack: Dress.Look = { color = rgb(148, 104, 68), material = Enum.Material.WoodPlanks }

	if hasInt then
		prepareInterior(model, b, door, roseStone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, roseStone)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, roseStone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, roseStone, {
		{ u0 = -4.25, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 2.65, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, roseStone)
	end
	-- 우측 계단실 돌출 매스(PAIRS/66 실측: 따뜻한 갈회색 화강석 +0.32m 돌출)
	Dress.box(F, "StairWing", 4.0, 5.2, 0.16, 2.1, TOP, 0.32, {
		color = rgb(138, 118, 114),
		family = "granite_panel",
	})

	-- 1층 청원 식육식당 쇼윈도 + 출입문 + 메뉴 데칼 + 빨간 상단 띠 + 청기와 처마
	shopGlass(F, -4.25, door - 0.95, 0.08, 2.48, 1, WHITE, rgb(56, 42, 42), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.65, 0.08, 2.48, 2, WHITE, rgb(56, 42, 42), hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = WHITE, shutter = true, wOff = 0.1 })
	Dress.sign(F, -3.7, 2.32, 0.13, 1.15, 0.28, rgb(144, 34, 42), {
		{ text = "전국택배 가능", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, door, 2.32, 0.13, 1.55, 0.28, rgb(144, 34, 42), {
		{ text = "어서오십시오", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, 0.65, 2.32, 0.13, 1.35, 0.28, rgb(144, 34, 42), {
		{ text = "단체환영", color = WHITE, sy = 0.72 },
	}, { lit = false })
	-- 좌측 창 메뉴 목록 + 우측 '청원' 캘리그라피
	Dress.sign(F, -3.75, 1.35, 0.12, 0.95, 1.25, rgb(224, 218, 212), {
		{ text = "청 원", color = rgb(36, 78, 134), y = 0.2, sy = 0.28, thick = 0.02 },
		{
			text = "갈비살 · 안창살\n소등심 · 소갈비\n생삼겹살",
			color = rgb(72, 34, 38),
			y = 0.64,
			sy = 0.48,
		},
	}, { lit = false })
	Dress.sign(F, 1.25, 1.55, 0.12, 1.25, 0.62, nil, {
		{ text = "청 원", color = WHITE, sy = 0.78, stroke = INK, thick = 0.02 },
	}, { lit = false })
	-- 녹색 기와 처마 + 처마 끝 막새 줄 + 2층 돌출 '청원 식육식당' 간판
	local eave = Dress.box(F, "GreenTileEave", -0.8, 3.28, 0.36, 7.3, 0.22, 0.68, tileGreen)
	eave.CFrame *= CFrame.Angles(0.32, 0, 0)
	for i = 0, 12 do
		local tu = -4.2 + i * 0.56
		Dress.box(F, "TileRoll", tu, 3.16, 0.66, 0.18, 0.16, 0.12, tileGreen)
	end
	Dress.blade(F, 2.85, 5.4, 0.54, 2.2, rgb(118, 34, 46), {
		{ text = "청원\n식육\n식당", color = WHITE, sy = 0.8, thick = 0.02 },
	})
	-- 우측 계단실 청색 유리 커튼월 + 초록 아치 캐노피(갈빗대 포함) + 현관
	win(
		F,
		4.0,
		6.2,
		1.85,
		5.2,
		{ frame = INK, glass = rgb(44, 108, 166), cols = 2, rows = 3, w = 0.32 }
	)
	awningRibbed(F, 4.0, 2.62, 2.25, 0.68, 0.24, rgb(42, 92, 72), 4)
	doorTrim(F, 4.0, { w = 1.65, vTop = 2.38, frame = INK, solidDoor = true, wOff = 0.32 })
	-- 실측 전면 소품(출입문 door=-2.45 좌우 완전히 비움!): 우측 평상 벤치 + 2단 화분 진열대 + 화분 6개
	Dress.box(F, "ShopBench", 0.55, 0.36, 0.62, 1.55, 0.1, 0.68, { color = rgb(232, 230, 224) })
	for _, bx in { -0.05, 1.15 } do
		Dress.box(F, "BenchLeg", bx, 0.18, 0.62, 0.08, 0.36, 0.58, woodRack)
	end
	Dress.box(F, "PlantShelf1", 2.75, 0.38, 0.56, 1.55, 0.06, 0.44, woodRack)
	Dress.box(F, "PlantShelf2", 2.75, 0.72, 0.46, 1.55, 0.06, 0.36, woodRack)
	for _, px in { 2.1, 3.4 } do
		Dress.box(F, "ShelfLeg", px, 0.38, 0.52, 0.06, 0.74, 0.38, woodRack)
	end
	addPotPlant(F, 2.25, 0.42, 0.62, rgb(156, 84, 58), 0.22, 0.34, "pot_plant")
	addPotPlant(F, 2.75, 0.75, 0.48, WHITE, 0.22, 0.36, "pot_plant")
	addPotPlant(F, 3.25, 0.42, 0.62, rgb(64, 118, 72), 0.22, 0.32, "pot_plant")
	addPotPlant(F, 3.65, 0.02, 0.72, rgb(146, 78, 54), 0.28, 0.45, "pot_plant")
	addPotPlant(F, 4.35, 0.02, 0.86, WHITE, 0.24, 0.38, "pot_plant")
	for _, lv in { 5.4, 8.6 } do
		win(F, -1.5, lv, 2.1, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 1.3, lv, 1.25, 1.0, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	end
	addACUnit(F, -4.25, 4.6, 0.02)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.16)
	addGasUtility(R, -1.8, 0.1, 6.2, 0.02)
	addCCTV(F, -0.4, 2.95, 0.18)
	addVentCap(F, 1.5, 4.2, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, roseStone, INK, { stairU = 3.8, tankU = -2.4 })
	Dress.plate(F, 3.05, "66")
end

-- 14) 강남8길 47-17 해밀촌: 회색 화강석 3층 + 적벽돌 기단·포인트 + 동측(L) 개방 주차장('해밀촌')
Gangnam8North["강남8길 47-17"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(158, 158, 154), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(146, 84, 68), family = "brick_red" }
	local creamYel: Dress.Look = { color = rgb(198, 192, 122), family = "painted_concrete" }

	-- 1층 서반 통몸통 + 동측(L) 개방 주차장(초록 에폭시 바닥·주차선)
	Dress.mass(F, "GroundCoreW", -0.5, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "GarageWallN", -h, -0.5, 0, 3.4, 0, 1.2, brick)
	Dress.mass(F, "GarageWallS", -h, -0.5, 0, 3.4, b.D - 1.4, b.D, brick)
	Dress.box(F, "GaragePad", (-h - 0.5) / 2, 0.04, -b.D / 2, h - 0.5, 0.08, b.D - 2.6, {
		color = rgb(62, 124, 92),
		family = "painted_concrete",
	}, true)
	for _, pz in { -b.D * 0.34, -b.D * 0.66 } do
		Dress.box(
			F,
			"GarageLine",
			(-h - 0.5) / 2,
			0.085,
			pz,
			h - 1.2,
			0.01,
			0.09,
			{ color = WHITE }
		)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 북측면(F): 1층 상단 연노랑 띠 + 세로 적벽돌 포인트 기둥
	Dress.box(F, "YellowBandF", 0, 3.45, 0.1, b.W + 0.1, 0.36, 0.18, creamYel)
	Dress.box(F, "BrickColumn", -1.4, 6.9, 0.08, 3.2, 6.9, 0.14, brick)
	Dress.box(F, "YellowTrimL", -3.15, 6.9, 0.1, 0.28, 6.9, 0.16, creamYel)
	Dress.box(F, "YellowTrimR", 0.35, 6.9, 0.1, 0.28, 6.9, 0.16, creamYel)
	-- 동측면(L): '해밀촌' 금색 입체글자 + 연노랑 주차장 상인방 + 우편함·주의판
	Dress.box(L, "YellowLintelL", 0, 3.3, 0.12, L.width + 0.1, 0.54, 0.22, creamYel)
	Dress.sign(L, 2.2, 3.3, 0.25, 2.4, 0.44, nil, {
		{ text = "해 밀 촌", color = rgb(206, 178, 78), sy = 0.8, stroke = INK, thick = 0.02 },
	}, { lit = false })
	Dress.sign(L, -5.6, 2.05, 0.12, 0.72, 0.42, WHITE, {
		{ text = "입주자\n전용주차", color = rgb(186, 36, 40), sy = 0.74 },
	}, { lit = false })
	Dress.sign(F, -4.6, 2.25, 0.12, 0.64, 0.34, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.72 },
	}, { lit = false })
	addMailboxBank(L, 5.75, 1.55, 4, 0.04)
	for _, lv in { 5.4, 8.6 } do
		win(F, -4.6, lv, 2.0, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, -1.4, lv, 2.1, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2, w = 0.08 })
		win(F, 3.8, lv, 2.0, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(L, -2.5, lv, 1.9, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(L, 2.5, lv, 1.9, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	win(F, -1.4, 1.85, 1.9, 1.3, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	addDownpipe(L, -L.width / 2 + 0.25, 0.1, TOP - 0.2, WHITE, 0.02)
	addGasUtility(F, h - 0.45, 0.1, 5.8, 0.02)
	addACUnit(F, 1.4, 4.9, 0.02)
	addCCTV(L, 4.8, 2.95, 0.06)
	addVentCap(L, 0.1, 4.1, 0.02)
	sideDetail({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = 3.2, tankU = -3.4 })
	Dress.plate(L, 6.25, "47-17")
end

-- 15) 강남8길 7-4 하이-엠솔루션: 진회색 화강석 3층 + 1층 검은 화강석·자홍 띠 통유리(북향 룸 doorAt=3.8 교정!)
Gangnam8North["강남8길 7-4"] = function(model: Model)
	-- 북향 룸([-4.8,+7.2], rc=+1.2)에서 |doorU - rc| >= 2.4 확보를 위해 doorAt=3.8 배치(|3.8-1.2|=2.6)
	local b, hasInt = openModel(model, { doorAt = 3.8 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 3.8
	local stone: Dress.Look = { color = rgb(124, 124, 128), family = "granite_panel" }
	local blackBase: Dress.Look = { color = rgb(38, 38, 42), family = "granite_panel" }
	local magenta = rgb(162, 34, 84)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, blackBase)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 투명 유리는 북향 룸([-4.8,+7.2]) 안쪽인 [-4.5, +6.6]에만 배치(FillerL [-7.2,-4.8] 비침범)
	Dress.wall(F, "Black1F", -h, h, 0, 3.4, 0.16, blackBase, {
		{ u0 = -4.5, u1 = door - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = door + 0.95, u1 = 6.55, v0 = 0.08, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, blackBase)
	end

	-- 1층 통유리 + 자홍색 '하이-엠솔루션' 창별 띠(PAIRS/7-4 실측: 칸마다 또렷한 글자!) + 출입문·셔터박스
	shopGlass(F, -4.5, door - 0.95, 0.08, 2.55, 3, rgb(146, 150, 154), GLASS_DARK, hasInt, 0.06)
	shopGlass(F, door + 0.95, 6.55, 0.08, 2.55, 2, rgb(146, 150, 154), GLASS_DARK, hasInt, 0.06)
	doorTrim(
		F,
		door,
		{ w = 1.9, vTop = 2.55, frame = rgb(146, 150, 154), shutter = true, wOff = 0.1 }
	)
	for _, pu in { -3.3, -0.85, 1.6 } do
		Dress.sign(F, pu, 1.28, 0.14, 2.35, 0.22, magenta, {
			{ text = "하이-엠솔루션", color = WHITE, sy = 0.76 },
		}, { lit = false })
	end
	Dress.sign(F, 5.65, 1.28, 0.14, 1.75, 0.22, magenta, {
		{ text = "하이-엠솔루션", color = WHITE, sy = 0.76 },
	}, { lit = false })
	-- 서측면(R): Side1F(0.12) 바깥쪽 wOff=0.16 배치(매립 방지!)
	shopGlass(R, -4.8, 4.2, 0.08, 2.55, 4, rgb(146, 150, 154), GLASS_DARK, false, 0.16)
	for _, pu in { -3.6, -1.4, 0.8, 3.0 } do
		Dress.sign(R, pu, 1.28, 0.22, 2.1, 0.22, magenta, {
			{ text = "하이-엠솔루션", color = WHITE, sy = 0.76 },
		}, { lit = false })
	end

	for _, lv in { 5.4, 8.6 } do
		win(F, -3.5, lv, 2.4, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 2.5, lv, 2.4, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(R, 0.8, lv, 3.0, 1.55, { frame = INK, glass = rgb(54, 124, 184), cols = 2 })
	end
	addACUnit(F, -5.8, 4.8, 0.02)
	addACUnit(R, -4.6, 5.2, 0.02)
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.16)
	addGasUtility(F, h - 0.3, 0.1, 5.6, 0.16)
	addCCTV(F, -4.7, 2.95, 0.18)
	addCableBox(F, -6.2, 1.5, 0.16)
	addVentCap(R, 4.4, 3.1, 0.14)
	sideDetail({ L, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = -4.2, tankU = 3.2, rail = true })
	Dress.plate(F, -5.8, "7-4")
end

-- 16) 강남8길 64: 베이지 벽돌 2층 단독주택 + 아치형 대문 포털·은색 철문 + 유리블록 계단창 + 기와 처마 + 우측 온실
Gangnam8North["강남8길 64"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local beigeBrick: Dress.Look = { color = rgb(186, 166, 134), family = "brick_beige" }
	local tileRoof: Dress.Look = { color = rgb(74, 72, 70), material = Enum.Material.Slate }
	local capStone: Dress.Look = { color = rgb(214, 212, 206), family = "granite_panel" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, beigeBrick)
	panelJoints(F, 3.4, TOP - 0.4, 1.6, 0, rgb(156, 136, 108), 0.008)
	-- 좌측 세로 유리블록 계단창(실측 2열 유리블록) + 2층 최상단 블록창
	win(F, -3.3, 4.35, 1.18, 5.1, {
		frame = WHITE,
		glass = rgb(184, 198, 204),
		cols = 2,
		rows = 7,
		stain = false,
	})
	win(
		F,
		-3.3,
		7.1,
		1.05,
		0.65,
		{ frame = WHITE, glass = rgb(184, 198, 204), cols = 3, stain = false }
	)
	-- 전방 돌출 아치형 벽돌 대문 포털(PAIRS/64 실측: w=0.82m 전방 돌출) + 좌·우 마당 담장 + 은색 양개 대문 + 상단 에어컨
	Dress.box(F, "GatePortalTop", 0.5, 2.86, 0.82, 4.7, 0.72, 0.46, beigeBrick, true)
	Dress.box(F, "GatePortalCap", 0.5, 3.26, 0.82, 4.86, 0.1, 0.54, capStone)
	for _, pu in { -1.6, 2.6 } do
		Dress.box(F, "GatePillar", pu, 1.45, 0.82, 0.56, 2.88, 0.46, beigeBrick, true)
	end
	weldedGrille(F, "OrnateGate", 0.5, 1.25, 0.84, 3.62, 2.38, 12, rgb(166, 172, 178), true)
	Dress.box(F, "GateBacking", 0.5, 1.25, 0.8, 3.62, 2.38, 0.04, {
		color = rgb(118, 124, 130),
		material = METAL,
	})
	addACUnit(F, 0.5, 3.74, 0.04)
	-- 좌측 낮은 마당 담장 + 흰 격자창(실측 PAIRS/64)
	Dress.box(F, "LeftYardWall", -3.45, 0.88, 0.82, 2.8, 1.72, 0.28, beigeBrick, true)
	Dress.box(F, "LeftWallCap", -3.45, 1.78, 0.82, 2.9, 0.08, 0.34, capStone)
	weldedGrille(F, "LeftCutoutGrille", -3.85, 1.18, 0.88, 1.15, 0.62, 6, WHITE, false)
	-- 우측 녹색 반투명 아치 온실 + 담장 격자창 + 파랑/초록 플라스틱 상자(사진 실측!)
	Dress.box(F, "CarportArch", 4.05, 2.68, 0.45, 2.35, 0.42, 0.9, {
		color = rgb(72, 146, 132),
		material = METAL,
	})
	Dress.box(F, "SideYardWall", 4.05, 0.88, 0.82, 2.35, 1.72, 0.28, beigeBrick, true)
	Dress.box(F, "SideWallCap", 4.05, 1.78, 0.82, 2.45, 0.08, 0.34, capStone)
	weldedGrille(F, "WallCutoutGrille", 4.05, 1.18, 0.88, 1.25, 0.62, 6, WHITE, false)
	Dress.box(F, "BlueCrate", 4.35, 0.2, 0.48, 0.52, 0.36, 0.38, { color = rgb(44, 108, 186) })
	Dress.box(F, "GreenCrate", 4.9, 0.2, 0.48, 0.52, 0.36, 0.38, { color = rgb(42, 132, 74) })
	-- 2층 창 + 기와 처마 + 우편함·설비
	win(F, 0.6, 5.45, 2.45, 1.48, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "TileCoping", 0.6, TOP + 0.18, 0.14, 6.2, 0.28, 0.42, tileRoof)
	for i = 0, 10 do
		Dress.box(F, "RoofTileRoll", -2.3 + i * 0.58, TOP + 0.1, 0.34, 0.18, 0.16, 0.12, tileRoof)
	end
	addMailboxBank(F, 2.65, 1.48, 1, 0.36)
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.1, rgb(124, 118, 110), 0.02)
	addGasUtility(L, -2.2, 0.1, 4.6, 0.02)
	addVentCap(F, -1.8, 4.6, 0.02)
	sideDetail({ L, R, B }, { 5.4 }, INK, GLASS_BLUE, rgb(156, 136, 108), TOP)
	addRoofGear(b, TOP, beigeBrick, rgb(74, 72, 70), { stairU = -3.2, tankU = 2.2 })
	Dress.plate(F, 2.55, "64")
end

-- 17) 강남8길 59 백두동물병원 · Ce cconno · 허브향기: 3상가 복합 전면 + 청색 유리 계단탑(북향 룸 doorAt=-3.2)
Gangnam8North["강남8길 59"] = function(model: Model)
	-- 북향 룸([-5.55,+6.55])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-3.2 배치
	local b, hasInt = openModel(model, { doorAt = -3.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -3.2
	local stone: Dress.Look = { color = rgb(164, 164, 168), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(72, 74, 78), family = "granite_panel" }
	local crimson = rgb(168, 44, 58)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 투명 유리는 북향 룸([-5.55,+6.55]) 안쪽인 [-5.3, +3.6]에만 배치
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = -5.3, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = -0.5, v0 = 0.08, v1 = 2.48 },
		{ u0 = 0.1, u1 = 3.55, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- [상가1] 좌측 백두동물병원: 분리 와인색 어닝(PAIRS/59 실측) + 회색 석재 위 적갈색 입체 글자 + 창문 검정/흰 진료띠
	shopGlass(F, -5.3, door - 0.95, 0.08, 2.48, 1, INK, GLASS_DARK, hasInt, 0.06)
	shopGlass(F, door + 0.95, -0.5, 0.08, 2.48, 2, INK, GLASS_DARK, hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	awningRibbed(F, door, 2.55, 2.85, 0.68, 0.24, crimson, 4)
	Dress.sign(F, -2.9, 3.06, 0.2, 4.4, 0.68, nil, {
		{
			text = "백두동물병원",
			color = rgb(124, 34, 42),
			sy = 0.78,
			stroke = rgb(214, 214, 218),
			thick = 0.015,
		},
	})
	Dress.sign(F, -4.72, 1.05, 0.13, 1.05, 0.24, rgb(32, 34, 38), {
		{ text = "대동물 진료", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, -1.38, 1.05, 0.13, 1.65, 0.24, rgb(32, 34, 38), {
		{ text = "백두동물병원 · 출장진료", color = WHITE, sy = 0.7 },
	}, { lit = false })

	-- [상가2] 중앙 Ce cconno 가죽공방: 흰 파시아 + 독립 와인 어닝(2.25m) + 세로 안내판 + 창문 영문 레터링
	shopGlass(F, 0.1, 3.55, 0.08, 2.48, 2, WHITE, rgb(86, 88, 92), hasInt, 0.06)
	awningRibbed(F, 2.15, 2.55, 2.25, 0.62, 0.22, crimson, 3)
	fasciaSign(F, 1.82, 3.12, 0.26, 3.7, 0.84, rgb(188, 190, 196), rgb(236, 236, 240), {
		{ text = "Ce  cconno", color = rgb(58, 60, 68), y = 0.44, sy = 0.56, thick = 0.02 },
		{
			text = "leather studio · 가죽공방",
			color = rgb(104, 106, 112),
			y = 0.82,
			sy = 0.22,
		},
	}, { lamps = 2 })
	Dress.sign(F, -0.18, 2.08, 0.18, 0.42, 0.76, WHITE, {
		{ text = "가죽공방\n원데이\n클래스", color = rgb(62, 64, 72), sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, 1.1, 1.48, 0.12, 1.35, 1.15, nil, {
		{
			text = "cconno\nFOR YOUR STYLE\none day class\ncustom · reform",
			color = WHITE,
			sy = 0.68,
			stroke = INK,
			thick = 0.015,
		},
	}, { lit = false })

	-- [상가3] 우측 계단실 청색 유리 커튼월 + 주황 '허브향기' 간판·현관 + 분홍 주차 콘
	Dress.box(F, "TowerCanopy", 5.2, 2.86, 0.26, 2.35, 0.48, 0.46, {
		color = rgb(214, 76, 36),
		material = METAL,
	})
	Dress.sign(F, 5.2, 2.86, 0.51, 2.0, 0.34, nil, {
		{
			text = "허브향기",
			color = rgb(36, 32, 30),
			sy = 0.78,
			stroke = WHITE,
			thick = 0.015,
		},
	}, { lit = false })
	doorTrim(F, 5.2, { w = 1.9, vTop = 2.38, frame = INK, solidDoor = true, wOff = 0.18 })
	Dress.box(F, "PinkStandee", 6.1, 0.38, 0.65, 0.26, 0.72, 0.26, { color = rgb(224, 146, 164) })
	win(
		F,
		5.2,
		7.0,
		2.1,
		6.4,
		{ frame = INK, glass = rgb(44, 108, 166), cols = 2, rows = 4, stain = false }
	)
	-- 전면 적벽돌 주차장(흰 주차선 포함, PAIRS/59 실측) + 2~3층 창 + 발코니 난간 + 설비
	Dress.box(F, "BrickApron", 0.2, 0.025, 1.45, b.W - 0.8, 0.05, 2.8, {
		color = rgb(164, 96, 74),
		family = "brick_red",
	})
	for _, lu in { -3.8, -1.1, 1.6, 4.3 } do
		Dress.box(F, "ParkingLine", lu, 0.055, 1.45, 0.09, 0.01, 2.6, { color = WHITE })
	end
	for _, lv in { 5.4, 8.6 } do
		win(F, -3.2, lv, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 1.6, lv, 2.0, 1.2, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	weldedRail(F, "Balcony2F", -3.2, 4.65, 0.16, 2.35, 0.72, 9, {
		color = rgb(192, 196, 202),
		material = METAL,
	}, false)
	addACUnit(R, -2.5, 1.1, 0.04)
	addACUnit(R, -1.2, 1.1, 0.04)
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.16)
	addGasUtility(L, 1.8, 0.1, 6.2, 0.02)
	addCCTV(F, -0.2, 2.8, 0.18)
	addVentCap(F, 3.8, 4.2, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = 4.6, tankU = -3.4, rail = true })
	Dress.plate(F, -0.2, "59")
end

-- 18) 강남8길 47-14 Story Flower: 은회색 화강석 2층 + 검은 1층 + 청록 갈빗대 어닝·빨간 돌출간판·화분(북향 룸 doorAt=-2.6)
Gangnam8North["강남8길 47-14"] = function(model: Model)
	-- 북향 룸([-5.5,+5.5])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.6 배치
	local b, hasInt = openModel(model, { doorAt = -2.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local door = b.doorU or -2.6
	local stone: Dress.Look = { color = rgb(174, 174, 178), family = "granite_panel" }
	local blackFascia: Dress.Look = { color = rgb(32, 34, 38), family = "metal_panel" }
	local tealAwning = rgb(18, 152, 174)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, blackFascia)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Black1F", -h, h, 0, 3.4, 0.16, blackFascia, {
		{ u0 = -4.65, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 4.65, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end
	panelJoints(F, 2.55, 3.35, 0.4, 1.4, rgb(18, 20, 24), 0.165)

	-- Story Flower 쇼윈도 + 출입문 + 청록 갈빗대 어닝(PAIRS/47-14 실측: 좌측 창은 빼고 출입문+우측 창만 덮음!)
	shopGlass(F, -4.65, door - 0.95, 0.08, 2.48, 1, INK, rgb(44, 52, 48), hasInt, 0.06)
	shopGlass(F, door + 0.95, 4.65, 0.08, 2.48, 3, INK, rgb(44, 52, 48), hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	awningRibbed(F, 1.0, 2.56, 7.6, 0.78, 0.24, tealAwning, 7)
	Dress.sign(F, 3.9, 2.18, 0.8, 1.35, 0.22, nil, {
		{ text = "스토리 플라워", color = WHITE, sy = 0.74 },
	}, { lit = false })
	-- 매끈한 검은 금속 파시아 위 직접 부착 입체 간판(빨간 뱃지 '이야기가 있는 꽃' + 흰 'Story Flower')
	Dress.box(F, "RedBadge", -1.45, 3.04, 0.19, 1.95, 0.34, 0.04, { color = rgb(196, 44, 52) })
	Dress.sign(F, 1.05, 3.04, 0.22, 6.8, 0.68, nil, {
		{ text = "이야기가 있는 꽃", color = WHITE, x = 0.16, sx = 0.26, sy = 0.38 },
		{ text = "Story Flower", color = WHITE, x = 0.62, sx = 0.64, sy = 0.82, thick = 0.025 },
	})
	Dress.blade(F, -3.55, 3.2, 0.44, 0.88, rgb(188, 38, 46), {
		{ text = "이야기가\n있는 꽃\nStory", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	-- 창문 흰 영문·한글 레터링(실측 사진 기준) + 우측 쇼윈도 실측 포스터 보드
	Dress.sign(F, 0.55, 1.48, 0.12, 1.85, 0.34, nil, {
		{
			text = "Story Flower · 이야기가 있는 꽃",
			color = WHITE,
			sy = 0.72,
			stroke = INK,
			thick = 0.015,
		},
	}, { lit = false })
	Dress.box(
		F,
		"WindowBoardR",
		4.15,
		1.55,
		0.11,
		0.76,
		0.68,
		0.015,
		{ color = rgb(238, 236, 230) }
	)
	-- 실측 전면 소품(door=-2.6 비움!): 라바콘 2개 + 화분 3개
	addCone(F, -4.15, 0.55)
	addCone(F, -3.72, 0.55)
	addPotPlant(F, -0.55, 0.02, 0.52, rgb(52, 54, 58), 0.32, 0.58, "pot_plant")
	addPotPlant(F, 1.65, 0.02, 0.55, rgb(156, 86, 62), 0.28, 0.46, "pot_plant")
	addPotPlant(F, 2.35, 0.02, 0.52, rgb(52, 54, 58), 0.3, 0.52, "pot_plant")
	win(F, -3.2, 5.4, 2.0, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	win(F, 2.6, 5.4, 3.2, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	addACUnit(F, 4.85, 4.7, 0.02)
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.2, INK, 0.16)
	addGasUtility(R, -1.8, 0.1, 4.8, 0.02)
	addCCTV(F, -4.85, 2.95, 0.18)
	addVentCap(F, -0.4, 4.6, 0.02)
	sideDetail({ L, R, B }, { 5.4 }, INK, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = -3.6, tankU = 2.4 })
	Dress.plate(F, -5.05, "47-14")
end

-- 19) 강남8길 13 맑은누리: 연아이보리 화강석 3층 + 흑색 필로티('맑은누리') + 양측 청색 유리 계단탑
Gangnam8North["강남8길 13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(212, 206, 202), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(42, 42, 46), family = "granite_panel" }
	local brickIn: Dress.Look = { color = rgb(118, 72, 58), family = "brick_red" }

	-- 1층 필로티(좌측 로비 + 개방 주차장 + 황흑 코너 보호대·주차선·우편함)
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D / 2, b.W - 0.1, 0.08, b.D - 0.1, {
		color = rgb(164, 162, 158),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "PilotiLine", 1.1, 0.085, -b.D * 0.45, 0.09, 0.01, b.D * 0.65, { color = WHITE })
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 2.6, b.D, brickIn)
	Dress.mass(F, "LobbyCore", -h, -2.55, 0, 3.4, 0.04, b.D - 2.6, blackGranite)
	doorTrim(F, -4.05, { w = 2.2, vTop = 2.42, frame = INK, solidDoor = true, wOff = 0.04 })
	Dress.box(F, "PilotiPierR", h - 0.4, 1.7, -0.4, 0.65, 3.4, 0.7, blackGranite, true)
	Dress.box(F, "PilotiPierMid", h - 0.4, 1.7, -b.D * 0.5, 0.55, 3.4, 0.55, blackGranite, true)
	-- 필로티 벽면 황흑 코너 보호대 + 우편함
	for _, px in { -2.52, h - 0.74 } do
		Dress.box(F, "PilotiGuardY", px, 0.72, -1.6, 0.04, 0.34, 2.8, { color = GAS_YELLOW })
		Dress.box(F, "PilotiGuardB", px, 0.42, -1.6, 0.04, 0.24, 2.8, { color = INK })
	end
	addMailboxBank(F, -2.5, 1.55, 4, -1.2)
	Dress.box(F, "PilotiFascia", 0, 3.08, 0.1, b.W + 0.1, 0.72, 0.22, blackGranite)
	Dress.sign(F, 1.2, 3.1, 0.23, 1.95, 0.46, rgb(138, 128, 122), {
		{ text = "맑 은 누 리", color = INK, sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -4.05, 1.48, 0.1, 0.48, 0.3, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.74 },
	}, { lit = false })
	Dress.sign(F, h - 0.4, 1.65, 0.14, 0.44, 0.32, WHITE, {
		{ text = "입주자\n전용", color = rgb(186, 36, 40), sy = 0.72 },
	}, { lit = false })

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	win(
		F,
		-4.1,
		6.9,
		2.3,
		6.2,
		{ frame = INK, glass = rgb(54, 114, 166), cols = 2, rows = 4, stain = false }
	)
	win(
		F,
		4.4,
		6.9,
		1.7,
		6.2,
		{ frame = INK, glass = rgb(54, 114, 166), cols = 1, rows = 4, stain = false }
	)
	for _, lv in { 5.4, 8.6 } do
		win(F, 0.2, lv, 2.4, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	addACUnit(F, 2.2, 4.8, 0.02)
	addDownpipe(F, h - 0.18, 0.1, TOP - 0.2, INK, 0.02)
	addGasUtility(L, 1.8, 0.1, 6.2, 0.02)
	addCCTV(F, -2.7, 2.85, 0.14)
	addVentCap(F, -1.6, 4.1, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = -3.8, tankU = 2.6 })
	Dress.plate(F, -2.72, "13")
end

-- 20) 강남8길 47-13: 밝은 회색 2층 상가창고 + 파란 대형 철제 트러스 차양 + 빨간 자판기 2대 + 좌측 담장 화단
Gangnam8North["강남8길 47-13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local concrete: Dress.Look = { color = rgb(186, 186, 182), family = "painted_concrete" }
	local blueSteel: Dress.Look = { color = rgb(36, 108, 174), material = METAL }
	local steelGray: Dress.Look = { color = rgb(124, 128, 134), material = METAL }
	local tileEave: Dress.Look = { color = rgb(104, 48, 44), material = Enum.Material.Slate }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, concrete)
	panelJoints(F, 0.8, TOP - 0.4, 1.5, 2.2, rgb(152, 152, 148), 0.008)
	-- 1층 중앙 유리 출입구 + 좌측 갈색 보조문 + 우측 창고 양개문 + 빨간 음료 자판기 2대(상표 로고 제외)
	doorTrim(F, -0.6, { w = 2.25, vTop = 2.42, frame = INK, solidDoor = true })
	Dress.box(F, "ServiceDoor", -3.95, 1.15, 0.08, 0.96, 2.25, 0.06, {
		color = rgb(104, 48, 44),
		material = METAL,
	})
	Dress.box(F, "CargoDoor", 2.95, 1.25, 0.08, 2.45, 2.38, 0.06, {
		color = rgb(212, 208, 198),
		material = METAL,
	})
	Dress.box(F, "CargoSeam", 2.95, 1.25, 0.12, 0.04, 2.36, 0.02, { color = INK })
	-- 무상표 빨간 음료 자판기 2대(우측 처마 아래 실측)
	for vi = 0, 1 do
		local vu = 4.95 + vi * 0.96
		Dress.box(F, "VendingBody", vu, 0.94, 0.42, 0.86, 1.84, 0.68, {
			color = rgb(174, 34, 38),
			material = METAL,
		}, true)
		Dress.box(
			F,
			"VendingDisplay",
			vu,
			1.32,
			0.77,
			0.68,
			0.72,
			0.02,
			{ color = rgb(236, 238, 242) }
		)
		Dress.box(F, "VendingSlot", vu, 0.42, 0.77, 0.64, 0.24, 0.02, { color = INK })
	end
	-- 파란 테두리 대형 트러스 차양(PAIRS/47-13 실측: 2.2m 깊은 돌출 + 하부 트러스 보·사재 + 기둥 2개)
	Dress.box(F, "BlueCanopy", 0.8, 3.62, 1.15, b.W - 1.6, 0.28, 2.3, blueSteel)
	Dress.box(F, "TrussBeam", 0.8, 3.24, 2.15, b.W - 1.8, 0.1, 0.1, steelGray)
	for i = -2, 2 do
		Dress.box(F, "CanopyRib", 0.8 + i * 2.2, 3.42, 1.12, 0.08, 0.14, 2.2, steelGray)
	end
	for _, pu in { -4.6, 5.8 } do
		Dress.box(F, "CanopyPost", pu, 1.8, 2.18, 0.12, 3.6, 0.12, steelGray, true)
	end
	-- 1층 환기 루버 2개 + 2층 좌측 발코니 은색 난간 + 좌측 낮은 콘크리트 마당 담장(전면 47-13 번호판)
	for _, vu in { 0.85, 2.05 } do
		Dress.box(
			F,
			"WallLouver",
			vu,
			2.75,
			0.06,
			0.42,
			0.42,
			0.06,
			{ color = rgb(52, 54, 58), material = METAL }
		)
	end
	weldedRail(F, "BalconyRail2FL", -5.8, 3.72, 0.14, 2.2, 0.95, 8, {
		color = rgb(196, 200, 204),
		material = METAL,
	}, false)
	Dress.box(F, "LowYardWall", -5.85, 0.62, 2.15, 2.6, 1.22, 0.22, {
		color = rgb(146, 146, 142),
		material = CONCRETE,
	}, true)
	Dress.box(F, "LowYardCap", -5.85, 1.26, 2.15, 2.68, 0.08, 0.28, {
		color = rgb(172, 172, 168),
		material = CONCRETE,
	})
	addPotPlant(F, -6.1, 0.02, 1.35, rgb(124, 118, 112), 0.24, 0.82, "azalea")
	-- 중앙 유리문 실측 원형 노란 스티커 2개(문구 미판독 → 그래픽 원판)
	for _, su in { -0.98, -0.22 } do
		local st =
			Dress.box(F, "DoorSticker", su, 1.38, 0.12, 0.015, 0.32, 0.32, { color = GAS_YELLOW })
		st.Shape = Enum.PartType.Cylinder
		st.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	-- 2층 전폭 흰 띠창 + 상단 붉은 기와 처마띠 + 설비
	win(F, 0, 5.15, b.W - 1.2, 1.65, { frame = WHITE, glass = GLASS_BLUE, cols = 6 })
	Dress.box(F, "TopTileStrip", 0, TOP - 0.12, 0.18, b.W + 0.18, 0.34, 0.32, tileEave)
	addACUnit(L, 1.8, 2.1, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addGasUtility(R, -1.8, 0.1, 4.8, 0.02)
	addCCTV(F, -2.4, 3.25, 0.14)
	addVentCap(F, -2.5, 2.6, 0.02)
	sideDetail({ L, R, B }, { 5.15 }, WHITE, GLASS_BLUE, rgb(152, 152, 148), TOP)
	addRoofGear(b, TOP, concrete, rgb(104, 48, 44), { noStair = true, tankU = 3.2 })
	Dress.plate(F, -4.85, "47-13")
end

-- 21) 강남8길 60: 녹색 세로 골판 단층 편의점 + 3색 줄무늬 파시아 + 담배 표지·홍보 포스터·상자(상표 로고 제외, doorAt=-2.5)
Gangnam8North["강남8길 60"] = function(model: Model)
	-- 북향 룸([-5.25,+5.25])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.5 배치
	local b, hasInt = openModel(model, { doorAt = -2.5 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.2
	local door = b.doorU or -2.5
	local greenWall: Dress.Look = { color = rgb(74, 158, 92), family = "metal_panel" }

	if hasInt then
		prepareInterior(model, b, door, greenWall)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, greenWall)
	end
	Dress.mass(F, "UpperBand", -h, h, 3.4, TOP, 0, b.D, {
		color = rgb(236, 236, 234),
		family = "painted_concrete",
	})
	Dress.wall(F, "Green1F", -h, h, 0, 3.4, 0.16, greenWall, {
		{ u0 = -4.65, u1 = door - 0.95, v0 = 0.65, v1 = 2.35 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 4.55, v0 = 0.65, v1 = 2.35 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, greenWall)
	end
	-- 세로 금속 골판 이음선(녹색 벽면)
	for u = -h + 0.5, h - 0.5, 0.75 do
		Dress.box(F, "GreenRib", u, 0.34, 0.165, 0.02, 0.62, 0.015, { color = rgb(52, 124, 68) })
	end

	-- 1층 편의점 창 + 출입문 + 3색 줄무늬 파시아(상표 로고 없이 깔끔한 '24시 편의점' 표기)
	shopGlass(F, -4.65, door - 0.95, 0.65, 2.35, 1, WHITE, GLASS_BLUE, hasInt, 0.06)
	shopGlass(F, door + 0.95, 4.55, 0.65, 2.35, 2, WHITE, GLASS_BLUE, hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = WHITE, shutter = true, wOff = 0.1 })
	Dress.box(F, "FasciaWhite", 0, 3.35, 0.24, b.W + 0.2, 1.08, 0.34, { color = WHITE })
	Dress.box(
		F,
		"StripeOrange",
		0,
		3.72,
		0.42,
		b.W + 0.2,
		0.18,
		0.03,
		{ color = rgb(228, 118, 36) }
	)
	Dress.box(F, "StripeGreen", 0, 3.35, 0.42, b.W + 0.2, 0.26, 0.03, { color = rgb(24, 128, 72) })
	Dress.box(F, "StripeRed", 0, 2.98, 0.42, b.W + 0.2, 0.18, 0.03, { color = rgb(206, 36, 44) })
	-- 실측 6분할 검은 세로 어닝 분할선(PAIRS/60) + 중앙 정사각 흰 간판
	for _, du in { -4.4, -2.5, -0.6, 1.2, 3.1, 4.9 } do
		Dress.box(F, "CanopyRibV", du, 3.35, 0.44, 0.045, 1.1, 0.03, { color = INK })
	end
	Dress.box(F, "FasciaCenterFrame", -1.55, 3.35, 0.43, 1.72, 1.16, 0.05, { color = INK })
	Dress.sign(F, -1.55, 3.35, 0.47, 1.6, 1.06, WHITE, {
		{ text = "24시\n편의점", color = rgb(24, 112, 66), sy = 0.72, thick = 0.025 },
	})
	-- 창문·벽면 실측 표지(담배 표지 + 파란 홍보 포스터 그래픽 패널, 상표 로고·미판독 문구 생략)
	Dress.sign(F, -3.75, 1.52, 0.14, 0.44, 0.56, rgb(32, 74, 138), {
		{ text = "담배", color = WHITE, sy = 0.66, thick = 0.02 },
	}, { lit = false })
	for _, pu in { 0.45, 2.85 } do
		Dress.box(
			F,
			"PromoPoster",
			pu,
			1.55,
			0.11,
			1.18,
			0.96,
			0.015,
			{ color = rgb(184, 218, 242) }
		)
		Dress.box(
			F,
			"PromoHeader",
			pu,
			1.88,
			0.125,
			1.1,
			0.22,
			0.012,
			{ color = rgb(34, 108, 174) }
		)
	end
	-- 우측 납품 플라스틱 상자(h=5.25 안쪽) + 측면 실외기 + CCTV + 우수관 + 가스관
	Dress.box(F, "DeliveryCrate1", 4.75, 0.2, 0.48, 0.54, 0.36, 0.4, { color = rgb(44, 108, 186) })
	Dress.box(F, "DeliveryCrate2", 4.75, 0.56, 0.48, 0.54, 0.36, 0.4, { color = rgb(42, 132, 74) })
	addACUnit(L, 1.8, 1.15, 0.14)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.1, WHITE, 0.16)
	addGasUtility(R, -1.8, 0.1, 3.2, 0.02)
	addCCTV(F, -4.75, 2.7, 0.18)
	addVentCap(F, 4.65, 2.5, 0.16)
	sideDetail({ L, R, B }, { 1.85 }, WHITE, GLASS_BLUE, rgb(52, 124, 68), TOP)
	addRoofGear(b, TOP, { color = WHITE }, rgb(44, 48, 52), { noStair = true, tankU = 2.4 })
	Dress.plate(F, -4.95, "60")
end

return Gangnam8North
