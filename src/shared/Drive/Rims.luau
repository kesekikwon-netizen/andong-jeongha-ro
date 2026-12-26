--!strict
-- 도는 휠. 차 메시는 한 덩어리라 바퀴가 돌지 않으므로, 타이어 바깥 면에 휠 판을 덧대어 그것을 돌린다.
-- 치수는 메시에서 쟀다(2026-12-26): front/rear = 뒤끝을 0, 앞끝을 1 로 본 바퀴 중심 위치,
-- face = 차폭(미러 포함) 중 바퀴 바깥 면까지의 비율(중심에서).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Parent.Config)

local Rims = {}

local SPM = Config.StudsPerMeter
local NAME = "CarRim"
local RIM_R = 0.3 -- 원형 휠 반지름(m)

type RimSpec = {
	front: number,
	rear: number,
	faceFront: number,
	faceRear: number,
	tireR: number,
	rimR: number,
}

local SPECS: { [string]: RimSpec } = {
	sedan = {
		front = 0.825,
		rear = 0.19,
		faceFront = 0.447,
		faceRear = 0.448,
		tireR = 0.335,
		rimR = 0.262,
	},
	taxi = {
		front = 0.825,
		rear = 0.19,
		faceFront = 0.447,
		faceRear = 0.448,
		tireR = 0.335,
		rimR = 0.262,
	},
	suv = {
		front = 0.84,
		rear = 0.18,
		faceFront = 0.453,
		faceRear = 0.454,
		tireR = 0.375,
		rimR = 0.3,
	},
	compact = {
		front = 0.84,
		rear = 0.18,
		faceFront = 0.453,
		faceRear = 0.454,
		tireR = 0.335,
		rimR = 0.265,
	},
	compact_box = {
		front = 0.84,
		rear = 0.18,
		faceFront = 0.453,
		faceRear = 0.454,
		tireR = 0.379,
		rimR = 0.298,
	},
	crossover = {
		front = 0.84,
		rear = 0.18,
		faceFront = 0.453,
		faceRear = 0.454,
		tireR = 0.348,
		rimR = 0.278,
	},
	van = {
		front = 0.84,
		rear = 0.18,
		faceFront = 0.453,
		faceRear = 0.454,
		tireR = 0.428,
		rimR = 0.338,
	},
	shuttle = {
		front = 0.84,
		rear = 0.18,
		faceFront = 0.453,
		faceRear = 0.454,
		tireR = 0.455,
		rimR = 0.355,
	},
	porter = {
		front = 0.785,
		rear = 0.21,
		faceFront = 0.453,
		faceRear = 0.414,
		tireR = 0.3,
		rimR = 0.2,
	},
	cargo_box = {
		front = 0.785,
		rear = 0.21,
		faceFront = 0.453,
		faceRear = 0.414,
		tireR = 0.3,
		rimR = 0.2,
	},
}

function Rims.hasKind(kind: string): boolean
	return SPECS[kind] ~= nil
end

function Rims.tireRadius(kind: string): number?
	local s = SPECS[kind]
	return if s then s.tireR else nil
end

-- 휠 네 개의 자리(미터). 기준: 차 바닥 중심, 앞 = -Z, 회전축 = X.
function Rims.offsets(kind: string, meshSizeM: Vector3): { CFrame }
	local s = SPECS[kind]
	if not s then
		return {}
	end
	local out: { CFrame } = {}
	for _, side in { -1, 1 } do
		for _, w in { { s.front, s.faceFront }, { s.rear, s.faceRear } } do
			table.insert(
				out,
				CFrame.new(
					side * (w[2] * meshSizeM.X - 0.012),
					s.tireR,
					-(w[1] - 0.5) * meshSizeM.Z
				)
			)
		end
	end
	return out
end

-- 서버가 한 번 만들어 ReplicatedStorage 에 둔다(UnionAsync 는 서버에서만 된다).
function Rims.build()
	if ReplicatedStorage:FindFirstChild(NAME) then
		return
	end
	local dark, silver = Color3.fromRGB(30, 32, 35), Color3.fromRGB(186, 190, 196)
	local parts: { BasePart } = {}
	local function piece(size: Vector3, cf: CFrame, color: Color3, round: boolean)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Shape = if round then Enum.PartType.Cylinder else Enum.PartType.Block
		p.Size = size * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Color = color
		p.Parent = ReplicatedStorage
		table.insert(parts, p)
	end
	piece(Vector3.new(0.04, RIM_R * 2, RIM_R * 2), CFrame.identity, silver, true)
	piece(Vector3.new(0.05, RIM_R * 1.84, RIM_R * 1.84), CFrame.identity, dark, true)
	piece(Vector3.new(0.074, 0.13, 0.13), CFrame.identity, silver, true)
	for i = 0, 4 do
		local turn = CFrame.Angles(math.rad(72 * i), 0, 0)
		for _, lean in { -0.16, 0.16 } do
			piece(
				Vector3.new(0.066, RIM_R * 0.93, 0.034),
				turn * CFrame.Angles(lean, 0, 0) * CFrame.new(0, RIM_R * 0.47, 0),
				silver,
				false
			)
		end
	end
	local first = table.remove(parts, 1) :: BasePart
	local rim = first:UnionAsync(parts, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	first:Destroy()
	for _, p in parts do
		p:Destroy()
	end
	rim.Name = NAME
	rim.UsePartColor = false
	rim.Material = Enum.Material.SmoothPlastic
	rim.Reflectance = 0.08
	rim.Anchored = true
	rim.CanCollide = false
	rim.CanTouch = false
	rim.CanQuery = false
	rim.CastShadow = false
	rim.Parent = ReplicatedStorage
end

function Rims.clone(kind: string): BasePart?
	local s = SPECS[kind]
	local tpl = if s then ReplicatedStorage:WaitForChild(NAME, 20) else nil
	if not s or not tpl or not tpl:IsA("BasePart") then
		return nil
	end
	local rim = tpl:Clone()
	local k = s.rimR / RIM_R
	rim.Size = tpl.Size * Vector3.new(1, k, k)
	return rim
end

return Rims
