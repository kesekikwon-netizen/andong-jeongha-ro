--!strict
-- 현진에버빌 1차아파트 단지 대지 데이터 (학교 북측, 101~106동 + 관리·복리동 + 정문 경비실).
-- 출처:
--   * VWorld 건물 외곽선 (VWorldBlocks.luau: vw-211..vw-218, 인접 vw-263)
--   * RoadNetwork.luau + Streets.luau + road_check.json (SchoolNorth 강남5길, 강남1길, 서측 보행자도로)
--   * Kakao Road View 2026-03 B28: SchoolNorth 경계 어두운 두겁석 석재 담장 + 소나무 조경대 확인
--   * 단지 내부 지상주차장 구획은 건물·차로 배치 기반 추정치 (verified = false).

local Types = require(script.Parent.Types)

local HyeonjinEverville1: Types.SiteSpec = {
	id = "hyeonjin_everville_1",
	name = "현진에버빌 1차아파트",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-211..vw-218, vw-263)",
		"RoadNetwork.luau + Streets.luau + road_check.json (SchoolNorth 강남5길, 강남1길, 서측 보행자도로)",
		"Kakao Road View 2026-03 B28 (SchoolNorth 석재 담장·어두운 두겁석 + 소나무 식재대 확인)",
	},
	gridYawDeg = 6.0,

	buildings = {
		{ id = "vw-214-049317", x = 62.4, z = -233.8, w = 39.7, d = 12.5, rotDeg = -85.5 }, -- 106동(북동)
		{ id = "vw-263-049325", x = -89.8, z = -212.9, w = 47.3, d = 14.0, rotDeg = 73.9 }, -- 인접 고등학교 별관
		{ id = "vw-217-049316", x = 18.9, z = -202.5, w = 81.5, d = 13.7, rotDeg = 6.7 }, -- 105동
		{ id = "vw-213-049315", x = -41.2, z = -175.2, w = 24.6, d = 14.9, rotDeg = 6.7 }, -- 관리·복리동
		{ id = "vw-216-049314", x = -68.0, z = -149.8, w = 71.9, d = 12.7, rotDeg = 6.1 }, -- 103동
		{ id = "vw-218-049319", x = 35.9, z = -149.5, w = 89.4, d = 13.2, rotDeg = 6.4 }, -- 104동
		{ id = "vw-211-050523", x = -63.5, z = -95.1, w = 68.8, d = 13.0, rotDeg = 6.8 }, -- 102동
		{ id = "vw-215-015876", x = 38.9, z = -94.4, w = 96.1, d = 13.6, rotDeg = 6.6 }, -- 101동
		{ id = "vw-212-051900", x = -29.8, z = -81.3, w = 6.1, d = 5.4, rotDeg = 7.7 }, -- 정문 경비·관리실
	},

	-- 단지 바닥 포장(아스팔트 주차 마당 + 동 앞 인터로킹 보도)
	pads = {
		-- 102~103동 사이 주차장 아스팔트 마당
		{ center = { -64.68, -122.66 }, size = { 71.0, 32.5 }, yawDeg = 6.0, kind = "asphalt" },
		-- 101~104동 사이 주차장 아스팔트 마당
		{ center = { 36.58, -120.74 }, size = { 92.0, 31.5 }, yawDeg = 6.0, kind = "asphalt" },
		-- 104~105동 사이 주차장 아스팔트 마당
		{ center = { 30.94, -174.44 }, size = { 92.0, 31.5 }, yawDeg = 6.0, kind = "asphalt" },
		-- 103동 북측 서부 주차 마당
		{ center = { -80.4, -167.01 }, size = { 49.0, 14.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 105동 북측 주차 마당
		{ center = { 12.55, -225.04 }, size = { 74.0, 19.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 101동 남측 보행로
		{ center = { 40.33, -85.08 }, size = { 94.0, 3.2 }, yawDeg = 6.0, kind = "paving" },
		-- 101동 북측 보행로
		{ center = { 38.41, -103.28 }, size = { 94.0, 2.6 }, yawDeg = 6.0, kind = "paving" },
		-- 102동 북측 보행로
		{ center = { -63.74, -104.21 }, size = { 67.0, 3.0 }, yawDeg = 6.0, kind = "paving" },
		-- 103동 남측 보행로
		{ center = { -66.41, -141.53 }, size = { 69.5, 3.0 }, yawDeg = 6.0, kind = "paving" },
		-- 104동 남측 보행로
		{ center = { 37.0, -140.64 }, size = { 87.0, 3.0 }, yawDeg = 6.0, kind = "paving" },
		-- 105동 남측 보행로
		{ center = { 20.67, -193.22 }, size = { 78.5, 3.2 }, yawDeg = 6.0, kind = "paving" },
		-- 106동 서측 보행로
		{ center = { 52.03, -229.19 }, size = { 5.0, 27.0 }, yawDeg = 6.0, kind = "paving" },
	},

	-- 공도와 연결되는 단지 내부 순환 차로 및 보행로 (동서 차로 6.0도 격자 정렬)
	ways = {
		-- 중앙 진입 주축 (SchoolNorth 강남5길 공도 접속 → 정문 → 북부 순환)
		{
			name = "H1_CentralSpine",
			widthM = 6.2,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.12, 0.42, 0.74 },
			points = {
				{ -18.0, -61.0 },
				{ -18.5, -75.14 },
				{ -20.21, -101.44 },
				{ -20.26, -121.04 },
				{ -19.79, -154.78 },
				{ -21.43, -175.22 },
				{ -26.01, -204.4 },
				{ -27.73, -220.81 },
			},
		},
		-- 남측 횡단 간선 (서측 접속 -108.93,-112.2 ↔ 중앙축 ↔ 동측 강남1길 100.59,-133.1)
		{
			name = "H1_SouthCrossMain",
			widthM = 6.0,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.24, 0.74 },
			points = {
				{ -108.93, -112.2 },
				{ -99.83, -112.68 },
				{ -60.54, -116.81 },
				{ -20.26, -121.04 },
				{ 31.95, -126.53 },
				{ 84.16, -132.02 },
				{ 100.59, -133.1 },
			},
		},
		-- 102~103동 북측 주차 순환 통로 (6.0도 격자 정렬)
		{
			name = "H1_WestMidLoop",
			widthM = 5.8,
			kind = "drive",
			curbs = false,
			points = {
				{ -99.83, -112.68 },
				{ -103.23, -125.9 },
				{ -63.94, -130.03 },
				{ -20.68, -134.58 },
			},
		},
		-- 101~104동 남측 주차 순환 통로 (6.0도 격자 정렬)
		{
			name = "H1_EastSouthAisle",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			points = {
				{ -19.87, -107.71 },
				{ 33.34, -113.31 },
				{ 85.55, -118.79 },
				{ 84.16, -132.02 },
			},
		},
		-- 동북 횡단 간선 (중앙축 ↔ 104~105동 ↔ 동측 강남1길 93.78,-184.34)
		{
			name = "H1_NorthEastCross",
			widthM = 6.0,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.48 },
			points = {
				{ -21.43, -175.22 },
				{ 27.3, -180.34 },
				{ 77.52, -185.62 },
				{ 93.78, -184.34 },
			},
		},
		-- 104~105동 남측 주차 순환 통로 (6.0도 격자 정렬)
		{
			name = "H1_EastMidAisle",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			points = {
				{ -20.22, -161.77 },
				{ 28.71, -166.92 },
				{ 78.93, -172.19 },
				{ 77.52, -185.62 },
			},
		},
		-- 서북 순환로 (103동 서·북측 ↔ 관리동 북측 ↔ 중앙축)
		{
			name = "H1_NorthWestLoop",
			widthM = 5.4,
			kind = "drive",
			curbs = true,
			points = {
				{ -99.83, -112.68 },
				{ -105.21, -125.69 },
				{ -107.61, -147.56 },
				{ -109.02, -166.72 },
				{ -80.18, -169.75 },
				{ -57.81, -172.1 },
				{ -59.25, -185.82 },
				{ -22.95, -189.64 },
				{ -21.43, -175.22 },
			},
		},
		-- 최북단 105·106동 회차 순환 루프
		{
			name = "H1_NorthCourtLoop",
			widthM = 5.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.22 },
			points = {
				{ -27.73, -220.81 },
				{ 10.56, -224.84 },
				{ 44.87, -228.44 },
				{ 43.93, -237.39 },
				{ 9.62, -233.79 },
				{ -28.67, -229.76 },
				{ -27.73, -220.81 },
			},
		},
		-- 101~104동 중앙 녹지 보행 통로
		{
			name = "H1_SouthGreenWalkway",
			widthM = 2.4,
			kind = "walkway",
			curbs = true,
			points = {
				{ 15.06, -100.63 },
				{ 13.18, -118.53 },
				{ 11.2, -137.42 },
			},
		},
		-- 104~105동 중앙 녹지 보행 통로
		{
			name = "H1_NorthGreenWalkway",
			widthM = 2.4,
			kind = "walkway",
			curbs = true,
			points = {
				{ 21.75, -156.63 },
				{ 20.02, -173.04 },
				{ 17.98, -192.43 },
			},
		},
	},

	-- 2.5 × 5.0m 지상 주차 구획열(총 161면, yawDeg=6.0 동향 전개 + facingSign 지정)
	parkingRows = {
		-- 103동 남측 서부 주차열 (남향 12면)
		{
			name = "H1_103South_W",
			origin = { -96.89, -132.6 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 1,
			accessibleBays = { 12 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 103동 남측 동부 주차열 (남향 8면)
		{
			name = "H1_103South_E",
			origin = { -62.08, -136.26 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 8,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 13,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 102동 북측 주차열 (북향 16면)
		{
			name = "H1_102North",
			origin = { -76.82, -109.07 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.7,
			startNumber = 21,
			accessibleBays = { 8, 9 },
			evBays = { 15, 16 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 104동 남측 서부 주차열 (남향 6면)
		{
			name = "H1_104South_W",
			origin = { -6.48, -128.63 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.7,
			startNumber = 37,
			accessibleBays = { 1 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 104동 남측 동부 주차열 (남향 16면)
		{
			name = "H1_104South_E",
			origin = { 17.39, -131.14 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.69,
			startNumber = 43,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 101~104동 중앙 섬 북향 주차열 (북향 16면)
		{
			name = "H1_CentralEast_N",
			origin = { 31.55, -120.76 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.65,
			startNumber = 59,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 101동 북측 주차열 (북향 20면)
		{
			name = "H1_101North",
			origin = { 23.0, -106.49 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 20,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.72,
			startNumber = 75,
			accessibleBays = { 10, 11 },
			evBays = { 19, 20 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 105동 남측 서부 주차열 (남향 11면)
		{
			name = "H1_105South_W",
			origin = { -12.15, -182.53 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 11,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.67,
			startNumber = 95,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 105동 남측 동부 주차열 (남향 10면)
		{
			name = "H1_105South_E",
			origin = { 23.66, -186.29 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 10,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.64,
			startNumber = 106,
			accessibleBays = { 1 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 104동 북측 주차열 (북향 16면)
		{
			name = "H1_104North",
			origin = { 27.33, -160.94 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 116,
			evBays = { 15, 16 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 103동 북측 주차열 (북향 12면)
		{
			name = "H1_103North",
			origin = { -86.52, -163.05 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.63,
			startNumber = 132,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 105동 북측 주차열 (북향 18면)
		{
			name = "H1_105North",
			origin = { -6.69, -216.69 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 18,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.62,
			startNumber = 144,
			accessibleBays = { 9 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
	},

	-- 조경 화단(경계석 + 잔디/흙 + 소나무·느티나무·벚나무·단풍나무·회양목 생울타리)
	plantingBeds = {
		-- SchoolNorth(강남5길) 석재 담장 안쪽 소나무·생울타리 조경대 (로드뷰 B28 확인)
		{
			center = { 41.0, -81.03 },
			size = { 95.5, 3.4 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -43.0, dz = 0.2, species = "pine", age = "mature" },
				{ dx = -34.0, dz = 0.4, species = "pine", age = "mature" },
				{ dx = -24.0, dz = 0.0, species = "pine", age = "mid" },
				{ dx = -14.0, dz = 0.4, species = "pine", age = "mature" },
				{ dx = -4.0, dz = 0.6, species = "pine", age = "mature" },
				{ dx = 4.0, dz = 0.8, species = "pine", age = "mid" },
			},
		},
		-- 서남측 강남5길 경계 소나무 화단
		{
			center = { -91.26, -69.44 },
			size = { 13.0, 6.8 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -3.5, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 3.5, dz = 0.2, species = "pine", age = "mid" },
			},
		},
		-- 102~103동 사이 서부 중앙 녹지 화단
		{
			center = { -80.14, -121.54 },
			size = { 34.0, 6.5 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -12.0, dz = -1.0, species = "zelkova", age = "mature" },
				{ dx = -4.0, dz = 1.0, species = "cherry", age = "mid" },
				{ dx = 5.0, dz = -0.8, species = "maple", age = "mid" },
				{ dx = 13.0, dz = 0.8, species = "pine", age = "mature" },
			},
		},
		-- 101~104동 중앙 서부 공원 화단
		{
			center = { 1.82, -116.63 },
			size = { 18.0, 6.8 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -5.5, dz = -1.2, species = "zelkova", age = "mature" },
				{ dx = 0.0, dz = 1.5, species = "cherry", age = "mid" },
				{ dx = 5.5, dz = -1.0, species = "maple", age = "mid" },
			},
		},
		-- 101~104동 주차 섬 중앙 수목·생울타리 띠
		{
			center = { 52.82, -119.27 },
			size = { 46.0, 1.8 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -18.0, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = -6.0, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 6.0, dz = 0.0, species = "zelkova", age = "mid" },
				{ dx = 18.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
		-- 104~105동 사이 동부 수목 화단
		{
			center = { 47.91, -175.57 },
			size = { 44.0, 6.8 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -17.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -6.0, dz = 0.4, species = "zelkova", age = "mature" },
				{ dx = 6.0, dz = -0.4, species = "cherry", age = "mid" },
				{ dx = 17.0, dz = 0.0, species = "maple", age = "mid" },
			},
		},
		-- 103동 북측 고등학교 경계 완충 녹지대
		{
			center = { -83.17, -179.04 },
			size = { 40.0, 10.5 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -15.0, dz = -1.5, species = "pine", age = "mature" },
				{ dx = -5.0, dz = 1.5, species = "zelkova", age = "mature" },
				{ dx = 5.0, dz = -1.0, species = "cherry", age = "mid" },
				{ dx = 15.0, dz = 1.0, species = "pine", age = "mid" },
			},
		},
		-- 최북단 외곽 소나무·느티나무 완충 화단
		{
			center = { 10.02, -239.46 },
			size = { 62.0, 4.2 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -24.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -8.0, dz = 0.0, species = "zelkova", age = "mid" },
				{ dx = 8.0, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 24.0, dz = 0.0, species = "pine", age = "mature" },
			},
		},
		-- 동측 강남1길 남부 경계 조경대(동측 진입로 남쪽 이격)
		{
			center = { 91.2, -100.0 },
			size = { 3.0, 22.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -14.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -4.0, species = "cherry", age = "mid" },
				{ dx = 0.0, dz = 6.0, species = "pine", age = "mid" },
				{ dx = 0.0, dz = 14.0, species = "pine", age = "mature" },
			},
		},
		-- 동측 강남1길 중부 경계 조경대(동측 진입로 사이 이격)
		{
			center = { 86.0, -155.0 },
			size = { 3.0, 24.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -14.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -4.0, species = "maple", age = "mid" },
				{ dx = 0.0, dz = 6.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = 14.0, species = "cherry", age = "mid" },
			},
		},
		-- 서측 보행자도로 경계 완충 녹지대
		{
			center = { -101.5, -89.38 },
			size = { 3.2, 31.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -10.0, species = "pine", age = "mid" },
				{ dx = 0.0, dz = 0.0, species = "zelkova", age = "mid" },
				{ dx = 0.0, dz = 10.0, species = "pine", age = "mature" },
			},
		},
		-- 105동 북측 건물 전면 화단
		{
			center = { 23.72, -214.35 },
			size = { 52.0, 3.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -10.0, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 4.0, dz = 0.0, species = "cherry", age = "young" },
				{ dx = 18.0, dz = 0.0, species = "maple", age = "mid" },
			},
		},
	},

	-- 단지 경계 담장 및 펜스
	fences = {
		{ a = { -9.25, -73.64 }, b = { 93.69, -84.46 }, style = "stone_wall", heightM = 1.35 }, -- SchoolNorth 동부 석재 담장(로드뷰 B28 확인)
		{ a = { -99.28, -64.48 }, b = { -83.87, -66.1 }, style = "stone_wall", heightM = 1.35 }, -- SchoolNorth 서부 석재 담장
		{ a = { 94.65, -84.86 }, b = { 90.21, -127.13 }, style = "brown_ornate", heightM = 1.45 }, -- 동측 강남1길 남부 펜스
		{ a = { 89.06, -138.07 }, b = { 84.77, -178.84 }, style = "brown_ornate", heightM = 1.45 }, -- 동측 강남1길 중부 펜스
		{ a = { 83.52, -190.77 }, b = { 77.56, -247.46 }, style = "brown_ornate", heightM = 1.45 }, -- 동측 강남1길 북부 펜스
		{
			a = { -101.13, -64.78 },
			b = { -105.52, -106.55 },
			style = "brown_ornate",
			heightM = 1.4,
		}, -- 서측 남부 경계 펜스
		{
			a = { -106.56, -116.5 },
			b = { -112.62, -174.18 },
			style = "brown_ornate",
			heightM = 1.4,
		}, -- 서측 중부 경계 펜스
		{ a = { -107.8, -183.74 }, b = { -60.06, -188.76 }, style = "mesh_green", heightM = 1.6 }, -- 고등학교 별관 경계 메쉬 펜스
		{ a = { -37.02, -237.43 }, b = { 49.5, -246.52 }, style = "mesh_green", heightM = 1.5 }, -- 북측 외곽 경계 메쉬 펜스
	},

	-- 단지 출입구 문주 + 차단기 + 경비실
	gates = {
		{
			name = "H1_MainGateSouth",
			pos = { -18.5, -75.14 },
			yawDeg = 6.0,
			widthM = 7.6,
			label = "현진에버빌 1차",
			hasGuardHouse = true,
			hasBarrierArm = true,
		},
		{
			name = "H1_EastSouthGate",
			pos = { 89.63, -132.6 },
			yawDeg = 96.0,
			widthM = 6.8,
			label = "현진에버빌 1차 동문",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
		{
			name = "H1_EastNorthGate",
			pos = { 84.14, -184.81 },
			yawDeg = 96.0,
			widthM = 6.4,
			label = "현진에버빌 1차 북동문",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	-- 단지 부속 시설(어린이놀이터, 휴게 쉼터, 분리수거장, 자전거 거치대, 동 현관 광장)
	amenities = {
		{
			kind = "playground",
			pos = { -45.33, -125.15 },
			yawDeg = 6.0,
			size = { 15.0, 6.8 },
			label = "102·103동 어린이놀이터",
		},
		{
			kind = "playground",
			pos = { 1.17, -170.66 },
			yawDeg = 6.0,
			size = { 16.0, 6.8 },
			label = "104·105동 중앙 놀이터",
		},
		{
			kind = "bench_court",
			pos = { 21.21, -118.67 },
			yawDeg = 6.0,
			size = { 8.0, 5.4 },
			label = "중앙 휴게 쉼터",
		},
		{
			kind = "bench_court",
			pos = { -35.0, -195.5 },
			yawDeg = 6.0,
			size = { 7.0, 4.5 },
			label = "관리동 북측 쉼터",
		},
		{
			kind = "waste_shelter",
			pos = { -91.74, -107.5 },
			yawDeg = 6.0,
			size = { 5.4, 2.4 },
			label = "재활용 분리수거장(서남)",
		},
		{
			kind = "waste_shelter",
			pos = { 77.51, -137.86 },
			yawDeg = 6.0,
			size = { 5.4, 2.4 },
			label = "재활용 분리수거장(동중)",
		},
		{
			kind = "waste_shelter",
			pos = { 45.26, -219.94 },
			yawDeg = 6.0,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장(북부)",
		},
		{
			kind = "bike_rack",
			pos = { 7.57, -100.14 },
			yawDeg = 6.0,
			size = { 4.8, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { -47.32, -105.83 },
			yawDeg = 6.0,
			size = { 4.8, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { -59.21, -142.39 },
			yawDeg = 6.0,
			size = { 4.8, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { 49.43, -141.94 },
			yawDeg = 6.0,
			size = { 4.8, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { 37.82, -195.02 },
			yawDeg = 6.0,
			size = { 4.8, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { 53.02, -220.75 },
			yawDeg = 96.0,
			size = { 4.4, 1.8 },
		},
		{
			kind = "entrance_plaza",
			pos = { 38.4, -103.38 },
			yawDeg = 6.0,
			size = { 9.0, 2.6 },
			label = "101동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -63.23, -104.16 },
			yawDeg = 6.0,
			size = { 8.5, 2.6 },
			label = "102동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -66.17, -141.66 },
			yawDeg = 6.0,
			size = { 8.5, 2.6 },
			label = "103동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 32.53, -140.17 },
			yawDeg = 6.0,
			size = { 9.0, 2.6 },
			label = "104동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 21.41, -193.3 },
			yawDeg = 6.0,
			size = { 8.5, 2.6 },
			label = "105동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 51.84, -231.89 },
			yawDeg = 96.0,
			size = { 8.0, 2.8 },
			label = "106동 현관",
		},
	},
}

return HyeonjinEverville1
