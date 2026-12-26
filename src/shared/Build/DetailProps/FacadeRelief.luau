--!strict
--!native
-- FacadeRelief (2026-12-26 Scene 1 개편):
--   납작한 상자 실루엣을 깨는 건축적 깊이 요소.
--   * 기존에 모든 건물 모서리에 강제로 달던 어두운 갈색 CornerPilaster 를 기본 비활성화(spec.pilasters == true 일 때만).
--   * 대신 실제 한국 석재·판석 건물의 600mm 수평/수직 줄눈(PanelJoint), 깔끔한 지면 걸레받이(플린스),
--     층간 슬래브 그림자 줄눈, 파라펫 하단 물흐름 얼룩(노후 건물만), 파라펫 두겁석을 생성한다.
--   * roofCf 코핑은 Shophouse/FacadeDetail 과 겹치지 않게 깔끔하게 맞춘다.

local Shared = require(script.Parent.Shared)
local KitCommon = require(script.Parent.Parent.Kits.KitCommon)
local C = Shared.COLORS

local FacadeRelief = {}

export type WindowLayout = {
	columns: number,
	width: number,
	height: number,
	sill: number,
	startFloor: number?,
	span: number?,
}

export type FaceSpec = {
	width: number,
	height: number,
	floors: number,
	floorHeight: number,
	parapetHeight: number?,
	plinth: boolean?,
	plinthHeight: number?,
	openingSpan: number?,
	pilasters: boolean?, -- 기본 false (명시 시만 모서리 필라스터 생성)
	reveals: boolean?,
	panelJoints: boolean?, -- 판석/석재 건물 600mm~1200mm 수평 줄눈
	windows: WindowLayout?,
	stoneColor: Color3?,
	wallColor: Color3?,
}

local function buildingAncestor(inst: Instance?): Instance?
	local cur = inst
	while cur do
		if
			cur:GetAttribute("blockId") ~= nil
			or cur:GetAttribute("buildingType") ~= nil
			or cur:GetAttribute("roofType") ~= nil
		then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

function FacadeRelief.build(
	parent: Instance,
	cf: CFrame,
	spec: FaceSpec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	-- 아파트·대형 비아파트(Apartment.luau 생성)는 자체 PodiumBase/FloorBand/RoofCrown 을 가지므로 중복 생략
	local bldg = buildingAncestor(parent)
	if bldg and bldg:GetAttribute("buildingType") ~= nil then
		return KitCommon.result(nil, nil)
	end
	local c = Shared.begin(parent, "FacadeRelief", style, seed, lod, budget)
	local l = c.lod
	local rng = c.rng
	local W = spec.width
	local Ht = spec.height
	local floors = math.max(1, math.floor(spec.floors))
	local fh = spec.floorHeight
	local baseStone = spec.stoneColor
		or KitCommon.get(style, "stoneColor", Color3.fromRGB(132, 130, 126))
	local stoneW = Shared.w(c, KitCommon.jitter(baseStone, rng, 0.03), 0.35)

	-- 1) 플린스 (지면 화강석 걸레받이 — 얇고 깔끔한 0.38m 높이)
	if spec.plinth ~= false then
		local ph = spec.plinthHeight or 0.38
		local pd = 0.045
		local open = spec.openingSpan
		if open and open < W - 0.6 and l ~= "far" then
			local side = (W - open) / 2
			if Shared.room(c, 3) then
				for _, sx in { -1, 1 } do
					Shared.box(
						c,
						"Plinth",
						"BaseCourseStone",
						Vector3.new(side, ph, pd),
						cf * CFrame.new(sx * (W / 2 - side / 2), ph / 2 + 0.005, Shared.out(pd)),
						stoneW,
						Enum.Material.Granite
					)
				end
				Shared.box(
					c,
					"PlinthSill",
					"BaseCourseStone",
					Vector3.new(open, 0.09, 0.16),
					cf * CFrame.new(0, 0.05, Shared.out(0.16)),
					stoneW,
					Enum.Material.Granite
				)
			end
		elseif Shared.room(c, 1) then
			Shared.box(
				c,
				"Plinth",
				"BaseCourseStone",
				Vector3.new(W, if open then 0.09 else ph, pd),
				cf * CFrame.new(0, (if open then 0.09 else ph) / 2 + 0.005, Shared.out(pd)),
				stoneW,
				Enum.Material.Granite
			)
		end
	end

	-- 2) 모서리 기둥 (명시적으로 pilasters == true 인 건물만; 기본 꺼짐)
	local pilH = Ht + (spec.parapetHeight or 0)
	local pw, pdp = 0.36, 0.08
	if spec.pilasters == true and W >= 4 and Shared.room(c, 2) then
		local pilColor = spec.wallColor or KitCommon.get(style, "wallColor", stoneW)
		for _, sx in { -1, 1 } do
			Shared.box(
				c,
				"CornerPilaster",
				"Pilaster",
				Vector3.new(pw, pilH, pdp),
				cf * CFrame.new(sx * (W / 2 - pw / 2), pilH / 2, Shared.out(pdp)),
				pilColor:Lerp(Color3.new(0, 0, 0), 0.06),
				Enum.Material.Limestone
			)
		end
	end

	if l == "far" then
		return KitCommon.result(c.model, c.e)
	end

	-- 3) 슬래브 그림자 줄눈 (FloorBand 바로 아래 얇은 음영 띠)
	if spec.reveals ~= false and floors >= 2 then
		for f = 1, floors - 1 do
			if not Shared.room(c, 1) then
				break
			end
			Shared.box(
				c,
				"SlabReveal",
				"SlabReveal",
				Vector3.new(W - 0.04, 0.04, 0.015),
				cf * CFrame.new(0, f * fh - 0.12, Shared.out(0.015)),
				C.shadow,
				Enum.Material.Concrete,
				{ castShadow = false }
			)
		end
	end

	-- 4) 판석 줄눈 및 파라펫 얼룩은 히어로 건물(KitFacade.buildPanelJoints)에서만 처리해 파트 절감

	-- 5) 평면창 그림자 창틀 머리 + 물끊기 창턱 (WindowKit 이 없는 원경 건물 전용)
	local win = spec.windows
	if win then
		local cols = math.max(1, win.columns)
		local span = win.span or W * 0.75
		local per = if l == "near" then 2 else 1
		for f = win.startFloor or 2, floors do
			for i = 1, cols do
				if not Shared.room(c, per) then
					break
				end
				local x = -span / 2 + span * (i - 0.5) / cols
				local base = (f - 1) * fh + win.sill
				Shared.box(
					c,
					"DripSill",
					"DripSill",
					Vector3.new(win.width + 0.18, 0.045, 0.11),
					cf * CFrame.new(x, base - 0.025, Shared.out(0.11)),
					Shared.w(c, C.aluminum, 0.4),
					Enum.Material.Metal
				)
				if l == "near" then
					Shared.box(
						c,
						"WindowHeadShadow",
						"WindowShadowFrame",
						Vector3.new(win.width + 0.14, 0.10, 0.025),
						cf * CFrame.new(x, base + win.height + 0.06, Shared.out(0.025)),
						C.shadow,
						Enum.Material.Concrete,
						{ castShadow = false }
					)
				end
			end
		end
	end

	return KitCommon.result(c.model, c.e)
end

export type RoofSpec = {
	width: number,
	depth: number,
	parapetHeight: number?,
	parapetThickness: number?,
	front: string?,
	coping: boolean?,
	deckOffset: number?,
	tank: (boolean | string)?,
	antenna: (boolean | string)?,
}

local function want(v: any, rng: Random, p: number): boolean
	if v == true then
		return true
	elseif v == false then
		return false
	end
	return KitCommon.chance(rng, p)
end

function FacadeRelief.rooftop(
	parent: Instance,
	roofCf: CFrame,
	spec: RoofSpec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	-- 아파트·대형 비아파트(buildingType/RoofDeck 보유) 및 경사지붕 건물(PitchedRoof_*)은
	-- 자체 지붕·파라펫·크라운을 가지므로 FacadeRelief.rooftop 코핑/설비를 완전히 생략한다(허공 코핑 테두리 차단).
	local bldg = buildingAncestor(parent)
	if
		bldg
		and (
			bldg:GetAttribute("buildingType") ~= nil
			or bldg:FindFirstChild("RoofDeck") ~= nil
			or bldg:FindFirstChild("PitchedRoof_gable") ~= nil
			or bldg:FindFirstChild("PitchedRoof_hip") ~= nil
			or bldg:FindFirstChild("PitchedRoof_shed") ~= nil
		)
	then
		return KitCommon.result(nil, nil)
	end
	local c = Shared.begin(parent, "RoofRelief", style, seed, lod, budget)
	local l = c.lod
	local rng = c.rng
	local W, Dp = spec.width, spec.depth
	local attrPara = if bldg then bldg:GetAttribute("parapetHeight") else nil
	local ph = if type(attrPara) == "number" then attrPara else (spec.parapetHeight or 0.85)
	local pt = spec.parapetThickness or 0.28
	local fz = if spec.front == "north" then -1 else 1
	local hasTank = want(spec.tank, rng, 0.7)
	local hasAnt = want(spec.antenna, rng, 0.5)
	local antZ = if rng:NextNumber() < 0.5 then -1 else 1
	local cop = KitCommon.get(style, "copingColor", Color3.fromRGB(162, 162, 160))
	local deck = spec.deckOffset or 0.2
	local roofDeck = roofCf * CFrame.new(0, deck, 0)

	-- 1) 파라펫 두겁석(Shophouse 내측 정렬 파라펫 바로 위에 빈틈·모서리 Z-fighting 없이 밀착)
	if spec.coping ~= false and ph > 0 then
		local n = if l == "near" then 4 elseif l == "mid" then 2 else 1
		local cw = pt + 0.08
		local edges = {
			{ Vector3.new(W + 0.08, 0.06, cw), Vector3.new(0, 0, fz * (Dp / 2 - pt / 2)) },
			{ Vector3.new(W + 0.08, 0.06, cw), Vector3.new(0, 0, -fz * (Dp / 2 - pt / 2)) },
			{
				Vector3.new(cw, 0.055, math.max(0.4, Dp - 2 * cw)),
				Vector3.new(W / 2 - pt / 2, -0.002, 0),
			},
			{
				Vector3.new(cw, 0.055, math.max(0.4, Dp - 2 * cw)),
				Vector3.new(-W / 2 + pt / 2, -0.002, 0),
			},
		}
		for i = 1, n do
			if not Shared.room(c, 1) then
				break
			end
			local e = edges[i]
			Shared.box(
				c,
				"Coping",
				"Coping",
				e[1],
				roofCf * CFrame.new(e[2] + Vector3.new(0, ph + 0.03, 0)),
				cop,
				Enum.Material.Concrete
			)
		end
	end
	if l == "far" or W < 4 or Dp < 4 then
		return KitCommon.result(c.model, c.e)
	end

	local inX = W / 2 - pt - 0.8
	local inZ = Dp / 2 - pt - 0.8
	-- 2) 스테인리스 물탱크
	if hasTank then
		local tx, tz = -math.min(W * 0.28, inX - 0.1), -fz * math.min(Dp * 0.22, inZ - 0.1)
		local d, h = 1.05, 1.3
		local stl = Shared.w(c, C.stainless, 0.25)
		if l == "near" and Shared.room(c, 4) then
			Shared.box(
				c,
				"TankStand",
				"SteelFrame",
				Vector3.new(1.2, 0.3, 1.2),
				roofDeck * CFrame.new(tx, 0.155, tz),
				Shared.w(c, C.steel, 0.8),
				Enum.Material.Metal
			)
			Shared.box(
				c,
				"StainlessTank",
				"WaterTankSteel",
				Vector3.new(h, d, d),
				roofDeck * CFrame.new(tx, 0.31 + h / 2, tz) * KitCommon.UPRIGHT,
				stl,
				Enum.Material.Metal,
				{ shape = Enum.PartType.Cylinder, reflectance = 0.18 }
			)
			Shared.box(
				c,
				"TankLid",
				"WaterTankHatch",
				Vector3.new(0.08, 0.5, 0.5),
				roofDeck * CFrame.new(tx, 0.31 + h + 0.045, tz) * KitCommon.UPRIGHT,
				stl,
				Enum.Material.Metal,
				{ shape = Enum.PartType.Cylinder }
			)
			Shared.box(
				c,
				"TankOutlet",
				"Pipe",
				Vector3.new(0.6, 0.06, 0.06),
				roofDeck * CFrame.new(tx + d / 2 + 0.29, 0.45, tz),
				Shared.w(c, C.pvcGrey, 0.5),
				Enum.Material.SmoothPlastic,
				{ shape = Enum.PartType.Cylinder }
			)
		elseif l == "mid" and Shared.room(c, 1) then
			Shared.box(
				c,
				"StainlessTank",
				"WaterTankSteel",
				Vector3.new(h + 0.3, d, d),
				roofDeck * CFrame.new(tx, 0.01 + (h + 0.3) / 2, tz) * KitCommon.UPRIGHT,
				stl,
				Enum.Material.Metal,
				{ shape = Enum.PartType.Cylinder, reflectance = 0.18 }
			)
		end
	end

	-- 3) 구형 TV 안테나
	if hasAnt then
		local ax, az = -inX, antZ * inZ
		local metalCol = Shared.w(c, C.aluminum, 0.4)
		local mastH = 2.4
		if l == "near" and Shared.room(c, 5) then
			Shared.box(
				c,
				"AntennaMast",
				"AntennaMast",
				Vector3.new(mastH, 0.05, 0.05),
				roofDeck * CFrame.new(ax, mastH / 2 + 0.005, az) * KitCommon.UPRIGHT,
				metalCol,
				Enum.Material.Metal,
				{ shape = Enum.PartType.Cylinder }
			)
			Shared.box(
				c,
				"AntennaBoom",
				"AntennaElement",
				Vector3.new(1.4, 0.03, 0.03),
				roofDeck * CFrame.new(ax, mastH - 0.2, az) * CFrame.Angles(0, math.rad(90), 0),
				metalCol,
				Enum.Material.Metal,
				{ shape = Enum.PartType.Cylinder }
			)
			for k, len in { 0.95, 0.78, 0.6 } do
				Shared.box(
					c,
					"AntennaElement",
					"AntennaElement",
					Vector3.new(len, 0.02, 0.02),
					roofDeck * CFrame.new(ax, mastH - 0.2, az - 0.6 + (k - 1) * 0.55),
					metalCol,
					Enum.Material.Metal,
					{ shape = Enum.PartType.Cylinder }
				)
			end
		elseif l == "mid" and Shared.room(c, 1) then
			Shared.box(
				c,
				"AntennaMast",
				"AntennaMast",
				Vector3.new(mastH, 0.06, 0.06),
				roofDeck * CFrame.new(ax, mastH / 2 + 0.005, az) * KitCommon.UPRIGHT,
				metalCol,
				Enum.Material.Metal,
				{ shape = Enum.PartType.Cylinder }
			)
		end
	end

	return KitCommon.result(c.model, c.e)
end

return FacadeRelief
