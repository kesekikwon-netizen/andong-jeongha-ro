--!strict
-- 방울총 열 자루: 다섯 등급(1~5번)과, 레벨 10마다 하나씩 열리는 별 무기(6~10번). 등급이 오를수록 모양·방울·소리·효과가 뚜렷이 달라진다.
-- 세기의 비는 한 마리 상대로 1 : 1.3 : 1.5 : 1.6 : 2.4, 떼 상대로 1 : 1.3 : 1.7 : 2.6 : 3.3 쯤이다.
-- 낮은 등급도 쓸모가 있고, 높은 등급은 세기보다 다루는 재미와 효과가 다르다.
-- power: 한 방이 좀비를 덮는 양, blast: 터질 때 둘레까지 덮는 반지름(m), home: 가까운 좀비를 따라간다.

export type Weapon = {
	name: string,
	grade: string,
	note: string,
	color: Color3,
	rate: number, -- 초당 발사
	count: number, -- 한 번에 나가는 방울
	spread: number, -- 방울 사이 각도(라디안). 0 이면 나란히
	speed: number, -- studs/s
	size: number, -- studs
	power: number,
	blast: number,
	home: boolean,
	trail: number, -- 꼬리 길이(초)
	muzzle: number, -- 총구 앞 거리(studs)
	-- 맞았을 때의 크기: 튀는 물방울 수, 고리 지름, 빛이 닿는 거리(studs)
	splash: number,
	ring: number,
	flash: number,
	-- 별 무기만의 재주
	level: number?, -- 이 레벨이 되면 저절로 열린다
	helix: number?, -- 방울이 꽈배기처럼 돌며 나아가는 반지름(studs)
	chain: number?, -- 맞은 좀비에게서 옆으로 번지는 수
	lob: number?, -- 포물선으로 날아갈 때의 중력(studs/s²)
	works: boolean?, -- 터질 때 불꽃놀이
	pull: number?, -- 둘레의 좀비를 끌어모으는 반지름(m)
	pierce: number?, -- 한 방울이 뚫고 지나가는 좀비 수
	dragon: boolean?, -- 뒤로 용의 몸이 따라온다
}

local Weapons = {}

Weapons.LIST = {
	{
		name = "무지개 방울총",
		grade = "일반",
		note = "빠르게 이어 쏩니다",
		color = Color3.fromRGB(150, 226, 190),
		rate = 8,
		count = 1,
		spread = 0,
		speed = 150,
		size = 1.6,
		power = 1,
		blast = 0,
		home = false,
		trail = 0.4,
		muzzle = 2.5,
		splash = 14,
		ring = 8,
		flash = 12,
	},
	{
		name = "쌍둥이 방울총",
		grade = "희귀",
		note = "두 줄로 나란히 쏩니다",
		color = Color3.fromRGB(84, 170, 255),
		rate = 7,
		count = 2,
		spread = 0,
		speed = 165,
		size = 1.7,
		power = 0.8,
		blast = 0,
		home = false,
		trail = 0.5,
		muzzle = 3.0,
		splash = 11,
		ring = 9,
		flash = 14,
	},
	{
		name = "부채 방울총",
		grade = "영웅",
		note = "부채꼴로 다섯 방울이 퍼집니다",
		color = Color3.fromRGB(178, 104, 255),
		rate = 4.5,
		count = 5,
		spread = math.rad(5),
		speed = 160,
		size = 1.9,
		power = 0.75,
		blast = 0,
		home = false,
		trail = 0.55,
		muzzle = 3.0,
		splash = 11,
		ring = 11,
		flash = 16,
	},
	{
		name = "방울 대포",
		grade = "전설",
		note = "커다란 방울이 터져 둘레를 다 덮습니다",
		color = Color3.fromRGB(255, 196, 64),
		rate = 1.6,
		count = 1,
		spread = 0,
		speed = 125,
		size = 5,
		power = 5,
		blast = 4.5,
		home = false,
		trail = 0.75,
		muzzle = 3.9,
		splash = 46,
		ring = 20,
		flash = 30,
	},
	{
		name = "은하수 방울총",
		grade = "신화",
		note = "별 방울이 좀비를 따라가 터집니다",
		color = Color3.fromRGB(255, 96, 170),
		rate = 7,
		count = 3,
		spread = math.rad(9),
		speed = 175,
		size = 2.3,
		power = 0.95,
		blast = 3.5,
		home = true,
		trail = 0.9,
		muzzle = 4.2,
		splash = 12,
		ring = 14,
		flash = 22,
	},
	{
		name = "회오리 방울총",
		grade = "레벨 10",
		note = "두 줄기 방울이 꽈배기처럼 돌며 나갑니다",
		color = Color3.fromRGB(72, 226, 206),
		rate = 9,
		count = 2,
		spread = 0,
		speed = 170,
		size = 1.9,
		power = 0.7,
		blast = 0,
		home = false,
		trail = 0.7,
		muzzle = 3.5,
		splash = 11,
		ring = 11,
		flash = 16,
		level = 10,
		helix = 1.5,
	},
	{
		name = "번개 방울총",
		grade = "레벨 20",
		note = "맞은 좀비에게서 옆의 셋으로 번개가 번집니다",
		color = Color3.fromRGB(255, 232, 80),
		rate = 5,
		count = 1,
		spread = 0,
		speed = 210,
		size = 2.2,
		power = 2.2,
		blast = 0,
		home = false,
		trail = 0.35,
		muzzle = 3.9,
		splash = 16,
		ring = 13,
		flash = 26,
		level = 20,
		chain = 3,
	},
	{
		name = "폭죽 방울총",
		grade = "레벨 30",
		note = "높이 날아가 불꽃놀이처럼 터집니다",
		color = Color3.fromRGB(255, 104, 84),
		rate = 1.8,
		count = 1,
		spread = 0,
		speed = 95,
		size = 3.2,
		power = 6,
		blast = 6,
		home = false,
		trail = 0.9,
		muzzle = 3.8,
		splash = 40,
		ring = 22,
		flash = 34,
		level = 30,
		lob = 60,
		works = true,
	},
	{
		name = "소용돌이 방울총",
		grade = "레벨 40",
		note = "좀비들을 한곳으로 끌어모아 터집니다",
		color = Color3.fromRGB(122, 96, 255),
		rate = 1.3,
		count = 1,
		spread = 0,
		speed = 130,
		size = 4.4,
		power = 7,
		blast = 6,
		home = false,
		trail = 0.8,
		muzzle = 4.4,
		splash = 40,
		ring = 24,
		flash = 34,
		level = 40,
		pull = 11,
	},
	{
		name = "무지개 용",
		grade = "레벨 50",
		note = "무지개 용이 날아가며 좀비들을 꿰뚫습니다",
		color = Color3.fromRGB(110, 236, 150),
		rate = 2.2,
		count = 1,
		spread = 0,
		speed = 120,
		size = 5,
		power = 4.5,
		blast = 0,
		home = true,
		trail = 1.1,
		muzzle = 4.8,
		splash = 26,
		ring = 20,
		flash = 34,
		level = 50,
		pierce = 8,
		dragon = true,
	},
} :: { Weapon }

Weapons.BLAST_SHARE = 0.4 -- 터질 때 둘레의 좀비가 받는 몫
Weapons.CHAIN_SHARE = 0.5 -- 번개가 번진 좀비가 받는 몫
Weapons.CHAIN_REACH = 10 -- 번개가 번지는 거리(m)
Weapons.ATTR = "Weapon" -- 도구에 적는 번호

function Weapons.of(id: unknown): Weapon
	return Weapons.LIST[if type(id) == "number" then id else 1] or Weapons.LIST[1]
end

return Weapons
