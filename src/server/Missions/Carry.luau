--!strict
-- 미션 중 손에 드는 물건. 캐릭터 몸통 앞에 용접하고, 내려놓으면 잠시 그 자리에 남는다.

local Debris = game:GetService("Debris")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Carry = {}

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB
local WHITE = rgb(244, 244, 240)

-- {크기, 자리, 색, 원통?} 단위 m, 원점 = 물건 바닥 가운데, 앞 = -Z
type Piece = { any }
local ITEMS: { [string]: { Piece } } = {
	box = {
		{ V(0.5, 0.34, 0.38), V(0, 0.17, 0), rgb(190, 150, 102) },
		{ V(0.06, 0.005, 0.38), V(0, 0.343, 0), rgb(222, 200, 160) },
		{ V(0.24, 0.1, 0.005), V(0, 0.18, -0.192), rgb(42, 92, 168) },
	},
	tray = {
		{ V(0.5, 0.02, 0.36), V(0, 0.01, 0), rgb(110, 58, 40) },
		{ V(0.09, 0.22, 0.22), V(-0.1, 0.065, 0), rgb(52, 42, 38), true },
		{ V(0.01, 0.19, 0.19), V(-0.1, 0.112, 0), rgb(196, 62, 32), true },
		{ V(0.06, 0.12, 0.12), V(0.12, 0.05, 0.05), WHITE, true },
		{ V(0.02, 0.1, 0.1), V(0.12, 0.085, 0.05), rgb(250, 249, 244), true },
		{ V(0.02, 0.1, 0.1), V(0.13, 0.03, -0.1), rgb(88, 130, 60), true },
	},
	dishes = {
		{ V(0.5, 0.02, 0.36), V(0, 0.01, 0), rgb(110, 58, 40) },
		{ V(0.14, 0.2, 0.2), V(-0.1, 0.09, 0), WHITE, true },
		{ V(0.09, 0.14, 0.14), V(0.12, 0.065, 0), rgb(196, 200, 204), true },
	},
	cup = {
		{ V(0.24, 0.015, 0.24), V(0, 0.008, 0), rgb(60, 62, 66) },
		{ V(0.13, 0.085, 0.085), V(0, 0.08, 0), WHITE, true },
		{ V(0.05, 0.09, 0.09), V(0, 0.08, 0), rgb(150, 108, 70), true },
		{ V(0.012, 0.09, 0.09), V(0, 0.15, 0), rgb(50, 40, 36), true },
	},
	bag = {
		{ V(0.32, 0.34, 0.2), V(0, 0.17, 0), rgb(214, 178, 128) },
		{ V(0.16, 0.1, 0.005), V(0, 0.18, -0.102), WHITE },
		{ V(0.14, 0.012, 0.012), V(0, 0.4, 0), rgb(120, 86, 56) },
	},
	papers = {
		{ V(0.24, 0.02, 0.32), V(0, 0.01, 0), rgb(222, 190, 120) },
		{ V(0.21, 0.012, 0.29), V(0, 0.026, 0), WHITE },
	},
	laundry = {
		{ V(0.44, 0.08, 0.34), V(0, 0.04, 0), rgb(120, 160, 196) },
		{ V(0.42, 0.07, 0.32), V(0, 0.115, 0), WHITE },
		{ V(0.4, 0.06, 0.32), V(0, 0.18, 0), rgb(224, 186, 170) },
	},
	tyre = {
		{ V(0.2, 0.62, 0.62), V(0, 0.31, 0), rgb(28, 28, 30), true },
		{ V(0.205, 0.38, 0.38), V(0, 0.31, 0), rgb(180, 184, 188), true },
	},
	wrench = {
		{ V(0.03, 0.03, 0.42), V(0, 0.02, 0), rgb(196, 200, 204) },
		{ V(0.09, 0.04, 0.08), V(0, 0.02, -0.22), rgb(196, 200, 204) },
	},
}

local function build(key: string, at: CFrame, weldTo: BasePart?): Model?
	local def = ITEMS[key]
	if not def then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "MissionItem"
	for _, piece in def do
		local p = Instance.new("Part")
		p.Size = piece[1] * SPM
		p.Color = piece[3]
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.Anchored = weldTo == nil
		local lift = CFrame.identity
		if piece[4] then
			p.Shape = Enum.PartType.Cylinder
			-- 누운 바퀴는 축을 그대로, 그릇·컵은 세운다
			if key ~= "tyre" then
				lift = CFrame.Angles(0, 0, math.pi / 2)
			end
		end
		p.CFrame = at * CFrame.new(piece[2] * SPM) * lift
		p.Parent = model
		if weldTo then
			local w = Instance.new("WeldConstraint")
			w.Part0 = weldTo
			w.Part1 = p
			w.Parent = p
		end
	end
	return model
end

function Carry.clear(character: Model?)
	if character then
		for _, c in character:GetChildren() do
			if c.Name == "MissionItem" then
				c:Destroy()
			end
		end
	end
end

function Carry.hold(character: Model, key: string)
	Carry.clear(character)
	local torso = character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("HumanoidRootPart")
	if torso and torso:IsA("BasePart") then
		local at = torso.CFrame * CFrame.new(0, -0.35 * SPM, -0.5 * SPM)
		local model = build(key, at, torso)
		if model then
			model:SetAttribute("Item", key)
			model.Parent = character
		end
	end
end

-- 들고 있던 것을 그 자리에 잠시 남긴다
function Carry.drop(character: Model, at: CFrame, parent: Instance)
	local held = character:FindFirstChild("MissionItem")
	local key = held and held:GetAttribute("Item")
	Carry.clear(character)
	if type(key) == "string" then
		local model = build(key, at, nil)
		if model then
			model.Parent = parent
			Debris:AddItem(model, 25)
		end
	end
end

return Carry
