--!strict
-- 강남1길 북측(37·39·45×2·49·55·57) + 88-15·88-21 + 121-5 (9개 주소 키, 10동).
-- 근거: 네이버 거리뷰 2026-04-10 (GXJBwnOgRc·B8I9xO_xb_·O-5_4Dbv6N·7xHh5ACSV4·tuQsgzIeli·
-- L-IGZ5r7d7·VfN3M9Yymf·lImydjSFGp·TqC0JsG3b-·w-NCuSWAis·MjVE5qo7v0·8FmTyFLxte·YMYYb5a5rP·
-- _aPFj9jZTk·afYrq3H7Wt·grkR3cBqcd·tlwaV44JVM·21sbxGoy1w·9k8sCjYwyh·RwwcZV4E0r·yDqQ_Cx5cX·
-- VCG2y6dRai·VTTPpo6yZI·Y84GSjxwzH·DO5d25wAVm·06h_eOIdQp·myscE3fF1y·OW7JjfxTKK·AaP-NFN_DV·
-- UHTfn2S3n4·Zlc_LHdC-S).
-- 전화번호·인물·차량번호·URL·상표 도안은 옮기지 않는다. 파트 예산 절감을 위해 PBR MaterialVariant 를 쓰고
-- 반복 난간은 Dress.weld 로 합친다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal

local Gangnam1North = {}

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

local KEEP_INTERIOR = {
	"^ShopFloor$",
	"^ShopCeiling$",
	"^ShopLining",
	"^CeilingLight",
	"^Shell",
	"^Entrance",
	"^StorefrontCollider",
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

local function stripShellFront(model: Model)
	for _, name in { "ShellFrontPierL", "ShellFrontPierR", "ShellFrontHeader" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p:Destroy()
		end
	end
end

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

-- noSign=true / piloti=true 건물에서도 base=0 및 정면 방향을 정확히 잡는 안전 오픈 래퍼
local function safeOpen(
	model: Model,
	opts: { everything: boolean?, doorAt: number?, noRoofGear: boolean? },
	fallbackDir: Vector3?
): Dress.Building?
	local body = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local pilotiFacing: Vector3? = nil
	if not hasMark and body and body:IsA("BasePart") then
		local bodyBot = (body.Position.Y - body.Size.Y * 0.5) / SPM
		local dir = fallbackDir or body.CFrame.ZVector
		if bodyBot > 1.0 then
			pilotiFacing = dir
		else
			local marker = Instance.new("Part")
			marker.Name = "Storefront_1"
			marker.Anchored = true
			marker.Size = Vector3.new(1, 1, 1)
			local signZ = if body.CFrame.ZVector:Dot(dir) >= 0 then 1 else -1
			marker.CFrame = body.CFrame * CFrame.new(0, 0, signZ * body.Size.Z * 0.5)
			marker.Parent = model
		end
	end
	return Dress.open(model, {
		everything = opts.everything,
		doorAt = opts.doorAt,
		noRoofGear = if opts.noRoofGear ~= nil then opts.noRoofGear else true,
		pilotiFacing = pilotiFacing,
	})
end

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

-- 경량 유리 전면(최소 멀리언으로 파트 절약)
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
	wOff: number?
)
	if u1 - u0 < 0.2 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	local wz = wOff or 0.12
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.12 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, wz + 0.03, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, wz + 0.03, w, 0.055, 0.06, fl)
end

-- 용접 철제 발코니 난간(1파트)
local function julietRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3?,
	wOff: number?,
	railName: string?
)
	local iron: Dress.Look = { color = color or rgb(38, 40, 44), material = METAL }
	local wz = wOff or 0.15
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailPiece", pu, pv, wz, su, sv, 0.038, iron))
	end
	add(u, v0 + 0.03, width, 0.04)
	add(u, v0 + h - 0.03, width, 0.045)
	local posts = math.max(4, math.floor(width / 0.26))
	for i = 0, posts do
		add(u - width / 2 + width * i / posts, v0 + h / 2, 0.025, h)
	end
	local rail = Dress.weld(pieces, railName or "BalconyRail", iron)
	rail.Parent = f.parent
end

-- 1) 강남1길 37 (향나무집): 강남2길 모서리 2층 크림 스터코 + 우측(남, +u) 2.5층 차콜 금속 계단실 탑.
-- 근거: GXJBwnOgRcvHuniX5wWfEA:82 · O-5_4Dbv6N5mSlrn4OEa7A:82 · 7xHh5ACSV4dJt1k2MECFxw:172
Gangnam1North["강남1길 37"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP, TOWER_H = b.W / 2, 6.6, 7.8
	local cream: Dress.Look = { color = rgb(206, 198, 174), family = "painted_concrete" }
	local towerMetal: Dress.Look = { color = rgb(48, 52, 58), family = "metal_panel" }
	local brickBase: Dress.Look = { color = rgb(138, 108, 92), family = "brick_beige" }
	local darkTrim: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	local redAccent = rgb(174, 34, 38)
	local glass = rgb(58, 76, 86)
	local split = h - 2.6

	-- 본체(크림 2층) + 우측 남단 차콜 계단실 탑(7.8m) + 1층 적갈색 벽돌 기단
	Dress.mass(F, "BodyMain", -h, split, 0, TOP, 0, b.D, cream)
	Dress.mass(F, "StairTower", split, h, 0, TOWER_H, -0.18, b.D, towerMetal)
	Dress.box(F, "BaseBrickF", (-h + split) / 2, 0.36, 0.05, split + h, 0.72, 0.1, brickBase)
	Dress.box(F, "CornerPierL", -h + 0.28, 1.65, 0.08, 0.56, 3.3, 0.14, brickBase)
	Dress.box(F, "CornerPierM", -2.55, 1.65, 0.08, 0.52, 3.3, 0.14, brickBase)
	Dress.box(F, "BaseBrickL", 0, 0.55, 0.05, L.width, 1.1, 0.1, brickBase)

	-- 1층 향나무집 전면(빨간 어닝 띠 + 흰 간판 + 유리창, 로고·전화번호 제외)
	glazing(F, -h + 0.58, -2.84, 0.72, 2.48, 2, INK, rgb(42, 46, 50), true)
	glazing(F, -2.26, split - 0.35, 0.12, 2.48, 3, INK, rgb(38, 42, 46), true)
	Dress.box(F, "RedValanceL", (-h + 0.55 - 2.8) / 2, 2.58, 0.22, 2.8, 0.18, 0.32, {
		color = redAccent,
		material = Enum.Material.Fabric,
	})
	Dress.box(F, "RedValanceM", (-2.26 + split - 0.35) / 2, 2.58, 0.22, 5.4, 0.22, 0.32, {
		color = redAccent,
		material = Enum.Material.Fabric,
	})
	Dress.sign(F, (-2.26 + split - 0.35) / 2, 3.22, 0.2, 5.2, 1.02, WHITE, {
		{ text = "향나무집", color = INK, y = 0.44, sy = 0.54, thick = 0.03 },
		{
			text = "들깨수제비 · 칼국수 · 국밥 전문점",
			color = rgb(68, 66, 64),
			y = 0.82,
			sy = 0.2,
		},
	})
	-- 우측 계단실 탑 출입문 + 창 2개
	Dress.box(F, "TowerDoor", (split + h) / 2, 1.24, 0.22, 1.45, 2.38, 0.04, {
		color = rgb(36, 40, 44),
		reflect = 0.14,
	})
	Dress.window(
		F,
		(split + h) / 2,
		4.5,
		1.35,
		1.15,
		{ frame = INK, glass = glass, cols = 1, w = 0.18 }
	)
	Dress.window(
		F,
		(split + h) / 2,
		6.45,
		1.35,
		1.15,
		{ frame = INK, glass = glass, cols = 1, w = 0.18 }
	)

	-- 2층 좌측 발코니 + 검정 철제 난간 + 중앙 창
	Dress.window(F, -4.15, 5.15, 2.1, 1.7, { frame = INK, glass = glass, cols = 2 })
	julietRail(F, -4.15, 4.35, 2.35, 0.88, INK)
	Dress.window(F, -0.35, 5.15, 2.2, 1.25, { frame = INK, glass = glass, cols = 2 })

	-- 북측면(강남2길, L): 우측(+u, 서쪽) 쇼윈도 + 소형 향나무집 간판 + 2층 창
	glazing(L, 0.4, L.width / 2 - 0.55, 1.05, 2.48, 3, INK, rgb(42, 46, 50), true)
	Dress.sign(L, L.width / 2 - 1.35, 3.16, 0.18, 2.0, 0.68, WHITE, {
		{ text = "향나무집", color = INK, sy = 0.64, thick = 0.025 },
	})
	Dress.window(L, 1.8, 5.15, 1.9, 1.2, { frame = INK, glass = glass, cols = 2 })
	Dress.window(R, 0, 5.15, 1.8, 1.2, { frame = INK, glass = glass, cols = 2 })

	-- 단차 지붕 코핑 + 주소판 37
	Dress.box(
		F,
		"MainCoping",
		(-h + split) / 2,
		TOP + 0.12,
		-b.D / 2,
		split + h + 0.16,
		0.24,
		b.D + 0.16,
		darkTrim
	)
	Dress.box(
		F,
		"TowerCoping",
		(split + h) / 2,
		TOWER_H + 0.12,
		-b.D / 2 + 0.09,
		h - split + 0.16,
		0.24,
		b.D + 0.34,
		darkTrim
	)
	Dress.plate(F, split - 0.15, "37")
end

-- 2) 강남1길 39 (등대 회초밥): 강남3길 모서리 회색 화강석 3층 + 남서 45° 모깎기 + 좌측(북) 3층 커튼월 계단실.
-- 근거: tuQsgzIeliRgpnmdxFXqag:82 · L-IGZ5r7d70SK9Lq15-ayQ:82 · VfN3M9Yymf7HjFCGPmSsFA:352
Gangnam1North["강남1길 39"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, rh, TOP = b.W / 2, R.width / 2, 10.4
	local stone: Dress.Look = { color = rgb(146, 150, 154), family = "granite_panel" }
	local trimBand: Dress.Look = { color = rgb(118, 122, 128), family = "granite_panel" }
	local signCream = rgb(236, 232, 212)
	local seaBlue = rgb(36, 102, 178)
	local frame, glass = WHITE, rgb(56, 78, 92)
	local cut = 2.2

	-- 남서 모서리(-u of R = +u of F)를 45도 깎은 본체 + 층간 수평 몰딩
	local sw = Dress.cutMass(R, "Body", -rh, rh, 0, TOP, b.W, cut, stone)
	for _, bv in { 3.55, 6.95 } do
		Dress.box(F, "BandF", -cut / 2, bv, 0.05, b.W - cut, 0.16, 0.1, trimBand)
		Dress.box(R, "BandR", cut / 2, bv, 0.05, R.width - cut, 0.16, 0.1, trimBand)
		Dress.box(sw, "BandSW", 0, bv, 0.05, sw.width, 0.16, 0.1, trimBand)
	end

	-- 좌측(북, -u) 3층 유리 커튼월 계단실 + 1층 현관
	Dress.box(F, "StairBay", -h + 1.32, 6.75, 0.06, 2.35, 6.8, 0.08, {
		color = rgb(48, 72, 84),
		reflect = 0.24,
	})
	for _, mv in { 3.5, 5.2, 6.9, 8.6 } do
		Dress.box(F, "StairBar", -h + 1.32, mv, 0.11, 2.4, 0.08, 0.06, {
			color = rgb(44, 48, 54),
			material = METAL,
		})
	end
	Dress.box(F, "StairEntry", -h + 1.32, 1.32, 0.06, 2.15, 2.55, 0.05, {
		color = rgb(36, 40, 44),
		reflect = 0.14,
	})

	-- 1층 등대 회초밥 전면(서면·남서 모깎기면·남면 감싸기, 전화번호·등대 그림 제외)
	glazing(F, -h + 2.75, h - cut - 0.2, 0.12, 2.48, 3, INK, rgb(42, 62, 86), true)
	Dress.box(
		F,
		"SeaBandF",
		(-h + 2.75 + h - cut - 0.2) / 2,
		1.05,
		0.16,
		b.W - cut - 3.1,
		1.45,
		0.02,
		{
			color = seaBlue,
		}
	)
	glazing(sw, -sw.width / 2 + 0.2, sw.width / 2 - 0.2, 0.12, 2.48, 2, INK, rgb(42, 62, 86), true)
	Dress.box(sw, "SeaBandSW", 0, 1.05, 0.16, sw.width - 0.45, 1.45, 0.02, { color = seaBlue })
	Dress.sign(F, (-h + 2.75 + h - cut) / 2, 3.04, 0.24, b.W - cut - 2.65, 0.94, signCream, {
		{
			text = '<font color="#1A4FA0">등대</font> <font color="#C82828">회</font><font color="#1C3468">초밥</font>',
			color = INK,
			sy = 0.66,
			thick = 0.03,
		},
	})
	Dress.sign(sw, 0, 3.04, 0.24, sw.width - 0.1, 0.94, signCream, {
		{
			text = '<font color="#1A4FA0">등대</font> <font color="#C82828">회</font><font color="#1C3468">초밥</font>',
			color = INK,
			sy = 0.56,
			thick = 0.025,
		},
	})
	Dress.sign(R, -rh + cut + 1.55, 3.04, 0.24, 3.1, 0.94, signCream, {
		{
			text = '<font color="#1A4FA0">등대</font> <font color="#C82828">회</font><font color="#1C3468">초밥</font>',
			color = INK,
			sy = 0.58,
			thick = 0.025,
		},
	})
	-- 남서 모서리 세로 돌출 간판('등대 회초밥', 전화번호 제외)
	Dress.blade(R, -rh + cut + 0.15, 6.2, 0.54, 3.4, signCream, {
		{
			text = '<font color="#1A4FA0">등\n대</font>\n<font color="#C82828">회</font>\n<font color="#1C3468">초\n밥</font>',
			color = INK,
			sy = 0.88,
			thick = 0.02,
		},
	})
	-- 남면(강남3길) 동쪽 1층 창 + 실외기 2기
	Dress.window(R, 1.5, 1.65, 3.0, 1.35, { frame = WHITE, glass = seaBlue, cols = 3 })
	for _, au in { 0.8, 2.1 } do
		Dress.box(R, "ACUnit", au, 0.42, 0.26, 0.78, 0.62, 0.34, {
			color = rgb(216, 218, 216),
			material = METAL,
		})
	end

	-- 2~3층 창문(서면 2열 + 모깎기면 1열 + 남면 2열)
	for _, v in { 5.2, 8.5 } do
		Dress.window(F, -1.75, v, 1.9, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(F, 2.05, v, 2.0, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(sw, 0, v, 1.35, 1.35, { frame = frame, glass = glass, cols = 1 })
		Dress.window(R, -0.8, v, 2.1, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(R, 2.8, v, 2.0, 1.35, { frame = frame, glass = glass, cols = 2 })
		Dress.window(L, 0, v, 2.0, 1.3, { frame = frame, glass = glass, cols = 2 })
	end
	-- 옥상 모깎기 코핑 + 주소판 39
	Dress.cutMass(R, "RoofCap", -rh, rh, TOP, TOP + 0.36, b.W, cut, stone)
	Dress.plate(F, -h + 2.75, "39")
end

-- 3+4) 강남1길 45 (중복 이름 2동: vw-055-047335 북측 + vw-054-016357 남측).
-- 실물(lImydjSFGp·TqC0JsG3b-·VfN3M9Yymf·w-NCuSWAis)에서는 옛 단층 주택이 철거된 잔디 공터이며,
-- 북측 필지(vw-055) 북동쪽에만 도로명주소명판 '45'가 붙은 회색 컨테이너(현장 사무실)가 놓여 있고
-- 남측 필지(vw-054) 도로변 안쪽에는 검은 분리수거함 울타리와 녹색 수거통 3개가 놓여 있다.
local function buildContainer45North(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	local grassPad: Dress.Look = { color = rgb(98, 116, 64), material = Enum.Material.Grass }
	local containerLook: Dress.Look = { color = rgb(118, 124, 132), family = "metal_panel" }
	local trimSteel: Dress.Look = { color = rgb(78, 84, 92), material = METAL }

	-- 필지 바닥 잔디/흙 패드(지표면 밀착, 인도 침범 0)
	Dress.mass(F, "LotGround", -h + 0.1, h - 0.1, 0, 0.08, 0.15, b.D - 0.1, grassPad)
	-- 북동쪽 회색 컨테이너 본체 (u: -3.7..-0.65, d: 3.1..8.9, 높이 2.65m)
	local cu0, cu1, cd0, cd1, ch = -3.7, -0.65, 3.1, 8.9, 2.65
	Dress.mass(F, "ContainerBody", cu0, cu1, 0.08, ch, cd0, cd1, containerLook)
	Dress.box(
		F,
		"ContainerRoof",
		(cu0 + cu1) / 2,
		ch + 0.07,
		-(cd0 + cd1) / 2,
		cu1 - cu0 + 0.12,
		0.14,
		cd1 - cd0 + 0.12,
		trimSteel
	)
	-- 컨테이너 북측(강남3길 쪽) 방범창 + 철제 출입문 + 서북 모서리 주소판 '45'
	local L = b.left
	local northInset = h + cu0
	local cMidD = b.D / 2 - (cd0 + cd1) / 2
	Dress.window(L, cMidD - 0.9, 1.55, 1.35, 0.9, {
		frame = rgb(196, 200, 204),
		glass = rgb(54, 68, 76),
		cols = 2,
		w = -northInset,
	})
	Dress.box(L, "ContainerDoor", cMidD + 1.4, 1.15, -northInset + 0.03, 0.95, 2.05, 0.05, {
		color = rgb(96, 102, 110),
		material = METAL,
	})
	Dress.sign(F, cu0 + 0.25, 1.85, -cd0 + 0.06, 0.32, 0.32, rgb(28, 58, 104), {
		{ text = "45", color = WHITE },
	}, { lit = false })
	-- 서쪽 도로변 낮은 경계 말뚝(용접 1파트)
	local posts: { BasePart } = {}
	for i = 0, 4 do
		local pu = -h + 0.5 + (b.W - 1.0) * i / 4
		table.insert(posts, Dress.box(F, "Post", pu, 0.48, -0.35, 0.06, 0.92, 0.06, trimSteel))
	end
	table.insert(posts, Dress.box(F, "Rail", 0, 0.78, -0.35, b.W - 0.9, 0.03, 0.03, trimSteel))
	local fence = Dress.weld(posts, "LotFence", trimSteel)
	fence.Parent = F.parent
end

local function buildLot45South(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	local grassPad: Dress.Look = { color = rgb(98, 116, 64), material = Enum.Material.Grass }
	local binBox: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	local greenBin: Dress.Look = { color = rgb(52, 82, 58), material = Enum.Material.SmoothPlastic }

	Dress.mass(F, "LotGround", -h + 0.1, h - 0.1, 0, 0.08, 0.15, b.D - 0.1, grassPad)
	-- 서쪽 안쪽 검은 분리수거함 보관대 + 녹색 수거통 3개(필지 내부 d>=0.45 배치)
	Dress.box(F, "WasteEnclosure", -0.65, 0.52, -0.85, 2.2, 0.96, 0.72, binBox, true)
	for i = 0, 2 do
		Dress.box(F, "RecycleBin", 0.85 + i * 0.42, 0.42, -0.78, 0.34, 0.76, 0.36, greenBin, true)
	end
end

local function isSouthLot45(m: Model): boolean
	if m:GetAttribute("blockId") == "vw-054-016357" then
		return true
	end
	local body = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor")
	if body and body:IsA("BasePart") then
		return math.min(body.Size.X, body.Size.Z) / SPM < 5.5 -- 4.0m 남측 vs 8.1m 북측
	end
	return false
end

Gangnam1North["강남1길 45"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 45"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		if isSouthLot45(target) then
			buildLot45South(target)
		else
			buildContainer45North(target)
		end
	end
end

-- 5) 강남1길 49 (헤븐트리 바스 & 키친 · 푸르넷): 강남4길 모서리 3층.
-- 1층 연회색 판석 + 넓은 쇼윈도, 2~3층 올리브-연두 드라이비트 + 남측 발코니/계단 입구 + 옥상 펜트하우스.
-- 근거: MjVE5qo7v0dj4XJ_SZjUBA:82 · 8FmTyFLxteqEXf1B-0IZSQ:82 · YMYYb5a5rPMMt4oZgVrbxA:352
Gangnam1North["강남1길 49"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-1, 0, 0))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, rh, TOP = b.W / 2, R.width / 2, 10.2
	local stone1F: Dress.Look = { color = rgb(176, 178, 180), family = "granite_panel" }
	local olive: Dress.Look = { color = rgb(156, 162, 108), family = "dryvit" }
	local darkTrim: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	local glass = rgb(52, 68, 76)

	-- 1층 회색 석재 + 2~3층 올리브 드라이비트 + 돌출 평지붕 처마 + 옥상 후퇴 펜트하우스
	Dress.mass(F, "Body1F", -h, h, 0, 3.6, 0, b.D, stone1F)
	Dress.mass(F, "BodyUpper", -h, h, 3.6, TOP, 0, b.D, olive)
	Dress.box(F, "RoofOverhang", 0, TOP + 0.14, -b.D / 2, b.W + 0.5, 0.28, b.D + 0.5, olive)
	Dress.box(F, "RoofEdge", 0, TOP + 0.29, -b.D / 2, b.W + 0.56, 0.08, b.D + 0.56, darkTrim)
	Dress.mass(F, "Penthouse", -h + 0.4, 1.4, TOP + 0.28, TOP + 2.35, 3.2, b.D - 0.5, olive)
	julietRail(F, 0, TOP + 0.32, b.W - 0.6, 0.85, INK, 0.08, "RoofLattice")

	-- 서면(강남1길, F): 1층 긴 가로 쇼윈도 + '헤븐트리 바스 & 키친' 간판(로고·전화번호 제외)
	glazing(F, -5.5, 3.8, 1.05, 2.88, 4, INK, rgb(186, 194, 192), true)
	Dress.window(F, 5.25, 1.4, 0.95, 0.55, { frame = INK, glass = glass, cols = 1 })
	Dress.sign(F, -0.4, 3.3, 0.18, 6.4, 0.58, nil, {
		{
			text = "헤븐트리 바스 &amp; 키친",
			color = rgb(52, 48, 56),
			sy = 0.72,
			thick = 0.025,
		},
	})
	-- 2~3층 비대칭 창(서면)
	Dress.window(F, -5.7, 5.2, 1.1, 1.15, { frame = INK, glass = glass, cols = 1 })
	Dress.window(F, -1.6, 5.2, 1.45, 1.25, { frame = INK, glass = glass, cols = 2 })
	Dress.window(F, 3.4, 5.2, 1.15, 1.25, { frame = INK, glass = glass, cols = 1 })
	Dress.window(F, -1.6, 8.45, 1.45, 1.25, { frame = INK, glass = glass, cols = 2 })
	Dress.window(F, -2.6, 11.2, 1.1, 0.9, { frame = INK, glass = glass, cols = 1, w = -3.2 })

	-- 남면(강남4길, R): 1층 입구 쇼윈도 + 흰 간판('헤븐트리 바스 & 키친') + 2층 발코니 난간 + '명품 푸르넷 & 전과목'
	glazing(R, -rh + 0.45, rh - 0.45, 0.12, 2.65, 4, INK, rgb(42, 48, 52), true)
	Dress.box(R, "SouthSteps", -1.6, 0.22, 0.24, 3.6, 0.44, 0.46, stone1F, true)
	Dress.sign(R, -1.6, 3.22, 0.22, 5.6, 0.88, WHITE, {
		{
			text = "헤븐트리 바스 &amp; 키친",
			color = rgb(44, 46, 52),
			y = 0.46,
			sy = 0.5,
			thick = 0.025,
		},
		{ text = "욕실전문점", color = rgb(92, 94, 98), y = 0.82, sy = 0.2 },
	})
	for _, lv in { 5.2, 8.4 } do
		Dress.window(R, -1.2, lv, 6.4, 1.55, { frame = INK, glass = glass, cols = 4 })
		julietRail(R, -1.2, lv - 0.85, 6.8, 0.92, INK)
	end
	Dress.box(R, "PurunetBand", -1.2, 6.62, 0.16, 6.8, 0.68, 0.12, { color = rgb(62, 54, 44) })
	Dress.sign(R, -1.2, 6.62, 0.24, 6.4, 0.58, nil, {
		{
			text = '<font color="#D85838">명품</font> <font color="#48A8D8">푸르넷</font> <font color="#E6C642">&amp;</font> <font color="#D85838">전과목</font>',
			color = WHITE,
			sy = 0.72,
			thick = 0.025,
		},
	})
	Dress.window(L, 0, 5.2, 1.6, 1.2, { frame = INK, glass = glass, cols = 2 })
	Dress.window(L, 0, 8.4, 1.6, 1.2, { frame = INK, glass = glass, cols = 2 })
	Dress.plate(R, -rh + 0.45, "49")
end

-- 6) 강남1길 55 (라온. · 세종 공인중개사 사무소): 강남4길 남쪽 모서리 회색 화강석 3층(실내 office 보존!).
-- 좌측(북) 라온. 흑백 줄무늬 어닝 + 빨간 문틀, 중앙 파란 간판 '세종 공인중개사 사무소', 우측 노란 보드 + 청록 계단실 통유리.
-- 근거: afYrq3H7Wt5xqfLWijuf_A:82 · grkR3cBqcdrrq_RCopeUzg:82 · _aPFj9jZTk1VBeNFp5bUPw:82 · YMYYb5a5rPMMt4oZgVrbxA:172
Gangnam1North["강남1길 55"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 1.8 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.4
	local stone: Dress.Look = { color = rgb(194, 196, 200), family = "granite_panel" }
	local blueSign = rgb(24, 62, 164)
	local yellowSign = rgb(228, 196, 38)
	local redFrame = rgb(192, 34, 38)
	local blueGlass = rgb(44, 108, 134)
	local door = b.doorU or 1.8
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, 3.4, stone)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.35, u1 = -3.6, v0 = 0.06, v1 = 2.48 },
		{ u0 = -3.25, u1 = door - 0.95, v0 = 0.06, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.25, v0 = 0.06, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2, f.width / 2, 0, 3.4, 0.1, stone)
	end

	-- 1층 좌측 라온.(빨간 창틀 + 흑백 줄무늬 어닝) + 중앙 세종 공인중개사 사무소(파란 간판, 인물·전화번호 제외)
	glazing(F, -h + 0.35, -3.6, 0.06, 2.48, 3, redFrame, rgb(44, 42, 44), false)
	Dress.awning(F, -5.7, 3.08, 4.4, 0.72, 0.42, WHITE)
	local stripes: { BasePart } = {}
	for i = 0, 6 do
		local su = -7.65 + i * 0.65
		table.insert(
			stripes,
			Dress.box(F, "AwStripe", su, 2.53, 0.745, 0.28, 0.29, 0.015, { color = INK })
		)
	end
	local stripeU = Dress.weld(stripes, "AwningStripes", { color = INK })
	stripeU.Parent = F.parent
	Dress.sign(F, -7.25, 2.1, 0.2, 0.75, 0.75, rgb(32, 34, 38), {
		{ text = "라\n온", color = WHITE, sy = 0.78, thick = 0.02 },
	})
	Dress.blade(L, L.width / 2 - 0.25, 2.55, 0.48, 0.56, rgb(32, 34, 38), {
		{ text = "라온", color = WHITE, sy = 0.66 },
	})
	Dress.awning(L, L.width / 2 - 1.55, 3.08, 2.9, 0.65, 0.42, rgb(42, 44, 48))

	glazing(F, -3.25, door - 0.95, 0.06, 2.48, 2, INK, rgb(56, 78, 102), false)
	glazing(F, door + 0.95, r1 - 0.25, 0.06, 2.48, 1, INK, rgb(56, 78, 102), false)
	Dress.sign(F, 0.3, 3.08, 0.24, 7.2, 0.92, blueSign, {
		{ text = "세종 공인중개사 사무소", color = WHITE, sy = 0.58, thick = 0.025 },
	})
	-- 우측 노란 빈 보드(전화번호 제외) + 계단실 입구 + 주소판 55
	Dress.box(F, "YellowFascia", 5.85, 3.08, 0.22, 3.7, 0.92, 0.14, { color = yellowSign })
	Dress.box(F, "StairDoor", 5.85, 1.26, 0.12, 2.1, 2.42, 0.05, {
		color = rgb(36, 40, 44),
		reflect = 0.14,
	})

	-- 2층 와이드 청록 커튼월 리본창 + 우측 2~3층 수직 계단실 통유리 + 3층 흰 창문
	Dress.window(F, -1.8, 5.25, 11.4, 1.85, { frame = INK, glass = blueGlass, cols = 6 })
	Dress.window(
		L,
		L.width / 2 - 1.55,
		5.25,
		2.8,
		1.85,
		{ frame = INK, glass = blueGlass, cols = 2 }
	)
	Dress.box(F, "StairGlass", 5.85, 6.95, 0.06, 1.65, 6.5, 0.05, {
		color = blueGlass,
		reflect = 0.24,
	})
	Dress.window(F, -5.4, 8.5, 1.7, 1.35, { frame = WHITE, glass = rgb(58, 86, 98), cols = 2 })
	Dress.window(F, -1.2, 8.5, 2.9, 1.35, { frame = WHITE, glass = rgb(58, 86, 98), cols = 3 })
	Dress.window(F, 2.5, 8.5, 1.8, 1.35, { frame = WHITE, glass = rgb(58, 86, 98), cols = 2 })
	Dress.window(L, -2.0, 5.2, 2.0, 1.35, { frame = WHITE, glass = rgb(58, 86, 98), cols = 2 })
	Dress.window(L, -2.0, 8.5, 2.0, 1.35, { frame = WHITE, glass = rgb(58, 86, 98), cols = 2 })
	Dress.parapet(b, TOP, 0.42, stone, rgb(58, 62, 68))
	Dress.plate(F, h - 0.4, "55")
end

-- 7) 강남1길 57 (비어오크 BEER OAK): 강남5길 사거리 모서리 회색 화강석 3층(실내 restaurant 보존!).
-- 좌측(북) 청록 계단실 통유리, 남서 45° 모깎기, 1층 검은 프레임 쇼윈도 + 빨간 채널글자 '비어오크', 2층 리본창, 3층 은색 발코니 난간.
-- 근거: tlwaV44JVMkiPqcfpkSOcQ:82 · grkR3cBqcdrrq_RCopeUzg:82 · 21sbxGoy1wHcvtMTRqty3A:82 · 9k8sCjYwyhpzvYvWK-TkoA:352
Gangnam1North["강남1길 57"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 1.6 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, rh, TOP = b.W / 2, R.width / 2, 10.4
	local stone: Dress.Look = { color = rgb(196, 198, 202), family = "granite_panel" }
	local darkCap: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local tealGlass = rgb(58, 118, 126)
	local redSign = rgb(196, 36, 40)
	local door = b.doorU or 1.6
	clearDoorAisle(model, F, door)
	local r0, r1 = roomSpanU(b)
	-- r0=-6.8, r1=+5.2 -> 남서 1.6m(r1..h)에 1.5m 모깎기 필러(ShopFloor 무침범!)
	local fillerW = math.max(0.2, h - r1)
	local cut = math.min(1.5, math.max(0.2, fillerW - 0.05))
	local sw1F = Dress.cutMass(R, "FillerE", -rh, rh, 0, 3.4, fillerW, cut, stone)
	local swUp = Dress.cutMass(R, "UpperBody", -rh, rh, 3.4, TOP, b.W, cut, stone)

	Dress.wall(F, "Front1F", -h, r1, 0, 3.4, 0.14, stone, {
		{ u0 = -3.7, u1 = door - 0.95, v0 = 0.06, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = r1 - 0.15, v0 = 0.06, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, stone)
	Dress.wall(L, "Side1FL", -L.width / 2, L.width / 2, 0, 3.4, 0.1, stone)
	Dress.wall(B, "Side1FB", -B.width / 2, B.width / 2, 0, 3.4, 0.1, stone)

	-- 좌측(북, -u) 수직 청록 계단실 통유리 + 1층 계단 출입문
	Dress.box(F, "StairGlass", -h + 1.45, 6.9, 0.06, 2.05, 6.4, 0.05, {
		color = tealGlass,
		reflect = 0.24,
	})
	Dress.box(F, "StairDoor", -h + 1.45, 1.26, 0.12, 1.85, 2.42, 0.05, {
		color = rgb(36, 40, 44),
		reflect = 0.14,
	})

	-- 1층 비어오크 전면(서면 통과 유리 + 남서 모깎기면 + 남면 '비어오크' 빨간 입체간판, 전화번호·로고 제외)
	glazing(F, -3.7, door - 0.95, 0.06, 2.48, 2, INK, rgb(32, 34, 38), false)
	glazing(F, door + 0.95, r1 - 0.15, 0.06, 2.48, 2, INK, rgb(32, 34, 38), false)
	Dress.sign(F, -1.5, 1.12, 0.17, 2.2, 0.42, nil, {
		{ text = "BEER  OAK", color = WHITE, sy = 0.62, thick = 0.02 },
	})
	glazing(R, -rh + cut + 0.2, rh - 1.1, 0.08, 2.48, 4, INK, rgb(34, 36, 40), true)
	Dress.sign(R, 0.4, 3.04, 0.24, 5.2, 0.88, nil, {
		{ text = "비 어 오 크", color = redSign, sy = 0.78, stroke = WHITE, thick = 0.04 },
	})
	Dress.sign(sw1F, 0, 3.04, 0.22, sw1F.width - 0.1, 0.72, nil, {
		{ text = "비어오크", color = redSign, sy = 0.66, stroke = WHITE, thick = 0.035 },
	})
	Dress.sign(R, 0.4, 1.12, 0.17, 2.4, 0.42, nil, {
		{ text = "BEER  OAK", color = WHITE, sy = 0.6, thick = 0.02 },
	})

	-- 2층 연속 청록 리본창(서·남서·남) + 3층 창 및 은색 줄리엣 발코니 난간
	Dress.window(
		F,
		0.75,
		5.15,
		8.6,
		1.55,
		{ frame = rgb(212, 216, 218), glass = tealGlass, cols = 5 }
	)
	Dress.window(
		swUp,
		0,
		5.15,
		swUp.width - 0.25,
		1.55,
		{ frame = rgb(212, 216, 218), glass = tealGlass, cols = 1 }
	)
	Dress.window(
		R,
		cut / 2,
		5.15,
		R.width - cut - 1.2,
		1.55,
		{ frame = rgb(212, 216, 218), glass = tealGlass, cols = 5 }
	)
	Dress.window(F, 0.75, 8.45, 8.4, 1.45, { frame = WHITE, glass = rgb(62, 92, 102), cols = 5 })
	julietRail(F, 3.0, 7.65, 2.55, 0.85, rgb(176, 180, 184))
	Dress.window(
		R,
		cut / 2,
		8.45,
		R.width - cut - 1.4,
		1.45,
		{ frame = WHITE, glass = rgb(62, 92, 102), cols = 4 }
	)

	-- 옥상 모깎기 검은 코핑 띠 + 주소판 57
	Dress.cutMass(R, "RoofCap", -rh, rh, TOP, TOP + 0.44, b.W, cut, darkCap)
	Dress.plate(F, -4.05, "57")
end

-- 8) 강남1길 88-15 (스터디카페 합격 · Kim & English): 북향 3층 1층 개방 필로티 + 우측(서,+u) 돌출 차콜 금속 계단실 탑.
-- 근거: RwwcZV4E0rhJyZpxlEQnIQ:172 · yDqQ_Cx5cXv0fg2w1pDjzQ:172 · VCG2y6dRai1s7AOF00qrDg:172
Gangnam1North["강남1길 88-15"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(0, 0, -1))
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(186, 188, 192), family = "granite_panel" }
	local darkStone: Dress.Look = { color = rgb(58, 62, 68), family = "slate_stone" }
	local charcoal: Dress.Look = { color = rgb(46, 50, 56), family = "metal_panel" }
	local paver: Dress.Look = { color = rgb(138, 78, 66), family = "paving_block" }
	local glass = rgb(56, 78, 92)
	local split = h - 2.75 -- 좌/중앙 필로티·석재 구간(-h..+2.15) vs 우측 차콜 탑(+2.15..+h)

	-- 좌/중앙 2~3층 본체 + 우측 전고 차콜 금속 계단실 탑(0.35m 돌출)
	Dress.mass(F, "UpperBody", -h, split, 3.3, TOP, 0, b.D, stone)
	Dress.mass(F, "CharcoalTower", split, h, 0, TOP + 0.35, -0.35, b.D, charcoal)
	-- 1층 개방 필로티: 좌측 기둥 + 상단 어두운 석재 보 + 적갈색 보도블록 바닥 + LobbyCore(3.6..b.D)
	Dress.box(F, "PilotiPierL", -h + 0.32, 1.65, -0.32, 0.64, 3.3, 0.64, darkStone, true)
	Dress.box(F, "PilotiHeader", (-h + split) / 2, 3.12, -0.25, split + h, 0.56, 0.56, darkStone)
	Dress.box(
		F,
		"PilotiFloor",
		(-h + split) / 2,
		0.04,
		-1.8,
		split + h - 0.1,
		0.08,
		3.6,
		paver,
		true
	)
	Dress.mass(F, "LobbyCore", -h + 0.1, split, 0, 3.3, 3.6, b.D, darkStone)
	-- 필로티 안쪽 로비 유리 + 밀착 간판('The Premium Study Cafe 합격', w=-3.50 유리 앞!)
	glazing(F, -h + 0.85, split - 0.35, 0.1, 2.55, 3, INK, rgb(32, 36, 40), true, -3.56)
	Dress.sign(F, (-h + 0.85 + split - 0.35) / 2, 1.92, -3.48, 4.6, 0.56, nil, {
		{ text = "The Premium Study Cafe  합격", color = WHITE, sy = 0.68, thick = 0.02 },
	})

	-- 2층 '초등 중등 영어전문 / Kim & English'(전화번호 제외) + 3층 넓은 창
	Dress.window(
		F,
		(-h + split) / 2,
		5.25,
		5.4,
		1.4,
		{ frame = INK, glass = rgb(72, 82, 90), cols = 3 }
	)
	Dress.sign(F, (-h + split) / 2, 5.55, 0.18, 4.2, 0.52, rgb(52, 54, 58), {
		{ text = "초등  중등  영어전문", color = WHITE, sy = 0.68, thick = 0.02 },
	})
	Dress.sign(F, (-h + split) / 2, 4.98, 0.18, 4.2, 0.44, rgb(66, 68, 72), {
		{ text = "Kim &amp; English", color = WHITE, sy = 0.68 },
	})
	Dress.window(
		F,
		(-h + split) / 2,
		8.6,
		5.4,
		1.55,
		{ frame = INK, glass = rgb(146, 158, 168), cols = 3 }
	)

	-- 우측 차콜 탑: 세로 간판 2줄('스터디카페 합격' / '킴앤잉글리쉬 영어') + 측면 창
	Dress.sign(F, split + 0.82, 6.9, 0.42, 0.92, 4.8, nil, {
		{ text = "스\n터\n디\n카\n페\n합\n격", color = WHITE, sy = 0.92, thick = 0.025 },
	})
	Dress.sign(F, split + 1.95, 6.9, 0.42, 0.92, 4.8, nil, {
		{
			text = "킴\n앤\n잉\n글\n리\n쉬\n영\n어",
			color = WHITE,
			sy = 0.92,
			thick = 0.025,
		},
	})
	Dress.window(L, 0, 5.3, 2.2, 1.35, { frame = INK, glass = glass, cols = 2 })
	Dress.window(L, 0, 8.6, 2.2, 1.35, { frame = INK, glass = glass, cols = 2 })
	Dress.window(R, 0, 5.3, 2.2, 1.35, { frame = INK, glass = glass, cols = 2 })
	-- 단차 옥상 파라펫 + 코핑
	local cope: Dress.Look = { color = rgb(44, 48, 54), material = METAL }
	Dress.box(F, "ParapetF", (-h + split) / 2, TOP + 0.2, -0.1, split + h, 0.4, 0.2, stone, true)
	Dress.box(
		F,
		"ParapetB",
		(-h + split) / 2,
		TOP + 0.2,
		-b.D + 0.1,
		split + h,
		0.4,
		0.2,
		stone,
		true
	)
	Dress.box(L, "ParapetL", 0, TOP + 0.2, -0.1, L.width - 0.4, 0.4, 0.2, stone, true)
	Dress.box(F, "CopingF", (-h + split) / 2, TOP + 0.44, -0.1, split + h + 0.06, 0.08, 0.3, cope)
	Dress.box(
		F,
		"TowerCap",
		(split + h) / 2,
		TOP + 0.4,
		-b.D / 2 + 0.175,
		h - split + 0.08,
		0.1,
		b.D + 0.42,
		cope
	)
	Dress.plate(F, -h + 0.32, "88-15")
end

-- 9) 강남1길 88-21 (강남분식): 북향 단층 차콜 세로골 금속패널 + 정면 박공 흑색 지붕(실내 snack 보존!).
-- facing="north" 이므로 |doorAt|>=2.4 (ShopSeat ±0.8 회피) 및 [r0+1.05, r1-1.05] 내부 준수 -> doorAt = 2.5.
-- 근거: VTTPpo6yZIk_p2HFNOuj5g:172 · Y84GSjxwzHCSl3XAQSAEKA:172 · DO5d25wAVmXyeMzpfUQN5g:172
Gangnam1North["강남1길 88-21"] = function(model: Model)
	local b = safeOpen(model, { doorAt = 2.5 })
	if not b then
		return
	end
	stripExtra(model)
	stripShellFront(model)
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, EAVE, RISE = b.W / 2, 3.4, 1.45
	local darkMetal: Dress.Look = { color = rgb(40, 42, 46), family = "metal_panel" }
	local roofDark: Dress.Look = { color = rgb(36, 38, 42), family = "roof_metal" }
	local whiteTrim: Dress.Look = { color = WHITE, material = METAL }
	local redSign = rgb(194, 34, 42)
	local door = b.doorU or 2.5
	clearDoorAisle(model, F, door)
	local r0, r1 = sealRoomFillers(b, EAVE, darkMetal)

	-- 1층 실내(ShopFloor) 기준 외벽(ShellSide/ShellBack 0.2m 까지 외장 덮음)
	Dress.wall(F, "Front1F", -h - 0.22, h + 0.22, 0, EAVE, 0.18, darkMetal, {
		{ u0 = -1.1, u1 = door - 0.95, v0 = 0.06, v1 = 2.48 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 0.95, u1 = h - 0.35, v0 = 0.06, v1 = 2.48 },
	})
	addFrontColliders(F, r0, r1, door, 2.52, darkMetal)
	for _, f in { L, R, B } do
		Dress.wall(f, "Side1F", -f.width / 2 - 0.22, f.width / 2 + 0.22, 0, EAVE, 0.24, darkMetal)
	end
	-- 정면(북) 박공지붕 + 양측 처마 흰 트림
	Dress.gable(F, "GableF", EAVE, b.W + 0.44, RISE, 0.24, darkMetal)
	Dress.gable(B, "GableB", EAVE, b.W + 0.44, RISE, 0.24, darkMetal)
	Dress.pitched(F, b.W + 0.44, b.D + 0.44, EAVE, RISE, 0.35, roofDark)
	Dress.box(L, "EaveTrimL", 0, EAVE - 0.04, 0.26, L.width + 0.5, 0.14, 0.06, whiteTrim)
	Dress.box(R, "EaveTrimR", 0, EAVE - 0.04, 0.26, R.width + 0.5, 0.14, 0.06, whiteTrim)

	-- 좌측 주방 작은 가로창 + 우측 통유리 상가(강남분식 시트·노란 메뉴 포스터) + 통과 출입문(door=2.5)
	Dress.window(
		F,
		-3.35,
		1.85,
		0.85,
		0.52,
		{ frame = WHITE, glass = rgb(52, 62, 68), cols = 2, w = 0.18 }
	)
	glazing(F, -1.1, door - 0.95, 0.06, 2.48, 2, INK, rgb(42, 48, 52), false)
	glazing(F, door + 0.95, h - 0.35, 0.06, 2.48, 2, INK, rgb(42, 48, 52), false)
	Dress.sign(F, -0.3, 1.68, 0.2, 0.72, 0.48, redSign, {
		{ text = "강남분식", color = WHITE, sy = 0.62, thick = 0.02 },
	})
	Dress.box(F, "MenuPoster", 0.72, 1.65, 0.17, 0.54, 0.76, 0.02, { color = rgb(236, 206, 48) })
	Dress.box(F, "DoorMat", door, 0.02, 0.38, 1.15, 0.03, 0.46, {
		color = rgb(36, 118, 64),
		material = Enum.Material.Fabric,
	})
	Dress.box(F, "Bench", h - 1.05, 0.24, 0.36, 1.25, 0.42, 0.34, {
		color = rgb(196, 198, 202),
		material = METAL,
	})
	-- 우측 상단 빨간 간판('강남분식', 전화번호·그림 제외)
	Dress.sign(F, 3.35, 3.36, 0.28, 3.3, 1.14, redSign, {
		{ text = "강남분식", color = WHITE, y = 0.6, sy = 0.56, thick = 0.03 },
	})
	Dress.box(F, "SignTopStrip", 3.35, 3.78, 0.34, 3.24, 0.22, 0.02, { color = rgb(242, 226, 198) })
	-- 서측면(R) 흰 창 2개 + 주소판 88-21
	Dress.window(
		R,
		-2.0,
		1.85,
		1.5,
		1.05,
		{ frame = WHITE, glass = rgb(54, 68, 76), cols = 2, w = 0.22 }
	)
	Dress.window(
		R,
		1.8,
		1.85,
		1.5,
		1.05,
		{ frame = WHITE, glass = rgb(54, 68, 76), cols = 2, w = 0.22 }
	)
	Dress.plate(F, h - 0.15, "88-21")
end

-- 10) 강남1길 121-5 (미랜 Green Store): 강남7길 모서리 2층 연회색 가로띠 타일(ns=1).
-- 동면(강남1길, F): 남측 1층 셔터 차고 + 중앙 검정 철제 대문(번호판 121-5) + 북동 코너 '미랜 Green Store' 연두 간판.
-- 북면(강남7길, R): 연두 코너 간판 + 노랑-연두 어닝 + 회색 가로띠 타일 외벽 + 흰 철제 쪽문.
-- 근거: 06h_eOIdQpkS-_ZycYuqag:262 · myscE3fF1yimmKG-PKsDnA:262 · OW7JjfxTKKfEdFrPAUOf3g:172 · Zlc_LHdC-STnDtC7pWJDiQ:262
Gangnam1North["강남1길 121-5"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(1, 0, 0))
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, rh, TOP = b.W / 2, R.width / 2, 7.0
	local tileLight: Dress.Look = { color = rgb(186, 186, 188), family = "tile_large" }
	local tileBand: Dress.Look = { color = rgb(142, 144, 148), family = "granite_panel" }
	local greenSign = rgb(138, 178, 72)
	local gateBlack: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local frame, glass = WHITE, rgb(62, 78, 86)
	local garageSplit = -h + 2.6

	-- 본체(2층 타일, -3.6..+h) + 남측 1층 차고 날개(-h..-3.6)
	Dress.mass(F, "BodyMain", garageSplit, h, 0, TOP, 0, b.D, tileLight)
	Dress.mass(F, "Garage1F", -h, garageSplit, 0, 3.1, 0, b.D, tileLight)
	-- 특징적인 진회색 가로 띠 타일(동·북·서면)
	local mainSpan = h - garageSplit
	local mainMidF = (garageSplit + h) / 2
	for _, bv in { 2.65, 3.6, 5.55, 6.82 } do
		Dress.box(F, "TileBandF", mainMidF, bv, 0.03, mainSpan + 0.04, 0.22, 0.06, tileBand)
		Dress.box(R, "TileBandR", 0, bv, 0.03, R.width + 0.04, 0.22, 0.06, tileBand)
		Dress.box(B, "TileBandB", -mainMidF, bv, 0.03, mainSpan + 0.04, 0.22, 0.06, tileBand)
	end

	-- 동면(강남1길, F): 남측 차고 셔터 + 중앙 검정 철제 대문 + 실외기 + 번호판 121-5
	Dress.box(F, "GarageShutter", (-h + garageSplit) / 2, 1.24, 0.08, 2.05, 2.32, 0.06, {
		color = rgb(198, 194, 184),
		material = METAL,
	})
	Dress.box(F, "GateFrame", -2.35, 1.24, 0.08, 2.0, 2.34, 0.06, gateBlack)
	Dress.box(F, "GateHandles", -2.35, 0.85, 0.13, 0.24, 0.56, 0.04, {
		color = rgb(198, 202, 206),
		material = METAL,
	})
	Dress.box(F, "ACUnit", -0.35, 0.42, 0.26, 0.78, 0.62, 0.36, {
		color = rgb(224, 224, 220),
		material = METAL,
	})
	Dress.plate(F, -1.15, "121-5")

	-- 북동 코너 '미랜 Green Store' 쇼윈도 + 감싸기 연두 간판 + 북면 어닝(전화번호 제외)
	glazing(F, 0.15, h - 0.35, 0.08, 2.48, 3, INK, rgb(42, 50, 52), true)
	Dress.sign(F, 3.05, 3.12, 0.22, 6.2, 0.92, greenSign, {
		{
			text = "친환경 미생물 발효 소멸 음식물 처리기",
			color = rgb(52, 74, 34),
			y = 0.24,
			sy = 0.18,
		},
		{ text = "미랜 Green Store", color = WHITE, y = 0.62, sy = 0.54, thick = 0.025 },
	})
	glazing(R, -rh + 0.35, -1.65, 0.08, 2.48, 2, INK, rgb(42, 50, 52), true)
	Dress.awning(R, -3.9, 2.66, 4.4, 0.65, 0.28, rgb(214, 208, 56))
	Dress.sign(R, -3.9, 3.12, 0.22, 4.6, 0.92, greenSign, {
		{ text = "미랜 Green Store", color = WHITE, sy = 0.56, thick = 0.025 },
	})

	-- 북면(강남7길, R) 서쪽 구간: 1층 작은 창 + 흰 철제 쪽문 + 2층 창문들
	Dress.window(R, -0.15, 1.35, 1.15, 1.05, { frame = frame, glass = glass, cols = 2 })
	Dress.box(
		R,
		"UtilityDoor",
		1.85,
		1.08,
		0.08,
		0.95,
		2.08,
		0.05,
		{ color = WHITE, material = METAL }
	)
	for _, ru in { -3.8, -0.15, 2.1 } do
		Dress.window(R, ru, 5.0, 1.65, 1.35, { frame = frame, glass = glass, cols = 2 })
	end
	-- 동면(F) 2층 창 2개 + 남측 본체벽(1층 차고 위 2.6m 안쪽) 창 + 서측면 창
	Dress.window(F, -1.8, 5.0, 1.95, 1.45, { frame = frame, glass = glass, cols = 2 })
	Dress.window(F, 3.1, 5.0, 2.0, 1.45, { frame = frame, glass = glass, cols = 2 })
	Dress.window(
		L,
		0,
		5.0,
		1.8,
		1.3,
		{ frame = frame, glass = glass, cols = 2, w = -(garageSplit + h) }
	)
	Dress.window(B, -mainMidF, 5.0, 1.8, 1.3, { frame = frame, glass = glass, cols = 2 })

	-- 2층 파라펫 + 두겁돌 4변 + 1층 차고 두겁돌
	local cope: Dress.Look = { color = rgb(92, 96, 102), material = METAL }
	Dress.box(F, "ParapetF", mainMidF, TOP + 0.2, -0.1, mainSpan, 0.4, 0.2, tileLight, true)
	Dress.box(F, "ParapetB", mainMidF, TOP + 0.2, -b.D + 0.1, mainSpan, 0.4, 0.2, tileLight, true)
	Dress.box(R, "ParapetR", 0, TOP + 0.2, -0.1, R.width - 0.4, 0.4, 0.2, tileLight, true)
	Dress.box(
		F,
		"ParapetS",
		garageSplit + 0.1,
		TOP + 0.2,
		-b.D / 2,
		0.2,
		0.4,
		b.D - 0.4,
		tileLight,
		true
	)
	Dress.box(F, "CopingF", mainMidF, TOP + 0.44, -0.1, mainSpan + 0.08, 0.08, 0.3, cope)
	Dress.box(F, "CopingB", mainMidF, TOP + 0.44, -b.D + 0.1, mainSpan + 0.08, 0.08, 0.3, cope)
	Dress.box(R, "CopingR", 0, TOP + 0.44, -0.1, R.width + 0.08, 0.08, 0.3, cope)
	Dress.box(F, "CopingS", garageSplit + 0.1, TOP + 0.44, -b.D / 2, 0.3, 0.08, b.D + 0.08, cope)
	Dress.box(
		F,
		"GarageCoping",
		(-h + garageSplit) / 2,
		3.16,
		-b.D / 2,
		garageSplit + h + 0.06,
		0.12,
		b.D + 0.06,
		cope
	)
end

return Gangnam1North
