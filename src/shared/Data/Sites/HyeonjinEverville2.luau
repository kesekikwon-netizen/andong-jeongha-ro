--!strict
-- 현진에버빌 2차아파트 단지 대지 데이터 (현진1차 서측, 201~204동 + 경비·관리실).
-- 출처:
--   * VWorld 건물 외곽선 (VWorldBlocks.luau: vw-226..vw-230)
--   * RoadNetwork.luau + road_check.json (강남5길, 강남1길, 동측 보행자도로, 서측·북측 연결로)
--   * 단지 내부 지상주차장 구획은 건물·차로 배치 기반 추정치 (verified = false).

local Types = require(script.Parent.Types)

local HyeonjinEverville2: Types.SiteSpec = {
	id = "hyeonjin_everville_2",
	name = "현진에버빌 2차아파트",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-226..vw-230)",
		"RoadNetwork.luau + road_check.json (강남5길, 강남1길, 동측 보행자도로, 현진에버빌2차 내부도로·북측통로·서측연결)",
	},
	gridYawDeg = 6.0,

	buildings = {
		{ id = "vw-230-049310", x = -150.2, z = -142.6, w = 60.6, d = 14.0, rotDeg = 6.6 }, -- 204동
		{ id = "vw-227-047929", x = -209.1, z = -116.6, w = 61.2, d = 15.3, rotDeg = 5.7 }, -- 203동
		{ id = "vw-226-051898", x = -215.6, z = -91.8, w = 6.1, d = 4.3, rotDeg = -87.0 }, -- 경비·관리실
		{ id = "vw-228-015875", x = -152.7, z = -70.1, w = 60.0, d = 12.8, rotDeg = 6.8 }, -- 201동
		{ id = "vw-229-047333", x = -216.3, z = -62.5, w = 60.5, d = 13.7, rotDeg = 6.5 }, -- 202동
	},

	-- 단지 바닥 포장(아스팔트 주차 마당 + 동 앞 인터로킹 보도)
	pads = {
		-- 201~204동 동부 중앙 아스팔트 주차 마당
		{ center = { -148.01, -107.12 }, size = { 56.0, 49.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 202~203동 서부 중앙 아스팔트 주차 마당
		{ center = { -209.76, -82.38 }, size = { 72.0, 12.7 }, yawDeg = 6.0, kind = "asphalt" },
		-- 203동 북측 아스팔트 주차 마당
		{ center = { -215.81, -135.18 }, size = { 49.0, 12.0 }, yawDeg = 6.0, kind = "asphalt" },
		-- 201동 북측 보행로
		{ center = { -153.65, -79.47 }, size = { 59.0, 3.4 }, yawDeg = 6.0, kind = "paving" },
		-- 202동 북측 보행로
		{ center = { -216.78, -72.64 }, size = { 58.0, 3.8 }, yawDeg = 6.0, kind = "paving" },
		-- 203동 남측 보행로
		{ center = { -207.79, -106.66 }, size = { 59.0, 3.2 }, yawDeg = 6.0, kind = "paving" },
		-- 204동 남측 보행로
		{ center = { -148.74, -133.18 }, size = { 58.0, 3.2 }, yawDeg = 6.0, kind = "paving" },
	},

	-- 공도와 연결되는 단지 내부 순환 차로 및 보행로 (동서 차로 6.0도 격자 정렬)
	ways = {
		-- 동측 정문 진입로 (강남5길·강남1길 공도 접속 → 정문 → 내부 순환)
		{
			name = "H2_EastEntrySpine",
			widthM = 6.2,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.2, 0.6 },
			points = {
				{ -114.0, -50.1 },
				{ -114.78, -61.78 },
				{ -117.58, -95.03 },
				{ -120.79, -125.56 },
			},
		},
		-- 중앙 동서 주간선 (6.0도 격자 정렬, 동측 진입로 ↔ 서측 연결)
		{
			name = "H2_CentralMainDrive",
			widthM = 6.0,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.32, 0.68 },
			points = {
				{ -117.58, -95.03 },
				{ -176.25, -88.86 },
				{ -215.04, -84.79 },
				{ -246.87, -81.44 },
				{ -252.34, -80.87 },
			},
		},
		-- 204동 남측 주차 순환 통로 (6.0도 격자 정렬)
		{
			name = "H2_EastNorthLoop",
			widthM = 5.4,
			kind = "drive",
			curbs = false,
			points = {
				{ -120.79, -125.56 },
				{ -174.99, -119.87 },
				{ -171.78, -89.33 },
			},
		},
		-- 서측·북측 외곽 순환로 (203·204동 북측 ↔ 동북 접속 -114.7,-162.38)
		{
			name = "H2_WestNorthPerimeterLoop",
			widthM = 5.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.42, 0.78 },
			points = {
				{ -246.87, -81.44 },
				{ -247.72, -108.7 },
				{ -247.45, -134.87 },
				{ -188.78, -141.04 },
				{ -187.2, -154.78 },
				{ -147.42, -158.96 },
				{ -114.7, -162.38 },
			},
		},
		-- 서남측 강남5길 보조 연결로 (-251.22,-33.9 접속)
		{
			name = "H2_WestSouthLink",
			widthM = 5.4,
			kind = "drive",
			curbs = true,
			points = {
				{ -252.34, -80.87 },
				{ -251.73, -55.99 },
				{ -251.22, -33.9 },
			},
		},
		-- 중앙 녹지·놀이터 남북 보행로
		{
			name = "H2_CentralWalkway",
			widthM = 2.2,
			kind = "walkway",
			curbs = true,
			points = {
				{ -155.63, -79.17 },
				{ -157.72, -99.06 },
				{ -161.17, -131.88 },
			},
		},
	},

	-- 2.5 × 5.0m 지상 주차 구획열(총 107면, yawDeg=6.0 동향 전개 + facingSign 지정)
	parkingRows = {
		-- 204동 남측 서부 주차열 (남향 4면)
		{
			name = "H2_204South_W",
			origin = { -171.13, -126.2 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 4,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 1,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 204동 남측 동부 주차열 (남향 13면)
		{
			name = "H2_204South_E",
			origin = { -156.71, -127.72 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 13,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 5,
			accessibleBays = { 6 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 201~204동 중앙 섬 북향 주차열 (북향 11면)
		{
			name = "H2_CentralNorth",
			origin = { -151.0, -116.45 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 11,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 18,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 201~204동 중앙 섬 남향 주차열 (남향 12면)
		{
			name = "H2_CentralSouth",
			origin = { -152.54, -97.59 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.69,
			startNumber = 29,
			evBays = { 11, 12 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 201동 북측 서부 주차열 (북향 8면)
		{
			name = "H2_201North_W",
			origin = { -179.61, -82.48 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 8,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.7,
			startNumber = 41,
			accessibleBays = { 8 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 201동 북측 동부 주차열 (북향 10면)
		{
			name = "H2_201North_E",
			origin = { -152.26, -85.35 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 10,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.71,
			startNumber = 49,
			accessibleBays = { 1 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 203동 남서측 주차열 (남향 8면)
		{
			name = "H2_WestNorth_W",
			origin = { -241.05, -88.29 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 8,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.64,
			startNumber = 59,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 203동 남동측 주차열 (남향 9면)
		{
			name = "H2_WestNorth_E",
			origin = { -206.74, -91.89 },
			yawDeg = 6.0,
			facingSign = 1,
			count = 9,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.65,
			startNumber = 67,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 202동 북측 주차열 (북향 18면)
		{
			name = "H2_202North",
			origin = { -240.27, -76.1 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 18,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.67,
			startNumber = 76,
			accessibleBays = { 1 },
			evBays = { 18 },
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
		-- 203동 북측 주차열 (북향 14면)
		{
			name = "H2_203North",
			origin = { -232.9, -130.37 },
			yawDeg = 6.0,
			facingSign = -1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.62,
			startNumber = 94,
			wheelStops = true,
			verified = false,
			observation = "VWorld 건물 외곽선·RoadNetwork 동간 배치 기반 추정",
		},
	},

	-- 조경 화단(경계석 + 잔디/흙 + 소나무·느티나무·벚나무·단풍나무·회양목 생울타리)
	plantingBeds = {
		-- 남측 강남5길 경계 소나무·생울타리 조경대(201동 남측)
		{
			center = { -151.59, -59.88 },
			size = { 59.0, 3.6 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -24.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -15.0, dz = 0.2, species = "pine", age = "mid" },
				{ dx = -6.0, dz = 0.3, species = "pine", age = "mature" },
				{ dx = 2.0, dz = 0.6, species = "zelkova", age = "mid" },
			},
		},
		-- 남측 강남5길 경계 소나무·생울타리 조경대(202동 남측)
		{
			center = { -215.65, -52.34 },
			size = { 58.0, 3.6 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -23.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -14.0, dz = 0.2, species = "pine", age = "mid" },
				{ dx = -5.0, dz = 0.4, species = "cherry", age = "mid" },
				{ dx = 3.0, dz = 0.6, species = "pine", age = "mature" },
			},
		},
		-- 201~204동 중앙 섬 수목·생울타리 화단
		{
			center = { -137.36, -108.64 },
			size = { 29.5, 11.2 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -11.0, dz = -2.0, species = "zelkova", age = "mature" },
				{ dx = -3.0, dz = 2.2, species = "cherry", age = "mid" },
				{ dx = 5.0, dz = -1.8, species = "maple", age = "mid" },
				{ dx = 11.5, dz = 1.5, species = "pine", age = "mature" },
			},
		},
		-- 203동 남서측 중앙 녹지 화단
		{
			center = { -230.95, -97.39 },
			size = { 21.0, 8.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -7.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -1.0, species = "zelkova", age = "mid" },
				{ dx = 7.0, dz = 0.5, species = "cherry", age = "mid" },
			},
		},
		-- 203동 남동측 중앙 녹지 화단
		{
			center = { -187.44, -101.97 },
			size = { 12.5, 8.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -3.5, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 0.5, dz = -1.0, species = "zelkova", age = "mature" },
				{ dx = 4.0, dz = 0.5, species = "pine", age = "mid" },
			},
		},
		-- 서측 외곽(x≈-250) 소나무·느티나무 완충 녹지대(서측 외곽 순환로 북측 이격)
		{
			center = { -249.5, -148.0 },
			size = { 3.2, 14.0 },
			yawDeg = 3.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -18.0, species = "pine", age = "mature" },
				{ dx = 0.2, dz = -9.0, species = "zelkova", age = "mature" },
				{ dx = -0.2, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 0.1, dz = 9.0, species = "cherry", age = "mid" },
				{ dx = -0.1, dz = 18.0, species = "pine", age = "mid" },
			},
		},
		-- 203동 북측 완충 녹지대
		{
			center = { -215.92, -145.73 },
			size = { 49.0, 6.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -19.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -6.0, dz = 0.2, species = "zelkova", age = "mature" },
				{ dx = 7.0, dz = -0.2, species = "pine", age = "mid" },
				{ dx = 19.0, dz = 0.0, species = "maple", age = "mid" },
			},
		},
		-- 204동 북측 성희여고 경계 완충 녹지대
		{
			center = { -151.0, -164.32 },
			size = { 56.0, 4.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -20.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -7.0, dz = 0.0, species = "zelkova", age = "mid" },
				{ dx = 7.0, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = 20.0, dz = 0.0, species = "pine", age = "mature" },
			},
		},
		-- 동측 보행자도로 경계 소나무·활엽수 조경대
		{
			center = { -112.32, -103.33 },
			size = { 3.2, 61.0 },
			yawDeg = 6.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -24.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -12.0, species = "zelkova", age = "mid" },
				{ dx = 0.0, dz = 0.0, species = "pine", age = "mid" },
				{ dx = 0.0, dz = 12.0, species = "cherry", age = "mid" },
				{ dx = 0.0, dz = 24.0, species = "pine", age = "mature" },
			},
		},
	},

	-- 단지 경계 담장 및 펜스
	fences = {
		{ a = { -245.24, -46.82 }, b = { -120.43, -59.94 }, style = "stone_wall", heightM = 1.35 }, -- 남측 강남5길 경계 석재 담장
		{
			a = { -106.09, -62.25 },
			b = { -116.02, -156.73 },
			style = "brown_ornate",
			heightM = 1.45,
		}, -- 동측 보행자도로 경계 펜스
		{ a = { -244.73, -147.23 }, b = { -186.1, -163.44 }, style = "mesh_green", heightM = 1.6 }, -- 북서측 경계 메쉬 펜스
		{ a = { -186.1, -163.44 }, b = { -118.48, -170.55 }, style = "mesh_green", heightM = 1.6 }, -- 북동측 성희여고 경계 메쉬 펜스
		{ a = { -251.0, -130.0 }, b = { -251.0, -78.0 }, style = "mesh_green", heightM = 1.5 }, -- 서측 외곽 경계 메쉬 펜스
	},

	-- 단지 출입구 문주 + 차단기 + 경비실
	gates = {
		{
			name = "H2_MainGateEast",
			pos = { -114.78, -61.78 },
			yawDeg = 6.0,
			widthM = 7.2,
			label = "현진에버빌 2차",
			hasGuardHouse = true,
			hasBarrierArm = true,
		},
		{
			name = "H2_WestGate",
			pos = { -250.29, -47.1 },
			yawDeg = 6.0,
			widthM = 5.4,
			label = "현진에버빌 2차 서문",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	-- 단지 부속 시설(어린이놀이터, 휴게 쉼터, 분리수거장, 자전거 거치대, 동 현관 광장)
	amenities = {
		{
			kind = "playground",
			pos = { -165.22, -106.31 },
			yawDeg = 6.0,
			size = { 10.6, 11.5 },
			label = "현진에버빌 2차 어린이놀이터",
		},
		{
			kind = "bench_court",
			pos = { -203.1, -100.32 },
			yawDeg = 6.0,
			size = { 9.5, 5.8 },
			label = "203동 앞 휴게 쉼터",
		},
		{
			kind = "waste_shelter",
			pos = { -126.5, -80.34 },
			yawDeg = 96.0,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장(동부)",
		},
		{
			kind = "waste_shelter",
			pos = { -241.91, -110.82 },
			yawDeg = 96.0,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장(서부)",
		},
		{
			kind = "bike_rack",
			pos = { -139.24, -81.09 },
			yawDeg = 6.0,
			size = { 4.6, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { -200.88, -74.41 },
			yawDeg = 6.0,
			size = { 4.6, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { -192.37, -108.28 },
			yawDeg = 6.0,
			size = { 4.6, 1.8 },
		},
		{
			kind = "bike_rack",
			pos = { -132.82, -134.85 },
			yawDeg = 6.0,
			size = { 4.6, 1.8 },
		},
		{
			kind = "entrance_plaza",
			pos = { -153.16, -79.63 },
			yawDeg = 6.0,
			size = { 8.5, 2.8 },
			label = "201동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -216.79, -72.74 },
			yawDeg = 6.0,
			size = { 8.5, 2.8 },
			label = "202동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -207.29, -106.72 },
			yawDeg = 6.0,
			size = { 8.5, 2.8 },
			label = "203동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -147.74, -133.29 },
			yawDeg = 6.0,
			size = { 8.5, 2.8 },
			label = "204동 현관",
		},
	},
}

return HyeonjinEverville2
