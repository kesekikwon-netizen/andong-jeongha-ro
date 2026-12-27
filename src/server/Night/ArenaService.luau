--!strict
-- 다른 맵: 처음 떠나는 사람이 있을 때 짓고, 걸을 수 있는 땅을 잰 뒤 데려다 준다.
-- 각 화면에 맵이 다 도착한 것을 확인하고 옮긴다(먼저 옮기면 바닥 없이 떨어진다).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Gate = require(script.Parent.Arenas.Gate)
local Kit = require(script.Parent.Arenas.Kit)
local WalkGrid = require(script.Parent.WalkGrid)

local SPM = Config.StudsPerMeter
local ArenaService = {}
ArenaService.FOLDER = "NightArenas"

local BUILDERS = {
	[2] = require(script.Parent.Arenas.MoonBridge),
	[3] = require(script.Parent.Arenas.MaskVillage),
	[4] = require(script.Parent.Arenas.ToyPark),
	[5] = require(script.Parent.Arenas.StarCastle),
}

type Site = { open: { number }, ready: boolean, parts: number }
local sites: { [number]: Site } = {}
local arrivals: { [Player]: number } = {}
local moving: { [Player]: boolean } = {}
local onHome: (Player) -> ()
local event: RemoteEvent

local function holder(): Instance
	local f = workspace:FindFirstChild(ArenaService.FOLDER)
	if not f then
		f = Instance.new("Folder")
		f.Name = ArenaService.FOLDER
		f.Parent = workspace
	end
	return f :: Instance
end

-- 맵을 짓고(이미 지었으면 기다리기만) 다 되면 true
function ArenaService.prepare(id: number): boolean
	local site = sites[id]
	if site then
		local from = os.clock()
		while not site.ready and os.clock() - from < 20 do
			task.wait(0.1)
		end
		return site.ready
	end
	site = { open = {}, ready = false, parts = 0 }
	sites[id] = site
	local map = Maps.LIST[id]
	local folder = Instance.new("Folder")
	folder.Name = "Arena_" .. id
	local ok, err = pcall(function()
		local k = Kit.new(folder, map.center, id * 101)
		BUILDERS[id](k)
		k:pad(map.color)
		-- 돌아가는 문: 시작 자리의 뒤쪽
		local at = Maps.pad(id) + Vector3.new(0, 0.1, 5.4) * SPM
		Gate.build(
			folder,
			CFrame.lookAt(at, at - Vector3.zAxis),
			Maps.LIST[1].color,
			"정하동",
			"대기실",
			"운동장으로 돌아갑니다",
			"돌아가기",
			function(player)
				onHome(player)
			end
		)
	end)
	if not ok then
		warn("[ro] arena failed:", id, err)
		folder:Destroy()
		sites[id] = nil
		return false
	end
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			site.parts += 1
		end
	end
	folder.Parent = holder()
	site.open = WalkGrid.addArena(
		map.center,
		Maps.pad(id) - Vector3.new(0, 0, Maps.PAD_RADIUS + 5) * SPM,
		(Maps.RADIUS - 3) * SPM,
		folder
	)
	site.ready = true
	return true
end

function ArenaService.open(id: number): { number }
	local site = sites[id]
	return if site and site.ready then site.open else {}
end

function ArenaService.arrived(player: Player, id: unknown)
	if type(id) == "number" then
		arrivals[player] = id
	end
end

function ArenaService.forget(player: Player)
	arrivals[player] = nil
	moving[player] = nil
end

-- 데려다 주기. 옮기기 직전에 still() 로 다시 묻고, 옮긴 뒤 done() 을 부른다.
function ArenaService.travel(player: Player, id: number, still: () -> boolean, done: () -> ())
	if moving[player] then
		return
	end
	moving[player] = true
	arrivals[player] = nil
	event:FireClient(player, "travel", id, -1)
	local ok = id == 1 or ArenaService.prepare(id)
	if ok then
		event:FireClient(player, "travel", id, if id == 1 then 0 else sites[id].parts)
		local from = os.clock()
		while arrivals[player] ~= id and player.Parent and os.clock() - from < 9 do
			task.wait(0.1)
		end
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if ok and char and hum and hum.Health > 0 and still() then
		if hum.SeatPart then
			hum.Sit = false
			task.wait(0.15)
		end
		char:PivotTo(if id == 1 then Rules.startCFrame() else Maps.startCFrame(id))
		done()
	end
	moving[player] = nil
	if player.Parent then
		event:FireClient(player, "landed", id)
	end
end

function ArenaService.start(e: RemoteEvent, home: (Player) -> ())
	event, onHome = e, home
end

function ArenaService.isMoving(player: Player): boolean
	return moving[player] == true
end

return ArenaService
