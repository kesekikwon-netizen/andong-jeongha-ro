--!strict
-- 게임 전역 설정. 서버/클라이언트 양쪽에서 require 가능.

local Config = {
	Debug = true,

	-- 플레이어 기본 능력치 (PlayerSchema.DEFAULT_COINS / Locomotion/Tuning 기준)
	StartingCoins = 15000,
	WalkSpeed = 9.64,
	RunSpeed = 25.72,
	JumpPower = 25.1,

	-- 세션 규칙
	MaxPlayersPerServer = 12,
	RespawnDelay = 3,

	-- 리모트 이름 (서버가 생성, 클라이언트가 대기)
	RemoteFolderName = "Remotes",
	GameEventName = "GameEvent",
	CommerceRemoteName = "Commerce",
	InteractionRemoteName = "Interaction",

	-- ── 실측 스케일 ─────────────────────────────────────────
	-- 로블록스 1 stud ≈ 0.28 m
	StudsPerMeter = 3.5714,

	-- 월드 원점: 안동강남초등학교 정문 게이트하우스 실측 (VWorld POI)
	-- +X = 동, +Z = 남, +Y = 위. 모든 좌표는 미터 단위.
	OriginLatLon = { 36.549777, 128.731262 },

	DistrictName = "GangnamDong",
	SchoolDisplayName = "강남초등학교",

	-- 서버 시작 시 데이터에서 지구를 자동 생성할지
	BuildOnStart = true,
	-- 생성된 지구를 담을 Workspace 하위 폴더 이름
	DistrictFolderName = "District",

	-- 낮·밤 순환. 서버 시각으로 정해 모든 서버·플레이어가 같은 시각을 본다.
	-- 낮과 노을(06~20시)은 실제 14분, 밤(20~06시)은 실제 30분(소유자 지시: 밤을 3배로) → 하루 44분.
	-- 테스트용으로 workspace 속성 ClockOverride(숫자, 시)를 넣으면 그 시각에 멈춘다.
	DayMinutes = 14,
	NightMinutes = 30,
	NightFromHour = 20,
	NightToHour = 6,
	DayStartHour = 9,
	-- 낮만 돌린다(소유자 지시 2026-12-27 "일단 낮시간만"). 밤 게임을 다시 켤 때 false 로 바꾼다.
	-- 켜져 있으면 시각이 DayOnlyFrom 과 DayOnlyTo 사이를 천천히 오가고 밤은 오지 않는다.
	DayOnly = true,
	DayOnlyFrom = 9,
	DayOnlyTo = 16.5,
}

return table.freeze(Config)
