--!strict
-- 지반 구획 데이터(주차장·마당·잔디·흙·광장). OSM amenity=parking + 단지 공터 검증 배치.
-- scripts/build_urban_plan_roads.py 자동 생성.

export type Zone = {
	kind: string,
	center: { number },
	size: { number },
	yaw: number?,
	verified: boolean,
	note: string?,
}

local Zones: { Zone } = {
	{
		kind = "parking",
		center = { 281.6, -287.9 },
		size = { 46.9, 6.7 },
		yaw = 6.8,
		verified = false,
		note = "OSM 주차장",
	},
	{
		kind = "parking",
		center = { 374.3, -284.4 },
		size = { 44.9, 28.8 },
		yaw = -174.7,
		verified = false,
		note = "OSM 주차장",
	},
	{
		kind = "parking",
		center = { 370.7, -384.5 },
		size = { 44.0, 18.6 },
		yaw = -173.3,
		verified = false,
		note = "OSM 주차장",
	},
	{
		kind = "parking",
		center = { 267.0, -367.5 },
		size = { 63.0, 23.9 },
		yaw = 6.6,
		verified = false,
		note = "OSM 주차장",
	},
	{
		kind = "parking",
		center = { 150.6, -328.6 },
		size = { 76.3, 31.0 },
		yaw = 5.9,
		verified = false,
		note = "OSM 주차장",
	},
	-- 석미한아름·현진에버빌 1/2/3차·화성드림파크·남광빌딩 구역은
	-- Data/Sites/* + Kits/ApartmentSite 가 정밀 생성하므로 구형 플레이스홀더 구획 제거
	-- 로드뷰 2026-03 관측: 학교 서측 맞은편 석미한아름 경사 녹지대 + 남서측 소공원 녹지
	{
		kind = "grass",
		center = { -18.5, 0.0 },
		size = { 6.5, 64.0 },
		yaw = 6.4,
		verified = true,
		note = "석미한아름 동측 경사 조경 녹지대 (Kakao Road View 2026-03 shot 14)",
	},
	{
		kind = "grass",
		center = { -66.0, 108.0 },
		size = { 42.0, 12.0 },
		yaw = 6.5,
		verified = true,
		note = "정하제2호어린이공원 북측 녹지 (Kakao Road View 2026-03 Session 3)",
	},
}

return Zones
