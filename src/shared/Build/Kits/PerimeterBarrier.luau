--!strict
-- 정하동 구역 외곽 그래피티 콘크리트 방벽(PerimeterBarrier) — owner_barrier_graffiti.
--
-- 1) 높이 산출: 순수 검증 모듈 Nature/BarrierMath.computeRequiredHeight() 사용.
--    최고 15층 아파트 기계실(48.5m) + 기립 눈높이(1.7m) + 3인칭 최대 줌(35.84m @ 45°) = 75.54m
--    → 불투명 콘크리트 상단 BARRIER_TOP = 82.0m, 투명 충돌 상단 SKY_BLOCK_TOP = 160.0m.
-- 2) 실물 도장 콘크리트 방벽 + 안동·정하동 그래피티 벽화(owner_barrier_graffiti):
--    기존 Neon 하늘 동화(BarrierHorizonSync)와 반투명 층을 전부 제거하고,
--    전 구간(-2m ~ 82m)을 따뜻한 풍화 콘크리트(Enum.Material.Concrete, RGB 190,188,182) 실물 벽체로 구성한다.
--    내측 면은 하부 눈높이(0~10m, 고밀도 다층 스트리트 아트, 1024x256, MaxDistance 900)와
--    상부 대형 벽화(10~82m, 웅장한 안동·정하동 14종 테마, 1024x512, MaxDistance 2200) 2단으로 나눈다.
--    무광 페인트(LightInfluence = 1), 프레임당 Luau 연산 0, 인접 패널 중복 금지.
-- 3) 완전 밀폐 충돌 검증: 빌드 시 BarrierMath.verifyClosedCollision 으로 전 변·이음매·꼭짓점·16개 도로 종단을
--    고속 돌파(20m 스트라이드)까지 검증해 속성에 기록한다.

local RunService = game:GetService("RunService")

local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local RoadNetwork = require(script.Parent.Parent.Parent.Data.RoadNetwork)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local StreetsJeongha = require(script.Parent.Parent.Parent.Data.StreetsJeongha)
local Geometry = require(script.Parent.Parent.Geometry)
local BarrierMath = require(script.Parent.Parent.Parent.Nature.BarrierMath)
local GraffitiWall = require(script.Parent.Parent.Parent.Nature.GraffitiWall)

local PerimeterBarrier = {}

local HEIGHT_CALC = BarrierMath.computeRequiredHeight({
	maxRoofM = 48.5,
	eyeOffsetM = 1.7,
	maxZoomM = 128.0 / 3.5714,
	maxDownPitchDeg = 45.0,
	safetyMarginM = 6.0,
	maxDiagonalM = 992.85,
	minBuildingDistM = 18.0,
})

local BASE_BOTTOM = -2.0
local LOWER_WALL_TOP = 10.0
local BARRIER_TOP = HEIGHT_CALC.requiredOpaqueTopM -- 82.0m
local SKY_BLOCK_TOP = HEIGHT_CALC.skyBlockTopM -- 160.0m

local WALL_THICK = 1.8
local OUTWARD_SHIFT = WALL_THICK * 0.5
local PANEL_OVERLAP = 0.45
local MAX_LOWER_LEN = 116.0
local MAX_UPPER_LEN = 160.0

PerimeterBarrier.SPEC = table.freeze({
	baseBottomM = BASE_BOTTOM,
	lowerScreenTopM = LOWER_WALL_TOP,
	barrierTopM = BARRIER_TOP,
	skyBlockTopM = SKY_BLOCK_TOP,
	maxRoofM = 48.5,
	maxStandingEyeM = HEIGHT_CALC.standingEyeM,
	maxCameraZoomEyeM = HEIGHT_CALC.maxCameraEyeM,
	minElevationFarDeg = HEIGHT_CALC.minElevationFarDeg,
	minElevationNearDeg = HEIGHT_CALC.minElevationNearDeg,
})

local COLORS = {
	concreteWall = Color3.fromRGB(190, 188, 182),
	concreteCap = Color3.fromRGB(168, 166, 160),
	concreteCorner = Color3.fromRGB(180, 178, 172),
	chevronAmber = Color3.fromRGB(216, 176, 56),
	chevronSlate = Color3.fromRGB(64, 68, 74),
	jerseyWhite = Color3.fromRGB(228, 226, 220),
	jerseyRed = Color3.fromRGB(184, 62, 54),
	signBg = Color3.fromRGB(36, 76, 130),
	signText = Color3.fromRGB(246, 248, 250),
}

local function hashUnit(a: number, b: number): number
	local h = (a * 374761393 + b * 668265263) % 2147483647
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = (h * 1274126177) % 2147483647
	return (h % 1000) / 1000
end

local function tintJitter(base: Color3, seedA: number, seedB: number, delta: number): Color3
	local u = (hashUnit(seedA, seedB) * 2 - 1) * delta
	local v = (hashUnit(seedA + 17, seedB + 31) * 2 - 1) * (delta * 0.4)
	return Color3.new(
		math.clamp(base.R + u + v, 0, 1),
		math.clamp(base.G + u, 0, 1),
		math.clamp(base.B + u - v, 0, 1)
	)
end

local function inwardFaceOf(panel: BasePart, inward: Vector3): Enum.NormalId
	if panel.CFrame.RightVector:Dot(inward) > 0 then
		return Enum.NormalId.Right
	end
	return Enum.NormalId.Left
end

local function partBox(
	parent: Instance,
	role: string,
	size: Vector3,
	position: Vector3,
	rotationY: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean,
	transparency: number?,
	canQuery: boolean?,
	boxesOut: { BarrierMath.Box2D }?
): Part
	local p = Geometry.box({
		name = role,
		size = size,
		position = position,
		rotationY = rotationY,
		color = color,
		parent = parent,
		material = material,
		canCollide = canCollide,
		castShadow = castShadow,
		transparency = transparency,
	})
	p.CanTouch = false
	if canQuery ~= nil then
		p.CanQuery = canQuery
	end
	p:SetAttribute("Role", role)
	if boxesOut and canCollide then
		-- 월드 축정렬 AABB(6각형 변은 0°/90°/180°/-90° 정렬) 기록
		local rad = math.rad(rotationY)
		local ca = math.abs(math.cos(rad))
		local sa = math.abs(math.sin(rad))
		local wx = ca * size.X + sa * size.Z
		local wz = sa * size.X + ca * size.Z
		table.insert(boxesOut, {
			cx = position.X,
			cz = position.Z,
			hx = wx * 0.5,
			hz = wz * 0.5,
			yMin = position.Y - size.Y * 0.5,
			yMax = position.Y + size.Y * 0.5,
			canCollide = true,
		})
	end
	return p
end

local function streetPolyline(rec: any): { Vector3 }
	local vertical = rec.vertical == true
	local base = if vertical then (rec.x or 0) else (rec.z or 0)
	local center = if vertical then (rec.zCenter or 0) else (rec.xCenter or 0)
	local pivot = if vertical then Vector3.new(base, 0, center) else Vector3.new(center, 0, base)
	local half = (rec.length or 0) * 0.5
	local a = if vertical
		then Vector3.new(base, 0, center - half)
		else Vector3.new(center - half, 0, base)
	local b = if vertical
		then Vector3.new(base, 0, center + half)
		else Vector3.new(center + half, 0, base)
	local r = CFrame.new(pivot) * CFrame.Angles(0, math.rad(rec.rotationY or 0), 0)
	return { (r * CFrame.new(a - pivot)).Position, (r * CFrame.new(b - pivot)).Position }
end

local function collectRoads(): { { pts: { Vector3 }, width: number, name: string } }
	local out: { { pts: { Vector3 }, width: number, name: string } } = {}
	for _, r in RoadNetwork do
		local pts: { Vector3 } = {}
		for _, p in r.points do
			table.insert(pts, Vector3.new(p[1], 0, p[2]))
		end
		if #pts >= 2 then
			table.insert(out, { pts = pts, width = r.width, name = r.name })
		end
	end
	for _, rec in Streets do
		table.insert(out, { pts = streetPolyline(rec), width = rec.width, name = rec.name })
	end
	for _, rec in StreetsJeongha.streets do
		table.insert(out, { pts = streetPolyline(rec), width = rec.width, name = rec.name })
	end
	return out
end

function PerimeterBarrier.build(district: Instance): (number, number, Model)
	local model = Instance.new("Model")
	model.Name = "PerimeterBarrier"
	model.Parent = district

	local boxes: { BarrierMath.Box2D } = {}
	local parts = 0
	local surfaceGuis = 0

	local lowerH = LOWER_WALL_TOP - BASE_BOTTOM
	local lowerCenterY = (BASE_BOTTOM + LOWER_WALL_TOP) * 0.5
	local upperH = BARRIER_TOP - LOWER_WALL_TOP
	local upperCenterY = (LOWER_WALL_TOP + BARRIER_TOP) * 0.5
	local skyH = SKY_BLOCK_TOP - BARRIER_TOP
	local skyCenterY = (BARRIER_TOP + SKY_BLOCK_TOP) * 0.5

	-- 고리 그림에서 지금 변이 시작하는 자리(m)
	local ringM = 0

	-- 1) 6개 외곽 변 실물 도장 콘크리트 방벽(-2m~10m 하부 눈높이 + 10m~82m 상부 대형 벽화 + 82m~160m 투명 충돌)
	for edgeIdx, edge in DistrictBounds.EDGES do
		local a = Vector3.new(edge.ax, 0, edge.az)
		local b = Vector3.new(edge.bx, 0, edge.bz)
		local delta = b - a
		local totalLen = delta.Magnitude
		local dir = delta / totalLen
		local inward = Vector3.new(edge.inwardX, 0, edge.inwardZ)
		local shift = -inward * OUTWARD_SHIFT
		local yaw = math.deg(math.atan2(dir.X, dir.Z))
		-- 안에서 벽을 볼 때 오른쪽이 변의 진행 방향이면 +1, 반대면 -1. 닫힌 고리라 모든 변에서 같다.
		local ringSign = if (-inward):Cross(Vector3.yAxis):Dot(dir) > 0 then 1 else -1
		local function ringLeft(startM: number, lengthM: number): number
			return if ringSign > 0 then ringM + startM else -(ringM + startM + lengthM)
		end

		-- 상부(10.0m ~ 82.0m): 대형 콘크리트 패널 + 웅장한 안동·정하동 벽화
		local upperCount = math.max(1, math.ceil(totalLen / MAX_UPPER_LEN))
		local upperSpan = totalLen / upperCount

		for ui = 1, upperCount do
			local mid = a + dir * ((ui - 0.5) * upperSpan) + shift
			local panelLen = upperSpan + PANEL_OVERLAP

			local up = partBox(
				model,
				"BarrierUpperWall",
				Vector3.new(WALL_THICK, upperH + 0.2, panelLen),
				Vector3.new(mid.X, upperCenterY, mid.Z),
				yaw,
				tintJitter(COLORS.concreteWall, edgeIdx * 11, ui, 0.014),
				Enum.Material.Concrete,
				true,
				false,
				nil,
				true,
				boxes
			)
			GraffitiWall.attach(
				up,
				inwardFaceOf(up, inward),
				"upper",
				ringLeft((ui - 1) * upperSpan - PANEL_OVERLAP * 0.5, panelLen),
				panelLen,
				LOWER_WALL_TOP - 0.1,
				BARRIER_TOP + 0.1
			)
			surfaceGuis += 1

			-- 상부 콘크리트 두겁(82.0m)
			partBox(
				model,
				"BarrierTopCap",
				Vector3.new(WALL_THICK + 0.36, 0.50, panelLen),
				Vector3.new(mid.X, BARRIER_TOP + 0.10, mid.Z),
				yaw,
				COLORS.concreteCap,
				Enum.Material.Concrete,
				false,
				false,
				nil,
				false,
				nil
			)

			-- 투명 이탈 방지벽(82.0m ~ 160.0m, 밀폐 충돌 유지)
			partBox(
				model,
				"BarrierSkyBlock",
				Vector3.new(WALL_THICK + 0.6, skyH, panelLen),
				Vector3.new(mid.X, skyCenterY, mid.Z),
				yaw,
				COLORS.concreteWall,
				Enum.Material.SmoothPlastic,
				true,
				false,
				1,
				false,
				boxes
			)
			parts += 3
		end

		-- 하부(-2.0m ~ 10.0m): 눈높이 고밀도 스트리트 그래피티 콘크리트 패널
		local lowerCount = math.max(1, math.ceil(totalLen / MAX_LOWER_LEN))
		local lowerSpan = totalLen / lowerCount

		for li = 1, lowerCount do
			local mid = a + dir * ((li - 0.5) * lowerSpan) + shift
			local panelLen = lowerSpan + PANEL_OVERLAP

			local lp = partBox(
				model,
				"BarrierLowerWall",
				Vector3.new(WALL_THICK + 0.18, lowerH + 0.15, panelLen),
				Vector3.new(mid.X, lowerCenterY, mid.Z),
				yaw,
				tintJitter(COLORS.concreteWall, edgeIdx * 7 + 3, li, 0.015),
				Enum.Material.Concrete,
				true,
				true,
				nil,
				true,
				boxes
			)
			GraffitiWall.attach(
				lp,
				inwardFaceOf(lp, inward),
				"lower",
				ringLeft((li - 1) * lowerSpan - PANEL_OVERLAP * 0.5, panelLen),
				panelLen,
				BASE_BOTTOM - 0.075,
				LOWER_WALL_TOP + 0.075
			)
			surfaceGuis += 1
			parts += 1
		end
		ringM += totalLen
	end

	-- 2) 6개 꼭짓점(내각 V3 포함) 전고 밀폐 콘크리트 모서리 기둥 (-2m ~ 82m + 투명 82m ~ 160m)
	for i, v in DistrictBounds.VERTICES do
		local prevEdge = DistrictBounds.EDGES[if i == 1 then #DistrictBounds.EDGES else i - 1]
		local nextEdge = DistrictBounds.EDGES[i]
		local outX = -(prevEdge.inwardX + nextEdge.inwardX)
		local outZ = -(prevEdge.inwardZ + nextEdge.inwardZ)
		local sx = if outX ~= 0 then math.sign(outX) * OUTWARD_SHIFT else 0
		local sz = if outZ ~= 0 then math.sign(outZ) * OUTWARD_SHIFT else 0
		local px = v.x + sx
		local pz = v.z + sz

		partBox(
			model,
			"BarrierCornerLower",
			Vector3.new(3.6, LOWER_WALL_TOP - BASE_BOTTOM, 3.6),
			Vector3.new(px, (BASE_BOTTOM + LOWER_WALL_TOP) * 0.5, pz),
			0,
			COLORS.concreteCorner,
			Enum.Material.Concrete,
			true,
			true,
			nil,
			true,
			boxes
		)
		partBox(
			model,
			"BarrierCornerUpper",
			Vector3.new(3.6, upperH + 0.2, 3.6),
			Vector3.new(px, upperCenterY, pz),
			0,
			COLORS.concreteCorner,
			Enum.Material.Concrete,
			true,
			false,
			nil,
			true,
			boxes
		)
		partBox(
			model,
			"BarrierCornerSkyBlock",
			Vector3.new(4.0, skyH, 4.0),
			Vector3.new(px, skyCenterY, pz),
			0,
			COLORS.concreteCorner,
			Enum.Material.SmoothPlastic,
			true,
			false,
			1,
			false,
			boxes
		)
		parts += 3
	end

	-- 3) 외곽 도로 종료 지점(16곳) 안전 방호벽 + 한국 공공 도로 안내판
	local crossings = DistrictBounds.findEdgeCrossings(collectRoads())
	local gates = 0
	for _, c in crossings do
		local inward = Vector3.new(c.inwardX, 0, c.inwardZ)
		local tangent = Vector3.new(-inward.Z, 0, inward.X)
		local faceYaw = math.deg(math.atan2(inward.X, inward.Z))
		local stripW = math.min(math.max(c.width + 1.0, 4.6), 9.6)
		local wallInner = Vector3.new(c.x, 0, c.z) + inward * 0.24

		local stripes = math.max(4, math.floor(stripW / 1.1))
		local sw = stripW / stripes
		for si = 1, stripes do
			local off = -stripW * 0.5 + sw * (si - 0.5)
			local pos = wallInner + inward * 0.14 + tangent * off
			partBox(
				model,
				"RoadEndChevron",
				Vector3.new(sw - 0.03, 0.42, 0.08),
				Vector3.new(pos.X, 1.05, pos.Z),
				faceYaw,
				if si % 2 == 1 then COLORS.chevronAmber else COLORS.chevronSlate,
				Enum.Material.SmoothPlastic,
				false,
				false,
				nil,
				false,
				nil
			)
			parts += 1
		end

		local jerseySpan = math.min(math.max(c.width * 0.85, 3.8), 7.6)
		local jerseyCount = math.clamp(math.floor(jerseySpan / 1.9 + 0.5), 2, 3)
		local jSpacing = jerseySpan / jerseyCount
		for ji = 1, jerseyCount do
			local off = -jerseySpan * 0.5 + jSpacing * (ji - 0.5)
			local pos = Vector3.new(c.x, 0, c.z) + inward * 2.0 + tangent * off
			partBox(
				model,
				"JerseyBarrier",
				Vector3.new(1.75, 0.85, 0.55),
				Vector3.new(pos.X, 0.55, pos.Z),
				faceYaw,
				if ji % 2 == 1 then COLORS.jerseyRed else COLORS.jerseyWhite,
				Enum.Material.Concrete,
				true,
				true,
				nil,
				true,
				nil
			)
			parts += 1
		end

		local signPos = wallInner + inward * 0.24
		local sign = Geometry.sign(model, {
			name = "BoundarySign",
			size = Vector3.new(4.2, 1.05, 0.12),
			position = Vector3.new(signPos.X, 3.1, signPos.Z),
			text = "정하동 구역 경계 · 통행 제한",
			textColor = COLORS.signText,
			backgroundColor = COLORS.signBg,
			rotationY = faceYaw,
			doubleSided = false,
			maxDistance = 160,
		})
		sign:SetAttribute("Role", "BoundarySign")
		sign.CanCollide = false
		parts += 1
		gates += 1
	end

	-- 4) 전 변·이음매·꼭짓점·16개 도로 종단 밀폐 충돌 자동 검증(고속 돌파 포함)
	local audit = BarrierMath.verifyClosedCollision(
		boxes,
		DistrictBounds.EDGES :: any,
		DistrictBounds.VERTICES :: any,
		crossings :: any
	)
	model:SetAttribute("parts", parts)
	model:SetAttribute("gates", gates)
	model:SetAttribute("barrierTopM", BARRIER_TOP)
	model:SetAttribute("skyBlockTopM", SKY_BLOCK_TOP)
	model:SetAttribute("graffitiSurfaceGuis", surfaceGuis)
	model:SetAttribute("graffitiRingM", GraffitiWall.RING_M)
	-- 실행 중에는 클라이언트가 그림을 넣는다(EditableImage 는 복제되지 않는다)
	if not RunService:IsRunning() then
		GraffitiWall.bindAll()
	end
	model:SetAttribute("collisionClosed", audit.passed)
	model:SetAttribute("collisionProbes", audit.probesTested)
	if not audit.passed then
		warn("[PerimeterBarrier] collision audit breaches: " .. table.concat(audit.breaches, "; "))
	end
	return parts, gates, model
end

return PerimeterBarrier
