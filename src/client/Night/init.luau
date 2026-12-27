--!strict
-- "방울의 밤" 화면 쪽 시작점. 서버가 정한 때(workspace 속성 NightPhase)에 맞춰 총·부스터·음악·돔·안내판을 켠다.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local Progress = require(ReplicatedStorage.Shared.Night.Progress)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Arena = require(script.Arena)
local BubbleGun = require(script.BubbleGun)
local Damage = require(script.Damage)
local Duel = require(script.Duel)
local Fx = require(script.Fx)
local Sky = require(script.Sky)
local Booster = require(script.Booster)
local NightHud = require(script.NightHud)
local Sounds = require(script.Sounds)
local Spinner = require(script.Spinner)
local Weapons = require(ReplicatedStorage.Shared.Night.Weapons)
local Outfits = require(ReplicatedStorage.Shared.Night.Outfits)
local Wardrobe = require(script.Wardrobe)
local Zombies = require(script.Zombies)
local Crowd = require(script.Parent.People.Crowd)

local Night = {}

local player = Players.LocalPlayer
local dome: Folder
local floated = 0
local phase: Rules.Phase? = nil
local wave = 0
local beat: any = nil

-- 운동장을 덮는 방울: 엷은 막 하나와 무지개 살, 바닥의 빛나는 테두리
local function buildDome()
	dome = Instance.new("Folder")
	dome.Name = "BubbleDome"
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, clear: number): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = if name == "Skin" then Enum.Material.SmoothPlastic else Enum.Material.Neon
		p.Color = color
		p.Size = size
		p.CFrame = cf
		p.Transparency = 1
		p:SetAttribute("Clear", clear)
		p.Parent = dome
		return p
	end
	local skin = part("Skin", Rules.DOME * 2, Rules.FIELD, Color3.fromRGB(150, 205, 255), 0.9)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = skin
	local r = Rules.DOME
	local function strip(
		name: string,
		from: Vector3,
		to: Vector3,
		thick: number,
		hue: number,
		clear: number
	)
		local a, b = Rules.FIELD * from, Rules.FIELD * to
		local size = Vector3.new(thick, thick, (b - a).Magnitude + thick * 0.5)
		part(name, size, CFrame.lookAt((a + b) / 2, b), Color3.fromHSV(hue % 1, 0.55, 1), clear)
	end
	local function on(yaw: number, up: number): Vector3
		return Vector3.new(math.cos(yaw) * math.cos(up), math.sin(up), math.sin(yaw) * math.cos(up))
			* r
	end
	for i = 0, 71 do
		local a0, a1 = i / 72 * 2 * math.pi, (i + 1) / 72 * 2 * math.pi
		strip("Rim", on(a0, 0.012), on(a1, 0.012), 0.7, i / 72, 0.15)
	end
	for rib = 0, 11 do
		local yaw = rib / 12 * 2 * math.pi
		for i = 0, 13 do
			local u0, u1 = i / 14 * math.pi / 2, (i + 1) / 14 * math.pi / 2
			strip("Rib", on(yaw, u0), on(yaw, u1), 0.34, rib / 12 + i / 28, 0.35 + i * 0.03)
		end
	end
	dome.Parent = workspace
end

local function setDome(on: boolean)
	for _, p in dome:GetChildren() do
		if p:IsA("BasePart") then
			local clear = p:GetAttribute("Clear") :: number
			TweenService:Create(p, TweenInfo.new(3), { Transparency = if on then clear else 1 })
				:Play()
		end
	end
end

local function enter(new: Rules.Phase)
	local old = phase
	phase = new
	-- 기본 도구 줄이 소지품 줄 위에 겹치므로 밤에는 감춘다
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, new ~= "night")
	if new == "night" then
		floated = 0
		wave = 1
		NightHud.score(0, 0)
		Booster.setActive(true)
		Sounds.music("night", 1)
		setDome(true)
		NightHud.news(
			"밤이 왔습니다! 방울총으로 좀비를 하늘로 띄우세요",
			Color3.fromRGB(255, 214, 92),
			6
		)
	elseif new == "dusk" then
		Sounds.music("dusk", 1)
		setDome(true)
		NightHud.news(
			"해가 집니다. 운동장 방울 안은 안전합니다",
			Color3.fromRGB(255, 180, 120),
			6
		)
	else
		Booster.setActive(false)
		Sounds.music(nil)
		setDome(false)
		NightHud.combo(0)
		NightHud.sight(false)
		if old == "night" then
			local score = player:GetAttribute("NightScore") or 0
			NightHud.news(
				string.format(
					"아침입니다! 좀비 %d마리를 띄우고 %d점을 모았습니다",
					floated,
					score :: number
				),
				Color3.fromRGB(150, 230, 255),
				8
			)
		end
	end
end

-- 방울에 갇힌 플레이어가 떠오르는 모습. 내 캐릭터일 때는 실제로 띄운다.
local function caught(userId: number, seconds: number)
	local who = Players:GetPlayerByUserId(userId)
	local char = who and who.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 8
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	ball.Anchored = true
	ball.Material = Enum.Material.Glass
	ball.Color = Color3.fromRGB(255, 170, 210)
	ball.Transparency = 0.55
	ball.Parent = workspace
	local conn = RunService.RenderStepped:Connect(function()
		ball.CFrame = root.CFrame
	end)
	local push: LinearVelocity? = nil
	local hold: Attachment? = nil
	if who == player then
		NightHud.news(
			if Arena.map() == 1
				then "방울에 갇혔습니다! 운동장으로 돌아갑니다"
				else "방울에 갇혔습니다! 시작 자리로 돌아갑니다",
			Color3.fromRGB(255, 118, 158),
			seconds
		)
		BubbleGun.hold(false)
		hold = Instance.new("Attachment")
		hold.Parent = root
		push = Instance.new("LinearVelocity")
		push.Attachment0 = hold
		push.MaxForce = 1e6
		push.VectorVelocity = Vector3.new(0, 11, 0)
		push.Parent = root
	end
	Sounds.at("float", root.Position, 0.8)
	task.delay(seconds, function()
		conn:Disconnect()
		ball:Destroy()
		if push then
			push:Destroy()
		end
		if hold then
			hold:Destroy()
		end
	end)
end

local function hurt(from: Vector3)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local away = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
		away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
		root.AssemblyLinearVelocity = away * 42 + Vector3.new(0, 34, 0)
	end
	Sounds.here("groan", 1.4)
	NightHud.news(
		"앗, 잡혔다! 하트가 하나 줄었습니다",
		Color3.fromRGB(255, 118, 158),
		1.6
	)
end

function Night.start()
	local remotes = ReplicatedStorage:WaitForChild(Config.RemoteFolderName)
	local event = remotes:WaitForChild("Night") :: RemoteEvent
	local feed = remotes:WaitForChild("NightFeed") :: UnreliableRemoteEvent
	Sounds.start()
	Fx.start()
	Spinner.start()
	Damage.start()
	buildDome()
	NightHud.start(BubbleGun.hold, Booster.dash)
	Booster.start(NightHud.charge)
	Zombies.start(event, feed)
	Sky.start(event)
	Crowd.setPanicSource(Zombies.nearest)
	BubbleGun.start(event, feed, NightHud.combo)
	Wardrobe.start(event)
	Duel.start()
	Arena.start(event)

	event.OnClientEvent:Connect(function(action: string, a: any, b: any, c: any, byUser: any)
		if action == "float" then
			if byUser == player.UserId then
				floated += 1
				Booster.refill(0.34)
			end
		elseif action == "stamp" then
			Sounds.here("sparkle")
			NightHud.news(
				string.format("오늘 몫을 다 채웠습니다! 도장 %d/%d", a, Progress.STAMPS),
				Color3.fromRGB(255, 226, 120),
				5
			)
		elseif action == "level" then
			Sounds.here("sparkle")
			Sounds.here("pick", 0.7)
			NightHud.news(
				string.format("레벨 %d이 되었습니다!", a),
				Color3.fromRGB(255, 226, 120),
				7
			)
		elseif action == "found" then
			local w = Weapons.of(b)
			Sounds.here("sparkle", 0.8)
			NightHud.news(
				string.format('%s 님이 %s 무기 "%s"을 찾았습니다!', a, w.grade, w.name),
				w.color,
				4 + b
			)
		elseif action == "locked" then
			local w = Weapons.of(a)
			NightHud.news(
				if w.level
					then string.format(
						"레벨 %d이 되면 저절로 열리는 별 무기입니다",
						w.level
					)
					elseif a >= 3 then w.grade
						.. " 무기는 좀비에게서만 얻을 수 있습니다"
					else "일거리나 좀비 사냥으로 먼저 얻어야 합니다",
				w.color,
				3
			)
		elseif action == "weapon" then
			local w = Weapons.of(a)
			Sounds.here("pick")
			Sounds.here("sparkle")
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				Fx.blast(root.Position, 5 + math.min(a, 6) * 2, w.color:ToHSV())
			end
			NightHud.news(w.grade .. " · " .. w.name .. "! " .. w.note, w.color, 3)
		elseif action == "wardrobe" then
			Wardrobe.open(a)
		elseif action == "look" then
			local o = Outfits.LIST[a]
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			Sounds.here("pick")
			if o and o.grade >= 2 and root and root:IsA("BasePart") then
				local _, color = Wardrobe.grade(a)
				Sounds.here("sparkle")
				Fx.blast(root.Position, 2 + o.grade * 2, color:ToHSV())
			end
		elseif action == "foundLook" then
			local o = Outfits.LIST[b]
			local grade, color = Wardrobe.grade(b)
			Sounds.here("sparkle", 0.8)
			NightHud.news(
				string.format('%s 님이 %s 외형 "%s"을 찾았습니다!', a, grade, o.name),
				color,
				3 + o.grade
			)
		elseif action == "duel" then
			Sounds.here("pick")
			NightHud.news(
				if b > 0
					then string.format("%s 님의 하트를 하나 줄였습니다!", a)
					else string.format("%s 님을 방울에 가뒀습니다!", a),
				Color3.fromRGB(150, 230, 255),
				2.5
			)
		elseif action == "caught" then
			caught(a, b)
		elseif action == "hurt" then
			hurt(a)
		elseif action == "shower" then
			Sounds.here("rumble")
			NightHud.news(
				"유성우가 쏟아집니다! 붉은 고리를 피하고, 방울로 터뜨리세요",
				Color3.fromRGB(255, 120, 70),
				6
			)
		elseif action == "boss" then
			if b == Arena.map() then
				NightHud.news(
					string.format(
						if b == 1
							then "%s이 나타났습니다! 모두 힘을 합쳐 띄우세요"
							else "%s이 나타났습니다! 땅을 구르면 뛰어넘으세요",
						Rules.KINDS[a].name
					),
					Color3.fromRGB(255, 120, 90),
					6
				)
				Sounds.here("rumble", 0.8)
			end
		elseif action == "gate" then
			local map = Maps.of(a)
			NightHud.news(
				if b == "day"
					then map.name .. "의 문은 밤에 열립니다"
					else string.format(
						"%s 등급(%d점)이 되면 갈 수 있습니다",
						map.rank,
						map.need
					),
				map.color,
				3.5
			)
		elseif action == "rank" then
			local map = Maps.of(b)
			if c == player.UserId then
				Sounds.here("sparkle")
				Sounds.here("pick", 0.7)
				NightHud.news(
					string.format(
						'%s 등급이 되었습니다! "%s" 맵의 문이 열렸습니다',
						map.rank,
						map.name
					),
					map.color,
					8
				)
			else
				NightHud.news(
					string.format("%s 님이 %s 등급이 되었습니다!", a, map.rank),
					map.color,
					4
				)
			end
		elseif action == "star" then
			Sounds.here("sparkle", 0.7)
			local gun = ""
			for _, w in Weapons.LIST do
				if w.level == b then
					gun = string.format(' 별 무기 "%s"이 열렸습니다', w.name)
				end
			end
			NightHud.news(
				string.format("%s 님이 레벨 %d이 되었습니다!%s", a, b, gun),
				Color3.fromRGB(130, 244, 224),
				9
			)
		end
	end)
	player:GetAttributeChangedSignal("NightHearts"):Connect(function()
		NightHud.hearts((player:GetAttribute("NightHearts") or 0) :: number)
	end)

	local function growth()
		NightHud.growth(
			(player:GetAttribute("NightLevel") or 1) :: number,
			(player:GetAttribute("NightStamps") or 0) :: number,
			(player:GetAttribute("NightDaily") or 0) :: number,
			(player:GetAttribute("NightPoints") or 0) :: number
		)
	end
	player:GetAttributeChangedSignal("NightDaily"):Connect(growth)
	player:GetAttributeChangedSignal("NightStamps"):Connect(growth)
	player:GetAttributeChangedSignal("NightPoints"):Connect(growth)
	growth()

	if RunService:IsStudio() then
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == Enum.KeyCode.N then
				event:FireServer("skip")
			end
		end)
	end

	event:FireServer("hello")

	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		NightHud.sight(BubbleGun.aiming())
		if phase == "night" then
			NightHud.wheel(
				Progress.wheel(workspace:GetServerTimeNow()),
				(workspace:GetAttribute("NightLucky") or 0) :: number
			)
		end
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local now = (workspace:GetAttribute("NightPhase") or "day") :: Rules.Phase
		if now ~= phase then
			enter(now)
		end
		NightHud.time(now, Lighting.ClockTime)
		NightHud.sound(now ~= "day" or BubbleGun.aiming())
		if now == "night" then
			NightHud.score(floated, (player:GetAttribute("NightScore") or 0) :: number)
			local map = Arena.map()
			if map == 1 then
				NightHud.town((workspace:GetAttribute("TownDamage") or 0) :: number)
			else
				NightHud.arena(
					Maps.LIST[map].name,
					Maps.LIST[map].color,
					(workspace:GetAttribute("BossLeft_" .. map) or Maps.LIST[map].quota) :: number
				)
			end
			local b = workspace:GetAttribute("NightBeat")
			if b ~= beat then
				beat = b
				if b == "rush" then
					Sounds.here("rumble", 1.3)
					NightHud.news("좀비 떼가 몰려옵니다!", Color3.fromRGB(255, 120, 90), 3)
				elseif b == "rest" then
					NightHud.news(
						"잠깐 조용합니다. 숨을 고르세요",
						Color3.fromRGB(150, 230, 255),
						3
					)
				end
				Sounds.music("night", (1 + (wave - 1) * 0.06) * (if b == "rush" then 1.12 else 1))
			end
			local w = (workspace:GetAttribute("NightWave") or 1) :: number
			if w ~= wave then
				wave = w
				Sounds.music("night", 1 + (w - 1) * 0.06)
				if w == 2 then
					NightHud.news(
						"깊은 밤입니다. 좀비가 더 많이 나옵니다!",
						Color3.fromRGB(190, 160, 255),
						5
					)
				end
			end
		end
	end)
end

return Night
