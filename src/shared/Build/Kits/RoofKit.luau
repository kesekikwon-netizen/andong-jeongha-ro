--!strict
--!native
-- 지붕 키트 (2026-12-26 Scene 1 개편):
--   평지붕(파라펫 + 두겁석 + 우레탄 방수 바닥) / 박공·모임·외쪽 경사지붕(진짜 Wedge 쐐기, 계단식 상자 금지) /
--   아스팔트 슁글(RoofShingles)·기와(ClayRoofTiles)·금속 골강판(Metal) / 옥탑방.
--
-- 프레임 규약
--   flat / pitched : cf = 지붕 바닥면(몸통 윗면) 중앙. 로컬 X = width, Z = depth. (KitCommon.flatFrame)
--   rooftopRoom    : cf = 옥탑방 바닥 중앙, LookVector = 출입문 쪽.

local KitCommon = require(script.Parent.KitCommon)
local WindowKit = require(script.Parent.WindowKit)

local RoofKit = {}

local CORNER_APEX = Vector2.new(1, -1) -- (x, z) 부호

export type FlatRoofSpec = {
	width: number,
	depth: number,
	parapetHeight: number?,
	parapetThickness: number?,
	coping: boolean?,
	deck: ("green" | "gray" | "none")?,
	drains: boolean?,
}

export type PitchedRoofSpec = {
	width: number,
	depth: number,
	kind: ("gable" | "hip" | "shed")?,
	pitchDeg: number?,
	overhang: number?,
	gableOverhang: number?,
	material: ("metal" | "tile" | "shingle")?,
	ridgeAxis: ("x" | "z")?,
	ribs: boolean?,
	gutters: boolean?,
	highSide: ("back" | "front")?,
}

local ROOF_COLORS = {
	metal = Color3.fromRGB(74, 108, 146),
	tile = Color3.fromRGB(132, 68, 56),
	shingle = Color3.fromRGB(152, 68, 52),
}
local ROOF_MATERIALS = {
	metal = Enum.Material.Metal,
	tile = Enum.Material.ClayRoofTiles,
	shingle = Enum.Material.RoofShingles,
}

local function c(style: any, key: string, default: Color3, w: number): Color3
	return KitCommon.weather(KitCommon.get(style, key, default), w * 0.5)
end

-- ── 평지붕 ───────────────────────────────────────────────
function RoofKit.flat(
	parent: Instance,
	cf: CFrame,
	spec: FlatRoofSpec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local model = KitCommon.newModel(parent, "FlatRoof", "RoofKit", l)
	local e = KitCommon.emitter(model, l, budget)
	local wx = KitCommon.pickWeathering(style, rng)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)

	local W, D = spec.width, spec.depth
	local ph = spec.parapetHeight or 0.9
	local T = spec.parapetThickness or 0.2
	local wall = c(style, "wallColor", Color3.fromRGB(224, 218, 206), wx)

	local sides = {
		{ "ParapetFront", Vector3.new(W, ph, T), Vector3.new(0, ph / 2, D / 2 - T / 2) },
		{ "ParapetBack", Vector3.new(W, ph, T), Vector3.new(0, ph / 2, -D / 2 + T / 2) },
		{ "ParapetLeft", Vector3.new(T, ph, D - 2 * T), Vector3.new(-W / 2 + T / 2, ph / 2, 0) },
		{ "ParapetRight", Vector3.new(T, ph, D - 2 * T), Vector3.new(W / 2 - T / 2, ph / 2, 0) },
	}
	for _, s in sides do
		KitCommon.add(e, {
			name = s[1] :: string,
			size = s[2] :: Vector3,
			cf = cf * CFrame.new(s[3] :: Vector3),
			color = wall,
			role = "Parapet",
			material = Enum.Material.Plaster,
			weathering = wx,
		})
	end
	if l == "far" then
		return KitCommon.result(model, e)
	end

	local deck = spec.deck or (if rng:NextNumber() < 0.7 then "green" else "gray")
	if deck ~= "none" then
		local deckColor = if deck == "green"
			then Color3.fromRGB(92, 134, 102)
			else Color3.fromRGB(142, 144, 142)
		KitCommon.add(e, {
			name = "RoofDeck",
			size = Vector3.new(W - 2 * T, 0.02, D - 2 * T),
			cf = cf * CFrame.new(0, 0.01, 0),
			color = KitCommon.weather(deckColor, wx * 0.7),
			role = if deck == "green" then "RoofDeckUrethane" else "RoofDeckSheet",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
			weathering = wx,
		})
	end
	if l == "mid" then
		return KitCommon.result(model, e)
	end

	if spec.coping ~= false then
		local cp = c(style, "copingColor", Color3.fromRGB(186, 184, 178), wx)
		local cw = T + 0.06
		local copings = {
			{
				"CopingFront",
				Vector3.new(W + 0.06, 0.06, cw),
				Vector3.new(0, ph + 0.03, D / 2 - T / 2),
			},
			{
				"CopingBack",
				Vector3.new(W + 0.06, 0.06, cw),
				Vector3.new(0, ph + 0.03, -D / 2 + T / 2),
			},
			{
				"CopingLeft",
				Vector3.new(cw, 0.06, D - 2 * T - 0.06),
				Vector3.new(-W / 2 + T / 2, ph + 0.03, 0),
			},
			{
				"CopingRight",
				Vector3.new(cw, 0.06, D - 2 * T - 0.06),
				Vector3.new(W / 2 - T / 2, ph + 0.03, 0),
			},
		}
		for _, s in copings do
			KitCommon.add(e, {
				name = s[1] :: string,
				size = s[2] :: Vector3,
				cf = cf * CFrame.new(s[3] :: Vector3),
				color = cp,
				role = "Coping",
				material = Enum.Material.Concrete,
			})
		end
	end
	if spec.drains ~= false then
		for i, sx in { -1, 1 } do
			KitCommon.add(e, {
				name = string.format("RoofDrain_%d", i),
				size = Vector3.new(0.04, 0.16, 0.16),
				cf = cf
					* CFrame.new(sx * (W / 2 - T - 0.25), 0.03, -D / 2 + T + 0.25)
					* KitCommon.UPRIGHT,
				color = Color3.fromRGB(48, 50, 54),
				role = "RoofDrain",
				material = Enum.Material.Metal,
				shape = Enum.PartType.Cylinder,
				castShadow = false,
			})
		end
	end
	return KitCommon.result(model, e)
end

local function cornerRotation(dx: number, dz: number): CFrame
	for k = 0, 3 do
		local th = k * math.pi / 2
		local x = CORNER_APEX.X * math.cos(th) + CORNER_APEX.Y * math.sin(th)
		local z = -CORNER_APEX.X * math.sin(th) + CORNER_APEX.Y * math.cos(th)
		if math.abs(x - dx) < 0.01 and math.abs(z - dz) < 0.01 then
			return CFrame.Angles(0, th, 0)
		end
	end
	return CFrame.identity
end

-- ── 경사지붕 ─────────────────────────────────────────────
function RoofKit.pitched(
	parent: Instance,
	cf: CFrame,
	spec: PitchedRoofSpec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local kind = spec.kind or "gable"
	local model = KitCommon.newModel(parent, "PitchedRoof_" .. kind, "RoofKit", l)
	local e = KitCommon.emitter(model, l, budget)
	local wx = KitCommon.pickWeathering(style, rng)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)

	local L, S = spec.width, spec.depth
	local axis = spec.ridgeAxis or (if S > L then "z" else "x")
	-- 모임지붕(hip)은 반드시 장변을 용마루 축으로 써야 2*a <= L2 가 성립해 지붕이 측벽 밖으로 터지지 않는다.
	if kind == "hip" then
		axis = if S > L then "z" else "x"
	end
	local f = cf
	if axis == "z" then
		f = cf * CFrame.Angles(0, math.rad(90), 0)
		L, S = S, L
	end
	local mat = spec.material or "shingle"
	local roofColor = c(style, "roofColor", ROOF_COLORS[mat] or ROOF_COLORS.shingle, wx)
	local roofMat = ROOF_MATERIALS[mat] or Enum.Material.RoofShingles
	local roofRole = if mat == "metal"
		then "RoofMetalSheet"
		elseif mat == "tile" then "RoofTile"
		else "RoofShingle"
	local wall = KitCommon.get(style, "wallColor", Color3.fromRGB(238, 234, 226))
	local wallMat: Enum.Material = KitCommon.get(style, "wallMaterial", Enum.Material.Plaster)
	local wallCladding: string? = KitCommon.get(style, "wallCladding", nil)
	local trim = KitCommon.get(style, "trimColor", Color3.fromRGB(236, 234, 228))
	local alpha = math.rad(spec.pitchDeg or (if mat == "metal" then 18 else 24))
	local o = spec.overhang or 0.42
	local og = spec.gableOverhang or 0.30
	local near = l == "near"
	local t = if mat == "metal" then 0.06 else 0.11

	if kind == "hip" then
		local L2, S2 = L + 2 * o, S + 2 * o
		local a = S2 / 2
		local H = a * math.tan(alpha)
		local base = -o * math.tan(alpha)
		local R = math.max(0, L2 - 2 * a)
		local function piece(name: string, size: Vector3, at: CFrame, shape: Enum.PartType)
			KitCommon.add(e, {
				name = name,
				size = size,
				cf = f * at,
				color = roofColor,
				role = roofRole,
				material = roofMat,
				shape = shape,
				weathering = wx,
			})
		end
		if R > 0.01 then
			piece(
				"HipSlopeBack",
				Vector3.new(R, H, a),
				CFrame.new(0, base + H / 2, -a / 2),
				Enum.PartType.Wedge
			)
			piece(
				"HipSlopeFront",
				Vector3.new(R, H, a),
				CFrame.new(0, base + H / 2, a / 2) * CFrame.Angles(0, math.pi, 0),
				Enum.PartType.Wedge
			)
		end
		for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			local sx, sz = q[1], q[2]
			piece(
				string.format("HipEnd_%d_%d", sx, sz),
				Vector3.new(a, H, a),
				CFrame.new(sx * (R / 2 + a / 2), base + H / 2, sz * a / 2)
					* cornerRotation(-sx, -sz),
				Enum.PartType.CornerWedge
			)
		end
		if l ~= "far" then
			for i, s in
				{
					{ Vector3.new(L2, 0.18, 0.04), Vector3.new(0, base - 0.09, S2 / 2) },
					{ Vector3.new(L2, 0.18, 0.04), Vector3.new(0, base - 0.09, -S2 / 2) },
					{ Vector3.new(0.04, 0.18, S2), Vector3.new(L2 / 2, base - 0.09, 0) },
					{ Vector3.new(0.04, 0.18, S2), Vector3.new(-L2 / 2, base - 0.09, 0) },
				}
			do
				KitCommon.add(e, {
					name = string.format("RoofFascia_%d", i),
					size = s[1],
					cf = f * CFrame.new(s[2]),
					color = trim,
					role = "RoofFascia",
					material = Enum.Material.SmoothPlastic,
				})
			end
		end
		if near then
			local ridgeColor = roofColor:Lerp(Color3.new(0, 0, 0), 0.18)
			if R > 0.01 then
				KitCommon.add(e, {
					name = "RoofRidgeCap",
					size = Vector3.new(R + 0.1, 0.1, 0.28),
					cf = f * CFrame.new(0, base + H + 0.02, 0),
					color = ridgeColor,
					role = "RoofRidge",
					material = roofMat,
				})
			end
			for _, q in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
				local top = Vector3.new(q[1] * R / 2, base + H + 0.02, 0)
				local foot = Vector3.new(q[1] * L2 / 2, base + 0.02, q[2] * S2 / 2)
				local len = (foot - top).Magnitude
				KitCommon.add(e, {
					name = string.format("RoofHipCap_%d_%d", q[1], q[2]),
					size = Vector3.new(0.24, 0.08, len),
					cf = f * CFrame.lookAt((top + foot) / 2, foot),
					color = ridgeColor,
					role = "RoofRidge",
					material = roofMat,
				})
			end
		end
		return KitCommon.result(model, e)
	end

	if kind == "shed" then
		local H = S * math.tan(alpha)
		local highBack = spec.highSide ~= "front"
		local sf = KitCommon.add(e, {
			name = "ShedFill",
			size = Vector3.new(L, H, S),
			cf = f * CFrame.new(0, H / 2, 0) * (if highBack
				then CFrame.Angles(0, math.pi, 0)
				else CFrame.identity),
			color = wall,
			role = "GableWall",
			material = wallMat,
			shape = Enum.PartType.Wedge,
		})
		if sf and type(wallCladding) == "string" then
			sf:SetAttribute("Cladding", wallCladding)
		end
		local dz = if highBack then 1 else -1
		local len = (S + o) / math.cos(alpha) + 0.1
		local d = Vector3.new(0, -math.sin(alpha), dz * math.cos(alpha))
		local n = Vector3.new(0, math.cos(alpha), dz * math.sin(alpha))
		local start = Vector3.new(0, H, -dz * S / 2) - d * 0.1
		KitCommon.add(e, {
			name = "RoofSheet",
			size = Vector3.new(L + 2 * og, t, len),
			cf = f * CFrame.fromMatrix(start + d * (len / 2) + n * (t / 2), Vector3.xAxis, n),
			color = roofColor,
			role = roofRole,
			material = roofMat,
			weathering = wx,
		})
		return KitCommon.result(model, e)
	end

	-- 박공(gable): 진짜 삼각 쐐기(Wedge) 박공벽 2개 + 경사 지붕판 2장
	local a = S / 2
	local H = a * math.tan(alpha)
	local gb = KitCommon.add(e, {
		name = "GableFillBack",
		size = Vector3.new(L - 0.02, H, a),
		cf = f * CFrame.new(0, H / 2, -a / 2),
		color = wall,
		role = "GableWall",
		material = wallMat,
		shape = Enum.PartType.Wedge,
		weathering = wx,
	})
	if gb and type(wallCladding) == "string" then
		gb:SetAttribute("Cladding", wallCladding)
	end
	local gf = KitCommon.add(e, {
		name = "GableFillFront",
		size = Vector3.new(L - 0.02, H, a),
		cf = f * CFrame.new(0, H / 2, a / 2) * CFrame.Angles(0, math.pi, 0),
		color = wall,
		role = "GableWall",
		material = wallMat,
		shape = Enum.PartType.Wedge,
		weathering = wx,
	})
	if gf and type(wallCladding) == "string" then
		gf:SetAttribute("Cladding", wallCladding)
	end
	local len = (a + o) / math.cos(alpha)
	local slopes = {}
	for i, dz in { 1, -1 } do
		local d = Vector3.new(0, -math.sin(alpha), dz * math.cos(alpha))
		local n = Vector3.new(0, math.cos(alpha), dz * math.sin(alpha))
		local ridge = Vector3.new(0, H, 0)
		slopes[i] = { d = d, n = n }
		KitCommon.add(e, {
			name = if dz > 0 then "RoofSheetFront" else "RoofSheetBack",
			size = Vector3.new(L + 2 * og, t, len),
			cf = f * CFrame.fromMatrix(ridge + d * (len / 2) + n * (t / 2), Vector3.xAxis, n),
			color = roofColor,
			role = roofRole,
			material = roofMat,
			weathering = wx,
		})
	end
	if l == "far" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "RoofRidgeCap",
		size = Vector3.new(L + 2 * og + 0.04, 0.11, 0.30),
		cf = f * CFrame.new(0, H + t + 0.02, 0),
		color = roofColor:Lerp(Color3.new(0, 0, 0), 0.16),
		role = "RoofRidge",
		material = roofMat,
	})
	if l == "mid" then
		return KitCommon.result(model, e)
	end
	local eaveY = -o * math.tan(alpha)
	for i, dz in { 1, -1 } do
		KitCommon.add(e, {
			name = string.format("RoofFascia_%d", i),
			size = Vector3.new(L + 2 * og, 0.18, 0.04),
			cf = f * CFrame.new(0, eaveY - 0.04, dz * (a + o + 0.02)),
			color = trim,
			role = "RoofFascia",
			material = Enum.Material.SmoothPlastic,
		})
		if spec.gutters ~= false then
			KitCommon.add(e, {
				name = string.format("RoofGutter_%d", i),
				size = Vector3.new(L + 2 * og, 0.10, 0.11),
				cf = f * CFrame.new(0, eaveY - 0.07, dz * (a + o + 0.085)),
				color = Color3.fromRGB(204, 206, 208),
				role = "RoofGutter",
				material = Enum.Material.Metal,
				castShadow = false,
			})
		end
	end
	for _, sx in { -1, 1 } do
		for j, s in slopes do
			KitCommon.add(e, {
				name = string.format("RoofVerge_%d_%d", sx, j),
				size = Vector3.new(0.05, 0.18, len),
				cf = f * CFrame.fromMatrix(
					Vector3.new(sx * (L / 2 + og + 0.02), H, 0)
						+ s.d * (len / 2)
						+ s.n * (t / 2 - 0.04),
					Vector3.xAxis,
					s.n
				),
				color = trim,
				role = "RoofFascia",
				material = Enum.Material.SmoothPlastic,
			})
		end
	end
	if mat == "metal" and spec.ribs ~= false then
		local span = L + 2 * og
		local n = math.clamp(math.floor(span / 0.9), 2, 8)
		for j, s in slopes do
			for i = 1, n do
				local x = -span / 2 + span * (i - 0.5) / n
				KitCommon.add(e, {
					name = string.format("RoofRib_%d_%d", j, i),
					size = Vector3.new(0.035, 0.03, len),
					cf = f * CFrame.fromMatrix(
						Vector3.new(x, H, 0) + s.d * (len / 2) + s.n * (t + 0.015),
						Vector3.xAxis,
						s.n
					),
					color = roofColor:Lerp(Color3.new(0, 0, 0), 0.12),
					role = "RoofMetalRib",
					material = roofMat,
					castShadow = false,
				})
			end
		end
	end
	return KitCommon.result(model, e)
end

-- ── 옥탑방 ───────────────────────────────────────────────
function RoofKit.rooftopRoom(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local model = KitCommon.newModel(parent, "RooftopRoom", "RoofKit", l)
	local e = KitCommon.emitter(model, l, budget)
	local wx = KitCommon.pickWeathering(style, rng)
	local W: number = spec.width or 4
	local D: number = spec.depth or 3
	local H: number = spec.height or 2.4
	local panels = {
		Color3.fromRGB(236, 232, 220),
		Color3.fromRGB(216, 222, 226),
		Color3.fromRGB(224, 224, 220),
	}
	local body = KitCommon.weather(
		KitCommon.get(style, "roomColor", panels[rng:NextInteger(1, #panels)]),
		wx * 0.4
	)

	KitCommon.add(e, {
		name = "RooftopRoomBody",
		size = Vector3.new(W, H, D),
		cf = cf * CFrame.new(0, H / 2, 0),
		color = body,
		role = "RooftopRoomWall",
		material = Enum.Material.Plaster,
		canCollide = true,
		weathering = wx,
	})
	if l == "far" then
		return KitCommon.result(model, e)
	end
	local roofKind = spec.roof or "shed"
	if roofKind == "shed" then
		local alpha = math.rad(8)
		local len = (D + 0.6) / math.cos(alpha)
		local d = Vector3.new(0, -math.sin(alpha), math.cos(alpha))
		local n = Vector3.new(0, math.cos(alpha), math.sin(alpha))
		local start = Vector3.new(0, H + 0.05, -D / 2 - 0.3)
		KitCommon.add(e, {
			name = "RooftopRoomRoof",
			size = Vector3.new(W + 0.5, 0.05, len),
			cf = cf * CFrame.fromMatrix(start + d * (len / 2), Vector3.xAxis, n),
			color = c(style, "roofColor", Color3.fromRGB(82, 114, 146), wx),
			role = "RoofMetalSheet",
			material = Enum.Material.Metal,
		})
	else
		KitCommon.add(e, {
			name = "RooftopRoomRoof",
			size = Vector3.new(W + 0.1, 0.12, D + 0.1),
			cf = cf * CFrame.new(0, H + 0.06, 0),
			color = KitCommon.weather(body, 0.2),
			role = "Coping",
			material = Enum.Material.Concrete,
		})
	end
	KitCommon.add(e, {
		name = "RooftopRoomDoor",
		size = Vector3.new(0.9, 2.0, 0.05),
		cf = cf * CFrame.new(-W / 2 + 0.8, 1.0, -D / 2 - 0.025),
		color = KitCommon.weather(Color3.fromRGB(148, 152, 158), wx * 0.4),
		role = "Door",
		material = Enum.Material.Metal,
	})
	if l == "mid" then
		return KitCommon.result(model, e)
	end
	KitCommon.add(e, {
		name = "RooftopRoomDoorCanopy",
		size = Vector3.new(1.3, 0.05, 0.7),
		cf = cf * CFrame.new(-W / 2 + 0.8, 2.25, -D / 2 - 0.35),
		color = Color3.fromRGB(168, 194, 208),
		role = "Canopy",
		material = Enum.Material.Glass,
		transparency = 0.4,
	})
	if spec.window ~= false then
		local wr = WindowKit.build(
			model,
			cf * CFrame.new(W / 4, 1.5, -D / 2),
			{ width = 1.2, height = 1.0, type = "villa", grille = false },
			{ wallColor = body, weathering = wx },
			rng:NextInteger(1, 2 ^ 30),
			"mid",
			budget
		)
		for _, p in wr.instances do
			table.insert(e.parts, p)
		end
	end
	return KitCommon.result(model, e)
end

return RoofKit
