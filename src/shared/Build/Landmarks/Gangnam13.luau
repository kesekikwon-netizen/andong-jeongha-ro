--!strict
-- 강남13길 건물 7동 (36×4 천주교 정하동성당 본당·부속동·마당, 35 소우촌, 31 채움, 29 석재 공방).
-- 근거: 네이버 거리뷰 (RVfULeQuxw:33/:150 · zTYbk1SH__:79 · gfSByPoVsL:182 · O1nPIR_MdN:140 ·
-- j79ZS7LTPQ:1/:202 · Wc12EAxakF:6/:180/:242 · vh7AbQwQlB:186 · sm1S5o3FcQ:169 · Z0dQ7Hv-AQ:212).
-- 전화번호·인물·차량번호·URL·상표 도안·구형 관목은 넣지 않는다.
-- PBR MaterialVariant 와 Dress.weld 를 사용해 동당 ~24~46파트로 유지한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks

local Gangnam13 = {}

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
	if opts.everything then
		model:SetAttribute("interior", nil)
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
	local wz = wOff or (if solid then 0.165 else 0.12)
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.12 })
	else
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	local mw = if solid then wz + 0.02 else wz + 0.03
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, mw, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, mw, w, 0.055, 0.06, fl)
end

local function openGround(
	model: Model,
	doorTarget: number,
	floorH: number,
	look: Dress.Look,
	fallbackDir: Vector3?
): (Dress.Building?, boolean, number, number, number)
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop
		then safeOpen(model, { doorAt = doorTarget }, fallbackDir)
		else safeOpen(model, { everything = true }, fallbackDir)
	if not b then
		return nil, false, 0, 0, doorTarget
	end
	local h = b.W / 2
	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		local r0, r1 = sealRoomFillers(b, floorH, look)
		local door = math.clamp(b.doorU or doorTarget, r0 + 1.05, r1 - 1.05)
		if math.abs(doorTarget) >= 2.4 and math.abs(door) < 2.4 then
			if r1 - 1.05 >= 2.4 then
				door = math.min(r1 - 1.05, 2.8)
			elseif r0 + 1.05 <= -2.4 then
				door = math.max(r0 + 1.05, -2.8)
			end
		end
		clearDoorAisle(model, b.front, door)
		addFrontColliders(b.front, r0, r1, door, 2.52, look)
		for _, sf in { b.left, b.right, b.back } do
			Dress.wall(sf, "Side1F", -sf.width / 2, sf.width / 2, 0, floorH, 0.12, look)
		end
		return b, true, r0, r1, door
	else
		Dress.mass(b.front, "Ground1F", -h, h, 0, floorH, 0, b.D, look)
		return b, false, -h, h, doorTarget
	end
end

local function frontShopWall(
	F: Dress.Face,
	h: number,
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
		Dress.wall(F, "Front1F", -h, h, 0, floorH, 0.14, wallLook, holes)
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
					true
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
					true
				)
			end
		end
	else
		local c = math.max(2, math.round((g1 - g0) / 1.6))
		glazing(F, g0, g1, v0, v1, c, frame, tint, true)
	end
end

-- 성당 경계 녹색 메쉬 펜스(1파트 용접, BalconRail 이름 회피)
local function greenMeshFence(f: Dress.Face, u0: number, u1: number, wOff: number, height: number)
	local green: Dress.Look = { color = rgb(72, 138, 76), material = METAL }
	local pieces: { BasePart } = {}
	local w = u1 - u0
	local mid = (u0 + u1) / 2
	table.insert(pieces, Dress.box(f, "Top", mid, height - 0.04, wOff, w, 0.05, 0.04, green))
	table.insert(pieces, Dress.box(f, "Mid", mid, height * 0.52, wOff, w, 0.04, 0.03, green))
	table.insert(pieces, Dress.box(f, "Bot", mid, 0.08, wOff, w, 0.05, 0.04, green))
	local posts = math.max(4, math.floor(w / 1.4))
	for i = 0, posts do
		local pu = u0 + w * i / posts
		table.insert(
			pieces,
			Dress.box(f, "Post", pu, height / 2, wOff, 0.045, height, 0.045, green)
		)
	end
	local fence = Dress.weld(pieces, "ChurchFence", green)
	fence.Parent = f.parent
end

local function dressAll(model: Model, name: string, fn: (Model) -> ())
	local parent = model.Parent
	if parent then
		for _, sibling in parent:GetChildren() do
			if
				sibling:IsA("Model")
				and sibling.Name == name
				and not sibling:FindFirstChild("Landmark")
			then
				fn(sibling)
			end
		end
	elseif not model:FindFirstChild("Landmark") then
		fn(model)
	end
end

local function modelPosM(m: Model): Vector3
	local ref = m:FindFirstChild("Body") or m:FindFirstChild("ShopFloor") or m.PrimaryPart
	if ref and ref:IsA("BasePart") then
		return ref.Position / SPM
	end
	local cf = m:GetBoundingBox()
	return cf.Position / SPM
end

-- 1~4. 강남13길 36 (중복 4동 모두 천주교 정하동성당 경내):
--   vw-257-016368 (498.3, 51.8): 2층 박공 본당 (십자가 + 양 박공 '천주교 정하동성당')
--   vw-254-046546 (492.8, 67.5): 남서측 1층 회색 사이딩 교리·부속동 + 녹색 메쉬 펜스
--   vw-256-046547 (508.7, 64.5): 동측 1층 사목관 + 벽돌 마당 벤치 + 녹색 메쉬 펜스
--   vw-255-048522 (516.8, 48.1): 북동측 1층 회색 사이딩 교육관 + 녹색 메쉬 펜스
-- 근거: RVfULeQuxw:33 · zTYbk1SH__:79 · gfSByPoVsL:182 · O1nPIR_MdN:140 · j79ZS7LTPQ:1 · Wc12EAxakF:6 · vh7AbQwQlB:186
local CHURCH_SIDING: Dress.Look = { color = rgb(162, 170, 178), family = "metal_panel" }
local CHURCH_ROOF: Dress.Look = { color = rgb(94, 102, 110), family = "roof_metal" }
local CHURCH_PLINTH: Dress.Look = { color = rgb(146, 148, 146), family = "concrete_warm" }
local CROSS_LOOK: Dress.Look = { color = rgb(44, 48, 54), material = METAL }

local function buildChurchSanctuary(model: Model)
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F, B, L, R = b.front, b.back, b.left, b.right
	local h, EAVE, RISE = b.W / 2, 5.4, 2.2

	Dress.mass(F, "SanctuaryBody", -h, h, 0, EAVE, 0, b.D, CHURCH_SIDING)
	Dress.box(F, "PlinthF", 0, 0.28, 0.04, b.W + 0.08, 0.56, 0.08, CHURCH_PLINTH)
	Dress.gable(F, "GableF", EAVE, b.W, RISE, 0.25, CHURCH_SIDING)
	Dress.gable(B, "GableB", EAVE, b.W, RISE, 0.25, CHURCH_SIDING)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.35, CHURCH_ROOF)

	-- 남측(정면) 박공 꼭대기 십자가 + 남·북 박공 '천주교 정하동성당' 글씨
	Dress.box(F, "CrossV", 0, EAVE + RISE + 0.95, 0.08, 0.14, 1.85, 0.12, CROSS_LOOK)
	Dress.box(F, "CrossH", 0, EAVE + RISE + 1.25, 0.08, 1.08, 0.14, 0.12, CROSS_LOOK)
	for _, gf in { F, B } do
		Dress.sign(gf, 0, EAVE + RISE * 0.44, 0.10, 6.2, 1.05, nil, {
			{
				text = "천주교\n정하동성당",
				color = rgb(42, 62, 92),
				sy = 0.84,
				thick = 0.025,
			},
		}, { lit = false })
	end

	-- 남측 출입구 현관 + 좌우 창, 동서 측면 4열 예배당 창
	glazing(F, -2.4, 2.4, 0.14, 2.65, 2, WHITE, rgb(52, 68, 84), true)
	Dress.box(F, "PorchCanopy", 0, 2.88, 0.42, 5.4, 0.18, 0.82, CHURCH_ROOF)
	for _, wu in { -5.6, 5.6 } do
		Dress.window(F, wu, 2.6, 1.8, 1.8, { frame = WHITE, glass = rgb(52, 68, 84), cols = 2 })
	end
	for _, sf in { L, R } do
		for _, wu in { -7.2, -2.4, 2.4, 7.2 } do
			Dress.window(sf, wu, 2.8, 1.75, 1.95, {
				frame = WHITE,
				glass = rgb(52, 68, 84),
				cols = 2,
				rows = 2,
			})
		end
	end
	Dress.plate(F, -h + 0.55, "36")
end

local function buildChurchFrontHall(model: Model)
	-- vw-254-046546 (492.8, 67.5, 12.8×4.8m): RoadviewShops 오기(4층)를 실물 1층 회색 사이딩 교리실로 정정
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.36, 0, 0.93))
	if not b then
		return
	end
	local F, B = b.front, b.back
	local h, TOP = b.W / 2, 3.35

	local hallFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -0.35 * SPM),
		width = b.W,
		parent = F.parent,
	}
	Dress.mass(F, "HallBody", -h, h, 0, TOP, 0.35, b.D, CHURCH_SIDING)
	Dress.gable(hallFace, "HallGableF", TOP, b.W, 0.85, 0.2, CHURCH_SIDING)
	Dress.gable(B, "HallGableB", TOP, b.W, 0.85, 0.2, CHURCH_SIDING)
	Dress.pitched(hallFace, b.W, b.D - 0.35, TOP, 0.85, 0.24, CHURCH_ROOF)
	for _, wu in { -4.0, -1.3, 1.4, 4.1 } do
		Dress.window(F, wu, 1.72, 1.55, 1.12, {
			frame = WHITE,
			glass = rgb(56, 70, 82),
			cols = 2,
			w = -0.35,
		})
	end
	greenMeshFence(F, -h + 0.1, h - 0.1, 0.02, 1.25)
end

local function buildChurchEastWing(model: Model)
	-- vw-256-046547 (508.7, 64.5, 7.9×15.0m): 북측 1층 사목동 + 남측 벽돌 성당 마당·벤치·녹색 펜스
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.35, 0, 0.94))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.35
	local yardD = 6.2
	local brickYard: Dress.Look = { color = rgb(142, 92, 82), family = "paving_block" }
	local benchWood: Dress.Look = { color = rgb(138, 92, 56), material = WOOD }

	Dress.mass(F, "ChurchYard", -h + 0.1, h - 0.1, 0, 0.08, 0.1, yardD, brickYard)
	Dress.mass(F, "EastAnnexBody", -h, h, 0, TOP, yardD, b.D, CHURCH_SIDING)
	Dress.box(
		F,
		"EastAnnexRoof",
		0,
		TOP + 0.16,
		-(yardD + b.D) / 2,
		b.W + 0.24,
		0.28,
		b.D - yardD + 0.24,
		CHURCH_ROOF,
		true
	)
	for _, wu in { -1.8, 1.8 } do
		Dress.window(F, wu, 1.72, 1.55, 1.08, {
			frame = WHITE,
			glass = rgb(56, 70, 82),
			cols = 2,
			w = -yardD,
		})
	end
	-- 마당 목재 벤치 2개
	for _, bz in { -2.2, -4.4 } do
		Dress.box(F, "YardBench", 0, 0.46, bz, 1.85, 0.12, 0.48, benchWood, true)
		Dress.box(F, "YardBenchBack", 0, 0.82, bz - 0.20, 1.85, 0.42, 0.08, benchWood)
	end
	greenMeshFence(F, -h + 0.1, h - 0.1, 0.02, 1.25)
end

local function buildChurchNEAnnex(model: Model)
	-- vw-255-048522 (516.8, 48.1, 11.9×8.7m): 북동측 1층 회색 사이딩 교육동 + 북측 녹색 펜스
	local b = safeOpen(model, { everything = true }, Vector3.new(-0.31, 0, 0.95))
	if not b then
		return
	end
	local F, B = b.front, b.back
	local h, TOP = b.W / 2, 3.55

	Dress.mass(F, "NEAnnexBody", -h, h, 0, TOP, 0.25, b.D - 0.25, CHURCH_SIDING)
	Dress.box(F, "NEAnnexRoof", 0, TOP + 0.16, -b.D / 2, b.W + 0.24, 0.28, b.D, CHURCH_ROOF, true)
	for _, wu in { -3.2, 0, 3.2 } do
		Dress.window(F, wu, 1.78, 1.45, 1.05, {
			frame = WHITE,
			glass = rgb(56, 70, 82),
			cols = 2,
			w = -0.25,
		})
		Dress.window(B, wu, 1.78, 1.45, 1.05, {
			frame = WHITE,
			glass = rgb(56, 70, 82),
			cols = 2,
			w = -0.25,
		})
	end
	greenMeshFence(B, -h + 0.1, h - 0.1, 0.02, 1.25)
end

Gangnam13["강남13길 36"] = function(model: Model)
	dressAll(model, "강남13길 36", function(m: Model)
		local bid = m:GetAttribute("blockId")
		if bid == "vw-257-016368" then
			buildChurchSanctuary(m)
		elseif bid == "vw-254-046546" then
			buildChurchFrontHall(m)
		elseif bid == "vw-256-046547" then
			buildChurchEastWing(m)
		elseif bid == "vw-255-048522" then
			buildChurchNEAnnex(m)
		else
			local p = modelPosM(m)
			if p.Z < 58 and p.X < 508 then
				buildChurchSanctuary(m)
			elseif p.Z >= 58 and p.X < 500 then
				buildChurchFrontHall(m)
			elseif p.Z >= 58 then
				buildChurchEastWing(m)
			else
				buildChurchNEAnnex(m)
			end
		end
	end)
end

-- 5. 강남13길 35 (vw-253-022546): 2층 회색 화강석 + 2층 테라코타 목재 루버 띠 '한우의 명가 소우촌 동부'.
-- 근거: j79ZS7LTPQ:202 · RVfULeQuxw:150 · Wc12EAxakF:242
Gangnam13["강남13길 35"] = function(model: Model)
	local stoneGray: Dress.Look = { color = rgb(126, 128, 130), family = "granite_panel" }
	local cedarWood: Dress.Look = { color = rgb(192, 108, 66), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, 2.6, 3.4, stoneGray)
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 6.8

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stoneGray)
	Dress.parapet(b, TOP, 0.42, stoneGray, rgb(64, 66, 70))

	-- 1층 정면: ShopFloor 보존 + 넓은 청록 어닝창 + 검정 '한우의 명가 소우촌 동부' 간판 + 번호판 35
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.5,
		h - 0.5,
		0.95,
		2.38,
		stoneGray,
		INK,
		rgb(54, 86, 102)
	)
	Dress.sign(F, -0.4, 2.94, 0.22, b.W - 1.6, 0.66, rgb(32, 34, 38), {
		{
			text = '<font color="#E8DDD0">한우의 명가</font>  <font color="#D84638">소우촌</font> <font color="#E6B268">동부</font>',
			color = WHITE,
			sy = 0.70,
			thick = 0.03,
		},
	})
	Dress.plate(F, -h + 0.45, "35")

	-- 2층 테라코타 우드 스팬드럴 띠 + 청록 창 3열
	Dress.box(F, "WoodBandF", 0, 5.1, 0.08, b.W - 0.8, 1.55, 0.10, cedarWood)
	glazing(F, -h + 0.8, h - 0.8, 4.35, 5.85, 3, INK, rgb(54, 86, 102), true, 0.15)
	for _, sf in { L, R } do
		Dress.box(sf, "WoodBandS", 0, 5.1, 0.08, sf.width * 0.6, 1.45, 0.10, cedarWood)
		Dress.window(
			sf,
			0,
			5.1,
			3.4,
			1.35,
			{ frame = INK, glass = rgb(54, 86, 102), cols = 2, w = 0.08 }
		)
	end
end

-- 6. 강남13길 31 (vw-252-011874): 2층 밝은 베이지 줄눈 석재 한식당 '채움'.
-- 근거: Wc12EAxakF:180 · sm1S5o3FcQ:169
Gangnam13["강남13길 31"] = function(model: Model)
	local lightStone: Dress.Look = { color = rgb(214, 208, 198), family = "stone_light" }
	local canopyDark: Dress.Look = { color = rgb(62, 62, 60), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, lightStone)
	if not b then
		return
	end
	local F, L, R = b.front, b.left, b.right
	local h, TOP = b.W / 2, 6.8

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, lightStone)
	Dress.parapet(b, TOP, 0.42, lightStone, rgb(146, 142, 136))

	-- 1층 정면: ShopFloor 보존 + 좌우 불투명 유리·메뉴 창 + 중앙 캐노피 + 조각 글씨 '채 움' + 번호판 31
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.45,
		h - 0.45,
		0.16,
		2.42,
		lightStone,
		rgb(72, 74, 70),
		rgb(82, 104, 92)
	)
	Dress.box(F, "EntryCanopy", 0, 2.74, 0.34, b.W - 0.6, 0.18, 0.68, canopyDark)
	Dress.sign(F, 0, 3.68, 0.16, 4.4, 1.05, nil, {
		{ text = "채  움", color = rgb(36, 36, 36), sy = 0.82, thick = 0.04 },
	})
	Dress.sign(F, 0.25, 1.15, 0.16, 2.0, 0.95, rgb(228, 224, 212), {
		{ text = "고등어 정식\n채움", color = rgb(44, 52, 46), sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, h - 1.9, 1.15, 0.16, 2.2, 0.95, rgb(232, 198, 44), {
		{
			text = "안동 찜닭 · 삼계탕\n채움",
			color = rgb(36, 34, 30),
			sy = 0.70,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.plate(F, h - 0.42, "31")

	-- 2층 좁은 세로 창 4열(Wc12EAxakF:180) + 측면 상부 리본창(sm1S5o3FcQ:169)
	for _, wu in { -3.8, -1.3, 1.3, 3.8 } do
		Dress.window(F, wu, 5.25, 0.92, 1.55, {
			frame = rgb(58, 72, 66),
			glass = rgb(72, 96, 88),
			cols = 1,
			rows = 2,
		})
	end
	for _, sf in { L, R } do
		glazing(sf, -4.2, 4.2, 4.45, 5.85, 4, rgb(58, 72, 66), rgb(72, 96, 88), true, 0.10)
	end
end

-- 7. 강남13길 29 (vw-251-011873): 1층 박공지붕 따뜻한 황갈석조·벽돌 공방·창고(우측 흰색 롤업 셔터).
-- 근거: Z0dQ7Hv-AQ:212 · sm1S5o3FcQ:169
Gangnam13["강남13길 29"] = function(model: Model)
	local warmStone: Dress.Look = { color = rgb(166, 146, 118), family = "brick_beige" }
	local roofDark: Dress.Look = { color = rgb(68, 70, 74), family = "roof_metal" }
	local shutterWhite: Dress.Look = { color = rgb(228, 228, 224), family = "metal_panel" }
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.7, warmStone)
	if not b then
		return
	end
	local F, B = b.front, b.back
	local h, EAVE, RISE = b.W / 2, 3.7, 1.55

	Dress.gable(F, "WorkshopGableF", EAVE, b.W, RISE, 0.25, warmStone)
	Dress.gable(B, "WorkshopGableB", EAVE, b.W, RISE, 0.25, warmStone)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.26, roofDark)

	if hasShop then
		frontShopWall(
			F,
			h,
			EAVE,
			true,
			r0,
			r1,
			door,
			-h + 0.8,
			0.4,
			1.15,
			2.15,
			warmStone,
			WHITE,
			rgb(56, 68, 76)
		)
	else
		Dress.window(
			F,
			-h + 1.4,
			1.65,
			0.95,
			0.82,
			{ frame = WHITE, glass = rgb(56, 68, 76), cols = 1 }
		)
		Dress.window(F, -0.4, 1.45, 1.25, 0.85, { frame = INK, glass = rgb(52, 62, 70), cols = 2 })
	end
	-- 중앙 우측 갈색 출입문 + 초록 차양 + 우측(+u) 대형 흰색 롤업 셔터
	Dress.box(F, "WoodEntryDoor", 1.05, 1.08, 0.165, 0.96, 2.08, 0.05, {
		color = rgb(138, 86, 52),
		material = WOOD,
	})
	Dress.awning(F, 1.05, 2.38, 1.45, 0.42, 0.24, rgb(42, 102, 72))
	Dress.box(F, "RollupShutter", h - 2.25, 1.55, 0.17, 3.85, 2.95, 0.06, shutterWhite)
	Dress.plate(F, -h + 0.52, "29")
end

return Gangnam13
