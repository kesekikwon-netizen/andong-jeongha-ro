--!strict
-- 학교 교사동 원형·타원형 노란 창 (로드뷰 B21·B24·B26, 카카오 2023-03).
-- 계단실 칸(동 양 끝)에 층마다 노란 테 원형 창을, 본관 동측 끝면 2층에 타원형(스타디움) 창 3개를 단다.
-- 위치는 근사(계단실 = 동 끝에서 3.2m 안쪽 추정, verified=false). School 키트가 만든 몸통 파트의 월드 CFrame 기준.
-- 파트는 Role="SchoolFeatureWindow" 를 달아 ExteriorPbr 가 색을 덮지 않게 한다.

local Config = require(script.Parent.Parent.Parent.Config)

local SchoolWindows = {}

local SPM = Config.StudsPerMeter
local FRAME = Color3.fromRGB(236, 188, 38)
local GLASS = Color3.fromRGB(58, 78, 92)
local FH = 3.8 -- m, Blocks.luau 교사동 층고

local function part(
	parent: Instance,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	if mat == Enum.Material.Glass then
		p.Reflectance = 0.2
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Role", "SchoolFeatureWindow")
	p:SetAttribute("verified", false)
	p.Parent = parent
	return p
end

-- 벽면 프레임(cf: LookVector = 바깥 법선) 위에 원형 창 1개
local function round(parent: Instance, cf: CFrame, dM: number): number
	local face = cf * CFrame.Angles(0, math.rad(90), 0) -- 원통 축(X) → 바깥 법선
	local d = dM * SPM
	part(
		parent,
		"RoundWindowFrame",
		Enum.PartType.Cylinder,
		Vector3.new(0.14 * SPM, d, d),
		face * CFrame.new(-0.07 * SPM, 0, 0),
		FRAME,
		Enum.Material.SmoothPlastic
	)
	local g = d * 0.76
	part(
		parent,
		"RoundWindowGlass",
		Enum.PartType.Cylinder,
		Vector3.new(0.17 * SPM, g, g),
		face * CFrame.new(-0.08 * SPM, 0, 0),
		GLASS,
		Enum.Material.Glass
	)
	return 2
end

local function oval(parent: Instance, cf: CFrame, wM: number, hM: number): number
	local n = 0
	local h, w = hM * SPM, wM * SPM
	local straight = w - h
	for _, spec in
		{
			{ h, 0.14, FRAME, Enum.Material.SmoothPlastic, 0.07 },
			{ h * 0.8, 0.17, GLASS, Enum.Material.Glass, 0.085 },
		}
	do
		local hh, t, col, mat, z =
			spec[1] :: number,
			(spec[2] :: number) * SPM,
			spec[3] :: Color3,
			spec[4] :: Enum.Material,
			(spec[5] :: number) * SPM
		local sw = straight + (h - hh) * 0 -- 직선부 폭은 테·유리 동일
		part(
			parent,
			"OvalWindowMid",
			Enum.PartType.Block,
			Vector3.new(sw, hh, t),
			cf * CFrame.new(0, 0, -z),
			col,
			mat
		)
		for _, sx in { -1, 1 } do
			local face = cf * CFrame.new(sx * sw / 2, 0, -z) * CFrame.Angles(0, math.rad(90), 0)
			part(
				parent,
				"OvalWindowEnd",
				Enum.PartType.Cylinder,
				Vector3.new(t, hh, hh),
				face,
				col,
				mat
			)
		end
		n += 3
	end
	return n
end

function SchoolWindows.build(folder: Instance): number
	local added = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "MainBuilding" or d.Name == "WestWing") then
			local body = d :: BasePart
			local parent = body.Parent :: Instance
			local size = body.Size
			local alongX = size.X >= size.Z
			local L = if alongX then size.X else size.Z
			local S = if alongX then size.Z else size.X
			local floors = math.max(1, math.floor(size.Y / (FH * SPM) + 0.3))
			local fh = size.Y / floors
			for _, side in { -1, 1 } do
				for _, e in { -1, 1 } do
					local along = e * (L / 2 - 3.2 * SPM)
					for f = 1, floors do
						local y = -size.Y / 2 + (f - 0.5) * fh
						local lp = if alongX
							then Vector3.new(along, y, side * S / 2)
							else Vector3.new(side * S / 2, y, along)
						local n = if alongX
							then Vector3.new(0, 0, side)
							else Vector3.new(side, 0, 0)
						local wp = body.CFrame:PointToWorldSpace(lp)
						local wn = body.CFrame:VectorToWorldSpace(n)
						added += round(parent, CFrame.lookAt(wp, wp + wn), 1.25)
					end
				end
			end
			-- 본관 동측(+X 월드에 가까운) 끝면 2층 타원 창 3개 (B26)
			if body.Name == "MainBuilding" and floors >= 2 then
				local best, bestN = nil :: Vector3?, nil :: Vector3?
				for _, e in { -1, 1 } do
					local n = if alongX then Vector3.new(e, 0, 0) else Vector3.new(0, 0, e)
					local wn = body.CFrame:VectorToWorldSpace(n)
					if best == nil or wn.X > (bestN :: Vector3).X then
						best = if alongX
							then Vector3.new(e * L / 2, 0, 0)
							else Vector3.new(0, 0, e * L / 2)
						bestN = wn
					end
				end
				local y = -size.Y / 2 + 1.5 * fh
				for i = -1, 1 do
					local off = i * 3.4 * SPM
					local lp = (best :: Vector3)
						+ Vector3.new(0, y, 0)
						+ (if alongX then Vector3.new(0, 0, off) else Vector3.new(off, 0, 0))
					local wp = body.CFrame:PointToWorldSpace(lp)
					added += oval(parent, CFrame.lookAt(wp, wp + (bestN :: Vector3)), 2.6, 1.2)
				end
			end
		end
	end
	return added
end

return SchoolWindows
