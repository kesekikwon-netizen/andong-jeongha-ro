--!strict
-- 강남8길 북측 21동 (7·7-4·7-5·7-7·7-9·7-13·7-14·7-15·13·47-13·47-14·47-17·47-18·59·60·64·65·66·68·69·70번지, BACKLOG B7 Batch 3).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   aQzmi7Z9o4·7Rpjl2tJ6J·u_mJ5A7ysO·B1VZm_z7hh·BNpIbbhRrz·w7ZvsQE6si·_NJ5ZS8WwM·SAoBy_YQfX·
--   WYpc-8cdw0·9PlslmD07S·q4RHsu_w5E·VNnAIIznTb·eq3VJWnH2Q·4VmsRPCzSM·ohilaj1wLq·kH2ZYInK9l·
--   43C-RUdyIc·ttf5RJk-EW.
-- 전화번호·얼굴·차량번호·상표 로고는 옮기지 않는다(HANDOVER §3). MaterialVariant + Dress.weld 로 파트 수를 절약한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local GLASS_BLUE = rgb(58, 108, 146)
local GLASS_DARK = rgb(44, 58, 66)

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

-- 간결한 상가 쇼윈도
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

-- 측면·후면 간결 단창(파트 예산 절감)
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

-- 1) 강남8길 69: 짙은 초콜릿 적벽돌 2층 단독주택 + 흰 곡면 발코니 띠 + 어두운 처마 지붕
Gangnam8North["강남8길 69"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.8
	local darkBrick: Dress.Look = { color = rgb(98, 56, 46), family = "brick_red" }
	local trimW: Dress.Look = { color = rgb(238, 238, 234), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(54, 42, 38), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, darkBrick)
	-- 시그니처 2층 흰 발코니 띠(F + L 남동 코너 래핑) + 어두운 처마
	Dress.box(F, "WhiteBandF", -1.2, 3.85, 0.24, 6.8, 0.56, 0.5, trimW)
	Dress.box(F, "BalconyWallF", -1.2, 4.6, 0.24, 6.6, 1.0, 0.44, darkBrick)
	Dress.box(L, "WhiteBandL", 1.8, 3.85, 0.22, 5.2, 0.56, 0.44, trimW)
	Dress.box(F, "RoofEave", 0, TOP + 0.16, 0.22, b.W + 0.6, 0.24, 0.85, roofDark)
	Dress.box(L, "CarportRoof", -1.5, 2.55, 0.28, 4.6, 0.16, 0.56, {
		color = rgb(44, 114, 166),
		material = METAL,
	})
	-- 창 + 낮은 전면 담장(경계 안쪽)
	Dress.window(F, -0.4, 1.65, 1.75, 1.35, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, -2.5, 1.65, 0.72, 1.2, { frame = WHITE, glass = GLASS_DARK, cols = 1 })
	Dress.window(F, 2.8, 5.3, 2.0, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "YardWall", -1.5, 0.75, 0.22, 6.4, 1.45, 0.2, darkBrick, true)
	sideWins({ L, R, B }, { 1.7, 5.2 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.34, darkBrick, rgb(54, 42, 38))
	Dress.plate(F, 4.6, "69")
end

-- 2) 강남8길 7-15: 적벽돌 3층 다세대 + 1층 회색 석재·빨간 처마띠 + 3층 은색 난간
Gangnam8North["강남8길 7-15"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local brick: Dress.Look = { color = rgb(154, 88, 72), family = "brick_red" }
	local baseStone: Dress.Look = { color = rgb(108, 102, 100), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(196, 62, 52), material = METAL }
	local silver: Dress.Look = { color = rgb(188, 192, 198), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.2, 0, b.D, baseStone)
	Dress.mass(F, "Body", -h, h, 3.2, TOP, 0, b.D, brick)
	Dress.box(F, "RedCornice", 0, 3.25, 0.16, b.W + 0.16, 0.28, 0.34, redBand)
	Dress.box(F, "LobbyDoor", -4.45, 1.2, 0.08, 1.55, 2.35, 0.05, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	for _, wu in { -1.6, 1.4, 4.3 } do
		Dress.window(F, wu, 1.7, 1.45, 0.95, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	end
	for _, lv in { 5.2, 8.3 } do
		for _, wu in { -3.8, -0.2, 3.6 } do
			Dress.window(F, wu, lv, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "Rail3FL", -2.8, 7.55, 0.16, 3.6, 0.82, 12, silver, false)
	weldedRail(F, "Rail3FR", 2.4, 7.55, 0.16, 3.6, 0.82, 12, silver, false)
	sideWins({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, brick, rgb(126, 68, 54))
	Dress.plate(F, -3.2, "7-15")
end

-- 3) 강남8길 7-13: 진회색 현무암 석재 3층 모던 주택 + 2층 검은 가로 난간 + 3층 청색 코너창
Gangnam8North["강남8길 7-13"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local slate: Dress.Look = { color = rgb(88, 92, 98), family = "slate_stone" }
	local darkMetal: Dress.Look = { color = rgb(40, 44, 50), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.5, 0, b.D, slate)
	Dress.mass(F, "Body", -h, h, 3.5, TOP, 0, b.D, slate)
	-- 좌측 유리 현관 + 캐노피 + 1층 대형 사각창
	Dress.box(F, "EntryDoor", -4.1, 1.3, 0.08, 2.0, 2.45, 0.05, {
		color = GLASS_DARK,
		reflect = 0.26,
	})
	Dress.box(F, "EntryCanopy", -4.1, 2.7, 0.34, 2.5, 0.14, 0.65, darkMetal)
	Dress.window(F, 1.2, 1.65, 4.2, 1.9, { frame = INK, glass = GLASS_DARK, cols = 3 })
	-- 2~3층 푸른 유리창 + 2층 검은 가로 난간(용접 1파트)
	Dress.window(F, -4.1, 5.4, 2.2, 2.1, { frame = INK, glass = rgb(54, 122, 186), cols = 2 })
	Dress.window(F, 1.2, 5.4, 4.2, 1.9, { frame = INK, glass = rgb(54, 122, 186), cols = 3 })
	weldedRail(F, "BalconyRail2F", 1.2, 4.42, 0.22, 4.4, 0.92, 4, darkMetal, true)
	Dress.window(F, -1.5, 8.6, 3.0, 1.6, { frame = INK, glass = rgb(54, 122, 186), cols = 2 })
	Dress.window(F, 3.4, 8.6, 2.2, 1.6, { frame = INK, glass = rgb(54, 122, 186), cols = 2 })
	sideWins({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, slate, INK)
	Dress.plate(F, -5.45, "7-13")
end

-- 4) 강남8길 7-9: 적벽돌 3층 다세대 + 1층 회색 석재·빨간 처마띠 + 3층 은색 난간
Gangnam8North["강남8길 7-9"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local brick: Dress.Look = { color = rgb(166, 102, 82), family = "brick_red" }
	local baseStone: Dress.Look = { color = rgb(112, 104, 100), family = "granite_panel" }
	local redBand: Dress.Look = { color = rgb(196, 62, 52), material = METAL }
	local silver: Dress.Look = { color = rgb(188, 192, 198), material = METAL }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.2, 0, b.D, baseStone)
	Dress.mass(F, "Body", -h, h, 3.2, TOP, 0, b.D, brick)
	Dress.box(F, "RedCornice", 0, 3.25, 0.16, b.W + 0.16, 0.28, 0.34, redBand)
	for _, wu in { -3.8, -0.5, 3.2 } do
		Dress.window(F, wu, 1.65, 1.7, 1.0, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	end
	for _, lv in { 5.2, 8.3 } do
		for _, wu in { -3.5, 0.0, 3.5 } do
			Dress.window(F, wu, lv, 2.1, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		end
	end
	weldedRail(F, "Rail3FL", -2.5, 7.55, 0.16, 3.4, 0.82, 11, silver, false)
	weldedRail(F, "Rail3FR", 2.5, 7.55, 0.16, 3.4, 0.82, 11, silver, false)
	sideWins({ L, R, B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, brick, rgb(128, 72, 56))
	Dress.plate(F, 5.4, "7-9")
end

-- 5) 강남8길 70: 좌측 회색 화강석·주황 포털 + 우측 적벽돌 3층(1층 고깃집, 북향 룸 doorAt=-2.8)
Gangnam8North["강남8길 70"] = function(model: Model)
	-- 북향 룸([-5.0,+5.0])에서 ShopPlan ShopSeat(±0.8m) 회피를 위해 doorAt=-2.8 배치
	local b, hasInt = openModel(model, { doorAt = -2.8 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or -2.8
	local stone: Dress.Look = { color = rgb(138, 142, 148), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(156, 94, 74), family = "brick_red" }
	local darkBase: Dress.Look = { color = rgb(54, 54, 58), family = "slate_stone" }
	local orangePortal: Dress.Look = { color = rgb(208, 66, 38), family = "metal_panel" }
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

	-- 좌측 주황 포털 파시아(상호 미판독 → 빈 주황 판) + 우측 1층 식당 유리창
	Dress.box(
		F,
		"OrangeCanopy",
		(-h + split) / 2,
		2.95,
		0.24,
		split + h + 0.1,
		0.68,
		0.36,
		orangePortal
	)
	shopGlass(F, -0.35, 4.55, 0.08, 2.48, 4, INK, rgb(56, 38, 42), hasInt, 0.06)
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -2.8, lv, 1.9, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 2.2, lv, 2.3, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, INK)
	Dress.plate(F, -0.75, "70")
end

-- 6) 강남8길 7-7 하늘닮은아이 어린이집: 1층 적벽돌 + 2~4층 진회색 도장 + 서측 청록 계단벽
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
	-- 서측면(L) 시그니처 청록색 계단탑 벽면
	Dress.wall(L, "TealTower", -L.width / 2, 0.8, 3.4, TOP, 0.08, teal)
	-- 1층 진입 캐노피 + '하늘닮은아이 어린이집' 간판(전화번호 제외) + 창·현관
	Dress.box(F, "EntryCanopy", -1.4, 3.18, 0.45, 7.6, 0.16, 0.85, darkMetal)
	Dress.sign(F, -3.2, 2.75, 0.24, 2.4, 0.48, rgb(42, 40, 38), {
		{
			text = "하늘닮은아이 어린이집",
			color = rgb(246, 224, 118),
			sy = 0.7,
			thick = 0.02,
		},
	})
	Dress.blade(F, -h + 0.1, 4.4, 0.48, 1.65, WHITE, {
		{
			text = "하늘닮은\n아이\n어린이집",
			color = rgb(36, 76, 138),
			sy = 0.78,
			thick = 0.02,
		},
	})
	Dress.box(F, "EntryDoor", 1.8, 1.25, 0.08, 1.35, 2.35, 0.05, {
		color = rgb(198, 200, 196),
		material = METAL,
	})
	-- 2~4층 넓은 흰 창
	for _, lv in { 5.2, 8.4, 11.4 } do
		Dress.window(F, -1.6, lv, 4.2, 1.55, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
		Dress.window(F, 3.6, lv, 2.0, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.2, 8.4, 11.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, darkStucco, INK)
	Dress.plate(F, -4.8, "7-7")
end

-- 7) 강남8길 7-5: 백색 드라이비트 2층 모던 단독주택 + 1층 검은 프레임 유리 선룸 + 경사 금속 지붕
Gangnam8North["강남8길 7-5"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local whiteDry: Dress.Look = { color = rgb(236, 236, 234), family = "dryvit" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local sunGlass: Dress.Look = { color = rgb(44, 62, 72), reflect = 0.28 }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, whiteDry)
	-- 좌측 높은 타워 매스 + 타워 금속 지붕 + 2단 경사 금속 지붕
	Dress.mass(F, "LeftTower", -h, -1.2, TOP, TOP + 1.4, 0, b.D * 0.72, whiteDry)
	Dress.box(
		F,
		"TowerCap",
		(-h - 1.2) / 2,
		TOP + 1.48,
		-b.D * 0.36,
		-1.2 + h + 0.36,
		0.16,
		b.D * 0.72 + 0.36,
		roofDark
	)
	Dress.pitched(F, b.W, b.D, TOP - 0.05, 1.35, 0.32, roofDark)
	Dress.gable(F, "GableF", TOP - 0.05, b.W, 1.35, 0.2, whiteDry)
	Dress.gable(B, "GableB", TOP - 0.05, b.W, 1.35, 0.2, whiteDry)
	-- 1층 전면 검은 프레임 유리 선룸(w=0.45m 컴팩트)
	Dress.box(F, "SunroomRoof", 0.2, 2.88, 0.3, 8.4, 0.16, 0.62, roofDark)
	Dress.box(F, "SunroomGlass", 0.2, 1.45, 0.26, 8.2, 2.7, 0.45, sunGlass, true)
	for i = 0, 4 do
		Dress.box(F, "SunPost", -3.9 + i * 2.05, 1.45, 0.5, 0.08, 2.75, 0.08, roofDark)
	end
	-- 2층 창 + 번호판 7-5
	Dress.window(F, -3.4, 5.5, 1.25, 1.55, { frame = INK, glass = GLASS_DARK, cols = 1 })
	Dress.window(F, 1.8, 5.1, 2.1, 1.25, { frame = INK, glass = GLASS_DARK, cols = 2 })
	sideWins({ L, R, B }, { 5.1 }, INK, GLASS_DARK)
	Dress.plate(F, -5.05, "7-5")
end

-- 8) 강남8길 7: 진회색 화강석 3층 + 거친 돌 코너 장식 + 1층 검은 기단·격자창
Gangnam8North["강남8길 7"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(108, 108, 112), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(66, 68, 72), family = "slate_stone" }
	local quoin: Dress.Look = { color = rgb(148, 144, 140), material = Enum.Material.Slate }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 남측면(R) 1층 격자창 + 2~3층 창 + 코너 거친 돌 장식
	for _, wu in { -3.2, 2.6 } do
		Dress.window(R, wu, 1.75, 1.65, 1.25, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	end
	for _, lv in { 5.4, 8.6 } do
		Dress.window(R, -3.2, lv, 1.8, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		Dress.window(R, 2.6, lv, 1.8, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, -1.8, lv, 2.2, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 2.4, lv, 2.2, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	-- 용접 코너 거친돌 장식(1파트)
	Dress.box(R, "CornerQuoinW", -R.width / 2 + 0.25, 7.0, 0.06, 0.45, 7.0, 0.1, quoin)
	Dress.box(F, "LobbyDoor", -3.8, 1.25, 0.08, 1.8, 2.35, 0.05, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	sideWins({ L, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, INK)
	Dress.plate(F, -4.9, "7")
end

-- 9) 강남8길 68 강남 떡 방앗간: 밝은 은회색 화강석 2층 + 세이지그린 유리 상가(북향 룸 doorAt=-2.6)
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

	-- 1층 강남 떡 방앗간 간판(전화번호 제외) + 세이지그린 유리 + 우측 대문
	shopGlass(F, -4.65, door - 0.95, 0.08, 2.48, 1, INK, rgb(78, 116, 98), hasInt, 0.06)
	shopGlass(F, -0.35, 2.75, 0.08, 2.48, 2, INK, rgb(78, 116, 98), hasInt, 0.06)
	Dress.sign(F, -1.1, 3.15, 0.24, 6.8, 0.92, rgb(242, 240, 244), {
		{ text = "강남 떡 방앗간", color = rgb(46, 44, 58), sy = 0.72, thick = 0.025 },
	})
	Dress.box(F, "YardGate", 3.9, 1.2, 0.18, 1.85, 2.3, 0.06, {
		color = rgb(44, 48, 54),
		material = METAL,
	})
	Dress.window(F, -2.5, 5.4, 2.1, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 1.8, 5.4, 2.1, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	sideWins({ L, R, B }, { 5.4 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, stone, rgb(124, 128, 132))
	Dress.plate(F, -0.95, "68")
end

-- 10) 강남8길 65: 은회색 알폴릭 패널 3층 + 시그니처 주황-적색 가로 띠 + 은색 안전난간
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
	-- 주황 가로 띠 3단(F + R 서측면 래핑)
	for _, bv in { 0.35, 3.6, 7.1 } do
		Dress.box(F, "OrangeBandF", 0, bv, 0.08, b.W + 0.08, 0.24, 0.14, orangeBand)
		Dress.box(R, "OrangeBandR", 0, bv, 0.08, b.D + 0.08, 0.24, 0.14, orangeBand)
	end
	for _, lv in { 1.9, 5.4, 8.6 } do
		Dress.window(F, -2.5, lv, 2.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 2.3, lv, 2.8, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		weldedRail(F, "WinRailL", -2.5, lv - 0.72, 0.16, 2.9, 0.65, 10, silverRail, false)
		weldedRail(F, "WinRailR", 2.3, lv - 0.72, 0.16, 2.9, 0.65, 10, silverRail, false)
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.42, silverPanel, rgb(212, 74, 42))
	Dress.plate(F, -4.9, "65")
end

-- 11) 강남8길 7-14: 분홍회색 화강석 3층 + 1층 흑색 화강석 부분필로티 주차 입구 + 우측 계단 로비
Gangnam8North["강남8길 7-14"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0, 0, -1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local roseStone: Dress.Look = { color = rgb(158, 146, 144), family = "granite_panel" }
	local darkGranite: Dress.Look = { color = rgb(52, 48, 50), family = "slate_stone" }
	local roughFrieze: Dress.Look = { color = rgb(166, 152, 146), material = Enum.Material.Slate }

	-- 1층 좌·중 개방 주차(부분 필로티) + 우측 계단 코어 + 후면 코어
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 3.6, b.D, darkGranite)
	Dress.mass(F, "LobbyCore", 2.8, h, 0, 3.4, 0, b.D - 3.6, darkGranite)
	Dress.box(F, "PilotiPierL", -h + 0.45, 1.7, -0.45, 0.85, 3.4, 0.85, darkGranite, true)
	Dress.box(F, "PilotiPad", -1.9, 0.04, -(b.D - 3.6) / 2, 8.8, 0.08, b.D - 3.6, {
		color = rgb(146, 144, 140),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, roseStone)
	-- 거친 석재 1층 상인방 띠 + 우측 유리 로비·계단창
	Dress.box(F, "StoneLintel", -1.8, 3.2, 0.12, 9.4, 0.9, 0.22, roughFrieze)
	Dress.box(F, "LobbyDoor", 4.75, 1.25, 0.08, 2.2, 2.38, 0.05, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -2.2, lv, 2.5, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 4.75, lv, 2.2, 2.1, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, roseStone, INK)
	Dress.plate(F, 3.15, "7-14")
end

-- 12) 강남8길 47-18 가인빌: 은회색 화강석 3층 + 중앙 주황 계단실 프레임 + 1층 검은 화강석·복지센터
Gangnam8North["강남8길 47-18"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(184, 188, 192), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 46, 52), family = "tile_dark" }
	local orangeAcc: Dress.Look = { color = rgb(204, 78, 42), family = "metal_panel" }

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, darkBase)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 중앙 시그니처 주황 계단실 포털 + '가인빌' 명판 + 청색 계단창
	local cu = 0.5
	Dress.box(F, "OrangePortal", cu, 5.3, 0.14, 3.4, 10.5, 0.24, orangeAcc)
	Dress.box(F, "GainDoor", cu, 1.28, 0.28, 2.4, 2.45, 0.04, {
		color = GLASS_DARK,
		reflect = 0.22,
	})
	Dress.sign(F, cu, 3.05, 0.3, 2.2, 0.54, rgb(44, 44, 48), {
		{ text = "가 인 빌", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.window(F, cu, 5.8, 2.55, 2.6, {
		frame = INK,
		glass = rgb(52, 118, 168),
		cols = 2,
		rows = 2,
		w = 0.22,
	})
	Dress.window(F, cu, 9.0, 2.55, 2.1, {
		frame = INK,
		glass = rgb(52, 118, 168),
		cols = 2,
		w = 0.22,
	})
	-- 좌측 복지센터 파랑/노랑 안내판(전화번호 제외) + 북측(L) 노랑 간판
	Dress.sign(F, -3.5, 1.5, 0.12, 2.4, 1.45, rgb(236, 206, 56), {
		{
			text = "강남재가복지센터\n슬기로운재가복지센터",
			color = rgb(24, 52, 124),
			sy = 0.62,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(L, 2.6, 2.8, 0.16, 4.2, 1.15, rgb(236, 206, 56), {
		{
			text = "강남 재가 복지 센터",
			color = rgb(24, 52, 124),
			sy = 0.68,
			thick = 0.025,
		},
	})
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -4.6, lv, 2.5, 1.5, { frame = INK, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 5.2, lv, 2.2, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, stone, INK)
	Dress.plate(F, -1.5, "47-18")
end

-- 13) 강남8길 66 정원 식육식당: 분홍회색 화강석 3층 + 녹색 기와 차양(북향 룸 doorAt=-2.45)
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

	-- 1층 정원 식육식당 + 녹색 기와 차양 + 우측 돌출 간판(전화번호 제외)
	shopGlass(F, -4.25, door - 0.95, 0.08, 2.48, 1, INK, rgb(56, 42, 42), hasInt, 0.06)
	shopGlass(F, door + 0.95, 2.65, 0.08, 2.48, 2, INK, rgb(56, 42, 42), hasInt, 0.06)
	Dress.sign(F, -0.8, 2.72, 0.22, 6.8, 0.44, rgb(124, 34, 42), {
		{
			text = "정원 식육식당  ·  어서오십시오  ·  단체환영",
			color = WHITE,
			sy = 0.64,
		},
	})
	local eave = Dress.box(F, "GreenTileEave", -0.8, 3.28, 0.34, 7.2, 0.22, 0.62, tileGreen)
	eave.CFrame *= CFrame.Angles(0.32, 0, 0)
	Dress.blade(F, 3.9, 5.4, 0.5, 2.1, rgb(104, 34, 46), {
		{ text = "정원\n식육\n식당", color = WHITE, sy = 0.8, thick = 0.02 },
	})
	Dress.awning(F, 3.9, 2.55, 1.8, 0.55, 0.22, rgb(42, 86, 68))
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -1.5, lv, 2.1, 1.35, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 1.6, lv, 1.25, 1.0, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, roseStone, INK)
	Dress.plate(F, 3.15, "66")
end

-- 14) 강남8길 47-17 해밀촌: 회색 화강석 3층 + 1층 적벽돌·연노랑 테두리 + 동측(L) 개방 주차장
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

	-- 1층 서반 통몸통 + 동측(L) 개방 주차장(부분 필로티)
	Dress.mass(F, "GroundCoreW", -0.5, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "GarageWallN", -h, -0.5, 0, 3.4, 0, 1.2, brick)
	Dress.mass(F, "GarageWallS", -h, -0.5, 0, 3.4, b.D - 1.4, b.D, brick)
	Dress.box(F, "GaragePad", (-h - 0.5) / 2, 0.04, -b.D / 2, h - 0.5, 0.08, b.D - 2.6, {
		color = rgb(62, 124, 92),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 북측면(F): 1층 상단 연노랑 띠 + 세로 적벽돌 포인트 기둥
	Dress.box(F, "YellowBandF", 0, 3.45, 0.1, b.W + 0.1, 0.36, 0.18, creamYel)
	Dress.box(F, "BrickColumn", -1.4, 6.9, 0.08, 3.2, 6.9, 0.14, brick)
	Dress.box(F, "YellowTrimL", -3.15, 6.9, 0.1, 0.28, 6.9, 0.16, creamYel)
	Dress.box(F, "YellowTrimR", 0.35, 6.9, 0.1, 0.28, 6.9, 0.16, creamYel)
	-- 동측면(L): '해밀촌' 연노랑 주차장 상인방 + 번호판 47-17(북측 벽돌 기둥 u=6.25)
	Dress.box(L, "YellowLintelL", 0, 3.3, 0.12, L.width + 0.1, 0.52, 0.22, creamYel)
	Dress.sign(L, 2.2, 3.3, 0.25, 2.2, 0.42, nil, {
		{ text = "해 밀 촌", color = rgb(198, 174, 82), sy = 0.78, stroke = INK, thick = 0.02 },
	}, { lit = false })
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -4.6, lv, 2.0, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, -1.4, lv, 2.1, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 3.8, lv, 2.0, 1.5, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(L, -2.5, lv, 1.9, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(L, 2.5, lv, 1.9, 1.4, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, stone, INK)
	Dress.plate(L, 6.25, "47-17")
end

-- 15) 강남8길 7-4 하이-엠솔루션: 진회색 화강석 3층 + 1층 검은 화강석·자홍 띠 통유리(북향 룸 doorAt=3.2)
Gangnam8North["강남8길 7-4"] = function(model: Model)
	-- 북향 룸([-4.8,+7.2])에서 ShopPlan ShopSeat(±0.8m) 회피 및 룸 내부 배치를 위해 doorAt=3.2
	local b, hasInt = openModel(model, { doorAt = 3.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 3.2
	local stone: Dress.Look = { color = rgb(124, 124, 128), family = "granite_panel" }
	local blackBase: Dress.Look = { color = rgb(38, 38, 42), family = "tile_dark" }
	local magenta = rgb(176, 38, 92)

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

	-- 1층 통유리 + 자홍색 '하이-엠솔루션' 띠(F + R 코너 래핑)
	shopGlass(F, -4.5, door - 0.95, 0.08, 2.55, 3, rgb(146, 150, 154), GLASS_DARK, hasInt, 0.06)
	shopGlass(F, door + 0.95, 6.55, 0.08, 2.55, 2, rgb(146, 150, 154), GLASS_DARK, hasInt, 0.06)
	Dress.sign(F, -1.1, 1.32, 0.14, 6.4, 0.24, magenta, {
		{ text = "하이-엠솔루션  ·  하이-엠솔루션", color = WHITE, sy = 0.72 },
	}, { lit = false })
	shopGlass(R, -4.8, 4.2, 0.08, 2.55, 4, rgb(146, 150, 154), GLASS_DARK, false, 0.14)
	Dress.sign(R, -0.3, 1.32, 0.2, 8.6, 0.24, magenta, {
		{ text = "하이-엠솔루션   ·   하이-엠솔루션", color = WHITE, sy = 0.72 },
	}, { lit = false })

	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -3.5, lv, 2.4, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 2.5, lv, 2.4, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(R, 0.8, lv, 3.0, 1.55, { frame = INK, glass = rgb(54, 124, 184), cols = 2 })
	end
	sideWins({ L, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.38, stone, INK)
	Dress.plate(F, -5.8, "7-4")
end

-- 16) 강남8길 64: 베이지 벽돌 2층 단독주택 + 아치형 대문 포털 + 유리블록 계단창 + 기와 처마
Gangnam8North["강남8길 64"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-1, 0, 0) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.4
	local beigeBrick: Dress.Look = { color = rgb(186, 166, 134), family = "brick_beige" }
	local tileRoof: Dress.Look = { color = rgb(74, 72, 70), material = Enum.Material.Slate }
	local gateSilver: Dress.Look = { color = rgb(162, 168, 174), material = METAL }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, beigeBrick)
	-- 좌측 세로 유리블록 계단창
	Dress.window(F, -3.3, 4.4, 1.15, 5.2, {
		frame = WHITE,
		glass = rgb(184, 198, 204),
		cols = 2,
		rows = 6,
	})
	-- 중앙 아치형 벽돌 대문 포털 + 철제 대문
	Dress.box(F, "GatePortal", 0.5, 2.85, 0.18, 4.4, 0.65, 0.36, beigeBrick, true)
	Dress.box(F, "SteelGate", 0.5, 1.25, 0.22, 3.6, 2.4, 0.08, gateSilver, true)
	-- 우측 녹색 반투명 차고 캐노피 + 2층 창 + 기와 파라펫
	Dress.box(F, "CarportArch", 4.1, 2.75, 0.2, 2.2, 0.32, 0.42, {
		color = rgb(62, 132, 118),
		material = METAL,
	})
	Dress.window(F, 0.6, 5.4, 2.4, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "TileCoping", 0.6, TOP + 0.18, 0.12, 6.2, 0.28, 0.36, tileRoof)
	sideWins({ L, R, B }, { 5.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.32, beigeBrick, rgb(74, 72, 70))
	Dress.plate(F, 2.85, "64")
end

-- 17) 강남8길 59 백두동물병원 · cconno: 회색 화강석 3층 + 우측 청색 유리 계단탑(북향 룸 doorAt=-3.2)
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
	local darkBase: Dress.Look = { color = rgb(64, 66, 70), family = "slate_stone" }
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

	-- 좌측 백두동물병원 + 중앙 cconno + 우측 청색 유리 계단탑·주황 입구(전화번호 제외)
	shopGlass(F, -5.3, door - 0.95, 0.08, 2.48, 1, INK, GLASS_DARK, hasInt, 0.06)
	shopGlass(F, door + 0.95, -0.5, 0.08, 2.48, 2, INK, GLASS_DARK, hasInt, 0.06)
	Dress.awning(F, -2.9, 2.55, 4.7, 0.65, 0.24, crimson)
	Dress.sign(F, -2.9, 3.12, 0.24, 4.9, 0.84, rgb(64, 66, 70), {
		{
			text = "백두동물병원",
			color = rgb(138, 42, 48),
			sy = 0.72,
			stroke = WHITE,
			thick = 0.025,
		},
	})
	shopGlass(F, 0.1, 3.55, 0.08, 2.48, 2, WHITE, rgb(86, 88, 92), hasInt, 0.06)
	Dress.awning(F, 1.82, 2.55, 3.4, 0.6, 0.22, crimson)
	Dress.sign(F, 1.82, 3.12, 0.24, 3.7, 0.84, rgb(212, 212, 218), {
		{ text = "cconno", color = rgb(62, 64, 72), sy = 0.62, thick = 0.02 },
	})
	-- 우측 계단실 청색 유리 커튼월 + 주황 입구 차양
	Dress.box(F, "TowerCanopy", 5.2, 2.82, 0.26, 2.3, 0.45, 0.45, {
		color = rgb(214, 76, 36),
		material = METAL,
	})
	Dress.box(F, "TowerDoor", 5.2, 1.25, 0.18, 1.9, 2.35, 0.04, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.window(F, 5.2, 7.0, 2.1, 6.4, {
		frame = INK,
		glass = rgb(44, 108, 166),
		cols = 2,
		rows = 4,
	})
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, -3.2, lv, 2.2, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
		Dress.window(F, 1.6, lv, 2.0, 1.2, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	end
	weldedRail(F, "Balcony2F", -3.2, 4.65, 0.16, 2.35, 0.72, 9, {
		color = rgb(192, 196, 202),
		material = METAL,
	}, false)
	sideWins({ L, R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.4, stone, INK)
	Dress.plate(F, -0.2, "59")
end

-- 18) 강남8길 47-14 Story Flower: 밝은 회색 화강석 2층 + 검은 1층 파시아 + 청록 어닝(북향 룸 doorAt=-2.6)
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
	local blackFascia: Dress.Look = { color = rgb(30, 32, 36), family = "tile_dark" }
	local tealAwning = rgb(24, 146, 164)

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

	-- Story Flower 간판·청록 어닝·빨간 소형 세로 간판(전화번호 제외)
	shopGlass(F, -4.65, door - 0.95, 0.08, 2.48, 1, INK, rgb(44, 52, 48), hasInt, 0.06)
	shopGlass(F, door + 0.95, 4.65, 0.08, 2.48, 3, INK, rgb(44, 52, 48), hasInt, 0.06)
	Dress.awning(F, 0.7, 2.55, 7.6, 0.75, 0.26, tealAwning)
	Dress.sign(F, 0.5, 3.05, 0.24, 6.8, 0.74, rgb(30, 32, 36), {
		{
			text = '<font color="#D8464E">이야기가 있는 꽃</font>  Story Flower',
			color = WHITE,
			sy = 0.68,
			thick = 0.025,
		},
	})
	Dress.blade(F, -3.55, 3.25, 0.42, 0.82, rgb(188, 38, 46), {
		{ text = "이야기가\n있는 꽃", color = WHITE, sy = 0.72, thick = 0.02 },
	})
	Dress.window(F, -3.2, 5.4, 2.0, 1.4, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.window(F, 2.6, 5.4, 3.2, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	sideWins({ L, R, B }, { 5.4 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, stone, INK)
	Dress.plate(F, -5.05, "47-14")
end

-- 19) 강남8길 13 맑은누리: 연아이보리 화강석 3층 + 1층 흑색 화강석 필로티 + 양측 청색 유리 계단탑
Gangnam8North["강남8길 13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(212, 206, 202), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(42, 42, 46), family = "tile_dark" }
	local brickIn: Dress.Look = { color = rgb(118, 72, 58), family = "brick_red" }

	-- 1층 필로티(좌측 유리 현관 + 중앙~우측 개방 주차장)
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D / 2, b.W - 0.1, 0.08, b.D - 0.1, {
		color = rgb(164, 162, 158),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 2.6, b.D, brickIn)
	Dress.mass(F, "LobbyCore", -h, -2.55, 0, 3.4, 0.04, b.D - 2.6, blackGranite)
	Dress.box(F, "LobbyDoor", -4.05, 1.25, 0.01, 2.2, 2.38, 0.05, {
		color = GLASS_DARK,
		reflect = 0.24,
	})
	Dress.box(F, "PilotiPierR", h - 0.4, 1.7, -0.4, 0.65, 3.4, 0.7, blackGranite, true)
	Dress.box(F, "PilotiPierMid", h - 0.4, 1.7, -b.D * 0.5, 0.55, 3.4, 0.55, blackGranite, true)
	Dress.box(F, "PilotiFascia", 0, 3.08, 0.1, b.W + 0.1, 0.72, 0.22, blackGranite)
	Dress.sign(F, 1.2, 3.1, 0.23, 1.85, 0.44, rgb(138, 128, 122), {
		{ text = "맑은누리", color = INK, sy = 0.74, thick = 0.02 },
	}, { lit = false })

	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	-- 양측 청색 유리 커튼월 타워 + 중앙 창
	Dress.window(F, -4.1, 6.9, 2.3, 6.2, {
		frame = INK,
		glass = rgb(54, 114, 166),
		cols = 2,
		rows = 4,
	})
	Dress.window(F, 4.4, 6.9, 1.7, 6.2, {
		frame = INK,
		glass = rgb(54, 114, 166),
		cols = 1,
		rows = 4,
	})
	for _, lv in { 5.4, 8.6 } do
		Dress.window(F, 0.2, lv, 2.4, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	end
	sideWins({ L, R, B }, { 5.4, 8.6 }, INK, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.36, stone, INK)
	Dress.plate(F, -2.72, "13")
end

-- 20) 강남8길 47-13: 밝은 회색 2층 상가창고 + 파란 테두리 대형 철제 차양 + 2층 전면 흰 띠창
Gangnam8North["강남8길 47-13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 7.0
	local concrete: Dress.Look = { color = rgb(186, 186, 182), family = "painted_concrete" }
	local blueSteel: Dress.Look = { color = rgb(36, 108, 174), material = METAL }
	local tileEave: Dress.Look = { color = rgb(104, 48, 44), material = Enum.Material.Slate }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, concrete)
	-- 1층 중앙 유리 출입구 + 우측 창고문 + 파란 테두리 전폭 차양(기둥 2개, 컴팩트 1.2m 돌출)
	Dress.box(F, "CenterDoor", -0.6, 1.25, 0.08, 2.2, 2.38, 0.05, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	Dress.box(F, "CargoDoor", 3.6, 1.25, 0.08, 2.6, 2.38, 0.06, {
		color = rgb(212, 208, 198),
		material = METAL,
	})
	Dress.box(F, "BlueCanopy", 0, 3.62, 0.62, b.W - 0.3, 0.26, 1.24, blueSteel)
	for _, pu in { -5.4, 5.4 } do
		Dress.box(F, "CanopyPost", pu, 1.8, 1.16, 0.12, 3.6, 0.12, {
			color = rgb(124, 128, 134),
			material = METAL,
		}, true)
	end
	-- 2층 전폭 흰 띠창 + 상단 붉은 기와 처마띠
	Dress.window(F, 0, 5.15, b.W - 1.2, 1.65, { frame = WHITE, glass = GLASS_BLUE, cols = 6 })
	Dress.box(F, "TopTileStrip", 0, TOP - 0.12, 0.16, b.W + 0.16, 0.34, 0.3, tileEave)
	sideWins({ L, R, B }, { 5.15 }, WHITE, GLASS_BLUE)
	Dress.parapet(b, TOP, 0.3, concrete, rgb(104, 48, 44))
	Dress.plate(F, -6.5, "47-13")
end

-- 21) 강남8길 60: 녹색 세로 패널 단층 편의점 + 주황·녹색·적색 줄무늬 파시아(상표 로고 제외, 북향 룸 doorAt=-2.5)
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

	-- 1층 편의점 창 + 3색 줄무늬 파시아(상표 로고 없이 깔끔한 '24시 편의점' 표기)
	shopGlass(F, -4.65, door - 0.95, 0.65, 2.35, 1, WHITE, GLASS_BLUE, hasInt, 0.06)
	shopGlass(F, door + 0.95, 4.55, 0.65, 2.35, 2, WHITE, GLASS_BLUE, hasInt, 0.06)
	Dress.box(F, "FasciaWhite", 0, 3.35, 0.22, b.W + 0.18, 1.05, 0.3, { color = WHITE })
	Dress.box(
		F,
		"StripeOrange",
		0,
		3.72,
		0.38,
		b.W + 0.18,
		0.18,
		0.03,
		{ color = rgb(228, 118, 36) }
	)
	Dress.box(F, "StripeGreen", 0, 3.35, 0.38, b.W + 0.18, 0.26, 0.03, { color = rgb(24, 128, 72) })
	Dress.box(F, "StripeRed", 0, 2.98, 0.38, b.W + 0.18, 0.18, 0.03, { color = rgb(206, 36, 44) })
	Dress.sign(F, -0.6, 3.35, 0.42, 2.6, 0.72, WHITE, {
		{ text = "24시 편의점", color = rgb(24, 112, 66), sy = 0.68, thick = 0.025 },
	})
	Dress.parapet(b, TOP, 0.24, { color = WHITE }, rgb(44, 48, 52))
	Dress.plate(F, -4.95, "60")
end

return Gangnam8North
