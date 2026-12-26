--!strict
--!native
-- 발코니 키트 (2026-12-26 owner_review_1 개편):
--   한국 아파트 세대별 발코니(확장형 새시 + 세대간·거실/침실 벽기둥 분할 + 단지별 기단/액센트 도장) + 상가주택 소형 발코니.
--   기존의 "전폭 단일 파란 유리판"을 없애고 세대당 거실·안방 사이의 불투명 도장 벽기둥(BalconyMidPier)과
--   어두운 실내 배면(BalconyStackBack)을 넣어 실제 한국 아파트 발코니 리듬을 재현한다.
--
-- 프레임 규약: cf = 발코니가 붙는 외벽면 위, 발코니 바닥(슬래브 윗면) 높이, 발코니 폭 중앙.
--             LookVector = 바깥 법선(로컬 -Z). 발코니는 로컬 -Z 로 depth 만큼 돌출한다.
--
-- BalconyKit.unit  : 세대 1개 × 층 1개. 상가주택·빌라·근경 강조용. near ≈ 10~16 파트.
-- BalconyKit.stack : 아파트 입면 전체(세대 × 층). 창 한 칸마다 FlatModules 복제 2파트.
--
-- kind: "expanded"(확장형: 하부 스팬드럴 + 전면 새시) | "open"(개방형 난간) | "shophouse"(소형 철제 난간)
-- railing: "glass" | "metal" | "concrete" (open/shophouse 에서 사용)

local FlatModules = require(script.Parent.FlatModules)
local KitCommon = require(script.Parent.KitCommon)

local BalconyKit = {}

export type BalconySpec = {
	width: number,
	depth: number?,
	floorHeight: number?,
	kind: ("expanded" | "open" | "shophouse")?,
	railing: ("glass" | "metal" | "concrete")?,
	partitionLeft: boolean?,
	partitionRight: boolean?,
	slabThickness: number?,
	sashCols: number?,
	acLouver: ("left" | "right")?,
	parapetHeight: number?,
	balusters: boolean?,
}

local DEFAULTS = {
	wallColor = Color3.fromRGB(234, 232, 226),
	slabColor = Color3.fromRGB(222, 220, 214),
	accentColor = Color3.fromRGB(186, 174, 158),
	sashColor = Color3.fromRGB(238, 238, 234),
	glassColor = Color3.fromRGB(124, 148, 168),
	railColor = Color3.fromRGB(68, 72, 76),
	louverColor = Color3.fromRGB(206, 208, 208),
}

local function daylightGlass(tint: Color3): Color3
	local _, _, v = tint:ToHSV()
	if v < 0.45 or v > 0.72 then
		return tint:Lerp(DEFAULTS.glassColor, 0.72)
	end
	return tint:Lerp(DEFAULTS.glassColor, 0.35)
end

local function col(style: any, key: string, w: number): Color3
	return KitCommon.weather(KitCommon.get(style, key, (DEFAULTS :: any)[key]), w)
end

-- 난간(개방형·상가) 앞면 + 옵션 측면. y0 = 슬래브 윗면, z0 = 난간 앞면 z.
local function railing(
	e: KitCommon.Emitter,
	cf: CFrame,
	w: number,
	z0: number,
	kind: string,
	style: any,
	wx: number,
	nearDetail: boolean,
	balusters: boolean
)
	local railH = 1.1
	local railColor = col(style, "railColor", wx)
	if kind == "concrete" then
		KitCommon.add(e, {
			name = "BalconyParapet",
			size = Vector3.new(w, railH, 0.15),
			cf = cf * CFrame.new(0, railH / 2, z0 + 0.075),
			color = col(style, "wallColor", wx),
			role = "BalconySpandrel",
			material = Enum.Material.Plaster,
			weathering = wx,
		})
		if nearDetail then
			KitCommon.add(e, {
				name = "BalconyParapetCoping",
				size = Vector3.new(w + 0.04, 0.05, 0.2),
				cf = cf * CFrame.new(0, railH + 0.025, z0 + 0.075),
				color = col(style, "slabColor", wx),
				role = "Coping",
				material = Enum.Material.Slate,
			})
		end
		return
	end
	-- 상부 난간대
	KitCommon.add(e, {
		name = "RailingTopRail",
		size = Vector3.new(w, 0.05, 0.07),
		cf = cf * CFrame.new(0, railH - 0.025, z0 + 0.035),
		color = railColor,
		role = "RailingTopRail",
		material = Enum.Material.Metal,
		castShadow = false,
	})
	if kind == "glass" then
		KitCommon.add(e, {
			name = "RailingGlass",
			size = Vector3.new(w - 0.08, railH - 0.15, 0.02),
			cf = cf * CFrame.new(0, (railH - 0.15) / 2 + 0.08, z0 + 0.04),
			color = Color3.fromRGB(150, 176, 180),
			role = "RailingGlass",
			material = Enum.Material.Glass,
			transparency = 0.55,
			reflectance = 0.15,
			castShadow = false,
		})
	else
		-- 철제: 하부 난간대 + (near 이고 balusters 면) 실제 살대, 아니면 반투명 살대 패널(Role 로 재질 지정)
		KitCommon.add(e, {
			name = "RailingBottomRail",
			size = Vector3.new(w, 0.04, 0.04),
			cf = cf * CFrame.new(0, 0.12, z0 + 0.035),
			color = railColor,
			role = "RailingRail",
			material = Enum.Material.Metal,
			castShadow = false,
		})
		if nearDetail and balusters then
			local n = math.clamp(math.floor(w / 0.2), 3, 16)
			for i = 1, n do
				KitCommon.add(e, {
					name = string.format("RailingBaluster_%d", i),
					size = Vector3.new(0.02, railH - 0.17, 0.02),
					cf = cf * CFrame.new(
						-w / 2 + w * (i - 0.5) / n,
						0.14 + (railH - 0.17) / 2,
						z0 + 0.035
					),
					color = railColor,
					role = "RailingBaluster",
					material = Enum.Material.Metal,
					castShadow = false,
				})
			end
		else
			KitCommon.add(e, {
				name = "RailingInfill",
				size = Vector3.new(w - 0.04, railH - 0.2, 0.012),
				cf = cf * CFrame.new(0, 0.14 + (railH - 0.2) / 2, z0 + 0.035),
				color = railColor,
				role = "RailingInfillBars",
				material = Enum.Material.Metal,
				transparency = 0.45,
				castShadow = false,
			})
		end
	end
	if nearDetail then
		for i, sx in { -1, 1 } do
			KitCommon.add(e, {
				name = string.format("RailingPost_%d", i),
				size = Vector3.new(0.05, railH, 0.05),
				cf = cf * CFrame.new(sx * (w / 2 - 0.025), railH / 2, z0 + 0.035),
				color = railColor,
				role = "RailingPost",
				material = Enum.Material.Metal,
			})
		end
	end
end

-- 세대 1개 × 층 1개.
function BalconyKit.unit(
	parent: Instance,
	cf: CFrame,
	spec: BalconySpec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local model = KitCommon.newModel(parent, "Balcony", "BalconyKit", l)
	local e = KitCommon.emitter(model, l, budget)
	local wx = KitCommon.pickWeathering(style, rng)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)

	local kind = spec.kind or "expanded"
	local w = spec.width
	local d = spec.depth or (if kind == "shophouse" then 0.8 else 1.3)
	local fh = spec.floorHeight or 2.8
	local st = spec.slabThickness or (if kind == "shophouse" then 0.15 else 0.2)
	local near = l == "near"
	local z0 = -d -- 발코니 앞면

	-- 1) 슬래브 (앞 모서리가 층간 띠 역할)
	KitCommon.add(e, {
		name = "BalconySlab",
		size = Vector3.new(w, st, d),
		cf = cf * CFrame.new(0, -st / 2, -d / 2),
		color = col(style, "slabColor", wx),
		role = "BalconySlab",
		material = Enum.Material.Concrete,
		weathering = wx,
	})
	if l == "far" then
		return KitCommon.result(model, e)
	end

	if kind == "expanded" then
		local ph = spec.parapetHeight or 0.9
		local sashCols = spec.sashCols or math.max(2, math.floor(w / 1.4 + 0.5))
		local glassZ = z0 + 0.12
		local glassH = fh - st - ph - 0.05 - 0.07
		local glassY = ph + 0.05 + glassH / 2
		local louverW = if spec.acLouver then math.min(0.9, w * 0.3) else 0
		local louverX = if spec.acLouver == "left"
			then -w / 2 + louverW / 2
			else w / 2 - louverW / 2
		local glassW = w - louverW
		local glassX = if spec.acLouver == "left"
			then louverW / 2
			elseif spec.acLouver == "right" then -louverW / 2
			else 0
		local glass = daylightGlass(KitCommon.get(style, "glassColor", DEFAULTS.glassColor))

		-- 2) 하부 스팬드럴 벽
		KitCommon.add(e, {
			name = "BalconySpandrel",
			size = Vector3.new(w, ph, 0.15),
			cf = cf * CFrame.new(0, ph / 2, z0 + 0.075),
			color = col(style, "wallColor", wx),
			role = "BalconySpandrel",
			material = Enum.Material.Plaster,
			weathering = wx,
		})
		-- 3) 새시 유리 + 중명도 주간 커튼/실내 배면
		KitCommon.add(e, {
			name = "BalconyRoomBack",
			size = Vector3.new(glassW, glassH, 0.01),
			cf = cf * CFrame.new(glassX, glassY, glassZ + 0.014),
			color = Color3.fromRGB(126, 124, 118),
			role = "InteriorBacking",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
		KitCommon.add(e, {
			name = "BalconySashGlass",
			size = Vector3.new(glassW, glassH, 0.016),
			cf = cf * CFrame.new(glassX, glassY, glassZ),
			color = glass,
			role = "WindowGlass",
			material = Enum.Material.Glass,
			transparency = 0.36,
			reflectance = 0.42,
			castShadow = false,
		})
		if near then
			local sash = col(style, "sashColor", wx * 0.5)
			-- 4) 새시 하부틀(스팬드럴 위 창대) + 상부틀
			KitCommon.add(e, {
				name = "BalconySashSill",
				size = Vector3.new(w, 0.05, 0.22),
				cf = cf * CFrame.new(0, ph + 0.025, z0 + 0.1),
				color = sash,
				role = "WindowFrame",
			})
			KitCommon.add(e, {
				name = "BalconySashHead",
				size = Vector3.new(w, 0.07, 0.12),
				cf = cf * CFrame.new(0, fh - st - 0.035, glassZ - 0.03),
				color = sash,
				role = "WindowFrame",
			})
			-- 5) 새시 세로살 (미서기 겹침살은 굵게, 앞뒤 엇갈림)
			for c = 1, sashCols - 1 do
				local x = glassX - glassW / 2 + glassW * c / sashCols
				local meeting = c % 2 == 1
				KitCommon.add(e, {
					name = string.format("BalconySashMullion_%d", c),
					size = Vector3.new(if meeting then 0.075 else 0.05, glassH, 0.09),
					cf = cf * CFrame.new(x, glassY, glassZ - (if meeting then 0.05 else 0.035)),
					color = sash,
					role = "WindowFrame",
					castShadow = false,
				})
			end
			-- 6) 안전 난간대 (유리 앞 1.2m)
			KitCommon.add(e, {
				name = "BalconySafetyRail",
				size = Vector3.new(glassW - 0.1, 0.04, 0.04),
				cf = cf * CFrame.new(glassX, 1.2, glassZ - 0.09),
				color = col(style, "railColor", wx),
				role = "RailingTopRail",
				material = Enum.Material.Metal,
				castShadow = false,
			})
		end
		-- 7) 실외기실 루버
		if spec.acLouver then
			KitCommon.add(e, {
				name = "BalconyACLouver",
				size = Vector3.new(louverW, glassH + 0.05, 0.05),
				cf = cf * CFrame.new(louverX, glassY - 0.025, glassZ - 0.01),
				color = col(style, "louverColor", wx),
				role = "ACLouver",
				material = Enum.Material.Metal,
			})
		end
	else
		local railKind = spec.railing or (if kind == "shophouse" then "metal" else "glass")
		railing(
			e,
			cf,
			w,
			z0,
			railKind,
			style,
			wx,
			near,
			spec.balusters == true or kind == "shophouse"
		)
		-- 상가 소형 발코니: 양 측면 난간
		if kind == "shophouse" and near then
			for i, sx in { -1, 1 } do
				KitCommon.add(e, {
					name = string.format("RailingSideTop_%d", i),
					size = Vector3.new(0.05, 0.05, d),
					cf = cf * CFrame.new(sx * (w / 2 - 0.025), 1.075, -d / 2),
					color = col(style, "railColor", wx),
					role = "RailingTopRail",
					material = Enum.Material.Metal,
				})
				KitCommon.add(e, {
					name = string.format("RailingSideInfill_%d", i),
					size = Vector3.new(0.012, 0.9, d - 0.06),
					cf = cf * CFrame.new(sx * (w / 2 - 0.025), 0.14 + 0.45, -d / 2),
					color = col(style, "railColor", wx),
					role = "RailingInfillBars",
					material = Enum.Material.Metal,
					transparency = 0.45,
					castShadow = false,
				})
			end
		end
	end

	-- 8) 세대 경계 벽(내화 칸막이 겸 날개벽)
	local defaultPartition = kind ~= "shophouse"
	for i, sx in { -1, 1 } do
		local want = if sx < 0 then spec.partitionLeft else spec.partitionRight
		if want == nil then
			want = defaultPartition
		end
		if want then
			KitCommon.add(e, {
				name = string.format("BalconyPartition_%d", i),
				size = Vector3.new(0.18, fh, d + 0.02),
				cf = cf * CFrame.new(sx * (w / 2 + 0.09), fh / 2 - st, -d / 2 - 0.01),
				color = col(style, "wallColor", wx),
				role = "BalconyPartition",
				material = Enum.Material.Plaster,
				weathering = wx,
			})
		end
	end
	return KitCommon.result(model, e)
end

-- 아파트 입면 전체. cf = 입면 하단(지면) 중앙 벽 프레임.
-- 세대마다 흰 날개벽으로 나누고, 그 사이를 폭 3.3~4.4m 창 칸(FlatModules)으로 채운다.
-- spec: { units, unitWidth, depth?, floors, floorHeight?, acDensity? }
function BalconyKit.stack(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod)
	local model = KitCommon.newModel(parent, "BalconyStack", "BalconyKit", l)
	local e = KitCommon.emitter(model, l, nil)
	local wx = KitCommon.pickWeathering(style, rng)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)

	local units: number = spec.units or 2
	local uw: number = spec.unitWidth or 6
	local W = units * uw
	local d: number = spec.depth or 1.35
	local fh: number = spec.floorHeight or 2.8
	local floors: number = spec.floors or 5
	local acDensity: number = spec.acDensity or 0.3
	local H = floors * fh
	local wallCol = col(style, "wallColor", wx * 0.25)
	local finW, pierW = 0.62, 0.42

	local function wall(name: string, x: number, w: number, depth: number)
		KitCommon.add(e, {
			name = name,
			size = Vector3.new(w, H, depth),
			cf = cf * CFrame.new(x, H / 2, -d + depth / 2 - 0.06),
			color = wallCol,
			role = "WallDryvit",
			material = Enum.Material.Plaster,
			weathering = wx,
		})
	end

	for u = 0, units do
		local x = -W / 2 + u * uw
		wall(
			"BalconyPartition_" .. u,
			math.clamp(x, -W / 2 + finW / 2, W / 2 - finW / 2),
			finW,
			d + 0.06
		)
		if u < units then
			KitCommon.add(e, {
				name = "BalconyDownpipe_" .. u,
				size = Vector3.new(H - 0.2, 0.11, 0.11),
				cf = cf
					* CFrame.new(x + (if u == 0 then finW else finW / 2) + 0.08, H / 2, -d + 0.02)
					* CFrame.Angles(0, 0, math.rad(90)),
				color = Color3.fromRGB(216, 218, 216),
				role = "DrainPipe",
				material = Enum.Material.Metal,
				shape = Enum.PartType.Cylinder,
				castShadow = false,
			})
		end
	end

	local bays = math.max(1, math.floor((uw - finW) / 3.9 + 0.5))
	local bayW = (uw - finW - (bays - 1) * pierW) / bays
	local sx, sy = bayW / FlatModules.BALCONY_W, fh / FlatModules.FLOOR_H
	for u = 1, units do
		local left = -W / 2 + (u - 1) * uw + finW / 2
		for b = 1, bays do
			local x = left + (b - 0.5) * bayW + (b - 1) * pierW
			if b < bays then
				wall(
					string.format("BalconyMidPier_%d_%d", u, b),
					x + (bayW + pierW) / 2,
					pierW,
					0.34
				)
			end
			-- 같은 세로줄은 같은 평면이다: 새시 짝 수는 줄마다, 유리 상태는 집마다 다르다.
			local panes = if b % 2 == 1 then 3 else 2
			local frame = FlatModules.balconyFrame(panes)
			for f = 1, floors do
				local at = cf * CFrame.new(x, (f - 1) * fh + 0.02, -d)
				table.insert(e.parts, FlatModules.place(frame, model, at, sx, sy))
				local glass = FlatModules.balconyPanes(
					panes,
					rng:NextInteger(1, FlatModules.BALCONY_VARIANTS)
				)
				table.insert(e.parts, FlatModules.place(glass, model, at, sx, sy))
				if f > 1 and rng:NextNumber() < acDensity then
					local acX = (rng:NextInteger(0, 1) * 2 - 1) * (bayW / 2 - 0.62)
					table.insert(
						e.parts,
						FlatModules.place(
							FlatModules.acUnit(),
							model,
							at * CFrame.new(acX, 0, 0),
							1,
							1
						)
					)
				end
			end
		end
	end

	KitCommon.add(e, {
		name = "BalconyStackRoofSlab",
		size = Vector3.new(W - 0.02, 0.22, d + 0.08),
		cf = cf * CFrame.new(0, H - 0.09, -(d + 0.08) / 2),
		color = col(style, "slabColor", wx * 0.25),
		role = "BalconySlab",
		material = Enum.Material.Concrete,
	})
	return KitCommon.result(model, e)
end

return BalconyKit
