--!strict
-- NeighborhoodRides: 정하동 등록 공원 2곳(Park_254_2 강남1공원, Park_320_1 강남3공원)의
-- Naver 로드뷰 실측 기반 플레이 가능 조합놀이대·그네·시소·스프링·모래놀이 빌더.
-- 실측 구성:
--   * Park_254_2 (강남1공원): 청록 원뿔 지붕 + 연보라 돔 2탑 조합놀이대(주황·청 원통 미끄럼틀,
--     청색 2인 광폭 미끄럼틀, 주황 곡선 미끄럼틀, 무지개 크롤 터널), 은색 A프레임 2연속 그네+안전울타리,
--     시소, 스프링 놀이기구, 모래놀이.
--   * Park_320_1 (강남3공원): 청색 돔 + 적색 돔 2탑 조합놀이대(적색 2인 광폭 미끄럼틀,
--     노랑 곡선 미끄럼틀, 청·노·적 원통 미끄럼틀), 은색 A프레임 2연속 그네+안전울타리,
--     시소, 스프링 놀이기구 2기, 모래놀이.
-- 모든 기구는 PlaygroundTypes 규약(PlaygroundId = parkId, Role, Trigger, Waypoints/ExitPad, WorldPivot/Seat)을
-- 준수해 PlaygroundServer 가 자동으로 전 기구를 구동한다.

local Config = require(script.Parent.Parent.Parent.Config)
local NeighborhoodParks = require(script.Parent.NeighborhoodParks)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)

local NeighborhoodRides = {}

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local NAMES = PlaygroundTypes.CHILD_NAMES
local ROLE_EQUIP = PlaygroundTypes.ROLES.EQUIP
local ROLE_EPDM = PlaygroundTypes.ROLES.EPDM
local ROLE_PROP = PlaygroundTypes.ROLES.PROP

local PALETTE = {
	-- 강남1공원 (254-2) 실측 조합놀이대 색채
	tealRoof = Color3.fromRGB(48, 168, 156),
	lavenderRoof = Color3.fromRGB(224, 152, 212),
	slideBlue = Color3.fromRGB(44, 114, 218),
	slideOrange = Color3.fromRGB(238, 132, 54),
	palmGreen = Color3.fromRGB(58, 158, 86),
	-- 강남3공원 (320-1) 실측 조합놀이대 색채
	domeBlue = Color3.fromRGB(36, 98, 224),
	domeRed = Color3.fromRGB(224, 52, 92),
	slideRed = Color3.fromRGB(226, 56, 96),
	slideYellow = Color3.fromRGB(246, 196, 46),
	-- 공통 기구 색채
	cream = Color3.fromRGB(242, 236, 222),
	timber = Color3.fromRGB(194, 134, 76),
	coral = Color3.fromRGB(232, 98, 58),
	yellow = Color3.fromRGB(244, 194, 54),
	sky = Color3.fromRGB(54, 142, 206),
	steel = Color3.fromRGB(172, 178, 186),
	steelDark = Color3.fromRGB(64, 70, 78),
	sand = Color3.fromRGB(224, 206, 174),
	whale = Color3.fromRGB(70, 160, 214),
	pony = Color3.fromRGB(242, 172, 108),
}

type BuildCtx = {
	parkId: string,
	zoneCF: CFrame,
	parts: number,
}

local function toStudsCF(cfM: CFrame): CFrame
	return CFrame.new(cfM.Position * SPM) * cfM.Rotation
end

local function makeCtx(parkId: string, zone: PlaygroundTypes.ZoneRect): BuildCtx
	return {
		parkId = parkId,
		zoneCF = CFrame.new(zone.cx, zone.surfaceY, zone.cz)
			* CFrame.Angles(0, math.rad(zone.rotationY), 0),
		parts = 0,
	}
end

local function makeBox(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	sizeM: Vector3,
	localCF: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean,
	transparency: number?,
	shape: Enum.PartType?,
	role: string?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = canCollide
	p.CanTouch = false
	p.CastShadow = castShadow
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material
	p.Color = color
	p.Transparency = transparency or 0
	if shape then
		p.Shape = shape
	end
	p.Size = sizeM * SPM
	p.CFrame = toStudsCF(ctx.zoneCF * localCF)
	p:SetAttribute(ATTR.ROLE, role or ROLE_EQUIP)
	p.Parent = parent
	ctx.parts += 1
	return p
end

local function makeRawLocal(
	ctx: BuildCtx,
	parent: Instance,
	sizeM: Vector3,
	localCF: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material
	p.Color = color
	if shape then
		p.Shape = shape
	end
	p.Size = sizeM * SPM
	p.CFrame = toStudsCF(ctx.zoneCF * localCF)
	p.Parent = parent
	return p
end

local function weldLocalPieces(
	ctx: BuildCtx,
	pieces: { BasePart },
	parent: Instance,
	name: string,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
)
	if #pieces == 0 then
		return
	end
	if #pieces == 1 then
		local single = pieces[1]
		single.Name = name
		single.Color = color
		single.Material = material
		single.CanCollide = canCollide
		single.CastShadow = castShadow
		single:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
		single.Parent = parent
		ctx.parts += 1
		return
	end
	local first = pieces[1]
	local rest: { BasePart } = {}
	for i = 2, #pieces do
		table.insert(rest, pieces[i])
	end
	local ok, union = pcall(function()
		return first:UnionAsync(rest, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	end)
	if ok and union then
		for _, p in pieces do
			p:Destroy()
		end
		union.Name = name
		union.UsePartColor = true
		union.Color = color
		union.Material = material
		union.Anchored = true
		union.CanCollide = canCollide
		union.CanTouch = false
		union.CastShadow = castShadow
		union:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
		union.Parent = parent
		ctx.parts += 1
	else
		for _, p in pieces do
			p.Name = name
			p.Color = color
			p.Material = material
			p.CanCollide = canCollide
			p.CastShadow = castShadow
			p:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
			p.Parent = parent
			ctx.parts += 1
		end
	end
end

local function makeVCyl(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	radiusM: number,
	heightM: number,
	centerLocal: Vector3,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean,
	transparency: number?,
	role: string?
): Part
	return makeBox(
		ctx,
		parent,
		name,
		Vector3.new(heightM, radiusM * 2, radiusM * 2),
		CFrame.new(centerLocal) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		canCollide,
		castShadow,
		transparency,
		Enum.PartType.Cylinder,
		role
	)
end

local function makeBeam(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	p0: Vector3,
	p1: Vector3,
	wM: number,
	hM: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
): Part?
	local len = (p1 - p0).Magnitude
	if len < 0.02 then
		return nil
	end
	return makeBox(
		ctx,
		parent,
		name,
		Vector3.new(wM, hM, len),
		CFrame.lookAt((p0 + p1) * 0.5, p1),
		color,
		material,
		canCollide,
		castShadow
	)
end

local function makeSeat(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	sizeM: Vector3,
	posLocal: Vector3,
	faceDirLocal: Vector3,
	color: Color3,
	transparency: number?
): Seat
	local seat = Instance.new("Seat")
	seat.Name = name
	seat.Anchored = true
	seat.CanCollide = false
	seat.CanTouch = true
	seat.CastShadow = false
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.BottomSurface = Enum.SurfaceType.Smooth
	seat.Material = Enum.Material.SmoothPlastic
	seat.Color = color
	seat.Transparency = transparency or 0
	seat.Size = sizeM * SPM
	local face = if faceDirLocal.Magnitude > 0.01 then faceDirLocal.Unit else Vector3.new(0, 0, 1)
	seat.CFrame = toStudsCF(ctx.zoneCF * CFrame.lookAt(posLocal, posLocal + face))
	seat:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	seat.Parent = parent
	ctx.parts += 1
	return seat
end

local function tagEquip(
	ctx: BuildCtx,
	inst: Instance,
	equipId: string,
	kind: PlaygroundTypes.EquipKind
)
	inst:SetAttribute(ATTR.EQUIP_ID, equipId)
	inst:SetAttribute(ATTR.EQUIP_KIND, kind)
	inst:SetAttribute(ATTR.EQUIP_LABEL, PlaygroundTypes.EQUIP_LABELS[kind])
	inst:SetAttribute(ATTR.INTERACTION_KIND, PlaygroundTypes.INTERACTION_KIND)
	inst:SetAttribute(ATTR.PLAYGROUND_ID, ctx.parkId)
end

local function tagPivot(
	ctx: BuildCtx,
	inst: Instance,
	pivotLocal: Vector3,
	axisLocal: Vector3,
	maxAngleDeg: number,
	seatCapacity: number,
	armM: number
)
	local pw = (ctx.zoneCF * CFrame.new(pivotLocal)).Position
	inst:SetAttribute(ATTR.PIVOT_X, pw.X)
	inst:SetAttribute(ATTR.PIVOT_Y, pw.Y)
	inst:SetAttribute(ATTR.PIVOT_Z, pw.Z)
	inst:SetAttribute(ATTR.ROPE_LENGTH_M, armM)
	inst:SetAttribute(ATTR.SWING_AXIS, ctx.zoneCF:VectorToWorldSpace(axisLocal).Unit)
	inst:SetAttribute(ATTR.MAX_ANGLE_DEG, maxAngleDeg)
	inst:SetAttribute(ATTR.SEAT_CAPACITY, seatCapacity)
end

local function addPrompt(trigger: BasePart, kind: PlaygroundTypes.EquipKind, actionText: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlayPrompt"
	prompt.ObjectText = PlaygroundTypes.EQUIP_LABELS[kind]
	prompt.ActionText = actionText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = trigger
end

-- ── 공용 미끄럼틀 빌더 (개방형 광폭/곡선 & 원통형 튜브) ────────

local function attachSlideRuntime(
	ctx: BuildCtx,
	model: Model,
	equipId: string,
	kind: PlaygroundTypes.EquipKind,
	wps: { Vector3 },
	triggerPos: Vector3,
	speedMps: number
)
	tagEquip(ctx, model, equipId, kind)
	model:SetAttribute(ATTR.SLIDE_SPEED_MPS, speedMps)

	local trig = makeBox(
		ctx,
		model,
		NAMES.TRIGGER,
		Vector3.new(1.15, 1.15, 1.15),
		CFrame.new(triggerPos),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquip(ctx, trig, equipId, kind)
	trig:SetAttribute(ATTR.SLIDE_SPEED_MPS, speedMps)
	addPrompt(trig, kind, "미끄럼틀 타기")

	local wpHost = makeBox(
		ctx,
		model,
		NAMES.WAYPOINTS_HOST,
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(wps[1]),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	for i, pt in wps do
		local nextPt = wps[math.min(i + 1, #wps)]
		local prevPt = wps[math.max(i - 1, 1)]
		local dir = nextPt - prevPt
		if dir.Magnitude < 1e-3 then
			dir = Vector3.new(0, 0, 1)
		end
		local att = Instance.new("Attachment")
		att.Name = string.format("%s%02d", NAMES.WAYPOINT_PREFIX, i)
		att.Parent = wpHost
		att.WorldCFrame = toStudsCF(ctx.zoneCF * CFrame.lookAt(pt, pt + dir.Unit))
	end

	local lastPt = wps[#wps]
	local exitPad = makeBox(
		ctx,
		model,
		NAMES.EXIT_PAD,
		Vector3.new(1.55, 0.03, 1.55),
		CFrame.new(lastPt.X, 0.015, lastPt.Z),
		PALETTE.sand,
		Enum.Material.Sand,
		true,
		false,
		0,
		nil,
		ROLE_EPDM
	)
	tagEquip(ctx, exitPad, equipId, kind)
end

local function buildOpenSlideModel(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	wps: { Vector3 },
	triggerPos: Vector3,
	chuteW: number,
	chuteCol: Color3,
	sideCol: Color3
): string
	local m = Instance.new("Model")
	m.Name = equipId
	m.Parent = parent

	for seg = 1, #wps - 1 do
		local a, b = wps[seg], wps[seg + 1]
		local len = (b - a).Magnitude + 0.08
		local cf = CFrame.lookAt((a + b) * 0.5, b)
		makeBox(
			ctx,
			m,
			string.format("SlideChute_%d", seg),
			Vector3.new(chuteW, 0.08, len),
			cf * CFrame.new(0, -0.04, 0),
			chuteCol,
			Enum.Material.SmoothPlastic,
			false,
			true
		)
		for _, sx in { -1, 1 } do
			makeBox(
				ctx,
				m,
				string.format("SlideSide_%d_%d", seg, sx),
				Vector3.new(0.08, 0.28, len),
				cf * CFrame.new(sx * (chuteW * 0.5 + 0.02), 0.10, 0),
				sideCol,
				Enum.Material.SmoothPlastic,
				false,
				false
			)
		end
	end

	attachSlideRuntime(ctx, m, equipId, "WaveSlide", wps, triggerPos, 4.4)
	return equipId
end

local function buildTubeSlideModel(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	wps: { Vector3 },
	triggerPos: Vector3,
	colors: { Color3 }
): string
	local m = Instance.new("Model")
	m.Name = equipId
	m.Parent = parent

	local radius = 0.44
	for seg = 1, #wps - 1 do
		local a, b = wps[seg], wps[seg + 1]
		local len = (b - a).Magnitude + 0.14
		local cf = CFrame.lookAt((a + b) * 0.5, b) * CFrame.Angles(0, math.rad(90), 0)
		local col = colors[((seg - 1) % #colors) + 1]
		makeBox(
			ctx,
			m,
			string.format("TubeSeg_%d", seg),
			Vector3.new(len, radius * 2, radius * 2),
			cf,
			col,
			Enum.Material.SmoothPlastic,
			false,
			true,
			0,
			Enum.PartType.Cylinder
		)
	end
	-- 중간 지지 기둥
	local midPt = wps[math.max(2, math.floor(#wps * 0.6))]
	if midPt.Y > 0.45 then
		makeVCyl(
			ctx,
			m,
			"TubeSupportPost",
			0.055,
			midPt.Y - 0.35,
			Vector3.new(midPt.X, (midPt.Y - 0.35) * 0.5, midPt.Z),
			PALETTE.steel,
			Enum.Material.Metal,
			true,
			false
		)
	end

	attachSlideRuntime(ctx, m, equipId, "TubeSlide", wps, triggerPos, 5.0)
	return equipId
end

-- 공용 타워 지붕 (피라미드 원뿔 또는 둥근 돔, 헤드룸 >= 2.2m 확보)
local function buildTowerRoof(
	ctx: BuildCtx,
	parent: Instance,
	cx: number,
	cz: number,
	eaveY: number,
	col: Color3,
	style: "pyramid" | "dome"
)
	if style == "pyramid" then
		-- 청록 원뿔/사각 피라미드 지붕 (Park_254_2 동탑 실측)
		local pieces: { BasePart } = {
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(2.25, 0.24, 2.25),
				CFrame.new(cx, eaveY + 0.12, cz),
				col,
				Enum.Material.SmoothPlastic,
				nil
			),
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(1.65, 0.28, 1.65),
				CFrame.new(cx, eaveY + 0.38, cz),
				col,
				Enum.Material.SmoothPlastic,
				nil
			),
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(1.02, 0.30, 1.02),
				CFrame.new(cx, eaveY + 0.66, cz),
				col,
				Enum.Material.SmoothPlastic,
				nil
			),
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(0.45, 0.26, 0.45),
				CFrame.new(cx, eaveY + 0.92, cz),
				col,
				Enum.Material.SmoothPlastic,
				nil
			),
		}
		weldLocalPieces(
			ctx,
			pieces,
			parent,
			"TowerPyramidRoof",
			col,
			Enum.Material.SmoothPlastic,
			false,
			true
		)
	else
		-- 둥근 돔 지붕 (Park_254_2 연보라 돔 / Park_320_1 청·적 돔 실측)
		local pieces: { BasePart } = {
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(2.20, 0.18, 2.20),
				CFrame.new(cx, eaveY + 0.09, cz),
				col,
				Enum.Material.SmoothPlastic,
				nil
			),
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(1.90, 0.88, 1.90),
				CFrame.new(cx, eaveY + 0.38, cz),
				col,
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			),
		}
		weldLocalPieces(
			ctx,
			pieces,
			parent,
			"TowerDomeRoof",
			col,
			Enum.Material.SmoothPlastic,
			false,
			true
		)
	end
end

-- ── 1) Park_254_2 (강남1공원) 실측 조합놀이대 (슬라이드 3종) ──

local function buildPark254ComboPlayset(ctx: BuildCtx, parent: Instance): { string }
	local frameM = Instance.new("Model")
	frameM.Name = "Park254_ComboFrame"
	frameM.Parent = parent

	-- 동탑(청록 원뿔 지붕, 데크 1.75m, x=+1.7, z=-0.6)
	local ex, ez, eDeck = 1.7, -0.6, 1.75
	for _, sx in { -0.85, 0.85 } do
		for _, sz in { -0.85, 0.85 } do
			makeVCyl(
				ctx,
				frameM,
				"EastTowerPost",
				0.065,
				eDeck + 2.25,
				Vector3.new(ex + sx, (eDeck + 2.25) * 0.5, ez + sz),
				PALETTE.steel,
				Enum.Material.Metal,
				true,
				true
			)
		end
	end
	makeBox(
		ctx,
		frameM,
		"EastTowerDeck",
		Vector3.new(1.85, 0.12, 1.85),
		CFrame.new(ex, eDeck - 0.06, ez),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	buildTowerRoof(ctx, frameM, ex, ez, eDeck + 2.22, PALETTE.tealRoof, "pyramid")
	-- 동탑 북측 안전 패널
	makeBox(
		ctx,
		frameM,
		"EastGuardN",
		Vector3.new(1.80, 0.92, 0.08),
		CFrame.new(ex, eDeck + 0.46, ez - 0.88),
		PALETTE.yellow,
		Enum.Material.SmoothPlastic,
		true,
		false
	)

	-- 동탑 남측 어두운 금속 보행 계단 7단 (단차 0.25m, 머리 위 100% 개방)
	for i = 1, 7 do
		local sz = 0.40 + (7 - i + 0.5) * 0.34
		makeBox(
			ctx,
			frameM,
			string.format("Combo254Step_%d", i),
			Vector3.new(1.06, 0.09, 0.36),
			CFrame.new(ex, 0.25 * i - 0.045, sz),
			PALETTE.steelDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	for _, sx in { -0.56, 0.56 } do
		makeBeam(
			ctx,
			frameM,
			"Combo254Handrail",
			Vector3.new(ex + sx, 0.75, 2.75),
			Vector3.new(ex + sx, eDeck + 0.78, 0.35),
			0.05,
			0.05,
			PALETTE.steelDark,
			Enum.Material.Metal,
			false,
			false
		)
	end

	-- 중앙 무지개 크롤 터널 연결교 (x=0.0, z=-0.6, 바닥 보행 가능 + 상부 아치 비충돌)
	makeBox(
		ctx,
		frameM,
		"RainbowBridgeDeck",
		Vector3.new(1.65, 0.12, 1.20),
		CFrame.new(0.0, eDeck - 0.10, ez),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	local ribCols = { PALETTE.slideBlue, PALETTE.yellow, PALETTE.slideOrange, PALETTE.tealRoof }
	for ri = 1, 4 do
		local rx = -0.60 + (ri - 1) * 0.40
		makeBox(
			ctx,
			frameM,
			string.format("TunnelRib_%d", ri),
			Vector3.new(0.32, 1.16, 1.16),
			CFrame.new(rx, eDeck + 0.62, ez),
			ribCols[ri],
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			Enum.PartType.Cylinder
		)
	end

	-- 서탑(연보라 돔 지붕, 데크 1.60m, x=-1.7, z=-0.6)
	local wx, wz, wDeck = -1.7, -0.6, 1.60
	for _, sx in { -0.85, 0.85 } do
		for _, sz in { -0.85, 0.85 } do
			makeVCyl(
				ctx,
				frameM,
				"WestTowerPost",
				0.065,
				wDeck + 2.25,
				Vector3.new(wx + sx, (wDeck + 2.25) * 0.5, wz + sz),
				PALETTE.steel,
				Enum.Material.Metal,
				true,
				true
			)
		end
	end
	makeBox(
		ctx,
		frameM,
		"WestTowerDeck",
		Vector3.new(1.85, 0.12, 1.85),
		CFrame.new(wx, wDeck - 0.06, wz),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	buildTowerRoof(ctx, frameM, wx, wz, wDeck + 2.22, PALETTE.lavenderRoof, "dome")
	makeBox(
		ctx,
		frameM,
		"WestGuardN",
		Vector3.new(1.80, 0.92, 0.08),
		CFrame.new(wx, wDeck + 0.46, wz - 0.88),
		PALETTE.slideBlue,
		Enum.Material.SmoothPlastic,
		true,
		false
	)

	-- 서단 확장 데크 + 야자수 장식 기둥 (d1_crops.png 좌상단 실측)
	local xExt, extDeck = -3.25, 1.48
	makeBox(
		ctx,
		frameM,
		"WestExtDeck",
		Vector3.new(1.35, 0.12, 1.45),
		CFrame.new(xExt, extDeck - 0.06, wz),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	makeVCyl(
		ctx,
		frameM,
		"PalmFinialPost",
		0.065,
		extDeck + 1.85,
		Vector3.new(xExt - 0.55, (extDeck + 1.85) * 0.5, wz - 0.65),
		PALETTE.steel,
		Enum.Material.Metal,
		true,
		false
	)
	makeBox(
		ctx,
		frameM,
		"PalmCrown",
		Vector3.new(0.85, 0.18, 0.85),
		CFrame.new(xExt - 0.55, extDeck + 1.88, wz - 0.65),
		PALETTE.palmGreen,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makeBox(
		ctx,
		frameM,
		"WestExtGuardN",
		Vector3.new(1.30, 0.85, 0.08),
		CFrame.new(xExt, extDeck + 0.44, wz - 0.68),
		PALETTE.slideBlue,
		Enum.Material.SmoothPlastic,
		true,
		false
	)

	local ids: { string } = {}

	-- 슬라이드 1: 주황·청 줄무늬 곡선 원통 미끄럼틀 (동탑 → 동남측 착지)
	table.insert(
		ids,
		buildTubeSlideModel(ctx, parent, "Park254_TubeSlide_1", {
			Vector3.new(ex + 0.90, eDeck + 0.08, ez),
			Vector3.new(ex + 1.55, 1.48, ez + 0.18),
			Vector3.new(ex + 2.15, 1.15, ez + 0.55),
			Vector3.new(ex + 2.65, 0.82, ez + 1.05),
			Vector3.new(ex + 2.95, 0.50, ez + 1.65),
			Vector3.new(ex + 3.10, 0.24, ez + 2.30),
		}, Vector3.new(ex + 0.62, eDeck + 0.55, ez), { PALETTE.slideOrange, PALETTE.slideBlue })
	)

	-- 슬라이드 2: 청색 2인 광폭 개방 미끄럼틀 (서탑 → 남측 착지)
	table.insert(
		ids,
		buildOpenSlideModel(ctx, parent, "Park254_WaveSlide_1", {
			Vector3.new(wx, wDeck + 0.02, wz + 0.92),
			Vector3.new(wx, 1.32, wz + 1.55),
			Vector3.new(wx, 1.04, wz + 2.18),
			Vector3.new(wx, 0.72, wz + 2.80),
			Vector3.new(wx, 0.42, wz + 3.40),
			Vector3.new(wx, 0.18, wz + 3.98),
		}, Vector3.new(wx, wDeck + 0.55, wz + 0.55), 1.12, PALETTE.slideBlue, PALETTE.slideBlue)
	)

	-- 슬라이드 3: 주황 곡선 미끄럼틀 (서단 데크 → 남서측 착지)
	table.insert(
		ids,
		buildOpenSlideModel(
			ctx,
			parent,
			"Park254_SpiralSlide_1",
			{
				Vector3.new(xExt - 0.55, extDeck + 0.02, wz + 0.35),
				Vector3.new(xExt - 1.05, 1.20, wz + 0.90),
				Vector3.new(xExt - 1.38, 0.88, wz + 1.55),
				Vector3.new(xExt - 1.48, 0.55, wz + 2.25),
				Vector3.new(xExt - 1.35, 0.20, wz + 2.95),
			},
			Vector3.new(xExt - 0.20, extDeck + 0.52, wz + 0.20),
			0.82,
			PALETTE.slideOrange,
			PALETTE.slideOrange
		)
	)

	return ids
end

-- ── 2) Park_320_1 (강남3공원) 실측 쌍둥이 돔 조합놀이대 (슬라이드 3종) ──

local function buildPark320ComboPlayset(ctx: BuildCtx, parent: Instance): { string }
	local frameM = Instance.new("Model")
	frameM.Name = "Park320_ComboFrame"
	frameM.Parent = parent

	local deckY = 1.65
	-- 남탑(청색 돔 지붕, x=-0.2, z=+1.7)
	local sx0, sz0 = -0.2, 1.7
	for _, px in { -0.85, 0.85 } do
		for _, pz in { -0.85, 0.85 } do
			makeVCyl(
				ctx,
				frameM,
				"SouthTowerPost",
				0.065,
				deckY + 2.25,
				Vector3.new(sx0 + px, (deckY + 2.25) * 0.5, sz0 + pz),
				PALETTE.domeBlue,
				Enum.Material.Metal,
				true,
				true
			)
		end
	end
	makeBox(
		ctx,
		frameM,
		"SouthTowerDeck",
		Vector3.new(1.85, 0.12, 1.85),
		CFrame.new(sx0, deckY - 0.06, sz0),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	buildTowerRoof(ctx, frameM, sx0, sz0, deckY + 2.22, PALETTE.domeBlue, "dome")
	makeBox(
		ctx,
		frameM,
		"SouthGuardS",
		Vector3.new(1.80, 0.92, 0.08),
		CFrame.new(sx0, deckY + 0.46, sz0 + 0.88),
		PALETTE.slideYellow,
		Enum.Material.SmoothPlastic,
		true,
		false
	)
	makeBox(
		ctx,
		frameM,
		"SouthGuardE",
		Vector3.new(0.08, 0.92, 1.80),
		CFrame.new(sx0 + 0.88, deckY + 0.46, sz0),
		PALETTE.slideRed,
		Enum.Material.SmoothPlastic,
		true,
		false
	)

	-- 중앙 연결교 (x=-0.2, z=0.0)
	makeBox(
		ctx,
		frameM,
		"CenterBridgeDeck",
		Vector3.new(1.30, 0.12, 1.65),
		CFrame.new(sx0, deckY - 0.06, 0.0),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	for _, sideX in { -0.62, 0.62 } do
		makeBox(
			ctx,
			frameM,
			"BridgeRail",
			Vector3.new(0.06, 0.82, 1.55),
			CFrame.new(sx0 + sideX, deckY + 0.42, 0.0),
			PALETTE.domeBlue,
			Enum.Material.Metal,
			true,
			false
		)
	end

	-- 북탑(적색 돔 지붕, x=-0.2, z=-1.7)
	local nx0, nz0 = -0.2, -1.7
	for _, px in { -0.85, 0.85 } do
		for _, pz in { -0.85, 0.85 } do
			makeVCyl(
				ctx,
				frameM,
				"NorthTowerPost",
				0.065,
				deckY + 2.25,
				Vector3.new(nx0 + px, (deckY + 2.25) * 0.5, nz0 + pz),
				PALETTE.domeBlue,
				Enum.Material.Metal,
				true,
				true
			)
		end
	end
	makeBox(
		ctx,
		frameM,
		"NorthTowerDeck",
		Vector3.new(1.85, 0.12, 1.85),
		CFrame.new(nx0, deckY - 0.06, nz0),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		true,
		true
	)
	buildTowerRoof(ctx, frameM, nx0, nz0, deckY + 2.22, PALETTE.domeRed, "dome")

	-- 북탑 서측 어두운 금속 계단 7단 (단차 0.236m, d1_crops.png 좌하단 실측, 머리 위 100% 개방)
	for i = 1, 7 do
		local lx = nx0 - 0.98 - (7 - i + 0.5) * 0.33
		makeBox(
			ctx,
			frameM,
			string.format("Combo320Step_%d", i),
			Vector3.new(0.35, 0.09, 1.02),
			CFrame.new(lx, (deckY / 7) * i - 0.045, nz0 + 0.35),
			PALETTE.steelDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	for _, dz in { -0.54, 0.54 } do
		makeBeam(
			ctx,
			frameM,
			"Combo320Handrail",
			Vector3.new(nx0 - 3.35, 0.72, nz0 + 0.35 + dz),
			Vector3.new(nx0 - 0.95, deckY + 0.75, nz0 + 0.35 + dz),
			0.05,
			0.05,
			PALETTE.domeBlue,
			Enum.Material.Metal,
			false,
			false
		)
	end

	local ids: { string } = {}

	-- 슬라이드 1: 적색 2인 광폭 개방 미끄럼틀 (남탑 → 서측 착지, d1_crops.png 좌하단 실측)
	table.insert(
		ids,
		buildOpenSlideModel(ctx, parent, "Park320_WaveSlide_1", {
			Vector3.new(sx0 - 0.92, deckY + 0.02, sz0),
			Vector3.new(sx0 - 1.58, 1.34, sz0),
			Vector3.new(sx0 - 2.24, 1.02, sz0),
			Vector3.new(sx0 - 2.90, 0.68, sz0),
			Vector3.new(sx0 - 3.55, 0.36, sz0),
			Vector3.new(sx0 - 4.10, 0.18, sz0),
		}, Vector3.new(sx0 - 0.52, deckY + 0.55, sz0), 1.18, PALETTE.slideRed, PALETTE.slideRed)
	)

	-- 슬라이드 2: 노랑 곡선 미끄럼틀 (북탑 → 북서측 착지, d1_crops.png 좌하단 실측)
	table.insert(
		ids,
		buildOpenSlideModel(
			ctx,
			parent,
			"Park320_YellowSlide_1",
			{
				Vector3.new(nx0 - 0.35, deckY + 0.02, nz0 - 0.90),
				Vector3.new(nx0 - 0.95, 1.32, nz0 - 1.45),
				Vector3.new(nx0 - 1.72, 0.96, nz0 - 1.82),
				Vector3.new(nx0 - 2.55, 0.58, nz0 - 1.98),
				Vector3.new(nx0 - 3.35, 0.20, nz0 - 1.90),
			},
			Vector3.new(nx0 - 0.20, deckY + 0.55, nz0 - 0.55),
			0.82,
			PALETTE.slideYellow,
			PALETTE.slideYellow
		)
	)

	-- 슬라이드 3: 청·노·적 원통 미끄럼틀 (북탑 → 동남측 착지, d1_crops.png 우하단 실측)
	table.insert(
		ids,
		buildTubeSlideModel(
			ctx,
			parent,
			"Park320_TubeSlide_1",
			{
				Vector3.new(nx0 + 0.90, deckY + 0.08, nz0),
				Vector3.new(nx0 + 1.62, 1.40, nz0 + 0.20),
				Vector3.new(nx0 + 2.32, 1.06, nz0 + 0.52),
				Vector3.new(nx0 + 2.98, 0.72, nz0 + 0.92),
				Vector3.new(nx0 + 3.58, 0.42, nz0 + 1.32),
				Vector3.new(nx0 + 4.10, 0.22, nz0 + 1.65),
			},
			Vector3.new(nx0 + 0.58, deckY + 0.55, nz0),
			{ PALETTE.domeBlue, PALETTE.slideYellow, PALETTE.domeRed }
		)
	)

	return ids
end

-- ── 3) 공용 2연속 일반 그네 + 실측 파이프 안전울타리 ──────────

local function buildDoubleSwings(
	ctx: BuildCtx,
	parent: Instance,
	id1: string,
	id2: string
): { string }
	local frameM = Instance.new("Model")
	frameM.Name = "ParkSwingFrame"
	frameM.Parent = parent
	local barY = 2.60
	for _, lx in { -2.4, 2.4 } do
		for _, sz in { -1, 1 } do
			makeBeam(
				ctx,
				frameM,
				"SwingLeg",
				Vector3.new(lx, 0, sz * 1.05),
				Vector3.new(lx, barY, 0),
				0.10,
				0.10,
				PALETTE.steel,
				Enum.Material.Metal,
				true,
				true
			)
		end
	end
	makeBox(
		ctx,
		frameM,
		"SwingCrossbar",
		Vector3.new(5.0, 0.12, 0.12),
		CFrame.new(0, barY, 0),
		PALETTE.steel,
		Enum.Material.Metal,
		true,
		true,
		0,
		Enum.PartType.Cylinder
	)

	-- 그네 뒤쪽·양측 안전 파이프 난간 (d1_park320_b.png 우하단 & d1_crops2.png 실측, 용접 1유니온)
	local guardPieces: { BasePart } = {
		makeRawLocal(
			ctx,
			frameM,
			Vector3.new(5.4, 0.055, 0.055),
			CFrame.new(0, 0.74, -2.55),
			PALETTE.steel,
			Enum.Material.Metal,
			nil
		),
		makeRawLocal(
			ctx,
			frameM,
			Vector3.new(0.055, 0.76, 0.055),
			CFrame.new(-2.65, 0.38, -2.55),
			PALETTE.steel,
			Enum.Material.Metal,
			nil
		),
		makeRawLocal(
			ctx,
			frameM,
			Vector3.new(0.055, 0.76, 0.055),
			CFrame.new(0, 0.38, -2.55),
			PALETTE.steel,
			Enum.Material.Metal,
			nil
		),
		makeRawLocal(
			ctx,
			frameM,
			Vector3.new(0.055, 0.76, 0.055),
			CFrame.new(2.65, 0.38, -2.55),
			PALETTE.steel,
			Enum.Material.Metal,
			nil
		),
	}
	weldLocalPieces(
		ctx,
		guardPieces,
		frameM,
		"SwingBackGuardRail",
		PALETTE.steel,
		Enum.Material.Metal,
		true,
		false
	)

	local ids = { id1, id2 }
	local xs = { -1.05, 1.05 }
	local cols = { PALETTE.steelDark, PALETTE.steelDark }
	local ropeLen = 1.92
	for idx = 1, 2 do
		local id = ids[idx]
		local lx = xs[idx]
		local seatY = barY - ropeLen
		local sm = Instance.new("Model")
		sm.Name = id
		sm.Parent = parent
		for _, sx in { -0.28, 0.28 } do
			makeBox(
				ctx,
				sm,
				"SwingChain",
				Vector3.new(0.032, ropeLen - 0.06, 0.032),
				CFrame.new(lx + sx, barY - ropeLen * 0.5, 0),
				PALETTE.steel,
				Enum.Material.Metal,
				false,
				false
			)
		end
		makeSeat(
			ctx,
			sm,
			NAMES.SWING_SEAT_PREFIX .. "1",
			Vector3.new(0.60, 0.08, 0.28),
			Vector3.new(lx, seatY, 0),
			Vector3.new(0, 0, 1),
			cols[idx]
		)
		local trig = makeBox(
			ctx,
			sm,
			NAMES.TRIGGER,
			Vector3.new(0.85, 0.90, 0.70),
			CFrame.new(lx, seatY + 0.30, 0),
			cols[idx],
			Enum.Material.SmoothPlastic,
			false,
			false,
			1
		)
		addPrompt(trig, "NormalSwing", "그네 타기")
		local pivotLocal = Vector3.new(lx, barY, 0)
		sm.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
		tagEquip(ctx, sm, id, "NormalSwing")
		tagEquip(ctx, trig, id, "NormalSwing")
		tagPivot(ctx, sm, pivotLocal, Vector3.new(1, 0, 0), 55, 1, ropeLen)
		tagPivot(ctx, trig, pivotLocal, Vector3.new(1, 0, 0), 55, 1, ropeLen)
	end
	return ids
end

-- ── 4) 시소 1기 ──────────────────────────────────────────────

local function buildParkSeesaw(ctx: BuildCtx, parent: Instance, equipId: string): string
	local pivotY = 0.62
	local beamHalf = 1.48
	local baseM = Instance.new("Model")
	baseM.Name = equipId .. "_Base"
	baseM.Parent = parent
	for _, sz in { -0.14, 0.14 } do
		makeBeam(
			ctx,
			baseM,
			"SeesawFootA",
			Vector3.new(-0.36, 0, sz * 2.4),
			Vector3.new(0, pivotY - 0.05, sz),
			0.10,
			0.10,
			PALETTE.steelDark,
			Enum.Material.Metal,
			true,
			false
		)
		makeBeam(
			ctx,
			baseM,
			"SeesawFootB",
			Vector3.new(0.36, 0, sz * 2.4),
			Vector3.new(0, pivotY - 0.05, sz),
			0.10,
			0.10,
			PALETTE.steelDark,
			Enum.Material.Metal,
			true,
			false
		)
	end

	local sm = Instance.new("Model")
	sm.Name = equipId
	sm.Parent = parent
	makeBox(
		ctx,
		sm,
		"SeesawBeam",
		Vector3.new(beamHalf * 2, 0.10, 0.30),
		CFrame.new(0, pivotY, 0),
		PALETTE.coral,
		Enum.Material.SmoothPlastic,
		false,
		true
	)
	for _, sx in { -1, 1 } do
		local ex = sx * (beamHalf - 0.22)
		makeSeat(
			ctx,
			sm,
			NAMES.SEAT_PREFIX .. tostring(if sx < 0 then 1 else 2),
			Vector3.new(0.40, 0.08, 0.34),
			Vector3.new(ex, pivotY + 0.09, 0),
			Vector3.new(-sx, 0, 0),
			PALETTE.cream
		)
		makeBox(
			ctx,
			sm,
			"SeesawHandle",
			Vector3.new(0.05, 0.38, 0.34),
			CFrame.new(ex - sx * 0.26, pivotY + 0.28, 0),
			PALETTE.steel,
			Enum.Material.Metal,
			false,
			false
		)
	end
	local pivotLocal = Vector3.new(0, pivotY, 0)
	sm.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
	tagEquip(ctx, sm, equipId, "Seesaw")
	tagPivot(ctx, sm, pivotLocal, Vector3.new(0, 0, 1), 22, 2, beamHalf)
	local trig = makeBox(
		ctx,
		sm,
		NAMES.TRIGGER,
		Vector3.new(2.4, 1.0, 1.0),
		CFrame.new(0, pivotY + 0.4, 0),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquip(ctx, trig, equipId, "Seesaw")
	tagPivot(ctx, trig, pivotLocal, Vector3.new(0, 0, 1), 22, 2, beamHalf)
	addPrompt(trig, "Seesaw", "시소 타기")
	return equipId
end

-- ── 5) 스프링 놀이기구 1기 (좌석 안장 상면 정밀 배치) ────────

local function buildParkSpring(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	lx: number,
	lz: number,
	bodyCol: Color3
): string
	makeVCyl(
		ctx,
		parent,
		equipId .. "_Base",
		0.28,
		0.06,
		Vector3.new(lx, 0.03, lz),
		PALETTE.steelDark,
		Enum.Material.Metal,
		true,
		false
	)
	local m = Instance.new("Model")
	m.Name = equipId
	m.Parent = parent
	for i = 1, 3 do
		makeVCyl(
			ctx,
			m,
			string.format("SpringCoil_%d", i),
			0.14,
			0.05,
			Vector3.new(lx, 0.08 + 0.09 * i, lz),
			PALETTE.coral,
			Enum.Material.Metal,
			false,
			false
		)
	end
	makeBox(
		ctx,
		m,
		"SpringBody",
		Vector3.new(0.92, 0.38, 0.34),
		CFrame.new(lx, 0.64, lz),
		bodyCol,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makeBox(
		ctx,
		m,
		"SpringHead",
		Vector3.new(0.28, 0.28, 0.24),
		CFrame.new(lx + 0.50, 0.84, lz),
		bodyCol,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makeBox(
		ctx,
		m,
		"SpringHandle",
		Vector3.new(0.05, 0.05, 0.36),
		CFrame.new(lx + 0.28, 0.96, lz),
		PALETTE.steel,
		Enum.Material.Metal,
		false,
		false
	)
	makeSeat(
		ctx,
		m,
		NAMES.SEAT_PREFIX .. "1",
		Vector3.new(0.36, 0.06, 0.32),
		Vector3.new(lx - 0.04, 0.86, lz),
		Vector3.new(1, 0, 0),
		bodyCol,
		1
	)
	local pivotLocal = Vector3.new(lx, 0.06, lz)
	m.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
	tagEquip(ctx, m, equipId, "SpringRider")
	tagPivot(ctx, m, pivotLocal, Vector3.new(0, 0, 1), 18, 1, 0.62)
	local trig = makeBox(
		ctx,
		m,
		NAMES.TRIGGER,
		Vector3.new(1.0, 0.9, 0.7),
		CFrame.new(lx, 0.55, lz),
		bodyCol,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquip(ctx, trig, equipId, "SpringRider")
	tagPivot(ctx, trig, pivotLocal, Vector3.new(0, 0, 1), 18, 1, 0.62)
	addPrompt(trig, "SpringRider", "스프링 타기")
	return equipId
end

-- ── 6) 모래놀이 인터랙션 스팟 (대형 모래놀이터 내부) ────────

local function buildParkSandPlaySpot(ctx: BuildCtx, parent: Instance, equipId: string): string
	local sand = Instance.new("Model")
	sand.Name = equipId
	sand.Parent = parent
	tagEquip(ctx, sand, equipId, "SandPit")

	makeVCyl(
		ctx,
		sand,
		"SandMound",
		0.85,
		0.24,
		Vector3.new(0.0, 0.12, 0.0),
		PALETTE.sand,
		Enum.Material.Sand,
		false,
		false,
		0,
		ROLE_EPDM
	)
	makeVCyl(
		ctx,
		sand,
		"SandBucket",
		0.14,
		0.24,
		Vector3.new(-0.95, 0.12, 0.35),
		PALETTE.yellow,
		Enum.Material.SmoothPlastic,
		false,
		false,
		0,
		ROLE_PROP
	)
	makeBox(
		ctx,
		sand,
		"SandSpade",
		Vector3.new(0.38, 0.04, 0.08),
		CFrame.new(0.85, 0.04, 0.45) * CFrame.Angles(0, math.rad(25), 0),
		PALETTE.coral,
		Enum.Material.SmoothPlastic,
		false,
		false,
		0,
		nil,
		ROLE_PROP
	)
	local trig = makeBox(
		ctx,
		sand,
		NAMES.TRIGGER,
		Vector3.new(2.8, 0.8, 2.4),
		CFrame.new(0, 0.40, 0),
		PALETTE.sand,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquip(ctx, trig, equipId, "SandPit")
	addPrompt(trig, "SandPit", "모래놀이 하기")
	return equipId
end

function NeighborhoodRides.buildForPark(
	parent: Instance,
	parkId: string
): PlaygroundTypes.EquipBuildResult
	local spec = NeighborhoodParks.getParkSpec(parkId)
	if not spec then
		return { parts = 0, equipmentIds = {} }
	end

	local ridesFolder = Instance.new("Model")
	ridesFolder.Name = "ParkRides"
	ridesFolder.Parent = parent

	local ids: { string } = {}
	local total = 0

	if parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		local zCombo = spec.zones.comboPlayset
		if zCombo then
			local c = makeCtx(parkId, zCombo)
			for _, sid in buildPark254ComboPlayset(c, ridesFolder) do
				table.insert(ids, sid)
			end
			total += c.parts
		end
		local zSwing = spec.zones.swingZone
		if zSwing then
			local c = makeCtx(parkId, zSwing)
			for _, sid in buildDoubleSwings(c, ridesFolder, "Park254_Swing_1", "Park254_Swing_2") do
				table.insert(ids, sid)
			end
			total += c.parts
		end
		local zSeesaw = spec.zones.seesawZone
		if zSeesaw then
			local c = makeCtx(parkId, zSeesaw)
			table.insert(ids, buildParkSeesaw(c, ridesFolder, "Park254_Seesaw_1"))
			total += c.parts
		end
		local zSpring = spec.zones.springZone
		if zSpring then
			local c = makeCtx(parkId, zSpring)
			table.insert(
				ids,
				buildParkSpring(c, ridesFolder, "Park254_Spring_1", 0, 0, PALETTE.whale)
			)
			total += c.parts
		end
		local zSand = spec.zones.sandPitZone
		if zSand then
			local c = makeCtx(parkId, zSand)
			table.insert(ids, buildParkSandPlaySpot(c, ridesFolder, "Park254_SandPit_1"))
			total += c.parts
		end
	elseif parkId == NeighborhoodParks.PARK_IDS.PARK_320_1 then
		local zCombo = spec.zones.comboPlayset
		if zCombo then
			local c = makeCtx(parkId, zCombo)
			for _, sid in buildPark320ComboPlayset(c, ridesFolder) do
				table.insert(ids, sid)
			end
			total += c.parts
		end
		local zSwing = spec.zones.swingZone
		if zSwing then
			local c = makeCtx(parkId, zSwing)
			for _, sid in buildDoubleSwings(c, ridesFolder, "Park320_Swing_1", "Park320_Swing_2") do
				table.insert(ids, sid)
			end
			total += c.parts
		end
		local zSeesaw = spec.zones.seesawZone
		if zSeesaw then
			local c = makeCtx(parkId, zSeesaw)
			table.insert(ids, buildParkSeesaw(c, ridesFolder, "Park320_Seesaw_1"))
			total += c.parts
		end
		local zSpring = spec.zones.springZone
		if zSpring then
			local c = makeCtx(parkId, zSpring)
			table.insert(
				ids,
				buildParkSpring(c, ridesFolder, "Park320_Spring_1", -1.1, 0, PALETTE.whale)
			)
			table.insert(
				ids,
				buildParkSpring(c, ridesFolder, "Park320_Spring_2", 1.1, 0, PALETTE.pony)
			)
			total += c.parts
		end
		local zSand = spec.zones.sandPitZone
		if zSand then
			local c = makeCtx(parkId, zSand)
			table.insert(ids, buildParkSandPlaySpot(c, ridesFolder, "Park320_SandPit_1"))
			total += c.parts
		end
	end

	return {
		parts = total,
		equipmentIds = ids,
	}
end

return NeighborhoodRides
