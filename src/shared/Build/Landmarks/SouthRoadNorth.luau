--!strict
-- 강남1길 남단 동측 구간(화성드림파크 정문 동쪽) 상가 6동: 109·113·115·119·123·124번지.
-- 근거: 네이버 거리뷰 (ZryAbn557s·naydO3b8jS·S5gLlzSrsX·7K3QRcFGmr·oUcolWI8Dm·
-- fVlVVFkkW0·fFKFaJRXhP·MmpngJNHMm) 및 Studio PAIRS 대조 감사.
-- 전화번호·인물·차량번호·URL·정치현수막·상표 도안은 옮기지 않는다.
-- granite_panel 은 PBR 줄눈을 사용하므로 수동 줄눈을 그리지 않으며, 반복 부재는 Dress.weld 로 합친다.

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local CONCRETE = Enum.Material.Concrete
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"
local PLINTH_COL = rgb(70, 70, 74)
local SILL_COL = rgb(146, 144, 140)
local STAIN_COL = rgb(88, 86, 84)
local NIGHT_SIGN_TAG = "NightSign"

local SouthRoadNorth = {}

-- Dress.open 이 남기는 키트 간판·어닝·옥탑 등을 정리(실내·출입문은 보존)
local EXTRA_STRIP = {
	"^ShopSign",
	"^SubShopSign",
	"^VerticalSign",
	"^Awning",
	"^Stairhouse",
	"^BuildingNameplate",
	"^RoofSignPole",
	"^CurtainWallGlass",
	"^FacadeCanopy",
}

local function stripExtra(model: Model)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" or not d:IsA("BasePart") then
			continue
		end
		for _, pat in EXTRA_STRIP do
			if string.find(d.Name, pat) then
				d:Destroy()
				break
			end
		end
	end
end

-- 투명 유리창 뒤 키트 전면 기둥/상인방 제거
local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

-- doorAt 으로 옮긴 출입문 통로(문 중심 ±1.35m, 안쪽 4.2m) 안의 기존 가구·좌석 정리
local KEEP_INTERIOR = {
	"^ShopFloor$",
	"^ShopCeiling$",
	"^ShopLining",
	"^CeilingLight",
	"^Shell",
	"^Entrance",
	"^StorefrontCollider",
}

local function clearDoorAisle(model: Model, face: Dress.Face, doorU: number)
	for _, d in model:GetDescendants() do
		if d:IsDescendantOf(face.parent) or not d:IsA("BasePart") then
			continue
		end
		local parent = d.Parent
		if parent and parent.Name == "DetailProps" then
			continue
		end
		local keep = false
		for _, pat in KEEP_INTERIOR do
			if string.find(d.Name, pat) then
				keep = true
				break
			end
		end
		if keep then
			continue
		end
		local rel = face.cf:ToObjectSpace(d.CFrame)
		local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
		local hy = (math.abs(rx.Y) * sx + math.abs(ry.Y) * sy + math.abs(rz.Y) * sz) / SPM
		local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
		local pos = rel.Position / SPM
		if
			pos.X + hx > doorU - 1.35
			and pos.X - hx < doorU + 1.35
			and pos.Z + hz > -4.2
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- Shophouse 실내(최대 12×12m)가 차지하는 b.front 기준 u 구간 [r0, r1] 을 ShopFloor 로 판별한다.
local function roomSpanU(b: Dress.Building): (number, number)
	local h = b.W / 2
	if b.W <= 12.05 then
		return -h, h
	end
	local sf = b.model:FindFirstChild("ShopFloor")
	if sf and sf:IsA("BasePart") then
		local relX = b.front.cf:PointToObjectSpace(sf.Position).X / SPM
		if relX > 0.05 then
			return h - 12.0, h
		end
	end
	return -h, -h + 12.0
end

-- Shophouse 실내 최대 크기(12×12m)를 넘는 건물에서 실내 바깥쪽만 1층 벽 덩어리로 보완
local function sealRoomFillers(
	b: Dress.Building,
	floorH: number,
	look: Dress.Look
): (number, number)
	local h = b.W / 2
	local r0, r1 = roomSpanU(b)
	if r0 > -h + 0.05 then
		Dress.mass(b.front, "FillerE", -h, r0, 0, floorH, 0, b.D, look)
	end
	if r1 < h - 0.05 then
		Dress.mass(b.front, "FillerE", r1, h, 0, floorH, 0, b.D, look)
	end
	if b.D > 12.05 then
		Dress.mass(b.front, "FillerB", r0, r1, 0, floorH, 12.0, b.D, look)
	end
	return r0, r1
end

-- 출입문(door ± 0.95m) 바깥쪽 투명 충돌벽 보완
local function addFrontColliders(
	f: Dress.Face,
	u0: number,
	u1: number,
	door: number,
	top: number,
	look: Dress.Look
)
	for _, seg in { { u0, door - 0.95 }, { door + 0.95, u1 } } do
		if seg[2] - seg[1] > 0.15 then
			local c = Dress.box(
				f,
				"FrontCollider",
				(seg[1] + seg[2]) / 2,
				top / 2,
				0.04,
				seg[2] - seg[1],
				top,
				0.14,
				look,
				true
			)
			c.Transparency = 1
			c.CastShadow = false
			c.CanQuery = false
		end
	end
end

-- 지정한 월드 수평 방향(dirXZ)에 가장 가까운 바깥 법선을 가진 면을 돌려준다.
local function faceToward(b: Dress.Building, dirXZ: Vector3): Dress.Face
	local target = Vector3.new(dirXZ.X, 0, dirXZ.Z).Unit
	local ring = { b.front, b.right, b.back, b.left }
	local best = ring[1]
	local bestDot = -2
	for _, f in ring do
		local n = f.cf.ZVector
		local dot = n.X * target.X + n.Z * target.Z
		if dot > bestDot then
			bestDot = dot
			best = f
		end
	end
	return best
end

-- 1층 기단부 어두운 화강석 띠(그늘 실측 톤 rgb(70,70,74))
local function plinth(f: Dress.Face, u0: number, u1: number, h: number, wOff: number?, col: Color3?)
	if u1 - u0 < 0.2 then
		return
	end
	local plLook: Dress.Look = { color = col or PLINTH_COL, family = "granite_panel" }
	Dress.box(f, "BasePlinth", (u0 + u1) / 2, h / 2, wOff or 0.145, u1 - u0, h, 0.04, plLook)
end

-- 1층 유리 전면(멀리언·선택적 가로살 포함; reflect 로 glassTone 자동 보정되므로 실물 톤 전달)
local function glazing(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	solid: boolean?,
	rows: number?
)
	if u1 - u0 < 0.15 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, 0.14, w, h, 0.03, { color = tint, reflect = 0.18 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.42)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, 0.17, 0.055, h, 0.065, fl)
	end
	for _, v in { v0 + 0.03, v1 - 0.03 } do
		Dress.box(f, "ShopMullion", mid, v, 0.17, w, 0.055, 0.065, fl)
	end
	if rows and rows > 1 then
		for r = 1, rows - 1 do
			Dress.box(f, "ShopMullion", mid, v0 + h * r / rows, 0.17, w, 0.045, 0.06, fl)
		end
	end
end

-- 간판 상부 조명 암(간판 위 얇은 흑색 브래킷 + 헤드)
local function signLampRow(f: Dress.Face, u: number, vTop: number, su: number, count: number)
	local armLook: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local headLook: Dress.Look = { color = rgb(236, 230, 212), material = METAL }
	local n = math.max(2, count)
	for i = 1, n do
		local lu = u - su * 0.42 + su * 0.84 * (i - 1) / (n - 1)
		Dress.box(f, "SignLampArm", lu, vTop + 0.08, 0.34, 0.035, 0.035, 0.44, armLook)
		Dress.box(f, "SignLampHead", lu, vTop + 0.04, 0.56, 0.11, 0.07, 0.09, headLook)
	end
end

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이) + 순수 ASCII 영문만 BuilderSans ExtraBold(한글 CJK 글꼴 보존!)
-- 양면 돌출 간판(Dress.blade / roundBlade)의 Left/Right SurfaceGui 도 모두 보정한다.
local function fitSignCanvas(signPart: Instance?, canvasH: number, opts: { noRichText: boolean? }?)
	if not signPart then
		return
	end
	local hPx = math.clamp(math.floor(canvasH + 0.5), 92, 320)
	for _, sg in signPart:GetDescendants() do
		if not sg:IsA("SurfaceGui") then
			continue
		end
		local host = sg.Parent
		if host and host:IsA("BasePart") then
			local oldH = sg.CanvasSize.Y
			local faceW = if sg.Face == Enum.NormalId.Left
					or sg.Face == Enum.NormalId.Right
				then host.Size.Z
				else host.Size.X
			local aspect = math.max(0.4, faceW / math.max(0.05, host.Size.Y))
			local wPx = math.clamp(math.floor(hPx * aspect + 0.5), 92, 2048)
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(wPx, hPx)
			local ratio = hPx / math.max(oldH, 1)
			for _, desc in sg:GetDescendants() do
				if desc:IsA("UIStroke") then
					desc.Thickness = math.max(1, desc.Thickness * ratio)
				end
			end
		end
		for _, desc in sg:GetDescendants() do
			if desc:IsA("TextLabel") then
				if opts and opts.noRichText then
					desc.RichText = false
				end
				desc.TextScaled = true
				local plain = string.gsub(desc.Text, "<[^>]+>", "")
				if #plain > 0 and not string.find(plain, "[\128-\255]") then
					desc.FontFace =
						Font.new(FONT_LATIN_BOLD, Enum.FontWeight.ExtraBold, Enum.FontStyle.Normal)
				end
			end
		end
	end
end

-- 돌출 케이스 + 선명한 간판(케이스 전면보다 확실히 앞으로 띄워 가려짐/z-fighting 방지)
local function framedSign(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	wCase: number,
	su: number,
	sv: number,
	depth: number,
	caseCol: Color3,
	boardCol: Color3?,
	labels: { Dress.Label },
	opts: { lit: boolean?, lamps: number?, metalCase: boolean? }?
): Part
	local caseLook: Dress.Look = {
		color = caseCol,
		material = if opts and opts.metalCase then METAL else Enum.Material.SmoothPlastic,
	}
	Dress.box(f, name, u, v, wCase, su + 0.1, sv + 0.08, depth, caseLook)
	local front = wCase + depth * 0.5
	local signW = if boardCol then front + 0.055 else front + 0.025
	local signPart = Dress.sign(
		f,
		u,
		v,
		signW,
		su,
		sv,
		boardCol,
		labels,
		if opts and opts.lit ~= nil then { lit = opts.lit } else nil
	)
	if opts and opts.lamps and opts.lamps > 0 then
		signLampRow(f, u, v + sv * 0.5 + 0.04, su, opts.lamps)
	end
	return signPart
end

-- 원형 돌출 간판(양면 SurfaceGui, 실제 119 휴 헤어·124 봄여름 원형 간판)
local function roundBlade(
	f: Dress.Face,
	u: number,
	v: number,
	dia: number,
	boardCol: Color3,
	labels: { Dress.Label }
): Part
	local disc = Dress.box(f, "RoundBlade", u, v, 0.18 + dia * 0.5, 0.12, dia, dia, {
		color = boardCol,
		material = METAL,
	})
	disc.Shape = Enum.PartType.Cylinder
	disc:SetAttribute("NightBoard", true)
	CollectionService:AddTag(disc, NIGHT_SIGN_TAG)

	local k = math.min(480, 960 / math.max(dia, 0.4))
	for _, side in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local g = Instance.new("SurfaceGui")
		g.Name = "Sign"
		g.Face = side
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(math.floor(dia * k), math.floor(dia * k))
		g.LightInfluence = 0.75
		g.MaxDistance = 420
		g.ZOffset = 0.05
		local root = Instance.new("Frame")
		root.Name = "NightBoard"
		root.BorderSizePixel = 0
		root.BackgroundColor3 = boardCol
		root.BackgroundTransparency = 1
		root.Size = UDim2.fromScale(1, 1)
		root.Parent = g
		for _, l in labels do
			local t = Instance.new("TextLabel")
			t.Name = "Text"
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromScale(l.x or 0.5, l.y or 0.5)
			t.Size = UDim2.fromScale(l.sx or 0.78, l.sy or 0.62)
			t.RichText = true
			t.Text = l.text
			t.TextScaled = true
			t.TextColor3 = l.color
			t.FontFace =
				Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
			local s = Instance.new("UIStroke")
			s.Color = l.stroke or l.color
			s.Thickness = math.min(l.thick or 0.02, 0.025) * k
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
			t.Parent = root
		end
		g.Parent = disc
	end
	local steel: Dress.Look = { color = rgb(58, 60, 64), material = METAL }
	for _, dv in { -dia * 0.28, dia * 0.28 } do
		Dress.box(f, "BladeArm", u, v + dv, 0.145, 0.045, 0.045, 0.29, steel)
	end
	return disc
end

-- 상층 창문(이중창 내틀·화강석 창대·상인방·선택적 빗물 얼룩 포함)
local function upperWindow(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3,
		glass: Color3,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Color3?,
		withStain: boolean?,
	}
)
	local w = opts.w or 0
	local cols = opts.cols or 2
	Dress.window(f, u, v, su, sv, {
		frame = opts.frame,
		glass = opts.glass,
		cols = cols,
		rows = opts.rows,
		w = w,
		sill = opts.sill or SILL_COL,
	})
	-- 이중 미닫이 내측 새시 보조선 + 상인방
	local innerLook: Dress.Look = { color = opts.frame:Lerp(WHITE, 0.18), material = METAL }
	if cols >= 2 and su >= 1.3 then
		Dress.box(f, "InnerSash", u + su * 0.02, v, w + 0.095, 0.032, sv - 0.08, 0.025, innerLook)
	end
	Dress.box(
		f,
		"Lintel",
		u,
		v + sv * 0.5 + 0.085,
		w + 0.065,
		su + 0.22,
		0.055,
		0.1,
		{ color = opts.sill or SILL_COL, family = "granite_panel" }
	)
	if opts.withStain then
		local stain = Dress.box(
			f,
			"SillStain",
			u,
			v - sv * 0.5 - 0.34,
			w + 0.012,
			su + 0.12,
			0.38,
			0.01,
			{ color = STAIN_COL }
		)
		stain.Transparency = 0.68
		stain.CastShadow = false
	end
end

-- 용접 철제 창문 안전난간(1파트; 상가 빨래 생성 방지를 위해 반드시 JulietRail 명명)
local function windowGuardRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3?,
	wOff: number?
)
	local iron: Dress.Look = { color = color or rgb(38, 40, 44), material = METAL }
	local z = wOff or 0.16
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, pw: number, su: number, sv: number, sw: number)
		table.insert(pieces, Dress.box(f, "RailPiece", pu, pv, pw, su, sv, sw, iron))
	end
	add(u, v0 + 0.04, z, width, 0.045, 0.04)
	add(u, v0 + h - 0.03, z, width, 0.05, 0.045)
	add(u, v0 + h * 0.5, z, width, 0.03, 0.035)
	local posts = math.max(5, math.floor(width / 0.24))
	for i = 0, posts do
		add(u - width / 2 + width * i / posts, v0 + h / 2, z, 0.026, h, 0.032)
	end
	-- 벽면 고정 브래킷
	for _, s in { -1, 1 } do
		add(u + s * width / 2, v0 + h - 0.04, z * 0.5, 0.035, 0.04, z)
		add(u + s * width / 2, v0 + 0.06, z * 0.5, 0.035, 0.04, z)
	end
	local rail = Dress.weld(pieces, "JulietRail", iron)
	rail.Parent = f.parent
end

-- 통과형 상가 출입문 주변 장식(door ± 0.95m 통로 100% 개방 유지)
local function doorPortal(
	f: Dress.Face,
	u: number,
	vBase: number,
	doorH: number,
	frameCol: Color3,
	matCol: Color3?
)
	local fr: Dress.Look = { color = frameCol, material = METAL }
	for _, du in { -0.98, 0.98 } do
		Dress.box(
			f,
			"DoorJamb",
			u + du,
			vBase + (doorH - vBase) / 2,
			0.18,
			0.09,
			doorH - vBase,
			0.1,
			fr
		)
	end
	Dress.box(f, "DoorHead", u, doorH + 0.05, 0.18, 2.05, 0.12, 0.1, fr)
	Dress.box(
		f,
		"Threshold",
		u,
		vBase + 0.012,
		0.18,
		1.86,
		0.024,
		0.22,
		{ color = rgb(134, 134, 136), material = METAL }
	)
	if matCol then
		Dress.box(f, "EntryMat", u, vBase + 0.022, 0.42, 1.15, 0.018, 0.58, {
			color = matCol,
			material = Enum.Material.Fabric,
		})
	end
end

-- 비통과 계단실·주거 현관 유리문(문틀·트랜섬·손잡이·계단·매트 포함)
local function recessedDoor(
	f: Dress.Face,
	name: string,
	u: number,
	vBase: number,
	su: number,
	sv: number,
	frameCol: Color3,
	glassCol: Color3,
	wWall: number?
)
	local w0 = wWall or 0.14
	local fr: Dress.Look = { color = frameCol, material = METAL }
	local st: Dress.Look = { color = rgb(146, 146, 148), material = CONCRETE }
	Dress.box(f, name .. "Back", u, vBase + sv / 2, w0 + 0.015, su, sv, 0.02, {
		color = rgb(24, 28, 32),
	})
	Dress.box(f, name .. "Glass", u, vBase + sv / 2, w0 + 0.032, su - 0.12, sv - 0.12, 0.025, {
		color = glassCol,
		reflect = 0.2,
	})
	for _, du in { -su / 2 + 0.035, su / 2 - 0.035 } do
		Dress.box(f, name .. "Jamb", u + du, vBase + sv / 2, w0 + 0.05, 0.07, sv, 0.06, fr)
	end
	Dress.box(f, name .. "Head", u, vBase + sv - 0.04, w0 + 0.05, su, 0.08, 0.06, fr)
	Dress.box(f, name .. "Transom", u, vBase + sv - 0.46, w0 + 0.05, su - 0.08, 0.05, 0.055, fr)
	if su >= 1.35 then
		Dress.box(
			f,
			name .. "MidBar",
			u,
			vBase + (sv - 0.46) / 2,
			w0 + 0.05,
			0.055,
			sv - 0.46,
			0.055,
			fr
		)
	end
	-- 스테인리스 손잡이 + 발판
	Dress.box(
		f,
		name .. "Handle",
		u + su * 0.14,
		vBase + 1.06,
		w0 + 0.085,
		0.035,
		0.48,
		0.05,
		{ color = rgb(206, 210, 214), material = METAL }
	)
	Dress.box(f, name .. "Step", u, vBase + 0.04, w0 + 0.14, su + 0.14, 0.08, 0.26, st, true)
end

-- 에어컨 실외기(벽면 브래킷 + 팬 그릴 + 보온 배관)
local function acUnit(f: Dress.Face, u: number, v: number, wBase: number, wallMount: boolean?)
	local bodyLook: Dress.Look = { color = rgb(214, 214, 210), material = METAL }
	local grillLook: Dress.Look = { color = rgb(52, 54, 58), material = METAL }
	local z = wBase + 0.18
	Dress.box(f, "ACUnit", u, v, z, 0.78, 0.56, 0.32, bodyLook, not wallMount)
	local fan = Dress.box(f, "ACFan", u - 0.14, v, z + 0.165, 0.02, 0.42, 0.42, grillLook)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame = f.cf
		* CFrame.new(Vector3.new(u - 0.14, v, z + 0.165) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	if wallMount then
		local brk: Dress.Look = { color = rgb(62, 64, 68), material = METAL }
		for _, du in { -0.26, 0.26 } do
			Dress.box(f, "ACBracket", u + du, v - 0.31, wBase + 0.18, 0.04, 0.04, 0.36, brk)
			Dress.box(f, "ACBracketV", u + du, v - 0.44, wBase + 0.025, 0.04, 0.28, 0.04, brk)
		end
		Dress.box(
			f,
			"ACPipe",
			u + 0.42,
			v + 0.42,
			wBase + 0.045,
			0.055,
			1.15,
			0.055,
			{ color = rgb(196, 194, 188) }
		)
	end
end

-- 세로 빗물 배수관(원통 파이프 + 고정 밴드)
local function downpipe(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	wOff: number,
	col: Color3?
)
	local pipeCol = col or rgb(62, 64, 68)
	local look: Dress.Look = { color = pipeCol, material = METAL }
	local h = v1 - v0
	local p = Dress.box(f, "DrainPipe", u, (v0 + v1) / 2, wOff, h, 0.095, 0.095, look)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = f.cf
		* CFrame.new(Vector3.new(u, (v0 + v1) / 2, wOff) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	for _, frac in { 0.2, 0.55, 0.85 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, wOff - 0.02, 0.13, 0.04, 0.08, look)
	end
end

-- 옥상 계단실 옥탑 + 스테인리스 물탱크(평지붕 건물용)
local function roofGear(b: Dress.Building, top: number, wallLook: Dress.Look, stairU: number?)
	local F = b.front
	local su = stairU or (-b.W * 0.28)
	local sh = 2.45
	Dress.mass(F, "RoofStair", su - 1.5, su + 1.5, top, top + sh, b.D * 0.52, b.D * 0.84, wallLook)
	Dress.box(
		F,
		"RoofStairCap",
		su,
		top + sh + 0.05,
		-b.D * 0.68,
		3.16,
		0.1,
		b.D * 0.34 + 0.16,
		{ color = rgb(72, 74, 78), material = METAL }
	)
	Dress.box(
		F,
		"RoofStairDoor",
		su,
		top + 1.05,
		-b.D * 0.515,
		0.95,
		2.05,
		0.05,
		{ color = rgb(74, 78, 84), material = METAL }
	)
	-- 스테인리스 원통 물탱크
	local tu = if su < 0 then b.W * 0.22 else -b.W * 0.22
	local td = -b.D * 0.66
	local steel: Dress.Look = { color = rgb(186, 190, 194), material = METAL, reflect = 0.18 }
	local tank = Dress.box(F, "WaterTank", tu, top + 1.25, td, 1.55, 1.32, 1.32, steel, true)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame = F.cf
		* CFrame.new(Vector3.new(tu, top + 1.25, td) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(
		F,
		"TankStand",
		tu,
		top + 0.24,
		td,
		1.12,
		0.48,
		1.12,
		{ color = rgb(78, 80, 84), material = METAL }
	)
end

-- 측면 일괄 마감(모서리 전용 면·거리 비노출 후면은 skip 으로 건너뛰어 이중·비가시 장식 방지)
local function dressSideWalls(
	b: Dress.Building,
	vFloors: { number },
	frameCol: Color3,
	glassCol: Color3,
	wOff: number?,
	skip1: Dress.Face?,
	skip2: Dress.Face?,
	skip3: Dress.Face?
)
	local z = wOff or 0
	for _, f in { b.left, b.right, b.back } do
		if f == skip1 or f == skip2 or f == skip3 then
			continue
		end
		local span = math.max(1.8, f.width * 0.26)
		for _, v in vFloors do
			upperWindow(f, -span, v, 1.55, 1.22, {
				frame = frameCol,
				glass = glassCol,
				cols = 2,
				w = z,
			})
			upperWindow(f, span, v, 1.55, 1.22, {
				frame = frameCol,
				glass = glassCol,
				cols = 2,
				w = z,
			})
		end
	end
end

-- 면 좌표(u, vBase, w)에 실제 PBR 관목 메시 배치(구형·단색 블록 0건)
local function placeFaceShrub(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	sizeM: Vector3,
	kind: MeshTemplates.ShrubKind,
	color: Color3,
	name: string
)
	local cf = f.cf * CFrame.new(Vector3.new(u, vBase, w) * SPM)
	local lv = cf.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = cf.Position / SPM,
		sizeM = sizeM,
		yawRad = math.atan2(-lv.X, -lv.Z),
		kind = kind,
		color = color,
		role = "LandmarkShrub",
		name = name,
		canCollide = false,
		castShadow = math.min(sizeM.X, sizeM.Y) > 0.35,
	})
end

-- =============================================================================
-- 109 Greco 그레꼬 · 강주희피아노: 그늘 중간 회색 화강석 3층, 좌측 녹색 계단실 통유리,
-- 1층 핫핑크 Greco 돌출 간판 + 중앙 2단 계단이 열린 목재 전면 데크(door=0.4 개방),
-- 2층 좌측 노출 창문 + 우측 핫핑크 '강주희피아노' 현수막·건반 띠.
-- 근거: ZryAbn557sxabN9TGTsprA(353°) · naydO3b8jSEB0iNye3TqVQ(353°)
-- =============================================================================
SouthRoadNorth["강남1길 109"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 0.4, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.5
	local stone: Dress.Look = { color = rgb(184, 182, 178), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local pink = rgb(224, 56, 118)
	local greenFrame = rgb(88, 114, 106)
	local greenGlass = rgb(104, 152, 140)
	local stairGlass = rgb(194, 222, 212)
	local door = b.doorU or 0.4
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	-- 상층 본체(granite_panel PBR 줄눈 사용 → 수동 줄눈 0건)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "FloorBelt", 0, 6.82, 0.025, b.W + 0.06, 0.14, 0.06, {
		color = rgb(162, 160, 156),
		family = "granite_panel",
	})

	-- 1층 외벽 + 기단 띠: Greco 유리·출입문(door=0.4) 개구부
	local g0, g1 = -2.95, 4.15
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = g0, u1 = door - 0.95, v0 = 0.24, v1 = 2.52 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
		{ u0 = door + 0.95, u1 = g1, v0 = 0.24, v1 = 2.52 },
	})
	addFrontColliders(F, -h, math.min(-h + 12.0, h), door, 2.55, stone)
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		plinth(f, -f.width / 2, f.width / 2, 0.42, 0.125)
	end
	plinth(F, g1 + 0.05, h, 0.42, 0.145)

	-- 왼쪽(서) 계단실 녹백 유리 커튼월(AUDIT.md Part 3: green-white glass, 용접 멀리언) + 1층 현관 유리문 + 주소판 109
	local su, sw = (-h - 3.35) / 2, -3.35 - -h - 0.22
	recessedDoor(F, "LobbyDoor", su, 0.04, sw, 2.56, greenFrame, stairGlass, 0.14)
	fitSignCanvas(
		Dress.sign(F, su + 0.44, 1.48, 0.22, 0.64, 1.18, pink, {
			{
				text = "강주희\n피아노",
				color = WHITE,
				sy = 0.72,
				stroke = rgb(124, 24, 62),
				thick = 0.025,
			},
		}, { lit = false }),
		112
	)
	-- reflect=0.04 로 glassTone 암화를 피해 실측 밝은 녹백 유리 톤 유지 + 흰 계단참 띠(1파트 용접)
	Dress.box(F, "StairCurtain", su, 6.76, 0.055, sw, 6.68, 0.05, {
		color = stairGlass,
		reflect = 0.04,
	})
	local stairSlabLook: Dress.Look = { color = rgb(232, 238, 234) }
	local stairSlabs: { BasePart } = {}
	for _, lv in { 4.25, 5.45, 7.55, 8.75 } do
		table.insert(
			stairSlabs,
			Dress.box(F, "StairSlab", su, lv, 0.084, sw - 0.1, 0.34, 0.015, stairSlabLook)
		)
	end
	local stairSlabsU = Dress.weld(stairSlabs, "StairSlabs", stairSlabLook)
	stairSlabsU.CanCollide = false
	stairSlabsU.Parent = F.parent
	local mullionLook: Dress.Look = { color = greenFrame, material = METAL }
	local stPieces: { BasePart } = {}
	for i = 0, 3 do
		table.insert(
			stPieces,
			Dress.box(
				F,
				"StairMull",
				su - sw / 2 + sw * i / 3,
				6.76,
				0.095,
				0.055,
				6.72,
				0.06,
				mullionLook
			)
		)
	end
	for k = 0, 6 do
		table.insert(
			stPieces,
			Dress.box(F, "StairMull", su, 3.46 + k * 1.1, 0.095, sw, 0.05, 0.06, mullionLook)
		)
	end
	local stGrid = Dress.weld(stPieces, "StairMullions", mullionLook)
	stGrid.Parent = F.parent
	Dress.plate(F, -3.14, "109")

	-- 1층 중앙 Greco 유리 전면 + 개방형 출입 포털 + 좌우 자주색 포스터(인물·전화번호 제외)
	glazing(F, g0, door - 0.95, 0.24, 2.52, 2, INK, rgb(94, 78, 72), false)
	glazing(F, door + 0.95, g1, 0.24, 2.52, 2, INK, rgb(94, 78, 72), false)
	doorPortal(F, door, 0.26, 2.52, INK, nil)
	fitSignCanvas(
		Dress.sign(F, g0 + 0.85, 1.44, 0.24, 1.05, 1.28, rgb(146, 26, 56), {
			{
				text = "그레꼬\nResHOF",
				color = WHITE,
				sy = 0.66,
				stroke = rgb(58, 12, 26),
				thick = 0.025,
			},
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, g1 - 0.88, 1.44, 0.24, 1.08, 1.28, rgb(146, 26, 56), {
			{
				text = "그레꼬\n생맥주",
				color = WHITE,
				sy = 0.66,
				stroke = rgb(58, 12, 26),
				thick = 0.025,
			},
		}, { lit = false }),
		112
	)

	-- 어두운 상부 처마 띠('Fusion Family ResHOF') + 핫핑크 돌출 사각 간판('Greco 그레꼬', Part 3 76%!) + 조명 암
	local gm, gw = (g0 + g1) / 2, g1 - g0
	fitSignCanvas(
		framedSign(F, "GrecoFascia", gm, 2.74, 0.22, gw + 0.16, 0.42, 0.22, rgb(36, 38, 42), nil, {
			{
				text = "<i>Fusion Family ResHOF</i>",
				color = WHITE,
				sx = 0.88,
				sy = 0.72,
				thick = 0.022,
			},
		}, { metalCase = true }),
		96
	)
	fitSignCanvas(
		framedSign(F, "GrecoCase", gm, 3.68, 0.24, gw - 0.96, 1.28, 0.22, rgb(176, 40, 88), pink, {
			{
				text = "<i><b>Greco</b></i>",
				color = WHITE,
				x = 0.44,
				y = 0.46,
				sx = 0.72,
				sy = 0.76,
				stroke = rgb(44, 18, 28),
				thick = 0.032,
			},
			{
				text = "그레꼬",
				color = WHITE,
				x = 0.84,
				y = 0.74,
				sx = 0.24,
				sy = 0.34,
				stroke = rgb(44, 18, 28),
				thick = 0.022,
			},
		}, { lamps = 4 }),
		132
	)

	-- 낮은 자연 목재 데크·울타리(AUDIT.md Part 3: low timber fence, w <= 0.88m, door ± 1.05 개방)
	local deckLook: Dress.Look = { color = rgb(152, 112, 76), material = WOOD }
	local postLook: Dress.Look = { color = rgb(134, 96, 62), material = WOOD }
	local stepLook: Dress.Look = { color = rgb(138, 134, 128), material = CONCRETE }
	Dress.box(F, "WoodDeck", gm, 0.13, 0.45, gw + 0.22, 0.26, 0.86, deckLook, true)
	-- 중앙 2단 계단(앞마당→데크 상단 0.26m 자연 연결, ShopApron -7.70 비침범)
	Dress.box(F, "DeckStepLow", door, 0.07, 0.99, 1.95, 0.14, 0.24, stepLook, true)
	Dress.box(F, "WelcomeMat", door, 0.272, 0.58, 1.28, 0.018, 0.52, {
		color = rgb(44, 128, 66),
		material = Enum.Material.Fabric,
	})
	local railParts: { BasePart } = {}
	local function rseg(u0: number, u1: number)
		local len = u1 - u0
		if len < 0.2 then
			return
		end
		local mid = (u0 + u1) / 2
		table.insert(
			railParts,
			Dress.box(F, "DeckRail", mid, 0.92, 0.84, len, 0.065, 0.085, deckLook)
		)
		table.insert(
			railParts,
			Dress.box(F, "DeckRail", mid, 0.44, 0.84, len, 0.055, 0.065, deckLook)
		)
		local n = math.max(2, math.floor(len / 0.28))
		for i = 0, n do
			local pu = u0 + len * i / n
			local isEnd = i == 0 or i == n
			table.insert(
				railParts,
				Dress.box(
					F,
					"DeckSlat",
					pu,
					0.62,
					0.84,
					if isEnd then 0.085 else 0.052,
					if isEnd then 0.74 else 0.66,
					if isEnd then 0.085 else 0.052,
					if isEnd then postLook else deckLook
				)
			)
		end
	end
	rseg(g0 - 0.08, door - 1.05)
	rseg(door + 1.05, g1 + 0.08)
	for _, endU in { g0 - 0.08, g1 + 0.08 } do
		table.insert(
			railParts,
			Dress.box(F, "DeckSide", endU, 0.92, 0.45, 0.075, 0.065, 0.82, deckLook)
		)
		table.insert(
			railParts,
			Dress.box(F, "DeckSide", endU, 0.62, 0.45, 0.06, 0.68, 0.06, deckLook)
		)
	end
	local deckRail = Dress.weld(railParts, "WoodDeckRail", deckLook)
	deckRail.CanCollide = true
	deckRail.Parent = F.parent

	-- 1층 맨 오른쪽 어두운 서비스 통로·계량기
	local pMid, pW = (g1 + h) / 2, h - g1 - 0.22
	recessedDoor(F, "SidePassage", pMid, 0.04, pW, 2.52, rgb(48, 50, 56), rgb(52, 58, 62), 0.14)

	-- 2층: 좌측 노출 2칸 창문(현수막에 가리지 않음) + 우측 핫핑크 '강주희피아노' 현수막(Part 3 74%)·건반 띠
	upperWindow(F, -1.95, 5.2, 1.85, 1.48, { frame = greenFrame, glass = greenGlass, cols = 2 })
	upperWindow(F, 2.75, 5.1, 5.6, 1.4, { frame = greenFrame, glass = greenGlass, cols = 3 })
	local b0, b1 = -0.65, h - 0.16
	local bm, bw = (b0 + b1) / 2, b1 - b0
	fitSignCanvas(
		Dress.sign(F, bm, 6.24, 0.22, bw, 0.96, pink, {
			{
				text = "<b>강주희피아노</b>",
				color = WHITE,
				x = 0.36,
				y = 0.48,
				sx = 0.64,
				sy = 0.74,
				stroke = rgb(98, 20, 48),
				thick = 0.028,
			},
			{
				text = "입시반 · 성인반\n1:1 개인과외",
				color = WHITE,
				x = 0.82,
				y = 0.48,
				sx = 0.28,
				sy = 0.56,
				stroke = rgb(98, 20, 48),
				thick = 0.02,
			},
		}),
		124
	)
	Dress.box(F, "PianoWhiteBar", bm, 5.64, 0.23, bw, 0.2, 0.04, { color = WHITE })
	local keyParts: { BasePart } = {}
	local keyX = bm - bw / 2 + 0.18
	local keyIdx = 0
	while keyX < bm + bw / 2 - 0.16 do
		if keyIdx % 7 ~= 2 and keyIdx % 7 ~= 6 then
			table.insert(
				keyParts,
				Dress.box(F, "PianoKey", keyX, 5.69, 0.255, 0.072, 0.11, 0.02, dark)
			)
		end
		keyX += 0.16
		keyIdx += 1
	end
	if #keyParts >= 2 then
		local keys = Dress.weld(keyParts, "PianoKeys", dark)
		keys.Parent = F.parent
	end

	-- 3층 창문 + 실외기 + 배수관 + 옥상 파라펫·옥탑·물탱크
	upperWindow(F, -0.45, 8.48, 3.2, 1.52, { frame = greenFrame, glass = greenGlass, cols = 3 })
	upperWindow(F, 3.65, 8.48, 3.2, 1.52, { frame = greenFrame, glass = greenGlass, cols = 3 })
	acUnit(F, 5.42, 7.25, 0.02, true)
	downpipe(F, h - 0.16, 0.1, TOP - 0.1, 0.16, rgb(66, 68, 72))
	dressSideWalls(b, { 5.2, 8.48 }, greenFrame, greenGlass, 0, B)
	Dress.parapet(b, TOP, 0.48, stone, rgb(76, 78, 82))
	roofGear(b, TOP, stone, su)
end

-- =============================================================================
-- 113 강한영어 · 손주연헤어 · 정수학/MENSA KOREA: 그늘 따뜻한 베이지 석재(38° 사선 V홈) 3층,
-- 1층 좌측 열린 목재 데크·돌쌓기 벽('강한영어')·파란 출입 포털(door=-0.25 개방) +
-- 우측 '손주연헤어' 유리 전면·PBR 화분(w<=0.48m, 주차 차량 403 회피)·이발소 사인볼,
-- 2층 '정수학/MENSA KOREA' 창, 3층 좌측 JulietRail + 우측 세로 창 추가.
-- 근거: S5gLlzSrsXd7Q8slrsJs9g(353°) · ZryAbn557sxabN9TGTsprA(353°)
-- =============================================================================
SouthRoadNorth["강남1길 113"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -0.25, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	-- AUDIT.md Part 3: pale grey stone with thin dark diagonal joints (painted_concrete 로 사각 PBR 그리드 충돌 제거!)
	local stone: Dress.Look = { color = rgb(196, 190, 188), family = "painted_concrete" }
	local cream: Dress.Look = { color = rgb(212, 208, 204), family = "painted_concrete" }
	local rustic: Dress.Look = { color = rgb(212, 202, 182), material = CONCRETE }
	local blueDoorCol = rgb(44, 62, 86)
	local frame, glass = rgb(216, 214, 210), rgb(104, 128, 142)
	local door = b.doorU or -0.25
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	-- 상층 본체(연회색 석재) + 정면 특유의 양방향(±42°) 가느다란 진한 사선 줄눈(용접 1파트, PAIRS2/113 실측!)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	local grooveLook: Dress.Look = { color = rgb(68, 66, 68) }
	local grooves: { BasePart } = {}
	local uMin, uMax, vMin, vMax = -h + 0.12, h - 0.12, 3.56, TOP - 0.14
	for _, signDir in { 1, -1 } do
		local ang = math.rad(42) * signDir
		local dx, dy = math.sin(ang), math.cos(ang)
		for i = -5, 7 do
			local u0, v0 = i * 1.65, 6.9
			local t0, t1 = -1e6, 1e6
			local tu0, tu1 = (uMin - u0) / dx, (uMax - u0) / dx
			t0, t1 = math.max(t0, math.min(tu0, tu1)), math.min(t1, math.max(tu0, tu1))
			local tv0, tv1 = (vMin - v0) / dy, (vMax - v0) / dy
			t0, t1 = math.max(t0, math.min(tv0, tv1)), math.min(t1, math.max(tv0, tv1))
			if t1 - t0 > 0.35 then
				local tm = (t0 + t1) * 0.5
				local g = Dress.box(
					F,
					"DiagGroove",
					u0 + tm * dx,
					v0 + tm * dy,
					0.012,
					0.022,
					t1 - t0,
					0.014,
					grooveLook
				)
				g.CFrame *= CFrame.Angles(0, 0, -ang)
				table.insert(grooves, g)
			end
		end
	end
	if #grooves >= 2 then
		local diag = Dress.weld(grooves, "DiagonalGrooves", grooveLook)
		diag.Parent = F.parent
	end
	local bandParts: { BasePart } = {}
	for _, v in { 3.48, 6.9, TOP - 0.08 } do
		table.insert(bandParts, Dress.box(F, "Band", 0, v, 0.03, b.W + 0.08, 0.11, 0.08, cream))
	end
	local bandU = Dress.weld(bandParts, "FloorBands", cream)
	bandU.CanCollide = false
	bandU.Parent = F.parent

	-- 1층 외벽(좌 강한영어 파란 출입문 door=-0.25 + 우 손주연헤어 통유리)
	local s0, s1 = 1.25, h - 0.25
	Dress.wall(F, "Wall1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = s0, u1 = s1, v0 = 0.12, v1 = 2.52 },
	})
	addFrontColliders(F, -h, math.min(-h + 12.0, h), door, 2.55, stone)
	for _, f in { L, R, B } do
		Dress.wall(f, "Wall1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		plinth(f, -f.width / 2, f.width / 2, 0.4, 0.125)
	end

	-- 1층 연회색 석재 파시아 띠: 좌 '강영한 원장 직접 강의' + 우 출입구 위 3D 짙은 입체 '손주연헤어'(AUDIT.md Part 3!)
	Dress.box(F, "FasciaBand", 0, 3.04, 0.18, b.W + 0.16, 0.76, 0.24, cream)
	fitSignCanvas(
		Dress.sign(F, -2.75, 3.04, 0.36, 5.8, 0.66, rgb(232, 228, 222), {
			{
				text = "검증된 실력",
				color = rgb(82, 74, 38),
				x = 0.22,
				y = 0.24,
				sx = 0.36,
				sy = 0.28,
			},
			{
				text = "<b>강영한 원장 직접 강의</b>",
				color = rgb(44, 42, 28),
				y = 0.68,
				sx = 0.92,
				sy = 0.58,
				thick = 0.028,
			},
		}, { lit = false }),
		112
	)
	-- 3D 입체 짙은 글자 '손주연헤어'(뒤 그림자 바 + 전면 짙은 캘리 글자, Part 3 78%!)
	local salonMid, salonW = (s0 + s1) / 2, s1 - s0 - 0.16
	fitSignCanvas(
		Dress.sign(F, salonMid + 0.03, 3.02, 0.325, salonW, 0.66, nil, {
			{
				text = "<i><b>손주연헤어</b></i>",
				color = rgb(98, 96, 94),
				sx = 0.9,
				sy = 0.78,
				thick = 0.03,
			},
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, salonMid, 3.05, 0.365, salonW, 0.66, nil, {
			{
				text = "<i><b>손주연헤어</b></i>",
				color = rgb(24, 24, 28),
				sx = 0.9,
				sy = 0.78,
				stroke = rgb(16, 16, 18),
				thick = 0.034,
			},
		}, { lit = false }),
		116
	)
	signLampRow(F, salonMid, 3.44, s1 - s0 - 0.4, 3)

	-- 1층 왼쪽: 깊은 계단실 입구 + 붉은 2F 정수학 기둥표지 + 열린 목재 포치 + 밝은 석재 쌓기 벽 & 금색 입체 '강한영어'(Part 3!)
	recessedDoor(
		F,
		"StairRecess",
		-h + 0.8,
		0.2,
		1.42,
		2.42,
		rgb(44, 46, 52),
		rgb(64, 78, 86),
		0.14
	)
	Dress.box(F, "LeftPorch", -h + 1.05, 0.1, 0.6, 2.25, 0.2, 1.12, {
		color = rgb(122, 86, 60),
		material = WOOD,
	}, true)
	fitSignCanvas(
		Dress.sign(F, -h + 1.52, 1.38, 0.24, 0.44, 1.48, rgb(166, 36, 42), {
			{ text = "2F", color = rgb(248, 224, 152), y = 0.22, sy = 0.26, thick = 0.022 },
			{ text = "정\n수\n학", color = WHITE, y = 0.64, sy = 0.56, thick = 0.022 },
		}, { lit = false }),
		116
	)
	local st0, st1 = -4.45, door - 0.95
	local stm, stw = (st0 + st1) / 2, st1 - st0
	Dress.box(F, "RusticStone", stm, 1.34, 0.17, stw, 2.62, 0.1, rustic)
	-- 돌쌓기 가로·세로 엇갈린 줄눈 용접 1파트(밝은 크림 석회석 블록 질감)
	local courseLook: Dress.Look = { color = rgb(146, 136, 118) }
	local courses: { BasePart } = {}
	local cRow = 0
	for v = 0.32, 2.46, 0.24 do
		table.insert(
			courses,
			Dress.box(F, "StoneCourse", stm, v, 0.225, stw, 0.018, 0.012, courseLook)
		)
		local uOff = if cRow % 2 == 0 then 0.28 else 0.56
		for u = st0 + uOff, st1 - 0.18, 0.56 do
			table.insert(
				courses,
				Dress.box(F, "StoneJointV", u, v + 0.12, 0.225, 0.016, 0.24, 0.012, courseLook)
			)
		end
		cRow += 1
	end
	if #courses >= 2 then
		local cw = Dress.weld(courses, "RusticCourses", courseLook)
		cw.Parent = F.parent
	end
	fitSignCanvas(
		Dress.sign(F, stm, 1.94, 0.265, 2.55, 0.72, nil, {
			{
				text = '<font color="#D4A434"><b>강한</b></font><font color="#784C24"><b>영어</b></font>',
				color = rgb(212, 164, 52),
				sx = 0.92,
				sy = 0.78,
				stroke = rgb(58, 40, 18),
				thick = 0.032,
			},
		}, { lit = false }),
		116
	)
	-- 강한영어 개방 출입 포털(door=-0.25 통과 유지) + 주소판 113
	doorPortal(F, door, 0.08, 2.52, blueDoorCol, rgb(52, 62, 74))
	Dress.plate(F, 0.96, "113")

	-- 1층 오른쪽: 손주연헤어 통유리 + 낮은 콘크리트 발판(w<=0.38m) + PBR 화분 2개 + 우측 이발소 사인볼(주차 차량 403 회피)
	glazing(F, s0, s1, 0.12, 2.52, 4, rgb(44, 46, 50), rgb(82, 98, 96), false)
	Dress.box(F, "SalonStep", (s0 + s1) / 2, 0.125, 0.28, s1 - s0 + 0.08, 0.09, 0.34, {
		color = rgb(148, 146, 142),
		material = CONCRETE,
	}, true)
	fitSignCanvas(
		Dress.sign(F, s0 + 1.55, 1.44, 0.22, 0.56, 1.48, nil, {
			{
				text = "손\n주\n연\n헤\n어",
				color = rgb(238, 240, 238),
				sy = 0.78,
				thick = 0.022,
			},
		}, { lit = false }),
		136
	)
	for i = 0, 1 do
		local pu = s1 - 0.52 - i * 0.56
		Dress.box(F, "PlanterPot", pu, 0.29, 0.38, 0.34, 0.42, 0.34, {
			color = rgb(156, 146, 132),
			material = Enum.Material.Sandstone,
		})
		placeFaceShrub(
			F,
			pu,
			0.48,
			0.38,
			Vector3.new(0.46, 0.44, 0.46),
			if i == 0 then "pot_plant" else "boxwood",
			rgb(66, 108, 48),
			"SalonPotShrub"
		)
	end
	-- 우측 기둥 이발소 사인볼(w=0.28m, 주차 차량 완전 이격)
	local bpU = h - 0.16
	local bpTube = Dress.box(F, "BarberPole", bpU, 1.58, 0.28, 0.62, 0.16, 0.16, {
		color = rgb(234, 236, 240),
		material = METAL,
	})
	bpTube.Shape = Enum.PartType.Cylinder
	bpTube.CFrame = F.cf
		* CFrame.new(Vector3.new(bpU, 1.58, 0.28) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	for k, c in { rgb(206, 44, 48), rgb(38, 84, 178), rgb(206, 44, 48) } do
		Dress.box(
			F,
			"BarberStripe",
			bpU,
			1.38 + (k - 1) * 0.2,
			0.365,
			0.12,
			0.07,
			0.02,
			{ color = c }
		)
	end
	for _, dv in { -0.34, 0.34 } do
		Dress.box(F, "BarberCap", bpU, 1.58 + dv, 0.28, 0.18, 0.06, 0.18, {
			color = rgb(196, 198, 202),
			material = METAL,
		})
	end

	-- 2층 창문 2개(AUDIT.md Part 3: films with red round marks — 빨간 원형 마크 원판 + '정 수학 / MENSA KOREA'!)
	local redMarkCol = rgb(204, 38, 44)
	upperWindow(F, -2.85, 5.25, 2.85, 1.48, { frame = frame, glass = glass, cols = 3 })
	fitSignCanvas(
		Dress.sign(F, -2.85, 5.25, 0.175, 2.72, 1.36, WHITE, {
			{
				text = "수학",
				color = rgb(198, 40, 44),
				x = 0.50,
				sx = 0.3,
				sy = 0.58,
				thick = 0.028,
			},
			{
				text = "MENSA\nKOREA",
				color = rgb(146, 36, 44),
				x = 0.82,
				sx = 0.28,
				sy = 0.56,
				thick = 0.02,
			},
		}, { lit = false }),
		124
	)
	local redDiscL = Dress.box(F, "WindowRedMarkL", -3.68, 5.28, 0.235, 0.016, 0.58, 0.58, {
		color = redMarkCol,
	})
	redDiscL.Shape = Enum.PartType.Cylinder
	redDiscL.CFrame = F.cf
		* CFrame.new(Vector3.new(-3.68, 5.28, 0.235) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	fitSignCanvas(
		Dress.sign(F, -3.68, 5.28, 0.252, 0.42, 0.42, nil, {
			{ text = "<b>정</b>", color = WHITE, sy = 0.72, thick = 0.02 },
		}, { lit = false }),
		92
	)

	upperWindow(F, 2.15, 5.25, 3.05, 1.48, { frame = frame, glass = glass, cols = 3 })
	fitSignCanvas(
		Dress.sign(F, 2.15, 5.25, 0.175, 2.92, 1.36, WHITE, {
			{
				text = "수학",
				color = rgb(198, 40, 44),
				x = 0.46,
				sx = 0.28,
				sy = 0.58,
				thick = 0.028,
			},
			{
				text = "MENSA\nKOREA",
				color = rgb(146, 36, 44),
				x = 0.8,
				sx = 0.32,
				sy = 0.58,
				thick = 0.022,
			},
		}, { lit = false }),
		124
	)
	local redDiscR = Dress.box(F, "WindowRedMarkR", 1.24, 5.36, 0.235, 0.016, 0.56, 0.56, {
		color = redMarkCol,
	})
	redDiscR.Shape = Enum.PartType.Cylinder
	redDiscR.CFrame = F.cf
		* CFrame.new(Vector3.new(1.24, 5.36, 0.235) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	fitSignCanvas(
		Dress.sign(F, 1.24, 5.36, 0.252, 0.4, 0.4, nil, {
			{ text = "<b>정</b>", color = WHITE, sy = 0.72, thick = 0.02 },
		}, { lit = false }),
		92
	)
	upperWindow(F, 4.95, 5.42, 0.72, 1.08, { frame = frame, glass = glass, cols = 1 })

	-- 3층 창문(좌측 JulietRail + 중앙 3칸 창 + 우측 세로 창 추가!) + 실외기·배수관·옥탑
	upperWindow(F, -2.65, 8.6, 3.4, 1.6, { frame = frame, glass = glass, cols = 3 })
	windowGuardRail(F, -2.65, 7.72, 3.7, 0.88)
	upperWindow(F, 2.25, 8.6, 2.85, 1.56, { frame = frame, glass = glass, cols = 3 })
	upperWindow(F, 4.95, 8.6, 0.72, 1.08, { frame = frame, glass = glass, cols = 1 })
	acUnit(F, 0.25, 7.25, 0.02, true)
	downpipe(F, h - 0.16, 0.1, TOP - 0.1, 0.16, rgb(76, 74, 72))
	dressSideWalls(b, { 5.25, 8.55 }, frame, glass, 0, B)
	Dress.parapet(b, TOP, 0.48, stone, rgb(86, 82, 78))
	roofGear(b, TOP, stone, -h + 1.8)
end

-- =============================================================================
-- 115 합기도선무관 안동본관: 짙은 흑회색 점판암 외벽 + 2~3층 전면(좌측 계단실 포함!)
-- 대형 청색 반사 유리 커튼월(용접 멀리언) + 좌측 흰 캐노피·현관문 + 1층 대형 흰 간판·도장 유리.
-- 근거: 7K3QRcFGmrjrTqOLRMSR-g(353°) · oUcolWI8DmF6IO9xTaHdNQ(353°)
-- =============================================================================
SouthRoadNorth["강남1길 115"] = function(model: Model)
	local body = model:FindFirstChild("Body")
	if
		body
		and body:IsA("BasePart")
		and not model:FindFirstChild("Storefront_1")
		and not model:FindFirstChild("ShellFrontHeader")
	then
		local marker = Instance.new("Part")
		marker.Name = "Storefront_1"
		marker.Anchored = true
		marker.Size = Vector3.new(1, 1, 1)
		marker.CFrame = body.CFrame * CFrame.new(0, 0, body.Size.Z * 0.5)
		marker.Parent = model
	end
	local b = Dress.open(model, { everything = true, noRoofGear = true })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local blackStone: Dress.Look = { color = rgb(46, 48, 54), family = "slate_stone" }
	local sideStone: Dress.Look = { color = rgb(96, 98, 104), family = "granite_panel" }
	local silver: Dress.Look = { color = rgb(216, 220, 226), material = METAL }
	local darkMetal: Dress.Look = { color = rgb(34, 36, 42), material = METAL }
	local blueGlass = rgb(92, 152, 212)

	-- 본체(수동 줄눈 0건: slate_stone / granite_panel PBR 적용; RoomShell.findBody 회피 위해 MainMass 명명)
	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, blackStone)
	for _, f in { L, R, B } do
		Dress.box(f, "SideSkin", 0, TOP / 2, 0.02, f.width, TOP, 0.04, sideStone)
		plinth(f, -f.width / 2, f.width / 2, 0.42, 0.045)
	end

	-- 2~3층 대형 청색 반사 유리 커튼월: 좌측 계단실(-h+0.25..-4.05) + 주 5칸(-3.55..+5.25) 전부 유리!
	local st0, st1 = -h + 0.25, -4.05
	local stm, stw = (st0 + st1) / 2, st1 - st0
	local cw0, cw1 = -3.55, 5.25
	local cwm, cww = (cw0 + cw1) / 2, cw1 - cw0
	Dress.box(F, "StairCurtainGlass", stm, 6.84, 0.075, stw, 6.2, 0.06, {
		color = blueGlass,
		reflect = 0.28,
	})
	Dress.box(F, "CurtainGlass", cwm, 6.84, 0.075, cww, 6.2, 0.06, {
		color = blueGlass,
		reflect = 0.28,
	})
	-- 계단실·도장 사이 짙은 석재 기둥 + 전체 커튼월 멀리언 용접 1파트
	Dress.box(F, "CurtainPier", -3.8, 6.84, 0.1, 0.48, 6.32, 0.14, blackStone)
	local barPieces: { BasePart } = {}
	for i = 0, 2 do
		table.insert(
			barPieces,
			Dress.box(F, "StairBar", st0 + stw * i / 2, 6.84, 0.125, 0.07, 6.26, 0.08, darkMetal)
		)
	end
	for j = 0, 4 do
		table.insert(
			barPieces,
			Dress.box(F, "StairBar", stm, 3.74 + j * 1.55, 0.125, stw + 0.08, 0.07, 0.08, darkMetal)
		)
	end
	for i = 0, 5 do
		table.insert(
			barPieces,
			Dress.box(F, "CurtainBar", cw0 + cww * i / 5, 6.84, 0.125, 0.075, 6.26, 0.08, darkMetal)
		)
	end
	for j = 0, 4 do
		table.insert(
			barPieces,
			Dress.box(
				F,
				"CurtainBar",
				cwm,
				3.74 + j * 1.55,
				0.125,
				cww + 0.08,
				0.075,
				0.08,
				darkMetal
			)
		)
	end
	local cwGrid = Dress.weld(barPieces, "CurtainMullions", darkMetal)
	cwGrid.Parent = F.parent

	-- 왼쪽(서) 1층 계단실 현관문 + 흰 금속 아치/장식 캐노피(ShopApron top=0.08 위에 깔끔 안착) + 주소판 115
	local canopyU = -h + 1.08
	recessedDoor(
		F,
		"StairDoor",
		canopyU,
		0.08,
		1.65,
		2.48,
		rgb(52, 56, 62),
		rgb(82, 108, 124),
		0.06
	)
	Dress.box(F, "EntryCanopyRoof", canopyU, 2.68, 0.54, 2.15, 0.14, 1.02, silver)
	Dress.box(F, "CanopyTrim", canopyU, 2.8, 0.96, 2.18, 0.12, 0.06, silver)
	for _, du in { -0.94, 0.94 } do
		Dress.box(F, "CanopyPost", canopyU + du, 1.38, 0.94, 0.07, 2.6, 0.07, silver, true)
	end
	Dress.plate(F, -3.98, "115")

	-- 1층 합기도선무관 안동본관 대형 흰 간판(AUDIT.md Part 3: 0.6m red-blue italic letters) + 검은 유리문 흰 선화
	local d0, d1 = -3.65, 5.25
	local dm, dw = (d0 + d1) / 2, d1 - d0
	fitSignCanvas(
		framedSign(F, "SignCase", dm, 3.22, 0.18, dw, 1.04, 0.2, rgb(198, 202, 208), WHITE, {
			{
				text = '<font color="#CC242C">●</font>',
				color = rgb(204, 36, 44),
				x = 0.06,
				sx = 0.08,
				sy = 0.64,
				stroke = rgb(28, 60, 148),
				thick = 0.025,
			},
			{
				text = '<i><b><font color="#CC242C">합기도</font><font color="#1B3B96">선무관</font> <font color="#1C1E22">안동본관</font></b></i>',
				color = INK,
				x = 0.5,
				sx = 0.82,
				sy = 0.76,
				thick = 0.034,
			},
			{ text = "○", color = rgb(52, 56, 62), x = 0.94, sx = 0.08, sy = 0.64 },
		}, { lamps = 4, metalCase = true }),
		132
	)
	-- 검은 유리 전면(AUDIT.md Part 3: black glass doors with white line pictures)
	glazing(F, d0, d1, 0.1, 2.64, 5, INK, rgb(24, 28, 32), true)
	-- 유리문 하단 흰 선화 격자·물결 기하 도안(용접 1파트 Dress.weld Color3, 무상표·무인물, 불투명 흰 판 제거!)
	local artLook: Dress.Look = { color = WHITE }
	local artPieces: { BasePart } = {}
	table.insert(
		artPieces,
		Dress.box(F, "ArtTop", dm, 0.96, 0.168, dw - 0.12, 0.018, 0.01, artLook)
	)
	table.insert(
		artPieces,
		Dress.box(F, "ArtMid", dm, 0.56, 0.168, dw - 0.12, 0.014, 0.01, artLook)
	)
	table.insert(
		artPieces,
		Dress.box(F, "ArtBot", dm, 0.18, 0.168, dw - 0.12, 0.018, 0.01, artLook)
	)
	local stepU = 0.42
	for u = d0 + 0.24, d1 - 0.24, stepU do
		local dA = Dress.box(F, "ArtDiagA", u, 0.57, 0.168, 0.015, 0.76, 0.01, artLook)
		dA.CFrame *= CFrame.Angles(0, 0, math.rad(28))
		table.insert(artPieces, dA)
		local dB = Dress.box(F, "ArtDiagB", u, 0.57, 0.168, 0.015, 0.76, 0.01, artLook)
		dB.CFrame *= CFrame.Angles(0, 0, math.rad(-28))
		table.insert(artPieces, dB)
	end
	local artMesh = Dress.weld(artPieces, "WhiteGlassLineArt", artLook)
	artMesh.Parent = F.parent
	-- 중앙 출입문 흰 테두리 선화 박스 + '선무관 수련실' · '합기도 전문도장' + 좌우 흰 띠 문구
	fitSignCanvas(
		Dress.sign(F, dm - 1.45, 2.22, 0.22, 2.35, 0.44, nil, {
			{ text = "선무관 수련실", color = rgb(242, 236, 186), sy = 0.76, thick = 0.025 },
		}, { lit = false }),
		96
	)
	fitSignCanvas(
		Dress.sign(F, dm - 1.45, 1.38, 0.22, 1.48, 0.92, nil, {
			{
				text = "<b>합기도\n전문도장</b>",
				color = WHITE,
				sx = 0.88,
				sy = 0.72,
				stroke = INK,
				thick = 0.024,
			},
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, dm - 3.35, 1.18, 0.22, 2.05, 0.28, rgb(240, 240, 242), {
			{
				text = "유단자 · 입시반 · 호신술",
				color = INK,
				sx = 0.92,
				sy = 0.72,
				thick = 0.018,
			},
		}, { lit = false }),
		96
	)
	fitSignCanvas(
		Dress.sign(F, dm + 1.9, 1.18, 0.22, 4.65, 0.28, rgb(240, 240, 242), {
			{
				text = "호신술  ·  낙법  ·  무기술  ·  선법  ·  발차기",
				color = INK,
				sx = 0.94,
				sy = 0.72,
				thick = 0.018,
			},
		}, { lit = false }),
		96
	)
	-- 도장 유리 왼쪽 나무 벤치(ShopApron top=0.08m 위 안착, 주차 차량 404 완전 회피)
	Dress.box(F, "DojangBench", d0 + 0.62, 0.46, 0.42, 1.12, 0.08, 0.36, {
		color = rgb(134, 92, 54),
		material = WOOD,
	}, true)
	for _, du in { -0.44, 0.44 } do
		Dress.box(F, "BenchLeg", d0 + 0.62 + du, 0.26, 0.42, 0.07, 0.36, 0.32, darkMetal)
	end
	Dress.box(F, "DojangMat", dm - 1.45, 0.095, 0.42, 1.25, 0.018, 0.56, {
		color = rgb(52, 54, 58),
		material = Enum.Material.Fabric,
	})

	downpipe(F, h - 0.18, 0.1, TOP - 0.1, 0.14, rgb(42, 44, 48))
	dressSideWalls(b, { 5.2, 8.4 }, INK, rgb(92, 128, 152), 0.04, B)
	Dress.parapet(b, TOP, 0.48, blackStone, rgb(32, 34, 38))
	roofGear(b, TOP, sideStone, canopyU)
end

-- =============================================================================
-- 119 운동화 이불세탁 · 휴 Hair Salon: 강남1길 × 강남8길 모서리 회색 화강석 3층.
-- quarterTurn=1 → b.front 는 동쪽(강남8길), 남쪽(강남1길)은 faceToward 로 배치.
-- 동쪽 면: 남동 모서리 '휴 Hair Salon' 연결 간판 + 통과 출입문(door=-3.4) + 중앙 화강석·유리창 +
-- 북쪽 주거 현관문 + 2층 모서리 원형 검은 돌출 간판 '휴 헤어'.
-- 근거: oUcolWI8DmF6IO9xTaHdNQ(353°) · fVlVVFkkW0dNh_XP4msX5Q(353°) · fFKFaJRXhPtqFTO7od5Eew(305°·353°)
-- =============================================================================
SouthRoadNorth["강남1길 119"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -3.4, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local S = faceToward(b, Vector3.new(0, 0, 1)) -- 남(강남1길)
	local E = faceToward(b, Vector3.new(1, 0, 0)) -- 동(강남8길, b.front)
	local W = faceToward(b, Vector3.new(-1, 0, 0))
	local N = faceToward(b, Vector3.new(0, 0, -1))
	local sw, ew, TOP = S.width, E.width, 10.6
	local sh, eh = sw / 2, ew / 2
	local stone: Dress.Look = { color = rgb(198, 200, 204), family = "granite_panel" }
	local charcoalCol = rgb(40, 42, 46)
	local frame, greenGlass = rgb(56, 64, 66), rgb(94, 138, 128)
	local hasDoor = b.doorU ~= nil
	local door = b.doorU or -3.4
	if hasDoor then
		clearDoorAisle(model, b.front, door)
		sealRoomFillers(b, 3.4, stone)
	end

	-- 상층 본체(granite_panel PBR 줄눈 사용 → 수동 줄눈 0건)
	Dress.mass(S, "UpperBody", -sh, sh, 3.4, TOP, 0, ew, stone)

	-- 1층 외벽: 동쪽(E == b.front)은 휴 헤어 출입문 개방 유지
	if hasDoor and E == b.front then
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone, {
			{ u0 = -eh + 0.32, u1 = door - 0.95, v0 = 0.12, v1 = 2.52 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
			{ u0 = door + 0.95, u1 = -1.35, v0 = 0.12, v1 = 2.52 },
		})
		addFrontColliders(E, -eh, math.min(-eh + 12.0, eh), door, 2.55, stone)
	else
		Dress.wall(E, "Stone1F", -eh, eh, 0, 3.4, 0.14, stone)
	end
	for _, f in { S, W, N } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.14, stone)
		plinth(f, -f.width / 2, f.width / 2, 0.36, 0.145)
	end
	plinth(E, -1.3, eh, 0.36, 0.145)

	-- 남쪽 면(강남1길) 1층 왼쪽: '운동화 이불세탁'(AUDIT.md Part 3: 1.6m high white board with green-red letters!)
	local l0, l1 = -sh + 0.35, -0.34
	local lm, lw = (l0 + l1) / 2, l1 - l0
	glazing(S, l0, l1, 0.12, 2.48, 3, rgb(48, 52, 56), rgb(72, 86, 92), true)
	Dress.box(S, "LaundryStep", lm, 0.09, 0.2, lw, 0.08, 0.22, {
		color = rgb(146, 146, 148),
		material = CONCRETE,
	}, true)
	fitSignCanvas(
		framedSign(S, "LaundryCase", lm, 3.28, 0.2, lw, 1.6, 0.2, rgb(198, 200, 204), WHITE, {
			{
				text = '<b><font color="#C82E28">운동화</font><font color="#5EA228">이불</font><font color="#1E7858">세탁</font></b>',
				color = INK,
				y = 0.44,
				sx = 0.92,
				sy = 0.68,
				thick = 0.032,
			},
			{
				text = "정하점",
				color = rgb(72, 76, 80),
				x = 0.86,
				y = 0.84,
				sx = 0.22,
				sy = 0.2,
			},
		}, { lamps = 3, metalCase = true }),
		132
	)
	fitSignCanvas(
		Dress.sign(S, lm, 2.24, 0.255, lw - 0.1, 0.38, rgb(172, 32, 40), {
			{
				text = "운동화 · 이불 · 어린이집 이불 단독세탁",
				color = WHITE,
				sx = 0.94,
				sy = 0.72,
			},
		}),
		96
	)
	fitSignCanvas(
		Dress.sign(S, lm - 0.8, 1.18, 0.255, 2.2, 0.38, rgb(28, 86, 134), {
			{ text = "운동화 이불세탁", color = WHITE, sy = 0.74, thick = 0.02 },
		}),
		96
	)
	fitSignCanvas(
		Dress.sign(S, -sh + 0.19, 1.56, 0.255, 0.3, 1.1, rgb(28, 86, 134), {
			{ text = "운동화\n이불\n세탁", color = WHITE, sy = 0.76 },
		}),
		116
	)
	-- 중앙 기둥 주소판 119 + 인터폰함
	Dress.plate(S, 0.02, "119")
	Dress.box(S, "Intercom", 0.02, 1.35, 0.165, 0.18, 0.26, 0.04, {
		color = rgb(186, 188, 192),
		material = METAL,
	})

	-- 남쪽 면 1층 오른쪽: '휴 Hair Salon'(AUDIT.md Part 3: 1.6m black board with white letter mark '휴'!)
	local r0, r1 = 0.38, sh - 0.18
	local rm, rw = (r0 + r1) / 2, r1 - r0
	glazing(S, r0, r1, 0.12, 2.48, 3, INK, rgb(64, 72, 78), true)
	Dress.box(S, "SalonStep", rm, 0.06, 0.2, rw + 0.14, 0.12, 0.22, {
		color = rgb(138, 138, 140),
		material = CONCRETE,
	}, true)
	fitSignCanvas(
		framedSign(S, "SalonCase", rm, 3.28, 0.2, rw, 1.6, 0.2, rgb(26, 28, 32), rgb(28, 30, 34), {
			{
				text = "<b>휴</b>",
				color = WHITE,
				x = 0.26,
				sx = 0.38,
				sy = 0.76,
				stroke = rgb(196, 198, 202),
				thick = 0.032,
			},
			{
				text = "Hair Salon",
				color = rgb(228, 230, 234),
				x = 0.7,
				sx = 0.54,
				sy = 0.34,
				thick = 0.02,
			},
		}, { lamps = 3, metalCase = true }),
		132
	)
	fitSignCanvas(
		Dress.sign(S, rm + 0.85, 1.48, 0.22, 1.35, 0.62, nil, {
			{ text = "휴 헤어", color = rgb(224, 226, 230), sy = 0.76, thick = 0.024 },
		}),
		104
	)

	-- 동쪽 면(강남8길, b.front, fVlVVFkkW0 & fFKFaJRXhP 실측): 밝은 화강석 위 짙은 캘리 '휴 헤어' 직접 부착 + 통과 출입문
	if hasDoor and E == b.front then
		glazing(E, -eh + 0.32, door - 0.95, 0.12, 2.52, 1, INK, rgb(68, 78, 84), false)
		glazing(E, door + 0.95, -1.35, 0.12, 2.52, 1, INK, rgb(68, 78, 84), false)
		doorPortal(E, door, 0.04, 2.52, INK, rgb(48, 50, 54))
	else
		glazing(E, -eh + 0.32, -1.35, 0.12, 2.52, 2, INK, rgb(68, 78, 84), true)
	end
	local em, ewShop = (-eh - 1.3) / 2, -1.3 - -eh
	fitSignCanvas(
		Dress.sign(E, em, 3.12, 0.22, ewShop - 0.5, 0.92, nil, {
			{
				text = "<b>휴 헤어</b>",
				color = rgb(36, 38, 42),
				sx = 0.86,
				sy = 0.78,
				thick = 0.032,
			},
		}, { lit = false }),
		124
	)
	-- 동쪽 중앙 화강석 외벽의 미용실 쇼윈도 + '휴' 글자 장식 + 북쪽 주거 현관문
	glazing(E, -0.85, 1.95, 0.65, 2.38, 2, INK, rgb(66, 78, 84), true)
	fitSignCanvas(
		Dress.sign(E, 0.55, 2.86, 0.19, 1.1, 0.72, nil, {
			{ text = "휴", color = rgb(54, 56, 60), sy = 0.78, thick = 0.032 },
		}),
		104
	)
	recessedDoor(E, "SideEntry", 3.65, 0.04, 1.65, 2.48, rgb(56, 62, 66), greenGlass, 0.14)
	-- 동쪽 1층 창문 상단 높이 원형 검은 돌출 간판 '휴 헤어'(fVlVVFkkW0 & PAIRS2/123 실측 v=2.85, u=-1.25!)
	fitSignCanvas(
		roundBlade(E, -1.25, 2.85, 0.68, charcoalCol, {
			{ text = "휴\n헤어", color = WHITE, sx = 0.66, sy = 0.68, thick = 0.024 },
		}),
		112
	)

	-- 2~3층 창문(남쪽 2층 3칸 녹색 띠창 2개 + 3층 JulietRail 2개, 동쪽 2·3층 녹색 창 + 3층 SE JulietRail)
	upperWindow(S, -3.15, 5.18, 4.75, 1.5, { frame = frame, glass = greenGlass, cols = 3 })
	upperWindow(S, 3.15, 5.18, 4.75, 1.5, { frame = frame, glass = greenGlass, cols = 3 })
	upperWindow(S, -3.15, 8.48, 3.45, 1.56, { frame = frame, glass = greenGlass, cols = 3 })
	windowGuardRail(S, -3.15, 7.62, 3.72, 0.86)
	upperWindow(S, 3.15, 8.48, 3.45, 1.56, { frame = frame, glass = greenGlass, cols = 3 })
	windowGuardRail(S, 3.15, 7.62, 3.72, 0.86)

	for _, v in { 5.18, 8.48 } do
		upperWindow(E, -3.05, v, 3.55, 1.48, { frame = frame, glass = greenGlass, cols = 3 })
		upperWindow(E, 2.85, v, 2.8, 1.48, { frame = frame, glass = greenGlass, cols = 2 })
	end
	windowGuardRail(E, -3.05, 7.62, 3.82, 0.86)
	acUnit(E, -0.35, 4.55, 0.02, true)
	downpipe(S, -sh + 0.16, 0.1, TOP - 0.1, 0.16, rgb(66, 68, 72))
	downpipe(E, eh - 0.18, 0.1, TOP - 0.1, 0.16, rgb(66, 68, 72))
	dressSideWalls(b, { 5.18, 8.48 }, frame, greenGlass, 0, S, E, N)
	Dress.parapet(b, TOP, 0.48, stone, rgb(76, 78, 84))
	roofGear(b, TOP, stone, 2.2)
end

-- =============================================================================
-- 123 CU 편의점: 강남1길 × 강남8길 북동 모서리 연회색 화강석 3층(서쪽 강남8길 면은 갈색 벽돌),
-- 1층 보라+라임색 CU 감싸기 간판 + 남서 모서리 통과 출입문(door=-6.2) +
-- 우측(동) 2층 세로 흰색 CU 돌출 간판 + 3층 중앙 실외기·배관 + 점포 앞 음료상자·안전고깔.
-- 근거: fFKFaJRXhPtqFTO7od5Eew(40°·353°) · MmpngJNHMmcvoA_MmTavCQ(350°)
-- =============================================================================
SouthRoadNorth["강남1길 123"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -6.2, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.6
	-- AUDIT.md Part 3: corner upper wall pale grey granite, brick only on side wall (dark brown, NOT orange!)
	local stone: Dress.Look = { color = rgb(186, 188, 192), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(108, 78, 66), family = "brick_red" }
	local purple = rgb(104, 62, 162)
	local lime = rgb(142, 206, 58)
	local frame, glass = rgb(52, 56, 62), rgb(102, 126, 140)
	local door = b.doorU or -6.2
	clearDoorAisle(model, F, door)
	sealRoomFillers(b, 3.4, stone)

	-- 상층 본체(밝은 연회색 화강석 모서리) + 서쪽(강남8길) 측벽만 짙은 갈색 벽돌(모서리 돌출 방지 b.D - 0.04)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(L, "WestBrick", -0.02, (3.4 + TOP) / 2, 0.025, b.D - 0.04, TOP - 3.4, 0.05, brick)

	-- 1층 외벽: 서쪽 모서리 CU 출입문(door=-6.2) + 12m 실내 통유리(-5.25..+3.45)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = 3.45, v0 = 0.12, v1 = 2.48 },
	})
	addFrontColliders(F, -h, -h + 12.0, door, 2.55, stone)
	Dress.wall(L, "WestBrick1F", -k, k - 0.04, 0, 3.4, 0.14, brick)
	plinth(L, -k, k, 0.38, 0.145)
	for _, f in { R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		plinth(f, -f.width / 2, f.width / 2, 0.38, 0.125)
	end

	-- 1층 CU 개방 출입 포털 + 통유리(실내 mart 투과) + 좌측 2칸 하단 포스터·CU 서리 띠 + 우측 서리 쇼윈도 + 계단실 문
	doorPortal(F, door, 0.02, 2.5, rgb(64, 68, 74), rgb(54, 56, 62))
	glazing(F, door + 0.95, 3.45, 0.12, 2.48, 5, rgb(86, 90, 96), rgb(116, 142, 154), false)
	-- 좌측 2칸 하단 흰 홍보 패널('CU' · 'get')
	fitSignCanvas(
		Dress.sign(F, -3.55, 0.96, 0.255, 3.15, 0.96, rgb(236, 238, 240), {
			{ text = "CU", color = purple, x = 0.28, sx = 0.34, sy = 0.62, thick = 0.028 },
			{
				text = "get",
				color = rgb(44, 128, 72),
				x = 0.72,
				sx = 0.34,
				sy = 0.56,
				thick = 0.024,
			},
		}),
		112
	)
	fitSignCanvas(
		Dress.sign(F, 1.0, 1.14, 0.255, 4.5, 0.34, rgb(238, 240, 242), {
			{ text = "CU", color = purple, x = 0.22, sx = 0.22, sy = 0.76, thick = 0.025 },
			{ text = "CU", color = purple, x = 0.78, sx = 0.22, sy = 0.76, thick = 0.025 },
		}),
		96
	)
	-- 우측 서리 CU 쇼윈도 + 오른쪽 주거 계단실 출입문
	glazing(F, 3.85, 6.05, 0.12, 2.48, 2, rgb(86, 90, 96), rgb(172, 184, 190), true)
	fitSignCanvas(
		Dress.sign(F, 4.95, 1.38, 0.255, 1.95, 1.35, rgb(230, 234, 236), {
			{ text = "CU", color = purple, sy = 0.62, thick = 0.026 },
		}),
		112
	)
	recessedDoor(F, "StairEntry", 7.22, 0.04, 1.68, 2.48, rgb(52, 56, 62), glass, 0.14)
	Dress.plate(F, -7.55, "123")

	-- 보라 + 라임색 CU 감싸기 간판(남쪽 + 서쪽 강남8길 모서리 Nice to CU) + 2층 동측 세로 흰색 CU 돌출 간판
	local s0, s1 = -h - 0.12, 3.95
	local sm, sw = (s0 + s1) / 2, s1 - s0
	Dress.box(F, "CUPurple", sm, 3.06, 0.24, sw, 0.9, 0.24, { color = purple })
	Dress.box(F, "CULime", sm - 0.2, 2.88, 0.37, sw - 2.3, 0.32, 0.06, { color = lime })
	fitSignCanvas(
		Dress.sign(F, -h + 1.48, 3.08, 0.42, 2.65, 0.76, purple, {
			{ text = "Nice to", color = lime, x = 0.28, sx = 0.46, sy = 0.48, thick = 0.022 },
			{
				text = "CU",
				color = WHITE,
				x = 0.74,
				sx = 0.44,
				sy = 0.78,
				stroke = lime,
				thick = 0.032,
			},
		}),
		116
	)
	fitSignCanvas(
		Dress.sign(F, s1 - 0.85, 3.08, 0.42, 1.2, 0.44, WHITE, {
			{ text = "24시", color = purple, sy = 0.7, thick = 0.022 },
		}),
		96
	)
	-- 서쪽(L, 강남8길) 연결 간판 + 측면 유리창
	local lw0, lw1 = k - 5.2, k + 0.12
	local lwm, lww = (lw0 + lw1) / 2, lw1 - lw0
	Dress.box(L, "CUPurpleW", lwm, 3.06, 0.24, lww, 0.9, 0.24, { color = purple })
	Dress.box(L, "CULimeW", lwm, 2.88, 0.37, lww - 0.6, 0.32, 0.06, { color = lime })
	fitSignCanvas(
		Dress.sign(L, k - 1.38, 3.08, 0.42, 2.4, 0.76, purple, {
			{ text = "Nice to", color = lime, x = 0.28, sx = 0.46, sy = 0.48, thick = 0.022 },
			{
				text = "CU",
				color = WHITE,
				x = 0.74,
				sx = 0.44,
				sy = 0.78,
				stroke = lime,
				thick = 0.032,
			},
		}),
		116
	)
	glazing(L, k - 4.8, k - 0.4, 0.12, 2.48, 3, rgb(86, 90, 96), rgb(104, 126, 138), true)
	-- 동측 끝 2층 세로 흰색 CU 돌출 간판(fFKFaJRXhPtqFTO7od5Eew:40 실측 확인!)
	fitSignCanvas(
		Dress.blade(F, h - 0.35, 5.45, 0.68, 1.65, WHITE, {
			{
				text = "CU",
				color = purple,
				y = 0.38,
				sx = 0.84,
				sy = 0.56,
				stroke = lime,
				thick = 0.028,
			},
			{ text = "24", color = rgb(94, 152, 42), y = 0.78, sx = 0.62, sy = 0.26 },
		}),
		148
	)

	-- 점포 앞 실물 소품: 초록 2단·보라 음료 상자 + 주황 원통형 안전고깔(y=0 지면 밀착, w<=0.44m, 출입문 ±1.2m 밖·보도 비침범)
	for i, c in { rgb(34, 118, 72), rgb(96, 58, 152) } do
		local cu = -4.25 + (i - 1) * 1.45
		Dress.box(F, "MilkCrate", cu, 0.22, 0.42, 0.42, 0.44, 0.36, { color = c }, true)
		if i == 1 then
			Dress.box(F, "MilkCrateTop", cu, 0.62, 0.42, 0.4, 0.36, 0.34, { color = c })
		end
	end
	for _, cu in { -7.75, -3.55 } do
		Dress.box(F, "ConeBase", cu, 0.015, 0.42, 0.3, 0.07, 0.3, { color = rgb(40, 42, 46) })
		local cone =
			Dress.box(F, "StoreCone", cu, 0.33, 0.42, 0.6, 0.2, 0.2, { color = rgb(224, 76, 34) })
		cone.Shape = Enum.PartType.Cylinder
		cone.CFrame = F.cf
			* CFrame.new(Vector3.new(cu, 0.33, 0.42) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 2~3층 창문(MmpngJNHMmcvoA_MmTavCQ:350 실측 배치: 3층 좌측 3칸 넓은 창 + 2층 중앙 환기창 + 3층 중앙 실외기!)
	upperWindow(F, -4.2, 5.35, 1.95, 1.45, { frame = frame, glass = glass, cols = 2 })
	upperWindow(F, -4.15, 8.65, 2.75, 1.48, { frame = frame, glass = glass, cols = 3 })
	upperWindow(F, -1.35, 5.45, 0.76, 0.72, { frame = frame, glass = glass, cols = 2 })
	upperWindow(F, 1.65, 5.35, 1.95, 1.45, { frame = frame, glass = glass, cols = 2 })
	upperWindow(F, 1.65, 8.65, 1.95, 1.45, { frame = frame, glass = glass, cols = 2 })
	upperWindow(F, 6.2, 5.35, 1.65, 1.42, { frame = frame, glass = glass, cols = 2 })
	upperWindow(F, 6.2, 8.65, 1.65, 1.42, { frame = frame, glass = glass, cols = 2 })
	-- 3층 중앙 창 바로 아래 벽면 실외기 + 배수관
	acUnit(F, 1.65, 7.18, 0.02, true)
	downpipe(F, 4.05, 0.1, TOP - 0.1, 0.15, rgb(62, 64, 68))

	for _, v in { 5.35, 8.65 } do
		for _, u in { -2.8, 2.4 } do
			upperWindow(L, u, v, 1.5, 1.25, { frame = frame, glass = glass, w = 0.05 })
		end
	end
	dressSideWalls(b, { 5.35, 8.65 }, frame, glass, 0, L, B)
	Dress.parapet(b, TOP, 0.48, stone, rgb(76, 78, 84))
	roofGear(b, TOP, stone, 4.4)
end

-- =============================================================================
-- 124 봄여름 호프/레스토랑: 강남1길 × 강남8길 남동 모서리 2층 박공지붕 상가.
-- 서쪽(강남8길, b.front): 짙은 숯갈색 세로골 외장 + 박공지붕(Dress.gable/pitched) +
-- 사각 '봄여름 호프/레스토랑' 간판 + 발광 '봄여름레스토랑' + 격자 목재 창살·통과 출입문(door=-3.0).
-- 북쪽(강남1길): 적갈색 벽돌 + 2층 파란 유리 띠창 + 1층 가로창('봄여름') +
-- 벽돌 화단(w<=0.44m, 보도 +7.45 이격)·PBR 관목 5주·양끝 실외기 2대 + 북서 모서리 원형 돌출 간판 '봄여름'.
-- 근거: fFKFaJRXhPtqFTO7od5Eew(40°·170°) · MmpngJNHMmcvoA_MmTavCQ(173°)
-- =============================================================================
SouthRoadNorth["강남1길 124"] = function(model: Model)
	local b = Dress.open(model, { doorAt = -3.0, noRoofGear = true })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local N = faceToward(b, Vector3.new(0, 0, -1)) -- 북(강남1길, +u = 서쪽 모서리)
	local W = faceToward(b, Vector3.new(-1, 0, 0)) -- 서(강남8길, b.front, -u = 북쪽 모서리)
	local S = faceToward(b, Vector3.new(0, 0, 1))
	local E = faceToward(b, Vector3.new(1, 0, 0))
	local nw, ww, TOP = N.width, W.width, 7.2
	local nh, wh = nw / 2, ww / 2
	-- AUDIT.md Part 3: brown-grey brick, grey steel windows in one band, round black sign, pale stone base!
	local darkStone: Dress.Look = { color = rgb(56, 50, 46), family = "slate_stone" }
	local redBrick: Dress.Look = { color = rgb(120, 94, 90), family = "brick_red" }
	local trimBrick: Dress.Look = { color = rgb(96, 76, 74), family = "brick_red" }
	local paleStone: Dress.Look = { color = rgb(176, 174, 170), family = "granite_panel" }
	local roofLook: Dress.Look = { color = rgb(48, 46, 48), material = METAL }
	local darkWood: Dress.Look = { color = rgb(52, 38, 32), material = WOOD }
	local maroon = rgb(126, 34, 44)
	local steelFrame = rgb(94, 98, 104)
	local darkFrame = rgb(62, 64, 68)
	local glass = rgb(96, 114, 124)
	local blueGlass = rgb(96, 146, 196)
	local door = b.doorU or -3.0
	clearDoorAisle(model, b.front, door)
	local r0, r1 = sealRoomFillers(b, 3.4, redBrick)

	-- 2층 본체 + 실제 박공지붕(서·동 박공벽 + 짙은 금속 경사지붕) + 서쪽 숯갈색 세로골 외장(용접 1파트)
	Dress.mass(N, "UpperBody", -nh, nh, 3.4, TOP, 0, ww, redBrick)
	Dress.box(W, "WestDarkClad", 0, (3.4 + TOP) / 2, 0.025, ww, TOP - 3.4, 0.05, darkStone)
	Dress.gable(W, "WestGable", TOP, ww, 1.65, 0.24, darkStone)
	Dress.gable(E, "EastGable", TOP, ww, 1.65, 0.24, redBrick)
	Dress.pitched(W, ww, nw, TOP, 1.65, 0.16, roofLook)
	-- 서쪽 세로 골 줄무늬 용접 1파트
	local ribLook: Dress.Look = { color = rgb(40, 36, 34), material = METAL }
	local ribs: { BasePart } = {}
	for u = -wh + 0.55, wh - 0.4, 0.65 do
		table.insert(
			ribs,
			Dress.box(W, "VertGroove", u, (3.4 + TOP) / 2, 0.056, 0.02, TOP - 3.4, 0.012, ribLook)
		)
	end
	if #ribs >= 2 then
		local rw = Dress.weld(ribs, "WestCladRibs", ribLook)
		rw.Parent = W.parent
	end

	-- 1층 외벽: 서쪽(W == b.front, 강남8길)은 '봄여름' 주출입문(door=-3.0) 개방 유지
	local f0, f1 = -5.4, 2.2
	if W == b.front then
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, darkStone, {
			{ u0 = f0, u1 = door - 0.95, v0 = 0.16, v1 = 2.44 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = door + 0.95, u1 = f1, v0 = 0.16, v1 = 2.44 },
		})
		addFrontColliders(W, r0, r1, door, 2.55, darkStone)
	else
		Dress.wall(W, "West1F", -wh, wh, 0, 3.4, 0.14, darkStone)
	end
	for _, f in { N, S, E } do
		Dress.wall(f, "Brick1F", -f.width / 2, f.width / 2, 0, 3.4, 0.14, redBrick)
	end

	-- 서쪽 면(강남8길, b.front): 격자 목재 창살 + 개방 출입 포털 + 발광 '봄여름레스토랑' + 대형 사각 간판
	local fm, fw = (f0 + f1) / 2, f1 - f0
	if W == b.front then
		glazing(W, f0, door - 0.95, 0.16, 2.44, 2, darkFrame, rgb(92, 74, 68), false, 2)
		glazing(W, door + 0.95, f1, 0.16, 2.44, 4, darkFrame, rgb(92, 74, 68), false, 2)
		doorPortal(W, door, 0.02, 2.48, darkFrame, rgb(64, 44, 38))
	else
		glazing(W, f0, f1, 0.16, 2.44, 5, darkFrame, rgb(92, 74, 68), true, 2)
	end
	Dress.box(W, "TransomBox", fm, 2.68, 0.18, fw + 0.2, 0.44, 0.18, darkWood)
	fitSignCanvas(
		Dress.sign(W, fm, 2.68, 0.325, fw - 0.16, 0.36, rgb(32, 26, 26), {
			{
				text = '<font color="#40C86C">봄</font><font color="#E6A834">여</font><font color="#E2424C">름레스토랑</font>',
				color = WHITE,
				sx = 0.9,
				sy = 0.78,
				thick = 0.028,
			},
		}, { lit = true }),
		108
	)
	-- 상단 대형 사각 간판('봄여름 호프 / 레스토랑', Part 3 56%, 전화번호·보안 표지 제외) + 상부 조명 암
	fitSignCanvas(
		framedSign(
			W,
			"MainSignCase",
			fm + 0.15,
			4.82,
			0.18,
			2.62,
			2.0,
			0.18,
			rgb(44, 42, 46),
			rgb(52, 50, 54),
			{
				{
					text = '<font color="#C8503C">●</font> <font color="#58984C">●</font> <font color="#D69438">●</font>',
					color = WHITE,
					y = 0.18,
					sy = 0.14,
				},
				{
					text = "봄여름",
					color = rgb(240, 236, 228),
					y = 0.5,
					sx = 0.88,
					sy = 0.56,
					thick = 0.032,
				},
				{
					text = "호프 / 레스토랑",
					color = rgb(212, 208, 202),
					y = 0.84,
					sx = 0.84,
					sy = 0.2,
				},
			},
			{ lamps = 2, metalCase = true }
		),
		144
	)
	upperWindow(
		W,
		3.35,
		5.85,
		1.55,
		0.46,
		{ frame = steelFrame, glass = glass, cols = 2, w = 0.06 }
	)
	-- 좌측 영업 안내판(문구 포함 Dress.sign — 무문구 빈 판 제거!)
	fitSignCanvas(
		Dress.sign(W, -5.88, 1.42, 0.18, 0.58, 0.84, rgb(228, 226, 222), {
			{
				text = "봄여름\n호프 · 레스토랑\n영업안내",
				color = INK,
				sy = 0.68,
				thick = 0.018,
			},
		}, { lit = false }),
		112
	)

	-- 북쪽 면(강남1길, +u = 서쪽 모서리, PAIRS2/124 & AUDIT.md Part 3 실측!):
	-- 갈회색 벽돌 + 2층 회색 강철 프레임 일체형 띠창 + 1층 회색 강철 가로창(무문구 적색판 제거!) +
	-- 밝은 석재 기단(pale stone base) 위 갈회색 벽돌 화단·실외기 2대·PBR 관목 5주 + 원형 검은 돌출 간판 2개!
	Dress.box(N, "BrickBelt1", 0, 2.74, 0.15, nw + 0.04, 0.14, 0.04, trimBrick)
	Dress.box(N, "BrickBelt2", 0, TOP - 0.12, 0.04, nw + 0.06, 0.18, 0.08, trimBrick)
	upperWindow(N, 0.0, 5.18, nw - 1.05, 1.62, {
		frame = steelFrame,
		glass = blueGlass,
		cols = 6,
		sill = rgb(166, 164, 160),
	})
	glazing(N, -nh + 0.85, nh - 0.85, 1.08, 2.52, 5, steelFrame, rgb(82, 96, 102), true)
	fitSignCanvas(
		Dress.sign(N, 0.65, 1.82, 0.22, 1.45, 0.56, nil, {
			{ text = "봄여름", color = WHITE, sy = 0.68, stroke = INK, thick = 0.022 },
		}, { lit = false }),
		104
	)
	-- 밝은 석재 기단(pale stone base, N/S/E + 화단 하부) + 갈회색 벽돌 화단(w <= 0.44m, 보도 이격) + 밝은 석재 두겁
	plinth(N, -nh, nh, 0.24, 0.145, paleStone.color)
	plinth(S, -nh, nh, 0.24, 0.145, paleStone.color)
	plinth(E, -wh, wh, 0.24, 0.145, paleStone.color)
	local planW = nw - 0.8
	Dress.box(N, "PlanterStoneBase", 0.0, 0.1, 0.23, planW + 0.06, 0.24, 0.44, paleStone, true)
	Dress.box(N, "BrickPlanter", 0.0, 0.44, 0.23, planW, 0.44, 0.42, redBrick, true)
	Dress.box(N, "PlanterCap", 0.0, 0.68, 0.23, planW + 0.06, 0.07, 0.45, paleStone)
	-- 실측: 실외기 1대는 동쪽(좌) 끝, 1대는 서쪽(우) 모서리 끝에 배치
	acUnit(N, -nh + 1.15, 0.98, 0.06, false)
	acUnit(N, nh - 1.15, 0.98, 0.06, false)
	local shrubKinds: { MeshTemplates.ShrubKind } =
		{ "boxwood", "azalea", "boxwood", "fern", "boxwood" }
	for i = 1, 5 do
		local su = -nh + 2.35 + (i - 1) * ((nw - 4.7) / 4)
		placeFaceShrub(
			N,
			su,
			0.7,
			0.23,
			Vector3.new(1.18, 0.68 + (i % 2) * 0.14, 0.38),
			shrubKinds[i],
			if i % 2 == 0 then rgb(76, 114, 50) else rgb(58, 96, 44),
			"PlanterShrub"
		)
	end
	-- 북서 모서리 대형 원형 검은 돌출 간판 '봄여름'(PAIRS2/124 실측 dia=0.88m!) + 동측 보조 원형 검은 간판 + 주소판 124
	fitSignCanvas(
		roundBlade(N, nh - 0.42, 3.55, 0.88, rgb(28, 30, 34), {
			{
				text = "<b>봄여름</b>",
				color = WHITE,
				y = 0.44,
				sx = 0.78,
				sy = 0.56,
				thick = 0.024,
			},
			{
				text = "호프·레스토랑",
				color = rgb(212, 210, 206),
				y = 0.76,
				sx = 0.72,
				sy = 0.18,
			},
		}),
		124
	)
	fitSignCanvas(
		roundBlade(N, -nh + 2.85, 3.55, 0.56, rgb(28, 30, 34), {
			{ text = "봄여름", color = WHITE, sx = 0.74, sy = 0.58, thick = 0.022 },
		}),
		108
	)
	Dress.plate(N, nh - 0.68, "124")

	-- 남 측면 2층 창 + 남쪽 자주색 어닝 + 배수관
	Dress.awning(S, -1.2, 2.94, 5.4, 0.85, 0.34, maroon)
	downpipe(N, -nh + 0.18, 0.1, TOP - 0.1, 0.16, rgb(56, 52, 50))
	downpipe(S, 0.0, 0.1, TOP - 0.1, 0.16, rgb(56, 52, 50))
	dressSideWalls(b, { 5.18 }, steelFrame, glass, 0, N, W, E)
end

return SouthRoadNorth
