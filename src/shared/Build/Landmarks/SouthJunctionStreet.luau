--!strict
-- 강남1길 남쪽 교차로의 길바닥·빈터·상가 앞.
-- 근거: 네이버 거리뷰 2026-04-10 (FESMqRpjPy·1P6kfO7W7K·XlbOlouBqH·VFHgdHq7ZK·YpFy0lS5SA·4noeitrhWm·1itg-Lu9QI).
-- 신호등·방울 난간은 없고, 붉은 포장 위 노란 횡단보도와 주황 시선유도봉, 상가 쪽 붉은 자전거길이 있다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WHITE = rgb(232, 232, 226)
local RED_ROAD = rgb(104, 46, 44)

local SIGNALS =
	{ "^PedSignal", "^Signal", "^Bollard", "^SchoolOrb", "^SchoolGuardRail", "^TrashBin" }
local ROW_FRONT = {
	"^SiteFence",
	"^SiteStone",
	"^SiteHedge",
	"^SitePlant",
	"^GuardHouse",
	"^WallWeed",
	"^Shelter",
}

local function hit(name: string, list: { string }): boolean
	for _, p in list do
		if string.find(name, p) then
			return true
		end
	end
	return false
end

return function(district: Instance): number
	local f: CFrame? = nil
	for _, st in Streets :: { any } do
		if st.name == "SchoolEast" then
			f = CFrame.new(st.x * SPM, 0, st.zCenter * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	if not f then
		return 0
	end
	local base = f
	local out = Instance.new("Folder")
	out.Name = "SouthJunctionStreet"
	out.Parent = district

	-- (b, a): b = 길 가운데에서 동쪽, a = 남쪽
	local function box(
		name: string,
		b: number,
		a: number,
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
		p.CFrame = base * CFrame.new(V(b, top - size.Y / 2, a) * SPM)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		return p
	end
	local function flat(p: Part): Part
		p.CanCollide = false
		p.CastShadow = false
		return p
	end
	local function face(b: number, a: number, yaw: number): Dress.Face
		return {
			cf = base * CFrame.new(V(b, 0, a) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 1,
			parent = out,
		}
	end

	-- 0) 실물에 없는 것 걷기, 바닥 색 --------------------------------------------
	local done = 0
	local gone: { Instance } = {}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		local rel = base:PointToObjectSpace(d.Position) / SPM
		local owner = (d.Parent :: Instance).Name
		local junction = rel.Z > 36.4 and rel.Z < 92 and rel.X > -28 and rel.X < 14
		local row = rel.Z > 78 and rel.Z < 97 and rel.X >= -6 and rel.X < 45
		local unreal = (
			junction
			and string.find(owner, "^StreetFurniture_")
			and hit(d.Name, SIGNALS)
		)
			or (junction and rel.Z < 70 and hit(
				d.Name,
				{ "^CurbPaintRed", "^FlexBollard", "^Delineator" }
			))
			or (row and hit(d.Name, ROW_FRONT))
		if unreal then
			table.insert(gone, d)
		elseif row and d.Name == "Trunk" and owner == "Tree_Pine" then
			table.insert(gone, d.Parent :: Instance)
		elseif d.Name == "Sidewalk" then
			if owner == "SchoolEast" and rel.Z > 36.4 then
				d.Color = rgb(88, 78, 68) -- 갈색 섞인 보도블록
				d.Material = Enum.Material.Pavement
				d.MaterialVariant = "RoPavingBlock"
			elseif string.find(owner, "SouthLane$") and row then
				d.Color = rgb(70, 74, 84)
			end
		end
	end
	for _, d in gone do
		if d.Parent then
			d:Destroy()
			done += 1
		end
	end

	-- 1) 붉은 포장: 교차로 한가운데와 두 옆길 어귀, 북쪽으로 가는 차로 --------------
	local function pave(b: number, a: number, w: number, l: number)
		flat(box("RedPave", b, a, 0.213, V(w, 0.02, l), RED_ROAD, Enum.Material.Asphalt))
	end
	pave(0, 42, 9.2, 11.2)
	pave(-10.4, 38.9, 11.6, 5.8)
	pave(8.2, 39.5, 7.2, 5.3)
	pave(2.3, 62.5, 4.3, 17)
	-- 차로 가운데 겹노랑선, 남쪽 끝 흰 횡단보도
	for _, b in { -0.12, 0.12 } do
		flat(box("CenterYellow", b, 59.5, 0.225, V(0.1, 0.02, 23), rgb(222, 172, 48)))
	end
	for i = 0, 8 do
		flat(box("Zebra", -4 + i, 73.4, 0.226, V(0.5, 0.02, 3.6), WHITE))
	end
	for i = 0, 1 do
		local arrow = flat(box("LaneDiamond", -2.2, 52 + i * 6, 0.226, V(0.9, 0.02, 0.9), WHITE))
		arrow.CFrame *= CFrame.Angles(0, math.pi / 4, 0)
	end

	-- 2) 서쪽 보도의 붉은 자전거길과 회색 경계 -----------------------------------
	flat(
		box(
			"BikeLane",
			-6.95,
			58.6,
			0.462,
			V(1.15, 0.02, 27),
			rgb(116, 56, 48),
			Enum.Material.Pavement
		)
	)
	flat(box("BikeEdge", -6.32, 58.6, 0.468, V(0.12, 0.03, 27), rgb(142, 146, 152), CONCRETE))

	-- 3) 노란 선 위의 주황 시선유도봉, 모서리의 검은 볼라드 -------------------------
	for _, b in { -4.3, 4.3 } do
		for a = 50, 70, 4 do
			local post = box("OrangePost", b, a, 0.95, V(0.72, 0.09, 0.09), rgb(224, 66, 36))
			post.Shape = Enum.PartType.Cylinder
			post.CFrame = base * CFrame.new(V(b, 0.58, a) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
			flat(box("OrangeBase", b, a, 0.24, V(0.22, 0.05, 0.22), rgb(224, 66, 36)))
			for _, v in { 0.72, 0.86 } do
				flat(box("PostBand", b, a, v, V(0.1, 0.06, 0.1), WHITE))
			end
		end
	end
	for _, at in { { -5.0, 70.4 }, { -5.4, 74.4 }, { 5.0, 70.4 }, { 5.4, 74.4 }, { 8.6, 75 } } do
		local post =
			box("BlackBollard", at[1], at[2], 1.3, V(0.85, 0.18, 0.18), rgb(34, 36, 40), METAL)
		post.Shape = Enum.PartType.Cylinder
		post.CFrame = base
			* CFrame.new(V(at[1], 0.86, at[2]) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		for _, v in { 1.05, 1.17 } do
			flat(box("BollardRing", at[1], at[2], v, V(0.19, 0.05, 0.19), WHITE))
		end
	end

	-- 4) 가로수와 둥근 화단 ----------------------------------------------------
	for i, at in { { -5.5, 53 }, { 5.75, 53.5 }, { 5.75, 64 } } do
		local ring =
			box("TreeRing", at[1], at[2], 0.5, V(0.1, 1.5, 1.5), rgb(150, 150, 148), CONCRETE)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = base
			* CFrame.new(V(at[1], 0.43, at[2]) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		local soil = flat(
			box(
				"TreeSoil",
				at[1],
				at[2],
				0.5,
				V(0.1, 1.2, 1.2),
				rgb(104, 86, 64),
				Enum.Material.Ground
			)
		)
		soil.Shape = Enum.PartType.Cylinder
		soil.CFrame = base
			* CFrame.new(V(at[1], 0.445, at[2]) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		local w = base * (V(at[1], 0, at[2]) * SPM) / SPM
		MeshTemplates.place(
			"Tree_Ginkgo__2",
			out,
			{
				positionM = V(w.X, 0.45, w.Z),
				targetHeightM = 5.6 + i * 0.4,
				yawRad = i * 1.9,
				role = "StreetTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	-- 5) 방앗간 앞 빈터: 마른 풀과 흙, 초록 철망, 노란 알림판 ------------------------
	local rng = Random.new(711)
	local soil =
		box("LotSoil", 14.6, 51, 0.3, V(13.4, 0.12, 13), rgb(122, 106, 78), Enum.Material.Ground)
	soil.CastShadow = false
	local straw = { rgb(150, 128, 84), rgb(132, 118, 72), rgb(96, 116, 58), rgb(166, 142, 96) }
	for i = 1, 46 do
		local s = rng:NextNumber(0.7, 2.0)
		local tuft = flat(
			box(
				"Weeds",
				rng:NextNumber(8.6, 20.6),
				rng:NextNumber(45.2, 56.8),
				0.42,
				V(s, 0.3, s * rng:NextNumber(0.6, 1)),
				straw[i % 4 + 1],
				Enum.Material.LeafyGrass
			)
		)
		tuft.CFrame *= CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		local dome = Instance.new("SpecialMesh")
		dome.MeshType = Enum.MeshType.Sphere
		dome.Scale = V(1, rng:NextNumber(1, 2.6), 1)
		dome.Parent = tuft
	end
	local PANEL = 2.4
	local green: Dress.Look = { color = rgb(40, 138, 84), material = METAL }
	local pieces: { BasePart } = {}
	local function wire(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = out
		table.insert(pieces, p)
	end
	wire(V(PANEL, 0.05, 0.05), V(0, 1.2, 0))
	wire(V(PANEL, 0.04, 0.04), V(0, 0.1, 0))
	wire(V(0.07, 1.3, 0.07), V(-PANEL / 2, 0.65, 0))
	for i = 1, 15 do
		wire(V(0.025, 1.1, 0.025), V(-PANEL / 2 + i * PANEL / 16, 0.65, 0))
	end
	for i = 1, 5 do
		wire(V(PANEL, 0.025, 0.025), V(0, 0.1 + i * 0.18, 0.02))
	end
	local mesh, center = Dress.weld(pieces, "GreenMesh", green)
	mesh.CollisionFidelity = Enum.CollisionFidelity.Box
	local function panel(b: number, a: number, yaw: number)
		local p = mesh:Clone()
		p.CFrame = base * CFrame.new(V(b, 0.3, a) * SPM) * CFrame.Angles(0, yaw, 0) * center
		p.CanCollide = true
		p.Parent = out
	end
	for i = 0, 4 do
		panel(7.95, 45.8 + i * PANEL, math.pi / 2)
		panel(9.2 + i * PANEL, 44.6, 0)
	end
	mesh:Destroy()
	for _, n in { { -math.pi / 2, 7.9, 47 }, { -math.pi / 2, 7.9, 51.8 }, { math.pi, 11, 44.55 } } do
		Dress.sign(face(n[2], n[3], n[1]), 0, 1.15, 0.06, 0.8, 0.6, rgb(240, 200, 40), {
			{ text = "알 림", color = rgb(190, 40, 40), y = 0.2, sy = 0.26 },
			{
				text = "쓰레기를 버리지\n마세요",
				color = rgb(40, 40, 44),
				y = 0.64,
				sy = 0.46,
			},
		})
	end
	-- 95번지 옆 콘크리트 비탈길과 낮은 담
	local ramp = box("Driveway", 14.2, 59.3, 0.32, V(13, 0.1, 3.2), rgb(150, 146, 138), CONCRETE)
	ramp.CastShadow = false
	box("LowWall", 14.8, 57.6, 0.95, V(11.6, 0.65, 0.2), rgb(146, 144, 138), CONCRETE)

	-- 6) 남서쪽 모서리의 청록 전화부스 두 칸과 빨간 우체통 ---------------------------
	local teal: Dress.Look = { color = rgb(104, 184, 186), material = METAL }
	for i = 0, 1 do
		local t = face(-7.6 - i * 1.0, 87.4, math.pi)
		for _, u in { -0.45, 0.45 } do
			for _, w in { -0.45, 0.45 } do
				Dress.box(t, "BoothPost", u, 1.5, w, 0.07, 2.2, 0.07, teal, true)
			end
			Dress.box(
				t,
				"BoothGlass",
				u,
				1.6,
				0,
				0.02,
				1.8,
				0.8,
				{ color = rgb(190, 214, 216), material = Enum.Material.Glass }
			).Transparency =
				0.55
		end
		Dress.box(t, "BoothRoof", 0, 2.7, 0, 1.0, 0.24, 1.0, teal)
		Dress.box(t, "BoothBase", 0, 0.48, 0, 0.98, 0.1, 0.98, teal, true)
		Dress.box(t, "BoothBack", 0, 1.5, -0.44, 0.84, 2.1, 0.04, teal)
		Dress.box(t, "Phone", 0, 1.6, -0.32, 0.36, 0.5, 0.18, { color = rgb(60, 64, 72) })
		Dress.sign(
			t,
			0,
			2.7,
			0.52,
			0.8,
			0.18,
			nil,
			{ { text = "공중전화", color = WHITE, sy = 0.9 } }
		)
	end
	local mail = face(-5.6, 87.6, math.pi)
	Dress.box(mail, "PostBox", 0, 1.0, 0, 0.46, 0.8, 0.4, { color = rgb(206, 40, 40) }, true)
	Dress.box(mail, "PostBoxLeg", 0, 0.5, 0, 0.3, 0.3, 0.26, { color = rgb(120, 30, 30) })
	Dress.sign(
		mail,
		0,
		1.12,
		0.22,
		0.36,
		0.2,
		nil,
		{ { text = "우편", color = WHITE, sy = 0.9 } }
	)

	return done + 1
end
