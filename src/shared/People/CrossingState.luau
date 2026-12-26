--!strict
-- 횡단보도 보행자 점유 공유 테이블 (People ↔ Traffic 연동).
-- 클라이언트 메모리 전용: People 이 횡단보도 대기·횡단 중 좌표를 기록하면
-- Traffic 차량이 해당 횡단보도 정지선 앞에서 자연스럽게 감속·정차한다.

local CrossingState = {}

type Entry = {
	x: number,
	z: number,
	expiresAt: number,
}

local active: { [number]: Entry } = {}

-- 보행자(id)가 (x, z) 미터 지점의 횡단보도를 점유 중임을 표시한다(TTL 초).
function CrossingState.mark(id: number, x: number, z: number, now: number, ttl: number?)
	local e = active[id]
	if e then
		e.x = x
		e.z = z
		e.expiresAt = now + (ttl or 0.75)
	else
		active[id] = {
			x = x,
			z = z,
			expiresAt = now + (ttl or 0.75),
		}
	end
end

function CrossingState.clear(id: number)
	active[id] = nil
end

-- 중심 (cx, cz) 미터 반경 radiusM 안에 활성 횡단 보행자가 있는지 검사.
function CrossingState.isOccupied(cx: number, cz: number, radiusM: number, now: number): boolean
	local r2 = radiusM * radiusM
	for id, e in active do
		if e.expiresAt < now then
			active[id] = nil
		else
			local dx = e.x - cx
			local dz = e.z - cz
			if dx * dx + dz * dz <= r2 then
				return true
			end
		end
	end
	return false
end

function CrossingState.clearAll()
	table.clear(active)
end

return CrossingState
