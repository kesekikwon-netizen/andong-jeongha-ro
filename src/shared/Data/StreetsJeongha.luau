--!strict
-- Cycle 1 신규 도로 확장 데이터. 정하로 63 일대 + 미연결 외곽 간선/보도.
--
-- - Streets.luau(학교 둘레 8개 구간)와 RoadNetwork.luau(전 구역 중심선, 자동 생성)가
--   이미 깔아 둔 구간은 절대 중복하지 않는다. 아래 구간은 두 데이터 모두 없는 곳만 담는다.
-- - 레코드 스키마는 Streets.luau 와 동일(name/vertical/rotationY/x|z/xCenter|zCenter/
--   length/width/sidewalk/centerLine/crosswalk*). 배선은 Builder.buildStreets 확장점에서
--   이 모듈을 함께 순회하도록 메인이 연결한다(이 파일은 데이터만 제공).
-- - 좌표계: 서측 기준 원점, +X=동, +Z=남, 단위 미터, rotationY=+6.5° 격자.
--   위치는 VWorld 406동 폴리곤 정렬로 산출한 격자 좌표(verified=false, 로드뷰 재측량 전).
-- - 충돌: VWorldBlocks+Blocks 전 건물과 OBB-SAT 0건 (scripts/audit/road_coverage.py 게이트).
--
-- 배치 근거 (2026-11-27 산출):
--   * 정하로 63 상가 3동(vw-403/404/405): 격자 n∈[359.5, 383.3], t∈[-32.3, +4.8].
--     → 북측 통과 도로 JeonghaRoad63 (n=355, t -50..+20): 건물 북측면과 최소 3.5m.
--   * 강남9길 36-19(vw-039, t∈[300.1,319.4] n∈[292.8,312.2])와 36-35(vw-041,
--     t∈[278.2,292.5] n∈[347.2,361.4]) 사이 통로 → JeonghaConnector L자 (t=292→300).
--   * 지르메길 끝점 (264.5, 327.8)에 붙는 동서 연결 ConnectorWest (t 270..300, n=296).
--   * 무명 남서 대각선 도로 끝 (-55.5, 330.0)에서 정하로 63 도로까지 남북 연결
--     SouthwestLink (t=-17.8, n 334.2..355).

local StreetsJeongha = {
	{
		name = "JeonghaRoad63",
		vertical = false,
		rotationY = 6.5,
		xCenter = -55.1,
		z = 351.0,
		length = 70.0,
		width = 5.5,
		sidewalk = 1.0,
		centerLine = "white-dash",
	}, -- 정하로 63 상가열 북측 동서 도로 (vw-403/404/405 앞, 외곽 마을길 추정)
	{
		name = "JeonghaConnectorS1",
		vertical = true,
		rotationY = 6.5,
		x = 256.6,
		zCenter = 327.0,
		length = 44.0,
		width = 5.5,
		sidewalk = 1.0,
		centerLine = "white-dash",
	}, -- 지르메길→정하로 63 남북 연결 1 (강남9길 36-19/36-35 사이 통로)
	{
		name = "JeonghaConnectorS2",
		vertical = false,
		rotationY = 6.5,
		xCenter = 255.6,
		z = 370.9,
		length = 8.0,
		width = 5.5,
		sidewalk = 1.0,
		centerLine = "white-dash",
	}, -- 남북 연결 1→2 꺾임 구간 (강남9길 36-35 북측 통과)
	{
		name = "JeonghaConnectorS3",
		vertical = true,
		rotationY = 6.5,
		x = 258.8,
		zCenter = 378.3,
		length = 15.0,
		width = 5.5,
		sidewalk = 1.0,
		centerLine = "white-dash",
	}, -- 남북 연결 2→정하로 63 도로 합류
	{
		name = "ConnectorWest",
		vertical = false,
		rotationY = 6.5,
		xCenter = 260.6,
		z = 327.4,
		length = 8.0,
		width = 5.5,
		sidewalk = 1.0,
		centerLine = "white-dash",
	}, -- 지르메길 끝(264.5,327.8)→남북 연결 1 하단
	{
		name = "SouthwestLink",
		vertical = true,
		rotationY = 6.5,
		x = -56.7,
		zCenter = 340.4,
		length = 20.8,
		width = 5.0,
		sidewalk = 1.0,
		centerLine = "none",
	}, -- 남서부 대각선 골목 끝(-55.5,330.0)→정하로 63 도로 남북 연결
}

-- 강남1길 69 (vw-060-016869) 서북 코너와 SchoolEast 동측 보도의 미세 겹침(0.07m², 최대
-- 깊이 0.03m) 회피 오버라이드 제안. SSoT(Streets.luau) 수정 없이 메인 배선에서만 적용한다.
--   * 내용: SchoolEast.x 114.9 → 114.8 (도로 전체 0.1m 서측 이동).
--   * 효과: 겹침 0.07m² → 0.00m². SchoolNorth와의 T자 교차점 x 108.2→108.1로 무실질 변화,
--     남단은 SouthLane 아스팔트 내부(127.6, 101.2) 유지 → 연결 끊기지 않음.
--   * 배선: buildStreets 에서 SchoolEast 레코드를 clone 한 뒤 x 에 dx 를 더해 Street.build 에 넘긴다.
local SIDEWALK_OVERRIDE = {
	SchoolEast = {
		dx = -0.1,
		reason = "강남1길 69(vw-060) 서북 코너 보도 겹침 0.07m² 회피",
	},
}

return {
	streets = StreetsJeongha,
	sidewalkOverride = SIDEWALK_OVERRIDE,
}
