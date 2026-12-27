--!strict
-- 다른 맵의 화면 쪽: 떠날 때의 가림막, 맵마다 다른 하늘빛, 돌고 둥실거리는 것들, 대왕의 발구르기 물결.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DayCycle = require(ReplicatedStorage.Shared.DayCycle)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Presets = require(ReplicatedStorage.Shared.Lighting.Presets)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local Fx = require(script.Parent.Fx)
local Sounds = require(script.Parent.Sounds)

local Arena = {}

local TAG = "NightTurn" -- server/Night/Arenas/Kit 의 TURN
local player = Players.LocalPlayer
local cover: CanvasGroup
local coverTitle: TextLabel
local coverNote: TextLabel
local ball: Frame
local leaving = 0

function Arena.map(): number
	return (player:GetAttribute("NightMap") or 1) :: number
end

-- 내가 있는 맵만 보이게 하고 나머지는 치워 둔다(서로의 산과 행성이 겹쳐 보이지 않고, 정하동도 가벼워진다)
local shelf: Folder
local function stage(id: number)
	local all = workspace:FindFirstChild("NightArenas")
	if not all then
		return
	end
	for _, place in { all, shelf :: Instance } do
		for _, f in place:GetChildren() do
			local want: Instance = if f.Name == "Arena_" .. id then all else shelf
			if f.Parent ~= want then
				f.Parent = want
			end
		end
	end
end

-- ── 돌고 둥실거리는 것들 ────────────────────────────────────────────────
type Mover = {
	map: number,
	pivot: CFrame,
	rate: number,
	bob: number,
	axis: Vector3,
	phase: number,
	parts: { BasePart },
	rest: { CFrame },
}
local movers: { [Model]: Mover } = {}

local function add(m: Instance)
	if not m:IsA("Model") then
		return
	end
	-- 부품이 모두 도착한 뒤에 잰다
	task.delay(1.5, function()
		if not m.Parent then
			return
		end
		local pivot = m:GetPivot()
		local mover: Mover = {
			map = Maps.at(pivot.Position),
			pivot = pivot,
			rate = (m:GetAttribute("Rate") or 0) :: number,
			bob = (m:GetAttribute("Bob") or 0) :: number,
			axis = (m:GetAttribute("Axis") or Vector3.yAxis) :: Vector3,
			phase = pivot.X * 0.13 + pivot.Z * 0.07,
			parts = {},
			rest = {},
		}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(mover.parts, p)
				table.insert(mover.rest, pivot:ToObjectSpace(p.CFrame))
			end
		end
		movers[m] = mover
	end)
end

local parts: { BasePart } = {}
local frames: { CFrame } = {}
local function turnAll()
	local cam = workspace.CurrentCamera
	if not cam or next(movers) == nil then
		return
	end
	table.clear(parts)
	table.clear(frames)
	local eye, now, here = cam.CFrame.Position, os.clock(), Arena.map()
	local n = 0
	for _, m in movers do
		if m.map == here and (here > 1 or (m.pivot.Position - eye).Magnitude < 260) then
			local at = m.pivot
				* CFrame.new(0, math.sin(now * 1.1 + m.phase) * m.bob, 0)
				* CFrame.fromAxisAngle(m.axis, now * m.rate)
			for i, p in m.parts do
				n += 1
				parts[n] = p
				frames[n] = at * m.rest[i]
			end
		end
	end
	if n > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- ── 하늘빛 ──────────────────────────────────────────────────────────────
local tinted = false
local function mood()
	local sky = Maps.of(Arena.map()).sky
	if not sky then
		if tinted then
			tinted = false
			local terrain = workspace:FindFirstChildOfClass("Terrain")
			local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
			if clouds then
				clouds.Enabled = true
			end
			Presets.apply(DayCycle.resolveClock(workspace:GetServerTimeNow()))
		end
		return
	end
	tinted = true
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		air.Color, air.Decay = sky.color, sky.decay
		air.Density, air.Haze, air.Offset = sky.density, sky.haze, 0
	end
	Lighting.Ambient = sky.ambient
	Lighting.OutdoorAmbient = sky.ambient
	Lighting.ExposureCompensation = sky.bright
	Lighting.Brightness = 1.6 -- 달빛
	local tone = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if tone then
		tone.TintColor = sky.tint
	end
	local terrain = workspace:FindFirstChildOfClass("Terrain")
	local clouds = terrain and terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Enabled = false
	end
end

-- ── 떠날 때의 가림막 ────────────────────────────────────────────────────
local function raise(id: number)
	local map = Maps.of(id)
	coverTitle.Text = map.name
	coverTitle.TextColor3 = map.color:Lerp(Color3.new(1, 1, 1), 0.35)
	coverNote.Text = map.note
	ball.BackgroundColor3 = map.color
	cover.BackgroundColor3 = map.color:Lerp(Color3.fromRGB(12, 12, 28), 0.82)
	cover.Visible = true
	TweenService:Create(cover, TweenInfo.new(0.35), { GroupTransparency = 0 }):Play()
end

local function lower()
	local t = TweenService:Create(cover, TweenInfo.new(0.7), { GroupTransparency = 1 })
	t.Completed:Connect(function()
		if leaving == 0 then
			cover.Visible = false
		end
	end)
	t:Play()
end

local function count(folder: Instance): number
	local n = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- want: 이 맵의 부품 수(-1 이면 서버가 아직 짓는 중)
local function travel(event: RemoteEvent, id: number, want: number)
	if want < 0 then
		leaving = id
		Sounds.here("sparkle", 0.7)
		Sounds.here("dash", 0.6)
		raise(id)
		return
	end
	local from = os.clock()
	while id > 1 and os.clock() - from < 8 do
		stage(id)
		local all = workspace:FindFirstChild("NightArenas")
		local folder = all and all:FindFirstChild("Arena_" .. id)
		if folder and count(folder) >= want then
			break
		end
		task.wait(0.15)
	end
	task.wait(0.4)
	event:FireServer("arrived", id)
end

local function buildCover()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoTravel"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90
	gui.Parent = player:WaitForChild("PlayerGui")
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.GroupTransparency = 1
	group.BorderSizePixel = 0
	group.Visible = false
	group.Parent = gui
	cover = group
	local function text(size: number, y: number): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5, 0, 0.5, y)
		l.Size = UDim2.new(0.9, 0, 0, size + 14)
		l.FontFace = Theme.FONT
		l.TextSize = size
		l.TextColor3 = Theme.TEXT
		l.Text = ""
		l.Parent = group
		return l
	end
	coverTitle = text(54, 66)
	coverNote = text(22, 116)
	ball = Instance.new("Frame")
	ball.AnchorPoint = Vector2.new(0.5, 0.5)
	ball.Position = UDim2.new(0.5, 0, 0.5, -50)
	ball.Size = UDim2.fromOffset(110, 110)
	ball.BackgroundTransparency = 0.55
	ball.Parent = group
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ball
	local edge = Instance.new("UIStroke")
	edge.Thickness = 5
	edge.Color = Color3.new(1, 1, 1)
	edge.Parent = ball
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 118, 158)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 214, 92)),
		ColorSequenceKeypoint.new(0.7, Color3.fromRGB(120, 236, 200)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 140, 255)),
	})
	rainbow.Parent = edge
	RunService.RenderStepped:Connect(function()
		if cover.Visible then
			local t = os.clock()
			rainbow.Rotation = t * 160 % 360
			ball.Size = UDim2.fromOffset(110 + math.sin(t * 4) * 7, 110 - math.sin(t * 4) * 7)
		end
	end)
end

-- ── 대왕의 발구르기 ─────────────────────────────────────────────────────
type Ripple = { at: Vector3, from: number, parts: { Part } }
local ripples: { Ripple } = {}
local N = 40

local function stomp(at: Vector3)
	Sounds.at("groan", at, 0.45)
	task.delay(Rules.STOMP_WARN, function()
		local r: Ripple = { at = at, from = os.clock(), parts = {} }
		for i = 1, N do
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromHSV(i / N, 0.6, 1)
			p.Parent = workspace
			r.parts[i] = p
		end
		table.insert(ripples, r)
		Sounds.at("boom", at, 1.3)
		Fx.shake(at, 1.1)
		Fx.burst("splash", at + Vector3.yAxis, nil, 60)
	end)
end

local function stepRipples()
	for i = #ripples, 1, -1 do
		local w = ripples[i]
		local r = (os.clock() - w.from) * Rules.STOMP_SPEED
		if r > Rules.STOMP_REACH then
			for _, p in w.parts do
				p:Destroy()
			end
			table.remove(ripples, i)
			continue
		end
		local fade = r / Rules.STOMP_REACH
		local side = 2 * math.pi * math.max(r, 1) / N * 1.1
		for j, p in w.parts do
			local a = j / N * math.pi * 2
			p.Size = Vector3.new(2.2, 2.6 * (1 - fade * 0.4), side)
			p.CFrame = CFrame.new(w.at + Vector3.new(math.cos(a) * r, 1, math.sin(a) * r))
				* CFrame.Angles(0, -a, 0)
			p.Transparency = 0.25 + fade * 0.45
		end
	end
end

function Arena.start(event: RemoteEvent)
	buildCover()
	shelf = Instance.new("Folder")
	shelf.Name = "NightArenaShelf"
	shelf.Parent = ReplicatedStorage
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(m)
		movers[m :: Model] = nil
	end)
	for _, m in CollectionService:GetTagged(TAG) do
		add(m)
	end
	event.OnClientEvent:Connect(function(action: string, a: any, b: any)
		if action == "travel" then
			travel(event, a, b)
		elseif action == "landed" then
			leaving = 0
			stage(Arena.map())
			mood()
			lower()
		elseif action == "stomp" then
			stomp(b)
		end
	end)
	player:GetAttributeChangedSignal("NightMap"):Connect(mood)
	RunService.RenderStepped:Connect(function()
		turnAll()
		stepRipples()
	end)
	-- 서버가 시각에 맞춰 하늘을 고치므로 맵의 하늘빛을 다시 입힌다
	task.spawn(function()
		while true do
			task.wait(0.4)
			mood()
			if leaving == 0 then
				stage(Arena.map())
			end
		end
	end)
end

return Arena
