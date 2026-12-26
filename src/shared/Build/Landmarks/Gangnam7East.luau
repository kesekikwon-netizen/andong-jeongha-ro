--!strict
-- 강남7길 동측 잔여 17개 건물(15-5·15-8·15-10·15-11·21·23-8·23-9·23-10·23-11·26·31·33·36·37·38·40·42, BACKLOG B7 Batch 1).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   cG7rWLqQ5M·yuL3nMAegX·rbFVfkOkBX·2H7VDpV-kD·VulCCMgWFt·0bIyFUERCs·e8cbpHSFCC·uO6qJAO8m3·
--   BYEsy-xyfK·OW7JjfxTKK·Zlc_LHdC-S·bsVaw6xxZ1·zNf5QuHGMz·4-KW5k9NsM·06h_eOIdQp·myscE3fF1y·
--   QfLrgRpXKj·f3zOIf5Xus·lXCNdgVFMo·Nol8y2N-K5·ZD4Iuwcg0W·Mmjmq9onJM.
-- 전화번호·얼굴·차량번호·상표 로고는 옮기지 않는다(HANDOVER §3). 파트 예산 절약을 위해 MaterialVariant·Dress.weld 를 적극 활용한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local GLASS_BLUE = rgb(58, 108, 146)
local GLASS_DARK = rgb(44, 58, 66)

local Gangnam7East = {}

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

-- 실내 상가 전면 키트 껍데기 제거 + 출입문 바깥 충돌벽 보완 + 12m 초과 룸 외부 필러(좌·우·뒤) 동적 밀폐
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
	addP(V(width, 0.055, 0.055), V(0, height - 0.03, 0))
	addP(V(width, 0.05, 0.05), V(0, 0.12, 0))
	local count = math.max(2, bars)
	for i = 0, count do
		local px = -width / 2 + width * i / count
		local bw = if i == 0 or i == count then 0.055 else 0.03
		addP(V(bw, height, bw), V(px, height / 2, 0))
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 간결한 상가 쇼윈도(프레임 + 유리 + 멀리언)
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
end

-- 측면·후면 간결 창문(파트 절약: 면당 층별 2창, 단창 구성)
local function sideWins(faces: { Dress.Face }, levels: { number }, frame: Color3, glass: Color3)
	for _, f in faces do
		for _, lv in levels do
			for _, k in { -0.26, 0.24 } do
				Dress.window(f, f.width * k, lv, 1.35, 1.2, {
					frame = frame,
					glass = glass,
					cols = 1,
				})
			end
		end
	end
end

-- 필로티 주차장 기본 1층(기둥 4~6 + 뒷벽·계단 코어)
local function pilotiBase(
	b: Dress.Building,
	pillarLook: Dress.Look,
	coreLook: Dress.Look,
	lobbySide: number, -- -1 좌측 계단실, 1 우측 계단실, 0 후면 코어
	lobbyW: number
)
	local F = b.front
	local h = b.W / 2
	-- 지면 주차 바닥
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D / 2, b.W - 0.1, 0.08, b.D - 0.1, {
		color = rgb(138, 136, 132),
		family = "painted_concrete",
	}, true)
	-- 뒷면·안쪽 계단 코어
	Dress.mass(F, "PilotiBackCore", -h, h, 0, 3.4, b.D - 2.4, b.D, coreLook)
	-- 좌/우 계단 로비
	if lobbySide < 0 then
		Dress.mass(F, "LobbyCore", -h, -h + lobbyW, 0, 3.4, 0.04, b.D - 2.4, coreLook)
		Dress.box(F, "LobbyDoor", -h + lobbyW / 2, 1.25, -0.01, lobbyW - 0.7, 2.35, 0.04, {
			color = GLASS_DARK,
			reflect = 0.22,
		})
	elseif lobbySide > 0 then
		Dress.mass(F, "LobbyCore", h - lobbyW, h, 0, 3.4, 0.04, b.D - 2.4, coreLook)
		Dress.box(F, "LobbyDoor", h - lobbyW / 2, 1.25, -0.01, lobbyW - 0.7, 2.35, 0.04, {
			color = GLASS_DARK,
			reflect = 0.22,
		})
	end
	-- 전면 외곽 기둥(주차 진입폭 충분히 개방)
	local pL = if lobbySide < 0 then -h + lobbyW + 0.25 else -h + 0.35
	local pR = if lobbySide > 0 then h - lobbyW - 0.25 else h - 0.35
	for _, pu in { pL, pR } do
		Dress.box(F, "PilotiPier", pu, 1.7, -0.35, 0.55, 3.4, 0.65, pillarLook, true)
		Dress.box(F, "PilotiPierMid", pu, 1.7, -b.D * 0.48, 0.5, 3.4, 0.55, pillarLook, true)
	end
end

-- 1) 강남7길 15-11: 연베이지 화강석 2층, 1층 흑색 파시아 '빵꾸똥꾸 문구야' · '셀프 문구점 오피스 25'
Gangnam7East["강남7길 15-11"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 3.45 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local door = b.doorU or 3.45
	local stone: Dress.Look = { color = rgb(186, 174, 168), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, dark)
	end

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, dark, {
		{ u0 = -4.5, u1 = 2.0, v0 = 0.12, v1 = 2.45 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.42 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 쇼윈도 + 노란 문틀 + 간판 2개(전화번호·캐릭터 제외)
	shopGlass(F, -4.5, 2.0, 0.12, 2.45, 3, INK, rgb(76, 86, 62), hasInt, 0.06)
	Dress.box(F, "AwningStrip", -1.25, 2.52, 0.24, 6.6, 0.16, 0.34, {
		color = rgb(48, 128, 66),
		material = METAL,
	})
	Dress.sign(F, -2.0, 3.05, 0.24, 4.7, 0.72, WHITE, {
		{
			text = "우리동네 1등 무인문구점",
			color = rgb(90, 92, 96),
			y = 0.18,
			sy = 0.18,
		},
		{
			text = "빵꾸똥꾸 문구야",
			color = rgb(36, 40, 48),
			y = 0.62,
			sy = 0.56,
			thick = 0.025,
		},
	})
	Dress.sign(F, 1.55, 3.05, 0.24, 2.25, 0.72, rgb(196, 36, 44), {
		{ text = "셀프 문구점 오피스 25", color = WHITE, sy = 0.5, thick = 0.02 },
	})
	-- 우측 노란 출입문 틀
	local yelFrame: Dress.Look = { color = rgb(232, 184, 42), material = METAL }
	Dress.box(F, "DoorFrameL", door - 0.92, 1.22, 0.14, 0.08, 2.4, 0.1, yelFrame)
	Dress.box(F, "DoorFrameR", door + 0.92, 1.22, 0.14, 0.08, 2.4, 0.1, yelFrame)
	Dress.box(F, "DoorFrameT", door, 2.4, 0.14, 1.9, 0.08, 0.1, yelFrame)

	-- 2층 창 + 용접 스테인리스 난간 + 지붕 처마
	Dress.window(F, -3.1, 5.2, 1.75, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 0.55, 5.15, 2.55, 1.65, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	weldedRail(F, "BalconyRail", 0.55, 4.32, 0.22, 2.75, 0.85, 10, {
		color = rgb(198, 202, 208),
		material = METAL,
	}, false)
	Dress.window(F, 3.45, 5.3, 1.6, 1.8, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	sideWins({ L, R, B }, { 5.2 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, stone, rgb(56, 58, 64))
	Dress.plate(F, 4.65, "15-11")
end

-- 2) 강남7길 15-5 월남선생: 진회색 현무암 슬레이트 3층 모던 코너 건물(동측 R 정면 + 남측 F 캐노피)
Gangnam7East["강남7길 15-5"] = function(model: Model)
	local b, hasInt = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local slate: Dress.Look = { color = rgb(78, 82, 88), family = "slate_stone" }
	local trim: Dress.Look = { color = rgb(44, 46, 52), material = METAL }

	if hasInt then
		prepareInterior(model, b, b.doorU or 3.5, slate)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, slate)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, slate)

	-- 동측면 R(w=9.6, 골목 정면): 좌·중앙 월남선생 통유리 + 우측 계단 로비 입구 + 세로 청색 계단창
	shopGlass(R, -4.3, 1.6, 0.12, 2.5, 4, rgb(42, 34, 28), rgb(52, 46, 38), false, 0.08)
	Dress.sign(R, -1.6, 3.12, 0.2, 4.2, 0.72, rgb(228, 224, 206), {
		{
			text = "월남선생  베트남 쌀국수",
			color = rgb(42, 34, 26),
			sy = 0.66,
			thick = 0.025,
		},
	})
	Dress.box(R, "LobbyGlass", 3.15, 1.35, 0.08, 2.0, 2.45, 0.05, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.window(R, -2.5, 5.4, 2.1, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.window(R, -2.5, 8.6, 2.1, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.window(R, 3.15, 6.8, 1.05, 5.2, { frame = INK, glass = GLASS_BLUE, cols = 1, rows = 3 })
	Dress.plate(R, 4.45, "15-5")

	-- 남측면 F(w=14.5): 돌출 1층 캐노피 + 모서리 간판 + 옥상 용접 철제 난간
	Dress.box(F, "SouthCanopy", 0.5, 3.25, 0.35, 11.8, 0.28, 0.7, slate)
	Dress.sign(F, 5.4, 3.25, 0.74, 2.2, 0.44, rgb(228, 224, 206), {
		{ text = "월남선생", color = rgb(42, 34, 26), sy = 0.74, thick = 0.02 },
	})
	for _, lv in { 5.4, 8.6 } do
		for _, su in { -4.2, 0.4, 4.8 } do
			Dress.window(F, su, lv, 2.0, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "RoofRail", 0, TOP + 0.35, -0.1, b.W - 0.8, 0.9, 18, trim, false)
	sideWins({ L, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, slate, rgb(44, 46, 52))
end

-- 3) 강남7길 15-8 로얄 빌리지: 1층 흑색 화강석 필로티 + 2~3층 연회색 석재 + 목재 처마
Gangnam7East["강남7길 15-8"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(156, 154, 152), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(54, 56, 60), family = "slate_stone" }
	local brickIn: Dress.Look = { color = rgb(138, 86, 68), family = "brick_red" }
	local timber: Dress.Look = { color = rgb(72, 50, 38), material = WOOD }

	pilotiBase(b, darkBase, brickIn, -1, 2.75)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 1층 흑색 화강석 파시아 + 'Royal Village 로얄 빌리지' 명판 + 벽등 2개
	Dress.box(F, "PilotiFascia", 0, 3.02, 0.1, b.W + 0.1, 0.82, 0.24, darkBase)
	Dress.sign(F, -4.0, 3.04, 0.24, 2.1, 0.44, rgb(48, 50, 54), {
		{ text = "Royal Village", color = rgb(206, 204, 198), y = 0.4, sy = 0.44 },
		{ text = "로얄 빌리지", color = rgb(188, 186, 180), y = 0.8, sy = 0.24 },
	}, { lit = false })
	for _, lu in { 0.3, 3.2 } do
		Dress.box(F, "WallLantern", lu, 2.95, 0.26, 0.16, 0.28, 0.16, {
			color = rgb(172, 166, 154),
			material = METAL,
		})
	end

	-- 2~3층 창 + 좌측 뾰족 지붕형 계단창 + 옥상 목재 처마
	for _, lv in { 5.35, 8.45 } do
		Dress.window(F, -3.5, lv, 0.85, 1.1, { frame = INK, glass = GLASS_BLUE, cols = 1 })
		Dress.window(F, 0.9, lv, 2.5, 1.55, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	Dress.box(F, "RoofEave", 0, TOP + 0.18, 0.25, b.W + 0.5, 0.28, 0.9, timber)
	sideWins({ L, R, B }, { 5.3, 8.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, rgb(66, 48, 38))
	Dress.plate(F, 4.9, "15-8")
end

-- 4) 강남7길 15-10 디어제이: 1층 검은 통유리 카페/공방 + 2층 회색 석재 8칸 가로 띠창
Gangnam7East["강남7길 15-10"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local stone: Dress.Look = { color = rgb(150, 152, 156), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, dark)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 1층 전면 통유리 카페 파사드 + 우측 다크 금속 윙
	shopGlass(F, -4.9, 4.7, 0.1, 2.85, 5, INK, rgb(56, 52, 46), false, 0.08)
	Dress.box(F, "RightWing", h - 0.18, TOP / 2, 0.18, 0.42, TOP + 0.3, 0.45, dark)
	-- 좌측 입구 소형 입간판(골목 침범 0건)
	Dress.sign(F, -4.2, 0.62, 0.45, 0.48, 0.92, rgb(228, 222, 206), {
		{ text = "디어제이", color = INK, y = 0.22, sy = 0.16 },
		{ text = "어!\n카페다", color = rgb(58, 46, 38), y = 0.6, sy = 0.42, thick = 0.02 },
	}, { lit = false })
	-- 2층 8칸 가로 띠창(시그니처)
	Dress.window(F, -0.2, 5.4, 9.2, 1.08, { frame = WHITE, glass = GLASS_BLUE, cols = 8 })
	sideWins({ L, R, B }, { 5.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, dark, INK)
	Dress.plate(F, 5.0, "15-10")
end

-- 5) 강남7길 23-11 유쾌한집: 연회홍 화강석 3층 + 1층 검은 파시아 '유쾌한 집' + 우측 청록 계단실
Gangnam7East["강남7길 23-11"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = -0.35 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -0.35
	local stone: Dress.Look = { color = rgb(156, 150, 152), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(40, 42, 46), family = "slate_stone" }
	local bronze = rgb(142, 128, 86)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, dark)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Base1F", -h, h, 0, 3.4, 0.16, dark, {
		{ u0 = -4.6, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 2.75, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 유쾌한집 쇼윈도·간판(전화번호 제외) + 우측 원룸 입구 '월송 빌라트' + 좌측 세로 간판
	shopGlass(F, -4.6, door - 0.95, 0.08, 2.48, 2, INK, rgb(42, 40, 38), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.75, 0.08, 2.48, 2, INK, rgb(42, 40, 38), hasInt, 0.06)
	Dress.sign(F, -0.9, 3.12, 0.26, 7.6, 0.84, rgb(34, 34, 38), {
		{
			text = '유쾌한 집  <font color="#D6B86A">육회하는 집</font>',
			color = WHITE,
			sy = 0.68,
			thick = 0.025,
		},
	})
	Dress.blade(F, -5.2, 4.3, 0.52, 2.1, WHITE, {
		{ text = "유\n쾌\n한\n집", color = INK, sy = 0.82, thick = 0.02 },
	})
	Dress.box(F, "LobbyDoor", 4.2, 1.25, 0.18, 1.55, 2.35, 0.04, {
		color = GLASS_DARK,
		reflect = 0.18,
	})
	Dress.sign(F, 4.2, 2.95, 0.24, 1.65, 0.36, rgb(46, 46, 50), {
		{ text = "월송 빌라트", color = rgb(222, 214, 196), sy = 0.62 },
	}, { lit = false })

	-- 2~3층 브론즈 틀 창 + 우측 세로 계단창
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -2.5, lv, 2.2, 1.45, { frame = bronze, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 1.35, lv, 1.4, 1.45, { frame = bronze, glass = GLASS_BLUE, cols = 2 })
	end
	Dress.window(F, 4.45, 6.9, 0.9, 5.4, { frame = bronze, glass = GLASS_BLUE, cols = 1, rows = 4 })
	sideWins({ L, R, B }, { 5.4, 8.6 }, bronze, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, stone, INK)
	Dress.plate(F, 3.25, "23-11")
end

-- 6) 강남7길 23-9: 밝은 회색 드라이비트 3층 + 좌측 셔터·중앙 빈 상가·우측 청록 계단실
Gangnam7East["강남7길 23-9"] = function(model: Model)
	local b, hasInt = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stucco: Dress.Look = { color = rgb(196, 200, 202), family = "dryvit" }
	local shutter: Dress.Look = { color = rgb(138, 134, 126), material = METAL }

	if hasInt then
		prepareInterior(model, b, b.doorU or -0.4, stucco)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stucco)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stucco)

	-- 1층 좌측 셔터 + 중앙 공실 유리 + 우측 계단 현관(낮은 목재 1단 턱)
	Dress.box(F, "ShutterL", -4.1, 1.25, 0.08, 2.5, 2.35, 0.06, shutter)
	shopGlass(F, -2.1, 1.15, 0.1, 2.48, 2, rgb(132, 136, 140), rgb(78, 92, 90), false, 0.08)
	Dress.box(F, "LobbyGlass", 3.55, 1.25, 0.08, 2.35, 2.35, 0.05, {
		color = rgb(48, 72, 74),
		reflect = 0.22,
	})
	Dress.box(F, "EntryStep", 3.55, 0.07, 0.32, 2.5, 0.14, 0.45, {
		color = rgb(78, 46, 38),
		material = WOOD,
	}, true)

	-- 2~3층 흰 창 + 우측 대형 청록 계단 유리창
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -4.1, lv, 1.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, -0.5, lv, 2.5, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 3.55, lv, 2.45, 2.0, {
			frame = INK,
			glass = rgb(62, 102, 106),
			cols = 2,
			rows = 2,
		})
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stucco, rgb(92, 96, 100))
	Dress.plate(F, 1.75, "23-9")
end

-- 7) 강남7길 21 청량 왕 족발: 백색 가로 사이딩 단층 상가(남측 F '오뎅·우동' 목재 출입구·어닝·3연창 + 동측 R '청량 왕 족발'·목재 데크)
-- 근거: OW7JjfxTKKfEdFrPAUOf3g:352 · ZKkSWdTf_CJXy5JL1TZxAg:352 · Zlc_LHdC-STnDtC7pWJDiQ:262 · zNf5QuHGMzgSCzH-uaq24g:262
Gangnam7East["강남7길 21"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.05
	local siding: Dress.Look = { color = rgb(232, 232, 230), family = "painted_concrete" }
	local ribLook: Dress.Look = { color = rgb(206, 208, 210), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(156, 154, 148), family = "painted_concrete" }
	local trimBlue: Dress.Look = { color = rgb(42, 86, 134), material = METAL }
	local woodDark: Dress.Look = { color = rgb(118, 72, 38), material = WOOD }

	-- 콘크리트 기단(0..0.38) + 백색 본체(0.38..4.05) + 진청색 지붕 후레싱
	Dress.mass(F, "Plinth", -h, h, 0, 0.38, 0, b.D, plinth)
	Dress.mass(F, "Body", -h, h, 0.38, TOP, 0, b.D, siding)
	for _, f in { F, R, L, B } do
		Dress.box(f, "TopTrim", 0, TOP + 0.06, 0.04, f.width + 0.08, 0.14, 0.18, trimBlue)
	end

	-- 백색 가로 랩사이딩 요철(면당 1파트 용접: OW7JjfxTKK:352 · Zlc_LHdC:262 실측)
	local function weldedSiding(face: Dress.Face, name: string)
		local pieces: { BasePart } = {}
		for i = 0, 18 do
			local py = 0.48 + i * 0.19
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = V(face.width - 0.08, 0.045, 0.032) * SPM
			p.Position = V(0, py, 0.018) * SPM
			p.Parent = face.parent
			table.insert(pieces, p)
		end
		local mesh, center = Dress.weld(pieces, name, ribLook)
		mesh.CanCollide = false
		mesh.CFrame = face.cf * center
		mesh.Parent = face.parent
	end
	weldedSiding(F, "SidingRibsF")
	weldedSiding(R, "SidingRibsR")

	-- 남측면 F(강남7길 정면, OW7JjfxTKK:352 카메라 가시 구간 u∈[-1.9,+6.5] 정합):
	-- 좌측(u=-1.1): 갈색 원목 미닫이 출입구 + 짙은 갈색 빗면 어닝 + '오뎅·우동' 노렌 + 원형 붉은 돌출 간판
	Dress.box(F, "WoodEntry", -1.1, 1.22, 0.08, 2.2, 2.24, 0.08, woodDark)
	for _, du in { -0.52, 0.52 } do
		Dress.box(F, "DoorPane", -1.1 + du, 1.56, 0.13, 0.84, 1.08, 0.03, {
			color = rgb(44, 38, 34),
			reflect = 0.18,
		})
	end
	Dress.box(F, "WoodStep", -1.1, 0.11, 0.24, 2.25, 0.22, 0.44, woodDark, true)
	Dress.awning(F, -1.1, 2.66, 2.5, 0.54, 0.34, rgb(48, 40, 38))
	Dress.sign(F, -1.1, 2.19, 0.59, 2.32, 0.26, rgb(32, 34, 42), {
		{ text = "오뎅  ·  우동  ·  튀김", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.blade(F, 0.24, 2.74, 0.44, 0.56, rgb(196, 42, 46), {
		{ text = "족발", color = WHITE, sy = 0.64, thick = 0.025 },
	})

	-- 중앙~우측(u=0.4..6.9): 3연 은색 틀 가로 쇼윈도 + 하단 환기창 + 상부 음식·홍보 패널(상표·전화번호 제외) + 실외기
	local winFrame: Dress.Look = { color = rgb(168, 172, 178), material = METAL }
	Dress.box(F, "ShopWinFrame", 3.65, 1.62, 0.08, 6.72, 1.52, 0.08, winFrame)
	Dress.box(F, "ShopWinLower", 3.65, 1.08, 0.12, 6.52, 0.34, 0.04, {
		color = rgb(58, 66, 72),
		reflect = 0.18,
	})
	for _, mu in { 1.45, 3.65, 5.85 } do
		Dress.box(F, "WinMullion", mu + 1.1, 1.62, 0.13, 0.08, 1.48, 0.06, winFrame)
	end
	Dress.sign(F, 1.45, 1.82, 0.15, 2.06, 0.96, rgb(44, 114, 172), {
		{ text = "더 산뜻하고\n더 깔끔해진 맛", color = WHITE, sy = 0.56, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 3.65, 1.82, 0.15, 2.06, 0.96, rgb(92, 38, 32), {
		{
			text = "청량 왕 족발",
			color = rgb(246, 224, 148),
			y = 0.38,
			sy = 0.44,
			thick = 0.025,
		},
		{ text = "국내산 앞발 · 정성 조리", color = WHITE, y = 0.76, sy = 0.24 },
	}, { lit = false })
	Dress.sign(F, 5.85, 1.82, 0.15, 2.06, 0.96, rgb(84, 34, 30), {
		{
			text = "왕족발 · 보쌈",
			color = rgb(246, 224, 148),
			y = 0.4,
			sy = 0.46,
			thick = 0.025,
		},
		{ text = "포장 · 홀 식사", color = WHITE, y = 0.78, sy = 0.24 },
	}, { lit = false })
	-- 좌측 창 아래 실외기(상표 로고 제외, 지면 y=0 밀착)
	Dress.box(F, "ACUnit", 1.55, 0.36, 0.24, 0.86, 0.72, 0.34, {
		color = rgb(198, 200, 202),
		material = METAL,
	}, true)
	Dress.box(F, "ACFan", 1.42, 0.38, 0.42, 0.46, 0.46, 0.03, {
		color = rgb(62, 66, 70),
		material = METAL,
	})

	-- 동측면 R(w=11.5, Zlc_LHdC:262 · zNf5QuHG:262 실측):
	-- 남반부(u=-5.4..+0.2): 붉은 틀 '청량 왕 족발' 출입구·간판·번호판 21·돌출 간판
	shopGlass(R, -4.4, -0.8, 0.1, 2.38, 3, rgb(172, 40, 46), rgb(56, 44, 42), false, 0.08)
	Dress.sign(R, -2.6, 3.18, 0.16, 5.2, 1.05, rgb(236, 236, 232), {
		{
			text = '<font color="#1E8A44">청량</font> <font color="#C42830">왕</font> <font color="#1E8A44">족발</font>',
			color = rgb(30, 138, 68),
			sy = 0.78,
			thick = 0.03,
		},
	})
	Dress.plate(R, -0.35, "21")
	Dress.blade(R, 0.55, 2.25, 0.42, 0.76, rgb(188, 36, 42), {
		{ text = "청량\n족발", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	-- 북반부(u=+0.8..+5.5): 주택 2칸 창 + 갈색 목재 데크·현관·용접 난간
	Dress.window(
		R,
		1.9,
		1.75,
		2.15,
		1.32,
		{ frame = rgb(92, 72, 58), glass = GLASS_DARK, cols = 2 }
	)
	Dress.box(R, "WoodDeck", 4.25, 0.42, 0.34, 2.45, 0.84, 0.68, woodDark, true)
	Dress.box(R, "ResDoor", 4.05, 1.88, 0.08, 1.05, 2.05, 0.06, {
		color = rgb(146, 144, 140),
		material = METAL,
	})
	Dress.window(R, 5.12, 1.98, 0.72, 0.82, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	weldedRail(R, "DeckRail", 4.25, 0.84, 0.64, 2.42, 0.78, 6, woodDark, false)
	sideWins({ L, B }, { 1.8 }, rgb(164, 168, 174), GLASS_DARK)
end

-- 8) 강남7길 23-10: 백색 가로 사이딩 단층 주택 + 어두운 평지붕 테두리
Gangnam7East["강남7길 23-10"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 3.85
	local siding: Dress.Look = { color = rgb(228, 228, 224), family = "painted_concrete" }
	local trimDark: Dress.Look = { color = rgb(52, 46, 44), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, siding)
	-- 서측면 F(w=7.0): 짙은 틀 세로창 2개 + 상단 어두운 지붕 띠 + 번호판 23-10
	for _, wu in { -1.45, 1.55 } do
		Dress.window(F, wu, 1.75, 1.25, 1.45, { frame = rgb(54, 46, 44), glass = GLASS_BLUE })
	end
	Dress.box(F, "RoofCap", 0, TOP + 0.08, 0.04, b.W + 0.16, 0.18, 0.2, trimDark)
	-- 남측면 R: 작은 현관 차양(건물 경계 안쪽)
	Dress.box(R, "PorchCanopy", 4.2, 2.55, 0.32, 3.2, 0.12, 0.62, trimDark)
	sideWins({ L, R, B }, { 1.8 }, rgb(54, 46, 44), GLASS_BLUE)
	Dress.parapet(b, TOP, 0.22, siding, rgb(52, 46, 44))
	Dress.plate(F, -3.25, "23-10")
end

-- 9) 강남7길 23-8 취향마라 안동정하점: 베이지 화강석 2층 + 빨간 '취향 마라' + 우측 셔터 차고
Gangnam7East["강남7길 23-8"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 0.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.2
	local door = b.doorU or 0.2
	local stone: Dress.Look = { color = rgb(188, 184, 178), family = "granite_panel" }
	local red = rgb(198, 28, 48)
	local dark: Dress.Look = { color = rgb(40, 42, 46), family = "slate_stone" }

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	end
	Dress.mass(F, "Body", -h, 3.1, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -3.8, u1 = door - 0.95, v0 = 0.08, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 2.8, v0 = 0.08, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 좌측 계단 현관 + 중앙 '취향 마라' 빨간 간판·통유리(전화번호·로고 제외) + 우측 단층 셔터 차고
	Dress.box(F, "LobbyDoor", -5.4, 1.25, 0.18, 1.85, 2.38, 0.04, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	Dress.window(F, -5.4, 5.25, 1.85, 2.2, { frame = INK, glass = GLASS_BLUE, cols = 1, rows = 2 })
	shopGlass(F, -3.8, door - 0.95, 0.08, 2.48, 2, INK, rgb(42, 38, 38), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.8, 0.08, 2.48, 2, INK, rgb(42, 38, 38), hasInt, 0.06)
	Dress.sign(F, -0.5, 3.12, 0.24, 6.8, 0.95, red, {
		{ text = "취향 마라", color = WHITE, x = 0.44, sx = 0.56, sy = 0.72, thick = 0.03 },
		{
			text = "마라탕 맛있는 집\n안동정하점",
			color = rgb(252, 232, 232),
			x = 0.84,
			sx = 0.26,
			sy = 0.54,
		},
	})
	Dress.blade(F, 2.95, 5.2, 0.45, 2.2, red, {
		{ text = "취\n향\n마\n라", color = WHITE, sy = 0.82, thick = 0.02 },
	})
	Dress.box(F, "GarageShutter", 4.85, 1.4, 0.18, 2.95, 2.5, 0.05, {
		color = rgb(206, 206, 202),
		material = METAL,
	})
	Dress.mass(F, "GarageRoof", 3.1, h, 3.4, 3.65, 0, b.D, dark)

	-- 2층 4칸 넓은 창 + 2층 매스([-h, 3.1]) 전용 파라펫
	Dress.window(F, -0.6, 5.4, 5.8, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 4 })
	sideWins({ L }, { 5.4 }, WHITE, GLASS_BLUE)
	Dress.window(B, 1.8, 5.4, 1.8, 1.25, { frame = WHITE, glass = GLASS_BLUE })
	local bodyW = 3.1 + h
	local bodyMid = (-h + 3.1) / 2
	Dress.box(F, "ParapetF", bodyMid, TOP + 0.18, -0.1, bodyW, 0.36, 0.2, stone, true)
	Dress.box(F, "ParapetB", bodyMid, TOP + 0.18, -b.D + 0.1, bodyW, 0.36, 0.2, stone, true)
	Dress.box(F, "ParapetL", -h + 0.1, TOP + 0.18, -b.D / 2, 0.2, 0.36, b.D - 0.4, stone, true)
	Dress.box(F, "ParapetR", 3.0, TOP + 0.18, -b.D / 2, 0.2, 0.36, b.D - 0.4, stone, true)
	Dress.plate(F, -4.25, "23-8")
end

-- 10) 강남7길 31 나현식당 · 국빈: 적벽돌 3층 + 1층 짙은 녹색 목재 루버 + 틸 어닝
Gangnam7East["강남7길 31"] = function(model: Model)
	local b, hasInt = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 9.8
	local brick: Dress.Look = { color = rgb(168, 92, 70), family = "brick_red" }
	local greenWood: Dress.Look = { color = rgb(44, 62, 50), material = WOOD }
	local greenTrim = rgb(40, 58, 48)

	if hasInt then
		prepareInterior(model, b, b.doorU or -2.6, brick)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, greenWood)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, brick)

	-- 서측면 F(w=12.0): 좌측 나현식당(노란 간판 + 틸 어닝) + 우측 局彬 국빈(흰 간판 + 블라인드 창)
	shopGlass(F, -5.4, -0.4, 0.08, 2.25, 3, greenTrim, rgb(52, 48, 44), false, 0.08)
	Dress.awning(F, -2.9, 2.55, 5.3, 0.72, 0.26, rgb(24, 134, 168))
	Dress.sign(F, -2.9, 3.12, 0.16, 5.3, 0.72, rgb(238, 232, 166), {
		{
			text = "나현식당",
			color = rgb(42, 86, 52),
			x = 0.36,
			sx = 0.56,
			sy = 0.78,
			thick = 0.025,
		},
		{ text = "보리밥\n닭개장", color = INK, x = 0.8, sx = 0.28, sy = 0.72 },
	})
	shopGlass(F, 0.3, 5.3, 0.22, 2.35, 2, greenTrim, rgb(186, 168, 132), false, 0.08)
	Dress.sign(F, 2.8, 2.9, 0.16, 2.1, 0.44, WHITE, {
		{ text = "局彬  국빈", color = INK, sy = 0.68, thick = 0.02 },
	})
	for _, lv in { 5.4, 8.2 } do
		for _, wu in { -3.8, -0.6, 2.6, 4.9 } do
			Dress.window(F, wu, lv, if wu == 4.9 then 1.05 else 2.0, 1.45, {
				frame = greenTrim,
				glass = GLASS_BLUE,
				cols = if wu == 4.9 then 1 else 2,
			})
		end
	end
	Dress.plate(F, 5.55, "31")

	-- 남측면 R(w=14.7, 강남7길 본선): 적벽돌 상층 + 녹색 목재 1층 + 갈색 처마
	Dress.awning(R, -1.2, 2.45, 5.6, 0.82, 0.28, rgb(76, 54, 44))
	for _, lv in { 5.4, 8.2 } do
		for _, wu in { -4.6, -1.2, 2.8 } do
			Dress.window(R, wu, lv, 1.65, 1.25, { frame = greenTrim, glass = GLASS_BLUE })
		end
	end
	sideWins({ L, B }, { 5.4, 8.2 }, greenTrim, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.35, brick, greenTrim)
end

-- 11) 강남7길 26 Honey Bear · 더 온 찜질 · 로사 헤어비스: 회베이지 석재 3층 코너 건물
Gangnam7East["강남7길 26"] = function(model: Model)
	local b, hasInt = openModel(model, { doorAt = 4.55 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 4.55
	local stone: Dress.Look = { color = rgb(182, 180, 174), family = "granite_panel" }
	local whiteBox: Dress.Look = { color = rgb(242, 242, 240), family = "dryvit" }
	local yellow = rgb(232, 176, 36)

	if hasInt then
		prepareInterior(model, b, door, stone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, stone)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 서측면 F(w=12.8, 좌측 -u = 북쪽 코너, 우측 +u = 남쪽 Honey Bear; 북향 룸 [-5.6,+6.4] 내 투명유리 배치)
	Dress.wall(F, "West1F", -h, 1.7, 0, 3.4, 0.16, stone, {
		{ u0 = -5.45, u1 = 1.2, v0 = 0.08, v1 = 2.55 },
	})
	Dress.wall(F, "HoneyBox", 1.7, h, 0, 3.55, 0.2, whiteBox, {
		{ u0 = 2.0, u1 = door - 0.95, v0 = 0.1, v1 = 2.38 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.38 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- Honey Bear 노란 틀 + 둥근 간판(곰 그림 로고 제외) + 코너 2~3층 청색 유리 커튼월
	shopGlass(F, 2.0, door - 0.95, 0.1, 2.38, 1, yellow, rgb(54, 48, 42), hasInt, 0.08)
	Dress.box(F, "HoneyBench", 2.8, 0.22, 0.36, 1.45, 0.4, 0.35, {
		color = yellow,
		material = WOOD,
	}, true)
	Dress.sign(F, 3.85, 2.98, 0.28, 1.45, 0.72, rgb(246, 236, 206), {
		{ text = "Honey Bear", color = rgb(98, 54, 34), y = 0.42, sy = 0.48, thick = 0.02 },
		{ text = "Desserts & Baking", color = rgb(124, 76, 46), y = 0.78, sy = 0.22 },
	})
	shopGlass(F, -5.45, 1.2, 0.08, 2.55, 3, rgb(128, 128, 124), rgb(64, 72, 74), hasInt, 0.06)
	-- 북서 코너 2~3층 청색 유리 커튼월(F 좌반 + L 우반, 북서 모서리 직결)
	Dress.box(F, "CornerBayF", -3.4, 6.75, 0.12, 6.0, 5.4, 0.08, {
		color = rgb(72, 128, 146),
		reflect = 0.28,
	})
	Dress.sign(F, -3.4, 5.8, 0.2, 4.6, 0.62, nil, {
		{ text = "로사 헤어비스", color = WHITE, sy = 0.76, thick = 0.02 },
	})
	Dress.window(F, 3.2, 5.4, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 3.2, 8.6, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })

	-- 북측면 L(w=13.8, 강남7길 본선): 동측(-u) '로사 헤어비스'·번호판 26 + 중앙 '더 온 찜질' + 서측(+u) 코너 유리
	Dress.box(L, "RosaEntry", -4.8, 1.25, 0.14, 2.2, 2.4, 0.05, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	Dress.sign(L, -4.8, 2.95, 0.22, 2.6, 0.62, rgb(218, 206, 214), {
		{
			text = "로사 헤어비스",
			color = rgb(44, 40, 48),
			y = 0.44,
			sy = 0.54,
			thick = 0.02,
		},
		{ text = "ROSA HAIR BIS", color = rgb(92, 84, 96), y = 0.82, sy = 0.22 },
	})
	shopGlass(L, -2.7, 2.2, 0.12, 2.5, 3, rgb(138, 142, 144), rgb(92, 108, 104), false, 0.14)
	Dress.sign(L, -0.25, 3.12, 0.22, 5.1, 0.92, rgb(104, 146, 128), {
		{ text = "더 온 찜질", color = WHITE, y = 0.44, sy = 0.56, thick = 0.025 },
		{
			text = "더 따뜻하게, 더 건강하게, 더 나답게",
			color = rgb(230, 242, 236),
			y = 0.82,
			sy = 0.18,
		},
	})
	shopGlass(L, 2.5, 6.4, 0.12, 2.5, 2, rgb(128, 128, 124), rgb(64, 72, 74), false, 0.14)
	Dress.box(L, "CornerBayL", 4.6, 6.75, 0.12, 4.6, 5.4, 0.08, {
		color = rgb(72, 128, 146),
		reflect = 0.28,
	})
	Dress.plate(L, -3.2, "26")
	sideWins({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, rgb(92, 94, 98))
end

-- 12) 강남7길 33: 붉은 벽돌 단층 주택 + 흰 처마띠 + 벽돌 대문·붉은 철문
Gangnam7East["강남7길 33"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.05
	local brick: Dress.Look = { color = rgb(146, 78, 60), family = "brick_red" }
	local trimW: Dress.Look = { color = rgb(236, 234, 230), family = "painted_concrete" }
	local redGate: Dress.Look = { color = rgb(124, 34, 34), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, brick)
	-- 흰 처마 띠 + 어두운 지붕 갓
	for _, f in { F, R } do
		Dress.box(f, "WhiteCornice", 0, 3.15, 0.12, f.width + 0.16, 0.34, 0.28, trimW)
	end
	Dress.box(F, "RoofTrim", 0, TOP + 0.12, 0.04, b.W + 0.24, 0.24, 0.28, {
		color = rgb(48, 50, 54),
		material = METAL,
	})
	-- 남측면 F: 좌측 붉은 철제 대문 + 중앙 원목 현관문 + 우측 창
	Dress.box(F, "RedGate", -3.4, 1.15, 0.2, 3.2, 2.25, 0.1, redGate, true)
	Dress.box(F, "GateCap", -3.4, 2.42, 0.22, 3.8, 0.28, 0.32, trimW)
	Dress.box(F, "PorchDoor", 1.2, 1.15, 0.08, 1.2, 2.2, 0.06, {
		color = rgb(118, 72, 42),
		material = WOOD,
	})
	Dress.window(F, 3.6, 1.65, 2.1, 1.3, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	sideWins({ L, R, B }, { 1.7 }, WHITE, GLASS_DARK)
	Dress.parapet(b, TOP, 0.26, brick, rgb(52, 54, 58))
	Dress.plate(F, -1.35, "33")
end

-- 13) 강남7길 37 VENETIAN 베네치아: 1층 체크 화강석 필로티 + 2~3층 회색 석재·세로 골 코너 기둥
Gangnam7East["강남7길 37"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(138, 144, 152), family = "slate_stone" }
	local dark: Dress.Look = { color = rgb(52, 54, 58), family = "slate_stone" }
	local tan: Dress.Look = { color = rgb(174, 148, 122), family = "granite_panel" }

	pilotiBase(b, dark, dark, -1, 2.5)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 1층 흑/베이지 교차 파시아 띠 + 'VENETIAN 베네치아' 명판
	Dress.box(F, "PilotiBand", 0, 3.05, 0.1, b.W + 0.08, 0.72, 0.22, dark)
	for i = 0, 3 do
		Dress.box(F, "TanCheck", -3.9 + i * 2.6, 3.05, 0.22, 1.2, 0.56, 0.04, tan)
	end
	Dress.sign(F, -1.6, 3.72, 0.16, 4.2, 0.56, nil, {
		{ text = "VENETIAN  베네치아", color = rgb(44, 46, 52), sy = 0.72, thick = 0.025 },
	}, { lit = false })

	-- 2~3층 좌·우 다크 돌출 코너 기둥 + 흰 틀 창문
	for _, pu in { -h + 0.45, h - 0.45 } do
		Dress.box(F, "CornerPilaster", pu, 7.0, 0.14, 0.85, 7.1, 0.26, dark)
	end
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -1.6, lv, 2.3, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 2.1, lv, 2.3, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, INK)
	Dress.plate(F, -4.8, "37")
end

-- 14) 강남7길 36: 1층 필로티 + 2층 회색 석재·청색 띠창 + 3층 노란 패널 박스 + 적갈색 옥상 프레임
Gangnam7East["강남7길 36"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(144, 146, 152), family = "granite_panel" }
	local yellowBox: Dress.Look = { color = rgb(222, 194, 48), family = "metal_panel" }
	local roofRed: Dress.Look = { color = rgb(138, 42, 46), material = METAL }

	pilotiBase(b, stone, stone, 0, 0)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 2층 넓은 청색 가로 띠창
	Dress.window(F, -0.4, 5.3, 6.2, 1.35, { frame = INK, glass = rgb(52, 128, 196), cols = 3 })
	-- 3층 돌출 노란 패널 박스(서측 F 남반 + 남측 R 서반 남서 코너 직결 래핑) + 옥상 적갈색 프레임
	Dress.box(F, "YellowBoxF", 1.1, 8.75, 0.18, 6.6, 2.65, 0.34, yellowBox)
	Dress.window(F, 1.1, 8.75, 2.1, 1.3, { frame = WHITE, glass = GLASS_BLUE, cols = 2, w = 0.34 })
	Dress.box(R, "YellowBoxR", -4.4, 8.75, 0.16, 4.6, 2.65, 0.3, yellowBox)
	Dress.window(R, -4.4, 8.75, 1.6, 1.3, { frame = WHITE, glass = GLASS_BLUE, w = 0.3 })
	Dress.box(F, "RoofRedFrame", 0, TOP + 0.55, 0.1, b.W + 0.16, 0.24, 0.36, roofRed)
	for _, pu in { -h + 0.2, h - 0.2 } do
		Dress.box(F, "RoofRedPost", pu, TOP + 0.28, 0.1, 0.22, 0.56, 0.26, roofRed)
	end
	sideWins({ L, B }, { 5.3, 8.6 }, WHITE, GLASS_BLUE)
	sideWins({ R }, { 5.3 }, WHITE, GLASS_BLUE)
	Dress.window(R, 2.5, 8.6, 1.5, 1.25, { frame = WHITE, glass = GLASS_BLUE })
	Dress.parapet(b, TOP, 0.35, stone, rgb(138, 42, 46))
	Dress.plate(F, -3.9, "36")
end

-- 15) 강남7길 38 고마담 치킨강정: 회색 소형 모자이크 타일 2층 + 자주 어닝 + 원목 데크 난간 + 우측 주택 현관
Gangnam7East["강남7길 38"] = function(model: Model)
	-- 북향 룸([-5.15,+5.15])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=2.4 배치
	local b, hasInt = openModel(model, { doorAt = 2.4 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local door = b.doorU or 2.4
	local mosaic: Dress.Look = { color = rgb(146, 150, 156), family = "tile_small" }
	local lightStone: Dress.Look = { color = rgb(186, 186, 184), family = "granite_panel" }
	local deckWood: Dress.Look = { color = rgb(94, 62, 44), material = WOOD }
	local maroon = rgb(132, 34, 42)

	if hasInt then
		prepareInterior(model, b, door, lightStone)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, lightStone)
	end
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, mosaic)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.16, lightStone, {
		{ u0 = -4.6, u1 = door - 0.95, v0 = 0.1, v1 = 2.42 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.42 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, lightStone)
	end

	-- 1층 고마담 치킨강정: 흰 간판 + 자주색 어닝 + 좌측 원목 데크·용접 난간(출입문 u=2.4 비침범)
	shopGlass(F, -4.6, door - 0.95, 0.1, 2.42, 3, INK, rgb(48, 38, 38), hasInt, 0.06)
	Dress.awning(F, -0.7, 2.68, 8.1, 0.85, 0.28, maroon)
	Dress.sign(F, -0.7, 3.22, 0.24, 8.1, 0.84, WHITE, {
		{ text = "고추·마늘 담은 치킨", color = rgb(118, 42, 46), y = 0.22, sy = 0.18 },
		{
			text = '<font color="#B8242E">고마담</font> 치킨강정',
			color = rgb(36, 42, 58),
			y = 0.64,
			sy = 0.56,
			thick = 0.025,
		},
	})
	Dress.blade(F, -4.95, 4.9, 0.45, 2.3, WHITE, {
		{ text = "고마담\n치킨\n강정", color = rgb(44, 42, 52), sy = 0.78, thick = 0.02 },
	})
	Dress.box(F, "WoodDeck", -1.78, 0.07, 0.52, 5.85, 0.14, 0.9, deckWood, true)
	weldedRail(F, "DeckRail", -1.78, 0.14, 0.94, 5.75, 0.68, 14, deckWood, true)

	-- 우측 주택 현관 + 2층 흰 틀 창 + 처마
	Dress.box(F, "HouseDoor", 4.25, 1.18, 0.18, 1.1, 2.28, 0.05, {
		color = rgb(62, 44, 38),
		material = WOOD,
	})
	Dress.window(F, -2.55, 5.4, 1.75, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 0.75, 5.4, 2.35, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	sideWins({ L, R, B }, { 5.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, mosaic, INK)
	Dress.plate(F, 4.85, "38")
end

-- 16) 강남7길 40: 회색 화강석 3층 + 주황-적색 U자형 프레임 테두리 + 1층 필로티(상표 로고 제외)
Gangnam7East["강남7길 40"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local orangeAcc: Dress.Look = { color = rgb(224, 84, 44), family = "metal_panel" }

	pilotiBase(b, stone, stone, -1, 2.7)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 좌측 계단실 주황 캐노피(상표 로고·브랜드명 제외, 도로명 번호만 표기)
	Dress.box(F, "LobbyCanopy", -3.05, 2.9, 0.18, 2.5, 0.78, 0.28, orangeAcc)
	Dress.sign(F, -3.05, 2.9, 0.34, 1.8, 0.44, nil, {
		{ text = "40 빌라", color = WHITE, sy = 0.68, thick = 0.02 },
	}, { lit = false })
	-- 우측 2~3층 주황 U자 테두리 프레임(로드뷰 시그니처)
	Dress.box(F, "OrangeBot", 1.4, 3.55, 0.16, 5.8, 0.45, 0.26, orangeAcc)
	Dress.box(F, "OrangeL", -1.35, 7.1, 0.16, 0.45, 7.1, 0.26, orangeAcc)
	Dress.box(F, "OrangeR", 4.15, 7.1, 0.16, 0.45, 7.1, 0.26, orangeAcc)
	-- 창문
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -3.05, lv, 1.35, 1.15, { frame = INK, glass = GLASS_BLUE, cols = 1 })
		Dress.window(F, 0.25, lv, 1.35, 1.25, { frame = INK, glass = GLASS_BLUE, cols = 1 })
		Dress.window(F, 2.6, lv, 1.35, 1.15, { frame = INK, glass = GLASS_BLUE, cols = 1 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, stone, rgb(224, 84, 44))
	Dress.plate(F, -4.15, "40")
end

-- 17) 강남7길 42: 1층 필로티 + 2~3층 전면 청색 반사유리 커튼월 + 연회색 테두리
Gangnam7East["강남7길 42"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(214, 216, 220), family = "granite_panel" }
	local blueGlass: Dress.Look = { color = rgb(52, 126, 186), reflect = 0.34 }
	local mullion: Dress.Look = { color = rgb(34, 42, 54), material = METAL }

	pilotiBase(b, stone, stone, 0, 0)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 2~3층 전면 청색 유리 커튼월 + 깔끔한 연회색 외곽 틀
	Dress.box(F, "CurtainGlass", 0, 7.0, 0.08, b.W - 0.5, 6.7, 0.05, blueGlass)
	for i = 0, 4 do
		Dress.box(
			F,
			"CurtainV",
			-(b.W - 0.5) / 2 + (b.W - 0.5) * i / 4,
			7.0,
			0.12,
			0.06,
			6.75,
			0.06,
			mullion
		)
	end
	for j = 0, 4 do
		Dress.box(F, "CurtainH", 0, 3.7 + j * 1.65, 0.12, b.W - 0.5, 0.06, 0.06, mullion)
	end
	Dress.box(F, "FrameBot", 0, 3.52, 0.14, b.W + 0.08, 0.34, 0.24, stone)
	sideWins({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, stone, rgb(76, 80, 86))
	Dress.plate(F, -4.0, "42")
end

return Gangnam7East
