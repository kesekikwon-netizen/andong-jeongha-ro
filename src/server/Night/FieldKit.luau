--!strict
-- 대기실(학교 운동장): 방울총 진열대(다섯 등급과 별 무기 다섯), 다른 맵으로 가는 문, 탈것, 연습 표적, 안내판. 좀비가 들어올 수 없는 구간이다.
-- 지금은 시험 기간이라 신화까지 누구나 골라 쓸 수 있다(OPEN_ALL).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Maps = require(ReplicatedStorage.Shared.Night.Maps)
local OutfitModel = require(ReplicatedStorage.Shared.Night.OutfitModel)
local Outfits = require(ReplicatedStorage.Shared.Night.Outfits)
local Rules = require(ReplicatedStorage.Shared.Night.Rules)
local Theme = require(ReplicatedStorage.Shared.Ui.Theme)
local WeaponModel = require(ReplicatedStorage.Shared.Night.WeaponModel)
local Weapons = require(ReplicatedStorage.Shared.Night.Weapons)
local Gate = require(script.Parent.Arenas.Gate)
local RankService = require(script.Parent.RankService)
local DriveService = require(script.Parent.Parent.World.DriveService)

local SPM = Config.StudsPerMeter
local FieldKit = {}
FieldKit.OPEN_ALL = true

local rgb = Color3.fromRGB
local SMOOTH, NEON, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Metal
local PEARL, INK = rgb(246, 243, 238), rgb(36, 40, 54)

local function part(
	parent: Instance,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	solid: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = "Kit"
	p.Shape = shape
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or SMOOTH
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- 운동장 바닥 위의 자리(미터). 바라보는 쪽은 look
local function ground(x: number, z: number, look: Vector3): CFrame
	local at = Rules.FIELD * Vector3.new(x * SPM, 0, z * SPM)
	local hit = workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0))
	local p = if hit then hit.Position else at
	return CFrame.lookAt(p, p + Rules.FIELD:VectorToWorldSpace(look))
end

local function label(
	parent: Instance,
	words: string,
	size: number,
	color: Color3,
	y: number,
	h: number
)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, h)
	l.Position = UDim2.fromScale(0, y)
	l.FontFace = Theme.FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeColor3 = rgb(20, 22, 34)
	l.TextStrokeTransparency = 0.25
	l.Text = words
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = size
	cap.Parent = l
	l.Parent = parent
end

-- 총 진열대 하나
local function stand(folder: Folder, id: number, cf: CFrame, onPick: (Player, number) -> ())
	local w = Weapons.LIST[id]
	local up = CFrame.Angles(0, 0, math.rad(90))
	local C = Enum.PartType.Cylinder
	part(folder, C, Vector3.new(0.7, 9, 9), cf * CFrame.new(0, 0.35, 0) * up, PEARL, nil, true)
	part(folder, C, Vector3.new(0.16, 9.3, 9.3), cf * CFrame.new(0, 0.62, 0) * up, w.color, NEON)
	part(folder, C, Vector3.new(2.2, 5, 5), cf * CFrame.new(0, 1.7, 0) * up, INK, nil, true)
	part(folder, C, Vector3.new(0.2, 5.3, 5.3), cf * CFrame.new(0, 2.8, 0) * up, w.color, NEON)
	-- 등급이 높을수록 높고 밝은 빛기둥
	local tall = 6 + math.min(id, 5) * 7
	for i = 1, 2 do
		local beam = part(
			folder,
			C,
			Vector3.new(tall / i, 4.6 - i * 1.2, 4.6 - i * 1.2),
			cf * CFrame.new(0, 2.9 + tall / i / 2, 0) * up,
			w.color,
			NEON
		)
		beam.Transparency = 0.93 - math.min(id, 5) * 0.02
	end
	local show = Instance.new("Model")
	show.Name = "Show_" .. id
	local handle =
		part(show, Enum.PartType.Block, Vector3.one * 0.4, cf * CFrame.new(0, 5.2, 0), w.color)
	handle.Transparency = 1
	WeaponModel.build(show, handle, id)
	show.Parent = folder
	CollectionService:AddTag(handle, "NightShow")

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(11, 4.6)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0)
	tag.MaxDistance = 230
	tag.LightInfluence = 0
	label(tag, w.grade, 40, w.color, 0, 0.3)
	label(tag, w.name, 48, rgb(255, 255, 255), 0.3, 0.4)
	label(tag, w.note, 30, rgb(226, 232, 244), 0.72, 0.26)
	tag.Parent = handle

	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = w.grade .. " · " .. w.name
	prompt.ActionText = "무기 들기"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent =
		part(folder, Enum.PartType.Block, Vector3.one, cf * CFrame.new(0, 3.2, 0), w.color)
	local holder = prompt.Parent :: Part
	holder.Transparency = 1
	prompt.Triggered:Connect(function(player)
		onPick(player, id)
	end)
end

-- 탈것. 앞은 cf 의 +Z (세워 둔 차와 같은 약속)
local function ride(folder: Folder, kind: string, cf: CFrame)
	local car = Instance.new("Model")
	car.Name = kind
	car:SetAttribute("Role", "ParkedCar")
	car:SetAttribute("carType", kind)
	local B, C, R = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball
	local along = CFrame.Angles(0, math.rad(90), 0)
	local up = CFrame.Angles(0, 0, math.rad(90))
	local function p(
		shape: Enum.PartType,
		size: Vector3,
		at: CFrame,
		color: Color3,
		m: Enum.Material?
	): Part
		return part(car, shape, size, cf * at, color, m)
	end
	local body: Part
	if kind == "saucer" then
		body =
			p(C, Vector3.new(1.1, 9.4, 9.4), CFrame.new(0, 1.9, 0) * up, rgb(206, 214, 232), METAL)
		p(C, Vector3.new(0.5, 7, 7), CFrame.new(0, 2.6, 0) * up, rgb(120, 104, 230))
		p(C, Vector3.new(0.5, 6, 6), CFrame.new(0, 1.2, 0) * up, rgb(110, 240, 220), NEON)
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			p(
				R,
				Vector3.one * 0.7,
				CFrame.new(math.cos(a) * 4.5, 1.95, math.sin(a) * 4.5),
				Color3.fromHSV(i / 12, 0.65, 1),
				NEON
			)
		end
		p(B, Vector3.new(2.6, 2.4, 0.5), CFrame.new(0, 3.9, -1.5), INK)
		car:SetAttribute("SeatAt", Vector3.new(0, 2.9, 0))
	else
		local rocket = kind == "rocketkart"
		local main = if rocket then rgb(232, 60, 64) else rgb(255, 130, 178)
		local trim = if rocket then rgb(255, 206, 70) else rgb(120, 220, 255)
		body = p(B, Vector3.new(3.4, 0.7, 7.6), CFrame.new(0, 1.0, 0), main)
		p(B, Vector3.new(4.9, 0.6, 1.3), CFrame.new(0, 1.0, 3.7), trim)
		p(R, Vector3.new(2.4, 2.4, 2.4), CFrame.new(0, 1.5, 2.9), main)
		for _, s in { -1, 1 } do
			p(C, Vector3.new(4.4, 1.0, 1.0), CFrame.new(s * 2.0, 1.2, 0) * along, trim)
			p(R, Vector3.one * 1.0, CFrame.new(s * 2.0, 1.2, 2.2), trim)
			p(R, Vector3.one * 0.7, CFrame.new(s * 0.7, 1.9, 3.9), rgb(255, 250, 210), NEON)
			for _, z in { -2.6, 2.6 } do
				p(C, Vector3.new(1.1, 2.2, 2.2), CFrame.new(s * 2.5, 1.1, z), rgb(30, 31, 36))
				p(C, Vector3.new(1.16, 1.1, 1.1), CFrame.new(s * 2.5, 1.1, z), trim, NEON)
			end
		end
		p(
			B,
			Vector3.new(2.4, 2.2, 0.5),
			CFrame.new(0, 2.3, -1.8) * CFrame.Angles(math.rad(-10), 0, 0),
			INK
		)
		p(
			C,
			Vector3.new(0.2, 1.5, 1.5),
			CFrame.new(0, 2.5, 1.5) * CFrame.Angles(0, math.rad(90), math.rad(25)),
			INK
		)
		if rocket then
			for _, s in { -1, 1 } do
				p(
					C,
					Vector3.new(3, 1.3, 1.3),
					CFrame.new(s * 0.85, 2.1, -3.6) * along,
					PEARL,
					METAL
				)
				p(
					C,
					Vector3.new(0.3, 1.0, 1.0),
					CFrame.new(s * 0.85, 2.1, -5.2) * along,
					rgb(255, 150, 50),
					NEON
				)
			end
			p(B, Vector3.new(5, 0.2, 1.2), CFrame.new(0, 4.0, -4.2), trim)
			for _, s in { -1, 1 } do
				p(B, Vector3.new(0.2, 1.8, 0.8), CFrame.new(s * 2.1, 3.1, -4.2), INK)
			end
		else
			for i = 0, 4 do
				p(
					R,
					Vector3.one * (1.5 - i * 0.12),
					CFrame.new((i - 2) * 0.75, 2.2 + (i % 2) * 0.7, -3.4),
					Color3.fromHSV(i / 5, 0.5, 1),
					NEON
				).Transparency =
					0.35
			end
		end
		car:SetAttribute("SeatAt", Vector3.new(0, 1.5, -0.3))
	end
	body:SetAttribute("Role", "ParkedCarMesh")
	car.PrimaryPart = body
	-- 원통 몸체는 돌아가 있으므로 앞(+Z)을 따로 맞춘다
	body.PivotOffset = body.CFrame:ToObjectSpace(CFrame.new(body.Position) * cf.Rotation)
	car.Parent = folder
	DriveService.addCar(body)
end

local function target(folder: Folder, cf: CFrame, hue: number)
	local flat = CFrame.Angles(0, math.rad(90), 0)
	part(folder, Enum.PartType.Block, Vector3.new(0.5, 5, 0.5), cf * CFrame.new(0, 2.5, 0.4), INK)
	for i, d in { 6.4, 4.8, 3.2, 1.6 } do
		local face = part(
			folder,
			Enum.PartType.Cylinder,
			Vector3.new(0.3 + i * 0.06, d, d),
			cf * CFrame.new(0, 6, 0) * flat,
			if i % 2 == 0 then PEARL else Color3.fromHSV(hue, 0.65, 1),
			nil,
			i == 1
		)
		face.CanCollide = false
	end
end

-- 옷장 마네킹: 등급마다 한 벌을 입고 천천히 돈다. F 를 누르면 그 등급의 옷장이 열린다.
local SHOWN =
	{ "별밤 잠옷", "꿀벌 비행단", "숲의 수호자", "황금 봉황", "은하수 황제" }
local function mannequin(
	folder: Folder,
	rig: Model,
	grade: number,
	cf: CFrame,
	onOpen: (Player, number) -> ()
)
	local id = 0
	for i, o in Outfits.LIST do
		if o.name == SHOWN[grade] then
			id = i
		end
	end
	local color = Weapons.LIST[grade].color
	local up = CFrame.Angles(0, 0, math.rad(90))
	local C = Enum.PartType.Cylinder
	part(folder, C, Vector3.new(0.8, 7, 7), cf * CFrame.new(0, 0.4, 0) * up, PEARL, nil, true)
	part(folder, C, Vector3.new(0.16, 7.3, 7.3), cf * CFrame.new(0, 0.7, 0) * up, color, NEON)
	local doll = rig:Clone()
	doll.Name = "Mannequin_" .. grade
	doll:PivotTo(cf * CFrame.new(0, 3.85, 0))
	doll.Parent = folder
	OutfitModel.wear(doll, id)
	local root = doll:FindFirstChild("HumanoidRootPart") :: BasePart
	CollectionService:AddTag(root, "NightShow")

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromScale(9, 2.6)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 6 + grade * 0.3, 0)
	tag.MaxDistance = 200
	tag.LightInfluence = 0
	label(tag, Weapons.LIST[grade].grade .. " 외형", 36, color, 0, 0.45)
	label(tag, SHOWN[grade], 40, rgb(255, 255, 255), 0.46, 0.5)
	tag.Parent = root
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = Weapons.LIST[grade].grade .. " 외형"
	prompt.ActionText = "옷장 열기"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		onOpen(player, grade)
	end)
end

local function wardrobe(folder: Folder, onOpen: (Player, number) -> ())
	local looks = Instance.new("HumanoidDescription")
	local skin = rgb(234, 192, 160)
	looks.HeadColor, looks.TorsoColor = skin, skin
	looks.LeftArmColor, looks.RightArmColor = skin, skin
	looks.LeftLegColor, looks.RightLegColor = skin, skin
	local rig = Players:CreateHumanoidModelFromDescription(looks, Enum.HumanoidRigType.R15)
	local hum = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanTouch = false
			p.Anchored = p.Name == "HumanoidRootPart"
		end
	end
	for grade = 1, 5 do
		mannequin(folder, rig, grade, ground(-13, (grade - 3) * 4.6, Vector3.new(1, 0, 0)), onOpen)
	end
	rig:Destroy()
end

-- 순위판: 마네킹 뒤쪽 높은 판
local function ranking(folder: Folder)
	local cf = ground(-24, 0, Vector3.new(1, 0, 0)) * CFrame.new(0, 23, 0)
	local B = Enum.PartType.Block
	local board = part(folder, B, Vector3.new(26, 17, 0.6), cf, rgb(30, 32, 52))
	part(
		folder,
		B,
		Vector3.new(26.8, 17.8, 0.4),
		cf * CFrame.new(0, 0, 0.2),
		rgb(255, 214, 100),
		NEON
	)
	for _, s in { -1, 1 } do
		local leg = cf * CFrame.new(s * 12.4, -13.6, 0.4)
		part(folder, B, Vector3.new(0.8, 19, 0.8), leg, PEARL, nil, true)
	end
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(1040, 680)
	face.LightInfluence = 0
	face.MaxDistance = 400
	face.Parent = board
	RankService.start(function(rows, all)
		face:ClearAllChildren()
		label(
			face,
			if all then "방울 점수 순위" else "방울 점수 순위 (지금 이 서버)",
			70,
			rgb(255, 226, 120),
			0.03,
			0.12
		)
		for i = 1, math.min(#rows, RankService.ROWS) do
			local r = rows[i]
			label(
				face,
				string.format("%d위  %s  %d점", i, r.name, r.points)
					.. (if r.level then "  레벨 " .. r.level else ""),
				46,
				if i <= 3 then Color3.fromHSV(0.12, 0.7 - i * 0.18, 1) else rgb(226, 232, 244),
				0.17 + (i - 1) * 0.08,
				0.075
			)
		end
	end)
end

local function comma(n: number): string
	local s = tostring(n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return if out:sub(1, 1) == "," then out:sub(2) else out
end

function FieldKit.start(
	onPick: (Player, number) -> (),
	onOpen: (Player, number) -> (),
	onTravel: (Player, number) -> ()
)
	local folder = Instance.new("Folder")
	folder.Name = "NightField"
	for id = 1, 5 do
		local a = math.rad((id - 3) * 27)
		local x, z = math.cos(a) * 17, math.sin(a) * 17
		stand(folder, id, ground(x, z, Vector3.new(-x, 0, -z)), onPick)
	end
	-- 별 무기: 북쪽 울타리 앞에 한 줄로
	for id = 6, #Weapons.LIST do
		stand(folder, id, ground((id - 8) * 7, -26, Vector3.new(0, 0, 1)), onPick)
	end
	-- 다른 맵으로 가는 문: 남쪽에 한 줄로
	for id = 2, #Maps.LIST do
		local map = Maps.LIST[id]
		Gate.build(
			folder,
			ground((id - 3.5) * 9, 26, Vector3.new(0, 0, -1)),
			map.color,
			map.name,
			string.format("%s · %s점부터", map.rank, comma(map.need)),
			map.note,
			"밤에 떠나기",
			function(player)
				onTravel(player, id)
			end
		)
	end
	local spots = {
		{ "bubblekart", -6, 20 },
		{ "rocketkart", 1, 20 },
		{ "saucer", 8, 20 },
		{ "bubblekart", -6, -20 },
		{ "rocketkart", 1, -20 },
		{ "saucer", 8, -20 },
	}
	for _, s in spots do
		local x, z = s[2] :: number, s[3] :: number
		-- 앞(+Z)이 정문 쪽(+X)을 보게 돌린다
		ride(folder, s[1] :: string, ground(x, z, Vector3.new(-1, 0, 0)))
	end
	for i = 0, 4 do
		target(folder, ground(33, (i - 2) * 6, Vector3.new(-1, 0, 0)), i / 5)
	end
	-- 안내판
	local cf = ground(24, 0, Vector3.new(-1, 0, 0)) * CFrame.new(0, 13, 0)
	local board = part(folder, Enum.PartType.Block, Vector3.new(34, 7, 0.6), cf, rgb(30, 32, 52))
	part(
		folder,
		Enum.PartType.Block,
		Vector3.new(34.8, 7.8, 0.4),
		cf * CFrame.new(0, 0, 0.2),
		rgb(255, 130, 178),
		NEON
	)
	for _, s in { -1, 1 } do
		part(
			folder,
			Enum.PartType.Block,
			Vector3.new(0.8, 14, 0.8),
			cf * CFrame.new(s * 16.4, -6.4, 0.4),
			PEARL,
			nil,
			true
		)
	end
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize = Vector2.new(1360, 280)
	face.LightInfluence = 0
	face.MaxDistance = 600
	label(face, "방울의 밤 대기실", 130, rgb(255, 226, 120), 0.05, 0.5)
	label(
		face,
		"무기와 외형을 고르고, 탈것에 올라 정문으로 나가세요 · 이 안은 안전합니다",
		60,
		rgb(230, 236, 250),
		0.6,
		0.28
	)
	face.Parent = board
	folder.Parent = workspace
	ranking(folder)
	-- 마네킹의 몸은 Roblox 에서 불러오므로 기다리는 동안 다른 준비를 막지 않는다
	task.spawn(function()
		local ok, err = pcall(wardrobe, folder, onOpen)
		if not ok then
			warn("[ro] wardrobe failed:", err)
		end
	end)
end

return FieldKit
