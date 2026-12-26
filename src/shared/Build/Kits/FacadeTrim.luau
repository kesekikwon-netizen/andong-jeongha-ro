--!strict
--!native
-- 입면 마감 키트: 층간 석재 띠 · 모서리 기둥형 장식(pilaster) · 코니스 · 1층 상가 전면
-- (유리·알루미늄 프레임·롤셔터·캐노피/어닝·간판 바탕판) · 맞벽(측벽) 무처리 마감 · 우수관.
--
-- 프레임 규약: cf = 해당 입면 하단(지면, y=0) 중앙의 벽 프레임. LookVector = 바깥 법선(로컬 -Z).
-- 로컬 X = 입면 폭 방향. (KitCommon.wallFrame)
--
-- 간판: storefront 는 간판 "바탕판"만 만들고 글자는 만들지 않는다. 반환값 signArea 를
-- SignDetail/SignSurface 에 넘겨 로드뷰로 확인된 상호만 표기한다(가짜 상호 금지).
-- 맞벽(partyWall): 모델에 NoSigns / NoGlass 어트리뷰트를 붙여 다른 패스가 간판·유리를 달지 않게 한다.

local KitCommon = require(script.Parent.KitCommon)

local FacadeTrim = {}

export type StorefrontResult =
	KitCommon.KitResult
	& { signArea: { cf: CFrame, width: number, height: number }? }

local STONE = Color3.fromRGB(196, 190, 178)
local ALU = Color3.fromRGB(176, 180, 182)

local function begin(
	parent: Instance,
	name: string,
	style: any,
	seed: any,
	lod: any,
	budget: KitCommon.Budget?
): (Model, KitCommon.Emitter, Random, number)
	local rng = KitCommon.rng(seed)
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local model = KitCommon.newModel(parent, name, "FacadeTrim", l)
	local e = KitCommon.emitter(model, l, budget)
	local wx = KitCommon.pickWeathering(style, rng)
	model:SetAttribute(KitCommon.WEATHER_ATTR, wx)
	return model, e, rng, wx
end

-- ── 층간 석재 띠 ─────────────────────────────────────────
-- spec: { width, floors, floorHeight, startFloor?=2, bandHeight?=0.22, projection?=0.05 }
function FacadeTrim.floorBands(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, _rng, wx = begin(parent, "FloorBands", style, seed, lod, budget)
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	local bh: number = spec.bandHeight or 0.22
	local pj: number = spec.projection or 0.05
	local color = KitCommon.weather(KitCommon.get(style, "bandColor", STONE), wx)
	for f = spec.startFloor or 2, spec.floors do
		local y = (f - 1) * spec.floorHeight
		KitCommon.add(e, {
			name = string.format("FloorBand_F%d", f),
			size = Vector3.new(spec.width + 2 * pj, bh, pj),
			cf = cf * CFrame.new(0, y, -pj / 2),
			color = color,
			role = "FloorBandStone",
			material = Enum.Material.Limestone,
			weathering = wx,
		})
		-- near: 띠 아래 물끊기 그림자 줄(얇은 어두운 선) — 띠 두께감을 살린다
		if e.lod == "near" then
			KitCommon.add(e, {
				name = string.format("FloorBandDrip_F%d", f),
				size = Vector3.new(spec.width + 2 * pj, 0.015, pj * 0.6),
				cf = cf * CFrame.new(0, y - bh / 2 - 0.0075, -pj * 0.3),
				color = KitCommon.weather(color, 0.6),
				role = "FloorBandStone",
				material = Enum.Material.Limestone,
				castShadow = false,
			})
		end
	end
	return KitCommon.result(model, e)
end

-- ── 모서리 기둥형 장식 ────────────────────────────────────
-- spec: { width, height, pilasterWidth?=0.4, projection?=0.06, plinth?=true }
function FacadeTrim.pilasters(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, _rng, wx = begin(parent, "Pilasters", style, seed, lod, budget)
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	local pw: number = spec.pilasterWidth or 0.4
	local pj: number = spec.projection or 0.06
	local color = KitCommon.weather(KitCommon.get(style, "pilasterColor", STONE), wx)
	for i, sx in { -1, 1 } do
		local x = sx * (spec.width / 2 - pw / 2)
		KitCommon.add(e, {
			name = string.format("Pilaster_%d", i),
			size = Vector3.new(pw, spec.height, pj),
			cf = cf * CFrame.new(x, spec.height / 2, -pj / 2),
			color = color,
			role = "Pilaster",
			material = Enum.Material.Limestone,
			weathering = wx,
		})
		if e.lod == "near" and spec.plinth ~= false then
			KitCommon.add(e, {
				name = string.format("PilasterPlinth_%d", i),
				size = Vector3.new(pw + 0.06, 0.45, pj + 0.04),
				cf = cf * CFrame.new(x, 0.225, -(pj + 0.04) / 2),
				color = KitCommon.weather(Color3.fromRGB(120, 116, 110), wx),
				role = "BaseCourseStone",
				material = Enum.Material.Granite,
			})
		end
	end
	return KitCommon.result(model, e)
end

-- ── 코니스 ───────────────────────────────────────────────
-- spec: { width, height(벽 상단 y), depth?=0.3, layers?=3 }
function FacadeTrim.cornice(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, _rng, wx = begin(parent, "Cornice", style, seed, lod, budget)
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	local depth: number = spec.depth or 0.3
	local layers: number = if e.lod == "near" then (spec.layers or 3) else 1
	local color = KitCommon.weather(KitCommon.get(style, "corniceColor", STONE), wx)
	local y = spec.height
	for i = 1, layers do
		-- 아래층일수록 얇고 덜 나오고, 맨 위가 가장 많이 나온다(계단식 몰딩)
		local k = i / layers
		local h = 0.08 + 0.06 * k
		local d = depth * k
		KitCommon.add(e, {
			name = string.format("Cornice_%d", i),
			size = Vector3.new(spec.width + 2 * d, h, d),
			cf = cf * CFrame.new(0, y - (layers - i) * 0.1 - h / 2, -d / 2),
			color = KitCommon.weather(color, 0.1 * (layers - i)),
			role = "Cornice",
			material = Enum.Material.Limestone,
			weathering = wx,
		})
	end
	return KitCommon.result(model, e)
end

-- ── 1층 상가 전면 ────────────────────────────────────────
-- spec: { width, height?=3.6(1층 층고), bays?, doorBay?(1..bays, 기본 가운데), kickHeight?=0.35,
--         signBandHeight?=0.9, recess?=0.15, shutter?: "open"|"closed"|"half",
--         canopy?: "awning"|"flat"|nil, awningColor?: Color3, signBand?: boolean(기본 true) }
function FacadeTrim.storefront(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): StorefrontResult
	local model, e, rng, wx = begin(parent, "Storefront", style, seed, lod, budget)
	local l = e.lod
	local W: number = spec.width
	local H: number = spec.height or 3.6
	local kick: number = spec.kickHeight or 0.35
	local sbH: number = spec.signBandHeight or 0.9
	local rc: number = spec.recess or 0.15
	local bays: number = spec.bays or math.max(1, math.floor(W / 2.2 + 0.5))
	local doorBay: number = spec.doorBay or math.ceil(bays / 2)
	local glassTop = H - sbH
	local glassH = glassTop - kick
	local frame = KitCommon.weather(KitCommon.get(style, "frameColor", ALU), wx * 0.5)
	local shutter = spec.shutter or "open"
	local gz = -0.02 -- 유리면 (surface: 벽면 바로 앞). 리빌은 상부 간판판·하부 킥플레이트가 만든다.

	-- 1) 유리 (실내가 보이도록 반투명) — 셔터 완전 닫힘이면 생략
	if shutter ~= "closed" then
		KitCommon.add(e, {
			name = "StorefrontGlass",
			size = Vector3.new(W - 0.12, glassH, 0.02),
			cf = cf * CFrame.new(0, kick + glassH / 2, gz),
			color = KitCommon.get(style, "glassColor", Color3.fromRGB(120, 150, 156)),
			role = "StorefrontGlass",
			material = Enum.Material.Glass,
			transparency = 0.35,
			reflectance = 0.18,
			castShadow = false,
		})
	end
	-- 2) 간판 바탕판 (글자 없음)
	local signArea = nil
	if spec.signBand ~= false then
		local scf = cf * CFrame.new(0, glassTop + sbH / 2, -rc / 2)
		KitCommon.add(e, {
			name = "SignBand",
			size = Vector3.new(W, sbH, rc),
			cf = scf,
			color = KitCommon.weather(
				KitCommon.get(style, "signBandColor", Color3.fromRGB(228, 228, 224)),
				wx
			),
			role = "SignBand",
			material = Enum.Material.SmoothPlastic,
		})
		signArea = { cf = scf * CFrame.new(0, 0, -rc / 2), width = W, height = sbH }
	end
	if l == "far" then
		local r: StorefrontResult = KitCommon.result(model, e) :: any
		r.signArea = signArea
		return r
	end
	-- 3) 하부 킥플레이트(화강석)
	KitCommon.add(e, {
		name = "StorefrontKickplate",
		size = Vector3.new(W, kick, rc),
		cf = cf * CFrame.new(0, kick / 2, -rc / 2),
		color = KitCommon.weather(
			KitCommon.get(style, "kickColor", Color3.fromRGB(92, 90, 88)),
			wx
		),
		role = "StorefrontKickplate",
		material = Enum.Material.Granite,
		weathering = wx,
	})
	-- 4) 셔터박스 (간판판 아래 붙는 함석 박스)
	KitCommon.add(e, {
		name = "RollShutterBox",
		size = Vector3.new(W, 0.28, 0.3),
		cf = cf * CFrame.new(0, glassTop - 0.14, -rc - 0.05),
		color = KitCommon.weather(Color3.fromRGB(190, 192, 192), wx),
		role = "RollShutterBox",
		material = Enum.Material.Metal,
		weathering = wx,
	})
	-- 5) 셔터 커튼 (닫힘 / 반쯤)
	if shutter ~= "open" then
		local sh = if shutter == "closed" then glassH + kick - 0.28 else (glassH - 0.28) * 0.4
		KitCommon.add(e, {
			name = "RollShutter",
			size = Vector3.new(W - 0.1, sh, 0.03),
			cf = cf * CFrame.new(0, glassTop - 0.28 - sh / 2, -rc - 0.02),
			color = KitCommon.weather(Color3.fromRGB(176, 180, 182), wx),
			role = "RollShutter",
			material = Enum.Material.DiamondPlate,
			weathering = wx,
		})
	end
	if l == "mid" then
		local r: StorefrontResult = KitCommon.result(model, e) :: any
		r.signArea = signArea
		return r
	end

	-- ── near ──
	local fz = gz - 0.05
	local function fr(name: string, size: Vector3, at: CFrame)
		KitCommon.add(e, {
			name = name,
			size = size,
			cf = cf * at,
			color = frame,
			role = "StorefrontFrame",
			material = Enum.Material.Metal,
			reflectance = 0.1,
			castShadow = false,
		})
	end
	-- 6) 알루미늄 프레임: 상·하·좌·우
	fr("StorefrontHead", Vector3.new(W, 0.08, 0.1), CFrame.new(0, glassTop - 0.04, fz))
	fr("StorefrontSill", Vector3.new(W, 0.05, 0.1), CFrame.new(0, kick + 0.025, fz))
	fr(
		"StorefrontJambL",
		Vector3.new(0.07, glassH, 0.1),
		CFrame.new(-W / 2 + 0.035, kick + glassH / 2, fz)
	)
	fr(
		"StorefrontJambR",
		Vector3.new(0.07, glassH, 0.1),
		CFrame.new(W / 2 - 0.035, kick + glassH / 2, fz)
	)
	-- 7) 칸 나눔 세로틀 + 출입문
	local bw = W / bays
	for b = 1, bays - 1 do
		fr(
			string.format("StorefrontMullion_%d", b),
			Vector3.new(0.06, glassH, 0.1),
			CFrame.new(-W / 2 + bw * b, kick + glassH / 2, fz)
		)
	end
	if shutter ~= "closed" then
		local dx = -W / 2 + bw * (doorBay - 0.5)
		local doorH = math.min(2.2, glassH)
		-- 문 상부 가로틀(문틀 머리) + 손잡이 2개(스테인리스 긴 바)
		fr("StorefrontDoorHead", Vector3.new(bw, 0.06, 0.1), CFrame.new(dx, kick + doorH, fz))
		for i, sx in { -1, 1 } do
			KitCommon.add(e, {
				name = string.format("StorefrontDoorHandle_%d", i),
				size = Vector3.new(0.03, 0.9, 0.03),
				cf = cf * CFrame.new(dx + sx * 0.08, kick + 1.05, fz - 0.07),
				color = Color3.fromRGB(206, 208, 210),
				role = "DoorHandle",
				material = Enum.Material.Metal,
				reflectance = 0.25,
				castShadow = false,
			})
		end
	end
	-- 8) 셔터 가이드레일
	for i, sx in { -1, 1 } do
		KitCommon.add(e, {
			name = string.format("RollShutterGuide_%d", i),
			size = Vector3.new(0.05, glassH + kick - 0.28, 0.07),
			cf = cf * CFrame.new(sx * (W / 2 - 0.025), (glassH + kick - 0.28) / 2, -rc - 0.035),
			color = KitCommon.weather(Color3.fromRGB(170, 172, 172), wx),
			role = "RollShutterGuide",
			material = Enum.Material.Metal,
			castShadow = false,
		})
	end
	-- 9) 캐노피 / 어닝
	local canopy = spec.canopy
	if canopy == "awning" then
		local tilt = math.rad(22)
		local dep = 1.1
		local awn = KitCommon.get(spec, "awningColor", KitCommon.get(style, "awningColor", nil))
		if awn == nil then
			local pal = {
				Color3.fromRGB(150, 40, 40),
				Color3.fromRGB(40, 80, 140),
				Color3.fromRGB(40, 110, 70),
				Color3.fromRGB(200, 120, 40),
			}
			awn = pal[rng:NextInteger(1, #pal)]
		end
		awn = KitCommon.weather(awn, wx)
		local topY = glassTop - 0.3
		local cy = topY - math.sin(tilt) * dep / 2
		local cz = -rc - 0.1 - math.cos(tilt) * dep / 2
		KitCommon.add(e, {
			name = "AwningFabric",
			size = Vector3.new(W + 0.1, 0.03, dep),
			cf = cf * CFrame.new(0, cy, cz) * CFrame.Angles(-tilt, 0, 0),
			color = awn,
			role = "AwningFabric",
			material = Enum.Material.Fabric,
			weathering = wx,
		})
		KitCommon.add(e, {
			name = "AwningValance",
			size = Vector3.new(W + 0.1, 0.22, 0.02),
			cf = cf * CFrame.new(
				0,
				topY - math.sin(tilt) * dep - 0.11,
				-rc - 0.1 - math.cos(tilt) * dep
			),
			color = awn,
			role = "AwningFabric",
			material = Enum.Material.Fabric,
			castShadow = false,
		})
	elseif canopy == "flat" then
		local dep = 1.2
		local y = glassTop + 0.05
		KitCommon.add(e, {
			name = "Canopy",
			size = Vector3.new(W, 0.12, dep),
			cf = cf * CFrame.new(0, y, -rc - dep / 2),
			color = KitCommon.weather(
				KitCommon.get(style, "canopyColor", Color3.fromRGB(150, 154, 158)),
				wx
			),
			role = "Canopy",
			material = Enum.Material.Metal,
		})
		for i, sx in { -1, 1 } do
			local a = Vector3.new(sx * (W / 2 - 0.3), y + 0.06, -rc - dep + 0.05)
			local b = Vector3.new(sx * (W / 2 - 0.3), y + 0.9, -rc)
			KitCommon.add(e, {
				name = string.format("CanopyTieRod_%d", i),
				size = Vector3.new(0.025, 0.025, (b - a).Magnitude),
				cf = cf * CFrame.lookAt((a + b) / 2, b),
				color = Color3.fromRGB(120, 122, 124),
				role = "SteelFrame",
				material = Enum.Material.Metal,
				castShadow = false,
			})
		end
	end
	local r: StorefrontResult = KitCommon.result(model, e) :: any
	r.signArea = signArea
	return r
end

-- ── 맞벽(옆 건물과 붙은 측벽) 무처리 마감 ─────────────────
-- 시멘트 미장 그대로 + 층 슬래브 선(노출 보) + 빗물 얼룩 + 우수관. 간판·유리 금지 표식.
-- spec: { width, height, floors?, floorHeight?, drainPipe?: boolean }
function FacadeTrim.partyWall(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local model, e, rng, wx = begin(parent, "PartyWall", style, seed, lod, budget)
	model:SetAttribute("NoSigns", true)
	model:SetAttribute("NoGlass", true)
	if e.lod == "far" then
		return KitCommon.result(model, e)
	end
	local W: number = spec.width
	local H: number = spec.height
	local cement = KitCommon.weather(
		KitCommon.get(style, "partyWallColor", Color3.fromRGB(196, 194, 188)),
		math.clamp(wx * 0.5, 0.1, 0.35)
	)
	KitCommon.add(e, {
		name = "PartyWallSkin",
		size = Vector3.new(W, H, 0.01),
		cf = cf * CFrame.new(0, H / 2, -0.005),
		color = cement,
		role = "PartyWall",
		material = Enum.Material.Concrete,
		weathering = wx,
	})
	-- 상단 파라펫 하부 빗물 얼룩(은은하게)
	KitCommon.add(e, {
		name = "PartyWallStainTop",
		size = Vector3.new(W, math.min(0.9, H * 0.14), 0.004),
		cf = cf * CFrame.new(0, H - math.min(0.9, H * 0.14) / 2, -0.012),
		color = Color3.fromRGB(92, 90, 84),
		role = "WeatherStain",
		transparency = 0.82,
		castShadow = false,
	})
	if e.lod == "mid" then
		return KitCommon.result(model, e)
	end
	-- 층 슬래브 노출선
	local fh: number? = spec.floorHeight
	if fh then
		for f = 2, spec.floors or math.floor(H / fh) do
			KitCommon.add(e, {
				name = string.format("PartyWallSlabLine_F%d", f),
				size = Vector3.new(W, 0.2, 0.012),
				cf = cf * CFrame.new(0, (f - 1) * fh, -0.012),
				color = KitCommon.weather(cement, 0.3),
				role = "PartyWall",
				material = Enum.Material.Concrete,
				castShadow = false,
			})
		end
	end
	-- 세로 흘림 자국 1~2줄
	for i = 1, rng:NextInteger(1, 2) do
		local sh = H * (0.3 + rng:NextNumber() * 0.4)
		KitCommon.add(e, {
			name = string.format("PartyWallStreak_%d", i),
			size = Vector3.new(0.25 + rng:NextNumber() * 0.4, sh, 0.004),
			cf = cf * CFrame.new((rng:NextNumber() - 0.5) * (W - 1), H - sh / 2, -0.014),
			color = Color3.fromRGB(64, 62, 58),
			role = "WeatherStain",
			transparency = 0.75,
			castShadow = false,
		})
	end
	if spec.drainPipe ~= false then
		FacadeTrim.drainPipe(
			model,
			cf * CFrame.new(W / 2 - 0.3, 0, 0),
			{ height = H },
			style,
			rng,
			e.lod,
			e.budget,
			e
		)
	end
	return KitCommon.result(model, e)
end

-- ── 우수관 ───────────────────────────────────────────────
-- cf = 벽면 하단 위치의 벽 프레임. spec: { height, diameter?=0.1 }
-- into 를 주면 그 emitter 에 파트를 쌓는다(다른 키트에서 재사용).
function FacadeTrim.drainPipe(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	_seed: any?,
	lod: any?,
	budget: KitCommon.Budget?,
	into: KitCommon.Emitter?
): KitCommon.KitResult
	local l = KitCommon.normLod(lod or (budget and budget.lod))
	local model: Model? = nil
	local e = into
	if e == nil then
		model = KitCommon.newModel(parent, "DrainPipe", "FacadeTrim", l)
		e = KitCommon.emitter(model :: Model, l, budget)
	end
	local em = e :: KitCommon.Emitter
	local d: number = spec.diameter or 0.1
	local H: number = spec.height
	KitCommon.add(em, {
		name = "DrainPipe",
		size = Vector3.new(H, d, d),
		cf = cf * CFrame.new(0, H / 2, -0.06 - d / 2) * KitCommon.UPRIGHT,
		color = KitCommon.get(style, "pipeColor", Color3.fromRGB(200, 200, 194)),
		role = "DrainPipe",
		material = Enum.Material.SmoothPlastic,
		shape = Enum.PartType.Cylinder,
	})
	if l == "near" then
		KitCommon.add(em, {
			name = "DrainPipeShoe",
			size = Vector3.new(d * 1.3, 0.12, 0.25),
			cf = cf * CFrame.new(0, 0.06, -0.06 - d / 2 - 0.08),
			color = KitCommon.get(style, "pipeColor", Color3.fromRGB(200, 200, 194)),
			role = "DrainPipe",
		})
	end
	if into then
		return KitCommon.result(nil, nil)
	end
	return KitCommon.result(model, em)
end

return FacadeTrim
