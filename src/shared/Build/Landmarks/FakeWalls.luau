--!strict
-- 실측해 지은 건물 앞의 자동 담장을 치운다. 그 집들은 마당 담장까지 Landmark 가 직접 짓는다.

local Config = require(script.Parent.Parent.Parent.Config)

local FakeWalls = {}

local REACH = 12 * Config.StudsPerMeter
local NAMES = {
	WallBrick = true,
	WallBrickBeige = true,
	WallBlock = true,
	WallPlaster = true,
	WallCoping = true,
	WallStain = true,
	Gate = true,
	GateSeam = true,
	GateHandle = true,
	GatePier = true,
	GatePierCap = true,
}

function FakeWalls.clear(district: Instance): number
	local streets = district:FindFirstChild("Streetscape")
	if not streets then
		return 0
	end
	local buildings: { Instance } = {}
	for _, m in district:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("blockId") then
			table.insert(buildings, m)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = buildings
	local gone: { BasePart } = {}
	for _, p in streets:GetDescendants() do
		if p:IsA("BasePart") and NAMES[p.Name] then
			local side = p.CFrame.RightVector
			side = Vector3.new(side.X, 0, side.Z)
			local best: RaycastResult? = nil
			if side.Magnitude > 0.5 then
				for _, s in { -1, 1 } do
					local hit = workspace:Raycast(p.Position, side.Unit * s * REACH, params)
					if hit and (not best or hit.Distance < best.Distance) then
						best = hit
					end
				end
			end
			local node: Instance? = if best then best.Instance else nil
			while node and node.Parent ~= district do
				node = node.Parent
			end
			if node and node:FindFirstChild("Landmark") then
				table.insert(gone, p)
			end
		end
	end
	for _, p in gone do
		p:Destroy()
	end
	return #gone
end

return FakeWalls
