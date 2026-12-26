--!strict
-- 사람이 모는 차의 휠을 각 클라이언트가 돌린다(차가 실제로 움직인 거리만큼).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rims = require(ReplicatedStorage.Shared.Drive.Rims)

local RimSpin = {}

local SPM = Config.StudsPerMeter
local TAG = "DriveRig"

type Rig = {
	chassis: BasePart,
	rims: { BasePart },
	offsets: { CFrame },
	radius: number,
	last: Vector3,
	spin: number,
}
local rigs: { [Instance]: Rig } = {}

local function add(car: Instance)
	local kind = car:GetAttribute("carType")
	local chassis = car:WaitForChild("Chassis", 10)
	if rigs[car] or type(kind) ~= "string" or not chassis or not chassis:IsA("BasePart") then
		return
	end
	-- 차체 상자는 메시 외곽의 폭 0.9·높이 0.6·길이 0.97 이다(server/World/DriveService)
	local size = chassis.Size / Vector3.new(0.9, 0.6, 0.97) / SPM
	local bottom = CFrame.new(0, -(0.28 + size.Y * 0.3) * SPM, 0)
	local rims: { BasePart } = {}
	local offsets: { CFrame } = {}
	for _, off in Rims.offsets(kind, size) do
		local rim = Rims.clone(kind)
		if rim then
			rim.Parent = workspace.CurrentCamera
			table.insert(rims, rim)
			table.insert(offsets, bottom * CFrame.new(off.Position * SPM))
		end
	end
	if #rims > 0 then
		rigs[car] = {
			chassis = chassis,
			rims = rims,
			offsets = offsets,
			radius = Rims.tireRadius(kind) or 0.33,
			last = Vector3.zero,
			spin = 0,
		}
	end
end

local function remove(car: Instance)
	local rig = rigs[car]
	if rig then
		for _, rim in rig.rims do
			rim:Destroy()
		end
		rigs[car] = nil
	end
end

function RimSpin.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, car in CollectionService:GetTagged(TAG) do
		task.spawn(add, car)
	end
	RunService.PreRender:Connect(function()
		for _, rig in rigs do
			local cf = rig.chassis.CFrame
			local moved = cf.Position - rig.last
			if moved.Magnitude < 0.001 then
				continue
			end
			if moved.Magnitude < 20 then
				rig.spin -= moved:Dot(cf.LookVector) / SPM / rig.radius
			end
			rig.last = cf.Position
			for i, rim in rig.rims do
				rim.CFrame = cf * rig.offsets[i] * CFrame.Angles(rig.spin, 0, 0)
			end
		end
	end)
end

return RimSpin
