--!strict
-- 강남9길 4동 (23·25·27 별궁 등갈비·36-19번지, BACKLOG H6 inner-42 / EXPERT_FACADE.md 정밀 리빌드).
-- 근거: 네이버 거리뷰 2026-04 고해상도 Level-L 크롭 + 다각도 파노라마
--   * 강남9길 23·25: hsRT1-igGjN3PTaDStMBlA(101°), XvhaIU2y6M7obG0_PRMtVQ(95°),
--     8SLLzf-MQa3i5XXPUVsxgA(270°), fBzW4nZ_PJCgO00mg3EcPA(277°), OiLsUHfJzNGKPgad-cfnhg(255°)
--   * 강남9길 27(별궁 등갈비): YKvborM6Ey5WEuSugJ-Shw(80°), 2vkp8v3penCUTN3CjBnTNw(98°),
--     NmWmnAfreM9G8d7lYeuU0A(300°), Hd70A3Mk3nJYwhUcIINsQA(260°)
--   * 강남9길 36-19: btvk7JMA / AQ9gGKavMEq7y1RP4AUzcQ(150°·227°), Krglgu9TXevunN0xGsHfdg(115°·133°),
--     W9uRUkd-gnCtc9i1ycmfUg(70°·127°), ubyYieUgfsCxmtevslsO_w(105°·128°)
-- 전화번호·얼굴·차량번호·상표 로고·구형 관목·미확인 상호 창작 0건(HANDOVER §3, EXPERT_FACADE.md).
-- 반복 철제 살·사이딩 줄눈·온실 파이프 아치는 Dress.weld 로 용접하고 식생은 MeshTemplates.placeShrub 만 쓴다.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new

local WHITE = rgb(246, 246, 244)
local OFF_WHITE = rgb(236, 234, 226)
local INK = rgb(28, 30, 34)
local CHARCOAL = rgb(48, 52, 58)
local STEEL = rgb(124, 130, 138)
local GALV = rgb(164, 170, 176)
local STAINLESS = rgb(196, 202, 208)
local GLASS_DARK = rgb(44, 58, 68)
local GLASS_BLUE = rgb(62, 102, 134)
local GLASS_WARM = rgb(78, 74, 66)
local SILL_GRANITE = rgb(168, 164, 158)
local RAIN_STAIN = rgb(126, 122, 114)
local YELLOW_GAS = rgb(224, 178, 38)
local PLATE_BLUE = rgb(26, 66, 128)
local WARM_BULB = rgb(255, 238, 198)
local CRIMSON = rgb(176, 34, 32)
local SIGN_NAVY = rgb(22, 46, 88)
local SIGN_YELLOW = rgb(242, 204, 44)
local SIGN_GOLD = rgb(216, 172, 68)

local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local WOOD = Enum.Material.WoodPlanks
local SMOOTH = Enum.Material.SmoothPlastic
local FABRIC = Enum.Material.Fabric

local Gangnam9 = {}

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

local function openSolid(model: Model): Dress.Building?
	local body = model:FindFirstChild("Body")
	local hasMark = model:FindFirstChild("Storefront_1") ~= nil
		or model:FindFirstChild("ShellFrontHeader") ~= nil
	if not hasMark and body and body:IsA("BasePart") then
		local tmp = Instance.new("Part")
		tmp.Name = "Storefront_1"
		tmp.Anchored = true
		tmp.Size = V(1, 1, 1)
		tmp.CFrame = body.CFrame * CFrame.new(0, 0, body.Size.Z * 0.5)
		tmp.Parent = model
	end
	local b = Dress.open(model, { everything = true, noRoofGear = true })
	if b then
		stripExtra(model)
	end
	return b
end

-- 면 좌표(u, v, w) -> 월드 좌표(m) & yaw(rad)
local function worldPosM(f: Dress.Face, u: number, v: number, w: number): (Vector3, number)
	local cf = f.cf * CFrame.new(V(u, v, w) * SPM)
	local look = cf.LookVector
	return cf.Position / SPM, math.atan2(-look.X, -look.Z)
end

-- 한국 도로명 파란 건물번호판 (강남9길 + 번호)
local function addressPlate(f: Dress.Face, u: number, v: number, numText: string, w: number?)
	local pw = if #numText >= 4 then 0.44 else 0.38
	Dress.box(
		f,
		"PlateBorder",
		u,
		v,
		(w or 0.06) - 0.015,
		pw + 0.04,
		0.32,
		0.025,
		{ color = WHITE, material = METAL }
	)
	Dress.sign(f, u, v, w or 0.06, pw, 0.28, PLATE_BLUE, {
		{ text = "강남9길", color = OFF_WHITE, y = 0.24, sy = 0.28 },
		{ text = numText, color = WHITE, y = 0.67, sy = 0.56 },
	}, { lit = false })
end

-- 우편함 + 호수 표지
local function mailbox(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	boxColor: Color3,
	numText: string
)
	Dress.box(
		f,
		"MailboxBody",
		u,
		v,
		w + 0.08,
		0.30,
		0.36,
		0.16,
		{ color = boxColor, material = METAL }
	)
	Dress.box(
		f,
		"MailboxFlap",
		u,
		v + 0.14,
		w + 0.165,
		0.28,
		0.07,
		0.03,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.sign(f, u, v - 0.03, w + 0.165, 0.22, 0.12, nil, {
		{ text = numText, color = WHITE, sy = 0.8 },
	}, { lit = false })
end

-- 정밀 창호: Dress.window(틀+유리+살+화강석 창대) + 상부 빗물 린텔 + 창대 아래 빗물 얼룩
local function detailedWindow(
	f: Dress.Face,
	u: number,
	v: number,
	width: number,
	height: number,
	opts: {
		frame: Color3,
		tint: Color3?,
		cols: number?,
		rows: number?,
		w: number?,
		sill: Color3?,
		stain: boolean?,
	}
)
	local w = opts.w or 0
	local sillCol = opts.sill or SILL_GRANITE
	Dress.window(f, u, v, width, height, {
		cols = opts.cols or (if width >= 2.6 then 3 elseif width >= 1.7 then 2 else 1),
		rows = opts.rows or 1,
		frame = opts.frame,
		glass = opts.tint or GLASS_DARK,
		w = w,
		sill = sillCol,
	})
	-- 상부 물끊기 린텔
	Dress.box(
		f,
		"WindowLintel",
		u,
		v + height / 2 + 0.09,
		w + 0.06,
		width + 0.24,
		0.06,
		0.12,
		{ color = opts.frame, material = METAL }
	)
	-- 창대 양끝 아래 미세 빗물 얼룩(EXPERT_FACADE.md 실측 웨더링)
	if opts.stain ~= false then
		for _, s in { -1, 1 } do
			local st = Dress.box(
				f,
				"UnderSillStain",
				u + s * (width * 0.42),
				v - height / 2 - 0.34,
				w + 0.012,
				0.18,
				0.36,
				0.012,
				{ color = RAIN_STAIN, material = CONCRETE }
			)
			st.Transparency = 0.62
			st.CastShadow = false
		end
	end
end

-- 정밀 출입문: 문틀 + 문짝 + 유리/상부 트랜섬 + 손잡이 + 푸시플레이트 + 발판 매트 + 계단 + 벽등
local function detailedDoor(
	f: Dress.Face,
	u: number,
	vBase: number,
	width: number,
	height: number,
	opts: {
		frame: Color3,
		leaf: Color3,
		leafMat: Enum.Material?,
		glazed: boolean?,
		transom: boolean?,
		steps: number?,
		stepW: number?,
		stepDepth: number?,
		w: number?,
		lampSide: number?,
		intercom: boolean?,
		mat: boolean?,
		solidStep: boolean?,
	}
)
	local w = opts.w or 0
	local frLook: Dress.Look = { color = opts.frame, material = METAL }
	local leafLook: Dress.Look = { color = opts.leaf, material = opts.leafMat or METAL }

	-- 좌우 문설주 + 상부 인방 + 문턱 킥플레이트
	Dress.box(
		f,
		"DoorJambL",
		u - width / 2 - 0.05,
		vBase + height / 2,
		w + 0.05,
		0.10,
		height + 0.08,
		0.12,
		frLook
	)
	Dress.box(
		f,
		"DoorJambR",
		u + width / 2 + 0.05,
		vBase + height / 2,
		w + 0.05,
		0.10,
		height + 0.08,
		0.12,
		frLook
	)
	Dress.box(f, "DoorHeader", u, vBase + height + 0.05, w + 0.05, width + 0.20, 0.10, 0.12, frLook)
	Dress.box(
		f,
		"DoorKickplate",
		u,
		vBase + 0.12,
		w + 0.07,
		width - 0.06,
		0.22,
		0.03,
		{ color = STAINLESS, material = METAL }
	)

	-- 문짝(유리 상가문 또는 주택 철제·목재문)
	if opts.glazed then
		Dress.box(
			f,
			"DoorGlassLeaf",
			u,
			vBase + height / 2,
			w + 0.045,
			width - 0.08,
			height - 0.08,
			0.04,
			{
				color = GLASS_WARM,
				material = SMOOTH,
				reflect = 0.22,
			}
		)
		-- 중앙 가로 바 + 세로 프레임
		Dress.box(
			f,
			"DoorMidBar",
			u,
			vBase + height * 0.45,
			w + 0.07,
			width - 0.04,
			0.08,
			0.05,
			frLook
		)
		Dress.box(f, "DoorHandle", u + width * 0.34, vBase + 1.06, w + 0.12, 0.045, 0.56, 0.06, {
			color = STAINLESS,
			material = METAL,
		})
		Dress.box(f, "PushPlate", u + width * 0.34, vBase + 1.06, w + 0.085, 0.14, 0.34, 0.02, {
			color = STAINLESS,
			material = METAL,
		})
	else
		Dress.box(
			f,
			"EntryDoorLeaf",
			u,
			vBase + height / 2,
			w + 0.045,
			width - 0.04,
			height - 0.04,
			0.06,
			leafLook
		)
		-- 입체 몰딩 패널(상/하)
		Dress.box(
			f,
			"DoorPanelTop",
			u,
			vBase + height * 0.68,
			w + 0.08,
			width * 0.68,
			height * 0.34,
			0.02,
			{
				color = opts.leaf:Lerp(WHITE, 0.12),
				material = opts.leafMat or METAL,
			}
		)
		Dress.box(
			f,
			"DoorPanelBot",
			u,
			vBase + height * 0.26,
			w + 0.08,
			width * 0.68,
			height * 0.24,
			0.02,
			{
				color = opts.leaf:Lerp(INK, 0.10),
				material = opts.leafMat or METAL,
			}
		)
		-- 레버 손잡이 + 푸시플레이트
		Dress.box(f, "PushPlate", u + width * 0.34, vBase + 1.04, w + 0.085, 0.12, 0.28, 0.02, {
			color = STAINLESS,
			material = METAL,
		})
		Dress.box(f, "DoorHandle", u + width * 0.30, vBase + 1.04, w + 0.12, 0.16, 0.04, 0.05, {
			color = STAINLESS,
			material = METAL,
		})
	end

	-- 상부 채광 트랜섬
	if opts.transom ~= false then
		Dress.box(
			f,
			"DoorTransomFrame",
			u,
			vBase + height + 0.24,
			w + 0.045,
			width + 0.16,
			0.30,
			0.08,
			frLook
		)
		Dress.box(
			f,
			"DoorTransomGlass",
			u,
			vBase + height + 0.24,
			w + 0.075,
			width - 0.04,
			0.22,
			0.03,
			{
				color = GLASS_BLUE,
				material = SMOOTH,
				reflect = 0.20,
			}
		)
	end

	-- 현관 발판 매트(어두운 고무 매트)
	local steps = opts.steps or 1
	local stepD = opts.stepDepth or 0.56
	local stepW = opts.stepW or (width + 0.44)
	if steps > 0 then
		for i = 1, steps do
			local frac = (steps - i + 1) / steps
			local sh = math.max(0.14, vBase * frac)
			if vBase < 0.05 then
				sh = 0.15 * (steps - i + 1) / steps
			end
			local sd = stepD * (i / steps)
			local sw = stepW + (i - 1) * 0.12
			Dress.box(
				f,
				"EntryStep",
				u,
				sh / 2,
				w + sd / 2,
				sw,
				sh,
				sd,
				{ color = rgb(162, 158, 152), family = "granite_panel" },
				opts.solidStep ~= false
			)
		end
	end
	if opts.mat ~= false then
		local matY = if vBase > 0.05 then vBase + 0.015 else 0.165
		Dress.box(
			f,
			"EntryMat",
			u,
			matY,
			w + math.min(0.42, stepD * 0.55),
			width * 0.86,
			0.025,
			0.46,
			{
				color = rgb(44, 46, 50),
				material = FABRIC,
			}
		)
	end

	-- 초인종/인터폰
	if opts.intercom then
		Dress.box(
			f,
			"Intercom",
			u + width / 2 + 0.22,
			vBase + 1.32,
			w + 0.04,
			0.12,
			0.20,
			0.05,
			{ color = CHARCOAL, material = METAL }
		)
	end

	-- 벽부 현관등(야간 점등)
	if opts.lampSide then
		local lu = u + opts.lampSide * (width / 2 + 0.26)
		local lv = vBase + height - 0.15
		Dress.box(
			f,
			"WallLampBase",
			lu,
			lv,
			w + 0.06,
			0.14,
			0.26,
			0.10,
			{ color = CHARCOAL, material = METAL }
		)
		local bulb = Dress.box(f, "WallLampBulb", lu, lv - 0.02, w + 0.12, 0.10, 0.16, 0.08, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
		Geometry.nightLight(bulb, Enum.NormalId.Bottom, 130, 7, 1.4, WARM_BULB)
	end
end

-- 실외기 + L자 철제 브래킷 2개 + 팬 그릴 + 보온 호스 & PVC 배관 커버(EXPERT_FACADE.md)
local function acUnit(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	pipeLen: number?,
	pipeDir: number?
)
	local bodyLook: Dress.Look = { color = rgb(218, 216, 210), material = METAL }
	local brkLook: Dress.Look = { color = STEEL, material = METAL }
	local acD = 0.34
	-- 실외기 본체
	Dress.box(f, "ACOutdoorUnit", u, v, w + acD / 2 + 0.04, 0.84, 0.56, acD, bodyLook, true)
	-- 팬 원형 그릴
	local fan = Dress.box(f, "ACFanGrille", u - 0.14, v, w + acD + 0.05, 0.04, 0.42, 0.42, {
		color = rgb(44, 48, 52),
		material = METAL,
	})
	fan.Shape = Enum.PartType.Cylinder
	fan.CFrame = f.cf
		* CFrame.new(V(u - 0.14, v, w + acD + 0.048) * SPM)
		* CFrame.Angles(0, math.pi / 2, 0)
	-- L자 지지 브래킷 좌·우
	for _, s in { -0.30, 0.30 } do
		Dress.box(f, "ACBracketH", u + s, v - 0.31, w + acD * 0.55, 0.05, 0.05, acD + 0.08, brkLook)
		Dress.box(f, "ACBracketV", u + s, v - 0.48, w + 0.03, 0.05, 0.38, 0.05, brkLook)
	end
	-- 보온 냉매 호스 + 세로 PVC 배관 커버
	local pDir = pipeDir or 1
	local pLen = pipeLen or 1.4
	Dress.box(
		f,
		"ACHose",
		u + pDir * 0.48,
		v - 0.12,
		w + 0.14,
		0.16,
		0.08,
		0.18,
		{ color = rgb(196, 194, 188), material = SMOOTH }
	)
	Dress.box(
		f,
		"ACPipeCover",
		u + pDir * 0.54,
		v - 0.12 - pLen / 2,
		w + 0.05,
		0.09,
		pLen,
		0.08,
		{ color = rgb(210, 208, 202), material = SMOOTH }
	)
end

-- 한국형 외벽 설비 묶음: 전기계량기 + 가스계량기 + 황색 가스배관 + 통신 단자함 + 스텐 환기후드
local function utilityCluster(f: Dress.Face, u: number, vGasTop: number, w: number?)
	local ww = w or 0
	-- 전기계량기함 + 유리창 틀
	Dress.box(
		f,
		"ElectricMeter",
		u,
		1.48,
		ww + 0.07,
		0.30,
		0.40,
		0.14,
		{ color = rgb(188, 192, 194), material = METAL }
	)
	Dress.box(
		f,
		"MeterWindow",
		u,
		1.54,
		ww + 0.145,
		0.16,
		0.14,
		0.02,
		{ color = GLASS_DARK, material = SMOOTH }
	)
	-- 통신 케이블 단자함
	Dress.box(
		f,
		"CableBox",
		u + 0.42,
		1.34,
		ww + 0.06,
		0.24,
		0.30,
		0.12,
		{ color = rgb(166, 170, 174), material = METAL }
	)
	-- 가스 계량기 + 황색 수직 가스 입상관
	Dress.box(
		f,
		"GasMeter",
		u - 0.38,
		1.42,
		ww + 0.08,
		0.24,
		0.28,
		0.16,
		{ color = rgb(176, 180, 184), material = METAL }
	)
	Dress.box(
		f,
		"GasPipe",
		u - 0.38,
		vGasTop / 2,
		ww + 0.04,
		0.05,
		vGasTop,
		0.05,
		{ color = YELLOW_GAS, material = METAL }
	)
	-- 스텐 둥근 벽체 환기 후드(VentCap)
	Dress.box(
		f,
		"VentCap",
		u + 0.42,
		2.38,
		ww + 0.08,
		0.20,
		0.20,
		0.14,
		{ color = STAINLESS, material = METAL }
	)
end

-- 우수 선홈통(상단 깔때기 + 수직관 + 하단 엘보 + 고정 밴드 3개)
local function downspout(f: Dress.Face, u: number, v0: number, v1: number, w: number, color: Color3)
	local look: Dress.Look = { color = color, material = METAL }
	local h = math.max(0.5, v1 - v0)
	local pipe = Dress.box(f, "Downspout", u, v0 + h / 2, w + 0.06, h, 0.09, 0.09, look)
	pipe.Shape = Enum.PartType.Cylinder
	pipe.CFrame = f.cf
		* CFrame.new(V(u, v0 + h / 2, w + 0.06) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "DownspoutHopper", u, v1 - 0.08, w + 0.07, 0.18, 0.16, 0.14, look)
	Dress.box(f, "DownspoutShoe", u, v0 + 0.10, w + 0.12, 0.10, 0.10, 0.18, look)
	for _, frac in { 0.22, 0.52, 0.80 } do
		Dress.box(f, "PipeClamp", u, v0 + h * frac, w + 0.05, 0.14, 0.04, 0.11, look)
	end
end

-- 외벽 CCTV 카메라
local function cctvCam(f: Dress.Face, u: number, v: number, w: number)
	Dress.box(
		f,
		"CCTVBracket",
		u,
		v,
		w + 0.09,
		0.05,
		0.05,
		0.18,
		{ color = OFF_WHITE, material = METAL }
	)
	local body = Dress.box(
		f,
		"CCTVBody",
		u,
		v - 0.03,
		w + 0.22,
		0.10,
		0.10,
		0.22,
		{ color = WHITE, material = METAL }
	)
	body.CFrame = f.cf
		* CFrame.new(V(u, v - 0.03, w + 0.22) * SPM)
		* CFrame.Angles(math.rad(-22), 0, 0)
	Dress.box(
		f,
		"CCTVLens",
		u,
		v - 0.06,
		w + 0.32,
		0.07,
		0.07,
		0.03,
		{ color = INK, material = SMOOTH }
	)
end

-- 화분 + 실사 PBR 잎 관목(MeshTemplates.placeShrub — 구형 관목 0건)
local function pottedShrub(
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
		{ color = potColor, family = "brick_red" },
		false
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
		{ color = potColor:Lerp(WHITE, 0.12), family = "brick_red" }
	)
	Dress.box(
		f,
		"PotSoil",
		u,
		vBase + potH - 0.015,
		w,
		potW - 0.06,
		0.03,
		potW - 0.06,
		{ color = rgb(78, 62, 48), material = Enum.Material.Ground }
	)
	local posM, yaw = worldPosM(f, u, vBase + potH - 0.02, w)
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = shrubSize,
		yawRad = yaw,
		kind = kind or "boxwood",
		color = leafColor,
		role = "LandmarkShrub",
		name = "PottedShrub",
		canCollide = false,
		castShadow = true,
	})
end

-- 직사각 화단/플랜터 내 실사 식생 배치
local function bedShrub(
	f: Dress.Face,
	u: number,
	vBase: number,
	w: number,
	sizeM: Vector3,
	color: Color3,
	kind: MeshTemplates.ShrubKind?
)
	local posM, yaw = worldPosM(f, u, vBase, w)
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = sizeM,
		yawRad = yaw,
		kind = kind or "hedge",
		color = color,
		role = "LandmarkShrub",
		name = "PlanterShrub",
		canCollide = false,
		castShadow = true,
	})
end

-- 용접 철제 방범창 / 난간(1파트 결합, 발코니 빨래 오탐 방지를 위해 이름에 Balcony/Railing 미포함)
local function weldedBars(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	cols: number,
	rows: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local nRows = math.max(2, rows)
	for r = 0, nRows - 1 do
		local py = v + height * r / (nRows - 1)
		table.insert(pieces, Dress.box(f, "BarPiece", u, py, w, width, 0.04, 0.04, look))
	end
	local nCols = math.max(2, cols)
	for i = 0, nCols do
		local px = u - width / 2 + width * i / nCols
		table.insert(
			pieces,
			Dress.box(f, "BarPiece", px, v + height / 2, w, 0.035, height, 0.035, look)
		)
	end
	local mesh = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.Parent = f.parent
end

-- 용접 외벽 가로 사이딩 / 드라이비트 줄눈(1파트로 외벽 질감 강화)
local function weldedSeams(
	f: Dress.Face,
	name: string,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	step: number,
	w: number,
	thick: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local y = v0 + step
	while y < v1 - 0.08 do
		table.insert(
			pieces,
			Dress.box(f, "SeamPiece", (u0 + u1) / 2, y, w, u1 - u0, thick, 0.025, look)
		)
		y += step
	end
	if #pieces == 0 then
		return
	end
	if #pieces == 1 then
		pieces[1].Name = name
		return
	end
	local mesh = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.CastShadow = false
	mesh.Parent = f.parent
end

-- 간판 상부 거위목 투광등 암(EXPERT_FACADE.md 야간 간판 디테일)
local function signLamps(f: Dress.Face, uPositions: { number }, v: number, wBase: number)
	local armLook: Dress.Look = { color = CHARCOAL, material = METAL }
	for _, su in uPositions do
		Dress.box(f, "SignLampArm", su, v, wBase + 0.24, 0.04, 0.04, 0.48, armLook)
		Dress.box(f, "SignLampHead", su, v - 0.05, wBase + 0.46, 0.16, 0.08, 0.12, armLook)
		local lens = Dress.box(f, "SignLampLens", su, v - 0.09, wBase + 0.46, 0.12, 0.03, 0.09, {
			color = WARM_BULB,
			material = Enum.Material.Neon,
		})
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 130, 5, 1.1, WARM_BULB)
	end
end

-- =============================================================================
-- 1) 강남9길 23 (vw-036-022065, W=6.8 D=10.4 2F, F=W 강남9길 / B=E 강남10·11길)
-- 거리뷰 hsRT1-ig:101, XvhaIU:95, 8SLLzf:270, fBzW4n:277:
--   * 2층 따뜻한 크림 드라이비트 평지붕 주택 + 화강석 기단 + 옥상 연두색 다락 볼륨 + 물탱크
--   * 동측(B) 파란 골강판 처마 개방형 철골 카포트(깊이 3.2m, 도로 여유 1.4m) + 방범창 + 남동 보일러실 창고
-- =============================================================================
Gangnam9["강남9길 23"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.2

	local stucco: Dress.Look = { color = rgb(218, 214, 206), family = "dryvit" }
	local seamLook: Dress.Look = { color = rgb(186, 182, 174), family = "dryvit" }
	local bandLook: Dress.Look = { color = rgb(200, 196, 188), family = "painted_concrete" }
	local plinth: Dress.Look = { color = rgb(138, 134, 128), family = "granite_panel" }
	local waterTable: Dress.Look = { color = rgb(164, 160, 154), family = "granite_panel" }
	local sageAttic: Dress.Look = { color = rgb(154, 168, 152), family = "painted_concrete" }
	local darkTrim: Dress.Look = { color = rgb(58, 62, 68), material = METAL }
	local blueRoof: Dress.Look = { color = rgb(38, 96, 148), family = "metal_panel" }
	local soffitLook: Dress.Look = { color = rgb(232, 234, 236), family = "metal_panel" }
	local carportSteel: Dress.Look = { color = rgb(88, 102, 118), material = METAL }
	local shedLook: Dress.Look = { color = rgb(182, 186, 188), family = "metal_panel" }
	local darkFrame = rgb(52, 56, 62)

	-- 본체 매스 + 4면 화강석 기단·물끊기 띠·층간 몰딩·코너 필라스터
	Dress.mass(F, "HouseCore", -h, h, 0, wallH, 0, b.D, stucco)
	for _, face in { F, B, R, L } do
		Dress.box(face, "Plinth", 0, 0.28, 0.04, face.width + 0.06, 0.56, 0.08, plinth)
		Dress.box(face, "WaterTable", 0, 0.58, 0.06, face.width + 0.10, 0.06, 0.12, waterTable)
		Dress.box(face, "FloorBand", 0, 3.16, 0.035, face.width + 0.06, 0.16, 0.07, bandLook)
		weldedSeams(
			face,
			"DryvitSeams",
			-face.width / 2 + 0.2,
			face.width / 2 - 0.2,
			0.65,
			wallH - 0.2,
			1.32,
			0.015,
			0.025,
			seamLook
		)
	end
	for _, s in { -1, 1 } do
		Dress.box(F, "CornerPilaster", s * (h - 0.10), wallH / 2, 0.03, 0.22, wallH, 0.06, bandLook)
		Dress.box(
			B,
			"CornerPilasterB",
			s * (h - 0.10),
			wallH / 2,
			0.03,
			0.22,
			wallH,
			0.06,
			bandLook
		)
	end

	-- 옥상 파라펫 + 금속 두겁돌 + 연두색 다락 볼륨 + 옥상 물탱크·배기후드·안전난간
	Dress.parapet(b, wallH, 0.58, stucco, darkTrim.color)
	Dress.mass(
		F,
		"AtticVolume",
		-h * 0.68,
		h * 0.68,
		wallH,
		wallH + 1.48,
		2.2,
		b.D - 1.1,
		sageAttic
	)
	Dress.box(
		F,
		"AtticCap",
		0,
		wallH + 1.56,
		-(b.D * 0.5 + 0.55),
		b.W * 0.72,
		0.16,
		b.D - 3.1,
		darkTrim
	)
	-- 다락 옥상 출입문 + 환기 루버 + 스텐 물탱크(원통 + 뚜껑 + 철제 가대)
	Dress.box(F, "AtticDoor", -0.8, wallH + 0.72, -2.14, 0.82, 1.32, 0.08, darkTrim)
	Dress.box(
		F,
		"AtticDoorHandle",
		-0.52,
		wallH + 0.70,
		-2.08,
		0.08,
		0.04,
		0.06,
		{ color = STAINLESS, material = METAL }
	)
	Dress.box(
		F,
		"AtticLouver",
		1.15,
		wallH + 0.96,
		-2.16,
		0.62,
		0.36,
		0.06,
		{ color = STEEL, material = METAL }
	)
	-- 스텐 물탱크(옥상 북동 구석)
	local tankY = wallH + 0.35
	Dress.box(
		F,
		"WaterTankStand",
		1.45,
		tankY + 0.16,
		-(b.D - 0.65),
		1.08,
		0.32,
		1.08,
		{ color = STEEL, material = METAL }
	)
	local tank = Dress.box(F, "WaterTank", 1.45, tankY + 0.92, -(b.D - 0.65), 1.24, 1.02, 1.02, {
		color = STAINLESS,
		material = METAL,
		reflect = 0.25,
	})
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame = F.cf
		* CFrame.new(V(1.45, tankY + 0.92, -(b.D - 0.65)) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(
		F,
		"WaterTankCap",
		1.45,
		tankY + 1.58,
		-(b.D - 0.65),
		0.38,
		0.09,
		0.38,
		{ color = GALV, material = METAL }
	)
	Dress.box(
		F,
		"RoofVentStack",
		-1.4,
		wallH + 0.46,
		-1.2,
		0.24,
		0.92,
		0.24,
		{ color = STAINLESS, material = METAL }
	)
	weldedBars(
		F,
		"RoofGuardRail",
		0,
		wallH + 0.62,
		-0.20,
		b.W - 0.5,
		0.42,
		8,
		2,
		{ color = STEEL, material = METAL }
	)

	-- 정면(F=W, 강남9길 방향: hsRT1-ig:101, XvhaIU:95)
	detailedDoor(F, -h + 1.42, 0.24, 1.04, 2.14, {
		frame = darkFrame,
		leaf = rgb(72, 68, 64),
		leafMat = METAL,
		transom = true,
		steps = 2,
		stepW = 1.65,
		stepDepth = 0.68,
		lampSide = 1,
		intercom = true,
	})
	-- 현관 경사 차양 + 철제 지지봉 2개
	Dress.box(F, "EntryCanopy", -h + 1.42, 2.74, 0.38, 1.76, 0.11, 0.76, darkTrim)
	for _, s in { -0.74, 0.74 } do
		local rod = Dress.box(
			F,
			"CanopyRod",
			-h + 1.42 + s,
			2.94,
			0.36,
			0.035,
			0.035,
			0.72,
			{ color = STEEL, material = METAL }
		)
		rod.CFrame = F.cf
			* CFrame.new(V(-h + 1.42 + s, 2.94, 0.36) * SPM)
			* CFrame.Angles(math.rad(34), 0, 0)
	end
	detailedWindow(F, 1.25, 1.72, 2.30, 1.32, { frame = darkFrame, tint = GLASS_BLUE, cols = 2 })
	weldedBars(
		F,
		"SecurityGrilleF1",
		1.25,
		1.06,
		0.12,
		2.26,
		1.32,
		7,
		3,
		{ color = OFF_WHITE, material = METAL }
	)
	detailedWindow(F, -1.35, 4.62, 1.95, 1.36, { frame = darkFrame, tint = GLASS_BLUE, cols = 2 })
	detailedWindow(F, 1.42, 4.62, 2.05, 1.36, { frame = darkFrame, tint = GLASS_BLUE, cols = 2 })
	detailedWindow(
		F,
		0.02,
		4.78,
		0.56,
		0.64,
		{ frame = darkFrame, tint = GLASS_DARK, cols = 1, stain = false }
	)
	addressPlate(F, -h + 0.54, 2.02, "23")
	mailbox(F, -h + 0.54, 1.32, 0.02, rgb(56, 62, 70), "23")
	downspout(F, h - 0.16, 0.05, wallH, 0.03, rgb(124, 126, 128))
	acUnit(F, 2.55, 0.92, 0.03, 0.95, 1)
	utilityCluster(F, -h + 2.52, 3.2, 0.02)
	-- 정면 화분 식생(MeshTemplates.placeShrub)
	pottedShrub(
		F,
		-h + 0.42,
		0,
		0.52,
		0.42,
		0.36,
		V(0.62, 0.68, 0.62),
		rgb(146, 90, 68),
		rgb(64, 108, 52),
		"boxwood"
	)
	pottedShrub(
		F,
		0.05,
		0,
		0.48,
		0.38,
		0.34,
		V(0.54, 0.58, 0.54),
		rgb(96, 84, 76),
		rgb(74, 118, 56),
		"boxwood"
	)
	pottedShrub(
		F,
		2.65,
		0,
		0.52,
		0.44,
		0.38,
		V(0.66, 0.74, 0.66),
		rgb(138, 86, 64),
		rgb(58, 98, 46),
		"pot_plant"
	)

	-- 후면(B=E, 강남10·11길 방향: 8SLLzf:270, fBzW4n:277 실측 파란 처마 개방 카포트 + 방범창 + 보일러 창고)
	detailedWindow(B, -1.55, 1.70, 1.18, 0.96, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	weldedBars(
		B,
		"SecurityGrilleB1",
		-1.55,
		1.22,
		0.12,
		1.16,
		0.96,
		5,
		2,
		{ color = WHITE, material = METAL }
	)
	detailedWindow(B, 1.35, 1.70, 1.18, 0.96, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	weldedBars(
		B,
		"SecurityGrilleB2",
		1.35,
		1.22,
		0.12,
		1.16,
		0.96,
		5,
		2,
		{ color = WHITE, material = METAL }
	)
	detailedWindow(B, 0.0, 4.78, 1.36, 1.12, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	weldedBars(
		B,
		"SecurityGrilleB3",
		0.0,
		4.22,
		0.12,
		1.34,
		1.12,
		5,
		2,
		{ color = WHITE, material = METAL }
	)
	-- 후면 다용도실 출입문 + 계단
	detailedDoor(B, -0.15, 0.16, 0.88, 1.98, {
		frame = WHITE,
		leaf = rgb(196, 198, 200),
		leafMat = METAL,
		transom = false,
		steps = 1,
		stepDepth = 0.44,
		lampSide = -1,
		mat = false,
	})
	-- 개방형 철골 카포트(깊이 3.15m: 강남10길 도로 끝까지 1.45m 이상 여유 확보)
	local cpD = 3.15
	local cpH = 2.86
	local cpW = b.W - 0.16
	Dress.box(
		B,
		"CarportPad",
		0,
		0.05,
		cpD / 2,
		cpW + 0.1,
		0.10,
		cpD,
		{ color = rgb(146, 144, 140), family = "concrete_warm" },
		true
	)
	Dress.box(B, "CarportRoofDeck", 0, cpH + 0.08, cpD / 2, cpW, 0.09, cpD, blueRoof, true)
	Dress.box(B, "CarportSoffit", 0, cpH + 0.01, cpD / 2, cpW - 0.16, 0.05, cpD - 0.14, soffitLook)
	-- 파란 골강판 3면 파샤(8SLLzf:270 실측 핵심 시각 포인트)
	Dress.box(B, "CarportFasciaF", 0, cpH + 0.06, cpD + 0.03, cpW + 0.08, 0.28, 0.06, blueRoof)
	Dress.box(
		B,
		"CarportFasciaL",
		-cpW / 2 - 0.02,
		cpH + 0.06,
		cpD / 2,
		0.06,
		0.28,
		cpD + 0.06,
		blueRoof
	)
	Dress.box(
		B,
		"CarportFasciaR",
		cpW / 2 + 0.02,
		cpH + 0.06,
		cpD / 2,
		0.06,
		0.28,
		cpD + 0.06,
		blueRoof
	)
	-- 용접 지붕 서까래 + 철제 기둥 4본 + 콘크리트 기초 + 카스토퍼
	local rafterPieces: { BasePart } = {}
	for i = 0, 4 do
		local ru = -cpW / 2 + 0.15 + (cpW - 0.30) * i / 4
		table.insert(
			rafterPieces,
			Dress.box(B, "Rafter", ru, cpH - 0.05, cpD / 2, 0.07, 0.10, cpD - 0.10, carportSteel)
		)
	end
	table.insert(
		rafterPieces,
		Dress.box(B, "Beam", 0, cpH - 0.10, cpD - 0.14, cpW - 0.10, 0.11, 0.09, carportSteel)
	)
	local rafters = Dress.weld(rafterPieces, "CarportRafters", carportSteel)
	rafters.CanCollide = false
	rafters.Parent = B.parent
	for _, pu in { -cpW / 2 + 0.14, cpW / 2 - 0.14 } do
		for _, pw in { 0.18, cpD - 0.18 } do
			Dress.box(B, "CarportPost", pu, cpH / 2, pw, 0.11, cpH, 0.11, carportSteel, true)
			Dress.box(B, "PostFooting", pu, 0.14, pw, 0.22, 0.18, 0.22, plinth)
		end
	end
	for _, wu in { -1.5, 1.5 } do
		Dress.box(
			B,
			"WheelStop",
			wu,
			0.14,
			0.62,
			0.64,
			0.12,
			0.16,
			{ color = rgb(52, 54, 58), material = CONCRETE }
		)
	end
	-- 남동 모서리 골강판 보일러 창고 + 아연 배기 덕트(8SLLzf:270 실측)
	Dress.box(B, "BoilerShed", -h + 0.78, 1.12, 0.68, 1.38, 2.24, 1.24, shedLook, true)
	Dress.box(B, "BoilerShedRoof", -h + 0.78, 2.28, 0.72, 1.48, 0.08, 1.36, darkTrim)
	Dress.box(
		B,
		"BoilerShedDoor",
		-h + 0.78,
		1.04,
		1.32,
		0.76,
		1.88,
		0.05,
		{ color = rgb(146, 152, 158), material = METAL }
	)
	Dress.box(
		B,
		"BoilerExhaustPipe",
		-h + 0.34,
		2.72,
		0.42,
		0.12,
		0.96,
		0.12,
		{ color = STAINLESS, material = METAL }
	)
	Dress.box(
		B,
		"BoilerExhaustHood",
		-h + 0.34,
		3.24,
		0.48,
		0.22,
		0.18,
		0.22,
		{ color = STAINLESS, material = METAL }
	)
	acUnit(B, 2.45, 0.95, 0.04, 1.0, -1)
	downspout(B, h - 0.14, 0.10, wallH, 0.03, rgb(124, 126, 128))

	-- 측면(R=S, L=N: 공백 없이 실측 창·물받이·환기구·실외기 채움)
	for _, side in { R, L } do
		detailedWindow(
			side,
			-2.35,
			1.72,
			1.55,
			1.16,
			{ frame = darkFrame, tint = GLASS_DARK, cols = 2 }
		)
		detailedWindow(
			side,
			2.15,
			1.72,
			1.45,
			1.16,
			{ frame = darkFrame, tint = GLASS_DARK, cols = 2 }
		)
		detailedWindow(
			side,
			-2.20,
			4.62,
			1.65,
			1.26,
			{ frame = darkFrame, tint = GLASS_BLUE, cols = 2 }
		)
		detailedWindow(
			side,
			2.20,
			4.62,
			1.65,
			1.26,
			{ frame = darkFrame, tint = GLASS_BLUE, cols = 2 }
		)
		downspout(side, -side.width / 2 + 0.18, 0.05, wallH, 0.03, rgb(124, 126, 128))
		Dress.box(
			side,
			"SideVentCap",
			0.0,
			2.65,
			0.07,
			0.20,
			0.20,
			0.12,
			{ color = STAINLESS, material = METAL }
		)
	end
	acUnit(L, 0.15, 3.65, 0.03, 1.3, 1)
end

-- =============================================================================
-- 2) 강남9길 25 (vw-037-022064, W=6.8 D=10.4 2F, F=W 강남9길 / B=E 강남10·11길)
-- 거리뷰 hsRT1-ig:101, XvhaIU:95, OiLsUH:255, fBzW4n:277:
--   * 2층 샌드베이지 가로 사이딩 박공주택 + 암갈색 벽돌 기단 + 흑색 창틀
--   * 서측(F) 차콜 돌출 박공 포털 프레임 + 따뜻한 목재 1층 포치 알코브
--   * 동측(B) 암갈색 벽돌 화단(흰 자갈 채움) + 중앙 2창·상부 2창 + 흑색 선홈통 + 배기 덕트
-- =============================================================================
Gangnam9["강남9길 25"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.2
	local rise = 1.85

	local siding: Dress.Look = { color = rgb(192, 176, 152), family = "wood_slat" }
	local seamLook: Dress.Look = { color = rgb(156, 140, 118), family = "wood_slat" }
	local trimBoard: Dress.Look = { color = rgb(176, 162, 142), family = "painted_concrete" }
	local brickBase: Dress.Look = { color = rgb(104, 72, 60), family = "brick_red" }
	local waterTable: Dress.Look = { color = rgb(158, 154, 148), family = "granite_panel" }
	local roofLook: Dress.Look = { color = rgb(58, 60, 66), family = "roof_tile" }
	local darkTrim: Dress.Look = { color = rgb(44, 46, 52), material = METAL }
	local woodWarm: Dress.Look = { color = rgb(148, 102, 66), family = "wood_slat" }
	local pebbleWhite: Dress.Look = { color = rgb(232, 230, 224), material = Enum.Material.Pebble }

	-- 본체 매스 + 4면 암갈색 벽돌 기단 + 물끊기 띠 + 용접 가로 사이딩 줄눈
	Dress.mass(F, "HouseCore", -h, h, 0, wallH, 0, b.D, siding)
	for _, face in { F, B, R, L } do
		Dress.box(face, "BrickBase", 0, 0.34, 0.05, face.width + 0.06, 0.68, 0.10, brickBase)
		Dress.box(face, "WaterTable", 0, 0.70, 0.065, face.width + 0.10, 0.05, 0.13, waterTable)
		weldedSeams(
			face,
			"SidingSeams",
			-face.width / 2 + 0.15,
			face.width / 2 - 0.15,
			0.78,
			wallH - 0.12,
			0.42,
			0.02,
			0.022,
			seamLook
		)
		for _, s in { -1, 1 } do
			Dress.box(
				face,
				"CornerTrim",
				s * (face.width / 2 - 0.07),
				wallH / 2 + 0.3,
				0.03,
				0.14,
				wallH - 0.6,
				0.06,
				trimBoard
			)
		end
	end

	-- 박공 지붕 + 용마루 캡 + 처마 물받이 홈통 + 박공 환기 루버 + 지붕 벤트
	Dress.gable(F, "GableF", wallH, b.W, rise, 0.24, siding)
	Dress.gable(B, "GableB", wallH, b.W, rise, 0.24, siding)
	Dress.pitched(F, b.W, b.D, wallH, rise, 0.26, roofLook)
	Dress.box(F, "RoofRidge", 0, wallH + rise + 0.12, -b.D / 2, 0.26, 0.16, b.D + 0.56, darkTrim)
	Dress.box(F, "GableVentF", 0, wallH + rise * 0.48, 0.05, 0.72, 0.42, 0.06, darkTrim)
	Dress.box(B, "GableVentB", 0, wallH + rise * 0.48, 0.05, 0.72, 0.42, 0.06, darkTrim)
	Dress.box(
		F,
		"RoofVentCowl",
		-1.2,
		wallH + rise * 0.78,
		-b.D * 0.65,
		0.24,
		0.55,
		0.24,
		{ color = STAINLESS, material = METAL }
	)
	for _, side in { R, L } do
		Dress.box(side, "EaveGutter", 0, wallH - 0.02, 0.22, b.D + 0.50, 0.11, 0.12, darkTrim)
	end

	-- 정면(F=W, 강남9길 방향: hsRT1-ig:101, XvhaIU:95 실측 차콜 돌출 프레임 + 목재 포치 알코브)
	-- 상부 차콜 돌출 포털 프레임(좌·우 벽체 + 상부 처마)
	Dress.box(F, "PorchPortalTop", -0.85, 3.06, 0.34, 3.60, 0.20, 0.68, darkTrim)
	Dress.box(F, "PorchPortalL", -2.58, 1.56, 0.34, 0.18, 3.00, 0.68, darkTrim, true)
	Dress.box(F, "PorchPortalR", 0.88, 1.56, 0.34, 0.18, 3.00, 0.68, darkTrim, true)
	-- 1층 목재 포치 배경 벽판 + 처마 천장 목재 마감 + 쌍둥이 슬림 기둥
	Dress.box(F, "PorchWoodBack", -0.85, 1.84, 0.03, 3.32, 2.34, 0.05, woodWarm)
	Dress.box(F, "PorchWoodSoffit", -0.85, 2.94, 0.32, 3.30, 0.06, 0.60, woodWarm)
	Dress.box(F, "PorchPostMid", -0.20, 1.50, 0.62, 0.11, 2.94, 0.11, darkTrim, true)
	-- 목재 현관문(프레임·손잡이·푸시플레이트·매트·계단·인터폰·벽등)
	detailedDoor(F, -1.52, 0.26, 1.02, 2.16, {
		frame = INK,
		leaf = rgb(114, 78, 52),
		leafMat = WOOD,
		transom = true,
		steps = 2,
		stepW = 2.10,
		stepDepth = 0.72,
		w = 0.04,
		lampSide = 1,
		intercom = true,
	})
	-- 정면 창호(1층 우측 와이드창 + 2층 좌·우 창, 전부 화강석 창대 + 린텔 + 빗물 얼룩)
	detailedWindow(F, 2.02, 1.78, 1.82, 1.34, { frame = INK, tint = GLASS_DARK, cols = 2 })
	detailedWindow(F, -1.25, 4.65, 1.72, 1.30, { frame = INK, tint = GLASS_BLUE, cols = 2 })
	detailedWindow(F, 1.48, 4.65, 1.72, 1.30, { frame = INK, tint = GLASS_BLUE, cols = 2 })
	addressPlate(F, -h + 0.42, 2.12, "25", 0.08)
	mailbox(F, -h + 0.42, 1.42, 0.04, CHARCOAL, "25")
	downspout(F, h - 0.16, 0.05, wallH, 0.04, CHARCOAL)
	acUnit(F, 2.42, 0.96, 0.04, 1.0, 1)
	utilityCluster(F, 0.22, 2.95, 0.05)
	-- 정면 화분 식생(MeshTemplates.placeShrub)
	pottedShrub(
		F,
		-h + 0.48,
		0,
		0.78,
		0.42,
		0.36,
		V(0.62, 0.68, 0.62),
		rgb(118, 78, 58),
		rgb(64, 108, 48),
		"boxwood"
	)
	pottedShrub(
		F,
		0.56,
		0,
		0.72,
		0.38,
		0.34,
		V(0.56, 0.60, 0.56),
		rgb(84, 78, 72),
		rgb(78, 122, 54),
		"boxwood"
	)
	pottedShrub(
		F,
		2.68,
		0,
		0.58,
		0.44,
		0.38,
		V(0.66, 0.72, 0.66),
		rgb(134, 86, 66),
		rgb(62, 102, 46),
		"pot_plant"
	)

	-- 후면(B=E, 강남10·11길 방향: OiLsUH:255 실측 암갈색 벽돌 흰자갈 화단 + 중앙 2창 + 상부 2창 + 흑색 선홈통 + 배기 덕트)
	detailedWindow(B, -0.05, 3.05, 1.92, 1.28, { frame = INK, tint = GLASS_DARK, cols = 2 })
	detailedWindow(B, 0.78, 5.20, 0.96, 0.96, { frame = INK, tint = GLASS_DARK, cols = 1 })
	detailedWindow(B, 2.22, 5.20, 0.96, 0.96, { frame = INK, tint = GLASS_DARK, cols = 1 })
	detailedWindow(B, -2.05, 1.76, 1.12, 0.94, { frame = INK, tint = GLASS_DARK, cols = 2 })
	weldedBars(
		B,
		"SecurityGrilleB1",
		-2.05,
		1.29,
		0.12,
		1.10,
		0.94,
		4,
		2,
		{ color = CHARCOAL, material = METAL }
	)
	-- 후면 보조 출입문 + 벽등
	detailedDoor(B, 0.95, 0.16, 0.88, 1.98, {
		frame = INK,
		leaf = rgb(68, 66, 64),
		leafMat = METAL,
		transom = false,
		steps = 1,
		stepDepth = 0.42,
		lampSide = 1,
		mat = false,
	})
	-- 암갈색 벽돌 화단(전폭 하단 + 상부 흰 장식 자갈 채움 + 낮은 관목)
	Dress.box(B, "PlanterWallF", -1.45, 0.30, 0.78, 3.60, 0.60, 0.16, brickBase, true)
	Dress.box(B, "PlanterWallL", -3.17, 0.30, 0.42, 0.16, 0.60, 0.76, brickBase, true)
	Dress.box(B, "PlanterWallR", 0.27, 0.30, 0.42, 0.16, 0.60, 0.76, brickBase, true)
	Dress.box(B, "PlanterCap", -1.45, 0.63, 0.78, 3.70, 0.07, 0.22, waterTable)
	Dress.box(B, "WhitePebbleFill", -1.45, 0.52, 0.40, 3.32, 0.14, 0.66, pebbleWhite)
	bedShrub(B, -2.55, 0.56, 0.42, V(0.75, 0.52, 0.55), rgb(64, 108, 48), "boxwood")
	bedShrub(B, -1.55, 0.56, 0.42, V(0.82, 0.58, 0.55), rgb(74, 118, 54), "pot_plant")
	bedShrub(B, -0.55, 0.56, 0.42, V(0.72, 0.48, 0.52), rgb(58, 98, 44), "boxwood")
	-- 후면 흑색 선홈통 + 북동 모서리 배기 덕트 & 우산캡 + 낮은 출입 처마 + 실외기
	downspout(B, 1.78, 0.05, wallH, 0.05, CHARCOAL)
	Dress.box(
		B,
		"RearExhaustDuct",
		-h + 0.38,
		2.85,
		0.16,
		0.14,
		1.45,
		0.14,
		{ color = STAINLESS, material = METAL }
	)
	Dress.box(
		B,
		"RearExhaustHood",
		-h + 0.38,
		3.64,
		0.22,
		0.24,
		0.18,
		0.24,
		{ color = STAINLESS, material = METAL }
	)
	local rearEave = Dress.box(B, "RearEntryEave", 1.10, 2.48, 0.44, 2.35, 0.09, 0.88, darkTrim)
	rearEave.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	acUnit(B, 2.55, 0.96, 0.05, 1.0, -1)

	-- 측면(R=S, L=N: 창호 + 선홈통 + 환기후드 + 실외기 + 측면 관목)
	for _, side in { R, L } do
		detailedWindow(side, -2.40, 1.86, 1.56, 1.24, { frame = INK, tint = GLASS_DARK, cols = 2 })
		detailedWindow(side, 2.25, 1.86, 1.42, 1.20, { frame = INK, tint = GLASS_DARK, cols = 2 })
		detailedWindow(side, -2.10, 4.65, 1.56, 1.24, { frame = INK, tint = GLASS_BLUE, cols = 2 })
		detailedWindow(side, 2.10, 4.65, 1.56, 1.24, { frame = INK, tint = GLASS_BLUE, cols = 2 })
		downspout(side, side.width / 2 - 0.18, 0.05, wallH, 0.04, CHARCOAL)
		Dress.box(
			side,
			"SideVentCap",
			0.0,
			2.75,
			0.07,
			0.20,
			0.20,
			0.12,
			{ color = STAINLESS, material = METAL }
		)
	end
	acUnit(R, 0.10, 3.65, 0.04, 1.2, 1)
	pottedShrub(
		R,
		-3.6,
		0,
		0.46,
		0.40,
		0.34,
		V(0.58, 0.62, 0.58),
		rgb(138, 88, 66),
		rgb(66, 108, 48),
		"boxwood"
	)
end

-- =============================================================================
-- 3) 강남9길 27 — 「별궁 등갈비」 (vw-038-000001, W=11.7 D=15.8, F=W 강남9길 / R=S / B=E 온실)
-- 거리뷰 Level-L 크롭 YKvbor:80, 2vkp8v:98, NmWmnAfr:300, Hd70A3:260:
--   * 2층 적갈·황토 혼합 벽돌 박공 본채(houseD=9.4m) + 점토기와 지붕 + 스텐 주방 배기 연통
--   * 실측 간판 8종(창작·전화번호 0건): 서측 주간판(별궁 등갈비) + 좌측 세로 현수막 + 우측 노란 입간판
--     + 서측 출입문 간판/영업중 표지 + 남측 노란 목재 간판(별궁 등갈비·안동) + 남측 문표지 + 주소판×2
--   * 남측(R) 2층 돌출 회색 선룸/베란다 + 4단 석조 계단 + 서남 흰 철골 카포트(돌출 <=1.42m 엄수)
--   * 동측(B, 본채 뒤 9.4..15.8m) 2연동 반투명 아치 원예 온실(용접 파이프 아치 + 내부 화분 묘상대)
-- =============================================================================
Gangnam9["강남9길 27"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local houseD = 9.4
	local wallH = 4.95
	local rise = 2.15

	local brickMain: Dress.Look = { color = rgb(168, 114, 84), family = "brick_beige" }
	local brickDark: Dress.Look = { color = rgb(136, 86, 62), family = "brick_red" }
	local plinthLook: Dress.Look = { color = rgb(132, 128, 122), family = "granite_panel" }
	local waterTable: Dress.Look = { color = rgb(166, 162, 156), family = "granite_panel" }
	local roofLook: Dress.Look = { color = rgb(88, 58, 48), family = "roof_tile" }
	local darkTrim: Dress.Look = { color = rgb(52, 50, 50), material = METAL }
	local sunroomStucco: Dress.Look = { color = rgb(196, 198, 200), family = "dryvit" }
	local polyWall: Dress.Look = { color = rgb(214, 224, 228), material = SMOOTH }
	local pipeGalv: Dress.Look = { color = rgb(156, 164, 172), material = METAL }
	local woodBench: Dress.Look = { color = rgb(154, 118, 82), material = WOOD }

	-- ── 본채(서측 0 .. houseD) 매스 + 벽돌 디테일 + 박공 지붕 + 스텐 주방 연통 ──
	Dress.mass(F, "BrickHouse", -h, h, 0, wallH, 0, houseD, brickMain)
	Dress.box(F, "PlinthF", 0, 0.28, 0.045, b.W + 0.06, 0.56, 0.09, plinthLook)
	Dress.box(F, "WaterTableF", 0, 0.58, 0.06, b.W + 0.10, 0.05, 0.12, waterTable)
	Dress.box(F, "BrickFloorBandF", 0, 2.86, 0.035, b.W + 0.06, 0.14, 0.07, brickDark)
	weldedSeams(
		F,
		"BrickCoursesF",
		-h + 0.2,
		h - 0.2,
		0.66,
		wallH - 0.15,
		0.68,
		0.015,
		0.022,
		brickDark
	)
	-- 코너 벽돌 퀜(Quoins)
	for _, s in { -1, 1 } do
		for k = 0, 5 do
			Dress.box(
				F,
				"CornerQuoin",
				s * (h - 0.14),
				0.92 + k * 0.68,
				0.035,
				0.30,
				0.26,
				0.06,
				brickDark
			)
		end
	end
	-- 본채 좌/우 측면 기단 & 층간 띠(본채 구간만)
	local sideCenterR = -b.D / 2 + houseD / 2
	local sideCenterL = b.D / 2 - houseD / 2
	Dress.box(R, "PlinthR", sideCenterR, 0.28, 0.045, houseD + 0.06, 0.56, 0.09, plinthLook)
	Dress.box(R, "WaterTableR", sideCenterR, 0.58, 0.06, houseD + 0.10, 0.05, 0.12, waterTable)
	Dress.box(L, "PlinthL", sideCenterL, 0.28, 0.045, houseD + 0.06, 0.56, 0.09, plinthLook)
	Dress.box(L, "WaterTableL", sideCenterL, 0.58, 0.06, houseD + 0.10, 0.05, 0.12, waterTable)

	-- 박공벽(전·후) + 경사 점토기와 지붕 + 용마루 + 처마 물받이 + 남서 스텐 주방 연통
	Dress.gable(F, "GableF", wallH, b.W, rise, 0.24, brickMain)
	local backGableFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -houseD) * SPM) * CFrame.Angles(0, math.pi, 0),
		width = b.W,
		parent = F.parent,
	}
	Dress.gable(backGableFace, "GableB", wallH, b.W, rise, 0.24, brickMain)
	Dress.pitched(F, b.W, houseD, wallH, rise, 0.28, roofLook)
	Dress.box(
		F,
		"RoofRidge",
		0,
		wallH + rise + 0.13,
		-houseD / 2,
		0.28,
		0.18,
		houseD + 0.62,
		darkTrim
	)
	Dress.box(
		R,
		"EaveGutterR",
		sideCenterR,
		wallH - 0.02,
		0.24,
		houseD + 0.54,
		0.11,
		0.12,
		darkTrim
	)
	Dress.box(
		L,
		"EaveGutterL",
		sideCenterL,
		wallH - 0.02,
		0.24,
		houseD + 0.54,
		0.11,
		0.12,
		darkTrim
	)
	-- 상업 주방 스텐 배기 연통(YKvbor:80 남측 지붕 모서리 실측)
	local flue = Dress.box(F, "KitchenFlue", -h + 0.68, wallH + 1.55, -2.15, 2.35, 0.30, 0.30, {
		color = STAINLESS,
		material = METAL,
		reflect = 0.22,
	})
	flue.Shape = Enum.PartType.Cylinder
	flue.CFrame = F.cf
		* CFrame.new(V(-h + 0.68, wallH + 1.55, -2.15) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(
		F,
		"KitchenFlueCap",
		-h + 0.68,
		wallH + 2.82,
		-2.15,
		0.46,
		0.12,
		0.46,
		{ color = GALV, material = METAL }
	)

	-- ── 정면(F=W, 강남9길 방향: YKvbor:80, 2vkp8v:98 Level-L 크롭 실측) ──
	-- [간판 1] 주 파사드 채널문자 간판 "별궁 등갈비" (두꺼운 프레임 + 야간 점등 + 투광등 3기)
	Dress.box(
		F,
		"SignCase",
		0.35,
		3.06,
		0.10,
		5.48,
		1.06,
		0.16,
		{ color = CHARCOAL, material = METAL }
	)
	Dress.sign(F, 0.35, 3.06, 0.20, 5.26, 0.90, rgb(248, 244, 232), {
		{
			text = '<font color="#b02220"><b>별궁</b></font> <font color="#162e58"><b>등갈비</b></font>',
			color = SIGN_NAVY,
			sx = 0.94,
			sy = 0.84,
			stroke = SIGN_GOLD,
			thick = 0.02,
		},
	}, { lit = true })
	signLamps(F, { -1.65, 0.35, 2.35 }, 3.74, 0.12)

	-- [간판 2] 좌측 끝 흰색 세로 현수막 "별궁 등갈비"(전화번호 없음!)
	local banU = -h + 0.82
	Dress.box(
		F,
		"BannerBarTop",
		banU,
		4.42,
		0.14,
		1.02,
		0.05,
		0.06,
		{ color = STEEL, material = METAL }
	)
	Dress.box(
		F,
		"BannerBarBot",
		banU,
		1.38,
		0.14,
		1.02,
		0.05,
		0.06,
		{ color = STEEL, material = METAL }
	)
	Dress.sign(F, banU, 2.90, 0.14, 0.88, 2.96, rgb(246, 244, 238), {
		{ text = "별\n궁", color = CRIMSON, y = 0.26, sy = 0.40 },
		{ text = "등\n갈\n비", color = SIGN_NAVY, y = 0.68, sy = 0.50 },
	}, { lit = false })

	-- [간판 3] 출입문 우측 노란 세로 입간판 "별궁 등갈비"(전화번호 없음!)
	local standU = -0.78
	Dress.box(
		F,
		"StandFrame",
		standU,
		1.06,
		0.66,
		0.72,
		1.62,
		0.12,
		{ color = CHARCOAL, material = METAL },
		true
	)
	Dress.box(
		F,
		"StandBase",
		standU,
		0.10,
		0.66,
		0.82,
		0.20,
		0.42,
		{ color = CHARCOAL, material = METAL },
		true
	)
	Dress.sign(F, standU, 1.12, 0.74, 0.64, 1.44, SIGN_YELLOW, {
		{ text = "별궁", color = CRIMSON, y = 0.32, sy = 0.36 },
		{ text = "등갈비", color = INK, y = 0.70, sy = 0.38 },
	}, { lit = false })

	-- 서측 주 출입문(유리문 + 손잡이 + 푸시플레이트 + 매트 + 2단 화강석 계단 + 리브형 처마)
	local doorU = -2.28
	detailedDoor(F, doorU, 0.24, 1.32, 2.18, {
		frame = CHARCOAL,
		leaf = CHARCOAL,
		glazed = true,
		transom = true,
		steps = 2,
		stepW = 2.05,
		stepDepth = 0.78,
		lampSide = -1,
		intercom = false,
	})
	-- 출입문 상부 리브형 차양(EXPERT_FACADE.md: awning with ribs)
	Dress.box(F, "EntryCanopy", doorU, 2.68, 0.44, 2.30, 0.10, 0.88, darkTrim)
	for i = 0, 4 do
		Dress.box(
			F,
			"CanopyRib",
			doorU - 1.02 + i * 0.51,
			2.61,
			0.44,
			0.04,
			0.06,
			0.82,
			{ color = STEEL, material = METAL }
		)
	end
	-- [간판 4] 출입문 상단 유리 간판 표지 + [간판 5] 영업중 표찰(유리 앞쪽 배치)
	Dress.sign(F, doorU, 2.04, 0.11, 1.06, 0.26, SIGN_NAVY, {
		{ text = "별궁 등갈비", color = WHITE, sy = 0.72 },
	}, { lit = false })
	Dress.sign(F, doorU - 0.22, 1.48, 0.11, 0.36, 0.20, CRIMSON, {
		{ text = "영업중", color = WHITE, sy = 0.72 },
	}, { lit = false })
	-- [간판 6] 서측 파란 건물번호판 "강남9길 27"
	addressPlate(F, doorU - 1.06, 2.08, "27")

	-- 서측 실측 비대칭 창호 배열(YKvbor:80)
	detailedWindow(F, 1.55, 1.66, 2.38, 1.38, { frame = WHITE, tint = GLASS_WARM, cols = 2 })
	detailedWindow(F, 4.22, 1.66, 1.82, 1.38, { frame = WHITE, tint = GLASS_WARM, cols = 2 })
	detailedWindow(F, -3.55, 4.10, 1.55, 1.12, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	detailedWindow(F, -1.35, 4.18, 1.15, 1.24, { frame = WHITE, tint = GLASS_DARK, cols = 1 })
	detailedWindow(
		F,
		0.15,
		4.30,
		0.54,
		0.54,
		{ frame = WHITE, tint = GLASS_DARK, cols = 1, stain = false }
	)
	detailedWindow(F, 3.35, 4.10, 1.85, 1.12, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	detailedWindow(F, 0.0, 5.66, 1.52, 0.96, { frame = WHITE, tint = GLASS_DARK, cols = 2 })

	-- 서측 설비(실외기 2기 + 계량기·가스관 + CCTV + 선홈통 + 화단 관목 + 납품 크레이트)
	acUnit(F, 5.05, 0.95, 0.04, 0.95, 1)
	utilityCluster(F, -4.35, 3.6, 0.03)
	cctvCam(F, doorU + 1.05, 2.86, 0.05)
	downspout(F, h - 0.18, 0.05, wallH, 0.04, CHARCOAL)
	-- 식당 앞 다듬은 화분 & 납품 플라스틱 상자(YKvbor:80)
	pottedShrub(
		F,
		0.35,
		0,
		0.54,
		0.44,
		0.36,
		V(0.68, 0.62, 0.62),
		rgb(138, 86, 62),
		rgb(64, 108, 48),
		"boxwood"
	)
	pottedShrub(
		F,
		2.78,
		0,
		0.54,
		0.44,
		0.36,
		V(0.68, 0.62, 0.62),
		rgb(138, 86, 62),
		rgb(74, 118, 54),
		"boxwood"
	)
	for k = 0, 1 do
		Dress.box(F, "DeliveryCrate", 5.25, 0.18 + k * 0.34, 0.46, 0.56, 0.32, 0.40, {
			color = if k == 0 then rgb(42, 92, 142) else rgb(168, 56, 48),
			material = SMOOTH,
		})
	end

	-- ── 남측(R=S, 강남11길 굴곡면: NmWmnAfr:300 실측, 돌출 <= 1.42m 엄수) ──
	local rHouseU0 = -b.D / 2
	-- [간판 7] 남측 큰 노란 목재 간판 "별궁 등갈비 (안동)" (전화번호 없음!, 서남 카포트 위 cleanly 배치)
	Dress.box(
		R,
		"SouthSignFrame",
		rHouseU0 + 3.65,
		3.22,
		0.08,
		3.96,
		1.02,
		0.14,
		{ color = rgb(94, 62, 38), material = WOOD }
	)
	Dress.sign(R, rHouseU0 + 3.65, 3.22, 0.17, 3.76, 0.86, SIGN_YELLOW, {
		{ text = "별궁 등갈비", color = INK, x = 0.46, y = 0.54, sx = 0.82, sy = 0.72 },
		{ text = "안동", color = CRIMSON, x = 0.88, y = 0.24, sx = 0.22, sy = 0.28 },
	}, { lit = true })
	signLamps(R, { rHouseU0 + 2.45, rHouseU0 + 4.85 }, 3.84, 0.10)

	-- 2층 돌출 회색 미장 선룸/베란다(v=3.05..5.05, 돌출 0.98m) + 4칸 가로 유리 + 용접 안전난간(SunroomRail)
	local srU = rHouseU0 + 6.45
	local srW = 4.60
	Dress.box(R, "SunroomFloor", srU, 3.04, 0.49, srW, 0.16, 0.98, sunroomStucco, true)
	Dress.box(R, "SunroomRoof", srU, 4.96, 0.52, srW + 0.12, 0.14, 1.04, darkTrim)
	Dress.box(R, "SunroomSideL", srU - srW / 2 + 0.08, 4.02, 0.49, 0.16, 1.82, 0.98, sunroomStucco)
	Dress.box(R, "SunroomSideR", srU + srW / 2 - 0.08, 4.02, 0.49, 0.16, 1.82, 0.98, sunroomStucco)
	Dress.box(R, "SunroomApron", srU, 3.38, 0.94, srW - 0.24, 0.56, 0.10, sunroomStucco)
	detailedWindow(
		R,
		srU,
		4.26,
		srW - 0.44,
		1.12,
		{ frame = WHITE, tint = GLASS_BLUE, cols = 4, w = 0.92, stain = false }
	)
	weldedBars(
		R,
		"SunroomRail",
		srU,
		3.52,
		1.02,
		srW - 0.22,
		0.56,
		10,
		2,
		{ color = WHITE, material = METAL }
	)
	for _, su in { srU - srW / 2 + 0.18, srU + srW / 2 - 0.18 } do
		Dress.box(
			R,
			"SunroomPost",
			su,
			1.50,
			0.88,
			0.12,
			2.96,
			0.12,
			{ color = OFF_WHITE, material = METAL },
			true
		)
	end
	-- 동측 계단부 경사 암회색 폴리카보네이트 차양 + 리브
	local stAwning = Dress.box(R, "StairAwning", srU + 0.55, 2.74, 0.64, 3.10, 0.07, 1.24, {
		color = rgb(72, 78, 86),
		material = SMOOTH,
		reflect = 0.18,
	})
	stAwning.CFrame = R.cf
		* CFrame.new(V(srU + 0.55, 2.74, 0.64) * SPM)
		* CFrame.Angles(math.rad(14), 0, 0)

	-- 남측 4단 석조/벽돌 진입 계단(w=0..1.34) + 용접 손잡이(PorchHandrail) + 양옆 화단 + 남측 출입문
	local sDoorU = rHouseU0 + 6.75
	for i = 1, 4 do
		local sh = 0.15 * (5 - i)
		local sd = 0.34 * i
		Dress.box(R, "SouthStairStep", sDoorU, sh / 2, sd / 2, 2.15, sh, sd, plinthLook, true)
	end
	Dress.box(R, "StairCheekL", sDoorU - 1.16, 0.34, 0.68, 0.18, 0.68, 1.36, brickDark, true)
	Dress.box(R, "StairCheekR", sDoorU + 1.16, 0.34, 0.68, 0.18, 0.68, 1.36, brickDark, true)
	-- 계단 좌측 철제 손잡이(w 방향 계단 경사를 따라 1파트 용접)
	local railPieces: { BasePart } = {}
	table.insert(
		railPieces,
		Dress.box(R, "RailTop", sDoorU - 1.16, 1.24, 0.68, 0.05, 0.05, 1.28, darkTrim)
	)
	for _, rw in { 0.12, 0.68, 1.24 } do
		table.insert(
			railPieces,
			Dress.box(R, "RailPost", sDoorU - 1.16, 0.96, rw, 0.05, 0.58, 0.05, darkTrim)
		)
	end
	local stairRail = Dress.weld(railPieces, "PorchHandrail", darkTrim)
	stairRail.CanCollide = false
	stairRail.Parent = R.parent
	-- 계단 양옆 화단 관목(NmWmnAfr:300)
	bedShrub(R, sDoorU - 1.55, 0.06, 0.68, V(0.75, 0.66, 0.68), rgb(56, 102, 46), "boxwood")
	bedShrub(R, sDoorU + 1.55, 0.06, 0.68, V(0.75, 0.66, 0.68), rgb(64, 112, 50), "boxwood")
	detailedDoor(R, sDoorU, 0.60, 1.12, 2.02, {
		frame = CHARCOAL,
		leaf = CHARCOAL,
		glazed = true,
		transom = false,
		steps = 0,
		lampSide = -1,
		mat = true,
	})
	-- [간판 8] 남측 출입문 "별궁 등갈비" 표지 + 남측 주소판
	Dress.sign(R, sDoorU, 2.26, 0.11, 0.92, 0.24, SIGN_NAVY, {
		{ text = "별궁 등갈비", color = WHITE, sy = 0.72 },
	}, { lit = false })
	addressPlate(R, sDoorU - 0.88, 2.18, "27")

	-- 서남 1층 흰 철골 차양(w=0..1.32, 강남10길 30 회피) + 남측 창·실외기·CCTV
	local swCarU = rHouseU0 + 2.35
	Dress.box(
		R,
		"SouthCarportRoof",
		swCarU,
		2.52,
		0.66,
		3.60,
		0.10,
		1.32,
		{ color = OFF_WHITE, material = METAL }
	)
	for _, pu in { swCarU - 1.65, swCarU + 1.65 } do
		Dress.box(
			R,
			"SouthCarportPost",
			pu,
			1.26,
			1.24,
			0.10,
			2.52,
			0.10,
			{ color = OFF_WHITE, material = METAL },
			true
		)
	end
	detailedWindow(R, swCarU, 1.52, 2.15, 1.28, { frame = WHITE, tint = GLASS_WARM, cols = 2 })
	acUnit(R, rHouseU0 + 4.45, 0.92, 0.04, 0.95, 1)
	downspout(R, rHouseU0 + 0.22, 0.05, wallH, 0.04, CHARCOAL)
	cctvCam(R, rHouseU0 + 5.15, 2.74, 0.05)

	-- ── 북측(L=N, 본채 구간: 공백 없이 주방 창·배기 후드·설비·실외기 채움) ──
	local lU0 = b.D / 2 - houseD
	detailedWindow(L, lU0 + 2.6, 1.68, 1.95, 1.24, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	detailedWindow(L, lU0 + 6.4, 1.68, 1.95, 1.24, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	detailedWindow(L, lU0 + 2.6, 4.02, 1.75, 1.12, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	detailedWindow(L, lU0 + 6.4, 4.02, 1.75, 1.12, { frame = WHITE, tint = GLASS_DARK, cols = 2 })
	Dress.box(
		L,
		"KitchenWallHood",
		lU0 + 4.5,
		2.62,
		0.24,
		0.62,
		0.56,
		0.44,
		{ color = STAINLESS, material = METAL }
	)
	Dress.box(
		L,
		"KitchenWallDuct",
		lU0 + 4.5,
		3.82,
		0.16,
		0.26,
		1.95,
		0.26,
		{ color = STAINLESS, material = METAL }
	)
	acUnit(L, lU0 + 4.5, 0.92, 0.04, 0.90, 1)
	downspout(L, lU0 + 0.22, 0.05, wallH, 0.04, CHARCOAL)

	-- ── 동측 후면(houseD + 0.25 .. b.D): 실측 2연동 반투명 아치 원예 온실(Hd70A3:260) ──
	local ghLen = b.D - houseD - 0.35
	local ghCenterZ = -(houseD + 0.18 + ghLen * 0.5)
	local ghW = 5.25
	local hoopPieces: { BasePart } = {}

	for idx, gx in { -2.75, 2.75 } do
		-- 반투명 폴리 측벽 + 반원통 지붕 아치
		local ghWall =
			Dress.box(F, "GreenhouseBody", gx, 0.92, ghCenterZ, ghW, 1.84, ghLen, polyWall, true)
		ghWall.Transparency = 0.38
		local arch =
			Dress.box(F, "GreenhouseArch", gx, 1.84, ghCenterZ, ghLen, ghW * 0.82, ghW, polyWall)
		arch.Shape = Enum.PartType.Cylinder
		arch.CFrame = F.cf
			* CFrame.new(V(gx, 1.84, ghCenterZ) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		arch.Transparency = 0.44

		-- 아연 파이프 가로 도리(purlin) + 세로 기둥 + 지붕 아치 프레임(용접 합체)
		for _, dz in { -ghLen * 0.44, -ghLen * 0.15, ghLen * 0.15, ghLen * 0.44 } do
			local zAt = ghCenterZ + dz
			table.insert(
				hoopPieces,
				Dress.box(
					F,
					"HoopPostL",
					gx - ghW / 2 + 0.04,
					0.92,
					zAt,
					0.06,
					1.84,
					0.06,
					pipeGalv
				)
			)
			table.insert(
				hoopPieces,
				Dress.box(
					F,
					"HoopPostR",
					gx + ghW / 2 - 0.04,
					0.92,
					zAt,
					0.06,
					1.84,
					0.06,
					pipeGalv
				)
			)
			-- 5분절 아치 뼈대
			for seg = 0, 4 do
				local a0 = math.pi * seg / 5
				local a1 = math.pi * (seg + 1) / 5
				local am = (a0 + a1) / 2
				local rX = ghW * 0.49
				local rY = ghW * 0.40
				local px = gx - math.cos(am) * rX
				local py = 1.84 + math.sin(am) * rY
				local segL = math.sqrt(
					((math.cos(a1) - math.cos(a0)) * rX) ^ 2
						+ ((math.sin(a1) - math.sin(a0)) * rY) ^ 2
				)
				local p = Dress.box(F, "HoopSeg", px, py, zAt, segL + 0.04, 0.055, 0.055, pipeGalv)
				p.CFrame = F.cf
					* CFrame.new(V(px, py, zAt) * SPM)
					* CFrame.Angles(
						0,
						0,
						math.atan2(
							(math.sin(a1) - math.sin(a0)) * rY,
							-(math.cos(a1) - math.cos(a0)) * rX
						)
					)
				table.insert(hoopPieces, p)
			end
		end
		-- 길이방향 펄린 3줄(좌·정점·우)
		table.insert(
			hoopPieces,
			Dress.box(
				F,
				"PurlinTop",
				gx,
				1.84 + ghW * 0.40,
				ghCenterZ,
				0.055,
				0.055,
				ghLen,
				pipeGalv
			)
		)
		table.insert(
			hoopPieces,
			Dress.box(
				F,
				"PurlinL",
				gx - ghW * 0.36,
				1.84 + ghW * 0.26,
				ghCenterZ,
				0.05,
				0.05,
				ghLen,
				pipeGalv
			)
		)
		table.insert(
			hoopPieces,
			Dress.box(
				F,
				"PurlinR",
				gx + ghW * 0.36,
				1.84 + ghW * 0.26,
				ghCenterZ,
				0.05,
				0.05,
				ghLen,
				pipeGalv
			)
		)

		-- 내부 목재 육묘 벤치 + 화분/실사 식생(반투명 비닐 너머 실물 원예 묘상 재현)
		for _, bx in { gx - 1.35, gx + 1.35 } do
			Dress.box(F, "PropBench", bx, 0.78, ghCenterZ, 1.25, 0.08, ghLen - 0.9, woodBench)
			Dress.box(
				F,
				"PropBenchLegF",
				bx,
				0.38,
				ghCenterZ + ghLen * 0.34,
				1.12,
				0.76,
				0.08,
				pipeGalv
			)
			Dress.box(
				F,
				"PropBenchLegB",
				bx,
				0.38,
				ghCenterZ - ghLen * 0.34,
				1.12,
				0.76,
				0.08,
				pipeGalv
			)
			bedShrub(
				F,
				bx,
				0.82,
				ghCenterZ + 1.1,
				V(1.05, 0.48, 1.45),
				if idx == 1 then rgb(66, 114, 52) else rgb(78, 124, 58),
				"boxwood"
			)
			bedShrub(
				F,
				bx,
				0.82,
				ghCenterZ - 1.1,
				V(1.05, 0.46, 1.45),
				rgb(58, 104, 48),
				"pot_plant"
			)
		end
	end
	-- 중앙 2연동 곡부 물받이 홈통
	table.insert(
		hoopPieces,
		Dress.box(F, "ValleyGutter", 0, 1.86, ghCenterZ, 0.24, 0.14, ghLen + 0.12, pipeGalv)
	)
	local hoopsMesh = Dress.weld(hoopPieces, "GreenhouseHoop", pipeGalv)
	hoopsMesh.CanCollide = false
	hoopsMesh.Parent = F.parent

	-- 온실 동측 끝면 용접 프레임 + 출입문 + 환풍기
	weldedBars(B, "GreenhouseEndFrame", 0, 0, 0.05, b.W * 0.94, 1.84, 8, 3, pipeGalv)
	Dress.box(
		B,
		"GreenhouseDoor",
		-2.75,
		0.92,
		0.09,
		1.12,
		1.82,
		0.06,
		{ color = rgb(196, 206, 212), material = SMOOTH }
	)
	Dress.box(B, "GreenhouseDoorBar", -2.75, 0.92, 0.13, 1.06, 0.06, 0.04, pipeGalv)
	Dress.box(
		B,
		"GreenhouseFan",
		2.75,
		1.32,
		0.09,
		0.62,
		0.62,
		0.10,
		{ color = CHARCOAL, material = METAL }
	)
end

-- =============================================================================
-- 4) 강남9길 36-19 (vw-039-013792, W=15.4 D=12.0 1F, F=NW 지르메길 / R=SW / L=NE / B=SE)
-- 거리뷰 btvk7JMA:124, AQ9gGKav:227, W9uRUkd-:127, X8RvemVP:125:
--   * 단층 크림 가로 랩사이딩 전원주택 + 적갈 벽돌 기단 + 암회색 골강판 박공 지붕 + 지붕 환기구
--   * 정면(F) 목재/금속 현관 포치 캐노피 + 2단 데크 + 용접 핸드레일 + 빨간 농촌 우체통 + LP가스 캐비닛
--   * 외곽 돌출 <= 0.78m 엄수(yard_095·yard_125 완전 비침범): 소형 창고 + 사다리 + 농업 차광막
-- =============================================================================
Gangnam9["강남9길 36-19"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 3.85
	local rise = 1.92

	local sidingCream: Dress.Look = { color = rgb(232, 228, 220), family = "dryvit" }
	local seamLook: Dress.Look = { color = rgb(202, 198, 190), family = "dryvit" }
	local brickPlinth: Dress.Look = { color = rgb(124, 88, 72), family = "brick_red" }
	local waterTable: Dress.Look = { color = rgb(166, 162, 156), family = "granite_panel" }
	local roofMetal: Dress.Look = { color = rgb(62, 68, 76), family = "roof_metal" }
	local darkTrim: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local whiteTrim: Dress.Look = { color = OFF_WHITE, material = METAL }
	local timberLook: Dress.Look = { color = rgb(118, 84, 58), family = "wood_slat" }
	local shedOlive: Dress.Look = { color = rgb(156, 154, 138), family = "metal_panel" }
	local shadeCloth: Dress.Look = { color = rgb(44, 62, 48), material = FABRIC }
	local darkFrame = rgb(48, 52, 58)

	-- 본체 매스 + 4면 벽돌 기단 + 물끊기 띠 + 용접 가로 랩사이딩 줄눈 + 코너 트림
	Dress.mass(F, "HouseCore", -h, h, 0, wallH, 0, b.D, sidingCream)
	for _, face in { F, B, R, L } do
		Dress.box(face, "Plinth", 0, 0.30, 0.045, face.width + 0.06, 0.60, 0.09, brickPlinth)
		Dress.box(face, "WaterTable", 0, 0.62, 0.065, face.width + 0.10, 0.05, 0.13, waterTable)
		weldedSeams(
			face,
			"SidingSeams",
			-face.width / 2 + 0.16,
			face.width / 2 - 0.16,
			0.72,
			wallH - 0.12,
			0.38,
			0.018,
			0.02,
			seamLook
		)
		for _, s in { -1, 1 } do
			Dress.box(
				face,
				"CornerTrim",
				s * (face.width / 2 - 0.07),
				wallH / 2 + 0.25,
				0.03,
				0.14,
				wallH - 0.55,
				0.06,
				whiteTrim
			)
		end
	end

	-- 박공 지붕(R=SW, L=NE 삼각 박공 + 암회색 금속 골강판 지붕 + 용마루 + 백색 박공 마감 + 처마 홈통 + 회전식 벤트)
	Dress.gable(R, "GableR", wallH, b.D, rise, 0.24, sidingCream)
	Dress.gable(L, "GableL", wallH, b.D, rise, 0.24, sidingCream)
	Dress.pitched(R, b.D, b.W, wallH, rise, 0.28, roofMetal, 1.8)
	Dress.box(F, "RoofRidge", 0, wallH + rise + 0.14, -b.D / 2, b.W + 0.62, 0.16, 0.26, darkTrim)
	Dress.box(F, "EaveGutterF", 0, wallH - 0.02, 0.24, b.W + 0.56, 0.11, 0.12, whiteTrim)
	Dress.box(B, "EaveGutterB", 0, wallH - 0.02, 0.24, b.W + 0.56, 0.11, 0.12, whiteTrim)
	-- 좌우 박공 환기 루버 + 지붕 회전식 스텐 벤트 카울
	Dress.box(R, "GableLouverR", 0, wallH + rise * 0.48, 0.05, 0.86, 0.48, 0.06, darkTrim)
	Dress.box(L, "GableLouverL", 0, wallH + rise * 0.48, 0.05, 0.86, 0.48, 0.06, darkTrim)
	local cowl =
		Dress.box(F, "RoofVentCowl", 2.6, wallH + rise * 0.72, -b.D * 0.35, 0.48, 0.38, 0.38, {
			color = STAINLESS,
			material = METAL,
			reflect = 0.24,
		})
	cowl.Shape = Enum.PartType.Cylinder
	cowl.CFrame = F.cf
		* CFrame.new(V(2.6, wallH + rise * 0.72, -b.D * 0.35) * SPM)
		* CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(F, "RoofVentBase", 2.6, wallH + rise * 0.58, -b.D * 0.35, 0.42, 0.26, 0.42, darkTrim)

	-- ── 정면(F=NW, 지르메길 진입로 방향: 돌출 <= 0.82m) ──
	local pDoorU = -2.65
	detailedDoor(F, pDoorU, 0.30, 1.18, 2.16, {
		frame = darkFrame,
		leaf = rgb(104, 74, 52),
		leafMat = WOOD,
		transom = true,
		steps = 2,
		stepW = 3.10,
		stepDepth = 0.80,
		lampSide = 1,
		intercom = true,
	})
	-- 현관 옆 좁은 사이드라이트 유리창
	detailedWindow(
		F,
		pDoorU + 0.92,
		1.44,
		0.42,
		1.76,
		{ frame = darkFrame, tint = GLASS_BLUE, cols = 1, stain = false }
	)
	-- 목재 천장/금속 지붕 현관 포치 캐노피 + 기둥 2본 + 용접 핸드레일(PorchHandrail)
	local porchCan =
		Dress.box(F, "PorchCanopy", pDoorU + 0.22, 2.74, 0.42, 3.20, 0.11, 0.84, roofMetal)
	porchCan.CFrame *= CFrame.Angles(math.rad(6), 0, 0)
	Dress.box(F, "PorchSoffit", pDoorU + 0.22, 2.66, 0.40, 3.06, 0.05, 0.76, timberLook)
	for _, pu in { pDoorU - 1.28, pDoorU + 1.72 } do
		Dress.box(F, "PorchPost", pu, 1.46, 0.76, 0.11, 2.38, 0.11, timberLook, true)
	end
	weldedBars(F, "PorchHandrail", pDoorU + 1.15, 0.32, 0.76, 1.10, 0.74, 5, 2, darkTrim)
	-- 정면 3개 와이드 창호(화강석 창대 + 린텔 + 빗물 얼룩)
	detailedWindow(F, 1.35, 1.78, 2.85, 1.46, { frame = darkFrame, tint = GLASS_BLUE, cols = 3 })
	detailedWindow(F, 5.15, 1.78, 2.25, 1.46, { frame = darkFrame, tint = GLASS_BLUE, cols = 2 })
	detailedWindow(F, -5.65, 1.76, 1.85, 1.32, { frame = darkFrame, tint = GLASS_DARK, cols = 2 })
	weldedBars(
		F,
		"SecurityGrilleF1",
		-5.65,
		1.10,
		0.12,
		1.82,
		1.32,
		6,
		2,
		{ color = CHARCOAL, material = METAL }
	)

	-- 파란 건물번호판 "강남9길 36-19" + 농촌 빨간 우체통 + 현관 목재 벤치
	addressPlate(F, pDoorU - 1.56, 2.08, "36-19")
	Dress.box(F, "RuralMailboxPost", pDoorU - 1.78, 0.56, 0.62, 0.06, 1.12, 0.06, darkTrim, true)
	mailbox(F, pDoorU - 1.78, 1.24, 0.54, CRIMSON, "36-19")
	-- 목재 현관 벤치
	Dress.box(F, "PorchBenchTop", 1.35, 0.44, 0.46, 1.50, 0.06, 0.42, timberLook, true)
	for _, s in { -0.58, 0.58 } do
		Dress.box(F, "PorchBenchLeg", 1.35 + s, 0.22, 0.46, 0.07, 0.44, 0.38, darkTrim)
	end
	-- 설비: 실외기 + 전기/통신함 + LP가스통 보관 캐비닛(전화번호/상표 없음!) + 황색 가스관 + 선홈통 2기
	acUnit(F, 6.72, 0.92, 0.04, 0.85, 1)
	utilityCluster(F, -4.15, 2.75, 0.03)
	-- 개방형 환기 LP가스통 보관함(양측·상판 프레임 + 내부 회색 가스통 2기 노출, 전화번호·상표 0건)
	local cageLook: Dress.Look = { color = rgb(164, 168, 172), material = METAL }
	Dress.box(F, "LPGasRoof", -7.08, 1.38, 0.34, 0.96, 0.07, 0.64, cageLook, true)
	Dress.box(F, "LPGasSideL", -7.52, 0.70, 0.34, 0.06, 1.34, 0.60, cageLook, true)
	Dress.box(F, "LPGasSideR", -6.64, 0.70, 0.34, 0.06, 1.34, 0.60, cageLook, true)
	Dress.box(F, "LPGasBar", -7.08, 0.76, 0.62, 0.88, 0.05, 0.05, cageLook)
	for _, gu in { -7.28, -6.88 } do
		local cyl = Dress.box(
			F,
			"LPGasTank",
			gu,
			0.56,
			0.34,
			0.96,
			0.30,
			0.30,
			{ color = rgb(144, 152, 158), material = METAL }
		)
		cyl.Shape = Enum.PartType.Cylinder
		cyl.CFrame = F.cf * CFrame.new(V(gu, 0.56, 0.34) * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		Dress.box(F, "LPGasValve", gu, 1.10, 0.34, 0.14, 0.14, 0.14, darkTrim)
	end
	downspout(F, -h + 0.16, 0.05, wallH, 0.04, whiteTrim.color)
	downspout(F, h - 0.16, 0.05, wallH, 0.04, whiteTrim.color)
	-- 정면 화분 식생(MeshTemplates.placeShrub)
	pottedShrub(
		F,
		-0.45,
		0,
		0.56,
		0.44,
		0.36,
		V(0.68, 0.66, 0.64),
		rgb(146, 92, 68),
		rgb(64, 110, 48),
		"boxwood"
	)
	pottedShrub(
		F,
		3.32,
		0,
		0.52,
		0.42,
		0.34,
		V(0.62, 0.64, 0.60),
		rgb(138, 86, 64),
		rgb(78, 122, 54),
		"pot_plant"
	)
	pottedShrub(
		F,
		3.92,
		0,
		0.52,
		0.36,
		0.30,
		V(0.52, 0.54, 0.52),
		rgb(96, 86, 78),
		rgb(60, 102, 46),
		"boxwood"
	)

	-- ── 후면(B=SE, 돌출 <= 0.76m 엄수: yard_095·yard_125 완전 비침범) ──
	detailedWindow(B, -3.55, 1.76, 2.45, 1.38, { frame = darkFrame, tint = GLASS_DARK, cols = 2 })
	detailedWindow(B, 3.25, 1.76, 2.45, 1.38, { frame = darkFrame, tint = GLASS_DARK, cols = 2 })
	detailedDoor(B, 0.15, 0.22, 0.96, 2.04, {
		frame = darkFrame,
		leaf = rgb(142, 146, 150),
		leafMat = METAL,
		transom = false,
		steps = 1,
		stepDepth = 0.48,
		lampSide = -1,
		mat = false,
	})
	-- 후면 소형 농업 차광막 처마(w=0..0.74) + 모종 화분
	local shade = Dress.box(B, "FarmShadeRoof", -3.55, 2.66, 0.38, 3.60, 0.06, 0.74, shadeCloth)
	shade.CFrame *= CFrame.Angles(math.rad(10), 0, 0)
	for _, pu in { -5.25, -1.85 } do
		Dress.box(
			B,
			"ShadePost",
			pu,
			1.30,
			0.70,
			0.07,
			2.60,
			0.07,
			{ color = GALV, material = METAL }
		)
	end
	pottedShrub(
		B,
		-4.45,
		0,
		0.44,
		0.42,
		0.34,
		V(0.64, 0.58, 0.58),
		rgb(92, 82, 74),
		rgb(64, 108, 48),
		"boxwood"
	)
	pottedShrub(
		B,
		-2.65,
		0,
		0.44,
		0.42,
		0.34,
		V(0.64, 0.58, 0.58),
		rgb(138, 88, 66),
		rgb(74, 118, 54),
		"pot_plant"
	)
	acUnit(B, 5.75, 0.92, 0.04, 0.85, -1)
	downspout(B, -h + 0.16, 0.05, wallH, 0.04, whiteTrim.color)
	downspout(B, h - 0.16, 0.05, wallH, 0.04, whiteTrim.color)

	-- ── 측면(R=SW, L=NE, 돌출 <= 0.76m 엄수) ──
	detailedWindow(R, 1.25, 1.76, 2.55, 1.38, { frame = darkFrame, tint = GLASS_DARK, cols = 2 })
	-- 남서측 소형 조립식 농기구 창고(깊이 0.72m 밀착) + 기대 세운 목재 사다리 + 농자재 상자
	Dress.box(R, "PrefabShed", -3.45, 1.08, 0.38, 2.15, 2.16, 0.72, shedOlive, true)
	Dress.box(R, "PrefabShedRoof", -3.45, 2.20, 0.40, 2.28, 0.08, 0.80, roofMetal)
	Dress.box(
		R,
		"PrefabShedDoor",
		-3.45,
		0.98,
		0.75,
		0.86,
		1.82,
		0.04,
		{ color = rgb(174, 178, 180), material = METAL }
	)
	Dress.box(R, "ShedHandle", -3.12, 0.98, 0.78, 0.05, 0.18, 0.04, darkTrim)
	-- 기대 세운 목재 사다리(용접 1파트)
	local ladPieces: { BasePart } = {}
	for _, s in { -0.22, 0.22 } do
		table.insert(
			ladPieces,
			Dress.box(R, "LadRail", -1.45 + s, 1.15, 0.24, 0.05, 2.30, 0.05, timberLook)
		)
	end
	for k = 0, 5 do
		table.insert(
			ladPieces,
			Dress.box(R, "LadRung", -1.45, 0.32 + k * 0.34, 0.24, 0.44, 0.04, 0.04, timberLook)
		)
	end
	local ladder = Dress.weld(ladPieces, "WoodLadder", timberLook)
	ladder.CanCollide = false
	ladder.CFrame *= CFrame.Angles(math.rad(-10), 0, 0)
	ladder.Parent = R.parent
	for k = 0, 1 do
		Dress.box(R, "FarmCrate", 3.45, 0.18 + k * 0.34, 0.42, 0.56, 0.32, 0.40, {
			color = if k == 0 then rgb(56, 108, 68) else rgb(212, 162, 46),
			material = SMOOTH,
		})
	end

	detailedWindow(L, -1.65, 1.76, 2.55, 1.38, { frame = darkFrame, tint = GLASS_DARK, cols = 2 })
	detailedWindow(L, 2.45, 1.76, 1.95, 1.32, { frame = darkFrame, tint = GLASS_DARK, cols = 2 })
	Dress.box(
		L,
		"SideVentCap",
		0.35,
		2.52,
		0.07,
		0.22,
		0.22,
		0.12,
		{ color = STAINLESS, material = METAL }
	)
	Dress.box(
		L,
		"OutdoorTap",
		4.25,
		0.72,
		0.08,
		0.10,
		0.44,
		0.12,
		{ color = GALV, material = METAL }
	)
end

return Gangnam9
