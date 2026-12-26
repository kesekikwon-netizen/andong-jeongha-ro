--!strict
-- 한국형 클린 다크/글래스 UI 테마. 모든 UI 모듈이 색·폰트·여백을 여기서만 가져간다.
-- 한글 폰트는 NotoSansKR(rbxasset 폰트 패밀리)로 통일한다.
-- 터치 타깃은 모바일 세이프에어리어를 고려해 최소 44px 이상으로 잡는다.

local Theme = {}

-- 한글 폰트 패밀리 (Noto Sans KR)
Theme.FONT = Font.new("rbxasset://fonts/families/NotoSansCJKFallback.json") -- NotoSansKR.json 은 Roblox 에 없음(2026-12-17 확인)
Theme.FONT_BOLD = Font.fromEnum(Enum.Font.GothamBold) -- 굵은 강조용(한글은 시스템 폴백)

-- 다크 배경 팔레트
Theme.BG = Color3.fromRGB(18, 20, 26)
Theme.BG_RAISED = Color3.fromRGB(26, 29, 37)
Theme.BG_GLASS = Color3.fromRGB(24, 27, 35)
Theme.BG_TRANSPARENT = 0.18 -- 글래스 카드 배경 투명도
Theme.BG_STROKE = Color3.fromRGB(255, 255, 255)

Theme.STROKE_OPACITY = 0.10
Theme.DIVIDER = Color3.fromRGB(46, 50, 60)

-- 텍스트
Theme.TEXT = Color3.fromRGB(238, 240, 244)
Theme.TEXT_DIM = Color3.fromRGB(160, 166, 178)
Theme.TEXT_FAINT = Color3.fromRGB(110, 116, 128)

-- 액센트(원화 지갑·구매 버튼 등 한국형 포인트)
Theme.ACCENT = Color3.fromRGB(64, 132, 251) -- 로블록스 블루 계열
Theme.ACCENT_PRESS = Color3.fromRGB(48, 108, 214)
Theme.MONEY = Color3.fromRGB(90, 200, 140) -- 원화 강조 그린
Theme.DANGER = Color3.fromRGB(232, 84, 84)
Theme.WARNING = Color3.fromRGB(232, 178, 64)

-- 타이포 그래피
Theme.SIZE_TITLE = 22
Theme.SIZE_SECTION = 17
Theme.SIZE_BODY = 15
Theme.SIZE_SMALL = 13
Theme.SIZE_SMALLER = 12

-- 여백·코너
Theme.PAD = 14
Theme.PAD_SMALL = 10
Theme.CORNER = 12
Theme.CORNER_SMALL = 8

-- 터치 타깃 최소 크기(모바일 가이드 44px 이상)
Theme.TOUCH_MIN = 44

-- 원화 금액 포맷: 12345 → "₩12,345"
function Theme.won(n: number): string
	local sign = if n < 0 then "-" else ""
	local v = math.abs(math.floor(n))
	local s = tostring(v)
	local out = ""
	while #s > 3 do
		out = "," .. string.sub(s, -3) .. out
		s = string.sub(s, 1, -4)
	end
	return sign .. "₩" .. s .. out
end

-- 공통 글래스 카드(배경 + 스트로크 + 코너). 부모에 붙여 크기만 정해 주면 된다.
function Theme.glassCard(parent: Instance): (Frame, UICorner)
	local card = Instance.new("Frame")
	card.Name = "GlassCard"
	card.BackgroundColor3 = Theme.BG_GLASS
	card.BackgroundTransparency = Theme.BG_TRANSPARENT
	card.BorderSizePixel = 0
	card.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.CORNER)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.BG_STROKE
	stroke.Transparency = Theme.STROKE_OPACITY
	stroke.Thickness = 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card

	return card, corner
end

-- 표준 라벨
function Theme.label(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.FontFace = Theme.FONT
	l.TextSize = size
	l.TextColor3 = color or Theme.TEXT
	l.Text = text
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Parent = parent
	return l
end

-- 표준 버튼(터치 타깃 44px 보장)
function Theme.button(parent: Instance, text: string, accent: boolean?): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Button"
	b.Size = UDim2.fromOffset(Theme.TOUCH_MIN, Theme.TOUCH_MIN)
	b.BackgroundColor3 = if accent then Theme.ACCENT else Theme.BG_RAISED
	b.AutoButtonColor = true
	b.FontFace = Theme.FONT
	b.TextSize = Theme.SIZE_BODY
	b.TextColor3 = if accent then Color3.fromRGB(255, 255, 255) else Theme.TEXT
	b.Text = text
	b.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Theme.CORNER_SMALL)
	corner.Parent = b

	if not accent then
		local stroke = Instance.new("UIStroke")
		stroke.Color = Theme.BG_STROKE
		stroke.Transparency = Theme.STROKE_OPACITY
		stroke.Thickness = 1
		stroke.Parent = b
	end

	return b
end

return Theme
