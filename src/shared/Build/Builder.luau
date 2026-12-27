--!strict
-- 데이터 → 인스턴스 변환기. 빌더는 데이터만 읽고, 여기서만 파트를 만든다.

local ServerStorage = game:GetService("ServerStorage")
local Config = require(script.Parent.Parent.Config)
local Geometry = require(script.Parent.Geometry)
local School = require(script.Parent.Kits.School)
local Shophouse = require(script.Parent.Kits.Shophouse)
local Apartment = require(script.Parent.Kits.Apartment)
local Roadside = require(script.Parent.Kits.Roadside)
local Street = require(script.Parent.Kits.Street)
local RoadNet = require(script.Parent.Kits.RoadNet)
local CadastralGround = require(script.Parent.Kits.CadastralGround)
local PerimeterBarrier = require(script.Parent.Kits.PerimeterBarrier)
local ApartmentSite = require(script.Parent.Kits.ApartmentSite)
local Sites = require(script.Parent.Parent.Data.Sites)
local StreetscapeUtil = require(script.Parent.Streetscape.Util)
local Corners = require(script.Parent.Streetscape.Corners)
local Garages = require(script.Parent.Interior.Garages)
local SchoolInterior = require(script.Parent.Interior.SchoolInterior)
local ShopFit = require(script.Parent.Interior.ShopFit)
local RunService = game:GetService("RunService")
local DistrictBounds = require(script.Parent.Parent.Data.DistrictBounds)
local Interior = require(script.Parent.Kits.Interior)
local StreetFurniture = require(script.Parent.Kits.StreetFurniture)
local Playground = require(script.Parent.Kits.Playground)
local VacantLots = require(script.Parent.Kits.VacantLots)
local Blocks = require(script.Parent.Parent.Data.Blocks)
local Streets = require(script.Parent.Parent.Data.Streets)
local StreetsJeongha = require(script.Parent.Parent.Data.StreetsJeongha)
local VWorldBlocks = require(script.Parent.Parent.Data.VWorldBlocks)
local BuildingPlacement = require(script.Parent.Parent.Data.BuildingPlacement)
local RoadviewShops = require(script.Parent.Parent.Data.RoadviewShops)
local RoadProfiles = require(script.Parent.Parent.Data.RoadProfiles)
local FacadeDetail = require(script.Parent.Details.FacadeDetail)
local SignDetail = require(script.Parent.Details.SignDetail)
local KitFacade = require(script.Parent.Details.KitFacade)
local Landmarks = require(script.Parent.Landmarks)
local FakeWalls = require(script.Parent.Landmarks.FakeWalls)
local CoasterBuild = require(script.Parent.Playground.CoasterBuild)
local DetailProps = require(script.Parent.DetailProps)
local SchoolWindows = require(script.Parent.Details.SchoolWindows)
local StreetscapeDetail = require(script.Parent.Details.StreetscapeDetail)
local FacadeOrienter = require(script.Parent.Exterior.FacadeOrienter)
local ExteriorPbr = require(script.Parent.Materials.ExteriorPbr)
local StreetTopology = require(script.Parent.Roads.StreetTopology)
local GeometryAudit = require(script.Parent.QA.GeometryAudit)
local RoadNetworkData = require(script.Parent.Parent.Data.RoadNetwork)
local MaterialLibrary = require(script.Parent.Materials.MaterialLibrary)
local Streetscape = require(script.Parent.Streetscape)
local SignSurface = require(script.Parent.Signs.SignSurface)
local Presets = require(script.Parent.Parent.Lighting.Presets)

local Builder = {}
local lastById: { [string]: any } = {}

-- 빌드 단계: school → streets(랜드마크) → sample → full 순서로 검증하며 올린다.
-- 2026-10-24: VWorld 회전각(90도 오차) 및 정문·교사동 배치 수정 완료 → full 빌드 활성화.
local STAGE: string = "full"

-- ── 디테일 계층 집계 ─────────────────────────────────────
-- buildStreets/buildOne 이 이 값들을 사용하므로 반드시 그보다 위에서 선언한다.
local DETAIL_HASH_OFFSET = 7

local detailFailures = {
	FacadeDetail = 0,
	SignDetail = 0,
	Streetscape = 0,
	emptyFacade = 0,
	firstFacade = nil :: string?,
	firstSign = nil :: string?,
	firstStreet = nil :: string?,
	ids = {} :: { string },
}
local detailPartsAdded = 0

-- 집계 초기화는 선언된 지역을 재사용한다 (재선언하면 이전 값이 사라져 nil 이 된다).
local function resetDetailStats()
	detailFailures.FacadeDetail = 0
	detailFailures.SignDetail = 0
	detailFailures.Streetscape = 0
	detailFailures.emptyFacade = 0
	detailFailures.firstFacade = nil
	detailFailures.firstSign = nil
	detailFailures.firstStreet = nil
	detailFailures.ids = {}
	detailPartsAdded = 0
end

type Kit = (any) -> Model

local KITS: { [string]: Kit } = {
	school = School.build,
	shophouse = Shophouse.build,
	apartment = Apartment.build,
	lamp = Roadside.build,
	pole = Roadside.build,
	tree = Roadside.build,
	busstop = Roadside.build,
	classroom = Interior.buildClassroom,
	aptcore = Interior.buildAptCore,
}

local function createFreshFolder(): Folder
	local folder = Instance.new("Folder")
	folder.Name = Config.DistrictFolderName
	folder.Parent = workspace
	return folder
end

-- VWorld 회전각 적용: 모델 전체를 기록 중심축 기준으로 Y 회전.
-- (키트는 축정렬로 만들고 여기서 한 번에 돌린다)
local function applyRotation(model: Model, record: any)
	local rot = record.rotationY
	if rot == nil or rot == 0 then
		return
	end
	local ox = record.params.offsetX or 0
	local oz = record.params.offsetZ or 0
	local spm = Config.StudsPerMeter
	local pivot = CFrame.new(ox * spm, 0, oz * spm)
	local r = CFrame.Angles(0, math.rad(rot), 0)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = pivot * r * (pivot:Inverse() * d.CFrame)
		end
	end
end

local lastTopoReport: any = nil
local lastResolvedStreets: { any }? = nil

local function buildStreets(parent: Instance)
	local allStreets: { any } = {}
	local overrides = StreetsJeongha.sidewalkOverride :: { [string]: any }?
	for _, raw in Streets do
		local ov = if overrides and type(raw.name) == "string" then overrides[raw.name] else nil
		if ov then
			local copy = table.clone(raw)
			if type(copy.x) == "number" and type(ov.dx) == "number" then
				copy.x = copy.x + ov.dx
			end
			table.insert(allStreets, copy)
		else
			table.insert(allStreets, raw)
		end
	end
	for _, extra in StreetsJeongha.streets do
		local vertical = extra.vertical == true
		local base = if vertical then (extra.x or 0) else (extra.z or 0)
		local center = if vertical then (extra.zCenter or 0) else (extra.xCenter or 0)
		local half = (extra.length or 0) * 0.5
		local rad = math.rad(extra.rotationY or 0)
		local pivot = if vertical
			then Vector3.new(base, 0, center)
			else Vector3.new(center, 0, base)
		local a = if vertical
			then Vector3.new(base, 0, center - half)
			else Vector3.new(center - half, 0, base)
		local b = if vertical
			then Vector3.new(base, 0, center + half)
			else Vector3.new(center + half, 0, base)
		local r = CFrame.new(pivot) * CFrame.Angles(0, rad, 0)
		local pa = (r * CFrame.new(a - pivot)).Position
		local pb = (r * CFrame.new(b - pivot)).Position
		if DistrictBounds.contains(pa.X, pa.Z, 0) and DistrictBounds.contains(pb.X, pb.Z, 0) then
			table.insert(allStreets, extra)
		end
	end
	-- Stage 1: 이음매 스냅 + 교차로 절단(보도·연석·차선)
	do
		local okT, resolved, rep = pcall(StreetTopology.resolve, allStreets, RoadNetworkData)
		if okT then
			allStreets = resolved
			lastResolvedStreets = resolved
			parent:SetAttribute("topoSnapped", rep.snapped)
			parent:SetAttribute("topoMaxSnapM", rep.maxSnapM)
			parent:SetAttribute("topoCuts", rep.cuts)
			parent:SetAttribute("topoRoadNetCuts", rep.roadNetCuts)
			parent:SetAttribute("topoCrosswalksMoved", rep.crosswalksMoved or 0)
			parent:SetAttribute("audit_seamGaps", rep.seamGaps)
			lastTopoReport = rep
			print(
				string.format(
					"[Builder] street topology: snapped=%d (max %.2fm) streetCuts=%d roadNetCuts=%d seamGaps=%d",
					rep.snapped,
					rep.maxSnapM,
					rep.cuts,
					rep.roadNetCuts,
					rep.seamGaps
				)
			)
		else
			warn("[Builder] StreetTopology.resolve failed:", resolved)
			parent:SetAttribute("topoError", string.sub(tostring(resolved), 1, 300))
		end
	end

	for _, params in allStreets do
		local road = Street.build(params)
		road.Parent = parent
		-- 도로 축 부속(가공선·그레이팅·맨홀 등). 실패해도 노면은 그대로 둔다.
		local profile = RoadProfiles.forStreet(params.name)
		local ok, added = pcall(StreetscapeDetail.attach, road, params, profile)
		if ok and typeof(added) == "number" then
			detailPartsAdded += added
		else
			detailFailures.Streetscape += 1
			detailFailures.firstStreet = detailFailures.firstStreet or tostring(added)
		end
	end

	local okFurn, furnA, furnB = pcall(StreetFurniture.attachToStreets, parent, allStreets)
	if okFurn then
		if typeof(furnB) == "number" then
			detailPartsAdded += furnB
			parent:SetAttribute("streetFurnitureModels", furnA)
			parent:SetAttribute("streetFurnitureParts", furnB)
		elseif typeof(furnA) == "number" then
			detailPartsAdded += furnA
			parent:SetAttribute("streetFurnitureParts", furnA)
		end
	else
		warn("[Builder] StreetFurniture.attachToStreets failed:", furnA)
	end
end

-- 로드뷰 검증 팩트 오버레이(RoadviewShops) → record.params 병합.
-- vworld_import.py 재생성 후에도 상호/외장/verified가 유지되도록 빌드 시점에 적용한다.
local function mergeRoadviewFacts(records: { any }): number
	local merged = 0
	for _, record in records do
		local facts = RoadviewShops[record.id] or RoadviewShops[record.name]
		if facts then
			local p = record.params
			if p then
				if facts.sign ~= nil then
					p.signText = if facts.sign ~= "" then facts.sign else nil
				end
				if facts.shopSigns ~= nil then
					p.shopSigns = facts.shopSigns
				end
				if facts.subSign ~= nil then
					p.subSignText = if facts.subSign ~= "" then facts.subSign else nil
				end
				if facts.verticalSign ~= nil then
					p.verticalSign = if facts.verticalSign ~= "" then facts.verticalSign else nil
				end
				if facts.style then
					p.style = facts.style
				end
				if facts.roofType then
					p.roofType = facts.roofType
				end
				if facts.signColor then
					p.signColor = facts.signColor
				end
				if facts.awningColor then
					p.awningColor = facts.awningColor
				end
				if facts.floors then
					p.floors = facts.floors
				end
				if facts.piloti ~= nil then
					p.piloti = facts.piloti
				end
				if facts.deck ~= nil then
					p.deck = facts.deck
				end
				if facts.stoneFascia ~= nil then
					p.stoneFascia = facts.stoneFascia
				end
				if facts.roofSign ~= nil then
					p.roofSign = facts.roofSign
				end
				if facts.spire ~= nil then
					p.spire = facts.spire
				end
				if facts.facing then
					p.facing = facts.facing
				end
				if facts.noSign ~= nil then
					p.noSign = facts.noSign
				end
				if facts.interior ~= nil then
					p.interior = facts.interior
				end
				-- quarterTurn: 같은 바닥 사각형을 키트 축만 90° 돌려 표현(폭↔깊이 교환, 회전각 +90°).
				-- VWorld 회전각이 ±90° 근처라 실제 정면이 키트 측면에 걸린 건물을 정면 키트로 맞춘다.
				-- 데이터 테이블은 require 캐시에 남으므로 한 번만 적용한다.
				if facts.quarterTurn == 1 and not record._quarterTurned then
					p.width, p.depth = p.depth, p.width
					record.rotationY = (record.rotationY or 0) + 90
					record._quarterTurned = true
				end
			end
			if facts.verified ~= nil then
				record.verified = facts.verified
			end
			merged += 1
		end
	end
	return merged
end

-- 플레이 중에는 쉬지 않고 10초 넘게 도는 스크립트가 강제 종료된다(빌드 약 15초). 단계 사이에 한 프레임 쉰다.
local lastBreath = 0
local function breathe()
	if RunService:IsRunning() and os.clock() - lastBreath > 1 then
		task.wait()
		lastBreath = os.clock()
	end
end

-- 도로에 맞춘 건물 보정(이동·크기·정면 방향). 데이터 테이블은 require 캐시에 남으므로 한 번만 적용한다.
local function applyPlacement(records: { any }): number
	local n = 0
	for _, record in records do
		local fix = BuildingPlacement[record.id]
		local p = record.params
		if not fix or not p or record._placed then
			continue
		end
		record._placed = true
		p.offsetX += fix.dx or 0
		p.offsetZ += fix.dz or 0
		p.width -= fix.cut or 0
		p.depth -= fix.cut or 0
		if fix.facing then
			p.facing = fix.facing
		end
		if fix.quarterTurn and not record._quarterTurned then
			p.width, p.depth = p.depth, p.width
			record.rotationY = (record.rotationY or 0) + 90
			record._quarterTurned = true
			if p.columns then
				p.columns = math.max(2, math.round(p.width / 3.5))
			end
		end
		n += 1
	end
	return n
end

-- lighting-atmosphere 스킬 적용: 안동 분지 원근감(Atmosphere) 및 자연광 후처리
local function setupLighting()
	local Lighting = game:GetService("Lighting")
	pcall(Presets.setupBase)
	local clock = (Presets :: any).DEFAULT_CLOCK or 15.0
	Lighting.ClockTime = clock
	pcall(Presets.apply, clock)
end

-- 파사드/간판 디테일 배선. 좌표·치수는 절대 바꾸지 않고 파트만 덧붙인다.
-- 실패해도 기본 형상은 유지되어야 하므로 pcall 로 격리하되, 실패는 반드시 집계해 보고한다.
-- 키트별 실제 치수 규칙. 디테일 좌표가 본체와 어긋나지 않으려면
-- 반드시 각 키트(Shophouse/Apartment)의 clamp 와 일치해야 한다.
--    Shophouse.luau:375-378   floorHeight 기본 3.6, floors clamp(1|2, 5)
--    Apartment.luau:107-109   floorHeight 기본 3.0, floors clamp(3, 15)
local function resolvedFloors(params: any, kind: string): (number, number)
	if kind == "apartment" then
		local fh: number = params.floorHeight or 3.0
		return math.clamp(params.floors or 5, 3, 15), fh
	end
	local piloti = params.piloti == true
	local fh: number = params.floorHeight or 3.6
	return math.clamp(params.floors or 3, if piloti then 2 else 1, 5), fh
end

-- Shophouse.resolveRoofType 과 동일한 판정 (Builder 는 키트 내부 함수를 부를 수 없다).
-- roofType 이 nil 이면 실제로는 경사지붕이 만들어질 수 있으므로, 평지붕 확정 조건만 true 로 본다.
local LOW_RISE_ROOF_TYPES = { "gable_green", "gable_red", "gable_blue", "hip_dark", "flat" }
local ROOF_KEYS =
	{ flat = true, gable_green = true, gable_red = true, gable_blue = true, hip_dark = true }

local function resolvedRoofType(params: any, rawFloors: number, h: number): string
	local paramRoofType = params.roofType
	if type(paramRoofType) == "string" and ROOF_KEYS[paramRoofType] then
		return paramRoofType
	end
	-- withRoofSign 근사: 검증된 상가는 옥상간판 조건이 아니라고 보고 flat 으로 본다.
	if params.roofSign == true then
		return "flat"
	end
	if rawFloors <= 2 then
		return LOW_RISE_ROOF_TYPES[(math.floor(h / 17) % #LOW_RISE_ROOF_TYPES) + 1]
	end
	if rawFloors == 3 and (math.floor(h / 53) % 5 == 0) then
		return "hip_dark"
	end
	return "flat"
end

local detailPropsStats =
	{ parts = 0, dropped = 0, buildings = 0, failed = 0, firstError = nil :: string? }

local function buildDetails(m: Model, record: any, profile: any): number
	local params = record.params or {}
	local kind: string = tostring(record.kind)
	if kind ~= "shophouse" and kind ~= "apartment" then
		return 0
	end
	local rawFloors: number = params.floors or (if kind == "apartment" then 5 else 3)
	local floors, floorHeight = resolvedFloors(params, kind)
	-- 해시: 좌표 조합은 충돌이 잦으므로(43동 중복) id 문자열까지 섞는다.
	local h: number = math.abs(
		math.floor((params.offsetX or 0) * DETAIL_HASH_OFFSET + (params.offsetZ or 0))
	) + 1
	local idStr: string = tostring(record.id or record.name or "")
	for i = 1, #idStr do
		h = (h * 31 + string.byte(idStr, i)) % 2147483647
	end
	-- 키트가 실제로 고른 지붕(Shophouse 가 roofType 속성으로 기록)을 우선한다. 근사 판정은 예비용.
	local builtRoof = m:GetAttribute("roofType")
	local roofType: string = if kind == "apartment"
		then "flat"
		elseif type(builtRoof) == "string" then builtRoof
		else resolvedRoofType(params, rawFloors, math.abs(math.floor(h)))
	local ctx = {
		ox = params.offsetX or 0,
		oz = params.offsetZ or 0,
		width = params.width or 8,
		depth = params.depth or 8,
		floors = floors,
		floorHeight = floorHeight,
		totalHeight = floors * floorHeight,
		facing = if params.facing == "north" then "north" else "south",
		detailLevel = profile.detailLevel or 1,
		hash = h,
		hasMainSign = record.verified == true and params.noSign ~= true,
		isVerified = record.verified == true,
		signBg = params.signColor or Color3.fromRGB(40, 42, 48),
		isShop = kind == "shophouse" and params.noSign ~= true,
		hasFlatRoof = roofType == "flat",
		roofType = roofType,
	}
	local added = 0
	-- 디테일 모듈은 매 건물마다 호출되므로, 실패는 전량 경고하면 로그가 폭발한다.
	-- 대신 실패한 건물 id 를 최대 5건까지 모아 빌드 말미에 한 번 보고한다.
	-- (실패를 조용히 삼키면 좌표 오류가 "성공 카운트"로 둔갑한다 — 감사 C6)
	local recordId: string = tostring(record.id or record.name)
	local ok1, n1 = pcall(FacadeDetail.build, m, record, profile, ctx)
	if ok1 and typeof(n1) == "number" and n1 == n1 then
		added += n1
		if n1 == 0 and ctx.floors >= 2 then
			detailFailures.emptyFacade += 1
		end
	else
		detailFailures.FacadeDetail += 1
		detailFailures.firstFacade = detailFailures.firstFacade or tostring(n1)
		if #detailFailures.ids < 5 then
			table.insert(detailFailures.ids, "facade:" .. recordId)
		end
	end
	local ok2, n2 = pcall(SignDetail.build, m, record, profile, ctx)
	if ok2 and typeof(n2) == "number" and n2 == n2 then
		added += n2
	else
		detailFailures.SignDetail += 1
		detailFailures.firstSign = detailFailures.firstSign or tostring(n2)
		if #detailFailures.ids < 5 then
			table.insert(detailFailures.ids, "sign:" .. recordId)
		end
	end
	-- 2026-12-16 통합: 입체 창(WindowKit)·옥상 설비(RooftopEquipment). 실패는 건물 단위로 격리.
	local ok3, n3 = pcall(KitFacade.build, m, record, ctx)
	if ok3 and typeof(n3) == "number" then
		added += n3
	else
		local st = KitFacade.stats()
		st.failed += 1
		st.firstError = st.firstError or tostring(n3)
	end
	-- 2026-12-17 DetailProps: 상가 깊이·골목 생활 디테일·입면 요철. 실패는 건물 단위 격리.
	local dpTier = DetailProps.tierFor(ctx.ox, ctx.oz)
	if dpTier then
		local okS, sides, clr = pcall(KitFacade.sidesFor, record, ctx)
		if not okS then
			sides, clr = nil, nil
		end
		local ok4, r4 = pcall(DetailProps.apply, m, {
			id = recordId,
			kind = kind,
			ox = ctx.ox,
			oz = ctx.oz,
			width = ctx.width,
			depth = ctx.depth,
			floors = ctx.floors,
			floorHeight = ctx.floorHeight,
			totalHeight = ctx.totalHeight,
			facing = ctx.facing,
			hasFlatRoof = ctx.hasFlatRoof,
			isShop = ctx.isShop,
			columns = params.columns,
			windowKit = dpTier ~= "far",
			kitRooftop = dpTier ~= "far" and ctx.hasFlatRoof,
			sides = sides,
			clearance = clr,
			awning = params.awning,
			awningColor = params.awningColor,
		}, { tier = dpTier })
		if ok4 and type(r4) == "table" then
			added += r4.parts
			detailPropsStats.parts += r4.parts
			detailPropsStats.dropped += r4.dropped or 0
			detailPropsStats.buildings += 1
		else
			detailPropsStats.failed += 1
			detailPropsStats.firstError = detailPropsStats.firstError or tostring(r4)
		end
	end
	return added
end

local function buildOne(record: any, folder: Instance): boolean
	local pos = require(script.Parent.Parent.Data.SurveyedFootprintOffsets)[record.id]
	if pos then
		record.params.offsetX = pos.x
		record.params.offsetZ = pos.z
	end
	local normRec = FacadeOrienter.normalizeRecord(record)
	local kit = KITS[normRec.kind]
	if not kit then
		warn(
			string.format(
				"[Builder] unknown kind '%s' (block %s)",
				tostring(normRec.kind),
				tostring(normRec.id)
			)
		)
		return false
	end
	local ok, model = pcall(kit, normRec)
	if not ok or typeof(model) ~= "Instance" then
		warn(string.format("[Builder] block %s failed: %s", tostring(normRec.id), tostring(model)))
		return false
	end
	local m = model :: Model
	local profile = RoadProfiles.get(normRec.name)
	local details = buildDetails(m, normRec, profile)
	detailPartsAdded += details
	applyRotation(m, normRec)
	local okC, canopyAdded = pcall(FacadeOrienter.attachCanopyDetails, m, normRec)
	if okC and typeof(canopyAdded) == "number" then
		detailPartsAdded += canopyAdded
		details += canopyAdded
	end
	m:SetAttribute("detailParts", details)
	m.Parent = folder
	return true
end

-- ── 실내 상가 겹침 정리 ──────────────────────────────────
-- VWorld 외곽선이 겹치거나 너무 붙은 이웃 건물의 벽·차양·문틀이 실내로 파고들면
-- 그 상가를 실내 없이(1층 통 몸통) 다시 짓는다. 외곽선 자체의 정정은 로드뷰 대조 단계에서 한다.
local INTRUSION_MARGIN = 0.2 -- m. 실내 공간을 이만큼 안쪽으로 줄여 검사(맞닿은 벽면은 침범으로 보지 않음)

local function intrudedInteriors(folder: Instance): { Model }
	local shrink = 2 * INTRUSION_MARGIN * Config.StudsPerMeter
	local probe = Instance.new("Part")
	probe.Anchored = true
	probe.CanCollide = false
	probe.Transparency = 1
	probe.Parent = workspace
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local found: { Model } = {}
	for _, child in folder:GetChildren() do
		local floor = child:FindFirstChild("ShopFloor")
		local ceiling = child:FindFirstChild("ShopCeiling")
		if
			child:IsA("Model")
			and child:GetAttribute("interior") ~= nil
			and floor
			and floor:IsA("BasePart")
			and ceiling
			and ceiling:IsA("BasePart")
		then
			local h = ceiling.Position.Y - floor.Position.Y
			probe.Size = Vector3.new(
				math.max(0.5, floor.Size.X - shrink),
				math.max(0.5, h - shrink),
				math.max(0.5, floor.Size.Z - shrink)
			)
			probe.CFrame = floor.CFrame * CFrame.new(0, h / 2, 0)
			local roads = folder:FindFirstChild("RoadNetwork")
			local cad = folder:FindFirstChild("CadastralGround")
			local excl: { Instance } = { child, probe }
			if roads then
				table.insert(excl, roads)
			end
			if cad then
				table.insert(excl, cad)
			end
			overlap.FilterDescendantsInstances = excl
			for _, p in workspace:GetPartsInPart(probe, overlap) do
				if p:IsDescendantOf(folder) then
					table.insert(found, child)
					break
				end
			end
		end
	end
	probe:Destroy()
	return found
end

local function sealIntrudedInteriors(folder: Instance, byId: { [string]: any }): number
	local sealed = 0
	-- 다시 지은 통 몸통이 또 다른 실내를 침범할 수 있으므로 몇 번 반복한다.
	for _ = 1, 3 do
		local intruded = intrudedInteriors(folder)
		if #intruded == 0 then
			break
		end
		for _, m in intruded do
			local record = byId[tostring(m:GetAttribute("blockId"))]
			if record and record.params then
				record.params.interiorBlocked = true
				local details = m:GetAttribute("detailParts")
				if type(details) == "number" then
					detailPartsAdded -= details
				end
				m:Destroy()
				buildOne(record, folder)
				sealed += 1
			end
		end
	end
	return sealed
end

local function buildInto(folder: Folder)
	local built = 0
	local skipped = 0

	-- 디테일 집계는 빌드마다 초기화 (재빌드 시 누적 방지)
	resetDetailStats()
	KitFacade.resetStats()
	detailPropsStats.parts, detailPropsStats.dropped, detailPropsStats.buildings, detailPropsStats.failed, detailPropsStats.firstError =
		0, 0, 0, 0, nil
	-- 커스텀 MaterialVariant 보장(플레이스 저장과 무관). ExteriorPbr 가 이름으로 찾는다.
	local okMat, matCreated = pcall(MaterialLibrary.ensure)
	if not okMat then
		warn("[Builder] MaterialLibrary.ensure failed:", matCreated)
	end
	-- 로드뷰 검증 오버레이 병합 (Blocks + VWorldBlocks 모두)
	local rvMerged = mergeRoadviewFacts(Blocks) + mergeRoadviewFacts(VWorldBlocks)
	print(string.format("[Builder] roadview overlay merged: %d buildings", rvMerged))
	print(
		string.format(
			"[Builder] road placement applied: %d buildings",
			applyPlacement(VWorldBlocks)
		)
	)
	KitFacade.setNeighbors({ Blocks, VWorldBlocks })

	-- 실내 겹침 정리용 id 색인. 지난 빌드의 판정(interiorBlocked)은 require 캐시에 남으므로 매번 지운다.
	local byId: { [string]: any } = {}
	for _, list in { Blocks, VWorldBlocks } do
		for _, record in list do
			byId[tostring(record.id)] = record
			if record.params then
				record.params.interiorBlocked = nil
			end
		end
	end
	lastById = byId

	-- 기본 Baseplate 격자가 Ground/Site와 Z-fighting 하지 않도록 아래로 내리고 텍스처 숨김
	local bp = workspace:FindFirstChild("Baseplate")
	if bp and bp:IsA("BasePart") then
		bp.Position = Vector3.new(0, -12, 0)
		local tex = bp:FindFirstChildOfClass("Texture")
		if tex then
			tex.Transparency = 1
		end
	end

	-- 지반 덮개: 정하동 플레이 가능 경계(6각형 L자)에 정확히 맞춰 4장으로 분할.
	-- 방벽 바깥으로 빈 회색 콘크리트 바닥이 튀어나오지 않는다.
	for _, r in DistrictBounds.GROUND_RECTS do
		local tileW = r.x1 - r.x0
		local tileD = r.z1 - r.z0
		Geometry.box({
			name = "Ground",
			size = Vector3.new(tileW, 0.2, tileD),
			position = Vector3.new((r.x0 + r.x1) * 0.5, -0.1, (r.z0 + r.z1) * 0.5),
			-- 2026-12-17: 밝은 흰 바닥(178,176,170) → 한국 도심 콘크리트·흙먼지 톤으로 낮춤(건물·보도 접지감)
			color = Color3.fromRGB(116, 113, 105),
			parent = folder,
			material = Enum.Material.Concrete,
			castShadow = false,
		})
	end

	-- 연속지적도·도시계획 공간시설 면 지반 (Ground 4장 위, RoadNetwork/Streets 아래)
	local okCad, cadModel, cadParts = pcall(CadastralGround.build)
	if okCad and cadModel then
		cadModel.Parent = folder
		folder:SetAttribute("cadastralParts", cadParts)
		print(string.format("[Builder] cadastral ground: %d parts", cadParts))
	else
		warn("[Builder] CadastralGround.build failed:", cadModel)
	end

	-- 플레이어 스폰 (동측 강남1길 정문 앞 X=114.3, Z=4.0, 정문 서쪽을 바라보도록 배치)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "GateSpawn"
	spawn.Anchored = true
	spawn.CanCollide = true
	spawn.Transparency = 1
	spawn.Size = Vector3.new(6, 1, 6)
	local spm = Config.StudsPerMeter
	spawn.CFrame = CFrame.lookAt(
		Vector3.new(109.8 * spm, 1.5, 4.0 * spm),
		Vector3.new(95.0 * spm, 2.0, 8.5 * spm)
	)
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end
	spawn.Parent = folder

	for _, record in Blocks do
		local p = record.params
		if
			record.id ~= "gangnam_elementary"
			and p
			and type(p.offsetX) == "number"
			and type(p.offsetZ) == "number"
			and not DistrictBounds.contains(p.offsetX, p.offsetZ, 0)
		then
			skipped += 1
			continue
		end
		breathe()
		if buildOne(record, folder) then
			built += 1
		else
			skipped += 1
		end
	end
	do
		local okSw, swParts = pcall(SchoolWindows.build, folder)
		folder:SetAttribute("schoolFeatureWindowParts", if okSw then swParts else -1)
		if not okSw then
			warn("[Builder] SchoolWindows.build failed:", swParts)
		end
	end

	if STAGE == "school" then
		folder:SetAttribute("stage", STAGE)
		return
	end

	breathe()
	buildStreets(folder)
	-- 학교 밖 전 구역 도로(로드뷰 주행선). 건물보다 먼저 깔아 실내 침범 검사에서 뺄 수 있게 한다.
	local roadNet, roadParts = RoadNet.build(StreetTopology.ends(lastResolvedStreets or {}))
	roadNet.Parent = folder
	folder:SetAttribute("roadNetParts", roadParts)
	folder:SetAttribute("roadNetUnifiedEnds", RoadNet.unified)
	print(string.format("[Builder] road network: %d parts", roadParts))
	if STAGE == "streets" then
		folder:SetAttribute("stage", STAGE)
		return folder
	end

	local vwCount = 0
	local vwCap = if STAGE == "sample" then 10 else 100000
	for _, record in VWorldBlocks do
		if vwCount >= vwCap then
			break
		end
		local p = record.params
		if
			p
			and type(p.offsetX) == "number"
			and type(p.offsetZ) == "number"
			and not DistrictBounds.contains(p.offsetX, p.offsetZ, 0)
		then
			skipped += 1
			continue
		end
		breathe()
		if buildOne(record, folder) then
			built += 1
		else
			skipped += 1
		end
		vwCount += 1
	end

	breathe()
	local sealed = sealIntrudedInteriors(folder, byId)
	if sealed > 0 then
		print(string.format("[Builder] interiors sealed (neighbor intrusion): %d", sealed))
	end

	-- 골목 보안등: 건물·실내 재건축이 끝난 뒤 빈 자리에만 세운다
	-- 2026-12-16: 보안등은 Streetscape 전주(lampsOnPoles=true)가 담당. 기존 RoadNet 보안등은 중복이라 끈다.
	local poles = 0
	folder:SetAttribute("streetLights", poles)
	print(string.format("[Builder] street lights: %d poles", poles))

	breathe()
	-- Cycle 1 후처리: 놀이터·원경 구릉·외관 PBR·간판 비율 보정
	local okPg, pgCount, pgParts = pcall(Playground.buildAll, folder)
	if okPg then
		if typeof(pgCount) == "number" then
			folder:SetAttribute("playgrounds", pgCount)
		end
		if typeof(pgParts) == "number" then
			folder:SetAttribute("playgroundParts", pgParts)
		end
	else
		warn("[Builder] Playground.buildAll failed:", pgCount)
	end

	breathe()
	local okPbr, pbrStyled = pcall(ExteriorPbr.apply, folder)
	if okPbr and typeof(pbrStyled) == "number" then
		folder:SetAttribute("pbrStyled", pbrStyled)
	elseif not okPbr then
		warn("[Builder] ExteriorPbr.apply failed:", pbrStyled)
	end

	breathe()
	local okSigns, signsFixed = pcall(SignSurface.fixModelSigns, folder)
	if okSigns and typeof(signsFixed) == "number" then
		folder:SetAttribute("signsFixed", signsFixed)
	elseif not okSigns then
		warn("[Builder] SignSurface.fixModelSigns failed:", signsFixed)
	end

	-- Streetscape v2 글꼴: NotoSansKR.json 은 Roblox 에 없다 → Geometry.KOREAN_FONT(NotoSansCJKFallback)
	pcall(function()
		local SsUtil = require(script.Parent.Streetscape.Util) :: any
		SsUtil.KOREAN_FONT_FAMILY = Geometry.KOREAN_FONT
	end)
	breathe()
	-- 가로경관(보도·전주/전선·가로수·표지·노면표시·노후화). 재질 후처리·간판 보정 뒤에 돌려야 잎·잔디가 안 바뀐다.
	local okSs, ssModel, ssStats = pcall(
		Streetscape.build,
		folder,
		{ seed = 20261216, lampsOnPoles = true, schoolStreets = "overlay" }
	)
	if okSs and type(ssStats) == "table" then
		-- Streetscape 내부 도로 표지/노면 SurfaceGui 에도 MaxDistance 를 강제 적용(maxD0=0 보장).
		if ssModel then
			pcall(SignSurface.fixModelSigns, ssModel)
		end
		folder:SetAttribute("streetscapeParts", ssStats.parts)
		folder:SetAttribute("streetscapeBeams", ssStats.beams)
		print(Streetscape.summary(ssStats))
	else
		folder:SetAttribute("streetscapeError", string.sub(tostring(ssModel), 1, 300))
		warn("[Builder] Streetscape.build failed:", ssModel)
	end

	breathe()
	-- 아파트 단지 대지(주차장·구획선·내부도로·화단·문주·놀이터 등): Data/Sites 검증 통과 단지만 생성
	do
		local aptRoot = Instance.new("Model")
		aptRoot.Name = "ApartmentSites"
		aptRoot.Parent = folder
		local aptCtx: StreetscapeUtil.Ctx = {
			root = aptRoot,
			opts = {},
			stats = {},
			total = 0,
			beams = 0,
			budget = 18000,
			seed = 20261216,
			index = nil,
			clear = nil,
			features = {},
			shared = {},
		}
		local expectedSites = #Sites.ALL
		local expectedBays = 0
		for _, site in Sites.ALL do
			for _, row in site.parkingRows do
				expectedBays += row.count
			end
		end
		folder:SetAttribute("apartmentSitesExpected", expectedSites)
		folder:SetAttribute("apartmentBaysExpected", expectedBays)
		local okApt, aptParts = pcall(ApartmentSite.buildAll, aptCtx)
		if okApt and typeof(aptParts) == "number" then
			pcall(SignSurface.fixModelSigns, aptRoot)
			local builtSites = #aptRoot:GetChildren()
			local builtBays = aptCtx.stats.siteBays or 0
			folder:SetAttribute("apartmentSiteParts", aptParts)
			folder:SetAttribute("apartmentSiteBays", builtBays)
			folder:SetAttribute("apartmentSiteCars", aptCtx.stats.siteCars or 0)
			folder:SetAttribute("apartmentSitesBuilt", builtSites)
			folder:SetAttribute("apartmentBaysBuilt", builtBays)
			if builtSites < expectedSites then
				warn(
					string.format(
						"[Builder] ApartmentSite incomplete: %d/%d sites (%d/%d bays)",
						builtSites,
						expectedSites,
						builtBays,
						expectedBays
					)
				)
			end
		else
			folder:SetAttribute("apartmentSitesBuilt", 0)
			folder:SetAttribute("apartmentBaysBuilt", 0)
			folder:SetAttribute("apartmentSiteError", string.sub(tostring(aptParts), 1, 300))
			warn("[Builder] ApartmentSite.buildAll failed:", aptParts)
		end
	end

	breathe()
	local okVl, vlModel, vlParts = pcall(VacantLots.build, folder)
	if okVl and typeof(vlParts) == "number" then
		folder:SetAttribute("vacantLotParts", vlParts)
		if typeof(vlModel) == "Instance" then
			folder:SetAttribute("vacantLots", vlModel:GetAttribute("lotCount") or 0)
		end
	else
		warn("[Builder] VacantLots.build failed:", vlModel)
	end

	local okR, nRoles = pcall(ExteriorPbr.applyRoles, folder)
	folder:SetAttribute("roleVariants", if okR then nRoles else -1)

	-- 로드뷰 사진대로 손으로 지은 외관
	local nLand, landErrors = Landmarks.apply(folder)
	folder:SetAttribute("landmarks", nLand)
	if #landErrors > 0 then
		warn("[Builder] landmarks:", table.concat(landErrors, " | "))
	end
	local okFake, nWalls = pcall(FakeWalls.clear, folder)
	folder:SetAttribute("fakeWallsCleared", if okFake then nWalls else -1)

	breathe()
	-- 가게 안 시설(외관이 정한 출입문·방 크기에 맞춘다)
	local nGarage, garageErrors = Garages.build(folder)
	folder:SetAttribute("garages", nGarage)
	if #garageErrors > 0 then
		warn("[Builder] Garages:", table.concat(garageErrors, " | "))
	end
	for _, model in folder:GetChildren() do
		if model:GetAttribute("blockId") == "school-main" and model:IsA("Model") then
			for _, record in Blocks do
				if (record :: any).id == "school-main" then
					local okS, errS = pcall(SchoolInterior.build, model, record)
					if not okS then
						warn("[Builder] SchoolInterior:", errS)
					end
				end
			end
		end
	end
	local okFit, nFit, fitErrors = pcall(ShopFit.build, folder)
	folder:SetAttribute("shopFits", if okFit then nFit else -1)
	if not okFit then
		warn("[Builder] ShopFit failed:", nFit)
	elseif #fitErrors > 0 then
		warn("[Builder] ShopFit:", table.concat(fitErrors, " | "))
	end

	breathe()
	-- Stage 1 게이트: 차도 위 기둥·표지 제거 후 기하 감사(숫자는 District 속성 audit_* 와 출력 로그)
	do
		local okW, nTrim, mTrim = pcall(GeometryAudit.trimWalks, folder)
		folder:SetAttribute("audit_walksTrimmed", if okW then nTrim else -1)
		folder:SetAttribute(
			"audit_walkTrimM",
			if okW then math.floor((mTrim :: number) * 10) / 10 else -1
		)
		if not okW then
			warn("[Builder] trimWalks failed:", nTrim)
		end
		-- 보도 끝이 정해진 뒤 교차로 모서리를 잇는다
		local okCo, nCorners, cornerParts = pcall(Corners.build, folder, lastResolvedStreets or {})
		folder:SetAttribute("roadCorners", if okCo then nCorners else -1)
		folder:SetAttribute("roadCornerParts", if okCo then cornerParts else -1)
		if not okCo then
			warn("[Builder] Corners.build failed:", nCorners)
		end
		breathe()
		local okL, nLines, mLines = pcall(GeometryAudit.trimLines, folder)
		folder:SetAttribute("audit_linesTrimmed", if okL then nLines else -1)
		folder:SetAttribute(
			"audit_lineTrimM",
			if okL then math.floor((mLines :: number) * 10) / 10 else -1
		)
		if not okL then
			warn("[Builder] trimLines failed:", nLines)
		end
		breathe()
		local okC, nCleared = pcall(GeometryAudit.clearRoadway, folder)
		folder:SetAttribute("audit_polesClearedFromRoad", if okC then nCleared else -1)
		if not okC then
			warn("[Builder] clearRoadway failed:", nCleared)
		end
		breathe()
		local okP, nProps = pcall(GeometryAudit.clearProps, folder)
		folder:SetAttribute("audit_propsClearedFromRoad", if okP then nProps else -1)
		if not okP then
			warn("[Builder] clearProps failed:", nProps)
		end
		breathe()
		local okA, res = pcall(GeometryAudit.run, folder, lastTopoReport)
		if not okA then
			warn("[Builder] GeometryAudit failed:", res)
			folder:SetAttribute("auditError", string.sub(tostring(res), 1, 300))
		end
	end

	breathe()
	-- 외곽 대형 방벽(18m 강화 콘크리트 + 투명 50m 이탈 방지 + 도로 차단 바리케이드)
	-- 놀이터 롤러코스터. 기둥이 진짜 땅과 지붕을 찾아 서도록 모든 건물이 끝난 뒤에 짓는다
	local okCoaster, coasterParts, coasterInfo = pcall(CoasterBuild.build, folder)
	if okCoaster then
		print(string.format("[Builder] coaster: %d parts, %s", coasterParts, coasterInfo))
	else
		warn("[Builder] CoasterBuild.build failed:", coasterParts)
	end

	breathe()
	local okBar, barParts, barGates, barModel = pcall(PerimeterBarrier.build, folder)
	if okBar then
		folder:SetAttribute("barrierParts", barParts)
		folder:SetAttribute("barrierGates", barGates)
		if barModel then
			pcall(SignSurface.fixModelSigns, barModel)
		end
	else
		warn("[Builder] PerimeterBarrier.build failed:", barParts)
	end

	print(
		string.format(
			"[Builder] post-process: playgrounds=%s (%s parts), barrier=%s (%s gates), pbrStyled=%s, signsFixed=%s",
			tostring(if okPg then pgCount else "err"),
			tostring(if okPg then pgParts else 0),
			tostring(if okBar then barParts else "err"),
			tostring(if okBar then barGates else 0),
			tostring(if okPbr then pbrStyled else "err"),
			tostring(if okSigns then signsFixed else "err")
		)
	)

	folder:SetAttribute("built", built)
	folder:SetAttribute("skipped", skipped)
	folder:SetAttribute("stage", STAGE)
	folder:SetAttribute("detailParts", detailPartsAdded)
	do
		local ks = KitFacade.stats()
		folder:SetAttribute("kitNear", ks.near)
		folder:SetAttribute("kitMid", ks.mid)
		folder:SetAttribute("kitParts", ks.parts)
		folder:SetAttribute("kitRemovedFlat", ks.removed)
		folder:SetAttribute("kitFailed", ks.failed)
		folder:SetAttribute("kitPartyWalls", ks.partyWalls)
		folder:SetAttribute("kitSideGrids", ks.sideGrids)
		folder:SetAttribute("kitSignsPruned", ks.signsPruned)
		folder:SetAttribute("kitApartments", ks.apartments)
		if ks.firstError then
			folder:SetAttribute("kitFirstError", string.sub(ks.firstError, 1, 300))
		end
		folder:SetAttribute("dpParts", detailPropsStats.parts)
		folder:SetAttribute("dpDropped", detailPropsStats.dropped)
		folder:SetAttribute("dpBuildings", detailPropsStats.buildings)
		folder:SetAttribute("dpFailed", detailPropsStats.failed)
		if detailPropsStats.firstError then
			folder:SetAttribute("dpFirstError", string.sub(detailPropsStats.firstError, 1, 300))
		end
	end

	breathe()
	-- 들어갈 수 있는 상가 실내 집계(업종별). 판정 규칙: Data/ShopInteriorRules + RoadviewShops.interior
	local interiorTotal = 0
	local interiorKinds: { [string]: number } = {}
	for _, m in folder:GetChildren() do
		local kind = m:GetAttribute("interior")
		if type(kind) == "string" then
			interiorTotal += 1
			interiorKinds[kind] = (interiorKinds[kind] or 0) + 1
		end
	end
	local kindList: { string } = {}
	for kind, n in interiorKinds do
		table.insert(kindList, string.format("%s=%d", kind, n))
	end
	table.sort(kindList)
	folder:SetAttribute("interiors", interiorTotal)
	print(
		string.format(
			"[Builder] shop interiors: %d (%s)",
			interiorTotal,
			table.concat(kindList, ", ")
		)
	)

	-- 디테일 계층 결과 보고: 성공했는지 조용히 넘어가지 않는다.
	local failTotal = detailFailures.FacadeDetail
		+ detailFailures.SignDetail
		+ detailFailures.Streetscape
	print(
		string.format(
			"[Builder] detail parts added: %d (facade fails %d, sign fails %d, street fails %d)",
			detailPartsAdded,
			detailFailures.FacadeDetail,
			detailFailures.SignDetail,
			detailFailures.Streetscape
		)
	)
	if failTotal > 0 or detailFailures.emptyFacade > 0 then
		warn(
			string.format(
				"[Builder] detail failures: facade[%s] sign[%s] street[%s] emptyFacade=%d ids=[%s]",
				tostring(detailFailures.firstFacade),
				tostring(detailFailures.firstSign),
				tostring(detailFailures.firstStreet),
				detailFailures.emptyFacade,
				table.concat(detailFailures.ids, ", ")
			)
		)
	end
	folder:SetAttribute("buildStamp", os.time())
end

function Builder.build(): Folder
	setupLighting()
	-- 기존 District 를 ServerStorage 로 치워 raycast/GetPartBoundsInBox 가 구 맵에 걸리지 않게 하면서도
	-- 빌드 실패 시 즉시 원복할 수 있도록 원자적으로 교체한다.
	local existing = workspace:FindFirstChild(Config.DistrictFolderName)
	local stash: Folder? = nil
	if existing and existing:IsA("Folder") then
		stash = existing
		existing.Parent = ServerStorage
	end
	local fresh = createFreshFolder()
	local ok, err = pcall(buildInto, fresh)
	if not ok then
		warn("[Builder] atomic build failed, restoring previous District:", err)
		if fresh.Parent then
			fresh:Destroy()
		end
		if stash then
			stash.Parent = workspace
			return stash
		end
		error(err)
	end
	if stash then
		stash:Destroy()
	end
	return fresh
end

-- 지오메트리를 만들지 않고 데이터 병합·배치 보정만 수행해 recordMap 을 채운다(Play 모드 기존 District 재사용용).
function Builder.populateRecordMap(): { [string]: any }
	mergeRoadviewFacts(Blocks)
	mergeRoadviewFacts(VWorldBlocks)
	applyPlacement(VWorldBlocks)
	KitFacade.setNeighbors({ Blocks, VWorldBlocks })
	local byId: { [string]: any } = {}
	for _, list in { Blocks, VWorldBlocks } do
		for _, record in list do
			byId[tostring(record.id)] = record
			if record.params then
				record.params.interiorBlocked = nil
			end
		end
	end
	lastById = byId
	return byId
end

-- 구역 단위 부분 리빌드(미터 경계 [xMin, xMax] × [zMin, zMax]).
-- 전체 District 를 다시 짓지 않고 해당 구역 안의 건물 모델만 교체·후처리·감사한다(서브-분 반복용).
function Builder.rebuildZone(
	xMin: number,
	xMax: number,
	zMin: number,
	zMax: number
): { rebuilt: number, seconds: number, fallbackFull: boolean }
	if
		xMin ~= xMin
		or xMax ~= xMax
		or zMin ~= zMin
		or zMax ~= zMax
		or xMin > xMax
		or zMin > zMax
	then
		error("[Builder.rebuildZone] invalid bounds")
	end
	local t0 = os.clock()
	local folder = workspace:FindFirstChild(Config.DistrictFolderName)
	if not folder then
		Builder.build()
		return { rebuilt = -1, seconds = os.clock() - t0, fallbackFull = true }
	end

	setupLighting()
	pcall(MaterialLibrary.ensure)
	mergeRoadviewFacts(Blocks)
	mergeRoadviewFacts(VWorldBlocks)
	applyPlacement(VWorldBlocks)
	KitFacade.setNeighbors({ Blocks, VWorldBlocks })

	local function inZone(rec: any): boolean
		if rec.id == "school-main" or rec.id == "gangnam_elementary" then
			return xMin <= 105 and xMax >= -5 and zMin <= 60 and zMax >= -65
		end
		local p = rec.params
		if not p or type(p.offsetX) ~= "number" or type(p.offsetZ) ~= "number" then
			return false
		end
		return p.offsetX >= xMin and p.offsetX <= xMax and p.offsetZ >= zMin and p.offsetZ <= zMax
	end

	local targets: { any } = {}
	local targetIds: { [string]: boolean } = {}
	for _, list in { Blocks, VWorldBlocks } do
		for _, rec in list do
			if inZone(rec) then
				local p = rec.params
				if
					rec.id == "gangnam_elementary"
					or not p
					or type(p.offsetX) ~= "number"
					or type(p.offsetZ) ~= "number"
					or DistrictBounds.contains(p.offsetX, p.offsetZ, 0)
				then
					table.insert(targets, rec)
					targetIds[tostring(rec.id)] = true
					if p then
						p.interiorBlocked = nil
					end
				end
			end
		end
	end

	for _, child in folder:GetChildren() do
		local bid = child:GetAttribute("blockId")
		if bid and targetIds[tostring(bid)] then
			child:Destroy()
		end
	end

	local rebuilt = 0
	local rebuiltSchool = false
	for _, rec in targets do
		breathe()
		if buildOne(rec, folder) then
			rebuilt += 1
			if rec.id == "school-main" or rec.id == "gangnam_elementary" then
				rebuiltSchool = true
			end
		end
	end

	if rebuiltSchool then
		pcall(SchoolWindows.build, folder)
	end

	for _, child in folder:GetChildren() do
		local bid = child:GetAttribute("blockId")
		if bid and targetIds[tostring(bid)] then
			breathe()
			pcall(ExteriorPbr.apply, child)
			pcall(SignSurface.fixModelSigns, child)
		end
	end

	pcall(GeometryAudit.clearProps, folder)
	local seamPrev = folder:GetAttribute("audit_seamGaps")
	local topoStub = if lastTopoReport
		then lastTopoReport
		elseif type(seamPrev) == "number" then { seamGaps = seamPrev }
		else nil
	pcall(GeometryAudit.run, folder, topoStub)

	local elapsed = math.floor((os.clock() - t0) * 100) / 100
	print(
		string.format(
			"[Builder] rebuildZone([%.0f..%.0f, %.0f..%.0f]): rebuilt=%d in %.2fs",
			xMin,
			xMax,
			zMin,
			zMax,
			rebuilt,
			elapsed
		)
	)
	return { rebuilt = rebuilt, seconds = elapsed, fallbackFull = false }
end

function Builder.recordMap(): { [string]: any }
	return lastById
end

function Builder.stats(): { parts: number, models: number }
	local folder = workspace:FindFirstChild(Config.DistrictFolderName)
	if not folder then
		return { parts = 0, models = 0 }
	end
	return {
		parts = #folder:GetDescendants(),
		models = #folder:GetChildren(),
	}
end

return Builder
