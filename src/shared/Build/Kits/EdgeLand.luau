--!strict
--!native
-- 외곽 경계지 조경·농지·주차·공원 키트(EdgeLand):
--   1) 6개 외곽 방벽(DistrictBounds.EDGES) 기단 안쪽 0.2m 까지 연속 자연 잔디·자갈·화강석 연석
--      완충띠를 깔아 방벽 발치의 어두운 회색 공백 띠를 완전히 제거한다.
--   2) Data/Sites/EdgeParcels.luau 의 44개 외곽 필지를 지목·용도별(farm_field, orchard,
--      sloped_green, retaining_terrace, parking_lot, park, courtyard)로 사실감 있게 생성한다.
--   3) VWorldBlocks(회전 OBB) + RoadNetwork/Streets/StreetsJeongha(도로+보도 반폭) +
--      Streetscape Clearance.blocked 삼중 검사로 기존 건물·도로를 절대 덮지 않는다.
--   4) 모든 파트는 Role 속성을 부여해 ExteriorPbr 후처리와 충돌하지 않으며, ctx.budget 을 준수한다.

local Util = require(script.Parent.Parent.Streetscape.Util)
local Clearance = require(script.Parent.Parent.Streetscape.Clearance)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local VWorldBlocks = require(script.Parent.Parent.Parent.Data.VWorldBlocks)
local Blocks = require(script.Parent.Parent.Parent.Data.Blocks)
local RoadNetwork = require(script.Parent.Parent.Parent.Data.RoadNetwork)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local StreetsJeongha = require(script.Parent.Parent.Parent.Data.StreetsJeongha)
local EdgeParcels = require(script.Parent.Parent.Parent.Data.Sites.EdgeParcels)
local Types = require(script.Parent.Parent.Parent.Data.Sites.Types)
local SeasonSpec = require(script.Parent.Parent.Parent.Nature.SeasonSpec)
local TreeBuilder = require(script.Parent.Parent.Parent.Nature.TreeBuilder)
local WallWeeds = require(script.Parent.Parent.Parent.Nature.WallWeeds)

local EdgeLand = {}

-- 5월 자연 녹음 + 한국 외곽 농지·화강석 옹벽·아스팔트 색상 팔레트
local COLORS = {
	vergeGrass = Color3.fromRGB(74, 110, 50),
	vergeGravel = Color3.fromRGB(150, 146, 138),
	turfBase = Color3.fromRGB(78, 116, 52),
	turfUpper = Color3.fromRGB(88, 126, 60),
	parkLawn = Color3.fromRGB(84, 122, 56),
	tilledSoil = Color3.fromRGB(74, 56, 42),
	cropRidgeA = Color3.fromRGB(86, 116, 54),
	cropRidgeB = Color3.fromRGB(98, 124, 62),
	graniteWall = Color3.fromRGB(158, 154, 148),
	graniteCoping = Color3.fromRGB(180, 176, 170),
	meshGreen = Color3.fromRGB(52, 98, 62),
	stoneWall = Color3.fromRGB(162, 158, 150),
	whitePicket = Color3.fromRGB(234, 236, 232),
	brownFence = Color3.fromRGB(86, 56, 40),
	asphalt = Color3.fromRGB(80, 82, 86),
	lineWhite = Color3.fromRGB(236, 236, 230),
	wheelStop = Color3.fromRGB(214, 210, 202),
	walkPaving = Color3.fromRGB(174, 166, 156),
	benchWood = Color3.fromRGB(132, 92, 58),
	benchMetal = Color3.fromRGB(58, 62, 66),
	hedgeShade = Color3.fromRGB(48, 74, 40),
	hedgeMid = Color3.fromRGB(64, 94, 48),
	hedgeSun = Color3.fromRGB(82, 112, 58),
}

local VERGE_GRASS_Y = 0.068 -- CadastralGround(0.03~0.06) 위, 필지 바닥(0.082) 아래(Z-fighting 방지)
local VERGE_GRAVEL_Y = 0.074 -- 방벽 기단 0.2m 앞 배수 자갈·연석 띠
local BASE_TOP_Y = 0.082 -- 필지 잔디·경작토 윗면
local PARKING_TOP_Y = 0.088 -- 노외주차장 아스팔트 윗면(도로 0.14~0.18 아래)
local WALK_TOP_Y = 0.120 -- 공원·마당 보행로 윗면
local BUDGET_GUARD = 12 -- 최소 잔여 예산 여유

type BuildingObb = {
	x: number,
	z: number,
	hw: number,
	hd: number,
	ca: number,
	sa: number,
}

type RoadSeg = {
	ax: number,
	az: number,
	bx: number,
	bz: number,
	halfW: number,
}

type GuardIndex = {
	buildings: { BuildingObb },
	roads: { RoadSeg },
}

local function budgetLow(ctx: Util.Ctx): boolean
	return ctx.total >= ctx.budget - BUDGET_GUARD
end

-- VWorldBlocks + 학교 부지 + 전 구역 도로망을 회전 OBB / 선분 배열로 인덱싱한다.
local function buildGuardIndex(): GuardIndex
	local buildings: { BuildingObb } = {}
	for _, rec in VWorldBlocks do
		local prm = rec.params
		if prm and type(prm.offsetX) == "number" and type(prm.offsetZ) == "number" then
			local rad = math.rad(rec.rotationY or 0)
			table.insert(buildings, {
				x = prm.offsetX,
				z = prm.offsetZ,
				hw = (prm.width or 10) * 0.5,
				hd = (prm.depth or 10) * 0.5,
				ca = math.cos(rad),
				sa = math.sin(rad),
			})
		end
	end
	for _, rec in Blocks do
		if rec.kind == "school" and rec.params and rec.params.site then
			local site = rec.params.site
			local rad = math.rad(rec.rotationY or 0)
			local ca = math.cos(rad)
			local sa = math.sin(rad)
			local sx = site.offsetX or 50
			local sz = site.offsetZ or 0
			table.insert(buildings, {
				x = sx * ca + sz * sa,
				z = -sx * sa + sz * ca,
				hw = (site.width or 108) * 0.5,
				hd = (site.depth or 106) * 0.5,
				ca = ca,
				sa = sa,
			})
		end
	end

	local roads: { RoadSeg } = {}
	for _, r in RoadNetwork do
		local pts = r.points
		local hw = (r.width or 6) * 0.5 + (r.walk or 0)
		for idx = 1, #pts - 1 do
			table.insert(roads, {
				ax = pts[idx][1],
				az = pts[idx][2],
				bx = pts[idx + 1][1],
				bz = pts[idx + 1][2],
				halfW = hw,
			})
		end
	end

	local function addStreetList(list: { any })
		for _, rec in list do
			local vertical = rec.vertical == true
			local cx = if vertical then (rec.x or 0) else (rec.xCenter or 0)
			local cz = if vertical then (rec.zCenter or 0) else (rec.z or 0)
			local halfLen = (rec.length or 0) * 0.5
			local rad = math.rad(rec.rotationY or 0)
			local ca = math.cos(rad)
			local sa = math.sin(rad)
			local dx = if vertical then 0 else halfLen
			local dz = if vertical then halfLen else 0
			local wx = dx * ca + dz * sa
			local wz = -dx * sa + dz * ca
			table.insert(roads, {
				ax = cx - wx,
				az = cz - wz,
				bx = cx + wx,
				bz = cz + wz,
				halfW = (rec.width or 6) * 0.5 + (rec.sidewalk or 0),
			})
		end
	end
	addStreetList(Streets :: { any })
	addStreetList(StreetsJeongha.streets :: { any })

	return {
		buildings = buildings,
		roads = roads,
	}
end

local function hitsBuilding(guard: GuardIndex, x: number, z: number, padM: number): boolean
	for _, obb in guard.buildings do
		local dx = x - obb.x
		local dz = z - obb.z
		local lx = dx * obb.ca - dz * obb.sa
		local lz = dx * obb.sa + dz * obb.ca
		if math.abs(lx) <= obb.hw + padM and math.abs(lz) <= obb.hd + padM then
			return true
		end
	end
	return false
end

local function hitsRoad(guard: GuardIndex, x: number, z: number, padM: number): boolean
	for _, seg in guard.roads do
		local abx = seg.bx - seg.ax
		local abz = seg.bz - seg.az
		local lenSq = abx * abx + abz * abz
		local t = 0
		if lenSq > 1e-6 then
			t = math.clamp(((x - seg.ax) * abx + (z - seg.az) * abz) / lenSq, 0, 1)
		end
		local qx = seg.ax + abx * t
		local qz = seg.az + abz * t
		local ddx = x - qx
		local ddz = z - qz
		local lim = seg.halfW + padM
		if ddx * ddx + ddz * ddz <= lim * lim then
			return true
		end
	end
	return false
end

local function pointBlocked(
	ctx: Util.Ctx,
	guard: GuardIndex,
	x: number,
	z: number,
	padBuilding: number,
	padRoad: number,
	checkWorld: boolean
): boolean
	if not DistrictBounds.contains(x, z, 0.2) then
		return true
	end
	if hitsBuilding(guard, x, z, padBuilding) then
		return true
	end
	if hitsRoad(guard, x, z, padRoad) then
		return true
	end
	if checkWorld and ctx.clear ~= nil then
		local probeCF = CFrame.new(x, 1.8, z)
		local probeSize =
			Vector3.new(math.max(0.8, padBuilding * 2), 3.0, math.max(0.8, padBuilding * 2))
		if Clearance.blocked(ctx.clear, probeCF, probeSize, false) then
			return true
		end
	end
	return false
end

-- 회전 상자(중심 + 4모서리)가 건물·도로·월드 구조물과 겹치지 않는지 검사
local function boxClear(
	ctx: Util.Ctx,
	guard: GuardIndex,
	cf: CFrame,
	w: number,
	d: number,
	padBuilding: number,
	padRoad: number,
	checkWorld: boolean
): boolean
	local samples = {
		cf.Position,
		(cf * CFrame.new(-w * 0.48, 0, -d * 0.48)).Position,
		(cf * CFrame.new(w * 0.48, 0, -d * 0.48)).Position,
		(cf * CFrame.new(-w * 0.48, 0, d * 0.48)).Position,
		(cf * CFrame.new(w * 0.48, 0, d * 0.48)).Position,
	}
	for _, pt in samples do
		if not DistrictBounds.contains(pt.X, pt.Z, 0.18) then
			return false
		end
		if hitsBuilding(guard, pt.X, pt.Z, padBuilding) then
			return false
		end
		if hitsRoad(guard, pt.X, pt.Z, padRoad) then
			return false
		end
	end
	if checkWorld and ctx.clear ~= nil then
		local probeCF = CFrame.new(cf.Position.X, 2.0, cf.Position.Z) * cf.Rotation
		if Clearance.blocked(ctx.clear, probeCF, Vector3.new(w, 3.2, d), false) then
			return false
		end
	end
	return true
end

-- 외곽 방벽 방향을 단위 벡터로 돌려준다(옹벽·경사 방향 결정용).
local function edgeOutwardVector(edgeName: string): Vector3
	for _, edgeRec in DistrictBounds.EDGES do
		if edgeRec.name == edgeName then
			return Vector3.new(-edgeRec.inwardX, 0, -edgeRec.inwardZ)
		end
	end
	return Vector3.new(0, 0, 1)
end

-- 유기적 관목/생울타리 덩어리(1파트 구형 타원체)
local function placeHedgeBlob(
	ctx: Util.Ctx,
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	rng: Random
)
	local shadePick = rng:NextNumber()
	local baseCol = if shadePick < 0.35
		then COLORS.hedgeShade
		elseif shadePick < 0.78 then COLORS.hedgeMid
		else COLORS.hedgeSun
	local hedgePart = Util.part(ctx, parent, "EdgeHedge", {
		size = size,
		cf = cf,
		color = Util.lerpColor(baseCol, 0.08, rng),
		material = Enum.Material.Grass,
		collide = true,
		shadow = true,
	})
	if hedgePart then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = hedgePart
	end
end

-- ── 1) 6개 외곽 방벽 기단 발치 연속 녹지·자갈·연석 완충띠 ─────────────────────────
-- BarrierPlinth 안쪽 면은 경계선에서 0.175m 안쪽이므로 0.20m 지점부터
-- 0.65m 폭 배수 자갈·화강석 연석(0.20~0.85m) + 2.65m 폭 자연 잔디 완충띠(0.85~3.50m)를
-- 6개 변 전 구간에 끊김 없이 배치(도로 교차·건물 구간만 자동 분리).
local function buildBarrierVerge(
	ctx: Util.Ctx,
	parent: Instance,
	guard: GuardIndex,
	rng: Random
): number
	local before = ctx.total
	local vergeModel = Util.model("BarrierFootVerge", parent)
	local SLICE_M = 4.0
	local VERGE_INSET = 0.20 -- 방벽 기단에서 0.2m 이격
	local GRAVEL_W = 0.65 -- 기단 직후 배수 자갈·연석 띠(0.20m..0.85m)
	local VERGE_W = 2.65 -- 잔디 완충 폭(0.85m..3.50m)

	for _, edgeRec in DistrictBounds.EDGES do
		if budgetLow(ctx) then
			break
		end
		local pA = Vector3.new(edgeRec.ax, 0, edgeRec.az)
		local pB = Vector3.new(edgeRec.bx, 0, edgeRec.bz)
		local delta = pB - pA
		local edgeLen = delta.Magnitude
		local dir = delta / edgeLen
		local inward = Vector3.new(edgeRec.inwardX, 0, edgeRec.inwardZ)
		local steps = math.max(1, math.floor(edgeLen / SLICE_M + 0.5))
		local stepLen = edgeLen / steps

		local runStart: number? = nil

		local function flushRun(startIdx: number, endIdx: number)
			local s0 = (startIdx - 1) * stepLen
			local s1 = endIdx * stepLen
			local span = s1 - s0
			if span < 3.0 or budgetLow(ctx) then
				return
			end
			-- 96m 이하 조각으로 분할(과도한 단일 파트 크기 방지)
			local subStart = s0
			while subStart < s1 - 0.5 and not budgetLow(ctx) do
				local subLen = math.min(96.0, s1 - subStart)
				local midS = subStart + subLen * 0.5
				local gravelMid = pA + dir * midS + inward * (VERGE_INSET + GRAVEL_W * 0.5)
				Util.part(ctx, vergeModel, "BarrierVergeGravel", {
					size = Vector3.new(GRAVEL_W, 0.11, subLen + 0.2),
					cf = Util.frame(
						Vector3.new(gravelMid.X, VERGE_GRAVEL_Y - 0.055, gravelMid.Z),
						dir
					),
					color = COLORS.vergeGravel,
					material = Enum.Material.Granite,
					collide = true,
				})
				local grassMid = pA + dir * midS + inward * (VERGE_INSET + GRAVEL_W + VERGE_W * 0.5)
				if
					not hitsRoad(guard, grassMid.X, grassMid.Z, 0.5)
					and not hitsBuilding(guard, grassMid.X, grassMid.Z, 0.6)
				then
					Util.part(ctx, vergeModel, "BarrierVergeGrass", {
						size = Vector3.new(VERGE_W, 0.10, subLen + 0.2),
						cf = Util.frame(
							Vector3.new(grassMid.X, VERGE_GRASS_Y - 0.05, grassMid.Z),
							dir
						),
						color = Util.lerpColor(COLORS.vergeGrass, 0.05, rng),
						material = Enum.Material.Grass,
						collide = true,
					})
				end
				subStart += subLen
			end
		end

		for sIdx = 1, steps do
			local midS = (sIdx - 0.5) * stepLen
			local samplePt = pA + dir * midS + inward * (VERGE_INSET + GRAVEL_W * 0.8)
			local clearSlice = DistrictBounds.contains(samplePt.X, samplePt.Z, 0.2)
				and not hitsRoad(guard, samplePt.X, samplePt.Z, 0.8)
				and not hitsBuilding(guard, samplePt.X, samplePt.Z, 0.8)
			if clearSlice then
				if runStart == nil then
					runStart = sIdx
				end
			else
				if runStart ~= nil then
					flushRun(runStart, sIdx - 1)
					runStart = nil
				end
			end
		end
		if runStart ~= nil then
			flushRun(runStart, steps)
		end
	end

	return ctx.total - before
end

-- 저파트 경계 울타리(녹색 농지 메쉬 / 석재 담장 / 백색 피켓 / 갈색 철제)
local function buildFenceSegment(
	ctx: Util.Ctx,
	parent: Instance,
	a: Vector3,
	b: Vector3,
	style: string
)
	local delta = b - a
	local segLen = delta.Magnitude
	if segLen < 2.0 or budgetLow(ctx) then
		return
	end
	local dir = delta / segLen
	local mid = (a + b) * 0.5
	local heightM = if style == "mesh_green" then 1.05 else 1.15

	if style == "stone_wall" then
		Util.part(ctx, parent, "EdgeStoneWall", {
			size = Vector3.new(0.28, heightM, segLen),
			cf = Util.frame(Vector3.new(mid.X, heightM * 0.5, mid.Z), dir),
			color = COLORS.stoneWall,
			material = Enum.Material.Granite,
			collide = true,
			shadow = true,
		})
		return
	end

	local fenceCol = if style == "mesh_green"
		then COLORS.meshGreen
		elseif style == "white_picket" then COLORS.whitePicket
		else COLORS.brownFence

	-- 반투명 녹색 메쉬 패널(1파트로 망 질감 + 충돌 처리)
	Util.part(ctx, parent, "EdgeFenceMesh", {
		size = Vector3.new(0.06, heightM - 0.14, segLen),
		cf = Util.frame(Vector3.new(mid.X, 0.12 + (heightM - 0.14) * 0.5, mid.Z), dir),
		color = fenceCol,
		material = Enum.Material.Metal,
		transparency = if style == "mesh_green" then 0.52 else 0.35,
		collide = true,
	})
	-- 상단 레일 1본
	Util.part(ctx, parent, "EdgeFenceRail", {
		size = Vector3.new(0.07, 0.06, segLen),
		cf = Util.frame(Vector3.new(mid.X, heightM, mid.Z), dir),
		color = fenceCol,
		material = Enum.Material.Metal,
	})
	-- 넓은 간격(12~16m) 기둥으로 파트 수 절약
	local posts = math.clamp(math.floor(segLen / 14.0) + 1, 2, 5)
	for pIdx = 0, posts - 1 do
		local pp = a + dir * ((segLen * pIdx) / (posts - 1))
		Util.part(ctx, parent, "EdgeFencePost", {
			size = Vector3.new(0.08, heightM + 0.08, 0.08),
			cf = Util.frame(Vector3.new(pp.X, (heightM + 0.08) * 0.5, pp.Z), dir),
			color = fenceCol,
			material = Enum.Material.Metal,
		})
	end
end

-- ── 2) 농지·과수원(farm_field / orchard) ──────────────────────────────────────
-- 짙은 갈색 경작토(Ground) + 이랑/작물 두둑 + 녹색 메쉬 울타리 + 감나무/소나무 + 발치 잡초
local function buildFarmOrOrchard(
	ctx: Util.Ctx,
	parent: Instance,
	guard: GuardIndex,
	parcel: Types.EdgeParcelSpec,
	rng: Random
)
	local w = parcel.size[1]
	local d = parcel.size[2]
	local cf = Util.frameYaw(Vector3.new(parcel.center[1], 0, parcel.center[2]), parcel.yawDeg)
	local isOrchard = parcel.kind == "orchard"

	-- 경작지 바탕 흙
	Util.part(ctx, parent, "EdgeFarmSoil", {
		size = Vector3.new(w, 0.10, d),
		cf = cf * CFrame.new(0, BASE_TOP_Y - 0.05, 0),
		color = Util.lerpColor(COLORS.tilledSoil, 0.06, rng),
		material = Enum.Material.Ground,
		collide = true,
	})

	-- 이랑(긴 축 방향 볼록 작물 두둑 4~6열)
	local alongX = w >= d
	local longSpan = if alongX then w - 2.6 else d - 2.6
	local shortSpan = if alongX then d - 2.6 else w - 2.6
	local ridgeCount = math.clamp(math.floor(shortSpan / 5.2), 3, 6)
	local ridgeStep = shortSpan / ridgeCount
	local ridgeW = math.clamp(ridgeStep * 0.52, 1.4, 2.8)

	for rIdx = 1, ridgeCount do
		if budgetLow(ctx) then
			break
		end
		local off = -shortSpan * 0.5 + (rIdx - 0.5) * ridgeStep
		local rCF = if alongX then cf * CFrame.new(0, 0.12, off) else cf * CFrame.new(off, 0.12, 0)
		local rSize = if alongX
			then Vector3.new(longSpan, 0.14, ridgeW)
			else Vector3.new(ridgeW, 0.14, longSpan)
		Util.part(ctx, parent, "EdgeCropRidge", {
			size = rSize,
			cf = rCF,
			color = Util.lerpColor(
				if rIdx % 2 == 1 then COLORS.cropRidgeA else COLORS.cropRidgeB,
				0.07,
				rng
			),
			material = Enum.Material.Grass,
			collide = false,
		})
	end

	-- 낮은 녹색 메쉬 울타리(도로·단지 인접 2~3변)
	if parcel.fenceStyle then
		local cNW = (cf * CFrame.new(-w * 0.48, 0, -d * 0.48)).Position
		local cNE = (cf * CFrame.new(w * 0.48, 0, -d * 0.48)).Position
		local cSE = (cf * CFrame.new(w * 0.48, 0, d * 0.48)).Position
		local cSW = (cf * CFrame.new(-w * 0.48, 0, d * 0.48)).Position
		local outward = edgeOutwardVector(parcel.edge)
		local sides = {
			{ a = cNW, b = cNE, normal = cf.LookVector :: Vector3 },
			{ a = cSW, b = cSE, normal = -(cf.LookVector :: Vector3) },
			{ a = cNW, b = cSW, normal = -(cf.RightVector :: Vector3) },
			{ a = cNE, b = cSE, normal = cf.RightVector :: Vector3 },
		}
		for _, sd in sides do
			-- 방벽 바로 앞 변은 생략하고 안쪽(시야) 면에만 메쉬 울타리 설치
			if sd.normal:Dot(outward) < 0.65 then
				buildFenceSegment(ctx, parent, sd.a, sd.b, parcel.fenceStyle)
			end
		end
	end

	-- 과수원(감나무 3그루 격자 식재) 또는 밭 가장자리 감나무/소나무(1~2그루)
	local primarySpecies = parcel.trees or "persimmon"
	local treeCount = if isOrchard then 3 else 2
	for tIdx = 1, treeCount do
		if budgetLow(ctx) then
			break
		end
		local frac = (tIdx - 0.5) / treeCount - 0.5
		local lx = if alongX
			then frac * (w - 8.0)
			else (if tIdx % 2 == 1 then -w * 0.28 else w * 0.28)
		local lz = if alongX
			then (if isOrchard then (if tIdx % 2 == 1 then -d * 0.24 else d * 0.24) else d * 0.34)
			else frac * (d - 8.0)
		local tp = (cf * CFrame.new(lx, BASE_TOP_Y, lz)).Position
		if not pointBlocked(ctx, guard, tp.X, tp.Z, 2.2, 2.0, true) then
			local sp = if not isOrchard and tIdx == 2 then "pine" else primarySpecies
			TreeBuilder.build(ctx, parent, sp, tp, rng, {
				age = if tIdx % 2 == 1 then "mature" else "mid",
				detail = 2,
			})
		end
	end

	-- 울타리 발치 잡초 2포기
	for wIdx = 1, 2 do
		if budgetLow(ctx) then
			break
		end
		local wx = (if wIdx == 1 then -0.32 else 0.32) * w
		local wz = (if wIdx == 1 then 0.44 else -0.44) * d
		local wp = (cf * CFrame.new(wx, BASE_TOP_Y, wz)).Position
		if DistrictBounds.contains(wp.X, wp.Z, 0.5) then
			WallWeeds.tuft(ctx, parent, wp, 0.95, rng, 2)
		end
	end
end

-- ── 3) 경사 녹지·옹벽 단차(sloped_green / retaining_terrace) ──────────────────
-- 화강석 계단식 옹벽 + 5월 녹음 잔디 단차 + 적송·느티나무 + 상록 관목
local function buildGreenOrTerrace(
	ctx: Util.Ctx,
	parent: Instance,
	guard: GuardIndex,
	parcel: Types.EdgeParcelSpec,
	rng: Random
)
	local w = parcel.size[1]
	local d = parcel.size[2]
	local cf = Util.frameYaw(Vector3.new(parcel.center[1], 0, parcel.center[2]), parcel.yawDeg)
	local isTerrace = parcel.kind == "retaining_terrace"

	-- 하단 5월 녹음 잔디 바탕
	Util.part(ctx, parent, "EdgeTurfBase", {
		size = Vector3.new(w, 0.10, d),
		cf = cf * CFrame.new(0, BASE_TOP_Y - 0.05, 0),
		color = Util.lerpColor(COLORS.turfBase, 0.05, rng),
		material = Enum.Material.Grass,
		collide = true,
	})

	-- 방벽쪽(외측)으로 높아지는 계단식 화강석 옹벽 + 상단 잔디 단차
	local outward = edgeOutwardVector(parcel.edge)
	local rightV = cf.RightVector
	local fwdV = -cf.LookVector -- 로컬 +Z
	local dotX = rightV:Dot(outward)
	local dotZ = fwdV:Dot(outward)
	local stepAlongX = math.abs(dotX) >= math.abs(dotZ)
	local stepSign = if stepAlongX
		then (if dotX >= 0 then 1 else -1)
		else (if dotZ >= 0 then 1 else -1)
	local minorSpan = if stepAlongX then w else d
	local majorSpan = if stepAlongX then d else w

	local terraceTopY = BASE_TOP_Y
	if minorSpan >= 6.0 and not budgetLow(ctx) then
		local wallH = if isTerrace then 0.78 else 0.42
		local wallOffset = -stepSign * (minorSpan * 0.12)
		local upperSpan = minorSpan * 0.60
		local upperCenter = stepSign * (minorSpan * 0.20)

		-- 1단 화강석 옹벽 + 두겁석
		local wallLocal = if stepAlongX
			then Vector3.new(wallOffset, wallH * 0.5, 0)
			else Vector3.new(0, wallH * 0.5, wallOffset)
		local wallSize = if stepAlongX
			then Vector3.new(0.42, wallH, majorSpan - 0.4)
			else Vector3.new(majorSpan - 0.4, wallH, 0.42)
		Util.part(ctx, parent, "EdgeRetainingWall", {
			size = wallSize,
			cf = cf * CFrame.new(wallLocal),
			color = COLORS.graniteWall,
			material = Enum.Material.Granite,
			collide = true,
			shadow = true,
		})
		Util.part(ctx, parent, "EdgeRetainingCoping", {
			size = if stepAlongX
				then Vector3.new(0.54, 0.10, majorSpan - 0.2)
				else Vector3.new(majorSpan - 0.2, 0.10, 0.54),
			cf = cf * CFrame.new(wallLocal.X, wallH + 0.04, wallLocal.Z),
			color = COLORS.graniteCoping,
			material = Enum.Material.Granite,
		})

		-- 1단 상부 녹지 테라스
		local topLocal = if stepAlongX
			then Vector3.new(upperCenter, wallH * 0.5, 0)
			else Vector3.new(0, wallH * 0.5, upperCenter)
		local topSize = if stepAlongX
			then Vector3.new(upperSpan, wallH, majorSpan - 0.6)
			else Vector3.new(majorSpan - 0.6, wallH, upperSpan)
		Util.part(ctx, parent, "EdgeTerraceTurf", {
			size = topSize,
			cf = cf * CFrame.new(topLocal),
			color = Util.lerpColor(COLORS.turfUpper, 0.05, rng),
			material = Enum.Material.Grass,
			collide = true,
		})
		terraceTopY = wallH

		-- 깊은 옹벽(>= 20m)은 2단 상부 테라스 추가
		if isTerrace and minorSpan >= 20.0 and not budgetLow(ctx) then
			local wall2H = 0.62
			local wall2Off = stepSign * (minorSpan * 0.16)
			local upper2Span = minorSpan * 0.32
			local upper2Center = stepSign * (minorSpan * 0.33)
			local w2Local = if stepAlongX
				then Vector3.new(wall2Off, wallH + wall2H * 0.5, 0)
				else Vector3.new(0, wallH + wall2H * 0.5, wall2Off)
			Util.part(ctx, parent, "EdgeRetainingWall", {
				size = if stepAlongX
					then Vector3.new(0.38, wall2H, majorSpan - 1.2)
					else Vector3.new(majorSpan - 1.2, wall2H, 0.38),
				cf = cf * CFrame.new(w2Local),
				color = COLORS.graniteWall,
				material = Enum.Material.Granite,
				collide = true,
				shadow = true,
			})
			local t2Local = if stepAlongX
				then Vector3.new(upper2Center, wallH + wall2H * 0.5, 0)
				else Vector3.new(0, wallH + wall2H * 0.5, upper2Center)
			Util.part(ctx, parent, "EdgeTerraceTurf", {
				size = if stepAlongX
					then Vector3.new(upper2Span, wall2H, majorSpan - 1.4)
					else Vector3.new(majorSpan - 1.4, wall2H, upper2Span),
				cf = cf * CFrame.new(t2Local),
				color = Util.lerpColor(COLORS.turfUpper, 0.06, rng),
				material = Enum.Material.Grass,
				collide = true,
			})
		end
	end

	-- 층상 소나무·느티나무 식재(긴 축 따라 1~2그루, 파트 효율 유지)
	local primarySpecies = parcel.trees or "pine"
	local treeCount = math.clamp(math.floor(majorSpan / 36.0) + 1, 1, 2)
	for tIdx = 1, treeCount do
		if budgetLow(ctx) then
			break
		end
		local frac = (tIdx - 0.5) / treeCount - 0.5
		local alongOff = frac * math.max(2.0, majorSpan - 7.0)
		local crossOff = stepSign * (minorSpan * 0.18)
		local localPos = if stepAlongX
			then Vector3.new(crossOff, terraceTopY, alongOff)
			else Vector3.new(alongOff, terraceTopY, crossOff)
		local wp = (cf * CFrame.new(localPos)).Position
		if not pointBlocked(ctx, guard, wp.X, wp.Z, 2.2, 2.2, true) then
			local sp = if tIdx == 2 and primarySpecies == "pine" then "zelkova" else primarySpecies
			TreeBuilder.build(ctx, parent, sp, wp, rng, {
				age = if tIdx % 2 == 1 then "mature" else "mid",
				detail = 2,
			})
		end
	end

	-- 상록 관목/생울타리 덩어리(2~3개)
	local hedgeCount = math.clamp(math.floor(majorSpan / 22.0) + 1, 1, 3)
	for hIdx = 1, hedgeCount do
		if budgetLow(ctx) then
			break
		end
		local frac = (hIdx - 0.5) / hedgeCount - 0.5
		local alongOff = frac * math.max(2.0, majorSpan - 6.0)
		local crossOff = -stepSign * (minorSpan * 0.24)
		local localH = if stepAlongX
			then Vector3.new(crossOff, BASE_TOP_Y + 0.42, alongOff)
			else Vector3.new(alongOff, BASE_TOP_Y + 0.42, crossOff)
		local hCF = cf * CFrame.new(localH)
		local hSize = if stepAlongX
			then Vector3.new(1.5, 0.90, math.min(5.2, majorSpan * 0.28))
			else Vector3.new(math.min(5.2, majorSpan * 0.28), 0.90, 1.5)
		placeHedgeBlob(ctx, parent, hCF, hSize, rng)
	end

	-- 옹벽 발치 잡초 1포기
	if not budgetLow(ctx) then
		local footLocal = if stepAlongX
			then Vector3.new(-stepSign * (minorSpan * 0.16), BASE_TOP_Y, 0)
			else Vector3.new(0, BASE_TOP_Y, -stepSign * (minorSpan * 0.16))
		local footP = (cf * CFrame.new(footLocal)).Position
		if DistrictBounds.contains(footP.X, footP.Z, 0.5) then
			WallWeeds.tuft(ctx, parent, footP, 0.9, rng, 2)
		end
	end
end

-- ── 4) 외곽 노외·노변 주차장(parking_lot) ────────────────────────────────────
-- 아스팔트 바닥 + 2.5×5.0m 백색 구획선 + 차막이 + Vehicles.car 저밀도 인스턴싱 차량
local function buildParkingLot(
	ctx: Util.Ctx,
	parent: Instance,
	guard: GuardIndex,
	parcel: Types.EdgeParcelSpec,
	_rng: Random
): (number, number)
	local w = parcel.size[1]
	local d = parcel.size[2]
	local cf = Util.frameYaw(Vector3.new(parcel.center[1], 0, parcel.center[2]), parcel.yawDeg)

	-- 아스팔트 포장
	Util.part(ctx, parent, "EdgeParkingAsphalt", {
		size = Vector3.new(w, 0.10, d),
		cf = cf * CFrame.new(0, PARKING_TOP_Y - 0.05, 0),
		color = COLORS.asphalt,
		material = Enum.Material.Asphalt,
		collide = true,
	})

	-- 긴 축을 구획 진행 방향으로 잡는다
	local alongX = w >= d
	local lotCF = if alongX then cf else cf * CFrame.Angles(0, math.rad(90), 0)
	local spanW = if alongX then w else d
	local spanD = if alongX then d else w

	-- 뒤쪽 화강석 경계석 1본
	Util.part(ctx, parent, "EdgeParkingCurb", {
		size = Vector3.new(spanW, 0.18, 0.22),
		cf = lotCF * CFrame.new(0, PARKING_TOP_Y + 0.06, -spanD * 0.5 + 0.14),
		color = COLORS.graniteWall,
		material = Enum.Material.Granite,
		collide = true,
	})

	local bayW = 2.5
	local bayD = 5.0
	local bayCount = math.clamp(math.floor((spanW - 1.6) / bayW), 2, 11)
	local totalRowW = bayCount * bayW
	local lineY = PARKING_TOP_Y + 0.012

	-- 1열(또는 깊이 >= 16m 이면 양면 2열) 배치
	local rowOffsets: { { z: number, faceSign: number } } = {}
	if spanD >= 16.5 then
		table.insert(rowOffsets, { z = -spanD * 0.5 + bayD * 0.5 + 0.5, faceSign = 1 })
		table.insert(rowOffsets, { z = spanD * 0.5 - bayD * 0.5 - 0.5, faceSign = -1 })
	else
		table.insert(rowOffsets, { z = -spanD * 0.5 + bayD * 0.5 + 0.5, faceSign = 1 })
	end

	local baysBuilt = 0
	local carsBuilt = 0
	local alongVec = lotCF.RightVector
	local baseFwd = -lotCF.LookVector -- 로컬 +Z

	for rIdx, rSpec in rowOffsets do
		if budgetLow(ctx) then
			break
		end
		-- 뒤쪽 통짜 경계선 1파트
		local backZ = rSpec.z - rSpec.faceSign * (bayD * 0.5 - 0.06)
		Util.part(ctx, parent, "EdgeParkingLine", {
			size = Vector3.new(totalRowW + 0.12, 0.012, 0.12),
			cf = lotCF * CFrame.new(0, lineY, backZ),
			color = COLORS.lineWhite,
			material = Enum.Material.SmoothPlastic,
		})

		-- 구획 구분선(bayCount + 1 개)
		for k = 0, bayCount do
			if budgetLow(ctx) then
				break
			end
			local lx = -totalRowW * 0.5 + k * bayW
			Util.part(ctx, parent, "EdgeParkingLine", {
				size = Vector3.new(0.11, 0.012, bayD),
				cf = lotCF * CFrame.new(lx, lineY, rSpec.z),
				color = COLORS.lineWhite,
				material = Enum.Material.SmoothPlastic,
			})
		end

		for k = 1, bayCount do
			if budgetLow(ctx) then
				break
			end
			local lx = -totalRowW * 0.5 + (k - 0.5) * bayW
			local bayWorld = (lotCF * CFrame.new(lx, 0, rSpec.z)).Position
			if pointBlocked(ctx, guard, bayWorld.X, bayWorld.Z, 1.4, 0.8, false) then
				continue
			end

			-- 콘크리트 차막이
			local stopZ = rSpec.z - rSpec.faceSign * (bayD * 0.5 - 0.95)
			Util.part(ctx, parent, "EdgeWheelStop", {
				size = Vector3.new(1.60, 0.12, 0.16),
				cf = lotCF * CFrame.new(lx, PARKING_TOP_Y + 0.06, stopZ),
				color = COLORS.wheelStop,
				material = Enum.Material.Concrete,
				collide = true,
				tag = Util.TAG_MID,
			})
			baysBuilt += 1

			-- 저밀도(38%) 주차 차량(구획별 독립 PRNG + SurfaceAppearance 틴트)
			local bayRng = Random.new(Util.hash(ctx.seed, "edgebay", parcel.id, rIdx * 67 + k * 29))
			if bayRng:NextNumber() < 0.38 and not budgetLow(ctx) then
				local pick = bayRng:NextNumber()
				local carType = if pick < 0.22
					then Vehicles.TYPES.compact
					elseif pick < 0.65 then Vehicles.TYPES.sedan
					else Vehicles.TYPES.suv
				local reversePark = bayRng:NextNumber() < 0.75
				local faceSign = if reversePark then rSpec.faceSign else -rSpec.faceSign
				local facing = (baseFwd * faceSign).Unit
				local jYaw = math.rad((bayRng:NextNumber() - 0.5) * 6.0)
				local cFacing = (CFrame.Angles(0, jYaw, 0) * facing).Unit
				local carPos = bayWorld + alongVec * ((bayRng:NextNumber() - 0.5) * 0.24)
				if not pointBlocked(ctx, guard, carPos.X, carPos.Z, 1.8, 1.2, true) then
					local cRoll = bayRng:NextNumber()
					local carCol: Color3 = if cRoll < 0.35
						then Color3.fromRGB(252, 252, 250)
						elseif cRoll < 0.57 then Color3.fromRGB(204, 208, 214)
						elseif cRoll < 0.75 then Color3.fromRGB(56, 58, 64)
						elseif cRoll < 0.88 then Color3.fromRGB(118, 122, 128)
						elseif cRoll < 0.94 then Color3.fromRGB(78, 96, 130)
						elseif cRoll < 0.97 then Color3.fromRGB(214, 204, 186)
						else Color3.fromRGB(154, 68, 72)
					local prevChildren = #parent:GetChildren()
					local added = Vehicles.car(
						ctx,
						parent,
						carPos,
						cFacing,
						PARKING_TOP_Y,
						carType,
						carCol,
						2
					)
					if added > 0 then
						carsBuilt += 1
						local children = parent:GetChildren()
						local placed = if #children > prevChildren then children[#children] else nil
						if placed then
							for _, desc in placed:GetDescendants() do
								if desc:IsA("MeshPart") then
									desc.Color = carCol
									if
										desc.TextureID ~= ""
										and not desc:FindFirstChildOfClass("SurfaceAppearance")
									then
										local sa = Instance.new("SurfaceAppearance")
										sa.ColorMap = desc.TextureID
										pcall(function()
											(sa :: any).Color = carCol
										end)
										sa.Parent = desc
									end
								end
							end
						end
					end
				end
			end
		end
	end

	return baysBuilt, carsBuilt
end

-- ── 5) 공원·마당(park / courtyard) ───────────────────────────────────────────
-- 5월 녹음 잔디 + 인터로킹 산책로 + 목재 벤치 + 그늘목(느티/벚/소나무) + 생울타리
local function buildParkOrCourtyard(
	ctx: Util.Ctx,
	parent: Instance,
	guard: GuardIndex,
	parcel: Types.EdgeParcelSpec,
	rng: Random
)
	local w = parcel.size[1]
	local d = parcel.size[2]
	local cf = Util.frameYaw(Vector3.new(parcel.center[1], 0, parcel.center[2]), parcel.yawDeg)
	local isPark = parcel.kind == "park"

	-- 5월 잔디 광장 바탕
	Util.part(ctx, parent, "EdgeParkLawn", {
		size = Vector3.new(w, 0.10, d),
		cf = cf * CFrame.new(0, BASE_TOP_Y - 0.05, 0),
		color = Util.lerpColor(COLORS.parkLawn, 0.05, rng),
		material = Enum.Material.Grass,
		collide = true,
	})

	-- 인터로킹 보행 산책로(긴 축 종단 + 중앙 소광장)
	local alongX = w >= d
	local longSpan = if alongX then w else d
	local shortSpan = if alongX then d else w
	local pathW = if isPark then 2.6 else 1.8

	Util.part(ctx, parent, "EdgeParkWalkway", {
		size = if alongX
			then Vector3.new(longSpan - 1.2, 0.09, pathW)
			else Vector3.new(pathW, 0.09, longSpan - 1.2),
		cf = cf * CFrame.new(0, WALK_TOP_Y - 0.045, 0),
		color = COLORS.walkPaving,
		material = Enum.Material.Pavement,
		collide = true,
	})
	if isPark and shortSpan >= 14.0 then
		Util.part(ctx, parent, "EdgeParkPlaza", {
			size = Vector3.new(math.min(7.5, w * 0.42), 0.10, math.min(7.5, d * 0.42)),
			cf = cf * CFrame.new(0, WALK_TOP_Y - 0.04, 0),
			color = COLORS.walkPaving,
			material = Enum.Material.Pavement,
			collide = true,
		})
	end

	-- 목재 벤치(공원 3개, 소마당 1~2개)
	local benchCount = if isPark then 3 else (if longSpan >= 14 then 2 else 1)
	for bIdx = 1, benchCount do
		if budgetLow(ctx) then
			break
		end
		local frac = if benchCount == 1 then 0 else ((bIdx - 0.5) / benchCount - 0.5) * 0.72
		local sideSign = if bIdx % 2 == 1 then 1 else -1
		local bOff = sideSign * (pathW * 0.5 + 0.85)
		local bCF = if alongX
			then cf * CFrame.new(frac * longSpan, 0, bOff)
			else cf * CFrame.new(bOff, 0, frac * longSpan) * CFrame.Angles(0, math.rad(90), 0)
		Util.part(ctx, parent, "EdgeParkBenchSeat", {
			size = Vector3.new(1.85, 0.10, 0.48),
			cf = bCF * CFrame.new(0, WALK_TOP_Y + 0.40, 0),
			color = COLORS.benchWood,
			material = Enum.Material.Wood,
			collide = true,
			shadow = true,
		})
		Util.part(ctx, parent, "EdgeParkBenchFrame", {
			size = Vector3.new(1.65, 0.40, 0.40),
			cf = bCF * CFrame.new(0, WALK_TOP_Y + 0.20, 0),
			color = COLORS.benchMetal,
			material = Enum.Material.Metal,
			collide = true,
		})
	end

	-- 경계 담장(courtyard 에 stone_wall 등 지정된 경우)
	if parcel.fenceStyle then
		local p1 = (cf * CFrame.new(-w * 0.48, 0, d * 0.48)).Position
		local p2 = (cf * CFrame.new(w * 0.48, 0, d * 0.48)).Position
		buildFenceSegment(ctx, parent, p1, p2, parcel.fenceStyle)
	end

	-- 그늘목(느티/벚/소나무)
	local species = parcel.trees or "zelkova"
	local treeCount = if isPark then 2 else 1
	for tIdx = 1, treeCount do
		if budgetLow(ctx) then
			break
		end
		local frac = if treeCount == 1 then 0 else ((tIdx - 0.5) / treeCount - 0.5) * 0.74
		local sideSign = if tIdx % 2 == 1 then -1 else 1
		local crossOff = sideSign * math.max(pathW * 0.5 + 2.0, shortSpan * 0.28)
		local tLocal = if alongX
			then Vector3.new(frac * longSpan, BASE_TOP_Y, crossOff)
			else Vector3.new(crossOff, BASE_TOP_Y, frac * longSpan)
		local wp = (cf * CFrame.new(tLocal)).Position
		if not pointBlocked(ctx, guard, wp.X, wp.Z, 2.2, 2.0, true) then
			TreeBuilder.build(ctx, parent, species, wp, rng, {
				age = if tIdx == 1 then "mature" else "mid",
				detail = 2,
			})
		end
	end

	-- 관목 덩어리(2개)
	for hIdx = 1, 2 do
		if budgetLow(ctx) then
			break
		end
		local signA = if hIdx == 1 then -1 else 1
		local hLocal = if alongX
			then Vector3.new(
				signA * (longSpan * 0.34),
				BASE_TOP_Y + 0.40,
				-signA * (shortSpan * 0.30)
			)
			else Vector3.new(
				-signA * (shortSpan * 0.30),
				BASE_TOP_Y + 0.40,
				signA * (longSpan * 0.34)
			)
		placeHedgeBlob(ctx, parent, cf * CFrame.new(hLocal), Vector3.new(2.2, 0.85, 2.0), rng)
	end
end

function EdgeLand.build(ctx: Util.Ctx): number
	if ctx.root:FindFirstChild("EdgeLand") then
		return 0
	end
	local before = ctx.total
	local model = Util.model("EdgeLand", ctx.root)
	model:SetAttribute("LOD", "mid")
	model:SetAttribute("season", SeasonSpec.SEASON)
	model:SetAttribute("parcelCount", #EdgeParcels.PARCELS)

	local guard = buildGuardIndex()
	local rng = Util.rng(ctx, "edge_land", 202605)

	-- 1) 6개 외곽 방벽 기단 0.2m 앞 연속 녹지·자갈 완충띠
	local vergeParts = buildBarrierVerge(ctx, model, guard, rng)

	-- 2) 44개 외곽 필지 생성
	local builtParcels = 0
	local skippedParcels = 0
	local totalBays = 0
	local totalCars = 0

	for _, parcel in EdgeParcels.PARCELS do
		if budgetLow(ctx) then
			skippedParcels += 1
			continue
		end
		local cf = Util.frameYaw(Vector3.new(parcel.center[1], 0, parcel.center[2]), parcel.yawDeg)
		if not boxClear(ctx, guard, cf, parcel.size[1], parcel.size[2], 0.8, 0.4, true) then
			skippedParcels += 1
			Util.skip(ctx, "edgeParcelBlocked")
			continue
		end

		local pModel = Util.model("Edge_" .. parcel.id, model)
		pModel:SetAttribute("edge", parcel.edge)
		pModel:SetAttribute("kind", parcel.kind)
		pModel:SetAttribute("verified", parcel.verified)
		pModel:SetAttribute("source", parcel.source)

		if parcel.kind == "farm_field" or parcel.kind == "orchard" then
			buildFarmOrOrchard(ctx, pModel, guard, parcel, rng)
		elseif parcel.kind == "sloped_green" or parcel.kind == "retaining_terrace" then
			buildGreenOrTerrace(ctx, pModel, guard, parcel, rng)
		elseif parcel.kind == "parking_lot" then
			local bays, cars = buildParkingLot(ctx, pModel, guard, parcel, rng)
			totalBays += bays
			totalCars += cars
		elseif parcel.kind == "park" or parcel.kind == "courtyard" then
			buildParkOrCourtyard(ctx, pModel, guard, parcel, rng)
		end

		builtParcels += 1
	end

	local parts = ctx.total - before
	model:SetAttribute("parts", parts)
	model:SetAttribute("vergeParts", vergeParts)
	model:SetAttribute("builtParcels", builtParcels)
	model:SetAttribute("skippedParcels", skippedParcels)
	model:SetAttribute("parkingBays", totalBays)
	model:SetAttribute("parkedCars", totalCars)
	ctx.stats.edgeLandParcels = builtParcels
	ctx.stats.edgeLandBays = totalBays
	ctx.stats.edgeLandCars = totalCars
	return parts
end

EdgeLand.buildAll = EdgeLand.build

return EdgeLand
