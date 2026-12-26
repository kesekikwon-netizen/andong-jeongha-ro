--!strict
--!native
-- 창호 키트 (2026-12-26 verdict_facade_2 개편):
--   * 파트 수 대폭 절감: near 3~4파트(창틀판 + 주간 커튼/블라인드 배면 + 하늘 반사 유리 + 분할살,
--     히어로/명시 시만 창턱), mid 2파트(창틀판 + 주간 하늘 반사 유리), far/band 1파트.
--   * 단일 MeshPart 템플릿 훅(FacadeWinDouble / FacadeWinSliding3 / FacadeWinSchoolRibbon):
--     ReplicatedStorage 또는 ServerStorage 의 MeshTemplates/FacadeTemplates 에 업로드되면
--     창 1개 = 1 MeshPart 로 자동 전환되고, 미업로드 시 경량 2~4파트 폴백을 사용한다.
--   * 짙은 네이비 유리 완전 제거: 밝은 주간 하늘 반사 유리(RGB 172~192, Reflectance 0.50~0.58)
--     + 5종 주간 커튼/블라인드/실내 배면 톤을 창마다 결정론적으로 변주한다.
--
-- 프레임 규약: cf = 창 개구부 중심, 외벽면 위(미터). LookVector = 바깥 법선. (KitCommon.wallFrame)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Parent.Parent.Config)
local KitCommon = require(script.Parent.KitCommon)

local WindowKit = {}

local SPM = Config.StudsPerMeter

export type WindowSpec = {
	width: number,
	height: number,
	type: string?,
	mount: ("surface" | "cut")?,
	cols: number?,
	rows: number?,
	transomRatio: number?,
	frameWidth: number?,
	frameDepth: number?,
	recess: number?,
	revealWidth: number?,
	sill: boolean?,
	sillDepth: number?,
	shutterBox: boolean?,
	acBracket: boolean?,
	grille: boolean?,
	stain: boolean?,
}

local SKY_GLASS = Color3.fromRGB(122, 148, 168)

-- 5종 차분한 주간 커튼/블라인드/그늘 실내 배면 톤 (주황·노랑·과백색 완전 배제)
local DAYLIGHT_BACKS: { Color3 } = {
	Color3.fromRGB(152, 148, 140), -- 차분한 미색 커튼
	Color3.fromRGB(134, 128, 118), -- 따뜻한 베이지 블라인드
	Color3.fromRGB(110, 114, 120), -- 차분한 회색 그늘 실내
	Color3.fromRGB(88, 94, 102), -- 깊은 실내 음영
	Color3.fromRGB(122, 122, 118), -- 중립 연회색 실내
}

local function daylightGlass(tint: Color3): Color3
	local _, _, v = tint:ToHSV()
	if v < 0.45 or v > 0.72 then
		return tint:Lerp(SKY_GLASS, 0.72)
	end
	return tint:Lerp(SKY_GLASS, 0.35)
end

WindowKit.PRESETS = {
	apartment = {
		cols = 2,
		rows = 0,
		frameWidth = 0.065,
		frameDepth = 0.07,
		recess = 0.10,
		revealWidth = 0.08,
		frameColor = Color3.fromRGB(238, 238, 234),
		glassColor = Color3.fromRGB(124, 148, 168),
		reflectance = 0.42,
		sillColor = Color3.fromRGB(214, 210, 204),
		templateName = "FacadeWinDouble",
	},
	apartment_living = {
		cols = 3,
		rows = 0,
		transomRatio = 0.18,
		frameWidth = 0.07,
		frameDepth = 0.075,
		recess = 0.10,
		revealWidth = 0.08,
		frameColor = Color3.fromRGB(238, 238, 234),
		glassColor = Color3.fromRGB(126, 150, 170),
		reflectance = 0.44,
		sillColor = Color3.fromRGB(214, 210, 204),
		templateName = "FacadeWinSliding3",
	},
	villa = {
		cols = 2,
		rows = 0,
		frameWidth = 0.06,
		frameDepth = 0.065,
		recess = 0.09,
		revealWidth = 0.075,
		frameColor = Color3.fromRGB(232, 232, 228),
		glassColor = Color3.fromRGB(128, 150, 168),
		reflectance = 0.40,
		sillColor = Color3.fromRGB(204, 200, 192),
		grilleChance = 0.0,
		templateName = "FacadeWinDouble",
	},
	shophouse = {
		cols = 2,
		rows = 0,
		frameWidth = 0.06,
		frameDepth = 0.07,
		recess = 0.10,
		revealWidth = 0.08,
		frameColor = Color3.fromRGB(72, 76, 82),
		glassColor = Color3.fromRGB(122, 146, 166),
		reflectance = 0.42,
		sillColor = Color3.fromRGB(186, 182, 176),
		grilleChance = 0.0,
		templateName = "FacadeWinDouble",
	},
	school = {
		cols = 3,
		rows = 1,
		transomRatio = 0.28,
		frameWidth = 0.065,
		frameDepth = 0.075,
		recess = 0.12,
		revealWidth = 0.09,
		frameColor = Color3.fromRGB(240, 242, 240),
		glassColor = Color3.fromRGB(116, 140, 160),
		reflectance = 0.40,
		sillColor = Color3.fromRGB(236, 234, 228),
		templateName = "FacadeWinSchoolRibbon",
	},
	bathroom = {
		cols = 1,
		rows = 0,
		frameWidth = 0.05,
		frameDepth = 0.06,
		recess = 0.08,
		revealWidth = 0.07,
		frameColor = Color3.fromRGB(232, 232, 228),
		glassColor = Color3.fromRGB(208, 216, 220),
		reflectance = 0.18,
		frosted = true,
		sillColor = Color3.fromRGB(204, 200, 194),
		templateName = "FacadeWinDouble",
	},
}

local function preset(spec: any): any
	local p = WindowKit.PRESETS[spec.type or "apartment"]
	return p or WindowKit.PRESETS.apartment
end

local function opt(spec: any, style: any, p: any, key: string, default: any): any
	if spec[key] ~= nil then
		return spec[key]
	end
	if type(style) == "table" and style[key] ~= nil then
		return style[key]
	end
	if p[key] ~= nil then
		return p[key]
	end
	return default
end

-- 단일 MeshPart 창 템플릿 조회 (ReplicatedStorage / ServerStorage 의 MeshTemplates 또는 FacadeTemplates)
local function findWindowMeshTemplate(name: string): Instance?
	local folders: { Instance } = {}
	for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
		local rf = ReplicatedStorage:FindFirstChild(folderName)
		if rf then
			table.insert(folders, rf)
		end
	end
	local okS, serverStorage = pcall(function()
		return game:GetService("ServerStorage")
	end)
	if okS and serverStorage then
		for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
			local sf = serverStorage:FindFirstChild(folderName)
			if sf then
				table.insert(folders, sf)
			end
		end
	end
	for _, folder in folders do
		local found = folder:FindFirstChild(name)
		if found and (found:IsA("BasePart") or found:IsA("Model")) then
			return found
		end
	end
	return nil
end

local function windowTemplateName(spec: any, p: any): string
	local cols: number = spec.cols or p.cols or 2
	if spec.type == "school" then
		return "FacadeWinSchoolRibbon"
	elseif cols >= 3 or spec.type == "apartment_living" then
		return "FacadeWinSliding3"
	end
	return p.templateName or "FacadeWinDouble"
end

local function instantiateWindowMesh(
	tpl: Instance,
	parent: Instance,
	cf: CFrame,
	w: number,
	h: number,
	fd: number,
	budget: KitCommon.Budget?
): KitCommon.KitResult?
	if KitCommon.remaining(budget) < 1 then
		return nil
	end
	local clone = tpl:Clone()
	-- Blender 규약(#11): 피벗 = 하단 중앙(0,0,0), 정면 = +Z. wallFrame LookVector = -Z 이므로 Y 180° 회전.
	local targetCF =
		KitCommon.toStuds(cf * CFrame.new(0, -h / 2, -fd * 0.5) * CFrame.Angles(0, math.pi, 0))
	local parts: { BasePart } = {}
	if clone:IsA("BasePart") then
		clone.Size = Vector3.new(w * SPM, h * SPM, math.max(0.06, fd) * SPM)
		clone.CFrame =
			KitCommon.toStuds(cf * CFrame.new(0, 0, -fd * 0.5) * CFrame.Angles(0, math.pi, 0))
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone.CastShadow = false
		clone:SetAttribute(KitCommon.ROLE_ATTR, "WindowMesh")
		clone.Parent = parent
		table.insert(parts, clone)
		KitCommon.charge(budget, 1)
		return { model = nil, instances = parts, parts = 1, lod = "near", dropped = 0 }
	elseif clone:IsA("Model") then
		local _, bb = clone:GetBoundingBox()
		if bb.X > 0.05 and bb.Y > 0.05 then
			local scale = math.clamp(math.min((w * SPM) / bb.X, (h * SPM) / bb.Y), 0.1, 20)
			clone:ScaleTo(clone:GetScale() * scale)
		end
		clone:PivotTo(targetCF)
		clone.Parent = parent
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CastShadow = false
				d:SetAttribute(KitCommon.ROLE_ATTR, "WindowMesh")
				table.insert(parts, d)
			end
		end
		KitCommon.charge(budget, #parts)
		return { model = clone, instances = parts, parts = #parts, lod = "near", dropped = 0 }
	end
	clone:Destroy()
	return nil
end

local function buildWindow(
	e: KitCommon.Emitter,
	spec: any,
	style: any,
	lod: KitCommon.Lod,
	variant: number,
	flags: any
)
	local p = preset(spec)
	local w: number = spec.width
	local h: number = spec.height
	local fw: number = opt(spec, style, p, "frameWidth", 0.06)
	local fd: number = opt(spec, style, p, "frameDepth", 0.07)
	local cols: number = math.max(1, math.floor(opt(spec, style, p, "cols", 2)))
	local weathering: number = flags.weathering
	local frameColor = KitCommon.weather(
		opt(spec, style, p, "frameColor", Color3.fromRGB(232, 232, 228)),
		weathering * 0.30
	)
	local sillColor = KitCommon.weather(
		opt(spec, style, p, "sillColor", Color3.fromRGB(210, 206, 198)),
		weathering * 0.40
	)
	local rawGlass: Color3 = opt(spec, style, p, "glassColor", SKY_GLASS)
	local frosted = p.frosted == true
	local glassColor = if frosted then rawGlass else daylightGlass(rawGlass)
	local roomBack = DAYLIGHT_BACKS[((variant - 1) % #DAYLIGHT_BACKS) + 1]
	local refl: number = if frosted
		then 0.16
		else math.clamp(opt(spec, style, p, "reflectance", 0.42), 0.36, 0.46)
	local glassMat = if frosted then Enum.Material.SmoothPlastic else Enum.Material.Glass
	local frameMat = if frameColor.R > 0.72 and frameColor.G > 0.72
		then Enum.Material.SmoothPlastic
		else Enum.Material.Metal

	-- ── far: 2 파트 (차분한 배면 + 반사 유리, Transparency=0.38 > 0.3 으로 주간 주황 네온 오작동 차단) ──
	if lod == "far" then
		KitCommon.add(e, {
			name = "WindowRoomBack",
			size = Vector3.new(w, h, 0.012),
			cf = CFrame.new(0, 0, -0.012),
			color = roomBack,
			role = "InteriorBacking",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
		KitCommon.add(e, {
			name = "WindowGlass",
			size = Vector3.new(w, h, 0.016),
			cf = CFrame.new(0, 0, -0.024),
			color = glassColor,
			role = "WindowGlass",
			material = glassMat,
			transparency = if frosted then 0 else 0.38,
			reflectance = refl,
			castShadow = false,
		})
		return
	end

	-- ── mid: 3 파트 (창틀판 + 차분한 커튼/블라인드 배면 + 하늘 반사 유리, Transparency=0.38 > 0.3) ──
	if lod == "mid" then
		local innerW = math.max(0.2, w - 2 * fw)
		local innerH = math.max(0.2, h - 2 * fw)
		KitCommon.add(e, {
			name = "WindowFramePlate",
			size = Vector3.new(w + 0.06, h + 0.06, 0.045),
			cf = CFrame.new(0, 0, -0.026),
			color = frameColor,
			role = "WindowFrame",
			material = frameMat,
			castShadow = false,
		})
		if not frosted then
			KitCommon.add(e, {
				name = "WindowRoomBack",
				size = Vector3.new(innerW, innerH, 0.012),
				cf = CFrame.new(0, 0, -0.052),
				color = roomBack,
				role = "InteriorBacking",
				material = Enum.Material.SmoothPlastic,
				castShadow = false,
			})
		end
		KitCommon.add(e, {
			name = "WindowGlass",
			size = Vector3.new(innerW, innerH, 0.014),
			cf = CFrame.new(0, 0, -0.066),
			color = glassColor,
			role = "WindowGlass",
			material = glassMat,
			transparency = if frosted then 0 else 0.38,
			reflectance = refl,
			castShadow = false,
		})
		return
	end

	-- ── near: 4 파트 (선명한 창틀판 + 차분한 커튼/블라인드 배면 + 하늘 반사 유리 + 중앙 세로 분할살, 히어로 창턱) ──
	local innerW = math.max(0.2, w - 2 * fw)
	local innerH = math.max(0.2, h - 2 * fw)
	local frameZ = -fd / 2 - 0.008
	local backZ = -fd - 0.006
	local glassZ = backZ - 0.016

	-- 1) 외곽 창틀 + 리빌 테두리
	KitCommon.add(e, {
		name = "WindowFramePlate",
		size = Vector3.new(w + 0.08, h + 0.08, fd),
		cf = CFrame.new(0, 0, frameZ),
		color = frameColor,
		role = "WindowFrame",
		material = frameMat,
		castShadow = false,
		weathering = weathering,
	})
	-- 2) 차분한 주간 커튼·블라인드·그늘 실내 배면
	if not frosted then
		KitCommon.add(e, {
			name = "WindowRoomBack",
			size = Vector3.new(innerW, innerH, 0.012),
			cf = CFrame.new(0, 0, backZ),
			color = roomBack,
			role = "InteriorBacking",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
	end
	-- 3) 주간 하늘 반사 유리 (Transparency 0.40 > 0.3, Reflectance 0.38~0.44)
	KitCommon.add(e, {
		name = "WindowGlass",
		size = Vector3.new(innerW, innerH, 0.014),
		cf = CFrame.new(0, 0, glassZ),
		color = glassColor,
		role = "WindowGlass",
		material = glassMat,
		transparency = if frosted then 0 else 0.40,
		reflectance = refl,
		castShadow = false,
	})
	-- 4) 중앙 세로 분할살(미서기 중봉 — 강남1길·근경 도로변 창호에 선명한 2분할 리듬 부여)
	if cols >= 2 or w >= 1.0 then
		KitCommon.add(e, {
			name = "WindowMeetingStile",
			size = Vector3.new(math.max(0.065, fw * 1.25), innerH, 0.026),
			cf = CFrame.new(0, 0, glassZ - 0.017),
			color = frameColor,
			role = "WindowFrame",
			material = frameMat,
			castShadow = false,
		})
	end
	-- 5) 창턱(sill): 명시적으로 true 인 경우에만(히어로/1~2층 정면) 추가해 총 4~5파트 상한 유지
	if spec.sill == true then
		local sd: number = spec.sillDepth or (fd + 0.06)
		KitCommon.add(e, {
			name = "WindowSill",
			size = Vector3.new(w + 0.14, 0.05, sd),
			cf = CFrame.new(0, -h / 2 - 0.045, -sd / 2 - 0.008),
			color = sillColor,
			role = "WindowSill",
			material = Enum.Material.Limestone,
			castShadow = false,
			weathering = weathering,
		})
	end
end

local function flagsFor(spec: any, style: any, rng: Random): any
	local weathering = KitCommon.pickWeathering(style, rng)
	return {
		weathering = weathering,
		variant = rng:NextInteger(1, #DAYLIGHT_BACKS),
		sill = spec.sill == true,
	}
end

local function templateFor(spec: any, style: any, lod: KitCommon.Lod, flags: any): Model
	local p = preset(spec)
	local key = table.concat({
		spec.type or "apartment",
		KitCommon.fmt(spec.width),
		KitCommon.fmt(spec.height),
		tostring(spec.cols or p.cols),
		if flags.sill then "S" else "-",
		KitCommon.colorKey(KitCommon.get(style, "frameColor", p.frameColor)),
		KitCommon.colorKey(KitCommon.get(style, "glassColor", p.glassColor)),
		KitCommon.fmt(flags.weathering),
		tostring(flags.variant),
		lod,
	}, "|")
	return KitCommon.template("Window|" .. key, function(m: Model)
		local e = KitCommon.emitter(m, lod, nil)
		buildWindow(e, spec, style, lod, flags.variant, flags)
	end)
end

function WindowKit.build(
	parent: Instance,
	cf: CFrame,
	spec: WindowSpec,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local p = preset(spec)
	local want = KitCommon.normLod(lod or (budget and budget.lod))
	-- 업로드된 단일 MeshPart 창 템플릿이 있으면 1 MeshPart 로 즉시 배치
	if want ~= "far" then
		local meshTpl = findWindowMeshTemplate(windowTemplateName(spec, p))
		if meshTpl then
			local fd: number = opt(spec, style, p, "frameDepth", 0.07)
			local mr =
				instantiateWindowMesh(meshTpl, parent, cf, spec.width, spec.height, fd, budget)
			if mr then
				return mr
			end
		end
	end

	local rng = KitCommon.rng(seed)
	local flags = flagsFor(spec, style, rng)
	local chosen = KitCommon.fit(budget, want, function(l: KitCommon.Lod): number
		return KitCommon.templateParts(templateFor(spec, style, l, flags))
	end)
	if chosen == nil then
		return KitCommon.result(nil, nil)
	end
	local tpl = templateFor(spec, style, chosen, flags)
	local model, parts =
		KitCommon.instantiate(tpl, parent, cf, "Window_" .. (spec.type or "apartment"), budget)
	model:SetAttribute(KitCommon.KIT_ATTR, "WindowKit")
	model:SetAttribute(KitCommon.LOD_ATTR, chosen)
	model:SetAttribute(KitCommon.WEATHER_ATTR, flags.weathering)
	return { model = model, instances = parts, parts = #parts, lod = chosen, dropped = 0 }
end

function WindowKit.estimate(spec: WindowSpec, style: any?, seed: any?, lod: any?): number
	local flags = flagsFor(spec, style, KitCommon.rng(seed))
	return KitCommon.templateParts(templateFor(spec, style, KitCommon.normLod(lod), flags))
end

function WindowKit.grid(
	parent: Instance,
	cf: CFrame,
	spec: any,
	style: any?,
	seed: any?,
	lod: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local rng = KitCommon.rng(seed)
	local folder = KitCommon.newModel(
		parent,
		"WindowGrid",
		"WindowKit",
		KitCommon.normLod(lod or (budget and budget.lod))
	)
	local out = KitCommon.result(folder, nil)
	local floors: number = spec.floors or 1
	local fh: number = spec.floorHeight or 3.0
	local startFloor: number = spec.startFloor or 2
	local cols: number = math.max(1, spec.columns or 2)
	local sillH: number = spec.sillHeight or 0.9
	local win = spec.window
	local skip: ((number, number) -> boolean)? = spec.skip
	local pitch = spec.width / cols
	local slots = {}
	for f = startFloor, floors do
		for c = 1, cols do
			if skip ~= nil and skip(f, c) then
				continue
			end
			local x = -spec.width / 2 + pitch * (c - 0.5)
			local y = (f - 1) * fh + sillH + win.height / 2
			table.insert(slots, {
				cf = cf * CFrame.new(x, y, 0),
				seed = rng:NextInteger(1, 2 ^ 30),
				floor = f,
			})
		end
	end
	local want = KitCommon.normLod(lod or (budget and budget.lod))
	local uniform = KitCommon.fit(budget, want, function(l: KitCommon.Lod): number
		local total = 0
		for _, s in slots do
			local slotLod: KitCommon.Lod = if l == "near" and s.floor >= 4 then "mid" else l
			local flags = flagsFor(win, style, KitCommon.rng(s.seed))
			total += KitCommon.templateParts(templateFor(win, style, slotLod, flags))
		end
		return total
	end)
	local placeLod: KitCommon.Lod = uniform or "far"
	for _, s in slots do
		-- 4층 이상 상층부는 자동으로 mid(2파트)로 경량화
		local slotLod: KitCommon.Lod = if placeLod == "near" and s.floor >= 4
			then "mid"
			else placeLod
		local r = WindowKit.build(folder, s.cf, win, style, s.seed, slotLod, budget)
		KitCommon.merge(out, r)
	end
	out.lod = placeLod
	return out
end

function WindowKit.band(
	parent: Instance,
	cf: CFrame,
	spec: {
		width: number,
		height: number,
		floors: number,
		floorHeight: number,
		startFloor: number?,
		sillHeight: number?,
	},
	style: any?,
	budget: KitCommon.Budget?
): KitCommon.KitResult
	local e = KitCommon.emitter(parent, "far", budget)
	local rawGlass = KitCommon.get(style, "glassColor", SKY_GLASS)
	local glass = daylightGlass(rawGlass)
	for f = spec.startFloor or 2, spec.floors do
		local y = (f - 1) * spec.floorHeight + (spec.sillHeight or 0.9) + spec.height / 2
		local back = DAYLIGHT_BACKS[(f % #DAYLIGHT_BACKS) + 1]
		KitCommon.add(e, {
			name = string.format("WindowBandBack_F%d", f),
			size = Vector3.new(spec.width, spec.height, 0.012),
			cf = cf * CFrame.new(0, y, -0.012),
			color = back,
			role = "InteriorBacking",
			material = Enum.Material.SmoothPlastic,
			castShadow = false,
		})
		KitCommon.add(e, {
			name = string.format("WindowBand_F%d", f),
			size = Vector3.new(spec.width, spec.height, 0.016),
			cf = cf * CFrame.new(0, y, -0.026),
			color = glass,
			role = "WindowGlass",
			material = Enum.Material.Glass,
			transparency = 0.38,
			reflectance = 0.40,
			castShadow = false,
		})
	end
	return KitCommon.result(nil, e)
end

return WindowKit
