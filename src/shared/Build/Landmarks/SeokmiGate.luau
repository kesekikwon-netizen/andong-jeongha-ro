--!strict
-- 석미한아름아파트 북측 정문(강남5길)·경비실·현무암 조경석·버스승강장·서측 진입로·남측 철제 담장·자전거보관소.
-- 근거: 네이버 거리뷰 2026-04 (OC6Aw3C·x0roizE·a0-29L_·0cRVCrW·dDrF3gh·CAqlt4F·DU-1Pdm·ia8USZL·wXBEDXU).
-- 아치형 문주 대신 개방형 진입로 + 황·백 횡단보도 + 동측 모임지붕 경비실 + 단지안내판 + 소나무열 +
-- 강남5길 변 현무암 조경석 둑·청록 버스승강장 + 남측 강남1길 갈색 장식 철제 울타리 + 파란 지붕 자전거보관소를 배치한다.
-- 동측 SchoolWest(x > -15) 는 Landmarks/SchoolWestStreet.luau 소유이므로 절대 침범하지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local WHITE = rgb(240, 240, 236)
local YELLOW = rgb(228, 178, 42)
local CHARCOAL = rgb(52, 56, 62)
local BROWN_IRON = rgb(86, 56, 40)
local SHELTER_BLUE = rgb(36, 78, 112)
local GRANITE: Dress.Look = { color = rgb(184, 180, 172), family = "granite_panel" }
local PLASTER: Dress.Look = { color = rgb(236, 234, 228), family = "dryvit" }
local ROOF_SLATE: Dress.Look = { color = rgb(84, 58, 48), family = "slate_stone" }

return function(district: Instance): number
	local out = Instance.new("Folder")
	out.Name = "SeokmiGate"
	out.Parent = district

	-- 1) Site_seokmi_hanareum 내부의 비현실적 아치 문주(SeokmiMainGateNorth/SeokmiEastGate)·차단기·구 경비실과
	--    도로변 침범 북·남측 일반 돌담만 정리한다(동측 SchoolWestStreet 영역 x > -15 및 SiteHedge 는 보존).
	local seokmiSite = district:FindFirstChild("Site_seokmi_hanareum", true)
	local gone: { [Instance]: boolean } = {}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		if string.find(d.Name, "_SeokmiMainGateNorth", 1, true) then
			gone[d] = true
			continue
		end
		if seokmiSite and d:IsDescendantOf(seokmiSite) then
			local wx = d.Position.X / SPM
			local wz = d.Position.Z / SPM
			if
				string.find(d.Name, "^SiteGate")
				or string.find(d.Name, "^GateBarrier")
				or string.find(d.Name, "^GuardHouse")
				or (
					wx < -15.5
					and (wz < -51.0 or wz > 99.0)
					and (string.find(d.Name, "^SiteStone") or d.Name == "SiteFenceBase")
				)
			then
				gone[d] = true
			end
		end
	end
	for d in gone do
		d:Destroy()
	end

	-- 북측 정문 기준 프레임: 강남5길 남측 보도 바깥(-43.5m) 진입로 중심, +X=동(강남5길 평행 6.5°), +Z=남(단지 안쪽)
	local base = CFrame.new(V(-75.0, 0, -43.5) * SPM) * CFrame.Angles(0, math.rad(6.5), 0)

	local function face(b: number, a: number, yaw: number): Dress.Face
		return {
			cf = base * CFrame.new(V(b, 0, a) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 1,
			parent = out,
		}
	end
	local g = face(0, 0, 0)

	local function round(
		f: Dress.Face,
		name: string,
		u: number,
		y: number,
		w: number,
		diam: number,
		h: number,
		look: Dress.Look
	)
		local p = Dress.box(f, name, u, y, w, h, diam, diam, look, true)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		return p
	end

	local function treeLocal(kind: string, b: number, a: number, h: number, yaw: number)
		local wp = (base * (V(b, 0, a) * SPM)) / SPM
		local placed = MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(wp.X, 0.2, wp.Z),
				targetHeightM = h,
				yawRad = yaw,
				role = "SiteTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
		if placed then
			placed:SetAttribute("Species", "pine")
		end
	end

	-- 2) 북측 진입로 황·백 과속방지 횡단보도(welded 2파트) ------------------------
	local yellowStripes: { BasePart } = {}
	local whiteStripes: { BasePart } = {}
	for i = 0, 9 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(0.30, 0.024, 2.2) * SPM
		p.CFrame = base * CFrame.new(V(-2.25 + i * 0.50, 0.105, 1.6) * SPM)
		p.Parent = out
		if i % 2 == 0 then
			table.insert(yellowStripes, p)
		else
			table.insert(whiteStripes, p)
		end
	end
	for _, az in { 0.42, 2.78 } do
		local edge = Instance.new("Part")
		edge.Anchored = true
		edge.Size = V(5.1, 0.024, 0.14) * SPM
		edge.CFrame = base * CFrame.new(V(0, 0.105, az) * SPM)
		edge.Parent = out
		table.insert(yellowStripes, edge)
	end
	local yZebra = Dress.weld(yellowStripes, "SeokmiEntryZebraY", { color = YELLOW })
	yZebra.CanCollide = false
	yZebra.CastShadow = false
	local wZebra = Dress.weld(whiteStripes, "SeokmiEntryZebraW", { color = WHITE })
	wZebra.CanCollide = false
	wZebra.CastShadow = false

	-- 3) 북측 정문 동측 경비실(흰 미장 본체 + 짙은 갈색 모임지붕, 거리뷰 OC6Aw3C·dDrF3gh) ----
	local gh = face(5.2, 4.4, -math.pi / 2)
	Dress.box(gh, "SeokmiGuardBase", 0, 0.12, 0, 2.6, 0.24, 3.1, GRANITE, true)
	Dress.box(gh, "SeokmiGuardBody", 0, 1.44, 0, 2.4, 2.40, 2.9, PLASTER, true)
	Dress.box(gh, "SeokmiGuardWindow", 0, 1.66, 1.46, 1.75, 0.96, 0.04, {
		color = rgb(94, 122, 134),
		material = Enum.Material.Glass,
	})
	Dress.box(gh, "SeokmiGuardSill", 0, 1.15, 1.49, 1.90, 0.07, 0.14, { color = WHITE })
	for i = 0, 3 do
		Dress.box(
			gh,
			"SeokmiGuardRoof",
			0,
			2.72 + i * 0.16,
			0,
			3.1 - i * 0.62,
			0.17,
			3.6 - i * 0.68,
			ROOF_SLATE
		)
	end
	Dress.sign(gh, 0, 2.38, 1.48, 1.30, 0.28, CHARCOAL, {
		{ text = "경비실", color = WHITE, sy = 0.85 },
	}, { lit = true })
	-- 경비실 앞 북서 코너 녹색 공공 휴지통 + 횡단 주의 표지판(지면 y=0 밀착, 경비실·차로 이격)
	Dress.box(g, "GuardTrashBin", 3.25, 0.43, 2.55, 0.50, 0.86, 0.44, {
		color = rgb(44, 118, 92),
		material = METAL,
	}, true)
	round(
		g,
		"CrossWarnPole",
		3.45,
		1.15,
		1.85,
		0.07,
		2.3,
		{ color = rgb(148, 152, 158), material = METAL }
	)
	Dress.box(g, "CrossWarnSign", 3.45, 2.18, 1.85, 0.54, 0.54, 0.04, { color = YELLOW })

	-- 4) 진입로 동측 단지안내판 + 소나무 2그루(거리뷰 dDrF3ghUox:172) ------------------------
	local dirFace = face(4.4, 11.2, -math.pi / 2)
	Dress.box(dirFace, "SeokmiDirFrame", 0, 1.50, 0, 1.95, 1.35, 0.14, {
		color = CHARCOAL,
		family = "metal_panel",
	}, true)
	for _, ux in { -0.82, 0.82 } do
		Dress.box(dirFace, "SeokmiDirLeg", ux, 0.80, 0, 0.12, 1.60, 0.14, {
			color = CHARCOAL,
			material = METAL,
		}, true)
	end
	Dress.sign(dirFace, 0, 1.52, 0.08, 1.76, 1.15, CHARCOAL, {
		{ text = "단지안내", color = rgb(228, 198, 124), y = 0.20, sy = 0.22 },
		{ text = "석미한아름아파트", color = WHITE, y = 0.48, sy = 0.28 },
		{ text = "101 · 102 · 103동", color = rgb(214, 218, 224), y = 0.78, sy = 0.22 },
	}, { lit = true })
	treeLocal("Tree_Pine", 4.8, 15.8, 8.8, 0.9)
	treeLocal("Tree_Pine", 4.6, 21.4, 7.6, 2.3)

	-- 5) 강남5길 변 101동 북측 현무암 조경석 둑 + 소나무 + 청록 버스승강장(거리뷰 a0-29L_rE9) ----
	--    버스승강장(b=40.25..43.75) 양옆으로 흙둑을 분할해 바닥·벤치 매몰과 자연석 간섭을 0건으로 차단한다.
	Dress.box(g, "SeokmiNorthBermSoilW", 25.025, 0.18, 1.35, 29.55, 0.36, 2.0, {
		color = rgb(104, 90, 74),
		material = Enum.Material.Ground,
	}, true)
	Dress.box(g, "SeokmiNorthBermSoilE", 45.975, 0.18, 1.35, 3.55, 0.36, 2.0, {
		color = rgb(104, 90, 74),
		material = Enum.Material.Ground,
	}, true)
	local rng = Random.new(10103)
	for i = 0, 17 do
		local bu = 11.2 + i * 2.05
		if bu >= 39.0 and bu <= 45.0 then
			continue
		end
		local ba = 0.95 + rng:NextNumber(-0.18, 0.22)
		local rock = Dress.box(
			g,
			"SeokmiBasaltRock",
			bu,
			0.38,
			ba,
			rng:NextNumber(0.95, 1.55),
			rng:NextNumber(0.55, 0.85),
			rng:NextNumber(0.68, 0.96),
			{ color = rgb(94, 92, 90), family = "slate_stone" },
			true
		)
		rock.CFrame *= CFrame.Angles(
			rng:NextNumber(-0.12, 0.12),
			rng:NextNumber(-0.35, 0.35),
			rng:NextNumber(-0.10, 0.10)
		)
	end
	treeLocal("Tree_Pine", 14.5, 2.1, 8.2, 0.5)
	treeLocal("Tree_Pine", 27.5, 2.2, 8.8, 1.9)
	treeLocal("Tree_Pine", 47.0, 2.1, 7.8, 3.1)

	-- 현대식 청록 버스승강장(석미한아름아파트, 북향 강남5길 대면, 보도 전방 ≥3.1m 및 LotE 완전 이격)
	local bus = face(42.0, 1.15, math.pi)
	Dress.box(bus, "BusShelterPad", 0, 0.08, 0, 3.5, 0.16, 1.35, GRANITE, true)
	for _, ux in { -1.48, 1.48 } do
		Dress.box(bus, "BusShelterPost", ux, 1.28, -0.45, 0.12, 2.40, 0.12, {
			color = SHELTER_BLUE,
			material = METAL,
		}, true)
	end
	Dress.box(bus, "BusShelterRoof", 0, 2.52, 0.05, 3.65, 0.14, 1.48, {
		color = SHELTER_BLUE,
		family = "metal_panel",
	})
	Dress.box(bus, "BusShelterGlass", 0, 1.32, -0.46, 2.84, 1.92, 0.04, {
		color = rgb(138, 168, 184),
		material = Enum.Material.Glass,
	})
	Dress.box(bus, "BusShelterBench", 0, 0.48, -0.14, 2.05, 0.09, 0.42, {
		color = rgb(124, 88, 56),
		material = Enum.Material.WoodPlanks,
	}, true)
	for _, ux in { -0.78, 0.78 } do
		Dress.box(bus, "BusBenchLeg", ux, 0.24, -0.14, 0.08, 0.42, 0.36, {
			color = CHARCOAL,
			material = METAL,
		})
	end
	Dress.sign(bus, 0, 2.52, 0.80, 2.6, 0.24, SHELTER_BLUE, {
		{ text = "석미한아름아파트", color = WHITE, sy = 0.82 },
	}, { lit = true })

	-- 6) 서측 강남1길 진입로(중앙 주차장 입구, 거리뷰 CAqlt4FQkC:82) 황·백 횡단보도 + 볼라드 ----
	local westGate = CFrame.new(V(-97.2, 0, 49.5) * SPM) * CFrame.Angles(0, math.rad(-70.4), 0)
	local westF: Dress.Face = { cf = westGate, width = 1, parent = out }
	local wY: { BasePart } = {}
	local wW: { BasePart } = {}
	for i = 0, 7 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(0.32, 0.024, 1.85) * SPM
		p.CFrame = westGate * CFrame.new(V(-1.75 + i * 0.50, 0.105, 0) * SPM)
		p.Parent = out
		if i % 2 == 0 then
			table.insert(wY, p)
		else
			table.insert(wW, p)
		end
	end
	local wyZ = Dress.weld(wY, "SeokmiWestZebraY", { color = YELLOW })
	wyZ.CanCollide = false
	wyZ.CastShadow = false
	local wwZ = Dress.weld(wW, "SeokmiWestZebraW", { color = WHITE })
	wwZ.CanCollide = false
	wwZ.CastShadow = false
	for _, side in { -3.45, 3.45 } do
		for _, az in { -0.85, 0.85 } do
			round(westF, "WestEntryBollard", side, 0.37, az, 0.15, 0.74, {
				color = if az < 0 then rgb(186, 56, 48) else CHARCOAL,
				material = METAL,
			})
		end
	end

	-- 7) 남측 강남1길 변 갈색 장식 철제 울타리(Dress.weld, x <= -18) ----
	local fStart = V(-64.5, 0, 102.6)
	local fEnd = V(-18.0, 0, 99.8)
	local fDelta = fEnd - fStart
	local fLen = fDelta.Magnitude
	local fYaw = math.atan2(-fDelta.Z, fDelta.X)
	local fFrame = CFrame.new(((fStart + fEnd) * 0.5) * SPM) * CFrame.Angles(0, fYaw, 0)
	local fFace: Dress.Face = { cf = fFrame, width = fLen, parent = out }
	Dress.box(fFace, "SouthFenceBase", 0, 0.19, 0, fLen, 0.38, 0.28, GRANITE, true)
	Dress.box(
		fFace,
		"SouthFenceCollider",
		0,
		0.90,
		0,
		fLen,
		1.05,
		0.14,
		{ color = BROWN_IRON },
		true
	).Transparency =
		1

	local PANEL_W = 2.4
	local fPieces: { BasePart } = {}
	local function addBar(sz: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sz * SPM
		p.Position = pos * SPM
		p.Parent = out
		table.insert(fPieces, p)
	end
	addBar(V(PANEL_W, 0.05, 0.05), V(0, 1.32, 0))
	addBar(V(PANEL_W, 0.05, 0.05), V(0, 0.50, 0))
	addBar(V(0.09, 1.08, 0.09), V(-PANEL_W * 0.5, 0.92, 0))
	for i = 1, 11 do
		addBar(V(0.032, 0.88, 0.032), V(-PANEL_W * 0.5 + i * PANEL_W / 12, 0.91, 0))
	end
	local fenceMesh, fenceCenter =
		Dress.weld(fPieces, "SeokmiSouthIronFence", { color = BROWN_IRON, material = METAL })
	local panelCount = math.floor(fLen / PANEL_W)
	for i = 0, panelCount - 1 do
		local uOff = -fLen * 0.5 + (i + 0.5) * PANEL_W
		local clone = fenceMesh:Clone()
		clone.CanCollide = false
		clone.CFrame = fFrame * CFrame.new(V(uOff, 0, 0) * SPM) * fenceCenter
		clone.Parent = out
	end
	fenceMesh:Destroy()

	-- 8) 102동·103동 북측 파란 반투명 지붕 자전거보관소(거리뷰 DU-1Pdm·ia8USZL, 건물·주차열·화단·놀이터 완전 이격) ----
	local bikeSpecs = {
		{ name = "102N", x = -42.0, z = 11.4, yaw = 5.8 },
		{ name = "103NW", x = -74.8, z = 65.8, yaw = 6.1 },
	}
	for _, bs in bikeSpecs do
		local bf: Dress.Face = {
			cf = CFrame.new(V(bs.x, 0, bs.z) * SPM) * CFrame.Angles(0, math.rad(bs.yaw), 0),
			width = 4.6,
			parent = out,
		}
		Dress.box(bf, "BikePad_" .. bs.name, 0, 0.06, 0, 4.6, 0.12, 1.9, GRANITE, true)
		for _, ux in { -2.05, 0, 2.05 } do
			Dress.box(bf, "BikePost_" .. bs.name, ux, 1.12, -0.72, 0.08, 2.12, 0.08, {
				color = rgb(146, 152, 158),
				material = METAL,
			}, true)
		end
		local roof = Dress.box(bf, "BikeCanopy_" .. bs.name, 0, 2.18, 0.04, 4.75, 0.07, 2.05, {
			color = rgb(78, 142, 204),
			material = Enum.Material.Glass,
		})
		roof.Transparency = 0.34
		roof.CFrame *= CFrame.Angles(math.rad(-7), 0, 0)
		local rackParts: { BasePart } = {}
		local baseBar = Instance.new("Part")
		baseBar.Anchored = true
		baseBar.Size = V(4.0, 0.06, 0.08) * SPM
		baseBar.CFrame = bf.cf * CFrame.new(V(0, 0.15, 0.20) * SPM)
		baseBar.Parent = out
		table.insert(rackParts, baseBar)
		for s = 1, 6 do
			local loop = Instance.new("Part")
			loop.Anchored = true
			loop.Size = V(0.05, 0.48, 0.56) * SPM
			loop.CFrame = bf.cf * CFrame.new(V(-1.75 + (s - 1) * 0.70, 0.38, 0.18) * SPM)
			loop.Parent = out
			table.insert(rackParts, loop)
		end
		local rackMesh = Dress.weld(rackParts, "BikeRack_" .. bs.name, {
			color = rgb(162, 168, 174),
			material = METAL,
		})
		rackMesh.CanCollide = false
	end

	return #out:GetChildren()
end
