--!strict
-- 강남11길 전체 14동 (5·7·13·15·18·22·30·32·36·38·42·46·48·50번지, BACKLOG B7 Batch 7 후반).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   북·동 구간(5·7·13·15·18): aJTu22up66MUCLn3NefU0w, frHqQyQJG45_1ISUx2Zn0w, m918YaLOUFuy2RdC68Jn-w,
--     5bNBb8zO_iBOMYN-00G9lw, YAf0uF2Ib4BeQj537pGt8Q, jxPQSJx5kN6t-rsiHqA2cg, _Wmdu5uOOJSA8g1BxocVEQ.
--   남동 코너·남동 열(22·30·32·36): V9jEfT_m7RFjB4bScDbYKg, 01dXXIvIcAIgQf6qdhh_lg, LpZFs18T4ygVwwycRkupxQ,
--     AoMerj3OH4uLMp2u3zmI-Q, _f2YphcCV8mLPIuzYozo0Q, 1WUfCPGyCDXnbePwbw3ewQ, Z5ZOJ3bOtCRmZ5_p5PUOqw.
--   남서 열·서측 코너(38·42·46·48·50): 5c4ogecPGObaiGdPt5H3Xg, zCMYSaBVpJMA-n3L3pUUeQ,
--     RtRILCg2My3OdfQj0R7_lQ, g6c17gPbHrc8cft-r_nN2Q, z8e_gUg62uHSMtgKo06DoQ, OiLsUHfJzNGKPgad-cfnhg,
--     NmWmnAfreM9G8d7lYeuU0A, Hd70A3Mk3nJYwhUcIINsQA.
-- 전화번호·인물·차량번호·URL·제3자 로고는 옮기지 않는다(HANDOVER §3).
-- PBR MaterialVariant + Dress.weld 로 파트 예산을 절감하고, 옥상·마당 난간은 RoofRail/PorchRail/TerraceRail/LotFence 로 명명한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local GLASS_BLUE = rgb(58, 104, 138)
local GLASS_DARK = rgb(44, 56, 64)
local GLASS_WARM = rgb(72, 62, 54)
local RED_MAIL = rgb(194, 46, 42)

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

-- 용접 X자 격자·대문 난간(1파트 Union, 첫 조각은 축정렬로 회전 오차 방지)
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
	local wz = wOff or 0.08
	if transparent then
		Dress.pane(f, mid, cy, w, ch, tint, 0.44)
	else
		Dress.box(f, "ShopGlass", mid, cy, wz, w, ch, 0.03, { color = tint, reflect = 0.16 })
	end
	local flook: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "Mullion", u0 + w * i / cols, cy, wz + 0.03, 0.055, ch, 0.06, flook)
	end
	Dress.box(f, "MullionH", mid, v1 - 0.03, wz + 0.03, w, 0.055, 0.06, flook)
end

-- 지정 u 위치에 박공 삼각벽 배치(비대칭 박공 지붕용)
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
	for _, s in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Anchored = true
		w.CanTouch = false
		w.Size = V(t, rise, su / 2) * SPM
		w.CFrame = f.cf
			* CFrame.new(V(u + s * su / 4, v + rise / 2, -d - t / 2) * SPM)
			* CFrame.Angles(0, -s * math.pi / 2, 0)
		w.Color = look.color
		w.Material = look.material or Enum.Material.WoodPlanks
		w.Parent = f.parent
	end
end

-- 측면·후면 간결 단창(경계 여백 확보 및 파트 예산 절감)
local function sideWins(faces: { Dress.Face }, levels: { number }, frame: Color3, glass: Color3)
	for _, f in faces do
		for _, lv in levels do
			for _, k in { -0.24, 0.24 } do
				Dress.window(f, f.width * k, lv, 1.35, 1.15, {
					frame = frame,
					glass = glass,
					cols = 1,
				})
			end
		end
	end
end

-- 1) 강남11길 5: 베이지 적벽돌 2층 단독주택 + 아치 현관 + 우측 차고·은색 옥상 테라스 난간 + 흰 철제 대문
-- 근거: frHqQyQJG45_1ISUx2Zn0w(20°), aJTu22up66MUCLn3NefU0w(22°)
Gangnam11["강남11길 5"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.37, 0, 0.93) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local brick: Dress.Look = { color = rgb(186, 152, 126), family = "brick_beige" }
	local stucco: Dress.Look = { color = rgb(224, 214, 198), family = "dryvit" }
	local trimStone: Dress.Look = { color = rgb(198, 194, 186), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(62, 56, 52), material = METAL }
	local silver: Dress.Look = { color = rgb(206, 210, 214), material = METAL }

	-- 좌측 본채 1~2층 + 우측 차고/선룸 2층 매스
	Dress.mass(F, "Body1F", -h, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "UpperLeft", -h, 0.3, 3.4, 6.2, 1.4, b.D, stucco)
	Dress.mass(F, "UpperSunroom", 0.3, 5.2, 3.4, 5.8, 0.8, b.D, brick)
	-- 좌측 2층 지붕 처마 + 박공
	Dress.box(
		F,
		"RoofCapL",
		(-h + 0.3) / 2,
		6.32,
		-(1.4 + b.D) / 2,
		h + 0.5,
		0.2,
		b.D - 0.9,
		roofDark,
		true
	)
	Dress.box(F, "SunroomBand", 2.75, 5.9, -0.7, 5.1, 0.24, 0.36, trimStone)
	-- 좌측 1층 아치형 현관 포털 + 창
	Dress.box(F, "ArchPierL", -3.0, 1.55, 0.14, 0.42, 2.9, 0.28, brick)
	Dress.box(F, "ArchPierR", -0.9, 1.55, 0.14, 0.42, 2.9, 0.28, brick)
	Dress.box(F, "ArchHeader", -1.95, 3.15, 0.14, 2.55, 0.52, 0.28, brick)
	Dress.box(F, "EntryDoor", -1.95, 1.32, 0.06, 1.35, 2.3, 0.05, {
		color = GLASS_DARK,
		reflect = 0.2,
	})
	Dress.window(F, -4.6, 1.72, 1.55, 1.3, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(
		F,
		-3.1,
		4.8,
		2.1,
		1.15,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -1.38 }
	)
	-- 우측 차고 셔터 + 2층 대형 선룸 유리 + 상하 은색 스테인리스 난간(RoofRail/TerraceRail)
	Dress.box(F, "GarageShutter", 3.45, 1.35, 0.08, 4.1, 2.35, 0.08, {
		color = rgb(186, 184, 180),
		family = "metal_panel",
	})
	Dress.window(
		F,
		2.6,
		4.65,
		3.8,
		1.75,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 3, w = -0.78 }
	)
	weldedRail(F, "RoofRailSun", 2.7, 6.02, -0.72, 4.6, 0.85, 13, silver, false)
	weldedRail(F, "TerraceRail2F", 3.4, 3.46, 0.28, 4.5, 0.88, 13, silver, false)
	-- 전면 벽돌 담장·대문 기둥 + 차고 상부 벽돌 테라스 슬래브 + 흰 철제 양개 대문(w <= 0.46m)
	Dress.box(F, "YardWallL", -4.0, 1.0, 0.34, 4.2, 2.0, 0.18, brick, true)
	Dress.box(F, "GatePierL", -1.78, 1.29, 0.34, 0.34, 2.58, 0.24, brick, true)
	Dress.box(F, "GatePierR", 1.08, 1.73, 0.22, 0.34, 3.46, 0.44, brick, true)
	Dress.box(F, "GaragePierR", 5.95, 1.73, 0.22, 0.44, 3.46, 0.44, brick, true)
	Dress.box(F, "GateHeader", -0.35, 2.42, 0.34, 3.1, 0.34, 0.22, brick)
	weldedLattice(F, "LotFenceGate", -0.35, 0.06, 0.35, 2.6, 2.15, 3, {
		color = WHITE,
		material = METAL,
	}, true)
	Dress.box(F, "YardWallR", 3.5, 2.98, 0.22, 4.8, 0.96, 0.44, brick, true)
	sideWins({ L, B }, { 1.7, 4.8 }, WHITE, GLASS_BLUE)
	sideWins({ R }, { 1.7 }, WHITE, GLASS_BLUE)
	Dress.sign(F, -1.78, 1.9, 0.48, 0.3, 0.3, rgb(28, 58, 104), {
		{ text = "5", color = WHITE },
	}, { lit = false })
end

-- 2) 강남11길 7: 붉은 적벽돌 2층 단독주택 + 좌측 흰 곡면 발코니 띠·검은 난간 + 우측 마름모 벽돌 장식
-- 근거: m918YaLOUFuy2RdC68Jn-w(20°), frHqQyQJG45_1ISUx2Zn0w(20°)
Gangnam11["강남11길 7"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(-0.35, 0, 0.94) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.5
	local brick: Dress.Look = { color = rgb(174, 108, 92), family = "brick_red" }
	local diamond: Dress.Look = { color = rgb(62, 50, 46), family = "slate_stone" }
	local bandW: Dress.Look = { color = rgb(236, 236, 232), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(40, 46, 48), material = METAL }
	local gateDark: Dress.Look = { color = rgb(46, 50, 56), material = METAL }
	local railGold: Dress.Look = { color = rgb(196, 178, 128), material = METAL }
	local plinth: Dress.Look = { color = rgb(156, 156, 152), family = "painted_concrete" }

	Dress.mass(F, "HouseMass", -h, h, 0, TOP, 0, b.D, brick)
	-- 깊은 암회색 처마 지붕 + 우측 상단 3연 마름모 벽돌 포인트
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
	for _, du in { 1.8, 3.4, 5.0 } do
		local dm = Dress.box(F, "BrickDiamond", du, 5.2, 0.04, 0.44, 0.44, 0.06, diamond)
		dm.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	end
	-- 좌측 2층 시그니처 흰 발코니 띠 + 검은 철제 난간(PorchRail)
	Dress.box(F, "BalconySlab", -2.9, 3.62, 0.24, 5.4, 0.36, 0.52, bandW)
	Dress.box(F, "BalconySoffit", -2.9, 5.9, 0.22, 5.6, 0.22, 0.48, roofDark)
	weldedRail(F, "PorchRail2F", -2.9, 3.8, 0.42, 5.1, 0.98, 15, gateDark, false)
	-- 1층 창·현관 + 우측 대형 3연 거실창
	Dress.window(F, -3.5, 1.95, 2.2, 1.2, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.box(F, "EntryDoor", -0.6, 1.45, 0.06, 1.25, 2.25, 0.05, {
		color = rgb(186, 184, 180),
		material = METAL,
	})
	Dress.window(F, 3.4, 2.1, 4.1, 2.1, { frame = WHITE, glass = GLASS_BLUE, cols = 3 })
	-- 전면 콘크리트 기단 + 적벽돌 담장 + 금빛 철제 펜스 + 좌측 차량 대문(w <= 0.42m)
	Dress.box(F, "PlinthWall", 1.2, 0.38, 0.36, 10.6, 0.76, 0.2, plinth, true)
	Dress.box(F, "BrickWallLow", 1.2, 1.1, 0.36, 10.6, 0.68, 0.18, brick, true)
	for _, pu in { -3.9, 1.0, 6.2 } do
		Dress.box(F, "WallPier", pu, 1.18, 0.36, 0.52, 2.15, 0.24, brick, true)
	end
	weldedRail(F, "LotFenceL", -1.45, 1.44, 0.36, 4.3, 0.62, 12, railGold, false)
	weldedRail(F, "LotFenceR", 3.6, 1.44, 0.36, 4.6, 0.62, 13, railGold, false)
	Dress.box(F, "DriveGate", -5.4, 1.12, 0.34, 2.3, 2.05, 0.08, gateDark, true)
	sideWins({ L, R, B }, { 1.9, 4.9 }, WHITE, GLASS_BLUE)
	Dress.plate(F, -3.9, "7")
end

-- 3) 강남11길 13: 적벽돌 단차 2층 주택 + 흰 수평 슬래브 띠 + 1층 진녹색 어닝·좌측 현관
-- 주의: R(SSE) 은 강남11길 15 와 0.22m 간극이므로 R 면 돌출 0.06m 이하 유지.
-- 근거: 5bNBb8zO_iBOMYN-00G9lw(52°), YAf0uF2Ib4BeQj537pGt8Q(60°)
Gangnam11["강남11길 13"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, B = b.front, b.left, b.back
	local h = b.W / 2
	local brick: Dress.Look = { color = rgb(156, 92, 78), family = "brick_red" }
	local slabW: Dress.Look = { color = rgb(230, 228, 224), family = "painted_concrete" }
	local greenAwning = rgb(26, 110, 82)
	local darkDoor: Dress.Look = { color = rgb(36, 56, 48), material = METAL }

	-- 1층 전폭 적벽돌 + 2층 중앙·좌측 단차 볼륨(실물 계단식 옥상 실루엣)
	Dress.mass(F, "Body1F", -h, h, 0, 3.6, 0, b.D, brick)
	Dress.mass(F, "Upper2F", -4.4, 3.8, 3.6, 5.7, 1.2, b.D - 0.6, brick)
	Dress.mass(F, "StairCap", -4.4, 0.8, 5.7, 6.5, 2.2, b.D - 2.0, brick)
	-- 흰 수평 슬래브 띠(1층 처마·2층 처마·상부 캡; R 면은 15 와 초근접하므로 R 측 돌출 0m)
	Dress.box(F, "SlabBand1", -0.02, 3.18, 0.08, b.W - 0.04, 0.28, 0.16, slabW)
	Dress.box(F, "SlabBand2", -0.3, 5.18, -1.14, 8.26, 0.24, 0.14, slabW)
	Dress.box(F, "SlabBand3", -1.8, 6.42, -2.14, 5.26, 0.18, 0.14, slabW)
	-- 1층 전면 진녹색 긴 어닝(w <= 0.45m) + 우측 대형 거실창 + 좌측 현관문·소형 격자창
	Dress.awning(F, 1.1, 2.75, 8.2, 0.44, 0.22, greenAwning)
	Dress.window(F, 2.1, 1.65, 4.1, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 3 })
	Dress.window(F, -3.2, 1.75, 0.62, 1.05, { frame = INK, glass = GLASS_DARK, cols = 1 })
	Dress.box(F, "EntryRecess", -4.65, 1.38, 0.04, 1.35, 2.4, 0.06, darkDoor)
	Dress.box(F, "EntryStep", -4.65, 0.14, 0.24, 1.6, 0.28, 0.44, slabW)
	-- 1층 측면·후면 창 (R 면은 15 와 초근접하므로 외측 돌출 0m, 2층은 내측 셋백이므로 1층만 배치)
	sideWins({ L, B }, { 1.7 }, WHITE, GLASS_BLUE)
	local capLook: Dress.Look = { color = rgb(126, 74, 62), material = METAL }
	for _, pf in { F, B, L, b.right } do
		local long = if pf == F or pf == B then pf.width - 0.04 else pf.width - 0.4
		Dress.box(pf, "Parapet", 0, 3.76, -0.1, long, 0.32, 0.2, brick, true)
		Dress.box(pf, "Coping", 0, 3.96, -0.1, long, 0.08, 0.2, capLook)
	end
	Dress.plate(F, -5.3, "13")
end

-- 4) 강남11길 15: 1층 흰 골판 차고 셔터 2연 + 어두운 목재 미닫이 대문 + 지붕 태양열 온수기·태양광 패널
-- 주의: L(NNW) 은 강남11길 13 과 0.22m 간극이므로 L 면 돌출 0.06m 이하 유지.
-- 근거: YAf0uF2Ib4BeQj537pGt8Q(60°), jxPQSJx5kN6t-rsiHqA2cg(64°)
Gangnam11["강남11길 15"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h, TOP = b.W / 2, 3.45
	local sidingW: Dress.Look = { color = rgb(232, 232, 228), family = "dryvit" }
	local shutterW: Dress.Look = { color = rgb(222, 220, 214), family = "metal_panel" }
	local darkGate: Dress.Look = { color = rgb(40, 34, 30), family = "wood_slat" }
	local roofDark: Dress.Look = { color = rgb(42, 46, 52), material = METAL }
	local solarBlue: Dress.Look = { color = rgb(36, 48, 68), material = METAL, reflect = 0.24 }
	local silver: Dress.Look = { color = rgb(196, 200, 206), material = METAL }

	-- 1층 본체 + 어두운 금속 평지붕(L 면은 13 과 초근접하므로 외측 돌출 0m)
	Dress.mass(F, "HouseMass", -h, h, 0, TOP, 0, b.D, sidingW)
	Dress.box(F, "RoofSlab", 0, TOP + 0.1, -b.D / 2, b.W - 0.04, 0.2, b.D + 0.16, roofDark, true)
	-- 좌측 2연 흰 골판 차고 셔터 + 중앙 물받이 기둥 + 번호판 15
	Dress.box(F, "ShutterL", -4.45, 1.38, 0.08, 3.6, 2.52, 0.08, shutterW)
	Dress.box(F, "ShutterC", -0.65, 1.38, 0.08, 3.6, 2.52, 0.08, shutterW)
	Dress.box(F, "ShutterPost", -2.55, 1.4, 0.12, 0.18, 2.65, 0.14, silver)
	Dress.box(F, "ShutterCap", -2.55, 2.75, 0.12, 7.6, 0.16, 0.18, shutterW)
	-- 우측 어두운 목재 미닫이 대문 + 흰 사이딩 코너 프레임
	Dress.box(F, "GateFrame", 3.8, 1.42, 0.08, 4.9, 2.62, 0.1, roofDark)
	Dress.box(F, "WoodGate", 3.65, 1.28, 0.14, 4.5, 2.28, 0.06, darkGate)
	Dress.box(F, "SideBandR", 6.1, 1.45, 0.1, 0.65, 2.7, 0.14, sidingW)
	-- 지붕 좌측 경사 태양열 온수기(집열판 + 원통 탱크) + 우측 태양광 패널 배열
	local col = Dress.box(F, "SolarCollector", -2.4, TOP + 1.05, -2.2, 2.8, 0.08, 1.9, solarBlue)
	col.CFrame *= CFrame.Angles(math.rad(34), 0, 0)
	local tank = Dress.box(F, "SolarTank", -2.4, TOP + 1.65, -2.95, 2.2, 0.5, 0.5, silver)
	tank.Shape = Enum.PartType.Cylinder
	for _, px in { 1.4, 3.8 } do
		local pv = Dress.box(F, "SolarPV", px, TOP + 0.42, -3.2, 2.1, 0.06, 2.8, solarBlue)
		pv.CFrame *= CFrame.Angles(math.rad(12), 0, 0)
	end
	sideWins({ R, B }, { 1.7 }, WHITE, GLASS_DARK)
	Dress.plate(F, 0.95, "15")
end

-- 5) 강남11길 18: 좌측 적벽돌·어두운 처마 2층 + 우측 회색 석재 테라스·목재 격자 데크·철제 난간
-- 주의: B(WSW) 는 d3_083 과 0.69m, R(NNW) 은 강남10길 19-16 과 1.24m → B/R 돌출 최소화.
-- 근거: jxPQSJx5kN6t-rsiHqA2cg(244°, 번호판 18), _Wmdu5uOOJSA8g1BxocVEQ(137°)
Gangnam11["강남11길 18"] = function(model: Model)
	-- F(b.front) = ENE(65°, 강남11길 쪽) 로 정렬
	local b = openModel(model, { everything = true, facing = V(0.91, 0, -0.42) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.4
	local brick: Dress.Look = { color = rgb(162, 96, 76), family = "brick_red" }
	local grayStone: Dress.Look = { color = rgb(124, 128, 134), family = "granite_panel" }
	local plinthStone: Dress.Look = { color = rgb(104, 102, 98), family = "slate_stone" }
	local woodDark: Dress.Look = { color = rgb(106, 74, 48), family = "wood_slat" }
	local roofNavy: Dress.Look = { color = rgb(38, 44, 56), material = METAL }
	local ironDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }

	-- 하부 조경석 기단 + 좌측 적벽돌 본채(-h..-1.1) + 우측 회색 석재 2층 증축부(-1.1..h)
	Dress.mass(F, "StonePlinth", -h, h, 0, 1.3, 0, b.D, plinthStone)
	Dress.mass(F, "BrickWing", -h, -1.0, 1.3, TOP, 0.2, b.D, brick)
	Dress.mass(F, "GrayWing", -1.0, h, 1.3, TOP, 0, b.D - 1.2, grayStone)
	-- 어두운 남색 금속 경사지붕 + 후면 태양광 패널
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
	-- 우측 회색 석재 전면 대형 슬라이딩 창 + 어두운 캔틸레버 캐노피 + 목재 격자 데크·철제 난간(w <= 0.55m)
	Dress.window(F, 1.85, 3.05, 3.2, 2.15, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, 1.85, 5.2, 2.6, 1.25, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "PatioCanopy", 1.85, 4.32, 0.3, 4.1, 0.14, 0.56, ironDark)
	Dress.box(F, "DeckFloor", 1.85, 1.85, 0.28, 5.2, 0.14, 0.56, woodDark)
	weldedLattice(F, "LotFenceDeck", 1.85, 0.18, 0.46, 5.1, 1.65, 4, woodDark, true)
	weldedRail(F, "PorchRailDeck", 1.85, 1.92, 0.46, 5.1, 0.96, 14, ironDark, false)
	-- 좌측 적벽돌 1층 창·계단 + 낮은 목재 울타리 + 번호판 18
	Dress.window(
		F,
		-3.1,
		2.85,
		1.55,
		1.15,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.18 }
	)
	Dress.window(
		F,
		-3.1,
		5.0,
		1.65,
		1.2,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, w = -0.18 }
	)
	Dress.box(F, "EntryStep", -1.8, 0.95, 0.24, 1.35, 1.6, 0.44, {
		color = rgb(164, 162, 158),
		family = "painted_concrete",
	})
	weldedLattice(F, "LotFenceGate", -3.4, 0.12, 0.46, 2.6, 1.35, 2, woodDark, true)
	sideWins({ L, R }, { 2.8, 5.0 }, WHITE, GLASS_BLUE)
	Dress.window(B, 2.8, 2.8, 1.35, 1.15, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	Dress.window(B, 2.8, 5.0, 1.35, 1.15, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	Dress.plate(F, -4.35, "18")
end

-- 6) 강남11길 22: 회갈색 벽돌 1층+다락 박공주택 + 차콜 금속 박공지붕 + 자연석 옹벽·차고 셔터·목재 격자 난간
-- 근거: jxPQSJx5kN6t-rsiHqA2cg(154°), V9jEfT_m7RFjB4bScDbYKg(338°)
Gangnam11["강남11길 22"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 4.4
	local grayBrick: Dress.Look = { color = rgb(118, 114, 112), family = "brick_beige" }
	local fieldStone: Dress.Look = { color = rgb(134, 108, 86), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 54), family = "metal_panel" }
	local shutterPale: Dress.Look = { color = rgb(186, 204, 218), family = "metal_panel" }
	local woodBrown: Dress.Look = { color = rgb(112, 76, 52), family = "wood_slat" }

	-- 하부 자연석 기단(0..2.1) + 상부 회갈색 벽돌 주택 본체(2.1..4.4)
	Dress.mass(F, "StoneBase", -h, h, 0, 2.1, 0, b.D, fieldStone)
	Dress.mass(F, "UpperBody", -h, h, 2.1, TOP, 0.35, b.D, grayBrick)
	-- NNW(R)·SSE(L) 박공벽 + 차콜 금속 박공지붕(UpperBody 0.35..b.D 에 정확히 밀착, 폭 b.D - 0.35)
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
	Dress.pitched(roofR, roofSpan, b.W, TOP, 1.95, 0.26, roofDark)
	-- 전면(F=ENE) 하부 옅은 하늘색 차고 셔터 + 우측 흰 철제 대문 + 상부 목재 격자 테라스 난간
	Dress.box(F, "GarageShutter", -1.65, 1.05, 0.08, 3.2, 1.95, 0.08, shutterPale)
	weldedLattice(F, "LotFenceGate", 1.95, 0.06, 0.14, 2.6, 1.85, 3, {
		color = WHITE,
		material = METAL,
	}, true)
	weldedLattice(F, "PorchRailFront", 0, 2.10, -0.06, b.W - 0.3, 0.92, 6, woodBrown, false)
	-- 전면·북서(R) 박공면 어두운 프레임 창
	Dress.window(F, -1.4, 3.35, 1.8, 1.1, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.34 })
	Dress.window(F, 1.7, 3.35, 1.5, 1.1, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.34 })
	Dress.window(R, 0.175, 3.35, 2.2, 1.15, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.window(R, 0.175, 5.0, 1.2, 0.8, { frame = INK, glass = GLASS_BLUE, cols = 2 })
	sideWins({ L, B }, { 3.35 }, INK, GLASS_DARK)
	Dress.plate(F, 3.35, "22")
end

-- 7) 강남11길 30: 코너 모던 밝은 회색 대형 판석 2층 빌라 + 금색 세로 장식바 + 빨간 캐노피 + 줄무늬 셔터
-- F(b.front, W=7.9)=ENE(64°, 차고 셔터·2층 포치 타워), L(b.left, D=13.5)=SSE(154°, 메인 정면·빨간 캐노피).
-- 근거: V9jEfT_m7RFjB4bScDbYKg(248°), 01dXXIvIcAIgQf6qdhh_lg(281°), LpZFs18T4ygVwwycRkupxQ(334°), AoMerj3OH4uLMp2u3zmI-Q(352°)
Gangnam11["강남11길 30"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local hl = L.width / 2 -- 6.75m
	local panelLight: Dress.Look = { color = rgb(206, 206, 204), family = "granite_panel" }
	local stoneRetain: Dress.Look = { color = rgb(174, 168, 156), family = "granite_panel" }
	local trimDark: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local goldBar: Dress.Look = { color = rgb(206, 180, 102), material = METAL, reflect = 0.28 }
	local redCanopy: Dress.Look = { color = rgb(168, 30, 38), material = METAL }
	local woodBrown: Dress.Look = { color = rgb(94, 58, 36), family = "wood_slat" }

	-- L(SSE) 좌표계 기준 3단 비대칭 모던 매스: 좌 1층(-hl..-3.0) + 중앙 2층(-3.0..+2.4) + 우 코너 타워(+2.4..+hl)
	Dress.mass(L, "WingLeft1F", -hl, -3.0, 0, 3.6, 0.3, F.width, panelLight)
	Dress.mass(L, "MainCenter", -3.0, 2.4, 0, 6.4, 0.1, F.width, panelLight)
	Dress.mass(L, "TowerBack1F", 2.4, hl, 0, 3.3, 3.2, F.width, panelLight)
	Dress.mass(L, "TowerUpper2F", 2.4, hl, 3.3, 7.3, 0, F.width, panelLight)
	-- 우측 코너 타워 1층 개방 필로티 기둥 2개 + 목재 천장
	Dress.box(L, "TowerPostL", 2.55, 1.65, -0.15, 0.28, 3.3, 0.28, trimDark, true)
	Dress.box(L, "TowerPostR", hl - 0.16, 1.65, -0.15, 0.28, 3.3, 0.28, trimDark, true)
	Dress.box(L, "TowerSoffit", 4.55, 3.26, -1.6, 4.2, 0.12, 3.1, woodBrown)
	-- 경사 다크 금속 지붕 파시아(중앙·타워 엇갈린 편경사 실루엣)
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
	-- L(SSE) 정면 디테일: 1층 목재 현관문+빨간 캐노피, 우측 큰 창+빨간 캐노피, 2층 쌍 세로창, 금색 세로 장식바
	Dress.box(L, "MainDoor", -1.9, 1.35, -0.06, 1.35, 2.35, 0.06, woodBrown)
	Dress.box(L, "RedCanopyDoor", -1.9, 2.66, 0.14, 1.65, 0.24, 0.42, redCanopy)
	Dress.window(L, 0.75, 1.45, 2.5, 1.95, { frame = INK, glass = GLASS_DARK, cols = 2, w = -0.08 })
	Dress.box(L, "RedCanopyWin", 0.75, 2.62, 0.14, 2.8, 0.2, 0.4, redCanopy)
	Dress.window(
		L,
		-0.45,
		4.75,
		0.62,
		1.45,
		{ frame = INK, glass = GLASS_DARK, cols = 1, w = -0.08 }
	)
	Dress.window(
		L,
		0.65,
		4.75,
		0.62,
		1.45,
		{ frame = INK, glass = GLASS_DARK, cols = 1, w = -0.08 }
	)
	Dress.window(L, 4.65, 5.35, 2.15, 1.4, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.window(
		L,
		-4.65,
		1.85,
		1.6,
		1.15,
		{ frame = INK, glass = GLASS_DARK, cols = 2, w = -0.28 }
	)
	for _, g in
		{
			{ -5.5, 2.2, 0.9, -0.26 },
			{ -2.2, 5.1, 1.15, -0.06 },
			{ -1.35, 4.1, 0.85, -0.06 },
			{ 3.3, 5.7, 1.1, 0.04 },
			{ 5.9, 4.2, 0.9, 0.04 },
		}
	do
		Dress.box(L, "GoldBar", g[1], g[2], g[4], 0.16, g[3], 0.05, goldBar)
	end
	-- F(ENE) 도로면: 좌측 줄무늬 흰 차고 셔터 + 2층 목재 격자 난간 + 우측 창·금색 바
	Dress.box(F, "GarageShutter", -2.1, 1.28, 0.06, 2.85, 2.35, 0.06, {
		color = rgb(224, 224, 222),
		family = "metal_panel",
	})
	for _, st in
		{ { 0.8, rgb(186, 48, 48) }, { 1.35, rgb(222, 186, 54) }, { 1.85, rgb(58, 118, 178) } }
	do
		Dress.box(F, "ShutterLine", -2.1, st[1], 0.1, 2.8, 0.06, 0.02, { color = st[2] })
	end
	weldedLattice(F, "PorchRailTower", -2.1, 2.46, 0.08, 2.9, 0.86, 3, woodBrown, false)
	Dress.window(F, 1.65, 2.25, 1.45, 1.05, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, -2.1, 5.35, 2.2, 1.4, { frame = INK, glass = GLASS_DARK, cols = 2 })
	Dress.box(F, "GoldBarF", 1.75, 4.5, 0.04, 0.16, 1.1, 0.05, goldBar)
	-- 코너 2면(L·F) 석재 옹벽 + 어두운 수직 철제 울타리(w <= 0.42m)
	Dress.box(L, "RetainL", 0, 0.56, 0.34, L.width + 0.2, 1.12, 0.16, stoneRetain, true)
	weldedRail(L, "LotFenceL", 0, 1.12, 0.34, L.width + 0.1, 0.88, 28, trimDark, false)
	Dress.box(F, "RetainF", 1.8, 0.56, 0.34, 4.1, 1.12, 0.16, stoneRetain, true)
	weldedRail(F, "LotFenceF", 1.8, 1.12, 0.34, 4.0, 0.88, 10, trimDark, false)
	Dress.window(R, -4.4, 5.1, 1.45, 1.15, { frame = INK, glass = GLASS_DARK, cols = 1 })
	Dress.window(R, 0.3, 4.9, 1.45, 1.15, { frame = INK, glass = GLASS_DARK, cols = 1 })
	sideWins({ B }, { 1.95 }, INK, GLASS_DARK)
	Dress.plate(L, -5.8, "30")
end

-- 8) 강남11길 32: 1층 대형 회색 3연 차고 셔터·어두운 파시아 + 2층 어두운 테라스·폴리카보네이트 퍼골라·연하늘 외벽
-- 주의: L(WSW) 은 36 과 0.30m(L 돌출 0.06m 이하), F(SSE) 는 yard_060 과 1.00m(F 돌출 0.45m 이하).
-- 근거: _f2YphcCV8mLPIuzYozo0Q(354°), AoMerj3OH4uLMp2u3zmI-Q(352°), 1WUfCPGyCDXnbePwbw3ewQ(354°)
Gangnam11["강남11길 32"] = function(model: Model)
	local b = openModel(model, { everything = true })
	if not b then
		return
	end
	local F, R, B = b.front, b.right, b.back
	local h = b.W / 2
	local bodyBlue: Dress.Look = { color = rgb(206, 214, 222), family = "dryvit" }
	local darkMetal: Dress.Look = { color = rgb(36, 40, 46), family = "metal_panel" }
	local shutterGray: Dress.Look = { color = rgb(164, 168, 172), family = "metal_panel" }
	local whiteDoor: Dress.Look = { color = rgb(232, 234, 236), material = METAL }

	-- 1층 차고부(전면까지) + 2층 주거 본체(앞 1.6m 셋백해 옥상 테라스 확보)
	Dress.mass(F, "Garage1F", -h, h, 0, 3.55, 0, b.D, darkMetal)
	Dress.mass(F, "House2F", -h, h, 3.55, 6.65, 1.6, b.D, bodyBlue)
	Dress.box(F, "RoofCap2F", 0, 6.76, -b.D / 2 - 0.8, b.W + 0.08, 0.22, b.D - 1.4, darkMetal, true)
	-- 1층 3연 회색 차고 셔터 + 우측 흰 쪽문 + 어두운 차콜 상부 파시아 띠
	Dress.box(F, "ShutterBay", -0.85, 1.45, 0.08, 6.8, 2.7, 0.08, shutterGray)
	for _, mu in { -2.0, 0.3 } do
		Dress.box(F, "ShutterDiv", mu, 1.45, 0.13, 0.1, 2.75, 0.06, darkMetal)
	end
	Dress.box(F, "SideDoorW", 3.55, 1.25, 0.08, 1.15, 2.25, 0.06, whiteDoor)
	Dress.box(F, "FasciaBand", 0, 3.25, 0.14, b.W + 0.06, 0.66, 0.22, darkMetal)
	-- 2층 전면 차콜 가로 테라스 난간(TerraceRail) + 반투명 퍼골라 지붕(w <= 0.42m)
	weldedRail(F, "TerraceRail2F", 0, 3.6, 0.18, b.W - 0.2, 1.18, 6, darkMetal, true)
	for _, pu in { -3.8, 0, 3.8 } do
		Dress.box(F, "PergolaPost", pu, 5.15, 0.18, 0.1, 1.6, 0.1, darkMetal)
	end
	local canopy = Dress.box(F, "PergolaCanopy", 0, 6.08, -0.55, 7.8, 0.07, 1.9, {
		color = rgb(186, 174, 158),
		material = Enum.Material.SmoothPlastic,
		reflect = 0.12,
	})
	canopy.Transparency = 0.42
	canopy.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	Dress.box(F, "PergolaBeam", 0, 5.95, 0.22, 7.9, 0.12, 0.14, darkMetal)
	-- 2층 창 + 측면 창(L 면은 36 과 0.30m 간극이므로 돌출 금지)
	Dress.window(F, -2.0, 5.05, 2.2, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2, w = -1.58 })
	Dress.window(F, 2.0, 5.05, 2.2, 1.45, { frame = INK, glass = GLASS_BLUE, cols = 2, w = -1.58 })
	sideWins({ R, B }, { 4.9 }, INK, GLASS_BLUE)
	Dress.plate(F, 4.45, "32")
end

-- 9) 강남11길 36: 베이지 스터코 + 적벽돌 현관·아치 대문 + 우측 흰 가로 난간 테라스 2층 주택
-- 주의: R(E) 은 32 와 0.30m(R 돌출 0.06m 이하), F(S) 는 yard_053 과 1.48m(F 돌출 0.45m 이하).
-- 근거: Z5ZOJ3bOtCRmZ5_p5PUOqw(353°, 번호판 36), 1WUfCPGyCDXnbePwbw3ewQ(354°)
Gangnam11["강남11길 36"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.13, 0, 0.99) })
	if not b then
		return
	end
	local F, L, B = b.front, b.left, b.back
	local h, TOP = b.W / 2, 6.6
	local stucco: Dress.Look = { color = rgb(212, 202, 184), family = "dryvit" }
	local brick: Dress.Look = { color = rgb(148, 92, 78), family = "brick_red" }
	local concrete: Dress.Look = { color = rgb(174, 170, 162), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(44, 48, 52), material = METAL }
	local woodGate: Dress.Look = { color = rgb(138, 96, 66), family = "wood_slat" }

	-- 좌측 스터코 본체 + 중앙 벽돌 현관·선룸 + 우측 1층 거실·2층 테라스
	Dress.mass(F, "BodyLeft", -h, -1.8, 0, TOP, 0, b.D, stucco)
	Dress.mass(F, "BodyMid", -1.8, 1.8, 0, 3.5, 0, b.D, brick)
	Dress.mass(F, "BodyMid2F", -1.8, 5.6, 3.5, TOP, 1.2, b.D, stucco)
	Dress.mass(F, "BodyRight1F", 1.8, h, 0, 3.5, 0.1, b.D, brick)
	Dress.box(F, "RoofCap", 0, TOP + 0.12, -b.D / 2, b.W + 0.08, 0.22, b.D + 0.15, roofDark, true)
	-- 좌측 1·2층 창 + 중앙 아치 흰 현관문 + 우측 대형 1층 거실유리·2층 선룸유리
	Dress.window(F, -4.0, 1.8, 2.0, 1.45, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.window(F, -4.0, 5.05, 2.0, 1.45, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	Dress.box(F, "ArchFrame", 0, 1.45, 0.06, 1.8, 2.55, 0.08, { color = WHITE })
	Dress.box(F, "EntryDoorW", 0, 1.35, 0.1, 1.35, 2.25, 0.05, {
		color = rgb(232, 232, 228),
		reflect = 0.14,
	})
	Dress.window(
		F,
		3.85,
		1.75,
		3.6,
		2.1,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.08 }
	)
	Dress.window(
		F,
		1.9,
		5.05,
		5.4,
		1.75,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 4, w = -1.18 }
	)
	-- 시그니처 2층 우측 밝은 흰색 가로 테라스 난간(TerraceRail)
	weldedRail(F, "TerraceRail2F", 3.65, 3.50, -0.14, 4.4, 1.02, 5, {
		color = WHITE,
		material = METAL,
	}, true)
	-- 전면 콘크리트 기둥 + 적벽돌 담장 + X자 목재 대문(w <= 0.42m)
	Dress.box(F, "YardWallL", -4.4, 0.85, 0.34, 3.0, 1.55, 0.18, brick, true)
	for _, pu in { -2.75, 1.85, 5.2 } do
		Dress.box(F, "GatePier", pu, 1.22, 0.34, 0.42, 2.35, 0.28, concrete, true)
	end
	Dress.box(F, "GateLintel", 3.5, 2.26, 0.34, 3.7, 0.24, 0.26, concrete)
	weldedLattice(F, "LotFenceWood", -0.45, 0.08, 0.34, 4.1, 1.48, 2, woodGate, true)
	sideWins({ L, B }, { 1.8, 5.0 }, WHITE, GLASS_BLUE)
	Dress.plate(F, 3.5, "36")
end

-- 10) 강남11길 38: 흰 사이딩 1층 주택 + 어두운 단차 지붕 + 시그니처 적갈색 판자 담장·블록 기단·빨간 우체통
-- 주의: F(S) 는 yard_053(0.96m)·yard_107(1.83m) 인접 → F 돌출 0.45m 이하.
-- 근거: 5c4ogecPGObaiGdPt5H3Xg(352°, 번호판 38)
Gangnam11["강남11길 38"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = V(0.12, 0, 0.99) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W / 2
	local sidingW: Dress.Look = { color = rgb(236, 234, 228), family = "wood_slat" }
	local roofDark: Dress.Look = { color = rgb(38, 42, 46), material = METAL }
	local fenceCedar: Dress.Look = { color = rgb(138, 66, 38), family = "wood_slat" }
	local blockBase: Dress.Look = { color = rgb(188, 186, 180), family = "granite_panel" }

	-- 좌측 높은 흰 사이딩 방(-h..-1.6) + 우측 낮은 단층 본채(-1.6..h)
	Dress.mass(F, "WingLeft", -h, -1.6, 0, 3.75, 0.1, b.D, sidingW)
	Dress.mass(F, "WingRight", -1.6, h, 0, 3.25, 0.5, b.D, sidingW)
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
	-- 창 + 우측 반투명 차양 캐노피
	Dress.window(
		F,
		-3.75,
		2.25,
		1.9,
		1.25,
		{ frame = rgb(44, 62, 54), glass = GLASS_DARK, cols = 2, w = -0.08 }
	)
	Dress.window(
		F,
		2.0,
		1.95,
		3.6,
		1.85,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.48 }
	)
	Dress.window(
		F,
		-0.5,
		2.25,
		1.0,
		0.72,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.48 }
	)
	local canopy = Dress.box(F, "PatioCanopy", 1.8, 2.88, -0.15, 6.2, 0.06, 0.72, {
		color = rgb(216, 224, 230),
		material = Enum.Material.SmoothPlastic,
		reflect = 0.12,
	})
	canopy.Transparency = 0.45
	-- 시그니처 전면 회색 옹벽 블록 기단 + 붉은 갈색 수직 판자 담장 + 빨간 우체통 + 번호판 38(w <= 0.42m)
	Dress.box(F, "BlockBase", 0.6, 0.36, 0.34, 10.2, 0.72, 0.2, blockBase, true)
	Dress.box(F, "WoodFence", 0.6, 1.38, 0.34, 10.2, 1.32, 0.12, fenceCedar, true)
	Dress.box(F, "WoodGateL", -5.05, 1.05, 0.34, 1.3, 2.05, 0.14, fenceCedar, true)
	Dress.box(F, "MailboxRed", -3.85, 1.62, 0.44, 0.32, 0.38, 0.18, {
		color = RED_MAIL,
		material = METAL,
	})
	sideWins({ L, R, B }, { 2.0 }, WHITE, GLASS_DARK)
	Dress.plate(F, -4.45, "38")
end

-- 11) 강남11길 42: 흰 목재 사이딩 1층+다락 박공주택 + 짙은 갈색 8각 현관 베이·흰 격자창·적갈색 현관 지붕
-- 주의: L(W) 1.47m(46), F(S) 1.35m(yard_107) → F 돌출 0.55m 이하.
-- 근거: zCMYSaBVpJMA-n3L3pUUeQ(352°, 번호판 42)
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
	local porchRoof: Dress.Look = { color = rgb(116, 52, 42), family = "brick_red" }
	local deckDark: Dress.Look = { color = rgb(52, 40, 36), family = "wood_slat" }

	-- 흰 사이딩 본체 + 정면(F) 박공지붕 + 다락 작은 창
	Dress.mass(F, "HouseMass", -h, h, 0, TOP, 0, b.D, sidingW)
	Dress.gable(F, "GableF", TOP, b.W, 2.0, 0.24, sidingW)
	Dress.gable(B, "GableB", TOP, b.W, 2.0, 0.24, sidingW)
	Dress.pitched(F, b.W, b.D, TOP, 2.0, 0.28, roofMain)
	Dress.window(F, 0, 4.48, 0.9, 0.72, { frame = rgb(62, 44, 36), glass = GLASS_DARK, cols = 2 })
	-- 짙은 갈색 목재 돌출 현관 베이 + 적갈색 모임지붕 + 흰 격자창 3연
	Dress.box(F, "PorchBay", 0, 2.15, 0.18, 6.4, 2.35, 0.44, espresso, true)
	Dress.box(F, "PorchRoofB", 0, 3.42, 0.24, 6.9, 0.22, 0.62, porchRoof)
	Dress.box(F, "PorchRoofT", 0, 3.74, 0.16, 4.2, 0.44, 0.44, porchRoof)
	Dress.window(
		F,
		-2.05,
		2.25,
		1.1,
		1.2,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 2, w = 0.4 }
	)
	Dress.window(
		F,
		0.1,
		2.25,
		1.45,
		1.25,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 2, w = 0.4 }
	)
	Dress.window(
		F,
		2.2,
		2.25,
		1.1,
		1.2,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, rows = 2, w = 0.4 }
	)
	-- 전면 낮은 짙은 갈색 데크 기단 + 중앙 계단 + 빨간 우체통(w <= 0.55m)
	Dress.box(F, "PorchDeck", 0, 0.48, 0.28, 7.6, 0.96, 0.52, deckDark, true)
	for i = 0, 2 do
		Dress.box(F, "DeckStep", 1.1, 0.14 + i * 0.26, 0.44 - i * 0.08, 2.2, 0.24, 0.22, deckDark)
	end
	Dress.box(F, "MailboxRed", 2.55, 1.08, 0.48, 0.28, 0.3, 0.16, {
		color = RED_MAIL,
		material = METAL,
	})
	sideWins({ L, R, B }, { 2.0 }, WHITE, GLASS_DARK)
	Dress.plate(F, 2.95, "42")
end

-- 12) 강남11길 46: 2층 흰 목재 사이딩 카페 'cafe 아늑' (ShopFloor 실내 보존! 출입문 통로 개방)
-- 근거: RtRILCg2My3OdfQj0R7_lQ(354°), zCMYSaBVpJMA-n3L3pUUeQ(352°). 전화번호 제외.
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

	-- 1층 실내(ShopFloor) 보존 + door(u=1.1) 직선 통로 확보
	if hasInt then
		prepareInterior(model, b, door, sidingW)
	else
		Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, sidingW)
	end
	-- 2층 좌측 박공 본체(-h..1.6) + 우측 돌출 베이(1.6..h)
	Dress.mass(F, "UpperMain", -h, 1.6, 3.4, 5.1, 0.2, b.D, sidingW)
	Dress.mass(F, "UpperRightBay", 1.6, h, 3.4, TOP, 0, b.D - 0.6, sidingW)
	-- 좌측 박공지붕 + 반원/아치 다락창 + 우측 베이 지붕 캡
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
	Dress.window(
		F,
		-1.95,
		5.62,
		1.55,
		0.78,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 3, w = -0.18 }
	)
	-- 1층 정면 벽 개구부(출입문 ±0.95m 완전 개방) + 따뜻한 카페 유리창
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
	-- 어두운 차콜 캐노피 파시아 + 'cafe 아늑' 간판(전화번호 제외!) + 양측 기둥(출입 통로 바깥)
	Dress.box(F, "CafeCanopy", -1.1, 2.95, 0.32, 7.6, 0.62, 0.56, fasciaDark)
	Dress.box(F, "CanopyPostL", -4.6, 1.35, 0.5, 0.14, 2.7, 0.14, fasciaDark)
	Dress.box(F, "CanopyPostR", 2.45, 1.35, 0.5, 0.14, 2.7, 0.14, fasciaDark)
	Dress.sign(F, -1.2, 2.96, 0.64, 3.4, 0.54, nil, {
		{ text = "cafe 아늑", color = WHITE, sy = 0.78, thick = 0.02 },
	})
	-- 2층 시그니처 갈색 다이아몬드 격자 테라스 난간(TerraceRail) + 우측 2층 상하 격자창
	weldedLattice(F, "TerraceRail2F", -1.95, 3.44, 0.14, 6.8, 1.12, 6, latticeWood, false)
	Dress.window(
		F,
		3.55,
		5.45,
		1.15,
		1.25,
		{ frame = WHITE, glass = GLASS_BLUE, cols = 2, rows = 2 }
	)
	Dress.window(F, 3.55, 4.0, 1.05, 0.85, { frame = WHITE, glass = GLASS_BLUE, cols = 2 })
	-- 좌측 카페 목재 데크 테라스 + 낮은 난간(출입문 u=0.15..2.05 완전 비움, w <= 0.64m) + 좌단 흰 격자 스크린
	Dress.box(F, "CafeDeck", -2.75, 0.1, 0.34, 4.8, 0.2, 0.62, deckWood)
	weldedRail(F, "PorchRailCafe", -2.75, 0.2, 0.6, 4.7, 0.78, 9, fasciaDark, false)
	weldedLattice(F, "LotFenceWhite", -5.2, 0.2, 0.36, 0.6, 1.45, 1, {
		color = WHITE,
		material = METAL,
	}, false)
	sideWins({ R }, { 4.85 }, WHITE, GLASS_BLUE)
	Dress.window(L, 0, 4.3, 1.35, 1.05, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	Dress.window(B, 1.95, 4.3, 1.35, 1.05, { frame = WHITE, glass = GLASS_BLUE, cols = 1 })
	Dress.plate(F, 4.95, "46")
end

-- 13) 강남11길 48: 짙은 흑갈색 벽돌 1층 주택 + 선명한 흰 수평 슬래브 띠 + 우측 대문 포털·검은 철제 대문
-- 주의: L(W) 은 강남11길 50 과 0.60m → L 면 돌출 0.10m 이하 유지.
-- 근거: g6c17gPbHrc8cft-r_nN2Q(354°, 번호판 48), z8e_gUg62uHSMtgKo06DoQ(355°)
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

	-- 좌측 높은 흑갈색 벽돌 볼륨(-h..0.4) + 우측 단차 볼륨(0.4..h)
	Dress.mass(F, "BodyLeft", -h, 0.4, 0, 4.35, 0, b.D, darkBrick)
	Dress.mass(F, "BodyRight", 0.4, h, 0, 4.05, 0.35, b.D, darkBrick)
	-- 시그니처 선명한 흰 수평 띠(정면 + 좌측 랩핑, 0.08m 이내) + 갈색 금속 지붕 두겁
	Dress.box(F, "WhiteBandL", (-h + 0.4) / 2, 3.22, 0.06, h + 0.46, 0.36, 0.14, whiteBand)
	Dress.box(F, "WhiteBandR", (0.4 + h) / 2, 3.05, -0.3, h - 0.36, 0.28, 0.14, whiteBand)
	Dress.box(L, "WhiteBandSide", 0, 3.22, 0.04, b.D, 0.36, 0.08, whiteBand)
	Dress.box(
		F,
		"RoofCapL",
		(-h + 0.4) / 2,
		4.44,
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
		4.14,
		-(0.35 + b.D) / 2,
		h - 0.32,
		0.18,
		b.D - 0.25,
		roofCoping,
		true
	)
	-- 1층 좌측 방범창 + 우측 넓은 슬라이딩 창
	Dress.window(F, -2.55, 2.05, 2.1, 1.35, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	weldedRail(F, "WindowGrille", -2.55, 1.42, 0.12, 2.0, 1.26, 8, {
		color = WHITE,
		material = METAL,
	}, false)
	Dress.window(
		F,
		2.75,
		2.1,
		3.2,
		1.55,
		{ frame = WHITE, glass = GLASS_DARK, cols = 3, w = -0.32 }
	)
	-- 전면 흑갈색 벽돌 담장 + 우측 흰 상인방 대문 포털 + 검은 철제 대문 + 번호판 48(w <= 0.44m)
	Dress.box(F, "YardPlinth", -2.4, 0.2, 0.36, 5.8, 0.4, 0.2, whiteBand, true)
	Dress.box(F, "YardWall", -2.4, 1.18, 0.36, 5.8, 1.56, 0.18, darkBrick, true)
	Dress.box(F, "YardCap", -2.4, 2.02, 0.36, 5.9, 0.12, 0.24, whiteBand)
	Dress.box(F, "GatePierL", 0.72, 1.2, 0.36, 0.46, 2.38, 0.24, darkBrick, true)
	Dress.box(F, "GatePierR", 4.95, 1.2, 0.36, 0.65, 2.38, 0.24, darkBrick, true)
	Dress.box(F, "GateLintelW", 2.85, 2.48, 0.36, 4.95, 0.26, 0.32, whiteBand)
	Dress.box(F, "GateBlack", 2.78, 1.12, 0.34, 3.7, 2.15, 0.08, gateBlack, true)
	Dress.box(F, "MailboxRed", 1.75, 1.45, 0.42, 0.26, 0.3, 0.12, {
		color = RED_MAIL,
		material = METAL,
	})
	sideWins({ R, B }, { 2.05 }, WHITE, GLASS_DARK)
	Dress.plate(F, 4.95, "48")
end

-- 14) 강남11길 50: 서·남 코너 흰 스터코+적갈색 벽돌 기단 1층 주택 + 주황 기와 십자 박공·도머 + 검은 X자 철제 펜스
-- F(b.front, W=8.4)=W(264°, 서측 도로면·도머), R(b.right, D=8.9)=S(174°, 남측 박공 정면·벽돌 포치).
-- 주의: B(E) 는 48 과 0.60m(B 돌출 0.10m 이하), L(N) 은 yard_092 1.10m.
-- 근거: OiLsUHfJzNGKPgad-cfnhg(106°), z8e_gUg62uHSMtgKo06DoQ(355°), NmWmnAfreM9G8d7lYeuU0A(25°), Hd70A3Mk3nJYwhUcIINsQA(54°)
Gangnam11["강남11길 50"] = function(model: Model)
	-- F(b.front) = W(264°), R(b.right) = S(174°) 로 정렬
	local b = openModel(model, { everything = true, facing = V(-0.99, 0, 0.11) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local hr = R.width / 2 -- 4.45m (남측 정면 반폭)
	local hf = F.width / 2 -- 4.20m (서측 도로면 반폭)
	local TOP = 3.25
	local stuccoW: Dress.Look = { color = rgb(232, 230, 224), family = "dryvit" }
	local brickWarm: Dress.Look = { color = rgb(146, 86, 66), family = "brick_red" }
	local roofTile: Dress.Look = { color = rgb(174, 84, 52), family = "tile_small" }
	local trimDark: Dress.Look = { color = rgb(58, 42, 34), material = METAL }
	local curbStone: Dress.Look = { color = rgb(166, 164, 158), family = "granite_panel" }
	local fenceBlack: Dress.Look = { color = rgb(36, 38, 42), material = METAL }

	-- 흰 스터코 본체 + 하부 적갈색 벽돌 기단(서면·남면)
	Dress.mass(R, "HouseMass", -hr, hr, 0, TOP, 0, F.width, stuccoW)
	Dress.box(F, "BrickWainscotF", 0, 0.36, 0.03, F.width + 0.04, 0.72, 0.06, brickWarm)
	-- 남측(R) 박공벽 + 주황 기와 박공지붕 + 서측(F) 경사면 지붕 도머(지붕창)
	Dress.gable(R, "GableS", TOP, R.width, 1.95, 0.24, stuccoW)
	Dress.gable(L, "GableN", TOP, R.width, 1.95, 0.24, stuccoW)
	Dress.pitched(R, R.width, F.width, TOP, 1.95, 0.22, roofTile)
	-- 서측 지붕 도머 + 좌측 소형 현관 처마
	Dress.box(F, "DormerBox", 0.5, 4.05, -1.35, 1.55, 1.1, 1.25, stuccoW)
	Dress.window(
		F,
		0.5,
		4.15,
		0.72,
		0.55,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = -0.7 }
	)
	Dress.box(F, "DormerRoof", 0.5, 4.72, -1.35, 1.85, 0.2, 1.55, roofTile)
	Dress.box(F, "WestPorchRoof", -2.95, 3.05, 0.16, 2.2, 0.18, 0.42, roofTile)
	Dress.box(F, "WestSideDoor", -2.4, 1.25, 0.04, 1.0, 2.1, 0.06, trimDark)
	-- 남측(R) 정면: 좌측 적갈색 벽돌 포치 기둥·현관 + 중앙 거실창 + 우측 벽돌 기둥·소형창 + 다락창
	Dress.box(R, "BrickPorchL", -3.25, 1.62, 0.04, 2.35, 3.24, 0.08, brickWarm)
	Dress.box(R, "FrontDoorS", -2.85, 1.25, 0.09, 1.15, 2.2, 0.05, trimDark)
	Dress.window(R, 0.1, 1.58, 2.45, 1.75, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	Dress.box(R, "BrickPierR", 3.15, 1.62, 0.04, 2.55, 3.24, 0.08, brickWarm)
	Dress.window(
		R,
		3.15,
		2.45,
		0.82,
		0.48,
		{ frame = WHITE, glass = GLASS_DARK, cols = 2, w = 0.08 }
	)
	Dress.window(R, 0, 4.22, 0.85, 0.65, { frame = WHITE, glass = GLASS_DARK, cols = 2 })
	-- 코너 2면(R·F) 낮은 석재 연석 + 검은 X자 철제 마당 펜스(LotFence, w <= 0.38m)
	Dress.box(R, "CurbS", 0, 0.18, 0.34, R.width + 0.2, 0.36, 0.14, curbStone, true)
	weldedLattice(R, "LotFenceS", 0, 0.36, 0.34, R.width + 0.1, 0.88, 6, fenceBlack, false)
	Dress.box(F, "CurbW", 0, 0.18, 0.34, hf * 2 + 0.2, 0.36, 0.14, curbStone, true)
	weldedLattice(F, "LotFenceW", 0, 0.36, 0.34, hf * 2 + 0.1, 0.88, 6, fenceBlack, false)
	Dress.box(R, "MailboxRed", -3.85, 1.05, 0.38, 0.28, 0.32, 0.16, {
		color = RED_MAIL,
		material = METAL,
	})
	sideWins({ L, B }, { 1.75 }, WHITE, GLASS_DARK)
	Dress.plate(R, -4.15, "50")
end

return Gangnam11
