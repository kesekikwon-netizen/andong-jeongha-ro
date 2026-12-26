--!strict
-- PlaygroundTypes: 정하동 어린이공원 놀이터 공용 계약·타입·어트리뷰트 단일 진실 소스 (ENGINEERING.md Domain A).
-- ParkParcel / ParkGround / CastleSlides / SwingsAndRides / PlaygroundServer / PlaygroundClient / PlaygroundPlaytest
-- 모든 모듈이 이 파일의 상수와 타입만 참조해 이름·단위·어트리뷰트 불일치를 원천 차단한다.

export type EquipKind =
	"TubeSlide"
	| "WaveSlide"
	| "NormalSwing"
	| "BasketSwing"
	| "TunnelHill"
	| "Seesaw"
	| "MerryGoRound"
	| "SpringRider"
	| "ZipLine"
	| "Trampoline"
	| "BalanceBeam"
	| "SandPit"
	| "ToddlerSlide"
	| "ToddlerSwing"

export type Point2D = {
	x: number,
	z: number,
}

export type ZoneRect = {
	name: string,
	-- 로컬 공원 좌표계 (원점 NW 코너, +lx 동쪽 북변, +lz 남쪽 서변, 단위 m)
	localX: number,
	localZ: number,
	-- 월드 좌표계 (단위 m; Studs 변환은 Config.StudsPerMeter 곱)
	cx: number,
	cz: number,
	width: number,
	depth: number,
	rotationY: number, -- 도(deg), Roblox Y 회전
	surfaceY: number, -- 해당 구역 EPDM/바닥 상면 Y (m)
}

export type GateSpec = {
	name: string,
	localX: number,
	localZ: number,
	x: number,
	z: number,
	widthM: number,
	rotationY: number,
	targetLabel: string,
}

export type ParkZoneLayout = {
	parcelRotY: number,
	originX: number,
	originZ: number,
	grassTopY: number,
	epdmTopY: number,
	pathTopY: number,
	-- 출입구 2개 (북측 강남1길 보도 연결, 서측 현진에버빌 302/301 연결)
	northGate: GateSpec,
	westGate: GateSpec,
	-- 휴게·안내 시설
	pergola: ZoneRect,
	noticeBoard: ZoneRect,
	fountain: ZoneRect,
	-- Commit 1 주요 놀이 구역 (Big Kids Zone)
	castleZone: ZoneRect,
	swingZone: ZoneRect,
	-- Commit 2 예약 놀이 구역 (Big Kids Zone)
	zipLineZone: ZoneRect,
	seesawZone: ZoneRect,
	merryGoRoundZone: ZoneRect,
	tunnelHillZone: ZoneRect,
	activeZone: ZoneRect, -- 트램펄린 + 평균대/징검다리
	-- 유아 구역 (분리된 남측 포켓: 모래놀이터 + 유아 미끄럼틀/그네/스프링)
	toddlerZone: ZoneRect,
	-- 유아 구역 낮은 안전 연석(ParkGround 가 시공)의 개방 입구 2곳. 기구는 연석 안쪽(toddlerZone 사각형) 에만 둔다.
	toddlerGateNorth: GateSpec,
	toddlerGateEast: GateSpec,
}

export type EquipBuildResult = {
	parts: number,
	equipmentIds: { string },
}

export type PlaytestPieceResult = {
	equipId: string,
	equipKind: EquipKind,
	passed: boolean,
	detail: string,
}

export type PlaytestReport = {
	passed: boolean,
	totalParts: number,
	parcelContained: boolean,
	pieces: { PlaytestPieceResult },
	failures: { string },
}

local PlaygroundTypes = {}

PlaygroundTypes.PLAYGROUND_ID = "JeonghaParkPlayground"
PlaygroundTypes.INTERACTION_KIND = "Playground"

-- ExteriorPbr 후처리 보호용 Role 어트리뷰트 (ExteriorPbr.luau 는 Role~=nil 파트의 색·재질을 보존한다)
PlaygroundTypes.ROLES = table.freeze({
	EPDM = "PlaygroundEPDM",
	GROUND = "PlaygroundGround",
	EQUIP = "PlaygroundEquip",
	PROP = "PlaygroundProp",
	FENCE = "PlaygroundFence",
})

-- 모든 상호작용 놀이터 기구 모델/트리거 파트에 부여하는 표준 어트리뷰트 키
PlaygroundTypes.ATTR = table.freeze({
	EQUIP_ID = "EquipId", -- 고유 ID (예: "CastleTubeSlide", "SwingNormal_1")
	EQUIP_KIND = "EquipKind", -- EquipKind 문자열
	EQUIP_LABEL = "EquipLabel", -- 한글 표시명 (예: "원통 미끄럼틀", "바구니 그네")
	INTERACTION_KIND = "InteractionKind", -- 항상 "Playground"
	PLAYGROUND_ID = "PlaygroundId", -- 항상 "JeonghaParkPlayground"
	ROLE = "Role", -- PlaygroundTypes.ROLES.*
	-- 미끄럼틀 메타데이터 (단위 m/s)
	SLIDE_SPEED_MPS = "SlideSpeedMps",
	-- 그네 메타데이터 (PivotX/Y/Z·RopeLengthM 단위 m; 회전축 SwingAxis 는 월드 단위 Vector3)
	-- 그네 자식 Model 의 WorldPivot 은 상부 힌지 중심(studs)에 정확히 맞춰 둔다.
	PIVOT_X = "PivotX",
	PIVOT_Y = "PivotY",
	PIVOT_Z = "PivotZ",
	ROPE_LENGTH_M = "RopeLengthM",
	SWING_AXIS = "SwingAxis",
	MAX_ANGLE_DEG = "MaxAngleDeg",
	SEAT_CAPACITY = "SeatCapacity",
	-- Commit 2 메타데이터
	BOUNCE_APEX_M = "BounceApexM", -- 트램펄린 목표 정점 높이(m)
	SPIN_MAX_RAD_S = "SpinMaxRadS", -- 회전무대 최대 각속도(rad/s)
})

-- 하위 인스턴스 표준 명명 규칙 (서버·클라이언트·플레이테스트 공유)
PlaygroundTypes.CHILD_NAMES = table.freeze({
	TRIGGER = "Trigger", -- ProximityPrompt 가 붙는 진입/상호작용 파트
	WAYPOINTS_HOST = "Waypoints", -- WP_01..WP_N Attachment 를 담는 Anchored 투명 파트
	WAYPOINT_PREFIX = "WP_", -- 2자리 순번: "WP_01", "WP_02", ...
	EXIT_PAD = "ExitPad", -- 미끄럼틀 착지 지점 BasePart (EPDM 상면, 캐릭터 정립 착지)
	SWING_SEAT_PREFIX = "SwingSeat_", -- "SwingSeat_1", "SwingSeat_2", "SwingSeat_3" (Anchored Seat)
	-- Commit 2 공용 하위 이름
	SEAT_PREFIX = "Seat_", -- 시소·회전무대·스프링·짚라인·유아기구: "Seat_1", "Seat_2", ... (Anchored Seat)
	PUSH_TRIGGER = "PushTrigger", -- 회전무대 바깥에서 밀어 돌리는 ProximityPrompt 파트
	BOUNCE_PAD = "BouncePad", -- 트램펄린 튀는 면 (CanTouch = true, CanCollide = true)
	TROLLEY = "Trolley", -- 짚라인 도르래 Model (손잡이 + Seat_1)
	TOUCH_PAD = "TouchPad", -- 터치 기기용 큰 진입 패드(미끄럼틀)
	TOUCH_START = "TouchStart", -- 터치 기기용 출발 패드(미끄럼틀)
	BEAM = "Beam", -- 시소 널 / 평균대 본체 파트
	DECK = "Deck", -- 회전무대 원판 / 짚라인 출발 데크
})

-- Commit 2/3 표준 EquipId (빌더·서버·플레이테스트가 같은 문자열을 쓴다)
PlaygroundTypes.EQUIP_IDS = table.freeze({
	TubeSlide = "CastleTubeSlide",
	WaveSlide = "CastleWaveSlide",
	NormalSwing1 = "SwingNormal_1",
	NormalSwing2 = "SwingNormal_2",
	BasketSwing = "SwingBasket_1",
	Seesaw1 = "Seesaw_1",
	Seesaw2 = "Seesaw_2",
	MerryGoRound = "MerryGoRound_1",
	ZipLine = "ZipLine_1",
	Trampoline1 = "Trampoline_1",
	Trampoline2 = "Trampoline_2",
	SpringWhale = "SpringRider_1",
	SpringPony = "SpringRider_2",
	BalanceBeam = "BalanceBeam_1",
	TunnelHill = "TunnelHill_1",
	SandPit = "SandPit_1",
	ToddlerSlide = "ToddlerSlide_1",
	ToddlerSwing = "ToddlerSwing_1",
	ToddlerSpring = "ToddlerSpring_1",
})

-- 서버/클라이언트 공통 상호작용 한계치 (ENGINEERING.md Domain B)
PlaygroundTypes.LIMITS = table.freeze({
	MAX_INTERACT_DISTANCE_STUDS = 24,
	MAX_TOTAL_PARTS = 3000,
	SWING_MAX_ANGLE_DEG = 55,
	SWING_MAX_EXIT_SPEED_STUDS = 36,
	SLIDE_COOLDOWN_SEC = 0.6,
	-- Commit 2
	SEESAW_MAX_ANGLE_DEG = 22,
	TODDLER_SWING_MAX_ANGLE_DEG = 35,
	MERRY_MAX_SPIN_RAD_S = 2.6,
	TRAMPOLINE_MIN_APEX_M = 1.8,
	TRAMPOLINE_MAX_APEX_M = 2.4,
	ZIP_COOLDOWN_SEC = 1.0,
	SAND_COOLDOWN_SEC = 1.5,
})

PlaygroundTypes.EQUIP_LABELS = table.freeze({
	TubeSlide = "원통 미끄럼틀",
	WaveSlide = "물결 미끄럼틀",
	NormalSwing = "그네",
	BasketSwing = "바구니 그네",
	TunnelHill = "터널 언덕",
	Seesaw = "시소",
	MerryGoRound = "회전무대",
	SpringRider = "스프링 놀이기구",
	ZipLine = "짚라인",
	Trampoline = "트램펄린",
	BalanceBeam = "평균대",
	SandPit = "모래놀이터",
	ToddlerSlide = "유아 미끄럼틀",
	ToddlerSwing = "유아 그네",
})

return table.freeze(PlaygroundTypes)
