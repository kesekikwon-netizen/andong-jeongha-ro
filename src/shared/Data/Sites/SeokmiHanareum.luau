--!strict
-- 석미한아름아파트 단지 대지 데이터 (학교 서측, 101·102·103동 + 상가동 + 관리동).
-- 정직 표기(STANDING_ORDERS 8 / verdict_nature_3):
--   * 건물 위치·치수: VWorldBlocks.luau (GIS 폴리곤)
--   * 동측 펜스·소나무열·중앙 주차장·놀이터 위치: Kakao Road View 2026-03 shots 13, 14, 15 관측(verified=true 항목에만 표기)
--   * 북측·서측·남측 주차열 배치 및 세부 면수: 단지 평면·도로망 기반 추정(verified=false, site.verified=false)
-- 모든 동서 차로·주차열·화단은 102/103동 격자각(yawDeg = 6.0°, +X 동쪽 전개, facingSign ±1)에 정렬해
-- Sites.validate() 2D SAT 회전 OBB 검사 0건 충돌을 보장한다.

local Types = require(script.Parent.Types)

local SeokmiHanareum: Types.SiteSpec = {
	id = "seokmi_hanareum",
	name = "석미한아름아파트",
	verified = false, -- 일부 내부 구획(북/서/남측)이 로드뷰 미관측 추정이므로 단지 전체는 false
	sources = {
		"VWorldBlocks.luau (vw-220..vw-225 GIS footprints)",
		"RoadNetwork.luau + Streets.luau (SchoolWest, SchoolNorth, 강남1길)",
		"Kakao Road View 2026-03 observation shots 13, 14, 15",
	},
	gridYawDeg = 6.0,

	buildings = {
		{ id = "vw-222-014318", x = -44.6, z = -31.9, w = 40.5, d = 16.5, rotDeg = 7.3 }, -- 101동
		{ id = "vw-225-014319", x = -94.4, z = -31.6, w = 27.8, d = 17.2, rotDeg = 7.3 }, -- 상가동
		{ id = "vw-221-050512", x = -37.9, z = -16.8, w = 6.5, d = 6.3, rotDeg = 6.4 }, -- 관리동1
		{ id = "vw-224-047326", x = -44.5, z = -1.7, w = 15.1, d = 11.7, rotDeg = 6.7 }, -- 관리동2
		{ id = "vw-220-047325", x = -50.5, z = 22.9, w = 64.0, d = 15.2, rotDeg = 5.8 }, -- 102동
		{ id = "vw-223-047324", x = -44.5, z = 75.2, w = 63.6, d = 15.4, rotDeg = 6.1 }, -- 103동
	},

	-- 단지 바닥 포장(아스팔트 주차 마당 + 동 앞 인터로킹 보도)
	pads = {
		-- 102~103동 중앙 주차장 아스팔트 마당(Kakao Road View shot 13 관측)
		{ center = { -51.0, 49.0 }, size = { 74.0, 32.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 101~102동 북서측 주차 마당
		{ center = { -71.5, -1.0 }, size = { 34.0, 26.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 101동 북측 진입 마당
		{ center = { -47.0, -47.0 }, size = { 54.0, 12.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 103동 남측 주차 마당
		{ center = { -46.0, 91.5 }, size = { 64.0, 14.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 동 전면 보행로
		{ center = { -45.0, -21.5 }, size = { 41.0, 3.6 }, yawDeg = 6.5, kind = "paving" },
		{ center = { -50.0, 32.6 }, size = { 63.0, 3.4 }, yawDeg = 6.0, kind = "paving" },
		{ center = { -44.5, 65.8 }, size = { 62.0, 3.2 }, yawDeg = 6.0, kind = "paving" },
		{ center = { -44.5, 84.5 }, size = { 62.0, 2.8 }, yawDeg = 6.0, kind = "paving" },
	},

	-- 공도와 연결되는 단지 내부 순환 차로(동서 차로는 6.0° 격자 기울기 dz/dx = -tan(6.0°) = -0.1051 정렬)
	ways = {
		-- 1) 북측 강남5길(SchoolNorth) → 정문 → 서측 순환로 → 남측 강남1길 연결
		{
			name = "SeokmiNorthWestSpine",
			widthM = 5.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.14, 0.56 },
			points = {
				{ -75.0, -61.0 }, -- SchoolNorth 공도 접속
				{ -75.0, -46.0 },
				{ -76.5, -15.5 },
				{ -91.0, -11.0 },
				{ -92.0, 22.0 },
				{ -91.0, 49.0 },
				{ -88.0, 76.0 },
				{ -84.0, 95.0 },
				{ -71.0, 109.0 }, -- 강남1길 공도 접속
			},
		},
		-- 2) 북측 101동~관리동 동서 통로 → 동측 SchoolWest 공도 접속 (y ≈ -11.5 - (x+50)*0.105)
		{
			name = "SeokmiNorthCross",
			widthM = 5.2,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.50 },
			points = {
				{ -76.5, -15.5 },
				{ -58.0, -13.0 },
				{ -27.0, -13.0 },
				{ -10.0, -13.5 }, -- SchoolWest 공도 접속
			},
		},
		-- 3) 102~103동 중앙 주차장 북측 차로 (6.0° 평행 + road_check.json 게이트 (-106.51,52.82), (-6.1,47.6) 직결)
		{
			name = "SeokmiCentralNorthAisle",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			speedBumps = { 0.50 },
			points = {
				{ -106.51, 52.82 }, -- road_check RoadNetwork:057 ↔ 강남1길 게이트
				{ -91.0, 47.3 },
				{ -20.0, 39.85 },
				{ -6.1, 47.6 }, -- road_check RoadNetwork:105 ↔ SchoolWest 게이트
			},
		},
		-- 4) 102~103동 중앙 주차장 남측 차로 (6.0° 평행 + road_check 게이트 (-105.85,57.9) 직결)
		{
			name = "SeokmiCentralSouthAisle",
			widthM = 5.4,
			kind = "drive",
			curbs = false,
			points = {
				{ -105.85, 57.9 }, -- road_check RoadNetwork:105 서측 ↔ 강남1길 게이트
				{ -89.5, 63.5 },
				{ -20.0, 56.2 },
				{ -20.0, 39.85 }, -- 동측 끝 회차 루프 연결
			},
		},
		-- 5) 103동 남측 차로 (6.0° 평행 + road_check 게이트 (-1.48,89.02) 직결)
		{
			name = "SeokmiSouthAisle",
			widthM = 5.4,
			kind = "drive",
			curbs = true,
			points = {
				{ -84.0, 94.0 },
				{ -16.0, 86.85 },
				{ -1.48, 89.02 }, -- road_check RoadNetwork:058 ↔ SchoolWest 게이트
			},
		},
		-- 6) 동측 보행 산책로(101동 ~ 놀이터 ~ 102동)
		{
			name = "SeokmiEastFootpath",
			widthM = 2.0,
			kind = "walkway",
			curbs = true,
			points = {
				{ -21.5, -24.0 },
				{ -20.5, -2.0 },
				{ -19.5, 14.0 },
			},
		},
	},

	-- 2.5 × 5.0m 지상 주차 구획열(총 96면, 전 구획 yawDeg=6.0° 동쪽 전개, Sites.validate SAT 0건 충돌)
	parkingRows = {
		-- Lot A: 102동 남측 전면 주차열 (중앙 북측 차로 북쪽, 20면, south-facing)
		--   x=-78..(-78+19*2.486=-30.8), z=39.6..34.6 (북측 차로 북변은 z=43.1..38.1 → 1.0m 여유)
		{
			name = "LotA_102South",
			origin = { -78.0, 39.2 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 20,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.72,
			startNumber = 1,
			accessibleBays = { 9, 10 },
			evBays = { 19, 20 },
			wheelStops = true,
			verified = true,
			observation = "Kakao Road View 2026-03 shot 13: open surface bays south of 102-dong",
		},
		-- Lot B1: 중앙 주차 섬 북향열 (북측 차로 남변에서 남쪽 여유, 18면, north-facing)
		{
			name = "LotB1_CentralIslandNorth",
			origin = { -76.0, 51.3 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 18,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 21,
			wheelStops = true,
			verified = true,
			observation = "Kakao Road View 2026-03 shot 13: central courtyard parking bay row",
		},
		-- Lot B2: 중앙 주차 섬 남향열 (LotB1 바로 남쪽 맞대기, 18면, south-facing)
		{
			name = "LotB2_CentralIslandSouth",
			origin = { -76.0, 56.4 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 18,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 39,
			wheelStops = true,
			verified = true,
			observation = "Kakao Road View 2026-03 shot 13: central courtyard double-loaded bay row",
		},
		-- Lot C: 관리동 서측 북부 주차열 (10면, south-facing, SeokmiNorthCross 남쪽 여유 확보)
		{
			name = "LotC_WestCourtNorth",
			origin = { -83.5, -5.0 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 10,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.62,
			startNumber = 57,
			wheelStops = true,
			verified = false,
			observation = "estimated from complex courtyard layout between shop block and management block",
		},
		-- Lot D: 102동 북측 주차열 (10면, north-facing, 102동 북변 z≈15.5 에서 북쪽 여유)
		{
			name = "LotD_102North",
			origin = { -83.5, 9.2 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 10,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.64,
			startNumber = 67,
			wheelStops = true,
			verified = false,
			observation = "estimated from open court north of 102-dong",
		},
		-- Lot E: 101동 북측 주차열 (10면, north-facing, 101동 북변 z≈-40.5 북쪽)
		{
			name = "LotE_101North",
			origin = { -63.0, -47.5 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 10,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.58,
			startNumber = 77,
			wheelStops = true,
			verified = false,
			observation = "estimated from north strip between 101-dong and SchoolNorth boundary",
		},
		-- Lot F: 103동 남측 주차열 (남측 차로 남변 z=95..89 아래, 10면, north-facing)
		{
			name = "LotF_103South",
			origin = { -68.0, 98.5 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 10,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.65,
			startNumber = 87,
			accessibleBays = { 5 },
			wheelStops = true,
			verified = false,
			observation = "estimated from south edge lot behind 103-dong",
		},
	},

	-- 조경 화단(모든 주차열·차로와 SAT 비겹침 정렬)
	plantingBeds = {
		-- 동측 SchoolWest 경계 소나무·측백 조경 띠(회차 루프·진입로 남쪽 이격)
		{
			center = { -14.0, 58.0 },
			size = { 3.2, 10.0 },
			yawDeg = 6.3,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0, dz = -12.0, species = "pine", age = "mature" },
				{ dx = 0.2, dz = -4.0, species = "pine", age = "mid" },
				{ dx = -0.2, dz = 4.0, species = "pine", age = "mature" },
				{ dx = 0.1, dz = 12.0, species = "pine", age = "mid" },
			},
		},
		-- 동측 북부(101~102동 앞) 소나무 경사 화단(북측 교차로 남쪽 이격)
		{
			center = { -16.2, 6.0 },
			size = { 3.6, 14.0 },
			yawDeg = 6.3,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0, dz = -9.5, species = "pine", age = "mature" },
				{ dx = 0.2, dz = -1.5, species = "pine", age = "mature" },
				{ dx = -0.2, dz = 6.0, species = "zelkova", age = "mid" },
				{ dx = 0.1, dz = 10.5, species = "pine", age = "mid" },
			},
		},
		-- 102~103동 중앙 주차 섬 서측·동측 끝 수목 아일랜드
		{
			center = { -82.5, 55.0 },
			size = { 4.0, 9.6 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0, dz = -2.4, species = "zelkova", age = "mid" },
				{ dx = 0, dz = 2.4, species = "cherry", age = "mid" },
			},
		},
		{
			center = { -26.5, 49.0 },
			size = { 4.0, 9.6 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
		-- 103동 북측 화단(건물 외벽과 보행로 사이)
		{
			center = { -45.0, 64.6 },
			size = { 54.0, 1.8 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -19.0, dz = 0, species = "maple", age = "mid" },
				{ dx = 0.0, dz = 0, species = "cherry", age = "young" },
				{ dx = 19.0, dz = 0, species = "maple", age = "mid" },
			},
		},
		-- 서측 강남1길 경계 완충 녹지대(진입로 사이 북측 구간)
		{
			center = { -97.5, 22.0 },
			size = { 3.6, 22.0 },
			yawDeg = 6.5,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0, dz = -21.0, species = "pine", age = "mature" },
				{ dx = 0, dz = -7.0, species = "zelkova", age = "mature" },
				{ dx = 0, dz = 7.0, species = "pine", age = "mid" },
				{ dx = 0, dz = 21.0, species = "cherry", age = "mid" },
			},
		},
	},

	-- 단지 경계 담장(Kakao Road View shot 13 관측: 동측 SchoolWest 면 갈색 장식 철제 펜스)
	-- 강남5길 쪽은 담이 아니라 나무·바위 비탈과 갈색 울타리라 Landmarks/SchoolWestStreet 가 짓는다(거리뷰 2026-04)
	fences = {
		{ a = { -13.0, 31.0 }, b = { -13.0, 41.5 }, style = "brown_ornate", heightM = 1.45 },
		{ a = { -68.0, -54.5 }, b = { -15.0, -54.5 }, style = "stone_wall", heightM = 1.25 },
		{ a = { -82.0, 102.5 }, b = { -14.0, 101.0 }, style = "stone_wall", heightM = 1.25 },
	},

	-- 단지 출입구 문주 + 차단기 + 경비실
	gates = {
		{
			name = "SeokmiMainGateNorth",
			pos = { -75.0, -54.0 },
			yawDeg = 6.5,
			widthM = 7.2,
			label = "석미한아름아파트",
			hasGuardHouse = true,
			hasBarrierArm = true,
		},
		{
			name = "SeokmiEastGate",
			pos = { -13.0, 45.2 },
			yawDeg = 96.3,
			widthM = 6.2,
			label = "석미한아름 동문",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	-- 단지 부속 시설(어린이놀이터·분리수거장·자전거 거치대·현관 광장·쉼터)
	amenities = {
		-- 동측 어린이놀이터(Kakao Road View shot 15 관측: 101~102동 동측 노란 미끄럼틀)
		{
			kind = "playground",
			pos = { -28.0, 4.5 },
			yawDeg = 6.3,
			size = { 12.0, 10.0 },
			label = "석미한아름 어린이놀이터",
		},
		{
			kind = "waste_shelter",
			pos = { -85.0, 29.0 },
			yawDeg = 6.0,
			size = { 5.2, 2.2 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { -80.5, 80.5 },
			yawDeg = 96.0,
			size = { 4.8, 2.2 },
			label = "재활용 분리수거장",
		},
		{ kind = "bike_rack", pos = { -32.0, -22.8 }, yawDeg = 6.5, size = { 4.2, 1.8 } },
		{ kind = "bike_rack", pos = { -40.0, 31.1 }, yawDeg = 6.0, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { -30.0, 62.5 }, yawDeg = 6.0, size = { 4.8, 1.8 } },
		{
			kind = "entrance_plaza",
			pos = { -44.6, -22.2 },
			yawDeg = 6.5,
			size = { 7.5, 3.4 },
			label = "101동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -50.5, 32.0 },
			yawDeg = 6.0,
			size = { 8.5, 3.4 },
			label = "102동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -44.5, 66.0 },
			yawDeg = 6.0,
			size = { 8.5, 3.2 },
			label = "103동 현관",
		},
		{ kind = "bench_court", pos = { -31.0, -21.0 }, yawDeg = 6.4, size = { 6.0, 4.5 } },
	},
}

return SeokmiHanareum
