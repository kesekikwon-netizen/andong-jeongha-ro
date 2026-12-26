--!strict
--!native
-- 주거지 상가 건물 키트: 1층 상가(출입문·멀리언·계량기·배수관) + 간판, 2층 이상 주거/사무 + 2층 띠간판, 평지붕/경사지붕.
-- 좌표계: 원점 = 학교 정문, +X = 동, +Z = 남. 단위 m (Studs 변환은 Geometry가 처리).
--
-- record.params 스펙:
--   offsetX: number (미터, 원점=학교 정문, +X=동)
--   offsetZ: number (미터, +Z=남)
--   width: number (미터, 정면 폭)
--   depth: number (미터, 측면 깊이)
--   floors: number (1~5, 범위 밖은 clamp)
--   floorHeight: number? (기본 3.6)
--   columns: number? (정면 창문 열 수, 기본 3)
--   facing: "south" | "north"? (간판/상가가 향하는 쪽, 기본 "south")
--   style: ("beige_stone" | "dark_slate" | "red_brick" | "gray_stucco" | "white_stucco" | "charcoal_panel" | "beige_tile" | "wood_curtainwall" | "terracotta_tile")?
--   roofType: ("flat" | "gable_green" | "gable_red" | "gable_blue" | "hip_dark")?
--   signText: string? (1층 간판 문구, 기본 "상가")
--   subSignText: string? (2층 학원/의원/사무실 띠간판 문구)
--   signColor: Color3? (간판 배경색, 기본 해시 선택)
--   awningColor: Color3? (어닝/캐노피 색, 기본 signColor와 동일)
--   piloti: boolean? (true면 1층 필로티 주차장, 기본 false)
--   roofSign: boolean? (true면 옥상 간판 기둥 2개, 기본 false)
--   stoneFascia: boolean? (검은 석재 파사드 + 대형 유리, 기본 false)
--   verticalSign: string? (세로 간판 문구, 없으면 해시 또는 생략)
--   deck: boolean? (전면 목재 데크 + 난간, 기본 false, 벽면에서 0.35m 이내)
--   interior: string? (1층을 비우고 들어갈 수 있는 실내 생성, 정면 출입문으로만 출입.
--     업종 이름이면 그대로, "none" 이면 실내 없음, 없으면 간판 문구로 판정 — Interior.resolveShopKind)
--   roofType 추가값: "gable_dark" (흑색 금속 박공)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local Interior = require(script.Parent.Interior)
local KitCommon = require(script.Parent.KitCommon)
local RoofKit = require(script.Parent.RoofKit)
local MaterialSpecs = require(script.Parent.Parent.Parent.Data.MaterialSpecs)
local Facades = require(script.Parent.Parent.Parent.Data.Facades)

local Shophouse = {}

local SPM = Config.StudsPerMeter

local function findPropTemplate(name: string): Instance?
	for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
		local rf = ReplicatedStorage:FindFirstChild(folderName)
		local found = if rf then rf:FindFirstChild(name) else nil
		if found and (found:IsA("Model") or found:IsA("BasePart")) then
			return found
		end
	end
	local okS, serverStorage = pcall(function()
		return game:GetService("ServerStorage")
	end)
	if okS and serverStorage then
		for _, folderName in { "MeshTemplates", "FacadeTemplates" } do
			local sf = serverStorage:FindFirstChild(folderName)
			local found = if sf then sf:FindFirstChild(name) else nil
			if found and (found:IsA("Model") or found:IsA("BasePart")) then
				return found
			end
		end
	end
	return nil
end

local function placeWallPropTemplate(
	tplName: string,
	parent: Instance,
	posM: Vector3,
	targetHeightM: number,
	yawDeg: number,
	role: string
): boolean
	local tpl = findPropTemplate(tplName)
	if not tpl then
		return false
	end
	local clone = tpl:Clone()
	clone.Name = tplName
	local targetCF = CFrame.new(posM * SPM) * CFrame.Angles(0, math.rad(yawDeg), 0)
	if clone:IsA("Model") then
		local _, bb = clone:GetBoundingBox()
		if bb.Y > 0.05 then
			local scale = math.clamp((targetHeightM * SPM) / bb.Y, 0.2, 6)
			clone:ScaleTo(clone:GetScale() * scale)
		end
		local newCF, newSize = clone:GetBoundingBox()
		clone.WorldPivot = CFrame.new(newCF.Position - Vector3.new(0, newSize.Y / 2, 0))
		clone:PivotTo(targetCF)
		clone.Parent = parent
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d:SetAttribute("Role", role)
			end
		end
		return true
	elseif clone:IsA("BasePart") then
		clone.CFrame = targetCF
		clone.Anchored = true
		clone.CanCollide = false
		clone.CanTouch = false
		clone:SetAttribute("Role", role)
		clone.Parent = parent
		return true
	end
	clone:Destroy()
	return false
end

local COLORS = {
	body = Color3.fromRGB(228, 218, 198),
	trim = Color3.fromRGB(186, 180, 170),
	-- 1층 상가 맑은 유리 + 상층 자연 주간 하늘 반사 유리 (짙은 네이비·주황·과백색 모두 배제)
	storefront = Color3.fromRGB(132, 152, 166),
	curtainGlass = Color3.fromRGB(122, 148, 168),
	window = Color3.fromRGB(122, 148, 168),
	roof = Color3.fromRGB(122, 124, 128),
	pillar = Color3.fromRGB(196, 190, 180),
	signText = Color3.fromRGB(246, 245, 242),
	signBg = Color3.fromRGB(72, 74, 80),
	brick = Color3.fromRGB(182, 104, 80),
	acBody = Color3.fromRGB(230, 230, 224),
	acGrille = Color3.fromRGB(52, 54, 58),
	doorFrame = Color3.fromRGB(52, 56, 62),
	doorGlass = Color3.fromRGB(144, 166, 182),
	metalSilver = Color3.fromRGB(196, 200, 206),
	pipeGray = Color3.fromRGB(152, 156, 160),
	gasYellow = Color3.fromRGB(186, 180, 166),
	meterBox = Color3.fromRGB(182, 186, 192),
	woodDark = Color3.fromRGB(98, 68, 44),
	woodSlat = Color3.fromRGB(122, 86, 56),
	-- 1층 상가 깊이감 있는 음영 실내 배면 + 하부 카운터/진열대 + 상부 천장 띠 (빈 흰 판 완전 제거)
	roomBack = Color3.fromRGB(92, 88, 84),
	roomHint = Color3.fromRGB(68, 62, 56),
	roomCeiling = Color3.fromRGB(122, 118, 112),
}

local function claddingToMaterial(cladding: string?): Enum.Material
	if cladding then
		local fam = MaterialSpecs.familyForCladding(cladding)
		local spec = if fam then MaterialSpecs.get(fam) else nil
		if spec then
			return spec.BaseMaterial
		end
	end
	return Enum.Material.Limestone
end

type BodyStyle = {
	name: string,
	body: Color3,
	trim: Color3,
	fascia: Color3,
	pillar: Color3,
	material: Enum.Material,
}

local BODY_STYLES: { BodyStyle } = {
	{
		name = "beige_stone",
		body = Color3.fromRGB(228, 218, 198),
		trim = Color3.fromRGB(184, 176, 162),
		fascia = Color3.fromRGB(84, 80, 74),
		pillar = Color3.fromRGB(204, 196, 182),
		material = Enum.Material.Limestone,
	},
	{
		name = "dark_slate",
		body = Color3.fromRGB(108, 112, 118),
		trim = Color3.fromRGB(162, 166, 172),
		fascia = Color3.fromRGB(62, 66, 72),
		pillar = Color3.fromRGB(132, 136, 142),
		material = Enum.Material.Slate,
	},
	{
		name = "red_brick",
		body = Color3.fromRGB(182, 104, 80),
		trim = Color3.fromRGB(222, 216, 206),
		fascia = Color3.fromRGB(72, 62, 56),
		pillar = Color3.fromRGB(192, 182, 170),
		material = Enum.Material.Brick,
	},
	{
		name = "gray_stucco",
		body = Color3.fromRGB(214, 214, 210),
		trim = Color3.fromRGB(166, 170, 174),
		fascia = Color3.fromRGB(70, 74, 80),
		pillar = Color3.fromRGB(190, 192, 194),
		material = Enum.Material.Concrete,
	},
	{
		name = "white_stucco",
		body = Color3.fromRGB(242, 239, 232),
		trim = Color3.fromRGB(214, 210, 202),
		fascia = Color3.fromRGB(98, 102, 108),
		pillar = Color3.fromRGB(224, 220, 214),
		material = Enum.Material.Plaster,
	},
	{
		name = "charcoal_panel",
		body = Color3.fromRGB(98, 104, 112),
		trim = Color3.fromRGB(132, 136, 142),
		fascia = Color3.fromRGB(48, 50, 56),
		pillar = Color3.fromRGB(122, 126, 132),
		material = Enum.Material.Metal,
	},
	{
		name = "beige_tile",
		body = Color3.fromRGB(222, 206, 182),
		trim = Color3.fromRGB(174, 162, 144),
		fascia = Color3.fromRGB(78, 72, 62),
		pillar = Color3.fromRGB(206, 194, 172),
		material = Enum.Material.Brick,
	},
	{
		name = "wood_curtainwall",
		body = Color3.fromRGB(118, 84, 56),
		trim = Color3.fromRGB(68, 74, 82),
		fascia = Color3.fromRGB(52, 42, 34),
		pillar = Color3.fromRGB(96, 68, 46),
		material = Enum.Material.WoodPlanks,
	},
	{
		name = "terracotta_tile",
		body = Color3.fromRGB(196, 132, 102),
		trim = Color3.fromRGB(222, 214, 200),
		fascia = Color3.fromRGB(72, 54, 46),
		pillar = Color3.fromRGB(184, 170, 156),
		material = Enum.Material.CeramicTiles,
	},
}

local STYLE_BY_NAME: { [string]: BodyStyle } = {}
for _, s in BODY_STYLES do
	STYLE_BY_NAME[s.name] = s
end

local ROOF_COLORS: { [string]: Color3 } = {
	flat = Color3.fromRGB(105, 107, 112),
	gable_green = Color3.fromRGB(48, 118, 74),
	gable_red = Color3.fromRGB(158, 56, 48),
	gable_blue = Color3.fromRGB(46, 96, 156),
	hip_dark = Color3.fromRGB(62, 66, 74),
	-- 흑색 금속 박공지붕(강남분식 로드뷰 관측). 해시 무작위 목록에는 넣지 않는다(기존 건물 배정 유지).
	gable_dark = Color3.fromRGB(40, 42, 46),
}

local LOW_RISE_ROOF_TYPES: { string } = {
	"gable_green",
	"gable_red",
	"gable_blue",
	"hip_dark",
	"flat",
}

local SIGN_BG_COLORS: { Color3 } = {
	Color3.fromRGB(32, 52, 88), -- navy
	Color3.fromRGB(138, 34, 34), -- deep red
	Color3.fromRGB(48, 52, 58), -- charcoal
	Color3.fromRGB(36, 78, 52), -- forest green
	Color3.fromRGB(106, 68, 42), -- warm brown
}

-- 실제 상호는 Data/RoadviewShops.luau 오버레이가 record.params에 채워준다(로드뷰 검증).

local function hashKey(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		h = (h * 16777619) % 4294967296
	end
	return h
end

local function autoTextColor(bg: Color3): Color3
	local lum = 0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B
	if lum > 0.62 then
		return Color3.fromRGB(26, 28, 34)
	end
	return COLORS.signText
end

local function resolveShopSign(
	_recordName: string?,
	rawSign: string?,
	isVerified: boolean,
	_h: number
): string
	-- 2026-12-16 (상시 지침 12): 로드뷰로 확인한 상호만 쓴다. 미검증·빈 문구는 빈 간판판("")이며
	-- 주소·"상가"·랜덤 업종명으로 채우지 않는다.
	if isVerified and rawSign and rawSign ~= "" then
		return rawSign
	end
	return ""
end

local function resolveStyle(_recordName: string?, paramStyle: string?, h: number): BodyStyle
	if paramStyle and STYLE_BY_NAME[paramStyle] then
		return STYLE_BY_NAME[paramStyle]
	end
	return BODY_STYLES[(h % #BODY_STYLES) + 1]
end

local function resolveRoofType(
	paramRoofType: string?,
	rawFloors: number,
	withRoofSign: boolean,
	styleName: string,
	h: number
): string
	if paramRoofType and ROOF_COLORS[paramRoofType] then
		return paramRoofType
	end
	if styleName == "wood_curtainwall" or withRoofSign then
		return "flat"
	end
	if rawFloors <= 2 then
		return LOW_RISE_ROOF_TYPES[(math.floor(h / 17) % #LOW_RISE_ROOF_TYPES) + 1]
	end
	if rawFloors == 3 and (math.floor(h / 53) % 5 == 0) then
		return "hip_dark"
	end
	return "flat"
end

-- 경사/모임 지붕 시공: RoofKit.pitched(진짜 삼각 Wedge 쐐기 + 슁글/기와/골강판 + 처마·홈통)
local function buildPitchedOrHipRoof(
	parent: Instance,
	ox: number,
	oz: number,
	width: number,
	depth: number,
	totalHeight: number,
	roofType: string,
	trimColor: Color3,
	wallColor: Color3,
	wallMaterial: Enum.Material,
	wallCladding: string?,
	facade: Facades.FacadeProfile?
)
	local roofColor = if facade and facade.roof
		then facade.roof.roofColour
		else (ROOF_COLORS[roofType] or COLORS.roof)
	local pitchedMat: "metal" | "tile" | "shingle" = if facade
			and facade.roof
			and facade.roof.pitchedMaterial
		then facade.roof.pitchedMaterial :: any
		elseif roofType == "gable_red" then "shingle"
		elseif roofType == "hip_dark" then "tile"
		else "metal"
	local pitchDeg = if facade
			and facade.roof
			and facade.roof.pitchDeg
		then facade.roof.pitchDeg
		else (if pitchedMat == "metal" then 18 else 24)
	local kind: "gable" | "hip" = if roofType == "hip_dark" then "hip" else "gable"
	local roofCf = KitCommon.flatFrame(Vector3.new(ox, totalHeight + 0.16, oz), 0)
	local isHero = facade ~= nil and facade.hero == true
	RoofKit.pitched(parent, roofCf, {
		width = width,
		depth = depth,
		kind = kind,
		pitchDeg = pitchDeg,
		overhang = 0.40,
		gableOverhang = 0.28,
		material = pitchedMat,
		ridgeAxis = if kind == "hip" then nil else "x",
		ribs = isHero and pitchedMat == "metal",
		gutters = isHero,
	}, {
		roofColor = roofColor,
		wallColor = wallColor,
		wallMaterial = wallMaterial,
		wallCladding = wallCladding,
		trimColor = Color3.fromRGB(238, 236, 230):Lerp(trimColor, 0.2),
		weathering = if facade then facade.weathering else 0.16,
	}, string.format("roof_%.1f_%.1f", ox, oz), if isHero then "near" else "mid", nil)
end

-- 실내 상가 1층 껍데기: 외벽(뒤·좌우·정면 기둥/상인방) + 천장 슬래브 + 정면 투명 충돌벽(출입문만 개방)
-- + Interior.furnishShop 가구. 정면 유리·문은 기존 Storefront_N / EntranceDoor* 를 그대로 쓴다.
-- 넓은 1층은 출입문 쪽(왼쪽 -X 끝) 최대 MAX_ROOM_W × MAX_ROOM_D 한 칸만 가게로 비우고 나머지는
-- 통 몸통(GroundFiller)으로 채운다. 한 칸짜리 실내가 텅 빈 창고처럼 보이지 않게(여러 점포 분할은 다음 과제).
local SHELL_WALL_T = 0.2
local STOREFRONT_TOP = 2.6 -- Storefront 유리 상단(1.32 + 2.45/2) 바로 위
local MAX_ROOM_W = 12
local MAX_ROOM_D = 12

local function buildGroundShell(
	model: Model,
	o: {
		kind: string,
		ox: number,
		oz: number,
		width: number,
		depth: number,
		floorHeight: number,
		floors: number,
		dir: number,
		usable: number,
		sfTop: number,
		doorX: number,
		doorW: number,
		wallColor: Color3,
		wallMaterial: Enum.Material,
	}
)
	local T = SHELL_WALL_T
	local fh = o.floorHeight
	local sfTop = o.sfTop or STOREFRONT_TOP
	-- x0~x1, y0~y1, z0~z1 상자 (z 는 순서 무관)
	local function box(
		name: string,
		x0: number,
		x1: number,
		y0: number,
		y1: number,
		z0: number,
		z1: number
	): Part?
		if x1 - x0 < 0.05 or y1 - y0 < 0.05 or math.abs(z1 - z0) < 0.05 then
			return nil
		end
		return Geometry.box({
			name = name,
			size = Vector3.new(x1 - x0, y1 - y0, math.abs(z1 - z0)),
			position = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
			color = o.wallColor,
			parent = model,
			material = o.wallMaterial,
		})
	end

	local left, right = o.ox - o.width / 2, o.ox + o.width / 2
	-- 출입문은 늘 왼쪽(-X) 끝 가까이 있다(Shophouse.build 의 doorX 계산식). 가게 칸도 왼쪽 끝부터 잡는다.
	local roomW = math.min(o.width, MAX_ROOM_W)
	local roomD = math.min(o.depth, MAX_ROOM_D)
	local roomRight = left + roomW
	local zFace = o.oz + o.dir * o.depth / 2 -- 정면 외벽면
	local zRoomBack = zFace - o.dir * roomD -- 가게 칸 뒤 외곽
	local zBack = o.oz - o.dir * o.depth / 2 -- 건물 뒷면
	local hasFillerE = roomRight < right - 0.05
	local hasFillerB = roomD < o.depth - 0.05
	local frontRight = if hasFillerE then roomRight else right
	local doorL, doorR = o.doorX - o.doorW / 2, o.doorX + o.doorW / 2
	local glassL, glassR = o.ox - o.usable / 2, o.ox + o.usable / 2

	-- 가게 칸 벽. 뒤·동쪽이 통 몸통과 맞닿으면 몸통 면이 벽을 대신한다.
	if not hasFillerB then
		box("ShellBack", left, roomRight, 0, fh, zRoomBack, zRoomBack + o.dir * T)
	end
	box("ShellSideW", left, left + T, 0, fh, zFace - o.dir * T, zRoomBack + o.dir * T)
	if not hasFillerE then
		box("ShellSideE", roomRight - T, roomRight, 0, fh, zFace - o.dir * T, zRoomBack + o.dir * T)
	end
	-- 가게 칸 밖 1층 통 몸통
	if hasFillerE then
		box("GroundFillerE", roomRight, right, 0, fh, zFace, zBack)
	end
	if hasFillerB then
		box("GroundFillerB", left, roomRight, 0, fh, zRoomBack, zBack)
	end
	-- 정면: 유리 바깥 기둥 + 유리 위 상인방 (문 구간은 기둥에서도 비운다, 통 몸통 구간은 몸통이 대신)
	local zf1 = zFace - o.dir * T
	box("ShellFrontPierL", left, math.min(glassL, doorL), 0, sfTop, zFace, zf1)
	box("ShellFrontPierR", math.max(glassR, doorR), frontRight, 0, sfTop, zFace, zf1)
	box("ShellFrontHeader", left, frontRight, sfTop, fh, zFace, zf1)
	-- 단층은 이 슬래브가 가게 칸 지붕 바닥면이 된다. 2층 이상은 바로 위 Body 가 덮으므로 만들지 않는다
	-- (실내 쪽 천장은 Interior.furnishShop 의 ShopCeiling 이 맡는다).
	if o.floors <= 1 then
		box("ShellCeiling", left, roomRight, fh - 0.2, fh, zFace, zRoomBack)
	end
	-- 유리면은 통과 못 하게 보이지 않는 충돌벽, 출입문 폭만 개방
	for i, seg in { { math.max(glassL, left), doorL }, { doorR, math.min(glassR, frontRight) } } do
		local c = box("StorefrontCollider_" .. i, seg[1], seg[2], 0, sfTop, zFace, zf1)
		if c then
			c.Transparency = 1
			c.CastShadow = false
			c.CanQuery = false
		end
	end

	local roomCx = left + roomW / 2
	Interior.furnishShop(model, {
		kind = o.kind,
		ox = roomCx,
		oz = zFace - o.dir * roomD / 2,
		width = roomW,
		depth = roomD,
		height = fh - 0.2,
		dir = o.dir,
		wallT = T,
		doorU = o.doorX - roomCx,
		doorW = o.doorW,
	})
end

function Shophouse.build(record: any): Model
	local params = record.params
	local seedKey = tostring(record.id or "") .. ":" .. tostring(record.name or "Shophouse")
	local h = hashKey(seedKey)
	local isVerified: boolean = record.verified == true
	local noSign: boolean = params.noSign == true

	local signText: string = resolveShopSign(record.name, params.signText, isVerified, h)
	local facade = Facades.get(record.id, record.name)
	local isHero: boolean = facade ~= nil and facade.hero == true
	local style: BodyStyle = resolveStyle(record.name, params.style, h)
	local bodyColor: Color3 = if facade then facade.colour else style.body
	local bodyMat: Enum.Material = if facade
		then claddingToMaterial(facade.cladding)
		else style.material
	local bodyCladding: string? = if facade
		then facade.cladding
		else MaterialSpecs.familyForStyle(style.name)
	local groundColor: Color3 = if facade then facade.groundColour else style.body
	local groundMat: Enum.Material = if facade
		then claddingToMaterial(facade.groundCladding)
		else style.material
	local groundCladding: string? = if facade
		then facade.groundCladding
		else MaterialSpecs.familyForStyle(style.name)
	local trimColor: Color3 = if facade then facade.trimColour else style.trim
	local parapetColor: Color3 = if facade then facade.parapetColour else style.body
	local frameColor: Color3 = if facade then facade.frameColour else COLORS.doorFrame
	local defaultSignBg = SIGN_BG_COLORS[(math.floor(h / 7) % #SIGN_BG_COLORS) + 1]
	local vertSignBg = SIGN_BG_COLORS[(math.floor(h / 13) % #SIGN_BG_COLORS) + 1]
	local subSignBg = SIGN_BG_COLORS[(math.floor(h / 23) % #SIGN_BG_COLORS) + 1]

	local floorHeight: number = params.floorHeight or 3.6
	local rawFloors: number = params.floors or (if facade then facade.storeys else 3)
	local piloti: boolean = params.piloti == true or (facade ~= nil and facade.pilotiSide ~= nil)
	local pilotiSide: string? = if piloti and facade then facade.pilotiSide else nil
	local fullPiloti: boolean = piloti and pilotiSide == nil
	local floors: number = math.clamp(rawFloors, if piloti then 2 else 1, 5)
	local columns: number = math.max(1, params.columns or 3)
	local facing: "south" | "north" = if params.facing == "north" then "north" else "south"
	local signBg: Color3 = params.signColor or defaultSignBg
	local withRoofSign: boolean = if params.roofSign ~= nil then params.roofSign == true else false -- 미검증 건물에 옥상 간판을 지어내지 않는다
	local paramOrFacadeRoof: string? = params.roofType
		or (if facade and facade.roof then facade.roof.type else nil)
	local roofType: string =
		resolveRoofType(paramOrFacadeRoof, rawFloors, withRoofSign, style.name, h)

	-- 1층 수직 치수 스택(ShopfrontDepth PortalHead=2.595m 및 어닝·유리·출입문과 완전 비충돌 정렬)
	local sfBase = 0.12
	local sfTop = math.min(2.40, floorHeight - 0.96)
	local sfH = math.max(1.6, sfTop - sfBase)
	local sfCy = sfBase + sfH / 2
	local awningH = 0.12
	local awningCy = sfTop + awningH / 2
	local fasciaBot = math.min(floorHeight - 0.68, math.max(sfTop + awningH, 2.62))
	local fasciaTop = floorHeight - 0.08
	local fasciaH = math.max(0.54, fasciaTop - fasciaBot)
	local fasciaCy = (fasciaBot + fasciaTop) / 2
	local signH = math.min(0.76, fasciaH - 0.06)
	-- 2층 띠간판은 2층 슬래브 스팬드럴(floorHeight + 0.16..0.72m)에 배치해 2층 창문(sill >= 0.86m)과 겹침 0건
	local subSignH = 0.56
	local subSignCy = floorHeight + 0.44
	local stoneFascia: boolean = if params.stoneFascia ~= nil
		then params.stoneFascia == true
		else (style.name ~= "wood_curtainwall" and math.floor(h / 19) % 2 == 0)
	local verticalSignText: string? = if noSign
		then nil
		elseif params.verticalSign ~= nil then params.verticalSign
		else nil
	local subSignText: string? = if noSign
		then nil
		elseif params.subSignText ~= nil then params.subSignText
		else nil
	local withDeck: boolean = params.deck == true
	local awningColor: Color3 = params.awningColor or signBg

	local width: number = params.width
	local depth: number = params.depth
	local ox: number = params.offsetX
	local oz: number = params.offsetZ

	-- 들어갈 수 있는 1층 실내: 로드뷰 팩트(params.interior) → 실제로 내건 간판 문구(signText·shopSigns)로 업종 판정.
	-- 필로티·주택형(간판 없음)과 사람이 들어가기 어려운 작은 바닥(3.6m 미만)은 제외.
	-- interiorBlocked: 이웃 건물이 실내로 파고들어 Builder 가 실내 없이 다시 짓게 한 상가.
	local interiorKind: string? = if not piloti
			and not noSign
			and params.interiorBlocked ~= true
			and params.width >= 3.6
			and params.depth >= 3.6
		then Interior.resolveShopKind(params.interior, signText, params.shopSigns)
		else nil

	local model = Instance.new("Model")
	model.Name = record.name or "Shophouse"

	local totalHeight = floors * floorHeight
	local fz = if facing == "south" then oz + depth / 2 else oz - depth / 2
	local frontSignDir = if facing == "south" then 1 else -1
	local frontDoorX: number = ox
	local frontDoorW: number = math.min(1.55, math.max(1.1, width * 0.20))

	if fullPiloti then
		-- 전폭 필로티: 1층은 기둥만 세우고 상층 몸통을 슬래브 위에 올린다
		local upperHeight = (floors - 1) * floorHeight
		local upperCenterY = floorHeight + upperHeight / 2
		local bodyPart = Geometry.box({
			name = "Body",
			size = Vector3.new(width, upperHeight, depth),
			position = Vector3.new(ox, upperCenterY, oz),
			color = bodyColor,
			parent = model,
			material = bodyMat,
		})
		if bodyCladding then
			bodyPart:SetAttribute("Cladding", bodyCladding)
		end
		-- 천장 슬래브
		Geometry.box({
			name = "PilotiSlab",
			size = Vector3.new(width, 0.3, depth),
			position = Vector3.new(ox, floorHeight - 0.15, oz),
			color = trimColor,
			parent = model,
			material = Enum.Material.Concrete,
		})
		-- 필로티 기둥 (전/후 2열)
		local slots = math.max(columns, 1) + 1
		for row = 1, 2 do
			local z = if row == 1 then oz + depth / 2 - 0.4 else oz - depth / 2 + 0.4
			for i = 1, slots do
				local x = ox - width / 2 + 0.4 + (width - 0.8) * (i - 1) / (slots - 1)
				local pil = Geometry.box({
					name = "PilotiPillar",
					size = Vector3.new(0.5, floorHeight - 0.3, 0.5),
					position = Vector3.new(x, (floorHeight - 0.3) / 2, z),
					color = groundColor,
					parent = model,
					material = groundMat,
				})
				if groundCladding then
					pil:SetAttribute("Cladding", groundCladding)
				end
			end
		end
	else
		local passW = if pilotiSide then math.clamp(width * 0.30, 2.6, 3.6) else 0
		local shopW = width - passW
		local shopCx = if pilotiSide == "right"
			then ox - passW / 2
			elseif pilotiSide == "left" then ox + passW / 2
			else ox

		if interiorKind and not pilotiSide then
			-- 실내 상가: 1층은 비우고(벽·천장은 아래 buildGroundShell), 2층 이상만 통 몸통
			if floors >= 2 then
				local upperHeight = (floors - 1) * floorHeight
				local bodyPart = Geometry.box({
					name = "Body",
					size = Vector3.new(width, upperHeight, depth),
					position = Vector3.new(ox, floorHeight + upperHeight / 2, oz),
					color = bodyColor,
					parent = model,
					material = bodyMat,
				})
				if bodyCladding then
					bodyPart:SetAttribute("Cladding", bodyCladding)
				end
			end
		elseif pilotiSide then
			-- 부분 필로티(예: 강남1길 75 DAICLO 우측 차량 통로 + 좌측 상가 / 강남1길 101 좌측 통로)
			local upperHeight = (floors - 1) * floorHeight
			local bodyPart = Geometry.box({
				name = "Body",
				size = Vector3.new(width, upperHeight, depth),
				position = Vector3.new(ox, floorHeight + upperHeight / 2, oz),
				color = bodyColor,
				parent = model,
				material = bodyMat,
			})
			if bodyCladding then
				bodyPart:SetAttribute("Cladding", bodyCladding)
			end
			local gBody = Geometry.box({
				name = "GroundBody",
				size = Vector3.new(shopW, floorHeight, depth),
				position = Vector3.new(shopCx, floorHeight / 2, oz),
				color = groundColor,
				parent = model,
				material = groundMat,
			})
			if groundCladding then
				gBody:SetAttribute("Cladding", groundCladding)
			end
			local passCx = if pilotiSide == "right"
				then ox + width / 2 - passW / 2
				else ox - width / 2 + passW / 2
			Geometry.box({
				name = "PilotiSlab",
				size = Vector3.new(passW, 0.32, depth),
				position = Vector3.new(passCx, floorHeight - 0.16, oz),
				color = trimColor,
				parent = model,
				material = Enum.Material.Concrete,
			})
			local outerX = if pilotiSide == "right"
				then ox + width / 2 - 0.3
				else ox - width / 2 + 0.3
			for _, pz in { oz + depth / 2 - 0.35, oz - depth / 2 + 0.35 } do
				local pCol = Geometry.box({
					name = "PilotiPillar",
					size = Vector3.new(0.55, floorHeight - 0.32, 0.55),
					position = Vector3.new(outerX, (floorHeight - 0.32) / 2, pz),
					color = groundColor,
					parent = model,
					material = groundMat,
				})
				if groundCladding then
					pCol:SetAttribute("Cladding", groundCladding)
				end
			end
		elseif floors >= 2 and (groundCladding ~= bodyCladding or groundColor ~= bodyColor) then
			-- 1층과 상층 외장이 다른 한국 상가(예: 1층 화강석 + 2~3층 적벽돌/판석/슬레이트)
			local upperHeight = (floors - 1) * floorHeight
			local bodyPart = Geometry.box({
				name = "Body",
				size = Vector3.new(width, upperHeight, depth),
				position = Vector3.new(ox, floorHeight + upperHeight / 2, oz),
				color = bodyColor,
				parent = model,
				material = bodyMat,
			})
			if bodyCladding then
				bodyPart:SetAttribute("Cladding", bodyCladding)
			end
			local gBody = Geometry.box({
				name = "GroundBody",
				size = Vector3.new(width, floorHeight, depth),
				position = Vector3.new(ox, floorHeight / 2, oz),
				color = groundColor,
				parent = model,
				material = groundMat,
			})
			if groundCladding then
				gBody:SetAttribute("Cladding", groundCladding)
			end
		else
			-- 1층까지 포함한 통 몸통
			local bodyPart = Geometry.box({
				name = "Body",
				size = Vector3.new(width, totalHeight, depth),
				position = Vector3.new(ox, totalHeight / 2, oz),
				color = bodyColor,
				parent = model,
				material = bodyMat,
			})
			if bodyCladding then
				bodyPart:SetAttribute("Cladding", bodyCladding)
			end
		end

		-- wood_curtainwall 또는 1층 wood_slat 스타일: 1층 따뜻한 다크우드 수직 루버(WoodSlat) 클래딩
		if style.name == "wood_curtainwall" or groundCladding == "wood_slat" then
			local slatCount = math.clamp(math.floor(shopW / 0.55), 6, 24)
			for i = 1, slatCount do
				local sx = shopCx
					- shopW / 2
					+ 0.2
					+ (shopW - 0.4) * (i - 1) / math.max(1, slatCount - 1)
				Geometry.box({
					name = string.format("WoodSlat_%d", i),
					size = Vector3.new(0.10, floorHeight - 0.2, 0.08),
					position = Vector3.new(sx, (floorHeight - 0.2) / 2, fz + frontSignDir * 0.04),
					color = groundColor,
					parent = model,
					material = Enum.Material.WoodPlanks,
				})
			end
		end

		-- 1층 통유리 상가면(연속 유리 + 따뜻한 주간 실내 + 알루미늄 멀리언으로 파트 절감 및 짙은 네이비 제거)
		local sfCols = if pilotiSide then math.max(2, columns - 1) else columns
		local usable = math.max(shopW - (sfCols + 1) * 0.5, shopW * 0.66)
		local paneW = usable / sfCols
		if noSign then
			for _, dir in { "south", "north" } do
				local wz = if dir == "south" then oz + depth / 2 else oz - depth / 2
				Geometry.windowGrid(model, {
					name = "FirstFloor_" .. dir,
					centerX = shopCx,
					fz = wz,
					facing = dir :: any,
					width = shopW,
					floors = 1,
					floorHeight = floorHeight,
					baseY = 0,
					columns = sfCols,
					windowWidth = 1.6,
					windowHeight = 1.4,
					color = COLORS.window,
				})
			end
		else
			for _, dir in { "south", "north" } do
				local isPrimary = dir == facing
				local sideZ = if dir == "south" then oz + depth / 2 else oz - depth / 2
				local zSign = if dir == "south" then 1 else -1
				local glassOff = zSign * 0.08
				local mullionOff = zSign * 0.115
				local prefix = if isPrimary then "Storefront" else "StorefrontBack"
				local mullionPrefix = if isPrimary then "Mullion" else "MullionBack"
				local hasOpenInterior = interiorKind ~= nil and isPrimary and not pilotiSide
				-- 비실내 상가 유리 뒤 3단 음영 실내(뒷벽 + 하부 카운터/진열대 + 상부 천장 띠) — 빈 흰 판 제거
				if not hasOpenInterior then
					Geometry.box({
						name = "InteriorBacking_" .. dir,
						size = Vector3.new(usable - 0.04, sfH - 0.04, 0.025),
						position = Vector3.new(shopCx, sfCy, sideZ + zSign * 0.025),
						color = COLORS.roomBack,
						parent = model,
						material = Enum.Material.SmoothPlastic,
						castShadow = false,
						canCollide = false,
					})
					if isPrimary then
						Geometry.box({
							name = "RoomHint_" .. dir,
							size = Vector3.new(usable - 0.28, 0.78, 0.024),
							position = Vector3.new(shopCx, sfBase + 0.45, sideZ + zSign * 0.048),
							color = COLORS.roomHint,
							parent = model,
							material = Enum.Material.SmoothPlastic,
							castShadow = false,
							canCollide = false,
						})
						Geometry.box({
							name = "RoomHintCeil_" .. dir,
							size = Vector3.new(usable - 0.20, 0.34, 0.02),
							position = Vector3.new(shopCx, sfTop - 0.22, sideZ + zSign * 0.044),
							color = COLORS.roomCeiling,
							parent = model,
							material = Enum.Material.SmoothPlastic,
							castShadow = false,
							canCollide = false,
						})
					end
				end
				-- 1층 맑은 투명 쇼윈도 유리 (Transparency 0.68, Reflectance 0.28 — 실내 톤이 투명하게 비침)
				local sf = Geometry.box({
					name = prefix .. "_1",
					size = Vector3.new(usable - 0.04, sfH, 0.05),
					position = Vector3.new(shopCx, sfCy, sideZ + glassOff),
					color = COLORS.storefront,
					parent = model,
					material = Enum.Material.Glass,
					transparency = if hasOpenInterior then 0.72 else 0.68,
					castShadow = false,
					canCollide = false,
				})
				sf.Reflectance = 0.28
				sf:SetAttribute("FacadeExact", true)
				-- 하단 화강석 걸레받이(Kickplate) + 상단 가로 트랜섬 바(Transom)
				local kick = Geometry.box({
					name = "StorefrontKickplate",
					size = Vector3.new(usable, 0.24, 0.14),
					position = Vector3.new(shopCx, 0.12, sideZ + glassOff),
					color = Color3.fromRGB(92, 94, 98),
					parent = model,
					material = Enum.Material.Granite,
					castShadow = false,
					canCollide = false,
				})
				kick:SetAttribute("Role", "StorefrontKickplate")
				if isPrimary then
					Geometry.box({
						name = "StorefrontTransom",
						size = Vector3.new(usable, 0.07, 0.13),
						position = Vector3.new(shopCx, sfTop - 0.36, sideZ + mullionOff),
						color = frameColor,
						parent = model,
						material = Enum.Material.Metal,
						castShadow = false,
						canCollide = false,
					})
				end
				local mStep = if isPrimary then 1 else math.max(1, math.floor(sfCols / 2))
				for m = 0, sfCols, mStep do
					local mx = shopCx - usable / 2 + paneW * m
					Geometry.box({
						name = string.format("%s_%d", mullionPrefix, m + 1),
						size = Vector3.new(0.08, sfH + 0.06, 0.12),
						position = Vector3.new(mx, sfCy, sideZ + mullionOff),
						color = frameColor,
						parent = model,
						material = Enum.Material.Metal,
						canCollide = not hasOpenInterior,
					})
				end
			end
		end

		-- 1층 정면 출입문 디테일: 3면 중공 프레임(좌·우·상단) + 맑은 유리문 + 따뜻한 현관/계단 암시
		local doorW = math.min(1.6, math.max(1.1, shopW * 0.22))
		local doorH = math.min(2.18, sfTop - 0.14)
		local doorX = shopCx - usable / 2 + math.min(doorW * 0.65, shopW * 0.2)
		frontDoorX = doorX
		frontDoorW = doorW
		local hasOpenEntry = interiorKind ~= nil and not pilotiSide
		if not hasOpenEntry then
			Geometry.box({
				name = "StairInteriorBack",
				size = Vector3.new(doorW - 0.16, doorH - 0.14, 0.025),
				position = Vector3.new(doorX, doorH / 2 + 0.12, fz + frontSignDir * 0.03),
				color = Color3.fromRGB(96, 94, 90),
				parent = model,
				material = Enum.Material.SmoothPlastic,
				castShadow = false,
				canCollide = false,
			})
			if isHero then
				for stepIdx = 1, 2 do
					Geometry.box({
						name = string.format("StairInteriorStep_%d", stepIdx),
						size = Vector3.new(doorW - 0.24, 0.16, 0.03),
						position = Vector3.new(
							doorX,
							0.26 + (stepIdx - 1) * 0.30,
							fz + frontSignDir * (0.048 + (2 - stepIdx) * 0.008)
						),
						color = Color3.fromRGB(
							168 + stepIdx * 10,
							166 + stepIdx * 10,
							160 + stepIdx * 10
						),
						parent = model,
						material = Enum.Material.Granite,
						castShadow = false,
						canCollide = false,
					})
				end
			end
		end
		-- 좌·우 세로 문틀 + 상단 가로 문틀 (비실내 건물도 중공 프레임으로 유리·내부가 가려지지 않음)
		for _, jx in { -1, 1 } do
			Geometry.box({
				name = "EntranceDoorFrame",
				size = Vector3.new(0.09, doorH, 0.16),
				position = Vector3.new(
					doorX + jx * (doorW / 2 - 0.045),
					doorH / 2 + 0.12,
					fz + frontSignDir * 0.10
				),
				color = frameColor,
				parent = model,
				material = Enum.Material.Metal,
				canCollide = not hasOpenEntry,
			})
		end
		Geometry.box({
			name = "EntranceDoorFrame",
			size = Vector3.new(doorW, 0.09, 0.16),
			position = Vector3.new(doorX, doorH + 0.075, fz + frontSignDir * 0.10),
			color = frameColor,
			parent = model,
			material = Enum.Material.Metal,
			canCollide = not hasOpenEntry,
		})
		local doorGlass = Geometry.box({
			name = "EntranceDoorGlass",
			size = Vector3.new(doorW - 0.18, doorH - 0.16, 0.04),
			position = Vector3.new(doorX, doorH / 2 + 0.12, fz + frontSignDir * 0.11),
			color = COLORS.doorGlass,
			parent = model,
			material = Enum.Material.Glass,
			transparency = 0.64,
			castShadow = false,
			canCollide = false,
		})
		doorGlass.Reflectance = 0.30
		doorGlass:SetAttribute("FacadeExact", true)
		for _, hx in { -0.09, 0.09 } do
			Geometry.box({
				name = "EntranceHandle",
				size = Vector3.new(0.04, 0.42, 0.05),
				position = Vector3.new(doorX + hx, 1.12, fz + frontSignDir * 0.175),
				color = COLORS.metalSilver,
				parent = model,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = not hasOpenEntry,
			})
		end
		if not withDeck then
			Geometry.box({
				name = "EntranceStep",
				size = Vector3.new(doorW + 0.35, 0.14, 0.28),
				position = Vector3.new(doorX, 0.07, fz + frontSignDir * 0.14),
				color = trimColor,
				parent = model,
				material = Enum.Material.Granite,
			})
		end

		if interiorKind and not pilotiSide then
			buildGroundShell(model, {
				kind = interiorKind,
				ox = ox,
				oz = oz,
				width = width,
				depth = depth,
				floorHeight = floorHeight,
				floors = floors,
				dir = frontSignDir,
				usable = usable,
				sfTop = sfTop,
				doorX = doorX,
				doorW = doorW,
				wallColor = groundColor,
				wallMaterial = groundMat,
			})
		end
	end

	-- 외부 설비: 히어로·검증 정면 건물에는 배수관·도시가스 입상관·계량기·실외기(템플릿 훅 우선), 일반 건물은 경량 1~2파트
	local pipeX = ox + width / 2 - 0.14
	local pipeZ = fz + frontSignDir * 0.07
	Geometry.box({
		name = "DrainPipe",
		size = Vector3.new(0.09, totalHeight - 0.2, 0.09),
		position = Vector3.new(pipeX, totalHeight / 2, pipeZ),
		color = COLORS.pipeGray,
		parent = model,
		material = Enum.Material.Metal,
		canCollide = false,
	})
	local meterX = ox - width / 2 + 0.26
	local meterZ = fz + frontSignDir * 0.06
	if isHero then
		Geometry.box({
			name = "ElectricMeter",
			size = Vector3.new(0.30, 0.44, 0.10),
			position = Vector3.new(meterX, 1.48, meterZ),
			color = COLORS.meterBox,
			parent = model,
			material = Enum.Material.Metal,
			canCollide = false,
		})
		local gasX = ox - width / 2 + 0.62
		local gasH = math.min(totalHeight - 0.4, math.max(2.4, floorHeight * 1.4))
		Geometry.box({
			name = "GasPipeRiser",
			size = Vector3.new(0.055, gasH, 0.055),
			position = Vector3.new(gasX, gasH / 2 + 0.1, fz + frontSignDir * 0.055),
			color = COLORS.gasYellow,
			parent = model,
			material = Enum.Material.Metal,
			castShadow = false,
			canCollide = false,
		})
		if
			not placeWallPropTemplate(
				"FacadeGasMeterBox",
				model,
				Vector3.new(gasX + 0.12, 1.18, fz + frontSignDir * 0.08),
				0.56,
				if facing == "south" then 0 else 180,
				"MeterBox"
			)
		then
			Geometry.box({
				name = "GasMeterBox",
				size = Vector3.new(0.24, 0.30, 0.14),
				position = Vector3.new(gasX + 0.12, 1.38, fz + frontSignDir * 0.08),
				color = Color3.fromRGB(196, 200, 204),
				parent = model,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
		end
	elseif isVerified then
		Geometry.box({
			name = "ElectricMeter",
			size = Vector3.new(0.30, 0.44, 0.10),
			position = Vector3.new(meterX, 1.48, meterZ),
			color = COLORS.meterBox,
			parent = model,
			material = Enum.Material.Metal,
			castShadow = false,
			canCollide = false,
		})
	end
	-- 뒷벽 벽걸이 실외기 (히어로 건물만 FacadeAcOutdoorUnit 템플릿 우선 배치, 비히어로는 제거해 파트 절감)
	if isHero then
		local wallAcY = if floors >= 2 then floorHeight + 0.65 else 2.25
		local wallAcX = ox + width / 2 - 0.75
		local wallAcZ = oz - frontSignDir * (depth / 2 + 0.16)
		if
			not placeWallPropTemplate(
				"FacadeAcOutdoorUnit",
				model,
				Vector3.new(wallAcX, wallAcY - 0.28, wallAcZ),
				0.62,
				if facing == "south" then 180 else 0,
				"ACUnitBody"
			)
		then
			Geometry.box({
				name = "WallAC",
				size = Vector3.new(0.78, 0.56, 0.28),
				position = Vector3.new(wallAcX, wallAcY, wallAcZ),
				color = COLORS.acBody,
				parent = model,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
			})
			Geometry.box({
				name = "WallACGrille",
				size = Vector3.new(0.42, 0.42, 0.04),
				position = Vector3.new(wallAcX - 0.12, wallAcY, wallAcZ - frontSignDir * 0.145),
				color = COLORS.acGrille,
				parent = model,
				material = Enum.Material.Metal,
				castShadow = false,
				canCollide = false,
			})
		end
	end

	-- 층간 띠 몰딩 (Cornice / Floor Band)
	for f = 1, floors - 1 do
		local band = Geometry.box({
			name = string.format("FloorBand_%d", f),
			size = Vector3.new(width + 0.14, 0.18, depth + 0.14),
			position = Vector3.new(ox, f * floorHeight, oz),
			color = trimColor,
			parent = model,
			material = Enum.Material.Concrete,
		})
		band:SetAttribute("FacadeExact", true)
	end

	-- 상단 코니스 트림 (옥상 슬래브 하단 몰딩)
	local cornice = Geometry.box({
		name = "CorniceTrim",
		size = Vector3.new(width + 0.24, 0.22, depth + 0.24),
		position = Vector3.new(ox, totalHeight - 0.11, oz),
		color = trimColor,
		parent = model,
		material = Enum.Material.Concrete,
	})
	cornice:SetAttribute("FacadeExact", true)

	-- 1층 정면·배면 파시아 프레임 + 어닝 + 간판 보드 (돌출 폭 0.30m 이하 유지)
	local hasMainSign: boolean = not noSign
		and (not isVerified or (params.signText ~= nil and params.signText ~= ""))
	local fasciaColor = if stoneFascia then Color3.fromRGB(62, 60, 58) else style.fascia
	local fasciaMat = if stoneFascia then Enum.Material.Slate else Enum.Material.Concrete
	if noSign then
		-- 순수 주택/빌라/관리동: 빌라 현판명이 있으면 출입구 상단에 깔끔한 명패만 부착
		if params.signText and params.signText ~= "" then
			local sideZ = if facing == "south" then oz + depth / 2 else oz - depth / 2
			local signDir = if facing == "south" then 1 else -1
			local dirRotY = if facing == "south" then 0 else 180
			Geometry.sign(model, {
				name = "BuildingNameplate",
				size = Vector3.new(math.min(width * 0.45, 3.2), 0.65, 0.12),
				position = Vector3.new(ox, floorHeight - 0.55, sideZ + signDir * 0.14),
				text = params.signText,
				textColor = autoTextColor(signBg),
				backgroundColor = signBg,
				rotationY = dirRotY,
				doubleSided = false,
				maxDistance = 220,
			})
		end
	else
		for _, dir in { "south", "north" } do
			local isPrimary = dir == facing
			local sideZ = if dir == "south" then oz + depth / 2 else oz - depth / 2
			local signDir = if dir == "south" then 1 else -1
			local dirRotY = if dir == "south" then 0 else 180

			-- 파시아 배경 프레임 (StoneFrame / StoneFrame_Back: sfTop+awningH 위에 비충돌 배치)
			Geometry.box({
				name = if isPrimary then "StoneFrame" else "StoneFrame_Back",
				size = Vector3.new(width + 0.08, fasciaH, 0.18),
				position = Vector3.new(ox, fasciaCy, sideZ + signDir * 0.09),
				color = fasciaColor,
				parent = model,
				material = fasciaMat,
			})

			-- 어닝/캐노피 바 (sfTop 바로 위, 유리/출입문 침범 0건)
			Geometry.box({
				name = if isPrimary then "Awning" else "Awning_Back",
				size = Vector3.new(width * 0.92, awningH, 0.28),
				position = Vector3.new(ox, awningCy, sideZ + signDir * 0.16),
				color = awningColor,
				parent = model,
				material = Enum.Material.SmoothPlastic,
			})

			-- 1층 간판 보드 (벽면에서 0.28m 이내; shopSigns 배열이 있으면 다중 점포 분할 배치)
			local shopSigns = params.shopSigns
			if not noSign and type(shopSigns) == "table" and #shopSigns > 1 then
				local nSigns = #shopSigns
				local totalSpan = width * 0.92
				local slotW = totalSpan / nSigns
				for sIdx, sText in shopSigns do
					local sx = ox - totalSpan / 2 + slotW * (sIdx - 0.5)
					local slotBg = if sIdx == 1
						then signBg
						else SIGN_BG_COLORS[((math.floor(h / 7) + sIdx) % #SIGN_BG_COLORS) + 1]
					Geometry.sign(model, {
						name = string.format(
							"%s_%d",
							if isPrimary then "ShopSign" else "ShopSign_Back",
							sIdx
						),
						size = Vector3.new(slotW - 0.14, signH, 0.14),
						position = Vector3.new(sx, fasciaCy, sideZ + signDir * 0.20),
						text = tostring(sText),
						textColor = autoTextColor(slotBg),
						backgroundColor = slotBg,
						rotationY = dirRotY,
						doubleSided = false,
						maxDistance = 280,
					})
				end
			elseif hasMainSign then
				Geometry.sign(model, {
					name = if isPrimary then "ShopSign" else "ShopSign_Back",
					size = Vector3.new(width * 0.88, signH, 0.14),
					position = Vector3.new(ox, fasciaCy, sideZ + signDir * 0.20),
					text = signText,
					textColor = autoTextColor(signBg),
					backgroundColor = signBg,
					rotationY = dirRotY,
					doubleSided = false,
					maxDistance = 280,
				})
			end

			-- 2층 띠간판 (SubShopSign: 2층 창대 아래 스팬드럴 배치로 2층 창문 침범 0건)
			if floors >= 2 and subSignText then
				Geometry.sign(model, {
					name = if isPrimary then "SubShopSign" else "SubShopSign_Back",
					size = Vector3.new(width * 0.86, subSignH, 0.14),
					position = Vector3.new(ox, subSignCy, sideZ + signDir * 0.18),
					text = subSignText,
					textColor = autoTextColor(subSignBg),
					backgroundColor = subSignBg,
					rotationY = dirRotY,
					doubleSided = false,
					maxDistance = 280,
				})
			end
		end

		-- 동/서 측면(남북 도로변 상가의 정면 역할): 연속 1층 유리로 파트 절감, 개방 필로티 측면은 유리 생략
		for _, side in { "west", "east" } do
			local sx = if side == "east" then 1 else -1
			local sideX = ox + sx * (width / 2)
			local sideRotY = if side == "east" then 90 else -90
			local isOpenPilotiSide = (side == "east" and pilotiSide == "right")
				or (side == "west" and pilotiSide == "left")
			Geometry.box({
				name = "StoneFrame_" .. side,
				size = Vector3.new(0.18, fasciaH, depth + 0.08),
				position = Vector3.new(sideX + sx * 0.09, fasciaCy, oz),
				color = fasciaColor,
				parent = model,
				material = fasciaMat,
			})
			if hasMainSign then
				Geometry.sign(model, {
					name = "ShopSign_" .. side,
					size = Vector3.new(depth * 0.86, signH, 0.14),
					position = Vector3.new(sideX + sx * 0.20, fasciaCy, oz),
					text = signText,
					textColor = autoTextColor(signBg),
					backgroundColor = signBg,
					rotationY = sideRotY,
					doubleSided = false,
					maxDistance = 280,
				})
			end
			if floors >= 2 and subSignText then
				Geometry.sign(model, {
					name = "SubShopSign_" .. side,
					size = Vector3.new(depth * 0.84, subSignH, 0.14),
					position = Vector3.new(sideX + sx * 0.18, subSignCy, oz),
					text = subSignText,
					textColor = autoTextColor(subSignBg),
					backgroundColor = subSignBg,
					rotationY = sideRotY,
					doubleSided = false,
					maxDistance = 280,
				})
			end
			if not fullPiloti and not isOpenPilotiSide then
				local usableSide = math.max(depth * 0.78, 2.2)
				local sideCols = math.clamp(math.floor(usableSide / 2.8 + 0.5), 2, 4)
				local paneD = usableSide / sideCols
				-- 측면 1층 음영 실내 배면 + 카운터 힌트 + 맑은 상가 유리
				Geometry.box({
					name = "InteriorBacking_" .. side .. "_1",
					size = Vector3.new(0.025, sfH - 0.04, usableSide - 0.04),
					position = Vector3.new(sideX + sx * 0.025, sfCy, oz),
					color = COLORS.roomBack,
					parent = model,
					material = Enum.Material.SmoothPlastic,
					castShadow = false,
					canCollide = false,
				})
				Geometry.box({
					name = "RoomHint_" .. side .. "_1",
					size = Vector3.new(0.022, 0.72, math.max(0.4, usableSide - 0.28)),
					position = Vector3.new(sideX + sx * 0.046, sfBase + 0.42, oz),
					color = COLORS.roomHint,
					parent = model,
					material = Enum.Material.SmoothPlastic,
					castShadow = false,
					canCollide = false,
				})
				local sGlass = Geometry.box({
					name = "Storefront_" .. side .. "_1",
					size = Vector3.new(0.05, sfH, usableSide - 0.04),
					position = Vector3.new(sideX + sx * 0.08, sfCy, oz),
					color = COLORS.storefront,
					parent = model,
					material = Enum.Material.Glass,
					transparency = 0.68,
					castShadow = false,
					canCollide = false,
				})
				sGlass.Reflectance = 0.28
				sGlass:SetAttribute("FacadeExact", true)
				for m = 0, sideCols do
					local mz = oz - usableSide / 2 + paneD * m
					Geometry.box({
						name = string.format("Mullion_%s_%d", side, m + 1),
						size = Vector3.new(0.12, sfH + 0.06, 0.08),
						position = Vector3.new(sideX + sx * 0.115, sfCy, mz),
						color = frameColor,
						parent = model,
						material = Enum.Material.Metal,
						castShadow = false,
						canCollide = false,
					})
				end
				Geometry.box({
					name = "Awning_" .. side,
					size = Vector3.new(0.26, awningH, depth * 0.88),
					position = Vector3.new(sideX + sx * 0.16, awningCy, oz),
					color = awningColor,
					parent = model,
					material = Enum.Material.Fabric,
					castShadow = false,
					canCollide = false,
				})
				local sideKick = Geometry.box({
					name = "StorefrontKickplate_" .. side,
					size = Vector3.new(0.14, 0.24, usableSide),
					position = Vector3.new(sideX + sx * 0.08, 0.12, oz),
					color = Color3.fromRGB(82, 86, 92),
					parent = model,
					material = Enum.Material.Granite,
					castShadow = false,
					canCollide = false,
				})
				sideKick:SetAttribute("Role", "StorefrontKickplate")
			end
		end
	end

	-- 검증된 화강석 파시아 건물의 1층 코너 메탈 실버 줄눈 띠 (07_corner_shop_NE 실측)
	if isVerified and stoneFascia and not piloti and not noSign then
		for _, bandY in { 1.15, 2.35 } do
			for _, sideXSign in { -1, 1 } do
				local pierW = math.max(0.32, math.min(0.65, width * 0.08))
				Geometry.box({
					name = "StoneRevealBand",
					size = Vector3.new(pierW, 0.04, 0.05),
					position = Vector3.new(
						ox + sideXSign * (width / 2 - pierW / 2),
						bandY,
						fz + frontSignDir * 0.04
					),
					color = Color3.fromRGB(190, 194, 200),
					parent = model,
					material = Enum.Material.Metal,
					castShadow = false,
					canCollide = false,
				})
			end
		end
	end

	-- 코발트블루 도로명주소 건물번호판 (로드뷰 검증 건물, 번지 숫자 추출 가능 시)
	if isVerified and type(record.name) == "string" then
		local num = string.match(record.name, "(%d+%-?%d*)%s*$")
		if num then
			local px = ox + width / 2 - 0.36
			local pz = fz + frontSignDir * 0.08
			local plateRot = if facing == "south" then 0 else 180
			Geometry.sign(model, {
				name = "AddressPlate",
				size = Vector3.new(0.28, 0.24, 0.05),
				position = Vector3.new(px, 1.75, pz),
				text = num,
				textColor = Color3.fromRGB(246, 248, 252),
				backgroundColor = Color3.fromRGB(22, 62, 138),
				rotationY = plateRot,
				doubleSided = false,
				maxDistance = 90,
			})
		end
		-- 상가 앞 소형 적백 라바콘(로드뷰 03/19 실측, 벽면 0.36m 안쪽 배치로 차도 침범 0건)
		if not noSign and not piloti and (h % 5) < 2 then
			local cx = ox - width / 2 + 0.55
			local cz = fz + frontSignDir * 0.34
			Geometry.box({
				name = "RoadConeBase",
				size = Vector3.new(0.32, 0.06, 0.32),
				position = Vector3.new(cx, 0.03, cz),
				color = Color3.fromRGB(36, 38, 42),
				parent = model,
				material = Enum.Material.Rubber,
				canCollide = false,
			})
			Geometry.box({
				name = "RoadConeBody",
				size = Vector3.new(0.20, 0.56, 0.20),
				position = Vector3.new(cx, 0.34, cz),
				color = Color3.fromRGB(218, 56, 36),
				parent = model,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
			})
			Geometry.box({
				name = "RoadConeBand",
				size = Vector3.new(0.22, 0.14, 0.22),
				position = Vector3.new(cx, 0.42, cz),
				color = Color3.fromRGB(244, 244, 244),
				parent = model,
				material = Enum.Material.SmoothPlastic,
				canCollide = false,
			})
		end
	end

	-- 세로 간판 (벽면에서 0.28m 이내 돌출로 인접 건물 충돌 방지)
	if verticalSignText and floors >= 2 then
		local vHeight = math.min(floorHeight * 1.7, totalHeight - 1.1)
		Geometry.sign(model, {
			name = "VerticalSign",
			size = Vector3.new(0.56, vHeight, 0.18),
			position = Vector3.new(
				ox + width / 2 + 0.16,
				floorHeight + vHeight * 0.35,
				fz - frontSignDir * 0.42
			),
			text = verticalSignText :: string,
			textColor = COLORS.signText,
			backgroundColor = vertSignBg,
			rotationY = 90,
			doubleSided = true,
			maxDistance = 280,
		})
	end

	-- 전면 목재 데크 + 난간 (출입문 구간은 비워 동선을 열고 벽면에서 0.32m 이내 유지)
	if withDeck then
		local deckDepth = 0.30
		local deckW = width * 0.78
		local deckL = ox - deckW / 2
		local deckR = ox + deckW / 2
		local dz = if facing == "south"
			then depth / 2 + deckDepth / 2
			else -depth / 2 - deckDepth / 2
		Geometry.box({
			name = "Deck",
			size = Vector3.new(deckW, 0.15, deckDepth),
			position = Vector3.new(ox, 0.08, oz + dz),
			color = Color3.fromRGB(146, 110, 72),
			parent = model,
			material = Enum.Material.WoodPlanks,
		})
		local gapL = frontDoorX - frontDoorW / 2 - 0.15
		local gapR = frontDoorX + frontDoorW / 2 + 0.15
		local railZ = oz
			+ dz
			+ if facing == "south" then deckDepth / 2 - 0.04 else -deckDepth / 2 + 0.04
		for _, seg in { { deckL, math.min(deckR, gapL) }, { math.max(deckL, gapR), deckR } } do
			local segW = seg[2] - seg[1]
			if segW >= 0.4 then
				Geometry.box({
					name = "DeckRail",
					size = Vector3.new(segW, 0.82, 0.08),
					position = Vector3.new((seg[1] + seg[2]) / 2, 0.50, railZ),
					color = Color3.fromRGB(120, 90, 60),
					parent = model,
					material = Enum.Material.Wood,
				})
			end
		end
	end

	-- 2층 이상 상층부: wood_curtainwall 스타일이면 청색 반사유리 커튼월, 아니면 일반 창호 그리드
	if floors >= 2 then
		if style.name == "wood_curtainwall" then
			local cwHeight = (floors - 1) * floorHeight - 0.55
			local cwCenterY = floorHeight + cwHeight / 2 + 0.12
			local cwWidth = width * 0.90
			for _, dir in { "south", "north" } do
				local sideZ = if dir == "south" then oz + depth / 2 else oz - depth / 2
				local signDir = if dir == "south" then 1 else -1
				local cwGlass = Geometry.box({
					name = "CurtainWallGlass_" .. dir,
					size = Vector3.new(cwWidth, cwHeight, 0.12),
					position = Vector3.new(ox, cwCenterY, sideZ + signDir * 0.07),
					color = COLORS.curtainGlass,
					parent = model,
					material = Enum.Material.Glass,
					transparency = 0.40,
					castShadow = false,
					canCollide = false,
				})
				cwGlass.Reflectance = 0.40
				cwGlass:SetAttribute("FacadeExact", true)
				local mullions = columns + 1
				for m = 0, mullions do
					local mx = ox - cwWidth / 2 + (cwWidth / mullions) * m
					Geometry.box({
						name = string.format("CurtainWallMullion_%s_%d", dir, m + 1),
						size = Vector3.new(0.08, cwHeight + 0.06, 0.15),
						position = Vector3.new(mx, cwCenterY, sideZ + signDir * 0.09),
						color = COLORS.doorFrame,
						parent = model,
						material = Enum.Material.Metal,
					})
				end
			end
		end

		for _, dir in { "south", "north" } do
			local wz = if dir == "south" then oz + depth / 2 else oz - depth / 2
			Geometry.windowGrid(model, {
				name = "Upper_" .. dir,
				centerX = ox,
				fz = wz,
				facing = dir :: any,
				width = width,
				floors = floors - 1,
				floorHeight = floorHeight,
				baseY = floorHeight,
				columns = columns,
				windowWidth = 1.8,
				windowHeight = 1.6,
				color = if style.name == "wood_curtainwall"
					then COLORS.curtainGlass
					else COLORS.window,
			})
		end
		local sideCols = math.max(2, math.floor(depth / 3.8))
		for _, dir in { "west", "east" } do
			local wx = if dir == "east" then ox + width / 2 else ox - width / 2
			Geometry.windowGrid(model, {
				name = "Upper_" .. dir,
				centerX = ox,
				fz = oz,
				centerZ = oz,
				fx = wx,
				facing = dir :: any,
				width = depth,
				floors = floors - 1,
				floorHeight = floorHeight,
				baseY = floorHeight,
				columns = sideCols,
				windowWidth = 1.8,
				windowHeight = 1.6,
				color = if style.name == "wood_curtainwall"
					then COLORS.curtainGlass
					else COLORS.window,
			})
		end
	end

	-- 옥상 바닥 마감 캡 (경사지붕은 벽면에 flush 정렬해 처마 아래로 튀어나오지 않게 함)
	local capPad = if roofType == "flat" then 0.0 else 0.0
	Geometry.box({
		name = "RoofCap",
		size = Vector3.new(width + capPad, 0.16, depth + capPad),
		position = Vector3.new(ox, totalHeight + 0.08, oz),
		color = if roofType == "flat" then (ROOF_COLORS[roofType] or COLORS.roof) else trimColor,
		parent = model,
		material = Enum.Material.Concrete,
	})

	if roofType == "flat" then
		-- 평지붕: 건물 외장과 일치하는 내측 정렬 파라펫 (동·서 inset 으로 모서리 Z-fighting 0건) + 계단실
		local parapet = if facade
				and facade.roof
				and facade.roof.parapetHeight > 0
			then facade.roof.parapetHeight
			else 0.85
		local pt = 0.28
		model:SetAttribute("parapetHeight", parapet)
		local edges = {
			{ size = Vector3.new(width, parapet, pt), off = Vector3.new(0, 0, depth / 2 - pt / 2) },
			{
				size = Vector3.new(width, parapet, pt),
				off = Vector3.new(0, 0, -depth / 2 + pt / 2),
			},
			{
				size = Vector3.new(pt, parapet, math.max(0.4, depth - 2 * pt)),
				off = Vector3.new(width / 2 - pt / 2, 0, 0),
			},
			{
				size = Vector3.new(pt, parapet, math.max(0.4, depth - 2 * pt)),
				off = Vector3.new(-width / 2 + pt / 2, 0, 0),
			},
		}
		for _, edge in edges do
			local pp = Geometry.box({
				name = "Parapet",
				size = edge.size,
				position = Vector3.new(ox, totalHeight + parapet / 2, oz) + edge.off,
				color = parapetColor,
				parent = model,
				material = bodyMat,
			})
			if bodyCladding then
				pp:SetAttribute("Cladding", bodyCladding)
			else
				pp:SetAttribute("FacadeExact", true)
			end
		end

		if floors >= 2 then
			local sh = Geometry.box({
				name = "Stairhouse",
				size = Vector3.new(math.min(2.8, width * 0.36), 2.35, math.min(3.8, depth * 0.46)),
				position = Vector3.new(ox + width * 0.22, totalHeight + 1.18, oz),
				color = bodyColor,
				parent = model,
				material = Enum.Material.Plaster,
			})
			sh:SetAttribute("Cladding", "dryvit")
		end

		-- 평지붕 옥상 실외기 (경사지붕에는 절대 올리지 않음 — 강남1길 77 등 지붕 관통 방지)
		local acCount = 1 + (math.floor(h / 43) % 2)
		local acBaseX = ox - width * 0.25
		local acBaseZ = oz - depth * 0.18
		for i = 1, acCount do
			local acX = acBaseX + (i - 1) * 1.15
			local acY = totalHeight + 0.16 + 0.42
			Geometry.box({
				name = string.format("ACUnit_%d", i),
				size = Vector3.new(0.9, 0.84, 0.45),
				position = Vector3.new(acX, acY, acBaseZ),
				color = COLORS.acBody,
				parent = model,
				material = Enum.Material.Metal,
			})
			Geometry.box({
				name = string.format("ACGrille_%d", i),
				size = Vector3.new(0.52, 0.52, 0.06),
				position = Vector3.new(acX - 0.1, acY + 0.04, acBaseZ + 0.24),
				color = COLORS.acGrille,
				parent = model,
				material = Enum.Material.Metal,
			})
		end
	else
		-- 경사/모임 지붕 (RoofKit.pitched: 진짜 삼각 쐐기 + 슁글/기와/골강판)
		buildPitchedOrHipRoof(
			model,
			ox,
			oz,
			width,
			depth,
			totalHeight,
			roofType,
			trimColor,
			bodyColor,
			bodyMat,
			bodyCladding,
			facade
		)
	end

	-- 옥상 간판 기둥 2개
	if withRoofSign then
		for _, sx in { 1, -1 } do
			Geometry.box({
				name = "RoofSignPole",
				size = Vector3.new(0.25, 2.5, 0.25),
				position = Vector3.new(ox + sx * width * 0.3, totalHeight + 1.25, oz),
				color = COLORS.roof,
				parent = model,
				material = Enum.Material.Metal,
			})
		end
	end

	-- 교회 첨탑 및 십자가 (강남1길 88-7 안동강남교회 등: 북동/북서 도로변 코너에 벽돌 탑신 + 청색 세로창 + 노란 첨탑 + 십자가)
	if params.spire == true then
		local towerW = 2.6
		local towerH = totalHeight + 2.4
		local tx = ox + width / 2 - towerW / 2 - 0.1
		local tz = oz - depth / 2 + towerW / 2 + 0.1
		Geometry.box({
			name = "SpireTower",
			size = Vector3.new(towerW, towerH, towerW),
			position = Vector3.new(tx, towerH / 2, tz),
			color = Color3.fromRGB(168, 126, 96),
			parent = model,
			material = Enum.Material.Brick,
		})
		Geometry.box({
			name = "SpireCornerGlass",
			size = Vector3.new(1.5, towerH - 2.2, 0.16),
			position = Vector3.new(tx, towerH / 2 + 0.3, tz - towerW / 2 - 0.06),
			color = Color3.fromRGB(48, 108, 168),
			parent = model,
			material = Enum.Material.Glass,
			transparency = 0.18,
			canCollide = false,
		})
		-- 노란색 3단 피라미드 첨탑
		local spireColor = Color3.fromRGB(232, 184, 42)
		for step = 1, 3 do
			local sw = towerW * (1.0 - (step - 1) * 0.28)
			local sh = 1.25
			Geometry.box({
				name = string.format("SpireCone_%d", step),
				size = Vector3.new(sw, sh, sw),
				position = Vector3.new(tx, towerH + (step - 0.5) * sh, tz),
				color = spireColor,
				parent = model,
				material = Enum.Material.Metal,
			})
		end
		-- 상단 십자가
		local crossBaseY = towerH + 3.75
		Geometry.box({
			name = "SpireCrossVert",
			size = Vector3.new(0.18, 1.8, 0.18),
			position = Vector3.new(tx, crossBaseY + 0.9, tz),
			color = Color3.fromRGB(242, 242, 238),
			parent = model,
			material = Enum.Material.Neon,
		})
		Geometry.box({
			name = "SpireCrossHoriz",
			size = Vector3.new(1.1, 0.18, 0.18),
			position = Vector3.new(tx, crossBaseY + 1.2, tz),
			color = Color3.fromRGB(242, 242, 238),
			parent = model,
			material = Enum.Material.Neon,
		})
	end

	model:SetAttribute("blockId", record.id)
	model:SetAttribute("verified", record.verified == true)
	model:SetAttribute("roofType", roofType)
	-- 키트가 스스로 고른 스타일·외장재을 어트리뷰트로 기록한다(ExteriorPbr·KitFacade 힌트).
	model:SetAttribute("style", style.name)
	if bodyCladding then
		model:SetAttribute("cladding", bodyCladding)
		model:SetAttribute("facadeProfile", true)
	end
	if interiorKind then
		model:SetAttribute("interior", interiorKind)
	end

	return model
end

return Shophouse
