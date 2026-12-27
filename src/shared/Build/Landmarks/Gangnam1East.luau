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

-- 정밀 창호: 내창 프레임·중간 새시·하부 여닫이(hopper)·화강석 창대·상부 린텔·빗물 얼룩
local function detailWin(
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
	local frLook: Dress.Look = { color = opts.frame, material = METAL }
	-- 상부 물끊기 린텔
	Dress.box(f, "WinLintel", u, v + sv / 2 + 0.09, w + 0.06, su + 0.24, 0.06, 0.12, frLook)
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
		Dress.box(f, "InnerSashL", u - su * 0.24, v, w + 0.095, su * 0.46, sv - 0.08, 0.02, {
			color = opts.glass or rgb(54, 78, 92),
			reflect = 0.22,
		})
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

-- 리브 + 밸런스(+ 선택적 타원 크레스트)가 있는 정밀 어닝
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
)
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
	Dress.sign(f, u, v, w + 0.06, su, sv, boardColor, labels, {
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
	-- 미세 가로 골 + 줄무늬(136·133-13 실측)
	if opts and opts.stripes and #opts.stripes > 0 then
		local n = #opts.stripes
		for i, scol in opts.stripes do
			local sy = v0 + 0.28 + (sv - 0.48) * (i - 1) / math.max(1, n - 1)
			Dress.box(
				f,
				"ShutterStripe",
				u,
				sy,
				w + 0.04,
				su - 0.06,
				0.065,
				0.015,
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
	skipFace2: Dress.Face?
)
	for _, side in { b.left, b.right, b.back } do
		if side == skipFace or side == skipFace2 then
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

-- 상가 앞마당(콘크리트/벽돌/잔디블록 포장 + 주차선 + 화강석 경계석 + 회색 보도블록 띠)
local function forecourt(
	f: Dress.Face,
	u0: number,
	u1: number,
	depth: number,
	opts: {
		kind: "concrete" | "brick" | "grassblock" | "turf",
		topY: number?,
		stallPitch: number?,
		kerb: boolean?,
		greyPaverEdge: boolean?,
	}
)
	local topY = opts.topY or 0.16
	local w = u1 - u0
	local um = (u0 + u1) / 2
	local pDepth = if opts.greyPaverEdge then math.max(0.6, depth - 0.52) else depth
	local padLook: Dress.Look
	if opts.kind == "brick" then
		padLook = { color = rgb(166, 118, 98), family = "brick_beige" }
	elseif opts.kind == "grassblock" then
		padLook = { color = rgb(118, 138, 102), material = CONCRETE }
	elseif opts.kind == "turf" then
		padLook = { color = rgb(58, 112, 54), material = FABRIC }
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
	wOff: number?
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
		Dress.pane(f, mid, vm, w, h, tint, 0.44)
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
	local stone: Dress.Look = { color = rgb(180, 180, 178), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(44, 46, 50), family = "slate_stone" }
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

	-- 1층 목재 세로 기둥 & 낮은 목재 데크 받침(PAIS 127 실측)
	for _, pu in { -h + 0.20, split - 0.10, split + 0.24, towerU0 - 0.22 } do
		Dress.box(F, "WoodColumn", pu, 1.48, 0.20, 0.26, 2.96, 0.14, woodTrim)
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

	-- 좌(-u) 정하 숯불 막창 간판(크림 판 + 짙은 프레임) + 원형 돌출 '막창' 간판 + 유리 메뉴 스티커
	local mid1, w1 = (-h + 0.25 + split - 0.15) / 2, (split - 0.15) - (-h + 0.25)
	framedSign(F, mid1, 2.96, 0.22, w1 - 0.16, 0.72, rgb(76, 56, 42), rgb(246, 244, 236), {
		{ text = "정하 숯불 막창", color = INK, sy = 0.66, thick = 0.025 },
	}, { lamps = 2 })
	Dress.blade(F, -h + 0.08, 2.86, 0.62, 0.62, WHITE, {
		{ text = "막창", color = INK, sy = 0.62 },
	})
	Dress.sign(F, mid1 - 0.6, 1.56, 0.20, 1.75, 0.56, rgb(32, 24, 22), {
		{ text = "막창 · 왕갈비 · 삼겹살", color = rgb(244, 212, 92), sy = 0.64 },
	}, { lit = false })

	-- 중(+u) CAFE IN 워시팡팡 24시 (실측 표기 교정!) + 좌측 '무인카페' + '셀프 빨래방' 창문 글씨
	local mid2, w2 = (split + 0.25 + towerU0 - 0.25) / 2, (towerU0 - 0.25) - (split + 0.25)
	framedSign(F, mid2, 2.96, 0.22, w2 - 0.16, 0.72, rgb(88, 62, 46), rgb(246, 244, 238), {
		{ text = "CAFE IN", color = rgb(78, 56, 44), x = 0.28, sx = 0.42, sy = 0.62, thick = 0.02 },
		{
			text = "워시팡팡",
			color = rgb(44, 134, 198),
			x = 0.66,
			sx = 0.34,
			sy = 0.62,
			thick = 0.02,
		},
		{ text = "24시", color = rgb(32, 74, 148), x = 0.90, sx = 0.16, sy = 0.52 },
	}, { lamps = 2 })
	Dress.sign(F, split + 0.26, 1.52, 0.28, 0.34, 0.96, WHITE, {
		{ text = "무\n인\n카\n페", color = rgb(88, 54, 42), sy = 0.86 },
	}, { lit = false })
	Dress.sign(F, split + 1.15, 1.48, 0.20, 0.76, 1.12, rgb(34, 58, 92), {
		{ text = "셀프\n빨래방", color = WHITE, sy = 0.68 },
	}, { lit = false })
	Dress.sign(F, door + 1.55, 1.72, 0.20, 0.96, 0.52, nil, {
		{ text = "Always\nLaundry\nPlace", color = WHITE, sy = 0.78 },
	}, { lit = false })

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

	-- 2층 하부 호퍼창 포함 다중 새시 + 3층 미닫이창 + 우측 청유리 계단탑
	for _, u in { -4.2, 0.95 } do
		detailWin(
			F,
			u,
			4.98,
			4.45,
			1.62,
			{ frame = CHARCOAL, glass = rgb(52, 72, 82), cols = 4, hopper = true }
		)
		detailWin(
			F,
			u,
			8.35,
			3.30,
			1.66,
			{ frame = WHITE, glass = rgb(62, 84, 96), cols = 3, innerSash = true }
		)
	end
	julietRail(F, 0.95, 7.46, 3.45, 0.94, rgb(214, 218, 222), 0.16, "BalconyRail")
	detailWin(F, (towerU0 + h) / 2, 6.75, 2.05, 6.35, {
		frame = CHARCOAL,
		glass = rgb(70, 104, 118),
		cols = 2,
		rows = 4,
		stain = false,
	})
	downspout(F, h - 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, nil)
end

-- =============================================================================
-- 2. 강남1길 128: 3층 갈색 혼합 벽돌 모서리 상가(좌 이박사수학 + 중 해치 초밥&이자카야 + 우 개방 주차통로)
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

	Dress.mass(F, "UpperBody", -h, h, 3.4, TOP, 0, b.D, brick)
	Dress.parapet(b, TOP, 0.52, brick, rgb(106, 84, 72))
	roofGear(b, TOP, brick, -3.5)
	frontShopWall(
		F,
		h,
		3.4,
		hasShop,
		r0,
		r1,
		door,
		-3.65,
		0.75,
		0.14,
		2.46,
		brick,
		rgb(52, 40, 32),
		rgb(52, 48, 44)
	)
	dressShopDoor(F, door, 0.14)

	-- 좌(-u) 이박사수학 목재 매입 현관 + 녹색/분홍 2단 대형 현판(전화번호 제외!)
	recessedEntry(F, -4.75, 0.12, 1.75, 2.36, {
		frame = rgb(58, 40, 28),
		portalLook = woodDark,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
	})
	Dress.sign(F, -4.75, 2.74, 0.24, 1.85, 0.42, rgb(42, 34, 30), {
		{ text = "이박사수학", color = OFF_WHITE, sy = 0.70 },
	}, { lit = false })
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
	Dress.sign(F, -4.75, 6.46, 0.25, 2.24, 0.92, rgb(104, 152, 118), {
		{ text = "이박사수학", color = WHITE, sy = 0.66, thick = 0.03 },
	}, { lit = true })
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
	}, { lit = false })

	-- 중 해치 초밥&이자카야(목재 기둥 서라운드 + 흑갈색 간판 + 돌출 사각 조명 '해치' 간판)
	for _, wu in { -3.72, 0.82 } do
		Dress.box(F, "WoodPier", wu, 1.48, 0.18, 0.22, 2.96, 0.14, woodDark)
	end
	framedSign(F, -1.45, 2.96, 0.20, 4.25, 0.56, rgb(64, 46, 34), rgb(30, 26, 24), {
		{
			text = "해치 초밥&amp;이자카야",
			color = rgb(242, 228, 198),
			sy = 0.66,
			thick = 0.025,
		},
	}, { lamps = 2 })
	Dress.blade(F, 1.06, 2.26, 0.52, 0.60, WHITE, {
		{ text = "해치", color = INK, sy = 0.58 },
	})

	-- 우(+u) 실제 깊이감 있는 개방형 주차 통로(벽돌 기둥 + 내부 음영 + 실외기 + 벽등 + 암갈색 우수관)
	Dress.box(
		F,
		"PassWallBack",
		3.15,
		1.56,
		-1.45,
		3.25,
		3.12,
		0.18,
		{ color = rgb(46, 44, 44), material = CONCRETE },
		true
	)
	Dress.box(
		F,
		"PassCeiling",
		3.15,
		3.04,
		-0.68,
		3.35,
		0.18,
		1.65,
		{ color = rgb(58, 56, 54), material = CONCRETE }
	)
	Dress.box(F, "PassWallL", 1.52, 1.56, -0.68, 0.18, 3.12, 1.65, brickDark)
	Dress.box(F, "PassWallR", 4.78, 1.56, -0.68, 0.18, 3.12, 1.65, brickDark)
	Dress.box(
		F,
		"PassDarkMask",
		3.15,
		1.56,
		0.04,
		3.18,
		3.04,
		0.06,
		{ color = rgb(26, 24, 24), material = SMOOTH }
	)
	Dress.box(F, "PassBrickPier", 5.36, 1.70, 0.10, 1.18, 3.40, 0.22, brick, true)
	acUnit(F, 3.20, 0.72, -1.25, 0.6, 1)
	downspout(F, 4.92, 0.08, TOP, 0.08, rgb(76, 58, 48))
	addrPlate(F, 5.42, 2.02, "128", 0.22)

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
	dressSideWalls(b, TOP, 3, rgb(58, 50, 46), nil)
end

-- =============================================================================
-- 3. 강남1길 130: 단층 크림 미장 상가 '황해 수육'(분리형 어닝 2기 + 좌측 3분할 창 + 인조잔디 앞마당)
-- 근거: PAIRS/Gangnam1East__강남1길_130.jpg + Uviyhq7WUg:180° (VyaSJm6tg7:172°)
-- =============================================================================
Gangnam1East["강남1길 130"] = function(model: Model)
	local stucco: Dress.Look = { color = rgb(232, 228, 222), family = "dryvit" }
	local darkTrim: Dress.Look = { color = rgb(52, 42, 38), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 3.2, 3.45, stucco)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 4.32

	Dress.parapet(b, 3.45, TOP - 3.45, stucco, rgb(92, 48, 44))
	Dress.box(F, "RoofCopingBar", 0, TOP + 0.06, 0.14, b.W + 0.16, 0.12, 0.24, darkTrim)
	Dress.box(
		F,
		"FasciaMold",
		0,
		2.76,
		0.16,
		b.W + 0.08,
		0.07,
		0.08,
		{ color = rgb(198, 194, 188), family = "dryvit" }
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
	-- 분리형 어두운 차콜 어닝 2기(좌 출입베이 + 우 식사창베이 — 단일 어닝 오류 교정!)
	ribbedAwning(F, -0.15, 2.66, 2.90, 0.72, 0.38, rgb(32, 34, 38), {
		valanceText = "황해수육",
		wOff = 0.14,
	})
	ribbedAwning(F, 3.65, 2.66, 4.15, 0.72, 0.38, rgb(32, 34, 38), {
		valanceText = "소꼬리 · 스지 · 아롱사태",
		wOff = 0.14,
	})
	-- 주 간판 '황해 수육'(어두운 붓글씨 '황해' + 흑색 각인 박스 '수육' + 우측 메뉴 부제, 전화번호 제외)
	Dress.box(
		F,
		"SealDot",
		-1.45,
		3.55,
		0.20,
		0.24,
		0.24,
		0.04,
		{ color = rgb(168, 42, 40), material = METAL }
	)
	Dress.sign(F, -0.35, 3.55, 0.24, 1.85, 0.78, nil, {
		{ text = "황 해", color = rgb(46, 48, 54), sy = 0.84, thick = 0.03 },
	}, { lit = false })
	Dress.sign(F, 1.05, 3.55, 0.24, 0.96, 0.56, rgb(34, 36, 42), {
		{ text = "수육", color = WHITE, sy = 0.74, thick = 0.02 },
	}, { lit = true })
	Dress.sign(F, 4.15, 3.24, 0.24, 2.85, 0.34, nil, {
		{ text = "소꼬리 · 스지 · 아롱사태", color = rgb(52, 54, 58), sy = 0.78 },
	}, { lit = false })
	-- 우측 유리창 세로 메뉴 시트
	for i, lbl in { "소꼬리", "스지", "아롱사태" } do
		Dress.sign(F, 2.15 + (i - 1) * 1.25, 1.32, 0.22, 0.42, 1.18, rgb(34, 36, 40), {
			{ text = lbl, color = OFF_WHITE, sy = 0.56 },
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
-- 4. 강남1길 132: 3층 장미갈색 화강석 상가(1층 붉은 천막·봄! 미나리 메뉴 + 3층 키키엔지니어링)
-- 근거: PAIRS/Gangnam1East__강남1길_132.jpg + mR1lc2RuML7afe9zMW93mg:158°
-- =============================================================================
Gangnam1East["강남1길 132"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(146, 118, 112), family = "granite_panel" }
	local stoneDark: Dress.Look = { color = rgb(94, 72, 68), family = "granite_panel" }
	local redCanopy: Dress.Look = { color = rgb(178, 36, 40), material = FABRIC }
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
	Dress.parapet(b, TOP, 0.52, stone, rgb(104, 86, 84))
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
		rgb(112, 28, 30),
		rgb(52, 54, 58)
	)
	dressShopDoor(F, door, 0.14, rgb(142, 28, 32))

	-- 1층 붉은 천막 파사드 + 적·황 줄무늬 밸런스 + '봄! 미나리 메뉴 나왔습니다!' 배너 + 적색 카펫 매트
	local sm, sw = (-h + 0.20 + stairU0 - 0.18) / 2, (stairU0 - 0.18) - (-h + 0.20)
	Dress.box(F, "RedTentFascia", sm, 3.05, 0.20, sw, 1.32, 0.16, redCanopy)
	ribbedAwning(F, sm, 2.52, sw, 0.72, 0.42, rgb(186, 40, 42), {
		stripes = rgb(236, 202, 54),
		wOff = 0.14,
	})
	Dress.sign(F, sm - 0.55, 2.02, 0.88, sw * 0.78, 0.36, rgb(174, 34, 38), {
		{
			text = "봄! 미나리 메뉴 나왔습니다!",
			color = rgb(252, 228, 86),
			sy = 0.76,
			thick = 0.02,
		},
	}, { lit = false })
	-- 하부 붉은 웨인스코트 + 파란 배달 크레이트 + 출입구 적색 레드카펫
	Dress.box(F, "RedWainscot", sm - 1.35, 0.46, 0.20, sw - 2.9, 0.82, 0.08, redCanopy)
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
		1.25,
		0.025,
		1.65,
		{ color = rgb(138, 26, 30), material = FABRIC }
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
	Dress.sign(F, -h + 0.25 + kikiW / 2, 7.62, 0.24, kikiW, 1.48, rgb(58, 94, 166), {
		{
			text = "키키엔지니어링",
			color = rgb(248, 212, 74),
			y = 0.32,
			sy = 0.44,
			thick = 0.03,
		},
		{ text = "주택전문 · 상가 · 공장 · 창고", color = WHITE, y = 0.74, sy = 0.30 },
	}, { lit = true })
	local tagU = stairU0 - 1.15
	for i, tag in { "불연재", "고단열", "친환경", "차음성" } do
		Dress.sign(F, tagU, 8.20 - (i - 1) * 0.38, 0.24, 1.55, 0.32, WHITE, {
			{ text = tag, color = rgb(44, 72, 146), sy = 0.76, thick = 0.02 },
		}, { lit = false })
	end
	detailWin(F, sm, 9.25, sw - 0.5, 1.20, { frame = CHARCOAL, glass = rgb(64, 96, 112), cols = 4 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
end

-- =============================================================================
-- 5. 강남1길 136: 3층 베이지핑크 화강석 상가 '들풀 주막' + 좌 매입 무지개 줄무늬 셔터
-- 근거: PAIRS/Gangnam1East__강남1길_136.jpg (wksU9L4mT3lLokBZv_49ig:175°)
-- 주: Round 6 북측 정면(N) 출입문 이전·통행 100% 보존!
-- =============================================================================
Gangnam1East["강남1길 136"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(176, 152, 142), family = "granite_panel" }
	local brownStone: Dress.Look = { color = rgb(118, 94, 84), family = "granite_panel" }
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
	-- 1층 갈색 화강석 점포 기둥 서라운드
	Dress.box(N, "PortalPierL", -2.36, 1.48, 0.16, 0.34, 2.96, 0.12, brownStone)
	Dress.box(N, "PortalPierR", hn - 0.72, 1.48, 0.16, 1.24, 2.96, 0.12, brownStone)

	-- 좌(-u) 매입 무지개 핀스트라이프 롤러셔터(PAIRS 136 실측)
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
	-- 주 간판 '들 풀 주막' + 우측 돌출 세로 간판 + 녹색 상단 메뉴 띠 + 실외기(루버 덮개) + 주소판 136
	framedSign(N, 1.45, 3.16, 0.22, 7.55, 1.18, rgb(146, 138, 134), rgb(228, 224, 218), {
		{ text = "들  풀", color = INK, x = 0.40, sx = 0.56, sy = 0.74, thick = 0.035 },
		{ text = "주막", color = INK, x = 0.80, sx = 0.24, sy = 0.44, thick = 0.02 },
	}, { lamps = 2 })
	Dress.blade(N, hn - 0.18, 3.05, 0.78, 1.56, rgb(228, 226, 222), {
		{ text = "들\n풀\n주막", color = INK, sy = 0.82, thick = 0.02 },
	})
	Dress.sign(N, 1.55, 2.28, 0.22, 3.65, 0.40, rgb(66, 118, 72), {
		{ text = "통다슬기 · 다슬기냉채", color = WHITE, sy = 0.72, thick = 0.02 },
	}, { lit = false })
	Dress.sign(N, 4.15, 0.92, 0.22, 1.65, 0.74, rgb(48, 88, 52), {
		{ text = "단체예약 환영", color = rgb(246, 232, 128), sy = 0.52 },
	}, { lit = false })
	-- 점포 좌측 바닥 거치 은색 루버 실외기
	Dress.box(
		N,
		"FloorACBase",
		-1.45,
		0.14,
		0.42,
		1.12,
		0.28,
		0.68,
		{ color = SILL_STONE, material = CONCRETE },
		true
	)
	Dress.box(
		N,
		"FloorACBody",
		-1.45,
		0.92,
		0.44,
		0.92,
		1.28,
		0.46,
		{ color = rgb(196, 200, 204), material = METAL },
		true
	)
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
	local mahogany: Dress.Look = { color = rgb(62, 50, 48), family = "granite_panel" }
	local pinkStone: Dress.Look = { color = rgb(184, 174, 174), family = "granite_panel" }
	local brickTower: Dress.Look = { color = rgb(98, 78, 76), family = "brick_red" }
	local ochreLouver: Dress.Look = { color = rgb(196, 156, 54), material = METAL }
	local towerU0 = h - 3.45

	Dress.mass(F, "Ground1F", -h, h, 0, 3.65, 0, b.D, mahogany)
	Dress.mass(F, "UpperBody", -h, h, 3.65, TOP, 0, b.D, pinkStone)
	Dress.parapet(b, TOP, 0.52, pinkStone, rgb(88, 82, 84))
	roofGear(b, TOP, pinkStone, -3.2)

	-- 1층 좌·중 LOGIN 돌출 석재 코니스 + 매입 유리 상가 + 2단 화강석 진입계단 + 은회색 'LOGIN' 라이트박스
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
	Dress.box(F, "LoginFascia", (-h + towerU0) / 2, 3.04, 0.16, towerU0 - -h, 1.05, 0.24, mahogany)
	glazing(
		F,
		-h + 0.55,
		towerU0 - 0.35,
		0.22,
		2.38,
		4,
		rgb(66, 54, 48),
		rgb(44, 52, 58),
		true,
		0.08
	)
	Dress.box(
		F,
		"LoginStep",
		(-h + towerU0) / 2,
		0.12,
		0.42,
		towerU0 - -h - 0.6,
		0.24,
		0.72,
		{ color = rgb(124, 118, 114), family = "granite_panel" },
		true
	)
	framedSign(F, -h + 2.35, 3.04, 0.30, 2.15, 0.56, rgb(182, 184, 188), rgb(212, 214, 218), {
		{ text = "LOGIN", color = WHITE, sy = 0.68, thick = 0.025 },
	}, { border = 0.04 })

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
	Dress.sign(F, portU + 0.78, 2.96, 0.66, 1.05, 0.36, nil, {
		{ text = "풍  경", color = rgb(236, 224, 210), sy = 0.76 },
	}, { lit = false })

	-- 우측 암적갈색 벽돌 계단탑(3×4 코발트 반사유리) + 인접 황토색 가로 루버 스크린(1파트 용접)
	Dress.box(F, "TowerBrickWall", portU, 6.95, 0.14, portW + 0.04, 6.55, 0.22, brickTower)
	detailWin(F, portU, 6.95, portW - 0.96, 6.10, {
		frame = INK,
		glass = rgb(36, 82, 158),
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
		detailWin(
			F,
			-4.15,
			v,
			2.45,
			1.55,
			{ frame = rgb(58, 52, 50), glass = rgb(40, 86, 152), cols = 2, innerSash = true }
		)
		detailWin(
			F,
			-0.85,
			v,
			2.15,
			1.55,
			{ frame = rgb(58, 52, 50), glass = rgb(40, 86, 152), cols = 2, innerSash = true }
		)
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
	local stucco: Dress.Look = { color = rgb(174, 172, 170), family = "granite_panel" }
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
		rgb(54, 68, 78)
	)
	dressShopDoor(F, door, 0.14)

	-- 남(F)·동(R) 코너 연속 GS25 암갈색 파사드 + 밝은 하늘색 가로띠 + 중앙 선명한 GS25(검정 바탕)
	for _, f in { F, R } do
		local fw = f.width
		if f == R then
			glazing(R, -hr + 0.35, hr - 0.35, 0.14, 2.46, 4, INK, rgb(54, 68, 78), true, 0.14)
		end
		Dress.box(f, "GSFascia", 0, 2.96, 0.20, fw + 0.08, 0.72, 0.14, brownFascia)
		Dress.box(f, "GSBar", 0, 2.96, 0.28, fw - 0.10, 0.24, 0.04, gsSky)
		Dress.sign(f, -0.35, 2.96, 0.34, 2.25, 0.56, rgb(32, 36, 42), {
			{ text = "GS25", color = WHITE, sy = 0.78, thick = 0.03 },
		}, { lit = true })
		-- 2층 중앙 기둥으로 분리된 2개 대형 다중 새시 창(하부 여닫이 포함!)
		detailWin(
			f,
			-fw * 0.26,
			5.18,
			fw * 0.40,
			2.15,
			{ frame = CHARCOAL, glass = rgb(48, 66, 78), cols = 4, hopper = true }
		)
		detailWin(
			f,
			fw * 0.26,
			5.18,
			fw * 0.40,
			2.15,
			{ frame = CHARCOAL, glass = rgb(48, 66, 78), cols = 4, hopper = true }
		)
		-- 3층 흰 창틀 + 흰 발코니 난간
		for _, u in { -fw * 0.25, fw * 0.25 } do
			detailWin(
				f,
				u,
				8.38,
				2.75,
				1.62,
				{ frame = WHITE, glass = rgb(62, 82, 94), cols = 2, innerSash = true }
			)
			julietRail(f, u, 7.50, 2.95, 0.92, rgb(224, 226, 230), 0.18, "BalconyRail")
		end
	end
	-- GS25 앞 실측 소품: 좌측 야외 테이블·의자·화분(placeShrub) + 빨간 행사상품 박스 + 녹색 잔디블록 앞마당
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
	for _, tu in { -4.6, -2.8 } do
		Dress.box(
			F,
			"PatioTable",
			tu,
			0.72,
			0.88,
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
			0.88,
			0.08,
			0.72,
			0.08,
			{ color = CHARCOAL, material = METAL }
		)
		for _, s in { -0.58, 0.58 } do
			Dress.box(
				F,
				"PatioChair",
				tu + s,
				0.42,
				0.88,
				0.42,
				0.05,
				0.42,
				{ color = OFF_WHITE, material = SMOOTH }
			)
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
	forecourt(R, -hr, hr, 1.85, { kind = "grassblock", topY = 0.14, stallPitch = 2.8 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, R)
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
	framedSign(F, sm, 2.96, 0.22, sw - 0.12, 0.72, CHARCOAL, rgb(28, 30, 34), {
		{
			text = "살아있네",
			color = rgb(242, 68, 54),
			x = 0.36,
			sx = 0.46,
			sy = 0.72,
			thick = 0.03,
		},
		{
			text = "아귀",
			color = rgb(246, 204, 62),
			x = 0.74,
			sx = 0.28,
			sy = 0.74,
			thick = 0.03,
		},
	}, { lamps = 3 })
	-- 점포 앞 대형 베이지 실외기 2기 + 녹색 잔디블록 주차 앞마당(mtU_hzj7NH:290° 실측)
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
			{ color = rgb(214, 210, 200), material = METAL },
			true
		)
	end
	forecourt(F, -h, towerU0, 1.95, { kind = "grassblock", topY = 0.14, stallPitch = 2.75 })

	-- 2층 스마트독서실(하부 여닫이 포함 5칸 창 + 유리 상단 간판, 전화번호 제외)
	detailWin(
		F,
		sm,
		5.18,
		sw - 0.20,
		1.72,
		{ frame = CHARCOAL, glass = rgb(52, 70, 86), cols = 5, hopper = true }
	)
	Dress.sign(F, sm, 5.42, 0.24, sw * 0.74, 0.48, rgb(42, 54, 72), {
		{ text = "스마트독서실", color = WHITE, sy = 0.74, thick = 0.025 },
	}, { lit = true })
	-- 3층 좌우 암회색 루버 셔터 장식 + 흰 창틀 + 흰 발코니 난간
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
		julietRail(F, u, 7.50, 2.65, 0.90, rgb(222, 224, 228), 0.18, "BalconyRail")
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
	dressSideWalls(b, TOP, 3, WHITE, nil)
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
-- 9. 강남1길 144: 2층 노출콘크리트 안동제자교회(형틀 줄눈 + 2층 돌출 커튼월 + 매입 현관 + 화분·관목)
-- 근거: PAIRS/Gangnam1East__강남1길_144.jpg (i4hr4qOrCb5Kh3vM50aJ-A:188°)
-- =============================================================================
Gangnam1East["강남1길 144"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 7.6
	local concrete: Dress.Look = { color = rgb(166, 166, 162), family = "painted_concrete" }
	local seamCol: Dress.Look = { color = rgb(126, 126, 122), family = "painted_concrete" }
	local darkEntry: Dress.Look = { color = rgb(40, 38, 40), family = "slate_stone" }

	Dress.mass(F, "ChurchBody", -h, h, 0, TOP, 0, b.D, concrete)
	Dress.parapet(b, TOP, 0.56, concrete, rgb(118, 120, 124))
	roofGear(b, TOP, concrete, -3.5)
	-- 노출콘크리트 송판/유로폼 가로·세로 줄눈(painted_concrete — granite_panel 아님!)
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

	-- 좌측(-u) 1·2층 다중 격자창(정치/인물 현수막 제외, 창 앞 실측 관목·화분 배치)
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
	pottedPlant(
		F,
		-h + 1.85,
		0,
		0.55,
		0.46,
		0.34,
		V(1.15, 1.05, 0.85),
		CHARCOAL,
		rgb(48, 86, 44),
		"hedge"
	)
	pottedPlant(
		F,
		-h + 3.25,
		0,
		0.55,
		0.44,
		0.34,
		V(0.95, 0.92, 0.78),
		CHARCOAL,
		rgb(56, 98, 48),
		"boxwood"
	)

	-- 우측(+u) 2층 돌출 다각/곡면 커튼월(상부 대형 + 하부 호퍼 열) + 암갈색 파사드 '안동제자교회'
	local bayMid, bayW = 1.65, 7.85
	Dress.box(F, "BayOverhang", bayMid, 5.38, 0.36, bayW, 3.45, 0.72, concrete)
	detailWin(F, bayMid, 5.42, bayW - 0.48, 2.78, {
		frame = INK,
		glass = rgb(62, 98, 118),
		cols = 6,
		w = 0.74,
		hopper = true,
		stain = false,
	})
	framedSign(F, bayMid + 0.25, 3.04, 0.36, bayW - 0.35, 0.76, rgb(54, 52, 54), rgb(34, 34, 38), {
		{ text = "안 동 제 자 교 회", color = OFF_WHITE, sy = 0.68, thick = 0.03 },
	}, { border = 0.05, lamps = 3 })

	-- 1층 깊이감 있는 매입 교회 현관 + 좌측 '정하어린이 영어도서관' + 우측 보조문·우편함·144 번호판·화분
	recessedEntry(F, bayMid + 0.15, 0.12, 2.45, 2.38, {
		frame = CHARCOAL,
		portalLook = darkEntry,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
	})
	Dress.sign(F, bayMid - 1.85, 2.02, 0.24, 1.55, 0.62, rgb(232, 228, 220), {
		{ text = "정하어린이\n영어도서관", color = rgb(44, 96, 72), sy = 0.72 },
	}, { lit = false })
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
	downspout(F, h - 0.20, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 2, CHARCOAL, nil)
end

-- =============================================================================
-- 10. 강남1길 150: 단층 연크림 조립식 패널 건물(좌·우 삼각 파라펫 + 둥근 브론즈 차양 + 어두운 보도 앞마당)
-- 근거: PAIRS/Gangnam1East__강남1길_150.jpg (WYpc-8cdw0_R0-ujU-Eltw:113°)
-- =============================================================================
Gangnam1East["강남1길 150"] = function(model: Model)
	local b = safeOpen(model, { everything = true }, V(-0.94, 0, -0.35))
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 3.65
	local panel: Dress.Look = { color = rgb(206, 208, 198), family = "metal_panel" }
	local seamLook: Dress.Look = { color = rgb(156, 160, 152), family = "metal_panel" }
	local trim: Dress.Look = { color = rgb(36, 38, 42), material = METAL }

	Dress.mass(F, "PanelBody", -h, h, 0, TOP, 0, b.D, panel)
	Dress.box(F, "RoofFascia", 0, TOP + 0.12, -b.D / 2, b.W + 0.18, 0.24, b.D + 0.18, trim)
	-- 세로 샌드위치 패널 줄눈(metal_panel 용접)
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

	-- 좌·우 양쪽 삼각 경사 파라펫 날개벽(PAIRS 150 실측: 우측도 올라감!)
	for _, s in { -1, 1 } do
		local w = Instance.new("WedgePart")
		w.Name = "WingParapet"
		w.Anchored = true
		w.CanCollide = false
		w.Size = V(0.24, 1.35, b.W * 0.26) * SPM
		w.CFrame = F.cf
			* CFrame.new(V(s * (h - b.W * 0.13), TOP + 0.68, -0.14) * SPM)
			* CFrame.Angles(0, s * math.pi / 2, 0)
		w.Color = panel.color
		w.Material = METAL
		w.Parent = F.parent
		Dress.box(F, "WingPost", s * (h - 0.12), TOP + 0.72, -0.12, 0.24, 1.48, 0.28, trim)
	end

	-- 중앙 철문 + 둥근 브론즈 폴리카보네이트 아치 차양(흰 알루미늄 리브!) + 좌우 흰 이중 새시 창 + 우측 끝 보조철문·CCTV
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
		{ color = rgb(146, 148, 152), material = METAL }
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
	ribbedAwning(F, -1.45, 2.42, 2.85, 0.74, 0.34, rgb(68, 52, 46), { wOff = 0.04 })
	Dress.box(
		F,
		"AwningWhiteRim",
		-1.45,
		2.08,
		0.78,
		2.88,
		0.05,
		0.05,
		{ color = OFF_WHITE, material = METAL }
	)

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
		{ color = rgb(146, 148, 152), material = METAL }
	)
	cctvCam(F, h - 0.75, 3.18, 0.06)
	-- 검정 수직 우수관 2기 + 우측 기대 놓은 붉은 철제 선반 프레임 + 어두운 보도블록 앞마당(흰 주차선)
	downspout(F, -h + 0.18, 0.06, TOP, 0.05, INK)
	downspout(F, 0.38, 0.06, TOP, 0.05, INK)
	julietRail(F, 3.85, 0.04, 1.95, 1.05, rgb(134, 52, 38), 0.28, "LeanRack", true)
	forecourt(F, -h, h, 2.25, { kind = "concrete", topY = 0.12, stallPitch = 3.2, kerb = true })
	dressSideWalls(b, TOP, 1, WHITE, nil)
end

-- =============================================================================
-- 11. 강남1길 133-3: 2층 백색 세라믹벽돌 상가 'Seafood Restaurant 바다'(좌측 회색벽돌 날개 + 2분리 어닝)
-- 근거: PAIRS/Gangnam1East__강남1길_133-3.jpg (fEFyMY4eNuV4XvrDtWXgrA:283°)
-- =============================================================================
Gangnam1East["강남1길 133-3"] = function(model: Model)
	local whiteTile: Dress.Look = { color = rgb(228, 226, 222), family = "tile_small" }
	local grayBrick: Dress.Look = { color = rgb(146, 146, 148), family = "tile_small" }
	local darkPlinth: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -1.8, 3.55, whiteTile)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 6.85

	-- 하단 검정 기단 + 1/2층 사이 회색 벽돌 돌출 띠 + 2층 후퇴 백색 본체 + 좌측 철골 페르골라 지붕
	Dress.box(F, "DarkPlinth", 0, 0.22, 0.16, b.W + 0.08, 0.44, 0.14, darkPlinth)
	Dress.box(F, "MidBrickLedge", 0, 3.68, 0.20, b.W + 0.14, 0.28, 0.24, grayBrick)
	Dress.mass(F, "Upper2F", -h + 0.45, h - 0.35, 3.55, TOP, 0.75, b.D, whiteTile)
	Dress.box(F, "RoofFascia2F", 0, TOP + 0.18, -b.D / 2, b.W - 0.4, 0.36, b.D - 0.6, whiteTile)
	Dress.box(F, "RoofCoping2F", 0, TOP + 0.42, -b.D / 2, b.W - 0.3, 0.14, b.D - 0.5, roofDark)
	-- 좌측 2층 테라스 철골 캐노피(PAIRS 133-3 좌상단 실측)
	Dress.box(F, "TerraceCanopy", -h + 1.65, 5.95, -0.32, 3.15, 0.12, 1.35, roofDark)
	Dress.box(F, "TerracePost", -h + 0.42, 4.78, 0.18, 0.10, 2.34, 0.10, roofDark)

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

	-- 분리형 암회색 리브 어닝 2기(좌 출입베이 + 우 식사창베이) + 둥근 타원형 테두리 'Seafood Restaurant 바다' 간판
	ribbedAwning(F, -1.45, 2.66, 3.75, 0.72, 0.34, rgb(58, 56, 62), { wOff = 0.14 })
	ribbedAwning(F, 3.15, 2.66, 4.45, 0.72, 0.34, rgb(58, 56, 62), { wOff = 0.14 })
	framedSign(F, -1.55, 3.24, 0.24, 2.55, 0.72, CHARCOAL, rgb(238, 238, 236), {
		{ text = "Seafood\nRestaurant", color = rgb(72, 74, 80), x = 0.22, sx = 0.36, sy = 0.56 },
		{ text = "바다", color = INK, x = 0.66, sx = 0.52, sy = 0.80, thick = 0.03 },
	}, { border = 0.06, lamps = 2 })
	-- 2층 창 + 상부 암회색 차양 + 중앙 회색 벽돌 패널
	Dress.box(F, "UpperGrayCenter", 0, 5.15, -0.70, 2.25, 1.55, 0.08, grayBrick)
	for _, u in { -2.2, 2.2 } do
		detailWin(
			F,
			u,
			5.12,
			2.15,
			1.28,
			{ frame = CHARCOAL, glass = rgb(54, 70, 82), cols = 2, w = -0.72, innerSash = true }
		)
		Dress.box(F, "WinHood2F", u, 5.92, -0.52, 2.35, 0.12, 0.42, roofDark)
	end
	addrPlate(F, -3.52, 2.12, "133-3", 0.22)
	downspout(F, h - 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 2, CHARCOAL, nil)
end

-- =============================================================================
-- 12. 강남1길 133-4: 33.7m 대형 2층 코너 상가 '일곡빌딩' (bb·q CHICKEN & BEER + 상단 황금 루버)
-- 근거: PAIRS/Gangnam1East__강남1길_133-4.jpg (d3QnQrYAnG:109°)
-- =============================================================================
Gangnam1East["강남1길 133-4"] = function(model: Model)
	local darkBase: Dress.Look = { color = rgb(44, 46, 52), family = "slate_stone" }
	local upperGray: Dress.Look = { color = rgb(138, 140, 144), family = "granite_panel" }
	local oliveLouver: Dress.Look = { color = rgb(174, 162, 46), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, 8.4, 3.6, darkBase)
	if not b then
		return
	end
	local F, R = b.front, b.right
	local h, hr, TOP = b.W / 2, R.width / 2, 7.65

	Dress.mass(F, "Upper2F", -h, h, 3.6, TOP, 0, b.D, upperGray)
	Dress.parapet(b, TOP, 0.45, upperGray, rgb(58, 60, 66))
	-- 옥상 중앙 펜트하우스 + 3단 황금올리브 가로 루버 스크린(1파트씩 용접)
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
		for i = 0, 3 do
			table.insert(
				pieces,
				Dress.box(
					rf,
					"Luv",
					0,
					TOP + 0.18 + i * 0.34,
					0.16,
					rf.width + 0.12,
					0.10,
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

	-- 좌측 '일곡빌딩' 매입 로비 출입구 + 은색 입체 글씨 + 상가 임대 표지(전화번호 제외)
	recessedEntry(F, -h + 4.8, 0.10, 2.25, 2.48, {
		frame = CHARCOAL,
		portalLook = darkBase,
		w = 0.14,
		steps = 1,
		doubleDoor = true,
		plateNum = "133-4",
		plateSide = -1,
	})
	Dress.sign(F, -h + 4.8, 3.06, 0.24, 3.2, 0.56, nil, {
		{ text = "일곡빌딩", color = rgb(208, 210, 214), sy = 0.72, thick = 0.02 },
	}, { lit = false })

	-- 우측 bb·q CHICKEN & BEER (빨간 bb·q 사각 배지 + 볼드 흰 영문 + 원형 돌출 간판 + 하단 매장 메뉴띠)
	Dress.box(
		F,
		"BBQBandF",
		8.2,
		3.08,
		0.20,
		12.2,
		0.88,
		0.14,
		{ color = rgb(34, 36, 42), material = METAL }
	)
	Dress.sign(F, 3.75, 3.08, 0.29, 2.25, 0.62, rgb(206, 44, 50), {
		{ text = "bb·q", color = WHITE, sy = 0.78, thick = 0.03 },
	}, { lit = true })
	Dress.sign(F, 9.55, 3.08, 0.29, 8.85, 0.72, nil, {
		{ text = "CHICKEN &amp; BEER", color = WHITE, sy = 0.76, thick = 0.03 },
	}, { lit = true })
	Dress.blade(F, h - 0.08, 3.08, 0.68, 0.68, rgb(206, 44, 50), {
		{ text = "bb·q", color = WHITE, sy = 0.58 },
	})
	Dress.sign(F, 5.2, 0.85, 0.22, 4.4, 0.72, rgb(42, 46, 52), {
		{ text = "Best of the Best Quality", color = rgb(232, 224, 198), sy = 0.48 },
	}, { lit = false })

	-- 2층 하부 여닫이(hopper) 포함 대형 리본 창 + 우측 코너면(R) bb·q + 2층 바바복싱
	for _, u in { -10.8, -1.0, 9.2 } do
		detailWin(
			F,
			u,
			5.45,
			8.65,
			1.92,
			{ frame = INK, glass = rgb(62, 84, 98), cols = 5, hopper = true }
		)
	end
	Dress.sign(F, 12.1, 5.82, 0.24, 2.25, 0.52, rgb(232, 230, 220), {
		{ text = "수강문의", color = rgb(44, 54, 72), sy = 0.66 },
	}, { lit = false })
	glazing(R, -hr + 0.5, hr - 0.5, 0.14, 2.55, 4, INK, rgb(44, 54, 62), true, 0.14)
	Dress.box(
		R,
		"BBQBandR",
		0,
		3.08,
		0.20,
		R.width - 0.8,
		0.88,
		0.14,
		{ color = rgb(34, 36, 42), material = METAL }
	)
	Dress.sign(R, -3.2, 3.08, 0.29, 2.1, 0.60, rgb(206, 44, 50), {
		{ text = "bb·q", color = WHITE, sy = 0.78, thick = 0.03 },
	}, { lit = true })
	Dress.sign(R, 1.8, 3.08, 0.29, 7.2, 0.68, nil, {
		{ text = "CHICKEN &amp; BEER", color = WHITE, sy = 0.74, thick = 0.03 },
	}, { lit = true })
	detailWin(
		R,
		0,
		5.45,
		R.width - 1.6,
		1.92,
		{ frame = INK, glass = rgb(62, 84, 98), cols = 4, hopper = true }
	)
	Dress.sign(R, 0, 5.82, 0.24, 4.6, 0.72, rgb(38, 66, 128), {
		{ text = "바바복싱", color = WHITE, sy = 0.74, thick = 0.03 },
	}, { lit = true })
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 2, INK, R)
end

-- =============================================================================
-- 13. 강남1길 133-5: 단층 숯불구이 식당 '이태백 숯불구이'(전폭 암회색 세로 격자 간판대 + 목재 포치 + 인조잔디)
-- 근거: PAIRS/Gangnam1East__강남1길_133-5.jpg (d3QnQrYAnG:289°)
-- =============================================================================
Gangnam1East["강남1길 133-5"] = function(model: Model)
	local darkWall: Dress.Look = { color = rgb(50, 46, 44), family = "metal_panel" }
	local wood: Dress.Look = { color = rgb(128, 78, 46), family = "wood_slat" }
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

	-- 옥상 전폭 어두운 골판 배경 + 용접 세로 살 프레임(RoofLattice) + 대형 입체 간판 '이태백 숯불구이'(전화번호 제외!)
	Dress.box(
		F,
		"SignBackdrop",
		0,
		TOP + 1.15,
		0.06,
		b.W - 0.25,
		1.62,
		0.08,
		{ color = rgb(36, 38, 42), family = "metal_panel" }
	)
	julietRail(F, 0, TOP + 0.34, b.W - 0.20, 1.65, rgb(48, 52, 56), 0.14, "RoofLattice")
	Dress.sign(F, -2.55, TOP + 1.56, 0.24, 1.85, 0.36, nil, {
		{ text = "착한돼지", color = rgb(232, 224, 198), sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, -1.95, TOP + 1.02, 0.26, 3.65, 1.02, nil, {
		{ text = "이태백", color = WHITE, sy = 0.84, thick = 0.04, stroke = INK },
	}, { lit = true })
	-- 붉은 원형 '숯불' 배지 + 흰 '구이'
	Dress.sign(F, 0.55, TOP + 1.04, 0.28, 1.48, 1.24, rgb(186, 34, 30), {
		{ text = "숯불", color = rgb(252, 222, 68), sy = 0.78, thick = 0.03 },
	}, { lit = true })
	Dress.sign(F, 2.55, TOP + 1.02, 0.26, 2.35, 1.02, nil, {
		{ text = "구이", color = WHITE, sy = 0.84, thick = 0.04, stroke = INK },
	}, { lit = true })

	-- 목재 처마 + 출입문 위 빨간 'LA갈비, 돼지갈비' 간판 + 우측 붉은 세로 입간판(전화번호 제외)
	Dress.box(F, "WoodCanopy", 0, 2.68, 0.42, b.W + 0.14, 0.20, 0.88, wood)
	Dress.sign(F, door, 2.56, 0.88, 2.55, 0.40, rgb(168, 34, 40), {
		{ text = "LA갈비 · 돼지갈비", color = WHITE, sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, h - 0.32, 1.52, 0.68, 0.56, 1.95, rgb(156, 46, 46), {
		{ text = "이\n태\n백\n숯\n불\n구\n이", color = rgb(248, 226, 168), sy = 0.88 },
	}, { lit = false })
	-- 앞 목재 난간(출입문 양옆) + 녹색 인조잔디 앞마당 + 우수관
	if door - 1.15 - (-h + 0.35) > 0.6 then
		julietRail(
			F,
			(-h + 0.35 + door - 1.15) / 2,
			0.04,
			(door - 1.15) - (-h + 0.35),
			0.82,
			rgb(114, 68, 40),
			0.58,
			"PorchRail"
		)
	end
	if h - 0.65 - (door + 1.15) > 0.6 then
		julietRail(
			F,
			(door + 1.15 + h - 0.65) / 2,
			0.04,
			(h - 0.65) - (door + 1.15),
			0.82,
			rgb(114, 68, 40),
			0.58,
			"PorchRail"
		)
	end
	forecourt(F, -h, h, 1.35, { kind = "turf", topY = 0.08 })
	downspout(F, h - 0.12, 0.08, TOP, 0.12, STEEL)
	dressSideWalls(b, TOP, 1, CHARCOAL, nil)
end

-- =============================================================================
-- 14. 강남1길 133-9: 3층 중회색 화강석 상가(좌 후니고래 + 우 분홍 에스헤어 + 2층 3창 + 벽돌 앞마당)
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

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.45, stone, rgb(74, 74, 78))
	roofGear(b, TOP, stone, (towerU0 + h) / 2)
	julietRail(F, -0.8, TOP + 0.45, b.W - 2.0, 0.88, rgb(42, 44, 48), 0.14, "RoofLattice")
	-- 양끝·계단탑 경계 돌출 암회색 석재 기둥(PAIRS 133-9 실측)
	for _, pu in { -h + 0.16, towerU0 - 0.14, h - 0.14 } do
		Dress.box(F, "StonePilaster", pu, TOP / 2, 0.10, 0.34, TOP, 0.16, stoneDark)
	end

	-- 좌(-u) 후니고래(깨끗한 흰 간판 + 매입 유리·흰문)
	glazing(F, -h + 0.38, split - 0.18, 0.12, 2.38, 3, WHITE, rgb(42, 68, 102), true, 0.12)
	framedSign(
		F,
		(-h + 0.30 + split - 0.08) / 2,
		2.94,
		0.22,
		(split - 0.08) - (-h + 0.30),
		0.74,
		OFF_WHITE,
		WHITE,
		{
			{ text = "후니고래", color = rgb(32, 72, 148), sy = 0.68, thick = 0.03 },
		},
		{ border = 0.04 }
	)

	-- 우(+u) 에스헤어: 분홍 포털 기둥·하단 벽체만 두르고 중앙 유리창(glazing)을 0.18에 선명히 노출(매몰 버그 수정!)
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
	framedSign(F, esMid, 2.94, 0.24, esW - 0.08, 0.74, rgb(222, 146, 166), rgb(238, 168, 184), {
		{ text = "에스헤어", color = rgb(138, 32, 68), sy = 0.70, thick = 0.03 },
	}, { border = 0.04 })

	-- 2층 3개 창(실측: 2개가 아니라 3개!) + 각 어닝 + 창문 가드레일
	for _, u in { -4.25, -0.95, 2.55 } do
		detailWin(
			F,
			u,
			5.18,
			2.15,
			1.35,
			{ frame = CHARCOAL, glass = rgb(56, 76, 84), cols = 2, innerSash = true }
		)
		ribbedAwning(F, u, 6.02, 2.35, 0.45, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
		julietRail(F, u, 4.46, 2.25, 0.42, CHARCOAL, 0.16, "WindowGuardRail")
	end
	-- 3층 좌측 창 + 중앙 작은 사각 창 + 우측 대형 발코니 창·검정 난간
	detailWin(
		F,
		-4.0,
		8.38,
		2.15,
		1.42,
		{ frame = CHARCOAL, glass = rgb(56, 76, 84), cols = 2, innerSash = true }
	)
	ribbedAwning(F, -4.0, 9.25, 2.35, 0.45, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
	detailWin(
		F,
		-1.25,
		8.58,
		0.66,
		0.78,
		{ frame = CHARCOAL, glass = rgb(56, 76, 84), cols = 1, stain = false }
	)
	detailWin(
		F,
		1.75,
		8.38,
		3.15,
		1.56,
		{ frame = CHARCOAL, glass = rgb(58, 82, 92), cols = 3, innerSash = true }
	)
	ribbedAwning(F, 1.75, 9.32, 3.35, 0.48, 0.24, rgb(40, 42, 46), { wOff = 0.06 })
	julietRail(F, 1.75, 7.52, 3.25, 0.92, CHARCOAL, 0.18, "BalconyRail")

	-- 우측 금색 멀리언 청유리 계단탑 + 매입 계단 로비 + 붉은 벽돌 포장 주차 앞마당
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
	forecourt(F, -h, h, 2.35, { kind = "brick", topY = 0.14, stallPitch = 2.65 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.18, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
end

-- =============================================================================
-- 15. 강남1길 133-11: 3층 중회색 화강석 상가(1층 옐로슈가·MAC + 2층 3창 + 금색 계단탑 + 벽돌 앞마당)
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
	Dress.sign(F, -3.55, 2.98, 0.24, 1.95, 0.50, rgb(236, 206, 52), {
		{ text = "옐로슈가", color = INK, sy = 0.68, thick = 0.025 },
	}, { lit = true })
	Dress.sign(F, 0.65, 2.98, 0.24, 2.75, 0.68, nil, {
		{ text = "MAC", color = WHITE, sy = 0.80, thick = 0.03 },
	}, { lit = true })
	Dress.sign(F, 0.65, 1.56, 0.22, 1.65, 0.48, nil, {
		{ text = "MAC", color = OFF_WHITE, sy = 0.72 },
	}, { lit = false })

	-- 2층 3개 창(실측: 2개가 아니라 3개!) + 각 어닝 + 창문 가드레일
	for _, u in { -4.15, -1.05, 2.15 } do
		detailWin(
			F,
			u,
			5.25,
			2.05,
			1.38,
			{ frame = CHARCOAL, glass = rgb(54, 72, 82), cols = 2, innerSash = true }
		)
		ribbedAwning(F, u, 6.10, 2.25, 0.44, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
		julietRail(F, u, 4.52, 2.15, 0.42, CHARCOAL, 0.16, "WindowGuardRail")
	end
	-- 3층 좌 창 + 중앙 작은 사각 창 + 우 넓은 발코니 창
	detailWin(
		F,
		-3.95,
		8.55,
		2.25,
		1.46,
		{ frame = CHARCOAL, glass = rgb(54, 72, 82), cols = 2, innerSash = true }
	)
	ribbedAwning(F, -3.95, 9.42, 2.45, 0.44, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
	detailWin(
		F,
		-1.35,
		8.72,
		0.64,
		0.74,
		{ frame = CHARCOAL, glass = rgb(54, 72, 82), cols = 1, stain = false }
	)
	detailWin(
		F,
		1.45,
		8.55,
		3.15,
		1.58,
		{ frame = CHARCOAL, glass = rgb(54, 72, 82), cols = 3, innerSash = true }
	)
	ribbedAwning(F, 1.45, 9.48, 3.35, 0.46, 0.22, rgb(40, 42, 46), { wOff = 0.06 })
	julietRail(F, 1.45, 7.66, 3.25, 0.92, CHARCOAL, 0.18, "BalconyRail")

	-- 우측 금색 멀리언 청유리 계단탑 + 매입 계단 로비 + 벽돌 포장 주차 앞마당 + 우측 골목 낮은 옹벽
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
	forecourt(F, -h, h, 2.45, { kind = "brick", topY = 0.14, stallPitch = 2.7 })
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
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
end

-- =============================================================================
-- 16. 강남1길 133-13: 3층 장미회색 화강석 상가 '강남노래연습장'(1층 흑색 포털 + 줄무늬 셔터 + 리본창)
-- 근거: PAIRS/Gangnam1East__강남1길_133-13.jpg (homCX0ovCECCWZ6R6I6Htg:290°)
-- =============================================================================
Gangnam1East["강남1길 133-13"] = function(model: Model)
	local b = safeOpen(model, { everything = true })
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local stone: Dress.Look = { color = rgb(164, 152, 148), family = "granite_panel" }
	local blackGranite: Dress.Look = { color = rgb(34, 32, 34), family = "slate_stone" }

	Dress.mass(F, "Body", -h, h, 0, TOP, 0, b.D, stone)
	Dress.parapet(b, TOP, 0.50, stone, rgb(118, 112, 110))
	roofGear(b, TOP, stone, -3.5)

	-- 1층 흑색 화강석 포털 프레임(PAIRS 133-13 실측: 흑색 1층 위에 장미회색 석재 띠간판!)
	Dress.box(F, "Portal1F", 0, 1.38, 0.12, b.W + 0.06, 2.76, 0.16, blackGranite)
	-- 장미회색 석재 파사드 위 직접 부착 볼드 검정 채널문자 '강남노래연습장'
	Dress.box(F, "SignLedge", 0, 2.80, 0.18, b.W + 0.10, 0.12, 0.22, stone)
	Dress.sign(F, 0.35, 3.22, 0.22, b.W - 1.2, 0.72, nil, {
		{
			text = "강남노래연습장",
			color = INK,
			sy = 0.78,
			thick = 0.04,
			stroke = rgb(52, 50, 50),
		},
	}, { lit = true })
	-- 좌측 매입 줄무늬 롤러셔터(청·황 핀스트라이프!) + 중앙 크림 패널 + 우측 매입 출입문·세로 포스터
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
	Dress.sign(F, 2.65, 1.35, 0.26, 0.78, 1.32, rgb(32, 48, 62), {
		{ text = "강남\n노래\n연습장", color = rgb(232, 92, 134), sy = 0.72 },
	}, { lit = false })
	addrPlate(F, -h + 0.42, 2.15, "133-13", 0.24)

	-- 2·3층 짙은 반사유리 연속 리본 창(하부 여닫이 포함)
	detailWin(
		F,
		0,
		5.18,
		b.W - 0.85,
		1.85,
		{ frame = INK, glass = rgb(40, 54, 64), cols = 5, hopper = true }
	)
	detailWin(
		F,
		0,
		8.38,
		b.W - 1.25,
		1.55,
		{ frame = INK, glass = rgb(46, 62, 74), cols = 4, innerSash = true }
	)
	downspout(F, -h + 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, INK, nil)
end

-- =============================================================================
-- 17. 강남1길 133-16: 대형 안동한우전문점 '금강옥'(가로 흰 사이딩 + 삼나무 판벽 + 한옥 기와 박공 포치)
-- 근거: PAIRS/Gangnam1East__강남1길_133-16.jpg (I3wcBAqUKVop_EBc3BM9fg:110°)
-- =============================================================================
Gangnam1East["강남1길 133-16"] = function(model: Model)
	local siding: Dress.Look = { color = rgb(234, 232, 226), family = "dryvit" }
	local seamLook: Dress.Look = { color = rgb(196, 194, 188), family = "dryvit" }
	local woodWall: Dress.Look = { color = rgb(146, 108, 72), family = "wood_slat" }
	local tileRoof: Dress.Look = { color = rgb(52, 54, 60), family = "roof_tile" }
	local b, hasShop, r0, r1, door = openGround(model, 2.6, 3.5, siding)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 5.45

	Dress.mass(F, "HighFrieze", -h, h, 3.5, TOP, 0, b.D, siding)
	Dress.parapet(b, TOP, 0.35, siding, rgb(58, 52, 48))
	-- 가로 랩사이딩 줄눈(dryvit — granite_panel 아님!)
	weldedWallSeams(F, "LapSidingSeams", -h + 0.2, h - 0.2, 0.3, 3.6, 0.36, 0.15, seamLook, false)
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
		rgb(62, 48, 38),
		rgb(48, 60, 62)
	)
	dressShopDoor(F, door, 0.14)

	-- 상단 삼나무 목재 판벽 + 선명한 '금 강 옥' 입체 글씨 + 붉은 '名家' 도장 + 좌·우 크림 쇼케이스 판
	Dress.box(F, "WoodFrieze", 0, 4.48, 0.18, b.W - 0.6, 1.56, 0.12, woodWall)
	Dress.sign(F, 0, 4.48, 0.30, 8.8, 1.24, nil, {
		{
			text = "금 강 옥",
			color = rgb(34, 24, 18),
			sy = 0.86,
			thick = 0.045,
			stroke = OFF_WHITE,
		},
	}, { lit = true })
	Dress.sign(F, 5.15, 4.48, 0.30, 0.62, 0.68, rgb(156, 36, 34), {
		{ text = "名\n家", color = WHITE, sy = 0.82 },
	}, { lit = false })
	for _, su in { -7.6, 7.6 } do
		framedSign(F, su, 4.48, 0.26, 3.45, 1.38, rgb(86, 62, 44), rgb(228, 224, 218), {
			{ text = "안동한우전문점", color = rgb(68, 52, 42), y = 0.24, sy = 0.26 },
			{ text = "금강옥", color = rgb(124, 58, 44), y = 0.64, sy = 0.42, thick = 0.02 },
		}, { border = 0.05, lit = false })
	end

	-- 출입문 위 한옥 목재 기와 박공 포치(기둥 2본 + 기와지붕 + 삼각 백색 현판 '금강옥 안동한우전문점')
	Dress.box(F, "PorticoRoof", door, 3.12, 0.44, 4.35, 0.22, 0.90, tileRoof)
	local porticoFace: Dress.Face = {
		cf = F.cf * CFrame.new(door * SPM, 0, 0.82 * SPM),
		width = 4.15,
		parent = F.parent,
	}
	Dress.gable(porticoFace, "PorticoGable", 3.24, 4.15, 0.92, 0.78, tileRoof)
	for _, s in { -1.65, 1.65 } do
		Dress.box(F, "PorticoPost", door + s, 1.52, 0.72, 0.16, 3.04, 0.16, woodWall, true)
	end
	Dress.sign(F, door, 3.08, 0.92, 3.25, 0.56, OFF_WHITE, {
		{ text = "금강옥", color = rgb(142, 38, 36), y = 0.30, sy = 0.36, thick = 0.02 },
		{ text = "안동한우전문점", color = INK, y = 0.72, sy = 0.38, thick = 0.02 },
	}, { lit = false })
	-- 앞 화분(철쭉/회양목 placeShrub) + 목재 벤치
	pottedPlant(
		F,
		door - 3.6,
		0,
		0.58,
		0.48,
		0.38,
		V(0.85, 0.82, 0.78),
		rgb(118, 76, 52),
		rgb(196, 84, 134),
		"azalea"
	)
	pottedPlant(
		F,
		door + 3.8,
		0,
		0.58,
		0.48,
		0.38,
		V(0.82, 0.88, 0.78),
		rgb(118, 76, 52),
		rgb(56, 102, 46),
		"boxwood"
	)
	addrPlate(F, door - 2.15, 2.02, "133-16", 0.22)
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 1, CHARCOAL, nil)
end

-- =============================================================================
-- 18. 강남1길 133-17: 3층 더스티핑크 화강석 상가 '스시 고타야'(2·3층 흰창+가드레일 + 벽돌 앞마당 + 소나무 화분)
-- 근거: PAIRS/Gangnam1East__강남1길_133-17.jpg (doMSPX4Ac5Jblr-WBamImQ:290°)
-- =============================================================================
Gangnam1East["강남1길 133-17"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(166, 152, 152), family = "granite_panel" }
	local towerStone: Dress.Look = { color = rgb(118, 118, 122), family = "granite_panel" }
	local darkBase: Dress.Look = { color = rgb(36, 38, 42), family = "slate_stone" }
	local b, hasShop, r0, r1, door = openGround(model, -0.8, 3.45, darkBase)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 10.2
	local towerU0 = h - 2.20

	Dress.mass(F, "UpperBody", -h, towerU0, 3.45, TOP, 0, b.D, stone)
	Dress.mass(F, "TowerMass", towerU0, h, 0, TOP, 0, b.D, towerStone)
	Dress.parapet(b, TOP, 0.50, stone, rgb(114, 108, 110))
	Dress.mass(F, "RoofPent", -h + 0.6, towerU0 - 0.4, TOP, TOP + 1.5, 1.8, 6.2, stone)
	frontShopWall(
		F,
		h,
		3.45,
		hasShop,
		r0,
		r1,
		door,
		-h + 0.35,
		towerU0 - 0.30,
		0.14,
		2.46,
		darkBase,
		INK,
		rgb(46, 58, 66)
	)
	dressShopDoor(F, door, 0.14)

	-- 1층 상단 더스티핑크 석재 파사드 위 'OMAKASE 스시 고타야' 짙은 간판판(전화번호 제외!) + 다운라이트
	local sm, sw = (-h + 0.25 + towerU0 - 0.25) / 2, (towerU0 - 0.25) - (-h + 0.25)
	Dress.box(F, "SushiStoneFascia", sm, 3.04, 0.16, sw + 0.3, 0.88, 0.14, stone)
	framedSign(F, sm, 3.04, 0.24, sw * 0.72, 0.56, CHARCOAL, rgb(34, 34, 38), {
		{ text = "OMAKASE", color = rgb(196, 190, 178), x = 0.16, sx = 0.22, sy = 0.38 },
		{
			text = "스시 고타야",
			color = rgb(246, 240, 228),
			x = 0.62,
			sx = 0.64,
			sy = 0.76,
			thick = 0.025,
		},
	}, { border = 0.04, lamps = 2 })

	-- 2·3층 흰 이중새시 창 + 각 창 하부 2단 스텐 가드레일(PAIRS 133-17 핵심 특징!)
	for _, v in { 5.25, 8.40 } do
		for _, u in { -3.05, 0.95 } do
			detailWin(
				F,
				u,
				v,
				2.75,
				1.48,
				{ frame = WHITE, glass = rgb(62, 92, 114), cols = 2, innerSash = true }
			)
			julietRail(F, u, v - 0.72, 2.95, 0.48, STAINLESS, 0.18, "WindowGuardRail", true)
		end
	end
	-- 우측 암회색 계단탑(매입 계단 로비 + 133-17 번호판 + 청유리 커튼월) + 벽돌 줄무늬 앞마당 + 분재 소나무 화분 3기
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
	forecourt(F, -h, h, 2.35, { kind = "brick", topY = 0.14, stallPitch = 2.6 })
	pottedPlant(
		F,
		towerU0 + 0.65,
		0.14,
		1.15,
		0.56,
		0.44,
		V(1.15, 1.05, 0.95),
		CHARCOAL,
		rgb(54, 102, 46),
		"pine_dwarf"
	)
	pottedPlant(
		F,
		towerU0 + 1.85,
		0.14,
		1.55,
		0.52,
		0.40,
		V(1.05, 0.92, 0.88),
		CHARCOAL,
		rgb(62, 110, 48),
		"pine_dwarf"
	)
	downspout(F, -h + 0.16, 0.08, TOP, 0.06, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, nil)
end

-- =============================================================================
-- 19. 강남1길 133-19: 3층 회색 화강석 상가 '서가참치'(가로 목재 루버 + 청색 채널간판·파란 어닝 + 2층 피부관리)
-- 근거: PAIRS/Gangnam1East__강남1길_133-19.jpg (Tv8rXgyypmH2BZ7g6P-6Rg:289°)
-- =============================================================================
Gangnam1East["강남1길 133-19"] = function(model: Model)
	local stone: Dress.Look = { color = rgb(166, 168, 170), family = "granite_panel" }
	local wood: Dress.Look = { color = rgb(124, 78, 44), family = "wood_slat" }
	local darkFrame: Dress.Look = { color = rgb(36, 40, 46), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -2.4, 3.4, wood)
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
		wood,
		rgb(48, 42, 38),
		rgb(42, 48, 54)
	)
	dressShopDoor(F, door, 0.14)

	-- 1층 암회색 포털 프레임 + 좌·우 가로 목재 루버 판(출입문 제외!)
	Dress.box(F, "PortalBeam1F", 0, 2.54, 0.22, b.W + 0.10, 0.28, 0.24, darkFrame)
	for _, s in { -1, 1 } do
		Dress.box(F, "PortalCol1F", s * (h - 0.16), 1.32, 0.22, 0.34, 2.64, 0.24, darkFrame)
	end
	if door + 1.15 < h - 0.45 then
		local uw = (h - 0.45) - (door + 1.15)
		local um = (door + 1.15 + h - 0.45) / 2
		Dress.box(F, "WoodSlatWallR", um, 1.26, 0.18, uw, 2.32, 0.08, wood)
		weldedWallSeams(
			F,
			"WoodSlatSeamsR",
			door + 1.2,
			h - 0.5,
			0.18,
			2.38,
			0.16,
			0.23,
			{ color = rgb(86, 52, 28), material = WOOD },
			false
		)
	end
	-- 회색 화강석 파사드 위 직접 부착 파란 채널글씨 '서가참치' + 하단 파란 골판 미니 어닝(전화번호 제외!)
	Dress.sign(F, -0.85, 3.16, 0.24, 4.95, 0.78, nil, {
		{
			text = "서가참치",
			color = rgb(30, 64, 138),
			sy = 0.84,
			thick = 0.04,
			stroke = WHITE,
		},
	}, { lit = true })
	ribbedAwning(F, -0.85, 2.74, 4.65, 0.48, 0.22, rgb(32, 72, 148), { wOff = 0.14 })

	-- 2층 하부 여닫이(hopper) 포함 대형 창 + 좌측 '피부관리 / 천연 아로마 테라피 관리 / 권 에스테틱'(전화번호 제외)
	detailWin(
		F,
		0,
		5.26,
		b.W - 1.1,
		1.88,
		{ frame = INK, glass = rgb(48, 64, 74), cols = 4, hopper = true }
	)
	Dress.sign(F, -3.15, 5.45, 0.24, 3.25, 1.15, WHITE, {
		{ text = "콜라겐의 관리 효과", color = INK, y = 0.22, sy = 0.22, thick = 0.015 },
		{
			text = "천연 아로마 테라피 관리",
			color = rgb(52, 56, 62),
			y = 0.72,
			sy = 0.24,
		},
	}, { lit = false })
	Dress.sign(F, -3.15, 4.68, 0.24, 3.25, 0.34, rgb(156, 42, 78), {
		{ text = "피부관리 · 권 에스테틱", color = WHITE, sy = 0.72 },
	}, { lit = false })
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
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
end

-- =============================================================================
-- 20 & 21. 강남1길 133-20 (쌍둥이 2동!):
--   vw-350-047322 (북측, '돌소갈비', ShopFloor) & vw-349-047323 (남측, '부광감자탕')
-- 근거: PAIRS/Gangnam1East__강남1길_133-20.jpg + Tv8rXgyypm:100° (GR6qFYZAW6:110°)
-- =============================================================================
local function build133_20_Twin(
	model: Model,
	shopName: string,
	isNorth: boolean,
	useInterior: boolean
)
	local stone: Dress.Look = { color = rgb(184, 168, 158), family = "granite_panel" }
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

	-- 양쪽 모서리 암회색·적벽돌 수직 세로띠(쌍둥이 건물 시그니처!)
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

	-- 1층 선명한 쌍둥이 간판(북 '돌소갈비' 밝은 목재바탕 흑색글씨 / 남 '부광감자탕' 암갈색바탕 주황글씨, 전화번호 0건)
	if isNorth then
		framedSign(F, -0.25, 2.98, 0.22, fw - 2.2, 0.68, rgb(78, 64, 54), rgb(216, 204, 182), {
			{ text = shopName, color = INK, sy = 0.76, thick = 0.03 },
		}, { border = 0.05, lamps = 2 })
		-- 돌소갈비 앞 대기 목재의자 4개(PAIRS 133-20 좌하단 실측)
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
	else
		framedSign(F, 0.25, 2.98, 0.22, fw - 2.2, 0.68, CHARCOAL, rgb(42, 38, 38), {
			{ text = shopName, color = rgb(242, 92, 62), sy = 0.76, thick = 0.03 },
		}, { border = 0.05, lamps = 2 })
	end
	addrPlate(F, if isNorth then h - 0.52 else -h + 0.52, 2.02, "133-20", 0.22)

	-- 2·3층 실측 창호 배열: 좌·우 넓은 3분할 창(가로 3줄 안전바) + 중앙·우끝 작은 세로창 2개!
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
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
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
	local lightStone: Dress.Look = { color = rgb(192, 192, 190), family = "granite_panel" }
	local cutLen = 3.2 -- 실측 45° 모깎기 코너 출입구(PAIRS 133-26 핵심 형태!)

	-- 45° 모깎기(Dress.cutMass: R 의 왼쪽(-hr) = 북서 도로 모서리, 옥상 파라펫까지 깔끔하게 모깎기 유지!)
	local corner1F = Dress.cutMass(R, "Ground1F", -hr, hr, 0, 3.65, b.W, cutLen, blackGranite)
	local cornerUp = Dress.cutMass(R, "UpperBody", -hr, hr, 3.65, TOP, b.W, cutLen, lightStone)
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

	-- 45° 모깎기 코너 정면: 'z:in window Plus' + 자주색 경사 차양 + 유리 출입문 + 2단 화강석 코너계단
	Dress.sign(corner1F, 0, 3.06, 0.24, corner1F.width - 0.2, 0.72, nil, {
		{ text = "z:in window Plus", color = WHITE, sy = 0.72, thick = 0.03 },
	}, { lit = true })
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
	detailWin(cornerUp, 0, 5.18, cornerUp.width - 0.25, 2.15, {
		frame = rgb(58, 72, 76),
		glass = rgb(88, 152, 158),
		cols = 2,
		w = 0.06,
		stain = false,
	})
	detailWin(cornerUp, 0, 8.45, cornerUp.width - 0.5, 1.75, {
		frame = rgb(68, 78, 84),
		glass = rgb(82, 142, 148),
		cols = 2,
		w = 0.06,
	})

	-- 북면(F, 모깎기 끝 h-cutLen 까지) + 서면(R, -hr+cutLen 부터) 1층 쇼룸 유리 + '이제 창문도 쇼핑하세요!' 대형 포스터
	glazing(F, -h + 0.5, h - cutLen - 0.25, 0.24, 2.48, 4, INK, rgb(42, 54, 62), true, 0.14)
	Dress.sign(F, h - cutLen - 2.35, 1.38, 0.22, 1.95, 1.72, WHITE, {
		{
			text = "이제\n창문도 쇼핑\n하세요!",
			color = rgb(36, 48, 86),
			sy = 0.62,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(F, h - cutLen - 2.35, 3.06, 0.24, 3.8, 0.68, nil, {
		{ text = "z:in", color = WHITE, sy = 0.80, thick = 0.03 },
	}, { lit = true })
	glazing(R, -hr + cutLen + 0.25, hr - 0.5, 0.24, 2.48, 2, INK, rgb(42, 54, 62), true, 0.14)
	Dress.sign(R, 1.2, 3.06, 0.24, 4.2, 0.66, nil, {
		{ text = "window Plus", color = WHITE, sy = 0.72, thick = 0.03 },
	}, { lit = true })
	-- 2·3층 민트청록 리본 커튼월(북·서 코너 랩) + 벽돌 앞마당
	detailWin(
		F,
		-cutLen / 2,
		5.18,
		b.W - cutLen - 0.5,
		2.15,
		{ frame = rgb(58, 72, 76), glass = rgb(88, 152, 158), cols = 4, stain = false }
	)
	detailWin(
		R,
		cutLen / 2,
		5.18,
		R.width - cutLen - 0.5,
		2.15,
		{ frame = rgb(58, 72, 76), glass = rgb(88, 152, 158), cols = 3, stain = false }
	)
	detailWin(
		F,
		-cutLen / 2,
		8.45,
		b.W - cutLen - 1.0,
		1.82,
		{ frame = rgb(68, 78, 84), glass = rgb(82, 142, 148), cols = 4, innerSash = true }
	)
	detailWin(
		R,
		cutLen / 2,
		8.45,
		R.width - cutLen - 1.0,
		1.82,
		{ frame = rgb(68, 78, 84), glass = rgb(82, 142, 148), cols = 3, innerSash = true }
	)
	forecourt(F, -h, h - cutLen, 0.56, { kind = "brick", topY = 0.12 })
	downspout(F, -h + 0.18, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, R)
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
	local wine: Dress.Look = { color = rgb(68, 30, 32), material = METAL }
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

	-- 1층 유리 하부 와인색 시트 + 금색 가로선(문 구간 제외) + '갈비탕' 창문 글씨
	for _, seg in { { -h + 0.65, door - 1.05 }, { door + 1.05, h - 0.65 } } do
		if seg[2] - seg[1] > 0.6 then
			local sm, sw = (seg[1] + seg[2]) / 2, seg[2] - seg[1]
			Dress.box(F, "WineSpandrel", sm, 0.42, 0.19, sw, 0.56, 0.03, wine)
			Dress.box(F, "GoldPinStripe", sm, 0.69, 0.21, sw, 0.03, 0.02, goldLine)
		end
	end
	Dress.sign(F, -5.85, 1.15, 0.22, 1.45, 0.36, nil, {
		{ text = "갈비탕", color = OFF_WHITE, sy = 0.72 },
	}, { lit = false })

	-- 남·서 코너 랩 와인색 1층 띠간판 + 상·하 석재 몰딩 띠 + 중앙 팔각 명판 '1975 팔각정' + 좌우 메뉴 목록(전화번호 제외!)
	for _, sf in { F, L } do
		Dress.box(sf, "WineCorniceTop", 0, 3.60, 0.22, sf.width + 0.16, 0.12, 0.20, stone)
		Dress.box(sf, "WineBand", 0, 3.06, 0.20, sf.width + 0.08, 0.98, 0.14, wine)
		Dress.box(sf, "WineCorniceBot", 0, 2.52, 0.22, sf.width + 0.16, 0.12, 0.20, stone)
	end
	framedSign(F, -0.55, 3.06, 0.28, 1.85, 1.12, rgb(172, 152, 118), rgb(236, 226, 206), {
		{ text = "1975", color = rgb(68, 30, 32), y = 0.22, sy = 0.24 },
		{ text = "팔각정", color = rgb(68, 30, 32), y = 0.62, sy = 0.48, thick = 0.03 },
	}, { border = 0.06 })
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

	-- 2층 대형 창 + 양끝 3단 세로 환기창(PAIRS 133-32 실측 핵심!) + 원형 장식 원반 힌트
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
	for _, du in { -4.4, -1.8, 4.2 } do
		local disc = Dress.box(F, "MoonArtDisc", du, 5.48, 0.13, 0.03, 1.12, 1.12, {
			color = if du < -2
				then rgb(196, 72, 58)
				elseif du < 0 then rgb(42, 46, 52)
				else rgb(216, 178, 62),
			material = SMOOTH,
		})
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = F.cf * CFrame.new(V(du, 5.48, 0.13) * SPM) * CFrame.Angles(0, math.pi / 2, 0)
	end

	-- 서쪽 코너면(L): 팔각 명판 + '팔각정 닭불고기' + 2층 창 + 입구 붉은 카펫
	glazing(L, -hl + 0.55, hl - 0.55, 0.14, 2.46, 3, rgb(58, 42, 40), rgb(44, 48, 52), true, 0.14)
	framedSign(L, 0, 3.06, 0.28, 1.75, 1.08, rgb(172, 152, 118), rgb(236, 226, 206), {
		{ text = "1975", color = rgb(68, 30, 32), y = 0.22, sy = 0.24 },
		{ text = "팔각정", color = rgb(68, 30, 32), y = 0.62, sy = 0.48, thick = 0.03 },
	}, { border = 0.06 })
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
	-- 2개의 분리형 네이비 리브 어닝 + 중앙 흰색 타원 크레스트
	ribbedAwning(F, -1.60, 2.60, 3.92, 0.78, 0.36, navyCol, { crest = true, wOff = 0.14 })
	ribbedAwning(F, 2.70, 2.60, 3.92, 0.78, 0.36, navyCol, { crest = true, wOff = 0.14 })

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
	ribbedAwning(R, 0.05, 2.60, 4.78, 0.72, 0.34, navyCol, { crest = true, wOff = 0.14 })
	ribbedAwning(R, 3.93, 2.60, 1.98, 0.68, 0.32, navyCol, { crest = true, wOff = 0.14 })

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
	-- 출입문 상단 헤더 보(v=2.56..3.45) + 코너 전용 네이비 리브 어닝(흰색 타원 크레스트)
	Dress.box(C, "CornerHeader", 0, 3.005, -0.04, 2.08, 0.89, 0.36, stone, true)
	ribbedAwning(C, 0, 2.60, 2.04, 0.72, 0.34, navyCol, { crest = true, wOff = 0.14 })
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
	-- 3면 연속 로열네이비 파시아(v=2.74..3.52, w=0..0.26 상부 본체 밀착, 45° 정밀 연귀!) + 상·하·좌우 외곽 흰색 테두리
	local fFas0, fFas1 = split + 0.06, fEnd + mFascia
	local rFas0, rFas1 = rStart - mFascia, hr - 0.04
	local fFasMid, fFasSpan = (fFas0 + fFas1) * 0.5, fFas1 - fFas0
	local rFasMid, rFasSpan = (rFas0 + rFas1) * 0.5, rFas1 - rFas0
	Dress.box(F, "NavyFasciaF", fFasMid, 3.13, 0.13, fFasSpan, 0.78, 0.26, navyLook)
	Dress.box(C, "NavyFasciaC", 0, 3.13, 0.13, C.width + mFascia * 2, 0.78, 0.26, navyLook)
	Dress.box(R, "NavyFasciaR", rFasMid, 3.13, 0.13, rFasSpan, 0.78, 0.26, navyLook)
	local trimLook: Dress.Look = { color = OFF_WHITE, material = METAL }
	local fTr1, rTr0 = fEnd + mTrim, rStart - mTrim
	local fTrMid, fTrSpan = (fFas0 + fTr1) * 0.5, fTr1 - fFas0
	local rTrMid, rTrSpan = (rTr0 + rFas1) * 0.5, rFas1 - rTr0
	for _, spec in { { name = "Bot", v = 2.745 }, { name = "Top", v = 3.515 } } do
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
	Dress.box(F, "FasciaTrimEndF", fFas0 + 0.014, 3.13, 0.255, 0.028, 0.78, 0.025, trimLook)
	Dress.box(R, "FasciaTrimEndR", rFas1 - 0.014, 3.13, 0.255, 0.028, 0.78, 0.025, trimLook)
	-- 야간 발광 흰색 채널 문자: F·R 'PARIS BAGUETTE' (판 높이 64%) + 45° 코너 C 'B' 엠블럼(70%)
	Dress.sign(
		F,
		(split + 0.25 + fEnd - 0.15) * 0.5,
		3.14,
		0.275,
		(fEnd - 0.15) - (split + 0.25),
		0.72,
		nil,
		{
			{ text = "PARIS BAGUETTE", color = WHITE, sy = 0.64, thick = 0.032 },
		},
		{ lit = true }
	)
	Dress.sign(C, 0, 3.14, 0.275, C.width - 0.30, 0.72, nil, {
		{ text = "B", color = WHITE, sy = 0.70, thick = 0.035 },
	}, { lit = true })
	Dress.sign(
		R,
		(rStart + 0.15 + hr - 0.25) * 0.5,
		3.14,
		0.275,
		(hr - 0.25) - (rStart + 0.15),
		0.72,
		nil,
		{
			{ text = "PARIS BAGUETTE", color = WHITE, sy = 0.64, thick = 0.032 },
		},
		{ lit = true }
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

	-- ── (F) 2·3층 음영 베이지-그레이 화강석 창호(F + 45° C + R + L, 정치현수막 배제, 자연 유리 톤) ──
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
	dressSideWalls(b, TOP, 3, CHARCOAL, L, R)
end

-- =============================================================================
-- 26. 강남1길 145-7: 단층 자연석 붙임 식당 '청송약수 삼계탕·닭백숙'(좌측 철대문 + 아치 청록 차양 + 화단)
-- 근거: PAIRS/Gangnam1East__강남1길_145-7.jpg (XlomMoKXrz:289°)
-- =============================================================================
Gangnam1East["강남1길 145-7"] = function(model: Model)
	local rubble: Dress.Look = { color = rgb(134, 130, 124), family = "slate_stone" }
	local rubbleDark: Dress.Look = { color = rgb(94, 90, 86), family = "slate_stone" }
	local roofDark: Dress.Look = { color = rgb(50, 48, 52), family = "roof_tile" }
	local b, hasShop, r0, r1, door = openGround(model, -1.6, 3.65, rubble)
	if not b then
		return
	end
	local F = b.front
	local h, TOP = b.W / 2, 4.45

	Dress.parapet(b, 3.65, TOP - 3.65, rubble, rgb(74, 72, 74))
	julietRail(F, 0, TOP + 0.04, b.W - 0.5, 0.42, rgb(78, 82, 86), 0.12, "RoofLattice", true)
	local roofFace: Dress.Face = {
		cf = F.cf * CFrame.new(0, 0, -0.55 * SPM),
		width = b.W - 0.6,
		parent = F.parent,
	}
	Dress.pitched(roofFace, b.W - 0.6, b.D - 1.4, TOP - 0.05, 1.45, 0.18, roofDark)
	-- 1층 자연석 낮은 허리벽(v=0..0.78) + 흰 창틀 식사창(문 구간은 바닥까지 개방)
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
		rgb(48, 68, 72)
	)
	dressShopDoor(F, door, 0.14)
	-- 진입 3단 넓은 화강석 계단(문 폭 바깥쪽 살짝 돌출, 통행 유지)
	for i = 1, 3 do
		local sh = 0.06 * (4 - i)
		Dress.box(
			F,
			"SamgyeStep",
			door,
			sh / 2,
			0.25 * i,
			2.35,
			sh,
			0.30,
			{ color = SILL_STONE, family = "granite_panel" },
			false
		)
	end

	-- 좌측 끝 자연석 담장 + 흑·금 장식 철대문 + 파란 145-7 번호판(PAIRS 145-7 좌측 실측!)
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

	-- 청록 아치형 리브 출입 캐노피 + 황금색 '청송약수 삼계탕·닭백숙' 간판 + 창문 하단 노란 띠 + 민트 메뉴판(전화번호 0건!)
	ribbedAwning(F, door, 2.78, 4.95, 0.82, 0.28, rgb(66, 148, 136), { wOff = 0.14 })
	Dress.box(
		F,
		"CanopyWhiteRim",
		door,
		2.48,
		0.96,
		5.02,
		0.06,
		0.06,
		{ color = OFF_WHITE, material = METAL }
	)
	framedSign(F, -0.35, 3.62, 0.22, 7.65, 1.02, rgb(124, 114, 52), rgb(236, 218, 62), {
		{
			text = "청송약수",
			color = rgb(36, 76, 156),
			x = 0.24,
			sx = 0.34,
			sy = 0.66,
			thick = 0.03,
		},
		{
			text = "삼계탕",
			color = rgb(192, 42, 40),
			x = 0.54,
			sx = 0.28,
			sy = 0.72,
			thick = 0.03,
		},
		{
			text = "닭백숙",
			color = rgb(32, 92, 64),
			x = 0.82,
			sx = 0.28,
			sy = 0.72,
			thick = 0.03,
		},
	}, { border = 0.05, lamps = 3 })
	-- 창문 하단 노란 시트 + 문 좌측 민트 메뉴판
	for _, su in { -5.35, 3.85 } do
		Dress.sign(F, su, 1.02, 0.22, 2.65, 0.34, rgb(236, 218, 68), {
			{ text = "청송약수 삼계탕 · 닭백숙", color = rgb(34, 72, 138), sy = 0.72 },
		}, { lit = false })
	end
	Dress.sign(F, door - 1.55, 1.58, 0.22, 0.86, 1.18, rgb(214, 232, 216), {
		{ text = "삼계탕\n한방삼계탕\n녹두삼계탕\n닭백숙", color = INK, sy = 0.76 },
	}, { lit = false })
	-- 앞 낮은 돌화단 관목(placeShrub) + 흰 화분
	for _, pu in { -4.4, -3.2, 2.4, 4.5 } do
		pottedPlant(
			F,
			pu,
			0,
			0.56,
			0.42,
			0.34,
			V(0.75, 0.58, 0.62),
			rgb(118, 114, 108),
			rgb(64, 108, 48),
			"boxwood"
		)
	end
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 1, CHARCOAL, nil)
end

-- =============================================================================
-- 27. 강남1길 145-10: 4층 필로티 상가 '정민빌딩'(좌 흰 계단탑·암갈 석재포털 + 우 CleanUp24/골프존/버디버디)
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
	local whiteTower: Dress.Look = { color = rgb(214, 212, 208), family = "granite_panel" }
	local stonePortal: Dress.Look = { color = rgb(78, 72, 68), family = "slate_stone" }
	local split = -h + 2.75

	Dress.mass(F, "StairTower", -h, split, 0, TOP, 0, fd, whiteTower)
	Dress.mass(F, "LobbyCore", split, h, 0, 3.55, 3.8, fd, darkMetal)
	Dress.box(F, "PilotiPierR", h - 0.36, 1.78, -0.36, 0.72, 3.55, 0.72, darkMetal, true)
	Dress.mass(F, "UpperBody", split, h, 3.55, TOP, 0, fd, darkMetal)
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(62, 64, 68))
	roofGear(b, TOP, darkMetal, (-h + split) / 2)

	-- 좌측 흰 계단탑: 암갈색 자연석 포털 프레임 + '정민빌딩' 명판 + 매입 유리문 + 녹색 '골프존파크' 기둥 배너 + 주차안내(ADT 제외)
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
	Dress.sign(F, twU, 2.74, 0.44, 1.85, 0.36, nil, {
		{ text = "정민빌딩", color = rgb(238, 224, 186), sy = 0.72, thick = 0.02 },
	}, { lit = false })
	for _, s in { -0.98, 0.98 } do
		Dress.sign(F, twU + s, 1.32, 0.24, 0.32, 1.82, rgb(56, 146, 52), {
			{ text = "골\n프\n존\n파\n크", color = WHITE, sy = 0.86 },
		}, { lit = false })
	end
	Dress.sign(F, split - 0.22, 1.15, 0.22, 0.56, 0.42, WHITE, {
		{ text = "P 전용주차장 →", color = rgb(44, 128, 52), sy = 0.62 },
	}, { lit = false })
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

	-- 우측 3단 실측 간판(전화번호 0건!): CleanUp24 셀프빨래방 / 4칸 연두 골프존 투비전 플러스 / 버디버디 GOLFZON PARK
	local pm, pw = (split + h) / 2, h - split - 0.28
	Dress.sign(F, pm, 4.35, 0.24, pw, 1.35, rgb(28, 30, 34), {
		{
			text = "CleanUp24",
			color = rgb(58, 142, 212),
			x = 0.26,
			sx = 0.42,
			sy = 0.54,
			thick = 0.025,
		},
		{ text = "셀프빨래방", color = WHITE, x = 0.72, sx = 0.48, sy = 0.66, thick = 0.03 },
	}, { lit = true })
	-- 4분할 연두 골프존 간판 + 각 칸 아래 암회색 환기창
	local gLabels = { "버디버디", "골프존", "투비전", "플러스" }
	local segW = (pw - 0.36) / 4
	for i, gl in gLabels do
		local gu = split + 0.20 + segW * (i - 0.5) + (i - 1) * 0.08
		Dress.sign(F, gu, 6.95, 0.24, segW - 0.04, 1.32, rgb(76, 174, 52), {
			{ text = gl, color = WHITE, sy = 0.62, thick = 0.025 },
		}, { lit = true })
		Dress.box(
			F,
			"GolfTransom",
			gu,
			6.02,
			0.22,
			segW - 0.08,
			0.34,
			0.08,
			{ color = rgb(32, 42, 36), material = SMOOTH }
		)
	end
	Dress.sign(F, pm, 9.75, 0.24, pw, 1.95, rgb(34, 36, 40), {
		{
			text = "버디버디",
			color = rgb(232, 68, 54),
			x = 0.28,
			sx = 0.44,
			sy = 0.64,
			thick = 0.03,
		},
		{ text = "GOLFZON PARK", color = WHITE, x = 0.72, sx = 0.48, sy = 0.52, thick = 0.025 },
	}, { lit = true })

	forecourt(F, -h, h, 1.95, { kind = "brick", topY = 0.10 })
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
end

-- =============================================================================
-- 28. 강남1길 145-11: 어두운 단층 식당 '못생긴 돼지'(입체 프레임 간판 + 장미빛 리브 어닝 + 3단 계단 + 자갈마당)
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
	-- 장미빛 리브 어닝 + 두꺼운 암갈색 프레임 '못생긴 돼지' 간판 + 계단 + 화분 + 자갈 앞마당
	ribbedAwning(F, 0, 2.66, 7.65, 0.80, 0.40, rgb(186, 86, 102), { wOff = 0.14 })
	framedSign(F, 0, 3.30, 0.24, 6.25, 0.78, rgb(42, 38, 38), rgb(244, 240, 236), {
		{ text = "못생긴 돼지", color = INK, sy = 0.74, thick = 0.03 },
	}, { border = 0.07, lamps = 2 })
	forecourt(F, -h, h, 1.65, { kind = "concrete", topY = 0.10 })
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
-- 29. 강남1길 145-12: 4층 필로티 쌍둥이 상가 '집수리연구소 / HIGH GO BANG BANG / 하이방방고'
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
	local whiteTower: Dress.Look = { color = rgb(214, 212, 208), family = "granite_panel" }
	local stonePortal: Dress.Look = { color = rgb(78, 72, 68), family = "slate_stone" }
	local split = h - 2.75

	Dress.mass(F, "StairTower", split, h, 0, TOP, 0, fd, whiteTower)
	Dress.mass(F, "LobbyCore", -h, split, 0, 3.55, 3.8, fd, darkMetal)
	Dress.box(F, "PilotiPierL", -h + 0.36, 1.78, -0.36, 0.72, 3.55, 0.72, darkMetal, true)
	Dress.mass(F, "UpperBody", -h, split, 3.55, TOP, 0, fd, darkMetal)
	Dress.parapet(b, TOP, 0.45, darkMetal, rgb(62, 64, 68))
	roofGear(b, TOP, darkMetal, (split + h) / 2)

	-- 우측 흰 계단탑: 암갈색 자연석 포털 + 매입 유리문 + 노란 '2F' 기둥 배너 + 주차금지 표지 + 2~4층 호퍼창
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
	Dress.sign(F, twU + 0.96, 1.32, 0.24, 0.34, 1.78, rgb(236, 204, 48), {
		{ text = "2F\n방\n방\n고", color = INK, sy = 0.84 },
	}, { lit = false })
	Dress.sign(F, split + 0.24, 1.15, 0.22, 0.58, 0.40, WHITE, {
		{ text = "외부차량\n주차금지", color = rgb(186, 36, 38), sy = 0.74 },
	}, { lit = false })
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

	-- 좌측 3단 간판(전화번호 0건!): 집수리연구소 / 3칸 HIGH GO BANG BANG + GO / 하이방방고
	local pm, pw = (-h + split) / 2, split - -h - 0.28
	framedSign(F, pm, 4.35, 0.22, pw, 1.28, OFF_WHITE, rgb(28, 36, 56), {
		{ text = "집수리연구소", color = WHITE, y = 0.38, sy = 0.56, thick = 0.03 },
		{
			text = "실내건축인테리어 · 리모델링 · 타일 · 창호 · 설비",
			color = rgb(216, 222, 232),
			y = 0.80,
			sy = 0.22,
		},
	}, { border = 0.05 })
	-- 중층 3분할 창(HIGH GO BANG BANG / 실내멀티 트램펄린 + 하단 노란 GO 띠)
	local midTexts = { "HIGH GO", "BANG BANG", "실내멀티\n트램펄린" }
	local segW = (pw - 0.24) / 3
	for i, mt in midTexts do
		local mu = -h + 0.16 + segW * (i - 0.5) + (i - 1) * 0.08
		Dress.sign(F, mu, 7.10, 0.24, segW - 0.04, 1.24, WHITE, {
			{ text = mt, color = rgb(44, 62, 118), sy = 0.62, thick = 0.025 },
		}, { lit = true })
		Dress.sign(F, mu, 6.22, 0.24, segW - 0.04, 0.42, rgb(34, 36, 40), {
			{ text = "GO", color = rgb(246, 212, 54), sy = 0.78, thick = 0.02 },
		}, { lit = false })
	end
	Dress.sign(F, pm, 9.75, 0.24, pw, 1.95, rgb(124, 38, 82), {
		{ text = "실내멀티 트램펄린", color = WHITE, y = 0.22, sy = 0.26 },
		{ text = "하이방방고", color = rgb(248, 214, 72), y = 0.66, sy = 0.56, thick = 0.03 },
	}, { lit = true })

	forecourt(F, -h, h, 1.95, { kind = "brick", topY = 0.10 })
	downspout(F, -h + 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, nil)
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
		{ text = "MOTEL", color = rgb(246, 208, 72), x = 0.74, sx = 0.44, sy = 0.54, thick = 0.02 },
	}, { lit = true })
	addrPlate(F, entryU - 0.96, 1.65, "145-15", 0.28)
	for _, u in { -11.4, -8.8, -6.4, -4.4 } do
		Dress.box(
			F,
			"SlotFrame",
			u,
			1.24,
			0.12,
			0.96,
			1.68,
			0.06,
			{ color = CHARCOAL, material = METAL }
		)
		Dress.box(
			F,
			"FrostedSlot",
			u,
			1.24,
			0.15,
			0.84,
			1.56,
			0.04,
			{ color = rgb(228, 232, 236), material = SMOOTH }
		)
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
	forecourt(F, -h, h, 1.25, { kind = "brick", topY = 0.10 })
	downspout(F, split + 0.12, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, WHITE, nil)
end

-- =============================================================================
-- 31. 강남1길 145-19: 2층 흰 스타코 박공 카페·게스트하우스 'C&T guest house / AMUSE / C&T 공유오피스'
-- 근거: PAIRS/Gangnam1East__강남1길_145-19.jpg (5cPwYm1_Y59AXfFbt9FHZA:287°)
-- =============================================================================
Gangnam1East["강남1길 145-19"] = function(model: Model)
	local whiteStucco: Dress.Look = { color = rgb(234, 232, 228), family = "dryvit" }
	local roofDark: Dress.Look = { color = rgb(40, 42, 48), family = "roof_metal" }
	local b, hasShop, r0, r1, door = openGround(model, -1.2, 3.45, whiteStucco)
	if not b then
		return
	end
	local F = b.front
	local h, EAVE, RISE = b.W / 2, 6.55, 2.05

	Dress.mass(F, "Upper2F", -h, h, 3.45, EAVE, 0, b.D, whiteStucco)
	Dress.gable(F, "FrontGable", EAVE, b.W, RISE, 0.18, whiteStucco)
	Dress.gable(b.back, "BackGable", EAVE, b.W, RISE, 0.18, whiteStucco)
	Dress.pitched(F, b.W, b.D, EAVE, RISE, 0.30, roofDark)
	Dress.box(F, "RoofRidge", 0, EAVE + RISE + 0.14, -b.D / 2, 0.24, 0.14, b.D + 0.62, roofDark)

	-- 1층 흰 스타코 기둥 + 낮은 허리벽(v=0..0.46)으로 구획된 4베이 유리창 + 상부 트랜섬 열(PAIRS 145-19 핵심!)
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
	-- 4베이 분할 흰 스타코 기둥(실제 폭 W=10.9m 기준 유리창 [-4.80..+3.10] 내부 정렬) + 상단 트랜섬 가로바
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

	-- 박공 'C&T guest house' + 2층 흰 이중새시 창 + 중앙 작은 사각창
	Dress.sign(F, 0, EAVE + 0.74, 0.24, 3.8, 1.02, nil, {
		{ text = "C&amp;T", color = INK, y = 0.36, sy = 0.56, thick = 0.03 },
		{ text = "guest house", color = rgb(52, 54, 60), y = 0.80, sy = 0.28 },
	}, { lit = true })
	detailWin(
		F,
		-3.15,
		5.22,
		1.85,
		1.24,
		{ frame = WHITE, glass = rgb(84, 122, 132), cols = 2, innerSash = true }
	)
	detailWin(
		F,
		3.15,
		5.22,
		1.85,
		1.24,
		{ frame = WHITE, glass = rgb(84, 122, 132), cols = 2, innerSash = true }
	)
	detailWin(
		F,
		0,
		5.42,
		0.58,
		0.58,
		{ frame = WHITE, glass = rgb(68, 88, 96), cols = 1, stain = false }
	)

	-- 1층 실측 사인 전부(전화번호/가격 제외!, 유리창 [-4.80..+3.10] 내부로 정렬해 우측 C&T 공유오피스 [+3.43..+5.18]와 완전 비충돌)
	Dress.sign(F, -h + 1.35, 2.86, 0.22, 1.40, 0.34, nil, {
		{ text = "AMUSE", color = INK, sy = 0.74 },
	}, { lit = false })
	Dress.sign(F, -h + 1.35, 1.42, 0.22, 0.90, 0.42, nil, {
		{ text = "café", color = OFF_WHITE, sy = 0.76 },
	}, { lit = false })
	Dress.sign(F, door + 1.95, 2.84, 0.22, 0.74, 0.24, CHARCOAL, {
		{ text = "공동출입구", color = WHITE, sy = 0.68 },
	}, { lit = false })
	Dress.sign(F, 0.55, 1.32, 0.22, 0.82, 1.36, rgb(236, 234, 228), {
		{ text = "이 집\n커피\n맛있다!", color = INK, sy = 0.78, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 1.48, 1.32, 0.22, 0.82, 1.36, rgb(236, 234, 228), {
		{ text = "셀프\n커피", color = rgb(44, 62, 108), sy = 0.74, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, 2.45, 1.32, 0.22, 0.82, 1.16, nil, {
		{ text = "COFFEE\nCOFFEE\nCOFFEE", color = OFF_WHITE, sy = 0.78 },
	}, { lit = false })
	framedSign(F, h - 1.15, 1.88, 0.20, 1.75, 0.96, rgb(186, 188, 192), WHITE, {
		{
			text = "C&amp;T 공유오피스",
			color = rgb(44, 68, 108),
			y = 0.26,
			sy = 0.30,
			thick = 0.02,
		},
		{
			text = "중소형 · 비상주 · 1인 사무실",
			color = rgb(68, 72, 78),
			y = 0.70,
			sy = 0.28,
		},
	}, { border = 0.04, lit = false })
	addrPlate(F, h - 1.15, 1.15, "145-19", 0.22)
	downspout(F, h - 0.16, 0.08, EAVE, 0.06, CHARCOAL)
	acUnit(b.right, -1.8, 3.85, 0.04, 1.2, 1)
	dressSideWalls(b, EAVE, 2, WHITE, nil)
end

-- =============================================================================
-- 32. 강남1길 145-23: 3층 적갈 화강석 코너 상가 '정상빌딩'(신사 부대찌개 품격 삼겹살 + 코인 노래연습장 2F + Pilates Studio ON)
-- 근거: PAIRS/Gangnam1East__강남1길_145-23.jpg (cTVkob_6eUsnAcTzLqguUw:173°)
-- =============================================================================
Gangnam1East["강남1길 145-23"] = function(model: Model)
	local brownStone: Dress.Look = { color = rgb(134, 104, 94), family = "granite_panel" }
	local darkBronze: Dress.Look = { color = rgb(44, 38, 36), material = METAL }
	local b, hasShop, r0, r1, door = openGround(model, -0.8, 3.45, brownStone)
	if not b then
		return
	end
	local F, L = b.front, b.left -- F=N(010), L=E(100 코너면)
	local h, hl, TOP = b.W / 2, L.width / 2, 10.4
	local towerU1 = -h + 4.35

	Dress.mass(F, "UpperBody", -h, h, 3.45, TOP, 0, b.D, brownStone)
	Dress.parapet(b, TOP, 0.50, brownStone, rgb(86, 72, 68))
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

	-- 좌측(-u) 정상빌딩 계단탑: 매입 유리 로비 + 암갈색 '정상빌딩' + 145-23 번호판 + 청유리 커튼월 + 백색 'Pilates Studio ON'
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
	framedSign(F, twU, 3.06, 0.22, 2.35, 0.52, rgb(76, 62, 56), rgb(44, 38, 36), {
		{ text = "정상빌딩", color = rgb(236, 228, 214), sy = 0.70, thick = 0.02 },
	}, { border = 0.04 })
	detailWin(F, twU, 6.95, 3.15, 6.35, {
		frame = INK,
		glass = rgb(52, 106, 146),
		cols = 2,
		rows = 4,
		stain = false,
	})
	Dress.sign(F, twU, 5.75, 0.28, 2.85, 1.38, WHITE, {
		{ text = "on", color = rgb(44, 62, 94), y = 0.28, sy = 0.34, thick = 0.02 },
		{ text = "Pilates Studio ON", color = rgb(44, 62, 94), y = 0.68, sy = 0.28, thick = 0.02 },
	}, { lit = true })

	-- 중·우측 1층 '신사 부대찌개 품격 삼겹살'(실측 표기 교정!, 전화번호 0건) + 하단 반투명 시트 + 노란 '임대' 포스터
	local sm, sw = (towerU1 + 0.25 + h - 0.45) / 2, (h - 0.45) - (towerU1 + 0.25)
	framedSign(F, sm, 3.04, 0.24, sw, 0.88, darkBronze.color, rgb(26, 28, 32), {
		{ text = "안동정하점", color = OFF_WHITE, x = 0.09, sx = 0.14, sy = 0.28 },
		{ text = "신사", color = WHITE, x = 0.26, sx = 0.18, sy = 0.72, thick = 0.03 },
		{
			text = "부대찌개",
			color = rgb(228, 66, 56),
			x = 0.44,
			sx = 0.18,
			sy = 0.56,
			thick = 0.025,
		},
		{ text = "품격", color = WHITE, x = 0.63, sx = 0.18, sy = 0.72, thick = 0.03 },
		{
			text = "삼겹살",
			color = rgb(228, 66, 56),
			x = 0.82,
			sx = 0.20,
			sy = 0.56,
			thick = 0.025,
		},
	}, { border = 0.05, lamps = 3 })
	Dress.sign(F, door + 2.45, 1.85, 0.22, 1.45, 0.68, rgb(236, 206, 48), {
		{ text = "임  대", color = rgb(186, 36, 38), sy = 0.74, thick = 0.025 },
	}, { lit = false })

	-- 2층 5개 세로 석재 기둥 분리 청색 창(PAIRS 145-23 핵심: 단일 띠창이 아니라 5개 세로 창!) + 중앙 'ENJOY BOOK / ENJOY LIFE'
	local winCount = 5
	local pitch = (sw - 0.4) / winCount
	for i = 1, winCount do
		local wu = towerU1 + 0.45 + pitch * (i - 0.5)
		detailWin(F, wu, 5.45, pitch - 0.68, 2.25, {
			frame = CHARCOAL,
			glass = rgb(52, 108, 152),
			cols = 1,
			rows = 2,
		})
	end
	Dress.sign(F, sm, 5.75, 0.24, 1.65, 0.72, nil, {
		{ text = "ENJOY BOOK\nENJOY LIFE", color = WHITE, sy = 0.72 },
	}, { lit = false })
	-- 2층 상단 적갈 화강석 파사드 직접 부착 대형 채널문자 '코인 노래연습장 2F'
	Dress.sign(F, sm, 7.22, 0.24, sw - 0.6, 0.96, nil, {
		{
			text = "코인",
			color = rgb(226, 62, 52),
			x = 0.24,
			sx = 0.24,
			sy = 0.80,
			thick = 0.04,
			stroke = INK,
		},
		{
			text = "노래연습장",
			color = WHITE,
			x = 0.60,
			sx = 0.48,
			sy = 0.76,
			thick = 0.04,
			stroke = INK,
		},
		{
			text = "2F",
			color = rgb(246, 206, 62),
			x = 0.90,
			sx = 0.14,
			sy = 0.66,
			thick = 0.03,
			stroke = INK,
		},
	}, { lit = true })
	-- 3층 5개 세로 창
	for i = 1, winCount do
		local wu = towerU1 + 0.45 + pitch * (i - 0.5)
		detailWin(
			F,
			wu,
			8.95,
			pitch - 0.68,
			1.65,
			{ frame = CHARCOAL, glass = rgb(56, 98, 134), cols = 1 }
		)
	end
	-- 우측 끝 돌출 세로 간판('신사 품격' + 원형 빨간 '코인')
	Dress.blade(F, h - 0.12, 5.35, 0.72, 2.65, rgb(28, 30, 34), {
		{ text = "신사\n품격", color = WHITE, sy = 0.76, thick = 0.02 },
	})
	Dress.blade(F, h - 0.12, 3.25, 0.56, 0.56, rgb(186, 38, 42), {
		{ text = "코인", color = WHITE, sy = 0.68 },
	})

	-- 동쪽 코너면(L): 동일한 적갈 화강석 5베이 세로 창 + 2층 Pilates Studio ON + 벽돌 앞마당
	glazing(L, -hl + 0.8, hl - 0.8, 0.14, 2.46, 5, CHARCOAL, rgb(44, 62, 78), true, 0.14)
	for _, v in { 5.45, 8.95 } do
		detailWin(
			L,
			0,
			v,
			L.width - 1.8,
			1.85,
			{ frame = CHARCOAL, glass = rgb(52, 98, 136), cols = 5, innerSash = true }
		)
	end
	Dress.sign(L, hl - 3.6, 5.65, 0.24, 5.2, 0.95, WHITE, {
		{ text = "Pilates Studio ON", color = rgb(44, 62, 94), sy = 0.54, thick = 0.02 },
	}, { lit = true })
	downspout(F, h - 0.16, 0.08, TOP, 0.08, CHARCOAL)
	dressSideWalls(b, TOP, 3, CHARCOAL, L)
end

return Gangnam1East
