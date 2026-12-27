--!strict
-- 강남8길 남측 21동 (47-11·53·15·58·47-10·56·47-7·19·49·52·23·47-3·27·45·46·35·41·42-1·42·40·34, BACKLOG H6 inner-42 고밀도 업그레이드).
-- 근거: 네이버 거리뷰 Level-L 고해상도 크롭(2026-12-26 열람)
--   서측 골목: qTEMGr6AfBthxlrl6J6fgA, Bck60F-UP9hDu0o1y0eegg, HkYW4UwYgAu5fh0jhqiENw,
--     jRsDIJN_h8uoE0v8J1y0Hw, LlP4jLFpQ5VMO6JOV8s8Fg, Y65sSN6dVdSZBZbdKk583g,
--     nlQxV7fxocyuhmmwLUlmHQ, X8g06MQTvyUzdi-YTOiOSA, dJSLWjerHDp9Ffb9bVktRA
--   중앙 골목: IxQW_hpKzRk6_EZBcvB1HQ, q5cYtKdI1Y5PRRhu3VkwGQ, 38phBezP26dEcx_8W1SVwg,
--     ODtdqMbfDv3eq3Bu8bJzaw, 4KQ2Y3qIuIE7O158-4ilBQ, Pcd8q-cBDmm4CnvRKJkiYw
--   동측 사선 골목: UN1Lq5SY05oTd3OCR4z1kw, kvTUhZClMpKvSicqzyeNmg, zPYdqJjF3b7VdvaGizCfUw,
--     l4CzrOF3bT95SkVLAuOyfA, 4YwYihiw_lMHP9frk0ckFA, MPBbGf6YTpwYkx08cK7khg,
--     vuyRwCpYLCZBYwm3SF0rqQ, ruASqVhXlK7WwFMs7HIHbA, COQRGu2Pe65iC0DSXRgtMw,
--     CT1byLlTG6vycirFs0F-Pg
--   남측 횡단 골목: 0jAzilTL2-y63Q3vRpU03Q, QlVpRzxDItIbWBtxdQTcdw, RabY3m1TqUW-49zo-EobmA.
-- 전화번호·인물 사진·차량번호·URL·정치 현수막·제3자 로고는 옮기지 않는다(HANDOVER §3).

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local SILVER = rgb(196, 200, 204)
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WOOD = Enum.Material.WoodPlanks
local NEON = Enum.Material.Neon
local SHINGLE = Enum.Material.RoofShingles
local CLAY_TILE = Enum.Material.ClayRoofTiles
local GLASS_BLUE = rgb(62, 108, 144)
local GLASS_DARK = rgb(44, 56, 66)
local GLASS_GREEN = rgb(58, 96, 86)
local STAIN_COL = rgb(118, 114, 108)
local GAS_YELLOW = rgb(232, 194, 42)
local LEAF_DARK = rgb(62, 98, 52)
local LEAF_MID = rgb(78, 116, 58)

local DIR_E = V(1, 0, 0)
local DIR_W = V(-1, 0, 0)
local DIR_S = V(0, 0, 1)
local DIR_N = V(0, 0, -1)

local Gangnam8South: { [string]: (Model) -> () } = {}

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
	"^GroundFiller",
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

-- doorAt 으로 옮긴 출입문 안쪽 통로(문 중심 ±1.25m, 안쪽 3.8m)를 막는 실내 가구만 치운다.
local function clearDoorAisle(model: Model, face: Dress.Face, doorU: number)
	for _, d in model:GetChildren() do
		if d.Name == "Landmark" or not d:IsA("BasePart") then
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
			pos.X + hx > doorU - 1.25
			and pos.X - hx < doorU + 1.25
			and pos.Z + hz > -3.8
			and pos.Z - hz < 0.25
			and pos.Y - hy < 2.4
		then
			d:Destroy()
		end
	end
end

-- 필로티·비상가(noSign)·비실내·실내 상가를 모두 지면 base=0 기준으로 안전하게 연다.
local function openModel(
	model: Model,
	opts: { doorAt: number?, everything: boolean?, facing: Vector3 }
): (Dress.Building?, boolean)
	local hasInterior = model:FindFirstChild("ShopFloor") ~= nil
	local isKitPiloti = model:FindFirstChild("PilotiSlab") ~= nil
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	local body = model:FindFirstChild("Body") or model:FindFirstChild("ShopFloor")
	if not body or not body:IsA("BasePart") then
		return nil, false
	end
	if isKitPiloti then
		return Dress.open(model, {
			everything = true,
			noRoofGear = true,
			pilotiFacing = opts.facing,
		}),
			false
	end
	if not hasMark then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		tmp.Position = body.Position + opts.facing * 10
		tmp.Parent = model
		return Dress.open(model, { everything = true, noRoofGear = true }), false
	end
	if not hasInterior and opts.everything then
		return Dress.open(model, { everything = true, noRoofGear = true }), false
	end
	local b = Dress.open(model, {
		doorAt = if hasInterior then opts.doorAt else nil,
		noRoofGear = true,
	})
	if b then
		stripExtra(model)
	end
	return b, hasInterior
end

-- 1층 실내(ShopFloor) 통로 확보·동적 필러·좌우 충돌벽(CanQuery=false)·측면 마감
local function prepareInterior(
	model: Model,
	b: Dress.Building,
	shopFloor: BasePart,
	doorU: number,
	groundH: number,
	sideLook: Dress.Look,
	coreLook: Dress.Look
): (number, number)
	local h = b.W * 0.5
	stripShellFront(model)
	clearDoorAisle(model, b.front, doorU)

	local rel = b.front.cf:ToObjectSpace(shopFloor.CFrame)
	local sx, sy, sz = shopFloor.Size.X * 0.5, shopFloor.Size.Y * 0.5, shopFloor.Size.Z * 0.5
	local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
	local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
	local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
	local pos = rel.Position / SPM
	local roomU0 = pos.X - hx - 0.2
	local roomU1 = pos.X + hx + 0.2
	local roomD = -(pos.Z - hz) + 0.2

	if roomU0 > -h + 0.06 then
		Dress.mass(b.front, "FillerL", -h, roomU0, 0, groundH, 0, b.D, coreLook)
	end
	if roomU1 < h - 0.06 then
		Dress.mass(b.front, "FillerE", roomU1, h, 0, groundH, 0, b.D, coreLook)
	end
	local bu0 = math.max(-h, roomU0)
	local bu1 = math.min(h, roomU1)
	if roomD < b.D - 0.06 and bu1 - bu0 > 0.05 then
		Dress.mass(b.front, "FillerB", bu0, bu1, 0, groundH, roomD, b.D, coreLook)
	end

	local invLook: Dress.Look = { color = WHITE }
	for _, seg in { { bu0, doorU - 0.95 }, { doorU + 0.95, bu1 } } do
		if seg[2] - seg[1] > 0.08 then
			local col = Dress.box(
				b.front,
				"FrontCollider",
				(seg[1] + seg[2]) * 0.5,
				groundH * 0.5,
				-0.1,
				seg[2] - seg[1],
				groundH,
				0.2,
				invLook,
				true
			)
			col.Transparency = 1
			col.CastShadow = false
			col.CanQuery = false
		end
	end

	for _, sf in { b.left, b.right, b.back } do
		Dress.wall(sf, "GroundWrap", -sf.width * 0.5, sf.width * 0.5, 0, groundH, 0.08, sideLook)
	end
	return bu0, bu1
end

-- 1층 실내 유무 분기: ShopFloor가 있으면 prepareInterior, 없으면 GroundCore 통 몸통.
local function finishGround(
	model: Model,
	b: Dress.Building,
	doorU: number,
	groundH: number,
	sideLook: Dress.Look,
	coreLook: Dress.Look
): (boolean, number, number)
	stripExtra(model)
	local shopFloor = model:FindFirstChild("ShopFloor")
	local h = b.W * 0.5
	if shopFloor and shopFloor:IsA("BasePart") then
		local bu0, bu1 = prepareInterior(model, b, shopFloor, doorU, groundH, sideLook, coreLook)
		return true, bu0, bu1
	end
	Dress.mass(b.front, "GroundCore", -h, h, 0, groundH, 0, b.D, coreLook)
	return false, -h, h
end

-- 실사 소형 식생 배치(MeshTemplates.placeShrub 직접 호출 — 구형 관목 0건)
local function placePlant(
	f: Dress.Face,
	name: string,
	u: number,
	vBase: number,
	w: number,
	su: number,
	sv: number,
	sw: number,
	col: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local cf = f.cf * CFrame.new(V(u, vBase, w) * SPM)
	local lv = cf.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	MeshTemplates.placeShrub(f.parent, {
		positionM = cf.Position / SPM,
		sizeM = V(su, sv, sw),
		yawRad = yaw,
		kind = kind or "pot_plant",
		color = col,
		role = "LandmarkShrub",
		name = name,
		canCollide = false,
		castShadow = math.min(su, sv) > 0.3,
	})
end

-- 화분 + 흙 + 실사 관목 1세트(4파트)
local function pottedPlant(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	potW: number,
	potH: number,
	bushW: number,
	bushH: number,
	potCol: Color3,
	leafCol: Color3?
)
	Dress.box(
		f,
		"PlantPot",
		u,
		vBase + potH * 0.5,
		w,
		potW,
		potH,
		potW,
		{ color = potCol, family = "painted_concrete" }
	)
	Dress.box(
		f,
		"PotRim",
		u,
		vBase + potH - 0.03,
		w,
		potW + 0.05,
		0.06,
		potW + 0.05,
		{ color = potCol, family = "painted_concrete" }
	)
	Dress.box(
		f,
		"PotSoil",
		u,
		vBase + potH - 0.015,
		w,
		potW - 0.04,
		0.02,
		potW - 0.04,
		{ color = rgb(64, 52, 42) }
	)
	placePlant(
		f,
		"PotFoliage",
		u,
		vBase + potH - 0.02,
		w,
		bushW,
		bushH,
		bushW,
		leafCol or LEAF_MID,
		"pot_plant"
	)
end

-- 커튼월·계단실·다칸 창문 멀리언 격자를 1파트로 합친다.
local function weldedGrid(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	cols: number,
	rows: number,
	barT: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local function addPiece(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	local depth = barT + 0.02
	for i = 0, cols do
		local px = -width * 0.5 + width * i / cols
		addPiece(V(barT, height + barT, depth), V(px, 0, 0))
	end
	for j = 0, rows do
		local py = -height * 0.5 + height * j / rows
		addPiece(V(width + barT, barT, depth), V(0, py, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v, w, width, barT, depth, look)
	end
end

-- 실내 구간 [bu0, bu1] 내부로 안전하게 클램프한 쇼윈도 유리(유리 1 + 용접 프레임 1 = 2파트).
local function shopPane(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	hasInterior: boolean,
	bu0: number,
	bu1: number,
	tint: Color3,
	frameCol: Color3,
	wOff: number?
)
	local cu0 = if hasInterior then math.max(u0, bu0 + 0.08) else u0
	local cu1 = if hasInterior then math.min(u1, bu1 - 0.08) else u1
	if cu1 - cu0 < 0.25 then
		return
	end
	local mid, su = (cu0 + cu1) * 0.5, cu1 - cu0
	local cy, sv = (v0 + v1) * 0.5, v1 - v0
	local wz = wOff or 0.05
	if hasInterior then
		local pane = Dress.pane(f, mid, cy, su, sv, tint, 0.5)
		pane.CFrame = f.cf * CFrame.new(V(mid, cy, wz) * SPM)
	else
		Dress.box(f, "WindowGlass", mid, cy, wz, su, sv, 0.04, {
			color = tint,
			reflect = 0.2,
		}, true)
	end
	local cols = math.clamp(math.floor(su / 1.45), 1, 4)
	weldedGrid(
		f,
		"ShopMullions",
		mid,
		cy,
		wz + 0.035,
		su,
		sv,
		cols,
		1,
		0.06,
		{ color = frameCol, material = METAL }
	)
end

-- 반복 난간·방범창을 1파트 UnionOperation 으로 합친다.
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	solid: boolean?,
	horizBars: number?
)
	local pieces: { BasePart } = {}
	local function addPiece(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	if horizBars and horizBars >= 2 then
		for i = 0, horizBars - 1 do
			local py = 0.08 + (height - 0.14) * i / (horizBars - 1)
			addPiece(V(width, 0.045, 0.045), V(0, py, 0))
		end
		local posts = math.max(2, bars)
		for i = 0, posts do
			local px = -width * 0.5 + width * i / posts
			addPiece(V(0.055, height, 0.055), V(px, height * 0.5, 0))
		end
	else
		addPiece(V(width, 0.055, 0.055), V(0, height - 0.04, 0))
		addPiece(V(width, 0.05, 0.05), V(0, 0.1, 0))
		local count = math.max(2, bars)
		for i = 0, count do
			local px = -width * 0.5 + width * i / count
			local bw = if i == 0 or i == count then 0.06 else 0.032
			addPiece(V(bw, height, bw), V(px, height * 0.5, 0))
		end
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = solid == true
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v + height - 0.04, w, width, 0.06, 0.06, look, solid)
	end
end

-- 내42 고밀도 창문(틀 + 유리 + 멀리언 격자 + 화강석 창대 + 창대 아래 빗물 얼룩 + 선택 인방/방범창)
local function detailWin(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	frameCol: Color3,
	glassCol: Color3,
	opts: {
		w: number?,
		cols: number?,
		rows: number?,
		sill: Color3?,
		lintel: Color3?,
		stain: boolean?,
		bars: Color3?,
		deepFrame: boolean?,
	}?
)
	local o = opts or {}
	local wz = o.w or 0
	local fr: Dress.Look = { color = frameCol, material = METAL }
	local nCols = o.cols or 2
	local nRows = o.rows or 1
	local frameD = if o.deepFrame then 0.14 else 0.07
	Dress.box(f, "Frame", u, v, wz + frameD * 0.5, su + 0.14, sv + 0.14, frameD, fr)
	Dress.box(f, "WindowGlass", u, v, wz + frameD - 0.015, su, sv, 0.03, {
		color = glassCol,
		reflect = 0.2,
	})
	if nCols >= 2 or nRows >= 2 then
		weldedGrid(
			f,
			"WinFrame",
			u,
			v,
			wz + frameD + 0.012,
			su + 0.02,
			sv + 0.02,
			nCols,
			nRows,
			0.055,
			fr
		)
	end
	if o.sill then
		Dress.box(
			f,
			"Sill",
			u,
			v - sv * 0.5 - 0.095,
			wz + 0.08,
			su + 0.26,
			0.09,
			0.16,
			{ color = o.sill, family = "granite_panel" }
		)
	end
	if o.stain ~= false then
		local stain = Dress.box(
			f,
			"SillStain",
			u,
			v - sv * 0.5 - 0.24,
			wz + 0.008,
			su * 0.94,
			0.2,
			0.012,
			{ color = STAIN_COL, family = "painted_concrete" }
		)
		stain.Transparency = 0.45
		stain.CastShadow = false
	end
	if o.lintel then
		Dress.box(
			f,
			"WinLintel",
			u,
			v + sv * 0.5 + 0.11,
			wz + 0.085,
			su + 0.3,
			0.11,
			0.16,
			{ color = o.lintel, family = "granite_panel" }
		)
	end
	if o.bars then
		weldedRail(
			f,
			"SecurityBars",
			u,
			v - sv * 0.5 + 0.02,
			wz + frameD + 0.06,
			su - 0.04,
			sv - 0.04,
			math.max(4, math.floor(su / 0.22)),
			{ color = o.bars, material = METAL }
		)
	end
end

-- 측·후면 창문(틀 + 유리 + 창대 + 미세 얼룩 = 4파트, 측후면 민벽 방지, 돌출 <= 0.09m)
local function sideWins(
	faces: { Dress.Face },
	levels: { number },
	frameCol: Color3,
	glassCol: Color3,
	ks: { number }?,
	sillCol: Color3?,
	tight: boolean?
)
	local offsets = ks or { -0.28, 0.28 }
	local sill = sillCol or rgb(156, 156, 154)
	for _, sf in faces do
		for _, lv in levels do
			for _, k in offsets do
				local wu = sf.width * k
				local wz = if tight then 0.0 else 0.01
				Dress.box(sf, "Frame", wu, lv, wz + 0.03, 1.38, 1.28, 0.06, {
					color = frameCol,
					material = METAL,
				})
				Dress.box(sf, "WindowGlass", wu, lv, wz + 0.055, 1.24, 1.14, 0.025, {
					color = glassCol,
					reflect = 0.18,
				})
				Dress.box(sf, "Sill", wu, lv - 0.65, wz + 0.045, 1.48, 0.07, 0.08, {
					color = sill,
					family = "granite_panel",
				})
				local st = Dress.box(sf, "SillStain", wu, lv - 0.78, wz + 0.008, 1.2, 0.18, 0.01, {
					color = STAIN_COL,
					family = "painted_concrete",
				})
				st.Transparency = 0.5
				st.CastShadow = false
			end
		end
	end
end

-- 외벽 석재·타일·드라이비트 줄눈 코스(수평 + 엇갈림 세로 줄눈을 청크별 Dress.weld 로 합침, 돌출 0.01m)
local function flushWeld(f: Dress.Face, pieces: { BasePart }, name: string, look: Dress.Look)
	if #pieces == 0 then
		return
	end
	if #pieces == 1 then
		local only = pieces[1]
		only.Name = name
		only.CanCollide = false
		only.CanTouch = false
		only.CastShadow = false
		only.Color = look.color
		only.CFrame = f.cf * only.CFrame
		return
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CastShadow = false
		mesh.CFrame = f.cf * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
	end
end

local function panelJoints(
	f: Dress.Face,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	color: Color3,
	wOff: number?
)
	local wz = wOff or 0.008
	local look: Dress.Look = { color = color }
	local pieces: { BasePart } = {}
	local function push(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
		if #pieces >= 22 then
			flushWeld(f, pieces, "PanelJointGrid", look)
			pieces = {}
		end
	end
	local row = 0
	for lv = v0, v1, dv do
		push(V(f.width - 0.04, 0.02, 0.014), V(0, lv, wz))
		if du > 0 and lv + dv <= v1 + 0.08 then
			local startU = -f.width * 0.5 + 0.65 + (row % 2) * (du * 0.5)
			for ju = startU, f.width * 0.5 - 0.3, du do
				push(V(0.018, dv, 0.014), V(ju, lv + dv * 0.5, wz))
			end
		end
		row += 1
	end
	flushWeld(f, pieces, "PanelJointGrid", look)
end

-- 수평 사이딩·벽돌 띠 코스(수평선만 Dress.weld 로 합침)
local function horizCourses(
	f: Dress.Face,
	v0: number,
	v1: number,
	dv: number,
	color: Color3,
	wOff: number?,
	thick: number?
)
	local wz = wOff or 0.008
	local th = thick or 0.022
	local look: Dress.Look = { color = color }
	local pieces: { BasePart } = {}
	for lv = v0, v1, dv do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(f.width - 0.04, th, 0.016) * SPM
		p.Position = V(0, lv, wz) * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
		if #pieces >= 20 then
			flushWeld(f, pieces, "CourseLines", look)
			pieces = {}
		end
	end
	flushWeld(f, pieces, "CourseLines", look)
end

-- 커튼월 1세트(유리 1 + 용접 격자 1 = 2파트)
local function curtainBay(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	cols: number,
	rows: number,
	frameCol: Color3,
	glassCol: Color3,
	reflect: number?
)
	Dress.box(
		f,
		"WindowGlass",
		u,
		v,
		w,
		su,
		sv,
		0.04,
		{ color = glassCol, reflect = reflect or 0.3 },
		true
	)
	weldedGrid(
		f,
		"CurtainGrid",
		u,
		v,
		w + 0.035,
		su,
		sv,
		cols,
		rows,
		0.06,
		{ color = frameCol, material = METAL }
	)
end

-- 수평 루버 스크린(42·40번지 붉은 세로 루버 포인트)을 1파트 UnionOperation 으로 합친다.
local function weldedLouvers(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	depth: number,
	slats: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local function addPiece(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	addPiece(V(0.07, height, depth), V(-width * 0.5 + 0.035, 0, 0))
	addPiece(V(0.07, height, depth), V(width * 0.5 - 0.035, 0, 0))
	local count = math.max(3, slats)
	for i = 0, count - 1 do
		local py = -height * 0.5 + 0.08 + (height - 0.16) * i / (count - 1)
		addPiece(V(width, 0.06, depth), V(0, py, 0))
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v, w, width, height, depth, look)
	end
end

-- 원형 부조 링(47-10 남측벽 원형 장식)을 1파트 UnionOperation 으로 합친다.
local function weldedRing(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	radius: number,
	ringT: number,
	depth: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local segs = 12
	local segLen = 2 * math.pi * radius / segs + ringT * 0.45
	for i = 0, segs - 1 do
		local a = (i + 0.5) * 2 * math.pi / segs
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = V(segLen, ringT, depth) * SPM
		p.CFrame = CFrame.new(V(math.cos(a) * radius, math.sin(a) * radius, 0) * SPM)
			* CFrame.Angles(0, 0, a + math.pi * 0.5)
		p.Parent = f.parent
		table.insert(pieces, p)
	end
	local ok, mesh, center = pcall(Dress.weld, pieces, name, look)
	if ok and mesh then
		mesh.CanCollide = false
		mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
		mesh.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v, w, radius * 2, radius * 2, depth, look)
	end
end

-- 간판 케이스 + 조명 암/램프 + 야간 점등 Dress.sign
local function signBox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	depth: number,
	caseCol: Color3,
	boardCol: Color3,
	labels: { Dress.Label },
	lamps: number?
)
	local caseLook: Dress.Look = { color = caseCol, material = METAL }
	Dress.box(f, "SignCase", u, v, w, su + 0.12, sv + 0.12, depth, caseLook)
	Dress.box(
		f,
		"SignLipTop",
		u,
		v + sv * 0.5 + 0.05,
		w + depth * 0.35,
		su + 0.14,
		0.04,
		0.08,
		caseLook
	)
	Dress.box(
		f,
		"SignLipBot",
		u,
		v - sv * 0.5 - 0.05,
		w + depth * 0.35,
		su + 0.14,
		0.04,
		0.08,
		caseLook
	)
	Dress.sign(f, u, v, w + depth * 0.5 + 0.055, su, sv, boardCol, labels)
	local nLamps = lamps or 0
	if nLamps > 0 then
		for i = 0, nLamps - 1 do
			local lu = u - su * 0.5 + su * (i + 0.5) / nLamps
			Dress.box(
				f,
				"SignLampArm",
				lu,
				v + sv * 0.5 + 0.16,
				w + depth * 0.5 + 0.24,
				0.035,
				0.035,
				0.52,
				{ color = rgb(186, 190, 194), material = METAL }
			)
			Dress.box(
				f,
				"SignLamp",
				lu,
				v + sv * 0.5 + 0.13,
				w + depth * 0.5 + 0.52,
				0.26,
				0.07,
				0.14,
				{ color = rgb(232, 234, 236), material = METAL }
			)
			Dress.box(
				f,
				"SignLampGlow",
				lu,
				v + sv * 0.5 + 0.09,
				w + depth * 0.5 + 0.52,
				0.2,
				0.025,
				0.09,
				{ color = rgb(255, 236, 196), material = NEON }
			)
		end
	end
end

-- 어닝 + 하부 금속 갈비대(ribs) + 상단 롤러 케이스
local function awningWithRibs(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	clothCol: Color3,
	ribCol: Color3?
)
	Dress.awning(f, u, v, su, out, drop, clothCol)
	local mLook: Dress.Look = { color = ribCol or rgb(58, 60, 64), material = METAL }
	Dress.box(f, "AwningRollBox", u, v + 0.05, 0.09, su + 0.08, 0.14, 0.16, mLook)
	Dress.box(f, "AwningFrontBar", u, v - drop, out, su + 0.02, 0.045, 0.045, mLook)
	local ribs = math.max(3, math.floor(su / 1.4) + 1)
	local slopeLen = math.sqrt(out * out + drop * drop)
	local pitch = math.atan2(drop, out)
	for i = 0, ribs - 1 do
		local ru = u - su * 0.5 + 0.08 + (su - 0.16) * i / (ribs - 1)
		local rib = Dress.box(
			f,
			"AwningRib",
			ru,
			v - drop * 0.5 - 0.03,
			out * 0.5,
			0.035,
			0.035,
			slopeLen,
			mLook
		)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop * 0.5 - 0.03, out * 0.5) * SPM)
			* CFrame.Angles(pitch, 0, 0)
	end
end

-- 롤러 셔터 박스 + 좌우 가이드 레일 + 닫힌 슬랫(선택)
local function shutterBox(
	f: Dress.Face,
	u: number,
	vTop: number,
	w: number,
	su: number,
	sh: number,
	boxCol: Color3,
	slatCol: Color3,
	closedRatio: number?
)
	local boxLook: Dress.Look = { color = boxCol, family = "metal_panel" }
	local trackLook: Dress.Look = { color = rgb(72, 74, 78), material = METAL }
	Dress.box(f, "ShutterBox", u, vTop - 0.16, w + 0.09, su + 0.14, 0.32, 0.24, boxLook, true)
	Dress.box(
		f,
		"ShutterTrackL",
		u - su * 0.5 - 0.04,
		vTop - sh * 0.5,
		w + 0.05,
		0.08,
		sh,
		0.09,
		trackLook
	)
	Dress.box(
		f,
		"ShutterTrackR",
		u + su * 0.5 + 0.04,
		vTop - sh * 0.5,
		w + 0.05,
		0.08,
		sh,
		0.09,
		trackLook
	)
	local ratio = closedRatio or 0
	if ratio > 0.05 then
		local ch = (sh - 0.32) * ratio
		local cy = vTop - 0.32 - ch * 0.5
		Dress.box(f, "ShutterPanel", u, cy, w + 0.04, su, ch, 0.05, {
			color = slatCol,
			family = "metal_panel",
		}, true)
		local slats = math.max(3, math.floor(ch / 0.22))
		for i = 1, slats do
			local sy = vTop - 0.32 - ch * i / (slats + 1)
			Dress.box(f, "ShutterSlat", u, sy, w + 0.07, su - 0.04, 0.022, 0.018, {
				color = rgb(146, 148, 152),
			})
		end
	end
end

-- 에어컨 실외기 + 받침 브래킷 + 원형 팬 + 배관 커버/호스(7파트)
local function acUnit(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	opts: { bracket: boolean?, col: Color3?, hoseUp: number?, pad: boolean? }?
)
	local o = opts or {}
	local bodyCol = o.col or rgb(232, 232, 226)
	local bodyLook: Dress.Look = { color = bodyCol, family = "metal_panel" }
	local metalDark: Dress.Look = { color = rgb(78, 82, 86), material = METAL }
	local cy = vBase + 0.34
	Dress.box(f, "ACUnit", u, cy, w + 0.18, 0.84, 0.62, 0.34, bodyLook)
	local fan = Dress.box(f, "ACFan", u - 0.14, cy, w + 0.36, 0.03, 0.44, 0.44, {
		color = rgb(52, 56, 60),
		material = METAL,
	})
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame = f.cf
		* CFrame.new(V(u - 0.14, cy, w + 0.36) * SPM)
		* CFrame.Angles(0, math.pi * 0.5, 0)
	Dress.box(f, "ACVent", u + 0.24, cy, w + 0.355, 0.22, 0.46, 0.02, {
		color = rgb(186, 188, 184),
	})
	if o.bracket then
		for _, s in { -0.32, 0.32 } do
			Dress.box(f, "ACBracket", u + s, vBase + 0.01, w + 0.19, 0.045, 0.045, 0.38, metalDark)
			local strut = Dress.box(
				f,
				"ACStrut",
				u + s,
				vBase - 0.15,
				w + 0.13,
				0.035,
				0.34,
				0.035,
				metalDark
			)
			strut.CFrame = f.cf
				* CFrame.new(V(u + s, vBase - 0.15, w + 0.13) * SPM)
				* CFrame.Angles(0.65, 0, 0)
		end
	elseif o.pad then
		Dress.box(
			f,
			"ACPad",
			u,
			vBase * 0.5 + 0.03,
			w + 0.19,
			0.96,
			math.max(0.06, vBase + 0.03),
			0.44,
			{
				color = rgb(156, 156, 152),
				family = "painted_concrete",
			}
		)
	end
	local hUp = o.hoseUp or 0.95
	Dress.box(f, "ACHose", u + 0.46, cy + hUp * 0.45, w + 0.07, 0.065, hUp, 0.065, {
		color = rgb(214, 212, 204),
	})
	Dress.box(f, "ACPipeCap", u + 0.46, cy + hUp * 0.92, w + 0.06, 0.11, 0.11, 0.09, metalDark)
end

-- 수직 노란 가스관 + 계량기함 + 전기계량기/통신단자함(7~8파트)
local function gasAndMeter(f: Dress.Face, u: number, vTop: number, w: number, hasMeters: boolean?)
	local gasLook: Dress.Look = { color = GAS_YELLOW, material = METAL }
	Dress.box(f, "GasPipe", u, vTop * 0.5, w + 0.04, 0.055, vTop, 0.055, gasLook)
	for _, lv in { 1.4, math.min(vTop - 0.6, 3.8), math.min(vTop - 0.4, 6.8) } do
		if lv < vTop - 0.2 then
			Dress.box(f, "GasClamp", u, lv, w + 0.03, 0.1, 0.035, 0.07, {
				color = rgb(84, 86, 90),
				material = METAL,
			})
		end
	end
	if hasMeters ~= false then
		Dress.box(f, "GasMeterBox", u + 0.22, 1.48, w + 0.075, 0.32, 0.38, 0.14, {
			color = rgb(214, 212, 206),
			family = "metal_panel",
		})
		Dress.box(f, "GasDial", u + 0.22, 1.52, w + 0.15, 0.12, 0.09, 0.015, {
			color = rgb(44, 48, 52),
		})
		Dress.box(f, "ElecMeter", u - 0.24, 1.52, w + 0.07, 0.28, 0.36, 0.12, {
			color = rgb(198, 200, 202),
			family = "metal_panel",
		})
		Dress.box(f, "CableBox", u - 0.24, 2.02, w + 0.06, 0.24, 0.22, 0.1, {
			color = rgb(164, 168, 172),
			family = "metal_panel",
		})
	end
end

-- 수직 우수관(선홈통) + 상단 호퍼 + 하단 엘보 + 고정 밴드(6파트)
local function downpipe(f: Dress.Face, u: number, v0: number, v1: number, w: number, col: Color3?)
	local pLook: Dress.Look = { color = col or rgb(116, 120, 126), material = METAL }
	local len = v1 - v0
	Dress.box(f, "Downpipe", u, (v0 + v1) * 0.5, w + 0.045, 0.085, len, 0.085, pLook)
	Dress.box(f, "PipeHopper", u, v1 - 0.14, w + 0.06, 0.18, 0.18, 0.14, pLook)
	Dress.box(f, "PipeShoe", u, v0 + 0.1, w + 0.1, 0.095, 0.12, 0.18, pLook)
	for _, k in { 0.22, 0.55, 0.82 } do
		Dress.box(f, "PipeClamp", u, v0 + len * k, w + 0.035, 0.13, 0.04, 0.09, {
			color = rgb(72, 74, 78),
			material = METAL,
		})
	end
end

-- 외벽 스테인리스 후드 환기구(2파트)
local function wallVent(f: Dress.Face, u: number, v: number, w: number, col: Color3?)
	local vLook: Dress.Look = { color = col or SILVER, material = METAL }
	Dress.box(f, "VentBase", u, v, w + 0.02, 0.2, 0.2, 0.035, vLook)
	Dress.box(f, "VentHood", u, v - 0.02, w + 0.06, 0.17, 0.15, 0.08, vLook)
end

-- 외벽 CCTV 카메라(3파트)
local function cctvCam(f: Dress.Face, u: number, v: number, w: number)
	Dress.box(f, "CCTVArm", u, v, w + 0.07, 0.045, 0.045, 0.14, {
		color = rgb(224, 224, 222),
		material = METAL,
	})
	Dress.box(f, "CCTVBody", u, v - 0.02, w + 0.18, 0.09, 0.085, 0.18, {
		color = WHITE,
		material = METAL,
	})
	Dress.box(f, "CCTVLens", u, v - 0.02, w + 0.275, 0.055, 0.055, 0.02, { color = INK })
end

-- 외벽 등기구 / 현관 벽부등(4파트)
local function wallSconce(f: Dress.Face, u: number, v: number, w: number, frameCol: Color3?)
	local mLook: Dress.Look = { color = frameCol or INK, material = METAL }
	Dress.box(f, "LampPlate", u, v, w + 0.02, 0.1, 0.16, 0.035, mLook)
	Dress.box(f, "LampArm", u, v + 0.02, w + 0.09, 0.04, 0.04, 0.13, mLook)
	Dress.box(f, "LampCap", u, v + 0.08, w + 0.16, 0.16, 0.05, 0.16, mLook)
	Dress.box(f, "LampBulb", u, v - 0.03, w + 0.16, 0.11, 0.17, 0.11, {
		color = rgb(255, 228, 174),
		material = NEON,
	})
end

-- 벽부형 우편함 뱅크 + 우편함 명찰(4~5파트)
local function mailboxBank(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	cols: number,
	boxCol: Color3,
	labelText: string?
)
	local width = math.clamp(cols * 0.2, 0.34, 1.35)
	Dress.box(f, "MailFrame", u, v, w + 0.055, width + 0.05, 0.36, 0.11, {
		color = rgb(62, 64, 68),
		material = METAL,
	})
	Dress.box(f, "MailBox", u, v, w + 0.075, width, 0.31, 0.11, {
		color = boxCol,
		material = METAL,
	})
	for i = 0, cols - 1 do
		local su = u - width * 0.5 + width * (i + 0.5) / cols
		Dress.box(f, "MailSlot", su, v + 0.08, w + 0.135, width / cols - 0.05, 0.025, 0.015, {
			color = INK,
		})
	end
	if labelText then
		Dress.sign(f, u, v - 0.05, w + 0.145, width * 0.85, 0.12, nil, {
			{ text = labelText, color = WHITE, sx = 0.88, sy = 0.8, thick = 0.01 },
		}, { lit = false })
	end
end

-- 입식 빨간 우체통(POST, 4파트)
local function standMailbox(f: Dress.Face, u: number, vBase: number, w: number, col: Color3?)
	local red = col or rgb(194, 40, 38)
	local rLook: Dress.Look = { color = red, material = METAL }
	Dress.box(f, "MailPost", u, vBase + 0.52, w, 0.055, 1.04, 0.055, rLook)
	Dress.box(f, "MailHead", u, vBase + 1.08, w + 0.03, 0.28, 0.36, 0.2, rLook)
	Dress.box(f, "MailLid", u, vBase + 1.27, w + 0.04, 0.31, 0.05, 0.23, rLook)
	Dress.sign(f, u, vBase + 1.12, w + 0.145, 0.22, 0.14, nil, {
		{ text = "POST", color = WHITE, sx = 0.9, sy = 0.78, thick = 0.01 },
	}, { lit = false })
end

-- 유리문/벽면 공지·안내 카드(작은 비점등 명패)
local function noticeSheet(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	boardCol: Color3,
	text: string?,
	textCol: Color3?
)
	if text and text ~= "" then
		Dress.sign(f, u, v, w, su, sv, boardCol, {
			{ text = text, color = textCol or INK, sx = 0.88, sy = 0.8, thick = 0.01 },
		}, { lit = false })
	else
		Dress.box(f, "NoticeCard", u, v, w, su, sv, 0.015, { color = boardCol })
	end
end

-- 비실내 주거/로비 현관문 디테일 세트(틀 + 유리/문짝 + 트랜섬 + 손잡이 + 푸시플레이트 + 키패드 + 계단 + 매트)
local function entryDoor(
	f: Dress.Face,
	u: number,
	w: number,
	dw: number,
	dh: number,
	opts: {
		frameCol: Color3?,
		leafCol: Color3?,
		handleCol: Color3?,
		step: boolean?,
		matCol: Color3?,
		keypad: boolean?,
		transom: boolean?,
		noticeText: string?,
	}?
)
	local o = opts or {}
	local frLook: Dress.Look = { color = o.frameCol or INK, material = METAL }
	local hLook: Dress.Look = { color = o.handleCol or SILVER, material = METAL }
	local bodyH = if o.transom then dh - 0.42 else dh
	Dress.box(f, "DoorFrameL", u - dw * 0.5 - 0.04, dh * 0.5, w + 0.04, 0.08, dh, 0.09, frLook)
	Dress.box(f, "DoorFrameR", u + dw * 0.5 + 0.04, dh * 0.5, w + 0.04, 0.08, dh, 0.09, frLook)
	Dress.box(f, "DoorFrameT", u, dh + 0.04, w + 0.04, dw + 0.16, 0.08, 0.09, frLook)
	Dress.box(f, "DoorLeaf", u, bodyH * 0.5, w + 0.025, dw, bodyH, 0.04, {
		color = o.leafCol or GLASS_DARK,
		reflect = 0.24,
	})
	if o.transom then
		Dress.box(f, "DoorMidBar", u, bodyH + 0.02, w + 0.045, dw, 0.055, 0.06, frLook)
		Dress.box(f, "DoorTransom", u, bodyH + 0.22, w + 0.025, dw, 0.36, 0.035, {
			color = rgb(36, 48, 58),
			reflect = 0.22,
		})
	end
	Dress.box(f, "DoorHandle", u + dw * 0.22, 1.12, w + 0.075, 0.04, 0.56, 0.05, hLook)
	Dress.box(f, "PushPlate", u + dw * 0.22, 1.12, w + 0.05, 0.12, 0.34, 0.015, hLook)
	if o.keypad ~= false then
		Dress.box(f, "DoorKeypad", u + dw * 0.5 + 0.13, 1.32, w + 0.05, 0.11, 0.22, 0.04, {
			color = rgb(38, 40, 44),
			material = METAL,
		})
		Dress.box(f, "KeypadLED", u + dw * 0.5 + 0.13, 1.37, w + 0.075, 0.06, 0.03, 0.01, {
			color = rgb(110, 210, 255),
			material = NEON,
		})
	end
	if o.step then
		Dress.box(f, "DoorStep", u, 0.08, w + 0.34, dw + 0.3, 0.16, 0.64, {
			color = rgb(164, 162, 158),
			family = "granite_panel",
		})
	end
	local mat = Dress.box(f, "DoorMat", u, 0.018, w + 0.36, math.min(dw - 0.1, 1.05), 0.024, 0.52, {
		color = o.matCol or rgb(54, 58, 60),
		family = "painted_concrete",
	})
	mat.CastShadow = false
	if o.noticeText then
		noticeSheet(f, u - dw * 0.22, 1.38, w + 0.06, 0.26, 0.34, WHITE, o.noticeText, INK)
	end
end

-- 워크어블 1층 상가 출입문 장식(CanCollide=false, 문 구멍 [doorU-0.95, doorU+0.95] x [0..2.48] 100% 개방 유지!)
local function shopDoorTrim(
	f: Dress.Face,
	doorU: number,
	w: number,
	frameCol: Color3,
	handleCol: Color3,
	matCol: Color3
)
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	local hLook: Dress.Look = { color = handleCol, material = METAL }
	-- 좌우 바깥 문틀(구멍 외곽 ±0.98) + 상단 트랜섬(v > 2.48)
	Dress.box(f, "ShopJambL", doorU - 0.98, 1.34, w + 0.04, 0.07, 2.68, 0.1, frLook)
	Dress.box(f, "ShopJambR", doorU + 0.98, 1.34, w + 0.04, 0.07, 2.68, 0.1, frLook)
	Dress.box(f, "ShopTransomBar", doorU, 2.52, w + 0.04, 2.02, 0.07, 0.1, frLook)
	Dress.box(f, "ShopTransom", doorU, 2.68, w + 0.03, 1.9, 0.28, 0.04, {
		color = rgb(34, 42, 48),
		reflect = 0.22,
	})
	Dress.box(f, "ShopDoorHandleL", doorU - 0.88, 1.15, w + 0.08, 0.04, 0.52, 0.05, hLook)
	Dress.box(f, "ShopPushPlateL", doorU - 0.88, 1.15, w + 0.05, 0.09, 0.3, 0.015, hLook)
	local mat = Dress.box(f, "ShopMat", doorU, 0.015, w + 0.42, 1.15, 0.025, 0.56, {
		color = matCol,
		family = "painted_concrete",
	})
	mat.CastShadow = false
end

-- 평지붕 4면 파라펫(네 면 벽 4 + 용접 두겁돌 1 + 지붕 바닥 1 = 6파트)
local function cleanParapet(
	b: Dress.Building,
	top: number,
	ph: number,
	look: Dress.Look,
	copingCol: Color3
)
	local h = b.W * 0.5
	local capLook: Dress.Look = { color = copingCol, material = METAL }
	for _, sf in { b.front, b.back, b.left, b.right } do
		local span = if sf == b.front or sf == b.back then sf.width else sf.width - 0.36
		Dress.box(sf, "Parapet", 0, top + ph * 0.5, -0.1, span, ph, 0.2, look, true)
	end
	local pieces: { BasePart } = {}
	local function addCap(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = b.folder
		table.insert(pieces, p)
	end
	local cy = top + ph + 0.04
	addCap(V(b.W + 0.08, 0.08, 0.26), V(0, cy, -0.1))
	addCap(V(b.W + 0.08, 0.08, 0.26), V(0, cy, -b.D + 0.1))
	addCap(V(0.26, 0.08, b.D - 0.36), V(-h + 0.1, cy, -b.D * 0.5))
	addCap(V(0.26, 0.08, b.D - 0.36), V(h - 0.1, cy, -b.D * 0.5))
	local ok, ring, center = pcall(Dress.weld, pieces, "RoofCoping", capLook)
	if ok and ring then
		ring.CanCollide = false
		ring.CFrame = b.front.cf * center
		ring.Parent = b.folder
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
	end
	Dress.mass(b.front, "RoofFloor", -h + 0.2, h - 0.2, top - 0.1, top + 0.04, 0.2, b.D - 0.2, {
		color = rgb(118, 120, 122),
		material = CONCRETE,
	})
end

-- 평지붕 옥상 설비(옥탑 계단실 + 스테인리스 물탱크 + 옥상 배기관 + 난간)
local function rooftopGear(
	b: Dress.Building,
	top: number,
	stairU: number,
	stairLook: Dress.Look,
	opts: {
		hasTank: boolean?,
		hasRail: boolean?,
		stairW: number?,
		stairD: number?,
		stairH: number?,
		noStairHead: boolean?,
	}?
)
	local o = opts or {}
	local F = b.front
	local sw = math.min(o.stairW or 2.5, b.W * 0.42)
	local sd = math.min(o.stairD or 3.1, b.D * 0.38)
	local sh = o.stairH or 2.35
	local su = math.clamp(stairU, -b.W * 0.5 + sw * 0.5 + 0.35, b.W * 0.5 - sw * 0.5 - 0.35)
	local d0 = math.max(0.7, b.D * 0.28)
	local d1 = math.min(b.D - 0.6, d0 + sd)
	if not o.noStairHead then
		Dress.mass(F, "StairHead", su - sw * 0.5, su + sw * 0.5, top, top + sh, d0, d1, stairLook)
		Dress.box(
			F,
			"StairHeadCap",
			su,
			top + sh + 0.08,
			-(d0 + d1) * 0.5,
			sw + 0.2,
			0.14,
			(d1 - d0) + 0.2,
			{
				color = rgb(84, 86, 90),
				family = "metal_panel",
			}
		)
		Dress.box(F, "RoofDoor", su, top + 1.05, -d0 + 0.04, 0.92, 1.98, 0.05, {
			color = rgb(116, 120, 124),
			material = METAL,
		})
		Dress.box(F, "RoofDoorHandle", su + 0.32, top + 1.0, -d0 + 0.08, 0.04, 0.18, 0.05, {
			color = INK,
			material = METAL,
		})
		Dress.box(F, "StairHeadVent", su, top + sh - 0.36, -d0 + 0.03, 0.85, 0.36, 0.04, {
			color = GLASS_DARK,
			reflect = 0.18,
		})
	end

	if o.hasTank ~= false then
		local tankU = if su >= 0 then -b.W * 0.25 else b.W * 0.25
		local tankZ = -b.D * 0.64
		local tankLook: Dress.Look =
			{ color = rgb(202, 206, 210), material = METAL, reflect = 0.22 }
		local standLook: Dress.Look = { color = rgb(88, 92, 96), material = METAL }
		Dress.box(F, "TankStand", tankU, top + 0.35, tankZ, 1.15, 0.08, 1.15, standLook)
		for _, lx in { -0.46, 0.46 } do
			for _, lz in { -0.46, 0.46 } do
				Dress.box(
					F,
					"TankLeg",
					tankU + lx,
					top + 0.18,
					tankZ + lz,
					0.06,
					0.36,
					0.06,
					standLook
				)
			end
		end
		local tank = Dress.box(F, "WaterTank", tankU, top + 1.18, tankZ, 1.56, 1.18, 1.18, tankLook)
		tank.Shape = Enum.PartType.Cylinder
		tank.CFrame = F.cf
			* CFrame.new(V(tankU, top + 1.18, tankZ) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		local lid = Dress.box(F, "TankLid", tankU, top + 1.98, tankZ, 0.16, 1.24, 1.24, tankLook)
		lid.Shape = Enum.PartType.Cylinder
		lid.CFrame = F.cf
			* CFrame.new(V(tankU, top + 1.98, tankZ) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
		Dress.box(F, "TankPipe", tankU + 0.66, top + 0.6, tankZ, 0.06, 1.1, 0.06, standLook)
	end

	-- 옥상 환기 배기관 2개
	for _, vu in { -b.W * 0.32, b.W * 0.32 } do
		Dress.box(F, "RoofVentPipe", vu, top + 0.38, -b.D * 0.26, 0.12, 0.72, 0.12, {
			color = SILVER,
			material = METAL,
		})
		Dress.box(F, "RoofVentCap", vu, top + 0.78, -b.D * 0.26, 0.22, 0.06, 0.22, {
			color = rgb(146, 150, 154),
			material = METAL,
		})
	end

	if o.hasRail then
		weldedRail(F, "RoofRailF", 0, top + 0.42, -0.14, b.W - 0.5, 0.68, 12, {
			color = rgb(92, 96, 102),
			material = METAL,
		})
	end
end

-- 필로티 주차장 기본 1층(바닥 + 주차선 + 뒷벽 + 좌/우 로비 코어 + 전면·중간 기둥 + 어두운 천장 + 후면창)
local function pilotiBase(
	b: Dress.Building,
	pillarLook: Dress.Look,
	coreLook: Dress.Look,
	lobbySide: number, -- -1 좌측 로비, 1 우측 로비, 0 중앙/후면 코어
	lobbyW: number,
	padCol: Color3?,
	doorTint: Color3?,
	opts: {
		darkCeiling: boolean?,
		backWin: boolean?,
		stainFloor: boolean?,
		recessLobby: number?,
		backLook: Dress.Look?,
		checkerPad: boolean?,
		noNotice: boolean?,
		noPierL: boolean?,
		noPierR: boolean?,
		noParkLines: boolean?,
	}?
)
	local o = opts or {}
	local F = b.front
	local h = b.W * 0.5
	local backWallLook = o.backLook or coreLook
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D * 0.5, b.W - 0.08, 0.08, b.D - 0.08, {
		color = padCol or rgb(142, 140, 136),
		family = if o.checkerPad then "paving_block" else "painted_concrete",
	}, true)
	if o.checkerPad then
		-- 적·녹 교차 인터로킹 블록 패턴(강남8길 27 실측, 2개 순수 Color3 Union 용접)
		local redPieces: { BasePart } = {}
		local grnPieces: { BasePart } = {}
		local bw = (b.W - 1.4) / 6.2
		local bd = (b.D - 2.6) / 4.2
		for ix = 0, 5 do
			for iz = 0, 3 do
				local cx = -h + 0.95 + ix * ((b.W - 1.9) / 5)
				local cz = -0.85 - iz * ((b.D - 3.0) / 3)
				local p = Instance.new("Part")
				p.Anchored = true
				p.Size = V(bw, 0.01, bd) * SPM
				p.Position = V(cx, 0.083, cz) * SPM
				p.Parent = F.parent
				if (ix + iz) % 2 == 0 then
					table.insert(redPieces, p)
				else
					table.insert(grnPieces, p)
				end
			end
		end
		flushWeld(F, redPieces, "PilotiCheckerRed", { color = rgb(138, 72, 66) })
		flushWeld(F, grnPieces, "PilotiCheckerGrn", { color = rgb(76, 108, 74) })
	elseif o.stainFloor then
		-- 타이어 자국·빗물 얼룩 패치
		for _, sx in { -h * 0.42, 0.15, h * 0.34 } do
			local st =
				Dress.box(F, "PilotiStain", sx, 0.084, -b.D * 0.36, 1.15, 0.008, b.D * 0.48, {
					color = rgb(98, 92, 86),
					family = "painted_concrete",
				})
			st.Transparency = 0.52
			st.CastShadow = false
		end
	end
	Dress.mass(F, "PilotiBackCore", -h, h, 0, 3.4, b.D - 2.3, b.D, backWallLook)
	-- 주차 구획 흰 선 2줄
	local parkL = if lobbySide < 0 then -h + lobbyW + 0.4 else -h + 0.45
	local parkR = if lobbySide > 0 then h - lobbyW - 0.4 else h - 0.45
	if not o.noParkLines and parkR - parkL > 3.2 then
		local midP = (parkL + parkR) * 0.5
		for _, lu in { parkL + 0.18, midP, parkR - 0.18 } do
			local stripe =
				Dress.box(F, "ParkLine", lu, 0.088, -b.D * 0.36, 0.1, 0.012, b.D * 0.56, {
					color = rgb(236, 236, 232),
				})
			stripe.CastShadow = false
		end
	end
	if o.backWin then
		local winU = (parkL + parkR) * 0.5
		detailWin(F, winU, 2.05, 1.72, 0.88, INK, GLASS_DARK, {
			w = -(b.D - 2.28),
			cols = 2,
			stain = false,
			bars = rgb(62, 64, 68),
		})
	end
	local recess = o.recessLobby or 0
	local noticeOpt = if o.noNotice then nil else "공지"
	if lobbySide < 0 then
		Dress.mass(F, "LobbyCore", -h, -h + lobbyW, 0, 3.4, 0.06 + recess, b.D - 2.3, coreLook)
		if recess > 0.2 then
			Dress.box(
				F,
				"LobbySideWall",
				-h + lobbyW - 0.08,
				1.7,
				-recess * 0.5,
				0.16,
				3.4,
				recess,
				coreLook,
				true
			)
		end
		entryDoor(F, -h + lobbyW * 0.5, -0.02 - recess, lobbyW - 0.82, 2.32, {
			leafCol = doorTint or GLASS_DARK,
			transom = true,
			keypad = true,
			noticeText = noticeOpt,
		})
	elseif lobbySide > 0 then
		Dress.mass(F, "LobbyCore", h - lobbyW, h, 0, 3.4, 0.06 + recess, b.D - 2.3, coreLook)
		if recess > 0.2 then
			Dress.box(
				F,
				"LobbySideWall",
				h - lobbyW + 0.08,
				1.7,
				-recess * 0.5,
				0.16,
				3.4,
				recess,
				coreLook,
				true
			)
		end
		entryDoor(F, h - lobbyW * 0.5, -0.02 - recess, lobbyW - 0.82, 2.32, {
			leafCol = doorTint or GLASS_DARK,
			transom = true,
			keypad = true,
			noticeText = noticeOpt,
		})
	end
	local pL = if lobbySide < 0 then -h + lobbyW + 0.3 else -h + 0.35
	local pR = if lobbySide > 0 then h - lobbyW - 0.3 else h - 0.35
	if not o.noPierL then
		Dress.box(F, "PilotiPier", pL, 1.7, -0.35, 0.55, 3.4, 0.62, pillarLook, true)
		Dress.box(F, "PilotiPierMid", pL, 1.7, -b.D * 0.5, 0.5, 3.4, 0.55, pillarLook, true)
	end
	if not o.noPierR then
		Dress.box(F, "PilotiPier", pR, 1.7, -0.35, 0.55, 3.4, 0.62, pillarLook, true)
		Dress.box(F, "PilotiPierMid", pR, 1.7, -b.D * 0.5, 0.5, 3.4, 0.55, pillarLook, true)
	end
	if o.darkCeiling ~= false then
		Dress.box(F, "PilotiCeiling", 0, 3.35, -(b.D - 2.3) * 0.5, b.W - 0.12, 0.1, b.D - 2.34, {
			color = rgb(46, 48, 52),
			family = "painted_concrete",
		})
	end
	-- 필로티 천장 직부등
	Dress.box(F, "PilotiLight", (pL + pR) * 0.5, 3.27, -2.1, 1.15, 0.05, 0.16, {
		color = rgb(236, 240, 244),
		material = NEON,
	})
end

-- ── 1) 강남8길 47-11: 304 AVENUE (3층 필로티, 갈분홍 화강석 + 적갈 벽돌 필라스터 + 주황 파시아 + 2층 회색 잎 부조 + 우측 연어색 담장) ──
Gangnam8South["강남8길 47-11"] = function(model: Model)
	local b = openModel(model, { facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(164, 168, 174), family = "granite_panel" }
	local pierDark: Dress.Look = { color = rgb(82, 78, 82), family = "slate_stone" }
	local pierLight: Dress.Look = { color = rgb(160, 164, 170), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(138, 86, 68), family = "brick_red" }
	local orange: Dress.Look = { color = rgb(206, 82, 50), family = "metal_panel" }
	local salmonWall: Dress.Look = { color = rgb(196, 118, 108), family = "painted_concrete" }
	local sillCol = rgb(142, 146, 152)

	pilotiBase(b, pierLight, stone, 1, 2.55, rgb(164, 136, 120), nil, {
		darkCeiling = true,
		backWin = true,
		stainFloor = true,
		recessLobby = 1.65,
		noNotice = true,
	})
	-- 필로티 기둥 가로 진회색 줄무늬(실측 IxQW_h·q5cYtK)
	for _, pu in { -h + 0.35, h - 2.85 } do
		Dress.box(F, "PierStripeB", pu, 0.55, -0.35, 0.58, 0.9, 0.66, pierDark)
		Dress.box(F, "PierStripeT", pu, 2.65, -0.35, 0.58, 0.72, 0.66, pierDark)
	end
	Dress.box(F, "PilotiApron", 0, 0.03, 0.42, b.W - 0.1, 0.05, 0.76, {
		color = rgb(162, 138, 124),
		family = "painted_concrete",
	})
	-- 우측(북측) 경계 낮은 연어색 콘크리트 담장(PAIRS2 실측, 47-13과 3.2m 이상 이격)
	Dress.box(F, "SalmonSideWall", h + 0.14, 0.74, -1.75, 0.22, 1.48, 4.8, salmonWall, true)
	Dress.box(F, "SalmonWallCap", h + 0.14, 1.52, -1.75, 0.28, 0.08, 4.86, {
		color = rgb(174, 168, 164),
		family = "granite_panel",
	})
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 주황 파시아(동측 정면 + 남측 모서리 감싸기)
	Dress.box(F, "OrangeFascia", 0, 3.38, 0.14, b.W + 0.14, 0.34, 0.28, orange, true)
	Dress.box(F, "OrangeUnder", 0, 3.19, 0.08, b.W + 0.08, 0.06, 0.22, {
		color = rgb(72, 74, 78),
		material = METAL,
	})
	Dress.box(L, "OrangeFasciaS", b.D * 0.5 - 1.8, 3.38, 0.12, 3.6, 0.34, 0.22, orange)

	-- 2~3층 적갈 벽돌 세로 필라스터 + 304 AVENUE 3D 현판 + 2층 회색 잎 부조 장식
	for _, pu in { -0.4, 2.55, 5.45 } do
		Dress.box(F, "BrickPier", pu, 6.9, 0.09, 0.88, 6.8, 0.16, brick)
		Dress.box(F, "BrickCap", pu, 3.62, 0.11, 0.94, 0.09, 0.2, {
			color = rgb(118, 92, 78),
			family = "granite_panel",
		})
	end
	Dress.box(L, "BrickPierS", b.D * 0.5 - 1.1, 6.9, 0.09, 0.9, 6.8, 0.16, brick)
	Dress.sign(F, -3.15, 4.78, 0.12, 3.6, 0.84, nil, {
		{ text = "304 AVENUE", color = INK, sx = 0.94, sy = 0.78, thick = 0.032 },
	}, { lit = false })

	-- 2층 중앙 두툼한 회색 잎·줄기 부조 조형물(PAIRS2 실측: 검은 얇은 막대 대신 조각 회색 잎 부조)
	local leafLook: Dress.Look = { color = rgb(78, 80, 84), material = CONCRETE }
	local leafShade: Dress.Look = { color = rgb(94, 96, 100), material = CONCRETE }
	for _, seg in
		{
			{ 0.75, 4.38, 0.95, 0.12, 0.52, leafLook },
			{ 1.25, 4.55, 1.05, 0.12, -0.38, leafLook },
			{ 0.95, 4.78, 0.56, 0.22, 0.42, leafShade },
			{ 1.48, 4.86, 0.52, 0.22, -0.48, leafShade },
			{ 0.52, 4.72, 0.46, 0.2, 0.72, leafShade },
			{ 1.16, 4.24, 0.48, 0.2, -0.18, leafShade },
			{ 1.62, 4.46, 0.44, 0.18, 0.28, leafShade },
		}
	do
		local lf = Dress.box(F, "LeafRelief", seg[1], seg[2], 0.09, seg[3], seg[4], 0.08, seg[6])
		lf.CFrame = F.cf * CFrame.new(V(seg[1], seg[2], 0.09) * SPM) * CFrame.Angles(0, 0, seg[5])
	end
	-- 2층 하부 벽부등 2개 + 우편함 + CCTV + 기계 설비
	wallSconce(F, -4.4, 4.02, 0.02, rgb(64, 66, 70))
	wallSconce(F, -1.85, 4.02, 0.02, rgb(64, 66, 70))
	cctvCam(F, h - 0.55, 3.12, 0.05)
	mailboxBank(F, h - 2.3, 1.45, -0.02, 4, rgb(124, 128, 134), "우편함")
	acUnit(L, -b.D * 0.25, 0.1, 0.02, { pad = true, hoseUp = 1.4 })
	gasAndMeter(L, -b.D * 0.42, 9.8, 0.02, true)
	downpipe(L, b.D * 0.5 - 0.25, 0.1, TOP, 0.02, rgb(96, 100, 106))
	downpipe(R, -b.D * 0.5 + 0.25, 0.1, TOP, 0.02, rgb(96, 100, 106))
	wallVent(F, 4.05, 4.25, 0.02)
	wallVent(F, -3.15, 7.25, 0.02)

	-- 2~3층 창호 + 측·후면 창호
	for _, lv in { 5.9, 8.65 } do
		detailWin(
			F,
			-3.15,
			lv,
			1.98,
			1.38,
			WHITE,
			GLASS_BLUE,
			{ w = 0.03, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			1.08,
			lv,
			1.88,
			1.38,
			WHITE,
			GLASS_BLUE,
			{ w = 0.03, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			4.05,
			lv,
			1.56,
			1.38,
			WHITE,
			GLASS_BLUE,
			{ w = 0.03, cols = 2, sill = sillCol }
		)
	end
	sideWins({ L }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, { -0.26, 0.05, 0.3 }, sillCol)
	sideWins({ R, B }, { 5.4, 8.6 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	cleanParapet(b, TOP, 0.44, stone, rgb(86, 88, 92))
	rooftopGear(b, TOP, h - 1.8, stone, { hasTank = true, hasRail = true })
	Dress.sign(F, -h + 0.35, 1.9, 0.01, 0.34, 0.3, rgb(28, 58, 104), {
		{ text = "47-11", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 2) 강남8길 53: 짙은 회갈색 고벽돌 2층 단독주택(비대칭 경사지붕·철제 카포트·아치 대문·빨간 우체통) ──
Gangnam8South["강남8길 53"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W * 0.5
	local darkBrick: Dress.Look = { color = rgb(86, 82, 78), family = "slate_stone" }
	local mortarTrim: Dress.Look = { color = rgb(134, 130, 124), family = "granite_panel" }
	local trimBlk: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local roofMetal: Dress.Look = { color = rgb(44, 46, 52), family = "metal_panel" }
	local stepLook: Dress.Look = { color = rgb(172, 172, 168), family = "painted_concrete" }

	-- 1층 본체(전면 2.0m 후퇴 마당 확보) + 2층 비대칭 매스 + 기단
	local peakU0, peakU1 = 1.2, h - 0.5
	local peakU, peakW = (peakU0 + peakU1) * 0.5, peakU1 - peakU0
	local peakD0, peakRun = 2.4, b.D - 4.0
	Dress.mass(F, "HousePlinth", -h, h, 0, 0.32, 2.0, b.D, {
		color = rgb(124, 124, 122),
		family = "painted_concrete",
	})
	Dress.mass(F, "House1F", -h, h, 0.32, 3.6, 2.0, b.D, darkBrick)
	Dress.mass(F, "House2FMain", -1.4, h - 0.2, 3.6, 6.9, 2.2, b.D - 0.6, darkBrick)
	Dress.mass(F, "House2FPeak", peakU0, peakU1, 6.9, 8.0, peakD0, peakD0 + peakRun, darkBrick)
	horizCourses(F, 1.0, 3.4, 0.65, rgb(64, 62, 60), -1.98, 0.016)
	horizCourses(F, 4.1, 6.7, 0.65, rgb(64, 62, 60), -2.18, 0.016)

	-- 처마 파시아·철제 카포트(좌측 남측 주차 공간)·경사 지붕
	Dress.box(F, "PorchCanopy", 1.6, 3.55, -0.95, 7.6, 0.34, 2.1, trimBlk, true)
	Dress.box(F, "PorchPostR", 4.9, 1.8, -0.2, 0.16, 3.4, 0.16, trimBlk, true)
	Dress.box(F, "CarportRoof", -5.42, 2.55, -1.0, 1.96, 0.12, 1.9, trimBlk)
	for _, cu in { -6.32, -4.52 } do
		Dress.box(F, "CarportPost", cu, 1.28, -0.18, 0.12, 2.55, 0.12, trimBlk, true)
	end
	Dress.box(F, "CarportPad", -5.42, 0.04, -0.85, 2.04, 0.08, 2.1, stepLook, true)
	Dress.box(F, "CoirMat", -5.42, 0.09, 0.35, 1.84, 0.025, 0.55, {
		color = rgb(138, 94, 52),
		family = "wood_slat",
	})
	Dress.box(
		F,
		"EaveMain",
		(-1.4 + (h - 0.2)) * 0.5,
		6.95,
		-(2.2 + b.D - 0.6) * 0.5,
		(h - 0.2) + 1.4 + 0.16,
		0.24,
		(b.D - 0.6) - 2.2 + 0.16,
		trimBlk
	)
	local peakFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(peakU, 0, -peakD0) * SPM),
		width = peakW,
		parent = F.parent,
	}
	local peakBack: Dress.Face = {
		cf = F.cf
			* CFrame.new(V(peakU, 0, -(peakD0 + peakRun)) * SPM)
			* CFrame.Angles(0, math.pi, 0),
		width = peakW,
		parent = F.parent,
	}
	Dress.pitched(peakFace, peakW, peakRun, 8.0, 1.05, 0.16, roofMetal)
	Dress.gable(peakFace, "PeakGableF", 8.0, peakW, 1.05, 0.2, darkBrick)
	Dress.gable(peakBack, "PeakGableB", 8.0, peakW, 1.05, 0.2, darkBrick)
	Dress.box(
		F,
		"PeakRidge",
		peakU,
		9.12,
		-(peakD0 + peakRun * 0.5),
		0.18,
		0.14,
		peakRun + 0.34,
		trimBlk
	)
	Dress.box(F, "RoofChimney", -0.2, 7.55, -b.D * 0.55, 0.45, 1.1, 0.45, darkBrick)
	Dress.box(F, "ChimneyCap", -0.2, 8.14, -b.D * 0.55, 0.54, 0.08, 0.54, trimBlk)

	-- 전면 고벽돌 담장 + 화강석 두겁 + 3단 콘크리트 계단 + 철제 아치 대문 + 빨간 POST 우체통 + 주황 주차금지 꼬깔
	Dress.mass(F, "YardWallR", -2.25, h, 0, 2.08, 0, 0.34, darkBrick)
	Dress.box(F, "YardCapR", (-2.25 + h) * 0.5, 2.12, -0.17, h + 2.29, 0.08, 0.4, mortarTrim)
	Dress.mass(F, "YardWallL", -h, -4.35, 0, 1.65, 0, 0.32, darkBrick)
	Dress.box(F, "YardCapL", (-h - 4.35) * 0.5, 1.69, -0.16, h - 4.31, 0.08, 0.38, mortarTrim)
	Dress.box(F, "GatePierL", -4.25, 1.2, -0.17, 0.44, 2.4, 0.42, darkBrick, true)
	Dress.box(F, "GatePierR", -2.35, 1.2, -0.17, 0.44, 2.4, 0.42, darkBrick, true)
	-- 3단 콘크리트 현관 계단
	for st = 0, 2 do
		Dress.box(
			F,
			"GateStep",
			-3.3,
			0.09 + st * 0.15,
			0.42 - st * 0.24,
			1.95,
			0.16,
			0.32,
			stepLook,
			true
		)
	end
	weldedRail(F, "IronGate", -3.3, 0.48, -0.1, 1.56, 1.72, 7, trimBlk, true)
	Dress.box(F, "GateArch", -3.3, 2.22, -0.1, 1.58, 0.16, 0.07, trimBlk)
	Dress.box(F, "ParcelBox", -4.32, 0.32, 0.24, 0.42, 0.52, 0.34, trimBlk)
	standMailbox(F, -2.18, 0.0, 0.32, rgb(196, 38, 38))
	noticeSheet(F, -2.55, 1.48, 0.08, 0.16, 0.24, rgb(42, 44, 48), "BELL", WHITE)
	-- 주황 주차금지 꼬깔(실측 zPYdqJ)
	Dress.box(F, "ConeBase", -1.62, 0.03, 0.54, 0.34, 0.05, 0.34, { color = rgb(224, 76, 36) })
	Dress.box(F, "ConeBody", -1.62, 0.36, 0.54, 0.22, 0.62, 0.22, { color = rgb(232, 82, 38) })
	Dress.sign(F, -1.62, 0.36, 0.66, 0.2, 0.2, WHITE, {
		{ text = "주차금지", color = INK, sx = 0.92, sy = 0.72, thick = 0.01 },
	}, { lit = false })

	-- 창호·등기구·설비·화분(placeShrub)
	detailWin(
		F,
		2.2,
		1.88,
		2.8,
		1.58,
		INK,
		GLASS_DARK,
		{ w = -1.98, cols = 2, sill = rgb(62, 64, 68) }
	)
	detailWin(
		F,
		2.6,
		5.3,
		2.45,
		1.45,
		INK,
		GLASS_DARK,
		{ w = -2.18, cols = 2, sill = rgb(62, 64, 68) }
	)
	detailWin(
		F,
		-3.2,
		1.98,
		1.35,
		1.18,
		INK,
		GLASS_DARK,
		{ w = -1.98, cols = 1, sill = rgb(62, 64, 68) }
	)
	detailWin(F, 2.8, 7.42, 1.6, 0.62, INK, GLASS_DARK, { w = -2.38, cols = 2, stain = false })
	wallSconce(F, -2.35, 2.02, 0.06, INK)
	wallSconce(F, 4.75, 2.4, -1.96, INK)
	downpipe(F, 0.05, 0.1, 3.55, 0.02, rgb(42, 44, 48))
	downpipe(R, -b.D * 0.35, 0.1, 6.9, 0.02, rgb(42, 44, 48))
	acUnit(L, -b.D * 0.2, 0.08, 0.02, { pad = true, hoseUp = 1.2 })
	gasAndMeter(L, b.D * 0.28, 3.5, 0.02, true)
	wallVent(F, 0.55, 2.85, -1.98, rgb(56, 58, 62))
	wallVent(R, 0.4, 4.8, 0.02, rgb(56, 58, 62))
	pottedPlant(F, 0.85, 0.0, 0.42, 0.34, 0.32, 0.52, 0.58, rgb(124, 120, 114), LEAF_DARK)
	pottedPlant(F, 1.55, 0.0, 0.42, 0.3, 0.28, 0.44, 0.48, rgb(156, 98, 74), LEAF_MID)

	sideWins({ L, R }, { 2.0, 5.2 }, INK, GLASS_DARK, { -0.22, 0.24 }, rgb(64, 66, 70))
	sideWins({ B }, { 2.0, 5.2 }, INK, GLASS_DARK, { -0.22, 0.22 }, rgb(64, 66, 70))
	Dress.plate(F, -2.35, "53")
end

-- ── 3) 강남8길 15: 실측 개방형 아연도금 경량철골 골조 현장(qTEMGr:90 · Bck60F:54 — 콘크리트 기초턱·철골 프레임·녹색 안전망·후면 현장 창고) ──
Gangnam8South["강남8길 15"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F = b.front
	local h = b.W * 0.5
	local concreteCurb: Dress.Look = { color = rgb(164, 160, 150), material = CONCRETE }
	local siteDirt: Dress.Look = { color = rgb(116, 106, 92), material = Enum.Material.Ground }
	local rebarPad: Dress.Look = { color = rgb(132, 122, 108), material = CONCRETE }
	local galvSteel: Dress.Look = { color = rgb(176, 182, 188), material = METAL }
	local shedLook: Dress.Look = { color = rgb(82, 86, 82), family = "metal_panel" }
	local sheetLook: Dress.Look = { color = rgb(172, 176, 180), family = "metal_panel" }

	-- 대지 바닥(흙/잡석) + 우측(남측) 철근 타설 준비 바닥 + 좌측~중앙 0.45m 콘크리트 기초 턱
	Dress.box(F, "SiteGround", 0, 0.03, -b.D * 0.5, b.W, 0.06, b.D, siteDirt, true)
	local fU0, fU1 = -h + 0.35, 1.55
	local fW = fU1 - fU0
	local fMid = (fU0 + fU1) * 0.5
	local fD0, fD1 = 0.45, b.D - 0.55
	local fLen = fD1 - fD0
	local fMidZ = -(fD0 + fD1) * 0.5
	-- 사각 콘크리트 기초 보(전·후·좌·우 4면 0.45m 턱)
	Dress.box(F, "FoundCurbF", fMid, 0.23, -fD0, fW + 0.24, 0.46, 0.24, concreteCurb, true)
	Dress.box(F, "FoundCurbB", fMid, 0.23, -fD1, fW + 0.24, 0.46, 0.24, concreteCurb, true)
	Dress.box(F, "FoundCurbL", fU0, 0.23, fMidZ, 0.24, 0.46, fLen, concreteCurb, true)
	Dress.box(F, "FoundCurbR", fU1, 0.23, fMidZ, 0.24, 0.46, fLen, concreteCurb, true)
	Dress.box(
		F,
		"RebarWorkPad",
		(fU1 + h) * 0.5,
		0.05,
		-b.D * 0.42,
		h - fU1 - 0.2,
		0.06,
		b.D * 0.72,
		rebarPad,
		true
	)

	-- 개방형 아연도금 경량철골 하부 장선 격자(용접 1파트, 순수 Color3)
	local floorPieces: { BasePart } = {}
	local function pushFloor(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = F.parent
		table.insert(floorPieces, p)
	end
	for i = 0, 3 do
		local ux = fU0 + fW * i / 3
		pushFloor(V(0.1, 0.1, fLen), V(ux, 0.5, fMidZ))
	end
	for j = 0, 5 do
		local dz = -(fD0 + fLen * j / 5)
		pushFloor(V(fW, 0.09, 0.09), V(fMid, 0.5, dz))
	end
	flushWeld(F, floorPieces, "SteelFloorFrame", galvSteel)

	-- 개방형 아연도금 경량철골 기둥·상부 보·지붕 도리(용접 1파트, 벽·창·지붕판 없는 실측 골조!)
	local framePieces: { BasePart } = {}
	local function pushFrame(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = F.parent
		table.insert(framePieces, p)
	end
	local colH = 3.08
	local topV = 0.46 + colH
	for i = 0, 2 do
		local ux = fU0 + fW * i / 2
		for j = 0, 3 do
			local dz = -(fD0 + fLen * j / 3)
			pushFrame(V(0.11, colH, 0.11), V(ux, 0.46 + colH * 0.5, dz))
		end
		pushFrame(V(0.11, 0.12, fLen + 0.1), V(ux, topV, fMidZ))
	end
	for j = 0, 3 do
		local dz = -(fD0 + fLen * j / 3)
		pushFrame(V(fW + 0.1, 0.12, 0.11), V(fMid, topV, dz))
	end
	flushWeld(F, framePieces, "SteelUpperFrame", galvSteel)

	-- 도로변 낮은 녹색 안전망 펜스(Bck60F:54 우측 실측) + 후면 현장 창고 + 적치 강판
	local fenceW = math.max(1.8, h - fU1 - 0.3)
	weldedRail(F, "SiteSafetyMesh", fU1 + 0.15 + fenceW * 0.5, 0.05, -0.35, fenceW, 0.92, 10, {
		color = rgb(44, 138, 62),
		material = METAL,
	}, true)
	Dress.box(
		F,
		"SiteShed",
		(fU1 + h) * 0.5,
		1.18,
		-(b.D - 1.9),
		math.min(2.6, h - fU1 - 0.4),
		2.28,
		2.4,
		shedLook,
		true
	)
	Dress.box(
		F,
		"SiteShedRoof",
		(fU1 + h) * 0.5,
		2.36,
		-(b.D - 1.9),
		math.min(2.8, h - fU1 - 0.2),
		0.08,
		2.6,
		galvSteel
	)
	Dress.box(F, "CorrugatedStack", h - 0.35, 0.55, -2.6, 0.22, 1.05, 2.6, sheetLook, true)
	-- 좌측 전면 철골 기둥에 밀착한 15 번호판(부유 0)
	Dress.sign(F, fU0, 1.85, -fD0 + 0.07, 0.32, 0.28, rgb(28, 58, 104), {
		{ text = "15", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 4) 강남8길 58: 구이랑 쌈밥 (3층 실내 상가, doorU=-2.4 통행 보장, 좌측 청색 유리 계단탑 + 분홍베이지 화강석) ──
Gangnam8South["강남8길 58"] = function(model: Model)
	local doorU = -2.4
	local b = openModel(model, { doorAt = doorU, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(198, 174, 162), family = "granite_panel" }
	local band: Dress.Look = { color = rgb(164, 146, 138), family = "granite_panel" }
	local dark: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local sillCol = rgb(166, 152, 144)

	local hasInt, bu0, bu1 = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 좌측(북측) 실제 원통형 청색 유리 계단탑 + 곡면 석재 띠 + 1층 주거 현관([-5.33,-3.48], 출입문 -2.4±0.95 외곽 정렬)
	local stU = -h + 0.95
	Dress.box(F, "StairCore1F", stU, 1.7, 0.08, 1.85, 3.4, 0.24, stone, true)
	entryDoor(F, stU, 0.2, 1.24, 2.26, {
		frameCol = rgb(44, 52, 60),
		leafCol = rgb(36, 48, 58),
		transom = true,
		keypad = true,
	})
	-- 원통형 석재 밴드 + 둥근 청색 유리 계단탑(Cylinder: X=높이, Y=Z=지름, w=-0.34 매립 배치로 +0.52~+0.67m 자연 돌출!)
	local stBand = Dress.box(F, "StairCylBand", stU, 3.48, -0.34, 0.68, 1.96, 1.96, {
		color = rgb(212, 194, 180),
		family = "granite_panel",
	}, true)
	stBand.Shape = Enum.PartType.Cylinder
	stBand.CFrame = F.cf
		* CFrame.new(V(stU, 3.48, -0.34) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local stCap = Dress.box(F, "StairCylCap", stU, 3.85, -0.34, 0.08, 2.02, 2.02, band)
	stCap.Shape = Enum.PartType.Cylinder
	stCap.CFrame = F.cf * CFrame.new(V(stU, 3.85, -0.34) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
	local stGlass = Dress.box(F, "StairCylGlass", stU, 7.05, -0.34, 6.26, 1.72, 1.72, {
		color = rgb(42, 108, 162),
		reflect = 0.38,
	}, true)
	stGlass.Shape = Enum.PartType.Cylinder
	stGlass.CFrame = F.cf
		* CFrame.new(V(stU, 7.05, -0.34) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)
	local ringLook: Dress.Look = { color = rgb(40, 52, 66), material = METAL }
	for ri = 0, 5 do
		local rv = 4.02 + ri * 1.22
		local ring = Dress.box(F, "StairCylRing", stU, rv, -0.34, 0.06, 1.78, 1.78, ringLook)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = F.cf
			* CFrame.new(V(stU, rv, -0.34) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.5)
	end
	local stRoof = Dress.box(F, "StairCylRoof", stU, TOP + 0.08, -0.34, 0.28, 1.92, 1.92, stone)
	stRoof.Shape = Enum.PartType.Cylinder
	stRoof.CFrame = F.cf
		* CFrame.new(V(stU, TOP + 0.08, -0.34) * SPM)
		* CFrame.Angles(0, 0, math.pi * 0.5)

	-- 1층 식당 전면: 정렬된 구멍 2개(출입문 -2.4, 쇼윈도 -1.35..h-0.35), 100% 통행 보장!
	local shopHoles: { Dress.Hole } = {
		{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = -1.35, u1 = h - 0.35, v0 = 0.32, v1 = 2.48 },
	}
	Dress.wall(F, "ShopFront1F", -h + 1.9, h, 0, 3.4, 0.14, dark, shopHoles)
	shopPane(F, -1.35, h - 0.35, 0.32, 2.48, hasInt, bu0, bu1, rgb(70, 80, 86), INK, 0.06)
	shopDoorTrim(F, doorU, 0.08, INK, SILVER, rgb(42, 98, 56))
	Dress.box(F, "ShopApron", 0, 0.025, 0.42, b.W, 0.05, 0.84, {
		color = rgb(164, 158, 148),
		family = "painted_concrete",
	})
	-- 상단 검정 금속 처마/롤러 셔터 띠 + 갈비대
	shutterBox(F, 1.05, 2.66, 0.12, 8.35, 2.4, rgb(38, 40, 44), rgb(74, 76, 80), 0)
	Dress.box(F, "AwningStrip", 1.05, 2.58, 0.24, 8.42, 0.14, 0.34, dark)

	-- 실측 간판(전화번호·사진 제외, 유리 앞쪽 w >= 0.13 배치)
	-- 1) 주간판 '구이랑 쌈밥' (좌측 생선 접시 도형 2개 + 우측 굵은 붓글씨풍 상호 + 조명암 4개)
	signBox(F, 1.05, 3.22, 0.22, 8.35, 0.98, 0.22, rgb(206, 208, 212), rgb(242, 240, 236), {
		{
			text = "구이랑 쌈밥",
			color = INK,
			x = 0.63,
			y = 0.5,
			sx = 0.66,
			sy = 0.8,
			stroke = WHITE,
			thick = 0.036,
		},
	}, 4)
	-- 주간판 좌측 구운 생선 접시 도형(기하학적 원형 접시 + 생선 실루엣 + 쌈 채소 포인트, Sign 전면 w=0.435 앞쪽 배치)
	for _, dp in { { -2.42, 3.24, 0.64 }, { -1.45, 3.16, 0.56 } } do
		local plate = Dress.box(F, "FishPlate", dp[1], dp[2], 0.448, 0.025, dp[3], dp[3], {
			color = rgb(44, 42, 40),
		})
		plate.Shape = Enum.PartType.Cylinder
		plate.CFrame = F.cf
			* CFrame.new(V(dp[1], dp[2], 0.448) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		local inner =
			Dress.box(F, "FishPlateIn", dp[1], dp[2], 0.46, 0.02, dp[3] * 0.84, dp[3] * 0.84, {
				color = rgb(232, 228, 220),
			})
		inner.Shape = Enum.PartType.Cylinder
		inner.CFrame = F.cf
			* CFrame.new(V(dp[1], dp[2], 0.46) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		local fish = Dress.box(
			F,
			"FishShape",
			dp[1],
			dp[2] + 0.03,
			0.474,
			dp[3] * 0.66,
			dp[3] * 0.22,
			0.02,
			{
				color = rgb(164, 108, 58),
			}
		)
		fish.CFrame = F.cf
			* CFrame.new(V(dp[1], dp[2] + 0.03, 0.474) * SPM)
			* CFrame.Angles(0, 0, -0.22)
		Dress.box(
			F,
			"FishGarnish",
			dp[1] + 0.08,
			dp[2] - 0.1,
			0.474,
			dp[3] * 0.32,
			dp[3] * 0.14,
			0.02,
			{
				color = rgb(62, 124, 58),
			}
		)
	end
	-- 2) 노랑/분홍 영업시간 서브 현수막(전화번호 제외!)
	Dress.sign(F, 1.45, 2.38, 0.36, 4.4, 0.46, rgb(246, 238, 128), {
		{
			text = "구이랑 쌈밥",
			color = rgb(44, 86, 56),
			x = 0.18,
			y = 0.48,
			sx = 0.3,
			sy = 0.64,
			thick = 0.02,
		},
		{
			text = "오전 11시 ~ 오후 8시",
			color = rgb(186, 36, 54),
			x = 0.66,
			y = 0.54,
			sx = 0.62,
			sy = 0.6,
			thick = 0.022,
		},
	})
	-- 3) 출입문 옆 세로 유리 글씨 '구이랑 쌈밥' (문 구멍 바깥 u = -1.14, 유리 앞쪽 w = 0.13)
	Dress.sign(F, -1.14, 1.42, 0.13, 0.38, 1.65, nil, {
		{ text = "구\n이\n랑\n쌈\n밥", color = WHITE, sx = 0.85, sy = 0.8, thick = 0.02 },
	}, { lit = false })
	-- 4) 쇼윈도 세로 흰 판 '생선구이' + 메뉴 카드 2장(구이 정식 / 쌈밥) + 세로 흰 판 '쌈밥'
	Dress.sign(F, -0.35, 1.28, 0.13, 0.44, 1.24, rgb(240, 238, 234), {
		{ text = "생\n선\n구\n이", color = INK, sx = 0.76, sy = 0.8, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 0.9, 1.28, 0.13, 1.72, 1.18, rgb(42, 44, 48), {
		{
			text = "생선구이 정식",
			color = rgb(246, 224, 124),
			y = 0.34,
			sx = 0.88,
			sy = 0.36,
			thick = 0.018,
		},
		{
			text = "고등어 · 갈치 · 가자미",
			color = WHITE,
			y = 0.72,
			sx = 0.88,
			sy = 0.28,
			thick = 0.014,
		},
	}, { lit = false })
	Dress.sign(F, 2.15, 1.28, 0.13, 0.44, 1.24, rgb(240, 238, 234), {
		{ text = "쌈\n밥", color = INK, sx = 0.78, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 3.65, 1.28, 0.13, 1.95, 1.18, rgb(48, 66, 52), {
		{
			text = "제육 쌈밥 정식",
			color = rgb(248, 236, 152),
			y = 0.34,
			sx = 0.88,
			sy = 0.36,
			thick = 0.018,
		},
		{
			text = "신선한 쌈채소와 구이",
			color = WHITE,
			y = 0.72,
			sx = 0.88,
			sy = 0.28,
			thick = 0.014,
		},
	}, { lit = false })
	-- 6) 남측 측면 소형 안내 간판(전화번호 제외)
	Dress.sign(R, b.D * 0.5 - 1.1, 3.22, 0.12, 1.85, 0.68, rgb(244, 242, 238), {
		{ text = "구이랑 쌈밥", color = INK, sx = 0.88, sy = 0.7, thick = 0.02 },
	})

	-- 실측 전면 소품: 우측 쇼윈도 앞 자전거(w<=0.38m, 출입문과 5m 이상 이격) + 좌측 AC 실외기 + 배기덕트
	local bikeLook: Dress.Look = { color = rgb(46, 50, 56), material = METAL }
	for _, bx in { 3.35, 4.35 } do
		local wh = Dress.box(F, "BikeWheel", bx, 0.34, 0.32, 0.04, 0.62, 0.62, bikeLook)
		wh.Shape = Enum.PartType.Cylinder
		wh.CFrame = F.cf * CFrame.new(V(bx, 0.34, 0.32) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
	end
	Dress.box(F, "BikeFrame", 3.85, 0.58, 0.32, 0.96, 0.05, 0.05, bikeLook)
	Dress.box(F, "BikeBar", 3.42, 0.84, 0.32, 0.06, 0.42, 0.36, bikeLook)
	Dress.box(F, "BikeSeat", 4.18, 0.78, 0.32, 0.24, 0.08, 0.14, { color = INK })

	-- 우측 주방 스테인리스 배기덕트 + 좌측 실외기·계량기 + 2~3층 벽면 환기캡/CCTV
	Dress.box(F, "KitchenDuct", h - 0.18, 1.92, 0.24, 0.32, 0.32, 0.42, {
		color = SILVER,
		material = METAL,
	})
	acUnit(L, b.D * 0.5 - 1.3, 0.08, 0.02, { pad = true, hoseUp = 1.6 })
	gasAndMeter(L, b.D * 0.5 - 2.6, 9.6, 0.02, true)
	downpipe(R, b.D * 0.5 - 0.24, 0.08, TOP, 0.02, rgb(92, 94, 98))
	downpipe(L, -b.D * 0.5 + 0.24, 0.08, TOP, 0.02, rgb(92, 94, 98))
	cctvCam(F, 1.15, 6.95, 0.06)
	wallVent(F, 1.15, 6.55, 0.02, rgb(64, 66, 70))
	wallSconce(F, stU - 0.72, 2.32, 0.2, INK)
	mailboxBank(F, stU + 0.68, 1.38, 0.2, 2, rgb(92, 96, 102), "우편함")

	-- 2~3층 정면 수평 띠 + 흰 틀 창문 3열 + 측·후면 창호
	Dress.box(F, "Belt2F", 1.05, 6.75, 0.07, 8.5, 0.28, 0.12, band)
	for _, lv in { 5.2, 8.45 } do
		for _, wu in { -1.65, 1.15, 3.75 } do
			detailWin(
				F,
				wu,
				lv,
				1.62,
				1.34,
				WHITE,
				GLASS_BLUE,
				{ w = 0.04, cols = 2, sill = sillCol }
			)
		end
	end
	sideWins({ L, R }, { 5.2, 8.45 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.45 }, WHITE, GLASS_BLUE, { -0.24, 0.24 }, sillCol)
	cleanParapet(b, TOP, 0.42, stone, rgb(88, 84, 82))
	rooftopGear(b, TOP, stU, stone, { hasTank = true, hasRail = true, stairW = 2.2 })
	Dress.plate(F, -h + 0.22, "58")
end

-- ── 5) 강남8길 47-10: 로뎀 RODEM (3층 noSign 부분 필로티, 회색 석재 + 주황 현관 + 남측 원형 링 3개) ──
Gangnam8South["강남8길 47-10"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(182, 184, 188), family = "granite_panel" }
	local midGray: Dress.Look = { color = rgb(104, 106, 110), family = "granite_panel" }
	local orange: Dress.Look = { color = rgb(198, 74, 40), family = "metal_panel" }
	local sillCol = rgb(156, 158, 162)

	-- 1층 부분 필로티: 좌측(-h..-1.8) 개방 주차(어두운 천장 + 적갈색 바닥 + 흰 주차선), 중앙 로비, 우측(+2.0..h) 실벽
	Dress.box(F, "ParkPad", -4.4, 0.04, -b.D * 0.5, 5.1, 0.08, b.D - 0.1, {
		color = rgb(144, 70, 60),
		family = "painted_concrete",
	}, true)
	for _, lu in { -h + 0.72, -4.3, -2.05 } do
		local st = Dress.box(F, "ParkLine", lu, 0.088, -b.D * 0.36, 0.1, 0.012, b.D * 0.55, {
			color = WHITE,
		})
		st.CastShadow = false
	end
	Dress.mass(F, "BackCore1F", -h, -1.8, 0, 3.4, b.D - 2.2, b.D, midGray)
	Dress.mass(F, "RightCore1F", -1.8, h, 0, 3.4, 0, b.D, stone)
	Dress.box(F, "PilotiPierL", -h + 0.35, 1.7, -0.35, 0.55, 3.4, 0.62, stone, true)
	Dress.box(F, "PilotiCeiling", -4.4, 3.35, -(b.D - 2.2) * 0.5, 5.1, 0.1, b.D - 2.24, {
		color = rgb(46, 48, 52),
		family = "painted_concrete",
	})
	Dress.box(F, "PilotiLight", -4.3, 3.27, -2.0, 1.1, 0.05, 0.16, {
		color = rgb(236, 240, 244),
		material = NEON,
	})
	Dress.box(F, "FrontCurb", 0, 0.03, 0.36, b.W, 0.05, 0.68, {
		color = rgb(156, 114, 102),
		family = "painted_concrete",
	})

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 중앙 진회색 수직 계단실 띠 + 1층 얇은 주황 포티코 현관 + 붓글씨풍 로뎀 RODEM
	Dress.box(F, "CenterBay", 0.1, 6.9, 0.06, 3.9, 7.0, 0.12, midGray)
	Dress.box(F, "OrangeTop", 0.1, 2.72, 0.16, 4.02, 0.2, 0.26, orange, true)
	Dress.box(F, "OrangeL", -1.82, 1.35, 0.15, 0.18, 2.7, 0.24, orange, true)
	Dress.box(F, "OrangeR", 2.02, 1.35, 0.15, 0.18, 2.7, 0.24, orange, true)
	entryDoor(F, 0.1, 0.06, 3.35, 2.48, {
		frameCol = rgb(58, 62, 66),
		leafCol = rgb(42, 54, 62),
		transom = true,
		keypad = true,
	})
	Dress.sign(F, 0.1, 3.72, 0.15, 2.48, 0.96, nil, {
		{ text = "로뎀", color = INK, y = 0.37, sx = 0.76, sy = 0.6, thick = 0.036 },
		{ text = "RODEM", color = INK, y = 0.78, sx = 0.56, sy = 0.24, thick = 0.018 },
	}, { lit = false })

	-- 빨간 입식 우체통 + 현관 우측 흰 화분(placeShrub) + 벽부등 + 설비
	standMailbox(F, -1.42, 0.02, 0.34, rgb(192, 40, 38))
	pottedPlant(F, 1.98, 0.02, 0.38, 0.28, 0.28, 0.42, 0.46, WHITE, LEAF_MID)
	wallSconce(F, -1.82, 2.42, 0.28, INK)
	wallSconce(F, 2.02, 2.42, 0.28, INK)
	cctvCam(F, -1.82, 3.05, 0.12)
	acUnit(L, -b.D * 0.22, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	gasAndMeter(L, b.D * 0.22, 9.6, 0.02, true)
	downpipe(F, -h + 0.12, 0.08, TOP, 0.04, rgb(92, 96, 100))
	downpipe(L, -b.D * 0.45, 0.08, TOP, 0.02, rgb(92, 96, 100))
	wallVent(F, 2.65, 3.85, 0.02)

	-- 정면 창문(우측 1층 검은 방범창 + 2~3층)
	detailWin(F, 4.5, 1.85, 2.1, 1.4, INK, GLASS_DARK, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		bars = INK,
	})
	for _, lv in { 5.2, 8.4 } do
		detailWin(F, -4.4, lv, 1.85, 1.45, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
		detailWin(F, 0.1, lv, 2.1, 1.35, INK, GLASS_DARK, { w = 0.12, cols = 2, sill = sillCol })
		detailWin(F, 4.5, lv, 1.85, 1.45, WHITE, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	end

	-- 남측(R=S, 실측 38phB:55): 1층 중회색·2~3층 흑회색 원형 링 + 남동 모서리 평면 흰 사각 간판 '로뎀 RODEM' + 노란 가스관(돌출 <=0.14m)
	weldedRing(R, "SouthRing1F", 1.7, 2.1, 0.07, 0.74, 0.18, 0.1, { color = rgb(136, 138, 142) })
	for _, rv in { 5.4, 8.6 } do
		weldedRing(R, "SouthRingUp", 1.7, rv, 0.07, 0.82, 0.18, 0.1, { color = rgb(62, 64, 68) })
	end
	Dress.box(R, "SouthSignBack", b.D * 0.5 - 0.85, 3.25, 0.05, 0.72, 0.72, 0.08, {
		color = rgb(224, 224, 220),
		material = METAL,
	})
	Dress.sign(R, b.D * 0.5 - 0.85, 3.25, 0.1, 0.68, 0.68, WHITE, {
		{ text = "로뎀", color = INK, y = 0.4, sx = 0.76, sy = 0.52, thick = 0.02 },
		{ text = "RODEM", color = INK, y = 0.76, sx = 0.58, sy = 0.2, thick = 0.014 },
	}, { lit = false })
	Dress.box(R, "SouthGasGuard", b.D * 0.5 - 0.25, 0.72, 0.05, 0.16, 1.38, 0.08, {
		color = GAS_YELLOW,
		material = METAL,
	})
	Dress.box(R, "SouthGasPipe", b.D * 0.5 - 0.25, 4.9, 0.04, 0.05, 9.6, 0.05, {
		color = SILVER,
		material = METAL,
	})
	sideWins({ L }, { 5.2, 8.4 }, INK, GLASS_DARK, { -0.22, 0.22 }, sillCol)
	sideWins({ R }, { 5.2, 8.4 }, INK, GLASS_DARK, { -0.24 }, sillCol, true)
	sideWins({ B }, { 5.2, 8.4 }, INK, GLASS_DARK, { -0.22, 0.22 }, sillCol)
	cleanParapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	rooftopGear(b, TOP, 0.1, midGray, { hasTank = true, hasRail = true, stairW = 2.6 })
	Dress.sign(F, -h + 0.35, 1.9, 0.01, 0.32, 0.3, rgb(28, 58, 104), {
		{ text = "47-10", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 6) 강남8길 56: 1층 다크 우드 수직 판재 + 빨간 문/흰 셔터 + 2~3층 연회색 석재 패널 + 수평 배관 ──
Gangnam8South["강남8길 56"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.2
	local woodDark: Dress.Look = { color = rgb(74, 48, 32), family = "wood_slat" }
	local stone: Dress.Look = { color = rgb(188, 190, 192), family = "granite_panel" }
	local sillCol = rgb(148, 150, 154)

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, woodDark)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "WoodPlinth", (-h + 2.55) * 0.5, 0.24, 0.04, h + 2.55, 0.48, 0.08, {
		color = rgb(118, 116, 112),
		family = "painted_concrete",
	})
	-- 1층 수직 나무 루버/목재 배튼(실측 zPYdqJ)
	for bu = -h + 0.5, 1.0, 0.85 do
		Dress.box(F, "WoodBatten", bu, 1.9, 0.035, 0.04, 2.9, 0.04, {
			color = rgb(48, 32, 22),
			material = WOOD,
		})
	end

	-- 1층 전면: 좌측 수평창 + 우측 빨간 격자 출입문 + 우끝 흰 롤러 셔터(실측 zPYdqJ)
	detailWin(
		F,
		-2.1,
		1.55,
		2.75,
		1.38,
		WHITE,
		GLASS_DARK,
		{ w = 0.05, cols = 2, sill = rgb(164, 162, 158) }
	)
	entryDoor(F, 1.75, 0.06, 1.08, 2.26, {
		frameCol = rgb(168, 42, 38),
		leafCol = rgb(216, 210, 204),
		step = true,
		keypad = true,
		noticeText = "출입문",
	})
	shutterBox(F, 3.65, 3.32, 0.06, 2.08, 3.3, rgb(196, 198, 200), rgb(232, 232, 228), 0.96)
	Dress.box(F, "FloorBand1", 0, 3.45, 0.09, b.W + 0.12, 0.2, 0.18, {
		color = rgb(118, 120, 124),
		material = METAL,
	})

	-- 실측(zoom4): 1층 검은 클래식 벽부등 2개 + CCTV + 2층 하단 수평 아연도금 배관 3줄!
	wallSconce(F, -3.9, 2.58, 0.04, INK)
	wallSconce(F, 0.72, 2.58, 0.04, INK)
	cctvCam(F, 2.38, 2.66, 0.06)
	noticeSheet(F, 2.38, 1.88, 0.06, 0.26, 0.22, rgb(246, 214, 52), "CCTV", INK)
	mailboxBank(F, 1.05, 1.36, 0.05, 3, rgb(86, 88, 92), "우편함")
	for _, pv in { 4.18, 4.34, 4.5 } do
		Dress.box(F, "HorizConduit", 0, pv, 0.06, b.W - 0.2, 0.04, 0.04, {
			color = rgb(156, 160, 164),
			material = METAL,
		})
	end
	-- 남측(R) 상부 실외기 2대 + 배관 + 우수관 + 화분
	acUnit(R, b.D * 0.5 - 0.85, 3.55, 0.02, { bracket = true, hoseUp = 0.85 })
	acUnit(R, b.D * 0.5 - 2.4, 0.12, 0.02, { pad = true, hoseUp = 1.4 })
	gasAndMeter(R, -b.D * 0.2, 9.6, 0.02, true)
	downpipe(F, -h + 0.14, 0.08, TOP, 0.04, rgb(104, 108, 112))
	downpipe(R, b.D * 0.5 - 0.18, 0.08, TOP, 0.02, rgb(104, 108, 112))
	wallVent(F, -0.35, 3.05, 0.04)
	pottedPlant(F, -4.35, 0.0, 0.36, 0.3, 0.28, 0.44, 0.48, rgb(146, 102, 78), LEAF_DARK)

	-- 2~3층 정면 & 측·후면 창호
	detailWin(F, -1.4, 5.3, 2.15, 1.48, WHITE, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, 2.55, 5.55, 1.38, 0.88, WHITE, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, -1.6, 8.35, 2.05, 1.44, INK, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, 2.1, 8.35, 1.85, 1.44, INK, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })
	sideWins({ L, R }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.3 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	cleanParapet(b, TOP, 0.42, stone, rgb(76, 78, 82))
	rooftopGear(b, TOP, 1.75, stone, { hasTank = true, hasRail = true })
	Dress.plate(F, -4.45, "56")
end

-- ── 7) 강남8길 47-7: 3층 필로티, 흑갈 화강석 1층 + 분홍회색 정면 + 남측 하늘백벽 금색 마름모 2개 ──
Gangnam8South["강남8길 47-7"] = function(model: Model)
	local b = openModel(model, { facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local darkStone: Dress.Look = { color = rgb(48, 40, 44), family = "slate_stone" }
	local bandStone: Dress.Look = { color = rgb(146, 138, 140), family = "granite_panel" }
	local frontStone: Dress.Look = { color = rgb(154, 136, 134), family = "granite_panel" }
	local sideBlue: Dress.Look = { color = rgb(202, 212, 224), family = "painted_concrete" }
	local tealCrown: Dress.Look = { color = rgb(48, 114, 128), family = "metal_panel" }
	local goldTile: Dress.Look = { color = rgb(206, 172, 62), material = METAL }
	local sillCol = rgb(138, 126, 126)

	pilotiBase(b, darkStone, frontStone, 1, 2.4, rgb(78, 112, 92), nil, {
		darkCeiling = true,
		backWin = true,
		stainFloor = true,
		noNotice = true,
	})
	-- 필로티 기둥 가로 밝은 화강석 띠 3단(PAIRS2 실측) + 0.82m 흑갈 인방 띠
	for _, pu in { -h + 0.35, h - 2.7 } do
		for _, bv in { 0.72, 1.58, 2.44 } do
			Dress.box(F, "PierBand", pu, bv, -0.35, 0.58, 0.22, 0.65, bandStone)
		end
	end
	Dress.box(F, "PilotiLintel", 0, 3.24, 0.1, b.W + 0.14, 0.82, 0.22, darkStone, true)
	Dress.box(F, "PilotiLintelCap", 0, 3.68, 0.12, b.W + 0.18, 0.08, 0.26, bandStone)
	mailboxBank(F, -4.45, 1.65, -(b.D - 2.38), 4, rgb(76, 78, 82), "우편함")
	noticeSheet(F, -h + 0.35, 1.38, -0.02, 0.3, 0.24, rgb(246, 224, 72), "주차구역", INK)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, frontStone)

	-- 실측(zoom3): 2층 정면 가로 은색 가스/전선관 + 좌측 수직 배관 + 원형 배기구!
	Dress.box(F, "FrontGasLine", 0, 4.22, 0.07, b.W - 0.6, 0.045, 0.045, {
		color = SILVER,
		material = METAL,
	})
	Dress.box(F, "FrontPipeV", -h + 0.65, 5.15, 0.07, 0.045, 1.9, 0.045, {
		color = SILVER,
		material = METAL,
	})
	wallVent(F, -h + 0.85, 6.25, 0.03)
	cctvCam(F, h - 0.45, 3.1, 0.08)

	-- 남측(L=S) 연청백 패널 + 노란 마름모 타일 포인트 2개 + 줄눈 + 설비
	Dress.wall(L, "SouthWrap", -b.D * 0.5, b.D * 0.5, 3.4, TOP, 0.08, sideBlue)
	panelJoints(L, 4.1, TOP - 0.3, 1.05, 2.4, rgb(164, 174, 186), 0.088)
	for _, dv in { 5.5, 8.3 } do
		local dPart = Dress.box(L, "GoldDiamond", 0, 0, 0, 0.64, 0.64, 0.08, goldTile)
		dPart.CFrame = L.cf
			* CFrame.new(V(b.D * 0.5 - 2.3, dv, 0.12) * SPM)
			* CFrame.Angles(0, 0, math.pi * 0.25)
	end
	-- 남측 모서리 주차 안전 볼라드 2개(실측 ODtdqM)
	for _, bu in { b.D * 0.5 - 1.6, b.D * 0.5 - 2.3 } do
		Dress.box(L, "SafetyBollard", bu, 0.32, 0.22, 0.14, 0.64, 0.14, {
			color = rgb(224, 82, 42),
			material = METAL,
		})
	end
	gasAndMeter(R, b.D * 0.5 - 0.5, 9.6, 0.02, true)
	acUnit(L, -b.D * 0.25, 0.1, 0.09, { pad = true, hoseUp = 1.4 })
	downpipe(L, b.D * 0.5 - 0.22, 0.08, TOP, 0.09, rgb(124, 132, 140))
	downpipe(R, -b.D * 0.5 + 0.22, 0.08, TOP, 0.02, rgb(124, 132, 140))

	-- 2~3층 정면 흰 창틀 + 측·후면 창호 + 청록 처마 띠
	for _, lv in { 5.25, 8.4 } do
		detailWin(
			F,
			-2.55,
			lv,
			2.25,
			1.45,
			WHITE,
			GLASS_BLUE,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			2.55,
			lv,
			2.25,
			1.45,
			WHITE,
			GLASS_BLUE,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
	end
	sideWins({ L }, { 5.25, 8.4 }, WHITE, GLASS_BLUE, { -0.26, 0.16 }, sillCol)
	sideWins({ R, B }, { 5.25, 8.4 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	Dress.box(F, "TealCorniceF", 0, TOP + 0.3, 0.12, b.W + 0.18, 0.52, 0.22, tealCrown)
	Dress.box(L, "TealCorniceS", 0, TOP + 0.3, 0.12, b.D + 0.12, 0.52, 0.18, tealCrown)
	cleanParapet(b, TOP, 0.48, frontStone, rgb(48, 114, 128))
	rooftopGear(b, TOP, h - 1.5, frontStone, { hasTank = true, hasRail = true })
	Dress.plate(F, -h + 0.38, "47-7")
end

-- ── 8) 강남8길 19: 정화중화요리 (2층 실내 식당, doorU=2.55 통행 보장, 베이지 자연석 + 붉은 간판·홍등·세로간판) ──
Gangnam8South["강남8길 19"] = function(model: Model)
	local doorU = 2.55
	local b = openModel(model, { doorAt = doorU, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 7.2
	local roughStone: Dress.Look = { color = rgb(184, 158, 132), family = "slate_stone" }
	local rubblePlinth: Dress.Look = { color = rgb(178, 176, 170), family = "slate_stone" }
	local sideStucco: Dress.Look = { color = rgb(192, 184, 168), family = "dryvit" }
	local stairStone: Dress.Look = { color = rgb(178, 176, 170), family = "granite_panel" }
	local trimStone = rgb(138, 124, 114)
	local redBoard = rgb(138, 28, 32)
	local goldInk = rgb(246, 224, 152)

	local hasInt, bu0, bu1 = finishGround(model, b, doorU, 3.4, sideStucco, sideStucco)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, sideStucco)
	Dress.wall(F, "Stone2F", -h, h, 3.4, TOP, 0.1, roughStone)
	Dress.box(L, "CornerStoneN", b.D * 0.5 - 1.0, TOP * 0.5, 0.08, 2.0, TOP, 0.12, roughStone)
	horizCourses(F, 3.85, TOP - 0.25, 0.65, rgb(134, 108, 94), 0.105, 0.018)
	panelJoints(L, 3.8, TOP - 0.3, 1.1, 2.4, rgb(158, 150, 136), 0.008)

	-- 1층 전면 거친 분홍베이지 석재 벽 + 정렬된 구멍 4개(좌창·중창·출입문 +2.55·우측 소창), 100% 통행 보장!
	local holes: { Dress.Hole } = {
		{ u0 = -5.25, u1 = -2.35, v0 = 0.55, v1 = 2.48 },
		{ u0 = -1.65, u1 = 1.35, v0 = 0.55, v1 = 2.48 },
		{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = 3.60, u1 = 4.28, v0 = 0.55, v1 = 2.48 },
	}
	Dress.wall(F, "Stone1F", -h, 4.35, 0, 3.4, 0.14, roughStone, holes)
	-- 1층 창 하부 연회색 거친 자연석 기단(PAIRS2 실측, 출입문 바깥쪽만!)
	Dress.box(F, "StonePlinthL", -3.8, 0.27, 0.08, 3.1, 0.54, 0.18, rubblePlinth, true)
	Dress.box(F, "StonePlinthM", -0.15, 0.27, 0.08, 3.15, 0.54, 0.18, rubblePlinth, true)
	shopPane(F, -5.25, -2.35, 0.55, 2.48, hasInt, bu0, bu1, GLASS_GREEN, INK, 0.06)
	shopPane(F, -1.65, 1.35, 0.55, 2.48, hasInt, bu0, bu1, GLASS_GREEN, INK, 0.06)
	shopPane(F, 3.60, 4.28, 0.55, 2.48, hasInt, bu0, bu1, GLASS_GREEN, INK, 0.06)
	-- 1층 아치형 창 상단 모서리 스팬드럴(PAIRS2 실측: 좌측 / 우측 \ 각도 정합)
	for _, span in { { -5.25, -2.35 }, { -1.65, 1.35 } } do
		for _, side in { -1, 1 } do
			local su = if side < 0 then span[1] + 0.2 else span[2] - 0.2
			local sp = Dress.box(F, "ArchSpandrel", su, 2.34, 0.13, 0.42, 0.28, 0.05, roughStone)
			sp.CFrame = F.cf
				* CFrame.new(V(su, 2.34, 0.13) * SPM)
				* CFrame.Angles(0, 0, -side * 0.48)
		end
	end
	shopDoorTrim(F, doorU, 0.08, INK, SILVER, rgb(44, 48, 52))
	Dress.box(F, "ShopApron", 0, 0.025, 0.42, b.W, 0.05, 0.84, {
		color = rgb(160, 156, 150),
		family = "painted_concrete",
	})

	-- 우측(남측) 주택 계단실 출입문(불투명) + 회색 화강석 인방 + 수직 5칸 계단창 + 우편함
	local sbU, sbW = (4.35 + h) * 0.5, h - 4.35
	Dress.box(F, "StairBay1F", sbU, 1.7, 0.08, sbW, 3.4, 0.18, roughStone, true)
	Dress.box(F, "StairLintel", sbU, 2.86, 0.18, sbW - 0.08, 0.82, 0.22, stairStone)
	entryDoor(F, sbU - 0.06, 0.16, math.min(1.3, sbW - 0.78), 2.26, {
		frameCol = INK,
		leafCol = GLASS_DARK,
		keypad = true,
	})
	curtainBay(F, sbU - 0.06, 5.3, 0.14, 1.24, 3.35, 1, 5, rgb(64, 68, 72), GLASS_GREEN, 0.28)
	local stairHop = Dress.box(F, "StairHopperSash", sbU - 0.06, 4.55, 0.26, 1.12, 0.56, 0.04, {
		color = rgb(96, 138, 128),
		reflect = 0.22,
	})
	stairHop.CFrame = F.cf * CFrame.new(V(sbU - 0.06, 4.55, 0.26) * SPM) * CFrame.Angles(0.5, 0, 0)
	mailboxBank(F, 4.58, 1.38, 0.18, 2, rgb(76, 78, 82), "우편함")

	-- 실측 간판(전화번호 제외, 유리 앞쪽 w=0.14 배치)
	-- 1) 주간판 '정화중화요리' (SignCase + 3 조명암 + 입체 금테 원형 휘장 '定'·'和' 2개 + 홍등 4개)
	signBox(F, -0.75, 3.16, 0.2, 10.1, 0.98, 0.22, rgb(104, 24, 26), redBoard, {
		{
			text = "정화중화요리",
			color = WHITE,
			x = 0.58,
			y = 0.5,
			sx = 0.62,
			sy = 0.8,
			thick = 0.032,
		},
	}, 3)
	-- 주간판 좌측 입체 금테 원형 휘장 2개('定', '和' — Sign 전면 w=0.415 앞쪽 배치)
	for _, med in { { -4.62, "定" }, { -3.82, "和" } } do
		local ringOut = Dress.box(F, "GoldRingOut", med[1], 3.16, 0.43, 0.028, 0.62, 0.62, {
			color = goldInk,
			material = METAL,
		})
		ringOut.Shape = Enum.PartType.Cylinder
		ringOut.CFrame = F.cf
			* CFrame.new(V(med[1], 3.16, 0.43) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		local ringIn = Dress.box(F, "GoldRingIn", med[1], 3.16, 0.444, 0.02, 0.5, 0.5, {
			color = rgb(118, 22, 26),
		})
		ringIn.Shape = Enum.PartType.Cylinder
		ringIn.CFrame = F.cf
			* CFrame.new(V(med[1], 3.16, 0.444) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		Dress.sign(F, med[1], 3.16, 0.462, 0.44, 0.44, nil, {
			{ text = med[2], color = goldInk, sx = 0.78, sy = 0.78, thick = 0.02 },
		}, { lit = false })
	end
	-- 실측 주간판 좌·우 붉은 홍등 장식 4개(원통형 홍등 + 금색 상하 캡 + 술, Sign 전면 w=0.415 앞쪽 배치)
	for _, lant in
		{
			{ -5.36, 3.2 },
			{ 2.68, 3.08 },
			{ 3.35, 3.32 },
			{ 3.9, 3.16 },
		}
	do
		local body = Dress.box(F, "RedLantern", lant[1], lant[2], 0.448, 0.05, 0.34, 0.34, {
			color = rgb(214, 42, 34),
		})
		body.Shape = Enum.PartType.Cylinder
		body.CFrame = F.cf
			* CFrame.new(V(lant[1], lant[2], 0.448) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		Dress.box(F, "LanternCap", lant[1], lant[2] + 0.18, 0.448, 0.14, 0.05, 0.06, {
			color = goldInk,
			material = METAL,
		})
		Dress.box(F, "LanternTassel", lant[1], lant[2] - 0.22, 0.448, 0.04, 0.14, 0.04, {
			color = goldInk,
		})
	end
	-- 2) 좌측 대형 세로 돌출간판(Bck60F:135 실측 비례, 전화번호 제외)
	Dress.blade(F, -h + 0.26, 5.45, 0.62, 3.2, redBoard, {
		{
			text = "定·和\n정\n화\n중\n화\n요\n리",
			color = WHITE,
			sx = 0.78,
			sy = 0.86,
			thick = 0.016,
		},
	})
	-- 3~5) 좌·중·우 쇼윈도 유리 글씨 '정화중화요리 / 定和' (유리 앞 w=0.14, 전화번호 제외)
	for _, wu in { -3.8, -0.15, 3.94 } do
		local sw = if wu > 3 then 0.58 else 1.45
		Dress.sign(F, wu, 1.42, 0.14, sw, 0.56, nil, {
			{
				text = "정화중화요리",
				color = rgb(232, 62, 52),
				y = 0.34,
				sx = 0.94,
				sy = 0.56,
				stroke = WHITE,
				thick = 0.018,
			},
			{ text = "定和", color = goldInk, y = 0.78, sx = 0.45, sy = 0.3, thick = 0.01 },
		}, { lit = false })
	end
	-- 6) 중앙 창 상단 메뉴 안내판(빈 보드 제거, 전화번호·가격 미표기)
	Dress.sign(F, -0.82, 1.98, 0.14, 0.76, 0.84, WHITE, {
		{
			text = "정화중화요리",
			color = redBoard,
			y = 0.2,
			sx = 0.88,
			sy = 0.26,
			thick = 0.014,
		},
		{
			text = "짜장면 · 짬뽕\n탕수육 · 볶음밥",
			color = INK,
			y = 0.65,
			sx = 0.88,
			sy = 0.5,
			thick = 0.012,
		},
	}, { lit = false })
	-- 7) 출입문 상단 트랜섬 문구 + 문 옆 안내 보드(문 구멍 밖 u=1.42)
	Dress.sign(F, doorU, 2.68, 0.12, 1.5, 0.22, nil, {
		{ text = "환영합니다", color = WHITE, sx = 0.76, sy = 0.78, thick = 0.012 },
	}, { lit = false })
	noticeSheet(F, 1.44, 1.32, 0.16, 0.24, 0.44, rgb(42, 44, 48), "영업중", WHITE)

	-- 실측 전면 소품(출입문 +2.55와 2m 이상 이격, 돌출 <= 0.65m): 실외기 + 접이식 발판 + 한국형 배달 스쿠터(노란 통 2개)
	acUnit(F, -3.72, 0.06, 0.14, { pad = true, hoseUp = 1.1 })
	Dress.box(F, "StepStool", -2.02, 0.38, 0.36, 0.34, 0.72, 0.28, {
		color = SILVER,
		material = METAL,
	})
	-- 비례형 한국식 언더본 배달 스쿠터(좌측 중창 앞 u=-0.52, w=0.52m, 출입문 통로와 2.0m+ 이격)
	local scCream: Dress.Look = { color = rgb(232, 230, 224), family = "metal_panel" }
	local scRed: Dress.Look = { color = rgb(146, 34, 36), family = "metal_panel" }
	local scDark: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local crateYel: Dress.Look = { color = rgb(232, 184, 38) }
	for _, wx in { -1.04, 0.04 } do
		local tire = Dress.box(F, "ScooterTire", wx, 0.23, 0.52, 0.08, 0.46, 0.46, scDark)
		tire.Shape = Enum.PartType.Cylinder
		tire.CFrame = F.cf
			* CFrame.new(V(wx, 0.23, 0.52) * SPM)
			* CFrame.Angles(0, math.pi * 0.5, 0)
		local rim = Dress.box(F, "ScooterRim", wx, 0.23, 0.52, 0.09, 0.26, 0.26, {
			color = SILVER,
			material = METAL,
		})
		rim.Shape = Enum.PartType.Cylinder
		rim.CFrame = F.cf * CFrame.new(V(wx, 0.23, 0.52) * SPM) * CFrame.Angles(0, math.pi * 0.5, 0)
	end
	-- 언더본 차체(저상 스텝스루 플로어 + 붉은 전면 레그쉴드 + 프론트 포크 + 원형 헤드라이트 + 시트 + 적재대)
	Dress.box(F, "ScooterFloor", -0.5, 0.28, 0.52, 0.78, 0.1, 0.26, scDark)
	Dress.box(F, "ScooterTail", -0.14, 0.48, 0.52, 0.58, 0.16, 0.24, scRed)
	local fork = Dress.box(F, "ScooterFork", -0.96, 0.58, 0.52, 0.08, 0.68, 0.12, scDark)
	fork.CFrame = F.cf * CFrame.new(V(-0.96, 0.58, 0.52) * SPM) * CFrame.Angles(0, 0, -0.22)
	local shield = Dress.box(F, "ScooterShield", -0.88, 0.58, 0.52, 0.12, 0.52, 0.34, scCream)
	shield.CFrame = F.cf * CFrame.new(V(-0.88, 0.58, 0.52) * SPM) * CFrame.Angles(0, 0, -0.2)
	Dress.box(F, "ScooterFrontCowl", -1.0, 0.88, 0.52, 0.16, 0.16, 0.22, scRed)
	Dress.box(
		F,
		"ScooterLamp",
		-1.08,
		0.88,
		0.52,
		0.04,
		0.1,
		0.12,
		{ color = rgb(246, 242, 218), material = NEON }
	)
	Dress.box(F, "ScooterHandle", -0.92, 0.96, 0.52, 0.05, 0.05, 0.54, scDark)
	Dress.box(F, "ScooterSeat", -0.44, 0.66, 0.52, 0.44, 0.1, 0.24, scDark)
	Dress.box(F, "ScooterRack", 0.16, 0.56, 0.52, 0.76, 0.05, 0.32, scDark)
	-- 적재대 위 노란 배달 바구니 2개(바닥 접지·슬랫 띠)
	for ci, cx in { -0.02, 0.36 } do
		Dress.box(F, "DeliveryCrate" .. tostring(ci), cx, 0.72, 0.52, 0.34, 0.28, 0.32, crateYel)
		Dress.box(F, "CrateRim" .. tostring(ci), cx, 0.85, 0.52, 0.36, 0.04, 0.34, {
			color = rgb(198, 152, 26),
		})
	end

	-- 2층 클래식 석재 몰딩 창호(PAIRS2 실측: 흰색 창틀 + 화강석 인방·창대!)
	detailWin(F, -3.5, 5.25, 2.6, 1.5, WHITE, GLASS_BLUE, {
		w = 0.1,
		cols = 3,
		sill = trimStone,
		lintel = trimStone,
		deepFrame = true,
	})
	detailWin(F, -0.45, 5.25, 0.95, 1.38, WHITE, GLASS_DARK, {
		w = 0.1,
		cols = 1,
		sill = trimStone,
		lintel = trimStone,
		deepFrame = true,
	})
	detailWin(F, 2.25, 5.25, 2.15, 1.48, WHITE, GLASS_BLUE, {
		w = 0.1,
		cols = 2,
		sill = trimStone,
		lintel = trimStone,
		deepFrame = true,
	})

	-- 설비·측후면 창호·옥상
	cctvCam(F, 4.45, 3.15, 0.18)
	gasAndMeter(L, b.D * 0.5 - 2.2, 6.8, 0.02, true)
	downpipe(L, b.D * 0.5 - 0.24, 0.08, TOP, 0.1, rgb(86, 82, 78))
	downpipe(R, b.D * 0.5 - 0.24, 0.08, TOP, 0.02, rgb(86, 82, 78))
	wallVent(L, -0.5, 2.6, 0.02)
	wallVent(F, 4.45, 4.15, 0.1)
	sideWins({ L }, { 2.0, 5.15 }, WHITE, GLASS_DARK, { -0.26, 0.18 }, trimStone)
	sideWins({ R }, { 5.15 }, WHITE, GLASS_DARK, { -0.22, 0.22 }, trimStone)
	sideWins({ B }, { 2.0, 5.15 }, WHITE, GLASS_DARK, { -0.24, 0.24 }, trimStone)
	cleanParapet(b, TOP, 0.46, roughStone, rgb(68, 56, 48))
	rooftopGear(b, TOP, 5.2, sideStucco, { hasTank = true, hasRail = true, stairW = 2.2 })
	Dress.plate(F, h - 0.34, "19")
end

-- ── 9) 강남8길 49: 암갈색 고벽돌 단차형 모던 단독주택(검정 처마·콘크리트 기단·동측 석재 마당 담장) ──
Gangnam8South["강남8길 49"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h = b.W * 0.5
	local brownBrick: Dress.Look = { color = rgb(104, 90, 82), family = "slate_stone" }
	local plinth: Dress.Look = { color = rgb(146, 146, 144), family = "painted_concrete" }
	local blkMetal: Dress.Look = { color = rgb(36, 38, 42), family = "metal_panel" }
	local gardenWall: Dress.Look = { color = rgb(194, 184, 162), family = "brick_beige" }
	local sillCol = rgb(58, 60, 64)

	-- 회색 콘크리트 기단 + 좌측 고층(5.45m) & 우측 저층(3.75m) 단차 고벽돌 매스
	Dress.mass(F, "Plinth", -h, h, 0, 0.55, 0, b.D, plinth)
	Dress.mass(F, "MainBrick", -h, 1.6, 0.55, 5.45, 0, b.D, brownBrick)
	Dress.mass(F, "LowWing", 1.6, h, 0.55, 3.75, 0, b.D, brownBrick)
	Dress.box(F, "PlinthCap", 0, 0.58, 0.04, b.W + 0.08, 0.07, 0.1, {
		color = rgb(168, 168, 164),
		family = "granite_panel",
	})
	horizCourses(F, 1.1, 3.5, 0.6, rgb(78, 64, 56), 0.008, 0.015)
	horizCourses(B, 1.1, 3.5, 0.6, rgb(78, 64, 56), 0.008, 0.015)

	-- 검정 금속 지붕 두겁·처마 띠(yard_090 북측 L면 돌출 <= 0.10m 엄수)
	Dress.box(F, "CapHighF", -h * 0.5 + 0.8, 5.46, 0.04, h + 1.72, 0.24, 0.24, blkMetal)
	Dress.box(F, "CapLowF", 1.6 + (h - 1.6) * 0.5, 3.76, 0.04, h - 1.52, 0.22, 0.24, blkMetal)
	Dress.box(L, "CapHighN", 0, 5.46, 0.03, b.D + 0.08, 0.24, 0.16, blkMetal)
	Dress.box(R, "CapLowS", 0, 3.76, 0.04, b.D + 0.12, 0.22, 0.2, blkMetal)
	Dress.box(B, "CapHighB", h * 0.5 - 0.8, 5.46, 0.04, h + 1.72, 0.24, 0.24, blkMetal)
	Dress.box(B, "CapLowB", -1.6 - (h - 1.6) * 0.5, 3.76, 0.04, h - 1.52, 0.22, 0.24, blkMetal)
	Dress.box(F, "RoofHigh", -h * 0.5 + 0.8, 5.42, -b.D * 0.5, h + 1.5, 0.12, b.D - 0.1, {
		color = rgb(94, 96, 98),
		material = CONCRETE,
	})
	Dress.box(F, "RoofLow", 1.6 + (h - 1.6) * 0.5, 3.72, -b.D * 0.5, h - 1.7, 0.12, b.D - 0.1, {
		color = rgb(94, 96, 98),
		material = CONCRETE,
	})

	-- 정면(W) 단차 선홈통 + 검은 루버 창 + 원형 벽부등 + 계량기·우체통
	downpipe(F, 1.56, 0.08, 5.42, 0.04, rgb(36, 38, 42))
	downpipe(R, -b.D * 0.42, 0.08, 3.74, 0.02, rgb(36, 38, 42))
	Dress.box(F, "LouverWinFrame", -2.1, 1.85, 0.05, 1.78, 0.78, 0.08, blkMetal)
	weldedLouvers(F, "FrontLouver", -2.1, 1.85, 0.09, 1.64, 0.66, 0.06, 7, blkMetal)
	detailWin(
		F,
		3.65,
		2.12,
		1.48,
		0.76,
		INK,
		rgb(32, 34, 38),
		{ w = 0.04, cols = 1, sill = sillCol }
	)
	wallSconce(F, -3.55, 3.45, 0.02, INK)
	wallSconce(F, 2.25, 2.55, 0.02, INK)
	wallVent(F, -4.6, 2.4, 0.02, rgb(52, 54, 58))
	wallVent(F, 4.9, 2.8, 0.02, rgb(52, 54, 58))
	mailboxBank(F, 2.35, 1.32, 0.03, 1, rgb(48, 50, 54), "POST")
	noticeSheet(F, 2.85, 1.42, 0.03, 0.16, 0.22, rgb(42, 44, 48), "BELL", WHITE)

	-- 동측(B=E, 실측 zoom2 4YwYihiw:300): 베이지 수평 적층석 담장 + 안쪽 연베이지 미장 프라이버시 담장 + 현관 + 금속 캐노피 + 마당 식생!
	Dress.box(B, "EastGardenWall", 0, 0.85, 0.55, b.W - 0.6, 1.62, 0.24, gardenWall, true)
	Dress.box(B, "EastWallCap", 0, 1.69, 0.55, b.W - 0.52, 0.08, 0.3, blkMetal)
	Dress.box(B, "EastInnerPrivacy", 2.95, 0.86, 0.26, 3.6, 1.72, 0.16, {
		color = rgb(196, 174, 152),
		family = "painted_concrete",
	}, true)
	entryDoor(B, 0.2, 0.04, 1.18, 2.22, {
		frameCol = INK,
		leafCol = rgb(68, 48, 38),
		step = true,
		keypad = true,
	})
	Dress.box(B, "EastEntryHood", 0.2, 2.58, 0.22, 1.65, 0.22, 0.42, blkMetal)
	detailWin(B, -3.2, 2.05, 1.85, 1.15, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(B, 3.3, 4.25, 2.15, 1.25, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(B, 3.2, 2.1, 2.3, 0.72, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	-- 마당 식생(placeShrub) + 설비
	pottedPlant(B, -4.4, 0.0, 0.28, 0.34, 0.32, 0.56, 0.72, rgb(134, 130, 124), LEAF_DARK)
	pottedPlant(B, -3.6, 0.0, 0.28, 0.32, 0.3, 0.5, 0.62, rgb(134, 130, 124), LEAF_MID)
	acUnit(R, 1.4, 0.08, 0.02, { pad = true, hoseUp = 1.2 })
	gasAndMeter(R, -1.8, 3.5, 0.02, true)
	-- 옥상 보일러 연통/배기 벤트 2개
	for _, vu in { -2.4, 0.2 } do
		Dress.box(F, "RoofVentPipe", vu, 5.82, -b.D * 0.48, 0.14, 0.72, 0.14, blkMetal)
		Dress.box(F, "RoofVentCap", vu, 6.2, -b.D * 0.48, 0.24, 0.06, 0.24, blkMetal)
	end

	sideWins({ L }, { 2.15 }, INK, GLASS_DARK, { -0.26, 0.26 }, sillCol, true)
	sideWins({ R }, { 2.05 }, INK, GLASS_DARK, { -0.24, 0.24 }, sillCol)
	Dress.plate(F, 2.4, "49")
end

-- ── 10) 강남8길 52: 3층 1층 황토벽돌 + 2~3층 연분홍회색 석재 + 긴 남측 창호·실외기 2대·방범창 ──
Gangnam8South["강남8길 52"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.2
	local yellowBrick: Dress.Look = { color = rgb(192, 174, 134), family = "brick_beige" }
	local upperStone: Dress.Look = { color = rgb(198, 192, 188), family = "granite_panel" }
	local tanAccent: Dress.Look = { color = rgb(186, 154, 130), family = "granite_panel" }
	local sillCol = rgb(164, 156, 150)

	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, yellowBrick)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, upperStone)
	Dress.box(F, "BrickPlinth", 0, 0.2, 0.03, b.W + 0.04, 0.4, 0.06, {
		color = rgb(156, 154, 148),
		family = "painted_concrete",
	})

	-- 2층 하부 따뜻한 베이지 수평 띠 + 우측 모서리 세로 포인트 띠 + 북측 감싸기
	Dress.box(F, "Belt2F", 0, 3.68, 0.09, b.W + 0.16, 0.52, 0.18, tanAccent)
	Dress.box(F, "Belt2FCap", 0, 3.96, 0.11, b.W + 0.2, 0.07, 0.22, {
		color = rgb(154, 128, 108),
		family = "granite_panel",
	})
	Dress.box(F, "CornerStrip", h - 0.55, 6.8, 0.08, 1.1, 6.7, 0.12, tanAccent)
	Dress.box(R, "Belt2FS", 0, 3.68, 0.07, b.D + 0.1, 0.48, 0.14, tanAccent)
	Dress.box(L, "Belt2FN", 0, 3.68, 0.07, b.D + 0.1, 0.48, 0.14, tanAccent)

	-- 정면(W=F, 실측 l4Czr:111): 1층 무창 황토벽돌 + 2층 깔끔한 연회색 석재 + 3층 창호(출입구·주차는 남측 R)
	detailWin(F, -1.5, 8.45, 1.85, 1.38, WHITE, GLASS_BLUE, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		lintel = rgb(166, 152, 142),
	})
	detailWin(F, 1.65, 8.45, 1.55, 1.38, WHITE, GLASS_BLUE, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		lintel = rgb(166, 152, 142),
	})

	-- 긴 남측(R=S, 실측 zoom2 4YwYihiw:75): 3열 창호 + 3층 금속 안전난간 + 흰 방범창 + 벽걸이 AC 실외기 2대 나란히 + 가스관·우수관!
	for _, lv in { 5.3, 8.45 } do
		for _, k in { -0.32, 0.0, 0.32 } do
			detailWin(R, R.width * k, lv, 1.65, 1.28, WHITE, GLASS_BLUE, {
				w = 0.03,
				cols = 2,
				sill = sillCol,
				bars = if lv > 7 and k == 0 then WHITE else nil,
			})
			if lv > 7 and k ~= 0 then
				weldedRail(R, "SouthGuard3F", R.width * k, lv - 0.64, 0.16, 1.72, 0.62, 7, {
					color = SILVER,
					material = METAL,
				})
			end
		end
	end
	detailWin(R, -R.width * 0.28, 1.85, 1.65, 1.18, WHITE, GLASS_BLUE, {
		w = 0.03,
		cols = 2,
		sill = sillCol,
		bars = WHITE,
	})
	detailWin(R, R.width * 0.28, 1.85, 1.65, 1.18, WHITE, GLASS_BLUE, {
		w = 0.03,
		cols = 2,
		sill = sillCol,
		bars = WHITE,
	})
	acUnit(R, -R.width * 0.14, 3.92, 0.02, { bracket = true, hoseUp = 0.9 })
	acUnit(R, -R.width * 0.14 + 1.02, 3.92, 0.02, { bracket = true, hoseUp = 0.9 })
	acUnit(L, b.D * 0.2, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	gasAndMeter(R, R.width * 0.44, 9.6, 0.02, true)
	downpipe(R, -R.width * 0.46, 0.08, TOP, 0.02, rgb(116, 118, 122))
	downpipe(L, b.D * 0.44, 0.08, TOP, 0.02, rgb(116, 118, 122))
	wallVent(R, 0.4, 4.2, 0.02)
	cctvCam(F, -h + 0.55, 3.18, 0.06)
	pottedPlant(F, -3.45, 0.0, 0.36, 0.3, 0.28, 0.44, 0.5, rgb(164, 108, 82), LEAF_MID)

	sideWins({ L }, { 2.0, 5.3, 8.45 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.3, 8.45 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	cleanParapet(b, TOP, 0.42, upperStone, rgb(92, 88, 86))
	rooftopGear(b, TOP, 2.0, upperStone, { hasTank = true, hasRail = true })
	Dress.plate(F, 3.2, "52")
end

-- ── 11) 강남8길 23: 미미식품(주) 안동영업소 / 태성식품 (3층 실내 도소매, doorU=-2.55 통행 보장, 원주 기둥·2층 곡선 차양) ──
Gangnam8South["강남8길 23"] = function(model: Model)
	local doorU = -2.55
	local b = openModel(model, { doorAt = doorU, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(184, 186, 190), family = "granite_panel" }
	local trimStone: Dress.Look = { color = rgb(156, 158, 164), family = "granite_panel" }
	local sillCol = rgb(150, 152, 158)
	local navy = rgb(42, 42, 128)
	local frameGreen = rgb(42, 68, 56)

	local hasInt, bu0, bu1 = finishGround(model, b, doorU, 3.4, stone, stone)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)

	-- 1층 전면: 정렬된 구멍 3개(좌창 -5.45..-3.76, 출입문 -3.50..-1.60, 우창 -1.32..3.55), 100% 통행 보장!
	local holes: { Dress.Hole } = {
		{ u0 = -5.45, u1 = -3.76, v0 = 0.3, v1 = 2.45 },
		{ u0 = doorU - 0.95, u1 = doorU + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = -1.32, u1 = 3.55, v0 = 0.3, v1 = 2.45 },
	}
	Dress.wall(F, "Front1F", -h, 3.85, 0, 3.4, 0.14, stone, holes)
	shopPane(F, -5.45, -3.76, 0.3, 2.45, hasInt, bu0, bu1, GLASS_GREEN, frameGreen, 0.06)
	shopPane(F, -1.32, 3.55, 0.3, 2.45, hasInt, bu0, bu1, GLASS_GREEN, frameGreen, 0.06)
	shopDoorTrim(F, doorU, 0.08, frameGreen, SILVER, rgb(52, 56, 60))
	Dress.box(F, "ShopApron", 0, 0.025, 0.42, b.W, 0.05, 0.84, {
		color = rgb(156, 158, 160),
		family = "painted_concrete",
	})
	-- 출입문 앞 2단 화강석 계단(비충돌 통행 보장, PAIRS2 실측)
	Dress.box(F, "EntryStep1", doorU, 0.06, 0.36, 2.25, 0.12, 0.56, trimStone, false)
	Dress.box(F, "EntryStep2", doorU, 0.14, 0.18, 2.05, 0.08, 0.28, stone, false)

	-- 실측(PAIRS2): 출입문 양옆 두툼한 화강석 원형 기둥 2개(dia=0.34m, 문 구멍 [-3.50,-1.60] 완전 외곽 -3.70 / -1.40!)
	for _, cu in { -3.7, -1.4 } do
		Dress.box(F, "ColBase", cu, 0.2, 0.26, 0.4, 0.4, 0.4, trimStone, true)
		local col = Dress.box(F, "RoundCol", cu, 1.4, 0.26, 2.08, 0.34, 0.34, stone, true)
		col.Shape = Enum.PartType.Cylinder
		col.CFrame = F.cf * CFrame.new(V(cu, 1.4, 0.26) * SPM) * CFrame.Angles(0, 0, math.pi * 0.5)
		Dress.box(F, "ColCap", cu, 2.52, 0.26, 0.42, 0.22, 0.42, trimStone)
	end
	Dress.box(F, "ShopCornice1F", -0.8, 2.66, 0.26, 10.6, 0.18, 0.38, trimStone)

	-- 우측(남측) 녹색 유리 계단실 + 1층 주거 현관 + 우측 차고/창고 캐노피(실측 Y65sSN)
	local sbU, sbW = (3.85 + h) * 0.5, h - 3.85
	Dress.box(F, "StairBay1F", sbU, 1.7, 0.08, sbW, 3.4, 0.2, stone, true)
	entryDoor(F, sbU, 0.18, math.min(1.4, sbW - 0.88), 2.26, {
		frameCol = frameGreen,
		leafCol = GLASS_DARK,
		transom = true,
		keypad = true,
		noticeText = "공지",
	})
	curtainBay(
		F,
		sbU,
		6.95,
		0.14,
		math.min(2.05, sbW - 0.35),
		6.25,
		2,
		5,
		rgb(44, 62, 56),
		GLASS_GREEN,
		0.36
	)
	-- 계단실 틸트 오픈 호퍼창 2개(실측 zoom1!)
	for _, hv in { 4.25, 7.25 } do
		local hop = Dress.box(F, "HopperSash", 5.68, hv, 0.3, 0.96, 0.56, 0.04, {
			color = rgb(98, 146, 134),
			reflect = 0.28,
		})
		hop.CFrame = F.cf * CFrame.new(V(5.68, hv, 0.3) * SPM) * CFrame.Angles(0.55, 0, 0)
	end
	awningWithRibs(R, b.D * 0.5 - 1.6, 2.48, 2.8, 0.65, 0.16, rgb(232, 232, 228), rgb(92, 96, 100))

	-- 실측 간판(전화번호 제외, 유리 앞쪽 w=0.14 배치)
	-- 1) 좌측 흰 간판 '돈가스·냉면 소매' + 상단 적·청 기하 웨이브 마크(PAIRS2 실측)
	signBox(F, -4.95, 3.16, 0.2, 2.65, 1.04, 0.2, rgb(188, 192, 196), WHITE, {
		{
			text = "돈가스·냉면 소매",
			color = INK,
			y = 0.74,
			sx = 0.92,
			sy = 0.38,
			thick = 0.02,
		},
	}, 1)
	-- 적·청 기하 웨이브 심볼(상표 복제 없이 기하 도형으로 색채·실루엣 구현, Sign 전면 w=0.405 앞쪽 배치)
	local wvBlue = Dress.box(F, "WaveMarkB", -5.22, 3.36, 0.418, 0.72, 0.16, 0.02, {
		color = rgb(36, 62, 152),
	})
	wvBlue.CFrame = F.cf * CFrame.new(V(-5.22, 3.36, 0.418) * SPM) * CFrame.Angles(0, 0, 0.36)
	local wvRed = Dress.box(F, "WaveMarkR", -4.72, 3.32, 0.418, 0.72, 0.16, 0.02, {
		color = rgb(196, 36, 44),
	})
	wvRed.CFrame = F.cf * CFrame.new(V(-4.72, 3.32, 0.418) * SPM) * CFrame.Angles(0, 0, -0.36)
	-- 2) 주 보라남색 간판 '미미식품(주) 안동영업소 / 태성식품' (다단 문구, 전화번호 제외)
	signBox(F, 0.15, 3.16, 0.2, 7.5, 1.04, 0.2, rgb(188, 192, 196), navy, {
		{
			text = "원액류 / 양념소스 / 분말류 / 덮밥류 / 찌개류",
			color = rgb(232, 242, 196),
			x = 0.5,
			y = 0.16,
			sx = 0.92,
			sy = 0.2,
			thick = 0.014,
		},
		{
			text = "미미식품 (주)",
			color = WHITE,
			x = 0.35,
			y = 0.52,
			sx = 0.62,
			sy = 0.46,
			thick = 0.026,
		},
		{
			text = "안동영업소\n태성식품",
			color = WHITE,
			x = 0.82,
			y = 0.54,
			sx = 0.28,
			sy = 0.48,
			thick = 0.016,
		},
		{
			text = "식자재 도 · 소매 전문 납품",
			color = rgb(224, 232, 250),
			x = 0.5,
			y = 0.86,
			sx = 0.72,
			sy = 0.18,
			thick = 0.012,
		},
	}, 3)
	-- 3~4) 좌측 쇼윈도 '취급품목' + 빨간 띠 '단체급식, 스낵, 식당납품'(실측 jRsDIJ)
	Dress.sign(F, -4.55, 1.62, 0.14, 1.52, 0.82, nil, {
		{ text = "취급품목", color = WHITE, y = 0.18, sx = 0.62, sy = 0.24, thick = 0.012 },
		{
			text = "돈가스 · 각종양념소스\n면 · 우동",
			color = WHITE,
			y = 0.66,
			sx = 0.94,
			sy = 0.56,
			thick = 0.012,
		},
	}, { lit = false })
	Dress.sign(F, -4.55, 1.04, 0.14, 1.56, 0.24, WHITE, {
		{
			text = "단체급식, 스낵, 식당납품",
			color = rgb(176, 36, 40),
			sx = 0.94,
			sy = 0.78,
			thick = 0.014,
		},
	}, { lit = false })
	-- 5~6) 출입문 좌우 인접 고정창 상단 '미미식품' / '태성식품' (문 구멍 바깥 배치!)
	Dress.sign(F, -4.25, 2.18, 0.14, 0.95, 0.34, rgb(28, 118, 66), {
		{ text = "미미식품", color = WHITE, sx = 0.88, sy = 0.74, thick = 0.016 },
	}, { lit = false })
	Dress.sign(F, -0.78, 1.38, 0.14, 0.95, 0.36, rgb(28, 118, 66), {
		{ text = "태성식품", color = WHITE, sx = 0.88, sy = 0.74, thick = 0.016 },
	}, { lit = false })
	-- 7~8) 우측 쇼윈도 '취급품목' + '냉동·냉장식품 도·소매'(실측 LlP4jL)
	Dress.sign(F, 1.45, 1.66, 0.14, 2.55, 0.92, nil, {
		{ text = "취급품목", color = WHITE, y = 0.14, sx = 0.52, sy = 0.22, thick = 0.012 },
		{
			text = "단무지 · 떡갈비 · 맛꼬지\n각종만두류 · 육수 · 어묵\n덮밥류 · 각종김치",
			color = WHITE,
			y = 0.64,
			sx = 0.94,
			sy = 0.68,
			thick = 0.012,
		},
	}, { lit = false })
	Dress.sign(F, 1.45, 1.04, 0.14, 2.45, 0.26, WHITE, {
		{
			text = "냉동·냉장식품 도·소매",
			color = navy,
			sx = 0.9,
			sy = 0.78,
			thick = 0.015,
		},
	}, { lit = false })
	-- 9) 출입문 상단 트랜섬 안내
	Dress.sign(F, doorU, 2.68, 0.12, 1.65, 0.24, nil, {
		{ text = "도·소매 전문", color = WHITE, sx = 0.82, sy = 0.76, thick = 0.012 },
	}, { lit = false })

	-- 실측 전면 좌측 모서리 식자재 플라스틱 박스 더미 + 화분(placeShrub, 문 -2.55와 2m 이격, 돌출 <= 0.65m)
	for row = 0, 3 do
		local colsList =
			{ rgb(224, 178, 36), rgb(38, 118, 68), rgb(118, 56, 134), rgb(38, 62, 118) }
		Dress.box(F, "FoodCrateL", -5.75, 0.18 + row * 0.28, 0.42, 0.56, 0.26, 0.38, {
			color = colsList[row + 1],
		})
		if row < 3 then
			Dress.box(F, "FoodCrateR", -5.12, 0.18 + row * 0.28, 0.42, 0.56, 0.26, 0.38, {
				color = colsList[(row + 1) % 4 + 1],
			})
		end
	end
	pottedPlant(F, -4.45, 0.02, 0.48, 0.28, 0.26, 0.42, 0.44, WHITE, LEAF_MID)
	pottedPlant(F, 4.18, 0.02, 0.42, 0.28, 0.26, 0.4, 0.44, WHITE, LEAF_DARK)

	-- 2층 곡선형 석재 몰딩 차양 + 창문 3개(중앙 창에 창문형 에어컨 포함!), 3층 창문 + 철제 발코니 난간
	for _, wu in { -4.45, -1.55, 1.55 } do
		local ww = if wu == -1.55 then 0.95 else 1.88
		detailWin(F, wu, 5.15, ww, 1.38, WHITE, GLASS_DARK, {
			w = 0.04,
			cols = if ww > 1.2 then 2 else 1,
			sill = sillCol,
		})
		-- 2층 특유의 둥근 하부 석재 차양 후드(실측 zoom1!)
		Dress.box(F, "WinHoodTop", wu, 6.26, 0.16, ww + 0.36, 0.16, 0.28, trimStone)
		Dress.box(F, "WinHoodCorbel", wu, 6.1, 0.13, ww + 0.18, 0.18, 0.22, stone)
	end
	-- 2층 중앙 소형 창 하부 창문형 에어컨(실측 zoom1!)
	Dress.box(F, "WinAC", -1.55, 4.64, 0.12, 0.48, 0.34, 0.18, {
		color = rgb(224, 224, 218),
		family = "metal_panel",
	})
	detailWin(F, -3.5, 8.38, 1.92, 1.42, WHITE, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, 1.2, 8.38, 1.92, 1.42, WHITE, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })
	weldedRail(F, "GuardRail3F", -1.2, 7.05, 0.14, 7.6, 0.88, 20, {
		color = INK,
		material = METAL,
	})

	-- 설비·우편함·측후면 창호·옥상
	mailboxBank(F, 4.18, 1.38, 0.2, 4, rgb(124, 128, 134), "우편함")
	cctvCam(F, 3.85, 3.12, 0.16)
	gasAndMeter(R, b.D * 0.5 - 0.35, 9.6, 0.02, true)
	acUnit(R, -b.D * 0.2, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	downpipe(F, -h + 0.14, 0.08, TOP, 0.04, rgb(92, 96, 102))
	downpipe(R, b.D * 0.5 - 0.14, 0.08, TOP, 0.02, rgb(92, 96, 102))
	wallVent(F, -2.95, 4.15, 0.02)
	sideWins({ L, R }, { 5.2, 8.38 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.38 }, WHITE, GLASS_BLUE, { -0.24, 0.24 }, sillCol)
	cleanParapet(b, TOP, 0.44, stone, rgb(76, 80, 84))
	rooftopGear(b, TOP, 5.0, stone, { hasTank = true, hasRail = true, stairW = 2.3 })
	Dress.plate(F, 4.05, "23")
end

-- ── 12) 강남8길 47-3: 적갈색 벽돌 1층 단독주택(어두운 슁글 박공지붕·흰 처마 띠·방범창·화분 군락) ──
Gangnam8South["강남8길 47-3"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_S })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 3.7
	local redBrick: Dress.Look = { color = rgb(134, 68, 56), family = "brick_red" }
	local plinth: Dress.Look = { color = rgb(156, 156, 152), family = "painted_concrete" }
	local whiteTrim: Dress.Look = { color = WHITE, family = "painted_concrete" }
	local roofShingle: Dress.Look = { color = rgb(68, 56, 52), material = SHINGLE }
	local gutterLook: Dress.Look = { color = rgb(88, 90, 94), material = METAL }
	local sillCol = rgb(164, 162, 158)

	Dress.mass(F, "Plinth", -h, h, 0, 0.48, 0, b.D, plinth)
	Dress.mass(F, "GroundCore", -h, h, 0.48, TOP, 0, b.D, redBrick)
	Dress.box(F, "PlinthLedge", 0, 0.5, 0.03, b.W + 0.06, 0.06, 0.08, {
		color = rgb(176, 174, 170),
		family = "granite_panel",
	})
	horizCourses(F, 1.05, TOP - 0.35, 0.58, rgb(104, 52, 42), 0.008, 0.015)
	horizCourses(L, 1.05, TOP - 0.35, 0.58, rgb(104, 52, 42), 0.008, 0.015)
	horizCourses(R, 1.05, TOP - 0.35, 0.58, rgb(104, 52, 42), 0.008, 0.015)

	-- 흰 처마 띠 + 동·서 박공벽 & 남·북 경사 슁글 지붕(over=0.22m로 yard_012/yard_078 비침범)
	Dress.box(F, "EaveF", 0, TOP - 0.08, 0.08, b.W + 0.24, 0.2, 0.2, whiteTrim)
	Dress.box(B, "EaveB", 0, TOP - 0.08, 0.08, b.W + 0.24, 0.2, 0.2, whiteTrim)
	Dress.box(F, "GutterF", 0, TOP - 0.02, 0.22, b.W + 0.32, 0.09, 0.1, gutterLook)
	Dress.box(B, "GutterB", 0, TOP - 0.02, 0.22, b.W + 0.32, 0.09, 0.1, gutterLook)
	Dress.pitched(R, b.D, b.W, TOP, 1.65, 0.22, roofShingle)
	Dress.gable(R, "GableE", TOP, b.D, 1.65, 0.22, redBrick)
	Dress.gable(L, "GableW", TOP, b.D, 1.65, 0.22, redBrick)
	Dress.box(F, "RoofRidge", 0, TOP + 1.72, -b.D * 0.5, b.W + 0.4, 0.14, 0.18, {
		color = rgb(52, 46, 44),
		family = "metal_panel",
	})
	-- 박공 환기창 + 굴뚝 배기통
	Dress.box(R, "GableVent", 0, TOP + 0.85, 0.06, 0.65, 0.42, 0.08, whiteTrim)
	Dress.box(L, "GableVentW", 0, TOP + 0.85, 0.06, 0.65, 0.42, 0.08, whiteTrim)
	Dress.box(F, "BoilerChimney", 2.4, TOP + 1.45, -b.D * 0.32, 0.16, 1.2, 0.16, {
		color = SILVER,
		material = METAL,
	})
	Dress.box(F, "ChimneyCap", 2.4, TOP + 2.08, -b.D * 0.32, 0.28, 0.07, 0.28, {
		color = SILVER,
		material = METAL,
	})

	-- 현관 출입문 + 계단 + 차양 + 우체통 + 흰 창틀(방범창) + 화분 군락(placeShrub)
	entryDoor(F, -2.4, 0.04, 1.18, 2.08, {
		frameCol = rgb(72, 54, 44),
		leafCol = rgb(88, 64, 52),
		step = true,
		keypad = true,
	})
	awningWithRibs(F, -2.4, 2.65, 1.95, 0.58, 0.2, rgb(66, 70, 74), rgb(44, 48, 52))
	wallSconce(F, -1.52, 2.28, 0.04, INK)
	mailboxBank(F, -3.45, 1.38, 0.04, 1, rgb(184, 44, 40), "POST")
	noticeSheet(F, -1.55, 1.42, 0.04, 0.16, 0.22, rgb(44, 46, 50), "BELL", WHITE)

	detailWin(F, 0.65, 1.95, 2.2, 1.28, WHITE, GLASS_DARK, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		bars = WHITE,
	})
	detailWin(F, 3.85, 1.95, 1.65, 1.28, WHITE, GLASS_DARK, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		bars = WHITE,
	})
	-- 전면 낮은 콘크리트 화단 경계 + 메쉬 펜스 + 실측(zoom3) 다수 화분 식생(placeShrub, 돌출 <= 0.55m)
	Dress.box(F, "FrontCurb", 1.8, 0.14, 0.45, 7.2, 0.28, 0.16, plinth)
	weldedRail(F, "YardMeshFence", 2.0, 0.28, 0.46, 6.2, 0.72, 14, {
		color = rgb(196, 200, 204),
		material = METAL,
	})
	for _, pot in
		{
			{ -0.4, 0.32, 0.28, 0.46, 0.54, rgb(124, 122, 118), LEAF_DARK },
			{ 0.35, 0.28, 0.26, 0.42, 0.46, rgb(164, 96, 72), LEAF_MID },
			{ 1.15, 0.34, 0.3, 0.48, 0.58, rgb(104, 124, 134), LEAF_DARK },
			{ 2.35, 0.3, 0.28, 0.44, 0.5, rgb(156, 102, 78), LEAF_MID },
			{ 3.15, 0.3, 0.26, 0.44, 0.48, rgb(118, 122, 126), LEAF_DARK },
			{ -4.65, 0.34, 0.3, 0.52, 0.6, rgb(158, 98, 72), LEAF_MID },
		}
	do
		pottedPlant(F, pot[1], 0.0, 0.42, pot[2], pot[3], pot[4], pot[5], pot[6], pot[7])
	end

	-- 설비 + 측·후면 창호
	acUnit(F, 4.95, 0.06, 0.04, { pad = true, hoseUp = 1.1 })
	acUnit(L, -b.D * 0.22, 0.06, 0.02, { pad = true, hoseUp = 1.1 })
	gasAndMeter(R, -b.D * 0.28, 3.4, 0.02, true)
	downpipe(F, -h + 0.14, 0.08, TOP, 0.06, rgb(88, 90, 94))
	downpipe(F, h - 0.14, 0.08, TOP, 0.06, rgb(88, 90, 94))
	downpipe(B, -h + 0.16, 0.08, TOP, 0.04, rgb(88, 90, 94))
	wallVent(F, -0.85, 2.85, 0.02)
	wallVent(B, 1.2, 2.6, 0.02)
	wallSconce(F, -3.28, 2.28, 0.04, INK)
	sideWins({ L, R }, { 1.95 }, WHITE, GLASS_DARK, { -0.24, 0.24 }, sillCol)
	sideWins({ B }, { 1.95 }, WHITE, GLASS_DARK, { -0.26, 0.26 }, sillCol)
	Dress.plate(F, -3.45, "47-3")
end

-- ── 13) 강남8길 27: ELITE (4층 필로티, 황토 거친 화강석 1층 + 분홍회색 석재·코너 쿽인 + 황동 창틀) ──
Gangnam8South["강남8길 27"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 13.4
	local ochreStone: Dress.Look = { color = rgb(142, 118, 98), family = "granite_panel" }
	local friezeStone: Dress.Look = { color = rgb(138, 104, 94), family = "slate_stone" }
	local upperStone: Dress.Look = { color = rgb(162, 146, 142), family = "granite_panel" }
	local sideStucco: Dress.Look = { color = rgb(198, 196, 194), family = "dryvit" }
	local quoinCol = rgb(134, 102, 88)
	local goldFrame = rgb(164, 148, 74)
	local sillCol = rgb(136, 122, 114)

	pilotiBase(b, ochreStone, ochreStone, 0, 0, rgb(136, 86, 76), nil, {
		darkCeiling = true,
		backWin = true,
		checkerPad = true,
		noNotice = true,
		noPierL = true,
		noParkLines = true,
	})
	-- 실측(Y65sSN:103 · PAIRS2): 좌측 1층 황토석 실벽+황동 창틀 + 중앙-좌측 매입 '엘리트' 현관 로비!
	Dress.mass(F, "LeftRoom1F", -h, -3.2, 0, 3.4, 0, b.D - 2.3, ochreStone)
	detailWin(F, -4.45, 1.85, 1.15, 1.22, goldFrame, GLASS_BLUE, {
		w = 0.04,
		cols = 2,
		rows = 2,
		sill = sillCol,
	})
	Dress.mass(F, "LobbyCore", -3.2, -1.3, 0, 3.4, 1.2, b.D - 2.3, ochreStone)
	Dress.box(F, "LobbyPierR", -1.25, 1.7, -0.35, 0.55, 3.4, 0.62, ochreStone, true)
	entryDoor(F, -2.25, -1.2, 1.42, 2.3, {
		frameCol = goldFrame,
		leafCol = GLASS_DARK,
		transom = true,
		keypad = true,
	})
	-- 실측(PAIRS2): 1층 거친 석재 0.82m 프리즈 띠 + 좌측 음각 '엘리트' 명패 + 적녹 교차 블록 앞마당(용접 최적화)
	Dress.box(F, "StoneFrieze", 0, 3.24, 0.1, b.W + 0.14, 0.82, 0.22, friezeStone, true)
	Dress.box(F, "FriezeLedgeTop", 0, 3.68, 0.13, b.W + 0.2, 0.08, 0.26, ochreStone)
	Dress.box(F, "FriezeLedgeBot", 0, 2.8, 0.12, b.W + 0.18, 0.07, 0.24, ochreStone)
	local friezeJoints: { BasePart } = {}
	for fi = -4, 4 do
		local jp = Instance.new("Part")
		jp.Anchored = true
		jp.Size = V(0.04, 0.78, 0.02) * SPM
		jp.Position = V(fi * 1.15, 3.24, 0.22) * SPM
		jp.Parent = F.parent
		table.insert(friezeJoints, jp)
	end
	flushWeld(F, friezeJoints, "FriezeJoints", { color = rgb(98, 76, 68) })
	Dress.sign(F, -2.25, 3.24, 0.23, 1.3, 0.44, nil, {
		{ text = "엘리트", color = rgb(86, 64, 56), sx = 0.85, sy = 0.78, thick = 0.018 },
	}, { lit = false })
	Dress.box(F, "FrontPave", 0, 0.025, 0.4, b.W, 0.05, 0.76, {
		color = rgb(136, 76, 68),
		family = "paving_block",
	})
	local frontRed: { BasePart } = {}
	local frontGrn: { BasePart } = {}
	for pi = -5, 5 do
		local fp = Instance.new("Part")
		fp.Anchored = true
		fp.Size = V(0.54, 0.008, 0.68) * SPM
		fp.Position = V(pi * 1.08, 0.053, 0.4) * SPM
		fp.Parent = F.parent
		if pi % 2 == 0 then
			table.insert(frontGrn, fp)
		else
			table.insert(frontRed, fp)
		end
	end
	flushWeld(F, frontGrn, "FrontPaveGrn", { color = rgb(76, 108, 74) })
	flushWeld(F, frontRed, "FrontPaveRed", { color = rgb(142, 74, 68) })

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, upperStone)

	-- 실측(zoom3 · Y65sSN:103): 좌·우 양 모서리 교대 요철 거친 석재 코너 쿽인(Quoins, 1파트 용접!)
	local quoinPieces: { BasePart } = {}
	for qv = 4.0, TOP - 0.4, 0.82 do
		local qw = if math.floor(qv * 1.2) % 2 == 0 then 0.56 else 0.34
		for _, sx in { -1, 1 } do
			local qp = Instance.new("Part")
			qp.Anchored = true
			qp.Size = V(qw, 0.38, 0.12) * SPM
			qp.Position = V(sx * (h - qw * 0.5 + 0.04), qv, 0.08) * SPM
			qp.Parent = F.parent
			table.insert(quoinPieces, qp)
		end
	end
	flushWeld(F, quoinPieces, "CornerQuoins", { color = quoinCol })

	-- 2층 우측 하단 붉은 입체글자 ELITE + 우편함 + CCTV + 벽부등
	Dress.sign(F, 3.65, 4.02, 0.12, 1.75, 0.54, nil, {
		{ text = "ELITE", color = rgb(212, 68, 52), sx = 0.92, sy = 0.8, thick = 0.028 },
	}, { lit = false })
	mailboxBank(F, 2.2, 1.48, -(b.D - 2.3), 5, rgb(104, 96, 92), "우편함")
	wallSconce(F, -3.46, 2.55, 0.02, rgb(76, 62, 54))
	cctvCam(F, h - 0.5, 2.78, 0.08)

	-- 2~4층 황동빛 창틀(좌·중·우 3열, PAIRS2 실측 3x2 / 2x2 격자 + 석재 인방·창대·얼룩)
	for _, lv in { 5.25, 8.4, 11.55 } do
		detailWin(F, -3.05, lv, 1.88, 1.46, goldFrame, GLASS_BLUE, {
			w = 0.04,
			cols = 3,
			rows = 2,
			sill = sillCol,
			lintel = sillCol,
		})
		detailWin(F, -0.35, lv, 0.96, 1.38, goldFrame, GLASS_BLUE, {
			w = 0.04,
			cols = 2,
			rows = 2,
			sill = sillCol,
			lintel = sillCol,
		})
		detailWin(F, 2.85, lv, 1.98, 1.46, goldFrame, GLASS_BLUE, {
			w = 0.04,
			cols = 3,
			rows = 2,
			sill = sillCol,
			lintel = sillCol,
		})
	end
	wallVent(F, -0.58, 6.42, 0.02, rgb(64, 62, 60))
	wallVent(F, -0.12, 6.42, 0.02, rgb(64, 62, 60))

	-- 남측(R=S) 연회색 스터코 + 3층/2층 발코니 난간 + 창호 + 실외기·가스관·우수관
	Dress.wall(R, "SouthStucco", -b.D * 0.5, b.D * 0.5, 3.4, TOP, 0.06, sideStucco)
	panelJoints(R, 4.1, TOP - 0.3, 1.5, 2.6, rgb(164, 162, 160), 0.066)
	for _, lv in { 5.25, 8.4, 11.55 } do
		detailWin(
			R,
			-2.6,
			lv,
			1.72,
			1.32,
			WHITE,
			GLASS_BLUE,
			{ w = 0.06, cols = 2, sill = sillCol }
		)
		detailWin(R, 2.6, lv, 1.72, 1.32, WHITE, GLASS_BLUE, { w = 0.06, cols = 2, sill = sillCol })
	end
	-- 남측(R=S) 2개 층(2F·3F) 철제 배불뚝이 바스켓 발코니 난간(PAIRS2/35.jpg 좌측 실측)
	local ironBasketLook: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	for _, bv in { 4.15, 7.25 } do
		weldedRail(R, "SouthBasketRail", 0, bv, 0.22, 3.8, 0.88, 12, ironBasketLook)
		Dress.box(R, "SouthBasketBelly", 0, bv + 0.28, 0.26, 3.84, 0.06, 0.22, ironBasketLook)
		Dress.box(R, "SouthBasketBase", 0, bv + 0.03, 0.16, 3.84, 0.06, 0.22, ironBasketLook)
	end
	acUnit(R, -b.D * 0.36, 0.1, 0.02, { pad = true, hoseUp = 1.4 })
	acUnit(R, 0.0, 3.7, 0.07, { bracket = true, hoseUp = 0.85 })
	gasAndMeter(R, b.D * 0.44, 12.6, 0.06, true)
	downpipe(R, -b.D * 0.46, 0.08, TOP, 0.06, rgb(108, 110, 114))
	downpipe(L, b.D * 0.44, 0.08, TOP, 0.02, rgb(108, 110, 114))
	pottedPlant(F, -h + 0.65, 0.04, 0.38, 0.28, 0.28, 0.42, 0.48, rgb(164, 104, 78), LEAF_MID)

	sideWins({ L }, { 5.25, 8.4, 11.55 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.25, 8.4, 11.55 }, WHITE, GLASS_BLUE, { -0.24, 0.24 }, sillCol)
	cleanParapet(b, TOP, 0.44, upperStone, rgb(86, 82, 80))
	rooftopGear(b, TOP, -h + 1.6, upperStone, { hasTank = true, hasRail = true, stairW = 2.4 })
	Dress.sign(F, -3.46, 1.9, 0.05, 0.3, 0.3, rgb(28, 58, 104), {
		{ text = "27", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 14) 강남8길 45: 적주황 벽돌 3층 다가구(우측 모서리 필로티 차고 + 석재 부조 띠 + 둥근 현관 캐노피) ──
Gangnam8South["강남8길 45"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_E })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.2
	local brick: Dress.Look = { color = rgb(182, 102, 76), family = "brick_red" }
	local dado: Dress.Look = { color = rgb(138, 114, 94), family = "granite_panel" }
	local dadoCap: Dress.Look = { color = rgb(118, 96, 78), family = "granite_panel" }
	local terracotta: Dress.Look = { color = rgb(164, 68, 48), family = "painted_concrete" }
	local brownTrim = rgb(78, 56, 46)
	local sillCol = rgb(124, 96, 80)

	-- 1층: 좌~중앙(-h..+2.8) 실벽, 우측(+2.8..+h) 모서리 개방 차고(테라코타 천장 + 안쪽 우편함 6구)
	local garU, garW = (2.8 + h) * 0.5, h - 2.8
	Dress.mass(F, "Solid1F", -h, 2.8, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "GarageBack", 2.8, h, 0, 3.4, b.D - 2.2, b.D, brick)
	Dress.box(F, "GaragePad", garU, 0.04, -b.D * 0.5, garW - 0.08, 0.08, b.D - 0.1, {
		color = rgb(172, 172, 170),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "GarageCeiling", garU, 3.26, -b.D * 0.42, garW - 0.08, 0.14, b.D - 2.2, terracotta)
	Dress.box(F, "GarageLight", garU, 3.16, -2.0, 0.9, 0.05, 0.16, {
		color = rgb(255, 240, 210),
		material = NEON,
	})
	Dress.box(F, "CornerPier", h - 0.45, 1.7, -0.45, 0.9, 3.4, 0.9, brick, true)
	Dress.box(F, "CornerPierBase", h - 0.45, 0.24, -0.45, 0.94, 0.48, 0.94, dado)
	-- 차고 안쪽 상부 가로창 + 실버 우편함 6구(실측 Pcd8q)
	detailWin(F, garU, 2.52, 1.45, 0.46, brownTrim, GLASS_DARK, {
		w = -(b.D - 2.24),
		cols = 1,
		stain = false,
	})
	mailboxBank(F, garU, 1.55, -(b.D - 2.28), 6, SILVER, "우편함")

	-- 좌측 하부 거친 마름/난형 석재 부조 띠 + 상단 코핑 + 분할 홈(실측 ruASqV)
	Dress.box(F, "StoneDado", -4.1, 0.68, 0.08, 6.9, 1.24, 0.14, dado)
	Dress.box(F, "DadoCap", -4.1, 1.33, 0.1, 6.96, 0.09, 0.18, dadoCap)
	for du = -7.1, -1.1, 1.5 do
		Dress.box(F, "DadoSeam", du, 0.68, 0.16, 0.04, 1.22, 0.02, dadoCap)
	end

	-- 중앙 로비 출입문 + 둥근 원통형 갈색 금속 캐노피 + 벽부 우편함 + 회색 유틸리티 캐비닛(실측 vuyRwC)
	entryDoor(F, 1.25, 0.05, 1.52, 2.34, {
		frameCol = brownTrim,
		leafCol = GLASS_DARK,
		step = true,
		keypad = true,
		noticeText = "공지",
	})
	local hoodCyl = Dress.box(F, "RoundCanopy", 1.25, 2.66, 0.22, 2.08, 0.34, 0.34, {
		color = brownTrim,
		family = "metal_panel",
	})
	hoodCyl.Shape = Enum.PartType.Cylinder
	hoodCyl.CFrame = F.cf * CFrame.new(V(1.25, 2.66, 0.22) * SPM)
	Dress.box(F, "CanopyBack", 1.25, 2.66, 0.1, 2.12, 0.36, 0.16, {
		color = brownTrim,
		family = "metal_panel",
	})
	mailboxBank(F, 2.42, 1.46, 0.04, 3, rgb(64, 66, 70), "우편함")
	Dress.box(F, "UtilityCab", 2.52, 0.56, 0.22, 0.42, 0.96, 0.32, {
		color = rgb(138, 140, 144),
		family = "metal_panel",
	})
	noticeSheet(F, 2.52, 0.88, 0.39, 0.24, 0.14, WHITE, "계량기", INK)
	wallSconce(F, 0.22, 2.38, 0.04, brownTrim)
	cctvCam(F, 2.55, 2.95, 0.08)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	horizCourses(F, 3.55, TOP - 0.35, 1.5, rgb(146, 78, 58), 0.008, 0.02)

	-- 1~3층 정면 깊은 갈색 틀 사각 창호(실측 zoom4!) + 원형 환기구
	detailWin(F, -4.6, 2.18, 1.68, 1.18, brownTrim, GLASS_DARK, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		deepFrame = true,
	})
	detailWin(F, -1.6, 2.18, 1.18, 1.18, brownTrim, GLASS_DARK, {
		w = 0.04,
		cols = 1,
		sill = sillCol,
		deepFrame = true,
	})
	wallVent(F, -5.85, 2.72, 0.02, SILVER)
	for _, lv in { 5.2, 8.38 } do
		detailWin(F, -4.8, lv, 1.88, 1.38, brownTrim, GLASS_DARK, {
			w = 0.04,
			cols = 2,
			sill = sillCol,
			deepFrame = true,
		})
		detailWin(F, 0.2, lv, 1.78, 1.38, brownTrim, GLASS_DARK, {
			w = 0.04,
			cols = 2,
			sill = sillCol,
			deepFrame = true,
		})
		detailWin(F, 4.9, lv, 1.78, 1.38, brownTrim, GLASS_DARK, {
			w = 0.04,
			cols = 2,
			sill = sillCol,
			deepFrame = true,
		})
	end

	-- 설비·화분·측후면 창호·옥상
	gasAndMeter(R, b.D * 0.5 - 0.55, 9.6, 0.02, true)
	acUnit(L, -b.D * 0.24, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	acUnit(R, -b.D * 0.28, 3.65, 0.02, { bracket = true, hoseUp = 0.85 })
	downpipe(F, -h + 0.14, 0.08, TOP, 0.04, brownTrim)
	downpipe(R, -b.D * 0.44, 0.08, TOP, 0.02, brownTrim)
	pottedPlant(F, h - 0.22, 0.04, 0.42, 0.28, 0.26, 0.4, 0.46, rgb(74, 114, 96), LEAF_MID)

	sideWins({ R }, { 5.2, 8.38 }, brownTrim, GLASS_DARK, { -0.24, 0.24 }, sillCol)
	sideWins({ L }, { 5.2, 8.38 }, brownTrim, GLASS_DARK, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.38 }, brownTrim, GLASS_DARK, { -0.24, 0.24 }, sillCol)
	cleanParapet(b, TOP, 0.42, brick, brownTrim)
	rooftopGear(b, TOP, 1.25, brick, { hasTank = true, hasRail = true })
	Dress.plate(F, 2.34, "45")
end

-- ── 15) 강남8길 46: 연미색 수평 사이딩 2층 주택(어두운 박공지붕·청색 창틀·2층 반원형 발코니·방범창) ──
Gangnam8South["강남8길 46"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 6.75
	local siding: Dress.Look = { color = rgb(224, 222, 212), family = "painted_concrete" }
	local roofDark: Dress.Look = { color = rgb(54, 52, 50), material = SHINGLE }
	local blueTrim = rgb(62, 102, 148)
	local balconStone: Dress.Look = { color = rgb(194, 174, 160), family = "granite_panel" }
	local whiteTrim: Dress.Look = { color = WHITE, family = "painted_concrete" }
	local sillCol = rgb(172, 174, 178)

	Dress.mass(F, "Plinth", -h, h, 0, 0.36, 0, b.D, {
		color = rgb(156, 156, 154),
		family = "painted_concrete",
	})
	Dress.mass(F, "UpperBody", -h, h, 0.36, TOP, 0, b.D, siding)
	-- 실측(zoom2 vuyRwC): 특징적인 수평 사이딩 랩 줄눈(전면·측면)
	horizCourses(F, 0.72, TOP - 0.25, 0.42, rgb(186, 184, 174), 0.008, 0.016)
	horizCourses(R, 0.72, TOP - 0.25, 0.48, rgb(186, 184, 174), 0.008, 0.016)
	horizCourses(L, 0.72, TOP - 0.25, 0.48, rgb(186, 184, 174), 0.008, 0.016)

	-- 어두운 박공지붕(over=0.18m로 yard_079 동측 비침범) + 마룻대 + 흰 박공 처마·물받이 + 굴뚝
	Dress.pitched(F, b.W, b.D, TOP, 1.75, 0.18, roofDark)
	Dress.gable(F, "GableW", TOP, b.W, 1.75, 0.22, siding)
	Dress.gable(B, "GableE", TOP, b.W, 1.75, 0.22, siding)
	Dress.box(F, "RoofRidge", 0, TOP + 1.82, -b.D * 0.5, 0.18, 0.14, b.D + 0.36, {
		color = rgb(44, 46, 50),
		family = "metal_panel",
	})
	Dress.box(L, "EaveTrimN", 0, TOP - 0.04, 0.1, b.D + 0.34, 0.16, 0.16, whiteTrim)
	Dress.box(R, "EaveTrimS", 0, TOP - 0.04, 0.1, b.D + 0.34, 0.16, 0.16, whiteTrim)
	Dress.box(F, "GableVentW", 0, TOP + 0.86, 0.06, 0.75, 0.42, 0.08, {
		color = blueTrim,
		material = METAL,
	})
	Dress.box(F, "RoofVentPipe", 2.2, TOP + 1.35, -b.D * 0.45, 0.14, 0.95, 0.14, {
		color = SILVER,
		material = METAL,
	})
	Dress.box(F, "RoofVentCap", 2.2, TOP + 1.85, -b.D * 0.45, 0.24, 0.06, 0.24, {
		color = SILVER,
		material = METAL,
	})

	-- 좌측 2층 돌출 반원형풍 발코니 + 몰딩 받침 + 검은 철제 난간(실측 vuyRwC)
	Dress.box(F, "BalconyApron", -2.3, 3.65, 0.2, 2.34, 0.72, 0.38, balconStone, true)
	Dress.box(F, "BalconyLedgeTop", -2.3, 4.03, 0.22, 2.42, 0.08, 0.44, {
		color = rgb(168, 152, 138),
		family = "granite_panel",
	})
	Dress.box(F, "BalconyLedgeBot", -2.3, 3.26, 0.16, 2.2, 0.1, 0.3, {
		color = rgb(168, 152, 138),
		family = "granite_panel",
	})
	weldedRail(F, "GuardRail2F", -2.3, 4.06, 0.36, 2.36, 0.92, 12, {
		color = INK,
		material = METAL,
	})

	-- 특유의 청색 테두리 창호(정면·측면, 2층 발코니창 흰 방범창 포함!)
	detailWin(
		F,
		-2.55,
		1.85,
		1.65,
		1.35,
		blueTrim,
		GLASS_DARK,
		{ w = 0.04, cols = 2, sill = sillCol }
	)
	detailWin(
		F,
		-0.35,
		1.85,
		0.95,
		1.18,
		blueTrim,
		GLASS_DARK,
		{ w = 0.04, cols = 1, sill = sillCol }
	)
	detailWin(
		F,
		2.95,
		1.85,
		1.75,
		1.32,
		blueTrim,
		GLASS_DARK,
		{ w = 0.04, cols = 2, sill = sillCol }
	)
	detailWin(F, -2.3, 5.05, 1.56, 1.36, blueTrim, GLASS_DARK, {
		w = 0.04,
		cols = 2,
		sill = sillCol,
		bars = WHITE,
	})
	detailWin(
		F,
		2.95,
		5.05,
		1.85,
		1.36,
		blueTrim,
		GLASS_DARK,
		{ w = 0.04, cols = 2, sill = sillCol }
	)

	-- 북측 현관 출입구 + 정면 검은 클래식 벽부등 + 우체통(제3자 보안 로고 제외) + 실외기 + 남측 마당 식생(placeShrub)
	entryDoor(L, b.D * 0.5 - 2.1, 0.04, 1.18, 2.18, {
		frameCol = blueTrim,
		leafCol = rgb(78, 86, 94),
		step = true,
		keypad = true,
	})
	awningWithRibs(L, b.D * 0.5 - 2.1, 2.66, 1.85, 0.58, 0.18, rgb(186, 154, 134), rgb(64, 66, 70))
	wallSconce(F, 1.45, 2.58, 0.04, INK)
	mailboxBank(F, 1.85, 1.42, 0.04, 1, rgb(184, 48, 42), "POST")
	noticeSheet(F, 1.45, 1.42, 0.04, 0.24, 0.18, WHITE, "46", blueTrim)
	acUnit(F, -0.45, 0.06, 0.06, { pad = true, hoseUp = 1.2 })
	gasAndMeter(R, -b.D * 0.28, 6.2, 0.02, true)
	downpipe(F, -h + 0.14, 0.08, TOP, 0.04, rgb(186, 186, 182))
	downpipe(R, b.D * 0.5 - 0.16, 0.08, TOP, 0.02, rgb(186, 186, 182))
	wallVent(F, 0.65, 3.65, 0.02)
	-- 실측(zoom2 COQRGu): 남측/전면 마당 화분·작은 관목(placeShrub, 돌출 <= 0.58m)
	pottedPlant(F, -4.45, 0.0, 0.42, 0.32, 0.28, 0.48, 0.54, rgb(156, 102, 74), LEAF_MID)
	placePlant(
		R,
		"SouthYardShrub1",
		b.D * 0.5 - 2.6,
		0.0,
		0.48,
		1.1,
		1.45,
		0.85,
		LEAF_DARK,
		"boxwood"
	)
	placePlant(
		R,
		"SouthYardShrub2",
		b.D * 0.5 - 4.2,
		0.0,
		0.42,
		0.9,
		0.85,
		0.72,
		LEAF_MID,
		"boxwood"
	)

	sideWins({ L }, { 2.0, 5.05 }, blueTrim, GLASS_DARK, { -0.28, 0.22 }, sillCol)
	sideWins({ R }, { 2.0, 5.05 }, blueTrim, GLASS_DARK, { -0.28, 0.24 }, sillCol)
	sideWins({ B }, { 2.0, 5.05 }, blueTrim, GLASS_DARK, { -0.24, 0.24 }, sillCol)
	Dress.plate(F, 1.45, "46")
end

-- ── 16) 강남8길 35: 적벽돌 + 청기와(코발트 블루) 2층 단독주택(흰 곡면 발코니 띠·남측 쌍아치 대문) ──
Gangnam8South["강남8길 35"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 6.85
	local brick: Dress.Look = { color = rgb(176, 124, 100), family = "brick_red" }
	local whiteSlab: Dress.Look = { color = WHITE, family = "dryvit" }
	local blueTile: Dress.Look = { color = rgb(32, 68, 168), material = CLAY_TILE }
	local steelLook: Dress.Look = { color = rgb(188, 194, 200), material = METAL }
	local ironDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local gateBronze: Dress.Look = { color = rgb(94, 68, 52), material = METAL }
	local plinth: Dress.Look = { color = rgb(216, 216, 214), family = "painted_concrete" }
	local sillCol = rgb(186, 184, 178)

	-- 1층 본체 + 2층 약간 후퇴한 적갈 벽돌 본체(발코니 띠 표현) + 줄눈
	Dress.mass(F, "GroundCore", -h, h, 0, 3.4, 0, b.D, brick)
	Dress.mass(F, "Upper2F", -h + 0.28, h - 0.28, 3.4, TOP, 0.35, b.D, brick)
	horizCourses(F, 0.85, 3.1, 0.56, rgb(122, 68, 54), 0.008, 0.014)
	horizCourses(R, 0.85, 3.1, 0.56, rgb(122, 68, 54), 0.008, 0.014)

	-- 흰 콘크리트 계단식 몰딩 발코니 처마 띠(서측 정면 + 남측 감싸기) + 철제 장식 바스켓 난간(PAIRS2 실측)
	Dress.box(F, "BalconyBandW", 0, 3.44, 0.16, b.W + 0.26, 0.44, 0.38, whiteSlab, true)
	Dress.box(F, "BalconyMoldW", 0, 3.18, 0.11, b.W + 0.16, 0.12, 0.28, whiteSlab)
	Dress.box(R, "BalconyBandS", -1.4, 3.44, 0.16, b.D - 2.6, 0.44, 0.34, whiteSlab, true)
	Dress.box(R, "BalconyMoldS", -1.4, 3.18, 0.11, b.D - 2.7, 0.12, 0.24, whiteSlab)
	weldedRail(F, "RailW", 0, 3.68, 0.3, b.W - 0.4, 0.9, 18, ironDark)
	Dress.box(F, "RailWTop", 0, 4.58, 0.3, b.W - 0.36, 0.06, 0.08, steelLook)
	Dress.box(F, "RailWBelly", 0, 3.96, 0.36, b.W - 0.4, 0.06, 0.16, ironDark)
	-- 2층 발코니 중앙·양측 철제 바스켓 화분걸이 + 장식 스크롤(2단 바스켓 느낌)
	for _, bu in { -3.4, 0.0, 3.4 } do
		Dress.box(F, "IronBasket2F", bu, 4.02, 0.42, 1.55, 0.36, 0.14, ironDark)
		Dress.box(F, "IronBasketTop", bu, 4.22, 0.44, 1.62, 0.05, 0.18, steelLook)
	end
	weldedRail(R, "RailS", -2.2, 3.68, 0.3, b.D * 0.55, 0.9, 12, ironDark)
	Dress.box(R, "RailSTop", -2.2, 4.58, 0.3, b.D * 0.55 + 0.04, 0.06, 0.08, steelLook)

	-- 서측 단차 적벽돌 정원 담장(PAIRS2 · dJSLW:50 실측: 좌측 2.05m·중앙 1.52m·우측 청동 장식 보행 대문 + 좌측 외부 계단 끝단!)
	Dress.box(
		F,
		"WestYardBaseL",
		(-h + 0.1 + 1.05) * 0.5,
		0.18,
		0.55,
		h + 0.95,
		0.36,
		0.24,
		plinth,
		true
	)
	Dress.box(
		F,
		"WestYardBaseR",
		(2.7 + h - 0.1) * 0.5,
		0.18,
		0.55,
		h - 2.8,
		0.36,
		0.24,
		plinth,
		true
	)
	Dress.box(
		F,
		"WestYardWallHi",
		(-h + 0.1 - 1.4) * 0.5,
		1.2,
		0.55,
		h - 1.5,
		1.68,
		0.22,
		brick,
		true
	)
	Dress.box(F, "WestYardWallMid", -0.1, 0.94, 0.55, 2.6, 1.16, 0.22, brick, true)
	Dress.box(F, "WestGatePierL", 1.22, 0.94, 0.55, 0.38, 1.88, 0.3, brick, true)
	Dress.box(F, "WestGatePierR", 2.52, 0.94, 0.55, 0.38, 1.88, 0.3, brick, true)
	Dress.box(F, "WestGateFrame", 1.87, 0.88, 0.56, 0.96, 1.62, 0.06, gateBronze)
	weldedRail(F, "WestGateBars", 1.87, 0.12, 0.6, 0.88, 1.5, 5, {
		color = rgb(146, 118, 86),
		material = METAL,
	})
	Dress.box(
		F,
		"WestYardWallR",
		(2.7 + h - 0.1) * 0.5,
		1.06,
		0.55,
		h - 2.8,
		1.4,
		0.22,
		brick,
		true
	)
	local extStair =
		Dress.box(F, "WestExtStair", -h + 0.36, 2.35, -0.32, 0.32, 1.65, 0.55, whiteSlab)
	extStair.CFrame = F.cf
		* CFrame.new(V(-h + 0.36, 2.35, -0.32) * SPM)
		* CFrame.Angles(-0.55, 0, 0)

	-- 남측(R=S, 실측 QlVpRz): 우측 돌출 2층 흰 곡면 관머리 + 하부 적벽돌 쌍아치 대문 + 우체통 + 35 번호판
	Dress.box(R, "PedimentBand", 3.6, TOP + 0.18, 0.16, 4.2, 0.44, 0.3, whiteSlab)
	Dress.box(R, "PedimentMold", 3.6, TOP - 0.08, 0.12, 4.05, 0.14, 0.22, whiteSlab)
	Dress.box(R, "PedimentMidBand", 3.6, 3.85, 0.16, 4.2, 0.34, 0.28, whiteSlab)
	-- 쌍아치 대문 벽체(기단 + 좌/중/우 벽돌 기둥 + 아치 헤더 + 좌측 소문/우측 쌍여닫이 철제 대문)
	Dress.box(R, "GateBase", 0.5, 0.22, 0.18, 7.8, 0.44, 0.3, plinth, true)
	Dress.box(R, "GatePierL", -3.0, 1.4, 0.18, 1.1, 2.6, 0.3, brick, true)
	Dress.box(R, "GatePierM", -0.55, 1.4, 0.18, 0.72, 2.6, 0.3, brick, true)
	Dress.box(R, "GatePierR", 3.85, 1.4, 0.18, 0.92, 2.6, 0.3, brick, true)
	Dress.box(R, "GateArchHeader", 0.5, 2.56, 0.18, 7.8, 0.48, 0.32, brick, true)
	Dress.box(R, "GateWallCap", 0.5, 2.84, 0.18, 7.9, 0.09, 0.38, whiteSlab)
	-- 좌측 보행자 철제 대문 + 우측 차량용 쌍여닫이 철제 장식 대문(weldedRail 활용!)
	Dress.box(R, "GateSideFrame", -1.68, 1.18, 0.22, 1.32, 2.02, 0.06, gateBronze)
	weldedRail(R, "GateSideBars", -1.68, 0.24, 0.27, 1.22, 1.88, 6, {
		color = rgb(146, 118, 86),
		material = METAL,
	})
	Dress.box(R, "GateMainFrame", 1.65, 1.18, 0.22, 3.35, 2.02, 0.06, gateBronze)
	weldedRail(R, "GateMainBars", 1.65, 0.24, 0.27, 3.22, 1.88, 12, {
		color = rgb(146, 118, 86),
		material = METAL,
	})
	Dress.box(R, "GateCrest", 1.65, 2.24, 0.26, 3.1, 0.16, 0.05, {
		color = rgb(206, 178, 108),
		material = METAL,
	})
	mailboxBank(R, -3.1, 1.45, 0.34, 1, SILVER, "POST")
	noticeSheet(R, -0.55, 1.45, 0.34, 0.16, 0.22, rgb(44, 46, 50), "BELL", WHITE)
	wallSconce(R, -0.55, 2.38, 0.34, INK)
	Dress.sign(R, -3.1, 1.9, 0.36, 0.32, 0.3, rgb(28, 58, 104), {
		{ text = "35", color = WHITE, sy = 0.72 },
	}, { lit = false })

	-- 청기와(코발트 블루) 경사지붕 + 흰 처마 + 거리에서 뚜렷이 보이는 청기와 처마 끝단(PAIRS2 실측)
	local roofFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -0.35) * SPM),
		width = b.W - 0.56,
		parent = F.parent,
	}
	Dress.box(F, "WhiteEaveW", 0, TOP - 0.06, -0.18, b.W - 0.06, 0.24, 0.32, whiteSlab)
	local blueEave =
		Dress.box(F, "BlueRoofEdgeW", 0, TOP + 0.22, -0.1, b.W + 0.18, 0.26, 0.58, blueTile)
	blueEave.CFrame = F.cf * CFrame.new(V(0, TOP + 0.22, -0.1) * SPM) * CFrame.Angles(0.32, 0, 0)
	Dress.box(R, "WhiteEaveS", -0.2, TOP - 0.06, -0.06, b.D - 0.4, 0.22, 0.3, whiteSlab)
	local blueEaveS =
		Dress.box(R, "BlueRoofEdgeS", -0.2, TOP + 0.22, 0.02, b.D - 0.2, 0.24, 0.52, blueTile)
	blueEaveS.CFrame = R.cf
		* CFrame.new(V(-0.2, TOP + 0.22, 0.02) * SPM)
		* CFrame.Angles(0.32, 0, 0)
	Dress.pitched(roofFace, b.W - 0.56, b.D - 0.35, TOP + 0.12, 1.65, 0.28, blueTile)
	Dress.gable(roofFace, "GableW", TOP + 0.12, b.W - 0.56, 1.65, 0.2, brick)
	Dress.gable(B, "GableE", TOP + 0.12, b.W - 0.56, 1.65, 0.2, brick)
	Dress.box(
		F,
		"BlueRidge",
		0,
		TOP + 1.82,
		-(0.35 + (b.D - 0.35) * 0.5),
		0.24,
		0.18,
		b.D + 0.12,
		blueTile
	)
	Dress.box(F, "RoofChimney", -2.2, TOP + 1.25, -b.D * 0.55, 0.36, 0.95, 0.36, brick)
	Dress.box(F, "ChimneyCap", -2.2, TOP + 1.76, -b.D * 0.55, 0.44, 0.08, 0.44, whiteSlab)

	-- 창호·설비·화분(placeShrub)
	detailWin(F, -2.5, 1.9, 2.3, 1.32, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, 3.1, 1.9, 1.85, 1.28, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, -2.2, 5.15, 2.25, 1.48, INK, GLASS_DARK, { w = -0.3, cols = 2, sill = sillCol })
	detailWin(F, 2.4, 5.15, 2.25, 1.48, INK, GLASS_DARK, { w = -0.3, cols = 2, sill = sillCol })
	detailWin(R, 3.6, 5.15, 2.4, 1.48, INK, GLASS_DARK, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(R, -1.65, 5.15, 2.2, 1.45, INK, GLASS_DARK, { w = -0.26, cols = 2, sill = sillCol })
	acUnit(L, -b.D * 0.25, 0.08, 0.02, { pad = true, hoseUp = 1.3 })
	gasAndMeter(L, b.D * 0.32, 6.2, 0.02, true)
	downpipe(F, -h + 0.16, 0.08, 3.4, 0.06, SILVER)
	downpipe(R, -b.D * 0.44, 0.08, 3.4, 0.06, SILVER)
	wallVent(F, 0.1, 2.75, 0.02)
	pottedPlant(F, -4.6, 0.0, 0.32, 0.32, 0.3, 0.48, 0.56, rgb(156, 102, 74), LEAF_DARK)
	pottedPlant(R, -4.2, 0.0, 0.36, 0.34, 0.32, 0.52, 0.64, rgb(146, 98, 72), LEAF_MID)

	sideWins({ L }, { 1.95, 5.15 }, INK, GLASS_DARK, { -0.26, 0.24 }, sillCol)
	sideWins({ B }, { 1.95, 5.15 }, INK, GLASS_DARK, { -0.24, 0.24 }, sillCol)
end

-- ── 17) 강남8길 41: 적주황 벽돌 3층 다가구(1층 남측 개방 주차 베이·2층 가로 가스관/실외기 + 동측 '9' 계단탑) ──
Gangnam8South["강남8길 41"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_S })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.2
	local brick: Dress.Look = { color = rgb(180, 94, 68), family = "brick_red" }
	local stoneTower: Dress.Look = { color = rgb(176, 164, 152), family = "granite_panel" }
	local granitePlinth: Dress.Look = { color = rgb(168, 166, 162), family = "granite_panel" }
	local tanStone = rgb(166, 146, 128)
	local darkMetal: Dress.Look = { color = rgb(58, 56, 58), family = "metal_panel" }

	-- 1층 남측 개방 주차 베이(적갈색 콘크리트 바닥 + 흰 주차선 + 화강석 기단 벽돌 기둥 + 안쪽 회색 벽)
	Dress.box(F, "ParkSlab", 0, 0.04, -2.6, b.W - 0.1, 0.08, 5.0, {
		color = rgb(146, 74, 70),
		family = "painted_concrete",
	}, true)
	for _, lu in { -h + 1.5, 0.0, h - 1.5 } do
		local st = Dress.box(F, "ParkLine", lu, 0.088, -1.75, 0.1, 0.012, 3.1, { color = WHITE })
		st.CastShadow = false
	end
	Dress.mass(F, "GroundBack", -h, h, 0, 3.4, 3.2, b.D, brick)
	Dress.box(F, "PierL", -h + 0.65, 1.7, -0.45, 1.3, 3.4, 0.9, brick, true)
	Dress.box(F, "PierR", h - 0.65, 1.7, -0.45, 1.3, 3.4, 0.9, brick, true)
	-- 실측(0jAzil): 기둥 하부 밝은 화강석 기단(0.65m)!
	Dress.box(F, "PierBaseL", -h + 0.65, 0.34, -0.45, 1.36, 0.68, 0.96, granitePlinth)
	Dress.box(F, "PierBaseR", h - 0.65, 0.34, -0.45, 1.36, 0.68, 0.96, granitePlinth)
	Dress.box(F, "GarageLintel", 0, 2.78, 0.06, b.W - 2.3, 0.18, 0.26, darkMetal)
	Dress.box(F, "GarageLight", 0, 3.26, -1.6, 1.1, 0.05, 0.16, {
		color = rgb(246, 248, 252),
		material = NEON,
	})
	Dress.box(F, "BackWall1F", 0, 1.7, -3.15, b.W - 2.4, 3.3, 0.12, {
		color = rgb(156, 152, 148),
		family = "painted_concrete",
	})
	detailWin(F, -2.0, 2.1, 1.65, 0.74, INK, GLASS_DARK, { w = -3.05, cols = 2, stain = false })
	detailWin(F, 2.0, 2.1, 1.65, 0.74, INK, GLASS_DARK, { w = -3.05, cols = 2, stain = false })

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	horizCourses(F, 3.6, TOP - 0.35, 1.5, rgb(144, 74, 52), 0.008, 0.02)

	-- 실측(0jAzil): 2층 정면 벽면을 가로지르는 노란 가스관 + 벽걸이 백색 AC 실외기(브래킷+호스, 상표 제외)
	Dress.box(F, "SouthGasHoriz", 0, 4.18, 0.05, b.W - 0.4, 0.05, 0.05, {
		color = GAS_YELLOW,
		material = METAL,
	})
	acUnit(F, -1.4, 4.38, 0.03, { bracket = true, hoseUp = 0.72 })
	for _, lv in { 5.25, 8.38 } do
		detailWin(F, -2.7, lv, 2.0, 1.42, INK, GLASS_BLUE, { w = 0.04, cols = 2, sill = tanStone })
		detailWin(F, 2.7, lv, 2.0, 1.42, INK, GLASS_BLUE, { w = 0.04, cols = 2, sill = tanStone })
	end

	-- 동측(R=E, 실측 CT1byL): 베이지 석재 돌출 계단탑 + '9' 조각 마크 + 북측 청색 유리 + 현관 캐노피 + 우편함 + 41 번호판
	Dress.box(R, "EastTower", 0.2, 5.1, 0.14, 3.65, 10.2, 0.28, stoneTower, true)
	curtainBay(R, 2.48, 6.65, 0.1, 1.12, 6.85, 1, 5, INK, GLASS_BLUE, 0.36)
	Dress.box(R, "EastCanopy", 0.35, 2.64, 0.34, 3.95, 0.26, 0.4, darkMetal)
	entryDoor(R, 0.95, 0.26, 1.38, 2.32, {
		frameCol = INK,
		leafCol = GLASS_DARK,
		step = true,
		keypad = true,
		noticeText = "공지",
	})
	Dress.sign(R, 0.2, 8.75, 0.3, 1.55, 1.7, nil, {
		{ text = "9", color = rgb(72, 74, 78), sx = 0.74, sy = 0.8, thick = 0.03 },
	}, { lit = false })
	mailboxBank(R, -0.58, 1.44, 0.28, 5, rgb(62, 64, 68), "우편함")
	wallSconce(R, -0.35, 2.36, 0.28, INK)
	cctvCam(R, 1.95, 2.95, 0.28)
	acUnit(R, -2.55, 2.05, 0.02, { bracket = true, hoseUp = 0.8 })
	gasAndMeter(L, -b.D * 0.35, 9.6, 0.02, true)
	downpipe(R, -b.D * 0.5 + 0.28, 0.08, TOP, 0.06, rgb(104, 108, 112))
	downpipe(L, b.D * 0.5 - 0.24, 0.08, TOP, 0.02, rgb(104, 108, 112))
	wallVent(F, 0.0, 6.65, 0.02)
	Dress.plate(R, 0.05, "41")

	sideWins({ L }, { 5.25, 8.38 }, INK, GLASS_BLUE, { -0.24, 0.24 }, tanStone)
	sideWins({ B }, { 5.25, 8.38 }, INK, GLASS_BLUE, { -0.24, 0.24 }, tanStone)
	cleanParapet(b, TOP, 0.44, brick, rgb(84, 62, 54))
	rooftopGear(b, TOP, h - 1.8, stoneTower, { hasTank = true, hasRail = true, stairW = 2.4 })
end

-- ── 18) 강남8길 42-1: 인향 (3층 noSign 부분 필로티, 연베이지 변색벽돌 + 좌측 돌출 청색 유리 계단탑) ──
Gangnam8South["강남8길 42-1"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.2
	local brick: Dress.Look = { color = rgb(168, 142, 108), family = "brick_beige" }
	local stairStone: Dress.Look = { color = rgb(112, 108, 106), family = "slate_stone" }
	local winBandBrown: Dress.Look = { color = rgb(112, 84, 68), family = "granite_panel" }
	local soffitGray: Dress.Look = { color = rgb(78, 76, 74), family = "metal_panel" }
	local sillCol = rgb(138, 126, 114)

	-- 1층 부분 필로티(PAIRS2 · CT1byL:81 실측): 좌측(-h..-3.55) 현관 로비, 중앙(-3.55..+1.25) 개방 주차, 우측(+1.25..+h) 실벽 방+방범창!
	Dress.box(F, "ParkPad", -1.15, 0.04, -b.D * 0.5, 4.9, 0.08, b.D - 0.1, {
		color = rgb(152, 82, 66),
		family = "paving_block",
	}, true)
	Dress.box(F, "FrontDriveApron", (-3.55 + h) * 0.5, 0.025, 0.38, h + 3.55, 0.05, 0.76, {
		color = rgb(156, 84, 68),
		family = "paving_block",
	})
	Dress.box(F, "LeftWalkApron", (-h - 3.55) * 0.5, 0.025, 0.38, h - 3.55, 0.05, 0.76, {
		color = rgb(172, 170, 166),
		family = "painted_concrete",
	})
	Dress.mass(F, "LobbyCore", -h, -3.55, 0, 3.4, 0, b.D, stairStone)
	Dress.mass(F, "PilotiBack", -3.55, 1.25, 0, 3.4, b.D - 2.6, b.D, brick)
	Dress.mass(F, "RightRoom1F", 1.25, h, 0, 3.4, 0, b.D, brick)
	detailWin(F, (1.25 + h) * 0.5, 1.85, 1.75, 1.15, WHITE, GLASS_DARK, {
		w = 0.04,
		cols = 2,
		bars = INK,
		sill = sillCol,
	})
	Dress.box(F, "PilotiCeiling", -1.15, 3.35, -(b.D - 2.6) * 0.5, 4.82, 0.1, b.D - 2.64, {
		color = rgb(46, 48, 52),
		family = "painted_concrete",
	})
	Dress.box(F, "PilotiLight", -1.15, 3.26, -2.1, 1.1, 0.05, 0.16, {
		color = rgb(236, 240, 244),
		material = NEON,
	})
	detailWin(
		F,
		-1.15,
		2.25,
		1.85,
		0.72,
		WHITE,
		GLASS_DARK,
		{ w = -(b.D - 2.64), cols = 2, stain = false }
	)
	Dress.box(F, "Fascia1F", 0, 3.35, 0.13, b.W + 0.16, 0.36, 0.26, soffitGray, true)

	-- 좌측 현관문 + '인향' 명패 + 우편함 + 어두운 돌출 유리 계단탑(PAIRS2 실측)
	entryDoor(F, -4.9, 0.06, 1.88, 2.26, {
		frameCol = rgb(42, 48, 56),
		leafCol = rgb(36, 52, 64),
		step = true,
		keypad = true,
	})
	Dress.box(F, "PlaqueBack", -4.9, 2.75, 0.1, 1.44, 0.78, 0.08, {
		color = rgb(52, 46, 42),
		material = METAL,
	})
	Dress.sign(F, -4.9, 2.75, 0.15, 1.35, 0.72, rgb(32, 22, 20), {
		{ text = "인향", color = rgb(236, 226, 206), sx = 0.8, sy = 0.78, thick = 0.02 },
	}, { lit = false })
	mailboxBank(F, -3.72, 1.44, 0.06, 4, rgb(86, 88, 92), "우편함")
	wallSconce(F, -h + 0.35, 2.38, 0.06, INK)
	cctvCam(F, -3.55, 3.12, 0.12)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	horizCourses(F, 3.7, TOP - 0.35, 1.5, rgb(138, 114, 86), 0.008, 0.018)
	Dress.box(F, "StairTowerFrame", -4.9, 7.1, 0.06, 2.74, 7.45, 0.12, stairStone)
	Dress.box(F, "StairTowerCap", -4.9, TOP + 0.72, 0.08, 2.86, 0.16, 0.24, soffitGray)
	curtainBay(F, -4.9, 7.1, 0.14, 2.18, 6.75, 2, 5, rgb(38, 44, 52), rgb(40, 62, 78), 0.34)

	-- 2층 정면 연속 갈색 창틀 외곽 테두리 띠(0jAzil:109 실측: 2층에만 갈색 테두리, 3층은 무테두리 흰 창틀!)
	local bv = 5.2
	Dress.box(F, "BrownBandTop", 1.05, bv + 0.88, 0.09, 7.65, 0.18, 0.16, winBandBrown)
	Dress.box(F, "BrownBandBot", 1.05, bv - 0.88, 0.09, 7.65, 0.18, 0.16, winBandBrown)
	Dress.box(F, "BrownBandL", -2.72, bv, 0.09, 0.18, 1.94, 0.16, winBandBrown)
	Dress.box(F, "BrownBandR", 4.82, bv, 0.09, 0.18, 1.94, 0.16, winBandBrown)
	-- 2~3층 정면 흰 창틀(2층 중앙 소형 창 포함, BrownBandBot이 2층 하부 창대 역할!)
	detailWin(F, -1.55, 5.2, 2.12, 1.42, WHITE, GLASS_DARK, { w = 0.04, cols = 2 })
	detailWin(F, 0.85, 5.2, 0.92, 0.88, WHITE, GLASS_DARK, { w = 0.04, cols = 1 })
	detailWin(F, 3.65, 5.2, 2.12, 1.42, WHITE, GLASS_DARK, { w = 0.04, cols = 2 })
	detailWin(F, -1.2, 8.38, 2.42, 1.46, WHITE, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })
	detailWin(F, 2.85, 8.38, 2.42, 1.46, WHITE, GLASS_BLUE, { w = 0.04, cols = 2, sill = sillCol })

	-- 설비·화분·측후면 창호·옥상
	acUnit(R, b.D * 0.5 - 1.25, 3.65, 0.02, { bracket = true, hoseUp = 0.85 })
	acUnit(L, -b.D * 0.25, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	gasAndMeter(R, -b.D * 0.32, 9.6, 0.02, true)
	downpipe(F, h - 0.14, 0.08, TOP, 0.04, rgb(108, 106, 102))
	downpipe(L, -b.D * 0.44, 0.08, TOP, 0.02, rgb(108, 106, 102))
	wallVent(F, 2.25, 4.15, 0.02)
	pottedPlant(F, -h + 0.48, 0.02, 0.38, 0.28, 0.28, 0.42, 0.46, rgb(164, 104, 78), LEAF_MID)

	sideWins({ L, R }, { 5.2, 8.38 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.38 }, WHITE, GLASS_BLUE, { -0.24, 0.24 }, sillCol)
	cleanParapet(b, TOP, 0.42, brick, rgb(92, 88, 84))
	rooftopGear(b, TOP, -4.9, stairStone, { hasTank = true, hasRail = true, stairW = 2.6 })
	Dress.sign(F, -3.72, 2.05, 0.05, 0.34, 0.3, rgb(28, 58, 104), {
		{ text = "42-1", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 19) 강남8길 42: 모네 A (4층 noSign 부분 필로티, 베이지갈색 벽돌 박공형 파라펫 + 흑석 계단탑 + 붉은 루버) ──
Gangnam8South["강남8길 42"] = function(model: Model)
	local b = openModel(model, { facing = DIR_W })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 13.4
	local brick: Dress.Look = { color = rgb(162, 134, 104), family = "brick_beige" }
	local slate: Dress.Look = { color = rgb(60, 64, 70), family = "slate_stone" }
	local redLouver: Dress.Look = { color = rgb(182, 38, 34), family = "metal_panel" }
	local deckLook: Dress.Look = { color = rgb(74, 54, 42), family = "wood_slat" }
	local sillCol = rgb(138, 126, 114)

	-- 1층 부분 필로티(PAIRS2 · 0jAzil:109 실측): 좌측(-h..-2.8) 흑석 로비, 중앙·우측 3.1m 깊이 매입 차고 니치 + 두꺼운 좌·우 벽돌 기둥!
	Dress.mass(F, "LobbyCore", -h, -2.8, 0, 3.4, 0, b.D, slate)
	local garU = (-1.75 + h - 1.1) * 0.5
	local garW = h + 0.65
	Dress.box(F, "ParkPad", garU, 0.04, -1.6, garW, 0.08, 3.2, {
		color = rgb(146, 144, 140),
		family = "painted_concrete",
	}, true)
	Dress.mass(F, "PilotiBack", -2.8, h, 0, 3.4, 3.1, b.D, brick)
	Dress.mass(F, "GaragePierL", -2.8, -1.75, 0, 3.4, 0, 3.1, brick)
	Dress.box(F, "PilotiPierR", h - 0.55, 1.7, -0.55, 1.1, 3.4, 1.1, brick, true)
	Dress.box(F, "PilotiCeiling", garU, 3.35, -1.55, garW, 0.1, 3.1, {
		color = rgb(44, 46, 50),
		family = "painted_concrete",
	})
	Dress.box(F, "GarageBeam", garU, 3.05, 0.08, garW, 0.26, 0.26, {
		color = rgb(44, 46, 50),
		family = "metal_panel",
	})
	Dress.box(F, "GarageLight", 1.9, 3.26, -1.5, 1.1, 0.05, 0.16, {
		color = rgb(236, 240, 244),
		material = NEON,
	})
	detailWin(F, -0.35, 2.05, 1.55, 0.95, INK, GLASS_DARK, { w = -3.06, cols = 2, stain = false })
	detailWin(F, 2.15, 2.05, 1.35, 0.95, INK, GLASS_DARK, { w = -3.06, cols = 2, stain = false })
	Dress.box(F, "GarageBackDoor", 4.15, 1.15, -3.04, 0.95, 2.2, 0.08, {
		color = rgb(40, 42, 46),
		material = METAL,
	})

	-- 좌측 '모네 A' 은색 입체문자 캐노피 + 현관문 + 목재 데크 계단(실측 CT1byL!) + 우편함
	Dress.box(F, "LobbyDeck", -4.7, 0.1, 0.4, 3.5, 0.2, 0.76, deckLook, true)
	entryDoor(F, -4.7, 0.06, 2.15, 2.3, {
		frameCol = rgb(44, 48, 52),
		leafCol = GLASS_DARK,
		transom = true,
		keypad = true,
	})
	Dress.box(F, "CanopyFrame", -4.7, 2.68, 0.18, 3.65, 0.58, 0.34, {
		color = rgb(48, 50, 56),
		family = "metal_panel",
	})
	Dress.sign(F, -4.7, 2.68, 0.36, 3.45, 0.48, rgb(56, 58, 64), {
		{ text = "모네 A", color = rgb(232, 236, 240), sx = 0.66, sy = 0.76, thick = 0.02 },
	}, { lit = false })
	mailboxBank(F, -3.22, 1.44, 0.06, 5, rgb(64, 68, 72), "우편함")
	wallSconce(F, -6.22, 2.32, 0.06, INK)
	cctvCam(F, -2.95, 3.02, 0.1)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	horizCourses(F, 3.8, TOP - 0.35, 1.6, rgb(142, 122, 98), 0.008, 0.018)
	Dress.box(F, "StairTower", -4.7, 8.4, 0.06, 3.85, 10.0, 0.14, slate)
	for _, stV in { 4.8, 6.8, 8.8, 10.8, 12.6 } do
		Dress.box(F, "StairBand", -4.7, stV, 0.14, 3.82, 0.03, 0.02, { color = rgb(54, 58, 64) })
	end
	curtainBay(F, -4.7, 8.4, 0.16, 2.42, 9.2, 2, 6, INK, rgb(58, 86, 98), 0.36)

	-- 실측(zoom3 0jAzil): 우측 벽돌 윙 옥상 완만한 박공 페디먼트 파라펫(-2.8..+h 정확 정렬!)
	local wingW = h + 2.8
	local wingU = (-2.8 + h) * 0.5
	local halfWing = wingW * 0.5
	local wingFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(wingU, 0, 0) * SPM),
		width = wingW,
		parent = F.parent,
	}
	Dress.gable(wingFace, "WingGableF", TOP + 0.4, wingW, 1.12, 0.24, brick)
	for _, s in { -1, 1 } do
		local ang = math.atan2(1.12, halfWing)
		local len = math.sqrt(halfWing * halfWing + 1.12 * 1.12)
		local cap = Dress.box(
			F,
			"GableCapF",
			wingU + s * halfWing * 0.5,
			TOP + 1.0,
			-0.1,
			len + 0.12,
			0.14,
			0.32,
			{
				color = rgb(62, 60, 58),
				family = "metal_panel",
			}
		)
		cap.CFrame = F.cf
			* CFrame.new(V(wingU + s * halfWing * 0.5, TOP + 1.0, -0.1) * SPM)
			* CFrame.Angles(0, 0, -s * ang)
	end

	-- 2~3층 정면 실측 1열 창호(좌) + 우측 2~3층 선명한 붉은 수직 루버 박스(0jAzil:109 실측: 4층 정면 창·전면 AC 없음!)
	for _, lv in { 5.2, 8.4 } do
		detailWin(
			F,
			-0.25,
			lv,
			1.92,
			1.42,
			WHITE,
			GLASS_BLUE,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
	end
	Dress.box(F, "RedLouverBack", 3.85, 7.85, 0.05, 1.96, 5.45, 0.1, {
		color = rgb(118, 28, 26),
		family = "metal_panel",
	})
	weldedLouvers(F, "RedLouverBox", 3.85, 7.85, 0.16, 1.94, 5.45, 0.24, 16, redLouver)

	acUnit(R, -b.D * 0.25, 3.72, 0.02, { bracket = true, hoseUp = 0.85 })
	gasAndMeter(R, b.D * 0.4, 12.6, 0.02, true)
	downpipe(F, -2.72, 0.08, TOP, 0.06, rgb(76, 78, 82))
	downpipe(R, -b.D * 0.45, 0.08, TOP, 0.02, rgb(76, 78, 82))
	wallVent(F, 1.15, 6.7, 0.02)
	pottedPlant(F, -h + 0.48, 0.02, 0.4, 0.3, 0.28, 0.44, 0.48, rgb(124, 122, 118), LEAF_DARK)

	sideWins({ R }, { 5.2, 8.4, 11.45 }, WHITE, GLASS_BLUE, { -0.24, 0.24 }, sillCol)
	sideWins({ L }, { 5.2, 8.4, 11.45 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.4, 11.45 }, WHITE, GLASS_BLUE, { -0.24, 0.24 }, sillCol)
	cleanParapet(b, TOP, 0.42, brick, rgb(76, 74, 72))
	rooftopGear(b, TOP, -4.7, slate, { hasTank = true, hasRail = false, stairW = 2.6 })
	Dress.sign(F, -2.35, 1.9, 0.05, 0.3, 0.3, rgb(28, 58, 104), {
		{ text = "42", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 20) 강남8길 40: 3층 필로티, 황갈색 벽돌 + 하부 벽돌/상부 회색 기둥 + 주황 로비벽 + 좌측 붉은 루버 ──
Gangnam8South["강남8길 40"] = function(model: Model)
	local b = openModel(model, { facing = DIR_N })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local brick: Dress.Look = { color = rgb(144, 86, 66), family = "brick_red" }
	local pierGray: Dress.Look = { color = rgb(146, 148, 150), family = "painted_concrete" }
	local pilotiBackDark: Dress.Look = { color = rgb(88, 86, 84), family = "painted_concrete" }
	local orangeWall: Dress.Look = { color = rgb(208, 128, 68), family = "painted_concrete" }
	local redLouver: Dress.Look = { color = rgb(178, 40, 36), family = "metal_panel" }
	local soffitGray: Dress.Look = { color = rgb(154, 158, 162), family = "painted_concrete" }
	local sillCol = rgb(138, 116, 102)

	-- 1층 개방 필로티(PAIRS2 · CT1byL:183 실측): 우측 통로 개방 + 우측 내벽/뒷벽 주황 + 좌측 안쪽 로비 현관 + 연회색 인방보!
	pilotiBase(b, pierGray, pilotiBackDark, 0, 0, rgb(168, 168, 164), nil, {
		darkCeiling = true,
		backWin = false,
		stainFloor = true,
		backLook = pilotiBackDark,
		noNotice = true,
		noPierR = true,
	})
	Dress.box(
		F,
		"OrangeBackRight",
		(-0.8 + h - 0.12) * 0.5,
		1.7,
		-(b.D - 2.28),
		h + 0.68,
		3.36,
		0.08,
		orangeWall
	)
	Dress.box(
		F,
		"OrangeSideRight",
		h - 0.12,
		1.7,
		-(b.D - 2.3) * 0.5,
		0.24,
		3.36,
		b.D - 2.3,
		orangeWall,
		true
	)
	entryDoor(F, -3.15, -(b.D - 2.3), 1.48, 2.28, {
		frameCol = rgb(44, 48, 52),
		leafCol = GLASS_DARK,
		transom = true,
		keypad = true,
	})
	Dress.box(F, "MidPier", -0.8, 1.7, -0.35, 0.55, 3.4, 0.62, pierGray, true)
	Dress.box(F, "RightWalkPier", h - 2.45, 1.7, -0.35, 0.55, 3.4, 0.62, pierGray, true)
	for _, pu in { -h + 0.35, -0.8, h - 2.45 } do
		Dress.box(F, "PierBrickBase", pu, 0.58, -0.35, 0.62, 1.16, 0.68, brick, true)
		Dress.box(F, "PierCap", pu, 1.18, -0.35, 0.66, 0.06, 0.72, {
			color = rgb(162, 158, 152),
			family = "granite_panel",
		})
	end
	Dress.box(F, "PilotiSoffitBeam", 0, 3.16, -0.06, b.W, 0.42, 0.42, soffitGray, true)
	Dress.box(F, "FrontDrive", 0, 0.025, 0.36, b.W, 0.05, 0.7, {
		color = rgb(172, 172, 168),
		family = "painted_concrete",
	})
	mailboxBank(F, -1.65, 1.44, -(b.D - 2.3), 5, rgb(76, 78, 82), "우편함")
	noticeSheet(F, -0.8, 1.56, -0.02, 0.3, 0.24, rgb(246, 224, 72), "주차구역", INK)
	cctvCam(F, h - 2.45, 2.86, -0.04)

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	horizCourses(F, 3.7, TOP - 0.35, 1.5, rgb(116, 68, 52), 0.008, 0.018)

	-- 인접 서측 텃밭 필지(Vacant_lot_315_15, x=277..294, z=255..272) 흰 비닐 멀칭 이랑 + 검은 차광 텐트 실측 보강
	local curAnc: Instance? = model.Parent
	local vacantFolder: Instance? = nil
	while curAnc do
		local vf = curAnc:FindFirstChild("VacantLots")
		if vf then
			vacantFolder = vf
			break
		end
		curAnc = curAnc.Parent
	end
	local lot315 = if vacantFolder then vacantFolder:FindFirstChild("Vacant_lot_315_15") else nil
	if lot315 then
		for _, ch in lot315:GetChildren() do
			if
				ch.Name == "VacantHoophouse"
				or ch.Name == "VacantHoophouseRoof"
				or string.find(ch.Name, "^G8S40_")
			then
				ch:Destroy()
			elseif ch.Name == "VacantMulch" and ch:IsA("BasePart") then
				ch.Color = rgb(228, 230, 226)
				ch.Reflectance = 0.08
			end
		end
		local function lotPart(
			name: string,
			posM: Vector3,
			sizeM: Vector3,
			col: Color3,
			mat: Enum.Material,
			solid: boolean
		): Part
			local p = Instance.new("Part")
			p.Name = name
			p.Anchored = true
			p.CanCollide = solid
			p.CanTouch = false
			p.Size = sizeM * SPM
			p.CFrame = CFrame.new(posM * SPM)
			p.Color = col
			p.Material = mat
			p.CastShadow = sizeM.Y > 0.25
			p.Parent = lot315
			return p
		end
		-- 추가 흰 비닐 멀칭 채소 이랑 2줄(x=290.35, 289.10, z=256.8..264.6) + 작물 잎(구형 금지)
		for ri, rx in { 290.35, 289.1 } do
			lotPart(
				"G8S40_SoilRidge" .. tostring(ri),
				V(rx, 0.22, 260.7),
				V(0.84, 0.14, 7.6),
				rgb(102, 78, 60),
				Enum.Material.Ground,
				false
			)
			local film = lotPart(
				"G8S40_WhiteFilm" .. tostring(ri),
				V(rx, 0.305, 260.7),
				V(0.68, 0.025, 7.2),
				rgb(230, 232, 228),
				Enum.Material.SmoothPlastic,
				false
			)
			film.Reflectance = 0.08
		end
		for _, rx in { 292.85, 291.6, 290.35, 289.1 } do
			for zi = 0, 2 do
				MeshTemplates.placeShrub(lot315, {
					positionM = V(rx, 0.31, 258.0 + zi * 2.6),
					sizeM = V(0.46, 0.32, 0.46),
					kind = "fern",
					color = LEAF_MID,
					role = "LandmarkVegetation",
					name = "G8S40_Crop",
					canCollide = false,
					castShadow = false,
				})
			end
		end
		-- 검은 차광막 텐트(PAIRS2 실측: x=287.0..290.8, z=265.6..270.4, h=2.32m — 기존 VacantSoilRidge x=291.18..292.02와 0.38m+ 완전 이격!)
		local tentCol = rgb(28, 30, 32)
		local poleCol = rgb(58, 62, 66)
		for _, px in { 287.1, 290.7 } do
			for _, pz in { 265.7, 270.3 } do
				lotPart(
					"G8S40_TentPost",
					V(px, 1.24, pz),
					V(0.08, 2.22, 0.08),
					poleCol,
					METAL,
					true
				)
			end
		end
		lotPart(
			"G8S40_TentRoof",
			V(288.9, 2.34, 268.0),
			V(3.85, 0.08, 4.85),
			tentCol,
			Enum.Material.Fabric,
			true
		)
		lotPart(
			"G8S40_TentBack",
			V(288.9, 1.32, 270.32),
			V(3.7, 2.02, 0.06),
			tentCol,
			Enum.Material.Fabric,
			true
		)
		lotPart(
			"G8S40_TentSideW",
			V(287.08, 1.32, 268.0),
			V(0.06, 2.02, 4.65),
			tentCol,
			Enum.Material.Fabric,
			true
		)
		lotPart(
			"G8S40_TentSideE",
			V(290.72, 1.56, 268.0),
			V(0.06, 1.52, 4.65),
			tentCol,
			Enum.Material.Fabric,
			false
		)
	end

	-- 실측(CT1byL:183 · PAIRS2/40): 좌측 붉은 루버 옆 2열 창호 + 우측 2층 클래식 벽부등!
	wallSconce(F, h - 2.45, 3.85, 0.02, INK)
	weldedLouvers(F, "RedLouverE", -h + 1.05, 6.9, 0.14, 1.68, 5.85, 0.24, 16, redLouver)
	for _, lv in { 5.2, 8.4 } do
		detailWin(
			F,
			-0.65,
			lv,
			2.02,
			1.42,
			WHITE,
			GLASS_BLUE,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			3.55,
			lv,
			2.02,
			1.42,
			WHITE,
			GLASS_BLUE,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
	end
	wallVent(F, -0.55, 6.75, 0.02)
	wallVent(F, 3.35, 6.75, 0.02)

	-- 서측(R=W, lot_315_15 향함 — 돌출 <= 0.10m 엄수!) + 동·남측 창호·설비
	sideWins({ R }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { -0.3, 0.0, 0.3 }, sillCol, true)
	sideWins({ R }, { 1.85 }, WHITE, GLASS_DARK, { -0.28 }, sillCol, true)
	-- 서측 밀착 노란 가스관 + 계량기(돌출 0.08m 이내)
	Dress.box(R, "WestGasPipe", b.D * 0.32, 4.9, 0.035, 0.05, 9.6, 0.05, {
		color = GAS_YELLOW,
		material = METAL,
	})
	Dress.box(R, "WestMeter", b.D * 0.32 + 0.18, 1.52, 0.045, 0.28, 0.34, 0.08, {
		color = rgb(206, 206, 202),
		family = "metal_panel",
	})
	downpipe(R, -b.D * 0.45, 0.08, TOP, 0.02, rgb(94, 92, 88))
	downpipe(L, b.D * 0.45, 0.08, TOP, 0.02, rgb(94, 92, 88))
	acUnit(L, -b.D * 0.22, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	acUnit(B, -2.5, 0.08, 0.02, { pad = true, hoseUp = 1.4 })
	sideWins({ L }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { -0.22, 0.22 }, sillCol)
	sideWins({ B }, { 5.2, 8.4 }, WHITE, GLASS_BLUE, { -0.26, 0.26 }, sillCol)
	cleanParapet(b, TOP, 0.42, brick, rgb(84, 72, 64))
	rooftopGear(b, TOP, h - 1.8, brick, { hasTank = true, hasRail = true, stairW = 2.5 })
	Dress.sign(F, h - 2.45, 2.05, 0.01, 0.34, 0.3, rgb(28, 58, 104), {
		{ text = "40", color = WHITE, sy = 0.72 },
	}, { lit = false })
end

-- ── 21) 강남8길 34: 좋은 이웃 어울림 (3층 회갈 화강석 + 흑석 필로티 + 중앙 청록 계단탑 + 옥상 갈색 파고라 띠) ──
Gangnam8South["강남8길 34"] = function(model: Model)
	local b = openModel(model, { everything = true, facing = DIR_N })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W * 0.5, 10.4
	local stone: Dress.Look = { color = rgb(178, 172, 170), family = "granite_panel" }
	local darkStone: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	local frameStone: Dress.Look = { color = rgb(146, 148, 152), family = "granite_panel" }
	local roofBrown: Dress.Look = { color = rgb(78, 56, 44), family = "metal_panel" }
	local sillCol = rgb(134, 130, 128)

	-- 1층 흑색 화강석 필로티(중앙 현관 로비 + 좌우 개방 주차, 흰 주차선)
	Dress.box(F, "PilotiPad", 0, 0.04, -b.D * 0.5, b.W - 0.08, 0.08, b.D - 0.08, {
		color = rgb(142, 142, 138),
		family = "painted_concrete",
	}, true)
	Dress.box(F, "FrontDrive", 0, 0.025, 0.34, b.W, 0.05, 0.66, {
		color = rgb(148, 148, 144),
		family = "painted_concrete",
	})
	for _, lu in { -h + 0.72, -1.45, 1.45, h - 0.72 } do
		local st = Dress.box(F, "ParkLine", lu, 0.088, -b.D * 0.36, 0.09, 0.012, b.D * 0.54, {
			color = WHITE,
		})
		st.CastShadow = false
	end
	Dress.mass(F, "PilotiBack", -h, h, 0, 3.4, b.D - 2.3, b.D, darkStone)
	Dress.box(F, "PilotiLint", 0, 3.12, -0.06, b.W, 0.58, 0.36, darkStone, true)
	Dress.box(F, "PierL", -h + 0.3, 1.7, -0.32, 0.52, 3.4, 0.58, darkStone, true)
	Dress.box(F, "PierR", h - 0.3, 1.7, -0.32, 0.52, 3.4, 0.58, darkStone, true)
	for _, lx in { -h * 0.58, h * 0.58 } do
		Dress.box(F, "PilotiLight", lx, 3.3, -1.8, 0.85, 0.05, 0.16, {
			color = rgb(246, 248, 252),
			material = NEON,
		})
	end

	-- 중앙 현관 포털 + '좋은 이웃 어울림' 흑석 명패 + 34 번호판 + 우편함 + 양옆 소형 화분(placeShrub, 실측 RabY3m1T!)
	Dress.mass(F, "CenterLobby", -1.18, 1.18, 0, 3.4, 0.12, b.D - 2.3, darkStone)
	entryDoor(F, -0.08, 0.06, 1.32, 2.22, {
		frameCol = rgb(44, 48, 52),
		leafCol = GLASS_DARK,
		step = true,
		keypad = true,
		noticeText = "공지",
	})
	Dress.box(F, "PlaqueRim", 0, 2.86, 0.12, 2.48, 0.9, 0.14, frameStone)
	Dress.sign(F, 0, 2.86, 0.21, 2.24, 0.7, rgb(34, 36, 40), {
		{
			text = "좋은 이웃",
			color = WHITE,
			x = 0.24,
			y = 0.26,
			sx = 0.42,
			sy = 0.26,
			thick = 0.015,
		},
		{
			text = "어울림",
			color = WHITE,
			x = 0.68,
			y = 0.62,
			sx = 0.52,
			sy = 0.52,
			thick = 0.02,
		},
	}, { lit = false })
	mailboxBank(F, -0.92, 1.42, 0.12, 4, SILVER, "우편함")
	wallSconce(F, -0.96, 2.28, 0.12, INK)
	wallSconce(F, 0.96, 2.28, 0.12, INK)
	cctvCam(F, 1.02, 2.52, 0.14)
	pottedPlant(F, -0.98, 0.04, 0.26, 0.24, 0.24, 0.36, 0.42, rgb(172, 62, 54), LEAF_MID)
	pottedPlant(F, 0.98, 0.04, 0.26, 0.24, 0.24, 0.36, 0.42, rgb(74, 118, 76), LEAF_DARK)
	Dress.plate(F, 0.96, "34")

	-- 2~3층 회갈 화강석 본체 + 중앙 청록 유리 계단탑 + 대칭 창호 4열(실측 RabY3m1T: 좌2·우2!)
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "StairTowerTop", 0, TOP + 0.58, -1.2, 2.04, 1.16, 2.4, stone, true)
	Dress.box(F, "StairTowerCap", 0, TOP + 1.2, -1.2, 2.16, 0.12, 2.52, roofBrown)
	curtainBay(F, 0, 7.12, 0.1, 1.68, 7.35, 2, 5, INK, GLASS_GREEN, 0.38)
	for _, lv in { 5.25, 8.4 } do
		detailWin(
			F,
			-h * 0.76,
			lv,
			0.86,
			1.34,
			INK,
			GLASS_DARK,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			-h * 0.43,
			lv,
			0.86,
			1.34,
			INK,
			GLASS_DARK,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			h * 0.43,
			lv,
			0.86,
			1.34,
			INK,
			GLASS_DARK,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
		detailWin(
			F,
			h * 0.76,
			lv,
			0.86,
			1.34,
			INK,
			GLASS_DARK,
			{ w = 0.04, cols = 2, sill = sillCol }
		)
	end
	wallVent(F, -h * 0.56, 6.75, 0.02)
	wallVent(F, h * 0.56, 6.75, 0.02)

	-- 측면·후면 창호 및 밀착 설비(d3_025/yard_044/lot_315_15 초근접 -> L/R/B 돌출 <= 0.09m 엄수!)
	sideWins({ L, R }, { 5.25, 8.4 }, INK, GLASS_DARK, { -0.24, 0.24 }, sillCol, true)
	sideWins({ B }, { 5.25, 8.4 }, INK, GLASS_DARK, { -0.26, 0.26 }, sillCol, true)
	Dress.box(L, "FlushGasL", -b.D * 0.32, 4.9, 0.035, 0.05, 9.6, 0.05, {
		color = GAS_YELLOW,
		material = METAL,
	})
	Dress.box(L, "FlushMeterL", -b.D * 0.32 + 0.18, 1.5, 0.04, 0.26, 0.32, 0.07, {
		color = rgb(196, 198, 200),
		family = "metal_panel",
	})
	downpipe(L, b.D * 0.42, 0.08, TOP, 0.015, rgb(84, 82, 80))
	downpipe(R, -b.D * 0.42, 0.08, TOP, 0.015, rgb(84, 82, 80))

	-- 옥상 평지붕 파라펫 + 특유의 어두운 갈색 파고라 처마 띠(측면 돌출 0.06m 이내) + 물탱크/벤트
	cleanParapet(b, TOP, 0.4, stone, rgb(78, 56, 44))
	Dress.box(F, "CrownF", 0, TOP + 0.96, -0.08, b.W + 0.12, 0.22, 0.24, roofBrown)
	Dress.box(B, "CrownB", 0, TOP + 0.96, -0.08, b.W + 0.12, 0.22, 0.24, roofBrown)
	Dress.box(L, "CrownE", 0, TOP + 0.96, -0.08, b.D + 0.12, 0.22, 0.24, roofBrown)
	Dress.box(R, "CrownW", 0, TOP + 0.96, -0.08, b.D + 0.12, 0.22, 0.24, roofBrown)
	for _, sx in { -h + 0.22, -h * 0.4, h * 0.4, h - 0.22 } do
		Dress.box(F, "CrownPostF", sx, TOP + 0.68, -0.14, 0.14, 0.56, 0.14, roofBrown)
		Dress.box(B, "CrownPostB", sx, TOP + 0.68, -0.14, 0.14, 0.56, 0.14, roofBrown)
	end
	rooftopGear(b, TOP, 0, stone, { hasTank = true, hasRail = false, noStairHead = true })
end

return Gangnam8South
