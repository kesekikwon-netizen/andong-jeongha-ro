--!strict
-- 운동장의 「오늘의 미션」 안내판. 사람마다 하루에 할 일 셋을 골라 주고, 끝내면 덤을 준다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Jobs = require(ReplicatedStorage.Shared.Missions.Jobs)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)

local MissionBoard = {}

MissionBoard.BONUS = 3000
local PICKS = 3
local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB

type Pick = { job: Jobs.Job, shop: Model, at: Vector3, done: boolean }
type Day = { day: number, picks: { Pick } }
export type Place = { shop: Model, at: Vector3 }

local days: { [Player]: Day } = {}
local places: { [string]: { Place } } = {} -- 일 이름 → 할 수 있는 곳

function MissionBoard.add(job: Jobs.Job, shop: Model, at: Vector3)
	places[job.id] = places[job.id] or {}
	table.insert(places[job.id], { shop = shop, at = at })
end

-- 한국 시각으로 날이 바뀌면 새로 고른다
local function today(player: Player): Day
	local day = (os.time() + 9 * 3600) // 86400
	local d = days[player]
	if d and d.day == day then
		return d
	end
	local rng = Random.new(day * 7919 + player.UserId % 100003)
	local school: { Jobs.Job }, town: { Jobs.Job } = {}, {}
	for _, job in Jobs.LIST do
		local where = places[job.id]
		if where then
			local list = if where[1].shop:GetAttribute("schoolRoom") then school else town
			table.insert(list, job)
		end
	end
	rng:Shuffle(school)
	rng:Shuffle(town)
	-- 학교에서 둘, 동네에서 하나
	local picks: { Pick } = {}
	for _, job in { school[1], school[2], town[1] } do
		if job and #picks < PICKS then
			local where = places[job.id]
			local w = where[rng:NextInteger(1, #where)]
			table.insert(picks, { job = job, shop = w.shop, at = w.at, done = false })
		end
	end
	local new = { day = day, picks = picks }
	days[player] = new
	return new
end

function MissionBoard.list(player: Player): { any }
	local out = {}
	for _, p in today(player).picks do
		table.insert(out, {
			id = p.job.id,
			title = p.job.title .. (if p.done then " (끝냄)" else ""),
			about = p.shop.Name .. " · " .. p.job.about,
			wage = p.job.wage + (if p.done then 0 else MissionBoard.BONUS),
			at = p.at,
			place = p.shop.Name,
		})
	end
	return out
end

-- 일을 끝냈을 때의 덤. 하루에 한 번씩만 준다.
function MissionBoard.finish(player: Player, id: string): number
	for _, p in today(player).picks do
		if p.job.id == id and not p.done then
			p.done = true
			return MissionBoard.BONUS
		end
	end
	return 0
end

function MissionBoard.forget(player: Player)
	days[player] = nil
end

function MissionBoard.build(onOpen: (Player) -> ())
	local folder = Instance.new("Folder")
	folder.Name = "MissionBoard"
	local at = Rules.FIELD * CFrame.new(0, 0, -11 * SPM) * CFrame.Angles(0, math.pi, 0)
	local function box(size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size * SPM
		p.CFrame = at * CFrame.new(pos * SPM)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = folder
		return p
	end
	for _, s in { -1, 1 } do
		box(
			Vector3.new(0.14, 3.5, 0.14),
			Vector3.new(s * 2.2, 1.75, 0),
			rgb(150, 104, 62),
			Enum.Material.Wood
		)
	end
	box(Vector3.new(4.9, 0.14, 0.7), Vector3.new(0, 3.5, 0), rgb(214, 96, 74))
	local board = box(Vector3.new(4.3, 2.1, 0.1), Vector3.new(0, 2.2, 0), rgb(38, 92, 66))
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(860, 420)
	face.LightInfluence = 0.3
	face.MaxDistance = 300
	face.Parent = board
	local function line(words: string, y: number, h: number, color: Color3)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.04, y)
		t.Size = UDim2.fromScale(0.92, h)
		t.FontFace = Theme.FONT
		t.TextScaled = true
		t.TextColor3 = color
		t.Text = words
		t.Parent = face
	end
	line("오늘의 미션", 0.08, 0.36, rgb(255, 232, 140))
	line("학교와 동네에서 할 일 세 가지", 0.5, 0.15, rgb(244, 246, 240))
	line("F를 누르면 길을 알려 드립니다", 0.72, 0.15, rgb(180, 230, 200))
	local spot = Instance.new("Attachment")
	spot.Position = Vector3.new(0, -0.7, -0.6) * SPM
	spot.Parent = board
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "오늘의 미션"
	prompt.ActionText = "보기"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.MaxActivationDistance = 4 * SPM
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(onOpen)
	folder.Parent = workspace
end

return MissionBoard
