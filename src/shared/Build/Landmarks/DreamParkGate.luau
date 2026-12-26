--!strict
-- 화성드림파크 북쪽 입구·출차벽·동측 강남8길 담장·소나무/벚나무 식재.
-- 근거: 네이버 거리뷰 2026-04 (9y0LjhqMmT·jYCAUbCZqE·Xo4CkXKvM0·1itg-Lu9QID·4noeitrhWm·0JDdR6DBrl·43C-RUdyIc).
-- 아치문이 아니라 낮은 돌 이름벽·흰 울타리·큰 소나무·5월 초록 벚나무가 있고,
-- 상가 뒤 출차 구간에는 조경석/출차벽과 둥근 녹색 지붕 자전거·분리수거 쉼터, 동측 강남8길은 쪼갠돌 옹벽+흰 피켓 울타리다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local STONE: Dress.Look = { color = rgb(196, 188, 180), family = "granite_panel" }
local RETAIN_STONE: Dress.Look = { color = rgb(176, 170, 162), family = "granite_panel" }
local SLATE_CAP: Dress.Look = { color = rgb(104, 104, 102), family = "slate_stone" }
local WHITE = rgb(236, 236, 230)
local YELLOW = rgb(226, 170, 44)
local GOLD = rgb(176, 142, 74)

local GONE = { "_DreamParkMainGate", "^SiteHedge", "^SitePlant" }

return function(district: Instance): number
	-- 진입로 한가운데, X = 동쪽, Z = 단지 안쪽(남)
	local base = CFrame.new(V(171.8, 0, 99) * SPM) * CFrame.Angles(0, math.rad(6.7), 0)
	local out = Instance.new("Folder")
	out.Name = "DreamParkGate"
	out.Parent = district

	local dpSite = district:FindFirstChild("Site_hwaseong_dream_park", true)
	local gone: { [Instance]: boolean } = {}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		-- 동측 강남8길의 비현실적 아치 동문(DreamParkEastGate)과 갈색 펜스를 제거하고 쪼갠돌+흰 피켓으로 교체
		if dpSite and d:IsDescendantOf(dpSite) then
			local wx = d.Position.X / SPM
			if
				string.find(d.Name, "^SiteGate")
				or string.find(d.Name, "^GateBarrier")
				or (string.find(d.Name, "^SiteFence") and wx > 244.5)
			then
				gone[d] = true
				continue
			end
		end
		local rel = base:PointToObjectSpace(d.Position) / SPM
		-- 105동 북쪽 경계는 돌담이 아니라 흰 울타리다
		if
			(string.find(d.Name, "^SiteStone") or string.find(d.Name, "^WallWeed"))
			and rel.X > 3
			and rel.X < 78
			and math.abs(rel.Z) < 5
		then
			gone[d] = true
		end
		if math.abs(rel.X) > 14 or math.abs(rel.Z) > 18 then
			continue
		end
		for _, p in GONE do
			if string.find(d.Name, p) then
				gone[d] = true
			end
		end
		if d.Name == "Trunk" and rel.X > 3 and rel.Z < 4 then
			gone[d.Parent :: Instance] = true
		end
	end
	for d in gone do
		d:Destroy()
	end

	local function face(b: number, a: number, yaw: number): Dress.Face
		return {
			cf = base * CFrame.new(V(b, 0, a) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 1,
			parent = out,
		}
	end
	local g = face(0, 0, 0)
	-- (b, a) 자리에 윗면 높이 top 인 상자
	local function box(
		name: string,
		b: number,
		a: number,
		top: number,
		s: Vector3,
		look: Dress.Look
	)
		return Dress.box(g, name, b, top - s.Y / 2, a, s.X, s.Y, s.Z, look, s.Y > 0.25)
	end
	local function round(
		name: string,
		b: number,
		y: number,
		a: number,
		d: number,
		h: number,
		look: Dress.Look
	)
		local p = Dress.box(g, name, b, y, a, h, d, d, look, true)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		return p
	end
	local function treeWorld(
		kind: string,
		wx: number,
		wz: number,
		h: number,
		yaw: number,
		species: string?
	)
		local placed = MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(wx, 0.2, wz),
				targetHeightM = h,
				yawRad = yaw,
				role = "SiteTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
		if placed and species then
			placed:SetAttribute("Species", species)
		end
	end
	local function tree(
		kind: string,
		b: number,
		a: number,
		h: number,
		yaw: number,
		species: string?
	)
		local w = base * (V(b, 0, a) * SPM) / SPM
		treeWorld(kind, w.X, w.Z, h, yaw, species)
	end

	-- 1) 이름벽: 돌판 벽과 오른쪽 문패 기둥, 왼쪽 검은 가로 홈 ------------------------
	local n = face(8.2, 0.4, math.pi)
	Dress.box(n, "NameWall", 0, 1.35, 0, 4.4, 1.9, 0.45, STONE, true)
	Dress.box(n, "NameWallCap", 0, 2.34, 0, 4.6, 0.1, 0.6, STONE)
	Dress.box(n, "NamePillar", 2.55, 1.4, 0, 0.6, 2.1, 0.7, STONE, true)
	for i = 0, 2 do
		Dress.box(n, "WallSlot", -1.75, 1.75 - i * 0.2, 0.23, 0.9, 0.09, 0.03, {
			color = rgb(44, 42, 44),
		})
	end
	Dress.sign(n, 0.35, 1.5, 0.25, 2.5, 0.95, nil, {
		{ text = "드림파크", color = GOLD, y = 0.32, sy = 0.56 },
		{ text = "Dream Park", color = GOLD, y = 0.78, sy = 0.3 },
	})
	Dress.sign(n, 0.35, 0.8, 0.25, 0.9, 0.3, nil, { { text = "화성", color = GOLD, sy = 0.9 } })
	-- 벽 아래 자연석
	local rng = Random.new(105)
	for i = 0, 10 do
		local s = rng:NextNumber(0.7, 1.15)
		local rock = Dress.box(
			g,
			"GardenRock",
			4.4 + i * 0.78,
			0.36,
			-0.75 + rng:NextNumber(-0.15, 0.15),
			s,
			rng:NextNumber(0.4, 0.62),
			0.7,
			{ color = rgb(104, 96, 90), material = Enum.Material.Slate },
			true
		)
		rock.CFrame *= CFrame.Angles(
			rng:NextNumber(-0.15, 0.15),
			rng:NextNumber(-0.4, 0.4),
			rng:NextNumber(-0.12, 0.12)
		)
	end
	box("GardenSoil", 8.6, 1.4, 0.4, V(9, 0.3, 3.6), {
		color = rgb(112, 92, 72),
		material = Enum.Material.Ground,
	})
	tree("Tree_Pine", 4.7, 0.9, 9.5, 0.7, "pine")
	tree("Tree_Pine", 14.5, 2.2, 8, 2.2, "pine")
	-- 5월 초 벚나무(SeasonSpec 2026-05-w1: 분홍 벚꽃 없음, 신록 활엽수)
	tree("Tree_Deciduous", 5.6, 9.5, 6.2, 1.1, "cherry")
	tree("Tree_Deciduous__2", 5.2, 15.5, 6.6, 2.6, "cherry")

	-- 2) 흰 철제 울타리(이름벽 동쪽 — SouthRoadEastStreet 가 23개 WhiteFence 를 북측 옹벽 위로 올림) ----
	local pieces: { BasePart } = {}
	local function wire(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = out
		table.insert(pieces, p)
	end
	local PANEL = 2.4
	wire(V(PANEL, 0.05, 0.05), V(0, 0.85, 0))
	wire(V(PANEL, 0.05, 0.05), V(0, 0.2, 0))
	wire(V(0.1, 1.15, 0.1), V(-PANEL / 2, 0.57, 0))
	for i = 1, 13 do
		wire(V(0.035, 0.95, 0.035), V(-PANEL / 2 + i * PANEL / 14, 0.55, 0))
	end
	local mesh, center = Dress.weld(pieces, "WhiteFence", { color = WHITE, material = METAL })
	for i = 0, 22 do
		local p = mesh:Clone()
		p.CFrame = base * CFrame.new(V(12.4 + i * PANEL, 0.3, -0.6) * SPM) * center
		p.Parent = out
	end
	mesh:Destroy()

	-- 3) 진입로: 노란 줄·흰 줄 횡단보도와 양쪽 가장자리 선 ---------------------------
	for i = 0, 11 do
		box("GateZebra", -2.75 + i * 0.5, 7.5, 0.215, V(0.3, 0.02, 2.6), {
			color = if i % 2 == 0 then YELLOW else WHITE,
		})
	end
	for _, a in { 6.05, 8.95 } do
		box("GateZebraEdge", 0, a, 0.215, V(6.1, 0.02, 0.14), { color = YELLOW })
	end
	-- 동쪽 보도: 벤치, 소화전, 단지 안내판
	Dress.box(g, "GardenBench", 3.9, 0.62, 9.6, 0.45, 0.08, 2.4, {
		color = rgb(112, 74, 50),
		material = Enum.Material.WoodPlanks,
	}, true)
	for _, a in { 8.7, 10.5 } do
		Dress.box(g, "BenchLeg", 3.9, 0.4, a, 0.4, 0.4, 0.12, { color = rgb(60, 58, 58) })
	end
	round("Hydrant", 3.9, 0.6, 6.3, 0.24, 0.75, { color = rgb(196, 40, 36), material = METAL })
	local board = face(3.95, 13.6, -math.pi / 2)
	Dress.box(board, "MapBoard", 0, 1.4, 0, 1.5, 1.1, 0.1, { color = rgb(214, 220, 222) }, true)
	for _, u in { -0.68, 0.68 } do
		Dress.box(board, "MapBoardLeg", u, 0.9, 0, 0.08, 1.8, 0.08, {
			color = rgb(120, 128, 132),
			material = METAL,
		})
	end
	Dress.sign(board, 0, 1.4, 0.07, 1.3, 0.9, rgb(64, 96, 128), {
		{ text = "단지 안내도", color = WHITE, y = 0.18, sy = 0.24 },
		{ text = "101  102  103  105\n106  107  108", color = WHITE, y = 0.62, sy = 0.5 },
	})

	-- 4) 상가 동쪽 벽 앞: 세로 간판, 공원등, 침엽수, 노란 꽃 화분 ---------------------
	local corner = face(-3.35, 1.95, math.pi)
	for _, yaw in { 0, math.pi } do
		local s: Dress.Face = { cf = corner.cf * CFrame.Angles(0, yaw, 0), width = 1, parent = out }
		Dress.sign(s, 0, 4.7, 0.08, 0.75, 2.4, rgb(244, 244, 240), {
			{ text = "팬더\n하우스", color = rgb(40, 40, 44), y = 0.5, sy = 0.5 },
		}, { lit = true })
	end
	local lamp: Dress.Look = { color = rgb(58, 74, 70), material = METAL }
	round("GardenLampPole", -3.3, 1.75, 6.2, 0.1, 3.3, lamp)
	Dress.box(g, "GardenLampArm", -3.05, 3.35, 6.2, 0.6, 0.06, 0.06, lamp)
	local globe = Dress.box(g, "GardenLampGlobe", -2.78, 3.1, 6.2, 0.34, 0.34, 0.34, {
		color = rgb(240, 236, 220),
	})
	globe.Shape = Enum.PartType.Ball
	for i, a in { 4.2, 7.6, 10.6 } do
		tree("Tree_Pine", -3.35, a, 2.8 + i * 0.3, i * 1.7)
	end
	for _, a in { 2.6, 4.0, 5.4 } do
		round("FlowerPot", -2.7, 0.35, a, 0.8, 0.45, {
			color = rgb(150, 92, 66),
			material = Enum.Material.Sandstone,
		})
		for k = 1, 9 do
			local t = k * math.pi * 2 / 9
			local dot = Dress.box(
				g,
				"Pansy",
				-2.7 + math.cos(t) * 0.26,
				0.62,
				a + math.sin(t) * 0.26,
				0.17,
				0.12,
				0.17,
				{ color = if k % 4 == 0 then rgb(240, 236, 220) else rgb(244, 200, 36) }
			)
			dot.Shape = Enum.PartType.Ball
		end
		local leaf = Dress.box(g, "PotLeaf", -2.7, 0.72, a, 0.4, 0.4, 0.4, {
			color = rgb(74, 108, 56),
			material = Enum.Material.LeafyGrass,
		})
		leaf.Shape = Enum.PartType.Ball
	end

	-- 5) 갈색 모임지붕 경비실 ---------------------------------------------------
	local h = face(-5.7, 15, math.pi / 2)
	Dress.box(h, "GuardWall", 0, 1.4, 0, 3.4, 2.6, 2.6, {
		color = rgb(224, 214, 200),
		material = Enum.Material.Plaster,
	}, true)
	Dress.box(h, "GuardWindow", 0.3, 1.75, 1.32, 2.2, 1.0, 0.04, {
		color = rgb(92, 120, 128),
		material = Enum.Material.Glass,
	})
	Dress.box(h, "GuardSill", 0.3, 1.2, 1.36, 2.4, 0.06, 0.14, { color = WHITE })
	for i = 0, 3 do
		Dress.box(h, "GuardRoof", 0, 2.76 + i * 0.17, 0, 4.2 - i, 0.18, 3.4 - i, {
			color = rgb(96, 66, 54),
			material = Enum.Material.Slate,
		})
	end
	Dress.sign(h, 0.3, 2.5, 1.33, 1.4, 0.26, nil, {
		{ text = "경비실", color = rgb(60, 60, 64), sy = 0.95 },
	})

	-- 6) 주차장 출차로 옹벽·조경석·녹색 곡면 지붕 자전거/분리수거 쉼터·동측 안내게시판 (거리뷰 1itg-Lu9·4noeitrh·Xo4CkXK) --
	-- 상가동(a<=9.3) 뒤편과 경비실(b=-5.7, a=15) 서측, LotA1(b<=-18.1, a=14.8..19.8) 및 서측 차로(a>=20.2) 완전 이격
	Dress.box(g, "ExitRetainingWall", -25.6, 0.48, 10.6, 36.2, 0.96, 0.42, RETAIN_STONE, true)
	Dress.box(g, "ExitRetainingCap", -25.6, 1.00, 10.6, 36.4, 0.09, 0.50, SLATE_CAP, true)
	-- 경비실 뒤쪽 출차 코너를 감싸는 직각 반환벽
	Dress.box(g, "ExitCornerWall", -8.0, 0.48, 14.2, 0.42, 0.96, 7.2, RETAIN_STONE, true)
	Dress.box(g, "ExitCornerCap", -8.0, 1.00, 14.2, 0.50, 0.09, 7.4, SLATE_CAP, true)
	-- 출차 커브 연석 + 황·흑 시선유도 볼라드
	Dress.box(
		g,
		"ExitCurb",
		-12.8,
		0.14,
		19.35,
		9.6,
		0.24,
		0.24,
		{ color = rgb(186, 182, 174), family = "granite_panel" },
		true
	)
	for i, bx in { -16.8, -13.2, -9.2 } do
		round("ExitBollard_" .. tostring(i), bx, 0.46, 19.35, 0.14, 0.72, {
			color = if i % 2 == 1 then YELLOW else rgb(52, 54, 58),
			material = METAL,
		})
	end
	-- 출차벽 발치 자연석 조경석(상가 뒤~코너)
	local exitRng = Random.new(106)
	for i = 0, 9 do
		local rock = Dress.box(
			g,
			"ExitRock",
			-16.8 + i * 0.92,
			0.34,
			11.25 + exitRng:NextNumber(-0.12, 0.12),
			exitRng:NextNumber(0.68, 1.05),
			exitRng:NextNumber(0.38, 0.58),
			0.66,
			{ color = rgb(112, 106, 98), material = Enum.Material.Slate },
			true
		)
		rock.CFrame *= CFrame.Angles(
			exitRng:NextNumber(-0.14, 0.14),
			exitRng:NextNumber(-0.4, 0.4),
			exitRng:NextNumber(-0.1, 0.1)
		)
	end

	-- 둥근 녹색 반투명 지붕 쉼터(자전거·분리수거: b=-12.6, a=15.0, LotA1/경비실/차로 3m 이상 이격)
	local sh = face(-12.6, 15.0, 0)
	local greenFrame: Dress.Look = { color = rgb(44, 82, 60), material = METAL }
	Dress.box(
		sh,
		"ExitShelterPad",
		0,
		0.06,
		0,
		5.2,
		0.12,
		2.4,
		{ color = rgb(168, 166, 160), family = "painted_concrete" },
		true
	)
	for _, sx in { -2.35, 0, 2.35 } do
		for _, sz in { -1.0, 1.0 } do
			Dress.box(sh, "ExitShelterPost", sx, 1.15, sz, 0.08, 2.2, 0.08, greenFrame, true)
		end
	end
	local canopyAngles = {
		{ dz = -0.82, y = 2.28, pitch = -0.34 },
		{ dz = -0.28, y = 2.46, pitch = -0.12 },
		{ dz = 0.28, y = 2.46, pitch = 0.12 },
		{ dz = 0.82, y = 2.28, pitch = 0.34 },
	}
	for idx, seg in canopyAngles do
		local panel = Dress.box(
			sh,
			"ExitShelterRoof_" .. tostring(idx),
			0,
			seg.y,
			seg.dz,
			5.4,
			0.05,
			0.64,
			{ color = rgb(48, 104, 72), material = Enum.Material.Glass }
		)
		panel.Transparency = 0.42
		panel.CFrame *= CFrame.Angles(seg.pitch, 0, 0)
	end
	for i, bc in { rgb(56, 118, 178), rgb(72, 134, 78), rgb(212, 168, 48) } do
		Dress.box(
			sh,
			"ExitShelterBin_" .. tostring(i),
			-1.4 + (i - 1) * 1.4,
			0.54,
			-0.1,
			0.72,
			0.88,
			0.68,
			{
				color = bc,
				material = Enum.Material.Plastic,
			},
			true
		)
	end

	-- 105동 서측 박공 앞 동측 보도: 쌍둥이 입주민 게시판 + 횡단보도 주의 표지판 (Xo4CkXKvM0:82)
	local notice = face(4.15, 19.6, -math.pi / 2)
	for _, nu in { -0.85, 0.85 } do
		Dress.box(notice, "NoticeBoard", nu, 1.45, 0, 1.45, 1.05, 0.09, {
			color = rgb(224, 232, 238),
			material = METAL,
		}, true)
		Dress.box(notice, "NoticeCap", nu, 2.02, 0, 1.56, 0.12, 0.18, {
			color = rgb(78, 118, 152),
			material = METAL,
		})
		for _, leg in { -0.62, 0.62 } do
			Dress.box(notice, "NoticeLeg", nu + leg, 0.92, 0, 0.06, 1.84, 0.06, {
				color = rgb(118, 126, 132),
				material = METAL,
			})
		end
		Dress.sign(notice, nu, 1.45, 0.06, 1.28, 0.86, rgb(242, 246, 250), {
			{ text = "화성드림파크 공지", color = rgb(44, 78, 118), y = 0.22, sy = 0.26 },
			{
				text = "단지 내 서행 20km\n보행자 우선",
				color = rgb(56, 62, 70),
				y = 0.66,
				sy = 0.44,
			},
		}, { lit = false })
	end
	round("CrossPost", 3.9, 1.35, 16.6, 0.08, 2.5, { color = rgb(144, 148, 152), material = METAL })
	local crossFace = face(3.9, 16.5, math.pi)
	Dress.sign(crossFace, 0, 2.35, 0.06, 0.56, 0.56, YELLOW, {
		{ text = "횡단\n주의", color = rgb(36, 36, 40), sy = 0.82 },
	}, { lit = false })

	-- 7) 동측 강남8길 경계: 쪼갠돌 옹벽 + 용접 흰 피켓 울타리 (0JDdR6D·43C-RUdy·Bck60F-U) ---
	local picketProto, picketCenter = Dress.picketPanel(out)
	local eastRuns = {
		{ a = V(246.5, 0, 96.0), b = V(255.0, 0, 172.0) },
		{ a = V(256.5, 0, 184.0), b = V(261.0, 0, 227.0) },
		{ a = V(262.5, 0, 240.0), b = V(266.0, 0, 276.0) },
	}
	for runIdx, run in eastRuns do
		local delta = run.b - run.a
		local len = delta.Magnitude
		local mid = (run.a + run.b) * 0.5
		local yaw = math.atan2(-delta.Z, delta.X)
		local rf: Dress.Face = {
			cf = CFrame.new(mid * SPM) * CFrame.Angles(0, yaw, 0),
			width = len,
			parent = out,
		}
		Dress.box(
			rf,
			"EastRetainWall_" .. tostring(runIdx),
			0,
			0.44,
			0,
			len,
			0.88,
			0.36,
			RETAIN_STONE,
			true
		)
		Dress.box(
			rf,
			"EastRetainCap_" .. tostring(runIdx),
			0,
			0.92,
			0,
			len + 0.1,
			0.09,
			0.44,
			SLATE_CAP,
			true
		)
		local step = Dress.PICKET_PANEL
		local count = math.max(1, math.ceil(len / step))
		for i = 0, count - 1 do
			local u = if count == 1
				then 0
				else (-len / 2 + step / 2) + i * ((len - step) / (count - 1))
			local clone = picketProto:Clone()
			clone.Name = "EastWhitePicket"
			clone.CFrame = rf.cf * CFrame.new(V(u, 0.94, 0) * SPM) * picketCenter
			clone.Parent = out
		end
	end
	picketProto:Destroy()

	-- 8) 소나무(Tree_Pine) 및 5월 초록 벚나무(Tree_Deciduous, Species="cherry") 보강 식재 ---
	-- 출차벽·진입축 소나무
	tree("Tree_Pine", -9.4, 11.8, 8.4, 0.4, "pine")
	tree("Tree_Pine", -16.2, 11.7, 9.0, 1.9, "pine")
	tree("Tree_Pine", -25.0, 11.7, 8.2, 3.1, "pine")
	tree("Tree_Pine", -35.5, 11.7, 8.6, 4.7, "pine")
	-- 진입축·출차벽·중정 5월 초록 벚나무(분홍 벚꽃 없음)
	tree("Tree_Deciduous", 5.4, 24.5, 7.0, 0.9, "cherry")
	tree("Tree_Deciduous__2", 5.6, 28.6, 6.8, 2.3, "cherry")
	tree("Tree_Deciduous", -11.5, 27.2, 7.2, 3.8, "cherry")
	tree("Tree_Deciduous__2", -18.5, 27.6, 6.8, 5.1, "cherry")
	tree("Tree_Deciduous", -30.5, 11.7, 6.6, 1.4, "cherry")
	tree("Tree_Deciduous__2", -41.5, 11.7, 6.8, 4.2, "cherry")
	-- 동측 강남8길 완충 녹지대 소나무·벚나무 (EastRetainWall 서쪽 단지 내부 >=2.0m, 105~108동 이격)
	treeWorld("Tree_Pine", 245.5, 108.0, 9.0, 0.6, "pine")
	treeWorld("Tree_Deciduous", 249.2, 138.0, 7.0, 2.1, "cherry")
	treeWorld("Tree_Pine", 251.8, 162.0, 8.6, 3.5, "pine")
	treeWorld("Tree_Deciduous__2", 255.8, 198.0, 7.2, 1.2, "cherry")
	treeWorld("Tree_Pine", 258.0, 219.0, 8.8, 4.6, "pine")
	treeWorld("Tree_Deciduous", 261.6, 255.0, 7.0, 2.8, "cherry")
	return 1
end
