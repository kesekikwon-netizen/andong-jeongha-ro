--!strict
-- 정하동 단독·단지 부속 비아파트 16동 (11개 고유 이름 키, BACKLOG Section J).
--   1. 안동강남동우체국 (vw-182-022069, ShopFloor office 보존)
--   2. 안동새마을금고 (vw-393-015330, ShopFloor office 보존)
--   3. 대원빌딩 (vw-293-011869, 경북요양병원, ShopFloor clinic 보존)
--   4. 정우빌딩 (vw-395-011867, 드림디포·COFFEE BERRY·ESTHETIA, ShopFloor cafe 보존)
--   5. 근린생활시설 (vw-219-015332, 현진1차 앞 2F 벽돌 8점포 상가)
--   6. 석미한아름상가동 (vw-225-014319, 3F 벽돌 상가)
--   7-8. 석미한아름아파트관리동 ×2 (vw-221-050512 한옥 육각정자, vw-224-047326 관리사무소)
--   9-10. 현진에버빌 ×2 (vw-212-051900 한옥 경비실, vw-213-049315 관리·작은도서관 — 아파트동 절대 비접촉)
--   11. 현진에버빌2차 ×1 (vw-226-051898 경비실 — 아파트동 절대 비접촉)
--   12-15. 현진에버빌3차 ×4 (vw-324-015852 7점포 연도형 상가 ShopFloor salon 보존,
--          vw-327-046529 2F 관리·탁구/헬스클럽동, vw-328-050507 동측 경비실, vw-333-050508 중앙 한옥 경비실
--          — 아파트동 절대 비접촉)
--   16. 고등학교 (vw-263-049325, 3F 벽돌·석재 학교 별관 — 타 동명 블록 절대 비접촉)
--
-- 근거: Studio PAIRS 6종 + 네이버 거리뷰 22장면
--   (0Ix0RoC6OL·wcpkoKi46x·BhXcTaFEOW·hDwjHhmrnY·0yDWRr4Kxg·An3_gGb0zd·W8TzyOFNfC·4lFR1kyjH1·
--    G1nZ7HUDyy·572TScX7PG·0prn0POvbw·fs5KaCCvBr·OC6Aw3CRDB·a0-29L_rE9·0CQfLMAhH_·_MOF6oaxa-·
--    0cRVCrWn0_·DuPXpeswSW·DONY7gIqS6·XlBybiVDGf·Sx6uFIv-4a·gejxTprBCA·skADvkxtzT·M42_EaujaI·
--    taAruVMXFk·oTDI85aYOf·YW1hDFAUdS·5tPGa7gWrw).
-- 전화번호·얼굴·차량번호·URL·상표 도안·보안 스티커·구형 관목은 쓰지 않는다.
-- granite_panel 은 PBR 줄눈을 사용하므로 수동 줄눈을 그리지 않으며, 모든 Landmark 파트명은 "Body" 를 피한다.

local Config = require(script.Parent.Parent.Parent.Config)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local CONCRETE = Enum.Material.Concrete
local PLINTH_COL = rgb(70, 70, 74)
local SILL_COL = rgb(144, 142, 138)
local STAIN_COL = rgb(86, 84, 82)

-- Dress.luau 가 reflect > 0.05 유리를 자동 보정(glassTone)하므로 실측 자연 유리 톤을 그대로 전달
local GLASS_DARK = rgb(82, 102, 114)
local GLASS_BLUE = rgb(88, 144, 194)
local GLASS_GREEN = rgb(86, 136, 124)
local GLASS_WARM = rgb(94, 78, 72)

local StandaloneBuildings = {}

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
		Dress.mass(b.front, "FillerL", -h, r0, 0, floorH, 0, b.D, look)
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

local function openSolid(model: Model, fallbackDir: Vector3?): Dress.Building?
	local body = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	if not hasMark and body and body:IsA("BasePart") then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		local dir = fallbackDir or body.CFrame.ZVector
		local signZ = if body.CFrame.ZVector:Dot(dir) >= 0 then 1 else -1
		tmp.CFrame = body.CFrame * CFrame.new(0, 0, signZ * body.Size.Z * 0.5)
		tmp.Parent = model
	end
	local b = Dress.open(model, { everything = true, noRoofGear = true })
	if b then
		stripExtra(model)
	end
	return b
end

-- 1층 실내(floors==1) 건물은 Shophouse 가 Body 를 만들지 않아 Dress.open 이 12×12m ShopFloor 만 잡는다.
-- 임시 외곽 마커를 만들어 Dress.open 에 넘기면 STRIP_PARTS 가 즉시 제거한다.
local function ensureFullBody(model: Model)
	if model:FindFirstChild("Body") then
		return
	end
	local sf = model:FindFirstChild("ShopFloor")
	if not sf or not sf:IsA("BasePart") then
		return
	end
	local parts: { BasePart } = { sf }
	for _, fn in
		{
			"GroundFillerE",
			"GroundFillerB",
			"ShellSideW",
			"ShellSideE",
			"ShellBack",
			"ShellFrontHeader",
		}
	do
		local fp = model:FindFirstChild(fn)
		if fp and fp:IsA("BasePart") then
			table.insert(parts, fp)
		end
	end
	if #parts <= 1 then
		return
	end
	local baseCF = sf.CFrame
	local minX, maxX = math.huge, -math.huge
	local minZ, maxZ = math.huge, -math.huge
	for _, pt in parts do
		local rel = baseCF:ToObjectSpace(pt.CFrame)
		local sx, sy, sz = pt.Size.X * 0.5, pt.Size.Y * 0.5, pt.Size.Z * 0.5
		local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
		local hx = math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz
		local hz = math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz
		minX = math.min(minX, rel.Position.X - hx)
		maxX = math.max(maxX, rel.Position.X + hx)
		minZ = math.min(minZ, rel.Position.Z - hz)
		maxZ = math.max(maxZ, rel.Position.Z + hz)
	end
	local tmp = Instance.new("Part")
	tmp.Name = "Body"
	tmp.Anchored = true
	tmp.Size = V(maxX - minX, 0.2 * SPM, maxZ - minZ)
	tmp.CFrame = baseCF * CFrame.new((minX + maxX) * 0.5, 0, (minZ + maxZ) * 0.5)
	tmp.Parent = model
end

-- 1층 실내(ShopFloor) 보존 오픈
local function openGround(
	model: Model,
	doorTarget: number,
	floorH: number,
	look: Dress.Look,
	sideSkipR: boolean?
): (Dress.Building?, boolean, number, number, number)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	if hasShop then
		ensureFullBody(model)
	end
	local b = if hasShop
		then Dress.open(model, { doorAt = doorTarget, noRoofGear = true })
		else openSolid(model)
	if not b then
		return nil, false, 0, 0, doorTarget
	end
	local h = b.W / 2
	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		local r0, r1 = sealRoomFillers(b, floorH, look)
		local door = math.clamp(b.doorU or doorTarget, r0 + 1.05, r1 - 1.05)
		clearDoorAisle(model, b.front, door)
		addFrontColliders(b.front, r0, r1, door, 2.52, look)
		for _, sf in { b.left, b.right, b.back } do
			if sideSkipR and sf == b.right then
				continue
			end
			Dress.wall(sf, "Side1F", -sf.width / 2, sf.width / 2, 0, floorH, 0.12, look)
		end
		return b, true, r0, r1, door
	else
		Dress.mass(b.front, "Ground1F", -h, h, 0, floorH, 0, b.D, look)
		return b, false, -h, h, doorTarget
	end
end

-- 어두운 화강석 기단 띠(rgb(70,70,74))
local function plinth(f: Dress.Face, u0: number, u1: number, h: number, wOff: number?, col: Color3?)
	if u1 - u0 < 0.2 then
		return
	end
	Dress.box(
		f,
		"BasePlinth",
		(u0 + u1) * 0.5,
		h * 0.5,
		wOff or 0.04,
		u1 - u0,
		h,
		0.05,
		{ color = col or PLINTH_COL, family = "granite_panel" }
	)
end

-- 1층 쇼윈도 유리(solid=false: 실내 투시 Dress.pane, solid=true: 벽 앞 불투명 유리)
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
	if u1 - u0 < 0.25 then
		return
	end
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	local fl: Dress.Look = { color = frame, material = METAL }
	local zGlass = if solid then (wOff or 0.155) else 0.05
	local zMul = if solid then (zGlass + 0.02) else 0.145
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, zGlass, w, h, 0.03, { color = tint, reflect = 0.18 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.42)
	end
	local c = math.max(1, cols)
	for i = 0, c do
		Dress.box(f, "ShopMullion", u0 + w * i / c, vm, zMul, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, zMul, w, 0.055, 0.06, fl)
	Dress.box(f, "ShopMullion", mid, v0 + 0.03, zMul, w, 0.055, 0.06, fl)
end

-- 비중첩 개구부로 1층 정면 벽과 쇼윈도 유리(실내 구간 투시 + 바깥 필러 불투명)를 세운다.
local function frontShopWall(
	F: Dress.Face,
	uMin: number,
	uMax: number,
	floorH: number,
	hasShop: boolean,
	r0: number,
	r1: number,
	door: number,
	g0: number,
	g1: number,
	v0: number,
	v1: number,
	wallLook: Dress.Look,
	frame: Color3,
	tint: Color3
)
	if hasShop then
		local lo = math.max(g0, r0 + 0.15)
		local hi = math.min(g1, r1 - 0.15)
		local holes: { Dress.Hole } = {}
		if door - 0.95 - lo > 0.35 then
			table.insert(holes, { u0 = lo, u1 = door - 0.95, v0 = v0, v1 = v1 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 })
		if hi - (door + 0.95) > 0.35 then
			table.insert(holes, { u0 = door + 0.95, u1 = hi, v0 = v0, v1 = v1 })
		end
		Dress.wall(F, "Front1F", uMin, uMax, 0, floorH, 0.14, wallLook, holes)
		if door - 0.95 - lo > 0.35 then
			local c = math.max(1, math.round((door - 0.95 - lo) / 1.5))
			glazing(F, lo, door - 0.95, v0, v1, c, frame, tint, false)
		end
		if hi - (door + 0.95) > 0.35 then
			local c = math.max(1, math.round((hi - (door + 0.95)) / 1.5))
			glazing(F, door + 0.95, hi, v0, v1, c, frame, tint, false)
		end
		if g0 < r0 - 0.35 then
			local e1 = math.min(g1, r0 - 0.15)
			if e1 - g0 > 0.35 then
				glazing(
					F,
					g0,
					e1,
					v0,
					v1,
					math.max(1, math.round((e1 - g0) / 1.6)),
					frame,
					tint,
					true,
					0.155
				)
			end
		end
		if g1 > r1 + 0.35 then
			local e0 = math.max(g0, r1 + 0.15)
			if g1 - e0 > 0.35 then
				glazing(
					F,
					e0,
					g1,
					v0,
					v1,
					math.max(1, math.round((g1 - e0) / 1.6)),
					frame,
					tint,
					true,
					0.155
				)
			end
		end
	else
		local c = math.max(2, math.round((g1 - g0) / 1.6))
		glazing(F, g0, g1, v0, v1, c, frame, tint, true, 0.05)
	end
end

-- 통과형 상가 출입문 장식(door ± 0.95m 100% 개방 유지)
local function doorPortal(
	f: Dress.Face,
	u: number,
	doorH: number,
	frameCol: Color3,
	matCol: Color3?,
	wBase: number?
)
	local z = wBase or 0.175
	local fr: Dress.Look = { color = frameCol, material = METAL }
	for _, du in { -0.98, 0.98 } do
		Dress.box(f, "DoorJamb", u + du, doorH * 0.5, z, 0.09, doorH, 0.1, fr)
	end
	Dress.box(f, "DoorHead", u, doorH + 0.05, z, 2.05, 0.12, 0.1, fr)
	Dress.box(f, "Threshold", u, 0.012, z, 1.86, 0.024, 0.22, {
		color = rgb(134, 134, 136),
		material = METAL,
	})
	if matCol then
		Dress.box(f, "EntryMat", u, 0.014, z + 0.38, 1.15, 0.018, 0.5, {
			color = matCol,
			material = Enum.Material.Fabric,
		})
	end
end

-- 비통과 현관·계단실 유리문(문틀·트랜섬·손잡이·발판 포함)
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
	local w0 = wWall or 0.04
	local fr: Dress.Look = { color = frameCol, material = METAL }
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
	Dress.box(f, name .. "Transom", u, vBase + sv - 0.44, w0 + 0.05, su - 0.08, 0.05, 0.055, fr)
	if su >= 1.35 then
		Dress.box(
			f,
			name .. "MidBar",
			u,
			vBase + (sv - 0.44) / 2,
			w0 + 0.05,
			0.055,
			sv - 0.44,
			0.055,
			fr
		)
	end
	Dress.box(
		f,
		name .. "Handle",
		u + su * 0.14,
		vBase + 1.04,
		w0 + 0.085,
		0.035,
		0.46,
		0.05,
		{ color = rgb(206, 210, 214), material = METAL }
	)
	if vBase <= 0.12 then
		local sh = math.max(0.08, vBase + 0.04)
		Dress.box(
			f,
			name .. "Step",
			u,
			sh * 0.5,
			w0 + 0.14,
			su + 0.14,
			sh,
			0.24,
			{ color = rgb(146, 146, 148), material = CONCRETE },
			true
		)
	end
end

-- 상층·측면 창(화강석 창대 + 상인방 + 창대 아래 빗물 얼룩 포함)
local function glassStrip(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	wOff: number?,
	noStain: boolean?
)
	if u1 - u0 < 0.35 then
		return
	end
	local u = (u0 + u1) * 0.5
	local v = (v0 + v1) * 0.5
	local su = u1 - u0
	local sv = v1 - v0
	local z = wOff or 0
	Dress.window(f, u, v, su, sv, {
		cols = math.max(1, cols),
		frame = frame,
		glass = tint,
		w = z,
		sill = SILL_COL,
	})
	Dress.box(
		f,
		"Lintel",
		u,
		v + sv * 0.5 + 0.085,
		z + 0.06,
		su + 0.2,
		0.05,
		0.09,
		{ color = SILL_COL, family = "granite_panel" }
	)
	if not noStain then
		local stain = Dress.box(
			f,
			"SillStain",
			u,
			v - sv * 0.5 - 0.32,
			z + 0.012,
			su + 0.1,
			0.34,
			0.01,
			{ color = STAIN_COL }
		)
		stain.Transparency = 0.7
		stain.CastShadow = false
	end
end

-- 대형 반사 유리 커튼월(용접 1파트 멀리언 격자)
local function curtainWall(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	rows: number,
	frame: Color3,
	tint: Color3,
	wOff: number?
)
	local z = wOff or 0.04
	local u, v = (u0 + u1) * 0.5, (v0 + v1) * 0.5
	local su, sv = u1 - u0, v1 - v0
	Dress.box(f, name .. "Glass", u, v, z + 0.03, su, sv, 0.05, {
		color = tint,
		reflect = 0.28,
	})
	local frLook: Dress.Look = { color = frame, material = METAL }
	local pieces: { BasePart } = {}
	for i = 0, cols do
		table.insert(
			pieces,
			Dress.box(f, "CwBar", u0 + su * i / cols, v, z + 0.075, 0.07, sv + 0.06, 0.075, frLook)
		)
	end
	for j = 0, rows do
		table.insert(
			pieces,
			Dress.box(f, "CwBar", u, v0 + sv * j / rows, z + 0.075, su + 0.06, 0.07, 0.075, frLook)
		)
	end
	local grid = Dress.weld(pieces, name .. "Mullions", frLook)
	grid.Parent = f.parent
end

-- 간판 상부 조명 암 + 케이스 + 선명한 간판
local function signLampRow(f: Dress.Face, u: number, vTop: number, su: number, count: number)
	local armLook: Dress.Look = { color = rgb(38, 40, 44), material = METAL }
	local headLook: Dress.Look = { color = rgb(236, 230, 212), material = METAL }
	local n = math.max(2, count)
	for i = 1, n do
		local lu = u - su * 0.4 + su * 0.8 * (i - 1) / (n - 1)
		Dress.box(f, "SignLampArm", lu, vTop + 0.08, 0.34, 0.035, 0.035, 0.42, armLook)
		Dress.box(f, "SignLampHead", lu, vTop + 0.04, 0.55, 0.1, 0.07, 0.09, headLook)
	end
end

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
)
	local caseLook: Dress.Look = {
		color = caseCol,
		material = if opts and opts.metalCase then METAL else Enum.Material.SmoothPlastic,
	}
	Dress.box(f, name, u, v, wCase, su + 0.1, sv + 0.08, depth, caseLook)
	local front = wCase + depth * 0.5
	local signW = if boardCol then front + 0.055 else front + 0.025
	Dress.sign(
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
end

-- 에어컨 실외기(벽면/지면 겸용)
local function acUnit(f: Dress.Face, u: number, v: number, wBase: number, wallMount: boolean?)
	local bodyLook: Dress.Look = { color = rgb(210, 210, 206), material = METAL }
	local grillLook: Dress.Look = { color = rgb(52, 54, 58), material = METAL }
	local z = wBase + 0.18
	Dress.box(f, "ACUnit", u, v, z, 0.78, 0.56, 0.32, bodyLook, not wallMount)
	local fan = Dress.box(f, "ACFan", u - 0.14, v, z + 0.165, 0.02, 0.42, 0.42, grillLook)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame = f.cf
		* CFrame.new(V(u - 0.14, v, z + 0.165) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	if wallMount then
		local brk: Dress.Look = { color = rgb(62, 64, 68), material = METAL }
		for _, du in { -0.26, 0.26 } do
			Dress.box(f, "ACBracket", u + du, v - 0.31, wBase + 0.18, 0.04, 0.04, 0.36, brk)
		end
	end
end

-- 세로 빗물 배수관(Cylinder X축=길이!)
local function downpipe(
	f: Dress.Face,
	u: number,
	v0: number,
	v1: number,
	wOff: number,
	col: Color3?
)
	local look: Dress.Look = { color = col or rgb(62, 64, 68), material = METAL }
	local h = v1 - v0
	local p = Dress.box(f, "DrainPipe", u, (v0 + v1) * 0.5, wOff, h, 0.095, 0.095, look)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame = f.cf
		* CFrame.new(V(u, (v0 + v1) * 0.5, wOff) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	for _, frac in { 0.22, 0.55, 0.85 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, wOff - 0.02, 0.13, 0.04, 0.08, look)
	end
end

-- 평지붕 옥상 계단실 옥탑 + 스테인리스 물탱크
local function roofGear(b: Dress.Building, top: number, wallLook: Dress.Look, stairU: number?)
	local F = b.front
	local su = stairU or (-b.W * 0.24)
	local sh = 2.55
	local d0, d1 = b.D * 0.48, math.min(b.D - 1.2, b.D * 0.48 + 4.4)
	Dress.mass(F, "RoofStair", su - 1.7, su + 1.7, top, top + sh, d0, d1, wallLook)
	Dress.box(
		F,
		"RoofStairCap",
		su,
		top + sh + 0.06,
		-(d0 + d1) * 0.5,
		3.56,
		0.12,
		(d1 - d0) + 0.18,
		{ color = rgb(72, 74, 78), material = METAL }
	)
	Dress.box(
		F,
		"RoofStairDoor",
		su,
		top + 1.05,
		-d0 + 0.02,
		0.96,
		2.05,
		0.05,
		{ color = rgb(74, 78, 84), material = METAL }
	)
	local tu = if su < 0 then b.W * 0.2 else -b.W * 0.2
	local td = -(d0 + d1) * 0.5
	local steel: Dress.Look = { color = rgb(186, 190, 194), material = METAL, reflect = 0.18 }
	local tank = Dress.box(F, "WaterTank", tu, top + 1.28, td, 1.65, 1.4, 1.4, steel, true)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame = F.cf * CFrame.new(V(tu, top + 1.28, td) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(
		F,
		"TankStand",
		tu,
		top + 0.24,
		td,
		1.18,
		0.48,
		1.18,
		{ color = rgb(78, 80, 84), material = METAL }
	)
end

-- 면 좌표(u, vBase, w)에 실제 PBR 관목 메시 배치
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
	local cf = f.cf * CFrame.new(V(u, vBase, w) * SPM)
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

-- 용접 파이프 난간(1파트 결합, 발코니 빨래 오탐 방지를 위해 이름에 Balcony/Railing 미포함)
local function weldedPipeGuard(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	posts: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	table.insert(
		pieces,
		Dress.box(f, "PipePiece", u, v + height - 0.03, w, width, 0.05, 0.05, look)
	)
	table.insert(
		pieces,
		Dress.box(f, "PipePiece", u, v + height * 0.52, w, width, 0.04, 0.04, look)
	)
	local n = math.max(2, posts)
	for i = 0, n do
		local px = u - width / 2 + width * i / n
		table.insert(
			pieces,
			Dress.box(f, "PipePiece", px, v + height / 2, w, 0.05, height, 0.05, look)
		)
	end
	local mesh = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.Parent = f.parent
end

-- 한국형 한옥 기와 우진각 모임지붕(용마루 + 추녀마루 + 흰 처마 소핏 포함)
local function hanokHippedRoof(
	f: Dress.Face,
	w: number,
	d: number,
	topY: number,
	roofLook: Dress.Look,
	ridgeCol: Color3?
)
	-- 흰 처마 소핏
	Dress.box(f, "EaveSoffit", 0, topY + 0.05, -d / 2, w + 0.58, 0.1, d + 0.58, {
		color = rgb(214, 212, 206),
	})
	for i = 0, 3 do
		local shrink = i * 0.92
		local rw = math.max(1.1, w + 0.68 - shrink)
		local rd = math.max(0.95, d + 0.68 - shrink)
		Dress.box(
			f,
			"TileRoof_" .. tostring(i),
			0,
			topY + 0.18 + i * 0.22,
			-d / 2,
			rw,
			0.22,
			rd,
			roofLook,
			i == 0
		)
	end
	-- 상단 용마루 + 양끝 망와
	local ridgeLook: Dress.Look = { color = ridgeCol or roofLook.color, family = "roof_tile" }
	local rLen = math.max(0.9, w - 2.1)
	Dress.box(f, "RoofRidge", 0, topY + 1.02, -d / 2, rLen, 0.18, 0.24, ridgeLook)
	for _, s in { -1, 1 } do
		Dress.box(
			f,
			"RidgeFinial",
			s * (rLen * 0.5 + 0.06),
			topY + 1.12,
			-d / 2,
			0.16,
			0.24,
			0.26,
			ridgeLook
		)
	end
end

-- 동명 형제 모델 분기 헬퍼: 명시된 비아파트 blockId 만 장식하며 아파트 고층동은 절대 비접촉!
local function dispatchSiblings(
	firstModel: Model,
	name: string,
	handlers: { [string]: (Model) -> () }
)
	local parent = firstModel.Parent
	if not parent then
		return
	end
	local dressed = 0
	for _, child in parent:GetChildren() do
		if child:IsA("Model") and child.Name == name and not child:FindFirstChild("Landmark") then
			local bid = tostring(child:GetAttribute("blockId") or "")
			local fn = handlers[bid]
			if fn then
				fn(child)
				if child:FindFirstChild("Landmark") then
					dressed += 1
				end
			end
		end
	end
	if dressed > 0 and not firstModel:FindFirstChild("Landmark") then
		local firstBid = tostring(firstModel:GetAttribute("blockId") or "")
		if not handlers[firstBid] then
			local marker = Instance.new("Folder")
			marker.Name = "Landmark"
			marker:SetAttribute("siblingRedirect", true)
			marker.Parent = firstModel
		end
	end
end

-- ============================================================================
-- 1) 안동강남동우체국 (vw-182-022069, 25.6×11.9, F=E R=N L=S B=W, ShopFloor office 보존)
--    거리뷰 0Ix0Ro:280·wcpkoKi:230·BhXcTa:215:
--    그늘 화강석 2층 청사 + 남측 돌출 2.5층 매스 + 진입 경사로·용접 스테인리스 손잡이·회양목 생울타리 +
--    북측 주차장면 주출입 캐노피·붉은 주황 '안동강남동우체국'(로고 제외) + 옥상 옥탑·물탱크.
-- ============================================================================
StandaloneBuildings["안동강남동우체국"] = function(model: Model)
	local fl1 = 3.6
	local totalH = 7.4
	local stone: Dress.Look = { color = rgb(164, 162, 158), family = "granite_panel" }
	local stoneDark: Dress.Look = { color = rgb(124, 126, 128), family = "granite_panel" }
	local canopyLook: Dress.Look = { color = rgb(118, 122, 128), family = "metal_panel" }
	local silverPipe: Dress.Look = { color = rgb(188, 192, 198), material = METAL }
	local postRed = rgb(206, 56, 38)
	local frameCol = rgb(62, 66, 72)

	-- facing="north", W=25.6 -> ShopFloor u∈[0.8, 12.8], center=6.8 -> doorAt=9.4 (|9.4-6.8|=2.6>=2.4)
	local b, hasShop, r0, r1, door = openGround(model, 9.4, fl1, stone)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 2층 본체 + 남측(-u) 약간 높은 매스(0Ix0Ro:280 실측) + 파라펫·옥탑·물탱크
	Dress.mass(F, "UpperCivic", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.mass(F, "SouthWingTop", -h, -h + 8.6, totalH, totalH + 0.85, 0, b.D, stone)
	Dress.box(F, "ParapetCap", 0, totalH + 0.16, -b.D / 2, b.W + 0.16, 0.32, b.D + 0.16, stoneDark)
	Dress.box(
		F,
		"SouthWingCap",
		-h + 4.3,
		totalH + 0.92,
		-b.D / 2,
		8.76,
		0.16,
		b.D + 0.16,
		stoneDark
	)

	-- 1층 정면(동측 도로면, door=9.4 통과 유지) + 기단 띠 + 경사로·스테인리스 손잡이 + 생울타리
	frontShopWall(
		F,
		-h,
		h,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.8,
		h - 0.5,
		0.55,
		2.75,
		stone,
		frameCol,
		GLASS_BLUE
	)
	doorPortal(F, door, 2.52, frameCol, rgb(52, 56, 62))
	plinth(F, -h, door - 1.0, 0.48, 0.145)
	plinth(F, door + 1.0, h, 0.48, 0.145)
	for _, f in { R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.48, 0.125)
	end

	-- 동측 출입구 캐노피 + 경사로 바닥판·용접 손잡이 + 저층 회양목 화단(0Ix0Ro:280 실측)
	Dress.box(F, "EntryCanopy", door, 3.12, 0.46, 3.8, 0.24, 0.72, canopyLook)
	Dress.box(F, "RampBase", -3.2, 0.18, 0.38, 6.6, 0.36, 0.62, {
		color = rgb(146, 144, 140),
		material = CONCRETE,
	}, true)
	weldedPipeGuard(F, "RampHandrail", -3.2, 0.36, 0.64, 6.4, 0.92, 5, silverPipe)
	for _, hu in { -10.8, -8.4 } do
		placeFaceShrub(
			F,
			hu,
			0.02,
			0.42,
			V(1.85, 0.72, 0.56),
			"hedge",
			rgb(58, 94, 44),
			"CivicHedge"
		)
	end

	-- 2층 띠창 및 붉은 주황 '안동강남동우체국' 글자(로고 제외)
	glassStrip(F, -h + 1.0, -h + 7.6, 4.45, 6.25, 3, frameCol, GLASS_BLUE)
	glassStrip(F, -3.2, 4.2, 4.45, 6.25, 4, frameCol, GLASS_BLUE)
	Dress.sign(F, 8.2, 5.55, 0.12, 7.8, 1.12, nil, {
		{ text = "안동강남동우체국", color = postRed, sx = 0.92, sy = 0.76, thick = 0.03 },
	}, { lit = true })
	for _, u in { -7.6, 5.8 } do
		Dress.box(F, "PostAccent", u, 2.98, 0.18, 0.62, 0.34, 0.06, { color = postRed })
	end

	-- 북측 주차장 주출입면(R=N, wcpkoKi:230·BhXcTa:215 실측): 기둥 지지 캐노피 + 유리 현관 + '안동강남동우체국'
	local sideW = if hasShop then 0.12 else 0
	recessedDoor(R, "NorthLobby", 0, 0.04, 2.6, 2.65, frameCol, GLASS_BLUE, sideW)
	Dress.box(R, "NorthCanopy", 0, 3.16, 0.64, 4.6, 0.26, 1.12, canopyLook)
	for _, du in { -1.95, 1.95 } do
		Dress.box(R, "CanopyCol", du, 1.52, 1.02, 0.24, 3.04, 0.24, stoneDark, true)
	end
	glassStrip(R, -4.8, -1.6, 0.9, 2.65, 2, frameCol, GLASS_BLUE, sideW)
	glassStrip(R, 1.6, 4.8, 0.9, 2.65, 2, frameCol, GLASS_BLUE, sideW)
	glassStrip(R, -4.6, 4.6, 4.45, 6.2, 4, frameCol, GLASS_BLUE)
	Dress.sign(R, 0, 6.82, 0.12, 6.8, 0.88, nil, {
		{ text = "안동강남동우체국", color = postRed, sx = 0.92, sy = 0.78, thick = 0.03 },
	}, { lit = true })

	glassStrip(L, -4.2, 4.2, 4.45, 6.2, 4, frameCol, GLASS_DARK)
	glassStrip(B, -9.2, 9.2, 4.45, 6.2, 6, frameCol, GLASS_DARK)
	downpipe(F, h - 0.2, 0.1, totalH - 0.1, 0.16)
	downpipe(R, -b.D / 2 + 0.25, 0.1, totalH - 0.1, 0.16)
	acUnit(B, -4.2, 0.28, 0.06, false)
	acUnit(B, -3.1, 0.28, 0.06, false)
	roofGear(b, totalH, stone, -4.5)
end

-- ============================================================================
-- 2) 안동새마을금고 (vw-393-015330, 26.2×17.0 4F, F=E R=N L=S B=W, ShopFloor office 보존)
--    거리뷰 W8TzyOF:260·4lFR1ky:245:
--    그늘 회베이지 화강석 4층 + 중앙 2~4층 6칸 청록 커튼월 + 좌우 3연 좁은 세로창(실측!) +
--    2층 석재 띠 '하나님의교회 세계복음선교협회' + 남측(-u) 현관 캐노피·저층 소나무/회양목 화단 +
--    북측(+u) 지하주차장 진입구·롤업 셔터(실측 위치 일치! doorAt=4.2 통과 유지).
-- ============================================================================
StandaloneBuildings["안동새마을금고"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 14.6
	local stone: Dress.Look = { color = rgb(162, 160, 156), family = "granite_panel" }
	local stoneWarm: Dress.Look = { color = rgb(146, 144, 140), family = "granite_panel" }
	local darkBay: Dress.Look = { color = rgb(36, 38, 42), material = CONCRETE }
	local frameCol = rgb(52, 66, 78)

	-- facing="north", W=26.2 -> ShopFloor u∈[1.1, 13.1], center=7.1 -> doorAt=4.2 (|4.2-7.1|=2.9>=2.4)
	-- 덕분에 북측 끝(+9.5..+12.6) 지하주차장 진입구와 완전히 분리된다!
	local b, hasShop, r0, r1, door = openGround(model, 4.2, fl1, stone)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.box(F, "RoofCoping", 0, totalH + 0.16, -b.D / 2, b.W + 0.18, 0.32, b.D + 0.18, stoneWarm)

	-- 1층 정면(남측 -h+0.6 .. +9.0 유리 전면 + door=4.2 통과 포털 + 북측 +9.5..+12.6 지하주차장 진입구)
	frontShopWall(
		F,
		-h,
		h,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 3.8,
		9.0,
		0.32,
		2.92,
		stone,
		frameCol,
		GLASS_BLUE
	)
	doorPortal(F, door, 2.52, frameCol, rgb(48, 52, 58))
	-- 남측(-u) 주현관 로비 유리문 + 짙은 청회색 캐노피 + 3단 화강석 계단(W8TzyOF:260 실측)
	local lobU = -h + 1.95
	recessedDoor(F, "SouthLobby", lobU, 0.24, 2.4, 2.58, frameCol, GLASS_BLUE, 0.14)
	Dress.box(F, "SouthCanopy", lobU, 3.08, 0.48, 3.3, 0.24, 0.72, {
		color = rgb(44, 62, 86),
		family = "metal_panel",
	})
	Dress.box(F, "SouthSteps", lobU, 0.12, 0.38, 3.2, 0.24, 0.56, {
		color = rgb(138, 136, 132),
		material = CONCRETE,
	}, true)
	-- 북측(+u) 지하주차장 진입구 + 상단 흰 롤업 셔터(4lFR1ky:245 실측 위치!)
	local garU = h - 2.05
	local garZ = if hasShop then 0.18 else 0.06
	Dress.box(F, "GarageRampDark", garU, 1.48, garZ, 3.1, 2.96, 0.08, darkBay)
	Dress.box(F, "GarageShutter", garU, 2.58, garZ + 0.03, 3.02, 0.72, 0.05, {
		color = rgb(198, 198, 194),
		material = METAL,
	})
	-- 1층 하단 화강석 화단 + 왜성 소나무·회양목(door=4.2 ± 1.2m 회피!)
	Dress.box(F, "PlanterL", -3.4, 0.28, 0.36, 11.4, 0.56, 0.44, stoneWarm, true)
	Dress.box(F, "PlanterR", 7.1, 0.28, 0.36, 3.4, 0.56, 0.44, stoneWarm, true)
	for i = 0, 3 do
		local pu = -7.6 + i * 2.8
		placeFaceShrub(
			F,
			pu,
			0.55,
			0.36,
			if i % 2 == 0 then V(1.3, 1.05, 0.46) else V(1.4, 0.52, 0.44),
			if i % 2 == 0 then "pine_dwarf" else "boxwood",
			if i % 2 == 0 then rgb(48, 86, 46) else rgb(64, 102, 46),
			"CivicPlanterShrub"
		)
	end
	placeFaceShrub(
		F,
		7.1,
		0.55,
		0.36,
		V(2.4, 0.54, 0.42),
		"hedge",
		rgb(62, 100, 46),
		"CivicPlanterHedge"
	)
	for _, f in { R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.46, 0.125)
	end

	-- 중앙 2~4층 6칸 청록 커튼월(용접 멀리언) + 2층 석재 띠 간판
	curtainWall(F, "CenterCurtain", -6.2, 6.2, 5.1, totalH - 0.45, 6, 3, frameCol, GLASS_BLUE, 0.04)
	Dress.box(F, "BeltBand", 0, 4.35, 0.12, b.W - 0.1, 1.08, 0.22, stoneWarm)
	Dress.sign(F, 0, 4.35, 0.255, 12.2, 0.78, nil, {
		{
			text = "하나님의교회 세계복음선교협회",
			color = rgb(40, 42, 46),
			sx = 0.94,
			sy = 0.7,
			thick = 0.028,
		},
	}, { lit = true })
	-- 2~4층 좌우 석재 기둥: 3연 좁은 세로창(W8TzyOF:260 · 4lFR1ky:245 실측!)
	for fl = 2, 4 do
		local vy = fl1 + (fl - 2) * 3.4 + 2.12
		for _, baseU in { -9.7, 9.7 } do
			for k = -1, 1 do
				local su = baseU + k * 1.18
				glassStrip(F, su - 0.36, su + 0.36, vy - 0.78, vy + 0.78, 1, frameCol, GLASS_BLUE)
			end
		end
	end

	-- 측면·후면 창 + 배수관 + 옥탑·물탱크
	for fl = 2, 4 do
		local vy = fl1 + (fl - 2) * 3.4 + 2.1
		glassStrip(R, -6.2, 6.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_BLUE)
		glassStrip(L, -6.2, 6.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_DARK)
		glassStrip(B, -9.8, 9.8, vy - 0.8, vy + 0.8, 4, frameCol, GLASS_DARK)
	end
	downpipe(F, -h + 0.18, 0.1, totalH - 0.1, 0.16)
	downpipe(F, h - 0.18, 0.1, totalH - 0.1, 0.16)
	acUnit(B, -3.5, 0.28, 0.06, false)
	roofGear(b, totalH, stone, -4.5)
end

-- ============================================================================
-- 3) 대원빌딩 (vw-293-011869, 21.4×23.4 5F [quarterTurn=1], F=W R=S L=N B=E, ShopFloor clinic 보존)
--    PAIRS/대원빌딩 + 거리뷰 G1nZ7H:70 · An3_gGb0:95:
--    서측 주도로면(F=W): 그늘 중간 회색 화강석 5층 + 좌측 2/3 청록 띠창 + 우측 1/3 3연 좁은 세로창(실측!) +
--    1층 암회색 벽돌 기단·정방 창 3개 + '경북요양병원' 크림 간판 + 청록 '진료안내' 상세 간판 +
--    통과 유리 로비(door=2.0) + 우측 끝 필로티 주차 개구부(독립 화강석 모서리 기둥!).
-- ============================================================================
StandaloneBuildings["대원빌딩"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 17.6
	local stone: Dress.Look = { color = rgb(156, 156, 158), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(68, 70, 74), family = "tile_dark" }
	local creamFascia = rgb(206, 204, 196)
	local clinicBlue = rgb(28, 108, 148)
	local darkGreen = rgb(34, 78, 52)
	local frameCol = rgb(48, 56, 64)

	-- facing="north", W=21.4 -> ShopFloor u∈[-1.3, 10.7], center=4.7 -> doorAt=2.0 (|2.0-4.7|=2.7>=2.4)
	local b, hasShop, _r0, _r1, door = openGround(model, 2.0, fl1, darkBrick)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.box(F, "RoofCoping", 0, totalH + 0.16, -b.D / 2, b.W + 0.18, 0.32, b.D + 0.18, darkBrick)

	-- 1층 서측 주도로면(F=W): door=2.0 통과 병원 로비 개방 + 좌측 암회색 벽돌 정방창 3개 + 우측 필로티 주차 개구부
	if hasShop then
		Dress.wall(F, "Front1F", -h, h, 0, fl1, 0.14, darkBrick, {
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
			{ u0 = door + 0.95, u1 = 5.4, v0 = 0.18, v1 = 2.52 },
		})
		glazing(F, door + 0.95, 5.4, 0.18, 2.52, 2, frameCol, GLASS_DARK, false)
	end
	doorPortal(F, door, 2.52, frameCol, rgb(46, 52, 58))
	-- 좌측 암회색 벽돌 위 정방 창 3개(An3_gGb0:95 실측!)
	for _, wu in { -8.6, -5.6, -2.6 } do
		glassStrip(F, wu - 0.92, wu + 0.92, 1.15, 2.48, 2, frameCol, GLASS_DARK, 0.145, true)
	end
	-- 우측 끝(+6.6..+10.06) 입체 필로티 주차 개구부 + 독립 화강석 모서리 기둥(PAIRS/대원빌딩 실측!)
	local garZ = if hasShop then 0.16 else 0.05
	Dress.box(F, "ParkingVoid", 8.33, 1.48, garZ, 3.46, 2.96, 0.06, {
		color = rgb(26, 28, 32),
		material = CONCRETE,
	})
	Dress.box(F, "ParkingPierL", 6.32, 1.5, 0.22, 0.56, 3.0, 0.28, stone, true)
	Dress.box(F, "ParkingPierR", h - 0.32, 1.5, 0.22, 0.64, 3.0, 0.28, stone, true)

	-- 1층 크림 '경북요양병원' + 청록 '진료안내' 상세 간판(PAIRS/대원빌딩 실측, 전화번호·보안 표지 제외)
	framedSign(
		F,
		"HospitalMainCase",
		-3.85,
		3.24,
		0.18,
		11.3,
		0.96,
		0.16,
		rgb(144, 142, 136),
		creamFascia,
		{
			{ text = "경북요양병원", color = darkGreen, sx = 0.88, sy = 0.78, thick = 0.036 },
		},
		{ lit = true }
	)
	framedSign(
		F,
		"HospitalInfoCase",
		4.35,
		3.24,
		0.18,
		4.6,
		0.96,
		0.16,
		rgb(24, 88, 122),
		clinicBlue,
		{
			{
				text = "진\n료\n안\n내",
				color = rgb(216, 244, 198),
				x = 0.09,
				sx = 0.14,
				sy = 0.86,
				thick = 0.018,
			},
			{
				text = "노인성 질환 전문 병원\n치매 / 중풍(뇌졸중) / 물리치료\n24시간 간병인이 돌보는 병원",
				color = WHITE,
				x = 0.56,
				sx = 0.78,
				sy = 0.84,
			},
		},
		{ lit = true }
	)

	-- 북측 측면 도로(L=N, An3_gGb0:95 실측): 북서 모서리 청색 유리 계단탑 + 1층 창·간판 + 상층 띠창
	local sideW = if hasShop then 0.12 else 0
	curtainWall(
		L,
		"NorthStairCW",
		b.D / 2 - 4.2,
		b.D / 2 - 0.6,
		3.9,
		totalH - 0.4,
		2,
		4,
		frameCol,
		GLASS_BLUE,
		0.04
	)
	glassStrip(L, -b.D / 2 + 1.2, b.D / 2 - 4.6, 1.05, 2.55, 4, frameCol, GLASS_DARK, sideW)
	framedSign(
		L,
		"HospitalNorthCase",
		-1.6,
		3.24,
		0.18,
		11.2,
		0.94,
		0.16,
		rgb(144, 142, 136),
		creamFascia,
		{
			{ text = "경북요양병원", color = darkGreen, sx = 0.88, sy = 0.78, thick = 0.036 },
		},
		{ lit = true }
	)
	Dress.sign(L, 6.4, 3.24, 0.25, 4.4, 0.94, clinicBlue, {
		{ text = "노인성 질환 전문 병원", color = WHITE, sx = 0.9, sy = 0.58 },
	}, { lit = true })
	-- 5층 북서 코너 파란 대형 현수막(G1nZ7H:70 실측)
	Dress.sign(F, -h + 3.2, 15.6, 0.14, 5.8, 1.2, rgb(32, 96, 168), {
		{ text = "경북요양병원", color = WHITE, sx = 0.9, sy = 0.72, thick = 0.03 },
	}, { lit = true })

	-- 2~5층: 서측(F) 좌 2/3 청록 띠창 + 우 1/3 3연 좁은 세로창(PAIRS/대원빌딩 실측!), 타 면 띠창
	for fl = 2, 5 do
		local vy = fl1 + (fl - 2) * 3.35 + 1.85
		glassStrip(F, -h + 0.6, 4.9, vy - 0.82, vy + 0.82, 5, frameCol, GLASS_BLUE)
		for k = 0, 2 do
			local su = 6.2 + k * 1.48
			glassStrip(F, su - 0.34, su + 0.34, vy - 0.82, vy + 0.82, 1, frameCol, GLASS_BLUE)
		end
		glassStrip(L, -b.D / 2 + 1.0, b.D / 2 - 4.8, vy - 0.82, vy + 0.82, 4, frameCol, GLASS_BLUE)
		glassStrip(R, -b.D / 2 + 1.2, b.D / 2 - 1.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_DARK)
		glassStrip(B, -h + 1.2, h - 1.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_DARK)
	end
	downpipe(F, -h + 0.18, 0.1, totalH - 0.1, 0.16)
	downpipe(R, -b.D / 2 + 0.25, 0.1, totalH - 0.1, 0.16)
	acUnit(R, 0, 4.8, 0.02, true)
	roofGear(b, totalH, stone, -3.5)
end

-- ============================================================================
-- 4) 정우빌딩 (vw-395-011867, 25.3×17.9 5F, F=W R=S L=N B=E, ShopFloor cafe 보존)
--    PAIRS/정우빌딩 + 거리뷰 hDwjHh:356 · 0yDWRr:85:
--    서측(F=W): 좌측(북, ShopFloor door=-4.2) 그늘 회백 석재 '문구·사무용품 / 드림디포 Dream depot' +
--    우측(남, R=S 남서 코너 연동) 1층 짙은 녹색 패널 + 검은 가로 띠 위 붉은 3D 'COFFEE BERRY' +
--    청록 어닝 + 실제 열린 목재 테라스 데크·조명 기둥·야외 테이블·의자·화이트 타일 테이크아웃 카운터 +
--    R 'COFFEE & DESSERT' 라이트박스 + 2~5층 코발트블루 커튼월·은색 입체 'ESTHETIA'.
-- ============================================================================
StandaloneBuildings["정우빌딩"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 18.0
	local whiteStone: Dress.Look = { color = rgb(168, 168, 166), family = "granite_panel" }
	local curtainDark: Dress.Look = { color = rgb(32, 68, 108), family = "metal_panel" }
	local cafeGreenLook: Dress.Look = { color = rgb(18, 92, 62), family = "painted_concrete" }
	local awningTeal = rgb(16, 126, 98)
	local berryRed = rgb(196, 36, 38)
	local depotBlue = rgb(24, 74, 156)
	local frameCol = rgb(34, 54, 78)
	local deckLook: Dress.Look = { color = rgb(88, 56, 36), material = WOOD }
	local postLook: Dress.Look = { color = rgb(34, 36, 40), material = METAL }

	-- facing="south", W=25.3 -> ShopFloor u∈[-12.65, -0.65], center=-6.65 -> doorAt=-4.2 (|-4.2+6.65|=2.45)
	local b, hasShop, r0, r1, door = openGround(model, -4.2, fl1, whiteStone, true)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 2~5층 본체 + 파라펫 + 1F/2F 사이 진청색 강조 띠(PAIRS/정우빌딩 실측)
	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, whiteStone)
	Dress.box(
		F,
		"RoofCoping",
		0,
		totalH + 0.16,
		-b.D / 2,
		b.W + 0.18,
		0.32,
		b.D + 0.18,
		curtainDark
	)
	Dress.box(F, "BlueBandF", 6.1, fl1 + 0.14, 0.15, h + 0.65, 0.28, 0.18, { color = depotBlue })
	Dress.box(R, "BlueBandR", 0, fl1 + 0.14, 0.15, b.D + 0.14, 0.28, 0.18, { color = depotBlue })

	-- 1층 서측면(F=W): 좌측(북 -h..splitU, ShopFloor door=-4.2) 드림디포 + 우측(남 splitU..h) COFFEE BERRY
	local splitU = if hasShop then r1 else -0.65
	frontShopWall(
		F,
		-h,
		splitU,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.4,
		splitU - 0.25,
		0.2,
		2.7,
		whiteStone,
		depotBlue,
		GLASS_BLUE
	)
	doorPortal(F, door, 2.52, depotBlue, rgb(44, 62, 92))
	plinth(F, -h, door - 1.0, 0.36, 0.145)
	-- 드림디포 2분할 간판(0yDWRr:85 실측, 전화번호·URL 제외)
	local dSpan = splitU + h
	local dMidL = -h + dSpan * 0.27
	local dMidR = -h + dSpan * 0.74
	framedSign(
		F,
		"DepotLeftCase",
		dMidL,
		3.24,
		0.18,
		dSpan * 0.44,
		0.92,
		0.18,
		rgb(18, 56, 122),
		depotBlue,
		{
			{
				text = "관공서 / 교육기관 / 기업 납품",
				color = rgb(232, 236, 244),
				y = 0.22,
				sx = 0.9,
				sy = 0.24,
			},
			{
				text = "문구 · 사무용품",
				color = WHITE,
				y = 0.66,
				sx = 0.9,
				sy = 0.56,
				thick = 0.03,
			},
		},
		{ lit = true }
	)
	framedSign(
		F,
		"DepotRightCase",
		dMidR,
		3.24,
		0.18,
		dSpan * 0.44,
		0.92,
		0.18,
		rgb(18, 56, 122),
		depotBlue,
		{
			{ text = "드림디포", color = WHITE, x = 0.38, sx = 0.66, sy = 0.74, thick = 0.032 },
			{ text = "Dream\ndepot", color = rgb(250, 212, 68), x = 0.84, sx = 0.24, sy = 0.62 },
		},
		{ lit = true }
	)
	Dress.sign(F, -h + 2.6, 1.35, 0.22, 3.8, 1.4, rgb(236, 232, 224), {
		{
			text = "문구 · 사무용품\n드림디포",
			color = rgb(44, 64, 108),
			sy = 0.58,
			thick = 0.022,
		},
	})

	-- 1층 남서 코너 COFFEE BERRY(F 우측 + R 서측 10.2m): 짙은 녹색 패널 + 검은 가로 띠 + 붉은 입체 글자 + 청록 어닝 + 열린 목재 테라스!
	Dress.wall(F, "FrontCafe1F", splitU, h, 0, fl1, 0.14, cafeGreenLook)
	glazing(F, splitU + 0.35, h - 0.4, 0.24, 2.7, 5, rgb(24, 48, 38), GLASS_WARM, true, 0.155)
	local cfMid, cfW = (splitU + h) * 0.5, h - splitU
	Dress.box(F, "BerryStripeF", cfMid, 3.26, 0.18, cfW - 0.3, 0.26, 0.08, { color = INK })
	Dress.sign(F, cfMid, 3.26, 0.265, cfW - 0.5, 0.96, nil, {
		{
			text = "COFFEE BERRY",
			color = berryRed,
			sx = 0.94,
			sy = 0.76,
			stroke = rgb(48, 14, 16),
			thick = 0.036,
		},
	}, { lit = true })
	Dress.awning(F, cfMid, 2.78, cfW - 0.6, 0.92, 0.38, awningTeal)
	-- 열린 목재 테라스 데크(F, w=0..0.89m, 남서 코너 R 데크와 정확 직각 결합!) + 용접 검은 기둥 + 야외 테이블·의자
	Dress.box(F, "TerraceDeckF", cfMid + 0.45, 0.07, 0.45, cfW + 0.88, 0.14, 0.88, deckLook, true)
	local tpF: { BasePart } = {}
	for i = 0, 5 do
		local pu = splitU + 0.45 + (cfW - 0.7) * i / 5
		table.insert(tpF, Dress.box(F, "PostP", pu, 0.54, 0.84, 0.07, 0.84, 0.07, postLook))
		Dress.box(
			F,
			"PostLampF",
			pu,
			0.98,
			0.84,
			0.085,
			0.06,
			0.085,
			{ color = rgb(252, 232, 168) }
		)
	end
	local postsF = Dress.weld(tpF, "TerracePostsF", postLook)
	postsF.Parent = F.parent
	for _, tu in { splitU + 2.6, splitU + 6.4, splitU + 9.8 } do
		Dress.box(F, "CafeTableTop", tu, 0.76, 0.52, 0.62, 0.04, 0.62, deckLook)
		Dress.box(F, "CafeTableLeg", tu, 0.44, 0.52, 0.08, 0.62, 0.08, postLook)
	end

	-- 남측 코너면(R=S, -u 가 서측 F=W 와 맞닿는 남서 코너! PAIRS/정우빌딩 실측)
	local cafeSpanR = 10.2
	Dress.wall(R, "SouthCafe1F", -b.D / 2, -b.D / 2 + cafeSpanR, 0, fl1, 0.14, cafeGreenLook)
	Dress.wall(R, "SouthEast1F", -b.D / 2 + cafeSpanR, b.D / 2, 0, fl1, 0.14, whiteStone)
	glazing(
		R,
		-b.D / 2 + 0.45,
		-b.D / 2 + cafeSpanR - 0.45,
		0.88,
		2.7,
		4,
		rgb(24, 48, 38),
		GLASS_WARM,
		true,
		0.155
	)
	-- 남측 화이트 타일 테이크아웃 하단 카운터 + 열린 목재 테라스 데크(R: SW 코너 0.89m 는 TerraceDeckF 와 직각 맞대기 → Z-fighting 0)
	Dress.box(
		R,
		"TakeoutTileR",
		-b.D / 2 + cafeSpanR * 0.5,
		0.48,
		0.165,
		cafeSpanR - 0.8,
		0.76,
		0.04,
		{
			color = rgb(206, 204, 200),
			family = "tile_large",
		}
	)
	local deckRStart = -b.D / 2 + 0.89
	local deckRLen = cafeSpanR - 0.89
	Dress.box(
		R,
		"TerraceDeckR",
		deckRStart + deckRLen * 0.5,
		0.07,
		0.45,
		deckRLen,
		0.14,
		0.88,
		deckLook,
		true
	)
	local tpR: { BasePart } = {}
	for i = 0, 4 do
		local pu = deckRStart + 0.25 + (deckRLen - 0.55) * i / 4
		table.insert(tpR, Dress.box(R, "PostP", pu, 0.54, 0.84, 0.07, 0.84, 0.07, postLook))
		Dress.box(
			R,
			"PostLampR",
			pu,
			0.98,
			0.84,
			0.085,
			0.06,
			0.085,
			{ color = rgb(252, 232, 168) }
		)
	end
	local postsR = Dress.weld(tpR, "TerracePostsR", postLook)
	postsR.Parent = R.parent
	-- 남측 'COFFEE & DESSERT' 라이트박스(PAIRS 실측: 남서 코너 바로 옆!) + 우측 'COFFEE BERRY'
	framedSign(R, "DessertBox", -b.D / 2 + 1.25, 3.26, 0.2, 1.55, 1.06, 0.18, INK, WHITE, {
		{ text = "COFFEE\n&amp;\nDESSERT", color = INK, sx = 0.86, sy = 0.84, thick = 0.022 },
	}, { lit = true, metalCase = true })
	local rMid = -b.D / 2 + 6.1
	Dress.box(R, "BerryStripeR", rMid, 3.26, 0.18, 6.6, 0.26, 0.08, { color = INK })
	Dress.sign(R, rMid, 3.26, 0.265, 6.4, 0.96, nil, {
		{
			text = "COFFEE BERRY",
			color = berryRed,
			sx = 0.92,
			sy = 0.76,
			stroke = rgb(48, 14, 16),
			thick = 0.036,
		},
	}, { lit = true })
	Dress.awning(R, -b.D / 2 + cafeSpanR * 0.5, 2.78, cafeSpanR - 0.6, 0.92, 0.38, awningTeal)

	-- 2~5층 남서 코너 코발트블루 커튼월(용접 멀리언) + 은색 입체 'ESTHETIA'(전화번호·로고 제외) + 북측 석재 띠창
	curtainWall(
		F,
		"CornerCWF",
		-0.5,
		h - 0.1,
		fl1 + 0.3,
		totalH - 0.25,
		5,
		4,
		frameCol,
		GLASS_BLUE,
		0.04
	)
	curtainWall(
		R,
		"CornerCWR",
		-b.D / 2 + 0.1,
		b.D / 2 - 0.35,
		fl1 + 0.3,
		totalH - 0.25,
		6,
		4,
		frameCol,
		GLASS_BLUE,
		0.04
	)
	for fl = 2, 5 do
		local vy = fl1 + (fl - 2) * 3.45 + 1.85
		glassStrip(F, -h + 0.8, -1.1, vy - 0.9, vy + 0.9, 3, frameCol, GLASS_BLUE)
		glassStrip(L, -b.D / 2 + 1.0, b.D / 2 - 1.0, vy - 0.85, vy + 0.85, 3, frameCol, GLASS_DARK)
		glassStrip(B, -h + 1.0, h - 1.0, vy - 0.85, vy + 0.85, 3, frameCol, GLASS_DARK)
	end
	Dress.sign(F, 6.2, 5.2, 0.2, 8.2, 0.92, nil, {
		{
			text = "ESTHETIA",
			color = rgb(236, 240, 244),
			sx = 0.9,
			sy = 0.8,
			stroke = INK,
			thick = 0.032,
		},
	}, { lit = true })
	Dress.sign(R, -2.8, 5.2, 0.2, 8.2, 0.92, nil, {
		{
			text = "ESTHETIA",
			color = rgb(236, 240, 244),
			sx = 0.9,
			sy = 0.8,
			stroke = INK,
			thick = 0.032,
		},
	}, { lit = true })
	downpipe(F, -h + 0.18, 0.1, totalH - 0.1, 0.16)
	downpipe(L, b.D / 2 - 0.25, 0.1, totalH - 0.1, 0.16)
	acUnit(B, 3.0, 0.28, 0.06, false)
	roofGear(b, totalH, whiteStone, -5.0)
end

-- ============================================================================
-- 5) 근린생활시설 (vw-219-015332, 46.2×10.1, F=S R=E L=W B=N, noSign=true)
--    거리뷰 OC6Aw3:355·a0-29L:355·0CQfLM:340·572TSc:266:
--    현진에버빌 1차 강남5길 변 2층 적갈·황토 벽돌 8점포 상가 + 박공 지붕 + 중앙 돌출 2.5층 박공 계단탑!
--    서→동 실측 점포: 도깨비 숯불구이·까츄크림·현진세탁·Hair. 정유/DAYLONG COFFEE·현진 음악학원·
--    탁구클럽·야돈축산·현진마트 + 2F 음악학원·Hair. 정유·이룸 어학원 + 동측 박공·돌출 간판.
-- ============================================================================
StandaloneBuildings["근린생활시설"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.8
	local brickWarm: Dress.Look = { color = rgb(146, 108, 84), family = "brick_beige" }
	local roofBrown: Dress.Look = { color = rgb(78, 56, 46), family = "roof_tile" }
	local frameCol = rgb(52, 48, 44)

	-- 2층 본체 + 동서 방향 박공지붕(572TSc:266 동측 박공 실측!) + 중앙 교차 2.5층 박공 계단탑(a0-29L:355)
	Dress.mass(F, "ArcadeCore", -h, h, 0, wallH, 0, b.D, brickWarm)
	Dress.gable(R, "EastWingGable", wallH, b.D, 1.85, 0.24, brickWarm)
	Dress.gable(L, "WestWingGable", wallH, b.D, 1.85, 0.24, brickWarm)
	Dress.pitched(R, b.D, b.W, wallH, 1.85, 0.2, roofBrown)

	local towerW = 7.2
	Dress.mass(F, "CenterTower", -towerW / 2, towerW / 2, 0, wallH + 0.65, -0.35, b.D, brickWarm)
	local towerFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, 0.35) * SPM),
		width = towerW,
		parent = F.parent,
	}
	Dress.gable(towerFace, "TowerGableF", wallH + 0.65, towerW, 2.05, 0.24, brickWarm)
	Dress.gable(B, "TowerGableB", wallH + 0.65, towerW, 2.05, 0.24, brickWarm)
	Dress.pitched(towerFace, towerW, b.D + 0.35, wallH + 0.65, 2.05, 0.22, roofBrown)
	recessedDoor(towerFace, "TowerLobby", 0, 0.04, 2.4, 2.48, frameCol, GLASS_DARK, 0.04)
	curtainWall(
		towerFace,
		"TowerCW",
		-2.2,
		2.2,
		3.85,
		wallH + 0.45,
		3,
		4,
		frameCol,
		GLASS_DARK,
		0.04
	)
	Dress.sign(towerFace, 1.25, 5.2, 0.14, 1.15, 2.1, WHITE, {
		{ text = "이\n룸\n어\n학\n원", color = rgb(78, 52, 42), sy = 0.88, thick = 0.02 },
	}, { lit = false })

	-- 1층·2층 정면 유리(F=S, 강남5길 변) + 점포 기둥 분할
	glazing(F, -h + 0.5, -towerW / 2 - 0.35, 0.14, 2.62, 8, frameCol, GLASS_DARK, true, 0.05)
	glazing(F, towerW / 2 + 0.35, h - 0.5, 0.14, 2.62, 7, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(F, -h + 0.8, -towerW / 2 - 0.5, 4.15, 6.05, 6, frameCol, GLASS_BLUE)
	glassStrip(F, towerW / 2 + 0.5, h - 0.8, 4.15, 6.05, 6, frameCol, GLASS_BLUE)
	for _, pu in { -18.05, -13.25, -8.45, 9.65, 16.25 } do
		Dress.box(F, "BayPier", pu, 1.4, 0.1, 0.24, 2.8, 0.14, brickWarm)
	end

	-- 1층 서(-u) → 동(+u) 8개 실측 점포 간판 + 어닝(OC6Aw3·a0-29L·0CQfLM·572TSc 실측, 전화번호·로고 0건)
	-- 1) 도깨비 숯불구이 (-22.8..-18.1)
	Dress.sign(F, -20.45, 3.16, 0.14, 4.6, 0.84, rgb(42, 38, 36), {
		{
			text = "도깨비 숯불구이",
			color = rgb(246, 236, 214),
			sx = 0.92,
			sy = 0.68,
			thick = 0.026,
		},
	}, { lit = true })
	Dress.awning(F, -20.45, 2.7, 4.4, 0.62, 0.3, rgb(138, 32, 38))
	-- 2) 까츄크림 (-18.0..-13.3)
	Dress.sign(F, -15.65, 3.16, 0.14, 4.6, 0.84, rgb(34, 88, 178), {
		{
			text = "까츄크림",
			color = rgb(252, 216, 48),
			sx = 0.86,
			sy = 0.76,
			stroke = rgb(212, 62, 34),
			thick = 0.03,
		},
	}, { lit = true })
	Dress.awning(F, -15.65, 2.7, 4.4, 0.62, 0.3, rgb(28, 76, 158))
	-- 3) 현진세탁 (-13.2..-8.5)
	Dress.sign(F, -10.85, 3.16, 0.14, 4.6, 0.84, rgb(28, 114, 114), {
		{ text = "현진세탁", color = rgb(248, 226, 62), sx = 0.88, sy = 0.76, thick = 0.03 },
	}, { lit = true })
	Dress.awning(F, -10.85, 2.7, 4.4, 0.62, 0.3, rgb(24, 98, 98))
	-- 4) Hair. 정유 + DAYLONG COFFEE (-8.4..-3.8)
	Dress.sign(F, -6.1, 3.38, 0.14, 4.5, 0.44, rgb(238, 240, 244), {
		{ text = "Hair. 정유", color = rgb(40, 56, 92), sx = 0.86, sy = 0.76, thick = 0.022 },
	}, { lit = true })
	Dress.sign(F, -6.1, 2.9, 0.14, 4.5, 0.44, rgb(34, 38, 44), {
		{ text = "DAYLONG COFFEE", color = WHITE, sx = 0.9, sy = 0.68 },
	}, { lit = true })
	-- 5) 중앙 타워: 현진 음악학원
	Dress.sign(towerFace, 0, 3.16, 0.14, 6.4, 0.84, rgb(174, 170, 196), {
		{ text = "현진 음악학원", color = WHITE, sx = 0.88, sy = 0.72, thick = 0.028 },
	}, { lit = true })
	-- 6) 탁구클럽 (+3.8..+9.6)
	Dress.sign(F, 6.7, 3.16, 0.14, 5.6, 0.84, rgb(240, 238, 232), {
		{ text = "탁구클럽", color = rgb(36, 62, 108), sx = 0.86, sy = 0.76, thick = 0.03 },
	}, { lit = true })
	-- 7) 야돈축산 (+9.7..+16.2)
	Dress.sign(F, 12.95, 3.16, 0.14, 6.3, 0.84, rgb(56, 36, 32), {
		{
			text = "야돈축산",
			color = rgb(244, 194, 72),
			sx = 0.84,
			sy = 0.76,
			stroke = rgb(168, 38, 34),
			thick = 0.03,
		},
	}, { lit = true })
	-- 8) 현진마트 (+16.3..+22.8)
	Dress.sign(F, 19.55, 3.16, 0.14, 6.3, 0.84, rgb(34, 118, 66), {
		{ text = "현진마트", color = rgb(252, 232, 76), sx = 0.86, sy = 0.76, thick = 0.03 },
	}, { lit = true })
	Dress.awning(F, 19.55, 2.7, 5.8, 0.62, 0.3, rgb(28, 102, 58))

	-- 2층 창문 학원·미용실 표기(OC6Aw3·a0-29L·0CQfLM·572TSc 실측!)
	Dress.sign(F, -19.8, 5.1, 0.16, 4.4, 1.35, WHITE, {
		{
			text = "음악학원",
			color = rgb(32, 68, 136),
			y = 0.38,
			sx = 0.88,
			sy = 0.56,
			thick = 0.026,
		},
		{ text = "피아노 · 바이올린", color = INK, y = 0.78, sx = 0.88, sy = 0.24 },
	}, { lit = false })
	Dress.sign(F, -8.2, 5.1, 0.16, 4.2, 1.2, rgb(238, 240, 244), {
		{ text = "Hair. 정유", color = rgb(44, 58, 92), sx = 0.88, sy = 0.62, thick = 0.024 },
	}, { lit = false })
	Dress.sign(F, 9.2, 5.1, 0.16, 5.8, 1.2, WHITE, {
		{ text = "이룸 어학원", color = rgb(78, 52, 42), sx = 0.9, sy = 0.66, thick = 0.026 },
	}, { lit = false })
	Dress.sign(F, 18.8, 5.1, 0.16, 5.8, 1.2, WHITE, {
		{ text = "이룸 어학원", color = rgb(78, 52, 42), sx = 0.9, sy = 0.66, thick = 0.026 },
	}, { lit = false })
	Dress.blade(F, h - 0.3, 4.9, 0.62, 2.4, WHITE, {
		{ text = "이\n룸\n어\n학\n원", color = rgb(78, 52, 42), sy = 0.86, thick = 0.022 },
	})

	-- 동측 박공면(R=E, 572TSc:266 실측: 이룸 어학원 박공·2층 창 표기) + 후면·서측
	glassStrip(R, -3.6, 3.6, 4.2, 5.95, 3, frameCol, GLASS_BLUE)
	Dress.sign(R, 0, 5.1, 0.16, 4.2, 1.0, WHITE, {
		{ text = "이룸 어학원", color = rgb(78, 52, 42), sx = 0.9, sy = 0.68, thick = 0.024 },
	}, { lit = false })
	Dress.sign(R, 0, 7.55, 0.14, 2.1, 1.15, WHITE, {
		{ text = "이룸\n어학원", color = rgb(78, 52, 42), sx = 0.86, sy = 0.8, thick = 0.024 },
	}, { lit = false })
	glassStrip(B, -h + 2.0, h - 2.0, 4.2, 5.9, 8, frameCol, GLASS_DARK)
	glassStrip(L, -3.4, 3.4, 4.2, 5.9, 3, frameCol, GLASS_DARK)
	downpipe(F, -h + 0.18, 0.1, wallH - 0.1, 0.12)
	downpipe(F, h - 0.18, 0.1, wallH - 0.1, 0.12)
	acUnit(B, -6.0, 0.28, 0.06, false)
	acUnit(B, 6.0, 0.28, 0.06, false)
end

-- ============================================================================
-- 6) 석미한아름상가동 (vw-225-014319, 26.8×16.2, F=S R=E L=W B=N, noSign=true)
--    거리뷰 0cRVCr:195·DuPXpe:310:
--    그늘 황토베이지 벽돌 3층 + 3F '용인대 천하무적 태권도'(청·적 타일 글자 실측!) +
--    2F '태후사랑 미용실' 자주색·'하이 수학' 창문 타일 + 1F 'CU'(보라 어닝)·'정상회타운'·'사랑약국' +
--    동측(R=E) 1F '헤어윤'·'희망미술' + 2F 창문 표기 + 옥상 옥탑·물탱크.
-- ============================================================================
StandaloneBuildings["석미한아름상가동"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local totalH = 10.4
	local brickLook: Dress.Look = { color = rgb(154, 132, 106), family = "brick_beige" }
	local roofBrown: Dress.Look = { color = rgb(68, 54, 48), family = "slate_stone" }
	local purple = rgb(96, 48, 148)
	local lime = rgb(146, 206, 58)
	local frameCol = rgb(48, 50, 54)

	Dress.mass(F, "ShopBlock3F", -h, h, 0, totalH, 0, b.D, brickLook)
	Dress.box(F, "RoofBand", 0, totalH + 0.22, -b.D / 2, b.W + 0.18, 0.44, b.D + 0.18, roofBrown)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.36, 0.04)
	end

	-- 북측 주도로면(B=N, 강남5길 — 0cRVCr:195 실측!)
	glazing(B, -h + 0.6, h - 0.6, 0.14, 2.75, 8, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(B, -h + 0.7, h - 0.7, 4.25, 6.1, 8, frameCol, GLASS_BLUE)
	glassStrip(B, -h + 0.7, h - 0.7, 7.65, 9.45, 8, frameCol, GLASS_BLUE)

	-- 1F: CU(보라+라임+보라 어닝) · 정상회타운 · 사랑약국(전화번호 제외)
	Dress.box(B, "CUCase", -6.2, 3.26, 0.12, 11.4, 0.9, 0.16, { color = purple })
	Dress.box(B, "CULime", -5.2, 3.08, 0.21, 9.0, 0.24, 0.04, { color = lime })
	Dress.sign(B, -10.2, 3.28, 0.24, 2.8, 0.78, purple, {
		{ text = "CU", color = WHITE, sx = 0.86, sy = 0.78, stroke = lime, thick = 0.032 },
	}, { lit = true })
	Dress.awning(B, -6.2, 2.74, 11.0, 0.65, 0.3, purple)
	framedSign(B, "FishCase", 4.1, 3.26, 0.12, 7.2, 0.88, 0.16, rgb(22, 36, 74), rgb(28, 44, 88), {
		{ text = "정상회타운", color = WHITE, sx = 0.88, sy = 0.72, thick = 0.03 },
	}, { lit = true, lamps = 2 })
	framedSign(
		B,
		"PharmCase",
		10.6,
		3.26,
		0.12,
		4.6,
		0.88,
		0.16,
		rgb(188, 192, 190),
		rgb(242, 244, 242),
		{
			{ text = "사랑약국", color = rgb(24, 102, 62), sx = 0.88, sy = 0.72, thick = 0.03 },
		},
		{ lit = true }
	)

	-- 2F: 태후사랑 미용실(자주색) · 하이 수학(창문 4칸 글자)
	framedSign(
		B,
		"Hair2FCase",
		-4.8,
		6.66,
		0.12,
		12.8,
		0.88,
		0.16,
		rgb(96, 24, 34),
		rgb(124, 32, 42),
		{
			{ text = "태후사랑 미용실", color = WHITE, sx = 0.86, sy = 0.72, thick = 0.03 },
		},
		{ lit = true, lamps = 3 }
	)
	Dress.sign(B, 7.1, 5.2, 0.16, 9.8, 1.4, rgb(224, 226, 224), {
		{
			text = "하  이  수  학",
			color = rgb(32, 58, 108),
			sx = 0.92,
			sy = 0.68,
			thick = 0.03,
		},
	}, { lit = false })

	-- 3F: 용인대 천하무적 태권도(0cRVCr:195 실측 8글자 청·적 타일 + 상단 간판!)
	Dress.sign(B, 0, 8.55, 0.16, 22.8, 1.38, rgb(42, 46, 52), {
		{
			text = '<font color="#5488D8">용 인 대</font> <font color="#D84646">천 하 무 적</font> <font color="#5488D8">태 권 도</font>',
			color = WHITE,
			sx = 0.96,
			sy = 0.74,
			thick = 0.032,
		},
	}, { lit = true })

	-- 동측 진입로면(R=E, DuPXpe:310 실측: 1F 좌 헤어윤 · 우 희망미술, 2F 창문 표기)
	glazing(R, -b.D / 2 + 0.7, b.D / 2 - 0.7, 0.14, 2.75, 5, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(R, -b.D / 2 + 0.8, b.D / 2 - 0.8, 4.25, 6.05, 5, frameCol, GLASS_BLUE)
	glassStrip(R, -b.D / 2 + 0.8, b.D / 2 - 0.8, 7.65, 9.4, 5, frameCol, GLASS_BLUE)
	Dress.sign(R, -3.6, 3.25, 0.14, 6.2, 0.86, rgb(146, 38, 66), {
		{ text = "헤어윤", color = WHITE, sx = 0.82, sy = 0.74, thick = 0.03 },
	}, { lit = true })
	Dress.sign(R, 3.6, 3.25, 0.14, 6.6, 0.86, rgb(240, 244, 238), {
		{ text = "희망미술", color = rgb(36, 102, 66), sx = 0.84, sy = 0.74, thick = 0.03 },
	}, { lit = true })
	Dress.sign(R, 0, 5.15, 0.16, 11.4, 1.25, rgb(224, 226, 224), {
		{
			text = "하  이  수  학",
			color = rgb(32, 58, 108),
			sx = 0.88,
			sy = 0.64,
			thick = 0.026,
		},
	}, { lit = false })

	-- 남측(F=S, 단지 안쪽) · 서측(L=W) + 배수관 + 실외기 + 옥탑·물탱크
	for _, flY in { 1.5, 5.1, 8.5 } do
		glassStrip(F, -h + 1.2, h - 1.2, flY - 0.8, flY + 0.8, 4, frameCol, GLASS_DARK)
		glassStrip(L, -b.D / 2 + 1.2, b.D / 2 - 1.2, flY - 0.8, flY + 0.8, 3, frameCol, GLASS_DARK)
	end
	downpipe(B, -h + 0.2, 0.1, totalH - 0.1, 0.14)
	downpipe(B, h - 0.2, 0.1, totalH - 0.1, 0.14)
	acUnit(F, -4.5, 0.28, 0.06, false)
	acUnit(F, 4.5, 0.28, 0.06, false)
	roofGear(b, totalH, brickLook, -5.2)
end

-- ============================================================================
-- 7-8) 석미한아름아파트관리동 ×2 (vw-221-050512 한옥 육각정자, vw-224-047326 관리사무소)
-- ============================================================================
local function dressSeokmiPavilion(model: Model)
	-- vw-221-050512 (-37.9, -16.8, 5.5×5.3): 거리뷰 DONY7g:75 전통 한옥 목조 육각정자!
	-- 6각 원목 기둥 + 주춧돌 + 마루 데크 + '신발을 벗고 올라가세요' 명판 + 5면 목재 등받이 난간 +
	-- 곡선 한식 기와 육각 모임지붕 + 중앙 절병통 + 6방향 추녀마루!
	local b = openSolid(model)
	if not b then
		return
	end
	local F = b.front
	local stoneBase: Dress.Look = { color = rgb(154, 152, 148), family = "granite_panel" }
	local woodLook: Dress.Look = { color = rgb(134, 82, 48), family = "wood_slat" }
	local woodDark: Dress.Look = { color = rgb(98, 60, 36), material = WOOD }
	local roofLook: Dress.Look = { color = rgb(68, 74, 82), family = "roof_tile" }
	local rad = math.min(b.W, b.D) * 0.44
	local cz = -b.D * 0.5

	-- 육각 마루판(30°·90°·150° 교차 직사각형 → 정면 +Z 가 평평한 개방 진입면!) + 6개 주춧돌·원목 기둥
	for k = 0, 2 do
		local a = k * (math.pi / 3) + math.pi / 6
		local deck = Dress.box(
			F,
			"HexDeck_" .. tostring(k),
			0,
			0.44,
			cz,
			rad * 1.732,
			0.22,
			rad * 1.0,
			woodLook,
			true
		)
		deck.CFrame = F.cf * CFrame.new(V(0, 0.44, cz) * SPM) * CFrame.Angles(0, a, 0)
		local plinthBar = Dress.box(
			F,
			"HexBase_" .. tostring(k),
			0,
			0.17,
			cz,
			rad * 1.82,
			0.34,
			rad * 1.05,
			stoneBase,
			true
		)
		plinthBar.CFrame = F.cf * CFrame.new(V(0, 0.17, cz) * SPM) * CFrame.Angles(0, a, 0)
	end
	local railPieces: { BasePart } = {}
	for i = 0, 5 do
		local a = i * (math.pi / 3)
		local px, pz = math.cos(a) * rad * 0.92, cz + math.sin(a) * rad * 0.92
		Dress.box(F, "FootStone", px, 0.18, pz, 0.38, 0.36, 0.38, stoneBase, true)
		local col = Dress.box(F, "PavilionPost", px, 1.72, pz, 2.38, 0.24, 0.24, woodLook, true)
		col.Shape = Enum.PartType.Cylinder
		col.CFrame = F.cf * CFrame.new(V(px, 1.72, pz) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		-- 상단 창방 + 5면 목재 난간(i==1: 60°→120° 평평한 +Z 정면 개방!)
		local a2 = (i + 1) * (math.pi / 3)
		local mx = (px + math.cos(a2) * rad * 0.92) * 0.5
		local mz = (pz + cz + math.sin(a2) * rad * 0.92) * 0.5
		local segLen = rad * 0.94
		local yaw = -math.atan2(math.sin(a2) - math.sin(a), math.cos(a2) - math.cos(a))
		local beam = Dress.box(F, "EaveBeam", mx, 2.82, mz, segLen, 0.22, 0.18, woodDark)
		beam.CFrame = F.cf * CFrame.new(V(mx, 2.82, mz) * SPM) * CFrame.Angles(0, yaw, 0)
		if i ~= 1 then
			local rTop = Dress.box(F, "PavRail", mx, 0.98, mz, segLen, 0.08, 0.12, woodDark)
			rTop.CFrame = F.cf * CFrame.new(V(mx, 0.98, mz) * SPM) * CFrame.Angles(0, yaw, 0)
			table.insert(railPieces, rTop)
			local rMid = Dress.box(F, "PavRail", mx, 0.72, mz, segLen, 0.06, 0.08, woodDark)
			rMid.CFrame = F.cf * CFrame.new(V(mx, 0.72, mz) * SPM) * CFrame.Angles(0, yaw, 0)
			table.insert(railPieces, rMid)
		end
	end
	if #railPieces >= 2 then
		local rWeld = Dress.weld(railPieces, "PavilionRails", woodDark)
		rWeld.Parent = F.parent
	end
	-- 평평한 +Z 정면 마루(z = cz + 0.866r)에 밀착한 안내판(DONY7g:75 실측)
	Dress.sign(F, 0, 0.44, cz + rad * 0.89, 0.85, 0.18, WHITE, {
		{ text = "신발을 벗고 올라가세요", color = INK, sx = 0.92, sy = 0.74 },
	}, { lit = false })

	-- 육각 기와 모임지붕(30°·90°·150° 정렬, 4단 계단식 육각 기와 + 중앙 절병통)
	for tier = 0, 3 do
		local tr = (rad + 0.52) * (1 - tier * 0.22)
		local ty = 3.04 + tier * 0.26
		for k = 0, 2 do
			local rf = Dress.box(
				F,
				"HexRoof_" .. tostring(tier),
				0,
				ty,
				cz,
				tr * 1.732,
				0.26,
				tr * 1.0,
				roofLook,
				tier == 0
			)
			rf.CFrame = F.cf
				* CFrame.new(V(0, ty, cz) * SPM)
				* CFrame.Angles(0, k * (math.pi / 3) + math.pi / 6, 0)
		end
	end
	local finial = Dress.box(F, "RoofFinial", 0, 4.18, cz, 0.48, 0.32, 0.32, roofLook)
	finial.Shape = Enum.PartType.Cylinder
	finial.CFrame = F.cf * CFrame.new(V(0, 4.18, cz) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
end

local function dressSeokmiOffice(model: Model)
	-- vw-224-047326 (-44.5, -1.7, 14.1×10.7 1F): 거리뷰 XlBybi:125·Sx6uFI:25
	-- 그늘 크림베이지 벽돌 관리사무소 + 암갈색 기와 모임지붕·흰 처마 소핏 + 서측 큰 창문·남측 2창·CCTV·배수관
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 3.45
	local brickCream: Dress.Look = { color = rgb(168, 158, 142), family = "brick_beige" }
	local roofBrown: Dress.Look = { color = rgb(72, 48, 42), family = "roof_tile" }
	local frameCol = rgb(48, 46, 44)

	Dress.mass(F, "OfficeCore", -h, h, 0, wallH, 0, b.D, brickCream)
	hanokHippedRoof(F, b.W, b.D, wallH, roofBrown)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.36, 0.04)
	end

	recessedDoor(F, "OfficeEntry", -2.4, 0.04, 1.55, 2.35, frameCol, GLASS_DARK, 0.04)
	Dress.sign(F, -2.4, 2.74, 0.1, 2.7, 0.48, rgb(52, 58, 66), {
		{ text = "관리사무소", color = WHITE, sx = 0.88, sy = 0.76, thick = 0.024 },
	}, { lit = false })
	glassStrip(F, 0.5, 4.2, 1.05, 2.48, 2, frameCol, GLASS_DARK)
	glassStrip(F, 4.8, 6.2, 1.55, 2.48, 1, frameCol, GLASS_DARK)
	glassStrip(B, -h + 1.4, h - 1.4, 1.1, 2.45, 4, frameCol, GLASS_DARK)
	glassStrip(R, -b.D / 2 + 1.4, b.D / 2 - 1.4, 1.1, 2.45, 3, frameCol, GLASS_DARK)
	-- 서측(L=W, XlBybi:125 실측: 큰 세로 창 + 우측 작은 고창)
	glassStrip(L, -2.6, -0.4, 0.7, 2.55, 2, frameCol, GLASS_DARK)
	glassStrip(L, 1.6, 3.0, 1.45, 2.48, 1, frameCol, GLASS_DARK)
	downpipe(F, -h + 0.16, 0.08, wallH, 0.12)
	acUnit(R, 3.2, 0.28, 0.06, false)
end

StandaloneBuildings["석미한아름아파트관리동"] = function(model: Model)
	dispatchSiblings(model, "석미한아름아파트관리동", {
		["vw-221-050512"] = dressSeokmiPavilion,
		["vw-224-047326"] = dressSeokmiOffice,
	})
end

-- ============================================================================
-- 9-10) 현진에버빌 ×2 (vw-212-051900 한옥 경비실, vw-213-049315 2F 관리·작은도서관동)
--       고층 아파트동(vw-211, vw-214..218)은 절대 건드리지 않는다!
-- ============================================================================
local function dressHanokGuardhouse(model: Model, roofCol: Color3, labelText: string?)
	-- 현진에버빌 1차(vw-212) · 3차 중앙(vw-333) 공통 한옥형 경비실(PAIRS/현진에버빌 & 3차 실측!):
	-- 적갈색 벽돌 모서리 기둥·상단 프리즈·기단 + 자갈 문양 석재 패널 + 청록 3칸 관측창 + 한식 기와 우진각 지붕!
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 2.95
	local mosaicStone: Dress.Look = { color = rgb(164, 160, 152), family = "tile_large" }
	local brickTrim: Dress.Look = { color = rgb(104, 70, 58), family = "brick_red" }
	local roofLook: Dress.Look = { color = roofCol, family = "roof_tile" }
	local frameCol = rgb(38, 62, 56)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, mosaicStone)
	for _, f in { F, R, L, B } do
		local fw = f.width
		Dress.box(f, "BrickPlinth", 0, 0.16, 0.04, fw + 0.08, 0.32, 0.08, brickTrim)
		Dress.box(f, "BrickFrieze", 0, wallH - 0.16, 0.04, fw + 0.08, 0.32, 0.08, brickTrim)
		for _, s in { -1, 1 } do
			Dress.box(
				f,
				"CornerPier",
				s * (fw * 0.5 - 0.28),
				wallH * 0.5,
				0.045,
				0.56,
				wallH,
				0.09,
				brickTrim
			)
		end
	end
	hanokHippedRoof(F, b.W, b.D, wallH, roofLook)

	glassStrip(F, -h + 0.95, h - 0.95, 1.05, 2.28, 3, frameCol, GLASS_GREEN, 0.04, true)
	glassStrip(R, -b.D / 2 + 0.95, b.D / 2 - 0.95, 1.05, 2.28, 2, frameCol, GLASS_GREEN, 0.04, true)
	glassStrip(L, -b.D / 2 + 0.95, b.D / 2 - 0.95, 1.05, 2.28, 2, frameCol, GLASS_GREEN, 0.04, true)
	recessedDoor(B, "GuardDoor", 0, 0.04, 1.15, 2.15, frameCol, GLASS_DARK, 0.04)
	if labelText then
		Dress.sign(F, 0, 2.58, 0.1, 1.65, 0.34, nil, {
			{ text = labelText, color = WHITE, sy = 0.84, stroke = INK, thick = 0.02 },
		}, { lit = false })
	end
	downpipe(B, h - 0.18, 0.08, wallH, 0.1)
end

local function dressEverville1Guard(model: Model)
	dressHanokGuardhouse(model, rgb(68, 76, 88), "경비실")
end

local function dressEverville1Community(model: Model)
	-- vw-213-049315 (-41.2, -175.2, 14.9×24.6 2F, F=E R=N L=S B=W):
	-- 거리뷰 0prn0P:5·fs5KaC:305: 그늘 연회색 스타코 2층 + 돌출 녹색 프레임 유리 계단실 베이 +
	-- 포치 위 원형 창 + 2층 '작은도서관 Small Library' 연두 창문 표기 + 색유리 포인트 + 1층 현관·회양목!
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.6
	local stucco: Dress.Look = { color = rgb(168, 168, 164), family = "dryvit" }
	local roofLook: Dress.Look = { color = rgb(64, 68, 72), family = "roof_tile" }
	local greenFrame = rgb(40, 74, 62)

	Dress.mass(F, "CommunityCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.gable(F, "GableF", wallH, b.W, 1.65, 0.24, stucco)
	Dress.gable(B, "GableB", wallH, b.W, 1.65, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH, 1.65, 0.24, roofLook)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.36, 0.04)
	end

	-- 남측 진입면(L=S, 0prn0P:5·fs5KaC:305 실측):
	-- 1) 좌측 콘크리트 돌출 출입 포치 + 상단 원형 창(0prn0P:5!)
	Dress.box(L, "SouthPorch", -7.2, 1.5, 0.32, 3.8, 3.0, 0.64, {
		color = rgb(156, 154, 150),
		family = "painted_concrete",
	}, true)
	recessedDoor(L, "OfficeEntryL", -7.2, 0.04, 1.85, 2.42, greenFrame, GLASS_DARK, 0.64)
	Dress.sign(L, -7.2, 2.74, 0.68, 2.8, 0.44, rgb(44, 72, 58), {
		{ text = "관리사무소", color = WHITE, sx = 0.88, sy = 0.76, thick = 0.022 },
	}, { lit = false })
	local roundF = Dress.box(L, "PorchOculusF", -7.2, 4.95, 0.05, 0.08, 1.38, 1.38, {
		color = greenFrame,
		material = METAL,
	})
	roundF.Shape = Enum.PartType.Cylinder
	roundF.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local roundG = Dress.box(L, "PorchOculusG", -7.2, 4.95, 0.08, 0.06, 1.22, 1.22, {
		color = GLASS_GREEN,
		reflect = 0.22,
	})
	roundG.Shape = Enum.PartType.Cylinder
	roundG.CFrame *= CFrame.Angles(0, math.pi / 2, 0)

	-- 2) 중앙 돌출 2층 녹색 프레임 유리 계단실 베이(0prn0P:5 실측!)
	Dress.box(L, "StairBayBox", -1.1, wallH * 0.5, 0.24, 3.8, wallH - 0.2, 0.48, stucco)
	curtainWall(
		L,
		"StairBayCW",
		-2.85,
		0.65,
		0.45,
		wallH - 0.35,
		2,
		4,
		greenFrame,
		GLASS_GREEN,
		0.48
	)

	-- 3) 우측 1층 현관(녹색 매트) + 회양목 화단 + 2층 '작은도서관 Small Library' 창문(fs5KaC:305 실측!)
	recessedDoor(L, "LibLobby", 8.8, 0.04, 2.4, 2.48, greenFrame, GLASS_GREEN, 0.04)
	Dress.box(L, "LibGreenMat", 8.8, 0.015, 0.68, 2.35, 0.02, 0.66, {
		color = rgb(44, 122, 68),
		material = Enum.Material.Fabric,
	})
	glassStrip(L, 2.0, 6.8, 1.1, 2.48, 3, greenFrame, GLASS_GREEN)
	glassStrip(L, 2.0, b.D / 2 - 1.0, 4.1, 5.8, 5, greenFrame, GLASS_GREEN)
	Dress.sign(L, 7.0, 4.95, 0.16, 6.4, 1.48, rgb(186, 224, 134), {
		{
			text = "작은도서관",
			color = rgb(42, 76, 46),
			y = 0.4,
			sx = 0.88,
			sy = 0.56,
			thick = 0.028,
		},
		{ text = "Small Library", color = rgb(58, 92, 54), y = 0.76, sx = 0.76, sy = 0.24 },
	}, { lit = false })
	-- 색유리 포인트(0prn0P:5 우상단 핑크/그린 창)
	Dress.box(L, "AccentPane1", 2.45, 4.55, 0.15, 0.55, 0.55, 0.02, { color = rgb(196, 98, 126) })
	Dress.box(L, "AccentPane2", 3.05, 4.55, 0.15, 0.55, 0.55, 0.02, { color = rgb(88, 152, 108) })
	for _, su in { 3.4, 5.4, 11.1 } do
		placeFaceShrub(
			L,
			su,
			0.02,
			0.42,
			V(1.35, 0.62, 0.48),
			"boxwood",
			rgb(62, 102, 46),
			"LibShrub"
		)
	end

	-- 동측(F=E) · 북측(R=N) · 서측(B=W)
	glassStrip(F, -h + 1.2, h - 1.2, 1.15, 2.55, 4, greenFrame, GLASS_GREEN)
	glassStrip(F, -h + 1.2, h - 1.2, 4.2, 5.75, 4, greenFrame, GLASS_GREEN)
	glassStrip(R, -b.D / 2 + 1.6, b.D / 2 - 1.6, 4.2, 5.75, 6, greenFrame, GLASS_DARK)
	glassStrip(B, -h + 1.6, h - 1.6, 4.2, 5.75, 4, greenFrame, GLASS_DARK)
	downpipe(L, -b.D / 2 + 0.22, 0.1, wallH, 0.12)
	downpipe(L, b.D / 2 - 0.22, 0.1, wallH, 0.12)
	acUnit(R, -3.5, 0.28, 0.06, false)
end

StandaloneBuildings["현진에버빌"] = function(model: Model)
	dispatchSiblings(model, "현진에버빌", {
		["vw-212-051900"] = dressEverville1Guard,
		["vw-213-049315"] = dressEverville1Community,
	})
end

-- ============================================================================
-- 11) 현진에버빌2차 ×1 (vw-226-051898 경비실 — 아파트동 vw-227..230 절대 비접촉)
--     PAIRS/현진에버빌2차 (_MOF6o:173): 그늘 흰 스타코 + 따뜻한 적갈색 기와 지붕·흰 처마 +
--     넓은 암회색 관측창 + 기단 + 측면 회양목 관목.
-- ============================================================================
local function dressEverville2Guard(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 2.95
	local stucco: Dress.Look = { color = rgb(174, 174, 170), family = "dryvit" }
	local roofLook: Dress.Look = { color = rgb(112, 56, 44), family = "roof_tile" }
	local frameCol = rgb(44, 48, 52)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.gable(F, "GableF", wallH, b.W, 1.15, 0.24, stucco)
	Dress.gable(B, "GableB", wallH, b.W, 1.15, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH, 1.15, 0.3, roofLook)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.32, 0.04)
	end

	glassStrip(F, -1.75, 1.75, 1.05, 2.25, 2, frameCol, GLASS_DARK, 0.04, true)
	glassStrip(R, -1.15, 1.15, 1.05, 2.25, 2, frameCol, GLASS_DARK, 0.04, true)
	glassStrip(L, -1.15, 1.15, 1.05, 2.25, 2, frameCol, GLASS_DARK, 0.04, true)
	recessedDoor(B, "GuardDoor", 0, 0.04, 1.1, 2.12, frameCol, GLASS_DARK, 0.04)
	Dress.sign(F, 0, 2.58, 0.09, 1.75, 0.36, nil, {
		{ text = "경비실", color = rgb(48, 50, 54), sy = 0.84, thick = 0.02 },
	}, { lit = false })
	placeFaceShrub(R, 0, 0.02, 0.36, V(2.4, 0.72, 0.44), "hedge", rgb(62, 98, 46), "GuardHedge")
	downpipe(B, h - 0.16, 0.08, wallH, 0.1)
end

StandaloneBuildings["현진에버빌2차"] = function(model: Model)
	dispatchSiblings(model, "현진에버빌2차", {
		["vw-226-051898"] = dressEverville2Guard,
	})
end

-- ============================================================================
-- 12-15) 현진에버빌3차 ×4 (vw-324 7점포 연도형 상가동 ShopFloor salon 보존,
--        vw-327 2F 관리·탁구/헬스클럽동, vw-328 동측 경비실, vw-333 중앙 한옥 경비실)
--        고층 아파트동(vw-326, vw-329..332, vw-334..336)은 절대 비접촉!
-- ============================================================================
local function dressEverville3Shops(model: Model)
	-- vw-324-015852 (47.6, 116.5, 37.4×8.4 1F, F=N R=W L=E B=S):
	-- 거리뷰 gejxTp:180·skADvk:180·M42_Ea:180·taAruV:180:
	-- 그늘 적갈색 벽돌 1층 연도형 상가 + 암갈색 기와 경사 파라펫 + 동(-u)→서(+u) 7개 실측 점포!
	local fl1 = 3.9
	local brickLook: Dress.Look = { color = rgb(128, 88, 70), family = "brick_red" }
	local roofTile: Dress.Look = { color = rgb(78, 54, 46), family = "roof_tile" }
	local awningGreen = rgb(24, 108, 74)
	local awningNavy = rgb(24, 44, 62)
	local frameCol = rgb(44, 40, 38)

	-- facing="north", W=37.4 -> ShopFloor u∈[6.7, 18.7], center=12.7 -> doorAt=15.4 (|15.4-12.7|=2.7)
	local b, hasShop, r0, r1, door = openGround(model, 15.4, fl1, brickLook)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	frontShopWall(
		F,
		-h,
		h,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.5,
		h - 0.4,
		0.15,
		2.55,
		brickLook,
		frameCol,
		GLASS_DARK
	)
	doorPortal(F, door, 2.52, frameCol, rgb(48, 50, 54))
	-- 점포 경계 벽돌 기둥
	for _, pu in { -13.45, -8.35, -3.25, 1.85, 6.95, 12.05 } do
		Dress.box(F, "ShopPier", pu, 1.4, 0.16, 0.24, 2.75, 0.12, brickLook)
	end

	-- 상단 암갈색 기와 경사 파라펫
	Dress.box(F, "RoofSlab", 0, fl1 + 0.14, -b.D / 2, b.W + 0.12, 0.28, b.D + 0.12, roofTile)
	local mansard =
		Dress.box(F, "MansardCoping", 0, fl1 + 0.48, 0.08, b.W + 0.16, 0.68, 0.36, roofTile)
	mansard.CFrame *= CFrame.Angles(math.rad(-22), 0, 0)

	-- 동(-u) → 서(+u) 7개 실측 점포 간판·유리표기·돌출간판·어닝 (전화번호·로고 0건)
	-- 1) 라임 (-18.5..-13.5, gejxTp:180)
	framedSign(
		F,
		"ShopCase1",
		-16.0,
		3.22,
		0.18,
		4.85,
		0.86,
		0.16,
		rgb(24, 24, 28),
		rgb(30, 30, 34),
		{
			{
				text = "Hair beauty salon",
				color = rgb(192, 196, 200),
				x = 0.28,
				sx = 0.48,
				sy = 0.24,
			},
			{
				text = "라임",
				color = rgb(222, 82, 148),
				x = 0.74,
				sx = 0.44,
				sy = 0.76,
				thick = 0.032,
			},
		},
		{ lit = true, lamps = 2 }
	)
	Dress.sign(F, -16.0, 1.62, 0.22, 2.6, 0.76, nil, {
		{ text = "Lime\nHair Salon", color = rgb(224, 232, 224), sy = 0.76 },
	}, { lit = false })
	-- 2) 백양세탁소 (-13.4..-8.4, gejxTp:180)
	Dress.sign(F, -10.9, 3.22, 0.22, 4.85, 0.84, rgb(238, 234, 224), {
		{ text = "백양세탁소", color = rgb(38, 68, 108), sx = 0.88, sy = 0.74, thick = 0.03 },
	}, { lit = true })
	Dress.awning(F, -10.9, 2.74, 4.7, 0.64, 0.3, awningGreen)
	Dress.sign(F, -10.9, 0.72, 0.255, 3.8, 0.78, rgb(226, 224, 218), {
		{ text = "백양세탁소", color = rgb(72, 76, 82), sy = 0.56 },
	}, { lit = false })
	-- 3) GAMJA (-8.3..-3.3, skADvk:180)
	framedSign(
		F,
		"ShopCase3",
		-5.8,
		3.22,
		0.18,
		4.85,
		0.86,
		0.16,
		rgb(196, 194, 188),
		rgb(234, 232, 226),
		{
			{ text = "GAMJA", color = rgb(48, 50, 56), sx = 0.76, sy = 0.72, thick = 0.028 },
			{
				text = "정하동 옷집",
				color = rgb(86, 84, 80),
				x = 0.82,
				y = 0.82,
				sx = 0.3,
				sy = 0.18,
			},
		},
		{ lit = true }
	)
	-- 4) Dress shop 8月 (-3.2..+1.7, skADvk:180)
	framedSign(
		F,
		"ShopCase4",
		-0.75,
		3.22,
		0.18,
		4.75,
		0.86,
		0.16,
		rgb(24, 38, 72),
		rgb(30, 46, 84),
		{
			{ text = "Dress shop", color = rgb(216, 222, 234), y = 0.22, sx = 0.6, sy = 0.24 },
			{ text = "8月", color = WHITE, y = 0.64, sx = 0.56, sy = 0.62, thick = 0.03 },
		},
		{ lit = true }
	)
	Dress.awning(F, -0.75, 2.74, 4.65, 0.58, 0.28, awningNavy)
	-- 5) 빨간 떡보끼 (+2.0..+6.9, M42_Ea:180) + 경계 기둥(u=1.85) 세로 돌출 간판(ShopCase4/5 와 비겹침!)
	framedSign(
		F,
		"ShopCase5",
		4.45,
		3.22,
		0.18,
		4.75,
		0.86,
		0.16,
		rgb(164, 38, 28),
		rgb(204, 52, 34),
		{
			{
				text = "빨간 떡보끼",
				color = rgb(252, 232, 84),
				sx = 0.88,
				sy = 0.74,
				stroke = rgb(98, 22, 18),
				thick = 0.032,
			},
		},
		{ lit = true }
	)
	Dress.sign(F, 4.45, 2.08, 0.255, 4.4, 0.48, rgb(236, 230, 220), {
		{
			text = "김밥  ·  떡볶이  ·  순대",
			color = rgb(168, 36, 32),
			sx = 0.9,
			sy = 0.7,
		},
	}, { lit = false })
	Dress.blade(F, 1.85, 3.55, 0.52, 1.25, WHITE, {
		{ text = "빨간\n떡보끼", color = rgb(196, 42, 34), sy = 0.82, thick = 0.022 },
	})
	-- 6) 안동 푸른한우 (+7.0..+12.0, M42_Ea·taAruV:180) + 우측 세로 돌출 간판
	framedSign(
		F,
		"ShopCase6",
		9.5,
		3.22,
		0.18,
		4.85,
		0.86,
		0.16,
		rgb(26, 26, 30),
		rgb(34, 34, 38),
		{
			{ text = "안\n동", color = rgb(206, 204, 198), x = 0.12, sx = 0.14, sy = 0.64 },
			{ text = "푸른한우", color = WHITE, x = 0.56, sx = 0.74, sy = 0.76, thick = 0.034 },
		},
		{ lit = true, lamps = 2 }
	)
	Dress.blade(F, 12.05, 3.65, 0.56, 1.55, rgb(34, 34, 38), {
		{ text = "안동\n푸른\n한우", color = WHITE, sy = 0.86, thick = 0.022 },
	})
	-- 7) 코사마트 나들가게 (+12.1..+18.5, taAruV:180, 워크어블 출입구 door=15.4)
	framedSign(
		F,
		"ShopCase7",
		15.3,
		3.22,
		0.18,
		6.2,
		0.86,
		0.16,
		rgb(198, 198, 194),
		rgb(244, 244, 240),
		{
			{
				text = "코사마트",
				color = rgb(192, 38, 42),
				x = 0.4,
				sx = 0.62,
				sy = 0.76,
				thick = 0.034,
			},
			{
				text = "나들가게",
				color = rgb(36, 68, 118),
				x = 0.84,
				sx = 0.28,
				sy = 0.44,
				thick = 0.02,
			},
		},
		{ lit = true, lamps = 2 }
	)

	-- 측면 및 단지 내 후면(B=S) + 배수관·실외기
	local sideW = if hasShop then 0.12 else 0
	glassStrip(R, -2.6, 2.6, 1.0, 2.4, 2, frameCol, GLASS_DARK, sideW)
	glassStrip(L, -2.6, 2.6, 1.0, 2.4, 2, frameCol, GLASS_DARK, sideW)
	glassStrip(B, -14.0, 14.0, 1.1, 2.4, 8, frameCol, GLASS_DARK, sideW)
	downpipe(F, -h + 0.18, 0.08, fl1, 0.16)
	downpipe(F, h - 0.18, 0.08, fl1, 0.16)
	acUnit(B, -8.0, 0.28, 0.14, false)
	acUnit(B, 4.0, 0.28, 0.14, false)
end

local function dressEverville3Community(model: Model)
	-- vw-327-046529 (74.7, 207.9, 20.5×10.0 2F, F=W R=S L=N B=E):
	-- 거리뷰 oTDI85:77: 그늘 연회색 스타코 2층 + 중앙 돌출 황토색 박공 계단유리탑 + 원형 창(Glass 미사용!) +
	-- 황토색 아치 현관 포치 + 2F 붉은 테두리 '탁 구' / '헬스 클럽' + 게시판·회양목 + 은색 깃대 3기·깃발!
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.6
	local stucco: Dress.Look = { color = rgb(168, 168, 166), family = "dryvit" }
	local ochre: Dress.Look = { color = rgb(184, 138, 94), family = "painted_concrete" }
	local roofBrown: Dress.Look = { color = rgb(78, 56, 46), family = "roof_tile" }
	local silverLook: Dress.Look = { color = rgb(192, 196, 202), material = METAL }
	local frameCol = rgb(40, 56, 54)

	Dress.mass(F, "CenterCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.gable(F, "GableF", wallH, b.W, 1.9, 0.24, stucco)
	Dress.gable(B, "GableB", wallH, b.W, 1.9, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH, 1.9, 0.26, roofBrown)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.36, 0.04)
	end

	-- 중앙 돌출 황토색 박공 유리탑(oTDI85:77 실측)
	Dress.box(F, "OchreTower", 0.4, wallH * 0.5 + 0.35, 0.14, 3.6, wallH + 0.7, 0.28, ochre)
	local ochreFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0.4, 0, 0.28) * SPM),
		width = 3.6,
		parent = F.parent,
	}
	Dress.gable(ochreFace, "OchreGable", wallH + 0.7, 3.6, 1.15, 0.28, ochre)
	curtainWall(
		ochreFace,
		"OchreCW",
		-1.35,
		1.35,
		0.55,
		wallH + 0.1,
		3,
		5,
		frameCol,
		GLASS_GREEN,
		0.03
	)
	-- 유리탑 앞 파란 단지 게시판(지면 밀착 다리 포함) + 좌우 회양목(oTDI85:77 실측)
	Dress.box(F, "NoticeBoard", 0.4, 1.05, 0.54, 1.55, 1.45, 0.12, {
		color = rgb(98, 148, 178),
		material = METAL,
	}, true)
	for _, du in { -0.58, 0.58 } do
		Dress.box(F, "NoticeLeg", 0.4 + du, 0.18, 0.54, 0.08, 0.36, 0.08, {
			color = rgb(62, 66, 72),
			material = METAL,
		}, true)
	end
	for _, su in { -1.0, 1.8 } do
		placeFaceShrub(
			F,
			su,
			0.02,
			0.46,
			V(1.1, 0.58, 0.48),
			"boxwood",
			rgb(56, 96, 44),
			"CommShrub"
		)
	end

	-- 우측 원형 창(SmoothPlastic + reflect) + 황토색 박공 현관 포치(OchreTower +2.2 와 0.20m 이격!)
	local portRing = Dress.box(F, "RoundWindowFrame", 4.1, 4.9, 0.05, 0.08, 1.5, 1.5, {
		color = frameCol,
		material = METAL,
	})
	portRing.Shape = Enum.PartType.Cylinder
	portRing.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local porthole = Dress.box(F, "RoundWindow", 4.1, 4.9, 0.08, 0.06, 1.32, 1.32, {
		color = GLASS_GREEN,
		reflect = 0.24,
	})
	porthole.Shape = Enum.PartType.Cylinder
	porthole.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(F, "EntryPortico", 4.1, 1.5, 0.28, 3.4, 3.0, 0.56, ochre, true)
	local portFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(4.1, 0, 0.56) * SPM),
		width = 3.4,
		parent = F.parent,
	}
	Dress.gable(portFace, "PorticoGable", 3.0, 3.4, 0.82, 0.56, ochre)
	recessedDoor(portFace, "EntryDoorDark", 0, 0.04, 1.85, 2.38, frameCol, GLASS_DARK, 0.02)

	-- 좌측 1층 보조 현관 포치 + 1~2층 창 및 실측 붉은 테두리 '탁 구' / '헬스 클럽'(oTDI85:77)
	Dress.box(F, "LeftPorchRoof", -6.8, 2.95, 0.34, 4.4, 0.34, 0.68, ochre)
	recessedDoor(F, "LeftDoor", -6.8, 0.04, 1.65, 2.38, frameCol, GLASS_DARK, 0.04)
	glassStrip(F, -h + 1.0, -2.0, 4.15, 5.65, 3, frameCol, GLASS_GREEN)
	glassStrip(F, 6.1, h - 0.9, 1.1, 2.45, 2, frameCol, GLASS_GREEN)
	glassStrip(F, 6.1, h - 0.9, 4.15, 5.65, 2, frameCol, GLASS_GREEN)
	Dress.sign(F, -5.8, 4.9, 0.16, 4.8, 0.92, nil, {
		{
			text = "탁    구",
			color = rgb(214, 52, 62),
			sx = 0.9,
			sy = 0.78,
			stroke = WHITE,
			thick = 0.032,
		},
	}, { lit = false })
	Dress.sign(F, 7.72, 4.9, 0.16, 3.1, 0.92, nil, {
		{
			text = "헬스 클럽",
			color = rgb(214, 52, 62),
			sx = 0.92,
			sy = 0.76,
			stroke = WHITE,
			thick = 0.032,
		},
	}, { lit = false })

	-- 전면 은색 깃대 3기(용접 1파트) + 상단 깃발 3개
	local polePieces: { BasePart } = {}
	local flagCols = { rgb(36, 98, 62), WHITE, rgb(124, 34, 46) }
	for i = -1, 1 do
		local pu = -2.8 + i * 0.95
		table.insert(
			polePieces,
			Dress.box(F, "FlagpolePiece", pu, 3.8, 0.32, 0.075, 7.6, 0.075, silverLook)
		)
		Dress.box(F, "FlagCloth", pu + 0.32, 7.15, 0.32, 0.56, 0.42, 0.03, {
			color = flagCols[i + 2],
			material = Enum.Material.Fabric,
		})
	end
	local poles = Dress.weld(polePieces, "CommunityFlagpoles", silverLook)
	poles.CanCollide = false
	poles.Parent = F.parent

	-- 후면·측면 창 + 배수관 + 실외기
	glassStrip(B, -h + 1.5, h - 1.5, 4.2, 5.6, 5, frameCol, GLASS_DARK)
	glassStrip(R, -3.2, 3.2, 4.2, 5.6, 2, frameCol, GLASS_DARK)
	glassStrip(L, -3.2, 3.2, 4.2, 5.6, 2, frameCol, GLASS_DARK)
	downpipe(F, -h + 0.18, 0.08, wallH, 0.12)
	downpipe(F, h - 0.18, 0.08, wallH, 0.12)
	acUnit(B, 2.5, 0.28, 0.06, false)
end

local function dressEverville3GuardEast(model: Model)
	-- vw-328-050507 (50.9, 159.2, 6.4×4.2 1F): 거리뷰 YW1hDF:318
	-- 그늘 흰 스타코 + 암적갈색 모임 기와 지붕·흰 처마 소핏 + 녹색 프레임 관측창 + 앞쪽 녹색 반원형 환기구 캐노피!
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 2.85
	local stucco: Dress.Look = { color = rgb(174, 174, 170), family = "dryvit" }
	local roofRedBrown: Dress.Look = { color = rgb(88, 46, 40), family = "roof_tile" }
	local frameCol = rgb(40, 62, 54)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, stucco)
	hanokHippedRoof(F, b.W, b.D, wallH, roofRedBrown)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.3, 0.04)
	end
	glassStrip(F, -1.9, 1.9, 1.15, 2.25, 2, frameCol, GLASS_GREEN, 0.04, true)
	glassStrip(R, -1.1, 1.1, 1.15, 2.25, 1, frameCol, GLASS_GREEN, 0.04, true)
	glassStrip(L, -1.1, 1.1, 1.15, 2.25, 1, frameCol, GLASS_GREEN, 0.04, true)
	recessedDoor(B, "GuardDoor", 0, 0.04, 1.1, 2.1, frameCol, GLASS_DARK, 0.04)
	-- YW1hDF:318 실측: 정면 좌측 녹색 반원형 지하 환기구 덮개
	Dress.box(F, "VentCurb", -1.4, 0.24, 0.56, 2.1, 0.48, 0.84, {
		color = rgb(146, 146, 142),
		material = CONCRETE,
	}, true)
	Dress.box(F, "VentHood", -1.4, 0.88, 0.56, 2.0, 0.82, 0.78, {
		color = rgb(36, 94, 72),
		family = "metal_panel",
	}, true)
	downpipe(B, h - 0.16, 0.08, wallH, 0.1)
end

local function dressEverville3GuardCenter(model: Model)
	-- vw-333-050508 (5.1, 161.4, 4.9×6.1 1F [quarterTurn=1]): PAIRS/현진에버빌3차 (5tPGa7:353)
	dressHanokGuardhouse(model, rgb(58, 64, 72), nil)
end

StandaloneBuildings["현진에버빌3차"] = function(model: Model)
	dispatchSiblings(model, "현진에버빌3차", {
		["vw-324-015852"] = dressEverville3Shops,
		["vw-327-046529"] = dressEverville3Community,
		["vw-328-050507"] = dressEverville3GuardEast,
		["vw-333-050508"] = dressEverville3GuardCenter,
	})
end

-- ============================================================================
-- 16) 고등학교 (vw-263-049325, -89.8, -212.9, 14.0×47.3, F=S R=E L=W B=N)
--     북서측 언덕 위 고등학교 교사 별관(도로 뷰 차단 구간 → 과장·가상 간판 없이 정통 학교 건축 마감):
--     그늘 적갈색 벽돌 + 그늘 화강석 스팬드럴 띠 + 3층 교실 띠창(창대·얼룩) +
--     동측 중앙 캐노피 현관 + 옥상 계단실 옥탑·물탱크·배수관·실외기.
--     (dispatchSiblings 로 vw-263-049325 만 한정 장식, 타 동명 블록 절대 비접촉)
-- ============================================================================
local function dressHighSchoolAnnex(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local totalH = 10.6
	local brickLook: Dress.Look = { color = rgb(132, 78, 64), family = "brick_red" }
	local stoneBand: Dress.Look = { color = rgb(166, 162, 156), family = "granite_panel" }
	local roofCap: Dress.Look = { color = rgb(82, 84, 88), family = "slate_stone" }
	local frameCol = rgb(58, 62, 68)

	Dress.mass(F, "SchoolWingCore", -h, h, 0, totalH, 0, b.D, brickLook)
	Dress.box(F, "RoofCoping", 0, totalH + 0.18, -b.D / 2, b.W + 0.18, 0.36, b.D + 0.18, roofCap)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.45, 0.04)
	end

	-- 동측(R=E) 중앙 학교 주출입 캐노피 + 유리 현관
	recessedDoor(R, "SchoolEntry", 0, 0.04, 2.8, 2.65, frameCol, GLASS_BLUE, 0.04)
	Dress.box(R, "SchoolCanopy", 0, 3.05, 0.62, 4.4, 0.24, 1.12, stoneBand)
	for _, du in { -1.9, 1.9 } do
		Dress.box(R, "SchoolCol", du, 1.48, 1.0, 0.24, 2.96, 0.24, stoneBand, true)
	end

	-- 층간 화강석 스팬드럴 띠(1층 R 은 SchoolEntry ±1.55 좌우 분할!) + 3층 리듬 교실 띠창(장변 R=E / L=W 중심)
	for fl = 1, 3 do
		local bandY = (fl - 1) * 3.45 + 0.62
		local winLo = (fl - 1) * 3.45 + 1.12
		local winHi = (fl - 1) * 3.45 + 2.78
		if fl == 1 then
			local halfD = b.D * 0.5 + 0.03
			local segW = halfD - 1.6
			Dress.box(
				R,
				"SpandrelR_1L",
				-(1.6 + segW * 0.5),
				bandY,
				0.05,
				segW,
				0.48,
				0.1,
				stoneBand
			)
			Dress.box(R, "SpandrelR_1R", 1.6 + segW * 0.5, bandY, 0.05, segW, 0.48, 0.1, stoneBand)
		else
			Dress.box(
				R,
				"SpandrelR_" .. tostring(fl),
				0,
				bandY,
				0.05,
				b.D + 0.06,
				0.48,
				0.1,
				stoneBand
			)
		end
		Dress.box(L, "SpandrelL_" .. tostring(fl), 0, bandY, 0.05, b.D + 0.06, 0.48, 0.1, stoneBand)
		if fl == 1 then
			glassStrip(R, -b.D / 2 + 2.0, -3.2, winLo, winHi, 4, frameCol, GLASS_BLUE)
			glassStrip(R, 3.2, b.D / 2 - 2.0, winLo, winHi, 4, frameCol, GLASS_BLUE)
		else
			glassStrip(R, -b.D / 2 + 2.0, b.D / 2 - 2.0, winLo, winHi, 8, frameCol, GLASS_BLUE)
		end
		glassStrip(L, -b.D / 2 + 2.0, b.D / 2 - 2.0, winLo, winHi, 8, frameCol, GLASS_DARK)
		glassStrip(F, -h + 1.8, h - 1.8, winLo, winHi, 2, frameCol, GLASS_BLUE)
		glassStrip(B, -h + 1.8, h - 1.8, winLo, winHi, 2, frameCol, GLASS_DARK)
	end
	for _, u in { -b.D / 2 + 0.4, b.D / 2 - 0.4 } do
		downpipe(R, u, 0.1, totalH - 0.1, 0.14)
		downpipe(L, u, 0.1, totalH - 0.1, 0.14)
	end
	acUnit(L, -6.0, 0.28, 0.06, false)
	acUnit(L, 6.0, 0.28, 0.06, false)
	roofGear(b, totalH, stoneBand, 0)
end

StandaloneBuildings["고등학교"] = function(model: Model)
	dispatchSiblings(model, "고등학교", {
		["vw-263-049325"] = dressHighSchoolAnnex,
	})
end

return StandaloneBuildings
