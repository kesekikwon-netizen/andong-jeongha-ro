--!strict
-- SwingsAndRides: 정하동 어린이공원 그네 구역(Commit 1: 일반 그네 2 + 바구니 그네 1) 및
-- Commit 2 놀이기구(터널언덕·시소·회전무대·스프링·짚라인·트램펄린·평균대·모래·유아존) 확장 모듈.
-- - 모든 좌표는 ParkParcel.getZoneLayout().swingZone(9.6×8.8m) 내부에 엄격 수납(앞뒤 스윙 여유 +-3.5m).
-- - 각 그네는 상부 가로보 힌지 축에 정확히 WorldPivot 이 맞춰진 자식 Model(체인·좌석·Seat 모두 Anchored=true)로
--   구성되어 PlaygroundServer 가 PivotTo 로 물리 폭주/튕김 없이 부드럽게 진자 구동한다.

local Config = require(script.Parent.Parent.Parent.Config)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)
local RideBuilders = require(script.Parent.RideBuilders)

local SwingsAndRides = {}

local SPM = Config.StudsPerMeter
local ATTR = PlaygroundTypes.ATTR
local NAMES = PlaygroundTypes.CHILD_NAMES
local ROLE_EQUIP = PlaygroundTypes.ROLES.EQUIP

local PALETTE = {
	frameTeal = Color3.fromRGB(36, 138, 150),
	frameJoint = Color3.fromRGB(232, 102, 58),
	crossbar = Color3.fromRGB(238, 188, 48),
	chain = Color3.fromRGB(168, 174, 182),
	seatYellow = Color3.fromRGB(244, 194, 54),
	seatBlue = Color3.fromRGB(54, 142, 206),
	basketRim = Color3.fromRGB(46, 102, 168),
	basketNet = Color3.fromRGB(234, 212, 162),
	basketRope = Color3.fromRGB(232, 138, 62),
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
	p:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	p.Parent = parent
	ctx.parts += 1
	return p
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
	return makeBox(
		ctx,
		parent,
		name,
		Vector3.new(wM, hM, len),
		CFrame.lookAt(mid, p1),
		color,
		material,
		canCollide,
		castShadow
	)
end

local function tagSwing(
	inst: Instance,
	equipId: string,
	equipKind: PlaygroundTypes.EquipKind,
	pivotWorldM: Vector3,
	ropeLengthM: number,
	swingAxis: Vector3,
	seatCapacity: number
)
	inst:SetAttribute(ATTR.EQUIP_ID, equipId)
	inst:SetAttribute(ATTR.EQUIP_KIND, equipKind)
	inst:SetAttribute(ATTR.EQUIP_LABEL, PlaygroundTypes.EQUIP_LABELS[equipKind])
	inst:SetAttribute(ATTR.INTERACTION_KIND, PlaygroundTypes.INTERACTION_KIND)
	inst:SetAttribute(ATTR.PLAYGROUND_ID, PlaygroundTypes.PLAYGROUND_ID)
	inst:SetAttribute(ATTR.PIVOT_X, pivotWorldM.X)
	inst:SetAttribute(ATTR.PIVOT_Y, pivotWorldM.Y)
	inst:SetAttribute(ATTR.PIVOT_Z, pivotWorldM.Z)
	inst:SetAttribute(ATTR.ROPE_LENGTH_M, ropeLengthM)
	inst:SetAttribute(ATTR.SWING_AXIS, swingAxis)
	inst:SetAttribute(ATTR.MAX_ANGLE_DEG, PlaygroundTypes.LIMITS.SWING_MAX_ANGLE_DEG)
	inst:SetAttribute(ATTR.SEAT_CAPACITY, seatCapacity)
end

local function makeSwingSeat(
	ctx: BuildCtx,
	parent: Instance,
	name: string,
	sizeM: Vector3,
	localCF: CFrame,
	color: Color3
): Seat
	local seat = Instance.new("Seat")
	seat.Name = name
	seat.Anchored = true
	seat.CanCollide = false
	seat.CanTouch = true
	seat.CastShadow = false
	seat.Disabled = false
	seat.TopSurface = Enum.SurfaceType.Smooth
	seat.BottomSurface = Enum.SurfaceType.Smooth
	seat.Material = Enum.Material.SmoothPlastic
	seat.Color = color
	seat.Size = sizeM * SPM
	seat.CFrame = toStudsCF(ctx.zoneCF * localCF)
	seat:SetAttribute(ATTR.ROLE, ROLE_EQUIP)
	seat.Parent = parent
	ctx.parts += 1
	return seat
end

-- A자형 그네 철제 프레임 (3개 A다리 + 상부 원형 가로보)
local function buildSwingFrame(ctx: BuildCtx, parent: Instance, crossbarY: number)
	local frameModel = Instance.new("Model")
	frameModel.Name = "SwingFrame"
	frameModel.Parent = parent

	local legXs = { -4.20, 0.70, 4.20 }
	local splayZ = 1.18
	for idx, lx in legXs do
		local topPt = Vector3.new(lx, crossbarY, 0)
		for _, sz in { -1, 1 } do
			local footPt = Vector3.new(lx, 0, sz * splayZ)
			makeBeam(
				ctx,
				frameModel,
				string.format("AFrameLeg_%d_%d", idx, sz),
				footPt,
				topPt,
				0.12,
				0.12,
				PALETTE.frameTeal,
				Enum.Material.Metal,
				true,
				true
			)
		end
		-- 중간 가로 보강 바 (y = 1.05m)
		local braceZ = splayZ * (1 - 1.05 / crossbarY)
		makeBeam(
			ctx,
			frameModel,
			string.format("AFrameBrace_%d", idx),
			Vector3.new(lx, 1.05, -braceZ),
			Vector3.new(lx, 1.05, braceZ),
			0.08,
			0.08,
			PALETTE.frameTeal,
			Enum.Material.Metal,
			true,
			false
		)
		-- 상단 조인트 캡
		makeBox(
			ctx,
			frameModel,
			string.format("AFrameCap_%d", idx),
			Vector3.new(0.24, 0.22, 0.24),
			CFrame.new(lx, crossbarY + 0.04, 0),
			PALETTE.frameJoint,
			Enum.Material.Metal,
			false,
			false
		)
	end

	-- 상부 가로보 (원통 축 = 로컬 X)
	makeBox(
		ctx,
		frameModel,
		"SwingCrossbar",
		Vector3.new(8.64, 0.14, 0.14),
		CFrame.new(0, crossbarY, 0),
		PALETTE.crossbar,
		Enum.Material.Metal,
		true,
		true,
		0,
		Enum.PartType.Cylinder
	)
end

-- 일반 그네 1기 (Anchored 진자 Model + WorldPivot=힌지 축 + Seat 1)
local function buildNormalSwing(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	lx: number,
	crossbarY: number,
	seatColor: Color3
): string
	local ropeLen = 2.15
	local seatY = crossbarY - ropeLen
	local pivotLocalCF = CFrame.new(lx, crossbarY, 0)
	local pivotWorldCF = ctx.zoneCF * pivotLocalCF
	local swingAxis = ctx.zoneCF.RightVector.Unit

	local swingModel = Instance.new("Model")
	swingModel.Name = equipId
	swingModel.Parent = parent

	-- 상부 샤클 2개 + 체인 2줄
	for _, sx in { -0.31, 0.31 } do
		makeBox(
			ctx,
			swingModel,
			"HingeShackle",
			Vector3.new(0.08, 0.10, 0.10),
			CFrame.new(lx + sx, crossbarY - 0.06, 0),
			PALETTE.frameJoint,
			Enum.Material.Metal,
			false,
			false
		)
		makeBox(
			ctx,
			swingModel,
			"SwingChain",
			Vector3.new(0.036, ropeLen - 0.08, 0.036),
			CFrame.new(lx + sx, crossbarY - ropeLen * 0.5, 0),
			PALETTE.chain,
			Enum.Material.Metal,
			false,
			false
		)
	end

	-- 좌석 (Seat 로컬 -Z = 정면 → +lz(남향) 보도록 Y 180° 회전)
	local seatCF = CFrame.new(lx, seatY, 0) * CFrame.Angles(0, math.rad(180), 0)
	makeSwingSeat(
		ctx,
		swingModel,
		NAMES.SWING_SEAT_PREFIX .. "1",
		Vector3.new(0.66, 0.08, 0.30),
		seatCF,
		seatColor
	)

	-- 진입 Trigger + ProximityPrompt
	local trigger = makeBox(
		ctx,
		swingModel,
		NAMES.TRIGGER,
		Vector3.new(0.85, 0.90, 0.70),
		CFrame.new(lx, seatY + 0.30, 0),
		seatColor,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlayPrompt"
	prompt.ObjectText = PlaygroundTypes.EQUIP_LABELS.NormalSwing
	prompt.ActionText = "타기"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = trigger

	-- WorldPivot 을 상부 가로보 힌지 축에 정확히 고정 (PivotTo 진자 회전 기준)
	swingModel.WorldPivot = toStudsCF(pivotWorldCF)
	tagSwing(swingModel, equipId, "NormalSwing", pivotWorldCF.Position, ropeLen, swingAxis, 1)
	tagSwing(trigger, equipId, "NormalSwing", pivotWorldCF.Position, ropeLen, swingAxis, 1)
	return equipId
end

-- 대형 원형 바구니/둥지 그네 (최대 3인 탑승, WorldPivot=힌지 축, Anchored)
local function buildBasketSwing(
	ctx: BuildCtx,
	parent: Instance,
	equipId: string,
	lx: number,
	crossbarY: number
): string
	local ropeLen = 2.05
	local basketY = crossbarY - ropeLen
	local basketR = 0.62
	local pivotLocalCF = CFrame.new(lx, crossbarY, 0)
	local pivotWorldCF = ctx.zoneCF * pivotLocalCF
	local swingAxis = ctx.zoneCF.RightVector.Unit

	local swingModel = Instance.new("Model")
	swingModel.Name = equipId
	swingModel.Parent = parent

	-- 상부 샤클 2개 + 4갈래 지지 로프 (바구니 테두리 4지점 연결)
	for _, sx in { -1, 1 } do
		local topPt = Vector3.new(lx + sx * 0.56, crossbarY - 0.04, 0)
		makeBox(
			ctx,
			swingModel,
			"BasketShackle",
			Vector3.new(0.10, 0.12, 0.12),
			CFrame.new(topPt),
			PALETTE.frameJoint,
			Enum.Material.Metal,
			false,
			false
		)
		for _, sz in { -1, 1 } do
			local rimPt = Vector3.new(lx + sx * 0.48, basketY + 0.04, sz * 0.36)
			makeBeam(
				ctx,
				swingModel,
				"BasketRope",
				topPt,
				rimPt,
				0.038,
				0.038,
				PALETTE.basketRope,
				Enum.Material.Fabric,
				false,
				false
			)
		end
	end

	-- 바구니 원형 매트(중앙 그물 원판) + 8각 쿠션 테두리 링
	makeBox(
		ctx,
		swingModel,
		"BasketNetDisc",
		Vector3.new(0.06, basketR * 1.88, basketR * 1.88),
		CFrame.new(lx, basketY - 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)),
		PALETTE.basketNet,
		Enum.Material.Fabric,
		false,
		true,
		0,
		Enum.PartType.Cylinder
	)
	local segCount = 8
	local segLen = 2 * basketR * math.sin(math.pi / segCount) + 0.06
	for i = 0, segCount - 1 do
		local ang = (i / segCount) * math.pi * 2
		local rx = lx + math.cos(ang) * basketR
		local rz = math.sin(ang) * basketR
		local rimCF = CFrame.new(rx, basketY + 0.03, rz) * CFrame.Angles(0, -ang, 0)
		makeBox(
			ctx,
			swingModel,
			string.format("BasketRim_%d", i + 1),
			Vector3.new(0.10, 0.11, segLen),
			rimCF,
			if i % 2 == 0 then PALETTE.basketRim else PALETTE.frameJoint,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
	end

	-- 3인용 Anchored Seat (SwingSeat_1..3)
	local seatOffsets = {
		{
			name = NAMES.SWING_SEAT_PREFIX .. "1",
			pos = Vector3.new(lx, basketY + 0.04, 0.20),
			yaw = 180,
		},
		{
			name = NAMES.SWING_SEAT_PREFIX .. "2",
			pos = Vector3.new(lx - 0.32, basketY + 0.04, -0.14),
			yaw = 155,
		},
		{
			name = NAMES.SWING_SEAT_PREFIX .. "3",
			pos = Vector3.new(lx + 0.32, basketY + 0.04, -0.14),
			yaw = -155,
		},
	}
	for _, s in seatOffsets do
		local seat = makeSwingSeat(
			ctx,
			swingModel,
			s.name,
			Vector3.new(0.42, 0.06, 0.34),
			CFrame.new(s.pos) * CFrame.Angles(0, math.rad(s.yaw), 0),
			PALETTE.basketNet
		)
		seat.Transparency = 1
	end

	-- 진입 Trigger + ProximityPrompt
	local trigger = makeBox(
		ctx,
		swingModel,
		NAMES.TRIGGER,
		Vector3.new(1.30, 0.90, 1.30),
		CFrame.new(lx, basketY + 0.32, 0),
		PALETTE.basketRim,
		Enum.Material.SmoothPlastic,
		false,
		false,
		1
	)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlayPrompt"
	prompt.ObjectText = PlaygroundTypes.EQUIP_LABELS.BasketSwing
	prompt.ActionText = "타기"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = trigger

	swingModel.WorldPivot = toStudsCF(pivotWorldCF)
	tagSwing(swingModel, equipId, "BasketSwing", pivotWorldCF.Position, ropeLen, swingAxis, 3)
	tagSwing(trigger, equipId, "BasketSwing", pivotWorldCF.Position, ropeLen, swingAxis, 3)
	return equipId
end

function SwingsAndRides.buildCommit1(
	parent: Instance,
	layout: PlaygroundTypes.ParkZoneLayout
): PlaygroundTypes.EquipBuildResult
	local zone = layout.swingZone
	local zoneCF = CFrame.new(zone.cx, zone.surfaceY, zone.cz)
		* CFrame.Angles(0, math.rad(zone.rotationY), 0)
	local ctx: BuildCtx = {
		zoneCF = zoneCF,
		parts = 0,
	}

	local bayModel = Instance.new("Model")
	bayModel.Name = "SwingBay"
	bayModel.Parent = parent

	local crossbarY = 2.85
	buildSwingFrame(ctx, bayModel, crossbarY)

	local equipIds: { string } = {}
	table.insert(
		equipIds,
		buildNormalSwing(ctx, bayModel, "SwingNormal_1", -2.85, crossbarY, PALETTE.seatYellow)
	)
	table.insert(
		equipIds,
		buildNormalSwing(ctx, bayModel, "SwingNormal_2", -0.65, crossbarY, PALETTE.seatBlue)
	)
	table.insert(equipIds, buildBasketSwing(ctx, bayModel, "SwingBasket_1", 2.45, crossbarY))

	return {
		parts = ctx.parts,
		equipmentIds = equipIds,
	}
end

-- Commit 2 놀이기구 일괄 생성 (RideBuilders 위임)
function SwingsAndRides.buildCommit2(
	parent: Instance,
	layout: PlaygroundTypes.ParkZoneLayout
): PlaygroundTypes.EquipBuildResult
	return RideBuilders.build(parent, layout)
end

return SwingsAndRides
