--!strict
-- 학교 앞길(강남5길)의 거리 모습: 붉은 포장과 회색 포장의 띠, 흰 마름모, 초록·노란 공 울타리(거리뷰 2026-04),
-- 그리고 붉은 어린이보호구역 포장(서쪽 네거리 전체와 그 서쪽 학교 방향 차로)과 중간 횡단보도.
-- 근거: 거리뷰 a0-29, oJ9s9, Y8Wkj, 572TS (2026-04).

local Config = require(script.Parent.Parent.Parent.Config)

local SPM = Config.StudsPerMeter
local WIDTH = 13.6 -- m, 가장자리 황색선 안쪽
local LANE = 6.85
local FENCE = 7.8 -- 중심선에서 학교 쪽 연석까지
local rgb = Color3.fromRGB
local RED = rgb(92, 46, 45)
local WHITE = rgb(214, 212, 204)
local STEEL = rgb(186, 190, 194)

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

	-- 붉은 칠은 볕에 바래고 먼지가 앉아 어둡다
	for _, d in street:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "SchoolZoneLanePavement" then
			d.Color = RED
		end
	end
	for _, d in out:GetChildren() do
		if d.Name == "RedPave" then
			(d :: BasePart).Color = RED
		end
	end

	-- 길 좌표: x 자리와 중심선에서 학교 쪽으로 벗어난 거리(m)
	local function spot(x: number, across: number, height: number): Vector3
		return Vector3.new(x, height, -49.45 - (x + 119.7) * 0.1136) * SPM + side * across * SPM
	end
	local function piece(
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size * SPM
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.Parent = out
		return p
	end
	local function turned(at: Vector3): CFrame
		return CFrame.fromMatrix(at, axis, Vector3.yAxis)
	end

	-- 학교 앞 구간은 붉은 띠와 회색 띠가 번갈아 있다
	local asphalt = street and street:FindFirstChild("Asphalt")
	for x = 1, 85, 7 do
		if math.abs(x - 62) > 4 then
			local band = piece(
				"AsphaltBand",
				Vector3.new(3.1, 0.008, LANE),
				turned(spot(x, LANE / 2, y / SPM + 0.0025)),
				rgb(64, 65, 68),
				Enum.Material.Asphalt
			)
			if asphalt and asphalt:IsA("BasePart") then
				band.Color, band.MaterialVariant = asphalt.Color, asphalt.MaterialVariant
			end
		end
	end

	-- 횡단보도 예고 마름모: 차로마다 하나
	for _, at in { { 20, 1.9 }, { 20, 5.1 }, { 40, 1.9 }, { 40, 5.1 } } do
		local center = turned(spot(at[1], at[2], 0.214))
		for _, e in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			local from = Vector3.new(e[1] * 2.4, 0, 0)
			local to = Vector3.new(0, 0, e[2] * 0.75)
			local mid2 = (from + to) / 2 * 0.93
			local turn = math.atan2(-(to.Z - from.Z), to.X - from.X)
			piece(
				"RoadDiamond",
				Vector3.new((to - from).Magnitude, 0.02, 0.2),
				center * CFrame.new(mid2 * SPM) * CFrame.Angles(0, turn, 0),
				WHITE,
				Enum.Material.SmoothPlastic
			)
		end
	end

	-- 서쪽 네거리 앞의 노란 횡단보도(붉은 바닥)
	for i = -7, 7 do
		piece(
			"CrosswalkBar",
			Vector3.new(3.4, 0.02, 0.45),
			turned(spot(-10.5, i * 0.95, 0.214)),
			rgb(206, 160, 52),
			Enum.Material.Concrete
		)
	end
	-- 북쪽 보도의 공 말뚝
	for i = 0, 15 do
		local foot = spot(3 + i * 5.2, -FENCE, 0.2)
		piece(
			"KidFencePost",
			Vector3.new(0.07, 1, 0.07),
			turned(foot + Vector3.yAxis * 0.5 * SPM),
			STEEL,
			Enum.Material.Metal
		)
		piece(
			"KidFenceBall",
			Vector3.one * 0.4,
			turned(foot + Vector3.yAxis * 1.15 * SPM),
			if i % 2 == 0 then rgb(58, 140, 52) else rgb(222, 156, 34),
			Enum.Material.Grass
		).Shape =
			Enum.PartType.Ball
	end

	-- 초록·노란 공이 얹힌 스테인리스 울타리
	local old = district:FindFirstChild("StreetFurniture_SchoolNorth")
	if old then
		for _, d in old:GetDescendants() do
			if
				d:IsA("BasePart")
				and (string.find(d.Name, "^SchoolOrbBollard") or d.Name == "SchoolGuardRail")
			then
				d:Destroy()
			end
		end
	end
	local count = 0
	for _, run in { { -5, 25.5 }, { 37, 58.3 }, { 66, 88 } } do
		local n = math.floor((run[2] - run[1]) / 2.35 + 0.5)
		local step = (run[2] - run[1]) / n
		for i = 0, n do
			local x = run[1] + i * step
			local foot = spot(x, FENCE, 0.2)
			local post = piece(
				"KidFencePost",
				Vector3.new(0.06, 1, 0.06),
				turned(foot + Vector3.yAxis * 0.5 * SPM),
				STEEL,
				Enum.Material.Metal
			)
			post.CanCollide = true
			count += 1
			local ball = piece(
				"KidFenceBall",
				Vector3.one * 0.36,
				turned(foot + Vector3.yAxis * 1.16 * SPM),
				if count % 2 == 0 then rgb(58, 140, 52) else rgb(222, 156, 34),
				Enum.Material.Grass
			)
			ball.Shape = Enum.PartType.Ball
			if i < n then
				local mid2 = turned(spot(x + step / 2, FENCE, 0.2))
				local function bar(size: Vector3, pos: Vector3, color: Color3, tilt: number?)
					piece(
						"KidFenceBar",
						size,
						mid2 * CFrame.new(pos * SPM) * CFrame.Angles(0, 0, math.rad(tilt or 0)),
						color,
						if color == STEEL then Enum.Material.Metal else Enum.Material.SmoothPlastic
					)
				end
				-- 물결 모양 윗대: 가운데가 솟는다
				bar(
					Vector3.new(step * 0.36, 0.05, 0.05),
					Vector3.new(-step * 0.33, 0.86, 0),
					STEEL,
					9
				)
				bar(
					Vector3.new(step * 0.36, 0.05, 0.05),
					Vector3.new(step * 0.33, 0.86, 0),
					STEEL,
					-9
				)
				bar(Vector3.new(step * 0.36, 0.05, 0.05), Vector3.new(0, 0.93, 0), STEEL)
				bar(Vector3.new(step * 0.46, 0.15, 0.03), Vector3.new(0, 0.8, 0), rgb(226, 206, 60))
				bar(Vector3.new(step, 0.04, 0.04), Vector3.new(0, 0.68, 0), STEEL)
				bar(Vector3.new(step, 0.04, 0.04), Vector3.new(0, 0.14, 0), STEEL)
				for k = -3, 3 do
					bar(Vector3.new(0.025, 0.54, 0.025), Vector3.new(k * step / 8, 0.41, 0), STEEL)
				end
				bar(
					Vector3.new(0.2, 0.2, 0.02),
					Vector3.new(-step / 4, 0.42, 0),
					rgb(58, 110, 190),
					45
				)
				bar(
					Vector3.new(0.2, 0.2, 0.02),
					Vector3.new(step / 4, 0.42, 0),
					rgb(196, 62, 60),
					45
				)
			end
		end
	end

	out.Parent = district
	return #out:GetChildren()
end
