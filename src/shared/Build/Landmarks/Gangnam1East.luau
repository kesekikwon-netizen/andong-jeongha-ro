--!strict
-- 강남1길 동·남측 상가·다가구 32동 / 29키 (Section J 전수 실측 외관 감사 + EXPERT_FACADE.md 리빌드).
-- 대상: 127·128·130·132·136·140·143×2·144·150·133-3·133-4·133-5·133-9·133-11·133-13·133-16·
--       133-17·133-19·133-20×2·133-26×2·133-32·133-33(파리바게뜨)·145-7·145-10·145-11·145-12·
--       145-15·145-19·145-23.
-- 근거: PAIRS/Gangnam1East__*.jpg 29종 전수 비교 + 네이버 거리뷰 2026-04 고해상도 크롭
--   (P6tJIDQm2vgGBdEQluQEjg:286, nZX6de-zX3jbfQMWsGnjQw, Uviyhq7WUg, ZvkRi4TJla, VyaSJm6tg7,
--    mR1lc2RuML, wksU9L4mT3, AABfcCb_Hq, i4hr4qOrCb, mtU_hzj7NH, j6BW6JUp_g, WYpc-8cdw0,
--    fEFyMY4eNu, d3QnQrYAnG, El6C-G8ibL, I3wcBAqUKV, homCX0ovCE, doMSPX4Ac5, Tv8rXgyypm,
--    GR6qFYZAW6, AhFRx4Mnvq, XlomMoKXrz, PhGXFC34Ug, -s2SAgyNXU, 0_89gpboMW, MxtixOIhDA,
--    5cPwYm1_Y5, cTVkob_6eU, xT-qc284Yj).
-- 원칙:
--   * granite_panel 에는 d84a1fb 가 600mm 줄눈을 자동 생성하므로 수동 줄눈선을 중복하지 않는다.
--   * 전화번호·인물·정치현수막·차량번호·URL·ADT/상표 로고·구형 관목·미확인 상호 창작 0건.
--   * 모든 ShopFloor 실내 출입문(136 북문, 132 FillerE, 133-32 FillerB 알코브, ensureFullBody) 100% 보존.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new

local WHITE = rgb(246, 246, 244)
local OFF_WHITE = rgb(236, 234, 228)
local INK = rgb(28, 30, 34)
local CHARCOAL = rgb(44, 48, 54)
local STEEL = rgb(116, 122, 130)
local STAINLESS = rgb(192, 198, 206)
local SILL_STONE = rgb(164, 160, 154)
local RAIN_STAIN = rgb(124, 120, 114)
local YELLOW_GAS = rgb(224, 178, 38)
local PLATE_BLUE = rgb(26, 66, 128)
local WARM_BULB = rgb(255, 238, 198)

local METAL = Enum.Material.Metal
local WOOD = Enum.Material.WoodPlanks
local CONCRETE = Enum.Material.Concrete
local SMOOTH = Enum.Material.SmoothPlastic
local FABRIC = Enum.Material.Fabric
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

local Gangnam1East = {}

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

-- 1층 실내(floors==1) 건물의 전체 외곽 임시 Body 복원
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

local function safeOpen(
	model: Model,
	opts: { everything: boolean?, doorAt: number?, noRoofGear: boolean? },
	fallbackDir: Vector3?
): Dress.Building?
	ensureFullBody(model)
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
			marker.Size = V(1, 1, 1)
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

local function faceToward(b: Dress.Building, dirXZ: Vector3): Dress.Face
	local target = V(dirXZ.X, 0, dirXZ.Z).Unit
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

-- =============================================================================
-- 공용 정밀 건축·외장 헬퍼 (EXPERT_FACADE.md + Section J 기준)
-- =============================================================================

local function worldPosM(f: Dress.Face, u: number, v: number, w: number): (Vector3, number)
	local cf = f.cf * CFrame.new(V(u, v, w) * SPM)
	local look = cf.LookVector
	return cf.Position / SPM, math.atan2(-look.X, -look.Z)
end

-- 한국 도로명 파란 건물번호판(강남1길 + 번지)
local function addrPlate(f: Dress.Face, u: number, v: number, numText: string, w: number?)
	local pw = if #numText >= 5 then 0.46 elseif #numText >= 4 then 0.42 else 0.36
	local wz = w or 0.16
	Dress.box(
		f,
		"PlateTrim",
		u,
		v,
		wz - 0.015,
		pw + 0.04,
		0.32,
		0.025,
		{ color = WHITE, material = METAL }
	)
	Dress.sign(f, u, v, wz, pw, 0.28, PLATE_BLUE, {
		{ text = "강남1길", color = OFF_WHITE, y = 0.24, sy = 0.28 },
		{ text = numText, color = WHITE, y = 0.68, sy = 0.56 },
	}, { lit = false })
end

-- 정밀 창호: 내창 프레임·중간 새시·하부 여닫이(hopper)·화강석 창대·상부 린텔·빗물 얼룩·선택 필름/후드
local function detailWin(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3,
		glass: Color3?,
		film: Color3?,
		frameThick: number?,
		hood: Color3?,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Color3?,
		hopper: boolean?,
		innerSash: boolean?,
		stain: boolean?,
	}
)
	local w = opts.w or 0.02
	local cols = opts.cols or (if su >= 3.2 then 4 elseif su >= 2.2 then 2 else 1)
	local rows = opts.rows or 1
	Dress.window(f, u, v, su, sv, {
		frame = opts.frame,
		glass = opts.glass or rgb(54, 78, 92),
		cols = cols,
		rows = rows,
		w = w,
		sill = opts.sill or SILL_STONE,
	})
	if opts.film then
		local flm = Dress.box(f, "WinFilm", u, v, w + 0.092, su - 0.04, sv - 0.04, 0.012, {
			color = opts.film,
			material = SMOOTH,
			reflect = 0.03,
		})
		flm.Transparency = 0.14
		flm.CastShadow = false
	end
	local frLook: Dress.Look = { color = opts.frame, material = METAL }
	if opts.frameThick and opts.frameThick > 0.06 then
		local ft = opts.frameThick
		Dress.box(
			f,
			"WideFrameT",
			u,
			v + sv / 2 + ft * 0.35,
			w + 0.09,
			su + ft * 2,
			ft,
			0.09,
			frLook
		)
		Dress.box(
			f,
			"WideFrameB",
			u,
			v - sv / 2 - ft * 0.35,
			w + 0.09,
			su + ft * 2,
			ft,
			0.09,
			frLook
		)
		Dress.box(
			f,
			"WideFrameL",
			u - su / 2 - ft * 0.35,
			v,
			w + 0.09,
			ft,
			sv + ft * 2,
			0.09,
			frLook
		)
		Dress.box(
			f,
			"WideFrameR",
			u + su / 2 + ft * 0.35,
			v,
			w + 0.09,
			ft,
			sv + ft * 2,
			0.09,
			frLook
		)
	end
	-- 상부 물끊기 린텔 + 선택적 창문 빗물 후드
	Dress.box(f, "WinLintel", u, v + sv / 2 + 0.09, w + 0.06, su + 0.24, 0.06, 0.12, frLook)
	if opts.hood then
		local hLook: Dress.Look = { color = opts.hood, material = METAL }
		local hd =
			Dress.box(f, "WinHood", u, v + sv / 2 + 0.18, w + 0.24, su + 0.26, 0.05, 0.44, hLook)
		hd.CFrame = f.cf
			* CFrame.new(V(u, v + sv / 2 + 0.18, w + 0.24) * SPM)
			* CFrame.Angles(math.rad(16), 0, 0)
	end
	-- 하부 여닫이(프로젝트/호퍼) 가로바 + 소분할(한국 상가 2층 창 핵심 실측 요소)
	if opts.hopper then
		local hv = v - sv / 2 + sv * 0.30
		Dress.box(f, "HopperBar", u, hv, w + 0.105, su, 0.055, 0.055, frLook)
		local subCols = math.max(cols, math.min(8, math.floor(su / 0.85)))
		for i = 1, subCols - 1 do
			Dress.box(
				f,
				"HopperSub",
				u - su / 2 + su * i / subCols,
				v - sv / 2 + sv * 0.15,
				w + 0.105,
				0.04,
				sv * 0.30,
				0.045,
				frLook
			)
		end
	elseif opts.innerSash then
		-- 미닫이 안쪽 이중 창틀(수평 중첩 새시 + 내부 테두리)
		local sashCol = opts.frame:Lerp(WHITE, 0.16)
		local sLook: Dress.Look = { color = sashCol, material = METAL }
		if not opts.film then
			Dress.box(f, "InnerSashL", u - su * 0.24, v, w + 0.095, su * 0.46, sv - 0.08, 0.02, {
				color = opts.glass or rgb(54, 78, 92),
				reflect = 0.22,
			})
		end
		Dress.box(f, "SashStile", u + 0.04, v, w + 0.108, 0.045, sv - 0.06, 0.04, sLook)
	end
	-- 창대 양끝 아래 미세 빗물 얼룩
	if opts.stain ~= false then
		for _, s in { -1, 1 } do
			local st = Dress.box(
				f,
				"SillStain",
				u + s * (su * 0.42),
				v - sv / 2 - 0.30,
				w + 0.012,
				0.16,
				0.34,
				0.012,
				{ color = RAIN_STAIN, material = CONCRETE }
			)
			st.Transparency = 0.64
			st.CastShadow = false
		end
	end
end

-- 리브 + 밸런스(+ 선택적 타원 크레스트·스캘럽·주름·전구)가 있는 정밀 어닝
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3,
	opts: {
		valanceText: string?,
		valanceTextColor: Color3?,
		crest: boolean?,
		stripes: Color3?,
		scallop: Color3?,
		scallopAlt: Color3?,
		bulbs: boolean?,
		pleats: boolean?,
		wOff: number?,
	}?
)
	local wOff = if opts and opts.wOff then opts.wOff else 0.12
	local fAwning: Dress.Face = {
		cf = f.cf * CFrame.new(0, 0, wOff * SPM),
		width = f.width,
		parent = f.parent,
	}
	Dress.awning(fAwning, u, v, su, out, drop, color)
	-- 하부 지지 강철 리브(프레임)
	local ribCount = math.max(3, math.floor(su / 1.15) + 1)
	local ribLen = math.sqrt(out * out + drop * drop)
	local tilt = math.atan2(drop, out)
	local steelLook: Dress.Look = { color = CHARCOAL, material = METAL }
	for i = 0, ribCount - 1 do
		local ru = u - su / 2 + 0.12 + (su - 0.24) * i / math.max(1, ribCount - 1)
		local r = Dress.box(
			fAwning,
			"AwningRib",
			ru,
			v - drop / 2 - 0.04,
			out / 2,
			0.035,
			0.045,
			ribLen,
			steelLook
		)
		r.CFrame = fAwning.cf
			* CFrame.new(V(ru, v - drop / 2 - 0.04, out / 2) * SPM)
			* CFrame.Angles(tilt, 0, 0)
	end
	-- 상면 천 주름(133-33 파리바게뜨 실측 네이비 어닝 접힘 주름)
	if opts and opts.pleats then
		local pCount = math.max(4, math.floor(su / 0.42))
		local pleatLook: Dress.Look = { color = color:Lerp(INK, 0.26), material = FABRIC }
		local pleatPieces: { BasePart } = {}
		for i = 1, pCount - 1 do
			local pu = u - su / 2 + su * i / pCount
			local pl = Dress.box(
				fAwning,
				"AwningPleat",
				pu,
				v - drop / 2 + 0.022,
				out / 2,
				0.045,
				0.022,
				ribLen - 0.04,
				pleatLook
			)
			pl.CFrame = fAwning.cf
				* CFrame.new(V(pu, v - drop / 2 + 0.022, out / 2) * SPM)
				* CFrame.Angles(tilt, 0, 0)
			table.insert(pleatPieces, pl)
		end
		if #pleatPieces >= 2 then
			local pm = Dress.weld(pleatPieces, "AwningPleats", pleatLook)
			pm.CanCollide = false
			pm.CastShadow = false
			pm.Parent = fAwning.parent
		end
	end
	-- 밸런스 줄무늬(132 등)
	if opts and opts.stripes then
		local nSt = math.max(6, math.floor(su / 0.28))
		for i = 0, nSt - 1, 2 do
			local suX = u - su / 2 + (i + 0.5) * (su / nSt)
			Dress.box(
				fAwning,
				"ValanceStripe",
				suX,
				v - drop - 0.13,
				out + 0.02,
				su / nSt * 0.55,
				0.26,
				0.018,
				{ color = opts.stripes, material = FABRIC }
			)
		end
	end
	-- 밸런스 하단 물결/가랜드 스캘럽(130·132 등)
	if opts and opts.scallop then
		local nSc = math.max(6, math.floor(su / 0.28))
		local tabW = su / nSc
		local scA: { BasePart } = {}
		local scB: { BasePart } = {}
		local lookA: Dress.Look = { color = opts.scallop, material = FABRIC }
		local lookB: Dress.Look = {
			color = opts.scallopAlt or opts.scallop,
			material = FABRIC,
		}
		for i = 0, nSc - 1 do
			local sx = u - su / 2 + (i + 0.5) * tabW
			local isAlt = opts.scallopAlt ~= nil and (i % 2 == 1)
			local piece = Dress.box(
				fAwning,
				"ValanceScallop",
				sx,
				v - drop - 0.30,
				out + 0.015,
				tabW * 0.72,
				0.10,
				0.022,
				if isAlt then lookB else lookA
			)
			if isAlt then
				table.insert(scB, piece)
			else
				table.insert(scA, piece)
			end
		end
		if #scA >= 2 then
			local m = Dress.weld(scA, "AwningScallopsA", lookA)
			m.CanCollide = false
			m.CastShadow = false
			m.Parent = fAwning.parent
		end
		if #scB >= 2 then
			local m = Dress.weld(scB, "AwningScallopsB", lookB)
			m.CanCollide = false
			m.CastShadow = false
			m.Parent = fAwning.parent
		end
	end
	-- 어닝 하부 전구 줄(133-3 실측)
	if opts and opts.bulbs then
		local nB = math.max(4, math.floor(su / 0.62))
		for i = 0, nB - 1 do
			local bu = u - su / 2 + 0.22 + (su - 0.44) * i / math.max(1, nB - 1)
			local blb = Dress.box(
				fAwning,
				"AwningBulb",
				bu,
				v - drop - 0.08,
				out - 0.10,
				0.065,
				0.075,
				0.065,
				{ color = WARM_BULB, material = Enum.Material.Neon }
			)
			blb.CastShadow = false
		end
	end
	-- 타원형 크레스트 배지(133-33 파리바게뜨 실측 네이비 어닝 흰색 크레스트 — 기하 문양, 상표 도안 미복제)
	if opts and opts.crest then
		Dress.box(
			fAwning,
			"AwningCrestOuter",
			u,
			v - drop - 0.13,
			out + 0.025,
			0.44,
			0.22,
			0.02,
			{ color = OFF_WHITE, material = METAL }
		)
		Dress.box(
			fAwning,
			"AwningCrestInner",
			u,
			v - drop - 0.13,
			out + 0.032,
			0.34,
			0.14,
			0.015,
			{ color = color, material = FABRIC }
		)
	end
	if opts and opts.valanceText then
		Dress.sign(fAwning, u, v - drop - 0.13, out + 0.035, su * 0.86, 0.22, nil, {
			{ text = opts.valanceText, color = opts.valanceTextColor or WHITE, sy = 0.78 },
		}, { lit = false })
	end
end

-- 4분할 곡면 아치 폴리카보네이트 캐노피(150 자갈색 아치·145-7 청록 반원 아치 실측!)
local function curvedAwning(
	f: Dress.Face,
	u: number,
	vTop: number,
	su: number,
	out: number,
	drop: number,
	sheetColor: Color3,
	rimColor: Color3,
	wOff: number?
)
	local wz = wOff or 0.08
	local segs = 4
	local sheetLook: Dress.Look = { color = sheetColor, material = SMOOTH }
	local rimLook: Dress.Look = { color = rimColor, material = METAL }
	local ribCount = math.max(3, math.floor(su / 0.95) + 1)
	for s = 1, segs do
		local a0 = (s - 1) / segs * (math.pi * 0.44)
		local a1 = s / segs * (math.pi * 0.44)
		local z0, y0 = math.sin(a0) * out, vTop - (1 - math.cos(a0)) * drop
		local z1, y1 = math.sin(a1) * out, vTop - (1 - math.cos(a1)) * drop
		local zm, ym = (z0 + z1) * 0.5, (y0 + y1) * 0.5
		local dz, dy = z1 - z0, y0 - y1
		local segLen = math.sqrt(dz * dz + dy * dy) + 0.02
		local ang = math.atan2(dy, dz)
		local p = Dress.box(f, "CurvedCanopySheet", u, ym, wz + zm, su, 0.032, segLen, sheetLook)
		p.CFrame = f.cf * CFrame.new(V(u, ym, wz + zm) * SPM) * CFrame.Angles(ang, 0, 0)
		p.Transparency = 0.24
		p.CastShadow = true
		for i = 0, ribCount - 1 do
			local ru = u - su / 2 + 0.06 + (su - 0.12) * i / math.max(1, ribCount - 1)
			local rb = Dress.box(
				f,
				"CurvedCanopyRib",
				ru,
				ym - 0.018,
				wz + zm,
				0.04,
				0.045,
				segLen,
				rimLook
			)
			rb.CFrame = f.cf
				* CFrame.new(V(ru, ym - 0.018, wz + zm) * SPM)
				* CFrame.Angles(ang, 0, 0)
		end
	end
	local zEnd = math.sin(math.pi * 0.44) * out
	local yEnd = vTop - (1 - math.cos(math.pi * 0.44)) * drop
	Dress.box(f, "CurvedCanopyFrontRim", u, yEnd, wz + zEnd, su + 0.06, 0.055, 0.055, rimLook)
	Dress.box(f, "CurvedCanopyWallBar", u, vTop, wz + 0.02, su + 0.06, 0.06, 0.05, rimLook)
end

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이) + 순수 ASCII 영문만 BuilderSans ExtraBold(한글 CJK 글꼴 보존!)
-- 양면 돌출 간판(Dress.blade)의 Left/Right SurfaceGui 도 모두 보정한다.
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

-- 입체 테두리 프레임 + 간판(항상 벽/마감 앞쪽에 배치해 가려짐 0건) + 선택적 투광등
local function framedSign(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	su: number,
	sv: number,
	frameColor: Color3,
	boardColor: Color3,
	labels: { Dress.Label },
	opts: { lit: boolean?, border: number?, lamps: number? }?
): Part
	local b = if opts and opts.border then opts.border else 0.08
	Dress.box(
		f,
		"SignFrame",
		u,
		v,
		w,
		su + b * 2,
		sv + b * 2,
		0.14,
		{ color = frameColor, material = METAL }
	)
	local signPart = Dress.sign(f, u, v, w + 0.06, su, sv, boardColor, labels, {
		lit = if opts and opts.lit ~= nil then opts.lit else true,
	})
	if opts and opts.lamps and opts.lamps > 0 then
		local n = opts.lamps
		for i = 1, n do
			local lu = u - su * 0.38 + su * 0.76 * (i - 1) / math.max(1, n - 1)
			if n == 1 then
				lu = u
			end
			Dress.box(
				f,
				"SignLampArm",
				lu,
				v + sv / 2 + b + 0.08,
				w + 0.22,
				0.035,
				0.035,
				0.44,
				{ color = CHARCOAL, material = METAL }
			)
			Dress.box(
				f,
				"SignLampHead",
				lu,
				v + sv / 2 + b + 0.04,
				w + 0.42,
				0.14,
				0.07,
				0.10,
				{ color = CHARCOAL, material = METAL }
			)
		end
	end
	return signPart
end

-- 깊이감 있는 매입 계단실/로비 출입구(검정 외곽선 대신 실제 리세스 문 + 손잡이 + 푸시플레이트 + 매트 + 등)
local function recessedEntry(
	f: Dress.Face,
	u: number,
	vBase: number,
	su: number,
	sv: number,
	opts: {
		frame: Color3?,
		portalLook: Dress.Look?,
		w: number?,
		steps: number?,
		lamp: boolean?,
		plateNum: string?,
		plateSide: number?,
		doubleDoor: boolean?,
		mat: boolean?,
	}?
)
	local w = if opts and opts.w then opts.w else 0.14
	local fr = if opts and opts.frame then opts.frame else CHARCOAL
	local frLook: Dress.Look = { color = fr, material = METAL }
	local portalLook: Dress.Look = if opts and opts.portalLook then opts.portalLook else frLook
	-- 외부 돌출 포털 기둥 & 상인방(깊이감 연출)
	Dress.box(
		f,
		"EntryRevealL",
		u - su / 2 - 0.07,
		vBase + sv / 2,
		w + 0.06,
		0.14,
		sv + 0.12,
		0.20,
		portalLook
	)
	Dress.box(
		f,
		"EntryRevealR",
		u + su / 2 + 0.07,
		vBase + sv / 2,
		w + 0.06,
		0.14,
		sv + 0.12,
		0.20,
		portalLook
	)
	Dress.box(
		f,
		"EntryRevealTop",
		u,
		vBase + sv + 0.08,
		w + 0.06,
		su + 0.28,
		0.16,
		0.22,
		portalLook
	)
	-- 어두운 내부 리세스 깊이 + 유리 문짝 + 트랜섬(Front1F 0.14 바깥에 선명히 노출)
	Dress.box(
		f,
		"EntryDarkBack",
		u,
		vBase + sv / 2,
		w + 0.015,
		su - 0.04,
		sv - 0.04,
		0.05,
		{ color = rgb(24, 28, 32), material = SMOOTH }
	)
	local doorH = sv * 0.80
	Dress.box(f, "EntryDoorGlass", u, vBase + doorH / 2, w + 0.045, su - 0.14, doorH - 0.06, 0.03, {
		color = rgb(44, 56, 66),
		material = SMOOTH,
		reflect = 0.20,
	})
	Dress.box(f, "EntryTransomBar", u, vBase + doorH, w + 0.065, su, 0.06, 0.06, frLook)
	Dress.box(
		f,
		"EntryKick",
		u,
		vBase + 0.11,
		w + 0.065,
		su - 0.08,
		0.20,
		0.04,
		{ color = STAINLESS, material = METAL }
	)
	if opts and opts.doubleDoor then
		Dress.box(f, "EntryMidStile", u, vBase + doorH / 2, w + 0.07, 0.06, doorH, 0.05, frLook)
		for _, s in { -0.10, 0.10 } do
			Dress.box(
				f,
				"EntryHandle",
				u + s,
				vBase + 1.05,
				w + 0.11,
				0.035,
				0.48,
				0.05,
				{ color = STAINLESS, material = METAL }
			)
		end
	else
		Dress.box(
			f,
			"EntryHandle",
			u + su * 0.28,
			vBase + 1.05,
			w + 0.11,
			0.035,
			0.46,
			0.05,
			{ color = STAINLESS, material = METAL }
		)
		Dress.box(
			f,
			"PushPlate",
			u + su * 0.28,
			vBase + 1.05,
			w + 0.08,
			0.12,
			0.30,
			0.02,
			{ color = STAINLESS, material = METAL }
		)
	end
	-- 진입 계단 + 고무 발판 매트(매트가 항상 최상단 계단 위에 놓이도록 topStepH 반영)
	local steps = if opts and opts.steps ~= nil then opts.steps else 1
	local topStepH = if steps > 0 then math.max(0.14, if vBase > 0.08 then vBase else 0.16) else 0
	for i = 1, steps do
		local sh = math.max(0.14, (if vBase > 0.08 then vBase else 0.16) * (steps - i + 1) / steps)
		local sd = 0.36 * i
		Dress.box(
			f,
			"EntryStep",
			u,
			sh / 2,
			w + sd / 2,
			su + 0.24,
			sh,
			sd,
			{ color = SILL_STONE, family = "granite_panel" },
			true
		)
	end
	if not opts or opts.mat ~= false then
		Dress.box(
			f,
			"EntryMat",
			u,
			math.max(vBase, topStepH) + 0.015,
			w + 0.36,
			su * 0.82,
			0.025,
			0.44,
			{
				color = rgb(40, 42, 46),
				material = FABRIC,
			}
		)
	end
	-- 상부 다운라이트 / 현관등
	if not opts or opts.lamp ~= false then
		local bulb = Dress.box(f, "EntryLamp", u, vBase + sv - 0.04, w + 0.08, 0.18, 0.05, 0.12, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
		Geometry.nightLight(bulb, Enum.NormalId.Bottom, 130, 6, 1.2, WARM_BULB)
	end
	if opts and opts.plateNum then
		local side = opts.plateSide or -1
		addrPlate(f, u + side * (su / 2 + 0.32), vBase + 1.65, opts.plateNum, w + 0.08)
	end
end

-- 1층 출입문 보강(푸시플레이트 + 발판 매트 + 문턱 계단 + 현관등 — 통행 100% 유지)
local function dressShopDoor(f: Dress.Face, doorU: number, wOff: number?, matCol: Color3?)
	local w = wOff or 0.14
	Dress.box(
		f,
		"DoorThreshold",
		doorU,
		0.05,
		w + 0.26,
		1.92,
		0.10,
		0.52,
		{ color = SILL_STONE, family = "granite_panel" },
		false
	)
	Dress.box(
		f,
		"DoorMat",
		doorU,
		0.11,
		w + 0.44,
		1.45,
		0.022,
		0.56,
		{ color = matCol or rgb(42, 44, 48), material = FABRIC }
	)
	local lamp = Dress.box(f, "DoorCanopyLight", doorU, 2.52, w + 0.16, 0.26, 0.04, 0.12, {
		color = WARM_BULB,
		material = Enum.Material.Neon,
	})
	Geometry.nightLight(lamp, Enum.NormalId.Bottom, 130, 6, 1.1, WARM_BULB)
end

-- 매입형 롤러 셔터(상부 셔터박스 + 좌우 가이드 레일 + 골판 셔터 + 선택적 줄무늬)
local function rollerShutter(
	f: Dress.Face,
	u: number,
	v0: number,
	su: number,
	sv: number,
	opts: {
		w: number?,
		baseColor: Color3?,
		stripes: { Color3 }?,
	}?
)
	local w = if opts and opts.w then opts.w else 0.14
	local col = if opts and opts.baseColor then opts.baseColor else rgb(224, 224, 220)
	local trk: Dress.Look = { color = CHARCOAL, material = METAL }
	-- 상부 셔터 수납 박스 + 좌우 가이드 레일
	Dress.box(f, "ShutterHood", u, v0 + sv + 0.14, w + 0.08, su + 0.18, 0.28, 0.22, trk)
	Dress.box(f, "ShutterTrackL", u - su / 2 - 0.04, v0 + sv / 2, w + 0.04, 0.08, sv, 0.10, trk)
	Dress.box(f, "ShutterTrackR", u + su / 2 + 0.04, v0 + sv / 2, w + 0.04, 0.08, sv, 0.10, trk)
	Dress.box(
		f,
		"ShutterLeaf",
		u,
		v0 + sv / 2,
		w + 0.01,
		su,
		sv,
		0.05,
		{ color = col, material = METAL }
	)
	-- 하부 손잡이 앵글 바
	Dress.box(f, "ShutterBotBar", u, v0 + 0.08, w + 0.045, su - 0.04, 0.08, 0.05, trk)
	-- 미세 가로 골 + 얇은 유색 줄무늬(136·133-13 실측)
	if opts and opts.stripes and #opts.stripes > 0 then
		local n = #opts.stripes
		for i, scol in opts.stripes do
			local sy = v0 + 0.30 + (sv - 0.52) * (i - 1) / math.max(1, n - 1)
			Dress.box(
				f,
				"ShutterStripe",
				u,
				sy,
				w + 0.04,
				su - 0.06,
				0.026,
				0.014,
				{ color = scol, material = METAL }
			)
		end
	end
end

-- 실외기 + L자 브래킷 + 보온 호스 + PVC 배관
local function acUnit(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	pipeLen: number?,
	pipeDir: number?
)
	local acD = 0.34
	Dress.box(
		f,
		"ACOutdoorUnit",
		u,
		v,
		w + acD / 2 + 0.03,
		0.84,
		0.56,
		acD,
		{ color = rgb(216, 214, 208), material = METAL },
		true
	)
	local fan = Dress.box(
		f,
		"ACFanGrille",
		u - 0.14,
		v,
		w + acD + 0.038,
		0.04,
		0.40,
		0.40,
		{ color = rgb(44, 48, 52), material = METAL }
	)
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame = f.cf
		* CFrame.new(V(u - 0.14, v, w + acD + 0.038) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	local brk: Dress.Look = { color = STEEL, material = METAL }
	for _, s in { -0.28, 0.28 } do
		Dress.box(f, "ACBracketH", u + s, v - 0.30, w + acD * 0.52, 0.045, 0.045, acD + 0.06, brk)
		Dress.box(f, "ACBracketV", u + s, v - 0.46, w + 0.025, 0.045, 0.34, 0.045, brk)
	end
	local pDir = pipeDir or 1
	local pLen = pipeLen or 1.2
	Dress.box(
		f,
		"ACHose",
		u + pDir * 0.46,
		v - 0.12,
		w + 0.12,
		0.14,
		0.07,
		0.16,
		{ color = rgb(194, 192, 186), material = SMOOTH }
	)
	Dress.box(
		f,
		"ACPipeCover",
		u + pDir * 0.52,
		v - 0.12 - pLen / 2,
		w + 0.04,
		0.08,
		pLen,
		0.07,
		{ color = rgb(208, 206, 200), material = SMOOTH }
	)
end

-- 외벽 설비(전기계량기 + 가스계량기 + 황색 가스입상관 + 케이블함 + 스텐 환기후드)
local function utilityCluster(f: Dress.Face, u: number, vGasTop: number, w: number?)
	local ww = w or 0.03
	Dress.box(
		f,
		"ElectricMeter",
		u,
		1.48,
		ww + 0.06,
		0.28,
		0.38,
		0.12,
		{ color = rgb(186, 190, 194), material = METAL }
	)
	Dress.box(
		f,
		"CableBox",
		u + 0.38,
		1.34,
		ww + 0.05,
		0.22,
		0.28,
		0.10,
		{ color = rgb(164, 168, 172), material = METAL }
	)
	Dress.box(
		f,
		"GasMeter",
		u - 0.36,
		1.42,
		ww + 0.07,
		0.22,
		0.26,
		0.14,
		{ color = rgb(174, 178, 182), material = METAL }
	)
	Dress.box(
		f,
		"GasPipe",
		u - 0.36,
		vGasTop / 2,
		ww + 0.035,
		0.048,
		vGasTop,
		0.048,
		{ color = YELLOW_GAS, material = METAL }
	)
	Dress.box(
		f,
		"VentCap",
		u + 0.38,
		2.38,
		ww + 0.07,
		0.18,
		0.18,
		0.12,
		{ color = STAINLESS, material = METAL }
	)
end

-- 수직 우수 선홈통(상단 깔때기 + 수직관 + 하단 엘보 + 클램프 3개)
local function downspout(f: Dress.Face, u: number, v0: number, v1: number, w: number, color: Color3)
	local look: Dress.Look = { color = color, material = METAL }
	local h = math.max(0.6, v1 - v0)
	local pipe = Dress.box(f, "Downspout", u, v0 + h / 2, w + 0.055, h, 0.085, 0.085, look)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame = f.cf
		* CFrame.new(V(u, v0 + h / 2, w + 0.055) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "DownspoutHopper", u, v1 - 0.08, w + 0.065, 0.16, 0.15, 0.13, look)
	Dress.box(f, "DownspoutShoe", u, v0 + 0.10, w + 0.11, 0.09, 0.09, 0.16, look)
	for _, frac in { 0.22, 0.52, 0.80 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, w + 0.045, 0.13, 0.035, 0.10, look)
	end
end

-- 외벽 CCTV 카메라
local function cctvCam(f: Dress.Face, u: number, v: number, w: number)
	Dress.box(
		f,
		"CCTVBracket",
		u,
		v,
		w + 0.08,
		0.045,
		0.045,
		0.16,
		{ color = OFF_WHITE, material = METAL }
	)
	local body = Dress.box(
		f,
		"CCTVBody",
		u,
		v - 0.03,
		w + 0.20,
		0.09,
		0.09,
		0.20,
		{ color = WHITE, material = METAL }
	)
	body.CFrame = f.cf
		* CFrame.new(V(u, v - 0.03, w + 0.20) * SPM)
		* CFrame.Angles(math.rad(-20), 0, 0)
end

-- 옥상 계단탑 옥탑방 + 스텐 물탱크 + 배기 벤트(EXPERT_FACADE.md 평지붕 옥상 디테일)
local function roofGear(b: Dress.Building, topY: number, wallLook: Dress.Look, stairU: number?)
	local F = b.front
	local su = stairU or (b.W * 0.28)
	local pW = math.min(3.0, b.W * 0.28)
	local pD = math.min(3.6, b.D * 0.34)
	-- 옥탑 계단실 + 출입문 + 두겁
	Dress.mass(
		F,
		"RoofStairHead",
		su - pW / 2,
		su + pW / 2,
		topY,
		topY + 2.35,
		1.4,
		1.4 + pD,
		wallLook
	)
	Dress.box(
		F,
		"RoofStairCap",
		su,
		topY + 2.42,
		-(1.4 + pD / 2),
		pW + 0.16,
		0.14,
		pD + 0.16,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.box(
		F,
		"RoofStairDoor",
		su,
		topY + 1.05,
		-1.36,
		0.90,
		1.96,
		0.07,
		{ color = STEEL, material = METAL }
	)
	-- 스텐 물탱크(반대편)
	local tu = if su >= 0 then -b.W * 0.25 else b.W * 0.25
	local td = math.min(b.D - 1.6, 4.6)
	Dress.box(
		F,
		"WaterTankStand",
		tu,
		topY + 0.22,
		-td,
		1.12,
		0.44,
		1.12,
		{ color = STEEL, material = METAL }
	)
	local tank = Dress.box(
		F,
		"WaterTank",
		tu,
		topY + 1.06,
		-td,
		1.28,
		1.08,
		1.08,
		{ color = STAINLESS, material = METAL, reflect = 0.24 }
	)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame = F.cf
		* CFrame.new(V(tu, topY + 1.06, -td) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(
		F,
		"RoofVentCowl",
		tu + 1.15,
		topY + 0.45,
		-td + 0.8,
		0.26,
		0.88,
		0.26,
		{ color = STAINLESS, material = METAL }
	)
end

-- 측면/후면 벽체 실측 디테일 채우기(빈 옆면 0건)
local function dressSideWalls(
	b: Dress.Building,
	topY: number,
	floors: number,
	frameCol: Color3,
	skipFace: Dress.Face?,
	skipFace2: Dress.Face?,
	skipFace3: Dress.Face?
)
	for _, side in { b.left, b.right, b.back } do
		if side == skipFace or side == skipFace2 or side == skipFace3 then
			continue
		end
		local sw = side.width
		local uSlots: { number } = if sw >= 10 then { -sw * 0.26, sw * 0.26 } else { 0 }
		for fl = 2, floors do
			local vy = if fl == 2 then 5.15 elseif fl == 3 then 8.35 else 11.45
			if vy + 0.9 < topY then
				for _, su in uSlots do
					detailWin(side, su, vy, math.min(1.65, sw * 0.24), 1.25, {
						frame = frameCol,
						glass = rgb(54, 74, 86),
						cols = 2,
						innerSash = true,
					})
				end
			end
		end
		downspout(side, sw / 2 - 0.24, 0.08, topY - 0.1, 0.03, CHARCOAL)
		if side == b.back then
			utilityCluster(side, -sw * 0.22, math.min(topY - 0.4, 4.2), 0.03)
			acUnit(side, sw * 0.22, 1.1, 0.03, 1.0, 1)
		elseif sw >= 8 then
			Dress.box(
				side,
				"SideVentCap",
				0,
				2.65,
				0.07,
				0.20,
				0.20,
				0.12,
				{ color = STAINLESS, material = METAL }
			)
		end
	end
end

-- 화분 + 실사 PBR 잎 관목(MeshTemplates.placeShrub, 유효 ShrubKind 전용 — 구형 관목 0건)
local function pottedPlant(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	potW: number,
	potH: number,
	shrubSize: Vector3,
	potColor: Color3,
	leafColor: Color3,
	kind: MeshTemplates.ShrubKind?
)
	Dress.box(
		f,
		"PlantPot",
		u,
		vBase + potH / 2,
		w,
		potW,
		potH,
		potW,
		{ color = potColor, material = CONCRETE }
	)
	Dress.box(
		f,
		"PotRim",
		u,
		vBase + potH - 0.025,
		w,
		potW + 0.04,
		0.05,
		potW + 0.04,
		{ color = potColor:Lerp(WHITE, 0.12), material = CONCRETE }
	)
	local posM, yaw = worldPosM(f, u, vBase + potH - 0.02, w)
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = shrubSize,
		yawRad = yaw,
		kind = kind or "pot_plant",
		color = leafColor,
		role = "LandmarkShrub",
		name = "ShopPottedPlant",
		canCollide = false,
		castShadow = true,
	})
end

-- 상가 앞마당(콘크리트/벽돌/잔디블록/어두운블록 포장 + 줄무늬 + 주차선 + 화강석 경계석 + 회색 보도블록 띠)
local function forecourt(
	f: Dress.Face,
	u0: number,
	u1: number,
	depth: number,
	opts: {
		kind: "concrete" | "brick" | "grassblock" | "turf" | "dark_paver",
		topY: number?,
		stallPitch: number?,
		kerb: boolean?,
		greyPaverEdge: boolean?,
		stripeColor: Color3?,
		stripePitch: number?,
		grassJoints: boolean?,
	}
)
	local topY = opts.topY or 0.16
	local w = u1 - u0
	local um = (u0 + u1) / 2
	local pDepth = if opts.greyPaverEdge then math.max(0.6, depth - 0.52) else depth
	local padLook: Dress.Look
	if opts.kind == "brick" then
		padLook = { color = rgb(162, 114, 94), family = "brick_beige" }
	elseif opts.kind == "grassblock" then
		padLook = { color = rgb(118, 138, 102), material = CONCRETE }
	elseif opts.kind == "turf" then
		padLook = { color = rgb(58, 112, 54), material = FABRIC }
	elseif opts.kind == "dark_paver" then
		padLook = { color = rgb(66, 68, 72), material = Enum.Material.Pavement }
	else
		padLook = { color = rgb(162, 160, 156), material = CONCRETE }
	end
	local pad = Dress.box(
		f,
		"ForecourtPad",
		um,
		topY / 2,
		pDepth / 2 + 0.02,
		w,
		topY,
		pDepth,
		padLook,
		true
	)
	pad.CastShadow = false
	if opts.stripeColor then
		local sp = opts.stripePitch or 1.35
		local sx = u0 + sp * 0.5
		local sPieces: { BasePart } = {}
		local sLook: Dress.Look = { color = opts.stripeColor, material = CONCRETE }
		while sx <= u1 - 0.25 do
			table.insert(
				sPieces,
				Dress.box(
					f,
					"BrickStripe",
					sx,
					topY + 0.008,
					pDepth / 2 + 0.02,
					0.24,
					0.012,
					pDepth - 0.12,
					sLook
				)
			)
			sx += sp
		end
		if #sPieces >= 2 then
			local sm = Dress.weld(sPieces, "ForecourtStripes", sLook)
			sm.CanCollide = false
			sm.CastShadow = false
			sm.Parent = f.parent
		end
	end
	if opts.grassJoints then
		local gx = u0 + 0.9
		while gx <= u1 - 0.9 do
			local posM, yaw = worldPosM(f, gx, topY, pDepth * 0.42)
			MeshTemplates.placeShrub(f.parent, {
				positionM = posM,
				sizeM = V(0.32, 0.10, 0.24),
				yawRad = yaw,
				kind = "fern",
				color = rgb(78, 122, 54),
				role = "LandmarkShrub",
				name = "PaverGrassJoint",
				canCollide = false,
				castShadow = false,
			})
			gx += 1.85
		end
	end
	if opts.greyPaverEdge then
		local pv = Dress.box(
			f,
			"ForecourtPavers",
			um,
			(topY + 0.01) / 2,
			pDepth + 0.25,
			w,
			topY + 0.01,
			0.44,
			{ color = rgb(138, 140, 142), material = Enum.Material.Pavement },
			true
		)
		pv.CastShadow = false
	end
	if opts.kerb then
		Dress.box(
			f,
			"ForecourtKerb",
			um,
			(topY + 0.03) / 2,
			depth + 0.04,
			w + 0.04,
			topY + 0.03,
			0.14,
			{ color = rgb(172, 170, 166), family = "granite_panel" },
			true
		)
	end
	if opts.stallPitch and opts.stallPitch > 1.0 then
		local x = u0 + opts.stallPitch
		while x <= u1 - 0.6 do
			local ln = Dress.box(
				f,
				"ParkingLine",
				x,
				topY + 0.01,
				pDepth / 2 + 0.02,
				0.10,
				0.014,
				pDepth - 0.16,
				{ color = WHITE, material = CONCRETE }
			)
			ln.CastShadow = false
			x += opts.stallPitch
		end
	end
end

-- 용접 외벽 줄눈(dryvit/painted_concrete/wood_slat/metal_panel 전용 — granite_panel 금지!)
local function weldedWallSeams(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	step: number,
	w: number,
	look: Dress.Look,
	vertical: boolean?
)
	local pieces: { BasePart } = {}
	if vertical then
		local x = u0 + step
		while x < u1 - 0.1 do
			table.insert(
				pieces,
				Dress.box(f, "Seam", x, (v0 + v1) / 2, w, 0.024, v1 - v0, 0.02, look)
			)
			x += step
		end
	else
		local y = v0 + step
		while y < v1 - 0.1 do
			table.insert(
				pieces,
				Dress.box(f, "Seam", (u0 + u1) / 2, y, w, u1 - u0, 0.022, 0.02, look)
			)
			y += step
		end
	end
	if #pieces >= 2 then
		local m = Dress.weld(pieces, name, look)
		m.CanCollide = false
		m.CastShadow = false
		m.Parent = f.parent
	elseif #pieces == 1 then
		pieces[1].Name = name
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
	wOff: number?,
	paneTransp: number?
)
	if u1 - u0 < 0.2 then
		return
	end
	local wz = wOff or 0.12
	local mid, w, h = (u0 + u1) / 2, u1 - u0, v1 - v0
	local vm = (v0 + v1) / 2
	if solid then
		Dress.box(f, "ShopGlass", mid, vm, wz, w, h, 0.03, { color = tint, reflect = 0.16 })
	else
		Dress.pane(f, mid, vm, w, h, tint, paneTransp or 0.44)
	end
	local fl: Dress.Look = { color = frame, material = METAL }
	for i = 0, cols do
		Dress.box(f, "ShopMullion", u0 + w * i / cols, vm, wz + 0.03, 0.055, h, 0.06, fl)
	end
	Dress.box(f, "ShopMullion", mid, v1 - 0.03, wz + 0.03, w, 0.055, 0.06, fl)
	Dress.box(f, "ShopMullion", mid, v0 + 0.03, wz + 0.03, w, 0.055, 0.06, fl)
end

-- 용접 철제 발코니·옥상·창문 난간(1파트)
local function julietRail(
	f: Dress.Face,
	u: number,
	v0: number,
	width: number,
	h: number,
	color: Color3?,
	wOff: number?,
	railName: string?,
	horizontalBars: boolean?
)
	local iron: Dress.Look = { color = color or rgb(38, 40, 44), material = METAL }
	local z = wOff or 0.15
	local pieces: { BasePart } = {}
	local function add(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailPiece", pu, pv, z, su, sv, 0.038, iron))
	end
	if horizontalBars then
		for k = 0, 3 do
			add(u, v0 + h * k / 3, width, 0.036)
		end
		for _, s in { -0.5, 0, 0.5 } do
			add(u + width * s, v0 + h / 2, 0.035, h)
		end
	else
		add(u, v0 + 0.03, width, 0.04)
		add(u, v0 + h - 0.03, width, 0.045)
		local posts = math.max(4, math.floor(width / 0.28))
		for i = 0, posts do
			add(u - width / 2 + width * i / posts, v0 + h / 2, 0.025, h)
		end
	end
	local rail = Dress.weld(pieces, railName or "WindowGuardRail", iron)
	rail.CanCollide = false
	rail.Parent = f.parent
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
	tint: Color3,
	paneTransp: number?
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
			glazing(F, lo, door - 0.95, v0, v1, c, frame, tint, false, nil, paneTransp)
		end
		if hi - (door + 0.95) > 0.35 then
			local c = math.max(1, math.round((hi - (door + 0.95)) / 1.5))
			glazing(F, door + 0.95, hi, v0, v1, c, frame, tint, false, nil, paneTransp)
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
					0.16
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
					0.16
				)
			end
		end
	else
		local c = math.max(2, math.round((g1 - g0) / 1.6))
		glazing(F, g0, g1, v0, v1, c, frame, tint, true, 0.14)
	end
end

-- =============================================================================
-- 1. 강남1길 127: 3층 회색 화강석 상가(좌 정하 숯불막창 + 중 CAFE IN 워시팡팡 24시 + 우 로비·계단탑)
-- 근거: PAIRS/Gangnam1East__강남1길_127.jpg (Uviyhq7WUg8l-mfTOqXGdA:352°)
-- =============================================================================
Gangnam1East["강남1길 127"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(164, 162, 160), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
	local brickPier: Dress.Look = { color = rgb(114, 74, 58), family = "brick_red" }
	local woodTrim: Dress.Look = { color = rgb(98, 68, 52), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, 1.8, 3.4, darkBase)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local split = -0.95
	local towerU0 = h - 2.65

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(124, 126, 130))
	roofGear(b, TOP, stone, (towerU0 + h) / 2)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		towerU0 - 0.30,
		0.32,
		2.46,
		darkBase,
		rgb(76, 54, 40),
		rgb(48, 56, 62)
	)
	dressShopDoor(F, door, 0.14)

	-- 1층 점포 사이 갈색 벽돌 기둥(AUDIT 127 실측) & 낮은 목재 데크 받침
	for _, pu in { -h + 0.22, split - 0.08, split + 0.26, towerU0 - 0.22 } do
		Dress.box(F, "BrickShopPier", pu, 1.48, 0.21, 0.32, 2.96, 0.16, brickPier)
	end
	Dress.box(
		F,
		"WoodDeckBaseL",
		(-h + 0.3 + split - 0.15) / 2,
		0.16,
		0.24,
		(split - 0.15) - (-h + 0.3),
		0.30,
		0.30,
		woodTrim
	)
	Dress.box(
		F,
		"WoodDeckBaseR",
		(split + 0.3 + door - 1.0) / 2,
		0.16,
		0.24,
		math.max(0.4, (door - 1.0) - (split + 0.3)),
		0.30,
		0.30,
		woodTrim
	)

	-- 좌(-u) 정하 숯불 막창 간판(크림 판 + 갈색 프레임) + 좌측 흰색 세로 돌출 간판 + 원형 '막창' 돌출 간판 + 하부 고기 사진 색블록 + 덩굴 식물
	local mid1, w1 = (-h + 0.25 + split - 0.15) / 2, (split - 0.15) - (-h + 0.25)
	fitSignCanvas(
		framedSign(F, mid1, 2.96, 0.22, w1 - 0.16, 0.78, rgb(84, 58, 44), rgb(246, 244, 236), {
			{ text = "정하 숯불 막창", color = INK, sy = 0.72, thick = 0.03 },
		}, { lamps = 2 }),
		120
	)
	fitSignCanvas(
		Dress.blade(F, -h + 0.08, 3.05, 0.56, 0.56, WHITE, {
			{ text = "막창", color = INK, sy = 0.64 },
		}),
		104
	)
	fitSignCanvas(
		Dress.blade(F, -h + 0.08, 1.72, 0.42, 1.42, WHITE, {
			{ text = "정하\n숯불\n막창", color = rgb(44, 38, 36), sy = 0.84, thick = 0.02 },
		}),
		136
	)
	-- 하부 유리창 고기·막창 음식 사진 색블록(로고·전화 0건!)
	local meatCols = {
		rgb(178, 56, 48),
		rgb(218, 134, 88),
		rgb(196, 74, 58),
		rgb(228, 186, 126),
	}
	for i, mc in meatCols do
		local mu = -h + 0.82 + (i - 1) * 1.15
		if mu + 0.46 < split - 0.22 then
			Dress.box(
				F,
				"MeatPhotoFrame",
				mu,
				0.74,
				0.19,
				0.96,
				0.64,
				0.02,
				{ color = rgb(44, 34, 30), material = METAL }
			)
			Dress.box(
				F,
				"MeatPhotoBlock",
				mu,
				0.74,
				0.205,
				0.88,
				0.56,
				0.014,
				{ color = mc, material = SMOOTH }
			)
			Dress.box(
				F,
				"MeatPhotoAccent",
				mu + 0.10,
				0.72,
				0.214,
				0.34,
				0.24,
				0.01,
				{ color = rgb(246, 232, 206), material = SMOOTH }
			)
		end
	end
	fitSignCanvas(
		Dress.sign(F, mid1 - 0.35, 1.62, 0.21, 2.05, 0.54, rgb(32, 24, 22), {
			{ text = "막창 · 왕갈비 · 삼겹살", color = rgb(244, 212, 92), sy = 0.68 },
		}, { lit = false }),
		100
	)
	-- 좌측 기둥을 타고 오르는 덩굴 식물(MeshTemplates.placeShrub fern/pot_plant)
	for idx, vy in { 0.32, 1.12, 1.92 } do
		local vPos, vYaw = worldPosM(F, -h + 0.24, vy, 0.32)
		MeshTemplates.placeShrub(F.parent, {
			positionM = vPos,
			sizeM = V(0.42, 0.72, 0.32),
			yawRad = vYaw,
			kind = if idx == 2 then "fern" else "hedge",
			color = if idx == 2 then rgb(66, 118, 48) else rgb(54, 102, 44),
			role = "LandmarkShrub",
			name = "ClimbingVine127",
			canCollide = false,
			castShadow = true,
		})
	end

	-- 중(+u) CAFE IN 워시팡팡 24시 + 좌측 '무인카페' + '셀프 빨래방' 창문 글씨
	local mid2, w2 = (split + 0.25 + towerU0 - 0.25) / 2, (towerU0 - 0.25) - (split + 0.25)
	fitSignCanvas(
		framedSign(F, mid2, 2.96, 0.22, w2 - 0.16, 0.78, rgb(88, 62, 46), rgb(246, 244, 238), {
			{
				text = "CAFE IN",
				color = rgb(78, 56, 44),
				x = 0.26,
				sx = 0.42,
				sy = 0.68,
				thick = 0.025,
			},
			{
				text = "워시팡팡",
				color = rgb(44, 134, 198),
				x = 0.65,
				sx = 0.36,
				sy = 0.68,
				thick = 0.025,
			},
			{ text = "24시", color = rgb(32, 74, 148), x = 0.90, sx = 0.16, sy = 0.56 },
		}, { lamps = 2 }),
		120
	)
	fitSignCanvas(
		Dress.sign(F, split + 0.28, 1.52, 0.30, 0.34, 0.96, WHITE, {
			{ text = "무\n인\n카\n페", color = rgb(88, 54, 42), sy = 0.86 },
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, split + 1.15, 1.48, 0.20, 0.76, 1.12, rgb(34, 58, 92), {
			{ text = "셀프\n빨래방", color = WHITE, sy = 0.68 },
		}, { lit = false }),
		112
	)
	fitSignCanvas(
		Dress.sign(F, door + 1.55, 1.72, 0.20, 0.96, 0.52, nil, {
			{ text = "Always\nLaundry\nPlace", color = WHITE, sy = 0.78 },
		}, { lit = false }),
		112
	)

	-- 우측 건물 계단실 매입 로비 + 파란 127 번호판 + 화분 열(placeShrub)
	recessedEntry(F, towerU0 + 0.85, 0.12, 1.38, 2.38, {
		frame = CHARCOAL,
		portalLook = darkBase,
		w = 0.14,
		steps = 1,
		plateNum = "127",
		plateSide = 1,
	})
	pottedPlant(
		F,
		towerU0 + 1.85,
		0,
		0.44,
		0.38,
		0.38,
		V(0.56, 0.62, 0.56),
		CHARCOAL,
		rgb(64, 108, 48),
		"boxwood"
	)
	pottedPlant(
		F,
		split + 1.85,
		0.30,
		0.32,
		0.24,
		0.20,
		V(0.36, 0.38, 0.36),
		rgb(118, 78, 58),
		rgb(72, 118, 54),
		"pot_plant"
	)
	pottedPlant(
		F,
		split + 2.35,
		0.30,
		0.32,
		0.24,
		0.20,
		V(0.36, 0.36, 0.36),
		CHARCOAL,
		rgb(62, 104, 48),
		"pot_plant"
	)

	-- 2층 작은 다중 새시(AUDIT 127: 2F sashes small!) + 3층 미닫이창 + 우측 청유리 계단탑
	for _, u in { -4.2, 0.95 } do
		detailWin(
			F,
			u,
			5.02,
			4.35,
			1.24,
			{ frame = CHARCOAL, glass = rgb(52, 72, 82), cols = 4, rows = 2, innerSash = true }
		)
		detailWin(
			F,
			u,
			8.35,
			3.30,
			1.56,
			{ frame = WHITE, glass = rgb(62, 84, 96), cols = 3, innerSash = true }
		)
	end
	julietRail(F, 0.95, 7.46, 3.45, 0.94, rgb(214, 218, 222), 0.16, "WindowGuardRail")
	detailWin(F, (towerU0 + h) / 2, 6.75, 2.05, 6.35, {
		frame = CHARCOAL,
		glass = rgb(70, 104, 118),
		cols = 2,
		rows = 4,
		stain = false,
	})
	downspout(F, h - 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, b.back)
end

-- =============================================================================
-- 2. 강남1길 128: 3층 갈색 혼합 벽돌 모서리 상가(좌 이박사수학 + 중 해치 초밥&이자카야 + 우 3벽돌기둥 개방 필로티 통로 + 맨홀 4개)
-- 근거: PAIRS/Gangnam1East__강남1길_128.jpg + Uviyhq7WUg:180 + ZvkRi4TJla:172°
-- =============================================================================
Gangnam1East["강남1길 128"] = function(model: Model)
	local brick: Dress.Look = { color = rgb(148, 114, 96), family = "brick_beige" }
	local brickDark: Dress.Look = { color = rgb(116, 86, 70), family = "brick_red" }
	local woodDark: Dress.Look = { color = rgb(72, 50, 36), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, brick)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local passU0 = 1.05

	-- 우측(passU0..h) 실제 개방 필로티 주차 통로 확보(검정 가림막 제거!)
	if not hasShop then
		local g1 = b.folder:FindFirstChild("Ground1F")
		if g1 then
			g1:Destroy()
		end
		Dress.mass(F, "Ground1FShop", -h, passU0, 0, 3.4, 0, b.D, brick)
	else
		for _, child in b.folder:GetChildren() do
			if child.Name == "FrontCollider" and child:IsA("BasePart") then
				local rel = F.cf:PointToObjectSpace(child.Position) / SPM
				if rel.X > passU0 - 0.5 then
					child:Destroy()
				end
			end
		end
		addFrontColliders(F, r0, math.min(r1, passU0), door, 2.52, brick)
	end

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	Dress.parapet(b, TOP, 0.52, brick, rgb(106, 84, 72))
	roofGear(b, TOP, brick, -3.5)
	if hasShop then
		-- ShopFloor 가 있는 경우 Front1F 우측 통로 개구부 확보
		local lo = math.max(-3.65, r0 + 0.15)
		local hi = math.min(0.75, r1 - 0.15)
		local holes: { Dress.Hole } = {}
		if door - 0.95 - lo > 0.35 then
			table.insert(holes, { u0 = lo, u1 = door - 0.95, v0 = 0.14, v1 = 2.46 })
		end
		table.insert(holes, { u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 })
		if hi - (door + 0.95) > 0.35 then
			table.insert(holes, { u0 = door + 0.95, u1 = hi, v0 = 0.14, v1 = 2.46 })
		end
		table.insert(holes, { u0 = passU0 + 0.32, u1 = h - 0.68, v0 = 0.02, v1 = 3.16 })
		Dress.wall(F, "Front1F", -h, h, 0, 3.4, 0.14, brick, holes)
		if door - 0.95 - lo > 0.35 then
			glazing(F, lo, door - 0.95, 0.14, 2.46, 2, rgb(52, 40, 32), rgb(52, 48, 44), false)
		end
		if hi - (door + 0.95) > 0.35 then
			glazing(F, door + 0.95, hi, 0.14, 2.46, 2, rgb(52, 40, 32), rgb(52, 48, 44), false)
		end
	else
		glazing(F, -3.65, 0.75, 0.14, 2.46, 3, rgb(52, 40, 32), rgb(52, 48, 44), true, 0.14)
	end
	dressShopDoor(F, door, 0.14)

	-- 좌(-u) 이박사수학 목재 매입 현관 + 녹색/분홍 2단 대형 현판(전화번호 제외!)
	recessedEntry(F, -4.75, 0.12, 1.75, 2.36, {
		frame = rgb(58, 40, 28),
		portalLook = woodDark,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
	})
	fitSignCanvas(
		Dress.sign(F, -4.75, 2.74, 0.24, 1.85, 0.42, rgb(42, 34, 30), {
			{ text = "이박사수학", color = OFF_WHITE, sy = 0.70 },
		}, { lit = false }),
		116
	)
	Dress.box(
		F,
		"MathSignBorder",
		-4.75,
		5.35,
		0.18,
		2.36,
		3.32,
		0.10,
		{ color = rgb(230, 228, 224), material = METAL }
	)
	fitSignCanvas(
		Dress.sign(F, -4.75, 6.46, 0.25, 2.24, 0.92, rgb(104, 152, 118), {
			{ text = "이박사수학", color = WHITE, sy = 0.66, thick = 0.03 },
		}, { lit = true }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, -4.75, 4.86, 0.25, 2.24, 2.24, rgb(196, 134, 150), {
			{
				text = "초·중·고 수학\n개인·소그룹과외",
				color = WHITE,
				y = 0.26,
				sy = 0.34,
				thick = 0.02,
			},
			{
				text = "1:1 수준별 맞춤지도\n선행학습 · 내신관리",
				color = rgb(248, 242, 244),
				y = 0.72,
				sy = 0.36,
			},
		}, { lit = false }),
		116
	)

	-- 중 해치 초밥&이자카야(목재 기둥 서라운드 + 흑갈색 간판 + 돌출 사각 조명 '해치' 간판)
	for _, wu in { -3.72, 0.82 } do
		Dress.box(F, "WoodPier", wu, 1.48, 0.18, 0.22, 2.96, 0.14, woodDark)
	end
	fitSignCanvas(
		framedSign(F, -1.45, 2.96, 0.20, 4.25, 0.56, rgb(64, 46, 34), rgb(30, 26, 24), {
			{
				text = "해치 초밥&이자카야",
				color = rgb(242, 228, 198),
				sy = 0.66,
				thick = 0.025,
			},
		}, { lamps = 2 }),
		108,
		{ noRichText = true }
	)
	fitSignCanvas(
		Dress.blade(F, 1.06, 2.26, 0.52, 0.60, WHITE, {
			{ text = "해치", color = INK, sy = 0.58 },
		}),
		104
	)

	-- 우(+u) 실제 개방형 필로티 주차 통로(3개 벽돌 기둥 + 깊은 개방 주차 바닥/천장 + 내부 벽체·실외기 + 4개 원형 주철 맨홀 뚜껑!)
	local passW = h - passU0
	local passMid = (passU0 + h) * 0.5
	local parkFloor = Dress.box(
		F,
		"PassParkFloor",
		passMid,
		0.04,
		-3.8,
		passW,
		0.08,
		8.8,
		{ color = rgb(138, 136, 134), material = CONCRETE },
		true
	)
	parkFloor.CastShadow = false
	Dress.box(
		F,
		"PassCeiling",
		passMid,
		3.28,
		-4.2,
		passW,
		0.24,
		8.6,
		{ color = rgb(88, 86, 84), material = CONCRETE }
	)
	Dress.box(F, "PassWallL", passU0 + 0.08, 1.70, -4.2, 0.18, 3.40, 8.4, brickDark, true)
	Dress.box(
		F,
		"PassRearWall",
		passMid,
		1.70,
		-8.4,
		passW,
		3.40,
		0.20,
		{ color = rgb(94, 92, 90), material = CONCRETE },
		true
	)
	-- 전면 3개 벽돌 필로티 기둥(좌·중·우 — AUDIT 128 실측!) + 내부 후면 기둥
	for _, pierU in { passU0 + 0.26, 3.42, h - 0.34 } do
		Dress.box(F, "PilotiBrickPier", pierU, 1.70, -0.22, 0.52, 3.40, 0.56, brick, true)
	end
	Dress.box(F, "PilotiBrickPierRear", h - 0.34, 1.70, -4.8, 0.52, 3.40, 0.56, brick, true)
	-- 필로티 천장 형광등 + 내부 실외기 + 우수관
	local pLamp = Dress.box(F, "PilotiLight", passMid, 3.14, -2.6, 0.90, 0.05, 0.16, {
		color = WARM_BULB,
		material = Enum.Material.Neon,
	})
	Geometry.nightLight(pLamp, Enum.NormalId.Bottom, 130, 8, 1.1, WARM_BULB)
	acUnit(F, 2.35, 1.05, -3.2, 0.8, 1)
	downspout(F, h - 0.68, 0.08, TOP, 0.08, rgb(76, 58, 48))
	addrPlate(F, h - 0.34, 2.02, "128", 0.12)
	-- 필로티 앞바닥 원형 주철 맨홀 뚜껑 4개(AUDIT 128: four manhole lids, X=높이 수직 실린더!)
	for _, mu in { 1.72, 2.58, 3.44, 4.30 } do
		local lid = Dress.box(
			F,
			"ManholeLid",
			mu,
			0.025,
			0.74,
			0.035,
			0.56,
			0.56,
			{ color = rgb(62, 64, 68), material = METAL }
		)
		lid.Shape = Enum.PartType.Cylinder
		lid.CFrame = F.cf * CFrame.new(V(mu, 0.025, 0.74) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		lid.CastShadow = false
	end

	-- 2·3층 갈색 이중 새시 창호 + 화강석 창대 + 우측 작은 화장실 창
	for _, u in { -1.55, 1.48 } do
		detailWin(
			F,
			u,
			5.20,
			1.72,
			1.42,
			{ frame = rgb(58, 50, 46), glass = rgb(52, 62, 68), cols = 2, innerSash = true }
		)
		detailWin(
			F,
			u,
			8.40,
			1.72,
			1.42,
			{ frame = rgb(58, 50, 46), glass = rgb(52, 62, 68), cols = 2, innerSash = true }
		)
	end
	detailWin(
		F,
		4.35,
		5.18,
		0.92,
		0.86,
		{ frame = rgb(58, 50, 46), glass = rgb(48, 56, 62), cols = 1 }
	)
	detailWin(
		F,
		4.35,
		8.38,
		0.92,
		0.86,
		{ frame = rgb(58, 50, 46), glass = rgb(48, 56, 62), cols = 1 }
	)
	dressSideWalls(b, TOP, 3, rgb(58, 50, 46), b.back)
end

-- =============================================================================
-- 3. 강남1길 130: 단층 회색 미장 상가 '황해 수육'(큰 붓글씨 + 스캘럽 검정 어닝 2기 + 좌측 3분할 창 + 인조잔디)
-- 근거: PAIRS/Gangnam1East__강남1길_130.jpg + Uviyhq7WUg:180° (VyaSJm6tg7:172°)
-- =============================================================================
Gangnam1East["강남1길 130"] = function(model: Model)
	local stucco: Dress.Look = { color = rgb(168, 168, 166), family = "dryvit" }
	local darkTrim: Dress.Look = { color = rgb(48, 44, 42), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.45, stucco)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 4.42

	Dress.parapet(b, 3.45, TOP - 3.45, stucco, rgb(76, 48, 44))
	Dress.box(F, "RoofCopingBar", 0, TOP + 0.06, 0.14, b.W + 0.16, 0.12, 0.24, darkTrim)
	Dress.box(
		F,
		"FasciaMold",
		0,
		2.78,
		0.16,
		b.W + 0.08,
		0.07,
		0.08,
		{ color = rgb(142, 142, 140), family = "dryvit" }
	)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-1.55,
		h - 0.35,
		0.14,
		2.46,
		stucco,
		INK,
		rgb(40, 46, 52)
	)
	dressShopDoor(F, door, 0.14)

	-- 좌(-u) 3분할 수평 창(w=0.15 로 Front1F 바깥에 정확히 노출!)
	detailWin(F, -h + 2.05, 1.66, 2.85, 1.24, {
		frame = INK,
		glass = rgb(40, 48, 54),
		cols = 3,
		w = 0.15,
		innerSash = true,
	})
	-- 분리형 검정 스캘럽 어닝 2기(AUDIT 130: black awnings with scallops!)
	ribbedAwning(F, -0.15, 2.66, 2.95, 0.74, 0.38, rgb(28, 30, 34), {
		valanceText = "황해수육",
		scallop = rgb(28, 30, 34),
		wOff = 0.14,
	})
	ribbedAwning(F, 3.65, 2.66, 4.20, 0.74, 0.38, rgb(28, 30, 34), {
		valanceText = "소꼬리 · 스지 · 아롱사태",
		scallop = rgb(28, 30, 34),
		wOff = 0.14,
	})
	-- 주 간판: 파라펫 전폭 흰 간판판 위 대형 붓글씨 '황 해'(~0.65m) + 검은 사각 '수육'(수육 박스 + 통합 4.6m Dress.sign 으로 224m 코스터 가독!) + 좌·우 2줄 안내문
	Dress.box(
		F,
		"ParapetSignBoard",
		0,
		3.68,
		0.20,
		b.W - 0.24,
		1.18,
		0.12,
		{ color = rgb(242, 240, 236), material = SMOOTH }
	)
	Dress.sign(F, -4.35, 3.62, 0.30, 3.25, 0.72, nil, {
		{
			text = "정성으로 끓인\n전통 한우 수육",
			color = rgb(44, 46, 50),
			sx = 0.94,
			sy = 0.84,
			thick = 0.018,
		},
	}, { lit = false })
	Dress.box(
		F,
		"SuyukBox",
		1.55,
		3.70,
		0.30,
		1.16,
		0.80,
		0.08,
		{ color = rgb(28, 30, 34), material = SMOOTH }
	)
	Dress.sign(F, -0.10, 3.70, 0.36, 4.60, 1.02, nil, {
		{
			text = "<i><b>황 해</b></i>",
			color = rgb(28, 30, 34),
			x = 0.36,
			sx = 0.68,
			sy = 0.92,
			thick = 0.042,
		},
		{ text = "<b>수육</b>", color = WHITE, x = 0.86, sx = 0.24, sy = 0.72, thick = 0.03 },
	}, { lit = true })
	Dress.sign(F, 4.35, 3.62, 0.30, 3.45, 0.72, nil, {
		{
			text = "소꼬리 · 스지 · 아롱사태\n국내산 한우 전문",
			color = rgb(40, 42, 46),
			sx = 0.94,
			sy = 0.84,
			thick = 0.018,
		},
	}, { lit = false })
	-- 우측 유리창 세로 메뉴 시트(출입문 door=3.2 [2.25..4.15] 완전 비간섭: u=4.48, 5.08, 5.68!)
	for i, lbl in { "소\n꼬\n리", "스\n지", "아\n롱\n사\n태" } do
		Dress.sign(F, 4.48 + (i - 1) * 0.60, 1.32, 0.22, 0.44, 1.18, rgb(32, 34, 38), {
			{ text = lbl, color = OFF_WHITE, sy = 0.86 },
		}, { lit = false })
	end
	-- 앞마당 녹색 인조잔디 띠 + 콘크리트 진입로 + 배관/실외기
	forecourt(F, -h, h, 1.65, { kind = "turf", topY = 0.08 })
	addrPlate(F, -h + 0.42, 2.12, "130", 0.18)
	downspout(F, h - 0.16, 0.08, TOP, 0.10, CHARCOAL)
	acUnit(b.right, -1.5, 1.05, 0.04, 1.0, 1)
	dressSideWalls(b, TOP, 1, INK, nil)
end

-- =============================================================================
-- 4. 강남1길 132: 3층 갈색 화강석 상가(1층 밝은 빨간 전면·황흑 가랜드 어닝·노란 배너·비닐 커튼·적색 매트·깃발 배너 + 3층 키키엔지니어링)
-- 근거: PAIRS/Gangnam1East__강남1길_132.jpg + mR1lc2RuML7afe9zMW93mg:158°
-- =============================================================================
Gangnam1East["강남1길 132"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(136, 108, 102), family = "granite_panel" }
	local stoneDark: Dress.Look = { color = rgb(88, 66, 62), family = "granite_panel" }
	local brightRed: Dress.Look = { color = rgb(208, 36, 42), material = SMOOTH }
	local b, hasShop, r0, r1, door = openGround(model, 2.8, 3.4, stone)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stairU0 = h - 2.65

	-- Round 6 골목 통로 확보(FillerERear 후퇴) 100% 보존
	if hasShop and r0 > -h + 0.05 then
		local oldFiller = b.folder:FindFirstChild("FillerE")
		if oldFiller then
			oldFiller:Destroy()
		end
		Dress.mass(F, "FillerE", -h, r0, 0, 3.4, 0, 7.0, stone)
		Dress.mass(F, "FillerERear", r0 - 0.16, r0, 0, 3.4, 7.0, b.D, stone)
		for _, child in b.folder:GetChildren() do
			if child.Name == "Side1F" and child:IsA("BasePart") then
				local rel = b.left.cf:PointToObjectSpace(child.Position) / SPM
				if math.abs(rel.Z) < 0.25 then
					child:Destroy()
				end
			end
		end
		Dress.wall(b.left, "Side1F", -b.left.width / 2 + 4.1, b.left.width / 2, 0, 3.4, 0.12, stone)
	end

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.52, stone, rgb(100, 82, 80))
	roofGear(b, TOP, stone, (stairU0 + h) / 2)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.30,
		stairU0 - 0.28,
		0.14,
		2.46,
		stone,
		rgb(168, 28, 32),
		rgb(52, 54, 58)
	)
	dressShopDoor(F, door, 0.14, rgb(176, 28, 34))

	-- 1층 밝은 빨간 전면 + 황·흑 가랜드 어닝 + 선명한 노란 배너 + 투명 비닐 커튼 + 빨간 매트 + 깃발 배너(feather flag, 로고·전화 0건!)
	local sm, sw = (-h + 0.20 + stairU0 - 0.18) / 2, (stairU0 - 0.18) - (-h + 0.20)
	Dress.box(F, "RedTentFascia", sm, 3.05, 0.20, sw, 1.32, 0.16, brightRed)
	ribbedAwning(F, sm, 2.52, sw, 0.76, 0.42, rgb(212, 38, 42), {
		stripes = rgb(244, 212, 46),
		scallop = rgb(244, 212, 46),
		scallopAlt = rgb(28, 30, 34),
		wOff = 0.14,
	})
	fitSignCanvas(
		Dress.sign(F, sm, 2.02, 0.92, sw * 0.88, 0.42, rgb(246, 214, 52), {
			{
				text = "봄! 미나리 메뉴 나왔습니다!",
				color = rgb(178, 24, 28),
				sy = 0.80,
				thick = 0.025,
			},
		}, { lit = false }),
		108
	)
	-- 투명 비닐 방풍 커튼 스트립(유리창 앞, 출입문 비간섭, Glass 금지 SmoothPlastic!)
	local curtR = math.min(door - 1.10, sm + 1.2)
	if curtR - (-h + 0.45) > 0.8 then
		local nStrip = 6
		local cSpan = curtR - (-h + 0.45)
		for i = 0, nStrip - 1 do
			local cu = -h + 0.45 + (i + 0.5) * (cSpan / nStrip)
			local strip = Dress.box(
				F,
				"PlasticCurtain",
				cu,
				1.38,
				0.26,
				cSpan / nStrip - 0.04,
				1.76,
				0.014,
				{ color = rgb(218, 224, 228), material = SMOOTH }
			)
			strip.Transparency = 0.54
			strip.CastShadow = false
		end
	end
	-- 하부 빨간 웨인스코트 + 파란 배달 크레이트 + 출입구 밝은 적색 레드카펫 + 우측 스탠딩 깃발 배너(feather flag)
	Dress.box(F, "RedWainscot", sm - 1.35, 0.46, 0.20, sw - 2.9, 0.82, 0.08, brightRed)
	for k = 0, 2 do
		Dress.box(
			F,
			"ShopCrate",
			-h + 1.2 + k * 0.65,
			0.20,
			0.38,
			0.52,
			0.32,
			0.38,
			{ color = rgb(42, 92, 148), material = SMOOTH }
		)
	end
	Dress.box(
		F,
		"RedCarpetMat",
		door,
		0.02,
		1.15,
		1.30,
		0.025,
		1.68,
		{ color = rgb(178, 28, 34), material = FABRIC }
	)
	local flagU, flagW = door + 1.12, 1.12
	Dress.box(
		F,
		"FeatherFlagBase",
		flagU,
		0.14,
		flagW,
		0.42,
		0.28,
		0.42,
		{ color = CHARCOAL, material = SMOOTH },
		true
	)
	local fPole = Dress.box(
		F,
		"FeatherFlagPole",
		flagU,
		1.42,
		flagW,
		2.32,
		0.036,
		0.036,
		{ color = STAINLESS, material = METAL }
	)
	fPole.Shape = Enum.PartType.Cylinder
	fPole.CFrame = F.cf * CFrame.new(V(flagU, 1.42, flagW) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(
		F,
		"FeatherFlagCloth",
		flagU + 0.26,
		1.68,
		flagW,
		0.52,
		1.62,
		0.022,
		{ color = rgb(216, 44, 46), material = FABRIC }
	)
	Dress.box(
		F,
		"FeatherFlagBand",
		flagU + 0.26,
		1.72,
		flagW + 0.015,
		0.46,
		0.52,
		0.014,
		{ color = rgb(248, 218, 56), material = FABRIC }
	)

	-- 우측 계단실: 암갈색 화강석 가로 띠 + 매입 유리 로비문 + 파란 132 번호판
	recessedEntry(F, (stairU0 + h) / 2, 0.12, 1.85, 2.42, {
		frame = CHARCOAL,
		portalLook = stoneDark,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
		plateNum = "132",
		plateSide = 1,
	})
	for _, bv in { 3.55, 4.95, 6.45, 7.95, 9.35 } do
		Dress.box(
			F,
			"TowerDarkBand",
			(stairU0 + h) / 2,
			bv,
			0.08,
			h - stairU0 + 0.06,
			0.34,
			0.12,
			stoneDark
		)
	end
	detailWin(F, (stairU0 + h) / 2, 6.25, 1.98, 5.45, {
		frame = CHARCOAL,
		glass = rgb(58, 92, 108),
		cols = 2,
		rows = 3,
		w = 0.12,
		stain = false,
	})

	-- 2층 하부 여닫이(hopper) 포함 넓은 청색 창 + 3층 키키엔지니어링 + 우측 4단 태그(불연재/고단열/친환경/차음성)
	detailWin(F, sm, 5.18, sw - 0.25, 1.85, {
		frame = rgb(52, 66, 72),
		glass = rgb(68, 122, 130),
		cols = 4,
		hopper = true,
	})
	local kikiW = sw * 0.74
	fitSignCanvas(
		Dress.sign(F, -h + 0.25 + kikiW / 2, 7.62, 0.24, kikiW, 1.48, rgb(58, 94, 166), {
			{
				text = "키키엔지니어링",
				color = rgb(248, 212, 74),
				y = 0.32,
				sy = 0.44,
				thick = 0.03,
			},
			{
				text = "주택전문 · 상가 · 공장 · 창고",
				color = WHITE,
				y = 0.74,
				sy = 0.30,
			},
		}, { lit = true }),
		132
	)
	local tagU = stairU0 - 1.15
	for i, tag in { "불연재", "고단열", "친환경", "차음성" } do
		fitSignCanvas(
			Dress.sign(F, tagU, 8.20 - (i - 1) * 0.38, 0.24, 1.55, 0.32, WHITE, {
				{ text = tag, color = rgb(44, 72, 146), sy = 0.76, thick = 0.02 },
			}, { lit = false }),
			96
		)
	end
	detailWin(F, sm, 9.25, sw - 0.5, 1.20, { frame = CHARCOAL, glass = rgb(64, 96, 112), cols = 4 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, b.back)
end

-- =============================================================================
-- 5. 강남1길 136: 3층 베이지핑크 화강석 상가 '들풀 주막'(대형 60% 확대 간판 + 녹색 어닝 + 병·안주 포스터 + 얇은 줄 셔터 + 화강석 계단)
-- 근거: PAIRS/Gangnam1East__강남1길_136.jpg (wksU9L4mT3lLokBZv_49ig:175°)
-- 주: Round 6 북측 정면(N) 출입문 이전·통행 100% 보존!
-- =============================================================================
Gangnam1East["강남1길 136"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(168, 146, 136), family = "granite_panel" }
	local brownStone: Dress.Look = { color = rgb(114, 90, 80), family = "granite_panel" }
	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop then safeOpen(model, {}) else safeOpen(model, { everything = true })
	if not b then
		return
	end
	local N = faceToward(b, V(0, 0, -1))
	local S = faceToward(b, V(0, 0, 1))
	local E = faceToward(b, V(1, 0, 0))
	local W = faceToward(b, V(-1, 0, 0))
	local hn, TOP = N.width / 2, 10.2

	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		for _, d in model:GetChildren() do
			if not d:IsA("BasePart") then
				continue
			end
			if string.find(d.Name, "^ShellSide") or string.find(d.Name, "^ShopLining") then
				local rel = N.cf:PointToObjectSpace(d.Position) / SPM
				if rel.Z > -0.65 then
					d:Destroy()
				end
			end
		end
		if b.D > 12.05 then
			Dress.mass(b.front, "FillerB", -b.W / 2, b.W / 2, 0, 3.4, 12.0, b.D, stone)
		end
		local doorN = 1.6
		local oldDoorU = b.doorU or 0
		local oldDoorCF = b.front.cf * CFrame.new(oldDoorU * SPM, 0, 0)
		local newDoorCF = N.cf * CFrame.new(doorN * SPM, 0, 0)
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") then
				if string.find(d.Name, "^Entrance") then
					d.CFrame = newDoorCF * (oldDoorCF:Inverse() * d.CFrame)
				elseif string.find(d.Name, "^StorefrontCollider") then
					d:Destroy()
				end
			end
		end
		clearDoorAisle(model, N, doorN)
		Dress.wall(N, "NorthFront1F", -hn, hn, 0, 3.4, 0.14, stone, {
			{ u0 = -2.2, u1 = doorN - 0.95, v0 = 0.14, v1 = 2.48 },
			{ u0 = doorN - 0.95, u1 = doorN + 0.95, v0 = 0.02, v1 = 2.48 },
			{ u0 = doorN + 0.95, u1 = hn - 1.35, v0 = 0.14, v1 = 2.48 },
		})
		addFrontColliders(N, -hn, hn, doorN, 2.52, stone)
		glazing(N, -2.2, doorN - 0.95, 0.14, 2.48, 2, INK, rgb(52, 68, 64), false)
		glazing(N, doorN + 0.95, hn - 1.35, 0.14, 2.48, 2, INK, rgb(52, 68, 64), false)
		dressShopDoor(N, doorN, 0.14)
		Dress.wall(b.front, "WestSide1F", -b.W / 2, b.W / 2, 0, 3.4, 0.14, stone)
		local wc = Dress.box(b.front, "WestCollider", 0, 1.7, 0.04, b.W, 3.4, 0.14, stone, true)
		wc.Transparency = 1
		wc.CastShadow = false
		wc.CanQuery = false
		Dress.wall(S, "South1F", -S.width / 2, S.width / 2, 0, 3.4, 0.12, stone)
		Dress.wall(E, "East1F", -E.width / 2, E.width / 2, 0, 3.4, 0.12, stone)
	else
		Dress.mass(N, "Ground1F", -hn, hn, 0, 3.4, 0, W.width, stone)
		glazing(N, -2.2, hn - 1.35, 0.14, 2.48, 4, INK, rgb(52, 68, 64), true)
	end

	Dress.mass(N, "UpperBody", -hn, hn, 3.4, TOP, 0, W.width, stone)
	Dress.parapet(b, TOP, 0.52, stone, rgb(120, 106, 102))
	roofGear(b, TOP, stone, -2.5)
	-- 1층 갈색 화강석 점포 기둥 서라운드 + 점포 전폭 화강석 진입 계단(AUDIT 136: stone step!)
	Dress.box(N, "PortalPierL", -2.36, 1.48, 0.16, 0.34, 2.96, 0.12, brownStone)
	Dress.box(N, "PortalPierR", hn - 0.72, 1.48, 0.16, 1.24, 2.96, 0.12, brownStone)
	Dress.box(
		N,
		"StoneStep136",
		1.45,
		0.07,
		0.44,
		(hn - 1.25) - -2.25,
		0.14,
		0.62,
		{ color = SILL_STONE, family = "granite_panel" },
		false
	)

	-- 좌(-u) 매입 무지개 얇은 줄무늬 롤러셔터(AUDIT 136: shutter with thin coloured lines!)
	rollerShutter(N, -hn + 1.85, 0.04, 2.55, 2.38, {
		w = 0.14,
		baseColor = rgb(228, 224, 218),
		stripes = {
			rgb(196, 56, 60),
			rgb(228, 178, 48),
			rgb(64, 146, 86),
			rgb(54, 108, 184),
			rgb(196, 56, 60),
			rgb(228, 178, 48),
		},
	})
	-- 주 간판 '들 풀 주막'(AUDIT.md Part 4: 1.0m 붓글씨 '들 풀' + 우측 작은 '주막' + 녹색 띠 + 3장 대형 음식 그림 + 우측 돌출간판, 문 앞 흰 박스 제거!)
	framedSign(N, 1.45, 3.32, 0.22, 8.40, 1.62, rgb(138, 130, 126), rgb(218, 212, 206), {
		{
			text = "<i><b>들  풀</b></i>",
			color = INK,
			x = 0.42,
			sx = 0.68,
			sy = 0.94,
			thick = 0.045,
		},
		{ text = "주막", color = INK, x = 0.85, sx = 0.24, sy = 0.56, thick = 0.025 },
	}, { lamps = 2 })
	Dress.blade(N, hn - 0.18, 3.10, 0.82, 1.68, rgb(228, 226, 222), {
		{ text = "들\n풀\n주막", color = INK, sx = 0.90, sy = 0.88, thick = 0.024 },
	})
	ribbedAwning(N, 1.45, 2.52, (hn - 1.35) - -2.20, 0.72, 0.34, rgb(42, 118, 66), {
		valanceText = "통다슬기 · 다슬기냉채",
		wOff = 0.14,
	})
	-- 유리창 대형 음식 그림 패널 3장(그릇 + 녹색 소주병 2병씩, 출입문 doorN=1.6 [0.65..2.55] 완전 비간섭, 상표 로고·전화 0건!)
	for idx, pu in { -1.35, -0.05, 3.65 } do
		Dress.box(
			N,
			"WindowPosterBg",
			pu,
			1.12,
			0.19,
			1.16,
			1.32,
			0.018,
			{ color = if idx == 2 then rgb(42, 54, 46) else rgb(236, 232, 218), material = SMOOTH }
		)
		-- 녹색 소주병 기하 실루엣(좌/우 배치)
		for _, bOff in { -0.34, 0.34 } do
			if idx ~= 2 or bOff < 0 then
				Dress.box(
					N,
					"PosterBottleBody",
					pu + bOff,
					1.02,
					0.206,
					0.19,
					0.58,
					0.012,
					{ color = rgb(44, 138, 66), material = SMOOTH }
				)
				Dress.box(
					N,
					"PosterBottleNeck",
					pu + bOff,
					1.40,
					0.206,
					0.085,
					0.22,
					0.012,
					{ color = rgb(36, 118, 56), material = SMOOTH }
				)
			end
		end
		-- 원형 요리 그릇/전골 기하 실루엣(X=두께 실린더)
		local dishU = if idx == 2 then pu + 0.14 else pu
		local dish = Dress.box(
			N,
			"PosterDish",
			dishU,
			1.12,
			0.208,
			0.014,
			0.54,
			0.54,
			{ color = if idx == 3 then rgb(78, 146, 62) else rgb(198, 114, 48), material = SMOOTH }
		)
		dish.Shape = Enum.PartType.Cylinder
		dish.CFrame = N.cf
			* CFrame.new(V(dishU, 1.12, 0.208) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		local garnish = Dress.box(
			N,
			"PosterGarnish",
			dishU,
			1.12,
			0.216,
			0.012,
			0.26,
			0.26,
			{ color = rgb(228, 186, 74), material = SMOOTH }
		)
		garnish.Shape = Enum.PartType.Cylinder
		garnish.CFrame = N.cf
			* CFrame.new(V(dishU, 1.12, 0.216) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
	end
	Dress.sign(N, 3.65, 0.60, 0.23, 1.45, 0.40, rgb(48, 88, 52), {
		{ text = "단체예약 환영", color = rgb(246, 232, 128), sx = 0.94, sy = 0.84 },
	}, { lit = false })
	addrPlate(N, hn - 0.42, 1.98, "136", 0.24)

	-- 2·3층 창(우측 여닫이 프레임 포함) + 선홈통 + 측면 창
	detailWin(N, -0.35, 5.26, N.width - 2.15, 1.88, {
		frame = rgb(198, 200, 204),
		glass = rgb(58, 102, 144),
		cols = 4,
		innerSash = true,
	})
	detailWin(
		N,
		hn - 0.72,
		5.26,
		0.88,
		1.88,
		{ frame = CHARCOAL, glass = rgb(52, 86, 122), cols = 1 }
	)
	for _, u in { -3.4, 2.6 } do
		detailWin(
			N,
			u,
			8.46,
			2.95,
			1.48,
			{ frame = WHITE, glass = rgb(64, 96, 122), cols = 2, innerSash = true }
		)
	end
	downspout(N, -hn + 0.18, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, N)
end

-- =============================================================================
-- 6. 강남1길 140: 3층 마호가니 암갈색 화강석 1층('LOGIN' + '풍경' 돌출 포티코) + 벽돌·코발트 계단탑 + 황토 루버
-- 근거: PAIRS/Gangnam1East__강남1길_140.jpg (AABfcCb_HqF7TIdUUGQK3Q:176°)
-- =============================================================================
Gangnam1East["강남1길 140"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local mahogany: Dress.Look = { color = rgb(64, 46, 40), family = "granite_panel" }
	local pinkStone: Dress.Look = { color = rgb(176, 166, 166), family = "granite_panel" }
	local brickTower: Dress.Look = { color = rgb(84, 62, 58), family = "brick_red" }
	local ochreLouver: Dress.Look = { color = rgb(196, 156, 54), material = METAL }
	local towerU0 = h - 3.45

	-- 1층 좌·중 LOGIN 베이 창호 0.5m 실제 안쪽 매입(AUDIT 140: bay windows recessed 0.5 m!)
	local bayU0, bayU1 = -h + 0.55, towerU0 - 0.35
	Dress.mass(F, "Ground1FBack", -h, h, 0, 3.65, 0.52, b.D, mahogany)
	Dress.mass(F, "Ground1FPierL", -h, bayU0, 0, 3.65, 0, 0.52, mahogany)
	Dress.mass(F, "Ground1FPierR", bayU1, h, 0, 3.65, 0, 0.52, mahogany)
	Dress.mass(F, "Ground1FHeader", bayU0, bayU1, 2.42, 3.65, 0, 0.52, mahogany)
	Dress.mass(F, "Ground1FSill", bayU0, bayU1, 0, 0.24, 0, 0.52, mahogany)
	Dress.mass(F, "UpperBody", -h, h, 3.65, TOP, 0, b.D, pinkStone)
	Dress.parapet(b, TOP, 0.52, pinkStone, rgb(88, 82, 84))
	roofGear(b, TOP, pinkStone, -3.2)

	-- 1층 좌·중 LOGIN 돌출 석재 코니스 + 0.5m 매입 유리 상가 + 다운라이트 + 화강석 계단 + 선명한 'LOGIN' 간판
	Dress.box(
		F,
		"LoginCornice",
		(-h + towerU0) / 2,
		3.66,
		0.24,
		towerU0 - -h + 0.1,
		0.22,
		0.48,
		mahogany
	)
	Dress.box(F, "LoginFascia", (-h + towerU0) / 2, 3.04, 0.14, towerU0 - -h, 1.05, 0.22, mahogany)
	glazing(F, bayU0, bayU1, 0.24, 2.42, 4, rgb(66, 52, 46), rgb(44, 52, 58), true, -0.46)
	for _, lu in { bayU0 + 1.2, (bayU0 + bayU1) * 0.5, bayU1 - 1.2 } do
		local dl = Dress.box(F, "LoginRecessLight", lu, 2.40, -0.24, 0.16, 0.03, 0.16, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
		Geometry.nightLight(dl, Enum.NormalId.Bottom, 120, 5, 1.0, WARM_BULB)
	end
	Dress.box(
		F,
		"LoginStep",
		(-h + towerU0) / 2,
		0.12,
		0.36,
		towerU0 - -h - 0.6,
		0.24,
		0.68,
		{ color = rgb(124, 118, 114), family = "granite_panel" },
		true
	)
	-- AUDIT.md Part 4: LOGIN 1.6×0.6m 회색 판 흰 글씨 + 어두운 화강석 포털 위 밝은 은색 '풍 경'
	framedSign(F, -h + 2.35, 3.04, 0.28, 1.60, 0.60, rgb(124, 128, 134), rgb(142, 146, 152), {
		{ text = "LOGIN", color = WHITE, sx = 0.88, sy = 0.88, thick = 0.028 },
	}, { border = 0.04, lit = true })

	-- 1층 우측 '풍경' 돌출 마호가니 화강석 포티코 + 2단 계단 + 쌍둥이 브론즈 유리문 + 140 번호판
	local portU = (towerU0 + h) / 2
	local portW = h - towerU0
	Dress.box(F, "PorticoCornice", portU, 3.55, 0.42, portW + 0.26, 0.26, 0.84, mahogany)
	Dress.box(F, "PorticoFascia", portU, 2.98, 0.32, portW + 0.10, 0.92, 0.64, mahogany)
	recessedEntry(F, portU, 0.26, portW - 0.72, 2.24, {
		frame = rgb(72, 54, 44),
		portalLook = mahogany,
		w = 0.32,
		steps = 2,
		doubleDoor = true,
		plateNum = "140",
		plateSide = 1,
	})
	Dress.sign(F, portU + 0.72, 2.96, 0.66, 1.35, 0.44, nil, {
		{ text = "풍  경", color = rgb(232, 236, 240), sx = 0.92, sy = 0.88, thick = 0.026 },
	}, { lit = true })

	-- 우측 암적갈색 벽돌 계단탑(3×4 선명한 청색 유리 격자!) + 인접 황토색 가로 루버 스크린(1파트 용접)
	Dress.box(F, "TowerBrickWall", portU, 6.95, 0.14, portW + 0.04, 6.55, 0.22, brickTower)
	detailWin(F, portU, 6.95, portW - 0.96, 6.10, {
		frame = INK,
		glass = rgb(36, 82, 158),
		film = rgb(44, 96, 178),
		cols = 3,
		rows = 4,
		w = 0.24,
		stain = false,
	})
	local luvPieces: { BasePart } = {}
	for k = 0, 14 do
		table.insert(
			luvPieces,
			Dress.box(
				F,
				"Luv",
				towerU0 - 0.72,
				3.95 + k * 0.42,
				0.16,
				1.32,
				0.24,
				0.10,
				ochreLouver
			)
		)
	end
	local luvMesh = Dress.weld(luvPieces, "OchreLouverScreen", ochreLouver)
	luvMesh.CanCollide = false
	luvMesh.Parent = F.parent

	-- 2·3층 코발트 반사유리 이중새시 창 + 우측 골목 녹색 메쉬 울타리
	for _, v in { 5.22, 8.42 } do
		detailWin(F, -4.15, v, 2.45, 1.55, {
			frame = rgb(58, 52, 50),
			glass = rgb(40, 86, 152),
			film = rgb(52, 102, 168),
			cols = 2,
			innerSash = true,
		})
		detailWin(F, -0.85, v, 2.15, 1.55, {
			frame = rgb(58, 52, 50),
			glass = rgb(40, 86, 152),
			film = rgb(52, 102, 168),
			cols = 2,
			innerSash = true,
		})
	end
	julietRail(F, h + 0.55, 0.04, 1.05, 1.25, rgb(44, 134, 72), 0.16, "LotFence")
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
end

-- =============================================================================
-- 7 & 8. 강남1길 143 (2동 중복명!):
--   vw-095-015860 (남쪽 코너, GS25) & vw-094-015859 (북쪽 인접, 살아있네 아귀 + 스마트독서실)
-- 근거: PAIRS/Gangnam1East__강남1길_143.jpg + mtU_hzj7NH:290° + j6BW6JUp_g:293°
-- =============================================================================
local function build143_GS25(model: Model)
	local stucco: Dress.Look = { color = rgb(172, 170, 168), family = "granite_panel" }
	local whitePier: Dress.Look = { color = rgb(232, 232, 230), family = "painted_concrete" }
	local darkBase: Dress.Look = { color = rgb(44, 42, 44), family = "slate_stone" }
	local brownFascia: Dress.Look = { color = rgb(62, 48, 44), material = METAL }
	local gsSky: Dress.Look = { color = rgb(24, 154, 212), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 1.2, 3.4, darkBase)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stucco)
	Dress.parapet(b, TOP, 0.55, stucco, rgb(124, 126, 130))
	roofGear(b, TOP, stucco, -2.6)
	-- 1층 투명 유리(AUDIT 143: 1F glass is clear -> paneTransp = 0.72!)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.35,
		0.14,
		2.46,
		darkBase,
		INK,
		rgb(186, 204, 214),
		0.72
	)
	dressShopDoor(F, door, 0.14)

	-- 남(F)·동(R) 코너 연속 GS25 암갈색 파사드 + 좌우 하늘색 띠 + 정중앙 선명한 'GS25' + 전층 중앙 흰색 기둥
	for _, f in { F, R } do
		local fw = f.width
		if f == R then
			glazing(
				R,
				-hr + 0.35,
				hr - 0.35,
				0.14,
				2.46,
				4,
				INK,
				rgb(186, 204, 214),
				false,
				0.14,
				0.70
			)
		end
		Dress.box(f, "GSFascia", 0, 2.98, 0.20, fw + 0.08, 0.82, 0.14, brownFascia)
		local halfPill = 1.48
		local barSpan = math.max(0.4, fw * 0.5 - halfPill - 0.08)
		Dress.box(f, "GSBarL", -(halfPill + barSpan * 0.5), 2.98, 0.28, barSpan, 0.26, 0.04, gsSky)
		Dress.box(f, "GSBarR", halfPill + barSpan * 0.5, 2.98, 0.28, barSpan, 0.26, 0.04, gsSky)
		-- AUDIT.md Part 4: GS25 글자 실높이 ~75% 채움(sv=0.72, sy=0.94)
		fitSignCanvas(
			Dress.sign(f, 0, 2.98, 0.34, halfPill * 2, 0.72, rgb(28, 32, 38), {
				{
					text = "<b>GS</b>",
					color = rgb(44, 178, 236),
					x = 0.30,
					sx = 0.48,
					sy = 0.94,
					thick = 0.036,
				},
				{
					text = "<b>25</b>",
					color = WHITE,
					x = 0.72,
					sx = 0.46,
					sy = 0.94,
					thick = 0.036,
				},
			}, { lit = true }),
			128
		)
		-- 2·3층 두 창 사이를 전층 높이로 나누는 흰색 기둥(w=0.12 돌출)
		Dress.box(
			f,
			"CenterWhitePier",
			0,
			(3.4 + TOP) * 0.5,
			0.12,
			1.18,
			TOP - 3.4,
			0.22,
			whitePier
		)
		-- 2층 중앙 흰 기둥으로 분리된 2개 대형 다중 새시 창(하부 여닫이 포함!)
		detailWin(
			f,
			-fw * 0.27,
			5.18,
			fw * 0.38,
			2.15,
			{ frame = CHARCOAL, glass = rgb(48, 66, 78), cols = 4, hopper = true }
		)
		detailWin(
			f,
			fw * 0.27,
			5.18,
			fw * 0.38,
			2.15,
			{ frame = CHARCOAL, glass = rgb(48, 66, 78), cols = 4, hopper = true }
		)
		-- 3층 흰 창틀 + 흰 가드레일(BalconyRail 금지 -> WindowGuardRail!)
		for _, u in { -fw * 0.27, fw * 0.27 } do
			detailWin(
				f,
				u,
				8.38,
				2.75,
				1.62,
				{ frame = WHITE, glass = rgb(62, 82, 94), cols = 2, innerSash = true }
			)
			julietRail(f, u, 7.50, 2.95, 0.92, rgb(224, 226, 230), 0.18, "WindowGuardRail")
		end
	end
	-- 충효로/교차로(405,95) 향하는 2번째 점등 GS 25 수직 돌출 간판 + 출입구 녹색 발판 매트(AUDIT.md Part 4!)
	fitSignCanvas(
		Dress.blade(R, -hr + 0.32, 7.45, 0.85, 2.10, rgb(24, 132, 208), {
			{ text = "<b>GS\n25</b>", color = WHITE, sx = 0.88, sy = 0.88, thick = 0.032 },
		}),
		128
	)
	Dress.box(
		F,
		"GreenMat",
		door,
		0.02,
		0.56,
		1.55,
		0.025,
		0.72,
		{ color = rgb(62, 128, 72), material = FABRIC }
	)
	-- GS25 앞 실측 소품: 좌측 야외 테이블 + 등받이·다리 갖춘 테라스 의자 4개 + 화분 + 빨간 행사상품 박스 + 측면 녹색 잔디블록 주차 베이
	Dress.box(
		F,
		"PromoBin",
		-0.85,
		0.46,
		0.56,
		0.88,
		0.78,
		0.54,
		{ color = rgb(196, 62, 58), material = SMOOTH },
		true
	)
	Dress.sign(F, -0.85, 0.50, 0.85, 0.76, 0.36, rgb(212, 68, 62), {
		{ text = "행사상품", color = WHITE, sy = 0.72 },
	}, { lit = false })
	local chairLook: Dress.Look = { color = OFF_WHITE, material = SMOOTH }
	local chairLegLook: Dress.Look = { color = STEEL, material = METAL }
	for _, tu in { -4.6, -2.8 } do
		Dress.box(
			F,
			"PatioTable",
			tu,
			0.72,
			0.92,
			0.76,
			0.05,
			0.76,
			{ color = CHARCOAL, material = METAL }
		)
		Dress.box(
			F,
			"PatioTableLeg",
			tu,
			0.36,
			0.92,
			0.08,
			0.72,
			0.08,
			{ color = CHARCOAL, material = METAL }
		)
		for _, s in { -0.58, 0.58 } do
			local cu = tu + s
			Dress.box(F, "PatioChairSeat", cu, 0.44, 0.92, 0.42, 0.05, 0.42, chairLook)
			Dress.box(F, "PatioChairBack", cu + s * 0.31, 0.68, 0.92, 0.05, 0.44, 0.40, chairLook)
			for _, lx in { -0.16, 0.16 } do
				for _, lz in { -0.16, 0.16 } do
					Dress.box(
						F,
						"PatioChairLeg",
						cu + lx,
						0.22,
						0.92 + lz,
						0.035,
						0.44,
						0.035,
						chairLegLook
					)
				end
			end
		end
	end
	pottedPlant(
		F,
		-5.65,
		0.14,
		0.62,
		0.42,
		0.36,
		V(0.58, 0.78, 0.58),
		CHARCOAL,
		rgb(64, 112, 48),
		"boxwood"
	)
	pottedPlant(
		F,
		-3.65,
		0.14,
		0.62,
		0.42,
		0.36,
		V(0.58, 0.78, 0.58),
		CHARCOAL,
		rgb(74, 120, 52),
		"boxwood"
	)
	forecourt(R, -hr, hr, 2.05, { kind = "grassblock", topY = 0.14, stallPitch = 2.75 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, R, b.back)
end

local function build143_Agwi(model: Model)
	local stone: Dress.Look = { color = rgb(164, 166, 170), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -2.2, 3.4, darkBase)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local towerU0 = h - 2.45

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.52, stone, rgb(118, 120, 124))
	roofGear(b, TOP, stone, (towerU0 + h) / 2)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.30,
		towerU0 - 0.28,
		0.14,
		2.46,
		darkBase,
		INK,
		rgb(44, 52, 58)
	)
	dressShopDoor(F, door, 0.14)

	local sm, sw = (-h + 0.24 + towerU0 - 0.22) / 2, (towerU0 - 0.22) - (-h + 0.24)
	fitSignCanvas(
		framedSign(F, sm, 2.98, 0.22, sw - 0.10, 0.84, CHARCOAL, rgb(28, 30, 34), {
			{
				text = "<b>살아있네</b>",
				color = rgb(242, 68, 54),
				x = 0.36,
				sx = 0.50,
				sy = 0.88,
				thick = 0.034,
			},
			{
				text = "<b>아귀</b>",
				color = rgb(246, 204, 62),
				x = 0.76,
				sx = 0.30,
				sy = 0.88,
				thick = 0.034,
			},
		}, { lamps = 3 }),
		120
	)
	-- 점포 앞 대형 베이지 실외기 2기(팬 그릴 부착 — 단순 흰/베이지 큐브 방지!) + 녹색 잔디블록 주차 앞마당
	for _, au in { 1.45, 2.55 } do
		Dress.box(
			F,
			"LargeAC",
			au,
			0.62,
			0.48,
			0.98,
			0.96,
			0.44,
			{ color = rgb(206, 202, 194), material = METAL },
			true
		)
		local fan = Dress.box(
			F,
			"LargeACFan",
			au - 0.12,
			0.66,
			0.71,
			0.025,
			0.54,
			0.54,
			{ color = rgb(44, 48, 52), material = METAL }
		)
		fan.Shape = Enum.PartType.Cylinder
		fan.CFrame = F.cf
			* CFrame.new(V(au - 0.12, 0.66, 0.71) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
	end
	forecourt(F, -h, towerU0, 1.95, { kind = "grassblock", topY = 0.14, stallPitch = 2.75 })

	-- 2층 스마트독서실(하부 여닫이 포함 5칸 창 + 전폭 60m 가독 간판, 전화번호 제외)
	detailWin(
		F,
		sm,
		5.18,
		sw - 0.20,
		1.72,
		{ frame = CHARCOAL, glass = rgb(52, 70, 86), cols = 5, hopper = true }
	)
	fitSignCanvas(
		Dress.sign(F, sm, 5.42, 0.24, sw - 0.24, 0.62, rgb(42, 54, 72), {
			{
				text = "<b>스마트독서실</b>",
				color = WHITE,
				sx = 0.92,
				sy = 0.88,
				thick = 0.03,
			},
		}, { lit = true }),
		120
	)
	-- 3층 좌우 암회색 루버 셔터 장식 + 흰 창틀 + 흰 가드레일(BalconyRail 금지 -> WindowGuardRail!)
	for _, u in { -3.4, 0.85 } do
		for _, s in { -1.52, 1.52 } do
			Dress.box(F, "DarkShutter", u + s, 8.38, 0.14, 0.56, 1.72, 0.08, darkBase)
		end
		detailWin(
			F,
			u,
			8.38,
			2.38,
			1.58,
			{ frame = WHITE, glass = rgb(60, 80, 94), cols = 2, w = 0.14, innerSash = true }
		)
		julietRail(F, u, 7.50, 2.65, 0.90, rgb(222, 224, 228), 0.18, "WindowGuardRail")
	end
	-- 우측(+u) 청유리 계단탑 + 매입 계단 출입구 + 경사 차양
	recessedEntry(F, (towerU0 + h) / 2, 0.42, 1.75, 2.25, {
		frame = CHARCOAL,
		portalLook = darkBase,
		w = 0.14,
		steps = 3,
		plateNum = "143",
		plateSide = -1,
	})
	ribbedAwning(F, (towerU0 + h) / 2, 2.98, 2.25, 0.82, 0.28, CHARCOAL, { wOff = 0.12 })
	detailWin(F, (towerU0 + h) / 2, 6.65, 1.92, 6.20, {
		frame = INK,
		glass = rgb(52, 108, 154),
		cols = 2,
		rows = 4,
		stain = false,
	})
	julietRail(F, sm, TOP + 0.52, sw, 0.75, rgb(172, 176, 180), 0.14, "RoofLattice")
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, b.back)
end

Gangnam1East["강남1길 143"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 143"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if bid == "vw-095-015860" then
			build143_GS25(target)
		elseif bid == "vw-094-015859" then
			build143_Agwi(target)
		else
			local body = target:FindFirstChild("Body") or target:FindFirstChild("ShopFloor")
			if body and body:IsA("BasePart") and body.Position.Z / SPM > 52 then
				build143_GS25(target)
			else
				build143_Agwi(target)
			end
		end
	end
end

-- =============================================================================
-- 9. 강남1길 144: 2층 노출콘크리트 안동제자교회(형틀 줄눈 + 폼타이 구멍 + 중앙 곡면 유리 베이 + 검정 띠 흰 글씨 + 관목 + 분홍 포스터)
-- 근거: PAIRS/Gangnam1East__강남1길_144.jpg (i4hr4qOrCb5Kh3vM50aJ-A:188°)
-- =============================================================================
Gangnam1East["강남1길 144"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local E_junc = faceToward(b, V(1, 0, 0))
	local h, TOP = b.W / 2, 7.6
	local concrete: Dress.Look = { color = rgb(160, 160, 156), family = "painted_concrete" }
	local seamCol: Dress.Look = { color = rgb(120, 120, 116), family = "painted_concrete" }
	local tieLook: Dress.Look = { color = rgb(92, 92, 90), material = CONCRETE }
	local darkEntry: Dress.Look = { color = rgb(40, 38, 40), family = "slate_stone" }

	Dress.mass(F, "ChurchBody", -h, h, 0, TOP, 0, b.D, concrete)
	Dress.parapet(b, TOP, 0.56, concrete, rgb(118, 120, 124))
	roofGear(b, TOP, concrete, -3.5)
	-- 노출콘크리트 송판/유로폼 가로·세로 줄눈 + 폼타이 구멍 그리드(1파트 용접 — AUDIT 144!)
	weldedWallSeams(
		F,
		"ConcreteSeamsH",
		-h + 0.15,
		h - 0.15,
		0.4,
		TOP - 0.1,
		1.15,
		0.02,
		seamCol,
		false
	)
	weldedWallSeams(
		F,
		"ConcreteSeamsV",
		-h + 0.15,
		h - 0.15,
		0.2,
		TOP - 0.1,
		1.80,
		0.02,
		seamCol,
		true
	)
	local tiePieces: { BasePart } = {}
	for _, tv in { 1.0, 2.15, 3.3, 4.45, 5.6, 6.75 } do
		local tu = -h + 0.55
		while tu < h - 0.35 do
			table.insert(
				tiePieces,
				Dress.box(F, "TieHole", tu, tv, 0.028, 0.07, 0.07, 0.02, tieLook)
			)
			tu += 0.90
		end
	end
	if #tiePieces >= 2 then
		local tm = Dress.weld(tiePieces, "ConcreteTieHoles", tieLook)
		tm.CanCollide = false
		tm.CastShadow = false
		tm.Parent = F.parent
	end

	-- 좌측(-u) 1·2층 다중 격자창 + 분홍 그래픽 포스터(인물·전화번호 0건!) + 앞 관목·화분 열
	detailWin(
		F,
		-h + 2.35,
		5.28,
		3.05,
		1.56,
		{ frame = CHARCOAL, glass = rgb(56, 82, 92), cols = 3, innerSash = true }
	)
	detailWin(
		F,
		-h + 2.35,
		1.62,
		3.15,
		1.68,
		{ frame = CHARCOAL, glass = rgb(44, 58, 66), cols = 4, rows = 2 }
	)
	Dress.sign(F, -h + 2.35, 1.56, 0.24, 2.00, 1.60, rgb(236, 174, 196), {
		{
			text = "<b>우리가 웃을 수 있는 이유!</b>",
			color = rgb(92, 34, 62),
			y = 0.36,
			sx = 0.92,
			sy = 0.46,
			thick = 0.024,
		},
		{
			text = "안동제자교회 안내",
			color = WHITE,
			y = 0.76,
			sx = 0.86,
			sy = 0.32,
			thick = 0.02,
		},
	}, { lit = false })
	-- 북동 코너 파란 도로명 화살표 표지('강남8길 ←', 보도 비침범)
	local signPole = Dress.box(
		F,
		"StreetArrowPole",
		-h + 0.26,
		1.85,
		0.36,
		3.70,
		0.055,
		0.055,
		{ color = STEEL, material = METAL }
	)
	signPole.Shape = Enum.PartType.Cylinder
	signPole.CFrame = F.cf
		* CFrame.new(V(-h + 0.26, 1.85, 0.36) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.sign(F, -h + 0.26, 3.55, 0.40, 1.15, 0.34, rgb(24, 72, 152), {
		{ text = "<b>강남8길 ←</b>", color = WHITE, sx = 0.90, sy = 0.84, thick = 0.02 },
	}, { lit = false })
	pottedPlant(
		F,
		-h + 1.35,
		0,
		0.55,
		0.48,
		0.34,
		V(1.25, 1.05, 0.85),
		CHARCOAL,
		rgb(48, 86, 44),
		"hedge"
	)
	pottedPlant(
		F,
		-h + 2.75,
		0,
		0.55,
		0.46,
		0.34,
		V(1.10, 0.96, 0.80),
		CHARCOAL,
		rgb(56, 98, 48),
		"boxwood"
	)
	pottedPlant(
		F,
		-h + 3.85,
		0,
		0.55,
		0.42,
		0.32,
		V(0.88, 0.82, 0.72),
		CHARCOAL,
		rgb(62, 106, 50),
		"boxwood"
	)

	-- 중앙·우측(+u) 3분할 곡면/다각 돌출 유리 베이(AUDIT 144: curved glass bay in the middle!) + 검정 띠 흰 간격 글씨 '안 동 제 자 교 회'
	local bayMid, bayW = 1.45, 7.60
	local facets = {
		{ du = -2.42, dz = 0.42, w = 2.65, yaw = math.rad(-16) },
		{ du = 0, dz = 0.76, w = 2.75, yaw = 0 },
		{ du = 2.42, dz = 0.42, w = 2.65, yaw = math.rad(16) },
	}
	for _, ft in facets do
		local fFace: Dress.Face = {
			cf = F.cf * CFrame.new(V(bayMid + ft.du, 0, ft.dz) * SPM) * CFrame.Angles(0, ft.yaw, 0),
			width = ft.w,
			parent = F.parent,
		}
		Dress.box(fFace, "CurvedBayTop", 0, 7.06, -0.32, ft.w + 0.08, 0.46, 0.72, concrete)
		Dress.box(fFace, "CurvedBayBot", 0, 3.74, -0.32, ft.w + 0.08, 0.42, 0.72, concrete)
		Dress.box(fFace, "CurvedBayBack", 0, 5.42, -0.36, ft.w, 2.95, 0.62, concrete)
		detailWin(fFace, 0, 5.42, ft.w - 0.12, 2.78, {
			frame = INK,
			glass = rgb(24, 34, 42),
			cols = 2,
			w = 0.02,
			hopper = true,
			stain = false,
		})
	end
	-- AUDIT.md Part 4: 7.6m 검정 띠 전폭 균등 간격 은색 '안 동 제 자 교 회' + 좌측 은색 십자가 마크!
	fitSignCanvas(
		framedSign(F, bayMid + 0.15, 3.04, 0.46, bayW, 0.88, rgb(32, 34, 38), rgb(24, 26, 30), {
			{
				text = "<b>안  동  제  자  교  회</b>",
				color = rgb(230, 234, 240),
				x = 0.54,
				sx = 0.84,
				sy = 0.88,
				thick = 0.036,
			},
		}, { border = 0.04, lamps = 3, lit = true }),
		132
	)
	local crossLook: Dress.Look = { color = rgb(230, 234, 240), material = METAL }
	Dress.box(F, "ChurchCrossV", bayMid - 3.22, 3.04, 0.58, 0.08, 0.54, 0.04, crossLook)
	Dress.box(F, "ChurchCrossH", bayMid - 3.22, 3.13, 0.58, 0.36, 0.08, 0.04, crossLook)

	-- 1층 깊이감 있는 매입 교회 현관 + 좌측 '정하어린이 영어도서관' + 우측 보조문·우편함·144 번호판·화분
	recessedEntry(F, bayMid + 0.15, 0.12, 2.45, 2.38, {
		frame = CHARCOAL,
		portalLook = darkEntry,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
	})
	fitSignCanvas(
		Dress.sign(F, bayMid - 1.85, 2.02, 0.24, 1.55, 0.62, rgb(232, 228, 220), {
			{
				text = "정하어린이\n영어도서관",
				color = rgb(44, 96, 72),
				sx = 0.92,
				sy = 0.84,
			},
		}, { lit = false }),
		116
	)
	Dress.box(
		F,
		"SideDoor144",
		bayMid + 2.35,
		1.15,
		0.14,
		0.92,
		2.15,
		0.06,
		{ color = rgb(196, 198, 200), material = METAL }
	)
	addrPlate(F, bayMid + 3.45, 1.65, "144", 0.22)
	utilityCluster(F, bayMid + 3.45, 3.2, 0.06)
	for _, pu in { bayMid - 1.65, bayMid - 1.15, bayMid + 3.15 } do
		pottedPlant(
			F,
			pu,
			0,
			0.56,
			0.34,
			0.32,
			V(0.46, 0.48, 0.46),
			WHITE,
			rgb(64, 108, 48),
			"pot_plant"
		)
	end
	-- 동측 교차로 향하는 벽(E_junc, p4_junction_a B 실측): 노출콘크리트 줄눈·폼타이 + 북측 좁은 세로 유리창 + 하단 연회색 배너!
	local he = E_junc.width / 2
	weldedWallSeams(
		E_junc,
		"EastConcreteSeamsH",
		-he + 0.15,
		he - 0.15,
		0.4,
		TOP - 0.1,
		1.15,
		0.02,
		seamCol,
		false
	)
	weldedWallSeams(
		E_junc,
		"EastConcreteSeamsV",
		-he + 0.15,
		he - 0.15,
		0.2,
		TOP - 0.1,
		1.80,
		0.02,
		seamCol,
		true
	)
	local eTies: { BasePart } = {}
	for _, tv in { 1.0, 2.15, 3.3, 4.45, 5.6, 6.75 } do
		local tu = -he + 0.55
		while tu < he - 0.35 do
			table.insert(
				eTies,
				Dress.box(E_junc, "EastTieHole", tu, tv, 0.028, 0.07, 0.07, 0.02, tieLook)
			)
			tu += 0.90
		end
	end
	if #eTies >= 2 then
		local etm = Dress.weld(eTies, "EastConcreteTieHoles", tieLook)
		etm.CanCollide = false
		etm.CastShadow = false
		etm.Parent = E_junc.parent
	end
	detailWin(E_junc, he - 1.15, 4.35, 1.05, 5.40, {
		frame = INK,
		glass = rgb(28, 44, 54),
		cols = 1,
		rows = 3,
		w = 0.04,
		stain = false,
	})
	Dress.sign(E_junc, he - 4.25, 1.12, 0.12, 4.65, 1.15, rgb(212, 214, 216), {
		{
			text = "<b>우리가 웃을 수 있는 이유!</b>",
			color = rgb(46, 50, 56),
			sx = 0.92,
			sy = 0.78,
			thick = 0.024,
		},
	}, { lit = false })
	downspout(F, h - 0.20, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 2, CHARCOAL, E_junc, b.back)
end

-- =============================================================================
-- 10. 강남1길 150: 코너 안동골프(동·북 교차로면 검정 골강판 rgb 34,34,40 + 0.4m 세로 리브 + 경사 평지붕 + 2분할 하늘/꽃 창필름 + '안동골프' + 빨간 어닝, 서쪽 8길 긴 면만 크림 패널·흰 창·갈색 아치 차양!)
-- 근거: AUDIT.md Part 4 + p4_junction_a(TR/TL) + p4_junction_c(TL) + PAIRS/Gangnam1East__강남1길_150.jpg
-- =============================================================================
Gangnam1East["강남1길 150"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = b.front
	local N_st = faceToward(b, V(0, 0, -1)) -- 북(강남1길, 8.1m, -u = 동쪽 교차로!)
	local E_junc = faceToward(b, V(1, 0, 0)) -- 동(충효로/코스터(405,95) 정면, 12.4m!)
	local h, TOP, TOP_E = b.W / 2, 3.65, 4.75
	local panel: Dress.Look = { color = rgb(166, 168, 158), family = "metal_panel" }
	local seamLook: Dress.Look = { color = rgb(120, 124, 116), family = "metal_panel" }
	local blackSteel: Dress.Look = { color = rgb(34, 34, 40), material = METAL }
	local blackRib: Dress.Look = { color = rgb(22, 22, 26), material = METAL }
	local blockBase: Dress.Look = { color = rgb(142, 144, 146), material = CONCRETE }
	local trim: Dress.Look = { color = rgb(36, 38, 42), material = METAL }

	-- 본체(F 쪽은 크림 패널 유지, 동쪽 E_junc 4.75m -> 서쪽 F 3.65m 로 완만히 낮아지는 검정 경사 평지붕!)
	Dress.mass(F, "PanelBody", -h, h, 0, TOP, 0, b.D, panel)
	local slopeRoof = Instance.new("WedgePart")
	slopeRoof.Name = "SlopeRoofMass"
	slopeRoof.Anchored = true
	slopeRoof.CanCollide = true
	slopeRoof.CanTouch = false
	slopeRoof.Size = V(b.W, TOP_E - TOP, b.D) * SPM
	-- WedgePart +Z(높은 변) -> F 기준 -Z(E_junc) 매핑 위해 Y 180° 회전!
	slopeRoof.CFrame = F.cf
		* CFrame.new(V(0, (TOP + TOP_E) * 0.5, -b.D * 0.5) * SPM)
		* CFrame.Angles(0, math.pi, 0)
	slopeRoof.Color = blackSteel.color
	slopeRoof.Material = METAL
	slopeRoof.Parent = F.parent
	Dress.box(F, "RoofFasciaF", 0, TOP + 0.08, 0.04, b.W + 0.12, 0.16, 0.12, trim)

	-- [서쪽 긴 면 F — 강남8길] 크림 패널 + 세로 줄눈 + 흰 창 2개 + 자갈색 곡면 차양 + 암회색 보도블록(기존 100% 보존!)
	weldedWallSeams(
		F,
		"PanelSeamsV",
		-h + 0.2,
		h - 0.2,
		0.05,
		TOP - 0.05,
		1.02,
		0.02,
		seamLook,
		true
	)
	local baseStain = Dress.box(
		F,
		"PanelWeatherBand",
		0,
		0.34,
		0.025,
		b.W - 0.08,
		0.62,
		0.014,
		{ color = rgb(104, 102, 96), material = CONCRETE }
	)
	baseStain.Transparency = 0.56
	baseStain.CastShadow = false
	Dress.box(
		F,
		"SteelDoorFrame",
		-1.45,
		1.06,
		0.08,
		1.24,
		2.12,
		0.10,
		{ color = STEEL, material = METAL }
	)
	Dress.box(
		F,
		"SteelDoor",
		-1.45,
		1.04,
		0.11,
		1.12,
		2.04,
		0.06,
		{ color = rgb(138, 140, 144), material = METAL }
	)
	Dress.box(
		F,
		"DoorKnob",
		-1.04,
		1.02,
		0.16,
		0.08,
		0.08,
		0.08,
		{ color = STAINLESS, material = METAL }
	)
	curvedAwning(F, -1.45, 2.52, 2.95, 0.86, 0.42, rgb(86, 54, 68), OFF_WHITE, 0.04)
	detailWin(
		F,
		-4.15,
		1.88,
		1.56,
		1.12,
		{ frame = WHITE, glass = rgb(54, 68, 74), cols = 2, innerSash = true }
	)
	detailWin(
		F,
		3.55,
		1.88,
		1.62,
		1.12,
		{ frame = WHITE, glass = rgb(54, 68, 74), cols = 2, innerSash = true }
	)
	Dress.box(
		F,
		"RightSteelDoor",
		h - 0.52,
		1.04,
		0.10,
		0.92,
		2.04,
		0.06,
		{ color = rgb(138, 140, 144), material = METAL }
	)
	cctvCam(F, h - 0.75, 3.18, 0.06)
	downspout(F, -h + 0.18, 0.06, TOP, 0.05, INK)
	downspout(F, 0.38, 0.06, TOP, 0.05, INK)
	julietRail(F, 3.85, 0.04, 1.95, 1.05, rgb(134, 52, 38), 0.28, "LeanRack", true)
	forecourt(F, -h, h, 2.35, {
		kind = "dark_paver",
		topY = 0.12,
		stallPitch = 3.2,
		kerb = true,
		grassJoints = true,
	})

	-- [북쪽 도로면 N_st — 강남1길] 검정 골강판(상부 경사 삼각 외장 + 0.4m 리브 밀착!) + 회색 블록 기단 + 2분할 대형 하늘/꽃 창필름 + 150 번호판
	local hn = N_st.width * 0.5
	Dress.box(N_st, "NorthBlackClad", 0, TOP * 0.5, 0.03, N_st.width + 0.06, TOP, 0.06, blackSteel)
	local northSlopeClad = Instance.new("WedgePart")
	northSlopeClad.Name = "NorthSlopeClad"
	northSlopeClad.Anchored = true
	northSlopeClad.CanCollide = false
	northSlopeClad.CanTouch = false
	northSlopeClad.Size = V(0.06, TOP_E - TOP, N_st.width + 0.06) * SPM
	northSlopeClad.CFrame = N_st.cf
		* CFrame.new(V(0, (TOP + TOP_E) * 0.5, 0.03) * SPM)
		* CFrame.Angles(0, -math.pi / 2, 0)
	northSlopeClad.Color = blackSteel.color
	northSlopeClad.Material = METAL
	northSlopeClad.Parent = N_st.parent
	Dress.box(N_st, "NorthBlockBase", 0, 0.16, 0.06, N_st.width + 0.08, 0.32, 0.08, blockBase)
	local nRibs: { BasePart } = {}
	local filmU0, filmU1 = -hn + 0.72, -hn + 4.12
	local ru = -hn + 0.20
	while ru <= hn - 0.18 do
		local vTopAtU = TOP_E - ((ru + hn) / N_st.width) * (TOP_E - TOP)
		if ru > filmU0 - 0.06 and ru < filmU1 + 0.06 then
			if vTopAtU - 3.92 > 0.15 then
				table.insert(
					nRibs,
					Dress.box(
						N_st,
						"NRibTop",
						ru,
						(3.92 + vTopAtU) * 0.5,
						0.072,
						0.028,
						vTopAtU - 3.92,
						0.028,
						blackRib
					)
				)
			end
		else
			table.insert(
				nRibs,
				Dress.box(
					N_st,
					"NRib",
					ru,
					(0.32 + vTopAtU) * 0.5,
					0.072,
					0.028,
					vTopAtU - 0.32,
					0.028,
					blackRib
				)
			)
		end
		ru += 0.40
	end
	if #nRibs >= 2 then
		local nrm = Dress.weld(nRibs, "NorthSteelRibs", blackRib)
		nrm.CanCollide = false
		nrm.CastShadow = false
		nrm.Parent = N_st.parent
	end
	-- 대형 2분할 창 필름(3.4×3.55m: 좌=연하늘·흰 구름·갈색 들판·연두 띠, 우=진녹색 골프·노란 꽃·파란 코너) + 150 번호판
	local filmMid = (filmU0 + filmU1) * 0.5
	Dress.box(N_st, "FilmFrame", filmMid, 2.12, 0.08, 3.48, 3.60, 0.06, trim)
	local leftU, rightU = filmU0 + 0.84, filmU1 - 0.84
	-- 좌측 패널: 연하늘 + 흰 구름 + 갈색 들판 + 연두 띠
	Dress.box(
		N_st,
		"FilmSky",
		leftU,
		2.52,
		0.116,
		1.62,
		2.70,
		0.014,
		{ color = rgb(146, 198, 214), material = SMOOTH }
	)
	Dress.box(
		N_st,
		"FilmCloud1",
		leftU - 0.16,
		1.56,
		0.126,
		1.28,
		0.46,
		0.012,
		{ color = WHITE, material = SMOOTH }
	)
	Dress.box(
		N_st,
		"FilmCloud2",
		leftU + 0.18,
		1.84,
		0.126,
		0.82,
		0.36,
		0.012,
		{ color = rgb(238, 244, 248), material = SMOOTH }
	)
	Dress.box(
		N_st,
		"FilmGrassStrip",
		leftU,
		1.18,
		0.124,
		1.62,
		0.30,
		0.014,
		{ color = rgb(148, 162, 62), material = SMOOTH }
	)
	Dress.box(
		N_st,
		"FilmBrownField",
		leftU,
		0.70,
		0.124,
		1.62,
		0.68,
		0.014,
		{ color = rgb(88, 64, 42), material = SMOOTH }
	)
	-- 우측 패널: 진녹색 필드 + 상단 연두·노란 꽃 장식 + 하단 파란 코너
	Dress.box(
		N_st,
		"FilmGreenBg",
		rightU,
		2.12,
		0.116,
		1.62,
		3.50,
		0.014,
		{ color = rgb(36, 102, 54), material = SMOOTH }
	)
	Dress.box(
		N_st,
		"FilmMeadowTop",
		rightU,
		3.42,
		0.124,
		1.62,
		0.88,
		0.014,
		{ color = rgb(126, 174, 64), material = SMOOTH }
	)
	for _, fl in
		{ { -0.42, 3.48 }, { 0.08, 3.32 }, { 0.44, 3.52 }, { -0.22, 1.42 }, { 0.24, 1.12 } }
	do
		Dress.box(
			N_st,
			"FilmYellowFlower",
			rightU + fl[1],
			fl[2],
			0.132,
			0.24,
			0.22,
			0.012,
			{ color = rgb(238, 212, 56), material = SMOOTH }
		)
	end
	Dress.box(
		N_st,
		"FilmBlueCorner",
		rightU + 0.36,
		0.76,
		0.126,
		0.86,
		0.72,
		0.014,
		{ color = rgb(128, 194, 224), material = SMOOTH }
	)
	Dress.box(N_st, "FilmDivider", filmMid, 2.12, 0.126, 0.06, 3.56, 0.04, trim)
	addrPlate(N_st, -hn + 0.38, 2.15, "150", 0.12)

	-- [동쪽 정면 E_junc — 충효로/코스터(405,95)] 검정 골강판(4.75m, 0.4m 리브) + 회색 블록 기단 + 밝은 '안동골프' + 빨간 어닝!
	local he = E_junc.width * 0.5
	Dress.box(
		E_junc,
		"EastBlackClad",
		0,
		TOP_E * 0.5,
		0.03,
		E_junc.width + 0.06,
		TOP_E,
		0.06,
		blackSteel
	)
	Dress.box(E_junc, "EastBlockBase", 0, 0.16, 0.06, E_junc.width + 0.08, 0.32, 0.08, blockBase)
	local eRibs: { BasePart } = {}
	local eru = -he + 0.20
	while eru <= he - 0.18 do
		if math.abs(eru) < he - 1.2 then
			table.insert(
				eRibs,
				Dress.box(E_junc, "ERibTop", eru, 3.68, 0.072, 0.028, 2.08, 0.028, blackRib)
			)
		else
			table.insert(
				eRibs,
				Dress.box(E_junc, "ERib", eru, 2.52, 0.072, 0.028, TOP_E - 0.36, 0.028, blackRib)
			)
		end
		eru += 0.40
	end
	if #eRibs >= 2 then
		local erm = Dress.weld(eRibs, "EastSteelRibs", blackRib)
		erm.CanCollide = false
		erm.CastShadow = false
		erm.Parent = E_junc.parent
	end
	glazing(E_junc, -he + 1.15, he - 1.15, 0.32, 2.58, 5, INK, rgb(42, 62, 56), true, 0.08)
	ribbedAwning(E_junc, 1.45, 2.66, 3.60, 0.72, 0.34, rgb(186, 36, 46), { wOff = 0.08 })
	Dress.sign(E_junc, 0.35, 3.66, 0.16, 7.60, 1.10, rgb(28, 30, 36), {
		{
			text = "<b>안동골프</b>",
			color = rgb(216, 246, 255),
			sx = 0.92,
			sy = 0.88,
			stroke = rgb(44, 152, 206),
			thick = 0.036,
		},
	}, { lit = true })
	dressSideWalls(b, TOP, 1, WHITE, N_st, E_junc)
end

-- =============================================================================
-- 11. 강남1길 133-3: 2층 백색 벽돌 상가 'Seafood Restaurant 바다'(돌출 2층 + 처마 홈통 띠 + 전구 달린 긴 회색 어닝 2기 + 타원 간판)
-- 근거: PAIRS/Gangnam1East__강남1길_133-3.jpg (fEFyMY4eNuV4XvrDtWXgrA:283°)
-- =============================================================================
Gangnam1East["강남1길 133-3"] = function(model: Model)
	local whiteTile: Dress.Look = { color = rgb(206, 204, 200), family = "tile_small" }
	local grayBrick: Dress.Look = { color = rgb(142, 142, 144), family = "tile_small" }
	local darkPlinth: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -1.8, 3.55, whiteTile)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 6.85

	-- 하단 검정 기단 + 1/2층 사이 회색 벽돌 돌출 띠 + 앞쪽으로 0.26m 돌출된 2층 백색 벽돌 + 굵은 처마 물받이 홈통 띠(AUDIT 133-3!)
	Dress.box(F, "DarkPlinth", 0, 0.22, 0.16, b.W + 0.08, 0.44, 0.14, darkPlinth)
	Dress.box(F, "MidBrickLedge", 0, 3.62, 0.20, b.W + 0.16, 0.24, 0.34, grayBrick)
	Dress.mass(F, "Upper2F", -h + 0.18, h - 0.18, 3.65, TOP, -0.26, b.D, whiteTile)
	Dress.box(F, "GutterBand2F", 0, TOP + 0.16, 0.34, b.W + 0.06, 0.32, 0.36, roofDark)
	Dress.box(
		F,
		"RoofCoping2F",
		0,
		TOP + 0.36,
		-b.D / 2 + 0.12,
		b.W + 0.04,
		0.14,
		b.D + 0.36,
		roofDark
	)
	-- 좌측 2층 테라스 철골 캐노피
	Dress.box(F, "TerraceCanopy", -h + 1.65, 5.95, 0.22, 3.15, 0.12, 1.05, roofDark)
	Dress.box(F, "TerracePost", -h + 0.42, 4.78, 0.48, 0.10, 2.34, 0.10, roofDark)

	frontShopWall(
		F,
		h,
		3.55,
		hasShop,
		r0,
		r1,
		door,
		-3.35,
		h - 0.35,
		0.40,
		2.46,
		whiteTile,
		CHARCOAL,
		rgb(46, 54, 62)
	)
	dressShopDoor(F, door, 0.14)

	-- 좌측(-u) 회색 벽돌 외장 구간 + 흰 셔터 해치창 + 검정 벤치 + 실외기
	local leftW = -3.45 - -h
	Dress.box(F, "LeftGrayWing", -h + leftW / 2, 1.45, 0.16, leftW, 2.15, 0.08, grayBrick)
	Dress.box(
		F,
		"LeftHatchFrame",
		-h + 1.55,
		1.48,
		0.21,
		1.85,
		1.15,
		0.08,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.box(
		F,
		"LeftHatchLeaf",
		-h + 1.55,
		1.48,
		0.24,
		1.72,
		1.02,
		0.05,
		{ color = OFF_WHITE, material = METAL }
	)
	Dress.box(
		F,
		"LeftBench",
		-h + 1.65,
		0.44,
		0.46,
		1.45,
		0.07,
		0.40,
		{ color = INK, material = METAL }
	)

	-- 전구 줄이 달린 긴 암회색 리브 어닝 2기(AUDIT 133-3: two long grey awnings with bulbs!) + 진짜 타원형 간판 'Seafood Restaurant 바다'
	ribbedAwning(F, -1.45, 2.66, 3.85, 0.78, 0.36, rgb(58, 56, 62), { bulbs = true, wOff = 0.14 })
	ribbedAwning(F, 3.15, 2.66, 4.55, 0.78, 0.36, rgb(58, 56, 62), { bulbs = true, wOff = 0.14 })
	local ovU, ovV, ovW, ovH = -1.55, 3.24, 2.15, 0.84
	Dress.box(
		F,
		"OvalRimMid",
		ovU,
		ovV,
		0.24,
		ovW,
		ovH + 0.12,
		0.12,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.box(
		F,
		"OvalFaceMid",
		ovU,
		ovV,
		0.27,
		ovW,
		ovH,
		0.08,
		{ color = rgb(240, 238, 234), material = SMOOTH }
	)
	for _, s in { -1, 1 } do
		local rimCap = Dress.box(
			F,
			"OvalRimCap",
			ovU + s * ovW * 0.5,
			ovV,
			0.24,
			0.12,
			ovH + 0.12,
			ovH + 0.12,
			{ color = CHARCOAL, material = METAL }
		)
		rimCap.Shape = Enum.PartType.Cylinder
		rimCap.CFrame = F.cf
			* CFrame.new(V(ovU + s * ovW * 0.5, ovV, 0.24) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		local faceCap = Dress.box(
			F,
			"OvalFaceCap",
			ovU + s * ovW * 0.5,
			ovV,
			0.27,
			0.08,
			ovH,
			ovH,
			{ color = rgb(240, 238, 234), material = SMOOTH }
		)
		faceCap.Shape = Enum.PartType.Cylinder
		faceCap.CFrame = F.cf
			* CFrame.new(V(ovU + s * ovW * 0.5, ovV, 0.27) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
	end
	fitSignCanvas(
		Dress.sign(F, ovU, ovV, 0.33, ovW + ovH * 0.55, ovH - 0.08, nil, {
			{
				text = "Seafood\nRestaurant",
				color = rgb(72, 74, 80),
				x = 0.24,
				sx = 0.38,
				sy = 0.60,
			},
			{ text = "바다", color = INK, x = 0.68, sx = 0.50, sy = 0.84, thick = 0.035 },
		}, { lit = true }),
		124
	)
	-- 돌출 2층 정면(w=+0.26) 창 + 상부 암회색 차양 + 중앙 회색 벽돌 패널
	Dress.box(F, "UpperGrayCenter", 0, 5.15, 0.28, 2.25, 1.55, 0.08, grayBrick)
	for _, u in { -2.2, 2.2 } do
		detailWin(
			F,
			u,
			5.12,
			2.15,
			1.28,
			{ frame = CHARCOAL, glass = rgb(54, 70, 82), cols = 2, w = 0.26, innerSash = true }
		)
		Dress.box(F, "WinHood2F", u, 5.92, 0.44, 2.35, 0.12, 0.42, roofDark)
	end
	addrPlate(F, -3.52, 2.12, "133-3", 0.22)
	downspout(F, h - 0.16, 0.08, TOP, 0.28, CHARCOAL)
	dressSideWalls(b, TOP, 2, CHARCOAL, b.back)
end

-- =============================================================================
-- 12. 강남1길 133-4: 33.7m 대형 2층 코너 상가 '일곡빌딩' (전폭 bb·q CHICKEN & BEER + 넓은 흰 프레임 2층 창 + 황금 루버 + 유리 음식 컬러 도트)
-- 근거: PAIRS/Gangnam1East__강남1길_133-4.jpg (d3QnQrYAnG:109°)
-- =============================================================================
Gangnam1East["강남1길 133-4"] = function(model: Model)
	local darkBase: Dress.Look = { color = rgb(44, 46, 52), family = "slate_stone" }
	local upperGray: Dress.Look = { color = rgb(138, 140, 144), family = "granite_panel" }
	local oliveLouver: Dress.Look = { color = rgb(192, 174, 48), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 8.4, 3.6, darkBase)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, hr, TOP = b.W / 2, R.width / 2, 7.65

	Dress.mass(F, "Upper2F", -h, h, 3.6, TOP, 0, b.D, upperGray)
	Dress.parapet(b, TOP, 0.45, upperGray, rgb(58, 60, 66))
	-- 옥상 중앙 펜트하우스 + 5단 황금 가로 루버 스크린(1파트씩 용접)
	Dress.mass(
		F,
		"RoofMonitor",
		-h * 0.65,
		h * 0.65,
		TOP + 0.35,
		TOP + 1.95,
		1.8,
		b.D - 1.8,
		darkBase
	)
	for _, rf in { F, R } do
		local pieces: { BasePart } = {}
		for i = 0, 4 do
			table.insert(
				pieces,
				Dress.box(
					rf,
					"Luv",
					0,
					TOP + 0.16 + i * 0.30,
					0.16,
					rf.width + 0.12,
					0.09,
					0.12,
					oliveLouver
				)
			)
		end
		local luv = Dress.weld(pieces, "GoldLouverScreen", oliveLouver)
		luv.CanCollide = false
		luv.Parent = rf.parent
	end

	frontShopWall(
		F,
		h,
		3.6,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.6,
		h - 0.6,
		0.14,
		2.55,
		darkBase,
		INK,
		rgb(44, 54, 62)
	)
	dressShopDoor(F, door, 0.14)

	-- 좌측 '일곡빌딩' 매입 로비 출입구 + 은색 입체 글씨
	recessedEntry(F, -h + 4.8, 0.10, 2.25, 2.48, {
		frame = CHARCOAL,
		portalLook = darkBase,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
		plateNum = "133-4",
		plateSide = -1,
	})
	fitSignCanvas(
		Dress.sign(F, -h + 4.8, 3.06, 0.24, 3.2, 0.56, nil, {
			{ text = "일곡빌딩", color = rgb(208, 210, 214), sy = 0.72, thick = 0.02 },
		}, { lit = false }),
		96
	)

	-- 우측 bb·q CHICKEN & BEER: 띠 전폭(12.6m) 꽉 채운 0.55–0.65m 실높이 대형 글씨(AUDIT.md Part 4!) + 유리창 음식 사진 컬러 도트
	Dress.box(
		F,
		"BBQBandF",
		8.4,
		3.10,
		0.20,
		12.8,
		0.98,
		0.14,
		{ color = rgb(34, 36, 42), material = METAL }
	)
	fitSignCanvas(
		Dress.sign(F, 3.45, 3.10, 0.29, 2.55, 0.82, rgb(206, 44, 50), {
			{ text = "<b>bb·q</b>", color = WHITE, sx = 0.92, sy = 0.90, thick = 0.036 },
		}, { lit = true }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, 9.75, 3.10, 0.29, 9.80, 0.90, nil, {
			{ text = "CHICKEN & BEER", color = WHITE, sx = 0.96, sy = 0.92, thick = 0.036 },
		}, { lit = true }),
		128,
		{ noRichText = true }
	)
	fitSignCanvas(
		Dress.blade(F, h - 0.08, 3.10, 0.72, 0.72, rgb(206, 44, 50), {
			{ text = "<b>bb·q</b>", color = WHITE, sx = 0.88, sy = 0.82 },
		}),
		116
	)
	-- 1층 유리 필름 음식 사진 컬러 도트(출입문 door=8.4 양옆 비간섭, 로고·전화 0건!)
	local foodDots = {
		{ u = 3.2, col = rgb(216, 142, 48) },
		{ u = 4.6, col = rgb(198, 56, 44) },
		{ u = 6.0, col = rgb(232, 186, 86) },
		{ u = 10.6, col = rgb(208, 128, 46) },
		{ u = 12.1, col = rgb(186, 52, 48) },
		{ u = 13.6, col = rgb(104, 152, 74) },
	}
	for _, fd in foodDots do
		local rim = Dress.box(
			F,
			"FoodDotRim",
			fd.u,
			1.04,
			0.19,
			0.016,
			0.66,
			0.66,
			{ color = OFF_WHITE, material = SMOOTH }
		)
		rim.Shape = Enum.PartType.Cylinder
		rim.CFrame = F.cf * CFrame.new(V(fd.u, 1.04, 0.19) * SPM) * CFrame.Angles(0, math.pi / 2, 0)
		local dot = Dress.box(
			F,
			"FoodDot",
			fd.u,
			1.04,
			0.202,
			0.014,
			0.54,
			0.54,
			{ color = fd.col, material = SMOOTH }
		)
		dot.Shape = Enum.PartType.Cylinder
		dot.CFrame = F.cf
			* CFrame.new(V(fd.u, 1.04, 0.202) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
	end
	fitSignCanvas(
		Dress.sign(F, 4.9, 0.52, 0.22, 4.4, 0.42, rgb(42, 46, 52), {
			{ text = "Best of the Best Quality", color = rgb(232, 224, 198), sy = 0.62 },
		}, { lit = false }),
		96
	)

	-- 2층 넓은 흰 프레임 리본 창(AUDIT 133-4: white windows with wide frames!) + 우측 코너면(R) 전폭 bb·q + 바바복싱
	local wideWhite = rgb(224, 226, 228)
	for _, u in { -10.8, -1.0, 9.2 } do
		detailWin(F, u, 5.45, 8.65, 1.92, {
			frame = wideWhite,
			frameThick = 0.16,
			glass = rgb(62, 84, 98),
			cols = 5,
			hopper = true,
		})
	end
	Dress.sign(F, 12.1, 5.82, 0.24, 2.25, 0.52, rgb(232, 230, 220), {
		{ text = "수강문의", color = rgb(44, 54, 72), sy = 0.66 },
	}, { lit = false })
	glazing(R, -hr + 0.5, hr - 0.5, 0.14, 2.55, 4, INK, rgb(44, 54, 62), true, 0.14)
	ribbedAwning(R, 0, 2.52, R.width - 1.2, 0.72, 0.30, rgb(28, 30, 34), { wOff = 0.14 })
	Dress.box(
		R,
		"BBQBandR",
		0,
		3.10,
		0.20,
		R.width - 0.4,
		0.98,
		0.14,
		{ color = rgb(34, 36, 42), material = METAL }
	)
	fitSignCanvas(
		Dress.sign(R, -hr + 1.65, 3.10, 0.29, 2.45, 0.82, rgb(206, 44, 50), {
			{ text = "<b>bb·q</b>", color = WHITE, sx = 0.92, sy = 0.90, thick = 0.036 },
		}, { lit = true }),
		116
	)
	fitSignCanvas(
		Dress.sign(R, 1.35, 3.10, 0.29, R.width - 3.6, 0.90, nil, {
			{ text = "CHICKEN & BEER", color = WHITE, sx = 0.96, sy = 0.92, thick = 0.036 },
		}, { lit = true }),
		128,
		{ noRichText = true }
	)
	detailWin(R, 0, 5.15, R.width - 1.6, 1.85, {
		frame = wideWhite,
		frameThick = 0.16,
		glass = rgb(62, 84, 98),
		cols = 4,
		hopper = true,
	})
	-- AUDIT.md Part 4 & p4_133_4 R: 파란 판 제거! 단일 투명 4.6m Dress.sign(224m 코스터 가독!) 위 '바·바·복'(파랑) + '싱'(빨강) + 기하 글러브 마크
	Dress.sign(R, -0.52, 6.82, 0.22, 4.60, 0.98, nil, {
		{
			text = "<b>바</b>",
			color = rgb(36, 74, 158),
			x = 0.125,
			sx = 0.24,
			sy = 0.92,
			stroke = WHITE,
			thick = 0.032,
		},
		{
			text = "<b>바</b>",
			color = rgb(36, 74, 158),
			x = 0.375,
			sx = 0.24,
			sy = 0.92,
			stroke = WHITE,
			thick = 0.032,
		},
		{
			text = "<b>복</b>",
			color = rgb(36, 74, 158),
			x = 0.625,
			sx = 0.24,
			sy = 0.92,
			stroke = WHITE,
			thick = 0.032,
		},
		{
			text = "<b>싱</b>",
			color = rgb(204, 42, 46),
			x = 0.875,
			sx = 0.24,
			sy = 0.92,
			stroke = WHITE,
			thick = 0.032,
		},
	}, { lit = true })
	-- 우측 소형 적·청 기하 글러브 액센트(상표 로고 아님)
	Dress.box(
		R,
		"BoxingAccentL",
		2.28,
		6.84,
		0.20,
		0.42,
		0.48,
		0.06,
		{ color = rgb(204, 42, 46), material = SMOOTH }
	)
	Dress.box(
		R,
		"BoxingAccentR",
		2.74,
		6.84,
		0.20,
		0.42,
		0.48,
		0.06,
		{ color = rgb(36, 74, 158), material = SMOOTH }
	)
	-- 교차로(405,95) 향하는 대형 수직 검정 돌출 간판('bb·q CHICKEN & BEER TAKE OUT', BBQBandR 상단 3.59 위로 +26cm 이격!)
	fitSignCanvas(
		Dress.blade(R, hr - 0.14, 5.65, 0.85, 3.60, rgb(28, 30, 34), {
			{
				text = "bb·q\nCHICKEN\n& BEER",
				color = WHITE,
				y = 0.40,
				sx = 0.90,
				sy = 0.64,
				thick = 0.028,
			},
			{
				text = "TAKE\nOUT",
				color = rgb(216, 48, 52),
				y = 0.84,
				sx = 0.88,
				sy = 0.26,
				thick = 0.024,
			},
		}),
		128,
		{ noRichText = true }
	)
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 2, wideWhite, R, b.back)
end

-- =============================================================================
-- 13. 강남1길 133-5: 단층 숯불구이 식당 '이태백 숯불구이'(개방 세로 살 옥상 스크린 + 대형 흰·적 붓글씨 + 목재 트렐리스 전면 + 녹색 잔디 띠)
-- 근거: PAIRS/Gangnam1East__강남1길_133-5.jpg (d3QnQrYAnG:289°)
-- =============================================================================
Gangnam1East["강남1길 133-5"] = function(model: Model)
	local darkWall: Dress.Look = { color = rgb(50, 46, 44), family = "metal_panel" }
	local wood: Dress.Look = { color = rgb(134, 82, 48), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, -0.6, 3.4, darkWall)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.55

	Dress.parapet(b, TOP, 0.35, darkWall, rgb(42, 42, 46))
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		h - 0.35,
		0.16,
		2.46,
		darkWall,
		rgb(86, 54, 36),
		rgb(52, 54, 52)
	)
	dressShopDoor(F, door, 0.14)

	-- 옥상 개방 세로 살 스크린(뒤 하늘 투과! AUDIT 133-5!) + 대형 흰·빨간 붓글씨 '이태백 숯불구이'
	julietRail(F, 0, TOP + 0.34, b.W - 0.16, 1.85, rgb(42, 46, 50), 0.14, "RoofLattice")
	fitSignCanvas(
		Dress.sign(F, -2.55, TOP + 1.82, 0.26, 2.05, 0.40, nil, {
			{
				text = "착한돼지",
				color = rgb(240, 232, 206),
				sy = 0.78,
				thick = 0.025,
				stroke = INK,
			},
		}, { lit = false }),
		96
	)
	fitSignCanvas(
		Dress.sign(F, -2.15, TOP + 1.12, 0.28, 4.15, 1.24, nil, {
			{ text = "이태백", color = WHITE, sy = 0.90, thick = 0.048, stroke = INK },
		}, { lit = true }),
		132
	)
	-- 붉은 '숯불' 붓글씨 배지 + 흰 대형 '구이'
	fitSignCanvas(
		Dress.sign(F, 0.55, TOP + 1.14, 0.30, 1.65, 1.38, rgb(196, 32, 28), {
			{ text = "숯불", color = rgb(252, 224, 68), sy = 0.84, thick = 0.035 },
		}, { lit = true }),
		132
	)
	fitSignCanvas(
		Dress.sign(F, 2.68, TOP + 1.12, 0.28, 2.75, 1.24, nil, {
			{ text = "구이", color = WHITE, sy = 0.90, thick = 0.048, stroke = INK },
		}, { lit = true }),
		132
	)

	-- 목재 트렐리스 전면(기둥 + 상부 처마 + 양옆 목재 격자 난간 — AUDIT 133-5: timber trellis front!)
	Dress.box(F, "WoodCanopy", 0, 2.68, 0.44, b.W + 0.16, 0.22, 0.92, wood)
	for _, pu in { -h + 0.24, door - 1.08, door + 1.08, h - 0.24 } do
		Dress.box(F, "TrellisPost", pu, 1.34, 0.64, 0.14, 2.68, 0.14, wood, true)
	end
	fitSignCanvas(
		Dress.sign(F, door, 2.56, 0.92, 2.65, 0.44, rgb(174, 34, 40), {
			{ text = "LA갈비 · 돼지갈비", color = WHITE, sy = 0.76, thick = 0.025 },
		}, { lit = false }),
		100
	)
	fitSignCanvas(
		Dress.sign(F, h - 0.32, 1.52, 0.72, 0.56, 1.95, rgb(156, 46, 46), {
			{ text = "이\n태\n백\n숯\n불\n구\n이", color = rgb(248, 226, 168), sy = 0.88 },
		}, { lit = false }),
		160
	)
	if door - 1.15 - (-h + 0.35) > 0.6 then
		local lm = (-h + 0.35 + door - 1.15) * 0.5
		local lw = (door - 1.15) - (-h + 0.35)
		julietRail(F, lm, 0.04, lw, 0.96, rgb(126, 76, 44), 0.62, "PorchTrellisL")
		julietRail(F, lm, 0.04, lw, 0.96, rgb(126, 76, 44), 0.62, "PorchTrellisLH", true)
	end
	if h - 0.65 - (door + 1.15) > 0.6 then
		local rm = (door + 1.15 + h - 0.65) * 0.5
		local rw = (h - 0.65) - (door + 1.15)
		julietRail(F, rm, 0.04, rw, 0.96, rgb(126, 76, 44), 0.62, "PorchTrellisR")
		julietRail(F, rm, 0.04, rw, 0.96, rgb(126, 76, 44), 0.62, "PorchTrellisRH", true)
	end
	forecourt(F, -h, h, 1.45, { kind = "turf", topY = 0.08 })
	downspout(F, h - 0.12, 0.08, TOP, 0.12, STEEL)
	dressSideWalls(b, TOP, 1, CHARCOAL, b.back)
end

-- =============================================================================
-- 14. 강남1길 133-9: 3층 중회색 화강석 상가(좌 후니고래 + 우 분홍·흰 스캘럽 에스헤어 + 전 창 후드·검정 난간 + 줄무늬 벽돌 앞마당·낮은 담)
-- 근거: PAIRS/Gangnam1East__강남1길_133-9.jpg (El6C-G8ibLe0AzryriTy7g:289°)
-- =============================================================================
Gangnam1East["강남1길 133-9"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(124, 122, 122), family = "granite_panel" }
	local stoneDark: Dress.Look = { color = rgb(84, 84, 86), family = "granite_panel" }
	local pink: Dress.Look = { color = rgb(232, 156, 174), material = SMOOTH }
	local goldMullion = rgb(164, 138, 68)
	local towerU0 = h - 1.95
	local split = -0.65

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(74, 74, 78))
	roofGear(b, TOP, stone, (towerU0 + h) / 2)
	julietRail(F, -0.8, TOP + 0.45, b.W - 2.0, 0.88, rgb(42, 44, 48), 0.14, "RoofLattice")
	for _, pu in { -h + 0.16, towerU0 - 0.14, h - 0.14 } do
		Dress.box(F, "StonePilaster", pu, TOP / 2, 0.10, 0.34, TOP, 0.16, stoneDark)
	end

	-- 좌(-u) 후니고래(깨끗한 흰 간판 + 매입 유리·흰문)
	glazing(F, -h + 0.38, split - 0.18, 0.12, 2.38, 3, WHITE, rgb(42, 68, 102), true, 0.12)
	fitSignCanvas(
		framedSign(
			F,
			(-h + 0.30 + split - 0.08) / 2,
			2.94,
			0.22,
			(split - 0.08) - (-h + 0.30),
			0.78,
			OFF_WHITE,
			WHITE,
			{
				{ text = "후니고래", color = rgb(32, 72, 148), sy = 0.72, thick = 0.03 },
			},
			{ border = 0.04 }
		),
		116
	)

	-- 우(+u) 에스헤어: 분홍 포털 + 흰 스캘럽 밸런스 어닝(AUDIT 133-9: pink front with white scallop!) + 유리창 선명 노출
	local esMid, esW = (split + towerU0 - 0.16) / 2, (towerU0 - 0.16) - split
	Dress.box(F, "PinkPierL", split + 0.18, 1.32, 0.15, 0.34, 2.64, 0.14, pink)
	Dress.box(F, "PinkPierR", towerU0 - 0.34, 1.32, 0.15, 0.34, 2.64, 0.14, pink)
	Dress.box(F, "PinkBase", esMid, 0.24, 0.15, esW - 0.1, 0.48, 0.14, pink)
	glazing(
		F,
		split + 0.36,
		towerU0 - 0.52,
		0.48,
		2.36,
		3,
		rgb(236, 168, 184),
		rgb(56, 52, 62),
		true,
		0.16
	)
	Dress.box(
		F,
		"SalonDoor",
		esMid + 0.15,
		1.24,
		0.19,
		0.92,
		2.18,
		0.05,
		{ color = rgb(44, 38, 44), material = METAL }
	)
	fitSignCanvas(
		framedSign(F, esMid, 2.96, 0.24, esW - 0.08, 0.76, rgb(222, 146, 166), rgb(238, 168, 184), {
			{ text = "에스헤어", color = rgb(138, 32, 68), sy = 0.72, thick = 0.03 },
		}, { border = 0.04 }),
		116
	)
	ribbedAwning(F, esMid, 2.52, esW - 0.12, 0.58, 0.26, rgb(236, 162, 182), {
		scallop = WHITE,
		wOff = 0.16,
	})

	-- 2·3층 모든 창에 창문 후드 + 검정 난간(AUDIT 133-9: window hoods and black railings on every window!)
	for _, u in { -4.25, -0.95, 2.55 } do
		detailWin(F, u, 5.18, 2.15, 1.35, {
			frame = CHARCOAL,
			glass = rgb(56, 76, 84),
			cols = 2,
			innerSash = true,
			hood = rgb(36, 38, 42),
		})
		ribbedAwning(F, u, 6.02, 2.35, 0.45, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
		julietRail(F, u, 4.46, 2.25, 0.48, INK, 0.16, "WindowGuardRail")
	end
	detailWin(F, -4.0, 8.38, 2.15, 1.42, {
		frame = CHARCOAL,
		glass = rgb(56, 76, 84),
		cols = 2,
		innerSash = true,
		hood = rgb(36, 38, 42),
	})
	ribbedAwning(F, -4.0, 9.25, 2.35, 0.45, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
	julietRail(F, -4.0, 7.62, 2.25, 0.52, INK, 0.18, "WindowGuardRail")
	detailWin(F, -1.25, 8.58, 0.66, 0.78, {
		frame = CHARCOAL,
		glass = rgb(56, 76, 84),
		cols = 1,
		stain = false,
		hood = rgb(36, 38, 42),
	})
	julietRail(F, -1.25, 8.16, 0.78, 0.36, INK, 0.18, "WindowGuardRail")
	detailWin(F, 1.75, 8.38, 3.15, 1.56, {
		frame = CHARCOAL,
		glass = rgb(58, 82, 92),
		cols = 3,
		innerSash = true,
		hood = rgb(36, 38, 42),
	})
	ribbedAwning(F, 1.75, 9.32, 3.35, 0.48, 0.24, rgb(40, 42, 46), { wOff = 0.06 })
	julietRail(F, 1.75, 7.52, 3.25, 0.92, INK, 0.18, "WindowGuardRail")

	-- 우측 금색 멀리언 청유리 계단탑 + 어두운 줄무늬 벽돌 앞마당 + 좌측 낮은 경계 담장(AUDIT 133-9!)
	recessedEntry(
		F,
		(towerU0 + h) / 2,
		0.08,
		1.28,
		2.32,
		{ frame = goldMullion, portalLook = stoneDark, w = 0.12, steps = 1 }
	)
	detailWin(F, (towerU0 + h) / 2, 6.55, 1.38, 6.45, {
		frame = goldMullion,
		glass = rgb(56, 98, 142),
		cols = 1,
		rows = 4,
		stain = false,
	})
	forecourt(F, -h, h, 2.35, {
		kind = "brick",
		topY = 0.14,
		stallPitch = 2.65,
		stripeColor = rgb(62, 58, 56),
		stripePitch = 1.45,
	})
	Dress.box(
		F,
		"LowBoundaryWallL",
		-h - 0.10,
		0.38,
		1.15,
		0.20,
		0.76,
		2.30,
		{ color = rgb(186, 182, 176), material = CONCRETE },
		true
	)
	downspout(F, -h + 0.16, 0.08, TOP, 0.18, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, b.back)
end

-- =============================================================================
-- 15. 강남1길 133-11: 3층 중회색 화강석 상가(1층 옐로슈가·MAC + 전 창 후드·검정 난간 + 어두운 줄무늬 벽돌 앞마당·낮은 담)
-- 근거: PAIRS/Gangnam1East__강남1길_133-11.jpg (I3wcBAqUKVop_EBc3BM9fg:280°)
-- =============================================================================
Gangnam1East["강남1길 133-11"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local stone: Dress.Look = { color = rgb(132, 128, 128), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(36, 34, 38), family = "slate_stone" }
	local goldMullion = rgb(164, 138, 68)
	local towerU0 = h - 2.35

	Dress.mass(F, "Ground1F", -h, h, 0, 3.5, 0, b.D, darkBase)
	Dress.mass(F, "UpperBody", -h, h, 3.5, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(74, 74, 78))
	roofGear(b, TOP, stone, (towerU0 + h) / 2)
	julietRail(F, -1.0, TOP + 0.45, b.W - 2.5, 0.90, rgb(42, 44, 48), 0.14, "RoofLattice")
	Dress.box(F, "StoneCornice1F", 0, 3.54, 0.16, b.W + 0.12, 0.18, 0.24, darkBase)

	-- 1층 흑색 화강석 파사드 + 금색 프레임 쇼룸 유리 + '옐로슈가' 노란 알약배지 + 'MAC' 흰 글씨
	glazing(F, -h + 0.40, towerU0 - 0.35, 0.12, 2.42, 4, goldMullion, rgb(52, 56, 62), true, 0.14)
	fitSignCanvas(
		Dress.sign(F, -3.55, 2.98, 0.24, 2.15, 0.56, rgb(236, 206, 52), {
			{ text = "옐로슈가", color = INK, sy = 0.72, thick = 0.03 },
		}, { lit = true }),
		108
	)
	fitSignCanvas(
		Dress.sign(F, 0.65, 2.98, 0.24, 2.95, 0.74, nil, {
			{ text = "MAC", color = WHITE, sy = 0.84, thick = 0.035 },
		}, { lit = true }),
		124
	)
	fitSignCanvas(
		Dress.sign(F, 0.65, 1.56, 0.22, 1.65, 0.48, nil, {
			{ text = "MAC", color = OFF_WHITE, sy = 0.72 },
		}, { lit = false }),
		124
	)

	-- 2·3층 모든 창에 창문 후드 + 검정 난간(AUDIT 133-11: window hoods and black railings on every window!)
	for _, u in { -4.15, -1.05, 2.15 } do
		detailWin(F, u, 5.25, 2.05, 1.38, {
			frame = CHARCOAL,
			glass = rgb(54, 72, 82),
			cols = 2,
			innerSash = true,
			hood = rgb(36, 38, 42),
		})
		ribbedAwning(F, u, 6.10, 2.25, 0.44, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
		julietRail(F, u, 4.52, 2.15, 0.48, INK, 0.16, "WindowGuardRail")
	end
	detailWin(F, -3.95, 8.55, 2.25, 1.46, {
		frame = CHARCOAL,
		glass = rgb(54, 72, 82),
		cols = 2,
		innerSash = true,
		hood = rgb(36, 38, 42),
	})
	ribbedAwning(F, -3.95, 9.42, 2.45, 0.44, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
	julietRail(F, -3.95, 7.78, 2.35, 0.52, INK, 0.18, "WindowGuardRail")
	detailWin(F, -1.35, 8.72, 0.64, 0.74, {
		frame = CHARCOAL,
		glass = rgb(54, 72, 82),
		cols = 1,
		stain = false,
		hood = rgb(36, 38, 42),
	})
	julietRail(F, -1.35, 8.32, 0.76, 0.36, INK, 0.18, "WindowGuardRail")
	detailWin(F, 1.45, 8.55, 3.15, 1.58, {
		frame = CHARCOAL,
		glass = rgb(54, 72, 82),
		cols = 3,
		innerSash = true,
		hood = rgb(36, 38, 42),
	})
	ribbedAwning(F, 1.45, 9.48, 3.35, 0.46, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
	julietRail(F, 1.45, 7.66, 3.25, 0.92, INK, 0.18, "WindowGuardRail")

	-- 우측 금색 멀리언 청유리 계단탑 + 어두운 줄무늬 벽돌 앞마당 + 우측 골목 낮은 옹벽
	recessedEntry(F, (towerU0 + h) / 2, 0.08, 1.65, 2.38, {
		frame = goldMullion,
		portalLook = darkBase,
		w = 0.14,
		steps = 1,
		plateNum = "133-11",
		plateSide = -1,
	})
	detailWin(F, (towerU0 + h) / 2, 6.65, 1.72, 6.85, {
		frame = goldMullion,
		glass = rgb(52, 108, 154),
		cols = 2,
		rows = 4,
		stain = false,
	})
	forecourt(F, -h, h, 2.45, {
		kind = "brick",
		topY = 0.14,
		stallPitch = 2.7,
		stripeColor = rgb(62, 58, 56),
		stripePitch = 1.45,
	})
	Dress.box(
		F,
		"AlleyCurbWall",
		h + 0.12,
		0.42,
		1.15,
		0.22,
		0.84,
		2.35,
		{ color = rgb(196, 192, 184), material = CONCRETE },
		true
	)
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, b.back)
end

-- =============================================================================
-- 16. 강남1길 133-13: 3층 장미회색 화강석 상가 '강남노래연습장'(1층 흑색 포털 + 얇은 줄 셔터 + 전 창 후드·난간 + 줄무늬 벽돌 앞마당)
-- 근거: PAIRS/Gangnam1East__강남1길_133-13.jpg (homCX0ovCECCWZ6R6I6Htg:290°)
-- =============================================================================
Gangnam1East["강남1길 133-13"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(160, 148, 144), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(34, 32, 34), family = "slate_stone" }

	Dress.mass(F, "MainMass", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.50, stone, rgb(118, 112, 110))
	roofGear(b, TOP, stone, -3.5)

	Dress.box(F, "Portal1F", 0, 1.38, 0.12, b.W + 0.06, 2.76, 0.16, blackGranite)
	Dress.box(F, "SignLedge", 0, 2.80, 0.18, b.W + 0.10, 0.12, 0.22, stone)
	fitSignCanvas(
		Dress.sign(F, 0.35, 3.44, 0.24, b.W - 0.9, 1.04, nil, {
			{
				text = "강남노래연습장",
				color = INK,
				sy = 0.86,
				thick = 0.045,
				stroke = rgb(52, 50, 50),
			},
		}, { lit = true }),
		136
	)
	rollerShutter(F, -2.95, 0.04, 3.55, 2.34, {
		w = 0.18,
		baseColor = rgb(228, 226, 222),
		stripes = { rgb(52, 108, 178), rgb(228, 186, 48), rgb(52, 108, 178) },
	})
	Dress.box(
		F,
		"CenterCreamPanel",
		0.45,
		1.22,
		0.20,
		1.85,
		2.38,
		0.06,
		{ color = rgb(216, 212, 204), material = SMOOTH }
	)
	recessedEntry(F, 3.65, 0.06, 3.45, 2.38, {
		frame = CHARCOAL,
		portalLook = blackGranite,
		w = 0.18,
		steps = 1,
		doubleDoor = true,
	})
	fitSignCanvas(
		Dress.sign(F, 2.65, 1.35, 0.26, 0.78, 1.32, rgb(32, 48, 62), {
			{ text = "강남\n노래\n연습장", color = rgb(232, 92, 134), sy = 0.72 },
		}, { lit = false }),
		124
	)
	addrPlate(F, -h + 0.42, 2.15, "133-13", 0.24)

	-- 2·3층 반사유리 연속 리본 창 + 창문 후드 + 검정 난간(AUDIT 133-13!)
	detailWin(F, 0, 5.18, b.W - 0.85, 1.85, {
		frame = INK,
		glass = rgb(40, 54, 64),
		cols = 5,
		hopper = true,
		hood = rgb(36, 38, 42),
	})
	julietRail(F, 0, 4.24, b.W - 0.75, 0.46, INK, 0.16, "WindowGuardRail")
	detailWin(F, 0, 8.38, b.W - 1.25, 1.55, {
		frame = INK,
		glass = rgb(46, 62, 74),
		cols = 4,
		innerSash = true,
		hood = rgb(36, 38, 42),
	})
	julietRail(F, 0, 7.58, b.W - 1.15, 0.46, INK, 0.16, "WindowGuardRail")
	forecourt(F, -h, h, 1.75, {
		kind = "brick",
		topY = 0.12,
		stripeColor = rgb(62, 58, 56),
		stripePitch = 1.45,
	})
	downspout(F, -h + 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, INK, b.back)
end

-- =============================================================================
-- 17. 강남1길 133-16: 대형 안동한우전문점 '금강옥'(목재 위 큰 검은 붓글씨 + 한옥 기와 포치 + 흰 격자 피켓 창 + 좌·우 포스터 + 관목)
-- 근거: PAIRS/Gangnam1East__강남1길_133-16.jpg (I3wcBAqUKVop_EBc3BM9fg:110°)
-- =============================================================================
Gangnam1East["강남1길 133-16"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(232, 230, 224), family = "dryvit" }
	local seamLook: Dress.Look = { color = rgb(192, 190, 184), family = "dryvit" }
	local woodWall: Dress.Look = { color = rgb(146, 108, 72), family = "wood_slat" }
	local tileRoof: Dress.Look = { color = rgb(48, 50, 56), family = "roof_tile" }
	local b, hasShop, r0, r1, door = openGround(model, 2.6, 3.5, siding)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 5.45

	Dress.mass(F, "HighFrieze", -h, h, 3.5, TOP, 0, b.D, siding)
	Dress.parapet(b, TOP, 0.35, siding, rgb(58, 52, 48))
	weldedWallSeams(F, "LapSidingSeams", -h + 0.2, h - 0.2, 0.3, 3.6, 0.36, 0.15, seamLook, false)
	-- 1층 흰 피켓/격자 창호(AUDIT 133-16: white picket windows!)
	frontShopWall(
		F,
		h,
		3.5,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.8,
		h - 0.8,
		0.72,
		2.46,
		siding,
		WHITE,
		rgb(48, 60, 62)
	)
	-- 흰 세로/가로 피켓 격자살(문 구간 제외!)
	local picketLook: Dress.Look = { color = WHITE, material = WOOD }
	for _, seg in { { -h + 0.85, door - 1.05 }, { door + 1.05, h - 0.85 } } do
		local span = seg[2] - seg[1]
		if span > 0.6 then
			local pPieces: { BasePart } = {}
			local cols = math.max(3, math.floor(span / 0.55))
			for i = 1, cols - 1 do
				local pu = seg[1] + span * i / cols
				table.insert(
					pPieces,
					Dress.box(F, "PicketV", pu, 1.59, 0.16, 0.045, 1.72, 0.04, picketLook)
				)
			end
			for _, pv in { 1.28, 1.88 } do
				table.insert(
					pPieces,
					Dress.box(
						F,
						"PicketH",
						(seg[1] + seg[2]) * 0.5,
						pv,
						0.16,
						span,
						0.045,
						0.04,
						picketLook
					)
				)
			end
			if #pPieces >= 2 then
				local pm = Dress.weld(pPieces, "WhitePicketWinGrid", picketLook)
				pm.CanCollide = false
				pm.CastShadow = false
				pm.Parent = F.parent
			end
		end
	end
	dressShopDoor(F, door, 0.14)

	-- 상단 삼나무 목재 판벽 + 대형 검은 붓글씨 '금 강 옥'(AUDIT 133-16: big black brush letters on timber!) + 좌·우 한우 포스터
	Dress.box(F, "WoodFrieze", 0, 4.48, 0.18, b.W - 0.5, 1.62, 0.12, woodWall)
	fitSignCanvas(
		Dress.sign(F, -0.25, 4.48, 0.30, 10.6, 1.50, nil, {
			{
				text = "금  강  옥",
				color = rgb(24, 18, 14),
				sy = 0.92,
				thick = 0.055,
				stroke = OFF_WHITE,
			},
		}, { lit = true }),
		144
	)
	fitSignCanvas(
		Dress.sign(F, 5.45, 4.48, 0.30, 0.66, 0.72, rgb(162, 34, 32), {
			{ text = "名\n家", color = WHITE, sy = 0.84 },
		}, { lit = false }),
		108
	)
	for _, su in { -7.65, 7.65 } do
		fitSignCanvas(
			framedSign(F, su, 4.48, 0.26, 3.55, 1.44, rgb(86, 62, 44), rgb(232, 226, 218), {
				{ text = "안동한우전문점", color = rgb(68, 52, 42), y = 0.22, sy = 0.28 },
				{
					text = "금강옥",
					color = rgb(134, 46, 38),
					y = 0.66,
					sy = 0.46,
					thick = 0.025,
				},
			}, { border = 0.05, lit = false }),
			120
		)
		-- 하부 좌·우 한우 요리 사진 컬러블록 포스터(로고·전화 0건!)
		Dress.box(
			F,
			"HanwooPosterFrame",
			su,
			1.48,
			0.20,
			1.85,
			1.24,
			0.04,
			{ color = rgb(74, 52, 38), material = WOOD }
		)
		Dress.box(
			F,
			"HanwooPosterMeat",
			su,
			1.56,
			0.225,
			1.68,
			0.84,
			0.015,
			{ color = rgb(186, 64, 58), material = SMOOTH }
		)
		Dress.box(
			F,
			"HanwooPosterMarb",
			su + 0.15,
			1.58,
			0.236,
			0.72,
			0.38,
			0.012,
			{ color = rgb(242, 214, 206), material = SMOOTH }
		)
		fitSignCanvas(
			Dress.sign(F, su, 1.02, 0.23, 1.68, 0.30, rgb(42, 32, 28), {
				{
					text = "안동한우 특선 · 갈비탕",
					color = rgb(246, 232, 198),
					sy = 0.72,
				},
			}, { lit = false }),
			108
		)
	end

	-- 출입문 위 한옥 목재 기와 박공 포치(이중 처마 + 기와지붕 + 용마루 + 삼각 현판)
	Dress.box(F, "PorticoRoof", door, 3.12, 0.48, 4.45, 0.24, 0.98, tileRoof)
	Dress.box(
		F,
		"PorticoEaveLip",
		door,
		2.98,
		0.98,
		4.55,
		0.09,
		0.14,
		{ color = rgb(36, 38, 42), material = METAL }
	)
	local porticoFace: Dress.Face = {
		cf = F.cf * CFrame.new(door * SPM, 0, 0.86 * SPM),
		width = 4.25,
		parent = F.parent,
	}
	Dress.gable(porticoFace, "PorticoGable", 3.24, 4.25, 0.98, 0.86, tileRoof)
	Dress.box(
		F,
		"PorticoRidge",
		door,
		4.24,
		0.44,
		0.20,
		0.14,
		1.02,
		{ color = rgb(36, 38, 42), material = METAL }
	)
	for _, s in { -1.65, 1.65 } do
		Dress.box(F, "PorticoPost", door + s, 1.52, 0.76, 0.18, 3.04, 0.18, woodWall, true)
	end
	fitSignCanvas(
		Dress.sign(F, door, 3.08, 0.96, 3.25, 0.56, OFF_WHITE, {
			{ text = "금강옥", color = rgb(142, 38, 36), y = 0.30, sy = 0.38, thick = 0.025 },
			{ text = "안동한우전문점", color = INK, y = 0.72, sy = 0.38, thick = 0.02 },
		}, { lit = false }),
		116
	)
	-- 앞 관목·화분 열(철쭉/회양목/고사리 placeShrub) + 대기 목재 벤치
	for _, spec in
		{
			{ u = door - 4.8, col = rgb(56, 102, 46), k = "boxwood" :: MeshTemplates.ShrubKind },
			{ u = door - 3.4, col = rgb(196, 84, 134), k = "azalea" :: MeshTemplates.ShrubKind },
			{ u = door + 3.4, col = rgb(56, 102, 46), k = "boxwood" :: MeshTemplates.ShrubKind },
			{ u = door + 4.8, col = rgb(68, 114, 52), k = "hedge" :: MeshTemplates.ShrubKind },
		}
	do
		pottedPlant(
			F,
			spec.u,
			0,
			0.58,
			0.52,
			0.38,
			V(0.95, 0.88, 0.82),
			rgb(118, 76, 52),
			spec.col,
			spec.k
		)
	end
	Dress.box(F, "WaitBenchSeat", door - 6.2, 0.44, 0.56, 1.65, 0.08, 0.44, woodWall, true)
	for _, s in { -0.68, 0.68 } do
		Dress.box(F, "WaitBenchLeg", door - 6.2 + s, 0.22, 0.56, 0.08, 0.44, 0.40, woodWall, true)
	end
	addrPlate(F, door - 2.15, 2.02, "133-16", 0.22)
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 1, CHARCOAL, b.back)
end

-- =============================================================================
-- 18. 강남1길 133-17: 3층 더스티핑크 화강석 상가 '스시 고타야'(상부 0.6m 오버행·어두운 매입 1층 유리 + 갈색 패턴 앞마당 + 대형 분재 소나무 화분 3기)
-- 근거: PAIRS/Gangnam1East__강남1길_133-17.jpg (doMSPX4Ac5Jblr-WBamImQ:290°)
-- =============================================================================
Gangnam1East["강남1길 133-17"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(164, 150, 150), family = "granite_panel" }
	local towerStone: Dress.Look = { color = rgb(116, 116, 120), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(34, 36, 40), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -0.8, 3.45, darkBase)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local towerU0 = h - 2.20

	-- 2·3층 본체가 1층 어두운 점포 유리 위로 0.58m 돌출 오버행!(AUDIT 133-17: overhang above the shop, dark recessed glass!)
	Dress.mass(F, "UpperBody", -h, towerU0, 3.45, TOP, -0.58, b.D, stone)
	Dress.mass(F, "TowerMass", towerU0, h, 0, TOP, 0, b.D, towerStone)
	Dress.parapet(b, TOP, 0.50, stone, rgb(114, 108, 110))
	Dress.box(
		F,
		"OverhangParapetF",
		(-h + towerU0) * 0.5,
		TOP + 0.25,
		0.48,
		towerU0 - -h,
		0.50,
		0.20,
		stone,
		true
	)
	Dress.box(
		F,
		"OverhangCopingF",
		(-h + towerU0) * 0.5,
		TOP + 0.54,
		0.48,
		towerU0 - -h + 0.08,
		0.08,
		0.30,
		{ color = rgb(114, 108, 110), material = METAL }
	)
	Dress.mass(F, "RoofPent", -h + 0.6, towerU0 - 0.4, TOP, TOP + 1.5, 1.8, 6.2, stone)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.42,
		towerU0 - 0.36,
		0.14,
		2.46,
		darkBase,
		INK,
		rgb(30, 38, 44)
	)
	dressShopDoor(F, door, 0.14)

	-- 1층 상단 오버행 파사드 + 양측 돌출 석재 기둥 + 어두운 처마 소피트 다운라이트 + 'OMAKASE 스시 고타야' 간판
	local sm, sw = (-h + 0.25 + towerU0 - 0.25) / 2, (towerU0 - 0.25) - (-h + 0.25)
	Dress.box(F, "SushiStoneFascia", sm, 3.04, 0.30, sw + 0.48, 0.90, 0.60, stone)
	Dress.box(F, "SushiSoffit", sm, 2.57, 0.30, sw + 0.42, 0.06, 0.58, darkBase)
	Dress.box(F, "OverhangPierL", -h + 0.22, 1.72, 0.30, 0.44, 3.44, 0.60, darkBase, true)
	Dress.box(F, "OverhangPierR", towerU0 - 0.20, 1.72, 0.30, 0.40, 3.44, 0.60, darkBase, true)
	for _, lu in { -3.6, -0.8, 1.8 } do
		local dl = Dress.box(F, "OverhangLight", lu, 2.53, 0.42, 0.14, 0.03, 0.14, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
		Geometry.nightLight(dl, Enum.NormalId.Bottom, 120, 5, 1.0, WARM_BULB)
	end
	fitSignCanvas(
		framedSign(F, sm, 3.04, 0.62, sw * 0.76, 0.60, CHARCOAL, rgb(32, 32, 36), {
			{ text = "OMAKASE", color = rgb(196, 190, 178), x = 0.16, sx = 0.24, sy = 0.40 },
			{
				text = "스시 고타야",
				color = rgb(246, 240, 228),
				x = 0.62,
				sx = 0.66,
				sy = 0.80,
				thick = 0.03,
			},
		}, { border = 0.04, lamps = 2 }),
		116
	)

	-- 2·3층 돌출 본체(w=+0.58) 위 흰 이중새시 창 + 각 창 하부 2단 스텐 가드레일
	for _, v in { 5.25, 8.40 } do
		for _, u in { -3.05, 0.95 } do
			detailWin(
				F,
				u,
				v,
				2.75,
				1.48,
				{ frame = WHITE, glass = rgb(62, 92, 114), cols = 2, w = 0.58, innerSash = true }
			)
			julietRail(F, u, v - 0.72, 2.95, 0.48, STAINLESS, 0.74, "WindowGuardRail", true)
		end
	end
	-- 우측 암회색 계단탑 + 갈색 패턴 줄무늬 앞마당 + 대형 분재 소나무 화분 3기(AUDIT 133-17: brown patterned forecourt, large bonsai pots!)
	recessedEntry(F, (towerU0 + h) / 2, 0.08, 1.55, 2.38, {
		frame = CHARCOAL,
		portalLook = towerStone,
		w = 0.14,
		steps = 1,
		plateNum = "133-17",
		plateSide = -1,
	})
	detailWin(F, (towerU0 + h) / 2, 6.55, 1.68, 6.65, {
		frame = INK,
		glass = rgb(52, 104, 146),
		cols = 2,
		rows = 4,
		stain = false,
	})
	forecourt(F, -h, h, 2.45, {
		kind = "brick",
		topY = 0.14,
		stallPitch = 2.6,
		stripeColor = rgb(86, 62, 50),
		stripePitch = 1.15,
	})
	for _, bp in
		{
			{ u = -4.35, w = 1.12, sz = V(1.38, 1.25, 1.18) },
			{ u = towerU0 + 0.45, w = 1.18, sz = V(1.48, 1.38, 1.26) },
			{ u = towerU0 + 1.75, w = 1.62, sz = V(1.32, 1.20, 1.14) },
		}
	do
		pottedPlant(
			F,
			bp.u,
			0.14,
			bp.w,
			0.68,
			0.50,
			bp.sz,
			CHARCOAL,
			rgb(54, 104, 46),
			"pine_dwarf"
		)
	end
	downspout(F, -h + 0.16, 0.08, TOP, 0.62, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, b.back)
end

-- =============================================================================
-- 19. 강남1길 133-19: 3층 회색 화강석 상가 '서가참치'(포털 내부 목재 루버 + 상단 회색 화강석 + 검정 '서가'·선명한 청색 '참치' + 파란 어닝)
-- 근거: PAIRS/Gangnam1East__강남1길_133-19.jpg (Tv8rXgyypmH2BZ7g6P-6Rg:289°)
-- =============================================================================
Gangnam1East["강남1길 133-19"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(166, 168, 170), family = "granite_panel" }
	local wood: Dress.Look = { color = rgb(116, 70, 38), family = "wood_slat" }
	local darkFrame: Dress.Look = { color = rgb(34, 38, 44), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -1.6, 3.4, stone)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.52, stone, rgb(118, 120, 124))
	roofGear(b, TOP, stone, 3.2)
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
		0.14,
		2.42,
		stone,
		rgb(48, 42, 38),
		rgb(42, 48, 54)
	)
	dressShopDoor(F, door, 0.14)

	-- 1층 암회색 포털 프레임(v=0..2.54) 내부만 가로 목재 루버 마감(상단 2.54..3.40은 실측 회색 화강석!)
	Dress.box(F, "PortalBeam1F", 0, 2.54, 0.22, b.W + 0.10, 0.28, 0.24, darkFrame)
	for _, s in { -1, 1 } do
		Dress.box(F, "PortalCol1F", s * (h - 0.16), 1.32, 0.22, 0.34, 2.64, 0.24, darkFrame)
	end
	if door + 1.15 < h - 0.45 then
		local uw = (h - 0.45) - (door + 1.15)
		local um = (door + 1.15 + h - 0.45) / 2
		Dress.box(F, "WoodSlatWallR", um, 1.24, 0.18, uw, 2.28, 0.08, wood)
		weldedWallSeams(
			F,
			"WoodSlatSeamsR",
			door + 1.2,
			h - 0.5,
			0.18,
			2.34,
			0.16,
			0.23,
			{ color = rgb(78, 46, 24), material = WOOD },
			false
		)
	end
	if door - 1.15 > -h + 0.45 then
		local lw = (door - 1.15) - (-h + 0.45)
		local lm = (-h + 0.45 + door - 1.15) / 2
		Dress.box(F, "WoodSlatWallL", lm, 1.24, 0.18, lw, 2.28, 0.08, wood)
		weldedWallSeams(
			F,
			"WoodSlatSeamsL",
			-h + 0.5,
			door - 1.2,
			0.18,
			2.34,
			0.16,
			0.23,
			{ color = rgb(78, 46, 24), material = WOOD },
			false
		)
	end
	-- 회색 화강석 파사드 위 검정 '서가' + 선명한 로열블루 '참치' 채널문자(AUDIT 133-19: blue '참치' letters!) + 파란 골판 어닝
	fitSignCanvas(
		Dress.sign(F, 0.25, 3.16, 0.24, 5.45, 0.88, nil, {
			{
				text = "서가",
				color = rgb(24, 26, 30),
				x = 0.27,
				sx = 0.46,
				sy = 0.88,
				thick = 0.045,
				stroke = WHITE,
			},
			{
				text = "참치",
				color = rgb(24, 82, 192),
				x = 0.73,
				sx = 0.46,
				sy = 0.88,
				thick = 0.045,
				stroke = WHITE,
			},
		}, { lit = true }),
		128
	)
	ribbedAwning(F, 0.25, 2.74, 5.15, 0.56, 0.24, rgb(28, 76, 166), { pleats = true, wOff = 0.14 })

	-- 2층 하부 여닫이(hopper) 포함 대형 창 + 좌측 '피부관리 / 천연 아로마 테라피 관리 / 권 에스테틱'(전화번호 제외)
	detailWin(
		F,
		0,
		5.26,
		b.W - 1.1,
		1.88,
		{ frame = INK, glass = rgb(48, 64, 74), cols = 4, hopper = true }
	)
	fitSignCanvas(
		Dress.sign(F, -2.15, 5.45, 0.24, 3.65, 1.18, WHITE, {
			{ text = "콜라겐의 관리 효과", color = INK, y = 0.26, sy = 0.34, thick = 0.02 },
			{
				text = "천연 아로마 테라피 관리",
				color = rgb(52, 56, 62),
				y = 0.72,
				sy = 0.34,
			},
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, -2.15, 4.68, 0.24, 3.65, 0.36, rgb(156, 42, 78), {
			{ text = "피부관리 · 권 에스테틱", color = WHITE, sy = 0.74 },
		}, { lit = false }),
		100
	)
	detailWin(
		F,
		0,
		8.46,
		b.W - 1.1,
		1.68,
		{ frame = CHARCOAL, glass = rgb(58, 96, 108), cols = 4, innerSash = true }
	)
	addrPlate(F, h - 0.42, 2.08, "133-19", 0.26)
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, b.back)
end

-- =============================================================================
-- 20 & 21. 강남1길 133-20 (쌍둥이 2동!):
--   vw-350-047322 (북측, '돌소갈비', ShopFloor + 사이 노란 빗금 구획) & vw-349-047323 (남측, '부창감자탕')
-- 근거: PAIRS/Gangnam1East__강남1길_133-20.jpg + Tv8rXgyypm:100° (GR6qFYZAW6:110°)
-- =============================================================================
local function build133_20_Twin(
	model: Model,
	shopName: string,
	isNorth: boolean,
	useInterior: boolean
)
	local stone: Dress.Look = { color = rgb(180, 164, 154), family = "granite_panel" }
	local darkStone: Dress.Look = { color = rgb(62, 62, 66), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 44, 48), family = "slate_stone" }
	local redStripe: Dress.Look = { color = rgb(152, 78, 62), family = "brick_red" }
	local b: Dress.Building?, hasShop: boolean, r0: number, r1: number, door: number
	if useInterior then
		b, hasShop, r0, r1, door = openGround(model, -2.5, 3.4, darkBase)
	else
		b = safeOpen(model, { everything = true }, V(-0.93, 0, -0.36))
		hasShop, r0, r1, door = false, 0, 0, 0
	end
	if not b then
		return
	end
	local F = if useInterior then b.front else faceToward(b, V(-0.93, 0, -0.36))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, TOP = fw / 2, 10.4

	if not useInterior then
		Dress.mass(F, "Ground1F", -h, h, 0, 3.4, 0, fd, darkBase)
	end
	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, fd, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(54, 56, 60))
	roofGear(b, TOP, stone, if isNorth then 2.8 else -2.8)
	julietRail(F, 0, TOP + 0.45, fw - 0.5, 0.85, rgb(38, 40, 44), 0.14, "RoofLattice")

	for _, s in { -1, 1 } do
		Dress.box(F, "CornerRed", s * (h - 0.28), 6.9, 0.10, 0.52, 7.0, 0.10, redStripe)
		Dress.box(F, "CornerDark", s * (h - 0.84), 6.9, 0.10, 0.54, 7.0, 0.10, darkStone)
	end

	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.55,
		h - 0.55,
		0.14,
		2.46,
		darkBase,
		INK,
		rgb(44, 52, 58)
	)
	if hasShop then
		dressShopDoor(F, door, 0.14)
	end

	-- 1층 선명한 녹색·적백 쌍둥이 간판(AUDIT 133-20: green and red-white signs, yellow hatched bay between them!)
	if isNorth then
		fitSignCanvas(
			framedSign(F, -0.25, 2.98, 0.22, fw - 1.6, 0.80, rgb(78, 42, 36), rgb(246, 242, 236), {
				{
					text = "참숯",
					color = rgb(44, 128, 62),
					x = 0.18,
					sx = 0.24,
					sy = 0.54,
					thick = 0.02,
				},
				{
					text = shopName,
					color = rgb(196, 38, 42),
					x = 0.60,
					sx = 0.64,
					sy = 0.82,
					thick = 0.035,
				},
			}, { border = 0.05, lamps = 2 }),
			124
		)
		for k = 0, 3 do
			Dress.box(
				F,
				"WaitChair",
				1.85 + k * 0.52,
				0.42,
				0.44,
				0.38,
				0.42,
				0.36,
				{ color = rgb(146, 98, 60), material = WOOD }
			)
		end
		-- 두 건물 사이 틈(남측 +h 밖) 콘크리트 바닥 + 노란 대각선 빗금 주차금지 구획(AUDIT 133-20: yellow hatched bay between them!)
		local yellowLook: Dress.Look = { color = rgb(238, 198, 36), material = CONCRETE }
		local gapU0, gapU1 = h + 0.12, h + 3.48
		local gapMid, gapW = (gapU0 + gapU1) * 0.5, gapU1 - gapU0
		local gapPad = Dress.box(
			F,
			"YellowBayPad",
			gapMid,
			0.06,
			0.87,
			gapW + 0.16,
			0.12,
			1.60,
			{ color = rgb(124, 122, 120), material = CONCRETE },
			true
		)
		gapPad.CastShadow = false
		local hPieces: { BasePart } = {}
		table.insert(
			hPieces,
			Dress.box(F, "HatchTop", gapMid, 0.128, 0.18, gapW, 0.015, 0.10, yellowLook)
		)
		table.insert(
			hPieces,
			Dress.box(F, "HatchBot", gapMid, 0.128, 1.56, gapW, 0.015, 0.10, yellowLook)
		)
		table.insert(
			hPieces,
			Dress.box(F, "HatchL", gapU0 + 0.05, 0.128, 0.87, 0.10, 0.015, 1.38, yellowLook)
		)
		table.insert(
			hPieces,
			Dress.box(F, "HatchR", gapU1 - 0.05, 0.128, 0.87, 0.10, 0.015, 1.38, yellowLook)
		)
		for k = 0, 4 do
			local du = gapU0 + 0.42 + k * 0.64
			local bar = Dress.box(F, "HatchDiag", du, 0.128, 0.87, 0.09, 0.015, 1.48, yellowLook)
			bar.CFrame = F.cf
				* CFrame.new(V(du, 0.128, 0.87) * SPM)
				* CFrame.Angles(0, math.rad(32), 0)
			table.insert(hPieces, bar)
		end
		local hm = Dress.weld(hPieces, "YellowHatchedBay", yellowLook)
		hm.CanCollide = false
		hm.CastShadow = false
		hm.Parent = F.parent
	else
		fitSignCanvas(
			framedSign(F, 0.25, 2.98, 0.22, fw - 1.6, 0.80, rgb(36, 112, 54), rgb(42, 134, 62), {
				{
					text = "원조",
					color = rgb(252, 224, 68),
					x = 0.16,
					sx = 0.22,
					sy = 0.52,
					thick = 0.02,
				},
				{
					text = shopName,
					color = WHITE,
					x = 0.58,
					sx = 0.68,
					sy = 0.82,
					thick = 0.035,
				},
			}, { border = 0.05, lamps = 2 }),
			124
		)
		fitSignCanvas(
			Dress.sign(F, -1.2, 0.92, 0.20, 4.4, 0.56, rgb(186, 38, 42), {
				{
					text = "감자탕 · 뼈해장국 · 볶음밥",
					color = WHITE,
					sy = 0.72,
					thick = 0.02,
				},
			}, { lit = false }),
			104
		)
	end
	addrPlate(F, if isNorth then h - 0.52 else -h + 0.52, 2.02, "133-20", 0.22)

	for _, v in { 5.28, 8.48 } do
		for _, u in { -3.05, 1.35 } do
			detailWin(
				F,
				u,
				v,
				3.05,
				1.78,
				{ frame = CHARCOAL, glass = rgb(52, 72, 82), cols = 3, innerSash = true }
			)
			julietRail(F, u, v - 0.86, 3.18, 0.88, CHARCOAL, 0.18, "WindowGuardRail", true)
		end
		detailWin(F, -0.82, v, 0.68, 1.28, { frame = CHARCOAL, glass = rgb(52, 70, 80), cols = 1 })
		detailWin(F, 3.72, v, 0.68, 1.28, { frame = CHARCOAL, glass = rgb(52, 70, 80), cols = 1 })
	end
	forecourt(F, -h, h, 1.65, { kind = "brick", topY = 0.12 })
	downspout(F, if isNorth then h - 0.18 else -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, b.back)
end

Gangnam1East["강남1길 133-20"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 133-20"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if
			bid == "vw-350-047322"
			or (bid ~= "vw-349-047323" and target:FindFirstChild("ShopFloor") ~= nil)
		then
			build133_20_Twin(target, "돌소갈비", true, true)
		else
			build133_20_Twin(target, "부창감자탕", false, false)
		end
	end
end

-- =============================================================================
-- 22 & 23. 강남1길 133-26 (2동 중복명!):
--   vw-351-047323 (남측 주차 캐노피·창고 별관) & vw-352-014317 (북측 45° 모깎기 코너 'z:in window Plus')
-- 근거: PAIRS/Gangnam1East__강남1길_133-26.jpg + Tv8rXgyypm:100° + AhFRx4Mnvq:173°·210°
-- =============================================================================
local function build133_26_Annex(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.98, 0, -0.15))
	if not b then
		return
	end
	local F = faceToward(b, V(-0.98, 0, -0.15))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h = fw / 2
	local wall: Dress.Look = { color = rgb(198, 200, 198), family = "metal_panel" }
	local steel: Dress.Look = { color = rgb(44, 48, 52), material = METAL }

	Dress.mass(F, "RearShed", -h + 0.3, h - 0.3, 0, 3.25, fd * 0.48, fd, wall)
	Dress.box(F, "ShedRoof", 0, 3.30, -fd * 0.74, fw - 0.4, 0.14, fd * 0.54, steel)
	Dress.box(
		F,
		"ShedDoor",
		-2.2,
		1.05,
		-fd * 0.46,
		1.05,
		2.05,
		0.08,
		{ color = STEEL, material = METAL }
	)
	Dress.box(F, "CarportRoof", 0, 2.82, -fd * 0.24, fw - 0.5, 0.14, fd * 0.48, steel)
	for _, u in { -h + 0.7, -h * 0.33, h * 0.33, h - 0.7 } do
		Dress.box(F, "CarportPost", u, 1.40, -0.35, 0.14, 2.80, 0.14, steel, true)
	end
	julietRail(F, -h + 3.4, 0.04, 5.8, 1.22, rgb(44, 146, 78), 0.16, "LotFence")
	forecourt(F, -h, h, 1.25, { kind = "concrete", topY = 0.10 })
end

local function build133_26_Zin(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, R = b.front, b.right -- F=N(009), R=W(279 코너면)
	local h, hr, TOP = b.W / 2, R.width / 2, 10.2
	local blackGranite: Dress.Look = { color = rgb(28, 30, 34), family = "slate_stone" }
	local lightStone: Dress.Look = { color = rgb(186, 186, 184), family = "granite_panel" }
	local turqFilm = rgb(124, 206, 208)
	local cutLen = 3.2 -- 실측 45° 모깎기 코너 출입구(PAIRS 133-26 핵심 형태!)

	-- 45° 모깎기(1층 검정 띠 3.72m 로 높여 0.9m 대형 'Z:IN window plus' 문자 수용!)
	local corner1F = Dress.cutMass(R, "Ground1F", -hr, hr, 0, 3.72, b.W, cutLen, blackGranite)
	local cornerUp = Dress.cutMass(R, "UpperBody", -hr, hr, 3.72, TOP, b.W, cutLen, lightStone)
	Dress.cutMass(R, "ParapetCut", -hr, hr, TOP, TOP + 0.52, b.W, cutLen, lightStone)
	Dress.cutMass(
		R,
		"ParapetCapCut",
		-hr,
		hr,
		TOP + 0.52,
		TOP + 0.62,
		b.W,
		cutLen,
		{ color = STEEL, material = METAL }
	)
	roofGear(b, TOP, lightStone, -3.2)

	-- 45° 모깎기 코너 정면: 0.9m 대형 'Z:IN window plus' + 자주색 경사 차양 + 유리 출입문 + 2단 화강석 코너계단
	fitSignCanvas(
		Dress.sign(corner1F, 0, 3.12, 0.24, corner1F.width - 0.14, 0.96, nil, {
			{ text = "Z:IN window plus", color = WHITE, sy = 0.88, thick = 0.04 },
		}, { lit = true }),
		128
	)
	ribbedAwning(corner1F, 0, 2.58, corner1F.width - 0.35, 0.72, 0.30, rgb(146, 30, 36), {
		valanceText = "창호 전시장",
		wOff = 0.06,
	})
	recessedEntry(corner1F, 0, 0.28, 2.05, 2.18, {
		frame = CHARCOAL,
		portalLook = blackGranite,
		w = 0.06,
		steps = 2,
		doubleDoor = true,
	})
	detailWin(cornerUp, 0, 5.22, cornerUp.width - 0.25, 2.15, {
		frame = rgb(58, 72, 76),
		glass = rgb(88, 152, 158),
		film = turqFilm,
		cols = 2,
		w = 0.06,
		stain = false,
	})
	detailWin(cornerUp, 0, 8.45, cornerUp.width - 0.5, 1.75, {
		frame = rgb(68, 78, 84),
		glass = rgb(82, 142, 148),
		film = turqFilm,
		cols = 2,
		w = 0.06,
	})

	-- 1층 석재 기단 + 기둥으로 분리된 개별 창호(단일 유리 띠 제거 — AUDIT 133-26: stone base with single windows!)
	local fSpan = (h - cutLen - 0.10) - (-h + 0.10)
	local fMid = (-h + 0.10 + h - cutLen - 0.10) * 0.5
	Dress.box(F, "StoneBasePlinthF", fMid, 0.24, 0.10, fSpan, 0.48, 0.16, lightStone)
	local fWinSlots = {
		{ u0 = -h + 0.65, u1 = -h + 3.65 },
		{ u0 = -h + 4.35, u1 = -h + 7.45 },
		{ u0 = -h + 8.15, u1 = h - cutLen - 0.55 },
	}
	for _, sl in fWinSlots do
		if sl.u1 - sl.u0 > 0.6 then
			glazing(F, sl.u0, sl.u1, 0.50, 2.48, 2, INK, rgb(42, 54, 62), true, 0.14)
		end
	end
	local lastF = fWinSlots[3]
	fitSignCanvas(
		Dress.sign(
			F,
			(lastF.u0 + lastF.u1) * 0.5,
			1.48,
			0.20,
			math.min(2.1, lastF.u1 - lastF.u0 - 0.3),
			1.62,
			WHITE,
			{
				{
					text = "이제\n창문도 쇼핑\n하세요!",
					color = rgb(36, 48, 86),
					sy = 0.66,
					thick = 0.025,
				},
			},
			{ lit = false }
		),
		128
	)
	fitSignCanvas(
		Dress.sign(F, fMid + 0.65, 3.12, 0.24, fSpan - 1.2, 0.96, nil, {
			{ text = "Z:IN window plus", color = WHITE, sy = 0.88, thick = 0.04 },
		}, { lit = true }),
		128
	)

	local rSpan = (hr - 0.10) - (-hr + cutLen + 0.10)
	local rMid = (-hr + cutLen + 0.10 + hr - 0.10) * 0.5
	Dress.box(R, "StoneBasePlinthR", rMid, 0.24, 0.10, rSpan, 0.48, 0.16, lightStone)
	for _, sl in
		{
			{ u0 = -hr + cutLen + 0.45, u1 = rMid - 0.32 },
			{ u0 = rMid + 0.32, u1 = hr - 0.45 },
		}
	do
		if sl.u1 - sl.u0 > 0.6 then
			glazing(R, sl.u0, sl.u1, 0.50, 2.48, 2, INK, rgb(42, 54, 62), true, 0.14)
		end
	end
	fitSignCanvas(
		Dress.sign(R, rMid, 3.12, 0.24, rSpan - 0.4, 0.96, nil, {
			{ text = "window plus", color = WHITE, sy = 0.86, thick = 0.04 },
		}, { lit = true }),
		128
	)

	-- 2·3층 밝은 민트청록 필름 리본 커튼월(AUDIT 133-26: pale turquoise film on 2F glass!) + 벽돌 앞마당
	detailWin(F, -cutLen / 2, 5.22, b.W - cutLen - 0.5, 2.15, {
		frame = rgb(58, 72, 76),
		glass = rgb(88, 152, 158),
		film = turqFilm,
		cols = 4,
		stain = false,
	})
	detailWin(R, cutLen / 2, 5.22, R.width - cutLen - 0.5, 2.15, {
		frame = rgb(58, 72, 76),
		glass = rgb(88, 152, 158),
		film = turqFilm,
		cols = 3,
		stain = false,
	})
	detailWin(F, -cutLen / 2, 8.45, b.W - cutLen - 1.0, 1.82, {
		frame = rgb(68, 78, 84),
		glass = rgb(82, 142, 148),
		film = turqFilm,
		cols = 4,
		innerSash = true,
	})
	detailWin(R, cutLen / 2, 8.45, R.width - cutLen - 1.0, 1.82, {
		frame = rgb(68, 78, 84),
		glass = rgb(82, 142, 148),
		film = turqFilm,
		cols = 3,
		innerSash = true,
	})
	forecourt(F, -h, h - cutLen, 0.56, { kind = "brick", topY = 0.12 })
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, R, b.back)
end

Gangnam1East["강남1길 133-26"] = function(model: Model)
	local parent = model.Parent
	local targets: { Model } = { model }
	if parent then
		for _, child in parent:GetChildren() do
			if
				child ~= model
				and child:IsA("Model")
				and child.Name == "강남1길 133-26"
				and not child:FindFirstChild("Landmark")
			then
				table.insert(targets, child)
			end
		end
	end
	for _, target in targets do
		local bid = target:GetAttribute("blockId")
		if bid == "vw-351-047323" then
			build133_26_Annex(target)
		elseif bid == "vw-352-014317" then
			build133_26_Zin(target)
		else
			local body = target:FindFirstChild("Body")
			if body and body:IsA("BasePart") and body.Size.Y / SPM < 5.0 then
				build133_26_Annex(target)
			else
				build133_26_Zin(target)
			end
		end
	end
end

-- =============================================================================
-- 24. 강남1길 133-32: 2층 연회색 화강석 코너 식당 '1975 팔각정'(와인색 띠간판·팔각 명판·2층 끝단 세로창)
-- 근거: PAIRS/Gangnam1East__강남1길_133-32.jpg (nZX6de-zX3jbfQMWsGnjQw:353°)
-- 주: Round 6 북측 뒷면 FillerB 알코브(강남5길 15 출입문 개방) 100% 보존!
-- =============================================================================
Gangnam1East["강남1길 133-32"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(192, 190, 186), family = "granite_panel" }
	local whitePier: Dress.Look = { color = rgb(232, 230, 226), family = "granite_panel" }
	local wine: Dress.Look = { color = rgb(74, 42, 36), material = METAL }
	local goldLine: Dress.Look = { color = rgb(212, 186, 126), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -2.8, 3.45, stone)
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=S(173), L=W(263 코너면)
	local h, hl, TOP = b.W / 2, L.width / 2, 7.65

	-- Round 6 북측 뒷면 알코브(강남5길 15 출입문 100% 통과 보장) 보존
	if hasShop and b.D > 12.05 then
		local oldFillerB = b.folder:FindFirstChild("FillerB")
		if oldFillerB then
			oldFillerB:Destroy()
		end
		local alcL, alcR = -4.2, -0.1
		Dress.mass(F, "FillerB_W", r0, alcL, 0, 3.45, 12.0, b.D, stone)
		Dress.mass(F, "FillerB_E", alcR, r1, 0, 3.45, 12.0, b.D, stone)
		Dress.mass(F, "AlcoveBack", alcL, alcR, 0, 3.45, 10.6, 10.8, stone)
		Dress.mass(F, "AlcoveSideW", alcL - 0.16, alcL, 0, 3.45, 10.6, 12.0, stone)
		Dress.mass(F, "AlcoveSideE", alcR, alcR + 0.16, 0, 3.45, 10.6, 12.0, stone)
		local liningB = model:FindFirstChild("ShopLiningBack")
		if liningB then
			liningB:Destroy()
		end
		for _, d in model:GetDescendants() do
			if d:IsDescendantOf(b.folder) or not d:IsA("BasePart") then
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
			local rel = F.cf:ToObjectSpace(d.CFrame)
			local sx, sy, sz = d.Size.X * 0.5, d.Size.Y * 0.5, d.Size.Z * 0.5
			local rx, ry, rz = rel.XVector, rel.YVector, rel.ZVector
			local hx = (math.abs(rx.X) * sx + math.abs(ry.X) * sy + math.abs(rz.X) * sz) / SPM
			local hz = (math.abs(rx.Z) * sx + math.abs(ry.Z) * sy + math.abs(rz.Z) * sz) / SPM
			local pos = rel.Position / SPM
			if pos.X + hx > alcL - 0.15 and pos.X - hx < alcR + 0.15 and pos.Z - hz < -10.35 then
				d:Destroy()
			end
		end
		for _, child in b.folder:GetChildren() do
			if child.Name == "Side1F" and child:IsA("BasePart") then
				local rel = b.back.cf:PointToObjectSpace(child.Position) / SPM
				if math.abs(rel.Z) < 0.25 then
					child:Destroy()
				end
			end
		end
		Dress.wall(b.back, "Side1F", -b.back.width / 2, b.back.width / 2, 0, 3.45, 0.12, stone, {
			{ u0 = -alcR, u1 = -alcL, v0 = 0, v1 = 3.45 },
		})
	end

	Dress.mass(F, "Upper2F", -h, h, 3.45, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.55, stone, rgb(120, 122, 126))
	roofGear(b, TOP, stone, 4.2)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.55,
		h - 0.55,
		0.14,
		2.46,
		stone,
		rgb(58, 42, 40),
		rgb(44, 48, 52)
	)
	dressShopDoor(F, door, 0.14, rgb(142, 32, 34))

	-- 1층 베이 사이 흰색 석재 기둥(AUDIT 133-32: white piers between bays, door 구간 비간섭!)
	for _, pu in { -h + 0.36, -5.05, -0.55, 2.85, h - 0.36 } do
		if math.abs(pu - door) > 1.08 then
			Dress.box(F, "WhiteBayPier", pu, 1.26, 0.18, 0.42, 2.52, 0.14, whitePier)
		end
	end

	-- 1층 유리 하부 갈색 시트 + 금색 가로선 + 유리창 다단 메뉴 문자 열(AUDIT 133-32: lettering rows on the glass!)
	for _, seg in { { -h + 0.65, door - 1.05 }, { door + 1.05, h - 0.65 } } do
		if seg[2] - seg[1] > 0.6 then
			local sm, sw = (seg[1] + seg[2]) / 2, seg[2] - seg[1]
			Dress.box(F, "WineSpandrel", sm, 0.42, 0.19, sw, 0.56, 0.03, wine)
			Dress.box(F, "GoldPinStripe", sm, 0.69, 0.21, sw, 0.03, 0.02, goldLine)
		end
	end
	Dress.sign(F, -6.35, 1.32, 0.22, 2.15, 0.86, nil, {
		{ text = "갈비탕 · 맑은뼈탕", color = OFF_WHITE, y = 0.26, sy = 0.34 },
		{ text = "닭불고기 · 석쇠구이", color = rgb(236, 214, 158), y = 0.72, sy = 0.34 },
	}, { lit = false })
	Dress.sign(F, 1.15, 1.32, 0.22, 2.85, 0.86, nil, {
		{ text = "돼지소금 · 돼지간장", color = OFF_WHITE, y = 0.26, sy = 0.34 },
		{ text = "돼지고추장 · 냉면", color = rgb(236, 214, 158), y = 0.72, sy = 0.34 },
	}, { lit = false })

	-- 8각형 부조 명판 헬퍼(0° + 45° 정사각 중첩으로 정팔각형 부조 구현 + 좌우 리본 띠 — AUDIT 133-32!)
	local function octagonPlaque(sf: Dress.Face, pu: number, pv: number, sz: number)
		local rimLook: Dress.Look = { color = rgb(186, 162, 118), material = METAL }
		local faceLook: Dress.Look = { color = rgb(240, 232, 212), material = SMOOTH }
		local ribLook: Dress.Look = { color = rgb(148, 52, 46), material = METAL }
		local rimPieces: { BasePart } = {}
		local facePieces: { BasePart } = {}
		for _, ang in { 0, math.pi / 4 } do
			local rPart =
				Dress.box(sf, "OctagonRimPiece", pu, pv, 0.28, sz + 0.14, sz + 0.14, 0.10, rimLook)
			rPart.CFrame = sf.cf * CFrame.new(V(pu, pv, 0.28) * SPM) * CFrame.Angles(0, 0, ang)
			table.insert(rimPieces, rPart)
			local fPart = Dress.box(sf, "OctagonFacePiece", pu, pv, 0.31, sz, sz, 0.08, faceLook)
			fPart.CFrame = sf.cf * CFrame.new(V(pu, pv, 0.31) * SPM) * CFrame.Angles(0, 0, ang)
			table.insert(facePieces, fPart)
		end
		local rimU = Dress.weld(rimPieces, "OctagonRim", rimLook)
		rimU.CanCollide = false
		rimU.Parent = sf.parent
		local faceU = Dress.weld(facePieces, "OctagonFace", faceLook)
		faceU.CanCollide = false
		faceU.Parent = sf.parent
		-- 좌·우 소형 리본 탭
		for _, s in { -1, 1 } do
			Dress.box(sf, "PlaqueRibbon", pu + s * (sz * 0.68), pv, 0.29, 0.34, 0.22, 0.05, ribLook)
			Dress.box(
				sf,
				"PlaqueRibbonTrim",
				pu + s * (sz * 0.68),
				pv,
				0.32,
				0.30,
				0.04,
				0.02,
				goldLine
			)
		end
		Dress.sign(sf, pu, pv, 0.365, sz * 1.06, sz * 0.94, nil, {
			{ text = "1975", color = rgb(74, 42, 36), y = 0.24, sy = 0.26, thick = 0.02 },
			{ text = "팔각정", color = rgb(74, 42, 36), y = 0.64, sy = 0.50, thick = 0.035 },
		}, { lit = true })
	end

	-- 남·서 코너 랩 갈색 1층 띠간판 + 상·하 석재 몰딩 띠 + 팔각 부조 명판 + 리본 + 메뉴 목록
	for _, sf in { F, L } do
		Dress.box(sf, "WineCorniceTop", 0, 3.60, 0.22, sf.width + 0.16, 0.12, 0.20, stone)
		Dress.box(sf, "WineBand", 0, 3.06, 0.20, sf.width + 0.08, 0.98, 0.14, wine)
		Dress.box(sf, "WineCorniceBot", 0, 2.52, 0.22, sf.width + 0.16, 0.12, 0.20, stone)
	end
	octagonPlaque(F, -0.55, 3.06, 1.12)
	Dress.sign(F, -3.55, 3.06, 0.29, 3.25, 0.66, nil, {
		{ text = "닭불고기\n석쇠구이전문점", color = rgb(242, 234, 218), sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, -h + 1.45, 3.06, 0.29, 1.85, 0.76, nil, {
		{ text = "돼지소금\n맑은뼈탕\n갈비탕", color = rgb(242, 234, 218), sy = 0.82 },
	}, { lit = false })
	Dress.sign(F, h - 1.45, 3.06, 0.29, 1.85, 0.76, nil, {
		{
			text = "닭불고기\n돼지간장\n돼지고추장",
			color = rgb(242, 234, 218),
			sy = 0.82,
		},
	}, { lit = false })

	-- 2층 대형 창 + 양끝 3단 세로 환기창 + 선명한 원형 장식 점 3개(AUDIT 133-32: dots on the 2F glass!)
	detailWin(
		F,
		0,
		5.42,
		b.W - 3.6,
		2.08,
		{ frame = rgb(198, 200, 204), glass = rgb(68, 98, 110), cols = 4, innerSash = true }
	)
	for _, s in { -1, 1 } do
		detailWin(
			F,
			s * (h - 1.05),
			5.42,
			1.05,
			2.08,
			{ frame = rgb(198, 200, 204), glass = rgb(64, 92, 104), cols = 1, rows = 3 }
		)
	end
	for _, du in { -4.4, -1.5, 4.1 } do
		local disc = Dress.box(F, "MoonArtDisc", du, 5.48, 0.14, 0.03, 1.18, 1.18, {
			color = if du < -2
				then rgb(206, 68, 54)
				elseif du < 0 then rgb(42, 122, 134)
				else rgb(228, 186, 56),
			material = SMOOTH,
		})
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = F.cf * CFrame.new(V(du, 5.48, 0.14) * SPM) * CFrame.Angles(0, math.pi / 2, 0)
	end

	-- 서쪽 코너면(L): 흰 기둥 + 팔각 부조 명판 + 2층 창
	glazing(L, -hl + 0.55, hl - 0.55, 0.14, 2.46, 3, rgb(58, 42, 40), rgb(44, 48, 52), true, 0.14)
	for _, pu in { -hl + 0.36, 0, hl - 0.36 } do
		Dress.box(L, "WhiteBayPierL", pu, 1.26, 0.18, 0.40, 2.52, 0.14, whitePier)
	end
	octagonPlaque(L, 0, 3.06, 1.08)
	detailWin(
		L,
		0,
		5.42,
		L.width - 1.6,
		2.08,
		{ frame = rgb(198, 200, 204), glass = rgb(68, 98, 110), cols = 3, innerSash = true }
	)
	addrPlate(F, -h + 0.42, 2.15, "133-32", 0.24)
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 2, CHARCOAL, L)
end

-- =============================================================================
-- 25. 강남1길 133-33 — 「PARIS BAGUETTE」 (OWNER PRIORITY #1, 45° NE 코너 모깎기 실측 완전 보수!)
-- 근거: 소유자 제공 코너 사진 + PAIRS/Gangnam1East__강남1길_133-33.jpg + 네이버 거리뷰
--   (P6tJIDQm2vgGBdEQluQEjg:286, DfYC4G_06kxZOqwvT7uBPw:269, MexhiJyU1frfJLfy7xua5A:180,
--    Tp2mZQUSPKZlSj18Susqig:180, TNDqt8Bw8OVnBM8mbW7Wbw:225, nZX6de-zX3jbfQMWsGnjQw:263).
-- 실측 필수 항목 전부 반영:
--   1. 전층(1~3층+파라펫) 북동(NE) 45° 모깎기 코너 출입구(CUT=2.60m, C.width=3.68m; ShopFloor 보행 100% 개방!)
--   2. 45° 코너 출입구 내부: 좌·우 음영 베이지-그레이 화강석 기둥 + 연속 네이비 베이스/차콜 기단(68,70,74) +
--      3단 화강석 계단(1단 전폭 연회색 + 2·3단 좌 흑/우 회 투톤) + 매트 + 개방형 양개 유리문 +
--      코너 전용 네이비 리브 어닝(흰색 타원 크레스트) + 좌측 세로 발광 음료 라이트박스 + 우측 슬림 스탠드!
--   3. 3면 연속(F→45° C→R) 45° 정밀 연귀 로열네이비 랩 파시아(구스넥 램프 없음) + 밝은 베이지 화강석 코니스 +
--      판 높이 64% 야간 발광 흰색 'PARIS BAGUETTE'(F·R) 및 45° 코너 기하 'B' 엠블럼(70%)!
--   4. 동면(F): 출입문 없음! 2개 분리 네이비 리브 어닝 + 연속 네이비 베이스 패널 + 차콜 기단 +
--      좌측 매입 계단실('133-33' 파란 번호판·우수관) + 남측 틈새 회색 철제 창고 + 동면 한정 콘크리트 주차 앞마당!
--   5. 북면(R, 강남5길): 2개 분리 네이비 리브 어닝(넓은 쇼케이스+서측 보조창) + 네이비 베이스 + 차콜 기단!
--   6. granite_panel 음영 톤(162,156,148, 수동 줄눈 0건!) + 자연 유리 톤(glassTone 호환) + 정치현수막/전화/로고 0건!
-- =============================================================================
Gangnam1East["강남1길 133-33"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(162, 156, 148), family = "granite_panel" }
	local plinthDark: Dress.Look = { color = rgb(68, 70, 74), family = "granite_panel" }
	local navyCol = rgb(16, 36, 84)
	local awningNavy = rgb(24, 62, 146)
	local navyLook: Dress.Look = { color = navyCol, family = "metal_panel" }
	local navyTrim: Dress.Look = { color = rgb(28, 56, 114), material = METAL }
	local shedSteel: Dress.Look = { color = rgb(146, 150, 156), family = "metal_panel" }
	local winGlass = rgb(84, 104, 118)
	local stepBlack: Dress.Look = { color = rgb(40, 42, 46), family = "granite_panel" }
	local stepGrey: Dress.Look = { color = rgb(172, 172, 170), family = "granite_panel" }

	local hasShop = model:FindFirstChild("ShopFloor") ~= nil
	local b = if hasShop
		then safeOpen(model, { noRoofGear = true })
		else safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back -- F=E(084), R=N(354 코너), L=S(43 틈새)
	local h, hr, TOP, CUT = b.W / 2, R.width / 2, 10.2, 2.60
	local split = -3.75 -- 좌측 좁은 매입 계단실(-h..-3.75) / 우측 파리바게뜨(-3.75..h-CUT)

	-- 2~3층 본체 + 옥상 파라펫·코핑 전층 북동(NE = R의 좌측 -hr) 45° 모깎기!
	local C = Dress.cutMass(R, "UpperBody", -hr, hr, 3.45, TOP, b.W, CUT, stone)
	Dress.cutMass(R, "ParapetCut", -hr, hr, TOP, TOP + 0.52, b.W, CUT, stone)
	Dress.cutMass(
		R,
		"ParapetCapCut",
		-hr,
		hr,
		TOP + 0.52,
		TOP + 0.62,
		b.W,
		CUT,
		{ color = CHARCOAL, material = METAL }
	)
	roofGear(b, TOP, stone, -h + 2.2)

	-- 1층 실내(ShopFloor) 를 45° NE 코너 출입구(C) 에 맞춰 깔끔하게 트림하고 출입문을 C 로 이설!
	local r0, r1 = roomSpanU(b)
	if hasShop then
		stripExtra(model)
		stripShellFront(model)
		local floorColor = rgb(164, 128, 92)
		local ceilColor = rgb(244, 243, 240)
		local floorMat: Enum.Material = WOOD
		local toRemove: { Instance } = {}
		for _, child in model:GetChildren() do
			if not child:IsA("BasePart") then
				continue
			end
			local cname = child.Name
			if
				cname == "StorefrontCollider_1"
				or cname == "StorefrontCollider_2"
				or cname == "EntranceDoorFrame"
				or cname == "EntranceHandle"
				or cname == "EntranceStep"
				or cname == "GroundFillerE"
				or cname == "GroundFillerB"
			then
				table.insert(toRemove, child)
			elseif cname == "EntranceDoorGlass" then
				-- ShopPlan.resolveDoor & ShopFit 이 인식할 진짜 45° NE 코너 출입문(충돌 없음, 계단 상단 y=0.27 밀착!)
				child.Size = V(1.98, 2.26, 0.04) * SPM
				child.CFrame = C.cf * CFrame.new(V(0, 1.40, 0.04) * SPM)
				child.CanCollide = false
			elseif cname == "ShopFloor" then
				floorColor = child.Color
				floorMat = child.Material
				local keepD = math.max(1.0, b.D - CUT - 0.2)
				local roomW = r1 - (r0 + 0.2)
				local roomMidU = (r0 + 0.2 + r1) * 0.5
				local pos = (F.cf * CFrame.new(V(roomMidU, 0.02, -(CUT + b.D - 0.2) * 0.5) * SPM)).Position
				child.Size = V(roomW, 0.04, keepD) * SPM
				child.CFrame = CFrame.new(pos) * child.CFrame.Rotation
			elseif cname == "ShopCeiling" then
				ceilColor = child.Color
				local keepD = math.max(1.0, b.D - CUT - 0.2)
				local roomW = r1 - (r0 + 0.2)
				local roomMidU = (r0 + 0.2 + r1) * 0.5
				local pos = (F.cf * CFrame.new(V(roomMidU, 3.185, -(CUT + b.D - 0.2) * 0.5) * SPM)).Position
				child.Size = V(roomW, 0.03, keepD) * SPM
				child.CFrame = CFrame.new(pos) * child.CFrame.Rotation
			elseif
				cname == "ShellSideE"
				or cname == "ShellSideW"
				or cname == "ShopLiningL"
				or cname == "ShopLiningR"
			then
				-- 북측(R, 강남5길) 쇼케이스 창을 가리지 않도록 북쪽 불투명 내벽·쉘 제거(Side1FR + FrontColliderR 로 완전 대체)
				local rel = F.cf:PointToObjectSpace(child.Position) / SPM
				if rel.X > h * 0.45 then
					table.insert(toRemove, child)
				end
			end
		end
		for _, dead in toRemove do
			dead:Destroy()
		end
		-- 모깎기 앞쪽 바닥·천장 연속 마감(R.cf 기준 Dress.cutMass 와 100% 동일한 삼각 쐐기!)
		local floorLook: Dress.Look = { color = floorColor, material = floorMat }
		local ceilLook: Dress.Look = { color = ceilColor }
		Dress.mass(F, "ShopFloorFront", r0 + 0.2, h - CUT, 0, 0.04, 0.04, CUT, floorLook)
		Dress.box(
			F,
			"ShopCeilFront",
			(r0 + 0.2 + h - CUT) * 0.5,
			3.185,
			-(0.04 + CUT) * 0.5,
			(h - CUT) - (r0 + 0.2),
			0.03,
			CUT - 0.04,
			ceilLook
		)
		local floorWedge = Instance.new("WedgePart")
		floorWedge.Name = "ShopFloorChamfer"
		floorWedge.Anchored = true
		floorWedge.CanCollide = true
		floorWedge.CanTouch = false
		floorWedge.Size = V(0.04, CUT, CUT) * SPM
		floorWedge.CFrame = R.cf
			* CFrame.fromMatrix(
				V(-hr + CUT * 0.5, 0.02, -CUT * 0.5) * SPM,
				Vector3.yAxis,
				Vector3.zAxis,
				Vector3.xAxis
			)
		floorWedge.Color = floorColor
		floorWedge.Material = floorMat
		floorWedge.Parent = b.folder
		local ceilWedge = floorWedge:Clone()
		ceilWedge.Name = "ShopCeilChamfer"
		ceilWedge.CanCollide = false
		ceilWedge.Size = V(0.03, CUT, CUT) * SPM
		ceilWedge.CFrame = R.cf
			* CFrame.fromMatrix(
				V(-hr + CUT * 0.5, 3.185, -CUT * 0.5) * SPM,
				Vector3.yAxis,
				Vector3.zAxis,
				Vector3.xAxis
			)
		ceilWedge.Color = ceilColor
		ceilWedge.Material = SMOOTH
		ceilWedge.Parent = b.folder

		-- 45° NE 코너 출입구(C) 통행 장애물 정리 + 계단실 쪽 필러(FillerE) 마감
		clearDoorAisle(model, C, 0)
		if r0 > -h + 0.05 then
			Dress.mass(F, "FillerE", -h, r0, 0, 3.45, 0, b.D, stone)
		end
		if b.D > 12.05 then
			Dress.mass(F, "FillerB", r0, r1, 0, 3.45, 12.0, b.D, stone)
		end
		Dress.wall(L, "Side1FL", -L.width * 0.5, L.width * 0.5, 0, 3.45, 0.12, stone)
		Dress.wall(B, "Side1FB", -B.width * 0.5, B.width * 0.5, 0, 3.45, 0.12, stone)
	else
		Dress.cutMass(R, "Ground1F", -hr, hr, 0, 3.45, b.W, CUT, stone)
	end

	-- 45° 모깎기 연귀(miter) 정밀 연장 계수: tan(22.5°) = 0.41421356
	local tan225 = math.tan(math.rad(22.5))
	local mWall = 0.14 * tan225 -- 0.058 m (Front1F/Side1FR/CornerPier w=0.14)
	local mBase = 0.22 * tan225 -- 0.091 m (Plinth/NavyBase w_front=0.22)
	local mMold = 0.23 * tan225 -- 0.095 m (NavyBaseMolding w_front=0.23)
	local mFascia = 0.26 * tan225 -- 0.108 m (NavyFascia w_front=0.26)
	local mTrim = 0.2675 * tan225 -- 0.111 m (FasciaTrim w_front=0.2675)
	local mCornice = 0.28 * tan225 -- 0.116 m (StoneCornice w_front=0.28)
	local corniceLook: Dress.Look = { color = rgb(206, 202, 194), family = "granite_panel" }

	-- ── (A) 동면(F, 강남1길): 출입문 없음! 2개 쇼케이스 창 + 연속 네이비 베이스 + 차콜 기단 + 분리 어닝 2개 ──
	local fEnd = h - CUT -- +4.85 (45° 모깎기 시작점)
	if hasShop then
		Dress.wall(F, "Front1F", -h, fEnd + mWall, 0, 3.45, 0.14, stone, {
			{ u0 = -3.55, u1 = 0.35, v0 = 0.74, v1 = 2.52 },
			{ u0 = 0.76, u1 = fEnd - 0.20, v0 = 0.74, v1 = 2.52 },
		})
		local colF = Dress.box(
			F,
			"FrontColliderF",
			(r0 + fEnd) * 0.5,
			1.26,
			0.04,
			fEnd - r0,
			2.52,
			0.14,
			stone,
			true
		)
		colF.Transparency = 1
		colF.CastShadow = false
		colF.CanQuery = false
	end
	glazing(F, -3.55, 0.35, 0.74, 2.52, 2, navyCol, winGlass, not hasShop, 0.12)
	glazing(F, 0.76, fEnd - 0.20, 0.74, 2.52, 2, navyCol, winGlass, not hasShop, 0.12)
	-- 연속 로열네이비 베이스 패널(v=0.20..0.74) + 하단 짙은 차콜 화강석 기단(v=0..0.20) + 중앙 분할 기둥
	local fBase0, fBase1 = split + 0.10, fEnd + mBase
	local fBaseSpan, fBaseMid = fBase1 - fBase0, (fBase0 + fBase1) * 0.5
	Dress.box(F, "PlinthDarkF", fBaseMid, 0.10, 0.17, fBaseSpan, 0.20, 0.10, plinthDark)
	Dress.box(F, "NavyBasePanelF", fBaseMid, 0.47, 0.17, fBaseSpan, 0.54, 0.10, navyLook)
	Dress.box(
		F,
		"NavyBaseMoldingF",
		(fBase0 + fEnd + mMold) * 0.5,
		0.74,
		0.20,
		(fEnd + mMold) - fBase0,
		0.045,
		0.06,
		navyTrim
	)
	Dress.box(F, "AwningDividerPierF", 0.55, 1.64, 0.16, 0.42, 1.84, 0.12, navyLook)
	-- 2개의 분리형 밝은 네이비 주름 리브 어닝 + 중앙 흰색 타원 크레스트(AUDIT 133-33: bright navy with folds!)
	ribbedAwning(
		F,
		-1.60,
		2.60,
		3.92,
		0.78,
		0.36,
		awningNavy,
		{ crest = true, pleats = true, wOff = 0.14 }
	)
	ribbedAwning(
		F,
		2.70,
		2.60,
		3.92,
		0.78,
		0.36,
		awningNavy,
		{ crest = true, pleats = true, wOff = 0.14 }
	)

	-- ── (B) 북면(R, 강남5길): 2개 쇼케이스 창 + 연속 네이비 베이스 + 차콜 기단 + 분리 어닝 2개 ──
	local rStart = -hr + CUT -- -2.55 (45° 모깎기 끝점)
	if hasShop then
		Dress.wall(R, "Side1FR", rStart - mWall, hr, 0, 3.45, 0.14, stone, {
			{ u0 = rStart + 0.20, u1 = 2.45, v0 = 0.74, v1 = 2.52 },
			{ u0 = 2.92, u1 = hr - 0.20, v0 = 0.74, v1 = 2.52 },
		})
		local colR = Dress.box(
			R,
			"FrontColliderR",
			(rStart + hr) * 0.5,
			1.26,
			0.04,
			hr - rStart,
			2.52,
			0.14,
			stone,
			true
		)
		colR.Transparency = 1
		colR.CastShadow = false
		colR.CanQuery = false
	end
	glazing(R, rStart + 0.20, 2.45, 0.74, 2.52, 3, navyCol, winGlass, not hasShop, 0.12)
	glazing(R, 2.92, hr - 0.20, 0.74, 2.52, 1, navyCol, winGlass, not hasShop, 0.12)
	local rBase0, rBase1 = rStart - mBase, hr - 0.06
	local rBaseSpan, rBaseMid = rBase1 - rBase0, (rBase0 + rBase1) * 0.5
	Dress.box(R, "PlinthDarkR", rBaseMid, 0.10, 0.17, rBaseSpan, 0.20, 0.10, plinthDark)
	Dress.box(R, "NavyBasePanelR", rBaseMid, 0.47, 0.17, rBaseSpan, 0.54, 0.10, navyLook)
	Dress.box(
		R,
		"NavyBaseMoldingR",
		(rStart - mMold + rBase1) * 0.5,
		0.74,
		0.20,
		rBase1 - (rStart - mMold),
		0.045,
		0.06,
		navyTrim
	)
	Dress.box(R, "AwningDividerPierR", 2.68, 1.64, 0.16, 0.44, 1.84, 0.12, navyLook)
	ribbedAwning(
		R,
		0.05,
		2.60,
		4.78,
		0.72,
		0.34,
		awningNavy,
		{ crest = true, pleats = true, wOff = 0.14 }
	)
	ribbedAwning(
		R,
		3.93,
		2.60,
		1.98,
		0.68,
		0.32,
		awningNavy,
		{ crest = true, pleats = true, wOff = 0.14 }
	)

	-- ── (C) 45° NE 코너 출입구(C, 소유자 사진 핵심!): 좌·우 베이지 화강석 기둥 + 연속 네이비 베이스 + 3단 흑/회 계단 + 개방 출입문 + 코너 어닝 + 라이트박스 ──
	local ch = C.width * 0.5 -- 1.838
	local pierW = (ch + mWall) - 1.02 -- 0.876 (F/R 0.14 면과 45° 정밀 연귀!)
	local pierBaseW = (ch + mBase) - 1.02
	local pierMoldW = (ch + mMold) - 1.02
	-- 좌·우 따뜻한 음영 베이지-그레이 화강석 코너 기둥(0..3.45) + F·R과 100% 연속되는 네이비 베이스(0.20..0.74) & 차콜 기단(0..0.20)
	for _, sgn in { -1, 1 } do
		local pu = sgn * (1.02 + pierW * 0.5)
		local pbu = sgn * (1.02 + pierBaseW * 0.5)
		local pmu = sgn * (1.02 + pierMoldW * 0.5)
		Dress.box(C, "CornerPier", pu, 1.725, -0.04, pierW, 3.45, 0.36, stone, true)
		Dress.box(C, "CornerPierPlinth", pbu, 0.10, 0.17, pierBaseW, 0.20, 0.10, plinthDark)
		Dress.box(C, "CornerPierBase", pbu, 0.47, 0.17, pierBaseW, 0.54, 0.10, navyLook)
		Dress.box(C, "CornerPierTrim", pmu, 0.74, 0.20, pierMoldW, 0.045, 0.06, navyTrim)
	end
	-- 출입문 상단 헤더 보(v=2.56..3.45) + 코너 전용 밝은 네이비 주름 리브 어닝(흰색 타원 크레스트)
	Dress.box(C, "CornerHeader", 0, 3.005, -0.04, 2.08, 0.89, 0.36, stone, true)
	ribbedAwning(
		C,
		0,
		2.60,
		2.04,
		0.72,
		0.34,
		awningNavy,
		{ crest = true, pleats = true, wOff = 0.14 }
	)
	-- 출입문 틀(양측 수직 문틀 + 트랜섬 + 쌍 크롬 손잡이 + 좌·우 하단 그래픽 포스터; 통로 100% 무충돌 개방!)
	Dress.box(C, "CornerDoorJambL", -1.00, 1.41, 0.06, 0.06, 2.30, 0.10, navyLook)
	Dress.box(C, "CornerDoorJambR", 1.00, 1.41, 0.06, 0.06, 2.30, 0.10, navyLook)
	Dress.box(C, "CornerDoorHead", 0, 2.54, 0.06, 2.06, 0.07, 0.10, navyLook)
	Dress.box(C, "CornerDoorTransom", 0, 2.22, 0.06, 2.00, 0.05, 0.07, navyLook)
	for _, sgn in { -1, 1 } do
		Dress.box(
			C,
			"CornerDoorHandle",
			sgn * 0.10,
			1.24,
			0.085,
			0.032,
			0.46,
			0.055,
			{ color = STAINLESS, material = METAL }
		)
		-- 유리 양옆 하단 깔끔한 블루/코랄 음료·빵 안내 그래픽 패널(비충돌, 로고·전화 0건!)
		Dress.box(
			C,
			"CornerGlassPoster",
			sgn * 0.66,
			1.04,
			0.07,
			0.52,
			0.72,
			0.014,
			{ color = if sgn < 0 then rgb(42, 128, 198) else rgb(36, 118, 178) }
		)
		Dress.box(
			C,
			"CornerPosterAccent",
			sgn * 0.66,
			0.92,
			0.08,
			0.36,
			0.32,
			0.012,
			{ color = if sgn < 0 then rgb(236, 176, 48) else rgb(216, 74, 72) }
		)
	end
	local cLamp = Dress.box(C, "CornerEntryLight", 0, 2.52, 0.18, 0.30, 0.04, 0.14, {
		color = WARM_BULB,
		material = Enum.Material.Neon,
	})
	Geometry.nightLight(cLamp, Enum.NormalId.Bottom, 130, 7, 1.4, WARM_BULB)

	-- 3단 화강석 계단(1단 전폭 연회색 + 2·3단 좌측 흑색/우측 연회색 투톤 — 소유자 사진 실측 일치!) + 내부 단차 + 매트
	Dress.box(C, "CornerStep_1", 0, 0.045, 0.76, 2.04, 0.09, 0.28, stepGrey, true)
	local upperSteps = {
		{ idx = 2, yH = 0.18, z0 = 0.34, z1 = 0.62 },
		{ idx = 3, yH = 0.27, z0 = -0.08, z1 = 0.34 },
	}
	for _, sp in upperSteps do
		local zm = (sp.z0 + sp.z1) * 0.5
		local zd = sp.z1 - sp.z0
		Dress.box(
			C,
			"CornerStepL_" .. tostring(sp.idx),
			-0.51,
			sp.yH * 0.5,
			zm,
			1.02,
			sp.yH,
			zd,
			stepBlack,
			true
		)
		Dress.box(
			C,
			"CornerStepR_" .. tostring(sp.idx),
			0.51,
			sp.yH * 0.5,
			zm,
			1.02,
			sp.yH,
			zd,
			stepGrey,
			true
		)
	end
	Dress.box(C, "CornerInnerStep", 0, 0.095, -0.22, 2.04, 0.11, 0.28, stepGrey, true)
	Dress.box(C, "CornerDoormat", 0, 0.012, 1.14, 2.08, 0.024, 0.46, {
		color = rgb(34, 36, 40),
		material = FABRIC,
	})

	-- 좌측 베이지 기둥 앞 세로 발광 음료 라이트박스(소유자 사진 시그니처 소품, 로고·전화 0건!)
	local lbU, lbW = -1.36, 0.30
	Dress.box(
		C,
		"DrinkLightboxBase",
		lbU,
		0.04,
		lbW,
		0.58,
		0.08,
		0.26,
		{ color = CHARCOAL, material = METAL },
		true
	)
	Dress.box(
		C,
		"DrinkLightboxFrame",
		lbU,
		0.80,
		lbW,
		0.54,
		1.48,
		0.14,
		{ color = CHARCOAL, material = METAL },
		true
	)
	Dress.box(C, "DrinkLightboxFace", lbU, 0.82, lbW + 0.072, 0.46, 1.36, 0.016, {
		color = rgb(236, 238, 244),
		material = Enum.Material.Neon,
	})
	Dress.box(
		C,
		"DrinkGraphicTop",
		lbU,
		1.32,
		lbW + 0.084,
		0.34,
		0.10,
		0.012,
		{ color = rgb(44, 72, 134) }
	)
	Dress.box(
		C,
		"DrinkGraphicYellow",
		lbU - 0.10,
		0.72,
		lbW + 0.084,
		0.13,
		0.42,
		0.012,
		{ color = rgb(242, 198, 44) }
	)
	Dress.box(
		C,
		"DrinkGraphicAmber",
		lbU + 0.09,
		0.80,
		lbW + 0.084,
		0.13,
		0.44,
		0.012,
		{ color = rgb(228, 136, 38) }
	)
	Dress.box(
		C,
		"DrinkGraphicBerry",
		lbU + 0.02,
		0.48,
		lbW + 0.088,
		0.14,
		0.38,
		0.012,
		{ color = rgb(206, 38, 44) }
	)

	-- 우측 계단 끝 슬림 짙은 회색 금속 스탠드/프레임(소유자 사진 우측 소품, 기둥 2개 베이스 내부 완전 착좌!)
	local stU, stW = 1.26, 0.38
	Dress.box(
		C,
		"CornerStandBase",
		stU,
		0.02,
		stW,
		0.34,
		0.04,
		0.22,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.box(
		C,
		"CornerStandPostL",
		stU - 0.13,
		0.46,
		stW,
		0.032,
		0.84,
		0.032,
		{ color = STEEL, material = METAL }
	)
	Dress.box(
		C,
		"CornerStandPostR",
		stU + 0.13,
		0.46,
		stW,
		0.032,
		0.84,
		0.032,
		{ color = STEEL, material = METAL }
	)
	Dress.box(
		C,
		"CornerStandBar",
		stU,
		0.88,
		stW,
		0.292,
		0.032,
		0.032,
		{ color = STEEL, material = METAL }
	)

	-- ── (D) 3면 연속 45° 연귀 로열네이비 랩 파시아 + 밝은 베이지 화강석 코니스(F → C → R, 구스넥 램프 없음!) ──
	-- 밝은 베이지 화강석 수평 코니스 선반(v=2.66, 3면 45° 정밀 연귀!)
	local fCorn0, fCorn1 = split + 0.04, fEnd + mCornice
	local rCorn0, rCorn1 = rStart - mCornice, hr
	Dress.box(
		F,
		"StoneCorniceF",
		(fCorn0 + fCorn1) * 0.5,
		2.66,
		0.15,
		fCorn1 - fCorn0,
		0.14,
		0.26,
		corniceLook
	)
	Dress.box(C, "StoneCorniceC", 0, 2.66, 0.15, C.width + mCornice * 2, 0.14, 0.26, corniceLook)
	Dress.box(
		R,
		"StoneCorniceR",
		(rCorn0 + rCorn1) * 0.5,
		2.66,
		0.15,
		rCorn1 - rCorn0,
		0.14,
		0.26,
		corniceLook
	)
	-- 3면 연속 로열네이비 파시아(0.90m 높이 v=2.74..3.64 — AUDIT 133-33: main sign band is taller 0.9 m!) + 상·하·좌우 흰색 테두리
	local fFas0, fFas1 = split + 0.06, fEnd + mFascia
	local rFas0, rFas1 = rStart - mFascia, hr - 0.04
	local fFasMid, fFasSpan = (fFas0 + fFas1) * 0.5, fFas1 - fFas0
	local rFasMid, rFasSpan = (rFas0 + rFas1) * 0.5, rFas1 - rFas0
	Dress.box(F, "NavyFasciaF", fFasMid, 3.19, 0.13, fFasSpan, 0.90, 0.26, navyLook)
	Dress.box(C, "NavyFasciaC", 0, 3.19, 0.13, C.width + mFascia * 2, 0.90, 0.26, navyLook)
	Dress.box(R, "NavyFasciaR", rFasMid, 3.19, 0.13, rFasSpan, 0.90, 0.26, navyLook)
	local trimLook: Dress.Look = { color = OFF_WHITE, material = METAL }
	local fTr1, rTr0 = fEnd + mTrim, rStart - mTrim
	local fTrMid, fTrSpan = (fFas0 + fTr1) * 0.5, fTr1 - fFas0
	local rTrMid, rTrSpan = (rTr0 + rFas1) * 0.5, rFas1 - rTr0
	for _, spec in { { name = "Bot", v = 2.745 }, { name = "Top", v = 3.635 } } do
		Dress.box(
			F,
			"FasciaTrim" .. spec.name .. "F",
			fTrMid,
			spec.v,
			0.255,
			fTrSpan,
			0.028,
			0.025,
			trimLook
		)
		Dress.box(
			C,
			"FasciaTrim" .. spec.name .. "C",
			0,
			spec.v,
			0.255,
			C.width + mTrim * 2,
			0.028,
			0.025,
			trimLook
		)
		Dress.box(
			R,
			"FasciaTrim" .. spec.name .. "R",
			rTrMid,
			spec.v,
			0.255,
			rTrSpan,
			0.028,
			0.025,
			trimLook
		)
	end
	Dress.box(F, "FasciaTrimEndF", fFas0 + 0.014, 3.19, 0.255, 0.028, 0.90, 0.025, trimLook)
	Dress.box(R, "FasciaTrimEndR", rFas1 - 0.014, 3.19, 0.255, 0.028, 0.90, 0.025, trimLook)
	-- 야간 발광 흰색 채널 문자: F·R 'PARIS BAGUETTE' (판 높이 68%) + 45° 코너 C 'B' 엠블럼(74%)
	fitSignCanvas(
		Dress.sign(
			F,
			(split + 0.25 + fEnd - 0.15) * 0.5,
			3.19,
			0.275,
			(fEnd - 0.15) - (split + 0.25),
			0.84,
			nil,
			{
				{ text = "PARIS BAGUETTE", color = WHITE, sy = 0.68, thick = 0.036 },
			},
			{ lit = true }
		),
		124
	)
	fitSignCanvas(
		Dress.sign(C, 0, 3.19, 0.275, C.width - 0.30, 0.84, nil, {
			{ text = "B", color = WHITE, sy = 0.74, thick = 0.038 },
		}, { lit = true }),
		124
	)
	fitSignCanvas(
		Dress.sign(
			R,
			(rStart + 0.15 + hr - 0.25) * 0.5,
			3.19,
			0.275,
			(hr - 0.25) - (rStart + 0.15),
			0.84,
			nil,
			{
				{ text = "PARIS BAGUETTE", color = WHITE, sy = 0.68, thick = 0.036 },
			},
			{ lit = true }
		),
		124
	)

	-- ── (E) 좌측 좁고 깊은 매입 계단실 출입구 + '133-33' 파란 번호판 + 우수관 + 남측 이웃 틈새 회색 철제 창고 ──
	local stairU = -h + 1.45
	recessedEntry(F, stairU, 0.14, 1.24, 2.46, {
		frame = CHARCOAL,
		portalLook = stone,
		w = 0.14,
		steps = 1,
		doubleDoor = false,
	})
	addrPlate(F, stairU + 1.12, 1.85, "133-33", 0.16)
	downspout(F, -h + 0.16, 0.08, TOP, 0.08, STEEL)

	-- 남측 이웃(강남6길 43, 간극 2.55m) 틈새 회색 철제 창고(L face, w=0.06..1.82 -> 0.73m 여유!)
	local shedU = b.D / 2 - 1.35
	Dress.box(L, "GapSteelShed", shedU, 1.18, 0.94, 2.35, 2.36, 1.76, shedSteel, true)
	local shedRoof = Dress.box(
		L,
		"GapShedRoof",
		shedU,
		2.38,
		0.96,
		2.50,
		0.10,
		1.92,
		{ color = CHARCOAL, material = METAL }
	)
	shedRoof.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	Dress.box(
		L,
		"GapShedDoorFrame",
		shedU + 1.18,
		1.06,
		0.94,
		0.06,
		2.02,
		1.12,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.box(
		L,
		"GapShedDoor",
		shedU + 1.20,
		1.04,
		0.94,
		0.05,
		1.94,
		1.02,
		{ color = rgb(164, 168, 174), material = METAL }
	)
	Dress.box(
		L,
		"GapShedKnob",
		shedU + 1.24,
		1.02,
		1.32,
		0.07,
		0.07,
		0.07,
		{ color = STAINLESS, material = METAL }
	)
	Dress.box(
		L,
		"GapBucket",
		shedU + 1.38,
		0.18,
		0.24,
		0.32,
		0.36,
		0.32,
		{ color = OFF_WHITE, material = SMOOTH }
	)

	-- ── (F) 2·3층 음영 베이지-그레이 화강석 창호 + 동면 2~3층 대형 무지 빨간 배너 프레임(AUDIT 133-33: plain red without portrait or name!) ──
	for _, v in { 5.22, 8.42 } do
		detailWin(
			F,
			-4.75,
			v,
			2.35,
			1.54,
			{ frame = CHARCOAL, glass = winGlass, cols = 2, w = 0, innerSash = true }
		)
		detailWin(
			F,
			0.65,
			v,
			6.25,
			1.66,
			{ frame = CHARCOAL, glass = winGlass, cols = 4, w = 0, hopper = true }
		)
		detailWin(
			C,
			0,
			v,
			2.10,
			1.58,
			{ frame = CHARCOAL, glass = winGlass, cols = 2, w = 0, innerSash = true }
		)
		detailWin(
			R,
			1.35,
			v,
			6.15,
			1.58,
			{ frame = CHARCOAL, glass = winGlass, cols = 3, w = 0, innerSash = true }
		)
	end
	-- 2~3층 동면 대형 무지 빨간 배너 + 알루미늄 프레임(창대 0.18m 앞쪽 w=0.21 배치해 간섭 0건! 인물·이름·기호·글자 100% 배제!)
	local bnU0, bnU1 = -h + 0.75, fEnd - 0.15
	local bnMid, bnW = (bnU0 + bnU1) * 0.5, bnU1 - bnU0
	local bnV0, bnV1 = 3.84, 9.85
	local bnVm, bnH = (bnV0 + bnV1) * 0.5, bnV1 - bnV0
	local bnFrameLook: Dress.Look = { color = STAINLESS, material = METAL }
	Dress.box(F, "PlainRedBannerCloth", bnMid, bnVm, 0.21, bnW - 0.14, bnH - 0.14, 0.024, {
		color = rgb(184, 34, 40),
		material = FABRIC,
	})
	Dress.box(F, "PlainRedBannerFrameT", bnMid, bnV1 - 0.04, 0.22, bnW, 0.08, 0.05, bnFrameLook)
	Dress.box(F, "PlainRedBannerFrameB", bnMid, bnV0 + 0.04, 0.22, bnW, 0.08, 0.05, bnFrameLook)
	Dress.box(F, "PlainRedBannerFrameL", bnU0 + 0.04, bnVm, 0.22, 0.08, bnH, 0.05, bnFrameLook)
	Dress.box(F, "PlainRedBannerFrameR", bnU1 - 0.04, bnVm, 0.22, 0.08, bnH, 0.05, bnFrameLook)
	-- 남측 옆벽(L, PAIRS 좌측 실측): 2·3층 세로 계단실 리본창 + 상부 처마 트림 + 실외기 + 우수관
	Dress.box(
		L,
		"SideEaveTrimL",
		0,
		TOP + 0.52,
		0.08,
		L.width + 0.10,
		0.16,
		0.16,
		{ color = CHARCOAL, material = METAL }
	)
	detailWin(L, b.D / 2 - 1.45, 6.85, 1.85, 5.85, {
		frame = CHARCOAL,
		glass = winGlass,
		cols = 2,
		rows = 4,
		stain = false,
	})
	detailWin(
		L,
		-1.65,
		5.22,
		1.85,
		1.38,
		{ frame = CHARCOAL, glass = winGlass, cols = 2, innerSash = true }
	)
	detailWin(
		L,
		-1.65,
		8.42,
		1.85,
		1.38,
		{ frame = CHARCOAL, glass = winGlass, cols = 2, innerSash = true }
	)
	acUnit(L, -3.55, 4.15, 0.04, 1.1, 1)
	downspout(L, -b.D / 2 + 0.24, 0.08, TOP, 0.06, CHARCOAL)

	-- 콘크리트 주차 앞마당(동면 F 모깎기 직전 h-CUT 까지만 배치해 NE 코너 계단·교차로 보도와 완전 이격!)
	forecourt(F, -h, fEnd, 2.50, {
		kind = "concrete",
		topY = 0.10,
		stallPitch = 2.85,
		kerb = true,
		greyPaverEdge = true,
	})
	cctvCam(C, -1.25, 2.52, 0.14)
	dressSideWalls(b, TOP, 3, CHARCOAL, L, R, b.back)
end

-- =============================================================================
-- 26. 강남1길 145-7: 단층 혼합 회색 자연석 식당 '청송약수 삼계탕·닭백숙'(옥상 목재 페르골라 + 반원 청록 차양 + 녹색 창 필름 + 화강석 계단·경사로)
-- 근거: PAIRS/Gangnam1East__강남1길_145-7.jpg (XlomMoKXrz:289°)
-- =============================================================================
Gangnam1East["강남1길 145-7"] = function(model: Model)
	local rubble: Dress.Look = { color = rgb(120, 118, 114), family = "slate_stone" }
	local rubbleLight: Dress.Look = { color = rgb(154, 150, 144), family = "slate_stone" }
	local rubbleDark: Dress.Look = { color = rgb(82, 80, 78), family = "slate_stone" }
	local pergolaWood: Dress.Look = { color = rgb(98, 66, 44), family = "wood_slat" }
	local b, hasShop, r0, r1, door = openGround(model, -1.6, 3.65, rubble)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 4.45

	-- 평지붕 + 옥상 목재 페르골라 스크린(기존 단순 박공지붕 제거 — AUDIT 145-7: timber pergola on the roof; remove the plain gable roof!)
	Dress.parapet(b, 3.65, TOP - 3.65, rubble, rgb(74, 72, 74))
	local pgPieces: { BasePart } = {}
	table.insert(
		pgPieces,
		Dress.box(F, "PergolaBeamTop", 0, TOP + 1.18, 0.14, b.W - 0.3, 0.14, 0.18, pergolaWood)
	)
	table.insert(
		pgPieces,
		Dress.box(F, "PergolaBeamMid", 0, TOP + 0.62, 0.14, b.W - 0.3, 0.10, 0.14, pergolaWood)
	)
	local nPg = math.max(8, math.floor((b.W - 0.5) / 0.42))
	for i = 0, nPg do
		local pu = -(b.W - 0.5) * 0.5 + (b.W - 0.5) * i / nPg
		table.insert(
			pgPieces,
			Dress.box(F, "PergolaSlat", pu, TOP + 0.64, 0.14, 0.08, 1.24, 0.10, pergolaWood)
		)
	end
	for i = 0, 5 do
		local ru = -(b.W - 1.2) * 0.5 + (b.W - 1.2) * i / 5
		table.insert(
			pgPieces,
			Dress.box(F, "PergolaRafter", ru, TOP + 1.24, -0.55, 0.12, 0.12, 1.65, pergolaWood)
		)
	end
	local pgMesh = Dress.weld(pgPieces, "RoofTimberPergola", pergolaWood)
	pgMesh.CanCollide = false
	pgMesh.Parent = F.parent

	-- 1층 혼합 회색 자연석 벽체 + 2톤 난적석 입체 블록(AUDIT 145-7: rubble stone wall in mixed greys!)
	frontShopWall(
		F,
		h,
		3.65,
		hasShop,
		r0,
		r1,
		door,
		-h + 2.25,
		h - 0.65,
		0.78,
		2.48,
		rubble,
		OFF_WHITE,
		rgb(52, 92, 76)
	)
	local lightBlocks: { BasePart } = {}
	local darkBlocks: { BasePart } = {}
	for row = 0, 1 do
		local bv = if row == 0 then 0.38 else 3.12
		local bu = -h + 2.55
		local idx = 0
		while bu < h - 0.95 do
			local skipDoor = row == 0 and math.abs(bu - door) < 1.28
			if not skipDoor then
				local bw = 0.46 + ((idx * 37) % 3) * 0.14
				local targetTbl = if (idx + row) % 2 == 0 then lightBlocks else darkBlocks
				local lk = if (idx + row) % 2 == 0 then rubbleLight else rubbleDark
				table.insert(
					targetTbl,
					Dress.box(F, "RubbleStone", bu, bv, 0.16, bw, 0.30, 0.04, lk)
				)
			end
			bu += 0.88
			idx += 1
		end
	end
	if #lightBlocks >= 2 then
		local lm = Dress.weld(lightBlocks, "RubbleMixLight", rubbleLight)
		lm.CanCollide = false
		lm.CastShadow = false
		lm.Parent = F.parent
	end
	if #darkBlocks >= 2 then
		local dm = Dress.weld(darkBlocks, "RubbleMixDark", rubbleDark)
		dm.CanCollide = false
		dm.CastShadow = false
		dm.Parent = F.parent
	end
	-- 1층 유리 녹색 필름(AUDIT 145-7: windows with green film, 출입문 비간섭!)
	for _, seg in { { -h + 2.35, door - 1.05 }, { door + 1.05, h - 0.75 } } do
		if seg[2] - seg[1] > 0.6 then
			local gf = Dress.box(
				F,
				"GreenWinFilm",
				(seg[1] + seg[2]) * 0.5,
				1.63,
				0.155,
				seg[2] - seg[1] - 0.08,
				1.62,
				0.012,
				{ color = rgb(88, 148, 116), material = SMOOTH }
			)
			gf.Transparency = 0.34
			gf.CastShadow = false
		end
	end
	dressShopDoor(F, door, 0.14)

	-- 진입 3단 넓은 화강석 계단 + 우측 경사로(ramp) + 안전 난간(AUDIT 145-7: granite steps with ramp!)
	for i = 1, 3 do
		local sh = 0.07 * (4 - i)
		Dress.box(
			F,
			"SamgyeStep",
			door,
			sh / 2,
			0.28 * i,
			2.45,
			sh,
			0.32,
			{ color = SILL_STONE, family = "granite_panel" },
			false
		)
	end
	local ramp = Instance.new("WedgePart")
	ramp.Name = "SamgyeEntryRamp"
	ramp.Anchored = true
	ramp.CanCollide = false
	ramp.Size = V(1.05, 0.21, 1.12) * SPM
	ramp.CFrame = F.cf
		* CFrame.new(V(door + 1.75, 0.105, 0.60) * SPM)
		* CFrame.Angles(0, math.pi, 0)
	ramp.Color = SILL_STONE
	ramp.Material = CONCRETE
	ramp.Parent = F.parent
	local railLook: Dress.Look = { color = CHARCOAL, material = METAL }
	local hrU = door + 2.30
	Dress.box(F, "RampRailPostTop", hrU, 0.50, 0.18, 0.04, 1.00, 0.04, railLook)
	Dress.box(F, "RampRailPostBot", hrU, 0.43, 1.14, 0.04, 0.86, 0.04, railLook)
	local railBar = Dress.box(F, "RampRailBar", hrU, 0.93, 0.66, 0.045, 0.045, 1.00, railLook)
	railBar.CFrame = F.cf
		* CFrame.new(V(hrU, 0.93, 0.66) * SPM)
		* CFrame.Angles(math.rad(8.3), 0, 0)

	-- 좌측 끝 자연석 담장 + 흑·금 장식 철대문 + 파란 145-7 번호판
	Dress.box(F, "SideGateWall", -h + 1.05, 1.35, 0.18, 1.85, 2.70, 0.22, rubbleDark)
	julietRail(F, -h + 1.05, 0.10, 1.15, 2.05, INK, 0.30, "LotFence")
	Dress.box(
		F,
		"GateGoldCrest",
		-h + 1.05,
		1.15,
		0.33,
		0.62,
		0.44,
		0.04,
		{ color = rgb(188, 152, 62), material = METAL }
	)
	addrPlate(F, -h + 2.08, 1.98, "145-7", 0.24)

	-- 반원 곡면 청록 폴리카보네이트 차양(AUDIT 145-7: turquoise half-round awning!) + 노란 간판 + 창문 하단 노란 띠
	curvedAwning(F, door, 2.86, 5.15, 0.88, 0.44, rgb(54, 166, 152), OFF_WHITE, 0.14)
	framedSign(F, -0.35, 3.68, 0.22, 8.15, 1.08, rgb(124, 114, 52), rgb(242, 222, 58), {
		{
			text = "청송약수",
			color = rgb(36, 76, 156),
			x = 0.24,
			sx = 0.34,
			sy = 0.72,
			thick = 0.035,
		},
		{
			text = "삼계탕",
			color = rgb(192, 42, 40),
			x = 0.54,
			sx = 0.28,
			sy = 0.78,
			thick = 0.035,
		},
		{
			text = "닭백숙",
			color = rgb(32, 92, 64),
			x = 0.82,
			sx = 0.28,
			sy = 0.78,
			thick = 0.035,
		},
	}, { border = 0.05, lamps = 3 })
	for _, su in { -5.35, 3.85 } do
		Dress.sign(F, su, 1.02, 0.22, 2.65, 0.34, rgb(236, 218, 68), {
			{ text = "청송약수 삼계탕 · 닭백숙", color = rgb(34, 72, 138), sy = 0.72 },
		}, { lit = false })
	end
	Dress.sign(F, door - 1.55, 1.58, 0.22, 0.86, 1.18, rgb(214, 232, 216), {
		{ text = "삼계탕\n한방삼계탕\n녹두삼계탕\n닭백숙", color = INK, sy = 0.76 },
	}, { lit = false })
	-- 낮은 자연석 화단 + 관목(placeShrub, 진입 계단·경사로와 완전 이격!)
	Dress.box(F, "StonePlanterBedL", -4.25, 0.20, 0.56, 2.20, 0.40, 0.54, rubbleDark, true)
	Dress.box(F, "StonePlanterBedR", 3.60, 0.20, 0.56, 3.25, 0.40, 0.54, rubbleDark, true)
	for _, pu in { -4.80, -3.70, 2.55, 3.75, 4.75 } do
		local posM, yaw = worldPosM(F, pu, 0.38, 0.56)
		MeshTemplates.placeShrub(F.parent, {
			positionM = posM,
			sizeM = V(0.85, 0.65, 0.68),
			yawRad = yaw,
			kind = "boxwood",
			color = rgb(62, 108, 48),
			role = "LandmarkShrub",
			name = "RubbleBedShrub",
			canCollide = false,
			castShadow = true,
		})
	end
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 1, CHARCOAL, nil)
end

-- =============================================================================
-- 27. 강남1길 145-10: 4층 필로티 상가 '정민빌딩'(개방 1층 필로티 주차장·실차량 + 검정 메쉬 띠 흰 간판 + 2층 3칸 녹색 창간판 + 세로 돌출간판)
-- 근거: PAIRS/Gangnam1East__강남1길_145-10.jpg + PAIRS/145-12.jpg (XlomMoKXrz:109°)
-- =============================================================================
Gangnam1East["강남1길 145-10"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = faceToward(b, V(-0.94, 0, -0.35))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, TOP = fw / 2, 12.6
	local darkMetal: Dress.Look = { color = rgb(38, 40, 44), family = "slate_stone" }
	local meshBlack: Dress.Look = { color = rgb(24, 26, 30), material = METAL }
	local whiteTower: Dress.Look = { color = rgb(214, 212, 208), family = "granite_panel" }
	local stonePortal: Dress.Look = { color = rgb(78, 72, 68), family = "slate_stone" }
	local split = -h + 2.75

	-- 깊은 1층 개방 필로티 차고(LobbyCore d=6.2..fd 후퇴 + 내부 바닥·조명 + 실제 주차 차량 1대!)
	Dress.mass(F, "StairTower", -h, split, 0, TOP, 0, fd, whiteTower)
	Dress.mass(F, "LobbyCore", split, h, 0, 3.55, 6.2, fd, darkMetal)
	Dress.box(F, "PilotiPierR", h - 0.36, 1.78, -0.36, 0.72, 3.55, 0.72, darkMetal, true)
	Dress.box(F, "PilotiPierRMid", h - 0.36, 1.78, -4.6, 0.72, 3.55, 0.72, darkMetal, true)
	local garFloor = Dress.box(
		F,
		"PilotiGarageFloor",
		(split + h) * 0.5,
		0.04,
		-3.1,
		h - split,
		0.08,
		6.2,
		{ color = rgb(134, 134, 132), material = CONCRETE },
		true
	)
	garFloor.CastShadow = false
	local garLight =
		Dress.box(F, "PilotiGarageLight", (split + h) * 0.5, 3.48, -2.6, 1.10, 0.05, 0.18, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
	Geometry.nightLight(garLight, Enum.NormalId.Bottom, 130, 8, 1.2, WARM_BULB)
	if Vehicles.hasMesh("sedan", 3) then
		local carPosM = (F.cf * CFrame.new(V(1.15, 0.08, -3.0) * SPM)).Position / SPM
		local carDir = V(F.cf.ZVector.X, 0, F.cf.ZVector.Z).Unit
		local carCF = CFrame.lookAt(carPosM * SPM, (carPosM + carDir) * SPM)
		local carModel = Vehicles.parkedVehicle("sedan", 1, carCF, F.parent, 3)
		carModel.Name = "PilotiCar_145_10"
	end
	Dress.mass(F, "UpperBody", split, h, 3.55, TOP, 0, fd, darkMetal)
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(62, 64, 68))
	roofGear(b, TOP, darkMetal, (-h + split) / 2)

	-- 좌측 흰 계단탑: 암갈색 포털 + '정민빌딩' + 매입 유리문 + 입구 세로 돌출 간판(AUDIT 145-10: vertical blades at both entrances!)
	local twU = (-h + split) / 2
	Dress.box(F, "TowerPortalTop", twU, 2.72, 0.24, split - -h - 0.1, 0.44, 0.36, stonePortal)
	recessedEntry(
		F,
		twU,
		0.08,
		1.75,
		2.42,
		{ frame = CHARCOAL, portalLook = stonePortal, w = 0.14, steps = 1, doubleDoor = true }
	)
	fitSignCanvas(
		Dress.sign(F, twU, 2.74, 0.44, 1.85, 0.36, nil, {
			{ text = "정민빌딩", color = rgb(238, 224, 186), sy = 0.72, thick = 0.02 },
		}, { lit = false }),
		104
	)
	for _, s in { -0.98, 0.98 } do
		fitSignCanvas(
			Dress.sign(F, twU + s, 1.32, 0.24, 0.32, 1.82, rgb(56, 146, 52), {
				{ text = "골\n프\n존\n파\n크", color = WHITE, sy = 0.86 },
			}, { lit = false }),
			148
		)
	end
	fitSignCanvas(
		Dress.blade(F, -h + 0.16, 4.65, 0.62, 2.35, rgb(56, 146, 52), {
			{ text = "골\n프\n존\n파\n크", color = WHITE, sy = 0.84, thick = 0.02 },
		}),
		148
	)
	fitSignCanvas(
		Dress.sign(F, split - 0.22, 1.15, 0.22, 0.56, 0.42, WHITE, {
			{ text = "P 전용주차장 →", color = rgb(44, 128, 52), sy = 0.62 },
		}, { lit = false }),
		104
	)
	for _, v in { 5.0, 8.0, 10.8 } do
		detailWin(
			F,
			twU,
			v,
			1.35,
			1.05,
			{ frame = CHARCOAL, glass = rgb(48, 64, 74), cols = 1, hopper = true }
		)
	end

	-- 검정 가로 메쉬 띠 + 흰 바탕 'CleanUp24 셀프빨래방' 간판 + 2층 3칸 녹색 창간판(AUDIT 145-10!) + 상단 '버디버디 GOLFZON PARK'
	local pm, pw = (split + h) / 2, h - split - 0.22
	local meshPieces: { BasePart } = {}
	for k = 0, 7 do
		table.insert(
			meshPieces,
			Dress.box(F, "MeshSlat", pm, 3.68 + k * 0.19, 0.14, pw + 0.16, 0.06, 0.10, meshBlack)
		)
	end
	local meshBand = Dress.weld(meshPieces, "BlackMeshBand", meshBlack)
	meshBand.CanCollide = false
	meshBand.Parent = F.parent
	fitSignCanvas(
		framedSign(F, pm, 4.35, 0.24, pw - 0.18, 1.18, CHARCOAL, WHITE, {
			{
				text = "CleanUp24",
				color = rgb(32, 112, 186),
				x = 0.28,
				sx = 0.44,
				sy = 0.58,
				thick = 0.03,
			},
			{ text = "셀프빨래방", color = INK, x = 0.74, sx = 0.46, sy = 0.68, thick = 0.03 },
		}, { border = 0.05 }),
		124
	)
	-- 2층 3분할 녹색 창간판(AUDIT 145-10: 2F green window signs in three panes!)
	local gLabels = { "골프존", "투비전", "플러스" }
	local segW = (pw - 0.28) / 3
	for i, gl in gLabels do
		local gu = split + 0.18 + segW * (i - 0.5) + (i - 1) * 0.08
		fitSignCanvas(
			Dress.sign(F, gu, 6.95, 0.24, segW - 0.04, 1.38, rgb(74, 174, 52), {
				{ text = gl, color = WHITE, sy = 0.66, thick = 0.03 },
			}, { lit = true }),
			112
		)
		Dress.box(
			F,
			"GolfTransom",
			gu,
			6.00,
			0.22,
			segW - 0.08,
			0.34,
			0.08,
			{ color = rgb(32, 42, 36), material = SMOOTH }
		)
	end
	fitSignCanvas(
		Dress.sign(F, pm, 9.75, 0.24, pw, 1.95, rgb(34, 36, 40), {
			{
				text = "버디버디",
				color = rgb(232, 68, 54),
				x = 0.28,
				sx = 0.44,
				sy = 0.64,
				thick = 0.03,
			},
			{
				text = "GOLFZON PARK",
				color = WHITE,
				x = 0.72,
				sx = 0.48,
				sy = 0.58,
				thick = 0.025,
			},
		}, { lit = true }),
		132
	)

	-- [동측 충효로/코스터(405,95) 정면 E — AUDIT.md Part 4 L249 & p4_junction_c BR 실측!]
	local E = faceToward(b, V(0.94, 0, 0.35))
	local ew = E.width
	local eh = ew * 0.5
	local eastBlack: Dress.Look = { color = rgb(32, 34, 38), family = "slate_stone" }
	Dress.box(
		E,
		"EastBlackFront",
		0,
		(3.55 + TOP) * 0.5,
		0.04,
		ew + 0.04,
		TOP - 3.55,
		0.08,
		eastBlack
	)
	-- 1층 좌측(-u): 흰색 CleanUp24 셀프빨래방 + 청·백 줄무늬 어닝 / 1층 우측(+u): 검정 유리 점포 + 보라 LED 보드
	local lMid, lW = -eh * 0.5, eh - 0.16
	Dress.box(
		E,
		"EastWhiteShop",
		lMid,
		1.78,
		0.06,
		lW,
		3.55,
		0.10,
		{ color = WHITE, material = SMOOTH }
	)
	glazing(E, -eh + 0.35, -0.35, 0.12, 2.38, 2, INK, rgb(36, 44, 52), true, 0.12)
	ribbedAwning(E, lMid, 2.52, lW - 0.18, 0.76, 0.34, rgb(36, 70, 146), {
		stripes = WHITE,
		wOff = 0.12,
	})
	fitSignCanvas(
		Dress.sign(E, lMid, 3.06, 0.18, lW - 0.16, 0.58, WHITE, {
			{
				text = "<b>CleanUp24 셀프빨래방</b>",
				color = rgb(28, 72, 148),
				sx = 0.94,
				sy = 0.86,
				thick = 0.024,
			},
		}, { lit = true }),
		124
	)
	local rMid, rW = eh * 0.5, eh - 0.16
	Dress.box(E, "EastBlackShop", rMid, 1.78, 0.06, rW, 3.55, 0.10, eastBlack)
	glazing(E, 0.35, eh - 0.35, 0.12, 2.42, 3, INK, rgb(28, 34, 42), true, 0.12)
	fitSignCanvas(
		Dress.sign(E, rMid, 3.06, 0.18, rW - 0.24, 0.56, rgb(112, 42, 152), {
			{ text = "<b>24시 안내</b>", color = WHITE, sx = 0.88, sy = 0.84, thick = 0.024 },
		}, { lit = true }),
		112
	)
	-- 2층 6칸 연두 창간판(v=5.12) + 8.8m 검정 띠간판 '버디버디 GOLFZON PARK'(v=7.08) + 3층 4칸 연두 창간판(v=9.05) + 4층 창
	local g2Labels =
		{ "P 주차", "버디", "버디", "GOLFZON", "골프존", "투비전\n플러스" }
	local g2W = (ew - 0.70) / 6
	for i, gl in g2Labels do
		local gu = -eh + 0.35 + g2W * (i - 0.5)
		fitSignCanvas(
			Dress.sign(E, gu, 5.12, 0.16, g2W - 0.06, 1.32, rgb(84, 184, 54), {
				{
					text = "<b>" .. gl .. "</b>",
					color = WHITE,
					sx = 0.92,
					sy = 0.86,
					thick = 0.026,
				},
			}, { lit = true }),
			112
		)
	end
	fitSignCanvas(
		Dress.sign(E, 0, 7.08, 0.18, math.min(ew - 0.3, 9.2), 1.66, rgb(26, 28, 32), {
			{
				text = "<b>버디버디</b>",
				color = rgb(226, 46, 44),
				x = 0.28,
				y = 0.44,
				sx = 0.48,
				sy = 0.86,
				thick = 0.036,
			},
			{
				text = "<b>GOLFZON PARK</b>",
				color = WHITE,
				x = 0.74,
				y = 0.42,
				sx = 0.46,
				sy = 0.64,
				thick = 0.026,
			},
			{
				text = "2F | 정하 버디버디점",
				color = rgb(214, 218, 222),
				x = 0.74,
				y = 0.82,
				sx = 0.44,
				sy = 0.22,
			},
		}, { lit = true }),
		132
	)
	local g3Labels = { "P 주차", "버디", "버디", "GOLFZON\nPARK" }
	local g3W = (ew - 0.70) / 4
	for i, gl in g3Labels do
		local gu = -eh + 0.35 + g3W * (i - 0.5)
		fitSignCanvas(
			Dress.sign(E, gu, 9.05, 0.16, g3W - 0.08, 1.28, rgb(84, 184, 54), {
				{
					text = "<b>" .. gl .. "</b>",
					color = WHITE,
					sx = 0.92,
					sy = 0.86,
					thick = 0.026,
				},
			}, { lit = true }),
			112
		)
	end
	detailWin(
		E,
		-eh * 0.42,
		11.4,
		2.45,
		1.32,
		{ frame = CHARCOAL, glass = rgb(44, 58, 68), cols = 2, w = 0.08 }
	)
	julietRail(E, -eh * 0.42, 10.75, 2.55, 0.84, CHARCOAL, 0.20, "WindowGuardRail")
	detailWin(
		E,
		eh * 0.38,
		11.4,
		2.45,
		1.32,
		{ frame = CHARCOAL, glass = rgb(44, 58, 68), cols = 2, w = 0.08 }
	)

	forecourt(F, -h, h, 1.95, { kind = "brick", topY = 0.10 })
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, E, b.back)
end

-- =============================================================================
-- 28. 강남1길 145-11: 어두운 단층 식당 '못생긴 돼지'(입체 프레임 간판 + 장미빛 스캘럽 리브 어닝 + 화강석 3단 계단 + 앞마당)
-- 근거: PAIRS/Gangnam1East__강남1길_145-11.jpg (PhGXFC34Ug:290°)
-- =============================================================================
Gangnam1East["강남1길 145-11"] = function(model: Model)
	local darkWall: Dress.Look = { color = rgb(44, 42, 42), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(52, 50, 52), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, 0, 3.45, darkWall)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.60

	Dress.pitched(F, b.W, b.D, TOP, 1.38, 0.30, roofDark)
	Dress.gable(F, "FrontGable", TOP, b.W, 1.38, 0.16, darkWall)
	Dress.gable(b.back, "BackGable", TOP, b.W, 1.38, 0.16, darkWall)
	Dress.box(
		F,
		"RoofRidge",
		0,
		TOP + 1.46,
		-b.D / 2,
		0.22,
		0.14,
		b.D + 0.62,
		{ color = CHARCOAL, material = METAL }
	)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.55,
		h - 0.55,
		0.14,
		2.46,
		darkWall,
		INK,
		rgb(46, 50, 52)
	)
	dressShopDoor(F, door, 0.14)
	for i = 1, 3 do
		local sh = 0.06 * (4 - i)
		Dress.box(
			F,
			"PigStep",
			door,
			sh / 2,
			0.26 * i,
			2.30,
			sh,
			0.30,
			{ color = SILL_STONE, family = "granite_panel" },
			false
		)
	end
	-- 장미빛 스캘럽 리브 어닝 + 두꺼운 암갈색 프레임 '못생긴 돼지' 간판 + 화분 + 앞마당
	ribbedAwning(F, 0, 2.66, 7.85, 0.82, 0.40, rgb(186, 86, 102), {
		scallop = rgb(186, 86, 102),
		wOff = 0.14,
	})
	framedSign(F, 0, 3.32, 0.24, 6.45, 0.84, rgb(42, 38, 38), rgb(244, 240, 236), {
		{ text = "못생긴 돼지", color = INK, sy = 0.78, thick = 0.035 },
	}, { border = 0.07, lamps = 2 })
	forecourt(F, -h, h, 1.65, { kind = "concrete", topY = 0.10, kerb = true })
	pottedPlant(
		F,
		-h + 0.75,
		0.10,
		0.65,
		0.42,
		0.36,
		V(0.62, 0.66, 0.60),
		CHARCOAL,
		rgb(64, 108, 48),
		"boxwood"
	)
	addrPlate(F, h - 0.55, 2.02, "145-11", 0.22)
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 1, INK, nil)
end

-- =============================================================================
-- 29. 강남1길 145-12: 4층 필로티 쌍둥이 상가(개방 1층 필로티 주차장·실차량 + 검정 메쉬 띠 흰 간판 + 2층 3칸 녹색 창간판 + 세로 돌출간판)
-- 근거: PAIRS/Gangnam1East__강남1길_145-12.jpg (PhGXFC34Ug:110°)
-- =============================================================================
Gangnam1East["강남1길 145-12"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = faceToward(b, V(-0.94, 0, -0.35))
	local fw = F.width
	local fd = if F == b.front or F == b.back then b.D else b.W
	local h, TOP = fw / 2, 12.6
	local darkMetal: Dress.Look = { color = rgb(38, 40, 46), family = "slate_stone" }
	local meshBlack: Dress.Look = { color = rgb(24, 26, 30), material = METAL }
	local whiteTower: Dress.Look = { color = rgb(214, 212, 208), family = "granite_panel" }
	local stonePortal: Dress.Look = { color = rgb(78, 72, 68), family = "slate_stone" }
	local split = h - 2.75

	-- 깊은 1층 개방 필로티 차고(LobbyCore d=6.2..fd 후퇴 + 내부 바닥·조명 + 실제 주차 차량 1대!)
	Dress.mass(F, "StairTower", split, h, 0, TOP, 0, fd, whiteTower)
	Dress.mass(F, "LobbyCore", -h, split, 0, 3.55, 6.2, fd, darkMetal)
	Dress.box(F, "PilotiPierL", -h + 0.36, 1.78, -0.36, 0.72, 3.55, 0.72, darkMetal, true)
	Dress.box(F, "PilotiPierLMid", -h + 0.36, 1.78, -4.6, 0.72, 3.55, 0.72, darkMetal, true)
	local garFloor = Dress.box(
		F,
		"PilotiGarageFloor",
		(-h + split) * 0.5,
		0.04,
		-3.1,
		split - -h,
		0.08,
		6.2,
		{ color = rgb(134, 134, 132), material = CONCRETE },
		true
	)
	garFloor.CastShadow = false
	local garLight =
		Dress.box(F, "PilotiGarageLight", (-h + split) * 0.5, 3.48, -2.6, 1.10, 0.05, 0.18, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
	Geometry.nightLight(garLight, Enum.NormalId.Bottom, 130, 8, 1.2, WARM_BULB)
	if Vehicles.hasMesh("sedan", 3) then
		local carPosM = (F.cf * CFrame.new(V(-1.15, 0.08, -3.0) * SPM)).Position / SPM
		local carDir = V(F.cf.ZVector.X, 0, F.cf.ZVector.Z).Unit
		local carCF = CFrame.lookAt(carPosM * SPM, (carPosM + carDir) * SPM)
		local carModel = Vehicles.parkedVehicle("sedan", 3, carCF, F.parent, 3)
		carModel.Name = "PilotiCar_145_12"
	end
	Dress.mass(F, "UpperBody", -h, split, 3.55, TOP, 0, fd, darkMetal)
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(62, 64, 68))
	roofGear(b, TOP, darkMetal, (split + h) / 2)

	-- 우측 흰 계단탑: 암갈색 자연석 포털 + 매입 유리문 + 입구 세로 돌출 간판(AUDIT 145-12: vertical blades at both entrances!)
	local twU = (split + h) / 2
	Dress.box(F, "TowerPortalTop", twU, 2.72, 0.24, h - split - 0.1, 0.44, 0.36, stonePortal)
	recessedEntry(
		F,
		twU,
		0.08,
		1.75,
		2.42,
		{ frame = CHARCOAL, portalLook = stonePortal, w = 0.14, steps = 1, doubleDoor = true }
	)
	fitSignCanvas(
		Dress.sign(F, twU + 0.96, 1.32, 0.24, 0.34, 1.78, rgb(236, 204, 48), {
			{ text = "2F\n방\n방\n고", color = INK, sy = 0.84 },
		}, { lit = false }),
		136
	)
	fitSignCanvas(
		Dress.blade(F, h - 0.16, 4.65, 0.62, 2.35, rgb(236, 204, 48), {
			{ text = "2F\n방\n방\n고", color = INK, sy = 0.84, thick = 0.02 },
		}),
		136
	)
	fitSignCanvas(
		Dress.sign(F, split + 0.24, 1.15, 0.22, 0.58, 0.40, WHITE, {
			{ text = "외부차량\n주차금지", color = rgb(186, 36, 38), sy = 0.74 },
		}, { lit = false }),
		104
	)
	for _, v in { 5.0, 8.0, 10.8 } do
		detailWin(
			F,
			twU,
			v,
			1.35,
			1.05,
			{ frame = CHARCOAL, glass = rgb(48, 64, 74), cols = 1, hopper = true }
		)
	end

	-- 검정 가로 메쉬 띠 + 흰 바탕 '집수리연구소' 간판 + 2층 3칸 녹색 창간판 + 상단 '하이방방고'
	local pm, pw = (-h + split) / 2, split - -h - 0.22
	local meshPieces: { BasePart } = {}
	for k = 0, 7 do
		table.insert(
			meshPieces,
			Dress.box(F, "MeshSlat", pm, 3.68 + k * 0.19, 0.14, pw + 0.16, 0.06, 0.10, meshBlack)
		)
	end
	local meshBand = Dress.weld(meshPieces, "BlackMeshBand", meshBlack)
	meshBand.CanCollide = false
	meshBand.Parent = F.parent
	fitSignCanvas(
		framedSign(F, pm, 4.35, 0.24, pw - 0.18, 1.18, CHARCOAL, WHITE, {
			{
				text = "집수리연구소",
				color = rgb(28, 42, 74),
				y = 0.38,
				sy = 0.58,
				thick = 0.03,
			},
			{
				text = "실내건축인테리어 · 리모델링 · 타일 · 창호 · 설비",
				color = rgb(62, 68, 78),
				y = 0.80,
				sy = 0.24,
			},
		}, { border = 0.05 }),
		120
	)
	-- 2층 3분할 녹색 창간판(HIGH GO / BANG BANG / 실내멀티 트램펄린 + 하단 노란 GO 띠)
	local midTexts = { "HIGH GO", "BANG BANG", "실내멀티\n트램펄린" }
	local segW = (pw - 0.24) / 3
	for i, mt in midTexts do
		local mu = -h + 0.16 + segW * (i - 0.5) + (i - 1) * 0.08
		fitSignCanvas(
			Dress.sign(F, mu, 7.10, 0.24, segW - 0.04, 1.30, rgb(68, 166, 56), {
				{ text = mt, color = WHITE, sy = 0.64, thick = 0.025 },
			}, { lit = true }),
			116
		)
		fitSignCanvas(
			Dress.sign(F, mu, 6.18, 0.24, segW - 0.04, 0.42, rgb(34, 36, 40), {
				{ text = "GO", color = rgb(246, 212, 54), sy = 0.78, thick = 0.02 },
			}, { lit = false }),
			104
		)
	end
	fitSignCanvas(
		Dress.sign(F, pm, 9.75, 0.24, pw, 1.95, rgb(124, 38, 82), {
			{ text = "실내멀티 트램펄린", color = WHITE, y = 0.22, sy = 0.26 },
			{
				text = "하이방방고",
				color = rgb(248, 214, 72),
				y = 0.66,
				sy = 0.56,
				thick = 0.03,
			},
		}, { lit = true }),
		116
	)

	-- [동측 충효로/코스터(405,95) 정면 E — AUDIT.md Part 4 L249 & p4_junction_c BR 실측!]
	local E = faceToward(b, V(0.94, 0, 0.35))
	local ew = E.width
	local eh = ew * 0.5
	local eastBlack: Dress.Look = { color = rgb(32, 34, 38), family = "slate_stone" }
	Dress.box(
		E,
		"EastBlackFront",
		0,
		(3.55 + TOP) * 0.5,
		0.04,
		ew + 0.04,
		TOP - 3.55,
		0.08,
		eastBlack
	)
	-- 1층 좌측(-u): Rush Nail 암회색 격자 점포 / 1층 우측(+u): 따뜻한 주황 어닝 + 암회색 유리 점포(미확인 상호 미기재!)
	local lMid, lW = -eh * 0.5, eh - 0.16
	Dress.box(E, "EastShopL", lMid, 1.78, 0.06, lW, 3.55, 0.10, eastBlack)
	glazing(E, -eh + 0.35, -0.35, 0.12, 2.42, 4, CHARCOAL, rgb(56, 66, 72), true, 0.12)
	fitSignCanvas(
		Dress.sign(E, lMid, 3.02, 0.18, lW - 0.40, 0.48, rgb(42, 44, 48), {
			{ text = "<b>Rush Nail</b>", color = WHITE, sx = 0.88, sy = 0.84, thick = 0.022 },
		}, { lit = true }),
		112
	)
	local rMid, rW = eh * 0.5, eh - 0.16
	Dress.box(E, "EastShopR", rMid, 1.78, 0.06, rW, 3.55, 0.10, eastBlack)
	glazing(E, 0.35, eh - 0.35, 0.12, 2.42, 3, INK, rgb(42, 38, 36), true, 0.12)
	ribbedAwning(E, rMid, 2.54, rW - 0.18, 0.76, 0.34, rgb(206, 98, 42), { wOff = 0.12 })
	-- 2층 6칸 창간판 + 하단 노란 GO 띠(v=5.12/4.22) + 3층 대형 보라·남색 '하이방방고'(v=7.15) + 3·4층 창
	local e2Labels =
		{ "HIGH\nGO", "BANG\nBANG", "하이", "방방", "실내멀티", "트램펄린" }
	local e2W = (ew - 0.70) / 6
	for i, el in e2Labels do
		local eu = -eh + 0.35 + e2W * (i - 0.5)
		fitSignCanvas(
			Dress.sign(E, eu, 5.14, 0.16, e2W - 0.06, 1.24, rgb(228, 232, 238), {
				{
					text = "<b>" .. el .. "</b>",
					color = rgb(34, 42, 92),
					sx = 0.92,
					sy = 0.84,
					thick = 0.022,
				},
			}, { lit = true }),
			116
		)
	end
	fitSignCanvas(
		Dress.sign(E, 0, 4.24, 0.16, ew - 0.66, 0.36, rgb(242, 206, 48), {
			{
				text = "<b>GO  ·  HIGH BANG BANG GO  ·  GO</b>",
				color = rgb(32, 36, 78),
				sx = 0.94,
				sy = 0.84,
				thick = 0.02,
			},
		}, { lit = false }),
		124
	)
	fitSignCanvas(
		Dress.sign(E, 0, 7.15, 0.18, ew - 0.45, 1.66, rgb(46, 36, 86), {
			{
				text = "2F 실내멀티 트램펄린",
				color = WHITE,
				y = 0.22,
				sx = 0.82,
				sy = 0.24,
			},
			{
				text = "<b>하이방방고</b>",
				color = rgb(246, 208, 62),
				y = 0.64,
				sx = 0.88,
				sy = 0.68,
				stroke = rgb(198, 42, 54),
				thick = 0.036,
			},
		}, { lit = true }),
		116
	)
	for _, ev in { 9.15, 11.4 } do
		detailWin(
			E,
			-eh * 0.40,
			ev,
			2.65,
			1.32,
			{ frame = CHARCOAL, glass = rgb(44, 58, 68), cols = 2, w = 0.08 }
		)
		detailWin(
			E,
			eh * 0.40,
			ev,
			2.65,
			1.32,
			{ frame = CHARCOAL, glass = rgb(44, 58, 68), cols = 2, w = 0.08 }
		)
	end

	forecourt(F, -h, h, 1.95, { kind = "brick", topY = 0.10 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, E, b.back)
end

-- =============================================================================
-- 30. 강남1길 145-15: 3층 '초콜릿 MOTEL'(남측 사선 마름모 격자 외장 + 1층 흑색화강석 회색줄 + 금색 입구)
-- 근거: PAIRS/Gangnam1East__강남1길_145-15.jpg (0_89gpboMW:290°)
-- =============================================================================
Gangnam1East["강남1길 145-15"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.6
	local blackGranite: Dress.Look = { color = rgb(30, 32, 36), family = "slate_stone" }
	local stripeGray: Dress.Look = { color = rgb(98, 100, 104), family = "granite_panel" }
	local darkPanel: Dress.Look = { color = rgb(82, 86, 92), family = "metal_panel" }
	local seamDark: Dress.Look = { color = rgb(44, 46, 50), material = METAL }
	local silverPanel: Dress.Look = { color = rgb(194, 198, 204), family = "metal_panel" }
	local goldTrim: Dress.Look = { color = rgb(184, 158, 96), material = METAL }
	local split = 1.2

	Dress.mass(F, "Ground1F", -h, h, 0, 3.65, 0, b.D, blackGranite)
	Dress.mass(F, "SouthUpper", -h, split, 3.65, TOP, 0, b.D, darkPanel)
	Dress.mass(F, "NorthUpper", split, h, 3.65, TOP, 0, b.D, silverPanel)
	Dress.parapet(b, TOP, 0.45, darkPanel, rgb(58, 60, 64))
	roofGear(b, TOP, darkPanel, 4.2)

	-- 1층 흑색 화강석 전폭 회색 가로 악센트 띠 4줄(PAIRS 145-15 실측!)
	for _, sv in { 0.65, 1.48, 2.30, 3.12 } do
		Dress.box(F, "GraniteStripe1F", 0, sv, 0.08, b.W + 0.04, 0.14, 0.06, stripeGray)
	end

	-- 남측 2·3층 사선 마름모 격자 외장(metal_panel 경계 [-h..split, 3.68..TOP-0.04] 내부로 정확히 클리핑 후 1파트 용접!)
	local diaPieces: { BasePart } = {}
	local uLo, uHi = -h + 0.08, split - 0.08
	local vLo, vHi = 3.70, TOP - 0.06
	local function addClippedDiag(cVal: number, slope: number)
		-- 직선 v = slope * u + cVal 과 사각형 [uLo, uHi] × [vLo, vHi] 교차 구간 계산
		local ua = if slope > 0
			then math.max(uLo, (vLo - cVal) / slope)
			else math.max(uLo, (vHi - cVal) / slope)
		local ub = if slope > 0
			then math.min(uHi, (vHi - cVal) / slope)
			else math.min(uHi, (vLo - cVal) / slope)
		if ub - ua < 0.25 then
			return
		end
		local va, vb = slope * ua + cVal, slope * ub + cVal
		local um, vm = (ua + ub) / 2, (va + vb) / 2
		local len = math.sqrt((ub - ua) ^ 2 + (vb - va) ^ 2)
		local p = Dress.box(F, "DiaBar", um, vm, 0.03, len, 0.035, 0.025, seamDark)
		p.CFrame = F.cf
			* CFrame.new(V(um, vm, 0.03) * SPM)
			* CFrame.Angles(0, 0, math.atan2(vb - va, ub - ua))
		table.insert(diaPieces, p)
	end
	for k = -8, 16 do
		addClippedDiag(vLo + k * 1.45 - uLo, 1)
		addClippedDiag(vLo + k * 1.45 + uLo, -1)
	end
	if #diaPieces >= 2 then
		local diaMesh = Dress.weld(diaPieces, "DiamondCladGrid", seamDark)
		diaMesh.CanCollide = false
		diaMesh.CastShadow = false
		diaMesh.Parent = F.parent
	end

	-- 남측(-u) 금색 몰딩 돌출 흑색 포털 + '초콜릿 MOTEL' + 백색 반투명 세로창 4개(실측 4개!) + 145-15 번호판
	local entryU = -2.2
	Dress.box(F, "PortalFrameOuter", entryU, 1.72, 0.16, 2.28, 3.44, 0.18, blackGranite)
	Dress.box(F, "GoldTrimL", entryU - 1.12, 1.72, 0.25, 0.06, 3.44, 0.04, goldTrim)
	Dress.box(F, "GoldTrimR", entryU + 1.12, 1.72, 0.25, 0.06, 3.44, 0.04, goldTrim)
	Dress.box(F, "GoldTrimT", entryU, 3.42, 0.25, 2.30, 0.06, 0.04, goldTrim)
	recessedEntry(
		F,
		entryU,
		0.06,
		1.56,
		2.48,
		{ frame = goldTrim.color, portalLook = blackGranite, w = 0.20, steps = 1 }
	)
	Dress.sign(F, entryU, 3.04, 0.28, 2.08, 0.56, rgb(28, 26, 26), {
		{
			text = "초콜릿",
			color = rgb(246, 210, 224),
			x = 0.30,
			sx = 0.48,
			sy = 0.66,
			thick = 0.02,
		},
		{
			text = "MOTEL",
			color = rgb(246, 208, 72),
			x = 0.74,
			sx = 0.44,
			sy = 0.60,
			thick = 0.025,
		},
	}, { lit = true })
	addrPlate(F, entryU - 0.96, 1.65, "145-15", 0.28)
	-- 4개의 기울어진 백색 포스터 보드(GraniteStripe1F +0.110 바깥 w=0.145에 Z축 4° 기울임 — 간섭 0건!)
	for _, u in { -11.4, -8.8, -6.4, -4.4 } do
		local tiltCF = F.cf * CFrame.new(V(u, 1.24, 0.145) * SPM) * CFrame.Angles(0, 0, math.rad(4))
		local fr = Dress.box(
			F,
			"SlotFrame",
			u,
			1.24,
			0.145,
			0.96,
			1.68,
			0.06,
			{ color = CHARCOAL, material = METAL }
		)
		fr.CFrame = tiltCF
		local sl = Dress.box(
			F,
			"FrostedSlot",
			u,
			1.24,
			0.175,
			0.84,
			1.56,
			0.04,
			{ color = rgb(232, 236, 240), material = SMOOTH }
		)
		sl.CFrame = tiltCF * CFrame.new(0, 0, 0.03 * SPM)
	end

	-- 남측 2·3층 코발트 세로 유리 기둥 + 흰 2×2 격자 사각 창
	detailWin(
		F,
		-3.0,
		7.12,
		1.85,
		6.25,
		{ frame = CHARCOAL, glass = rgb(36, 114, 204), cols = 1, rows = 4, stain = false }
	)
	for _, v in { 5.45, 8.65 } do
		for _, u in { -9.6, -6.3, -0.1 } do
			detailWin(
				F,
				u,
				v,
				1.42,
				1.42,
				{ frame = WHITE, glass = rgb(58, 78, 96), cols = 2, rows = 2 }
			)
		end
	end

	-- 북측(+u) 주차장 출입구 + 'OUT ↓' + 청록 셔터 헤더 + 노란 'P 주차장 제한높이 2.2m' + 금색 세로 띠 + 벽돌 앞마당
	local parkU = 7.0
	Dress.box(
		F,
		"GarageHole",
		parkU,
		1.25,
		0.08,
		5.2,
		2.5,
		0.14,
		{ color = rgb(26, 30, 34), material = SMOOTH }
	)
	Dress.box(
		F,
		"ShutterHeader",
		parkU,
		2.24,
		0.16,
		5.0,
		0.48,
		0.08,
		{ color = rgb(38, 116, 146), material = METAL }
	)
	Dress.sign(F, parkU - 3.35, 2.96, 0.20, 0.95, 0.42, nil, {
		{ text = "OUT ↓", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, parkU, 2.96, 0.24, 4.15, 0.56, rgb(236, 204, 48), {
		{ text = "P 주차장 제한높이 2.2m", color = INK, sy = 0.68, thick = 0.025 },
	}, { lit = true })
	Dress.box(F, "GoldAccentCol", h - 2.2, 7.12, 0.10, 2.3, 6.8, 0.08, goldTrim)
	for _, v in { 5.45, 8.65 } do
		detailWin(
			F,
			4.6,
			v,
			1.42,
			1.42,
			{ frame = WHITE, glass = rgb(58, 78, 96), cols = 2, rows = 2 }
		)
	end
	forecourt(F, -h, h, 1.25, { kind = "brick", topY = 0.10, kerb = true })
	downspout(F, split + 0.12, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, nil)
end

-- =============================================================================
-- 31. 강남1길 145-19: 2층 흰 스타코 박공 카페·게스트하우스 'C&T guest house'(3배 확대 글씨 + 민트색 창문!)
-- 근거: PAIRS/Gangnam1East__강남1길_145-19.jpg (5cPwYm1_Y59AXfFbt9FHZA:287°)
-- =============================================================================
Gangnam1East["강남1길 145-19"] = function(model: Model)
	local whiteStucco: Dress.Look = { color = rgb(234, 232, 228), family = "dryvit" }
	local roofDark: Dress.Look = { color = rgb(40, 42, 48), family = "roof_metal" }
	local mintFilm = rgb(138, 206, 184)
	local b, hasShop, r0, r1, door = openGround(model, -1.2, 3.45, whiteStucco)
	if not b then
		return
	end
	local F = b.front
	local h, EAVE, RISE = b.W / 2, 6.55, 2.35

	Dress.mass(F, "Upper2F", -h, h, 3.45, EAVE, 0, b.D, whiteStucco)
	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.18, whiteStucco)
	Dress.gable(b.back, "BackGable", EAVE, b.W, RISE, 0.18, whiteStucco)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.30, roofDark)
	Dress.box(F, "RoofRidge", 0, EAVE + RISE + 0.14, -b.D / 2, 0.24, 0.14, b.D + 0.62, roofDark)

	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.65,
		h - 2.35,
		0.46,
		2.62,
		whiteStucco,
		STEEL,
		rgb(48, 56, 62)
	)
	dressShopDoor(F, door, 0.14)
	for _, pu in { -h + 2.45, door + 1.05, door + 2.75 } do
		Dress.box(F, "StuccoPier1F", pu, 1.54, 0.16, 0.30, 2.30, 0.10, whiteStucco)
	end
	Dress.box(
		F,
		"TransomLine1F",
		-0.85,
		2.18,
		0.17,
		b.W - 3.1,
		0.08,
		0.08,
		{ color = OFF_WHITE, material = METAL }
	)

	-- 박공 대형 'C&T guest house'(3배 확대 — AUDIT 145-19: letters 'C&T guest house' three times larger, mint windows!)
	fitSignCanvas(
		Dress.sign(F, 0, EAVE + 0.96, 0.24, 7.6, 2.08, nil, {
			{ text = "C&T", color = INK, y = 0.34, sy = 0.62, thick = 0.048 },
			{ text = "guest house", color = rgb(44, 46, 52), y = 0.78, sy = 0.34, thick = 0.03 },
		}, { lit = true }),
		124,
		{ noRichText = true }
	)
	detailWin(F, -3.15, 5.22, 1.85, 1.24, {
		frame = WHITE,
		glass = rgb(84, 146, 134),
		film = mintFilm,
		cols = 2,
		innerSash = true,
	})
	detailWin(F, 3.15, 5.22, 1.85, 1.24, {
		frame = WHITE,
		glass = rgb(84, 146, 134),
		film = mintFilm,
		cols = 2,
		innerSash = true,
	})
	detailWin(F, 0, 5.42, 0.58, 0.58, {
		frame = WHITE,
		glass = rgb(84, 146, 134),
		film = mintFilm,
		cols = 1,
		stain = false,
	})

	fitSignCanvas(
		Dress.sign(F, -h + 1.35, 2.86, 0.22, 1.40, 0.34, nil, {
			{ text = "AMUSE", color = INK, sy = 0.74 },
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, -h + 1.35, 1.42, 0.22, 0.90, 0.42, nil, {
			{ text = "café", color = OFF_WHITE, sy = 0.76 },
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, door + 1.95, 2.84, 0.22, 0.74, 0.24, CHARCOAL, {
			{ text = "공동출입구", color = WHITE, sy = 0.68 },
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, 0.55, 1.32, 0.22, 0.82, 1.36, rgb(236, 234, 228), {
			{ text = "이 집\n커피\n맛있다!", color = INK, sy = 0.78, thick = 0.02 },
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, 1.48, 1.32, 0.22, 0.82, 1.36, rgb(236, 234, 228), {
			{ text = "셀프\n커피", color = rgb(44, 62, 108), sy = 0.74, thick = 0.02 },
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		Dress.sign(F, 2.45, 1.32, 0.22, 0.82, 1.16, nil, {
			{ text = "COFFEE\nCOFFEE\nCOFFEE", color = OFF_WHITE, sy = 0.78 },
		}, { lit = false }),
		116
	)
	fitSignCanvas(
		framedSign(F, h - 1.15, 1.88, 0.20, 1.75, 0.96, rgb(186, 188, 192), WHITE, {
			{
				text = "C&T 공유오피스",
				color = rgb(44, 68, 108),
				y = 0.28,
				sy = 0.38,
				thick = 0.025,
			},
			{
				text = "중소형 · 비상주 · 1인 사무실",
				color = rgb(68, 72, 78),
				y = 0.72,
				sy = 0.32,
			},
		}, { border = 0.04, lit = false }),
		112,
		{ noRichText = true }
	)
	addrPlate(F, h - 1.15, 1.15, "145-19", 0.22)
	downspout(F, h - 0.16, 0.08, EAVE, 0.06, CHARCOAL)
	acUnit(b.right, -1.8, 3.85, 0.04, 1.2, 1)
	dressSideWalls(b, EAVE, 2, WHITE, b.back)
end

-- =============================================================================
-- 32. 강남1길 145-23: 2층(+지붕 띠) 적갈 화강석 코너 상가 '정상빌딩'(신사 부대찌개 품격 삼겹살 + 지붕띠 '코인 노래연습장 2F' + 좌측 필름 유리 계단탑 + 우측 돌출간판)
-- 근거: PAIRS2/Gangnam1East__강남1길_145-23.jpg + VWorldBlocks(floors=2)
-- =============================================================================
Gangnam1East["강남1길 145-23"] = function(model: Model)
	local brownStone: Dress.Look = { color = rgb(134, 104, 94), family = "granite_panel" }
	local darkBronze: Dress.Look = { color = rgb(44, 38, 36), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -0.8, 3.45, brownStone)
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=N(010), L=E(100 코너면)
	local h, hl, TOP = b.W / 2, L.width / 2, 8.25 -- 실측 2층 + 지붕띠(VWorld floors=2 일치! 가상 3층 제거!)
	local towerU1 = -h + 4.35

	Dress.mass(F, "UpperBody", -h, h, 3.45, TOP, 0, b.D, brownStone)
	Dress.parapet(b, TOP, 0.48, brownStone, rgb(86, 72, 68))
	roofGear(b, TOP, brownStone, (-h + towerU1) / 2)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		towerU1 + 0.35,
		h - 0.55,
		0.14,
		2.46,
		brownStone,
		CHARCOAL,
		rgb(44, 52, 58)
	)
	dressShopDoor(F, door, 0.14)
	-- 1층 유리 하단 반투명 불투명 필름(PAIRS2/145-23 실측, 출입문 비간섭!)
	for _, seg in { { towerU1 + 0.42, door - 1.02 }, { door + 1.02, h - 0.62 } } do
		if seg[2] - seg[1] > 0.5 then
			local ff = Dress.box(
				F,
				"FrostedBaseFilm",
				(seg[1] + seg[2]) * 0.5,
				0.66,
				0.155,
				seg[2] - seg[1] - 0.08,
				1.02,
				0.012,
				{ color = rgb(166, 170, 174), material = SMOOTH }
			)
			ff.Transparency = 0.32
			ff.CastShadow = false
		end
	end

	-- 좌측(-u) 정상빌딩 계단탑: 매입 유리 로비 + 암갈색 '정상빌딩' + 145-23 번호판 + 건축 필름 유리 커튼월 + 'Pilates Studio ON'
	local twU = (-h + towerU1) / 2
	recessedEntry(F, twU, 0.12, 2.25, 2.42, {
		frame = CHARCOAL,
		portalLook = brownStone,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
		plateNum = "145-23",
		plateSide = 1,
	})
	fitSignCanvas(
		framedSign(F, twU, 3.06, 0.22, 2.35, 0.52, rgb(76, 62, 56), rgb(44, 38, 36), {
			{ text = "정상빌딩", color = rgb(236, 228, 214), sy = 0.72, thick = 0.02 },
		}, { border = 0.04 }),
		108
	)
	detailWin(F, twU, 5.82, 3.15, 4.45, {
		frame = INK,
		glass = rgb(52, 106, 146),
		film = rgb(94, 152, 188),
		cols = 2,
		rows = 3,
		stain = false,
	})
	fitSignCanvas(
		Dress.sign(F, twU, 5.45, 0.28, 2.95, 1.48, WHITE, {
			{ text = "on", color = rgb(44, 62, 94), y = 0.26, sy = 0.36, thick = 0.025 },
			{
				text = "Pilates Studio ON",
				color = rgb(44, 62, 94),
				y = 0.68,
				sy = 0.30,
				thick = 0.025,
			},
		}, { lit = true }),
		124
	)

	-- 중·우측 1층 검정 간판판 적·백 붓글씨 '신사 부대찌개 품격 삼겹살'(AUDIT 145-23!) + 노란 '임대' 포스터(전화번호 0건!)
	local sm, sw = (towerU1 + 0.25 + h - 0.45) / 2, (h - 0.45) - (towerU1 + 0.25)
	fitSignCanvas(
		framedSign(F, sm, 3.04, 0.24, sw, 0.96, darkBronze.color, rgb(22, 24, 28), {
			{ text = "안동정하점", color = OFF_WHITE, x = 0.08, sx = 0.14, sy = 0.30 },
			{ text = "신사", color = WHITE, x = 0.26, sx = 0.19, sy = 0.80, thick = 0.038 },
			{
				text = "부대찌개",
				color = rgb(232, 58, 52),
				x = 0.45,
				sx = 0.19,
				sy = 0.64,
				thick = 0.03,
			},
			{ text = "품격", color = WHITE, x = 0.65, sx = 0.19, sy = 0.80, thick = 0.038 },
			{
				text = "삼겹살",
				color = rgb(232, 58, 52),
				x = 0.85,
				sx = 0.20,
				sy = 0.64,
				thick = 0.03,
			},
		}, { border = 0.05, lamps = 3 }),
		132
	)
	fitSignCanvas(
		Dress.sign(F, door + 2.45, 1.85, 0.22, 1.55, 0.72, rgb(242, 212, 48), {
			{ text = "임  대", color = rgb(186, 36, 38), sy = 0.78, thick = 0.03 },
		}, { lit = false }),
		112
	)

	-- 2층 5개 세로 석재 기둥 분리 청색 창 + 중앙 'ENJOY BOOK / ENJOY LIFE'
	local winCount = 5
	local pitch = (sw - 0.4) / winCount
	for i = 1, winCount do
		local wu = towerU1 + 0.45 + pitch * (i - 0.5)
		detailWin(F, wu, 5.25, pitch - 0.68, 2.35, {
			frame = CHARCOAL,
			glass = rgb(52, 108, 152),
			film = rgb(78, 138, 184),
			cols = 1,
			rows = 2,
		})
	end
	fitSignCanvas(
		Dress.sign(F, sm, 5.55, 0.24, 1.75, 0.72, nil, {
			{ text = "ENJOY BOOK\nENJOY LIFE", color = WHITE, sy = 0.72 },
		}, { lit = false }),
		112
	)
	-- 지붕 띠(v=7.48) 대형 적·백 입체 채널문자 '럭키 코인 노래연습장 2F'(AUDIT 145-23: 2F sign on the roof band!)
	fitSignCanvas(
		Dress.sign(F, sm, 7.48, 0.24, sw - 0.3, 1.18, nil, {
			{
				text = "럭키",
				color = rgb(216, 48, 44),
				x = 0.08,
				sx = 0.14,
				sy = 0.66,
				thick = 0.03,
				stroke = WHITE,
			},
			{
				text = "코인",
				color = rgb(232, 56, 48),
				x = 0.28,
				sx = 0.24,
				sy = 0.88,
				thick = 0.048,
				stroke = INK,
			},
			{
				text = "노래연습장",
				color = WHITE,
				x = 0.63,
				sx = 0.46,
				sy = 0.84,
				thick = 0.048,
				stroke = INK,
			},
			{
				text = "2F",
				color = rgb(246, 206, 62),
				x = 0.92,
				sx = 0.14,
				sy = 0.72,
				thick = 0.035,
				stroke = INK,
			},
		}, { lit = true }),
		144
	)

	-- 우측 끝 돌출 세로 간판('신사 품격' + 원형 빨간 '코인')
	fitSignCanvas(
		Dress.blade(F, h - 0.12, 5.25, 0.72, 2.55, rgb(28, 30, 34), {
			{ text = "신사\n품격", color = WHITE, sy = 0.78, thick = 0.025 },
		}),
		144
	)
	fitSignCanvas(
		Dress.blade(F, h - 0.12, 3.15, 0.56, 0.56, rgb(186, 38, 42), {
			{ text = "코인", color = WHITE, sy = 0.68 },
		}),
		108
	)

	-- 동쪽 코너면(L): 동일한 2층 적갈 화강석 5베이 세로 창 + Pilates Studio ON
	glazing(L, -hl + 0.8, hl - 0.8, 0.14, 2.46, 5, CHARCOAL, rgb(44, 62, 78), true, 0.14)
	detailWin(L, 0, 5.25, L.width - 1.8, 2.15, {
		frame = CHARCOAL,
		glass = rgb(52, 98, 136),
		film = rgb(78, 138, 184),
		cols = 5,
		innerSash = true,
	})
	fitSignCanvas(
		Dress.sign(L, hl - 3.6, 5.45, 0.24, 5.2, 0.95, WHITE, {
			{ text = "Pilates Studio ON", color = rgb(44, 62, 94), sy = 0.66, thick = 0.025 },
		}, { lit = true }),
		124
	)
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 2, CHARCOAL, L, b.back)
end

return Gangnam1East
