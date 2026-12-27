--!strict
-- 밤의 대결: 돔 밖에서는 친구에게도 방울을 맞힐 수 있다. 다 덮이면 하트가 하나 줄고 맞힌 사람이 점수를 얻는다.
-- 무기 등급의 차이는 여기서 거의 없앤다(한 자루가 가득 맞을 때의 세기가 모두 비슷하다).

local Rules = require(game:GetService("ReplicatedStorage").Shared.Night.Rules)
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Night.Weapons)

local DuelService = {}

local FADE = 2.5 -- 이만큼 맞지 않으면 방울이 벗겨진다(초)
local AGAIN = 45 -- 같은 두 사람 사이에서 점수가 다시 나오기까지(초)

type Wrap = { amount: number, at: number }
local wraps: { [Player]: Wrap } = {}
local paid: { [string]: number } = {}

local function show(player: Player, amount: number)
	player:SetAttribute(
		"NightWrap",
		math.floor(math.clamp(amount / Rules.DUEL_NEED, 0, 1) * 20) / 20
	)
end

-- 방울 하나가 덮는 양: 어느 총이든 1초에 8쯤, 등급마다 5%씩만 세다
function DuelService.power(id: number): number
	local w = Weapons.of(id)
	return 8 / (w.rate * w.count) * (0.95 + math.min(id, 5) * 0.05)
end

-- 다 덮였으면 true
function DuelService.hit(victim: Player, weapon: number, now: number): boolean
	local w = wraps[victim]
	if not w or now - w.at > FADE then
		w = { amount = 0, at = now }
		wraps[victim] = w
	end
	w.amount += DuelService.power(weapon)
	w.at = now
	if w.amount >= Rules.DUEL_NEED then
		DuelService.clear(victim)
		return true
	end
	show(victim, w.amount)
	return false
end

-- 둘이 번갈아 맞아 주며 점수를 불리지 못하게 한다
function DuelService.mayPay(by: Player, victim: Player, now: number): boolean
	local key = by.UserId .. ":" .. victim.UserId
	if paid[key] and now - paid[key] < AGAIN then
		return false
	end
	paid[key] = now
	return true
end

function DuelService.clear(player: Player)
	wraps[player] = nil
	show(player, 0)
end

function DuelService.forget(player: Player)
	wraps[player] = nil
end

function DuelService.step(now: number)
	for player, w in wraps do
		if now - w.at > FADE then
			DuelService.clear(player)
		end
	end
end

function DuelService.beginNight()
	table.clear(paid)
end

return DuelService
