--!strict
-- 성장 규칙(순수 계산). 낮에는 일거리, 밤에는 좀비 사냥으로 하루 몫을 채우면 도장 하나, 도장 열 개면 한 레벨.
-- 도장은 실제 날짜로 하루에 하나뿐이라 1레벨에 적어도 열흘이 걸린다(소유자 지시).
-- 무기는 낮은 등급부터: 희귀까지는 일거리에서도 나오고, 영웅 이상은 좀비에게서만 나온다.

local Progress = {}

Progress.DAY_GOAL = 300 -- 일반 무기로 10분쯤 사냥하거나 일거리 다섯 개
Progress.STAMPS = 10
Progress.PER_ZOMBIE = 1
Progress.PER_MISSION = 60
Progress.PER_BOSS = 40

-- 한 번에 나올 확률(1/n)
Progress.WEAPONS = {
	mission = { [2] = 25 },
	zombie = { [2] = 1200, [3] = 12000, [4] = 160000 },
}
-- 외형은 가짓수가 많아 무기보다 잘 나온다
Progress.LOOKS = {
	mission = { [2] = 8 },
	zombie = { [2] = 600, [3] = 6000, [4] = 90000 },
}
Progress.BOSS_LUCK = 300 -- 대왕을 띄우면 이만큼 잘 나온다
-- 레벨 10마다 별 무기와 별 외형이 하나씩 열리고, 아이템이 나올 운도 이만큼씩 는다
Progress.STAR_EVERY = 10
Progress.STAR_LUCK = 0.5
Progress.ROULETTE = 1000000 -- 신화: 룰렛 숫자와 띄운 순간이 맞아야 한다

export type Odds = { mission: { [number]: number }, zombie: { [number]: number } }
export type State = {
	nightDay: number,
	nightDaily: number,
	nightStamps: number,
	nightWeapons: number, -- 가진 무기(비트)
}

-- 한국 날짜 번호
function Progress.today(unix: number): number
	return math.floor((unix + 9 * 3600) / 86400)
end

function Progress.level(stamps: number): number
	return math.floor(stamps / Progress.STAMPS) + 1
end

function Progress.star(level: number): number
	return math.floor(level / Progress.STAR_EVERY)
end

-- 맵의 운과 레벨의 운을 곱한 것
function Progress.luck(s: State, map: number): number
	return map * (1 + Progress.star(Progress.level(s.nightStamps)) * Progress.STAR_LUCK)
end

-- 하루 몫을 더한다. 돌려주는 값: 도장을 받았는가, 레벨이 올랐는가
function Progress.add(s: State, amount: number, day: number): (boolean, boolean)
	if day > s.nightDay then
		s.nightDay = day
		s.nightDaily = 0
	end
	if s.nightDaily >= Progress.DAY_GOAL then
		return false, false
	end
	s.nightDaily = math.min(Progress.DAY_GOAL, s.nightDaily + amount)
	if s.nightDaily < Progress.DAY_GOAL then
		return false, false
	end
	local before = Progress.level(s.nightStamps)
	s.nightStamps += 1
	return true, Progress.level(s.nightStamps) > before
end

function Progress.owns(s: State, id: number): boolean
	return bit32.btest(s.nightWeapons, bit32.lshift(1, id - 1))
end

function Progress.give(s: State, id: number): boolean
	if Progress.owns(s, id) then
		return false
	end
	s.nightWeapons = bit32.bor(s.nightWeapons, bit32.lshift(1, id - 1))
	return true
end

-- 룰렛이 이 순간 가리키는 숫자(1..100만). 천분의 1초마다 크게 건너뛴다.
function Progress.wheel(serverTime: number): number
	return (math.floor(serverTime * 1000) * 7919) % Progress.ROULETTE + 1
end

-- 나온 등급(odds 가 없으면 무기). roll(n) 은 1..n 의 정수를 준다.
function Progress.drop(
	source: "mission" | "zombie",
	boss: boolean,
	hitWheel: boolean,
	roll: (number) -> number,
	odds: Odds?,
	luck: number? -- 1보다 크면 그만큼 잘 나온다
): number?
	local t = odds or Progress.WEAPONS
	if source == "mission" then
		return if roll(t.mission[2]) == 1 then 2 else nil
	end
	if hitWheel then
		return 5
	end
	for id = 4, 2, -1 do
		local n = t.zombie[id]
		local chance = n / (luck or 1) / (if boss then Progress.BOSS_LUCK else 1)
		if roll(math.max(1, math.ceil(chance))) == 1 then
			return id
		end
	end
	return nil
end

return Progress
