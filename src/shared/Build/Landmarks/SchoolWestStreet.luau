--!strict
-- 강남5길 서측 지선(학교 서쪽 길, SchoolWest).
-- 근거: 네이버 거리뷰 2026-04-10 (Y8WkjWyLvA·JSHA_tWwO2·ILju4liKcv·U3XaIj8X8i·C1-vL7SAWy·
-- 6-nTApHXmx·ufD-6_QZUz·nXSWArdKYh·2ceZJRhQHx·2UkZjxxr9L·rTGrIulIFH·Mhqn7rlehv·F56ORNkPRY·
-- t7Ua4gf2FZ·3WiEQi1cAE·_c554hqX4F·OlskaKQW18).
-- 일방통행(북행) 적색 어린이보호구역 도로, 양측 황색 복선과 곡선형 스테인리스 방호울타리,
-- 동쪽(학교) 흰 말뚝 담·소나무·남측 빈터 초록 메시 담, 서쪽(석미한아름) 조경석 사면·계단·갈색 장식 철제 담.
-- 보행자 단차 규칙(0.45m)에 따라 보도는 낮추지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete

local YELLOW = rgb(222, 174, 46)
local WHITE = rgb(234, 234, 228)
local RED_ROAD = rgb(118, 52, 48)
local WEAR_GRAY = rgb(98, 96, 94)

local NORTH, SOUTH = -82, 76

local ROAD_OUT = {
	"^SchoolZone",
	"^EdgeLine",
	"^GuardRail",
	"^Crosswalk",
	"^StopLine",
	"^Speed30",
	"^SpeedBump",
}
local FURN_OUT = {
	"^Signal",
	"^PedSignal",
	"^Hydrant",
	"^TrashBin",
	"^Bollard",
	"^SchoolOrb",
	"^SchoolGuardRail",
	"^StreetSign",
	"^SchoolSign",
	"^CrossingSign",
	"^CctvSign",
}
local SITE_OUT = {
	"^SiteFence",
	"^SiteStone",
	"^SiteHedge",
	"^SitePlanting",
	"^SitePlanter",
	"^WallWeed",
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
		if st.name == "SchoolWest" then
			f = CFrame.new(st.x * SPM, 0, st.zCenter * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	local street = district:FindFirstChild("SchoolWest", true)
	if not f or not street then
		return 0
	end
	local base = f
	local out = Instance.new("Folder")
	out.Name = "SchoolWestStreet"
	out.Parent = district

	-- (b, a): b = 길 중심에서 동쪽(+), a = 길 중심(z=24.7)에서 남쪽(+), top = 윗면 높이(m)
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
	local function placeTree(kind: string, b: number, a: number, y: number, h: number, yaw: number)
		local w = base * (V(b, 0, a) * SPM) / SPM
		MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(w.X, y, w.Z),
				targetHeightM = h,
				yawRad = yaw,
				role = "WestStreetTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	-- 0) 실물에 없거나 도로를 침범하는 기존 부품 정리(보도 높이 0.45m 는 건드리지 않는다) ------
	local removed = 0
	local gone: { Instance } = {}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		local rel = base:PointToObjectSpace(d.Position) / SPM
		if rel.Z < NORTH - 6 or rel.Z > SOUTH + 6 or rel.X < -14 or rel.X > 12 then
			continue
		end
		local parent = d.Parent :: Instance
		local owner = parent.Name
		local span = rel.Z >= NORTH and rel.Z <= SOUTH
		if owner == "SchoolWest" or string.find(owner, "SchoolWest$") then
			if span and hit(d.Name, ROAD_OUT) then
				table.insert(gone, d)
			elseif span and d.Name == "Sidewalk" then
				-- 실물 회색 인터로킹 블록 보도 톤만 맞추고 높이는 0.45m 그대로 유지
				d.Color = rgb(116, 120, 126)
			end
		elseif owner == "StreetFurniture_SchoolWest" then
			if span and hit(d.Name, FURN_OUT) then
				table.insert(gone, d)
			end
		elseif owner == "안동강남초등학교" then
			-- 학교 서쪽 기존 담장(b≈7.2)만 걷고 보도 바로 뒤(b=4.25)에 실물 위치 말뚝 담을 세운다
			if
				rel.X > 5.5
				and rel.X < 8.6
				and rel.Z > -78
				and rel.Z < 38
				and string.find(d.Name, "^Fence")
			then
				table.insert(gone, d)
			end
		elseif rel.X > -9.0 and rel.X < 4.4 and span and hit(d.Name, SITE_OUT) then
			-- 기울기가 어긋나 SchoolWest 도로를 가로지르는 석미한아름 기존 동측 담·화단 정리
			table.insert(gone, d)
		elseif span and math.abs(rel.X) < 5.2 and owner == "Roadside" then
			if hit(d.Name, { "^Bollard", "^Tree", "^TrunkCollider" }) then
				table.insert(gone, d)
			end
		end
	end
	for _, d in gone do
		if d.Parent then
			d:Destroy()
			removed += 1
		end
	end
	for _, d in district:GetDescendants() do
		if d:IsA("Model") and string.find(d.Name, "^Tree_") and not d:IsDescendantOf(out) then
			local rel = base:PointToObjectSpace(d:GetPivot().Position) / SPM
			if rel.Z > NORTH and rel.Z < SOUTH and rel.X > -5.5 and rel.X < 5.0 then
				d:Destroy()
			end
		end
	end

	-- 1) 노면 포장·표시(일방 북행 적색 보호구역 + 양측 황색 복선 + 횡단보도·과속방지턱) -----------
	local PAINT = CONCRETE
	local function paint(
		name: string,
		b: number,
		a: number,
		w: number,
		l: number,
		color: Color3,
		top: number?
	): Part
		return flat(box(name, b, a, top or 0.222, V(w, 0.02, l), color, PAINT))
	end
	local function redSpan(a0: number, a1: number, b0: number?, b1: number?)
		local x0, x1 = b0 or -2.02, b1 or 2.02
		flat(
			box(
				"RedPave",
				(x0 + x1) / 2,
				(a0 + a1) / 2,
				0.212,
				V(x1 - x0, 0.018, a1 - a0),
				RED_ROAD,
				Enum.Material.Asphalt,
				"StreetSchoolZoneRed"
			)
		)
	end
	-- 북쪽 강남5길 어귀 ~ 남쪽 횡단보도까지 적색 포장 (SchoolSouth 중심선 a=41.40, 차도 38.4..44.4)
	redSpan(-81.5, -72.0, -3.6, 3.6)
	redSpan(-72.0, 36.5)
	redSpan(36.5, 45.0, -2.5, 5.2) -- SchoolSouth T자 교차부 적색 포장
	redSpan(45.0, 66.5)
	-- 적색 포장 중앙 바퀴 마모 회색 띠(거리뷰 전 구간 공통 특징)
	for _, r in { { -70, -62 }, { -57, -45 }, { -39, -25 }, { -18, 26 }, { 50, 63 } } do
		local w = flat(
			box(
				"CenterWear",
				0,
				(r[1] + r[2]) / 2,
				0.216,
				V(0.56, 0.012, r[2] - r[1]),
				WEAR_GRAY,
				Enum.Material.Asphalt
			)
		)
		w.Transparency = 0.28
	end

	-- 양측 황색 복선(주정차금지선): 서측은 연속, 동측은 SchoolSouth 교차부(36.5..45.3)만 끊김
	for _, off in { 2.08, 2.28 } do
		paint("DoubleYellow", -off, (-74 + 75.0) / 2, 0.1, 75.0 - -74, YELLOW)
		for _, r in { { -74, 36.5 }, { 45.3, 75.0 } } do
			paint("DoubleYellow", off, (r[1] + r[2]) / 2, 0.1, r[2] - r[1], YELLOW)
		end
	end

	-- 노면 글자 SurfaceGui(TextScaled 100px 제한 대응: 캔버스 높이 104 근처 유지)
	local function roadText(
		name: string,
		b: number,
		a: number,
		w: number,
		l: number,
		southFacing: boolean,
		text: string,
		color: Color3,
		bgColor: Color3?
	)
		local p = paint(name, b, a, l, w, bgColor or color, 0.232)
		p.Transparency = if bgColor then 0 else 1
		p.CFrame *= CFrame.Angles(0, if southFacing then -math.pi / 2 else math.pi / 2, 0)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Top
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(math.max(104, math.floor(w / math.max(l, 0.4) * 104)), 104)
		g.LightInfluence = 1
		g.MaxDistance = 260
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(0.96, 0.96)
		lbl.Position = UDim2.fromScale(0.02, 0.02)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextScaled = true
		lbl.TextColor3 = color
		lbl.Font = Enum.Font.GothamBlack
		lbl.Parent = g
		g.Parent = p
	end

	-- 북단 진입금지(남행 차량 경고) + 북단 황색 횡단보도
	roadText("NoEntryText", 0, -79.2, 3.6, 1.35, true, "진입금지", WHITE, nil)
	for i = 0, 4 do
		paint("NorthZebra", -1.7 + i * 0.85, -75.2, 0.48, 3.2, YELLOW, 0.228)
	end

	-- 고원식 황/백 과속방지턱 횡단보도 4개소(거리뷰 위치 실측)
	local function humpCrosswalk(a: number, alternating: boolean)
		for i = 0, 5 do
			local col = if alternating and i % 2 == 1 then WHITE else YELLOW
			paint("HumpZebra", -1.75 + i * 0.7, a, 0.44, 3.2, col, 0.228)
		end
		for _, da in { -2.05, 2.05 } do
			for i = 0, 3 do
				paint("HumpTick", -1.5 + i * 1.0, a + da, 0.34, 0.42, WHITE, 0.226).CFrame *= CFrame.Angles(
					0,
					math.pi / 4,
					0
				)
			end
		end
	end
	humpCrosswalk(-60.5, true) -- 서측 교문 북쪽
	humpCrosswalk(-42.5, false) -- 중간 황색 횡단보도
	humpCrosswalk(-22.0, true) -- 둥근 창(서관) 앞
	humpCrosswalk(47.8, false) -- SchoolSouth 교차로 남쪽(a=45.3 이남)
	humpCrosswalk(65.5, true) -- 남단(강남1길 진입부)

	-- SchoolSouth 동쪽 어귀 흰색 횡단보도(a=41.40 중심, 39.2..43.2, F56ORNkPRY89 사진 확인)
	for i = 0, 4 do
		paint("SouthBranchZebra", 4.7, 39.2 + i * 1.0, 2.8, 0.48, WHITE, 0.228)
	end

	-- 횡단보도 예고 흰 마름모(a=-32.5, 6-nTApHXmx 사진)
	local hw, hl = 0.65, 1.75
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			local d = paint(
				"Diamond",
				s * hw / 2,
				-32.5 + t * hl / 2,
				0.15,
				math.sqrt(hw * hw + hl * hl) + 0.05,
				WHITE,
				0.226
			)
			d.CFrame *= CFrame.Angles(0, -s * t * math.atan2(hw, hl), 0)
		end
	end

	-- 남측 어린이보호구역 기점 노면 표기(SchoolSouth 북단 a=36.5 직전: 북행 진입부 기점 → 보호구역 → 어린이)
	paint("StartBox", 0, 34.4, 2.2, 1.15, YELLOW, 0.225)
	paint("StartBoxInner", 0, 34.4, 1.92, 0.88, RED_ROAD, 0.227)
	roadText("StartBoxText", 0, 34.4, 1.7, 0.72, false, "기 점", YELLOW, nil)
	roadText("ZoneText1", 0, 29.2, 2.6, 1.45, false, "어린이", WHITE, nil)
	roadText("ZoneText2", 0, 31.8, 2.8, 1.45, false, "보호구역", WHITE, nil)

	-- 남단 일방통행 북행 화살표(OlskaKQW18 사진 확인)
	paint("OneWayShaft", 0, 72.5, 0.22, 3.8, WHITE, 0.226)
	roadText("OneWayHead", 0, 70.1, 1.15, 1.25, false, "▲", WHITE, nil)

	-- 2) 양측 곡선형 스테인리스 보행자 방호울타리(한 칸 용접 후 복제) -------------------------
	local RAIL_LEN = 2.2
	local steel: Dress.Look = { color = rgb(192, 198, 204), material = METAL, reflect = 0.16 }
	local rPieces: { BasePart } = {}
	local function rPiece(size: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Parent = out
		table.insert(rPieces, p)
	end
	-- 양쪽 수직 지주 + 하단 레일 + 아치형 상단 레일 + 세로살 5개
	rPiece(V(0.065, 0.94, 0.065), CFrame.new(-RAIL_LEN / 2, 0.47, 0))
	rPiece(V(RAIL_LEN, 0.045, 0.045), CFrame.new(0, 0.24, 0))
	local archSegs = 6
	for i = 0, archSegs - 1 do
		local t0, t1 = i / archSegs, (i + 1) / archSegs
		local x0, x1 = (t0 - 0.5) * RAIL_LEN, (t1 - 0.5) * RAIL_LEN
		local y0, y1 = 0.78 + math.sin(t0 * math.pi) * 0.16, 0.78 + math.sin(t1 * math.pi) * 0.16
		rPiece(
			V(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.02, 0.05, 0.05),
			CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, 0)
				* CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0))
		)
	end
	for i = 1, 5 do
		local ux = -RAIL_LEN / 2 + i * RAIL_LEN / 6
		local topH = 0.78 + math.sin(i / 6 * math.pi) * 0.16
		rPiece(V(0.03, topH - 0.24, 0.03), CFrame.new(ux, (topH + 0.24) / 2, 0))
	end
	local railUnion, railCenter = Dress.weld(rPieces, "WaveGuardRail", steel)

	local function placeRails(bSide: number, spans: { { number } })
		for _, sp in spans do
			local a = sp[1] + RAIL_LEN / 2
			while a <= sp[2] - RAIL_LEN / 2 + 0.2 do
				local c = railUnion:Clone()
				c.CFrame = base
					* CFrame.new(V(bSide, 0.45, a) * SPM)
					* CFrame.Angles(0, math.pi / 2, 0)
					* railCenter
				c.CanCollide = true
				c.Parent = out
				a += RAIL_LEN
			end
		end
	end
	-- 동쪽 보도 연석(학교 서문·횡단보도·SchoolSouth 교차로 개구)
	placeRails(2.78, {
		{ -72.0, -63.0 },
		{ -57.5, -45.0 },
		{ -40.0, -24.5 },
		{ -19.5, 35.8 },
	})
	-- 서쪽 보도 연석(횡단보도·계단·교차로 개구)
	placeRails(-2.78, {
		{ -72.0, -63.0 },
		{ -57.5, -45.0 },
		{ -40.0, -24.5 },
		{ -19.5, 45.0 },
		{ 50.5, 63.0 },
	})
	railUnion:Destroy()

	-- 3) 동쪽(학교 측): 흰 말뚝 담 + 소나무/활엽수 + 모서리 생울타리 + 남쪽 빈터 초록 메시 담 ---
	local panel, pCenter = Dress.picketPanel(out)
	local PL = Dress.PICKET_PANEL
	local function picketRun(a0: number, a1: number, kerbH: number)
		local len = a1 - a0
		box(
			"SchoolWestKerb",
			4.25,
			(a0 + a1) / 2,
			kerbH,
			V(0.28, kerbH, len),
			rgb(164, 162, 156),
			CONCRETE
		)
		local a = a0 + PL / 2
		while a <= a1 - PL / 2 + 0.3 do
			local c = panel:Clone()
			c.CFrame = base
				* CFrame.new(V(4.25, kerbH - 0.04, a) * SPM)
				* CFrame.Angles(0, -math.pi / 2, 0)
				* pCenter
			c.Parent = out
			a += PL
		end
	end
	-- 북단 경사 옹벽 구간(-75..-60), 서문(-58..-49)은 B5 교문 자리를 위해 비워 두고 SchoolSouth 담(36.5) 직전까지 연속
	picketRun(-75.0, -58.5, 0.85)
	picketRun(-48.5, 36.0, 0.56)
	panel:Destroy()

	-- 학교 북서 모서리 황색 삼각 볼라드(Y8WkjWyLvA·JSHA_tWwO2 사진 확인)
	local triBase =
		box("CornerTriBase", 4.5, -75.5, 0.55, V(0.24, 0.14, 1.1), rgb(44, 46, 50), METAL)
	triBase.CanCollide = true
	for _, s in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name = "CornerTri"
		w.Anchored = true
		w.CanTouch = false
		w.Color = YELLOW
		w.Material = Enum.Material.SmoothPlastic
		w.Size = V(0.18, 1.25, 0.52) * SPM
		w.CFrame = base
			* CFrame.new(V(4.5, 1.18, -75.5 + s * 0.26) * SPM)
			* CFrame.Angles(0, if s == -1 then 0 else math.pi, 0)
		w.Parent = out
	end

	-- 학교 서쪽 담 안쪽 수목(소나무 + 5월 활엽수) 및 남서 모서리 생울타리
	for i, a in { -37, -32.5, -28, 17, 22, 27, 32 } do
		placeTree("Tree_Pine", 5.5 + (i % 2) * 0.4, a, 0.2, 6.2 + (i % 3) * 0.8, i * 1.4)
	end
	for i, a in { -22, -16, -1, 7.5 } do
		placeTree("Tree_Deciduous", 5.4, a, 0.2, 5.2 + (i % 2) * 0.9, i * 2.1)
	end
	box(
		"CornerHedgeSoil",
		5.6,
		33.4,
		0.48,
		V(2.4, 0.3, 6.0),
		rgb(104, 86, 66),
		Enum.Material.Ground
	)
	for i = 0, 3 do
		local bush = box(
			"CornerHedge",
			5.4,
			31.1 + i * 1.5,
			1.15,
			V(1.6, 0.95, 1.6),
			rgb(64, 108, 48),
			Enum.Material.LeafyGrass
		)
		local sp = Instance.new("SpecialMesh")
		sp.MeshType = Enum.MeshType.Sphere
		sp.Parent = bush
	end

	-- 남서 모서리 교차로 표지주(SchoolSouth 북서 모서리 a=36.8): 파란 도로명판 '강남1길'(양면) + 노란 CCTV 함체
	local poleA, poleB = 36.8, 3.65
	local signPole =
		box("CornerSignPole", poleB, poleA, 2.65, V(4.4, 0.14, 0.14), rgb(138, 142, 148), METAL)
	signPole.Shape = Enum.PartType.Cylinder
	signPole.CFrame = base
		* CFrame.new(V(poleB, 2.65, poleA) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	for _, yaw in { -math.pi / 2, math.pi / 2 } do
		Dress.sign(face(poleB, poleA, yaw), 0, 3.6, 0.1, 1.45, 0.34, rgb(28, 62, 128), {
			{ text = "강남1길\nGangnam 1-gil", color = WHITE, sy = 0.84 },
		})
	end
	box("CctvBox", poleB - 0.18, poleA, 2.35, V(0.28, 0.48, 0.34), rgb(228, 178, 38), METAL)

	-- SchoolSouth 남쪽 동측 빈터(3WiEQi1cAE·_c554hqX4F 사진): 자갈 바닥 + 초록 메시 담 + 주차 차량 3대
	-- 북단 a=45.8(SchoolSouth 남측 보도 45.3 이남), 남단 a=63.8(강남1길 98-24 a≈65.0 이북)로 이격 확보.
	box(
		"SouthLotGravel",
		8.8,
		54.8,
		0.22,
		V(9.4, 0.18, 18.0),
		rgb(186, 178, 162),
		Enum.Material.Pebble
	)
	local green: Dress.Look = { color = rgb(44, 142, 82), material = METAL }
	local M_LEN = 2.4
	local mPieces: { BasePart } = {}
	local function mp(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = out
		table.insert(mPieces, p)
	end
	mp(V(M_LEN, 0.045, 0.045), V(0, 1.2, 0))
	mp(V(M_LEN, 0.04, 0.04), V(0, 0.14, 0))
	mp(V(0.07, 1.32, 0.07), V(-M_LEN / 2, 0.66, 0))
	for i = 1, 11 do
		mp(V(0.025, 1.06, 0.025), V(-M_LEN / 2 + i * M_LEN / 12, 0.67, 0))
	end
	local meshU, meshCenter = Dress.weld(mPieces, "LotGreenMesh", green)
	for i = 0, 6 do
		local c = meshU:Clone()
		c.CFrame = base
			* CFrame.new(V(4.15, 0.25, 48.2 + i * M_LEN) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
			* meshCenter
		c.CanCollide = true
		c.Parent = out
	end
	for i = 0, 3 do
		local c = meshU:Clone()
		c.CFrame = base * CFrame.new(V(5.35 + i * M_LEN, 0.25, 63.8) * SPM) * meshCenter
		c.CanCollide = true
		c.Parent = out
	end
	meshU:Destroy()

	-- 동측 남단 보도 검은 볼라드(SchoolSouth 남측 보도 a>=46.0, t7Ua4gf2FZ·_c554hqX4F 사진 확인)
	for _, a in { 46.2, 52.0, 58.5, 65.8 } do
		local post = box("BlackBollard", 3.15, a, 0.86, V(0.82, 0.16, 0.16), rgb(36, 38, 42), METAL)
		post.Shape = Enum.PartType.Cylinder
		post.CFrame = base * CFrame.new(V(3.15, 0.86, a) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		flat(box("BollardBand", 3.15, a, 1.12, V(0.17, 0.05, 0.17), WHITE))
	end

	-- 빈터 안 세워 둔 차 3대(차도·보도 밖)
	local kinds: { Vehicles.VehicleKind } = { "sedan", "suv", "sedan" }
	for i, at in { { 7.6, 51.5, 1 }, { 7.8, 56.8, -1 }, { 10.8, 54.0, 1 } } do
		local pos = base * (V(at[1], 0.22, at[2]) * SPM)
		local dir = base:VectorToWorldSpace(V(at[3], 0, 0))
		Vehicles.parkedVehicle(kinds[i], 205 + i * 19, CFrame.lookAt(pos, pos + dir), out, 3)
	end

	-- 4) 서쪽(석미한아름 측): 북부 조경석 사면·계단 + 남부 갈색 장식 철제 담 + 소나무 열 ----
	local rng = Random.new(2026)
	-- 북부 조경석 사면(a = -76 .. +6, b = -4.2 .. -7.8)
	box(
		"WestSlopeSoil",
		-6.0,
		-35.0,
		0.85,
		V(3.8, 0.9, 82.0),
		rgb(96, 82, 66),
		Enum.Material.Ground
	)
	for a = -74, 5, 2.3 do
		if math.abs(a - -55.0) < 2.2 then
			continue -- 계단 자리 비움
		end
		local rock = box(
			"SlopeRock",
			-5.05 + rng:NextNumber(-0.3, 0.2),
			a + rng:NextNumber(-0.4, 0.4),
			0.85 + rng:NextNumber(0, 0.32),
			V(rng:NextNumber(0.65, 1.05), rng:NextNumber(0.55, 0.85), rng:NextNumber(0.75, 1.25)),
			rgb(78, 76, 74),
			Enum.Material.Slate
		)
		rock.CFrame *= CFrame.Angles(
			rng:NextNumber(-0.15, 0.15),
			rng:NextNumber(0, 3.14),
			rng:NextNumber(-0.1, 0.1)
		)
		if rng:NextNumber() < 0.72 then
			local shrub = box(
				"SlopeShrub",
				-5.6 + rng:NextNumber(-0.6, 0.6),
				a + rng:NextNumber(-0.6, 0.6),
				1.35 + rng:NextNumber(0, 0.35),
				V(rng:NextNumber(0.85, 1.35), rng:NextNumber(0.6, 0.9), rng:NextNumber(0.85, 1.35)),
				if rng:NextNumber() < 0.2 then rgb(186, 102, 138) else rgb(66, 102, 48),
				Enum.Material.LeafyGrass
			)
			local sMesh = Instance.new("SpecialMesh")
			sMesh.MeshType = Enum.MeshType.Sphere
			sMesh.Parent = shrub
		end
	end

	-- 석미한아름 북부 보행 계단(a = -55, C1-vL7SAWyy 사진 확인)
	for i = 0, 8 do
		box(
			"AptStep",
			-4.35 - i * 0.38,
			-55.0,
			0.52 + i * 0.18,
			V(0.4, 0.2, 2.1),
			rgb(138, 136, 132),
			Enum.Material.Granite
		)
	end
	for _, da in { -1.02, 1.02 } do
		local rail = box(
			"StepHandrail",
			-5.85,
			-55.0 + da,
			2.08,
			V(3.4, 0.06, 0.06),
			rgb(188, 192, 196),
			METAL
		)
		rail.CFrame *= CFrame.Angles(0, 0, -0.44)
		for _, k in { 0, 1 } do
			box(
				"StepRailPost",
				-4.4 - k * 2.9,
				-55.0 + da,
				1.3 + k * 1.4,
				V(0.06, 0.9, 0.06),
				rgb(188, 192, 196),
				METAL
			)
		end
	end

	-- 남부 갈색 장식 철제 담(a = +8 .. +72, b = -4.25, 한 칸 용접 후 복제)
	local brown: Dress.Look = { color = rgb(78, 50, 38), material = METAL }
	local B_LEN = 2.4
	local bPieces: { BasePart } = {}
	local function bp(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = out
		table.insert(bPieces, p)
	end
	bp(V(B_LEN, 0.05, 0.05), V(0, 1.24, 0))
	bp(V(B_LEN, 0.045, 0.045), V(0, 0.98, 0))
	bp(V(B_LEN, 0.045, 0.045), V(0, 0.14, 0))
	bp(V(0.08, 1.38, 0.08), V(-B_LEN / 2, 0.69, 0))
	for i = 1, 13 do
		bp(V(0.028, 1.1, 0.028), V(-B_LEN / 2 + i * B_LEN / 14, 0.69, 0))
	end
	local brownU, brownCenter = Dress.weld(bPieces, "SeokmiBrownFence", brown)
	for _, sp in { { 8.0, 52.8 }, { 55.4, 72.0 } } do
		box(
			"BrownFenceKerb",
			-4.25,
			(sp[1] + sp[2]) / 2,
			0.56,
			V(0.24, 0.36, sp[2] - sp[1]),
			rgb(154, 152, 146),
			CONCRETE
		)
		local a = sp[1] + B_LEN / 2
		while a <= sp[2] - B_LEN / 2 + 0.25 do
			local c = brownU:Clone()
			c.CFrame = base
				* CFrame.new(V(-4.25, 0.52, a) * SPM)
				* CFrame.Angles(0, math.pi / 2, 0)
				* brownCenter
			c.CanCollide = true
			c.Parent = out
			a += B_LEN
		end
	end
	brownU:Destroy()

	-- 석미한아름 남측 보행 출입 아치문(a = 54.1, 3WiEQi1cAE:262 사진 확인)
	for _, da in { -1.15, 1.15 } do
		box("AptArchPost", -4.25, 54.1 + da, 2.05, V(0.07, 1.65, 0.07), rgb(188, 192, 196), METAL)
	end
	for i = 0, 5 do
		local t0, t1 = math.pi * i / 6, math.pi * (i + 1) / 6
		local z0, y0 = -math.cos(t0) * 1.15, 2.05 + math.sin(t0) * 0.65
		local z1, y1 = -math.cos(t1) * 1.15, 2.05 + math.sin(t1) * 0.65
		local seg = box(
			"AptArchTop",
			-4.25,
			54.1 + (z0 + z1) / 2,
			(y0 + y1) / 2 + 0.03,
			V(0.07, 0.06, math.sqrt((z1 - z0) ^ 2 + (y1 - y0) ^ 2) + 0.03),
			rgb(188, 192, 196),
			METAL
		)
		seg.CFrame *= CFrame.Angles(math.atan2(y1 - y0, z1 - z0), 0, 0)
	end

	-- 서쪽 경계 수목 열(소나무·측백·활엽수, 거리뷰 전 구간 밀집 배치)
	for i, a in { -70, -61, -48, -40, -31, -22, -12, -3, 5, 14, 23, 32, 41, 50, 60, 69 } do
		local kind = if i % 4 == 0 then "Tree_Deciduous" else "Tree_Pine"
		placeTree(
			kind,
			-5.8 - (i % 2) * 0.6,
			a,
			if a < 7 then 0.8 else 0.25,
			6.8 + (i % 3) * 0.9,
			i * 1.7
		)
	end

	-- 5) 북단 진입금지 표지 + 횡단보도 표지 + 서측 소화전 + 좌회전금지 표지 --------------------
	local noEntryPole =
		box("NoEntryPole", -3.45, -76.2, 1.7, V(2.5, 0.08, 0.08), rgb(156, 160, 166), METAL)
	noEntryPole.Shape = Enum.PartType.Cylinder
	noEntryPole.CFrame = base
		* CFrame.new(V(-3.45, 1.7, -76.2) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	local disc =
		box("NoEntryDisc", -3.45, -76.2, 2.75, V(0.06, 0.62, 0.62), rgb(206, 40, 44), METAL)
	disc.Shape = Enum.PartType.Cylinder
	disc.CFrame = base * CFrame.new(V(-3.45, 2.75, -76.2) * SPM) * CFrame.Angles(0, math.pi / 2, 0)
	box("NoEntryBar", -3.45, -76.24, 2.79, V(0.42, 0.09, 0.03), WHITE)

	-- 서쪽 보도 붉은 소화전(a = 25, Mhqn7rlehv:262 사진 확인)
	local hyd = box("WestHydrant", -3.75, 25.0, 0.82, V(0.74, 0.22, 0.22), rgb(196, 42, 38), METAL)
	hyd.Shape = Enum.PartType.Cylinder
	hyd.CFrame = base * CFrame.new(V(-3.75, 0.82, 25.0) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	box("WestHydrantCap", -3.75, 25.0, 1.24, V(0.12, 0.08, 0.12), YELLOW, METAL)

	-- 서쪽 보도 횡단보도/좌회전금지 원형 표지(a = 44.5, t7Ua4gf2FZ:262 사진 확인)
	local wPole =
		box("WestSignPole", -4.45, 44.5, 1.55, V(2.2, 0.07, 0.07), rgb(156, 160, 166), METAL)
	wPole.Shape = Enum.PartType.Cylinder
	wPole.CFrame = base * CFrame.new(V(-4.45, 1.55, 44.5) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	local wDisc = box("NoLeftDisc", -4.45, 44.5, 2.55, V(0.05, 0.56, 0.56), WHITE, METAL)
	wDisc.Shape = Enum.PartType.Cylinder
	wDisc.CFrame = base * CFrame.new(V(-4.45, 2.55, 44.5) * SPM) * CFrame.Angles(0, 0, 0)
	Dress.sign(face(-4.4, 44.5, math.pi / 2), 0, 2.55, 0.04, 0.44, 0.44, nil, {
		{ text = "⊘", color = rgb(206, 40, 44), sy = 0.9 },
	})

	return #out:GetChildren() + removed
end
