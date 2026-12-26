--!strict
-- 빌드 후 기하 감사 + 차도 안 시설물 정리 (Stage 1 게이트, 2026-12-17).
-- GeometryAudit.clearRoadway(folder): 기둥·표지·신호등이 차도(Street Asphalt / RoadNet RoadAsphalt·RoadJoint) 위에 서 있으면 제거.
--   판정: 기둥 밑동 XZ 에서 아래로 레이캐스트(대상: 차도·보도·연석). 처음 맞는 면이 차도면 위반.
--   제거 단위: 기둥이 속한 작은 Model(파트 60개 이하) 전체, 아니면 기둥과 그 위 1.6m 안의 부속(같은 접두 이름).
-- GeometryAudit.trimWalks(folder): 교차로·옆길 입구를 가로지르거나 교차로 안에서 X 자로 겹친 보도·연석 구간을 잘라낸다(Street·Streetscape 공통 후처리).
-- GeometryAudit.run(folder, topoReport): 숫자 집계(로그 + District 속성).
--   sidewalkOnRoad: 보도·연석 파트가 다른 도로의 차도와 겹치는 수(교차로를 가로지르는 보도)
--   poleInRoad: 차도 위 기둥 수(정리 후 0 이어야 함)
--   seamGaps: Street 구간 이음매 단차(> 5cm) 수 (StreetTopology 보고)
--   lineThroughJunction: 중앙선 파트가 다른 도로 차도 한가운데(교차로)를 지나는 수

local Config = require(script.Parent.Parent.Parent.Config)

local GeometryAudit = {}

local SPM = Config.StudsPerMeter
-- CadastralAsphalt(연속지적도 지목 '도')는 보도·가로수·전주를 포함하는 전체 도로부지이므로
-- 차도 침범 감사(ROAD_NAMES)에서는 제외하고, 실제 차도(Asphalt/RoadAsphalt/RoadJoint)만 검사한다.
local ROAD_NAMES: { [string]: boolean } = { Asphalt = true, RoadAsphalt = true, RoadJoint = true }
local WALK_NAMES: { [string]: boolean } = { Sidewalk = true, Curb = true }
local WALK_ROLES: { [string]: boolean } = {
	SidewalkPaving = true,
	SidewalkBand = true,
	SidewalkEdgeBand = true,
	Curb = true,
	CurbCracked = true,
	CurbChipped = true,
	CurbLowered = true,
	CurbRampPaving = true,
	TactilePaving = true,
}

local function isRoad(p: BasePart): boolean
	return ROAD_NAMES[p.Name] == true
end
local function isWalk(p: BasePart): boolean
	local role = p:GetAttribute("Role")
	return WALK_NAMES[p.Name] == true or (type(role) == "string" and WALK_ROLES[role] == true)
end

local POLE_PAT = { "pole", "post", "signal", "mast", "lamp" }
-- 월드 축 기준 외곽 크기(원통은 축이 X 라서 Size.Y 만 보면 놓친다)
local function worldExtents(p: BasePart): (number, number, number)
	local cf, s = p.CFrame, p.Size
	local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
	local ex = math.abs(rx.X) * s.X + math.abs(ry.X) * s.Y + math.abs(rz.X) * s.Z
	local ey = math.abs(rx.Y) * s.X + math.abs(ry.Y) * s.Y + math.abs(rz.Y) * s.Z
	local ez = math.abs(rx.Z) * s.X + math.abs(ry.Z) * s.Y + math.abs(rz.Z) * s.Z
	return ex, ey, ez
end
local function isPole(p: BasePart): boolean
	local ex, ey, ez = worldExtents(p)
	if ey < 2.2 * SPM or math.max(ex, ez) > 0.8 * SPM then
		return false
	end
	local role = p:GetAttribute("Role")
	local nm = string.lower((if type(role) == "string" then role .. "|" else "") .. p.Name)
	for _, k in POLE_PAT do
		if string.find(nm, k, 1, true) then
			return true
		end
	end
	return false
end

local function collect(folder: Instance)
	local roads, walks, poles, lines = {}, {}, {}, {}
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			if isRoad(d) then
				table.insert(roads, d)
			elseif isWalk(d) then
				table.insert(walks, d)
			elseif d.Name == "CenterLine" or d.Name == "RoadLine" then
				table.insert(lines, d)
			elseif isPole(d) then
				table.insert(poles, d)
			end
		end
	end
	return roads, walks, poles, lines
end

local function roadModel(p: Instance): Instance?
	local cur = p.Parent
	while cur and not cur:IsA("Model") do
		cur = cur.Parent
	end
	return cur
end

local function firstHitIsRoad(x: number, z: number, include: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include
	local res = workspace:Raycast(Vector3.new(x, 6 * SPM, z), Vector3.new(0, -10 * SPM, 0), params)
	return res ~= nil and isRoad(res.Instance :: BasePart)
end

-- 보도·연석이 교차로/옆길 입구를 가로지르는지 표본 검사.
-- 파트 긴 축을 0.5m 간격으로 훑어, (파트 밑) 과 (양옆 바깥 0.6m) 세 점 모두 차도면 '입구 가로지름'.
-- 길 끝 과주행(도로 끝이 보도 밑으로 조금 들어간 것)은 바깥쪽에 차도가 없어 위반이 아니다.
local function walkAxis(w: BasePart): (Vector3, number, Vector3, number)
	local cf = w.CFrame
	if w.Size.X >= w.Size.Z then
		return cf.RightVector, w.Size.X, cf.LookVector, w.Size.Z
	end
	return cf.LookVector, w.Size.Z, cf.RightVector, w.Size.X
end

local function roadBelow(pt: Vector3, rp: RaycastParams): boolean
	return workspace:Raycast(Vector3.new(pt.X, 4 * SPM, pt.Z), Vector3.new(0, -8 * SPM, 0), rp)
		~= nil
end

local function violations(w: BasePart, rp: RaycastParams): ({ boolean }, number, number)
	local axis, len, lat, thick = walkAxis(w)
	local step = 0.5 * SPM
	local n = math.max(1, math.floor(len / step + 0.5))
	local off = thick / 2 + 0.6 * SPM
	local flags = {}
	local count = 0
	for i = 0, n do
		local a = -len / 2 + len * i / n
		local c = w.Position + axis * a
		local v = roadBelow(c, rp) and roadBelow(c + lat * off, rp) and roadBelow(c - lat * off, rp)
		flags[i + 1] = v
		if v then
			count += 1
		end
	end
	return flags, n, count
end

local function roadParams(roads: { BasePart }): RaycastParams
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = roads
	return rp
end

-- 위반 구간만 잘라내고 나머지는 같은 파트를 복제·축소해 남긴다. 반환: 손댄 파트 수, 잘라낸 길이(m)
local function trimWalksOnce(folder: Instance): (number, number)
	local roads, walks = collect(folder)
	local rp = roadParams(roads)
	local touched, cutLen = 0, 0
	for _, w in walks do
		local flags, n, count = violations(w, rp)
		if count > 0 then
			touched += 1
			local axis, len = walkAxis(w)
			local pad = 0.3 * SPM
			-- 위반 표본 → 잘라낼 구간 [a-pad-step/2, a+pad+step/2]
			local cuts = {}
			for i = 0, n do
				if flags[i + 1] then
					local a = -len / 2 + len * i / n
					table.insert(cuts, { a - pad - len / n / 2, a + pad + len / n / 2 })
				end
			end
			local keep = {}
			local cur = -len / 2
			for _, c in cuts do
				if c[1] > cur then
					table.insert(keep, { cur, math.min(c[1], len / 2) })
				end
				cur = math.max(cur, c[2])
			end
			if cur < len / 2 then
				table.insert(keep, { cur, len / 2 })
			end
			local kept = 0
			for _, k in keep do
				local l = k[2] - k[1]
				if l >= 0.3 * SPM then
					local piece = w:Clone()
					local isX = w.Size.X >= w.Size.Z
					piece.Size = if isX
						then Vector3.new(l, w.Size.Y, w.Size.Z)
						else Vector3.new(w.Size.X, w.Size.Y, l)
					piece.CFrame = w.CFrame + axis * ((k[1] + k[2]) / 2)
					piece.Parent = w.Parent
					kept += l
				end
			end
			cutLen += (len - kept) / SPM
			w:Destroy()
		end
	end
	return touched, cutLen
end

-- 차선(노면 선) 후처리: 횡단보도 위·다른 도로 차도(교차로 상자) 위를 지나는 구간을 잘라낸다.
local LINE_NAMES: { [string]: boolean } = { RoadLine = true, CenterLine = true, EdgeLine = true }
local LINE_ROLES: { [string]: boolean } =
	{ CenterLineYellow = true, LaneLine = true, EdgeLine = true }
local function isLine(p: BasePart): boolean
	local role = p:GetAttribute("Role")
	return LINE_NAMES[p.Name] == true or (type(role) == "string" and LINE_ROLES[role] == true)
end
local function isCrosswalk(p: BasePart): boolean
	local role = p:GetAttribute("Role")
	local nm = string.lower(p.Name .. "|" .. (if type(role) == "string" then role else ""))
	return string.find(nm, "crosswalk", 1, true) ~= nil or string.find(nm, "zebra", 1, true) ~= nil
end

function GeometryAudit.trimLines(folder: Instance): (number, number)
	local lines, cross, roads = {}, {}, {}
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			if isLine(d) then
				table.insert(lines, d)
			elseif isCrosswalk(d) then
				table.insert(cross, d)
			elseif isRoad(d) then
				table.insert(roads, d)
			end
		end
	end
	local cp = RaycastParams.new()
	cp.FilterType = Enum.RaycastFilterType.Include
	cp.FilterDescendantsInstances = cross
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = roads
	local touched, cutLen = 0, 0
	for _, l in lines do
		local own = roadModel(l)
		local axis, len = walkAxis(l)
		local step = 0.5 * SPM
		local n = math.max(1, math.floor(len / step + 0.5))
		local bad = {}
		local any = false
		for i = 0, n do
			local a = -len / 2 + len * i / n
			local c = l.Position + axis * a
			local from = Vector3.new(c.X, 4 * SPM, c.Z)
			local v = false
			-- 횡단보도 줄무늬 사이 틈까지 잡도록 ±0.5m 세 점
			for _, dz in { -0.5, 0, 0.5 } do
				local q = from + axis * dz * SPM
				if workspace:Raycast(q, Vector3.new(0, -8 * SPM, 0), cp) then
					v = true
				end
			end
			if not v and own then -- RoadNet 차선이 학교 둘레 Street 차도(교차로) 위로 올라온 것도 자른다
				local h = workspace:Raycast(from, Vector3.new(0, -8 * SPM, 0), rp)
				if h and roadModel(h.Instance) ~= own and h.Instance.Name == "Asphalt" then
					v = true
				end
			end
			bad[i + 1] = v
			any = any or v
		end
		if any then
			touched += 1
			local keep, cur, kept = {}, -len / 2, 0
			for i = 0, n do
				if bad[i + 1] then
					local a = -len / 2 + len * i / n
					local c1, c2 = a - step, a + step
					if c1 > cur then
						table.insert(keep, { cur, c1 })
					end
					cur = math.max(cur, c2)
				end
			end
			if cur < len / 2 then
				table.insert(keep, { cur, len / 2 })
			end
			for _, k in keep do
				local ln = k[2] - k[1]
				if ln >= 0.4 * SPM then
					local piece = l:Clone()
					local isX = l.Size.X >= l.Size.Z
					piece.Size = if isX
						then Vector3.new(ln, l.Size.Y, l.Size.Z)
						else Vector3.new(l.Size.X, l.Size.Y, ln)
					piece.CFrame = l.CFrame + axis * ((k[1] + k[2]) / 2)
					piece.Parent = l.Parent
					kept += ln
				end
			end
			cutLen += (len - kept) / SPM
			l:Destroy()
		end
	end
	return touched, cutLen
end

-- 표본 경계 잔여(잘린 조각 끝이 위반 구간에 0.5m 미만 걸침)를 잡으려고 최대 3회 반복
function GeometryAudit.trimWalks(folder: Instance): (number, number)
	local touched, cut = 0, 0
	for _ = 1, 3 do
		local t1, c1 = trimWalksOnce(folder)
		touched += t1
		cut += c1
		if t1 == 0 then
			break
		end
	end
	return touched, cut
end

function GeometryAudit.clearRoadway(folder: Instance): number
	local roads, walks, poles = collect(folder)
	local include: { Instance } = {}
	for _, r in roads do
		table.insert(include, r)
	end
	for _, w in walks do
		table.insert(include, w)
	end
	local removed = 0
	for _, pole in poles do
		if pole.Parent then
			local _, ey = worldExtents(pole)
			local bottom = pole.Position - Vector3.new(0, ey / 2, 0)
			if firstHitIsRoad(bottom.X, bottom.Z, include) then
				local m = roadModel(pole)
				if m and m ~= folder and m.Parent ~= nil and #m:GetDescendants() <= 60 then
					m:Destroy()
				else
					local prefix = string.sub(pole.Name, 1, 4)
					local px, pz = pole.Position.X, pole.Position.Z
					for _, s in (pole.Parent :: Instance):GetChildren() do
						if
							s ~= pole
							and s:IsA("BasePart")
							and string.sub(s.Name, 1, 4) == prefix
						then
							local dx, dz = s.Position.X - px, s.Position.Z - pz
							if math.sqrt(dx * dx + dz * dz) < 1.6 * SPM then
								s:Destroy()
							end
						end
					end
					pole:Destroy()
				end
				removed += 1
			end
		end
	end
	return removed
end

-- 2026-12-17 DetailProps 등 건물 부착 소품이 차도 위(지상 6m 이하)에 떠 있거나 박힌 것: 하위 모델 단위로 제거
local function propsOverRoad(folder: Instance, rp: RaycastParams): { BasePart }
	local out = {}
	for _, m in folder:GetDescendants() do
		if m:IsA("Model") and m.Name == "DetailProps" then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Position.Y < 6 * SPM then
					local r = workspace:Raycast(
						Vector3.new(p.Position.X, 30 * SPM, p.Position.Z),
						Vector3.new(0, -40 * SPM, 0),
						rp
					)
					if r then
						table.insert(out, p)
					end
				end
			end
		end
	end
	return out
end

function GeometryAudit.clearProps(folder: Instance): number
	local roads = collect(folder)
	local rp = roadParams(roads)
	local n = 0
	for _, p in propsOverRoad(folder, rp) do
		if p.Parent then
			local par = p.Parent
			if par:IsA("Model") and par.Name ~= "DetailProps" then
				for _, q in par:GetDescendants() do
					if q:IsA("BasePart") then
						n += 1
					end
				end
				par:Destroy()
			else
				p:Destroy()
				n += 1
			end
		end
	end
	return n
end

function GeometryAudit.run(folder: Instance, topo: any?): { [string]: number }
	local roads, walks, poles, lines = collect(folder)
	local include: { Instance } = {}
	for _, r in roads do
		table.insert(include, r)
	end
	for _, w in walks do
		table.insert(include, w)
	end
	-- 입구 가로지름(교차로 안으로 들어간 보도·연석) — 게이트 지표
	local crossingWalks = 0
	do
		local rp = roadParams(roads)
		for _, w in walks do
			local _, _, c = violations(w, rp)
			if c > 0 then
				crossingWalks += 1
			end
		end
	end
	-- 보도 × 남의 차도 겹침(정보용: 길 끝 과주행 포함)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = roads
	local sidewalkOnRoad = 0
	local firstOverlap = nil :: string?
	for _, w in walks do
		local shrink = Vector3.new(
			math.max(w.Size.X - 0.4 * SPM, 0.05),
			0.05,
			math.max(w.Size.Z - 0.4 * SPM, 0.05)
		)
		local hits = workspace:GetPartBoundsInBox(
			w.CFrame * CFrame.new(0, -w.Size.Y / 2 + 0.06, 0),
			shrink,
			op
		)
		local own = roadModel(w)
		for _, h in hits do
			if roadModel(h) ~= own then
				sidewalkOnRoad += 1
				if not firstOverlap then
					local p = w.Position / SPM
					firstOverlap = string.format(
						"%s@(%.0f,%.0f)m in %s over %s",
						w.Name,
						p.X,
						p.Z,
						own and own.Name or "?",
						(roadModel(h) :: any) and (roadModel(h) :: any).Name or "?"
					)
				end
				break
			end
		end
	end
	-- 차도 위 기둥
	local poleInRoad = 0
	for _, pole in poles do
		local _, eyb = worldExtents(pole)
		local b = pole.Position - Vector3.new(0, eyb / 2, 0)
		if firstHitIsRoad(b.X, b.Z, include) then
			poleInRoad += 1
		end
	end
	-- 중앙선이 다른 도로 차도 위를 지나는가(중점 아래 첫 면이 다른 모델의 차도)
	local lineThroughJunction = 0
	local lp = RaycastParams.new()
	lp.FilterType = Enum.RaycastFilterType.Include
	lp.FilterDescendantsInstances = roads
	for _, l in lines do
		local own = roadModel(l)
		local res = workspace:Raycast(l.Position + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), lp)
		if res and roadModel(res.Instance) ~= own and res.Instance.Name == "Asphalt" then
			lineThroughJunction += 1
		end
	end
	local out = {
		walkCrossingRoad = crossingWalks,
		sidewalkOnRoad = sidewalkOnRoad,
		poleInRoad = poleInRoad,
		seamGaps = if topo then topo.seamGaps else -1,
		lineThroughJunction = lineThroughJunction,
		propsOnRoad = #propsOverRoad(folder, roadParams(roads)),
		roadParts = #roads,
		walkParts = #walks,
		poles = #poles,
	}
	for k, v in out do
		folder:SetAttribute("audit_" .. k, v)
	end
	if firstOverlap then
		folder:SetAttribute("audit_firstOverlap", firstOverlap)
	end
	print(
		string.format(
			"[GeometryAudit] walkCrossingRoad=%d sidewalkOnRoad(info)=%d poleInRoad=%d seamGaps=%d lineThroughJunction=%d (roads=%d walks=%d poles=%d)",
			out.walkCrossingRoad,
			out.sidewalkOnRoad,
			out.poleInRoad,
			out.seamGaps,
			out.lineThroughJunction,
			out.roadParts,
			out.walkParts,
			out.poles
		)
	)
	return out
end

return GeometryAudit
