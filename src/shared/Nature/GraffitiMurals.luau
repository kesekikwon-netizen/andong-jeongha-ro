--!strict
-- 정하동 외곽 콘크리트 방벽 그래피티 벽화 생성 모듈 (owner_barrier_graffiti).
--
-- 특징:
--   * 안동·정하동 고유 모티브 14종(하회탈, 낙동강, 월영교, 학, 적송, 한글 스로우업 3종,
--     5월 봄나비·신록, 도산서원 기와지붕, 안동 탈춤 상모 리본, 해와 강변 언덕,
--     강남초 친화 스텐실 콜라주, 낙동강 잉어와 연잎).
--   * 100% 자체 창작, 5월 첫째 주 봄 색감, 무광 페인트(LightInfluence = 1, 발광 없음).
--   * 하부 눈높이(0~10m, 1024x256, MaxDistance 900 stud)는 고밀도 다층 스트리트 아트,
--     상부 대형 구간(10~82m, 1024x512, MaxDistance 2200 stud)은 웅장한 대형 벽화.
--   * 프레임당 Luau 연산 0(정적 캐시 SurfaceGui), Path2D 곡선은 검증 API + pcall 보호.
--   * SurfaceGui 를 패널 하위 Folder("MuralHost")에 두고 Adornee = panel 로 연결해
--     SignSurface.fixModelSigns 및 NightLights 간판 발광 후처리를 구조적으로 회피한다.

local GraffitiMurals = {}

local KOREAN_FONT = "rbxasset://fonts/families/NotoSansCJKFallback.json"

GraffitiMurals.SURFACE_NAME = "GraffitiMural"
GraffitiMurals.ATTRIBUTE_NAME = "GraffitiMural"
GraffitiMurals.CANVAS_LOWER = Vector2.new(1024, 256)
GraffitiMurals.CANVAS_UPPER = Vector2.new(1024, 512)
GraffitiMurals.MAX_DIST_LOWER = 900
GraffitiMurals.MAX_DIST_UPPER = 2200

export type Zone = "lower" | "upper"

export type ThemeInfo = {
	index: number,
	id: string,
	name: string,
	koreanTitle: string,
	tagWord: string,
	pngFile: string,
	accentColor: Color3,
}

GraffitiMurals.THEMES = table.freeze({
	table.freeze({
		index = 1,
		id = "01_hahoe_mask",
		name = "Hahoe Mask Pop Art",
		koreanTitle = "하회탈",
		tagWord = "하회",
		pngFile = "assets/blender/nature/graffiti/png/01_hahoe_mask.png",
		accentColor = Color3.fromRGB(232, 104, 86),
	}),
	table.freeze({
		index = 2,
		id = "02_nakdong_river",
		name = "Nakdong River Waves",
		koreanTitle = "낙동강 물결",
		tagWord = "낙동",
		pngFile = "assets/blender/nature/graffiti/png/02_nakdong_river.png",
		accentColor = Color3.fromRGB(36, 152, 178),
	}),
	table.freeze({
		index = 3,
		id = "03_woryeonggyo_bridge",
		name = "Woryeonggyo Bridge",
		koreanTitle = "월영교",
		tagWord = "월영",
		pngFile = "assets/blender/nature/graffiti/png/03_woryeonggyo_bridge.png",
		accentColor = Color3.fromRGB(218, 166, 94),
	}),
	table.freeze({
		index = 4,
		id = "04_flying_cranes",
		name = "Flying Cranes",
		koreanTitle = "안동 학",
		tagWord = "안동",
		pngFile = "assets/blender/nature/graffiti/png/04_flying_cranes.png",
		accentColor = Color3.fromRGB(214, 76, 62),
	}),
	table.freeze({
		index = 5,
		id = "05_korean_red_pine",
		name = "Korean Red Pine",
		koreanTitle = "안동 적송",
		tagWord = "안동",
		pngFile = "assets/blender/nature/graffiti/png/05_korean_red_pine.png",
		accentColor = Color3.fromRGB(72, 134, 78),
	}),
	table.freeze({
		index = 6,
		id = "06_hangul_andong",
		name = "Hangul Throw-Up Andong",
		koreanTitle = "안동 스로우업",
		tagWord = "안동",
		pngFile = "assets/blender/nature/graffiti/png/06_hangul_andong.png",
		accentColor = Color3.fromRGB(64, 176, 118),
	}),
	table.freeze({
		index = 7,
		id = "07_hangul_jeonghadong",
		name = "Hangul Throw-Up Jeongha-dong",
		koreanTitle = "정하동 와일드스타일",
		tagWord = "정하동",
		pngFile = "assets/blender/nature/graffiti/png/07_hangul_jeonghadong.png",
		accentColor = Color3.fromRGB(58, 112, 198),
	}),
	table.freeze({
		index = 8,
		id = "08_hangul_gangnam",
		name = "Hangul Street Mural Gangnam",
		koreanTitle = "강남 지오메트릭",
		tagWord = "강남",
		pngFile = "assets/blender/nature/graffiti/png/08_hangul_gangnam.png",
		accentColor = Color3.fromRGB(204, 98, 72),
	}),
	table.freeze({
		index = 9,
		id = "09_spring_butterflies",
		name = "May Spring Butterflies & Leaves",
		koreanTitle = "5월 봄나비",
		tagWord = "정하",
		pngFile = "assets/blender/nature/graffiti/png/09_spring_butterflies.png",
		accentColor = Color3.fromRGB(116, 176, 74),
	}),
	table.freeze({
		index = 10,
		id = "10_dosan_rooflines",
		name = "Dosan Seowon Rooflines",
		koreanTitle = "안동 기와지붕",
		tagWord = "안동",
		pngFile = "assets/blender/nature/graffiti/png/10_dosan_rooflines.png",
		accentColor = Color3.fromRGB(82, 126, 132),
	}),
	table.freeze({
		index = 11,
		id = "11_folk_festival_ribbons",
		name = "Folk Festival Drums & Ribbons",
		koreanTitle = "안동 탈춤 상모",
		tagWord = "하회",
		pngFile = "assets/blender/nature/graffiti/png/11_folk_festival_ribbons.png",
		accentColor = Color3.fromRGB(224, 92, 68),
	}),
	table.freeze({
		index = 12,
		id = "12_sun_river_valley",
		name = "Andong Sun & River Valley",
		koreanTitle = "안동 강변 언덕",
		tagWord = "안동강남",
		pngFile = "assets/blender/nature/graffiti/png/12_sun_river_valley.png",
		accentColor = Color3.fromRGB(238, 172, 74),
	}),
	table.freeze({
		index = 13,
		id = "13_school_collage",
		name = "Jeongha-dong School Stencil Collage",
		koreanTitle = "정하동 꿈나무 벽화",
		tagWord = "정하동",
		pngFile = "assets/blender/nature/graffiti/png/13_school_collage.png",
		accentColor = Color3.fromRGB(86, 168, 214),
	}),
	table.freeze({
		index = 14,
		id = "14_river_koi_lotus",
		name = "Nakdong Koi & Lotus Leaves",
		koreanTitle = "낙동강 잉어와 연잎",
		tagWord = "낙동",
		pngFile = "assets/blender/nature/graffiti/png/14_river_koi_lotus.png",
		accentColor = Color3.fromRGB(234, 114, 72),
	}),
}) :: { ThemeInfo }

GraffitiMurals.THEME_COUNT = #GraffitiMurals.THEMES

local STREET_WORDS: { string } = {
	"안동",
	"정하동",
	"강남",
	"하회",
	"월영",
	"낙동",
	"안동강남",
	"정하",
}

local function wrapThemeIndex(idx: number): number
	local n = GraffitiMurals.THEME_COUNT
	return ((idx - 1) % n) + 1
end

-- 인접 패널·상하 대응 패널·폐합 시종점이 같은 테마가 되지 않도록 결정적 테마 번호를 고른다.
function GraffitiMurals.pickThemeIndex(
	slot: number,
	avoidA: number?,
	avoidB: number?,
	avoidC: number?
): number
	local n = GraffitiMurals.THEME_COUNT
	local base = ((slot - 1) * 5) % n + 1
	for step = 0, n - 1 do
		local cand = ((base + step - 1) % n) + 1
		if cand ~= avoidA and cand ~= avoidB and cand ~= avoidC then
			return cand
		end
	end
	return base
end

local function hashUnit(a: number, b: number): number
	local h = (a * 374761393 + b * 668265263) % 2147483647
	h = bit32.bxor(h, bit32.rshift(h, 13))
	h = (h * 1274126177) % 2147483647
	return (h % 1000) / 1000
end

local function addCorner(parent: Instance, radiusScale: number, radiusOffset: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(radiusScale, radiusOffset or 0)
	c.Parent = parent
end

local function addStroke(
	parent: Instance,
	color: Color3,
	thickness: number,
	transparency: number?
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = parent
	return s
end

local function addGradient(
	parent: Instance,
	c0: Color3,
	c1: Color3,
	rotDeg: number?,
	cMid: Color3?,
	alphaFade: NumberSequence?
): UIGradient
	local g = Instance.new("UIGradient")
	if cMid then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, c0),
			ColorSequenceKeypoint.new(0.5, cMid),
			ColorSequenceKeypoint.new(1, c1),
		})
	else
		g.Color = ColorSequence.new(c0, c1)
	end
	g.Rotation = rotDeg or 0
	if alphaFade then
		g.Transparency = alphaFade
	end
	g.Parent = parent
	return g
end

local function makeBox(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	z: number,
	opts: {
		rot: number?,
		trans: number?,
		corner: number?,
		cornerPx: number?,
		strokeColor: Color3?,
		strokePx: number?,
		gradTo: Color3?,
		gradMid: Color3?,
		gradRot: number?,
		alphaSeq: NumberSequence?,
		anchorCenter: boolean?,
	}?
): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.BackgroundTransparency = if opts and opts.trans then opts.trans else 0
	f.ZIndex = z
	if opts and opts.anchorCenter then
		f.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	if opts and opts.rot then
		f.Rotation = opts.rot
	end
	if opts and (opts.corner or opts.cornerPx) then
		addCorner(f, opts.corner or 0, opts.cornerPx or 0)
	end
	if opts and opts.strokeColor and opts.strokePx then
		addStroke(f, opts.strokeColor, opts.strokePx, 0)
	end
	if opts and (opts.gradTo or opts.alphaSeq) then
		addGradient(f, color, opts.gradTo or color, opts.gradRot, opts.gradMid, opts.alphaSeq)
	end
	f.Parent = parent
	return f
end

type CurvePoint = { x: number, y: number, lx: number?, ly: number?, rx: number?, ry: number? }

-- 공식 Path2D + Path2DControlPoint API (create.roblox.com/docs/reference/engine/classes/Path2D.md)
-- 런타임 호환성 보호를 위해 pcall 로 감싸며, 곡선 굵기는 [1, 100] 픽셀로 클램프한다.
local function makeCurve(
	parent: Instance,
	pts: { CurvePoint },
	color: Color3,
	thickness: number,
	z: number,
	closed: boolean?,
	gradTo: Color3?,
	gradRot: number?
)
	if #pts < 2 then
		return
	end
	pcall(function()
		local path = Instance.new("Path2D")
		path.Color3 = color
		path.Thickness = math.clamp(thickness, 1, 100)
		path.Closed = closed == true and #pts >= 3
		path.Visible = true
		path.ZIndex = z
		local controlPoints = table.create(#pts)
		for i, pt in pts do
			local pos = UDim2.fromScale(pt.x, pt.y)
			local lt = UDim2.fromScale(pt.lx or 0, pt.ly or 0)
			local rt = UDim2.fromScale(pt.rx or 0, pt.ry or 0)
			controlPoints[i] = Path2DControlPoint.new(pos, lt, rt)
		end
		path:SetControlPoints(controlPoints)
		if gradTo then
			addGradient(path, color, gradTo, gradRot or 0)
		end
		path.Parent = parent
	end)
end

-- 그래피티 스타일 한글 레터링(그림자 + 두꺼운 아웃라인 + 선명한 본체 + 하이라이트)
local function makeTagText(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	fillColor: Color3,
	outlineColor: Color3,
	z: number,
	opts: {
		rot: number?,
		strokePx: number?,
		shadowColor: Color3?,
		highlightColor: Color3?,
		drips: boolean?,
		dripCount: number?,
		seed: number?,
	}?
)
	local rot = if opts and opts.rot then opts.rot else 0
	local strokePx = if opts and opts.strokePx then opts.strokePx else 7
	local shadowCol = if opts and opts.shadowColor
		then opts.shadowColor
		else Color3.fromRGB(24, 28, 36)
	local font = Font.new(KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)

	-- 1) 두꺼운 그림자 레이어
	local sh = Instance.new("TextLabel")
	sh.BackgroundTransparency = 1
	sh.BorderSizePixel = 0
	sh.Position = UDim2.fromScale(x + 0.012, y + 0.022)
	sh.Size = UDim2.fromScale(w, h)
	sh.Rotation = rot
	sh.Text = text
	sh.TextScaled = true
	sh.TextColor3 = shadowCol
	sh.FontFace = font
	sh.ZIndex = z
	sh.Parent = parent

	-- 2) 아웃라인 강조(NotoSansCJKFallback Regular 글꼴을 두껍고 힘있게 보이게 한다)
	local out = Instance.new("TextLabel")
	out.BackgroundTransparency = 1
	out.BorderSizePixel = 0
	out.Position = UDim2.fromScale(x - 0.004, y - 0.005)
	out.Size = UDim2.fromScale(w, h)
	out.Rotation = rot
	out.Text = text
	out.TextScaled = true
	out.TextColor3 = outlineColor
	out.TextStrokeColor3 = outlineColor
	out.TextStrokeTransparency = 0
	out.FontFace = font
	out.ZIndex = z + 1
	local uis = Instance.new("UIStroke")
	uis.Color = outlineColor
	uis.Thickness = strokePx
	uis.LineJoinMode = Enum.LineJoinMode.Round
	uis.Parent = out
	out.Parent = parent

	-- 3) 본체 컬러 레이어
	local fg = Instance.new("TextLabel")
	fg.BackgroundTransparency = 1
	fg.BorderSizePixel = 0
	fg.Position = UDim2.fromScale(x, y)
	fg.Size = UDim2.fromScale(w, h)
	fg.Rotation = rot
	fg.Text = text
	fg.TextScaled = true
	fg.TextColor3 = fillColor
	fg.TextStrokeColor3 = outlineColor
	fg.TextStrokeTransparency = 0.15
	fg.FontFace = font
	fg.ZIndex = z + 2
	if opts and opts.highlightColor then
		addGradient(fg, opts.highlightColor, fillColor, 90)
	end
	fg.Parent = parent

	-- 4) 스프레이 페인트 흘러내림(drips)
	if opts and opts.drips then
		local count = opts.dripCount or 6
		local seed = opts.seed or 11
		for i = 1, count do
			local u = (i - 0.5) / count + (hashUnit(seed, i) - 0.5) * 0.08
			local dx = x + w * math.clamp(u, 0.08, 0.92)
			local dh = h * (0.16 + hashUnit(seed + 19, i) * 0.34)
			local dw = math.max(0.006, w * (0.012 + hashUnit(seed + 41, i) * 0.014))
			makeBox(parent, dx, y + h * 0.78, dw, dh, fillColor, z + 1, {
				corner = 0.5,
				strokeColor = outlineColor,
				strokePx = 1,
			})
		end
	end
end

-- 스프레이 방울·도트 스텐실 장식
local function addSprayDots(
	parent: Instance,
	seed: number,
	count: number,
	x0: number,
	y0: number,
	w: number,
	h: number,
	colors: { Color3 },
	z: number,
	aspectComp: number
)
	for i = 1, count do
		local rx = x0 + hashUnit(seed + 3, i) * w
		local ry = y0 + hashUnit(seed + 17, i) * h
		local szY = 0.014 + hashUnit(seed + 29, i) * 0.032
		local szX = szY / math.max(aspectComp, 0.6)
		local col = colors[((i - 1) % #colors) + 1]
		makeBox(parent, rx, ry, szX, szY, col, z, {
			corner = 0.5,
			trans = 0.08 + hashUnit(seed + 53, i) * 0.25,
			anchorCenter = true,
		})
	end
end

-- 프리캐스트 콘크리트 이음매 + 은은한 빗물 얼룩(방벽이 실제 도장 콘크리트 벽으로 읽히게 한다)
local function addConcreteBaseAndWeathering(root: Frame, zone: Zone, seed: number, seams: number)
	-- 콘크리트 이음매(수직 조인트)
	for i = 1, seams - 1 do
		local sx = i / seams
		makeBox(root, sx, 0, 0.0032, 1, Color3.fromRGB(116, 114, 108), 2, { trans = 0.28 })
		makeBox(root, sx + 0.0032, 0, 0.0022, 1, Color3.fromRGB(222, 220, 214), 2, { trans = 0.45 })
	end

	-- 수평 거푸집 이음선
	local hLines = if zone == "upper" then { 0.25, 0.50, 0.75 } else { 0.44, 0.83 }
	for _, hy in hLines do
		makeBox(root, 0, hy, 1, 0.004, Color3.fromRGB(122, 120, 114), 2, { trans = 0.42 })
	end

	-- 상단 빗물 흘러내림 얼룩(미세한 광물성 웨더링)
	local stainAlpha = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.45, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	local stainCount = if zone == "upper" then 9 else 12
	for i = 1, stainCount do
		local sx = hashUnit(seed + 71, i) * 0.94 + 0.02
		local sw = 0.012 + hashUnit(seed + 83, i) * 0.028
		local sh = 0.14 + hashUnit(seed + 97, i) * 0.28
		makeBox(root, sx, 0, sw, sh, Color3.fromRGB(132, 128, 120), 42, {
			alphaSeq = stainAlpha,
			gradRot = 90,
		})
	end

	-- 하부 패널 지면(y=0m -> Y≈0.833) 주변 먼지·물튐 웨더링 + 지하 기단부
	if zone == "lower" then
		local footAlpha = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.65, 0.48),
			NumberSequenceKeypoint.new(1, 0.22),
		})
		makeBox(root, 0, 0.72, 1, 0.13, Color3.fromRGB(134, 130, 122), 43, {
			alphaSeq = footAlpha,
			gradRot = 90,
		})
		makeBox(root, 0, 0.835, 1, 0.165, Color3.fromRGB(158, 155, 148), 44, { trans = 0.05 })
	end
end

-- === 14종 안동·정하동 오리지널 벽화 렌더러 ===
-- 각 함수는 canvas(Frame) 영역 안에 0..1 정규화 좌표로 벽화를 그린다.
-- comp = (실제 가로 / 실제 세로) / (캔버스 기본 비율 2.0) 로 원·얼굴 비율 왜곡을 보정한다.

local function paint01HahoeMask(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	local strokeScale = if dense then 4 else 11
	-- 산호·청록 팝아트 분할 바탕
	makeBox(c, 0.02, 0.05, 0.50, 0.90, Color3.fromRGB(234, 114, 92), 5, {
		gradTo = Color3.fromRGB(246, 178, 102),
		gradRot = 35,
		corner = 0.04,
		trans = 0.04,
	})
	makeBox(c, 0.48, 0.05, 0.50, 0.90, Color3.fromRGB(48, 148, 154), 5, {
		gradTo = Color3.fromRGB(84, 184, 162),
		gradRot = -25,
		corner = 0.04,
		trans = 0.04,
	})
	-- 팝아트 방사 막대
	for i = 1, 5 do
		makeBox(c, 0.06 + (i - 1) * 0.21, 0.08, 0.06, 0.84, Color3.fromRGB(248, 232, 178), 6, {
			trans = 0.72,
			rot = -14 + i * 5,
		})
	end
	-- 하회 양반탈 본체(오커·따뜻한 목재 톤)
	local maskW = math.clamp(0.42 / comp, 0.20, 0.46)
	makeBox(c, 0.36, 0.50, maskW, 0.76, Color3.fromRGB(226, 172, 104), 10, {
		anchorCenter = true,
		corner = 0.42,
		gradTo = Color3.fromRGB(186, 118, 66),
		gradRot = 120,
		strokeColor = Color3.fromRGB(42, 28, 22),
		strokePx = if dense then 3 else 7,
	})
	-- 웃는 턱 분리형 하회탈 아래턱
	makeBox(c, 0.36, 0.77, maskW * 0.68, 0.24, Color3.fromRGB(214, 152, 86), 11, {
		anchorCenter = true,
		corner = 0.45,
		strokeColor = Color3.fromRGB(42, 28, 22),
		strokePx = if dense then 3 else 6,
	})
	-- 볼 터치(산호빛 팝아트)
	local cheekW = maskW * 0.22
	makeBox(c, 0.36 - maskW * 0.26, 0.55, cheekW, 0.14, Color3.fromRGB(232, 98, 84), 12, {
		anchorCenter = true,
		corner = 0.5,
		trans = 0.22,
	})
	makeBox(c, 0.36 + maskW * 0.26, 0.55, cheekW, 0.14, Color3.fromRGB(232, 98, 84), 12, {
		anchorCenter = true,
		corner = 0.5,
		trans = 0.22,
	})
	-- Path2D: 굵은 눈썹, 초승달 웃는 눈, 코, 호탕한 웃음 입
	local ink = Color3.fromRGB(36, 24, 20)
	local dx = maskW * 0.24
	makeCurve(c, {
		{ x = 0.36 - dx * 1.2, y = 0.31, rx = dx * 0.4, ry = -0.06 },
		{ x = 0.36 - dx * 0.2, y = 0.29, lx = -dx * 0.3, ly = -0.05 },
	}, ink, strokeScale, 15)
	makeCurve(c, {
		{ x = 0.36 + dx * 0.2, y = 0.29, rx = dx * 0.3, ry = -0.05 },
		{ x = 0.36 + dx * 1.2, y = 0.31, lx = -dx * 0.4, ly = -0.06 },
	}, ink, strokeScale, 15)
	-- 웃는 눈(양쪽 초승달)
	makeCurve(c, {
		{ x = 0.36 - dx * 1.1, y = 0.42, rx = dx * 0.35, ry = -0.08 },
		{ x = 0.36 - dx * 0.25, y = 0.42, lx = -dx * 0.35, ly = -0.08 },
	}, ink, strokeScale * 0.9, 15)
	makeCurve(c, {
		{ x = 0.36 + dx * 0.25, y = 0.42, rx = dx * 0.35, ry = -0.08 },
		{ x = 0.36 + dx * 1.1, y = 0.42, lx = -dx * 0.35, ly = -0.08 },
	}, ink, strokeScale * 0.9, 15)
	-- 콧등 곡선 + 호탕한 입꼬리
	makeCurve(c, {
		{ x = 0.36, y = 0.37, rx = -0.01, ry = 0.12 },
		{ x = 0.36, y = 0.56, lx = 0.02, ly = -0.04 },
	}, ink, strokeScale * 0.85, 15)
	makeCurve(c, {
		{ x = 0.36 - dx * 0.95, y = 0.65, rx = dx * 0.45, ry = 0.12 },
		{ x = 0.36, y = 0.72, lx = -dx * 0.4, ly = 0.0, rx = dx * 0.4, ry = 0.0 },
		{ x = 0.36 + dx * 0.95, y = 0.65, lx = -dx * 0.45, ly = 0.12 },
	}, ink, strokeScale * 1.1, 16)
	-- 오른쪽 보조 각시탈 실루엣 + 한글 "하회"
	makeTagText(
		c,
		"하회",
		0.58,
		0.20,
		0.36,
		0.48,
		Color3.fromRGB(252, 232, 134),
		Color3.fromRGB(34, 30, 38),
		20,
		{
			rot = -6,
			strokePx = if dense then 4 else 9,
			highlightColor = Color3.fromRGB(255, 250, 220),
			drips = true,
			dripCount = 6,
			seed = seed + 1,
		}
	)
	addSprayDots(c, seed + 101, 16, 0.05, 0.08, 0.90, 0.82, {
		Color3.fromRGB(252, 236, 154),
		Color3.fromRGB(238, 102, 84),
		Color3.fromRGB(46, 166, 164),
	}, 18, comp)
end

local function paint02NakdongRiver(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(206, 236, 232), 5, {
		gradTo = Color3.fromRGB(122, 198, 212),
		gradMid = Color3.fromRGB(168, 224, 218),
		gradRot = 90,
		corner = 0.03,
		trans = 0.05,
	})
	-- 봄 신록 강변 언덕 2단
	makeBox(c, 0.02, 0.10, 0.56, 0.36, Color3.fromRGB(108, 168, 92), 6, {
		corner = 0.45,
		gradTo = Color3.fromRGB(76, 134, 72),
		gradRot = 80,
	})
	makeBox(c, 0.48, 0.08, 0.50, 0.32, Color3.fromRGB(132, 186, 98), 6, {
		corner = 0.45,
		gradTo = Color3.fromRGB(88, 148, 82),
		gradRot = 100,
	})
	-- Path2D: 겹쳐 흐르는 낙동강 청록·코발트·물보라 리본
	local baseW = if dense then 14 else 38
	local ribbons = {
		{
			y = 0.44,
			amp = 0.11,
			col = Color3.fromRGB(28, 108, 164),
			g = Color3.fromRGB(44, 166, 182),
			w = baseW * 1.1,
		},
		{
			y = 0.58,
			amp = -0.10,
			col = Color3.fromRGB(36, 158, 182),
			g = Color3.fromRGB(98, 212, 194),
			w = baseW * 1.2,
		},
		{
			y = 0.72,
			amp = 0.09,
			col = Color3.fromRGB(22, 86, 142),
			g = Color3.fromRGB(52, 146, 192),
			w = baseW,
		},
		{
			y = 0.51,
			amp = 0.07,
			col = Color3.fromRGB(242, 250, 252),
			g = Color3.fromRGB(186, 238, 240),
			w = baseW * 0.3,
		},
		{
			y = 0.66,
			amp = -0.07,
			col = Color3.fromRGB(246, 252, 252),
			g = Color3.fromRGB(192, 242, 236),
			w = baseW * 0.25,
		},
	}
	for idx, r in ribbons do
		makeCurve(c, {
			{ x = 0.02, y = r.y, rx = 0.10, ry = r.amp },
			{ x = 0.34, y = r.y - r.amp * 0.7, lx = -0.10, ly = 0.0, rx = 0.10, ry = 0.0 },
			{ x = 0.68, y = r.y + r.amp * 0.8, lx = -0.10, ly = 0.0, rx = 0.10, ry = 0.0 },
			{ x = 0.98, y = r.y - r.amp * 0.3, lx = -0.08, ly = r.amp * 0.4 },
		}, r.col, r.w, 10 + idx, false, r.g, 0)
	end
	makeTagText(
		c,
		"낙동",
		0.14,
		0.20,
		0.48,
		0.52,
		Color3.fromRGB(248, 252, 254),
		Color3.fromRGB(18, 66, 114),
		22,
		{
			rot = -4,
			strokePx = if dense then 4 else 10,
			highlightColor = Color3.fromRGB(196, 244, 248),
			drips = true,
			dripCount = 7,
			seed = seed + 2,
		}
	)
	addSprayDots(c, seed + 202, 18, 0.06, 0.34, 0.88, 0.56, {
		Color3.fromRGB(244, 250, 252),
		Color3.fromRGB(98, 212, 198),
		Color3.fromRGB(244, 212, 114),
	}, 20, comp)
end

local function paint03WoryeonggyoBridge(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 5월 초저녁 라벤더·살구·강청록 하늘과 수면(무광 파스텔)
	makeBox(c, 0.02, 0.05, 0.96, 0.58, Color3.fromRGB(122, 118, 168), 5, {
		gradMid = Color3.fromRGB(218, 166, 138),
		gradTo = Color3.fromRGB(246, 214, 156),
		gradRot = 90,
		corner = 0.03,
	})
	makeBox(c, 0.02, 0.62, 0.96, 0.33, Color3.fromRGB(44, 96, 126), 6, {
		gradTo = Color3.fromRGB(76, 146, 158),
		gradRot = 90,
		corner = 0.02,
	})
	-- 큰 보름달(무광 크림 페인트)
	local moonW = math.clamp(0.28 / comp, 0.12, 0.30)
	makeBox(c, 0.74, 0.28, moonW, 0.34, Color3.fromRGB(252, 240, 194), 7, {
		anchorCenter = true,
		corner = 0.5,
		strokeColor = Color3.fromRGB(234, 194, 116),
		strokePx = if dense then 2 else 5,
	})
	-- 월영정 팔각 정자 실루엣(다리 중앙)
	local pavCol = Color3.fromRGB(84, 52, 42)
	makeBox(c, 0.48, 0.37, 0.14, 0.06, pavCol, 12, { anchorCenter = true, corner = 0.3 })
	makeBox(
		c,
		0.48,
		0.43,
		0.18,
		0.05,
		Color3.fromRGB(112, 68, 48),
		12,
		{ anchorCenter = true, corner = 0.25 }
	)
	makeBox(c, 0.48, 0.51, 0.10, 0.13, Color3.fromRGB(146, 94, 62), 11, {
		anchorCenter = true,
		strokeColor = pavCol,
		strokePx = if dense then 2 else 4,
	})
	-- Path2D: 월영교 목조 아치 + 난간 + 수면 달빛 반영
	local archT = if dense then 9 else 22
	makeCurve(c, {
		{ x = 0.04, y = 0.63, rx = 0.16, ry = -0.03 },
		{ x = 0.48, y = 0.54, lx = -0.18, ly = 0.0, rx = 0.18, ry = 0.0 },
		{ x = 0.96, y = 0.63, lx = -0.16, ly = -0.03 },
	}, Color3.fromRGB(154, 96, 56), archT, 14, false, Color3.fromRGB(204, 138, 78), 0)
	-- 하부 반원 아치
	makeCurve(c, {
		{ x = 0.20, y = 0.65, rx = 0.10, ry = -0.14 },
		{ x = 0.48, y = 0.58, lx = -0.10, ly = 0.0, rx = 0.10, ry = 0.0 },
		{ x = 0.76, y = 0.65, lx = -0.10, ly = -0.14 },
	}, Color3.fromRGB(98, 60, 42), archT * 0.6, 13)
	-- 교각
	for _, px in { 0.14, 0.28, 0.42, 0.54, 0.68, 0.82 } do
		makeBox(c, px, 0.59, 0.016, 0.15, Color3.fromRGB(82, 54, 44), 10)
	end
	-- 수면 물결 반사
	for i = 1, 5 do
		local rw = 0.16 - i * 0.02
		makeBox(c, 0.74, 0.68 + i * 0.045, rw, 0.018, Color3.fromRGB(248, 226, 162), 15, {
			anchorCenter = true,
			corner = 0.5,
			trans = 0.18 + i * 0.1,
		})
	end
	makeTagText(
		c,
		"월영",
		0.08,
		0.14,
		0.34,
		0.36,
		Color3.fromRGB(252, 238, 186),
		Color3.fromRGB(58, 42, 72),
		20,
		{
			rot = -3,
			strokePx = if dense then 3 else 8,
			drips = dense,
			dripCount = 4,
			seed = seed + 3,
		}
	)
end

local function paint04FlyingCranes(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 맑은 5월 하늘과 연민트 봄구름 바탕
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(118, 186, 214), 5, {
		gradMid = Color3.fromRGB(184, 224, 222),
		gradTo = Color3.fromRGB(242, 236, 206),
		gradRot = 75,
		corner = 0.03,
	})
	-- 금빛 봄 해
	local sunW = math.clamp(0.32 / comp, 0.14, 0.34)
	makeBox(c, 0.22, 0.34, sunW, 0.40, Color3.fromRGB(244, 198, 92), 6, {
		anchorCenter = true,
		corner = 0.5,
		gradTo = Color3.fromRGB(236, 134, 88),
		gradRot = 135,
	})
	-- 겹친 봄 구름 밴드
	makeBox(
		c,
		0.04,
		0.68,
		0.44,
		0.20,
		Color3.fromRGB(248, 246, 238),
		7,
		{ corner = 0.5, trans = 0.12 }
	)
	makeBox(
		c,
		0.38,
		0.74,
		0.54,
		0.18,
		Color3.fromRGB(234, 244, 238),
		8,
		{ corner = 0.5, trans = 0.14 }
	)
	makeBox(
		c,
		0.62,
		0.14,
		0.32,
		0.14,
		Color3.fromRGB(250, 248, 242),
		7,
		{ corner = 0.5, trans = 0.18 }
	)

	-- Path2D: 비상하는 안동 학 3마리(흰 날개 + 주홍 정수리 + 먹색 날개끝)
	local cranes = {
		{ cx = 0.48, cy = 0.42, sc = 1.0 },
		{ cx = 0.76, cy = 0.34, sc = 0.75 },
		{ cx = 0.26, cy = 0.62, sc = 0.68 },
	}
	local baseT = if dense then 8 else 20
	for i, cr in cranes do
		local s = cr.sc
		-- 뒤쪽 날개(먹색 끝)
		makeCurve(c, {
			{ x = cr.cx - 0.18 * s, y = cr.cy - 0.16 * s, rx = 0.07 * s, ry = 0.02 * s },
			{ x = cr.cx, y = cr.cy, lx = -0.05 * s, ly = -0.06 * s, rx = 0.06 * s, ry = -0.07 * s },
			{ x = cr.cx + 0.16 * s, y = cr.cy - 0.12 * s, lx = -0.06 * s, ly = -0.03 * s },
		}, Color3.fromRGB(38, 42, 52), baseT * s * 1.15, 11 + i)
		-- 흰 몸통과 큰 날개
		makeCurve(c, {
			{ x = cr.cx - 0.16 * s, y = cr.cy - 0.12 * s, rx = 0.07 * s, ry = 0.04 * s },
			{
				x = cr.cx,
				y = cr.cy + 0.03 * s,
				lx = -0.05 * s,
				ly = -0.03 * s,
				rx = 0.06 * s,
				ry = -0.06 * s,
			},
			{ x = cr.cx + 0.15 * s, y = cr.cy - 0.08 * s, lx = -0.06 * s, ly = -0.02 * s },
		}, Color3.fromRGB(252, 250, 246), baseT * s * 0.9, 13 + i)
		-- 뻗은 목과 부리
		makeCurve(c, {
			{ x = cr.cx + 0.02 * s, y = cr.cy + 0.02 * s, rx = 0.06 * s, ry = -0.03 * s },
			{ x = cr.cx + 0.14 * s, y = cr.cy + 0.05 * s, lx = -0.04 * s, ly = -0.02 * s },
		}, Color3.fromRGB(252, 250, 246), baseT * s * 0.55, 14 + i)
		-- 주홍 관(정수리 점)
		local crownW = math.clamp(0.036 * s / comp, 0.016, 0.04)
		makeBox(
			c,
			cr.cx + 0.11 * s,
			cr.cy + 0.03 * s,
			crownW,
			0.045 * s,
			Color3.fromRGB(218, 66, 54),
			16 + i,
			{
				anchorCenter = true,
				corner = 0.5,
			}
		)
	end
	makeTagText(
		c,
		"안동",
		0.66,
		0.56,
		0.28,
		0.34,
		Color3.fromRGB(218, 72, 58),
		Color3.fromRGB(252, 248, 240),
		20,
		{ rot = 3, strokePx = if dense then 3 else 7, seed = seed + 4 }
	)
end

local function paint05KoreanRedPine(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 따뜻한 한지 크림·봄 햇살 바탕
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(236, 228, 204), 5, {
		gradTo = Color3.fromRGB(206, 224, 192),
		gradRot = 45,
		corner = 0.03,
	})
	-- 큰 주홍 태양 원반
	local sunW = math.clamp(0.36 / comp, 0.16, 0.36)
	makeBox(c, 0.68, 0.36, sunW, 0.44, Color3.fromRGB(224, 102, 74), 6, {
		anchorCenter = true,
		corner = 0.5,
		trans = 0.12,
	})
	-- Path2D: 굽이치는 안동 적송(계피·적갈색 줄기와 가지)
	local trunkT = if dense then 15 else 38
	makeCurve(c, {
		{ x = 0.18, y = 0.94, rx = 0.02, ry = -0.18 },
		{ x = 0.32, y = 0.56, lx = -0.06, ly = 0.12, rx = 0.08, ry = -0.12 },
		{ x = 0.52, y = 0.32, lx = -0.08, ly = 0.06, rx = 0.10, ry = -0.04 },
		{ x = 0.78, y = 0.28, lx = -0.08, ly = 0.04 },
	}, Color3.fromRGB(148, 76, 52), trunkT, 10, false, Color3.fromRGB(186, 104, 68), 45)
	makeCurve(c, {
		{ x = 0.34, y = 0.54, rx = -0.06, ry = -0.08 },
		{ x = 0.14, y = 0.36, lx = 0.06, ly = 0.04 },
	}, Color3.fromRGB(132, 68, 48), trunkT * 0.6, 10)
	makeCurve(c, {
		{ x = 0.46, y = 0.38, rx = 0.08, ry = 0.06 },
		{ x = 0.66, y = 0.54, lx = -0.06, ly = -0.04 },
	}, Color3.fromRGB(138, 72, 50), trunkT * 0.55, 10)

	-- 5월 싱그러운 솔잎 구름 패드(짙은 솔잎 + 햇빛 온녹색 2단)
	local pads = {
		{ x = 0.16, y = 0.30, w = 0.24, h = 0.20 },
		{ x = 0.42, y = 0.20, w = 0.30, h = 0.22 },
		{ x = 0.74, y = 0.24, w = 0.28, h = 0.20 },
		{ x = 0.64, y = 0.50, w = 0.26, h = 0.18 },
	}
	for i, pd in pads do
		makeBox(c, pd.x, pd.y + 0.03, pd.w, pd.h, Color3.fromRGB(46, 86, 50), 12 + i, {
			anchorCenter = true,
			corner = 0.5,
		})
		makeBox(
			c,
			pd.x - 0.01,
			pd.y - 0.01,
			pd.w * 0.88,
			pd.h * 0.78,
			Color3.fromRGB(78, 134, 68),
			14 + i,
			{
				anchorCenter = true,
				corner = 0.5,
				gradTo = Color3.fromRGB(112, 162, 82),
				gradRot = -30,
			}
		)
	end
	makeTagText(
		c,
		"안동",
		0.40,
		0.62,
		0.48,
		0.30,
		Color3.fromRGB(42, 74, 48),
		Color3.fromRGB(246, 238, 212),
		20,
		{ strokePx = if dense then 3 else 7, drips = true, dripCount = 5, seed = seed + 5 }
	)
end

local function paint06HangulAndong(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 스프링 에메랄드·산호·선옐로우 버블 스로우업 바탕
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(54, 162, 118), 5, {
		gradMid = Color3.fromRGB(98, 196, 132),
		gradTo = Color3.fromRGB(246, 214, 96),
		gradRot = 25,
		corner = 0.04,
	})
	-- 겹친 버블 백플레이트
	local bubbles = {
		{ x = 0.26, y = 0.52, w = 0.34, h = 0.72, col = Color3.fromRGB(242, 108, 92) },
		{ x = 0.52, y = 0.48, w = 0.38, h = 0.78, col = Color3.fromRGB(250, 212, 78) },
		{ x = 0.76, y = 0.52, w = 0.32, h = 0.70, col = Color3.fromRGB(62, 186, 164) },
	}
	for i, b in bubbles do
		makeBox(c, b.x, b.y, b.w, b.h, b.col, 7 + i, {
			anchorCenter = true,
			corner = 0.46,
			strokeColor = Color3.fromRGB(26, 30, 40),
			strokePx = if dense then 4 else 9,
		})
	end
	-- 와일드스타일 Path2D 스우시 화살 곡선
	makeCurve(c, {
		{ x = 0.06, y = 0.80, rx = 0.16, ry = -0.34 },
		{ x = 0.48, y = 0.16, lx = -0.18, ly = 0.0, rx = 0.20, ry = 0.0 },
		{ x = 0.94, y = 0.76, lx = -0.14, ly = -0.28 },
	}, Color3.fromRGB(252, 248, 232), if dense then 6 else 16, 13)
	-- 초대형 한글 "안동" 스로우업
	makeTagText(
		c,
		"안동",
		0.10,
		0.12,
		0.80,
		0.68,
		Color3.fromRGB(252, 232, 92),
		Color3.fromRGB(24, 28, 38),
		18,
		{
			rot = -4,
			strokePx = if dense then 6 else 14,
			highlightColor = Color3.fromRGB(255, 250, 210),
			drips = true,
			dripCount = 9,
			seed = seed + 6,
		}
	)
	addSprayDots(c, seed + 606, 22, 0.04, 0.08, 0.92, 0.84, {
		Color3.fromRGB(255, 250, 224),
		Color3.fromRGB(242, 98, 86),
		Color3.fromRGB(36, 142, 128),
	}, 22, comp)
end

local function paint07HangulJeonghadong(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 코발트·민트·살구 대각선 와일드스타일 블록
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(48, 98, 178), 5, {
		gradTo = Color3.fromRGB(64, 168, 174),
		gradRot = -20,
		corner = 0.03,
	})
	makeBox(c, 0.06, 0.14, 0.44, 0.72, Color3.fromRGB(118, 214, 178), 7, {
		rot = -6,
		corner = 0.14,
		strokeColor = Color3.fromRGB(24, 34, 58),
		strokePx = if dense then 3 else 8,
	})
	makeBox(c, 0.48, 0.14, 0.46, 0.72, Color3.fromRGB(246, 166, 108), 8, {
		rot = 5,
		corner = 0.14,
		strokeColor = Color3.fromRGB(24, 34, 58),
		strokePx = if dense then 3 else 8,
	})
	-- Path2D 다이내믹 스트리트 리본
	makeCurve(c, {
		{ x = 0.04, y = 0.24, rx = 0.18, ry = 0.18 },
		{ x = 0.50, y = 0.84, lx = -0.16, ly = 0.04, rx = 0.18, ry = -0.04 },
		{ x = 0.96, y = 0.22, lx = -0.14, ly = 0.20 },
	}, Color3.fromRGB(252, 238, 148), if dense then 7 else 18, 12)
	makeTagText(
		c,
		"정하동",
		0.07,
		0.14,
		0.86,
		0.64,
		Color3.fromRGB(248, 252, 255),
		Color3.fromRGB(22, 36, 72),
		18,
		{
			rot = 3,
			strokePx = if dense then 5 else 13,
			highlightColor = Color3.fromRGB(186, 246, 232),
			drips = true,
			dripCount = 10,
			seed = seed + 7,
		}
	)
	addSprayDots(c, seed + 707, 20, 0.05, 0.08, 0.90, 0.82, {
		Color3.fromRGB(252, 224, 122),
		Color3.fromRGB(132, 228, 192),
		Color3.fromRGB(246, 134, 96),
	}, 22, comp)
end

local function paint08HangulGangnam(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 테라코타·틸·크림 기하학 스트리트 벽화
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(238, 228, 206), 5, { corner = 0.03 })
	makeBox(c, 0.04, 0.08, 0.36, 0.84, Color3.fromRGB(204, 94, 68), 6, {
		gradTo = Color3.fromRGB(228, 134, 86),
		gradRot = 90,
		corner = 0.06,
	})
	makeBox(c, 0.60, 0.08, 0.36, 0.84, Color3.fromRGB(42, 122, 128), 6, {
		gradTo = Color3.fromRGB(64, 162, 152),
		gradRot = 90,
		corner = 0.06,
	})
	-- 기하학 원형·스텐실 바
	local discW = math.clamp(0.46 / comp, 0.22, 0.46)
	makeBox(c, 0.50, 0.50, discW, 0.72, Color3.fromRGB(244, 198, 94), 8, {
		anchorCenter = true,
		corner = 0.5,
		strokeColor = Color3.fromRGB(36, 44, 52),
		strokePx = if dense then 4 else 9,
	})
	for i = 1, 4 do
		makeBox(c, 0.08, 0.16 + (i - 1) * 0.19, 0.14, 0.07, Color3.fromRGB(246, 238, 218), 9, {
			corner = 0.3,
		})
		makeBox(c, 0.78, 0.16 + (i - 1) * 0.19, 0.14, 0.07, Color3.fromRGB(244, 202, 102), 9, {
			corner = 0.3,
		})
	end
	makeCurve(c, {
		{ x = 0.10, y = 0.82, rx = 0.18, ry = -0.12 },
		{ x = 0.50, y = 0.86, lx = -0.12, ly = 0.06, rx = 0.12, ry = -0.06 },
		{ x = 0.90, y = 0.18, lx = -0.14, ly = 0.18 },
	}, Color3.fromRGB(34, 42, 52), if dense then 5 else 13, 12)
	makeTagText(
		c,
		"강남",
		0.14,
		0.14,
		0.72,
		0.66,
		Color3.fromRGB(248, 244, 232),
		Color3.fromRGB(32, 38, 46),
		18,
		{
			rot = -3,
			strokePx = if dense then 5 else 13,
			highlightColor = Color3.fromRGB(255, 236, 168),
			drips = true,
			dripCount = 7,
			seed = seed + 8,
		}
	)
end

local function paint09SpringButterflies(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 5월 신록·연두·따뜻한 노랑 봄나비 벽화
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(186, 228, 174), 5, {
		gradMid = Color3.fromRGB(228, 242, 184),
		gradTo = Color3.fromRGB(142, 206, 168),
		gradRot = 40,
		corner = 0.03,
	})
	-- 신록 잎사귀 줄기(Path2D)
	local stemT = if dense then 5 else 14
	makeCurve(c, {
		{ x = 0.04, y = 0.92, rx = 0.14, ry = -0.26 },
		{ x = 0.34, y = 0.44, lx = -0.10, ly = 0.14, rx = 0.10, ry = -0.12 },
		{ x = 0.62, y = 0.18, lx = -0.10, ly = 0.06 },
	}, Color3.fromRGB(58, 126, 62), stemT, 8)
	makeCurve(c, {
		{ x = 0.96, y = 0.90, rx = -0.14, ry = -0.24 },
		{ x = 0.72, y = 0.52, lx = 0.10, ly = 0.10, rx = -0.10, ry = -0.10 },
		{ x = 0.54, y = 0.34, lx = 0.06, ly = 0.06 },
	}, Color3.fromRGB(68, 142, 68), stemT * 0.9, 8)

	-- 5월 초록 잎사귀 패드
	local leaves = {
		{ x = 0.18, y = 0.72, w = 0.16, h = 0.16, rot = -28, col = Color3.fromRGB(78, 148, 66) },
		{ x = 0.28, y = 0.48, w = 0.18, h = 0.18, rot = 22, col = Color3.fromRGB(102, 168, 74) },
		{ x = 0.48, y = 0.26, w = 0.16, h = 0.15, rot = -18, col = Color3.fromRGB(122, 184, 82) },
		{ x = 0.78, y = 0.66, w = 0.18, h = 0.18, rot = 30, col = Color3.fromRGB(72, 140, 68) },
		{ x = 0.86, y = 0.46, w = 0.14, h = 0.14, rot = -24, col = Color3.fromRGB(108, 174, 78) },
	}
	for i, lf in leaves do
		makeBox(c, lf.x, lf.y, lf.w, lf.h, lf.col, 9 + i, {
			anchorCenter = true,
			rot = lf.rot,
			corner = 0.45,
			strokeColor = Color3.fromRGB(44, 92, 46),
			strokePx = if dense then 2 else 5,
		})
	end

	-- 호랑나비 2마리(노랑 날개 + 먹색 테두리 + 산호/청록 점)
	local butterflies = {
		{ x = 0.44, y = 0.54, sc = 1.0, rot = -14 },
		{ x = 0.72, y = 0.30, sc = 0.74, rot = 18 },
	}
	for i, bf in butterflies do
		local ww = math.clamp(0.16 * bf.sc / comp, 0.08, 0.18)
		local wh = 0.22 * bf.sc
		local dark = Color3.fromRGB(36, 40, 44)
		makeBox(
			c,
			bf.x - ww * 0.62,
			bf.y - wh * 0.2,
			ww,
			wh,
			Color3.fromRGB(248, 212, 74),
			16 + i,
			{
				anchorCenter = true,
				rot = bf.rot - 22,
				corner = 0.46,
				strokeColor = dark,
				strokePx = if dense then 3 else 7,
			}
		)
		makeBox(
			c,
			bf.x + ww * 0.62,
			bf.y - wh * 0.2,
			ww,
			wh,
			Color3.fromRGB(248, 212, 74),
			16 + i,
			{
				anchorCenter = true,
				rot = bf.rot + 22,
				corner = 0.46,
				strokeColor = dark,
				strokePx = if dense then 3 else 7,
			}
		)
		makeBox(
			c,
			bf.x - ww * 0.45,
			bf.y + wh * 0.46,
			ww * 0.74,
			wh * 0.76,
			Color3.fromRGB(242, 188, 66),
			15 + i,
			{
				anchorCenter = true,
				rot = bf.rot + 16,
				corner = 0.46,
				strokeColor = dark,
				strokePx = if dense then 2 else 6,
			}
		)
		makeBox(
			c,
			bf.x + ww * 0.45,
			bf.y + wh * 0.46,
			ww * 0.74,
			wh * 0.76,
			Color3.fromRGB(242, 188, 66),
			15 + i,
			{
				anchorCenter = true,
				rot = bf.rot - 16,
				corner = 0.46,
				strokeColor = dark,
				strokePx = if dense then 2 else 6,
			}
		)
		-- 몸통
		makeBox(c, bf.x, bf.y + wh * 0.08, ww * 0.22, wh * 1.15, dark, 18 + i, {
			anchorCenter = true,
			rot = bf.rot,
			corner = 0.5,
		})
	end
	addSprayDots(c, seed + 909, 18, 0.06, 0.08, 0.88, 0.82, {
		Color3.fromRGB(252, 232, 114),
		Color3.fromRGB(244, 148, 108),
		Color3.fromRGB(78, 168, 128),
	}, 21, comp)
end

local function paint10DosanRooflines(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 슬레이트·오커·청자 옥색 안동 기와지붕 기하학 추상화
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(224, 214, 192), 5, {
		gradTo = Color3.fromRGB(168, 202, 194),
		gradRot = 90,
		corner = 0.03,
	})
	-- 원형 햇살·옥빛 패널
	local sunW = math.clamp(0.32 / comp, 0.14, 0.34)
	makeBox(c, 0.78, 0.26, sunW, 0.36, Color3.fromRGB(216, 164, 78), 6, {
		anchorCenter = true,
		corner = 0.5,
	})
	-- 기와 처마 3겹(Path2D 우아한 곡선 용마루 + 기와 골)
	local roofT = if dense then 12 else 30
	local roofs = {
		{
			y = 0.34,
			dip = 0.08,
			col = Color3.fromRGB(64, 76, 92),
			trim = Color3.fromRGB(122, 164, 152),
		},
		{
			y = 0.58,
			dip = 0.09,
			col = Color3.fromRGB(52, 64, 78),
			trim = Color3.fromRGB(206, 154, 78),
		},
		{
			y = 0.80,
			dip = 0.07,
			col = Color3.fromRGB(76, 92, 104),
			trim = Color3.fromRGB(98, 148, 138),
		},
	}
	for i, rf in roofs do
		makeCurve(c, {
			{ x = 0.04, y = rf.y - 0.10, rx = 0.16, ry = 0.12 },
			{ x = 0.50, y = rf.y + rf.dip, lx = -0.22, ly = 0.0, rx = 0.22, ry = 0.0 },
			{ x = 0.96, y = rf.y - 0.10, lx = -0.16, ly = 0.12 },
		}, rf.col, roofT, 10 + i * 2)
		makeCurve(c, {
			{ x = 0.06, y = rf.y - 0.04, rx = 0.16, ry = 0.10 },
			{ x = 0.50, y = rf.y + rf.dip + 0.05, lx = -0.22, ly = 0.0, rx = 0.22, ry = 0.0 },
			{ x = 0.94, y = rf.y - 0.04, lx = -0.16, ly = 0.10 },
		}, rf.trim, roofT * 0.38, 11 + i * 2)
	end
	-- 목조 기둥 수직 리듬
	for _, px in { 0.16, 0.36, 0.62, 0.84 } do
		makeBox(c, px, 0.44, 0.022, 0.48, Color3.fromRGB(126, 82, 54), 8, { trans = 0.14 })
	end
	makeTagText(
		c,
		"안동",
		0.10,
		0.12,
		0.36,
		0.36,
		Color3.fromRGB(246, 236, 206),
		Color3.fromRGB(48, 58, 70),
		20,
		{ strokePx = if dense then 3 else 8, seed = seed + 10 }
	)
end

local function paint11FolkFestivalRibbons(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(246, 238, 218), 5, {
		gradTo = Color3.fromRGB(238, 224, 198),
		gradRot = 60,
		corner = 0.03,
	})
	-- 축제 북(태극 봄빛 변주 원판)
	local drumW = math.clamp(0.42 / comp, 0.20, 0.42)
	makeBox(c, 0.34, 0.50, drumW, 0.68, Color3.fromRGB(224, 86, 68), 8, {
		anchorCenter = true,
		corner = 0.5,
		strokeColor = Color3.fromRGB(44, 34, 34),
		strokePx = if dense then 4 else 9,
	})
	makeBox(c, 0.34, 0.50, drumW * 0.64, 0.44, Color3.fromRGB(246, 202, 76), 9, {
		anchorCenter = true,
		corner = 0.5,
	})
	makeBox(c, 0.34, 0.50, drumW * 0.32, 0.22, Color3.fromRGB(46, 136, 168), 10, {
		anchorCenter = true,
		corner = 0.5,
	})
	-- Path2D: 휘날리는 상모 오방 봄 리본 4줄
	local ribT = if dense then 9 else 22
	local ribbons = {
		{
			col = Color3.fromRGB(226, 78, 64),
			g = Color3.fromRGB(246, 146, 78),
			y0 = 0.28,
			y1 = 0.72,
		},
		{
			col = Color3.fromRGB(42, 152, 168),
			g = Color3.fromRGB(98, 206, 178),
			y0 = 0.54,
			y1 = 0.22,
		},
		{
			col = Color3.fromRGB(242, 196, 68),
			g = Color3.fromRGB(122, 186, 86),
			y0 = 0.76,
			y1 = 0.44,
		},
		{
			col = Color3.fromRGB(72, 156, 94),
			g = Color3.fromRGB(46, 128, 172),
			y0 = 0.18,
			y1 = 0.84,
		},
	}
	for i, rb in ribbons do
		makeCurve(c, {
			{ x = 0.05, y = rb.y0, rx = 0.16, ry = -0.22 },
			{ x = 0.42, y = (rb.y0 + rb.y1) * 0.5, lx = -0.14, ly = 0.18, rx = 0.16, ry = -0.18 },
			{ x = 0.74, y = rb.y1, lx = -0.14, ly = -0.14, rx = 0.12, ry = 0.12 },
			{ x = 0.96, y = 1 - rb.y0, lx = -0.10, ly = -0.10 },
		}, rb.col, ribT * (1.1 - i * 0.12), 12 + i, false, rb.g, 0)
	end
	makeTagText(
		c,
		"하회",
		0.58,
		0.24,
		0.36,
		0.48,
		Color3.fromRGB(226, 78, 64),
		Color3.fromRGB(252, 246, 228),
		20,
		{
			rot = 5,
			strokePx = if dense then 4 else 9,
			drips = true,
			dripCount = 5,
			seed = seed + 11,
		}
	)
	addSprayDots(c, seed + 1111, 20, 0.05, 0.08, 0.90, 0.84, {
		Color3.fromRGB(226, 78, 64),
		Color3.fromRGB(246, 202, 76),
		Color3.fromRGB(46, 152, 168),
		Color3.fromRGB(84, 172, 96),
	}, 18, comp)
end

local function paint12SunRiverValley(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 파스텔 봄 하늘
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(168, 214, 224), 5, {
		gradMid = Color3.fromRGB(232, 232, 198),
		gradTo = Color3.fromRGB(246, 206, 154),
		gradRot = 90,
		corner = 0.03,
	})
	-- 지오메트릭 큰 태양 + 햇살 띠
	local sunW = math.clamp(0.42 / comp, 0.20, 0.44)
	makeBox(c, 0.50, 0.36, sunW, 0.52, Color3.fromRGB(242, 162, 78), 7, {
		anchorCenter = true,
		corner = 0.5,
		gradTo = Color3.fromRGB(238, 108, 86),
		gradRot = 135,
	})
	for i = 1, 7 do
		local ang = -60 + (i - 1) * 20
		makeBox(c, 0.50, 0.36, 0.024, 0.72, Color3.fromRGB(252, 232, 148), 6, {
			anchorCenter = true,
			rot = ang,
			trans = 0.42,
		})
	end
	-- 계단식 봄 언덕 3겹 + 강줄기(Path2D)
	local hillT = if dense then 16 else 42
	makeCurve(c, {
		{ x = 0.02, y = 0.62, rx = 0.18, ry = -0.14 },
		{ x = 0.48, y = 0.66, lx = -0.18, ly = -0.06, rx = 0.18, ry = 0.06 },
		{ x = 0.98, y = 0.58, lx = -0.16, ly = -0.10 },
	}, Color3.fromRGB(122, 178, 96), hillT, 10)
	makeCurve(c, {
		{ x = 0.02, y = 0.76, rx = 0.20, ry = 0.08 },
		{ x = 0.52, y = 0.72, lx = -0.18, ly = 0.08, rx = 0.18, ry = -0.08 },
		{ x = 0.98, y = 0.78, lx = -0.18, ly = 0.04 },
	}, Color3.fromRGB(78, 144, 82), hillT * 1.1, 12)
	makeCurve(c, {
		{ x = 0.02, y = 0.88, rx = 0.22, ry = -0.06 },
		{ x = 0.50, y = 0.86, lx = -0.18, ly = 0.05, rx = 0.18, ry = -0.05 },
		{ x = 0.98, y = 0.88, lx = -0.20, ly = 0.06 },
	}, Color3.fromRGB(52, 162, 178), hillT * 0.75, 14)

	makeTagText(
		c,
		"안동강남",
		0.14,
		0.10,
		0.72,
		0.30,
		Color3.fromRGB(252, 248, 232),
		Color3.fromRGB(52, 86, 74),
		18,
		{ strokePx = if dense then 3 else 8, seed = seed + 12 }
	)
end

local function paint13SchoolCollage(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 안동강남초 옆 밝고 건전한 꿈나무 스텐실 콜라주(연필·종이비행기·음표·별)
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(242, 246, 234), 5, {
		gradMid = Color3.fromRGB(204, 236, 244),
		gradTo = Color3.fromRGB(250, 236, 186),
		gradRot = 20,
		corner = 0.03,
	})
	-- 큰 색연필 2자루
	makeBox(c, 0.18, 0.56, 0.26, 0.12, Color3.fromRGB(246, 198, 68), 10, {
		anchorCenter = true,
		rot = -32,
		corner = 0.18,
		strokeColor = Color3.fromRGB(48, 52, 62),
		strokePx = if dense then 2 else 6,
	})
	makeBox(c, 0.09, 0.66, 0.06, 0.12, Color3.fromRGB(238, 134, 132), 11, {
		anchorCenter = true,
		rot = -32,
		corner = 0.25,
	})
	makeBox(c, 0.82, 0.66, 0.24, 0.11, Color3.fromRGB(92, 186, 132), 10, {
		anchorCenter = true,
		rot = 26,
		corner = 0.18,
		strokeColor = Color3.fromRGB(48, 52, 62),
		strokePx = if dense then 2 else 6,
	})
	-- 종이비행기 비행 궤적(Path2D)
	makeCurve(c, {
		{ x = 0.08, y = 0.30, rx = 0.16, ry = -0.18 },
		{ x = 0.44, y = 0.24, lx = -0.12, ly = 0.08, rx = 0.14, ry = -0.06 },
		{ x = 0.78, y = 0.18, lx = -0.10, ly = 0.06 },
	}, Color3.fromRGB(72, 152, 206), if dense then 4 else 11, 12)
	-- 종이비행기 몸체
	makeBox(c, 0.80, 0.18, 0.11, 0.11, Color3.fromRGB(252, 252, 254), 14, {
		anchorCenter = true,
		rot = -22,
		strokeColor = Color3.fromRGB(58, 124, 178),
		strokePx = if dense then 2 else 5,
	})
	-- 음표 스텐실
	local noteW = math.clamp(0.08 / comp, 0.04, 0.09)
	makeBox(c, 0.28, 0.28, noteW, 0.10, Color3.fromRGB(234, 108, 86), 14, {
		anchorCenter = true,
		corner = 0.5,
	})
	makeBox(c, 0.28 + noteW * 0.4, 0.18, 0.014, 0.18, Color3.fromRGB(234, 108, 86), 14, {
		anchorCenter = true,
	})
	makeBox(c, 0.66, 0.72, noteW, 0.10, Color3.fromRGB(78, 156, 212), 14, {
		anchorCenter = true,
		corner = 0.5,
	})
	makeBox(c, 0.66 + noteW * 0.4, 0.62, 0.014, 0.18, Color3.fromRGB(78, 156, 212), 14, {
		anchorCenter = true,
	})
	makeTagText(
		c,
		"정하동",
		0.24,
		0.34,
		0.52,
		0.42,
		Color3.fromRGB(64, 146, 204),
		Color3.fromRGB(255, 250, 232),
		18,
		{
			rot = -3,
			strokePx = if dense then 4 else 10,
			highlightColor = Color3.fromRGB(122, 204, 146),
			drips = dense,
			dripCount = 6,
			seed = seed + 13,
		}
	)
	addSprayDots(c, seed + 1313, 20, 0.06, 0.08, 0.88, 0.84, {
		Color3.fromRGB(246, 198, 68),
		Color3.fromRGB(234, 108, 86),
		Color3.fromRGB(86, 178, 128),
		Color3.fromRGB(78, 156, 212),
	}, 16, comp)
end

local function paint14RiverKoiLotus(c: Frame, zone: Zone, comp: number, seed: number)
	local dense = zone == "lower"
	-- 깊은 강 청록 바탕 + 물결 동심원
	makeBox(c, 0.02, 0.05, 0.96, 0.90, Color3.fromRGB(28, 108, 122), 5, {
		gradMid = Color3.fromRGB(42, 138, 142),
		gradTo = Color3.fromRGB(26, 94, 114),
		gradRot = 45,
		corner = 0.03,
	})
	-- 에메랄드·옥빛 연잎 패드 4장
	local pads = {
		{ x = 0.16, y = 0.26, sz = 0.34, col = Color3.fromRGB(58, 148, 92) },
		{ x = 0.84, y = 0.72, sz = 0.36, col = Color3.fromRGB(68, 164, 104) },
		{ x = 0.82, y = 0.24, sz = 0.24, col = Color3.fromRGB(86, 178, 114) },
		{ x = 0.18, y = 0.76, sz = 0.26, col = Color3.fromRGB(52, 136, 88) },
	}
	for i, pd in pads do
		local pw = math.clamp(pd.sz / comp, 0.12, 0.36)
		makeBox(c, pd.x, pd.y, pw, pd.sz, pd.col, 8 + i, {
			anchorCenter = true,
			corner = 0.5,
			strokeColor = Color3.fromRGB(168, 228, 184),
			strokePx = if dense then 2 else 5,
		})
	end
	-- 연꽃(산호·크림)
	local flW = math.clamp(0.14 / comp, 0.07, 0.16)
	makeBox(c, 0.18, 0.24, flW, 0.16, Color3.fromRGB(246, 164, 148), 13, {
		anchorCenter = true,
		corner = 0.5,
		strokeColor = Color3.fromRGB(252, 240, 214),
		strokePx = if dense then 2 else 4,
	})
	-- Path2D: 유영하는 주황·금빛 쌍잉어 곡선 + 물결
	local koiT = if dense then 14 else 36
	makeCurve(c, {
		{ x = 0.26, y = 0.62, rx = 0.10, ry = -0.24 },
		{ x = 0.48, y = 0.34, lx = -0.10, ly = 0.04, rx = 0.12, ry = -0.02 },
		{ x = 0.68, y = 0.48, lx = -0.06, ly = -0.12 },
	}, Color3.fromRGB(238, 108, 68), koiT, 15, false, Color3.fromRGB(250, 206, 92), 30)
	makeCurve(c, {
		{ x = 0.74, y = 0.42, rx = -0.10, ry = 0.24 },
		{ x = 0.52, y = 0.70, lx = 0.10, ly = -0.04, rx = -0.12, ry = 0.02 },
		{ x = 0.32, y = 0.58, lx = 0.06, ly = 0.12 },
	}, Color3.fromRGB(248, 202, 86), koiT * 0.9, 16, false, Color3.fromRGB(252, 244, 214), -30)
	-- 잉어 흰 지느러미·물결 라인
	makeCurve(c, {
		{ x = 0.12, y = 0.50, rx = 0.16, ry = 0.16 },
		{ x = 0.50, y = 0.50, lx = -0.14, ly = -0.14, rx = 0.14, ry = 0.14 },
		{ x = 0.88, y = 0.50, lx = -0.16, ly = -0.16 },
	}, Color3.fromRGB(168, 232, 224), if dense then 4 else 10, 14)

	makeTagText(
		c,
		"낙동",
		0.36,
		0.40,
		0.30,
		0.24,
		Color3.fromRGB(252, 246, 222),
		Color3.fromRGB(22, 68, 78),
		20,
		{ strokePx = if dense then 3 else 7, seed = seed + 14 }
	)
end

type ThemePainter = (Frame, Zone, number, number) -> ()

local PAINTERS: { ThemePainter } = {
	paint01HahoeMask,
	paint02NakdongRiver,
	paint03WoryeonggyoBridge,
	paint04FlyingCranes,
	paint05KoreanRedPine,
	paint06HangulAndong,
	paint07HangulJeonghadong,
	paint08HangulGangnam,
	paint09SpringButterflies,
	paint10DosanRooflines,
	paint11FolkFestivalRibbons,
	paint12SunRiverValley,
	paint13SchoolCollage,
	paint14RiverKoiLotus,
}

-- 하부 눈높이(0~10m) 전용 다층 오버레이: 한글 스로우업 태그, 스텐실 줄무늬, 페인트 흘러내림
local function addEyeLevelStreetOverlay(root: Frame, seed: number, comp: number)
	local wordA = STREET_WORDS[((seed * 3) % #STREET_WORDS) + 1]
	local wordB = STREET_WORDS[((seed * 3 + 3) % #STREET_WORDS) + 1]
	local palettes: { { fill: Color3, out: Color3 } } = {
		{ fill = Color3.fromRGB(252, 228, 92), out = Color3.fromRGB(26, 30, 40) },
		{ fill = Color3.fromRGB(122, 226, 174), out = Color3.fromRGB(24, 44, 54) },
		{ fill = Color3.fromRGB(248, 128, 102), out = Color3.fromRGB(32, 24, 34) },
		{ fill = Color3.fromRGB(248, 246, 236), out = Color3.fromRGB(38, 62, 108) },
	}
	local pA = palettes[(seed % #palettes) + 1]
	local pB = palettes[((seed + 2) % #palettes) + 1]

	-- 중앙 이음매 위 겹쳐 그린 스트리트 버블 피스(좌·우 두 테마를 자연스럽게 레이어링)
	makeBox(root, 0.50, 0.44, 0.16, 0.56, pA.out, 26, {
		anchorCenter = true,
		rot = -7,
		corner = 0.44,
		trans = 0.12,
	})
	makeBox(root, 0.50, 0.44, 0.14, 0.48, pA.fill, 27, {
		anchorCenter = true,
		rot = -7,
		corner = 0.44,
		strokeColor = pA.out,
		strokePx = 3,
	})
	makeTagText(root, wordA, 0.42, 0.22, 0.16, 0.40, pA.out, Color3.fromRGB(252, 250, 242), 29, {
		rot = -7,
		strokePx = 2,
		drips = true,
		dripCount = 5,
		seed = seed + 31,
	})

	-- 보조 스텐실 태그(하단 눈높이 레이어)
	makeTagText(root, wordB, 0.78, 0.52, 0.18, 0.26, pB.fill, pB.out, 28, {
		rot = 4,
		strokePx = 3,
		drips = true,
		dripCount = 4,
		seed = seed + 47,
	})
	-- 가로 스프레이 스텐실 띠
	makeCurve(root, {
		{ x = 0.02, y = 0.74, rx = 0.18, ry = -0.08 },
		{ x = 0.50, y = 0.70, lx = -0.18, ly = 0.06, rx = 0.18, ry = -0.06 },
		{ x = 0.98, y = 0.74, lx = -0.16, ly = 0.06 },
	}, pB.fill, 5, 25)
	addSprayDots(root, seed + 555, 24, 0.02, 0.06, 0.96, 0.72, {
		pA.fill,
		pB.fill,
		Color3.fromRGB(252, 250, 242),
	}, 30, comp)
end

-- 패널 내측 면에 무광 그래피티 벽화 SurfaceGui 를 부착한다.
-- secondaryIndex 를 넘기면 하부(lower) 넓은 패널의 우측 반에 서로 다른 두 번째 테마를 배치한다.
function GraffitiMurals.attachPanel(
	panel: BasePart,
	face: Enum.NormalId,
	muralIndex: number,
	zone: Zone,
	secondaryIndex: number?
): SurfaceGui
	local idxA = wrapThemeIndex(muralIndex)
	local themeA = GraffitiMurals.THEMES[idxA]
	local isLower = zone == "lower"

	-- Folder("MuralHost") 하위에 두고 Adornee = panel 로 지정:
	-- 1) 패널과 함께 StreamingEnabled 로 원자적 스트리밍
	-- 2) SignSurface.fixModelSigns 및 NightLights 간판 야간 발광 대상에서 구조적 제외
	local host = Instance.new("Folder")
	host.Name = "MuralHost"
	host.Parent = panel

	local surface = Instance.new("SurfaceGui")
	surface.Name = GraffitiMurals.SURFACE_NAME
	surface.Adornee = panel
	surface.Face = face
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.CanvasSize = if isLower
		then GraffitiMurals.CANVAS_LOWER
		else GraffitiMurals.CANVAS_UPPER
	surface.MaxDistance = if isLower
		then GraffitiMurals.MAX_DIST_LOWER
		else GraffitiMurals.MAX_DIST_UPPER
	surface.LightInfluence = 1 -- 무광 페인트: 낮에는 자연광, 밤에는 가로등 조명만 받는다
	surface.Brightness = 1
	surface.AlwaysOnTop = false
	surface.ClipsDescendants = true
	surface.ZOffset = 0.04
	surface.ResetOnSpawn = false
	surface:SetAttribute(GraffitiMurals.ATTRIBUTE_NAME, true)
	surface:SetAttribute("MuralZone", zone)
	surface:SetAttribute("MuralTheme", themeA.id)
	surface:SetAttribute("MuralIndex", idxA)
	surface.Parent = host

	-- 실제 패널 면의 가로/세로 비율 계산(Left/Right 면은 Z가 폭, Y가 높이)
	local faceW = if face == Enum.NormalId.Left or face == Enum.NormalId.Right
		then panel.Size.Z
		else panel.Size.X
	local faceH = math.max(panel.Size.Y, 1)
	local realAspect = faceW / faceH

	local root = Instance.new("Frame")
	root.Name = "MuralCanvas"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = surface

	if isLower then
		-- 하부(-2m..10m): 지면 위 0m..10m = Y 0.0..0.833 구간에 2개 벽화를 좌·우 겹쳐 배치
		local idxB = if secondaryIndex
			then wrapThemeIndex(secondaryIndex)
			else wrapThemeIndex(idxA + 5)
		if idxB == idxA then
			idxB = wrapThemeIndex(idxA + 1)
		end
		surface:SetAttribute("MuralThemeRight", GraffitiMurals.THEMES[idxB].id)
		surface:SetAttribute("MuralIndexRight", idxB)

		local halfAspect = (realAspect * 0.5) / 0.833
		local comp = math.clamp(halfAspect / 2.0, 0.9, 2.8)

		local leftFrame = Instance.new("Frame")
		leftFrame.Name = "MuralLeft"
		leftFrame.Position = UDim2.fromScale(0.0, 0.0)
		leftFrame.Size = UDim2.fromScale(0.51, 0.835)
		leftFrame.BackgroundTransparency = 1
		leftFrame.BorderSizePixel = 0
		leftFrame.ClipsDescendants = true
		leftFrame.ZIndex = 4
		leftFrame.Parent = root

		local rightFrame = Instance.new("Frame")
		rightFrame.Name = "MuralRight"
		rightFrame.Position = UDim2.fromScale(0.49, 0.0)
		rightFrame.Size = UDim2.fromScale(0.51, 0.835)
		rightFrame.BackgroundTransparency = 1
		rightFrame.BorderSizePixel = 0
		rightFrame.ClipsDescendants = true
		rightFrame.ZIndex = 4
		rightFrame.Parent = root

		PAINTERS[idxA](leftFrame, "lower", comp, idxA * 17 + 3)
		PAINTERS[idxB](rightFrame, "lower", comp, idxB * 23 + 7)
		addEyeLevelStreetOverlay(root, idxA * 13 + idxB * 7, comp)
		addConcreteBaseAndWeathering(root, "lower", idxA * 31 + idxB, 6)
	else
		-- 상부(10m..82m): 웅장한 대형 단일 벽화(약 145m x 72m, 2:1 비율)
		local comp = math.clamp(realAspect / 2.0, 0.75, 1.45)
		local artFrame = Instance.new("Frame")
		artFrame.Name = "MuralMonument"
		artFrame.Position = UDim2.fromScale(0.015, 0.03)
		artFrame.Size = UDim2.fromScale(0.97, 0.94)
		artFrame.BackgroundTransparency = 1
		artFrame.BorderSizePixel = 0
		artFrame.ClipsDescendants = true
		artFrame.ZIndex = 4
		artFrame.Parent = root

		PAINTERS[idxA](artFrame, "upper", comp, idxA * 37 + 11)
		addConcreteBaseAndWeathering(root, "upper", idxA * 41 + 5, 4)
	end

	return surface
end

return GraffitiMurals
