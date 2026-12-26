--!strict
-- 화성드림파크 아파트 단지 대지 데이터 (강남1길 남측·강남8길 서측, 101~107동 + 상가동 + 관리·부속동).
-- 출처:
--   * VWorld 건물 외곽선 (VWorldBlocks.luau: vw-068, vw-071..vw-081 총 12동)
--   * RoadNetwork.luau + Streets.luau (SouthLane/강남1길, 동측 강남8길, 서측 보행자도로, 남측 정하로)

local Types = require(script.Parent.Types)

local HwaseongDreamPark: Types.SiteSpec = {
	id = "hwaseong_dream_park",
	name = "화성드림파크",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-068, vw-071..vw-081)",
		"RoadNetwork.luau + Streets.luau (SouthLane, 강남1길, 강남8길, 보행자도로, 정하로)",
	},
	gridYawDeg = 6.7,

	buildings = {
		{ id = "vw-068-014807", x = 145.9, z = 106.9, w = 42.5, d = 9.0, rotDeg = 6.3 }, -- 상가동
		{ id = "vw-081-016345", x = 212.4, z = 109.8, w = 61.8, d = 13.9, rotDeg = 6.6 }, -- 101동
		{ id = "vw-071-049308", x = 219.5, z = 137.7, w = 7.9, d = 4.2, rotDeg = -85.5 }, -- 부속동1
		{ id = "vw-074-047320", x = 206.6, z = 139.1, w = 7.6, d = 3.9, rotDeg = -83.0 }, -- 부속동2
		{ id = "vw-080-049904", x = 218.0, z = 158.1, w = 62.0, d = 13.9, rotDeg = 6.7 }, -- 103동
		{ id = "vw-072-046530", x = 143.8, z = 163.9, w = 60.4, d = 14.0, rotDeg = 7.3 }, -- 102동
		{ id = "vw-073-050510", x = 105.9, z = 178.6, w = 14.6, d = 14.5, rotDeg = 4.5 }, -- 관리동1
		{ id = "vw-078-049307", x = 109.4, z = 194.2, w = 15.1, d = 11.6, rotDeg = -83.0 }, -- 관리동2
		{ id = "vw-076-048495", x = 220.9, z = 211.6, w = 64.4, d = 14.0, rotDeg = 6.3 }, -- 105동
		{ id = "vw-075-048496", x = 137.9, z = 220.2, w = 72.6, d = 16.4, rotDeg = 6.7 }, -- 104동
		{ id = "vw-077-046918", x = 223.2, z = 266.6, w = 72.9, d = 15.9, rotDeg = 6.7 }, -- 107동
		{ id = "vw-079-046919", x = 143.8, z = 275.7, w = 73.5, d = 16.3, rotDeg = 6.7 }, -- 106동
	},

	-- 단지 바닥 포장(6개 중정 주차 아스팔트 + 중앙 녹지 + 동 전면 보행로)
	pads = {
		-- 북서측 중정(상가~102동 사이)
		{ center = { 145.0, 134.0 }, size = { 54.0, 38.0 }, yawDeg = 6.7, kind = "asphalt" },
		-- 북동측 중정(101~103동 사이)
		{ center = { 214.0, 134.0 }, size = { 60.0, 28.0 }, yawDeg = 6.7, kind = "asphalt" },
		-- 중앙 서측 중정(102~104동 사이)
		{ center = { 146.0, 192.0 }, size = { 56.0, 32.0 }, yawDeg = 6.7, kind = "asphalt" },
		-- 중앙 동측 중정(103~105동 사이)
		{ center = { 216.0, 184.0 }, size = { 62.0, 30.0 }, yawDeg = 6.7, kind = "asphalt" },
		-- 남서측 중정(104~106동 사이)
		{ center = { 144.0, 248.0 }, size = { 60.0, 30.0 }, yawDeg = 6.7, kind = "asphalt" },
		-- 남동측 중정(105~107동 사이)
		{ center = { 218.0, 240.0 }, size = { 60.0, 30.0 }, yawDeg = 6.7, kind = "asphalt" },
		-- 북서 중앙 녹지 공원(상가 남측)
		{ center = { 148.0, 135.0 }, size = { 26.0, 10.0 }, yawDeg = 6.7, kind = "grass" },
		-- 상가동 북측 보행 광장
		{ center = { 145.9, 100.2 }, size = { 42.0, 3.6 }, yawDeg = 6.3, kind = "paving" },
		-- 각 동 전면 인터로킹 보행로
		{ center = { 212.4, 118.6 }, size = { 61.0, 3.4 }, yawDeg = 6.6, kind = "paving" },
		{ center = { 218.0, 149.2 }, size = { 61.0, 3.4 }, yawDeg = 6.7, kind = "paving" },
		{ center = { 143.8, 155.0 }, size = { 60.0, 3.4 }, yawDeg = 7.3, kind = "paving" },
		{ center = { 220.9, 202.8 }, size = { 63.0, 3.4 }, yawDeg = 6.3, kind = "paving" },
		{ center = { 137.9, 210.0 }, size = { 71.0, 3.4 }, yawDeg = 6.7, kind = "paving" },
		{ center = { 223.2, 256.8 }, size = { 72.0, 3.4 }, yawDeg = 6.7, kind = "paving" },
		{ center = { 143.8, 265.6 }, size = { 72.0, 3.4 }, yawDeg = 6.7, kind = "paving" },
	},

	-- SouthLane/강남1길(북)과 강남8길(동)에 끊김 없이 연결되는 순환 차로망(동서 지선은 6.7° 격자 평행)
	ways = {
		-- 1) 중앙 주진입 종단축: SouthLane(강남1길) → 정문 → 중앙 간선 → 남측 중정
		{
			name = "DreamParkCentralSpine",
			widthM = 6.4,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.12, 0.48, 0.80 },
			points = {
				{ 170.5, 91.5 }, -- SouthLane/강남1길 접속
				{ 172.0, 104.0 },
				{ 174.5, 121.8 },
				{ 174.5, 134.8 },
				{ 176.5, 140.1 },
				{ 180.0, 187.2 },
				{ 184.0, 242.9 },
			},
		},
		-- 2) 1~2열 동측 중정 북측 순환로(6.7° 평행, 101동 남측~부속동 vw-071/074 북측)
		{
			name = "DreamParkCourt1EastNorth",
			widthM = 5.4,
			kind = "drive",
			curbs = false,
			speedBumps = { 0.45 },
			points = {
				{ 174.5, 134.8 },
				{ 245.0, 126.5 },
				{ 246.0, 142.0 },
			},
		},
		-- 3) 1~2열 서측 중정 북측 차로(6.7° 평행, 상가 남측)
		{
			name = "DreamParkCourt1WestNorth",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 174.5, 121.8 },
				{ 122.0, 128.0 },
				{ 122.0, 146.5 },
			},
		},
		-- 4) 1~2열 서측 중정 남측 차로(6.7° 평행, 102동 북측)
		{
			name = "DreamParkCourt1WestSouth",
			widthM = 5.8,
			kind = "drive",
			curbs = false,
			points = {
				{ 122.0, 146.5 },
				{ 176.5, 140.1 },
			},
		},
		-- 5) 2~3열 관통 차로(6.7° 평행): 관리동 전면 → 102~104동 → 103~105동 → 동문(강남8길 접속)
		{
			name = "DreamParkCourt2Cross",
			widthM = 6.0,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.25, 0.72 },
			points = {
				{ 120.0, 194.2 },
				{ 180.0, 187.2 },
				{ 260.5, 177.7 }, -- 동측 강남8길 접속
			},
		},
		-- 6) 3~4열 관통 차로(6.7° 평행): 104~106동 → 중앙 축 → 105~107동 → 강남8길 남동 접속
		{
			name = "DreamParkCourt3Cross",
			widthM = 6.0,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.30, 0.70 },
			points = {
				{ 120.0, 250.4 },
				{ 184.0, 242.9 },
				{ 266.0, 233.2 }, -- 동측 강남8길 남동 접속
			},
		},
		-- 7) 중앙 보행 산책로(정문 ~ 놀이터 ~ 중앙 축 서측)
		{
			name = "DreamParkWalkway",
			widthM = 2.4,
			kind = "walkway",
			curbs = true,
			points = {
				{ 168.0, 114.0 },
				{ 168.0, 136.0 },
				{ 170.0, 182.0 },
				{ 172.0, 236.0 },
			},
		},
	},

	-- 2.5 × 5.0m 지상 주차 구획열 (총 172면, 모든 열 yawDeg=6.7 동쪽 전개 + facingSign 지정)
	parkingRows = {
		-- Lot A1: 상가 남측 주차열 (12면, 남향 진입)
		{
			name = "LotA1_ShopSouth",
			origin = { 127.3, 121.6 },
			yawDeg = 6.7,
			facingSign = 1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.64,
			startNumber = 1,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot A2: 102동 북측 주차열 (16면, 북향 진입)
		{
			name = "LotA2_102North",
			origin = { 126.7, 151.8 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.70,
			startNumber = 13,
			accessibleBays = { 8, 9 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot B1: 101동 남측 주차열 (16면, 남향 진입)
		{
			name = "LotB1_101South",
			origin = { 193.3, 126.9 },
			yawDeg = 6.7,
			facingSign = 1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.72,
			startNumber = 29,
			evBays = { 1, 2 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot B2W: 103동 북서측 주차열 (6면, 북향 진입, 부속동 vw-074 서측)
		{
			name = "LotB2W_103NorthWest",
			origin = { 185.7, 139.2 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 45,
			accessibleBays = { 1 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot B2E: 103동 북동측 주차열 (6면, 북향 진입, 부속동 vw-071 동측)
		{
			name = "LotB2E_103NorthEast",
			origin = { 227.7, 134.3 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 51,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot C1: 102동 남측 주차열 (14면, 남향 진입)
		{
			name = "LotC1_102South",
			origin = { 127.3, 187.3 },
			yawDeg = 6.7,
			facingSign = 1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.72,
			startNumber = 57,
			accessibleBays = { 7, 8 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot C2: 104동 북측 주차열 (14면, 북향 진입)
		{
			name = "LotC2_104North",
			origin = { 128.7, 199.2 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.70,
			startNumber = 71,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot D1: 103동 남측 주차열 (16면, 남향 진입)
		{
			name = "LotD1_103South",
			origin = { 195.3, 179.3 },
			yawDeg = 6.7,
			facingSign = 1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.74,
			startNumber = 85,
			accessibleBays = { 8, 9 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot D2: 105동 북측 주차열 (16면, 북향 진입)
		{
			name = "LotD2_105North",
			origin = { 196.7, 191.2 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.70,
			startNumber = 101,
			evBays = { 15, 16 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot E1: 104동 남측 주차열 (14면, 남향 진입)
		{
			name = "LotE1_104South",
			origin = { 127.3, 243.5 },
			yawDeg = 6.7,
			facingSign = 1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 117,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot E2: 106동 북측 주차열 (14면, 북향 진입)
		{
			name = "LotE2_106North",
			origin = { 128.7, 255.4 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 131,
			accessibleBays = { 7 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot F1: 105동 남측 주차열 (14면, 남향 진입)
		{
			name = "LotF1_105South",
			origin = { 197.3, 235.3 },
			yawDeg = 6.7,
			facingSign = 1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 145,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot F2: 107동 북측 주차열 (14면, 북향 진입)
		{
			name = "LotF2_107North",
			origin = { 198.7, 247.2 },
			yawDeg = 6.7,
			facingSign = -1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 159,
			evBays = { 1, 2 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
	},

	-- 조경 화단(정문 소나무·중앙 녹지·동측 강남8길 및 남측 정하로 완충 숲띠)
	plantingBeds = {
		-- 정문 서측 소나무 화단
		{
			center = { 162.5, 100.5 },
			size = { 8.0, 4.4 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -2.2, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 2.2, dz = 0.0, species = "pine", age = "mid" },
			},
		},
		-- 정문 동측 소나무 화단
		{
			center = { 181.5, 98.2 },
			size = { 8.0, 4.4 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -2.2, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 2.2, dz = 0.0, species = "pine", age = "mature" },
			},
		},
		-- 북서 중정 녹지 화단(상가~102동 중앙)
		{
			center = { 155.0, 134.0 },
			size = { 12.0, 7.2 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -3.6, dz = -1.4, species = "zelkova", age = "mature" },
				{ dx = 3.2, dz = 1.4, species = "cherry", age = "mid" },
				{ dx = 0.0, dz = -1.8, species = "pine", age = "mid" },
			},
		},
		-- 동측 강남8길 경계 완충 녹지대(북반부, 차로 북측 이격)
		{
			center = { 252.0, 128.0 },
			size = { 3.2, 14.0 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -13.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -4.0, species = "zelkova", age = "mid" },
				{ dx = 0.0, dz = 4.5, species = "pine", age = "mid" },
				{ dx = 0.0, dz = 13.0, species = "cherry", age = "mid" },
			},
		},
		-- 동측 강남8길 경계 완충 녹지대(남반부)
		{
			center = { 259.5, 210.0 },
			size = { 3.6, 32.0 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -11.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 0.0, dz = 11.0, species = "pine", age = "mature" },
			},
		},
		-- 서측 보행자도로 경계 완충 녹지대(관리동 남측)
		{
			center = { 101.0, 248.0 },
			size = { 3.8, 42.0 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -15.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -4.0, species = "cherry", age = "mid" },
				{ dx = 0.0, dz = 7.0, species = "zelkova", age = "mid" },
				{ dx = 0.0, dz = 16.0, species = "pine", age = "mid" },
			},
		},
		-- 남측 정하로 경계 방음 소나무 숲띠(106~107동 남측)
		{
			center = { 184.0, 286.5 },
			size = { 116.0, 4.4 },
			yawDeg = 6.7,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -50.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -34.0, dz = 0.0, species = "zelkova", age = "mature" },
				{ dx = -16.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = 18.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 36.0, dz = 0.0, species = "zelkova", age = "mature" },
				{ dx = 50.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
	},

	-- 단지 경계 담장
	fences = {
		-- 북측 강남1길 면(정문 좌우)
		{ a = { 122.0, 102.0 }, b = { 166.5, 97.0 }, style = "stone_wall", heightM = 1.35 },
		{ a = { 177.5, 95.8 }, b = { 244.0, 88.2 }, style = "stone_wall", heightM = 1.35 },
		-- 동측 강남8길 경계(동문·남동문 구간 개방)
		{ a = { 246.5, 96.0 }, b = { 255.0, 172.0 }, style = "brown_ornate", heightM = 1.45 },
		{ a = { 256.5, 184.0 }, b = { 261.0, 227.0 }, style = "brown_ornate", heightM = 1.45 },
		{ a = { 262.5, 240.0 }, b = { 266.0, 276.0 }, style = "brown_ornate", heightM = 1.45 },
		-- 서측 보행자도로 경계
		{ a = { 120.0, 108.0 }, b = { 122.0, 146.0 }, style = "brown_ornate", heightM = 1.45 },
		{ a = { 96.0, 206.0 }, b = { 104.0, 294.0 }, style = "brown_ornate", heightM = 1.45 },
		-- 남측 정하로 경계
		{ a = { 106.0, 294.5 }, b = { 262.0, 276.5 }, style = "stone_wall", heightM = 1.45 },
	},

	-- 단지 출입구 문주 + 차단기 + 경비실
	gates = {
		-- 북쪽 정문은 아치가 없는 열린 입구라 Landmarks/DreamParkGate 가 짓는다(거리뷰 2026-04)
		{
			name = "DreamParkEastGate",
			pos = { 255.5, 178.2 },
			yawDeg = 96.7,
			widthM = 6.4,
			label = "화성드림파크 동문",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	-- 단지 부속 시설(어린이놀이터 2개소, 분리수거장 4개소, 자전거 거치대 6개소, 동 현관 광장 7개소, 쉼터 2개소)
	amenities = {
		-- 어린이놀이터 1 (북서 중정, 상가~102동 사이)
		{
			kind = "playground",
			pos = { 138.0, 136.0 },
			yawDeg = 6.7,
			size = { 12.0, 9.5 },
			label = "화성드림파크 제1어린이놀이터",
		},
		-- 어린이놀이터 2 (104~106동 동측 녹지 — 중앙 차로·주차열 완전 회피)
		{
			kind = "playground",
			pos = { 244.0, 214.0 },
			yawDeg = 6.7,
			size = { 10.0, 8.0 },
			label = "화성드림파크 제2어린이놀이터",
		},
		-- 재활용 분리수거장 4개소
		{
			kind = "waste_shelter",
			pos = { 244.0, 120.0 },
			yawDeg = 96.7,
			size = { 5.4, 2.4 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { 120.0, 152.0 },
			yawDeg = 6.7,
			size = { 5.4, 2.4 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { 250.0, 198.0 },
			yawDeg = 96.7,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { 116.0, 256.0 },
			yawDeg = 6.7,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장",
		},
		-- 자전거 거치대 6개소
		{ kind = "bike_rack", pos = { 196.0, 119.8 }, yawDeg = 6.6, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 158.0, 154.2 }, yawDeg = 7.3, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 202.0, 149.8 }, yawDeg = 6.7, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 154.0, 209.6 }, yawDeg = 6.7, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 205.0, 203.4 }, yawDeg = 6.3, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 160.0, 260.2 }, yawDeg = 6.7, size = { 4.8, 1.8 } },
		-- 동 현관 광장 7개소 (101~107동)
		{
			kind = "entrance_plaza",
			pos = { 212.4, 118.8 },
			yawDeg = 6.6,
			size = { 9.0, 3.6 },
			label = "101동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 143.8, 154.8 },
			yawDeg = 7.3,
			size = { 9.0, 3.6 },
			label = "102동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 218.0, 149.0 },
			yawDeg = 6.7,
			size = { 9.0, 3.6 },
			label = "103동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 137.9, 209.8 },
			yawDeg = 6.7,
			size = { 9.5, 3.6 },
			label = "104동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 220.9, 202.6 },
			yawDeg = 6.3,
			size = { 9.0, 3.6 },
			label = "105동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 143.8, 265.4 },
			yawDeg = 6.7,
			size = { 9.5, 3.6 },
			label = "106동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 223.2, 256.6 },
			yawDeg = 6.7,
			size = { 9.5, 3.6 },
			label = "107동 현관",
		},
		-- 주민 휴게 쉼터 2개소(차로·보행로 외측 이격)
		{ kind = "bench_court", pos = { 156.0, 134.5 }, yawDeg = 6.7, size = { 5.5, 4.2 } },
		{ kind = "bench_court", pos = { 165.0, 174.0 }, yawDeg = 6.7, size = { 5.5, 4.2 } },
	},
}

return HwaseongDreamPark
