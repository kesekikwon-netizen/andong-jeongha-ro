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
	return mesh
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

-- 주황 라바콘(현장 실사 사진에 보이는 위치만 배치, 원기둥 Size.X=높이 & y=-0.02 접지)
local function addCone(f: Dress.Face, u: number, w: number)
	Dress.box(f, "ConeBase", u, 0.015, w, 0.34, 0.07, 0.34, { color = CONE_ORANGE })
	local body = Dress.box(f, "ConeBody", u, 0.34, w, 0.58, 0.16, 0.16, { color = CONE_ORANGE })
	body.Shape = Enum.PartType.Cylinder
	body.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local stripe = Dress.box(f, "ConeStripe", u, 0.42, w, 0.14, 0.172, 0.172, { color = WHITE })
	stripe.Shape = Enum.PartType.Cylinder
	stripe.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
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

-- 1) 강남8길 69: 짙은 갈색 적벽돌 2층 단독주택 + 코너를 감싸는 곡면 흰 발코니 띠 + 연속 경사 외부 계단벽(느슨한 조각 제거!)
Gangnam8North["강남8길 69"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.8
	local darkBrick: Dress.Look = { color = rgb(88, 52, 44), family = "brick_red" }
	local trimW: Dress.Look = { color = rgb(232, 232, 228), family = "painted_concrete" }
	local creamWall: Dress.Look = { color = rgb(216, 210, 192), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(54, 42, 38), material = METAL }
	local blueTrim: Dress.Look = { color = rgb(44, 114, 166), material = METAL }
	local coping: Dress.Look = { color = rgb(168, 164, 160), family = "granite_panel" }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, darkBrick)
	-- 2층 좌측 코너(-h)를 감싸는 3단 곡면 흰 발코니 띠 + 벽돌 발코니 난간벽(PAIRS2/69 실측, F -> 45° 코너 -> L 연속 랩!)
	local bandFMid, bandFLen = (-h + 1.65) * 0.5, 1.65 + h
	Dress.box(F, "WhiteBandF", bandFMid, 3.86, 0.24, bandFLen, 0.42, 0.48, trimW)
	Dress.box(F, "WhiteBandMoldF", bandFMid, 3.60, 0.28, bandFLen + 0.04, 0.12, 0.54, trimW)
	Dress.box(F, "BalconyWallF", bandFMid, 4.54, 0.22, bandFLen, 0.96, 0.42, darkBrick)
	Dress.box(F, "BalconyCopingF", bandFMid, 5.05, 0.22, bandFLen + 0.04, 0.08, 0.48, coping)
	-- 좌측(L) 코너 -45° 곡면 연결부(외향 법선 (-0.707, 0, +0.707), F와 L 띠를 틈 없이 연결!)
	local cBand = Dress.box(F, "WhiteBandCorner", -h - 0.07, 3.86, 0.07, 0.72, 0.42, 0.48, trimW)
	cBand.CFrame = F.cf
		* CFrame.new(V(-h - 0.07, 3.86, 0.07) * SPM)
		* CFrame.Angles(0, math.rad(-45), 0)
	local cWall = Dress.box(F, "BalconyCorner", -h - 0.06, 4.54, 0.06, 0.66, 0.96, 0.42, darkBrick)
	cWall.CFrame = F.cf
		* CFrame.new(V(-h - 0.06, 4.54, 0.06) * SPM)
		* CFrame.Angles(0, math.rad(-45), 0)
	local bandLMid = L.width * 0.5 - 2.7
	Dress.box(L, "WhiteBandL", bandLMid, 3.86, 0.24, 5.4, 0.42, 0.48, trimW)
	Dress.box(L, "BalconyWallL", bandLMid, 4.54, 0.22, 5.4, 0.96, 0.42, darkBrick)
	Dress.box(F, "RoofEave", 0, TOP + 0.16, 0.24, b.W + 0.65, 0.24, 0.92, roofDark)
	Dress.box(L, "RoofEaveL", 0, TOP + 0.16, 0.22, b.D + 0.5, 0.22, 0.72, roofDark)
	-- 우측 연속 외부 경사 계단벽(PAIRS2/69 실측: u=-0.20, v=1.48 -> u=2.35, v=3.20 매끄러운 경사 벽 + 상부 콘크리트 두겁 + 평탄 참벽)
	Dress.box(F, "StairLandingWall", 3.82, 1.60, 0.36, 2.95, 3.24, 0.24, darkBrick, true)
	Dress.box(F, "StairLandingCoping", 3.82, 3.25, 0.36, 3.02, 0.09, 0.30, coping)
	Dress.box(F, "StairRampLow", 1.08, 0.72, 0.36, 2.55, 1.48, 0.24, darkBrick, true)
	local rampWedge = Instance.new("WedgePart")
	rampWedge.Name = "StairSlopeWall"
	rampWedge.Anchored = true
	rampWedge.CanCollide = true
	rampWedge.CanTouch = false
	rampWedge.Size = V(0.24, 1.76, 2.55) * SPM
	-- +Z가 높은 쪽(u=+2.35), -Z가 낮은 쪽(u=-0.20) → CFrame.Angles(0, +math.pi/2, 0) 로 +Z -> +X(+u) 매핑!
	rampWedge.CFrame = F.cf
		* CFrame.new(V(1.08, 2.34, 0.36) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	rampWedge.Color = darkBrick.color
	rampWedge.Material = Enum.Material.Brick
	rampWedge.Parent = F.parent
	local rampLen = math.sqrt(2.55 * 2.55 + 1.76 * 1.76)
	local rampAng = math.atan2(1.76, 2.55)
	local rampCap =
		Dress.box(F, "StairSlopeCoping", 1.08, 2.39, 0.36, rampLen + 0.12, 0.1, 0.3, coping)
	rampCap.CFrame = F.cf * CFrame.new(V(1.08, 2.39, 0.36) * SPM) * CFrame.Angles(0, 0, rampAng)
	win(
		F,
		3.85,
		2.02,
		0.62,
		0.52,
		{ frame = rgb(104, 88, 74), glass = GLASS_DARK, cols = 2, w = 0.48, stain = false }
	)
	-- 좌측 전면 벽돌 담장(y=-0.04 접지 콘크리트 기단 + 두겁, 계단벽 u=-0.20 에 0mm 밀착)
	Dress.box(F, "YardWallBase", -2.75, 0.15, 0.36, 5.1, 0.38, 0.24, coping, true)
	Dress.box(F, "YardWall", -2.75, 0.89, 0.36, 5.1, 1.12, 0.22, darkBrick, true)
	Dress.box(F, "YardCoping", -2.75, 1.48, 0.36, 5.18, 0.08, 0.28, coping)
	-- 남측(L) 1층 크림색 패널 별채 + 파란 지붕 테두리 + 벽돌 담장(두겁 포함) + 아치형 양개 철제 대문 포털(_NJ5ZS:322 실측!)
	Dress.box(L, "SouthAnnex", -1.6, 1.35, 0.22, 5.0, 2.65, 0.42, creamWall, true)
	Dress.box(L, "AnnexRoofTrim", -1.6, 2.74, 0.26, 5.2, 0.16, 0.54, blueTrim)
	Dress.box(L, "AnnexYardWall", -1.6, 0.65, 0.54, 5.1, 1.25, 0.18, darkBrick, true)
	Dress.box(L, "AnnexYardCap", -1.6, 1.31, 0.54, 5.18, 0.08, 0.24, coping)
	win(L, -3.1, 1.55, 1.15, 0.85, { frame = INK, glass = GLASS_DARK, cols = 1, w = 0.4 })
	-- 남측(L) 아치형 벽돌 대문 포털 + 짙은 철제 양개 대문 + 우측 기둥 69 번호판 + 코너 흰 화분 4단 용접
	Dress.box(L, "GateArchTopL", 2.55, 2.48, 0.52, 3.25, 0.48, 0.34, darkBrick, true)
	Dress.box(L, "GateArchCapL", 2.55, 2.76, 0.52, 3.36, 0.09, 0.4, coping)
	for _, pu in { 1.12, 3.98 } do
		Dress.box(L, "GatePierL", pu, 1.24, 0.52, 0.42, 2.48, 0.34, darkBrick, true)
	end
	Dress.box(
		L,
		"GateDoorL",
		2.55,
		1.12,
		0.54,
		2.42,
		2.16,
		0.07,
		{ color = rgb(44, 42, 44), material = METAL },
		true
	)
	Dress.box(
		L,
		"GateSeamL",
		2.55,
		1.12,
		0.585,
		0.04,
		2.14,
		0.02,
		{ color = rgb(146, 148, 152), material = METAL }
	)
	win(L, 2.35, 5.3, 3.1, 1.32, { frame = INK, glass = GLASS_DARK, cols = 3 })
	do
		local pPieces: { BasePart } = {}
		for i = 0, 3 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.56, 0.32, 0.34) * SPM
			p.Position = V(-3.6 + i * 0.62, 0.14, 0) * SPM
			p.Parent = L.parent
			table.insert(pPieces, p)
		end
		local pMesh, pCenter = Dress.weld(
			pPieces,
			"CornerWhitePlanters",
			{ color = rgb(232, 232, 226), material = Enum.Material.SmoothPlastic }
		)
		pMesh.CanCollide = false
		pMesh.CFrame = L.cf * CFrame.new(V(0, 0, 0.88) * SPM) * pCenter
		pMesh.Parent = L.parent
	end
	Dress.sign(L, 3.98, 1.9, 0.72, 0.3, 0.3, rgb(28, 58, 104), {
		{ text = "69", color = WHITE, sy = 0.72 },
	}, { lit = false })
	-- 흰 창틀 창(PAIRS2/69 실측: 1층 좁은 세로창 + 2연창, 2층 창)·설비·번호판
	win(F, -0.35, 2.22, 1.55, 1.25, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	win(F, -2.05, 2.28, 0.58, 1.12, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	win(F, 2.8, 5.3, 2.05, 1.36, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	win(F, -1.8, 5.3, 1.85, 1.32, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	addACUnit(L, 0.55, 2.3, 0.04)
	addDownpipe(F, -h + 0.28, 0.1, TOP - 0.1, rgb(64, 60, 58), 0.02)
	addGasUtility(R, -1.8, 0.1, 4.8, 0.02)
	addVentCap(F, 1.4, 4.2, 0.02)
	addMailboxBank(F, 4.55, 1.35, 2, 0.46)
	addCone(F, -4.4, 0.72)
	sideDetail({ L, R, B }, { 1.75, 5.25 }, WHITE, GLASS_BLUE, rgb(76, 44, 38), TOP)
	addRoofGear(b, TOP, darkBrick, rgb(54, 42, 38), { stairU = 1.6, tankU = -2.2 })
	Dress.plate(F, 4.6, "69")
end

-- 2) 강남8길 7-15 모네뜨B: 분홍크림 혼색 벽돌 3층 + 진회색 기단·빨간 처마띠('모네뜨B') + 에어컨 4대 + 적흑 체크 주차장·좌측 소나무 화단
Gangnam8North["강남8길 7-15"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local brick: Dress.Look = { color = rgb(158, 124, 114), family = "brick_red" }
	local baseStone: Dress.Look = { color = rgb(84, 78, 78), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(176, 56, 48), material = METAL }
	local silver: Dress.Look = { color = rgb(188, 192, 198), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.2, 0, b.D, baseStone)
	Dress.mass(F, "UpperBody", -h, h, 3.2, TOP, 0, b.D, brick)
	panelJoints(F, 4.0, TOP - 0.4, 1.5, 0, rgb(128, 96, 86), 0.008)
	Dress.box(F, "RedCornice", 0, 3.26, 0.18, b.W + 0.18, 0.28, 0.36, redBand)
	-- 실측 건물명 '모네뜨B'(빨간 처마 위 입체 글자, Part 3 78%)
	Dress.sign(F, -4.2, 3.28, 0.38, 1.9, 0.34, nil, {
		{ text = "모네뜨B", color = rgb(44, 34, 32), sy = 0.78, stroke = WHITE, thick = 0.015 },
	}, { lit = false })
	-- 좌측 유리 현관 + 손잡이·매트·우편함·안내 스티커
	doorTrim(F, -4.45, { w = 1.65, vTop = 2.45, frame = INK, solidDoor = true })
	addMailboxBank(F, -3.15, 1.55, 4, 0.04)
	Dress.sign(F, -4.8, 1.42, 0.14, 0.44, 0.32, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.74 },
	}, { lit = false })
	Dress.sign(F, -4.1, 1.42, 0.14, 0.46, 0.32, rgb(246, 232, 118), {
		{ text = "분리수거\n안내", color = INK, sy = 0.74 },
	}, { lit = false })
	-- 1층 흰 방범창 달린 창 + 2~3층 창 + 에어컨 4대(배관 포함, PAIRS2/7-15 실측!) + 은색 난간
	for _, wu in { -1.5, 1.5, 4.35 } do
		win(F, wu, 1.72, 1.5, 0.96, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
		weldedGrille(F, "Grille1F", wu, 1.72, 0.13, 1.52, 0.96, 6, WHITE, false)
	end
	for _, lv in { 5.2, 8.3 } do
		for _, wu in { -3.85, -0.2, 3.65 } do
			win(F, wu, lv, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "Rail3FL", -2.8, 7.55, 0.16, 3.6, 0.82, 12, silver, false)
	weldedRail(F, "Rail3FR", 2.4, 7.55, 0.16, 3.6, 0.82, 12, silver, false)
	addACUnit(F, 2.85, 2.15, 0.02)
	addACUnit(F, 1.45, 5.25, 0.02)
	addACUnit(F, 4.95, 5.25, 0.02)
	addACUnit(F, 4.95, 7.65, 0.02)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addCableBox(F, -2.55, 2.2, 0.02)
	addCCTV(F, -3.5, 2.95, 0.04)
	addCone(F, 2.2, 0.55)
	-- 전면 적·흑 교대 체크 주차장(PAIRS2/7-15 실측, y=-0.04 접지) + 좌측 보행로 연석 + 소나무 화단
	local bayRed: Dress.Look = { color = rgb(162, 96, 78), family = "paving_block" }
	local bayDark: Dress.Look = { color = rgb(88, 70, 66), family = "paving_block" }
	Dress.box(F, "WalkBayL", -4.2, 0.005, 1.35, 1.5, 0.09, 2.6, bayRed)
	Dress.box(F, "CheqBay1", -1.9, 0.005, 1.35, 2.8, 0.09, 2.6, bayDark)
	Dress.box(F, "CheqBay2", 0.9, 0.005, 1.35, 2.8, 0.09, 2.6, bayRed)
	Dress.box(F, "CheqBay3", 3.7, 0.005, 1.35, 2.8, 0.09, 2.6, bayDark)
	Dress.box(F, "WalkwayCurb", -3.4, 0.09, 1.35, 0.18, 0.18, 2.55, bayRed)
	for _, lu in { -0.5, 2.3, 5.05 } do
		Dress.box(F, "ParkingLine", lu, 0.055, 1.35, 0.09, 0.01, 2.48, { color = WHITE })
	end
	Dress.box(F, "WheelStop", 0.8, 0.09, 0.35, 6.2, 0.1, 0.14, { color = rgb(44, 46, 50) })
	Dress.box(F, "PlanterBedCurb", -5.65, 0.12, 1.25, 1.35, 0.32, 2.35, {
		color = rgb(138, 84, 70),
		family = "brick_red",
	})
	Dress.box(F, "PlanterSoil", -5.65, 0.25, 1.25, 1.15, 0.08, 2.15, {
		color = rgb(82, 68, 54),
		material = Enum.Material.Ground,
	})
	local pineCf = F.cf * CFrame.new(V(-5.65, 0.27, 1.05) * SPM)
	MeshTemplates.placeShrub(F.parent, {
		positionM = pineCf.Position / SPM,
		sizeM = V(1.55, 0.96, 1.45),
		yawRad = math.atan2(-pineCf.LookVector.X, -pineCf.LookVector.Z),
		kind = "pine_dwarf",
		color = rgb(54, 92, 46),
		role = "LandmarkPotPlant",
		name = "PlanterPine",
		canCollide = false,
		castShadow = true,
	})
	addPotPlant(F, -5.65, 0.26, 2.05, rgb(124, 118, 112), 0.12, 0.56, "boxwood")
	sideDetail({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, rgb(128, 96, 86), TOP)
	addRoofGear(b, TOP, brick, rgb(126, 68, 54), { stairU = -3.8, tankU = 2.6 })
	Dress.plate(F, -3.45, "7-15")
end

-- 3) 강남8길 7-13: 갈회색 줄무늬 석재 3층 + 브론즈 창틀 + 난간 달린 3단 계단 + 우측 블록 포장 통로
Gangnam8North["강남8길 7-13"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local slate: Dress.Look = { color = rgb(114, 108, 102), family = "granite_panel" }
	local slateWarm: Dress.Look = { color = rgb(128, 120, 112), family = "granite_panel" }
	local darkMetal: Dress.Look = { color = rgb(44, 42, 42), material = METAL }
	local bronzeFrame = rgb(88, 74, 62)

	Dress.mass(F, "GroundCore", -h, h, 0, 3.5, 0, b.D, slate)
	Dress.mass(F, "UpperBody", -h, h, 3.5, TOP, 0, b.D, slate)
	-- 갈회색 자연 석재 톤 변화 띠(수동 줄눈 0건!)
	Dress.box(F, "StoneAccentBay", 1.2, 1.75, 0.02, 5.6, 3.4, 0.04, slateWarm)
	Dress.box(F, "BeltCornice", 0, 3.48, 0.1, b.W + 0.22, 0.18, 0.24, darkMetal)
	-- 좌측 현관 + 3단 화강석 계단·경사 핸드레일·캐노피·우편함 + 우측 블록 포장 통로(PAIRS2/7-13 실측!)
	Dress.box(F, "TileApron", 0, 0.005, 0.95, b.W - 0.2, 0.09, 1.8, {
		color = rgb(146, 144, 140),
		family = "paving_block",
	})
	Dress.box(R, "BlockPassage", 0.5, 0.005, 0.68, b.D - 1.2, 0.09, 1.32, {
		color = rgb(142, 140, 136),
		family = "paving_block",
	})
	doorTrim(F, -4.1, { w = 2.0, vTop = 2.48, frame = bronzeFrame, solidDoor = true })
	Dress.box(F, "EntryCanopy", -4.1, 2.74, 0.36, 2.55, 0.14, 0.72, darkMetal)
	for si = 1, 3 do
		Dress.box(
			F,
			"EntryStep" .. tostring(si),
			-4.1,
			0.07 * si - 0.02,
			1.15 - si * 0.28,
			2.2,
			0.14 * si + 0.04,
			0.3,
			{
				color = rgb(148, 146, 142),
				family = "granite_panel",
			}
		)
	end
	local stepRail = weldedRail(F, "StepHandrail", -3.02, 0.04, 0.68, 0.92, 0.92, 3, {
		color = rgb(164, 168, 174),
		material = METAL,
	}, false)
	stepRail.CFrame = F.cf
		* CFrame.new(V(-3.02, 0.50, 0.68) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	addMailboxBank(F, -5.45, 1.48, 4, 0.04)
	-- 1~3층 브론즈 창틀 청색 창 + 2층 검은 가로 난간(BalconyRail 이름 회피!)
	win(F, 1.2, 1.78, 4.2, 1.9, { frame = bronzeFrame, glass = GLASS_DARK, cols = 3, w = 0.04 })
	win(F, -4.1, 5.4, 2.2, 2.1, { frame = bronzeFrame, glass = rgb(54, 122, 186), cols = 2 })
	win(F, 1.2, 5.4, 4.2, 1.9, { frame = bronzeFrame, glass = rgb(54, 122, 186), cols = 3 })
	weldedRail(F, "GuardRail2F", 1.2, 4.42, 0.24, 4.4, 0.92, 4, darkMetal, true)
	win(F, -1.5, 8.6, 3.0, 1.6, { frame = bronzeFrame, glass = rgb(54, 122, 186), cols = 2 })
	win(F, 3.4, 8.6, 2.2, 1.6, { frame = bronzeFrame, glass = rgb(54, 122, 186), cols = 2 })
	addGasUtility(F, -5.85, 0.1, 5.8, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, INK, 0.02)
	addACUnit(F, 4.5, 5.1, 0.02)
	addCCTV(F, -2.7, 2.95, 0.04)
	addVentCap(F, 4.2, 3.1, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, bronzeFrame, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, slate, INK, { stairU = -3.6, tankU = 2.4 })
	Dress.plate(F, -5.45, "7-13")
end

-- 4) 강남8길 7-9 강남빌: 분홍크림 혼색 벽돌 3층 + 진회색 석재·빨간 처마띠('강남빌') + 에어컨 4대 + 적흑 체크 주차장
Gangnam8North["강남8길 7-9"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local brick: Dress.Look = { color = rgb(160, 126, 114), family = "brick_red" }
	local baseStone: Dress.Look = { color = rgb(86, 78, 76), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(176, 56, 48), material = METAL }
	local silver: Dress.Look = { color = rgb(188, 192, 198), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.2, 0, b.D, baseStone)
	Dress.mass(F, "UpperBody", -h, h, 3.2, TOP, 0, b.D, brick)
	panelJoints(F, 4.0, TOP - 0.4, 1.5, 0, rgb(130, 96, 86), 0.008)
	Dress.box(F, "RedCornice", 0, 3.26, 0.18, b.W + 0.18, 0.28, 0.36, redBand)
	-- 실측 건물명 '강남빌'(Part 3 78%) + 경고판 '외부차량 주차금지'
	Dress.sign(F, -4.3, 3.28, 0.38, 1.7, 0.32, nil, {
		{
			text = "강 남 빌",
			color = rgb(238, 236, 232),
			sy = 0.78,
			stroke = INK,
			thick = 0.015,
		},
	}, { lit = false })
	Dress.sign(F, -0.45, 2.08, 0.12, 0.92, 0.56, WHITE, {
		{ text = "외부차량\n주차금지", color = rgb(186, 36, 40), sy = 0.76, thick = 0.02 },
	}, { lit = false })
	-- 좌측 현관 + 우편함 4단 + 흰 방범창 1F 창 + 2~3층 창 + 에어컨 4대(배관 포함, PAIRS2/7-9 실측!)
	doorTrim(F, -4.5, { w = 1.65, vTop = 2.45, frame = INK, solidDoor = true })
	addMailboxBank(F, -3.25, 1.55, 4, 0.04)
	Dress.sign(F, -4.5, 1.42, 0.14, 0.48, 0.28, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.74 },
	}, { lit = false })
	for _, wu in { -1.9, 1.45, 4.35 } do
		win(F, wu, 1.68, 1.65, 1.0, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
		weldedGrille(F, "Grille1F", wu, 1.68, 0.13, 1.68, 1.0, 7, WHITE, false)
	end
	for _, lv in { 5.2, 8.3 } do
		for _, wu in { -3.55, 0.0, 3.55 } do
			win(F, wu, lv, 2.1, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "Rail3FL", -2.5, 7.55, 0.16, 3.4, 0.82, 11, silver, false)
	weldedRail(F, "Rail3FR", 2.5, 7.55, 0.16, 3.4, 0.82, 11, silver, false)
	addACUnit(F, 2.75, 2.15, 0.02)
	addACUnit(F, -1.65, 4.75, 0.02)
	addACUnit(F, 1.85, 5.25, 0.02)
	addACUnit(F, 0.1, 6.75, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addCCTV(F, -3.6, 2.95, 0.04)
	addCableBox(F, -2.9, 2.25, 0.02)
	-- 적·흑 교대 체크 주차장(PAIRS2/7-9 실측, y=-0.04 접지) + 흰 주차선 + 연속 카스토퍼
	local bayRed: Dress.Look = { color = rgb(166, 102, 82), family = "paving_block" }
	local bayDark: Dress.Look = { color = rgb(92, 74, 68), family = "paving_block" }
	Dress.box(F, "CheqBayL", -3.4, 0.005, 1.35, 2.8, 0.09, 2.6, bayDark)
	Dress.box(F, "CheqBayM1", -0.6, 0.005, 1.35, 2.8, 0.09, 2.6, bayRed)
	Dress.box(F, "CheqBayM2", 2.2, 0.005, 1.35, 2.8, 0.09, 2.6, bayDark)
	Dress.box(F, "CheqBayR", 4.6, 0.005, 1.35, 2.0, 0.09, 2.6, bayRed)
	for _, lu in { -2.0, 0.8, 3.6 } do
		Dress.box(F, "ParkingLine", lu, 0.055, 1.35, 0.09, 0.01, 2.48, { color = WHITE })
	end
	Dress.box(F, "WheelStop", 0.5, 0.09, 0.35, 6.4, 0.1, 0.14, { color = rgb(44, 46, 50) })
	sideDetail({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, rgb(130, 96, 86), TOP)
	addRoofGear(b, TOP, brick, rgb(128, 72, 56), { stairU = -3.8, tankU = 2.6 })
	Dress.plate(F, -3.45, "7-9")
end

-- 5) 강남8길 70 모네트A: 1층 진회색 화강석 + 혼색 벽돌 + 바랜 적갈색 파시아('모네트A' 잔상 글자, 밝은 주황판 제거!) + 체크 바닥·식육 포스터(doorAt=-2.8)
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
	local brick: Dress.Look = { color = rgb(146, 102, 86), family = "brick_red" }
	local darkBase: Dress.Look = { color = rgb(68, 54, 52), family = "granite_panel" }
	local fadedRed: Dress.Look = { color = rgb(142, 64, 54), family = "metal_panel" }
	local split = -0.6

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	end
	Dress.mass(F, "BodyLeft", -h, split, 3.4, TOP, 0, b.D, stone)
	Dress.mass(F, "BodyRight", split, h, 3.4, TOP, 0, b.D, brick)
	-- 우측 벽돌면 2층 창 높이 짙은 차콜 수평 띠(_NJ5ZS:79 실측)
	Dress.box(
		F,
		"Band2FR",
		(split + h) / 2,
		5.45,
		0.03,
		h - split + 0.04,
		0.56,
		0.06,
		{ color = rgb(54, 52, 54), family = "granite_panel" }
	)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, darkBase, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = -0.35, u1 = 4.55, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, darkBase)
	end
	-- 우측 1층 돌출 갈회색 화강석 상인방 띠(실측 PAIRS2/70 & _NJ5ZS:79)
	Dress.box(F, "RightFrieze", (split + h) / 2, 3.05, 0.22, h - split + 0.06, 0.68, 0.24, darkBase)

	-- 좌측 바랜 적갈색 파시아 + '모네트A' 잔상 글자(밝은 주황 무문구판 제거, PAIRS2/70 실측!) + 우편함 6단
	Dress.box(
		F,
		"FadedRedFascia",
		(-h + split) / 2,
		2.92,
		0.22,
		split + h + 0.06,
		0.46,
		0.32,
		fadedRed
	)
	Dress.sign(F, (-h + split) / 2, 2.92, 0.39, 2.35, 0.38, nil, {
		{ text = "모 네 트 A", color = rgb(58, 42, 38), sy = 0.72, thick = 0.018 },
	}, { lit = false })
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	addMailboxBank(F, -0.78, 1.85, 6, 0.16)
	-- 우측 정육/식육 쇼윈도 + 3장 어두운 바탕 위 자주 한우 포스터(_NJ5ZS:79 실측)
	shopGlass(F, -0.35, 4.55, 0.08, 2.48, 4, INK, rgb(42, 32, 36), hasInt, 0.06)
	for _, pspec in
		{
			{ 0.45, "한우\n생갈비" },
			{ 2.1, "한우\n특등심" },
			{ 3.75, "한우\n특수부위" },
		}
	do
		local pu = pspec[1] :: number
		local ptxt = pspec[2] :: string
		Dress.box(F, "PosterBack", pu, 1.48, 0.11, 1.06, 1.08, 0.02, { color = rgb(34, 28, 32) })
		Dress.sign(F, pu, 1.48, 0.13, 0.92, 0.66, rgb(148, 48, 86), {
			{ text = ptxt, color = WHITE, sy = 0.68, thick = 0.02 },
		}, { lit = false })
	end
	-- 2톤 바둑판 체크 전면 포장(12조각 → 2색 Dress.weld 용접으로 -10파트 절감!)
	do
		local darkP: { BasePart } = {}
		local lightP: { BasePart } = {}
		for ci = 0, 5 do
			local cx = -4.3 + ci * 0.78
			local isDark = ci % 2 == 0
			local pf = Instance.new("Part")
			pf.Anchored = true
			pf.Size = V(0.76, 0.09, 0.76) * SPM
			pf.Position = V(cx, 0.005, 0.55) * SPM
			pf.Parent = F.parent
			table.insert(if isDark then darkP else lightP, pf)
			local pb = Instance.new("Part")
			pb.Anchored = true
			pb.Size = V(0.76, 0.09, 0.76) * SPM
			pb.Position = V(cx, 0.005, 1.32) * SPM
			pb.Parent = F.parent
			table.insert(if isDark then lightP else darkP, pb)
		end
		local dm, dc = Dress.weld(darkP, "CheckTileDark", {
			color = rgb(98, 72, 62),
			material = CONCRETE,
		})
		dm.CanCollide = false
		dm.CFrame = F.cf * dc
		dm.Parent = F.parent
		local lm, lc = Dress.weld(lightP, "CheckTileLight", {
			color = rgb(172, 114, 92),
			material = CONCRETE,
		})
		lm.CanCollide = false
		lm.CFrame = F.cf * lc
		lm.Parent = F.parent
	end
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

-- 6) 강남8길 7-7 하늘닮은아이 어린이집: 1층 혼색 벽돌 + 2~4층 진회색 + 놀이집·적백 계단 + 검은 철제 캐노피 + 대형 둥근 소나무
Gangnam8North["강남8길 7-7"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 13.2
	local brick: Dress.Look = { color = rgb(142, 100, 80), family = "brick_red" }
	local darkStucco: Dress.Look = { color = rgb(82, 86, 92), family = "painted_concrete" }
	local teal: Dress.Look = { color = rgb(28, 146, 168), family = "painted_concrete" }
	local darkMetal: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local playRed: Dress.Look = { color = rgb(188, 76, 82), material = METAL }
	local playCream: Dress.Look =
		{ color = rgb(228, 224, 218), material = Enum.Material.SmoothPlastic }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, darkStucco)
	panelJoints(F, 3.8, TOP - 0.4, 1.6, 2.6, rgb(62, 66, 72), 0.008)
	Dress.wall(L, "TealTower", -L.width / 2, 0.8, 3.4, TOP, 0.08, teal)
	-- 1층 검은 철제 캐노피 + 기둥·갈빗대 + '하늘닮은아이 어린이집' 간판·배너 + '좋은아이 어린이집' 돌출간판
	Dress.box(F, "EntryCanopy", -1.4, 3.18, 0.56, 8.2, 0.14, 1.12, darkMetal)
	for _, ru in { -5.1, -3.2, -1.4, 0.4, 2.3 } do
		Dress.box(F, "CanopyRafter", ru, 3.10, 0.56, 0.06, 0.1, 1.08, darkMetal)
	end
	for _, pu in { -5.1, -1.4, 2.3 } do
		Dress.box(F, "CanopyPost", pu, 1.6, 1.06, 0.09, 3.16, 0.09, darkMetal)
	end
	fasciaSign(F, -3.65, 2.74, 0.24, 2.65, 0.48, rgb(38, 36, 34), rgb(44, 40, 38), {
		{
			text = "하늘닮은아이 어린이집",
			color = rgb(246, 224, 118),
			sy = 0.72,
			thick = 0.02,
		},
	}, { lamps = 2 })
	Dress.sign(F, -2.55, 1.55, 1.02, 2.2, 0.78, WHITE, {
		{ text = "하늘닮은아이 어린이집", color = rgb(44, 64, 118), y = 0.26, sy = 0.26 },
		{ text = "원 아 모 집", color = rgb(206, 54, 72), y = 0.68, sy = 0.48, thick = 0.025 },
	}, { lit = false })
	Dress.blade(F, -h + 0.1, 4.6, 0.54, 1.75, WHITE, {
		{ text = "좋은아이\n어린이집", color = rgb(36, 76, 138), sy = 0.76, thick = 0.02 },
	})
	-- PAIRS2/7-7 실측: 출입문 + 놀이집(성곽형 상부·분홍적 기둥 4개·플랫폼) + 적백 4단 계단·은색 난간 + 우측 대형 둥근 소나무!
	doorTrim(F, 1.8, { w = 1.45, vTop = 2.38, frame = WHITE, solidDoor = true })
	for _, px in { -1.15, 0.25 } do
		for _, pz in { 0.32, 1.18 } do
			Dress.box(F, "PlayPost", px, 1.08, pz, 0.11, 2.2, 0.11, playRed, true)
		end
	end
	Dress.box(
		F,
		"PlayDeck",
		-0.45,
		1.02,
		0.75,
		1.48,
		0.12,
		0.96,
		{ color = rgb(146, 98, 66), material = Enum.Material.WoodPlanks },
		true
	)
	Dress.box(F, "PlayWallF", -0.45, 1.56, 1.18, 1.42, 0.68, 0.08, playCream)
	for _, bx in { -0.92, -0.45, 0.02 } do
		Dress.box(F, "PlayMerlon", bx, 1.98, 1.18, 0.28, 0.18, 0.09, playCream)
	end
	for si = 1, 4 do
		local stepH = 0.24 * (5 - si)
		Dress.box(
			F,
			"PlayStep" .. tostring(si),
			0.16 + si * 0.24,
			stepH * 0.5 - 0.02,
			0.85,
			0.26,
			stepH + 0.04,
			0.72,
			if si % 2 == 0 then playRed else playCream
		)
	end
	weldedRail(F, "PlayStairRail", 0.76, 0.06, 1.24, 1.12, 0.92, 5, {
		color = rgb(198, 202, 208),
		material = METAL,
	}, false)
	Dress.box(F, "PinePlanter", 4.15, 0.18, 1.15, 2.55, 0.42, 1.3, {
		color = rgb(124, 82, 58),
		material = Enum.Material.WoodPlanks,
	}, true)
	local roundPineCf = F.cf * CFrame.new(V(4.05, 0.36, 1.15) * SPM)
	MeshTemplates.placeShrub(F.parent, {
		positionM = roundPineCf.Position / SPM,
		sizeM = V(2.55, 2.05, 2.15),
		yawRad = math.atan2(-roundPineCf.LookVector.X, -roundPineCf.LookVector.Z),
		kind = "pine_dwarf",
		color = rgb(52, 92, 42),
		role = "LandmarkPotPlant",
		name = "LargeRoundPine",
		canCollide = false,
		castShadow = true,
	})
	-- 2층 하부 반투명 띠유리 + 2~4층 넓은 흰 창 + 설비(PAIRS2/7-7 실측)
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

-- 7) 강남8길 7-5: 백색 조약돌 드라이비트 2층 단독 + 우측(동측) 돌출 경사 백색 날개 + 좌측 검은 유리 선룸 + 슬레이트 옹벽 자갈 정원
Gangnam8North["강남8길 7-5"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local whiteDry: Dress.Look = { color = rgb(224, 224, 220), family = "dryvit" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local sunGlass: Dress.Look = { color = rgb(28, 36, 44), reflect = 0.34 }
	local slateWall: Dress.Look = { color = rgb(88, 90, 96), family = "slate_stone" }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, whiteDry)
	panelJoints(F, 3.2, TOP - 0.4, 1.8, 2.4, rgb(196, 196, 192), 0.008)
	-- 우측(동측 +u) 전방 돌출 백색 날개 + 경사 금속 지붕(gvZ4907:23 실측: 우측이 높고 좌측이 낮은 비대칭, 청록 옆벽 제거!)
	Dress.mass(F, "RightTower", 1.5, h, 0, TOP + 1.8, -0.58, b.D * 0.74, whiteDry)
	local towerRoof = Dress.box(
		F,
		"TowerRoof",
		(1.5 + h) / 2,
		TOP + 1.92,
		-b.D * 0.32,
		h - 1.5 + 0.45,
		0.16,
		b.D * 0.74 + 0.85,
		roofDark
	)
	towerRoof.CFrame *= CFrame.Angles(0, 0, 0.14)
	local leftRoof = Dress.box(
		F,
		"LeftShedRoof",
		(-h + 1.5) / 2,
		TOP + 0.38,
		-b.D * 0.5,
		1.5 + h + 0.55,
		0.18,
		b.D + 0.45,
		roofDark
	)
	leftRoof.CFrame *= CFrame.Angles(0, 0, 0.18)
	-- 1층 좌·중 대형 검은 유리 선룸 + 좌측 슬레이트 옹벽 자갈 정원 + 우측 전면 포장 진입로(gvZ4907:23 실측!)
	Dress.box(F, "SunroomRoof", -2.15, 2.88, 0.36, 7.1, 0.16, 0.78, roofDark)
	Dress.box(F, "SunroomGlass", -2.15, 1.45, 0.28, 6.85, 2.7, 0.45, sunGlass, true)
	for i = 0, 4 do
		Dress.box(F, "SunPost", -5.55 + i * 1.7, 1.45, 0.52, 0.08, 2.75, 0.08, roofDark)
	end
	Dress.box(F, "SunTransom", -2.15, 2.25, 0.52, 6.85, 0.06, 0.06, roofDark)
	doorTrim(F, 2.85, { w = 1.15, vTop = 2.35, frame = INK, solidDoor = true, wOff = 0.6 })
	Dress.box(F, "GardenRetainF", -2.35, 0.26, 2.02, 6.4, 0.60, 0.26, slateWall, true)
	Dress.box(F, "GardenRetainL", -5.42, 0.26, 1.235, 0.26, 0.60, 1.31, slateWall, true)
	Dress.box(F, "GardenRetainR", 0.72, 0.26, 1.235, 0.26, 0.60, 1.31, slateWall, true)
	Dress.box(
		F,
		"GardenCapF",
		-2.35,
		0.58,
		2.02,
		6.48,
		0.06,
		0.30,
		{ color = rgb(146, 146, 142), material = CONCRETE }
	)
	Dress.box(F, "GardenGravel", -2.35, 0.24, 1.28, 5.9, 0.56, 1.34, {
		color = rgb(182, 170, 148),
		material = Enum.Material.Pebble,
	}, true)
	for _, gspec in
		{
			{ -4.25, V(1.65, 1.05, 1.35), rgb(56, 98, 46), "boxwood", "GardenBoxwood" },
			{ -2.15, V(1.15, 0.85, 1.05), rgb(188, 66, 96), "azalea", "GardenAzalea" },
			{ -0.25, V(1.75, 1.35, 1.55), rgb(48, 86, 42), "pine_dwarf", "GardenClippedPine" },
		}
	do
		local gcf = F.cf * CFrame.new(V(gspec[1] :: number, 0.50, 1.28) * SPM)
		MeshTemplates.placeShrub(F.parent, {
			positionM = gcf.Position / SPM,
			sizeM = gspec[2] :: Vector3,
			yawRad = math.atan2(-gcf.LookVector.X, -gcf.LookVector.Z),
			color = gspec[3] :: Color3,
			kind = gspec[4] :: MeshTemplates.ShrubKind,
			role = "LandmarkPotPlant",
			name = gspec[5] :: string,
			canCollide = false,
			castShadow = true,
		})
	end
	-- 2층 창 + 우측 돌출 날개 정사각 2단 창(gvZ4907:23 실측) + 벽등 + 설비
	win(F, 3.65, 5.5, 1.25, 1.45, { frame = INK, glass = GLASS_DARK, cols = 1, w = 0.58 })
	win(F, 4.35, 1.85, 1.05, 1.05, { frame = INK, glass = GLASS_DARK, cols = 1, w = 0.58 })
	win(F, -2.0, 5.1, 2.2, 1.25, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.box(F, "WallLamp", 3.65, 2.1, 0.64, 0.16, 0.26, 0.14, { color = INK, material = METAL })
	addMailboxBank(F, 4.95, 1.35, 1, 0.6)
	addACUnit(R, -1.5, 1.4, 0.04)
	addDownpipe(F, -h + 0.18, 0.1, TOP - 0.1, INK, 0.02)
	addGasUtility(L, 1.8, 0.1, 4.5, 0.02)
	addVentCap(F, -4.4, 4.2, 0.02)
	sideDetail({ L, R, B }, { 5.1 }, INK, GLASS_DARK, rgb(206, 206, 202), TOP)
	Dress.sign(F, 4.95, 1.9, 0.62, 0.34, 0.3, rgb(28, 58, 104), {
		{ text = "7-5", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- 8) 강남8길 7 에버빌: 짙은 갈회색 화강석 3층 + 동측 1층 개방 필로티(gvZ4907:329) + 서측 거친돌 코너 콰인·백색 마름모 방범창(ohilaj1w:18)
Gangnam8North["강남8길 7"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(88, 84, 86), family = "granite_panel" }
	local lowerStone: Dress.Look = { color = rgb(124, 124, 128), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 40, 42), family = "tile_dark" }

	-- 1층 좌·중 코어 + 우측(동측) 개방 필로티 주차장(gvZ4907:329 실측: 흑갈 기둥·콘크리트 바닥·흰 주차선·내부 우편함)
	Dress.mass(F, "GroundCoreW", -h, 1.6, 0, 3.4, 0, b.D, darkBase)
	Dress.mass(F, "PilotiBack", 1.6, h, 0, 3.4, b.D - 3.0, b.D, darkBase)
	Dress.box(F, "PilotiPierR", h - 0.42, 1.7, -0.42, 0.72, 3.4, 0.72, darkBase, true)
	Dress.box(F, "PilotiPad", (1.6 + h) / 2, 0.02, -(b.D - 3.0) / 2, h - 1.6, 0.12, b.D - 3.0, {
		color = rgb(164, 162, 156),
		family = "painted_concrete",
	}, true)
	Dress.box(
		F,
		"PilotiLine",
		(1.6 + h) / 2,
		0.085,
		-(b.D - 3.4) / 2,
		0.09,
		0.01,
		b.D - 4.0,
		{ color = WHITE }
	)
	Dress.box(F, "LowerPlinthF", (-h + 1.6) / 2, 0.72, 0.02, 1.6 + h, 1.44, 0.04, lowerStone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 흑갈색 석재 상인방 띠 + '에버빌' 명판
	Dress.box(F, "BlackBandF", 0, 3.35, 0.12, b.W + 0.16, 0.62, 0.24, darkBase)
	Dress.box(R, "BlackBandR", 0, 3.35, 0.12, b.D + 0.16, 0.62, 0.24, darkBase)
	Dress.sign(F, -0.6, 2.52, 0.16, 1.38, 0.36, rgb(32, 34, 38), {
		{ text = "에 버 빌", color = WHITE, sy = 0.76, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -4.9, 1.48, 0.16, 0.44, 0.36, rgb(186, 42, 48), {
		{ text = "임대\n안내", color = WHITE, sy = 0.74 },
	}, { lit = false })
	-- 1층 백색 마름모 방범창 2개(ohilaj1w:18 실측) + 좌측 현관·필로티 내부 우편함
	win(F, -2.55, 2.08, 2.1, 1.24, { frame = WHITE, glass = GLASS_DARK, cols = 3 })
	weldedGrille(F, "DiamondGrilleFL", -2.55, 2.08, 0.14, 2.1, 1.24, 7, WHITE, true)
	win(F, 0.2, 2.08, 1.4, 1.24, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	weldedGrille(F, "DiamondGrilleFR", 0.2, 2.08, 0.14, 1.4, 1.24, 5, WHITE, true)
	doorTrim(F, -4.65, { w = 1.55, vTop = 2.42, frame = INK, solidDoor = true })
	addMailboxBank(F, 3.65, 1.48, 4, -(b.D - 3.04))
	Dress.sign(F, -4.65, 1.42, 0.14, 0.44, 0.28, WHITE, {
		{ text = "CCTV\n녹화중", color = rgb(28, 58, 118), sy = 0.72 },
	}, { lit = false })
	-- 2~3층 창 + 남서 코너(-h) 거친돌 교차 콰인(ohilaj1w:18 실측, 9개 → 1파트 Dress.weld 용접!)
	for _, lv in { 5.4, 8.6 } do
		win(R, -2.8, lv, 1.85, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(R, 2.4, lv, 1.85, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(F, -2.0, lv, 2.1, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		win(F, 2.2, lv, 2.1, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	do
		local qPieces: { BasePart } = {}
		for qi = 0, 8 do
			local qW = if qi % 2 == 0 then 0.56 else 0.36
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(qW, 0.62, 0.1) * SPM
			p.Position = V(-h + qW / 2, 1.8 + qi * 0.96, 0.06) * SPM
			p.Parent = F.parent
			table.insert(qPieces, p)
		end
		local qMesh, qCenter = Dress.weld(
			qPieces,
			"CornerQuoins",
			{ color = rgb(156, 152, 146), material = Enum.Material.Slate }
		)
		qMesh.CanCollide = false
		qMesh.CFrame = F.cf * qCenter
		qMesh.Parent = F.parent
	end
	addGasUtility(F, 1.45, 0.1, 5.2, 0.04)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addACUnit(R, 0.2, 4.9, 0.02)
	addCCTV(F, -3.5, 2.95, 0.04)
	addCableBox(F, -5.25, 2.35, 0.02)
	sideDetail({ L, B }, { 5.4, 8.6 }, INK, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, stone, INK, { stairU = -3.4, tankU = 2.6 })
	Dress.plate(F, -5.25, "7")
end

-- 9) 강남8길 68 방앗간: 밝은 회색 타일 외벽 2층 + 좌측 녹색 롤러·패널 전면 + 컬러 포스터·금장 대문·킥보드(doorAt=-2.6)
Gangnam8North["강남8길 68"] = function(model: Model)
	-- 북향 룸([-5.25,+5.25])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.6 배치
	local b, hasInt = openModel(model, { doorAt = -2.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local door = b.doorU or -2.6
	local stone: Dress.Look = { color = rgb(166, 170, 174), family = "granite_panel" }
	local greenFront: Dress.Look = { color = rgb(72, 114, 90), family = "metal_panel" }
	local goldM: Dress.Look = { color = rgb(196, 162, 72), material = METAL }

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -4.65, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = -0.35, u1 = 2.75, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 좌측 녹색 롤러·패널 전면(PAIRS2/68 실측!) + 우측 세이지그린 쇼윈도 + 방앗간 간판 + 컬러 포스터(무문구판 제거!)
	Dress.box(
		F,
		"GreenRollerBay",
		(-4.65 + door - 0.95) * 0.5,
		1.28,
		0.08,
		(door - 0.95) - -4.65,
		2.4,
		0.05,
		greenFront
	)
	Dress.box(
		F,
		"GreenRollerTrackL",
		-4.62,
		1.28,
		0.12,
		0.07,
		2.42,
		0.09,
		{ color = INK, material = METAL }
	)
	Dress.box(
		F,
		"GreenRollerTrackR",
		door - 0.98,
		1.28,
		0.12,
		0.07,
		2.42,
		0.09,
		{ color = INK, material = METAL }
	)
	shopGlass(F, -0.35, 2.75, 0.08, 2.48, 2, INK, rgb(76, 114, 94), hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	-- 좌측·중앙 베이에만 맞춰 연보라흰색 '방앗간' 간판 정렬(SAoBy:86 실측: 우측 유리창 위는 빈 회색 석재!)
	fasciaSign(F, -2.55, 3.16, 0.26, 4.1, 0.94, rgb(188, 190, 194), rgb(232, 228, 240), {
		{ text = "방앗간", color = rgb(44, 42, 58), sy = 0.72, thick = 0.025 },
	}, { lamps = 2, lit = false })
	-- 창문 '소매떡 판매' + 컬러 포스터(PAIRS2/68 실측, 무문구 WindowNoticeBlank 대체!) + 노란 입간판
	Dress.sign(F, 1.25, 1.72, 0.12, 0.72, 0.36, WHITE, {
		{ text = "소매떡\n판매", color = rgb(186, 42, 46), sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 0.45, 1.26, 0.12, 0.62, 0.52, rgb(232, 236, 248), {
		{ text = "우리동네\n방앗간", color = rgb(52, 74, 152), sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -1.35, 0.52, 0.56, 0.54, 0.78, rgb(236, 206, 56), {
		{ text = "떡 주문\n판매", color = rgb(42, 46, 96), sy = 0.70, thick = 0.02 },
	}, { lit = false })
	-- 앞쪽 소품(사진 실측, door=-2.6 완전 비움!): 주황 라바콘 2개, 흰 사각 화분, 킥보드
	addCone(F, -0.82, 0.58)
	addCone(F, 2.1, 0.58)
	addPotPlant(F, 0.95, -0.02, 0.55, WHITE, 0.48, 0.56, "pot_plant")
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

-- 10) 강남8길 65 ROSABLOOM: 밝은 은회색 금속 패널 3층 + 주황빨강 가로줄 3선(QaA5Z:283 실측!) + 동측(L) 창·현관·코너 차양
Gangnam8North["강남8길 65"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local silverPanel: Dress.Look = { color = rgb(176, 180, 184), family = "metal_panel" }
	local redLine: Dress.Look = { color = rgb(212, 62, 34), material = METAL }
	local darkRail: Dress.Look = { color = rgb(92, 92, 96), material = METAL }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, silverPanel)
	panelJoints(F, 0.8, TOP - 0.3, 1.1, 1.8, rgb(134, 138, 144), 0.008)
	panelJoints(L, 0.8, TOP - 0.3, 1.1, 1.8, rgb(134, 138, 144), 0.008)
	-- 실측 주황빨강 가로 3선(QaA5Z:283 & PAIRS2/65: 하단 0.35m + 1F/2F 3.55m + 2F/3F 6.85m!)
	for _, bv in { 0.35, 3.55, 6.85 } do
		Dress.box(F, "RedLineF", 0, bv, 0.08, b.W + 0.1, 0.24, 0.14, redLine)
		Dress.box(L, "RedLineL", 0, bv, 0.08, b.D + 0.1, 0.24, 0.14, redLine)
		Dress.box(R, "RedLineR", 0, bv, 0.08, b.D + 0.1, 0.24, 0.14, redLine)
	end
	-- 동측 도로면(L, QaA5Z:283 실측): 좌측 1F 4칸 흰 창 + 중앙 어두운 유리 현관 + 우측 북동 코너 돌출 주황빨강 차양('ROSABLOOM')
	local ls = L.width / 2
	win(L, -2.55, 1.78, 3.1, 1.38, { frame = WHITE, glass = GLASS_DARK, cols = 4 })
	Dress.box(L, "WinVisor1FL", -2.55, 2.52, 0.12, 3.24, 0.1, 0.22, redLine)
	doorTrim(L, 0.55, { w = 1.95, vTop = 2.48, frame = INK, solidDoor = true, wOff = 0.08 })
	Dress.box(L, "CornerCanopyL", ls - 1.35, 2.98, 0.38, 2.75, 0.28, 0.78, redLine)
	shopGlass(L, ls - 2.6, ls - 0.15, 0.08, 2.62, 2, rgb(42, 86, 92), rgb(46, 74, 82), false, 0.06)
	Dress.sign(L, ls - 1.35, 2.98, 0.79, 2.25, 0.24, rgb(146, 108, 144), {
		{ text = "ROSABLOOM", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	-- 북측면(F) 1~3층 흰 창 + 주황빨강 눈썹 차양 + 어두운 세로 난간 + 중앙 2단 실외기
	for _, lv in { 1.9, 5.2, 8.5 } do
		win(F, -2.5, lv, 2.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 2.3, lv, 2.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.box(F, "WinVisorL", -2.5, lv + 0.78, 0.12, 2.98, 0.1, 0.24, redLine)
		Dress.box(F, "WinVisorR", 2.3, lv + 0.78, 0.12, 2.98, 0.1, 0.24, redLine)
		weldedRail(F, "WinRailL", -2.5, lv - 0.72, 0.16, 2.9, 0.65, 12, darkRail, false)
		weldedRail(F, "WinRailR", 2.3, lv - 0.72, 0.16, 2.9, 0.65, 12, darkRail, false)
	end
	-- 동측면(L) 2~3층 좌·우 창 + 빨강 눈썹 차양 + 어두운 세로 난간 + 3층 우측 돌출 발코니(QaA5Z:283 실측!)
	for _, lv in { 5.2, 8.5 } do
		win(L, -2.55, lv, 3.1, 1.38, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(L, 1.35, lv, 2.1, 1.32, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.box(L, "WinVisorEL", -2.55, lv + 0.76, 0.12, 3.24, 0.1, 0.24, redLine)
		weldedRail(L, "WinRailEL", -2.55, lv - 0.72, 0.16, 3.18, 0.65, 12, darkRail, false)
		if lv == 5.2 then
			weldedRail(L, "WinRailER", 1.35, lv - 0.7, 0.16, 2.2, 0.65, 9, darkRail, false)
		end
	end
	Dress.box(L, "BalconySlab3F", 1.65, 7.22, 0.36, 3.2, 0.18, 0.72, redLine)
	weldedRail(L, "GuardRail3FL", 1.65, 7.32, 0.68, 3.1, 0.88, 12, darkRail, false)
	addACUnit(F, -0.1, 0.55, 0.04)
	addACUnit(F, -0.1, 1.25, 0.04)
	addDownpipe(F, h - 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addGasUtility(F, -h + 0.35, 0.1, 5.6, 0.02)
	addCCTV(L, -ls + 0.6, 2.95, 0.04)
	addCableBox(F, 4.8, 1.85, 0.02)
	addVentCap(L, ls - 0.6, 4.6, 0.02)
	sideDetail({ R, B }, { 5.2, 8.5 }, WHITE, GLASS_BLUE, rgb(134, 138, 144), TOP)
	addRoofGear(b, TOP, silverPanel, rgb(212, 62, 34), { stairU = -3.4, tankU = 2.8, rail = true })
	Dress.plate(F, -4.9, "65")
	Dress.plate(L, ls - 0.65, "65")
end

-- 11) 강남8길 7-14: 갈분홍 화강석 3층 + 거친 석재 0.85m 상인방 + 1층 흑갈 필로티(얼룩 콘크리트 바닥·흰 주차선·어두운 천장·후면창)
Gangnam8North["강남8길 7-14"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local roseStone: Dress.Look = { color = rgb(148, 132, 128), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(62, 48, 50), family = "granite_panel" }
	local roughFrieze: Dress.Look = { color = rgb(154, 136, 128), material = Enum.Material.Slate }

	-- 1층 부분 필로티(u_mJ5:145 실측: 좌측[-h..-2.8] 황동 로비 코어, 중·우측[-2.8..+h] 개방 주차장·어두운 천장·후면창·주차선!)
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 3.6, b.D, darkGranite)
	Dress.mass(F, "LobbyCore", -h, -2.8, 0, 3.4, 0, b.D - 3.6, darkGranite)
	Dress.box(F, "PilotiPierR", h - 0.45, 1.7, -0.45, 0.85, 3.4, 0.85, darkGranite, true)
	Dress.box(F, "PilotiCeiling", 1.9, 3.36, -(b.D - 3.6) / 2, 8.8, 0.1, b.D - 3.6, {
		color = rgb(34, 34, 38),
		material = CONCRETE,
	})
	-- 필로티 후면벽 창(AUDIT.md L196: "back wall with window")
	win(F, 1.9, 1.95, 2.2, 1.15, {
		frame = INK,
		glass = GLASS_DARK,
		cols = 2,
		w = -(b.D - 3.60),
		stain = false,
	})
	for _, bv in { 1.25, 2.25 } do
		Dress.box(F, "PierBandR", h - 0.45, bv, 0.02, 0.88, 0.14, 0.04, roseStone)
		Dress.box(F, "PierBandL", -3.25, bv, 0.02, 0.92, 0.14, 0.04, roseStone)
	end
	Dress.box(F, "PilotiPad", 1.9, 0.02, -(b.D - 3.6) / 2, 8.8, 0.12, b.D - 3.6, {
		color = rgb(138, 134, 128),
		family = "painted_concrete",
	}, true)
	for _, lu in { -0.8, 1.8, 4.4 } do
		Dress.box(
			F,
			"PilotiBayLine",
			lu,
			0.085,
			-(b.D - 3.8) / 2,
			0.09,
			0.01,
			b.D - 4.4,
			{ color = WHITE }
		)
	end
	for _, gu in { -2.78, h - 0.88 } do
		Dress.box(F, "HazardStripeY", gu, 0.75, -1.8, 0.04, 0.35, 3.2, { color = GAS_YELLOW })
		Dress.box(F, "HazardStripeB", gu, 0.45, -1.8, 0.04, 0.25, 3.2, { color = INK })
	end
	Dress.box(
		F,
		"DrainGrate",
		1.9,
		0.085,
		-0.25,
		0.55,
		0.02,
		0.35,
		{ color = rgb(62, 66, 70), material = METAL }
	)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, roseStone)
	-- 거친 석재 0.85m 상인방 띠 + 상·하 흑갈 화강석 몰딩 + 좌측 황동 프레임 유리 로비(u_mJ5:145 실측!)
	Dress.box(F, "StoneLintel", 1.8, 3.2, 0.12, 9.4, 0.85, 0.22, roughFrieze)
	Dress.box(F, "LintelTrimTop", 1.8, 3.66, 0.14, 9.5, 0.1, 0.26, darkGranite)
	Dress.box(F, "LintelTrimBot", 1.8, 2.74, 0.14, 9.5, 0.1, 0.26, darkGranite)
	doorTrim(F, -4.75, { w = 2.2, vTop = 2.45, frame = rgb(176, 134, 62), solidDoor = true })
	addMailboxBank(F, -3.25, 1.48, 4, 0.04)
	Dress.sign(F, -4.75, 1.48, 0.14, 0.54, 0.34, WHITE, {
		{ text = "외부인\n출입금지", color = rgb(186, 36, 40), sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, -3.25, 2.38, 0.12, 0.62, 0.28, rgb(44, 44, 48), {
		{ text = "CCTV", color = rgb(236, 206, 56), sy = 0.74 },
	}, { lit = false })
	for _, lv in { 5.4, 8.6 } do
		win(F, 2.2, lv, 2.5, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, -1.1, lv, 1.2, 0.95, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
		win(F, -4.75, lv, 2.2, 2.1, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	addGasUtility(F, h - 0.25, 0.1, 4.2, 0.04)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addACUnit(F, 4.5, 5.1, 0.02)
	addCCTV(F, -2.9, 2.95, 0.06)
	addVentCap(F, -0.8, 4.1, 0.02)
	sideDetail({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, nil, TOP)
	addRoofGear(b, TOP, roseStone, INK, { stairU = -3.8, tankU = 2.4 })
	Dress.plate(F, -3.15, "7-14")
end

-- 12) 강남8길 47-18 가인빌: 차분한 회색 석재 3층 + 흑색 광택 타일 1층(줄눈) + 진한 적주황 포털 + 하단 백청 포스터 2종·좌측 노란 보드
Gangnam8North["강남8길 47-18"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(34, 36, 40), family = "tile_dark", reflect = 0.14 }
	local redOrange: Dress.Look = { color = rgb(158, 64, 40), family = "metal_panel" }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	panelJoints(F, 0.6, 3.2, 0.65, 1.1, rgb(64, 66, 70), 0.01)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 중앙 적주황 포털 + 깊은 현관 리세스 + '가인빌'(아름다운 사람들이 사는집) 명판 + 콘
	local cu = 0.5
	Dress.box(F, "OrangePortal", cu, 5.3, 0.14, 3.45, 10.5, 0.24, redOrange)
	Dress.box(
		F,
		"PortalBrow",
		cu,
		2.58,
		0.34,
		2.75,
		0.1,
		0.26,
		{ color = rgb(48, 50, 56), material = METAL }
	)
	doorTrim(F, cu, { w = 2.4, vTop = 2.48, frame = INK, solidDoor = true, wOff = 0.22 })
	Dress.sign(F, cu, 3.08, 0.3, 2.35, 0.62, rgb(36, 36, 40), {
		{ text = "가 인 빌", color = WHITE, y = 0.38, sy = 0.56, thick = 0.02 },
		{
			text = "아름다운 사람들이 사는집",
			color = rgb(216, 218, 222),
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
	addCone(F, cu - 0.95, 0.42)
	addMailboxBank(F, cu + 1.15, 1.55, 4, 0.26)
	-- 좌측 1층 창(v=2.55) 아래로 백·청 포스터 2종을 낮게 밀착 배치(PAIRS2/47-18 실측: 창문 침범 0건, 전화번호 제외!)
	win(F, -3.5, 2.55, 2.55, 1.05, { frame = INK, glass = GLASS_DARK, cols = 2, w = 0.04 })
	Dress.sign(F, -3.5, 1.46, 0.08, 2.35, 0.52, rgb(232, 238, 248), {
		{ text = "강남재가복지센터", color = rgb(28, 62, 146), sy = 0.68, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -3.5, 0.92, 0.08, 2.35, 0.5, rgb(232, 238, 248), {
		{
			text = "슬기로운재가복지센터",
			color = rgb(28, 62, 146),
			y = 0.34,
			sy = 0.44,
			thick = 0.02,
		},
		{ text = "요양보호사 수시모집", color = rgb(168, 42, 48), y = 0.76, sy = 0.32 },
	}, { lit = false })
	Dress.sign(F, -5.3, 1.72, 0.08, 0.85, 0.26, rgb(32, 62, 116), {
		{ text = "강남8길", color = WHITE, sy = 0.72 },
	}, { lit = false })
	addCCTV(F, -5.2, 3.05, 0.06)
	-- 북측면(L, _O6dix:169 실측): 좌측 개방 필로티 진입로(녹색 바닥·황흑 기둥) + 우측 코너 소형 청황 복지센터 보드(비실재 대형 노란 간판 제거!)
	Dress.box(L, "PilotiOpeningL", -3.45, 1.55, 0.06, 3.1, 3.05, 0.14, { color = rgb(22, 24, 28) })
	for _, gu in { -4.95, -1.95 } do
		Dress.box(L, "HazardPierY", gu, 0.72, 0.12, 0.18, 0.34, 0.1, { color = GAS_YELLOW })
		Dress.box(L, "HazardPierB", gu, 0.42, 0.12, 0.18, 0.24, 0.1, { color = INK })
	end
	win(L, 0.45, 2.25, 1.15, 0.92, { frame = INK, glass = GLASS_DARK, cols = 2, w = 0.04 })
	Dress.sign(L, 3.85, 1.55, 0.12, 1.45, 1.05, rgb(228, 198, 52), {
		{
			text = "강남재가복지센터\n슬기로운재가복지센터",
			color = rgb(24, 52, 124),
			y = 0.36,
			sy = 0.5,
			thick = 0.02,
		},
		{ text = "요양보호사 수시모집", color = rgb(168, 42, 48), y = 0.8, sy = 0.26 },
	}, { lit = false })
	win(L, -3.45, 5.4, 1.85, 1.35, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.box(L, "OrangeWinFrame", -0.8, 5.4, 0.1, 3.2, 1.85, 0.16, redOrange)
	win(L, -0.8, 5.4, 2.6, 1.35, { frame = INK, glass = GLASS_BLUE, cols = 2, w = 0.14 })
	Dress.box(L, "GreenRamp", -3.45, 0.02, 0.65, 3.4, 0.12, 1.2, {
		color = rgb(58, 122, 92),
		family = "painted_concrete",
	})
	addGasUtility(L, -1.5, 0.1, 3.8, 0.04)
	addPotPlant(L, -1.0, -0.02, 0.45, rgb(156, 78, 54), 0.34, 0.48, "pot_plant")
	addPotPlant(L, -0.5, -0.02, 0.45, rgb(156, 78, 54), 0.3, 0.42, "pot_plant")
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

-- 13) 강남8길 66 청원 식육식당: 갈색 화강석 3층 + 녹색 기와 처마 + 백색 필름 출입문·빨간 간판 3종·흰 평상·다수 화분(doorAt=-2.45)
Gangnam8North["강남8길 66"] = function(model: Model)
	-- 북향 룸([-4.9,+4.9])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.45 배치
	local b, hasInt = openModel(model, { doorAt = -2.45 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local door = b.doorU or -2.45
	local brownStone: Dress.Look = { color = rgb(132, 114, 110), family = "granite_panel" }
	local tileGreen: Dress.Look = { color = rgb(36, 88, 78), material = Enum.Material.Slate }
	local woodRack: Dress.Look = { color = rgb(134, 92, 60), material = Enum.Material.WoodPlanks }

	if hasInt then
		prepareInterior(model, b, door, brownStone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, brownStone)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brownStone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, brownStone, {
		{ u0 = -4.25, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 2.65, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, brownStone)
	end
	-- 우측 계단실 돌출 매스(PAIRS2/66 실측: 짙은 갈회색 화강석 +0.32m 돌출)
	Dress.box(F, "StairWing", 4.0, 5.2, 0.16, 2.1, TOP, 0.32, {
		color = rgb(118, 98, 94),
		family = "granite_panel",
	})

	-- 1층 청원 식육식당 쇼윈도 + 백색 반투명 필름 출입문(CanCollide=false 보행 개방!) + 빨간 상단 띠 3종 + 청기와 처마
	shopGlass(F, -4.25, door - 0.95, 0.08, 2.48, 1, WHITE, rgb(56, 42, 42), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.65, 0.08, 2.48, 2, WHITE, rgb(56, 42, 42), hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = WHITE, shutter = false, wOff = 0.1 })
	-- 출입문 양쪽 문틀 가장자리 백색 반투명 필름 스트립(PAIRS2/66 실측, 중앙 통행 완전 개방)
	for _, side in { -0.68, 0.68 } do
		local film = Dress.box(F, "DoorWhiteFilm", door + side, 0.68, 0.105, 0.44, 1.05, 0.015, {
			color = rgb(232, 232, 228),
		})
		film.Transparency = 0.35
		film.CastShadow = false
	end
	Dress.sign(F, -3.72, 2.34, 0.13, 1.05, 0.28, rgb(138, 30, 38), {
		{ text = "전국택배 가능", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, door, 2.34, 0.13, 1.65, 0.28, rgb(138, 30, 38), {
		{ text = "어서오십시오", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, 0.55, 2.34, 0.13, 1.45, 0.28, rgb(138, 30, 38), {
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
	Dress.sign(F, 1.15, 1.55, 0.12, 1.35, 0.62, nil, {
		{ text = "청 원", color = WHITE, sy = 0.78, stroke = INK, thick = 0.02 },
	}, { lit = false })
	-- 녹색 기와 처마 + 하부 소핏 + 처마 끝 막새 줄(13개 → 1파트 Dress.weld 용접으로 -12파트 절감!) + 2층 돌출 간판
	Dress.box(F, "EaveSoffit", -0.8, 3.06, 0.42, 7.35, 0.14, 0.84, {
		color = rgb(118, 100, 94),
		family = "granite_panel",
	})
	local eave = Dress.box(F, "GreenTileEave", -0.8, 3.28, 0.42, 7.4, 0.22, 0.78, tileGreen)
	eave.CFrame *= CFrame.Angles(0.3, 0, 0)
	do
		local tPieces: { BasePart } = {}
		for i = 0, 12 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.18, 0.16, 0.12) * SPM
			p.Position = V(-4.2 + i * 0.56, 3.16, 0.76) * SPM
			p.Parent = F.parent
			table.insert(tPieces, p)
		end
		local tMesh, tCenter = Dress.weld(
			tPieces,
			"TileRollRow",
			{ color = tileGreen.color, material = Enum.Material.Slate }
		)
		tMesh.CanCollide = false
		tMesh.CFrame = F.cf * tCenter
		tMesh.Parent = F.parent
	end
	Dress.blade(F, 2.85, 5.4, 0.54, 2.2, rgb(118, 34, 46), {
		{ text = "청원\n식육\n식당", color = WHITE, sy = 0.78, thick = 0.02 },
	})
	-- 우측 계단실 청색 유리 커튼월 + 화분 진열대까지 넓게 덮는 초록 아치 캐노피(QaA5Z:143 실측: u=3.15, su=3.5!) + 현관
	win(
		F,
		4.0,
		6.2,
		1.85,
		5.2,
		{ frame = INK, glass = rgb(44, 108, 166), cols = 2, rows = 3, w = 0.32 }
	)
	awningRibbed(F, 3.15, 2.62, 3.5, 0.74, 0.24, rgb(42, 92, 72), 5)
	doorTrim(F, 4.0, { w = 1.65, vTop = 2.38, frame = INK, solidDoor = true, wOff = 0.32 })
	-- PAIRS2/66 실측 전면 소품(출입문 door=-2.45 좌우 비움): 흰 상판 평상 테이블 + 2단 진열대 + 다수 화분(12기!)
	Dress.box(F, "ShopBench", 0.45, 0.4, 0.64, 1.75, 0.1, 0.74, { color = rgb(232, 232, 228) })
	for _, bx in { -0.25, 1.15 } do
		Dress.box(F, "BenchLeg", bx, 0.18, 0.64, 0.08, 0.4, 0.64, woodRack)
	end
	Dress.box(F, "PlantShelf1", 2.75, 0.38, 0.56, 1.65, 0.06, 0.46, woodRack)
	Dress.box(F, "PlantShelf2", 2.75, 0.72, 0.46, 1.65, 0.06, 0.38, woodRack)
	for _, px in { 2.05, 3.45 } do
		Dress.box(F, "ShelfLeg", px, 0.36, 0.52, 0.06, 0.76, 0.4, woodRack)
	end
	-- 진열대 위·창가·우측 다수 화분(PAIRS2/66 "dozens of pots" 실측, door=-2.45 좌우 비움!)
	addPotPlant(F, -4.22, -0.02, 0.48, rgb(148, 82, 56), 0.28, 0.42, "pot_plant")
	addPotPlant(F, -3.86, -0.02, 0.46, rgb(54, 102, 152), 0.26, 0.36, "fern")
	addPotPlant(F, -3.52, -0.02, 0.48, WHITE, 0.24, 0.38, "pot_plant")
	addPotPlant(F, 1.55, -0.02, 0.58, rgb(152, 82, 58), 0.26, 0.42, "azalea")
	addPotPlant(F, 2.15, 0.40, 0.60, rgb(156, 84, 58), 0.22, 0.34, "pot_plant")
	addPotPlant(F, 2.55, 0.74, 0.48, WHITE, 0.22, 0.36, "pot_plant")
	addPotPlant(F, 2.95, 0.74, 0.48, rgb(184, 96, 74), 0.20, 0.32, "azalea")
	addPotPlant(F, 3.32, 0.40, 0.60, rgb(64, 118, 72), 0.22, 0.34, "pot_plant")
	addPotPlant(F, 3.65, -0.02, 0.72, rgb(146, 78, 54), 0.28, 0.46, "boxwood")
	addPotPlant(F, 4.10, -0.02, 0.88, WHITE, 0.24, 0.42, "pot_plant")
	addPotPlant(F, 4.48, -0.02, 0.76, rgb(76, 118, 74), 0.26, 0.44, "fern")
	addPotPlant(F, 2.75, -0.02, 0.88, rgb(138, 76, 56), 0.26, 0.38, "pot_plant")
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
	addRoofGear(b, TOP, brownStone, INK, { stairU = 3.8, tankU = -2.4 })
	Dress.plate(F, 3.05, "66")
end

-- 14) 강남8길 47-17 해밀촌: 회색 화강석 3층 + 적벽돌 기단·포인트 + 동측(L) 흑색 헤더 위 금색 '해밀촌'·에폭시 주차장(a8n_unlisted 실측)
Gangnam8North["강남8길 47-17"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(146, 146, 142), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(138, 82, 66), family = "brick_red" }
	local creamYel: Dress.Look = { color = rgb(168, 160, 102), family = "painted_concrete" }
	local epoxyGreen: Dress.Look = { color = rgb(58, 118, 86), family = "painted_concrete" }

	-- 1층 서반 통몸통 + 동측(L) 개방 주차장(초록 에폭시 바닥·주차선 + 북측 전면 에폭시 포장)
	Dress.mass(F, "GroundCoreW", -0.5, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "GarageWallN", -h, -0.5, 0, 3.4, 0, 1.2, brick)
	Dress.mass(F, "GarageWallS", -h, -0.5, 0, 3.4, b.D - 1.4, b.D, brick)
	Dress.box(
		F,
		"GaragePad",
		(-h - 0.5) / 2,
		0.02,
		-b.D / 2,
		h - 0.5,
		0.12,
		b.D - 2.6,
		epoxyGreen,
		true
	)
	Dress.box(F, "FrontEpoxyPad", 0, 0.005, 0.54, b.W - 0.4, 0.09, 1.0, epoxyGreen)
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
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 북측면(F): 1층 상단 바랜 연노랑 띠 + 세로 적벽돌 포인트 기둥
	Dress.box(F, "YellowBandF", 0, 3.45, 0.1, b.W + 0.1, 0.36, 0.18, creamYel)
	Dress.box(F, "BrickColumn", -1.4, 6.9, 0.08, 3.2, 6.9, 0.14, brick)
	Dress.box(F, "YellowTrimL", -3.15, 6.9, 0.1, 0.28, 6.9, 0.16, creamYel)
	Dress.box(F, "YellowTrimR", 0.35, 6.9, 0.1, 0.28, 6.9, 0.16, creamYel)
	-- 동측면(L, eq3VJWn:265 실측): 바랜 연노랑 상인방 + 하부 흑색 주차장 헤더 위 금색 입체 '해밀촌'
	Dress.box(L, "YellowLintelL", 0, 3.42, 0.12, L.width + 0.1, 0.52, 0.22, creamYel)
	Dress.box(
		L,
		"BlackGarageHeader",
		0,
		2.96,
		0.06,
		L.width - 2.4,
		0.44,
		0.14,
		{ color = INK, material = METAL }
	)
	Dress.sign(L, 2.45, 2.96, 0.15, 2.35, 0.38, nil, {
		{ text = "해 밀 촌", color = rgb(206, 178, 78), sy = 0.78, stroke = INK, thick = 0.02 },
	}, { lit = false })
	Dress.sign(L, -5.6, 2.05, 0.12, 0.72, 0.42, WHITE, {
		{ text = "입주자\n전용주차", color = rgb(186, 36, 40), sy = 0.74 },
	}, { lit = false })
	Dress.sign(F, -4.6, 2.25, 0.12, 0.64, 0.34, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.72 },
	}, { lit = false })
	addMailboxBank(L, 5.75, 1.55, 4, 0.04)
	for _, lv in { 5.4, 8.6 } do
		win(F, -4.85, lv, 1.9, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(
			F,
			-3.55,
			lv + 0.18,
			0.72,
			0.72,
			{ frame = WHITE, glass = GLASS_BLUE, cols = 1, stain = false }
		)
		win(F, -1.4, lv, 2.1, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2, w = 0.08 })
		win(
			F,
			2.45,
			lv + 0.18,
			0.72,
			0.72,
			{ frame = WHITE, glass = GLASS_BLUE, cols = 1, stain = false }
		)
		win(F, 4.1, lv, 1.9, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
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

-- 15) 강남8길 7-4 하이-엠솔루션: 진회색 화강석 + 우측 분홍·회색 교대 석재 3층 + 1층 검은 화강석·자홍 띠 통유리(doorAt=3.8)
Gangnam8North["강남8길 7-4"] = function(model: Model)
	-- 북향 룸([-4.8,+7.2], rc=+1.2)에서 |doorU - rc| >= 2.4 확보를 위해 doorAt=3.8 배치(|3.8-1.2|=2.6)
	local b, hasInt = openModel(model, { doorAt = 3.8 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 3.8
	local stone: Dress.Look = { color = rgb(128, 124, 124), family = "granite_panel" }
	local pinkGranite: Dress.Look = { color = rgb(154, 118, 112), family = "granite_panel" }
	local blackBase: Dress.Look = { color = rgb(36, 36, 40), family = "granite_panel" }
	local magenta = rgb(156, 32, 78)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, blackBase)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- PAIRS2/7-4 우측면(R) 실측: 분홍·회색 교대 2톤 화강석 패널(8개 → 1파트 Dress.weld 용접으로 -7파트 절감!)
	do
		local pPieces: { BasePart } = {}
		for row = 0, 3 do
			local py = 4.25 + row * 1.75
			for col = 0, 3 do
				if (row + col) % 2 == 0 then
					local p = Instance.new("Part")
					p.Anchored = true
					p.Size = V(2.85, 1.65, 0.03) * SPM
					p.Position = V(-4.5 + col * 3.0, py, 0.015) * SPM
					p.Parent = R.parent
					table.insert(pPieces, p)
				end
			end
		end
		local pMesh, pCenter = Dress.weld(
			pPieces,
			"PinkStonePanels",
			{ color = pinkGranite.color, material = CONCRETE }
		)
		pMesh.CanCollide = false
		pMesh.CFrame = R.cf * pCenter
		pMesh.Parent = R.parent
	end
	-- 좌측(동측, FillerL [-7.2,-4.8] 바깥) '대 운' 주거 로비 포털 + 금장 유리문 + 분홍/회색 2톤 계단탑(gvZ4907:203 실측, 상가 출입문 비침범!)
	Dress.box(F, "DaeunPortal", -5.9, 1.7, 0.14, 2.2, 3.4, 0.28, blackBase)
	doorTrim(
		F,
		-5.9,
		{ w = 1.65, vTop = 2.38, frame = rgb(186, 152, 68), solidDoor = true, wOff = 0.28 }
	)
	Dress.sign(F, -5.9, 2.86, 0.3, 1.65, 0.44, rgb(32, 32, 36), {
		{ text = "대  운", color = WHITE, sy = 0.76, thick = 0.02 },
	}, { lit = false })
	for _, py in { 4.8, 8.2 } do
		Dress.box(F, "StairPinkBand", -5.9, py, 0.04, 2.2, 1.25, 0.06, pinkGranite)
	end
	win(
		F,
		-5.9,
		6.4,
		1.65,
		3.8,
		{ frame = INK, glass = rgb(52, 118, 174), cols = 2, rows = 3, stain = false }
	)
	-- 투명 유리는 북향 룸([-4.8,+7.2]) 안쪽인 [-4.5, +6.6]에만 배치(FillerL [-7.2,-4.8] 비침범)
	Dress.wall(F, "Black1F", -h, h, 0, 3.4, 0.16, blackBase, {
		{ u0 = -4.5, u1 = door - 0.95, v0 = 0.08, v1 = 2.55 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.55 },
		{ u0 = door + 0.95, u1 = 6.55, v0 = 0.08, v1 = 2.55 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, blackBase)
	end

	-- 1층 통유리 + 자홍색 슬림 '하이-엠솔루션' 창별 띠(PAIRS2/7-4 실측, 무문구 회색 셔터박스 제거!)
	shopGlass(F, -4.5, door - 0.95, 0.08, 2.55, 3, rgb(146, 150, 154), GLASS_DARK, hasInt, 0.06)
	shopGlass(F, door + 0.95, 6.55, 0.08, 2.55, 2, rgb(146, 150, 154), GLASS_DARK, hasInt, 0.06)
	doorTrim(
		F,
		door,
		{ w = 1.9, vTop = 2.55, frame = rgb(146, 150, 154), shutter = false, wOff = 0.1 }
	)
	for _, pu in { -3.3, -0.85, 1.6 } do
		Dress.sign(F, pu, 1.18, 0.13, 2.35, 0.16, magenta, {
			{ text = "하이-엠솔루션", color = WHITE, sy = 0.76 },
		}, { lit = false })
	end
	Dress.sign(F, 5.65, 1.18, 0.13, 1.75, 0.16, magenta, {
		{ text = "하이-엠솔루션", color = WHITE, sy = 0.76 },
	}, { lit = false })
	-- 서측면(R): Side1F(0.12) 바깥쪽 wOff=0.16 배치(매립 방지!)
	shopGlass(R, -4.8, 4.2, 0.08, 2.55, 4, rgb(146, 150, 154), GLASS_DARK, false, 0.16)
	for _, pu in { -3.6, -1.4, 0.8, 3.0 } do
		Dress.sign(R, pu, 1.18, 0.22, 2.1, 0.16, magenta, {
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

-- 16) 강남8길 64: 바랜 황갈 벽돌 2층 단독주택 + 곡선 아치형 대문 포털·은색 장식 양개 대문 + 유리블록 계단창 + 곡면 청록 온실
Gangnam8North["강남8길 64"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local yellowBrick: Dress.Look = { color = rgb(156, 136, 104), family = "brick_beige" }
	local tileRoof: Dress.Look = { color = rgb(74, 72, 70), material = Enum.Material.Slate }
	local capStone: Dress.Look = { color = rgb(198, 196, 190), family = "granite_panel" }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, yellowBrick)
	panelJoints(F, 3.4, TOP - 0.4, 1.6, 0, rgb(128, 110, 84), 0.008)
	-- 좌측 세로 유리블록 계단창(4열×12단 격자 + 중앙 어두운 틸트창, PAIRS2/64 실측!)
	win(F, -3.3, 4.35, 1.24, 5.1, {
		frame = rgb(172, 178, 180),
		glass = rgb(176, 194, 200),
		cols = 4,
		rows = 12,
		stain = false,
	})
	win(F, -3.3, 4.55, 1.12, 0.72, {
		frame = rgb(88, 92, 96),
		glass = GLASS_DARK,
		cols = 2,
		w = 0.05,
		stain = false,
	})
	win(
		F,
		-3.3,
		7.1,
		1.05,
		0.65,
		{ frame = WHITE, glass = rgb(176, 194, 200), cols = 3, stain = false }
	)
	-- 전방 돌출 아치형 벽돌 대문 포털(PAIRS2/64 실측: 콘크리트 두겁 + 좌우 아치 소핏 + 은색 장식 양개 대문!)
	Dress.box(F, "GatePortalTop", 0.5, 2.94, 0.82, 4.7, 0.56, 0.46, yellowBrick, true)
	Dress.box(F, "GatePortalCap", 0.5, 3.26, 0.82, 4.86, 0.1, 0.54, capStone)
	for _, s in { -1, 1 } do
		local sp =
			Dress.box(F, "ArchSpandrel", 0.5 + s * 1.12, 2.52, 0.82, 1.05, 0.34, 0.44, yellowBrick)
		sp.CFrame = F.cf
			* CFrame.new(V(0.5 + s * 1.12, 2.52, 0.82) * SPM)
			* CFrame.Angles(0, 0, -s * 0.24)
	end
	for _, pu in { -1.6, 2.6 } do
		Dress.box(F, "GatePillar", pu, 1.45, 0.82, 0.56, 2.88, 0.46, yellowBrick, true)
	end
	-- 은색 아치 장식 양개 철제 대문 뒤 어두운 현관 음영(20m 입체감 확보, PAIRS2/64 & QaA5Z:143 실측)
	Dress.box(F, "GateShadowBack", 0.5, 1.18, 0.06, 3.55, 2.32, 0.08, { color = rgb(44, 46, 50) })
	-- 은색 아치 장식 양개 철제 대문(Dress.weld Color3, 반투명 뒤쪽 그림자 깊이로 실제 철문 느낌!)
	do
		local gPieces: { BasePart } = {}
		local gw, gh = 3.6, 2.38
		local function addG(sz: Vector3, pos: Vector3, rz: number?)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			p.CFrame = CFrame.new(pos * SPM) * CFrame.Angles(0, 0, rz or 0)
			p.Parent = F.parent
			table.insert(gPieces, p)
		end
		addG(V(gw, 0.06, 0.05), V(0, 0.06, 0))
		addG(V(gw, 0.05, 0.05), V(0, 1.18, 0))
		addG(V(0.08, gh, 0.06), V(0, gh * 0.5, 0))
		addG(V(0.32, 0.24, 0.07), V(0, 1.12, 0.02))
		for _, leaf in { -1, 1 } do
			local cx = leaf * (gw * 0.25)
			addG(V(gw * 0.5, 0.06, 0.05), V(cx, gh - 0.14, 0), -leaf * 0.14)
			for i = 0, 8 do
				local px = cx - gw * 0.23 + (gw * 0.46) * i / 8
				local archH = gh - 0.22 + math.cos((i / 8 - 0.5) * math.pi) * 0.24
				addG(V(0.028, archH, 0.028), V(px, archH * 0.5, 0))
			end
		end
		local gMesh, gCenter = Dress.weld(
			gPieces,
			"OrnateSilverGate",
			{ color = rgb(174, 178, 184), material = METAL }
		)
		gMesh.CanCollide = true
		gMesh.CFrame = F.cf * CFrame.new(V(0.5, 0.02, 0.84) * SPM) * gCenter
		gMesh.Parent = F.parent
	end
	addACUnit(F, 0.5, 3.74, 0.04)
	-- 좌측 낮은 마당 담장 + 흰 격자창(PAIRS2/64 실측)
	Dress.box(F, "LeftYardWall", -3.45, 0.86, 0.82, 2.8, 1.76, 0.28, yellowBrick, true)
	Dress.box(F, "LeftWallCap", -3.45, 1.78, 0.82, 2.9, 0.08, 0.34, capStone)
	weldedGrille(F, "LeftCutoutGrille", -3.85, 1.18, 0.88, 1.15, 0.62, 6, WHITE, false)
	-- 우측 곡면 청록 폴리카보네이트 온실 지붕(3단 곡면, Enum.Material.Glass 미사용) + 반투명 유리 창 + 담장
	local archCol = rgb(64, 142, 128)
	for _, seg in
		{ { 0.24, 2.71, -0.22, 0.44 }, { 0.56, 2.75, 0.06, 0.36 }, { 0.85, 2.65, 0.36, 0.38 } }
	do
		local cp = Dress.box(F, "CarportArchSeg", 4.05, seg[2], seg[1], 2.38, 0.04, seg[4], {
			color = archCol,
			material = Enum.Material.SmoothPlastic,
		})
		cp.CFrame = F.cf * CFrame.new(V(4.05, seg[2], seg[1]) * SPM) * CFrame.Angles(seg[3], 0, 0)
	end
	Dress.box(F, "CarportGlassPanel", 4.05, 2.18, 0.78, 2.24, 0.76, 0.04, {
		color = rgb(168, 176, 178),
		reflect = 0.16,
	})
	Dress.box(F, "SideYardWall", 4.05, 0.86, 0.82, 2.35, 1.76, 0.28, yellowBrick, true)
	Dress.box(F, "SideWallCap", 4.05, 1.78, 0.82, 2.45, 0.08, 0.34, capStone)
	weldedGrille(F, "WallCutoutGrille", 4.05, 1.18, 0.88, 1.25, 0.62, 6, WHITE, false)
	Dress.box(F, "BlueCrate", 4.35, 0.18, 0.48, 0.52, 0.38, 0.38, { color = rgb(44, 108, 186) })
	Dress.box(F, "GreenCrate", 4.9, 0.18, 0.48, 0.52, 0.38, 0.38, { color = rgb(42, 132, 74) })
	-- 2층 창 + 좌측 2층 테라스 벽돌 난간(QaA5Z:143 실측) + 기와 처마(11개 → 1파트 Dress.weld 용접으로 -10파트 절감!)
	win(F, 0.6, 5.45, 2.45, 1.48, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "TerraceWall2FL", -3.45, 4.15, 0.24, 2.75, 0.92, 0.22, yellowBrick)
	Dress.box(F, "TileCoping", 0.6, TOP + 0.18, 0.14, 6.2, 0.28, 0.42, tileRoof)
	do
		local rPieces: { BasePart } = {}
		for i = 0, 10 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.18, 0.16, 0.12) * SPM
			p.Position = V(-2.3 + i * 0.58, TOP + 0.1, 0.34) * SPM
			p.Parent = F.parent
			table.insert(rPieces, p)
		end
		local rMesh, rCenter = Dress.weld(
			rPieces,
			"RoofTileRollRow",
			{ color = tileRoof.color, material = Enum.Material.Slate }
		)
		rMesh.CanCollide = false
		rMesh.CFrame = F.cf * rCenter
		rMesh.Parent = F.parent
	end
	addMailboxBank(F, 2.65, 1.48, 1, 0.36)
	addDownpipe(F, -h + 0.22, 0.1, TOP - 0.1, rgb(124, 118, 110), 0.02)
	addGasUtility(L, -2.2, 0.1, 4.6, 0.02)
	addVentCap(F, -1.8, 4.6, 0.02)
	sideDetail({ L, R, B }, { 5.4 }, INK, GLASS_BLUE, rgb(128, 110, 84), TOP)
	addRoofGear(b, TOP, yellowBrick, rgb(74, 72, 70), { stairU = -3.2, tankU = 2.2 })
	Dress.plate(F, 2.55, "64")
end

-- 17) 강남8길 59 백두동물병원 · Ce cconno · 허브향기: 짙은 타일 1층 + 바랜 분홍 어닝 + 흰 보드 + 적벽돌 주차장(doorAt=-3.2)
Gangnam8North["강남8길 59"] = function(model: Model)
	-- 북향 룸([-5.55,+6.55])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-3.2 배치
	local b, hasInt = openModel(model, { doorAt = -3.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -3.2
	local stone: Dress.Look = { color = rgb(154, 154, 158), family = "granite_panel" }
	local darkTile: Dress.Look = { color = rgb(62, 64, 68), family = "tile_dark" }
	local fadedPink = rgb(168, 94, 104)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkTile)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 투명 유리는 북향 룸([-5.55,+6.55]) 안쪽인 [-5.3, +3.6]에만 배치
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, darkTile, {
		{ u0 = -5.3, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = -0.5, v0 = 0.08, v1 = 2.48 },
		{ u0 = 0.1, u1 = 3.55, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- [상가1] 좌측 백두동물병원: 바랜 분홍 어닝 + 차분한 짙은 자주 입체 글자(PAIRS2/59 & UN1Lq:310 실측: 흰 네온 테두리 제거!)
	shopGlass(F, -5.3, door - 0.95, 0.08, 2.48, 1, INK, GLASS_DARK, hasInt, 0.06)
	shopGlass(F, door + 0.95, -0.5, 0.08, 2.48, 2, INK, GLASS_DARK, hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = true, wOff = 0.1 })
	awningRibbed(F, door, 2.55, 2.85, 0.68, 0.24, fadedPink, 4)
	Dress.sign(F, -2.9, 3.04, 0.2, 4.4, 0.68, nil, {
		{
			text = "백두동물병원",
			color = rgb(104, 28, 34),
			sy = 0.78,
			stroke = rgb(38, 26, 28),
			thick = 0.012,
		},
	}, { lit = false })
	Dress.sign(F, -4.72, 1.05, 0.13, 1.05, 0.24, rgb(32, 34, 38), {
		{ text = "대동물 진료", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, -1.38, 1.05, 0.13, 1.65, 0.24, rgb(32, 34, 38), {
		{ text = "백두동물병원 · 출장진료", color = WHITE, sy = 0.7 },
	}, { lit = false })
	-- 좌측 코너 노란 주차금지 A-입간판(UN1Lq:310 실측, door=-3.2 비움!)
	Dress.sign(F, -5.2, 0.44, 0.56, 0.48, 0.68, rgb(234, 202, 54), {
		{ text = "주차\n금지", color = INK, sy = 0.72, thick = 0.02 },
	}, { lit = false })

	-- [상가2] 중앙 Ce cconno 가죽공방: 무광 연보라백 보드(투광등 없음, PAIRS2/59 실측) + 바랜 분홍 어닝 + 세로 안내판
	shopGlass(F, 0.1, 3.55, 0.08, 2.48, 2, WHITE, rgb(86, 88, 92), hasInt, 0.06)
	awningRibbed(F, 2.15, 2.55, 2.25, 0.62, 0.22, fadedPink, 3)
	fasciaSign(F, 1.82, 3.12, 0.24, 3.7, 1.0, rgb(188, 190, 196), rgb(226, 224, 232), {
		{ text = "Ce  cconno", color = rgb(58, 60, 68), y = 0.44, sy = 0.56, thick = 0.02 },
		{
			text = "leather studio · 가죽공방",
			color = rgb(104, 106, 112),
			y = 0.82,
			sy = 0.22,
		},
	}, { lamps = 0, lit = false })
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

	-- [상가3] 우측 계단실 청색 유리 커튼월 + 주황 '허브향기' 간판·현관
	Dress.box(F, "TowerCanopy", 5.2, 2.86, 0.26, 2.35, 0.48, 0.46, {
		color = rgb(198, 68, 34),
		material = METAL,
	})
	Dress.sign(F, 5.2, 2.86, 0.51, 1.85, 0.32, nil, {
		{
			text = "허브향기",
			color = rgb(44, 32, 26),
			sy = 0.74,
			thick = 0.015,
		},
	}, { lit = false })
	doorTrim(F, 5.2, { w = 1.9, vTop = 2.38, frame = INK, solidDoor = true, wOff = 0.18 })
	win(
		F,
		5.2,
		7.0,
		2.1,
		6.4,
		{ frame = INK, glass = rgb(44, 108, 166), cols = 2, rows = 4, stain = false }
	)
	-- 전면 적벽돌 주차장(y=-0.04 접지, 흰 주차선 포함, PAIRS2/59 실측) + 2~3층 창(중앙 가로 소창 포함!) + 발코니 난간
	Dress.box(F, "BrickApron", -0.85, 0.005, 1.45, 9.4, 0.09, 2.8, {
		color = rgb(158, 92, 72),
		family = "paving_block",
	})
	for _, lu in { -3.8, -1.1, 1.6, 3.8 } do
		Dress.box(F, "ParkingLine", lu, 0.055, 1.45, 0.09, 0.01, 2.6, { color = WHITE })
	end
	for _, lv in { 5.4, 8.6 } do
		win(F, -3.2, lv, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		win(F, 1.8, lv, 1.85, 1.25, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	win(F, -0.6, 5.65, 1.35, 0.62, { frame = WHITE, glass = GLASS_BLUE, cols = 2, stain = false })
	weldedRail(F, "GuardRail2FL", -3.2, 4.65, 0.16, 2.35, 0.72, 9, {
		color = rgb(192, 196, 202),
		material = METAL,
	}, false)
	weldedRail(F, "GuardRail2FR", 1.8, 4.75, 0.16, 1.95, 0.56, 8, {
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

-- 18) 강남8길 47-14 Story Flower: 검은 석재 1층 + 매끈한 청록 어닝 + 은색 0.6m 입체 'Story Flower' + 조명 꽃 진열대(doorAt=-2.6)
Gangnam8North["강남8길 47-14"] = function(model: Model)
	-- 북향 룸([-5.5,+5.5])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.6 배치
	local b, hasInt = openModel(model, { doorAt = -2.6 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local door = b.doorU or -2.6
	local stone: Dress.Look = { color = rgb(142, 142, 146), family = "granite_panel" }
	local blackStone: Dress.Look = { color = rgb(28, 30, 34), family = "granite_panel" }
	local tealAwning = rgb(16, 144, 168)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, blackStone)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Black1F", -h, h, 0, 3.4, 0.16, blackStone, {
		{ u0 = -4.65, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 4.65, v0 = 0.08, v1 = 2.48 },
	})
	-- 측면 1층도 검은 화강석(0JBN7:120 실측!) + 측면 정사각 창
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, blackStone)
	end
	win(R, -2.6, 1.9, 1.25, 1.15, { frame = INK, glass = GLASS_DARK, cols = 2, w = 0.14 })

	-- Story Flower 쇼윈도 + 출입문 + 청록 어닝 + 슬림 빨간 뱃지·하단 빨간 밑줄 + 검은 벽등(PAIRS2/47-14 실측!)
	shopGlass(F, -4.65, door - 0.95, 0.08, 2.48, 1, INK, rgb(44, 52, 48), hasInt, 0.06)
	shopGlass(F, door + 0.95, 4.65, 0.08, 2.48, 3, INK, rgb(44, 52, 48), hasInt, 0.06)
	doorTrim(F, door, { w = 1.9, vTop = 2.48, frame = INK, shutter = false, wOff = 0.1 })
	awningRibbed(F, 1.0, 2.56, 7.6, 0.78, 0.24, tealAwning, 7)
	Dress.sign(F, 3.9, 2.18, 0.8, 1.35, 0.22, nil, {
		{ text = "스토리 플라워", color = WHITE, sy = 0.74 },
	}, { lit = false })
	-- 검은 석재 위 슬림 빨간 뱃지(0.22m) + 은색 입체 'Story Flower' + 얇은 빨간 밑줄(전화번호 제외)
	Dress.sign(F, -1.65, 2.98, 0.2, 1.85, 0.22, rgb(196, 44, 52), {
		{ text = "이야기가 있는 꽃", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 1.65, 3.04, 0.22, 4.5, 0.72, nil, {
		{
			text = "Story Flower",
			color = rgb(208, 212, 218),
			sy = 0.78,
			stroke = INK,
			thick = 0.022,
		},
	}, { lit = false })
	Dress.box(
		F,
		"SignRedUnderline",
		1.5,
		2.86,
		0.18,
		4.4,
		0.045,
		0.03,
		{ color = rgb(196, 44, 52) }
	)
	Dress.box(
		F,
		"WallLantern",
		-3.45,
		2.38,
		0.24,
		0.16,
		0.26,
		0.16,
		{ color = INK, material = METAL }
	)
	Dress.blade(F, -3.55, 3.2, 0.44, 0.88, rgb(188, 38, 46), {
		{ text = "이야기가\n있는 꽃\nStory", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	Dress.sign(F, 0.55, 1.48, 0.12, 1.85, 0.34, nil, {
		{
			text = "Story Flower · 이야기가 있는 꽃",
			color = WHITE,
			sy = 0.72,
			stroke = INK,
			thick = 0.015,
		},
	}, { lit = false })
	-- 쇼윈도 안쪽 조명 꽃 진열 선반 + 따뜻한 펜던트 조명(PAIRS2/47-14: "lit flower shelves", door=-2.6 완전 비움!)
	local shelfWood: Dress.Look = { color = rgb(168, 134, 96), material = Enum.Material.WoodPlanks }
	local warmBulb: Dress.Look = { color = rgb(255, 226, 168), material = Enum.Material.Neon }
	for _, sbay in { { -4.15, 0.9 }, { 1.35, 2.2 }, { 3.55, 1.5 } } do
		local su, sw = sbay[1] :: number, sbay[2] :: number
		Dress.box(F, "FlowerShelfBot", su, 0.68, -0.32, sw, 0.06, 0.42, shelfWood)
		Dress.box(F, "FlowerShelfTop", su, 1.32, -0.32, sw, 0.06, 0.38, shelfWood)
		Dress.box(
			F,
			"PendantCord",
			su,
			2.12,
			-0.32,
			0.02,
			0.52,
			0.02,
			{ color = INK, material = METAL }
		)
		local bulb = Dress.box(F, "PendantBulb", su, 1.84, -0.32, 0.12, 0.12, 0.12, warmBulb)
		bulb.Shape = Enum.PartType.Cylinder
		bulb.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		addPotPlant(F, su - sw * 0.25, 0.71, -0.32, WHITE, 0.22, 0.36, "azalea")
		addPotPlant(F, su + sw * 0.22, 1.35, -0.32, rgb(156, 86, 62), 0.22, 0.36, "pot_plant")
	end
	-- 실측 전면 소품(door=-2.6 비움!): 라바콘 2개 + 화분 3개(y=-0.02 접지)
	addCone(F, -4.15, 0.55)
	addCone(F, -3.72, 0.55)
	addPotPlant(F, -0.55, -0.02, 0.52, rgb(52, 54, 58), 0.34, 0.58, "pot_plant")
	addPotPlant(F, 1.65, -0.02, 0.55, rgb(156, 86, 62), 0.3, 0.46, "pot_plant")
	addPotPlant(F, 2.35, -0.02, 0.52, rgb(52, 54, 58), 0.32, 0.52, "pot_plant")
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

-- 19) 강남8길 13 맑은누리: 그늘진 연분홍아이보리 화강석 3층 + 흑갈 필로티('맑은누리') + 청록 유리 로비·양측 청색 계단탑(43C-RUd:71 실측)
Gangnam8North["강남8길 13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(198, 188, 182), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(48, 44, 44), family = "granite_panel" }
	local brickIn: Dress.Look = { color = rgb(118, 72, 58), family = "brick_red" }

	-- 1층 필로티(좌측 청록 유리 로비 + 개방 주차장 + 황흑 코너 보호대·주차선·우편함)
	Dress.box(F, "PilotiPad", 0, 0.02, -b.D / 2, b.W - 0.1, 0.12, b.D - 0.1, {
		color = rgb(164, 162, 158),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "PilotiLine", 1.1, 0.085, -b.D * 0.45, 0.09, 0.01, b.D * 0.65, { color = WHITE })
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 2.6, b.D, brickIn)
	Dress.mass(F, "LobbyCore", -h, -2.55, 0, 3.4, 0.04, b.D - 2.6, blackGranite)
	doorTrim(
		F,
		-4.05,
		{ w = 2.2, vTop = 2.42, frame = rgb(32, 72, 68), solidDoor = true, wOff = 0.04 }
	)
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
		{ text = "맑 은 누 리", color = INK, sy = 0.76, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -4.05, 1.48, 0.1, 0.48, 0.3, WHITE, {
		{ text = "CCTV\n작동중", color = rgb(28, 58, 118), sy = 0.74 },
	}, { lit = false })
	Dress.sign(F, h - 0.4, 1.65, 0.14, 0.44, 0.32, WHITE, {
		{ text = "입주자\n전용", color = rgb(186, 36, 40), sy = 0.72 },
	}, { lit = false })

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 2F/3F·최상단 짙은 차콜 수평 띠 + 우측 코너 랩 청색 계단탑(43C-RUd:71 & kH2ZYIn:132 실측!)
	for _, bv in { 6.55, 9.95 } do
		Dress.box(F, "DarkTrimBandF", 0, bv, 0.04, b.W + 0.08, 0.24, 0.08, blackGranite)
		Dress.box(L, "DarkTrimBandL", 0, bv, 0.04, b.D + 0.08, 0.24, 0.08, blackGranite)
	end
	win(
		R,
		-R.width / 2 + 1.05,
		6.9,
		1.7,
		6.2,
		{ frame = INK, glass = rgb(54, 114, 166), cols = 1, rows = 4, stain = false }
	)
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
		win(F, 0.2, lv, 2.55, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2 })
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

-- 20) 강남8길 47-13: 밝은 회색 2층 상가창고 + 마당을 덮는 파란 대형 철제 트러스 차양 + 얼룩 코너 담장 + 빨간 음료 자판기 2대
Gangnam8North["강남8길 47-13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local concrete: Dress.Look = { color = rgb(146, 146, 142), family = "painted_concrete" }
	local blueSteel: Dress.Look = { color = rgb(28, 98, 168), material = METAL }
	local steelGray: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
	local tileEave: Dress.Look = { color = rgb(104, 48, 44), material = Enum.Material.Slate }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, concrete)
	panelJoints(F, 0.8, TOP - 0.4, 1.5, 2.2, rgb(120, 120, 116), 0.008)
	-- 1층 중앙 유리 출입구 + 좌측 소형 가로창·갈색 보조문 + 우측 창고 양개문 + 빨간 음료 자판기 2대(PAIRS2/47-13 실측)
	win(
		F,
		-5.15,
		1.48,
		0.85,
		0.36,
		{ frame = WHITE, glass = rgb(164, 174, 178), cols = 2, stain = false }
	)
	doorTrim(F, -0.6, { w = 2.25, vTop = 2.42, frame = INK, solidDoor = true })
	Dress.box(F, "ServiceDoor", -3.95, 1.15, 0.08, 0.96, 2.25, 0.06, {
		color = rgb(104, 48, 44),
		material = METAL,
	})
	Dress.box(F, "CargoDoor", 2.95, 1.25, 0.08, 2.45, 2.38, 0.06, {
		color = rgb(206, 202, 192),
		material = METAL,
	})
	Dress.box(F, "CargoSeam", 2.95, 1.25, 0.12, 0.04, 2.36, 0.02, { color = INK })
	-- 무상표 빨간 음료 자판기 2대(PAIRS2/47-13 실측: 어두운 유리 진열창 + 음료 캔 선반, 무문구 흰판 제거!)
	for vi = 0, 1 do
		local vu = 4.95 + vi * 0.96
		Dress.box(F, "VendingBody", vu, 0.94, 0.42, 0.86, 1.84, 0.68, {
			color = rgb(168, 28, 32),
			material = METAL,
		}, true)
		Dress.box(F, "VendingGlass", vu, 1.22, 0.77, 0.68, 1.05, 0.02, {
			color = rgb(36, 40, 46),
			reflect = 0.22,
		})
		for row = 0, 2 do
			Dress.box(F, "DrinkShelf", vu, 0.92 + row * 0.3, 0.785, 0.62, 0.08, 0.015, {
				color = if row == 1 then rgb(196, 62, 52) else rgb(218, 222, 226),
			})
		end
		Dress.box(F, "VendingSlot", vu, 0.4, 0.77, 0.64, 0.22, 0.02, { color = INK })
	end
	-- 파란 테두리 대형 철제 트러스 차양(PAIRS2/47-13 실측: 2.95m 깊이 + 용접 사재 트러스 웹 + 접지 기둥 2개)
	Dress.box(F, "BlueCanopy", 0.8, 3.64, 1.48, b.W - 1.4, 0.28, 2.96, blueSteel)
	Dress.box(F, "TrussBeam", 0.8, 3.24, 2.82, b.W - 1.6, 0.1, 0.1, steelGray)
	do
		local tPieces: { BasePart } = {}
		local span = b.W - 1.8
		local nBay = 8
		local bw = span / nBay
		local dLen = math.sqrt(bw * bw + 0.32 * 0.32)
		local dAng = math.atan2(0.32, bw)
		for i = 0, nBay - 1 do
			local cx = -span * 0.5 + bw * (i + 0.5)
			local diag = Instance.new("Part")
			diag.Anchored = true
			diag.Size = V(dLen, 0.045, 0.045) * SPM
			diag.CFrame = CFrame.new(V(cx, 0, 0) * SPM)
				* CFrame.Angles(0, 0, if i % 2 == 0 then dAng else -dAng)
			diag.Parent = F.parent
			table.insert(tPieces, diag)
		end
		local tMesh, tCenter =
			Dress.weld(tPieces, "CanopyTrussWeb", { color = steelGray.color, material = METAL })
		tMesh.CanCollide = false
		tMesh.CFrame = F.cf * CFrame.new(V(0.8, 3.42, 2.82) * SPM) * tCenter
		tMesh.Parent = F.parent
	end
	for i = -2, 2 do
		Dress.box(F, "CanopyRib", 0.8 + i * 2.2, 3.44, 1.44, 0.08, 0.14, 2.85, steelGray)
	end
	for _, pu in { -4.4, 5.8 } do
		Dress.box(F, "CanopyPost", pu, 1.78, 2.82, 0.12, 3.64, 0.12, steelGray, true)
	end
	-- 1층 환기 루버 2개 + 2층 좌측 발코니 은색 난간(BalconyRail 이름 회피) + 좌측 얼룩 콘크리트 코너 담장(PAIRS2/47-13!)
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
	weldedRail(F, "GuardRail2FL", -5.8, 3.72, 0.14, 2.2, 0.95, 8, {
		color = rgb(196, 200, 204),
		material = METAL,
	}, false)
	Dress.box(F, "LowYardWall", -5.85, 0.60, 2.82, 2.75, 1.28, 0.24, {
		color = rgb(138, 138, 134),
		material = CONCRETE,
	}, true)
	Dress.box(F, "LowYardCap", -5.85, 1.26, 2.82, 2.84, 0.08, 0.30, {
		color = rgb(164, 164, 160),
		material = CONCRETE,
	})
	for _, su in { -6.6, -5.9, -5.1 } do
		local ws =
			Dress.box(F, "YardWallStain", su, 0.65, 2.95, 0.28, 0.96, 0.012, { color = STAIN_COL })
		ws.Transparency = 0.56
		ws.CastShadow = false
	end
	addPotPlant(F, -6.2, -0.02, 1.85, rgb(124, 118, 112), 0.24, 0.92, "azalea")
	addPotPlant(F, -5.2, -0.02, 1.75, rgb(124, 118, 112), 0.24, 0.78, "boxwood")
	-- 우측 골목 경계 낮은 콘크리트 블록 + 노란 측면 벽(0JBN7:235 실측!)
	Dress.box(F, "RightAlleyCurb", 5.65, 0.44, 2.48, 1.65, 0.92, 0.24, {
		color = rgb(156, 156, 152),
		material = CONCRETE,
	}, true)
	Dress.box(R, "YellowAlleyFace", -R.width / 2 - 1.4, 0.56, 0.14, 2.8, 1.16, 0.18, {
		color = rgb(224, 188, 52),
		family = "painted_concrete",
	}, true)
	-- 2층 전폭 밝은 백색 2단 띠창(하늘빛 반사유리, PAIRS2/47-13 실측!) + 상단 붉은 기와 처마띠 + 설비 + 47-13 번호판
	win(F, 0, 5.15, b.W - 1.2, 1.65, {
		frame = WHITE,
		glass = rgb(136, 158, 174),
		cols = 6,
		rows = 2,
	})
	Dress.box(F, "TopTileStrip", 0, TOP - 0.12, 0.18, b.W + 0.18, 0.34, 0.32, tileEave)
	addACUnit(L, 1.8, 2.1, 0.02)
	addDownpipe(F, h - 0.22, 0.1, TOP - 0.2, PIPE_GRAY, 0.02)
	addGasUtility(R, -1.8, 0.1, 4.8, 0.02)
	addCCTV(F, -2.4, 3.25, 0.14)
	addVentCap(F, -2.5, 2.6, 0.02)
	sideDetail({ L, R, B }, { 5.15 }, WHITE, GLASS_BLUE, rgb(134, 134, 130), TOP)
	addRoofGear(b, TOP, concrete, rgb(104, 48, 44), { noStair = true, tankU = 3.2 })
	Dress.sign(F, -4.78, 1.02, 2.96, 0.34, 0.30, rgb(28, 58, 104), {
		{ text = "47-13", color = WHITE, sy = 0.66, thick = 0.02 },
	}, { lit = false })
end

-- 21) 강남8길 60: 밝은 풀녹색 세로 골판(rgb 72,148,84) 단층 편의점 + 최상단 세로줄 3색 띠간판(상부 흰벽·물탱크 제거!) + 작은 창(doorAt=-2.5)
Gangnam8North["강남8길 60"] = function(model: Model)
	-- 북향 룸([-5.25,+5.25])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.5 배치
	local b, hasInt = openModel(model, { doorAt = -2.5 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 3.65
	local door = b.doorU or -2.5
	local greenWall: Dress.Look = { color = rgb(72, 148, 84), family = "metal_panel" }
	local concretePlinth: Dress.Look = { color = rgb(156, 156, 150), material = CONCRETE }

	if hasInt then
		prepareInterior(model, b, door, greenWall)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, greenWall)
	end
	-- PAIRS2/60 실측: 상부 흰 벽(3.4..4.2) 없음! 띠간판이 지붕 최상단(TOP=3.65), 하단 노출 콘크리트 기단
	Dress.box(F, "RoofCapFlat", 0, TOP - 0.12, -b.D / 2, b.W + 0.08, 0.24, b.D + 0.08, {
		color = rgb(138, 142, 146),
		material = CONCRETE,
	})
	Dress.box(R, "SideBlueTrim", 0, TOP - 0.06, 0.16, b.D + 0.24, 0.22, 0.28, {
		color = rgb(42, 108, 178),
		material = METAL,
	})
	Dress.wall(F, "Green1F", -h, h, 0, 3.4, 0.16, greenWall, {
		{ u0 = -4.55, u1 = -3.5, v0 = 0.92, v1 = 2.18 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = 0.25, u1 = 3.45, v0 = 0.92, v1 = 2.18 },
	})
	Dress.box(F, "BasePlinthL", -4.2, 0.12, 0.165, 1.9, 0.28, 0.03, concretePlinth)
	Dress.box(F, "BasePlinthR", 2.0, 0.12, 0.165, 6.4, 0.28, 0.03, concretePlinth)
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, greenWall)
	end
	-- 전고 세로 금속 골판 리브(1파트 Dress.weld Color3, 창문 개구부 제외하고 0.28..2.65m 전체!)
	do
		local rPieces: { BasePart } = {}
		local function addRib(uPos: number, v0: number, v1: number)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.024, v1 - v0, 0.018) * SPM
			p.Position = V(uPos, (v0 + v1) * 0.5, 0) * SPM
			p.Parent = F.parent
			table.insert(rPieces, p)
		end
		local u = -h + 0.22
		while u <= h - 0.2 do
			local inDoor = u > door - 1.0 and u < door + 1.0
			local inWinL = u > -4.6 and u < -3.45
			local inWinR = u > 0.2 and u < 3.5
			if not inDoor then
				if inWinL or inWinR then
					addRib(u, 0.28, 0.9)
					addRib(u, 2.2, 2.66)
				else
					addRib(u, 0.28, 2.66)
				end
			end
			u += 0.24
		end
		local rMesh, rCenter =
			Dress.weld(rPieces, "GreenWallRibs", { color = rgb(52, 118, 62), material = METAL })
		rMesh.CanCollide = false
		rMesh.CastShadow = false
		rMesh.CFrame = F.cf * CFrame.new(V(0, 0, 0.168) * SPM) * rCenter
		rMesh.Parent = F.parent
	end

	-- 1층 편의점 소형 창 + 은색 문틀 출입문 + 지붕 끝선 6분할 세로줄 3색 띠간판(세로줄 6개 → 1파트 Dress.weld 용접!)
	shopGlass(F, -4.55, -3.5, 0.92, 2.18, 1, WHITE, GLASS_BLUE, hasInt, 0.06)
	shopGlass(F, 0.25, 3.45, 0.92, 2.18, 2, WHITE, GLASS_BLUE, hasInt, 0.06)
	doorTrim(
		F,
		door,
		{ w = 1.78, vTop = 2.48, frame = rgb(208, 212, 216), shutter = false, wOff = 0.1 }
	)
	Dress.box(F, "FasciaWhite", 0, 3.16, 0.26, b.W + 0.2, 1.06, 0.36, { color = WHITE })
	Dress.box(
		F,
		"StripeOrange",
		0,
		3.52,
		0.45,
		b.W + 0.2,
		0.18,
		0.03,
		{ color = rgb(224, 114, 38) }
	)
	Dress.box(F, "StripeGreen", 0, 3.16, 0.45, b.W + 0.2, 0.26, 0.03, { color = rgb(24, 118, 66) })
	Dress.box(F, "StripeRed", 0, 2.8, 0.45, b.W + 0.2, 0.18, 0.03, { color = rgb(198, 36, 44) })
	do
		local cPieces: { BasePart } = {}
		for _, du in { -4.4, -2.5, -0.6, 1.2, 3.1, 4.9 } do
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(0.055, 1.08, 0.035) * SPM
			p.Position = V(du, 3.16, 0.47) * SPM
			p.Parent = F.parent
			table.insert(cPieces, p)
		end
		local cMesh, cCenter = Dress.weld(cPieces, "CanopyRibsV", { color = INK, material = METAL })
		cMesh.CanCollide = false
		cMesh.CFrame = F.cf * cCenter
		cMesh.Parent = F.parent
	end
	Dress.box(F, "FasciaCenterFrame", -2.5, 3.16, 0.46, 1.72, 1.12, 0.05, { color = INK })
	Dress.sign(F, -2.5, 3.16, 0.5, 1.6, 1.02, WHITE, {
		{ text = "24시\n편의점", color = rgb(24, 112, 66), sy = 0.74, thick = 0.025 },
	})
	-- 창문·벽면 실측 표지(좌측 창과 출입문 사이 60 번호판 + '담배' 표지 + 홍보 포스터 2종!)
	Dress.sign(F, -3.32, 1.44, 0.18, 0.4, 0.52, rgb(32, 74, 138), {
		{ text = "담배", color = WHITE, sy = 0.66, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 1.05, 1.55, 0.12, 1.24, 0.96, rgb(186, 218, 240), {
		{
			text = "24시 편의점\n음료 · 간식",
			color = rgb(28, 66, 118),
			sy = 0.68,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(F, 2.65, 1.55, 0.12, 1.24, 0.96, rgb(186, 218, 240), {
		{
			text = "도시락 · 커피\n생활용품",
			color = rgb(28, 66, 118),
			sy = 0.68,
			thick = 0.02,
		},
	}, { lit = false })
	-- 우측 납품 플라스틱 상자(h=5.25 안쪽) + 측면 실외기 + CCTV + 우수관 + 가스관
	Dress.box(F, "DeliveryCrate1", 4.75, 0.18, 0.48, 0.54, 0.38, 0.4, { color = rgb(44, 108, 186) })
	Dress.box(F, "DeliveryCrate2", 4.75, 0.55, 0.48, 0.54, 0.38, 0.4, { color = rgb(42, 132, 74) })
	addACUnit(L, 1.8, 1.15, 0.14)
	addDownpipe(F, -h + 0.2, 0.1, TOP - 0.1, WHITE, 0.16)
	addGasUtility(R, -1.8, 0.1, 3.2, 0.02)
	addCCTV(F, -4.75, 2.58, 0.18)
	addVentCap(F, 4.65, 2.45, 0.16)
	sideDetail({ L, R, B }, { 1.85 }, WHITE, GLASS_BLUE, rgb(52, 118, 62), TOP)
	Dress.plate(F, -3.32, "60")
end

return Gangnam8North
