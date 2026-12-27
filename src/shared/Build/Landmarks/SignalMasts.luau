--!strict
-- 신호 교차로 일곱 곳의 차량 신호등(네이버 거리뷰 2026-04, 네 방향에서 확인).
-- 도로 위로 팔을 뻗은 회색 기둥에 검은 가로형 4구(적·황·좌회전·녹) 신호등이 두 개씩 달린다.
-- 강남5길×강남1길, 강남5길×GS25 앞, 강남5길 북단, 강남1길×강남9길 북쪽에는 실제로 신호등이 없다.

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Parent.Config)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB

local POLE = rgb(128, 132, 134)
local BODY = rgb(24, 24, 26)
local ARM_Y = 5.9 -- m
local V = Vector3.new

type Approach = { number } -- 횡단보도 가운데 x, z, 교차로로 들어가는 방향 x, z

local PLAN: { { at: Vector3, from: { Approach } } } = {
	{ -- 충효로 × 강남1길
		at = V(408.2, 0, 93.6),
		from = {
			{ 412.0, 76.3, -0.39, 0.92 },
			{ 402.0, 110.1, 0.35, -0.94 },
			{ 391.6, 87.6, 0.94, 0.34 },
			{ 424.7, 99.7, -0.94, -0.34 },
		},
	},
	{ -- 충효로 × 강남5길
		at = V(454.2, 0, -115.3),
		from = {
			{ 455.7, -97.7, -0.08, -1 },
			{ 452.1, -132.8, 0.05, 1 },
			{ 471.7, -117.3, -0.99, 0.11 },
			{ 436.7, -113.3, 0.99, -0.11 },
		},
	},
	{ -- 충효로 북쪽 네거리
		at = V(438.7, 0, -263.3),
		from = { { 440.6, -247.0, -0.11, -0.99 } },
	},
	{ -- 학교 북동쪽
		at = V(106.4, 0, -76.5),
		from = {
			{ 105.0, -88.7, 0.11, 0.99 },
			{ 107.7, -65.5, -0.11, -0.99 },
			{ 115.9, -76.3, -0.99, 0.11 },
			{ 96.0, -75.0, 0.99, -0.11 },
		},
	},
	{ -- 학교 서쪽
		at = V(-20.5, 0, -60.8),
		from = {
			{ -11.5, -61.8, -0.99, 0.11 },
			{ -32.0, -59.6, 0.99, -0.11 },
			{ -18.6, -47.0, -0.11, -0.99 },
		},
	},
	{ -- 현진에버빌 2차 앞
		at = V(-117.2, 0, -49.6),
		from = {
			{ -132.8, -47.9, 0.99, -0.12 },
			{ -103.0, -51.4, -0.99, 0.12 },
			{ -117.9, -35.2, -0.13, -0.99 },
		},
	},
	{ -- 강남9길 × 정하로
		at = V(335.0, 0, 289.0),
		from = {
			{ 341.4, 271.5, -0.35, 0.94 },
			{ 349.5, 287.5, -0.99, 0.11 },
			{ 319.0, 291.0, 0.99, -0.11 },
		},
	},
}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = name == "SignalPole"
	p.CanTouch = false
	p.CanQuery = p.CanCollide
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size * SPM
	p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

-- 접근로 오른쪽으로 걸어가 차도가 끝나고 보도가 시작되는 곳까지의 거리(m)
local function kerb(at: Vector3, right: Vector3, params: RaycastParams): number?
	for t = 2, 15, 0.25 do
		local p = at + right * t
		local hit = Workspace:Raycast(V(p.X, 2.4, p.Z) * SPM, V(0, -4 * SPM, 0), params)
		if hit then
			local n = hit.Instance.Name
			if
				string.find(n, "Sidewalk")
				or string.find(n, "Curb")
				or string.find(n, "Tactile")
			then
				return t
			end
		end
	end
	return nil
end

local function mast(parent: Instance, junction: Vector3, a: Approach, params: RaycastParams)
	local dir = V(a[3], 0, a[4]).Unit
	local right = V(-dir.Z, 0, dir.X)
	local base, edge
	-- 횡단보도에서 교차로 쪽으로 조금 나간 자리부터 시도한다
	for _, ahead in { 1.5, 0, -2, -4, -6 } do
		base = V(a[1], 0, a[2]) + dir * ahead
		edge = kerb(base, right, params)
		if edge then
			break
		end
	end
	if not (base and edge) then
		return
	end
	local model = Instance.new("Model")
	model.Name = "SignalMast"
	local foot = base + right * (edge + 0.75)
	local reach = math.clamp(edge + 0.4, 4.2, 10.5)
	local up = CFrame.Angles(0, 0, math.rad(90))
	local cyl = Enum.PartType.Cylinder
	local metal = Enum.Material.Metal
	part(
		model,
		"SignalPole",
		V(6.6, 0.24, 0.24),
		CFrame.new(foot + V(0, 3.4, 0)) * up,
		POLE,
		metal,
		cyl
	)
	part(model, "SignalBase", V(0.5, 0.2, 0.5), CFrame.new(foot + V(0, 0.42, 0)), POLE, metal)
	local tip = foot - right * reach
	part(
		model,
		"SignalArm",
		V(0.13, 0.13, reach),
		CFrame.lookAt((foot + tip) / 2 + V(0, ARM_Y + 0.3, 0), tip + V(0, ARM_Y + 0.3, 0)),
		POLE,
		metal
	)
	-- 기둥 위에서 팔을 당기는 가는 버팀대
	local from, to = foot + V(0, 6.65, 0), foot - right * (reach * 0.55) + V(0, ARM_Y + 0.36, 0)
	part(
		model,
		"SignalStay",
		V(0.05, 0.05, (to - from).Magnitude),
		CFrame.lookAt((from + to) / 2, to),
		POLE,
		metal
	)
	-- 다가오는 차를 마주 보는 신호등 둘
	for k, out in if reach > 6 then { reach - 0.8, reach * 0.5 } else { reach - 0.8 } do
		local c = foot - right * out + V(0, ARM_Y, 0)
		local face = CFrame.lookAt(c, c - dir)
		local head =
			part(model, "SignalHead", V(1.5, 0.42, 0.22), face, BODY, Enum.Material.SmoothPlastic)
		head:SetAttribute("Junction", junction)
		for i, color in { rgb(62, 22, 20), rgb(62, 48, 20), rgb(20, 52, 34), rgb(20, 52, 34) } do
			-- 운전자가 볼 때 왼쪽부터 적·황·좌회전·녹
			local x = 0.54 - (i - 1) * 0.36
			local lens = part(
				model,
				if i == 3 then "SignalArrow" else "SignalLamp",
				V(0.03, 0.28, 0.28),
				face * CFrame.new(x, 0, -0.12) * CFrame.Angles(0, math.rad(90), 0),
				color,
				Enum.Material.SmoothPlastic,
				cyl
			)
			lens.CastShadow = false
			if k == 1 or i ~= 3 then
				part(
					model,
					"SignalVisor",
					V(0.32, 0.03, 0.2),
					face * CFrame.new(x, 0.17, -0.2),
					BODY,
					Enum.Material.SmoothPlastic
				).CastShadow =
					false
			end
		end
	end
	model.Parent = parent
end

local OLD = {
	SignalArm = true,
	SignalHead = true,
	SignalLamp = true,
	SignalLens1 = true,
	SignalLens2 = true,
	SignalLens3 = true,
}

return function(district: Instance): number
	-- 예전 신호등을 걷고, 신호가 없는 교차로의 보행 신호도 걷는다
	local poles: { BasePart } = {}
	local walkHeads: { Vector3 } = {}
	local doomed: { Instance } = {}
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") then
			local at = d.Position / SPM
			if OLD[d.Name] then
				table.insert(doomed, d)
			elseif d.Name == "SignalPole" or d.Name == "SignalBase" then
				table.insert(poles, d)
			elseif string.sub(d.Name, 1, 9) == "PedSignal" then
				local signalled = false
				for _, j in PLAN do
					if (V(at.X, 0, at.Z) - j.at).Magnitude < 34 then
						signalled = true
						break
					end
				end
				if signalled then
					if d.Name == "PedSignalHead" then
						table.insert(walkHeads, V(at.X, 0, at.Z))
					end
				else
					table.insert(doomed, d)
				end
			end
		end
	end
	for _, p in poles do
		local at = p.Position / SPM
		local keep = false
		for _, w in walkHeads do
			-- 보행 신호를 단 낮은 기둥은 둔다
			if (V(at.X, 0, at.Z) - w).Magnitude < 0.6 and at.Y < 2.4 then
				keep = true
				break
			end
		end
		if not keep then
			table.insert(doomed, p)
		end
	end
	for _, d in doomed do
		d:Destroy()
	end

	local out = Instance.new("Model")
	out.Name = "SignalMasts"
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { out }
	for _, j in PLAN do
		for _, a in j.from do
			mast(out, j.at, a, params)
		end
	end
	out.Parent = district
	return #out:GetChildren()
end
