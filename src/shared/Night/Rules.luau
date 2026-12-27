--!strict
-- "방울의 밤" 규칙: 밤 시각, 안전구간(학교 운동장), 방울총, 좀비 종류. 서버와 클라이언트가 같은 값을 쓴다.
-- 길이: 낮 12분, 노을 2분, 밤 30분(Config.DayMinutes, NightMinutes).

local Config = require(script.Parent.Parent.Config)
local Maps = require(script.Parent.Maps)

local SPM = Config.StudsPerMeter

local Rules = {}

Rules.DUSK_FROM = 18
Rules.NIGHT_FROM = Config.NightFromHour
Rules.NIGHT_TO = Config.NightToHour

export type Phase = "day" | "dusk" | "night"

function Rules.phase(clock: number): Phase
	local c = clock % 24
	if c >= Rules.NIGHT_FROM or c < Rules.NIGHT_TO then
		return "night"
	elseif c >= Rules.DUSK_FROM then
		return "dusk"
	end
	return "day"
end

-- 밤의 세 고비: 1 초저녁(20~24시), 2 깊은 밤(0~4시), 3 새벽(4~6시, 대왕 등장)
function Rules.wave(clock: number): number
	local c = clock % 24
	if c >= Rules.NIGHT_FROM then
		return 1
	elseif c < 4 then
		return 2
	end
	return 3
end

-- 한 서버에 함께 나와 있는 좀비 수: { 혼자일 때, 여럿일 때의 최대 }
Rules.CROWD = { { 45, 60 }, { 80, 120 }, { 100, 150 } }

function Rules.crowd(wave: number, players: number): number
	local c = Rules.CROWD[wave]
	return math.floor(c[1] + (c[2] - c[1]) * math.clamp((players - 1) / 5, 0, 1))
end

-- 좀비 떼의 박자: 차츰 모이고(50초) → 몰려오고(22초) → 숨을 고른다(18초).
-- 돌려주는 값은 무리 수에 곱하는 몫. 숨 고르기에는 새로 나오지 않는다(0).
Rules.TEMPO = 90
function Rules.tempo(sinceNight: number): (number, "gather" | "rush" | "rest")
	local t = sinceNight % Rules.TEMPO
	if t < 50 then
		return 0.5 + 0.4 * t / 50, "gather"
	elseif t < 72 then
		return 1.2, "rush"
	end
	return 0, "rest"
end

-- ── 안전구간: 학교 운동장을 덮는 방울 돔 ─────────────────────────────────
Rules.FIELD = CFrame.new(58.8 * SPM, 0.12 * SPM, 7.9 * SPM) * CFrame.Angles(0, math.rad(6), 0)
Rules.DOME = Vector3.new(43, 24, 35) * SPM -- 반지름(가로, 높이, 세로)

-- 운동장 돔 안이거나, 다른 맵의 시작 자리 안
function Rules.isSafe(p: Vector3, grow: number?): boolean
	if p.X < -300 * SPM then
		return Maps.onPad(p, grow)
	end
	local q = Rules.FIELD:PointToObjectSpace(p)
	local r = Rules.DOME * (grow or 1)
	return (q.X / r.X) ^ 2 + (q.Y / r.Y) ^ 2 + (q.Z / r.Z) ^ 2 < 1
end

-- 시작 자리: 운동장 가운데 둘레, 정문 쪽을 본다
function Rules.startCFrame(): CFrame
	local a, r = math.random() * math.pi * 2, math.random() * 9 * SPM
	local at = Rules.FIELD * Vector3.new(math.cos(a) * r, 3.4, math.sin(a) * r * 0.7)
	return CFrame.lookAt(at, at + Rules.FIELD.RightVector)
end

-- ── 방울총 ───────────────────────────────────────────────────────────────
Rules.GUN_NAME = "무지개 방울총"
Rules.GUN_RATE = 8 -- 초당 발사 수
Rules.GUN_SPEED = 150 -- studs/s
Rules.GUN_RANGE = 55 * SPM
Rules.HEARTS = 3
Rules.SIGHT_Y = 0.4 -- 조준점의 높이(화면 위에서부터). 가운데보다 높아야 땅이 아니라 앞을 겨눈다

-- ── 좀비 ─────────────────────────────────────────────────────────────────
-- need: 다 덮이는 데 필요한 방울 수, speed: m/s, gait: 걷는 모양
export type Kind = {
	name: string,
	need: number,
	speed: number,
	scale: number,
	points: number,
	weight: number,
	gait: string,
	pack: number?,
}

Rules.KINDS = {
	{
		name = "잠옷 좀비",
		need = 5,
		speed = 1.7,
		scale = 1,
		points = 10,
		weight = 18,
		gait = "sway",
	},
	{
		name = "배달 좀비",
		need = 6,
		speed = 3.5,
		scale = 1,
		points = 15,
		weight = 9,
		gait = "run",
	},
	{
		name = "뚝배기 좀비",
		need = 13,
		speed = 1.3,
		scale = 1.15,
		points = 20,
		weight = 8,
		gait = "stomp",
	},
	{
		name = "우산 좀비",
		need = 8,
		speed = 1.9,
		scale = 1.05,
		points = 15,
		weight = 8,
		gait = "tiptoe",
	},
	{
		name = "줄넘기 좀비",
		need = 5,
		speed = 2.3,
		scale = 0.95,
		points = 15,
		weight = 9,
		gait = "hop",
	},
	{
		name = "꼬마 삼총사",
		need = 3,
		speed = 2.7,
		scale = 0.62,
		points = 10,
		weight = 8,
		gait = "run",
		pack = 3,
	},
	{
		name = "풍선 좀비",
		need = 6,
		speed = 1.8,
		scale = 1.05,
		points = 15,
		weight = 8,
		gait = "bob",
	},
	{
		name = "방귀 좀비",
		need = 6,
		speed = 2.2,
		scale = 1.05,
		points = 15,
		weight = 8,
		gait = "burst",
	},
	{
		name = "간고등어 좀비",
		need = 7,
		speed = 2.1,
		scale = 1,
		points = 30,
		weight = 5,
		gait = "sway",
	},
	{
		name = "하회탈 좀비",
		need = 10,
		speed = 2.0,
		scale = 1.1,
		points = 30,
		weight = 5,
		gait = "dance",
	},
	{
		name = "체조 좀비",
		need = 6,
		speed = 2.4,
		scale = 1,
		points = 15,
		weight = 7,
		gait = "star",
	},
	{
		name = "탈춤 대왕",
		need = 400,
		speed = 1.7,
		scale = 3.4,
		points = 500,
		weight = 0,
		gait = "dance",
	},
	-- 아래는 다른 맵에서만 나온다(Maps 의 kinds, boss)
	{
		name = "연등 좀비",
		need = 7,
		speed = 2.0,
		scale = 1.05,
		points = 20,
		weight = 0,
		gait = "bob",
	},
	{
		name = "달토끼 대왕",
		need = 420,
		speed = 2.3,
		scale = 3.2,
		points = 500,
		weight = 0,
		gait = "hop",
	},
	{
		name = "초랭이 좀비",
		need = 6,
		speed = 3.1,
		scale = 0.85,
		points = 20,
		weight = 0,
		gait = "dance",
	},
	{
		name = "장승 대왕",
		need = 440,
		speed = 1.8,
		scale = 3.6,
		points = 500,
		weight = 0,
		gait = "stomp",
	},
	{
		name = "솜사탕 좀비",
		need = 8,
		speed = 2.3,
		scale = 1.05,
		points = 20,
		weight = 0,
		gait = "sway",
	},
	{
		name = "태엽 곰 대왕",
		need = 460,
		speed = 2.0,
		scale = 3.6,
		points = 500,
		weight = 0,
		gait = "stomp",
	},
	{
		name = "우주인 좀비",
		need = 8,
		speed = 2.6,
		scale = 1.05,
		points = 20,
		weight = 0,
		gait = "bob",
	},
	{
		name = "우주 문어 대왕",
		need = 480,
		speed = 2.2,
		scale = 3.6,
		points = 500,
		weight = 0,
		gait = "bob",
	},
} :: { Kind }
Rules.BOSS = 12
-- 대왕은 모두 이 배보다 크다
function Rules.isBoss(kind: number): boolean
	return Rules.KINDS[kind].scale > 3
end
-- 다른 맵의 대왕은 땅을 굴러 둥근 물결을 낸다. 뛰어넘으면 피한다.
Rules.STOMP_EVERY = 7 -- 초
Rules.STOMP_WARN = 1.1 -- 움츠렸다가 구르기까지
Rules.STOMP_SPEED = 13 * SPM
Rules.STOMP_REACH = 26 * SPM
-- 밤이 깊을수록 빨라진다(사람이 두 배로 빨라진 만큼 좀비도 따라온다)
Rules.PACE = { 1.35, 1.5, 1.7 }
Rules.DUEL_NEED = 16 -- 친구를 방울로 다 덮는 데 드는 양(가득 맞으면 2초)
Rules.DUEL_POINTS = 30 -- 하트 하나를 줄였을 때
Rules.HEAL = 4 -- 대기실 안에서 하트 하나가 차는 데 걸리는 시간(초)

-- ── 전송 형식: 좀비 하나에 10바이트 ──────────────────────────────────────
-- u16 번호 · u8 종류 · u8 덮인 정도 · i16 x,y,z (x·z 는 0.1 stud, y 는 0.02 stud)
Rules.PACK = 10
Rules.PACK_MAX = 90 -- 한 번에 900바이트까지(비신뢰 전송 한도 안쪽)

return Rules
