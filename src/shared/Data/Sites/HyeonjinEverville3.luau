--!strict
-- 현진에버빌 3차 아파트 단지 대지 데이터 (강남1길 남측, 301~308동 + 상가동 + 관리·부속동).
-- 출처:
--   * VWorld 건물 외곽선 (VWorldBlocks.luau: vw-324, vw-326..vw-336 총 12동)
--   * RoadNetwork.luau + Streets.luau (SouthLane/강남1길, 서측 강남1길, 동측 보행자도로, 남측 정하로)
--   * Kakao Road View 2026-03 (B42 정문 문주·석재 기둥·캐노피/경비실·소나무 식재)

local Types = require(script.Parent.Types)

local HyeonjinEverville3: Types.SiteSpec = {
	id = "hyeonjin_everville_3",
	name = "현진에버빌3차",
	verified = false,
	sources = {
		"VWorldBlocks.luau (vw-324, vw-326..vw-336)",
		"RoadNetwork.luau + Streets.luau (SouthLane, 강남1길, 보행자도로, 정하로)",
		"Kakao Road View 2026-03 B42 (정문 문주·경비실·소나무 조경)",
	},
	gridYawDeg = 7.0,

	buildings = {
		{ id = "vw-324-015852", x = 47.6, z = 116.5, w = 37.4, d = 8.4, rotDeg = 6.5 }, -- 상가동
		{ id = "vw-334-048492", x = 45.7, z = 132.4, w = 47.8, d = 13.0, rotDeg = 7.4 }, -- 301동
		{ id = "vw-332-015851", x = -27.8, z = 141.3, w = 64.0, d = 14.0, rotDeg = 7.3 }, -- 302동
		{ id = "vw-328-050507", x = 50.9, z = 159.2, w = 6.4, d = 4.2, rotDeg = 3.9 }, -- 동측 부속동
		{ id = "vw-333-050508", x = 5.1, z = 161.4, w = 6.1, d = 4.9, rotDeg = -84.4 }, -- 중앙 부속동
		{ id = "vw-336-048493", x = 50.4, z = 185.4, w = 47.4, d = 14.6, rotDeg = 7.6 }, -- 303동
		{ id = "vw-331-048494", x = -21.8, z = 194.0, w = 63.8, d = 13.5, rotDeg = 6.5 }, -- 304동
		{ id = "vw-327-046529", x = 74.7, z = 207.9, w = 20.5, d = 10.0, rotDeg = -83.2 }, -- 관리동
		{ id = "vw-329-049304", x = 56.7, z = 237.4, w = 43.3, d = 16.5, rotDeg = 6.8 }, -- 305동
		{ id = "vw-330-049306", x = -12.8, z = 245.0, w = 71.3, d = 19.4, rotDeg = 6.7 }, -- 306동
		{ id = "vw-335-050506", x = 57.1, z = 281.9, w = 56.3, d = 20.2, rotDeg = 7.4 }, -- 307동
		{ id = "vw-326-049305", x = -11.3, z = 291.4, w = 64.9, d = 19.6, rotDeg = 7.5 }, -- 308동
	},

	-- 단지 바닥 포장(중정 주차 아스팔트 + 중앙 녹지 + 동 앞 인터로킹 보도)
	pads = {
		-- 북서측 302동 전면 주차·진입 마당
		{ center = { -26.0, 126.0 }, size = { 54.0, 11.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- (x 75..115, z 110..180 동측 등록 공원 구역은 lane signs 놀이터 부지로 완전 개방 유지)
		-- 북동 상가동 동쪽 회차 마당(turning head, CadastralLand_park 서변 바깥)
		{ center = { 62.5, 116.0 }, size = { 9.0, 8.5 }, yawDeg = 7.0, kind = "asphalt" },
		-- 1~2열 서측 중정 주차장(302~304동 사이)
		{ center = { -28.0, 170.0 }, size = { 56.0, 26.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- 1~2열 동측 중정 주차장(301~303동 사이, CadastralLand_park 서변 바깥)
		{ center = { 44.5, 159.0 }, size = { 48.0, 34.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- 2~3열 서측 중정 주차장(304~306동 사이)
		{ center = { -22.0, 219.0 }, size = { 58.0, 26.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- 2~3열 동측 중정 주차장(303~305동 사이, 관리동 서측)
		{ center = { 44.0, 211.0 }, size = { 42.0, 28.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- 3~4열 서측 중정 주차장(306~308동 사이)
		{ center = { -16.0, 268.5 }, size = { 56.0, 22.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- 3~4열 동측 중정 주차장(305~307동 사이)
		{ center = { 54.0, 260.0 }, size = { 46.0, 22.0 }, yawDeg = 7.0, kind = "asphalt" },
		-- 중앙 녹지 광장(302동 남측 소공원)
		{ center = { -14.0, 155.0 }, size = { 18.0, 9.0 }, yawDeg = 7.0, kind = "grass" },
		-- 상가동 북측 보행 광장
		{ center = { 47.6, 110.2 }, size = { 38.0, 3.8 }, yawDeg = 6.5, kind = "paving" },
		-- 각 동 전면 인터로킹 보행로
		{ center = { 45.7, 140.8 }, size = { 47.0, 3.4 }, yawDeg = 7.4, kind = "paving" },
		{ center = { -27.8, 150.2 }, size = { 63.0, 3.4 }, yawDeg = 7.3, kind = "paving" },
		{ center = { 50.4, 176.2 }, size = { 47.0, 3.4 }, yawDeg = 7.6, kind = "paving" },
		{ center = { -21.8, 185.2 }, size = { 63.0, 3.4 }, yawDeg = 6.5, kind = "paving" },
		{ center = { 56.7, 227.2 }, size = { 43.0, 3.4 }, yawDeg = 6.8, kind = "paving" },
		{ center = { -12.8, 233.4 }, size = { 70.0, 3.4 }, yawDeg = 6.7, kind = "paving" },
		{ center = { 57.1, 269.8 }, size = { 55.0, 3.4 }, yawDeg = 7.4, kind = "paving" },
		{ center = { -11.3, 279.6 }, size = { 64.0, 3.4 }, yawDeg = 7.5, kind = "paving" },
	},

	-- SouthLane/강남1길(북·서·동)과 끊김 없이 이어지는 단지 내부 순환 차로망(동서 지선은 7.0° 격자 평행)
	ways = {
		-- 1) 중앙 주진입 종단축: SouthLane(강남1길) → 정문 → 중앙 간선 → 3~4열 중정
		{
			name = "Everville3CentralSpine",
			widthM = 6.4,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.10, 0.42, 0.74 },
			points = {
				{ 7.2, 106.5 }, -- SouthLane/강남1길 접속
				{ 8.0, 117.1 },
				{ 12.5, 156.5 },
				{ 13.5, 165.1 },
				{ 13.5, 169.5 },
				{ 20.5, 213.8 },
				{ 28.0, 263.1 },
			},
		},
		-- 2) 북측 외곽 연결로: 서측 강남1길(-69, 112) → 302동 북측(7.0° 평행) → 정문 축 → 상가동 북측(공원 서쪽 경계 바깥)
		{
			name = "Everville3NorthConnector",
			widthM = 5.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.35 },
			points = {
				{ -68.5, 112.5 }, -- 서측 강남1길 접속
				{ -56.0, 125.0 },
				{ 8.0, 117.1 }, -- 중앙 주진입축 교차(dz/dx = -tan 7°)
				{ 22.0, 121.0 },
				{ 65.5, 115.7 }, -- CadastralLand_park 서변(70.2, 109.3) 바깥에서 정지
			},
		},
		-- 3) 1~2열 동측 북반부 순환 차로(7.0° 평행, 301동 남측~회차, CadastralLand_park 비침범)
		{
			name = "Everville3EastLoop",
			widthM = 5.6,
			kind = "drive",
			curbs = true,
			speedBumps = { 0.50 },
			points = {
				{ 69.0, 149.6 },
				{ 12.5, 156.5 },
			},
		},
		-- 4) 1~2열 동측 남반부 차로(7.0° 평행, 부속동 vw-328 남측 회차, CadastralLand_park 비침범)
		{
			name = "Everville3Court1EastSouth",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 13.5, 169.5 },
				{ 69.0, 162.7 },
				{ 69.0, 149.6 },
			},
		},
		-- 5) 1~2열 서측 중정 주차 차로(7.0° 평행, 302~304동 사이)
		{
			name = "Everville3Court1West",
			widthM = 6.0,
			kind = "drive",
			curbs = false,
			speedBumps = { 0.50 },
			points = {
				{ 13.5, 165.1 },
				{ -54.0, 173.4 },
			},
		},
		-- 6) 2~3열 서측 중정 주차 차로(7.0° 평행, 304~306동 사이)
		{
			name = "Everville3Court2West",
			widthM = 6.0,
			kind = "drive",
			curbs = false,
			speedBumps = { 0.45 },
			points = {
				{ 20.5, 213.8 },
				{ -46.0, 222.0 },
			},
		},
		-- 7) 2~3열 동측 중정 주차 차로(7.0° 평행, 303~305동 사이, 관리동 전면)
		{
			name = "Everville3Court2East",
			widthM = 5.8,
			kind = "drive",
			curbs = false,
			points = {
				{ 20.5, 213.8 },
				{ 64.5, 208.4 },
			},
		},
		-- 8) 3~4열 서측 중정 주차 차로(7.0° 평행, 306~308동 사이)
		{
			name = "Everville3Court3West",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 28.0, 263.1 },
				{ -40.0, 271.5 },
			},
		},
		-- 9) 3~4열 동측 중정 주차 차로(7.0° 평행, 305~307동 사이)
		{
			name = "Everville3Court3East",
			widthM = 5.6,
			kind = "drive",
			curbs = false,
			points = {
				{ 28.0, 263.1 },
				{ 76.0, 257.2 },
			},
		},
		-- 10) 중앙 녹지·놀이터 보행 산책로(주차 구획 외측 중앙 통로)
		{
			name = "Everville3CentralWalk",
			widthM = 2.4,
			kind = "walkway",
			curbs = true,
			points = {
				{ -2.0, 146.0 },
				{ -2.0, 158.0 },
				{ 2.0, 186.0 },
				{ 10.0, 212.0 },
				{ 14.0, 244.0 },
			},
		},
	},

	-- 2.5 × 5.0m 지상 주차 구획열 (총 174면, 모든 열 yawDeg=7.0 동쪽 전개 + facingSign 지정)
	parkingRows = {
		-- Lot A1: 302동 남측 주차열 (16면, 남향 진입)
		{
			name = "LotA1_302South",
			origin = { -50.7, 166.9 },
			yawDeg = 7.0,
			facingSign = 1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.72,
			startNumber = 1,
			accessibleBays = { 8, 9 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot A2: 304동 북측 주차열 (16면, 북향 진입)
		{
			name = "LotA2_304North",
			origin = { -49.3, 178.9 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.70,
			startNumber = 17,
			evBays = { 15, 16 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot B1: 301동 남측 주차열 (14면, 남향 진입)
		{
			name = "LotB1_301South",
			origin = { 26.3, 148.9 },
			yawDeg = 7.0,
			facingSign = 1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 33,
			accessibleBays = { 7 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot B2: 303동 북측 주차열 (14면, 북향 진입)
		{
			name = "LotB2_303North",
			origin = { 31.2, 173.2 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 47,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot C1: 304동 남측 주차열 (16면, 남향 진입)
		{
			name = "LotC1_304South",
			origin = { -42.7, 215.5 },
			yawDeg = 7.0,
			facingSign = 1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.74,
			startNumber = 61,
			accessibleBays = { 8, 9 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot C2: 306동 북측 주차열 (16면, 북향 진입)
		{
			name = "LotC2_306North",
			origin = { -41.3, 227.5 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 16,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.70,
			startNumber = 77,
			evBays = { 1, 2 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot D1: 303동 남측 주차열 (12면, 남향 진입, 관리동 서측)
		{
			name = "LotD1_303South",
			origin = { 28.3, 207.0 },
			yawDeg = 7.0,
			facingSign = 1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.65,
			startNumber = 93,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot D2: 305동 북측 주차열 (12면, 북향 진입)
		{
			name = "LotD2_305North",
			origin = { 29.7, 218.5 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 105,
			accessibleBays = { 6 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot E1: 306동 남측 주차열 (14면, 남향 진입)
		{
			name = "LotE1_306South",
			origin = { -35.7, 265.2 },
			yawDeg = 7.0,
			facingSign = 1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 117,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot E2: 308동 북측 주차열 (14면, 북향 진입)
		{
			name = "LotE2_308North",
			origin = { -34.3, 276.6 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 14,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.68,
			startNumber = 131,
			accessibleBays = { 7 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot F1: 305동 남측 주차열 (12면, 남향 진입)
		{
			name = "LotF1_305South",
			origin = { 38.3, 256.1 },
			yawDeg = 7.0,
			facingSign = 1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.64,
			startNumber = 145,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot F2: 307동 북측 주차열 (12면, 북향 진입)
		{
			name = "LotF2_307North",
			origin = { 39.7, 267.4 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 12,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.66,
			startNumber = 157,
			evBays = { 11, 12 },
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
		-- Lot G: 302동 북측 방문·상가 주차열 (6면, 북향 진입)
		{
			name = "LotG_302North",
			origin = { -37.3, 128.6 },
			yawDeg = 7.0,
			facingSign = -1,
			count = 6,
			bayWidthM = 2.5,
			bayDepthM = 5.0,
			fillRate = 0.60,
			startNumber = 169,
			wheelStops = true,
			verified = false,
			observation = "추정 (VWorld 건물 배치·도로망 기반)",
		},
	},

	-- 조경 화단(정문 B42 소나무 군식 + 중앙 녹지 + 외곽 완충 녹지대)
	plantingBeds = {
		-- 정문 서측 B42 소나무 조경 화단(북측 진입로 남쪽 이격)
		{
			center = { -4.0, 127.0 },
			size = { 9.0, 4.0 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -3.2, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 0.4, dz = -0.4, species = "pine", age = "mature" },
				{ dx = 3.4, dz = 0.4, species = "pine", age = "mid" },
			},
		},
		-- 정문 동측 B42 소나무 조경 화단(북측 진입로 남쪽 이격)
		{
			center = { 18.8, 126.5 },
			size = { 8.5, 4.0 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -2.6, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 2.6, dz = -0.4, species = "pine", age = "mature" },
			},
		},
		-- 중앙 녹지 소공원 화단(느티나무·벚나무·소나무)
		{
			center = { -14.0, 155.0 },
			size = { 12.0, 6.2 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -3.8, dz = -1.2, species = "zelkova", age = "mature" },
				{ dx = 0.0, dz = 1.2, species = "cherry", age = "mid" },
				{ dx = 3.8, dz = -1.0, species = "pine", age = "mature" },
			},
		},
		-- 1~2열 동측 중정 부속동(vw-328) 서측 녹지 섬
		{
			center = { 34.0, 160.8 },
			size = { 14.0, 4.4 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -4.2, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = 0.4, dz = 0.0, species = "zelkova", age = "mid" },
				{ dx = 4.6, dz = 0.0, species = "pine", age = "mid" },
			},
		},
		-- 서측 강남1길 경계 완충 녹지대(북반부)
		{
			center = { -57.5, 168.0 },
			size = { 3.4, 34.0 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -12.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = -4.0, species = "zelkova", age = "mid" },
				{ dx = 0.0, dz = 4.5, species = "pine", age = "mid" },
				{ dx = 0.0, dz = 12.5, species = "cherry", age = "mid" },
			},
		},
		-- 서측 강남1길 경계 완충 녹지대(남반부)
		{
			center = { -47.0, 264.0 },
			size = { 3.4, 34.0 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = 0.0, dz = -12.0, species = "pine", age = "mature" },
				{ dx = 0.0, dz = 0.0, species = "maple", age = "mid" },
				{ dx = 0.0, dz = 12.0, species = "pine", age = "mature" },
			},
		},
		-- (동측 등록 공원 x 75..115, z 110..180 구역은 lane signs 놀이터 부지로 수목·화단 미배치)
		-- 남측 정하로 경계 방음 소나무 숲띠(307~308동 남측)
		{
			center = { 22.0, 303.5 },
			size = { 104.0, 4.4 },
			yawDeg = 7.0,
			curb = true,
			hedge = true,
			trees = {
				{ dx = -44.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = -28.0, dz = 0.0, species = "zelkova", age = "mature" },
				{ dx = -12.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 4.0, dz = 0.0, species = "cherry", age = "mid" },
				{ dx = 20.0, dz = 0.0, species = "pine", age = "mature" },
				{ dx = 36.0, dz = 0.0, species = "zelkova", age = "mature" },
				{ dx = 46.0, dz = 0.0, species = "pine", age = "mid" },
			},
		},
	},

	-- 단지 경계 담장(북측 석재 기단 + 장식 철제 펜스, 서·동·남측 석재·철제 담장)
	fences = {
		-- 북측 강남1길 면(서문~정문~상가~동문)
		{ a = { -50.0, 121.0 }, b = { 2.5, 115.2 }, style = "stone_wall", heightM = 1.35 },
		{ a = { 13.0, 114.2 }, b = { 27.5, 112.5 }, style = "stone_wall", heightM = 1.35 },
		{ a = { 66.5, 113.2 }, b = { 69.2, 112.9 }, style = "brown_ornate", heightM = 1.45 },
		-- 서측 강남1길 경계
		{ a = { -61.5, 130.0 }, b = { -55.0, 198.0 }, style = "brown_ornate", heightM = 1.45 },
		{ a = { -54.5, 204.0 }, b = { -45.0, 302.0 }, style = "brown_ornate", heightM = 1.45 },
		-- 동측 CadastralLand_park 서변 외곽 경계(70.2,109.3→78.7,181.8 바깥) 및 남측 보행자도로 경계
		{ a = { 69.4, 113.0 }, b = { 77.6, 180.0 }, style = "brown_ornate", heightM = 1.45 },
		{ a = { 79.5, 186.0 }, b = { 89.5, 296.0 }, style = "brown_ornate", heightM = 1.45 },
		-- 남측 정하로 경계
		{ a = { -44.0, 311.5 }, b = { 88.0, 296.5 }, style = "stone_wall", heightM = 1.45 },
	},

	-- 단지 출입구 문주 + 차단기 + 경비실 (B42 정문 반영)
	gates = {
		{
			name = "Everville3MainGate",
			pos = { 7.8, 114.5 },
			yawDeg = 7.0,
			widthM = 7.8,
			label = "현진에버빌 3차",
			hasGuardHouse = true,
			hasBarrierArm = true,
		},
		{
			name = "Everville3WestGate",
			pos = { -56.0, 125.0 },
			yawDeg = 7.0,
			widthM = 6.2,
			label = "현진에버빌 3차 서문",
			hasGuardHouse = false,
			hasBarrierArm = true,
		},
	},

	-- 단지 부속 시설(어린이놀이터 2개소, 분리수거장 4개소, 자전거 거치대 6개소, 동 현관 광장 8개소, 쉼터 2개소)
	amenities = {
		-- 어린이놀이터 1 (302동 남측 중앙 녹지 서측)
		{
			kind = "playground",
			pos = { -34.0, 157.5 },
			yawDeg = 7.0,
			size = { 12.0, 9.0 },
			label = "현진에버빌3차 제1어린이놀이터",
		},
		-- 어린이놀이터 2 (304~306동 사이 중앙 서측 녹지, 차로·산책로 완전 이격)
		{
			kind = "playground",
			pos = { -5.0, 202.0 },
			yawDeg = 7.0,
			size = { 9.5, 7.5 },
			label = "현진에버빌3차 제2어린이놀이터",
		},
		-- 재활용 분리수거장 4개소
		{
			kind = "waste_shelter",
			pos = { 69.0, 144.0 },
			yawDeg = 97.0,
			size = { 5.4, 2.4 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { -53.0, 156.0 },
			yawDeg = 7.0,
			size = { 5.4, 2.4 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { 66.0, 224.0 },
			yawDeg = 7.0,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장",
		},
		{
			kind = "waste_shelter",
			pos = { -42.0, 260.0 },
			yawDeg = 7.0,
			size = { 5.2, 2.4 },
			label = "재활용 분리수거장",
		},
		-- 자전거 거치대 6개소
		{ kind = "bike_rack", pos = { 32.0, 141.6 }, yawDeg = 7.4, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { -12.0, 150.6 }, yawDeg = 7.3, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 36.0, 176.8 }, yawDeg = 7.6, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { -8.0, 185.8 }, yawDeg = 6.5, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 44.0, 228.0 }, yawDeg = 6.8, size = { 4.8, 1.8 } },
		{ kind = "bike_rack", pos = { 2.0, 234.0 }, yawDeg = 6.7, size = { 4.8, 1.8 } },
		-- 동 현관 광장 8개소 (301~308동)
		{
			kind = "entrance_plaza",
			pos = { 45.7, 141.0 },
			yawDeg = 7.4,
			size = { 8.5, 3.6 },
			label = "301동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -27.8, 150.4 },
			yawDeg = 7.3,
			size = { 9.0, 3.6 },
			label = "302동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 50.4, 176.0 },
			yawDeg = 7.6,
			size = { 8.5, 3.6 },
			label = "303동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -21.8, 185.2 },
			yawDeg = 6.5,
			size = { 9.0, 3.6 },
			label = "304동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 56.7, 227.0 },
			yawDeg = 6.8,
			size = { 8.5, 3.6 },
			label = "305동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -12.8, 233.2 },
			yawDeg = 6.7,
			size = { 9.5, 3.6 },
			label = "306동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { 57.1, 269.6 },
			yawDeg = 7.4,
			size = { 9.0, 3.6 },
			label = "307동 현관",
		},
		{
			kind = "entrance_plaza",
			pos = { -11.3, 279.4 },
			yawDeg = 7.5,
			size = { 9.0, 3.6 },
			label = "308동 현관",
		},
		-- 주민 휴게 쉼터 2개소(중앙 산책로 서측 이격)
		{ kind = "bench_court", pos = { -6.5, 154.0 }, yawDeg = 7.0, size = { 5.2, 4.2 } },
		{ kind = "bench_court", pos = { 64.5, 200.5 }, yawDeg = 7.0, size = { 6.0, 4.5 } },
	},
}

return HyeonjinEverville3
