--!strict
--!native
-- Scene1SignKit: 한국 거리 간판 8종 + 아파트 단지 외벽 도장·명판 + 학교 명판 제작기.
-- - 단면 평판 제거 + 알루미늄 프레임·브래킷·레이스웨이·입체 깊이 구성
-- - 전화번호 전면 차단: 실물에 번호가 있던 자리는 같은 크기·색의 읽을 수 없는 선(RedactedLine)으로 표현
-- - 한글 가중치·자간: BuilderSans(Bold/ExtraBold) + NotoSansCJKFallback + UIStroke 굵기 보정 + 미세 그림자
-- - 낮/밤 연동: 낮 LightInfluence=0.86~0.92(자연광·그림자 반영), 밤 NightLights가 SignSurfaceFixed/NightLens/NightLight 점등
-- - 해상도 독립 UI: UIPadding + TextScaled + UITextSizeConstraint + 종횡비 맞춤 CanvasSize + 네이티브 MaxDistance 컬링

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Scene1Types = require(script.Parent.Scene1Types)
local Scene1Validator = require(script.Parent.Scene1Validator)

local Scene1SignKit = {}

local SPM = Config.StudsPerMeter
local SIGN_TAG = "SignSurfaceFixed"
local CUSTOM_ATTR = "Scene1CustomSign"

local FONT_MIXED = "rbxasset://fonts/families/BuilderSans.json"
local FONT_KOREAN = Geometry.KOREAN_FONT

local FRAME_DARK = Color3.fromRGB(48, 52, 58)
local FRAME_ALU = Color3.fromRGB(162, 168, 174)
local BRACKET_STEEL = Color3.fromRGB(56, 60, 66)

type WallFrame = {
	origin: Vector3,
	uVec: Vector3,
	nVec: Vector3,
	wallW: number,
	rotY: number,
	actualFace: string,
}

local function isFinite(n: number?): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function safeFinite(n: number?, fallback: number): number
	if isFinite(n) then
		return n :: number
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

local function pickFont(text: string, bold: boolean): Font
	local ascii, total = 0, 0
	for i = 1, #text do
		local b = string.byte(text, i)
		if b > 32 then
			total += 1
			if b < 128 then
				ascii += 1
			end
		end
	end
	if total > 0 and ascii / total >= 0.55 then
		return Font.new(
			FONT_MIXED,
			if bold then Enum.FontWeight.ExtraBold else Enum.FontWeight.Bold,
			Enum.FontStyle.Normal
		)
	end
	return Font.new(FONT_KOREAN, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
end

local function hasHangul(text: string): boolean
	for i = 1, #text do
		if string.byte(text, i) >= 128 then
			return true
		end
	end
	return false
end

local function canvasForMeters(wM: number, hM: number, shortPx: number, maxLong: number?): Vector2
	local sw = math.max(0.1, safeFinite(wM, 2.0))
	local sh = math.max(0.1, safeFinite(hM, 0.7))
	local lim = math.min(1024, maxLong or 1024)
	local aspect = math.max(0.10, sw / sh)
	-- 1:1 종횡비 보존: 긴 변이 lim(최대 1024)을 넘으면 짧은 변을 비례 축소해 가로 찌그러짐 0건 보장
	if aspect >= 1 then
		local rawW = shortPx * aspect
		if rawW <= lim then
			return Vector2.new(math.max(64, math.floor(rawW + 0.5)), shortPx)
		end
		return Vector2.new(lim, math.max(32, math.floor(lim / aspect + 0.5)))
	end
	local rawH = shortPx / aspect
	if rawH <= lim then
		return Vector2.new(shortPx, math.max(64, math.floor(rawH + 0.5)))
	end
	return Vector2.new(math.max(32, math.floor(lim * aspect + 0.5)), lim)
end

local function addNightSpotOnly(
	host: BasePart,
	face: Enum.NormalId,
	angle: number,
	rangeM: number,
	brightness: number,
	color: Color3
)
	local light = Instance.new("SpotLight")
	light.Face = face
	light.Angle = angle
	light.Range = math.min(60, rangeM * SPM)
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Enabled = false
	light.Parent = host
	CollectionService:AddTag(light, Geometry.NIGHT_LIGHT_TAG)
end

local function addPart(
	parent: Instance,
	created: { Instance },
	name: string,
	role: string,
	sizeM: Vector3,
	posM: Vector3,
	rotY: number,
	color: Color3,
	material: Enum.Material,
	castShadow: boolean,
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
		castShadow = castShadow,
		transparency = transparency,
	})
	p.CanTouch = false
	p:SetAttribute("Role", role)
	table.insert(created, p)
	return p
end

local function attachSignGui(
	board: BasePart,
	face: Enum.NormalId,
	wM: number,
	hM: number,
	text: string,
	subText: string?,
	redactedPhoneLine: boolean?,
	fg: Color3,
	kind: Scene1Types.SignKind,
	maxDist: number,
	nightLit: boolean
): SurfaceGui
	-- 런타임 방어: 전화번호가 섞여 들어오면 제거하고 읽을 수 없는 가로선으로 대체
	local safeText, hadP1 = Scene1Validator.stripPhoneNumbers(text)
	local safeSub: string? = subText
	local hadP2 = false
	if safeSub and safeSub ~= "" then
		local cs, hp = Scene1Validator.stripPhoneNumbers(safeSub)
		safeSub = if cs ~= "" then cs else nil
		hadP2 = hp
	end
	local showRedacted = redactedPhoneLine == true or hadP1 or hadP2

	local shortPx = if kind == "projecting"
		then 96
		elseif kind == "window_lettering" then 88
		else 112
	local canvas = canvasForMeters(wM, hM, shortPx)

	local gui = Instance.new("SurfaceGui")
	gui.Name = if face == Enum.NormalId.Front then "SignFront" else "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = canvas
	gui.MaxDistance = maxDist
	gui.LightInfluence = if kind == "banner" or kind == "window_lettering" then 0.95 else 0.86
	gui.Brightness = 1
	gui.ZOffset = 0.04
	gui.ClipsDescendants = true
	gui.Parent = board

	local container = Instance.new("Frame")
	container.Name = "Box"
	container.Size = UDim2.fromScale(1, 1)
	container.BorderSizePixel = 0
	-- 야간 역광 균형:
	-- - lightbox / projecting: 반투명(0.46~0.52) 배경 채움으로 낮엔 원본색 100% 유지,
	--   밤엔 LightInfluence=0, Brightness=2.2 전환 시 과노출 블룸 없이 선명한 아크릴 역광 판을 구현.
	-- - 밝은 배경 channel(노란·흰 바탕): 동일하게 0.48 투명 채움으로 어두운 글자 가독성 확보.
	-- - 어두운 배경 channel: 배경 투명 유지 → 밤엔 금속 바탕은 어둡고 앞면 채널 문자만 발광.
	local bgCol = board.Color
	local bgLum = 0.299 * bgCol.R + 0.587 * bgCol.G + 0.114 * bgCol.B
	local isBacklitBox = nightLit and (kind == "lightbox" or kind == "projecting")
	local isLightChannel = nightLit and kind == "channel" and bgLum > 0.42
	if isBacklitBox then
		container.BackgroundTransparency = if bgLum > 0.50 then 0.28 else 0.34
		container.BackgroundColor3 = bgCol
	elseif isLightChannel then
		container.BackgroundTransparency = 0.30
		container.BackgroundColor3 = bgCol
	else
		container.BackgroundTransparency = 1
	end
	if kind == "window_lettering" then
		local frameStroke = Instance.new("UIStroke")
		frameStroke.Color = Color3.fromRGB(48, 52, 58)
		frameStroke.Thickness = 2
		frameStroke.Transparency = 0.55
		frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		frameStroke.Parent = container
	elseif kind == "standing" then
		local chalkBorder = Instance.new("UIStroke")
		chalkBorder.Color = Color3.fromRGB(222, 216, 200)
		chalkBorder.Thickness = 2
		chalkBorder.Transparency = 0.62
		chalkBorder.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		chalkBorder.Parent = container
	end
	container.Parent = gui

	local hasBottomRow = (safeSub ~= nil and safeSub ~= "") or showRedacted
	local boardAspect = safeFinite(wM, 2.0) / math.max(0.1, safeFinite(hM, 0.7))
	local isWideBoard = boardAspect >= 4.2
		and kind ~= "projecting"
		and kind ~= "window_lettering"
		and kind ~= "standing"
	local pad = Instance.new("UIPadding")
	local padX = if kind == "projecting"
		then 0.05
		elseif kind == "window_lettering" then 0.04
		elseif isWideBoard then 0.025
		else 0.05
	local padY = if kind == "projecting"
		then 0.03
		elseif kind == "window_lettering" then 0.05
		elseif isWideBoard and hasBottomRow then 0.03
		elseif isWideBoard then 0.05
		elseif hasBottomRow then 0.06
		else 0.09
	pad.PaddingLeft = UDim.new(padX, 0)
	pad.PaddingRight = UDim.new(padX, 0)
	pad.PaddingTop = UDim.new(padY, 0)
	pad.PaddingBottom = UDim.new(padY, 0)
	pad.Parent = container

	local mainScaleH = if hasBottomRow then (if isWideBoard then 0.74 else 0.68) else 1.0
	local isKorean = hasHangul(safeText)
	local needWrap = kind == "projecting"
		or kind == "standing"
		or string.find(safeText, "\n", 1, true) ~= nil
	local maxTxt = if kind == "projecting"
		then math.max(24, math.floor(canvas.X * 0.88))
		else math.max(22, math.floor(canvas.Y * mainScaleH * 0.94))

	if kind == "channel" or kind == "nameplate" then
		local shadow = Instance.new("TextLabel")
		shadow.Name = "Shadow"
		shadow.Size = UDim2.fromScale(1, mainScaleH)
		shadow.Position = UDim2.fromOffset(2, 2)
		shadow.BackgroundTransparency = 1
		shadow.Text = safeText
		-- Roblox 엔진 주의: TextScaled=true 이후 TextWrapped=false 를 쓰면 TextScaled 가 꺼진다.
		if needWrap then
			shadow.TextWrapped = true
		end
		shadow.TextScaled = true
		shadow.TextColor3 = Color3.fromRGB(14, 16, 20)
		shadow.TextTransparency = 0.58
		shadow.FontFace = pickFont(safeText, true)
		shadow.ZIndex = 1
		shadow.Parent = container

		local sc = Instance.new("UITextSizeConstraint")
		sc.MaxTextSize = maxTxt
		sc.MinTextSize = 8
		sc.Parent = shadow
	end

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, mainScaleH)
	label.Position = UDim2.fromScale(0, 0)
	label.BackgroundTransparency = 1
	label.Text = safeText
	if needWrap then
		label.TextWrapped = true
	end
	label.TextScaled = true
	label.TextColor3 = fg
	label.FontFace = pickFont(safeText, true)
	label.ZIndex = 2
	label.Parent = container

	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = maxTxt
	constraint.MinTextSize = 8
	constraint.Parent = label

	if isKorean then
		local stroke = Instance.new("UIStroke")
		stroke.Color = fg
		stroke.Thickness = if kind == "channel" then 2.2 elseif kind == "lightbox" then 1.8 else 1.5
		stroke.Transparency = 0.08
		stroke.LineJoinMode = Enum.LineJoinMode.Round
		stroke.Parent = label
	end

	if safeSub and safeSub ~= "" then
		local sub = Instance.new("TextLabel")
		sub.Name = "SubText"
		sub.Size = UDim2.fromScale(1, if isWideBoard then 0.24 else 0.30)
		sub.Position = UDim2.fromScale(0, if isWideBoard then 0.75 else 0.68)
		sub.BackgroundTransparency = 1
		sub.Text = safeSub
		sub.TextScaled = true
		sub.TextColor3 = fg
		sub.TextTransparency = 0.14
		sub.FontFace = pickFont(safeSub, false)
		sub.ZIndex = 2
		sub.Parent = container

		local subC = Instance.new("UITextSizeConstraint")
		subC.MaxTextSize = math.max(12, math.floor(canvas.Y * 0.26))
		subC.MinTextSize = 7
		subC.Parent = sub

		if hasHangul(safeSub) then
			local subStroke = Instance.new("UIStroke")
			subStroke.Color = fg
			subStroke.Thickness = 0.9
			subStroke.Transparency = 0.22
			subStroke.LineJoinMode = Enum.LineJoinMode.Round
			subStroke.Parent = sub
		end
	elseif showRedacted then
		-- 실물에 전화번호가 있던 자리: 같은 크기·색의 읽을 수 없는 가로선 3분절(숫자 0건)
		local row = Instance.new("Frame")
		row.Name = "RedactedLine"
		row.Size = UDim2.fromScale(0.42, if isWideBoard then 0.12 else 0.14)
		row.Position = UDim2.fromScale(0.29, if isWideBoard then 0.81 else 0.76)
		row.BackgroundTransparency = 1
		row.ZIndex = 2
		row.Parent = container

		for seg = 1, 3 do
			local bar = Instance.new("Frame")
			bar.Name = string.format("Seg_%d", seg)
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = fg
			bar.BackgroundTransparency = 0.28
			bar.Size = UDim2.fromScale(0.28, 1)
			bar.Position = UDim2.fromScale((seg - 1) * 0.36, 0)
			bar.Parent = row
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.4, 0)
			corner.Parent = bar
		end
	end

	board:SetAttribute(CUSTOM_ATTR, true)
	if nightLit then
		CollectionService:AddTag(board, SIGN_TAG)
	end
	return gui
end

function Scene1SignKit.stripLegacySigns(model: Model): number
	local removed = 0
	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end
		local nm = child.Name
		if
			string.sub(nm, 1, 8) == "ShopSign"
			or string.sub(nm, 1, 11) == "SubShopSign"
			or string.sub(nm, 1, 6) == "Awning"
			or nm == "VerticalSign"
			or nm == "BuildingNameplate"
		then
			child:Destroy()
			removed += 1
		end
	end
	return removed
end

local function buildChannelSign(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	spec: Scene1Types.SignSpec,
	b: Scene1Types.BoundsCheck,
	isHero: boolean,
	idx: number
)
	-- 1층은 StoneFrame(0.18m)·CornerPilaster(0.215m) 바깥(0.22m), 2층 이상은 FloorBand(0.08m)·WindowReveal(0.10m) 바깥(0.12m)
	local baseOut = if spec.floor == 1 then 0.22 else 0.12
	local panelD = 0.075
	local pos = wf.origin + wf.uVec * b.clampedOffsetU + Vector3.new(0, b.clampedY, 0)
	local trimCol = if spec.accent then spec.accent else FRAME_DARK

	addPart(
		parent,
		created,
		string.format("ChannelBacking_%d", idx),
		"SignBacking",
		Vector3.new(b.clampedWidth, b.clampedHeight, panelD),
		pos + wf.nVec * (baseOut + panelD / 2),
		wf.rotY,
		spec.bg,
		Enum.Material.Metal,
		false
	)
	local trimH = 0.045
	local trimD = panelD + 0.032
	for _, sy in { -1, 1 } do
		addPart(
			parent,
			created,
			string.format("ChannelTrim_%d", idx),
			"SignTrim",
			Vector3.new(b.clampedWidth + 0.04, trimH, trimD),
			pos
				+ wf.nVec * (baseOut + trimD / 2)
				+ Vector3.new(0, sy * (b.clampedHeight / 2 - trimH / 2), 0),
			wf.rotY,
			trimCol,
			Enum.Material.Metal,
			false
		)
	end
	local facePlate = addPart(
		parent,
		created,
		string.format("ChannelFace_%d", idx),
		"SignFace",
		Vector3.new(
			math.max(0.3, b.clampedWidth - 0.08),
			math.max(0.2, b.clampedHeight - trimH * 2.2),
			0.025
		),
		pos + wf.nVec * (baseOut + panelD + 0.015),
		wf.rotY,
		spec.bg,
		Enum.Material.SmoothPlastic,
		false
	)
	attachSignGui(
		facePlate,
		Enum.NormalId.Back,
		math.max(0.3, b.clampedWidth - 0.08),
		math.max(0.2, b.clampedHeight - trimH * 2.2),
		spec.text,
		spec.subText,
		spec.redactedPhoneLine,
		spec.fg,
		"channel",
		220,
		spec.nightLit
	)

	-- 벽면/파시아와 레이스웨이를 연결하는 스탠드오프 마운트 브래킷 (공중 부유 방지)
	local standoffDepth = if spec.floor == 1 then 0.06 else 0.13
	local bracketCount = if isHero
		then math.clamp(math.floor(b.clampedWidth / 3.0) + 1, 2, 3)
		elseif spec.floor == 1 then 2
		else 0
	for bi = 1, bracketCount do
		local frac = if bracketCount == 1 then 0 else ((bi - 1) / (bracketCount - 1) - 0.5)
		local bu = b.clampedOffsetU + frac * (b.clampedWidth * 0.72)
		addPart(
			parent,
			created,
			string.format("ChannelStandoff_%d_%d", idx, bi),
			"SignBracket",
			Vector3.new(0.06, 0.06, standoffDepth),
			wf.origin
				+ wf.uVec * bu
				+ Vector3.new(0, b.clampedY, 0)
				+ wf.nVec * (baseOut - standoffDepth / 2 + 0.01),
			wf.rotY,
			BRACKET_STEEL,
			Enum.Material.Metal,
			false
		)
	end
	-- 1층 핵심 채널 간판에만 은은한 하향 워시바 부여 (2층 이상 허공 흰 네온줄 현상 제거)
	if spec.nightLit and isHero and spec.floor == 1 then
		local wash = addPart(
			parent,
			created,
			string.format("ChannelGlowBar_%d", idx),
			"SignGlowBar",
			Vector3.new(b.clampedWidth * 0.78, 0.024, 0.032),
			pos
				+ wf.nVec * (baseOut + panelD + 0.036)
				+ Vector3.new(0, b.clampedHeight / 2 - 0.028, 0),
			wf.rotY,
			Color3.fromRGB(238, 224, 196),
			Enum.Material.SmoothPlastic,
			false
		)
		CollectionService:AddTag(wash, Geometry.NIGHT_LENS_TAG)
		Geometry.nightLight(
			wash,
			Enum.NormalId.Bottom,
			115,
			5.5,
			1.25,
			Color3.fromRGB(255, 240, 212)
		)
	end
end

local function buildLightboxSign(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	spec: Scene1Types.SignSpec,
	b: Scene1Types.BoundsCheck,
	isHero: boolean,
	idx: number
)
	local baseOut = if spec.floor == 1 then 0.22 else 0.12
	local boxD = 0.135
	local frameT = 0.048
	local pos = wf.origin + wf.uVec * b.clampedOffsetU + Vector3.new(0, b.clampedY, 0)
	local frameCol = FRAME_ALU

	addPart(
		parent,
		created,
		string.format("LightboxCase_%d", idx),
		"SignCase",
		Vector3.new(b.clampedWidth, b.clampedHeight, boxD),
		pos + wf.nVec * (baseOut + boxD / 2),
		wf.rotY,
		FRAME_DARK,
		Enum.Material.Metal,
		false
	)
	local bezelOut = baseOut + boxD + 0.012
	for _, sy in { -1, 1 } do
		addPart(
			parent,
			created,
			string.format("LightboxRimH_%d", idx),
			"SignTrim",
			Vector3.new(b.clampedWidth + 0.02, frameT, 0.032),
			pos + wf.nVec * bezelOut + Vector3.new(0, sy * (b.clampedHeight / 2 - frameT / 2), 0),
			wf.rotY,
			frameCol,
			Enum.Material.Metal,
			false
		)
	end
	for _, sx in { -1, 1 } do
		addPart(
			parent,
			created,
			string.format("LightboxRimV_%d", idx),
			"SignTrim",
			Vector3.new(frameT, b.clampedHeight, 0.032),
			pos + wf.nVec * bezelOut + wf.uVec * (sx * (b.clampedWidth / 2 - frameT / 2)),
			wf.rotY,
			frameCol,
			Enum.Material.Metal,
			false
		)
	end
	if spec.accent then
		addPart(
			parent,
			created,
			string.format("LightboxAccent_%d", idx),
			"SignAccent",
			Vector3.new(math.max(0.3, b.clampedWidth - frameT * 2.2), 0.068, 0.020),
			pos
				+ wf.nVec * (baseOut + boxD + 0.028)
				+ Vector3.new(0, -b.clampedHeight / 2 + frameT + 0.036, 0),
			wf.rotY,
			spec.accent,
			Enum.Material.SmoothPlastic,
			false
		)
	end
	-- 프레임 안쪽 6mm 어두운 가스켓 틈을 남겨 입체 베젤·아크릴 단차를 살린다
	local faceW = math.max(0.3, b.clampedWidth - frameT * 2.28)
	local faceH = math.max(0.2, b.clampedHeight - frameT * 2.28)
	local face = addPart(
		parent,
		created,
		string.format("LightboxFace_%d", idx),
		"SignFace",
		Vector3.new(faceW, faceH, 0.02),
		pos + wf.nVec * (baseOut + boxD + 0.004),
		wf.rotY,
		spec.bg,
		Enum.Material.SmoothPlastic,
		false
	)
	if spec.nightLit and isHero and spec.floor == 1 then
		-- Neon 이중 과노출을 피하고 SpotLight 만 NightLight 태그로 등록해 보도 야간 반사광 부여
		addNightSpotOnly(face, Enum.NormalId.Back, 110, 5.0, 1.1, Color3.fromRGB(255, 246, 228))
	end
	attachSignGui(
		face,
		Enum.NormalId.Back,
		faceW,
		faceH,
		spec.text,
		spec.subText,
		spec.redactedPhoneLine,
		spec.fg,
		"lightbox",
		230,
		spec.nightLit
	)
end

local function buildProjectingSign(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	spec: Scene1Types.SignSpec,
	b: Scene1Types.BoundsCheck,
	idx: number
)
	local projW = 0.44
	local thick = 0.13
	local h = b.clampedHeight
	-- CornerPilaster(0.215m) 바깥(0.22m)에서 시작해 모서리 기둥 관통 0건 보장
	local baseOut = 0.22
	local pos = wf.origin + wf.uVec * b.clampedOffsetU + Vector3.new(0, b.clampedY, 0)

	for _, sy in { -1, 1 } do
		addPart(
			parent,
			created,
			string.format("ProjectingBracket_%d", idx),
			"SignBracket",
			Vector3.new(0.07, 0.07, baseOut + 0.06),
			pos + wf.nVec * ((baseOut + 0.02) / 2) + Vector3.new(0, sy * (h / 2 - 0.16), 0),
			wf.rotY,
			BRACKET_STEEL,
			Enum.Material.Metal,
			false
		)
	end
	addPart(
		parent,
		created,
		string.format("ProjectingSpine_%d", idx),
		"SignBracket",
		Vector3.new(thick + 0.03, h + 0.06, 0.055),
		pos + wf.nVec * (baseOut + 0.02),
		wf.rotY,
		FRAME_DARK,
		Enum.Material.Metal,
		false
	)
	-- 바깥 세로 끝단 알루미늄 테두리(4면 프레임 완성)
	addPart(
		parent,
		created,
		string.format("ProjectingOuterTrim_%d", idx),
		"SignTrim",
		Vector3.new(thick + 0.03, h + 0.06, 0.045),
		pos + wf.nVec * (baseOut + projW + 0.015),
		wf.rotY,
		FRAME_DARK,
		Enum.Material.Metal,
		false
	)
	local board = addPart(
		parent,
		created,
		string.format("ProjectingSign_%d", idx),
		"SignFace",
		Vector3.new(projW, h, thick),
		pos + wf.nVec * (baseOut + projW / 2),
		wf.rotY + 90,
		spec.bg,
		Enum.Material.SmoothPlastic,
		false
	)
	for _, sy in { -1, 1 } do
		addPart(
			parent,
			created,
			string.format("ProjectingCap_%d", idx),
			"SignTrim",
			Vector3.new(projW + 0.05, 0.045, thick + 0.03),
			pos + wf.nVec * (baseOut + projW / 2) + Vector3.new(0, sy * (h / 2 + 0.02), 0),
			wf.rotY + 90,
			FRAME_DARK,
			Enum.Material.Metal,
			false
		)
	end
	attachSignGui(
		board,
		Enum.NormalId.Front,
		projW,
		h,
		spec.text,
		nil,
		spec.redactedPhoneLine,
		spec.fg,
		"projecting",
		260,
		spec.nightLit
	)
	attachSignGui(
		board,
		Enum.NormalId.Back,
		projW,
		h,
		spec.text,
		nil,
		spec.redactedPhoneLine,
		spec.fg,
		"projecting",
		260,
		spec.nightLit
	)
end

local function buildWindowLettering(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	spec: Scene1Types.SignSpec,
	b: Scene1Types.BoundsCheck,
	idx: number
)
	local panels = spec.panels
	-- WindowKit WindowSill(0.14m)·WindowGrille(0.16m)·CurtainWallMullion(0.165m) 바깥 0.18m 배치
	local outD = 0.18
	local pos = wf.origin + wf.uVec * b.clampedOffsetU + Vector3.new(0, b.clampedY, 0)

	if type(panels) == "table" and #panels > 0 then
		local n = math.min(#panels, 6)
		local gap = 0.11
		local totalW = b.clampedWidth
		local paneW = math.max(0.55, (totalW - gap * (n - 1)) / n)
		for i = 1, n do
			local u = b.clampedOffsetU - totalW / 2 + paneW * 0.5 + (i - 1) * (paneW + gap)
			local isAlt = spec.accent ~= nil and (i % 2 == 0)
			local pBg = if isAlt then spec.accent :: Color3 else spec.bg
			local pFg = if isAlt and (0.299 * pBg.R + 0.587 * pBg.G + 0.114 * pBg.B > 0.65)
				then spec.bg
				elseif isAlt then Color3.fromRGB(246, 248, 252)
				else spec.fg

			local pane = addPart(
				parent,
				created,
				string.format("WindowLettering_%d_%d", idx, i),
				"WindowLettering",
				Vector3.new(paneW, b.clampedHeight, 0.024),
				wf.origin + wf.uVec * u + Vector3.new(0, b.clampedY, 0) + wf.nVec * outD,
				wf.rotY,
				pBg,
				Enum.Material.SmoothPlastic,
				false,
				0.02
			)
			attachSignGui(
				pane,
				Enum.NormalId.Back,
				paneW,
				b.clampedHeight,
				panels[i],
				nil,
				false,
				pFg,
				"window_lettering",
				160,
				false
			)
		end
	else
		local pane = addPart(
			parent,
			created,
			string.format("WindowLettering_%d", idx),
			"WindowLettering",
			Vector3.new(b.clampedWidth, b.clampedHeight, 0.024),
			pos + wf.nVec * outD,
			wf.rotY,
			spec.bg,
			Enum.Material.SmoothPlastic,
			false,
			0.03
		)
		attachSignGui(
			pane,
			Enum.NormalId.Back,
			b.clampedWidth,
			b.clampedHeight,
			spec.text,
			spec.subText,
			spec.redactedPhoneLine,
			spec.fg,
			"window_lettering",
			160,
			false
		)
	end
end

local function buildBannerSign(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	spec: Scene1Types.SignSpec,
	b: Scene1Types.BoundsCheck,
	idx: number
)
	-- 2층 창살(0.16m) 바깥 0.18m 배치로 현수막 관통 방지
	local outD = 0.18
	local pos = wf.origin + wf.uVec * b.clampedOffsetU + Vector3.new(0, b.clampedY, 0)
	local cloth = addPart(
		parent,
		created,
		string.format("BannerCloth_%d", idx),
		"SignBanner",
		Vector3.new(b.clampedWidth, b.clampedHeight, 0.02),
		pos + wf.nVec * outD,
		wf.rotY,
		spec.bg,
		Enum.Material.Fabric,
		false
	)
	for _, sy in { -1, 1 } do
		addPart(
			parent,
			created,
			string.format("BannerRod_%d", idx),
			"SignBracket",
			Vector3.new(b.clampedWidth + 0.10, 0.035, 0.035),
			pos + wf.nVec * (outD + 0.01) + Vector3.new(0, sy * (b.clampedHeight / 2), 0),
			wf.rotY,
			FRAME_ALU,
			Enum.Material.Metal,
			false
		)
	end
	attachSignGui(
		cloth,
		Enum.NormalId.Back,
		b.clampedWidth,
		b.clampedHeight,
		spec.text,
		spec.subText,
		spec.redactedPhoneLine,
		spec.fg,
		"banner",
		180,
		false
	)
end

local function buildNameplateSign(
	parent: Instance,
	created: { Instance },
	wf: WallFrame,
	spec: Scene1Types.SignSpec,
	b: Scene1Types.BoundsCheck,
	idx: number
)
	local baseOut = 0.22
	local pos = wf.origin + wf.uVec * b.clampedOffsetU + Vector3.new(0, b.clampedY, 0)
	addPart(
		parent,
		created,
		string.format("NameplateFrame_%d", idx),
		"SignTrim",
		Vector3.new(b.clampedWidth + 0.08, b.clampedHeight + 0.08, 0.045),
		pos + wf.nVec * (baseOut + 0.02),
		wf.rotY,
		FRAME_DARK,
		Enum.Material.Metal,
		false
	)
	local plate = addPart(
		parent,
		created,
		string.format("Nameplate_%d", idx),
		"SignFace",
		Vector3.new(b.clampedWidth, b.clampedHeight, 0.03),
		pos + wf.nVec * (baseOut + 0.045),
		wf.rotY,
		spec.bg,
		Enum.Material.Slate,
		false
	)
	attachSignGui(
		plate,
		Enum.NormalId.Back,
		b.clampedWidth,
		b.clampedHeight,
		spec.text,
		nil,
		spec.redactedPhoneLine,
		spec.fg,
		"nameplate",
		140,
		spec.nightLit
	)
end

function Scene1SignKit.buildAwning(
	parent: Instance,
	created: { Instance },
	ctx: Scene1Types.BuildingCtx,
	awning: Scene1Types.AwningSpec
): number
	if not awning.present or ctx.piloti == true then
		return 0
	end
	local wf = makeWallFrame(ctx, "front")
	if wf.wallW < 2.0 then
		return 0
	end
	local fh = math.max(2.8, safeFinite(ctx.floorHeight, 3.6))
	local span =
		math.clamp(wf.wallW * safeFinite(awning.spanFrac, 0.78), 1.6, math.max(1.6, wf.wallW - 0.3))
	local offU = safeFinite(awning.offsetXFrac, 0) * wf.wallW
	local maxU = math.max(0, wf.wallW / 2 - 0.18 - span / 2)
	offU = math.clamp(offU, -maxU, maxU)

	local proj = math.clamp(safeFinite(awning.projectionM, 0.96), 0.55, 1.15)
	-- 1층 간판 하단(2.55m+) 아래로 확실한 간극 확보
	local topY = math.min(fh - 1.18, 2.42)
	local dropY = 0.34
	local wallStart = 0.20
	local before = #created

	addPart(
		parent,
		created,
		"Scene1AwningCassette",
		"AwningCassette",
		Vector3.new(span + 0.06, 0.09, 0.10),
		wf.origin + wf.uVec * offU + Vector3.new(0, topY + 0.04, 0) + wf.nVec * (wallStart + 0.04),
		wf.rotY,
		FRAME_ALU,
		Enum.Material.Metal,
		false
	)

	local slopeLen = math.sqrt(proj * proj + dropY * dropY)
	local pitch = math.atan2(dropY, proj)
	local stripes = if awning.striped then math.clamp(math.floor(span / 0.42), 5, 13) else 1
	local stripeW = span / stripes
	local midOut = wallStart + proj / 2
	local midY = topY - dropY / 2

	for i = 1, stripes do
		local su = offU - span / 2 + stripeW * (i - 0.5)
		local col = if awning.striped and (i % 2 == 0)
			then (awning.stripeColor or Color3.fromRGB(234, 230, 222))
			else awning.color
		local p = Instance.new("Part")
		p.Name = string.format("Scene1AwningCloth_%d", i)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Fabric
		p.Color = col
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(stripeW, 0.03, slopeLen) * SPM
		local posM = wf.origin + wf.uVec * su + Vector3.new(0, midY, 0) + wf.nVec * midOut
		p.CFrame = CFrame.new(posM * SPM)
			* CFrame.Angles(0, math.rad(wf.rotY), 0)
			* CFrame.Angles(pitch, 0, 0)
		p:SetAttribute("Role", "AwningFabric")
		p.Parent = parent
		table.insert(created, p)
	end

	local valanceH = 0.24
	local valance = addPart(
		parent,
		created,
		"Scene1AwningValance",
		"AwningValance",
		Vector3.new(span, valanceH, 0.025),
		wf.origin
			+ wf.uVec * offU
			+ Vector3.new(0, topY - dropY - valanceH / 2 + 0.01, 0)
			+ wf.nVec * (wallStart + proj),
		wf.rotY,
		awning.color:Lerp(Color3.new(0, 0, 0), 0.1),
		Enum.Material.Fabric,
		false
	)
	if awning.text and awning.text ~= "" then
		attachSignGui(
			valance,
			Enum.NormalId.Back,
			span,
			valanceH,
			awning.text,
			nil,
			false,
			awning.textColor or Color3.fromRGB(246, 248, 250),
			"awning_text",
			180,
			false
		)
	end

	-- 벽 브래킷에서 차양 앞바까지 대각선 접이식 알루미늄 암
	for _, sx in { -1, 1 } do
		local au = offU + sx * (span / 2 - 0.14)
		local pStart = wf.origin
			+ wf.uVec * au
			+ Vector3.new(0, topY - 0.46, 0)
			+ wf.nVec * wallStart
		local pEnd = wf.origin
			+ wf.uVec * au
			+ Vector3.new(0, topY - dropY - 0.02, 0)
			+ wf.nVec * (wallStart + proj - 0.04)
		local armLen = (pEnd - pStart).Magnitude
		if armLen > 0.1 then
			local arm = Instance.new("Part")
			arm.Name = "Scene1AwningArm"
			arm.Anchored = true
			arm.CanCollide = false
			arm.CanTouch = false
			arm.CastShadow = false
			arm.Material = Enum.Material.Metal
			arm.Color = FRAME_ALU
			arm.TopSurface = Enum.SurfaceType.Smooth
			arm.BottomSurface = Enum.SurfaceType.Smooth
			arm.Size = Vector3.new(0.032, 0.032, armLen) * SPM
			arm.CFrame = CFrame.lookAt(((pStart + pEnd) * 0.5) * SPM, pEnd * SPM)
			arm:SetAttribute("Role", "AwningArm")
			arm.Parent = parent
			table.insert(created, arm)
		end
	end
	return #created - before
end

function Scene1SignKit.buildStandingSign(
	parent: Instance,
	created: { Instance },
	ctx: Scene1Types.BuildingCtx,
	text: string?
): number
	local wSafe = safeFinite(ctx.width, 8)
	if wSafe < 4.5 or ctx.piloti == true then
		return 0
	end
	local wf = makeWallFrame(ctx, "front")
	-- 출입문 반대쪽(+X 남향 / -X 북향) 배치로 보행 동선 침범 방지
	local doorClearSign = if wf.actualFace == "south" then 1 else -1
	local u = doorClearSign * math.clamp(wf.wallW * 0.28, 0.8, math.max(0.8, wf.wallW / 2 - 0.55))
	local outD = 0.48
	local h = 0.88
	local w = 0.50
	local spread = (h * 0.5) * math.sin(math.rad(14))
	local before = #created

	local frameCol = Color3.fromRGB(48, 36, 28)
	local boardCol = Color3.fromRGB(36, 40, 38)
	-- 실제 A자 입간판: 뒤판(tilt=-1)은 상단이 앞으로(+14°), 앞판(tilt=+1)은 상단이 뒤로(-14°) 기울어
	-- 꼭대기에서 만나고 앞면 SurfaceGui(Back)가 보행자 시선 쪽(+14° 상향)을 향한다!
	for idx, tilt in { -1, 1 } do
		local p = Instance.new("Part")
		p.Name = string.format("Scene1AStand_%d", idx)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Wood
		p.Color = frameCol
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(w, h, 0.03) * SPM
		local posM = wf.origin
			+ wf.uVec * u
			+ Vector3.new(0, h * 0.48, 0)
			+ wf.nVec * (outD + tilt * spread)
		p.CFrame = CFrame.new(posM * SPM)
			* CFrame.Angles(0, math.rad(wf.rotY), 0)
			* CFrame.Angles(math.rad(-tilt * 14), 0, 0)
		p:SetAttribute("Role", "AFrameBoard")
		p.Parent = parent
		table.insert(created, p)

		if idx == 2 and text and text ~= "" then
			p.Color = boardCol
			p.Material = Enum.Material.Slate
			attachSignGui(
				p,
				Enum.NormalId.Back,
				w * 0.86,
				h * 0.82,
				text,
				nil,
				false,
				Color3.fromRGB(238, 234, 222),
				"standing",
				95,
				false
			)
		end
	end
	addPart(
		parent,
		created,
		"Scene1AStandTop",
		"AFrameBoard",
		Vector3.new(w + 0.02, 0.035, 0.05),
		wf.origin + wf.uVec * u + Vector3.new(0, h * 0.94, 0) + wf.nVec * outD,
		wf.rotY,
		frameCol,
		Enum.Material.Wood,
		false
	)
	return #created - before
end

function Scene1SignKit.buildForBuilding(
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

	local issues =
		Scene1Validator.validateProfile(profile, ctx.width, ctx.depth, ctx.floors, ctx.floorHeight)
	for _, issue in issues do
		if issue.severity == "error" and string.find(issue.field, "text", 1, true) then
			Scene1SignKit.stripLegacySigns(model)
			return 0, handle
		end
	end

	Scene1SignKit.stripLegacySigns(model)

	local hasRenderableSign = false
	if profile.verified then
		for _, s in profile.signs do
			if s.text ~= "" and (s.floor <= ctx.floors or s.kind == "projecting") then
				hasRenderableSign = true
				break
			end
		end
	end
	local hasAwning = profile.awning ~= nil
		and profile.awning.present == true
		and ctx.piloti ~= true
	local hasStanding = profile.standingText ~= nil
		and profile.standingText ~= ""
		and profile.verified
		and ctx.piloti ~= true
	if not hasRenderableSign and not hasAwning and not hasStanding then
		model:SetAttribute("Scene1SignBuilt", true)
		return 0, handle
	end

	local folder = Instance.new("Folder")
	folder.Name = "Scene1Signs"
	folder.Parent = model
	table.insert(created, folder)

	local isHero = profile.heroTier == "hero_five" or profile.heroTier == "hero_secondary"

	for idx, spec in profile.signs do
		if not profile.verified or spec.text == "" then
			continue
		end
		if spec.floor > ctx.floors and spec.kind ~= "projecting" then
			continue
		end
		local wf = makeWallFrame(ctx, spec.face)
		local bounds = Scene1Validator.clampSignBounds(spec, wf.wallW, ctx.floors, ctx.floorHeight)

		if spec.kind == "channel" then
			buildChannelSign(folder, created, wf, spec, bounds, isHero, idx)
		elseif spec.kind == "lightbox" then
			buildLightboxSign(folder, created, wf, spec, bounds, isHero, idx)
		elseif spec.kind == "projecting" then
			buildProjectingSign(folder, created, wf, spec, bounds, idx)
		elseif spec.kind == "window_lettering" then
			buildWindowLettering(folder, created, wf, spec, bounds, idx)
		elseif spec.kind == "banner" then
			buildBannerSign(folder, created, wf, spec, bounds, idx)
		elseif spec.kind == "nameplate" then
			buildNameplateSign(folder, created, wf, spec, bounds, idx)
		end
	end

	if profile.awning and profile.awning.present then
		Scene1SignKit.buildAwning(folder, created, ctx, profile.awning)
		model:SetAttribute("Scene1CustomAwning", true)
	end

	if profile.standingText and profile.verified then
		Scene1SignKit.buildStandingSign(folder, created, ctx, profile.standingText)
		model:SetAttribute("Scene1CustomAStand", true)
	end

	model:SetAttribute("Scene1SignBuilt", true)
	return #created, handle
end

local function faceNormalWorld(board: BasePart, face: Enum.NormalId): Vector3
	local cf = board.CFrame
	if face == Enum.NormalId.Front then
		return cf.LookVector
	elseif face == Enum.NormalId.Back then
		return -cf.LookVector
	elseif face == Enum.NormalId.Right then
		return cf.RightVector
	elseif face == Enum.NormalId.Left then
		return -cf.RightVector
	elseif face == Enum.NormalId.Top then
		return cf.UpVector
	end
	return -cf.UpVector
end

local function ensureLabelFit(lbl: TextLabel, canvasY: number, padScale: number?)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Position = UDim2.fromScale(0, 0)
	if string.find(lbl.Text, "\n", 1, true) ~= nil then
		lbl.TextWrapped = true
	end
	lbl.TextScaled = true
	local p = padScale or 0.08
	local pad = lbl:FindFirstChildOfClass("UIPadding")
	if pad == nil then
		pad = Instance.new("UIPadding")
		pad.Parent = lbl
	end
	if pad then
		pad.PaddingLeft = UDim.new(p, 0)
		pad.PaddingRight = UDim.new(p, 0)
		pad.PaddingTop = UDim.new(p, 0)
		pad.PaddingBottom = UDim.new(p, 0)
	end
	local tc = lbl:FindFirstChildOfClass("UITextSizeConstraint")
	if tc == nil then
		tc = Instance.new("UITextSizeConstraint")
		tc.Parent = lbl
	end
	if tc then
		tc.MaxTextSize = math.max(20, math.floor(canvasY * 0.88))
		tc.MinTextSize = 8
	end
end

-- 아파트 단지 측벽·전면 명판/동번호 보정 (your_part_now):
-- - 투박한 사각 박스를 얇게 밀착·투명화해 콘크리트 외벽 도장 동호수·브랜드로 표현
-- - 벽 안쪽 중복 SurfaceGui 제거(SurfaceGui 수 50% 절감) + 종횡비 맞춤 CanvasSize 재계산
-- - 1층 출입구 DongSign 은 금속 마감과 선명한 야간 발광 부여
function Scene1SignKit.upgradeApartmentBoards(model: Model, record: any): number
	local rawName = tostring((type(record) == "table" and record.name) or model.Name or "")
	local paintColor = Color3.fromRGB(52, 58, 68)
	if string.find(rawName, "현진에버빌", 1, true) then
		paintColor = Color3.fromRGB(40, 56, 78)
	elseif string.find(rawName, "석미한아름", 1, true) then
		paintColor = Color3.fromRGB(112, 50, 58)
	elseif string.find(rawName, "화성드림파크", 1, true) then
		paintColor = Color3.fromRGB(36, 68, 100)
	end

	local body = model:FindFirstChild("Body")
	local bodyPos = if body and body:IsA("BasePart") then body.Position else nil

	local changed = 0
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local nm = d.Name
		local isWallGraphic = string.sub(nm, 1, 10) == "BrandSign_"
			or string.sub(nm, 1, 9) == "SideDong_"
			or string.sub(nm, 1, 11) == "FacadeDong_"
			or string.sub(nm, 1, 10) == "MottoSign_"
		if isWallGraphic then
			local isSide = string.find(nm, "_East", 1, true) ~= nil
				or string.find(nm, "_West", 1, true) ~= nil
			-- 멱등 밀착 보정: 측벽 박공 도장은 SideAccent 외면(+0.16m) 바로 앞에 얇게 밀착
			if d:GetAttribute("Scene1FlushDone") ~= true then
				d:SetAttribute("Scene1FlushDone", true)
				if isSide then
					local outSign = if string.find(nm, "_East", 1, true) ~= nil then 1 else -1
					d.Size = Vector3.new(d.Size.X, d.Size.Y, 0.02 * SPM)
					d.CFrame = CFrame.new(d.Position - Vector3.new(outSign * 0.065 * SPM, 0, 0))
						* d.CFrame.Rotation
				else
					d.Size = Vector3.new(d.Size.X, d.Size.Y, 0.03 * SPM)
				end
			end
			d.Transparency = 1
			d.CastShadow = false
			d.CanCollide = false
			d.CanTouch = false
			d:SetAttribute("Role", "AptWallGraphic")
			d:SetAttribute(CUSTOM_ATTR, true)

			local canvas = canvasForMeters(d.Size.X / SPM, d.Size.Y / SPM, 128, 768)
			local flatOffset = if bodyPos
				then Vector3.new(d.Position.X - bodyPos.X, 0, d.Position.Z - bodyPos.Z)
				else nil
			local toDestroy: { SurfaceGui } = {}
			for _, g in d:GetChildren() do
				if not g:IsA("SurfaceGui") then
					continue
				end
				if flatOffset and flatOffset.Magnitude > 1.0 then
					if faceNormalWorld(d, g.Face):Dot(flatOffset) < 0 then
						table.insert(toDestroy, g)
						continue
					end
				end
				g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				g.CanvasSize = canvas
				g.LightInfluence = 0.94
				g.Brightness = 1
				g.MaxDistance = 600
				g.ZOffset = 0.02
				for _, lbl in g:GetDescendants() do
					if lbl:IsA("TextLabel") then
						lbl.TextColor3 = paintColor
						lbl.TextTransparency = 0.06
						lbl.TextStrokeTransparency = 1
						lbl.FontFace = pickFont(lbl.Text, true)
						ensureLabelFit(lbl, canvas.Y, 0.06)
						local st = lbl:FindFirstChildOfClass("UIStroke")
						if st == nil then
							st = Instance.new("UIStroke")
							st.Parent = lbl
						end
						if st then
							st.Color = paintColor
							st.Thickness = if string.sub(nm, 1, 9) == "SideDong_"
									or string.sub(nm, 1, 11) == "FacadeDong_"
								then 2.4
								else 1.8
							st.Transparency = 0.12
							st.LineJoinMode = Enum.LineJoinMode.Round
						end
					end
				end
			end
			for _, rem in toDestroy do
				rem:Destroy()
			end
			changed += 1
		elseif nm == "DongSign" then
			d.Color = Color3.fromRGB(32, 36, 44)
			d.Material = Enum.Material.Metal
			d.CastShadow = false
			d:SetAttribute("Role", "AptDongSign")
			d:SetAttribute(CUSTOM_ATTR, true)
			CollectionService:AddTag(d, SIGN_TAG)
			local canvas = canvasForMeters(d.Size.X / SPM, d.Size.Y / SPM, 112, 512)
			local flatOffset = if bodyPos
				then Vector3.new(d.Position.X - bodyPos.X, 0, d.Position.Z - bodyPos.Z)
				else nil
			local toDestroy: { SurfaceGui } = {}
			for _, g in d:GetChildren() do
				if not g:IsA("SurfaceGui") then
					continue
				end
				if flatOffset and flatOffset.Magnitude > 1.0 then
					if faceNormalWorld(d, g.Face):Dot(flatOffset) < 0 then
						table.insert(toDestroy, g)
						continue
					end
				end
				g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				g.CanvasSize = canvas
				g.LightInfluence = 0.86
				g.Brightness = 1
				g.MaxDistance = 180
				for _, lbl in g:GetDescendants() do
					if lbl:IsA("TextLabel") then
						lbl.TextColor3 = Color3.fromRGB(244, 246, 250)
						lbl.TextStrokeTransparency = 1
						lbl.FontFace = pickFont(lbl.Text, true)
						ensureLabelFit(lbl, canvas.Y, 0.10)
						local st = lbl:FindFirstChildOfClass("UIStroke")
						if st == nil then
							st = Instance.new("UIStroke")
							st.Parent = lbl
						end
						if st then
							st.Color = lbl.TextColor3
							st.Thickness = 1.6
							st.Transparency = 0.08
							st.LineJoinMode = Enum.LineJoinMode.Round
						end
					end
				end
			end
			for _, rem in toDestroy do
				rem:Destroy()
			end
			changed += 1
		end
	end
	return changed
end

-- 안동강남초등학교·병설유치원 명판 보정 (18번 샷 실측):
-- - 정문 동측(+X) 명판들의 벽 속 숨은 Front SurfaceGui 제거 + 정확한 종횡비 CanvasSize 재계산
-- - Role 어트리뷰트로 ExteriorPbr 덮어쓰기 원천 차단
function Scene1SignKit.upgradeSchoolBoards(schoolModel: Instance): number
	local changed = 0
	for _, d in schoolModel:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local nm = d.Name
		local isSchoolSign = nm == "CanopyKinderSign"
			or nm == "GateSignRight"
			or nm == "GateSignLeft"
			or nm == "GateAddr78"
			or nm == "GuardSign"
			or nm == "SouthAnnexSign"
			or nm == "GateNoticeYellow"
			or nm == "GateNoticeRed"
			or nm == "GateNoticeWhite"
			or nm == "GateNoticeWhiteSub"
		if isSchoolSign then
			d:SetAttribute(CUSTOM_ATTR, true)
			d:SetAttribute("Role", "SchoolSignBoard")
			d.CastShadow = false
			local maxLong = if nm == "CanopyKinderSign" then 960 else 640
			local canvas = canvasForMeters(d.Size.X / SPM, d.Size.Y / SPM, 112, maxLong)

			if nm == "CanopyKinderSign" then
				d.Color = Color3.fromRGB(78, 52, 38)
				d.Material = Enum.Material.Metal
			elseif nm == "GateSignRight" or nm == "GateSignLeft" then
				d.Color = Color3.fromRGB(24, 26, 30)
				d.Material = Enum.Material.Granite
				d.Reflectance = 0.06
			elseif nm == "GateAddr78" then
				d.Color = Color3.fromRGB(22, 62, 142)
				d.Material = Enum.Material.SmoothPlastic
			elseif nm == "SouthAnnexSign" then
				-- 체육관(강남마루) 상단: 외벽에 직접 부착된 진녹회색 입체 채널 문자 느낌
				d.Transparency = 1
				d.CanCollide = false
			end

			local toDestroy: { SurfaceGui } = {}
			for _, g in d:GetChildren() do
				if not g:IsA("SurfaceGui") then
					continue
				end
				-- 모든 동측(+X) 학교 명판은 rotationY=90 → Back 이 바깥(+X), Front 는 기둥/벽 안쪽(-X)
				if g.Face == Enum.NormalId.Front then
					table.insert(toDestroy, g)
					continue
				end
				g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				g.CanvasSize = canvas
				g.ClipsDescendants = true
				g.LightInfluence = 0.90
				g.Brightness = 1
				g.MaxDistance = if nm == "SouthAnnexSign" or nm == "CanopyKinderSign"
					then 450
					elseif nm == "GateAddr78" or nm == "GateNoticeRed" then 90
					else 180
				for _, lbl in g:GetDescendants() do
					if lbl:IsA("TextLabel") then
						if nm == "CanopyKinderSign" then
							lbl.TextColor3 = Color3.fromRGB(248, 246, 240)
						elseif nm == "GateSignRight" or nm == "GateSignLeft" then
							lbl.TextColor3 = Color3.fromRGB(244, 246, 248)
						elseif nm == "GateAddr78" or nm == "GateNoticeRed" then
							lbl.TextColor3 = Color3.fromRGB(250, 250, 252)
						elseif nm == "GuardSign" then
							lbl.TextColor3 = Color3.fromRGB(24, 58, 38)
						elseif nm == "SouthAnnexSign" then
							lbl.TextColor3 = Color3.fromRGB(44, 52, 56)
						end
						lbl.TextStrokeTransparency = 1
						lbl.FontFace = pickFont(lbl.Text, true)
						ensureLabelFit(
							lbl,
							canvas.Y,
							if nm == "GateAddr78"
								then 0.12
								elseif nm == "GuardSign" then 0.10
								else 0.08
						)
						local st = lbl:FindFirstChildOfClass("UIStroke")
						if st == nil then
							st = Instance.new("UIStroke")
							st.Parent = lbl
						end
						if st then
							st.Color = lbl.TextColor3
							st.Thickness = if nm == "CanopyKinderSign"
									or nm == "SouthAnnexSign"
								then 2.0
								else 1.4
							st.Transparency = 0.08
							st.LineJoinMode = Enum.LineJoinMode.Round
						end
					end
				end
			end
			for _, rem in toDestroy do
				rem:Destroy()
			end
			changed += 1
		end
	end
	return changed
end

return Scene1SignKit
