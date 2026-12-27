--!strict
-- 외형: 고른 옷을 입히고, 얻은 옷을 저장한다. 겉모습만 바뀌고 세기는 같다.
-- 일반복 50벌은 누구나 처음부터 고른다. 희귀까지는 일거리에서도 나오고, 영웅 이상은 좀비에게서만 나온다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local OutfitModel = require(ReplicatedStorage.Shared.Night.OutfitModel)
local Outfits = require(ReplicatedStorage.Shared.Night.Outfits)
local Progress = require(ReplicatedStorage.Shared.Night.Progress)
local PlayerStore = require(script.Parent.Parent.Economy.PlayerStore)

local OutfitService = {}
OutfitService.OPEN_ALL = true -- 시험 기간: 신화까지 누구나 입어 볼 수 있다
OutfitService.OWN = -1 -- 내 원래 모습(0 은 아직 고르지 않음)

local REST = 0.5
local rng = Random.new()
local event: RemoteEvent? = nil
local lastPick: { [Player]: number } = {}

local function show(player: Player, p: any)
	player:SetAttribute("NightLook", p.nightLook)
	player:SetAttribute("NightLooks", table.concat(p.nightLooks, ","))
end

local function mayWear(p: any, id: number): boolean
	local o = Outfits.LIST[id]
	return o ~= nil
		and (
			o.grade == 1
			or OutfitService.OPEN_ALL
			or table.find(p.nightLooks, id) ~= nil
			or (o.level ~= nil and Progress.level(p.nightStamps) >= o.level)
		)
end

function OutfitService.addPlayer(player: Player)
	local p = PlayerStore.get(player) :: any
	player:SetAttribute("NightLookOpen", OutfitService.OPEN_ALL)
	if p then
		show(player, p)
	end
end

function OutfitService.removePlayer(player: Player)
	lastPick[player] = nil
end

function OutfitService.onCharacter(player: Player, char: Model)
	local p = PlayerStore.get(player) :: any
	if not p or not mayWear(p, p.nightLook) then
		return
	end
	-- 원래 겉모습이 다 붙은 뒤에 입혀야 옷이 겹치지 않는다
	local from = os.clock()
	while not player:HasAppearanceLoaded() and os.clock() - from < 8 do
		task.wait(0.1)
	end
	if player.Character == char and char.Parent then
		OutfitModel.wear(char, p.nightLook)
	end
end

local function choose(player: Player, id: unknown)
	local p = PlayerStore.get(player) :: any
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if
		typeof(id) ~= "number"
		or not p
		or not char
		or not hum
		or hum.Health <= 0
		or now - (lastPick[player] or 0) < REST
	then
		return
	end
	if id == OutfitService.OWN then
		if p.nightLook > 0 then
			-- 원래 모습은 캐릭터를 새로 불러와야 온전히 돌아온다. 차에 탄 채로는 하지 않는다.
			if hum.SeatPart then
				return
			end
			lastPick[player] = now + 3
			p.nightLook = id
			local cf = char:GetPivot()
			player:LoadCharacterAsync()
			task.wait(0.4)
			local new = player.Character
			if new and new.Parent then
				new:PivotTo(cf)
			end
		end
		p.nightLook = id
	elseif mayWear(p, id) then
		lastPick[player] = now
		p.nightLook = id
		OutfitModel.wear(char, id)
	else
		return
	end
	PlayerStore.markDirty(player)
	show(player, p)
	if event then
		event:FireClient(player, "look", id)
	end
end

-- 그 등급에서 아직 없는 옷 하나를 준다
function OutfitService.give(player: Player, grade: number): boolean
	local p = PlayerStore.get(player) :: any
	if not p then
		return false
	end
	local left = {}
	for _, id in Outfits.ofGrade(grade) do
		if not table.find(p.nightLooks, id) then
			table.insert(left, id)
		end
	end
	if #left == 0 then
		return false
	end
	local id = left[rng:NextInteger(1, #left)]
	table.insert(p.nightLooks, id)
	PlayerStore.markDirty(player)
	show(player, p)
	if event then
		event:FireAllClients("foundLook", player.DisplayName, id)
	end
	return true
end

-- 일거리나 좀비에게서 나올 때가 되었는지 굴려 본다
function OutfitService.roll(
	player: Player,
	source: "mission" | "zombie",
	boss: boolean,
	luck: number
)
	local grade = Progress.drop(source, boss, false, function(n)
		return rng:NextInteger(1, math.max(1, n))
	end, Progress.LOOKS, luck)
	if grade then
		OutfitService.give(player, grade)
	end
end

function OutfitService.start(e: RemoteEvent)
	event = e
	e.OnServerEvent:Connect(function(player, action, id)
		if action == "wear" then
			choose(player, id)
		end
	end)
end

return OutfitService
