--!strict
-- 랭킹: 모은 방울 점수의 순위를 대기실 판에 보여 준다.
-- 저장소를 쓸 수 있으면 온 세상 열 명, 쓸 수 없으면(스튜디오) 지금 이 서버의 순위를 보여 준다.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Progress = require(ReplicatedStorage.Shared.Night.Progress)
local PlayerStore = require(script.Parent.Parent.Economy.PlayerStore)

local RankService = {}
RankService.ROWS = 10

export type Row = { name: string, points: number, level: number? }

local STORE = "NightPoints_v1"
local EVERY = 60

local store: OrderedDataStore? = nil
local sent: { [number]: number } = {}
local names: { [number]: string } = {}

local function pointsOf(player: Player): number
	local p = PlayerStore.get(player) :: any
	return if p then math.floor(p.nightPoints or 0) else 0
end

local function push(player: Player)
	local n = pointsOf(player)
	if store and n > 0 and sent[player.UserId] ~= n then
		local ok = pcall(function()
			(store :: OrderedDataStore):SetAsync(tostring(player.UserId), n)
		end)
		if ok then
			sent[player.UserId] = n
		end
	end
end

local function nameOf(id: number): string
	if not names[id] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
		if not ok then
			return "플레이어"
		end
		names[id] = name
	end
	return names[id]
end

local function here(): { Row }
	local rows: { Row } = {}
	for _, player in Players:GetPlayers() do
		local p = PlayerStore.get(player) :: any
		table.insert(rows, {
			name = player.DisplayName,
			points = pointsOf(player),
			level = if p then Progress.level(p.nightStamps) else 1,
		})
	end
	table.sort(rows, function(a, b)
		return a.points > b.points
	end)
	return rows
end

local function everywhere(): { Row }?
	if not store then
		return nil
	end
	local ok, page = pcall(function()
		return (store :: OrderedDataStore):GetSortedAsync(false, RankService.ROWS):GetCurrentPage()
	end)
	if not ok or #page == 0 then
		return nil
	end
	local rows: { Row } = {}
	for _, item in page do
		table.insert(rows, { name = nameOf(tonumber(item.key) or 0), points = item.value })
	end
	return rows
end

-- onRows(순위, 온 세상 순위인가)
function RankService.start(onRows: ({ Row }, boolean) -> ())
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, STORE)
	store = if ok then result else nil
	Players.PlayerRemoving:Connect(function(player)
		push(player)
		sent[player.UserId] = nil
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				push(player)
			end
			local all = everywhere()
			onRows(all or here(), all ~= nil)
			task.wait(if all then EVERY else 10)
		end
	end)
end

return RankService
