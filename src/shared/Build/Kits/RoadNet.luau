--!strict
--!native
-- 전 구역 도로망 키트: Data/RoadNetwork 의 검증된 공도(verified=true) 중심선을 아스팔트로 깐다.
-- 아파트 단지 내부 도로·둥근 끝 막다른 토막(verified=false)은 제외한다(단지 내부 동선은 nature 레인 Data/Sites 소유).
-- 교차로 차선 절단은 20m 공간 해시 격자로 O(N) 근사 조회한다(ENGINEERING.md 도메인 D).
--
-- - 구간마다 아스팔트 판 1장 + 꼭짓점마다 같은 폭의 원판 1장(꺾인 곳·교차점 틈 메움, 막다른 끝은 둥글게).
-- - 윗면 높이는 학교 둘레 도로(Street 키트, 0.2m)보다 2cm 낮다 → 겹치는 이음부는 기존 도로가 위에 보인다.
-- - 폭 7.5m 이상(강남1길·충효로 등)만 황색 복선 중앙선·백색 길가장자리선을 긋는다. 좁은 골목은 국내 골목처럼 선이 없다.
-- - 폭은 추정치(verified=false). 위치만 실측이다.
-- - placeLights: 건물을 다 지은 뒤 골목 가장자리에 약 30m 간격으로 전봇대 보안등을 세운다(좌우 번갈아,
--   건물과 겹치면 반대편, 그래도 겹치면 건너뜀). 등은 밤에만 켜진다(Geometry.nightLight).

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Street = require(script.Parent.Street)
local RoadIndex = require(script.Parent.Parent.Streetscape.RoadIndex)
local RoadNetwork = require(script.Parent.Parent.Parent.Data.RoadNetwork)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)

local RoadNet = {}

local COLORS = {
	asphalt = Color3.fromRGB(58, 60, 65),
	subBase = Color3.fromRGB(108, 106, 102),
	line = Color3.fromRGB(224, 222, 214),
	yellow = Color3.fromRGB(218, 176, 58),
}
local TOP = 0.18 -- m, 아스팔트 윗면
local THICK = 0.2
local LINE_MIN_WIDTH = 7.5

local POLE_SPACING = 30 -- m
local POLE_START = 8 -- m, 도로 시작점에서 첫 등까지
local POLE_MIN_GAP = 13 -- m, 다른 등(학교 둘레 가로등·전봇대 포함)과 최소 간격
local POLE_H = 8.5 -- m
local POLE_COLORS = {
	concrete = Color3.fromRGB(158, 158, 152),
	head = Color3.fromRGB(72, 76, 82),
	lens = Color3.fromRGB(255, 246, 214),
	light = Color3.fromRGB(255, 232, 196),
}

local function segmentYaw(a: Vector3, b: Vector3): number
	-- Geometry.box 의 rotationY: CFrame.Angles(0, θ, 0) 의 로컬 Z = (sin θ, 0, cos θ) 가 a→b 와 나란하도록
	local d = b - a
	return math.deg(math.atan2(d.X, d.Z))
end

local function addLine(
	model: Model,
	a: Vector3,
	b: Vector3,
	across: number,
	w: number,
	color: Color3
)
	local d = b - a
	local len = d.Magnitude
	if len < 0.3 then
		return
	end
	local dir = d / len
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local mid = (a + b) / 2 + side * across
	local linePart = Geometry.box({
		name = "RoadLine",
		size = Vector3.new(w, 0.008, len),
		position = Vector3.new(mid.X, TOP + 0.008, mid.Z),
		rotationY = segmentYaw(a, b),
		color = color,
		parent = model,
		material = Enum.Material.Concrete,
		transparency = 0.12,
		canCollide = false,
		castShadow = false,
	})
	linePart:SetAttribute("Role", "StreetPaint")
	linePart.MaterialVariant = Street.MATS.paint
end

-- 20m 공간 해시 격자: 교차로 차선 절단 O(N^2) 제거
local GRID_CELL = 20

type GridSeg = {
	roadIndex: number,
	width: number,
	a: Vector3,
	b: Vector3,
}

local function gridKey(ix: number, iz: number): string
	return tostring(ix) .. ":" .. tostring(iz)
end

local function buildRoadGrid(
	roads: { { index: number, width: number, pts: { Vector3 } } }
): { [string]: { GridSeg } }
	local grid: { [string]: { GridSeg } } = {}
	for _, r in roads do
		local reach = r.width * 0.5 + 4
		for k = 1, #r.pts - 1 do
			local a, b = r.pts[k], r.pts[k + 1]
			local x0 = math.floor((math.min(a.X, b.X) - reach) / GRID_CELL)
			local x1 = math.floor((math.max(a.X, b.X) + reach) / GRID_CELL)
			local z0 = math.floor((math.min(a.Z, b.Z) - reach) / GRID_CELL)
			local z1 = math.floor((math.max(a.Z, b.Z) + reach) / GRID_CELL)
			local seg: GridSeg = { roadIndex = r.index, width = r.width, a = a, b = b }
			for ix = x0, x1 do
				for iz = z0, z1 do
					local kStr = gridKey(ix, iz)
					local list = grid[kStr]
					if not list then
						list = {}
						grid[kStr] = list
					end
					table.insert(list, seg)
				end
			end
		end
	end
	return grid
end

-- 교차로 차선 절단 (공간 해시 격자 조회)
local function junctionCuts(
	grid: { [string]: { GridSeg } },
	roadIndex: number,
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	len: number,
	w: number
): { { number } }
	local out = {}
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local reach = w * 0.5 + 10
	local x0 = math.floor((math.min(a.X, b.X) - reach) / GRID_CELL)
	local x1 = math.floor((math.max(a.X, b.X) + reach) / GRID_CELL)
	local z0 = math.floor((math.min(a.Z, b.Z) - reach) / GRID_CELL)
	local z1 = math.floor((math.max(a.Z, b.Z) + reach) / GRID_CELL)
	local seen: { [GridSeg]: boolean } = {}
	for ix = x0, x1 do
		for iz = z0, z1 do
			local list = grid[gridKey(ix, iz)]
			if list then
				for _, seg in list do
					if seg.roadIndex ~= roadIndex and not seen[seg] then
						seen[seg] = true
						local ow = seg.width
						local half = ow / 2 + 3
						for _, p in { seg.a, seg.b } do
							local rel = p - a
							local t = rel:Dot(dir)
							local d = math.abs(rel:Dot(side))
							if t > -half and t < len + half and d <= w / 2 + ow / 2 + 0.5 then
								table.insert(out, { t - half, t + half })
							end
						end
						local rel = seg.a - a
						local e = seg.b - seg.a
						local den = dir.X * e.Z - dir.Z * e.X
						if math.abs(den) > 1e-6 then
							local tt = (rel.X * e.Z - rel.Z * e.X) / den
							local uu = (rel.X * dir.Z - rel.Z * dir.X) / den
							if tt >= 0 and tt <= len and uu >= 0 and uu <= 1 then
								table.insert(out, { tt - half, tt + half })
							end
						end
					end
				end
			end
		end
	end
	return out
end

local function spansOf(cs: { { number } }, len: number): { { number } }
	table.sort(cs, function(p, q)
		return p[1] < q[1]
	end)
	local out = {}
	local cur = 0
	for _, c in cs do
		if c[1] > cur + 0.3 then
			table.insert(out, { cur, math.min(c[1], len) })
		end
		cur = math.max(cur, c[2])
		if cur >= len then
			break
		end
	end
	if cur < len - 0.3 then
		table.insert(out, { cur, len })
	end
	return out
end

-- 반환: 만든 모델, 파트 수
-- streetEnds: 학교 둘레 Street 구간 끝(StreetTopology.ends). 도로 끝점이 Street 끝 10m 안에 있고 같은 방향(25° 이내)으로
-- 이어지면 끝점을 Street 끝 중심에 맞추고 폭을 Street 폭으로 통일한다(폭 차 3m 이하). 단차·폭 점프 방지.
RoadNet.unified = 0
RoadNet.filteredStubs = 0
function RoadNet.build(streetEnds: { any }?): (Model, number)
	Street.ensureMaterials()
	local model = Instance.new("Model")
	model.Name = "RoadNetwork"
	local parts = 0
	RoadNet.unified = 0
	RoadNet.filteredStubs = 0

	-- 1차 패스: verified=true 공도만 추출하고 Street 끝점과 통일한 뒤 공간 해시 격자를 구축한다.
	-- verified=false(단지 내부 도로·둥근 끝 막다른 토막)는 모두 제외한다(owner_review_1).
	local activeRoads: { { index: number, width: number, walk: number, pts: { Vector3 } } } = {}
	for roadIndex, road in RoadNetwork do
		if road.verified ~= true then
			RoadNet.filteredStubs += 1
			continue
		end
		local pts: { Vector3 } = {}
		for _, p in road.points do
			table.insert(pts, Vector3.new(p[1], 0, p[2]))
		end
		local roadWidth = road.width
		local roadWalk = if type((road :: any).walk) == "number" then (road :: any).walk else 0
		if streetEnds and #pts >= 2 then
			for _, which in { 1, #pts } do
				local p = pts[which]
				local nb = if which == 1 then pts[2] else pts[#pts - 1]
				local away = p - nb
				for _, e in streetEnds do
					local ep = Vector3.new(e.x, 0, e.z)
					local edir = Vector3.new(e.dx, 0, e.dz).Unit
					local toRoad = (nb - ep)
					if
						(p - ep).Magnitude < 10
						and toRoad.Magnitude > 0.5
						and toRoad.Unit:Dot(edir) > math.cos(math.rad(25))
						and away.Magnitude > 0.1
					then
						pts[which] = ep
						local nbIdx = if which == 1 then 2 else #pts - 1
						local rel = pts[nbIdx] - ep
						if rel.Magnitude < 80 and rel.Unit:Dot(edir) > math.cos(math.rad(14)) then
							pts[nbIdx] = ep + edir * rel:Dot(edir);
							(road.points :: any)[nbIdx] = { pts[nbIdx].X, pts[nbIdx].Z }
						end
						if math.abs(e.width - roadWidth) <= 3 then
							roadWidth = e.width
						end
						(road.points :: any)[which] = { ep.X, ep.Z }
						(road :: any).width = roadWidth
						RoadNet.unified += 1
						break
					end
				end
			end
		end
		table.insert(
			activeRoads,
			{ index = roadIndex, width = roadWidth, walk = roadWalk, pts = pts }
		)
	end

	local grid = buildRoadGrid(activeRoads)

	for _, rec in activeRoads do
		local roadIndex = rec.index
		local w = rec.width
		local subW = w + math.max(rec.walk * 2, 1.2) + 0.8
		for _, subPts in DistrictBounds.clipPolyline(rec.pts, 0.5) do
			for i = 1, #subPts - 1 do
				local a, b = subPts[i], subPts[i + 1]
				local len = (b - a).Magnitude
				if len >= 0.05 then
					local mid = (a + b) / 2
					local roadPart = Geometry.box({
						name = "RoadAsphalt",
						size = Vector3.new(w, THICK, len),
						position = Vector3.new(mid.X, TOP - THICK / 2, mid.Z),
						rotationY = segmentYaw(a, b),
						color = COLORS.asphalt,
						parent = model,
						material = Enum.Material.Asphalt,
						castShadow = false,
					})
					roadPart:SetAttribute("Role", "StreetAsphalt")
					roadPart.MaterialVariant = Street.MATS.asphalt
					parts += 1
					-- 보도·측구·교차로 모서리 하부 기층(좁혀지거나 이동된 도로 가장자리의 검은 틈 차단)
					local subPart = Geometry.box({
						name = "RoadSubBase",
						size = Vector3.new(subW, 0.12, len + 0.4),
						position = Vector3.new(mid.X, 0.06, mid.Z),
						rotationY = segmentYaw(a, b),
						color = COLORS.subBase,
						parent = model,
						material = Enum.Material.Concrete,
						canCollide = false,
						castShadow = false,
					})
					subPart:SetAttribute("Role", "StreetSubBase")
					parts += 1
					if w >= LINE_MIN_WIDTH then
						local dir = (b - a) / len
						local cutsT = junctionCuts(grid, roadIndex, a, b, dir, len, w)
						for _, sp in spansOf(cutsT, len) do
							local sa, sb = a + dir * sp[1], a + dir * sp[2]
							for _, off in { -0.14, 0.14 } do
								addLine(model, sa, sb, off, 0.14, COLORS.yellow)
							end
							for _, s in { -1, 1 } do
								addLine(model, sa, sb, s * (w / 2 - 0.35), 0.14, COLORS.line)
							end
							parts += 4
						end
					end
				end
			end
			-- 꼭짓점 원판: 실제 내부 꺾임(>3°)에만 배치한다. 도로 끝에는 둥근 캡을 두지 않는다(owner_review_1).
			for idx = 2, #subPts - 1 do
				local p = subPts[idx]
				local d1 = p - subPts[idx - 1]
				local d2 = subPts[idx + 1] - p
				local l1, l2 = d1.Magnitude, d2.Magnitude
				local needJoint = l1 > 0.05
					and l2 > 0.05
					and ((d1.X * d2.X + d1.Z * d2.Z) / (l1 * l2)) < math.cos(math.rad(3))
				if needJoint and DistrictBounds.contains(p.X, p.Z, w * 0.5 + 0.5) then
					local disk = Geometry.box({
						name = "RoadJoint",
						size = Vector3.new(THICK, w, w),
						position = Vector3.new(p.X, TOP - 0.003 - THICK / 2, p.Z),
						color = COLORS.asphalt,
						parent = model,
						material = Enum.Material.Asphalt,
						shape = Enum.PartType.Cylinder,
						castShadow = false,
					})
					disk.CFrame = CFrame.new(disk.Position) * CFrame.Angles(0, 0, math.rad(90))
					disk:SetAttribute("Role", "StreetAsphalt")
					disk.MaterialVariant = Street.MATS.asphalt
					parts += 1
				end
			end
		end
	end
	model:SetAttribute("filteredStubs", RoadNet.filteredStubs)
	return model, parts
end

-- 콘크리트 전봇대 + 도로 쪽 보안등 암(armDir 방향). 4파트.
local function buildPole(model: Model, pos: Vector3, armDir: Vector3)
	local yaw = math.deg(math.atan2(armDir.X, armDir.Z)) -- 로컬 Z 가 armDir 와 나란하도록
	local body = Geometry.box({
		name = "LightPole",
		size = Vector3.new(POLE_H, 0.32, 0.32),
		position = Vector3.new(pos.X, POLE_H / 2, pos.Z),
		color = POLE_COLORS.concrete,
		parent = model,
		material = Enum.Material.Concrete,
		shape = Enum.PartType.Cylinder,
	})
	body.CFrame = CFrame.new(body.Position) * CFrame.Angles(0, 0, math.rad(90))
	local armY = POLE_H - 1.6
	local armMid = pos + armDir * 0.7
	Geometry.box({
		name = "LightArm",
		size = Vector3.new(0.08, 0.08, 1.4),
		position = Vector3.new(armMid.X, armY, armMid.Z),
		rotationY = yaw,
		color = POLE_COLORS.head,
		parent = model,
		material = Enum.Material.Metal,
		canCollide = false,
		castShadow = false,
	})
	local tip = pos + armDir * 1.4
	Geometry.box({
		name = "LightHead",
		size = Vector3.new(0.28, 0.12, 0.56),
		position = Vector3.new(tip.X, armY - 0.06, tip.Z),
		rotationY = yaw,
		color = POLE_COLORS.head,
		parent = model,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		castShadow = false,
	})
	local lens = Geometry.box({
		name = "LightLens",
		size = Vector3.new(0.2, 0.04, 0.44),
		position = Vector3.new(tip.X, armY - 0.14, tip.Z),
		rotationY = yaw,
		color = POLE_COLORS.lens,
		parent = model,
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
	})
	Geometry.nightLight(lens, Enum.NormalId.Bottom, 115, 15, 2.0, POLE_COLORS.light)
end

-- 건물을 다 지은 뒤 부른다. 반환: 세운 보안등 수(파트 = ×4)
function RoadNet.placeLights(folder: Instance): number
	local spm = Config.StudsPerMeter
	local model = Instance.new("Model")
	model.Name = "StreetLights"
	model.Parent = folder
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = { model }
	for _, c in folder:GetChildren() do
		if c.Name == "RoadNetwork" or c.Name == "Ground" then
			table.insert(exclude, c)
		end
	end
	overlap.FilterDescendantsInstances = exclude
	local placedGrid: { [string]: { Vector3 } } = {}
	local function addPlaced(p: Vector3)
		local ix = math.floor(p.X / POLE_MIN_GAP)
		local iz = math.floor(p.Z / POLE_MIN_GAP)
		local k = gridKey(ix, iz)
		local bucket = placedGrid[k]
		if not bucket then
			bucket = {}
			placedGrid[k] = bucket
		end
		table.insert(bucket, p)
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "LampLens" or d.Name == "PoleLampLens") then
			addPlaced(Vector3.new(d.Position.X / spm, 0, d.Position.Z / spm))
		end
	end
	local function free(p: Vector3): boolean
		if RoadIndex.isInsideSite(p.X, p.Z) then
			return false
		end
		local cx = math.floor(p.X / POLE_MIN_GAP)
		local cz = math.floor(p.Z / POLE_MIN_GAP)
		local minSq = POLE_MIN_GAP * POLE_MIN_GAP
		for ix = cx - 1, cx + 1 do
			for iz = cz - 1, cz + 1 do
				local bucket = placedGrid[gridKey(ix, iz)]
				if bucket then
					for _, q in bucket do
						local dx, dz = p.X - q.X, p.Z - q.Z
						if dx * dx + dz * dz < minSq then
							return false
						end
					end
				end
			end
		end
		-- 바닥 위 0.5m~8.5m 기둥 자리에 건물·담장·나무 등이 있으면 안 된다
		local hits = workspace:GetPartBoundsInBox(
			CFrame.new(p.X * spm, 4.5 * spm, p.Z * spm),
			Vector3.new(0.7, 8, 0.7) * spm,
			overlap
		)
		return #hits == 0
	end
	local count = 0
	local flip = 1
	for _, road in RoadNetwork do
		if road.verified ~= true then
			continue
		end
		local walked, nextAt = 0, POLE_START
		for i = 1, #road.points - 1 do
			local a = Vector3.new(road.points[i][1], 0, road.points[i][2])
			local b = Vector3.new(road.points[i + 1][1], 0, road.points[i + 1][2])
			local seg = (b - a).Magnitude
			if seg > 0.05 then
				local dir = (b - a) / seg
				local right = Vector3.new(-dir.Z, 0, dir.X)
				while nextAt <= walked + seg do
					local c = a + dir * (nextAt - walked)
					nextAt += POLE_SPACING
					for _, side in { flip, -flip } do
						local pos = c + right * side * (road.width / 2 + 0.45)
						if free(pos) then
							buildPole(model, pos, -right * side)
							addPlaced(pos)
							count += 1
							break
						end
					end
					flip = -flip
				end
				walked += seg
			end
		end
	end
	return count
end

return RoadNet
