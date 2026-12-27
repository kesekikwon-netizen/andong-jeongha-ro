--!strict
-- 손으로 지은 외관이 자동 건물보다 낮거나 높을 때 남는 옥상 설비·벽 배관을 실제 지붕에 맞춘다.
--
-- - 떠 있는 옥상 설비: 평지붕이면 내려앉히고, 기와지붕이나 단층집의 옥탑이면 없앤다.
-- - 새 몸통 속에 완전히 묻힌 옥상 설비: 보이지 않으므로 없앤다.
-- - 지붕보다 높이 솟은 배관은 지붕까지 자르고, 지붕 위 허공에 달린 부속은 없앤다.

local Config = require(script.Parent.Parent.Parent.Config)

local SPM = Config.StudsPerMeter
local V = Vector3.new

local GAP = 0.4 -- m, 이보다 뜨거나 묻히면 고친다
local OVER = 0.8 -- m, 배관이 지붕보다 이만큼 높으면 고친다

-- 회전까지 셈한 파트의 아래·위 높이
local function span(p: BasePart): (number, number)
	local cf, s = p.CFrame, p.Size
	local half = (
		math.abs(cf.RightVector.Y) * s.X
		+ math.abs(cf.UpVector.Y) * s.Y
		+ math.abs(cf.LookVector.Y) * s.Z
	) / 2
	return p.Position.Y - half, p.Position.Y + half
end

local function settle(model: Model): (number, number, number)
	local gear, props =
		model:FindFirstChild("RooftopEquipment"), model:FindFirstChild("DetailProps")
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	local solid: { Instance } = {}
	for _, c in model:GetChildren() do
		if c ~= gear and c ~= props and c.Name ~= "ShopFit" then
			table.insert(solid, c)
		end
	end
	ray.FilterDescendantsInstances = solid
	local function roofAt(x: number, z: number): RaycastResult?
		return workspace:Raycast(V(x, 60 * SPM, z), V(0, -59 * SPM, 0), ray)
	end

	local moved, gone, cut = 0, 0, 0
	for _, item in gear and gear:GetChildren() or {} do
		local parts: { BasePart } = {}
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
		for _, d in item:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		if #parts == 0 then
			continue
		end
		local low, high, x, z = math.huge, -math.huge, 0, 0
		for _, p in parts do
			local a, b = span(p)
			low, high = math.min(low, a), math.max(high, b)
			x += p.Position.X / #parts
			z += p.Position.Z / #parts
		end
		local hit = roofAt(x, z)
		local top = if hit then hit.Position.Y else 0
		if low - top > GAP * SPM then
			local flat = hit ~= nil and hit.Normal.Y > 0.98
			local house = top < 4.6 * SPM and item.Name == "StairPenthouse"
			if flat and not house then
				for _, p in parts do
					p.Position -= V(0, low - top, 0)
				end
				moved += 1
			else
				item:Destroy()
				gone += 1
			end
		elseif top - high > GAP * SPM then
			item:Destroy()
			gone += 1
		end
	end

	local centre = model:GetPivot().Position
	local floor = model:FindFirstChild("ShopFloor") or model:FindFirstChild("Body")
	if floor and floor:IsA("BasePart") then
		centre = floor.Position
	end
	for _, p in props and props:GetDescendants() or {} do
		if not p:IsA("BasePart") then
			continue
		end
		local low, high = span(p)
		local onWall = string.find(p.Name, "^Downspout")
			or string.find(p.Name, "^Gas")
			or string.find(p.Name, "^AC")
			or string.find(p.Name, "^Meter")
			or string.find(p.Name, "^Refrigerant")
		if high < 3 * SPM and not onWall then
			continue
		end
		local inward = (centre - p.Position) * V(1, 0, 1)
		if inward.Magnitude < 0.1 then
			continue
		end
		-- 벽 안쪽 두 자리 중 높은 쪽을 그 벽의 높이로 본다
		local top = 0
		for _, m in { 0.6, 1.2 } do
			local at = p.Position + inward.Unit * m * SPM
			local hit = roofAt(at.X, at.Z)
			top = math.max(top, if hit then hit.Position.Y else 0)
		end
		if top < 2 * SPM and onWall then
			-- 집이 뒤로 물러나 벽이 없어진 자리
			p:Destroy()
			gone += 1
			continue
		end
		if top < 2 * SPM or high - top < OVER * SPM then
			continue
		end
		if low > top - 0.6 * SPM then
			p:Destroy()
			gone += 1
			continue
		end
		-- 세로로 긴 것만 지붕 밑까지 줄인다
		local s = p.Size
		local axis = if s.Y >= s.X and s.Y >= s.Z then "Y" elseif s.X >= s.Z then "X" else "Z"
		local dir = if axis == "Y"
			then p.CFrame.UpVector
			elseif axis == "X" then p.CFrame.RightVector
			else p.CFrame.LookVector
		local len = top - 0.1 * SPM - low
		if math.abs(dir.Y) > 0.98 and len > 0.3 * SPM then
			p.Size = V(
				if axis == "X" then len else s.X,
				if axis == "Y" then len else s.Y,
				if axis == "Z" then len else s.Z
			)
			p.Position = V(p.Position.X, low + len / 2, p.Position.Z)
			cut += 1
		else
			p:Destroy()
			gone += 1
		end
	end
	return moved, gone, cut
end

return function(district: Instance): (number, number, number)
	local moved, gone, cut = 0, 0, 0
	for _, model in district:GetChildren() do
		if model:IsA("Model") and model:FindFirstChild("Landmark") then
			local a, b, c = settle(model)
			moved += a
			gone += b
			cut += c
		end
	end
	district:SetAttribute("roofMoved", moved)
	district:SetAttribute("roofRemoved", gone)
	district:SetAttribute("pipesCut", cut)
	return moved, gone, cut
end
