--!strict
-- 안동강남초등학교 캠퍼스 외관·교문·모서리 실측 정밀화 (BACKLOG B5).
-- 근거:
--   * 로컬 로드뷰 사진 14_school_building_south.jpg, 15_school_gate_south.jpg,
--     16_school_gate_shop.jpg, 17_school_SE_corner_junction.jpg, 18_school_east_gate_daycare.jpg
--   * 네이버 거리뷰 2026-04-10:
--     서문·북서 모서리: C1-vL7SAWyyHCIhU3qX01A, U3XaIj8X8ic-YaUrE8MNmw, ILju4liKcvvot49EJSsm-Q,
--       6-nTApHXmxqd9GJaDgZGPQ, F56ORNkPRY89yQkvWwErLA, Y8WkjWyLvAFwkqYHb-ispw, JSHA_tWwO2Phii9VofZpiQ
--     북문·북면 교사동: oGADbfqYPxR2gmOPk06-Vw, me4anOI_Y0B4LM_LQC3fuA, gwiEw2U2EhGJDgBMoUbXtQ,
--       gjzfXNv9_pVhomnSkidtJA, CHpGuG01wngybMTBD02JPQ, vlDpYsDz18QNdoZOKnL3aw
--     동측 날개(올리브그린+원형창+갈색기둥): DyGVLZoE4i_hn4h38-an4w, 2RtXEmBuaSyINTORGnbytA,
--       zGy9evfvuWonMrAt8jNX_A, 6je_Y4hRJMGPjlwLWy5AuQ, wumDEtUx12CIbo32Xn7H3A,
--       yDqQ_Cx5cXv0fg2w1pDjzQ, zn1ZhoKTfUaHnY5L9uXFlA
--     남측·남서/남동 모서리: DO5d25wAVmXyeMzpfUQN5g, VTTPpo6yZIk_p2HFNOuj5g,
--       -Aj2qjXVwGptZlOhStAaLA, gFc8Lgw7EMden9fCdcD84Q
--
-- Landmarks.apply 의 STREETS 마지막에 실행되어 School/SchoolWindows/SchoolLandscaping/
-- SchoolLaneStreet/SchoolGateStreet/SchoolWestStreet 위에 겹침·이중담 없이 마감한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local Geometry = require(script.Parent.Parent.Geometry)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local BRICK = Enum.Material.Brick
local GLASS = Enum.Material.Glass

-- 학교 로컬 좌표계 (+6.5° 회전, +u = 동, +v = 남, +y = 위, 단위 m)
local SCHOOL_CF = CFrame.Angles(0, math.rad(6.5), 0)

-- 실측 색표 (로드뷰 주간 톤 보정)
local OLIVE = rgb(142, 148, 116)
local OLIVE_CAP = rgb(200, 198, 190)
local BROWN_COL = rgb(108, 66, 46)
local BROWN_BACK = rgb(84, 52, 38)
local BRICK_MAIN = rgb(178, 90, 64)
local BRICK_GATE = rgb(136, 68, 52)
local BRICK_JOINT = rgb(104, 52, 40)
local STONE_CAP = rgb(204, 202, 196)
local STONE_CORNICE = rgb(180, 178, 172)
local STONE_BASE = rgb(174, 172, 166)
local TRIM_WHITE = rgb(240, 240, 236)
local ROUND_DARK = rgb(44, 48, 54)
local ROUND_GLASS = rgb(46, 62, 74)
local WIN_GLASS = rgb(110, 134, 152)
local WIN_BACK = rgb(98, 102, 108)
local PORTHOLE_YEL = rgb(236, 190, 38)
local CANOPY_YEL = rgb(226, 184, 34)
local CANOPY_SKY = rgb(132, 174, 206)
local CANOPY_ORANGE = rgb(228, 124, 52)
local CANOPY_GRAY = rgb(142, 144, 148)
local CANOPY_MAROON = rgb(92, 44, 38)
local CREAM_STONE = rgb(218, 208, 188)
local PORTICO_DARK = rgb(54, 52, 50)
local ANNEX_GRAY = rgb(138, 142, 148)
local ANNEX_DARK = rgb(68, 72, 78)
local GUARD_WALL = rgb(226, 228, 224)
local GUARD_GREEN = rgb(32, 114, 72)
local SHED_MINT = rgb(142, 182, 158)
local NORTH_BEIGE = rgb(196, 162, 128)
local GYM_CHARCOAL = rgb(58, 64, 74)
local GYM_LIGHT = rgb(206, 208, 206)
local GYM_TERRA = rgb(156, 74, 46)
local WARN_YELLOW = rgb(236, 198, 42)
local STEEL_COLOR = rgb(182, 186, 190)

local function findStreetCF(name: string): CFrame?
	for _, st in Streets :: { any } do
		if st.name == name then
			if st.vertical then
				return CFrame.new(st.x * SPM, 0, st.zCenter * SPM)
					* CFrame.Angles(0, math.rad(st.rotationY), 0)
			end
			return CFrame.new(st.xCenter * SPM, 0, st.z * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	return nil
end

local function startsAny(name: string, prefixes: { string }): boolean
	for _, p in prefixes do
		if string.find(name, p) then
			return true
		end
	end
	return false
end

-- 학교 로컬/도로 프레임 공통 파트 생성
local function makeBox(
	frame: CFrame,
	parent: Instance,
	name: string,
	posM: Vector3,
	sizeM: Vector3,
	color: Color3,
	material: Enum.Material?,
	variant: string?,
	canCollide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = if canCollide ~= nil then canCollide else true
	p.Size = sizeM * SPM
	p.CFrame = frame * CFrame.new(posM * SPM)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.MaterialVariant = variant or ""
	p.CastShadow = math.min(sizeM.X, sizeM.Y) > 0.22 or sizeM.Z > 0.35
	p.Parent = parent
	return p
end

-- TextScaled 100px 상한을 지키는 선명한 표지/교명 SurfaceGui (야간 비점등)
local function addTextPlate(
	frame: CFrame,
	parent: Instance,
	name: string,
	posM: Vector3,
	yawRad: number,
	wM: number,
	hM: number,
	bgColor: Color3?,
	text: string,
	textColor: Color3,
	opts: {
		strokeColor: Color3?,
		strokePx: number?,
		canvas: Vector2?,
		bold: boolean?,
		depthM: number?,
	}?
): Part
	local depthM = if opts and opts.depthM then opts.depthM else if bgColor then 0.08 else 0.03
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = false
	p.CastShadow = false
	p.Size = V(wM, hM, depthM) * SPM
	p.CFrame = frame * CFrame.new(posM * SPM) * CFrame.Angles(0, yawRad, 0)
	p.Color = bgColor or TRIM_WHITE
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = if bgColor then 0 else 1
	p.Parent = parent

	local g = Instance.new("SurfaceGui")
	g.Name = "SchoolSignGui"
	g.Face = Enum.NormalId.Back -- +Z 가 바깥 법선
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	if opts and opts.canvas then
		g.CanvasSize = opts.canvas
	else
		local rows = 1
		for _ in string.gmatch(text, "\n") do
			rows += 1
		end
		local hPx = math.clamp(rows * 100, 100, 640)
		local wPx = math.clamp(math.floor(hPx * (wM / math.max(hM, 0.15)) + 0.5), 100, 1024)
		g.CanvasSize = Vector2.new(wPx, hPx)
	end
	g.LightInfluence = 0.85
	g.MaxDistance = 420
	g.ZOffset = 0.04

	local lbl = Instance.new("TextLabel")
	lbl.Name = "Text"
	lbl.BackgroundTransparency = 1
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(0.94, 0.90)
	lbl.Text = text
	lbl.TextScaled = true
	lbl.TextColor3 = textColor
	lbl.FontFace = Font.new(
		Geometry.KOREAN_FONT,
		if opts and opts.bold == false then Enum.FontWeight.Medium else Enum.FontWeight.ExtraBold,
		Enum.FontStyle.Normal
	)
	if opts and opts.strokeColor then
		local st = Instance.new("UIStroke")
		st.Color = opts.strokeColor
		st.Thickness = opts.strokePx or 3
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = lbl
	end
	lbl.Parent = g
	g.Parent = p
	return p
end

-- 스테인리스 자바라 아치 1개 용접 템플릿 (CollisionFidelity 후속 수정 금지)
local function buildAccordionArchTemplate(parent: Instance): (UnionOperation, CFrame)
	local steelLook: Dress.Look = { color = STEEL_COLOR, material = METAL, reflect = 0.14 }
	local pieces: { BasePart } = {}
	local function piece(size: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Parent = parent
		table.insert(pieces, p)
	end
	for _, s in { -1, 1 } do
		piece(V(0.045, 1.32, 0.045), CFrame.new(s * 0.23, 0.66, 0))
	end
	for i = 0, 7 do
		local t = math.pi * (i + 0.5) / 8
		piece(
			V(0.045, 0.11, 0.045),
			CFrame.new(-math.cos(t) * 0.23, 1.32 + math.sin(t) * 0.23, 0) * CFrame.Angles(0, 0, -t)
		)
	end
	piece(V(0.48, 0.04, 0.04), CFrame.new(0, 0.34, 0))
	piece(V(0.48, 0.04, 0.04), CFrame.new(0, 0.96, 0))
	return Dress.weld(pieces, "RedGateArch", steelLook)
end

-- 적벽돌 교문 기둥 1기 (서문·북문 공용: 콘크리트 기단 + 적갈색 벽돌 + 4단 줄눈 + 화강석 코니스·캡석)
local function buildRedBrickPost(
	frame: CFrame,
	parent: Instance,
	prefix: string,
	centerM: Vector3,
	widthAlongX: number,
	depthAlongZ: number,
	baseY: number,
	heightM: number,
	frontSignZ: number, -- +1/+Z 또는 -1/-Z 또는 0(X면 사용)
	frontSignX: number -- +1/+X 또는 -1/-X 또는 0
)
	local plinthH = 0.24
	local capH = 0.18
	local corniceH = 0.10
	local shaftH = heightM - plinthH - capH - corniceH

	makeBox(
		frame,
		parent,
		prefix .. "Plinth",
		V(centerM.X, baseY + plinthH / 2 - 0.12, centerM.Z),
		V(widthAlongX + 0.10, plinthH + 0.24, depthAlongZ + 0.10),
		STONE_BASE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		frame,
		parent,
		prefix .. "Brick",
		V(centerM.X, baseY + plinthH + shaftH / 2, centerM.Z),
		V(widthAlongX, shaftH, depthAlongZ),
		BRICK_GATE,
		BRICK,
		"RoRedBrick"
	)
	-- 벽돌 수평 줄눈 4단
	for k = 1, 4 do
		local jy = baseY + plinthH + shaftH * (k / 5)
		local jw = if frontSignX ~= 0 then 0.025 else widthAlongX - 0.08
		local jd = if frontSignZ ~= 0 then 0.025 else depthAlongZ - 0.08
		local jx = centerM.X + frontSignX * (widthAlongX / 2 + 0.008)
		local jz = centerM.Z + frontSignZ * (depthAlongZ / 2 + 0.008)
		makeBox(
			frame,
			parent,
			prefix .. "Joint",
			V(jx, jy, jz),
			V(jw, 0.032, jd),
			BRICK_JOINT,
			CONCRETE,
			"",
			false
		).CastShadow =
			false
	end
	-- 상단 화강석 몰딩 및 캡석
	makeBox(
		frame,
		parent,
		prefix .. "Cornice",
		V(centerM.X, baseY + plinthH + shaftH + corniceH / 2, centerM.Z),
		V(widthAlongX + 0.12, corniceH, depthAlongZ + 0.12),
		STONE_CORNICE,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
	makeBox(
		frame,
		parent,
		prefix .. "Cap",
		V(centerM.X, baseY + plinthH + shaftH + corniceH + capH / 2, centerM.Z),
		V(widthAlongX + 0.26, capH, depthAlongZ + 0.26),
		STONE_CAP,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
end

-- 백색 외곽 링 + 황색 내부 틀 원형 계단실 창 (실물 로드뷰 14·17·b5_north_school 실측)
local function buildPortholeWindow(
	frame: CFrame,
	parent: Instance,
	name: string,
	posM: Vector3,
	normalM: Vector3,
	diamM: number
)
	local faceCF = frame * CFrame.lookAt(posM * SPM, (posM + normalM) * SPM)
	local cylRot = CFrame.Angles(0, math.pi / 2, 0) -- Cylinder X축 = 바깥 법선
	local function disc(
		suffix: string,
		dM: number,
		tM: number,
		outM: number,
		col: Color3,
		mat: Enum.Material
	)
		local p = Instance.new("Part")
		p.Name = name .. suffix
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Size = V(tM, dM, dM) * SPM
		p.CFrame = faceCF * CFrame.new(0, 0, -outM * SPM) * cylRot
		p.Color = col
		p.Material = mat
		if mat == GLASS then
			p.Reflectance = 0.26
		end
		p.Parent = parent
	end
	disc("Outer", diamM, 0.12, 0.06, TRIM_WHITE, Enum.Material.SmoothPlastic)
	disc("Yellow", diamM * 0.78, 0.14, 0.075, PORTHOLE_YEL, Enum.Material.SmoothPlastic)
	disc("Glass", diamM * 0.56, 0.16, 0.09, ROUND_GLASS, GLASS)
	-- 내부 황색 가로·세로 보조틀 (실물 사각 내창 실루엣)
	local bar = Instance.new("Part")
	bar.Name = name .. "Bar"
	bar.Anchored = true
	bar.CanCollide = false
	bar.CastShadow = false
	bar.Size = V(diamM * 0.58, 0.09, 0.06) * SPM
	bar.CFrame = faceCF * CFrame.new(0, 0, -0.15 * SPM)
	bar.Color = PORTHOLE_YEL
	bar.Material = Enum.Material.SmoothPlastic
	bar.Parent = parent
end

-- 동측 날개 올리브그린 벽의 짙은 테두리 + 십자 멀리언 원형창 (DyGVLZoE4i 실측)
local function buildEastOliveRoundWindow(
	parent: Instance,
	uM: number,
	yM: number,
	vM: number,
	diamM: number
)
	local center = V(uM, yM, vM)
	local faceCF = SCHOOL_CF * CFrame.lookAt(center * SPM, (center + V(1, 0, 0)) * SPM)
	local cylRot = CFrame.Angles(0, math.pi / 2, 0)
	local function disc(
		nm: string,
		dM: number,
		tM: number,
		outM: number,
		col: Color3,
		mat: Enum.Material
	)
		local p = Instance.new("Part")
		p.Name = nm
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.Size = V(tM, dM, dM) * SPM
		p.CFrame = faceCF * CFrame.new(0, 0, -outM * SPM) * cylRot
		p.Color = col
		p.Material = mat
		if mat == GLASS then
			p.Reflectance = 0.28
		end
		p.Parent = parent
	end
	disc("EastRoundFrame", diamM, 0.12, 0.05, ROUND_DARK, METAL)
	disc("EastRoundGlass", diamM * 0.80, 0.10, 0.065, ROUND_GLASS, GLASS)
	-- 십자(+) 멀리언
	for _, dims in { V(diamM * 0.82, 0.075, 0.05), V(0.075, diamM * 0.82, 0.05) } do
		local m = Instance.new("Part")
		m.Name = "EastRoundMullion"
		m.Anchored = true
		m.CanCollide = false
		m.CastShadow = false
		m.Size = dims * SPM
		m.CFrame = faceCF * CFrame.new(0, 0, -0.105 * SPM)
		m.Color = ROUND_DARK
		m.Material = METAL
		m.Parent = parent
	end
end

-- 흰 말뚝 담 1구간 배치 (두 점 (u0,v0) -> (u1,v1) 사이에 Dress.picketPanel 복제 + 턱/옹벽)
local function placePicketRunSchool(
	parent: Instance,
	panel: UnionOperation,
	panelCenter: CFrame,
	u0: number,
	v0: number,
	u1: number,
	v1: number,
	kerbH: number,
	wallMat: Enum.Material?,
	wallCol: Color3?
)
	local du, dv = u1 - u0, v1 - v0
	local len = math.sqrt(du * du + dv * dv)
	if len < 0.4 then
		return
	end
	local yaw = math.atan2(-dv, du)
	local midU, midV = (u0 + u1) / 2, (v0 + v1) / 2
	local runCF = SCHOOL_CF * CFrame.new(V(midU, 0, midV) * SPM) * CFrame.Angles(0, yaw, 0)

	-- 하부 콘크리트 턱 또는 돌 옹벽
	local kerb = Instance.new("Part")
	kerb.Name = if wallMat == Enum.Material.Cobblestone then "NorthStoneWall" else "CampusFenceKerb"
	kerb.Anchored = true
	kerb.CanTouch = false
	kerb.Size = V(
		len + 0.12,
		kerbH + 0.10,
		if wallMat == Enum.Material.Cobblestone then 0.40 else 0.26
	) * SPM
	kerb.CFrame = runCF * CFrame.new(V(0, (kerbH - 0.10) / 2, 0) * SPM)
	kerb.Color = wallCol or rgb(164, 162, 156)
	kerb.Material = wallMat or CONCRETE
	kerb.CastShadow = kerbH > 0.35
	kerb.Parent = parent

	if wallMat == Enum.Material.Cobblestone then
		local cap = Instance.new("Part")
		cap.Name = "NorthStoneWallCap"
		cap.Anchored = true
		cap.CanTouch = false
		cap.Size = V(len + 0.16, 0.10, 0.48) * SPM
		cap.CFrame = runCF * CFrame.new(V(0, kerbH + 0.04, 0) * SPM)
		cap.Color = rgb(138, 136, 130)
		cap.Material = CONCRETE
		cap.Parent = parent
	end

	local PL = Dress.PICKET_PANEL
	local count = math.max(1, math.floor(len / PL + 0.45))
	local step = len / count
	for i = 0, count - 1 do
		local along = -len / 2 + (i + 0.5) * step
		local c = panel:Clone()
		c.CFrame = runCF * CFrame.new(V(along, kerbH - 0.02, 0) * SPM) * panelCenter
		if step < PL * 0.92 then
			c.Size = V(c.Size.X * (step / PL), c.Size.Y, c.Size.Z)
		end
		c.Parent = parent
	end
end

-- 1) 기존 중복 담장·잘못된 창·개구부 침범 조경/난간 정리 --------------------------------
local function cleanupConflicts(
	district: Instance,
	out: Instance,
	westCF: CFrame?,
	northCF: CFrame?
): number
	local gone: { Instance } = {}
	local school = district:FindFirstChild("안동강남초등학교")
	if school then
		for _, d in school:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local loc = SCHOOL_CF:PointToObjectSpace(d.Position) / SPM
			local nm = d.Name
			local isBadWindow = nm == "OvalWindowMid"
				or nm == "OvalWindowEnd"
				or nm == "RoundWindowFrame"
				or nm == "RoundWindowGlass"
			local isLegacyAnnex = startsAny(
				nm,
				{ "^WestGatehouse", "^EastGatehouse", "^EastBlueRoofAnnex", "^NorthShed" }
			)
			local isOldFence = startsAny(nm, { "^Fence" })
				and ((loc.Z > 53.0 and loc.Z < 56.0) or (loc.Z < -50.8 and loc.Z > -53.5))
			if isBadWindow or isLegacyAnnex or isOldFence then
				table.insert(gone, d)
			end
		end
	end

	-- SchoolLandscaping: 서문·경사로 캐노피·회색 별관(v=-46.5..-13.0) 및 북문 진입로와 겹치는 화단·수목 정리
	local land = district:FindFirstChild("SchoolLandscaping", true)
	if land then
		for _, d in land:GetDescendants() do
			if d:IsA("BasePart") then
				local loc = SCHOOL_CF:PointToObjectSpace(d.Position) / SPM
				local inWestGateZone = loc.X < 1.5 and loc.Z > -46.5 and loc.Z < -13.0
				local inNorthGateZone = loc.Z < -44.5 and loc.X > 31.5 and loc.X < 44.5
				if inWestGateZone or inNorthGateZone then
					table.insert(gone, d)
				end
			elseif d:IsA("Model") and string.find(d.Name, "^Tree") then
				local loc = SCHOOL_CF:PointToObjectSpace(d:GetPivot().Position) / SPM
				local inWestTree = loc.X < 1.5 and loc.Z > -46.5 and loc.Z < -13.0
				local inNorthTree = loc.Z < -44.0 and loc.X > 31.0 and loc.X < 44.5
				if inWestTree or inNorthTree then
					table.insert(gone, d)
				end
			end
		end
	end

	-- SchoolWestStreet: 서문 차량/보행 진입구(a=-56.4..-50.6) 바로 앞 연석 난간 2칸만 열어 통행 확보
	if westCF then
		local ws = district:FindFirstChild("SchoolWestStreet")
		if ws then
			for _, d in ws:GetDescendants() do
				if d:IsA("BasePart") and d.Name == "WaveGuardRail" then
					local rel = westCF:PointToObjectSpace(d.Position) / SPM
					if rel.X > 2.0 and rel.Z > -56.4 and rel.Z < -50.6 then
						table.insert(gone, d)
					end
				end
			end
		end
	end

	-- SchoolNorth: 북문 진입로(al=-29.2..-19.6, ac>6.5) 앞 방호울타리·볼라드 개방(보도 0.45m 유지)
	if northCF then
		for _, folderName in { "StreetFurniture_SchoolNorth", "Roadside" } do
			local f = district:FindFirstChild(folderName, true)
			if not f then
				continue
			end
			for _, d in f:GetDescendants() do
				if not d:IsA("BasePart") or d:IsDescendantOf(out) then
					continue
				end
				if
					startsAny(
						d.Name,
						{ "^GuardRail", "^SchoolGuardRail", "^SchoolOrb", "^Bollard" }
					)
				then
					local rel = northCF:PointToObjectSpace(d.Position) / SPM
					if rel.X > -29.2 and rel.X < -19.6 and rel.Z > 6.5 and rel.Z < 11.8 then
						table.insert(gone, d)
					end
				end
			end
		end
	end

	local removed = 0
	for _, inst in gone do
		if inst.Parent then
			inst:Destroy()
			removed += 1
		end
	end
	return removed
end

-- 2) 동측 날개: 올리브그린 1~2층 + 십자 원형창 + 2~4층·옥상 갈색 기둥 열주 + 노란 차양 --------
local function buildEastWing(out: Instance)
	-- 2A) 본관 동측 적벽돌 끝면(u=104.22, v=-40.0..-28.8): 벽돌 요철 + 2층 창 + 노란 차양
	--     (층간 백색 띠는 MainBuilding_band_1..4 가 이미 표시)
	for _, dv in { -37.2, -31.2 } do
		for _, fy in { 2.0, 5.8, 9.6, 13.4 } do
			makeBox(
				SCHOOL_CF,
				out,
				"EastBrickDentil",
				V(104.24, fy, dv),
				V(0.06, 2.35, 0.22),
				BRICK_JOINT,
				BRICK,
				"",
				false
			).CastShadow =
				false
		end
	end
	-- 2층 백색 창 + 1층 노란 처마 캐노피(동측 담장 u=104.70 안쪽 u=104.61 까지만 돌출, 충돌 0)
	makeBox(
		SCHOOL_CF,
		out,
		"EastGable2FWinFrame",
		V(104.25, 5.55, -34.0),
		V(0.10, 1.85, 1.75),
		TRIM_WHITE,
		Enum.Material.SmoothPlastic,
		"",
		false
	)
	local egGlass = makeBox(
		SCHOOL_CF,
		out,
		"EastGable2FWinGlass",
		V(104.30, 5.55, -34.0),
		V(0.04, 1.62, 1.52),
		WIN_GLASS,
		GLASS,
		"",
		false
	)
	egGlass.Reflectance = 0.34
	makeBox(
		SCHOOL_CF,
		out,
		"EastYellowCanopyFascia",
		V(104.40, 3.62, -34.0),
		V(0.42, 0.72, 3.55),
		CANOPY_YEL,
		METAL,
		""
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastYellowCanopySoffit",
		V(104.40, 3.22, -34.0),
		V(0.40, 0.08, 3.45),
		CANOPY_SKY,
		METAL,
		"",
		false
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastGable1FDoor",
		V(104.24, 1.50, -34.0),
		V(0.10, 3.0, 2.2),
		ROUND_DARK,
		METAL,
		"",
		false
	)

	-- 2B) 1층 올리브그린 남측 외벽(u=64.5..104.40, v=-26.45..-25.20, y=0..4.35)
	--     SchoolInterior 동측 남문(u=69.5, 폭 1.2m) 개구부 1.6m×2.45m 완전 개방 유지
	local u0, u1 = 64.5, 104.40
	local vBack, vFront = -26.45, -25.20
	local wallDepth = vFront - vBack
	local vMid = (vBack + vFront) / 2
	local doorL, doorR, doorH = 68.7, 70.3, 2.45

	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlive1F_W",
		V((u0 + doorL) / 2, 2.175, vMid),
		V(doorL - u0, 4.35, wallDepth),
		OLIVE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlive1F_DoorHdr",
		V((doorL + doorR) / 2, (doorH + 4.35) / 2, vMid),
		V(doorR - doorL, 4.35 - doorH, wallDepth),
		OLIVE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlive1F_E",
		V((doorR + u1) / 2, 2.175, vMid),
		V(u1 - doorR, 4.35, wallDepth),
		OLIVE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	-- 문틀(개구부 양옆)
	for _, du in { doorL + 0.05, doorR - 0.05 } do
		makeBox(
			SCHOOL_CF,
			out,
			"EastWingDoorJamb",
			V(du, doorH / 2, vFront - 0.08),
			V(0.10, doorH, 0.20),
			ROUND_DARK,
			METAL,
			"",
			false
		)
	end
	-- 하부 기단 및 1~2층 경계 몰딩
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlivePlinth_E",
		V((doorR + u1) / 2, 0.18, vFront + 0.02),
		V(u1 - doorR, 0.36, 0.08),
		STONE_BASE,
		CONCRETE,
		"",
		false
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOliveBand",
		V((u0 + u1) / 2, 4.32, vFront + 0.03),
		V(u1 - u0 + 0.08, 0.16, 0.14),
		OLIVE_CAP,
		CONCRETE,
		"",
		false
	)
	-- 1층 올리브그린 남측 백색 교실창 5칸
	for _, wu in { 73.6, 80.1, 86.6, 93.1, 99.3 } do
		makeBox(
			SCHOOL_CF,
			out,
			"EastWing1FWinFrame",
			V(wu, 2.25, vFront + 0.02),
			V(4.55, 1.85, 0.08),
			TRIM_WHITE,
			Enum.Material.SmoothPlastic,
			"",
			false
		)
		local g = makeBox(
			SCHOOL_CF,
			out,
			"EastWing1FWinGlass",
			V(wu, 2.25, vFront + 0.06),
			V(4.35, 1.65, 0.04),
			WIN_GLASS,
			GLASS,
			"",
			false
		)
		g.Reflectance = 0.34
		for _, mu in { -1.1, 0, 1.1 } do
			makeBox(
				SCHOOL_CF,
				out,
				"EastWing1FWinMullion",
				V(wu + mu, 2.25, vFront + 0.08),
				V(0.07, 1.72, 0.04),
				TRIM_WHITE,
				Enum.Material.SmoothPlastic,
				"",
				false
			).CastShadow =
				false
		end
	end

	-- 2C) 동측 끝 2층 올리브그린 외벽(u=103.82..104.40, v=-28.8..-25.20, y=0..7.75) + 십자 원형창
	--     갈색 기둥·보(u<=103.80)와 완전히 분리해 남동 모서리 Z-fighting 0건,
	--     동면 u=104.40 은 MainBuilding_band(104.37) 바깥이면서 StoneWall 내면(104.49) 안쪽에 정렬,
	--     남단 v=-25.20 은 SchoolGateStreet 주황 캐노피 북단(v=-25.07)과 0.13m 이격
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlive2FBox",
		V(104.11, 6.05, -27.0),
		V(0.58, 3.40, 3.60),
		OLIVE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlive2FBoxLower",
		V(104.11, 2.175, -27.625),
		V(0.58, 4.35, 2.35),
		OLIVE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOlive2FCap",
		V(104.11, 7.82, -27.0),
		V(0.68, 0.15, 3.72),
		OLIVE_CAP,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
	-- 적벽돌 동면 바로 남쪽에 맞대어 지붕까지 솟는 올리브그린 수직 마감대 (DyGVLZoE4i 실측)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingOliveVertStrip",
		V(104.11, 11.95, -28.25),
		V(0.58, 8.40, 1.10),
		OLIVE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	-- 동면 2층 십자(+) 원형창
	buildEastOliveRoundWindow(out, 104.40, 5.35, -27.0, 1.42)

	-- 2D) 2~4층 갈색 리세스 외벽 + 연속 리본창 + 13개 갈색 기둥 + 5개 수평 갈색 보 + 옥상 개방 열주
	local colU0, colU1 = 64.75, 103.55
	local spanW = colU1 - colU0
	local centerU = (colU0 + colU1) / 2

	-- 2~4층 어두운 갈색 배경 벽(v=-26.45..-25.92, 본관 기존 리본창을 z-fighting 없이 깔끔하게 덮음)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingBrownBackWall",
		V(centerU, 9.78, -26.18),
		V(spanW + 0.5, 10.85, 0.54),
		BROWN_BACK,
		CONCRETE,
		"RoConcreteSmooth"
	)
	-- 서측 마감 기둥(본관 중앙 적벽돌부와 자연스럽게 연결)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingWestReturn",
		V(64.55, 10.75, -25.88),
		V(0.36, 12.80, 1.32),
		BROWN_COL,
		CONCRETE,
		"RoConcreteSmooth"
	)

	-- 2·3·4층 백색 교실 리본창 (갈색 기둥 뒤쪽 v=-25.88)
	for _, fy in { 6.50, 10.30, 14.00 } do
		makeBox(
			SCHOOL_CF,
			out,
			"EastWingWinFrame",
			V(centerU, fy, -25.88),
			V(spanW - 0.2, 1.92, 0.08),
			TRIM_WHITE,
			Enum.Material.SmoothPlastic,
			"",
			false
		).CastShadow =
			false
		makeBox(
			SCHOOL_CF,
			out,
			"EastWingWinBack",
			V(centerU, fy, -25.84),
			V(spanW - 0.36, 1.72, 0.03),
			WIN_BACK,
			Enum.Material.SmoothPlastic,
			"",
			false
		).CastShadow =
			false
		local gl = makeBox(
			SCHOOL_CF,
			out,
			"EastWingWinGlass",
			V(centerU, fy, -25.80),
			V(spanW - 0.36, 1.72, 0.04),
			WIN_GLASS,
			GLASS,
			"",
			false
		)
		gl.Transparency = 0.32
		gl.Reflectance = 0.38
		gl.CastShadow = false
		makeBox(
			SCHOOL_CF,
			out,
			"EastWingWinTransom",
			V(centerU, fy + 0.34, -25.77),
			V(spanW - 0.36, 0.07, 0.04),
			TRIM_WHITE,
			Enum.Material.SmoothPlastic,
			"",
			false
		).CastShadow =
			false
	end

	-- 13개 수직 갈색 기둥 (12개 개방 베이, 2층 바닥 y=4.35 ~ 옥상 개방 열주 y=16.75 연속 관통)
	local bays = 12
	for i = 0, bays do
		local cu = colU0 + (spanW * i) / bays
		makeBox(
			SCHOOL_CF,
			out,
			"EastWingBrownColumn",
			V(cu, 10.55, -25.56),
			V(0.46, 12.40, 0.72),
			BROWN_COL,
			CONCRETE,
			"RoConcreteSmooth"
		)
		-- 베이 중앙 백색 창 멀리언 (2~4층 일괄 1파트)
		if i < bays then
			local mu = cu + spanW / (bays * 2)
			makeBox(
				SCHOOL_CF,
				out,
				"EastWingWinMullion",
				V(mu, 10.25, -25.77),
				V(0.08, 9.6, 0.04),
				TRIM_WHITE,
				Enum.Material.SmoothPlastic,
				"",
				false
			).CastShadow =
				false
		end
	end

	-- 수평 갈색 스팬드럴 보 4단(u=64.50..103.80) + 최상단 돌출 갈색 옥상 열주 프리즈(y=16.65..17.18)
	for _, spec in
		{
			{ y = 4.74, h = 0.78, v = -25.56, d = 0.74 },
			{ y = 8.24, h = 1.02, v = -25.56, d = 0.74 },
			{ y = 12.04, h = 1.02, v = -25.56, d = 0.74 },
			{ y = 15.36, h = 0.64, v = -25.60, d = 0.82 },
		}
	do
		makeBox(
			SCHOOL_CF,
			out,
			"EastWingBrownBeam",
			V(centerU, spec.y, spec.v),
			V(spanW + 0.50, spec.h, spec.d),
			BROWN_COL,
			CONCRETE,
			"RoConcreteSmooth"
		)
	end
	-- 옥상 개방 열주 상단 갈색 처마 보(하늘이 보이는 12개 사각 개구부 형성)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingRoofFasciaBeam",
		V(centerU, 16.92, -25.56),
		V(spanW + 0.90, 0.54, 1.24),
		BROWN_COL,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"EastWingRoofCap",
		V(centerU, 17.24, -25.56),
		V(spanW + 1.1, 0.12, 1.32),
		ANNEX_DARK,
		METAL,
		"",
		false
	)
end

-- 3) 서문(적벽돌 교문) + 크림석재 현관 필로티 + 배움터지킴이실 + 주황 아치 캐노피 + 1층 회색 별관 ---
local function buildWestGateAndAnnex(
	out: Instance,
	westCF: CFrame,
	archTemplate: UnionOperation,
	archCF: CFrame
)
	-- 3A) 본관 서단~서관(u=0.50..2.80, v=-38.80..-26.60) 적벽돌 외벽 정렬(MainBuilding u>=2.80·band u>=2.63 과 비겹침)
	makeBox(
		SCHOOL_CF,
		out,
		"NWCornerBrickFill",
		V(1.65, 7.6, -32.7),
		V(2.30, 15.2, 12.2),
		BRICK_MAIN,
		BRICK,
		"RoRedBrick"
	)
	for f = 1, 4 do
		makeBox(
			SCHOOL_CF,
			out,
			"NWCornerWhiteBand",
			V(1.48, (f - 1) * 3.8 + 0.85, -32.87),
			V(2.30, 0.34, 12.20),
			TRIM_WHITE,
			CONCRETE,
			"",
			false
		).CastShadow =
			false
	end
	makeBox(
		SCHOOL_CF,
		out,
		"NWCornerParapet",
		V(1.65, 15.65, -32.7),
		V(2.30, 0.90, 12.2),
		BRICK_MAIN,
		BRICK,
		"RoRedBrick"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"NWCornerParapetCap",
		V(1.60, 16.17, -32.74),
		V(2.32, 0.14, 12.20),
		TRIM_WHITE,
		CONCRETE,
		"",
		false
	)

	-- 3B) 서측 적벽돌 교문 기둥 2기 (SchoolWestStreet 담장 개구부 a=-58.5..-48.5, b=4.25 정확 일치)
	buildRedBrickPost(
		westCF,
		out,
		"WestGateNorth",
		V(4.35, 0, -57.30),
		1.05,
		2.40,
		0.45,
		2.45,
		0,
		-1
	)
	buildRedBrickPost(
		westCF,
		out,
		"WestGateSouth",
		V(4.35, 0, -49.70),
		1.05,
		2.40,
		0.45,
		2.45,
		0,
		-1
	)

	-- 서문 기둥 표지판(도로 쪽 -X 법선 = yaw -pi/2)
	local westYaw = -math.pi / 2
	addTextPlate(
		westCF,
		out,
		"WestGateEduSign",
		V(3.78, 1.72, -57.30),
		westYaw,
		1.08,
		0.72,
		WARN_YELLOW,
		"교육환경보호구역",
		rgb(34, 38, 44)
	)
	addTextPlate(
		westCF,
		out,
		"WestGateNoticeN",
		V(3.78, 1.05, -57.30),
		westYaw,
		0.86,
		0.40,
		TRIM_WHITE,
		"학교 출입 안내",
		rgb(46, 50, 56)
	)
	addTextPlate(
		westCF,
		out,
		"WestGateNoticeS",
		V(3.78, 1.64, -49.70),
		westYaw,
		0.84,
		0.56,
		TRIM_WHITE,
		"방문자 안내",
		rgb(46, 50, 56)
	)
	addTextPlate(
		westCF,
		out,
		"WestGateNoSmoke",
		V(3.78, 1.12, -49.70),
		westYaw,
		0.72,
		0.32,
		rgb(204, 46, 46),
		"금연구역",
		TRIM_WHITE
	)

	-- 접이식 은색 자바라문 (남측 5칸 + 북측 2칸 접힘 -> 중앙 3.45m 완전 개방 통행)
	local idx = 0
	for _, a in { -55.95, -55.68, -52.05, -51.78, -51.51, -51.24, -50.97 } do
		local c = archTemplate:Clone()
		local skew = if idx % 2 == 0 then 0.48 else -0.48
		c.CFrame = westCF
			* CFrame.new(V(4.35, 0.45 + (idx % 2) * 0.06, a) * SPM)
			* CFrame.Angles(0, westYaw + skew, 0)
			* archCF
		c.CanCollide = true
		c.Parent = out
		idx += 1
	end

	-- 서문 바닥 포장(보도 동단 b=4.00 과 겹침 없이 b=4.02 부터 이어져 교정 0.22m 로 내려감)
	makeBox(
		westCF,
		out,
		"WestGateApron",
		V(4.485, 0.34, -53.50),
		V(0.93, 0.22, 5.40),
		rgb(154, 152, 146),
		CONCRETE,
		"RoConcreteSmooth"
	)
	local ramp = makeBox(
		westCF,
		out,
		"WestGateBrickRamp",
		V(5.85, 0.26, -53.50),
		V(1.85, 0.16, 5.40),
		rgb(142, 78, 64),
		BRICK,
		""
	)
	ramp.CFrame *= CFrame.Angles(0, 0, math.rad(-6.5))
	makeBox(
		westCF,
		out,
		"WestGateCourtPave",
		V(8.08, 0.11, -53.50),
		V(2.84, 0.22, 9.40),
		rgb(148, 146, 142),
		CONCRETE,
		"RoConcreteSmooth"
	)

	-- 3C) 북측 기둥 안쪽 초록 지붕 배움터지킴이실 (C1-vL7SAWyy·U3XaIj8X8i 실측)
	makeBox(
		westCF,
		out,
		"WestGuardBody",
		V(7.15, 1.32, -57.55),
		V(2.10, 2.24, 2.40),
		GUARD_WALL,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		westCF,
		out,
		"WestGuardRoof",
		V(7.15, 2.68, -57.55),
		V(2.42, 0.50, 2.70),
		GUARD_GREEN,
		METAL,
		""
	)
	makeBox(
		westCF,
		out,
		"WestGuardWinFrame",
		V(6.08, 1.48, -57.55),
		V(0.08, 1.04, 1.56),
		ROUND_DARK,
		METAL,
		"",
		false
	)
	local wgw = makeBox(
		westCF,
		out,
		"WestGuardWinGlass",
		V(6.04, 1.48, -57.55),
		V(0.04, 0.88, 1.40),
		ROUND_GLASS,
		GLASS,
		"",
		false
	)
	wgw.Reflectance = 0.26
	addTextPlate(
		westCF,
		out,
		"WestGuardSign",
		V(5.91, 2.68, -57.55),
		westYaw,
		2.20,
		0.36,
		nil,
		"배움터지킴이실",
		TRIM_WHITE
	)

	-- 3D) 서문 북쪽 경사로 주황·회색 줄무늬 곡면 캐노피 (a=-68.4..-58.8, b=6.2..9.0)
	local canopyCount = 5
	local cA0, cA1 = -68.4, -58.8
	local cStep = (cA1 - cA0) / canopyCount
	local cB, cR, cRise, cSpring = 7.6, 1.45, 0.62, 2.95
	for i = 0, canopyCount - 1 do
		local bayA = cA0 + (i + 0.5) * cStep
		local bayCol = if i % 2 == 0 then CANOPY_ORANGE else CANOPY_GRAY
		for k = 0, 3 do
			local t0, t1 = math.pi * k / 4, math.pi * (k + 1) / 4
			local x0, y0 = -math.cos(t0) * cR, math.sin(t0) * cRise
			local x1, y1 = -math.cos(t1) * cR, math.sin(t1) * cRise
			local seg = makeBox(
				westCF,
				out,
				"WestRampCanopySheet",
				V(cB + (x0 + x1) / 2, cSpring + (y0 + y1) / 2, bayA),
				V(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.04, 0.05, cStep - 0.04),
				bayCol,
				Enum.Material.SmoothPlastic,
				"",
				false
			)
			seg.CFrame *= CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0))
			seg.Transparency = 0.16
		end
		if i % 2 == 0 then
			for _, sb in { -1, 1 } do
				makeBox(
					westCF,
					out,
					"WestRampCanopyPost",
					V(cB + sb * (cR - 0.08), cSpring / 2, cA0 + i * cStep + 0.12),
					V(0.11, cSpring, 0.11),
					CANOPY_MAROON,
					METAL,
					""
				)
			end
		end
	end
	for _, sb in { -1, 1 } do
		makeBox(
			westCF,
			out,
			"WestRampCanopyBeam",
			V(cB + sb * (cR - 0.05), cSpring + 0.06, (cA0 + cA1) / 2),
			V(0.10, 0.14, cA1 - cA0),
			CANOPY_MAROON,
			METAL,
			"",
			false
		)
	end

	-- 3E) 서문 정면 뒤 1층 크림석재 현관 필로티 ("안동강남초등학교 / 병설유치원", 개방 통로)
	local pV0, pV1 = -34.6, -25.2
	local pVMid = (pV0 + pV1) / 2
	local pW = pV1 - pV0
	-- 좌우 석재 기둥(중앙 6.6m 개방) + 상부 석재 프리즈
	makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoPierN",
		V(-0.60, 1.60, pV0 + 0.70),
		V(2.25, 3.20, 1.40),
		CREAM_STONE,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoPierS",
		V(-0.60, 1.60, pV1 - 0.70),
		V(2.25, 3.20, 1.40),
		CREAM_STONE,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoHeader",
		V(-0.60, 3.90, pVMid),
		V(2.25, 1.40, pW),
		CREAM_STONE,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoCap",
		V(-0.60, 4.66, pVMid),
		V(2.40, 0.14, pW + 0.16),
		STONE_CAP,
		Enum.Material.Limestone,
		"RoGranitePanel"
	)
	-- 어두운 현관 리세스 천장 + 매입 조명 띠 3줄 (통행 가능하도록 CanCollide=false)
	makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoCeiling",
		V(-0.55, 3.16, pVMid),
		V(2.10, 0.10, pW - 2.8),
		PORTICO_DARK,
		CONCRETE,
		"",
		false
	)
	for _, dv in { -2.0, 0, 2.0 } do
		makeBox(
			SCHOOL_CF,
			out,
			"WestPorticoLightStrip",
			V(-0.55, 3.09, pVMid + dv),
			V(1.65, 0.04, 0.14),
			TRIM_WHITE,
			Enum.Material.Neon,
			"",
			false
		).CastShadow =
			false
	end
	-- 필로티 정면 교명 ("안동강남초등학교" / 중앙 원형 엠블럼 / "병설유치원", 서향 -u 법선 = yaw -pi/2)
	addTextPlate(
		SCHOOL_CF,
		out,
		"WestPorticoTitleSchool",
		V(-1.75, 4.02, pVMid - 2.35),
		-math.pi / 2,
		3.10,
		0.56,
		nil,
		"안동강남초등학교",
		rgb(26, 98, 56)
	)
	addTextPlate(
		SCHOOL_CF,
		out,
		"WestPorticoSubSchool",
		V(-1.75, 3.58, pVMid - 2.35),
		-math.pi / 2,
		3.10,
		0.24,
		nil,
		"ANDONG GANGNAM ELEMENTARY SCHOOL",
		rgb(52, 64, 56),
		{ bold = false }
	)
	addTextPlate(
		SCHOOL_CF,
		out,
		"WestPorticoTitleKinder",
		V(-1.75, 4.02, pVMid + 2.35),
		-math.pi / 2,
		2.80,
		0.56,
		nil,
		"병설유치원",
		rgb(178, 58, 44)
	)
	addTextPlate(
		SCHOOL_CF,
		out,
		"WestPorticoSubKinder",
		V(-1.75, 3.58, pVMid + 2.35),
		-math.pi / 2,
		2.80,
		0.24,
		nil,
		"AN ATTACHED KINDERGARTEN",
		rgb(68, 56, 52),
		{ bold = false }
	)
	-- 중앙 기하학적 원형 배지 (상표 없는 단순 동심원)
	local badgeOuter = makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoBadge",
		V(-1.75, 3.86, pVMid),
		V(0.06, 0.56, 0.56),
		GUARD_GREEN,
		Enum.Material.SmoothPlastic,
		"",
		false
	)
	badgeOuter.Shape = Enum.PartType.Cylinder
	local badgeInner = makeBox(
		SCHOOL_CF,
		out,
		"WestPorticoBadgeCore",
		V(-1.77, 3.86, pVMid),
		V(0.05, 0.34, 0.34),
		CANOPY_YEL,
		Enum.Material.SmoothPlastic,
		"",
		false
	)
	badgeInner.Shape = Enum.PartType.Cylinder

	-- 3F) 서문 남측 기둥 바로 남쪽 1층 현대식 회색 패널 별관 (a=-48.2..-38.4, b=5.0..11.65)
	--     SchoolWestStreet 담장(b=4.25)에서 0.75m, 남쪽 첫 소나무(a=-37.0)에서 1.4m 이격,
	--     동면(b=11.65 -> u≈0.35)은 서관 외벽(u=0.50)에 틈 없이 밀착(실내 u>=0.70 비침범)
	makeBox(
		westCF,
		out,
		"WestGreyAnnexBody",
		V(8.325, 1.88, -43.30),
		V(6.65, 3.36, 9.80),
		ANNEX_GRAY,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		westCF,
		out,
		"WestGreyAnnexFascia",
		V(8.325, 3.68, -43.30),
		V(6.82, 0.44, 9.96),
		ANNEX_DARK,
		METAL,
		""
	)
	-- 서면 패널 줄눈 3줄 + 대형 암회색 가로창 2개
	for _, sa in { -46.2, -43.3, -40.4 } do
		makeBox(
			westCF,
			out,
			"WestGreyAnnexSeam",
			V(4.99, 1.88, sa),
			V(0.02, 3.32, 0.04),
			ANNEX_DARK,
			METAL,
			"",
			false
		).CastShadow =
			false
	end
	for _, wa in { -45.6, -40.9 } do
		makeBox(
			westCF,
			out,
			"WestGreyAnnexWinFrame",
			V(4.97, 2.02, wa),
			V(0.10, 1.56, 3.15),
			ROUND_DARK,
			METAL,
			"",
			false
		)
		local g = makeBox(
			westCF,
			out,
			"WestGreyAnnexWinGlass",
			V(4.92, 2.02, wa),
			V(0.04, 1.38, 2.96),
			ROUND_GLASS,
			GLASS,
			"",
			false
		)
		g.Reflectance = 0.28
		for _, da in { -0.75, 0.75 } do
			makeBox(
				westCF,
				out,
				"WestGreyAnnexMullion",
				V(4.90, 2.02, wa + da),
				V(0.04, 1.40, 0.06),
				ROUND_DARK,
				METAL,
				"",
				false
			).CastShadow =
				false
		end
	end
	-- 북면(서문 진입로 쪽) 창 1개
	makeBox(
		westCF,
		out,
		"WestGreyAnnexWinN",
		V(7.40, 2.02, -48.22),
		V(2.40, 1.48, 0.10),
		ROUND_DARK,
		METAL,
		"",
		false
	)
	local gn = makeBox(
		westCF,
		out,
		"WestGreyAnnexWinNGlass",
		V(7.40, 2.02, -48.26),
		V(2.22, 1.30, 0.04),
		ROUND_GLASS,
		GLASS,
		"",
		false
	)
	gn.Reflectance = 0.26
end

-- 4) 북문(적벽돌 교문) + 북측 담장·옹벽 + 북서 모서리 + 북측 교사동 파사드 ------------------
local function buildNorthGateAndCorners(
	out: Instance,
	panel: UnionOperation,
	panelCenter: CFrame,
	archTemplate: UnionOperation,
	archCF: CFrame
)
	-- 4A) 북측 담장 (u=-7.0..33.4 서측 구간 + 북문 u=33.4..42.4 + 동측 돌옹벽 구간 u=42.4..104.7)
	--     북서 모서리 짧은 연결구간(u=-7.0, v=-52.05..-51.43) 으로 SchoolWestStreet 담장과 밀착
	placePicketRunSchool(
		out,
		panel,
		panelCenter,
		-7.0,
		-52.05,
		33.4,
		-52.05,
		0.56,
		CONCRETE,
		rgb(164, 162, 156)
	)
	placePicketRunSchool(
		out,
		panel,
		panelCenter,
		-7.0,
		-52.05,
		-6.98,
		-51.43,
		0.72,
		CONCRETE,
		rgb(164, 162, 156)
	)

	-- 동측 북면 구간: 북문(0.60m)에서 동북 모서리(1.45m)로 단계적으로 높아지는 돌 옹벽 + 흰 말뚝 담
	local northSpans = {
		{ u0 = 42.4, u1 = 62.0, h = 0.65 },
		{ u0 = 62.0, u1 = 83.0, h = 1.05 },
		{ u0 = 83.0, u1 = 104.7, h = 1.45 },
	}
	for _, sp in northSpans do
		placePicketRunSchool(
			out,
			panel,
			panelCenter,
			sp.u0,
			-52.05,
			sp.u1,
			-52.05,
			sp.h,
			Enum.Material.Cobblestone,
			rgb(170, 166, 156)
		)
	end

	-- 4B) 북문 적벽돌 기둥 2기 (u=33.4..35.4 서측, u=40.4..42.4 동측 -> 중앙 5.0m 개방)
	buildRedBrickPost(
		SCHOOL_CF,
		out,
		"NorthGateWest",
		V(34.40, 0, -52.05),
		2.00,
		1.05,
		0.45,
		2.45,
		-1,
		0
	)
	buildRedBrickPost(
		SCHOOL_CF,
		out,
		"NorthGateEast",
		V(41.40, 0, -52.05),
		2.00,
		1.05,
		0.45,
		2.45,
		-1,
		0
	)

	-- 북문 표지판(북향 -v 법선 = yaw pi)
	addTextPlate(
		SCHOOL_CF,
		out,
		"NorthGateEduSign",
		V(41.40, 1.72, -52.62),
		math.pi,
		1.06,
		0.70,
		WARN_YELLOW,
		"교육환경보호구역",
		rgb(34, 38, 44)
	)
	addTextPlate(
		SCHOOL_CF,
		out,
		"NorthGateNoticeE",
		V(41.40, 1.04, -52.62),
		math.pi,
		0.84,
		0.38,
		TRIM_WHITE,
		"차량 출입 주의",
		rgb(46, 50, 56)
	)
	addTextPlate(
		SCHOOL_CF,
		out,
		"NorthGateZoneSignW",
		V(34.40, 1.66, -52.62),
		math.pi,
		0.92,
		0.56,
		WARN_YELLOW,
		"어린이보호구역",
		rgb(34, 38, 44)
	)
	-- 양 기둥 옆 스테인리스 깃대형 기둥(oGADbfqYPx 실측)
	for _, pu in { 35.15, 40.65 } do
		makeBox(
			SCHOOL_CF,
			out,
			"NorthGateRailPole",
			V(pu, 2.35, -51.42),
			V(0.08, 3.80, 0.08),
			STEEL_COLOR,
			METAL,
			"",
			false
		)
	end

	-- 북문 은색 자바라문 (서측 기둥 안쪽으로 5칸 접힘 -> 동쪽 3.7m 완전 개방 통행)
	local idx = 0
	for _, au in { 35.52, 35.78, 36.04, 36.30, 36.56 } do
		local c = archTemplate:Clone()
		local skew = if idx % 2 == 0 then 0.48 else -0.48
		c.CFrame = SCHOOL_CF
			* CFrame.new(V(au, 0.45 + (idx % 2) * 0.06, -52.05) * SPM)
			* CFrame.Angles(0, skew, 0)
			* archCF
		c.CanCollide = true
		c.Parent = out
		idx += 1
	end

	-- 북문 진입로 포장(SchoolNorth 보도 남단 v=-52.05 와 겹침 없이 v=-52.03 부터 교정 0.20m 로 연결)
	makeBox(
		SCHOOL_CF,
		out,
		"NorthGateApron",
		V(37.90, 0.34, -51.565),
		V(5.20, 0.22, 0.93),
		rgb(154, 152, 146),
		CONCRETE,
		"RoConcreteSmooth"
	)
	local nRamp = makeBox(
		SCHOOL_CF,
		out,
		"NorthGateRamp",
		V(37.90, 0.26, -50.10),
		V(5.20, 0.16, 2.00),
		rgb(148, 146, 142),
		CONCRETE,
		"RoConcreteSmooth"
	)
	nRamp.CFrame *= CFrame.Angles(math.rad(6.5), 0, 0)
	makeBox(
		SCHOOL_CF,
		out,
		"NorthGateYardPave",
		V(37.90, 0.10, -45.30),
		V(12.0, 0.20, 7.60),
		rgb(140, 140, 138),
		Enum.Material.Asphalt,
		""
	)

	-- 4C) 북서 모서리(17번 사진·Y8WkjWyLvA·JSHA_tWwO2 실측): 북측 황색 삼각 볼라드 + 민트 창고 + 노란 지붕 대기소
	makeBox(
		SCHOOL_CF,
		out,
		"NWCornerTriBaseN",
		V(-3.40, 0.48, -52.32),
		V(1.10, 0.14, 0.24),
		rgb(44, 46, 50),
		METAL,
		""
	)
	for _, sx in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name = "NWCornerTriN"
		w.Anchored = true
		w.CanTouch = false
		w.Color = WARN_YELLOW
		w.Material = Enum.Material.SmoothPlastic
		w.Size = V(0.18, 1.25, 0.52) * SPM
		w.CFrame = SCHOOL_CF
			* CFrame.new(V(-3.40 + sx * 0.26, 1.18, -52.32) * SPM)
			* CFrame.Angles(0, if sx == -1 then math.pi / 2 else -math.pi / 2, 0)
		w.Parent = out
	end
	-- 민트그린 컨테이너형 유틸리티 창고 (u=-2.60..+0.60, v=-49.80..-47.20 — 노란 대기소와 0.4m 이격)
	makeBox(
		SCHOOL_CF,
		out,
		"NWMintShed",
		V(-1.00, 1.32, -48.50),
		V(3.20, 2.24, 2.50),
		SHED_MINT,
		METAL,
		""
	)
	makeBox(
		SCHOOL_CF,
		out,
		"NWMintShedTrim",
		V(-1.00, 2.48, -48.50),
		V(3.34, 0.14, 2.64),
		TRIM_WHITE,
		METAL,
		"",
		false
	)
	-- 노란 지붕 코너 대기소 (u=-6.00..-3.00, v=-51.20..-49.30 — 담장 안쪽, 민트 창고와 비겹침)
	makeBox(
		SCHOOL_CF,
		out,
		"NWYellowShelterRoof",
		V(-4.50, 2.68, -50.25),
		V(3.00, 0.24, 1.85),
		CANOPY_YEL,
		METAL,
		""
	)
	for _, du in { -1.25, 1.25 } do
		for _, dv in { -0.75, 0.75 } do
			makeBox(
				SCHOOL_CF,
				out,
				"NWYellowShelterPost",
				V(-4.50 + du, 1.38, -50.25 + dv),
				V(0.10, 2.40, 0.10),
				ROUND_DARK,
				METAL,
				""
			)
		end
	end

	-- 4D) 북측·서측 계단실 적벽돌 외장(기존 리본창 덮음) + 백+황 원형창 15개 + 세로 "강남초등학교"
	--     계단실 전면 적벽돌 스킨(리본창 돌출 +0.13m 바깥으로 깔끔하게 덮어 창 겹침 0)
	local stairSkins = {
		{ name = "NWStairSkin", pos = V(4.65, 7.60, -38.94), size = V(8.30, 15.2, 0.24) },
		-- NorthWing_CenterStairCore 북면 v=-43.80 (띠 v=-43.97) 바깥 v=-44.06 까지 덮음
		{ name = "CenterStairSkin", pos = V(53.50, 7.60, -43.94), size = V(8.00, 15.2, 0.24) },
		{ name = "NEStairSkin", pos = V(100.95, 7.60, -40.14), size = V(6.30, 15.2, 0.24) },
		{ name = "WestSouthStairSkin", pos = V(0.36, 9.50, 14.90), size = V(0.24, 11.4, 7.40) },
	}
	for _, sk in stairSkins do
		makeBox(SCHOOL_CF, out, sk.name, sk.pos, sk.size, BRICK_MAIN, BRICK, "RoRedBrick", false)
	end
	for f = 1, 4 do
		local py = (f - 1) * 3.8 + 2.05
		buildPortholeWindow(SCHOOL_CF, out, "NWPorthole", V(3.4, py, -39.07), V(0, 0, -1), 1.55)
		-- 북면에서 남쪽을 볼 때 좌측(동쪽, +u=55.4) = 세로 교명, 우측(서쪽, -u=51.8) = 원형창 4개
		buildPortholeWindow(
			SCHOOL_CF,
			out,
			"CenterPorthole",
			V(51.8, py, -44.07),
			V(0, 0, -1),
			1.55
		)
		buildPortholeWindow(SCHOOL_CF, out, "NEPorthole", V(101.2, py, -40.27), V(0, 0, -1), 1.55)
	end
	-- 서관 남측 계단실 서면 원형창 3개(2~4층, 14_school_building_south.jpg 실측)
	for f = 2, 4 do
		local py = (f - 1) * 3.8 + 2.05
		buildPortholeWindow(
			SCHOOL_CF,
			out,
			"WestWingPorthole",
			V(0.23, py, 14.8),
			V(-1, 0, 0),
			1.55
		)
	end
	-- 중앙 계단실 북면 세로 교명 "강남초등학교" (동쪽 열 u=55.4, v=-44.12)
	addTextPlate(
		SCHOOL_CF,
		out,
		"NorthCenterVerticalTitle",
		V(55.40, 11.45, -44.12),
		math.pi,
		1.15,
		6.80,
		nil,
		"강\n남\n초\n등\n학\n교",
		rgb(66, 70, 74),
		{
			strokeColor = TRIM_WHITE,
			strokePx = 2,
			canvas = Vector2.new(104, 624),
		}
	)

	-- 4E) 중앙 계단실 동측 베이지 2층 증축동(u=66.8..87.8) + 어두운 아치 캐노피(u=60.6..66.2, 0.6m 이격)
	makeBox(
		SCHOOL_CF,
		out,
		"NorthBeigeExtension",
		V(77.3, 3.65, -41.4),
		V(21.0, 7.30, 5.0),
		NORTH_BEIGE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	for _, yj in { 1.8, 3.6, 5.4, 7.1 } do
		makeBox(
			SCHOOL_CF,
			out,
			"NorthBeigeJoint",
			V(77.3, yj, -43.92),
			V(21.0, 0.04, 0.04),
			rgb(156, 124, 96),
			CONCRETE,
			"",
			false
		).CastShadow =
			false
	end
	for _, wu in { 70.8, 75.3, 81.3, 85.0 } do
		makeBox(
			SCHOOL_CF,
			out,
			"NorthBeigeWinFrame",
			V(wu, 3.05, -43.94),
			V(1.10, 1.10, 0.08),
			TRIM_WHITE,
			Enum.Material.SmoothPlastic,
			"",
			false
		)
		local ng = makeBox(
			SCHOOL_CF,
			out,
			"NorthBeigeWinGlass",
			V(wu, 3.05, -43.98),
			V(0.92, 0.92, 0.04),
			WIN_GLASS,
			GLASS,
			"",
			false
		)
		ng.Reflectance = 0.25
	end
	-- 북측 아치형 진입 캐노피(u=60.6..66.2, v=-45.2..-39.2)
	local aU, aR, aRise, aSpring = 63.4, 2.8, 1.15, 3.90
	for k = 0, 5 do
		local t0, t1 = math.pi * k / 6, math.pi * (k + 1) / 6
		local x0, y0 = -math.cos(t0) * aR, math.sin(t0) * aRise
		local x1, y1 = -math.cos(t1) * aR, math.sin(t1) * aRise
		local s = makeBox(
			SCHOOL_CF,
			out,
			"NorthArchCanopy",
			V(aU + (x0 + x1) / 2, aSpring + (y0 + y1) / 2, -42.2),
			V(math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) + 0.05, 0.08, 6.0),
			rgb(78, 52, 46),
			METAL,
			"",
			false
		)
		s.CFrame *= CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0))
	end
	for _, su in { -1, 1 } do
		for _, av in { -44.8, -40.2 } do
			makeBox(
				SCHOOL_CF,
				out,
				"NorthArchPost",
				V(aU + su * (aR - 0.12), aSpring / 2, av),
				V(0.14, aSpring, 0.14),
				ROUND_DARK,
				METAL,
				""
			)
		end
	end
end

-- 5) 남서·남동 모서리 담장 마감 + 강남마루(SouthAnnex) 남서 모서리 외관 ----------------------
local function buildSouthCornersAndGym(out: Instance, panel: UnionOperation, panelCenter: CFrame)
	-- 5A) 남서 모서리 담장 폐합: SchoolWestStreet 남단(u=-7.23, v=59.57) -> SchoolLaneStreet 서단(u=+0.77, v=60.07)
	placePicketRunSchool(
		out,
		panel,
		panelCenter,
		-7.23,
		59.57,
		-6.50,
		60.07,
		0.42,
		CONCRETE,
		rgb(172, 170, 164)
	)
	placePicketRunSchool(
		out,
		panel,
		panelCenter,
		-6.50,
		60.07,
		0.77,
		60.07,
		0.40,
		CONCRETE,
		rgb(172, 170, 164)
	)

	-- 5B) 남동 모서리 담장 폐합: SchoolLaneStreet 동단(u=90.77, v=60.07) -> 모서리 -> SchoolGateStreet 남단(u=104.70, v=57.33)
	placePicketRunSchool(
		out,
		panel,
		panelCenter,
		90.77,
		60.07,
		103.65,
		60.07,
		0.40,
		CONCRETE,
		rgb(172, 170, 164)
	)
	placePicketRunSchool(
		out,
		panel,
		panelCenter,
		103.65,
		60.07,
		104.70,
		57.33,
		0.42,
		CONCRETE,
		rgb(166, 164, 158)
	)
	-- 남동 모서리 흙 띠 마감
	makeBox(
		SCHOOL_CF,
		out,
		"SECornerPineBed",
		V(97.4, 0.08, 58.6),
		V(13.2, 0.18, 2.4),
		rgb(126, 104, 78),
		Enum.Material.Ground,
		"",
		false
	)

	-- 5C) 강남마루(SouthAnnex, u=-3.4..17.2, v=19.15..48.65) 남면·남서 모서리 (DO5d25wAVm·VTTPpo6yZI 실측)
	--     진회색 지붕 처마가 남서 모서리 아래까지 감싸 내려오는 프레임 + 테라코타 하부 띠 + 흰색 저층 현관틀
	makeBox(
		SCHOOL_CF,
		out,
		"GymSouthUpperPanel",
		V(6.9, 6.95, 48.72),
		V(20.6, 5.20, 0.14),
		GYM_LIGHT,
		CONCRETE,
		"RoConcreteSmooth"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"GymSouthTerraBand",
		V(6.9, 2.45, 48.75),
		V(18.8, 3.80, 0.18),
		GYM_TERRA,
		CONCRETE,
		"RoConcreteSmooth"
	)
	-- 하부 테라코타 띠 위 백색 기둥 및 어두운 창 4칸
	for i = 0, 3 do
		local wu = 0.2 + i * 4.5
		makeBox(
			SCHOOL_CF,
			out,
			"GymSouthWin",
			V(wu, 1.55, 48.86),
			V(3.25, 1.95, 0.06),
			ROUND_GLASS,
			GLASS,
			"",
			false
		).Reflectance =
			0.24
		makeBox(
			SCHOOL_CF,
			out,
			"GymSouthPier",
			V(wu - 2.1, 1.55, 48.86),
			V(0.70, 2.05, 0.10),
			GYM_LIGHT,
			CONCRETE,
			"",
			false
		)
	end
	-- 진회색 지붕 처마 + 남서 수직 코너 감쌈 프레임
	makeBox(
		SCHOOL_CF,
		out,
		"GymSouthRoofWrapTop",
		V(6.9, 10.65, 48.78),
		V(21.4, 1.75, 0.42),
		GYM_CHARCOAL,
		METAL,
		""
	)
	makeBox(
		SCHOOL_CF,
		out,
		"GymSWCornerWrapPost",
		V(-3.35, 5.60, 48.78),
		V(1.15, 11.20, 0.46),
		GYM_CHARCOAL,
		METAL,
		""
	)
	-- 남서 저층 백색 콘크리트 출입 틀(v=49.05..50.85 — 코너 프레임 v=49.01 과 비겹침)
	makeBox(
		SCHOOL_CF,
		out,
		"GymSWVestibuleRoof",
		V(-1.70, 3.32, 49.95),
		V(5.10, 0.45, 1.80),
		TRIM_WHITE,
		CONCRETE,
		"RoConcreteSmooth"
	)
	for _, du in { -4.0, 0.60 } do
		makeBox(
			SCHOOL_CF,
			out,
			"GymSWVestibulePier",
			V(du, 1.58, 49.95),
			V(0.50, 3.16, 1.75),
			TRIM_WHITE,
			CONCRETE,
			"RoConcreteSmooth"
		)
	end
	makeBox(
		SCHOOL_CF,
		out,
		"GymSWVestibuleBrick",
		V(-1.70, 1.60, 49.35),
		V(4.20, 3.00, 0.42),
		BRICK_MAIN,
		BRICK,
		"RoRedBrick"
	)
	makeBox(
		SCHOOL_CF,
		out,
		"GymSWVestibuleDoor",
		V(-1.20, 1.15, 49.60),
		V(1.10, 2.15, 0.08),
		rgb(122, 116, 110),
		METAL,
		"",
		false
	)
end

return function(district: Instance): number
	local school = district:FindFirstChild("안동강남초등학교")
	local westCF = findStreetCF("SchoolWest")
	local northCF = findStreetCF("SchoolNorth")
	if not school or not westCF then
		return 0
	end

	local out = Instance.new("Folder")
	out.Name = "SchoolCampus"
	out.Parent = district

	local removed = cleanupConflicts(district, out, westCF, northCF)

	local panel, panelCenter = Dress.picketPanel(out)
	local archTemplate, archCF = buildAccordionArchTemplate(out)

	buildEastWing(out)
	buildWestGateAndAnnex(out, westCF, archTemplate, archCF)
	buildNorthGateAndCorners(out, panel, panelCenter, archTemplate, archCF)
	buildSouthCornersAndGym(out, panel, panelCenter)

	panel:Destroy()
	archTemplate:Destroy()

	return #out:GetChildren() + removed
end
