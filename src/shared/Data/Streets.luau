--!strict
-- 학교 주변 도로망 데이터 (gate_zoom19_cropped.png + school_zoom18_roads.png + VWorld 건물군 +6.5° 격자 정렬).
-- 모든 도로는 실제 도시 격자 회전각(rotationY = 6.5°)을 따라 배치되어 건물/학교와 0.00m 충돌을 보장한다.

local Streets = {
	{
		name = "SchoolEast",
		-- 2026-12-26 도시계획도로 경계 대조: 중심선 1.2m 서쪽. 강남5길 북쪽은 부지 폭 20m 로 넓어져 RoadNetwork 가 그린다(길이 227→178).
		vertical = true,
		rotationY = 6.5,
		x = 116.7,
		zCenter = 12.8,
		length = 178.0,
		width = 9.0,
		sidewalk = 2.9,
		-- 2026-03-17 Kakao roadview (1207454881, 04_gangnam1gil_north): 중앙선 없음, 양측 황색 실선.
		centerLine = "none",
		yellowEdgeLines = true,
		-- 네이버 거리뷰 2026-04-10(wumDEtUx12): 황색 횡단보도는 정문 북쪽 문주 바로 위에 있다(신호등 없음).
		crosswalkZ = -6.6,
		schoolZone = true,
	}, -- 강남1길 본선 (학교 동측 정문 앞 남북 도로, 어린이보호구역)
	{
		name = "SchoolNorth",
		-- 2026-12-26 도시계획도로 경계 대조: 중심선 0.3m 남쪽, 부지 폭 23m. 양 끝은 강남1길(서)·강남3길(동) 교차로까지.
		vertical = false,
		rotationY = 6.5,
		xCenter = 54.8,
		z = -69.3,
		length = 351.2,
		-- 2026-03-19 Kakao roadview 31개 노드: 차량 경로가 기존 중심선 남쪽 3.77m, 폭 15m 4차로의 우측 차로 중심과 일치.
		-- 전방 프레임에 같은 방향 차로 2개(30·30 표시)와 좌측 반대방향 2차로가 보임 → 9m에서 15m로 확장.
		width = 15.0,
		-- 2026-12-26 verdict_street_2: 기존 3.5m 보도가 학교 북측 담장을 0.40m 침범하므로 3.1m로 축소(0.00m 이격 확보).
		sidewalk = 3.1,
		centerLine = "yellow-solid",
		laneDashes = true,
		-- 2026-03-19 roadview: 붉은 어린이보호구역 포장은 남측 차로 절반에만(5808·5839에서 확인, 5879는 일반 아스팔트).
		redLaneSpan = { -54.9, 90.1 },
		redLaneSide = 1,
		crosswalkX = -18.0,
	}, -- 강남5길 본선 (학교 북측 ~ 현진에버빌 사이 동서 도로)
	{
		name = "SchoolSouth",
		-- 2026-12-26 도시계획도로 경계 대조: 중심선 0.8m 남쪽, 부지 폭 8m(보도가 건물 부지로 넘어가지 않게).
		vertical = false,
		rotationY = 6.5,
		xCenter = 57.8,
		z = 58.8,
		length = 129.3,
		width = 6.0,
		sidewalk = 0.9,
		-- 2026-03-20 Kakao roadview (1207649582, 02_lane_mid, 19_east_side_shops): 중앙선 없음, 양측 황색 실선.
		centerLine = "none",
		yellowEdgeLines = true,
		crosswalkX = 108.0,
	}, -- 강남1길 남측구간 (학교 남측 담장 ~ 강남1길 88-* 상가열 사이)
	{
		name = "SchoolWest",
		-- 2026-12-26 도시계획도로 경계 대조: 촬영차가 달린 차로가 아니라 부지 한가운데(1.3m 서쪽), 부지 폭 9.3m.
		vertical = true,
		-- Kakao roadview 2026-03-17 연속 노드(1207454963→1207454923)의 차량 경로를 최소제곱으로 맞춘 중심선.
		-- 기존 x=-11.3/6.5°는 실제 노면보다 약 3.8m 서쪽이었다. fit RMS 0.21m.
		rotationY = 6.37,
		x = -8.66,
		zCenter = 24.7,
		length = 172.5,
		-- 2026-12-26 연속지적도(LP_PA_CBND_BUBUN 8.03m) + 2026-03-17 로드뷰(schoolwest_contact_l1):
		-- 일방 1차로 적색 보호구역 차도 5.2m + 양측 방호울타리 보도 1.4m = 8.00m (차도·보도 충돌 0건).
		width = 5.2,
		sidewalk = 1.4,
		centerLine = "none",
		yellowEdgeLines = true,
		redPavementSpan = { -32, 78 },
		guardRailSpan = { -32, 78 },
		crosswalkZ = -55.0,
	}, -- 강남5길 서측 지선 (학교 서측 담장 ~ 석미한아름아파트 단지 경계)
	{
		name = "Gangnam6Gil",
		-- 2026-12-26 도시계획도로 경계 대조: 중심선 1.0m 남쪽, 부지 폭 8m.
		vertical = false,
		rotationY = 6.5,
		xCenter = 144.0,
		z = -28.9,
		length = 62.0,
		width = 6.0,
		sidewalk = 0.9,
		centerLine = "white-dash",
		crosswalkX = 120.0,
	}, -- 강남6길 서측 (정문 북동측 T자 교차로)
	{
		name = "Gangnam6GilEast",
		vertical = false,
		rotationY = 6.5,
		xCenter = 202.3,
		z = -35.6,
		length = 55.0,
		width = 5.5,
		sidewalk = 1.2,
		centerLine = "white-dash",
	}, -- 강남6길 동측
	{
		name = "Gangnam7Gil",
		vertical = false,
		rotationY = 6.5,
		xCenter = 180.2,
		z = 44.7,
		length = 117.0,
		width = 5.5,
		sidewalk = 1.2,
		centerLine = "white-dash",
		crosswalkX = 125.0,
	}, -- 강남7길 (동남측 T자 교차로)
	{
		name = "SouthLane",
		-- 2026-12-26 도시계획도로 경계 대조: 중심선 0.4m 북쪽, 부지 폭 15m.
		vertical = false,
		rotationY = 6.5,
		xCenter = 119.7,
		z = 96.2,
		length = 244.0,
		-- 2026-12-26 연속지적도(LP_PA_CBND_BUBUN 14.93m) + 2026-03-17 로드뷰(1207455080): 차도 9.0m 유지, 보도 2.95m (총 14.90m).
		width = 9.0,
		sidewalk = 2.95,
		centerLine = "yellow-solid",
		crosswalkX = 122.0,
	}, -- 강남1길 남단 동서 본선 (98-* 상가열 남측)
}

return Streets
