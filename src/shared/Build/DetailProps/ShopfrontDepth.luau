--!strict
-- ShopfrontDepth: 1층 상가 전면에 깊이를 더하는 소품 (Shophouse 의 평면 유리·문·계단을 보완, 대체하지 않음).
--   * 들어간 출입구 문틀(포털: 좌우 측벽 + 상인방, 화강석 또는 스테인리스) → 문이 0.4m 안쪽에 있는 것처럼 보임
--   * 알루미늄/스테인리스 유리문 레일(상·하·중간 선틀) + 세로 푸시바(스탠드오프 포함)
--   * 화강석 출입 디딤판(기존 콘크리트 계단을 덮음) + 앞 모서리 논슬립 띠
--   * 롤셔터 하우징 박스 + 좌우 가이드 레일
--   * 접이식 천 차양(분홍·초록·남색·크림·버건디, 로드뷰 B47/B48/B56) — 카세트·천·앞드림·접이 팔
--   * 글자 없는 A형 입간판(일반 색 그래픽 판만, 상호·메뉴 글자 없음)
-- 프레임: cf = KitCommon.wallFrame(전면 벽 중심의 지면점, facing). 로컬 x=0 이 상가 유리 중심.
-- 클리어런스: spec.clearance(벽 앞 보도 여유, m) 안에서만 돌출. 차도·이웃 침범 금지.

local Shared = require(script.Parent.Shared)
local KitCommon = require(script.Parent.Parent.Kits.KitCommon)
local C = Shared.COLORS

local ShopfrontDepth = {}

export type Spec = {
	width: number, -- 전면 벽 길이(m)
	span: number?, -- 상가 유리 구간 폭(기본 width*0.8)
	glassTop: number?, -- 유리 상단 높이(기본 2.545, Shophouse Storefront)
	doorX: number?, -- 출입문 중심(로컬 x)
	doorWidth: number?, -- 기본 1.4
	doorHeight: number?, -- 기본 2.25
	doorBase: number?, -- 문 하단 높이(기본 0.12)
	doorDepth: number?, -- 기존 문 유리가 벽에서 나온 깊이(기본 0.19)
	clearance: number?, -- 벽 앞 보도 여유(m). 기본 1.5
	portal: boolean?,
	step: boolean?,
	shutter: boolean?,
	awning: (boolean | string)?, -- true | false | "auto"(기본, 60%)
	awningColor: Color3?,
	awningProjection: number?,
	units: number?, -- 차양 분할 수(1~3)
	aframe: (boolean | string)?, -- true | false | "auto"(기본, 35%)
}

local GRAPHIC = {
	Color3.fromRGB(236, 232, 220),
	Color3.fromRGB(232, 190, 60),
	Color3.fromRGB(176, 52, 44),
	Color3.fromRGB(40, 44, 42),
}

local function want(v: any, rng: Random, p: number): boolean
	if v == true then
		return true
	elseif v == false then
		return false
	end
	return KitCommon.chance(rng, p)
end

local function safeFinite(v: number?, fallback: number): number
	if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then
		return v
	end
	return fallback
end

function ShopfrontDepth.build(
	parent: Instance,
	cf: CFrame,
	spec: Spec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local c = Shared.begin(parent, "ShopfrontDepth", style, seed, lod, budget)
	local l = c.lod
	local rng = c.rng
	if l == "far" then
		return KitCommon.result(c.model, c.e)
	end
	local W = math.max(1.5, safeFinite(spec.width, 8))
	local span = math.clamp(safeFinite(spec.span, W * 0.8), 1.0, math.max(1.0, W - 0.2))
	local glassTop = math.clamp(safeFinite(spec.glassTop, 2.545), 2.1, 3.2)
	local doorW = math.clamp(safeFinite(spec.doorWidth, 1.4), 0.9, math.min(2.2, W - 0.4))
	local doorX =
		math.clamp(safeFinite(spec.doorX, 0), -(W / 2 - doorW / 2 - 0.2), W / 2 - doorW / 2 - 0.2)
	local doorH = math.clamp(safeFinite(spec.doorHeight, 2.25), 1.9, glassTop - 0.14)
	local doorBase = math.clamp(safeFinite(spec.doorBase, 0.12), 0, 0.3)
	local doorTop = doorBase + doorH
	local doorDepth = math.clamp(safeFinite(spec.doorDepth, 0.19), 0.1, 0.35)
	local clear = math.max(0, safeFinite(spec.clearance, 1.5))
	local G = Shared.GAP
	local near = l == "near"
	local buildingModel = parent.Parent
	local isPiloti = buildingModel ~= nil and buildingModel:FindFirstChild("PilotiSlab") ~= nil
	local hasCustomAwning = buildingModel ~= nil
		and buildingModel:GetAttribute("Scene1CustomAwning") == true
	local hasCustomAStand = buildingModel ~= nil
		and buildingModel:GetAttribute("Scene1CustomAStand") == true

	-- 결정 순서를 rng 소비 순서와 무관하게 고정 (lod 가 달라도 같은 차양 색·유무)
	local isStone = KitCommon.chance(rng, 0.55)
	local hasAwning = not isPiloti and not hasCustomAwning and want(spec.awning, rng, 0.45)
	local awningIdx = rng:NextInteger(1, #Shared.AWNING_COLORS)
	local hasAFrame = not isPiloti and not hasCustomAStand and want(spec.aframe, rng, 0.25)
	local aSide = if rng:NextNumber() < 0.5 then -1 else 1
	local aGraphic = GRAPHIC[rng:NextInteger(1, #GRAPHIC)]

	local jambCol = if isStone
		then Shared.w(c, KitCommon.jitter(C.granite, rng, 0.06))
		else Shared.w(c, C.stainless, 0.4)
	local jambMat = if isStone then Enum.Material.Granite else Enum.Material.Metal

	-- 1) 들어간 출입구 포털 (좌우 측벽 + 상인방; 셔터박스 하단 아래로 제한해 겹침 방지)
	local sbH, sbD = 0.14, 0.14
	local sbBottom = glassTop - sbH
	local portalD = math.min(spec.clearance and clear - 0.1 or 0.36, 0.36)
	if not isPiloti and spec.portal ~= false and portalD >= 0.2 and Shared.room(c, 3) then
		local jw = 0.18
		local headTop = math.min(sbBottom - 0.01, doorTop + 0.12)
		for _, sx in { -1, 1 } do
			Shared.box(
				c,
				"PortalJamb",
				"ShopPortalJamb",
				Vector3.new(jw, headTop, portalD),
				cf * CFrame.new(doorX + sx * (doorW / 2 + jw / 2), headTop / 2, Shared.out(portalD)),
				jambCol,
				jambMat
			)
		end
		local hh = math.max(0.06, headTop - doorTop)
		Shared.box(
			c,
			"PortalHead",
			"ShopPortalHead",
			Vector3.new(doorW + 2 * jw, hh, portalD),
			cf * CFrame.new(doorX, headTop - hh / 2, Shared.out(portalD)),
			jambCol,
			jambMat
		)
	end

	-- 2) 화강석 디딤판 (기존 EntranceStep 0.14m 를 덮도록 0.17m)
	local stepD = math.min(0.68, clear - 0.2)
	local stepW = doorW + 0.64
	if not isPiloti and spec.step ~= false and stepD >= 0.3 and Shared.room(c, 1) then
		Shared.box(
			c,
			"EntranceThreshold",
			"EntranceThreshold",
			Vector3.new(stepW, 0.17, stepD),
			cf * CFrame.new(doorX, 0.085, Shared.out(stepD)),
			Shared.w(c, C.graniteLight, 0.6),
			Enum.Material.Granite,
			{ castShadow = false }
		)
	end

	-- 3) 롤셔터 하우징 박스 (간판 하단 2.55m 아래에 밀착해 포털·간판과 겹치지 않게)
	if not isPiloti and spec.shutter ~= false and Shared.room(c, 1) then
		Shared.box(
			c,
			"RollShutterBox",
			"RollShutterBox",
			Vector3.new(span + 0.10, sbH, sbD),
			cf * CFrame.new(0, sbBottom + sbH / 2, Shared.out(sbD)),
			Shared.w(c, C.aluminum, 0.7),
			Enum.Material.Metal,
			{ castShadow = false }
		)
	end

	-- 4) 접이식 천 차양 (분할 units, 간판 하단 2.55m 아래에 확실한 여유를 두어 간판 가림 방지)
	local proj = math.min(safeFinite(spec.awningProjection, 1.0), clear - 0.25)
	if hasAwning and proj >= 0.5 then
		local units = math.clamp(spec.units or math.floor(span / 3.2 + 0.5), 1, 3)
		local segW = span / units - 0.08
		local top = math.min(sbBottom, 2.40)
		local drop = 0.32
		local z0 = -(G + sbD + 0.03)
		local per = if near then 5 else 2
		for u = 1, units do
			if not Shared.room(c, per) then
				break
			end
			local x = -span / 2 + span * (u - 0.5) / units
			local col = spec.awningColor
				or Shared.AWNING_COLORS[((awningIdx + u - 2) % #Shared.AWNING_COLORS) + 1]
			local fab = Shared.w(c, col, 0.5)
			Shared.beam(
				c,
				"AwningFabric",
				"AwningFabric",
				cf,
				Vector3.new(x, top, z0),
				Vector3.new(x, top - drop, z0 - proj),
				segW,
				0.03,
				fab,
				Enum.Material.Fabric
			)
			Shared.box(
				c,
				"AwningValance",
				"AwningValance",
				Vector3.new(segW, 0.2, 0.025),
				cf * CFrame.new(x, top - drop - 0.1, z0 - proj - 0.02),
				KitCommon.mix(fab, Color3.new(0, 0, 0), 0.12),
				Enum.Material.Fabric,
				{ castShadow = false }
			)
			if near then
				Shared.box(
					c,
					"AwningCassette",
					"AwningCassette",
					Vector3.new(segW + 0.04, 0.10, 0.11),
					cf * CFrame.new(x, top + 0.055, z0 - 0.055),
					Shared.w(c, C.aluminum, 0.6),
					Enum.Material.Metal,
					{ castShadow = false }
				)
				for _, sx in { -1, 1 } do
					local ax = x + sx * (segW / 2 - 0.15)
					Shared.beam(
						c,
						"AwningArm",
						"AwningArm",
						cf,
						Vector3.new(ax, top - 0.52, -(G + 0.02)),
						Vector3.new(ax, top - drop - 0.04, z0 - proj + 0.06),
						0.035,
						0.035,
						C.aluminum,
						Enum.Material.Metal,
						{ castShadow = false }
					)
				end
			end
		end
	end

	if near and not isPiloti then
		-- 5) 유리문 레일 (기존 EntranceDoorGlass 앞, z > doorDepth + GAP)
		local rz = -(doorDepth + G + 0.015)
		if Shared.room(c, 3) then
			local st = Shared.w(c, C.stainless, 0.4)
			Shared.box(
				c,
				"DoorTopRail",
				"DoorRail",
				Vector3.new(doorW - 0.1, 0.08, 0.03),
				cf * CFrame.new(doorX, doorTop - 0.16, rz),
				st,
				Enum.Material.Metal,
				{ castShadow = false }
			)
			Shared.box(
				c,
				"DoorKickRail",
				"DoorRail",
				Vector3.new(doorW - 0.1, 0.2, 0.03),
				cf * CFrame.new(doorX, doorBase + 0.16, rz),
				st,
				Enum.Material.Metal,
				{ castShadow = false }
			)
			Shared.box(
				c,
				"DoorMeetingStile",
				"DoorRail",
				Vector3.new(0.05, doorH - 0.5, 0.03),
				cf * CFrame.new(doorX, doorBase + doorH / 2, rz),
				st,
				Enum.Material.Metal,
				{ castShadow = false }
			)
		end
		-- 6) 세로 푸시바 2개 (기존 Shophouse 단순 손잡이와 겹치지 않도록 교체)
		if buildingModel ~= nil and Shared.room(c, 6) then
			for _, child in buildingModel:GetChildren() do
				if child:IsA("BasePart") and child.Name == "EntranceHandle" then
					child:Destroy()
				end
			end
		end
		local bz = -(doorDepth + G + 0.11)
		for _, sx in { -1, 1 } do
			if Shared.room(c, 3) then
				local bx = doorX + sx * 0.14
				Shared.box(
					c,
					"DoorPushBar",
					"DoorPushBar",
					Vector3.new(1.0, 0.035, 0.035),
					cf * CFrame.new(bx, 1.12, bz) * KitCommon.UPRIGHT,
					C.stainless,
					Enum.Material.Metal,
					{ shape = Enum.PartType.Cylinder, castShadow = false }
				)
				for _, sy in { -0.42, 0.42 } do
					Shared.box(
						c,
						"DoorPushBarStandoff",
						"DoorStandoff",
						Vector3.new(0.09, 0.022, 0.022),
						cf
							* CFrame.new(bx, 1.12 + sy, bz + 0.055)
							* CFrame.Angles(0, math.rad(90), 0),
						C.stainless,
						Enum.Material.Metal,
						{ shape = Enum.PartType.Cylinder, castShadow = false }
					)
				end
			end
		end
		-- 7) 셔터 가이드 레일
		if spec.shutter ~= false and Shared.room(c, 2) then
			for _, sx in { -1, 1 } do
				Shared.box(
					c,
					"RollShutterGuide",
					"RollShutterGuide",
					Vector3.new(0.07, sbBottom - 0.02, 0.09),
					cf
						* CFrame.new(
							sx * (span / 2 + 0.03),
							(sbBottom - 0.02) / 2 + 0.01,
							Shared.out(0.09)
						),
					Shared.w(c, C.aluminum, 0.8),
					Enum.Material.Metal,
					{ castShadow = false }
				)
			end
		end
		-- 8) 디딤판 논슬립 띠
		if spec.step ~= false and stepD >= 0.3 and Shared.room(c, 1) then
			Shared.box(
				c,
				"ThresholdNosing",
				"ThresholdNosing",
				Vector3.new(stepW - 0.02, 0.02, 0.06),
				cf * CFrame.new(doorX, 0.18, -(G + stepD - 0.04)),
				C.graniteDark,
				Enum.Material.Slate,
				{ castShadow = false }
			)
		end
		-- 9) 글자 없는 A형 입간판 (보도 여유 1.8m 이상일 때만, 벽 길이 안쪽)
		if hasAFrame and clear >= 1.8 and Shared.room(c, 3) then
			local ax = math.clamp(doorX + aSide * (doorW / 2 + 0.9), -W / 2 + 0.5, W / 2 - 0.5)
			local zc = -(G + math.min(clear - 0.55, 1.5))
			local frameCol = if aGraphic == GRAPHIC[4]
				then Color3.fromRGB(200, 200, 196)
				else Color3.fromRGB(34, 34, 36)
			Shared.beam(
				c,
				"AFrameBoardFront",
				"AFrameBoard",
				cf,
				Vector3.new(ax, 0.95, zc),
				Vector3.new(ax, 0.01, zc - 0.3),
				0.56,
				0.03,
				frameCol,
				Enum.Material.SmoothPlastic,
				{ castShadow = false }
			)
			Shared.beam(
				c,
				"AFrameBoardBack",
				"AFrameBoard",
				cf,
				Vector3.new(ax, 0.95, zc),
				Vector3.new(ax, 0.01, zc + 0.3),
				0.56,
				0.03,
				frameCol,
				Enum.Material.SmoothPlastic,
				{ castShadow = false }
			)
			-- 앞판 바깥면에 글자 없는 색 그래픽 판 (판 법선 방향으로 0.025m)
			local p0, p1 = Vector3.new(ax, 0.86, zc - 0.03), Vector3.new(ax, 0.12, zc - 0.264)
			local dir = (p1 - p0).Unit
			local n = Vector3.new(0, -dir.Z, dir.Y) * 0.025
			Shared.beam(
				c,
				"AFrameGraphic",
				"AFrameGraphic",
				cf,
				p0 + n,
				p1 + n,
				0.44,
				0.01,
				aGraphic,
				Enum.Material.SmoothPlastic,
				{ castShadow = false }
			)
		end
	end

	return KitCommon.result(c.model, c.e)
end

return ShopfrontDepth
