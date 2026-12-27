--!strict
--!native
-- 도로 위 한국형 차량 교통 시뮬레이션 (클라이언트 전용).
--
-- ENGINEERING.md & verdict_life_2 준수:
--   - 명시적 상태 머신: "cruise" | "school_slow" | "yield_cross" | "yield_car" | "yield_player"
--   - dt 독립 통합(고정 상한 clamp + 연속 거리/각속도 적분)
--   - 공간 해시 버킷 풀 재사용(핫 패스 프레임당 테이블 할당 0건)
--   - Blender 메시 템플릿(ReplicatedStorage.MeshTemplates.Car_<Kind>) 우선 복제(근거리 ≤ 6인스턴스 +
--     경량 등화 2파트), 미임포트 시에도 ≤ 8파트 경량 폴백
--   - 바퀴 실제 회전(주행거리 / 반지름) + 앞바퀴 코너 조향(steering) + 브레이크등 + 방향지시등 점멸
--   - 명시적 Traffic.stop() 정리 경로(연결·폴더·버퍼 일괄 해제)

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local DayCycle = require(script.Parent.DayCycle)
local Geometry = require(script.Parent.Build.Geometry)
local Streets = require(script.Parent.Data.Streets)
local RoadNetwork = require(script.Parent.Data.RoadNetwork)
local MeshTemplates = require(script.Parent.Build.MeshTemplates)
local Vehicles = require(script.Parent.Build.Streetscape.Vehicles)
local Quality = require(script.Parent.Lighting.Quality)
local Rims = require(script.Parent.Drive.Rims)
local Median = require(script.Parent.Median)
local Signals = require(script.Parent.Signals)
local CrossingState = require(script.Parent.People.CrossingState)

local Traffic = {}

local GATE_BARRIER_TAG = "GateBarrierArm"

local SPM = Config.StudsPerMeter
local SNAP = 3.0
local ATTACH_PAD = 2.5
local MAX_CAR_POOL = 56
local ROUTE_OUT = 1400
local LANE_MAX = 2.1
local BLOCK_AHEAD = 8.5
local BLOCK_LATERAL = 1.85
local FOLLOW_GAP = 7.6
local NEAR_CARS = 30 -- 플레이어 둘레에 늘 두려는 차의 수
local FOLLOW_LATERAL = 1.45
local CROSS_STOP_MIN = 2.6
local CROSS_STOP_MAX = 11.2
local CROSS_SLOW_DIST = 16.0
local CROSS_LAT_MAX = 4.6
local PARK_HIDDEN_CF = CFrame.new(0, -120, 0)

local TAIL_IDLE = Color3.fromRGB(136, 18, 22)
local TAIL_BRAKE = Color3.fromRGB(255, 42, 42)
local SIGNAL_OFF = Color3.fromRGB(120, 74, 18)
local SIGNAL_ON = Color3.fromRGB(255, 168, 24)
local GLASS_DARK = Color3.fromRGB(28, 36, 44)
local TIRE_COLOR = Color3.fromRGB(24, 24, 26)

export type DriveState =
	"cruise"
	| "school_slow"
	| "yield_cross"
	| "yield_car"
	| "yield_player"
	| "red_light"
type WheelRole = "none" | "front" | "rear"
type Piece = { part: BasePart, offset: CFrame, wheel: WheelRole }
type Track = { pts: { Vector3 }, cum: { number }, total: number, schoolMask: { boolean } }
type Crosswalk = { pos: Vector3, schoolZone: boolean, radius: number }
type Car = {
	kind: Vehicles.VehicleKind,
	halfW: number,
	halfL: number,
	speedMps: number,
	pieces: { Piece },
	lampsMesh: BasePart?,
	tailLamp: BasePart,
	turnLampL: BasePart?,
	turnLampR: BasePart?,
	track: Track,
	t: number,
	speedScale: number,
	state: DriveState,
	wheelSpinRad: number,
	wheelRadiusM: number,
	steerRad: number,
	turnDir: number, -- -1 좌회전, 0 직진, 1 우회전
	meshLamps: boolean,
	braking: boolean,
	blinkPhase: boolean,
	nightLampsOn: boolean,
	y: number,
	hidden: boolean,
}
type GateBarrierRec = {
	part: BasePart,
	closedCF: CFrame,
	posM: Vector3,
	openAlpha: number,
}
type GNode = { pos: Vector3, edges: { number } }
type GEdge = {
	a: number,
	b: number,
	pts: { Vector3 },
	length: number,
	width: number,
	speed: number,
	schoolZone: boolean,
}

-- ── 기하 ────────────────────────────────────────────────
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rightOf(d: Vector3): Vector3
	return Vector3.new(-d.Z, 0, d.X)
end

local function polyLength(pts: { Vector3 }): number
	local L = 0
	for i = 1, #pts - 1 do
		L += (pts[i + 1] - pts[i]).Magnitude
	end
	return L
end

local function dedupeWithMeta(
	pts: { Vector3 },
	speeds: { number },
	widths: { number },
	schools: { boolean }
): ({ Vector3 }, { number }, { number }, { boolean })
	local outP: { Vector3 } = {}
	local outS: { number } = {}
	local outW: { number } = {}
	local outZ: { boolean } = {}
	for i, p in pts do
		if #outP == 0 or (p - outP[#outP]).Magnitude > 0.05 then
			table.insert(outP, p)
			table.insert(outS, speeds[i])
			table.insert(outW, widths[i])
			table.insert(outZ, schools[i])
		end
	end
	return outP, outS, outW, outZ
end

local function dedupePts(pts: { Vector3 }): { Vector3 }
	local out: { Vector3 } = {}
	for _, p in pts do
		if #out == 0 or (p - out[#out]).Magnitude > 0.05 then
			table.insert(out, p)
		end
	end
	return out
end

local function laneOffsetForWidth(width: number): number
	if width >= 12 then
		return math.min(LANE_MAX, width * 0.21)
	elseif width >= 8 then
		-- 연석 평행주차 차량(±3.5m)과 안전 이격을 확보하는 한국형 2차로 중앙선 근접 주행
		return math.min(1.38, width * 0.16)
	elseif width >= 6 then
		return math.min(1.18, width * 0.19)
	end
	return math.max(0.7, width * 0.16)
end

local function offsetPolylinePerWidth(
	center: { Vector3 },
	speeds: { number },
	widths: { number },
	schools: { boolean }
): ({ Vector3 }, { number }, { boolean })
	local outP: { Vector3 } = {}
	local outS: { number } = {}
	local outZ: { boolean } = {}
	local n = #center
	for i = 1, n do
		local p = center[i]
		local off = laneOffsetForWidth(widths[i])
		local dIn = if i > 1 then (p - center[i - 1]).Unit else nil
		local dOut = if i < n then (center[i + 1] - p).Unit else nil
		if dIn and dOut then
			if dIn:Dot(dOut) < -0.9 then
				table.insert(outP, p + rightOf(dIn) * off)
				table.insert(outS, speeds[i])
				table.insert(outZ, schools[i])
				table.insert(outP, p + dIn * off)
				table.insert(outS, speeds[i])
				table.insert(outZ, schools[i])
				table.insert(outP, p + rightOf(dOut) * off)
				table.insert(outS, speeds[i])
				table.insert(outZ, schools[i])
			else
				local m = rightOf(dIn) + rightOf(dOut)
				local mu = if m.Magnitude > 1e-3 then m.Unit else rightOf(dIn)
				local k = off / math.max(0.55, mu:Dot(rightOf(dIn)))
				table.insert(outP, p + mu * k)
				table.insert(outS, speeds[i])
				table.insert(outZ, schools[i])
			end
		else
			local d = (dIn or dOut) :: Vector3
			table.insert(outP, p + rightOf(d) * off)
			table.insert(outS, speeds[i])
			table.insert(outZ, schools[i])
		end
	end
	return outP, outS, outZ
end

local function roundCorners(
	pts: { Vector3 },
	speeds: { number },
	widths: { number },
	schools: { boolean }
): ({ Vector3 }, { number }, { number }, { boolean })
	local outP: { Vector3 } = { pts[1] }
	local outS: { number } = { speeds[1] }
	local outW: { number } = { widths[1] }
	local outZ: { boolean } = { schools[1] }
	for i = 2, #pts - 1 do
		local a, p, b = pts[i - 1], pts[i], pts[i + 1]
		local lin, lout = (p - a).Magnitude, (b - p).Magnitude
		local dIn, dOut = (p - a) / lin, (b - p) / lout
		local dot = dIn:Dot(dOut)
		if dot > 0.985 or dot < -0.9 then
			table.insert(outP, p)
			table.insert(outS, speeds[i])
			table.insert(outW, widths[i])
			table.insert(outZ, schools[i])
		else
			local c = math.min(3.2, lin * 0.45, lout * 0.45)
			local A, B = p - dIn * c, p + dOut * c
			local cornerSpeed = math.min(speeds[i], 5.4)
			table.insert(outP, A)
			table.insert(outS, cornerSpeed)
			table.insert(outW, widths[i - 1])
			table.insert(outZ, schools[i - 1])
			table.insert(outP, A * 0.25 + p * 0.5 + B * 0.25)
			table.insert(outS, cornerSpeed)
			table.insert(outW, widths[i])
			table.insert(outZ, schools[i])
			table.insert(outP, B)
			table.insert(outS, speeds[i])
			table.insert(outW, widths[i])
			table.insert(outZ, schools[i])
		end
	end
	table.insert(outP, pts[#pts])
	table.insert(outS, speeds[#speeds])
	table.insert(outW, widths[#widths])
	table.insert(outZ, schools[#schools])
	return outP, outS, outW, outZ
end

local function sample(track: Track, v: number): (Vector3, boolean)
	local cum = track.cum
	local lo, hi = 1, #cum
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if cum[mid] <= v then
			lo = mid
		else
			hi = mid
		end
	end
	local span = cum[hi] - cum[lo]
	local f = if span > 1e-6 then math.clamp((v - cum[lo]) / span, 0, 1) else 0
	return track.pts[lo]:Lerp(track.pts[hi], f), track.schoolMask[lo] == true
end

-- ── 도로 그래프 + 횡단보도 ───────────────────────────────
local gNodes: { GNode } = {}
local gEdges: { GEdge } = {}
local crosswalks: { Crosswalk } = {}

local function streetFrame(street: any): (Vector3, CFrame)
	local vertical = street.vertical == true
	local base = if vertical then (street.x or 0) else (street.z or 0)
	local center = if vertical then (street.zCenter or 0) else (street.xCenter or 0)
	local pivot = if vertical then Vector3.new(base, 0, center) else Vector3.new(center, 0, base)
	return pivot, CFrame.Angles(0, math.rad(street.rotationY or 0), 0)
end

local function toWorld(street: any, across: number, along: number): Vector3
	local pivot, rot = streetFrame(street)
	local localV = if street.vertical == true
		then Vector3.new(across, 0, along)
		else Vector3.new(along, 0, across)
	return pivot + rot:VectorToWorldSpace(localV)
end

local function toStreetLocal(street: any, p: Vector3): (number, number)
	local pivot, rot = streetFrame(street)
	local l = rot:VectorToObjectSpace(p - pivot)
	if street.vertical == true then
		return l.X, l.Z
	end
	return l.Z, l.X
end

local function isSchoolZoneStreet(street: any): boolean
	if street.schoolZone == true or street.redLaneSpan ~= nil or street.redPavementSpan ~= nil then
		return true
	end
	local n = tostring(street.name or "")
	return n == "SchoolEast" or n == "SchoolNorth" or n == "SchoolWest" or n == "SchoolSouth"
end

local function nodeAt(p: Vector3): number
	for i, n in gNodes do
		if (n.pos - p).Magnitude < SNAP then
			return i
		end
	end
	table.insert(gNodes, { pos = p, edges = {} })
	return #gNodes
end

local function addEdge(pts: { Vector3 }, width: number, speed: number, schoolZone: boolean)
	local clean = dedupePts(pts)
	if #clean < 2 then
		return
	end
	local a, b = nodeAt(clean[1]), nodeAt(clean[#clean])
	clean[1] = gNodes[a].pos
	clean[#clean] = gNodes[b].pos
	clean = dedupePts(clean)
	if #clean < 2 then
		return
	end
	local L = polyLength(clean)
	if L < 0.5 then
		return
	end
	table.insert(gEdges, {
		a = a,
		b = b,
		pts = clean,
		length = L,
		width = width,
		speed = speed,
		schoolZone = schoolZone,
	})
	table.insert(gNodes[a].edges, #gEdges)
	if b ~= a then
		table.insert(gNodes[b].edges, #gEdges)
	end
end

local function netSpeed(width: number): number
	if width >= 10 then
		return 9.2
	elseif width >= 7.5 then
		return 7.8
	elseif width >= 6 then
		return 6.2
	end
	return 5.2
end

local function buildGraph()
	table.clear(gNodes)
	table.clear(gEdges)
	table.clear(crosswalks)

	for _, street in Streets do
		local sz = isSchoolZoneStreet(street)
		if street.vertical == true and type(street.crosswalkZ) == "number" then
			local along = (street.crosswalkZ :: number) - (street.zCenter or 0)
			table.insert(crosswalks, {
				pos = toWorld(street, 0, along),
				schoolZone = sz,
				radius = math.max(5.0, street.width * 0.65),
			})
		elseif street.vertical ~= true and type(street.crosswalkX) == "number" then
			local along = (street.crosswalkX :: number) - (street.xCenter or 0)
			table.insert(crosswalks, {
				pos = toWorld(street, 0, along),
				schoolZone = sz,
				radius = math.max(5.0, street.width * 0.65),
			})
		end
	end

	local splits: { { number } } = {}
	for si in Streets do
		local street = Streets[si]
		splits[si] = { -street.length / 2, street.length / 2 }
	end
	local function attach(p: Vector3, except: number?): Vector3?
		for si, street in Streets do
			if si ~= except then
				local across, along = toStreetLocal(street, p)
				local half = street.width / 2 + (street.sidewalk or 2) + ATTACH_PAD
				if
					math.abs(across) <= half
					and math.abs(along) <= street.length / 2 + ATTACH_PAD
				then
					local u = math.clamp(along, -street.length / 2, street.length / 2)
					table.insert(splits[si], u)
					return toWorld(street, 0, u)
				end
			end
		end
		return nil
	end

	local netPolys: { { pts: { Vector3 }, width: number } } = {}
	for _, road in RoadNetwork do
		local pts: { Vector3 } = {}
		for _, p in road.points do
			table.insert(pts, Vector3.new(p[1], 0, p[2]))
		end
		local head = attach(pts[1])
		if head then
			table.insert(pts, 1, head)
		end
		local tail = attach(pts[#pts])
		if tail then
			table.insert(pts, tail)
		end
		table.insert(netPolys, { pts = pts, width = road.width })
	end

	local streetEnds: { { Vector3 } } = {}
	for si, street in Streets do
		local e1 = toWorld(street, 0, -street.length / 2)
		local e2 = toWorld(street, 0, street.length / 2)
		streetEnds[si] = { attach(e1, si) or e1, attach(e2, si) or e2 }
	end
	for i = 1, #Streets do
		for j = i + 1, #Streets do
			local p1, p2 = streetEnds[i][1], streetEnds[i][2]
			local q1, q2 = streetEnds[j][1], streetEnds[j][2]
			local r, s = p2 - p1, q2 - q1
			local den = r.X * s.Z - r.Z * s.X
			if math.abs(den) > 1e-6 then
				local qp = q1 - p1
				local t = (qp.X * s.Z - qp.Z * s.X) / den
				local u = (qp.X * r.Z - qp.Z * r.X) / den
				if t > 0.02 and t < 0.98 and u > 0.02 and u < 0.98 then
					local x = p1 + r * t
					local _, ai = toStreetLocal(Streets[i], x)
					local _, aj = toStreetLocal(Streets[j], x)
					table.insert(splits[i], ai)
					table.insert(splits[j], aj)
				end
			end
		end
	end

	for si, street in Streets do
		local list = splits[si]
		table.sort(list)
		local sz = isSchoolZoneStreet(street)
		local speed = if sz then 6.2 else netSpeed(street.width)
		local ends = streetEnds[si]
		for k = 1, #list - 1 do
			if list[k + 1] - list[k] > 0.5 then
				local a = if k == 1 then ends[1] else toWorld(street, 0, list[k])
				local b = if k == #list - 1 then ends[2] else toWorld(street, 0, list[k + 1])
				addEdge({ a, b }, street.width, speed, sz)
			end
		end
	end

	for i, poly in netPolys do
		local cur: { Vector3 } = { poly.pts[1] }
		for k = 1, #poly.pts - 1 do
			local a, b = poly.pts[k], poly.pts[k + 1]
			local ab = b - a
			local len = ab.Magnitude
			local cuts: { number } = {}
			if len > 0.05 then
				local dir = ab / len
				for j, other in netPolys do
					if j ~= i then
						for m, q in other.pts do
							if m == 1 or m == #other.pts then
								local t = (q - a):Dot(dir)
								if t > 0 and t < len and (a + dir * t - q).Magnitude < 1 then
									table.insert(cuts, t)
								end
							end
							local nq = other.pts[m + 1]
							if nq then
								local e = nq - q
								local den = dir.X * e.Z - dir.Z * e.X
								if math.abs(den) > 1e-6 then
									local r = q - a
									local t = (r.X * e.Z - r.Z * e.X) / den
									local u = (r.X * dir.Z - r.Z * dir.X) / den
									if t > 0 and t < len and u >= 0 and u <= 1 then
										table.insert(cuts, t)
									end
								end
							end
						end
					end
				end
				table.sort(cuts)
				for _, t in cuts do
					local p = a + dir * t
					if polyLength(cur) + (p - cur[#cur]).Magnitude > SNAP then
						table.insert(cur, p)
						addEdge(cur, poly.width, netSpeed(poly.width), false)
						cur = { p }
					end
				end
			end
			table.insert(cur, b)
		end
		addEdge(cur, poly.width, netSpeed(poly.width), false)
	end
end

-- 간선 ei 를 fwd 방향으로 지날 때 시작(또는 끝)에서의 진행 방향
local function heading(ei: number, fwd: boolean, atEnd: boolean): Vector3
	local p = gEdges[ei].pts
	local n = #p
	local d = if fwd
		then (if atEnd then p[n] - p[n - 1] else p[2] - p[1])
		else (if atEnd then p[1] - p[2] else p[n - 1] - p[n])
	return flat(d).Unit
end

local function mayTurn(node: number, inE: number, inFwd: boolean, outE: number): boolean
	return not Median.blocks(
		gNodes[node].pos,
		heading(inE, inFwd, true),
		heading(outE, gEdges[outE].a == node, false)
	)
end

-- 마지막으로 지난 간선(inE, inFwd)에서 to 까지. 상태는 (간선, 방향)이라 회전 금지를 지킨다.
local function shortestPath(inE: number, inFwd: boolean, to: number, strict: boolean): { { any } }
	local first = inE * 2 + (if inFwd then 1 else 0)
	local dist: { [number]: number } = { [first] = 0 }
	local prev: { [number]: number } = {}
	local open: { [number]: boolean } = { [first] = true }
	while true do
		local u, best = 0, math.huge
		for k in open do
			if dist[k] < best then
				u, best = k, dist[k]
			end
		end
		if u == 0 then
			return {}
		end
		open[u] = nil
		local ei, fwd = u // 2, u % 2 == 1
		local node = if fwd then gEdges[ei].b else gEdges[ei].a
		if node == to then
			local out: { { any } } = {}
			while u ~= first do
				table.insert(out, 1, { u // 2, u % 2 == 1 })
				u = prev[u]
			end
			return out
		end
		for _, nx in gNodes[node].edges do
			if not strict or (nx ~= ei and mayTurn(node, ei, fwd, nx)) then
				local e = gEdges[nx]
				local v = nx * 2 + (if e.a == node then 1 else 0)
				local d = best + e.length
				if d < (dist[v] or math.huge) then
					dist[v] = d
					prev[v] = u
					open[v] = true
				end
			end
		end
	end
end

local function buildCarTrack(rng: Random, start: number): Track?
	local seq: { { any } } = {}
	local cur, cameFrom, len = start, 0, 0
	local cameFwd = true
	while len < ROUTE_OUT do
		local opts: { number } = {}
		for _, ei in gNodes[cur].edges do
			if ei ~= cameFrom and (cameFrom == 0 or mayTurn(cur, cameFrom, cameFwd, ei)) then
				-- 큰길일수록 차가 많다
				for _ = 1, if gEdges[ei].width >= 13 then 4 elseif gEdges[ei].width >= 9 then 2 else 1 do
					table.insert(opts, ei)
				end
			end
		end
		if #opts == 0 then
			if cameFrom == 0 then
				return nil
			end
			opts = { cameFrom }
		end
		local ei = opts[rng:NextInteger(1, #opts)]
		local e = gEdges[ei]
		local fwd = e.a == cur
		table.insert(seq, { ei, fwd })
		len += e.length
		cur = if fwd then e.b else e.a
		cameFrom, cameFwd = ei, fwd
	end
	local back = if cur == start then {} else shortestPath(cameFrom, cameFwd, start, true)
	if #back == 0 and cur ~= start then
		back = shortestPath(cameFrom, cameFwd, start, false)
	end
	for _, step in back do
		table.insert(seq, step)
	end
	local center: { Vector3 } = {}
	local speeds: { number } = {}
	local widths: { number } = {}
	local schools: { boolean } = {}
	for _, step in seq do
		local e = gEdges[step[1]]
		local n = #e.pts
		for k = 1, n do
			local p = if step[2] then e.pts[k] else e.pts[n + 1 - k]
			if #center == 0 or (p - center[#center]).Magnitude > 0.05 then
				table.insert(center, p)
				table.insert(speeds, e.speed)
				table.insert(widths, e.width)
				table.insert(schools, e.schoolZone)
			end
		end
	end
	if #center < 3 then
		return nil
	end
	local pts, sp, wd, sz = roundCorners(center, speeds, widths, schools)
	pts, sp, wd, sz = dedupeWithMeta(pts, sp, wd, sz)
	local offPts, offSp, offSz = offsetPolylinePerWidth(pts, sp, wd, sz)
	local cum: { number } = { 0 }
	for i = 2, #offPts do
		local v = math.max(2.5, offSp[i - 1])
		cum[i] = cum[i - 1] + (offPts[i] - offPts[i - 1]).Magnitude / v
	end
	return { pts = offPts, cum = cum, total = cum[#cum], schoolMask = offSz }
end

-- ── 한국형 차량 빌드 (Blender MeshTemplates 우선 + 경량 폴백, 바퀴 회전/조향 + 등화) ──
local TRAFFIC_WEIGHTS: { { kind: Vehicles.VehicleKind, weight: number } } = {
	{ kind = "sedan", weight = 22 },
	{ kind = "suv", weight = 19 },
	{ kind = "compact", weight = 13 },
	{ kind = "taxi", weight = 9 },
	{ kind = "crossover", weight = 9 },
	{ kind = "van", weight = 8 },
	{ kind = "compact_box", weight = 5 },
	{ kind = "porter", weight = 6 },
	{ kind = "cargo_box", weight = 5 },
	{ kind = "shuttle", weight = 4 },
}

-- 3D 메시 기반(전용 또는 근접 메시+트림) 차종 중에서 가중 샘플링해
-- 주행 차량에 원시 박스 폴백 없이 10종 동네 차종이 골고루 달리도록 한다.
local function pickKind(seed: number): Vehicles.VehicleKind
	local availTotal = 0
	for _, entry in TRAFFIC_WEIGHTS do
		if Vehicles.hasMesh(entry.kind, 3) then
			availTotal += entry.weight
		end
	end
	if availTotal > 0 then
		local r = seed % availTotal
		local acc = 0
		for _, entry in TRAFFIC_WEIGHTS do
			if Vehicles.hasMesh(entry.kind, 3) then
				acc += entry.weight
				if r < acc then
					return entry.kind
				end
			end
		end
	end
	local r = seed % 100
	local acc = 0
	for _, entry in TRAFFIC_WEIGHTS do
		acc += entry.weight
		if r < acc then
			return entry.kind
		end
	end
	return "sedan"
end

local function makePart(
	parent: Instance,
	name: string,
	sizeM: Vector3,
	col: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?
): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = sizeM * SPM
	p.Color = col
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- 텍스처 메시는 Color 만으로 도색이 바뀌지 않는다. ColorMap 은 실행 중에 쓸 수 없으므로
-- 편집 때 만들어진 주차 차량의 SurfaceAppearance 를 복제해 색만 바꾼다.
local tintDonors: { [string]: SurfaceAppearance } = {}

local function collectTintDonors()
	local district = workspace:FindFirstChild(Config.DistrictFolderName)
	if not district then
		return
	end
	for _, d in district:GetDescendants() do
		if d:IsA("SurfaceAppearance") then
			local mesh = d.Parent
			if mesh and mesh:IsA("MeshPart") and mesh:GetAttribute("Role") == "ParkedCarMesh" then
				tintDonors[mesh.MeshId] = d
			end
		end
	end
end

local function applyPaint(part: BasePart, paint: Color3)
	part.Color = paint
	if part:IsA("MeshPart") then
		local existing = part:FindFirstChildOfClass("SurfaceAppearance")
		if existing then
			existing.Color = paint
		else
			local donor = tintDonors[part.MeshId]
			if donor then
				local sa = donor:Clone()
				sa.Color = paint
				sa.Parent = part
			end
		end
	end
end

local function wheelRoleOf(name: string): WheelRole
	local n = string.lower(name)
	if string.find(n, "wheel_f") ~= nil or string.find(n, "wheelf") ~= nil then
		return "front"
	elseif
		string.find(n, "wheel_r") ~= nil
		or string.find(n, "wheelr") ~= nil
		or string.find(n, "wheels_rear") ~= nil
	then
		return "rear"
	end
	return "none"
end

-- 차량 1대 생성: Blender MeshTemplates.Car_<Kind> 또는 근접 메시+트림 우선 복제·틴트,
-- 없으면 경량 6파트 폴백. 앞 = -Z.
local function buildMovingCar(
	parent: Instance,
	seed: number
): (
	{ Piece },
	BasePart?,
	BasePart,
	BasePart?,
	BasePart?,
	number,
	Vehicles.VehicleKind,
	number,
	number
)
	local kind = pickKind(seed)
	local spec = Vehicles.TYPES[kind]
	local paint = Vehicles.colorForSeed(spec, seed)
	local L, W, H, rr = spec.L, spec.W, spec.H, spec.rr
	local cl = rr * 0.58
	local belt = cl + math.max(0.55, H * 0.44)

	local model = Instance.new("Model")
	model.Name = "Car_" .. kind
	model:SetAttribute("carType", kind)
	model.Parent = parent

	local pieces: { Piece } = {}
	local lampsMesh: BasePart? = nil
	local usedMesh = false

	-- 1) Blender 3D 템플릿(전용 또는 근접 차종 메시 + 전용 트림) 우선 사용
	local tmplName, isExact, fitSizeM = Vehicles.meshTemplateFor(kind, 3)
	if tmplName then
		local folder = ReplicatedStorage:FindFirstChild("MeshTemplates")
		local tmpl = if folder then folder:FindFirstChild(tmplName) else nil
		if tmpl and tmpl:IsA("Model") then
			local clone = tmpl:Clone()
			local _, bbSize = clone:GetBoundingBox()
			local horizMax = math.max(bbSize.X, bbSize.Z)
			if horizMax > 0.05 then
				clone:ScaleTo(clone:GetScale() * ((fitSizeM.Z * SPM) / horizMax))
			end
			MeshTemplates.fitSingleMesh(clone, fitSizeM)
			local newCF, newSize = clone:GetBoundingBox()
			local bottomCenter = newCF.Position - Vector3.new(0, newSize.Y * 0.5, 0)
			local yawAttr = tmpl:GetAttribute("ForwardYawDeg")
			local yawRad = if type(yawAttr) == "number" then math.rad(yawAttr) else 0
			-- 템플릿 앞면은 yaw 적용 후 +Z, 주행 기준(CFrame.lookAt)의 앞은 -Z 이므로 반 바퀴 돌린다
			local rootRef = CFrame.new(bottomCenter) * CFrame.Angles(0, math.pi - yawRad, 0)

			for _, d in clone:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanTouch = false
					d.CanQuery = false
					local n = string.lower(d.Name)
					local isGlassOrWheel = string.find(n, "glass") ~= nil
						or string.find(n, "window") ~= nil
						or string.find(n, "wheel") ~= nil
						or string.find(n, "tire") ~= nil
						or string.find(n, "lamp") ~= nil
						or string.find(n, "trim") ~= nil
						or string.find(n, "mirror") ~= nil
					local isBody = string.find(n, "body") ~= nil or not isGlassOrWheel
					if string.find(n, "lamp") ~= nil then
						lampsMesh = d
					end
					d.CanCollide = isBody
					d.CastShadow = isBody
					if isBody then
						applyPaint(d, paint)
					end
					local localOff = rootRef:ToObjectSpace(d.CFrame)
					d.Parent = model
					table.insert(pieces, {
						part = d,
						offset = localOff,
						wheel = wheelRoleOf(d.Name),
					})
				end
			end
			clone:Destroy()
			usedMesh = #pieces > 0
			-- 차종 구분 트림(택시 갓등, 탑차 적재함, 학원차 경광등·띠)
			for _, trimPart in
				Vehicles.attachVariantTrim(model, spec, CFrame.identity, isExact, true)
			do
				table.insert(pieces, {
					part = trimPart,
					offset = trimPart.CFrame,
					wheel = "none",
				})
			end
			-- 메시의 바퀴는 차체와 한 덩어리라 돌지 않는다. 도는 휠을 덧댄다.
			for _, off in Rims.offsets(kind, fitSizeM) do
				local rim = Rims.clone(kind)
				if rim then
					rim.Parent = model
					table.insert(pieces, {
						part = rim,
						offset = CFrame.new(off.Position * SPM),
						wheel = "rear",
					})
				end
			end
			rr = Rims.tireRadius(kind) or rr
		end
	end

	-- 2) 템플릿 미임포트 시 경량 6파트 폴백(차체 + 유리/적재함 + 바퀴 4)
	if not usedMesh then
		local function addFallback(
			name: string,
			sizeM: Vector3,
			offM: Vector3,
			col: Color3,
			mat: Enum.Material,
			shape: Enum.PartType?,
			wheel: WheelRole,
			collide: boolean,
			shadow: boolean
		)
			local p = makePart(model, name, sizeM, col, mat, shape)
			p.CanCollide = collide
			p.CastShadow = shadow
			table.insert(pieces, {
				part = p,
				offset = CFrame.new(offM * SPM),
				wheel = wheel,
			})
		end

		local bodyH = math.max(0.55, H * 0.44)
		if spec.isTruck then
			local cabL = 1.66
			local bedL = L - cabL - 0.2
			local cabZ = -(L * 0.5 - cabL * 0.5 - 0.1)
			local bedZ = L * 0.5 - bedL * 0.5 - 0.1
			addFallback(
				"Body",
				Vector3.new(W - 0.08, H - cl, cabL),
				Vector3.new(0, cl + (H - cl) * 0.5, cabZ),
				paint,
				Enum.Material.SmoothPlastic,
				nil,
				"none",
				true,
				true
			)
			local cargoH = if spec.boxCargo then H - cl - 0.35 else 0.58
			addFallback(
				"Cargo",
				Vector3.new(W, cargoH, bedL),
				Vector3.new(0, cl + 0.38 + cargoH * 0.5, bedZ),
				if spec.boxCargo then Color3.fromRGB(232, 234, 236) else paint,
				Enum.Material.Metal,
				nil,
				"none",
				true,
				true
			)
		else
			addFallback(
				"Body",
				Vector3.new(W - 0.1, bodyH, L - 0.18),
				Vector3.new(0, cl + bodyH * 0.5, 0),
				paint,
				Enum.Material.SmoothPlastic,
				nil,
				"none",
				true,
				true
			)
			local gh = math.max(0.45, H - (cl + bodyH))
			local gLen = math.max(1.2, L - spec.hood - spec.trunk - 0.45)
			local gZ = (spec.hood - spec.trunk) * 0.35
			addFallback(
				"Glass",
				Vector3.new(W - 0.26, gh, gLen),
				Vector3.new(0, cl + bodyH + gh * 0.5, gZ),
				GLASS_DARK,
				Enum.Material.Glass,
				nil,
				"none",
				false,
				true
			)
		end

		local wf = -(L * 0.5 - spec.ovF)
		local wr = L * 0.5 - spec.ovR
		local wx = W * 0.5 - 0.1
		addFallback(
			"Wheel_FL",
			Vector3.new(0.2, rr * 2, rr * 2),
			Vector3.new(-wx, rr, wf),
			TIRE_COLOR,
			Enum.Material.Rubber,
			Enum.PartType.Cylinder,
			"front",
			false,
			false
		)
		addFallback(
			"Wheel_FR",
			Vector3.new(0.2, rr * 2, rr * 2),
			Vector3.new(wx, rr, wf),
			TIRE_COLOR,
			Enum.Material.Rubber,
			Enum.PartType.Cylinder,
			"front",
			false,
			false
		)
		addFallback(
			"Wheel_RL",
			Vector3.new(0.2, rr * 2, rr * 2),
			Vector3.new(-wx, rr, wr),
			TIRE_COLOR,
			Enum.Material.Rubber,
			Enum.PartType.Cylinder,
			"rear",
			false,
			false
		)
		addFallback(
			"Wheel_RR",
			Vector3.new(0.2, rr * 2, rr * 2),
			Vector3.new(wx, rr, wr),
			TIRE_COLOR,
			Enum.Material.Rubber,
			Enum.PartType.Cylinder,
			"rear",
			false,
			false
		)
	end

	-- 3) 야간 전조등(1파트) + 브레이크등(1파트) + 좌우 방향지시등(2소형 파트)
	local head = makePart(
		model,
		"HeadLamp",
		Vector3.new(W * 0.72, 0.12, 0.04),
		Color3.fromRGB(246, 244, 232),
		Enum.Material.SmoothPlastic,
		nil
	)
	Geometry.nightLight(head, Enum.NormalId.Front, 64, 18, 2.4, Color3.fromRGB(255, 244, 224))
	table.insert(pieces, {
		part = head,
		offset = CFrame.new(Vector3.new(0, belt - 0.14, -(L * 0.5 - 0.04)) * SPM),
		wheel = "none",
	})

	local tail = makePart(
		model,
		"TailLamp",
		Vector3.new(W * 0.72, 0.12, 0.04),
		TAIL_IDLE,
		Enum.Material.Neon,
		nil
	)
	table.insert(pieces, {
		part = tail,
		offset = CFrame.new(Vector3.new(0, belt - 0.12, L * 0.5 - 0.04) * SPM),
		wheel = "none",
	})

	local turnL = makePart(
		model,
		"TurnLampL",
		Vector3.new(0.14, 0.1, 0.05),
		SIGNAL_OFF,
		Enum.Material.SmoothPlastic,
		nil
	)
	table.insert(pieces, {
		part = turnL,
		offset = CFrame.new(Vector3.new(-(W * 0.44), belt - 0.16, L * 0.5 - 0.03) * SPM),
		wheel = "none",
	})
	local turnR = makePart(
		model,
		"TurnLampR",
		Vector3.new(0.14, 0.1, 0.05),
		SIGNAL_OFF,
		Enum.Material.SmoothPlastic,
		nil
	)
	table.insert(pieces, {
		part = turnR,
		offset = CFrame.new(Vector3.new(W * 0.44, belt - 0.16, L * 0.5 - 0.03) * SPM),
		wheel = "none",
	})

	-- 메시 차량은 등화가 텍스처에 그려져 있다. 막대 파트는 켜질 때만 보인다(updateLamps).
	if usedMesh then
		head.Transparency = 1
		tail.Transparency = 1
		turnL.Transparency = 1
		turnR.Transparency = 1
	end

	return pieces, lampsMesh, tail, turnL, turnR, rr, kind, W * 0.5, L * 0.5
end

-- ── 런타임 상태 & 재사용 공간 해시 버퍼 (할당 0건) ────────
local started = false
local rootFolder: Folder? = nil
local hbConn: RBXScriptConnection? = nil
local barrierConn: RBXScriptConnection? = nil
local cars: { Car } = {}
local gateBarriers: { GateBarrierRec } = {}
local allParts: { BasePart } = {}
local frameCFrames: { CFrame } = {}
local carPos: { Vector3 } = {}
local carDir: { Vector3 } = {}
local carInSchool: { boolean } = {}
local blockedBy: { number } = {}
local gridCells: { [number]: { number } } = {}
local activeGridKeys: { number } = {}

local function clearGrid()
	for i = 1, #activeGridKeys do
		local k = activeGridKeys[i]
		local cell = gridCells[k]
		if cell then
			table.clear(cell)
		end
	end
	table.clear(activeGridKeys)
end

local function addToGrid(key: number, carIdx: number)
	local cell = gridCells[key]
	if not cell then
		cell = {}
		gridCells[key] = cell
	end
	if #cell == 0 then
		table.insert(activeGridKeys, key)
	end
	table.insert(cell, carIdx)
end

local function setup(folder: Instance)
	buildGraph()
	local meets: { Vector3 } = {}
	for _, n in gNodes do
		if #n.edges >= 3 then
			table.insert(meets, n.pos)
		end
	end
	Signals.start(meets)
	table.clear(cars)
	table.clear(allParts)
	table.clear(frameCFrames)
	table.clear(carPos)
	table.clear(carDir)
	table.clear(carInSchool)
	table.clear(blockedBy)

	local rng = Random.new(20261226)
	local scene1Starts: { number } = {}
	local allStarts: { number } = {}
	for i, n in gNodes do
		if #n.edges >= 2 then
			table.insert(allStarts, i)
			if n.pos.X >= 55 and n.pos.X <= 185 and n.pos.Z >= -115 and n.pos.Z <= 115 then
				table.insert(scene1Starts, i)
			end
		end
	end

	collectTintDonors()

	local tries = 0
	while #cars < MAX_CAR_POOL and tries < MAX_CAR_POOL * 4 and #allStarts > 0 do
		tries += 1
		local useScene1 = #scene1Starts > 0 and (#cars < 16 or tries % 3 == 0)
		local pool = if useScene1 then scene1Starts else allStarts
		local startNode = pool[rng:NextInteger(1, #pool)]
		local track = buildCarTrack(rng, startNode)
		if track and track.total > 30 then
			local pieces, lampsMesh, tail, turnL, turnR, rr, kind, halfW, halfL =
				buildMovingCar(folder, rng:NextInteger(0, 99999))
			table.insert(cars, {
				kind = kind,
				halfW = halfW,
				halfL = halfL,
				speedMps = 0,
				pieces = pieces,
				lampsMesh = lampsMesh,
				tailLamp = tail,
				turnLampL = turnL,
				turnLampR = turnR,
				track = track,
				t = rng:NextNumber() * track.total,
				speedScale = 1,
				state = "cruise",
				wheelSpinRad = 0,
				wheelRadiusM = rr,
				steerRad = 0,
				turnDir = 0,
				meshLamps = tail.Transparency == 1,
				braking = false,
				blinkPhase = false,
				nightLampsOn = false,
				y = 0.2,
				hidden = false,
			})
		end
	end

	for _, car in cars do
		for _, piece in car.pieces do
			table.insert(allParts, piece.part)
			table.insert(frameCFrames, PARK_HIDDEN_CF)
		end
	end
	print(
		string.format(
			"[ro] traffic: %d Korean vehicles, %d crosswalks, graph %d nodes / %d edges",
			#cars,
			#crosswalks,
			#gNodes,
			#gEdges
		)
	)
end

local function playerPositionM(): Vector3?
	local lp = Players.LocalPlayer
	local char = lp and lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position / SPM
	end
	return nil
end

local function cameraPositionM(): Vector3?
	local cam = workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position / SPM
	end
	return nil
end

local function registerGateBarrier(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	for _, rec in gateBarriers do
		if rec.part == inst then
			return
		end
	end
	table.insert(gateBarriers, {
		part = inst,
		closedCF = inst.CFrame,
		posM = inst.Position / SPM,
		openAlpha = 0,
	})
end

local function stepGateBarriers(dt: number, me: Vector3?, activeCap: number)
	if #gateBarriers == 0 then
		return
	end
	for i = #gateBarriers, 1, -1 do
		local rec = gateBarriers[i]
		if not rec.part.Parent then
			table.remove(gateBarriers, i)
		else
			local wantOpen = false
			if me and (flat(me - rec.posM)).Magnitude < 9.5 then
				wantOpen = true
			else
				for ci = 1, activeCap do
					local cp = carPos[ci]
					if cp and (flat(cp - rec.posM)).Magnitude < 10.5 then
						wantOpen = true
						break
					end
				end
			end
			local target = if wantOpen then 1 else 0
			local nextA = rec.openAlpha + (target - rec.openAlpha) * math.min(1, dt * 3.8)
			if math.abs(nextA - rec.openAlpha) > 1e-3 then
				rec.openAlpha = nextA
				local halfLen = rec.part.Size.X * 0.5
				local pivot = rec.closedCF * CFrame.new(-halfLen, 0, 0)
				rec.part.CFrame = pivot
					* CFrame.Angles(0, 0, math.rad(82 * nextA))
					* CFrame.new(halfLen, 0, 0)
			end
		end
	end
end

local function updateLamps(
	car: Car,
	braking: boolean,
	turnDir: number,
	blinkOn: boolean,
	isNight: boolean
)
	if car.lampsMesh and car.nightLampsOn ~= isNight then
		car.nightLampsOn = isNight
		car.lampsMesh.Material = if isNight then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
	if car.braking ~= braking then
		car.braking = braking
		car.tailLamp.Color = if braking then TAIL_BRAKE else TAIL_IDLE
		car.tailLamp.Transparency = if car.meshLamps and not braking then 1 else 0
	end
	local wantL = turnDir < 0 and blinkOn
	local wantR = turnDir > 0 and blinkOn
	if car.turnDir ~= turnDir or car.blinkPhase ~= blinkOn then
		car.turnDir = turnDir
		car.blinkPhase = blinkOn
		if car.turnLampL then
			car.turnLampL.Color = if wantL then SIGNAL_ON else SIGNAL_OFF
			car.turnLampL.Transparency = if car.meshLamps and not wantL then 1 else 0
			car.turnLampL.Material = if wantL
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
		end
		if car.turnLampR then
			car.turnLampR.Color = if wantR then SIGNAL_ON else SIGNAL_OFF
			car.turnLampR.Transparency = if car.meshLamps and not wantR then 1 else 0
			car.turnLampR.Material = if wantR
				then Enum.Material.Neon
				else Enum.Material.SmoothPlastic
		end
	end
end

-- 멀리 숨은 차를 플레이어 둘레의 길로 옮겨 온다. 눈앞에서 나타나지 않게 먼 고리 안,
-- 또는 카메라 등 뒤에만 놓고, 다른 차와 간격이 없으면 다음 차례로 미룬다.
local rehomeAt = 0
local function rehome(camM: Vector3, reach: number, activeCap: number)
	rehomeAt = rehomeAt % activeCap + 1
	local pos = carPos[rehomeAt]
	if not pos or (flat(pos - camM)).Magnitude < reach + 15 then
		return
	end
	local near = 0
	for i = 1, activeCap do
		if carPos[i] and (flat(carPos[i] - camM)).Magnitude < reach then
			near += 1
		end
	end
	if near >= NEAR_CARS then
		return
	end
	local camera = workspace.CurrentCamera
	local look = if camera then flat(camera.CFrame.LookVector) else Vector3.zero
	local car = cars[rehomeAt]
	for _ = 1, 5 do
		local t = math.random() * car.track.total
		local at = sample(car.track, t)
		local rel = flat(at - camM)
		local far = rel.Magnitude
		if far < reach - 5 and (far > reach * 0.72 or (far > 45 and rel:Dot(look) < 0)) then
			local free = true
			for i = 1, activeCap do
				if i ~= rehomeAt and carPos[i] and (carPos[i] - at).Magnitude < 14 then
					free = false
					break
				end
			end
			if free then
				car.t = t
				return
			end
		end
	end
end

local function step(dt: number)
	if #cars == 0 then
		return
	end
	local safeDt = math.clamp(dt, 0, 0.08)
	local now = os.clock()
	local isNight = DayCycle.isNight(Lighting.ClockTime)
	local blinkOn = (math.floor(now * 2.4) % 2) == 0
	local me = playerPositionM()
	local camM = cameraPositionM() or me
	local lim = Quality.limits()
	local activeCap = math.min(#cars, lim.maxCars)
	local signalNow = Signals.now()
	local animDist2 = lim.carAnimDistM * lim.carAnimDistM
	local idx = 0

	if camM and activeCap > 0 then
		rehome(camM, lim.carAnimDistM, activeCap)
	end
	clearGrid()
	for i = 1, activeCap do
		local car = cars[i]
		local tr = car.track
		local t = car.t % tr.total
		local pos, inSchool = sample(tr, t)
		local ahead = sample(tr, (t + 0.35) % tr.total)
		local behind = sample(tr, (t - 0.35) % tr.total)
		local d = flat(ahead - behind)
		local dir = if d.Magnitude > 1e-3 then d.Unit else (carDir[i] or Vector3.new(0, 0, -1))
		carPos[i], carDir[i], carInSchool[i] = pos, dir, inSchool
		local key = math.floor(pos.X / 20) * 4096 + math.floor(pos.Z / 20)
		addToGrid(key, i)
	end

	-- 상태 전이 판정 (yield_player / yield_cross / yield_car / school_slow / cruise)
	for i = 1, activeCap do
		local pos, dir = carPos[i], carDir[i]
		local side = rightOf(dir)
		blockedBy[i] = 0

		if me then
			local rel = flat(me - pos)
			local fwd = rel:Dot(dir)
			if fwd > 0 and fwd < BLOCK_AHEAD and math.abs(rel:Dot(side)) < BLOCK_LATERAL then
				blockedBy[i] = -1
			end
		end

		if blockedBy[i] == 0 and Signals.mustStop(pos, dir, signalNow) then
			blockedBy[i] = -3
		end

		if blockedBy[i] == 0 then
			for _, cw in crosswalks do
				local rel = flat(cw.pos - pos)
				local fwd = rel:Dot(dir)
				if
					fwd > CROSS_STOP_MIN
					and fwd < CROSS_STOP_MAX
					and math.abs(rel:Dot(side)) < CROSS_LAT_MAX
				then
					local playerAtCross = me ~= nil
						and (flat((me :: Vector3) - cw.pos)).Magnitude <= cw.radius + 1.5
					local pedAtCross = CrossingState.isOccupied(cw.pos.X, cw.pos.Z, cw.radius, now)
					if playerAtCross or pedAtCross then
						blockedBy[i] = -2
						break
					end
				end
			end
		end

		if blockedBy[i] == 0 then
			local cx, cz = math.floor(pos.X / 20), math.floor(pos.Z / 20)
			for gx = cx - 1, cx + 1 do
				for gz = cz - 1, cz + 1 do
					local cell = gridCells[gx * 4096 + gz]
					if cell then
						for k = 1, #cell do
							local j = cell[k]
							if j ~= i and blockedBy[i] == 0 then
								local rel = carPos[j] - pos
								local fwd = rel:Dot(dir)
								if
									fwd > 0.5
									and fwd < FOLLOW_GAP
									and math.abs(rel:Dot(side)) < FOLLOW_LATERAL
									and dir:Dot(carDir[j]) > -0.3
								then
									blockedBy[i] = j
								end
							end
						end
					end
				end
			end
		end
	end

	for i, car in cars do
		if i > activeCap then
			car.hidden = true
			for _ in car.pieces do
				idx += 1
				frameCFrames[idx] = PARK_HIDDEN_CF
			end
			continue
		end

		local j = blockedBy[i]
		if j > 0 and blockedBy[j] == i and i < j then
			j = 0
		end

		local targetScale = 1.0
		if j == -1 then
			car.state = "yield_player"
			targetScale = 0
		elseif j == -2 then
			car.state = "yield_cross"
			targetScale = 0
		elseif j == -3 then
			car.state = "red_light"
			targetScale = 0
		elseif j > 0 then
			car.state = "yield_car"
			targetScale = 0
		elseif carInSchool[i] then
			car.state = "school_slow"
			local pos, dir = carPos[i], carDir[i]
			for _, cw in crosswalks do
				if cw.schoolZone then
					local rel = flat(cw.pos - pos)
					local fwd = rel:Dot(dir)
					if
						fwd > 0
						and fwd < CROSS_SLOW_DIST
						and math.abs(rel:Dot(rightOf(dir))) < 5
					then
						targetScale = 0.68
						break
					end
				end
			end
		else
			car.state = "cruise"
		end

		if targetScale < car.speedScale then
			car.speedScale = math.max(targetScale, car.speedScale - safeDt * 2.6)
		else
			car.speedScale = math.min(targetScale, car.speedScale + safeDt * 1.25)
		end

		local prevPos = carPos[i]
		car.t = (car.t + safeDt * car.speedScale) % car.track.total
		local nextPos = sample(car.track, car.t)
		local movedM = (flat(nextPos - prevPos)).Magnitude
		if safeDt > 1e-4 and movedM < 4 then
			car.speedMps = math.clamp(movedM / safeDt, 0, 22)
		elseif safeDt <= 1e-4 then
			car.speedMps = 0
		end
		if car.wheelRadiusM > 0.05 then
			car.wheelSpinRad = (car.wheelSpinRad + movedM / car.wheelRadiusM) % (math.pi * 2)
		end

		-- 전방 1.8초 예측 방향 비교로 조향각·방향지시등 판정
		local pos, dir = carPos[i], carDir[i]
		local lookAhead = sample(car.track, (car.t + 1.8) % car.track.total)
		local fwdVec = flat(lookAhead - pos)
		local targetSteer = 0
		local turnDir = 0
		if fwdVec.Magnitude > 0.4 then
			local u = fwdVec.Unit
			local crossY = dir.X * u.Z - dir.Z * u.X -- >0 우회전, <0 좌회전
			targetSteer = math.clamp(-crossY * 0.9, -0.45, 0.45)
			if crossY > 0.22 then
				turnDir = 1
			elseif crossY < -0.22 then
				turnDir = -1
			end
		end
		car.steerRad += (targetSteer - car.steerRad) * math.min(1, safeDt * 8)

		local braking = car.speedScale < 0.72 or j ~= 0
		updateLamps(car, braking, turnDir, blinkOn, isNight)

		local farAway = false
		if camM then
			local dx = pos.X - camM.X
			local dz = pos.Z - camM.Z
			farAway = dx * dx + dz * dz > animDist2
		end
		car.hidden = farAway

		if farAway then
			for _ in car.pieces do
				idx += 1
				frameCFrames[idx] = PARK_HIDDEN_CF
			end
		else
			local root = CFrame.lookAt(
				Vector3.new(pos.X, car.y, pos.Z) * SPM,
				Vector3.new(pos.X + dir.X, car.y, pos.Z + dir.Z) * SPM
			)
			local spinCF = CFrame.Angles(-car.wheelSpinRad, 0, 0)
			local frontWheelCF = CFrame.Angles(0, car.steerRad, 0) * spinCF
			for _, piece in car.pieces do
				idx += 1
				if piece.wheel == "front" then
					frameCFrames[idx] = root * piece.offset * frontWheelCF
				elseif piece.wheel == "rear" then
					frameCFrames[idx] = root * piece.offset * spinCF
				else
					frameCFrames[idx] = root * piece.offset
				end
			end
		end
	end

	workspace:BulkMoveTo(allParts, frameCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	stepGateBarriers(safeDt, me, activeCap)
end

-- 보행자(Crowd)가 프레임당 할당 0건으로 주행 차량 위치·속도를 읽을 수 있는 스칼라 내보내기 API.
function Traffic.writeHazards(
	outX: { number },
	outZ: { number },
	outVx: { number },
	outVz: { number },
	outSpeed: { number },
	outFx: { number },
	outFz: { number },
	outHalfW: { number },
	outHalfL: { number },
	outIsPlayer: { boolean },
	startIdx: number,
	maxCap: number
): number
	local n = startIdx
	for i = 1, #cars do
		if n >= maxCap then
			break
		end
		local car = cars[i]
		if not car.hidden then
			local pos = carPos[i]
			local dir = carDir[i]
			if pos and dir then
				local spd = car.speedMps
				n += 1
				outX[n] = pos.X
				outZ[n] = pos.Z
				outFx[n] = dir.X
				outFz[n] = dir.Z
				outVx[n] = dir.X * spd
				outVz[n] = dir.Z * spd
				outSpeed[n] = spd
				outHalfW[n] = car.halfW
				outHalfL[n] = car.halfL
				outIsPlayer[n] = false
			end
		end
	end
	return n
end

function Traffic.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	Quality.startMonitor()

	local folder = Instance.new("Folder")
	folder.Name = "TrafficLocal"
	folder.Parent = workspace
	rootFolder = folder

	-- 연석 평행주차(CurbParkedVehicles)는 서버 DriveService.start 가 단일 소유·복제하므로
	-- 클라이언트 Traffic.start 에서 중복 로컬 사본을 만들지 않는다.

	for _, b in CollectionService:GetTagged(GATE_BARRIER_TAG) do
		registerGateBarrier(b)
	end
	barrierConn = CollectionService:GetInstanceAddedSignal(GATE_BARRIER_TAG)
		:Connect(registerGateBarrier)

	setup(folder)
	step(0)
	hbConn = RunService.Heartbeat:Connect(step)
end

function Traffic.stop()
	if not started then
		return
	end
	started = false
	if hbConn then
		hbConn:Disconnect()
		hbConn = nil
	end
	if barrierConn then
		barrierConn:Disconnect()
		barrierConn = nil
	end
	if rootFolder then
		rootFolder:Destroy()
		rootFolder = nil
	end
	table.clear(cars)
	table.clear(gateBarriers)
	table.clear(allParts)
	table.clear(frameCFrames)
	clearGrid()
end

return Traffic
