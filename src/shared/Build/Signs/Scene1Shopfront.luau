--!strict
--!native
-- Scene1Shopfront: 1층 상가 유리창 깊이·따뜻한 실내등·진열대·커튼·롤셔터·외부 소품 빌더.
-- - 텅 빈 파란 유리(Storefront_*)를 투명한 다크 글라스로 전환하고 뒤쪽에 업종별 깊이 디오라마를 배치한다.
-- - 실내 상가(model:GetAttribute("interior") ~= nil)는 시야와 통로를 절대 막지 않고 천장 조명·선반만 보강한다.
-- - 미검증 상가는 가짜 상호 없이 닫힌 롤셔터·커튼·불투명 시트지로 믿을 만한 중립 전면을 만든다.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Scene1Types = require(script.Parent.Scene1Types)
local Scene1Validator = require(script.Parent.Scene1Validator)

local Scene1Shopfront = {}

local SPM = Config.StudsPerMeter
local FONT_KOREAN = Geometry.KOREAN_FONT
local CUSTOM_ATTR = "Scene1CustomSign"

local COLORS = {
	glassClear = Color3.fromRGB(32, 42, 48),
	glassClosed = Color3.fromRGB(36, 44, 50),
	glassSideNeutral = Color3.fromRGB(42, 46, 52),
	warmWall = Color3.fromRGB(240, 228, 206),
	cafeWood = Color3.fromRGB(168, 122, 78),
	cafeCounterTop = Color3.fromRGB(236, 228, 214),
	cafeBack = Color3.fromRGB(218, 198, 168),
	martBack = Color3.fromRGB(246, 244, 238),
	academyBack = Color3.fromRGB(242, 238, 228),
	darkInterior = Color3.fromRGB(98, 102, 106),
	darkInteriorFloor = Color3.fromRGB(144, 146, 148),
	warmGlow = Color3.fromRGB(255, 230, 180),
	warmAmbient = Color3.fromRGB(224, 194, 150),
	coolGlow = Color3.fromRGB(246, 248, 252),
	curtainCream = Color3.fromRGB(242, 238, 230),
	curtainPleat = Color3.fromRGB(220, 216, 208),
	curtainRod = Color3.fromRGB(132, 136, 142),
	frostedFilm = Color3.fromRGB(232, 236, 240),
	frostedDivider = Color3.fromRGB(174, 180, 186),
	shutterMetal = Color3.fromRGB(162, 166, 172),
	shutterGroove = Color3.fromRGB(116, 120, 126),
	shutterLock = Color3.fromRGB(64, 68, 74),
	shelfMetal = Color3.fromRGB(196, 200, 204),
	potTerra = Color3.fromRGB(154, 86, 58),
	potCharcoal = Color3.fromRGB(58, 60, 64),
	leafGreen = Color3.fromRGB(56, 102, 48),
	yellowFrame = Color3.fromRGB(226, 186, 48),
	creamFrame = Color3.fromRGB(238, 236, 230),
	posterPaper = Color3.fromRGB(244, 242, 236),
	basketBlue = Color3.fromRGB(56, 106, 162),
	basketCream = Color3.fromRGB(222, 214, 196),
}

local DISTRICT_CENTER = Vector3.new(60, 0, 30)
local NEAR_R = 230
local MID_R = 520

local function tierFor(ctx: Scene1Types.BuildingCtx): "near" | "mid" | "far"
	local ox = if type(ctx.ox) == "number" and ctx.ox == ctx.ox then ctx.ox else 0
	local oz = if type(ctx.oz) == "number" and ctx.oz == ctx.oz then ctx.oz else 0
	local d = (Vector3.new(ox, 0, oz) - DISTRICT_CENTER).Magnitude
	if d < NEAR_R then
		return "near"
	elseif d < MID_R then
		return "mid"
	end
	return "far"
end

local PRODUCT_PALETTE: { Color3 } = {
	Color3.fromRGB(182, 76, 68),
	Color3.fromRGB(66, 124, 86),
	Color3.fromRGB(208, 170, 74),
	Color3.fromRGB(72, 106, 152),
	Color3.fromRGB(222, 216, 202),
	Color3.fromRGB(156, 106, 76),
}

type WallFrame = {
	origin: Vector3,
	uVec: Vector3,
	nVec: Vector3,
	wallW: number,
	rotY: number,
	actualFace: string,
}

local function safeFinite(n: number?, fallback: number): number
	if type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge then
		return n
	end
	return fallback
end

local function makeWallFrame(ctx: Scene1Types.BuildingCtx, face: Scene1Types.FaceSide): WallFrame
	local ox = safeFinite(ctx.ox, 0)
	local oz = safeFinite(ctx.oz, 0)
	local w = math.max(1.5, safeFinite(ctx.width, 8))
	local d = math.max(1.5, safeFinite(ctx.depth, 8))
	local actual: string
	if face == "front" or face == "corner" then
		actual = ctx.facing
	elseif face == "back" then
		actual = if ctx.facing == "south" then "north" else "south"
	else
		actual = face
	end
	if actual == "south" then
		return {
			origin = Vector3.new(ox, 0, oz + d / 2),
			uVec = Vector3.new(1, 0, 0),
			nVec = Vector3.new(0, 0, 1),
			wallW = w,
			rotY = 0,
			actualFace = actual,
		}
	elseif actual == "north" then
		return {
			origin = Vector3.new(ox, 0, oz - d / 2),
			uVec = Vector3.new(-1, 0, 0),
			nVec = Vector3.new(0, 0, -1),
			wallW = w,
			rotY = 180,
			actualFace = actual,
		}
	elseif actual == "east" then
		return {
			origin = Vector3.new(ox + w / 2, 0, oz),
			uVec = Vector3.new(0, 0, -1),
			nVec = Vector3.new(1, 0, 0),
			wallW = d,
			rotY = 90,
			actualFace = actual,
		}
	end
	return {
		origin = Vector3.new(ox - w / 2, 0, oz),
		uVec = Vector3.new(0, 0, 1),
		nVec = Vector3.new(-1, 0, 0),
		wallW = d,
		rotY = -90,
		actualFace = actual,
	}
end

local function addBox(
	parent: Instance,
	created: { Instance },
	name: string,
	role: string,
	sizeM: Vector3,
	posM: Vector3,
	rotY: number,
	color: Color3,
	material: Enum.Material,
	transparency: number?
): Part
	local p = Geometry.box({
		name = name,
		size = sizeM,
		position = posM,
		color = color,
		parent = parent,
		material = material,
		rotationY = rotY,
		canCollide = false,
		castShadow = false,
		transparency = transparency,
	})
	p.CanTouch = false
	p:SetAttribute("Role", role)
	table.insert(created, p)
	return p
end

-- 기존 Shophouse 의 두꺼운 불투명 유리(0.02..0.14m)를 얇은 건축 유리판(0.114..0.136m)으로 다듬어
-- 유리 뒤쪽 0.014..0.100m 에 실제 깊이 공간을 확보하고, 구형 WindowPrivacyFilm* 및
-- FacadeDetail 의 1.58m 창 가로지름 ShutterBox 를 제거한다.
-- streetFaces 에 없는 측벽 유리는 칙칙한 원색 파랑 대신 차분한 건축 스모크 유리로 정돈한다.
local function upgradeStorefrontGlass(
	model: Model,
	isOpen: boolean,
	ctx: Scene1Types.BuildingCtx,
	streetFaces: { Scene1Types.FaceSide }
)
	local frontZSign = if ctx.facing == "south" then 1 else -1
	local faceSet: { [string]: boolean } = {}
	for _, f in streetFaces do
		if f == "front" or f == "corner" then
			faceSet.front = true
		else
			faceSet[f] = true
		end
	end

	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end
		local nm = child.Name
		if string.sub(nm, 1, 17) == "WindowPrivacyFilm" or nm == "ShutterBox" then
			child:Destroy()
		elseif string.sub(nm, 1, 11) == "Storefront_" and not string.find(nm, "Back", 1, true) then
			local isEast = string.sub(nm, 1, 16) == "Storefront_east_"
			local isWest = string.sub(nm, 1, 16) == "Storefront_west_"
			local sideKey = if isEast then "east" elseif isWest then "west" else "front"
			if not faceSet[sideKey] then
				child.Color = COLORS.glassSideNeutral
				child.Material = Enum.Material.Glass
				child.Transparency = 0.24
				child.Reflectance = 0.10
				child.CastShadow = false
				child:SetAttribute("Role", "ShopGlassUpgraded")
				continue
			end
			if child:GetAttribute("Role") ~= "ShopGlassUpgraded" then
				local thin = 0.022 * SPM
				local shift = 0.045 * SPM
				if isEast then
					if child.Size.X < child.Size.Z then
						child.Size = Vector3.new(thin, child.Size.Y, child.Size.Z)
						child.Position = child.Position + Vector3.new(shift, 0, 0)
					end
				elseif isWest then
					if child.Size.X < child.Size.Z then
						child.Size = Vector3.new(thin, child.Size.Y, child.Size.Z)
						child.Position = child.Position + Vector3.new(-shift, 0, 0)
					end
				elseif child.Size.Z < child.Size.X then
					child.Size = Vector3.new(child.Size.X, child.Size.Y, thin)
					child.Position = child.Position + Vector3.new(0, 0, frontZSign * shift)
				end
			end
			child.Color = if isOpen then COLORS.glassClear else COLORS.glassClosed
			child.Material = Enum.Material.Glass
			child.Transparency = if isOpen then 0.66 else 0.50
			child.Reflectance = if isOpen then 0.12 else 0.16
			child.CastShadow = false
			child:SetAttribute("Role", "ShopGlassUpgraded")
		elseif string.sub(nm, 1, 17) == "EntranceDoorGlass" then
			child.Color = COLORS.glassClear
			child.Material = Enum.Material.Glass
			child.Transparency = 0.62
			child.Reflectance = 0.12
			child.CastShadow = false
			child:SetAttribute("Role", "ShopGlassUpgraded")
		end
	end
end

-- 문·유리 앞면(0.155m, Y=1.65m, 유리 0.136m 바깥)에 붙이는 무로고 안내 포스터(Glass 렌더 컬링 방지).
local function buildWindowPosters(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	posters: { string },
	span: number
)
	local count = math.min(#posters, 3)
	for i = 1, count do
		local safeTxt = Scene1Validator.stripPhoneNumbers(posters[i])
		if safeTxt == "" then
			continue
		end
		local u = -span * 0.24 + (i - 1) * math.min(1.5, span * 0.26)
		local pw, ph = 0.50, 0.70
		local sheet = addBox(
			parent,
			created,
			string.format("ShopPoster_%d", i),
			"ShopPoster",
			Vector3.new(pw, ph, 0.012),
			wf.origin + wf.uVec * u + Vector3.new(0, 1.65, 0) + wf.nVec * 0.155,
			wf.rotY,
			COLORS.posterPaper,
			Enum.Material.SmoothPlastic
		)
		sheet:SetAttribute(CUSTOM_ATTR, true)

		local gui = Instance.new("SurfaceGui")
		gui.Name = "PosterGui"
		gui.Face = Enum.NormalId.Back
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(96, 134)
		gui.MaxDistance = 90
		gui.LightInfluence = 0.92
		gui.ZOffset = 0.02
		gui.Parent = sheet

		local box = Instance.new("Frame")
		box.Name = "Box"
		box.Size = UDim2.fromScale(1, 1)
		box.BackgroundTransparency = 1
		box.Parent = gui

		local border = Instance.new("UIStroke")
		border.Color = Color3.fromRGB(168, 166, 160)
		border.Thickness = 2
		border.Transparency = 0.45
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		border.Parent = box

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.08, 0)
		pad.PaddingRight = UDim.new(0.08, 0)
		pad.PaddingTop = UDim.new(0.10, 0)
		pad.PaddingBottom = UDim.new(0.10, 0)
		pad.Parent = box

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Text = safeTxt
		lbl.TextWrapped = true
		lbl.TextScaled = true
		lbl.TextColor3 = if string.find(safeTxt, "임대", 1, true)
			then Color3.fromRGB(168, 36, 36)
			else Color3.fromRGB(34, 48, 86)
		lbl.FontFace = Font.new(FONT_KOREAN, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		lbl.Parent = box

		local tc = Instance.new("UITextSizeConstraint")
		tc.MaxTextSize = 36
		tc.MinTextSize = 8
		tc.Parent = lbl

		local st = Instance.new("UIStroke")
		st.Color = lbl.TextColor3
		st.Thickness = 1.3
		st.Parent = lbl
	end
end

-- 업종별 유리창 안쪽 깊이 디오라마 (비실내 상가 전용: 벽면 0.016..0.098m 깊이 공간에 배치).
-- 주의: Roblox Glass 재질 뒤에서는 Transparency > 0 파트가 렌더 컬링되므로,
-- 유리 뒤 모든 디오라마·커튼·불투명 필름 파트는 반드시 Transparency = 0(불투명)으로 만든다.
local function buildWindowDiorama(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	profile: Scene1Types.ShopfrontProfile,
	ctx: Scene1Types.BuildingCtx,
	tier: "near" | "mid" | "far"
)
	local span = math.max(1.8, math.min(wf.wallW - 0.35, wf.wallW * 0.78))
	local tr = profile.windowTreatment
	local isHero = profile.heroTier == "hero_five" or profile.heroTier == "hero_secondary"
	local isNear = tier == "near"

	if tier == "far" then
		local simpleCol = if tr == "shutter_closed"
			then COLORS.shutterMetal
			elseif tr == "warm_cafe" then COLORS.cafeBack
			elseif tr == "open_display" then COLORS.martBack
			elseif tr == "posters_rental" then COLORS.darkInterior
			else COLORS.warmWall
		addBox(
			parent,
			created,
			"FarShopBack",
			"ShopInteriorBack",
			Vector3.new(span - 0.08, 2.22, 0.02),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.025,
			wf.rotY,
			simpleCol,
			if tr == "shutter_closed" then Enum.Material.Metal else Enum.Material.SmoothPlastic
		)
		return
	end

	if tr == "shutter_closed" then
		-- 미검증/휴무 상가: 현실적인 회색 금속 롤셔터 슬랫 + 하단 T바 + 중앙 잠금판
		addBox(
			parent,
			created,
			"ClosedShutterBack",
			"RollShutterSlat",
			Vector3.new(span, 2.22, 0.028),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.048,
			wf.rotY,
			COLORS.shutterMetal,
			Enum.Material.Metal
		)
		local slatRows = if isNear then 7 else 4
		local stepY = if isNear then 0.28 else 0.48
		for r = 1, slatRows do
			local sy = 0.44 + (r - 1) * stepY
			addBox(
				parent,
				created,
				string.format("ShutterGroove_%d", r),
				"RollShutterSlat",
				Vector3.new(span - 0.08, 0.022, 0.018),
				wf.origin + Vector3.new(0, sy, 0) + wf.nVec * 0.064,
				wf.rotY,
				COLORS.shutterGroove,
				Enum.Material.Metal
			)
		end
		addBox(
			parent,
			created,
			"ShutterBottomBar",
			"RollShutterSlat",
			Vector3.new(span, 0.085, 0.036),
			wf.origin + Vector3.new(0, 0.29, 0) + wf.nVec * 0.078,
			wf.rotY,
			Color3.fromRGB(92, 96, 102),
			Enum.Material.Metal
		)
		addBox(
			parent,
			created,
			"ShutterLockPlate",
			"RollShutterSlat",
			Vector3.new(0.16, 0.07, 0.016),
			wf.origin + Vector3.new(0, 0.38, 0) + wf.nVec * 0.086,
			wf.rotY,
			COLORS.shutterLock,
			Enum.Material.Metal
		)
		return
	end

	if tr == "neutral_curtain" or tr == "curtain_sheer" then
		-- 흰색/크림 시어 커튼 주름(앞뒤 교차 깊이) + 상단 커튼봉 + 하단 불투명 시트지 (강남1길 83, 88-3 실측)
		addBox(
			parent,
			created,
			"CurtainBackGlow",
			"ShopInteriorBack",
			Vector3.new(span - 0.08, 2.22, 0.018),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.018,
			wf.rotY,
			if tr == "curtain_sheer" then COLORS.warmWall else Color3.fromRGB(168, 166, 160),
			Enum.Material.SmoothPlastic
		)
		local pleats = if isNear then math.clamp(math.floor(span / 0.52), 5, 14) else 5
		local pw = (span - 0.14) / pleats
		for i = 1, pleats do
			local u = -(span - 0.14) / 2 + pw * (i - 0.5)
			local isFrontPleat = (i % 2 == 0)
			addBox(
				parent,
				created,
				string.format("CurtainPleat_%d", i),
				"ShopCurtain",
				Vector3.new(pw * 0.78, 1.98, 0.024),
				wf.origin
					+ wf.uVec * u
					+ Vector3.new(0, 1.42, 0)
					+ wf.nVec * (if isFrontPleat then 0.056 else 0.042),
				wf.rotY,
				if isFrontPleat then COLORS.curtainCream else COLORS.curtainPleat,
				Enum.Material.Fabric
			)
		end
		addBox(
			parent,
			created,
			"CurtainRod",
			"ShopFixture",
			Vector3.new(span - 0.08, 0.03, 0.024),
			wf.origin + Vector3.new(0, 2.40, 0) + wf.nVec * 0.064,
			wf.rotY,
			COLORS.curtainRod,
			Enum.Material.Metal
		)
		-- 하부 흰색 불투명 시트지 + 상단 은색 마감 띠 (강남1길 88-3 샷 05/07 실측)
		addBox(
			parent,
			created,
			"LowerFrostedBand",
			"ShopFrostFilm",
			Vector3.new(span - 0.06, 0.72, 0.016),
			wf.origin + Vector3.new(0, 0.61, 0) + wf.nVec * 0.092,
			wf.rotY,
			COLORS.frostedFilm,
			Enum.Material.SmoothPlastic
		)
		addBox(
			parent,
			created,
			"LowerFrostedDivider",
			"ShopFrostFilm",
			Vector3.new(span - 0.06, 0.032, 0.018),
			wf.origin + Vector3.new(0, 0.985, 0) + wf.nVec * 0.096,
			wf.rotY,
			COLORS.frostedDivider,
			Enum.Material.Metal
		)
		if tr == "curtain_sheer" then
			local cove = addBox(
				parent,
				created,
				"ShopInteriorGlowCove",
				"ShopLamp",
				Vector3.new(span * 0.80, 0.06, 0.028),
				wf.origin + Vector3.new(0, 2.34, 0) + wf.nVec * 0.044,
				wf.rotY,
				COLORS.warmGlow,
				Enum.Material.SmoothPlastic
			)
			CollectionService:AddTag(cove, Geometry.NIGHT_LENS_TAG)
		end
		return
	end

	if tr == "frosted_lower" then
		-- 상단 맑은 유리(따뜻한 실내등) + 하단 62% 불투명 에칭 필름 + 이중 헤어라인 + 세로 구획선
		addBox(
			parent,
			created,
			"FrostedBack",
			"ShopInteriorBack",
			Vector3.new(span - 0.08, 2.22, 0.018),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.018,
			wf.rotY,
			COLORS.warmWall,
			Enum.Material.SmoothPlastic
		)
		addBox(
			parent,
			created,
			"FrostedLowerFilm",
			"ShopFrostFilm",
			Vector3.new(span - 0.06, 1.36, 0.016),
			wf.origin + Vector3.new(0, 0.93, 0) + wf.nVec * 0.092,
			wf.rotY,
			COLORS.frostedFilm,
			Enum.Material.SmoothPlastic
		)
		for _, sy in { 1.56, 1.65 } do
			addBox(
				parent,
				created,
				"FrostedStripe",
				"ShopFrostFilm",
				Vector3.new(span - 0.06, 0.032, 0.018),
				wf.origin + Vector3.new(0, sy, 0) + wf.nVec * 0.096,
				wf.rotY,
				COLORS.frostedDivider,
				Enum.Material.SmoothPlastic
			)
		end
	elseif tr == "warm_cafe" then
		-- 카페/식당: 따뜻한 다크우드 배경 + 원목 카운터(상판 마감) + 2단 선반 + 펜던트 조명
		addBox(
			parent,
			created,
			"CafeBackWall",
			"ShopInteriorBack",
			Vector3.new(span - 0.08, 2.22, 0.018),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.018,
			wf.rotY,
			COLORS.cafeBack,
			Enum.Material.WoodPlanks
		)
		addBox(
			parent,
			created,
			"CafeCounter",
			"ShopShelf",
			Vector3.new(span * 0.72, 0.80, 0.044),
			wf.origin + wf.uVec * (span * 0.06) + Vector3.new(0, 0.65, 0) + wf.nVec * 0.052,
			wf.rotY,
			COLORS.cafeWood,
			Enum.Material.Wood
		)
		addBox(
			parent,
			created,
			"CafeCounterTop",
			"ShopShelf",
			Vector3.new(span * 0.74, 0.045, 0.056),
			wf.origin + wf.uVec * (span * 0.06) + Vector3.new(0, 1.07, 0) + wf.nVec * 0.060,
			wf.rotY,
			COLORS.cafeCounterTop,
			Enum.Material.SmoothPlastic
		)
		for _, sy in { 1.44, 1.82 } do
			addBox(
				parent,
				created,
				"CafeShelf",
				"ShopShelf",
				Vector3.new(span * 0.68, 0.04, 0.044),
				wf.origin + wf.uVec * (span * 0.06) + Vector3.new(0, sy, 0) + wf.nVec * 0.050,
				wf.rotY,
				COLORS.cafeWood,
				Enum.Material.Wood
			)
		end
		if isHero and isNear then
			local itemCount = math.clamp(math.floor(span / 1.1), 4, 8)
			for i = 1, itemCount do
				local u = -span * 0.26 + (i - 1) * (span * 0.56 / math.max(1, itemCount - 1))
				local col = PRODUCT_PALETTE[(i % #PRODUCT_PALETTE) + 1]
				local ih = 0.16 + (i % 3) * 0.04
				addBox(
					parent,
					created,
					string.format("CafeProp_%d", i),
					"ShopGoods",
					Vector3.new(0.14, ih, 0.032),
					wf.origin + wf.uVec * u + Vector3.new(0, 1.46 + ih / 2, 0) + wf.nVec * 0.064,
					wf.rotY,
					col,
					Enum.Material.SmoothPlastic
				)
			end
		end
		local lampCount = if isHero and isNear then 3 elseif isNear then 2 else 1
		for pIdx = 1, lampCount do
			local pu = if lampCount == 3
				then -span * 0.28 + (pIdx - 1) * (span * 0.28)
				else -span * 0.20 + (pIdx - 1) * (span * 0.40)
			addBox(
				parent,
				created,
				string.format("CafePendantCord_%d", pIdx),
				"ShopFixture",
				Vector3.new(0.02, 0.40, 0.02),
				wf.origin + wf.uVec * pu + Vector3.new(0, 2.22, 0) + wf.nVec * 0.068,
				wf.rotY,
				Color3.fromRGB(36, 36, 38),
				Enum.Material.Metal
			)
			local bulb = addBox(
				parent,
				created,
				string.format("CafePendantLamp_%d", pIdx),
				"ShopLamp",
				Vector3.new(0.18, 0.13, 0.042),
				wf.origin + wf.uVec * pu + Vector3.new(0, 1.98, 0) + wf.nVec * 0.072,
				wf.rotY,
				COLORS.warmGlow,
				Enum.Material.SmoothPlastic
			)
			CollectionService:AddTag(bulb, Geometry.NIGHT_LENS_TAG)
		end
	elseif tr == "open_display" or tr == "academy_bright" then
		-- 마트/문구/학원: 밝은 실내 배경 + 3단 진열대/책장 + 다채로운 상품/책 블록(무로고)
		local backCol = if tr == "open_display" then COLORS.martBack else COLORS.academyBack
		addBox(
			parent,
			created,
			"DisplayBackWall",
			"ShopInteriorBack",
			Vector3.new(span - 0.08, 2.22, 0.018),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.018,
			wf.rotY,
			backCol,
			Enum.Material.SmoothPlastic
		)
		for rowIdx, sy in { 0.72, 1.24, 1.74 } do
			addBox(
				parent,
				created,
				string.format("DisplayShelf_%d", rowIdx),
				"ShopShelf",
				Vector3.new(span * 0.76, 0.04, 0.044),
				wf.origin + Vector3.new(0, sy, 0) + wf.nVec * 0.050,
				wf.rotY,
				if tr == "academy_bright" then COLORS.cafeWood else COLORS.shelfMetal,
				if tr == "academy_bright" then Enum.Material.Wood else Enum.Material.Metal
			)
			if isNear and (isHero or rowIdx <= 2) then
				local blocks = math.clamp(math.floor(span / 1.25), 3, 7)
				for bi = 1, blocks do
					local u = -span * 0.32 + (bi - 1) * (span * 0.64 / math.max(1, blocks - 1))
					local col = PRODUCT_PALETTE[((bi + rowIdx * 2) % #PRODUCT_PALETTE) + 1]
					local bh = 0.22 + ((bi + rowIdx) % 3) * 0.05
					addBox(
						parent,
						created,
						string.format("DisplayItem_%d_%d", rowIdx, bi),
						"ShopGoods",
						Vector3.new(0.40, bh, 0.032),
						wf.origin
							+ wf.uVec * u
							+ Vector3.new(0, sy + 0.02 + bh / 2, 0)
							+ wf.nVec * 0.066,
						wf.rotY,
						col,
						Enum.Material.SmoothPlastic
					)
				end
			end
		end
	elseif tr == "posters_rental" then
		-- 강남7길 1 실측: 깊은 어두운 1층 통유리 내부 공간 + 바닥선 대비 띠
		addBox(
			parent,
			created,
			"DarkShopDepth",
			"ShopInteriorBack",
			Vector3.new(span - 0.08, 2.22, 0.018),
			wf.origin + Vector3.new(0, 1.36, 0) + wf.nVec * 0.018,
			wf.rotY,
			COLORS.darkInterior,
			Enum.Material.Concrete
		)
		addBox(
			parent,
			created,
			"DarkShopFloorLine",
			"ShopInteriorBack",
			Vector3.new(span - 0.12, 0.26, 0.024),
			wf.origin + Vector3.new(0, 0.38, 0) + wf.nVec * 0.032,
			wf.rotY,
			COLORS.darkInteriorFloor,
			Enum.Material.Concrete
		)
	end

	-- 상단 실내 천장 조명 띠 + 야간 따뜻한 실내 발광(낮에는 크림, 밤에는 따뜻한 상가 실내광)
	local stripCol = if tr == "open_display" then COLORS.coolGlow else COLORS.warmGlow
	local cove = addBox(
		parent,
		created,
		"ShopInteriorGlowCove",
		"ShopLamp",
		Vector3.new(span * 0.84, 0.12, 0.034),
		wf.origin + Vector3.new(0, 2.34, 0) + wf.nVec * 0.056,
		wf.rotY,
		stripCol,
		Enum.Material.SmoothPlastic
	)
	CollectionService:AddTag(cove, Geometry.NIGHT_LENS_TAG)
	if isNear and tr ~= "posters_rental" then
		local ambientPanel = addBox(
			parent,
			created,
			"ShopInteriorAmbientBand",
			"ShopLamp",
			Vector3.new(span * 0.78, 0.34, 0.016),
			wf.origin + Vector3.new(0, 2.02, 0) + wf.nVec * 0.028,
			wf.rotY,
			if tr == "open_display" then COLORS.coolGlow else COLORS.warmAmbient,
			Enum.Material.SmoothPlastic
		)
		CollectionService:AddTag(ambientPanel, Geometry.NIGHT_LENS_TAG)
	end
	if
		(isHero or profile.heroTier == "scene1_standard")
		and isNear
		and ctx.piloti ~= true
		and tr ~= "posters_rental"
	then
		Geometry.nightLight(cove, Enum.NormalId.Back, 118, 4.8, 1.2, stripCol)
	end
end

-- 외부 소품 (로드뷰에서 확인된 것만 배치: 화분, 진열 바구니, 미용실 사인볼 등)
local function buildOutsideGoods(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	goods: { Scene1Types.OutsideGood },
	ctx: Scene1Types.BuildingCtx
)
	if ctx.piloti == true or wf.wallW < 4.5 then
		return
	end
	-- 출입문은 남향일 때 -X, 북향일 때 +X → 바구니는 출입문 반대쪽에 배치
	local doorClearSign = if wf.actualFace == "south" then 1 else -1
	for _, g in goods do
		if g == "potted_plants" then
			for idx, side in { -1, 1 } do
				local pu = side * (wf.wallW * 0.36)
				addBox(
					parent,
					created,
					string.format("ShopPot_%d", idx),
					"ShopPlanter",
					Vector3.new(0.32, 0.34, 0.32),
					wf.origin + wf.uVec * pu + Vector3.new(0, 0.17, 0) + wf.nVec * 0.32,
					wf.rotY,
					if idx == 1 then COLORS.potTerra else COLORS.potCharcoal,
					Enum.Material.Concrete
				)
				addBox(
					parent,
					created,
					string.format("ShopPlant_%d", idx),
					"ShopPlanter",
					Vector3.new(0.42, 0.44, 0.42),
					wf.origin + wf.uVec * pu + Vector3.new(0, 0.52, 0) + wf.nVec * 0.32,
					wf.rotY,
					COLORS.leafGreen,
					Enum.Material.Grass
				)
			end
		elseif g == "baskets" then
			local bu = doorClearSign * (wf.wallW * 0.28)
			for tier = 1, 2 do
				addBox(
					parent,
					created,
					string.format("ShopBasket_%d", tier),
					"ShopGoods",
					Vector3.new(0.56, 0.28, 0.38),
					wf.origin
						+ wf.uVec * bu
						+ Vector3.new(0, 0.14 + (tier - 1) * 0.29, 0)
						+ wf.nVec * 0.34,
					wf.rotY,
					if tier == 1 then COLORS.basketBlue else COLORS.basketCream,
					Enum.Material.SmoothPlastic
				)
			end
		elseif g == "sign_ball" then
			-- 미용실 회전 사인볼 (금속 상하 캡 + 삼색 원통, 로고 없음)
			local su = doorClearSign * (wf.wallW * 0.38)
			local basePos = wf.origin + wf.uVec * su + Vector3.new(0, 1.82, 0) + wf.nVec * 0.28
			local colors = {
				Color3.fromRGB(214, 48, 54),
				Color3.fromRGB(242, 244, 246),
				Color3.fromRGB(38, 86, 168),
			}
			for seg = 1, 3 do
				local cy = basePos.Y - 0.18 + (seg - 1) * 0.18
				local pole = Instance.new("Part")
				pole.Name = string.format("BarberSignBall_%d", seg)
				pole.Anchored = true
				pole.CanCollide = false
				pole.CanTouch = false
				pole.CastShadow = false
				pole.Shape = Enum.PartType.Cylinder
				pole.Size = Vector3.new(0.18, 0.19, 0.19) * SPM
				pole.CFrame = CFrame.new(Vector3.new(basePos.X, cy, basePos.Z) * SPM)
					* CFrame.Angles(0, 0, math.rad(90))
				pole.Color = colors[seg]
				pole.Material = Enum.Material.SmoothPlastic
				pole:SetAttribute("Role", "ShopSignBall")
				pole.Parent = parent
				CollectionService:AddTag(pole, Geometry.NIGHT_LENS_TAG)
				table.insert(created, pole)
			end
			for _, sy in { -0.30, 0.30 } do
				addBox(
					parent,
					created,
					"BarberSignBallCap",
					"ShopSignBall",
					Vector3.new(0.22, 0.06, 0.22),
					basePos + Vector3.new(0, sy, 0),
					wf.rotY,
					Color3.fromRGB(48, 52, 58),
					Enum.Material.Metal
				)
			end
		end
	end
end

-- 강남1길 83 실측 특화 프레임: 우측 노란 직사각 창틀 + 좌측 크림 아치/액자 프레임 (샷 06 직접 대조)
local function buildHero83Frames(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	profile: Scene1Types.ShopfrontProfile
)
	-- 출입문 반대쪽에 노란 창틀 배치 (남향 +u, 북향 -u)
	local nonDoorSign = if wf.actualFace == "south" then 1 else -1
	if profile.yellowRightWindow then
		local rw = math.min(wf.wallW * 0.36, 3.2)
		local ru = nonDoorSign * wf.wallW * 0.24
		local baseY = 0.78
		local h = 1.48
		local t = 0.12
		local outD = 0.15
		for _, sy in { -1, 1 } do
			addBox(
				parent,
				created,
				"Hero83YellowFrameH",
				"ShopWindowTrim",
				Vector3.new(rw, t, 0.08),
				wf.origin
					+ wf.uVec * ru
					+ Vector3.new(0, baseY + h / 2 + sy * (h / 2 - t / 2), 0)
					+ wf.nVec * outD,
				wf.rotY,
				COLORS.yellowFrame,
				Enum.Material.SmoothPlastic
			)
		end
		for _, sx in { -1, 1 } do
			addBox(
				parent,
				created,
				"Hero83YellowFrameV",
				"ShopWindowTrim",
				Vector3.new(t, h, 0.08),
				wf.origin
					+ wf.uVec * (ru + sx * (rw / 2 - t / 2))
					+ Vector3.new(0, baseY + h / 2, 0)
					+ wf.nVec * outD,
				wf.rotY,
				COLORS.yellowFrame,
				Enum.Material.SmoothPlastic
			)
		end
	end
	if profile.archLeftWindow then
		local lw = math.min(wf.wallW * 0.34, 3.0)
		local lu = -nonDoorSign * wf.wallW * 0.24
		local outD = 0.15
		-- 좌측 흰색 격자 창살
		addBox(
			parent,
			created,
			"Hero83LeftGridH",
			"ShopWindowTrim",
			Vector3.new(lw, 0.07, 0.06),
			wf.origin + wf.uVec * lu + Vector3.new(0, 1.56, 0) + wf.nVec * outD,
			wf.rotY,
			COLORS.creamFrame,
			Enum.Material.Metal
		)
		addBox(
			parent,
			created,
			"Hero83LeftGridV",
			"ShopWindowTrim",
			Vector3.new(0.07, 1.95, 0.06),
			wf.origin + wf.uVec * lu + Vector3.new(0, 1.32, 0) + wf.nVec * outD,
			wf.rotY,
			COLORS.creamFrame,
			Enum.Material.Metal
		)
	end
end

function Scene1Shopfront.buildForBuilding(
	model: Model,
	profile: Scene1Types.ShopfrontProfile,
	ctx: Scene1Types.BuildingCtx
): (number, Scene1Types.CleanupHandle)
	local created: { Instance } = {}
	local handle: Scene1Types.CleanupHandle = {
		Cleanup = function()
			for _, inst in created do
				if inst.Parent then
					inst:Destroy()
				end
			end
			table.clear(created)
		end,
	}

	if profile.noSign then
		return 0, handle
	end

	local hasInterior = model:GetAttribute("interior") ~= nil
		or model:FindFirstChild("ShopFloor", true) ~= nil
	local isOpen = profile.windowTreatment ~= "shutter_closed"
	local tier = tierFor(ctx)
	upgradeStorefrontGlass(model, isOpen, ctx, profile.streetFaces)

	local folder = Instance.new("Folder")
	folder.Name = "Scene1Shopfront"
	folder.Parent = model
	table.insert(created, folder)

	for _, face in profile.streetFaces do
		if face == "corner" then
			continue
		end
		local wf = makeWallFrame(ctx, face)
		-- 실내 상가(enterable)는 출입 동선과 시야를 막지 않는다: 천장 발광 띠 + 포스터 + 외부 소품만.
		if not hasInterior and ctx.piloti ~= true then
			buildWindowDiorama(folder, created, wf, profile, ctx, tier)
		elseif hasInterior and ctx.piloti ~= true then
			-- 실내 상가용 상단 따뜻한 천장 조명 띠만
			local stripCol = if profile.windowTreatment == "open_display"
				then COLORS.coolGlow
				else COLORS.warmGlow
			local cove = addBox(
				folder,
				created,
				"OpenShopTopLight",
				"ShopLamp",
				Vector3.new(math.max(1.8, wf.wallW * 0.68), 0.08, 0.05),
				wf.origin + Vector3.new(0, 2.42, 0) + wf.nVec * 0.06,
				wf.rotY,
				stripCol,
				Enum.Material.SmoothPlastic
			)
			CollectionService:AddTag(cove, Geometry.NIGHT_LENS_TAG)
			Geometry.nightLight(cove, Enum.NormalId.Bottom, 120, 5.5, 1.4, stripCol)
		end

		if face == "front" then
			if profile.rentalPosters and #profile.rentalPosters > 0 then
				buildWindowPosters(
					folder,
					created,
					wf,
					profile.rentalPosters,
					math.max(2.0, wf.wallW * 0.78)
				)
			end
			if profile.yellowRightWindow or profile.archLeftWindow then
				buildHero83Frames(folder, created, wf, profile)
			end
			if tier == "near" and #profile.outsideGoods > 0 then
				buildOutsideGoods(folder, created, wf, profile.outsideGoods, ctx)
			end
		end
	end

	model:SetAttribute("Scene1ShopfrontBuilt", true)
	return #created, handle
end

return Scene1Shopfront
