--!strict
-- 학교 앞길(강남5길)의 붉은 어린이보호구역 포장(서쪽 네거리 전체와 그 서쪽 학교 방향 차로)과 중간 횡단보도.
-- 근거: 거리뷰 a0-29, oJ9s9, Y8Wkj, 572TS (2026-04).

local Config = require(script.Parent.Parent.Parent.Config)

local SPM = Config.StudsPerMeter
local WIDTH = 13.6 -- m, 가장자리 황색선 안쪽
local LANE = 6.85

return function(district: Instance): number
	local street = district:FindFirstChild("SchoolNorth")
	local lane = street and street:FindFirstChild("SchoolZoneLanePavement", true)
	if not (lane and lane:IsA("BasePart")) then
		return 0
	end
	local out = Instance.new("Model")
	out.Name = "SchoolStreetRed"
	-- 이미 깔린 붉은 차로를 본으로 삼아 길이와 자리만 바꾼다
	local long = lane.Size.X > lane.Size.Z
	local axis = (if long then lane.CFrame.RightVector else lane.CFrame.LookVector)
	axis = if axis.X < 0 then -axis else axis
	local side = Vector3.new(-axis.Z, 0, axis.X) -- 남쪽(학교 쪽)
	local y = lane.Position.Y
	local function pave(from: number, to: number, width: number, shift: number, sink: number)
		-- 황색 중앙선: (-119.7, -49.45) → (102.1, -74.65)
		local x = (from + to) / 2
		local center = Vector3.new(x, 0, -49.45 - (x + 119.7) * 0.1136) * SPM
		local p = lane:Clone()
		p:ClearAllChildren()
		p.Name = "RedPave"
		local length = (to - from) * SPM
		p.Size = if long
			then Vector3.new(length, lane.Size.Y, width * SPM)
			else Vector3.new(width * SPM, lane.Size.Y, length)
		p.CFrame = CFrame.new(center + side * shift * SPM + Vector3.new(0, y - sink * SPM, 0))
			* lane.CFrame.Rotation
		p.Parent = out
	end
	pave(-33, -6.5, WIDTH, 0, 0.002)
	pave(-62, -33, LANE, LANE / 2, 0)

	-- 학교 앞 중간 횡단보도: 노란 줄과 흰 줄이 번갈아 있다(거리뷰 gjzfX)
	local mid = Vector3.new(62, 0, -49.45 - (62 + 119.7) * 0.1136) * SPM
	for i = -8, 8 do
		local bar = Instance.new("Part")
		bar.Name = "CrosswalkBar"
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanTouch = false
		bar.CastShadow = false
		bar.Size = Vector3.new(4, 0.02, 0.42) * SPM
		bar.CFrame = CFrame.fromMatrix(
			mid + side * (i * 0.82) * SPM + Vector3.new(0, 0.214 * SPM, 0),
			axis,
			Vector3.yAxis
		)
		bar.Color = if i % 2 == 0
			then Color3.fromRGB(214, 170, 58)
			else Color3.fromRGB(222, 218, 208)
		bar.Material = Enum.Material.Concrete
		bar.Parent = out
	end
	out.Parent = district
	return #out:GetChildren()
end
