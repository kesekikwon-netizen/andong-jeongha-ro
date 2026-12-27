--!strict
--!native
-- 정하 익스프레스 선로와 시간표. 서버와 모든 클라이언트가 같은 표를 읽으므로 열차 위치를 따로 보내지 않는다.

local Config = require(script.Parent.Parent.Config)
local Data = require(script.Parent.Parent.Data.CoasterPath)

local Track = {}

local SPM = Config.StudsPerMeter
local DT = 0.05 -- 시간표 간격(초)

Track.TRAINS = 3
Track.CARS = 4
Track.CAR_PITCH = 3.2 -- m, 차 사이 간격
Track.SEATS = 4
Track.DWELL = 13 -- 역에 서 있는 시간(초)
Track.DOCK = 21.5 -- m, 섰을 때 첫 차 가운데
Track.LENGTH = Data.length

type Row = { pos: Vector3, up: Vector3, speed: number }
local rows: { Row } = {}
for line in string.gmatch(Data.rows, "[^\n]+") do
	local n: { number } = {}
	for v in string.gmatch(line, "[^,]+") do
		table.insert(n, tonumber(v) :: number)
	end
	if #n == 7 then
		table.insert(rows, {
			pos = Vector3.new(n[1], n[2], n[3]) * SPM,
			up = Vector3.new(n[4], n[5], n[6]),
			speed = n[7],
		})
	end
end
local COUNT = #rows
local GAP = Data.length / COUNT -- m

-- 선로 위 s 미터 지점. 위쪽 벡터가 차 천장 방향이다(뒤집힌 곳에서는 땅을 향한다)
function Track.at(s: number): CFrame
	local f = (s / GAP) % COUNT
	local i = math.floor(f)
	local t = f - i
	local a, b = rows[(i - 1) % COUNT + 1], rows[i % COUNT + 1]
	local c, d = rows[(i + 1) % COUNT + 1], rows[(i + 2) % COUNT + 1]
	local t2, t3 = t * t, t * t * t
	local pos = 0.5
		* (
			b.pos * 2
			+ (c.pos - a.pos) * t
			+ (a.pos * 2 - b.pos * 5 + c.pos * 4 - d.pos) * t2
			+ (b.pos * 3 - a.pos - c.pos * 3 + d.pos) * t3
		)
	local dir = (c.pos - a.pos)
		+ (a.pos * 2 - b.pos * 5 + c.pos * 4 - d.pos) * (2 * t)
		+ (b.pos * 3 - a.pos - c.pos * 3 + d.pos) * (3 * t2)
	return CFrame.lookAlong(pos, dir.Unit, b.up:Lerp(c.up, t))
end

local function profile(s: number): number
	local f = (s / GAP) % COUNT
	local i = math.floor(f)
	local a, b = rows[i % COUNT + 1].speed, rows[(i + 1) % COUNT + 1].speed
	return a + (b - a) * (f - i)
end

-- 출발부터 도착까지 0.05초마다의 거리와 빠르기
local far: { number } = {}
local fast: { number } = {}
do
	local s = 0
	while s < Track.LENGTH - 0.02 and #far < 8000 do
		local v = profile(Track.DOCK + s)
		v = math.min(
			v,
			math.sqrt(2 * 1.6 * s) + 0.12,
			math.sqrt(2 * 2.2 * (Track.LENGTH - s)) + 0.08
		)
		table.insert(far, s)
		table.insert(fast, v)
		s += v * DT
	end
	table.insert(far, Track.LENGTH)
	table.insert(fast, 0)
end

Track.RIDE = (#far - 1) * DT
Track.CYCLE = Track.DWELL + Track.RIDE

-- 열차 k(1부터)의 지금 상태: 첫 차 위치(m), 빠르기(m/s), 역에 섰는지, 출발까지 또는 출발 뒤 시간
function Track.train(k: number, now: number): (number, number, boolean, number)
	local phase = (now + (k - 1) * Track.CYCLE / Track.TRAINS) % Track.CYCLE
	if phase < Track.DWELL then
		return Track.DOCK, 0, true, Track.DWELL - phase
	end
	local t = phase - Track.DWELL
	local f = t / DT
	local i = math.clamp(math.floor(f) + 1, 1, #far - 1)
	local q = math.clamp(f - (i - 1), 0, 1)
	return Track.DOCK + far[i] + (far[i + 1] - far[i]) * q,
		fast[i] + (fast[i + 1] - fast[i]) * q,
		false,
		t
end

-- 역에 선 열차 번호. 없으면 nil 과 다음 열차까지 남은 시간
function Track.docked(now: number): (number?, number)
	local wait = math.huge
	for k = 1, Track.TRAINS do
		local _, _, here, left = Track.train(k, now)
		if here then
			return k, left
		end
		wait = math.min(wait, Track.RIDE - left)
	end
	return nil, wait
end

function Track.mark(name: string): number
	return (Data.marks :: any)[name]
end

Track.loops = Data.loops

return Track
