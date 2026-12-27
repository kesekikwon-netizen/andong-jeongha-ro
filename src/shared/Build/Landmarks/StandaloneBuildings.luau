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
	"^RoofSign",
	"^RoofBillboard",
	"^CurtainWall",
	"^Upper_",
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
		if d.Name == "Landmark" then
			continue
		end
		if not (d:IsA("BasePart") or d:IsA("Model") or d:IsA("Folder")) then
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

local fitSignCanvas: (
	p: BasePart,
	su: number,
	sv: number,
	labels: { Dress.Label },
	targetH: number?,
	noRichText: boolean?
) -> ()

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
	opts: {
		lit: boolean?,
		lamps: number?,
		metalCase: boolean?,
		canvasH: number?,
	}?
)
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
	fitSignCanvas(signPart, su, sv, labels, opts and opts.canvasH)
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
	local steel: Dress.Look = { color = rgb(186, 190, 194), material = METAL, reflect = 0.04 }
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
-- Stage A 공용 AUDIT 헬퍼 툴킷 (builder-north / builder-south 공용, 파트 예산 <420 보장)
-- ============================================================================
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

local function safeWeld(
	f: Dress.Face,
	pieces: { BasePart },
	name: string,
	look: Dress.Look,
	solid: boolean?,
	castShadow: boolean?
): BasePart?
	local n = #pieces
	if n == 0 then
		return nil
	end
	if n == 1 then
		local single = pieces[1]
		single.Name = name
		single.CanCollide = solid == true
		if castShadow ~= nil then
			single.CastShadow = castShadow
		end
		single.Parent = f.parent
		return single
	end
	local batch = table.clone(pieces)
	local ok, union = pcall(Dress.weld, batch, name, look)
	if ok and union then
		union.CanCollide = solid == true
		union.CastShadow = if castShadow ~= nil then castShadow else (solid == true)
		union.Parent = f.parent
		return union
	end
	for _, piece in pieces do
		if piece.Parent then
			piece.CanCollide = solid == true
		end
	end
	return pieces[1]
end

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이 보장) + 영문 전용 라벨 BuilderSans ExtraBold 전환(글리프 누락 방지)
fitSignCanvas = function(
	p: BasePart,
	su: number,
	sv: number,
	labels: { Dress.Label },
	targetH: number?,
	noRichText: boolean?
)
	local idealH = targetH
	if not idealH then
		local cap = 340
		for _, item in labels do
			local rows = 1
			for _ in string.gmatch(item.text, "\n") do
				rows += 1
			end
			local sy = math.clamp(item.sy or 0.86, 0.22, 1.0)
			local est = math.floor(96 * rows / sy + 0.5)
			if est < cap then
				cap = est
			end
		end
		idealH = math.clamp(cap, 104, 340)
	end
	local hPx = math.clamp(math.floor((idealH :: number) + 0.5), 96, 360)
	local wPx = math.clamp(math.floor(hPx * su / math.max(sv, 0.1) + 0.5), 64, 2048)
	for _, child in p:GetChildren() do
		if child:IsA("SurfaceGui") then
			local oldH = child.CanvasSize.Y
			if oldH > hPx or targetH ~= nil then
				local ratio = hPx / math.max(oldH, 1)
				child.CanvasSize = Vector2.new(wPx, hPx)
				for _, desc in child:GetDescendants() do
					if desc:IsA("UIStroke") then
						desc.Thickness = math.max(1, desc.Thickness * ratio)
					end
				end
			end
			for _, desc in child:GetDescendants() do
				if desc:IsA("TextLabel") then
					if noRichText then
						desc.RichText = false
					end
					local plain = string.gsub(desc.Text, "<[^>]+>", "")
					local ascii, total = 0, 0
					for idx = 1, #plain do
						local byteVal = string.byte(plain, idx)
						if byteVal > 32 then
							total += 1
							if byteVal < 128 then
								ascii += 1
							end
						end
					end
					if total > 0 and ascii / total >= 0.65 then
						desc.FontFace = Font.new(
							FONT_LATIN_BOLD,
							Enum.FontWeight.ExtraBold,
							Enum.FontStyle.Normal
						)
					end
				end
			end
		end
	end
end

-- 입체 전면 간판(케이스 + 용접 베젤 + fitSignCanvas, 총 3파트)
local function signBox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	caseCol: Color3,
	boardCol: Color3?,
	labels: { Dress.Label },
	opts: {
		depth: number?,
		trim: number?,
		trimCol: Color3?,
		lit: boolean?,
		canvasH: number?,
		noRichText: boolean?,
	}?
): Part
	local depth = (opts and opts.depth) or 0.18
	local trim = (opts and opts.trim) or 0.05
	local caseLook: Dress.Look = { color = caseCol, material = METAL }
	local bezelLook: Dress.Look = { color = (opts and opts.trimCol) or caseCol, material = METAL }
	Dress.box(f, "SignCase", u, v, w, su + trim * 2, sv + trim * 2, depth, caseLook)
	local faceW = w + depth * 0.5 + (if boardCol then 0.04 else 0.015)
	local signPart = Dress.sign(
		f,
		u,
		v,
		faceW,
		su,
		sv,
		boardCol,
		labels,
		if opts and opts.lit ~= nil then { lit = opts.lit } else nil
	)
	fitSignCanvas(signPart, su, sv, labels, opts and opts.canvasH, opts and opts.noRichText)
	local frontOut = faceW + (if boardCol then 0.05 else 0.01) + 0.025
	local backIn = w + depth * 0.5 - 0.01
	local bzDepth = math.max(0.04, frontOut - backIn)
	local bzW = (frontOut + backIn) * 0.5
	local bezelPieces: { BasePart } = {
		Dress.box(
			f,
			"BzT",
			u,
			v + sv * 0.5 + trim * 0.5,
			bzW,
			su + trim * 2,
			trim,
			bzDepth,
			bezelLook
		),
		Dress.box(
			f,
			"BzB",
			u,
			v - sv * 0.5 - trim * 0.5,
			bzW,
			su + trim * 2,
			trim,
			bzDepth,
			bezelLook
		),
		Dress.box(f, "BzL", u - su * 0.5 - trim * 0.5, v, bzW, trim, sv, bzDepth, bezelLook),
		Dress.box(f, "BzR", u + su * 0.5 + trim * 0.5, v, bzW, trim, sv, bzDepth, bezelLook),
	}
	safeWeld(f, bezelPieces, "SignBezel", bezelLook, false, true)
	return signPart
end

-- 양면 직사각형 돌출 간판 + 용접 프레임·브래킷
local function rectBlade(
	f: Dress.Face,
	u: number,
	v: number,
	depth: number,
	height: number,
	board: Color3,
	labels: { Dress.Label },
	opts: {
		frameCol: Color3?,
		armCol: Color3?,
		lit: boolean?,
		canvasH: number?,
		noRichText: boolean?,
	}?
): Part
	local p = Dress.blade(f, u, v, depth, height, board, labels)
	if opts and opts.lit == false then
		p:SetAttribute("NightBoard", nil)
	end
	fitSignCanvas(p, depth, height, labels, opts and opts.canvasH, opts and opts.noRichText)
	local fLook: Dress.Look = {
		color = (opts and opts.frameCol) or rgb(48, 52, 58),
		material = METAL,
	}
	local cw = 0.18 + depth * 0.5
	local fPieces: { BasePart } = {
		Dress.box(f, "RbTop", u, v + height * 0.5 + 0.025, cw, 0.19, 0.05, depth + 0.08, fLook),
		Dress.box(f, "RbBot", u, v - height * 0.5 - 0.025, cw, 0.19, 0.05, depth + 0.08, fLook),
		Dress.box(f, "RbOut", u, v, 0.18 + depth + 0.025, 0.19, height + 0.1, 0.05, fLook),
	}
	safeWeld(f, fPieces, "BladeFrame", fLook, false, true)
	return p
end

-- Dress.awning + 용접 구조 리브
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	col: Color3,
	frameCol: Color3?
)
	Dress.awning(f, u, v, su, out, drop, col)
	local fLook: Dress.Look = { color = frameCol or rgb(44, 48, 54), material = METAL }
	local slopeLen = math.sqrt(out * out + drop * drop)
	local pitch = math.atan2(drop, out)
	local pieces: { BasePart } = {
		Dress.box(f, "AwWallBar", u, v - 0.04, 0.04, su, 0.05, 0.05, fLook),
		Dress.box(f, "AwFrontBar", u, v - drop - 0.03, out - 0.04, su, 0.045, 0.045, fLook),
	}
	local ribCount = math.clamp(math.floor(su / 1.45) + 1, 2, 8)
	for idx = 0, ribCount - 1 do
		local ru = u - su * 0.48 + (su * 0.96) * idx / (ribCount - 1)
		local rafter = Dress.box(
			f,
			"AwRib",
			ru,
			v - drop * 0.5 - 0.04,
			out * 0.5,
			0.035,
			0.04,
			slopeLen - 0.04,
			fLook
		)
		rafter.CFrame = f.cf
			* CFrame.new(V(ru, v - drop * 0.5 - 0.04, out * 0.5) * SPM)
			* CFrame.Angles(pitch, 0, 0)
		table.insert(pieces, rafter)
	end
	safeWeld(f, pieces, "AwningRibs", fLook, false, false)
end

-- 2파트 용접 멀리언 창(WindowGlass + 1개 UnionOperation 격자, 파트 예산 절감)
local function gridWindow(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3,
		glass: Color3?,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Color3?,
	}
)
	local z = opts.w or 0
	local cols = math.max(1, opts.cols or 2)
	local rows = math.max(1, opts.rows or 1)
	local frLook: Dress.Look = { color = opts.frame, material = METAL }
	Dress.box(f, "WindowGlass", u, v, z + 0.055, su, sv, 0.03, {
		color = opts.glass or GLASS_DARK,
		reflect = 0.2,
	})
	local pieces: { BasePart } = {}
	for i = 0, cols do
		local pu = u - su * 0.5 + su * i / cols
		table.insert(pieces, Dress.box(f, "GwV", pu, v, z + 0.08, 0.06, sv + 0.06, 0.065, frLook))
	end
	for j = 0, rows do
		local pv = v - sv * 0.5 + sv * j / rows
		table.insert(pieces, Dress.box(f, "GwH", u, pv, z + 0.08, su + 0.06, 0.06, 0.065, frLook))
	end
	safeWeld(f, pieces, "WindowGrid", frLook, false, false)
	if opts.sill then
		Dress.box(
			f,
			"Sill",
			u,
			v - sv * 0.5 - 0.08,
			z + 0.08,
			su + 0.22,
			0.08,
			0.16,
			{ color = opts.sill, family = "granite_panel" }
		)
	end
end

-- 비화강석(벽돌·모자이크석·드라이비트) 줄눈 용접 그리드(granite_panel 호출 금지!)
local function wallJoints(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	col: Color3,
	wOff: number?,
	opts: { thick: number?, stagger: boolean?, noVert: boolean? }?
)
	if u1 - u0 < 0.2 or v1 - v0 < 0.2 then
		return
	end
	local z = wOff or 0.015
	local th = (opts and opts.thick) or 0.02
	local look: Dress.Look = { color = col }
	local midU, spanU, spanV = (u0 + u1) * 0.5, u1 - u0, v1 - v0
	local pieces: { BasePart } = {}
	local chunkIdx = 1
	local function flush()
		if #pieces > 0 then
			local nm = if chunkIdx == 1 then "WallJoints" else "WallJoints_" .. tostring(chunkIdx)
			safeWeld(f, pieces, nm, look, false, false)
			pieces = {}
			chunkIdx += 1
		end
	end
	local row = 0
	if dv > 0.08 then
		local vv = v0 + dv
		while vv < v1 - 0.04 do
			table.insert(pieces, Dress.box(f, "Jh", midU, vv, z, spanU, th, 0.014, look))
			if opts and opts.stagger and not (opts and opts.noVert) and du > 0.1 then
				local segTop = math.min(vv + dv, v1)
				local segH = segTop - vv
				if segH > 0.06 then
					local uu = u0 + ((row % 2) * du * 0.5) + du * 0.5
					while uu < u1 - 0.06 do
						table.insert(
							pieces,
							Dress.box(f, "Jv", uu, (vv + segTop) * 0.5, z, th, segH, 0.014, look)
						)
						if #pieces >= 45 then
							flush()
						end
						uu += du
					end
				end
			end
			if #pieces >= 45 then
				flush()
			end
			row += 1
			vv += dv
		end
	end
	if not (opts and opts.stagger) and not (opts and opts.noVert) and du > 0.1 then
		local uu = u0 + du
		while uu < u1 - 0.06 do
			table.insert(pieces, Dress.box(f, "Jv", uu, (v0 + v1) * 0.5, z, th, spanV, 0.014, look))
			if #pieces >= 45 then
				flush()
			end
			uu += du
		end
	end
	flush()
end

local function flushPlate(f: Dress.Face, u: number, wWall: number, text: string, v: number?): Part
	local labels: { Dress.Label } = { { text = text, color = WHITE } }
	local p = Dress.sign(
		f,
		u,
		v or 1.9,
		wWall + 0.03,
		0.3,
		0.3,
		rgb(28, 58, 104),
		labels,
		{ lit = false }
	)
	fitSignCanvas(p, 0.3, 0.3, labels, 104)
	return p
end

local _SB_AUDIT_KIT: { [string]: any } = {
	safeWeld = safeWeld,
	fitSignCanvas = fitSignCanvas,
	signBox = signBox,
	rectBlade = rectBlade,
	ribbedAwning = ribbedAwning,
	gridWindow = gridWindow,
	wallJoints = wallJoints,
	flushPlate = flushPlate,
}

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
	local b, hasShop, _r0, _r1, door = openGround(model, 9.4, fl1, stone)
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

	-- 1층 정면(동측 도로면, 0Ix0Ro 실측: 북측 반부 솔리드 화강석 벽 + 남측 창 + door=9.4 통과 유지!)
	if hasShop then
		local holes: { Dress.Hole } = {
			{ u0 = -h + 0.8, u1 = -2.0, v0 = 0.55, v1 = 2.75 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
		}
		if h - 0.5 - (door + 0.95) > 0.35 then
			table.insert(holes, { u0 = door + 0.95, u1 = h - 0.5, v0 = 0.55, v1 = 2.75 })
		end
		Dress.wall(F, "Front1F", -h, h, 0, fl1, 0.14, stone, holes)
		glazing(F, -h + 0.8, -2.0, 0.55, 2.75, 4, frameCol, GLASS_BLUE, true)
		if h - 0.5 - (door + 0.95) > 0.35 then
			glazing(F, door + 0.95, h - 0.5, 0.55, 2.75, 2, frameCol, GLASS_BLUE, false)
		end
	else
		glazing(F, -h + 0.8, -2.0, 0.55, 2.75, 4, frameCol, GLASS_BLUE, true)
	end
	doorPortal(F, door, 2.52, frameCol, rgb(52, 56, 62))
	plinth(F, -h, door - 1.0, 0.48, 0.145)
	plinth(F, door + 1.0, h, 0.48, 0.145)
	for _, f in { R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.48, 0.125)
	end

	-- 동측 출입구 캐노피 + 남측 경사 상승 계단·경사로·은색 경사 손잡이 + 저층 회양목 화단(0Ix0Ro:280 실측)
	Dress.box(F, "EntryCanopy", door, 3.12, 0.46, 3.8, 0.24, 0.72, canopyLook)
	local stairSlab = Dress.box(F, "RampBase", -3.2, 0.32, 0.38, 6.6, 0.52, 0.66, {
		color = rgb(146, 144, 140),
		material = CONCRETE,
	}, true)
	stairSlab.CFrame = F.cf
		* CFrame.new(V(-3.2, 0.32, 0.38) * SPM)
		* CFrame.Angles(0, 0, math.rad(-4.5))
	weldedPipeGuard(F, "RampHandrail", -3.2, 0.52, 0.68, 6.4, 0.92, 5, silverPipe)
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

	-- 2층 남측 띠창 + 북측 솔리드 화강석 위 좁은 세로 슬릿창 2쌍 + 붉은 주황 '안동강남동우체국'(fitSignCanvas 적용, 로고 제외)
	gridWindow(F, -h + 4.3, 5.35, 6.6, 1.8, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 3,
		sill = SILL_COL,
	})
	for _, su in { -0.5, 0.45, 2.8, 3.75 } do
		gridWindow(F, su, 5.35, 0.58, 1.85, {
			frame = frameCol,
			glass = GLASS_BLUE,
			cols = 1,
			sill = SILL_COL,
		})
	end
	local postSignF = Dress.sign(F, 8.2, 5.55, 0.12, 7.8, 1.12, nil, {
		{ text = "안동강남동우체국", color = postRed, sx = 0.92, sy = 0.76, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(
		postSignF,
		7.8,
		1.12,
		{ { text = "안동강남동우체국", color = postRed, sy = 0.76 } },
		128
	)
	for _, u in { -7.6, 5.8 } do
		Dress.box(F, "PostAccent", u, 2.98, 0.18, 0.62, 0.34, 0.06, { color = postRed })
	end

	-- 북측 주차장 주출입면(R=N, wcpkoKi:230 실측): 기둥 지지 캐노피 + 유리 현관 + 우상단 화강석 '안동강남동우체국' + gridWindow 파트 절감!
	local sideW = if hasShop then 0.12 else 0
	recessedDoor(R, "NorthLobby", 0, 0.04, 2.6, 2.65, frameCol, GLASS_BLUE, sideW)
	Dress.box(R, "NorthCanopy", 0, 3.16, 0.64, 4.6, 0.26, 1.12, canopyLook)
	for _, du in { -1.95, 1.95 } do
		Dress.box(R, "CanopyCol", du, 1.52, 1.02, 0.24, 3.04, 0.24, stoneDark, true)
	end
	gridWindow(R, -3.2, 1.78, 3.2, 1.75, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 2,
		w = sideW,
		sill = SILL_COL,
	})
	gridWindow(R, 3.2, 1.78, 3.2, 1.75, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 2,
		w = sideW,
		sill = SILL_COL,
	})
	gridWindow(R, -2.4, 5.32, 4.6, 1.75, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 3,
		sill = SILL_COL,
	})
	local postSignR = Dress.sign(R, 2.65, 5.55, 0.12, 5.8, 0.92, nil, {
		{ text = "안동강남동우체국", color = postRed, sx = 0.92, sy = 0.78, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(
		postSignR,
		5.8,
		0.92,
		{ { text = "안동강남동우체국", color = postRed, sy = 0.78 } },
		120
	)

	gridWindow(L, 0, 5.32, 8.4, 1.75, { frame = frameCol, glass = GLASS_DARK, cols = 4 })
	gridWindow(B, 0, 5.32, 18.4, 1.75, { frame = frameCol, glass = GLASS_DARK, cols = 6 })
	downpipe(F, h - 0.2, 0.1, totalH - 0.1, 0.16)
	downpipe(R, -b.D / 2 + 0.25, 0.1, totalH - 0.1, 0.16)
	acUnit(B, -4.2, 0.28, 0.06, false)
	acUnit(B, -3.1, 0.28, 0.06, false)
	roofGear(b, totalH, stone, -4.5)
end

-- ============================================================================
-- 2) 안동새마을금고 (vw-393-015330, 26.2×17.0 4F, F=E R=N L=S B=W, ShopFloor office 보존)
--    PAIRS2/안동새마을금고 + AUDIT.md L223 + 거리뷰 G1nZ7HUDyy(264°):
--    긴 좁은 적갈색 벽돌(brick_red) 파사드 + 좌측 2/3 3단 영롱쌓기(타공) 벽돌 슬롯(용접 5파트) +
--    4m 폭 검은 주차장 개구부(walkable door=4.2 통과 보존, '천천히 진입하세요', 양쪽 사각 백색 벽등,
--    돌출 대형 노랑 'P' + 검은 간판 'KASE BUSINESS HOTEL') + 우측 곡면 백색 원형 화단·회양목·조형 소나무 +
--    우측 끝 청회색 계단 유리창.
-- ============================================================================
StandaloneBuildings["안동새마을금고"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 14.6
	local brick: Dress.Look = { color = rgb(108, 88, 76), family = "brick_red" }
	local brickDark: Dress.Look = { color = rgb(82, 66, 56), family = "brick_red" }
	local slotDark: Dress.Look = { color = rgb(24, 20, 20) }
	local darkSteel: Dress.Look = { color = rgb(36, 38, 42), material = METAL }
	local frameCol = rgb(38, 42, 48)

	-- facing="north", W=26.2 -> ShopFloor u∈[1.1, 13.1], center=7.1 -> doorAt=4.2
	-- door=4.2 가 4.0m 폭 검은 주차장 개구부(u=+2.2..+6.2) 정중앙에 정확히 위치해 통과 동선 완벽 보존!
	local b, hasShop, _r0, _r1, door = openGround(model, 4.2, fl1, brick)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 상층 본체 + 전면 매끄러운 단일 적갈색 벽돌면(w=0..0.14 로 1층 Front1F 와 단차 없이 연결!) + 옥상 두겁
	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, brick)
	Dress.box(F, "FrontUpperBrick", 0, (fl1 + totalH) * 0.5, 0.07, b.W, totalH - fl1, 0.14, brick)
	Dress.box(F, "RoofCoping", 0, totalH + 0.16, -b.D / 2, b.W + 0.18, 0.32, b.D + 0.18, brickDark)

	-- 긴 좁은 벽돌 가로 줄눈 강조(F 좌·상단, 비화강석 brick_red, 용접 1파트!)
	wallJoints(F, -h + 0.08, 1.8, 0.25, totalH - 0.3, 0.45, 0, rgb(66, 46, 38), 0.146, {
		thick = 0.014,
		noVert = true,
	})

	-- 1층 전면: u=door-2.0..door+2.0 (4.0m 폭 검은 주차장 개구부, door=4.2 ±1.35m 100% 개방·통과 유지!)
	local g0, g1 = door - 2.0, door + 2.0
	if hasShop then
		Dress.wall(F, "Front1F", -h, h, 0, fl1, 0.14, brick, {
			{ u0 = g0, u1 = g1, v0 = 0.02, v1 = 2.72 },
		})
	end
	-- 좌측 2/3 3단 타공(영롱쌓기) 벽돌 슬롯(PAIRS2 실측: 하단 4줄 + 중단 8줄 + 상단 2줄, 청크 용접 총 4파트!)
	local function addPerfBand(
		tag: string,
		u0: number,
		u1: number,
		v0: number,
		v1: number,
		rows: number,
		cols: number
	)
		local pieces: { BasePart } = {}
		local chunk = 1
		local spanU, spanV = u1 - u0, v1 - v0
		local du, dv = spanU / cols, spanV / rows
		for r = 0, rows - 1 do
			local pv = v0 + (r + 0.5) * dv
			for c = 0, cols - 1 do
				local pu = u0 + (c + 0.5) * du + (if r % 2 == 1 then du * 0.2 else 0)
				if pu < u1 - 0.15 then
					table.insert(
						pieces,
						Dress.box(F, "Ps", pu, pv, 0.146, du * 0.58, dv * 0.54, 0.02, slotDark)
					)
					if #pieces >= 42 then
						safeWeld(F, pieces, tag .. "_" .. tostring(chunk), slotDark, false, false)
						pieces = {}
						chunk += 1
					end
				end
			end
		end
		if #pieces > 0 then
			safeWeld(F, pieces, tag .. "_" .. tostring(chunk), slotDark, false, false)
		end
	end
	addPerfBand("PerfBrickLow", -h + 0.45, 1.55, 0.35, 1.2, 4, 12)
	addPerfBand("PerfBrickMid", -h + 0.45, 1.55, 2.9, 5.1, 8, 11)

	-- 4.0m 폭 검은 주차장 개구부 프레임·깊은 내부 천장·바닥 트렌치 그레이트(door=4.2 ±1.35m 무장애 통과!)
	local gpPieces: { BasePart } = {
		Dress.box(F, "GpJL", 2.24, 1.38, 0.04, 0.14, 2.76, 0.28, darkSteel),
		Dress.box(F, "GpJR", 6.16, 1.38, 0.04, 0.14, 2.76, 0.28, darkSteel),
		Dress.box(F, "GpHd", 4.2, 2.74, 0.04, 4.06, 0.12, 0.28, darkSteel),
		Dress.box(F, "GpLinL", 2.24, 1.36, -1.35, 0.12, 2.72, 2.6, darkSteel),
		Dress.box(F, "GpLinR", 6.16, 1.36, -1.35, 0.12, 2.72, 2.6, darkSteel),
		Dress.box(F, "GpCeil", 4.2, 2.66, -1.35, 3.88, 0.1, 2.6, darkSteel),
	}
	safeWeld(F, gpPieces, "GaragePortalFrame", darkSteel, false, true)
	Dress.box(F, "GarageGrate", 4.2, 0.014, 0.22, 3.92, 0.02, 0.32, {
		color = rgb(58, 60, 64),
		material = METAL,
	}, false)
	Dress.box(F, "GarageApron", 4.2, 0.01, 0.92, 4.1, 0.018, 1.25, {
		color = rgb(156, 154, 150),
		material = CONCRETE,
	}, false)
	local slowSign = Dress.sign(F, 4.2, 2.52, 0.08, 3.74, 0.26, rgb(186, 164, 122), {
		{
			text = "천천히 진입하세요",
			color = rgb(138, 28, 28),
			sx = 0.72,
			sy = 0.76,
			thick = 0.018,
		},
	}, { lit = false })
	fitSignCanvas(
		slowSign,
		3.74,
		0.26,
		{ { text = "천천히 진입하세요", color = INK, sy = 0.76 } },
		104
	)
	-- 주차장 상단 양 모서리 백색 사각 벽등 2개(PAIRS2 실측!)
	local wlBack: { BasePart } = {}
	local wlGlow: { BasePart } = {}
	for _, lu in { 2.18, 6.22 } do
		table.insert(wlBack, Dress.box(F, "WlB", lu, 2.88, 0.165, 0.36, 0.24, 0.06, darkSteel))
		table.insert(
			wlGlow,
			Dress.box(F, "WlG", lu, 2.88, 0.205, 0.32, 0.2, 0.05, {
				color = rgb(248, 246, 238),
				material = Enum.Material.Neon,
			})
		)
	end
	safeWeld(F, wlBack, "GarageLampBase", darkSteel, false, false)
	safeWeld(F, wlGlow, "GarageLampGlow", {
		color = rgb(248, 246, 238),
		material = Enum.Material.Neon,
	}, false, false)

	-- 주차장 상단 대형 노랑 'P'(벽돌 직부착 — 불필요한 검정 바탕 제거!) + 검은 간판 'KASE BUSINESS HOTEL'(PAIRS2 실측!)
	local yellowP = Dress.sign(F, 2.74, 3.6, 0.21, 0.9, 1.08, nil, {
		{
			text = "P",
			color = rgb(232, 184, 24),
			stroke = rgb(36, 30, 18),
			sx = 0.9,
			sy = 0.9,
			thick = 0.036,
		},
	}, { lit = true })
	fitSignCanvas(
		yellowP,
		0.9,
		1.08,
		{ { text = "P", color = rgb(232, 184, 24), sy = 0.9 } },
		128,
		true
	)
	signBox(F, 4.68, 3.48, 0.21, 2.78, 0.84, rgb(22, 24, 28), rgb(22, 24, 28), {
		{ text = "KASE", color = WHITE, x = 0.22, y = 0.52, sx = 0.3, sy = 0.42 },
		{ text = "BUSINESS", color = WHITE, x = 0.68, y = 0.28, sx = 0.56, sy = 0.26 },
		{ text = "HOTEL", color = WHITE, x = 0.68, y = 0.66, sx = 0.58, sy = 0.54, thick = 0.024 },
	}, { depth = 0.14, trim = 0.03, lit = true, canvasH = 148, noRichText = true })
	-- KASE 흰 사각 테두리 박스(SignPart 앞면 w=0.37 앞쪽 w=0.38 밀착 용접 1파트!)
	local kaseLook: Dress.Look = { color = WHITE }
	local kaseBox: { BasePart } = {
		Dress.box(F, "KbT", 3.9, 3.72, 0.38, 0.72, 0.035, 0.015, kaseLook),
		Dress.box(F, "KbB", 3.9, 3.24, 0.38, 0.72, 0.035, 0.015, kaseLook),
		Dress.box(F, "KbL", 3.55, 3.48, 0.38, 0.035, 0.5, 0.015, kaseLook),
		Dress.box(F, "KbR", 4.25, 3.48, 0.38, 0.035, 0.5, 0.015, kaseLook),
	}
	safeWeld(F, kaseBox, "KaseWhiteFrame", kaseLook, false, false)

	-- 우측 석재 연석 + 곡면 백색 원형 콘크리트 화단 + 정원 회양목·조형 소나무 + 우측 유리 계단실 + 소형 CCTV!
	Dress.box(F, "RightStoneKerb", 7.05, 0.28, 0.38, 1.55, 0.56, 0.52, {
		color = rgb(78, 80, 84),
		family = "granite_panel",
	}, false)
	local pCenterU, pCenterW, pRad = 9.4, 0.14, 1.38
	local planterLook: Dress.Look = { color = rgb(218, 220, 222), material = CONCRETE }
	local planPieces: { BasePart } = {}
	for sIdx = 1, 5 do
		local a0 = -math.pi * 0.5 + (sIdx - 1) * math.pi / 5
		local a1 = -math.pi * 0.5 + sIdx * math.pi / 5
		local am = (a0 + a1) * 0.5
		local chord = 2 * pRad * math.sin((a1 - a0) * 0.5) + 0.06
		local seg = Dress.box(F, "PlArc", 0, 0, 0, chord, 0.56, 0.16, planterLook)
		seg.CFrame = F.cf
			* CFrame.new(
				V(pCenterU + pRad * math.sin(am), 0.28, pCenterW + pRad * math.cos(am)) * SPM
			)
			* CFrame.Angles(0, am, 0)
		table.insert(planPieces, seg)
	end
	safeWeld(F, planPieces, "RoundWhitePlanter", planterLook, false, true)
	Dress.box(F, "PlanterSoil", pCenterU, 0.48, pCenterW + 0.5, 1.72, 0.12, 0.84, {
		color = rgb(54, 46, 40),
	}, false)
	for _, hu in { 8.75, 9.4, 10.05 } do
		placeFaceShrub(
			F,
			hu,
			0.54,
			pCenterW + 0.85,
			V(0.92, 0.48, 0.68),
			"boxwood",
			rgb(48, 86, 38),
			"RoundPlanterHedge"
		)
	end
	-- 조형 한국 소나무(용접 곡간 + 3단 실제 PBR 식생 메시 수관, 구체 금지!)
	local barkLook: Dress.Look = { color = rgb(68, 52, 42), material = WOOD }
	local pineTrunk: { BasePart } = {
		Dress.box(F, "Pt1", 9.48, 1.55, pCenterW + 0.55, 0.16, 2.2, 0.16, barkLook),
		Dress.box(F, "Pt2", 9.36, 3.05, pCenterW + 0.62, 0.13, 1.35, 0.13, barkLook),
		Dress.box(F, "Pt3", 9.72, 2.95, pCenterW + 0.72, 0.82, 0.1, 0.1, barkLook),
		Dress.box(F, "Pt4", 9.18, 3.85, pCenterW + 0.68, 0.72, 0.09, 0.09, barkLook),
	}
	safeWeld(F, pineTrunk, "SculptedPineTrunk", barkLook, false, true)
	for _, pad in
		{
			{ u = 10.05, v = 3.08, w = pCenterW + 0.76, sx = 1.45, sy = 0.58, sz = 1.05 },
			{ u = 9.02, v = 3.98, w = pCenterW + 0.72, sx = 1.55, sy = 0.62, sz = 1.1 },
			{ u = 9.65, v = 4.65, w = pCenterW + 0.66, sx = 1.35, sy = 0.56, sz = 0.98 },
		}
	do
		placeFaceShrub(
			F,
			pad.u,
			pad.v - pad.sy * 0.5,
			pad.w,
			V(pad.sx, pad.sy, pad.sz),
			"boxwood",
			rgb(44, 78, 38),
			"PineCanopyPad"
		)
	end
	-- 우측 끝 청회색 유리 계단실 + 벽면 소형 CCTV
	curtainWall(
		F,
		"HotelStairCW",
		9.8,
		h - 0.18,
		0.25,
		totalH - 0.45,
		2,
		4,
		frameCol,
		GLASS_BLUE,
		0.12
	)
	Dress.box(F, "HotelCCTV", 7.45, 4.25, 0.24, 0.14, 0.12, 0.22, {
		color = rgb(232, 234, 236),
		material = METAL,
	}, false)

	-- 2~4층 전면·측면·후면 용접 멀리언 창(gridWindow: 창당 2~3파트!) + 기단·배수관·옥탑
	for fl = 2, 4 do
		local vy = fl1 + (fl - 2) * 3.4 + 2.45
		gridWindow(F, -8.3, vy, 3.8, 1.52, {
			frame = frameCol,
			glass = GLASS_BLUE,
			cols = 2,
			w = 0.12,
			sill = SILL_COL,
		})
		gridWindow(F, -2.9, vy, 4.2, 1.52, {
			frame = frameCol,
			glass = GLASS_BLUE,
			cols = 2,
			w = 0.12,
			sill = SILL_COL,
		})
		gridWindow(F, 3.2, vy, 4.6, 1.52, {
			frame = frameCol,
			glass = GLASS_BLUE,
			cols = 3,
			w = 0.12,
			sill = SILL_COL,
		})
		gridWindow(R, 0, vy, 11.4, 1.52, { frame = frameCol, glass = GLASS_BLUE, cols = 3 })
		gridWindow(L, 0, vy, 11.4, 1.52, { frame = frameCol, glass = GLASS_DARK, cols = 3 })
		gridWindow(B, 0, vy, 18.6, 1.52, { frame = frameCol, glass = GLASS_DARK, cols = 4 })
	end
	for _, f in { R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.46, 0.125)
	end
	downpipe(L, L.width * 0.5 - 0.22, 0.1, fl1, 0.16)
	downpipe(L, L.width * 0.5 - 0.22, fl1 + 0.15, totalH - 0.1, 0.05)
	downpipe(R, -R.width * 0.5 + 0.22, 0.1, fl1, 0.16)
	downpipe(R, -R.width * 0.5 + 0.22, fl1 + 0.15, totalH - 0.1, 0.05)
	acUnit(B, -3.5, 0.28, 0.06, false)
	roofGear(b, totalH, brick, -4.5)
end

-- ============================================================================
-- 3) 대원빌딩 (vw-293-011869, 21.4×23.4 5F [quarterTurn=1], F=W R=S L=N B=E, ShopFloor clinic 보존)
--    PAIRS2/대원빌딩 + AUDIT.md L224 + 거리뷰 G1nZ7H:84 · An3_gGb0:95:
--    그늘 중간 회색 화강석 5층 + 좌측 1층 어두운 차콜 벽돌·연회색 줄눈·정방창 3개 +
--    전폭 크림-연녹 '경 북 요 양 병 원' 간판(잘림/빈칸 완전 해소!) + 청록 '진료안내' 4줄 간판 +
--    중앙 어두운 브론즈 유리 양개문(walkable door=2.0 보존!) + 우측 6.2m 깊이 실제 개방형 카포트·주차 백색 SUV!
-- ============================================================================
StandaloneBuildings["대원빌딩"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 17.6
	local stone: Dress.Look = { color = rgb(148, 148, 152), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(66, 68, 72), family = "brick_red" }
	local creamFascia = rgb(226, 224, 206)
	local clinicBlue = rgb(22, 102, 134)
	local darkGreen = rgb(34, 78, 52)
	local darkFrame = rgb(38, 42, 46)

	-- facing="north", W=21.4 -> ShopFloor u∈[-1.3, 10.7], center=4.7 -> doorAt=2.0 (|2.0-4.7|=2.7>=2.4)
	local b, hasShop, _r0, _r1, door = openGround(model, 2.0, fl1, darkBrick)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.box(F, "RoofCoping", 0, totalH + 0.16, -b.D / 2, b.W + 0.18, 0.32, b.D + 0.18, darkBrick)

	-- 1층 서측(F=W): 중앙 door=2.0 통과 어두운 유리 로비 + 우측(+6.55..+10.05) 6.2m 깊이 실제 개방형 카포트!
	if hasShop then
		Dress.wall(F, "Front1F", -h, h, 0, fl1, 0.14, darkBrick, {
			{ u0 = 0.65, u1 = door - 0.95, v0 = 0.12, v1 = 2.52 },
			{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.52 },
			{ u0 = door + 0.95, u1 = 5.85, v0 = 0.12, v1 = 2.52 },
			{ u0 = 6.55, u1 = h - 0.65, v0 = 0.02, v1 = 2.98 },
		})
		glazing(F, 0.65, door - 0.95, 0.12, 2.52, 1, darkFrame, GLASS_DARK, false)
		glazing(F, door + 0.95, 5.85, 0.12, 2.52, 2, darkFrame, GLASS_DARK, false)
	end
	-- 중앙 어두운 브론즈-차콜 유리 양개문 프레임(door=2.0 ±1.35m 개방 보존!) + 유리 트랜섬 표기(보안 로고 제외)
	doorPortal(F, door, 2.52, darkFrame, rgb(42, 46, 52), 0.165)
	local clinicSubL = Dress.sign(F, door, 2.58, 0.24, 1.82, 0.22, rgb(32, 34, 38), {
		{ text = "경북요양병원", color = rgb(228, 224, 212), sx = 0.88, sy = 0.72 },
	}, { lit = false })
	fitSignCanvas(
		clinicSubL,
		1.82,
		0.22,
		{ { text = "경북요양병원", color = WHITE, sy = 0.72 } },
		104
	)
	local clinicSubR = Dress.sign(F, 4.4, 2.58, 0.24, 2.75, 0.22, rgb(32, 34, 38), {
		{ text = "물리치료 · 재활치료", color = rgb(228, 224, 212), sx = 0.88, sy = 0.72 },
	}, { lit = false })
	fitSignCanvas(
		clinicSubR,
		2.75,
		0.22,
		{ { text = "물리치료 · 재활치료", color = WHITE, sy = 0.72 } },
		104
	)

	-- 좌측 1층 어두운 차콜 벽돌 + 연회색 가로·엇갈림 줄눈(비화강석 brick_red!) + 기단 + 정방창 3개!
	plinth(F, -h, 0.65, 0.22, 0.145, rgb(124, 126, 130))
	wallJoints(F, -h + 0.08, 0.58, 0.24, 2.7, 0.18, 0.44, rgb(138, 138, 140), 0.146, {
		thick = 0.014,
		stagger = true,
	})
	for _, wu in { -8.6, -5.6, -2.6 } do
		gridWindow(F, wu, 1.82, 1.82, 1.32, {
			frame = darkFrame,
			glass = GLASS_DARK,
			cols = 2,
			w = 0.12,
			sill = SILL_COL,
		})
	end

	-- 우측 끝(+6.55..+10.05) 6.2m 깊이 실제 개방형 카포트 + 화강석 기둥 + 천장 LED + 주차 백색 SUV!
	local cpU0, cpU1 = 6.55, h - 0.65
	local cpMid, cpW = (cpU0 + cpU1) * 0.5, cpU1 - cpU0
	local cpDepth = 6.2
	local cpWallLook: Dress.Look = { color = rgb(62, 64, 68), material = CONCRETE }
	Dress.box(F, "CarPortFloor", cpMid, 0.05, -cpDepth * 0.5 + 0.2, cpW + 0.3, 0.1, cpDepth + 0.6, {
		color = rgb(146, 146, 144),
		material = CONCRETE,
	}, false)
	Dress.box(F, "CarPortCeil", cpMid, 2.98, -cpDepth * 0.5, cpW + 0.2, 0.14, cpDepth, cpWallLook)
	Dress.box(F, "CarPortWallL", cpU0 - 0.06, 1.5, -cpDepth * 0.5, 0.12, 3.0, cpDepth, cpWallLook)
	Dress.box(F, "CarPortWallR", cpU1 + 0.06, 1.5, -cpDepth * 0.5, 0.12, 3.0, cpDepth, cpWallLook)
	Dress.box(F, "CarPortBack", cpMid, 1.5, -cpDepth, cpW + 0.2, 3.0, 0.16, {
		color = rgb(36, 38, 42),
		material = CONCRETE,
	})
	local cpLampPieces: { BasePart } = {
		Dress.box(F, "CpL1", cpMid, 2.88, -1.8, 1.4, 0.05, 0.18, {
			color = rgb(248, 246, 236),
			material = Enum.Material.Neon,
		}),
		Dress.box(F, "CpL2", cpMid, 2.88, -4.4, 1.4, 0.05, 0.18, {
			color = rgb(248, 246, 236),
			material = Enum.Material.Neon,
		}),
	}
	safeWeld(F, cpLampPieces, "CarPortLights", {
		color = rgb(248, 246, 236),
		material = Enum.Material.Neon,
	}, false, false)
	Dress.box(F, "ParkingPierL", cpU0 - 0.3, 1.5, 0.1, 0.62, 3.0, 0.44, stone, true)
	Dress.box(F, "ParkingPierR", h - 0.34, 1.5, 0.1, 0.68, 3.0, 0.44, stone, true)
	-- 카포트 내부 주차 백색 SUV(PAIRS2 실측! 5파트 용접, CanCollide=false, door=2.0 에서 >5m 이격)
	local suvU, suvW = cpMid, -2.35
	local suvBodyLook: Dress.Look = { color = rgb(236, 238, 240), reflect = 0.04 }
	local suvTrimLook: Dress.Look = { color = rgb(30, 34, 40), material = METAL }
	local suvTireLook: Dress.Look = { color = rgb(26, 28, 32) }
	local suvHubLook: Dress.Look = { color = rgb(176, 180, 186), material = METAL }
	local suvBodyP: { BasePart } = {
		Dress.box(F, "SbLo", suvU, 0.69, suvW, 1.88, 0.68, 4.45, suvBodyLook),
		Dress.box(F, "SbHd", suvU, 1.01, suvW + 1.42, 1.82, 0.24, 1.42, suvBodyLook),
		Dress.box(F, "SbCb", suvU, 1.37, suvW - 0.35, 1.68, 0.66, 2.55, suvBodyLook),
	}
	safeWeld(F, suvBodyP, "CarPortSuvBody", suvBodyLook, false, true)
	local suvTrimP: { BasePart } = {
		Dress.box(F, "StWs", suvU, 1.37, suvW + 0.94, 1.58, 0.56, 0.08, suvTrimLook),
		Dress.box(F, "StSw", suvU, 1.37, suvW - 0.35, 1.72, 0.48, 2.25, suvTrimLook),
		Dress.box(F, "StGr", suvU, 0.71, suvW + 2.24, 1.18, 0.44, 0.08, suvTrimLook),
		Dress.box(F, "StBm", suvU, 0.41, suvW + 2.24, 1.84, 0.22, 0.12, suvTrimLook),
	}
	safeWeld(F, suvTrimP, "CarPortSuvTrim", suvTrimLook, false, false)
	local suvWheelP: { BasePart } = {}
	local suvHubP: { BasePart } = {}
	for _, du in { -0.88, 0.88 } do
		for _, dw in { -1.35, 1.35 } do
			local wh =
				Dress.box(F, "Swh", suvU + du, 0.44, suvW + dw, 0.24, 0.68, 0.68, suvTireLook)
			wh.Shape = Enum.PartType.Cylinder
			table.insert(suvWheelP, wh)
			local hb =
				Dress.box(F, "Shb", suvU + du * 1.03, 0.44, suvW + dw, 0.2, 0.4, 0.4, suvHubLook)
			hb.Shape = Enum.PartType.Cylinder
			table.insert(suvHubP, hb)
		end
	end
	safeWeld(F, suvWheelP, "CarPortSuvWheels", suvTireLook, false, true)
	safeWeld(F, suvHubP, "CarPortSuvHubs", suvHubLook, false, false)
	local suvLampP: { BasePart } = {
		Dress.box(F, "SlL", suvU - 0.7, 0.83, suvW + 2.24, 0.32, 0.14, 0.06, {
			color = rgb(248, 246, 234),
			material = Enum.Material.Neon,
		}),
		Dress.box(F, "SlR", suvU + 0.7, 0.83, suvW + 2.24, 0.32, 0.14, 0.06, {
			color = rgb(248, 246, 234),
			material = Enum.Material.Neon,
		}),
	}
	safeWeld(F, suvLampP, "CarPortSuvLights", {
		color = rgb(248, 246, 234),
		material = Enum.Material.Neon,
	}, false, false)

	-- 1층 전폭 크림-연녹 '경북요양병원'(An3_gGb0 실측: 자간 압축 + 우측 정렬) + 청록 '진료안내' 4줄 간판
	signBox(F, -3.85, 3.24, 0.2, 11.3, 0.98, rgb(138, 140, 134), creamFascia, {
		{
			text = "경북요양병원",
			color = darkGreen,
			stroke = rgb(24, 52, 36),
			x = 0.58,
			sx = 0.78,
			sy = 0.78,
			thick = 0.036,
		},
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 120 })
	signBox(F, 4.35, 3.24, 0.2, 4.75, 0.98, rgb(20, 86, 118), clinicBlue, {
		{
			text = "진\n료\n안\n내",
			color = rgb(214, 242, 198),
			x = 0.08,
			sx = 0.13,
			sy = 0.88,
			thick = 0.018,
		},
		{
			text = "노인성 질환 전문 병원\n치매 / 중풍(뇌졸중) / 물리치료\n24시간 간병인이 돌보는 병원\n(보호자가 필요하지 않는 병원)",
			color = WHITE,
			x = 0.56,
			sx = 0.8,
			sy = 0.86,
		},
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 220 })

	-- 북측 측면 도로(L=N, An3_gGb0:95 실측): 북서 모서리 청색 유리 계단탑 + 1층 창·간판 + 5층 현수막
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
		darkFrame,
		GLASS_BLUE,
		0.04
	)
	gridWindow(L, -2.1, 1.8, 14.8, 1.5, {
		frame = darkFrame,
		glass = GLASS_DARK,
		cols = 4,
		w = sideW,
	})
	signBox(L, -1.6, 3.24, 0.2, 11.2, 0.94, rgb(138, 140, 134), creamFascia, {
		{
			text = "경북요양병원",
			color = darkGreen,
			stroke = rgb(24, 52, 36),
			sx = 0.84,
			sy = 0.78,
			thick = 0.036,
		},
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 120 })
	local northSub = Dress.sign(L, 6.4, 3.24, 0.25, 4.4, 0.94, clinicBlue, {
		{ text = "노인성 질환 전문 병원", color = WHITE, sx = 0.9, sy = 0.62 },
	}, { lit = true })
	fitSignCanvas(
		northSub,
		4.4,
		0.94,
		{ { text = "노인성 질환 전문 병원", color = WHITE, sy = 0.62 } },
		120
	)
	local banner5F = Dress.sign(F, -h + 3.2, 15.6, 0.14, 5.8, 1.2, rgb(32, 96, 168), {
		{ text = "경북요양병원", color = WHITE, sx = 0.9, sy = 0.74, thick = 0.03 },
	}, { lit = true })
	fitSignCanvas(
		banner5F,
		5.8,
		1.2,
		{ { text = "경북요양병원", color = WHITE, sy = 0.74 } },
		128
	)

	-- 2~5층: 서측(F) 좌 2/3 청록 띠창 + 우 1/3 3연 좁은 세로창(PAIRS2 실측! gridWindow 로 파트 대폭 절감!)
	for fl = 2, 5 do
		local vy = fl1 + (fl - 2) * 3.35 + 1.85
		gridWindow(F, -2.6, vy, 15.0, 1.64, {
			frame = darkFrame,
			glass = GLASS_BLUE,
			cols = 5,
			rows = 2,
			sill = SILL_COL,
		})
		for k = 0, 2 do
			local su = 6.2 + k * 1.48
			local winH = if k == 2 then 1.22 else 1.64
			local winV = if k == 2 then vy + 0.21 else vy
			gridWindow(F, su, winV, 0.68, winH, {
				frame = darkFrame,
				glass = GLASS_BLUE,
				cols = 1,
				sill = SILL_COL,
			})
		end
		gridWindow(L, -1.9, vy, 17.6, 1.64, { frame = darkFrame, glass = GLASS_BLUE, cols = 4 })
		gridWindow(R, 0, vy, 20.6, 1.6, { frame = darkFrame, glass = GLASS_DARK, cols = 4 })
		gridWindow(B, 0, vy, 18.6, 1.6, { frame = darkFrame, glass = GLASS_DARK, cols = 4 })
	end
	downpipe(F, -h + 0.18, 0.1, fl1, 0.16)
	downpipe(F, -h + 0.18, fl1 + 0.15, totalH - 0.1, 0.05)
	downpipe(R, -b.D / 2 + 0.25, 0.1, fl1, 0.16)
	downpipe(R, -b.D / 2 + 0.25, fl1 + 0.15, totalH - 0.1, 0.05)
	acUnit(R, 0, 4.8, 0.0, true)
	roofGear(b, totalH, stone, -3.5)
end

-- ============================================================================
-- 4) 정우빌딩 (vw-395-011867, 25.3×17.9 5F, F=W R=S L=N B=E, ShopFloor cafe 보존)
--    PAIRS2/정우빌딩 + AUDIT.md L225 + 거리뷰 hDwjHh:356 · 0yDWRr:85:
--    서측(F=W) 좌측 드림디포(walkable door=-4.2 보존) + 남서 코너(F 우측 & R 좌측) 짙은 녹색 패널 +
--    돌출 0.74m 붉은 3D 'COFFEE BERRY' + 'COFFEE & DESSERT' 라이트박스(BuilderSans/noRichText 글리프 복구!) +
--    2~5층 코발트블루 커튼월·은색 입체 'ESTHETIA'(F/R 양면 선명 돌출!) + 양면 청록 경사 어닝 +
--    어두운 격자 쇼윈도 + 열린 목재 테라스·따뜻한 소형 램프 기둥·야외 카페 테이블!
-- ============================================================================
StandaloneBuildings["정우빌딩"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 18.0
	local whiteStone: Dress.Look = { color = rgb(154, 154, 156), family = "granite_panel" }
	local curtainDark: Dress.Look = { color = rgb(32, 68, 108), family = "metal_panel" }
	local cafeGreenLook: Dress.Look = { color = rgb(14, 92, 54), family = "painted_concrete" }
	local awningTeal = rgb(16, 134, 100)
	local berryRed = rgb(200, 30, 34)
	local depotBlue = rgb(24, 74, 156)
	local frameCol = rgb(30, 48, 72)
	local latticeCol = rgb(26, 30, 34)
	local deckLook: Dress.Look = { color = rgb(88, 56, 36), material = WOOD }
	local postLook: Dress.Look = { color = rgb(32, 34, 38), material = METAL }
	local lampGlowLook: Dress.Look = {
		color = rgb(255, 226, 152),
		material = Enum.Material.Neon,
	}

	-- facing="south", W=25.3 -> ShopFloor u∈[-12.65, -0.65], center=-6.65 -> doorAt=-4.2
	local b, hasShop, r0, r1, door = openGround(model, -4.2, fl1, whiteStone, true)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 2~5층 본체 + 파라펫 + 1F/2F 사이 진청색 강조 띠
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

	-- 1층 서측면(F=W): 좌측(북 -h..splitU, ShopFloor door=-4.2 보존) 드림디포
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
	local dSpan = splitU + h
	local dMidL = -h + dSpan * 0.27
	local dMidR = -h + dSpan * 0.74
	signBox(F, dMidL, 3.24, 0.2, dSpan * 0.44, 0.92, rgb(18, 56, 122), depotBlue, {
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
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 160 })
	signBox(F, dMidR, 3.24, 0.2, dSpan * 0.44, 0.92, rgb(18, 56, 122), depotBlue, {
		{ text = "드림디포", color = WHITE, x = 0.38, sx = 0.66, sy = 0.74, thick = 0.032 },
		{ text = "Dream\ndepot", color = rgb(250, 212, 68), x = 0.84, sx = 0.24, sy = 0.64 },
	}, { depth = 0.16, trim = 0.03, lit = true, canvasH = 148 })
	-- 2nd-angle 0yDWRr 실측: 드림디포 우측 청색 어닝(v=2.76, door=-4.2 통과 높이 2.52m 완전 보존!)
	ribbedAwning(F, dMidR, 2.76, dSpan * 0.44, 0.78, 0.3, depotBlue, rgb(18, 48, 104))
	local depotPoster = Dress.sign(F, -h + 2.6, 1.35, 0.22, 3.8, 1.4, rgb(236, 232, 224), {
		{
			text = "문구 · 사무용품\n드림디포",
			color = rgb(44, 64, 108),
			sy = 0.62,
			thick = 0.022,
		},
	}, { lit = false })
	fitSignCanvas(
		depotPoster,
		3.8,
		1.4,
		{ { text = "문구 · 사무용품\n드림디포", color = INK, sy = 0.62 } },
		148
	)

	-- 1층 남서 코너 COFFEE BERRY(F 우측): 짙은 녹색 패널 + 어두운 2단 격자 창 + 돌출 0.74m 붉은 3D 'COFFEE BERRY' + 청록 어닝 + 목재 테라스·램프 기둥!
	Dress.wall(F, "FrontCafe1F", splitU, h, 0, fl1, 0.14, cafeGreenLook)
	local cfMid, cfW = (splitU + h) * 0.5, h - splitU
	local warmDarkGlass = GLASS_WARM:Lerp(INK, 0.55)
	gridWindow(F, cfMid, 1.48, cfW - 0.75, 2.38, {
		frame = latticeCol,
		glass = warmDarkGlass,
		cols = 5,
		rows = 2,
		w = 0.115,
	})
	Dress.box(F, "BerryStripeF", cfMid, 3.26, 0.175, cfW - 0.3, 0.24, 0.07, { color = INK })
	local berryF = Dress.sign(F, cfMid, 3.26, 0.28, cfW - 0.55, 0.78, nil, {
		{
			text = "COFFEE BERRY",
			color = berryRed,
			sx = 0.94,
			sy = 0.86,
			stroke = rgb(52, 12, 16),
			thick = 0.038,
		},
	}, { lit = true })
	fitSignCanvas(
		berryF,
		cfW - 0.55,
		0.78,
		{ { text = "COFFEE BERRY", color = berryRed, sy = 0.86 } },
		116,
		true
	)
	ribbedAwning(F, cfMid, 2.78, cfW - 0.35, 0.96, 0.36, awningTeal, rgb(24, 42, 36))
	-- 열린 목재 테라스 데크(F, w=0..0.89m) + 용접 검은 기둥·가로 레일 + 용접 따뜻한 Neon 소형 램프 + 야외 테이블·의자
	Dress.box(F, "TerraceDeckF", cfMid + 0.45, 0.07, 0.45, cfW + 0.88, 0.14, 0.88, deckLook, true)
	local tpF: { BasePart } = {
		Dress.box(F, "PostBarF", cfMid + 0.1, 0.76, 0.84, cfW - 0.7, 0.03, 0.03, postLook),
	}
	local tlF: { BasePart } = {}
	for i = 0, 5 do
		local pu = splitU + 0.45 + (cfW - 0.7) * i / 5
		table.insert(tpF, Dress.box(F, "PostP", pu, 0.54, 0.84, 0.07, 0.84, 0.07, postLook))
		table.insert(tlF, Dress.box(F, "LampP", pu, 0.99, 0.84, 0.09, 0.075, 0.09, lampGlowLook))
	end
	safeWeld(F, tpF, "TerracePostsF", postLook, false, true)
	safeWeld(F, tlF, "TerraceLampsF", lampGlowLook, false, false)
	local cfTopP: { BasePart } = {}
	local cfLegP: { BasePart } = {}
	for _, tu in { splitU + 2.4, splitU + 5.8, splitU + 9.4 } do
		table.insert(cfTopP, Dress.box(F, "CtTop", tu, 0.76, 0.52, 0.62, 0.04, 0.62, deckLook))
		table.insert(cfLegP, Dress.box(F, "CtLeg", tu, 0.44, 0.52, 0.08, 0.62, 0.08, postLook))
		table.insert(
			cfLegP,
			Dress.box(F, "CtCh", tu - 0.48, 0.48, 0.52, 0.34, 0.56, 0.34, postLook)
		)
	end
	safeWeld(F, cfTopP, "CafeTableTopsF", deckLook, false, false)
	safeWeld(F, cfLegP, "CafeChairsF", postLook, false, false)

	-- 남측 코너면(R=S, fqVkjF 실측): 좌측 6.0m COFFEE BERRY 코너(중복 BerryStripeR 제거!) + 우측 11.5m '단향 해장국' 붉은 간판·쇼윈도·벤치!
	local cafeSpanR = 6.0
	Dress.wall(R, "SouthCafe1F", -b.D / 2, -b.D / 2 + cafeSpanR, 0, fl1, 0.14, cafeGreenLook)
	Dress.wall(R, "SouthEast1F", -b.D / 2 + cafeSpanR, b.D / 2, 0, fl1, 0.14, whiteStone)
	gridWindow(R, -b.D / 2 + cafeSpanR * 0.5, 1.79, cafeSpanR - 0.75, 1.8, {
		frame = latticeCol,
		glass = warmDarkGlass,
		cols = 3,
		rows = 2,
		w = 0.115,
	})
	Dress.box(
		R,
		"TakeoutTileR",
		-b.D / 2 + cafeSpanR * 0.5,
		0.48,
		0.165,
		cafeSpanR - 0.7,
		0.76,
		0.04,
		{
			color = rgb(212, 210, 206),
			family = "tile_large",
		}
	)
	local deckRStart = -b.D / 2
	local deckRLen = cafeSpanR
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
	local tpR: { BasePart } = {
		Dress.box(
			R,
			"PostBarR",
			deckRStart + deckRLen * 0.5,
			0.76,
			0.84,
			deckRLen - 0.5,
			0.03,
			0.03,
			postLook
		),
	}
	local tlR: { BasePart } = {}
	for i = 0, 3 do
		local pu = deckRStart + 0.25 + (deckRLen - 0.5) * i / 3
		table.insert(tpR, Dress.box(R, "PostP", pu, 0.54, 0.84, 0.07, 0.84, 0.07, postLook))
		table.insert(tlR, Dress.box(R, "LampP", pu, 0.99, 0.84, 0.09, 0.075, 0.09, lampGlowLook))
	end
	safeWeld(R, tpR, "TerracePostsR", postLook, false, true)
	safeWeld(R, tlR, "TerraceLampsR", lampGlowLook, false, false)

	-- 남측 코너 사각 백색 'COFFEE & DESSERT' 라이트박스 + 6.0m 청록 어닝
	signBox(R, -b.D / 2 + 1.25, 3.26, 0.22, 1.58, 1.08, INK, WHITE, {
		{ text = "COFFEE\n&\nDESSERT", color = INK, sx = 0.88, sy = 0.86, thick = 0.02 },
	}, { depth = 0.18, trim = 0.04, lit = true, canvasH = 220, noRichText = true })
	ribbedAwning(
		R,
		-b.D / 2 + cafeSpanR * 0.5,
		2.78,
		cafeSpanR - 0.3,
		0.96,
		0.36,
		awningTeal,
		rgb(24, 42, 36)
	)

	-- 남측 우측 점포 '단향 해장국'(fqVkjF 실측: 붉은 주황 간판 + 흰 프레임 양개 유리 + 붉은 하단 메뉴띠 + 원목 벤치, 전화번호 제외!)
	local dhU0, dhU1 = -b.D / 2 + cafeSpanR + 0.25, b.D / 2 - 0.4
	local dhMid, dhW = (dhU0 + dhU1) * 0.5, dhU1 - dhU0
	local dhRed = rgb(198, 46, 26)
	signBox(R, dhMid, 3.26, 0.2, dhW - 0.2, 0.98, rgb(146, 32, 20), dhRed, {
		{
			text = "단 향 해장국",
			color = rgb(26, 20, 18),
			x = 0.42,
			sx = 0.72,
			sy = 0.78,
			thick = 0.038,
		},
		{ text = "24시간 영업", color = WHITE, x = 0.87, sx = 0.24, sy = 0.48, thick = 0.02 },
	}, { depth = 0.16, trim = 0.035, lit = true, canvasH = 128 })
	glazing(R, dhU0 + 0.2, dhU1 - 0.2, 0.18, 2.52, 4, WHITE, GLASS_DARK, true, 0.12)
	Dress.box(R, "DanhyangRedStrip", dhMid, 0.82, 0.2, dhW - 0.6, 0.62, 0.02, { color = dhRed })
	local dhBenchPieces: { BasePart } = {
		Dress.box(R, "DhBnS", dhMid + 2.4, 0.44, 0.52, 1.55, 0.07, 0.42, deckLook),
		Dress.box(R, "DhBnL", dhMid + 1.78, 0.22, 0.52, 0.08, 0.44, 0.38, deckLook),
		Dress.box(R, "DhBnR", dhMid + 3.02, 0.22, 0.52, 0.08, 0.44, 0.38, deckLook),
	}
	safeWeld(R, dhBenchPieces, "DanhyangBench", deckLook, false, true)

	-- 2~5층 남서 코너 코발트블루 커튼월(용접 멀리언) + 서측 좌측 화강석 기둥 분할 + 돌출 은색 3D 'ESTHETIA' + 타 면 용접 창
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
	local stonePiersF: { BasePart } = {
		Dress.box(
			F,
			"StPier1",
			-9.6,
			(fl1 + totalH) * 0.5,
			0.09,
			0.52,
			totalH - fl1,
			0.14,
			whiteStone
		),
		Dress.box(
			F,
			"StPier2",
			-4.1,
			(fl1 + totalH) * 0.5,
			0.09,
			0.52,
			totalH - fl1,
			0.14,
			whiteStone
		),
	}
	safeWeld(F, stonePiersF, "WestStonePiers", whiteStone, false, true)
	for fl = 2, 5 do
		local vy = fl1 + (fl - 2) * 3.45 + 1.85
		gridWindow(F, -6.8, vy, 10.6, 1.75, {
			frame = frameCol,
			glass = GLASS_BLUE,
			cols = 3,
			sill = SILL_COL,
		})
		gridWindow(L, 0, vy, 15.6, 1.65, { frame = frameCol, glass = GLASS_DARK, cols = 4 })
		gridWindow(B, 0, vy, 22.8, 1.65, { frame = frameCol, glass = GLASS_DARK, cols = 4 })
	end
	local esthF = Dress.sign(F, 6.2, 5.25, 0.23, 8.4, 0.98, nil, {
		{
			text = "ESTHETIA",
			color = rgb(238, 242, 248),
			sx = 0.92,
			sy = 0.84,
			stroke = INK,
			thick = 0.036,
		},
	}, { lit = true })
	fitSignCanvas(esthF, 8.4, 0.98, { { text = "ESTHETIA", color = WHITE, sy = 0.84 } }, 120, true)
	local esthR = Dress.sign(R, -b.D / 2 + 4.55, 5.25, 0.23, 7.8, 0.98, nil, {
		{
			text = "ESTHETIA",
			color = rgb(238, 242, 248),
			sx = 0.92,
			sy = 0.84,
			stroke = INK,
			thick = 0.036,
		},
	}, { lit = true })
	fitSignCanvas(esthR, 7.8, 0.98, { { text = "ESTHETIA", color = WHITE, sy = 0.84 } }, 120, true)
	downpipe(F, -h + 0.18, 0.1, fl1, 0.16)
	downpipe(F, -h + 0.18, fl1 + 0.15, totalH - 0.1, 0.05)
	downpipe(L, b.D / 2 - 0.25, 0.1, fl1, 0.16)
	downpipe(L, b.D / 2 - 0.25, fl1 + 0.15, totalH - 0.1, 0.05)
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
	local eroomTowerLbls: { Dress.Label } = {
		{ text = "이\n룸\n어\n학\n원", color = rgb(78, 52, 42), sy = 0.88, thick = 0.02 },
	}
	local eroomTower = Dress.sign(towerFace, 1.25, 5.2, 0.14, 1.15, 2.1, WHITE, eroomTowerLbls, {
		lit = false,
	})
	fitSignCanvas(eroomTower, 1.15, 2.1, eroomTowerLbls, 220)

	-- 1층·2층 정면 유리(F=S, 강남5길 변, gridWindow 파트 절감!) + 점포 기둥 분할 + 짙은 갈색 벽돌 코니스 띠
	local brickBandLook: Dress.Look = { color = rgb(94, 62, 46), family = "brick_red" }
	glazing(F, -h + 0.5, -towerW / 2 - 0.35, 0.14, 2.62, 8, frameCol, GLASS_DARK, true, 0.05)
	glazing(F, towerW / 2 + 0.35, h - 0.5, 0.14, 2.62, 7, frameCol, GLASS_DARK, true, 0.05)
	gridWindow(F, (-h + 0.8 - towerW / 2 - 0.5) * 0.5, 5.1, h - towerW / 2 - 1.3, 1.9, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 6,
		sill = SILL_COL,
	})
	gridWindow(F, (towerW / 2 + 0.5 + h - 0.8) * 0.5, 5.1, h - towerW / 2 - 1.3, 1.9, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 6,
		sill = SILL_COL,
	})
	Dress.box(F, "BrickCornice1F", 0, 3.74, 0.06, b.W + 0.08, 0.18, 0.12, brickBandLook)
	Dress.box(F, "BrickCornice2F", 0, 6.24, 0.06, b.W + 0.08, 0.18, 0.12, brickBandLook)
	for _, pu in { -18.05, -13.25, -8.45, 9.65, 16.25 } do
		Dress.box(F, "BayPier", pu, 1.4, 0.1, 0.24, 2.8, 0.14, brickWarm)
	end

	-- 1층 서(-u) → 동(+u) 8개 실측 점포 간판 + 어닝(fitSignCanvas 전면 적용, 7번 아루축산 오타 수정, 전화번호·로고 0건)
	local function shopSign(
		f: Dress.Face,
		u: number,
		v: number,
		w: number,
		su: number,
		sv: number,
		bg: Color3?,
		labels: { Dress.Label },
		lit: boolean,
		noRichText: boolean?
	)
		local p = Dress.sign(f, u, v, w, su, sv, bg, labels, { lit = lit })
		fitSignCanvas(p, su, sv, labels, 128, noRichText)
	end
	-- 1) 도깨비 숯불구이 (-22.8..-18.1)
	shopSign(F, -20.45, 3.16, 0.14, 4.6, 0.84, rgb(42, 38, 36), {
		{
			text = "도깨비 숯불구이",
			color = rgb(246, 236, 214),
			sx = 0.92,
			sy = 0.68,
			thick = 0.026,
		},
	}, true)
	Dress.awning(F, -20.45, 2.7, 4.4, 0.62, 0.3, rgb(138, 32, 38))
	-- 2) 까츄크림 (-18.0..-13.3, OC6Aw3 실측: 노랑-주황 바탕 + 남색 어닝)
	shopSign(F, -15.65, 3.16, 0.14, 4.6, 0.84, rgb(236, 174, 38), {
		{
			text = "까츄크림",
			color = rgb(36, 48, 96),
			sx = 0.86,
			sy = 0.76,
			stroke = WHITE,
			thick = 0.03,
		},
	}, true)
	Dress.awning(F, -15.65, 2.7, 4.4, 0.62, 0.3, rgb(24, 52, 116))
	-- 3) 현진세탁 (-13.2..-8.5, OC6Aw3 실측: 짙은 청록 바탕 + 노랑 글씨 + 청색 어닝)
	shopSign(F, -10.85, 3.16, 0.14, 4.6, 0.84, rgb(20, 88, 92), {
		{ text = "현진세탁", color = rgb(248, 226, 62), sx = 0.88, sy = 0.76, thick = 0.03 },
	}, true)
	Dress.awning(F, -10.85, 2.7, 4.4, 0.62, 0.3, rgb(30, 88, 158))
	-- 4) Hair. 정유 + DAYLONG COFFEE (-8.4..-3.8)
	shopSign(F, -6.1, 3.38, 0.14, 4.5, 0.44, rgb(238, 240, 244), {
		{ text = "Hair. 정유", color = rgb(40, 56, 92), sx = 0.86, sy = 0.76, thick = 0.022 },
	}, true)
	shopSign(F, -6.1, 2.9, 0.14, 4.5, 0.44, rgb(34, 38, 44), {
		{ text = "DAYLONG COFFEE", color = WHITE, sx = 0.9, sy = 0.72 },
	}, true, true)
	-- 5) 중앙 타워: 현진 음악학원
	shopSign(towerFace, 0, 3.16, 0.14, 6.4, 0.84, rgb(174, 170, 196), {
		{ text = "현진 음악학원", color = WHITE, sx = 0.88, sy = 0.72, thick = 0.028 },
	}, true)
	-- 6) 탁구클럽 (+3.8..+9.6)
	shopSign(F, 6.7, 3.16, 0.14, 5.6, 0.84, rgb(240, 238, 232), {
		{ text = "탁구클럽", color = rgb(36, 62, 108), sx = 0.86, sy = 0.76, thick = 0.03 },
	}, true)
	-- 7) 아루축산 (+9.7..+16.2, 0CQfLM 실측 오타 수정!)
	shopSign(F, 12.95, 3.16, 0.14, 6.3, 0.84, rgb(42, 30, 28), {
		{
			text = "아루축산",
			color = rgb(244, 194, 72),
			sx = 0.84,
			sy = 0.76,
			stroke = rgb(168, 38, 34),
			thick = 0.032,
		},
	}, true)
	-- 8) 현진마트 (+16.3..+22.8)
	shopSign(F, 19.55, 3.16, 0.14, 6.3, 0.84, rgb(34, 118, 66), {
		{ text = "현진마트", color = rgb(252, 232, 76), sx = 0.86, sy = 0.76, thick = 0.03 },
	}, true)
	Dress.awning(F, 19.55, 2.7, 5.8, 0.62, 0.3, rgb(28, 102, 58))

	-- 2층 창문 학원·미용실 표기(fitSignCanvas 적용!)
	shopSign(F, -19.8, 5.1, 0.16, 4.4, 1.35, WHITE, {
		{
			text = "음악학원",
			color = rgb(32, 68, 136),
			y = 0.38,
			sx = 0.88,
			sy = 0.56,
			thick = 0.026,
		},
		{ text = "피아노 · 바이올린", color = INK, y = 0.78, sx = 0.88, sy = 0.28 },
	}, false)
	shopSign(F, -8.2, 5.1, 0.16, 4.2, 1.2, rgb(238, 240, 244), {
		{ text = "Hair. 정유", color = rgb(44, 58, 92), sx = 0.88, sy = 0.66, thick = 0.024 },
	}, false)
	shopSign(F, 9.2, 5.1, 0.16, 5.8, 1.2, WHITE, {
		{ text = "이룸 어학원", color = rgb(78, 52, 42), sx = 0.9, sy = 0.68, thick = 0.026 },
	}, false)
	shopSign(F, 18.8, 5.1, 0.16, 5.8, 1.2, WHITE, {
		{ text = "이룸 어학원", color = rgb(78, 52, 42), sx = 0.9, sy = 0.68, thick = 0.026 },
	}, false)
	local eroomBladeLbls: { Dress.Label } = {
		{ text = "이\n룸\n어\n학\n원", color = rgb(78, 52, 42), sy = 0.86, thick = 0.022 },
	}
	local eroomBlade = Dress.blade(F, h - 0.3, 4.9, 0.62, 2.4, WHITE, eroomBladeLbls)
	fitSignCanvas(eroomBlade, 0.62, 2.4, eroomBladeLbls, 220)

	-- 동측 박공면(R=E, 572TSc:266 실측: 이룸 어학원 박공·2층 창 표기 + 1층 현진마트·좌측 에버빌 세로간판) + 후면·서측
	glazing(R, -b.D / 2 + 0.5, b.D / 2 - 0.5, 0.14, 2.52, 4, frameCol, GLASS_DARK, true, 0.05)
	signBox(R, 0, 3.16, 0.12, b.D - 0.6, 0.88, rgb(22, 92, 48), rgb(28, 114, 62), {
		{
			text = "현진마트",
			color = rgb(250, 224, 52),
			stroke = rgb(16, 64, 34),
			sy = 0.72,
			thick = 0.03,
		},
	}, { depth = 0.16, trim = 0.04, trimCol = rgb(236, 206, 46), lit = true, canvasH = 128 })
	Dress.box(
		R,
		"MartYellowStrip",
		0,
		2.6,
		0.12,
		b.D - 0.52,
		0.12,
		0.16,
		{ color = rgb(236, 206, 46), material = METAL },
		false
	)
	rectBlade(
		R,
		-b.D / 2 + 0.25,
		4.92,
		0.58,
		2.2,
		rgb(236, 206, 46),
		{ { text = "에\n버\n빌", color = rgb(26, 86, 44), sy = 0.76, thick = 0.02 } },
		{ frameCol = rgb(196, 168, 34), lit = true, canvasH = 128 }
	)
	gridWindow(R, 0, 5.08, 7.2, 1.75, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 3,
		sill = SILL_COL,
	})
	local eroomWinLabels: { Dress.Label } = {
		{ text = "이룸 어학원", color = rgb(36, 56, 118), sx = 0.9, sy = 0.68, thick = 0.024 },
	}
	for _, eu in { -1.75, 1.75 } do
		local wp = Dress.sign(R, eu, 5.1, 0.16, 3.15, 1.12, WHITE, eroomWinLabels, { lit = false })
		fitSignCanvas(wp, 3.15, 1.12, eroomWinLabels, 128)
	end
	signBox(R, 0, 7.55, 0.05, 2.35, 1.35, rgb(196, 202, 212), WHITE, {
		{
			text = "이룸\n어학원",
			color = rgb(36, 56, 118),
			y = 0.44,
			sx = 0.86,
			sy = 0.72,
			thick = 0.024,
		},
		{ text = "2F", color = rgb(72, 84, 112), y = 0.87, sx = 0.4, sy = 0.16 },
	}, { depth = 0.1, trim = 0.035, trimCol = rgb(78, 92, 118), lit = false, canvasH = 128 })
	gridWindow(B, 0, 5.05, b.W - 4.0, 1.7, { frame = frameCol, glass = GLASS_DARK, cols = 8 })
	gridWindow(L, 0, 5.05, 6.8, 1.7, { frame = frameCol, glass = GLASS_DARK, cols = 3 })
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

	-- 북측 주도로면(B=N, 강남5길 — 0cRVCr:195 실측, gridWindow 파트 절감 + fitSignCanvas 전면 적용!)
	glazing(B, -h + 0.6, h - 0.6, 0.14, 2.75, 8, frameCol, GLASS_DARK, true, 0.05)
	gridWindow(B, 0, 5.18, b.W - 1.4, 1.85, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 8,
		sill = SILL_COL,
	})
	gridWindow(B, 0, 8.55, b.W - 1.4, 1.8, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 8,
		sill = SILL_COL,
	})

	-- 1F: CU(보라+라임+보라 어닝) · 정상회타운 · 사랑약국(전화번호 제외)
	Dress.box(B, "CUCase", -6.2, 3.26, 0.12, 11.4, 0.9, 0.16, { color = purple })
	Dress.box(B, "CULime", -5.2, 3.08, 0.21, 9.0, 0.24, 0.04, { color = lime })
	local cuSign = Dress.sign(B, -10.2, 3.28, 0.24, 2.8, 0.78, purple, {
		{ text = "CU", color = WHITE, sx = 0.86, sy = 0.78, stroke = lime, thick = 0.032 },
	}, { lit = true })
	fitSignCanvas(cuSign, 2.8, 0.78, { { text = "CU", color = WHITE, sy = 0.78 } }, 112, true)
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
	local hiMathB = Dress.sign(B, 7.1, 5.2, 0.16, 9.8, 1.4, rgb(224, 226, 224), {
		{
			text = "하  이  수  학",
			color = rgb(32, 58, 108),
			sx = 0.92,
			sy = 0.68,
			thick = 0.03,
		},
	}, { lit = false })
	fitSignCanvas(
		hiMathB,
		9.8,
		1.4,
		{ { text = "하  이  수  학", color = rgb(32, 58, 108), sy = 0.68 } },
		128
	)

	-- 3F: 용인대 천하무적 태권도(0cRVCr:195 실측 8글자 청·적 타일 + 상단 간판!)
	local tkdSign = Dress.sign(B, 0, 8.55, 0.16, 22.8, 1.38, rgb(42, 46, 52), {
		{
			text = '<font color="#5488D8">용 인 대</font> <font color="#D84646">천 하 무 적</font> <font color="#5488D8">태 권 도</font>',
			color = WHITE,
			sx = 0.96,
			sy = 0.74,
			thick = 0.032,
		},
	}, { lit = true })
	fitSignCanvas(
		tkdSign,
		22.8,
		1.38,
		{ { text = "용 인 대 천 하 무 적 태 권 도", color = WHITE, sy = 0.74 } },
		128
	)

	-- 동측 진입로면(R=E, dDrF3ghUoxWs760MXVUl5g 실측: 1F 우측 'Nice to CU' + 화강석 '석미한아름아파트' 표지석·회양목 + 2F 중앙 '하이수학' + 3F '희망미술'!)
	glazing(R, 0.6, b.D / 2 - 0.7, 0.14, 2.75, 3, frameCol, GLASS_DARK, true, 0.05)
	gridWindow(R, -4.6, 5.15, 3.6, 1.75, {
		frame = frameCol,
		glass = GLASS_DARK,
		cols = 2,
		sill = SILL_COL,
	})
	gridWindow(R, 4.6, 5.15, 3.6, 1.75, {
		frame = frameCol,
		glass = GLASS_DARK,
		cols = 2,
		sill = SILL_COL,
	})
	gridWindow(R, 0, 8.52, b.D - 1.6, 1.75, {
		frame = frameCol,
		glass = GLASS_BLUE,
		cols = 5,
		sill = SILL_COL,
	})
	signBox(R, 3.85, 3.25, 0.12, 6.4, 0.88, rgb(74, 38, 122), purple, {
		{ text = "Nice to CU", color = WHITE, sx = 0.86, sy = 0.74, stroke = lime, thick = 0.03 },
	}, { depth = 0.14, trim = 0.035, lit = true, canvasH = 120, noRichText = true })
	Dress.box(R, "EastCULime", 3.85, 2.8, 0.24, 6.4, 0.14, 0.04, { color = lime })
	signBox(R, 0, 5.15, 0.1, 4.6, 1.68, rgb(176, 174, 168), rgb(242, 240, 232), {
		{
			text = "맞춤형 영재관리 솔루션",
			color = rgb(62, 74, 102),
			y = 0.24,
			sx = 0.9,
			sy = 0.26,
		},
		{
			text = "하이수학",
			color = rgb(28, 56, 118),
			y = 0.68,
			sx = 0.88,
			sy = 0.64,
			thick = 0.036,
		},
	}, { depth = 0.12, trim = 0.03, lit = false, canvasH = 128 })
	signBox(R, 0, 9.72, 0.12, 9.2, 0.96, rgb(32, 74, 146), rgb(238, 244, 250), {
		{ text = "희망미술", color = rgb(32, 76, 152), sx = 0.82, sy = 0.76, thick = 0.034 },
	}, { depth = 0.14, trim = 0.035, lit = true, canvasH = 128 })
	-- 동측 화강석 '석미한아름아파트' 표지석 + 단정형 회양목(dDrF3gh 실측, CanCollide=false)
	Dress.box(R, "AptMonumentBase", -3.8, 0.24, 1.15, 3.2, 0.48, 0.56, {
		color = rgb(118, 120, 124),
		family = "granite_panel",
	}, false)
	Dress.box(R, "AptMonumentStone", -3.8, 1.12, 1.15, 2.8, 1.28, 0.36, {
		color = rgb(146, 148, 152),
		family = "granite_panel",
	}, false)
	local monLbls: { Dress.Label } = {
		{
			text = "석미한아름아파트",
			color = rgb(34, 38, 44),
			sx = 0.9,
			sy = 0.56,
			thick = 0.025,
		},
	}
	local monSign = Dress.sign(R, -3.8, 1.18, 1.36, 2.55, 0.72, nil, monLbls, { lit = false })
	fitSignCanvas(monSign, 2.55, 0.72, monLbls, 112)
	for _, su in { -5.3, -2.3 } do
		placeFaceShrub(
			R,
			su,
			0.02,
			1.15,
			V(1.15, 0.62, 0.68),
			"boxwood",
			rgb(52, 90, 40),
			"MonShrub"
		)
	end

	-- 남측(F=S, 단지 안쪽) · 서측(L=W, gridWindow 로 파트 대폭 절감!) + 배수관 + 실외기 + 옥탑·물탱크
	for _, flY in { 1.5, 5.1, 8.5 } do
		gridWindow(F, 0, flY, b.W - 2.4, 1.6, { frame = frameCol, glass = GLASS_DARK, cols = 4 })
		gridWindow(L, 0, flY, b.D - 2.4, 1.6, { frame = frameCol, glass = GLASS_DARK, cols = 3 })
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
-- Batch 2 전용 정밀 한옥 기와 우진각 지붕(흰 처마 소핏 + 5단 완만 기와 + 용접 용마루/추녀마루/치켜올림 처마끝)
local function hanokRoofFine(
	f: Dress.Face,
	w: number,
	d: number,
	topY: number,
	roofLook: Dress.Look,
	ridgeCol: Color3?
)
	local ov = 0.76
	Dress.box(f, "EaveSoffit", 0, topY + 0.05, -d * 0.5, w + ov - 0.08, 0.1, d + ov - 0.08, {
		color = rgb(228, 226, 220),
	})
	local layers = 5
	for i = 0, layers - 1 do
		local t = i / (layers - 1)
		local rw = math.max(1.0, (w + ov) * (1 - t * 0.64))
		local rd = math.max(0.75, (d + ov) * (1 - t * 0.74))
		Dress.box(
			f,
			"TileRoof_" .. tostring(i),
			0,
			topY + 0.16 + i * 0.175,
			-d * 0.5,
			rw,
			0.18,
			rd,
			roofLook,
			i == 0
		)
	end
	local ridgeLook: Dress.Look = {
		color = ridgeCol or roofLook.color:Lerp(INK, 0.16),
		family = "roof_tile",
	}
	local rLen = math.max(0.95, w - 2.0)
	local ridgeY = topY + 0.16 + (layers - 1) * 0.175 + 0.14
	local ridgePieces: { BasePart } = {
		Dress.box(f, "RoofRidge", 0, ridgeY, -d * 0.5, rLen, 0.18, 0.24, ridgeLook),
	}
	for _, s in { -1, 1 } do
		table.insert(
			ridgePieces,
			Dress.box(
				f,
				"RidgeFinial",
				s * (rLen * 0.5 + 0.06),
				ridgeY + 0.11,
				-d * 0.5,
				0.15,
				0.26,
				0.24,
				ridgeLook
			)
		)
	end
	-- 4개 모서리 추녀마루 + 살짝 치켜올린 처마 끝날개
	local hw = (w + ov) * 0.5
	local hd = (d + ov) * 0.5
	local rx0 = rLen * 0.45
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p0 = V(sx * rx0, ridgeY - 0.02, -d * 0.5)
			local p1 = V(sx * (hw + 0.04), topY + 0.2, -d * 0.5 + sz * (hd + 0.04))
			local delta = p1 - p0
			local mid = (p0 + p1) * 0.5
			local hip = Dress.box(
				f,
				"HipRidge",
				mid.X,
				mid.Y,
				mid.Z,
				0.14,
				0.15,
				delta.Magnitude,
				ridgeLook
			)
			hip.CFrame = f.cf * CFrame.lookAt(mid * SPM, p1 * SPM)
			table.insert(ridgePieces, hip)
			-- 치켜올린 한옥 추녀 끝 장식
			local tipDir = V(sx * 0.16, 0.08, sz * 0.16)
			local tipPos = p1 + tipDir * 0.5
			local tip =
				Dress.box(f, "EaveTip", tipPos.X, tipPos.Y, tipPos.Z, 0.16, 0.12, 0.26, ridgeLook)
			tip.CFrame = f.cf * CFrame.lookAt(tipPos * SPM, (p1 + tipDir) * SPM)
			table.insert(ridgePieces, tip)
		end
	end
	safeWeld(f, ridgePieces, "HanokRidges", ridgeLook, false, true)
end

-- Batch 2 전용 한국 봄 벚나무(용접 수간·가지 + 분홍 PBR 식생 꽃관, CanCollide=false, 구 금지)
local function placeCherryTree(f: Dress.Face, u: number, w: number, scale: number)
	local barkLook: Dress.Look = { color = rgb(68, 52, 44), material = Enum.Material.Wood }
	local h = 3.2 * scale
	local trunkPieces: { BasePart } = {
		Dress.box(f, "CherryTrunk", u, h * 0.42, w, 0.24 * scale, h * 0.84, 0.24 * scale, barkLook),
	}
	local branchSpecs = {
		{ du = -0.58 * scale, dw = 0.22 * scale, dy = h * 0.72 },
		{ du = 0.55 * scale, dw = -0.25 * scale, dy = h * 0.78 },
		{ du = 0.08 * scale, dw = 0.48 * scale, dy = h * 0.82 },
	}
	for _, br in branchSpecs do
		local p0 = V(u, h * 0.58, w)
		local p1 = V(u + br.du, br.dy + 0.45 * scale, w + br.dw)
		local mid = (p0 + p1) * 0.5
		local bLen = (p1 - p0).Magnitude
		local bPart = Dress.box(
			f,
			"CherryBranch",
			mid.X,
			mid.Y,
			mid.Z,
			0.11 * scale,
			0.11 * scale,
			bLen,
			barkLook
		)
		bPart.CFrame = f.cf * CFrame.lookAt(mid * SPM, p1 * SPM)
		table.insert(trunkPieces, bPart)
	end
	safeWeld(f, trunkPieces, "CherryWood", barkLook, false, true)

	local pinkA = rgb(234, 204, 216)
	local pinkB = rgb(242, 220, 228)
	local clusters = {
		{ du = 0, dv = h * 0.84, dw = 0, sz = V(2.6, 1.55, 2.4) * scale, col = pinkB },
		{
			du = -0.95 * scale,
			dv = h * 0.7,
			dw = 0.35 * scale,
			sz = V(1.9, 1.25, 1.8) * scale,
			col = pinkA,
		},
		{
			du = 0.92 * scale,
			dv = h * 0.74,
			dw = -0.32 * scale,
			sz = V(1.85, 1.2, 1.75) * scale,
			col = pinkA,
		},
		{
			du = 0.15 * scale,
			dv = h * 0.68,
			dw = 0.72 * scale,
			sz = V(1.65, 1.1, 1.65) * scale,
			col = pinkB,
		},
	}
	for _, cl in clusters do
		placeFaceShrub(f, u + cl.du, cl.dv, w + cl.dw, cl.sz, "boxwood", cl.col, "CherryBlossom")
	end
end

local function dressHanokGuardhouse(
	model: Model,
	roofCol: Color3,
	labelText: string?,
	winW: number?,
	winCols: number?
): Dress.Building?
	-- 현진에버빌 1차(vw-212) · 3차 중앙(vw-333) 공통 한옥형 경비실(PAIRS2/현진에버빌 & 3차 실측!):
	-- 밝은 거친 모자이크 석재 + 짙은 줄눈 용접 그리드 + 좁은 적갈색 벽돌 코너 기둥·프리즈·기단 +
	-- 청록 관측창(하단 환기 트랜섬 바 포함) + 한식 회색 기와 우진각 지붕(추녀마루·치켜올림 처마끝)!
	local b = openSolid(model)
	if not b then
		return nil
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 2.95
	local mosaicStone: Dress.Look =
		{ color = rgb(202, 198, 188), material = Enum.Material.Cobblestone }
	local brickTrim: Dress.Look = { color = rgb(102, 64, 54), family = "brick_red" }
	local roofLook: Dress.Look = { color = roofCol, family = "roof_tile" }
	local frameCol = rgb(32, 54, 48)
	local sillCol = rgb(176, 174, 168)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, mosaicStone)
	for _, f in { F, R, L, B } do
		local fw = f.width
		Dress.box(f, "BrickPlinth", 0, 0.14, 0.04, fw + 0.08, 0.28, 0.08, brickTrim)
		Dress.box(f, "BrickFrieze", 0, wallH - 0.13, 0.04, fw + 0.08, 0.26, 0.08, brickTrim)
		for _, s in { -1, 1 } do
			Dress.box(
				f,
				"CornerPier",
				s * (fw * 0.5 - 0.21),
				wallH * 0.5,
				0.045,
				0.42,
				wallH,
				0.09,
				brickTrim
			)
		end
		-- 거친 자연석 모자이크 어두운 줄눈 패턴(Cobblestone 외벽, 면당 용접 1~2파트)
		wallJoints(
			f,
			-fw * 0.5 + 0.44,
			fw * 0.5 - 0.44,
			0.3,
			wallH - 0.28,
			0.28,
			0.38,
			rgb(56, 52, 48),
			0.014,
			{ thick = 0.026, stagger = true }
		)
	end
	hanokRoofFine(F, b.W, b.D, wallH, roofLook)

	-- 짙은 녹색 프레임 관측창 + 하단 수평 환기창 바(v=1.32)
	local fwSpan = winW or math.max(1.4, b.W - 1.7)
	gridWindow(F, 0, 1.66, fwSpan, 1.24, {
		frame = frameCol,
		glass = GLASS_GREEN,
		cols = winCols or 3,
		rows = 1,
		w = 0.02,
		sill = sillCol,
	})
	Dress.box(
		F,
		"GuardVentBar",
		0,
		1.32,
		0.1,
		fwSpan,
		0.055,
		0.06,
		{ color = frameCol, material = METAL },
		false
	)
	local swSpan = math.max(1.2, b.D - 1.7)
	for _, sf in { R, L } do
		gridWindow(sf, 0, 1.66, swSpan, 1.24, {
			frame = frameCol,
			glass = GLASS_GREEN,
			cols = 2,
			rows = 1,
			w = 0.02,
			sill = sillCol,
		})
	end
	recessedDoor(B, "GuardDoor", 0, 0.04, 1.15, 2.15, frameCol, GLASS_DARK, 0.04)
	if labelText then
		local lbls: { Dress.Label } = {
			{ text = labelText, color = WHITE, sy = 0.78, stroke = INK, thick = 0.02 },
		}
		local lp = Dress.sign(F, 0, 2.6, 0.1, 1.65, 0.34, nil, lbls, { lit = false })
		fitSignCanvas(lp, 1.65, 0.34, lbls, 104)
	end
	downpipe(B, h - 0.18, 0.08, wallH, 0.08)
	return b
end

local function dressEverville1Guard(model: Model)
	-- 572TScX7PGGgqk6WD7fC1A 실측: 전면 프리즈에 '경비실' 글자 없음!
	local b = dressHanokGuardhouse(model, rgb(78, 86, 98), nil)
	if not b then
		return
	end
	-- 우측(R) 정원 단정형 회양목 생울타리 3단(PAIRS2/현진에버빌 우측 화단 실측, PBR 식생, CanCollide=false)
	local R = b.right
	placeFaceShrub(
		R,
		-1.35,
		0.02,
		0.65,
		V(2.1, 0.62, 0.95),
		"hedge",
		rgb(54, 92, 40),
		"GuardHedge1"
	)
	placeFaceShrub(R, 0.45, 0.02, 0.95, V(2.4, 0.88, 1.1), "hedge", rgb(48, 84, 36), "GuardHedge2")
	placeFaceShrub(
		R,
		1.85,
		0.02,
		0.58,
		V(1.5, 0.52, 0.8),
		"boxwood",
		rgb(60, 100, 44),
		"GuardHedge3"
	)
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
	local offLabels: { Dress.Label } = {
		{ text = "관리사무소", color = WHITE, sx = 0.88, sy = 0.72, thick = 0.022 },
	}
	local offSign =
		Dress.sign(L, -7.2, 2.74, 0.68, 2.8, 0.46, rgb(44, 72, 58), offLabels, { lit = false })
	fitSignCanvas(offSign, 2.8, 0.46, offLabels, 112)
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
	local libLabels: { Dress.Label } = {
		{
			text = "작은도서관",
			color = rgb(42, 76, 46),
			y = 0.4,
			sx = 0.88,
			sy = 0.58,
			thick = 0.028,
		},
		{ text = "Small Library", color = rgb(58, 92, 54), y = 0.78, sx = 0.76, sy = 0.24 },
	}
	local libSign =
		Dress.sign(L, 7.0, 4.95, 0.16, 6.4, 1.48, rgb(186, 224, 134), libLabels, { lit = false })
	fitSignCanvas(libSign, 6.4, 1.48, libLabels, 128)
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
-- 11) 현진에버빌2차 ×1 (vw-226-051898 경비실 + 봄 벚나무 — 아파트동 vw-227..230 절대 비접촉)
--     PAIRS2/현진에버빌2차 (_MOF6o:173): 밝은 흰 스타코 + 따뜻한 적갈색 기와 지붕·돌출 흰 처마 소핏 +
--     넓은 암회색 관측창 + 기단 + 측면 회양목 화단 + 경비실 좌·후면 분홍 만개 벚나무 2주.
-- ============================================================================
local function dressEverville2Guard(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 2.95
	local stucco: Dress.Look = { color = rgb(214, 212, 208), family = "dryvit" }
	local whiteEave: Dress.Look = { color = rgb(238, 238, 234) }
	local roofLook: Dress.Look = { color = rgb(118, 56, 44), family = "roof_tile" }
	local frameCol = rgb(40, 44, 48)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, stucco)
	-- 흰 돌출 처마 소핏(0.35m 돌출) + 적갈색 기와 박공지붕·박공벽 밀착
	Dress.box(
		F,
		"WhiteEaveSoffit",
		0,
		wallH + 0.06,
		-b.D * 0.5,
		b.W + 0.7,
		0.14,
		b.D + 0.7,
		whiteEave
	)
	Dress.gable(F, "GableF", wallH + 0.1, b.W, 1.15, 0.24, stucco)
	Dress.gable(B, "GableB", wallH + 0.1, b.W, 1.15, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH + 0.1, 1.15, 0.35, roofLook)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.34, 0.04, rgb(56, 58, 62))
	end

	-- lGTRZn3X / _MOF6oaxa- 실측: 전폭 3분할 어두운 리본창(경비실 글자 제거!) + 북서 박공면 '주차장 출입구 3' 포털
	gridWindow(F, 0, 1.66, b.W - 0.8, 1.25, {
		frame = frameCol,
		glass = GLASS_DARK,
		cols = 3,
		rows = 1,
		w = 0.02,
		sill = rgb(168, 168, 166),
	})
	for _, sf in { R, L } do
		gridWindow(sf, 0, 1.66, math.min(2.4, b.D - 1.1), 1.25, {
			frame = frameCol,
			glass = GLASS_DARK,
			cols = 2,
			rows = 1,
			w = 0.02,
			sill = rgb(168, 168, 166),
		})
	end
	recessedDoor(B, "GuardDoor", 0, 0.04, 1.45, 2.22, frameCol, GLASS_DARK, 0.04)
	signBox(
		B,
		0,
		2.62,
		0.08,
		2.35,
		0.36,
		rgb(42, 46, 52),
		rgb(48, 52, 58),
		{ { text = "주차장 출입구 3", color = WHITE, sy = 0.72, thick = 0.022 } },
		{ depth = 0.08, trim = 0.025, trimCol = rgb(164, 168, 174), lit = true, canvasH = 104 }
	)

	-- 전면·측면 단정형 회양목 화단 + 좌·우측 정원 봄 벚나무 2주(AUDIT L225, CanCollide=false)
	placeFaceShrub(R, 0, 0.02, 0.38, V(2.8, 0.72, 0.48), "hedge", rgb(54, 92, 42), "GuardHedgeR")
	placeFaceShrub(
		F,
		-h + 0.85,
		0.02,
		0.38,
		V(1.3, 0.62, 0.44),
		"boxwood",
		rgb(58, 96, 44),
		"GuardHedgeF"
	)
	placeCherryTree(F, -h - 1.35, -1.2, 1.15)
	placeCherryTree(F, h + 1.15, -2.2, 0.95)
	downpipe(B, h - 0.16, 0.08, wallH, 0.06)
end

StandaloneBuildings["현진에버빌2차"] = function(model: Model)
	dispatchSiblings(model, "현진에버빌2차", {
		["vw-226-051898"] = dressEverville2Guard,
	})
end

-- ============================================================================
-- 12-15) 현진에버빌3차 ×4 (vw-324 7점포 연도형 상가동 ShopFloor salon 보존,
--        vw-327 2F 관리·탁구/헬스클럽동, vw-328 동측 경비실, vw-333 중앙 한옥 경비실+지하주차장 박공출입구)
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
	local limeWinLbls: { Dress.Label } = {
		{ text = "Lime\nHair Salon", color = rgb(224, 232, 224), sy = 0.76 },
	}
	local limeWin = Dress.sign(F, -16.0, 1.62, 0.22, 2.6, 0.76, nil, limeWinLbls, { lit = false })
	fitSignCanvas(limeWin, 2.6, 0.76, limeWinLbls, 112)
	-- 2) 백양세탁소 (-13.4..-8.4, gejxTp:180)
	local baekLbls: { Dress.Label } = {
		{ text = "백양세탁소", color = rgb(38, 68, 108), sx = 0.88, sy = 0.74, thick = 0.03 },
	}
	local baekSign =
		Dress.sign(F, -10.9, 3.22, 0.22, 4.85, 0.84, rgb(238, 234, 224), baekLbls, { lit = true })
	fitSignCanvas(baekSign, 4.85, 0.84, baekLbls, 128)
	Dress.awning(F, -10.9, 2.74, 4.7, 0.64, 0.3, awningGreen)
	local baekSubLbls: { Dress.Label } = {
		{ text = "백양세탁소", color = rgb(72, 76, 82), sy = 0.62 },
	}
	local baekSub = Dress.sign(
		F,
		-10.9,
		0.72,
		0.255,
		3.8,
		0.78,
		rgb(226, 224, 218),
		baekSubLbls,
		{ lit = false }
	)
	fitSignCanvas(baekSub, 3.8, 0.78, baekSubLbls, 112)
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
	local tteokSubLbls: { Dress.Label } = {
		{
			text = "김밥  ·  떡볶이  ·  순대",
			color = rgb(168, 36, 32),
			sx = 0.9,
			sy = 0.7,
		},
	}
	local tteokSub = Dress.sign(
		F,
		4.45,
		2.08,
		0.255,
		4.4,
		0.48,
		rgb(236, 230, 220),
		tteokSubLbls,
		{ lit = false }
	)
	fitSignCanvas(tteokSub, 4.4, 0.48, tteokSubLbls, 108)
	local tteokBladeLbls: { Dress.Label } = {
		{ text = "빨간\n떡보끼", color = rgb(196, 42, 34), sy = 0.78, thick = 0.022 },
	}
	local tteokBlade = Dress.blade(F, 1.85, 3.55, 0.52, 1.25, WHITE, tteokBladeLbls)
	fitSignCanvas(tteokBlade, 0.52, 1.25, tteokBladeLbls, 120)
	-- 6) 안동 푸른한우 (+7.0..+12.0, taAruV 실측: 짙은 포레스트그린 어닝 추가!) + 우측 세로 돌출 간판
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
	Dress.awning(F, 9.5, 2.74, 4.7, 0.64, 0.3, rgb(22, 74, 56))
	local hanwooBladeLbls: { Dress.Label } = {
		{ text = "안동\n푸른\n한우", color = WHITE, sy = 0.8, thick = 0.022 },
	}
	local hanwooBlade = Dress.blade(F, 12.05, 3.65, 0.56, 1.55, rgb(34, 34, 38), hanwooBladeLbls)
	fitSignCanvas(hanwooBlade, 0.56, 1.55, hanwooBladeLbls, 128)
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

	-- 측면 및 단지 내 후면(B=S, gridWindow 파트 절감!) + 배수관·실외기
	local sideW = if hasShop then 0.12 else 0
	gridWindow(R, 0, 1.7, 5.2, 1.4, { frame = frameCol, glass = GLASS_DARK, cols = 2, w = sideW })
	gridWindow(L, 0, 1.7, 5.2, 1.4, { frame = frameCol, glass = GLASS_DARK, cols = 2, w = sideW })
	gridWindow(B, 0, 1.75, 28.0, 1.3, { frame = frameCol, glass = GLASS_DARK, cols = 8, w = sideW })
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
	local pingLbls: { Dress.Label } = {
		{
			text = "탁    구",
			color = rgb(214, 52, 62),
			sx = 0.9,
			sy = 0.74,
			stroke = WHITE,
			thick = 0.032,
		},
	}
	local pingSign = Dress.sign(F, -5.8, 4.9, 0.16, 4.8, 0.92, nil, pingLbls, { lit = false })
	fitSignCanvas(pingSign, 4.8, 0.92, pingLbls, 120)
	local gymLbls: { Dress.Label } = {
		{
			text = "헬스 클럽",
			color = rgb(214, 52, 62),
			sx = 0.92,
			sy = 0.74,
			stroke = WHITE,
			thick = 0.032,
		},
	}
	local gymSign = Dress.sign(F, 7.72, 4.9, 0.16, 3.1, 0.92, nil, gymLbls, { lit = false })
	fitSignCanvas(gymSign, 3.1, 0.92, gymLbls, 120)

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
	hanokRoofFine(F, b.W, b.D, wallH, roofRedBrown)
	for _, f in { F, R, L, B } do
		plinth(f, -f.width / 2, f.width / 2, 0.3, 0.04)
	end
	gridWindow(F, 0, 1.7, 3.8, 1.1, {
		frame = frameCol,
		glass = GLASS_GREEN,
		cols = 2,
		rows = 1,
		w = 0.02,
		sill = SILL_COL,
	})
	for _, sf in { R, L } do
		gridWindow(sf, 0, 1.7, 2.2, 1.1, {
			frame = frameCol,
			glass = GLASS_GREEN,
			cols = 1,
			rows = 1,
			w = 0.02,
			sill = SILL_COL,
		})
	end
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
	downpipe(B, h - 0.16, 0.08, wallH, 0.06)
end

local function dressEverville3GuardCenter(model: Model)
	-- vw-333-050508 (5.1, 161.4, 4.9×6.1 1F [quarterTurn=1]): PAIRS2/현진에버빌3차 (5tPGa7:353)
	-- 한옥 모자이크 석재 경비실(2.0m 2분할 관측창 + 넓은 양측 석재 벽면!) + 좌측 흰 박공 지하주차장 출입구('지하주차장 2') + 연결 회양목 생울타리!
	local b = dressHanokGuardhouse(model, rgb(62, 68, 78), nil, 2.0, 2)
	if not b then
		return
	end
	local F = b.front
	local h = b.W / 2
	local pavW, pavD, pavH, pavRise = 3.3, 4.0, 2.85, 0.88
	local pavU = -h - 3.05
	local pavStucco: Dress.Look = { color = rgb(224, 222, 218), family = "dryvit" }
	local pavRoof: Dress.Look = { color = rgb(96, 48, 38), family = "roof_tile" }
	local pavDark: Dress.Look = { color = rgb(44, 52, 56), material = METAL }
	local pavF: Dress.Face = {
		cf = F.cf * CFrame.new(V(pavU, 0, -0.3) * SPM),
		width = pavW,
		parent = F.parent,
	}
	local pavB: Dress.Face = {
		cf = pavF.cf * CFrame.new(V(0, 0, -pavD) * SPM) * CFrame.Angles(0, math.pi, 0),
		width = pavW,
		parent = F.parent,
	}

	-- U자 개방형 흰 스타코 지하주차장 계단실(좌·우·후면 벽 + 상단 인방 + 내부 녹색 에폭시 바닥·계단·난간)
	Dress.box(
		pavF,
		"PavWallL",
		-pavW * 0.5 + 0.175,
		pavH * 0.5,
		-pavD * 0.5,
		0.35,
		pavH,
		pavD,
		pavStucco,
		true
	)
	Dress.box(
		pavF,
		"PavWallR",
		pavW * 0.5 - 0.175,
		pavH * 0.5,
		-pavD * 0.5,
		0.35,
		pavH,
		pavD,
		pavStucco,
		true
	)
	Dress.box(pavF, "PavWallB", 0, pavH * 0.5, -pavD + 0.15, pavW, pavH, 0.3, pavStucco, true)
	Dress.box(pavF, "PavLintel", 0, pavH - 0.17, -0.18, pavW, 0.34, 0.36, pavStucco, true)
	Dress.box(pavF, "PavCeil", 0, pavH - 0.08, -pavD * 0.5, pavW - 0.68, 0.14, pavD - 0.3, {
		color = rgb(176, 178, 180),
	})
	Dress.box(pavF, "PavEpoxyFloor", 0, 0.04, -1.85, pavW - 0.68, 0.08, pavD - 0.3, {
		color = rgb(42, 112, 86),
	}, true)
	-- 내부 어두운 계단 하강 음영 + 은색 용접 계단 난간 + 내부 창 2개
	Dress.box(pavF, "PavStairWell", 0.52, 0.24, -2.55, 1.35, 0.42, 2.2, {
		color = rgb(36, 40, 44),
	})
	weldedPipeGuard(pavF, "PavStairRail", 0.52, 0.08, -1.45, 1.25, 0.88, 3, {
		color = rgb(176, 180, 186),
		material = METAL,
	})
	Dress.box(pavF, "PavInnerWinB", 0.55, 1.88, -pavD + 0.32, 1.12, 0.82, 0.05, {
		color = rgb(52, 74, 82),
		reflect = 0.18,
	})
	Dress.box(pavF, "PavInnerWinL", -pavW * 0.5 + 0.37, 1.88, -1.9, 0.05, 0.82, 1.15, {
		color = rgb(52, 74, 82),
		reflect = 0.18,
	})
	-- 내부 천장 등 + 상단 짙은 슬레이트 안내바 '지하주차장  2'
	Dress.box(pavF, "PavCeilLamp", 0, pavH - 0.16, -1.1, 0.48, 0.04, 0.2, {
		color = rgb(252, 246, 224),
		material = Enum.Material.Neon,
	}, false)
	signBox(
		pavF,
		0,
		2.66,
		0.04,
		2.15,
		0.32,
		rgb(42, 46, 52),
		rgb(48, 52, 58),
		{ { text = "지하주차장  2", color = WHITE, sy = 0.72, thick = 0.02 } },
		{ depth = 0.08, trim = 0.025, trimCol = rgb(164, 168, 174), lit = true, canvasH = 104 }
	)

	-- 암갈색 기와 박공지붕 + 전·후면 흰 박공 삼각벽 + 박공 중앙 환기 문양
	Dress.gable(pavF, "PavGableF", pavH, pavW, pavRise, 0.24, pavStucco)
	Dress.gable(pavB, "PavGableB", pavH, pavW, pavRise, 0.24, pavStucco)
	Dress.pitched(pavF, pavW, pavD, pavH, pavRise, 0.32, pavRoof)
	Dress.box(pavF, "PavGableVent", 0, pavH + 0.34, 0.025, 0.28, 0.28, 0.05, pavDark, false)

	-- 박공 출입구(-h-1.40)와 한옥 경비실(-h) 사이 연결 저층 회양목 생울타리(PBR 식생, CanCollide=false)
	placeFaceShrub(
		F,
		-h - 0.7,
		0.02,
		-0.35,
		V(1.42, 0.68, 0.56),
		"hedge",
		rgb(46, 86, 36),
		"ConnectBoxwood"
	)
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
