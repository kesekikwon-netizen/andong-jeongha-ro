--!strict
-- 실내 판정 순수 계산. 서버/클라이언트 공용: 인스턴스를 만지지 않는다.
-- 실내 = "머리 위에 지붕이 있다". 위쪽 레이캐스트로 지붕이 있고, 그 지붕이 낮아서
-- 실내 천장으로 보이면(높이 임계 이하) 실내로 본다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tuning = require(ReplicatedStorage.Shared.Locomotion.Tuning)

local Bounds = {}

-- 지붕이 이 높이 아래에 있어야 실내 천장으로 인정(스터드).
local CEILING_MAX = Tuning.m(4.2) -- 4.2m: 1층 상가 천장 + 여유

export type Verdict = {
	indoor: boolean,
	ceiling: number?, -- 감지된 천장 높이(스터드, 머리 위치에서 위 방향 거리)
	maxZoom: number, -- 권장 최대 카메라 거리(스터드)
}

-- 순수 판정: 위쪽 레이가 처음 맞은 거리만으로 실내 여부를 계산한다.
-- hitDistance: 머리 위치에서 위쪽 레이가 처음 맞은 지점까지 거리(스터드). nil = 하늘이 보인다.
-- hitDistance 계산 시 레이 길이는 40 studs(경사 지붕 포함 여유)를 권장한다.
function Bounds.verdict(_headPos: Vector3, hitDistance: number?): Verdict
	if hitDistance == nil then
		return { indoor = false, ceiling = nil, maxZoom = Tuning.OUTDOOR_ZOOM }
	end
	local ceiling = hitDistance
	if ceiling > CEILING_MAX then
		return { indoor = false, ceiling = ceiling, maxZoom = Tuning.OUTDOOR_ZOOM }
	end
	-- 실내: 천장 바로 아래(머리 ~ 천장 간격)까지만 줌 허용
	local maxZoom = math.clamp(ceiling - Tuning.EYE * 0.5, 6, Tuning.INDOOR_ZOOM)
	return { indoor = true, ceiling = ceiling, maxZoom = maxZoom }
end

return Bounds
