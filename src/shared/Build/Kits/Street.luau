--!strict
--!native
-- 도로 키트: 차도 / 보도 / 화강석 연석 / 경사로·점자블록 / 중앙선 / 횡단보도 / 어린이보호구역.
-- 좌표계: 원점 = 학교 정문, +Z = 남(도로 쪽). 단위 m.
-- 동서 도로: z 기준. 남북 도로: vertical=true, x + zCenter 기준.

local MaterialService = game:GetService("MaterialService")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)

local Street = {}

-- 실측 규격 PBR MaterialVariant (MaterialService.StreetMaterials).
-- ExteriorPbr 은 Role 어트리뷰트가 있고 ROLE_VARIANT 표에 없는 파트는 건드리지 않으므로
-- 도로·보도·연석·노면표시가 실제 치수 타일(200x100mm 인터로킹 블록, 화강석 경계석 등)을 그대로 유지한다.
Street.MATS = {
	asphalt = "StreetAsphaltWeathered",
	interlock = "StreetInterlock200",
	graniteCurb = "StreetGraniteCurb",
	schoolRed = "StreetSchoolZoneRed",
	paint = "StreetPaintWorn",
	tactile = "StreetTactileYellow",
}

local STREET_MAT_FOLDER = "StreetMaterials"
local STREET_VARIANTS = {
	-- 한국 도심 퇴색 아스팔트: Roblox 기본 Asphalt PBR 맵 + Organic 패턴(원경 타일 반복 제거), 8 stud ≈ 2.24m
	{
		name = "StreetAsphaltWeathered",
		base = Enum.Material.Asphalt,
		color = "rbxassetid://9930003046",
		normal = "rbxassetid://9429449876",
		roughness = "rbxassetid://9429450346",
		studsPerTile = 8,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 한국 보도 인터로킹 블록 200x100mm: ColorMap 비워 붉은 줄눈 제거, RoPavingBlock Normal/Roughness 를
	-- 1.4 stud(≈0.39m/타일)로 축소해 실측 200x100mm 규격 구현.
	{
		name = "StreetInterlock200",
		base = Enum.Material.Pavement,
		color = "",
		normal = "rbxassetid://139210077806239",
		roughness = "rbxassetid://83196999042608",
		studsPerTile = 1.4,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 화강석 경계석(1m 단위 절단석): 잔잔한 화강석 노멀/러프니스, 3.5 stud ≈ 1.0m
	{
		name = "StreetGraniteCurb",
		base = Enum.Material.Granite,
		color = "",
		normal = "rbxassetid://93831022248712",
		roughness = "rbxassetid://92540874026913",
		studsPerTile = 3.5,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 어린이보호구역 적색 미끄럼방지 골재 포장(무광, Organic)
	{
		name = "StreetSchoolZoneRed",
		base = Enum.Material.Asphalt,
		color = "rbxassetid://9930003046",
		normal = "rbxassetid://9429449876",
		roughness = "rbxassetid://9429450346",
		studsPerTile = 6,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 마모된 노면 도료(아스팔트 요철이 비치는 무광 페인트)
	{
		name = "StreetPaintWorn",
		base = Enum.Material.Concrete,
		color = "",
		normal = "rbxassetid://9429449876",
		roughness = "rbxassetid://9429450346",
		studsPerTile = 5,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 점자블록(300x300mm 황색 무광 요철)
	{
		name = "StreetTactileYellow",
		base = Enum.Material.Concrete,
		color = "",
		normal = "rbxassetid://139210077806239",
		roughness = "rbxassetid://83196999042608",
		studsPerTile = 1.1,
		pattern = Enum.MaterialPattern.Regular,
	},
}

function Street.ensureMaterials()
	-- Play 모드에서는 MaterialVariant.BaseMaterial 등이 PluginSecurity 전용이므로 편집 모드에서 생성된 변형을 그대로 사용한다.
	if RunService:IsRunning() then
		return
	end
	local folder = MaterialService:FindFirstChild(STREET_MAT_FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = STREET_MAT_FOLDER
		folder.Parent = MaterialService
	end
	for _, spec in STREET_VARIANTS do
		local v = (folder :: Instance):FindFirstChild(spec.name) :: MaterialVariant?
		if not v then
			v = Instance.new("MaterialVariant");
			(v :: MaterialVariant).Name = spec.name;
			(v :: MaterialVariant).Parent = folder
		end
		local mv = v :: MaterialVariant
		pcall(function()
			mv.BaseMaterial = spec.base
			mv.ColorMap = spec.color
			mv.NormalMap = spec.normal
			mv.RoughnessMap = spec.roughness
			mv.MetalnessMap = ""
			mv.StudsPerTile = spec.studsPerTile
			mv.MaterialPattern = spec.pattern
		end)
	end
end

local COLORS = {
	-- verdict_street_7 Studio 실측 채택값(integ 4fae1de):
	asphalt = Color3.fromRGB(58, 60, 65),
	tyreTrack = Color3.fromRGB(40, 42, 46),
	gutter = Color3.fromRGB(142, 140, 134),
	sidewalk = Color3.fromRGB(128, 125, 120),
	sidewalkAlt = Color3.fromRGB(118, 115, 110),
	sidewalkEdge = Color3.fromRGB(98, 96, 90),
	curb = Color3.fromRGB(134, 132, 126),
	curbJoint = Color3.fromRGB(94, 92, 88),
	lineWhite = Color3.fromRGB(224, 222, 214),
	lineYellow = Color3.fromRGB(218, 176, 58),
	crossYellow = Color3.fromRGB(220, 180, 66),
	schoolRed = Color3.fromRGB(122, 54, 48),
	schoolRedRing = Color3.fromRGB(110, 48, 42),
	tactile = Color3.fromRGB(214, 174, 44),
}

local function stylePart(p: BasePart, role: string, mat: Enum.Material, variant: string?)
	p:SetAttribute("Role", role)
	p.Material = mat
	if variant then
		p.MaterialVariant = variant
	end
end

local function hashUnit(a: number, b: number): number
	local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return x - math.floor(x)
end

local function tint(c: Color3, amount: number): Color3
	local k = 1 + amount
	return Color3.new(
		math.clamp(c.R * k, 0, 1),
		math.clamp(c.G * k, 0, 1),
		math.clamp(c.B * k, 0, 1)
	)
end

-- 노면 도료 텍스트(무광, LightInfluence=1, 마모 투명도 적용)
local function addRoadText(
	model: Model,
	name: string,
	pos: Vector3,
	sizeW: number,
	sizeL: number,
	text: string,
	textColor: Color3,
	bgColor: Color3?,
	bgTransp: number?,
	vertical: boolean,
	flipText: boolean?
)
	local p = Geometry.box({
		name = name,
		size = if vertical
			then Vector3.new(sizeW, 0.006, sizeL)
			else Vector3.new(sizeL, 0.006, sizeW),
		position = pos,
		color = bgColor or textColor,
		parent = model,
		material = Enum.Material.Concrete,
		transparency = if bgTransp ~= nil then bgTransp else 1,
		canCollide = false,
		castShadow = false,
	})
	p:SetAttribute("Role", "StreetRoadText")
	if bgColor and (bgTransp or 1) < 1 then
		p.MaterialVariant = Street.MATS.paint
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "RoadTextGui"
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(256, 256)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.LightInfluence = 0.5
	gui.MaxDistance = 240
	gui.ZOffset = 0.15
	gui.Parent = p

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(0.94, 0.94)
	lbl.Position = UDim2.fromScale(0.03, 0.03)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextScaled = true
	lbl.TextColor3 = textColor
	lbl.TextTransparency = 0.06
	-- Roblox Top face +U = -Z: 남북(vertical) 도로에서 북행(-Z) 가독 = -90°, 남행(+Z) 가독 = 90°
	if vertical then
		lbl.Rotation = if flipText then 90 else -90
	else
		lbl.Rotation = if flipText then 180 else 0
	end
	lbl.FontFace = Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
	lbl.Parent = gui
	return p
end

-- 한국형 노면 "30" 원형 제한속도 표시 (외곽 백색 원 + 깊은 벽돌적색 바탕 + 선명한 "30" 백색 글자)
local function addSpeed30Marking(model: Model, pos: Vector3, vertical: boolean, flipText: boolean)
	local outer = Geometry.box({
		name = "Speed30Ring",
		size = Vector3.new(0.008, 2.15, 2.15),
		position = pos,
		color = COLORS.lineWhite,
		parent = model,
		material = Enum.Material.Concrete,
		transparency = 0.10,
		canCollide = false,
		castShadow = false,
		shape = Enum.PartType.Cylinder,
	})
	outer.CFrame = CFrame.new(outer.Position) * CFrame.Angles(0, 0, math.rad(90))
	stylePart(outer, "StreetPaint", Enum.Material.Concrete, Street.MATS.paint)

	local inner = Geometry.box({
		name = "Speed30Disc",
		size = Vector3.new(0.010, 1.82, 1.82),
		position = pos + Vector3.new(0, 0.002, 0),
		color = COLORS.schoolRedRing,
		parent = model,
		material = Enum.Material.Asphalt,
		transparency = 0.02,
		canCollide = false,
		castShadow = false,
		shape = Enum.PartType.Cylinder,
	})
	inner.CFrame = CFrame.new(inner.Position) * CFrame.Angles(0, 0, math.rad(90))
	stylePart(inner, "StreetSchoolZone", Enum.Material.Asphalt, Street.MATS.schoolRed)

	addRoadText(
		model,
		"Speed30Num",
		pos + Vector3.new(0, 0.009, 0),
		1.55,
		1.55,
		"30",
		Color3.fromRGB(246, 244, 238),
		nil,
		1,
		vertical,
		flipText
	)
end

function Street.build(params: {
	name: string?,
	z: number?,
	x: number?,
	xCenter: number?,
	zCenter: number?,
	length: number,
	width: number,
	sidewalk: number?,
	crosswalkX: number?,
	crosswalkZ: number?,
	vertical: boolean?,
	centerLine: string?,
	schoolZone: boolean?,
	redPavementSpan: { number }?,
	yellowEdgeLines: boolean?,
	guardRailSpan: { number }?,
	laneDashes: boolean?,
	redLaneSpan: { number }?,
	redLaneSide: number?,
	rotationY: number?,
	cuts: any?,
}): Model
	Street.ensureMaterials()

	local model = Instance.new("Model")
	model.Name = params.name or "Street"

	local vertical = params.vertical == true
	local sw = params.sidewalk or 3
	local base = if vertical then (params.x or 0) else (params.z or 0)
	local center = if vertical then (params.zCenter or 0) else (params.xCenter or 0)
	local sName = tostring(params.name or "")
	local isSchoolEast = sName == "SchoolEast"
	local isSchoolStreet = params.schoolZone == true or string.sub(sName, 1, 6) == "School"

	-- 1. 차도 아스팔트 + 전폭 코너 하부 에이프런(교차로 sideCuts 절단 시 검은 구멍/삼각 틈 완전 차단)
	local asphalt = Geometry.box({
		name = "Asphalt",
		size = if vertical
			then Vector3.new(params.width, 0.2, params.length)
			else Vector3.new(params.length, 0.2, params.width),
		position = if vertical
			then Vector3.new(base, 0.1, center)
			else Vector3.new(center, 0.1, base),
		color = COLORS.asphalt,
		parent = model,
		material = Enum.Material.Asphalt,
		castShadow = false,
	})
	stylePart(asphalt, "StreetAsphalt", Enum.Material.Asphalt, Street.MATS.asphalt)

	local apronW = params.width + sw * 2 + 1.2
	local subApron = Geometry.box({
		name = "RoadCornerApron",
		size = if vertical
			then Vector3.new(apronW, 0.194, params.length)
			else Vector3.new(params.length, 0.194, apronW),
		position = if vertical
			then Vector3.new(base, 0.097, center)
			else Vector3.new(center, 0.097, base),
		color = COLORS.asphalt,
		parent = model,
		material = Enum.Material.Asphalt,
		castShadow = false,
	})
	stylePart(subApron, "StreetAsphalt", Enum.Material.Asphalt, Street.MATS.asphalt)

	-- 교차로 절단(cuts) 헬퍼
	local cuts = params.cuts or {}
	local L = params.length
	local function spans(list: { { number } }?, pad: number): { { number } }
		local cs = {}
		for _, c in list or {} do
			table.insert(cs, { c[1] - pad, c[2] + pad })
		end
		table.sort(cs, function(p, q)
			return p[1] < q[1]
		end)
		local out = {}
		local cur = -L / 2
		for _, c in cs do
			if c[1] > cur + 0.05 then
				table.insert(out, { cur, math.min(c[1], L / 2) })
			end
			cur = math.max(cur, c[2])
			if cur >= L / 2 then
				break
			end
		end
		if cur < L / 2 - 0.05 then
			table.insert(out, { cur, L / 2 })
		end
		return out
	end

	local function strip(
		name: string,
		a: number,
		b: number,
		across: number,
		wAcross: number,
		h: number,
		y: number,
		color: Color3,
		mat: Enum.Material?,
		collide: boolean?,
		role: string?,
		variant: string?,
		transparency: number?
	): Part?
		local len = b - a
		if len < 0.05 then
			return nil
		end
		local mid = (a + b) / 2
		local p = Geometry.box({
			name = name,
			size = if vertical then Vector3.new(wAcross, h, len) else Vector3.new(len, h, wAcross),
			position = if vertical
				then Vector3.new(base + across, y, center + mid)
				else Vector3.new(center + mid, y, base + across),
			color = color,
			parent = model,
			material = mat,
			transparency = transparency,
			canCollide = if collide == nil then true else collide,
			castShadow = false,
		})
		if role then
			stylePart(p, role, mat or Enum.Material.SmoothPlastic, variant)
		end
		return p
	end

	local sideCuts = (cuts.side or {}) :: { [number]: { { number } } }
	local centerSpans = spans(cuts.center, 2.5)

	-- 2. 미세 바퀴 궤적(세로 줄무늬 방지: 초미세 명도차 + 0.88 투명도) + 양측 콘크리트 L형 측구
	if params.width >= 6.0 then
		local laneHalf = params.width * 0.25
		for _, laneSgn in { -1, 1 } do
			local lc = laneSgn * laneHalf
			for _, wheelOff in { -0.72, 0.72 } do
				for _, sp in centerSpans do
					strip(
						"TyreTrack",
						sp[1] + 0.5,
						sp[2] - 0.5,
						lc + wheelOff,
						0.56,
						0.004,
						0.202,
						COLORS.tyreTrack,
						Enum.Material.Asphalt,
						false,
						"StreetTyreTrack",
						Street.MATS.asphalt,
						0.88
					)
				end
			end
		end
	end
	for _, sign in { -1, 1 } do
		local gutterOff = sign * (params.width / 2 - 0.18)
		for _, sp in spans(sideCuts[sign], 0.35) do
			strip(
				"GutterApron",
				sp[1],
				sp[2],
				gutterOff,
				0.34,
				0.006,
				0.203,
				COLORS.gutter,
				Enum.Material.Concrete,
				false,
				"StreetGutter",
				nil,
				0.18
			)
		end
	end

	-- 3. 보도 & 1m 단위 절단 화강석 경계석 & 경사로(횡단보도 + 동측 학교 정문 진입로)
	-- 경사로 목록(along 구간 [r0, r1], 점자블록 여부)
	local crossWorld = if vertical then params.crosswalkZ else params.crosswalkX
	local crossAlong = if type(crossWorld) == "number" then crossWorld - center else nil

	local function rampZonesForSide(sign: number): { { a: number, b: number, tactile: boolean } }
		local zones = {}
		if crossAlong ~= nil then
			-- 횡단보도 폭 4.4m 에 맞춰 연석 경사로 + 점자블록
			table.insert(zones, { a = crossAlong - 2.4, b = crossAlong + 2.4, tactile = true })
		end
		-- SchoolNorth(강남5길) 동측 강남1길 교차로(v06) 보조 횡단보도 경사로
		if sName == "SchoolNorth" then
			table.insert(zones, { a = 61.5 - 2.4, b = 61.5 + 2.4, tactile = true })
		end
		-- 학교 동측 정문 차량/보행 진입부(서측 보도, z ≈ 0.0..7.2 → along ≈ -12.8..-5.6) 낮춘 연석 경사로
		if isSchoolEast and sign == -1 then
			table.insert(zones, { a = -13.0, b = -5.6, tactile = false })
		end
		table.sort(zones, function(u, v)
			return u.a < v.a
		end)
		return zones
	end

	local function subtractZones(
		baseSpans: { { number } },
		zones: { { a: number, b: number, tactile: boolean } }
	): { { number } }
		local curList = baseSpans
		for _, z in zones do
			local nextList = {}
			for _, sp in curList do
				if z.b <= sp[1] or z.a >= sp[2] then
					table.insert(nextList, sp)
				else
					if z.a > sp[1] + 0.15 then
						table.insert(nextList, { sp[1], z.a })
					end
					if z.b < sp[2] - 0.15 then
						table.insert(nextList, { z.b, sp[2] })
					end
				end
			end
			curList = nextList
		end
		return curList
	end

	-- Y 계약(m): 차도 윗면 0.20 < 노면표시 0.214~0.222 < 연석 윗면 0.35 < 보도 윗면 0.45
	for _, sign in { 1, -1 } do
		local walkW = math.max(sw - 0.14, 0.4)
		local walkOff = sign * (params.width / 2 + 0.19 + walkW / 2)
		local curbOff = sign * (params.width / 2 + 0.08)
		local edgeBandOff = sign * (params.width / 2 + sw - 0.14)
		-- 교차로 절단에 0.25m 여유를 두어 연석/보도가 교차 차도로 삐져나오지 않게 한다
		local clearSpans = spans(sideCuts[sign], 0.25)
		local ramps = rampZonesForSide(sign)
		-- clearSpans 안에 온전히 들어가는 경사로만 걸러낸 뒤 보도 절단·경사로 생성에 동일 목록을 사용
		local validRamps = {}
		for _, rmp in ramps do
			for _, csp in clearSpans do
				if rmp.a >= csp[1] + 0.3 and rmp.b <= csp[2] - 0.3 then
					table.insert(validRamps, rmp)
					break
				end
			end
		end
		local raisedSpans = subtractZones(clearSpans, validRamps)

		for _, sp in raisedSpans do
			-- 보도 인터로킹 블록(200x100mm 실측): 6m 베 단위로 미세 명도 변화
			local bayLen = if isSchoolStreet then 6.0 else 12.0
			local a = sp[1]
			while a < sp[2] - 0.05 do
				local b = math.min(a + bayLen, sp[2])
				local h = hashUnit(a + sign * 37, center)
				local baseCol = if h < 0.35 then COLORS.sidewalkAlt else COLORS.sidewalk
				local col = tint(baseCol, (h - 0.5) * 0.06)
				strip(
					"Sidewalk",
					a,
					b,
					walkOff,
					walkW,
					0.30,
					0.30,
					col,
					Enum.Material.Pavement,
					true,
					"StreetSidewalk200",
					Street.MATS.interlock
				)
				-- 건물쪽 화강석 경계 테두리 띠 (Name="Sidewalk" 로 GeometryAudit 유지, Role 은 ExteriorPbr 회피)
				if sw >= 1.6 then
					strip(
						"Sidewalk",
						a,
						b,
						edgeBandOff,
						0.24,
						0.008,
						0.454,
						COLORS.sidewalkEdge,
						Enum.Material.Granite,
						false,
						"StreetCurbGranite",
						Street.MATS.graniteCurb
					)
				end
				a = b
			end

			-- 1m 단위 절단 화강석 경계석(근거리 핵심 구간 1.0m, 원거리 2.5m)
			local ca = sp[1]
			while ca < sp[2] - 0.05 do
				local nearCore = isSchoolEast or math.abs(ca) < 60
				local unit = if nearCore then 1.0 else 2.5
				local cb = math.min(ca + unit, sp[2])
				local gap = if cb - ca > 0.35 then 0.012 else 0
				local ch = hashUnit(ca * 3.1, sign * 19)
				local cCol = tint(COLORS.curb, (ch - 0.5) * 0.07)
				strip(
					"Curb",
					ca + gap * 0.5,
					cb - gap * 0.5,
					curbOff,
					0.22,
					0.19,
					0.255,
					cCol,
					Enum.Material.Granite,
					true,
					"StreetCurbGranite",
					Street.MATS.graniteCurb
				)
				ca = cb
			end
		end

		-- 연석 경사로 + 황색 점자블록(300x300mm)
		for _, rmp in validRamps do
			local lowTop = 0.245
			local rampW = math.max(0.4, sw - 0.14)
			local rampOff = sign * (params.width / 2 + 0.19 + rampW / 2)
			-- 낮춘 진입부 포장
			strip(
				"Sidewalk",
				rmp.a + 0.75,
				rmp.b - 0.75,
				rampOff,
				rampW,
				lowTop,
				lowTop / 2,
				COLORS.sidewalkAlt,
				Enum.Material.Pavement,
				true,
				"StreetSidewalk200",
				Street.MATS.interlock
			)
			-- 낮춘 화강석 연석(턱 3.5cm)
			strip(
				"Curb",
				rmp.a + 0.05,
				rmp.b - 0.05,
				curbOff,
				0.22,
				lowTop + 0.005,
				(lowTop + 0.005) / 2,
				COLORS.curb,
				Enum.Material.Granite,
				true,
				"StreetCurbGranite",
				Street.MATS.graniteCurb
			)
			-- 양쪽 경사 웨지(WedgePart 로컬 +Z 가 높은 쪽)
			local wedgeH = 0.45 - lowTop
			for _, endSgn in { -1, 1 } do
				local wAlong = if endSgn == -1 then rmp.a + 0.375 else rmp.b - 0.375
				local wPos = if vertical
					then Vector3.new(base + rampOff, lowTop + wedgeH / 2, center + wAlong)
					else Vector3.new(center + wAlong, lowTop + wedgeH / 2, base + rampOff)
				local yaw = if vertical
					then (if endSgn == -1 then 180 else 0)
					else (if endSgn == -1 then -90 else 90)
				local wedge = Geometry.box({
					name = "Sidewalk",
					size = Vector3.new(rampW, wedgeH, 0.75),
					position = wPos,
					color = COLORS.sidewalk,
					parent = model,
					material = Enum.Material.Pavement,
					shape = Enum.PartType.Wedge,
					rotationY = yaw,
					canCollide = true,
					castShadow = false,
				})
				stylePart(wedge, "StreetSidewalk200", Enum.Material.Pavement, Street.MATS.interlock)
				-- 경사 아래 바닥 받침
				strip(
					"Sidewalk",
					if endSgn == -1 then rmp.a else rmp.b - 0.75,
					if endSgn == -1 then rmp.a + 0.75 else rmp.b,
					rampOff,
					rampW,
					lowTop,
					lowTop / 2,
					COLORS.sidewalkAlt,
					Enum.Material.Pavement,
					true,
					"StreetSidewalk200",
					Street.MATS.interlock
				)
			end
			-- 횡단보도 앞 황색 점형 점자블록(보도 폭 안으로 클램프해 좁은 보도 돌출 방지)
			if rmp.tactile then
				local tacMin = params.width / 2 + 0.22
				local tacMax = params.width / 2 + sw - 0.04
				local tacAvail = tacMax - tacMin
				if tacAvail >= 0.25 then
					local tacW = math.min(0.60, tacAvail)
					local tacCenter = math.clamp(
						params.width / 2 + 0.82,
						tacMin + tacW * 0.5,
						tacMax - tacW * 0.5
					)
					strip(
						"TactilePaving",
						rmp.a + 0.85,
						rmp.b - 0.85,
						sign * tacCenter,
						tacW,
						0.012,
						lowTop + 0.006,
						COLORS.tactile,
						Enum.Material.Concrete,
						false,
						"TactilePaving",
						Street.MATS.tactile
					)
				end
			end
		end
	end

	-- 4. 어린이보호구역 적색 미끄럼방지 포장 (SchoolWest 전체 구간)
	if params.redPavementSpan then
		local a, b = params.redPavementSpan[1], params.redPavementSpan[2]
		local mid = (a + b) / 2
		local szp = Geometry.box({
			name = "SchoolZonePavement",
			size = if vertical
				then Vector3.new(params.width - 0.55, 0.008, b - a)
				else Vector3.new(b - a, 0.008, params.width - 0.55),
			position = if vertical
				then Vector3.new(base, 0.205, mid)
				else Vector3.new(mid, 0.205, base),
			color = COLORS.schoolRed,
			parent = model,
			material = Enum.Material.Asphalt,
			canCollide = false,
			castShadow = false,
		})
		stylePart(szp, "StreetSchoolZone", Enum.Material.Asphalt, Street.MATS.schoolRed)
		local stripCenter = Geometry.box({
			name = "SchoolZoneCenterStrip",
			size = if vertical
				then Vector3.new(0.28, 0.008, b - a)
				else Vector3.new(b - a, 0.008, 0.28),
			position = if vertical
				then Vector3.new(base, 0.210, mid)
				else Vector3.new(mid, 0.210, base),
			color = Color3.fromRGB(134, 140, 136),
			parent = model,
			material = Enum.Material.Asphalt,
			canCollide = false,
			castShadow = false,
		})
		stylePart(stripCenter, "StreetAsphalt", Enum.Material.Asphalt, Street.MATS.asphalt)
	end

	-- 5. SchoolEast(강남1길 정문 앞) 어린이보호구역: 적색 미끄럼방지 포장 + "30" 원형 표시 + 과속방지턱 + "어린이보호구역"/"천천히"
	if params.schoolZone and vertical then
		-- 5a. 남측 어린이보호구역 적색 포장(횡단보도 남쪽 z=19.6..47.6)
		local szStart = (params.crosswalkZ or 15.9) + 3.8
		local szEnd = szStart + 28.0
		local szMid = (szStart + szEnd) * 0.5
		local szSouth = Geometry.box({
			name = "SchoolZoneBand",
			size = Vector3.new(params.width - 0.72, 0.008, szEnd - szStart),
			position = Vector3.new(base, 0.205, szMid),
			color = COLORS.schoolRed,
			parent = model,
			material = Enum.Material.Asphalt,
			canCollide = false,
			castShadow = false,
		})
		stylePart(szSouth, "StreetSchoolZone", Enum.Material.Asphalt, Street.MATS.schoolRed)

		-- 적색 포장 위 바퀴 궤적 마모(적색 미끄럼방지 골재가 타이어에 닳아 어두워진 느낌)
		for _, laneSgn in { -1, 1 } do
			local lc = base + laneSgn * (params.width * 0.24)
			for _, wOff in { -0.7, 0.7 } do
				local sc = Geometry.box({
					name = "SchoolZoneWear",
					size = Vector3.new(0.55, 0.004, szEnd - szStart - 0.6),
					position = Vector3.new(lc + wOff, 0.210, szMid),
					color = Color3.fromRGB(78, 56, 54),
					parent = model,
					material = Enum.Material.Asphalt,
					transparency = 0.74,
					canCollide = false,
					castShadow = false,
				})
				stylePart(sc, "StreetTyreTrack", Enum.Material.Asphalt, Street.MATS.asphalt)
			end
		end

		-- 입체 과속방지턱(한국 규격: 길이 3.6m, 높이 0.09m 완만한 사다리꼴 단면, 황/백 마모 띠)
		local bumpZ = szStart + 4.4
		local bumpSpan = params.width - 0.9
		local stripCount = 12
		local stripW = bumpSpan / stripCount
		local profile = {
			{ dz = -1.35, l = 0.9, h = 0.032 },
			{ dz = 0.0, l = 1.8, h = 0.082 },
			{ dz = 1.35, l = 0.9, h = 0.032 },
		}
		for i = 0, stripCount - 1 do
			local sx = base - bumpSpan / 2 + stripW * (i + 0.5)
			local isY = i % 2 == 0
			local bCol = if isY then COLORS.lineYellow else COLORS.lineWhite
			for _, seg in profile do
				local bp = Geometry.box({
					name = "SpeedBump",
					size = Vector3.new(stripW - 0.02, seg.h, seg.l),
					position = Vector3.new(sx, 0.20 + seg.h / 2, bumpZ + seg.dz),
					color = bCol,
					parent = model,
					material = Enum.Material.Concrete,
					transparency = 0.08,
					canCollide = false,
					castShadow = false,
				})
				stylePart(bp, "StreetPaint", Enum.Material.Concrete, Street.MATS.paint)
			end
		end

		-- 양방향 차로 중앙 "30" 원형 제한속도 표시 + "어린이 보호구역" 노면 글자
		local sign30Z = szStart + 10.8
		for _, laneSign in { -1, 1 } do
			local laneX = base + laneSign * (params.width * 0.25)
			addSpeed30Marking(model, Vector3.new(laneX, 0.214, sign30Z), true, laneSign == -1)
			addRoadText(
				model,
				"SchoolZoneText",
				Vector3.new(laneX, 0.214, szStart + 18.0),
				2.3,
				4.2,
				"어린이\n보호구역",
				COLORS.lineWhite,
				nil,
				1,
				true,
				laneSign == -1
			)
		end

		-- 5b. 북측 어린이보호구역 접근부 적색 포장(강남6길 교차부 v05 z=-36.5..정문 앞 z=-5.5)
		local nStart, nEnd = -36.5, -5.5
		local nMid = (nStart + nEnd) * 0.5
		local szNorth = Geometry.box({
			name = "SchoolZoneBandNorth",
			size = Vector3.new(params.width - 0.72, 0.008, nEnd - nStart),
			position = Vector3.new(base, 0.205, nMid),
			color = COLORS.schoolRed,
			parent = model,
			material = Enum.Material.Asphalt,
			canCollide = false,
			castShadow = false,
		})
		stylePart(szNorth, "StreetSchoolZone", Enum.Material.Asphalt, Street.MATS.schoolRed)
		for _, laneSign in { -1, 1 } do
			local laneX = base + laneSign * (params.width * 0.25)
			addSpeed30Marking(model, Vector3.new(laneX, 0.214, -13.5), true, laneSign == -1)
			addRoadText(
				model,
				"SchoolZoneSlowText",
				Vector3.new(laneX, 0.214, -8.8),
				2.2,
				2.6,
				"천천히",
				COLORS.lineWhite,
				nil,
				1,
				true,
				laneSign == -1
			)
		end
		-- 5c. 남북 강남1길 노면 백색 도로명 문구("강남1길" — v03 북행 / v04 남행 차로 가로방향 가독)
		addRoadText(
			model,
			"StreetNameNorth",
			Vector3.new(base + params.width * 0.24, 0.215, -1.5),
			2.8,
			1.8,
			"강남1길",
			COLORS.lineWhite,
			nil,
			1,
			true,
			false
		)
		addRoadText(
			model,
			"StreetNameSouth",
			Vector3.new(base - params.width * 0.24, 0.215, -24.5),
			2.8,
			1.8,
			"강남1길",
			COLORS.lineWhite,
			nil,
			1,
			true,
			true
		)
	end

	-- 5d. 강남6길 입구(v05) 어린이보호구역 적색 미끄럼방지 에이프런(황색 횡단보도 배경)
	if sName == "Gangnam6Gil" and not vertical and type(params.crosswalkX) == "number" then
		local cwX = params.crosswalkX :: number
		local apron = Geometry.box({
			name = "SchoolZoneMouthApron",
			size = Vector3.new(9.0, 0.008, params.width - 0.45),
			position = Vector3.new(cwX - 0.5, 0.206, base),
			color = COLORS.schoolRed,
			parent = model,
			material = Enum.Material.Asphalt,
			canCollide = false,
			castShadow = false,
		})
		stylePart(apron, "StreetSchoolZone", Enum.Material.Asphalt, Street.MATS.schoolRed)
	end

	-- 6. 길가장자리선 (어린이보호구역은 주정차금지 황색 실선, 일반 도로는 마모 백색 실선)
	local useYellowEdge = params.yellowEdgeLines == true or isSchoolEast
	local edgeLineColor = if useYellowEdge then COLORS.lineYellow else COLORS.lineWhite
	for _, sign in { -1, 1 } do
		local edgeOff = sign * (params.width / 2 - 0.36)
		for _, sp in spans(sideCuts[sign], 1.0) do
			strip(
				"EdgeLine",
				sp[1],
				sp[2],
				edgeOff,
				0.14,
				0.008,
				0.214,
				edgeLineColor,
				Enum.Material.Concrete,
				false,
				"StreetPaint",
				Street.MATS.paint,
				0.12
			)
		end
	end

	-- 7. 중앙선 (마모된 황색 복선 / 백색 점선)
	local yellowSolid = params.centerLine == "yellow-solid"
	local lineColor = if yellowSolid then COLORS.lineYellow else COLORS.lineWhite
	if params.centerLine ~= "none" then
		if yellowSolid then
			for _, off in { -0.14, 0.14 } do
				for _, sp in centerSpans do
					strip(
						"CenterLine",
						sp[1],
						sp[2],
						off,
						0.13,
						0.008,
						0.216,
						lineColor,
						Enum.Material.Concrete,
						false,
						"StreetPaint",
						Street.MATS.paint,
						0.12
					)
				end
			end
		else
			for _, sp in centerSpans do
				local a = sp[1] + 0.5
				while a + 3 <= sp[2] do
					strip(
						"CenterLine",
						a,
						a + 3,
						0,
						0.14,
						0.008,
						0.216,
						lineColor,
						Enum.Material.Concrete,
						false,
						"StreetPaint",
						Street.MATS.paint,
						0.14
					)
					a += 6
				end
			end
		end
	end

	-- 8. 4차로 흰 점선(SchoolNorth 등)
	if params.laneDashes then
		for _, sign in { -1, 1 } do
			local off = sign * (params.width / 4)
			for _, sp in centerSpans do
				local a = sp[1] + 0.5
				while a + 3 <= sp[2] do
					strip(
						"LaneDash",
						a,
						a + 3,
						off,
						0.14,
						0.008,
						0.216,
						COLORS.lineWhite,
						Enum.Material.Concrete,
						false,
						"StreetPaint",
						Street.MATS.paint,
						0.14
					)
					a += 6
				end
			end
		end
	end

	-- 9. 한쪽 차로 어린이보호구역 적색 포장(SchoolNorth 남측 차로 — 로드뷰 1207645808/5839)
	if params.redLaneSpan then
		local a, b = params.redLaneSpan[1], params.redLaneSpan[2]
		local sgn = params.redLaneSide or 1
		for _, sp in centerSpans do
			local lo, hi = math.max(sp[1], a), math.min(sp[2], b)
			if hi - lo > 0.1 then
				strip(
					"SchoolZoneLanePavement",
					lo,
					hi,
					sgn * params.width / 4,
					params.width / 2 - 0.65,
					0.008,
					0.205,
					COLORS.schoolRed,
					Enum.Material.Asphalt,
					false,
					"StreetSchoolZone",
					Street.MATS.schoolRed
				)
				-- SchoolNorth 적색 차로 중앙에 30 표시 (로드뷰 1207645808/5839 실측)
				if hi - lo >= 24 then
					local mAlong = (lo + hi) * 0.5
					for _, laneIdx in { -0.125, 0.125 } do
						local lat = sgn * (params.width * 0.25) + laneIdx * params.width
						local mPos = if vertical
							then Vector3.new(base + lat, 0.214, center + mAlong)
							else Vector3.new(center + mAlong, 0.214, base + lat)
						addSpeed30Marking(model, mPos, vertical, false)
					end
				end
			end
		end
	end

	-- 10. SchoolWest 양측 은색 보호난간
	if params.guardRailSpan then
		local railColor = Color3.fromRGB(190, 196, 200)
		local ra = params.guardRailSpan[1] - center
		local rb = params.guardRailSpan[2] - center
		for _, sign in { -1, 1 } do
			local across = sign * (params.width / 2 + 0.28)
			for _, sp in spans(sideCuts[sign], 0.6) do
				local a2 = math.max(sp[1], ra)
				local b2 = math.min(sp[2], rb)
				if b2 - a2 >= 1.8 then
					strip(
						"GuardRailTop",
						a2,
						b2,
						across,
						0.06,
						0.06,
						1.27,
						railColor,
						Enum.Material.Metal,
						false,
						"StreetGuardRail"
					)
					strip(
						"GuardRailMid",
						a2,
						b2,
						across,
						0.04,
						0.04,
						1.00,
						railColor,
						Enum.Material.Metal,
						false,
						"StreetGuardRail"
					)
					local n = math.max(1, math.floor((b2 - a2) / 2.3 + 0.5))
					for i = 0, n do
						local along = a2 + (b2 - a2) * i / n
						local post = Geometry.box({
							name = "GuardRailPost",
							size = Vector3.new(0.86, 0.08, 0.08),
							position = if vertical
								then Vector3.new(base + across, 0.88, center + along)
								else Vector3.new(center + along, 0.88, base + across),
							color = railColor,
							parent = model,
							material = Enum.Material.Metal,
							shape = Enum.PartType.Cylinder,
							canCollide = false,
						})
						post.CFrame = CFrame.new(post.Position) * CFrame.Angles(0, 0, math.rad(90))
						post:SetAttribute("Role", "StreetGuardRail")
					end
				end
			end
		end
	end

	-- 11. 횡단보도(도로 진행방향 줄무늬, 마모 도료 + 바퀴 궤적 얼룩) 및 정지선
	local isSchoolCrosswalk = isSchoolStreet or sName == "Gangnam6Gil" or sName == "Gangnam7Gil"
	local crosswalkColor = if isSchoolCrosswalk then COLORS.crossYellow else COLORS.lineWhite
	local barWidth = 0.50
	local barPitch = 1.05
	local crossDepth = 4.2
	local barSpan = params.width - 1.1
	local barCount = math.max(4, math.floor((barSpan + (barPitch - barWidth)) / barPitch))
	local totalBarSpan = barCount * barPitch - (barPitch - barWidth)

	local function drawCrosswalkX(cwX: number, onlyStopSide: number?)
		for i = 0, barCount - 1 do
			local off = -totalBarSpan / 2 + barWidth / 2 + i * barPitch
			local wearT = 0.10 + hashUnit(i, cwX) * 0.14
			local cw = Geometry.box({
				name = "Crosswalk",
				size = Vector3.new(crossDepth, 0.010, barWidth),
				position = Vector3.new(cwX, 0.219, base + off),
				color = crosswalkColor,
				parent = model,
				material = Enum.Material.Concrete,
				transparency = wearT,
				canCollide = false,
				castShadow = false,
			})
			stylePart(cw, "StreetPaint", Enum.Material.Concrete, Street.MATS.paint)
		end
		for _, laneSgn in { -1, 1 } do
			for _, wOff in { -0.7, 0.7 } do
				local scuff = Geometry.box({
					name = "CrosswalkScuff",
					size = Vector3.new(crossDepth + 0.3, 0.004, 0.52),
					position = Vector3.new(
						cwX,
						0.226,
						base + laneSgn * (params.width * 0.25) + wOff
					),
					color = COLORS.tyreTrack,
					parent = model,
					material = Enum.Material.Asphalt,
					transparency = 0.64,
					canCollide = false,
					castShadow = false,
				})
				stylePart(scuff, "StreetTyreTrack", Enum.Material.Asphalt, Street.MATS.asphalt)
			end
		end
		for _, s in { -1, 1 } do
			if onlyStopSide ~= nil and s ~= onlyStopSide then
				continue
			end
			local sl = Geometry.box({
				name = "StopLine",
				size = Vector3.new(0.42, 0.010, params.width / 2 - 0.55),
				position = Vector3.new(
					cwX - s * (crossDepth / 2 + 2.2),
					0.219,
					base + s * (params.width / 4)
				),
				color = COLORS.lineWhite,
				parent = model,
				material = Enum.Material.Concrete,
				transparency = 0.14,
				canCollide = false,
				castShadow = false,
			})
			stylePart(sl, "StreetPaint", Enum.Material.Concrete, Street.MATS.paint)
		end
	end

	local function drawCrosswalkZ(cwZ: number, onlyStopSide: number?)
		for i = 0, barCount - 1 do
			local off = -totalBarSpan / 2 + barWidth / 2 + i * barPitch
			local wearT = 0.10 + hashUnit(i, cwZ) * 0.14
			local cw = Geometry.box({
				name = "Crosswalk",
				size = Vector3.new(barWidth, 0.010, crossDepth),
				position = Vector3.new(base + off, 0.219, cwZ),
				color = crosswalkColor,
				parent = model,
				material = Enum.Material.Concrete,
				transparency = wearT,
				canCollide = false,
				castShadow = false,
			})
			stylePart(cw, "StreetPaint", Enum.Material.Concrete, Street.MATS.paint)
		end
		for _, laneSgn in { -1, 1 } do
			for _, wOff in { -0.7, 0.7 } do
				local scuff = Geometry.box({
					name = "CrosswalkScuff",
					size = Vector3.new(0.52, 0.004, crossDepth + 0.3),
					position = Vector3.new(
						base + laneSgn * (params.width * 0.25) + wOff,
						0.226,
						cwZ
					),
					color = COLORS.tyreTrack,
					parent = model,
					material = Enum.Material.Asphalt,
					transparency = 0.64,
					canCollide = false,
					castShadow = false,
				})
				stylePart(scuff, "StreetTyreTrack", Enum.Material.Asphalt, Street.MATS.asphalt)
			end
		end
		for _, s in { -1, 1 } do
			if onlyStopSide ~= nil and s ~= onlyStopSide then
				continue
			end
			local sl = Geometry.box({
				name = "StopLine",
				size = Vector3.new(params.width / 2 - 0.55, 0.010, 0.42),
				position = Vector3.new(
					base + s * (params.width / 4),
					0.219,
					cwZ + s * (crossDepth / 2 + 2.2)
				),
				color = COLORS.lineWhite,
				parent = model,
				material = Enum.Material.Concrete,
				transparency = 0.14,
				canCollide = false,
				castShadow = false,
			})
			stylePart(sl, "StreetPaint", Enum.Material.Concrete, Street.MATS.paint)
		end
	end

	if params.crosswalkX and not vertical then
		drawCrosswalkX(params.crosswalkX, nil)
	end
	-- v06 강남5길 × 강남1길 동측 교차로 횡단보도(점자블록 앞 교차부, 서행 진입측 정지선만)
	if sName == "SchoolNorth" and not vertical then
		drawCrosswalkX(center + 61.5, -1)
	end

	if params.crosswalkZ and vertical then
		drawCrosswalkZ(params.crosswalkZ, nil)
	end
	-- v06 강남1길 북단(강남5길 남측 보도 점자블록 연장선) 황색 횡단보도(북행 진입측 정지선만)
	if isSchoolEast and vertical then
		drawCrosswalkZ(center - 78.8, 1)
	end

	-- 도로 전체 격자 회전 적용
	if params.rotationY and params.rotationY ~= 0 then
		local spm = Config.StudsPerMeter
		local pivot = CFrame.new(
			(if vertical then base else center) * spm,
			0,
			(if vertical then center else base) * spm
		)
		local r = CFrame.Angles(0, math.rad(params.rotationY), 0)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = pivot * r * (pivot:Inverse() * d.CFrame)
			end
		end
	end

	return model
end

return Street
