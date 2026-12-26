--!strict
-- 강남1길 학교 남쪽 길의 거리 모습. 근거: roadview_2026-12-16_pass1_shots 01~04·19·21번 사진.
-- 학교 쪽에는 보도가 없고 흰 말뚝 담이 길에 바로 붙어 있으며, 그 앞에 차가 한 줄로 서 있다.
-- 담 안쪽은 소나무와 청록·주황 놀이터 바닥, 남쪽은 황색 겹선과 빨간 고깔, 교회 옆은 흙 마당이다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB

-- 길 좌표: along = 동쪽으로(+), across = 남쪽으로(+), 단위 미터
local WEST, EAST = -50, 40
local FENCE = -4.9
local LAMPS = { -36, -6, 24 }

local function streetFrame(): CFrame?
	for _, st in Streets :: { any } do
		if st.name == "SchoolSouth" then
			return CFrame.new(st.xCenter * SPM, 0, st.z * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	return nil
end

return function(district: Instance): number
	local f = streetFrame()
	local street = district:FindFirstChild("SchoolSouth", true)
	if not f or not street then
		return 0
	end
	local out = Instance.new("Folder")
	out.Name = "SchoolLaneStreet"
	out.Parent = district

	local function box(
		name: string,
		along: number,
		across: number,
		top: number,
		size: Vector3,
		color: Color3,
		material: Enum.Material?,
		variant: string?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanTouch = false
		p.Size = size * SPM
		p.CFrame = f * CFrame.new(Vector3.new(along, top - size.Y / 2, across) * SPM)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		return p
	end

	-- 1) 북쪽 보도·연석·황색선을 걷고 아스팔트를 담까지 넓힌다
	local asphalt = street:FindFirstChild("Asphalt")
	for _, d in street:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local rel = f:PointToObjectSpace(d.Position) / SPM
		local long = d.Size.Magnitude > 60 * SPM
		local near = rel.X > WEST and rel.X < EAST
		if string.find(d.Name, "^Delineator") then
			d:Destroy()
		elseif rel.Z < -2.5 and rel.Z > -4.3 and rel.Y < 0.6 and (near or long) then
			if
				string.find(d.Name, "^Curb")
				or d.Name == "Sidewalk"
				or d.Name == "GutterApron"
				or d.Name == "EdgeLine"
			then
				d:Destroy()
			end
		end
	end
	local road = box(
		"ParkingStrip",
		(WEST + EAST) / 2,
		(-2.95 + FENCE) / 2,
		0.2,
		Vector3.new(EAST - WEST, 0.2, -2.95 - FENCE),
		rgb(92, 93, 96),
		Enum.Material.Asphalt
	)
	if asphalt and asphalt:IsA("BasePart") then
		road.Color = asphalt.Color
		road.Material = asphalt.Material
		road.MaterialVariant = asphalt.MaterialVariant
	end
	-- 남쪽 황색 겹선의 안쪽 줄
	box("EdgeLine", -4, 2.38, 0.222, Vector3.new(104, 0.02, 0.1), rgb(224, 178, 56))

	-- 2) 가로등 팔이 학교 쪽을 보고 있어 길 쪽으로 돌린다
	local roadside = district:FindFirstChild("Roadside")
	local furniture = district:FindFirstChild("StreetFurniture_SchoolSouth", true)
	for _, d in if roadside then roadside:GetDescendants() else {} do
		if
			d:IsA("BasePart")
			and (d.Name == "LampArm" or d.Name == "LampHead" or d.Name == "LampLens")
		then
			local rel = f:PointToObjectSpace(d.Position) / SPM
			if math.abs(rel.X) < 50 and rel.Z < -4.7 and rel.Z > -7 then
				d.Position = f * (Vector3.new(rel.X, rel.Y, -9.2 - rel.Z) * SPM)
			end
		end
	end
	-- 실물에 없는 신호등·보행신호등·볼라드 제거(네이버 거리뷰 gFc8Lgw7EM·-Aj2qjXVwG·XoYkicII4w 확인)
	for _, d in if furniture then furniture:GetDescendants() else {} do
		if not d:IsA("BasePart") then
			continue
		end
		if
			string.find(d.Name, "^Signal")
			or string.find(d.Name, "^PedSignal")
			or string.find(d.Name, "^Bollard")
		then
			d:Destroy()
		elseif string.find(d.Name, "^StreetSign") then
			local rel = f:PointToObjectSpace(d.Position) / SPM
			if math.abs(rel.X) < 50 and rel.Z < -3 and rel.Z > -4.5 then
				d.CFrame += f:VectorToWorldSpace(Vector3.new(0, 0, (-4.7 - rel.Z) * SPM))
			end
		end
	end

	-- 3) 흰 말뚝 담: 4.5m 한 칸을 한 파트로 합쳐 이어 놓는다
	local PANEL = Dress.PICKET_PANEL
	local panel, center = Dress.picketPanel(out)
	local n = math.floor((EAST - WEST) / PANEL)
	for i = 0, n - 1 do
		local c = panel:Clone()
		c.CFrame = f * CFrame.new(Vector3.new(WEST + (i + 0.5) * PANEL, 0.3, FENCE) * SPM) * center
		c.Parent = out
	end
	panel:Destroy()
	box(
		"FenceKerb",
		(WEST + EAST) / 2,
		FENCE,
		0.38,
		Vector3.new(EAST - WEST, 0.4, 0.24),
		rgb(176, 174, 168),
		Enum.Material.Concrete
	)

	-- 4) 담 안쪽: 흙 띠와 소나무, 청록·주황 놀이터 바닥
	box(
		"PineBed",
		-5,
		-6.0,
		0.17,
		Vector3.new(90, 0.2, 1.9),
		rgb(126, 104, 78),
		Enum.Material.Ground
	)
	box(
		"PlayTeal",
		-5,
		-8.6,
		0.16,
		Vector3.new(90, 0.2, 3.3),
		rgb(66, 158, 152),
		Enum.Material.Rubber
	)
	local rng = Random.new(1207)
	for i = 0, 8 do
		local s = rng:NextNumber(3.2, 6)
		box(
			"PlayOrange",
			-45 + i * 10 + rng:NextNumber(-1, 1),
			-8.6,
			0.18,
			Vector3.new(s, 0.2, rng:NextNumber(1.4, 2.9)),
			if i % 2 == 0 then rgb(232, 164, 62) else rgb(108, 196, 186),
			Enum.Material.Rubber
		)
	end
	for i = 0, 12 do
		local along = -47 + i * 6.8 + rng:NextNumber(-0.8, 0.8)
		local at = f * (Vector3.new(along, 0, -6.1 + rng:NextNumber(-0.3, 0.3)) * SPM) / SPM
		MeshTemplates.place(
			if i % 5 == 3 then "Tree_Deciduous" else "Tree_Pine",
			out,
			{
				positionM = Vector3.new(at.X, 0.1, at.Z),
				targetHeightM = rng:NextNumber(5.4, 7.4),
				yawRad = rng:NextNumber(0, 6.28),
				role = "LaneTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	-- 5) 세워 둔 차: 담 앞 한 줄, 교회 옆 흙 마당 세 대
	local kinds: { Vehicles.VehicleKind } = { "sedan", "suv", "sedan", "suv", "sedan" }
	local function car(along: number, across: number, east: boolean, seed: number)
		local pos = f * (Vector3.new(along, 0.2, across) * SPM)
		local dir = f:VectorToWorldSpace(Vector3.new(if east then 1 else -1, 0, 0))
		Vehicles.parkedVehicle(
			kinds[seed % #kinds + 1],
			seed * 37 + 11,
			CFrame.lookAt(pos, pos + dir),
			out,
			3
		)
	end
	local along, seed = WEST + 6, 1
	while along < EAST - 4 do
		local clear = true
		for _, l in LAMPS do
			clear = clear and math.abs(along - l) > 2.9
		end
		if clear and rng:NextNumber() < 0.88 then
			car(along, -3.72 + rng:NextNumber(-0.08, 0.08), rng:NextNumber() < 0.85, seed)
		end
		seed += 1
		along += 5.5 + rng:NextNumber(0, 0.5)
	end
	-- 교회(88-7)와 하이수학(88-13) 사이 흙 마당
	box(
		"DirtYard",
		12.4,
		11.6,
		0.24,
		Vector3.new(12.2, 0.2, 14.4),
		rgb(188, 170, 138),
		Enum.Material.Ground
	)
	for i = 0, 2 do
		car(8.6 + i * 5.3, 5.7, false, 40 + i)
	end
	for _ = 0, 6 do
		box(
			"YardStone",
			6.6 + rng:NextNumber(0, 11.5),
			7.6 + rng:NextNumber(-0.5, 0.5),
			0.36,
			Vector3.new(rng:NextNumber(0.3, 0.6), 0.2, rng:NextNumber(0.25, 0.4)),
			rgb(150, 144, 134),
			Enum.Material.Slate
		)
	end

	-- 6) 남쪽 황색선 옆 빨간 고깔
	for _, a in { -7.5, -3.4, 0.6, 4.6, 33.5, 36.4, 41 } do
		box("ConeBase", a, 3.5, 0.32, Vector3.new(0.36, 0.05, 0.36), rgb(40, 40, 42))
		local cone = box("Cone", a, 3.5, 0.98, Vector3.new(0.34, 0.68, 0.34), rgb(214, 52, 40))
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = "rbxassetid://1033714"
		mesh.Scale = Vector3.new(0.17, 0.45, 0.17) * SPM
		mesh.Parent = cone
		for k = 0, 1 do
			local band = box(
				"ConeBand",
				a,
				3.5,
				0.62 + k * 0.17,
				Vector3.new(0.08, 0.21 - k * 0.06, 0.21 - k * 0.06),
				rgb(244, 244, 244)
			)
			band.Shape = Enum.PartType.Cylinder
			band.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		end
	end
	return #out:GetChildren()
end
