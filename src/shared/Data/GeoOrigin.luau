--!strict
-- 단일 좌표 상수 모듈: 위경도 원점 · 로컬 미터 격자 · 스터드 변환 계수.
--
-- 좌표계 (STANDING_ORDERS.md 6조 + Config.luau):
--   * 로컬 원점 (0, 0) = 서측 기준 원점. Blocks.luau의 학교 서측 게이트하우스
--     (WestGatehouse offsetX 0.2, offsetZ 0.1)가 이 원점 바로 안쪽에 놓인다.
--   * 동측 정문 게이트하우스(강남1길 본선 쪽 출입문)는 서측 기준 원점에서
--     X=+104.8m, Z=+4.7m (로드뷰 실측, data/observations/2026-10-24_gate.md).
--     강남1길 본선 도로 중심선 x=114.9m 와는 10.1m 떨어져 있다(보도 2m + 차도 절반 4m + 인도여유).
--   * +X = 동, +Z = 남, +Y = 위. 단위 미터. 스터드 변환 배수 StudsPerMeter = 3.5714.
--   * 도시 격자 회전 rotationY = +6.5° (VWorld 건물 행 정렬 실측).
--   * 위경도 원점 (36.549777, 128.731262)은 서측 기준 원점의 실측 좌표로, 로컬 (0, 0)과 1:1 대응한다.
--     동측 정문 자체의 위경도는 미확정(verified=false)이며, 이 모듈은 로컬 좌표만 제공한다.
--
-- 쓰임: 좌표 해석이 필요한 모듈(로드뷰 실측 배치, 감사 스크립트 대응)이 이 값을
-- Config/Streets에 각각 하드코딩하지 않고 여기서 가져간다.

local GeoOrigin = {
	-- 서측 기준 원점 위경도 (Config.OriginLatLon 과 동일 값. SSoT는 Config)
	OriginLat = 36.549777,
	OriginLon = 128.731262,

	-- 격자 회전(도). Streets/RoadNetwork/동측 정문 실측이 모두 이 각으로 정렬된다.
	GridRotationDeg = 6.5,

	-- 동측 정문 게이트하우스: 서측 기준 원점 기준 로컬 미터 실측.
	-- verified=true (로드뷰 pano DlPs12G8z5Yxtle6UuL7Ug / DinCYGB6-nThfrMXe6v1VQ, 2026-10-24)
	EastGate = {
		x = 104.8,
		z = 4.7,
		verified = true,
	},

	-- 강남1길 본선(학교 동측 남북 도로) 중심선 x. SchoolEast 도로 파라미터와 동일.
	Gangnam1CenterX = 114.9,

	-- 동측 정문 → 강남1길 중심선까지 거리(미터): 보도 2.0 + 아스팔트 절반 4.0 + 잔여 4.1.
	GateToRoadDistance = 10.1,
}

-- 로컬 미터 → Roblox 스터드 (Geometry.m2s 와 동일 배수).
function GeoOrigin.metersToStuds(m: number): number
	return m * 3.5714
end

-- Roblox 스터드 → 로컬 미터.
function GeoOrigin.studsToMeters(studs: number): number
	return studs / 3.5714
end

-- 격자 회전각을 라디안으로.
function GeoOrigin.gridRotationRad(): number
	return math.rad(GeoOrigin.GridRotationDeg)
end

-- 서측 기준 원점 위경도를 Config 와 같은 { lat, lon } 배열로.
function GeoOrigin.originLatLon(): { number }
	return { GeoOrigin.OriginLat, GeoOrigin.OriginLon }
end

table.freeze(GeoOrigin)

return GeoOrigin
