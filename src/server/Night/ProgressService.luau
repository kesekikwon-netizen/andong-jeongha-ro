--!strict
-- 하루 몫·도장·레벨·무기 획득을 서버가 정하고 저장한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Night.Progress)
local Weapons = require(ReplicatedStorage.Shared.Night.Weapons)
local PlayerStore = require(script.Parent.Parent.Economy.PlayerStore)
local OutfitService = require(script.Parent.OutfitService)

local ProgressService = {}

local rng = Random.new()
local lucky = rng:NextInteger(1, Progress.ROULETTE)
local event: RemoteEvent? = nil

local function roll(n: number): number
	return rng:NextInteger(1, math.max(1, n))
end

local function show(player: Player, p: Progress.State)
	local fresh = Progress.today(os.time()) > p.nightDay
	player:SetAttribute("NightLevel", Progress.level(p.nightStamps))
	player:SetAttribute("NightStamps", p.nightStamps % Progress.STAMPS)
	player:SetAttribute("NightDaily", if fresh then 0 else p.nightDaily)
	player:SetAttribute("NightWeapons", p.nightWeapons)
end

local function progress(player: Player, amount: number, found: number?)
	local p = PlayerStore.get(player) :: any
	if not p then
		return
	end
	local stamped, leveled = Progress.add(p, amount, Progress.today(os.time()))
	if event then
		if leveled then
			local level = Progress.level(p.nightStamps)
			event:FireClient(player, "level", level)
			if level % Progress.STAR_EVERY == 0 then
				event:FireAllClients("star", player.DisplayName, level)
			end
		elseif stamped then
			event:FireClient(player, "stamp", p.nightStamps % Progress.STAMPS)
		end
	end
	if found and Progress.give(p, found) and event then
		event:FireAllClients("found", player.DisplayName, found)
	end
	PlayerStore.markDirty(player)
	show(player, p)
end

-- luck: 맵의 운(Maps)
function ProgressService.zombie(player: Player, boss: boolean, luck: number)
	local p = PlayerStore.get(player) :: any
	local all = if p then Progress.luck(p, luck) else luck
	local hit = Progress.wheel(workspace:GetServerTimeNow()) == lucky
	progress(
		player,
		if boss then Progress.PER_BOSS else Progress.PER_ZOMBIE,
		Progress.drop("zombie", boss, hit, roll, nil, all)
	)
	if hit then
		OutfitService.give(player, 5) -- 신화 무기와 신화 외형이 함께 나온다
	else
		OutfitService.roll(player, "zombie", boss, all)
	end
end

function ProgressService.mission(player: Player)
	progress(player, Progress.PER_MISSION, Progress.drop("mission", false, false, roll))
	OutfitService.roll(player, "mission", false, 1)
end

function ProgressService.addPlayer(player: Player)
	local p = PlayerStore.get(player) :: any
	if p then
		show(player, p)
	end
end

-- 밤마다 행운 숫자를 새로 뽑아 모두에게 보여 준다
function ProgressService.beginNight()
	lucky = rng:NextInteger(1, Progress.ROULETTE)
	workspace:SetAttribute("NightLucky", lucky)
end

function ProgressService.owns(player: Player, id: number): boolean
	local p = PlayerStore.get(player) :: any
	local w = Weapons.LIST[id]
	if not p or not w then
		return id == 1
	elseif w.level then
		return Progress.level(p.nightStamps) >= w.level
	end
	return id == 1 or Progress.owns(p, id)
end

function ProgressService.start(e: RemoteEvent)
	event = e
end

return ProgressService
