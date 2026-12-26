--!strict
-- 가로시설물 키트: 가로등 / 전봇대 / 가로수 / 버스정류장.
-- 좌표계: 원점 = 시설물 바닥 중앙, +X = 도로 방향(암/간판 방향), 단위 m.
-- record.params 스펙:
--   lamp: { height: number? = 8, arm: number? = 2.5 }
--   pole: { height: number? = 9, crossarm: boolean? = false, transformer: boolean? = false }
--   tree: { trunkHeight: number? = 2.5, crownSize: number? = 2.5, squareBollard: boolean? = false }
--   busstop: { width: number? = 6 }

local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local RoadIndex = require(script.Parent.Parent.Streetscape.RoadIndex)

local Roadside = {}

local COLORS = {
	concrete = Color3.fromRGB(178, 178, 172),
	lampPole = Color3.fromRGB(62, 66, 72),
	lampHead = Color3.fromRGB(235, 235, 225),
	lampLens = Color3.fromRGB(255, 246, 214),
	lightWarm = Color3.fromRGB(255, 232, 196), -- LED 가로등 빛(약간 따뜻한 흰색)
	bannerBg = Color3.fromRGB(242, 198, 38),
	bannerText = Color3.fromRGB(28, 30, 34),
	safetyYellow = Color3.fromRGB(240, 194, 36),
	safetyBlack = Color3.fromRGB(32, 34, 38),
	insulator = Color3.fromRGB(236, 240, 242),
	trunk = Color3.fromRGB(110, 82, 58),
	crownA = Color3.fromRGB(46, 110, 58),
	crownMid = Color3.fromRGB(54, 122, 64),
	crownB = Color3.fromRGB(62, 134, 70),
	soil = Color3.fromRGB(76, 58, 42),
	pitCurb = Color3.fromRGB(142, 140, 134),
	shelterBlue = Color3.fromRGB(38, 92, 160),
	shelterGray = Color3.fromRGB(150, 156, 162),
	glass = Color3.fromRGB(170, 205, 220),
	bench = Color3.fromRGB(120, 90, 60),
	signBg = Color3.fromRGB(30, 90, 160),
}

-- 가로등 1기: 콘크리트 기초 + 테이퍼드 원형 강관 지주 + 슬림 암/등기구 + LED 렌즈 + 어린이보호구역 배너
local function buildLamp(model: Model, params: any)
	local height = if params.height ~= nil then params.height :: number else 8
	local arm = if params.arm ~= nil then params.arm :: number else 2.2
	local function vCyl(
		name: string,
		y: number,
		h: number,
		dia: number,
		col: Color3,
		mat: Enum.Material,
		collide: boolean?
	): Part
		local p = Geometry.box({
			name = name,
			size = Vector3.new(h, dia, dia),
			position = Vector3.new(0, y, 0),
			color = col,
			parent = model,
			material = mat,
			shape = Enum.PartType.Cylinder,
			canCollide = if collide == nil then true else collide,
		})
		p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, 0, math.rad(90))
		p:SetAttribute("Role", "RoadsideLamp")
		return p
	end
	-- 콘크리트 기초 + 하부 플랜지 칼라 + 2단 테이퍼드 원형 강관 지주
	vCyl("LampBase", 0.28, 0.56, 0.44, COLORS.concrete, Enum.Material.Concrete, true)
	vCyl("LampCollarLower", 1.15, 1.2, 0.24, COLORS.lampPole, Enum.Material.Metal, true)
	vCyl(
		"LampPole",
		height * 0.5 + 0.4,
		height - 0.8,
		0.16,
		COLORS.lampPole,
		Enum.Material.Metal,
		true
	)
	vCyl("LampCap", height + 0.04, 0.10, 0.20, COLORS.lampPole, Enum.Material.Metal, false)
	-- 상부 완만한 경사 원형 암 (도로 쪽 +X)
	local armPart = Geometry.box({
		name = "LampArm",
		size = Vector3.new(arm, 0.10, 0.10),
		position = Vector3.new(arm * 0.5, height - 0.04, 0),
		color = COLORS.lampPole,
		parent = model,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
	})
	armPart.CFrame = CFrame.new(armPart.Position) * CFrame.Angles(0, 0, math.rad(8))
	armPart:SetAttribute("Role", "RoadsideLamp")
	-- 슬림 LED 코브라 등기구 + 하부 웜화이트 렌즈
	local head = Geometry.box({
		name = "LampHead",
		size = Vector3.new(0.76, 0.12, 0.30),
		position = Vector3.new(arm, height + 0.12, 0),
		color = Color3.fromRGB(92, 96, 102),
		parent = model,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	head:SetAttribute("Role", "RoadsideLamp")
	local lens = Geometry.box({
		name = "LampLens",
		size = Vector3.new(0.62, 0.04, 0.22),
		position = Vector3.new(arm, height + 0.04, 0),
		color = COLORS.lampLens,
		parent = model,
		material = Enum.Material.Neon,
		canCollide = false,
	})
	lens:SetAttribute("Role", "RoadsideLamp")
	Geometry.nightLight(lens, Enum.NormalId.Bottom, 120, 17, 2.4, COLORS.lightWarm)
	-- 어린이보호구역 배너 (강남1길 구간 및 기본 활성화)
	local showBanner = if params.schoolZone ~= nil
		then params.schoolZone == true
		else (params.arm == nil or params.arm <= 2.0)
	if showBanner then
		local banner = Geometry.sign(model, {
			name = "SchoolZoneBanner",
			size = Vector3.new(0.44, 1.02, 0.06),
			position = Vector3.new(0.28, 3.25, 0),
			text = "어린이보호구역\n천천히",
			textColor = COLORS.bannerText,
			backgroundColor = COLORS.bannerBg,
		})
		banner.CanCollide = false
		banner:SetAttribute("Role", "RoadsideLamp")
	end
end

-- 전봇대: 테이퍼드 콘크리트 전주 + 안전 래핑 + 발판 볼트 + 한전 번호표 + 2단 완철/세운 자기 애자 +
-- 통신 단자함 + 보안등 + 세운 원통형 주상변압기(부싱·브래킷 포함).
-- Streetscape/Utility.luau 가 PoleBody 를 찾아 전주 간 처진 가공선(Beam)과 상가 인입선을 자동 연결한다.
local function buildPole(model: Model, params: any)
	local height = if params.height ~= nil then params.height :: number else 10.5
	local function vCyl(
		name: string,
		pos: Vector3,
		h: number,
		dia: number,
		col: Color3,
		mat: Enum.Material,
		collide: boolean?
	): Part
		local p = Geometry.box({
			name = name,
			size = Vector3.new(h, dia, dia),
			position = pos,
			color = col,
			parent = model,
			material = mat,
			shape = Enum.PartType.Cylinder,
			canCollide = if collide == nil then true else collide,
		})
		p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, 0, math.rad(90))
		p:SetAttribute("Role", "RoadsidePole")
		return p
	end
	-- 테이퍼드 콘크리트 배전주 (하부 0.38m → 상부 0.29m)
	local poleLower = vCyl(
		"PoleBody",
		Vector3.new(0, height * 0.25, 0),
		height * 0.5,
		0.38,
		Color3.fromRGB(176, 174, 168),
		Enum.Material.Concrete,
		true
	)
	poleLower:SetAttribute("PoleHeight", height)
	poleLower:SetAttribute("RoadsideUtilityPole", true)
	vCyl(
		"PoleBodyUpper",
		Vector3.new(0, height * 0.75, 0),
		height * 0.5,
		0.29,
		Color3.fromRGB(172, 170, 164),
		Enum.Material.Concrete,
		true
	)
	-- 한국형 전봇대 하단 안전표시 띠 (학교 보호구역: 녹/백, 일반: 황/흑, Y = 0.5m ~ 2.2m)
	local ox = if type(params.offsetX) == "number" then params.offsetX else 0
	local oz = if type(params.offsetZ) == "number" then params.offsetZ else 0
	local inSchoolPerimeter = ox >= 60 and ox <= 175 and oz >= -90 and oz <= 90
	local isSchoolPole = if params.schoolZone ~= nil
		then params.schoolZone == true
		else inSchoolPerimeter
	local bandCount = 8
	local bandHeight = (2.2 - 0.5) / bandCount
	for i = 1, bandCount do
		local odd = i % 2 == 1
		local wrapColor = if isSchoolPole
			then (if odd then Color3.fromRGB(42, 132, 74) else Color3.fromRGB(238, 240, 236))
			else (if odd then COLORS.safetyYellow else COLORS.safetyBlack)
		vCyl(
			if isSchoolPole
				then (if odd then "SafetyWrap_Green" else "SafetyWrap_White")
				else (if odd then "SafetyWrap_Yellow" else "SafetyWrap_Black"),
			Vector3.new(0, 0.5 + (i - 0.5) * bandHeight, 0),
			bandHeight,
			0.405,
			wrapColor,
			Enum.Material.SmoothPlastic,
			false
		)
	end
	-- 한전 전주 번호표 + 발판 볼트 + 통신 케이블 클램프/단자함
	local numPlate = Geometry.sign(model, {
		name = "PoleNumberPlate",
		size = Vector3.new(0.24, 0.34, 0.02),
		position = Vector3.new(0, 2.65, 0.20),
		text = "한전\n정하",
		textColor = Color3.fromRGB(24, 52, 134),
		backgroundColor = Color3.fromRGB(236, 236, 232),
		doubleSided = false,
		face = Enum.NormalId.Back,
	})
	numPlate.CanCollide = false
	numPlate:SetAttribute("Role", "RoadsidePole")
	for k = 1, 6 do
		local sideSgn = if k % 2 == 0 then 1 else -1
		local bolt = Geometry.box({
			name = "PoleStepBolt",
			size = Vector3.new(0.18, 0.03, 0.03),
			position = Vector3.new(sideSgn * 0.22, 3.0 + k * 0.45, 0),
			color = Color3.fromRGB(78, 76, 72),
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
			castShadow = false,
		})
		bolt:SetAttribute("Role", "RoadsidePole")
	end
	local telBox = Geometry.box({
		name = "PoleTerminalBox",
		size = Vector3.new(0.28, 0.48, 0.18),
		position = Vector3.new(0.26, 4.6, 0),
		color = Color3.fromRGB(168, 172, 174),
		parent = model,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	telBox:SetAttribute("Role", "RoadsidePole")
	-- 상부 완철(특고압 3선) + 하부 완철(저압 2선) + 세운 자기 애자(Insulator)
	if params.crossarm ~= false then
		local topY = height - 0.55
		local arm1 = Geometry.box({
			name = "Crossarm1",
			size = Vector3.new(2.2, 0.11, 0.11),
			position = Vector3.new(0, topY, 0),
			color = Color3.fromRGB(112, 116, 120),
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		arm1:SetAttribute("Role", "RoadsidePole")
		for _, ix in { -0.95, 0, 0.95 } do
			vCyl(
				"Insulator",
				Vector3.new(ix, topY + 0.15, 0),
				0.24,
				0.13,
				COLORS.insulator,
				Enum.Material.Glass,
				false
			)
		end
		local lvY = height - 1.55
		local arm2 = Geometry.box({
			name = "Crossarm2",
			size = Vector3.new(1.5, 0.09, 0.09),
			position = Vector3.new(0, lvY, 0),
			color = Color3.fromRGB(112, 116, 120),
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		arm2:SetAttribute("Role", "RoadsidePole")
		for _, ix in { -0.60, 0.60 } do
			vCyl(
				"Insulator",
				Vector3.new(ix, lvY + 0.13, 0),
				0.20,
				0.11,
				COLORS.insulator,
				Enum.Material.Glass,
				false
			)
		end
	end
	-- 보안등 암 및 LED 등기구 (차도 쪽 -X 방향 — 동측 보도 전주가 서쪽 차도를 비춤)
	if params.streetlamp ~= false then
		local lampY = height - 2.65
		local arm = Geometry.box({
			name = "PoleLampArm",
			size = Vector3.new(1.45, 0.07, 0.07),
			position = Vector3.new(-0.76, lampY, 0),
			color = Color3.fromRGB(116, 120, 126),
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		arm:SetAttribute("Role", "RoadsidePole")
		local head = Geometry.box({
			name = "PoleLampHead",
			size = Vector3.new(0.56, 0.11, 0.26),
			position = Vector3.new(-1.46, lampY - 0.02, 0),
			color = Color3.fromRGB(76, 80, 86),
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		head:SetAttribute("Role", "RoadsidePole")
		local poleLens = Geometry.box({
			name = "PoleLampLens",
			size = Vector3.new(0.44, 0.04, 0.20),
			position = Vector3.new(-1.46, lampY - 0.08, 0),
			color = COLORS.lampLens,
			parent = model,
			material = Enum.Material.Neon,
			canCollide = false,
		})
		poleLens:SetAttribute("Role", "RoadsidePole")
		Geometry.nightLight(poleLens, Enum.NormalId.Bottom, 115, 15, 2.0, COLORS.lightWarm)
	end
	-- 세운 원통형 주상변압기 + 상부 자기 부싱 + 지지 브래킷 (기존 수평 회전 버그 수정!)
	if params.transformer == true then
		local tPos = Vector3.new(0.46, height - 3.1, 0)
		vCyl(
			"Transformer",
			tPos,
			1.08,
			0.58,
			Color3.fromRGB(148, 152, 154),
			Enum.Material.Metal,
			false
		)
		vCyl(
			"TransformerCap",
			tPos + Vector3.new(0, 0.56, 0),
			0.06,
			0.62,
			Color3.fromRGB(122, 126, 130),
			Enum.Material.Metal,
			false
		)
		for _, bz in { -0.14, 0.14 } do
			vCyl(
				"TransformerBushing",
				tPos + Vector3.new(0, 0.70, bz),
				0.24,
				0.09,
				COLORS.insulator,
				Enum.Material.Glass,
				false
			)
		end
		local brk = Geometry.box({
			name = "TransformerBracket",
			size = Vector3.new(0.42, 0.10, 0.16),
			position = Vector3.new(0.24, height - 3.68, 0),
			color = Color3.fromRGB(102, 106, 110),
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		brk:SetAttribute("Role", "RoadsidePole")
	end
end

-- 가로수: 보도 식수대/수목보호판(TreeGrate) + PBR MeshPart 템플릿(없으면 프로시저럴 폴백) + 보호틀 4개(선택)
local function buildTree(model: Model, params: any)
	local trunkHeight = if params.trunkHeight ~= nil then params.trunkHeight :: number else 2.5
	local crownSize = if params.crownSize ~= nil then params.crownSize :: number else 2.5
	local baseY = if (params.offsetY or 0) > 0 then 0 else 0.34
	-- 보도 식수대 화강석 테두리 + 주철 수목보호판 (TreeGrate 윗면을 5mm 높여 Z-파이팅 방지, offsetY 이중 상승 방지)
	Geometry.box({
		name = "TreePitCurb",
		size = Vector3.new(1.36, 0.08, 1.36),
		position = Vector3.new(0, baseY, 0),
		color = COLORS.pitCurb,
		parent = model,
		material = Enum.Material.Granite,
		canCollide = false,
	})
	Geometry.box({
		name = "TreePit",
		size = Vector3.new(1.18, 0.06, 1.18),
		position = Vector3.new(0, baseY, 0),
		color = COLORS.soil,
		parent = model,
		material = Enum.Material.Ground,
		canCollide = false,
	})
	Geometry.box({
		name = "TreeGrate",
		size = Vector3.new(1.18, 0.04, 1.18),
		position = Vector3.new(0, baseY + 0.025, 0),
		color = Color3.fromRGB(54, 56, 58),
		parent = model,
		material = Enum.Material.DiamondPlate,
		canCollide = false,
	})

	if MeshTemplates.has("Tree_Deciduous") then
		local tmplName = if params.species == "ginkgo" and MeshTemplates.has("Tree_Ginkgo")
			then "Tree_Ginkgo"
			else "Tree_Deciduous"
		local ox = if type(params.offsetX) == "number" then params.offsetX else 0
		local oz = if type(params.offsetZ) == "number" then params.offsetZ else 0
		local yawRad = ((math.abs(math.floor(ox * 17 + oz * 31)) % 360) * math.pi) / 180
		local targetH = math.clamp(trunkHeight + crownSize * 1.35, 5.2, 8.2)
		MeshTemplates.place(tmplName, model, {
			positionM = Vector3.new(0, baseY, 0),
			targetHeightM = targetH,
			yawRad = yawRad,
			role = "CanopyMesh",
			partName = "CanopyMesh",
			canCollide = false,
			castShadow = true,
		})
		local col = Geometry.box({
			name = "TrunkCollider",
			size = Vector3.new(2.6, 0.28, 0.28),
			position = Vector3.new(0, baseY + 1.30, 0),
			color = COLORS.trunk,
			parent = model,
			material = Enum.Material.Wood,
			shape = Enum.PartType.Cylinder,
			transparency = 1,
			castShadow = false,
			canCollide = true,
		})
		col.CFrame = col.CFrame * CFrame.Angles(0, 0, math.rad(90))
		if params.species == "ginkgo" then
			model:SetAttribute("Species", "ginkgo")
			model:SetAttribute("SpeciesSource", params.speciesSource)
			model:SetAttribute("SpeciesVerified", params.speciesVerified == true)
			if params.surveyTreeId then
				model:SetAttribute("KFSId", params.surveyTreeId)
				model:SetAttribute("KFS_DBH", params.surveyDbhValue)
				model:SetAttribute("KFSPositionVerified", true)
				model:SetAttribute("CrownGeometryVerified", false)
			end
		end
	else
		-- 프로시저럴 폴백: 줄기 + 수관 3단 (CrownLower / CrownMid / CrownUpper)
		Geometry.box({
			name = "Trunk",
			size = Vector3.new(0.32, trunkHeight, 0.32),
			position = Vector3.new(0, trunkHeight / 2, 0),
			color = COLORS.trunk,
			parent = model,
			material = Enum.Material.Wood,
		})
		Geometry.box({
			name = "CrownLower",
			size = Vector3.new(crownSize, crownSize * 0.88, crownSize),
			position = Vector3.new(-0.18, trunkHeight + crownSize * 0.28, 0.12),
			color = COLORS.crownA,
			parent = model,
			material = Enum.Material.Grass,
			shape = Enum.PartType.Ball,
		})
		Geometry.box({
			name = "CrownMid",
			size = Vector3.new(crownSize * 0.92, crownSize * 0.84, crownSize * 0.92),
			position = Vector3.new(0.2, trunkHeight + crownSize * 0.56, -0.14),
			color = COLORS.crownMid,
			parent = model,
			material = Enum.Material.Grass,
			shape = Enum.PartType.Ball,
		})
		Geometry.box({
			name = "CrownUpper",
			size = Vector3.new(crownSize * 0.78, crownSize * 0.76, crownSize * 0.78),
			position = Vector3.new(0, trunkHeight + crownSize * 0.88, 0),
			color = COLORS.crownB,
			parent = model,
			material = Enum.Material.Grass,
			shape = Enum.PartType.Ball,
		})
		if params.species == "ginkgo" then
			local profiles = {
				CrownLower = { 0.84, 1.07, Color3.fromRGB(94, 132, 54) },
				CrownMid = { 0.80, 1.12, Color3.fromRGB(104, 142, 58) },
				CrownUpper = { 0.73, 1.08, Color3.fromRGB(114, 151, 65) },
			}
			for name, style in pairs(profiles) do
				local p = model:FindFirstChild(name)
				if p and p:IsA("BasePart") then
					p.Size = Vector3.new(
						p.Size.X * (style[1] :: number),
						p.Size.Y * (style[2] :: number),
						p.Size.Z * (style[1] :: number)
					)
					p.Color = style[3] :: Color3
				end
			end
			model:SetAttribute("Species", "ginkgo")
			model:SetAttribute("SpeciesSource", params.speciesSource)
			model:SetAttribute("SpeciesVerified", params.speciesVerified == true)
			if params.surveyTreeId then
				model:SetAttribute("KFSId", params.surveyTreeId)
				model:SetAttribute("KFS_DBH", params.surveyDbhValue)
				model:SetAttribute("KFSPositionVerified", true)
				model:SetAttribute("CrownGeometryVerified", false)
			end
		end
	end
	-- 보호틀 4개
	if params.squareBollard == true then
		local half = 0.7
		for _, sx in { 1, -1 } do
			for _, sz in { 1, -1 } do
				Geometry.box({
					name = "Bollard",
					size = Vector3.new(0.15, 0.8, 0.15),
					position = Vector3.new(sx * half, 0.4, sz * half),
					color = COLORS.concrete,
					parent = model,
					material = Enum.Material.Concrete,
				})
			end
		end
	end
end

-- 버스정류장: 지붕 + 기둥 4개 + 뒷면 유리 + 벤치 + 표지판
local function buildBusstop(model: Model, params: any)
	local width = if params.width ~= nil then params.width :: number else 6
	local depth = 2.0
	local pillarH = 2.5
	-- 기둥 4개
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			Geometry.box({
				name = "ShelterPillar",
				size = Vector3.new(0.15, pillarH, 0.15),
				position = Vector3.new(sx * (width / 2 - 0.1), pillarH / 2, sz * (depth / 2 - 0.1)),
				color = COLORS.shelterGray,
				parent = model,
				material = Enum.Material.Metal,
			})
		end
	end
	-- 지붕
	Geometry.box({
		name = "ShelterRoof",
		size = Vector3.new(width, 0.2, depth + 0.2),
		position = Vector3.new(0, pillarH + 0.1, 0),
		color = COLORS.shelterBlue,
		parent = model,
		material = Enum.Material.Metal,
	})
	-- 뒷면 유리
	Geometry.box({
		name = "ShelterGlass",
		size = Vector3.new(width - 0.3, 1.6, 0.1),
		position = Vector3.new(0, 1.3, -(depth / 2 - 0.1)),
		color = COLORS.glass,
		parent = model,
		material = Enum.Material.Glass,
		transparency = 0.3,
		canCollide = false,
	})
	-- 벤치 1개
	Geometry.box({
		name = "Bench",
		size = Vector3.new(width - 1.0, 0.12, 0.5),
		position = Vector3.new(0, 0.6, -0.4),
		color = COLORS.bench,
		parent = model,
		material = Enum.Material.Wood,
	})
	-- 표지판 기둥
	local signX = width / 2 + 1.0
	Geometry.box({
		name = "SignPole",
		size = Vector3.new(0.12, 2.6, 0.12),
		position = Vector3.new(signX, 1.3, 0),
		color = COLORS.shelterGray,
		parent = model,
		material = Enum.Material.Metal,
	})
	local board = Geometry.sign(model, {
		name = "BusSign",
		size = Vector3.new(1.4, 0.5, 0.1),
		position = Vector3.new(signX, 2.5, 0),
		text = "버스정류장",
		textColor = Color3.fromRGB(255, 255, 255),
		backgroundColor = COLORS.signBg,
	})
	-- 간판 비충돌
	board.CanCollide = false
end

function Roadside.build(record: any): Model
	local params = record.params or {}
	local model = Instance.new("Model")
	model.Name = record.name or "Roadside"

	-- note_street_sites: 한국 아파트 단지(Data/Sites) 내부는 지중화 구역 — 전주·가로등·정류장 배치 생략
	local ox = params.offsetX or 0
	local oz = params.offsetZ or 0
	local oy = params.offsetY or 0
	if
		(record.kind == "pole" or record.kind == "lamp" or record.kind == "busstop")
		and RoadIndex.isInsideSite(ox, oz)
	then
		model:SetAttribute("blockId", record.id)
		model:SetAttribute("skippedInsideSite", true)
		return model
	end

	if record.kind == "lamp" then
		buildLamp(model, params)
	elseif record.kind == "pole" then
		buildPole(model, params)
	elseif record.kind == "tree" then
		buildTree(model, params)
	elseif record.kind == "busstop" then
		buildBusstop(model, params)
	else
		error("unknown roadside kind: " .. tostring(record.kind))
	end

	-- record.params의 offsetX/offsetZ로 각 파트를 수평 이동 (Y 높이는 그대로 유지)
	if ox ~= 0 or oz ~= 0 or oy ~= 0 then
		local delta = Vector3.new(Geometry.m2s(ox), Geometry.m2s(oy), Geometry.m2s(oz))
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = d.CFrame + delta
			end
		end
	end

	model:SetAttribute("blockId", record.id)
	model:SetAttribute("verified", record.verified == true)

	return model
end

return Roadside
