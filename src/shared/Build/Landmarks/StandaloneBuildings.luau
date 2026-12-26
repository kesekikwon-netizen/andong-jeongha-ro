--!strict
-- 정하동 단독·단지 부속 비아파트 16동 (11개 고유 이름 키, BACKLOG B7 Batch 9).
--   1. 안동강남동우체국 (vw-182-022069, ShopFloor office 보존)
--   2. 안동새마을금고 (vw-393-015330, ShopFloor office 보존)
--   3. 대원빌딩 (vw-293-011869, 경북요양병원, ShopFloor clinic 보존)
--   4. 정우빌딩 (vw-395-011867, 드림디포·COFFEE BERRY·ESTHETIA, ShopFloor cafe 보존)
--   5. 근린생활시설 (vw-219-015332, 현진1차 앞 2F 벽돌 상가)
--   6. 석미한아름상가동 (vw-225-014319, 3F 벽돌 상가)
--   7-8. 석미한아름아파트관리동 ×2 (vw-221-050512 한옥 정자, vw-224-047326 관리사무소)
--   9-10. 현진에버빌 ×2 (vw-212-051900 경비실, vw-213-049315 관리·작은도서관 — 아파트동 절대 비접촉)
--   11. 현진에버빌2차 ×1 (vw-226-051898 경비실 — 아파트동 절대 비접촉)
--   12-15. 현진에버빌3차 ×4 (vw-324-015852 7점포 연도형 상가 ShopFloor salon 보존,
--          vw-327-046529 2F 관리·헬스/탁구동, vw-328-050507 동측 경비실, vw-333-050508 중앙 경비실
--          — 아파트동 절대 비접촉)
--   16. 고등학교 (vw-263-049325, 3F 벽돌·석재 학교 별관 — 타 동명 블록 절대 비접촉)
--
-- 근거: 네이버 거리뷰 2026-04
--   (0Ix0Ro·wcpkoKi·BhXcTa·hDwjHh·0yDWRr·An3_gGb0·W8TzyOF·4lFR1ky·G1nZ7H·572TSc·0prn0P·fs5KaC·
--    a0-29L·0CQfLM·XYOduK·_MOF6o·0cRVCr·DuPXpe·DONY7g·XlBybi·Sx6uFI·gejxTp·skADvk·M42_Ea·taAruV·
--    oTDI85·VK09Rs·YW1hDF·yGzL54·5tPGa7·BFKPph).
-- 전화번호·얼굴·차량번호·URL·상표 도안·구형 관목은 쓰지 않는다(HANDOVER §3).

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local GLASS_DARK = rgb(44, 58, 66)
local GLASS_BLUE = rgb(54, 108, 146)
local GLASS_GREEN = rgb(54, 92, 86)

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
-- ShopFloor + 필러 + 껍데기 벽을 합친 전체 외곽 임시 Body 를 만들어 Dress.open 에 넘긴다(STRIP_PARTS 가 자동 제거).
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

-- 1층 실내(ShopFloor) 보존 오픈: 실내 유무에 따라 껍데기 전면 제거, 좌·우·후 필러 밀폐, 충돌벽·통로 정리.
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

-- 1층 쇼윈도 유리(solid=false: 실내 투시 Dress.pane, solid=true: 벽 앞 불투명 유리 wOff)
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
	local zMul = if solid then (zGlass + 0.02) else 0.14
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, zGlass, w, h, 0.03, { color = tint, reflect = 0.14 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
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

-- 상층·측면 불투명 띠창(Dress.window -> NightLights 야간 점등 호환)
local function glassStrip(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	cols: number,
	frame: Color3,
	tint: Color3,
	wOff: number?
)
	if u1 - u0 < 0.35 then
		return
	end
	Dress.window(f, (u0 + u1) * 0.5, (v0 + v1) * 0.5, u1 - u0, v1 - v0, {
		cols = math.max(1, cols),
		frame = frame,
		glass = tint,
		w = wOff or 0,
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

-- 한국형 아파트 경비실 공통 모임지붕(3단 처마 기와)
local function hippedTileRoof(
	f: Dress.Face,
	w: number,
	d: number,
	topY: number,
	roofLook: Dress.Look
)
	for i = 0, 2 do
		local shrink = i * 1.15
		local rw = math.max(1.2, w + 0.55 - shrink)
		local rd = math.max(1.0, d + 0.55 - shrink)
		Dress.box(
			f,
			"TileRoof_" .. tostring(i),
			0,
			topY + 0.14 + i * 0.24,
			-d / 2,
			rw,
			0.24,
			rd,
			roofLook,
			i == 0
		)
	end
end

-- 동명 형제 모델 분기 헬퍼: 명시된 비아파트 blockId 만 장식하며 아파트 고층동은 단 1파트도 건드리지 않는다.
-- 만약 FindFirstChild(name) 가 아파트동을 첫 번째로 돌려준 경우, 대상 형제들을 모두 장식한 뒤
-- Landmarks.apply 성공 확인용 빈 폴더 마커만 부착한다(아파트동 파트 0건 수정).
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
--    거리뷰 0Ix0Ro:280·wcpkoKi:231·BhXcTa:225:
--    2층 높이 밝은 회색 화강석 공공청사 + 우측 상단 붉은 주황 '안동강남동우체국' 글자(로고 제외) +
--    출입구 회색 캐노피 + 수평 띠창 + 우체국 적색 소형 창구 포인트 + 진입 경사로 손잡이.
-- ============================================================================
StandaloneBuildings["안동강남동우체국"] = function(model: Model)
	local fl1 = 3.6
	local totalH = 7.4
	local stone: Dress.Look = { color = rgb(198, 198, 194), family = "granite_panel" }
	local stoneDark: Dress.Look = { color = rgb(146, 148, 150), family = "granite_panel" }
	local canopyLook: Dress.Look = { color = rgb(124, 128, 134), family = "metal_panel" }
	local silverPipe: Dress.Look = { color = rgb(186, 190, 196), material = METAL }
	local postRed = rgb(204, 58, 42)
	local frameCol = rgb(62, 66, 72)

	-- facing="north", W=25.6 -> ShopFloor u∈[0.8, 12.8], center=6.8 -> doorAt=9.4 (|9.4-6.8|=2.6>=2.4)
	local b, hasShop, r0, r1, door = openGround(model, 9.4, fl1, stone)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 2층 상부 본체(fl1 .. totalH) + 파라펫 + 좌측(남측 -u) 약간 돌출 매스(0Ix0Ro:280 실측)
	Dress.mass(F, "UpperCivic", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.box(F, "ParapetCap", 0, totalH + 0.16, -b.D / 2, b.W + 0.16, 0.32, b.D + 0.16, stoneDark)
	Dress.mass(F, "SouthWingTop", -h, -h + 8.4, totalH, totalH + 0.75, 0, b.D, stone)

	-- 1층 정면(실내 투시 + 바깥 필러 불투명)
	frontShopWall(
		F,
		-h,
		h,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.6,
		h - 0.3,
		0.45,
		2.75,
		stone,
		frameCol,
		GLASS_BLUE
	)

	-- 출입구 회색 캔틸레버 캐노피 + 경사로 손잡이
	Dress.box(F, "EntryCanopy", door, 3.1, 0.42, 3.6, 0.26, 0.62, canopyLook)
	weldedPipeGuard(F, "RampHandrail", -3.2, 0.05, 0.28, 6.4, 0.92, 4, silverPipe)

	-- 2층 띠창 및 붉은 주황 '안동강남동우체국' 글자(wcpkoKi:231 실측, 로고 제외)
	glassStrip(F, -h + 1.0, -h + 7.4, 4.45, 6.25, 3, frameCol, GLASS_BLUE)
	glassStrip(F, -3.2, 4.2, 4.45, 6.25, 4, frameCol, GLASS_BLUE)
	Dress.sign(F, 8.2, 5.55, 0.1, 7.6, 1.05, nil, {
		{ text = "안동강남동우체국", color = postRed, sy = 0.78 },
	}, { lit = true })
	for _, u in { -7.6, 5.8 } do
		Dress.box(F, "PostAccent", u, 2.98, 0.18, 0.62, 0.34, 0.06, { color = postRed })
	end

	-- 북측(R=N, 주차장 측 주출입면) · 남측(L=S) · 서측(B=W)
	local sideW = if hasShop then 0.12 else 0
	Dress.box(R, "NorthCanopy", 0, 3.15, 0.42, 4.2, 0.26, 0.62, canopyLook)
	glassStrip(R, -4.4, 4.4, 0.85, 2.75, 4, frameCol, GLASS_BLUE, sideW)
	glassStrip(R, -4.4, 4.4, 4.5, 6.2, 4, frameCol, GLASS_BLUE)
	Dress.sign(R, 0, 6.8, 0.1, 6.4, 0.78, nil, {
		{ text = "안동강남동우체국", color = postRed, sy = 0.76 },
	}, { lit = true })
	glassStrip(L, -4.2, 4.2, 4.5, 6.2, 4, frameCol, GLASS_DARK)
	glassStrip(B, -9.0, 9.0, 4.5, 6.2, 6, frameCol, GLASS_DARK)
end

-- ============================================================================
-- 2) 안동새마을금고 (vw-393-015330, 26.2×17.0 4F, F=E R=N L=S B=W, ShopFloor office 보존)
--    거리뷰 W8TzyOF:260·4lFR1ky:245·An3_gGb0:287:
--    4층 크림베이지 화강석 + 중앙 2~4층 청록 반사 유리 커튼월 + 좌우 3연창 석재 기둥 +
--    2층 석재 띠 간판 + 남측 끝(-u) 지하주차장 진입 개구부.
-- ============================================================================
StandaloneBuildings["안동새마을금고"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 14.6
	local stone: Dress.Look = { color = rgb(214, 210, 202), family = "granite_panel" }
	local stoneWarm: Dress.Look = { color = rgb(196, 192, 184), family = "granite_panel" }
	local darkBay: Dress.Look = { color = rgb(44, 46, 52), material = Enum.Material.Concrete }
	local frameCol = rgb(58, 72, 84)

	-- facing="north", W=26.2 -> ShopFloor u∈[1.1, 13.1], center=7.1 -> doorAt=9.8 (|9.8-7.1|=2.7)
	local b, hasShop, r0, r1, door = openGround(model, 9.8, fl1, stone)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.box(F, "RoofCoping", 0, totalH + 0.16, -b.D / 2, b.W + 0.18, 0.32, b.D + 0.18, stoneWarm)

	-- 1층 정면: 좌측 끝(-h+0.6..-h+3.8) 지하주차장 진입구와 비겹침 보장(g0 = -h + 4.3)
	frontShopWall(
		F,
		-h,
		h,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 4.3,
		h - 0.35,
		0.25,
		2.9,
		stone,
		frameCol,
		GLASS_BLUE
	)
	Dress.box(
		F,
		"GarageRampDark",
		-h + 2.2,
		1.5,
		if hasShop then 0.18 else 0.06,
		3.2,
		2.9,
		0.08,
		darkBay
	)

	-- 중앙 2~4층 대형 청록 유리 커튼월 + 좌우 3연창(W8TzyOF:260 실측)
	glassStrip(F, -6.2, 6.2, 5.2, totalH - 0.5, 6, frameCol, GLASS_BLUE)
	Dress.box(F, "BeltBand", 0, 4.35, 0.1, b.W - 0.2, 1.05, 0.18, stoneWarm)
	Dress.sign(F, 0, 4.35, 0.21, 11.4, 0.72, nil, {
		{
			text = "하나님의교회 세계복음선교협회",
			color = rgb(44, 48, 54),
			sy = 0.64,
		},
	}, { lit = true })
	for fl = 2, 4 do
		local vy = fl1 + (fl - 2) * 3.4 + 2.1
		for _, su in { -9.6, 9.6 } do
			glassStrip(F, su - 1.9, su + 1.9, vy - 0.85, vy + 0.85, 2, frameCol, GLASS_BLUE)
		end
	end

	-- 측면·후면
	for fl = 2, 4 do
		local vy = fl1 + (fl - 2) * 3.4 + 2.1
		glassStrip(R, -6.2, 6.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_BLUE)
		glassStrip(L, -6.2, 6.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_DARK)
		glassStrip(B, -9.8, 9.8, vy - 0.8, vy + 0.8, 4, frameCol, GLASS_DARK)
	end
end

-- ============================================================================
-- 3) 대원빌딩 (vw-293-011869, 21.4×23.4 5F [quarterTurn=1], F=W R=S L=N B=E, ShopFloor clinic 보존)
--    거리뷰 An3_gGb0:98·G1nZ7H:70:
--    서측 주도로면(F=W, 강남2길 변): 5층 연베이지 석재 + 2~5층 청록 수평 띠창 +
--    1층 암회색 벽돌 기단 + '경북요양병원' 간판 + 우측(남측 +u) 주차 진입 개구부.
-- ============================================================================
StandaloneBuildings["대원빌딩"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 17.6
	local stone: Dress.Look = { color = rgb(218, 214, 204), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(78, 82, 86), family = "tile_dark" }
	local creamFascia = rgb(236, 232, 222)
	local clinicBlue = rgb(44, 118, 166)
	local darkGreen = rgb(46, 86, 62)
	local frameCol = rgb(52, 62, 72)

	-- facing="north", W=21.4 -> ShopFloor u∈[-1.3, 10.7], center=4.7 -> doorAt=2.0 (|2.0-4.7|=2.7>=2.4)
	local b, hasShop, r0, r1, door = openGround(model, 2.0, fl1, darkBrick)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	Dress.mass(F, "UpperMass", -h, h, fl1, totalH, 0, b.D, stone)
	Dress.box(F, "RoofCoping", 0, totalH + 0.16, -b.D / 2, b.W + 0.18, 0.32, b.D + 0.18, darkBrick)

	-- 1층 서측 주도로면(F=W): 좌~중앙 진료창+유리출입문(door=2.0), 우측 끝(+7.4..+10.4) 주차 개구부
	frontShopWall(
		F,
		-h,
		h,
		fl1,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.7,
		6.8,
		0.75,
		2.65,
		darkBrick,
		frameCol,
		GLASS_BLUE
	)
	Dress.box(
		F,
		"SouthParkingRecess",
		h - 1.9,
		1.55,
		if hasShop then 0.18 else 0.06,
		3.2,
		3.1,
		0.08,
		{
			color = rgb(40, 42, 46),
			material = Enum.Material.Concrete,
		}
	)
	Dress.sign(F, -2.0, 3.28, 0.22, 11.4, 0.98, creamFascia, {
		{ text = "경북요양병원", color = darkGreen, sy = 0.72 },
	}, { lit = true })
	Dress.sign(F, 6.2, 3.28, 0.22, 4.6, 0.98, clinicBlue, {
		{ text = "노인성 질환 전문 병원", color = WHITE, sy = 0.48 },
	}, { lit = true })

	-- 북측 측면 도로(L=N) 1층 암회색 벽돌 창 + 간판
	local sideW = if hasShop then 0.12 else 0
	glassStrip(L, -b.D / 2 + 1.2, b.D / 2 - 1.2, 1.0, 2.6, 4, frameCol, GLASS_DARK, sideW)
	Dress.sign(L, -1.6, 3.28, 0.22, 11.2, 0.95, creamFascia, {
		{ text = "경북요양병원", color = darkGreen, sy = 0.72 },
	}, { lit = true })
	Dress.sign(L, 6.6, 3.28, 0.22, 4.4, 0.95, clinicBlue, {
		{ text = "노인성 질환 전문 병원", color = WHITE, sy = 0.48 },
	}, { lit = true })

	-- 2~5층 전 면 청록 띠창
	for fl = 2, 5 do
		local vy = fl1 + (fl - 2) * 3.35 + 1.85
		glassStrip(F, -h + 1.0, h - 1.0, vy - 0.82, vy + 0.82, 4, frameCol, GLASS_BLUE)
		glassStrip(L, -b.D / 2 + 1.0, b.D / 2 - 1.0, vy - 0.82, vy + 0.82, 4, frameCol, GLASS_BLUE)
		glassStrip(R, -b.D / 2 + 1.2, b.D / 2 - 1.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_DARK)
		glassStrip(B, -h + 1.2, h - 1.2, vy - 0.8, vy + 0.8, 3, frameCol, GLASS_DARK)
	end
end

-- ============================================================================
-- 4) 정우빌딩 (vw-395-011867, 25.3×17.9 5F, F=W R=S L=N B=E, ShopFloor cafe 보존)
--    거리뷰 hDwjHh:12·0yDWRr:85:
--    서측(F=W): 좌측(북측 -u, ShopFloor) 흰 석재 '드림디포 문구·사무용품' +
--    우측(남측 +u, 남서 코너 R=S 연동) 1층 진녹색 'COFFEE BERRY' 카페·어닝 +
--    2~5층 코발트블루 코너 커튼월 'ESTHETIA'.
-- ============================================================================
StandaloneBuildings["정우빌딩"] = function(model: Model)
	local fl1 = 3.8
	local totalH = 18.0
	local whiteStone: Dress.Look = { color = rgb(232, 232, 228), family = "granite_panel" }
	local curtainDark: Dress.Look = { color = rgb(36, 74, 108), family = "metal_panel" }
	local cafeGreenLook: Dress.Look = { color = rgb(18, 96, 66), family = "painted_concrete" }
	local cafeGreen = rgb(18, 96, 66)
	local berryRed = rgb(188, 38, 38)
	local depotBlue = rgb(26, 76, 154)
	local frameCol = rgb(32, 54, 78)

	-- facing="south", W=25.3 -> ShopFloor u∈[-12.65, -0.65], center=-6.65 -> doorAt=-4.2 (|-4.2+6.65|=2.45)
	local b, hasShop, r0, r1, door = openGround(model, -4.2, fl1, whiteStone, true)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 2~5층 본체 + 파라펫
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

	-- 1층 서측면(F=W): 좌측(북 -h..r1, ShopFloor) 흰 석재 드림디포 + 우측(남 r1..h) 진녹색 COFFEE BERRY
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
	Dress.wall(F, "FrontCafe1F", splitU, h, 0, fl1, 0.14, cafeGreenLook)
	glazing(F, splitU + 0.3, h - 0.35, 0.18, 2.75, 5, rgb(24, 52, 42), GLASS_DARK, true, 0.155)

	-- 1층 서측면 간판 + 남서 코너 카페 어닝
	Dress.sign(F, (-h + splitU) * 0.5, 3.25, 0.22, splitU + h - 0.6, 0.95, depotBlue, {
		{ text = "드림디포  문구·사무용품", color = WHITE, sy = 0.62 },
	}, { lit = true })
	Dress.sign(F, (splitU + h) * 0.5, 3.25, 0.22, h - splitU - 0.6, 0.95, cafeGreen, {
		{ text = "COFFEE BERRY", color = berryRed, sy = 0.72 },
	}, { lit = true })
	Dress.awning(F, (splitU + h) * 0.5, 2.82, h - splitU - 0.8, 0.65, 0.32, cafeGreen)

	-- 남측 코너면(R=S, -u가 서측 F=W 와 정확히 만나는 남서 코너! hDwjHh:12 실측)
	local cafeSpanR = 10.2
	Dress.wall(R, "SouthCafe1F", -b.D / 2, -b.D / 2 + cafeSpanR, 0, fl1, 0.14, cafeGreenLook)
	Dress.wall(R, "SouthEast1F", -b.D / 2 + cafeSpanR, b.D / 2, 0, fl1, 0.14, whiteStone)
	glazing(
		R,
		-b.D / 2 + 0.45,
		-b.D / 2 + cafeSpanR - 0.45,
		0.18,
		2.75,
		4,
		rgb(24, 52, 42),
		GLASS_DARK,
		true,
		0.155
	)
	Dress.sign(R, -b.D / 2 + cafeSpanR * 0.5, 3.25, 0.22, cafeSpanR - 0.5, 0.95, cafeGreen, {
		{ text = "COFFEE BERRY", color = berryRed, sy = 0.72 },
	}, { lit = true })
	Dress.awning(R, -b.D / 2 + cafeSpanR * 0.5, 2.82, cafeSpanR - 0.8, 0.65, 0.32, cafeGreen)
	Dress.sign(R, -b.D / 2 + cafeSpanR + 1.0, 3.22, 0.22, 1.8, 0.92, WHITE, {
		{ text = "COFFEE", color = INK, y = 0.3, sy = 0.34 },
		{ text = "DESSERT", color = INK, y = 0.72, sy = 0.34 },
	}, { lit = true })

	-- 2~5층 남서 코너 코발트블루 커튼월(F 우측 +u 및 R 전체) + 북측(-u) 화이트 스톤 띠창(0yDWRr:85 실측)
	glassStrip(F, -0.4, h - 0.15, fl1 + 0.2, totalH - 0.25, 4, frameCol, GLASS_BLUE)
	glassStrip(R, -b.D / 2 + 0.15, b.D / 2 - 0.4, fl1 + 0.2, totalH - 0.25, 4, frameCol, GLASS_BLUE)
	for fl = 2, 5 do
		local vy = fl1 + (fl - 2) * 3.45 + 1.85
		glassStrip(F, -h + 0.8, -1.0, vy - 0.9, vy + 0.9, 3, frameCol, GLASS_BLUE)
		glassStrip(L, -b.D / 2 + 1.0, b.D / 2 - 1.0, vy - 0.85, vy + 0.85, 3, frameCol, GLASS_DARK)
		glassStrip(B, -h + 1.0, h - 1.0, vy - 0.85, vy + 0.85, 3, frameCol, GLASS_DARK)
	end
	Dress.sign(F, 6.2, 5.15, 0.16, 7.6, 0.82, nil, {
		{ text = "ESTHETIA", color = rgb(236, 240, 244), sy = 0.78 },
	}, { lit = true })
	Dress.sign(R, -3.0, 5.15, 0.16, 7.6, 0.82, nil, {
		{ text = "ESTHETIA", color = rgb(236, 240, 244), sy = 0.78 },
	}, { lit = true })
end

-- ============================================================================
-- 5) 근린생활시설 (vw-219-015332, 46.2×10.1, F=S R=E L=W B=N, noSign=true)
--    거리뷰 a0-29L:2·0CQfLM:332:
--    현진에버빌 1차 강남5길 변 2층 황토·적갈색 벽돌 상가 + 중앙 2.5층 박공 계단탑 +
--    실측 1~2층 점포 간판(현진세탁·Hair. 정유·현진 음악학원·탁구클럽·이룸 어학원).
-- ============================================================================
StandaloneBuildings["근린생활시설"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.8
	local brickWarm: Dress.Look = { color = rgb(174, 136, 104), family = "brick_beige" }
	local roofBrown: Dress.Look = { color = rgb(88, 62, 50), family = "roof_tile" }
	local frameCol = rgb(58, 52, 48)

	Dress.mass(F, "ArcadeCore", -h, h, 0, wallH, 0, b.D, brickWarm)
	Dress.box(F, "RoofCoping", 0, wallH + 0.15, -b.D / 2, b.W + 0.16, 0.3, b.D + 0.16, roofBrown)

	-- 중앙 돌출 2.5층 박공 계단탑(a0-29L:2 실측)
	local towerW = 7.4
	Dress.mass(F, "CenterTower", -towerW / 2, towerW / 2, 0, wallH + 0.6, -0.35, b.D, brickWarm)
	local towerFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, 0.35) * SPM),
		width = towerW,
		parent = F.parent,
	}
	Dress.gable(towerFace, "TowerGableF", wallH + 0.6, towerW, 2.0, 0.24, brickWarm)
	Dress.gable(B, "TowerGableB", wallH + 0.6, towerW, 2.0, 0.24, brickWarm)
	Dress.pitched(towerFace, towerW, b.D + 0.35, wallH + 0.6, 2.0, 0.2, roofBrown)
	glazing(towerFace, -2.5, 2.5, 0.15, 2.6, 2, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(towerFace, -2.2, 2.2, 3.85, wallH + 0.2, 3, frameCol, GLASS_DARK)

	-- 정면(F=S, 강남5길 방향) 1층·2층 점포 창 및 실측 간판
	glazing(F, -h + 0.8, -towerW / 2 - 0.5, 0.15, 2.65, 6, frameCol, GLASS_DARK, true, 0.05)
	glazing(F, towerW / 2 + 0.5, h - 0.8, 0.15, 2.65, 6, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(F, -h + 0.9, -towerW / 2 - 0.6, 4.1, 6.05, 6, frameCol, GLASS_BLUE)
	glassStrip(F, towerW / 2 + 0.6, h - 0.9, 4.1, 6.05, 6, frameCol, GLASS_BLUE)

	Dress.sign(F, -15.6, 3.15, 0.12, 7.6, 0.82, rgb(32, 114, 118), {
		{ text = "현진세탁", color = rgb(246, 224, 64), sy = 0.72 },
	}, { lit = true })
	Dress.sign(F, -7.8, 3.15, 0.12, 6.6, 0.82, rgb(238, 240, 244), {
		{ text = "Hair. 정유", color = rgb(44, 58, 92), sy = 0.68 },
	}, { lit = true })
	Dress.sign(towerFace, 0, 3.15, 0.12, 6.4, 0.82, rgb(186, 182, 206), {
		{ text = "현진 음악학원", color = WHITE, sy = 0.68 },
	}, { lit = true })
	Dress.sign(F, 8.2, 3.15, 0.12, 7.4, 0.82, rgb(242, 240, 234), {
		{ text = "탁구클럽", color = rgb(36, 62, 108), sy = 0.72 },
	}, { lit = true })
	Dress.sign(F, 16.4, 3.15, 0.12, 7.4, 0.82, rgb(242, 240, 234), {
		{ text = "이룸 어학원", color = rgb(78, 52, 42), sy = 0.68 },
	}, { lit = true })
	Dress.sign(F, 10.8, 6.3, 0.12, 8.4, 0.68, WHITE, {
		{ text = "이룸 어학원", color = rgb(88, 54, 42), sy = 0.68 },
	}, { lit = true })

	-- 후면·측면 창
	glassStrip(B, -h + 2.0, h - 2.0, 4.2, 5.9, 8, frameCol, GLASS_DARK)
	glassStrip(R, -3.4, 3.4, 4.2, 5.9, 3, frameCol, GLASS_DARK)
	glassStrip(L, -3.4, 3.4, 4.2, 5.9, 3, frameCol, GLASS_DARK)
end

-- ============================================================================
-- 6) 석미한아름상가동 (vw-225-014319, 26.8×16.2, F=S R=E L=W B=N, noSign=true)
--    거리뷰 0cRVCr:191·DuPXpe:312:
--    3층 황토베이지 벽돌 상가 + 암갈색 지붕 띠. 북측(B=N, 강남5길 변) 3F 용인대 무적 태권도 /
--    2F 태후사랑 미용실·하이 수학 / 1F CU·정상 회타운·사랑약국, 동측(R=E) 희망미술.
-- ============================================================================
StandaloneBuildings["석미한아름상가동"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local totalH = 10.4
	local brickLook: Dress.Look = { color = rgb(186, 160, 128), family = "brick_beige" }
	local roofBrown: Dress.Look = { color = rgb(72, 54, 46), family = "slate_stone" }
	local frameCol = rgb(52, 54, 58)

	Dress.mass(F, "ShopBlock3F", -h, h, 0, totalH, 0, b.D, brickLook)
	Dress.box(F, "RoofBand", 0, totalH + 0.22, -b.D / 2, b.W + 0.18, 0.44, b.D + 0.18, roofBrown)

	-- 북측 주도로면(B=N, 강남5길 방향 — 0cRVCr:191 실측 파사드)
	glazing(B, -h + 0.7, h - 0.7, 0.15, 2.75, 8, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(B, -h + 0.8, h - 0.8, 4.25, 6.1, 8, frameCol, GLASS_BLUE)
	glassStrip(B, -h + 0.8, h - 0.8, 7.65, 9.45, 8, frameCol, GLASS_BLUE)

	Dress.sign(B, -6.2, 3.25, 0.12, 11.4, 0.88, rgb(96, 48, 148), {
		{ text = "CU", color = rgb(156, 212, 58), sy = 0.78 },
	}, { lit = true })
	Dress.sign(B, 4.2, 3.25, 0.12, 7.4, 0.88, rgb(28, 44, 88), {
		{ text = "정상 회타운", color = WHITE, sy = 0.68 },
	}, { lit = true })
	Dress.sign(B, 10.6, 3.25, 0.12, 4.4, 0.88, rgb(242, 244, 242), {
		{ text = "사랑약국", color = rgb(28, 106, 68), sy = 0.68 },
	}, { lit = true })
	Dress.sign(B, -4.8, 6.65, 0.12, 13.0, 0.86, rgb(124, 34, 42), {
		{ text = "태후사랑 미용실", color = WHITE, sy = 0.68 },
	}, { lit = true })
	Dress.sign(B, 7.2, 6.65, 0.12, 9.6, 0.86, rgb(242, 240, 232), {
		{ text = "하이 수학", color = rgb(36, 74, 132), sy = 0.68 },
	}, { lit = true })
	Dress.sign(B, 0, 9.85, 0.12, 22.0, 0.86, rgb(42, 44, 48), {
		{ text = "용인대 무적 태권도", color = WHITE, sy = 0.72 },
	}, { lit = true })

	-- 동측 진입로면(R=E, DuPXpe:312 실측)
	glazing(R, -b.D / 2 + 0.8, b.D / 2 - 0.8, 0.15, 2.75, 5, frameCol, GLASS_DARK, true, 0.05)
	glassStrip(R, -b.D / 2 + 0.9, b.D / 2 - 0.9, 4.25, 6.05, 5, frameCol, GLASS_BLUE)
	glassStrip(R, -b.D / 2 + 0.9, b.D / 2 - 0.9, 7.65, 9.4, 5, frameCol, GLASS_BLUE)
	Dress.sign(R, 0, 3.25, 0.12, 10.4, 0.84, rgb(240, 244, 238), {
		{ text = "희망미술", color = rgb(44, 108, 72), sy = 0.7 },
	}, { lit = true })

	-- 남측(F=S, 단지 안쪽) · 서측(L=W)
	for _, flY in { 1.5, 5.1, 8.5 } do
		glassStrip(F, -h + 1.2, h - 1.2, flY - 0.8, flY + 0.8, 4, frameCol, GLASS_DARK)
		glassStrip(L, -b.D / 2 + 1.2, b.D / 2 - 1.2, flY - 0.8, flY + 0.8, 3, frameCol, GLASS_DARK)
	end
end

-- ============================================================================
-- 7-8) 석미한아름아파트관리동 ×2 (vw-221-050512 정자, vw-224-047326 관리사무소)
-- ============================================================================
local function dressSeokmiPavilion(model: Model)
	-- vw-221-050512 (-37.9, -16.8, 5.5×5.3): 거리뷰 DONY7g:71 한옥 목조 정자(기와 모임지붕 + 원목 기둥 + 마루)
	local b = openSolid(model)
	if not b then
		return
	end
	local F = b.front
	local stoneBase: Dress.Look = { color = rgb(164, 162, 158), family = "granite_panel" }
	local woodLook: Dress.Look = { color = rgb(138, 86, 52), family = "wood_slat" }
	local roofLook: Dress.Look = { color = rgb(74, 78, 84), family = "roof_tile" }
	local pw = math.min(b.W, 4.8)
	local pd = math.min(b.D, 4.8)

	Dress.box(F, "PavilionPlinth", 0, 0.18, -b.D / 2, pw + 0.4, 0.36, pd + 0.4, stoneBase, true)
	Dress.box(F, "PavilionDeck", 0, 0.48, -b.D / 2, pw, 0.24, pd, woodLook, true)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local col = Dress.box(
				F,
				"PavilionPost",
				sx * (pw * 0.42),
				1.75,
				-b.D / 2 + sz * (pd * 0.42),
				2.3,
				0.26,
				0.26,
				woodLook,
				true
			)
			col.Shape = Enum.PartType.Cylinder
			col.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		end
	end
	Dress.box(F, "PavilionBeam", 0, 2.86, -b.D / 2, pw + 0.15, 0.24, pd + 0.15, woodLook)
	hippedTileRoof(F, pw + 0.4, pd + 0.4, 2.98, roofLook)
end

local function dressSeokmiOffice(model: Model)
	-- vw-224-047326 (-44.5, -1.7, 14.1×10.7 1F): 거리뷰 XlBybi:121·Sx6uFI:24 크림베이지 벽돌 관리사무소 + 암갈색 기와 지붕
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 3.5
	local brickCream: Dress.Look = { color = rgb(202, 190, 172), family = "brick_beige" }
	local roofBrown: Dress.Look = { color = rgb(76, 54, 46), family = "roof_tile" }
	local frameCol = rgb(54, 52, 50)

	Dress.mass(F, "OfficeCore", -h, h, 0, wallH, 0, b.D, brickCream)
	hippedTileRoof(F, b.W, b.D, wallH, roofBrown)

	Dress.box(
		F,
		"EntryDoor",
		-2.2,
		1.15,
		0.06,
		1.5,
		2.2,
		0.1,
		{ color = frameCol, material = METAL }
	)
	Dress.sign(F, -2.2, 2.65, 0.1, 2.6, 0.45, rgb(56, 62, 70), {
		{ text = "관리사무소", color = WHITE, sy = 0.72 },
	}, { lit = false })
	glassStrip(F, 0.4, h - 1.0, 1.1, 2.45, 3, frameCol, GLASS_DARK)
	glassStrip(B, -h + 1.4, h - 1.4, 1.15, 2.45, 4, frameCol, GLASS_DARK)
	glassStrip(R, -b.D / 2 + 1.4, b.D / 2 - 1.4, 1.15, 2.45, 3, frameCol, GLASS_DARK)
	glassStrip(L, -b.D / 2 + 1.4, b.D / 2 - 1.4, 1.15, 2.45, 3, frameCol, GLASS_DARK)
end

StandaloneBuildings["석미한아름아파트관리동"] = function(model: Model)
	dispatchSiblings(model, "석미한아름아파트관리동", {
		["vw-221-050512"] = dressSeokmiPavilion,
		["vw-224-047326"] = dressSeokmiOffice,
	})
end

-- ============================================================================
-- 9-10) 현진에버빌 ×2 (vw-212-051900 경비실, vw-213-049315 2F 관리·작은도서관동)
--       고층 아파트동(vw-211, vw-214..218)은 절대 건드리지 않는다!
-- ============================================================================
local function dressEverville1Guard(model: Model)
	-- vw-212-051900 (-29.8, -81.3, 5.4×6.1 1F): 거리뷰 572TSc:279 무늬석재 벽 + 적갈색 벽돌 코너 + 청회색 기와 모임지붕
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 3.0
	local wallStone: Dress.Look = { color = rgb(216, 212, 202), family = "tile_large" }
	local brickCorner: Dress.Look = { color = rgb(104, 80, 72), family = "brick_red" }
	local roofBlueGray: Dress.Look = { color = rgb(76, 84, 96), family = "roof_tile" }
	local frameCol = rgb(48, 54, 60)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, wallStone)
	for _, sx in { -h + 0.3, h - 0.3 } do
		Dress.box(F, "CornerPierF", sx, wallH * 0.5, 0.04, 0.62, wallH, 0.1, brickCorner)
		Dress.box(B, "CornerPierB", sx, wallH * 0.5, 0.04, 0.62, wallH, 0.1, brickCorner)
	end
	hippedTileRoof(F, b.W, b.D, wallH, roofBlueGray)

	glassStrip(F, -1.6, 1.6, 1.15, 2.2, 2, frameCol, GLASS_DARK)
	glassStrip(R, -1.3, 1.3, 1.15, 2.2, 2, frameCol, GLASS_DARK)
	glassStrip(L, -1.3, 1.3, 1.15, 2.2, 2, frameCol, GLASS_DARK)
	Dress.sign(F, 0, 2.58, 0.08, 1.8, 0.36, nil, {
		{ text = "경비실", color = rgb(52, 54, 58), sy = 0.82 },
	}, { lit = false })
end

local function dressEverville1Community(model: Model)
	-- vw-213-049315 (-41.2, -175.2, 14.9×24.6 2F, F=E R=N L=S B=W):
	-- 거리뷰 0prn0P:6·305·fs5KaC:304: 2층 연회색 스타코 관리·작은도서관동 + 코너 2층 녹색 계단유리 + 얕은 암회색 경사지붕
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.6
	local stucco: Dress.Look = { color = rgb(214, 214, 210), family = "dryvit" }
	local roofLook: Dress.Look = { color = rgb(68, 72, 76), family = "roof_tile" }
	local greenFrame = rgb(44, 78, 66)

	Dress.mass(F, "CommunityCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.gable(F, "GableF", wallH, b.W, 1.65, 0.24, stucco)
	Dress.gable(B, "GableB", wallH, b.W, 1.65, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH, 1.65, 0.25, roofLook)

	-- 남측 진입면(L=S, 0prn0P:6·305 실측): 2층 녹색 프레임 유리 계단실 코너 + 1층 출입 포치 + 2층 수평창
	glassStrip(L, -3.2, 1.4, 0.4, wallH - 0.4, 2, greenFrame, GLASS_GREEN)
	glassStrip(L, 2.6, b.D / 2 - 1.2, 1.15, 2.5, 3, greenFrame, GLASS_GREEN)
	glassStrip(L, 2.6, b.D / 2 - 1.2, 4.15, 5.75, 4, greenFrame, GLASS_GREEN)
	Dress.box(L, "SouthPorch", -7.2, 1.45, 0.22, 3.8, 2.9, 0.44, {
		color = rgb(194, 192, 186),
		family = "painted_concrete",
	})
	Dress.sign(L, -7.2, 2.62, 0.46, 2.8, 0.42, rgb(48, 76, 62), {
		{ text = "관리사무소", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(L, 5.6, 5.95, 0.08, 3.6, 0.55, rgb(236, 240, 234), {
		{ text = "작은도서관", color = rgb(44, 86, 62), sy = 0.74 },
	}, { lit = false })

	-- 동측(F=E) · 북측(R=N) · 서측(B=W)
	glassStrip(F, -h + 1.2, h - 1.2, 1.15, 2.55, 4, greenFrame, GLASS_GREEN)
	glassStrip(F, -h + 1.2, h - 1.2, 4.2, 5.75, 4, greenFrame, GLASS_GREEN)
	glassStrip(R, -b.D / 2 + 1.6, b.D / 2 - 1.6, 4.2, 5.75, 6, greenFrame, GLASS_DARK)
	glassStrip(B, -h + 1.6, h - 1.6, 4.2, 5.75, 4, greenFrame, GLASS_DARK)
end

StandaloneBuildings["현진에버빌"] = function(model: Model)
	dispatchSiblings(model, "현진에버빌", {
		["vw-212-051900"] = dressEverville1Guard,
		["vw-213-049315"] = dressEverville1Community,
	})
end

-- ============================================================================
-- 11) 현진에버빌2차 ×1 (vw-226-051898 경비실 — 아파트동 vw-227..230 절대 비접촉)
--     거리뷰 XYOduK:339·_MOF6o:211: 흰 스타코 단층 경비실 + 암갈색 박공 기와 지붕 + 넓은 관측창.
-- ============================================================================
local function dressEverville2Guard(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L = b.front, b.right, b.left
	local h = b.W / 2
	local wallH = 2.95
	local stucco: Dress.Look = { color = rgb(232, 232, 228), family = "dryvit" }
	local roofLook: Dress.Look = { color = rgb(74, 58, 52), family = "roof_tile" }
	local frameCol = rgb(48, 52, 56)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.gable(F, "GableF", wallH, b.W, 1.15, 0.24, stucco)
	Dress.gable(b.back, "GableB", wallH, b.W, 1.15, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH, 1.15, 0.28, roofLook)

	glassStrip(F, -1.7, 1.7, 1.05, 2.25, 2, frameCol, GLASS_DARK)
	glassStrip(R, -1.1, 1.1, 1.05, 2.25, 2, frameCol, GLASS_DARK)
	glassStrip(L, -1.1, 1.1, 1.05, 2.25, 2, frameCol, GLASS_DARK)
	Dress.sign(F, 0, 2.58, 0.08, 1.8, 0.36, nil, {
		{ text = "경비실", color = rgb(52, 54, 58), sy = 0.82 },
	}, { lit = false })
end

StandaloneBuildings["현진에버빌2차"] = function(model: Model)
	dispatchSiblings(model, "현진에버빌2차", {
		["vw-226-051898"] = dressEverville2Guard,
	})
end

-- ============================================================================
-- 12-15) 현진에버빌3차 ×4 (vw-324 연도형 7점포 상가동 ShopFloor salon 보존,
--        vw-327 2F 관리·헬스/탁구동, vw-328 동측 경비실, vw-333 중앙 경비실)
--        고층 아파트동(vw-326, vw-329..332, vw-334..336)은 절대 비접촉!
-- ============================================================================
local function dressEverville3Shops(model: Model)
	-- vw-324-015852 (47.6, 116.5, 37.4×8.4 1F, F=N R=W L=E B=S):
	-- 거리뷰 gejxTp:180·skADvk:180·M42_Ea:180·taAruV:180:
	-- 갈색 벽돌 1층 연도형 상가 + 암갈색 기와 경사 파라펫 + 동(-u)→서(+u) 7개 점포 + 진녹색 어닝.
	local fl1 = 3.9
	local brickLook: Dress.Look = { color = rgb(142, 102, 82), family = "brick_red" }
	local roofTile: Dress.Look = { color = rgb(86, 60, 52), family = "roof_tile" }
	local awningGreen = rgb(26, 102, 68)
	local awningDark = rgb(36, 42, 46)
	local frameCol = rgb(48, 44, 42)

	-- facing="north", W=37.4 -> ShopFloor u∈[6.7, 18.7], center=12.7 -> doorAt=15.4 (|15.4-12.7|=2.7)
	local b, hasShop, r0, r1, door = openGround(model, 15.4, fl1, brickLook)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2

	-- 1층 정면(서측 코사마트 구간 ShopFloor 투시 + 나머지 6점포 불투명 유리)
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

	-- 상단 암갈색 기와 경사 파라펫(전면 + 지붕 캡)
	Dress.box(F, "RoofSlab", 0, fl1 + 0.14, -b.D / 2, b.W + 0.12, 0.28, b.D + 0.12, roofTile)
	local mansard =
		Dress.box(F, "MansardCoping", 0, fl1 + 0.48, 0.08, b.W + 0.16, 0.68, 0.36, roofTile)
	mansard.CFrame *= CFrame.Angles(math.rad(-22), 0, 0)

	-- 동(-u) → 서(+u) 7개 실측 점포 간판 + 어닝 (전화번호·로고 0건)
	-- 1) 라임 (-18.7..-13.5)
	Dress.sign(F, -16.1, 3.22, 0.22, 4.9, 0.82, rgb(34, 34, 38), {
		{ text = "라임", color = rgb(216, 84, 146), sy = 0.72 },
	}, { lit = true })
	Dress.awning(F, -16.1, 2.75, 4.7, 0.58, 0.28, awningDark)
	-- 2) 백양세탁소 (-13.5..-8.3)
	Dress.sign(F, -10.9, 3.22, 0.22, 4.9, 0.82, rgb(242, 238, 228), {
		{ text = "백양세탁소", color = rgb(44, 72, 108), sy = 0.68 },
	}, { lit = true })
	Dress.awning(F, -10.9, 2.75, 4.7, 0.58, 0.28, awningGreen)
	-- 3) GAMJA (-8.3..-3.1)
	Dress.sign(F, -5.7, 3.22, 0.22, 4.9, 0.82, rgb(236, 234, 226), {
		{ text = "GAMJA", color = rgb(58, 60, 66), sy = 0.72 },
	}, { lit = true })
	-- 4) Dress shop 8月 (-3.1..+2.1)
	Dress.sign(F, -0.5, 3.22, 0.22, 4.9, 0.82, rgb(32, 48, 86), {
		{ text = "Dress shop 8月", color = WHITE, sy = 0.64 },
	}, { lit = true })
	Dress.awning(F, -0.5, 2.75, 4.7, 0.58, 0.28, awningGreen)
	-- 5) 빨간 떡보끼 (+2.1..+7.3)
	Dress.sign(F, 4.7, 3.22, 0.22, 4.9, 0.82, rgb(206, 56, 36), {
		{ text = "빨간 떡보끼", color = rgb(252, 232, 86), sy = 0.7 },
	}, { lit = true })
	-- 6) 안동 푸른한우 (+7.3..+12.3)
	Dress.sign(F, 9.8, 3.22, 0.22, 4.7, 0.82, rgb(36, 36, 40), {
		{ text = "안동 푸른한우", color = WHITE, sy = 0.66 },
	}, { lit = true })
	-- 7) 코사마트 (+12.3..+18.5, 서측 워크어블 출입구 door=15.4)
	Dress.sign(F, 15.4, 3.22, 0.22, 5.9, 0.82, rgb(244, 244, 240), {
		{ text = "코사마트  나들가게", color = rgb(192, 42, 46), sy = 0.68 },
	}, { lit = true })

	-- 측면 및 단지 내 후면(B=S)
	local sideW = if hasShop then 0.12 else 0
	glassStrip(R, -2.6, 2.6, 1.0, 2.4, 2, frameCol, GLASS_DARK, sideW)
	glassStrip(L, -2.6, 2.6, 1.0, 2.4, 2, frameCol, GLASS_DARK, sideW)
	glassStrip(B, -14.0, 14.0, 1.1, 2.4, 8, frameCol, GLASS_DARK, sideW)
end

local function dressEverville3Community(model: Model)
	-- vw-327-046529 (74.7, 207.9, 20.5×10.0 2F, F=W R=S L=N B=E):
	-- 거리뷰 oTDI85:76·VK09Rs:97: 2층 연회백 스타코 단지 주민시설(탁구·헬스 클럽) +
	-- 중앙 돌출 황토색 박공 계단유리탑 + 원형 창 + 아치 포치 + 은색 깃대 3기.
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.6
	local stucco: Dress.Look = { color = rgb(224, 222, 216), family = "dryvit" }
	local ochre: Dress.Look = { color = rgb(206, 166, 118), family = "painted_concrete" }
	local roofBrown: Dress.Look = { color = rgb(86, 62, 50), family = "roof_tile" }
	local silverLook: Dress.Look = { color = rgb(188, 192, 198), material = METAL }
	local frameCol = rgb(48, 56, 60)

	Dress.mass(F, "CenterCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.gable(F, "GableF", wallH, b.W, 1.9, 0.24, stucco)
	Dress.gable(B, "GableB", wallH, b.W, 1.9, 0.24, stucco)
	Dress.pitched(F, b.W, b.D, wallH, 1.9, 0.26, roofBrown)

	-- 중앙 돌출 황토색 박공 유리탑(oTDI85:76 실측, 전면 오프셋 w=0.28에 창·박공 정확 부착)
	Dress.box(F, "OchreTower", 0.4, wallH * 0.5 + 0.35, 0.14, 3.6, wallH + 0.7, 0.28, ochre)
	local ochreFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0.4, 0, 0.28) * SPM),
		width = 3.6,
		parent = F.parent,
	}
	Dress.gable(ochreFace, "OchreGable", wallH + 0.7, 3.6, 1.15, 0.28, ochre)
	glassStrip(ochreFace, -1.3, 1.3, 0.5, wallH - 0.1, 2, frameCol, GLASS_DARK)

	-- 우측 원형 창(금속 테두리 링 + 원형 유리) + 황토색 아치 현관 포치
	local portRing = Dress.box(F, "RoundWindowFrame", 3.4, 4.9, 0.05, 0.08, 1.5, 1.5, {
		color = frameCol,
		material = METAL,
	})
	portRing.Shape = Enum.PartType.Cylinder
	portRing.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	local porthole = Dress.box(F, "RoundWindow", 3.4, 4.9, 0.08, 0.08, 1.32, 1.32, {
		color = GLASS_DARK,
		material = Enum.Material.Glass,
	})
	porthole.Shape = Enum.PartType.Cylinder
	porthole.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	Dress.box(F, "EntryPortico", 3.6, 1.55, 0.28, 3.6, 3.1, 0.56, ochre)
	Dress.box(
		F,
		"EntryDoorDark",
		3.6,
		1.15,
		0.54,
		1.8,
		2.2,
		0.1,
		{ color = frameCol, material = METAL }
	)

	-- 1~2층 창 및 실측 '탁구' / '헬스 클럽' 창문 표기
	glassStrip(F, -h + 1.0, -2.0, 1.1, 2.45, 3, frameCol, GLASS_DARK)
	glassStrip(F, -h + 1.0, -2.0, 4.15, 5.65, 3, frameCol, GLASS_BLUE)
	glassStrip(F, 5.6, h - 1.0, 1.1, 2.45, 2, frameCol, GLASS_DARK)
	glassStrip(F, 5.6, h - 1.0, 4.15, 5.65, 2, frameCol, GLASS_BLUE)
	Dress.sign(F, -5.8, 4.9, 0.18, 4.2, 0.72, rgb(42, 62, 84), {
		{ text = "탁  구", color = WHITE, sy = 0.76 },
	}, { lit = false })
	Dress.sign(F, 7.6, 4.9, 0.18, 4.0, 0.72, rgb(42, 62, 84), {
		{ text = "헬스 클럽", color = WHITE, sy = 0.72 },
	}, { lit = false })

	-- 전면 은색 깃대 3기(벽면 0.3m 이내 밀착, Dress.box 직접 용접)
	local polePieces: { BasePart } = {}
	for i = -1, 1 do
		table.insert(
			polePieces,
			Dress.box(F, "FlagpolePiece", -2.8 + i * 0.95, 3.6, 0.3, 0.08, 7.2, 0.08, silverLook)
		)
	end
	local poles = Dress.weld(polePieces, "CommunityFlagpoles", silverLook)
	poles.CanCollide = false
	poles.Parent = F.parent

	-- 후면·측면 창
	glassStrip(B, -h + 1.5, h - 1.5, 4.2, 5.6, 5, frameCol, GLASS_DARK)
	glassStrip(R, -3.2, 3.2, 4.2, 5.6, 2, frameCol, GLASS_DARK)
	glassStrip(L, -3.2, 3.2, 4.2, 5.6, 2, frameCol, GLASS_DARK)
end

local function dressEverville3GuardEast(model: Model)
	-- vw-328-050507 (50.9, 159.2, 6.4×4.2 1F): 거리뷰 YW1hDF:318·yGzL54:203 흰 스타코 + 적갈색 모임 기와 지붕
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L = b.front, b.right, b.left
	local h = b.W / 2
	local wallH = 2.85
	local stucco: Dress.Look = { color = rgb(232, 232, 228), family = "dryvit" }
	local roofRedBrown: Dress.Look = { color = rgb(94, 52, 46), family = "roof_tile" }
	local frameCol = rgb(44, 62, 56)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, stucco)
	hippedTileRoof(F, b.W, b.D, wallH, roofRedBrown)
	glassStrip(F, -1.8, 1.8, 1.15, 2.25, 2, frameCol, GLASS_GREEN)
	glassStrip(R, -1.0, 1.0, 1.15, 2.25, 1, frameCol, GLASS_GREEN)
	glassStrip(L, -1.0, 1.0, 1.15, 2.25, 1, frameCol, GLASS_GREEN)
end

local function dressEverville3GuardCenter(model: Model)
	-- vw-333-050508 (5.1, 161.4, 4.9×6.1 1F [quarterTurn=1]): 거리뷰 5tPGa7:7·BFKPph:227 벽돌 코너+무늬석재 벽+암회색 기와
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 2.9
	local wallStone: Dress.Look = { color = rgb(214, 210, 200), family = "tile_large" }
	local brickCorner: Dress.Look = { color = rgb(104, 78, 70), family = "brick_red" }
	local roofCharcoal: Dress.Look = { color = rgb(64, 68, 74), family = "roof_tile" }
	local frameCol = rgb(48, 52, 56)

	Dress.mass(F, "GuardCore", -h, h, 0, wallH, 0, b.D, wallStone)
	for _, sx in { -h + 0.3, h - 0.3 } do
		Dress.box(F, "CornerPierF", sx, wallH * 0.5, 0.04, 0.62, wallH, 0.1, brickCorner)
		Dress.box(B, "CornerPierB", sx, wallH * 0.5, 0.04, 0.62, wallH, 0.1, brickCorner)
	end
	hippedTileRoof(F, b.W, b.D, wallH, roofCharcoal)
	glassStrip(F, -1.5, 1.5, 1.1, 2.25, 2, frameCol, GLASS_DARK)
	glassStrip(R, -1.2, 1.2, 1.1, 2.25, 2, frameCol, GLASS_DARK)
	glassStrip(L, -1.2, 1.2, 1.1, 2.25, 2, frameCol, GLASS_DARK)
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
--     북서측 고등학교 교사 별관: 적갈색 벽돌 + 밝은 석재 층간 띠 + 3층 리듬 교실 띠창 + 옥상 계단실.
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
	local brickLook: Dress.Look = { color = rgb(154, 94, 76), family = "brick_red" }
	local stoneBand: Dress.Look = { color = rgb(212, 208, 200), family = "granite_panel" }
	local roofCap: Dress.Look = { color = rgb(92, 94, 98), family = "slate_stone" }
	local frameCol = rgb(62, 66, 72)

	Dress.mass(F, "SchoolWingCore", -h, h, 0, totalH, 0, b.D, brickLook)
	Dress.box(F, "RoofCoping", 0, totalH + 0.18, -b.D / 2, b.W + 0.18, 0.36, b.D + 0.18, roofCap)
	Dress.mass(F, "StairPenthouse", -h + 1.8, h - 1.8, totalH, totalH + 2.2, 6.0, 12.0, stoneBand)

	-- 층간 밝은 화강석 스팬드럴 띠 + 3층 교실 띠창(장변 R=E / L=W 중심)
	for fl = 1, 3 do
		local bandY = (fl - 1) * 3.45 + 0.55
		local winLo = (fl - 1) * 3.45 + 1.05
		local winHi = (fl - 1) * 3.45 + 2.75
		Dress.box(R, "SpandrelR_" .. tostring(fl), 0, bandY, 0.05, b.D + 0.06, 0.55, 0.1, stoneBand)
		Dress.box(L, "SpandrelL_" .. tostring(fl), 0, bandY, 0.05, b.D + 0.06, 0.55, 0.1, stoneBand)
		glassStrip(R, -b.D / 2 + 2.0, b.D / 2 - 2.0, winLo, winHi, 6, frameCol, GLASS_BLUE)
		glassStrip(L, -b.D / 2 + 2.0, b.D / 2 - 2.0, winLo, winHi, 6, frameCol, GLASS_DARK)
		glassStrip(F, -h + 1.8, h - 1.8, winLo, winHi, 2, frameCol, GLASS_BLUE)
		glassStrip(B, -h + 1.8, h - 1.8, winLo, winHi, 2, frameCol, GLASS_DARK)
	end
end

StandaloneBuildings["고등학교"] = function(model: Model)
	dispatchSiblings(model, "고등학교", {
		["vw-263-049325"] = dressHighSchoolAnnex,
	})
end

return StandaloneBuildings
