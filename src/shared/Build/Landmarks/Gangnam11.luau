--!strict
-- 강남11길 전체 14동 (5·7·13·15·18·22·30·32·36·38·42·46·48·50번지, BACKLOG H6 고밀도 실측 업그레이드).
-- 근거: 네이버 거리뷰 Level-L 확대 크롭(2026-12-27 열람)
--   북·동 구간(5·7·13·15·18): aJTu22up66MUCLn3NefU0w, frHqQyQJG45_1ISUx2Zn0w, m918YaLOUFuy2RdC68Jn-w,
--     5bNBb8zO_iBOMYN-00G9lw, YAf0uF2Ib4BeQj537pGt8Q, jxPQSJx5kN6t-rsiHqA2cg, _Wmdu5uOOJSA8g1BxocVEQ.
--   남동 코너·남동 열(22·30·32·36): V9jEfT_m7RFjB4bScDbYKg, 01dXXIvIcAIgQf6qdhh_lg, LpZFs18T4ygVwwycRkupxQ,
--     AoMerj3OH4uLMp2u3zmI-Q, _f2YphcCV8mLPIuzYozo0Q, 1WUfCPGyCDXnbePwbw3ewQ, Z5ZOJ3bOtCRmZ5_p5PUOqw.
--   남서 열·서측 코너(38·42·46·48·50): 5c4ogecPGObaiGdPt5H3Xg, zCMYSaBVpJMA-n3L3pUUeQ,
--     RtRILCg2My3OdfQj0R7_lQ, g6c17gPbHrc8cft-r_nN2Q, z8e_gUg62uHSMtgKo06DoQ, OiLsUHfJzNGKPgad-cfnhg,
--     NmWmnAfreM9G8d7lYeuU0A, Hd70A3Mk3nJYwhUcIINsQA.
-- 전화번호·인물·차량번호·URL·제3자 로고·구형 관목은 쓰지 않는다(HANDOVER §3, EXPERT_FACADE).
-- PBR MaterialVariant + Dress.weld + MeshTemplates.placeShrub 로 GTA-6 급 실측 디테일과 파트 효율을 함께 달성한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local CREAM = rgb(236, 232, 222)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local NEON = Enum.Material.Neon
local GLASS_BLUE = rgb(44, 58, 66)
local GLASS_DARK = rgb(30, 36, 40)
local GLASS_WARM = rgb(52, 44, 38)
local RED_MAIL = rgb(194, 46, 42)
local PIPE_SILVER = rgb(174, 178, 184)
local GAS_YELLOW = rgb(214, 182, 62)
local WARM_GLOW = rgb(255, 228, 174)
local STAIN_COL = rgb(78, 76, 72)

local Gangnam11: { [string]: (Model) -> () } = {}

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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.35m, 깊이 4.0m) 가구를 회전 AABB 기준으로 정리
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
			and pos.Z + hz > -4.0
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- 실내 상가 전면 키트 껍데기 제거 + 출입문 바깥 충돌벽(CanQuery=false) + 룸 외부 필러 동적 밀폐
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

-- ── H6 고밀도 실측 건축 디테일 공용 헬퍼 ─────────────────────────────────────

-- 면 좌표(u, vBottom, w)에 실사 1파트 PBR 소형 식생 메시(MeshTemplates.placeShrub) 배치 (구형 관목 0건)
local function placeShrubOnFace(
	f: Dress.Face,
	name: string,
	u: number,
	vBottom: number,
	w: number,
	su: number,
	sv: number,
	sw: number,
	color: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local cf = f.cf * CFrame.new(V(u, vBottom, w) * SPM)
	local posM = cf.Position / SPM
	local lookVec = cf.LookVector
	local yawRad = math.atan2(-lookVec.X, -lookVec.Z)
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = V(su, sv, sw),
		yawRad = yawRad,
		color = color,
		kind = kind,
		role = "LandmarkShrub",
		name = name,
		canCollide = false,
		castShadow = math.min(su, sv) > 0.35,
	})
end

-- 화분 + 실사 PBR 식생(테라코타/자기/흑토 화분)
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
	Dress.box(f, "PotRim", u, v0 + potH * 0.92, w, potW + 0.05, 0.06, potW + 0.05, potLook)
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
		potW * 1.45,
		potH * 1.35 + 0.16,
		potW * 1.45,
		leafCol,
		kind or "boxwood"
	)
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

-- 용접 X자 격자·대문 난간(1파트 Union)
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
	local function addBox(size: Vector3, pos: Vector3, roll: number?)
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
	addBox(V(width, 0.06, 0.06), V(0, height - 0.03, 0))
	addBox(V(width, 0.055, 0.055), V(0, 0.06, 0))
	local count = math.max(1, bays)
	local bw = width / count
	local diagLen = math.sqrt(bw * bw + (height - 0.12) * (height - 0.12))
	local ang = math.atan2(height - 0.12, bw)
	for i = 0, count do
		local px = -width / 2 + bw * i
		addBox(V(0.06, height, 0.06), V(px, height / 2, 0))
	end
	for i = 0, count - 1 do
		local cx = -width / 2 + bw * (i + 0.5)
		addBox(V(diagLen, 0.04, 0.04), V(cx, height / 2, 0), ang)
		addBox(V(diagLen, 0.04, 0.04), V(cx, height / 2, 0), -ang)
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 외벽 패널·석재·사이딩 줄눈(용접 1파트 Union 으로 파트 예산 절감 + 고밀도 입체감)
local function weldedJoints(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number?,
	w: number,
	color: Color3
)
	local width = u1 - u0
	if width < 0.4 or v1 - v0 < 0.3 then
		return
	end
	local pieces: { BasePart } = {}
	local look: Dress.Look = { color = color }
	local mid = (u0 + u1) / 2
	local row = 0
	local v = v0
	while v <= v1 + 0.01 do
		table.insert(pieces, Dress.box(f, "JointP", mid, v, w, width, 0.02, 0.016, look))
		if du and du > 0.2 and v + dv <= v1 + 0.05 then
			local u = u0 + 0.35 + (row % 2) * du * 0.5
			while u < u1 - 0.15 do
				table.insert(
					pieces,
					Dress.box(f, "JointP", u, v + dv * 0.5, w, 0.02, dv, 0.016, look)
				)
				u += du
			end
		end
		v += dv
		row += 1
	end
	if #pieces >= 2 then
		local uMesh = Dress.weld(pieces, name, look)
		uMesh.CanCollide = false
		uMesh.CastShadow = false
		uMesh.Parent = f.parent
	end
end

-- 창틀 아래 미세 빗물 얼룩(EXPERT_FACADE: stains under sills)
local function sillStain(f: Dress.Face, u: number, vBottom: number, width: number, w: number?)
	local wz = (w or 0) + 0.008
	for _, s in { -0.44, 0.44 } do
		local st = Dress.box(
			f,
			"SillStain",
			u + width * s,
			vBottom - 0.22,
			wz,
			0.14,
			0.38,
			0.012,
			{ color = STAIN_COL }
		)
		st.Transparency = 0.72
		st.CastShadow = false
	end
end

-- 창 + 화강석 창대 + 빗물 얼룩 + 옵션 방범창
local function windowRich(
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
		grille: Color3?,
	}
)
	Dress.window(f, u, v, su, sv, {
		frame = opts.frame,
		glass = opts.glass or GLASS_DARK,
		cols = opts.cols or 2,
		rows = opts.rows or 1,
		w = opts.w,
		sill = opts.sill or rgb(166, 164, 158),
	})
	if opts.stain ~= false then
		sillStain(f, u, v - sv * 0.5 - 0.12, su, opts.w)
	end
	if opts.grille then
		weldedRail(
			f,
			"WindowGrille",
			u,
			v - sv * 0.5,
			(opts.w or 0) + 0.13,
			su - 0.06,
			sv - 0.04,
			math.max(4, math.round(su * 4)),
			{ color = opts.grille, material = METAL },
			false
		)
	end
end

-- 한국형 출입문 풀 어셈블리(문틀·문짝·유리창·손잡이·푸시플레이트·디지털 도어락·문턱·발판)
local function doorDetail(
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
		mat: boolean?,
		pushPlate: boolean?,
		keypad: boolean?,
	}?
)
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	local lfLook: Dress.Look = { color = leafCol, material = METAL }
	local steel: Dress.Look = { color = rgb(202, 206, 212), material = METAL }
	-- 외곽 문틀 3면 + 문턱
	Dress.box(
		f,
		"DoorFrameL",
		u - dw / 2 - 0.04,
		v0 + dh / 2,
		w + 0.04,
		0.08,
		dh + 0.08,
		0.12,
		frLook
	)
	Dress.box(
		f,
		"DoorFrameR",
		u + dw / 2 + 0.04,
		v0 + dh / 2,
		w + 0.04,
		0.08,
		dh + 0.08,
		0.12,
		frLook
	)
	Dress.box(f, "DoorHeader", u, v0 + dh + 0.04, w + 0.04, dw + 0.16, 0.08, 0.12, frLook)
	Dress.box(f, "DoorThreshold", u, v0 + 0.02, w + 0.05, dw + 0.12, 0.04, 0.16, steel)
	-- 문짝 + 옵션 중앙 유리창
	Dress.box(f, "DoorLeaf", u, v0 + dh / 2, w + 0.02, dw, dh, 0.06, lfLook)
	if not opts or opts.glass ~= false then
		Dress.box(
			f,
			"DoorInsetGlass",
			u,
			v0 + dh * 0.58,
			w + 0.055,
			dw * 0.56,
			dh * 0.54,
			0.02,
			{ color = GLASS_DARK, reflect = 0.22 }
		)
	end
	-- 손잡이 + 푸시플레이트 + 디지털 도어락
	Dress.box(f, "DoorHandle", u + dw * 0.36, v0 + 1.05, w + 0.09, 0.04, 0.32, 0.06, steel)
	if not opts or opts.pushPlate ~= false then
		Dress.box(f, "DoorPushPlate", u + dw * 0.36, v0 + 1.05, w + 0.058, 0.11, 0.42, 0.015, steel)
	end
	if not opts or opts.keypad ~= false then
		Dress.box(f, "DoorKeypad", u + dw * 0.36, v0 + 1.32, w + 0.075, 0.08, 0.19, 0.04, {
			color = INK,
			material = METAL,
		})
	end
	if opts and opts.mat then
		Dress.box(
			f,
			"DoorMat",
			u,
			v0 + 0.015,
			w + 0.44,
			math.min(dw, 1.15),
			0.025,
			0.62,
			{ color = rgb(52, 54, 58), material = Enum.Material.Fabric }
		)
	end
end

-- 한국형 롤러 셔터 풀 어셈블리(상단 셔터박스 + 좌우 가이드 레일 + 리브 + 하단 고무바 + 손잡이)
local function shutterDetail(
	f: Dress.Face,
	u: number,
	v0: number,
	w: number,
	sw: number,
	sh: number,
	slatCol: Color3,
	hoodCol: Color3?,
	stripeColors: { { number | Color3 } }?
)
	local slatLook: Dress.Look = { color = slatCol, family = "metal_panel" }
	local trackLook: Dress.Look = { color = hoodCol or rgb(134, 138, 144), material = METAL }
	Dress.box(f, "ShutterLeaf", u, v0 + sh / 2, w, sw, sh, 0.06, slatLook)
	Dress.box(f, "ShutterHood", u, v0 + sh + 0.14, w + 0.06, sw + 0.16, 0.28, 0.2, trackLook)
	Dress.box(
		f,
		"ShutterTrackL",
		u - sw / 2 - 0.03,
		v0 + sh / 2,
		w + 0.04,
		0.07,
		sh,
		0.1,
		trackLook
	)
	Dress.box(
		f,
		"ShutterTrackR",
		u + sw / 2 + 0.03,
		v0 + sh / 2,
		w + 0.04,
		0.07,
		sh,
		0.1,
		trackLook
	)
	Dress.box(f, "ShutterSeal", u, v0 + 0.03, w + 0.03, sw, 0.06, 0.06, { color = INK })
	Dress.box(
		f,
		"ShutterHandle",
		u,
		v0 + 0.62,
		w + 0.05,
		0.48,
		0.05,
		0.05,
		{ color = PIPE_SILVER, material = METAL }
	)
	-- 용접 수평 리브 홈(1파트)
	weldedJoints(
		f,
		"ShutterRibs",
		u - sw / 2 + 0.06,
		u + sw / 2 - 0.06,
		v0 + 0.22,
		v0 + sh - 0.18,
		0.18,
		nil,
		w + 0.036,
		slatCol:Lerp(INK, 0.28)
	)
	if stripeColors then
		for _, st in stripeColors do
			Dress.box(
				f,
				"ShutterStripe",
				u,
				v0 + (st[1] :: number),
				w + 0.044,
				sw - 0.08,
				0.065,
				0.02,
				{ color = st[2] :: Color3 }
			)
		end
	end
end

-- 한국형 에어컨 실외기 + L브래킷 + 팬 그릴 + 냉매 배관 호스
local function acUnit(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	hasBrackets: boolean?,
	hoseH: number?
)
	local bodyLook: Dress.Look = { color = rgb(228, 228, 224), material = METAL }
	local darkLook: Dress.Look = { color = rgb(48, 52, 56), material = METAL }
	local hoseLook: Dress.Look = { color = rgb(212, 210, 204), material = CONCRETE }
	Dress.box(f, "ACBody", u, v, w + 0.18, 0.84, 0.62, 0.34, bodyLook)
	local fan = Dress.box(f, "ACFan", u - 0.14, v, w + 0.355, 0.03, 0.44, 0.44, darkLook)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(f, "ACPanel", u + 0.26, v, w + 0.355, 0.22, 0.46, 0.02, {
		color = rgb(198, 200, 204),
		material = METAL,
	})
	if hasBrackets ~= false then
		for _, s in { -0.3, 0.3 } do
			Dress.box(f, "ACBracketH", u + s, v - 0.34, w + 0.18, 0.05, 0.05, 0.36, darkLook)
			Dress.box(f, "ACBracketV", u + s, v - 0.52, w + 0.03, 0.05, 0.34, 0.05, darkLook)
		end
	end
	local hh = hoseH or 0.9
	Dress.box(f, "ACHose", u + 0.48, v + hh * 0.35, w + 0.08, 0.07, hh, 0.07, hoseLook)
	Dress.box(f, "ACGrommet", u + 0.48, v + hh * 0.8, w + 0.04, 0.12, 0.12, 0.08, darkLook)
end

-- 도시가스 배관 + 계량기 + 밸브(EXPERT_FACADE 필수 설비)
local function gasPipeAndMeter(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	w: number,
	yellow: boolean?
)
	local pLook: Dress.Look =
		{ color = if yellow then GAS_YELLOW else PIPE_SILVER, material = METAL }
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

-- 우수 선홈통(수직 배수관 + 상단 깔때기 + 고정밴드 + 하단 엘보)
local function downpipe(f: Dress.Face, u: number, v0: number, v1: number, w: number, color: Color3?)
	local look: Dress.Look = { color = color or rgb(62, 66, 72), material = METAL }
	local h = v1 - v0
	Dress.box(f, "Downpipe", u, (v0 + v1) / 2, w + 0.05, 0.09, h, 0.09, look)
	Dress.box(f, "PipeHopper", u, v1 - 0.1, w + 0.08, 0.18, 0.2, 0.16, look)
	Dress.box(f, "PipeElbow", u, v0 + 0.12, w + 0.12, 0.1, 0.12, 0.18, look)
	for _, frac in { 0.25, 0.55, 0.82 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, w + 0.04, 0.14, 0.04, 0.11, look)
	end
end

-- 벽등·문주등·데크 볼라드 조명
local function wallLantern(f: Dress.Face, u: number, v: number, w: number, style: string?)
	local dark: Dress.Look = { color = INK, material = METAL }
	local glow: Dress.Look = { color = WARM_GLOW, material = NEON }
	if style == "globe" then
		Dress.box(f, "LampPedestal", u, v + 0.07, w, 0.16, 0.14, 0.16, dark)
		local orb = Dress.box(f, "PierGlobeLamp", u, v + 0.26, w, 0.26, 0.26, 0.26, glow)
		orb.Shape = Enum.PartType.Cylinder
		orb.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	elseif style == "post" then
		Dress.box(f, "DeckLampPost", u, v + 0.18, w, 0.09, 0.36, 0.09, dark)
		Dress.box(f, "DeckLampGlow", u, v + 0.42, w, 0.13, 0.16, 0.13, glow)
		Dress.box(f, "DeckLampCap", u, v + 0.52, w, 0.17, 0.04, 0.17, dark)
	else
		Dress.box(f, "LanternArm", u, v + 0.06, w + 0.06, 0.06, 0.06, 0.12, dark)
		Dress.box(f, "LanternHood", u, v + 0.11, w + 0.14, 0.18, 0.05, 0.18, dark)
		Dress.box(f, "LanternGlow", u, v - 0.02, w + 0.14, 0.12, 0.2, 0.12, glow)
	end
end

-- 환기 후드 캡 / 보일러 연통 캡
local function ventCap(f: Dress.Face, u: number, v: number, w: number)
	local st: Dress.Look = { color = PIPE_SILVER, material = METAL }
	local cap = Dress.box(f, "VentCap", u, v, w + 0.06, 0.12, 0.2, 0.2, st)
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
end

-- 전기·통신 단자함 + 전선관
local function cableBox(f: Dress.Face, u: number, v: number, w: number)
	local boxLook: Dress.Look = { color = rgb(196, 198, 202), material = METAL }
	Dress.box(f, "CableBox", u, v, w + 0.07, 0.28, 0.38, 0.14, boxLook)
	Dress.box(f, "CableConduit", u, v - 0.45, w + 0.03, 0.04, 0.6, 0.04, {
		color = rgb(138, 142, 148),
		material = METAL,
	})
end

-- 소형 방범 CCTV 카메라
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

-- 리브가 붙은 경사 어닝(EXPERT_FACADE: awning with ribs)
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3,
	ribs: number?
)
	Dress.awning(f, u, v, su, out, drop, color)
	local armLook: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	local n = math.max(2, ribs or math.round(su / 1.8))
	local ang = math.atan2(drop, out)
	local len = math.sqrt(out * out + drop * drop)
	for i = 0, n do
		local ru = u - su / 2 + su * i / n
		local rib =
			Dress.box(f, "AwningRib", ru, v - drop / 2 - 0.04, out / 2, 0.035, 0.04, len, armLook)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop / 2 - 0.04, out / 2) * SPM)
			* CFrame.Angles(ang, 0, 0)
	end
end

-- 한국형 도로명주소 건물번호판(강남11길 + 번지)
local function addrPlate(f: Dress.Face, u: number, v: number, w: number, numText: string)
	Dress.sign(f, u, v, w, 0.34, 0.32, rgb(28, 62, 118), {
		{ text = "강남11길", color = WHITE, y = 0.24, sy = 0.24 },
		{ text = numText, color = WHITE, y = 0.66, sy = 0.56, thick = 0.02 },
	}, { lit = false })
end

-- 양면 원형 돌출 간판(cafe 아늑 코너 원형 간판)
local function roundPoleBlade(
	f: Dress.Face,
	u: number,
	v0: number,
	vDisc: number,
	w: number,
	dia: number,
	boardCol: Color3,
	labels: { Dress.Label }
)
	local poleH = vDisc - v0
	local poleLook: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "BladePole", u, v0 + poleH / 2, w, 0.075, poleH, 0.075, poleLook)
	Dress.box(f, "BladeRim", u, vDisc, w, 0.14, dia + 0.08, dia + 0.08, poleLook).Shape =
		Enum.PartType.Cylinder
	local disc = Dress.box(f, "LandmarkRoundBlade", u, vDisc, w, 0.16, dia, dia, {
		color = boardCol,
	})
	disc.Shape = Enum.PartType.Cylinder
	for _, s in { -1, 1 } do
		Dress.sign({
			cf = disc.CFrame * CFrame.Angles(0, s * math.pi / 2, 0),
			width = dia,
			parent = f.parent,
		}, 0, 0, 0.09, dia * 0.84, dia * 0.72, nil, labels, { lit = true })
	end
end

-- 옥상 설비(원통형 물탱크 또는 계단실 환기캡·안테나)
local function rooftopTank(f: Dress.Face, u: number, topY: number, depth: number)
	local steel: Dress.Look = { color = rgb(196, 200, 206), material = METAL }
	local stand: Dress.Look = { color = rgb(72, 76, 82), material = METAL }
	Dress.box(f, "TankStand", u, topY + 0.2, -depth, 1.05, 0.4, 1.05, stand)
	local tank = Dress.box(f, "WaterTank", u, topY + 1.0, -depth, 1.2, 1.05, 1.05, steel)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
end

-- 간결한 상가 쇼윈도(투시/불투명 + 프레임)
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
	local wz = wOff or 0.08
	if transparent then
		Dress.pane(f, mid, cy, w, ch, tint, 0.42)
	else
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "Mullion", u0 + w * i / cols, cy, wz + 0.03, 0.055, ch, 0.06, flook)
	end
	Dress.box(f, "MullionH", mid, v1 - 0.03, wz + 0.03, w, 0.055, 0.06, flook)
	Dress.box(f, "MullionKick", mid, v0 + 0.06, wz + 0.03, w, 0.12, 0.06, flook)
end

-- 지정 u 위치에 박공 삼각벽 배치(비대칭 박공 지붕용: Dress.gable 위임으로 MaterialSpecs family 자동 적용)
local function gableAt(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	d: number,
	su: number,
	rise: number,
	t: number,
	look: Dress.Look
)
	local sub: Dress.Face = {
		cf = f.cf * CFrame.new(V(u, 0, -d) * SPM),
		width = su,
		parent = f.parent,
	}
	Dress.gable(sub, name, v, su, rise, t, look)
end

-- 측면·후면 풍부한 실측 디테일(창+창대+얼룩+실외기+배관+환기캡+선홈통: 빈 벽 0건)
local function dressBackAndSides(
	faces: { Dress.Face },
	levels: { number },
	frame: Color3,
	glass: Color3,
	topY: number,
	opts: { skipAC: boolean?, skipGas: boolean?, pipeCol: Color3? }?
)
	for idx, f in faces do
		for _, lv in levels do
			for _, k in { -0.26, 0.24 } do
				windowRich(f, f.width * k, lv, 1.38, 1.18, {
					frame = frame,
					glass = glass,
					cols = 2,
					stain = true,
				})
			end
		end
		-- 첫 번째 측면에 선홈통·가스배관·단자함, 두 번째 측면에 실외기·환기캡 배치
		if idx == 1 then
			downpipe(f, -f.width * 0.44, 0.08, topY - 0.1, 0, opts and opts.pipeCol)
			if not opts or not opts.skipGas then
				gasPipeAndMeter(f, f.width * 0.4, 0.15, math.min(topY - 0.5, 4.8), 0, true)
			end
			cableBox(f, -f.width * 0.34, 1.5, 0)
		elseif idx == 2 then
			if not opts or not opts.skipAC then
				acUnit(f, -f.width * 0.18, 0.72, 0, true, 1.1)
			end
			ventCap(f, f.width * 0.34, 2.55, 0)
			downpipe(f, f.width * 0.45, 0.08, topY - 0.1, 0, opts and opts.pipeCol)
		else
			ventCap(f, -f.width * 0.32, 2.55, 0)
			if not opts or not opts.skipAC then
				acUnit(f, f.width * 0.22, 0.72, 0, true, 0.9)
			end
		end
	end
end

-- ============================================================================
-- 1) 강남11길 5: 베이지 벽돌 2층 주택 + 좌측 스터코 박공지붕 + 아치 현관 포털 +
--    우측 2층 선룸·스테인리스 옥상/테라스 난간 + 아치 벽돌 담장·흰 장식 양개 대문·보라 라일락
-- 근거: frHqQyQJG45_1ISUx2Zn0w(20°), aJTu22up66MUCLn3NefU0w(22°)
-- ============================================================================
Gangnam11["강남11길 5"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.37, 0, 0.93) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local brick: Dress.Look = { color = rgb(186, 152, 126), family = "brick_beige" }
	local brickDark: Dress.Look = { color = rgb(146, 114, 92), family = "brick_beige" }
	local stucco: Dress.Look = { color = rgb(218, 208, 192), family = "dryvit" }
	local trimStone: Dress.Look = { color = rgb(198, 194, 186), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(62, 56, 52), material = METAL }
	local silver: Dress.Look = { color = rgb(206, 210, 214), material = METAL }
	local concretePlinth: Dress.Look = { color = rgb(154, 152, 148), family = "painted_concrete" }

	-- 좌측 본채 1~2층(PAIRS 5 실측: 2층 벽체까지 베이지 벽돌, 박공 삼각벽만 크림 스터코!) + 우측 선룸
	Dress.mass(F, "Body1F", -h, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "UpperLeft", -h, 0.3, 3.4, 6.2, 1.4, b.D, brick)
	Dress.mass(F, "UpperSunroom", 0.3, 5.2, 3.4, 5.8, 0.8, b.D, concretePlinth)
	-- 좌측 2층 박공 삼각벽 + 처마 박공지붕
	gableAt(F, "GableLeftF", (-h + 0.3) / 2, 6.2, 1.4, h + 0.3, 1.55, 0.24, stucco)
	gableAt(B, "GableLeftB", (h - 0.3) / 2, 6.2, 0, h + 0.3, 1.55, 0.24, stucco)
	local roofFaceL: Dress.Face = {
		cf = F.cf * CFrame.new(V((-h + 0.3) / 2, 0, -1.4) * SPM),
		width = h + 0.3,
		parent = F.parent,
	}
	Dress.pitched(roofFaceL, h + 0.3, b.D - 1.4, 6.2, 1.55, 0.32, roofDark)
	-- 우측 2층 처마 띠·두겁 + 옥상 안테나/물탱크
	Dress.box(F, "SunroomBand", 2.75, 5.9, -0.7, 5.1, 0.24, 0.36, trimStone)
	Dress.box(F, "SunroomCap", 2.75, 5.86, -(0.8 + b.D) / 2, 5.05, 0.16, b.D - 0.7, roofDark, true)
	Dress.box(F, "RoofAntennaPole", 3.6, 7.1, -3.5, 0.06, 2.2, 0.06, silver)
	Dress.box(F, "RoofAntennaCross", 3.6, 7.9, -3.5, 0.75, 0.04, 0.04, silver)
	rooftopTank(F, 2.2, 5.94, b.D - 2.2)

	-- 좌측 1층 아치형 벽돌 현관 포털(단차 볼륨 + 3단 계단 + 문주등 + 양개 현관문 + 3×3 격자창)
	Dress.box(F, "ArchPierL", -3.05, 1.6, 0.15, 0.44, 3.0, 0.3, brick)
	Dress.box(F, "ArchPierR", -0.85, 1.6, 0.15, 0.44, 3.0, 0.3, brick)
	Dress.box(F, "ArchHeader", -1.95, 3.16, 0.15, 2.65, 0.56, 0.3, brick)
	Dress.box(F, "ArchTrim", -1.95, 2.86, 0.24, 1.85, 0.18, 0.18, brickDark)
	Dress.box(F, "ArchCoping", -1.95, 3.46, 0.15, 2.74, 0.1, 0.36, trimStone)
	doorDetail(F, -1.95, 0.36, 0.02, 1.38, 2.28, WHITE, rgb(228, 228, 224), {
		glass = true,
		mat = true,
		pushPlate = true,
		keypad = true,
	})
	for i = 0, 2 do
		Dress.box(
			F,
			"PorchStep",
			-1.95,
			0.06 + i * 0.12,
			0.22 - i * 0.08,
			1.9,
			0.12,
			0.26,
			trimStone
		)
	end
	wallLantern(F, -3.05, 1.95, 0.32, "post")
	windowRich(F, -4.55, 1.72, 1.55, 1.32, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 3,
		rows = 3,
	})
	windowRich(F, -3.0, 4.95, 2.2, 1.15, {
		frame = WHITE,
		glass = GLASS_BLUE,
		cols = 3,
		w = -1.38,
	})
	-- 우측 차고 롤러 셔터 풀 어셈블리 + 2층 대형 선룸 유리 + 상하 은색 스테인리스 난간
	shutterDetail(F, 3.45, 0.08, 0.08, 4.1, 2.38, rgb(186, 184, 180), rgb(138, 136, 132))
	windowRich(F, 2.65, 4.65, 3.85, 1.75, {
		frame = WHITE,
		glass = GLASS_BLUE,
		cols = 4,
		w = -0.78,
	})
	weldedRail(F, "RoofRailSun", 2.7, 6.02, -0.72, 4.7, 0.88, 14, silver, false)
	weldedRail(F, "TerraceRail2F", 3.4, 3.46, 0.28, 4.6, 0.9, 14, silver, false)

	-- 전면 벽돌 담장(콘크리트 기단 + 두겁돌 + 배수구) + 아치형 대문 포털 + 흰 장식 양개 대문
	Dress.box(F, "WallPlinthL", -4.0, 0.14, 0.34, 4.2, 0.28, 0.22, concretePlinth, true)
	Dress.box(F, "YardWallL", -4.0, 1.14, 0.34, 4.2, 1.74, 0.18, brick, true)
	Dress.box(F, "WallCapL", -4.0, 2.04, 0.34, 4.28, 0.1, 0.24, brickDark)
	Dress.box(F, "GatePierL", -1.78, 1.3, 0.34, 0.36, 2.6, 0.26, brick, true)
	Dress.box(F, "GatePierR", 1.08, 1.74, 0.22, 0.36, 3.48, 0.44, brick, true)
	Dress.box(F, "GaragePierR", 5.95, 1.74, 0.22, 0.44, 3.48, 0.44, brick, true)
	Dress.box(F, "GateHeader", -0.35, 2.46, 0.34, 3.22, 0.38, 0.24, brick)
	Dress.box(F, "GateArchCap", -0.35, 2.68, 0.34, 3.3, 0.1, 0.28, brickDark)
	weldedLattice(F, "LotFenceGate", -0.35, 0.08, 0.35, 2.62, 2.18, 4, {
		color = WHITE,
		material = METAL,
	}, true)
	Dress.box(F, "GateHandle", -0.25, 1.08, 0.41, 0.05, 0.24, 0.05, silver)
	Dress.box(
		F,
		"GateIntercom",
		-1.78,
		1.48,
		0.48,
		0.14,
		0.22,
		0.05,
		{ color = INK, material = METAL }
	)
	Dress.box(F, "YardWallR", 3.5, 2.98, 0.22, 4.85, 0.96, 0.44, brick, true)
	Dress.box(F, "WallCapR", 3.5, 3.49, 0.22, 4.92, 0.08, 0.48, trimStone)
	-- 좌측 담장 뒤 5월 보라색 라일락 관목(aJTu22:22 실측, MeshTemplates.placeShrub)
	placeShrubOnFace(
		F,
		"LilacShrub",
		-4.75,
		1.65,
		0.12,
		1.45,
		1.65,
		1.2,
		rgb(156, 114, 158),
		"azalea"
	)
	placeShrubOnFace(
		F,
		"YardBushL",
		-5.55,
		1.55,
		0.12,
		0.95,
		0.95,
		0.85,
		rgb(84, 122, 62),
		"boxwood"
	)
	weldedJoints(F, "BrickJointsF", -h + 0.1, h - 0.1, 0.6, 3.2, 0.55, 1.1, 0.01, rgb(138, 108, 86))
	addrPlate(F, -1.78, 1.94, 0.49, "5")
	Dress.box(F, "SecuritySticker", -1.78, 1.66, 0.48, 0.22, 0.14, 0.02, {
		color = rgb(232, 232, 228),
	})
	cctvCam(F, 1.08, 3.15, 0.42)
	dressBackAndSides({ L, B, R }, { 1.72, 4.8 }, WHITE, GLASS_BLUE, 6.2)
end

-- ============================================================================
-- 2) 강남11길 7: 붉은 적벽돌 2층 주택 + 좌측 흰 곡면 발코니 띠·검은 철제 난간 +
--    우측 상단 3연 마름모 벽돌 장식 + 대형 3연 거실창 + 콘크리트 기단·금빛 펜스·양개 차량대문
-- 근거: m918YaLOUFuy2RdC68Jn-w(20°), frHqQyQJG45_1ISUx2Zn0w(20°)
-- ============================================================================
Gangnam11["강남11길 7"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.35, 0, 0.94) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.5
	local brick: Dress.Look = { color = rgb(142, 86, 72), family = "brick_red" }
	local brickCap: Dress.Look = { color = rgb(114, 66, 56), family = "brick_red" }
	local diamond: Dress.Look = { color = rgb(58, 46, 42), family = "slate_stone" }
	local bandW: Dress.Look = { color = rgb(236, 236, 232), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(40, 46, 48), material = METAL }
	local gateDark: Dress.Look = { color = rgb(46, 50, 56), material = METAL }
	local gateTrim: Dress.Look = { color = rgb(198, 200, 204), material = METAL }
	local railGold: Dress.Look = { color = rgb(196, 178, 128), material = METAL }
	local plinth: Dress.Look = { color = rgb(156, 156, 152), family = "painted_concrete" }

	Dress.mass(F, "HouseMass", -h, h, 0, TOP, 0, b.D, brick)
	-- 깊은 암회색 처마 지붕 + 빗물받이 홈통 + 옥상 굴뚝·물탱크
	Dress.box(
		F,
		"RoofEave",
		0,
		TOP + 0.18,
		-b.D / 2 + 0.1,
		b.W + 0.55,
		0.28,
		b.D + 0.65,
		roofDark,
		true
	)
	Dress.box(F, "RoofGutterF", 0, TOP + 0.04, 0.42, b.W + 0.55, 0.1, 0.1, roofDark)
	Dress.box(F, "RoofChimney", 1.2, TOP + 0.72, -3.2, 0.55, 0.9, 0.55, brick)
	Dress.box(F, "ChimneyCap", 1.2, TOP + 1.2, -3.2, 0.68, 0.08, 0.68, roofDark)
	rooftopTank(F, -2.6, TOP + 0.32, b.D - 2.4)

	-- 우측 상단 3연 마름모 벽돌 포인트(속이 빈 이중 마름모 패턴, m918Ya:20 실측)
	for _, du in { 1.8, 3.4, 5.0 } do
		local dm = Dress.box(F, "BrickDiamond", du, 5.22, 0.03, 0.54, 0.54, 0.05, diamond)
		dm.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
		local inner = Dress.box(F, "BrickDiamondIn", du, 5.22, 0.055, 0.28, 0.28, 0.04, brick)
		inner.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	end
	-- 좌측 2층 시그니처 곡면 흰 발코니 띠(3분할 굴곡) + 검은 철제 난간 + 천장 소핏
	Dress.box(F, "BalconySlabC", -2.9, 3.62, 0.28, 3.2, 0.36, 0.54, bandW)
	for _, s in { -1, 1 } do
		local wing =
			Dress.box(F, "BalconySlabW", -2.9 + s * 2.1, 3.62, 0.18, 1.35, 0.36, 0.48, bandW)
		wing.CFrame *= CFrame.Angles(0, -s * math.rad(14), 0)
	end
	Dress.box(F, "BalconySoffit", -2.9, 5.92, 0.22, 5.6, 0.22, 0.48, roofDark)
	weldedRail(F, "PorchRail2F", -2.9, 3.8, 0.46, 5.1, 0.98, 16, gateDark, false)
	windowRich(F, -2.9, 4.88, 3.2, 1.55, { frame = INK, glass = GLASS_DARK, cols = 3 })
	-- 1층 창·현관 풀 어셈블리 + 우측 대형 3연 거실창(창대·빗물얼룩)
	windowRich(F, -3.55, 1.98, 2.25, 1.22, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	doorDetail(F, -0.58, 0.28, 0.02, 1.22, 2.25, rgb(172, 170, 166), rgb(134, 128, 124), {
		glass = false,
		mat = true,
		pushPlate = true,
		keypad = true,
	})
	Dress.box(F, "EntryStep", -0.58, 0.14, 0.22, 1.55, 0.28, 0.38, plinth)
	wallLantern(F, -1.45, 2.45, 0.04)
	windowRich(F, 3.45, 2.15, 4.15, 2.12, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	-- 전면 콘크리트 옹벽 기단(줄눈+물얼룩) + 적벽돌 담장 + 3기둥 + 금빛 장식 펜스 + 정원 관목
	Dress.box(F, "PlinthWall", 1.2, 0.38, 0.36, 10.7, 0.76, 0.2, plinth, true)
	weldedJoints(F, "PlinthSeams", -4.0, 6.4, 0.15, 0.65, 0.5, 2.2, 0.468, rgb(118, 118, 114))
	Dress.box(F, "BrickWallLow", 1.2, 1.1, 0.36, 10.7, 0.68, 0.18, brick, true)
	for _, pu in { -3.9, 1.0, 6.2 } do
		Dress.box(F, "WallPier", pu, 1.18, 0.36, 0.54, 2.16, 0.24, brick, true)
		Dress.box(F, "WallPierCap", pu, 2.28, 0.36, 0.6, 0.1, 0.3, brickCap)
	end
	Dress.box(F, "PierWhiteBase", -3.9, 0.2, 0.37, 0.58, 0.4, 0.26, bandW)
	weldedRail(F, "LotFenceL", -1.45, 1.44, 0.36, 4.3, 0.64, 14, railGold, false)
	weldedRail(F, "LotFenceR", 3.6, 1.44, 0.36, 4.6, 0.64, 15, railGold, false)
	-- 담장 뒤 실사 정원 관목(MeshTemplates.placeShrub)
	for _, su in { -2.2, -0.5, 2.5, 4.6 } do
		placeShrubOnFace(
			F,
			"YardShrub",
			su,
			1.15,
			0.14,
			1.2,
			0.75,
			0.8,
			rgb(86, 118, 58),
			"boxwood"
		)
	end
	-- 좌측 은회색 테두리+흑색 패널+금빛 상부 격자 양개 차량대문(m918Ya:20 실측)
	Dress.box(F, "DriveGateFrame", -5.4, 1.14, 0.34, 2.42, 2.1, 0.08, gateTrim, true)
	Dress.box(F, "DriveGatePanel", -5.4, 0.72, 0.36, 2.2, 1.02, 0.06, gateDark)
	weldedRail(F, "DriveGateTop", -5.4, 1.32, 0.36, 2.18, 0.72, 8, railGold, false)
	Dress.box(F, "GateMailbox", -3.9, 1.38, 0.49, 0.28, 0.34, 0.12, {
		color = rgb(166, 168, 172),
		material = METAL,
	})
	addrPlate(F, -3.9, 1.88, 0.49, "7")
	cctvCam(F, 6.2, 2.45, 0.38)
	downpipe(F, 6.35, 0.1, TOP, 0.02, INK)
	dressBackAndSides({ L, R, B }, { 1.9, 4.9 }, WHITE, GLASS_BLUE, TOP)
end

-- ============================================================================
-- 3) 강남11길 13: 3단 단차 적벽돌 2층 주택 + 선명한 흰 수평 슬래브 띠 +
--    긴 진녹색 리브 어닝 + 우측 원목 야외 테이블·화분 + 좌측 방범창·계단·난간·어두운 녹색 현관문
-- 주의: R(SSE) 은 강남11길 15 와 0.22m 간극이므로 R 면 돌출 0.06m 이하 유지.
-- 근거: 5bNBb8zO_iBOMYN-00G9lw(52°), YAf0uF2Ib4BeQj537pGt8Q(60°)
-- ============================================================================
Gangnam11["강남11길 13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, B = b.front, b.left, b.back
	local h = b.W / 2
	local brick: Dress.Look = { color = rgb(118, 76, 64), family = "brick_red" }
	local slabW: Dress.Look = { color = rgb(230, 228, 224), family = "painted_concrete" }
	local woodTable: Dress.Look = { color = rgb(164, 118, 68), family = "wood_slat" }
	local greenAwning = rgb(22, 96, 72)
	local silver: Dress.Look = { color = PIPE_SILVER, material = METAL }

	-- 1층 전폭 적벽돌 + 좌측 돌출 현관타워(PAIRS 13 실측) + 2층·3층 계단식 단차 볼륨
	Dress.mass(F, "Body1F", -h, h, 0, 3.6, 0, b.D, brick)
	Dress.mass(F, "LeftEntryTower", -h, -3.7, 0, 4.15, -0.28, 2.2, brick)
	Dress.mass(F, "Upper2F", -4.4, 3.8, 3.6, 5.7, 1.2, b.D - 0.6, brick)
	Dress.mass(F, "StairCap", -4.4, 0.8, 5.7, 6.55, 2.2, b.D - 2.0, brick)
	-- 흰 수평 슬래브 띠 3단 + 좌측 타워 랩핑 흰 띠(R 면은 15 와 0.22m 초근접이므로 R 돌출 0m)
	Dress.box(F, "SlabBand1", -0.02, 3.18, 0.08, b.W - 0.04, 0.3, 0.16, slabW)
	Dress.box(F, "SlabBand2", -0.3, 5.18, -1.14, 8.26, 0.26, 0.14, slabW)
	Dress.box(F, "SlabBand3", -1.8, 6.46, -2.14, 5.26, 0.2, 0.14, slabW)
	Dress.box(F, "LeftCornerBand", -4.75, 2.95, 0.3, 2.18, 0.56, 0.24, slabW)
	weldedJoints(F, "BrickCoursesF", -h + 0.1, h - 0.1, 0.5, 2.95, 0.5, 1.2, 0.01, rgb(92, 54, 46))
	-- 1층 분리된 진녹색 2연 리브 어닝(PAIRS 13 실측 좌·우 2단 분할!) + 우측 3연 거실창 + 원목 야외 테이블
	ribbedAwning(F, -1.55, 2.76, 2.55, 0.44, 0.22, greenAwning, 3)
	ribbedAwning(F, 2.55, 2.76, 5.45, 0.44, 0.22, greenAwning, 4)
	windowRich(F, 2.2, 1.68, 4.15, 1.48, { frame = WHITE, glass = GLASS_DARK, cols = 3 })
	-- 5bNBb8:52 우측 창 아래 원목 테이블 + 실사 화분(w <= 0.44m)
	Dress.box(F, "PatioTableTop", 3.55, 0.82, 0.26, 1.85, 0.07, 0.38, woodTable)
	for _, lx in { 2.75, 4.35 } do
		Dress.box(F, "PatioTableLeg", lx, 0.41, 0.26, 0.07, 0.82, 0.34, woodTable)
	end
	pottedPlant(F, 1.45, 0.02, 0.24, 0.34, 0.34, rgb(146, 86, 62), rgb(82, 124, 58), "boxwood")
	pottedPlant(F, 2.05, 0.02, 0.24, 0.28, 0.28, rgb(186, 178, 168), rgb(94, 134, 68), "pot_plant")
	-- 접힌 파라솔(5bNBb8:52 좌측 벽 앞 실측)
	Dress.box(F, "FoldedParasol", -1.9, 0.92, 0.2, 0.18, 1.75, 0.18, {
		color = rgb(212, 206, 194),
		material = Enum.Material.Fabric,
	})
	-- 좌측 세로 방범창 + 깊은 진녹색 현관문 풀 어셈블리 + 3단 콘크리트 계단 + 은색 손잡이 난간
	windowRich(F, -3.15, 1.75, 0.64, 1.12, {
		frame = INK,
		glass = GLASS_DARK,
		cols = 1,
		grille = INK,
	})
	doorDetail(F, -4.65, 0.36, 0.02, 1.25, 2.28, rgb(28, 46, 40), rgb(34, 58, 48), {
		glass = true,
		mat = true,
		pushPlate = true,
		keypad = true,
	})
	for i = 0, 2 do
		Dress.box(F, "EntryStep", -4.65, 0.06 + i * 0.12, 0.32 - i * 0.08, 1.55, 0.12, 0.24, slabW)
	end
	weldedRail(F, "PorchHandrail", -3.9, 0.15, 0.26, 0.55, 0.88, 2, silver, false)
	wallLantern(F, -3.9, 2.48, 0.05)
	gasPipeAndMeter(F, -5.45, 0.15, 3.1, 0.02, true)
	cableBox(F, -3.65, 1.45, 0.02)
	cctvCam(F, -4.1, 2.95, 0.14)
	addrPlate(F, -5.3, 2.02, 0.14, "13")
	-- 옥상 파라펫·두겁(R 면 외측 돌출 0m) + 물탱크
	local capLook: Dress.Look = { color = rgb(126, 74, 62), material = METAL }
	for _, pf in { F, B, L, b.right } do
		local long = if pf == F or pf == B then pf.width - 0.04 else pf.width - 0.4
		Dress.box(pf, "Parapet", 0, 3.76, -0.1, long, 0.32, 0.2, brick, true)
		Dress.box(pf, "Coping", 0, 3.96, -0.1, long, 0.08, 0.2, capLook)
	end
	rooftopTank(F, 1.6, 5.72, b.D - 2.6)
	dressBackAndSides({ L, B }, { 1.72 }, WHITE, GLASS_BLUE, 3.95)
end

-- ============================================================================
-- 4) 강남11길 15: 1층 흰 골판 차고 셔터 2연(상단 셔터박스·중앙 선홈통·번호판 15) +
--    우측 어두운 목재 미닫이 대문·강철 트랙·진입 램프 + 지붕 경사 태양열 온수기(삼각 트러스·은색 배관)·태양광
-- 주의: L(NNW) 은 강남11길 13 과 0.22m 간극이므로 L 면 돌출 0.06m 이하 유지.
-- 근거: YAf0uF2Ib4BeQj537pGt8Q(60°), jxPQSJx5kN6t-rsiHqA2cg(64°)
-- ============================================================================
Gangnam11["강남11길 15"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h, TOP = b.W / 2, 3.45
	local sidingW: Dress.Look = { color = rgb(232, 232, 228), family = "dryvit" }
	local shutterCol = rgb(222, 220, 214)
	local darkGate: Dress.Look = { color = rgb(40, 34, 30), family = "wood_slat" }
	local roofDark: Dress.Look = { color = rgb(42, 46, 52), material = METAL }
	local solarBlue: Dress.Look = { color = rgb(36, 48, 68), material = METAL, reflect = 0.24 }
	local silver: Dress.Look = { color = rgb(196, 200, 206), material = METAL }
	local concretePlinth: Dress.Look = { color = rgb(156, 152, 146), family = "painted_concrete" }

	-- 1층 본체 + 어두운 금속 평지붕(L 면 외측 돌출 0m)
	Dress.mass(F, "HouseMass", -h, h, 0, TOP, 0, b.D, sidingW)
	Dress.box(F, "RoofSlab", 0, TOP + 0.1, -b.D / 2, b.W - 0.04, 0.2, b.D + 0.16, roofDark, true)
	Dress.box(F, "BaseCurb", -2.55, 0.12, 0.12, 7.6, 0.24, 0.22, concretePlinth, true)
	-- 좌측 2연 흰 골판 차고 셔터 풀 어셈블리 + 중앙 아연도금 선홈통 + 번호판 15(YAf0uF:60 실측)
	shutterDetail(F, -4.45, 0.24, 0.08, 3.55, 2.38, shutterCol, rgb(174, 176, 180))
	shutterDetail(F, -0.65, 0.24, 0.08, 3.55, 2.38, shutterCol, rgb(174, 176, 180))
	downpipe(F, -2.55, 0.12, 3.05, 0.08, PIPE_SILVER)
	Dress.box(F, "RoofEaveTrim", -2.55, 2.94, 0.12, 7.7, 0.14, 0.22, silver)
	addrPlate(F, 0.95, 2.02, 0.16, "15")
	-- 우측 어두운 목재 미닫이 대문 + 상부 고창 + 강철 가이드 트랙 + 진입 경사로 램프 + 우단 붉은 수거함
	Dress.box(F, "GateFrame", 3.8, 1.48, 0.08, 4.95, 2.7, 0.1, roofDark)
	Dress.box(F, "GateTransom", 3.8, 2.6, 0.1, 4.5, 0.32, 0.05, { color = CREAM })
	Dress.box(F, "WoodGate", 3.65, 1.25, 0.14, 4.5, 2.26, 0.06, darkGate)
	weldedJoints(F, "GatePlanks", 1.5, 5.8, 0.2, 2.3, 2.1, 0.26, 0.175, rgb(24, 20, 18))
	Dress.box(F, "GateTrackTop", 3.65, 2.42, 0.16, 4.7, 0.07, 0.08, silver)
	Dress.box(F, "GateHandle", 1.72, 1.15, 0.19, 0.05, 0.26, 0.05, silver)
	local ramp = Dress.box(F, "DriveRamp", 5.25, 0.07, 0.34, 1.45, 0.08, 0.44, {
		color = rgb(104, 62, 52),
		material = METAL,
	})
	ramp.CFrame *= CFrame.Angles(math.rad(10), 0, 0)
	Dress.box(F, "SideBandR", 6.15, 1.45, 0.1, 0.62, 2.7, 0.14, sidingW)
	Dress.box(
		F,
		"RedBin",
		6.32,
		0.52,
		0.24,
		0.36,
		0.72,
		0.32,
		{ color = RED_MAIL, material = METAL }
	)
	-- 지붕 좌측 시그니처 태양열 온수기(PAIRS 15 실측: 13번지 쪽 좌측 -3.4m 위치, 삼각 강철 트러스 + 은색 배관!)
	for _, bx in { -4.45, -3.35, -2.25 } do
		Dress.box(F, "SolarLegF", bx, TOP + 0.38, -1.2, 0.06, 0.72, 0.06, silver)
		Dress.box(F, "SolarLegB", bx, TOP + 0.96, -2.95, 0.06, 1.88, 0.06, silver)
		local brace = Dress.box(F, "SolarBrace", bx, TOP + 1.06, -2.08, 0.05, 0.05, 2.15, silver)
		brace.CFrame *= CFrame.Angles(math.rad(35), 0, 0)
	end
	for _, cx in { -4.2, -3.35, -2.5 } do
		local col = Dress.box(F, "SolarCollector", cx, TOP + 1.2, -2.1, 0.78, 0.08, 2.05, solarBlue)
		col.CFrame *= CFrame.Angles(math.rad(35), 0, 0)
		Dress.box(F, "SolarFrame", cx, TOP + 1.2, -2.1, 0.82, 0.05, 2.1, silver).CFrame = col.CFrame
	end
	local tank = Dress.box(F, "SolarTank", -3.35, TOP + 1.92, -2.92, 2.45, 0.54, 0.54, silver)
	tank.Shape = Enum.PartType.Cylinder
	-- 은색 단열 배관 2가닥(YAf0uF:60 실측)
	for _, px in { -4.6, -4.4 } do
		Dress.box(F, "SolarFlexPipe", px, TOP + 1.05, -2.7, 0.09, 1.85, 0.09, silver)
	end
	-- 우측 태양광 PV 패널 3연 + 지지대
	for _, px in { 1.1, 2.8, 4.5 } do
		local pv = Dress.box(F, "SolarPV", px, TOP + 0.44, -3.2, 1.55, 0.06, 2.8, solarBlue)
		pv.CFrame *= CFrame.Angles(math.rad(12), 0, 0)
	end
	weldedJoints(
		R,
		"SidingJointsR",
		-b.D / 2 + 0.2,
		b.D / 2 - 0.2,
		0.4,
		TOP - 0.2,
		0.28,
		nil,
		0.01,
		rgb(188, 188, 184)
	)
	dressBackAndSides({ R, B }, { 1.72 }, WHITE, GLASS_DARK, TOP)
end

-- ============================================================================
-- 5) 강남11길 18: 자연석 축대 위 2층 적벽돌·회색 화강석 주택 + 2단 목재 격자 데크 +
--    검은 장식 철제 난간 + 캔틸레버 차양 + 콘크리트 계단 + 목재 울타리·번호판 18·우체통
-- 주의: B(WSW) 는 d3_083 과 0.69m, R(NNW) 은 강남10길 19-16 과 1.24m → B/R 돌출 최소화.
-- 근거: jxPQSJx5kN6t-rsiHqA2cg(244°), _Wmdu5uOOJSA8g1BxocVEQ(137°)
-- ============================================================================
Gangnam11["강남11길 18"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.91, 0, -0.42) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.4
	local brick: Dress.Look = { color = rgb(162, 96, 76), family = "brick_red" }
	local grayStone: Dress.Look = { color = rgb(124, 128, 134), family = "granite_panel" }
	local plinthStone: Dress.Look = { color = rgb(98, 96, 92), family = "slate_stone" }
	local boulderLook: Dress.Look = { color = rgb(116, 114, 108), family = "slate_stone" }
	local woodDark: Dress.Look = { color = rgb(106, 74, 48), family = "wood_slat" }
	local woodPost: Dress.Look = { color = rgb(88, 58, 36), family = "wood_slat" }
	local roofNavy: Dress.Look = { color = rgb(38, 44, 56), material = METAL }
	local ironDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }

	-- 하부 조경석 기단 + 좌측 적벽돌 본채 + 우측 회색 화강석 증축부(granite_panel 자체 600mm 줄눈 사용)
	Dress.mass(F, "StonePlinth", -h, h, 0, 1.35, 0, b.D, plinthStone)
	Dress.mass(F, "BrickWing", -h, -1.0, 1.35, TOP, 0.2, b.D, brick)
	Dress.mass(F, "GrayWing", -1.0, h, 1.35, TOP, 0, b.D - 1.2, grayStone)
	-- 전면 자연 조경석 축대(jxPQSJ:244 실측: 다각형 덩어리 조경석 + 틈새 식생)
	for i, bx in { -3.9, -2.5, -1.1, 0.35, 1.85, 3.35, 4.35 } do
		local bw = 1.15 + (i % 2) * 0.24
		local bh = 0.92 + (i % 3) * 0.16
		local rock = Dress.box(
			F,
			"RetainBoulder",
			bx,
			bh * 0.5,
			0.22 + (i % 2) * 0.06,
			bw,
			bh,
			0.36,
			boulderLook,
			true
		)
		rock.CFrame *= CFrame.Angles(0, math.rad((i * 7) % 15 - 7), math.rad((i * 5) % 9 - 4))
	end
	placeShrubOnFace(F, "RockMoss1", -0.4, 1.05, 0.26, 0.65, 0.45, 0.4, rgb(82, 114, 58), "fern")
	placeShrubOnFace(F, "RockMoss2", 2.6, 1.05, 0.26, 0.75, 0.42, 0.4, rgb(88, 122, 62), "fern")
	-- 어두운 남색 경사지붕 + 후면 태양광
	Dress.box(
		F,
		"RoofEaveL",
		(-h - 1.0) / 2,
		TOP + 0.16,
		-(0.2 + b.D) / 2,
		h - 0.6,
		0.26,
		b.D + 0.1,
		roofNavy,
		true
	)
	Dress.box(
		F,
		"RoofCapR",
		(-1.0 + h) / 2,
		TOP + 0.12,
		-(b.D - 1.2) / 2,
		h + 1.1,
		0.2,
		b.D - 1.0,
		roofNavy,
		true
	)
	local pv = Dress.box(B, "SolarBack", 0.6, TOP + 0.45, -2.5, 3.6, 0.06, 2.2, {
		color = rgb(34, 46, 68),
		material = METAL,
		reflect = 0.2,
	})
	pv.CFrame *= CFrame.Angles(math.rad(16), 0, 0)
	-- 우측 회색 석재 전면: 대형 슬라이딩 유리문 + 캔틸레버 접이식 어닝(리브 포함) + 2층 창 + 우측 상단 실외기
	windowRich(F, 1.85, 3.05, 3.25, 2.15, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	windowRich(F, 1.85, 5.2, 2.6, 1.25, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	ribbedAwning(F, 1.85, 4.35, 4.0, 0.52, 0.18, rgb(42, 44, 48), 4)
	acUnit(F, 4.15, 5.15, 0.02, true, 0.7)
	wallLantern(F, -0.35, 3.45, 0.04)
	-- 시그니처 2단 목재 X격자 데크 스커트 + 4개 목재 지주 + 검은 철제 난간(w <= 0.54m)
	Dress.box(F, "DeckFloor", 1.85, 1.85, 0.28, 5.2, 0.14, 0.56, woodDark)
	Dress.box(F, "DeckMidRail", 1.85, 1.05, 0.46, 5.15, 0.1, 0.1, woodPost)
	for _, px in { -0.68, 1.0, 2.7, 4.38 } do
		Dress.box(F, "DeckPost", px, 1.08, 0.46, 0.12, 2.15, 0.12, woodPost, true)
	end
	weldedLattice(F, "LotFenceDeckUp", 1.85, 1.08, 0.46, 5.05, 0.74, 5, woodDark, false)
	weldedLattice(F, "LotFenceDeckLo", 1.85, 0.24, 0.46, 5.05, 0.78, 5, woodDark, true)
	weldedRail(F, "PorchRailDeck", 1.85, 1.92, 0.46, 5.1, 0.98, 16, ironDark, false)
	-- 좌측 적벽돌 창·콘크리트 계단 + 현관문 + 목재 대문·번호판 18·빨간 우체통(jxPQSJ:244 실측)
	windowRich(
		F,
		-3.15,
		2.85,
		1.55,
		1.15,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.18 }
	)
	windowRich(F, -3.15, 5.0, 1.65, 1.2, { frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.18 })
	doorDetail(F, -1.85, 1.65, -0.16, 1.1, 2.15, INK, rgb(76, 54, 42), { glass = true, mat = true })
	for i = 0, 4 do
		Dress.box(
			F,
			"EntryStair",
			-1.85,
			0.18 + i * 0.28,
			0.42 - i * 0.1,
			1.25,
			0.26,
			0.22,
			{ color = rgb(164, 162, 158), family = "painted_concrete" }
		)
	end
	weldedLattice(F, "LotFenceGate", -3.15, 0.12, 0.46, 1.8, 1.45, 2, woodDark, true)
	Dress.box(F, "WoodBoardSign", -4.45, 0.96, 0.46, 0.95, 0.85, 0.08, {
		color = rgb(174, 134, 88),
		family = "wood_slat",
	})
	Dress.box(F, "MailboxRed", -4.78, 1.15, 0.49, 0.24, 0.34, 0.14, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(F, -4.35, 1.02, 0.51, "18")
	Dress.box(F, "SecuritySticker", -4.35, 0.72, 0.51, 0.26, 0.14, 0.02, {
		color = rgb(186, 46, 42),
	})
	dressBackAndSides({ L, R }, { 2.8, 5.0 }, WHITE, GLASS_BLUE, TOP)
	windowRich(B, 2.8, 2.8, 1.35, 1.15, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	windowRich(B, 2.8, 5.0, 1.35, 1.15, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	ventCap(B, -2.2, 2.5, 0)
end

-- ============================================================================
-- 6) 강남11길 22: 회갈색 벽돌 1층+다락 박공주택 + 차콜 골강판 박공지붕(ribStep!) +
--    자연석 옹벽·차고 셔터·흰 장식 양개 철제 대문 + 목재 격자 테라스 난간
-- 근거: jxPQSJx5kN6t-rsiHqA2cg(154°), V9jEfT_m7RFjB4bScDbYKg(338°)
-- ============================================================================
Gangnam11["강남11길 22"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.4
	local grayBrick: Dress.Look = { color = rgb(118, 114, 112), family = "brick_beige" }
	local fieldStone: Dress.Look = { color = rgb(134, 108, 86), family = "slate_stone" }
	local stoneCap: Dress.Look = { color = rgb(156, 134, 112), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local shutterPale = rgb(224, 226, 228)
	local woodBrown: Dress.Look = { color = rgb(112, 76, 52), family = "wood_slat" }

	-- 하부 자연석 기단 + 적층 자연석 릴리프 + 상부 회갈색 벽돌 본체
	Dress.mass(F, "StoneBase", -h, h, 0, 2.1, 0, b.D, fieldStone)
	Dress.mass(F, "UpperBody", -h, h, 2.1, TOP, 0.35, b.D, grayBrick)
	weldedJoints(
		F,
		"StoneCourses",
		-h + 0.1,
		h - 0.1,
		0.3,
		1.95,
		0.34,
		0.95,
		0.014,
		rgb(88, 68, 52)
	)
	Dress.box(F, "StoneCoping", 0, 2.12, -0.1, b.W + 0.12, 0.12, 0.44, stoneCap)
	-- NNW(R)·SSE(L) 박공벽 + 스탠딩심 차콜 금속 박공지붕(ribStep=1.1, crops3 TL 실측!)
	local roofSpan = R.width - 0.35
	local roofR: Dress.Face = {
		cf = R.cf * CFrame.new(V(0.175, 0, 0) * SPM),
		width = roofSpan,
		parent = R.parent,
	}
	local roofL: Dress.Face = {
		cf = L.cf * CFrame.new(V(-0.175, 0, 0) * SPM),
		width = roofSpan,
		parent = L.parent,
	}
	Dress.gable(roofR, "GableR", TOP, roofSpan, 1.95, 0.25, grayBrick)
	Dress.gable(roofL, "GableL", TOP, roofSpan, 1.95, 0.25, grayBrick)
	Dress.pitched(roofR, roofSpan, b.W, TOP, 1.95, 0.26, roofDark, 1.25)
	Dress.box(F, "RoofGutterF", 0, TOP - 0.05, -0.08, b.W + 0.4, 0.09, 0.1, roofDark)
	-- 전면(F=ENE) 하부 옅은 하늘색 차고 롤러 셔터 + 우측 목재 쪽문 + 흰 장식 양개 철제 대문
	shutterDetail(F, -1.65, 0.05, 0.08, 3.15, 1.9, shutterPale, rgb(146, 162, 174))
	wallLantern(F, 0.12, 1.88, 0.04)
	doorDetail(F, 1.95, 0.1, 0.02, 1.1, 1.88, INK, rgb(92, 62, 42), { glass = false, mat = false })
	weldedLattice(F, "LotFenceGate", 1.95, 0.06, 0.26, 2.65, 1.85, 4, {
		color = WHITE,
		material = METAL,
	}, true)
	Dress.box(F, "GateMailbox", 3.38, 1.32, 0.14, 0.26, 0.32, 0.12, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(F, 3.38, 1.78, 0.14, "22")
	-- 상부 목재 격자 테라스 난간 + 기둥 5개 + 전면·박공면 창
	for _, pu in { -3.55, -1.78, 0, 1.78, 3.55 } do
		Dress.box(F, "DeckPost", pu, 2.58, -0.06, 0.11, 0.98, 0.11, woodBrown)
	end
	weldedLattice(F, "PorchRailFront", 0, 2.12, -0.06, b.W - 0.3, 0.92, 6, woodBrown, false)
	windowRich(F, -1.45, 3.35, 1.85, 1.12, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.34 })
	windowRich(F, 1.7, 3.35, 1.55, 1.12, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.34 })
	windowRich(R, 0.175, 3.35, 2.25, 1.18, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(R, 0.175, 5.02, 1.25, 0.82, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	pottedPlant(F, -3.45, 0.02, 0.24, 0.3, 0.32, rgb(138, 86, 62), rgb(82, 118, 56), "boxwood")
	downpipe(F, -3.52, 0.1, TOP, 0.04, INK)
	dressBackAndSides({ L, B }, { 3.35 }, INK, GLASS_DARK, TOP)
end

-- ============================================================================
-- 7) 강남11길 30: 코너 모던 밝은 회색 대형 판석 2층 빌라 + 판석 줄눈 + 금색 조명 세로바 +
--    쌍둥이 빨간 캐노피 + 개방 1층 코너 타워 + 삼색 줄무늬 차고 셔터 + 조경석 코너 옹벽·검은 철제 대문
-- 근거: V9jEfT:248, 01dXXIv:281, LpZFs1:334, AoMerj:352
-- ============================================================================
Gangnam11["강남11길 30"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local hl = L.width / 2 -- 6.75m
	local panelLight: Dress.Look = { color = rgb(206, 206, 204), family = "granite_panel" }
	local stoneRetain: Dress.Look = { color = rgb(174, 168, 156), family = "granite_panel" }
	local retainCap: Dress.Look = { color = rgb(146, 142, 134), family = "granite_panel" }
	local trimDark: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local goldBar: Dress.Look = { color = rgb(206, 180, 102), material = METAL, reflect = 0.28 }
	local redCanopy: Dress.Look = { color = rgb(168, 30, 38), material = METAL }
	local woodBrown: Dress.Look = { color = rgb(94, 58, 36), family = "wood_slat" }

	-- L(SSE) 좌표계 기준 3단 비대칭 모던 매스(granite_panel 자체 600mm 줄눈 사용 → 수동 줄눈 제거!)
	-- F(ENE) 셔터(1층 v=0..2.45) 위 2층 코너 개방 포치(PAIRS 30·01dXXIv·LpZFs1 실측: v=2.45..4.65 남·동 양면 개방!)
	Dress.mass(L, "WingLeft1F", -hl, -3.0, 0, 3.6, 0.3, F.width, panelLight)
	Dress.mass(L, "MainCenter", -3.0, 2.4, 0, 6.4, 0.1, F.width, panelLight)
	Dress.mass(L, "TowerBack1F", 2.4, hl, 0, 2.45, 0, F.width, panelLight)
	Dress.mass(L, "TowerPorchBackWall", 2.4, hl, 2.45, 4.65, 3.4, F.width, panelLight)
	Dress.mass(L, "TowerUpperTop", 2.4, hl, 4.65, 7.3, 0, F.width, panelLight)
	Dress.box(F, "PorchColR", -0.52, 3.55, -0.15, 0.24, 2.2, 0.24, trimDark, true)

	-- 우측 코너 타워 다크 스틸 기둥 2개(0..4.65) + 목재 천장 소핏(4.60) + 매립 다운라이트 2개(4.53 밀착)
	Dress.box(L, "TowerPostL", 2.55, 2.325, -0.15, 0.28, 4.65, 0.28, trimDark, true)
	Dress.box(L, "TowerPostR", hl - 0.16, 2.325, -0.15, 0.28, 4.65, 0.28, trimDark, true)
	Dress.box(L, "TowerSoffit", 4.55, 4.6, -1.7, 4.2, 0.12, 3.4, woodBrown)
	for _, du in { 3.55, 5.55 } do
		Dress.box(
			L,
			"SoffitLight",
			du,
			4.53,
			-1.65,
			0.18,
			0.03,
			0.18,
			{ color = WARM_GLOW, material = NEON }
		)
	end
	-- 경사 다크 금속 지붕 파시아
	local roofC =
		Dress.box(L, "RoofMid", -0.3, 6.58, -F.width / 2, 5.7, 0.22, F.width + 0.3, trimDark, true)
	roofC.CFrame *= CFrame.Angles(0, 0, math.rad(-5))
	local roofT = Dress.box(
		L,
		"RoofTower",
		4.58,
		7.46,
		-F.width / 2,
		4.55,
		0.24,
		F.width + 0.3,
		trimDark,
		true
	)
	roofT.CFrame *= CFrame.Angles(0, 0, math.rad(-6))
	Dress.box(
		L,
		"RoofLeft1F",
		-4.85,
		3.7,
		-(0.3 + F.width) / 2,
		3.9,
		0.18,
		F.width - 0.1,
		trimDark,
		true
	)
	-- L(SSE) 정면: 목재 현관문 풀 어셈블리 + 빨간 캐노피 2개 + 창 + 빛나는 금색 세로 벽등 바 6기
	doorDetail(L, -1.9, 0.12, -0.12, 1.32, 2.32, INK, rgb(94, 58, 36), {
		glass = true,
		mat = true,
		pushPlate = true,
		keypad = true,
	})
	Dress.box(L, "RedCanopyDoor", -1.9, 2.66, 0.14, 1.7, 0.24, 0.44, redCanopy)
	windowRich(L, 0.75, 1.48, 2.52, 1.96, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.08 })
	Dress.box(L, "RedCanopyWin", 0.75, 2.62, 0.14, 2.84, 0.22, 0.42, redCanopy)
	windowRich(L, -0.45, 4.75, 0.64, 1.46, { frame = INK, glass = GLASS_DARK, cols = 1, w = -0.08 })
	windowRich(L, 0.65, 4.75, 0.64, 1.46, { frame = INK, glass = GLASS_DARK, cols = 1, w = -0.08 })
	windowRich(L, 4.65, 5.35, 2.18, 1.42, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(L, -4.65, 1.85, 1.62, 1.16, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.28 })
	for _, g in
		{
			{ -5.85, 2.25, 0.92, -0.26 },
			{ -5.5, 2.25, 0.92, -0.26 },
			{ -2.2, 5.1, 1.15, -0.06 },
			{ -1.35, 4.1, 0.85, -0.06 },
			{ 3.3, 5.7, 1.1, 0.04 },
			{ 5.9, 4.2, 0.9, 0.04 },
		}
	do
		Dress.box(L, "GoldBar", g[1], g[2], g[4], 0.16, g[3], 0.05, goldBar)
		Dress.box(
			L,
			"GoldBarGlow",
			g[1],
			g[2] - g[3] * 0.44,
			g[4] + 0.02,
			0.1,
			0.08,
			0.03,
			{ color = WARM_GLOW, material = NEON }
		)
	end

	-- F(ENE) 동측 도로면(PAIRS 30 실측): 삼색 줄무늬 차고 셔터 + 2층 개방 목재 포치(v=2.45..4.65) +
	--   우측 흰 골판 패널 위 흑색 가로창 + 실외기 + CCTV
	shutterDetail(F, -2.18, 0.08, 0.06, 2.85, 2.34, rgb(224, 224, 222), rgb(176, 178, 182), {
		{ 0.78, rgb(186, 48, 48) },
		{ 1.32, rgb(222, 186, 54) },
		{ 1.82, rgb(58, 118, 178) },
	})
	weldedLattice(F, "PorchRailTower", -2.18, 2.48, 0.06, 2.95, 0.96, 5, woodBrown, false)
	Dress.box(F, "EastWhitePanel", 1.8, 2.45, 0.04, 1.55, 1.35, 0.06, {
		color = rgb(232, 232, 230),
		family = "metal_panel",
	})
	windowRich(F, 1.8, 3.38, 1.48, 0.56, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(F, -2.18, 5.75, 2.2, 1.35, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.box(F, "GoldBarF", 1.75, 4.8, 0.04, 0.16, 1.1, 0.05, goldBar)
	acUnit(F, 0.55, 1.75, 0.02, false, 0.8) -- PAIRS 30 실측 셔터 우측 실외기!
	cctvCam(F, 0.25, 4.5, 0.04)

	-- 코너 2면(L·F) 크림 조경석 옹벽(두겁돌, granite_panel 자체 줄눈) + 검은 철제 펜스 + 좌측 장식 철대문
	Dress.box(L, "RetainL", 1.4, 0.64, 0.34, L.width - 2.6, 1.28, 0.18, stoneRetain, true)
	Dress.box(L, "RetainCapL", 1.4, 1.31, 0.34, L.width - 2.5, 0.08, 0.24, retainCap)
	weldedRail(L, "LotFenceL", 1.4, 1.34, 0.34, L.width - 2.7, 0.9, 24, trimDark, false)
	-- 좌측 장식 검은 철제 양개 대문(AoMerj:352 crops3 TR 실측!) + 우체통
	Dress.box(L, "GatePostL", -6.55, 0.96, 0.34, 0.14, 1.92, 0.14, trimDark, true)
	Dress.box(L, "GatePostR", -3.95, 0.96, 0.34, 0.14, 1.92, 0.14, trimDark, true)
	weldedLattice(L, "LotFenceGate", -5.25, 0.08, 0.34, 2.45, 1.65, 3, trimDark, true)
	Dress.box(L, "GatePostbox", -3.55, 1.45, 0.44, 0.24, 0.32, 0.12, {
		color = rgb(72, 74, 78),
		material = METAL,
	})
	Dress.box(F, "RetainF", 1.8, 0.68, 0.34, 4.15, 1.36, 0.18, stoneRetain, true)
	Dress.box(F, "RetainCapF", 1.8, 1.39, 0.34, 4.22, 0.08, 0.24, retainCap)
	weldedRail(F, "LotFenceF", 1.8, 1.42, 0.34, 4.05, 0.92, 12, trimDark, false)
	-- 마당 안 소나무·진달래 관목(AoMerj:352 & LpZFs1:334 실측, MeshTemplates.placeShrub)
	placeShrubOnFace(L, "YardAzalea", -6.2, 0.1, 0.12, 0.95, 0.72, 0.8, rgb(188, 86, 126), "azalea")
	placeShrubOnFace(
		L,
		"YardPineBush",
		1.2,
		0.6,
		0.12,
		1.35,
		1.45,
		1.1,
		rgb(64, 102, 56),
		"pine_dwarf"
	)
	placeShrubOnFace(L, "YardShrubR", 4.1, 0.6, 0.12, 1.25, 0.92, 0.9, rgb(86, 124, 62), "boxwood")

	addrPlate(L, -5.75, 1.55, -0.26, "30")
	downpipe(L, -3.05, 0.1, 6.4, -0.06, INK)
	windowRich(R, -4.4, 5.1, 1.48, 1.16, { frame = INK, glass = GLASS_DARK, cols = 2 })
	windowRich(R, 0.3, 4.9, 1.48, 1.16, { frame = INK, glass = GLASS_DARK, cols = 2 })
	dressBackAndSides({ B }, { 1.95 }, INK, GLASS_DARK, 6.4)
	gasPipeAndMeter(R, 3.2, 0.15, 4.2, 0, true)
end

-- ============================================================================
-- 8) 강남11길 32: 1층 대형 회색 3연 차고 셔터(수평 리브·손잡이·흰 쪽문·어두운 파시아) +
--    2층 차콜 테라스 난간·서까래가 있는 브론즈 폴리카보네이트 퍼골라 + 좌측 위성접시 + 우측 계단
-- 주의: L(WSW) 은 36 과 0.30m(L 돌출 0.06m 이하), F(SSE) 는 yard_060 과 1.00m(F 돌출 0.45m 이하).
-- 근거: _f2YphcCV8mLPIuzYozo0Q(354°), AoMerj3OH4uLMp2u3zmI-Q(352°)
-- ============================================================================
Gangnam11["강남11길 32"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h = b.W / 2
	local bodyBlue: Dress.Look = { color = rgb(206, 214, 222), family = "dryvit" }
	local darkMetal: Dress.Look = { color = rgb(36, 40, 46), family = "metal_panel" }
	local shutterGray = rgb(164, 168, 172)
	local silver: Dress.Look = { color = PIPE_SILVER, material = METAL }

	-- 1층 차고부 + 2층 셋백 주거 본체
	Dress.mass(F, "Garage1F", -h, h, 0, 3.55, 0, b.D, darkMetal)
	Dress.mass(F, "House2F", -h, h, 3.55, 6.65, 1.6, b.D, bodyBlue)
	Dress.box(F, "RoofCap2F", 0, 6.76, -b.D / 2 - 0.8, b.W + 0.08, 0.22, b.D - 1.4, darkMetal, true)
	-- 1층 3연 회색 차고 셔터 풀 어셈블리 + 중앙 수평 손잡이 + 소형 안내 스티커 + 우측 흰 쪽문
	shutterDetail(F, -3.15, 0.08, 0.08, 2.18, 2.66, shutterGray, rgb(52, 56, 62))
	shutterDetail(F, -0.85, 0.08, 0.08, 2.18, 2.66, shutterGray, rgb(52, 56, 62))
	shutterDetail(F, 1.45, 0.08, 0.08, 2.18, 2.66, shutterGray, rgb(52, 56, 62))
	Dress.box(F, "ShutterBarC", -0.85, 0.96, 0.14, 1.85, 0.045, 0.05, silver)
	Dress.box(F, "ShutterNotice", -2.55, 1.38, 0.14, 0.26, 0.2, 0.02, { color = WHITE })
	doorDetail(F, 3.55, 0.08, 0.04, 1.05, 2.25, rgb(186, 188, 192), rgb(232, 234, 236), {
		glass = false,
		mat = false,
		pushPlate = true,
		keypad = true,
	})
	-- 깊은 차콜 금속 파시아 띠 + 세로 패널 줄눈
	Dress.box(F, "FasciaBand", 0, 3.25, 0.14, b.W + 0.06, 0.68, 0.22, darkMetal)
	weldedJoints(F, "FasciaSeams", -h + 0.2, h - 0.2, 2.95, 3.55, 0.6, 0.95, 0.256, rgb(22, 24, 28))
	-- 2층 짙은 차콜 세로루버 테라스 스크린(PAIRS 32 실측: 촘촘한 흑색 스크린) + 6서까래 브론즈 퍼골라
	weldedRail(F, "TerraceRail2F", 0, 3.6, 0.18, b.W - 0.16, 1.32, 28, darkMetal, false)
	for _, pu in { -3.8, 0, 3.8 } do
		Dress.box(F, "PergolaPost", pu, 5.42, 0.18, 0.1, 2.1, 0.1, darkMetal)
	end
	Dress.box(F, "PergolaBeam", 0, 6.42, 0.22, 7.9, 0.12, 0.14, darkMetal)
	for i = 0, 5 do
		local ru = -3.75 + i * 1.5
		local rafter = Dress.box(F, "PergolaRafter", ru, 6.48, -0.55, 0.06, 0.08, 1.9, darkMetal)
		rafter.CFrame *= CFrame.Angles(math.rad(7), 0, 0)
	end
	local canopy = Dress.box(F, "PergolaCanopy", 0, 6.56, -0.55, 7.85, 0.06, 1.92, {
		color = rgb(174, 158, 138),
		material = Enum.Material.SmoothPlastic,
		reflect = 0.12,
	})
	canopy.Transparency = 0.42
	canopy.CFrame *= CFrame.Angles(math.rad(7), 0, 0)
	-- 좌측 위성접시 + 센서등(_f2Yphc:354 실측) + 우측 3단 진입 계단
	local dish = Dress.box(F, "SatDish", -4.45, 5.1, 0.26, 0.08, 0.56, 0.56, {
		color = WHITE,
		material = METAL,
	})
	dish.Shape = Enum.PartType.Cylinder
	dish.CFrame *= CFrame.Angles(0, math.rad(62), 0)
	wallLantern(F, 4.35, 2.55, 0.04)
	cctvCam(F, -4.35, 3.35, 0.24)
	for i = 0, 2 do
		Dress.box(
			R,
			"SideStep",
			-b.D / 2 + 1.2 + i * 0.4,
			0.12 + i * 0.18,
			0.18,
			0.45,
			0.24,
			0.32,
			{ color = rgb(146, 144, 140), family = "painted_concrete" }
		)
	end
	weldedRail(R, "SideStairRail", -b.D / 2 + 1.6, 0.35, 0.28, 1.4, 0.85, 4, darkMetal, false)
	-- 2층 창 + 측면 창(L 면은 36 과 0.30m 간극이므로 돌출 0m)
	windowRich(F, -2.05, 5.05, 2.25, 1.48, { frame = INK, glass = GLASS_BLUE, cols = 2, w = -1.58 })
	windowRich(F, 2.05, 5.05, 2.25, 1.48, { frame = INK, glass = GLASS_BLUE, cols = 2, w = -1.58 })
	addrPlate(F, 4.45, 2.0, 0.12, "32")
	dressBackAndSides({ R, B }, { 4.95 }, INK, GLASS_BLUE, 6.75)
end

-- ============================================================================
-- 9) 강남11길 36: 베이지 스터코 + 적벽돌 2층 주택 + 우측 밝은 흰 5단 가로 테라스 난간 +
--    좌측 구체 문주등 콘크리트 기둥 + 적벽돌 채움 목재 X대문 + 우측 콘크리트 포털·번호판 36
-- 주의: R(E) 은 32 와 0.30m(R 돌출 0.06m 이하), F(S) 는 yard_053 과 1.48m(F 돌출 0.45m 이하).
-- 근거: Z5ZOJ3bOtCRmZ5_p5PUOqw(353°), 1WUfCPGyCDXnbePwbw3ewQ(354°)
-- ============================================================================
Gangnam11["강남11길 36"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.13, 0, 0.99) })
	if not b then
		return
	end
	local F, L, B = b.front, b.left, b.back
	local h, TOP = b.W / 2, 6.6
	local stucco: Dress.Look = { color = rgb(186, 178, 162), family = "dryvit" }
	local brick: Dress.Look = { color = rgb(118, 76, 66), family = "brick_red" }
	local concrete: Dress.Look = { color = rgb(174, 170, 162), family = "painted_concrete" }
	local yellowBase: Dress.Look = { color = rgb(198, 178, 108), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local woodGate: Dress.Look = { color = rgb(138, 96, 66), family = "wood_slat" }

	-- 좌측 스터코 본체 + 중앙 적벽돌 현관 + 우측 거실·2층 선룸
	Dress.mass(F, "BodyLeft", -h, -1.8, 0, TOP, 0, b.D, stucco)
	Dress.mass(F, "BodyMid", -1.8, 1.8, 0, 3.5, 0, b.D, brick)
	Dress.mass(F, "BodyMid2F", -1.8, 5.6, 3.5, TOP, 1.2, b.D, stucco)
	Dress.mass(F, "BodyRight1F", 1.8, h, 0, 3.5, 0.1, b.D, brick)
	Dress.box(F, "RoofCap", 0, TOP + 0.12, -b.D / 2, b.W + 0.08, 0.22, b.D + 0.15, roofDark, true)
	Dress.box(F, "RoofGutter", 0, TOP - 0.02, 0.1, b.W, 0.08, 0.08, roofDark)
	-- 창 + 중앙 아치 흰 현관문 풀 어셈블리 + 2층 시그니처 밝은 흰 5단 가로 난간
	windowRich(F, -4.0, 1.82, 2.0, 1.48, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	windowRich(F, -4.0, 5.05, 2.0, 1.48, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "ArchFrame", 0, 1.48, 0.05, 1.88, 2.6, 0.08, { color = WHITE })
	doorDetail(F, 0, 0.24, 0.08, 1.32, 2.24, WHITE, rgb(232, 232, 228), {
		glass = true,
		mat = true,
		pushPlate = true,
		keypad = true,
	})
	Dress.box(F, "EntryStep", 0, 0.12, 0.22, 1.7, 0.24, 0.34, concrete)
	wallLantern(F, -1.18, 2.38, 0.04)
	windowRich(
		F,
		3.85,
		1.78,
		3.62,
		2.12,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.08 }
	)
	windowRich(F, 1.9, 5.05, 5.42, 1.76, { frame = WHITE, glass = GLASS_BLUE, cols = 4, w = -1.18 })
	weldedRail(F, "TerraceRail2F", 3.65, 3.5, -0.14, 4.45, 1.04, 5, {
		color = WHITE,
		material = METAL,
	}, true)
	-- 전면 콘크리트 기둥(좌측 상단 유리 구체 문주등!) + 적벽돌 채움 목재 X대문 + 우측 포털·번호판 36(Z5ZOJ3:353 실측)
	Dress.box(F, "YellowCurb", 0.4, 0.16, 0.35, 10.6, 0.32, 0.22, yellowBase, true)
	Dress.box(F, "YardWallL", -4.4, 0.96, 0.34, 3.0, 1.36, 0.18, brick, true)
	Dress.box(F, "YardWallCapL", -4.4, 1.66, 0.34, 3.08, 0.08, 0.24, concrete)
	for _, pu in { -2.75, 1.85, 5.2 } do
		Dress.box(F, "GatePier", pu, 1.24, 0.34, 0.44, 2.36, 0.28, concrete, true)
		Dress.box(F, "GatePierCap", pu, 2.44, 0.34, 0.5, 0.08, 0.34, concrete)
	end
	wallLantern(F, -2.75, 2.48, 0.34, "globe") -- Z5ZOJ3:353 좌측 기둥 위 둥근 유리등!
	Dress.box(F, "GateLintel", 3.52, 2.28, 0.34, 3.74, 0.26, 0.28, concrete)
	-- 적벽돌 채움 목재 X대문 + 우측 목재 쪽문
	Dress.box(F, "GateBrickFill", -0.45, 0.82, 0.31, 4.0, 1.36, 0.06, brick)
	weldedLattice(F, "LotFenceWood", -0.45, 0.1, 0.35, 4.1, 1.48, 2, woodGate, true)
	weldedLattice(F, "SidePedGate", 3.52, 0.1, 0.34, 2.65, 1.5, 2, woodGate, true)
	-- 담장 뒤 실사 정원수·관목(1WUfCP:354 실측, MeshTemplates.placeShrub)
	placeShrubOnFace(
		F,
		"YardTreeBush1",
		4.1,
		0.2,
		0.1,
		1.85,
		2.2,
		1.2,
		rgb(56, 94, 52),
		"pine_dwarf"
	)
	placeShrubOnFace(F, "YardBush2", -1.4, 0.2, 0.12, 1.2, 1.15, 0.8, rgb(84, 114, 58), "boxwood")
	addrPlate(F, 3.52, 1.72, 0.42, "36")
	Dress.box(F, "GateNoticeSticker", 3.52, 1.42, 0.42, 0.24, 0.16, 0.02, { color = WHITE })
	downpipe(F, -5.85, 0.1, TOP, 0.04, INK)
	rooftopTank(F, -3.2, TOP + 0.22, b.D - 2.4)
	dressBackAndSides({ L, B }, { 1.8, 5.0 }, WHITE, GLASS_BLUE, TOP)
end

-- ============================================================================
-- 10) 강남11길 38: 흰 목재 가로 사이딩 1층 주택 + 서까래 반투명 캐노피 +
--     2단 회색 쪼갠 블록 기단 + 적갈색 수직 판자 담장·아치 목재 대문 + 지붕 달린 38 번호판·빨간 POST 우체통
-- 주의: F(S) 는 yard_053(0.96m)·yard_107(1.83m) 인접 → F 돌출 0.45m 이하.
-- 근거: 5c4ogecPGObaiGdPt5H3Xg(352°)
-- ============================================================================
Gangnam11["강남11길 38"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.12, 0, 0.99) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local sidingW: Dress.Look = { color = rgb(236, 234, 228), family = "wood_slat" }
	local roofDark: Dress.Look = { color = rgb(38, 42, 46), material = METAL }
	local fenceCedar: Dress.Look = { color = rgb(122, 58, 34), family = "wood_slat" }
	local cedarCap: Dress.Look = { color = rgb(88, 40, 22), family = "wood_slat" }
	local blockBase: Dress.Look = { color = rgb(182, 180, 174), family = "painted_concrete" }
	local curbLow: Dress.Look = { color = rgb(164, 162, 156), family = "painted_concrete" }

	-- 좌측 높은 흰 사이딩 방 + 우측 낮은 단층 본채 + 가로 사이딩 줄눈
	Dress.mass(F, "WingLeft", -h, -1.6, 0, 3.75, 0.1, b.D, sidingW)
	Dress.mass(F, "WingRight", -1.6, h, 0, 3.25, 0.5, b.D, sidingW)
	weldedJoints(F, "LapSidingL", -h + 0.1, -1.7, 0.4, 3.55, 0.24, nil, -0.09, rgb(196, 194, 188))
	weldedJoints(F, "LapSidingR", -1.5, h - 0.1, 0.4, 3.05, 0.24, nil, -0.49, rgb(196, 194, 188))
	local roofL = Dress.box(
		F,
		"RoofLeft",
		(-h - 1.6) / 2,
		3.92,
		-(0.1 + b.D) / 2,
		4.5,
		0.22,
		b.D + 0.1,
		roofDark,
		true
	)
	roofL.CFrame *= CFrame.Angles(0, 0, math.rad(4))
	Dress.box(
		F,
		"RoofRight",
		(-1.6 + h) / 2,
		3.4,
		-(0.5 + b.D) / 2,
		7.6,
		0.24,
		b.D - 0.3,
		roofDark,
		true
	)
	Dress.box(F, "RoofGutterR", 2.0, 3.28, -0.35, 7.5, 0.08, 0.08, roofDark)
	-- 창 + 서까래가 있는 반투명 차양 캐노피(5c4oge:352 실측)
	windowRich(F, -3.75, 2.25, 1.92, 1.26, {
		frame = rgb(44, 62, 54),
		glass = GLASS_DARK,
		cols = 2,
		w = -0.08,
	})
	windowRich(F, 2.0, 1.95, 3.62, 1.86, { frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.48 })
	windowRich(
		F,
		-0.5,
		2.25,
		1.02,
		0.72,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.48 }
	)
	for i = 0, 5 do
		Dress.box(F, "CanopyRafter", -1.1 + i * 1.16, 2.84, -0.15, 0.05, 0.06, 0.74, {
			color = WHITE,
			material = METAL,
		})
	end
	Dress.box(
		F,
		"CanopyBeam",
		1.8,
		2.83,
		0.18,
		6.25,
		0.08,
		0.08,
		{ color = WHITE, material = METAL }
	)
	local canopy = Dress.box(F, "PatioCanopy", 1.8, 2.9, -0.15, 6.25, 0.05, 0.74, {
		color = rgb(216, 224, 230),
		material = Enum.Material.SmoothPlastic,
		reflect = 0.12,
	})
	canopy.Transparency = 0.45
	-- 시그니처 2단 회색 쪼갠 옹벽 블록 기단 + 붉은 적삼목 판자 담장 + 상단 캡 + 아치형 목재 대문(crops2 BL 실측!)
	Dress.box(F, "CurbPlinth", 0.6, 0.14, 0.34, 10.3, 0.28, 0.22, curbLow, true)
	Dress.box(F, "BlockBase", 0.6, 0.56, 0.34, 10.2, 0.58, 0.2, blockBase, true)
	weldedJoints(F, "SplitBlockGrid", -4.4, 5.6, 0.32, 0.82, 0.28, 0.72, 0.448, rgb(126, 124, 118))
	Dress.box(F, "WoodFence", 0.6, 1.48, 0.34, 10.2, 1.26, 0.12, fenceCedar, true)
	Dress.box(F, "WoodFenceCap", 0.6, 2.13, 0.34, 10.26, 0.07, 0.16, cedarCap)
	weldedJoints(F, "FencePlankLines", -4.4, 5.6, 0.88, 2.08, 1.18, 0.28, 0.406, rgb(92, 42, 22))
	-- 좌측 아치형 적삼목 대문 + 빗물지붕 달린 38 번호판 + 빨간 'POST' 우체통
	Dress.box(F, "WoodGateL", -5.05, 1.05, 0.34, 1.32, 2.04, 0.14, fenceCedar, true)
	Dress.box(F, "WoodGateArch", -5.05, 2.12, 0.34, 1.02, 0.16, 0.14, cedarCap)
	Dress.box(
		F,
		"WoodGateLatch",
		-4.52,
		1.12,
		0.42,
		0.06,
		0.18,
		0.06,
		{ color = INK, material = METAL }
	)
	-- 번호판 위 소형 목재 빗물지붕(crops2 BL 실측!)
	for _, s in { -1, 1 } do
		local hood =
			Dress.box(F, "PlateHood", -4.25 + s * 0.11, 1.88, 0.43, 0.28, 0.04, 0.16, cedarCap)
		hood.CFrame *= CFrame.Angles(0, 0, -s * math.rad(28))
	end
	addrPlate(F, -4.25, 1.56, 0.42, "38")
	Dress.box(F, "MailboxRed", -3.62, 1.72, 0.44, 0.34, 0.42, 0.18, {
		color = RED_MAIL,
		material = METAL,
	})
	Dress.sign(F, -3.62, 1.76, 0.54, 0.28, 0.14, nil, {
		{ text = "POST", color = WHITE, sy = 0.78 },
	}, { lit = false })
	-- 마당 뒤 상록 관목(MeshTemplates.placeShrub)
	placeShrubOnFace(F, "YardPineL", -5.1, 1.8, 0.05, 1.3, 1.6, 1.1, rgb(58, 96, 52), "pine_dwarf")
	downpipe(F, -1.58, 0.1, 3.7, -0.05, INK)
	dressBackAndSides({ L, R, B }, { 2.0 }, WHITE, GLASS_DARK, 3.6)
end

-- ============================================================================
-- 11) 강남11길 42: 흰 가로 사이딩 1층+다락 박공주택 + 짙은 갈색 8각 현관 베이·흰 2×2/3×3 격자창·
--     처마 페스툰 조명 + 높은 짙은 갈색 데크·5단 계단 + 4기 볼라드 포스트등 + 좌측 데크 실외기·빨간 우체통
-- 주의: L(W) 1.47m(46), F(S) 1.35m(yard_107) → F 돌출 0.55m 이하.
-- 근거: zCMYSaBVpJMA-n3L3pUUeQ(352°)
-- ============================================================================
Gangnam11["강남11길 42"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.12, 0, 0.99) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 3.6
	local sidingW: Dress.Look = { color = rgb(238, 236, 232), family = "wood_slat" }
	local espresso: Dress.Look = { color = rgb(58, 38, 30), family = "wood_slat" }
	local roofMain: Dress.Look = { color = rgb(54, 46, 44), material = METAL }
	local porchRoof: Dress.Look = { color = rgb(116, 52, 42), family = "roof_tile" }
	local deckDark: Dress.Look = { color = rgb(52, 40, 36), family = "wood_slat" }
	local ironDark: Dress.Look = { color = rgb(34, 36, 40), material = METAL }

	-- 흰 가로 사이딩 본체 + 정면(F) 박공지붕 + 박공 처마 트림 + 다락 환기창
	Dress.mass(F, "HouseMass", -h, h, 0, TOP, 0, b.D, sidingW)
	weldedJoints(
		F,
		"LapSidingF",
		-h + 0.1,
		h - 0.1,
		0.5,
		TOP - 0.2,
		0.24,
		nil,
		0.01,
		rgb(198, 196, 192)
	)
	Dress.gable(F, "GableF", TOP, b.W, 2.0, 0.24, sidingW)
	Dress.gable(B, "GableB", TOP, b.W, 2.0, 0.24, sidingW)
	Dress.pitched(F, b.W, b.D, TOP, 2.0, 0.28, roofMain)
	-- 박공 꼭대기 원형 환기구(PAIRS 42 실측!)
	local peakVent = Dress.box(F, "GableRoundVent", 0, 4.92, 0.05, 0.1, 0.42, 0.42, {
		color = rgb(58, 44, 38),
		material = METAL,
	})
	peakVent.Shape = Enum.PartType.Cylinder
	peakVent.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	-- 짙은 갈색 목재 돌출 현관 베이 + 경사 적갈색 모임지붕(PAIRS 42 실측!) + 흰 코너 기둥 트림 + 흰 3×3 격자창
	Dress.box(F, "PorchBay", 0, 2.25, 0.18, 6.45, 2.42, 0.44, espresso, true)
	for _, cu in { -3.18, -1.25, 1.35, 3.18 } do
		Dress.box(F, "PorchTrim", cu, 2.25, 0.41, 0.14, 2.4, 0.05, { color = WHITE })
	end
	Dress.box(F, "PorchRoofB", 0, 3.52, 0.24, 6.95, 0.22, 0.62, porchRoof)
	local pSlope = Dress.box(F, "PorchRoofSlope", 0, 3.84, 0.14, 5.2, 0.48, 0.56, porchRoof)
	pSlope.CFrame *= CFrame.Angles(math.rad(22), 0, 0)
	Dress.box(F, "PorchRoofPeak", 0, 4.12, 0.04, 2.8, 0.32, 0.36, porchRoof)
	windowRich(
		F,
		-2.18,
		2.32,
		1.06,
		1.32,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 3, w = 0.4 }
	)
	windowRich(
		F,
		0.08,
		2.36,
		1.42,
		1.38,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, rows = 3, w = 0.4 }
	)
	windowRich(
		F,
		2.28,
		2.32,
		1.06,
		1.32,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 3, w = 0.4 }
	)
	-- 처마 아래 따뜻한 페스툰 전구 6개(crops2 TR 실측!)
	for i = 0, 5 do
		Dress.box(
			F,
			"FestoonBulb",
			-2.5 + i * 1.0,
			3.34,
			0.44,
			0.09,
			0.11,
			0.09,
			{ color = WARM_GLOW, material = NEON }
		)
	end
	-- 전면 높은 1.04m 짙은 갈색 데크 기단 + 5단 계단 + 검은 철제 데크 난간 + 4기 사각 볼라드 조명(PAIRS 42 실측!)
	Dress.box(F, "PorchDeck", 0, 0.52, 0.28, 7.65, 1.04, 0.52, deckDark, true)
	for i = 0, 4 do
		Dress.box(F, "DeckStep", 1.1, 0.1 + i * 0.21, 0.48 - i * 0.06, 2.15, 0.18, 0.18, deckDark)
	end
	weldedRail(F, "PorchRailDeckL", -1.9, 1.04, 0.48, 3.6, 0.78, 10, ironDark, false)
	weldedRail(F, "PorchRailDeckR", 2.95, 1.04, 0.48, 1.5, 0.78, 4, ironDark, false)
	for _, lu in { -3.55, -0.15, 2.2, 3.65 } do
		wallLantern(F, lu, 1.04, 0.48, "post")
	end
	-- 좌측 데크 위 에어컨 실외기(crops2 TR 실측!) + 빨간 우체통 + 번호판 42 + 소형 안내표지
	acUnit(F, -2.55, 1.32, 0.18, false, 0.65)
	Dress.box(F, "MailboxRed", 2.45, 1.08, 0.49, 0.28, 0.3, 0.16, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(F, 1.58, 2.38, 0.44, "42")
	Dress.box(F, "SecuritySticker", 1.58, 2.68, 0.44, 0.22, 0.16, 0.02, {
		color = rgb(196, 52, 46),
	})
	pottedPlant(F, -3.95, 0.02, 0.36, 0.34, 0.32, rgb(124, 96, 76), rgb(82, 122, 58), "boxwood")
	placeShrubOnFace(F, "SideAzalea", -4.8, 0.02, 0.2, 1.35, 0.95, 0.9, rgb(164, 96, 134), "azalea")
	downpipe(F, -5.25, 0.1, TOP, 0.02, WHITE)
	dressBackAndSides({ L, R, B }, { 2.0 }, WHITE, GLASS_DARK, TOP)
end

-- ============================================================================
-- 12) 강남11길 46: 2층 흰 가로 사이딩 스타 상가 'cafe 아늑' (ShopFloor 실내 100% 보존!)
--     - 2층 흑백 스트라이프 밸런스 + 반원 다락창 + 갈색 다이아몬드 격자 난간 + 우측 격자창·벽등
--     - 1층 차콜 캐노피 'cafe 아늑'(전화번호 제외!) + 남서 코너 원형 흰색 돌출 간판 '아늑' +
--       4연 유리문/창 스티커 + 목재 데크(하부 갈색 격자 스커트 + CCTV 표지) +
--       베이지 대형 파라솔 + 노란 야외 테이블·의자 3 + 노란 수납벤치 + 흰 격자 스크린 +
--       우측 빨간 기둥 우체통·화분 (출입문 u=0.15..2.05 완전 개방!)
-- 근거: RtRILCg2My3OdfQj0R7_lQ(354°, 263°), zCMYSaBVpJMA-n3L3pUUeQ(352°).
-- ============================================================================
Gangnam11["강남11길 46"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 1.1 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.6
	local door = b.doorU or 1.1
	local sidingW: Dress.Look = { color = rgb(238, 238, 234), family = "wood_slat" }
	local roofGray: Dress.Look = { color = rgb(92, 96, 102), family = "metal_panel" }
	local fasciaDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local deckWood: Dress.Look = { color = rgb(104, 58, 38), family = "wood_slat" }
	local latticeWood: Dress.Look = { color = rgb(126, 86, 58), family = "wood_slat" }
	local cafeYellow: Dress.Look = { color = rgb(224, 194, 46), material = METAL }
	local parasolCloth: Dress.Look = { color = rgb(214, 196, 182), material = Enum.Material.Fabric }

	-- 1층 실내(ShopFloor) 보존 + door(u=1.1) 직선 통로 확보
	if hasInt then
		prepareInterior(model, b, door, sidingW)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, sidingW)
	end
	-- 2층 좌측 박공 본체(-h..1.6) + 우측 돌출 베이(1.6..h) + 가로 사이딩 줄눈
	Dress.mass(F, "UpperMain", -h, 1.6, 3.4, 5.1, 0.2, b.D, sidingW)
	Dress.mass(F, "UpperRightBay", 1.6, h, 3.4, TOP, 0, b.D - 0.6, sidingW)
	weldedJoints(
		F,
		"CafeSidingR",
		1.7,
		h - 0.1,
		3.6,
		TOP - 0.2,
		0.24,
		nil,
		0.01,
		rgb(198, 198, 194)
	)
	-- 좌측 박공지붕 + 반원 다락창 + 흑백 세로 줄무늬 처마 밸런스(crops2 TL 실측!)
	gableAt(F, "CafeGableF", -1.95, 5.1, 0.2, 7.1, 1.9, 0.24, sidingW)
	gableAt(B, "CafeGableB", 1.95, 5.1, 0, 7.1, 1.9, 0.24, sidingW)
	Dress.box(
		F,
		"RoofRightCap",
		(1.6 + h) / 2,
		TOP + 0.14,
		-(b.D - 0.6) / 2,
		h - 1.3,
		0.24,
		b.D - 0.4,
		roofGray,
		true
	)
	for _, s in { -1, 1 } do
		local span = 7.5
		local rise = 2.0
		local ang = math.atan2(rise, span / 2)
		local len = math.sqrt((span / 2) * (span / 2) + rise * rise)
		local slab = Dress.box(F, "GableRoof", 0, 0, 0, len, 0.12, b.D + 0.1, roofGray, true)
		slab.CFrame = F.cf
			* CFrame.new(V(-1.95 + s * span / 4, 5.1 + rise / 2 + 0.08, -(0.2 + b.D) / 2) * SPM)
			* CFrame.Angles(0, 0, -s * ang)
	end
	-- 좌측 박공 반원형 다락창(PAIRS 46 실측!)
	local fanFrame = Dress.box(F, "FanlightFrame", -1.95, 5.45, -0.14, 0.08, 1.38, 1.38, {
		color = WHITE,
		material = METAL,
	})
	fanFrame.Shape = Enum.PartType.Cylinder
	fanFrame.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local fanGlass = Dress.box(F, "FanlightGlass", -1.95, 5.45, -0.11, 0.04, 1.2, 1.2, {
		color = GLASS_BLUE,
		reflect = 0.18,
	})
	fanGlass.Shape = Enum.PartType.Cylinder
	fanGlass.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(F, "FanlightBaseMask", -1.95, 5.08, -0.1, 1.55, 0.58, 0.12, sidingW)
	-- 2층 박공 하단 흑백 스트라이프 띠(RtRILCg2:354 실측)
	for i = 0, 15 do
		Dress.box(
			F,
			"StripeTrim",
			-5.15 + i * 0.42,
			5.05,
			-0.14,
			0.21,
			0.22,
			0.06,
			if i % 2 == 0 then fasciaDark else { color = WHITE }
		)
	end

	-- 1층 정면 벽 개구부(출입문 u=0.15..2.05 완전 개방!) + 따뜻한 카페 투시 유리창
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, sidingW, {
		{ u0 = -4.2, u1 = door - 0.95, v0 = 0.12, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 4.6, v0 = 0.12, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, sidingW)
	end
	local glassW = if hasInt then 0.08 else 0.165
	shopGlass(F, -4.2, door - 0.95, 0.12, 2.48, 3, INK, GLASS_WARM, hasInt, glassW)
	shopGlass(F, door + 0.95, 4.6, 0.12, 2.48, 2, INK, GLASS_WARM, hasInt, glassW)
	-- 유리문 실측 원형 흰색 데칼·소형 안내판(거리뷰상 미세 문구 판독 불가 → 무문자 흰색 데칼, 유리 바깥 w=0.16)
	for _, du in { -3.45, -2.05, -0.65 } do
		local decal = Dress.box(F, "DoorRoundDecal", du, 1.52, 0.16, 0.015, 0.42, 0.42, {
			color = WHITE,
		})
		decal.Shape = Enum.PartType.Cylinder
		decal.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		decal.Transparency = 0.18
	end
	Dress.box(F, "DoorHoursCard", 3.35, 1.52, 0.16, 0.46, 0.56, 0.015, { color = WHITE })
	-- 출입문 발판 매트(CanCollide=false, 이동 방해 0)
	local mat = Dress.box(
		F,
		"CafeDoorMat",
		door,
		0.018,
		0.36,
		1.25,
		0.022,
		0.55,
		{ color = rgb(54, 52, 50), material = Enum.Material.Fabric },
		false
	)
	mat.CastShadow = false

	-- 어두운 차콜 캐노피 파시아(실제 두께·테두리) + 'cafe 아늑' 입체 백라이트 간판(전화번호 제외!) + 다운라이트
	Dress.box(F, "CafeCanopy", -1.1, 2.95, 0.32, 7.65, 0.62, 0.56, fasciaDark)
	Dress.box(
		F,
		"CanopyTrimT",
		-1.1,
		3.28,
		0.32,
		7.75,
		0.06,
		0.62,
		{ color = rgb(58, 60, 64), material = METAL }
	)
	Dress.box(F, "CanopyPostL", -4.62, 1.35, 0.5, 0.14, 2.7, 0.14, fasciaDark)
	Dress.box(F, "CanopyPostR", 2.45, 1.35, 0.5, 0.14, 2.7, 0.14, fasciaDark)
	for _, lu in { -3.2, -1.1, 1.1 } do
		Dress.box(
			F,
			"CanopySpot",
			lu,
			2.63,
			0.38,
			0.16,
			0.03,
			0.16,
			{ color = WARM_GLOW, material = NEON }
		)
	end
	Dress.sign(F, -1.2, 2.96, 0.64, 4.15, 0.64, nil, {
		{ text = "cafe 아늑", color = WHITE, sy = 0.86, thick = 0.025 },
	}, { lit = true })
	-- 시그니처 좌측 남서 코너 원형 흰색 돌출 간판 '아늑'(RtRILCg2:263 crops3 MR 실측!)
	roundPoleBlade(F, -5.22, 0.1, 2.45, 0.44, 0.68, WHITE, {
		{ text = "아늑", color = INK, y = 0.45, sy = 0.52, thick = 0.02 },
	})

	-- 2층 갈색 다이아몬드 격자 난간 + 우측 2층 좁은 세로 격자창(PAIRS 46 실측!) + 벽등
	weldedLattice(F, "TerraceRail2F", -1.95, 3.34, 0.24, 6.85, 1.18, 8, latticeWood, false)
	windowRich(F, 3.55, 5.45, 0.82, 1.28, { frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 3 })
	windowRich(F, 3.55, 4.05, 0.82, 0.78, { frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 2 })
	wallLantern(F, 3.55, 6.22, 0.04)

	-- 좌측 카페 0.68m 높은 마호가니 목재 데크 테라스(PAIRS 46 실측! 출입문 u=0.15..2.05 완전 개방 유지!)
	Dress.box(F, "CafeDeck", -2.75, 0.34, 0.34, 4.85, 0.68, 0.64, deckWood, true)
	weldedLattice(F, "DeckSkirtL", -3.45, 0.08, 0.66, 1.65, 0.52, 3, latticeWood, false)
	weldedLattice(F, "DeckSkirtR", -1.65, 0.08, 0.66, 1.65, 0.52, 3, latticeWood, false)
	weldedRail(F, "PorchRailCafe", -2.75, 0.68, 0.62, 4.75, 0.78, 10, fasciaDark, false)
	weldedLattice(F, "LotFenceWhite", -5.2, 0.22, 0.36, 0.62, 1.85, 2, {
		color = WHITE,
		material = METAL,
	}, false)
	Dress.sign(F, -0.52, 0.52, 0.67, 0.32, 0.24, WHITE, {
		{ text = "CCTV", color = rgb(44, 48, 54), sy = 0.62 },
	}, { lit = false })
	-- 데크(v=0.68) 위 실측 카페 야외 가구(PAIRS 46: 베이지 대형 파라솔 + 노란 테이블·의자 + 노란 수납벤치!)
	Dress.box(F, "ParasolPole", -3.15, 1.58, 0.42, 0.06, 1.8, 0.06, fasciaDark)
	Dress.box(F, "ParasolCanopy", -3.15, 2.52, 0.42, 2.35, 0.14, 0.62, parasolCloth)
	Dress.box(F, "ParasolPeak", -3.15, 2.64, 0.42, 1.2, 0.12, 0.38, parasolCloth)
	Dress.box(F, "YellowTableTop", -2.35, 1.38, 0.42, 0.68, 0.05, 0.48, cafeYellow)
	Dress.box(F, "YellowTableLeg", -2.35, 1.04, 0.42, 0.07, 0.66, 0.07, cafeYellow)
	for _, cu in { -2.85, -1.85 } do
		Dress.box(F, "YellowChairSeat", cu, 1.12, 0.44, 0.34, 0.04, 0.34, cafeYellow)
		Dress.box(F, "YellowChairBack", cu, 1.38, 0.32, 0.34, 0.48, 0.04, cafeYellow)
		Dress.box(F, "YellowChairLegs", cu, 0.9, 0.44, 0.3, 0.42, 0.3, cafeYellow)
	end
	Dress.box(F, "YellowBenchBox", -4.15, 0.96, 0.4, 0.92, 0.54, 0.42, cafeYellow)
	pottedPlant(F, -4.85, 0.68, 0.46, 0.32, 0.3, rgb(62, 64, 68), rgb(92, 134, 64), "pot_plant")
	-- 우측 빨간 기둥 우체통 + 테라코타 화분 + 데크 앞 화단 + 번호판 46
	Dress.box(
		F,
		"MailPost",
		3.65,
		0.52,
		0.48,
		0.06,
		1.04,
		0.06,
		{ color = RED_MAIL, material = METAL }
	)
	Dress.box(
		F,
		"MailboxRed",
		3.65,
		0.96,
		0.48,
		0.28,
		0.32,
		0.18,
		{ color = RED_MAIL, material = METAL }
	)
	pottedPlant(F, 4.25, 0.02, 0.46, 0.34, 0.32, rgb(156, 86, 58), rgb(82, 122, 58), "boxwood")
	placeShrubOnFace(
		F,
		"RightCornerBush",
		4.95,
		0.02,
		0.34,
		0.95,
		0.85,
		0.7,
		rgb(74, 114, 54),
		"boxwood"
	)
	addrPlate(F, 4.95, 2.0, 0.16, "46")
	cctvCam(F, 2.45, 2.75, 0.56)
	downpipe(F, 5.25, 0.1, TOP, 0.04, WHITE)
	dressBackAndSides({ R }, { 4.85 }, WHITE, GLASS_BLUE, TOP)
	windowRich(L, 0, 4.35, 1.38, 1.08, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	windowRich(B, 1.95, 4.35, 1.38, 1.08, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	acUnit(L, -2.6, 0.75, 0.12, true, 1.0)
	gasPipeAndMeter(B, -2.5, 0.15, 3.2, 0.12, true)
end

-- ============================================================================
-- 13) 강남11길 48: 짙은 흑갈색 벽돌 1층 주택 + 선명한 흰 수평 슬래브 띠 +
--     우측 흰 상인방 대문 포털·검은 철제 대문(빨간 우체통·원형 장식링·인터폰) +
--     전면 화분 6기 열(RtRILCg2:263 실측!) + 우측 위성접시 + 지붕 태양광
-- 주의: L(W) 은 강남11길 50 과 0.60m → L 면 돌출 0.10m 이하 유지.
-- 근거: g6c17gPbHrc8cft-r_nN2Q(354°), z8e_gUg62uHSMtgKo06DoQ(355°), RtRILCg2(263°)
-- ============================================================================
Gangnam11["강남11길 48"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local darkBrick: Dress.Look = { color = rgb(58, 52, 50), family = "brick_red" }
	local whiteBand: Dress.Look = { color = rgb(236, 236, 234), family = "painted_concrete" }
	local roofCoping: Dress.Look = { color = rgb(104, 64, 46), material = METAL }
	local gateBlack: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local bronze: Dress.Look = { color = rgb(176, 152, 108), material = METAL }

	-- 좌측 높은 흑갈색 벽돌 + 우측 단차 볼륨(PAIRS 48 실측: 본채가 담장 위로 여유롭게 솟아 1층 창이 완전 노출!)
	Dress.mass(F, "BodyLeft", -h, 0.4, 0, 4.95, 0, b.D, darkBrick)
	Dress.mass(F, "BodyRight", 0.4, h, 0, 4.65, 0.35, b.D, darkBrick)
	-- 흰 수평 띠(좌측 랩핑 0.08m 이내) + 갈색 금속 지붕 두겁 + 옥상 태양광
	Dress.box(F, "WhiteBandL", (-h + 0.4) / 2, 3.68, 0.06, h + 0.46, 0.36, 0.14, whiteBand)
	Dress.box(F, "WhiteBandR", (0.4 + h) / 2, 3.52, -0.3, h - 0.36, 0.28, 0.14, whiteBand)
	Dress.box(L, "WhiteBandSide", 0, 3.68, 0.04, b.D, 0.36, 0.08, whiteBand)
	Dress.box(
		F,
		"RoofCapL",
		(-h + 0.4) / 2,
		5.04,
		-b.D / 2,
		h + 0.5,
		0.18,
		b.D + 0.12,
		roofCoping,
		true
	)
	Dress.box(
		F,
		"RoofCapR",
		(0.4 + h) / 2,
		4.74,
		-(0.35 + b.D) / 2,
		h - 0.32,
		0.18,
		b.D - 0.25,
		roofCoping,
		true
	)
	local pv = Dress.box(F, "RoofSolar", 1.8, 5.06, -2.8, 3.2, 0.06, 1.8, {
		color = rgb(36, 48, 68),
		material = METAL,
		reflect = 0.22,
	})
	pv.CFrame *= CFrame.Angles(math.rad(14), 0, 0)

	-- 1층 좌측 흰 방범창 + 우측 넓은 슬라이딩 창(담장·포털 위로 또렷하게 노출!) + 반투명 녹색 마당 차양
	windowRich(F, -2.55, 2.52, 2.12, 1.38, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 2,
		grille = WHITE,
	})
	windowRich(
		F,
		2.75,
		2.68,
		3.22,
		1.48,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.32 }
	)
	local greenCanopy = Dress.box(F, "YardCanopy", -0.8, 2.02, 0.08, 3.2, 0.05, 0.48, {
		color = rgb(86, 136, 98),
		material = Enum.Material.SmoothPlastic,
	})
	greenCanopy.Transparency = 0.48
	-- 우측 상단 흰 위성접시(crops2 ML 실측!)
	local sat = Dress.box(F, "SatDish", 5.05, 4.35, 0.02, 0.08, 0.68, 0.68, {
		color = WHITE,
		material = METAL,
	})
	sat.Shape = Enum.PartType.Cylinder
	sat.CFrame *= CFrame.Angles(0, math.rad(55), 0)

	-- 전면 흑갈색 벽돌 담장(흰 기단+흰 두겁) + 우측 흰 상인방 포털 + 검은 철대문(빨간 우체통·원형 장식링·인터폰)
	Dress.box(F, "YardPlinth", -2.4, 0.18, 0.36, 5.85, 0.36, 0.2, whiteBand, true)
	Dress.box(F, "YardWall", -2.4, 1.08, 0.36, 5.85, 1.44, 0.18, darkBrick, true)
	Dress.box(F, "YardCap", -2.4, 1.86, 0.36, 5.95, 0.12, 0.24, whiteBand)
	weldedJoints(F, "YardBrickGrid", -5.2, 0.4, 0.5, 1.72, 0.36, 0.9, 0.456, rgb(34, 30, 28))
	Dress.box(F, "GatePierL", 0.72, 1.12, 0.36, 0.48, 2.24, 0.24, darkBrick, true)
	Dress.box(F, "GatePierR", 4.95, 1.12, 0.36, 0.68, 2.24, 0.24, darkBrick, true)
	Dress.box(F, "GateLintelW", 2.85, 2.32, 0.36, 4.98, 0.26, 0.34, whiteBand)
	Dress.box(F, "GateBlack", 2.78, 1.06, 0.34, 3.74, 2.04, 0.08, gateBlack, true)
	Dress.box(F, "MailboxRed", 1.75, 1.48, 0.41, 0.28, 0.32, 0.12, {
		color = RED_MAIL,
		material = METAL,
	})
	-- 검은 대문 중앙 원형 브론즈 장식 링 2기(crops2 ML 실측!)
	for _, vy in { 1.15, 0.72 } do
		local ring = Dress.box(F, "GateRing", 2.35, vy, 0.4, 0.04, 0.24, 0.24, bronze)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	Dress.box(
		F,
		"GateIntercom",
		0.72,
		1.58,
		0.49,
		0.14,
		0.22,
		0.05,
		{ color = PIPE_SILVER, material = METAL }
	)
	addrPlate(F, 4.95, 1.92, 0.49, "48")
	Dress.sign(F, 0.72, 1.86, 0.49, 0.2, 0.14, WHITE, {
		{ text = "48", color = INK, sy = 0.78 },
	}, { lit = false })
	-- 담장 앞 실측 테라코타·흑토 화분 6기 열(RtRILCg2:263 crops3 MR 실측! w <= 0.56m)
	local potSpecs = {
		{ -4.85, 0.28, 0.28, rgb(154, 88, 60), rgb(78, 118, 56) },
		{ -4.35, 0.32, 0.34, rgb(64, 62, 60), rgb(88, 128, 62) },
		{ -3.82, 0.26, 0.26, rgb(164, 96, 66), rgb(72, 112, 54) },
		{ -3.32, 0.3, 0.32, rgb(58, 60, 64), rgb(94, 132, 66) },
		{ 4.95, 0.38, 0.36, rgb(76, 80, 84), rgb(82, 124, 58) },
		{ 5.28, 0.26, 0.28, rgb(156, 86, 58), rgb(96, 134, 68) },
	}
	for _, ps in potSpecs do
		pottedPlant(
			F,
			ps[1] :: number,
			0.02,
			0.54,
			ps[2] :: number,
			ps[3] :: number,
			ps[4] :: Color3,
			ps[5] :: Color3,
			"boxwood"
		)
	end
	downpipe(F, -5.2, 0.1, 4.35, 0.04, INK)
	dressBackAndSides({ R, B }, { 2.05 }, WHITE, GLASS_DARK, 4.35)
end

-- ============================================================================
-- 14) 강남11길 50: 서·남 코너 흰 스터코+적갈색 벽돌 1층 주택 + 주황 스페인 기와 십자 박공·서측 도머 +
--     서벽 시그니처 노출 수평 은색 가스배관·환기캡·계량기 + 검은 X자 철제 펜스·빨간 우체통·홍매화/꽃관목
-- 주의: B(E) 는 48 과 0.60m(B 돌출 0.10m 이하), L(N) 은 yard_092 1.10m.
-- 근거: OiLsUHfJzNGKPgad-cfnhg(106°), z8e_gUg62uHSMtgKo06DoQ(355°), NmWmnAfreM9G8d7lYeuU0A(25°)
-- ============================================================================
Gangnam11["강남11길 50"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.99, 0, 0.11) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local hr = R.width / 2 -- 4.45m (남측 정면 반폭)
	local hf = F.width / 2 -- 4.20m (서측 도로면 반폭)
	local TOP = 3.25
	local stuccoW: Dress.Look = { color = rgb(216, 214, 208), family = "dryvit" }
	local brickWarm: Dress.Look = { color = rgb(134, 78, 60), family = "brick_red" }
	local roofTile: Dress.Look = { color = rgb(142, 74, 50), family = "roof_tile" }
	local trimDark: Dress.Look = { color = rgb(48, 36, 30), material = METAL }
	local curbStone: Dress.Look = { color = rgb(166, 164, 158), family = "granite_panel" }
	local fenceBlack: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local pipeLook: Dress.Look = { color = PIPE_SILVER, material = METAL }

	-- 흰 스터코 본체(PAIRS 50 실측: 좌측 서북 모서리 현관 1.0m 후퇴 + 남·서 교차 경사 암갈색 처마!)
	Dress.mass(R, "HouseMass", -hr, hr, 0, TOP, 0, F.width, stuccoW)
	Dress.box(F, "BrickWainscotF", 0, 0.36, 0.03, F.width + 0.04, 0.72, 0.06, brickWarm)
	Dress.box(F, "WainscotCapF", 0, 0.74, 0.04, F.width + 0.08, 0.06, 0.09, curbStone)
	-- 남측(R) 박공벽 + 테라코타 스페인 기와 박공지붕 + 서면(F) 암갈색 경사 박공 파시아(PAIRS 50 실측!)
	Dress.gable(R, "GableS", TOP, R.width, 1.95, 0.24, stuccoW)
	Dress.gable(L, "GableN", TOP, R.width, 1.95, 0.24, stuccoW)
	Dress.pitched(R, R.width, F.width, TOP, 1.95, 0.22, roofTile, 0.95)
	local westFascia =
		Dress.box(F, "WestEaveFascia", 0.95, TOP + 0.35, 0.16, 5.4, 0.24, 0.26, trimDark)
	westFascia.CFrame *= CFrame.Angles(0, 0, math.rad(-14))
	Dress.box(F, "RoofGutterW", 0, TOP - 0.06, 0.22, F.width + 0.36, 0.09, 0.1, trimDark)

	-- 서측(F) 도로면(PAIRS 50 실측): 좌측 경사 스페인기와 현관 처마 + 투시 도어 캐노피 + 노출 은색 가스배관·환기캡
	Dress.box(F, "DormerBox", 1.2, 4.05, -1.35, 1.55, 1.05, 1.25, stuccoW)
	windowRich(F, 1.2, 4.15, 0.72, 0.56, {
		frame = WHITE,
		glass = GLASS_DARK,
		cols = 2,
		w = -0.7,
		stain = false,
	})
	Dress.box(F, "DormerRoof", 1.2, 4.72, -1.35, 1.85, 0.22, 1.55, roofTile)
	local porchTile = Dress.box(F, "WestPorchRoof", -2.95, 3.08, 0.16, 2.25, 0.18, 0.52, roofTile)
	porchTile.CFrame *= CFrame.Angles(math.rad(16), 0, 0)
	Dress.box(F, "WestPorchFascia", -2.95, 2.94, 0.38, 2.3, 0.14, 0.08, trimDark)
	doorDetail(F, -2.4, 0.08, 0.02, 1.0, 2.1, trimDark.color, rgb(76, 52, 38), {
		glass = true,
		mat = true,
	})
	local doorCanopy = Dress.box(F, "DoorPolyCanopy", -2.4, 2.36, 0.22, 1.25, 0.04, 0.42, {
		color = rgb(212, 224, 232),
		material = Enum.Material.SmoothPlastic,
	})
	doorCanopy.Transparency = 0.42
	doorCanopy.CFrame *= CFrame.Angles(math.rad(12), 0, 0)
	-- 시그니처 서벽 노출 수평 은색 가스배관 + 양단 수직엘보 + 4클램프 + 상부 원형 환기캡 + 좌측 계량기함!
	Dress.box(F, "WestGasHoriz", 0.35, 2.22, 0.06, 3.35, 0.045, 0.045, pipeLook)
	Dress.box(F, "WestGasDropL", -1.3, 1.96, 0.06, 0.045, 0.52, 0.045, pipeLook)
	Dress.box(F, "WestGasDropR", 2.0, 2.04, 0.06, 0.045, 0.36, 0.045, pipeLook)
	for _, cu in { -0.8, 0.05, 0.9, 1.65 } do
		Dress.box(F, "WestGasClamp", cu, 2.22, 0.04, 0.06, 0.08, 0.07, trimDark)
	end
	ventCap(F, -0.25, 2.68, 0.02)
	cableBox(F, -1.65, 1.78, 0.02)
	downpipe(F, -3.55, 0.1, 3.05, 0.04, trimDark.color)
	downpipe(F, 3.45, 0.1, 3.18, 0.04, trimDark.color)

	-- 남측(R) 정면(crops3 BL 실측): 좌측 벽돌 포치 + 거실창 + 우측 벽돌 기둥·소형창 + 다락창
	Dress.box(R, "BrickPorchL", -3.25, 1.62, 0.04, 2.35, 3.24, 0.08, brickWarm)
	doorDetail(R, -2.85, 0.1, 0.06, 1.12, 2.18, trimDark.color, rgb(74, 48, 36), {
		glass = true,
		mat = true,
		keypad = true,
	})
	wallLantern(R, -2.05, 2.35, 0.08)
	windowRich(R, 0.1, 1.6, 2.48, 1.78, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.box(R, "BrickPierR", 3.15, 1.62, 0.04, 2.55, 3.24, 0.08, brickWarm)
	windowRich(R, 3.15, 2.45, 0.84, 0.5, { frame = WHITE, glass = GLASS_DARK, cols = 2, w = 0.08 })
	windowRich(R, 0, 4.24, 0.88, 0.68, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	-- 코너 2면(R·F) 석재 연석(granite_panel 자체 줄눈) + 콘크리트 문주 + 검은 X자 철제 펜스 + 빨간 우체통 + 번호판 50
	Dress.box(R, "CurbS", 0, 0.24, 0.34, R.width + 0.2, 0.48, 0.16, curbStone, true)
	weldedLattice(R, "LotFenceS", 0, 0.48, 0.34, R.width + 0.1, 0.88, 6, fenceBlack, false)
	Dress.box(F, "CurbW", 0, 0.24, 0.34, hf * 2 + 0.2, 0.48, 0.16, curbStone, true)
	weldedLattice(F, "LotFenceW", 0, 0.48, 0.34, hf * 2 + 0.1, 0.88, 6, fenceBlack, false)
	Dress.box(R, "GatePierSW", -3.95, 0.72, 0.34, 0.34, 1.44, 0.28, curbStone, true)
	Dress.box(R, "MailboxRed", -3.95, 1.12, 0.48, 0.28, 0.32, 0.16, {
		color = RED_MAIL,
		material = METAL,
	})
	addrPlate(R, -4.15, 2.02, 0.1, "50")
	-- 남측 마당 5월 봄 꽃관목(z8e_gUg:355 crops3 BL: 좌측 홍매화/붉은 잎나무 + 중앙 흰 꽃관목, MeshTemplates.placeShrub)
	placeShrubOnFace(
		R,
		"RedPlumShrub",
		-3.1,
		0.1,
		0.14,
		1.65,
		1.85,
		1.1,
		rgb(146, 52, 74),
		"azalea"
	)
	placeShrubOnFace(
		R,
		"WhiteBlossomShrub",
		1.35,
		0.1,
		0.14,
		1.35,
		1.05,
		0.9,
		rgb(104, 134, 82),
		"boxwood"
	)
	dressBackAndSides({ L }, { 1.75 }, WHITE, GLASS_DARK, TOP)
	windowRich(B, 0, 1.75, 1.38, 1.15, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
end

return Gangnam11
