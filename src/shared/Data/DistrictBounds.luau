--!strict
-- 정하동 플레이 가능 구역 경계(6각형 L자 폴리곤, 단위 m) 단일 진실 소스.
-- RectA = [-256, 532] x [-258, 115]  (강남초 + 중심 상가 + 현진에버빌 1·2차 + 석미한아름 + 충효로)
-- RectB = [-105, 532] x [-258, 346]  (현진에버빌 3차 + 남측 상가 격자)
-- 바깥쪽(서측 농지, 북측 공터·성희여고 외곽, 남서측 빈 구릉, 남측 외곽)은 빌드하지 않고
-- PerimeterBarrier 키트가 높은 방벽으로 둘러싼다.

local DistrictBounds = {}

DistrictBounds.X_MIN = -256
DistrictBounds.X_STEP = -105
DistrictBounds.X_MAX = 532
DistrictBounds.Z_MIN = -258
DistrictBounds.Z_STEP = 115
DistrictBounds.Z_MAX = 346

export type Vertex = { x: number, z: number }
export type Edge = {
	name: string,
	ax: number,
	az: number,
	bx: number,
	bz: number,
	inwardX: number,
	inwardZ: number,
}
export type GroundRect = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
}
export type EdgeCrossing = {
	edgeIndex: number,
	edgeName: string,
	x: number,
	z: number,
	inwardX: number,
	inwardZ: number,
	width: number,
	roadName: string,
}

DistrictBounds.VERTICES = {
	{ x = 532, z = 346 }, -- V1: 남동
	{ x = -105, z = 346 }, -- V2: 남서 돌출 끝
	{ x = -105, z = 115 }, -- V3: 남서 내각
	{ x = -256, z = 115 }, -- V4: 서측 단차 끝
	{ x = -256, z = -258 }, -- V5: 북서
	{ x = 532, z = -258 }, -- V6: 북동
} :: { Vertex }

DistrictBounds.EDGES = {
	{
		name = "South",
		ax = 532,
		az = 346,
		bx = -105,
		bz = 346,
		inwardX = 0,
		inwardZ = -1,
	},
	{
		name = "WestSouthStep",
		ax = -105,
		az = 346,
		bx = -105,
		bz = 115,
		inwardX = 1,
		inwardZ = 0,
	},
	{
		name = "InnerStep",
		ax = -105,
		az = 115,
		bx = -256,
		bz = 115,
		inwardX = 0,
		inwardZ = -1,
	},
	{
		name = "West",
		ax = -256,
		az = 115,
		bx = -256,
		bz = -258,
		inwardX = 1,
		inwardZ = 0,
	},
	{
		name = "North",
		ax = -256,
		az = -258,
		bx = 532,
		bz = -258,
		inwardX = 0,
		inwardZ = 1,
	},
	{
		name = "East",
		ax = 532,
		az = -258,
		bx = 532,
		bz = 346,
		inwardX = -1,
		inwardZ = 0,
	},
} :: { Edge }

-- 한 변 573m(2048 stud) 이하로 분할된 정확한 지반 타일 4장
DistrictBounds.GROUND_RECTS = {
	{ x0 = -256, x1 = 138, z0 = -258, z1 = 115 },
	{ x0 = 138, x1 = 532, z0 = -258, z1 = 115 },
	{ x0 = -105, x1 = 213.5, z0 = 115, z1 = 346 },
	{ x0 = 213.5, x1 = 532, z0 = 115, z1 = 346 },
} :: { GroundRect }

function DistrictBounds.contains(x: number, z: number, inset: number?): boolean
	local ins = inset or 0
	local inA = x >= DistrictBounds.X_MIN + ins
		and x <= DistrictBounds.X_MAX - ins
		and z >= DistrictBounds.Z_MIN + ins
		and z <= DistrictBounds.Z_STEP - ins
	local inB = x >= DistrictBounds.X_STEP + ins
		and x <= DistrictBounds.X_MAX - ins
		and z >= DistrictBounds.Z_MIN + ins
		and z <= DistrictBounds.Z_MAX - ins
	return inA or inB
end

function DistrictBounds.clampPoint(x: number, z: number, inset: number?): (number, number)
	local ins = inset or 0
	local cx = math.clamp(x, DistrictBounds.X_MIN + ins, DistrictBounds.X_MAX - ins)
	local cz = math.clamp(z, DistrictBounds.Z_MIN + ins, DistrictBounds.Z_MAX - ins)
	local stepX = DistrictBounds.X_STEP + ins
	local stepZ = DistrictBounds.Z_STEP - ins
	if cz > stepZ and cx < stepX then
		-- 비어있는 남서 사분면(x < -105, z > 115) → 가까운 내측 변으로 스냅
		local dx = stepX - cx
		local dz = cz - stepZ
		if dx < dz then
			cx = stepX
		else
			cz = stepZ
		end
	end
	return cx, cz
end

local function polylineLength(pts: { Vector3 }): number
	local total = 0
	for i = 1, #pts - 1 do
		total += (pts[i + 1] - pts[i]).Magnitude
	end
	return total
end

-- 폴리라인을 6각형 내부(inset 만큼 안쪽)로 정확히 클리핑한다.
function DistrictBounds.clipPolyline(pts: { Vector3 }, inset: number?): { { Vector3 } }
	local ins = if inset ~= nil then inset else 1.5
	local result: { { Vector3 } } = {}
	if #pts < 2 then
		return result
	end

	local xPlanes = {
		DistrictBounds.X_MIN + ins,
		DistrictBounds.X_STEP + ins,
		DistrictBounds.X_MAX - ins,
	}
	local zPlanes = {
		DistrictBounds.Z_MIN + ins,
		DistrictBounds.Z_STEP - ins,
		DistrictBounds.Z_MAX - ins,
	}

	local cur: { Vector3 }? = nil

	local function flush()
		if cur and #cur >= 2 and polylineLength(cur) >= 1.0 then
			table.insert(result, cur)
		end
		cur = nil
	end

	for i = 1, #pts - 1 do
		local a = pts[i]
		local b = pts[i + 1]
		local dx = b.X - a.X
		local dz = b.Z - a.Z
		local ts: { number } = { 0, 1 }

		if math.abs(dx) > 1e-6 then
			for _, px in xPlanes do
				local t = (px - a.X) / dx
				if t > 1e-5 and t < 1 - 1e-5 then
					table.insert(ts, t)
				end
			end
		end
		if math.abs(dz) > 1e-6 then
			for _, pz in zPlanes do
				local t = (pz - a.Z) / dz
				if t > 1e-5 and t < 1 - 1e-5 then
					table.insert(ts, t)
				end
			end
		end
		table.sort(ts)

		for j = 1, #ts - 1 do
			local t0 = ts[j]
			local t1 = ts[j + 1]
			if t1 - t0 > 1e-5 then
				local tm = (t0 + t1) * 0.5
				local mx = a.X + dx * tm
				local mz = a.Z + dz * tm
				if DistrictBounds.contains(mx, mz, ins) then
					local p0 = a + (b - a) * t0
					local p1 = a + (b - a) * t1
					if not cur then
						cur = { p0, p1 }
					else
						local last = cur[#cur]
						if (p0 - last).Magnitude > 0.05 then
							flush()
							cur = { p0, p1 }
						elseif (p1 - last).Magnitude > 0.05 then
							table.insert(cur, p1)
						end
					end
				else
					flush()
				end
			end
		end
	end
	flush()
	return result
end

-- 6개 외곽 변을 가로지르는 도로 교차점을 찾아(동일 변 10m 이내 중복 제거) 방벽 바리케이드 위치를 돌려준다.
function DistrictBounds.findEdgeCrossings(
	polylines: { { pts: { Vector3 }, width: number, name: string } }
): { EdgeCrossing }
	local crossings: { EdgeCrossing } = {}
	for _, road in polylines do
		local pts = road.pts
		for i = 1, #pts - 1 do
			local a = pts[i]
			local b = pts[i + 1]
			for ei, edge in DistrictBounds.EDGES do
				local ex = edge.bx - edge.ax
				local ez = edge.bz - edge.az
				local rx = b.X - a.X
				local rz = b.Z - a.Z
				local denom = rx * ez - rz * ex
				if math.abs(denom) > 1e-6 then
					local t = ((edge.ax - a.X) * ez - (edge.az - a.Z) * ex) / denom
					local u = ((edge.ax - a.X) * rz - (edge.az - a.Z) * rx) / denom
					if t >= 0 and t <= 1 and u >= -0.001 and u <= 1.001 then
						local cx = a.X + rx * t
						local cz = a.Z + rz * t
						local dup = false
						for _, prev in crossings do
							if prev.edgeIndex == ei then
								local d = math.sqrt((prev.x - cx) ^ 2 + (prev.z - cz) ^ 2)
								if d < 10 then
									dup = true
									if road.width > prev.width then
										prev.width = road.width
									end
									break
								end
							end
						end
						if not dup then
							table.insert(crossings, {
								edgeIndex = ei,
								edgeName = edge.name,
								x = cx,
								z = cz,
								inwardX = edge.inwardX,
								inwardZ = edge.inwardZ,
								width = road.width,
								roadName = road.name,
							})
						end
					end
				end
			end
		end
	end
	return crossings
end

return DistrictBounds
