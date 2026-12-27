--!strict
-- 강남1길 북쪽 서편: 분홍빛 그림 옹벽과 조경석·개나리 비탈(z -262 … -203), 지붕 달린 계단, 기와담을 얹은 잿빛 돌 옹벽(z -193 … -138).
-- 근거: 네이버 거리뷰 2026-04 UoKLiT·FEji00·B8I9xO·O-5_4D·L-IGZ5·TqC0Js·8FmTyF 의 서쪽 화면.
-- 옹벽의 만화 인형은 옮기지 않고 꽃과 구름만 그린다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local V = Vector3.new
local rgb = Color3.fromRGB
local SMOOTH = Enum.Material.SmoothPlastic
local STONE = Enum.Material.Cobblestone
local CONCRETE = Enum.Material.Concrete

-- 길 좌표: s = 남쪽으로(z -200 이 0), out = 길 쪽(+)·언덕 쪽(-). 옹벽 앞면이 out = 0 이다.
local TURN = math.atan2(0.1109, 1)
local FRAME = CFrame.new(V(88.7 + 15.6 * 0.1109 - 8.15, 0, -200) * SPM) * CFrame.Angles(0, TURN, 0)

local PINKS = {
	rgb(255, 236, 232),
	rgb(255, 222, 216),
	rgb(250, 246, 250),
	rgb(232, 216, 226),
	rgb(176, 162, 178),
}
local ROCKS = { rgb(120, 122, 126), rgb(98, 100, 104), rgb(140, 138, 134) }
local GREENS = { rgb(70, 92, 44), rgb(84, 100, 48), rgb(62, 78, 40) }
local YELLOWS = { rgb(238, 204, 34), rgb(246, 214, 46), rgb(218, 184, 28) }
local H = 2.4 -- 그림 옹벽의 높이

return function(district: Instance): number
	local out = Instance.new("Model")
	out.Name = "MuralHill"
	out.Parent = district -- 붙이기(UnionAsync)는 지도에 올라간 부품만 받는다
	local rng = Random.new(262)
	local count = 0

	local function box(
		name: string,
		size: Vector3,
		pos: Vector3, -- (out, y, s)
		color: Color3,
		material: Enum.Material,
		turn: CFrame?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size * SPM
		p.CFrame = FRAME * CFrame.new(pos * SPM) * (turn or CFrame.identity)
		p.Color = color
		p.Material = material
		p.Parent = out
		count += 1
		return p
	end
	local function flat(name: string, size: Vector3, pos: Vector3, color: Color3): Part
		-- 옹벽에 붙은 둥근 그림
		local p = box(name, size, pos, color, SMOOTH)
		p.Shape = Enum.PartType.Cylinder
		p.CanCollide = false
		p.CastShadow = false
		return p
	end
	local function plant(kind: string, size: Vector3, pos: Vector3, color: Color3)
		local w = (FRAME * (pos * SPM)) / SPM
		local _, n = MeshTemplates.placeShrub(
			out,
			{
				name = "HillShrub",
				kind = kind,
				positionM = w,
				sizeM = size,
				yawRad = rng:NextNumber(0, math.pi * 2),
				color = color,
			} :: any
		)
		count += n or 0
	end

	-- 옛 울타리와, 이 길에는 없는 단지 진입로·앞쪽 산울타리를 걷는다
	local sites = district:FindFirstChild("ApartmentSites")
	for _, root in { sites, district:FindFirstChild("VacantLots") } do
		for _, d in (root :: Instance):GetDescendants() do
			if d:IsA("BasePart") then
				local at = FRAME:PointToObjectSpace(d.Position) / SPM
				if at.Z > -63 and at.Z < 21 and at.X > -6.6 and at.X < 1.2 then
					local n = d.Name
					if
						string.find(n, "^SiteFence")
						or string.find(n, "^Vacant")
						or n == "Trunk"
						or n == "Leaves"
						or (n == "SiteHedge" and at.X > -1.6)
						or (n == "SiteDriveway" and at.X > -1.6)
					then
						d:Destroy()
					end
				end
			end
		end
	end

	-- ── 그림 옹벽 ─────────────────────────────────────────────────────────
	local FROM, TO = -62.4, -3.2
	local n = math.floor((TO - FROM) / 2.6 + 0.5)
	local step = (TO - FROM) / n
	for i = 0, n - 1 do
		local s = FROM + (i + 0.5) * step
		local color = PINKS[rng:NextInteger(1, #PINKS)]
		box("MuralPanel", V(0.4, H + 0.2, step), V(-0.2, H / 2 + 0.1, s), color, STONE)
	end
	local mid, len = (FROM + TO) / 2, TO - FROM
	box("MuralCap", V(0.52, 0.12, len), V(-0.2, H + 0.24, mid), rgb(96, 82, 80), CONCRETE)
	box("MuralFoot", V(0.5, 0.26, len), V(-0.2, 0.22, mid), rgb(110, 94, 92), CONCRETE)
	-- 꽃밭과 구름
	for i = 1, 16 do
		local s = FROM + 4 + rng:NextNumber(0, len - 8)
		local y = rng:NextNumber(0.55, 1.05)
		local hue = ({
			rgb(238, 238, 234),
			rgb(236, 130, 160),
			rgb(96, 170, 190),
			rgb(240, 196, 60),
		})[i % 4 + 1]
		box(
			"MuralStem",
			V(0.02, y - 0.3, 0.05),
			V(0.012, (y + 0.3) / 2, s),
			rgb(92, 140, 80),
			SMOOTH
		).CanCollide =
			false
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			flat(
				"MuralPetal",
				V(0.03, 0.2, 0.2),
				V(0.012, y + math.sin(a) * 0.12, s + math.cos(a) * 0.12),
				hue
			)
		end
		flat("MuralHeart", V(0.05, 0.14, 0.14), V(0.012, y, s), rgb(232, 176, 50))
	end
	for i = 0, 8 do
		local s = FROM + 5 + i * (len - 10) / 8
		local y = rng:NextNumber(1.7, 2.05)
		for _, e in { { -0.28, 0.24 }, { 0, 0.36 }, { 0.3, 0.26 } } do
			flat("MuralCloud", V(0.04, e[2], e[2] * 1.5), V(0.01, y, s + e[1]), rgb(236, 238, 240))
		end
	end

	-- ── 비탈: 조경석, 푸른 관목, 개나리 ───────────────────────────────────
	local GRASS = Enum.Material.Grass
	local rise = math.atan2(2.2, 3)
	box(
		"HillFront",
		V(3.9, 0.3, len),
		V(-1.95, H + 1.15, mid),
		rgb(84, 92, 52),
		GRASS,
		CFrame.Angles(0, 0, -rise)
	)
	box(
		"HillBack",
		V(5.4, 0.3, len),
		V(-4.6, 2.3, mid),
		rgb(84, 92, 52),
		GRASS,
		CFrame.Angles(0, 0, math.atan2(4.6, 2.7))
	)
	box(
		"HillCore",
		V(3.2, H, len - 0.4),
		V(-2.1, H / 2, mid),
		rgb(104, 92, 70),
		Enum.Material.Ground
	)
	for _, s in { FROM, TO } do
		box("HillEnd", V(3.4, H + 1.2, 0.4), V(-2.1, (H + 1.2) / 2, s), rgb(150, 146, 140), STONE)
	end
	local rocks = math.floor(len / 1.25)
	for i = 0, rocks - 1 do
		local s = FROM + (i + 0.5) * len / rocks + rng:NextNumber(-0.2, 0.2)
		local size =
			V(rng:NextNumber(0.6, 0.9), rng:NextNumber(0.55, 0.85), rng:NextNumber(0.9, 1.4))
		box(
			"HillRock",
			size,
			V(-0.95, H + 0.55 + rng:NextNumber(-0.1, 0.1), s),
			ROCKS[rng:NextInteger(1, #ROCKS)],
			Enum.Material.Slate,
			CFrame.Angles(
				rng:NextNumber(-0.25, 0.25),
				rng:NextNumber(-0.4, 0.4),
				rng:NextNumber(-0.25, 0.25)
			)
		)
	end
	local rows = {
		{ 1.75, 3.35, 1.9, GREENS, "boxwood" },
		{ 2.55, 4.05, 2.2, GREENS, "boxwood" },
		{ 3.3, 4.55, 2.3, YELLOWS, "azalea" },
		{ 4.3, 2.9, 2.6, GREENS, "boxwood" },
	}
	for r, row in rows do
		local k = math.floor(len / (row[3] :: number))
		for i = 0, k - 1 do
			local s = FROM + 0.8 + (i + 0.5) * (len - 1.6) / k + rng:NextNumber(-0.3, 0.3)
			local list = row[4] :: { Color3 }
			local tall = if r == 3 then rng:NextNumber(1.3, 1.9) else rng:NextNumber(1, 1.6)
			plant(
				row[5] :: string,
				V(rng:NextNumber(2, 2.7), tall, rng:NextNumber(2, 2.7)),
				V(-(row[1] :: number), (row[2] :: number) - 0.35, s),
				list[rng:NextInteger(1, #list)]
			)
		end
	end

	-- 개나리: 휘어 내리는 노란 꽃가지 다발(한 덩어리로 붙여 복제한다)
	local sticks: { BasePart } = {}
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local reach = 0.35 + (i % 3) * 0.16
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(0.15, 1 + (i % 4) * 0.16, 0.12) * SPM
		p.CFrame = CFrame.new(V(math.cos(a) * reach, 0.55, math.sin(a) * reach) * SPM)
			* CFrame.Angles(math.sin(a) * 0.75, 0, -math.cos(a) * 0.75)
		p.Parent = out
		table.insert(sticks, p)
	end
	local spray, sprayAt = Dress.weld(sticks, "Forsythia", { color = YELLOWS[1], material = GRASS })
	spray.CanCollide = false
	spray.CanQuery = false
	spray.CastShadow = false
	local tufts = math.floor(len / 1.9)
	for i = 0, tufts - 1 do
		local s = FROM + 1 + (i + 0.5) * (len - 2) / tufts + rng:NextNumber(-0.4, 0.4)
		local c = spray:Clone()
		c.Color = YELLOWS[rng:NextInteger(1, 3)]
		c.CFrame = FRAME
			* CFrame.new(V(-rng:NextNumber(2.5, 3.4), rng:NextNumber(4.7, 5.2), s) * SPM)
			* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			* sprayAt
		c.Parent = out
		count += 1
	end
	spray:Destroy()

	-- ── 계단: 옹벽 안쪽으로 올라가 언덕 위에 닿는다 ─────────────────────────
	local S0, S1 = TO + 0.2, 7
	box(
		"StairBack",
		V(0.3, 3.6, S1 - S0),
		V(-2.5, 1.8, (S0 + S1) / 2),
		rgb(176, 174, 170),
		CONCRETE
	)
	local steps = 14
	for i = 0, steps - 1 do
		local top = 0.2 + (i + 1) * (H + 0.1) / steps
		local s = S1 - 1.6 - (i + 0.5) * 0.42
		box("StairStep", V(1.9, top, 0.42), V(-1.4, top / 2, s), rgb(168, 166, 160), CONCRETE)
	end
	local landTo = S1 - 1.6 - steps * 0.42
	box(
		"StairLanding",
		V(2.2, H + 0.3, landTo - S0),
		V(-1.4, (H + 0.3) / 2, (S0 + landTo) / 2),
		rgb(168, 166, 160),
		CONCRETE
	)
	-- 길 쪽 난간벽(비스듬히 올라간다)과 지붕
	box(
		"StairParapet",
		V(0.24, 0.9, 6.6),
		V(-0.32, 1.7, landTo + 2.9),
		PINKS[1],
		STONE,
		CFrame.Angles(math.atan2(H, 5.9), 0, 0)
	)
	box(
		"StairWallHigh",
		V(0.3, H + 1.1, landTo - S0),
		V(-0.25, (H + 1.1) / 2, (S0 + landTo) / 2),
		PINKS[5],
		STONE
	)
	box(
		"StairRoof",
		V(2.7, 0.12, S1 - S0 + 0.8),
		V(-1.3, H + 2.15, (S0 + S1) / 2),
		rgb(64, 52, 50),
		Enum.Material.Metal,
		CFrame.Angles(math.rad(7), 0, 0)
	)
	for _, s in { S0 + 0.3, (S0 + S1) / 2, S1 - 0.3 } do
		for _, o in { -0.2, -2.4 } do
			box(
				"StairRoofPost",
				V(0.09, H + 2.1, 0.09),
				V(o, (H + 2.1) / 2, s),
				rgb(48, 46, 48),
				Enum.Material.Metal
			)
		end
	end

	-- ── 잿빛 돌 옹벽, 위에 기와담 ──────────────────────────────────────────
	-- 이미 있는 기와담(EvervilleGates 의 E1_WallEastM)을 옹벽 위로 올리고, 끊긴 앞쪽을 잇는다
	local LOW, TOP = 2.2, 2.2
	local gates = district:FindFirstChild("EvervilleGates")
	local lift = FRAME:VectorToWorldSpace(V(0.6, TOP, 0) * SPM)
	local more: { BasePart } = {}
	if gates then
		for _, d in gates:GetDescendants() do
			if d:IsA("BasePart") and string.find(d.Name, "^E1_WallEastM") then
				d.CFrame += lift
				table.insert(more, d)
			end
		end
	end
	local wallFrom, wallTo = S1 + 0.2, 62.6
	local wallMid, wallLen = (wallFrom + wallTo) / 2, wallTo - wallFrom
	box(
		"StoneWall",
		V(0.5, LOW + 0.2, wallLen),
		V(-0.25, LOW / 2 + 0.1, wallMid),
		rgb(232, 238, 240),
		STONE
	)
	box(
		"StoneWallCap",
		V(0.62, 0.12, wallLen),
		V(-0.25, LOW + 0.24, wallMid),
		rgb(178, 176, 170),
		CONCRETE
	)
	-- 기와담은 z -178.8 에서 시작하므로 계단까지 14m 를 같은 모양으로 잇는다
	local gap = 21 - wallFrom
	for _, d in more do
		local at = FRAME:PointToObjectSpace(d.Position) / SPM
		if string.find(d.Name, "Pier") then
			if at.Z < 35 then
				local c = d:Clone()
				c.CFrame -= FRAME:VectorToWorldSpace(V(0, 0, 13.4) * SPM)
				c.Parent = out
				count += 1
			end
		else
			local c = d:Clone()
			local long = d.Size.X > d.Size.Z
			c.Size = if long
				then V(gap * SPM, d.Size.Y, d.Size.Z)
				else V(d.Size.X, d.Size.Y, gap * SPM)
			c.CFrame -= FRAME:VectorToWorldSpace(V(0, 0, at.Z - (wallFrom + gap / 2)) * SPM)
			c.Parent = out
			count += 1
		end
	end

	-- 남쪽 기와담(E1_WallEastS)도 낮은 돌 기단 위에 앉는다
	if gates then
		local up = FRAME:VectorToWorldSpace(V(0.55, 0.7, 0) * SPM)
		for _, d in gates:GetDescendants() do
			if d:IsA("BasePart") and string.find(d.Name, "^E1_WallEastS") then
				d.CFrame += up
			end
		end
	end
	box("StoneWall", V(0.5, 0.75, 42), V(-0.3, 0.375, 94.2), rgb(232, 238, 240), STONE)
	box("StoneWallCap", V(0.6, 0.1, 42), V(-0.3, 0.78, 94.2), rgb(178, 176, 170), CONCRETE)

	-- ── 횡단보도: 실제는 강남2길 갈림길의 북쪽(z -238)과 남쪽(z -217)에 하나씩 있다 ──
	local function near(p: BasePart, x: number, z: number, r: number): boolean
		local at = p.Position / SPM
		return math.abs(at.X - x) < r and math.abs(at.Z - z) < 4.5
	end
	local streets = district:FindFirstChild("Streets") or district
	local north = V(-0.27, 0, -0.963) * 7.4 * SPM
	local south = CFrame.new(V(91.2, 0, -217.4) * SPM)
		* CFrame.Angles(0, math.rad(177 + 164), 0)
		* CFrame.new(V(-89.8, 0, 230.7) * SPM)
	for _, d in streets:GetDescendants() do
		if
			d:IsA("BasePart")
			and (d.Name == "Crosswalk" or d.Name == "TactilePaving")
			and near(d, 89.8, -230.7, 8)
		then
			local c = d:Clone()
			c.CFrame = south * d.CFrame
			c.Parent = out
			count += 1
			d.CFrame += north
		end
	end
	local net = district:FindFirstChild("RoadNetwork")
	if net then
		for _, d in net:GetDescendants() do
			if d:IsA("BasePart") and d.Name == "RoadLine" then
				if near(d, 88.4, -235.6, 7) then
					d:Destroy()
				elseif near(d, 91.2, -212.1, 7) then
					d.CFrame += V(0, 0, 1.6 * SPM)
				end
			end
		end
	end

	return count
end
