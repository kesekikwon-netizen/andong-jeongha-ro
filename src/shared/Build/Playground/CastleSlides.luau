--!strict
-- CastleSlides: 정하동 어린이공원 대형 3탑 한국형 조합놀이대(정하 놀이성, 최고 높이 9.5m) +
-- 장거리 S커브 원통 미끄럼틀(4.6m 출발) + 2인 광폭 물결 미끄럼틀(2.4m 출발).
-- - 모든 좌표는 ParkParcel.getZoneLayout().castleZone(17.4×15.4m) 내부에 엄격 수납(필지 여유 >= 5.0m).
-- - 반복 성가퀴 난간·지붕·첨탑은 UnionAsync 로 용접해 웅장한 크기와 디테일을 유지하면서 파트 수를 절감한다.
-- - 계단(단차 0.24m, 폭 1.40m)·흔들다리(31° 완만 경사, 투명 보조판)·로프네트(TrussPart)·암벽(TrussPart)으로
--   캐릭터가 걸림 없이 최상부 데크(4.6m)까지 자연스럽게 오르내린다.
-- - 원통 미끄럼틀(CastleTubeSlide)·물결 미끄럼틀(CastleWaveSlide)은 [E] ProximityPrompt 와
--   미끄럼 입구 자동 진입 TouchPad 를 모두 지원한다.

local Config = require(script.Parent.Parent.Parent.Config)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)

local CastleSlides = {}

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local NAMES = PlaygroundTypes.CHILD_NAMES
local ROLE_EQUIP = PlaygroundTypes.ROLES.EQUIP
local ROLE_EPDM = PlaygroundTypes.ROLES.EPDM

local PALETTE = {
	timber = Color3.fromRGB(194, 134, 76),
	timberDark = Color3.fromRGB(142, 92, 48),
	deck = Color3.fromRGB(214, 178, 128),
	steelTeal = Color3.fromRGB(36, 136, 148),
	steelBlue = Color3.fromRGB(48, 118, 194),
	roofCoral = Color3.fromRGB(224, 92, 62),
	roofSky = Color3.fromRGB(54, 148, 206),
	roofYellow = Color3.fromRGB(244, 194, 56),
	railCream = Color3.fromRGB(242, 236, 222),
	castleStone = Color3.fromRGB(232, 224, 204),
	shieldGold = Color3.fromRGB(242, 188, 52),
	rope = Color3.fromRGB(234, 198, 96),
	tubeCoral = Color3.fromRGB(232, 102, 58),
	tubeYellow = Color3.fromRGB(244, 196, 54),
	tubeGlass = Color3.fromRGB(116, 196, 232),
	waveYellow = Color3.fromRGB(246, 192, 46),
	waveRail = Color3.fromRGB(224, 86, 58),
	flange = Color3.fromRGB(236, 238, 240),
	padBlue = Color3.fromRGB(66, 152, 212),
	padOrange = Color3.fromRGB(236, 136, 62),
	climbWall = Color3.fromRGB(216, 208, 190),
	gripColors = {
		Color3.fromRGB(226, 76, 62),
		Color3.fromRGB(242, 192, 48),
		Color3.fromRGB(52, 144, 206),
		Color3.fromRGB(68, 168, 96),
	},
}

type BuildCtx = {
	zoneCF: CFrame, -- 미터 단위 zone 중심(surfaceY) + rotationY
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
	role: string?,
	shape: Enum.PartType?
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
	local delta = p1 - p0
	local len = delta.Magnitude
	if len < 0.02 then
		return nil
	end
	local mid = (p0 + p1) * 0.5
	local localCF = CFrame.lookAt(mid, p1)
	return makeBox(
		ctx,
		parent,
		name,
		Vector3.new(wM, hM, len),
		localCF,
		color,
		material,
		canCollide,
		castShadow
	)
end

local function tagEquipment(
	inst: Instance,
	equipId: string,
	equipKind: PlaygroundTypes.EquipKind,
	speedMps: number?
)
	inst:SetAttribute(ATTR.EQUIP_ID, equipId)
	inst:SetAttribute(ATTR.EQUIP_KIND, equipKind)
	inst:SetAttribute(ATTR.EQUIP_LABEL, PlaygroundTypes.EQUIP_LABELS[equipKind])
	inst:SetAttribute(ATTR.INTERACTION_KIND, PlaygroundTypes.INTERACTION_KIND)
	inst:SetAttribute(ATTR.PLAYGROUND_ID, PlaygroundTypes.PLAYGROUND_ID)
	if speedMps then
		inst:SetAttribute(ATTR.SLIDE_SPEED_MPS, speedMps)
	end
end

-- 성가퀴 장식 안전 난간 1면 (가로 레일 + 살대 + 성벽 톱니 → 단일 UnionOperation 용접, CollisionFidelity.Box 로 추락 방지)
local function buildRailingSide(
	ctx: BuildCtx,
	parent: Instance,
	cx: number,
	cz: number,
	deckY: number,
	lengthM: number,
	alongZ: boolean,
	accentColor: Color3,
	crenellated: boolean?
)
	local railH = 1.06
	local midY = deckY + railH * 0.5
	local sizeTop = if alongZ
		then Vector3.new(0.09, 0.08, lengthM)
		else Vector3.new(lengthM, 0.08, 0.09)
	local sizeMid = if alongZ
		then Vector3.new(0.07, 0.06, lengthM)
		else Vector3.new(lengthM, 0.06, 0.07)

	local pieces: { BasePart } = {
		makeRawLocal(
			ctx,
			parent,
			sizeTop,
			CFrame.new(cx, deckY + railH, cz),
			accentColor,
			Enum.Material.SmoothPlastic,
			nil
		),
		makeRawLocal(
			ctx,
			parent,
			sizeMid,
			CFrame.new(cx, deckY + 0.44, cz),
			accentColor,
			Enum.Material.SmoothPlastic,
			nil
		),
	}
	local pickets = math.max(2, math.floor(lengthM / 0.52))
	for i = 1, pickets do
		local frac = -0.5 + (i - 0.5) / pickets
		local px = if alongZ then cx else cx + frac * (lengthM - 0.22)
		local pz = if alongZ then cz + frac * (lengthM - 0.22) else cz
		table.insert(
			pieces,
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(0.06, railH - 0.06, 0.06),
				CFrame.new(px, midY, pz),
				accentColor,
				Enum.Material.SmoothPlastic,
				nil
			)
		)
	end
	if crenellated == true and lengthM >= 1.4 then
		local merlons = math.max(3, math.floor(lengthM / 0.65))
		for mi = 1, merlons do
			local frac = -0.5 + (mi - 0.5) / merlons
			local mx = if alongZ then cx else cx + frac * (lengthM - 0.34)
			local mz = if alongZ then cz + frac * (lengthM - 0.34) else cz
			local mSize = if alongZ
				then Vector3.new(0.11, 0.24, 0.32)
				else Vector3.new(0.32, 0.24, 0.11)
			table.insert(
				pieces,
				makeRawLocal(
					ctx,
					parent,
					mSize,
					CFrame.new(mx, deckY + railH + 0.14, mz),
					accentColor,
					Enum.Material.SmoothPlastic,
					nil
				)
			)
		end
	end
	weldLocalPieces(
		ctx,
		pieces,
		parent,
		"CastleBattlementRail",
		accentColor,
		Enum.Material.SmoothPlastic,
		true,
		false
	)
end

-- 웅장한 성 첨탑 지붕 (처마 성가퀴 + 4면 피라미드 첨탑 지붕 용접 + 깃대/배너)
local function buildCastleRoof(
	ctx: BuildCtx,
	parent: Instance,
	cx: number,
	cz: number,
	baseY: number,
	spanX: number,
	spanZ: number,
	rise: number,
	roofColor: Color3,
	trimColor: Color3
)
	local overhang = 0.30
	local rx = spanX + overhang * 2
	local rz = spanZ + overhang * 2

	-- 1) 처마 성가퀴 테두리 링 (1개 용접 파트)
	local trimPieces: { BasePart } = {
		makeRawLocal(
			ctx,
			parent,
			Vector3.new(rx + 0.08, 0.18, rz + 0.08),
			CFrame.new(cx, baseY, cz),
			trimColor,
			Enum.Material.SmoothPlastic,
			nil
		),
	}
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			table.insert(
				trimPieces,
				makeRawLocal(
					ctx,
					parent,
					Vector3.new(0.34, 0.42, 0.34),
					CFrame.new(cx + sx * (rx * 0.46), baseY + 0.22, cz + sz * (rz * 0.46)),
					trimColor,
					Enum.Material.SmoothPlastic,
					nil
				)
			)
		end
	end
	weldLocalPieces(
		ctx,
		trimPieces,
		parent,
		"CastleRoofParapet",
		trimColor,
		Enum.Material.SmoothPlastic,
		false,
		true
	)

	-- 2) 다단 피라미드 첨탑 지붕 (4단 경사 + 첨탑 끝 → 단일 UnionOperation)
	local roofPieces: { BasePart } = {}
	local tiers = 5
	for ti = 1, tiers do
		local t0 = (ti - 1) / tiers
		local shrink = 1 - t0 * 0.82
		local th = rise / tiers + 0.04
		local ty = baseY + 0.10 + (ti - 0.5) * (rise / tiers)
		table.insert(
			roofPieces,
			makeRawLocal(
				ctx,
				parent,
				Vector3.new(rx * shrink, th, rz * shrink),
				CFrame.new(cx, ty, cz),
				roofColor,
				Enum.Material.SmoothPlastic,
				nil
			)
		)
	end
	weldLocalPieces(
		ctx,
		roofPieces,
		parent,
		"CastleSpireRoof",
		roofColor,
		Enum.Material.SmoothPlastic,
		false,
		true
	)

	-- 3) 꼭대기 깃대 + 황금 삼각 배너 (로고 없음)
	makeBox(
		ctx,
		parent,
		"TurretFlagPole",
		Vector3.new(0.07, 1.05, 0.07),
		CFrame.new(cx, baseY + rise + 0.58, cz),
		PALETTE.flange,
		Enum.Material.Metal,
		false,
		false
	)
	makeBox(
		ctx,
		parent,
		"TurretFlag",
		Vector3.new(0.68, 0.32, 0.04),
		CFrame.new(cx + 0.36, baseY + rise + 0.90, cz),
		PALETTE.shieldGold,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
end

-- 주 타워 1동 (4개 굵은 성 기둥 + 데크 + 아치 창문 장식/방패 문장 + 첨탑 지붕)
local function buildTowerCore(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	cx: number,
	cz: number,
	w: number,
	d: number,
	deckY: number,
	postTopY: number,
	postColor: Color3,
	roofColor: Color3?,
	trimColor: Color3?,
	roofRise: number?
)
	local folder = Instance.new("Model")
	folder.Name = name
	folder.Parent = parent

	local hw = w * 0.5 - 0.12
	local hd = d * 0.5 - 0.12
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			makeBox(
				ctx,
				folder,
				"TowerPost",
				Vector3.new(0.22, postTopY, 0.22),
				CFrame.new(cx + sx * hw, postTopY * 0.5, cz + sz * hd),
				postColor,
				Enum.Material.Wood,
				true,
				true
			)
		end
	end
	-- 데크 바닥 (충돌 가능, 걷기 안정)
	makeBox(
		ctx,
		folder,
		"TowerDeck",
		Vector3.new(w, 0.18, d),
		CFrame.new(cx, deckY - 0.09, cz),
		PALETTE.deck,
		Enum.Material.WoodPlanks,
		true,
		true
	)
	-- 성벽 느낌의 하부 장식 띠 보
	makeBox(
		ctx,
		folder,
		"DeckApron",
		Vector3.new(w + 0.12, 0.20, d + 0.12),
		CFrame.new(cx, deckY - 0.24, cz),
		PALETTE.timberDark,
		Enum.Material.Wood,
		false,
		false
	)
	if roofColor and trimColor then
		buildCastleRoof(ctx, folder, cx, cz, postTopY, w, d, roofRise or 1.45, roofColor, trimColor)
	end
	return folder
end

-- 미끄럼틀 공용 Waypoints 호스트 + Trigger([E]) + 입구 TouchPad(자동 활강) + ExitPad
local function buildSlideRuntimeParts(
	ctx: BuildCtx,
	slideModel: Model,
	equipId: string,
	equipKind: PlaygroundTypes.EquipKind,
	speedMps: number,
	waypoints: { Vector3 },
	triggerPos: Vector3,
	touchPadPos: Vector3,
	exitPos: Vector3,
	padColor: Color3
)
	tagEquipment(slideModel, equipId, equipKind, speedMps)

	-- 1) 진입 Trigger + ProximityPrompt
	local trigger = makeBox(
		ctx,
		slideModel,
		NAMES.TRIGGER,
		Vector3.new(1.50, 1.25, 1.15),
		CFrame.new(triggerPos),
		padColor,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	tagEquipment(trigger, equipId, equipKind, speedMps)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlayPrompt"
	prompt.ObjectText = PlaygroundTypes.EQUIP_LABELS[equipKind]
	prompt.ActionText = "타기"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = trigger

	-- 2) 미끄럼 입구 자동 진입 TouchPad (걸어 들어가기만 해도 바로 활강!)
	local touchPad = makeBox(
		ctx,
		slideModel,
		NAMES.TOUCH_PAD,
		Vector3.new(1.15, 1.20, 0.72),
		CFrame.new(touchPadPos),
		padColor,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	touchPad.CanTouch = true
	tagEquipment(touchPad, equipId, equipKind, speedMps)

	-- 3) Waypoints 호스트 파트 + WP_01..WP_N Attachment
	local wpHost = makeBox(
		ctx,
		slideModel,
		NAMES.WAYPOINTS_HOST,
		Vector3.new(0.2, 0.2, 0.2),
		CFrame.new(waypoints[1]),
		PALETTE.flange,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	for i, pt in waypoints do
		local nextPt = waypoints[math.min(i + 1, #waypoints)]
		local prevPt = waypoints[math.max(i - 1, 1)]
		local lookDir = nextPt - prevPt
		if lookDir.Magnitude < 0.01 then
			lookDir = Vector3.new(0, 0, 1)
		end
		local wpWorldCF = toStudsCF(ctx.zoneCF * CFrame.lookAt(pt, pt + lookDir.Unit))
		local att = Instance.new("Attachment")
		att.Name = string.format("%s%02d", NAMES.WAYPOINT_PREFIX, i)
		att.Parent = wpHost
		att.WorldCFrame = wpWorldCF
	end

	-- 4) 착지 EPDM 쿠션 패드 (ExitPad)
	local exitPad = makeBox(
		ctx,
		slideModel,
		NAMES.EXIT_PAD,
		Vector3.new(2.05, 0.04, 2.05),
		CFrame.new(exitPos.X, 0.02, exitPos.Z),
		padColor,
		Enum.Material.SmoothPlastic,
		true,
		false,
		0,
		ROLE_EPDM
	)
	tagEquipment(exitPad, equipId, equipKind, speedMps)
end

-- 대형 S커브 원통 미끄럼틀 (CastleTubeSlide, 4.6m 주성 타워 출발)
local function buildTubeSlide(ctx: BuildCtx, parent: Instance): string
	local equipId = "CastleTubeSlide"
	local slideModel = Instance.new("Model")
	slideModel.Name = equipId
	slideModel.Parent = parent

	-- HighTower 남측 출구(+3.6, 4.6, -0.55) → 대형 S커브 → 남서 착지(+1.90, 0.20, +6.12)
	local waypoints: { Vector3 } = {
		Vector3.new(3.60, 4.62, -0.55),
		Vector3.new(4.30, 4.24, 0.35),
		Vector3.new(5.35, 3.74, 1.20),
		Vector3.new(6.35, 3.15, 2.05),
		Vector3.new(6.95, 2.52, 3.00),
		Vector3.new(6.95, 1.90, 3.95),
		Vector3.new(6.30, 1.32, 4.80),
		Vector3.new(5.25, 0.85, 5.45),
		Vector3.new(4.10, 0.50, 5.82),
		Vector3.new(3.00, 0.30, 6.02),
		Vector3.new(1.90, 0.20, 6.12),
	}

	-- 진입구 컬러 후드 아치 (중앙 입구 100% 개방)
	local hoodPieces: { BasePart } = {
		makeRawLocal(
			ctx,
			slideModel,
			Vector3.new(1.56, 0.22, 0.26),
			CFrame.new(3.60, 5.92, -0.64),
			PALETTE.tubeCoral,
			Enum.Material.SmoothPlastic,
			nil
		),
		makeRawLocal(
			ctx,
			slideModel,
			Vector3.new(0.16, 1.38, 0.24),
			CFrame.new(3.60 - 0.70, 5.28, -0.64),
			PALETTE.tubeCoral,
			Enum.Material.SmoothPlastic,
			nil
		),
		makeRawLocal(
			ctx,
			slideModel,
			Vector3.new(0.16, 1.38, 0.24),
			CFrame.new(3.60 + 0.70, 5.28, -0.64),
			PALETTE.tubeCoral,
			Enum.Material.SmoothPlastic,
			nil
		),
	}
	weldLocalPieces(
		ctx,
		hoodPieces,
		slideModel,
		"TubeEntryHood",
		PALETTE.tubeCoral,
		Enum.Material.SmoothPlastic,
		false,
		true
	)

	-- 6각 원통 튜브 세그먼트 (불투명 5면은 세그먼트당 1유니온으로 용접 + 상단 반투명 하늘색 채광창 1개)
	local tubeR = 0.58
	local panelW = 0.60
	local panelT = 0.065
	for seg = 1, #waypoints - 1 do
		local a = waypoints[seg] + Vector3.new(0, 0.36, 0)
		local b = waypoints[seg + 1] + Vector3.new(0, 0.36, 0)
		local mid = (a + b) * 0.5
		local len = (b - a).Magnitude + 0.16
		local segCF = CFrame.lookAt(mid, b)
		local bodyCol = if seg % 2 == 1 then PALETTE.tubeCoral else PALETTE.tubeYellow

		local shellPieces: { BasePart } = {}
		for faceIdx = 1, 5 do
			local ang = math.rad(faceIdx * 60)
			local localOff = CFrame.Angles(0, 0, ang) * CFrame.new(0, tubeR, 0)
			table.insert(
				shellPieces,
				makeRawLocal(
					ctx,
					slideModel,
					Vector3.new(panelW, panelT, len),
					segCF * localOff,
					bodyCol,
					Enum.Material.SmoothPlastic,
					nil
				)
			)
		end
		weldLocalPieces(
			ctx,
			shellPieces,
			slideModel,
			string.format("TubeShell_%d", seg),
			bodyCol,
			Enum.Material.SmoothPlastic,
			false,
			seg % 2 == 1
		)
		-- 상단 채광창
		makeBox(
			ctx,
			slideModel,
			string.format("TubeSkylight_%d", seg),
			Vector3.new(panelW, panelT, len),
			segCF * CFrame.new(0, tubeR, 0),
			PALETTE.tubeGlass,
			Enum.Material.Glass,
			false,
			false,
			0.42
		)

		if seg % 2 == 0 and seg < #waypoints - 1 then
			local supportH = math.max(0.3, b.Y - tubeR)
			makeBox(
				ctx,
				slideModel,
				string.format("TubeSupport_%d", seg),
				Vector3.new(0.16, supportH, 0.16),
				CFrame.new(b.X, supportH * 0.5, b.Z),
				PALETTE.steelTeal,
				Enum.Material.Metal,
				true,
				false
			)
		end
	end

	buildSlideRuntimeParts(
		ctx,
		slideModel,
		equipId,
		"TubeSlide",
		6.0,
		waypoints,
		Vector3.new(3.60, 5.15, -0.95),
		Vector3.new(3.60, 5.15, -0.42),
		Vector3.new(1.90, 0.02, 6.12),
		PALETTE.padBlue
	)
	return equipId
end

-- 광폭 2인 개방형 물결 미끄럼틀 (CastleWaveSlide, MidTower 2.4m 출발)
local function buildWaveSlide(ctx: BuildCtx, parent: Instance): string
	local equipId = "CastleWaveSlide"
	local slideModel = Instance.new("Model")
	slideModel.Name = equipId
	slideModel.Parent = parent

	-- MidTower 남측 출구(-4.8, 2.4, -0.60) → 2단 물결 곡선 → 남쪽 착지(-4.8, 0.18, +5.25)
	local waypoints: { Vector3 } = {
		Vector3.new(-4.80, 2.42, -0.60),
		Vector3.new(-4.80, 2.00, 0.25),
		Vector3.new(-4.80, 1.70, 1.10),
		Vector3.new(-4.80, 1.20, 1.95),
		Vector3.new(-4.80, 0.94, 2.80),
		Vector3.new(-4.80, 0.52, 3.65),
		Vector3.new(-4.80, 0.28, 4.45),
		Vector3.new(-4.80, 0.18, 5.25),
	}

	makeBox(
		ctx,
		slideModel,
		"WaveSafetyBar",
		Vector3.new(1.38, 0.08, 0.08),
		CFrame.new(-4.80, 3.30, -0.72),
		PALETTE.waveRail,
		Enum.Material.Metal,
		false,
		false
	)

	local chuteW = 1.16
	for seg = 1, #waypoints - 1 do
		local a = waypoints[seg]
		local b = waypoints[seg + 1]
		local mid = (a + b) * 0.5
		local len = (b - a).Magnitude + 0.08
		local segCF = CFrame.lookAt(mid, b)

		makeBox(
			ctx,
			slideModel,
			string.format("WaveDeck_%d", seg),
			Vector3.new(chuteW, 0.08, len),
			segCF * CFrame.new(0, -0.04, 0),
			PALETTE.waveYellow,
			Enum.Material.SmoothPlastic,
			false,
			true
		)
		for _, sx in { -1, 1 } do
			makeBox(
				ctx,
				slideModel,
				string.format("WaveSide_%d_%d", seg, sx),
				Vector3.new(0.09, 0.36, len),
				segCF * CFrame.new(sx * (chuteW * 0.5 + 0.02), 0.14, 0),
				PALETTE.waveRail,
				Enum.Material.SmoothPlastic,
				false,
				false
			)
		end

		if seg == 3 or seg == 5 then
			local legH = math.max(0.25, b.Y - 0.06)
			for _, sx in { -1, 1 } do
				makeBox(
					ctx,
					slideModel,
					string.format("WaveLeg_%d_%d", seg, sx),
					Vector3.new(0.11, legH, 0.11),
					CFrame.new(b.X + sx * 0.50, legH * 0.5, b.Z),
					PALETTE.steelBlue,
					Enum.Material.Metal,
					true,
					false
				)
			end
		end
	end

	buildSlideRuntimeParts(
		ctx,
		slideModel,
		equipId,
		"WaveSlide",
		5.0,
		waypoints,
		Vector3.new(-4.80, 2.95, -0.92),
		Vector3.new(-4.80, 2.95, -0.45),
		Vector3.new(-4.80, 0.02, 5.25),
		PALETTE.padOrange
	)
	return equipId
end

-- 광폭 보행 계단 1구간 (단차 0.24m, 폭 1.40m, 머리 위 100% 개방)
local function buildStairFlight(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	startPos: Vector3,
	endPos: Vector3,
	widthM: number,
	steps: number,
	stepColor: Color3,
	railColor: Color3
)
	local folder = Instance.new("Model")
	folder.Name = name
	folder.Parent = parent

	local delta = endPos - startPos
	local horiz = Vector3.new(delta.X, 0, delta.Z)
	local hLen = math.max(0.4, horiz.Magnitude)
	local dir = horiz.Unit
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local stepTread = math.max(0.32, (hLen / steps) + 0.06)
	local stepRise = delta.Y / steps

	for i = 1, steps do
		local frac = (i - 0.5) / steps
		local sy = startPos.Y + stepRise * i - 0.05
		local pt = Vector3.new(startPos.X, 0, startPos.Z) + dir * (hLen * frac)
		local cf = CFrame.lookAt(Vector3.new(pt.X, sy, pt.Z), Vector3.new(pt.X, sy, pt.Z) + dir)
		makeBox(
			ctx,
			folder,
			string.format("Step_%d", i),
			Vector3.new(widthM, 0.10, stepTread),
			cf,
			stepColor,
			Enum.Material.SmoothPlastic,
			true,
			false
		)
	end

	for _, side in { -1, 1 } do
		local off = right * (side * (widthM * 0.5 + 0.06))
		local railPieces: { BasePart } = {}
		for _, t in { 0.12, 0.50, 0.88 } do
			local base = startPos:Lerp(endPos, t) + off
			table.insert(
				railPieces,
				makeRawLocal(
					ctx,
					folder,
					Vector3.new(0.06, 0.88, 0.06),
					CFrame.new(base.X, base.Y + 0.44, base.Z),
					railColor,
					Enum.Material.Metal,
					nil
				)
			)
		end
		local p0 = startPos + off + Vector3.new(0, 0.84, 0)
		local p1 = endPos + off + Vector3.new(0, 0.84, 0)
		local rLen = (p1 - p0).Magnitude
		table.insert(
			railPieces,
			makeRawLocal(
				ctx,
				folder,
				Vector3.new(0.065, 0.065, rLen),
				CFrame.lookAt((p0 + p1) * 0.5, p1),
				railColor,
				Enum.Material.Metal,
				nil
			)
		)
		weldLocalPieces(
			ctx,
			railPieces,
			folder,
			"StairHandrail",
			railColor,
			Enum.Material.Metal,
			true,
			false
		)
	end
end

-- 광폭 흔들다리 (31° 완만 경사, 투명 보조 보행판으로 100% 매끄러운 이동)
local function buildRopeBridgeSpan(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	p0: Vector3,
	p1: Vector3,
	widthM: number,
	planks: number
)
	local bridge = Instance.new("Model")
	bridge.Name = name
	bridge.Parent = parent

	local delta = p1 - p0
	local horiz = Vector3.new(delta.X, 0, delta.Z)
	local dir = if horiz.Magnitude > 0.01 then horiz.Unit else Vector3.new(1, 0, 0)
	local sideVec = Vector3.new(-dir.Z, 0, dir.X)

	makeBeam(
		ctx,
		bridge,
		"BridgeWalkRamp",
		p0 + Vector3.new(0, -0.06, 0),
		p1 + Vector3.new(0, -0.06, 0),
		widthM,
		0.12,
		PALETTE.deck,
		Enum.Material.WoodPlanks,
		true,
		false
	)

	for i = 1, planks do
		local t = (i - 0.5) / planks
		local pt = p0:Lerp(p1, t) + Vector3.new(0, -0.015, 0)
		local cf = CFrame.lookAt(pt, pt + dir)
		makeBox(
			ctx,
			bridge,
			string.format("BridgePlank_%d", i),
			Vector3.new(widthM, 0.06, 0.26),
			cf,
			if i % 2 == 0 then PALETTE.timber else PALETTE.deck,
			Enum.Material.WoodPlanks,
			false,
			false
		)
	end

	for _, sz in { -1, 1 } do
		local off = sideVec * (sz * (widthM * 0.5 + 0.05))
		local ropePieces: { BasePart } = {}
		local top0 = p0 + off + Vector3.new(0, 0.98, 0)
		local top1 = p1 + off + Vector3.new(0, 0.98, 0)
		local mid0 = p0 + off + Vector3.new(0, 0.50, 0)
		local mid1 = p1 + off + Vector3.new(0, 0.50, 0)
		table.insert(
			ropePieces,
			makeRawLocal(
				ctx,
				bridge,
				Vector3.new(0.06, 0.06, (top1 - top0).Magnitude),
				CFrame.lookAt((top0 + top1) * 0.5, top1),
				PALETTE.rope,
				Enum.Material.Fabric,
				nil
			)
		)
		table.insert(
			ropePieces,
			makeRawLocal(
				ctx,
				bridge,
				Vector3.new(0.05, 0.05, (mid1 - mid0).Magnitude),
				CFrame.lookAt((mid0 + mid1) * 0.5, mid1),
				PALETTE.rope,
				Enum.Material.Fabric,
				nil
			)
		)
		for i = 1, 4 do
			local t = i / 5
			local pt = p0:Lerp(p1, t) + off
			table.insert(
				ropePieces,
				makeRawLocal(
					ctx,
					bridge,
					Vector3.new(0.04, 0.98, 0.04),
					CFrame.new(pt + Vector3.new(0, 0.49, 0)),
					PALETTE.rope,
					Enum.Material.Fabric,
					nil
				)
			)
		end
		weldLocalPieces(
			ctx,
			ropePieces,
			bridge,
			"BridgeRopeNet",
			PALETTE.rope,
			Enum.Material.Fabric,
			true,
			false
		)
	end
end

-- HighTower 동측 대형 클라이밍 로프 네트 (4.6m 데크 연결, TrussPart 내장)
local function buildRopeNet(ctx: BuildCtx, parent: Instance)
	local net = Instance.new("Model")
	net.Name = "CastleRopeNet"
	net.Parent = parent

	local xTop, yTop = 5.52, 4.60
	local xBot, yBot = 7.02, 0.06
	local cz = -2.50
	local widthM = 1.80

	for _, sz in { -1, 1 } do
		local rz = cz + sz * (widthM * 0.5)
		makeBeam(
			ctx,
			net,
			"NetSideFrame",
			Vector3.new(xBot, yBot, rz),
			Vector3.new(xTop, yTop + 0.16, rz),
			0.10,
			0.10,
			PALETTE.steelTeal,
			Enum.Material.Metal,
			true,
			true
		)
	end
	local ropePieces: { BasePart } = {}
	for i = -1, 1 do
		local rz = cz + i * 0.44
		local p0 = Vector3.new(xBot, yBot + 0.1, rz)
		local p1 = Vector3.new(xTop, yTop, rz)
		table.insert(
			ropePieces,
			makeRawLocal(
				ctx,
				net,
				Vector3.new(0.05, 0.05, (p1 - p0).Magnitude),
				CFrame.lookAt((p0 + p1) * 0.5, p1),
				PALETTE.rope,
				Enum.Material.Fabric,
				nil
			)
		)
	end
	for r = 1, 8 do
		local t = r / 9
		local rx = xBot + (xTop - xBot) * t
		local ry = yBot + (yTop - yBot) * t
		table.insert(
			ropePieces,
			makeRawLocal(
				ctx,
				net,
				Vector3.new(0.05, 0.05, widthM),
				CFrame.new(rx, ry, cz),
				PALETTE.rope,
				Enum.Material.Fabric,
				nil
			)
		)
	end
	weldLocalPieces(
		ctx,
		ropePieces,
		net,
		"RopeNetMesh",
		PALETTE.rope,
		Enum.Material.Fabric,
		false,
		false
	)

	local truss = Instance.new("TrussPart")
	truss.Name = "RopeNetClimbTruss"
	truss.Anchored = true
	truss.CanCollide = true
	truss.CastShadow = false
	truss.Transparency = 1
	truss.Size = Vector3.new(2, math.ceil(yTop * SPM), 4)
	truss.CFrame = toStudsCF(ctx.zoneCF * CFrame.new(xTop + 0.28, yTop * 0.5, cz))
	truss:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	truss.Parent = net
	ctx.parts += 1
end

-- UpperMidTower 북측 암벽 등반판 (3.5m 데크 연결, 컬러 홀드 + TrussPart 내장)
local function buildClimbingWall(ctx: BuildCtx, parent: Instance)
	local wall = Instance.new("Model")
	wall.Name = "CastleClimbingWall"
	wall.Parent = parent

	local cx = -0.80
	local zTop, yTop = -5.26, 3.50
	local zBot, yBot = -6.32, 0.06
	local widthM = 1.72

	makeBeam(
		ctx,
		wall,
		"ClimbWallBoard",
		Vector3.new(cx, yBot, zBot),
		Vector3.new(cx, yTop, zTop),
		widthM,
		0.14,
		PALETTE.climbWall,
		Enum.Material.WoodPlanks,
		true,
		true
	)

	for i = 1, 12 do
		local t = (i - 0.3) / 12.2
		local gx = cx + (if i % 2 == 0 then 0.42 else -0.42)
		local gy = yBot + (yTop - yBot) * t
		local gz = zBot + (zTop - zBot) * t - 0.09
		makeBox(
			ctx,
			wall,
			string.format("ClimbGrip_%d", i),
			Vector3.new(0.20, 0.13, 0.11),
			CFrame.new(gx, gy, gz),
			PALETTE.gripColors[((i - 1) % #PALETTE.gripColors) + 1],
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end

	local truss = Instance.new("TrussPart")
	truss.Name = "ClimbWallTruss"
	truss.Anchored = true
	truss.CanCollide = true
	truss.CastShadow = false
	truss.Transparency = 1
	truss.Size = Vector3.new(4, math.ceil(yTop * SPM), 2)
	truss.CFrame = toStudsCF(ctx.zoneCF * CFrame.new(cx, yTop * 0.5, zTop - 0.28))
	truss:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	truss.Parent = wall
	ctx.parts += 1
end

function CastleSlides.build(
	parent: Instance,
	layout: PlaygroundTypes.ParkZoneLayout
): PlaygroundTypes.EquipBuildResult
	local zone = layout.castleZone
	local zoneCF = CFrame.new(zone.cx, zone.surfaceY, zone.cz)
		* CFrame.Angles(0, math.rad(zone.rotationY), 0)
	local ctx: BuildCtx = {
		zoneCF = zoneCF,
		parts = 0,
	}

	local castleModel = Instance.new("Model")
	castleModel.Name = "ClimbingCastle"
	castleModel.Parent = parent

	-- 1) 동측 메인 주성 타워 (HighTower: 3.8×3.8m, 데크 4.6m, 처마 7.0m, 첨탑 깃발 9.5m)
	local highTower = buildTowerCore(
		ctx,
		castleModel,
		"HighTower",
		3.6,
		-2.5,
		3.8,
		3.8,
		4.6,
		7.0,
		PALETTE.timber,
		PALETTE.roofCoral,
		PALETTE.roofYellow,
		1.55
	)
	buildRailingSide(ctx, highTower, 3.6, -4.36, 4.6, 3.55, false, PALETTE.roofCoral, true)
	buildRailingSide(ctx, highTower, 2.28, -0.64, 4.6, 1.05, false, PALETTE.roofCoral, false)
	buildRailingSide(ctx, highTower, 4.92, -0.64, 4.6, 1.05, false, PALETTE.roofCoral, false)
	-- 고층 주성 전면 장식 방패 문장 (기하 장식, 로고 없음)
	makeBox(
		ctx,
		highTower,
		"CastleCrestShield",
		Vector3.new(0.84, 0.96, 0.10),
		CFrame.new(3.6, 6.45, -0.54),
		PALETTE.shieldGold,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	-- 주성 하부 아지트 벤치 (착석 가능 Seat) + 놀이 카운터 + 성문 아치 기둥
	local nookSeat = Instance.new("Seat")
	nookSeat.Name = "CastleNookSeat"
	nookSeat.Anchored = true
	nookSeat.Size = Vector3.new(2.2, 0.10, 0.48) * SPM
	nookSeat.CFrame =
		toStudsCF(ctx.zoneCF * CFrame.new(3.6, 0.44, -3.72) * CFrame.Angles(0, math.rad(180), 0))
	nookSeat.Color = PALETTE.timber
	nookSeat.Material = Enum.Material.Wood
	nookSeat:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	nookSeat.Parent = highTower
	ctx.parts += 1
	makeBox(
		ctx,
		highTower,
		"CastleNookCounter",
		Vector3.new(2.1, 0.10, 0.48),
		CFrame.new(3.6, 0.92, -1.05),
		PALETTE.roofYellow,
		Enum.Material.SmoothPlastic,
		true,
		false
	)

	-- 2) 중앙 전망 타워 (UpperMidTower: 3.1×3.1m, 데크 3.5m, 처마 5.65m, 첨탑 7.6m)
	local upperMidTower = buildTowerCore(
		ctx,
		castleModel,
		"UpperMidTower",
		-0.8,
		-3.7,
		3.1,
		3.1,
		3.5,
		5.65,
		PALETTE.steelTeal,
		PALETTE.roofYellow,
		PALETTE.roofCoral,
		1.25
	)
	buildRailingSide(ctx, upperMidTower, -0.8, -2.18, 3.5, 2.9, false, PALETTE.roofYellow, true)
	buildRailingSide(ctx, upperMidTower, -1.96, -5.22, 3.5, 0.56, false, PALETTE.roofYellow, false)
	buildRailingSide(ctx, upperMidTower, 0.36, -5.22, 3.5, 0.56, false, PALETTE.roofYellow, false)
	-- 중앙 전망대 조타 휠 장식
	makeBox(
		ctx,
		upperMidTower,
		"LookoutWheel",
		Vector3.new(0.08, 0.52, 0.52),
		CFrame.new(-0.8, 4.35, -2.10) * CFrame.Angles(0, math.rad(90), 0),
		PALETTE.roofCoral,
		Enum.Material.SmoothPlastic,
		false,
		false,
		0,
		ROLE_EQUIP,
		Enum.PartType.Cylinder
	)

	-- 3) 서측 모험 타워 (MidTower: 3.1×3.1m, 데크 2.4m, 처마 4.45m, 첨탑 6.3m)
	local midTower = buildTowerCore(
		ctx,
		castleModel,
		"MidTower",
		-4.8,
		-2.2,
		3.1,
		3.1,
		2.4,
		4.45,
		PALETTE.timber,
		PALETTE.roofSky,
		PALETTE.railCream,
		1.15
	)
	buildRailingSide(ctx, midTower, -4.8, -3.72, 2.4, 2.9, false, PALETTE.roofSky, true)
	buildRailingSide(ctx, midTower, -5.86, -0.68, 2.4, 0.86, false, PALETTE.roofSky, false)
	buildRailingSide(ctx, midTower, -3.74, -0.68, 2.4, 0.86, false, PALETTE.roofSky, false)

	-- 4) 저층 진입 데크 (LowDeck: 1.5×1.6m, 데크 1.2m) + 상층 계단 참 (UpperLanding: 1.5×1.4m, 데크 2.4m)
	local lowDeck = buildTowerCore(
		ctx,
		castleModel,
		"LowDeck",
		-7.15,
		0.55,
		1.50,
		1.60,
		1.2,
		2.30,
		PALETTE.steelTeal,
		nil,
		nil,
		nil
	)
	buildRailingSide(ctx, lowDeck, -7.86, 0.55, 1.2, 1.5, true, PALETTE.steelTeal, false)
	buildRailingSide(ctx, lowDeck, -6.44, 0.55, 1.2, 1.5, true, PALETTE.steelTeal, false)

	local upperLanding = buildTowerCore(
		ctx,
		castleModel,
		"UpperLanding",
		-7.15,
		-2.65,
		1.50,
		1.40,
		2.4,
		3.50,
		PALETTE.steelTeal,
		nil,
		nil,
		nil
	)
	buildRailingSide(ctx, upperLanding, -7.86, -2.65, 2.4, 1.3, true, PALETTE.steelTeal, false)
	buildRailingSide(ctx, upperLanding, -7.15, -3.32, 2.4, 1.4, false, PALETTE.steelTeal, false)

	-- 5) 광폭 보행 계단 2단: EPDM(0m) → LowDeck(1.2m, 5단 0.24m) → UpperLanding(2.4m, 5단 0.24m, 머리 위 100% 개방)
	buildStairFlight(
		ctx,
		castleModel,
		"MainStairs",
		Vector3.new(-7.15, 0.0, 3.35),
		Vector3.new(-7.15, 1.2, 1.35),
		1.40,
		5,
		PALETTE.steelBlue,
		PALETTE.roofYellow
	)
	buildStairFlight(
		ctx,
		castleModel,
		"UpperStairs",
		Vector3.new(-7.15, 1.2, -0.25),
		Vector3.new(-7.15, 2.4, -1.95),
		1.40,
		5,
		PALETTE.steelTeal,
		PALETTE.roofCoral
	)

	-- 6) 2연속 광폭 흔들다리 (31° 완만 경사: MidTower 2.4m ↔ UpperMidTower 3.5m ↔ HighTower 4.6m) + 로프네트 + 암벽
	buildRopeBridgeSpan(
		ctx,
		castleModel,
		"MidRopeBridge",
		Vector3.new(-3.55, 2.40, -2.55),
		Vector3.new(-2.05, 3.50, -3.55),
		1.42,
		7
	)
	buildRopeBridgeSpan(
		ctx,
		castleModel,
		"HighRopeBridge",
		Vector3.new(0.45, 3.50, -3.45),
		Vector3.new(2.00, 4.60, -2.50),
		1.46,
		7
	)
	buildRopeNet(ctx, castleModel)
	buildClimbingWall(ctx, castleModel)

	-- 7) 대형 S커브 원통 미끄럼틀 (4.6m 출발) + 광폭 물결 미끄럼틀 (2.4m 출발)
	local equipIds: { string } = {}
	table.insert(equipIds, buildTubeSlide(ctx, castleModel))
	table.insert(equipIds, buildWaveSlide(ctx, castleModel))

	return {
		parts = ctx.parts,
		equipmentIds = equipIds,
	}
end

return CastleSlides
