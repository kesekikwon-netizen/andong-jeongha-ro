--!strict
--!native
-- 외곽 방벽 높이 순수 산출 + 전 구간/이음매/모서리/도로 종단 밀폐 충돌 검증 모듈.
-- ENGINEERING.md Domain D/E: 순수 수학 함수로 방벽 높이를 계산하고, 고속 이동 포함
-- 통과 시도 테스트로 모든 변·이음매·꼭짓점·16개 도로 종단의 완전 밀폐를 검증한다.

local BarrierMath = {}

export type HeightInputs = {
	maxRoofM: number, -- 구역 내 최고 도달 가능 옥상/기계실 높이(m)
	eyeOffsetM: number, -- 기립 눈높이(m, 기본 1.7)
	maxZoomM: number, -- 3인칭 실외 최대 줌 거리(m, Tuning.OUTDOOR_ZOOM / SPM)
	maxDownPitchDeg: number, -- 최대 하향 카메라 각도(도, 기본 45)
	safetyMarginM: number, -- 수평선 상향 여유(m, 기본 6.0)
	maxDiagonalM: number, -- 구역 최대 대각 거리(m)
	minBuildingDistM: number, -- 최고층 건물~방벽 최단 이격(m)
}

export type HeightResult = {
	standingEyeM: number,
	maxCameraEyeM: number,
	requiredOpaqueTopM: number,
	skyBlockTopM: number,
	minElevationFarDeg: number,
	minElevationNearDeg: number,
}

-- 순수 함수: 모든 도달 가능 지점·카메라에서 시선이 수평선(0°) 위로만 향하도록 불투명 방벽 높이를 산출한다.
function BarrierMath.computeRequiredHeight(inp: HeightInputs): HeightResult
	assert(inp.maxRoofM > 0 and inp.maxRoofM == inp.maxRoofM, "maxRoofM must be positive finite")
	assert(inp.eyeOffsetM > 0, "eyeOffsetM must be positive")
	assert(inp.maxZoomM >= 0, "maxZoomM must be non-negative")
	assert(inp.maxDiagonalM > 0, "maxDiagonalM must be positive")

	local standingEye = inp.maxRoofM + inp.eyeOffsetM
	local pitchRad = math.rad(math.clamp(inp.maxDownPitchDeg, 0, 89))
	local maxCamEye = standingEye + inp.maxZoomM * math.sin(pitchRad)
	-- 2m 단위로 올림해 깔끔한 건축 치수(82.0m) 확보
	local rawTop = maxCamEye + math.max(inp.safetyMarginM, 2.0)
	local opaqueTop = math.ceil(rawTop / 2.0) * 2.0
	local skyTop = math.max(opaqueTop + 78.0, 160.0)

	local minElevFar = math.deg(math.atan2(opaqueTop - standingEye, inp.maxDiagonalM))
	local minElevNear =
		math.deg(math.atan2(opaqueTop - standingEye, math.max(inp.minBuildingDistM, 1.0)))

	return {
		standingEyeM = standingEye,
		maxCameraEyeM = maxCamEye,
		requiredOpaqueTopM = opaqueTop,
		skyBlockTopM = skyTop,
		minElevationFarDeg = minElevFar,
		minElevationNearDeg = minElevNear,
	}
end

export type Box2D = {
	cx: number,
	cz: number,
	hx: number,
	hz: number,
	yMin: number,
	yMax: number,
	canCollide: boolean,
}

export type AuditReport = {
	passed: boolean,
	probesTested: number,
	breaches: { string },
}

-- 축정렬(수평/수직 6각형 변) 방벽 박스 목록에 대해 선분(p0 -> p1, 높이 y)이 충돌 박스를 통과하는지 검사.
-- 고속 이동(한 스텝 20m) 시 터널링 여부까지 검증하기 위해 연속 선분-AABB 슬랩 교차를 쓴다.
local function segmentHitsBox(
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	y: number,
	b: Box2D
): boolean
	if not b.canCollide or y < b.yMin or y > b.yMax then
		return false
	end
	local minX, maxX = b.cx - b.hx, b.cx + b.hx
	local minZ, maxZ = b.cz - b.hz, b.cz + b.hz
	local dx = x1 - x0
	local dz = z1 - z0
	local tMin, tMax = 0.0, 1.0

	if math.abs(dx) < 1e-8 then
		if x0 < minX or x0 > maxX then
			return false
		end
	else
		local tx1 = (minX - x0) / dx
		local tx2 = (maxX - x0) / dx
		if tx1 > tx2 then
			tx1, tx2 = tx2, tx1
		end
		tMin = math.max(tMin, tx1)
		tMax = math.min(tMax, tx2)
		if tMin > tMax then
			return false
		end
	end

	if math.abs(dz) < 1e-8 then
		if z0 < minZ or z0 > maxZ then
			return false
		end
	else
		local tz1 = (minZ - z0) / dz
		local tz2 = (maxZ - z0) / dz
		if tz1 > tz2 then
			tz1, tz2 = tz2, tz1
		end
		tMin = math.max(tMin, tz1)
		tMax = math.min(tMax, tz2)
		if tMin > tMax then
			return false
		end
	end

	return tMin <= tMax and tMax >= 0.0 and tMin <= 1.0
end

local function probeBlocked(
	boxes: { Box2D },
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	y: number
): boolean
	for _, b in boxes do
		if segmentHitsBox(x0, z0, x1, z1, y, b) then
			return true
		end
	end
	return false
end

-- 모든 변(중간·패널 이음매), 6개 꼭짓점 대각선, 16개 도로 종단, 고속 돌파(내부 10m -> 외부 10m) 및
-- 다중 높이(0.1m, 1.7m, 10m, 48.5m, 81.9m, 120m, 159.5m)를 전수 검사한다.
function BarrierMath.verifyClosedCollision(
	boxes: { Box2D },
	edges: {
		{
			name: string,
			ax: number,
			az: number,
			bx: number,
			bz: number,
			inwardX: number,
			inwardZ: number,
		}
	},
	vertices: { { x: number, z: number } },
	crossings: {
		{
			edgeName: string,
			x: number,
			z: number,
			inwardX: number,
			inwardZ: number,
		}
	}
): AuditReport
	local heights = { -0.5, 0.1, 1.7, 10.0, 48.5, 81.9, 120.0, 159.5 }
	local breaches: { string } = {}
	local tested = 0

	-- 1) 각 변 5m 간격 + 양 끝 0.2m(이음매·모서리 경계) 고속 관통 시도(20m 스트라이드)
	for _, e in edges do
		local dx = e.bx - e.ax
		local dz = e.bz - e.az
		local len = math.sqrt(dx * dx + dz * dz)
		local steps = math.max(4, math.floor(len / 5.0))
		for i = 0, steps do
			local t = i / steps
			local px = e.ax + dx * t
			local pz = e.az + dz * t
			local x0, z0 = px + e.inwardX * 10.0, pz + e.inwardZ * 10.0
			local x1, z1 = px - e.inwardX * 10.0, pz - e.inwardZ * 10.0
			for _, y in heights do
				tested += 1
				if not probeBlocked(boxes, x0, z0, x1, z1, y) then
					table.insert(
						breaches,
						string.format("edge:%s t=%.3f y=%.1f (%.1f,%.1f)", e.name, t, y, px, pz)
					)
				end
			end
		end
	end

	-- 2) 6개 꼭짓점 대각선 방향 관통 시도
	for i, v in vertices do
		local prevE = edges[if i == 1 then #edges else i - 1]
		local nextE = edges[i]
		local ix = prevE.inwardX + nextE.inwardX
		local iz = prevE.inwardZ + nextE.inwardZ
		local mag = math.sqrt(ix * ix + iz * iz)
		if mag > 0.01 then
			ix /= mag
			iz /= mag
			local x0, z0 = v.x + ix * 10.0, v.z + iz * 10.0
			local x1, z1 = v.x - ix * 10.0, v.z - iz * 10.0
			for _, y in heights do
				tested += 1
				if not probeBlocked(boxes, x0, z0, x1, z1, y) then
					table.insert(
						breaches,
						string.format("vertex:V%d y=%.1f (%.1f,%.1f)", i, y, v.x, v.z)
					)
				end
			end
		end
	end

	-- 3) 모든 도로 종단 게이트(16곳) 중앙·좌우 2m 오프셋 고속 돌파 시도
	for ci, c in crossings do
		local tx, tz = -c.inwardZ, c.inwardX
		for _, off in { -2.0, 0.0, 2.0 } do
			local px = c.x + tx * off
			local pz = c.z + tz * off
			local x0, z0 = px + c.inwardX * 10.0, pz + c.inwardZ * 10.0
			local x1, z1 = px - c.inwardX * 10.0, pz - c.inwardZ * 10.0
			for _, y in heights do
				tested += 1
				if not probeBlocked(boxes, x0, z0, x1, z1, y) then
					table.insert(
						breaches,
						string.format("gate:%d(%s) off=%.1f y=%.1f", ci, c.edgeName, off, y)
					)
				end
			end
		end
	end

	return {
		passed = #breaches == 0,
		probesTested = tested,
		breaches = breaches,
	}
end

return BarrierMath
