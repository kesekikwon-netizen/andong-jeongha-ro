--!strict
-- 정하로 북편: 회색 콘크리트 옹벽과 은색 난간(x 262 … 300), 그 동쪽의 풀비탈(x 300 … 325).
-- 충효로·강남9길 네거리: 네 방향 횡단보도 안쪽의 붉은 띠와 흰 역삼각형(고원식 교차로 표시).
-- 강남1길·학교 남쪽 길 네거리: 서쪽 노란 횡단보도를 실제 자리(학교 담 모퉁이)로 옮긴다.
-- 근거: 네이버 거리뷰 2026-04 (273,292)(283,291)(322,286)(303,289) 북쪽 화면, (399,115)(416,69)(389,88)(434,105) 네거리 쪽 화면, (121,57) 서쪽 화면.
-- 실제 옹벽은 연석에 바로 붙어 있지만, 사람들이 걸어 다니도록 보도 뒤에 세운다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB
local CONCRETE = Enum.Material.Concrete
local METAL = Enum.Material.Metal
local WHITE = rgb(214, 212, 204)

-- 보도 뒤쪽 선: x 300 에서 z 277.2, 동쪽으로 갈수록 북쪽으로 올라간다
local FRAME = CFrame.new(V(300, 0, 277.2) * SPM) * CFrame.Angles(0, math.atan2(0.105, 1), 0)

return function(district: Instance): number
	local out = Instance.new("Model")
	out.Name = "SouthSlope"
	out.Parent = district
	local rng = Random.new(277)
	local count = 0

	local function part(
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		material: Enum.Material
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size * SPM
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.Parent = out
		count += 1
		return p
	end
	-- along = 동쪽(+), back = 북쪽(+)
	local function at(along: number, y: number, back: number): CFrame
		return FRAME * CFrame.new(V(along, y, -back) * SPM)
	end

	-- 빈터의 의자·디딤돌·연석은 비탈에 묻히므로 걷는다
	local vacant = district:FindFirstChild("VacantLots")
	if vacant then
		for _, d in vacant:GetDescendants() do
			if
				d:IsA("BasePart")
				and string.find(d.Name, "^Vacant")
				and d.Name ~= "VacantParkGrass"
			then
				local q = FRAME:PointToObjectSpace(d.Position) / SPM
				if
					q.X > -38
					and q.X < 25
					and q.Z < 0.6
					and q.Z > -5.5
					and d.Name ~= "VacantSilverRail"
				then
					d:Destroy()
				end
			end
		end
	end

	-- 옹벽: 서쪽 2.5m 에서 동쪽 1.1m 로 낮아진다
	local WEST, PANEL = -37, 3.7
	local function height(along: number): number
		return 1.1 + 1.4 * math.clamp(-along / 37, 0, 1)
	end
	for i = 0, 9 do
		local a = WEST + (i + 0.5) * PANEL
		local h = height(a)
		local lean = CFrame.Angles(0, 0, -math.atan2(1.4, 37))
		part("SlopeWall", V(PANEL, h, 0.35), at(a, h / 2, 0.18), rgb(150, 146, 138), CONCRETE)
		part(
			"SlopeWallRib",
			V(PANEL - 0.06, 0.62, 0.1),
			at(a, h - 0.36, 0) * lean,
			rgb(168, 164, 156),
			CONCRETE
		)
		part(
			"SlopeWallCap",
			V(PANEL + 0.02, 0.12, 0.5),
			at(a, h + 0.02, 0.18) * lean,
			rgb(182, 180, 174),
			CONCRETE
		)
		-- 층층이 쌓은 아랫단 블록
		if h > 1.35 then
			part(
				"SlopeBlocks",
				V(PANEL - 0.05, h - 1.05, 0.22),
				at(a, (h - 1.05) / 2, -0.06),
				rgb(134, 128, 116),
				Enum.Material.Cobblestone
			)
		end
		part(
			"SlopeRailPost",
			V(0.09, 1.05, 0.07),
			at(a - PANEL / 2, height(a - PANEL / 2) + 0.55, 0.18),
			rgb(168, 176, 190),
			METAL
		)
		for k = 0, 2 do
			part(
				"SlopeRail",
				V(PANEL + 0.02, 0.06, 0.05),
				at(a, h + 0.42 + k * 0.3, 0.18) * lean,
				rgb(168, 176, 190),
				METAL
			)
		end
	end
	part("SlopeRailPost", V(0.09, 1.05, 0.07), at(0, 1.65, 0.18), rgb(168, 176, 190), METAL)

	-- 옹벽 뒤 흙과 풀: 앞이 높고 뒤(집 쪽)로 낮아진다
	local GRASS = Enum.Material.Grass
	local DRY = rgb(122, 112, 66)
	for i = 0, 4 do
		local a = WEST + (i + 0.5) * 7.4
		local h = height(a)
		local run = 4
		part(
			"SlopeGrass",
			V(7.5, 0.3, math.sqrt(run * run + h * h)),
			at(a, h / 2 - 0.12, 0.3 + run / 2) * CFrame.Angles(math.atan2(h, run), 0, 0),
			DRY,
			GRASS
		)
	end
	-- 동쪽 풀비탈: 보도에서 올라가 마루를 지나 집 쪽으로 내려간다
	for i = 0, 3 do
		local a = (i + 0.5) * 6.2
		local h = 1.25 - i * 0.12
		for _, s in { 1, -1 } do
			local run = 2.5
			part(
				"SlopeGrass",
				V(6.3, 0.3, math.sqrt(run * run + h * h)),
				at(a, h / 2 - 0.12, 2.5 - s * run / 2)
					* CFrame.Angles(math.atan2(h, run) * -s, 0, 0),
				if i % 2 == 0 then rgb(108, 112, 58) else DRY,
				GRASS
			)
		end
	end
	for i = 0, 15 do
		local a = WEST + 2 + i * 3.9 + rng:NextNumber(-0.8, 0.8)
		if a < 24 then
			local w = at(a, if a < 0 then height(a) * 0.6 else 0.85, 2.1).Position / SPM
			local _, n = MeshTemplates.placeShrub(
				out,
				{
					name = "SlopeShrub",
					kind = "boxwood",
					positionM = w,
					sizeM = V(
						rng:NextNumber(1, 1.7),
						rng:NextNumber(0.7, 1.3),
						rng:NextNumber(1, 1.6)
					),
					yawRad = rng:NextNumber(0, 6),
					color = rgb(150, 128, 84),
				} :: any
			)
			count += n or 0
		end
	end

	-- ── 고원식 교차로의 붉은 띠와 흰 역삼각형 ──────────────────────────────
	local function paint(p: BasePart)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
	end
	-- 바닥에 눕힌 직각삼각형: 직각 꼭짓점 corner, 꼭대기 쪽 up, 밑변 쪽 out
	local function wedge(corner: Vector3, up: Vector3, tall: number, side: Vector3, wide: number)
		local w = Instance.new("WedgePart")
		w.Name = "RampTriangle"
		w.Anchored = true
		w.Size = V(0.012, tall, wide) * SPM
		w.CFrame = CFrame.fromMatrix(
			(corner + up * tall / 2 + side * wide / 2) * SPM,
			up:Cross(-side),
			up,
			-side
		)
		w.Color = WHITE
		w.Material = CONCRETE
		w.Parent = out
		paint(w)
		count += 1
	end
	local arms = {
		-- 횡단보도 가운데(x, z), 줄이 늘어선 방향, 네거리 쪽, 띠 길이, 역삼각형이 놓인 구간
		{ V(403.1, 0, 110.5), V(0.934, 0, 0.357), V(0.357, 0, -0.934), 20, -9, -0.8, 5 },
		{ V(413, 0, 76.7), V(0.921, 0, 0.39), V(-0.39, 0, 0.921), 20, 0.8, 9, 5 },
		{ V(391.7, 0, 87.6), V(0.342, 0, -0.94), V(0.94, 0, 0.342), 9, 0.4, 4, 2 },
		{ V(424.7, 0, 99.7), V(0.342, 0, -0.94), V(-0.94, 0, -0.342), 9.5, 0.4, 4, 2 },
	}
	for _, arm in arms do
		local mid, along, inward =
			arm[1] :: Vector3, (arm[2] :: Vector3).Unit, (arm[3] :: Vector3).Unit
		local band = mid + inward * 3.05
		local red = part(
			"RampRed",
			V(arm[4] :: number, 0.012, 1.8),
			CFrame.fromMatrix(
				(band + V(0, 0.192, 0)) * SPM,
				along,
				Vector3.yAxis,
				along:Cross(Vector3.yAxis)
			),
			rgb(168, 60, 60),
			Enum.Material.Asphalt
		)
		paint(red)
		local from, to, n = arm[5] :: number, arm[6] :: number, arm[7] :: number
		for i = 0, n - 1 do
			local corner = band
				+ along * (from + (i + 0.5) * (to - from) / n)
				+ inward * 0.88
				+ V(0, 0.2, 0)
			wedge(corner, -inward, 1.7, along, 0.5)
			wedge(corner, -inward, 1.7, -along, 0.5)
		end
	end

	-- ── 강남6길·7길 사이(x 237.6, z -21)의 노란 줄·흰 줄 횡단보도 ─────────────
	local CROSS = CFrame.new(V(237.6, 0.2, -21.2) * SPM) * CFrame.Angles(0, math.rad(7), 0)
	for i = 0, 12 do
		paint(
			part(
				"AlleyCrosswalk",
				V(0.5, 0.014, 3.8),
				CROSS * CFrame.new(V((i - 6) * 0.5, 0, 0) * SPM),
				if i % 2 == 0 then rgb(214, 164, 40) else WHITE,
				CONCRETE
			)
		)
	end

	-- ── 학교 남쪽 길 어귀의 노란 횡단보도를 네거리 쪽으로 옮긴다 ─────────────
	local south = district:FindFirstChild("SchoolSouth", true)
	if south then
		for _, d in south:GetDescendants() do
			if d:IsA("BasePart") and string.find(d.Name, "^Crosswalk") then
				local q = d.Position / SPM
				if math.abs(q.X - 107.7) < 1.5 and math.abs(q.Z - 53) < 4 then
					d.CFrame += V(6, 0, -0.63) * SPM
				end
			end
		end
	end
	return count
end
