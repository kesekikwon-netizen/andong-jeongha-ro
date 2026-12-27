--!strict
--!native
-- 교차로 마감: 두 도로의 보도(또는 측구)가 실제로 끝난 자리를 재서 둥근 경계석과 포장으로 잇는다.
--
-- - 도로 키트마다(RoadNet·Street·손으로 지은 거리) 치수가 달라서 데이터가 아니라 지어진 파트를 레이캐스트로 잰다.
--   그래서 보도 정리(GeometryAudit.trimWalks) 뒤에 돌린다.
-- - 모서리 = 안쪽 경계석선의 교점 K 를 반경 R 로 깎은 호 + 바깥선 교점 O 를 꼭짓점으로 한 부채꼴.
--   지적 도로 면의 가각(모서리 잘림)이 O 바깥에 검게 남으면 그 삼각형도 포장한다.
-- - T자 맞은편처럼 거의 일직선인 두 끝은 곧게 잇는다.

local Config = require(script.Parent.Parent.Parent.Config)
local RoadIndex = require(script.Parent.RoadIndex)
local Street = require(script.Parent.Parent.Kits.Street)

local SPM = Config.StudsPerMeter
local V = Vector3.new

local Corners = {}

local SCAN = 20 -- m, 교차점에서 보도 끝을 찾는 거리
local MAX_R = 4 -- m, 모서리 반경 상한
local GRANITE = Color3.fromRGB(150, 148, 142)

type Arm = { road: RoadIndex.Road, s: number, sgn: number, dir: Vector3, angle: number }
type Edge = {
	inner: Vector3, -- 보도 끝의 차도 쪽 점
	width: number,
	dir: Vector3, -- 교차점에서 멀어지는 방향
	n: Vector3, -- 차도에서 보도 쪽
	top: number,
	part: BasePart,
	walk: boolean,
}

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

local function cross(a: Vector3, b: Vector3): number
	return a.X * b.Z - a.Z * b.X
end

-- 직선 p+t*d 와 q+u*e 의 교점
local function meet(p: Vector3, d: Vector3, q: Vector3, e: Vector3): Vector3?
	local den = cross(d, e)
	if math.abs(den) < 0.2 then
		return nil
	end
	return p + d * (cross(q - p, e) / den)
end

function Corners.build(district: Instance, resolvedStreets: any): (number, number)
	Street.ensureMaterials()
	local index = RoadIndex.build({ resolvedStreets = resolvedStreets, schoolStreets = "overlay" })
	local model = Instance.new("Model")
	model.Name = "RoadCorners"
	model.Parent = district
	local parts = 0

	local walks: { Instance } = {}
	for _, d in district:GetDescendants() do
		if
			d:IsA("BasePart")
			and (d.Name == "Sidewalk" or d.Name == "Curb" or d.Name == "AlleyGutter")
			and d.Size.Y < 0.6 * SPM
		then
			table.insert(walks, d)
		end
	end
	local walkRay = RaycastParams.new()
	walkRay.FilterType = Enum.RaycastFilterType.Include
	walkRay.FilterDescendantsInstances = walks
	local down = V(0, -2 * SPM, 0)
	local function walkAt(p: Vector3): RaycastResult?
		return workspace:Raycast(V(p.X * SPM, 1.5 * SPM, p.Z * SPM), down, walkRay)
	end

	local groundRay = RaycastParams.new()
	groundRay.FilterDescendantsInstances = { model }
	local function groundName(p: Vector3): string
		local hit = workspace:Raycast(V(p.X * SPM, 0.9 * SPM, p.Z * SPM), down, groundRay)
		return if hit then hit.Instance.Name else ""
	end

	local function inBuilding(p: Vector3): boolean
		for _, q in
			workspace:GetPartBoundsInBox(
				CFrame.new(p.X * SPM, 1.1 * SPM, p.Z * SPM),
				V(0.3, 2.2, 0.3) * SPM
			)
		do
			local top: Instance? = q
			while top and top.Parent ~= district do
				top = top.Parent
			end
			if
				top
				and (top:FindFirstChild("Landmark") or top:FindFirstChild("Body"))
				and not (q.Name:find("Apron") or q.Name:find("Platform") or q.Name:find("Step"))
			then
				return true
			end
		end
		return false
	end

	local function wedge(tip: Vector3, foot: Vector3, apex: Vector3, top: number, like: BasePart)
		local leg, h = foot - tip, apex - foot
		if leg.Magnitude < 0.03 or h.Magnitude < 0.03 then
			return
		end
		local up, back = h.Unit, leg.Unit
		local mid = (tip + apex) / 2
		local thick = top - 0.02
		local w = Instance.new("WedgePart")
		w.Name = "Sidewalk"
		w.Anchored = true
		w.CastShadow = false
		w.Material = like.Material
		w.MaterialVariant = like.MaterialVariant
		w.Color = like.Color
		w.Size = V(thick, h.Magnitude, leg.Magnitude) * SPM
		w.CFrame =
			CFrame.fromMatrix(V(mid.X, top - thick / 2, mid.Z) * SPM, up:Cross(back).Unit, up, back)
		w:SetAttribute("Role", "StreetSidewalk200")
		w.Parent = model
		parts += 1
	end
	local function tri(a: Vector3, b: Vector3, c: Vector3, top: number, like: BasePart)
		local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
		if bc >= ab and bc >= ca then
			a, b, c = b, c, a
		elseif ca >= ab and ca >= bc then
			a, b, c = c, a, b
		end
		local e = b - a
		if math.abs(cross(e, c - a)) < 0.01 then
			return
		end
		local foot = a + e * ((c - a):Dot(e) / e:Dot(e))
		wedge(a, foot, c, top, like)
		wedge(b, foot, c, top, like)
	end
	local function kerb(a: Vector3, b: Vector3, out: Vector3, top: number)
		local d = b - a
		local len = d.Magnitude
		if len < 0.05 then
			return
		end
		local side = V(-d.Z, 0, d.X) / len
		if side:Dot(out) < 0 then
			side = -side
		end
		local c = (a + b) / 2 + side * 0.1
		local p = Instance.new("Part")
		p.Name = "Curb"
		p.Anchored = true
		p.CastShadow = false
		p.Material = Enum.Material.Granite
		p.MaterialVariant = Street.MATS.graniteCurb
		p.Color = GRANITE
		p.Size = V(0.2, top + 0.01, len + 0.04) * SPM
		p.CFrame = CFrame.new(V(c.X, (top + 0.01) / 2, c.Z) * SPM)
			* CFrame.Angles(0, math.atan2(d.X, d.Z), 0)
		p:SetAttribute("Role", "StreetCurbGranite")
		p.Parent = model
		parts += 1
	end

	-- 갈래의 한쪽 보도가 교차점 쪽에서 처음 시작하는 자리.
	-- along: 가로지르는 길의 보도(폭 3 m 안팎)를 제 보도로 잡지 않게 4 m 뒤에도 보도가 이어지는지 본다.
	local function findEdge(arm: Arm, left: boolean, along: boolean): Edge?
		local r = arm.road
		local function frame(d: number): (Vector3, Vector3, Vector3)
			local c, dir = RoadIndex.sample(r, arm.s + arm.sgn * d)
			dir *= arm.sgn
			local n = V(-dir.Z, 0, dir.X)
			return c, dir, if left then -n else n
		end
		local limit = if arm.sgn > 0 then r.length - arm.s else arm.s
		local function firstLat(d: number, step: number): (number?, RaycastResult?)
			local c, _, n = frame(d)
			for l = r.half - 1.3, r.half + 1.5, step do
				local hit = walkAt(c + n * l)
				if hit then
					return l, hit
				end
			end
			return nil, nil
		end
		local d = 0.4
		while d < math.min(SCAN, limit) do
			if
				firstLat(d, 0.3)
				and firstLat(d + 0.6, 0.3)
				and (not along or (firstLat(d + 2, 0.3) and firstLat(d + 4, 0.3)))
			then
				while d > 0.1 and firstLat(d - 0.1, 0.3) do
					d -= 0.1
				end
				local l0, hit = firstLat(d + 0.15, 0.05)
				if not l0 or not hit then
					return nil
				end
				local c, dir, n = frame(d + 0.15)
				local l1, last = l0, hit
				while l1 < l0 + 6 do
					local h = walkAt(c + n * (l1 + 0.1)) or walkAt(c + n * (l1 + 0.2))
					if not h then
						break
					end
					l1 += 0.1
					if l1 - l0 > 0.5 and last == hit then
						last = h
					end
				end
				return {
					inner = flat(c - dir * 0.15 + n * l0),
					width = math.max(l1 - l0, 0.3),
					dir = dir,
					n = n,
					top = last.Position.Y / SPM,
					part = last.Instance :: BasePart,
					walk = last.Instance.Name == "Sidewalk",
				}
			end
			d += 0.5
		end
		return nil
	end

	local function join(a: Edge, b: Edge)
		local like = if a.walk or not b.walk then a.part else b.part
		local raised = a.walk or b.walk
		local top = math.max(a.top, b.top) - 0.003
		local angle = math.deg(math.acos(math.clamp(a.dir:Dot(b.dir), -1, 1)))
		local out = (a.n + b.n)
		if angle > 155 then
			-- 거의 일직선: 곧게 잇는다. 단지 진입로가 지나면 낮춘 보도로.
			local gap = b.inner - a.inner
			if gap.Magnitude < 0.25 or gap.Magnitude > 18 or gap:Dot(a.dir) > 0 then
				return
			end
			local w = math.min(a.width, b.width)
			local mid = (a.inner + b.inner) / 2 + a.n * (w / 2)
			for _, t in { 0.2, 0.5, 0.8 } do
				if inBuilding(a.inner:Lerp(b.inner, t) + a.n * (w - 0.1)) then
					return
				end
			end
			local name = groundName(mid + a.n * (w / 2 + 1))
			if name:find("^SiteDrive") or name:find("^DriveLane") or name:find("^ParkingLot") then
				top = 0.21
			end
			local ao, bo = a.inner + a.n * w, b.inner + b.n * w
			tri(a.inner, ao, bo, top, like)
			tri(a.inner, bo, b.inner, top, like)
			if raised then
				kerb(a.inner, b.inner, out, top)
			end
			return
		end
		local k = meet(a.inner, a.dir, b.inner, b.dir)
		if not k then
			return
		end
		local ea, eb = (a.inner - k):Dot(a.dir), (b.inner - k):Dot(b.dir)
		if ea < 0.3 or eb < 0.3 or ea > SCAN or eb > SCAN then
			return
		end
		local r = math.min(ea, eb, MAX_R)
		local a1, b1 = k + a.dir * r, k + b.dir * r
		-- 건물에 닿으면 폭을 좁힌다
		local wa, wb, o = a.width, b.width, nil :: Vector3?
		for _, f in { 1, 0.8, 0.6, 0.4, 0.25 } do
			wa, wb = a.width * f, b.width * f
			local try = meet(a.inner + a.n * wa, a.dir, b.inner + b.n * wb, b.dir)
			if
				try
				and (try - k).Magnitude < 14
				and not inBuilding(try)
				and not inBuilding(a1 + a.n * wa)
				and not inBuilding(b1 + b.n * wb)
			then
				o = try
				break
			end
		end
		if not o then
			return
		end
		local pts = { a1 + a.n * wa, a1 }
		local n = math.max(4, math.ceil(r * 1.6))
		for i = 1, n - 1 do
			local t = i / n
			table.insert(pts, a1:Lerp(k, t):Lerp(k:Lerp(b1, t), t))
		end
		table.insert(pts, b1)
		table.insert(pts, b1 + b.n * wb)
		for i = 1, #pts - 1 do
			tri(o, pts[i], pts[i + 1], top, like)
			if raised and i > 1 and i < #pts - 1 then
				kerb(pts[i], pts[i + 1], o - pts[i], top)
			end
		end
		for _, e in { { a, ea, a1, wa }, { b, eb, b1, wb } } :: { any } do
			local edge: Edge, dist: number, p: Vector3, w: number = e[1], e[2], e[3], e[4]
			if dist - r > 0.05 then
				tri(p, p + edge.n * w, edge.inner + edge.n * w, top, like)
				tri(p, edge.inner + edge.n * w, edge.inner, top, like)
				if raised then
					kerb(p, edge.inner, edge.n, top)
				end
			end
		end
		-- 가각: O 바깥에 남은 도로 면
		for c = 6, 1, -0.5 do
			local p, q = o + a.dir * c, o + b.dir * c
			local m = o:Lerp((p + q) / 2, 0.85)
			if
				groundName(m) == "CadastralAsphalt"
				and groundName(o:Lerp(p, 0.8):Lerp(q, 0.15)) == "CadastralAsphalt"
				and groundName(o:Lerp(q, 0.8):Lerp(p, 0.15)) == "CadastralAsphalt"
				and not inBuilding(m)
			then
				tri(o, p, q, top, like)
				break
			end
		end
	end

	-- 교차점 모으기
	local nodes: { Vector3 } = {}
	local function addNode(p: Vector3)
		for _, q in nodes do
			if (q - p).Magnitude < 7 then
				return
			end
		end
		table.insert(nodes, flat(p))
	end
	local roads = index.roads
	for _, r in roads do
		for e = 1, 2 do
			local info = r.ends[e]
			if info.junction then
				local o = roads[info.others[1]]
				for _, id in info.others do
					if roads[id].half > o.half then
						o = roads[id]
					end
				end
				local _, s = RoadIndex.project(o, info.p)
				addNode((RoadIndex.sample(o, s)))
			end
		end
	end
	for i = 1, #roads do
		for j = i + 1, #roads do
			local A, B = roads[i], roads[j]
			for x = 1, #A.pts - 1 do
				for y = 1, #B.pts - 1 do
					local p, d = A.pts[x], A.pts[x + 1] - A.pts[x]
					local q, e = B.pts[y], B.pts[y + 1] - B.pts[y]
					local den = cross(d, e)
					if math.abs(den) > 1 then
						local t, u = cross(q - p, e) / den, cross(q - p, d) / den
						if t > 0 and t < 1 and u > 0 and u < 1 then
							addNode(p + d * t)
						end
					end
				end
			end
		end
	end

	local joined = 0
	for _, node in nodes do
		local arms: { Arm } = {}
		for _, r in roads do
			local dist, s = RoadIndex.project(r, node)
			if dist < 5 then
				for _, sgn in { 1, -1 } do
					local room = if sgn > 0 then r.length - s else s
					if room > 6 then
						local a = RoadIndex.sample(r, s)
						local b = RoadIndex.sample(r, s + sgn * 6)
						local dir = flat(b - a).Unit
						local dup: number? = nil
						for k, o in arms do
							if o.dir:Dot(dir) > 0.95 then
								dup = k
							end
						end
						local arm: Arm = {
							road = r,
							s = s,
							sgn = sgn,
							dir = dir,
							angle = math.atan2(dir.Z, dir.X),
						}
						if not dup then
							table.insert(arms, arm)
						elseif arms[dup].road.half < r.half then
							arms[dup] = arm
						end
					end
				end
			end
		end
		if #arms >= 2 then
			table.sort(arms, function(p, q)
				return p.angle < q.angle
			end)
			for i, arm in arms do
				local nxt = arms[i % #arms + 1]
				local span = (nxt.angle - arm.angle) % (2 * math.pi)
				if span > math.rad(20) and span < math.rad(205) then
					local a = findEdge(arm, false, true) or findEdge(arm, false, false)
					local b = findEdge(nxt, true, true) or findEdge(nxt, true, false)
					if a and b then
						local before = parts
						join(a, b)
						if parts > before then
							joined += 1
						end
					end
				end
			end
		end
	end

	-- 단지 안길의 경계석이 공도를 가로지르는 부분을 잘라낸다
	local sites = district:FindFirstChild("ApartmentSites")
	if sites then
		local function onRoad(p: Vector3): boolean
			for _, r in roads do
				if RoadIndex.project(r, p) < r.half + r.walk then
					return true
				end
			end
			return false
		end
		for _, d in sites:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "SiteCurb" or d.Name == "DriveLaneArrow") then
				local alongX = d.Size.X > d.Size.Z
				local len = math.max(d.Size.X, d.Size.Z) / SPM
				local axis = if alongX then d.CFrame.RightVector else d.CFrame.LookVector
				local n = math.max(1, math.ceil(len / 0.5))
				local runs: { { number } } = {}
				local cut = false
				for i = 1, n do
					local at = (i - 0.5) / n
					if onRoad(flat(d.Position / SPM + axis * ((at - 0.5) * len))) then
						cut = true
					else
						local last = runs[#runs]
						if last and math.abs(last[2] - (i - 1) / n) < 1e-6 then
							last[2] = i / n
						else
							table.insert(runs, { (i - 1) / n, i / n })
						end
					end
				end
				if cut then
					for _, run in runs do
						local size = (run[2] - run[1]) * len
						if size > 0.6 and d.Name == "SiteCurb" then
							local c = d:Clone()
							c.Size = if alongX
								then V(size * SPM, d.Size.Y, d.Size.Z)
								else V(d.Size.X, d.Size.Y, size * SPM)
							c.CFrame = d.CFrame + axis * (((run[1] + run[2]) / 2 - 0.5) * len * SPM)
							c.Parent = d.Parent
						end
					end
					d:Destroy()
				end
			end
		end
	end

	-- 횡단보도 위와 바로 안쪽에 남은 차선 토막을 걷는다(차선은 정지선 쪽에서 끝난다).
	local bars: { [string]: { BasePart } } = {}
	local lines: { BasePart }, posts: { BasePart } = {}, {}
	local cars: { Model } = {}
	local function cell(p: Vector3): string
		return math.floor(p.X / 6) .. "," .. math.floor(p.Z / 6)
	end
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Crosswalk" then
				local key = cell(d.Position / SPM)
				bars[key] = bars[key] or {}
				table.insert(bars[key], d)
			elseif d.Name == "RoadLine" or d.Name == "LaneDash" or d.Name == "CenterLine" then
				table.insert(lines, d)
			elseif d.Name == "Bollard" or d.Name == "FlexBollard" then
				table.insert(posts, d)
			end
		elseif d:IsA("Model") and (d.Name:find("^ParkedCar") or d.Name:find("^VacantCar")) then
			table.insert(cars, d)
		end
	end
	local function onCrosswalk(p: Vector3): boolean
		for i = -1, 1 do
			for j = -1, 1 do
				for _, bar in bars[cell(p + V(i * 6, 0, j * 6))] or {} do
					local l = bar.CFrame:PointToObjectSpace(p * SPM) / SPM
					local half = bar.Size / 2 / SPM
					local long, short = math.max(half.X, half.Z), math.min(half.X, half.Z)
					local a, c = math.abs(l.X), math.abs(l.Z)
					if half.X > half.Z then
						a, c = c, a
					end
					if a < short + 0.45 and c < long + 0.4 then
						return true
					end
				end
			end
		end
		return false
	end
	local cutLines = 0
	for _, d in lines do
		local alongX = d.Size.X > d.Size.Z
		local len = math.max(d.Size.X, d.Size.Z) / SPM
		local axis = if alongX then d.CFrame.RightVector else d.CFrame.LookVector
		local n = math.max(1, math.ceil(len / 0.25))
		local runs: { { number } } = {}
		local cut = false
		for i = 1, n do
			local at = (i - 0.5) / n - 0.5
			if onCrosswalk(flat(d.Position / SPM + axis * (at * len))) then
				cut = true
			else
				local last = runs[#runs]
				if last and math.abs(last[2] - (i - 1) / n) < 1e-6 then
					last[2] = i / n
				else
					table.insert(runs, { (i - 1) / n, i / n })
				end
			end
		end
		if d.Name == "CenterLine" and len < 2 then
			-- 횡단보도와 교차로 사이에 남은 중앙선 토막
			cut, runs = true, {}
		end
		if cut then
			cutLines += 1
			for _, run in runs do
				local size = (run[2] - run[1]) * len
				if size > 4 then
					local c = d:Clone()
					c.Size = if alongX
						then V(size * SPM, d.Size.Y, d.Size.Z)
						else V(d.Size.X, d.Size.Y, size * SPM)
					c.CFrame = d.CFrame + axis * (((run[1] + run[2]) / 2 - 0.5) * len * SPM)
					c.Parent = d.Parent
				end
			end
			d:Destroy()
		end
	end
	-- 보도·횡단보도를 밟은 주차 차량과 차도에 선 볼라드
	local moved = 0
	for _, car in cars do
		local cf, size = car:GetBoundingBox()
		local hits = 0
		groundRay.FilterDescendantsInstances = cars
		for _, o in
			{
				V(0, 0, 0),
				V(0.35, 0, 0.35),
				V(-0.35, 0, 0.35),
				V(0.35, 0, -0.35),
				V(-0.35, 0, -0.35),
			}
		do
			local p = cf:PointToWorldSpace(o * size) / SPM
			local name = groundName(p)
			if
				name == "Sidewalk"
				or name == "Curb"
				or name == "TactilePaving"
				or onCrosswalk(p)
			then
				hits += 1
			end
		end
		if hits >= 2 then
			moved += 1
			car:Destroy()
		end
	end
	for _, post in posts do
		groundRay.FilterDescendantsInstances = { post }
		local name = groundName(post.Position / SPM)
		if name == "Crosswalk" or name == "RoadAsphalt" or name == "CadastralAsphalt" then
			moved += 1
			post:Destroy()
		end
	end
	model:SetAttribute("cutLines", cutLines)
	model:SetAttribute("offPavement", moved)
	model:SetAttribute("corners", joined)
	return joined, parts
end

return Corners
