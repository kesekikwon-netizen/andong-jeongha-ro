--!strict
-- RideBuilders: 정하동 어린이공원 Commit 2 놀이기구 지오메트리
-- 터널 언덕 · 시소 2 · 회전무대 · 짚라인 · 트램펄린 2 · 평균대/징검다리 · 스프링 기구 2 · 유아존(모래·미끄럼틀·그네·스프링·놀이집).
-- 모든 구역 좌표는 ParkParcel.getZoneLayout() 의 비중첩 구역 내부에 엄격 수납한다.
-- 규약(PlaygroundTypes + 아래 상수): 모든 파트 Role 부여, Seat 이름 Seat_1.., Trigger/PushTrigger/BouncePad/Trolley/ExitPad/Waypoints(WP_xx).

local Config = require(script.Parent.Parent.Parent.Config)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)

local RideBuilders = {}

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local NAMES = PlaygroundTypes.CHILD_NAMES
local ROLE_EQUIP = PlaygroundTypes.ROLES.EQUIP
local ROLE_EPDM = PlaygroundTypes.ROLES.EPDM
local ROLE_PROP = PlaygroundTypes.ROLES.PROP

-- Commit 2 추가 규약 이름 (PlaygroundServer / PlaygroundPlaytest 와 공유)
RideBuilders.NAMES = table.freeze({
	PUSH_TRIGGER = "PushTrigger",
	BOUNCE_PAD = "BouncePad",
	TROLLEY = "Trolley",
	SEAT_PREFIX = "Seat_",
})

local PALETTE = {
	frameTeal = Color3.fromRGB(36, 138, 150),
	coral = Color3.fromRGB(232, 98, 58),
	yellow = Color3.fromRGB(244, 194, 54),
	sky = Color3.fromRGB(54, 142, 206),
	green = Color3.fromRGB(86, 176, 96),
	greenDark = Color3.fromRGB(58, 140, 74),
	cream = Color3.fromRGB(242, 236, 222),
	timber = Color3.fromRGB(194, 134, 76),
	timberDark = Color3.fromRGB(142, 92, 48),
	steel = Color3.fromRGB(168, 174, 182),
	steelDark = Color3.fromRGB(84, 90, 98),
	rubberBlack = Color3.fromRGB(46, 48, 52),
	sand = Color3.fromRGB(226, 204, 152),
	pink = Color3.fromRGB(238, 138, 164),
	purple = Color3.fromRGB(150, 110, 206),
	padBlue = Color3.fromRGB(66, 152, 212),
	padOrange = Color3.fromRGB(236, 136, 62),
	padGreen = Color3.fromRGB(108, 184, 82),
	whale = Color3.fromRGB(70, 160, 214),
	whaleBelly = Color3.fromRGB(236, 240, 244),
	pony = Color3.fromRGB(242, 172, 108),
}

type BuildCtx = {
	zoneCF: CFrame,
	parts: number,
}

local function toStudsCF(cfM: CFrame): CFrame
	return CFrame.new(cfM.Position * SPM) * cfM.Rotation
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

-- 세로 원통 (Roblox Cylinder 축 = 로컬 X → Z 90° 회전으로 세운다)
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
	index: number,
	sizeM: Vector3,
	posLocal: Vector3,
	faceDirLocal: Vector3,
	color: Color3,
	transparency: number?
): Seat
	local seat = Instance.new("Seat")
	seat.Name = RideBuilders.NAMES.SEAT_PREFIX .. tostring(index)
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
	local face = if faceDirLocal.Magnitude > 0.01 then faceDirLocal.Unit else Vector3.new(0, 0, -1)
	seat.CFrame = toStudsCF(ctx.zoneCF * CFrame.lookAt(posLocal, posLocal + face))
	seat:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	seat.Parent = parent
	ctx.parts += 1
	return seat
end

local function tagEquip(inst: Instance, equipId: string, kind: PlaygroundTypes.EquipKind)
	inst:SetAttribute(ATTR.EQUIP_ID, equipId)
	inst:SetAttribute(ATTR.EQUIP_KIND, kind)
	inst:SetAttribute(ATTR.EQUIP_LABEL, PlaygroundTypes.EQUIP_LABELS[kind])
	inst:SetAttribute(ATTR.INTERACTION_KIND, PlaygroundTypes.INTERACTION_KIND)
	inst:SetAttribute(ATTR.PLAYGROUND_ID, PlaygroundTypes.PLAYGROUND_ID)
end

-- 회전·진자 기구 메타데이터 (PivotX/Y/Z 월드 미터, SwingAxis 월드 단위벡터)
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

local function makeTrigger(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	sizeM: Vector3,
	posLocal: Vector3,
	equipId: string,
	kind: PlaygroundTypes.EquipKind,
	actionText: string,
	cylinder: boolean?
): Part
	local trig = makeBox(
		ctx,
		parent,
		name,
		sizeM,
		CFrame.new(posLocal),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1,
		if cylinder then Enum.PartType.Cylinder else nil
	)
	tagEquip(trig, equipId, kind)
	addPrompt(trig, kind, actionText)
	return trig
end

local function makeWaypoints(ctx: BuildCtx, parent: Instance, points: { Vector3 }): Part
	local host = makeBox(
		ctx,
		parent,
		NAMES.WAYPOINTS_HOST,
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(points[1]),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	for i, pt in points do
		local nextPt = points[math.min(i + 1, #points)]
		local prevPt = points[math.max(i - 1, 1)]
		local dir = nextPt - prevPt
		if dir.Magnitude < 0.01 then
			dir = Vector3.new(1, 0, 0)
		end
		local att = Instance.new("Attachment")
		att.Name = string.format("%s%02d", NAMES.WAYPOINT_PREFIX, i)
		-- Attachment 는 부모 지정 후에 WorldCFrame 을 설정한다 (부모 전 설정은 월드값이 이중 적용됨)
		att.Parent = host
		att.WorldCFrame = toStudsCF(ctx.zoneCF * CFrame.lookAt(pt, pt + dir.Unit))
	end
	return host
end

local function makeExitPad(
	ctx: BuildCtx,
	parent: Instance,
	posLocal: Vector3,
	sizeM: number,
	color: Color3
): Part
	return makeBox(
		ctx,
		parent,
		NAMES.EXIT_PAD,
		Vector3.new(sizeM, 0.04, sizeM),
		CFrame.new(posLocal.X, 0.02, posLocal.Z),
		color,
		Enum.Material.SmoothPlastic,
		true,
		false,
		0,
		nil,
		ROLE_EPDM
	)
end

local function zoneContext(zone: PlaygroundTypes.ZoneRect): BuildCtx
	return {
		zoneCF = CFrame.new(zone.cx, zone.surfaceY, zone.cz)
			* CFrame.Angles(0, math.rad(zone.rotationY), 0),
		parts = 0,
	}
end

-- ── 1) 터널 언덕 ─────────────────────────────────────────────
-- 7.0×7.0m 구역: 계단형 4단 언덕(단차 0.55m) + 폭 1.9m·높이 2.2m 달리기 터널(남북 관통) + 지붕판 위 걷는 정상.
local function buildTunnelHill(ctx: BuildCtx, parent: Instance): string
	local equipId = "TunnelHill_1"
	local hill = Instance.new("Model")
	hill.Name = equipId
	hill.Parent = parent
	tagEquip(hill, equipId, "TunnelHill")

	local depth = 6.4
	local tunnelHalf = 0.95
	local tierW = { 3.35, 2.85, 2.35, 1.95 } -- 외곽 x 반폭 (터널벽 바깥)
	local tierColors = { PALETTE.greenDark, PALETTE.green, PALETTE.yellow, PALETTE.green }
	for k = 1, 4 do
		local h = 0.55 * k
		for _, sx in { -1, 1 } do
			local outer = tierW[k]
			local width = outer - tunnelHalf
			makeBox(
				ctx,
				hill,
				string.format("HillTier_%d_%d", k, sx),
				Vector3.new(width, h, depth - (k - 1) * 0.12),
				CFrame.new(sx * (tunnelHalf + width * 0.5), h * 0.5, 0),
				tierColors[k],
				Enum.Material.SmoothPlastic,
				true,
				k == 1,
				0,
				nil,
				ROLE_EPDM
			)
		end
	end
	-- 터널 지붕 슬래브 (천장 높이 2.2m) + 정상 걷는 면
	makeBox(
		ctx,
		hill,
		"HillRoof",
		Vector3.new(3.9, 0.30, depth - 0.36),
		CFrame.new(0, 2.35, 0),
		PALETTE.padOrange,
		Enum.Material.SmoothPlastic,
		true,
		true,
		0,
		nil,
		ROLE_EPDM
	)
	-- 정상 난간 낮은 둔덕 링 (0.18m) 으로 모서리 추락 방지
	for _, sz in { -1, 1 } do
		makeBox(
			ctx,
			hill,
			"HillSummitCurb",
			Vector3.new(3.9, 0.18, 0.14),
			CFrame.new(0, 2.59, sz * (depth - 0.36) * 0.5),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end
	-- 터널 입구 아치 프레임 4개 (양 끝 + 중간 2)
	for _, z in { -3.05, -1.0, 1.0, 3.05 } do
		for _, sx in { -1, 1 } do
			makeBox(
				ctx,
				hill,
				"TunnelRib",
				Vector3.new(0.16, 2.2, 0.16),
				CFrame.new(sx * (tunnelHalf + 0.02), 1.10, z),
				PALETTE.cream,
				Enum.Material.SmoothPlastic,
				false,
				false
			)
		end
		makeBox(
			ctx,
			hill,
			"TunnelRibTop",
			Vector3.new(tunnelHalf * 2 + 0.2, 0.16, 0.16),
			CFrame.new(0, 2.20, z),
			PALETTE.cream,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end
	-- 동·서 측면 오르는 경사 보조판 대신 4단 계단식 자체가 오르막
	return equipId
end

-- ── 2) 시소 (2기) ────────────────────────────────────────────
local function buildSeesaw(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	lz: number,
	accent: Color3
)
	local pivotY = 0.62
	local beamHalf = 1.6

	-- 고정 받침 (회전하지 않도록 부모에 별도 배치 → PivotTo 시 빔·좌석만 부드럽게 회전)
	local baseModel = Instance.new("Model")
	baseModel.Name = equipId .. "_Base"
	baseModel.Parent = parent
	for _, sz in { -0.14, 0.14 } do
		makeBeam(
			ctx,
			baseModel,
			"SeesawFootA",
			Vector3.new(-0.40, 0, lz + sz * 2.4),
			Vector3.new(0, pivotY - 0.05, lz + sz),
			0.10,
			0.10,
			PALETTE.steelDark,
			Enum.Material.Metal,
			true,
			false
		)
		makeBeam(
			ctx,
			baseModel,
			"SeesawFootB",
			Vector3.new(0.40, 0, lz + sz * 2.4),
			Vector3.new(0, pivotY - 0.05, lz + sz),
			0.10,
			0.10,
			PALETTE.steelDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	makeBox(
		ctx,
		baseModel,
		"SeesawFulcrum",
		Vector3.new(0.18, 0.18, 0.44),
		CFrame.new(0, pivotY - 0.12, lz),
		PALETTE.steelDark,
		Enum.Material.Metal,
		false,
		false
	)

	-- 회전 빔 모델 (WorldPivot=중앙 힌지)
	local seesaw = Instance.new("Model")
	seesaw.Name = equipId
	seesaw.Parent = parent
	makeBox(
		ctx,
		seesaw,
		"SeesawBeam",
		Vector3.new(beamHalf * 2, 0.10, 0.30),
		CFrame.new(0, pivotY, lz),
		accent,
		Enum.Material.SmoothPlastic,
		false,
		true
	)
	for _, sx in { -1, 1 } do
		local ex = sx * (beamHalf - 0.22)
		-- 의자 + 손잡이 + 고무 범퍼
		makeSeat(
			ctx,
			seesaw,
			if sx < 0 then 1 else 2,
			Vector3.new(0.40, 0.08, 0.34),
			Vector3.new(ex, pivotY + 0.09, lz),
			Vector3.new(-sx, 0, 0),
			PALETTE.cream
		)
		makeBox(
			ctx,
			seesaw,
			"SeesawSeatBoard",
			Vector3.new(0.42, 0.06, 0.36),
			CFrame.new(ex, pivotY + 0.07, lz),
			PALETTE.cream,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		makeBox(
			ctx,
			seesaw,
			"SeesawHandle",
			Vector3.new(0.05, 0.40, 0.34),
			CFrame.new(ex - sx * 0.28, pivotY + 0.30, lz),
			PALETTE.steel,
			Enum.Material.Metal,
			false,
			false
		)
		makeBox(
			ctx,
			seesaw,
			"SeesawBumper",
			Vector3.new(0.26, 0.20, 0.30),
			CFrame.new(sx * (beamHalf + 0.08), pivotY - 0.02, lz),
			PALETTE.rubberBlack,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end

	local pivotLocal = Vector3.new(0, pivotY, lz)
	seesaw.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
	tagEquip(seesaw, equipId, "Seesaw")
	tagPivot(ctx, seesaw, pivotLocal, Vector3.new(0, 0, 1), 22, 2, beamHalf)
	local trig = makeTrigger(
		ctx,
		seesaw,
		NAMES.TRIGGER,
		Vector3.new(2.6, 1.1, 1.1),
		Vector3.new(0, pivotY + 0.40, lz),
		equipId,
		"Seesaw",
		"타기"
	)
	tagPivot(ctx, trig, pivotLocal, Vector3.new(0, 0, 1), 22, 2, beamHalf)
end

-- ── 3) 회전무대 ──────────────────────────────────────────────
local function buildMerryGoRound(ctx: BuildCtx, parent: Instance): string
	local equipId = "MerryGoRound_1"
	local model = Instance.new("Model")
	model.Name = equipId
	model.Parent = parent
	local deckY = 0.36
	local deckR = 1.30

	-- 고정 기초 (회전 안 함): 낮은 기초 링 + 중앙 스핀들
	makeVCyl(
		ctx,
		parent,
		"MerryBase",
		1.38,
		0.20,
		Vector3.new(0, 0.10, 0),
		PALETTE.steelDark,
		Enum.Material.Metal,
		true,
		false
	)
	makeVCyl(
		ctx,
		parent,
		"MerrySpindle",
		0.12,
		0.30,
		Vector3.new(0, 0.32, 0),
		PALETTE.steel,
		Enum.Material.Metal,
		false,
		false
	)

	-- 회전 데크 하위 모델(Deck): Trigger·PushTrigger 는 고정 유지하고 Deck 만 회전시켜
	-- 바깥에서 [F] 로 연속 밀어 돌릴 때도 프롬프트가 이탈하지 않게 한다
	local deckModel = Instance.new("Model")
	deckModel.Name = NAMES.DECK
	deckModel.Parent = model

	-- 회전 데크 (원판) + 8등분 컬러 패널
	makeVCyl(
		ctx,
		deckModel,
		"MerryDeck",
		deckR,
		0.10,
		Vector3.new(0, deckY, 0),
		PALETTE.timber,
		Enum.Material.WoodPlanks,
		true,
		true
	)
	local panelColors = { PALETTE.coral, PALETTE.yellow, PALETTE.sky, PALETTE.green }
	for i = 0, 7 do
		local ang = (i / 8) * math.pi * 2 + math.pi / 8
		local mid =
			Vector3.new(math.cos(ang) * deckR * 0.62, deckY + 0.056, math.sin(ang) * deckR * 0.62)
		makeBox(
			ctx,
			deckModel,
			string.format("MerryPanel_%d", i + 1),
			Vector3.new(0.62, 0.014, 0.46),
			CFrame.new(mid) * CFrame.Angles(0, -ang, 0),
			panelColors[(i % #panelColors) + 1],
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end
	-- 중앙 휠 + 4갈래 안전 손잡이 바
	makeVCyl(
		ctx,
		deckModel,
		"MerryHub",
		0.20,
		0.14,
		Vector3.new(0, deckY + 0.12, 0),
		PALETTE.coral,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	for i = 0, 3 do
		local ang = (i / 4) * math.pi * 2 + math.pi / 4
		local out = Vector3.new(math.cos(ang) * 0.92, deckY + 0.62, math.sin(ang) * 0.92)
		makeBeam(
			ctx,
			deckModel,
			"MerrySpoke",
			Vector3.new(0, deckY + 0.78, 0),
			out,
			0.06,
			0.06,
			PALETTE.steel,
			Enum.Material.Metal,
			false,
			false
		)
		makeBox(
			ctx,
			deckModel,
			"MerryPost",
			Vector3.new(0.07, 0.62, 0.07),
			CFrame.new(out.X, deckY + 0.31 + 0.05, out.Z),
			PALETTE.steel,
			Enum.Material.Metal,
			false,
			false
		)
		-- 탑승 좌석 4개 (원판 위, 중심을 향함)
		local seatPos = Vector3.new(
			math.cos(ang + math.pi / 4) * 0.84,
			deckY + 0.12,
			math.sin(ang + math.pi / 4) * 0.84
		)
		makeSeat(
			ctx,
			deckModel,
			i + 1,
			Vector3.new(0.40, 0.08, 0.34),
			seatPos,
			Vector3.new(-seatPos.X, 0, -seatPos.Z),
			PALETTE.cream,
			0
		)
	end
	-- 외곽 곡선 안전 손잡이 링 (12각)
	for i = 0, 11 do
		local ang = (i / 12) * math.pi * 2
		local nextAng = ((i + 1) / 12) * math.pi * 2
		local a = Vector3.new(
			math.cos(ang) * (deckR - 0.06),
			deckY + 0.95,
			math.sin(ang) * (deckR - 0.06)
		)
		local b = Vector3.new(
			math.cos(nextAng) * (deckR - 0.06),
			deckY + 0.95,
			math.sin(nextAng) * (deckR - 0.06)
		)
		makeBeam(
			ctx,
			deckModel,
			"MerryRail",
			a,
			b,
			0.05,
			0.05,
			PALETTE.coral,
			Enum.Material.Metal,
			false,
			false
		)
	end

	local pivotLocal = Vector3.new(0, deckY, 0)
	local pivotStudsCF = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
	deckModel.WorldPivot = pivotStudsCF
	model.WorldPivot = pivotStudsCF
	tagEquip(model, equipId, "MerryGoRound")
	model:SetAttribute(ATTR.SPIN_MAX_RAD_S, PlaygroundTypes.LIMITS.MERRY_MAX_SPIN_RAD_S)
	tagPivot(ctx, model, pivotLocal, Vector3.new(0, 1, 0), 360, 4, deckR)
	local ride = makeVCyl(
		ctx,
		model,
		NAMES.TRIGGER,
		0.85,
		1.0,
		Vector3.new(0, deckY + 0.50, 0),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquip(ride, equipId, "MerryGoRound")
	addPrompt(ride, "MerryGoRound", "타기")
	tagPivot(ctx, ride, pivotLocal, Vector3.new(0, 1, 0), 360, 4, deckR)
	-- 밖에서 밀기 트리거: 회전대 외곽 손잡이 바깥(중심 Trigger 와 1.85m 이격 + F 키 + AlwaysShow → 프롬프트 겹침 0)
	local push = makeBox(
		ctx,
		model,
		RideBuilders.NAMES.PUSH_TRIGGER,
		Vector3.new(1.45, 0.95, 0.95),
		CFrame.new(0, deckY + 0.56, deckR + 0.55),
		PALETTE.cream,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquip(push, equipId, "MerryGoRound")
	addPrompt(push, "MerryGoRound", "밀어 돌리기")
	tagPivot(ctx, push, pivotLocal, Vector3.new(0, 1, 0), 360, 4, deckR)
	local pushPrompt = push:FindFirstChildOfClass("ProximityPrompt")
	if pushPrompt then
		pushPrompt.ObjectText = "회전무대 밀기"
		pushPrompt.KeyboardKeyCode = Enum.KeyCode.F
		pushPrompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		pushPrompt.MaxActivationDistance = 12
	end
	return equipId
end

-- ── 4) 짚라인 ────────────────────────────────────────────────
local function buildZipLine(ctx: BuildCtx, parent: Instance): string
	local equipId = "ZipLine_1"
	local model = Instance.new("Model")
	model.Name = equipId
	model.Parent = parent
	tagEquip(model, equipId, "ZipLine")

	local launchX, landX = -8.0, 8.0
	local yStart, yEnd = 3.40, 2.50
	local deckY = 1.20

	-- 발사 데크 (1.3×1.4m, 높이 1.2m) + 지지 기둥 4 + 난간(서·북)
	makeBox(
		ctx,
		model,
		"LaunchDeck",
		Vector3.new(1.30, 0.14, 1.50),
		CFrame.new(-7.55, deckY - 0.07, 0),
		PALETTE.timber,
		Enum.Material.WoodPlanks,
		true,
		true
	)
	for _, sx in { -8.16, -6.94 } do
		for _, sz in { -0.68, 0.68 } do
			makeBox(
				ctx,
				model,
				"DeckLeg",
				Vector3.new(0.12, deckY - 0.14, 0.12),
				CFrame.new(sx, (deckY - 0.14) * 0.5, sz),
				PALETTE.timberDark,
				Enum.Material.Wood,
				true,
				false
			)
		end
	end
	-- 서쪽·북쪽 난간 (남쪽=계단, 동쪽=출발 개방)
	makeBox(
		ctx,
		model,
		"LaunchRailW",
		Vector3.new(0.07, 0.07, 1.50),
		CFrame.new(-8.18, deckY + 0.95, 0),
		PALETTE.coral,
		Enum.Material.Metal,
		false,
		false
	)
	makeBox(
		ctx,
		model,
		"LaunchRailWGuard",
		Vector3.new(0.07, 0.95, 1.50),
		CFrame.new(-8.18, deckY + 0.48, 0),
		PALETTE.coral,
		Enum.Material.SmoothPlastic,
		true,
		false,
		1
	)
	makeBox(
		ctx,
		model,
		"LaunchRailN",
		Vector3.new(1.30, 0.07, 0.07),
		CFrame.new(-7.55, deckY + 0.95, -0.74),
		PALETTE.coral,
		Enum.Material.Metal,
		false,
		false
	)
	makeBox(
		ctx,
		model,
		"LaunchRailNGuard",
		Vector3.new(1.30, 0.95, 0.07),
		CFrame.new(-7.55, deckY + 0.48, -0.74),
		PALETTE.coral,
		Enum.Material.SmoothPlastic,
		true,
		false,
		1
	)
	-- 남쪽에서 올라가는 계단 5단 (단차 0.24m, zipLineZone depth ±2.2m 내부 엄격 수납)
	for i = 1, 5 do
		makeBox(
			ctx,
			model,
			string.format("LaunchStep_%d", i),
			Vector3.new(1.10, 0.10, 0.28),
			CFrame.new(-7.55, 0.24 * i - 0.05, 0.75 + (5 - i) * 0.24 + 0.14),
			PALETTE.sky,
			Enum.Material.SmoothPlastic,
			true,
			false
		)
	end
	for _, sx in { -8.14, -6.96 } do
		makeBeam(
			ctx,
			model,
			"LaunchStairRail",
			Vector3.new(sx, 0.9, 2.02),
			Vector3.new(sx, deckY + 0.9, 0.78),
			0.06,
			0.06,
			PALETTE.yellow,
			Enum.Material.Metal,
			false,
			false
		)
	end

	-- A자 타워 2기 (발사/도착). 상단 크로스빔에 케이블 고정
	for _, spec in { { x = launchX, top = yStart + 0.12 }, { x = landX, top = yEnd + 0.12 } } do
		for _, sz in { -0.62, 0.62 } do
			makeBeam(
				ctx,
				model,
				"ZipTowerLeg",
				Vector3.new(spec.x, 0, sz * 1.9),
				Vector3.new(spec.x, spec.top, sz),
				0.14,
				0.14,
				PALETTE.frameTeal,
				Enum.Material.Metal,
				true,
				true
			)
		end
		makeBox(
			ctx,
			model,
			"ZipTowerBeam",
			Vector3.new(0.18, 0.16, 1.4),
			CFrame.new(spec.x, spec.top, 0),
			PALETTE.frameTeal,
			Enum.Material.Metal,
			false,
			true
		)
		makeBox(
			ctx,
			model,
			"ZipTowerCap",
			Vector3.new(0.26, 0.14, 0.26),
			CFrame.new(spec.x, spec.top + 0.10, 0),
			PALETTE.coral,
			Enum.Material.Metal,
			false,
			false
		)
	end
	-- 주 케이블 (가늘고 팽팽)
	makeBeam(
		ctx,
		model,
		"ZipCable",
		Vector3.new(launchX, yStart, 0),
		Vector3.new(landX, yEnd, 0),
		0.04,
		0.04,
		PALETTE.steel,
		Enum.Material.Metal,
		false,
		false
	)
	-- 도착 완충 범퍼 + 케이블 정지 스토퍼
	makeBox(
		ctx,
		model,
		"LandingBuffer",
		Vector3.new(0.5, 0.5, 1.2),
		CFrame.new(7.7, 0.25, 0),
		PALETTE.rubberBlack,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	makeBox(
		ctx,
		model,
		"CableStopper",
		Vector3.new(0.12, 0.20, 0.20),
		CFrame.new(7.35, yEnd + 0.08, 0),
		PALETTE.coral,
		Enum.Material.Metal,
		false,
		false
	)

	-- 트롤리 (도르래 + 수직 로드 + 손잡이 + 걸터앉는 Seat_1)
	local startPt =
		Vector3.new(-7.1, yStart + (yEnd - yStart) * ((-7.1 - launchX) / (landX - launchX)), 0)
	local endPt =
		Vector3.new(6.6, yStart + (yEnd - yStart) * ((6.6 - launchX) / (landX - launchX)), 0)
	local trolley = Instance.new("Model")
	trolley.Name = RideBuilders.NAMES.TROLLEY
	trolley.Parent = model
	makeBox(
		ctx,
		trolley,
		"TrolleyPulley",
		Vector3.new(0.30, 0.12, 0.14),
		CFrame.new(startPt),
		PALETTE.coral,
		Enum.Material.Metal,
		false,
		false
	)
	makeVCyl(
		ctx,
		trolley,
		"TrolleyRod",
		0.025,
		0.95,
		startPt + Vector3.new(0, -0.55, 0),
		PALETTE.steel,
		Enum.Material.Metal,
		false,
		false
	)
	makeVCyl(
		ctx,
		trolley,
		"TrolleyGrip",
		0.03,
		0.55,
		startPt + Vector3.new(0, -1.05, 0),
		PALETTE.yellow,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	-- 가로 손잡이는 Z 방향 원통
	local grip = trolley:FindFirstChild("TrolleyGrip")
	if grip and grip:IsA("BasePart") then
		grip.CFrame = toStudsCF(
			ctx.zoneCF
				* CFrame.new(startPt + Vector3.new(0, -1.05, 0))
				* CFrame.Angles(0, math.rad(90), 0)
		)
	end
	makeSeat(
		ctx,
		trolley,
		1,
		Vector3.new(0.40, 0.08, 0.34),
		startPt + Vector3.new(0, -1.62, 0),
		Vector3.new(1, 0, 0),
		PALETTE.cream,
		1
	)
	trolley.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(startPt))
	tagEquip(trolley, equipId, "ZipLine")

	makeWaypoints(ctx, model, { startPt, endPt })
	makeExitPad(ctx, model, Vector3.new(6.4, 0, 0), 2.2, PALETTE.padBlue)
	local trig = makeTrigger(
		ctx,
		model,
		NAMES.TRIGGER,
		Vector3.new(1.3, 1.6, 1.5),
		Vector3.new(-7.35, deckY + 0.9, 0),
		equipId,
		"ZipLine",
		"짚라인 타기"
	)
	trig:SetAttribute(ATTR.SLIDE_SPEED_MPS, 6.0)
	model:SetAttribute(ATTR.SLIDE_SPEED_MPS, 6.0)
	return equipId
end

-- ── 5) 트램펄린 ──────────────────────────────────────────────
local function buildTrampoline(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	lx: number,
	lz: number
)
	local model = Instance.new("Model")
	model.Name = equipId
	model.Parent = parent
	tagEquip(model, equipId, "Trampoline")
	-- 외곽 패드 링 + 안쪽 스프링 우물(매트 아래) + 탄성 매트(BouncePad 상면 0.155m)
	makeVCyl(
		ctx,
		model,
		"TrampRim",
		1.12,
		0.145,
		Vector3.new(lx, 0.0725, lz),
		PALETTE.padBlue,
		Enum.Material.SmoothPlastic,
		true,
		false
	)
	makeVCyl(
		ctx,
		model,
		"TrampWell",
		0.95,
		0.08,
		Vector3.new(lx, 0.06, lz),
		PALETTE.steelDark,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	local pad = makeVCyl(
		ctx,
		model,
		RideBuilders.NAMES.BOUNCE_PAD,
		0.92,
		0.10,
		Vector3.new(lx, 0.105, lz),
		PALETTE.rubberBlack,
		Enum.Material.SmoothPlastic,
		true,
		false
	)
	pad.CanTouch = true
	tagEquip(pad, equipId, "Trampoline")
	model:SetAttribute(ATTR.BOUNCE_APEX_M, 2.1)
	pad:SetAttribute(ATTR.BOUNCE_APEX_M, 2.1)
	-- 매트 중앙 마크 링 (장식)
	makeVCyl(
		ctx,
		model,
		"TrampMark",
		0.45,
		0.010,
		Vector3.new(lx, 0.160, lz),
		PALETTE.yellow,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	-- 명시적 Trigger + ProximityPrompt (점프하기, 매트 중앙 위 y=0.72m)
	local trig = makeTrigger(
		ctx,
		model,
		NAMES.TRIGGER,
		Vector3.new(1.9, 1.15, 1.9),
		Vector3.new(lx, 0.72, lz),
		equipId,
		"Trampoline",
		"점프하기"
	)
	trig:SetAttribute(ATTR.BOUNCE_APEX_M, 2.1)
end

-- ── 6) 평균대 + 징검다리 ─────────────────────────────────────
local function buildBalanceBeam(ctx: BuildCtx, parent: Instance)
	local equipId = "BalanceBeam_1"
	local model = Instance.new("Model")
	model.Name = equipId
	model.Parent = parent
	tagEquip(model, equipId, "BalanceBeam")
	-- 평균대: 길이 3.4m, 폭 0.26m, 높이 0.34m (3지점 지지)
	local z = 1.85
	makeBox(
		ctx,
		model,
		"BalanceBeamBoard",
		Vector3.new(3.4, 0.12, 0.26),
		CFrame.new(-3.0, 0.34, z),
		PALETTE.timber,
		Enum.Material.WoodPlanks,
		true,
		true
	)
	for _, x in { -4.55, -3.0, -1.45 } do
		makeBox(
			ctx,
			model,
			"BalanceBeamLeg",
			Vector3.new(0.14, 0.28, 0.30),
			CFrame.new(x, 0.14, z),
			PALETTE.sky,
			Enum.Material.SmoothPlastic,
			true,
			false
		)
	end
	-- 징검다리 6개 (높이 0.12~0.30m)
	local stones = {
		{ -0.6, 1.2, 0.14, PALETTE.coral },
		{ 0.1, 2.0, 0.20, PALETTE.yellow },
		{ 0.8, 1.3, 0.26, PALETTE.green },
		{ 1.5, 2.1, 0.20, PALETTE.sky },
		{ 2.2, 1.4, 0.14, PALETTE.pink },
		{ 2.9, 2.0, 0.22, PALETTE.purple },
	}
	for i, s in stones do
		makeVCyl(
			ctx,
			model,
			string.format("StepStone_%d", i),
			0.30,
			s[3],
			Vector3.new(s[1], s[3] * 0.5, s[2]),
			s[4],
			Enum.Material.SmoothPlastic,
			true,
			false
		)
	end
end

-- ── 7) 스프링 놀이기구 ───────────────────────────────────────
local function buildSpringRider(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	lx: number,
	lz: number,
	kind: "whale" | "pony",
	scale: number
)
	local model = Instance.new("Model")
	model.Name = equipId
	model.Parent = parent
	local s = scale
	local bodyCol = if kind == "whale" then PALETTE.whale else PALETTE.pony
	local seatY = 0.52 * s + 0.10

	-- 받침 판 (고정부: parent 에 배치해 흔들릴 때 바닥 고정 유지) + 4단 코일 스프링
	makeVCyl(
		ctx,
		parent,
		equipId .. "_Base",
		0.30 * s,
		0.06,
		Vector3.new(lx, 0.03, lz),
		PALETTE.steelDark,
		Enum.Material.Metal,
		true,
		false
	)
	for i = 1, 4 do
		makeVCyl(
			ctx,
			model,
			string.format("SpringCoil_%d", i),
			(if i % 2 == 0 then 0.13 else 0.16) * s,
			0.05,
			Vector3.new(lx, 0.06 + 0.075 * i * s, lz),
			PALETTE.coral,
			Enum.Material.Metal,
			false,
			false
		)
	end
	-- 몸통 + 머리/꼬리/지느러미 (코가 +X)
	local bodyY = seatY + 0.10
	makeBox(
		ctx,
		model,
		"SpringBody",
		Vector3.new(0.96 * s, 0.42 * s, 0.34 * s),
		CFrame.new(lx, bodyY, lz),
		bodyCol,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	if kind == "whale" then
		makeBox(
			ctx,
			model,
			"WhaleBelly",
			Vector3.new(0.80 * s, 0.14 * s, 0.30 * s),
			CFrame.new(lx + 0.02, bodyY - 0.16 * s, lz),
			PALETTE.whaleBelly,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		makeBox(
			ctx,
			model,
			"WhaleTail",
			Vector3.new(0.34 * s, 0.14 * s, 0.50 * s),
			CFrame.new(lx - 0.52 * s, bodyY + 0.22 * s, lz),
			PALETTE.whale,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		makeBox(
			ctx,
			model,
			"WhaleSpout",
			Vector3.new(0.06 * s, 0.18 * s, 0.06 * s),
			CFrame.new(lx + 0.18 * s, bodyY + 0.30 * s, lz),
			PALETTE.sky,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	else
		makeBox(
			ctx,
			model,
			"PonyHead",
			Vector3.new(0.30 * s, 0.32 * s, 0.24 * s),
			CFrame.new(lx + 0.54 * s, bodyY + 0.22 * s, lz),
			bodyCol,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		makeBox(
			ctx,
			model,
			"PonyMane",
			Vector3.new(0.10 * s, 0.30 * s, 0.10 * s),
			CFrame.new(lx + 0.38 * s, bodyY + 0.26 * s, lz),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		makeBox(
			ctx,
			model,
			"PonyTail",
			Vector3.new(0.10 * s, 0.30 * s, 0.10 * s),
			CFrame.new(lx - 0.52 * s, bodyY - 0.02 * s, lz),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end
	makeBox(
		ctx,
		model,
		"SpringEye",
		Vector3.new(0.04, 0.06, 0.06),
		CFrame.new(lx + 0.42 * s, bodyY + 0.10 * s, lz + 0.18 * s),
		PALETTE.rubberBlack,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	-- 손잡이 2개
	for _, sz in { -1, 1 } do
		makeBox(
			ctx,
			model,
			"SpringHandle",
			Vector3.new(0.05, 0.05, 0.14 * s),
			CFrame.new(lx + 0.30 * s, bodyY + 0.30 * s, lz + sz * 0.20 * s),
			PALETTE.steel,
			Enum.Material.Metal,
			false,
			false
		)
	end
	makeSeat(
		ctx,
		model,
		1,
		Vector3.new(0.36, 0.06, 0.32),
		Vector3.new(lx, bodyY + 0.21 * s, lz),
		Vector3.new(1, 0, 0),
		bodyCol,
		1
	)

	local pivotLocal = Vector3.new(lx, 0.06, lz)
	model.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
	tagEquip(model, equipId, "SpringRider")
	tagPivot(ctx, model, pivotLocal, Vector3.new(0, 0, -1), 24, 1, seatY)
	local trig = makeTrigger(
		ctx,
		model,
		NAMES.TRIGGER,
		Vector3.new(1.1, 0.95, 0.85),
		Vector3.new(lx, bodyY + 0.12, lz),
		equipId,
		"SpringRider",
		"스프링 타기"
	)
	tagPivot(ctx, trig, pivotLocal, Vector3.new(0, 0, -1), 24, 1, seatY)
end

-- ── 8) 유아존 (외곽 안전 연석은 ParkGround 가 toddlerGateNorth/East 개방으로 시공) ──
local function buildToddlerZone(ctx: BuildCtx, parent: Instance)
	local curbColors = { PALETTE.coral, PALETTE.yellow, PALETTE.sky, PALETTE.green }

	-- 모래놀이터 (-2.9, +2.3), 4.6×3.2m
	do
		local id = "SandPit_1"
		local sand = Instance.new("Model")
		sand.Name = id
		sand.Parent = parent
		tagEquip(sand, id, "SandPit")
		local cx, cz = -2.9, 2.3
		makeBox(
			ctx,
			sand,
			"SandFill",
			Vector3.new(4.4, 0.14, 3.0),
			CFrame.new(cx, 0.07, cz),
			PALETTE.sand,
			Enum.Material.Sand,
			false,
			false,
			0,
			nil,
			ROLE_EPDM
		)
		for _, sz in { -1, 1 } do
			makeBox(
				ctx,
				sand,
				"SandEdgeLong",
				Vector3.new(4.8, 0.30, 0.20),
				CFrame.new(cx, 0.15, cz + sz * 1.6),
				PALETTE.timber,
				Enum.Material.Wood,
				true,
				false
			)
		end
		for _, sx in { -1, 1 } do
			makeBox(
				ctx,
				sand,
				"SandEdgeShort",
				Vector3.new(0.20, 0.30, 3.0),
				CFrame.new(cx + sx * 2.3, 0.15, cz),
				PALETTE.timber,
				Enum.Material.Wood,
				true,
				false
			)
			for _, sz in { -1, 1 } do
				makeBox(
					ctx,
					sand,
					"SandCornerSeat",
					Vector3.new(0.42, 0.44, 0.42),
					CFrame.new(cx + sx * 2.3, 0.22, cz + sz * 1.6),
					PALETTE.sky,
					Enum.Material.SmoothPlastic,
					true,
					false
				)
			end
		end
		makeVCyl(
			ctx,
			sand,
			"SandMound",
			0.70,
			0.24,
			Vector3.new(cx + 0.3, 0.2, cz - 0.1),
			PALETTE.sand,
			Enum.Material.Sand,
			false,
			false
		)
		-- 컬러 모래놀이 장난감 (양동이 2, 모래삽, 갈퀴, 미니 모래성 — 로고 없음)
		makeVCyl(
			ctx,
			sand,
			"SandBucketYellow",
			0.14,
			0.24,
			Vector3.new(cx - 0.85, 0.26, cz + 0.45),
			PALETTE.yellow,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			ROLE_PROP
		)
		makeVCyl(
			ctx,
			sand,
			"SandBucketCoral",
			0.13,
			0.22,
			Vector3.new(cx + 1.15, 0.25, cz - 0.55),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			ROLE_PROP
		)
		makeBox(
			ctx,
			sand,
			"SandSpadeHandle",
			Vector3.new(0.36, 0.04, 0.05),
			CFrame.new(cx - 0.48, 0.19, cz + 0.52) * CFrame.Angles(0, math.rad(28), math.rad(14)),
			PALETTE.sky,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		makeBox(
			ctx,
			sand,
			"SandSpadeBlade",
			Vector3.new(0.14, 0.03, 0.12),
			CFrame.new(cx - 0.30, 0.16, cz + 0.42) * CFrame.Angles(0, math.rad(28), 0),
			PALETTE.sky,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		makeBox(
			ctx,
			sand,
			"SandRakeHandle",
			Vector3.new(0.38, 0.04, 0.04),
			CFrame.new(cx + 0.88, 0.19, cz + 0.38) * CFrame.Angles(0, math.rad(-35), math.rad(-10)),
			PALETTE.green,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		makeBox(
			ctx,
			sand,
			"SandRakeHead",
			Vector3.new(0.05, 0.06, 0.18),
			CFrame.new(cx + 1.04, 0.17, cz + 0.49) * CFrame.Angles(0, math.rad(-35), 0),
			PALETTE.green,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		makeBox(
			ctx,
			sand,
			"SandCastleBase",
			Vector3.new(0.46, 0.22, 0.46),
			CFrame.new(cx + 0.3, 0.36, cz - 0.1),
			PALETTE.sand,
			Enum.Material.Sand,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		makeVCyl(
			ctx,
			sand,
			"SandCastleTurret",
			0.15,
			0.22,
			Vector3.new(cx + 0.3, 0.56, cz - 0.1),
			PALETTE.sand,
			Enum.Material.Sand,
			false,
			false,
			0,
			ROLE_PROP
		)
		makeTrigger(
			ctx,
			sand,
			NAMES.TRIGGER,
			Vector3.new(3.6, 0.7, 2.4),
			Vector3.new(cx, 0.35, cz),
			id,
			"SandPit",
			"모래놀이"
		)
	end

	-- 유아 미끄럼틀 (1.8, -1.3): 데크 1.1m + 계단 5단(남측) + 동쪽으로 흐르는 슬라이드 (ExitPad <= 5.6m)
	do
		local id = "ToddlerSlide_1"
		local m = Instance.new("Model")
		m.Name = id
		m.Parent = parent
		tagEquip(m, id, "ToddlerSlide")
		local dx, dz = 1.8, -1.3
		local deckH = 1.1
		makeBox(
			ctx,
			m,
			"ToddlerDeck",
			Vector3.new(1.0, 0.12, 1.0),
			CFrame.new(dx, deckH - 0.06, dz),
			PALETTE.timber,
			Enum.Material.WoodPlanks,
			true,
			true
		)
		for _, sx in { -0.44, 0.44 } do
			for _, sz in { -0.44, 0.44 } do
				makeBox(
					ctx,
					m,
					"ToddlerPost",
					Vector3.new(0.10, deckH + 2.18, 0.10),
					CFrame.new(dx + sx, (deckH + 2.18) * 0.5, dz + sz),
					PALETTE.frameTeal,
					Enum.Material.Metal,
					true,
					false
				)
			end
		end
		makeBox(
			ctx,
			m,
			"ToddlerRoof",
			Vector3.new(1.36, 0.10, 1.36),
			CFrame.new(dx, deckH + 2.18, dz),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			true
		)
		makeBox(
			ctx,
			m,
			"ToddlerRailN",
			Vector3.new(1.0, 0.07, 0.07),
			CFrame.new(dx, deckH + 0.62, dz - 0.46),
			PALETTE.yellow,
			Enum.Material.Metal,
			false,
			false
		)
		makeBox(
			ctx,
			m,
			"ToddlerRailW",
			Vector3.new(0.07, 0.07, 1.0),
			CFrame.new(dx - 0.46, deckH + 0.62, dz),
			PALETTE.yellow,
			Enum.Material.Metal,
			false,
			false
		)
		makeBox(
			ctx,
			m,
			"ToddlerGuardN",
			Vector3.new(1.0, 0.62, 0.07),
			CFrame.new(dx, deckH + 0.31, dz - 0.46),
			PALETTE.yellow,
			Enum.Material.SmoothPlastic,
			true,
			false,
			1
		)
		makeBox(
			ctx,
			m,
			"ToddlerGuardW",
			Vector3.new(0.07, 0.62, 1.0),
			CFrame.new(dx - 0.46, deckH + 0.31, dz),
			PALETTE.yellow,
			Enum.Material.SmoothPlastic,
			true,
			false,
			1
		)
		for i = 1, 5 do
			makeBox(
				ctx,
				m,
				string.format("ToddlerStep_%d", i),
				Vector3.new(0.80, 0.10, 0.28),
				CFrame.new(dx, 0.22 * i - 0.05, dz + 0.50 + (5 - i) * 0.26 + 0.14),
				PALETTE.sky,
				Enum.Material.SmoothPlastic,
				true,
				false
			)
		end
		local wps: { Vector3 } = {
			Vector3.new(dx + 0.55, deckH + 0.06, dz),
			Vector3.new(dx + 1.05, deckH - 0.08, dz),
			Vector3.new(dx + 1.55, deckH - 0.36, dz),
			Vector3.new(dx + 2.05, deckH - 0.68, dz),
			Vector3.new(dx + 2.55, deckH - 0.90, dz),
			Vector3.new(dx + 3.00, deckH - 1.02, dz),
		}
		for seg = 1, #wps - 1 do
			local a, b = wps[seg], wps[seg + 1]
			local mid = (a + b) * 0.5
			local len = (b - a).Magnitude + 0.06
			local cf = CFrame.lookAt(mid, b)
			makeBox(
				ctx,
				m,
				string.format("ToddlerChute_%d", seg),
				Vector3.new(0.62, 0.07, len),
				cf * CFrame.new(0, -0.035, 0),
				PALETTE.pink,
				Enum.Material.SmoothPlastic,
				false,
				false
			)
			for _, sx in { -1, 1 } do
				makeBox(
					ctx,
					m,
					string.format("ToddlerChuteSide_%d_%d", seg, sx),
					Vector3.new(0.06, 0.20, len),
					cf * CFrame.new(sx * 0.33, 0.05, 0),
					PALETTE.purple,
					Enum.Material.SmoothPlastic,
					false,
					false
				)
			end
		end
		makeWaypoints(ctx, m, wps)
		makeExitPad(ctx, m, Vector3.new(dx + 3.35, 0, dz), 1.2, PALETTE.padOrange)
		m:SetAttribute(ATTR.SLIDE_SPEED_MPS, 2.8)
		local trig = makeTrigger(
			ctx,
			m,
			NAMES.TRIGGER,
			Vector3.new(1.05, 1.10, 1.05),
			Vector3.new(dx + 0.25, deckH + 0.55, dz),
			id,
			"ToddlerSlide",
			"미끄럼틀 타기"
		)
		trig.CanTouch = true
		trig:SetAttribute("TouchStart", true)
		trig:SetAttribute(ATTR.SLIDE_SPEED_MPS, 2.8)
		local touchPad = makeBox(
			ctx,
			m,
			NAMES.TOUCH_PAD,
			Vector3.new(0.75, 1.15, 0.95),
			CFrame.new(dx + 0.56, deckH + 0.58, dz),
			PALETTE.pink,
			Enum.Material.SmoothPlastic,
			false,
			false,
			1
		)
		touchPad.CanTouch = true
		tagEquip(touchPad, id, "ToddlerSlide")
		touchPad:SetAttribute(ATTR.SLIDE_SPEED_MPS, 2.8)
	end

	-- 유아 바구니 그네 (-3.1, -3.3): 고정 프레임은 별도 Model, 진자 본체만 ToddlerSwing_1 로 PivotTo
	do
		local id = "ToddlerSwing_1"
		local frameM = Instance.new("Model")
		frameM.Name = "ToddlerSwingFrame"
		frameM.Parent = parent
		local cx, cz = -3.1, -3.3
		local barY = 2.10
		local rope = 1.35
		for _, sx in { -0.7, 0.7 } do
			for _, sz in { -1, 1 } do
				makeBeam(
					ctx,
					frameM,
					"ToddlerSwingLeg",
					Vector3.new(cx + sx, 0, cz + sz * 0.8),
					Vector3.new(cx + sx, barY, cz),
					0.09,
					0.09,
					PALETTE.frameTeal,
					Enum.Material.Metal,
					true,
					false
				)
			end
		end
		makeBox(
			ctx,
			frameM,
			"ToddlerSwingBar",
			Vector3.new(1.7, 0.10, 0.10),
			CFrame.new(cx, barY, cz),
			PALETTE.yellow,
			Enum.Material.Metal,
			true,
			false
		)

		local m = Instance.new("Model")
		m.Name = id
		m.Parent = parent
		for _, sx in { -0.16, 0.16 } do
			makeBox(
				ctx,
				m,
				"ToddlerRope",
				Vector3.new(0.03, rope, 0.03),
				CFrame.new(cx + sx, barY - rope * 0.5, cz),
				PALETTE.steel,
				Enum.Material.Metal,
				false,
				false
			)
		end
		local seatY = barY - rope
		makeBox(
			ctx,
			m,
			"ToddlerBucket",
			Vector3.new(0.44, 0.07, 0.40),
			CFrame.new(cx, seatY, cz),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		makeBox(
			ctx,
			m,
			"ToddlerBucketBack",
			Vector3.new(0.44, 0.30, 0.06),
			CFrame.new(cx, seatY + 0.16, cz - 0.20),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		for _, sx in { -1, 1 } do
			makeBox(
				ctx,
				m,
				"ToddlerBucketSide",
				Vector3.new(0.06, 0.24, 0.40),
				CFrame.new(cx + sx * 0.22, seatY + 0.13, cz),
				PALETTE.coral,
				Enum.Material.SmoothPlastic,
				false,
				false
			)
		end
		local seat = makeSeat(
			ctx,
			m,
			1,
			Vector3.new(0.38, 0.08, 0.34),
			Vector3.new(cx, seatY + 0.07, cz),
			Vector3.new(0, 0, 1),
			PALETTE.cream,
			1
		)
		seat.Name = NAMES.SWING_SEAT_PREFIX .. "1"
		local pivotLocal = Vector3.new(cx, barY, cz)
		m.WorldPivot = toStudsCF(ctx.zoneCF * CFrame.new(pivotLocal))
		tagEquip(m, id, "ToddlerSwing")
		tagPivot(ctx, m, pivotLocal, Vector3.new(1, 0, 0), 35, 1, rope)
		local trig = makeTrigger(
			ctx,
			m,
			NAMES.TRIGGER,
			Vector3.new(0.8, 0.8, 0.7),
			Vector3.new(cx, seatY + 0.30, cz),
			id,
			"ToddlerSwing",
			"타기"
		)
		tagPivot(ctx, trig, pivotLocal, Vector3.new(1, 0, 0), 35, 1, rope)
	end

	-- 유아 스프링 기구 + 놀이집·활동벽
	buildSpringRider(ctx, parent, "ToddlerSpring_1", 0.2, -3.2, "pony", 0.8)

	do
		local house = Instance.new("Model")
		house.Name = "ToddlerPlayhouse"
		house.Parent = parent
		local hx, hz = 3.6, 3.0
		makeBox(
			ctx,
			house,
			"HouseBody",
			Vector3.new(1.8, 1.2, 1.4),
			CFrame.new(hx, 0.6, hz),
			PALETTE.cream,
			Enum.Material.SmoothPlastic,
			true,
			true,
			0,
			nil,
			ROLE_PROP
		)
		makeBox(
			ctx,
			house,
			"HouseDoor",
			Vector3.new(0.5, 0.8, 0.04),
			CFrame.new(hx - 0.3, 0.42, hz - 0.72),
			PALETTE.sky,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		makeBox(
			ctx,
			house,
			"HouseWindow",
			Vector3.new(0.4, 0.34, 0.04),
			CFrame.new(hx + 0.45, 0.72, hz - 0.72),
			PALETTE.yellow,
			Enum.Material.SmoothPlastic,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
		local roof = makeBox(
			ctx,
			house,
			"HouseRoof",
			Vector3.new(2.1, 0.12, 1.0),
			CFrame.new(hx, 1.32, hz - 0.36) * CFrame.Angles(math.rad(-28), 0, 0),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			true,
			0,
			nil,
			ROLE_PROP
		)
		roof:SetAttribute("Decor", true)
		makeBox(
			ctx,
			house,
			"HouseRoofBack",
			Vector3.new(2.1, 0.12, 1.0),
			CFrame.new(hx, 1.32, hz + 0.36) * CFrame.Angles(math.rad(28), 0, 0),
			PALETTE.coral,
			Enum.Material.SmoothPlastic,
			false,
			true,
			0,
			nil,
			ROLE_PROP
		)
	end
	do
		-- 활동벽 (낮은 3패널 + 컬러 패널)
		local wall = Instance.new("Model")
		wall.Name = "ToddlerActivityWall"
		wall.Parent = parent
		for i = 1, 3 do
			makeBox(
				ctx,
				wall,
				string.format("ActivityPanel_%d", i),
				Vector3.new(0.9, 0.9, 0.12),
				CFrame.new(1.0 + i * 0.96, 0.45, 4.7),
				curbColors[i],
				Enum.Material.SmoothPlastic,
				true,
				false,
				0,
				nil,
				ROLE_PROP
			)
		end
		makeBox(
			ctx,
			wall,
			"ActivityTopRail",
			Vector3.new(2.9, 0.07, 0.07),
			CFrame.new(2.92, 0.94, 4.7),
			PALETTE.steel,
			Enum.Material.Metal,
			false,
			false,
			0,
			nil,
			ROLE_PROP
		)
	end
end

-- Commit 2 전체 구축
function RideBuilders.build(
	parent: Instance,
	layout: PlaygroundTypes.ParkZoneLayout
): PlaygroundTypes.EquipBuildResult
	local ids: { string } = {}
	local total = 0

	-- 터널 언덕
	do
		local c = zoneContext(layout.tunnelHillZone)
		table.insert(ids, buildTunnelHill(c, parent))
		total += c.parts
	end
	-- 시소 2
	do
		local c = zoneContext(layout.seesawZone)
		buildSeesaw(c, parent, "Seesaw_1", -1.3, PALETTE.coral)
		buildSeesaw(c, parent, "Seesaw_2", 1.3, PALETTE.sky)
		table.insert(ids, "Seesaw_1")
		table.insert(ids, "Seesaw_2")
		total += c.parts
	end
	-- 회전무대
	do
		local c = zoneContext(layout.merryGoRoundZone)
		table.insert(ids, buildMerryGoRound(c, parent))
		total += c.parts
	end
	-- 짚라인
	do
		local c = zoneContext(layout.zipLineZone)
		table.insert(ids, buildZipLine(c, parent))
		total += c.parts
	end
	-- 활동 구역: 트램펄린 2 + 평균대/징검다리 + 스프링 2
	do
		local c = zoneContext(layout.activeZone)
		buildTrampoline(c, parent, "Trampoline_1", -3.4, -0.9)
		buildTrampoline(c, parent, "Trampoline_2", -1.0, -0.9)
		table.insert(ids, "Trampoline_1")
		table.insert(ids, "Trampoline_2")
		buildBalanceBeam(c, parent)
		table.insert(ids, "BalanceBeam_1")
		buildSpringRider(c, parent, "SpringRider_1", 3.7, -1.2, "whale", 1.0)
		buildSpringRider(c, parent, "SpringRider_2", 3.7, 0.5, "pony", 1.0)
		table.insert(ids, "SpringRider_1")
		table.insert(ids, "SpringRider_2")
		total += c.parts
	end
	-- 유아존
	do
		local c = zoneContext(layout.toddlerZone)
		buildToddlerZone(c, parent)
		table.insert(ids, "SandPit_1")
		table.insert(ids, "ToddlerSlide_1")
		table.insert(ids, "ToddlerSwing_1")
		table.insert(ids, "ToddlerSpring_1")
		total += c.parts
	end

	return { parts = total, equipmentIds = ids }
end

return RideBuilders
