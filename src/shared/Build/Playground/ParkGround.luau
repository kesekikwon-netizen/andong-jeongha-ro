--!strict
-- ParkGround: 정하동 어린이공원(CadastralLand_park) 탄성고무포장(EPDM)·마운드·산책로·울타리·출입구·
-- 수목·파고라·벤치·음수대·공원등·한글 이용안내판 빌더 (Commit 1, 파트 예산 ~290~340개).
-- 규칙:
--   * 모든 파트는 ParkParcel.containsPoint/containsRect 검증으로 CadastralLand_park 필지 내부에 엄격히 유지.
--   * 모든 파트에 Role = PlaygroundTypes.ROLES.* 부여해 ExteriorPbr 후처리에서 색·재질 보호.
--   * 안내판 SurfaceGui: TextWrapped 를 TextScaled 앞에 설정, 1:1 캔버스 종횡비, 전화번호 0건.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local ParkParcel = require(script.Parent.ParkParcel)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)
local Trees = require(script.Parent.Parent.Streetscape.Trees)
local Util = require(script.Parent.Parent.Streetscape.Util)

local ParkGround = {}

-- lane nature 의 TreeBuilder(zelkova/cherry/pine 공유 메시)가 있으면 우선 사용,
-- 머지 전 브랜치에서는 Streetscape.Trees(MeshTemplates 공유 메시)로 폴백한다.
local natureTreeBuilder: any = nil
do
	local sharedRoot = script.Parent.Parent.Parent
	local natureFolder = sharedRoot:FindFirstChild("Nature")
	local tbModule = if natureFolder then natureFolder:FindFirstChild("TreeBuilder") else nil
	if tbModule and tbModule:IsA("ModuleScript") then
		local ok, mod = pcall(require, tbModule)
		if ok and type(mod) == "table" and type(mod.build) == "function" then
			natureTreeBuilder = mod
		end
	end
end

local SPM = Config.StudsPerMeter
local ROLES = PlaygroundTypes.ROLES

local COLORS = {
	-- EPDM 탄성고무포장 팔레트 (ref/playground_ideas.png 한국형 공원 감성)
	epdmBlue = Color3.fromRGB(48, 164, 206),
	epdmBlueSoft = Color3.fromRGB(78, 184, 220),
	epdmGreen = Color3.fromRGB(108, 184, 82),
	epdmGreenSoft = Color3.fromRGB(134, 198, 98),
	epdmYellow = Color3.fromRGB(244, 198, 62),
	epdmOrange = Color3.fromRGB(238, 128, 58),
	epdmCream = Color3.fromRGB(236, 224, 194),
	epdmPeach = Color3.fromRGB(242, 174, 124),
	-- 산책로 · 경계석
	pathStone = Color3.fromRGB(218, 214, 204),
	pathEdge = Color3.fromRGB(184, 180, 172),
	-- 울타리 · 출입구 · 파고라 · 벤치
	fenceDark = Color3.fromRGB(64, 70, 76),
	gateWood = Color3.fromRGB(154, 108, 68),
	gateStone = Color3.fromRGB(196, 192, 184),
	pergolaWood = Color3.fromRGB(142, 98, 60),
	pergolaSteel = Color3.fromRGB(62, 68, 74),
	benchWood = Color3.fromRGB(162, 114, 70),
	-- 식생
	hedgeGreen = Color3.fromRGB(66, 122, 60),
	trunkBark = Color3.fromRGB(108, 82, 58),
	leafA = Color3.fromRGB(74, 138, 64),
	leafB = Color3.fromRGB(94, 154, 74),
	leafC = Color3.fromRGB(112, 168, 84),
	-- 음수대 · 공원등 · 안내판
	granite = Color3.fromRGB(172, 174, 178),
	chrome = Color3.fromRGB(204, 210, 216),
	lampPole = Color3.fromRGB(54, 58, 64),
	lampLens = Color3.fromRGB(255, 232, 188),
	lampGlow = Color3.fromRGB(255, 224, 170),
	boardBg = Color3.fromRGB(246, 248, 244),
	boardHeader = Color3.fromRGB(42, 124, 88),
	boardText = Color3.fromRGB(34, 40, 46),
}

local function addBox(
	parent: Instance,
	name: string,
	role: string,
	sizeM: Vector3,
	posM: Vector3,
	rotY: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
): Part
	local p = Geometry.box({
		name = name,
		size = sizeM,
		position = posM,
		color = color,
		parent = parent,
		material = material,
		rotationY = rotY,
		canCollide = canCollide,
		castShadow = castShadow,
	})
	p:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
	return p
end

-- 공원 로컬 좌표 (lx, lz)에 원형 EPDM/포장 디스크를 배치한다 (Cylinder X축이 높이이므로 Z 90° 회전).
local function addLocalDisc(
	parent: Instance,
	name: string,
	role: string,
	lx: number,
	lz: number,
	radiusM: number,
	topY: number,
	thickM: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean
): Part?
	local wx, wz = ParkParcel.localToWorld(lx, lz)
	local avail = ParkParcel.signedInsetDistance(wx, wz) - 0.85
	if avail < 0.45 then
		return nil
	end
	local safeR = math.min(radiusM, avail)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(thickM, safeR * 2, safeR * 2) * SPM
	p.CFrame = CFrame.new(Vector3.new(wx, topY - thickM * 0.5, wz) * SPM)
		* CFrame.Angles(0, 0, math.rad(90))
	p.Color = color
	p.Material = material
	p.CanCollide = canCollide
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
	p.Parent = parent
	return p
end

-- 공원 로컬 좌표 (lx, lz)에 정렬된 사각 패드를 배치한다 (필지 포함 검사 후 배치).
local function addLocalPad(
	parent: Instance,
	name: string,
	role: string,
	lx: number,
	lz: number,
	wM: number,
	dM: number,
	topY: number,
	thickM: number,
	rotOffset: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
): Part?
	local layout = ParkParcel.getZoneLayout()
	local wx, wz = ParkParcel.localToWorld(lx, lz)
	local rotY = layout.parcelRotY + rotOffset
	if not ParkParcel.containsRect(wx, wz, wM, dM, rotY, 0.75) then
		return nil
	end
	return addBox(
		parent,
		name,
		role,
		Vector3.new(wM, thickM, dM),
		Vector3.new(wx, topY - thickM * 0.5, wz),
		rotY,
		color,
		material,
		canCollide,
		castShadow
	)
end

-- 1) 유기적 다색 EPDM 탄성고무포장 + 부드러운 EPDM 마운드 (ref/playground_ideas.png 스타일)
local function buildEpdmSurfaces(parent: Instance): number
	local parts = 0
	local epdmY = ParkParcel.getEpdmY() -- 0.10m

	-- 1a. Big Kids Zone 유기적 베이스 패드 (베이스 0.072~0.078m < 코어 0.082~0.084m < 산책로 0.091~0.094m < 강조패드 0.102~0.108m: Z-파이팅 0)
	local discs: { { lx: number, lz: number, r: number, y: number, col: Color3, tag: string } } = {
		-- 조합놀이대 성 + 미끄럼틀 구역 (시원한 터콰이즈 블루 웨이브, 확장 성 17.4x15.4m 맞춤)
		{
			lx = 27.0,
			lz = 21.0,
			r = 9.8,
			y = 0.072,
			col = COLORS.epdmBlue,
			tag = "CastleBlueMain",
		},
		{
			lx = 21.5,
			lz = 17.0,
			r = 6.0,
			y = 0.075,
			col = COLORS.epdmBlue,
			tag = "CastleBlueNW",
		},
		{
			lx = 32.0,
			lz = 24.8,
			r = 6.2,
			y = 0.075,
			col = COLORS.epdmBlue,
			tag = "CastleBlueSE",
		},
		{
			lx = 24.4,
			lz = 26.4,
			r = 4.4,
			y = 0.102,
			col = COLORS.epdmBlueSoft,
			tag = "CastleSplashWave",
		},
		{
			lx = 29.0,
			lz = 27.2,
			r = 3.2,
			y = 0.108,
			col = COLORS.epdmYellow,
			tag = "TubeLandingPad",
		},
		{
			lx = 22.2,
			lz = 26.4,
			r = 2.8,
			y = 0.108,
			col = COLORS.epdmOrange,
			tag = "WaveLandingPad",
		},

		-- 그네 + 시소 + 활동 구역 (화사한 라임 그린 유기적 웨이브)
		{
			lx = 10.2,
			lz = 19.8,
			r = 6.2,
			y = 0.076,
			col = COLORS.epdmGreen,
			tag = "SwingGreenMain",
		},
		{
			lx = 9.8,
			lz = 31.2,
			r = 5.0,
			y = 0.076,
			col = COLORS.epdmGreen,
			tag = "SeesawGreen",
		},
		{
			lx = 15.8,
			lz = 25.5,
			r = 4.6,
			y = 0.070,
			col = COLORS.epdmGreenSoft,
			tag = "CenterGreenLink",
		},
		{
			lx = 17.5,
			lz = 42.5,
			r = 5.8,
			y = 0.076,
			col = COLORS.epdmGreenSoft,
			tag = "ActiveGreen",
		},

		-- 회전무대 · 터널언덕 · 짚라인 포인트 컬러 패드 (노랑 · 주황 · 연청록)
		{
			lx = 20.5,
			lz = 34.5,
			r = 4.2,
			y = 0.104,
			col = COLORS.epdmYellow,
			tag = "MerryYellowPad",
		},
		{
			lx = 31.5,
			lz = 34.5,
			r = 4.4,
			y = 0.103,
			col = COLORS.epdmOrange,
			tag = "TunnelOrangePad",
		},
		{
			lx = 25.5,
			lz = 39.2,
			r = 3.0,
			y = 0.079,
			col = COLORS.epdmBlueSoft,
			tag = "MidAccentBlue",
		},
		{
			lx = 21.5,
			lz = 8.2,
			r = 2.6,
			y = 0.104,
			col = COLORS.epdmYellow,
			tag = "ZipStartPad",
		},
		{
			lx = 34.5,
			lz = 8.2,
			r = 2.6,
			y = 0.104,
			col = COLORS.epdmYellow,
			tag = "ZipEndPad",
		},

		-- 유아 구역 분리 포켓 (따뜻한 크림 + 피치 + 소프트 그린)
		{
			lx = 9.5,
			lz = 52.5,
			r = 6.4,
			y = 0.074,
			col = COLORS.epdmCream,
			tag = "ToddlerCreamMain",
		},
		{
			lx = 13.5,
			lz = 50.0,
			r = 4.2,
			y = 0.077,
			col = COLORS.epdmCream,
			tag = "ToddlerCreamE",
		},
		{
			lx = 7.5,
			lz = 55.8,
			r = 3.4,
			y = 0.102,
			col = COLORS.epdmPeach,
			tag = "ToddlerPeachPocket",
		},
		{
			lx = 12.2,
			lz = 53.2,
			r = 2.4,
			y = 0.106,
			col = COLORS.epdmYellow,
			tag = "ToddlerYellowSpot",
		},
		{
			lx = 6.8,
			lz = 49.8,
			r = 2.2,
			y = 0.106,
			col = COLORS.epdmBlueSoft,
			tag = "ToddlerBlueSpot",
		},
	}

	for _, d in discs do
		if
			addLocalDisc(
				parent,
				"EPDM_" .. d.tag,
				ROLES.EPDM,
				d.lx,
				d.lz,
				d.r,
				d.y,
				0.055,
				d.col,
				Enum.Material.SmoothPlastic,
				true
			)
		then
			parts += 1
		end
	end

	-- 짚라인 · 그네 · 시소 · 활동 · 유아 구역 직사각 EPDM 완충 코어 (0.082~0.084m: 베이스 위, 산책로 아래)
	local cores: { { tag: string, lx: number, lz: number, w: number, d: number, y: number, col: Color3 } } =
		{
			{
				tag = "ZipRunner",
				lx = 28.0,
				lz = 8.2,
				w = 16.4,
				d = 3.6,
				y = 0.082,
				col = COLORS.epdmGreenSoft,
			},
			{
				tag = "SwingCore",
				lx = 10.0,
				lz = 19.5,
				w = 8.8,
				d = 8.0,
				y = 0.083,
				col = COLORS.epdmGreen,
			},
			{
				tag = "SeesawCore",
				lx = 9.5,
				lz = 31.5,
				w = 7.2,
				d = 5.0,
				y = 0.083,
				col = COLORS.epdmGreenSoft,
			},
			{
				tag = "ActiveCore",
				lx = 17.5,
				lz = 43.0,
				w = 10.2,
				d = 5.0,
				y = 0.084,
				col = COLORS.epdmBlueSoft,
			},
			{
				tag = "ToddlerCore",
				lx = 9.5,
				lz = 52.5,
				w = 11.6,
				d = 10.6,
				y = 0.083,
				col = COLORS.epdmCream,
			},
		}
	for _, c in cores do
		if
			addLocalPad(
				parent,
				"EPDM_" .. c.tag,
				ROLES.EPDM,
				c.lx,
				c.lz,
				c.w,
				c.d,
				c.y,
				0.05,
				0,
				c.col,
				Enum.Material.SmoothPlastic,
				true,
				false
			)
		then
			parts += 1
		end
	end

	-- 1b. 유아 구역 분리 저상 안전 연석 (toddlerZone 외곽 0.14m 띠, 높이 0.15m; 북·동 2.6m 개방 입구 유지)
	local tz = ParkParcel.getZoneLayout().toddlerZone
	local hw, hd = tz.width * 0.5 + 0.14, tz.depth * 0.5 + 0.14
	local curbSegs: { { tag: string, lx: number, lz: number, w: number, d: number, col: Color3 } } =
		{
			-- 북변 좌·우 (중앙 북측 입구 lx=8.2..10.8 개방)
			{
				tag = "NorthW",
				lx = tz.localX - 3.65,
				lz = tz.localZ - hd,
				w = 4.9,
				d = 0.22,
				col = COLORS.epdmYellow,
			},
			{
				tag = "NorthE",
				lx = tz.localX + 3.65,
				lz = tz.localZ - hd,
				w = 4.9,
				d = 0.22,
				col = COLORS.epdmPeach,
			},
			-- 남변 전체
			{
				tag = "South",
				lx = tz.localX,
				lz = tz.localZ + hd,
				w = tz.width + 0.48,
				d = 0.22,
				col = COLORS.epdmYellow,
			},
			-- 서변 전체
			{
				tag = "West",
				lx = tz.localX - hw,
				lz = tz.localZ,
				w = 0.22,
				d = tz.depth + 0.28,
				col = COLORS.epdmPeach,
			},
			-- 동변 상·하 (동측 입구 lz=49.2..51.8 개방)
			{
				tag = "EastN",
				lx = tz.localX + hw,
				lz = tz.localZ - 4.4,
				w = 0.22,
				d = 2.2,
				col = COLORS.epdmBlueSoft,
			},
			{
				tag = "EastS",
				lx = tz.localX + hw,
				lz = tz.localZ + 2.45,
				w = 0.22,
				d = 6.2,
				col = COLORS.epdmYellow,
			},
		}
	for _, cs in curbSegs do
		if
			addLocalPad(
				parent,
				"ToddlerCurb_" .. cs.tag,
				ROLES.EPDM,
				cs.lx,
				cs.lz,
				cs.w,
				cs.d,
				epdmY + 0.15,
				0.18,
				0,
				cs.col,
				Enum.Material.SmoothPlastic,
				true,
				false
			)
		then
			parts += 1
		end
	end

	-- 1c. 부드럽게 걸어 올라갈 수 있는 EPDM 언덕(마운드) 3곳 (기구 구역·입구 외곽 완충)
	local mounds: { { lx: number, lz: number, r: number, h: number, col: Color3, tag: string } } = {
		{ lx = 36.2, lz = 29.8, r = 2.2, h = 0.42, col = COLORS.epdmGreen, tag = "East" },
		{ lx = 4.6, lz = 43.2, r = 2.0, h = 0.38, col = COLORS.epdmOrange, tag = "WestBuffer" },
		{ lx = 18.8, lz = 54.5, r = 1.8, h = 0.36, col = COLORS.epdmGreenSoft, tag = "SouthEast" },
	}
	for _, m in mounds do
		-- 3단 부드러운 계단형 탄성 원반 (단차 <= 0.14m 로 자연스럽게 걸어 오름)
		for tier = 1, 3 do
			local frac = 1 - (tier - 1) * 0.28
			local tierTop = epdmY + (m.h / 3) * tier
			local col = if tier == 3 then COLORS.epdmYellow else m.col
			if
				addLocalDisc(
					parent,
					string.format("EPDM_Mound_%s_%d", m.tag, tier),
					ROLES.EPDM,
					m.lx,
					m.lz,
					m.r * frac,
					tierTop,
					m.h / 3 + 0.03,
					col,
					Enum.Material.SmoothPlastic,
					true
				)
			then
				parts += 1
			end
		end
	end

	return parts
end

-- 2) 곡선 보행 산책로 (상면 0.094m, 이음 0.091m, 파고라 광장 0.097m: EPDM 코어 0.084m 및 강조패드 0.102m+ 와 0겹침)
local function buildCurvingPath(parent: Instance): number
	local parts = 0
	local pathY = 0.094
	local pathW = 2.2

	-- 3개 곡선 지선 (파고라 지선은 광장 동측 경계 lx=12.2 에서 멈춰 기둥/벤치/음수대 침범 방지)
	local polylines: { { { number } } } = {
		-- 주 산책로: 북측 출입구 -> 파고라 옆 -> 중앙 -> 유아 구역 북측
		{
			{ 20.5, 0.9 },
			{ 19.2, 4.5 },
			{ 16.8, 8.8 },
			{ 15.8, 14.0 },
			{ 16.4, 20.5 },
			{ 15.4, 27.2 },
			{ 14.8, 33.5 },
			{ 11.2, 37.8 },
			{ 9.5, 42.2 },
			{ 10.2, 45.8 },
		},
		-- 서측 출입구 연결선: 현진3차 서측 게이트 -> 주 산책로
		{
			{ 0.9, 36.5 },
			{ 5.2, 36.8 },
			{ 11.2, 37.8 },
		},
		-- 파고라 테라스 연결선 (광장 동측 경계까지)
		{
			{ 16.8, 8.8 },
			{ 12.2, 8.2 },
		},
	}

	local segIdx = 0
	for _, line in polylines do
		for i = 1, #line - 1 do
			local ax, az = line[i][1], line[i][2]
			local bx, bz = line[i + 1][1], line[i + 1][2]
			local awx, awz = ParkParcel.localToWorld(ax, az)
			local bwx, bwz = ParkParcel.localToWorld(bx, bz)
			local mx, mz = (awx + bwx) * 0.5, (awz + bwz) * 0.5
			local dx, dz = bwx - awx, bwz - awz
			local len = math.sqrt(dx * dx + dz * dz)
			if len >= 0.4 then
				segIdx += 1
				local rotY = math.deg(math.atan2(-dz, dx))
				addBox(
					parent,
					string.format("ParkPathSeg_%d", segIdx),
					ROLES.GROUND,
					Vector3.new(len + 0.3, 0.05, pathW),
					Vector3.new(mx, pathY - 0.025, mz),
					rotY,
					COLORS.pathStone,
					Enum.Material.Concrete,
					true,
					false
				)
				parts += 1
			end
		end
		-- 부드러운 곡선 이음 원반
		for i = 2, #line - 1 do
			local lx, lz = line[i][1], line[i][2]
			if
				addLocalDisc(
					parent,
					string.format("ParkPathJoint_%d_%d", segIdx, i),
					ROLES.GROUND,
					lx,
					lz,
					pathW * 0.52,
					pathY - 0.003,
					0.048,
					COLORS.pathStone,
					Enum.Material.Concrete,
					true
				)
			then
				parts += 1
			end
		end
	end

	-- 파고라 바닥 포장 패드
	local layout = ParkParcel.getZoneLayout()
	local pg = layout.pergola
	if
		addLocalPad(
			parent,
			"PergolaPlazaPad",
			ROLES.GROUND,
			pg.localX,
			pg.localZ,
			pg.width + 0.6,
			pg.depth + 0.6,
			pathY + 0.003,
			0.055,
			0,
			COLORS.pathEdge,
			Enum.Material.Concrete,
			true,
			false
		)
	then
		parts += 1
	end

	return parts
end

-- 3) 외곽 낮은 공원 울타리 + 생울타리 + 2개 개방형 출입구 (충돌 함정 0)
local function buildPerimeterFenceAndGates(parent: Instance): number
	local parts = 0
	local layout = ParkParcel.getZoneLayout()
	local baseY = layout.grassTopY -- 0.05m

	-- 필지 내측 1.0m 오프셋 4각형 꼭짓점 계산 (정확히 CadastralLand_park 안쪽)
	local rawPoly = ParkParcel.getPolygon()
	local insetPoly: { ParkParcel.Point2D } = {}
	for i, v in rawPoly do
		local cx, cz = ParkParcel.clampPoint(v.x, v.z, 1.05)
		insetPoly[i] = { x = cx, z = cz }
	end

	local gates = {
		{ x = layout.northGate.x, z = layout.northGate.z, halfW = layout.northGate.widthM * 0.5 },
		{ x = layout.westGate.x, z = layout.westGate.z, halfW = layout.westGate.widthM * 0.5 },
	}

	local function buildFenceSpan(
		ax: number,
		az: number,
		bx: number,
		bz: number,
		edgeIdx: number,
		spanIdx: number
	)
		local dx = bx - ax
		local dz = bz - az
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 0.8 then
			return
		end
		local rotY = math.deg(math.atan2(-dz, dx))
		local mx, mz = (ax + bx) * 0.5, (az + bz) * 0.5
		-- 상단/중단 수평 레일 2줄 (높이 0.84m, 0.44m)
		addBox(
			parent,
			string.format("FenceRailTop_%d_%d", edgeIdx, spanIdx),
			ROLES.FENCE,
			Vector3.new(len, 0.055, 0.055),
			Vector3.new(mx, baseY + 0.84, mz),
			rotY,
			COLORS.fenceDark,
			Enum.Material.Metal,
			true,
			false
		)
		addBox(
			parent,
			string.format("FenceRailMid_%d_%d", edgeIdx, spanIdx),
			ROLES.FENCE,
			Vector3.new(len, 0.045, 0.045),
			Vector3.new(mx, baseY + 0.44, mz),
			rotY,
			COLORS.fenceDark,
			Enum.Material.Metal,
			true,
			false
		)
		parts += 2

		-- 지주 기둥 (~4.5m 간격)
		local postCount = math.max(2, math.floor(len / 4.5) + 1)
		for pi = 0, postCount - 1 do
			local t = pi / (postCount - 1)
			local px = ax + dx * t
			local pz = az + dz * t
			addBox(
				parent,
				string.format("FencePost_%d_%d_%d", edgeIdx, spanIdx, pi),
				ROLES.FENCE,
				Vector3.new(0.08, 0.90, 0.08),
				Vector3.new(px, baseY + 0.45, pz),
				rotY,
				COLORS.fenceDark,
				Enum.Material.Metal,
				true,
				false
			)
			parts += 1
		end

		-- 안쪽 낮은 관목 생울타리 (울타리 내측 0.48m, 실사 PBR 1파트 식생 메시 열, BACKLOG F3)
		local ux, uz = dx / len, dz / len
		local nx, nz = -uz, ux
		if not ParkParcel.containsPoint(mx + nx * 0.5, mz + nz * 0.5, 1.1) then
			nx, nz = -nx, -nz
		end
		if len >= 2.2 then
			local hedgeSpan = len - 0.6
			local segCount = math.max(1, math.floor(hedgeSpan / 2.8 + 0.5))
			local segStep = hedgeSpan / segCount
			local rotRad = math.rad(rotY)
			for si = 1, segCount do
				local t = 0.3 + (si - 0.5) * segStep
				local hx = ax + ux * t + nx * 0.48
				local hz = az + uz * t + nz * 0.48
				local _, added = MeshTemplates.placeShrub(parent, {
					positionM = Vector3.new(hx, baseY, hz),
					sizeM = Vector3.new(segStep * 1.04, 0.62, 0.58),
					yawRad = rotRad,
					kind = "hedge",
					color = COLORS.hedgeGreen,
					role = ROLES.PROP,
					name = string.format("ParkHedge_%d_%d_%d", edgeIdx, spanIdx, si),
					canCollide = true,
					castShadow = false,
				})
				parts += added
			end
		end
	end

	-- 각 변을 출입구 개방 구간 기준으로 분할
	for ei = 1, #insetPoly do
		local a = insetPoly[ei]
		local b = insetPoly[(ei % #insetPoly) + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / len, dz / len

		local cutGate: { t0: number, t1: number }? = nil
		for _, g in gates do
			local proj = (g.x - a.x) * ux + (g.z - a.z) * uz
			local perp = math.abs((g.x - a.x) * -uz + (g.z - a.z) * ux)
			if perp < 2.2 and proj > 1.0 and proj < len - 1.0 then
				cutGate = {
					t0 = math.max(0, (proj - g.halfW) / len),
					t1 = math.min(1, (proj + g.halfW) / len),
				}
				break
			end
		end

		if cutGate then
			buildFenceSpan(a.x, a.z, a.x + dx * cutGate.t0, a.z + dz * cutGate.t0, ei, 1)
			buildFenceSpan(a.x + dx * cutGate.t1, a.z + dz * cutGate.t1, b.x, b.z, ei, 2)
		else
			buildFenceSpan(a.x, a.z, b.x, b.z, ei, 1)
		end
	end

	-- 2개 출입구 문주 + 북측 환영 아치(높이 2.95m, 넉넉한 보행 통과)
	local gateList = {
		{ spec = layout.northGate, hasArch = true },
		{ spec = layout.westGate, hasArch = false },
	}
	for _, gInfo in gateList do
		local g = gInfo.spec
		local rad = math.rad(g.rotationY)
		local gx, gz = math.cos(rad), -math.sin(rad) -- 문 폭 방향
		local pillarH = if gInfo.hasArch then 2.85 else 1.25
		for _, side in { -1, 1 } do
			local off = side * (g.widthM * 0.5 + 0.16)
			local px, pz = g.x + gx * off, g.z + gz * off
			addBox(
				parent,
				string.format("%s_Pillar_%s", g.name, if side < 0 then "L" else "R"),
				ROLES.FENCE,
				Vector3.new(0.32, pillarH, 0.32),
				Vector3.new(px, baseY + pillarH * 0.5, pz),
				g.rotationY,
				if gInfo.hasArch then COLORS.gateWood else COLORS.gateStone,
				if gInfo.hasArch then Enum.Material.Wood else Enum.Material.Concrete,
				true,
				true
			)
			parts += 1
		end
		if gInfo.hasArch then
			local arch = addBox(
				parent,
				"NorthGate_WelcomeBeam",
				ROLES.FENCE,
				Vector3.new(g.widthM + 0.72, 0.42, 0.28),
				Vector3.new(g.x, baseY + 2.95, g.z),
				g.rotationY,
				COLORS.boardHeader,
				Enum.Material.SmoothPlastic,
				false,
				true
			)
			-- 아치 표지판 (TextScaled=true, TextWrapped 생략, 1:1 캔버스 비율)
			local wM, hM = g.widthM + 0.6, 0.38
			local aspect = wM / hM
			local cw = 512
			local ch = math.max(32, math.floor(cw / aspect + 0.5))
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local gui = Instance.new("SurfaceGui")
				gui.Name = "GateTitle_" .. face.Name
				gui.Face = face
				gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				gui.CanvasSize = Vector2.new(cw, ch)
				gui.MaxDistance = 180
				gui.LightInfluence = 0.85
				gui.Parent = arch

				local lbl = Instance.new("TextLabel")
				lbl.Name = "Title"
				lbl.Size = UDim2.fromScale(0.92, 0.82)
				lbl.Position = UDim2.fromScale(0.04, 0.09)
				lbl.BackgroundTransparency = 1
				lbl.Text = "정하 어린이공원"
				lbl.TextScaled = true
				lbl.TextColor3 = Color3.fromRGB(248, 250, 246)
				lbl.FontFace =
					Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
				lbl.Parent = gui

				local st = Instance.new("UIStroke")
				st.Color = lbl.TextColor3
				st.Thickness = 1.4
				st.Parent = lbl
			end
			parts += 1
		end
	end

	return parts
end

-- 4) 외곽 젊은 그늘나무 11그루 (lane nature TreeBuilder: zelkova/cherry/pine 공유 메시, 기구·출입구 완전 이격)
local function buildShadeTrees(parent: Instance): number
	local treeFolder = Instance.new("Model")
	treeFolder.Name = "ParkTrees"
	treeFolder.Parent = parent

	local baseY = ParkParcel.getGroundY()
	local treeSites: { { lx: number, lz: number, species: string, scale: number } } = {
		{ lx = 3.2, lz = 4.2, species = "zelkova", scale = 0.68 }, -- NW 코너 (파고라 뒤)
		{ lx = 3.4, lz = 12.2, species = "cherry", scale = 0.68 }, -- 서측 북부
		{ lx = 37.4, lz = 3.6, species = "pine", scale = 0.68 }, -- NE 코너 (짚라인 북동)
		{ lx = 37.6, lz = 15.8, species = "zelkova", scale = 0.70 }, -- 동측 중상부
		{ lx = 37.6, lz = 26.8, species = "cherry", scale = 0.68 }, -- 동측 중부
		{ lx = 36.8, lz = 38.6, species = "pine", scale = 0.70 }, -- SE 모서리 안쪽
		{ lx = 27.6, lz = 45.4, species = "zelkova", scale = 0.68 }, -- 남동 대각선 변
		{ lx = 20.8, lz = 51.0, species = "cherry", scale = 0.66 }, -- 남동 유아구역 바깥
		{ lx = 3.4, lz = 28.0, species = "cherry", scale = 0.66 }, -- 서측 그네-시소 사이
		{ lx = 9.2, lz = 60.4, species = "zelkova", scale = 0.68 }, -- 남측 잔디 쉼터 (수관 필지 안쪽)
		{ lx = 4.8, lz = 62.6, species = "pine", scale = 0.64 }, -- 남측 끝단 잔디 (수관 필지 안쪽)
	}

	local ctx: Util.Ctx = {
		root = treeFolder,
		opts = {},
		stats = {},
		total = 0,
		beams = 0,
		budget = 1200,
		seed = 20261226,
		index = nil,
		clear = nil,
		features = {},
		shared = {},
	}
	local rng = Random.new(20261226)

	for _, t in treeSites do
		local wx, wz = ParkParcel.localToWorld(t.lx, t.lz)
		if not ParkParcel.containsPoint(wx, wz, 2.8) then
			continue
		end
		local base = Vector3.new(wx, baseY, wz)
		if natureTreeBuilder ~= nil then
			natureTreeBuilder.build(ctx, treeFolder, t.species, base, rng, {
				age = "young",
				scale = t.scale,
				detail = 3,
				stakes = false,
			})
		else
			Trees.tree(ctx, treeFolder, t.species, base, t.scale, 3, rng)
		end
	end

	local parts = 0
	for _, desc in treeFolder:GetDescendants() do
		if desc:IsA("BasePart") then
			if desc:GetAttribute(PlaygroundTypes.ATTR.ROLE) == nil then
				desc:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
			end
			parts += 1
		end
	end
	return parts
end

-- 벤치 1개 (로컬 좌표 + 회전 오프셋; Seat 2자리 포함해 부모님도 실제로 앉을 수 있음)
local function buildParkBench(
	parent: Instance,
	tag: string,
	lx: number,
	lz: number,
	rotOffset: number,
	baseY: number
): number
	local layout = ParkParcel.getZoneLayout()
	local wx, wz = ParkParcel.localToWorld(lx, lz)
	local rotY = layout.parcelRotY + rotOffset
	if not ParkParcel.containsPoint(wx, wz, 1.5) then
		return 0
	end
	local rad = math.rad(rotY)
	-- Roblox CFrame.Angles(0, rad, 0): local +X = (cos, -sin), local +Z = (sin, cos)
	local rx, rz = math.cos(rad), -math.sin(rad)
	local fx, fz = math.sin(rad), math.cos(rad)

	-- 좌판 (Seat 는 로컬 -Z 를 바라보므로 등받이 -Z 반대쪽인 +Z 를 향하도록 +pi 회전)
	local seat = Instance.new("Seat")
	seat.Name = "ParkBenchSeat_" .. tag
	seat.Anchored = true
	seat.Size = Vector3.new(1.85, 0.09, 0.46) * SPM
	seat.CFrame = CFrame.new(Vector3.new(wx, baseY + 0.44, wz) * SPM)
		* CFrame.Angles(0, rad + math.pi, 0)
	seat.Color = COLORS.benchWood
	seat.Material = Enum.Material.Wood
	seat:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
	seat.Parent = parent

	-- 등받이 (local -Z 쪽)
	addBox(
		parent,
		"ParkBenchBack_" .. tag,
		ROLES.PROP,
		Vector3.new(1.85, 0.40, 0.07),
		Vector3.new(wx - fx * 0.21, baseY + 0.72, wz - fz * 0.21),
		rotY,
		COLORS.benchWood,
		Enum.Material.Wood,
		true,
		false
	)
	-- 다리 2개
	for _, sx in { -0.78, 0.78 } do
		addBox(
			parent,
			"ParkBenchLeg_" .. tag,
			ROLES.PROP,
			Vector3.new(0.08, 0.42, 0.42),
			Vector3.new(wx + rx * sx, baseY + 0.21, wz + rz * sx),
			rotY,
			COLORS.fenceDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	return 4
end

-- 5) 부모님 그늘 파고라 + 벤치 6개 + 음수대 + 공원등 8개 + 한글 이용안내판
local function buildAmenities(parent: Instance): number
	local parts = 0
	local layout = ParkParcel.getZoneLayout()
	local pathY = layout.pathTopY

	-- 5a. 부모님 그늘 파고라 (pergola 구역: 6.0x4.2m, 기둥 4 + 보 2 + 루버 7 + 내부 벤치 2)
	local pg = layout.pergola
	local pw, pd, ph = 5.4, 3.6, 2.75
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local lx = pg.localX + sx * (pw * 0.5 - 0.14)
			local lz = pg.localZ + sz * (pd * 0.5 - 0.14)
			local wx, wz = ParkParcel.localToWorld(lx, lz)
			addBox(
				parent,
				"PergolaPost",
				ROLES.PROP,
				Vector3.new(0.18, ph, 0.18),
				Vector3.new(wx, pathY + ph * 0.5, wz),
				layout.parcelRotY,
				COLORS.pergolaSteel,
				Enum.Material.Metal,
				true,
				true
			)
			parts += 1
		end
	end
	for _, sz in { -1, 1 } do
		local wx, wz = ParkParcel.localToWorld(pg.localX, pg.localZ + sz * (pd * 0.5 - 0.14))
		addBox(
			parent,
			"PergolaBeam",
			ROLES.PROP,
			Vector3.new(pw + 0.35, 0.16, 0.18),
			Vector3.new(wx, pathY + ph + 0.08, wz),
			layout.parcelRotY,
			COLORS.pergolaWood,
			Enum.Material.Wood,
			false,
			true
		)
		parts += 1
	end
	local louvers = 7
	for li = 1, louvers do
		local frac = ((li - 1) / (louvers - 1)) - 0.5
		local wx, wz = ParkParcel.localToWorld(pg.localX + frac * (pw - 0.3), pg.localZ)
		addBox(
			parent,
			string.format("PergolaLouver_%d", li),
			ROLES.PROP,
			Vector3.new(0.14, 0.10, pd + 0.45),
			Vector3.new(wx, pathY + ph + 0.20, wz),
			layout.parcelRotY,
			COLORS.pergolaWood,
			Enum.Material.Wood,
			false,
			true
		)
		parts += 1
	end
	-- 파고라 안쪽 벤치 2개 (남쪽 놀이공간을 바라봄)
	parts += buildParkBench(parent, "PergolaW", pg.localX - 1.35, pg.localZ - 0.6, 0, pathY)
	parts += buildParkBench(parent, "PergolaE", pg.localX + 1.35, pg.localZ - 0.6, 0, pathY)

	-- 산책로 주변 벤치 4개 (산책로·기구 바깥 경계, 빅키즈·그네·유아구역 조망)
	parts += buildParkBench(parent, "NorthEast", 24.5, 4.2, 0, layout.grassTopY)
	parts += buildParkBench(parent, "MidWest", 14.0, 25.4, 90, layout.grassTopY)
	parts += buildParkBench(parent, "ToddlerNorth", 8.2, 46.2, 0, pathY)
	parts += buildParkBench(parent, "ToddlerEast", 16.6, 54.0, -90, layout.grassTopY)

	-- 5b. 2단 어린이/성인 겸용 음수대 (파고라 지선 북측 잔디 경계: 산책로 0겹침)
	local fwx, fwz = ParkParcel.localToWorld(14.2, 6.0)
	addBox(
		parent,
		"FountainBasePad",
		ROLES.GROUND,
		Vector3.new(1.5, 0.08, 1.5),
		Vector3.new(fwx, pathY + 0.04, fwz),
		layout.parcelRotY,
		COLORS.granite,
		Enum.Material.Concrete,
		true,
		false
	)
	addBox(
		parent,
		"FountainColumnTall",
		ROLES.PROP,
		Vector3.new(0.36, 0.92, 0.36),
		Vector3.new(fwx, pathY + 0.50, fwz),
		layout.parcelRotY,
		COLORS.granite,
		Enum.Material.Concrete,
		true,
		true
	)
	addBox(
		parent,
		"FountainBasinTall",
		ROLES.PROP,
		Vector3.new(0.46, 0.14, 0.46),
		Vector3.new(fwx, pathY + 0.98, fwz),
		layout.parcelRotY,
		COLORS.chrome,
		Enum.Material.Metal,
		true,
		false
	)
	-- 어린이용 낮은 수전 (동측 0.44m)
	local kwx, kwz = ParkParcel.localToWorld(14.64, 6.0)
	addBox(
		parent,
		"FountainColumnKids",
		ROLES.PROP,
		Vector3.new(0.30, 0.62, 0.30),
		Vector3.new(kwx, pathY + 0.35, kwz),
		layout.parcelRotY,
		COLORS.granite,
		Enum.Material.Concrete,
		true,
		true
	)
	addBox(
		parent,
		"FountainBasinKids",
		ROLES.PROP,
		Vector3.new(0.38, 0.12, 0.38),
		Vector3.new(kwx, pathY + 0.68, kwz),
		layout.parcelRotY,
		COLORS.chrome,
		Enum.Material.Metal,
		true,
		false
	)
	parts += 5

	-- 5c. 따뜻한 공원등 8기 (모든 EPDM 놀이패드 밖 외곽 잔디·산책로 경계에만 배치, 밤엔 NightLights 자동 점등)
	local lampSites: { { lx: number, lz: number } } = {
		{ lx = 17.8, lz = 2.6 }, -- 북측 출입구 · 안내판 옆
		{ lx = 13.0, lz = 9.8 }, -- 파고라 남동측 잔디 경계
		{ lx = 3.0, lz = 18.0 }, -- 서측 외곽 잔디 (그네 구역 바깥)
		{ lx = 37.6, lz = 12.6 }, -- 동측 외곽 잔디 (짚라인·성 사이 바깥)
		{ lx = 3.2, lz = 34.2 }, -- 서측 출입구 (현진3차 쪽)
		{ lx = 6.2, lz = 40.4 }, -- 서측 산책로 남측 경계 (시소·활동·유아 구역·산책로 바깥)
		{ lx = 33.8, lz = 41.2 }, -- 남동 외곽 잔디 (터널언덕 바깥)
		{ lx = 19.2, lz = 49.8 }, -- 남동 유아 구역 입구 바깥 잔디
	}
	for idx, lp in lampSites do
		local lwx, lwz = ParkParcel.localToWorld(lp.lx, lp.lz)
		if not ParkParcel.containsPoint(lwx, lwz, 1.5) then
			continue
		end
		local poleH = 3.2
		addBox(
			parent,
			string.format("ParkLampBase_%d", idx),
			ROLES.PROP,
			Vector3.new(0.24, 0.30, 0.24),
			Vector3.new(lwx, pathY + 0.15, lwz),
			layout.parcelRotY,
			COLORS.lampPole,
			Enum.Material.Metal,
			true,
			false
		)
		addBox(
			parent,
			string.format("ParkLampPole_%d", idx),
			ROLES.PROP,
			Vector3.new(0.10, poleH, 0.10),
			Vector3.new(lwx, pathY + poleH * 0.5, lwz),
			layout.parcelRotY,
			COLORS.lampPole,
			Enum.Material.Metal,
			true,
			false
		)
		local lens = addBox(
			parent,
			string.format("ParkLampLens_%d", idx),
			ROLES.PROP,
			Vector3.new(0.32, 0.34, 0.32),
			Vector3.new(lwx, pathY + poleH + 0.16, lwz),
			layout.parcelRotY,
			COLORS.lampLens,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 138, 9.5, 1.5, COLORS.lampGlow)
		addBox(
			parent,
			string.format("ParkLampCap_%d", idx),
			ROLES.PROP,
			Vector3.new(0.46, 0.08, 0.46),
			Vector3.new(lwx, pathY + poleH + 0.36, lwz),
			layout.parcelRotY,
			COLORS.lampPole,
			Enum.Material.Metal,
			false,
			false
		)
		parts += 4
	end

	-- 5d. 한국형 어린이놀이터 이용안내판 (noticeBoard 구역, 전화번호 0건, 1:1 캔버스 비율)
	local nb = layout.noticeBoard
	local nbRot = layout.parcelRotY + 12
	local rad = math.rad(nbRot)
	local rx, rz = math.cos(rad), -math.sin(rad)
	local bwM, bhM = 1.80, 1.15

	for _, sx in { -0.82, 0.82 } do
		addBox(
			parent,
			"NoticeBoardPost",
			ROLES.PROP,
			Vector3.new(0.09, 2.05, 0.09),
			Vector3.new(nb.cx + rx * sx, pathY + 1.025, nb.cz + rz * sx),
			nbRot,
			COLORS.fenceDark,
			Enum.Material.Metal,
			true,
			true
		)
		parts += 1
	end
	addBox(
		parent,
		"NoticeBoardRoof",
		ROLES.PROP,
		Vector3.new(bwM + 0.24, 0.10, 0.34),
		Vector3.new(nb.cx, pathY + 2.08, nb.cz),
		nbRot,
		COLORS.pergolaWood,
		Enum.Material.Wood,
		false,
		true
	)
	local panel = addBox(
		parent,
		"NoticeBoardPanel",
		ROLES.PROP,
		Vector3.new(bwM, bhM, 0.07),
		Vector3.new(nb.cx, pathY + 1.44, nb.cz),
		nbRot,
		COLORS.boardBg,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	parts += 2

	-- SurfaceGui (1:1 종횡비: 1.80 / 1.15 -> 512 x 327; TextWrapped 를 TextScaled 앞에 설정!)
	local cw = 512
	local ch = math.floor(cw / (bwM / bhM) + 0.5)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "NoticeGui_" .. face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(cw, ch)
		gui.MaxDistance = 95
		gui.LightInfluence = 0.88
		gui.ClipsDescendants = true
		gui.Parent = panel

		local bg = Instance.new("Frame")
		bg.Name = "Bg"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = COLORS.boardBg
		bg.BorderSizePixel = 0
		bg.Parent = gui

		local header = Instance.new("Frame")
		header.Name = "Header"
		header.Size = UDim2.fromScale(1, 0.24)
		header.BackgroundColor3 = COLORS.boardHeader
		header.BorderSizePixel = 0
		header.Parent = bg

		local hLbl = Instance.new("TextLabel")
		hLbl.Name = "HeaderText"
		hLbl.Size = UDim2.fromScale(0.92, 0.78)
		hLbl.Position = UDim2.fromScale(0.04, 0.11)
		hLbl.BackgroundTransparency = 1
		hLbl.Text = "정하 어린이공원 놀이터 이용안내"
		hLbl.TextScaled = true
		hLbl.TextColor3 = Color3.fromRGB(250, 252, 248)
		hLbl.FontFace =
			Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		hLbl.Parent = header

		local hStroke = Instance.new("UIStroke")
		hStroke.Color = hLbl.TextColor3
		hStroke.Thickness = 1.2
		hStroke.Parent = hLbl

		local body = Instance.new("TextLabel")
		body.Name = "RulesText"
		body.Size = UDim2.fromScale(0.90, 0.68)
		body.Position = UDim2.fromScale(0.05, 0.28)
		body.BackgroundTransparency = 1
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextYAlignment = Enum.TextYAlignment.Top
		body.Text =
			"1. 차례를 지키며 안전하게 이용하세요\n2. 그네 앞뒤로 가까이 지나가지 마세요\n3. 미끄럼틀은 거꾸로 올라가지 마세요\n4. 유아 구역은 보호자와 함께 이용해요\n5. 쓰레기는 되가져가 깨끗이 지켜요"
		body.TextWrapped = true
		body.TextScaled = true
		body.TextColor3 = COLORS.boardText
		body.FontFace =
			Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		body.Parent = bg

		local bodyConstraint = Instance.new("UITextSizeConstraint")
		bodyConstraint.MaxTextSize = 26
		bodyConstraint.MinTextSize = 10
		bodyConstraint.Parent = body
	end

	return parts
end

-- parent: JeonghaParkPlayground Model. ParkGround 하위 Folder 를 생성하고 총 파트 수를 반환한다.
function ParkGround.build(parent: Instance): number
	local folder = Instance.new("Folder")
	folder.Name = "ParkGround"
	folder.Parent = parent

	local parts = 0
	parts += buildEpdmSurfaces(folder)
	parts += buildCurvingPath(folder)
	parts += buildPerimeterFenceAndGates(folder)
	parts += buildShadeTrees(folder)
	parts += buildAmenities(folder)
	return parts
end

return ParkGround
