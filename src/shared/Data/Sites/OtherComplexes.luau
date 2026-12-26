--!strict
-- DistrictBounds 내 잔여 중·고층 복합단지 및 학교 부지 대지 데이터 목록 ({ Types.SiteSpec }):
--   1. 힐스타 (충효로 변 주상복합, vw-288-000001)
--   2. 남광빌딩·강남5길/2길 복합단지 (vw-180-011406, vw-178-015327, vw-394-000001)
--   3. 성희여자고등학교 교정 (DistrictBounds 내 x >= -252, z >= -254, vw-267-015328)

local Types = require(script.Parent.Types)

local Hillsta: Types.SiteSpec = {
	id = "hillsta",
	name = "힐스타",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-288-000001)",
		"RoadNetwork.luau (충효로, 강남1길)",
	},
	gridYawDeg = -18.5,

	buildings = {
		{ id = "vw-288-000001", x = 414.3, z = -5.4, w = 20.3, d = 12.9, rotDeg = 71.5 }, -- 힐스타
	},

	pads = {
		-- 동측 전면 아스팔트 주차·진입 마당
		{ center = { 426.0, -5.0 }, size = { 10.5, 22.0 }, yawDeg = -18.5, kind = "asphalt" },
		-- 남측 중정 주차 마당
		{ center = { 414.0, 8.2 }, size = { 24.0, 10.0 }, yawDeg = -4.0, kind = "asphalt" },
		-- 서측 소규모 주차 포켓
		{ center = { 402.5, -4.0 }, size = { 6.5, 14.0 }, yawDeg = -18.5, kind = "asphalt" },
		-- 주출입구 현관 보도
		{ center = { 421.8, -3.2 }, size = { 3.6, 8.0 }, yawDeg = -18.5, kind = "paving" },
	},

	ways = {
		-- 충효로 접속 진입로 → 동측 마당 → 남측 중정 순환
		{
			name = "HillstaDriveway",
			widthM = 4.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.35 },
			points = {
				{ 434.5, 5.2 }, -- 충효로 접속
				{ 426.0, 5.2 },
				{ 405.5, 6.2 },
			},
		},
		-- 동측 전면 진입 연결로(동측 주차열 동쪽)
		{
			name = "HillstaEastApron",
			widthM = 4.2,
			kind = "drive",
			curbs = false,
			points = {
				{ 430.2, 4.6 },
				{ 434.4, -7.8 },
			},
		},
	},

	-- 지상 주차 구획열 (총 16면)
	parkingRows = {
		-- 동측 전면 주차열 (6면, 동측 차로 방향 진입)
		{
			name = "HillstaEastLot",
			origin = { 425.2, -1.2 },
			yawDeg = 71.5,
			facingSign = 1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 1,
			accessibleBays = { 1 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·충효로 변 배치)",
		},
		-- 남측 중정 주차열 (6면, 북측 차로 방향 진입)
		{
			name = "HillstaSouthLot",
			origin = { 408.5, 11.2 },
			yawDeg = -4.0,
			facingSign = -1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.65,
			startNumber = 7,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·충효로 변 배치)",
		},
		-- 서측 마당 주차열 (4면, 서측 방향 진입)
		{
			name = "HillstaWestLot",
			origin = { 401.2, -1.0 },
			yawDeg = 71.5,
			facingSign = -1,
			count = 4,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.60,
			startNumber = 13,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·충효로 변 배치)",
		},
	},

	plantingBeds = {
		-- 북동측 충효로 변 화단(소나무·생울타리)
		{
			center = { 429.8, -18.2 },
			size = { 3.4, 4.4 },
			yawDeg = -18.5,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -1.0, species = "pine", age = "mid" },
				{ dx = 0.0, dz = 1.2, species = "cherry", age = "young" },
			},
		},
		-- 남동측 진입부 화단
		{
			center = { 426.2, 11.2 },
			size = { 3.4, 4.8 },
			yawDeg = -18.5,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = 0.0, species = "zelkova", age = "mid" },
			},
		},
		-- 서측 북부 완충 화단
		{
			center = { 404.5, -14.5 },
			size = { 2.8, 5.2 },
			yawDeg = -18.5,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
	},

	fences = {
		{ a = { 430.5, -17.5 }, b = { 432.5, -2.0 }, style = "brown_ornate", heightM = 1.25 },
		{ a = { 404.0, 14.2 }, b = { 426.5, 14.5 }, style = "stone_wall", heightM = 1.25 },
		{ a = { 398.5, -14.5 }, b = { 399.8, 4.5 }, style = "brown_ornate", heightM = 1.25 },
	},

	gates = {
		{
			name = "HillstaMainEntry",
			pos = { 431.0, 4.5 },
			yawDeg = 76.0,
			widthM = 5.6,
			label = "힐스타",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	amenities = {
		{
			kind = "entrance_plaza",
			pos = { 421.8, -3.2 },
			yawDeg = 71.5,
			size = { 5.8, 2.8 },
			label = "힐스타 주출입구",
		},
		{
			kind = "bike_rack",
			pos = { 419.5, -16.2 },
			yawDeg = -18.5,
			size = { 3.8, 1.6 },
		},
		{
			kind = "waste_shelter",
			pos = { 403.5, 9.8 },
			yawDeg = -4.0,
			size = { 4.2, 2.0 },
			label = "분리수거장",
		},
	},
}

local NamkwangComplex: Types.SiteSpec = {
	id = "namkwang_complex",
	name = "남광빌딩·강남5길 단지",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-180-011406, vw-178-015327, vw-394-000001)",
		"RoadNetwork.luau (충효로, 강남5길, 강남2길)",
	},
	gridYawDeg = 6.8,

	buildings = {
		{ id = "vw-180-011406", x = 395.4, z = -135.7, w = 78.1, d = 29.2, rotDeg = 6.8 }, -- 남광빌딩
		{ id = "vw-178-015327", x = 420.7, z = -85.7, w = 39.9, d = 29.0, rotDeg = 0.0 }, -- 강남5길 5
		{ id = "vw-394-000001", x = 380.1, z = -178.6, w = 25.8, d = 17.4, rotDeg = -83.3 }, -- 강남2길 60-16
	},

	pads = {
		-- 남광빌딩 동측 충효로 변 지상 주차장
		{ center = { 438.5, -139.0 }, size = { 7.5, 25.0 }, yawDeg = 6.8, kind = "asphalt" },
		-- 강남5길 5(vw-178) 북서측 전면 주차장
		{ center = { 382.0, -96.0 }, size = { 38.0, 7.0 }, yawDeg = 6.5, kind = "asphalt" },
		-- 강남5길 5(vw-178) 서측 상가 주차장
		{ center = { 391.0, -72.5 }, size = { 18.0, 11.5 }, yawDeg = 0.0, kind = "asphalt" },
		-- 충효로 지선 남측 상가 공용 주차장(vw-178 남동측 맞은편)
		{ center = { 428.0, -56.5 }, size = { 26.0, 10.0 }, yawDeg = 6.5, kind = "asphalt" },
		-- 강남2길 60-16(vw-394) 동측 지상 주차장
		{ center = { 409.5, -176.0 }, size = { 11.0, 22.0 }, yawDeg = 6.8, kind = "asphalt" },
		-- 남광빌딩 남측 보행 광장
		{ center = { 406.0, -120.5 }, size = { 42.0, 3.2 }, yawDeg = 6.8, kind = "paving" },
		-- 강남5길 5 남측 보행 광장
		{ center = { 420.0, -70.0 }, size = { 34.0, 3.0 }, yawDeg = 0.0, kind = "paving" },
	},

	ways = {
		-- 남광빌딩 동측 주차장 ↔ 충효로·강남5길 연결 차로(-83.2° 평행)
		{
			name = "NamkwangEastServiceDrive",
			widthM = 4.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 442.8, -151.5 }, -- 충효로·강남5길 북동 접속
				{ 446.1, -123.7 }, -- 충효로 남동 접속
			},
		},
		-- 강남5길 5 북서 주차장 ↔ 강남5길 진입 차로(6.5° 평행)
		{
			name = "Gangnam5NorthFrontDrive",
			widthM = 4.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 360.0, -99.8 }, -- 강남5길 접속
				{ 402.0, -104.6 },
			},
		},
		-- 강남5길 5 서측 주차장 ↔ 충효로 지선 연결 차로
		{
			name = "Gangnam5WestLotDrive",
			widthM = 4.6,
			kind = "drive",
			curbs = true,
			points = {
				{ 382.0, -68.8 },
				{ 402.0, -68.8 },
				{ 426.0, -66.5 },
			},
		},
		-- 충효로 지선 남측 주차장 진입 차로(6.5° 평행)
		{
			name = "ChunghyoSpurSouthDrive",
			widthM = 4.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 416.0, -61.8 }, -- 충효로 지선 접속
				{ 440.0, -64.5 },
			},
		},
		-- 강남2길 60-16 동측 주차장 ↔ 강남2길 접속 차로(6.8° 평행)
		{
			name = "Gangnam2EastLotDrive",
			widthM = 4.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 403.5, -162.5 }, -- 강남2길 접속
				{ 406.0, -184.0 },
			},
		},
		-- 남광빌딩 전면 보행 통로
		{
			name = "NamkwangPlazaWalk",
			widthM = 2.4,
			kind = "walkway",
			curbs = true,
			points = {
				{ 395.0, -120.2 },
				{ 432.0, -124.6 },
			},
		},
	},

	-- 상가·아파트 공용 지상 주차 구획열 (총 45면, 모든 동서 열 양수 yawDeg + facingSign 지정)
	parkingRows = {
		-- Lot 1: 남광빌딩 동측 충효로 변 주차열 (9면, 동측 차로 방향 진입)
		{
			name = "NamkwangEastLot",
			origin = { 437.5, -150.5 },
			yawDeg = -83.2,
			facingSign = -1,
			count = 9,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.72,
			startNumber = 1,
			accessibleBays = { 1 },
			evBays = { 8, 9 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·충효로 변 배치)",
		},
		-- Lot 2: 강남5길 남서측 전면 주차열 (6면, 북향 강남5길 진입)
		{
			name = "Gangnam5SouthWestLot",
			origin = { 362.0, -94.2 },
			yawDeg = 6.5,
			facingSign = -1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 10,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot 3: 강남5길 5 북서측 주차열 (6면, 북향 진입)
		{
			name = "Gangnam5NorthWestLot",
			origin = { 384.0, -97.5 },
			yawDeg = 6.5,
			facingSign = -1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 16,
			accessibleBays = { 6 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot 4: 강남5길 5 서측 중정 주차열 (6면, 남향 진입)
		{
			name = "Gangnam5WestCourtLot",
			origin = { 383.8, -74.5 },
			yawDeg = 0.0,
			facingSign = 1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 22,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot 5: 충효로 지선 남측 상가 공용 주차열 (8면, 북향 진입)
		{
			name = "ChunghyoSpurSouthLot",
			origin = { 418.0, -56.0 },
			yawDeg = 6.5,
			facingSign = -1,
			count = 8,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.64,
			startNumber = 28,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot 6: 충효로 지선 남동측 주차열 (3면, 동측 진입)
		{
			name = "ChunghyoSpurEastLot",
			origin = { 436.0, -51.0 },
			yawDeg = -83.5,
			facingSign = -1,
			count = 3,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.62,
			startNumber = 36,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot 7: 강남2길 60-16 동측 주차열 (7면, 서측 차로 방향 진입)
		{
			name = "Gangnam2EastLot",
			origin = { 410.8, -183.5 },
			yawDeg = -83.3,
			facingSign = 1,
			count = 7,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 39,
			accessibleBays = { 4 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
	},

	plantingBeds = {
		-- 남광빌딩 남측 가로 화단
		{
			center = { 412.0, -120.0 },
			size = { 14.0, 2.0 },
			yawDeg = 6.8,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -4.5, dz = 0.0, species = "maple", age = "young" },
				{ dx = 4.5, dz = 0.0, species = "cherry", age = "young" },
			},
		},
		-- 남광빌딩 동남 모서리 완충 화단
		{
			center = { 439.5, -124.5 },
			size = { 3.2, 4.4 },
			yawDeg = 6.8,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
		-- 강남5길 5 남측 화단 띠(차로 남측 이격)
		{
			center = { 422.0, -76.5 },
			size = { 14.0, 2.0 },
			yawDeg = 0.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -6.0, dz = 0.0, species = "ginkgo", age = "mid" },
				{ dx = 6.0, dz = 0.0, species = "maple", age = "mid" },
			},
		},
		-- 강남2길 60-16 남측 소규모 녹지
		{
			center = { 409.5, -163.0 },
			size = { 6.0, 2.4 },
			yawDeg = 6.8,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
	},

	fences = {
		{ a = { 414.5, -187.0 }, b = { 414.5, -165.0 }, style = "brown_ornate", heightM = 1.3 },
		{ a = { 416.0, -52.5 }, b = { 438.0, -55.0 }, style = "stone_wall", heightM = 1.2 },
	},

	gates = {
		{
			name = "NamkwangParkingGate",
			pos = { 404.0, -164.5 },
			yawDeg = 6.8,
			widthM = 5.4,
			label = "남광빌딩 주차장",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	amenities = {
		{
			kind = "entrance_plaza",
			pos = { 398.0, -119.5 },
			yawDeg = 6.8,
			size = { 9.0, 3.4 },
			label = "남광빌딩 주출입구",
		},
		{
			kind = "entrance_plaza",
			pos = { 418.0, -70.0 },
			yawDeg = 0.0,
			size = { 8.0, 3.0 },
			label = "강남5길 5 출입구",
		},
		{
			kind = "entrance_plaza",
			pos = { 391.5, -178.0 },
			yawDeg = -83.3,
			size = { 6.5, 3.0 },
			label = "강남2길 60-16 출입구",
		},
		{ kind = "bike_rack", pos = { 426.0, -118.0 }, yawDeg = 6.8, size = { 4.5, 1.8 } },
		{ kind = "bike_rack", pos = { 404.0, -76.5 }, yawDeg = 0.0, size = { 4.2, 1.8 } },
		{
			kind = "waste_shelter",
			pos = { 403.5, -151.0 },
			yawDeg = 6.8,
			size = { 4.8, 2.2 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { 376.5, -75.0 },
			yawDeg = 0.0,
			size = { 4.4, 2.2 },
			label = "재활용 분리수거장",
		},
		{ kind = "bench_court", pos = { 409.0, -115.5 }, yawDeg = 6.8, size = { 5.6, 3.8 } },
	},
}

local SeongheeGirlsHigh: Types.SiteSpec = {
	id = "seonghee_girls_high",
	name = "성희여자고등학교",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-267-015328)",
		"DistrictBounds.luau (x >= -252, z >= -254)",
	},
	gridYawDeg = 15.7,

	buildings = {
		{ id = "vw-267-015328", x = -189.5, z = -194.7, w = 101.2, d = 24.1, rotDeg = 15.7 }, -- 본관
	},

	pads = {
		-- 북측 학교 운동장(마사토 트랙/구장)
		{ center = { -214.0, -238.0 }, size = { 60.0, 22.0 }, yawDeg = 0.0, kind = "soil" },
		-- 운동장 동측 교직원 주차장 아스팔트
		{ center = { -158.0, -237.0 }, size = { 38.0, 22.0 }, yawDeg = 0.0, kind = "asphalt" },
		-- 본관 남측 교정 보행 광장
		{ center = { -192.0, -166.5 }, size = { 76.0, 10.0 }, yawDeg = 0.0, kind = "paving" },
		-- 북서측 녹지 잔디 쉼터
		{ center = { -244.0, -222.0 }, size = { 10.0, 20.0 }, yawDeg = 0.0, kind = "grass" },
	},

	ways = {
		-- 동측 교문 진입로 → 교직원 주차장 중앙 차로(0° 평행)
		{
			name = "SeongheeCampusDrive",
			widthM = 5.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.30, 0.70 },
			points = {
				{ -122.0, -172.0 }, -- 동측 진입 접속
				{ -130.0, -172.0 },
				{ -132.0, -220.0 },
				{ -136.0, -237.0 },
				{ -176.0, -237.0 },
			},
		},
		-- 본관 남측 진입 보행로
		{
			name = "SeongheeFrontWalk",
			widthM = 3.2,
			kind = "walkway",
			curbs = true,
			points = {
				{ -130.0, -167.0 },
				{ -188.0, -166.5 },
				{ -238.0, -166.5 },
			},
		},
	},

	-- 교직원 지상 주차 구획열 (총 24면, yawDeg=0.0 동쪽 전개 + facingSign 지정)
	parkingRows = {
		-- 북측 교직원 주차열 1 (12면, 남측 차로 진입)
		{
			name = "SeongheeStaffNorth",
			origin = { -172.0, -243.5 },
			yawDeg = 0.0,
			facingSign = 1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.62,
			startNumber = 1,
			accessibleBays = { 1, 2 },
			wheelStops = true,
			verified = false,
			observation = "추정 (교정 북동측 교직원 주차장)",
		},
		-- 북측 교직원 주차열 2 (12면, 북측 차로 진입)
		{
			name = "SeongheeStaffSouth",
			origin = { -172.0, -230.5 },
			yawDeg = 0.0,
			facingSign = -1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.58,
			startNumber = 13,
			evBays = { 12 },
			wheelStops = true,
			verified = false,
			observation = "추정 (교정 북동측 교직원 주차장)",
		},
	},

	-- 교정 외곽 소나무·생울타리 화단(DistrictBounds 내 x >= -252, z >= -254 준수)
	plantingBeds = {
		-- 북측 경계 소나무 숲띠
		{
			center = { -192.0, -251.5 },
			size = { 112.0, 3.6 },
			yawDeg = 0.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -50.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -34.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -18.0, dz = 0.0, species = "zelkova", age = "mature" },
				{ dx = -2.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 14.0, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = 30.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 48.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
		-- 서측 경계 소나무·생울타리 띠
		{
			center = { -249.5, -206.0 },
			size = { 3.6, 82.0 },
			yawDeg = 0.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -34.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -18.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = 0.0, species = "zelkova", age = "mid" },
				{ dx = 0.0, dz = 18.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = 34.0, species = "cherry", age = "mid" },
			},
		},
		-- 남측 경계 완충 화단
		{
			center = { -190.0, -161.2 },
			size = { 96.0, 3.0 },
			yawDeg = 0.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -40.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -20.0, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = 0.0, dz = 0.0, species = "zelkova", age = "mature" },
				{ dx = 20.0, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 40.0, dz = 0.0, species = "pine", age = "mature" },
			},
		},
	},

	-- 교정 외곽 담장(x >= -252, z >= -254 준수)
	fences = {
		{ a = { -251.5, -253.5 }, b = { -130.0, -253.5 }, style = "brown_ornate", heightM = 1.65 },
		{ a = { -251.5, -253.5 }, b = { -251.5, -160.0 }, style = "brown_ornate", heightM = 1.65 },
		{ a = { -251.5, -160.0 }, b = { -126.0, -160.0 }, style = "stone_wall", heightM = 1.50 },
		{ a = { -126.0, -225.0 }, b = { -126.0, -178.0 }, style = "brown_ornate", heightM = 1.55 },
	},

	gates = {
		{
			name = "SeongheeMainGate",
			pos = { -126.0, -172.0 },
			yawDeg = 90.0,
			widthM = 7.0,
			label = "성희여자고등학교",
			hasGuardHouse = true,
			hasBarrierArm = false,
		},
	},

	amenities = {
		{
			kind = "entrance_plaza",
			pos = { -186.0, -168.0 },
			yawDeg = 0.0,
			size = { 12.0, 4.5 },
			label = "성희여고 본관 현관",
		},
		{
			kind = "bike_rack",
			pos = { -146.0, -163.5 },
			yawDeg = 0.0,
			size = { 6.0, 2.0 },
		},
		{
			kind = "waste_shelter",
			pos = { -128.0, -224.0 },
			yawDeg = 90.0,
			size = { 4.8, 2.2 },
			label = "학교 분리수거장",
		},
		{
			kind = "bench_court",
			pos = { -232.0, -223.0 },
			yawDeg = 0.0,
			size = { 7.0, 4.8 },
		},
	},
}

local OtherComplexes: { Types.SiteSpec } = {
	Hillsta,
	NamkwangComplex,
	SeongheeGirlsHigh,
}

return OtherComplexes
