--!strict
-- 강남1길 67(회색 화강석·북서 45° 모깎기·짙은 벽돌 기단·권민성 수학·Home sketch·BOB)과
-- 강남6길 9(키위학원)·강남6길 14(다옴·A Class 영어학원) — BACKLOG J1 전면 실측 보수.
-- 근거: 네이버 거리뷰 Level-L 정밀 크롭(2026-12-27 열람)
--   강남1길 67: sgO1ewNs8c·2RtXEmBuaS·DyGVLZoE4i·9k8sCjYwyh·2z304DNrKn·NtLzmEwhg3
--   강남6길 9:  xV6a7YdvtA·6Q-qpaonQ6·AsV_3FuJ4w·wpE2r_rzlm·pG_qawmwjf
--   강남6길 14: e_5uf5p_Wp·AsV_3FuJ4w·wpE2r_rzlm·4KEm-ULa6O·yuL3nMAegX·cG7rWLqQ5M
-- 규칙: 전화번호·얼굴·학생 개인명·제3자 상표 로고(SKT 'T' 등) 제외(HANDOVER §3, EXPERT_FACADE.md).
--       granite_panel 은 PBR 600mm 줄눈(d84a1fb)이 자동 표시되므로 수동 줄눈을 겹쳐 그리지 않는다.
--       3동 모두 1층 ShopFloor 출입문 통행성(ShopFit/ShopProps 호환)을 100% 보존한다.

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
local WOOD = Enum.Material.WoodPlanks
local SILL_GRAY = rgb(164, 162, 158)
local STAIN_COL = rgb(90, 88, 84)
local PIPE_GRAY = rgb(142, 146, 152)
local GAS_YELLOW = rgb(224, 184, 38)

local Gangnam1And6 = {}

-- ── J1/EXPERT_FACADE 공용 헬퍼 ──────────────────────────────────────────────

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
		local wz = (opts.w or 0) + 0.008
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

-- 반복 세로/가로 살 난간·문을 하나의 UnionOperation 으로 합침(상가/학원 난간 전용 명명)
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
	horiz: boolean?
)
	local pieces: { BasePart } = {}
	local function addPiece(size: Vector3, pos: Vector3)
		local part = Instance.new("Part")
		part.Anchored = true
		part.Size = size * SPM
		part.Position = pos * SPM
		part.Parent = f.parent
		table.insert(pieces, part)
	end
	if horiz then
		local rows = math.max(3, bars)
		for i = 0, rows - 1 do
			local py = 0.1 + (height - 0.16) * i / (rows - 1)
			addPiece(V(width, 0.045, 0.045), V(0, py, 0))
		end
		for _, px in { -width / 2, 0, width / 2 } do
			addPiece(V(0.055, height, 0.055), V(px, height / 2, 0))
		end
	else
		addPiece(V(width, 0.05, 0.05), V(0, height - 0.04, 0))
		addPiece(V(width, 0.05, 0.05), V(0, 0.12, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width / 2 + width * i / count
			local bw = if i == 0 or i == count then 0.055 else 0.03
			addPiece(V(bw, height, bw), V(px, height / 2, 0))
		end
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 양면 원형 돌출 간판
local function roundBlade(
	f: Dress.Face,
	u: number,
	v: number,
	diam: number,
	board: Color3,
	labels: { Dress.Label },
	wOff: number?
)
	local baseW = wOff or 0
	local disc = Dress.box(f, "RoundBlade", u, v, baseW + 0.2 + diam / 2, 0.14, diam, diam, {
		color = board,
	})
	disc.Shape = Enum.PartType.Cylinder
	Dress.box(f, "RoundArm", u, v, baseW + 0.1, 0.05, 0.05, 0.24, {
		color = rgb(164, 168, 172),
		material = METAL,
	})
	for _, s in { -1, 1 } do
		Dress.sign({
			cf = disc.CFrame * CFrame.Angles(0, s * math.pi / 2, 0),
			width = 1,
			parent = f.parent,
		}, 0, 0, 0.08, diam * 0.84, diam * 0.7, nil, labels)
	end
end

-- 간판 상단 투광등 암(overhead sign lamps)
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
		Dress.box(f, "SignLampArm", lu, vTop + 0.08, w + 0.18, 0.04, 0.04, 0.42, darkM)
		Dress.box(f, "SignLampHead", lu, vTop + 0.04, w + 0.36, 0.16, 0.08, 0.12, darkM)
	end
end

-- 에어컨 실외기 + L브래킷 + 팬 + 냉매 호스
local function addACUnit(f: Dress.Face, u: number, v: number, wOff: number?, bracket: boolean?)
	local wz = wOff or 0.02
	local bodyLook: Dress.Look = { color = rgb(218, 216, 210), material = METAL }
	local steel: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
	if bracket ~= false then
		for _, s in { -0.28, 0.28 } do
			Dress.box(f, "ACBracketH", u + s, v - 0.34, wz + 0.22, 0.04, 0.04, 0.44, steel)
			Dress.box(f, "ACBracketV", u + s, v - 0.48, wz + 0.03, 0.04, 0.32, 0.04, steel)
		end
	end
	Dress.box(f, "ACUnit", u, v, wz + 0.22, 0.8, 0.62, 0.34, bodyLook)
	local fan = Dress.box(f, "ACFan", u - 0.15, v, wz + 0.4, 0.02, 0.44, 0.44, {
		color = rgb(44, 48, 52),
		material = METAL,
	})
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(
		f,
		"ACHose",
		u + 0.45,
		v - 0.04,
		wz + 0.1,
		0.055,
		0.52,
		0.055,
		{ color = rgb(48, 50, 54) }
	)
	Dress.box(
		f,
		"ACHoseIn",
		u + 0.45,
		v + 0.2,
		wz + 0.06,
		0.06,
		0.06,
		0.14,
		{ color = rgb(48, 50, 54) }
	)
end

-- 우수관(선홈통) + 호퍼 + 밴드 + 엘보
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
	Dress.box(f, "PipeHopper", u, v1 - 0.12, wz + 0.02, 0.18, 0.18, 0.16, pl)
	for _, k in { 0.22, 0.55, 0.85 } do
		Dress.box(f, "PipeClamp", u, v0 + (v1 - v0) * k, wz - 0.02, 0.13, 0.04, 0.11, {
			color = INK,
			material = METAL,
		})
	end
	Dress.box(f, "PipeElbow", u, v0 + 0.12, wz + 0.08, 0.1, 0.12, 0.18, pl)
end

-- 도시가스 배관 + 보호대 + 가스·전기 계량기 + 통신 단자함
local function addUtilityStack(f: Dress.Face, u: number, v0: number, v1: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.05
	local yel: Dress.Look = { color = GAS_YELLOW, material = METAL }
	local boxL: Dress.Look = { color = rgb(184, 188, 192), material = METAL }
	Dress.box(f, "GasPipe", u, (v0 + v1) / 2, wz, 0.055, v1 - v0, 0.055, yel)
	Dress.box(f, "GasGuard", u, v0 + 0.65, wz + 0.02, 0.12, 1.3, 0.1, yel)
	Dress.box(f, "GasMeter", u + 0.22, v0 + 1.52, wz + 0.06, 0.28, 0.34, 0.18, boxL)
	Dress.box(f, "ElectricMeter", u + 0.56, v0 + 1.62, wz + 0.04, 0.34, 0.44, 0.16, {
		color = rgb(202, 204, 200),
		material = METAL,
	})
	Dress.box(f, "CableBox", u + 0.56, v0 + 2.15, wz + 0.04, 0.26, 0.28, 0.12, {
		color = rgb(164, 168, 174),
		material = METAL,
	})
end

-- 스테인리스 후드 환기구
local function addVentCap(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.02) + 0.06
	Dress.box(f, "VentCap", u, v, wz, 0.24, 0.22, 0.14, {
		color = rgb(188, 192, 198),
		material = METAL,
		reflect = 0.22,
	})
end

-- 방범 CCTV 카메라(브래킷 + 하우징 + 렌즈)
local function addCCTV(f: Dress.Face, u: number, v: number, wOff: number?)
	local wz = (wOff or 0.04) + 0.14
	Dress.box(f, "CCTVArm", u, v, wz - 0.08, 0.05, 0.05, 0.22, { color = INK, material = METAL })
	Dress.box(
		f,
		"CCTVBody",
		u,
		v - 0.02,
		wz + 0.06,
		0.12,
		0.12,
		0.26,
		{ color = WHITE, material = METAL }
	)
	Dress.box(f, "CCTVLens", u, v - 0.02, wz + 0.2, 0.08, 0.08, 0.03, { color = INK })
end

-- 우편함 뭉치
local function addMailboxBank(
	f: Dress.Face,
	u: number,
	v: number,
	count: number,
	color: Color3,
	wOff: number?
)
	local wz = (wOff or 0.06) + 0.06
	local ml: Dress.Look = { color = color, material = METAL }
	for i = 1, count do
		local py = v - (i - 1) * 0.15
		Dress.box(f, "Mailbox", u, py, wz, 0.36, 0.12, 0.12, ml)
		Dress.box(f, "MailSlot", u, py + 0.02, wz + 0.065, 0.26, 0.025, 0.01, { color = INK })
	end
end

-- 화분 + MeshTemplates.placeShrub(유효한 ShrubKind 만 사용)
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
	local potW = math.max(0.28, potH * 0.85)
	Dress.box(f, "PlantPot", u, vBase + potH / 2, w, potW, potH, potW, {
		color = potCol,
		material = CONCRETE,
	})
	local topCf = f.cf * CFrame.new(V(u, vBase + potH - 0.04, w) * SPM)
	local posM = topCf.Position / SPM
	local lv = topCf.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = V(potW * 1.35, folH, potW * 1.35),
		yawRad = math.atan2(-lv.X, -lv.Z),
		kind = kind,
		role = "LandmarkPotPlant",
		name = "PotFoliage",
		canCollide = false,
		castShadow = false,
	})
end

-- 옥상 설비: 계단실 옥탑(stair head) + 스테인리스 물탱크(water tank) + 선택형 옥상 난간(ParapetRail)
local function addRoofGear(
	b: Dress.Building,
	top: number,
	stairLook: Dress.Look,
	capCol: Color3,
	opts: { stairU: number, tankU: number, rail: boolean? }
)
	local F = b.front
	local sw = math.min(2.8, b.W * 0.28)
	local sd = math.min(3.2, b.D * 0.34)
	local su = opts.stairU
	local d0 = b.D - sd - 0.85
	local d1 = b.D - 0.85
	Dress.mass(F, "StairHead", su - sw / 2, su + sw / 2, top, top + 2.45, d0, d1, stairLook)
	Dress.box(F, "StairHeadCap", su, top + 2.52, -(d0 + d1) / 2, sw + 0.22, 0.14, sd + 0.22, {
		color = capCol,
		material = METAL,
	})
	Dress.box(F, "StairHeadDoor", su, top + 1.05, -d0 + 0.02, 0.92, 2.02, 0.06, {
		color = rgb(146, 150, 154),
		material = METAL,
	})
	Dress.box(F, "StairHeadVent", su + sw * 0.32, top + 1.85, -d0 + 0.03, 0.28, 0.26, 0.08, {
		color = rgb(186, 190, 194),
		material = METAL,
	})
	-- 스테인리스 원통 물탱크
	local tu, td = opts.tankU, -(b.D * 0.62)
	local steel: Dress.Look = { color = rgb(192, 196, 202), material = METAL, reflect = 0.28 }
	Dress.box(F, "TankStand", tu, top + 0.26, td, 1.38, 0.52, 1.38, {
		color = rgb(78, 82, 88),
		material = METAL,
	})
	local tank = Dress.box(F, "WaterTank", tu, top + 1.24, td, 1.55, 1.4, 1.4, steel)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(F, "TankHatch", tu, top + 2.06, td, 0.46, 0.14, 0.46, steel)
	if opts.rail then
		weldedRail(F, "ParapetRail", 0, top + 0.52, -0.14, b.W - 1.2, 0.68, 12, {
			color = rgb(156, 160, 166),
			material = METAL,
		}, false, false)
	end
end

-- 1) 강남1길 67: 회색 화강석(d84a1fb 600mm 자동 줄눈) + 북서 45° 모깎기 + 1층 짙은 벽돌 기단 + 흰 알루미늄 파시아 + 북동 3층 유리 계단실
Gangnam1And6["강남1길 67"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local strayCanopy = model:FindFirstChild("FacadeCanopy")
	if strayCanopy then
		strayCanopy:Destroy()
	end

	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local TOP, CUT = 10.6, 3.0

	-- greyPanel 은 granite_panel(600mm PBR 줄눈 자동 표시 → 수동 줄눈 0!)
	local greyPanel: Dress.Look = { color = rgb(138, 136, 138), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(44, 34, 30), family = "brick_red" }
	local darkSouth: Dress.Look = { color = rgb(54, 46, 44), family = "tile_dark" }
	local fasciaW: Dress.Look = { color = rgb(236, 238, 240), family = "metal_panel" }
	local quoinDark: Dress.Look = { color = rgb(56, 54, 56), family = "slate_stone" }
	local quoinLight: Dress.Look = { color = rgb(184, 182, 182), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local glassTint = rgb(74, 108, 114)

	-- 2~3층 본체(북서 모서리 45° 모깎기)
	local C = Dress.cutMass(F, "Body", -h, h, 3.4, TOP, b.D, CUT, greyPanel)

	-- 1층 실내(ShopFloor/ShopFit 호환): 모깎기 안쪽으로 다듬고 출입문을 실제 북서 코너(C)로 유지
	local floorColor = rgb(190, 180, 166)
	local ceilColor = rgb(240, 236, 230)
	local floorMat = WOOD
	local toRemove: { Instance } = {}
	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end
		local cname = child.Name
		if
			cname == "ShellFrontPierR"
			or cname == "ShellFrontHeader"
			or cname == "StorefrontCollider_1"
			or cname == "StorefrontCollider_2"
			or cname == "EntranceDoorFrame"
			or cname == "EntranceHandle"
			or cname == "EntranceStep"
		then
			table.insert(toRemove, child)
		elseif cname == "EntranceDoorGlass" then
			child.Size = V(1.86, 2.24, 0.04) * SPM
			child.CFrame = C.cf * CFrame.new(V(0, 1.14, 0.08) * SPM)
			child.CanCollide = false
		elseif cname == "ShopFloor" then
			floorColor = child.Color
			floorMat = child.Material
			local keepD = math.max(1.0, b.D - CUT - 0.2)
			local pos = (F.cf * CFrame.new(V(0, 0.02, -(CUT + b.D - 0.2) / 2) * SPM)).Position
			child.Size = V(b.W - 0.4, 0.04, keepD) * SPM
			child.CFrame = CFrame.new(pos) * child.CFrame.Rotation
		elseif cname == "ShopCeiling" then
			ceilColor = child.Color
			local keepD = math.max(1.0, b.D - CUT - 0.2)
			local pos = (F.cf * CFrame.new(V(0, 3.185, -(CUT + b.D - 0.2) / 2) * SPM)).Position
			child.Size = V(b.W - 0.4, 0.03, keepD) * SPM
			child.CFrame = CFrame.new(pos) * child.CFrame.Rotation
		elseif
			cname == "ShellSideE"
			or cname == "ShellSideW"
			or cname == "ShopLiningL"
			or cname == "ShopLiningR"
		then
			local rel = F.cf:PointToObjectSpace(child.Position) / SPM
			if rel.X < -h * 0.5 then
				local isShell = string.find(cname, "^Shell") ~= nil
				local dEnd = if isShell then b.D else b.D - 0.2
				local len = math.max(0.5, dEnd - CUT)
				local xPos = if isShell then -h + 0.1 else -h + 0.215
				local thick = if isShell then 0.2 else 0.03
				child.Size = V(thick, child.Size.Y / SPM, len) * SPM
				child.CFrame = F.cf * CFrame.new(V(xPos, rel.Y, -(CUT + dEnd) / 2) * SPM)
			end
		elseif cname == "WallShelf" or cname == "WallShelfGoods" then
			local rel = F.cf:PointToObjectSpace(child.Position) / SPM
			if rel.X < 0 then
				local d0 = CUT + 0.4
				local d1 = b.D - 1.2
				if d1 > d0 + 0.5 then
					local len = d1 - d0
					child.Size = V(child.Size.X / SPM, child.Size.Y / SPM, len) * SPM
					child.CFrame = F.cf * CFrame.new(V(rel.X, rel.Y, -(d0 + d1) / 2) * SPM)
				end
			end
		elseif cname == "DisplayTable" or cname == "DisplayGoods" then
			local rel = F.cf:PointToObjectSpace(child.Position) / SPM
			if rel.Z > -5.1 then
				child.CFrame = F.cf * CFrame.new(V(rel.X, rel.Y, -5.5) * SPM)
			end
		end
	end
	for _, dead in toRemove do
		dead:Destroy()
	end
	-- 모깎기 앞쪽 바닥·천장 빈틈 메우기(실내 보행 연속성)
	local floorLook: Dress.Look = { color = floorColor, material = floorMat }
	local ceilLook: Dress.Look = { color = ceilColor }
	Dress.mass(F, "ShopFloorFront", -h + CUT, h - 0.2, 0, 0.04, 0.04, CUT, floorLook)
	local chamferC = CUT - 0.04
	local floorWedge = Instance.new("WedgePart")
	floorWedge.Name = "ShopFloorChamfer"
	floorWedge.Anchored = true
	floorWedge.CanCollide = true
	floorWedge.CanTouch = false
	floorWedge.Size = V(0.04, chamferC, chamferC) * SPM
	floorWedge.CFrame = F.cf
		* CFrame.fromMatrix(
			V(-h + 0.04 + chamferC / 2, 0.02, -0.04 - chamferC / 2) * SPM,
			Vector3.yAxis,
			Vector3.zAxis,
			Vector3.xAxis
		)
	floorWedge.Color = floorColor
	floorWedge.Material = floorMat
	floorWedge.Parent = b.folder
	Dress.box(
		F,
		"ShopCeilFront",
		(-h + CUT + h - 0.2) / 2,
		3.185,
		-(0.04 + CUT) / 2,
		b.W - CUT - 0.2,
		0.03,
		CUT - 0.04,
		ceilLook
	)
	local ceilWedge = floorWedge:Clone()
	ceilWedge.Name = "ShopCeilChamfer"
	ceilWedge.CanCollide = false
	ceilWedge.Size = V(0.03, chamferC, chamferC) * SPM
	ceilWedge.CFrame = F.cf
		* CFrame.fromMatrix(
			V(-h + 0.04 + chamferC / 2, 3.185, -0.04 - chamferC / 2) * SPM,
			Vector3.yAxis,
			Vector3.zAxis,
			Vector3.xAxis
		)
	ceilWedge.Color = ceilColor
	ceilWedge.Material = Enum.Material.SmoothPlastic
	ceilWedge.Parent = b.folder

	-- 1층 짙은 갈흑색 벽돌 기단(F·C·L) + 출입문(C 가운데 2.08m) 개방 + 디테일(푸시플레이트·매트·디딤단·셔터박스)
	Dress.box(
		F,
		"BrickBaseF",
		(-h + CUT + h) / 2,
		1.19,
		0.08,
		b.W - CUT,
		2.38,
		0.18,
		darkBrick,
		true
	)
	for _, s in { -1, 1 } do
		Dress.box(
			C,
			"BrickPierC",
			s * (C.width / 2 - 0.14),
			1.19,
			0.08,
			0.28,
			2.38,
			0.18,
			darkBrick,
			true
		)
		Dress.box(
			C,
			"ShopSidelightC",
			s * 1.48,
			1.18,
			0.07,
			0.82,
			2.22,
			0.03,
			{ color = rgb(44, 60, 64), reflect = 0.18 },
			true
		)
		Dress.box(
			C,
			"DoorJambC",
			s * 1.04,
			1.16,
			0.11,
			0.08,
			2.32,
			0.12,
			{ color = rgb(166, 170, 174), material = METAL }
		)
		Dress.box(
			C,
			"DoorHandleC",
			s * 0.11,
			1.14,
			0.14,
			0.04,
			0.62,
			0.05,
			{ color = rgb(228, 230, 232), material = METAL }
		)
		Dress.box(
			C,
			"PushPlateC",
			s * 0.24,
			1.14,
			0.11,
			0.11,
			0.34,
			0.015,
			{ color = rgb(214, 218, 222), material = METAL }
		)
		-- 쇼윈도 안쪽 깔끔한 그래픽 안내 보드(전화번호·상표 로고 없음)
		Dress.box(C, "PosterBoardC", s * 1.48, 1.12, 0.095, 0.64, 1.25, 0.02, {
			color = if s < 0 then rgb(216, 224, 234) else rgb(232, 226, 222),
		})
		Dress.box(C, "PosterStripeC", s * 1.48, 1.54, 0.11, 0.56, 0.24, 0.012, {
			color = if s < 0 then rgb(54, 78, 146) else rgb(174, 52, 58),
		})
	end
	Dress.box(C, "DoorHeadC", 0, 2.3, 0.11, C.width - 0.4, 0.1, 0.12, {
		color = rgb(166, 170, 174),
		material = METAL,
	})
	Dress.box(C, "ShutterBoxC", 0, 2.48, 0.15, C.width - 0.3, 0.22, 0.2, {
		color = rgb(146, 150, 154),
		material = METAL,
	})
	local matC = Dress.box(C, "WelcomeMatC", 0, 0.025, 0.44, 1.45, 0.025, 0.58, {
		color = rgb(44, 46, 50),
		material = Enum.Material.Fabric,
	})
	matC.CastShadow = false
	Dress.box(C, "EntryThresholdC", 0, 0.03, 0.18, 2.15, 0.06, 0.34, {
		color = rgb(156, 154, 150),
		family = "granite_panel",
	})

	-- L 면(북쪽, 강남5길): 서쪽 상가 통유리 + 실측 '최신스마트폰 / 비싼요금제? / 행사중' + 동쪽 풀높이 계단실
	local nu = d - CUT
	Dress.box(L, "BrickBaseL", (-d + nu) / 2, 1.19, 0.08, b.D - CUT, 2.38, 0.18, darkBrick, true)
	local lWin0, lWin1 = nu - 4.15, nu - 0.22
	Dress.box(L, "ShopGlassL", (lWin0 + lWin1) / 2, 1.2, 0.175, lWin1 - lWin0, 2.14, 0.03, {
		color = rgb(40, 52, 58),
		reflect = 0.18,
	})
	for i = 0, 4 do
		Dress.box(
			L,
			"ShopMullionL",
			lWin0 + (lWin1 - lWin0) * i / 4,
			1.2,
			0.195,
			0.06,
			2.18,
			0.06,
			{
				color = rgb(52, 54, 58),
				material = METAL,
			}
		)
	end
	Dress.box(L, "ShopHeadL", (lWin0 + lWin1) / 2, 2.27, 0.195, lWin1 - lWin0, 0.07, 0.08, {
		color = rgb(52, 54, 58),
		material = METAL,
	})
	-- 실측 창문 홍보 배너(2z304DNrKn:172, 상표/전화번호 제외)
	Dress.sign(L, nu - 1.7, 1.38, 0.21, 1.05, 1.28, rgb(236, 236, 240), {
		{
			text = "최신스마트폰",
			color = rgb(42, 52, 124),
			y = 0.26,
			sy = 0.24,
			thick = 0.02,
		},
		{ text = "비싼요금제?", color = rgb(196, 46, 52), y = 0.56, sy = 0.24, thick = 0.02 },
		{ text = "행사중", color = INK, y = 0.82, sy = 0.22 },
	}, { lit = false })
	for _, px in { nu - 3.65, nu - 2.7, nu - 0.72 } do
		Dress.box(L, "ShopPosterL", px, 1.18, 0.2, 0.72, 1.28, 0.015, {
			color = if px < nu - 3 then rgb(228, 224, 214) else rgb(58, 72, 108),
		})
	end
	-- 북쪽 동편 1~3층 풀높이 유리 계단실 탑 + 1층 현관·우편함·키패드(2z304DNrKn:172 실측!)
	local stairLU = -d + 1.48
	Dress.box(
		L,
		"UpperEntryFrame",
		stairLU,
		1.18,
		0.175,
		1.6,
		2.38,
		0.04,
		{ color = INK, material = METAL }
	)
	Dress.box(L, "UpperEntryDoor", stairLU, 1.18, 0.2, 1.45, 2.28, 0.03, {
		color = rgb(40, 56, 62),
		reflect = 0.2,
	})
	Dress.box(
		L,
		"UpperEntryStile",
		stairLU,
		1.18,
		0.208,
		0.05,
		2.28,
		0.035,
		{ color = INK, material = METAL }
	)
	Dress.box(L, "UpperEntryHandle", stairLU + 0.35, 1.12, 0.23, 0.04, 0.52, 0.04, {
		color = rgb(206, 210, 214),
		material = METAL,
	})
	Dress.box(
		L,
		"UpperKeypad",
		stairLU - 0.9,
		1.32,
		0.2,
		0.12,
		0.22,
		0.04,
		{ color = INK, material = METAL }
	)
	addMailboxBank(L, stairLU + 1.05, 1.55, 4, rgb(186, 190, 194), 0.16)
	local matL = Dress.box(L, "UpperEntryMat", stairLU, 0.025, 0.42, 1.1, 0.025, 0.48, {
		color = rgb(44, 46, 50),
		material = Enum.Material.Fabric,
	})
	matL.CastShadow = false
	-- 2~3층 풀높이 청록 유리 커튼월 계단탑(실측 2z304DNrKn:172)
	Dress.window(L, stairLU, 7.05, 2.1, 6.45, {
		frame = INK,
		glass = rgb(68, 114, 124),
		cols = 3,
		rows = 6,
		w = 0.04,
	})
	for _, sv in { 3.9, 7.15 } do
		Dress.box(L, "StairSpandrel", stairLU, sv, 0.12, 2.18, 0.34, 0.08, {
			color = rgb(42, 46, 52),
			material = METAL,
		})
	end

	-- F 면(서쪽, 강남1길): 1층 짙은 벽돌 속 가로 2칸 창 + 창턱 + 홍보 카드
	local fwU = 0.65
	win(F, fwU, 1.48, 2.38, 1.16, {
		frame = INK,
		glass = rgb(50, 56, 60),
		cols = 2,
		rows = 2,
		w = 0.15,
		sill = rgb(86, 84, 82),
	})
	for _, s in { -0.58, 0.58 } do
		Dress.box(F, "ShopWindowPoster", fwU + s, 1.64, 0.245, 0.98, 0.56, 0.015, {
			color = rgb(234, 232, 228),
		})
	end

	-- 1층을 감싸는 흰 알루미늄 복합판 파시아(metal_panel 패널 분할선 포함, SKT 'T' 상표 로고 생략)
	local fSpan = b.W - CUT
	Dress.box(
		F,
		"WhiteFasciaF",
		(-h + CUT - 0.11 + h + 0.06) / 2,
		3.12,
		0.16,
		fSpan + 0.17,
		1.46,
		0.22,
		fasciaW
	)
	Dress.box(C, "WhiteFasciaC", 0, 3.12, 0.16, C.width + 0.22, 1.46, 0.22, fasciaW)
	Dress.box(
		L,
		"WhiteFasciaL",
		(-d + 2.55 + nu + 0.11) / 2,
		3.12,
		0.16,
		b.D - CUT - 2.45,
		1.46,
		0.22,
		fasciaW
	)
	for _, fu in { -0.4, 1.4, 3.2 } do
		Dress.box(
			F,
			"FasciaSeamF",
			fu,
			3.12,
			0.275,
			0.016,
			1.44,
			0.01,
			{ color = rgb(194, 196, 200) }
		)
	end
	for _, cu in { -1.0, 1.0 } do
		Dress.box(
			C,
			"FasciaSeamC",
			cu,
			3.12,
			0.275,
			0.016,
			1.44,
			0.01,
			{ color = rgb(194, 196, 200) }
		)
	end
	for _, lu in { -1.8, 0.0, 1.8 } do
		Dress.box(
			L,
			"FasciaSeamL",
			lu,
			3.12,
			0.275,
			0.016,
			1.44,
			0.01,
			{ color = rgb(194, 196, 200) }
		)
	end
	-- 파시아 위 얇은 회색 물끊기 후레싱 + 코너 작은 붉은 빈 박스(로고 없음)
	local capGrey: Dress.Look = { color = rgb(168, 170, 174), material = METAL }
	Dress.box(
		F,
		"FasciaCapF",
		(-h + CUT - 0.12 + h + 0.08) / 2,
		3.87,
		0.18,
		fSpan + 0.2,
		0.05,
		0.26,
		capGrey
	)
	Dress.box(C, "FasciaCapC", 0, 3.87, 0.18, C.width + 0.26, 0.05, 0.26, capGrey)
	Dress.box(
		L,
		"FasciaCapL",
		(-d + 2.55 + nu + 0.12) / 2,
		3.87,
		0.18,
		b.D - CUT - 2.42,
		0.05,
		0.26,
		capGrey
	)
	Dress.box(C, "SmallRedBox", -C.width / 2 + 0.18, 3.05, 0.3, 0.44, 0.36, 0.08, {
		color = rgb(174, 46, 52),
	})

	-- 북서 모깎기 양 모서리의 짙은 가로 코너 장식석(6단) + 남서 모서리 밝은 코너 장식
	for i = 0, 5 do
		local qv = 5.45 + i * 0.68
		Dress.box(F, "QuoinDark", -h + CUT + 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(C, "QuoinDark", C.width / 2 - 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(C, "QuoinDark", -C.width / 2 + 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(L, "QuoinDark", nu - 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(R, "QuoinLight", -d + 0.18, 4.4 + i * 0.95, 0.08, 0.34, 0.42, 0.05, quoinLight)
	end

	-- 2~3층 창문(화강석 창턱 + 빗물 얼룩)과 실물 간판(전화번호 제외)
	win(F, fwU, 4.95, 2.35, 1.32, { frame = INK, glass = glassTint, cols = 2, rows = 2 })
	Dress.sign(F, fwU - 0.58, 5.05, 0.13, 1.05, 0.72, rgb(232, 232, 228), {
		{ text = "초·중·고", color = INK, sy = 0.66, thick = 0.02 },
	})
	Dress.sign(F, fwU + 0.58, 5.05, 0.13, 1.05, 0.72, rgb(232, 232, 228), {
		{ text = "수학전문", color = rgb(118, 44, 44), sy = 0.66, thick = 0.02 },
	})
	win(F, -0.35, 8.5, 0.76, 0.76, { frame = INK, glass = glassTint, cols = 1 })
	addVentCap(F, 2.4, 8.2, 0.02)
	addCCTV(F, -h + CUT + 0.45, 3.92, 0.18)

	-- C 면(45° 북서 코너): 2층 4칸 창 + '권민성 수학' + 3층 3개 비대칭 창
	win(C, 0, 4.95, 3.25, 1.32, { frame = INK, glass = glassTint, cols = 4, rows = 2 })
	Dress.sign(C, 0.35, 5.02, 0.13, 0.74, 0.68, rgb(236, 236, 232), {
		{ text = "초·중·고", color = INK, sy = 0.56, thick = 0.02 },
	})
	Dress.sign(C, 1.18, 5.02, 0.13, 0.74, 0.68, rgb(236, 236, 232), {
		{ text = "수학전문", color = rgb(118, 44, 44), sy = 0.56, thick = 0.02 },
	})
	Dress.box(C, "MathBar", 0.72, 5.98, 0.08, 1.85, 0.34, 0.08, {
		color = rgb(34, 88, 56),
		material = METAL,
	})
	Dress.sign(C, -0.05, 6.08, 0.15, 3.1, 0.96, nil, {
		{ text = "대구과학고 · 경북대 졸업", color = INK, y = 0.18, sy = 0.24 },
		{
			text = '권민성 <font color="#F0E654">수학</font>',
			color = INK,
			y = 0.64,
			sy = 0.62,
			stroke = WHITE,
			thick = 0.02,
		},
	})
	win(C, 0.65, 8.15, 1.55, 1.45, { frame = INK, glass = glassTint, cols = 2 })
	win(C, -0.68, 8.15, 0.86, 1.45, { frame = INK, glass = glassTint, cols = 1 })
	win(C, -1.62, 8.05, 0.42, 1.02, { frame = INK, glass = glassTint, cols = 1 })

	-- L 면(북쪽, 강남5길): 2층 4칸 창 + 'Home sketch' 간판(투광등), 3층 'NEAT ENGLISH' + 'BOB'
	win(L, 0.55, 4.95, 3.7, 1.35, { frame = INK, glass = glassTint, cols = 4 })
	Dress.box(L, "SignCaseL", 0.55, 6.2, 0.14, 3.82, 1.0, 0.18, {
		color = rgb(206, 208, 212),
		material = METAL,
	})
	Dress.sign(L, 0.55, 6.2, 0.25, 3.7, 0.9, rgb(236, 238, 240), {
		{ text = "Home sketch", color = rgb(52, 54, 62), y = 0.38, sy = 0.58, thick = 0.02 },
		{ text = "홈 스케치 인테리어(2층)", color = rgb(90, 92, 98), y = 0.8, sy = 0.22 },
	})
	signLamps(L, 0.55, 6.72, 0.14, 3.4, 2)
	win(L, 0.55, 8.15, 2.35, 1.32, { frame = INK, glass = glassTint, cols = 2 })
	Dress.sign(L, 0.55, 8.15, 0.13, 1.15, 0.85, rgb(238, 238, 242), {
		{ text = "NEAT", color = rgb(44, 68, 128), y = 0.4, sy = 0.58, thick = 0.02 },
		{ text = "ENGLISH", color = rgb(176, 48, 56), y = 0.78, sy = 0.24 },
	})
	Dress.sign(L, 0.55, 9.52, 0.1, 2.15, 0.84, nil, {
		{
			text = '<font color="#4E8CC8">B</font><font color="#E69A42">O</font><font color="#C85A9A">B</font>',
			color = WHITE,
			sy = 0.9,
			stroke = WHITE,
			thick = 0.03,
		},
	})
	addVentCap(L, -1.8, 6.2, 0.02)
	addCCTV(L, stairLU + 1.2, 3.15, 0.16)

	-- R 면(남쪽): 짙은 갈회색 벽 + 층별 창(창턱·얼룩) + 실외기 선반(브래킷·호스) + 우수관·가스관·주차장
	Dress.box(R, "SouthSkin", 0, TOP / 2, 0.06, b.D, TOP, 0.12, darkSouth)
	for _, sv in { 2.2, 5.4, 8.6 } do
		for _, su in { -d + 2.5, 0.8, d - 2.3 } do
			win(R, su, sv, 1.32, 1.25, {
				frame = rgb(196, 198, 200),
				glass = glassTint,
				cols = 2,
				w = 0.1,
			})
		end
	end
	for _, lv in { 3.55, 6.8 } do
		Dress.box(R, "ACLedge", 1.8, lv, 0.4, 5.4, 0.16, 0.7, {
			color = rgb(130, 128, 126),
			family = "painted_concrete",
		})
		for _, au in { 0.4, 2.3 } do
			addACUnit(R, au, lv + 0.4, 0.16, false)
		end
	end
	addDownpipe(R, -d + 0.65, 0.1, TOP, INK, 0.12)
	addUtilityStack(R, d - 1.2, 0.1, 6.5, 0.12)
	Dress.box(R, "ParkingFloor", 0.4, 0.03, 1.2, b.D - 0.4, 0.04, 2.3, {
		color = rgb(104, 134, 114),
		family = "painted_concrete",
	})
	Dress.box(R, "ParkingCurb", 0.4, 0.06, 2.36, b.D - 0.4, 0.08, 0.12, {
		color = rgb(164, 162, 158),
		material = CONCRETE,
	})

	-- B 면(동쪽 뒤편): 빈 벽 금지(창·창턱·얼룩·우수관·배기구)
	Dress.wall(B, "BackWall", -h, h, 0, 3.4, 0.12, darkSouth)
	Dress.box(B, "BackUpper", 0, (3.4 + TOP) / 2, 0.04, b.W, TOP - 3.4, 0.08, darkSouth)
	for _, bv in { 5.4, 8.6 } do
		for _, bu in { -2.4, 2.4 } do
			win(B, bu, bv, 1.4, 1.2, { frame = INK, glass = glassTint, cols = 2, w = 0.06 })
		end
	end
	addDownpipe(B, h - 0.35, 0.1, TOP, PIPE_GRAY, 0.08)
	addVentCap(B, 0, 5.4, 0.08)

	-- 옥상: 짙은 먹색 금속 처마 띠 + 모깎기 파라펫 + 옥탑 계단실·물탱크
	Dress.cutMass(F, "Parapet", -h, h, TOP, TOP + 0.35, b.D, CUT, roofDark)
	Dress.box(
		F,
		"RoofEaveF",
		(-h + CUT + h) / 2,
		TOP + 0.25,
		0.16,
		fSpan + 0.35,
		0.56,
		0.42,
		roofDark
	)
	Dress.box(C, "RoofEaveC", 0, TOP + 0.25, 0.16, C.width + 0.55, 0.56, 0.42, roofDark)
	Dress.box(
		L,
		"RoofEaveL",
		(-d + nu) / 2,
		TOP + 0.25,
		0.16,
		b.D - CUT + 0.35,
		0.56,
		0.42,
		roofDark
	)
	Dress.box(R, "RoofEaveR", 0, TOP + 0.25, 0.16, b.D + 0.35, 0.56, 0.42, roofDark)
	addRoofGear(b, TOP, greyPanel, rgb(40, 42, 46), { stairU = -1.6, tankU = 2.0 })

	-- 파란 건물번호판 67(남서 모서리 R 면 끝)
	Dress.plate(R, -d + 0.25, "67")
end

-- 2) 강남6길 9 키위학원: 연회색 화강석(d84a1fb 자동 줄눈, 수동 줄눈 0) + 곡면 녹색 유리 계단실 + 줄무늬 포털 + 동측 테라코타 띠
Gangnam1And6["강남6길 9"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 2.05 })
	if not b then
		return
	end
	local oldStep = model:FindFirstChild("EntranceStep")
	if oldStep then
		oldStep:Destroy()
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 2.05

	-- stone 은 granite_panel(PBR 600mm 줄눈 자동 적용 → 수동 joints 제거, 음영 톤 156,152,148!)
	-- portalStone 은 가로 홈(PortalGroove)이 있으므로 concrete_warm 사용(이중 줄눈 방지)
	local stone: Dress.Look = { color = rgb(156, 152, 148), family = "granite_panel" }
	local eastBand: Dress.Look = { color = rgb(154, 110, 104), family = "granite_panel" }
	local portalStone: Dress.Look = { color = rgb(198, 196, 190), family = "concrete_warm" }
	local drumGlass: Dress.Look = { color = rgb(78, 134, 126), reflect = 0.28 }
	local ribGlass = rgb(88, 138, 128)
	local frameGrey = rgb(94, 102, 104)
	local greenBrand = rgb(92, 164, 58)
	local deckWood: Dress.Look = { color = rgb(64, 42, 34), material = WOOD }

	-- 2~3층 본체 + 1층 외벽(정렬된 4개 개구부, door=2.05 100% 개방)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -6.15, u1 = -4.15, v0 = 0.02, v1 = 2.45 },
		{ u0 = -3.25, u1 = 0.25, v0 = 0.88, v1 = 2.4 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = 3.85, u1 = 6.35, v0 = 0.88, v1 = 2.4 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 좌측 골목 흰 목재 피켓 대문(xV6a7YdvtA:352 실측, 7번지까지 2.1m 틈새 안쪽 배치)
	weldedRail(F, "AlleyPicketGate", -h - 0.72, 0.04, 0.05, 1.38, 1.15, 9, {
		color = rgb(236, 236, 232),
		material = WOOD,
	}, true, false)

	-- 좌측 계단실 현관(1층: 손잡이·매트·키패드·우편함) + 곡면 녹색 유리 계단실 드럼(2~3층)
	local drumU = -5.15
	Dress.box(F, "StairLobbyGlass", drumU, 1.24, 0.04, 1.96, 2.4, 0.04, {
		color = rgb(44, 62, 62),
		reflect = 0.16,
	})
	for _, su in { drumU - 0.96, drumU, drumU + 0.96 } do
		Dress.box(F, "StairDoorBar", su, 1.24, 0.09, 0.06, 2.4, 0.06, {
			color = rgb(146, 150, 154),
			material = METAL,
		})
	end
	Dress.box(F, "StairDoorHandle", drumU - 0.14, 1.12, 0.14, 0.035, 0.5, 0.04, {
		color = rgb(212, 216, 220),
		material = METAL,
	})
	Dress.box(
		F,
		"StairKeypad",
		drumU - 1.12,
		1.32,
		0.18,
		0.11,
		0.22,
		0.04,
		{ color = INK, material = METAL }
	)
	local stairMat = Dress.box(F, "StairMat", drumU - 0.45, 0.02, 0.42, 0.92, 0.025, 0.48, {
		color = rgb(44, 46, 50),
		material = Enum.Material.Fabric,
	})
	stairMat.CastShadow = false
	Dress.sign(F, drumU + 0.48, 1.22, 0.12, 0.84, 1.65, rgb(192, 214, 198), {
		{ text = "키위", color = rgb(52, 118, 48), y = 0.16, sy = 0.16, thick = 0.02 },
		{ text = "서울대\n박쌤수학", color = INK, y = 0.48, sy = 0.32, thick = 0.02 },
		{ text = "초단기 1등급 달성", color = rgb(70, 96, 54), y = 0.8, sy = 0.12 },
	})
	-- 5분할 반원 곡면 유리 드럼
	local segs = 5
	local arcR = 1.18
	local da = math.pi / segs
	local apothem = arcR * math.cos(da / 2)
	local chord = 2 * arcR * math.sin(da / 2) + 0.03
	for k = 0, segs - 1 do
		local am = -math.pi / 2 + da * (k + 0.5)
		local px = drumU + math.sin(am) * apothem
		local pz = math.cos(am) * apothem
		local segFace: Dress.Face = {
			cf = F.cf * CFrame.new(V(px, 0, pz) * SPM) * CFrame.Angles(0, am, 0),
			width = chord,
			parent = F.parent,
		}
		for _, gv in { 5.4, 8.65 } do
			Dress.box(segFace, "DrumGlass", 0, gv, 0, chord, 2.35, 0.05, drumGlass)
		end
		for _, sv in { 3.75, 7.0 } do
			Dress.box(segFace, "DrumBand", 0, sv, 0.02, chord + 0.03, 0.86, 0.1, stone)
		end
		Dress.box(segFace, "DrumBandTop", 0, 10.48, 0.02, chord + 0.03, 1.34, 0.1, stone)
		Dress.box(segFace, "DrumMullion", -chord / 2, 7.22, 0.04, 0.06, 7.55, 0.08, {
			color = rgb(138, 144, 146),
			material = METAL,
		})
		if k == segs - 1 then
			Dress.box(segFace, "DrumMullion", chord / 2, 7.22, 0.04, 0.06, 7.55, 0.08, {
				color = rgb(138, 144, 146),
				material = METAL,
			})
		end
		if k == 2 then
			local sash =
				Dress.box(segFace, "DrumHopper", 0, 8.05, 0.14, chord - 0.1, 0.56, 0.04, drumGlass)
			sash.CFrame *= CFrame.Angles(0.32, 0, 0)
		end
	end
	for _, dv in { 3.34, TOP + 0.52 } do
		local cap = Dress.box(F, "DrumCap", drumU, dv, 0.04, 0.14, arcR * 2, arcR * 2, stone)
		cap.Shape = Enum.PartType.Cylinder
		cap.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 1층 좌·우 학원 창문(창턱·얼룩 + 노란/보라 배너) + 낮은 흰 철제 울타리
	Dress.box(F, "RightWinBack", 5.8, 1.65, -0.05, 1.25, 1.56, 0.04, { color = rgb(54, 58, 62) })
	local winSpecs = {
		{
			u = -1.5,
			w = 3.5,
			title = "키위 영·수 전문학원",
			sub = "초등 · 중등 · 고등 차량운행",
		},
		{
			u = 5.1,
			w = 2.5,
			title = "키위 초등 공부방",
			sub = "영어·수학 맞춤 지도",
		},
	}
	for _, ws in winSpecs do
		win(F, ws.u, 1.64, ws.w, 1.52, {
			frame = frameGrey,
			glass = rgb(56, 74, 76),
			cols = if ws.w > 3 then 3 else 2,
			w = 0.08,
		})
		Dress.sign(F, ws.u, 1.88, 0.19, ws.w - 0.35, 0.42, rgb(228, 210, 82), {
			{ text = ws.title, color = rgb(62, 122, 46), sy = 0.72, thick = 0.02 },
		})
		Dress.sign(F, ws.u, 1.44, 0.19, ws.w - 0.35, 0.44, rgb(104, 96, 152), {
			{ text = ws.sub, color = WHITE, sy = 0.54 },
		})
	end
	local railLook: Dress.Look = { color = rgb(230, 232, 230), material = METAL }
	weldedRail(F, "WindowRailL", -1.5, 0.04, 0.28, 3.6, 0.82, 22, railLook, true, false)
	weldedRail(F, "WindowRailR", 5.1, 0.04, 0.28, 2.6, 0.82, 16, railLook, true, false)

	-- 중앙 흰 줄무늬 돌 현관 포털(출입문 u = door ±0.95 100% 개방 + 손잡이·푸시플레이트·매트·셔터박스)
	for _, s in { -1, 1 } do
		Dress.box(F, "PortalPier", door + s * 1.24, 1.44, 0.22, 0.54, 2.88, 0.42, portalStone, true)
		for gIdx = 0, 7 do
			Dress.box(
				F,
				"PortalGroove",
				door + s * 1.24,
				0.26 + gIdx * 0.34,
				0.435,
				0.56,
				0.025,
				0.02,
				{
					color = rgb(164, 162, 156),
				}
			)
		end
	end
	Dress.box(F, "PortalHead", door, 2.68, 0.22, 3.04, 0.42, 0.44, portalStone, true)
	Dress.box(F, "PortalCap", door, 2.91, 0.24, 3.16, 0.08, 0.52, {
		color = rgb(146, 144, 140),
		family = "granite_panel",
	})
	Dress.box(
		F,
		"DoorJambL",
		door - 0.96,
		1.24,
		0.12,
		0.07,
		2.45,
		0.1,
		{ color = frameGrey, material = METAL }
	)
	Dress.box(
		F,
		"DoorJambR",
		door + 0.96,
		1.24,
		0.12,
		0.07,
		2.45,
		0.1,
		{ color = frameGrey, material = METAL }
	)
	Dress.box(F, "DoorHandleR", door + 0.84, 1.12, 0.16, 0.04, 0.52, 0.05, {
		color = rgb(214, 218, 222),
		material = METAL,
	})
	Dress.box(F, "DoorPushR", door + 0.84, 1.12, 0.12, 0.1, 0.3, 0.015, {
		color = rgb(214, 218, 222),
		material = METAL,
	})
	Dress.box(F, "PortalDeck", door, 0.06, 0.46, 3.1, 0.12, 0.86, deckWood, true)
	local portalMat = Dress.box(F, "PortalMat", door + 0.25, 0.132, 0.52, 1.05, 0.024, 0.52, {
		color = rgb(44, 46, 50),
		material = Enum.Material.Fabric,
	})
	portalMat.CastShadow = false
	roundBlade(F, door - 1.15, 2.1, 0.5, WHITE, {
		{ text = "키위", color = greenBrand, y = 0.34, sy = 0.42, thick = 0.02 },
		{ text = "초등공부방", color = INK, y = 0.74, sy = 0.26 },
	}, 0.42)
	roundBlade(F, door + 1.15, 2.1, 0.5, WHITE, {
		{ text = "키위", color = greenBrand, y = 0.34, sy = 0.42, thick = 0.02 },
		{ text = "영수전문", color = INK, y = 0.74, sy = 0.26 },
	}, 0.42)
	Dress.sign(F, door - 0.52, 1.38, 0.1, 0.68, 0.86, nil, {
		{ text = "WeNeed", color = rgb(214, 72, 58), y = 0.22, sy = 0.24, thick = 0.02 },
		{
			text = "수포자없는 수학학원\n강남캠퍼스",
			color = WHITE,
			y = 0.66,
			sy = 0.42,
		},
	})

	-- 1층 메인 흰 가로 간판('키위학원', 투광등 3개, 전화번호 제외)
	Dress.box(F, "SignCase", 1.7, 3.28, 0.2, 6.96, 1.0, 0.22, {
		color = rgb(206, 208, 210),
		material = METAL,
	})
	Dress.sign(F, 1.7, 3.28, 0.33, 6.84, 0.9, rgb(238, 238, 236), {
		{
			text = '<font color="#5CA43A">키 위</font>  학 원',
			color = INK,
			y = 0.4,
			sy = 0.64,
			thick = 0.025,
		},
		{
			text = "뉴질랜드 유학 · 어학연수 상담",
			color = rgb(72, 74, 78),
			y = 0.82,
			sy = 0.22,
		},
	})
	signLamps(F, 1.7, 3.78, 0.18, 6.2, 3)

	-- 2~3층 녹색 띠창(연속 7칸 + 화강석 창턱 + 실측 열린 프로젝트 창 2개) + 사선 흰 배관 2줄
	for _, rv in { 5.4, 8.65 } do
		win(F, 1.5, rv, 9.4, 1.65, {
			frame = frameGrey,
			glass = ribGlass,
			cols = 7,
			rows = 2,
		})
	end
	for _, hu in { 2.2, 5.5 } do
		local hopper = Dress.box(F, "HopperSash2F", hu, 4.95, 0.18, 1.15, 0.58, 0.04, {
			color = ribGlass,
			reflect = 0.24,
		})
		hopper.CFrame *= CFrame.Angles(0.32, 0, 0)
	end
	for _, dp in { { u = 2.4, ang = -0.45 }, { u = -1.2, ang = 0.38 } } do
		local pipe = Dress.box(F, "DiagonalPipe", dp.u, 7.1, 0.08, 0.06, 2.2, 0.06, {
			color = rgb(224, 224, 220),
			material = METAL,
		})
		pipe.CFrame *= CFrame.Angles(0, 0, dp.ang)
	end
	addCCTV(F, -3.5, 2.95, 0.18)
	addDownpipe(F, h - 0.24, 0.1, TOP - 0.1, PIPE_GRAY, 0.16)

	-- 동쪽(+u) 모서리 세로 돌출 간판
	Dress.blade(F, h - 0.12, 6.9, 0.85, 4.4, rgb(238, 240, 236), {
		{ text = "키위", color = greenBrand, y = 0.12, sy = 0.14, sx = 0.78, thick = 0.02 },
		{
			text = "초\n중\n고\n영\n어\n수\n학\n전\n문",
			color = INK,
			y = 0.58,
			sy = 0.76,
			sx = 0.65,
			thick = 0.015,
		},
	})

	-- 동쪽 면(R): 실측(wpE2r_rzlm:295) 테라코타 가로 석재 띠 2줄 + 3층 3소창+1광창 + 설비
	for _, bv in { 6.95, 10.15 } do
		Dress.box(R, "EastAccentBand", 0, bv, 0.04, b.D + 0.06, 0.42, 0.06, eastBand)
	end
	for _, ru in { -4.2, -1.5, 0.9 } do
		win(R, ru, 8.65, 1.15, 0.82, { frame = frameGrey, glass = ribGlass, cols = 2 })
		win(R, ru, 5.4, 1.32, 1.12, { frame = frameGrey, glass = ribGlass, cols = 2 })
	end
	win(R, 3.85, 8.65, 2.2, 1.1, { frame = WHITE, glass = ribGlass, cols = 3 })
	win(R, 3.85, 5.4, 1.65, 1.12, { frame = frameGrey, glass = ribGlass, cols = 2 })
	addACUnit(R, -2.8, 3.9, 0.02)
	addACUnit(R, 2.2, 3.9, 0.02)
	addUtilityStack(R, -5.6, 0.1, 6.2, 0.04)
	addVentCap(R, 0, 7.1, 0.04)

	-- 서쪽(L)·북쪽(B) 측면 창(창턱·얼룩 + 우수관·배기구)
	for _, sv in { 5.4, 8.65 } do
		for _, su in { -3.6, 0.4, 3.8 } do
			win(L, su, sv, 1.32, 1.2, { frame = frameGrey, glass = ribGlass, cols = 2 })
			win(B, su, sv, 1.5, 1.2, { frame = frameGrey, glass = ribGlass, cols = 2 })
		end
	end
	addDownpipe(L, -b.D * 0.44, 0.1, TOP - 0.1, PIPE_GRAY, 0.04)
	addVentCap(B, -1.8, 5.4, 0.04)

	-- 앞마당 주차 바닥(자갈 띠 + 베이지 콘크리트 + 흰 주차선 + 전면 화강석 연석)
	Dress.box(F, "CobbleStrip", 0, 0.025, 0.45, b.W, 0.04, 0.9, {
		color = rgb(134, 130, 122),
		material = Enum.Material.Cobblestone,
	})
	Dress.box(F, "ParkingApron", 0, 0.02, 1.75, b.W, 0.04, 1.75, {
		color = rgb(156, 140, 114),
		family = "painted_concrete",
	})
	Dress.box(F, "ForecourtKerb", 0, 0.045, 2.66, b.W, 0.09, 0.14, {
		color = rgb(164, 162, 158),
		family = "granite_panel",
	})
	for _, lu in { -1.7, 3.0 } do
		Dress.box(F, "StallLine", lu, 0.044, 1.75, 0.1, 0.01, 1.7, { color = rgb(232, 232, 226) })
	end

	Dress.parapet(b, TOP, 0.55, stone, rgb(88, 90, 94))
	addRoofGear(b, TOP, stone, rgb(88, 90, 94), { stairU = -4.2, tankU = 3.4, rail = true })
	Dress.plate(F, -3.55, "9")
end

-- 3) 강남6길 14 다옴 · A Class 영어학원: 1층 흑색 연마 화강석(granite_panel) + 2~3층 회갈 파벽돌 + 서쪽 흑석 계단탑 + 남측 화강석·옥상 철제 프레임
Gangnam1And6["강남6길 14"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local TOP = 10.4
	local door = b.doorU or 5.21 -- 서쪽 '다옴' 현관(Shophouse 기본 통로와 일치, 100% 개방)
	local split = 3.2

	-- graniteBlk / towerStone / backStone 은 granite_panel(600mm PBR 줄눈 자동 표시 → 수동 줄눈 0!)
	local brickDark: Dress.Look = { color = rgb(80, 76, 78), family = "brick_red" }
	local brickTone: Dress.Look = { color = rgb(62, 60, 64), family = "brick_red" }
	local graniteBlk: Dress.Look =
		{ color = rgb(40, 42, 46), family = "granite_panel", reflect = 0.08 }
	local towerStone: Dress.Look =
		{ color = rgb(52, 54, 60), family = "granite_panel", reflect = 0.06 }
	local backStone: Dress.Look = { color = rgb(66, 70, 76), family = "granite_panel" }
	local capMetal: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local pipeSteel: Dress.Look = { color = rgb(196, 200, 204), material = METAL }
	local darkGlass = rgb(62, 72, 80)
	local aGreen = rgb(42, 134, 64)

	-- 2~3층 본체(동·중앙 짙은 회갈 파벽돌 + 서쪽 흑석 계단실 탑)
	Dress.mass(F, "BodyBrick", -h, split, 3.6, TOP, 0, b.D, brickDark)
	Dress.mass(F, "BodyTower", split, h, 3.6, TOP, 0, b.D, towerStone)
	-- 1층 흑색 연마 화강석 외벽(F·L)과 서·남면(B는 실측 흑회색 화강석!)
	Dress.wall(F, "BlackGranite", -h, h, 0, 3.6, 0.16, graniteBlk, {
		{ u0 = -7.0, u1 = 2.8, v0 = 0.05, v1 = 2.7 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	Dress.wall(L, "BlackGranite", -d, d, 0, 3.6, 0.16, graniteBlk, {
		{ u0 = -4.3, u1 = -3.1, v0 = 0.02, v1 = 2.25 },
		{ u0 = 0.8, u1 = 4.3, v0 = 0.08, v1 = 2.65 },
	})
	Dress.wall(R, "TowerStone1F", -d, d, 0, 3.6, 0.12, towerStone)
	Dress.wall(B, "BackWall1F", -h, h, 0, 3.6, 0.12, backStone)
	Dress.box(B, "BackUpper", 0, (3.6 + TOP) / 2, 0.04, b.W, TOP - 3.6, 0.08, backStone)

	-- 1층·2층 경계 검은 금속 물끊기 몰딩(F·L·B 전둘레 래핑, yuL3nMAegX:300 실측)
	Dress.box(
		F,
		"GraniteCapF",
		(-h + split) / 2,
		3.64,
		0.12,
		split + h + 0.08,
		0.12,
		0.28,
		capMetal
	)
	Dress.box(L, "GraniteCapL", 0, 3.64, 0.12, b.D + 0.1, 0.12, 0.28, capMetal)
	Dress.box(B, "GraniteCapB", 0, 3.64, 0.12, b.W + 0.1, 0.14, 0.26, capMetal)

	-- 서쪽 흑석 계단실 탑: '다 옴' 현판 + 우편함 6단 + 인터폰 + 문틀·손잡이·매트 + CCTV + 수직 통창 + 14 번호판
	Dress.box(F, "DaomPlaque", door, 2.86, 0.2, 1.28, 0.52, 0.08, {
		color = rgb(24, 26, 30),
		reflect = 0.06,
	})
	Dress.sign(F, door, 2.86, 0.26, 1.14, 0.4, nil, {
		{ text = "다 옴", color = WHITE, sy = 0.78, thick = 0.025 },
	})
	-- 출입문(door ±0.95 개방 유지) 바깥 문틀·우편함·인터폰·매트·디딤단
	Dress.box(
		F,
		"DaomJambL",
		door - 0.96,
		1.24,
		0.12,
		0.06,
		2.45,
		0.1,
		{ color = INK, material = METAL }
	)
	Dress.box(
		F,
		"DaomJambR",
		door + 0.96,
		1.24,
		0.12,
		0.06,
		2.45,
		0.1,
		{ color = INK, material = METAL }
	)
	Dress.box(F, "DaomHandleR", door + 0.84, 1.12, 0.16, 0.04, 0.48, 0.05, {
		color = rgb(196, 200, 204),
		material = METAL,
	})
	addMailboxBank(F, door - 1.52, 1.85, 6, rgb(36, 38, 42), 0.14)
	Dress.box(
		F,
		"Intercom",
		door - 1.12,
		1.32,
		0.18,
		0.15,
		0.24,
		0.05,
		{ color = rgb(36, 38, 42), material = METAL }
	)
	local daomMat = Dress.box(F, "DaomMat", door, 0.025, 0.4, 1.32, 0.025, 0.54, {
		color = rgb(40, 42, 46),
		material = Enum.Material.Fabric,
	})
	daomMat.CastShadow = false
	Dress.box(F, "DaomStep", door, 0.03, 0.18, 2.05, 0.06, 0.34, {
		color = rgb(124, 126, 130),
		family = "granite_panel",
	})
	addCCTV(F, h - 0.55, 3.05, 0.16)
	Dress.box(F, "StairSill", door, 3.78, 0.14, 2.38, 0.14, 0.28, towerStone)
	win(F, door, 6.95, 2.1, 6.1, {
		frame = INK,
		glass = rgb(68, 86, 98),
		cols = 2,
		rows = 5,
		stain = false,
	})
	-- 서쪽 틈새(강남6길 10 까지 0.57m 이격 안쪽) 회색 철제 살대문
	weldedRail(F, "AlleyGate", h + 0.27, 0.04, 0.12, 0.5, 1.38, 5, {
		color = rgb(138, 142, 148),
		material = METAL,
	}, true, false)

	-- 정면(북쪽, F) 동·중앙 1층 A Class 유리 쇼윈도 + 셔터박스 + 흰 세로 배너 + 청색 학원 띠(개인명/전화번호 제외)
	Dress.box(F, "EastBayBack", -5.75, 1.38, -0.05, 2.6, 2.65, 0.04, { color = rgb(36, 40, 44) })
	local sf0, sf1 = -7.0, 2.8
	Dress.pane(F, (sf0 + sf1) / 2, 1.38, sf1 - sf0, 2.64, rgb(42, 54, 58), 0.38)
	for i = 0, 6 do
		Dress.box(F, "ShopMullion", sf0 + (sf1 - sf0) * i / 6, 1.38, 0.1, 0.06, 2.68, 0.08, {
			color = INK,
			material = METAL,
		})
	end
	Dress.box(F, "ShopHeadBar", (sf0 + sf1) / 2, 2.68, 0.1, sf1 - sf0, 0.07, 0.08, {
		color = INK,
		material = METAL,
	})
	Dress.box(F, "ShutterBoxF", (sf0 + sf1) / 2, 2.82, 0.16, sf1 - sf0, 0.22, 0.18, {
		color = rgb(44, 46, 52),
		material = METAL,
	})
	Dress.sign(F, -2.1, 3.22, 0.2, 8.8, 0.62, rgb(32, 54, 118), {
		{
			text = "에이클래스 영어학원  ·  A Class English Academy",
			color = rgb(246, 232, 118),
			sy = 0.68,
			thick = 0.02,
		},
	})
	Dress.sign(F, 1.85, 1.36, 0.15, 0.72, 1.88, rgb(238, 240, 242), {
		{ text = "A", color = INK, y = 0.26, sy = 0.28, thick = 0.03 },
		{ text = "Class", color = INK, y = 0.44, sy = 0.14, thick = 0.02 },
		{ text = "English\nAcademy", color = rgb(72, 76, 82), y = 0.68, sy = 0.22 },
	})

	-- 정면 2~3층 파벽돌 색 변화 띠 + 검은 틀 창(창턱·얼룩·2층 안전난간 JulietRail) + 계량기·배관·우수관
	for _, bv in { 4.35, 6.85, 7.65, 9.8 } do
		Dress.box(F, "BrickBand", (-h + split) / 2, bv, 0.008, split + h, 0.22, 0.014, brickTone)
		Dress.box(L, "BrickBand", 0, bv, 0.008, b.D, 0.22, 0.014, brickTone)
	end
	for _, wu in { -5.2, -1.6, 1.45 } do
		local ww = if wu > 0 then 1.55 else 2.25
		win(
			F,
			wu,
			5.55,
			ww,
			1.45,
			{ frame = INK, glass = darkGlass, cols = 2, sill = rgb(74, 76, 80) }
		)
		Dress.box(
			F,
			"JulietRailF",
			wu,
			5.1,
			0.14,
			ww,
			0.04,
			0.05,
			{ color = INK, material = METAL }
		)
		win(
			F,
			wu,
			8.7,
			ww,
			1.45,
			{ frame = INK, glass = darkGlass, cols = 2, sill = rgb(74, 76, 80) }
		)
	end
	Dress.box(F, "MeterBox", -h + 1.05, 5.35, 0.08, 0.24, 0.34, 0.12, {
		color = rgb(214, 216, 218),
		material = METAL,
	})
	Dress.box(F, "Conduit", -h + 1.05, 4.6, 0.05, 0.05, 5.4, 0.05, {
		color = rgb(134, 138, 142),
		material = METAL,
	})
	addDownpipe(F, -h + 0.32, 0.1, TOP - 0.1, INK, 0.14)
	addPotPlant(F, 3.55, 0.02, 0.45, rgb(64, 66, 70), 0.32, 0.52, "pot_plant")

	-- 동북 모서리 'A Class' 사각 돌출 간판
	Dress.blade(F, -h + 0.12, 4.45, 0.82, 1.08, rgb(228, 228, 226), {
		{ text = "A", color = INK, y = 0.36, sy = 0.44, thick = 0.03 },
		{ text = "Class", color = INK, y = 0.68, sy = 0.2, thick = 0.02 },
		{ text = "English Academy", color = rgb(62, 64, 68), y = 0.86, sy = 0.11 },
	})

	-- 동쪽 면(L, 골목 쪽): A Class 초록 입체 간판 + 통유리 + 무광 흑색 'A Class' + 이중 은색 가스배관 + 벽등 + 환기구
	Dress.box(L, "EastShopGlass", 2.55, 1.36, 0.05, 3.5, 2.56, 0.04, {
		color = rgb(36, 46, 50),
		reflect = 0.18,
	})
	for i = 0, 3 do
		Dress.box(L, "EastMullion", 0.8 + 3.5 * i / 3, 1.36, 0.11, 0.06, 2.6, 0.08, {
			color = INK,
			material = METAL,
		})
	end
	Dress.sign(L, 2.75, 3.42, 0.24, 3.4, 0.92, nil, {
		{
			text = "에이클래스 영어학원",
			color = WHITE,
			x = 0.24,
			y = 0.62,
			sx = 0.44,
			sy = 0.28,
		},
		{
			text = "A",
			color = aGreen,
			x = 0.56,
			y = 0.44,
			sx = 0.22,
			sy = 0.84,
			stroke = rgb(24, 58, 32),
			thick = 0.03,
		},
		{
			text = "Class",
			color = aGreen,
			x = 0.82,
			y = 0.62,
			sx = 0.34,
			sy = 0.46,
			stroke = rgb(24, 58, 32),
			thick = 0.02,
		},
	})
	Dress.sign(L, 0.05, 1.35, 0.18, 1.1, 0.36, nil, {
		{ text = "A Class", color = rgb(18, 20, 24), sy = 0.78, thick = 0.02 },
	}, { lit = false })
	Dress.box(L, "Lantern", 4.42, 2.55, 0.22, 0.16, 0.26, 0.18, { color = INK, material = METAL })
	Dress.box(L, "SpotArm", 4.5, 6.2, 0.38, 0.05, 0.05, 0.68, {
		color = rgb(146, 150, 154),
		material = METAL,
	})
	Dress.box(L, "SideAlcove", -3.7, 1.12, 0.02, 1.2, 2.24, 0.04, { color = rgb(24, 26, 30) })
	for _, pv in { 3.72, 3.88 } do
		Dress.box(L, "GasPipeH", 0.3, pv, 0.22, b.D - 0.8, 0.045, 0.045, pipeSteel)
	end
	Dress.box(L, "GasPipeDrop", -3.02, 2.1, 0.22, 0.05, 3.55, 0.05, pipeSteel)
	for _, ev in { 5.65, 8.75 } do
		win(
			L,
			2.15,
			ev,
			1.22,
			1.12,
			{ frame = INK, glass = darkGlass, cols = 2, sill = rgb(74, 76, 80) }
		)
	end
	for _, vu in { 1.75, 2.55 } do
		addVentCap(L, vu, 6.72, 0.02)
	end

	-- 서쪽(R)·남쪽(B, 실측 흑회색 화강석 + 2층 블랙 안전난간 JulietRailB + 1층 실외기·배관)
	for _, sv in { 5.55, 8.7 } do
		for _, ru in { -2.4, 2.0 } do
			win(
				R,
				ru,
				sv,
				1.25,
				1.15,
				{ frame = INK, glass = darkGlass, cols = 2, sill = rgb(74, 76, 80) }
			)
		end
		for _, bu in { -4.6, -1.5, 1.6, 4.6 } do
			win(
				B,
				bu,
				sv,
				1.62,
				1.26,
				{ frame = INK, glass = darkGlass, cols = 2, w = 0.06, sill = rgb(84, 86, 90) }
			)
			if sv < 6 then
				weldedRail(B, "JulietRailB", bu, sv - 0.65, 0.15, 1.66, 0.62, 7, {
					color = INK,
					material = METAL,
				}, false, false)
			end
		end
	end
	addACUnit(B, -5.2, 0.58, 0.14, false)
	Dress.box(
		B,
		"ACPadB",
		-5.2,
		0.12,
		0.36,
		0.96,
		0.22,
		0.48,
		{ color = rgb(146, 146, 142), material = CONCRETE }
	)
	addDownpipe(B, -h + 0.32, 0.1, TOP - 0.1, INK, 0.12)
	addUtilityStack(B, h - 1.1, 0.1, 6.2, 0.12)

	-- 옥상: 파라펫 + 실측(cG7rWLqQ5M:320) 상부 검은 철제 가로 루버 프레임 + 옥탑 계단실·물탱크
	Dress.parapet(b, TOP, 0.5, brickDark, rgb(58, 60, 64))
	weldedRail(F, "RoofSteelFrameF", 0, TOP + 0.52, -0.1, b.W - 0.4, 1.15, 4, capMetal, false, true)
	weldedRail(B, "RoofSteelFrameB", 0, TOP + 0.52, -0.1, b.W - 0.4, 1.15, 4, capMetal, false, true)
	weldedRail(L, "RoofSteelFrameL", 0, TOP + 0.52, -0.1, b.D - 0.4, 1.15, 4, capMetal, false, true)
	weldedRail(R, "RoofSteelFrameR", 0, TOP + 0.52, -0.1, b.D - 0.4, 1.15, 4, capMetal, false, true)
	addRoofGear(b, TOP, towerStone, rgb(42, 44, 48), { stairU = 4.6, tankU = -3.4 })
	Dress.plate(F, door + 1.35, "14")
end

return Gangnam1And6
