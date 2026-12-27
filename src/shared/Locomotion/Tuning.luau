--!strict
-- 실측 이동 튜닝. Config.StudsPerMeter(3.5714 stud/m) 기준으로 실측 보행 속도를
-- 스터드 단위로 환산한다. 원 계획값(미터/초): 보행 1.35, 달리기 3.6, 점프 높이 1.25.
-- 파생 상수는 모두 이 파일에서 계산해 클라이언트·서버가 같은 값을 쓰게 한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Tuning = {}

-- Config.StudsPerMeter 기준 환산. Config 를 수정하지 않고 여기서만 읽는다.
local SPM: number = Config.StudsPerMeter

-- 실측 보행: 성인 시속 4.9km ≈ 1.36 m/s → 4.86 studs/s. 작업 지시 기준값 4.82에 맞춘다.
-- 소유자 지시(2026-12-27): 실측의 두 배로 움직인다.
Tuning.WALK = 9.64
-- 실측 달리기: 시속 13km ≈ 3.61 m/s → 12.86 studs/s
Tuning.RUN = 25.72
-- 점프: 실측 수직 도약 높이 ~1.25m → 4.46 studs. Roblox 점프 파워는 스터드이므로 그대로.
Tuning.JUMP = 25.1
-- 눈높이: 실측 평균 신장 1.62m → 5.79 studs
Tuning.EYE = 5.79
-- 보폭: 보행 보폭 ~0.7m → 2.5 studs. 달리면 1.6배.
Tuning.STRIDE = 2.5
Tuning.STRIDE_RUN = 4.0

-- 실내(카페·마트 등) 진입 시 카메라 클램프 거리(스터드). 실내 천장 높이 ~3.6m = 12.86 studs.
Tuning.INDOOR_ZOOM = 12.9
Tuning.OUTDOOR_ZOOM = 128 -- 실외 최대 줌(스터드)

-- 1인칭 전환 거리: 줌이 이보다 가까우면 1인칭.
Tuning.FIRST_PERSON_THRESHOLD = 8

function Tuning.studsPerMeter(): number
	return SPM
end

-- 미터 → 스터드.
function Tuning.m(meters: number): number
	return meters * SPM
end

return Tuning
