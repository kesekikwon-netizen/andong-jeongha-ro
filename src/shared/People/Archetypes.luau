--!strict
-- 한국 동네 보행자 표준 R15 리그 빌더 (초등학생 · 학부모/주민 · 어르신 · 상인).
-- 실존 인물 초상·얼굴·상표 없음.
-- 표준 R15 15파트 Motor6D 계층 + Humanoid + Animator 구조로 Animation Graph 및 R15 애니메이션과
-- 100% 호환되며, HumanoidRootPart 고정 + 물리 상태 머신 비활성화로 56명 풀에서 저비용으로 구동한다.

local Config = require(script.Parent.Parent.Config)
local PeopleModels = require(script.Parent.PeopleModels)

local Archetypes = {}

local SPM = Config.StudsPerMeter

export type Role = "pupil" | "parent" | "elder" | "shopkeeper"

export type Rig = {
	model: Model,
	rootPart: BasePart,
	humanoid: Humanoid,
	animator: Animator,
	role: Role,
	heightM: number,
	heightScale: number,
	hipHeightStuds: number,
	rootOffsetStuds: number,
	shadowParts: { BasePart },
	instanceCount: number,
	partCount: number,
}

-- 기준 신장(1.68 m) 기준 R15 파트 치수·중심 위치(미터, 바닥 접지 Y = 0, 정면 = -Z).
-- LeftFoot/RightFoot 바닥 = 0.0425 - 0.085 / 2 = 0.000 m (정확 접지).
local BASE_HEIGHT_M = 1.68
local ROOT_POS_M = Vector3.new(0, 0.960, 0)
local ROOT_SIZE_M = Vector3.new(0.36, 0.34, 0.20)
local HIP_HEIGHT_M = ROOT_POS_M.Y - ROOT_SIZE_M.Y * 0.5 -- 0.790 m

type PartSpec = {
	name: string,
	sizeM: Vector3,
	posM: Vector3,
	colorSlot: "skin" | "top" | "sleeve" | "lowerTorso" | "pants" | "shoes",
	material: Enum.Material,
	shadowCandidate: boolean,
}

type JointSpec = {
	name: string,
	part0: string,
	part1: string,
	posM: Vector3,
}

local R15_PARTS: { PartSpec } = {
	{
		name = "LowerTorso",
		sizeM = Vector3.new(0.34, 0.170, 0.20),
		posM = Vector3.new(0, 0.875, 0),
		colorSlot = "lowerTorso",
		material = Enum.Material.Fabric,
		shadowCandidate = true,
	},
	{
		name = "UpperTorso",
		sizeM = Vector3.new(0.38, 0.430, 0.21),
		posM = Vector3.new(0, 1.165, 0),
		colorSlot = "top",
		material = Enum.Material.Fabric,
		shadowCandidate = true,
	},
	{
		name = "Head",
		sizeM = Vector3.new(0.205, 0.240, 0.215),
		posM = Vector3.new(0, 1.510, 0),
		colorSlot = "skin",
		material = Enum.Material.SmoothPlastic,
		shadowCandidate = true,
	},
	{
		name = "LeftUpperArm",
		sizeM = Vector3.new(0.105, 0.260, 0.115),
		posM = Vector3.new(-0.245, 1.235, 0),
		colorSlot = "sleeve",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "LeftLowerArm",
		sizeM = Vector3.new(0.095, 0.230, 0.100),
		posM = Vector3.new(-0.245, 1.000, 0),
		colorSlot = "sleeve",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "LeftHand",
		sizeM = Vector3.new(0.085, 0.110, 0.090),
		posM = Vector3.new(-0.245, 0.840, 0),
		colorSlot = "skin",
		material = Enum.Material.SmoothPlastic,
		shadowCandidate = false,
	},
	{
		name = "RightUpperArm",
		sizeM = Vector3.new(0.105, 0.260, 0.115),
		posM = Vector3.new(0.245, 1.235, 0),
		colorSlot = "sleeve",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "RightLowerArm",
		sizeM = Vector3.new(0.095, 0.230, 0.100),
		posM = Vector3.new(0.245, 1.000, 0),
		colorSlot = "sleeve",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "RightHand",
		sizeM = Vector3.new(0.085, 0.110, 0.090),
		posM = Vector3.new(0.245, 0.840, 0),
		colorSlot = "skin",
		material = Enum.Material.SmoothPlastic,
		shadowCandidate = false,
	},
	{
		name = "LeftUpperLeg",
		sizeM = Vector3.new(0.145, 0.370, 0.155),
		posM = Vector3.new(-0.095, 0.635, 0),
		colorSlot = "pants",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "LeftLowerLeg",
		sizeM = Vector3.new(0.125, 0.365, 0.135),
		posM = Vector3.new(-0.095, 0.2675, 0),
		colorSlot = "pants",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "LeftFoot",
		sizeM = Vector3.new(0.115, 0.085, 0.230),
		posM = Vector3.new(-0.095, 0.0425, -0.035),
		colorSlot = "shoes",
		material = Enum.Material.SmoothPlastic,
		shadowCandidate = false,
	},
	{
		name = "RightUpperLeg",
		sizeM = Vector3.new(0.145, 0.370, 0.155),
		posM = Vector3.new(0.095, 0.635, 0),
		colorSlot = "pants",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "RightLowerLeg",
		sizeM = Vector3.new(0.125, 0.365, 0.135),
		posM = Vector3.new(0.095, 0.2675, 0),
		colorSlot = "pants",
		material = Enum.Material.Fabric,
		shadowCandidate = false,
	},
	{
		name = "RightFoot",
		sizeM = Vector3.new(0.115, 0.085, 0.230),
		posM = Vector3.new(0.095, 0.0425, -0.035),
		colorSlot = "shoes",
		material = Enum.Material.SmoothPlastic,
		shadowCandidate = false,
	},
}

-- 표준 R15 Motor6D 15개 관절 계층 (HumanoidRigDescription:GetR15JointNames 순서).
local R15_JOINTS: { JointSpec } = {
	{
		name = "Root",
		part0 = "HumanoidRootPart",
		part1 = "LowerTorso",
		posM = Vector3.new(0, 0.875, 0),
	},
	{ name = "Waist", part0 = "LowerTorso", part1 = "UpperTorso", posM = Vector3.new(0, 0.955, 0) },
	{ name = "Neck", part0 = "UpperTorso", part1 = "Head", posM = Vector3.new(0, 1.385, 0) },
	{
		name = "LeftShoulder",
		part0 = "UpperTorso",
		part1 = "LeftUpperArm",
		posM = Vector3.new(-0.245, 1.335, 0),
	},
	{
		name = "LeftElbow",
		part0 = "LeftUpperArm",
		part1 = "LeftLowerArm",
		posM = Vector3.new(-0.245, 1.110, 0),
	},
	{
		name = "LeftWrist",
		part0 = "LeftLowerArm",
		part1 = "LeftHand",
		posM = Vector3.new(-0.245, 0.890, 0),
	},
	{
		name = "RightShoulder",
		part0 = "UpperTorso",
		part1 = "RightUpperArm",
		posM = Vector3.new(0.245, 1.335, 0),
	},
	{
		name = "RightElbow",
		part0 = "RightUpperArm",
		part1 = "RightLowerArm",
		posM = Vector3.new(0.245, 1.110, 0),
	},
	{
		name = "RightWrist",
		part0 = "RightLowerArm",
		part1 = "RightHand",
		posM = Vector3.new(0.245, 0.890, 0),
	},
	{
		name = "LeftHip",
		part0 = "LowerTorso",
		part1 = "LeftUpperLeg",
		posM = Vector3.new(-0.095, 0.810, 0),
	},
	{
		name = "LeftKnee",
		part0 = "LeftUpperLeg",
		part1 = "LeftLowerLeg",
		posM = Vector3.new(-0.095, 0.450, 0),
	},
	{
		name = "LeftAnkle",
		part0 = "LeftLowerLeg",
		part1 = "LeftFoot",
		posM = Vector3.new(-0.095, 0.085, 0),
	},
	{
		name = "RightHip",
		part0 = "LowerTorso",
		part1 = "RightUpperLeg",
		posM = Vector3.new(0.095, 0.810, 0),
	},
	{
		name = "RightKnee",
		part0 = "RightUpperLeg",
		part1 = "RightLowerLeg",
		posM = Vector3.new(0.095, 0.450, 0),
	},
	{
		name = "RightAnkle",
		part0 = "RightLowerLeg",
		part1 = "RightFoot",
		posM = Vector3.new(0.095, 0.085, 0),
	},
}

local DISABLED_HUMANOID_STATES: { Enum.HumanoidStateType } = {
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Jumping,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Freefall,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.Landed,
	Enum.HumanoidStateType.Running,
	Enum.HumanoidStateType.RunningNoPhysics,
	Enum.HumanoidStateType.StrafingNoPhysics,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Dead,
	Enum.HumanoidStateType.Physics,
}

local SKIN_TONES: { Color3 } = {
	Color3.fromRGB(224, 192, 166),
	Color3.fromRGB(216, 182, 154),
	Color3.fromRGB(230, 198, 174),
}
local HAIR_TONES: { Color3 } = {
	Color3.fromRGB(28, 26, 26),
	Color3.fromRGB(44, 36, 32),
	Color3.fromRGB(34, 30, 28),
}
local ELDER_HAIR_TONES: { Color3 } = {
	Color3.fromRGB(168, 170, 174), -- 은빛 회색
	Color3.fromRGB(132, 134, 138), -- 짙은 회색
	Color3.fromRGB(192, 192, 196), -- 백발
	Color3.fromRGB(104, 102, 104), -- 반백
}
local PUPIL_TOPS: { Color3 } = {
	Color3.fromRGB(58, 86, 134),
	Color3.fromRGB(218, 174, 62),
	Color3.fromRGB(168, 72, 68),
	Color3.fromRGB(78, 118, 88),
	Color3.fromRGB(216, 214, 206),
	Color3.fromRGB(88, 76, 124),
}
local PUPIL_BAGS: { Color3 } = {
	Color3.fromRGB(42, 62, 108),
	Color3.fromRGB(184, 58, 66),
	Color3.fromRGB(52, 54, 60),
	Color3.fromRGB(216, 168, 52),
	Color3.fromRGB(72, 112, 92),
}
local PARENT_TOPS: { Color3 } = {
	Color3.fromRGB(192, 176, 152), -- 베이지 트렌치/가디건
	Color3.fromRGB(52, 56, 64), -- 차콜 자켓
	Color3.fromRGB(224, 222, 216), -- 아이보리 니트
	Color3.fromRGB(76, 90, 78), -- 카키 아우터
	Color3.fromRGB(62, 76, 104), -- 네이비 코트
	Color3.fromRGB(142, 112, 98), -- 브라운 가디건
}
local ELDER_VESTS: { Color3 } = {
	Color3.fromRGB(122, 114, 102), -- 웜 토프 조끼/점퍼
	Color3.fromRGB(82, 88, 96), -- 슬레이트 그레이 점퍼
	Color3.fromRGB(112, 74, 82), -- 차분한 버건디 가디건
	Color3.fromRGB(84, 92, 74), -- 짙은 올리브 조끼
	Color3.fromRGB(68, 78, 98), -- 바랜 네이비 점퍼
	Color3.fromRGB(164, 154, 138), -- 오트밀 니트 조끼
}
local ELDER_SLEEVES: { Color3 } = {
	Color3.fromRGB(194, 188, 178),
	Color3.fromRGB(154, 156, 160),
	Color3.fromRGB(178, 168, 158),
	Color3.fromRGB(136, 138, 132),
}
local SHOP_TOPS: { Color3 } = {
	Color3.fromRGB(214, 212, 206),
	Color3.fromRGB(178, 174, 166),
	Color3.fromRGB(92, 102, 116),
	Color3.fromRGB(154, 144, 132),
}
local APRON_COLORS: { Color3 } = {
	Color3.fromRGB(42, 72, 56), -- 짙은 녹색 앞치마
	Color3.fromRGB(44, 46, 52), -- 차콜 앞치마
	Color3.fromRGB(98, 62, 46), -- 브라운 앞치마
	Color3.fromRGB(46, 62, 92), -- 네이비 앞치마
}
local PANTS_COLORS: { Color3 } = {
	Color3.fromRGB(36, 40, 48),
	Color3.fromRGB(58, 72, 96),
	Color3.fromRGB(112, 104, 92),
	Color3.fromRGB(48, 48, 52),
}
local ELDER_PANTS_COLORS: { Color3 } = {
	Color3.fromRGB(56, 54, 52),
	Color3.fromRGB(78, 74, 68),
	Color3.fromRGB(48, 52, 60),
	Color3.fromRGB(96, 90, 82),
}
local SHOE_COLORS: { Color3 } = {
	Color3.fromRGB(228, 228, 224),
	Color3.fromRGB(36, 38, 42),
	Color3.fromRGB(74, 66, 60),
}
local ELDER_SHOE_COLORS: { Color3 } = {
	Color3.fromRGB(46, 44, 44),
	Color3.fromRGB(76, 64, 56),
	Color3.fromRGB(66, 68, 72),
}
local TOTE_COLORS: { Color3 } = {
	Color3.fromRGB(164, 146, 122),
	Color3.fromRGB(66, 74, 88),
	Color3.fromRGB(122, 106, 92),
	Color3.fromRGB(196, 188, 172),
}

local function pick<T>(list: { T }, seed: number): T
	return list[math.abs(seed) % #list + 1]
end

local function configurePartCommon(p: Part)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

local function makeLimbPart(
	parent: Instance,
	name: string,
	sizeStuds: Vector3,
	posStuds: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = false
	p.Massless = true
	configurePartCommon(p)
	p.Size = sizeStuds
	p.CFrame = CFrame.new(posStuds)
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local function attachWeldedProp(
	model: Instance,
	attachTo: BasePart,
	attachPosStuds: Vector3,
	name: string,
	sizeStuds: Vector3,
	localOffsetStuds: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	local prop =
		makeLimbPart(model, name, sizeStuds, attachPosStuds + localOffsetStuds, color, material)
	local weld = Instance.new("WeldConstraint")
	weld.Name = name .. "Weld"
	weld.Part0 = attachTo
	weld.Part1 = prop
	weld.Parent = prop
	return prop
end

local function disableHumanoidPhysics(humanoid: Humanoid)
	pcall(function()
		(humanoid :: any).EvaluateStateMachine = false
	end)
	for _, stateType in DISABLED_HUMANOID_STATES do
		pcall(function()
			humanoid:SetStateEnabled(stateType, false)
		end)
	end
end

local function setupHumanoid(humanoid: Humanoid)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.NameDisplayDistance = 0
	humanoid.WalkSpeed = 0
	humanoid.AutoRotate = false
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	disableHumanoidPhysics(humanoid)
end

-- PeopleModels 본보기를 복제해 키를 맞춘 보행자. 본보기가 없으면 nil(아래 조립식으로 대신한다).
local function buildFromModel(parent: Instance, role: Role, seed: number): Rig?
	local source = PeopleModels.pick(role, seed)
	if not source then
		return nil
	end
	local model = source:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if
		not humanoid
		or not (root and root:IsA("BasePart"))
		or not (head and head:IsA("BasePart"))
	then
		model:Destroy()
		return nil
	end
	model.Name = "Ped_" .. role
	model:SetAttribute("Role", "Pedestrian")
	model:SetAttribute("pedRole", role)

	-- 몸 종류마다 다리 길이가 달라 HipHeight 만으로는 발이 뜬다. 서 있는 자세의 실제 발바닥을 잰다.
	local soleY = math.huge
	for _, name in { "LeftFoot", "RightFoot" } do
		local foot = model:FindFirstChild(name)
		if foot and foot:IsA("BasePart") then
			soleY = math.min(soleY, foot.Position.Y - foot.Size.Y * 0.5)
		end
	end
	if soleY == math.huge then
		model:Destroy()
		return nil
	end
	local heightM = (source:GetAttribute("heightM") :: number)
		* (1 + ((math.abs(seed) % 9) - 4) * 0.008)
	local scale = heightM * SPM / (head.Position.Y + head.Size.Y * 0.5 - soleY)
	local rootOffsetStuds = (root.Position.Y - soleY) * scale
	local hipHeightStuds = rootOffsetStuds - root.Size.Y * 0.5 * scale
	model:ScaleTo(model:GetScale() * scale)
	humanoid.HipHeight = hipHeightStuds

	local shadowParts: { BasePart } = {}
	local partCount = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			partCount += 1
			d.Anchored = d == root
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = false
			d.Massless = true
			if d.Name == "UpperTorso" or d.Name == "Head" or string.find(d.Name, "UpperLeg") then
				table.insert(shadowParts, d)
			end
		end
	end
	setupHumanoid(humanoid)

	local torso = model:FindFirstChild("UpperTorso")
	if role == "pupil" and torso and torso:IsA("BasePart") then
		attachWeldedProp(
			model,
			torso,
			torso.Position,
			"Backpack",
			Vector3.new(torso.Size.X * 0.62, torso.Size.Y * 0.8, torso.Size.Z * 0.42),
			Vector3.new(0, 0, torso.Size.Z * 0.72),
			pick(PUPIL_BAGS, seed // 11),
			Enum.Material.Fabric
		)
		partCount += 1
	end

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	model.PrimaryPart = root
	model.Parent = parent
	return {
		model = model,
		rootPart = root,
		humanoid = humanoid,
		animator = animator,
		role = role,
		heightM = heightM,
		heightScale = heightM / BASE_HEIGHT_M,
		hipHeightStuds = hipHeightStuds,
		rootOffsetStuds = rootOffsetStuds,
		shadowParts = shadowParts,
		instanceCount = #model:GetDescendants() + 1,
		partCount = partCount,
	}
end

-- 표준 R15 보행자 1명 생성 (앞 = -Z, 바닥 접지 Y = 0).
function Archetypes.build(parent: Instance, role: Role, seed: number): Rig
	local real = buildFromModel(parent, role, seed)
	if real then
		return real
	end

	local model = Instance.new("Model")
	model.Name = "Ped_" .. role
	model:SetAttribute("Role", "Pedestrian")
	model:SetAttribute("pedRole", role)

	-- 역할별 신장 스케일: 초등학생 ~1.34m, 어르신 ~1.62m, 상인 ~1.67m, 학부모/주민 ~1.68m
	local jitter = ((math.abs(seed) % 11) - 5) * 0.006
	local baseScale = if role == "pupil"
		then 0.798
		elseif role == "elder" then 0.964
		elseif role == "shopkeeper" then 0.994
		else 1.000
	local heightScale = baseScale + jitter
	local heightM = BASE_HEIGHT_M * heightScale
	local unitScale = heightScale * SPM

	local skin = pick(SKIN_TONES, seed)
	local hair = if role == "elder"
		then pick(ELDER_HAIR_TONES, seed // 3)
		else pick(HAIR_TONES, seed // 3)
	local pants = if role == "elder"
		then pick(ELDER_PANTS_COLORS, seed // 7)
		else pick(PANTS_COLORS, seed // 7)
	local shoes = if role == "elder"
		then pick(ELDER_SHOE_COLORS, seed // 13)
		else pick(SHOE_COLORS, seed // 13)
	local top = if role == "pupil"
		then pick(PUPIL_TOPS, seed // 5)
		elseif role == "elder" then pick(ELDER_VESTS, seed // 5)
		elseif role == "parent" then pick(PARENT_TOPS, seed // 5)
		else pick(SHOP_TOPS, seed // 5)
	-- 어르신은 조끼/레이어드 느낌이 나도록 50% 확률로 소매 톤을 분리한다.
	local sleeve = if role == "elder" and seed % 2 == 0
		then pick(ELDER_SLEEVES, seed // 11)
		else top
	local lowerTorsoColor = if role == "parent" then top else pants

	local palette: { [string]: Color3 } = {
		skin = skin,
		top = top,
		sleeve = sleeve,
		lowerTorso = lowerTorsoColor,
		pants = pants,
		shoes = shoes,
	}

	local instanceCount = 1 -- Model
	local partCount = 0

	-- 1. HumanoidRootPart (Anchored = true, PrimaryPart)
	local rootPosStuds = ROOT_POS_M * unitScale
	local rootSizeStuds = ROOT_SIZE_M * unitScale
	local rootPart = Instance.new("Part")
	rootPart.Name = "HumanoidRootPart"
	rootPart.Anchored = true
	rootPart.Transparency = 1
	configurePartCommon(rootPart)
	rootPart.Size = rootSizeStuds
	rootPart.CFrame = CFrame.new(rootPosStuds)
	rootPart.Parent = model
	model.PrimaryPart = rootPart
	instanceCount += 1
	partCount += 1

	-- 2. 표준 R15 15개 신체 파트 생성
	local partsByName: { [string]: Part } = {
		HumanoidRootPart = rootPart,
	}
	local posStudsByName: { [string]: Vector3 } = {
		HumanoidRootPart = rootPosStuds,
	}
	local shadowParts: { BasePart } = {}

	for _, spec in R15_PARTS do
		local posStuds = spec.posM * unitScale
		local part = makeLimbPart(
			model,
			spec.name,
			spec.sizeM * unitScale,
			posStuds,
			palette[spec.colorSlot],
			spec.material
		)
		partsByName[spec.name] = part
		posStudsByName[spec.name] = posStuds
		instanceCount += 1
		partCount += 1
		if spec.shadowCandidate then
			table.insert(shadowParts, part)
		end
	end

	-- 둥근 두상 실루엣(Head SpecialMesh)
	local headPart = partsByName.Head
	local headMesh = Instance.new("SpecialMesh")
	headMesh.MeshType = Enum.MeshType.Head
	headMesh.Scale = Vector3.new(1.06, 1.02, 1.06)
	headMesh.Parent = headPart
	instanceCount += 1

	-- 3. 표준 R15 Motor6D 15개 관절 배선 (C0/C1 항등 회전, 정확한 해부학 피벗)
	for _, jSpec in R15_JOINTS do
		local p0 = partsByName[jSpec.part0]
		local p1 = partsByName[jSpec.part1]
		local p0Pos = posStudsByName[jSpec.part0]
		local p1Pos = posStudsByName[jSpec.part1]
		local jointPos = jSpec.posM * unitScale

		local motor = Instance.new("Motor6D")
		motor.Name = jSpec.name
		motor.Part0 = p0
		motor.Part1 = p1
		motor.C0 = CFrame.new(jointPos - p0Pos)
		motor.C1 = CFrame.new(jointPos - p1Pos)
		motor.Parent = p1
		instanceCount += 1
	end

	-- 4. 소품(WeldConstraint 로 Head / UpperTorso / RightHand 에 부착 -> Animator 와 자연 연동)
	local capColor = if role == "pupil" and seed % 4 == 0
		then Color3.fromRGB(234, 192, 48) -- 초등학생 노란 안전모자
		else hair
	attachWeldedProp(
		model,
		headPart,
		posStudsByName.Head,
		"HairCap",
		Vector3.new(0.222, 0.115, 0.232) * unitScale,
		Vector3.new(0, 0.088, 0.008) * unitScale,
		capColor,
		Enum.Material.SmoothPlastic
	)
	instanceCount += 2
	partCount += 1

	local upperTorso = partsByName.UpperTorso
	local rightHand = partsByName.RightHand
	if role == "pupil" then
		-- 초등학생 책가방(UpperTorso 등 +Z)
		attachWeldedProp(
			model,
			upperTorso,
			posStudsByName.UpperTorso,
			"Backpack",
			Vector3.new(0.28, 0.35, 0.14) * unitScale,
			Vector3.new(0, -0.02, 0.165) * unitScale,
			pick(PUPIL_BAGS, seed // 11),
			Enum.Material.Fabric
		)
		instanceCount += 2
		partCount += 1
	elseif role == "shopkeeper" then
		-- 상인 앞치마(UpperTorso 앞 -Z)
		attachWeldedProp(
			model,
			upperTorso,
			posStudsByName.UpperTorso,
			"Apron",
			Vector3.new(0.35, 0.52, 0.03) * unitScale,
			Vector3.new(0, -0.14, -0.118) * unitScale,
			pick(APRON_COLORS, seed // 11),
			Enum.Material.Fabric
		)
		instanceCount += 2
		partCount += 1
	elseif role == "parent" and seed % 2 == 0 then
		-- 학부모/주민 토트백(RightHand 부착)
		attachWeldedProp(
			model,
			rightHand,
			posStudsByName.RightHand,
			"ToteBag",
			Vector3.new(0.085, 0.27, 0.25) * unitScale,
			Vector3.new(0.055, -0.135, -0.01) * unitScale,
			pick(TOTE_COLORS, seed // 11),
			Enum.Material.Fabric
		)
		instanceCount += 2
		partCount += 1
	elseif role == "elder" and seed % 3 == 0 then
		-- 어르신 장바구니/손가방(RightHand 부착)
		attachWeldedProp(
			model,
			rightHand,
			posStudsByName.RightHand,
			"ToteBag",
			Vector3.new(0.08, 0.24, 0.22) * unitScale,
			Vector3.new(0.05, -0.12, -0.01) * unitScale,
			pick(TOTE_COLORS, seed // 17),
			Enum.Material.Fabric
		)
		instanceCount += 2
		partCount += 1
	end

	-- 5. Humanoid + Animator (물리 솔버 부하 차단, R15 Animator 전용)
	local hipHeightStuds = HIP_HEIGHT_M * unitScale
	local rootOffsetStuds = ROOT_POS_M.Y * unitScale

	local humanoid = Instance.new("Humanoid")
	humanoid.Name = "Humanoid"
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.NameDisplayDistance = 0
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.AutoRotate = false
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	humanoid.HipHeight = hipHeightStuds
	humanoid.Parent = model
	disableHumanoidPhysics(humanoid)
	instanceCount += 1

	local animator = Instance.new("Animator")
	animator.Name = "Animator"
	animator.Parent = humanoid
	instanceCount += 1

	model.Parent = parent

	return {
		model = model,
		rootPart = rootPart,
		humanoid = humanoid,
		animator = animator,
		role = role,
		heightM = heightM,
		heightScale = heightScale,
		hipHeightStuds = hipHeightStuds,
		rootOffsetStuds = rootOffsetStuds,
		shadowParts = shadowParts,
		instanceCount = instanceCount,
		partCount = partCount,
	}
end

return Archetypes
