--!strict
-- 동네 전체의 바탕을 로드뷰에 맞춘다(2026-12-27, 건물 208채 나란히 비교에서 나온 공통 차이).
-- 보도블록 색, 아스팔트 밝기, 가지친 가로수, 바랜 벽돌과 흰 벽, 창 안의 커튼.

local Config = require(script.Parent.Parent.Parent.Config)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB

-- 도로 이름 → 보도블록 색
local PAVING: { { any } } = {
	{ "강남1길", rgb(112, 112, 114) },
	{ "강남5길", rgb(106, 105, 106) },
	{ "정하로", rgb(108, 107, 106) },
	{ "충효로", rgb(104, 101, 98) },
	{ "강남2길", rgb(112, 84, 76) },
	{ "강남14길", rgb(110, 82, 74) },
	{ "강남13길", rgb(108, 82, 74) },
}
local ASPHALT = rgb(82, 83, 86)
local CROWN, TREE_H, CLEAR = 4.4, 6.6, 2.5 -- m, 해마다 가지를 쳐 작은 수관

local function hash(p: Vector3): number
	local h = math.sin(p.X * 12.9898 + p.Y * 37.719 + p.Z * 78.233) * 43758.5453
	return h - math.floor(h)
end

local function paving(name: string): Color3?
	for _, row in PAVING do
		if string.find(name, row[1], 1, true) then
			return row[2]
		end
	end
	return nil
end

local function prune(tree: Model)
	local trunk = tree:FindFirstChild("Trunk")
	local leaves = tree:FindFirstChild("Leaves")
	if not (trunk and leaves and trunk:IsA("BasePart") and leaves:IsA("BasePart")) then
		return
	end
	local size = leaves.Size / SPM
	local wide = math.max(size.X, size.Z)
	if wide <= CROWN + 0.3 then
		return
	end
	local foot = trunk.Position.Y - trunk.Size.Y / 2
	local top = leaves.Position.Y + leaves.Size.Y / 2
	local grow = 0.85 + hash(trunk.Position) * 0.3
	local kx, ky = CROWN * grow / wide, math.min(1, TREE_H * grow * SPM / (top - foot))
	-- 가로는 줄기를 중심으로 줄여야 줄기가 식수대에서 벗어나지 않는다
	local base = tree:GetPivot().Position
	for _, p in { trunk, leaves } do
		local at = p.Position
		p.Size *= Vector3.new(kx, ky, kx)
		p.CFrame = CFrame.new(
			base.X + (at.X - base.X) * kx,
			foot + (at.Y - foot) * ky,
			base.Z + (at.Z - base.Z) * kx
		) * p.CFrame.Rotation
	end
	-- 사람 키 위로는 잎이 내려오지 않는다
	local low = leaves.Position.Y - leaves.Size.Y / 2 - foot
	if low < CLEAR * SPM then
		local cut = math.min(CLEAR * SPM - low, leaves.Size.Y * 0.45)
		leaves.Size -= Vector3.new(0, cut, 0)
		leaves.CFrame += Vector3.new(0, cut / 2, 0)
	end
end

local function streets(district: Instance)
	local net = district:FindFirstChild("RoadNetwork")
	if net then
		for _, p in net:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "RoadAsphalt" or p.Name == "RoadJoint") then
				p.Color = ASPHALT
			elseif p:IsA("BasePart") and p.Name == "RoadLine" then
				-- 큰길 가장자리의 흰 실선은 실제로 황색 주정차 금지선이다
				local _, s = p.Color:ToHSV()
				if s < 0.1 and math.max(p.Size.X, p.Size.Z) > 6 * SPM then
					p.Color = rgb(206, 164, 58)
				end
			end
		end
	end
	-- 강남1길(SouthLane)과 강남5길(SchoolNorth)은 양쪽 가장자리가 황색 선이다
	for _, name in { "SouthLane", "SchoolNorth" } do
		local street = district:FindFirstChild(name)
		for _, p in if street then street:GetDescendants() else {} do
			if p:IsA("BasePart") and p.Name == "EdgeLine" then
				p.Color = rgb(214, 170, 58)
			end
		end
	end
	local scape = district:FindFirstChild("Streetscape")
	if not scape then
		return
	end
	for _, road in scape:GetChildren() do
		local color = paving(road.Name)
		for _, x in road:GetDescendants() do
			if x:IsA("Model") and string.sub(x.Name, 1, 5) == "Tree_" then
				prune(x)
			elseif x:IsA("BasePart") then
				local role = x:GetAttribute("Role")
				if color and x.Name == "Sidewalk" then
					x.Color = (color :: Color3):Lerp(rgb(70, 68, 66), hash(x.Position) * 0.16)
				elseif color and role == "SidewalkBand" then
					x.Color = (color :: Color3):Lerp(rgb(60, 60, 62), 0.4)
				elseif role == "TreePitSoil" and color then
					x.Color = rgb(112, 52, 46)
				elseif role == "TreeGrate" and color then
					x.Transparency = 1
				end
			end
		end
	end
end

-- 새 벽돌처럼 붉은 벽과 새하얀 벽을 세월만큼 가라앉힌다
local function age(p: BasePart)
	local h, s, v = p.Color:ToHSV()
	if p.Material == Enum.Material.Brick and (h < 0.07 or h > 0.95) and s > 0.36 then
		p.Color = Color3.fromHSV(0.06, 0.16 + hash(p.Position) * 0.1, math.min(v, 0.58))
	elseif s < 0.14 and v > 0.84 and p.Size.Magnitude > 4 * SPM then
		p.Color = Color3.fromHSV(0.09, math.max(s, 0.035), 0.76 + (v - 0.84) * 0.4)
	end
end

local DRAPES = {
	rgb(222, 218, 206),
	rgb(204, 212, 214),
	rgb(230, 222, 200),
	rgb(186, 196, 200),
	rgb(212, 200, 186),
}

-- 2층부터 창 셋 가운데 하나쯤은 커튼이나 블라인드가 보인다
local function drape(p: BasePart)
	local size = p.Size / SPM
	if p.Position.Y < 3.4 * SPM or size.X > 4.8 or size.X < 0.7 or size.Y > 2.6 or size.Y < 0.8 then
		return
	end
	local h = hash(p.Position)
	if h > 0.36 then
		return
	end
	local c = Instance.new("Part")
	c.Name = "Curtain"
	c.Anchored = true
	c.CanCollide, c.CanTouch, c.CanQuery, c.CastShadow = false, false, false, false
	c.Material = Enum.Material.SmoothPlastic
	c.Color = DRAPES[1 + math.floor(h * 997) % #DRAPES]
	if h < 0.18 then
		-- 한쪽으로 걷은 커튼
		local w = size.X * (0.26 + h * 1.2)
		local side = if h < 0.09 then -1 else 1
		c.Size = Vector3.new(w, size.Y * 0.96, 0.016) * SPM
		c.CFrame = p.CFrame * CFrame.new(side * (size.X - w) / 2 * SPM, 0, 0.036 * SPM)
	else
		-- 내려온 블라인드
		local t = size.Y * (0.25 + (h - 0.18) * 3)
		c.Size = Vector3.new(size.X * 0.97, t, 0.016) * SPM
		c.CFrame = p.CFrame * CFrame.new(0, (size.Y - t) / 2 * SPM, 0.036 * SPM)
	end
	c.Parent = p.Parent
end

return function(district: Instance)
	streets(district)
	local glass: { BasePart } = {}
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "WindowGlass" then
				table.insert(glass, d)
			elseif d.Name == "Curtain" then
				d:Destroy()
			elseif
				not d:FindFirstAncestor("PerimeterBarrier")
				and not d:FindFirstAncestor("Playgrounds")
				and not d:FindFirstAncestor("JeonghaExpress")
			then
				age(d)
			end
		end
	end
	for _, p in glass do
		drape(p)
	end
end
