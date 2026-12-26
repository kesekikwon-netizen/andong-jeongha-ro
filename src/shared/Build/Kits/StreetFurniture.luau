--!strict
--!native
-- 한국형 거리 소품 키트. Streets 데이터(학교 둘레 8구간)를 받아
-- 3등 차량용 / 2등 보행용 신호등, 어린이보호구역 무인단속카메라, 알록달록 구형 볼라드 안전난간,
-- 옐로카펫, 교통표지(어린이보호구역·30·횡단보도·CCTV·도로명판), 소화전, 분리수거 쓰레기통,
-- 안내 게시판, 자전거 거치대·자전거, 주차 스쿠터, 러버콘, 버스정류장 쉘터를 배치한다.
--
-- 좌표계: Street.build 와 동일한 "회전 전" 좌표계(원점 = 학교 정문, 단위 m).
-- 회전은 도로축 피벗 기준 rotationY 회전으로 마지막에 한 번 적용한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Street = require(script.Parent.Street)

local StreetFurniture = {}

local COLORS = {
	pole = Color3.fromRGB(118, 124, 130),
	poleDark = Color3.fromRGB(64, 68, 74),
	poleGreen = Color3.fromRGB(46, 128, 72),
	poleWhite = Color3.fromRGB(236, 238, 234),
	yellow = Color3.fromRGB(232, 186, 40),
	yellowCarpet = Color3.fromRGB(224, 182, 42),
	red = Color3.fromRGB(214, 52, 44),
	redOff = Color3.fromRGB(66, 30, 28),
	green = Color3.fromRGB(52, 186, 94),
	greenOff = Color3.fromRGB(28, 56, 36),
	amber = Color3.fromRGB(240, 174, 38),
	amberOff = Color3.fromRGB(68, 54, 24),
	housing = Color3.fromRGB(36, 38, 42),
	hydrant = Color3.fromRGB(196, 44, 38),
	binBody = Color3.fromRGB(64, 72, 76),
	binGreen = Color3.fromRGB(48, 114, 74),
	binBlue = Color3.fromRGB(44, 102, 164),
	bollard = Color3.fromRGB(68, 72, 78),
	bollardBand = Color3.fromRGB(232, 190, 52),
	coneOrange = Color3.fromRGB(224, 76, 34),
	signBlue = Color3.fromRGB(26, 78, 148),
	signWhite = Color3.fromRGB(238, 240, 242),
	shelterBlue = Color3.fromRGB(38, 92, 160),
	shelterGray = Color3.fromRGB(148, 154, 160),
	stainless = Color3.fromRGB(206, 210, 214),
	glass = Color3.fromRGB(170, 205, 220),
	bench = Color3.fromRGB(124, 94, 64),
	concrete = Color3.fromRGB(168, 166, 160),
	rubber = Color3.fromRGB(36, 38, 40),
	cameraWhite = Color3.fromRGB(234, 236, 236),
}

-- 도로 코드명 → 실제 한국어 도로명판 문구
local KOREAN_STREET_NAMES: { [string]: string } = {
	SchoolEast = "강남1길",
	SchoolNorth = "강남5길",
	SchoolSouth = "강남1길",
	SchoolWest = "강남5길",
	Gangnam6Gil = "강남6길",
	Gangnam6GilEast = "강남6길",
	Gangnam7Gil = "강남7길",
	SouthLane = "강남1길",
}

local MAX_PARTS_SCHOOL = 340
local MAX_PARTS_OTHER = 85

type StreetRecord = {
	name: string?,
	vertical: boolean?,
	rotationY: number?,
	x: number?,
	z: number?,
	xCenter: number?,
	zCenter: number?,
	length: number,
	width: number,
	sidewalk: number?,
	crosswalkX: number?,
	crosswalkZ: number?,
	centerLine: string?,
	schoolZone: boolean?,
	cuts: any?,
}

local function crossAt(street: StreetRecord): number?
	if street.vertical == true then
		return street.crosswalkZ
	end
	return street.crosswalkX
end

-- 세운 원기둥 헬퍼 (Roblox Cylinder 축 = 로컬 X → Z 축 90° 회전)
local function uprightCyl(
	parent: Instance,
	name: string,
	pos: Vector3,
	height: number,
	dia: number,
	color: Color3,
	mat: Enum.Material,
	collide: boolean?,
	role: string?
): Part
	local p = Geometry.box({
		name = name,
		size = Vector3.new(height, dia, dia),
		position = pos,
		color = color,
		parent = parent,
		material = mat,
		shape = Enum.PartType.Cylinder,
		canCollide = if collide == nil then true else collide,
		castShadow = height >= 1.5,
	})
	p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, 0, math.rad(90))
	if role then
		p:SetAttribute("Role", role)
	end
	return p
end

-- 수평 원기둥(로컬 축을 yaw 방향으로 눕힌다: Cylinder 축 X → yaw + 90° 회전하면 Z 방향)
local function horizCyl(
	parent: Instance,
	name: string,
	pos: Vector3,
	length: number,
	dia: number,
	yawDeg: number,
	color: Color3,
	mat: Enum.Material,
	collide: boolean?,
	role: string?
): Part
	local p = Geometry.box({
		name = name,
		size = Vector3.new(length, dia, dia),
		position = pos,
		color = color,
		parent = parent,
		material = mat,
		shape = Enum.PartType.Cylinder,
		canCollide = if collide == nil then false else collide,
		castShadow = false,
	})
	p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, math.rad(yawDeg), 0)
	if role then
		p:SetAttribute("Role", role)
	end
	return p
end

-- cuts 구간(교차로/옆길 입구)과 겹치는지 판정
local function inSideCut(street: StreetRecord, side: number, along: number, pad: number): boolean
	local cuts = street.cuts
	if not cuts or not cuts.side then
		return false
	end
	for _, c in cuts.side[side] or {} do
		if along >= c[1] - pad and along <= c[2] + pad then
			return true
		end
	end
	return false
end

-- ── 3등 차량용 신호등 (보도 위 기둥 + 차도 쪽으로 뻗는 캔티레버 암) ──
-- inDir: 차도 중심을 향하는 단위벡터(±X for vertical, ±Z for horizontal)
local function buildVehicleSignal(
	parent: Instance,
	pos: Vector3,
	inDir: Vector3,
	vertical: boolean
): number
	local reach = 3.4
	local h = 5.4
	-- 기초 플랜지 + 원형 강관 지주 (보도 위 y=0.45 시작)
	uprightCyl(
		parent,
		"SignalBase",
		pos + Vector3.new(0, 0.2, 0),
		0.4,
		0.46,
		COLORS.concrete,
		Enum.Material.Concrete,
		true,
		"StreetSignal"
	)
	uprightCyl(
		parent,
		"SignalPole",
		pos + Vector3.new(0, h / 2, 0),
		h,
		0.20,
		COLORS.pole,
		Enum.Material.Metal,
		true,
		"StreetSignal"
	)
	-- 캔티레버 가로 암 (inDir 방향)
	local armYaw = if vertical then 0 else 90
	local armMid = pos + inDir * (reach * 0.5) + Vector3.new(0, h - 0.25, 0)
	horizCyl(
		parent,
		"SignalArm",
		armMid,
		reach,
		0.13,
		armYaw,
		COLORS.pole,
		Enum.Material.Metal,
		false,
		"StreetSignal"
	)
	-- 신호등 함체 (가로 3등, 차량 진입 방향을 본다; 가로 암 아래에 밀착)
	local headPos = pos + inDir * (reach - 0.55) + Vector3.new(0, h - 0.48, 0)
	local headSize = if vertical
		then Vector3.new(1.15, 0.38, 0.34)
		else Vector3.new(0.34, 0.38, 1.15)
	local head = Geometry.box({
		name = "SignalHead",
		size = headSize,
		position = headPos,
		color = COLORS.housing,
		parent = parent,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	head:SetAttribute("Role", "StreetSignal")
	-- 3등 렌즈: 녹색 1등만 점등(Neon), 적/황은 꺼진 어두운 렌즈(SmoothPlastic)
	local lensColors = { COLORS.redOff, COLORS.amberOff, COLORS.green }
	local lensMats =
		{ Enum.Material.SmoothPlastic, Enum.Material.SmoothPlastic, Enum.Material.Neon }
	for i = 1, 3 do
		local off = (i - 2) * 0.34
		local lPos = headPos
			+ (if vertical then Vector3.new(off, 0, 0.18) else Vector3.new(0.18, 0, off))
		local lSize = if vertical
			then Vector3.new(0.24, 0.24, 0.05)
			else Vector3.new(0.05, 0.24, 0.24)
		local lens = Geometry.box({
			name = "SignalLens" .. tostring(i),
			size = lSize,
			position = lPos,
			color = lensColors[i],
			parent = parent,
			material = lensMats[i],
			canCollide = false,
			castShadow = false,
		})
		lens:SetAttribute("Role", "StreetSignal")
	end
	return 7
end

-- ── 2등 보행용 신호등 (보도 위, 적색 1등만 점등 — 동시 점등 버그 제거) ──
local function buildPedestrianSignal(
	parent: Instance,
	pos: Vector3,
	inDir: Vector3,
	vertical: boolean
): number
	uprightCyl(
		parent,
		"PedSignalBase",
		pos + Vector3.new(0, 0.12, 0),
		0.24,
		0.32,
		COLORS.concrete,
		Enum.Material.Concrete,
		true,
		"StreetSignal"
	)
	uprightCyl(
		parent,
		"PedSignalPole",
		pos + Vector3.new(0, 1.55, 0),
		3.1,
		0.12,
		COLORS.pole,
		Enum.Material.Metal,
		true,
		"StreetSignal"
	)
	local headPos = pos + inDir * 0.16 + Vector3.new(0, 2.72, 0)
	local headSize = if vertical
		then Vector3.new(0.24, 0.72, 0.32)
		else Vector3.new(0.32, 0.72, 0.24)
	local head = Geometry.box({
		name = "PedSignalHead",
		size = headSize,
		position = headPos,
		color = COLORS.housing,
		parent = parent,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	head:SetAttribute("Role", "StreetSignal")
	-- 적색(상) 점등, 녹색(하) 소등 — 보행자는 건너편 차도 방향(inDir)을 바라본다
	local faceOff = inDir * 0.125
	local lensSize = if vertical
		then Vector3.new(0.04, 0.24, 0.24)
		else Vector3.new(0.24, 0.24, 0.04)
	local red = Geometry.box({
		name = "PedSignalRed",
		size = lensSize,
		position = headPos + faceOff + Vector3.new(0, 0.16, 0),
		color = COLORS.red,
		parent = parent,
		material = Enum.Material.Neon,
		canCollide = false,
		castShadow = false,
	})
	red:SetAttribute("Role", "StreetSignal")
	local green = Geometry.box({
		name = "PedSignalGreen",
		size = lensSize,
		position = headPos + faceOff + Vector3.new(0, -0.16, 0),
		color = COLORS.greenOff,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		castShadow = false,
	})
	green:SetAttribute("Role", "StreetSignal")
	return 5
end

-- ── 어린이보호구역 무인교통단속장비(과속카메라 캔티레버 갠트리) ──
-- 로드뷰(1207645839 등) 실측: 회색 원형 강관 지주 + 가로 붐 + 백색 단속카메라 하우징 + IR 플래시 +
-- "어린이보호구역 30" 황색 LED 안내판 + 원형 "30" 제한속도 표지 + 황색 점멸등.
local function buildSpeedCamera(
	parent: Instance,
	pos: Vector3,
	inDir: Vector3,
	vertical: boolean
): number
	local h = 6.1
	local reach = 3.9
	local armYaw = if vertical then 0 else 90
	local signYaw = if vertical then 0 else 90
	local parts = 0
	uprightCyl(
		parent,
		"SpeedCamBase",
		pos + Vector3.new(0, 0.22, 0),
		0.44,
		0.48,
		COLORS.concrete,
		Enum.Material.Concrete,
		true,
		"StreetSpeedCam"
	)
	uprightCyl(
		parent,
		"SpeedCamPole",
		pos + Vector3.new(0, h / 2, 0),
		h,
		0.22,
		COLORS.pole,
		Enum.Material.Metal,
		true,
		"StreetSpeedCam"
	)
	parts += 2
	-- 하단 노란/검정 안전 래핑(0.5..1.8m)
	for k = 0, 3 do
		uprightCyl(
			parent,
			"SpeedCamWrap",
			pos + Vector3.new(0, 0.65 + k * 0.30, 0),
			0.29,
			0.235,
			if k % 2 == 0 then COLORS.yellow else COLORS.housing,
			Enum.Material.SmoothPlastic,
			false,
			"StreetSpeedCam"
		)
		parts += 1
	end
	-- 상단 캔티레버 가로 붐
	horizCyl(
		parent,
		"SpeedCamArm",
		pos + inDir * (reach * 0.5) + Vector3.new(0, h - 0.30, 0),
		reach,
		0.14,
		armYaw,
		COLORS.pole,
		Enum.Material.Metal,
		false,
		"StreetSpeedCam"
	)
	parts += 1
	-- 붐-카메라 하우징 연결 브래킷 (공중 이격 제거)
	local camAnchor = pos + inDir * (reach - 0.65)
	uprightCyl(
		parent,
		"SpeedCamBracket",
		camAnchor + Vector3.new(0, h - 0.39, 0),
		0.16,
		0.065,
		COLORS.poleDark,
		Enum.Material.Metal,
		false,
		"StreetSpeedCam"
	)
	parts += 1
	-- 카메라 본체 (Blender 템플릿 우선, 프로시저럴 폴백)
	local placedMesh = false
	if MeshTemplates.has("Street_SpeedCamera") then
		local _, n = MeshTemplates.place("Street_SpeedCamera", parent, {
			positionM = camAnchor + Vector3.new(0, h - 0.70, 0),
			targetHeightM = 0.31,
			yawRad = math.rad(signYaw),
			role = "StreetSpeedCam",
			modelName = "SpeedCamera",
			canCollide = false,
		})
		if n > 0 then
			parts += n
			placedMesh = true
		end
	end
	if not placedMesh then
		local camPos = camAnchor + Vector3.new(0, h - 0.56, 0)
		local camBody = Geometry.box({
			name = "SpeedCamHousing",
			size = if vertical
				then Vector3.new(0.32, 0.28, 0.58)
				else Vector3.new(0.58, 0.28, 0.32),
			position = camPos,
			color = COLORS.cameraWhite,
			parent = parent,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		camBody:SetAttribute("Role", "StreetSpeedCam")
		local visor = Geometry.box({
			name = "SpeedCamVisor",
			size = if vertical
				then Vector3.new(0.35, 0.03, 0.68)
				else Vector3.new(0.68, 0.03, 0.35),
			position = camPos
				+ (if vertical then Vector3.new(0, 0.155, 0.05) else Vector3.new(0.05, 0.155, 0)),
			color = COLORS.cameraWhite,
			parent = parent,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		visor:SetAttribute("Role", "StreetSpeedCam")
		local lensHood = Geometry.box({
			name = "SpeedCamLens",
			size = if vertical
				then Vector3.new(0.22, 0.18, 0.10)
				else Vector3.new(0.10, 0.18, 0.22),
			position = camPos
				+ (if vertical then Vector3.new(0, -0.02, 0.30) else Vector3.new(0.30, -0.02, 0)),
			color = COLORS.housing,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
		})
		lensHood:SetAttribute("Role", "StreetSpeedCam")
		parts += 3
	end
	-- 황색 LED 안내판("어린이보호구역 30 과속단속") — 가로 붐 하단에 밀착
	local ledBoard = Geometry.sign(parent, {
		name = "SpeedCamBoard",
		size = Vector3.new(1.55, 0.58, 0.10),
		position = pos + inDir * (reach * 0.45) + Vector3.new(0, h - 0.65, 0),
		text = "어린이보호구역\n30 과속단속",
		textColor = COLORS.housing,
		backgroundColor = COLORS.yellow,
		rotationY = signYaw,
	})
	ledBoard.CanCollide = false
	ledBoard:SetAttribute("Role", "StreetSpeedCam")
	parts += 1
	-- 원형 30 제한속도 표지판(가로 붐 안쪽)
	local sign30Pos = pos + inDir * 1.15 + Vector3.new(0, h - 0.65, 0)
	local sign30Ring = Geometry.box({
		name = "SpeedCam30Ring",
		size = Vector3.new(0.05, 0.64, 0.64),
		position = sign30Pos,
		color = COLORS.red,
		parent = parent,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
	})
	sign30Ring.CFrame = CFrame.new(sign30Ring.Position)
		* CFrame.Angles(0, math.rad(if vertical then 90 else 0), 0)
	sign30Ring:SetAttribute("Role", "StreetSpeedCam")
	local sign30Face = Geometry.sign(parent, {
		name = "SpeedCam30Text",
		size = Vector3.new(0.46, 0.46, 0.06),
		position = sign30Pos,
		text = "30",
		textColor = COLORS.housing,
		backgroundColor = COLORS.signWhite,
		rotationY = signYaw,
	})
	sign30Face.CanCollide = false
	sign30Face:SetAttribute("Role", "StreetSpeedCam")
	-- 상단 황색 경광등 (가로 붐 상단에 밀착)
	local beacon = Geometry.box({
		name = "SpeedCamBeacon",
		size = Vector3.new(0.20, 0.18, 0.18),
		position = camAnchor + Vector3.new(0, h - 0.14, 0),
		color = COLORS.amber,
		parent = parent,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Cylinder,
		canCollide = false,
	})
	beacon.CFrame = CFrame.new(beacon.Position) * CFrame.Angles(0, 0, math.rad(90))
	beacon:SetAttribute("Role", "StreetSpeedCam")
	parts += 3
	return parts
end

-- ── 한국형 횡단보도 / 어린이보호구역 표지판 (녹·백 보호구역 래핑 원형 지주) ──
local function buildSchoolZoneSignPost(
	parent: Instance,
	pos: Vector3,
	yaw: number,
	kind: "crossing" | "schoolzone" | "cctv"
): number
	local h = 2.85
	uprightCyl(
		parent,
		"SchoolSignPole",
		pos + Vector3.new(0, h / 2, 0),
		h,
		0.075,
		COLORS.pole,
		Enum.Material.Metal,
		true,
		"StreetSign"
	)
	-- 녹색/백색 어린이보호구역 기둥 래핑 (0.4..1.7m — 로드뷰 05_junction_north_end.webp 실측)
	for k = 0, 3 do
		uprightCyl(
			parent,
			"SchoolSignWrap",
			pos + Vector3.new(0, 0.55 + k * 0.30, 0),
			0.29,
			0.095,
			if k % 2 == 0 then COLORS.poleGreen else COLORS.poleWhite,
			Enum.Material.SmoothPlastic,
			false,
			"StreetSign"
		)
	end
	if kind == "crossing" then
		local board = Geometry.sign(parent, {
			name = "CrossingSignBoard",
			size = Vector3.new(0.62, 0.62, 0.04),
			position = pos + Vector3.new(0, 2.48, 0),
			text = "횡단보도",
			textColor = COLORS.signWhite,
			backgroundColor = COLORS.signBlue,
			rotationY = yaw,
		})
		board.CanCollide = false
		board:SetAttribute("Role", "StreetSign")
		return 6
	elseif kind == "cctv" then
		local board = Geometry.sign(parent, {
			name = "CctvSignBoard",
			size = Vector3.new(0.95, 0.38, 0.05),
			position = pos + Vector3.new(0, 2.55, 0),
			text = "어린이보호 CCTV 작동중",
			textColor = COLORS.housing,
			backgroundColor = COLORS.yellow,
			rotationY = yaw,
		})
		board.CanCollide = false
		board:SetAttribute("Role", "StreetSign")
		return 6
	else
		local topBoard = Geometry.sign(parent, {
			name = "SchoolZoneSignBoard",
			size = Vector3.new(0.84, 0.56, 0.04),
			position = pos + Vector3.new(0, 2.68, 0),
			text = "어린이\n보호구역",
			textColor = COLORS.housing,
			backgroundColor = COLORS.yellow,
			rotationY = yaw,
		})
		topBoard.CanCollide = false
		topBoard:SetAttribute("Role", "StreetSign")
		local limitBoard = Geometry.sign(parent, {
			name = "SpeedLimit30Board",
			size = Vector3.new(0.56, 0.56, 0.04),
			position = pos + Vector3.new(0, 2.02, 0),
			text = "30",
			textColor = COLORS.red,
			backgroundColor = COLORS.signWhite,
			rotationY = yaw,
		})
		limitBoard.CanCollide = false
		limitBoard:SetAttribute("Role", "StreetSign")
		return 7
	end
end

-- ── 소화전 (국내형 빨간 주철 소화전 — Blender 템플릿 우선, 프로시저럴 폴백) ──
local function buildHydrant(parent: Instance, pos: Vector3, yaw: number): number
	if MeshTemplates.has("Street_Hydrant") then
		local _, n = MeshTemplates.place("Street_Hydrant", parent, {
			positionM = pos,
			targetHeightM = 0.92,
			yawRad = math.rad(yaw),
			role = "StreetHydrant",
			modelName = "Hydrant",
			canCollide = true,
		})
		if n > 0 then
			return n
		end
	end
	uprightCyl(
		parent,
		"HydrantBase",
		pos + Vector3.new(0, 0.05, 0),
		0.10,
		0.36,
		COLORS.hydrant,
		Enum.Material.Metal,
		true,
		"StreetHydrant"
	)
	uprightCyl(
		parent,
		"HydrantBody",
		pos + Vector3.new(0, 0.42, 0),
		0.72,
		0.24,
		COLORS.hydrant,
		Enum.Material.Metal,
		true,
		"StreetHydrant"
	)
	-- 양측 방수구 노즐
	horizCyl(
		parent,
		"HydrantNozzle",
		pos + Vector3.new(0, 0.56, 0),
		0.36,
		0.10,
		yaw,
		COLORS.hydrant,
		Enum.Material.Metal,
		false,
		"StreetHydrant"
	)
	-- 상단 돔 캡 + 노란 개폐 너트
	uprightCyl(
		parent,
		"HydrantCap",
		pos + Vector3.new(0, 0.81, 0),
		0.08,
		0.28,
		COLORS.hydrant,
		Enum.Material.Metal,
		false,
		"StreetHydrant"
	)
	uprightCyl(
		parent,
		"HydrantNut",
		pos + Vector3.new(0, 0.88, 0),
		0.08,
		0.11,
		COLORS.yellow,
		Enum.Material.Metal,
		false,
		"StreetHydrant"
	)
	return 5
end

-- ── 한국형 가로변 분리수거 쓰레기통 (Blender 템플릿 우선, 프로시저럴 폴백) ──
local function buildTrashBin(parent: Instance, pos: Vector3, yaw: number): number
	if MeshTemplates.has("Street_TrashBin") then
		local _, n = MeshTemplates.place("Street_TrashBin", parent, {
			positionM = pos,
			targetHeightM = 1.0,
			yawRad = math.rad(yaw),
			role = "StreetBin",
			modelName = "TrashBin",
			canCollide = true,
		})
		if n > 0 then
			return n
		end
	end
	local b1 = Geometry.box({
		name = "TrashBinBody",
		size = Vector3.new(0.84, 0.78, 0.44),
		position = pos + Vector3.new(0, 0.39, 0),
		color = COLORS.binBody,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yaw,
	})
	b1:SetAttribute("Role", "StreetBin")
	local hood = Geometry.box({
		name = "TrashBinHood",
		size = Vector3.new(0.88, 0.16, 0.48),
		position = pos + Vector3.new(0, 0.86, 0),
		color = COLORS.poleDark,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yaw,
	})
	hood:SetAttribute("Role", "StreetBin")
	-- 일반(녹색) / 재활용(청색) 투입구 색상 띠
	local isEW = yaw == 90 or yaw == -90
	local dx = if isEW then 0 else 0.21
	local dz = if isEW then 0.21 else 0
	for i, col in { COLORS.binGreen, COLORS.binBlue } do
		local sgn = if i == 1 then -1 else 1
		local tag = Geometry.box({
			name = "TrashBinSlot" .. tostring(i),
			size = Vector3.new(0.36, 0.16, 0.46),
			position = pos + Vector3.new(sgn * dx, 0.64, sgn * dz),
			color = col,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
			rotationY = yaw,
			canCollide = false,
		})
		tag:SetAttribute("Role", "StreetBin")
	end
	return 4
end

-- ── 어린이보호구역 모서리 황색 삼각 볼라드 (17_school_SE_corner_junction.jpg 실측) ──
-- 황색 이등변 삼각 경고판(양쪽 Wedge 조합) + 흑색 베이스 플린스
local function buildCornerTriangleBollard(parent: Instance, pos: Vector3, yawDeg: number): number
	local frame = CFrame.new(pos) * CFrame.Angles(0, math.rad(yawDeg), 0)
	local base = Geometry.box({
		name = "CornerTriangleBase",
		size = Vector3.new(0.18, 0.08, 0.88),
		position = (frame * CFrame.new(0, 0.04, 0)).Position,
		color = COLORS.housing,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yawDeg,
		canCollide = true,
	})
	base:SetAttribute("Role", "StreetCornerTriangle")
	for _, sgn in { -1, 1 } do
		local w = Geometry.box({
			name = "CornerTrianglePrism",
			size = Vector3.new(0.14, 1.12, 0.42),
			position = (frame * CFrame.new(0, 0.08 + 0.56, sgn * 0.21)).Position,
			color = COLORS.yellowCarpet,
			parent = parent,
			material = Enum.Material.SmoothPlastic,
			shape = Enum.PartType.Wedge,
			rotationY = yawDeg + (if sgn == -1 then 0 else 180),
			canCollide = false,
		})
		w:SetAttribute("Role", "StreetCornerTriangle")
	end
	return 3
end

-- ── 보도 원형 볼라드 (세운 원기둥 + 반사 띠) ──
local function buildBollard(parent: Instance, pos: Vector3): number
	uprightCyl(
		parent,
		"Bollard",
		pos + Vector3.new(0, 0.40, 0),
		0.80,
		0.15,
		COLORS.bollard,
		Enum.Material.Metal,
		true,
		"StreetBollard"
	)
	uprightCyl(
		parent,
		"BollardBand",
		pos + Vector3.new(0, 0.62, 0),
		0.12,
		0.158,
		COLORS.bollardBand,
		Enum.Material.SmoothPlastic,
		false,
		"StreetBollard"
	)
	return 2
end

-- ── 러버콘 (주황/백색 반사띠 안전고깔 — Blender 템플릿 우선, 프로시저럴 폴백) ──
local function buildTrafficCone(parent: Instance, pos: Vector3): number
	if MeshTemplates.has("Street_TrafficCone") then
		local _, n = MeshTemplates.place("Street_TrafficCone", parent, {
			positionM = pos,
			targetHeightM = 0.70,
			role = "StreetCone",
			modelName = "TrafficCone",
			canCollide = false,
		})
		if n > 0 then
			return n
		end
	end
	local base = Geometry.box({
		name = "ConeBase",
		size = Vector3.new(0.36, 0.04, 0.36),
		position = pos + Vector3.new(0, 0.02, 0),
		color = COLORS.rubber,
		parent = parent,
		material = Enum.Material.Rubber,
		canCollide = false,
		castShadow = false,
	})
	base:SetAttribute("Role", "StreetCone")
	uprightCyl(
		parent,
		"ConeLower",
		pos + Vector3.new(0, 0.20, 0),
		0.32,
		0.22,
		COLORS.coneOrange,
		Enum.Material.SmoothPlastic,
		false,
		"StreetCone"
	)
	uprightCyl(
		parent,
		"ConeBand",
		pos + Vector3.new(0, 0.42, 0),
		0.13,
		0.15,
		COLORS.poleWhite,
		Enum.Material.SmoothPlastic,
		false,
		"StreetCone"
	)
	uprightCyl(
		parent,
		"ConeTip",
		pos + Vector3.new(0, 0.58, 0),
		0.20,
		0.09,
		COLORS.coneOrange,
		Enum.Material.SmoothPlastic,
		false,
		"StreetCone"
	)
	return 4
end

-- ── 학교/동네 안내 게시판 (유리 케이스 + 쌍기둥 + 베이스 플랜지 — 2026-10-24_gate.md 실측) ──
local function buildNoticeBoard(parent: Instance, pos: Vector3, yaw: number): number
	local isEW = yaw == 90 or yaw == -90
	local dx = if isEW then 0 else 0.72
	local dz = if isEW then 0.72 else 0
	for _, sgn in { -1, 1 } do
		uprightCyl(
			parent,
			"NoticePostBase",
			pos + Vector3.new(sgn * dx, 0.03, sgn * dz),
			0.06,
			0.16,
			COLORS.concrete,
			Enum.Material.Concrete,
			false,
			"StreetNoticeBoard"
		)
		uprightCyl(
			parent,
			"NoticePost",
			pos + Vector3.new(sgn * dx, 1.05, sgn * dz),
			2.1,
			0.075,
			COLORS.poleDark,
			Enum.Material.Metal,
			true,
			"StreetNoticeBoard"
		)
	end
	local frame = Geometry.box({
		name = "NoticeCase",
		size = Vector3.new(1.52, 1.04, 0.14),
		position = pos + Vector3.new(0, 1.56, 0),
		color = COLORS.poleDark,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yaw,
	})
	frame:SetAttribute("Role", "StreetNoticeBoard")
	local board = Geometry.sign(parent, {
		name = "NoticePanel",
		size = Vector3.new(1.38, 0.88, 0.16),
		position = pos + Vector3.new(0, 1.56, 0),
		text = "안동강남초등학교\n학교 소식 · 안전 안내",
		textColor = COLORS.housing,
		backgroundColor = Color3.fromRGB(238, 236, 226),
		rotationY = yaw,
	})
	board.CanCollide = false
	board:SetAttribute("Role", "StreetNoticeBoard")
	local canopy = Geometry.box({
		name = "NoticeCanopy",
		size = Vector3.new(1.66, 0.06, 0.34),
		position = pos + Vector3.new(0, 2.11, 0),
		color = COLORS.poleDark,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yaw,
		canCollide = false,
	})
	canopy:SetAttribute("Role", "StreetNoticeBoard")
	return 7
end

-- ── 스테인리스 U자형 자전거 거치대 + 주차 자전거 2대 (16_school_gate_shop.jpg 실측) ──
local function buildBikeRackWithBikes(parent: Instance, pos: Vector3, vertical: boolean): number
	local count = 0
	-- 바닥 앵커 바
	local baseBar = Geometry.box({
		name = "BikeRackBase",
		size = if vertical then Vector3.new(0.46, 0.03, 2.5) else Vector3.new(2.5, 0.03, 0.46),
		position = pos + Vector3.new(0, 0.015, 0),
		color = COLORS.stainless,
		parent = parent,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	baseBar:SetAttribute("Role", "StreetBikeRack")
	count += 1
	-- U자형 스테인리스 루프 4개
	for i = 0, 3 do
		local off = -1.05 + i * 0.70
		local lp = pos + (if vertical then Vector3.new(0, 0, off) else Vector3.new(off, 0, 0))
		for _, sgn in { -1, 1 } do
			local legOff = if vertical
				then Vector3.new(sgn * 0.18, 0.32, 0)
				else Vector3.new(0, 0.32, sgn * 0.18)
			uprightCyl(
				parent,
				"BikeRackLeg",
				lp + legOff,
				0.64,
				0.04,
				COLORS.stainless,
				Enum.Material.Metal,
				false,
				"StreetBikeRack"
			)
			count += 1
		end
		horizCyl(
			parent,
			"BikeRackTop",
			lp + Vector3.new(0, 0.64, 0),
			0.40,
			0.04,
			if vertical then 0 else 90,
			COLORS.stainless,
			Enum.Material.Metal,
			false,
			"StreetBikeRack"
		)
		count += 1
	end
	-- 거치대에 세워진 자전거 2대 (앞/뒤 바퀴 + 프레임 + 핸들 + 안장)
	local bikeCols = { Color3.fromRGB(48, 108, 168), Color3.fromRGB(186, 56, 48) }
	for bi, slot in { -0.70, 0.70 } do
		local bp = pos
			+ (if vertical then Vector3.new(0.28, 0, slot) else Vector3.new(slot, 0, 0.28))
		local fCol = bikeCols[bi]
		-- 바퀴 2개 (가로 원판)
		for _, wOff in { -0.48, 0.48 } do
			local wp = bp
				+ (if vertical then Vector3.new(wOff, 0.33, 0) else Vector3.new(0, 0.33, wOff))
			local wheel = Geometry.box({
				name = "BikeWheel",
				size = Vector3.new(0.05, 0.64, 0.64),
				position = wp,
				color = COLORS.rubber,
				parent = parent,
				material = Enum.Material.Rubber,
				shape = Enum.PartType.Cylinder,
				canCollide = false,
				castShadow = false,
			})
			wheel.CFrame = CFrame.new(wheel.Position)
				* CFrame.Angles(0, math.rad(if vertical then 90 else 0), 0)
			wheel:SetAttribute("Role", "StreetBike")
			count += 1
		end
		-- 프레임 탑튜브 + 시트포스트 + 핸들바 + 안장
		local frameBar = Geometry.box({
			name = "BikeFrame",
			size = if vertical
				then Vector3.new(0.95, 0.05, 0.05)
				else Vector3.new(0.05, 0.05, 0.95),
			position = bp + Vector3.new(0, 0.68, 0),
			color = fCol,
			parent = parent,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		frameBar:SetAttribute("Role", "StreetBike")
		local handle = Geometry.box({
			name = "BikeHandle",
			size = if vertical
				then Vector3.new(0.05, 0.05, 0.48)
				else Vector3.new(0.48, 0.05, 0.05),
			position = bp
				+ (if vertical then Vector3.new(-0.42, 0.94, 0) else Vector3.new(0, 0.94, -0.42)),
			color = COLORS.poleDark,
			parent = parent,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		handle:SetAttribute("Role", "StreetBike")
		local saddle = Geometry.box({
			name = "BikeSaddle",
			size = if vertical
				then Vector3.new(0.24, 0.07, 0.14)
				else Vector3.new(0.14, 0.07, 0.24),
			position = bp
				+ (if vertical then Vector3.new(0.22, 0.86, 0) else Vector3.new(0, 0.86, 0.22)),
			color = COLORS.rubber,
			parent = parent,
			material = Enum.Material.Rubber,
			canCollide = false,
		})
		saddle:SetAttribute("Role", "StreetBike")
		count += 3
	end
	return count
end

-- ── 상가 앞 주차 스쿠터 (21_gangnam1gil_shop_taekwondo.jpg / B55 실측) ──
local function buildParkedScooter(parent: Instance, pos: Vector3, yaw: number): number
	local bodyCol = Color3.fromRGB(224, 224, 220)
	local rot = CFrame.Angles(0, math.rad(yaw), 0)
	local function at(localOff: Vector3): Vector3
		return pos + rot:VectorToWorldSpace(localOff)
	end
	local body = Geometry.box({
		name = "ScooterBody",
		size = Vector3.new(0.54, 0.46, 1.48),
		position = at(Vector3.new(0, 0.48, 0)),
		color = bodyCol,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		rotationY = yaw,
		canCollide = false,
	})
	body:SetAttribute("Role", "StreetScooter")
	local shield = Geometry.box({
		name = "ScooterShield",
		size = Vector3.new(0.52, 0.72, 0.22),
		position = at(Vector3.new(0, 0.68, -0.58)),
		color = bodyCol,
		parent = parent,
		material = Enum.Material.SmoothPlastic,
		rotationY = yaw,
		canCollide = false,
	})
	shield:SetAttribute("Role", "StreetScooter")
	local seat = Geometry.box({
		name = "ScooterSeat",
		size = Vector3.new(0.42, 0.14, 0.70),
		position = at(Vector3.new(0, 0.74, 0.10)),
		color = COLORS.rubber,
		parent = parent,
		material = Enum.Material.Rubber,
		rotationY = yaw,
		canCollide = false,
	})
	seat:SetAttribute("Role", "StreetScooter")
	local deliveryBox = Geometry.box({
		name = "ScooterTopBox",
		size = Vector3.new(0.46, 0.42, 0.46),
		position = at(Vector3.new(0, 0.98, 0.62)),
		color = Color3.fromRGB(48, 52, 58),
		parent = parent,
		material = Enum.Material.Plastic,
		rotationY = yaw,
		canCollide = false,
	})
	deliveryBox:SetAttribute("Role", "StreetScooter")
	local handle = Geometry.box({
		name = "ScooterHandle",
		size = Vector3.new(0.66, 0.06, 0.08),
		position = at(Vector3.new(0, 1.06, -0.56)),
		color = COLORS.poleDark,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = yaw,
		canCollide = false,
	})
	handle:SetAttribute("Role", "StreetScooter")
	for _, zOff in { -0.56, 0.56 } do
		local w = Geometry.box({
			name = "ScooterWheel",
			size = Vector3.new(0.12, 0.42, 0.42),
			position = at(Vector3.new(0, 0.21, zOff)),
			color = COLORS.rubber,
			parent = parent,
			material = Enum.Material.Rubber,
			shape = Enum.PartType.Cylinder,
			canCollide = false,
		})
		w.CFrame = CFrame.new(w.Position) * rot
		w:SetAttribute("Role", "StreetScooter")
	end
	return 7
end

-- ── 도로명 표지판 (파랑 판 + 원형 기둥, 한국어 도로명 매핑) ──
local function buildStreetSign(parent: Instance, pos: Vector3, yaw: number, text: string): number
	uprightCyl(
		parent,
		"StreetSignPole",
		pos + Vector3.new(0, 1.45, 0),
		2.9,
		0.09,
		COLORS.shelterGray,
		Enum.Material.Metal,
		true,
		"StreetSign"
	)
	local board = Geometry.sign(parent, {
		name = "StreetSign",
		size = Vector3.new(1.35, 0.34, 0.06),
		position = pos + Vector3.new(0, 2.82, 0),
		text = text,
		textColor = COLORS.signWhite,
		backgroundColor = COLORS.signBlue,
		rotationY = yaw,
	})
	board.CanCollide = false
	board:SetAttribute("Role", "StreetSign")
	return 2
end

-- ── 버스정류장 쉘터 (로컬 X = 길이 5m, 로컬 Z = 깊이 1.8m, backSign = 도로 반대쪽 ±1) ──
local function buildShelter(
	parent: Instance,
	pos: Vector3,
	backSign: number,
	shelterYaw: number
): number
	local width, depth, pillarH = 5.0, 1.8, 2.5
	local frame = CFrame.new(pos) * CFrame.Angles(0, math.rad(shelterYaw), 0)
	local function at(lx: number, ly: number, lz: number): Vector3
		return (frame * CFrame.new(lx, ly, lz)).Position
	end
	local parts = 0
	for _, sx in { 1, -1 } do
		for _, sz in { 1, -1 } do
			local p = Geometry.box({
				name = "ShelterPillar",
				size = Vector3.new(0.12, pillarH, 0.12),
				position = at(sx * (width / 2 - 0.1), pillarH / 2, sz * (depth / 2 - 0.1)),
				color = COLORS.poleDark,
				parent = parent,
				material = Enum.Material.Metal,
				rotationY = shelterYaw,
			})
			p:SetAttribute("Role", "StreetShelter")
			parts += 1
		end
	end
	local roof = Geometry.box({
		name = "ShelterRoof",
		size = Vector3.new(width, 0.16, depth + 0.2),
		position = at(0, pillarH + 0.08, 0),
		color = COLORS.shelterBlue,
		parent = parent,
		material = Enum.Material.Metal,
		rotationY = shelterYaw,
	})
	roof:SetAttribute("Role", "StreetShelter")
	parts += 1
	local glass = Geometry.box({
		name = "ShelterGlass",
		size = Vector3.new(width - 0.3, 1.6, 0.06),
		position = at(0, 1.3, backSign * (depth / 2 - 0.1)),
		color = COLORS.glass,
		parent = parent,
		material = Enum.Material.Glass,
		transparency = 0.45,
		rotationY = shelterYaw,
		canCollide = false,
	})
	glass:SetAttribute("Role", "StreetShelter")
	parts += 1
	local bench = Geometry.box({
		name = "ShelterBench",
		size = Vector3.new(width - 1.2, 0.10, 0.44),
		position = at(0, 0.52, backSign * 0.35),
		color = COLORS.bench,
		parent = parent,
		material = Enum.Material.Wood,
		rotationY = shelterYaw,
	})
	bench:SetAttribute("Role", "StreetShelter")
	parts += 1
	for _, lx in { -(width - 1.8) * 0.5, (width - 1.8) * 0.5 } do
		local leg = Geometry.box({
			name = "ShelterBenchLeg",
			size = Vector3.new(0.08, 0.47, 0.36),
			position = at(lx, 0.235, backSign * 0.35),
			color = COLORS.poleDark,
			parent = parent,
			material = Enum.Material.Metal,
			rotationY = shelterYaw,
			canCollide = false,
		})
		leg:SetAttribute("Role", "StreetShelter")
		parts += 1
	end
	uprightCyl(
		parent,
		"ShelterSignPole",
		at(width / 2 + 0.9, 1.35, -backSign * 0.35),
		2.7,
		0.10,
		COLORS.shelterGray,
		Enum.Material.Metal,
		true,
		"StreetShelter"
	)
	parts += 1
	return parts
end

local function hash(name: string, along: number): number
	local h = math.floor(along * 31 + 7)
	for i = 1, #name do
		h = (h * 31 + string.byte(name, i)) % 1000003
	end
	return h
end

-- 구간 1개를 꾸민다. 반환: 만든 파트 수.
local function furnish(street: StreetRecord, parent: Instance): number
	Street.ensureMaterials()
	local vertical = street.vertical == true
	local rotationY: number = street.rotationY or 0
	local length: number = street.length
	local width: number = street.width
	local sw = street.sidewalk or 2
	local base = if vertical then (street.x or 0) else (street.z or 0)
	local center = if vertical then (street.zCenter or 0) else (street.xCenter or 0)
	local sName = tostring(street.name or "")
	local isSchoolEast = sName == "SchoolEast"
	local isSchoolNorth = sName == "SchoolNorth"
	local isSchoolStreet = street.schoolZone == true or string.sub(sName, 1, 6) == "School"
	local maxParts = if isSchoolStreet then MAX_PARTS_SCHOOL else MAX_PARTS_OTHER

	local partYaw = if vertical then 0 else 90
	local walkY = 0.45
	local count = 0

	local function place(along: number, lateral: number, y: number): Vector3
		if vertical then
			return Vector3.new(base + lateral, y, center + along)
		end
		return Vector3.new(center + along, y, base + lateral)
	end

	local function inDirForSide(side: number): Vector3
		if vertical then
			return Vector3.new(-side, 0, 0)
		end
		return Vector3.new(0, 0, -side)
	end

	local function sideLat(side: number, offset: number): number
		return side * (width / 2 + offset)
	end

	-- 정문 진입부(SchoolEast 서측 along=-14..-4) 보호: 장애물 배치 금지
	local function inGateZone(side: number, along: number): boolean
		return isSchoolEast and side == -1 and along >= -14.5 and along <= -3.5
	end

	-- 1. 횡단보도 구간: 차량용 신호등 1기(반드시 보도 위! 차도 침범·공중부양 버그 해결) + 보행용 2기
	local crossRaw = crossAt(street)
	local crossAlong: number? = nil
	if crossRaw ~= nil then
		local ca = math.clamp(crossRaw - center, -length / 2 + 4, length / 2 - 4)
		crossAlong = ca
		local sigSide = if isSchoolEast then 1 elseif hash(sName, ca) % 2 == 0 then 1 else -1
		local sigAlong = math.clamp(ca + sigSide * 4.2, -length / 2 + 4, length / 2 - 4)
		if not inSideCut(street, sigSide, sigAlong, 1.0) and not inGateZone(sigSide, sigAlong) then
			local sigPos = place(sigAlong, sideLat(sigSide, 0.55), walkY)
			count += buildVehicleSignal(parent, sigPos, inDirForSide(sigSide), vertical)
		end

		-- 보행 신호등: 횡단보도 가장자리 보도 위(경사로 끝 밖 2.7m)
		for _, ps in { 1, -1 } do
			local pedAlong = ca + ps * 2.7
			if not inSideCut(street, ps, pedAlong, 0.8) and not inGateZone(ps, pedAlong) then
				local pedPos = place(pedAlong, sideLat(ps, 0.45), walkY)
				count += buildPedestrianSignal(parent, pedPos, inDirForSide(ps), vertical)
			end
		end
	end

	-- 2. 어린이보호구역 핵심 시설 (SchoolEast / SchoolNorth / SchoolWest)
	if isSchoolEast or isSchoolNorth or sName == "SchoolWest" then
		local carpetSide = if isSchoolEast then -1 else 1

		-- 2a. 옐로카펫(낮춘 경사로 바닥 0.245m 밀착 + 점자블록 뒤쪽 정렬 + 울타리 밀착 삼각 경계판) + 횡단보도 청색 표지
		if crossAlong ~= nil then
			local ca = crossAlong :: number
			local hasRamp = not inSideCut(street, carpetSide, ca, 2.5)
			local carpetY = if hasRamp then 0.245 else walkY
			local carpetW = if sw >= 1.8
				then math.min(sw - 1.26, 1.65)
				else math.min(sw - 0.35, 1.0)
			local carpetOff = if sw >= 1.8
				then 1.16 + carpetW * 0.5
				else math.max(0.24 + carpetW * 0.5, sw * 0.52)
			local cPos = place(ca, sideLat(carpetSide, carpetOff), carpetY)
			local mat = Geometry.box({
				name = "YellowCarpet",
				size = if vertical
					then Vector3.new(carpetW, 0.008, 3.1)
					else Vector3.new(3.1, 0.008, carpetW),
				position = cPos + Vector3.new(0, 0.004, 0),
				color = COLORS.yellowCarpet,
				parent = parent,
				material = Enum.Material.Concrete,
				canCollide = false,
				castShadow = false,
			})
			mat:SetAttribute("Role", "StreetPaint")
			mat.MaterialVariant = Street.MATS.paint
			count += 1

			-- 울타리 쪽 낮은 옐로카펫 삼각/기울임 경계판(보도 뒤 끝, 경사로 바닥 밀착, 높이 1.15m)
			local backLat = sideLat(carpetSide, sw - 0.14)
			for _, wSgn in { -1, 1 } do
				local wPos = place(ca + wSgn * 0.68, backLat, carpetY + 0.58)
				local wedge = Geometry.box({
					name = "YellowCarpetTriangle",
					size = Vector3.new(0.06, 1.15, 1.36),
					position = wPos,
					color = COLORS.yellowCarpet,
					parent = parent,
					material = Enum.Material.SmoothPlastic,
					shape = Enum.PartType.Wedge,
					rotationY = partYaw + (if wSgn == -1 then 0 else 180),
					canCollide = false,
					castShadow = false,
				})
				wedge:SetAttribute("Role", "StreetYellowCarpet")
				count += 1
			end

			-- 횡단보도 옆 청색 횡단보도 표지 + 녹백 래핑 지주(로드뷰 1207454881 / 05_junction 실측)
			local csAlong = ca - 3.1
			if not inSideCut(street, carpetSide, csAlong, 0.6) then
				count += buildSchoolZoneSignPost(
					parent,
					place(csAlong, sideLat(carpetSide, 0.42), walkY),
					partYaw,
					"crossing"
				)
			end
		end

		-- 2b. 과속단속카메라 갠트리(SchoolEast 남측 진입부 + SchoolNorth 동행)
		if isSchoolEast then
			local camAlong = 20.5 -- z ≈ 33.3m, 남쪽에서 학교 정문으로 진입하는 차량 단속
			if not inSideCut(street, 1, camAlong, 1.0) then
				count += buildSpeedCamera(
					parent,
					place(camAlong, sideLat(1, 0.55), walkY),
					inDirForSide(1),
					vertical
				)
			end
			-- 정문 북측 어린이보호구역 + 30 표지판, 정문 남측 CCTV 작동중 표지판
			if not inSideCut(street, -1, -22.5, 0.8) then
				count += buildSchoolZoneSignPost(
					parent,
					place(-22.5, sideLat(-1, 0.45), walkY),
					partYaw,
					"schoolzone"
				)
			end
			if not inSideCut(street, -1, -2.6, 0.8) then
				count += buildSchoolZoneSignPost(
					parent,
					place(-2.6, sideLat(-1, 0.45), walkY),
					partYaw,
					"cctv"
				)
			end
			-- 학교/동네 안내 게시판(횡단보도 남측 서쪽 보도 — School.luau 남측 교문 게시판과 비겹침)
			if not inSideCut(street, -1, 23.5, 1.0) then
				count += buildNoticeBoard(parent, place(23.5, sideLat(-1, sw - 0.48), walkY), 90)
			end
			-- 스테인리스 U자형 자전거 거치대 + 자전거 2대(정문 북측 울타리 앞)
			count += buildBikeRackWithBikes(
				parent,
				place(-16.8, sideLat(-1, sw - 0.56), walkY),
				true
			)
			-- 상가 앞 주차 스쿠터(동측 보도 상가 쪽)
			count += buildParkedScooter(parent, place(-2.5, sideLat(1, sw - 0.62), walkY), 12)
			-- 상가 앞 러버콘(로드뷰 01_start_lane / 1207454881 실측: 동측 연석 앞쪽)
			for _, coneAlong in { -14.2, -9.8, 9.2, 13.5 } do
				if not inSideCut(street, 1, coneAlong, 0.5) then
					count += buildTrafficCone(parent, place(coneAlong, sideLat(1, 0.42), walkY))
				end
			end
			-- v05 강남6길 입구 청색 횡단보도 표지 + 녹·백 어린이보호구역 지주(05_junction_north_end.webp 실측)
			if not inSideCut(street, 1, -34.2, 0.8) then
				count += buildSchoolZoneSignPost(
					parent,
					place(-34.2, sideLat(1, 0.45), walkY),
					90,
					"crossing"
				)
			end
			-- v06 강남1길 북단 횡단보도 보행신호등 + 모서리 황색 삼각 볼라드(17_school_SE_corner_junction.jpg)
			for _, ps in { -1, 1 } do
				if not inSideCut(street, ps, -75.5, 0.6) then
					count += buildPedestrianSignal(
						parent,
						place(-75.5, sideLat(ps, 0.45), walkY),
						inDirForSide(ps),
						vertical
					)
				end
			end
			-- v07 학교 남동 모서리(SchoolEast × SchoolSouth) 황색 삼각 코너 볼라드 2기(직교 배치)
			if not inSideCut(street, -1, 34.0, 0.4) then
				count += buildCornerTriangleBollard(
					parent,
					place(34.0, sideLat(-1, sw - 0.55), walkY),
					0
				)
				count += buildCornerTriangleBollard(
					parent,
					place(34.6, sideLat(-1, sw - 1.15), walkY),
					90
				)
			end
		elseif isSchoolNorth and crossAlong ~= nil then
			local camAlong = math.min(length / 2 - 16, (crossAlong :: number) + 46)
			if not inSideCut(street, 1, camAlong, 1.0) then
				count += buildSpeedCamera(
					parent,
					place(camAlong, sideLat(1, 0.55), walkY),
					inDirForSide(1),
					vertical
				)
			end
			-- v06 강남5길 × 강남1길 동측 횡단보도(along=61.5): 차량 3등 신호등 + 보행 2등 신호등 + 횡단보도 표지
			local v06Cross = 61.5
			if not inSideCut(street, 1, v06Cross + 3.2, 0.8) then
				count += buildVehicleSignal(
					parent,
					place(v06Cross + 3.2, sideLat(1, 0.55), walkY),
					inDirForSide(1),
					vertical
				)
			end
			for _, ps in { -1, 1 } do
				local pAlong = v06Cross + ps * 2.7
				if not inSideCut(street, ps, pAlong, 0.6) then
					count += buildPedestrianSignal(
						parent,
						place(pAlong, sideLat(ps, 0.45), walkY),
						inDirForSide(ps),
						vertical
					)
				end
			end
			if not inSideCut(street, 1, v06Cross - 3.2, 0.6) then
				count += buildSchoolZoneSignPost(
					parent,
					place(v06Cross - 3.2, sideLat(1, 0.45), walkY),
					partYaw,
					"crossing"
				)
			end
		end

		-- 2c. 알록달록 구형 볼라드 보행자 방호울타리(노랑·초록·파랑 구 + 원형 스테인리스 지주 + 2단 레일)
		local orbColors = {
			Color3.fromRGB(232, 192, 36), -- 노랑
			Color3.fromRGB(54, 162, 82), -- 초록
			Color3.fromRGB(46, 122, 206), -- 파랑
		}
		local railLat = sideLat(carpetSide, 0.24)
		local spanList: { { number } } = if isSchoolEast
			then {
				{ -length / 2 + 16, -14.2 }, -- 정문 북측 구간 (정문 진입로 -13..-5.6 비움)
				{ (crossAlong or 3.1) + 3.4, length / 2 - 14 }, -- 횡단보도 남측 구간
			}
			elseif isSchoolNorth and crossAlong ~= nil then {
				{
					(crossAlong :: number) + 6,
					math.min(length / 2 - 14, (crossAlong :: number) + 62),
				},
			}
			elseif crossAlong ~= nil then {
				{ (crossAlong :: number) + 4, (crossAlong :: number) + 16 },
			}
			else {}

		local postIdx = 0
		for _, sp in spanList do
			local a, b = sp[1], sp[2]
			if b - a >= 3.5 then
				-- 교차로 절단 구간을 건너뛰는 소구간으로 분할
				local subStart: number? = nil
				local subSpans: { { number } } = {}
				local u = a
				while u <= b do
					local blocked = inSideCut(street, carpetSide, u, 0.8)
					if not blocked then
						if subStart == nil then
							subStart = u
						end
					else
						if subStart ~= nil and u - subStart >= 2.2 then
							table.insert(subSpans, { subStart, u - 0.5 })
						end
						subStart = nil
					end
					u += 1.0
				end
				if subStart ~= nil and b - subStart >= 2.2 then
					table.insert(subSpans, { subStart, b })
				end

				for _, ss in subSpans do
					local sa, sb = ss[1], ss[2]
					local segCount = math.max(1, math.floor((sb - sa) / 2.0 + 0.5))
					local step = (sb - sa) / segCount
					for k = 0, segCount do
						if count >= maxParts - 6 then
							break
						end
						postIdx += 1
						local along = sa + k * step
						local bPos = place(along, railLat, walkY)
						uprightCyl(
							parent,
							"SchoolOrbBollardPost",
							bPos + Vector3.new(0, 0.42, 0),
							0.84,
							0.075,
							COLORS.stainless,
							Enum.Material.Metal,
							false,
							"StreetGuardRail"
						)
						local orb = Geometry.box({
							name = "SchoolOrbBollardCap",
							size = Vector3.new(0.18, 0.18, 0.18),
							position = bPos + Vector3.new(0, 0.90, 0),
							color = orbColors[(postIdx % #orbColors) + 1],
							parent = parent,
							material = Enum.Material.SmoothPlastic,
							shape = Enum.PartType.Ball,
							canCollide = false,
						})
						orb.Reflectance = 0.08
						orb:SetAttribute("Role", "StreetGuardRail")
						count += 2
					end
					-- 연속 원형 은색 레일 2단
					local railYaw = if vertical then 90 else 0
					for _, ry in { 0.34, 0.68 } do
						local mid = (sa + sb) * 0.5
						horizCyl(
							parent,
							"SchoolGuardRail",
							place(mid, railLat, walkY + ry),
							sb - sa,
							0.048,
							railYaw,
							COLORS.stainless,
							Enum.Material.Metal,
							false,
							"StreetGuardRail"
						)
						count += 1
					end
				end
			end
		end
	end

	-- 3. 소화전·쓰레기통 (보도 위 y=0.45, 정문·횡단보도·교차로 절단 회피)
	local itemStep = 36
	local itemCount = math.max(math.floor(length / itemStep), 1)
	for i = 1, itemCount do
		if count >= maxParts - 10 then
			break
		end
		local along = -length / 2 + itemStep * (i - 0.5)
		local h = hash(sName, along)
		local s = if h % 2 == 0 then 1 else -1
		local nearCross = crossAlong ~= nil and math.abs(along - (crossAlong :: number)) < 5.5
		if not nearCross and not inSideCut(street, s, along, 1.2) and not inGateZone(s, along) then
			count += buildHydrant(parent, place(along, sideLat(s, 0.55), walkY), partYaw)
		end
		local binAlong = along + 7.5
		local nearCrossB = crossAlong ~= nil and math.abs(binAlong - (crossAlong :: number)) < 5.5
		if
			binAlong < length / 2 - 4
			and not nearCrossB
			and not inSideCut(street, -s, binAlong, 1.2)
			and not inGateZone(-s, binAlong)
			and sw >= 1.4
		then
			count += buildTrashBin(
				parent,
				place(binAlong, sideLat(-s, math.min(sw - 0.42, 1.2)), walkY),
				if vertical then 90 else 0
			)
		end
	end

	-- 4. 횡단보도 진입부 보호 볼라드 (경사로 바깥쪽)
	if crossAlong ~= nil then
		local ca = crossAlong :: number
		for _, off in { -3.4, 3.4 } do
			for _, s in { -1, 1 } do
				local along = ca + off
				if
					count < maxParts - 4
					and not inSideCut(street, s, along, 0.6)
					and not inGateZone(s, along)
				then
					count += buildBollard(parent, place(along, sideLat(s, 0.34), walkY))
				end
			end
		end
	end

	-- 5. 한국어 도로명 표지판 ("강남1길" 등 — 내부 코드명 노출 금지)
	local displayName = KOREAN_STREET_NAMES[sName]
	if displayName and count < maxParts - 3 then
		local signAlong = if isSchoolEast then -26.0 else 0
		local s = if isSchoolEast then 1 elseif hash(sName, 0) % 2 == 0 then 1 else -1
		if not inSideCut(street, s, signAlong, 1.0) then
			count += buildStreetSign(
				parent,
				place(signAlong, sideLat(s, math.min(sw - 0.35, 1.8)), walkY),
				partYaw,
				displayName
			)
		end
	end

	-- 6. 버스정류장 쉘터: 길이 200m 이상 간선 구간 1기
	if length >= 200 and count < maxParts - 8 then
		local prefer = if crossAlong ~= nil then (crossAlong :: number) + 32 else 0
		local shelterAlong = math.clamp(prefer, -length / 2 + 14, length / 2 - 14)
		local h = hash(sName .. "shelter", shelterAlong)
		local s = if h % 2 == 0 then 1 else -1
		if not inSideCut(street, s, shelterAlong, 3.5) then
			local pos = place(shelterAlong, sideLat(s, sw + 0.9), walkY)
			local shelterYaw = if vertical then 90 else 0
			count += buildShelter(parent, pos, s, shelterYaw)
		end
	end

	-- 도로 전체 격자 회전 적용
	if rotationY ~= 0 then
		local spm = Config.StudsPerMeter
		local pivot = CFrame.new(
			(if vertical then base else center) * spm,
			0,
			(if vertical then center else base) * spm
		)
		local r = CFrame.Angles(0, math.rad(rotationY), 0)
		for _, d in parent:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = pivot * r * (pivot:Inverse() * d.CFrame)
			end
		end
	end

	return count
end

function StreetFurniture.attachToStreets(parent: Instance, streetsData: { any }): (number, number)
	local streets = 0
	local parts = 0
	for _, street in streetsData do
		local model = Instance.new("Model")
		model.Name = "StreetFurniture_" .. tostring(street.name or "Street")
		model.Parent = parent
		local added = furnish(street :: any, model)
		parts += added
		if added > 0 then
			streets += 1
		else
			model:Destroy()
		end
	end
	return streets, parts
end

return StreetFurniture
