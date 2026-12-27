--!strict
-- 충효로와 학교 앞길의 중앙분리대: 두 개씩 붙은 검은 기둥(노란 띠), 갈색 가로대 네 줄, 양쪽 황색 실선.

local Config = require(script.Parent.Parent.Parent.Config)
local Median = require(script.Parent.Parent.Parent.Median)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB

local ROAD_TOP = 0.18
local PAINT_TOP = 0.191
local PITCH, GAP = 2.5, 0.36 -- 기둥 쌍 간격, 쌍 안의 간격 (m)
local POST = rgb(52, 54, 60)
local BAND = rgb(222, 178, 44)
local RAIL = rgb(112, 72, 56)
local PAINT = rgb(218, 176, 58)

local function box(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	solid: boolean
)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid
	p.CanTouch = false
	p.CanQuery = solid
	p.CastShadow = solid
	p.Size = size * SPM
	p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
end

local function post(parent: Instance, at: CFrame)
	local v = Vector3.new
	box(
		parent,
		"MedianPost",
		v(0.13, 0.9, 0.13),
		at * CFrame.new(0, 0.45, 0),
		POST,
		Enum.Material.SmoothPlastic,
		true
	)
	box(
		parent,
		"MedianBand",
		v(0.14, 0.07, 0.14),
		at * CFrame.new(0, 0.6, 0),
		BAND,
		Enum.Material.SmoothPlastic,
		false
	)
end

return function(district: Instance): number
	-- 앞서 세운 끊긴 분리대는 치운다
	for _, d in district:GetDescendants() do
		if d:GetAttribute("Role") == "MedianBarrier" then
			d:Destroy()
		end
	end
	local out = Instance.new("Model")
	out.Name = "ChunghyoMedian"
	for _, run in Median.RUNS do
		local walked, nextAt = 0, 0.2
		for i = 1, #run - 1 do
			local a, b = run[i], run[i + 1]
			local len = (b - a).Magnitude
			local mid = (a + b) / 2
			local face = CFrame.lookAt(mid, b)
			for _, y in { 0.2, 0.4, 0.6, 0.8 } do
				box(
					out,
					"MedianRail",
					Vector3.new(0.035, 0.035, len + 0.02),
					face + Vector3.new(0, ROAD_TOP + y, 0),
					RAIL,
					Enum.Material.Metal,
					true
				)
			end
			-- 도로망의 황색선이 교차점 앞뒤로 비운 곳만 메운다
			for _, side in if len < 12 then { -0.14, 0.14 } else {} do
				box(
					out,
					"MedianLine",
					Vector3.new(0.14, 0.02, len + 0.05),
					face * CFrame.new(side, PAINT_TOP - 0.01, 0),
					PAINT,
					Enum.Material.Concrete,
					false
				)
			end
			while nextAt < walked + len do
				local at = CFrame.lookAt(a, b) * CFrame.new(0, ROAD_TOP, -(nextAt - walked))
				post(out, at * CFrame.new(0, 0, -GAP / 2))
				post(out, at * CFrame.new(0, 0, GAP / 2))
				nextAt += PITCH
			end
			walked += len
		end
	end
	out.Parent = district
	return #out:GetChildren()
end
