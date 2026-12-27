--!strict
-- 강남10길 전 14동 (3·6·8·10·12·16·18·19-2·19-4·19-6·19-10·19-12·19-16·30번지, BACKLOG H6 + EXPERT_FACADE 고밀도 업그레이드).
-- 근거: 네이버 거리뷰 Level-L 고해상도 크롭 포함 (2026-12-27 열람)
--   BgtFirKXDE·8m3t5rmOXU·MuZ9GA9Akt·Hf5S0xzEKM·UPncLXyuHs·yPIWBvdxqa·bI90gj2PVj·fVeymkLwy0·
--   3TTuBb6NKY·CCUBIUZiw-·NGQkakviV6·aJTu22up66·JukwE9rc-Z·_Wmdu5uOOJ·m3gCqofJWQ·EkT_ZKUmf5·
--   DSeAYIdPqF·0CCCZkW-5W·4qNTgg-m0W·oEEe3m2me6·fBzW4nZ_PJ·Hd70A3Mk3n·5bNBb8zO_i·03Dm5tdi64.
-- 원칙:
--   - 실물 사진에 없는 상호는 절대 창작하지 않는다(미판독 = 빈 판).
--   - 전화번호·인물·차량번호·URL·상표 도안·구형 관목·Enum.Material.LeafyGrass/Glass 직접 사용은 0건.
--   - 비실내 주택 파트는 RoomShell 오작동 방지를 위해 "Body" 이름을 쓰지 않으며,
--     F2 빨래줄 오부착 방지를 위해 난간에 "BalconyRail" 이름을 쓰지 않는다.
--   - 식생은 모두 MeshTemplates.placeShrub(실사 PBR 1파트), 반복 난간·줄눈·셔터 살은 Dress.weld 로 합친다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local NEON = Enum.Material.Neon
local GLASS_BLUE = rgb(62, 118, 158)
local GLASS_DARK = rgb(44, 58, 66)
local GLASS_TEAL = rgb(54, 92, 102)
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
	skipFront: boolean?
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
		Dress.mass(b.front, "Ground1F", -h, h, 0, floorH, 0, b.D, look)
		return b, false, -h, h, doorTarget
	end
end

-- ── EXPERT_FACADE / 내곽-42급 정밀 건축 디테일 공용 헬퍼 ─────────────────────

-- 1) 석재·노출콘크리트·벽돌 줄눈 격자(Dress.weld 로 면당 1파트 용접!)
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
		if v + dv <= v1 + 0.08 then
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

-- 2) 용접 철제 난간·울타리·창살(1파트, F2 빨래줄 오부착 방지를 위해 난간 고유명만 사용)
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

-- 3) 내곽-42급 입체 창호(외틀 + 반사유리 + 가로/세로 멀리언 + 석재 창대석 + 창대 아래 빗물 얼룩 + 선택 인방)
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
	local sillC = o.sillCol or rgb(186, 184, 180)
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
	-- 창대석 아래 빗물·미세먼지 얼룩 띠(EXPERT_FACADE: stains under sills)
	local stain = Dress.box(
		f,
		"WinStain",
		u,
		v - h / 2 - 0.20,
		z - 0.025,
		w + 0.14,
		0.15,
		0.012,
		{ color = o.stainCol or rgb(96, 94, 90), material = Enum.Material.Concrete }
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

-- 4) 정밀 출입문 세트(문틀 + 문짝 + 유리창/패널 + 손잡이 + 푸시플레이트 + 도어클로저 + 문지방 + 현관 매트)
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
	-- 문틀 + 상단 도어클로저 + 하단 문지방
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

-- 5) 실외기 + 팬 그릴·허브 + 벽 브라켓 + 보온 배관 + 벽면 연결 호스(EXPERT_FACADE: AC on brackets with hoses)
local function acUnitAssembly(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	onBracket: boolean?
)
	local bodyLook: Dress.Look = { color = rgb(228, 230, 228), material = METAL }
	local grilleLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local pipeLook: Dress.Look =
		{ color = rgb(198, 198, 194), material = Enum.Material.SmoothPlastic }
	local hoseLook: Dress.Look = { color = rgb(58, 62, 68), material = Enum.Material.Rubber }
	local z = wOff + 0.17
	Dress.box(f, "ACUnit", u, vBase + 0.30, z, 0.78, 0.58, 0.32, bodyLook)
	Dress.box(f, "ACGrille", u - 0.12, vBase + 0.30, z + 0.165, 0.40, 0.40, 0.02, grilleLook)
	Dress.box(f, "ACFanHub", u - 0.12, vBase + 0.30, z + 0.178, 0.12, 0.12, 0.015, bodyLook)
	-- 보온 동배관 + 벽면 관통 슬리브 + 고무 드레인 호스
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

-- 6) 외벽 선홈통·도시가스 배관 + 가스계량기 + 통신 단자함(CableBox) + 배관 클램프
local function utilityStack(f: Dress.Face, u: number, v0: number, v1: number, wOff: number)
	local pvc: Dress.Look = { color = rgb(172, 176, 180), material = METAL }
	local gas: Dress.Look = { color = rgb(214, 192, 92), material = METAL }
	local boxLook: Dress.Look = { color = rgb(206, 208, 210), material = METAL }
	local z = wOff + 0.05
	local midV = (v0 + v1) * 0.5
	local len = math.max(1.0, v1 - v0)
	local dp = Dress.box(f, "Downspout", u, midV, z, 0.09, len, 0.09, pvc)
	dp.Shape = Enum.PartType.Cylinder
	dp.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "GasRiser", u + 0.18, math.min(v1 - 0.8, midV), z, 0.04, len * 0.85, 0.04, gas)
	Dress.box(f, "GasMeter", u + 0.22, v0 + 1.42, z + 0.05, 0.22, 0.28, 0.15, boxLook)
	Dress.box(f, "GasMeterDial", u + 0.22, v0 + 1.44, z + 0.13, 0.12, 0.08, 0.02, {
		color = rgb(44, 52, 58),
	})
	Dress.box(f, "CableBox", u - 0.24, v0 + 1.92, z + 0.04, 0.24, 0.30, 0.12, {
		color = rgb(222, 224, 220),
		material = METAL,
	})
	Dress.box(f, "CableConduit", u - 0.24, v0 + 2.45, z, 0.03, 0.80, 0.03, pvc)
	for _, cv in { v0 + 1.1, midV, v1 - 0.9 } do
		Dress.box(f, "PipeClamp", u, cv, z, 0.13, 0.04, 0.11, { color = INK, material = METAL })
	end
end

-- 7) 벽부 방범 CCTV 카메라(브라켓 + 화이트 바디 + 렌즈)
local function cctvCam(f: Dress.Face, u: number, v: number, wOff: number)
	local body: Dress.Look = { color = rgb(236, 238, 238), material = METAL }
	local dark: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "CCTVBase", u, v, wOff + 0.03, 0.10, 0.10, 0.05, body)
	Dress.box(f, "CCTVArm", u, v - 0.02, wOff + 0.11, 0.04, 0.04, 0.14, dark)
	Dress.box(f, "CCTVBody", u, v - 0.04, wOff + 0.22, 0.11, 0.10, 0.20, body)
	Dress.box(f, "CCTVLens", u, v - 0.05, wOff + 0.325, 0.07, 0.07, 0.02, dark)
end

-- 8) 벽부등(외등) — 어두운 브라켓 + 따뜻한 전구색 Neon
local function wallLantern(f: Dress.Face, u: number, v: number, wOff: number)
	local dark: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "LampArm", u, v + 0.06, wOff + 0.09, 0.06, 0.08, 0.16, dark)
	Dress.box(f, "LampHood", u, v + 0.12, wOff + 0.17, 0.18, 0.06, 0.18, dark)
	Dress.box(f, "LampGlow", u, v, wOff + 0.17, 0.12, 0.18, 0.12, {
		color = WARM_BULB,
		material = NEON,
	})
end

-- 9) 스테인리스 원형 배기구(환풍기 후드 + 벽면 플랜지)
local function exhaustVent(f: Dress.Face, u: number, v: number, wOff: number)
	local steel: Dress.Look = { color = rgb(192, 196, 200), material = METAL }
	Dress.box(f, "VentFlange", u, v, wOff + 0.015, 0.26, 0.26, 0.02, steel)
	local hood = Dress.box(f, "ExhaustVent", u, v, wOff + 0.05, 0.08, 0.20, 0.20, steel)
	hood.Shape = Enum.PartType.Cylinder
	hood.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
end

-- 10) 갈비뼈 프레임이 있는 차양 천막(EXPERT_FACADE: awning with ribs)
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

-- 11) 롤업 셔터 어셈블리(상단 셔터박스 + 좌우 가이드레일 + 용접 리브 셔터 + 하단 잠금바)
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
	-- 상단 돌출 롤러 셔터 하우징 박스
	Dress.box(f, "ShutterBox", u, v0 + sv + 0.16, wOff + 0.14, su + 0.20, 0.30, 0.28, boxLook, true)
	Dress.box(f, "ShutterBoxCap", u, v0 + sv + 0.32, wOff + 0.14, su + 0.24, 0.04, 0.32, trackLook)
	-- 좌우 수직 가이드 트랙 + 하단 T자 잠금바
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
		color = rgb(206, 210, 214),
		material = METAL,
	})
	if o.centerPier then
		Dress.box(f, "ShutterCenterPier", u, v0 + sv * 0.5, wOff + 0.09, 0.24, sv, 0.12, boxLook)
	end
	local ribPieces: { BasePart } = {}
	local nRibs = math.max(5, math.floor(sv / 0.38))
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
		Dress.box(f, "ShutterStripe", u, v0 + sv * 0.48, wOff + 0.095, su - 0.06, 0.12, 0.02, {
			color = rgb(228, 190, 44),
		})
	end
end

-- 12) 실사 PBR 화분 식생(화분 + 테두리 + MeshTemplates.placeShrub, 구형 관목 0건!)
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
		material = Enum.Material.Concrete,
	})
	Dress.box(f, "PotRim", u, vBase + ph - 0.02, wOff, pw + 0.05, 0.05, pw + 0.05, {
		color = potCol,
		material = Enum.Material.Concrete,
	})
	local plantCF = f.cf * CFrame.new(V(u, vBase + ph - 0.02, wOff) * SPM)
	local posM = plantCF.Position / SPM
	local look = plantCF.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = V(0.46 * scale, 0.56 * scale, 0.46 * scale),
		yawRad = math.atan2(-look.X, -look.Z) + u * 1.7,
		kind = kind or "pot_plant",
		color = tint or rgb(72, 118, 52),
		role = "LandmarkShrub",
		name = "PotShrub",
		canCollide = false,
		castShadow = false,
		sinkM = 0.02,
	})
end

-- 13) 간판 조명등(Gangnam6.luau 식 팔 + 램프)
local function signLampRow(
	f: Dress.Face,
	u0: number,
	u1: number,
	v: number,
	wOff: number,
	n: number
)
	local armLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local headLook: Dress.Look = { color = rgb(232, 234, 232), material = METAL }
	for i = 0, n - 1 do
		local lu = u0 + (u1 - u0) * (i + 0.5) / n
		Dress.box(f, "SignLampArm", lu, v, wOff + 0.24, 0.03, 0.03, 0.46, armLook)
		Dress.box(f, "SignLampHead", lu, v - 0.02, wOff + 0.48, 0.22, 0.07, 0.14, headLook)
	end
end

-- 14) 도로명주소 파란 건물번호판('강남10길 <num>')
local function addPlate(f: Dress.Face, u: number, v: number, num: string, wOff: number?)
	Dress.sign(f, u, v, wOff or 0.08, 0.42, 0.32, rgb(26, 64, 126), {
		{ text = "강남10길", color = WHITE, y = 0.24, sy = 0.26 },
		{ text = num, color = WHITE, y = 0.66, sy = 0.56, thick = 0.02 },
	}, { lit = false })
end

-- 15) 옥상 설비 풀세트: 파라펫 + 두겁돌 + 옥탑 계단실(문·차양·창) + 스테인리스 물탱크·가대 + 배기 파이프
local function addRoofFinish(
	b: Dress.Building,
	topY: number,
	wallLook: Dress.Look,
	capCol: Color3,
	hasWaterTank: boolean?
)
	Dress.parapet(b, topY, 0.52, wallLook, capCol)
	local capLook: Dress.Look = { color = capCol, material = METAL }
	local steel: Dress.Look = { color = rgb(188, 192, 198), material = METAL }
	-- 계단실 옥탑(StairHead) + 철제 옥상문 + 루버창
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
	-- 스테인리스 원통 물탱크 + 철제 4주 가대 + 환기 파이프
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

-- 16) 경사지붕 주택 설비(처마 빗물받이 + 스테인리스 굴뚝/배기관 + TV 안테나)
local function pitchedRoofGear(b: Dress.Building, eaveY: number, peakY: number)
	local gutter: Dress.Look = { color = rgb(78, 82, 88), material = METAL }
	local steel: Dress.Look = { color = rgb(186, 190, 196), material = METAL }
	Dress.box(b.front, "EaveGutterF", 0, eaveY - 0.04, 0.24, b.W + 0.36, 0.09, 0.10, gutter)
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
	-- 옥상 TV 안테나 마스트 + 수평 소자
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

-- ── 3층 화강석 다가구 빌라(강남10길 6·10·12: Section J PAIRS 실측 정밀 외장) ──
-- 참고: integ/scene1 d84a1fb 부터 granite_panel 이 600mm 줄눈을 자동 렌더링하므로
--       granite_panel 벽면에는 수동 panelJoints 를 올리지 않는다(이중 줄눈 방지).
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
		hasPlantRack: boolean?,
		hasSilverDuct: boolean?,
		centerCheckerStrip: boolean?,
	}
)
	local stone: Dress.Look = { color = rgb(148, 148, 152), family = "granite_panel" }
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
	addRoofFinish(b, TOP, stone, rgb(74, 76, 82), true)

	-- 수평 층간 석재 벨트(기초 걸레받이 + 1층 상부 두꺼운 진회/적갈 석재 띠 + 2~3층 몰딩 띠 + 4면 코니스)
	Dress.box(F, "BasePlinth", 0, 0.16, 0.04, b.W + 0.04, 0.32, 0.08, darkBelt)
	Dress.box(F, "Belt1FFascia", 0, 2.98, 0.05, b.W + 0.06, 0.56, 0.10, darkBelt)
	Dress.box(F, "Belt1F", 0, 3.38, 0.08, b.W + 0.12, 0.24, 0.16, darkBelt)
	Dress.box(F, "Belt2F", 0, 6.72, 0.04, b.W + 0.06, 0.18, 0.08, darkBelt)
	Dress.box(F, "BeltTop", 0, TOP - 0.14, 0.05, b.W + 0.08, 0.24, 0.10, darkBelt)
	for _, sf in { R, L, B } do
		Dress.box(sf, "SideBelt1F", 0, 3.38, 0.04, sf.width + 0.06, 0.26, 0.08, darkBelt)
		Dress.box(sf, "SideBeltTop", 0, TOP - 0.14, 0.04, sf.width + 0.06, 0.20, 0.08, darkBelt)
	end

	-- 1층 체커 화강석 패턴(10번지 중앙 4행×2열 체커 스트립 vs 6·12번지 1층 격자 체커)
	if cfg.centerCheckerStrip then
		for row = 0, 3 do
			for col = 0, 1 do
				if (row + col) % 2 == 0 then
					Dress.box(
						F,
						"CheckTile",
						-h + 3.05 + col * 0.88,
						0.58 + row * 0.60,
						0.025,
						0.84,
						0.58,
						0.05,
						checker
					)
				end
			end
		end
	else
		for row = 0, 2 do
			for col = 0, 3 do
				if (row + col) % 2 == 0 then
					Dress.box(
						F,
						"CheckTile",
						-h + 0.85 + col * 1.95,
						0.74 + row * 0.84,
						0.025,
						1.02,
						0.78,
						0.05,
						checker
					)
				end
			end
		end
	end
	richWindow(F, -h + 1.55, 1.82, 1.85, 1.38, WHITE, GLASS_DARK, {
		cols = 3,
		rows = 2,
		sillCol = rgb(78, 80, 86),
	})
	richWindow(F, -h + 5.15, 1.82, 1.45, 1.38, WHITE, GLASS_DARK, {
		cols = 2,
		rows = 2,
		sillCol = rgb(78, 80, 86),
	})

	-- 우측 계단실 수직 커튼월 통창 + 좌우 교차 석재 코너 퀘인(6·10·12 PAIRS 실측!)
	local stairU = h - 1.38
	Dress.box(F, "StairBayFrame", stairU, 6.75, 0.05, 2.12, 6.60, 0.12, darkBelt)
	Dress.box(F, "StairBayGlass", stairU, 6.75, 0.105, 1.72, 6.32, 0.03, {
		color = cfg.glassCol,
		reflect = 0.28,
	})
	Dress.box(F, "StairVertMullion", stairU, 6.75, 0.125, 0.07, 6.32, 0.05, {
		color = cfg.mullionCol,
		material = METAL,
	})
	for f = 0, 5 do
		Dress.box(F, "StairTransom", stairU, 3.65 + f * 1.24, 0.125, 1.78, 0.08, 0.05, {
			color = cfg.mullionCol,
			material = METAL,
		})
	end
	for q = 0, 5 do
		if q % 2 == 0 then
			Dress.box(
				F,
				"StairQuoinR",
				stairU + 1.14,
				3.92 + q * 1.04,
				0.04,
				0.40,
				0.58,
				0.08,
				checker
			)
		end
	end
	if cfg.hasSilverDuct then
		-- 6·12번지 1층 상단 은색 수평 환기덕트 배관(PAIRS 실측!)
		local duct = Dress.box(F, "LobbySilverDuct", -h + 5.2, 2.72, 0.14, 3.4, 0.18, 0.18, {
			color = rgb(196, 200, 206),
			material = METAL,
		})
		duct.Shape = Enum.PartType.Cylinder
	end

	-- 우측 빌라 로비 현관(포털 + 정밀 양개 유리문·푸시플레이트·손잡이·매트 + 인터폰 + 우편함 + CCTV + 현판 + 번호판)
	Dress.box(F, "LobbyPortalL", stairU - 1.04, 1.48, 0.10, 0.24, 2.96, 0.22, darkBelt, true)
	Dress.box(F, "LobbyPortalR", stairU + 1.04, 1.48, 0.10, 0.24, 2.96, 0.22, darkBelt, true)
	Dress.box(F, "LobbyHeader", stairU, 2.68, 0.11, 2.32, 0.56, 0.24, darkBelt, true)
	Dress.box(F, "LobbyCanopy", stairU, 2.98, 0.30, 2.42, 0.14, 0.62, darkBelt)
	Dress.box(F, "LobbyDownlight", stairU, 2.89, 0.36, 0.24, 0.04, 0.24, {
		color = WARM_BULB,
		material = NEON,
	})
	local doorBaseY = if cfg.hasSteps then 0.34 else 0.04
	richDoor(F, stairU, doorBaseY, 0.14, 1.76, 2.24, darkBelt, cfg.doorFrameCol, {
		glass = true,
		double = true,
		handleCol = cfg.doorFrameCol,
		matDepth = if cfg.hasSteps then 0.56 else 0.42,
	})
	if cfg.hasSteps then
		for st = 0, 2 do
			Dress.box(
				F,
				"LobbyStep",
				stairU,
				0.06 + st * 0.11,
				0.42 - st * 0.14,
				2.02,
				0.11,
				0.26,
				{ color = rgb(138, 136, 134), family = "granite_panel" }
			)
		end
	end
	if cfg.hasDoorPosters then
		Dress.sign(F, stairU - 0.34, doorBaseY + 1.05, 0.225, 0.54, 0.68, rgb(242, 238, 224), {
			{ text = "빌라 안내\n입주민 전용", color = INK, sy = 0.66 },
		}, { lit = false })
		Dress.sign(F, stairU + 0.34, doorBaseY + 1.15, 0.225, 0.42, 0.48, rgb(238, 214, 72), {
			{ text = "생활안내", color = INK, sy = 0.72 },
		}, { lit = false })
	end
	-- 로비 현판 + 파란 건물번호판 + 방범·주차 안내판 + 우편함 + 인터폰 + CCTV
	Dress.sign(F, stairU, 2.68, 0.24, 1.64, 0.36, rgb(34, 36, 40), {
		{ text = cfg.lobbyName, color = rgb(236, 218, 174), sy = 0.78, thick = 0.025 },
	}, { lit = true })
	addPlate(F, stairU + 0.96, 2.15, cfg.num, 0.23)
	Dress.sign(F, stairU - 1.04, 2.18, 0.23, 0.24, 0.32, rgb(228, 186, 44), {
		{ text = "CCTV\n작동중", color = INK, sy = 0.74 },
	}, { lit = false })
	Dress.box(F, "IntercomPad", stairU - 1.02, 1.38, 0.23, 0.16, 0.28, 0.05, {
		color = rgb(198, 202, 206),
		material = METAL,
	})
	Dress.box(F, "MailboxBank", stairU - 1.56, 1.32, 0.10, 0.66, 0.56, 0.16, {
		color = rgb(186, 190, 194),
		material = METAL,
	})
	cctvCam(F, stairU - 1.25, 2.95, 0.06)
	wallLantern(F, -h + 0.38, 2.75, 0.05)

	if cfg.hasHeaderAc then
		acUnitAssembly(F, stairU - 0.45, 3.12, 0.06, true)
	end
	if cfg.hasPlantRack then
		-- 10번지(오아시스) 로비 우측 화분 선반대(Hf5S0xzEKM:288 실측)
		local rackLook: Dress.Look = { color = rgb(146, 148, 152), material = METAL }
		Dress.box(F, "PlantRackTop", stairU + 1.20, 0.56, 0.52, 0.95, 0.04, 0.36, rackLook)
		Dress.box(F, "PlantRackMid", stairU + 1.20, 0.28, 0.52, 0.95, 0.04, 0.36, rackLook)
		for _, rx in { -0.44, 0.44 } do
			Dress.box(F, "PlantRackLeg", stairU + 1.20 + rx, 0.28, 0.52, 0.04, 0.56, 0.36, rackLook)
		end
		pottedPlant(F, stairU + 0.98, 0.58, 0.52, 0.58, rgb(172, 92, 66), "pot_plant")
		pottedPlant(
			F,
			stairU + 1.42,
			0.58,
			0.52,
			0.54,
			rgb(222, 220, 214),
			"azalea",
			rgb(206, 86, 114)
		)
	end

	-- 2~3층 정면 입체 창호 + 백색 추락방지 난간 + 원형 배기구
	for _, vy in { 5.2, 8.55 } do
		for _, ux in { -h + 1.55, -h + 4.75 } do
			richWindow(F, ux, vy, 1.58, 1.28, WHITE, GLASS_DARK, {
				cols = 2,
				sillCol = rgb(174, 176, 180),
				lintelCol = rgb(124, 126, 132),
			})
			weldedRail(F, "WindowGuard", ux, vy - 0.64, 0.15, 1.64, 0.50, 7, {
				color = rgb(232, 234, 236),
				material = METAL,
			})
		end
		richWindow(F, -h + 6.75, vy + 0.12, 0.66, 0.86, WHITE, GLASS_DARK, { cols = 1 })
		exhaustVent(F, -h + 3.22, vy + 0.35, 0.02)
	end

	-- 좌·우·배면 창호 + 외벽 배관·실외기·배기구·후면 보조출입문(빈 벽 0면!)
	for _, sideF in { R, L } do
		for _, vy in { 1.85, 5.2, 8.55 } do
			richWindow(sideF, -2.6, vy, 1.45, 1.18, WHITE, GLASS_DARK, { cols = 2 })
			richWindow(sideF, 2.6, vy, 1.45, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		end
		exhaustVent(sideF, 0, 5.45, 0.02)
	end
	utilityStack(F, -h + 0.22, 0.2, TOP - 0.3, 0.02)
	utilityStack(B, -h + 0.45, 0.2, TOP - 0.3, 0.02)
	richDoor(B, 0, 0.04, 0.05, 0.96, 2.08, { color = rgb(92, 96, 102), material = METAL }, INK)
	acUnitAssembly(B, -2.8, 0.12, 0.02, false)
	acUnitAssembly(B, 2.8, 0.12, 0.02, false)
	for _, vy in { 5.2, 8.55 } do
		richWindow(B, -1.8, vy, 1.5, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(B, 1.8, vy, 1.5, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(B, 0, vy + 0.32, 0.02)
	end
	-- 로비 좌·우 입구 화분 2개(실사 PBR 식생)
	pottedPlant(F, -h + 0.65, 0.0, 0.32, 0.95, rgb(166, 94, 68), "pot_plant")
	pottedPlant(F, stairU - 1.55, 0.0, 0.32, 0.85, rgb(212, 210, 204), "boxwood")
end

-- 1. 강남10길 6: 3층 회색 화강석 + 적갈색 체커 1층 + 은색 환기덕트 + '겔로스' 로비 (F=ESE)
-- 근거: PAIRS/Gangnam10__강남10길_6.jpg · BgtFirKXDE:267 · 8m3t5rmOXU:274
Gangnam10["강남10길 6"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "6",
		lobbyName = "겔로스",
		checkerCol = rgb(146, 100, 90),
		fasciaCol = rgb(54, 42, 42),
		mullionCol = rgb(52, 56, 62),
		doorFrameCol = rgb(192, 162, 74),
		glassCol = rgb(48, 78, 88),
		hasSilverDuct = true,
	})
end

-- 2. 강남10길 8: 2층 적갈벽돌 단독주택 + 곡면 단차 2층 테라스·철제 페르골라·녹색 차광 + 좌중심 박공 + 백색 기초석 (F=ESE)
-- 근거: PAIRS/Gangnam10__강남10길_8.jpg · MuZ9GA9Akt:298(Level-L crop)
Gangnam10["강남10길 8"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(138, 78, 66), family = "brick_red" }
	local trim: Dress.Look = { color = rgb(174, 166, 154), family = "painted_concrete" }
	local slate: Dress.Look = { color = rgb(74, 72, 76), family = "slate_stone" }
	local iron: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local b = openGround(model, -2.8, 3.4, brick, V(0.93, 0, 0.38))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2

	Dress.mass(F, "Upper2F", -h, h, 3.4, 6.8, 0.8, b.D, brick)
	panelJoints(F, 0.5, 3.1, 0.65, 2.2, rgb(104, 58, 48), 0.008)
	for _, sf in { L, R, B } do
		panelJoints(sf, 0.6, 6.4, 0.85, 2.4, rgb(104, 58, 48), 0.008)
	end
	-- 백색 도장 기초 plinth(PAIRS 실측!) + 2층 돌출 테라스(중앙·우측 부드러운 돌출 베이 2단)
	Dress.box(F, "BaseStone", 0, 0.22, 0.04, b.W + 0.08, 0.44, 0.10, {
		color = rgb(224, 224, 220),
		family = "painted_concrete",
	})
	Dress.box(F, "TerraceSlab", 0, 3.42, 0.28, b.W + 0.16, 0.14, 0.94, trim)
	Dress.box(F, "TerraceParapet", 0, 4.00, 0.58, b.W + 0.10, 0.96, 0.24, brick)
	-- PAIRS 실측: 중앙·우측 2층 벽돌 테라스 돌출 베이
	Dress.box(F, "TerraceBayMid", 0.15, 4.00, 0.72, 3.65, 0.96, 0.18, brick)
	Dress.box(F, "TerraceBayR", 3.85, 4.00, 0.72, 2.55, 0.96, 0.18, brick)
	Dress.box(F, "TerraceWhiteBand", 0, 3.74, 0.74, b.W + 0.12, 0.10, 0.18, trim)
	Dress.box(F, "TerraceCap", 0, 4.54, 0.62, b.W + 0.22, 0.09, 0.42, trim)
	for _, px in { -h + 0.18, -1.8, 1.95, h - 0.18 } do
		Dress.box(F, "TerracePilaster", px, 4.00, 0.68, 0.32, 1.02, 0.22, brick)
	end

	-- 2층 철제 페르골라(용접 1파트) + 반투명 녹색 차광 캐노피(MuZ9GA9Akt:298 실측)
	local pPieces: { BasePart } = {}
	for _, px in { -h + 0.35, -1.8, 1.8, h - 0.35 } do
		table.insert(pPieces, Dress.box(F, "PergPost", px, 5.48, 0.58, 0.08, 1.88, 0.08, iron))
	end
	table.insert(pPieces, Dress.box(F, "PergBeamF", 0, 6.42, 0.58, b.W + 0.2, 0.09, 0.09, iron))
	for i = 0, 6 do
		local ux = -h + 0.3 + (b.W - 0.6) * i / 6
		table.insert(pPieces, Dress.box(F, "PergRafter", ux, 6.44, -0.35, 0.06, 0.07, 2.05, iron))
	end
	local perg = Dress.weld(pPieces, "RoofPergola", iron)
	perg.CanCollide = false
	perg.Parent = F.parent
	local shade = Dress.box(F, "PergolaCanopy", 1.8, 6.48, -0.22, b.W * 0.58, 0.04, 1.85, {
		color = rgb(36, 86, 56),
		material = Enum.Material.SmoothPlastic,
	})
	shade.Transparency = 0.28
	shade.CastShadow = false

	-- 지붕 박공(PAIRS 실측: 좌중심 u=-1.6 의 아담한 5.4m 박공 + 용마루·환기창·굴뚝·안테나)
	local roofF: Dress.Face = {
		cf = F.cf * CFrame.new(V(-1.6, 0, -0.8) * SPM),
		width = 5.4,
		parent = F.parent,
	}
	Dress.gable(roofF, "GableF", 6.8, 5.4, 1.68, 0.24, brick)
	Dress.pitched(roofF, 5.4, b.D - 0.8, 6.8, 1.68, 0.26, slate)
	Dress.box(roofF, "RidgeCap", 0, 8.52, -(b.D - 0.8) / 2, 0.24, 0.12, b.D - 0.3, slate)
	Dress.box(roofF, "GableVent", 0, 7.55, 0.04, 0.65, 0.36, 0.08, {
		color = WHITE,
		material = METAL,
	})
	pitchedRoofGear(b, 6.8, 8.52)

	-- 1층: 좌 소형창 + 중앙 3칸 거실 베이창 + 우측 현관문(richDoor)·우편함·외등 + 2층 테라스 창 2개
	richWindow(
		F,
		-3.5,
		1.75,
		1.55,
		1.32,
		WHITE,
		GLASS_DARK,
		{ cols = 2, sillCol = rgb(206, 200, 192) }
	)
	richWindow(F, 0.0, 1.75, 2.85, 1.48, WHITE, GLASS_DARK, {
		cols = 3,
		rows = 2,
		sillCol = rgb(206, 200, 192),
	})
	richWindow(
		F,
		3.6,
		1.75,
		1.55,
		1.32,
		WHITE,
		GLASS_DARK,
		{ cols = 2, sillCol = rgb(206, 200, 192) }
	)
	richDoor(
		F,
		-1.9,
		0.08,
		0.05,
		1.02,
		2.16,
		{ color = rgb(98, 62, 42), material = WOOD },
		WHITE,
		{ handleCol = rgb(212, 192, 118) }
	)
	Dress.box(F, "HouseMailbox", -1.25, 1.42, 0.09, 0.24, 0.32, 0.12, {
		color = rgb(198, 46, 42),
		material = METAL,
	})
	wallLantern(F, -1.15, 2.28, 0.04)
	wallLantern(F, 2.35, 2.28, 0.04)
	richWindow(F, -1.8, 5.22, 2.15, 1.38, WHITE, GLASS_DARK, { cols = 2, wOff = -0.76 })
	richWindow(F, 2.1, 5.22, 1.95, 1.38, WHITE, GLASS_DARK, { cols = 2, wOff = -0.76 })
	utilityStack(F, h - 0.35, 0.2, 6.5, 0.02)
	acUnitAssembly(F, -h + 1.05, 0.15, 0.05, false)
	addPlate(F, h - 0.65, 2.38, "8", 0.08)

	-- 정면 화단 앞 실사 PBR 철쭉·회양목 화분 3개 + 정원 목재 벤치(MuZ9GA9Akt:298 실측)
	pottedPlant(F, -3.2, 0.0, 0.42, 1.05, rgb(156, 86, 62), "azalea", rgb(204, 72, 104))
	pottedPlant(F, 1.6, 0.0, 0.42, 1.10, rgb(146, 142, 136), "boxwood", rgb(64, 114, 48))
	pottedPlant(F, 4.4, 0.0, 0.42, 0.95, rgb(156, 86, 62), "pot_plant")
	local benchWood: Dress.Look = { color = rgb(148, 108, 72), material = WOOD }
	Dress.box(F, "GardenBenchSeat", 0.0, 0.42, 0.56, 1.32, 0.06, 0.38, benchWood)
	for _, bx in { -0.54, 0.54 } do
		Dress.box(F, "GardenBenchLeg", bx, 0.21, 0.56, 0.06, 0.42, 0.34, iron)
	end

	for _, sf in { L, R, B } do
		richWindow(sf, -2.2, 5.2, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 2.2, 5.2, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 1.75, 1.65, 1.22, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 3.2, 2.55, 0.02)
	end
	utilityStack(B, -h + 0.55, 0.2, 6.4, 0.02)
	acUnitAssembly(B, 2.4, 0.15, 0.04, false)
end

-- 3. 강남10길 3: 1층/2층 청회색 수평 랩사이딩 배터리 전문 작업장 'Delkor 델코배터리 / 정진델코'(전화번호 제외).
-- 근거: PAIRS/Gangnam10__강남10길_3.jpg · 8m3t5rmOXU:100(Level-L crop) · NGQkakviV6:45
Gangnam10["강남10길 3"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(166, 176, 192), family = "metal_panel" }
	local charcoal: Dress.Look = { color = rgb(40, 44, 50), family = "metal_panel" }
	local orange = rgb(232, 128, 32)
	local shutter: Dress.Look = { color = rgb(142, 146, 152), family = "metal_panel" }
	local tarpLook: Dress.Look = { color = rgb(62, 68, 76), material = Enum.Material.Fabric }
	local b = openGround(model, 0, 5.2, siding, V(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local hl = L.width / 2

	-- 용접 수평 청회색 랩사이딩 리브(PAIRS 실측: 조밀한 수평 패널 줄눈 0.26m 간격!) + 지붕 처마·환기팬
	for _, sf in { L, F, R, B } do
		panelJoints(sf, 0.3, 5.0, 0.26, 8.5, rgb(126, 134, 148), 0.008)
	end
	Dress.box(F, "RoofOverhang", 0, 5.30, -b.D / 2, b.W + 0.55, 0.22, b.D + 0.55, charcoal, true)
	Dress.box(F, "RoofTrimCap", 0, 5.44, -b.D / 2, b.W + 0.62, 0.08, b.D + 0.62, {
		color = rgb(92, 96, 104),
		material = METAL,
	})
	for _, rz in { -3.2, -9.8 } do
		local rv = Dress.box(F, "RoofTurbine", 0, 5.64, rz, 0.42, 0.62, 0.62, {
			color = rgb(196, 200, 206),
			material = METAL,
		})
		rv.Shape = Enum.PartType.Cylinder
		rv.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 서측 강남10길 정면(L=WNW, 폭 13.4m): 주황 'Delkor' + 차콜 '델코배터리 / 정진델코'(전화번호 제외) + 프레임 + 간판등 4개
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
		{ text = "델코배터리", color = WHITE, y = 0.40, sy = 0.58, thick = 0.03 },
		{ text = "정진델코", color = rgb(206, 210, 214), y = 0.80, sy = 0.22 },
	}, { lit = true })
	signLampRow(L, -hl + 0.6, hl - 0.6, 4.94, 0.16, 4)

	-- 작업장 상단 회색 차양 캐노피 + 양단 철제 지주 + 좌측 셔터 어셈블리 + 중앙 주름 천막 커튼 + 우측 파란 리브 차양·사무실 문
	Dress.box(L, "WorkCanopy", -0.5, 3.36, 0.44, L.width - 1.1, 0.18, 0.88, charcoal)
	Dress.box(L, "CanopyFascia", -0.5, 3.24, 0.86, L.width - 1.1, 0.14, 0.05, shutter)
	for _, pu in { -hl + 0.22, hl - 1.18 } do
		Dress.box(L, "CanopyPost", pu, 1.65, 0.78, 0.12, 3.30, 0.12, charcoal, true)
	end
	shutterAssembly(L, -hl + 2.35, 0.04, 0.04, 3.65, 2.92, shutter, charcoal)
	-- 중앙 드레이프 차콜 비닐 커튼(상단 레일 + 물결 주름 1파트 용접)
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
	-- 우측 파란 리브 차양 + 사무실 출입문(richDoor)·창 + CCTV + 번호판 3 + 배터리 작업 박스 적재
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
	Dress.box(L, "WorkCrate1", hl - 0.78, 0.26, 0.52, 0.58, 0.50, 0.42, {
		color = rgb(44, 96, 158),
		material = Enum.Material.SmoothPlastic,
	})
	Dress.box(L, "WorkCrate2", hl - 1.46, 0.22, 0.50, 0.52, 0.42, 0.40, {
		color = rgb(52, 118, 72),
		material = Enum.Material.SmoothPlastic,
	})
	Dress.box(L, "WorkCrateTop", hl - 0.78, 0.68, 0.52, 0.50, 0.34, 0.38, {
		color = rgb(38, 42, 48),
		material = Enum.Material.SmoothPlastic,
	})

	-- 남서측 강남11길 면(F=SSW, PAIRS/Gangnam10__강남10길_3.jpg 실측): 2층 창 2개 + 1층 대형 3칸 창·우측 소형 창 + 백색 PVC 배수관·실외기 + 옹벽 화단
	Dress.box(F, "SouthRetainBase", 0, 0.28, 0.14, b.W + 0.12, 0.56, 0.28, {
		color = rgb(156, 154, 150),
		family = "concrete_warm",
	}, true)
	richWindow(F, -0.35, 1.62, 2.95, 1.55, WHITE, GLASS_TEAL, {
		cols = 3,
		sillCol = rgb(164, 168, 174),
	})
	richWindow(F, 3.25, 1.98, 0.72, 0.62, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, -1.25, 3.92, 2.45, 1.25, WHITE, GLASS_TEAL, { cols = 2 })
	richWindow(F, 2.05, 3.92, 1.15, 0.62, WHITE, GLASS_DARK, { cols = 2 })
	-- 좌측 백색 PVC 경사 배수관(PAIRS 좌하단 실측!)
	local elbow = Dress.box(F, "WhiteDrainRun", -b.W / 2 + 0.15, 0.72, 0.48, 0.11, 0.11, 1.25, {
		color = rgb(232, 234, 236),
		material = Enum.Material.SmoothPlastic,
	})
	elbow.CFrame *= CFrame.Angles(math.rad(-28), 0, 0)
	exhaustVent(F, 2.65, 2.45, 0.04)
	acUnitAssembly(F, -b.W / 2 + 0.72, 0.56, 0.08, false)
	utilityStack(F, b.W / 2 - 0.45, 0.56, 4.95, 0.04)
	pottedPlant(F, 0.3, 0.56, 0.36, 1.15, rgb(124, 118, 110), "boxwood")
	pottedPlant(F, 1.8, 0.56, 0.36, 1.05, rgb(124, 118, 110), "pine_dwarf")

	-- 동·북면(R·B) 창호 + 보조출입문 + 배관·배기구
	richWindow(B, -1.4, 1.85, 2.0, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(B, 1.6, 3.85, 1.8, 1.15, WHITE, GLASS_DARK, { cols = 2 })
	exhaustVent(B, 2.4, 2.2, 0.03)
	richWindow(R, -3.0, 1.85, 2.2, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(R, 3.0, 1.85, 2.2, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	richDoor(R, 0, 0.04, 0.05, 1.02, 2.12, charcoal, WHITE)
	utilityStack(R, -hl + 0.55, 0.2, 4.95, 0.03)
end

-- 4. 강남10길 10: 3층 회색 화강석 + 중앙 4행×2열 차콜 체커 1층 + 금색 멀리언 블루 계단실 + '오아시스' + 화분 선반대 (F=ESE)
-- 근거: PAIRS/Gangnam10__강남10길_10.jpg · Hf5S0xzEKM:288(Level-L crop)
Gangnam10["강남10길 10"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "10",
		lobbyName = "오아시스",
		checkerCol = rgb(54, 56, 62),
		fasciaCol = rgb(46, 44, 46),
		mullionCol = rgb(206, 174, 78),
		doorFrameCol = rgb(198, 168, 72),
		glassCol = GLASS_BLUE,
		hasPlantRack = true,
		centerCheckerStrip = true,
	})
end

-- 5. 강남10길 12: 3층 회색 화강석 + 차콜 체커 1층 + 은색 환기덕트 + 금색 멀리언 계단실 + 상단 실외기 + '에이스' (F=ESE)
-- 근거: PAIRS/Gangnam10__강남10길_12.jpg · UPncLXyuHs:277(Level-L crop)
Gangnam10["강남10길 12"] = function(model: Model)
	buildGraniteVilla3F(model, {
		num = "12",
		lobbyName = "에이스",
		checkerCol = rgb(58, 60, 66),
		fasciaCol = rgb(46, 44, 46),
		mullionCol = rgb(206, 174, 78),
		doorFrameCol = rgb(198, 168, 72),
		glassCol = rgb(124, 152, 164),
		hasHeaderAc = true,
		hasDoorPosters = true,
		hasSteps = true,
		hasSilverDuct = true,
	})
end

-- 6. 강남10길 16: 2층 노출콘크리트 카페 '카페, 맛있는식탁' (F=ESE, ShopFloor 실내 100% 보존!)
-- 근거: bI90gj2PVj:306(Level-L crop) · yPIWBvdxqa:267
Gangnam10["강남10길 16"] = function(model: Model)
	local conc: Dress.Look = { color = rgb(210, 212, 208), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(72, 74, 80), family = "slate_stone" }
	local darkMetal: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.4, conc, V(0.93, 0, 0.36), true)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local TOP = 7.0

	-- 1층 정면(F=ESE): 좌측 6칸 카페 통유리 + 현무암 기단 + 카페 출입문(door ≈ 3.2, 보행 완전 개방!) + 우측 별도 주택 로비 입구
	if hasShop then
		local g0 = math.max(-h + 0.45, r0 + 0.25)
		local g1 = math.min(door - 1.05, r1 - 0.25)
		local holes: { Dress.Hole } = {}
		if g1 - g0 > 0.4 then
			table.insert(holes, { u0 = g0, u1 = g1, v0 = 0.32, v1 = 2.68 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.68 })
		Dress.wall(F, "CafeFront1F", r0, r1, 0, 3.4, 0.14, conc, holes)
		addFrontColliders(F, r0, r1, door, 2.68, conc)
		if g1 - g0 > 0.4 then
			Dress.pane(F, (g0 + g1) / 2, 1.50, g1 - g0, 2.34, GLASS_DARK, 0.38)
			Dress.box(
				F,
				"CafePlinth",
				(g0 + g1) / 2,
				0.16,
				0.18,
				g1 - g0 + 0.12,
				0.32,
				0.14,
				plinth,
				true
			)
			for i = 0, 5 do
				Dress.box(
					F,
					"CafeMullion",
					g0 + (g1 - g0) * i / 5,
					1.50,
					0.16,
					0.055,
					2.38,
					0.06,
					darkMetal
				)
			end
			Dress.box(F, "CafeTransom", (g0 + g1) / 2, 2.30, 0.16, g1 - g0, 0.055, 0.06, darkMetal)
			-- 카페 유리 상단 따뜻한 내부 펜던트 포인트 조명 4등(bI90gj2PVj:306 실측!)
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
		richWindow(F, -1.1, 1.50, b.W * 0.62, 2.34, INK, GLASS_DARK, { cols = 5 })
		richWindow(F, h - 1.75, 1.35, 1.75, 2.40, INK, GLASS_DARK, { cols = 2 })
		Dress.box(F, "CafePlinth", -1.1, 0.16, 0.08, b.W * 0.62, 0.32, 0.16, plinth, true)
	end

	-- 카페 출입문 진입 화강석 계단 4단(CanCollide=false 보행 무저항) + 현관 매트 + 양옆 블랙 난간 + 문틀 장식
	for st = 0, 3 do
		Dress.box(
			F,
			"CafeEntryStep",
			door,
			0.03 + st * 0.04,
			0.88 - st * 0.22,
			2.12,
			0.05,
			0.24,
			plinth
		)
	end
	Dress.box(F, "CafeDoorMat", door, 0.18, 0.24, 1.10, 0.02, 0.54, {
		color = rgb(52, 54, 58),
		material = Enum.Material.Fabric,
	})
	weldedRail(F, "StairHandrailL", door - 1.15, 0.10, 0.48, 0.08, 0.88, 3, darkMetal)
	weldedRail(F, "StairHandrailR", door + 1.15, 0.10, 0.48, 0.08, 0.88, 3, darkMetal)

	-- 사진 우측 별도 주택/계단실 현관(PAIRS/Gangnam10__강남10길_16.jpg 우측 끝 실측: 4단 계단 + 난간 + 콘크리트 차양 + 안내문)
	if h - (door + 1.05) >= 1.05 then
		local lobU = h - 0.68
		Dress.box(F, "SideLobbyCanopy", lobU, 2.74, 0.30, 1.32, 0.14, 0.56, conc)
		richDoor(F, lobU, 0.18, 0.15, 0.96, 2.18, darkMetal, INK, {
			glass = true,
			noMat = true,
		})
		for st = 0, 3 do
			Dress.box(
				F,
				"SideLobbyStep",
				lobU,
				0.03 + st * 0.04,
				0.88 - st * 0.22,
				1.24,
				0.05,
				0.24,
				plinth
			)
		end
		weldedRail(F, "SideLobbyRail", lobU + 0.62, 0.10, 0.48, 0.08, 0.86, 3, darkMetal)
		Dress.sign(F, lobU, 1.12, 0.225, 0.34, 0.52, rgb(240, 240, 236), {
			{ text = "입주민\n안내", color = INK, sy = 0.66 },
		}, { lit = false })
	end
	-- PAIRS 실측: 카페 우측 출입문 유리 옆 빨간 소형 스티커(상호/로고 없음)
	Dress.box(F, "CafeRedSticker", door - 1.12, 1.98, 0.19, 0.14, 0.22, 0.02, {
		color = rgb(194, 44, 48),
	})

	-- 2층 노출콘크리트 본체 + 용접 거푸집 패널 줄눈 + 입체 문자 '카페, 맛있는식탁' + 스포트등 3개 + 옥상 설비
	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, conc)
	panelJoints(F, 3.6, TOP - 0.2, 1.15, 1.85, rgb(166, 168, 164), 0.008)
	for _, sf in { R, L, B } do
		panelJoints(sf, 1.2, TOP - 0.2, 1.15, 2.2, rgb(166, 168, 164), 0.008)
	end
	addRoofFinish(b, TOP, conc, rgb(48, 50, 56), true)
	Dress.box(F, "Belt2F", 0, 3.22, 0.12, b.W + 0.08, 0.14, 0.24, conc)
	Dress.sign(F, -0.45, 3.74, 0.12, 5.1, 0.78, nil, {
		{ text = "카페, 맛있는식탁", color = rgb(40, 42, 46), sy = 0.84, thick = 0.03 },
	}, { lit = true })
	signLampRow(F, -2.8, 1.9, 4.22, 0.04, 3)
	-- 사진 실측 표지: 파란 번호판 16(문 우측 콘크리트 기둥), 문 옆 소형 OPEN 스티커, 외등, CCTV
	addPlate(F, door + 1.14, 2.22, "16", if hasShop then 0.21 else 0.09)
	Dress.sign(F, door - 1.18, 1.72, 0.20, 0.36, 0.26, WHITE, {
		{ text = "OPEN", color = rgb(42, 86, 62), sy = 0.74 },
	}, { lit = false })
	cctvCam(F, -h + 0.55, 2.98, 0.16)
	wallLantern(F, -h + 0.35, 2.72, 0.14)
	wallLantern(F, door + 1.22, 2.72, 0.14)

	-- 2층 좌측 개방 테라스(오목 리세스 + 슬라이딩 유리문 + 장식 난간 + 외등) + 중앙 3칸 창 + 우측 계단실 창 + 옥상 파이프 난간
	Dress.box(F, "TerraceRecess", -h + 1.88, 5.32, 0.03, 2.92, 2.38, 0.06, {
		color = rgb(134, 138, 144),
	})
	richWindow(F, -h + 1.88, 5.45, 2.25, 1.95, INK, GLASS_DARK, { cols = 2, wOff = 0.05 })
	weldedRail(F, "TerraceRail", -h + 1.88, 4.18, 0.12, 2.92, 0.94, 12, darkMetal)
	wallLantern(F, -h + 0.65, 5.95, 0.04)
	richWindow(F, -0.1, 5.38, 3.05, 1.88, INK, GLASS_DARK, {
		cols = 3,
		sillCol = rgb(164, 166, 168),
	})
	weldedRail(F, "CenterGuard", -0.1, 4.46, 0.15, 3.05, 0.62, 10, darkMetal)
	richWindow(F, h - 1.52, 5.82, 1.65, 1.42, INK, GLASS_DARK, { cols = 3, rows = 2 })
	weldedRail(F, "RoofRail", -0.6, TOP + 0.52, 0.08, 4.8, 0.92, 12, darkMetal, true)

	-- 화분 2개(문 구간 완전 이격) + 배관·실외기·배기구 + 좌·우·배면 창호
	pottedPlant(F, -h + 0.55, 0.0, 0.36, 0.95, rgb(164, 96, 68), "azalea", rgb(208, 78, 102))
	pottedPlant(F, door - 1.55, 0.0, 0.36, 0.90, rgb(92, 96, 102), "pot_plant")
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

-- 7. 강남10길 18: 1층 수평 연회색 랩사이딩 + 크림·황토 미장 + 진적갈 처마 저경사 박공 + 쌍실외기 (F=ESE, L=SSW)
-- 근거: fVeymkLwy0:296 · bI90gj2PVj:260 · 3TTuBb6NKY:20
Gangnam10["강남10길 18"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(196, 200, 206), family = "painted_concrete" }
	local cream: Dress.Look = { color = rgb(218, 210, 184), family = "dryvit" }
	local ochre: Dress.Look = { color = rgb(206, 182, 132), family = "dryvit" }
	local roofCol: Dress.Look = { color = rgb(116, 46, 42), family = "roof_metal" }
	local trimDark: Dress.Look = { color = rgb(62, 66, 72), material = METAL }
	local b = openGround(model, -2.5, 3.5, siding, V(0.94, 0, 0.34))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2

	-- 동측 도로면(F=ESE): 좌 크림·황토 투톤 + 우 돌출 수평 랩사이딩 리브(1파트 용접) + 쌍실외기 + 배전함
	Dress.box(F, "BaseCurbF", 0, 0.14, 0.04, b.W + 0.06, 0.28, 0.08, {
		color = rgb(148, 146, 142),
		family = "concrete_warm",
	})
	Dress.box(F, "WingCream", -h + 2.25, 2.38, 0.03, 4.3, 1.56, 0.06, cream)
	Dress.box(F, "WingOchre", -h + 2.25, 0.88, 0.03, 4.3, 1.48, 0.06, ochre)
	Dress.box(F, "WingDivider", -h + 2.25, 1.62, 0.065, 4.3, 0.07, 0.03, {
		color = rgb(164, 154, 128),
		family = "concrete_warm",
	})
	-- 우측 회색 랩사이딩 수평 리브 1파트 용접
	local lapPieces: { BasePart } = {}
	for i = 0, 10 do
		table.insert(
			lapPieces,
			Dress.box(F, "Lap", 2.05, 0.38 + i * 0.28, 0.05, 6.4, 0.04, 0.04, {
				color = rgb(166, 172, 180),
				material = METAL,
			})
		)
	end
	local laps = Dress.weld(lapPieces, "LapSidingRibs", { color = rgb(166, 172, 180) })
	laps.CanCollide = false
	laps.Parent = F.parent
	richWindow(F, 1.75, 1.88, 2.30, 1.32, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(164, 168, 172),
		wOff = 0.06,
	})
	richWindow(F, -h + 2.15, 1.88, 1.35, 1.18, WHITE, GLASS_DARK, { cols = 2, wOff = 0.06 })
	acUnitAssembly(F, h - 0.88, 0.12, 0.06, false)
	acUnitAssembly(F, h - 1.92, 0.12, 0.06, false)
	Dress.box(F, "ElecBoxF", -0.15, 2.75, 0.08, 0.34, 0.42, 0.14, {
		color = rgb(212, 214, 216),
		material = METAL,
	})
	exhaustVent(F, 3.65, 2.78, 0.05)
	wallLantern(F, -0.55, 2.52, 0.04)

	-- 남서측 골목면(L=SSW): 크림·황토 투톤 + 출입문(richDoor) + 리브 차양 + 배관 + 번지판 18 + 화분 2개
	Dress.box(L, "SouthCream", 0, 2.38, 0.025, L.width - 0.3, 1.56, 0.05, cream)
	Dress.box(L, "SouthOchre", 0, 0.88, 0.025, L.width - 0.3, 1.48, 0.05, ochre)
	Dress.box(L, "SouthDivider", 0, 1.62, 0.055, L.width - 0.3, 0.06, 0.025, {
		color = rgb(164, 154, 128),
		family = "concrete_warm",
	})
	richDoor(L, -2.2, 0.06, 0.06, 1.02, 2.12, { color = rgb(102, 74, 52), material = WOOD }, WHITE)
	ribbedAwning(L, -2.2, 2.52, 1.65, 0.48, 0.24, rgb(78, 84, 92))
	wallLantern(L, -1.42, 2.25, 0.06)
	richWindow(L, 2.0, 1.85, 2.05, 1.25, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	richWindow(L, 5.2, 1.85, 1.55, 1.15, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	utilityStack(L, -L.width / 2 + 0.45, 0.2, 3.3, 0.04)
	addPlate(L, L.width / 2 - 0.65, 1.72, "18", 0.09)
	pottedPlant(L, -0.75, 0.0, 0.34, 0.90, rgb(164, 94, 68), "pot_plant")
	pottedPlant(L, 0.15, 0.0, 0.34, 0.85, rgb(138, 140, 136), "boxwood")

	-- 저경사 박공지붕 + 진적갈 처마 띠 + 용마루 덮개 + 박공 환기구 + 처마 물받이·굴뚝·안테나
	Dress.gable(F, "GableE", 3.5, b.W, 1.48, 0.24, siding)
	Dress.gable(B, "GableW", 3.5, b.W, 1.48, 0.24, siding)
	Dress.pitched(F, b.W, b.D, 3.5, 1.52, 0.26, roofCol)
	Dress.box(F, "RidgeCap", 0, 5.08, -b.D / 2, 0.22, 0.12, b.D + 0.52, trimDark)
	Dress.box(F, "GableLouver", 0, 4.25, 0.05, 0.62, 0.36, 0.06, trimDark)
	pitchedRoofGear(b, 3.5, 5.08)
	-- 북측 16번지 인접면(R, PAIRS/Gangnam10__강남10길_16.jpg 좌측 실측: 연크림 미장 + 회색 기단)
	Dress.box(R, "NorthCreamWall", 0, 1.75, 0.02, R.width - 0.1, 3.46, 0.04, cream)
	Dress.box(R, "NorthPlinth", 0, 0.22, 0.045, R.width - 0.1, 0.44, 0.05, {
		color = rgb(148, 146, 142),
		family = "concrete_warm",
	})
	panelJoints(B, 0.5, 3.2, 0.75, 2.6, rgb(156, 160, 166), 0.008)
	richWindow(R, -3.2, 1.82, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	richWindow(R, 3.2, 1.82, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2, wOff = 0.05 })
	exhaustVent(R, 0, 2.55, 0.03)
	richWindow(B, -2.0, 1.82, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(B, 2.0, 1.82, 1.85, 1.18, WHITE, GLASS_DARK, { cols = 2 })
	utilityStack(B, -h + 0.55, 0.2, 3.3, 0.03)
end

-- 8. 강남10길 19-16: 3.5층 계단식 화강석 체커 빌라 '벨' + SW면 흑체커·블루차양 + 포트홀·삼각창 + 코너 선룸 '우리동네힐링샵'(전화번호 제외).
-- 근거: PAIRS/Gangnam10__강남10길_19-16.jpg · JukwE9rc-Z:145/:235(Level-L crop) · _Wmdu5uOOJ:98
-- 참고: granite_panel 은 integ/scene1 d84a1fb 부터 600mm 줄눈 자동 렌더 → 수동 panelJoints 미사용.
Gangnam10["강남10길 19-16"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(142, 142, 146), family = "granite_panel" }
	local blackGran: Dress.Look = { color = rgb(32, 34, 38), family = "slate_stone" }
	local shutter: Dress.Look = { color = rgb(206, 206, 202), family = "metal_panel" }
	local b = openGround(model, 0, 3.4, stone, V(-0.90, 0, 0.44))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local h = b.W / 2
	local hl = L.width / 2
	local TOP = 9.8

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, stone)
	-- PAIRS/Gangnam10__강남10길_19-16.jpg 실측: 좌측 상단 계단식 4층 다락/옥탑 매스 + 창호 + 북서 코너 둥근 첨탑장식
	Dress.mass(F, "Attic4F", -h, h - 2.6, TOP, TOP + 2.35, 0, b.D * 0.72, stone)
	Dress.box(F, "AtticCap", -1.3, TOP + 2.40, -b.D * 0.36, b.W - 2.4, 0.14, b.D * 0.74, blackGran)
	richWindow(F, 0.65, TOP + 1.18, 1.38, 1.15, WHITE, GLASS_DARK, { cols = 2 })
	addRoofFinish(b, TOP, stone, rgb(42, 44, 48), true)
	-- PAIRS 좌상단 특징적 소형 코너 장식 기둥/돔
	local finial = Dress.box(F, "CornerFinial", -h - 0.10, TOP + 0.55, -0.25, 0.72, 0.56, 0.56, {
		color = rgb(162, 138, 142),
		material = METAL,
	})
	finial.Shape = Enum.PartType.Ball

	-- 남서측(F, PAIRS/Gangnam10__강남10길_19-16.jpg 정면 실측!): 2열 흑체커 + 비대칭 창호 + 1층 파란 차양 창고 + 실외기
	for row = 0, 7 do
		for col = 0, 1 do
			if (row + col) % 2 == 0 then
				Dress.box(
					F,
					"FrontBlackCheck",
					-2.15 + col * 0.96,
					3.4 + row * 0.92,
					0.03,
					0.88,
					0.86,
					0.06,
					blackGran
				)
			end
		end
	end
	for row = 0, 8 do
		if row % 2 == 0 then
			Dress.box(
				F,
				"FrontEdgeCheck",
				-h + 0.32,
				1.2 + row * 1.05,
				0.03,
				0.48,
				0.52,
				0.06,
				blackGran
			)
		end
	end
	-- F면 1층 파란 슬레이트 차양 + 백색 보조벽 + 벽부 실외기(PAIRS 하단 실측!)
	Dress.box(F, "BlueShedWall", 0.4, 1.25, 0.34, b.W - 1.2, 2.50, 0.68, {
		color = rgb(214, 218, 222),
		family = "painted_concrete",
	}, true)
	local bRoof = Dress.box(F, "BlueShedRoof", 0.4, 2.66, 0.46, b.W - 0.8, 0.10, 0.96, {
		color = rgb(44, 114, 186),
		family = "roof_metal",
	})
	bRoof.CFrame *= CFrame.Angles(math.rad(10), 0, 0)
	acUnitAssembly(F, 2.95, 2.74, 0.06, false)
	-- F면 2~3층 비대칭 창호(중간 2칸 + 소형 창 + 우측 세로 계단실 통창)
	richWindow(F, 0.75, 4.75, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, 2.95, 4.82, 0.72, 0.68, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, 0.75, 7.65, 1.55, 1.22, WHITE, GLASS_DARK, { cols = 2 })
	richWindow(F, 2.35, 7.72, 0.68, 0.62, WHITE, GLASS_DARK, { cols = 1 })
	richWindow(F, 3.85, 7.55, 0.92, 2.15, WHITE, GLASS_TEAL, { cols = 1, rows = 2 })
	richWindow(F, 3.85, TOP + 0.15, 0.98, 0.88, WHITE, GLASS_DARK, { cols = 1 })

	-- 북서측 강남10길 정면(L=NNW, 폭 15.1m): 흑색 체커 2열 + 금색 '벨' + 원형 포트홀(1층) + 삼각창(3층) + 블루 계단실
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
		{ text = "벨", color = rgb(218, 184, 102), sy = 0.82, thick = 0.03 },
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

	-- 1층 원형 포트홀 창 + 3층 삼각형 포인트 창(JukwE9rc-Z:145 실측!)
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

	-- 우측 블루 반사 유리 계단실 + 하단 쌍실외기 + 1층 코너 유리 선룸 '우리동네힐링샵'(전화번호 제외)
	richWindow(L, hl - 2.15, 5.95, 2.55, 5.15, rgb(48, 54, 62), GLASS_BLUE, {
		cols = 2,
		rows = 4,
	})
	acUnitAssembly(L, 2.65, 0.10, 0.05, false)
	acUnitAssembly(L, 3.65, 0.10, 0.05, false)
	-- 코너 1층 백색 프레임 유리 선룸 부스(JukwE9rc-Z:235 Level-L 크롭 실측, 돌출 0.65m <= 0.90m)
	local boothU = hl - 1.55
	Dress.box(L, "SunroomFrame", boothU, 1.28, 0.30, 2.55, 2.48, 0.56, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(L, "SunroomCanopy", boothU, 2.58, 0.34, 2.68, 0.12, 0.66, {
		color = rgb(44, 118, 198),
		material = Enum.Material.SmoothPlastic,
	})
	-- 선룸 유리 문짝(좌 고정창 + 우 출입문·손잡이·푸시플레이트·현관 매트 + 하단 불투명 시트지 '우리동네힐링샵')
	Dress.box(L, "SunroomGlassL", boothU - 0.58, 1.92, 0.585, 1.02, 0.88, 0.025, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	Dress.box(L, "SunroomGlassR", boothU + 0.58, 1.92, 0.585, 1.02, 0.88, 0.025, {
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
	Dress.sign(L, boothU - 0.58, 0.92, 0.60, 1.02, 1.18, rgb(236, 238, 240), {
		{ text = "우리동네힐링샵", color = rgb(44, 52, 58), sy = 0.26, thick = 0.02 },
	}, { lit = false })
	Dress.sign(L, boothU + 0.58, 0.92, 0.60, 1.02, 1.18, rgb(236, 238, 240), {
		{ text = "우리동네힐링샵", color = rgb(44, 52, 58), sy = 0.26, thick = 0.02 },
	}, { lit = false })
	Dress.box(L, "SunroomNoticeSticker", hl - 0.24, 1.72, 0.58, 0.16, 0.22, 0.02, {
		color = rgb(198, 52, 54),
	})
	Dress.box(L, "BlueHoseCoil", hl - 0.12, 0.12, 0.44, 0.34, 0.14, 0.34, {
		color = rgb(36, 116, 198),
		material = Enum.Material.SmoothPlastic,
	})
	utilityStack(L, hl - 0.10, 0.2, TOP - 0.3, 0.04)
	cctvCam(L, boothU - 1.38, 2.75, 0.06)
	addPlate(L, boothU - 1.48, 2.15, "19-16", 0.09)

	-- 동북측 강남11길 변(B=ENE): 1층 차고 셔터 어셈블리 + 2~3층 창 + 흑색 코너 체커 + 배기구 + 외등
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

-- 9. 강남10길 19-12: 1층 적주황 벽돌 단독주택 + 계단식 백색 처마 + 옥상 태양광 PV + 흰 아치 철제 담장 + 빨간 우편함 (F=NNW)
-- 근거: m3gCqofJWQ:176 · _Wmdu5uOOJ:98
Gangnam10["강남10길 19-12"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(172, 90, 60), family = "brick_red" }
	local creamBrick: Dress.Look = { color = rgb(198, 176, 136), family = "brick_beige" }
	local trim: Dress.Look = { color = rgb(234, 232, 226), family = "painted_concrete" }
	local solar: Dress.Look = { color = rgb(26, 36, 54), family = "metal_panel" }
	local b = openGround(model, 0, 3.85, brick, V(-0.40, 0, -0.92))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2

	-- 수평 백색 몰딩 처마 + 상부 적벽돌 파라펫 + 크림벽돌 수직 상감 + 4면 용접 줄눈
	for _, sf in { F, L, R, B } do
		panelJoints(sf, 0.5, 2.85, 0.72, 2.2, rgb(124, 64, 44), 0.008)
	end
	Dress.box(F, "CorniceTrim", 0, 3.06, 0.15, b.W + 0.28, 0.18, 0.36, trim)
	Dress.box(F, "UpperBrickBand", 0, 3.54, 0.13, b.W + 0.20, 0.74, 0.30, brick)
	Dress.box(F, "ParapetTopCap", 0, 3.95, 0.13, b.W + 0.24, 0.10, 0.34, trim)
	Dress.box(F, "CreamInlay", 1.45, 1.48, 0.025, 1.38, 2.38, 0.05, creamBrick)
	richWindow(F, 1.45, 2.32, 1.28, 0.80, WHITE, GLASS_DARK, { cols = 2, wOff = 0.06 })
	richWindow(F, -1.65, 1.85, 1.65, 1.22, WHITE, GLASS_DARK, { cols = 2 })
	richDoor(F, -0.15, 0.06, 0.05, 0.98, 2.12, { color = rgb(94, 62, 44), material = WOOD }, WHITE)
	wallLantern(F, -0.85, 2.35, 0.04)
	utilityStack(F, h - 0.35, 0.2, 3.5, 0.03)
	-- 인접 19-10과의 0.46m 좁은 틈 회피를 위해 실외기는 넓은 후면(B)에 배치
	acUnitAssembly(B, -1.8, 0.12, 0.04, false)
	addPlate(F, -h + 0.45, 2.18, "19-12", 0.09)

	-- 옥상 경사 태양광 발전 캐노피(프레임 + PV 모듈 격자 + 철제 지주 + 인버터함 + 옥상 난간)
	for _, px in { -2.2, 0, 2.2 } do
		Dress.box(
			F,
			"SolarPostF",
			px,
			4.35,
			-1.15,
			0.09,
			1.05,
			0.09,
			{ color = INK, material = METAL }
		)
		Dress.box(
			F,
			"SolarPostB",
			px,
			4.65,
			-2.65,
			0.09,
			1.65,
			0.09,
			{ color = INK, material = METAL }
		)
	end
	local panel = Dress.box(F, "SolarPanel", 0, 4.98, -1.85, 5.6, 0.09, 2.9, solar)
	panel.CFrame *= CFrame.Angles(math.rad(-14), 0, 0)
	local pFrame = Dress.box(F, "SolarFrame", 0, 4.95, -1.85, 5.72, 0.06, 3.02, {
		color = rgb(188, 192, 198),
		material = METAL,
	})
	pFrame.CFrame *= CFrame.Angles(math.rad(-14), 0, 0)
	-- 옥상 태양열 온수탱크(PAIRS/19-12 좌상단 실측!) + 경사 태양광 PV 캐노피
	local stank = Dress.box(F, "SolarThermalTank", -1.9, 5.62, -2.95, 1.65, 0.44, 0.44, {
		color = rgb(196, 200, 206),
		material = METAL,
	})
	stank.Shape = Enum.PartType.Cylinder
	Dress.parapet(b, 3.85, 0.42, brick, rgb(224, 222, 216))
	Dress.box(F, "RoofInverter", 2.95, 4.28, -2.85, 0.48, 0.56, 0.24, {
		color = rgb(214, 218, 220),
		material = METAL,
	})

	-- 전면 백색 기초 콘크리트턱 + 적벽돌 담장 + 석재 기둥캡 + 흰 철제 울타리 + 빨간 우편함 + 원뿔 침엽수 3그루(PAIRS 실측!)
	Dress.box(F, "YardConcreteBase", -0.35, 0.14, 0.28, b.W - 0.78, 0.28, 0.28, trim, true)
	Dress.box(F, "YardWallBase", -0.35, 0.50, 0.26, b.W - 0.85, 0.52, 0.22, brick, true)
	Dress.box(F, "YardWallCap", -0.35, 0.78, 0.26, b.W - 0.80, 0.06, 0.28, trim)
	for _, px in { -h + 0.32, -0.35, h - 0.95 } do
		Dress.box(F, "YardPier", px, 0.80, 0.26, 0.46, 1.56, 0.34, brick, true)
		Dress.box(F, "YardPierCap", px, 1.62, 0.26, 0.54, 0.08, 0.42, trim)
	end
	weldedRail(F, "LotFence", -0.35, 0.82, 0.26, b.W - 1.5, 0.72, 16, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(F, "Mailbox", -h + 0.32, 1.15, 0.46, 0.26, 0.36, 0.12, {
		color = rgb(198, 44, 40),
		material = METAL,
	})
	pottedPlant(F, -2.4, 0.0, 0.08, 1.15, rgb(146, 86, 62), "pine_dwarf")
	pottedPlant(F, 0.6, 0.0, 0.08, 1.20, rgb(146, 86, 62), "pine_dwarf")
	pottedPlant(F, 2.4, 0.0, 0.08, 1.05, rgb(146, 86, 62), "pine_dwarf")
	for _, sf in { L, R, B } do
		richWindow(sf, -1.8, 1.85, 1.55, 1.15, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, 1.85, 1.55, 1.15, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 2.55, 0.02)
	end
	utilityStack(B, -h + 0.55, 0.2, 3.6, 0.03)
end

-- 10. 강남10길 19-10: 2층 회색 화강석 1층(쌍 은색 셔터·노란 안전띠 + 흑금 대문 포털) + 2층 진갈색 벽돌 (F=NNW)
-- 근거: EkT_ZKUmf5:188 · DSeAYIdPqF:147
Gangnam10["강남10길 19-10"] = function(model: Model)
	local gran: Dress.Look = { color = rgb(166, 168, 172), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(104, 80, 72), family = "brick_red" }
	local trim: Dress.Look = { color = rgb(224, 222, 218), family = "painted_concrete" }
	local shutter: Dress.Look = { color = rgb(202, 204, 208), family = "metal_panel" }
	local darkMeta: Dress.Look = { color = rgb(34, 36, 42), family = "metal_panel" }
	local goldMeta: Dress.Look = { color = rgb(194, 158, 72), material = METAL }
	local b = openGround(model, 0, 3.4, gran, V(-0.23, 0, -0.97))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.7

	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, darkBrick)
	addRoofFinish(b, TOP, darkBrick, rgb(42, 44, 48), true)
	-- 1층은 granite_panel(d84a1fb 자동 600mm 줄눈) → 수동 panelJoints 는 2층 벽돌면에만 적용!
	for _, sf in { F, L, R, B } do
		panelJoints(sf, 3.7, TOP - 0.3, 0.90, 2.2, rgb(76, 56, 50), 0.008)
	end
	Dress.box(F, "FloorCornice", 0, 3.46, 0.10, b.W + 0.18, 0.24, 0.22, trim)

	-- 우측 쌍 은색 차고 롤업 셔터 어셈블리(2단 화강석 기단 + 청색/황색 2줄 안전띠, PAIRS/19-12 좌측 실측!)
	Dress.box(F, "ShutterCurb1", 1.85, 0.10, 0.24, 5.45, 0.20, 0.44, gran, true)
	Dress.box(F, "ShutterCurb2", 1.85, 0.24, 0.14, 5.30, 0.12, 0.24, gran, true)
	shutterAssembly(F, 1.85, 0.30, 0.04, 5.1, 2.48, shutter, gran, {
		yellowStripe = true,
		centerPier = true,
	})
	Dress.box(F, "ShutterBlueStripe", 1.85, 1.62, 0.142, 5.04, 0.07, 0.02, {
		color = rgb(78, 146, 198),
	})
	-- PAIRS/19-10 좌측 실측: 화강석 기둥 앞 노란 도시가스 배관 보호함
	Dress.box(F, "GasGuardBox", h - 0.28, 0.56, 0.18, 0.22, 0.88, 0.18, {
		color = rgb(224, 182, 42),
		material = METAL,
	})

	-- 좌측 화강석 대문 포털 + 흑금 4분할 장식 양개 대문(PAIRS/19-12 실측!) + 인터폰 + 외등 + 번호판 19-10
	Dress.box(F, "GatePortalL", -h + 0.55, 1.48, 0.24, 0.66, 2.96, 0.48, gran, true)
	Dress.box(F, "GatePortalR", -h + 3.55, 1.48, 0.24, 0.66, 2.96, 0.48, gran, true)
	Dress.box(F, "GateLintel", -h + 2.05, 2.98, 0.24, 3.72, 0.36, 0.52, gran)
	Dress.box(F, "GateCap", -h + 2.05, 3.20, 0.24, 3.82, 0.08, 0.58, {
		color = rgb(38, 40, 44),
		material = METAL,
	})
	Dress.box(F, "OrnateGate", -h + 2.05, 1.38, 0.24, 2.34, 2.54, 0.08, darkMeta, true)
	for _, du in { -0.82, -0.32, 0.32, 0.82 } do
		Dress.box(F, "GateGoldTrim", -h + 2.05 + du, 1.38, 0.29, 0.36, 2.02, 0.03, goldMeta)
		Dress.box(F, "GateGoldInlay", -h + 2.05 + du, 1.38, 0.31, 0.24, 1.82, 0.02, darkMeta)
	end
	Dress.box(F, "GateIntercom", -h + 3.55, 1.42, 0.49, 0.16, 0.28, 0.05, {
		color = rgb(206, 208, 212),
		material = METAL,
	})
	Dress.box(F, "GateMat", -h + 2.05, 0.015, 0.52, 1.25, 0.02, 0.46, {
		color = rgb(58, 56, 54),
		material = Enum.Material.Fabric,
	})
	wallLantern(F, -h + 2.05, 2.74, 0.42)
	addPlate(F, -h + 3.55, 2.42, "19-10", 0.50)

	-- 2층 창호 + 화이트 트림 + 배관·실외기(19-12와의 0.46m 틈 회피를 위해 후면 B 배치) + 화분
	richWindow(F, 1.85, 5.15, 2.25, 1.42, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(224, 222, 218),
		lintelCol = rgb(224, 222, 218),
	})
	richWindow(F, -2.4, 5.15, 1.95, 1.42, WHITE, GLASS_DARK, {
		cols = 2,
		sillCol = rgb(224, 222, 218),
		lintelCol = rgb(224, 222, 218),
	})
	exhaustVent(F, -0.25, 5.45, 0.03)
	utilityStack(F, h - 0.35, 0.2, TOP - 0.3, 0.03)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.03)
	acUnitAssembly(B, 2.2, 0.15, 0.03, false)
	acUnitAssembly(B, -2.2, 0.15, 0.03, false)
	pottedPlant(F, -h + 0.15, 0.0, 0.54, 0.90, rgb(146, 94, 72), "boxwood")
	for _, sf in { L, R, B } do
		richWindow(sf, -2.2, 5.15, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 2.2, 5.15, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.45, 0.02)
	end
end

-- 11. 강남10길 19-6: 1층 진적벽돌 콜로니얼 박공 단독주택 + 반원 아치 박공창 + 적벽돌 담장·청동 아치 대문 (F=N)
-- 근거: 0CCCZkW-5W:159 · DSeAYIdPqF:147
Gangnam10["강남10길 19-6"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(140, 74, 68), family = "brick_red" }
	local roofSlate: Dress.Look = { color = rgb(48, 50, 56), family = "roof_shingle" }
	local bronze: Dress.Look = { color = rgb(104, 82, 54), material = METAL }
	local stoneCap: Dress.Look = { color = rgb(198, 194, 188), family = "granite_panel" }
	local b = openGround(model, 0, 3.4, brick, V(-0.11, 0, -0.99))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2

	for _, sf in { F, L, R, B } do
		panelJoints(sf, 0.5, 3.1, 0.68, 2.2, rgb(106, 56, 50), 0.008)
	end

	-- 교차 박공지붕 + 백색 처마 트림 + 처마 물받이·굴뚝·안테나
	local porticoF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0.3, 0, 0.02) * SPM),
		width = 6.2,
		parent = F.parent,
	}
	Dress.gable(porticoF, "FrontGable", 3.4, 6.2, 1.88, 0.24, brick)
	Dress.pitched(porticoF, 6.2, 4.5, 3.4, 1.92, 0.26, roofSlate)
	Dress.gable(L, "MainGableL", 3.4, b.D, 1.78, 0.24, brick)
	Dress.gable(R, "MainGableR", 3.4, b.D, 1.78, 0.24, brick)
	Dress.pitched(L, b.D, b.W, 3.4, 1.78, 0.24, roofSlate)
	Dress.box(F, "EaveTrimF", 0, 3.42, 0.14, b.W + 0.30, 0.12, 0.26, {
		color = WHITE,
		material = METAL,
	})
	pitchedRoofGear(b, 3.4, 5.26)

	-- 박공 반원형 선버스트 아치창(PAIRS/19-6 실측: 반원 상부만 노출, 하단은 벽돌+백색 창대+방사형 살!)
	local arch = Dress.box(F, "ArchWinFrame", 0.3, 4.02, 0.05, 0.10, 1.24, 1.24, {
		color = WHITE,
		material = METAL,
	})
	arch.Shape = Enum.PartType.Cylinder
	arch.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local archG = Dress.box(F, "ArchWinGlass", 0.3, 4.02, 0.095, 0.04, 1.06, 1.06, {
		color = GLASS_DARK,
		reflect = 0.20,
	})
	archG.Shape = Enum.PartType.Cylinder
	archG.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	-- 반원 하부 벽돌 마스크 + 수평 창대 바 + 방사형 백색 선버스트 살 3개
	Dress.box(F, "ArchHalfMask", 0.3, 3.68, 0.06, 1.34, 0.66, 0.12, brick)
	Dress.box(
		F,
		"ArchChordSill",
		0.3,
		4.02,
		0.11,
		1.30,
		0.08,
		0.08,
		{ color = WHITE, material = METAL }
	)
	for _, deg in { -45, 0, 45 } do
		local sp = Dress.box(F, "ArchSpoke", 0.3, 4.26, 0.12, 0.04, 0.52, 0.03, {
			color = WHITE,
			material = METAL,
		})
		sp.CFrame = F.cf
			* CFrame.new(V(0.3, 4.02, 0.12) * SPM)
			* CFrame.Angles(0, 0, math.rad(deg))
			* CFrame.new(0, 0.26 * SPM, 0)
	end
	richWindow(F, 0.3, 1.75, 2.40, 1.78, WHITE, GLASS_DARK, {
		cols = 3,
		rows = 3,
		sillCol = rgb(206, 202, 196),
	})
	richWindow(F, 2.38, 1.75, 0.98, 1.58, WHITE, GLASS_DARK, { cols = 2, rows = 2 })
	richWindow(F, -1.85, 1.75, 0.98, 1.58, WHITE, GLASS_DARK, { cols = 2, rows = 2 })
	-- PAIRS 우측 날개 2×3 격자 창
	richWindow(F, 4.10, 2.02, 1.68, 1.15, WHITE, GLASS_DARK, { cols = 3, rows = 2 })
	richDoor(
		F,
		-3.45,
		0.48,
		0.05,
		1.12,
		2.20,
		{ color = rgb(98, 62, 40), material = WOOD },
		WHITE,
		{ handleCol = rgb(212, 188, 108) }
	)
	-- PAIRS 실측: 현관 4단 진입 계단 + 마당 내부 블랙 철제 데크 난간
	for st = 0, 3 do
		Dress.box(
			F,
			"PorchStep",
			-3.45,
			0.06 + st * 0.11,
			0.46 - st * 0.12,
			1.54,
			0.11,
			0.22,
			stoneCap
		)
	end
	weldedRail(
		F,
		"DeckInnerRail",
		1.2,
		0.42,
		0.24,
		5.2,
		0.78,
		10,
		{ color = INK, material = METAL }
	)
	wallLantern(F, -2.75, 2.45, 0.04)
	wallLantern(F, -4.18, 2.45, 0.04)
	acUnitAssembly(F, 3.85, 0.38, 0.04, false)
	utilityStack(F, h - 0.32, 0.2, 3.3, 0.03)

	-- 적벽돌 담장 + 회색 도장 콘크리트 기단(PAIRS 실측!) + 화강석 캡 기둥 + 청동 아치 양개 대문 + 인터폰 + 우편함 + 번호판 19-6
	Dress.box(F, "WallBaseL", -h + 1.4, 0.16, 0.52, 2.7, 0.32, 0.32, stoneCap, true)
	Dress.box(F, "WallBaseR", h - 1.4, 0.16, 0.52, 2.7, 0.32, 0.32, stoneCap, true)
	Dress.box(F, "WallL", -h + 1.4, 0.72, 0.52, 2.6, 0.88, 0.28, brick, true)
	Dress.box(F, "WallR", h - 1.4, 0.72, 0.52, 2.6, 0.88, 0.28, brick, true)
	Dress.box(F, "WallCapL", -h + 1.4, 1.18, 0.52, 2.68, 0.06, 0.34, stoneCap)
	Dress.box(F, "WallCapR", h - 1.4, 1.18, 0.52, 2.68, 0.06, 0.34, stoneCap)
	for _, px in { -1.85, 1.85 } do
		Dress.box(F, "GatePier", px, 0.86, 0.52, 0.54, 1.72, 0.46, brick, true)
		Dress.box(F, "GatePierCap", px, 1.76, 0.52, 0.62, 0.09, 0.54, stoneCap)
	end
	weldedRail(F, "LotFenceGate", 0, 0.16, 0.52, 3.16, 1.38, 16, bronze)
	weldedRail(F, "LotFenceL", -h + 1.4, 1.22, 0.52, 2.4, 0.48, 8, bronze)
	weldedRail(F, "LotFenceR", h - 1.4, 1.22, 0.52, 2.4, 0.48, 8, bronze)
	Dress.box(F, "PierIntercom", 1.85, 1.25, 0.76, 0.20, 0.28, 0.06, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(F, "PierMailbox", -1.85, 0.88, 0.76, 0.24, 0.32, 0.12, bronze)
	addPlate(F, -1.85, 1.38, "19-6", 0.78)
	pottedPlant(F, -2.6, 0.0, 0.22, 0.95, rgb(162, 92, 66), "boxwood")
	pottedPlant(F, 2.6, 0.0, 0.22, 0.95, rgb(162, 92, 66), "azalea", rgb(206, 82, 108))
	for _, sf in { L, R, B } do
		richWindow(sf, -1.8, 1.75, 1.65, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, 1.75, 1.65, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 2.45, 0.02)
	end
	utilityStack(B, -h + 0.55, 0.2, 3.2, 0.03)
end

-- 12. 강남10길 19-4: 2층 베이지 벽돌 단독주택 + 곡면형 돌출 발코니 드럼 + 와이드 코너 선룸창 + 베이지 벽돌 담장 (F=N)
-- 근거: 4qNTgg-m0W:174 · 0CCCZkW-5W:159
Gangnam10["강남10길 19-4"] = function(model: Model)
	local beigeBrick: Dress.Look = { color = rgb(206, 184, 150), family = "brick_beige" }
	local trim: Dress.Look = { color = rgb(236, 234, 228), family = "painted_concrete" }
	local roofGrey: Dress.Look = { color = rgb(96, 94, 92), family = "roof_shingle" }
	local iron: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local b = openGround(model, 0, 3.4, beigeBrick, V(-0.11, 0, -0.99))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.8

	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, beigeBrick)
	for _, sf in { F, L, R, B } do
		panelJoints(sf, 0.6, TOP - 0.3, 0.95, 2.2, rgb(164, 146, 118), 0.008)
	end
	Dress.box(F, "SlabBand", 0, 3.44, 0.14, b.W + 0.24, 0.22, 0.36, trim)

	-- 우측 곡면형 돌출 2층 발코니 드럼(PAIRS/19-4 실측: 3단 부드러운 반원 단차 + 상하부 백색 곡면 코니스)
	Dress.box(F, "BayDrumBase", h - 2.35, 5.45, 0.28, 4.25, 1.48, 0.56, beigeBrick)
	Dress.box(F, "BayDrumMid", h - 2.35, 5.45, 0.56, 3.35, 1.48, 0.30, beigeBrick)
	Dress.box(F, "BayDrumTip", h - 2.35, 5.45, 0.72, 2.10, 1.48, 0.18, beigeBrick)
	Dress.box(F, "BaySlab1", h - 2.35, 4.64, 0.34, 4.40, 0.18, 0.68, trim)
	Dress.box(F, "BaySlab2", h - 2.35, 4.64, 0.64, 3.30, 0.18, 0.36, trim)
	Dress.box(F, "BayCap1", h - 2.35, 6.24, 0.34, 4.40, 0.16, 0.68, trim)
	Dress.box(F, "BayCap2", h - 2.35, 6.24, 0.64, 3.30, 0.16, 0.36, trim)

	-- PAIRS 실측: 1층 우측 하단 연베이지 매끈한 미장 기단 + 좌측 외부 진입 계단 + 1층 3칸 선룸창
	Dress.box(F, "LowerPlasterBand", h - 2.35, 0.76, 0.03, 4.45, 1.48, 0.06, {
		color = rgb(214, 196, 176),
		family = "painted_concrete",
	})
	for st = 0, 4 do
		Dress.box(
			F,
			"LeftEntryStep",
			-h + 0.62,
			0.12 + st * 0.22,
			0.48 - st * 0.09,
			1.18,
			0.22,
			0.32,
			trim
		)
	end
	richWindow(F, -2.0, 5.05, 4.35, 2.22, rgb(188, 192, 196), GLASS_TEAL, {
		cols = 3,
		rows = 2,
		sillCol = rgb(230, 228, 222),
	})
	richWindow(F, h - 2.35, 2.28, 2.45, 1.32, WHITE, GLASS_DARK, { cols = 2 })
	weldedRail(F, "WinGrille1F", h - 2.35, 1.62, 0.14, 2.50, 1.30, 10, {
		color = rgb(186, 190, 194),
		material = METAL,
	})
	richDoor(F, -4.45, 0.12, 0.05, 1.02, 2.12, { color = rgb(94, 68, 52), material = WOOD }, WHITE)
	richWindow(F, -2.4, 0.95, 1.55, 0.68, WHITE, GLASS_DARK, { cols = 2 })
	acUnitAssembly(F, -0.75, 0.45, 0.06, false)
	wallLantern(F, -3.72, 2.45, 0.05)
	utilityStack(F, h - 0.28, 0.2, TOP - 0.2, 0.04)

	-- 지붕 박공 + 용마루 + 처마 물받이·굴뚝·안테나
	local peakF: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -1.2) * SPM),
		width = b.W * 0.78,
		parent = F.parent,
	}
	Dress.gable(peakF, "RoofGableF", TOP, b.W * 0.78, 1.38, 0.24, beigeBrick)
	Dress.gable(B, "RoofGableB", TOP, b.W * 0.78, 1.38, 0.24, beigeBrick)
	Dress.pitched(peakF, b.W * 0.78, b.D - 1.2, TOP, 1.40, 0.26, roofGrey)
	pitchedRoofGear(b, TOP, TOP + 1.42)

	-- 베이지 벽돌 담장 + 백색 콘크리트 기초턱(PAIRS 실측!) + 석재 캡 + 흑철 울타리 + 인터폰 + 우편함 + 번호판 19-4 + 마당 수목
	Dress.box(F, "YardWhiteBase", 0.35, 0.14, 0.54, b.W - 0.62, 0.28, 0.30, trim, true)
	Dress.box(F, "YardWall", 0.35, 0.62, 0.52, b.W - 0.7, 0.78, 0.26, beigeBrick, true)
	Dress.box(F, "YardWallCap", 0.35, 1.03, 0.52, b.W - 0.6, 0.06, 0.32, trim)
	for _, px in { -h + 0.35, 0.2, h - 0.35 } do
		Dress.box(F, "YardPier", px, 0.76, 0.52, 0.54, 1.52, 0.42, beigeBrick, true)
		Dress.box(F, "YardPierCap", px, 1.55, 0.52, 0.62, 0.07, 0.48, trim)
	end
	weldedRail(F, "LotFence", 0.35, 1.06, 0.52, b.W - 1.4, 0.52, 18, iron)
	Dress.box(F, "YardMailbox", 0.2, 1.02, 0.74, 0.24, 0.30, 0.10, iron)
	addPlate(F, -h + 0.35, 1.25, "19-4", 0.75)
	pottedPlant(F, -3.5, 0.0, 0.20, 1.05, rgb(156, 134, 108), "pine_dwarf")
	pottedPlant(F, 2.2, 0.0, 0.20, 0.95, rgb(156, 134, 108), "boxwood")
	for _, sf in { L, R, B } do
		richWindow(sf, -1.8, 5.05, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, 5.05, 1.75, 1.28, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 1.85, 1.65, 1.18, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.45, 0.02)
	end
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.2, 0.03)
end

-- 13. 강남10길 19-2: 코너 2층 아이보리 벽돌 + 진초콜릿 벽돌 옹벽 담장 + 백색 마름모 격자·포스트등 + 목재 대문·2단 계단·빨간 우편함 (F=W, L=N)
-- 근거: PAIRS/Gangnam10__강남10길_19-2.jpg · fBzW4nZ_PJ:73 · oEEe3m2me6:186/:82
Gangnam10["강남10길 19-2"] = function(model: Model)
	local ivory: Dress.Look = { color = rgb(206, 200, 188), family = "brick_beige" }
	local retain: Dress.Look = { color = rgb(92, 62, 54), family = "brick_red" }
	local wood: Dress.Look = { color = rgb(98, 56, 38), family = "wood_slat" }
	local capLook: Dress.Look = { color = rgb(186, 182, 176), family = "painted_concrete" }
	local iron: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local b = openGround(model, 2.6, 3.4, retain, V(-0.99, 0, 0.12))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.8

	Dress.mass(F, "Upper2F", -h, h, 3.4, TOP, 0, b.D, ivory)
	addRoofFinish(b, TOP, ivory, rgb(46, 48, 54), true)
	panelJoints(F, 0.4, 2.4, 0.60, 1.8, rgb(68, 44, 38), 0.008)
	panelJoints(L, 0.4, 2.4, 0.60, 1.8, rgb(68, 44, 38), 0.008)
	for _, sf in { F, L, R, B } do
		panelJoints(sf, 3.7, TOP - 0.3, 0.90, 2.2, rgb(166, 160, 148), 0.008)
	end

	-- PAIRS/19-2 실측: 회색 콘크리트 기초턱 + 옹벽 캡 + 검은 철제 울타리 + 백색 X격자 + 포스트 상단 볼라드 조명 3개
	Dress.box(F, "RetainBaseF", 0, 0.12, 0.05, b.W + 0.08, 0.24, 0.12, capLook)
	Dress.box(F, "RetainCapF", 0, 2.52, 0.08, b.W + 0.14, 0.14, 0.26, capLook)
	Dress.box(L, "RetainCapL", 0, 2.52, 0.08, L.width + 0.14, 0.14, 0.26, capLook)
	weldedRail(F, "LotFenceF", -1.4, 2.60, 0.14, b.W * 0.56, 0.88, 16, iron)
	Dress.box(F, "LatticeBackF", -1.4, 2.98, 0.09, b.W * 0.54, 0.72, 0.03, {
		color = rgb(236, 238, 236),
		material = METAL,
	})
	for _, lu in { -4.4, -1.4, 1.4 } do
		Dress.box(F, "FencePostCap", lu, 3.58, 0.14, 0.09, 0.18, 0.09, {
			color = WARM_BULB,
			material = NEON,
		})
	end
	weldedRail(L, "LotFenceL", 0, 2.60, 0.14, L.width - 0.8, 0.88, 18, iron)

	-- 서측(F) 목재 양개 대문(richDoor) + 화강석·현무암 2단 진입 계단 + 빨간 우편함 + 은색 번호판 + 접힌 녹색 파라솔
	Dress.box(F, "WoodGateRecess", 2.35, 1.38, 0.04, 2.15, 2.42, 0.08, { color = INK })
	Dress.box(F, "GateStepBot", 2.35, 0.06, 0.44, 2.18, 0.12, 0.34, {
		color = rgb(44, 48, 54),
		family = "slate_stone",
	})
	Dress.box(F, "GateStepTop", 2.35, 0.18, 0.22, 2.12, 0.12, 0.34, capLook)
	richDoor(F, 2.35, 0.24, 0.08, 1.92, 2.24, wood, INK, {
		double = true,
		handleCol = rgb(198, 168, 86),
		noMat = true,
	})
	Dress.box(F, "GateIntercomF", 1.15, 1.42, 0.12, 0.16, 0.26, 0.05, {
		color = WHITE,
		material = METAL,
	})
	Dress.sign(F, 1.05, 2.12, 0.10, 0.34, 0.42, rgb(186, 188, 192), {
		{ text = "강남10길", color = INK, y = 0.28, sy = 0.26 },
		{ text = "19-2", color = INK, y = 0.68, sy = 0.52, thick = 0.02 },
	}, { lit = false })
	Dress.box(F, "RedMailbox", 3.68, 1.56, 0.14, 0.28, 0.38, 0.16, {
		color = rgb(198, 42, 38),
		material = METAL,
	})
	-- 2층 테라스 접힌 진녹색 파라솔(PAIRS/19-2 실측!)
	local para = Dress.box(F, "FoldedParasol", 1.42, 4.35, 0.36, 1.75, 0.36, 0.36, {
		color = rgb(36, 72, 54),
		material = Enum.Material.Fabric,
	})
	para.Shape = Enum.PartType.Cylinder
	para.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	wallLantern(F, 1.15, 2.25, 0.06)
	Dress.box(F, "WoodBalcF", -1.5, 4.08, 0.14, 4.7, 1.08, 0.26, wood)
	weldedRail(F, "TerraceRailF", -1.5, 4.64, 0.22, 4.7, 0.44, 12, iron)
	richWindow(F, -1.5, 5.45, 3.65, 1.52, INK, GLASS_DARK, { cols = 3 })
	richWindow(F, 2.8, 5.45, 2.05, 1.52, INK, GLASS_DARK, { cols = 2 })
	weldedRail(F, "RoofRailF", 0, TOP + 0.52, 0.08, b.W * 0.74, 0.90, 16, iron)

	-- 북측(L, oEEe3m2me6:82): 1층 동측 대형 블루글라스 차고/쇼룸창 + 보조문 + 실외기 + 번호판 19-2 + 2층 와이드 창
	richWindow(L, -L.width / 2 + 2.35, 1.38, 3.65, 2.32, INK, GLASS_BLUE, {
		cols = 3,
		wOff = 0.06,
	})
	richDoor(L, L.width / 2 - 1.2, 0.06, 0.05, 1.12, 2.20, iron, INK)
	acUnitAssembly(L, -L.width / 2 + 4.85, 0.12, 0.06, false)
	richWindow(L, -2.0, 5.20, 3.85, 1.32, INK, GLASS_BLUE, { cols = 3 })
	richWindow(L, 2.6, 5.20, 1.55, 1.28, INK, GLASS_DARK, { cols = 2 })
	addPlate(L, L.width / 2 - 0.48, 2.18, "19-2", 0.09)
	utilityStack(L, -L.width / 2 + 0.35, 0.2, TOP - 0.3, 0.04)
	pottedPlant(F, -4.6, 2.60, 0.14, 0.90, rgb(138, 92, 64), "pine_dwarf")
	for _, sf in { R, B } do
		richWindow(sf, -1.8, 5.15, 1.75, 1.28, INK, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, 5.15, 1.75, 1.28, INK, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 1.85, 1.65, 1.18, INK, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.45, 0.02)
	end
end

-- 14. 강남10길 30: 2층 적주황 벽돌 단독주택 + 테라코타 박공 지붕 + 2층 차콜 선룸 + 백색 포치 캐노피 + 동측 외부발코니 (R=SSW 정하로)
-- 근거: 03Dm5tdi64d_eOyycPo5IA:20/:340
Gangnam10["강남10길 30"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(170, 94, 66), family = "brick_red" }
	local terraRoof: Dress.Look = { color = rgb(156, 68, 52), family = "roof_tile" }
	local porch: Dress.Look = { color = rgb(188, 212, 228), family = "painted_concrete" }
	local sunFrame: Dress.Look = { color = rgb(62, 68, 76), family = "metal_panel" }
	local iron: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local b = openGround(model, -2.6, 3.3, brick, V(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local TOP = 6.6

	Dress.mass(F, "Upper2F", -h, h, 3.3, TOP, 0, b.D, brick)
	for _, sf in { R, B, F, L } do
		panelJoints(sf, 0.5, TOP - 0.3, 0.95, 2.2, rgb(124, 66, 46), 0.008)
	end

	-- 테라코타 기와 박공지붕 + 백색 박공 처마 트림 + 용마루 덮개 + 처마 물받이·굴뚝·안테나
	Dress.gable(F, "GableF", TOP, b.W, 1.92, 0.24, brick)
	Dress.gable(B, "GableB", TOP, b.W, 1.92, 0.24, brick)
	Dress.pitched(F, b.W, b.D, TOP, 1.96, 0.28, terraRoof)
	Dress.box(F, "RoofRidge", 0, TOP + 1.98, -b.D / 2, 0.26, 0.14, b.D + 0.56, terraRoof)
	Dress.box(R, "EaveTrimR", 0, TOP + 0.04, 0.16, R.width + 0.34, 0.12, 0.24, {
		color = WHITE,
		material = METAL,
	})
	pitchedRoofGear(b, TOP, TOP + 1.98)

	-- 남서측 정하로 정면(R=SSW): 좌 2층 돌출 차콜 유리 선룸+박공 + 우 2층 발코니 난간 + 1층 연청백 포치 캐노피·기둥
	Dress.box(R, "SunroomBox", -1.45, 4.96, 0.30, 4.65, 2.38, 0.60, sunFrame)
	richWindow(R, -1.45, 5.10, 4.15, 1.68, rgb(58, 64, 72), rgb(118, 146, 166), {
		cols = 4,
		wOff = 0.56,
	})
	local sunF: Dress.Face = {
		cf = R.cf * CFrame.new(V(-1.45, 0, 0.60) * SPM),
		width = 4.85,
		parent = R.parent,
	}
	Dress.gable(sunF, "SunGable", 6.14, 4.85, 1.18, 0.60, sunFrame)
	Dress.pitched(sunF, 4.85, 0.62, 6.14, 1.22, 0.12, sunFrame)
	-- 2층 우측 발코니 + 철제 난간 + 창호
	Dress.box(R, "BalcSlabR", 2.25, 3.68, 0.24, 3.6, 0.16, 0.48, {
		color = rgb(186, 184, 180),
		family = "painted_concrete",
	})
	weldedRail(R, "TerraceRailR", 2.25, 3.76, 0.44, 3.55, 0.92, 12, iron)
	richWindow(R, 2.25, 5.05, 2.15, 1.48, WHITE, GLASS_DARK, { cols = 2 })
	-- 1층 연청백 포치 캐노피 + 지지 기둥 + 현관문(richDoor) + 외등 + 진입 계단 + 번호판 30
	Dress.box(R, "PorchCanopy", 1.85, 3.16, 0.36, 4.45, 0.24, 0.72, porch)
	for _, pu in { -0.25, 3.95 } do
		Dress.box(R, "PorchPier", pu, 1.54, 0.62, 0.28, 3.08, 0.28, brick, true)
	end
	richDoor(R, 2.55, 0.08, 0.05, 1.12, 2.20, { color = rgb(44, 62, 78), material = METAL }, WHITE)
	wallLantern(R, 1.65, 2.45, 0.04)
	richWindow(R, -1.6, 1.72, 2.35, 1.40, WHITE, GLASS_DARK, { cols = 3 })
	richWindow(R, 0.85, 1.72, 1.35, 1.38, WHITE, GLASS_DARK, { cols = 2 })
	addPlate(R, R.width / 2 - 0.55, 2.38, "30", 0.09)

	-- 동측 박공면(B=ESE, 03Dm5tdi64d:20 우측 실측): 2층 소형 백색 외부 발코니 + 노란 벽면 안내판(미판독=빈판) + 배관·실외기
	Dress.box(B, "EastBalc", -2.2, 4.15, 0.30, 2.6, 0.18, 0.60, {
		color = rgb(212, 214, 216),
		family = "painted_concrete",
	})
	weldedRail(B, "EastBalcRail", -2.2, 4.24, 0.56, 2.55, 0.88, 9, iron)
	Dress.sign(B, 1.65, 4.65, 0.08, 1.55, 0.92, rgb(224, 212, 92), {}, { lit = false })
	acUnitAssembly(B, 2.6, 0.12, 0.04, false)
	utilityStack(B, h - 0.35, 0.2, TOP - 0.2, 0.03)
	-- 앞마당 실사 PBR 원뿔형 침엽수 관목 3그루
	for _, su in { -3.2, -1.4, 0.4 } do
		pottedPlant(R, su, 0.0, 0.52, 1.15, rgb(124, 118, 110), "pine_dwarf", rgb(56, 98, 46))
	end
	for _, sf in { F, L, B } do
		richWindow(sf, -1.8, 5.00, 1.75, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 1.8, 5.00, 1.75, 1.25, WHITE, GLASS_DARK, { cols = 2 })
		richWindow(sf, 0, 1.75, 1.65, 1.20, WHITE, GLASS_DARK, { cols = 2 })
		exhaustVent(sf, 0, 5.35, 0.02)
	end
end

return Gangnam10
