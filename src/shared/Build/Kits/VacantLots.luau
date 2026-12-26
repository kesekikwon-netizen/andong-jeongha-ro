--!strict
-- 정하동 공터·잡종지·완충녹지·숲/공원 가장자리·상가 뒤/사이 마당 키트(VacantLots, BACKLOG D2+D3).
--
-- 설계 계약:
--   1. Data/VacantLots.luau(data/observations/vacant_lots.json 동기화)의 203개 비중첩 필지를
--      실제 네이버 로드뷰 검증 변형 + 숲/임야 바닥(forest_floor_grove) + 공원 가장자리(park_verge_garden) +
--      완충녹지 + 자갈 포켓 + 상가 마당으로 배치한다. 가짜 건물·임의 상호·로고는 일절 생성하지 않는다.
--   2. 반복 울타리·난간·잡초·갈대 덩어리는 Dress.weld(UnionAsync) 프로토타입 1파트를 복제해
--      파트 수를 대폭 절감한다(엄격 상한 PART_BUDGET = 11500, 목표 12,000 미만).
--   3. 주차장 차량은 Vehicles.templateNameFor(k, 3) ~= nil 인 3D 메시 템플릿이 존재할 때만
--      Vehicles.parkedVehicle()로 배치해 원시 박스 폴백 차량이 보이지 않도록 한다.
--   4. 모든 파트에 Role 속성을 부여해 ExteriorPbr 후처리가 색·재질을 덮지 않는다.
--   5. DistrictBounds 포함 여부를 런타임에서도 이중 확인하고, 5월 첫째 주 녹음 계절을 따른다.

local Config = require(script.Parent.Parent.Parent.Config)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local VacantLotData = require(script.Parent.Parent.Parent.Data.VacantLots)
local Dress = require(script.Parent.Parent.Landmarks.Dress)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)

local VacantLots = {}

local SPM = Config.StudsPerMeter
local PART_BUDGET = 11500
local PAD_Y = 0.076 -- CadastralGround(0.03..0.06) 위, 도로(0.14..0.18) 아래
local GREEN_PAD_Y = 0.072
local PAD_THICK = 0.12
local SOIL_Y = 0.080
local PANEL_LEN = 2.4

local COLORS = {
	gravel = Color3.fromRGB(132, 130, 125),
	gravelWarm = Color3.fromRGB(146, 138, 124),
	gravelPale = Color3.fromRGB(144, 140, 132),
	gravelDark = Color3.fromRGB(114, 112, 108),
	concrete = Color3.fromRGB(154, 152, 146),
	concreteDark = Color3.fromRGB(122, 122, 120),
	carwashRed = Color3.fromRGB(132, 68, 62),
	carwashSteel = Color3.fromRGB(44, 48, 54),
	carwashRoof = Color3.fromRGB(36, 72, 132),
	carwashKiosk = Color3.fromRGB(224, 186, 44),
	brickPaver = Color3.fromRGB(134, 92, 82),
	redBrickWall = Color3.fromRGB(138, 74, 56),
	stoneCoping = Color3.fromRGB(178, 176, 170),
	stoneWall = Color3.fromRGB(154, 150, 142),
	curbGrey = Color3.fromRGB(164, 162, 158),
	lineWhite = Color3.fromRGB(224, 222, 214),
	wheelStop = Color3.fromRGB(194, 190, 182),
	fenceSteel = Color3.fromRGB(148, 154, 160),
	fenceGreen = Color3.fromRGB(44, 118, 72),
	soil = Color3.fromRGB(84, 66, 48),
	soilRidge = Color3.fromRGB(70, 54, 38),
	mulchBlack = Color3.fromRGB(34, 36, 40),
	shadeCloth = Color3.fromRGB(26, 28, 30),
	grassMay = Color3.fromRGB(82, 118, 54),
	grassOlive = Color3.fromRGB(98, 116, 60),
	grassDry = Color3.fromRGB(122, 114, 74),
	mossGreen = Color3.fromRGB(64, 98, 46),
	cloverLight = Color3.fromRGB(96, 134, 62),
	pineNeedle = Color3.fromRGB(108, 86, 60),
	rockGrey = Color3.fromRGB(134, 136, 132),
	rockDark = Color3.fromRGB(104, 106, 104),
	stepStone = Color3.fromRGB(168, 164, 156),
	benchWood = Color3.fromRGB(142, 98, 60),
	benchMetal = Color3.fromRGB(54, 58, 64),
	weedA = Color3.fromRGB(74, 110, 48),
	weedB = Color3.fromRGB(92, 122, 56),
	reedA = Color3.fromRGB(148, 126, 82),
	reedB = Color3.fromRGB(134, 116, 72),
	timber = Color3.fromRGB(128, 96, 64),
	waterDrum = Color3.fromRGB(38, 102, 178),
	tarpBlue = Color3.fromRGB(44, 104, 176),
	crateBlue = Color3.fromRGB(42, 98, 162),
	crateGreen = Color3.fromRGB(56, 122, 74),
	crateRed = Color3.fromRGB(168, 56, 48),
	palletWood = Color3.fromRGB(154, 122, 82),
	styrofoam = Color3.fromRGB(228, 228, 224),
	acBody = Color3.fromRGB(204, 206, 208),
	acGrille = Color3.fromRGB(56, 58, 62),
	gasCylinder = Color3.fromRGB(148, 154, 162),
	concreteBlock = Color3.fromRGB(158, 158, 154),
	containerWhite = Color3.fromRGB(214, 212, 206),
	containerRust = Color3.fromRGB(142, 96, 72),
	coneOrange = Color3.fromRGB(224, 76, 36),
	stakeYellow = Color3.fromRGB(226, 190, 44),
	stakeBlack = Color3.fromRGB(36, 38, 42),
}

local CAR_KINDS_POOL: { Vehicles.VehicleKind } = {
	"sedan",
	"suv",
	"crossover",
	"compact",
	"van",
	"porter",
}

type WeldedProtos = {
	greenMesh: BasePart?,
	greenMeshOffset: CFrame,
	silverRail: BasePart?,
	silverRailOffset: CFrame,
	weedTuft: BasePart?,
	weedTuftOffset: CFrame,
	reedClump: BasePart?,
	reedClumpOffset: CFrame,
}

type BuildCtx = {
	total: number,
	cars: number,
	trees: number,
	budget: number,
	uploadedCarKinds: { Vehicles.VehicleKind },
	passengerCarKinds: { Vehicles.VehicleKind },
	protos: WeldedProtos,
	rayParams: RaycastParams,
}

local PAVED_OR_BLOCKED_PATTERNS: { string } = {
	"Sidewalk",
	"Crosswalk",
	"Curb",
	"Tactile",
	"Asphalt",
	"Road",
	"RedAsconWalk",
	"ShopFloor",
	"Body",
	"BrickBase",
	"Wall",
	"Foundation",
}

-- 보도·횡단보도·연석·차도·건물 외벽 위로 잡초나 마당 소품이 튀어나오지 않도록 하향 레이캐스트로 차단한다.
local function isPavedOrBlocked(ctx: BuildCtx, x: number, z: number): boolean
	local result = workspace:Raycast(
		Vector3.new(x, 1.65, z) * SPM,
		Vector3.new(0, -1.54, 0) * SPM,
		ctx.rayParams
	)
	if not result then
		return false
	end
	local hit = result.Instance
	if not hit or not hit:IsA("BasePart") then
		return false
	end
	local hitY = result.Position.Y / SPM
	if hitY <= PAD_Y + 0.04 then
		return false
	end
	local name = hit.Name
	local roleAttr = hit:GetAttribute("Role")
	local role = if type(roleAttr) == "string" then roleAttr else ""
	local parentName = if hit.Parent then hit.Parent.Name else ""
	for _, pat in PAVED_OR_BLOCKED_PATTERNS do
		if
			string.find(name, pat)
			or (role ~= "" and string.find(role, pat))
			or string.find(parentName, pat)
		then
			return true
		end
	end
	return false
end

local function hashId(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 2147483648
	end
	return h
end

local function canAdd(ctx: BuildCtx, needed: number): boolean
	return ctx.total + needed <= ctx.budget
end

local function addBox(
	ctx: BuildCtx,
	parent: Instance,
	role: string,
	sizeM: Vector3,
	posM: Vector3,
	color: Color3,
	material: Enum.Material,
	rotY: number?,
	collide: boolean?,
	shadow: boolean?,
	shape: Enum.PartType?,
	transparency: number?
): Part?
	if not canAdd(ctx, 1) then
		return nil
	end
	local p = Geometry.box({
		name = role,
		size = sizeM,
		position = posM,
		color = color,
		parent = parent,
		material = material,
		canCollide = if collide ~= nil then collide else false,
		castShadow = if shadow ~= nil then shadow else false,
		rotationY = rotY,
		shape = shape,
		transparency = transparency,
	})
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p:SetAttribute("Role", role)
	ctx.total += 1
	return p
end

-- 반복 부품을 UnionAsync 1파트 프로토타입으로 미리 용접한다(오프라인/실패 시 nil 폴백).
local function buildProtos(scratchParent: Instance): WeldedProtos
	local protos: WeldedProtos = {
		greenMesh = nil,
		greenMeshOffset = CFrame.identity,
		silverRail = nil,
		silverRailOffset = CFrame.identity,
		weedTuft = nil,
		weedTuftOffset = CFrame.identity,
		reedClump = nil,
		reedClumpOffset = CFrame.identity,
	}

	local function makePiece(sizeM: Vector3, cfM: CFrame): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sizeM * SPM
		p.CFrame = CFrame.new(cfM.Position * SPM) * cfM.Rotation
		p.Parent = scratchParent
		return p
	end

	-- 1) 녹색 철망 울타리 1칸(2.4m x 1.2m) → 1파트
	do
		local pieces: { BasePart } = {}
		table.insert(pieces, makePiece(Vector3.new(PANEL_LEN, 0.05, 0.05), CFrame.new(0, 1.18, 0)))
		table.insert(pieces, makePiece(Vector3.new(PANEL_LEN, 0.04, 0.04), CFrame.new(0, 0.12, 0)))
		table.insert(
			pieces,
			makePiece(Vector3.new(0.07, 1.24, 0.07), CFrame.new(-PANEL_LEN * 0.5, 0.62, 0))
		)
		table.insert(
			pieces,
			makePiece(Vector3.new(0.07, 1.24, 0.07), CFrame.new(PANEL_LEN * 0.5, 0.62, 0))
		)
		for i = 1, 9 do
			local ux = -PANEL_LEN * 0.5 + (i * PANEL_LEN) / 10
			table.insert(
				pieces,
				makePiece(Vector3.new(0.025, 1.08, 0.025), CFrame.new(ux, 0.65, 0))
			)
		end
		for j = 1, 4 do
			table.insert(
				pieces,
				makePiece(
					Vector3.new(PANEL_LEN, 0.024, 0.024),
					CFrame.new(0, 0.14 + j * 0.21, 0.015)
				)
			)
		end
		local ok, u, center = pcall(Dress.weld, pieces, "VacantGreenMesh", {
			color = COLORS.fenceGreen,
			material = Enum.Material.Metal,
		})
		if ok and u then
			u.CanCollide = true
			u.CanQuery = true
			u.CastShadow = false
			u:SetAttribute("Role", "VacantFence")
			protos.greenMesh = u
			protos.greenMeshOffset = center
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 2) 은색 3단 파이프 난간 1칸(2.4m x 1.05m, 315-15 옹벽 상부용) → 1파트
	do
		local pieces: { BasePart } = {}
		for _, railY in { 0.34, 0.68, 1.02 } do
			table.insert(
				pieces,
				makePiece(Vector3.new(PANEL_LEN, 0.055, 0.055), CFrame.new(0, railY, 0))
			)
		end
		for _, postX in { -PANEL_LEN * 0.5 + 0.08, PANEL_LEN * 0.5 - 0.08 } do
			table.insert(
				pieces,
				makePiece(Vector3.new(0.065, 1.08, 0.065), CFrame.new(postX, 0.54, 0))
			)
		end
		local ok, u, center = pcall(Dress.weld, pieces, "VacantSilverRail", {
			color = COLORS.fenceSteel,
			material = Enum.Material.Metal,
		})
		if ok and u then
			u.CanCollide = true
			u.CanQuery = true
			u.CastShadow = false
			u:SetAttribute("Role", "VacantFence")
			protos.silverRail = u
			protos.silverRailOffset = center
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 3) 5월 자연 풀포기(교차 4잎날, 둥근 공 모양 금지) → 1파트
	do
		local pieces: { BasePart } = {}
		for k = 0, 3 do
			local yaw = k * (math.pi * 0.5) + 0.25
			local lean = 0.28 + (k % 2) * 0.14
			local bladeCF = CFrame.new(math.cos(yaw) * 0.07, 0.15, math.sin(yaw) * 0.07)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean, 0, 0)
			table.insert(pieces, makePiece(Vector3.new(0.11, 0.32, 0.03), bladeCF))
		end
		local ok, u, center = pcall(Dress.weld, pieces, "VacantWeed", {
			color = COLORS.weedA,
			material = Enum.Material.Grass,
		})
		if ok and u then
			u.CanCollide = false
			u.CanQuery = false
			u.CastShadow = false
			u:SetAttribute("Role", "VacantWeed")
			protos.weedTuft = u
			protos.weedTuftOffset = center
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 4) 키 큰 갈대/억새 덩어리(교차 5잎날, 254-4·280-13용) → 1파트
	do
		local pieces: { BasePart } = {}
		for k = 0, 4 do
			local yaw = k * (math.pi * 0.4) + 0.15
			local lean = 0.16 + (k % 3) * 0.09
			local bladeCF = CFrame.new(math.cos(yaw) * 0.12, 0.44, math.sin(yaw) * 0.12)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean, 0, 0)
			table.insert(pieces, makePiece(Vector3.new(0.12, 0.92, 0.035), bladeCF))
		end
		local ok, u, center = pcall(Dress.weld, pieces, "VacantReed", {
			color = COLORS.reedA,
			material = Enum.Material.Grass,
		})
		if ok and u then
			u.CanCollide = false
			u.CanQuery = false
			u.CastShadow = false
			u:SetAttribute("Role", "VacantReed")
			protos.reedClump = u
			protos.reedClumpOffset = center
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	return protos
end

local function destroyProtos(protos: WeldedProtos)
	if protos.greenMesh then
		protos.greenMesh:Destroy()
	end
	if protos.silverRail then
		protos.silverRail:Destroy()
	end
	if protos.weedTuft then
		protos.weedTuft:Destroy()
	end
	if protos.reedClump then
		protos.reedClump:Destroy()
	end
end

local function placeWeldedRun(
	ctx: BuildCtx,
	parent: Instance,
	proto: BasePart?,
	offsetCF: CFrame,
	fallbackColor: Color3,
	fallbackH: number,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	baseY: number
)
	local dx = x1 - x0
	local dz = z1 - z0
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 0.7 then
		return
	end
	local yaw = math.atan2(-dz, dx)
	if proto then
		local panels = math.max(1, math.round(len / PANEL_LEN))
		local step = len / panels
		for i = 0, panels - 1 do
			if not canAdd(ctx, 1) then
				break
			end
			local frac = (i + 0.5) / panels
			local px = x0 + dx * frac
			local pz = z0 + dz * frac
			local clone = proto:Clone()
			if math.abs(step - PANEL_LEN) > 0.08 then
				local scaleX = math.clamp(step / PANEL_LEN, 0.45, 1.35)
				clone.Size = Vector3.new(clone.Size.X * scaleX, clone.Size.Y, clone.Size.Z)
			end
			clone.CFrame = CFrame.new(Vector3.new(px, baseY, pz) * SPM)
				* CFrame.Angles(0, yaw, 0)
				* offsetCF
			clone.Parent = parent
			ctx.total += 1
		end
	else
		-- 오프라인 폴백: 상하 레일 2파트
		local mx = (x0 + x1) * 0.5
		local mz = (z0 + z1) * 0.5
		local deg = math.deg(yaw)
		addBox(
			ctx,
			parent,
			"VacantFence",
			Vector3.new(len, 0.06, 0.06),
			Vector3.new(mx, baseY + fallbackH, mz),
			fallbackColor,
			Enum.Material.Metal,
			deg,
			true,
			false
		)
		addBox(
			ctx,
			parent,
			"VacantFence",
			Vector3.new(len, 0.05, 0.05),
			Vector3.new(mx, baseY + fallbackH * 0.5, mz),
			fallbackColor,
			Enum.Material.Metal,
			deg,
			false,
			false
		)
	end
end

local function addWeedTuft(
	ctx: BuildCtx,
	parent: Instance,
	x: number,
	z: number,
	h: number,
	idx: number,
	baseY: number?
)
	if not canAdd(ctx, 1) or isPavedOrBlocked(ctx, x, z) then
		return
	end
	local y0 = baseY or PAD_Y
	local scale = 0.85 + ((h + idx * 37) % 7) * 0.11
	local col = if (idx + h) % 2 == 0 then COLORS.weedA else COLORS.weedB
	local yaw = math.rad(((h + idx * 53) % 180) - 90)
	local proto = ctx.protos.weedTuft
	if proto then
		local clone = proto:Clone()
		clone.Size = proto.Size * scale
		clone.Color = col
		local off = ctx.protos.weedTuftOffset
		clone.CFrame = CFrame.new(Vector3.new(x, y0, z) * SPM)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.new(off.Position * scale)
			* off.Rotation
		clone.Parent = parent
		ctx.total += 1
	else
		addBox(
			ctx,
			parent,
			"VacantWeed",
			Vector3.new(0.28 * scale, 0.24 * scale, 0.14 * scale),
			Vector3.new(x, y0 + 0.12 * scale, z),
			col,
			Enum.Material.Grass,
			math.deg(yaw),
			false,
			false
		)
	end
end

local function addReedClump(
	ctx: BuildCtx,
	parent: Instance,
	x: number,
	z: number,
	h: number,
	idx: number,
	baseY: number?
)
	if not canAdd(ctx, 1) or isPavedOrBlocked(ctx, x, z) then
		return
	end
	local y0 = baseY or PAD_Y
	local scale = 0.85 + ((h + idx * 29) % 6) * 0.12
	local col = if (idx + h) % 2 == 0 then COLORS.reedA else COLORS.reedB
	local yaw = math.rad(((h + idx * 71) % 360))
	local proto = ctx.protos.reedClump
	if proto then
		local clone = proto:Clone()
		clone.Size = proto.Size * scale
		clone.Color = col
		local off = ctx.protos.reedClumpOffset
		clone.CFrame = CFrame.new(Vector3.new(x, y0, z) * SPM)
			* CFrame.Angles(0, yaw, 0)
			* CFrame.new(off.Position * scale)
			* off.Rotation
		clone.Parent = parent
		ctx.total += 1
	else
		addBox(
			ctx,
			parent,
			"VacantReed",
			Vector3.new(0.32 * scale, 0.80 * scale, 0.16 * scale),
			Vector3.new(x, y0 + 0.40 * scale, z),
			col,
			Enum.Material.Grass,
			math.deg(yaw),
			false,
			false
		)
	end
end

local function addRealTree(
	ctx: BuildCtx,
	parent: Instance,
	x: number,
	z: number,
	heightM: number,
	species: string,
	yawRad: number,
	baseY: number?
)
	if not canAdd(ctx, 3) then
		return
	end
	if not MeshTemplates.has(species) then
		return
	end
	local y0 = baseY or PAD_Y
	local treeModel, added = MeshTemplates.place(species, parent, {
		positionM = Vector3.new(x, y0, z),
		targetHeightM = heightM,
		yawRad = yawRad,
		role = "VacantTree",
		canCollide = false,
		castShadow = true,
	})
	if treeModel and added > 0 then
		ctx.total += added
		ctx.trees += 1
	end
end

local function placeMeshCar(
	ctx: BuildCtx,
	parent: Instance,
	lotId: string,
	carIndex: number,
	x: number,
	z: number,
	dirX: number,
	dirZ: number,
	seed: number,
	allowUtility: boolean?,
	baseY: number?
): boolean
	local pool = if allowUtility then ctx.uploadedCarKinds else ctx.passengerCarKinds
	if #pool == 0 then
		pool = ctx.uploadedCarKinds
	end
	if #pool == 0 or not canAdd(ctx, 7) then
		return false
	end
	local kind = pool[(math.abs(seed) % #pool) + 1]
	if Vehicles.templateNameFor(kind, 3) == nil then
		return false
	end
	local y0 = (baseY or PAD_Y) + 0.01
	local posM = Vector3.new(x, y0, z)
	local lookM = posM + Vector3.new(dirX, 0, dirZ)
	local cf = CFrame.lookAt(posM * SPM, lookM * SPM)
	local carModel = Vehicles.parkedVehicle(kind, seed, cf, parent, 3)
	carModel.Name = string.format("VacantCar_%s_%02d", lotId, carIndex)
	local addedParts = 0
	for _, desc in carModel:GetDescendants() do
		if desc:IsA("BasePart") then
			addedParts += 1
		end
	end
	ctx.total += math.max(1, addedParts)
	ctx.cars += 1
	return true
end

-- ── 1) 255-5 대형 개방형 자갈 공영·노외주차장 (로드뷰 4면 검증) ──────────────
local function buildOpenPlazaParking(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	-- 다져진 회색 쇄석·자갈 주차장 바닥(울타리 없음, 사방 개방)
	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravel,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 주행 통로 마모 자갈 띠 2줄 (남북 2개 주행로)
	for _, dx in { -10.5, 10.5 } do
		addBox(
			ctx,
			parent,
			"VacantGravelPatch",
			Vector3.new(5.4, 0.014, d - 2.6),
			Vector3.new(cx + dx, PAD_Y + 0.005, cz),
			COLORS.gravelDark,
			Enum.Material.Slate
		)
	end

	-- 낮은 붉은 벽돌/콘크리트 경계 연석(출입구 구간 제외)
	addBox(
		ctx,
		parent,
		"VacantBrickCurb",
		Vector3.new(0.45, 0.12, d - 4.0),
		Vector3.new(lot.xMin + 0.25, PAD_Y + 0.06, cz),
		COLORS.brickPaver,
		Enum.Material.Brick,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantBrickCurb",
		Vector3.new(0.45, 0.12, d - 6.0),
		Vector3.new(lot.xMax - 0.25, PAD_Y + 0.06, cz),
		COLORS.brickPaver,
		Enum.Material.Brick,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(w * 0.34, 0.13, 0.24),
		Vector3.new(lot.xMin + w * 0.19, PAD_Y + 0.065, lot.zMax - 0.15),
		COLORS.curbGrey,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(w * 0.34, 0.13, 0.24),
		Vector3.new(lot.xMax - w * 0.19, PAD_Y + 0.065, lot.zMax - 0.15),
		COLORS.curbGrey,
		Enum.Material.Concrete,
		0,
		true,
		false
	)

	-- 북서 모서리 소형 녹색 철망 분리수거함(로드뷰 NyXjW0Hu4aSGsho4pFSS0A 확인)
	placeWeldedRun(
		ctx,
		parent,
		ctx.protos.greenMesh,
		ctx.protos.greenMeshOffset,
		COLORS.fenceGreen,
		1.2,
		lot.xMin + 0.6,
		lot.zMin + 0.5,
		lot.xMin + 3.0,
		lot.zMin + 0.5,
		PAD_Y
	)
	placeWeldedRun(
		ctx,
		parent,
		ctx.protos.greenMesh,
		ctx.protos.greenMeshOffset,
		COLORS.fenceGreen,
		1.2,
		lot.xMin + 0.6,
		lot.zMin + 0.5,
		lot.xMin + 0.6,
		lot.zMin + 2.5,
		PAD_Y
	)

	-- 4열 밀집 주차(서측열·중앙 서향열·중앙 동향열·동측열, 로드뷰 실물 배치)
	local rows = {
		{ x = lot.xMin + 3.3, dirX = 1, seed = 11 },
		{ x = cx - 2.9, dirX = -1, seed = 23 },
		{ x = cx + 2.9, dirX = 1, seed = 37 },
		{ x = lot.xMax - 3.3, dirX = -1, seed = 53 },
	}
	local bayW = 2.85
	local usableD = d - 4.2
	local slotsPerRow = math.clamp(math.floor(usableD / bayW), 1, 10)
	local startZ = lot.zMin + 2.2 + (usableD - slotsPerRow * bayW) * 0.5
	local placed = 0
	local maxCars = 22
	for rIdx, row in rows do
		for i = 0, slotsPerRow - 1 do
			if placed >= maxCars then
				break
			end
			local bz = startZ + (i + 0.5) * bayW
			-- 북서 분리수거함 구역 회피
			if rIdx == 1 and bz < lot.zMin + 4.2 then
				continue
			end
			local occ = (h + row.seed * 73 + i * 41) % 100
			if occ < 68 then
				local ok = placeMeshCar(
					ctx,
					parent,
					lot.id,
					placed + 1,
					row.x,
					bz,
					row.dirX,
					0,
					h + rIdx * 97 + i * 29,
					false,
					PAD_Y
				)
				if ok then
					placed += 1
				end
			end
		end
	end

	-- 벽돌 경계부 드문드문 5월 잡초 6포기
	for i = 1, 6 do
		local sideX = if i % 2 == 0 then lot.xMax - 0.65 else lot.xMin + 0.65
		local wz = lot.zMin + 2.5 + ((i - 1) * (d - 5.0)) / 5
		addWeedTuft(ctx, parent, sideX, wz, h, i)
	end
end

-- ── 2) 254-4 개방형 자갈·풀밭 공터 + 북측 잔디 둔덕·갈대·5월 활엽수 (로드뷰 검증) ──
local function buildMeadowBermParking(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	-- 남·중앙 비포장 자갈/흙 공터 바닥(울타리 없음)
	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelWarm,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 동측·남측 자연 풀밭 패치
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w * 0.54, 0.022, d * 0.58),
		Vector3.new(lot.xMax - w * 0.29, PAD_Y + 0.008, cz + 2.0),
		COLORS.grassMay,
		Enum.Material.Grass
	)
	-- 남측 도로변 낮은 콘크리트 연석
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(w - 0.4, 0.14, 0.24),
		Vector3.new(cx, PAD_Y + 0.07, lot.zMax - 0.18),
		COLORS.curbGrey,
		Enum.Material.Concrete,
		0,
		true,
		false
	)

	-- 북측 1/3 잔디 둔덕(강남3길 측 흙 언덕 + 갈대/억새 + 5월 활엽수 3그루)
	local bermD = math.min(10.5, d * 0.32)
	local bermZ = lot.zMin + bermD * 0.5 + 0.3
	addBox(
		ctx,
		parent,
		"VacantBerm",
		Vector3.new(w - 0.8, 0.55, bermD),
		Vector3.new(cx, PAD_Y + 0.26, bermZ),
		COLORS.grassMay,
		Enum.Material.LeafyGrass,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantBermTop",
		Vector3.new(w - 3.0, 0.38, bermD * 0.62),
		Vector3.new(cx, PAD_Y + 0.68, bermZ - 0.3),
		COLORS.grassOlive,
		Enum.Material.LeafyGrass,
		0,
		true,
		false
	)
	-- 둔덕 위 마른 갈대/억새 + 5월 풀포기
	for i = 1, 9 do
		local rx = lot.xMin + 1.8 + ((i - 1) * (w - 3.6)) / 8
		local rz = bermZ + ((i % 3) - 1) * 1.8
		addReedClump(ctx, parent, rx, rz, h, i, PAD_Y + 0.72)
	end
	for i = 1, 6 do
		local wx = lot.xMin + 2.2 + ((i - 1) * (w - 4.4)) / 5
		addWeedTuft(ctx, parent, wx, lot.zMax - 1.2 - (i % 2) * 2.2, h, i)
	end
	-- 북측 강남3길 변 5월 활엽수 3그루
	addRealTree(
		ctx,
		parent,
		lot.xMin + 3.4,
		lot.zMin + 2.8,
		6.2,
		"Tree_Deciduous",
		0.5,
		PAD_Y + 0.5
	)
	addRealTree(ctx, parent, cx + 0.6, lot.zMin + 3.4, 5.4, "Tree_Deciduous", 2.1, PAD_Y + 0.5)
	addRealTree(
		ctx,
		parent,
		lot.xMax - 3.2,
		lot.zMin + 2.6,
		6.6,
		"Tree_Deciduous",
		4.0,
		PAD_Y + 0.5
	)

	-- 서측 자갈 가장자리 비공식 주차 3~4대 (OhrCjxNEq4fN9bdh8gqMSQ 실측)
	local placed = 0
	for i = 0, 3 do
		local bz = lot.zMax - 3.4 - i * 3.1
		if bz < lot.zMin + bermD + 2.2 then
			break
		end
		if
			placeMeshCar(
				ctx,
				parent,
				lot.id,
				placed + 1,
				lot.xMin + 3.4,
				bz,
				1,
				0,
				h + i * 37,
				false,
				PAD_Y
			)
		then
			placed += 1
		end
	end
end

-- ── 3) 254-5 개방형 상가 옆 흙/자갈 야적·주차 띠 (로드뷰 검증) ───────────────
local function buildOpenSideYard(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelWarm,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 서측 상가 벽면 발치 파란 방수포 + 목재 팔레트 적재(울타리 없음)
	addBox(
		ctx,
		parent,
		"VacantPallet",
		Vector3.new(1.0, 0.14, 1.3),
		Vector3.new(lot.xMin + 0.75, PAD_Y + 0.07, lot.zMax - 3.2),
		COLORS.palletWood,
		Enum.Material.WoodPlanks,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantTarp",
		Vector3.new(1.05, 0.62, 1.25),
		Vector3.new(lot.xMin + 0.78, PAD_Y + 0.44, lot.zMax - 3.2),
		COLORS.tarpBlue,
		Enum.Material.Fabric,
		3,
		true,
		true
	)
	-- 북측 여백 주차 1대
	placeMeshCar(ctx, parent, lot.id, 1, cx + 0.4, lot.zMin + 3.2, 0, 1, h + 17, false, PAD_Y)
	addWeedTuft(ctx, parent, lot.xMin + 0.5, lot.zMin + 1.0, h, 1)
	addWeedTuft(ctx, parent, lot.xMin + 0.5, lot.zMax - 0.8, h, 2)
	addWeedTuft(ctx, parent, lot.xMax - 0.5, lot.zMax - 0.8, h, 3)
end

-- ── 4) 241-17 실제 개방형 동네 텃밭 (검은 비닐 멀칭 + 파란 물통, 로드뷰 검증) ──
local function buildOpenMulchGarden(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantSoil",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, SOIL_Y - PAD_THICK * 0.5, cz),
		COLORS.soil,
		Enum.Material.Ground,
		0,
		true,
		false
	)
	-- 북측 보도변 낮은 자갈/돌 경계 띠(울타리 없음)
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(w - 0.4, 0.14, 0.55),
		Vector3.new(cx, SOIL_Y + 0.06, lot.zMin + 0.4),
		COLORS.gravelPale,
		Enum.Material.Pebble
	)
	-- 서측 낮은 콘크리트 옹벽 턱
	addBox(
		ctx,
		parent,
		"VacantLowWall",
		Vector3.new(0.24, 0.65, d - 0.8),
		Vector3.new(lot.xMin + 0.2, SOIL_Y + 0.32, cz),
		COLORS.stoneWall,
		Enum.Material.Concrete,
		0,
		true,
		false
	)

	-- 검은 비닐 멀칭 이랑 5~6줄 + 5월 새싹 포기
	local pitch = 1.65
	local rowCount = math.clamp(math.floor((d - 2.0) / pitch), 3, 6)
	local rowLen = math.max(4.0, w - 3.4)
	for r = 0, rowCount - 1 do
		if not canAdd(ctx, 5) then
			break
		end
		local rz = lot.zMin + 1.8 + r * pitch
		addBox(
			ctx,
			parent,
			"VacantSoilRidge",
			Vector3.new(rowLen, 0.16, 0.92),
			Vector3.new(cx + 0.4, SOIL_Y + 0.08, rz),
			COLORS.soilRidge,
			Enum.Material.Ground
		)
		addBox(
			ctx,
			parent,
			"VacantMulch",
			Vector3.new(rowLen - 0.16, 0.025, 0.76),
			Vector3.new(cx + 0.4, SOIL_Y + 0.168, rz),
			COLORS.mulchBlack,
			Enum.Material.SmoothPlastic
		)
		for ci = 0, 2 do
			local sx = cx + 0.4 - rowLen * 0.34 + ci * (rowLen * 0.34)
			addWeedTuft(ctx, parent, sx, rz, h + r * 13, ci + 1, SOIL_Y + 0.17)
		end
	end

	-- 서측 벽 옆 파란 200L 물통 (BnjgxZ8KKr6JshXyfY8fig 실측)
	local drumX = lot.xMin + 1.0
	local drumZ = lot.zMin + 2.2
	local drum = addBox(
		ctx,
		parent,
		"VacantDrum",
		Vector3.new(0.92, 0.58, 0.58),
		Vector3.new(drumX, SOIL_Y + 0.46, drumZ),
		COLORS.waterDrum,
		Enum.Material.SmoothPlastic,
		0,
		true,
		true,
		Enum.PartType.Cylinder
	)
	if drum then
		drum.CFrame = CFrame.new(Vector3.new(drumX, SOIL_Y + 0.46, drumZ) * SPM)
			* CFrame.Angles(0, 0, math.rad(90))
	end
end

-- ── 5) 315-15 빌라 사이 잔디 공터 + 작은 텃밭 + 검은 미니하우스 + 남측 옹벽·난간 ──
local function buildLawnGardenHoophouse(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	-- 5월 짧은 잔디 바닥(북측 개방, 초록 울타리 없음)
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.grassOlive,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 북측 도로변 낮은 콘크리트 연석
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(w - 0.3, 0.14, 0.24),
		Vector3.new(cx, PAD_Y + 0.07, lot.zMin + 0.16),
		COLORS.curbGrey,
		Enum.Material.Concrete,
		0,
		true,
		false
	)

	-- 동측 빌라 벽 쪽 좁은 텃밭 이랑 2줄
	for r = 0, 1 do
		local rx = lot.xMax - 1.15 - r * 1.25
		addBox(
			ctx,
			parent,
			"VacantSoilRidge",
			Vector3.new(0.84, 0.14, d - 3.6),
			Vector3.new(rx, PAD_Y + 0.07, cz - 0.4),
			COLORS.soilRidge,
			Enum.Material.Ground
		)
		addBox(
			ctx,
			parent,
			"VacantMulch",
			Vector3.new(0.66, 0.025, d - 4.0),
			Vector3.new(rx, PAD_Y + 0.15, cz - 0.4),
			COLORS.mulchBlack,
			Enum.Material.SmoothPlastic
		)
	end

	-- 남동쪽 검은 차광막 미니 비닐하우스 (QlVpRzxDItIbWBtxdQTcdw 실측)
	local hx = lot.xMax - 4.4
	local hz = lot.zMax - 4.0
	addBox(
		ctx,
		parent,
		"VacantHoophouse",
		Vector3.new(2.2, 0.86, 3.2),
		Vector3.new(hx, PAD_Y + 0.43, hz),
		COLORS.shadeCloth,
		Enum.Material.Fabric,
		0,
		true,
		true
	)
	local roof = addBox(
		ctx,
		parent,
		"VacantHoophouseRoof",
		Vector3.new(3.2, 2.18, 2.18),
		Vector3.new(hx, PAD_Y + 0.86, hz),
		COLORS.shadeCloth,
		Enum.Material.Fabric,
		0,
		false,
		true,
		Enum.PartType.Cylinder
	)
	if roof then
		roof.CFrame = CFrame.new(Vector3.new(hx, PAD_Y + 0.86, hz) * SPM)
			* CFrame.Angles(0, math.rad(90), 0)
	end

	-- 남측 정하로 쪽 회색 블록 옹벽 턱 + 용접 은색 파이프 난간 (PND5uoWEq6yRons1F6ZzLg 실측)
	addBox(
		ctx,
		parent,
		"VacantRetainingCurb",
		Vector3.new(w - 0.3, 0.48, 0.34),
		Vector3.new(cx, PAD_Y + 0.24, lot.zMax - 0.2),
		COLORS.stoneWall,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	placeWeldedRun(
		ctx,
		parent,
		ctx.protos.silverRail,
		ctx.protos.silverRailOffset,
		COLORS.fenceSteel,
		1.02,
		lot.xMin + 0.25,
		lot.zMax - 0.2,
		lot.xMax - 0.25,
		lot.zMax - 0.2,
		PAD_Y + 0.48
	)

	addWeedTuft(ctx, parent, lot.xMin + 0.9, lot.zMin + 1.2, h, 1)
	addWeedTuft(ctx, parent, lot.xMin + 1.4, lot.zMax - 1.6, h, 2)
	addWeedTuft(ctx, parent, cx - 1.5, cz, h, 3)
end

-- ── 6) 280-13 서반 갈대·잡초 공터 + 동반 모래자갈 비공식 주차장 (로드뷰 검증) ──
local function buildHalfReedsGravel(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	-- 동측 절반: 밝은 모래자갈 비공식 주차장
	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w * 0.52, PAD_THICK, d),
		Vector3.new(cx + w * 0.24, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelWarm,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 서측 절반: 5월 야생 풀밭 + 키 큰 마른 갈대/억새 덤불
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w * 0.48, PAD_THICK, d),
		Vector3.new(cx - w * 0.26, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.grassMay,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 동측 경계 낮은 콘크리트 블록 담장 (울타리 없음)
	addBox(
		ctx,
		parent,
		"VacantLowWall",
		Vector3.new(0.24, 1.05, d - 1.2),
		Vector3.new(lot.xMax - 0.16, PAD_Y + 0.52, cz),
		COLORS.concreteBlock,
		Enum.Material.Concrete,
		0,
		true,
		true
	)

	-- 서측 갈대/억새 12포기 + 풀포기 4포기
	for i = 0, 11 do
		local gx = i % 4
		local gz = math.floor(i / 4)
		local rx = lot.xMin + 1.4 + gx * ((w * 0.44 - 2.0) / 3)
		local rz = lot.zMin + 2.2 + gz * ((d - 4.4) / 2)
		addReedClump(ctx, parent, rx, rz, h, i + 1)
	end
	for i = 1, 4 do
		addWeedTuft(ctx, parent, cx - 1.0 + (i % 2) * 1.4, lot.zMin + 2.0 + i * 3.0, h, i)
	end

	-- 동측 모래자갈 비공식 주차 2~3대
	local placed = 0
	for i = 0, 2 do
		local bx = cx + 2.4 + i * 3.4
		if bx > lot.xMax - 2.4 then
			break
		end
		if
			placeMeshCar(
				ctx,
				parent,
				lot.id,
				placed + 1,
				bx,
				cz + 1.2,
				0,
				1,
				h + i * 43,
				false,
				PAD_Y
			)
		then
			placed += 1
		end
	end
end

-- ── 7) 291-14 개방형 자갈 공터 + 동측 1열 주차 + 전면 잡석·잡초 (로드뷰 검증) ──
local function buildOpenGravelBackrow(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelPale,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 서측 도로변 낮은 연석
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(0.24, 0.13, d - 2.4),
		Vector3.new(lot.xMin + 0.16, PAD_Y + 0.065, cz),
		COLORS.curbGrey,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	-- 동측 뒤편 1열 주차 (4~5대, 서향, 흰선 없음)
	local placed = 0
	local count = math.clamp(math.floor((d - 3.0) / 3.1), 2, 5)
	local startZ = lot.zMin + 2.4
	for i = 0, count - 1 do
		local bz = startZ + i * 3.3
		if bz > lot.zMax - 2.0 then
			break
		end
		if
			placeMeshCar(
				ctx,
				parent,
				lot.id,
				placed + 1,
				lot.xMax - 2.9,
				bz,
				-1,
				0,
				h + i * 29,
				false,
				PAD_Y
			)
		then
			placed += 1
		end
	end
	-- 북서 모서리 잡석 + 5월 잡초 패치 (HKwQ2XlSXGCMQOSCpy7rnw 실측)
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(2.8, 0.025, 3.4),
		Vector3.new(lot.xMin + 1.8, PAD_Y + 0.01, lot.zMin + 2.4),
		COLORS.grassMay,
		Enum.Material.Grass
	)
	addBox(
		ctx,
		parent,
		"VacantRubble",
		Vector3.new(0.65, 0.28, 0.52),
		Vector3.new(lot.xMin + 2.1, PAD_Y + 0.14, lot.zMin + 2.8),
		COLORS.stoneWall,
		Enum.Material.Slate,
		18,
		true,
		false
	)
	for i = 1, 4 do
		addWeedTuft(ctx, parent, lot.xMin + 1.2 + (i % 2) * 1.4, lot.zMin + 1.4 + i * 1.1, h, i)
	end
end

-- ── 8) 288-5 좁은 자갈 상가 주차 골목 (로드뷰 검증) ──────────────────────────
local function buildNarrowGravelAlley(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravel,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 북측 상가 벽 앞 낮은 벽돌 화단 턱 + 풀포기
	addBox(
		ctx,
		parent,
		"VacantBrickCurb",
		Vector3.new(w - 3.0, 0.26, 0.45),
		Vector3.new(cx + 0.5, PAD_Y + 0.13, lot.zMin + 0.28),
		COLORS.brickPaver,
		Enum.Material.Brick,
		0,
		true,
		false
	)
	for i = 1, 5 do
		addWeedTuft(ctx, parent, lot.xMin + 3.0 + i * 4.0, lot.zMin + 0.3, h, i, PAD_Y + 0.26)
	end
	-- 서측 입구 주황 안전 콘 1개
	addBox(
		ctx,
		parent,
		"VacantCone",
		Vector3.new(0.32, 0.62, 0.32),
		Vector3.new(lot.xMin + 0.9, PAD_Y + 0.31, lot.zMax - 0.8),
		COLORS.coneOrange,
		Enum.Material.SmoothPlastic,
		0,
		true,
		false
	)
	-- 평행 주차 2~3대
	local placed = 0
	for i = 0, 2 do
		local px = lot.xMin + 4.5 + i * 7.2
		if px > lot.xMax - 3.2 then
			break
		end
		if
			placeMeshCar(
				ctx,
				parent,
				lot.id,
				placed + 1,
				px,
				cz + 0.3,
				1,
				0,
				h + i * 31,
				false,
				PAD_Y
			)
		then
			placed += 1
		end
	end
end

-- ── 9) 759-7 개방형 셀프세차장 베이 (로드뷰 검증, 상호/로고 없음) ─────────────
local function buildCarwashBays(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	-- 어두운 콘크리트 바닥 + 붉은 세차 베이 3칸 + 흰 구획선
	addBox(
		ctx,
		parent,
		"VacantConcrete",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.concreteDark,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	local bayCount = 3
	local bayW = (w - 3.0) / bayCount
	for i = 0, bayCount - 1 do
		local bx = lot.xMin + 1.5 + (i + 0.5) * bayW
		addBox(
			ctx,
			parent,
			"VacantCarwashBay",
			Vector3.new(bayW - 0.55, 0.014, d - 2.0),
			Vector3.new(bx, PAD_Y + 0.006, cz),
			COLORS.carwashRed,
			Enum.Material.Concrete
		)
		addBox(
			ctx,
			parent,
			"VacantParkingLine",
			Vector3.new(0.11, 0.016, d - 1.8),
			Vector3.new(bx - bayW * 0.5, PAD_Y + 0.008, cz),
			COLORS.lineWhite,
			Enum.Material.SmoothPlastic
		)
	end
	-- 철골 캐노피 기둥 6개 + 반투명 파란 차광 지붕 + 무상표 노란 세차기 2대
	local roofH = 3.35
	for _, pz in { lot.zMin + 1.2, lot.zMax - 1.2 } do
		for i = 0, 2 do
			local px = lot.xMin + 1.6 + i * ((w - 3.2) / 2)
			addBox(
				ctx,
				parent,
				"VacantCarwashPost",
				Vector3.new(0.16, roofH, 0.16),
				Vector3.new(px, PAD_Y + roofH * 0.5, pz),
				COLORS.carwashSteel,
				Enum.Material.Metal,
				0,
				true,
				true
			)
		end
		addBox(
			ctx,
			parent,
			"VacantCarwashBeam",
			Vector3.new(w - 2.6, 0.16, 0.16),
			Vector3.new(cx, PAD_Y + roofH, pz),
			COLORS.carwashSteel,
			Enum.Material.Metal
		)
	end
	addBox(
		ctx,
		parent,
		"VacantCarwashRoof",
		Vector3.new(w - 2.2, 0.08, d - 1.8),
		Vector3.new(cx, PAD_Y + roofH + 0.08, cz),
		COLORS.carwashRoof,
		Enum.Material.SmoothPlastic,
		0,
		false,
		true,
		nil,
		0.25
	)
	for i = 0, 1 do
		local kx = lot.xMin + 1.5 + (i + 1) * bayW
		addBox(
			ctx,
			parent,
			"VacantCarwashKiosk",
			Vector3.new(0.42, 1.35, 0.36),
			Vector3.new(kx, PAD_Y + 0.68, cz),
			COLORS.carwashKiosk,
			Enum.Material.Metal,
			0,
			true,
			false
		)
	end
	-- 세차 대기/이용 차량 1~2대
	placeMeshCar(
		ctx,
		parent,
		lot.id,
		1,
		lot.xMin + 1.5 + bayW * 0.5,
		cz,
		0,
		1,
		h + 11,
		false,
		PAD_Y
	)
	placeMeshCar(
		ctx,
		parent,
		lot.id,
		2,
		lot.xMin + 1.5 + bayW * 2.5,
		cz,
		0,
		-1,
		h + 29,
		false,
		PAD_Y
	)
end

-- ── 10) 759-10 개방형 황토·회색 자갈 공터 + 동북측 녹색 철망만 (로드뷰 검증) ──
local function buildGravelBackGreenFence(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelWarm,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 동측·북측 산자락 경계에만 용접 녹색 철망 울타리 (남·서측 완전 개방, vh7AbQwQlBLe5raybuqMoA 실측)
	placeWeldedRun(
		ctx,
		parent,
		ctx.protos.greenMesh,
		ctx.protos.greenMeshOffset,
		COLORS.fenceGreen,
		1.2,
		lot.xMax - 0.25,
		lot.zMin + 0.25,
		lot.xMax - 0.25,
		lot.zMax - 0.25,
		PAD_Y
	)
	placeWeldedRun(
		ctx,
		parent,
		ctx.protos.greenMesh,
		ctx.protos.greenMeshOffset,
		COLORS.fenceGreen,
		1.2,
		lot.xMin + 0.4,
		lot.zMin + 0.25,
		lot.xMax - 0.25,
		lot.zMin + 0.25,
		PAD_Y
	)

	-- 주차 차량 3대 (포터/SUV/승합 등 실물 반영)
	placeMeshCar(ctx, parent, lot.id, 1, lot.xMax - 4.2, lot.zMax - 5.2, -1, 0, h + 5, true, PAD_Y)
	placeMeshCar(ctx, parent, lot.id, 2, lot.xMax - 4.2, cz - 1.6, -1, 0, h + 19, true, PAD_Y)
	placeMeshCar(
		ctx,
		parent,
		lot.id,
		3,
		lot.xMin + 3.6,
		lot.zMax - 4.8,
		0,
		-1,
		h + 37,
		false,
		PAD_Y
	)

	-- 동측 경계 5월 활엽수 2그루 + 철망 발치 잡초
	addRealTree(ctx, parent, lot.xMax - 1.1, lot.zMin + 2.2, 6.2, "Tree_Deciduous", 1.1, PAD_Y)
	addRealTree(ctx, parent, lot.xMax - 1.1, lot.zMax - 1.8, 5.8, "Tree_Deciduous", 3.4, PAD_Y)
	for i = 1, 4 do
		addWeedTuft(ctx, parent, lot.xMax - 0.65, lot.zMin + 2.5 + i * 3.5, h, i)
	end
end

-- ── 11) 759-3 모텔 옆 개방형 자갈/아스팔트 주차장 + 도로변 석재 화단 (로드뷰 검증) ──
local function buildOpenMotelParking(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.concreteDark,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 서측 충효로 변 낮은 석재 화단 담 + 5월 관목/활엽수 (8BLOLYXAMyZ3Qaa-g4dLiw 실측)
	addBox(
		ctx,
		parent,
		"VacantStoneWall",
		Vector3.new(0.32, 0.58, d - 6.0),
		Vector3.new(lot.xMin + 0.24, PAD_Y + 0.29, cz - 1.0),
		COLORS.stoneWall,
		Enum.Material.Slate,
		0,
		true,
		false
	)
	addRealTree(ctx, parent, lot.xMin + 1.6, lot.zMin + 4.0, 5.4, "Tree_Deciduous", 0.8, PAD_Y)
	for i = 1, 5 do
		addWeedTuft(ctx, parent, lot.xMin + 0.8, lot.zMin + 3.0 + i * 5.0, h, i)
	end

	-- 주차 차량 3~4대
	local placed = 0
	for i = 0, 3 do
		local bz = lot.zMin + 6.5 + i * 6.4
		if bz > lot.zMax - 3.0 then
			break
		end
		if
			placeMeshCar(
				ctx,
				parent,
				lot.id,
				placed + 1,
				cx + 1.0,
				bz,
				0,
				1,
				h + i * 41,
				false,
				PAD_Y
			)
		then
			placed += 1
		end
	end
end

-- ── 12) 253-2 개방형 상가 콘크리트 주차 통로 + 양끝 벽돌 포장 (로드뷰 검증) ──
local function buildOpenCommercialLot(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantConcrete",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.concrete,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	-- 동·서 도로 진입부 붉은 벽돌 포장 띠 (LcYfNsM2WLW4SIrrRKuMmQ / aUkbN3aKyFgTG5ePSyYeVg 실측)
	addBox(
		ctx,
		parent,
		"VacantBrickApron",
		Vector3.new(2.2, 0.016, d - 0.4),
		Vector3.new(lot.xMin + 1.2, PAD_Y + 0.006, cz),
		COLORS.brickPaver,
		Enum.Material.Brick
	)
	addBox(
		ctx,
		parent,
		"VacantBrickApron",
		Vector3.new(2.2, 0.016, d - 0.4),
		Vector3.new(lot.xMax - 1.2, PAD_Y + 0.006, cz),
		COLORS.brickPaver,
		Enum.Material.Brick
	)
	-- 주차 차량 3대 + 남측 벽면 활엽수/풀포기
	for i = 0, 2 do
		local px = lot.xMin + 5.2 + i * 7.2
		if px <= lot.xMax - 3.6 then
			placeMeshCar(ctx, parent, lot.id, i + 1, px, cz - 0.6, 1, 0, h + i * 31, false, PAD_Y)
		end
	end
	addRealTree(ctx, parent, lot.xMin + 4.0, lot.zMax - 1.1, 4.8, "Tree_Deciduous", 2.0, PAD_Y)
	addWeedTuft(ctx, parent, lot.xMin + 2.4, lot.zMax - 0.7, h, 1)
	addWeedTuft(ctx, parent, lot.xMax - 2.4, lot.zMax - 0.7, h, 2)
end

-- ── 13) 775-10 언덕 녹지 + 벽돌 주차장 + 노후 흰 컨테이너 (로드뷰 검증) ───────
local function buildHillsideContainerApron(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	-- 서측 절반: 벽돌/자갈 주차 포장, 동측 절반: 5월 언덕 녹지 (yRdp9SrBwb1M9XQGzTmbjw 실측)
	addBox(
		ctx,
		parent,
		"VacantBrickApron",
		Vector3.new(w * 0.5, PAD_THICK, d),
		Vector3.new(lot.xMin + w * 0.25, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.brickPaver,
		Enum.Material.Brick,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w * 0.5, PAD_THICK, d),
		Vector3.new(lot.xMax - w * 0.25, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.grassMay,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 북측 노후 흰색 창고 컨테이너(무상표)
	addBox(
		ctx,
		parent,
		"VacantContainer",
		Vector3.new(2.4, 2.45, 5.6),
		Vector3.new(cx - 0.5, PAD_Y + 1.22, lot.zMin + 7.0),
		COLORS.containerWhite,
		Enum.Material.Metal,
		0,
		true,
		true
	)
	addBox(
		ctx,
		parent,
		"VacantContainerTrim",
		Vector3.new(2.44, 0.22, 5.64),
		Vector3.new(cx - 0.5, PAD_Y + 0.14, lot.zMin + 7.0),
		COLORS.containerRust,
		Enum.Material.Metal
	)
	-- 주차 차량 2대 (승합/화물 포함)
	placeMeshCar(ctx, parent, lot.id, 1, lot.xMin + 2.0, cz - 4.0, 0, 1, h + 7, true, PAD_Y)
	placeMeshCar(ctx, parent, lot.id, 2, lot.xMin + 2.0, cz + 8.0, 0, -1, h + 23, true, PAD_Y)
	-- 동측 언덕 5월 활엽수 3그루 + 잡초
	addRealTree(ctx, parent, lot.xMax - 1.5, lot.zMin + 14.0, 6.8, "Tree_Deciduous", 0.4, PAD_Y)
	addRealTree(ctx, parent, lot.xMax - 1.5, cz, 7.2, "Tree_Deciduous", 2.3, PAD_Y)
	addRealTree(ctx, parent, lot.xMax - 1.5, lot.zMax - 10.0, 6.2, "Tree_Deciduous", 4.1, PAD_Y)
	for i = 1, 5 do
		addWeedTuft(ctx, parent, lot.xMax - 1.2, lot.zMin + 5.0 + i * 9.0, h, i)
	end
end

-- ── 14) 234-1 붉은 벽돌 담장 마당 + 5월 활엽수 (로드뷰 검증, 현수막 없음) ────
local function buildRedBrickWallYard(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantConcrete",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.concrete,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w - 1.6, 0.02, math.max(1.8, d * 0.45)),
		Vector3.new(cx, PAD_Y + 0.008, lot.zMax - math.max(1.2, d * 0.28)),
		COLORS.grassMay,
		Enum.Material.Grass
	)
	-- 남측 강남2길 변 붉은 벽돌 담장 (높이 1.95m + 기둥 + 석재 두겁돌, 654aWiJyCV50LehMbV49Cg 실측)
	local wallH = 1.95
	local wallZ = lot.zMax - 0.22
	addBox(
		ctx,
		parent,
		"VacantBrickWall",
		Vector3.new(w - 0.3, wallH, 0.28),
		Vector3.new(cx, PAD_Y + wallH * 0.5, wallZ),
		COLORS.redBrickWall,
		Enum.Material.Brick,
		0,
		true,
		true
	)
	addBox(
		ctx,
		parent,
		"VacantWallCoping",
		Vector3.new(w - 0.2, 0.09, 0.36),
		Vector3.new(cx, PAD_Y + wallH + 0.045, wallZ),
		COLORS.stoneCoping,
		Enum.Material.Concrete
	)
	local piers = math.clamp(math.floor(w / 5.5) + 1, 3, 7)
	for i = 0, piers - 1 do
		local px = lot.xMin + 0.3 + (i * (w - 0.6)) / math.max(1, piers - 1)
		addBox(
			ctx,
			parent,
			"VacantBrickPier",
			Vector3.new(0.40, wallH + 0.14, 0.40),
			Vector3.new(px, PAD_Y + (wallH + 0.14) * 0.5, wallZ),
			COLORS.redBrickWall,
			Enum.Material.Brick,
			0,
			true,
			true
		)
	end
	-- 담장 뒤 5월 활엽수 3그루 + 풀포기
	addRealTree(ctx, parent, lot.xMin + 5.0, cz - 0.5, 6.2, "Tree_Deciduous", 0.6, PAD_Y)
	addRealTree(ctx, parent, cx, cz - 0.6, 5.6, "Tree_Deciduous", 2.4, PAD_Y)
	addRealTree(ctx, parent, lot.xMax - 5.0, cz - 0.5, 6.4, "Tree_Deciduous", 4.2, PAD_Y)
	for i = 1, 4 do
		addWeedTuft(ctx, parent, lot.xMin + 3.0 + i * 6.5, wallZ - 0.6, h, i)
	end
end

-- ── 15) 242-8 빌라 사이 개방형 잔디·자갈 띠 공터 (로드뷰 검증) ────────────────
local function buildGrassGravelStrip(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.grassMay,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 중앙 자갈 흙 패치 + 남측 도로변 낮은 연석 (EIkIT1EN6flSbCy0KvYaew 실측, 울타리 없음)
	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w * 0.48, 0.016, d * 0.72),
		Vector3.new(cx, PAD_Y + 0.006, cz + 1.0),
		COLORS.gravelPale,
		Enum.Material.Pebble
	)
	addBox(
		ctx,
		parent,
		"VacantCurb",
		Vector3.new(w - 0.3, 0.13, 0.24),
		Vector3.new(cx, PAD_Y + 0.065, lot.zMax - 0.16),
		COLORS.curbGrey,
		Enum.Material.Concrete,
		0,
		true,
		false
	)
	addRealTree(ctx, parent, cx + 0.6, cz - 4.0, 4.0, "Tree_Deciduous", 1.5, PAD_Y)
	for i = 1, 6 do
		local wx = lot.xMin + 0.9 + ((i % 2) * (w - 1.8))
		local wz = lot.zMin + 3.0 + (i - 1) * ((d - 6.0) / 5)
		addWeedTuft(ctx, parent, wx, wz, h, i)
	end
end

-- ── 16) 759-10 부속 자갈 패드 / 산83임 말뚝 초지 ─────────────────────────────
local function buildOpenGravelPad(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5
	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelWarm,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	addWeedTuft(ctx, parent, lot.xMin + 0.6, lot.zMin + 0.6, h, 1)
	addWeedTuft(ctx, parent, lot.xMax - 0.6, lot.zMax - 0.6, h, 2)
end

local function buildStakedGrassField(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5
	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.grassDry,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 경계 노랑/검정 말뚝 3개 + 블록 1개 + 풀/갈대 포기 (kaUbq-FQ48rWlerh84p-dw 실측)
	for i = 0, 2 do
		local sx = lot.xMin + 0.8 + i * ((w - 1.6) / 2)
		addBox(
			ctx,
			parent,
			"VacantStake",
			Vector3.new(0.06, 0.85, 0.06),
			Vector3.new(sx, PAD_Y + 0.42, lot.zMin + 0.4),
			if i % 2 == 0 then COLORS.stakeYellow else COLORS.stakeBlack,
			Enum.Material.Wood
		)
	end
	addBox(
		ctx,
		parent,
		"VacantBlockStack",
		Vector3.new(0.75, 0.34, 0.45),
		Vector3.new(cx, PAD_Y + 0.17, lot.zMax - 0.7),
		COLORS.concreteBlock,
		Enum.Material.Concrete,
		8,
		true,
		false
	)
	addReedClump(ctx, parent, lot.xMin + 1.2, cz, h, 1)
	addWeedTuft(ctx, parent, lot.xMax - 1.0, cz + 0.4, h, 2)
end

-- ── 17) 완충녹지·임야·농지 가장자리 띠 (공/임/답 34개, 초경량 4~7파트) ─────────
local function buildBufferGreenStrip(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGrass",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, GREEN_PAD_Y - PAD_THICK * 0.5, cz),
		if h % 2 == 0 then COLORS.grassMay else COLORS.grassOlive,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 긴 변 한쪽 낮은 화강석 경계 연석
	if w >= d then
		addBox(
			ctx,
			parent,
			"VacantCurb",
			Vector3.new(w - 0.2, 0.12, 0.18),
			Vector3.new(cx, GREEN_PAD_Y + 0.06, lot.zMin + 0.12),
			COLORS.curbGrey,
			Enum.Material.Concrete,
			0,
			true,
			false
		)
	else
		addBox(
			ctx,
			parent,
			"VacantCurb",
			Vector3.new(0.18, 0.12, d - 0.2),
			Vector3.new(lot.xMin + 0.12, GREEN_PAD_Y + 0.06, cz),
			COLORS.curbGrey,
			Enum.Material.Concrete,
			0,
			true,
			false
		)
	end
	-- 자연 풀포기 2~3개
	addWeedTuft(
		ctx,
		parent,
		lot.xMin + math.min(1.0, w * 0.25),
		lot.zMin + math.min(1.0, d * 0.25),
		h,
		1,
		GREEN_PAD_Y
	)
	addWeedTuft(
		ctx,
		parent,
		lot.xMax - math.min(1.0, w * 0.25),
		lot.zMax - math.min(1.0, d * 0.25),
		h,
		2,
		GREEN_PAD_Y
	)
	-- 넓은 녹지 띠(>= 60m², 최소폭 >= 4m)에는 5월 실제 수목 1~2그루
	if lot.areaM2 >= 60 and math.min(w, d) >= 4.0 then
		local species = if h % 3 == 0 then "Tree_Pine" else "Tree_Deciduous"
		addRealTree(ctx, parent, cx, cz, 4.8 + (h % 3) * 0.6, species, (h % 6) * 1.0, GREEN_PAD_Y)
		if lot.areaM2 >= 110 and math.max(w, d) >= 16 then
			local dx = if w >= d then w * 0.28 else 0
			local dz = if w >= d then 0 else d * 0.28
			addRealTree(
				ctx,
				parent,
				cx - dx,
				cz - dz,
				4.4 + ((h + 1) % 3) * 0.5,
				"Tree_Deciduous",
				((h + 2) % 6) * 1.0,
				GREEN_PAD_Y
			)
		end
	end
end

-- ── 17b) 숲·임야·산자락 바닥 녹지 (forest_floor_grove, D3 초경량 7~10파트) ─────
local function buildForestFloorGrove(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5
	local minSpan = math.min(w, d)
	local maxSpan = math.max(w, d)

	-- 5월 깊은 숲 바닥(이끼·하층 초본)
	addBox(
		ctx,
		parent,
		"VacantForestFloor",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, GREEN_PAD_Y - PAD_THICK * 0.5, cz),
		if h % 2 == 0 then COLORS.mossGreen else COLORS.grassMay,
		Enum.Material.LeafyGrass,
		0,
		true,
		false
	)
	-- 솔잎·부엽토 패치(비충돌 얇은 덮개, Z-fighting 방지 +0.006m)
	addBox(
		ctx,
		parent,
		"VacantPineNeedle",
		Vector3.new(w * 0.58, 0.016, d * 0.56),
		Vector3.new(cx + ((h % 3) - 1) * w * 0.08, GREEN_PAD_Y + 0.005, cz),
		COLORS.pineNeedle,
		Enum.Material.Ground
	)
	-- 자연 화강석 조경 바위 1~2개
	local rockS = math.clamp(minSpan * 0.16, 0.65, 1.35)
	addBox(
		ctx,
		parent,
		"VacantBoulder",
		Vector3.new(rockS * 1.25, rockS * 0.62, rockS),
		Vector3.new(
			lot.xMin + math.min(2.2, w * 0.28),
			GREEN_PAD_Y + rockS * 0.26,
			lot.zMin + math.min(2.2, d * 0.28)
		),
		if h % 2 == 0 then COLORS.rockGrey else COLORS.rockDark,
		Enum.Material.Rock,
		(h % 70) - 35,
		true,
		false
	)
	if lot.areaM2 >= 130 and minSpan >= 5.5 then
		local rockS2 = math.clamp(minSpan * 0.13, 0.6, 1.1)
		addBox(
			ctx,
			parent,
			"VacantBoulder",
			Vector3.new(rockS2 * 1.1, rockS2 * 0.55, rockS2 * 0.9),
			Vector3.new(
				lot.xMax - math.min(2.4, w * 0.26),
				GREEN_PAD_Y + rockS2 * 0.24,
				lot.zMax - math.min(2.4, d * 0.26)
			),
			COLORS.rockGrey,
			Enum.Material.Rock,
			((h * 3) % 80) - 40,
			true,
			false
		)
	end
	-- 용접 자연 풀/갈대 포기 2~3개 (구형 관목 절대 금지)
	addWeedTuft(
		ctx,
		parent,
		lot.xMin + math.min(1.4, w * 0.24),
		lot.zMax - math.min(1.4, d * 0.24),
		h,
		1,
		GREEN_PAD_Y
	)
	addWeedTuft(
		ctx,
		parent,
		lot.xMax - math.min(1.4, w * 0.24),
		lot.zMin + math.min(1.4, d * 0.24),
		h,
		2,
		GREEN_PAD_Y
	)
	if lot.areaM2 >= 90 then
		addReedClump(
			ctx,
			parent,
			cx + (if w >= d then w * 0.14 else 0),
			cz + (if w >= d then 0 else d * 0.14),
			h,
			3,
			GREEN_PAD_Y
		)
	end
	-- 5월 소나무·활엽수(MeshTemplates 1파트) 1~3그루
	if minSpan >= 3.8 then
		local treeCount = if lot.areaM2 >= 180 and maxSpan >= 20
			then 3
			elseif lot.areaM2 >= 95 and maxSpan >= 12 then 2
			else 1
		for i = 1, treeCount do
			local frac = if treeCount == 1 then 0 else ((i - 0.5) / treeCount - 0.5) * 0.66
			local tx = cx
				+ (if w >= d then frac * w else ((i % 2) * 2 - 1) * math.min(1.2, w * 0.18))
			local tz = cz
				+ (if w >= d then ((i % 2) * 2 - 1) * math.min(1.2, d * 0.18) else frac * d)
			local species = if (h + i) % 3 == 0 then "Tree_Deciduous" else "Tree_Pine"
			local heightM = math.clamp(5.2 + ((h + i * 7) % 4) * 0.75, 4.8, 8.0)
			addRealTree(
				ctx,
				parent,
				tx,
				tz,
				heightM,
				species,
				((h + i * 2) % 6) * 1.05,
				GREEN_PAD_Y
			)
		end
	end
end

-- ── 17d) 공원 가장자리·완충 녹도 정원 (park_verge_garden, D3 초경량 7~11파트) ───
local function buildParkVergeGarden(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5
	local minSpan = math.min(w, d)
	local maxSpan = math.max(w, d)

	-- 5월 공원 잔디 바닥
	addBox(
		ctx,
		parent,
		"VacantParkGrass",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, GREEN_PAD_Y - PAD_THICK * 0.5, cz),
		if h % 2 == 0 then COLORS.grassMay else COLORS.cloverLight,
		Enum.Material.Grass,
		0,
		true,
		false
	)
	-- 클로버/이끼 자연 지피 패치(비충돌 얇은 덮개)
	addBox(
		ctx,
		parent,
		"VacantMossPatch",
		Vector3.new(w * 0.52, 0.014, d * 0.52),
		Vector3.new(cx, GREEN_PAD_Y + 0.005, cz),
		if h % 3 == 0 then COLORS.pineNeedle else COLORS.mossGreen,
		if h % 3 == 0 then Enum.Material.Ground else Enum.Material.LeafyGrass
	)
	-- 긴 변 한쪽 낮은 화강석 경계 연석
	if w >= d then
		addBox(
			ctx,
			parent,
			"VacantCurb",
			Vector3.new(w - 0.25, 0.12, 0.18),
			Vector3.new(cx, GREEN_PAD_Y + 0.06, lot.zMin + 0.12),
			COLORS.curbGrey,
			Enum.Material.Concrete,
			0,
			true,
			false
		)
	else
		addBox(
			ctx,
			parent,
			"VacantCurb",
			Vector3.new(0.18, 0.12, d - 0.25),
			Vector3.new(lot.xMin + 0.12, GREEN_PAD_Y + 0.06, cz),
			COLORS.curbGrey,
			Enum.Material.Concrete,
			0,
			true,
			false
		)
	end
	-- 자연 조경석 1개 (폭 >= 4.5m)
	if minSpan >= 4.5 then
		local rs = math.clamp(minSpan * 0.13, 0.55, 1.05)
		addBox(
			ctx,
			parent,
			"VacantBoulder",
			Vector3.new(rs * 1.2, rs * 0.52, rs * 0.9),
			Vector3.new(
				lot.xMax - math.min(1.8, w * 0.24),
				GREEN_PAD_Y + rs * 0.22,
				lot.zMax - math.min(1.8, d * 0.24)
			),
			COLORS.rockGrey,
			Enum.Material.Rock,
			(h % 50) - 25,
			true,
			false
		)
	end
	-- 넓은 선형 공원 녹도(>= 135m², 폭 >= 6m)에는 목재 공원 벤치 1개 + 디딤석 3장 (637-35공·에버빌3/드림파크 녹도)
	if lot.areaM2 >= 135 and minSpan >= 6.0 and canAdd(ctx, 6) then
		local rotY = if w >= d then 0 else 90
		local bx = cx + (if w >= d then 0 else -minSpan * 0.20)
		local bz = cz + (if w >= d then -minSpan * 0.20 else 0)
		addBox(
			ctx,
			parent,
			"VacantParkBench",
			Vector3.new(1.75, 0.09, 0.46),
			Vector3.new(bx, GREEN_PAD_Y + 0.43, bz),
			COLORS.benchWood,
			Enum.Material.Wood,
			rotY,
			true,
			false
		)
		addBox(
			ctx,
			parent,
			"VacantParkBenchFrame",
			Vector3.new(1.55, 0.38, 0.38),
			Vector3.new(bx, GREEN_PAD_Y + 0.19, bz),
			COLORS.benchMetal,
			Enum.Material.Metal,
			rotY,
			true,
			false
		)
		for s = -1, 1 do
			local sx = cx + (if w >= d then s * 2.2 else minSpan * 0.16)
			local sz = cz + (if w >= d then minSpan * 0.16 else s * 2.2)
			addBox(
				ctx,
				parent,
				"VacantStepStone",
				Vector3.new(0.85, 0.02, 0.58),
				Vector3.new(sx, GREEN_PAD_Y + 0.008, sz),
				COLORS.stepStone,
				Enum.Material.Granite,
				rotY
			)
		end
	end
	-- 용접 5월 풀포기 2~3개
	addWeedTuft(
		ctx,
		parent,
		lot.xMin + math.min(1.1, w * 0.22),
		lot.zMin + math.min(1.1, d * 0.22),
		h,
		1,
		GREEN_PAD_Y
	)
	addWeedTuft(
		ctx,
		parent,
		lot.xMax - math.min(1.1, w * 0.22),
		lot.zMax - math.min(1.1, d * 0.22),
		h,
		2,
		GREEN_PAD_Y
	)
	-- 5월 그늘목 1~3그루(MeshTemplates 1파트)
	if lot.areaM2 >= 55 and minSpan >= 4.0 then
		local treeCount = if lot.areaM2 >= 170 and maxSpan >= 22
			then 3
			elseif lot.areaM2 >= 100 and maxSpan >= 14 then 2
			else 1
		for i = 1, treeCount do
			local frac = if treeCount == 1 then 0 else ((i - 0.5) / treeCount - 0.5) * 0.68
			local tx = cx + (if w >= d then frac * w else 0)
			local tz = cz + (if w >= d then 0 else frac * d)
			local species = if (h + i) % 2 == 0 then "Tree_Pine" else "Tree_Deciduous"
			local heightM = math.clamp(4.9 + ((h + i * 5) % 4) * 0.65, 4.6, 7.2)
			addRealTree(ctx, parent, tx, tz, heightM, species, ((h + i * 3) % 6) * 1.0, GREEN_PAD_Y)
		end
	end
end

-- ── 17e) 골목 안 소형 자갈 포켓 공터 (gravel_pocket_lot, D3) ──────────────────
local function buildGravelPocketLot(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantGravel",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		COLORS.gravelPale,
		Enum.Material.Pebble,
		0,
		true,
		false
	)
	-- 뒤쪽 낮은 콘크리트 연석 + 차막이 2개
	if w >= d then
		addBox(
			ctx,
			parent,
			"VacantCurb",
			Vector3.new(w - 0.3, 0.13, 0.22),
			Vector3.new(cx, PAD_Y + 0.065, lot.zMin + 0.15),
			COLORS.curbGrey,
			Enum.Material.Concrete,
			0,
			true,
			false
		)
		for _, sx in { -1.8, 1.8 } do
			addBox(
				ctx,
				parent,
				"VacantWheelStop",
				Vector3.new(1.5, 0.11, 0.16),
				Vector3.new(cx + sx, PAD_Y + 0.055, lot.zMin + 1.05),
				COLORS.wheelStop,
				Enum.Material.Concrete,
				0,
				true,
				false
			)
		end
	else
		addBox(
			ctx,
			parent,
			"VacantCurb",
			Vector3.new(0.22, 0.13, d - 0.3),
			Vector3.new(lot.xMin + 0.15, PAD_Y + 0.065, cz),
			COLORS.curbGrey,
			Enum.Material.Concrete,
			0,
			true,
			false
		)
		for _, sz in { -1.8, 1.8 } do
			addBox(
				ctx,
				parent,
				"VacantWheelStop",
				Vector3.new(0.16, 0.11, 1.5),
				Vector3.new(lot.xMin + 1.05, PAD_Y + 0.055, cz + sz),
				COLORS.wheelStop,
				Enum.Material.Concrete,
				0,
				true,
				false
			)
		end
	end
	if math.min(w, d) >= 6.0 then
		placeMeshCar(
			ctx,
			parent,
			lot.id,
			1,
			cx,
			cz,
			if w >= d then 0 else 1,
			if w >= d then 1 else 0,
			h + 19,
			false,
			PAD_Y
		)
	end
	addWeedTuft(ctx, parent, lot.xMin + 0.65, lot.zMax - 0.65, h, 1)
	addWeedTuft(ctx, parent, lot.xMax - 0.65, lot.zMax - 0.65, h, 2)
end

-- ── 18) 상가 뒤·사이 마당 (65개, 마당당 8~9파트 초경량 구성) ─────────────────
local function buildShophouseYard(
	ctx: BuildCtx,
	parent: Instance,
	lot: VacantLotData.VacantLot,
	h: number
)
	local w = lot.xMax - lot.xMin
	local d = lot.zMax - lot.zMin
	local cx = (lot.xMin + lot.xMax) * 0.5
	local cz = (lot.zMin + lot.zMax) * 0.5

	addBox(
		ctx,
		parent,
		"VacantConcrete",
		Vector3.new(w, PAD_THICK, d),
		Vector3.new(cx, PAD_Y - PAD_THICK * 0.5, cz),
		if h % 3 == 0 then COLORS.concreteDark else COLORS.concrete,
		Enum.Material.Concrete,
		0,
		true,
		false
	)

	-- 에어컨 실외기(가장자리 안쪽 배치, 보도·차도·건물 위는 자동 생략)
	local edgeX = lot.xMin + math.min(0.85, w * 0.25)
	local edgeZ = lot.zMin + math.min(0.85, d * 0.25)
	if not isPavedOrBlocked(ctx, edgeX, edgeZ) then
		addBox(
			ctx,
			parent,
			"VacantAC",
			Vector3.new(0.76, 0.56, 0.30),
			Vector3.new(edgeX, PAD_Y + 0.28, edgeZ),
			COLORS.acBody,
			Enum.Material.Metal,
			0,
			true,
			false
		)
		addBox(
			ctx,
			parent,
			"VacantACGrille",
			Vector3.new(0.42, 0.40, 0.32),
			Vector3.new(edgeX - 0.08, PAD_Y + 0.28, edgeZ),
			COLORS.acGrille,
			Enum.Material.Metal
		)
	end

	-- 스티로폼 화분(용접 5월 풀포기) 또는 배달/보관 플라스틱 박스
	local px = lot.xMax - math.min(0.9, w * 0.25)
	local pz = lot.zMin + math.min(0.9, d * 0.25)
	if not isPavedOrBlocked(ctx, px, pz) then
		if h % 2 == 0 then
			addBox(
				ctx,
				parent,
				"VacantPlanter",
				Vector3.new(0.56, 0.32, 0.40),
				Vector3.new(px, PAD_Y + 0.16, pz),
				COLORS.styrofoam,
				Enum.Material.SmoothPlastic,
				5,
				true,
				false
			)
			addWeedTuft(ctx, parent, px, pz, h, 9, PAD_Y + 0.31)
		else
			local cCol = if h % 3 == 0 then COLORS.crateBlue else COLORS.crateGreen
			addBox(
				ctx,
				parent,
				"VacantCrate",
				Vector3.new(0.52, 0.32, 0.40),
				Vector3.new(px, PAD_Y + 0.16, pz),
				cCol,
				Enum.Material.SmoothPlastic,
				-6,
				true,
				false
			)
			addBox(
				ctx,
				parent,
				"VacantCrate",
				Vector3.new(0.50, 0.30, 0.38),
				Vector3.new(px, PAD_Y + 0.47, pz),
				COLORS.crateRed,
				Enum.Material.SmoothPlastic,
				4,
				false,
				false
			)
		end
	end

	-- 넓은 마당(>= 45m²)에는 가스통 1조 추가
	if lot.areaM2 >= 45 and canAdd(ctx, 3) then
		local gx = lot.xMin + math.min(1.0, w * 0.28)
		local gz = lot.zMax - math.min(0.95, d * 0.28)
		if not isPavedOrBlocked(ctx, gx, gz) then
			local cyl = addBox(
				ctx,
				parent,
				"VacantGasCylinder",
				Vector3.new(1.05, 0.32, 0.32),
				Vector3.new(gx, PAD_Y + 0.52, gz),
				COLORS.gasCylinder,
				Enum.Material.Metal,
				0,
				true,
				false,
				Enum.PartType.Cylinder
			)
			if cyl then
				cyl.CFrame = CFrame.new(Vector3.new(gx, PAD_Y + 0.52, gz) * SPM)
					* CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end

	-- 벽 가장자리 자연 잡초 2포기(용접 1파트)
	addWeedTuft(ctx, parent, lot.xMin + 0.42, lot.zMax - 0.42, h, 1)
	addWeedTuft(ctx, parent, lot.xMax - 0.42, lot.zMax - 0.42, h, 2)
end

-- 공터·완충녹지·상가 마당 전체를 parent 아래에 생성한다(1줄 연동: VacantLots.build(folder)).
function VacantLots.build(parent: Instance): (Model, number)
	local existing = parent:FindFirstChild("VacantLots")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Model")
	root.Name = "VacantLots"
	root.Parent = parent

	local uploadedCarKinds: { Vehicles.VehicleKind } = {}
	local passengerCarKinds: { Vehicles.VehicleKind } = {}
	for _, k in CAR_KINDS_POOL do
		if Vehicles.templateNameFor(k, 3) ~= nil then
			table.insert(uploadedCarKinds, k)
			if k ~= "porter" then
				table.insert(passengerCarKinds, k)
			end
		end
	end

	local protos = buildProtos(root)

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { root }
	rayParams.IgnoreWater = true

	local ctx: BuildCtx = {
		total = 0,
		cars = 0,
		trees = 0,
		budget = PART_BUDGET,
		uploadedCarKinds = uploadedCarKinds,
		passengerCarKinds = passengerCarKinds,
		protos = protos,
		rayParams = rayParams,
	}

	local builtLots = 0
	for _, lot in VacantLotData do
		if not canAdd(ctx, 4) then
			break
		end
		local cx = (lot.xMin + lot.xMax) * 0.5
		local cz = (lot.zMin + lot.zMax) * 0.5
		if not DistrictBounds.contains(cx, cz, 0.2) then
			continue
		end

		local lotModel = Instance.new("Model")
		lotModel.Name = "Vacant_" .. lot.id
		lotModel:SetAttribute("jibun", lot.jibun)
		lotModel:SetAttribute("treatment", lot.treatment)
		lotModel:SetAttribute("variant", lot.variant)
		lotModel:SetAttribute("verified", lot.verified)
		lotModel.Parent = root

		local h = hashId(lot.id)
		local v = lot.variant
		if v == "open_plaza_parking" then
			buildOpenPlazaParking(ctx, lotModel, lot, h)
		elseif v == "meadow_berm_parking" then
			buildMeadowBermParking(ctx, lotModel, lot, h)
		elseif v == "open_side_yard" then
			buildOpenSideYard(ctx, lotModel, lot, h)
		elseif v == "open_mulch_garden" then
			buildOpenMulchGarden(ctx, lotModel, lot, h)
		elseif v == "lawn_garden_hoophouse" then
			buildLawnGardenHoophouse(ctx, lotModel, lot, h)
		elseif v == "half_reeds_gravel" then
			buildHalfReedsGravel(ctx, lotModel, lot, h)
		elseif v == "open_gravel_backrow" then
			buildOpenGravelBackrow(ctx, lotModel, lot, h)
		elseif v == "narrow_gravel_alley" then
			buildNarrowGravelAlley(ctx, lotModel, lot, h)
		elseif v == "carwash_bays" then
			buildCarwashBays(ctx, lotModel, lot, h)
		elseif v == "gravel_back_green_fence" then
			buildGravelBackGreenFence(ctx, lotModel, lot, h)
		elseif v == "open_motel_parking" then
			buildOpenMotelParking(ctx, lotModel, lot, h)
		elseif v == "open_commercial_lot" then
			buildOpenCommercialLot(ctx, lotModel, lot, h)
		elseif v == "hillside_container_apron" then
			buildHillsideContainerApron(ctx, lotModel, lot, h)
		elseif v == "red_brick_wall_yard" then
			buildRedBrickWallYard(ctx, lotModel, lot, h)
		elseif v == "grass_gravel_strip" then
			buildGrassGravelStrip(ctx, lotModel, lot, h)
		elseif v == "open_gravel_pad" then
			buildOpenGravelPad(ctx, lotModel, lot, h)
		elseif v == "staked_grass_field" then
			buildStakedGrassField(ctx, lotModel, lot, h)
		elseif v == "buffer_green_strip" then
			buildBufferGreenStrip(ctx, lotModel, lot, h)
		elseif v == "forest_floor_grove" then
			buildForestFloorGrove(ctx, lotModel, lot, h)
		elseif v == "park_verge_garden" then
			buildParkVergeGarden(ctx, lotModel, lot, h)
		elseif v == "gravel_pocket_lot" then
			buildGravelPocketLot(ctx, lotModel, lot, h)
		else
			buildShophouseYard(ctx, lotModel, lot, h)
		end
		builtLots += 1
	end

	destroyProtos(protos)

	root:SetAttribute("lotCount", builtLots)
	root:SetAttribute("partCount", ctx.total)
	root:SetAttribute("carCount", ctx.cars)
	root:SetAttribute("treeCount", ctx.trees)
	root:SetAttribute("budgetMax", 12000)

	return root, ctx.total
end

return VacantLots
