--!strict
-- 검증 시점(waypoint). 카메라 위치/시선은 미터 단위, 원점 = (36.549777, 128.731262).
-- 네이버 로드뷰 파노라마 실측 GPS 좌표 및 시선(yaw)을 그대로 반영한다:
--   DlPs12G8z5Yxtle6UuL7Ug (정문 정면 서향): X = 114.8, Z = 6.2, yaw = -90° (서쪽 정문·교사동·강남마루·석미한아름 정면 조망)
--   DinCYGB6-nThfrMXe6v1VQ (정문 북동측):    X = 114.3, Z = -2.2, yaw = -130° (서남서 정문·지킴이실·아치캐노피 조망)
--   VCG2y6dRai1s7AOF00qrDg (남측 상가열):    X = 38.2,  Z = 58.0, yaw = -170° (남측 정상태권도 등 상가열 조망)
-- Cycle 1 검증 웨이포인트 9개 포함 (기존 4 + 신규 9 = 총 13개).

export type Waypoint = {
	id: string,
	name: string,
	position: { number },
	lookAt: { number },
	checklist: { string },
	night: boolean?,
}

local Waypoints: { Waypoint } = {
	{
		id = "wp-gate-front",
		name = "정문 정면 서향 (DlPs12G8z5Yxtle6UuL7Ug, yaw=-90)",
		position = { 114.8, 1.8, 6.2 },
		lookAt = { 45.0, 5.2, 0.5 },
		checklist = { "정문 위치/폭", "교사동 층수", "창문 열 수", "담장 높이" },
	},
	{
		id = "wp-street-left",
		name = "정문 북동측 사선 (DinCYGB6-nThfrMXe6v1VQ, yaw=-130)",
		position = { 114.3, 1.8, -2.2 },
		lookAt = { 85.0, 3.8, 6.0 },
		checklist = {
			"정문 기둥/현판",
			"배움터지킴이실/캐노피",
			"본관/서관 4층",
			"배경 아파트",
		},
	},
	{
		id = "wp-street-south",
		name = "학교 남측 상가열 (VCG2y6dRai1s7AOF00qrDg)",
		position = { 38.2, 1.8, 58.0 },
		lookAt = { 33.5, 4.5, 75.0 },
		checklist = { "상가 층수", "간판 위치", "보도 폭", "황색 중앙선" },
	},
	{
		id = "wp-aerial",
		name = "항공 뷰 (동남측 상공)",
		position = { 165.0, 90.0, 75.0 },
		lookAt = { 48.0, 0.0, -5.0 },
		checklist = { "대지 비율", "운동장 방향", "건물 배치" },
	},
	{
		id = "wp-shop-corner-interior",
		name = "코너 상가 내부 (강남1길 67, SK 'T' 매장)",
		position = { 122.9, 1.6, -53.8 },
		lookAt = { 122.9, 1.2, -57.0 },
		checklist = {
			"1층 실내 진입 가능",
			"계산대/진열 배치",
			"간판 내부 시야",
			"층고/천장 마감",
		},
	},
	{
		id = "wp-school-staff",
		name = "강남초 교사동 남측 복도 전면",
		position = { 53.5, 1.6, -22.0 },
		lookAt = { 53.5, 6.0, -32.7 },
		checklist = {
			"교사동 4층 높이",
			"적벽돌/백색 띠",
			"층별 창 배열",
			"복도 출입문 위치",
		},
	},
	{
		id = "wp-school-field",
		name = "강남초 운동장 중앙 (교사동 조망)",
		position = { 57.5, 1.6, 14.5 },
		lookAt = { 57.5, 4.0, -30.0 },
		checklist = {
			"운동장 크기/방향",
			"스탠드 위치",
			"모래/잔디 재질",
			"체육관 조망",
		},
	},
	{
		id = "wp-apt-lobby",
		name = "석미한아름 101동 로비 진입",
		position = { -44.6, 1.6, -22.0 },
		lookAt = { -44.6, 1.5, -30.0 },
		checklist = {
			"로비 출입문 위치",
			"관리동/경비실 조망",
			"층수(13층) 확인",
			"현관 캐노피",
		},
	},
	{
		id = "wp-apt-elevator",
		name = "석미한아름 102동 엘리베이터 코어",
		position = { -50.5, 1.6, 31.5 },
		lookAt = { -50.5, 4.0, 22.9 },
		checklist = {
			"엘리베이터 샤프트 위치",
			"층간 복도",
			"동 배치(102동)",
			"15층 높이",
		},
	},
	{
		id = "wp-jeongha-outer",
		name = "정하로 외곽 (강남5길 서단, 동측 조망)",
		position = { -90.0, 1.6, -68.0 },
		lookAt = { 60.0, 6.0, -50.0 },
		checklist = {
			"외곽 지평선(로우폴리) 처리",
			"강남5길 연결",
			"아파트 단지 실루엣",
			"거리감(원경)",
		},
	},
	{
		id = "wp-gil7-corner",
		name = "강남7길 1 코너 상가 외관 (강남1길×강남7길 북동 코너)",
		position = { 128.0, 1.6, 44.0 },
		lookAt = { 134.8, 3.5, 38.3 },
		checklist = {
			"코너 2면 도로 접함",
			"건물번호판 '1'",
			"층수",
			"석재 외장",
		},
	},
	{
		id = "wp-gil6-crosswalk",
		name = "강남6길 횡단보도 (정문 북동측 T자 교차로)",
		position = { 120.0, 1.6, -24.0 },
		lookAt = { 120.0, 1.0, -36.0 },
		checklist = {
			"횡단보도 줄무늬",
			"어린이보호구역 표지",
			"차선(흰 점선)",
			"보도 연결",
		},
	},
	{
		id = "wp-night-lights",
		name = "야간 조명 뷰 (강남1길 남측 상공)",
		position = { 150.0, 28.0, 40.0 },
		lookAt = { 60.0, 2.0, 20.0 },
		checklist = {
			"가로등 NightLight 켜짐",
			"위층 창문 불(38%)",
			"간판 발광(Neon)",
			"번지지 않는 블룸",
		},
		night = true,
	},
}

return Waypoints
