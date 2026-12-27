--!strict
--!native
-- 도로 색인: RoadNetwork(전 구역 검증 공도) + Streets/StreetsJeongha(학교 둘레·정하로, 회전 격자)를
-- 하나의 폴리라인 목록으로 모으고, 격자 해시로 "점이 다른 도로 위인가"를 빠르게 답한다.
-- 도로 끝마다 교차로 정보(만나는 도로·가장 넓은 상대 반폭)와 T자 접속점(tees)을 계산한다.

local Shared = script.Parent.Parent.Parent
local RoadNetwork = require(Shared.Data.RoadNetwork)
local DistrictBounds = require(Shared.Data.DistrictBounds)
local Streets = require(Shared.Data.Streets)
local StreetsJeongha = require(Shared.Data.StreetsJeongha)
local StreetTopology = require(script.Parent.Parent.Roads.StreetTopology)
local Classes = require(script.Parent.Classes)
local Util = require(script.Parent.Util)

local okSites, SitesData = pcall(function(): any
	local mod = Shared.Data:FindFirstChild("Sites")
	if mod and mod:IsA("ModuleScript") then
		return require(mod :: any)
	end
	return nil
end)

export type End = {
	p: Vector3, -- 끝점
	inward: Vector3, -- 끝점에서 도로 안쪽으로 향하는 단위벡터
	others: { number }, -- 만나는 도로 id
	otherHalf: number, -- 상대 도로 중 (반폭 + 보도) 최대값. 교차로가 아니면 0
	otherRank: number, -- 상대 도로 최고 등급
	junction: boolean,
}

export type Tee = { s: number, side: number, other: number, otherHalf: number, otherRank: number }

export type Road = {
	id: number,
	name: string,
	width: number,
	half: number,
	walk: number, -- 보도 폭(학교 둘레 도로는 데이터 값, 생성 도로는 등급 값)
	class: Classes.Class,
	pts: { Vector3 },
	cum: { number }, -- 꼭짓점까지 누적 거리
	length: number,
	source: string, -- "net" | "school"
	generate: boolean, -- 이 모듈이 가로경관을 만드는가
	overlay: boolean, -- 학교 둘레 오버레이(비중복 층만) 대상
	roadTop: number, -- 차도 윗면(m). 생성 도로 Util.ROAD_TOP, 학교 둘레 0.20(Street 키트)
	walkTop: number, -- 보도 윗면(m). 생성 도로 Util.WALK_TOP, 학교 둘레 0.45
	curbTop: number, -- 연석 윗면(m). 생성 도로 WALK_TOP+0.01, 학교 둘레 0.35
	hasCenterLine: boolean?, -- 중앙선 유무(학교 둘레 centerLine ~= "none")
	crossS: { number }?, -- 데이터에 있는 횡단보도 위치(s). 학교 둘레 도로만
	priority: number,
	ends: { End },
	tees: { Tee },
	lod: string,
}

export type Index = {
	roads: { Road },
	cell: number,
	grid: { [string]: { { number } } }, -- {roadId, segIdx}
}

local CELL = 20

local RoadIndex = {}

local function key(ix: number, iz: number): string
	return ix .. ":" .. iz
end

local function schoolPolyline(rec: any): { Vector3 }
	local vertical = rec.vertical == true
	local base = if vertical then (rec.x or 0) else (rec.z or 0)
	local center = if vertical then (rec.zCenter or 0) else (rec.xCenter or 0)
	local pivot = if vertical then Vector3.new(base, 0, center) else Vector3.new(center, 0, base)
	local half = rec.length / 2
	local a = if vertical
		then Vector3.new(base, 0, center - half)
		else Vector3.new(center - half, 0, base)
	local b = if vertical
		then Vector3.new(base, 0, center + half)
		else Vector3.new(center + half, 0, base)
	local r = CFrame.new(pivot) * CFrame.Angles(0, math.rad(rec.rotationY or 0), 0)
	return { (r * CFrame.new(a - pivot)).Position, (r * CFrame.new(b - pivot)).Position }
end

-- 로드뷰로 확인한 보도 없는 골목: 아스팔트 가장자리에 콘크리트 측구만 있다
local FLUSH = {
	["강남3길"] = true,
	["강남4길"] = true,
	["강남6길"] = true,
	["강남7길"] = true,
	["강남8길"] = true,
	["강남10길"] = true,
	["강남11길"] = true,
}

local function newRoad(
	id: number,
	name: string,
	width: number,
	pts: { Vector3 },
	source: string,
	walk: number?
): Road
	if FLUSH[name] then
		walk = 0
	end
	local class = Classes.classify(width)
	if walk ~= nil and source == "net" and walk ~= class.sidewalk then
		-- 부지 폭에서 구한 보도 폭이 있으면 등급 기본값 대신 쓰고 측구 폭과 정합을 맞춘다
		class = table.clone(class)
		class.sidewalk = walk
		if walk > 0 then
			class.gutter = 0
		elseif class.gutter == 0 then
			class.gutter = 0.40
		end
	end
	local cum = { 0 }
	for i = 2, #pts do
		cum[i] = cum[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	return {
		id = id,
		name = name,
		width = width,
		half = width / 2,
		walk = if walk ~= nil then walk else class.sidewalk,
		class = class,
		pts = pts,
		cum = cum,
		length = cum[#cum],
		source = source,
		generate = source == "net",
		overlay = false,
		roadTop = Util.ROAD_TOP,
		walkTop = Util.WALK_TOP,
		curbTop = Util.WALK_TOP + 0.01,
		crossS = nil,
		priority = class.rank * 10000 - id,
		ends = {},
		tees = {},
		lod = "near",
	}
end

-- 도로 r 위 점 p 의 (거리, 누적위치 s, 측 부호 +1 오른쪽/-1 왼쪽)
function RoadIndex.project(r: Road, p: Vector3): (number, number, number)
	local best, bs, side = math.huge, 0, 1
	for i = 1, #r.pts - 1 do
		local a, b = r.pts[i], r.pts[i + 1]
		local d, t = Util.distToSegment(p, a, b)
		if d < best then
			best = d
			local seg = (b - a).Magnitude
			bs = r.cum[i] + t * seg
			local dir = if seg > 1e-6 then (b - a) / seg else Vector3.new(0, 0, 1)
			local rv = Util.right(dir)
			side = if (p - a):Dot(rv) >= 0 then 1 else -1
		end
	end
	return best, bs, side
end

-- s 위치의 점과 진행방향
function RoadIndex.sample(r: Road, s: number): (Vector3, Vector3)
	local n = #r.pts
	s = math.clamp(s, 0, r.length)
	for i = 1, n - 1 do
		if s <= r.cum[i + 1] or i == n - 1 then
			local a, b = r.pts[i], r.pts[i + 1]
			local seg = r.cum[i + 1] - r.cum[i]
			local dir = if seg > 1e-6 then (b - a) / seg else Vector3.new(0, 0, 1)
			return a + dir * (s - r.cum[i]), dir
		end
	end
	return r.pts[1], Vector3.new(0, 0, 1)
end

function RoadIndex.build(opts: { [string]: any }): Index
	local roads: { Road } = {}
	local verifiedNet: { any } = {}
	for _, rec in RoadNetwork do
		-- 단지 내부 도로·미검증 막다른 토막(verified=false)은 제외한다(owner_review_1).
		if rec.verified ~= true then
			continue
		end
		table.insert(verifiedNet, rec)
		local pts: { Vector3 } = {}
		for _, p in rec.points do
			local v = Vector3.new(p[1], 0, p[2])
			if #pts == 0 or (v - pts[#pts]).Magnitude > 0.05 then
				table.insert(pts, v)
			end
		end
		if #pts >= 2 then
			for _, sub in DistrictBounds.clipPolyline(pts, 1.5) do
				local subLen = 0
				for i = 1, #sub - 1 do
					subLen += (sub[i + 1] - sub[i]).Magnitude
				end
				if subLen >= 4 then
					table.insert(
						roads,
						newRoad(#roads + 1, rec.name, rec.width, sub, "net", rec.walk)
					)
				end
			end
		end
	end
	local school: { any } = {}
	if type(opts.resolvedStreets) == "table" then
		school = opts.resolvedStreets
	else
		local rawSchool: { any } = {}
		for _, rec in Streets do
			table.insert(rawSchool, rec)
		end
		for _, rec in StreetsJeongha.streets do
			table.insert(rawSchool, rec)
		end
		school = StreetTopology.resolve(rawSchool, verifiedNet)
	end
	for _, rec in school do
		local poly = schoolPolyline(rec)
		if
			not DistrictBounds.contains(poly[1].X, poly[1].Z, 0)
			or not DistrictBounds.contains(poly[2].X, poly[2].Z, 0)
		then
			continue
		end
		local road = newRoad(#roads + 1, rec.name, rec.width, poly, "school", rec.sidewalk or 3)
		local mode = opts.schoolStreets
		road.generate = mode == true
		road.overlay = mode ~= true and (mode == "overlay" or opts.schoolOverlayOnly == true)
		-- Street 키트 높이: 아스팔트 0.0~0.2, 보도 0.15~0.45, 연석 0.16~0.35
		road.roadTop = 0.2
		road.walkTop = 0.45
		road.curbTop = 0.35
		road.hasCenterLine = rec.centerLine ~= "none"
		local cx = if rec.vertical then rec.crosswalkZ else rec.crosswalkX
		if type(cx) == "number" then
			local start = (if rec.vertical then (rec.zCenter or 0) else (rec.xCenter or 0))
				- rec.length / 2
			local s = cx - start
			if s > 0 and s < road.length then
				road.crossS = { s }
			end
		end
		table.insert(roads, road)
	end

	-- 격자 등록(세그먼트 bbox + 최대 점유 반폭 + crossingHit 여유 6m)
	local grid: { [string]: { { number } } } = {}
	for _, r in roads do
		local reach = r.half + r.walk + 6
		for i = 1, #r.pts - 1 do
			local a, b = r.pts[i], r.pts[i + 1]
			local x0 = math.floor((math.min(a.X, b.X) - reach) / CELL)
			local x1 = math.floor((math.max(a.X, b.X) + reach) / CELL)
			local z0 = math.floor((math.min(a.Z, b.Z) - reach) / CELL)
			local z1 = math.floor((math.max(a.Z, b.Z) + reach) / CELL)
			for ix = x0, x1 do
				for iz = z0, z1 do
					local k = key(ix, iz)
					local list = grid[k]
					if not list then
						list = {}
						grid[k] = list
					end
					table.insert(list, { r.id, i })
				end
			end
		end
	end

	local index: Index = { roads = roads, cell = CELL, grid = grid }

	-- 도로 끝 교차 정보 (공간 격자 조회 — O(N^2) 전수 비교 제거)
	for _, r in roads do
		for e = 1, 2 do
			local p = if e == 1 then r.pts[1] else r.pts[#r.pts]
			local q = if e == 1 then r.pts[2] else r.pts[#r.pts - 1]
			local inward = Util.flat(q - p)
			inward = if inward.Magnitude > 1e-6 then inward.Unit else Vector3.new(0, 0, 1)
			local info: End = {
				p = p,
				inward = inward,
				others = {},
				otherHalf = 0,
				otherRank = 0,
				junction = false,
			}
			local cx, cz = math.floor(p.X / CELL), math.floor(p.Z / CELL)
			local seenOther: { [number]: boolean } = {}
			for ix = cx - 1, cx + 1 do
				for iz = cz - 1, cz + 1 do
					local cellList = grid[key(ix, iz)]
					if cellList then
						for _, ref in cellList do
							local oid = ref[1]
							if oid ~= r.id and not seenOther[oid] then
								seenOther[oid] = true
								local o = roads[oid]
								local d, s, side = RoadIndex.project(o, p)
								if d <= o.half + 1.2 then
									table.insert(info.others, o.id)
									info.junction = true
									info.otherHalf = math.max(
										info.otherHalf,
										o.half
											+ (
												if o.class.sidewalk > 0
														or o.source == "school"
													then o.walk
													else 0
											)
									)
									info.otherRank = math.max(info.otherRank, o.class.rank)
									if s > 3 and s < o.length - 3 then
										table.insert(o.tees, {
											s = s,
											side = side,
											other = r.id,
											otherHalf = r.half,
											otherRank = r.class.rank,
										})
									end
								end
							end
						end
					end
				end
			end
			r.ends[e] = info
		end
	end

	-- LOD: 초점(기본 원점)과 도로의 최근접 거리
	local focus: Vector3 = opts.focus or Vector3.zero
	local nearR: number = opts.nearRadius or 300
	local midR: number = opts.midRadius or 520
	for _, r in roads do
		local forced = opts.lod
		if forced == "near" or forced == "mid" or forced == "far" then
			r.lod = forced
		else
			local d = RoadIndex.project(r, focus)
			r.lod = if d <= nearR then "near" elseif d <= midR then "mid" else "far"
		end
	end
	return index
end

-- p 가 (self 를 제외한) 다른 도로의 점유 폭 안인가.
-- 점유 폭: 차도 반폭 + margin. 상대가 우선순위가 높거나 학교 둘레 도로면 그 보도까지 포함.
function RoadIndex.onOtherRoad(
	index: Index,
	self: Road?,
	p: Vector3,
	margin: number,
	includeWalks: boolean?
): boolean
	local list = index.grid[key(math.floor(p.X / CELL), math.floor(p.Z / CELL))]
	if not list then
		return false
	end
	for _, ref in list do
		local o = index.roads[ref[1]]
		if self == nil or o.id ~= self.id then
			local reach = o.half + margin
			local walkCounts = o.source == "school"
				or (
					o.class.sidewalk > 0
					and (includeWalks == true or self == nil or o.priority > self.priority)
				)
			if walkCounts then
				reach += o.walk
			end
			local d = Util.distToSegment(p, o.pts[ref[2]], o.pts[ref[2] + 1])
			if d < reach then
				return true
			end
		end
	end
	return false
end

-- p 가 (self 와 거의 나란하지 않은) 다른 도로의 차도 반폭 + margin 안인가.
-- 같은 길이 여러 토막으로 이어지는 직선 이음매(나란한 토막)는 무시 → 이음매마다 연석이 끊기지 않는다.
-- 연석·보도·도색을 교차로 모서리에서 (상대 반폭 + 모서리 반경)만큼 물리는 데 쓴다.
function RoadIndex.crossingHit(
	index: Index,
	self: Road,
	p: Vector3,
	dir: Vector3,
	margin: number,
	includeWalks: boolean?
): boolean
	local list = index.grid[key(math.floor(p.X / CELL), math.floor(p.Z / CELL))]
	if not list then
		return false
	end
	for _, ref in list do
		local o = index.roads[ref[1]]
		if o.id ~= self.id then
			local a, b = o.pts[ref[2]], o.pts[ref[2] + 1]
			local seg = b - a
			local len = math.sqrt(seg.X * seg.X + seg.Z * seg.Z)
			if len > 1e-6 then
				local cosang = math.abs((seg.X * dir.X + seg.Z * dir.Z) / len)
				if cosang < 0.9 then
					local reach = o.half + margin + (if includeWalks then o.walk else 0)
					if Util.distToSegment(p, a, b) < reach then
						return true
					end
				end
			end
		end
	end
	return false
end

-- p 가 같은 도로 r 의 인접 세그먼트(segIdx-1, segIdx+1) 차도 반폭 + margin 안인가.
-- 완만한 꺾임(angle > 2°)의 안쪽 모서리에서 보도가 자기 도로 인접 세그먼트 차도로 파고드는 것을 막는다.
function RoadIndex.selfBendHit(r: Road, segIdx: number, p: Vector3, margin: number): boolean
	local reach = r.half + margin
	for _, j in { segIdx - 1, segIdx + 1 } do
		if j >= 1 and j < #r.pts then
			local d = Util.distToSegment(p, r.pts[j], r.pts[j + 1])
			if d < reach then
				return true
			end
		end
	end
	return false
end

-- p 가 어느 도로든 차도(반폭 + margin) 안인가(교차로 상자 포함). 보도는 세지 않는다.
function RoadIndex.inCarriageway(index: Index, p: Vector3, margin: number): boolean
	local list = index.grid[key(math.floor(p.X / CELL), math.floor(p.Z / CELL))]
	if not list then
		return false
	end
	for _, ref in list do
		local o = index.roads[ref[1]]
		local d = Util.distToSegment(p, o.pts[ref[2]], o.pts[ref[2] + 1])
		if d < o.half + margin then
			return true
		end
	end
	return false
end

-- 어린이보호구역 판정: 동측 정문(104.8, 4.7) 또는 학교 부지 중심(40, -5)에서 radius(m) 이내.
-- 법정 최대 300m 이지만 실제 지정 구간은 학교 인접 도로 위주라 기본 180m 로 잡는다(verified=false).
function RoadIndex.inSchoolZone(r: Road, radius: number?): boolean
	local lim = radius or 180
	local d1 = RoadIndex.project(r, Vector3.new(104.8, 0, 4.7))
	local d2 = RoadIndex.project(r, Vector3.new(40, 0, -5))
	return math.min(d1, d2) <= lim
end

-- ── 아파트 단지(Data/Sites) 내부 판정 (note_street_sites: 한국 아파트 단지는 지중화, 전주·가공선·화분·바리케이드 제외) ──
type SiteOBB = {
	cx: number,
	cz: number,
	rx: number,
	rz: number,
	zx: number,
	zz: number,
	hw: number,
	hd: number,
}

type SiteWaySeg = {
	ax: number,
	az: number,
	bx: number,
	bz: number,
	r2: number,
}

type SiteArea = {
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	hull: { { number } }, -- CCW 2D 볼록 껍질 {x, z}
	pads: { SiteOBB },
	buildings: { SiteOBB },
	ways: { SiteWaySeg },
}

local cachedSiteAreas: { SiteArea }? = nil

local function makeSiteOBB(
	cx: number,
	cz: number,
	w: number,
	d: number,
	yawDeg: number,
	padM: number
): SiteOBB
	local rad = math.rad(yawDeg)
	local rx, rz = math.cos(rad), -math.sin(rad)
	local zx, zz = math.sin(rad), math.cos(rad)
	return {
		cx = cx,
		cz = cz,
		rx = rx,
		rz = rz,
		zx = zx,
		zz = zz,
		hw = math.max(0.1, w * 0.5 + padM),
		hd = math.max(0.1, d * 0.5 + padM),
	}
end

local function obbContains(o: SiteOBB, x: number, z: number): boolean
	local dx, dz = x - o.cx, z - o.cz
	local lx = dx * o.rx + dz * o.rz
	local lz = dx * o.zx + dz * o.zz
	return math.abs(lx) <= o.hw and math.abs(lz) <= o.hd
end

local function addOBBCorners(pts: { { number } }, o: SiteOBB)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			table.insert(pts, {
				o.cx + o.rx * (sx * o.hw) + o.zx * (sz * o.hd),
				o.cz + o.rz * (sx * o.hw) + o.zz * (sz * o.hd),
			})
		end
	end
end

local function cross2(o: { number }, a: { number }, b: { number }): number
	return (a[1] - o[1]) * (b[2] - o[2]) - (a[2] - o[2]) * (b[1] - o[1])
end

local function convexHullCCW(rawPts: { { number } }): { { number } }
	if #rawPts < 3 then
		return rawPts
	end
	local pts = table.clone(rawPts)
	table.sort(pts, function(a, b)
		if a[1] ~= b[1] then
			return a[1] < b[1]
		end
		return a[2] < b[2]
	end)
	local lower: { { number } } = {}
	for _, p in pts do
		while #lower >= 2 and cross2(lower[#lower - 1], lower[#lower], p) <= 0 do
			table.remove(lower)
		end
		table.insert(lower, p)
	end
	local upper: { { number } } = {}
	for i = #pts, 1, -1 do
		local p = pts[i]
		while #upper >= 2 and cross2(upper[#upper - 1], upper[#upper], p) <= 0 do
			table.remove(upper)
		end
		table.insert(upper, p)
	end
	table.remove(lower)
	table.remove(upper)
	for _, p in upper do
		table.insert(lower, p)
	end
	return lower
end

local function insideInsetHull(hull: { { number } }, x: number, z: number, insetM: number): boolean
	local n = #hull
	if n < 3 then
		return false
	end
	for i = 1, n do
		local a = hull[i]
		local b = hull[(i % n) + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 1e-6 then
			local signed = (dx * (z - a[2]) - dz * (x - a[1])) / len
			if signed < insetM then
				return false
			end
		end
	end
	return true
end

local function getSiteAreas(): { SiteArea }
	if cachedSiteAreas ~= nil then
		return cachedSiteAreas
	end
	local areas: { SiteArea } = {}
	-- note_wires_park: 등록 어린이공원·놀이터(CadastralLand_park, x 70..116, z 105..182)를 단지 구역과 동일하게 차단
	table.insert(areas, {
		minX = 69.0,
		maxX = 117.0,
		minZ = 104.0,
		maxZ = 183.0,
		hull = convexHullCCW({
			{ 70.2, 109.3 },
			{ 111.0, 104.7 },
			{ 115.8, 146.0 },
			{ 78.7, 181.8 },
		}),
		pads = {},
		buildings = {},
		ways = {},
	})
	if okSites and type(SitesData) == "table" and type((SitesData :: any).ALL) == "table" then
		for _, site in (SitesData :: any).ALL do
			local hullPts: { { number } } = {}
			local pads: { SiteOBB } = {}
			local buildings: { SiteOBB } = {}
			local ways: { SiteWaySeg } = {}
			local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge

			local function expandBounds(x: number, z: number)
				if x < minX then
					minX = x
				end
				if x > maxX then
					maxX = x
				end
				if z < minZ then
					minZ = z
				end
				if z > maxZ then
					maxZ = z
				end
			end

			for _, b in site.buildings or {} do
				local obb = makeSiteOBB(b.x, b.z, b.w, b.d, b.rotDeg or 0, 0)
				addOBBCorners(hullPts, obb)
				table.insert(buildings, makeSiteOBB(b.x, b.z, b.w, b.d, b.rotDeg or 0, 0.8))
			end
			for _, p in site.pads or {} do
				local obb =
					makeSiteOBB(p.center[1], p.center[2], p.size[1], p.size[2], p.yawDeg or 0, 0)
				addOBBCorners(hullPts, obb)
				table.insert(
					pads,
					makeSiteOBB(p.center[1], p.center[2], p.size[1], p.size[2], p.yawDeg or 0, -0.2)
				)
			end
			for _, bed in site.plantingBeds or {} do
				local obb = makeSiteOBB(
					bed.center[1],
					bed.center[2],
					bed.size[1],
					bed.size[2],
					bed.yawDeg or 0,
					0
				)
				addOBBCorners(hullPts, obb)
			end
			for _, row in site.parkingRows or {} do
				local count = row.count or 0
				if count >= 1 then
					local bw = row.bayWidthM or 2.5
					local bd = row.bayDepthM or 5.0
					local rad = math.rad(row.yawDeg or 0)
					local rx, rz = math.cos(rad), -math.sin(rad)
					local totalW = count * bw
					local midX = row.origin[1] + rx * ((count - 1) * 0.5 * bw)
					local midZ = row.origin[2] + rz * ((count - 1) * 0.5 * bw)
					local obb = makeSiteOBB(midX, midZ, totalW, bd, row.yawDeg or 0, 0)
					addOBBCorners(hullPts, obb)
				end
			end
			for _, p in hullPts do
				expandBounds(p[1], p[2])
			end
			-- 단지 내부 차로(공도 접속 끝단 2.5m 는 제외해 공도 보도를 건드리지 않는다)
			for _, w in site.ways or {} do
				local wpts = w.points or {}
				local r = (w.widthM or 5.5) * 0.5 + 1.0
				local r2 = r * r
				for i = 1, #wpts - 1 do
					local ax, az = wpts[i][1], wpts[i][2]
					local bx, bz = wpts[i + 1][1], wpts[i + 1][2]
					local dx, dz = bx - ax, bz - az
					local len = math.sqrt(dx * dx + dz * dz)
					if len > 0.5 then
						local t0 = if i == 1 then math.min(2.5 / len, 0.45) else 0
						local t1 = if i == #wpts - 1 then math.max(1 - 2.5 / len, 0.55) else 1
						if t1 > t0 + 0.05 then
							local sax, saz = ax + dx * t0, az + dz * t0
							local sbx, sbz = ax + dx * t1, az + dz * t1
							table.insert(ways, {
								ax = sax,
								az = saz,
								bx = sbx,
								bz = sbz,
								r2 = r2,
							})
							expandBounds(sax, saz)
							expandBounds(sbx, sbz)
						end
					end
				end
			end
			if #hullPts >= 3 then
				table.insert(areas, {
					minX = minX - 2.5,
					maxX = maxX + 2.5,
					minZ = minZ - 2.5,
					maxZ = maxZ + 2.5,
					hull = convexHullCCW(hullPts),
					pads = pads,
					buildings = buildings,
					ways = ways,
				})
			end
		end
	end
	cachedSiteAreas = areas
	return areas
end

-- 점 (x, z)(m) 가 Data/Sites 아파트 단지 내부인가.
-- insetM(기본 0.5m): 공도 경계 보도를 침범하지 않고 단지 내부만 차단.
-- 건물 외벽 부착물(AlleyMicroDetails 등)은 insetM <= 0 으로 넘겨 단지 건물 외벽까지 차단한다.
function RoadIndex.isInsideSite(x: number, z: number, insetM: number?): boolean
	local areas = getSiteAreas()
	if #areas == 0 then
		return false
	end
	local margin = if insetM ~= nil then insetM else 0.5
	for _, area in areas do
		if x >= area.minX and x <= area.maxX and z >= area.minZ and z <= area.maxZ then
			if insideInsetHull(area.hull, x, z, margin) then
				return true
			end
			for _, pad in area.pads do
				if obbContains(pad, x, z) then
					return true
				end
			end
			if margin <= 0 then
				for _, bld in area.buildings do
					if obbContains(bld, x, z) then
						return true
					end
				end
			end
			for _, seg in area.ways do
				local abx, abz = seg.bx - seg.ax, seg.bz - seg.az
				local len2 = abx * abx + abz * abz
				local t = if len2 > 1e-9
					then math.clamp(((x - seg.ax) * abx + (z - seg.az) * abz) / len2, 0, 1)
					else 0
				local qx, qz = seg.ax + abx * t, seg.az + abz * t
				local dx, dz = x - qx, z - qz
				if dx * dx + dz * dz <= seg.r2 then
					return true
				end
			end
		end
	end
	return false
end

return RoadIndex
