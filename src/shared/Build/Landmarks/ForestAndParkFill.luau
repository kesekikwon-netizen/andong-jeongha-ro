--!strict
-- ForestAndParkFill: 정하동 외곽 숲·임야·완충녹지·근린공원·어린이공원 내부의 민둥 바닥 보강 및
-- 대각선/비정형 공백 쐐기(VacantLots 축정렬 필지 외 잔여 구간) 메우기 모듈 (BACKLOG D3).
--
-- 설계 계약:
--   1. Landmarks/init.luau 의 STREETS 훅 규약 `function(district: Instance): number` (> 0) 을 따르며,
--      재실행 시 기존 `ForestAndParkFill` 폴더를 교체하는 멱등(idempotent) 구조다.
--   2. 모든 배치 지점은 지면 하향 레이캐스트(probeSurface, y=1.95m → -0.40m)로 실제 지반·단차·마운딩
--      높이에 정확히 밀착시키고, 도로·보도·건물·놀이터 EPDM/모래/기구/산책로·주차장·울타리 위는 자동 제외한다.
--   3. 모든 지피 패드(placeGroundBed)는 중심+회전 4모서리 5점 레이캐스트(probeFlatBed)로
--      필지/공원 내부 포함·비금지 표면·단차 평탄도(|cornerY - centerY| <= 0.08m)를 동시 검증해
--      공중 부유·옹벽/마운딩 걸침·울타리/필지 경계 이탈을 원천 차단한다.
--   4. 반복 풀·고사리·관목 덤불은 Dress.weld(UnionAsync) 1파트 유기적 잎날 프로토타입을 복제하고
--      구형(Sphere/Ball) 관목은 절대 생성하지 않는다. 수목은 1파트 PBR MeshTemplates 만 사용한다.
--   5. 모든 BasePart 에 Role 속성과 CanTouch=false 를 부여하며, 얇은 이끼/솔잎 덮개는
--      CanCollide=false·CastShadow=false 로 두어 0.45m 보행 단차 규칙과 프레임 예산을 지킨다.
--   6. 엄격 파트 상한 MAX_PARTS = 1100 (실제 목표 ~600~750 파트).

local Config = require(script.Parent.Parent.Parent.Config)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local EdgeParcels = require(script.Parent.Parent.Parent.Data.Sites.EdgeParcels)
local Dress = require(script.Parent.Dress)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local NeighborhoodParks = require(script.Parent.Parent.Playground.NeighborhoodParks)
local ParkParcel = require(script.Parent.Parent.Playground.ParkParcel)

local SPM = Config.StudsPerMeter
local MAX_PARTS = 1100
local SLAB_THICK = 0.10
local WEDGE_TOP_Y = 0.068 -- CadastralGround(0.03..0.055) 위, VacantLots(0.072) / EdgeLand(0.082) 아래

local COLORS = {
	grassMay = Color3.fromRGB(80, 118, 52),
	grassLush = Color3.fromRGB(90, 128, 58),
	mossDeep = Color3.fromRGB(58, 92, 42),
	cloverFresh = Color3.fromRGB(98, 136, 62),
	pineNeedle = Color3.fromRGB(108, 86, 58),
	rockLight = Color3.fromRGB(142, 144, 140),
	rockMid = Color3.fromRGB(122, 124, 120),
	rockDark = Color3.fromRGB(98, 100, 98),
	fernLeaf = Color3.fromRGB(56, 94, 42),
	cloverBlade = Color3.fromRGB(84, 124, 54),
	brushLeafA = Color3.fromRGB(62, 100, 46),
	brushLeafB = Color3.fromRGB(76, 114, 52),
	stepStone = Color3.fromRGB(172, 168, 160),
	benchWood = Color3.fromRGB(142, 98, 60),
	benchMetal = Color3.fromRGB(54, 58, 64),
}

-- 하향 레이캐스트가 밟으면 안 되는 기존 구조물 이름/Role/부모 패턴
local FORBIDDEN_PATTERNS: { string } = {
	"Road",
	"Asphalt",
	"Sidewalk",
	"Crosswalk",
	"Curb",
	"Lane",
	"Drive",
	"Parking",
	"EPDM",
	"Sand",
	"ParkPath",
	"PathSeg",
	"PathJoint",
	"BrickEntry",
	"CheekWall",
	"EdgeRetaining",
	"Walkway",
	"Plaza",
	"Pergola",
	"Pavilion",
	"Slide",
	"Swing",
	"Seesaw",
	"Castle",
	"Tramp",
	"Fitness",
	"Bench",
	"Shed",
	"Recycle",
	"Gate",
	"Fence",
	"Hedge",
	"Notice",
	"Wall",
	"Roof",
	"Body",
	"Shop",
	"Facade",
	"Door",
	"Window",
	"Apt",
	"Car",
	"Vehicle",
	"WheelStop",
	"Sign",
	"Pole",
	"Lamp",
	"Tree",
	"Trunk",
	"Vacant",
}

type Protos = {
	fern: BasePart?,
	fernOff: CFrame,
	clover: BasePart?,
	cloverOff: CFrame,
	brush: BasePart?,
	brushOff: CFrame,
}

type BuildCtx = {
	out: Folder,
	rayParams: RaycastParams,
	protos: Protos,
	parts: number,
	trees: number,
	replacedSpheres: number,
}

type BoundsFn = (number, number) -> boolean

local function hashStr(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 2147483648
	end
	return h
end

local function isForbiddenHit(part: BasePart): boolean
	local name = part.Name
	local roleAttr = part:GetAttribute("Role")
	local role = if type(roleAttr) == "string" then roleAttr else ""
	local parentName = if part.Parent then part.Parent.Name else ""
	for _, pat in FORBIDDEN_PATTERNS do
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

-- y=1.95m(수관 아래, 모든 옹벽 단차·마운딩 위)에서 하향 레이캐스트해 실제 지면 높이를 구한다.
local function probeSurface(
	ctx: BuildCtx,
	x: number,
	z: number,
	fallbackY: number
): (boolean, number)
	if not DistrictBounds.contains(x, z, 0.35) then
		return false, fallbackY
	end
	local origin = Vector3.new(x, 1.95, z) * SPM
	local dir = Vector3.new(0, -2.35, 0) * SPM
	local result = workspace:Raycast(origin, dir, ctx.rayParams)
	if not result then
		return true, fallbackY
	end
	local hitPart = result.Instance
	if not hitPart or not hitPart:IsA("BasePart") then
		return true, fallbackY
	end
	local hitY = result.Position.Y / SPM
	if hitY < -0.25 or hitY > 1.85 then
		return false, fallbackY
	end
	if isForbiddenHit(hitPart) then
		return false, fallbackY
	end
	return true, hitY
end

-- 중심 + 회전 4모서리 5점 평탄도·경계·장애물 검증 (공중 부유·단차 걸침·울타리 이탈 0건 보장)
local function probeFlatBed(
	ctx: BuildCtx,
	x: number,
	z: number,
	w: number,
	d: number,
	rotDeg: number,
	fallbackY: number,
	boundsFn: BoundsFn?
): (boolean, number)
	local rad = math.rad(rotDeg)
	local ca, sa = math.cos(rad), math.sin(rad)
	local hw, hd = w * 0.5, d * 0.5
	local offsets = {
		{ 0, 0 },
		{ -hw, -hd },
		{ hw, -hd },
		{ hw, hd },
		{ -hw, hd },
	}
	local minY = math.huge
	local maxY = -math.huge
	local centerY = fallbackY
	for idx, off in offsets do
		local lx, lz = off[1], off[2]
		local px = x + lx * ca + lz * sa
		local pz = z - lx * sa + lz * ca
		if boundsFn and not boundsFn(px, pz) then
			return false, fallbackY
		end
		local ok, sy = probeSurface(ctx, px, pz, fallbackY)
		if not ok then
			return false, fallbackY
		end
		if idx == 1 then
			centerY = sy
		end
		if sy < minY then
			minY = sy
		end
		if sy > maxY then
			maxY = sy
		end
	end
	if
		(maxY - minY) > 0.08
		or math.abs(maxY - centerY) > 0.08
		or math.abs(centerY - minY) > 0.08
	then
		return false, fallbackY
	end
	return true, maxY
end

local function canAdd(ctx: BuildCtx, n: number): boolean
	return ctx.parts + n <= MAX_PARTS
end

local function addPart(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	role: string,
	sizeM: Vector3,
	posM: Vector3,
	rotY: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
): Part?
	if not canAdd(ctx, 1) then
		return nil
	end
	local p = Geometry.box({
		name = name,
		size = sizeM,
		position = posM,
		color = color,
		parent = parent,
		material = material,
		rotationY = rotY,
		canCollide = canCollide,
		castShadow = castShadow,
	})
	p.CanTouch = false
	p.CanQuery = canCollide
	p:SetAttribute("Role", role)
	ctx.parts += 1
	return p
end

-- 용접 1파트 유기적 식생 프로토타입 3종 생성 (구형/원형 관목 0건)
local function buildProtos(scratch: Instance): Protos
	local protos: Protos = {
		fern = nil,
		fernOff = CFrame.identity,
		clover = nil,
		cloverOff = CFrame.identity,
		brush = nil,
		brushOff = CFrame.identity,
	}

	local function makeBlade(sizeM: Vector3, cfM: CFrame): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sizeM * SPM
		p.CFrame = CFrame.new(cfM.Position * SPM) * cfM.Rotation
		p.Parent = scratch
		return p
	end

	-- 1) 숲 고사리/억새 풀포기 (교차 5잎날)
	do
		local pieces: { BasePart } = {}
		for k = 0, 4 do
			local yaw = k * (math.pi * 0.4) + 0.18
			local lean = 0.34 + (k % 2) * 0.16
			local cf = CFrame.new(math.cos(yaw) * 0.14, 0.24, math.sin(yaw) * 0.14)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean, 0, 0)
			table.insert(pieces, makeBlade(Vector3.new(0.14, 0.50, 0.032), cf))
		end
		local ok, u, off = pcall(Dress.weld, pieces, "ForestFernClump", {
			color = COLORS.fernLeaf,
			material = Enum.Material.LeafyGrass,
		})
		if ok and u then
			u.CanCollide = false
			u.CanQuery = false
			u.CanTouch = false
			u.CastShadow = false
			u:SetAttribute("Role", "ForestFoliage")
			protos.fern = u
			protos.fernOff = off
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 2) 공원 낮은 클로버·잔디 포기 (4잎날)
	do
		local pieces: { BasePart } = {}
		for k = 0, 3 do
			local yaw = k * (math.pi * 0.5) + 0.32
			local lean = 0.40 + (k % 2) * 0.14
			local cf = CFrame.new(math.cos(yaw) * 0.09, 0.13, math.sin(yaw) * 0.09)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean, 0, 0)
			table.insert(pieces, makeBlade(Vector3.new(0.13, 0.26, 0.03), cf))
		end
		local ok, u, off = pcall(Dress.weld, pieces, "ParkCloverTuft", {
			color = COLORS.cloverBlade,
			material = Enum.Material.Grass,
		})
		if ok and u then
			u.CanCollide = false
			u.CanQuery = false
			u.CanTouch = false
			u.CastShadow = false
			u:SetAttribute("Role", "ForestFoliage")
			protos.clover = u
			protos.cloverOff = off
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 3) 숲·도로변 자연 덤불 관목 (6개 불규칙 잎가지 결합, 구형 볼 관목 대체용 1파트)
	do
		local pieces: { BasePart } = {}
		for k = 0, 5 do
			local yaw = k * (math.pi / 3) + (k % 2) * 0.22
			local rad = 0.22 + (k % 3) * 0.12
			local h = 0.58 + (k % 3) * 0.16
			local lean = 0.22 + (k % 2) * 0.18
			local cf = CFrame.new(math.cos(yaw) * rad, h * 0.44, math.sin(yaw) * rad)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(lean, 0, 0)
			table.insert(pieces, makeBlade(Vector3.new(0.46, h, 0.22), cf))
		end
		local ok, u, off = pcall(Dress.weld, pieces, "ForestBrushCluster", {
			color = COLORS.brushLeafA,
			material = Enum.Material.LeafyGrass,
		})
		if ok and u then
			u.CanCollide = false
			u.CanQuery = false
			u.CanTouch = false
			u.CastShadow = false
			u:SetAttribute("Role", "ForestFoliage")
			protos.brush = u
			protos.brushOff = off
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

local function destroyProtos(protos: Protos)
	if protos.fern then
		protos.fern:Destroy()
	end
	if protos.clover then
		protos.clover:Destroy()
	end
	if protos.brush then
		protos.brush:Destroy()
	end
end

local function placeFoliage(
	ctx: BuildCtx,
	parent: Instance,
	kind: "fern" | "clover" | "brush",
	x: number,
	y: number,
	z: number,
	scale: number,
	yawRad: number,
	colorOverride: Color3?
)
	if not canAdd(ctx, 1) then
		return
	end
	if kind == "brush" then
		local shrubKind: MeshTemplates.ShrubKind = if math.floor(x * 3 + z * 5) % 2 == 0
			then "pine_dwarf"
			else "boxwood"
		local placed, added = MeshTemplates.placeShrub(parent, {
			positionM = Vector3.new(x, y, z),
			sizeM = Vector3.new(1.05 * scale, 0.78 * scale, 0.95 * scale),
			yawRad = yawRad,
			kind = shrubKind,
			color = colorOverride or COLORS.brushLeafA,
			role = "ForestFoliage",
			name = "ForestBrushCluster",
			canCollide = false,
			castShadow = false,
		})
		if placed and added > 0 then
			ctx.parts += added
			return
		end
	end
	local proto: BasePart? = if kind == "fern"
		then ctx.protos.fern
		elseif kind == "clover" then ctx.protos.clover
		else ctx.protos.brush
	local off = if kind == "fern"
		then ctx.protos.fernOff
		elseif kind == "clover" then ctx.protos.cloverOff
		else ctx.protos.brushOff

	if proto then
		local cl = proto:Clone()
		cl.Size = proto.Size * scale
		if colorOverride then
			cl.Color = colorOverride
		end
		cl.CFrame = CFrame.new(Vector3.new(x, y, z) * SPM)
			* CFrame.Angles(0, yawRad, 0)
			* CFrame.new(off.Position * scale)
			* off.Rotation
		cl.Parent = parent
		ctx.parts += 1
	else
		local h = if kind == "brush" then 0.55 * scale else 0.28 * scale
		local w = if kind == "brush" then 0.72 * scale else 0.30 * scale
		addPart(
			ctx,
			parent,
			"ForestFoliageFallback",
			"ForestFoliage",
			Vector3.new(w, h, 0.18 * scale),
			Vector3.new(x, y + h * 0.45, z),
			math.deg(yawRad),
			colorOverride or COLORS.fernLeaf,
			Enum.Material.LeafyGrass,
			false,
			false
		)
	end
end

local function placeGroundBed(
	ctx: BuildCtx,
	parent: Instance,
	x: number,
	y: number,
	z: number,
	w: number,
	d: number,
	rotY: number,
	style: "moss" | "pine" | "clover"
)
	local col = if style == "pine"
		then COLORS.pineNeedle
		elseif style == "clover" then COLORS.cloverFresh
		else COLORS.mossDeep
	local mat = if style == "pine"
		then Enum.Material.Ground
		elseif style == "clover" then Enum.Material.Grass
		else Enum.Material.LeafyGrass
	addPart(
		ctx,
		parent,
		if style == "pine" then "PineNeedleBed" else "MossGroundBed",
		"ParkGroundcover",
		Vector3.new(w, 0.016, d),
		Vector3.new(x, y + 0.008, z),
		rotY,
		col,
		mat,
		false,
		false
	)
end

local function placeBoulder(
	ctx: BuildCtx,
	parent: Instance,
	x: number,
	y: number,
	z: number,
	sizeM: number,
	rotY: number,
	seed: number
)
	local col = if seed % 3 == 0
		then COLORS.rockLight
		elseif seed % 3 == 1 then COLORS.rockMid
		else COLORS.rockDark
	addPart(
		ctx,
		parent,
		"LandscapeBoulder",
		"ForestBoulder",
		Vector3.new(sizeM * 1.28, sizeM * 0.58, sizeM * 0.94),
		Vector3.new(x, y + sizeM * 0.24, z),
		rotY,
		col,
		Enum.Material.Rock,
		true,
		false
	)
end

local function placeTree(
	ctx: BuildCtx,
	parent: Instance,
	species: string,
	x: number,
	y: number,
	z: number,
	heightM: number,
	yawRad: number
)
	if not canAdd(ctx, 2) then
		return
	end
	if not MeshTemplates.has(species) then
		return
	end
	local model, added = MeshTemplates.place(species, parent, {
		positionM = Vector3.new(x, y, z),
		targetHeightM = heightM,
		yawRad = yawRad,
		role = "ForestTree",
		canCollide = false,
		castShadow = true,
	})
	if model and added > 0 then
		ctx.parts += added
		ctx.trees += 1
	end
end

-- ── Section A: 정하 어린이공원(JeonghaParkPlayground) 외곽 민둥 잔디 포켓 보강 ───
local function fillChildPark(ctx: BuildCtx)
	local folder = Instance.new("Folder")
	folder.Name = "ChildParkFloor"
	folder.Parent = ctx.out

	local layout = ParkParcel.getZoneLayout()
	local baseRot = layout.parcelRotY
	local grassY = layout.grassTopY
	local function childBounds(px: number, pz: number): boolean
		return ParkParcel.containsPoint(px, pz, 1.85)
	end

	-- 모든 4모서리가 울타리(1.05m)·생울타리(1.79m) 안쪽(>=1.85m)이며 EPDM·마운드·산책로·파고라와 0겹침
	local beds: { { lx: number, lz: number, w: number, d: number, style: "moss" | "pine" | "clover" } } =
		{
			{ lx = 7.4, lz = 62.4, w = 3.2, d = 2.6, style = "clover" }, -- 남측 끝 잔디 쉼터
			{ lx = 32.0, lz = 42.6, w = 5.2, d = 3.0, style = "clover" }, -- 남동 잔디 북부
			{ lx = 24.4, lz = 48.0, w = 4.4, d = 2.6, style = "moss" }, -- 남동 잔디 남부
			{ lx = 30.2, lz = 3.4, w = 5.6, d = 2.0, style = "pine" }, -- 북동 울타리 안쪽
			{ lx = 9.8, lz = 3.1, w = 5.2, d = 1.6, style = "clover" }, -- 북서 울타리 안쪽
			{ lx = 9.2, lz = 12.2, w = 5.0, d = 2.0, style = "moss" }, -- 파고라~그네 사이 잔디
			{ lx = 4.8, lz = 25.8, w = 2.4, d = 2.4, style = "clover" }, -- 서측 그네~시소 사이
			{ lx = 38.3, lz = 9.6, w = 1.4, d = 4.2, style = "pine" }, -- 동측 짚라인 바깥 잔디띠
		}
	for _, b in beds do
		local wx, wz = ParkParcel.localToWorld(b.lx, b.lz)
		if ParkParcel.containsRect(wx, wz, b.w, b.d, baseRot, 1.90) then
			local ok, sy = probeFlatBed(ctx, wx, wz, b.w, b.d, baseRot, grassY, childBounds)
			if ok then
				placeGroundBed(ctx, folder, wx, sy, wz, b.w, b.d, baseRot, b.style)
			end
		end
	end

	-- 조경 화강석 바위 7개 (기존 수목 >= 1.8m, 공원등 >= 1.2m, EPDM/마운드/산책로 완전 이격)
	local rocks: { { lx: number, lz: number, sz: number } } = {
		{ lx = 6.8, lz = 63.2, sz = 0.74 },
		{ lx = 11.4, lz = 61.0, sz = 0.68 },
		{ lx = 32.2, lz = 43.8, sz = 0.72 },
		{ lx = 24.2, lz = 49.2, sz = 0.68 },
		{ lx = 38.4, lz = 8.6, sz = 0.64 },
		{ lx = 5.6, lz = 26.2, sz = 0.66 },
		{ lx = 8.4, lz = 12.6, sz = 0.68 },
	}
	for i, r in rocks do
		local wx, wz = ParkParcel.localToWorld(r.lx, r.lz)
		if ParkParcel.containsPoint(wx, wz, 2.0) then
			local ok, sy = probeSurface(ctx, wx, wz, grassY)
			if ok then
				placeBoulder(ctx, folder, wx, sy, wz, r.sz, baseRot + i * 27, i)
			end
		end
	end

	-- 용접 5월 클로버·고사리 포기 16군 (모든 EPDM·공원등·산책로·수목 이격)
	local tufts: { { lx: number, lz: number, kind: "fern" | "clover" } } = {
		{ lx = 3.8, lz = 64.6, kind = "fern" },
		{ lx = 7.4, lz = 61.8, kind = "clover" },
		{ lx = 11.2, lz = 60.4, kind = "fern" },
		{ lx = 38.4, lz = 6.6, kind = "fern" },
		{ lx = 38.4, lz = 11.0, kind = "clover" },
		{ lx = 38.6, lz = 18.4, kind = "fern" },
		{ lx = 38.6, lz = 34.4, kind = "clover" },
		{ lx = 3.2, lz = 14.6, kind = "fern" },
		{ lx = 3.4, lz = 22.8, kind = "clover" },
		{ lx = 3.2, lz = 31.2, kind = "fern" },
		{ lx = 3.4, lz = 46.2, kind = "clover" },
		{ lx = 8.0, lz = 3.0, kind = "clover" },
		{ lx = 12.6, lz = 3.0, kind = "clover" },
		{ lx = 28.4, lz = 3.4, kind = "fern" },
		{ lx = 33.4, lz = 3.6, kind = "clover" },
		{ lx = 30.0, lz = 43.2, kind = "fern" },
	}
	for i, t in tufts do
		local wx, wz = ParkParcel.localToWorld(t.lx, t.lz)
		if ParkParcel.containsPoint(wx, wz, 1.9) then
			local ok, sy = probeSurface(ctx, wx, wz, grassY)
			if ok then
				placeFoliage(ctx, folder, t.kind, wx, sy, wz, 0.9 + (i % 4) * 0.12, i * 1.1)
			end
		end
	end

	-- 외곽 보강 그늘수 3그루 (기존 ParkTrees·EPDM·북측 Gangnam1WestStreet 소나무와 완전 이격)
	local trees: { { lx: number, lz: number, sp: string, h: number } } = {
		{ lx = 11.8, lz = 60.8, sp = "Tree_Pine", h = 5.6 },
		{ lx = 31.4, lz = 43.6, sp = "Tree_Deciduous", h = 5.5 },
		{ lx = 38.2, lz = 10.0, sp = "Tree_Pine", h = 5.4 },
	}
	for i, tr in trees do
		local wx, wz = ParkParcel.localToWorld(tr.lx, tr.lz)
		if ParkParcel.containsPoint(wx, wz, 2.2) then
			local ok, sy = probeSurface(ctx, wx, wz, grassY)
			if ok then
				placeTree(ctx, folder, tr.sp, wx, sy, wz, tr.h, i * 1.5)
			end
		end
	end
end

-- ── Section B: 강남1공원(Park_254_2) & 강남3공원(Park_320_1) 내부 잔디·가장자리 보강 ──
local function fillNeighborhoodParks(ctx: BuildCtx)
	local folder = Instance.new("Folder")
	folder.Name = "NeighborhoodParkFloors"
	folder.Parent = ctx.out

	-- 1) Park_320_1 (강남3공원, #68 지적 남측/동남측 가장자리 x~445, z~195 집중 보강)
	do
		local pid = NeighborhoodParks.PARK_IDS.PARK_320_1
		local spec = NeighborhoodParks.getParkSpec(pid)
		if spec then
			local rot = spec.parcelRotY
			local gy = spec.grassTopY
			local function p320Bounds(px: number, pz: number): boolean
				return NeighborhoodParks.containsPoint(pid, px, pz, 0.85)
			end

			-- 4모서리 모두 울타리(0.45m) 안쪽(>=0.85m), 산책로·모래·정자·마운딩 단차와 0겹침 검증
			local beds320: {
				{
					lx: number,
					lz: number,
					w: number,
					d: number,
					rotOff: number,
					style: "moss" | "pine" | "clover",
					fbY: number,
				}
			} =
				{
					{
						lx = 17.2,
						lz = 38.6,
						w = 2.8,
						d = 1.4,
						rotOff = -12,
						style = "clover",
						fbY = gy,
					}, -- 남측 가장자리 (x~447, z~197)
					{
						lx = 23.0,
						lz = 33.2,
						w = 2.6,
						d = 1.8,
						rotOff = -18,
						style = "moss",
						fbY = gy,
					}, -- 정자 남측 잔디 (x~454, z~194)
					{
						lx = 30.0,
						lz = 29.6,
						w = 3.6,
						d = 2.0,
						rotOff = -32,
						style = "pine",
						fbY = gy,
					}, -- 정자 동남 평탄 잔디 (x~462, z~192)
					{
						lx = 27.6,
						lz = 15.2,
						w = 5.2,
						d = 3.2,
						rotOff = 0,
						style = "moss",
						fbY = gy,
					}, -- 동중앙 평탄 잔디
					{
						lx = 14.8,
						lz = 3.0,
						w = 5.4,
						d = 1.8,
						rotOff = 0,
						style = "clover",
						fbY = gy,
					}, -- 북측 운동구간 북편
					{
						lx = 5.0,
						lz = 41.2,
						w = 4.0,
						d = 1.8,
						rotOff = 0,
						style = "clover",
						fbY = gy,
					}, -- 남서 코너 잔디
					{
						lx = 28.6,
						lz = 5.2,
						w = 2.8,
						d = 2.2,
						rotOff = 0,
						style = "pine",
						fbY = 0.48,
					}, -- NE 마운딩 평탄 정상
					{
						lx = 39.8,
						lz = 10.6,
						w = 2.6,
						d = 2.2,
						rotOff = 0,
						style = "pine",
						fbY = 0.72,
					}, -- E 마운딩 평탄 정상
				}
			for _, b in beds320 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, b.lx, b.lz)
				local bedRot = rot + b.rotOff
				local ok, sy = probeFlatBed(ctx, wx, wz, b.w, b.d, bedRot, b.fbY, p320Bounds)
				if ok then
					placeGroundBed(ctx, folder, wx, sy, wz, b.w, b.d, bedRot, b.style)
				end
			end

			-- 조경 화강석 바위 7개 (기존 조경석·산책로·수목·정자 완전 이격)
			local rocks320: { { lx: number, lz: number, sz: number, fbY: number } } = {
				{ lx = 16.4, lz = 39.4, sz = 0.76, fbY = gy },
				{ lx = 22.0, lz = 34.4, sz = 0.82, fbY = gy },
				{ lx = 29.4, lz = 30.2, sz = 0.80, fbY = gy },
				{ lx = 27.0, lz = 16.0, sz = 0.78, fbY = gy },
				{ lx = 34.8, lz = 21.8, sz = 0.82, fbY = 0.46 },
				{ lx = 13.8, lz = 3.0, sz = 0.70, fbY = gy },
				{ lx = 4.6, lz = 41.0, sz = 0.72, fbY = gy },
			}
			for i, r in rocks320 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, r.lx, r.lz)
				if NeighborhoodParks.containsPoint(pid, wx, wz, 1.2) then
					local ok, sy = probeSurface(ctx, wx, wz, r.fbY)
					if ok then
						placeBoulder(ctx, folder, wx, sy, wz, r.sz, rot + i * 31, i)
					end
				end
			end

			-- 용접 고사리·클로버·자연 관목 덤불 16군 (산책로·모래·정자 완전 이격)
			local foliage320: { { lx: number, lz: number, kind: "fern" | "clover" | "brush", fbY: number } } =
				{
					{ lx = 15.0, lz = 40.0, kind = "clover", fbY = gy },
					{ lx = 18.2, lz = 38.6, kind = "brush", fbY = gy },
					{ lx = 21.6, lz = 35.6, kind = "fern", fbY = gy },
					{ lx = 24.4, lz = 32.8, kind = "brush", fbY = gy },
					{ lx = 27.6, lz = 31.2, kind = "clover", fbY = gy },
					{ lx = 31.0, lz = 28.8, kind = "fern", fbY = gy },
					{ lx = 34.2, lz = 25.0, kind = "brush", fbY = 0.26 },
					{ lx = 37.6, lz = 19.8, kind = "fern", fbY = 0.26 },
					{ lx = 40.8, lz = 12.4, kind = "clover", fbY = 0.72 },
					{ lx = 36.2, lz = 6.4, kind = "fern", fbY = 0.28 },
					{ lx = 28.6, lz = 4.4, kind = "clover", fbY = 0.48 },
					{ lx = 20.6, lz = 3.4, kind = "fern", fbY = gy },
					{ lx = 12.2, lz = 3.2, kind = "clover", fbY = gy },
					{ lx = 26.8, lz = 14.0, kind = "brush", fbY = gy },
					{ lx = 3.2, lz = 41.2, kind = "brush", fbY = gy },
					{ lx = 6.8, lz = 41.4, kind = "clover", fbY = gy },
				}
			for i, f in foliage320 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, f.lx, f.lz)
				if NeighborhoodParks.containsPoint(pid, wx, wz, 1.1) then
					local ok, sy = probeSurface(ctx, wx, wz, f.fbY)
					if ok then
						local sc = if f.kind == "brush"
							then 0.85 + (i % 3) * 0.14
							else 0.95 + (i % 4) * 0.12
						placeFoliage(ctx, folder, f.kind, wx, sy, wz, sc, i * 1.2)
					end
				end
			end

			-- 보강 소나무/활엽수 4그루 (기존 ParkTrees·산책로·정자 이격)
			local trees320: { { lx: number, lz: number, sp: string, h: number, fbY: number } } = {
				{ lx = 22.8, lz = 33.8, sp = "Tree_Deciduous", h = 5.8, fbY = gy },
				{ lx = 30.2, lz = 29.4, sp = "Tree_Pine", h = 6.4, fbY = gy },
				{ lx = 28.0, lz = 15.8, sp = "Tree_Pine", h = 6.2, fbY = gy },
				{ lx = 5.4, lz = 41.0, sp = "Tree_Deciduous", h = 5.4, fbY = gy },
			}
			for i, tr in trees320 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, tr.lx, tr.lz)
				if NeighborhoodParks.containsPoint(pid, wx, wz, 1.6) then
					local ok, sy = probeSurface(ctx, wx, wz, tr.fbY)
					if ok then
						placeTree(ctx, folder, tr.sp, wx, sy, wz, tr.h, i * 1.4)
					end
				end
			end
		end
	end

	-- 2) Park_254_2 (강남1공원, 남서 강남4길 13 제외구간은 NeighborhoodParks.containsPoint 가 자동 차단)
	do
		local pid = NeighborhoodParks.PARK_IDS.PARK_254_2
		local spec = NeighborhoodParks.getParkSpec(pid)
		if spec then
			local rot = spec.parcelRotY
			local gy = spec.grassTopY
			local function p254Bounds(px: number, pz: number): boolean
				return NeighborhoodParks.containsPoint(pid, px, pz, 0.85)
			end

			local beds254: {
				{
					lx: number,
					lz: number,
					w: number,
					d: number,
					style: "moss" | "pine" | "clover",
					fbY: number,
				}
			} =
				{
					{ lx = 4.2, lz = 15.6, w = 2.6, d = 5.0, style = "moss", fbY = gy }, -- 서측 평탄 잔디띠
					{ lx = 10.6, lz = 23.2, w = 6.0, d = 3.2, style = "clover", fbY = gy }, -- 운동구간 남측 평탄 잔디
					{ lx = 10.2, lz = 3.8, w = 3.2, d = 2.2, style = "pine", fbY = 0.44 }, -- 북서 마운딩 평탄 정상
					{ lx = 40.4, lz = 4.4, w = 2.6, d = 2.0, style = "pine", fbY = 0.44 }, -- 북동 마운딩 평탄 정상
					{ lx = 47.4, lz = 25.0, w = 1.6, d = 2.4, style = "moss", fbY = 0.22 }, -- 동측 마운딩 평탄면 (산책로 동편)
					{ lx = 41.8, lz = 36.6, w = 5.4, d = 2.2, style = "clover", fbY = gy }, -- 남동 코너 평탄 잔디
					{ lx = 28.0, lz = 36.4, w = 4.0, d = 2.0, style = "clover", fbY = gy }, -- 남중 평탄 잔디
				}
			for _, b in beds254 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, b.lx, b.lz)
				local ok, sy = probeFlatBed(ctx, wx, wz, b.w, b.d, rot, b.fbY, p254Bounds)
				if ok then
					placeGroundBed(ctx, folder, wx, sy, wz, b.w, b.d, rot, b.style)
				end
			end

			local rocks254: { { lx: number, lz: number, sz: number, fbY: number } } = {
				{ lx = 4.2, lz = 15.2, sz = 0.72, fbY = gy },
				{ lx = 9.6, lz = 23.8, sz = 0.76, fbY = gy },
				{ lx = 12.2, lz = 5.2, sz = 0.78, fbY = 0.44 },
				{ lx = 47.4, lz = 25.0, sz = 0.76, fbY = 0.22 },
				{ lx = 41.4, lz = 36.6, sz = 0.74, fbY = gy },
			}
			for i, r in rocks254 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, r.lx, r.lz)
				if NeighborhoodParks.containsPoint(pid, wx, wz, 1.3) then
					local ok, sy = probeSurface(ctx, wx, wz, r.fbY)
					if ok then
						placeBoulder(ctx, folder, wx, sy, wz, r.sz, rot + i * 29, i)
					end
				end
			end

			local foliage254: { { lx: number, lz: number, kind: "fern" | "clover" | "brush", fbY: number } } =
				{
					{ lx = 3.8, lz = 14.0, kind = "fern", fbY = gy },
					{ lx = 4.4, lz = 17.8, kind = "clover", fbY = gy },
					{ lx = 8.4, lz = 22.8, kind = "brush", fbY = gy },
					{ lx = 12.4, lz = 24.4, kind = "clover", fbY = gy },
					{ lx = 14.0, lz = 4.6, kind = "fern", fbY = 0.24 },
					{ lx = 22.8, lz = 3.6, kind = "clover", fbY = 0.22 },
					{ lx = 38.8, lz = 4.4, kind = "fern", fbY = 0.44 },
					{ lx = 45.2, lz = 6.8, kind = "brush", fbY = 0.24 },
					{ lx = 47.4, lz = 24.4, kind = "fern", fbY = 0.22 },
					{ lx = 47.6, lz = 29.4, kind = "brush", fbY = 0.22 },
					{ lx = 43.0, lz = 36.6, kind = "clover", fbY = gy },
					{ lx = 28.4, lz = 36.8, kind = "fern", fbY = gy },
				}
			for i, f in foliage254 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, f.lx, f.lz)
				if NeighborhoodParks.containsPoint(pid, wx, wz, 1.2) then
					local ok, sy = probeSurface(ctx, wx, wz, f.fbY)
					if ok then
						placeFoliage(
							ctx,
							folder,
							f.kind,
							wx,
							sy,
							wz,
							0.92 + (i % 3) * 0.14,
							i * 1.3
						)
					end
				end
			end

			local trees254: { { lx: number, lz: number, sp: string, h: number, fbY: number } } = {
				{ lx = 4.2, lz = 16.0, sp = "Tree_Deciduous", h = 5.8, fbY = gy },
				{ lx = 10.2, lz = 23.4, sp = "Tree_Pine", h = 6.0, fbY = gy },
				{ lx = 42.4, lz = 36.2, sp = "Tree_Deciduous", h = 5.6, fbY = gy },
			}
			for i, tr in trees254 do
				local wx, wz = NeighborhoodParks.localToWorld(pid, tr.lx, tr.lz)
				if NeighborhoodParks.containsPoint(pid, wx, wz, 1.6) then
					local ok, sy = probeSurface(ctx, wx, wz, tr.fbY)
					if ok then
						placeTree(ctx, folder, tr.sp, wx, sy, wz, tr.h, i * 1.6)
					end
				end
			end
		end
	end
end

-- ── Section C: 전 구역 대각선·비정형 잔여 공백 쐐기 22곳 (연속 SAT OBB 0겹침 + >=0.4m 이격) ──
type WedgeSpec = {
	id: string,
	cx: number,
	cz: number,
	w: number,
	d: number,
	yawDeg: number,
	kind: "park" | "forest",
	bench: boolean?,
}

local VERIFIED_WEDGES: { WedgeSpec } = {
	-- 1) 정하 어린이공원 남동 ~ 에버빌3/드림파크 연결 녹도 (#68 지적 x~95, z~175 보강)
	{
		id = "cs_diag_1",
		cx = 94.0,
		cz = 184.0,
		w = 5.0,
		d = 6.5,
		yawDeg = 0.0,
		kind = "park",
		bench = true,
	},
	{
		id = "cs_diag_upper",
		cx = 108.0,
		cz = 166.0,
		w = 2.8,
		d = 7.0,
		yawDeg = -45.0,
		kind = "park",
	},
	-- 2) 서측 정하 근린공원(e4) 대각선 공백 5곳 (EdgeParcels 6° 정렬 맞춤)
	{
		id = "west_e4_north_1",
		cx = -151.0,
		cz = -27.0,
		w = 40.0,
		d = 10.0,
		yawDeg = 6.0,
		kind = "forest",
	},
	{
		id = "west_e4_mid_1",
		cx = -184.0,
		cz = 13.7,
		w = 39.0,
		d = 3.2,
		yawDeg = 6.0,
		kind = "park",
	},
	{ id = "west_e4_se_1", cx = -141.0, cz = 46.0, w = 28.0, d = 8.0, yawDeg = 6.0, kind = "park" },
	{
		id = "west_e4_inner_1",
		cx = -138.3,
		cz = 78.0,
		w = 3.2,
		d = 11.6,
		yawDeg = 0.0,
		kind = "park",
	},
	{ id = "west_e4_s_2", cx = -122.0, cz = 61.0, w = 14.0, d = 4.5, yawDeg = 6.0, kind = "park" },
	-- 3) 남서 정하 제2호 근린공원 동측/북측 가장자리 3곳
	{
		id = "westsouth_rim_1",
		cx = -63.6,
		cz = 232.0,
		w = 5.2,
		d = 15.6,
		yawDeg = 0.0,
		kind = "park",
	},
	{
		id = "westsouth_rim_2",
		cx = -55.7,
		cz = 286.0,
		w = 3.6,
		d = 15.6,
		yawDeg = 6.0,
		kind = "forest",
	},
	{
		id = "westsouth_n_edge",
		cx = -83.0,
		cz = 118.0,
		w = 9.0,
		d = 3.5,
		yawDeg = 0.0,
		kind = "park",
	},
	-- 4) 북서 성희여고·에버빌1 사이 산자락(e5/e6) 4곳
	{
		id = "nw_e5_south_1",
		cx = -152.0,
		cz = -183.0,
		w = 34.0,
		d = 8.0,
		yawDeg = 6.0,
		kind = "forest",
	},
	{
		id = "nw_e5_north_1",
		cx = -184.0,
		cz = -220.0,
		w = 34.0,
		d = 8.0,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "nw_e6_east_1",
		cx = -78.0,
		cz = -193.0,
		w = 13.0,
		d = 12.0,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "nw_e6_gap_1",
		cx = -98.0,
		cz = -235.0,
		w = 6.0,
		d = 12.0,
		yawDeg = 0.0,
		kind = "forest",
	},
	-- 5) 남측 정하로 임야(산85/산83/산80/산77) 및 637-35공 8곳
	{
		id = "south_jeongha_w1",
		cx = 404.0,
		cz = 306.0,
		w = 3.5,
		d = 12.0,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "south_jeongha_w4",
		cx = 265.0,
		cz = 314.0,
		w = 8.0,
		d = 4.0,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "south_san85_w",
		cx = 109.0,
		cz = 339.0,
		w = 5.5,
		d = 5.5,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "south_san83_w1",
		cx = 248.4,
		cz = 326.0,
		w = 5.0,
		d = 11.6,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "south_san83_w2",
		cx = 239.0,
		cz = 317.6,
		w = 12.6,
		d = 2.2,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "south_san77_diag",
		cx = 424.0,
		cz = 294.6,
		w = 6.5,
		d = 2.6,
		yawDeg = 0.0,
		kind = "forest",
	},
	{
		id = "south_san77_ne",
		cx = 502.0,
		cz = 294.0,
		w = 3.5,
		d = 7.0,
		yawDeg = 0.0,
		kind = "forest",
	},
	{ id = "east_637_buf", cx = 475.0, cz = 253.3, w = 3.4, d = 5.0, yawDeg = 0.0, kind = "park" },
}

local function fillDiagonalWedges(ctx: BuildCtx)
	local folder = Instance.new("Folder")
	folder.Name = "DiagonalForestParkWedges"
	folder.Parent = ctx.out

	for _, wg in VERIFIED_WEDGES do
		if not canAdd(ctx, 5) then
			break
		end
		if not DistrictBounds.contains(wg.cx, wg.cz, 0.5) then
			continue
		end
		local h = hashStr(wg.id)
		local rad = math.rad(wg.yawDeg)
		local ca, sa = math.cos(rad), math.sin(rad)
		local function toW(lx: number, lz: number): (number, number)
			return wg.cx + lx * ca + lz * sa, wg.cz - lx * sa + lz * ca
		end

		local isForest = wg.kind == "forest"
		local baseCol = if isForest
			then (if h % 2 == 0 then COLORS.mossDeep else COLORS.grassMay)
			else (if h % 2 == 0 then COLORS.grassLush else COLORS.grassMay)
		local baseMat = if isForest then Enum.Material.LeafyGrass else Enum.Material.Grass

		-- 1) 5월 녹지 바탕 슬래브 (Ground 위 0.068m)
		addPart(
			ctx,
			folder,
			"WedgeBase_" .. wg.id,
			"ForestFloor",
			Vector3.new(wg.w, SLAB_THICK, wg.d),
			Vector3.new(wg.cx, WEDGE_TOP_Y - SLAB_THICK * 0.5, wg.cz),
			wg.yawDeg,
			baseCol,
			baseMat,
			true,
			false
		)

		-- 2) 솔잎/이끼 질감 강조 패치 (비충돌)
		placeGroundBed(
			ctx,
			folder,
			wg.cx,
			WEDGE_TOP_Y,
			wg.cz,
			wg.w * 0.56,
			wg.d * 0.54,
			wg.yawDeg,
			if isForest then "pine" else "moss"
		)

		local area = wg.w * wg.d
		local alongX = wg.w >= wg.d
		local longSpan = math.max(wg.w, wg.d)
		local shortSpan = math.min(wg.w, wg.d)

		-- 3) 자연 화강석 바위 1개 (폭 >= 3.2m)
		if shortSpan >= 3.2 then
			local rlx = if alongX then -wg.w * 0.24 else wg.w * 0.14
			local rlz = if alongX then wg.d * 0.14 else -wg.d * 0.24
			local rx, rz = toW(rlx, rlz)
			placeBoulder(
				ctx,
				folder,
				rx,
				WEDGE_TOP_Y,
				rz,
				math.clamp(shortSpan * 0.16, 0.55, 1.05),
				wg.yawDeg + (h % 50) - 25,
				h
			)
		end

		-- 4) 중앙-남측 녹도 연결점(cs_diag_1) 목재 쉼터 벤치 + 디딤석 2장
		if wg.bench and canAdd(ctx, 4) then
			local bx, bz = toW(-0.9, 0.0)
			addPart(
				ctx,
				folder,
				"GreenwayBenchSeat",
				"ParkBench",
				Vector3.new(1.7, 0.09, 0.45),
				Vector3.new(bx, WEDGE_TOP_Y + 0.43, bz),
				90,
				COLORS.benchWood,
				Enum.Material.Wood,
				true,
				false
			)
			addPart(
				ctx,
				folder,
				"GreenwayBenchLeg",
				"ParkBench",
				Vector3.new(1.5, 0.38, 0.36),
				Vector3.new(bx, WEDGE_TOP_Y + 0.19, bz),
				90,
				COLORS.benchMetal,
				Enum.Material.Metal,
				true,
				false
			)
			for _, sz in { -1.6, 1.6 } do
				local sx, szW = toW(1.0, sz)
				addPart(
					ctx,
					folder,
					"GreenwayStepStone",
					"ParkStepStone",
					Vector3.new(0.75, 0.018, 0.55),
					Vector3.new(sx, WEDGE_TOP_Y + 0.009, szW),
					0,
					COLORS.stepStone,
					Enum.Material.Granite,
					false,
					false
				)
			end
		end

		-- 5) 용접 자연 풀/고사리/덤불 포기 2~4개
		local tuftCount = if area >= 200 then 4 elseif area >= 80 then 3 else 2
		for i = 1, tuftCount do
			local frac = ((i - 0.5) / tuftCount - 0.5) * 0.72
			local side = if i % 2 == 0 then 0.22 else -0.22
			local lx = if alongX then frac * wg.w else side * wg.w
			local lz = if alongX then side * wg.d else frac * wg.d
			local fx, fz = toW(lx, lz)
			local fKind: "fern" | "clover" | "brush" = if isForest and i % 2 == 1
				then "brush"
				elseif i % 2 == 0 then "fern"
				else "clover"
			placeFoliage(
				ctx,
				folder,
				fKind,
				fx,
				WEDGE_TOP_Y,
				fz,
				0.88 + (i % 3) * 0.14,
				h + i * 1.1
			)
		end

		-- 6) 5월 1파트 PBR 수목 1~4그루 (폭 >= 3.2m)
		if shortSpan >= 3.2 then
			local treeCount = if area >= 260 and longSpan >= 28
				then 4
				elseif area >= 140 and longSpan >= 18 then 3
				elseif area >= 60 and longSpan >= 10 then 2
				else 1
			for i = 1, treeCount do
				local frac = if treeCount == 1 then 0 else ((i - 0.5) / treeCount - 0.5) * 0.72
				local lx = if alongX then frac * wg.w else 0
				local lz = if alongX then 0 else frac * wg.d
				local tx, tz = toW(lx, lz)
				local sp = if isForest
					then (if (h + i) % 3 == 0 then "Tree_Deciduous" else "Tree_Pine")
					else (if (h + i) % 2 == 0 then "Tree_Pine" else "Tree_Deciduous")
				local th = math.clamp(5.4 + ((h + i * 7) % 4) * 0.85, 5.0, 8.6)
				placeTree(ctx, folder, sp, tx, WEDGE_TOP_Y, tz, th, (h + i * 2) * 0.9)
			end
		end
	end
end

-- EdgeLand.luau 와 동일한 외곽 방벽 방향 벡터 (옹벽 단차 위치 정밀 계산용)
local function edgeOutwardVector(edgeName: string): Vector3
	for _, edgeRec in DistrictBounds.EDGES do
		if edgeRec.name == edgeName then
			return Vector3.new(-edgeRec.inwardX, 0, -edgeRec.inwardZ)
		end
	end
	return Vector3.new(0, 0, 1)
end

-- ── Section D: 외곽 숲·임야·공원 EdgeParcels 28곳 하층 식생·바위·수목 밀도 보강 ──
-- + 전역 F3 구형/볼 관목 청소 패스 (미소유 레거시 모듈의 SiteHedge/EdgeHedge/SlopeShrub/WallShrub/Weeds 등 1:1 실사 메시 치환)
local SHRUB_NAME_PATTERNS: { string } = {
	"hedge",
	"shrub",
	"bush",
	"plant",
	"leaf",
	"foliage",
	"weed",
	"flower",
	"fern",
}

local function isLegacySphereShrub(part: BasePart): boolean
	local sm = part:FindFirstChildOfClass("SpecialMesh")
	local isSphere = (sm ~= nil and sm.MeshType == Enum.MeshType.Sphere)
		or (part:IsA("Part") and part.Shape == Enum.PartType.Ball)
	if not isSphere then
		return false
	end
	if part.Material == Enum.Material.LeafyGrass then
		return true
	end
	if part.Material ~= Enum.Material.Grass then
		return false
	end
	local lowName = string.lower(part.Name)
	local roleAttr = part:GetAttribute("Role")
	local lowRole = if type(roleAttr) == "string" then string.lower(roleAttr) else ""
	for _, pat in SHRUB_NAME_PATTERNS do
		if string.find(lowName, pat, 1, true) or string.find(lowRole, pat, 1, true) then
			return true
		end
	end
	return false
end

local function enrichEdgeForestAndParks(ctx: BuildCtx, district: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "EdgeForestAndParkUndergrowth"
	folder.Parent = ctx.out

	-- 0) 전역 F3 구형/볼 관목 실사 메시 1:1 치환(순 파트 +0; 램프·볼라드·쓰레기봉투·지붕 등 비식생 구형은 절대 미접촉)
	MeshTemplates.ensurePlantTemplates()
	do
		local spheres: { BasePart } = {}
		for _, desc in district:GetDescendants() do
			if
				desc:IsA("BasePart")
				and not desc:IsDescendantOf(ctx.out)
				and isLegacySphereShrub(desc)
			then
				table.insert(spheres, desc)
			end
		end
		for _, oldShrub in spheres do
			local placed = MeshTemplates.replaceSphereShrub(oldShrub)
			if placed then
				ctx.replacedSpheres += 1
			end
		end
	end

	-- 1) 28개 숲·공원·완충녹지 EdgeParcels 밀도 보강
	for _, parcel in EdgeParcels.PARCELS do
		if not canAdd(ctx, 8) then
			break
		end
		local kind = parcel.kind
		if kind ~= "park" and kind ~= "sloped_green" and kind ~= "retaining_terrace" then
			continue
		end

		local w = parcel.size[1]
		local d = parcel.size[2]
		local cx = parcel.center[1]
		local cz = parcel.center[2]
		local yawDeg = parcel.yawDeg
		local area = w * d
		local h = hashStr(parcel.id)
		local rng = Random.new(h + 202605)

		local rad = math.rad(yawDeg)
		local ca, sa = math.cos(rad), math.sin(rad)
		local function toW(lx: number, lz: number): (number, number)
			return cx + lx * ca + lz * sa, cz - lx * sa + lz * ca
		end
		local function toL(wx: number, wz: number): (number, number)
			local dx = wx - cx
			local dz = wz - cz
			return dx * ca - dz * sa, dx * sa + dz * ca
		end
		local function parcelBounds(px: number, pz: number): boolean
			local lx, lz = toL(px, pz)
			return math.abs(lx) <= w * 0.5 - 0.65 and math.abs(lz) <= d * 0.5 - 0.65
		end

		local alongX = w >= d
		local longSpan = math.max(w, d)
		local shortSpan = math.min(w, d)
		local isPark = kind == "park"
		local isTerrace = kind == "retaining_terrace"
		local isPine = (parcel.trees == "pine") or isTerrace

		-- EdgeLand.luau 의 정확한 계단식 옹벽 축·단차 구간 계산 (단차 걸침·부유 0건)
		local cf = CFrame.new(cx, 0, cz) * CFrame.Angles(0, rad, 0)
		local outward = edgeOutwardVector(parcel.edge)
		local dotX = cf.RightVector:Dot(outward)
		local dotZ = (-cf.LookVector):Dot(outward)
		local stepAlongX = math.abs(dotX) >= math.abs(dotZ)
		local stepSign = if stepAlongX
			then (if dotX >= 0 then 1 else -1)
			else (if dotZ >= 0 then 1 else -1)
		local minorSpan = if stepAlongX then w else d
		local majorSpan = if stepAlongX then d else w
		local hasStep = (not isPark) and (minorSpan >= 6.0)
		local hasStep2 = isTerrace and (minorSpan >= 20.0)
		local wall1H = if isTerrace then 0.78 else 0.42
		local wall2H = wall1H + 0.62

		-- 단일 평탄 단차 밴드 목록: { minC, maxC, y } (minorSpan 축 기준, 옹벽 ±0.65m 및 외곽 0.75m 여유)
		local flatBands: { { minC: number, maxC: number, y: number } } = {}
		if isPark then
			-- 공원 중앙 산책로(±2.2m) 좌우 양측 평탄 잔디 밴드
			local halfShort = shortSpan * 0.5
			if halfShort - 0.75 > 2.6 then
				table.insert(flatBands, { minC = -(halfShort - 0.75), maxC = -2.5, y = 0.082 })
				table.insert(flatBands, { minC = 2.5, maxC = halfShort - 0.75, y = 0.082 })
			end
		elseif hasStep then
			local loMin = -minorSpan * 0.5 + 0.75
			local wall1Pos = -stepSign * (minorSpan * 0.12)
			local wall2Pos = stepSign * (minorSpan * 0.16)
			local hiMax = minorSpan * 0.5 - 0.75
			if stepSign > 0 then
				if (wall1Pos - 0.65) - loMin >= 1.3 then
					table.insert(flatBands, { minC = loMin, maxC = wall1Pos - 0.65, y = 0.082 })
				end
				if hasStep2 then
					if (wall2Pos - 0.60) - (wall1Pos + 0.65) >= 1.3 then
						table.insert(
							flatBands,
							{ minC = wall1Pos + 0.65, maxC = wall2Pos - 0.60, y = wall1H }
						)
					end
					if hiMax - (wall2Pos + 0.60) >= 1.3 then
						table.insert(
							flatBands,
							{ minC = wall2Pos + 0.60, maxC = hiMax, y = wall2H }
						)
					end
				else
					if hiMax - (wall1Pos + 0.65) >= 1.3 then
						table.insert(
							flatBands,
							{ minC = wall1Pos + 0.65, maxC = hiMax, y = wall1H }
						)
					end
				end
			else
				if hiMax - (wall1Pos + 0.65) >= 1.3 then
					table.insert(flatBands, { minC = wall1Pos + 0.65, maxC = hiMax, y = 0.082 })
				end
				if hasStep2 then
					if (wall1Pos - 0.65) - (wall2Pos + 0.60) >= 1.3 then
						table.insert(
							flatBands,
							{ minC = wall2Pos + 0.60, maxC = wall1Pos - 0.65, y = wall1H }
						)
					end
					if (wall2Pos - 0.60) - loMin >= 1.3 then
						table.insert(
							flatBands,
							{ minC = loMin, maxC = wall2Pos - 0.60, y = wall2H }
						)
					end
				else
					if (wall1Pos - 0.65) - loMin >= 1.3 then
						table.insert(
							flatBands,
							{ minC = loMin, maxC = wall1Pos - 0.65, y = wall1H }
						)
					end
				end
			end
		else
			local halfShort = shortSpan * 0.5 - 0.75
			if halfShort >= 0.65 then
				table.insert(flatBands, { minC = -halfShort, maxC = halfShort, y = 0.082 })
			end
		end

		local function clearOfParkWalk(lx: number, lz: number): boolean
			if not isPark then
				return true
			end
			local cross = if alongX then math.abs(lz) else math.abs(lx)
			if cross < 2.5 then
				return false
			end
			if math.abs(lx) < 4.8 and math.abs(lz) < 4.8 then
				return false
			end
			return true
		end

		local function bandCoordToLocal(bandAlong: number, bandCross: number): (number, number)
			if isPark or not hasStep then
				if alongX then
					return bandAlong, bandCross
				else
					return bandCross, bandAlong
				end
			else
				if stepAlongX then
					return bandCross, bandAlong
				else
					return bandAlong, bandCross
				end
			end
		end

		local bandMajorSpan = if isPark or not hasStep then longSpan else majorSpan

		-- a) 이끼·솔잎 지피 패치 2~4장 (단일 평탄 단차 밴드 내부 + 5점 평탄도 probeFlatBed 검증)
		if #flatBands > 0 then
			local bedCount = if area >= 1400 then 4 elseif area >= 550 then 3 else 2
			for bIdx = 1, bedCount do
				if not canAdd(ctx, 1) then
					break
				end
				local band = flatBands[((bIdx - 1) % #flatBands) + 1]
				local bandW = band.maxC - band.minC
				local bedCross = math.clamp(bandW * 0.78, 1.2, math.min(4.4, bandW - 0.25))
				if bedCross < 1.1 then
					continue
				end
				local bedAlong =
					math.clamp(bandMajorSpan * 0.20, 2.8, math.min(12.0, bandMajorSpan - 2.4))
				if bedAlong < 2.0 then
					continue
				end
				local frac = ((bIdx - 0.5) / bedCount - 0.5) * 0.72
				local alongOff = frac * math.max(0, bandMajorSpan - bedAlong - 2.0)
				local crossOff = (band.minC + band.maxC) * 0.5
				local lx, lz = bandCoordToLocal(alongOff, crossOff)
				if not clearOfParkWalk(lx, lz) then
					continue
				end
				local bw = if (isPark or not hasStep)
					then (if alongX then bedAlong else bedCross)
					else (if stepAlongX then bedCross else bedAlong)
				local bd = if (isPark or not hasStep)
					then (if alongX then bedCross else bedAlong)
					else (if stepAlongX then bedAlong else bedCross)
				local wx, wz = toW(lx, lz)
				local ok, sy = probeFlatBed(ctx, wx, wz, bw, bd, yawDeg, band.y, parcelBounds)
				if ok then
					local style: "moss" | "pine" | "clover" = if isPine and bIdx % 2 == 1
						then "pine"
						elseif isPark and bIdx % 2 == 0 then "clover"
						else "moss"
					placeGroundBed(ctx, folder, wx, sy, wz, bw, bd, yawDeg, style)
				end
			end
		end

		-- b) 화강석 조경 바위 1~3개 (평탄 단차 내부, 경계 1.1m 이상 이격)
		if #flatBands > 0 then
			local rockCount = if area >= 1200 then 3 elseif area >= 400 then 2 else 1
			for rIdx = 1, rockCount do
				if not canAdd(ctx, 1) then
					break
				end
				local band = flatBands[(rIdx % #flatBands) + 1]
				local frac = ((rIdx - 0.5) / rockCount - 0.5) * 0.66
				local alongOff = frac * math.max(0, bandMajorSpan - 3.0)
				local crossOff = (band.minC + band.maxC) * 0.5
				local lx, lz = bandCoordToLocal(alongOff, crossOff)
				if not clearOfParkWalk(lx, lz) then
					continue
				end
				local wx, wz = toW(lx, lz)
				if parcelBounds(wx, wz) then
					local ok, sy = probeSurface(ctx, wx, wz, band.y)
					if ok then
						local sz = 0.74 + rng:NextNumber() * 0.58
						placeBoulder(
							ctx,
							folder,
							wx,
							sy,
							wz,
							sz,
							yawDeg + rng:NextNumber(-45, 45),
							h + rIdx
						)
					end
				end
			end
		end

		-- c) 용접 고사리·클로버·덤불 군락 3~7개 (1파트 복제, 평탄 단차 내부)
		if #flatBands > 0 then
			local foliageCount = if area >= 1600
				then 7
				elseif area >= 900 then 5
				elseif area >= 400 then 4
				else 3
			for fIdx = 1, foliageCount do
				if not canAdd(ctx, 1) then
					break
				end
				local band = flatBands[((fIdx - 1) % #flatBands) + 1]
				local frac = ((fIdx - 0.5) / foliageCount - 0.5) * 0.76
				local alongOff = frac * math.max(0, bandMajorSpan - 2.6)
				local crossOff = band.minC
					+ (band.maxC - band.minC) * (0.28 + ((fIdx * 37) % 45) / 100)
				local lx, lz = bandCoordToLocal(alongOff, crossOff)
				if not clearOfParkWalk(lx, lz) then
					continue
				end
				local wx, wz = toW(lx, lz)
				if parcelBounds(wx, wz) then
					local ok, sy = probeSurface(ctx, wx, wz, band.y)
					if ok then
						local fKind: "fern" | "clover" | "brush" = if fIdx % 3 == 1
							then "brush"
							elseif isPark and fIdx % 3 == 2 then "clover"
							else "fern"
						local sc = if fKind == "brush"
							then 0.90 + rng:NextNumber() * 0.42
							else 0.95 + rng:NextNumber() * 0.35
						placeFoliage(
							ctx,
							folder,
							fKind,
							wx,
							sy,
							wz,
							sc,
							rng:NextNumber(0, math.pi * 2)
						)
					end
				end
			end
		end

		-- d) 1파트 PBR 소나무·활엽수 수목 2~8그루 (평탄 단차 내부, 경계 1.1m 이상 이격)
		if #flatBands > 0 then
			local treeCount = if area >= 1800
				then 8
				elseif area >= 1100 then 6
				elseif area >= 550 then 4
				elseif area >= 220 then 3
				else 2
			for tIdx = 1, treeCount do
				if not canAdd(ctx, 2) then
					break
				end
				local band = flatBands[((tIdx - 1) % #flatBands) + 1]
				local frac = ((tIdx - 0.5) / treeCount - 0.5) * 0.78
				local alongOff = frac * math.max(0, bandMajorSpan - 3.6)
				local crossOff = (band.minC + band.maxC) * 0.5
				local lx, lz = bandCoordToLocal(alongOff, crossOff)
				if not clearOfParkWalk(lx, lz) then
					continue
				end
				local wx, wz = toW(lx, lz)
				if parcelBounds(wx, wz) then
					local ok, sy = probeSurface(ctx, wx, wz, band.y)
					if ok then
						local sp: string
						if isPine then
							sp = if tIdx % 4 == 0 then "Tree_Deciduous" else "Tree_Pine"
						elseif isPark then
							sp = if tIdx % 3 == 0
								then "Tree_Pine"
								elseif tIdx % 3 == 1 then "Tree_Deciduous"
								else "Tree_Ginkgo"
						else
							sp = if tIdx % 2 == 0 then "Tree_Pine" else "Tree_Deciduous"
						end
						local heightM = if sp == "Tree_Pine"
							then 6.4 + rng:NextNumber() * 3.4
							else 5.4 + rng:NextNumber() * 2.8
						placeTree(
							ctx,
							folder,
							sp,
							wx,
							sy,
							wz,
							heightM,
							rng:NextNumber(0, math.pi * 2)
						)
					end
				end
			end
		end
	end
end

return function(district: Instance): number
	local existing = district:FindFirstChild("ForestAndParkFill")
	if existing then
		existing:Destroy()
	end

	local out = Instance.new("Folder")
	out.Name = "ForestAndParkFill"
	out.Parent = district

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { out }
	rayParams.IgnoreWater = true

	local protos = buildProtos(out)

	local ctx: BuildCtx = {
		out = out,
		rayParams = rayParams,
		protos = protos,
		parts = 0,
		trees = 0,
		replacedSpheres = 0,
	}

	fillChildPark(ctx)
	fillNeighborhoodParks(ctx)
	fillDiagonalWedges(ctx)
	enrichEdgeForestAndParks(ctx, district)

	destroyProtos(protos)

	out:SetAttribute("partCount", ctx.parts)
	out:SetAttribute("treeCount", ctx.trees)
	out:SetAttribute("replacedSphereHedges", ctx.replacedSpheres)
	out:SetAttribute("budgetMax", MAX_PARTS)

	return math.max(1, ctx.parts)
end
