--!strict
-- 방울 점수의 순위 등급에 따라 열리는 밤의 맵 다섯 곳. 뒤로 갈수록 좀비가 훨씬 세고, 점수와 아이템 운도 커진다.
-- 1번은 정하동이고, 나머지는 방벽 밖 서쪽에 따로 지은 원형 맵이다(server/Night/Arenas). 단위는 미터.

local Config = require(script.Parent.Parent.Config)

local SPM = Config.StudsPerMeter

export type Map = {
	name: string,
	rank: string, -- 이 맵이 열리는 등급 이름
	need: number, -- 여는 데 드는 방울 점수(누적)
	note: string,
	color: Color3,
	center: Vector3, -- studs
	tough: number, -- 덮는 데 드는 방울의 곱
	pace: number, -- 빠르기의 곱
	crowd: number, -- 무리 수의 곱
	points: number, -- 점수의 곱
	luck: number, -- 아이템이 나올 운의 곱
	kinds: { [number]: number }?, -- 이 맵에서 나오는 좀비와 무게(없으면 Rules.KINDS 의 weight)
	boss: number, -- 대왕의 종류 번호
	quota: number, -- 이만큼 띄우면 대왕이 나온다(0 이면 새벽에 나온다)
	rocks: number, -- 운석이 떨어지는 사이(초). 0 이면 없다
	sky: {
		color: Color3,
		decay: Color3,
		density: number,
		haze: number,
		ambient: Color3,
		tint: Color3,
		bright: number,
	}?,
}

local Maps = {}

Maps.RADIUS = 72 -- 맵의 반지름
Maps.PAD = Vector3.new(0, 0, 60) -- 안전한 시작 자리(맵 가운데에서)
Maps.PAD_RADIUS = 9

local rgb = Color3.fromRGB
local function west(z: number): Vector3
	return Vector3.new(-620, 0, z) * SPM
end

Maps.LIST = {
	{
		name = "정하동",
		rank = "새싹",
		need = 0,
		note = "우리 동네. 누구나 갈 수 있습니다",
		color = rgb(150, 226, 190),
		center = Vector3.zero,
		tough = 1,
		pace = 1,
		crowd = 1,
		points = 1,
		luck = 1,
		boss = 12,
		quota = 0,
		rocks = 20,
	},
	{
		name = "달빛 월영교",
		rank = "은방울",
		need = 30000,
		note = "달이 뜬 호수 위의 나무다리",
		color = rgb(120, 190, 255),
		center = west(-330),
		tough = 1.6,
		pace = 1.1,
		crowd = 0.75,
		points = 2,
		luck = 1.5,
		kinds = { [1] = 8, [4] = 8, [5] = 10, [7] = 10, [9] = 14, [13] = 22 },
		boss = 14,
		quota = 60,
		rocks = 0,
		sky = {
			color = rgb(44, 74, 132),
			decay = rgb(18, 30, 70),
			density = 0.36,
			haze = 1.6,
			ambient = rgb(196, 214, 255),
			tint = rgb(232, 240, 255),
			bright = 0.3,
		},
	},
	{
		name = "하회 탈춤마당",
		rank = "금방울",
		need = 120000,
		note = "초가집 사이로 탈들이 춤춥니다",
		color = rgb(255, 178, 84),
		center = west(-110),
		tough = 2.3,
		pace = 1.2,
		crowd = 0.85,
		points = 3,
		luck = 2,
		kinds = { [3] = 10, [6] = 8, [8] = 8, [9] = 8, [10] = 20, [15] = 24 },
		boss = 16,
		quota = 75,
		rocks = 0,
		sky = {
			color = rgb(120, 66, 60),
			decay = rgb(52, 26, 48),
			density = 0.34,
			haze = 1.8,
			ambient = rgb(244, 216, 200),
			tint = rgb(255, 244, 232),
			bright = 0.4,
		},
	},
	{
		name = "구름 놀이공원",
		rank = "무지개방울",
		need = 400000,
		note = "하늘에 뜬 장난감 나라",
		color = rgb(255, 140, 200),
		center = west(110),
		tough = 3.2,
		pace = 1.3,
		crowd = 0.95,
		points = 5,
		luck = 3,
		kinds = { [2] = 12, [5] = 8, [6] = 14, [7] = 12, [11] = 14, [17] = 24 },
		boss = 18,
		quota = 90,
		rocks = 14,
		sky = {
			color = rgb(176, 120, 190),
			decay = rgb(82, 62, 140),
			density = 0.36,
			haze = 2.2,
			ambient = rgb(190, 172, 208),
			tint = rgb(255, 246, 252),
			bright = 0.1,
		},
	},
	{
		name = "은하수 방울성",
		rank = "은하수방울",
		need = 1200000,
		note = "별들 사이의 마지막 성",
		color = rgb(172, 128, 255),
		center = west(330),
		tough = 4.4,
		pace = 1.4,
		crowd = 1,
		points = 8,
		luck = 5,
		kinds = { [2] = 12, [3] = 10, [8] = 12, [10] = 10, [11] = 12, [19] = 28 },
		boss = 20,
		quota = 110,
		rocks = 7,
		sky = {
			color = rgb(38, 20, 84),
			decay = rgb(16, 8, 44),
			density = 0.28,
			haze = 0.6,
			ambient = rgb(216, 200, 255),
			tint = rgb(244, 240, 255),
			bright = 0.3,
		},
	},
} :: { Map }

function Maps.of(id: unknown): Map
	return Maps.LIST[if type(id) == "number" then id else 1] or Maps.LIST[1]
end

-- 점수로 정해지는 순위 등급(= 갈 수 있는 가장 높은 맵 번호)
function Maps.rank(points: number): number
	for id = #Maps.LIST, 2, -1 do
		if points >= Maps.LIST[id].need then
			return id
		end
	end
	return 1
end

function Maps.pad(id: number): Vector3
	return Maps.LIST[id].center + Maps.PAD * SPM
end

-- 이 자리가 속한 맵(1 은 정하동)
function Maps.at(p: Vector3): number
	if p.X > -450 * SPM then
		return 1
	end
	local best, bestD = 1, math.huge
	for id = 2, #Maps.LIST do
		local d = math.abs(p.Z - Maps.LIST[id].center.Z)
		if d < bestD then
			best, bestD = id, d
		end
	end
	return best
end

-- 새 맵의 시작 자리 안인가
function Maps.onPad(p: Vector3, grow: number?): boolean
	if p.X > -300 * SPM then
		return false
	end
	for id = 2, #Maps.LIST do
		if (p - Maps.pad(id)).Magnitude < Maps.PAD_RADIUS * SPM * (grow or 1) then
			return true
		end
	end
	return false
end

function Maps.startCFrame(id: number): CFrame
	local a = math.random() * math.pi * 2
	local at = Maps.pad(id) + Vector3.new(math.cos(a) * 3, 1.1, math.sin(a) * 3) * SPM
	return CFrame.lookAt(at, at - Vector3.zAxis)
end

return Maps
