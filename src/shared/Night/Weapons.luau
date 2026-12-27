--!strict
-- 방울총 다섯 등급. 등급이 오를수록 모양·방울·소리·효과가 뚜렷이 달라진다.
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
} :: { Weapon }

Weapons.BLAST_SHARE = 0.4 -- 터질 때 둘레의 좀비가 받는 몫
Weapons.ATTR = "Weapon" -- 도구에 적는 번호

function Weapons.of(id: unknown): Weapon
	return Weapons.LIST[if type(id) == "number" then id else 1] or Weapons.LIST[1]
end

return Weapons
