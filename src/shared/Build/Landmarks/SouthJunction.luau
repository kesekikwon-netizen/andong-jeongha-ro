--!strict
-- 강남1길 남쪽 교차로 상가 6동 (95·96·101·105·107번지, 화성드림파크 2층 상가동 — Section J + EXPERT_FACADE 정밀 감사·업그레이드).
-- 근거: 네이버 거리뷰 + Level-L 2048px 크롭 (2026-12-27 열람)
--   8_KJij7FoS6VvEVm-OBGMg · VHmreWk2n-4mZaZFNnBRSA · YpFy0lS5SA0POpqAMa-hCA ·
--   VFHgdHq7ZKxkpiE1OARr9A · XlbOlouBqH0pfSMcaxCt6w · 4noeitrhWmtMGwLDtc4ICg ·
--   1itg-Lu9QIDWj8Wur2FBXA · 4f73uObjbSZLKrK5d6wlVg · rSYwnBn6oBEenLETqx_E3g ·
--   jYCAUbCZqE4JOFJtQ8XvPg · Y0DghZSOqMaqgMqgLZkCgg · bSt5dO_vJSHGdJoMSRlaLQ ·
--   9y0LjhqMmTFCdVMvuX6Liw.
-- 원칙:
--   - integ/scene1 d84a1fb 에서 granite_panel 이 600mm 줄눈을 자동 렌더하므로 granite_panel 벽면에는 수동 줄눈(grid)을 넣지 않는다.
--   - 전화번호·인물·차량번호·URL·상표 도안·구형 관목·Enum.Material.LeafyGrass/Glass 직접 사용은 0건.
--   - F2 빨래줄 오부착 방지를 위해 상가/옥상 난간에 "BalconyRail" 이름을 쓰지 않으며,
--     모든 RichText 의 '&' 는 '&amp;' 로 이스케이프한다.
--   - 95·96·105·107·화성드림파크의 1층 walkable ShopFloor 출입문은 clearDoorAisle 로 100% 통행 가능하게 보존한다.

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
local NEON = Enum.Material.Neon
local WARM_BULB = rgb(255, 224, 168)

local South = {}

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

local function clearDoorAisle(model: Model, face: Dress.Face, doorU: number)
	for _, d in model:GetDescendants() do
		if d:IsDescendantOf(face.parent) or not d:IsA("BasePart") then
			continue
		end
		local parent = d.Parent
		if
			parent and (parent.Name == "DetailProps" or parent:FindFirstChildOfClass("Humanoid"))
		then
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

-- ── EXPERT_FACADE / Section J 공용 정밀 디테일 헬퍼 ───────────────────────────

-- 1) 용접 철제 난간(1파트, "BalconyRail" 명칭 미사용)
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v0: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	horiz: boolean?
)
	local pieces: { BasePart } = {}
	local function addP(pu: number, pv: number, su: number, sv: number)
		table.insert(pieces, Dress.box(f, "RailBar", pu, pv, w, su, sv, 0.04, look))
	end
	if horiz then
		local rows = math.max(3, bars)
		for i = 0, rows - 1 do
			addP(u, v0 + 0.06 + (height - 0.12) * i / (rows - 1), width, 0.045)
		end
		local posts = math.max(2, math.floor(width / 1.4))
		for i = 0, posts do
			addP(u - width * 0.5 + width * i / posts, v0 + height * 0.5, 0.05, height)
		end
	else
		addP(u, v0 + 0.04, width, 0.04)
		addP(u, v0 + height - 0.03, width, 0.045)
		local n = math.max(3, bars)
		for i = 0, n do
			addP(u - width * 0.5 + width * i / n, v0 + height * 0.5, 0.028, height)
		end
	end
	local ok, rail = pcall(Dress.weld, pieces, name, look)
	if ok and rail then
		rail.CanCollide = false
		rail.Parent = f.parent
	else
		for _, p in pieces do
			if p.Parent then
				p:Destroy()
			end
		end
		Dress.box(f, name, u, v0 + height - 0.03, w, width, 0.05, 0.05, look)
	end
end

-- 2) 용접 금속·타일·벽돌 줄눈(granite_panel 에는 절대 사용하지 않음!)
local function weldedSeams(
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
		local u = u0
		while u <= u1 + 0.01 do
			table.insert(
				pieces,
				Dress.box(f, "Seam", u, (v0 + v1) * 0.5, w, 0.035, v1 - v0, 0.04, look)
			)
			u += step
		end
	else
		local v = v0
		while v <= v1 + 0.01 do
			table.insert(
				pieces,
				Dress.box(f, "Seam", (u0 + u1) * 0.5, v, w, u1 - u0, 0.022, 0.016, look)
			)
			v += step
		end
	end
	if #pieces >= 2 then
		local ok, u = pcall(Dress.weld, pieces, name, look)
		if ok and u then
			u.CanCollide = false
			u.CastShadow = false
			u.Parent = f.parent
		end
	end
end

-- 3) 내곽-42급 입체 창호(외틀 + 반사유리 + 멀리언/가로살 + 석재 창대석 + 창대 아래 빗물 얼룩 + 선택 인방)
local function richWindow(
	f: Dress.Face,
	u: number,
	v: number,
	w: number,
	h: number,
	frameCol: Color3,
	tint: Color3,
	opts: {
		cols: number?,
		rows: number?,
		wOff: number?,
		sillCol: Color3?,
		lintelCol: Color3?,
	}?
)
	local o = opts or {}
	local z = o.wOff or 0.04
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	Dress.box(f, "WinFrame", u, v, z, w + 0.12, h + 0.12, 0.09, frLook)
	Dress.box(f, "WindowGlass", u, v, z + 0.04, w, h, 0.025, { color = tint, reflect = 0.20 })
	local cols = o.cols or 2
	for i = 1, cols - 1 do
		Dress.box(f, "WinMullion", u - w / 2 + w * i / cols, v, z + 0.052, 0.05, h, 0.038, frLook)
	end
	local rows = o.rows or 1
	for j = 1, rows - 1 do
		Dress.box(f, "WinTransom", u, v - h / 2 + h * j / rows, z + 0.052, w, 0.05, 0.038, frLook)
	end
	Dress.box(
		f,
		"WinSill",
		u,
		v - h / 2 - 0.09,
		z + 0.05,
		w + 0.22,
		0.08,
		0.17,
		{ color = o.sillCol or rgb(174, 174, 178), family = "granite_panel" }
	)
	local stain = Dress.box(
		f,
		"WinStain",
		u,
		v - h / 2 - 0.20,
		z - 0.02,
		w + 0.12,
		0.15,
		0.012,
		{ color = rgb(92, 90, 88), material = Enum.Material.Concrete }
	)
	stain.Transparency = 0.58
	stain.CastShadow = false
	if o.lintelCol then
		Dress.box(
			f,
			"WinLintel",
			u,
			v + h / 2 + 0.09,
			z + 0.03,
			w + 0.20,
			0.08,
			0.12,
			{ color = o.lintelCol, family = "granite_panel" }
		)
	end
end

-- 4) 가게 유리창(어두운/알루미늄 틀 + 가로 인방 + 하단 기단)
local function glazing(
	f: Dress.Face,
	u0: number,
	u1: number,
	v1: number,
	n: number,
	frame: Color3,
	tint: Color3,
	solid: boolean?
)
	local mid, w = (u0 + u1) / 2, u1 - u0
	if w <= 0.15 then
		return
	end
	if solid then
		Dress.box(
			f,
			"ShopGlass",
			mid,
			v1 / 2 + 0.05,
			0.16,
			w,
			v1 - 0.1,
			0.03,
			{ color = tint, reflect = 0.14 }
		)
	else
		Dress.pane(f, mid, v1 / 2 + 0.05, w, v1 - 0.1, tint, 0.44)
	end
	local look: Dress.Look = { color = frame, material = METAL }
	for i = 0, n do
		Dress.box(f, "ShopMullion", u0 + w * i / n, v1 / 2 + 0.05, 0.19, 0.07, v1, 0.08, look)
	end
	for _, v in { 0.12, v1 } do
		Dress.box(f, "ShopMullion", mid, v, 0.19, w, 0.07, 0.08, look)
	end
end

-- 5) 정밀 출입문(비통행 상가·계단실 입구: 문틀 + 문짝/유리 + 푸시플레이트 + 손잡이 + 도어클로저 + 매트)
local function richDoor(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	w: number,
	h: number,
	doorCol: Color3,
	frameCol: Color3,
	opts: {
		glass: boolean?,
		double: boolean?,
		handleCol: Color3?,
		noMat: boolean?,
	}?
)
	local o = opts or {}
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	local hwLook: Dress.Look = { color = o.handleCol or rgb(206, 208, 212), material = METAL }
	Dress.box(f, "DoorFrame", u, vBase + h * 0.5, wOff, w + 0.14, h + 0.10, 0.10, frLook)
	Dress.box(
		f,
		"DoorCloser",
		u + w * 0.22,
		vBase + h - 0.12,
		wOff + 0.06,
		0.26,
		0.07,
		0.06,
		hwLook
	)
	Dress.box(
		f,
		"DoorThreshold",
		u,
		vBase + 0.03,
		wOff + 0.06,
		w + 0.18,
		0.06,
		0.18,
		{ color = rgb(138, 138, 140), family = "granite_panel" }
	)
	if o.glass then
		Dress.box(
			f,
			"DoorGlass",
			u,
			vBase + h * 0.5 + 0.04,
			wOff + 0.045,
			w - 0.12,
			h - 0.18,
			0.03,
			{ color = doorCol, reflect = 0.22 }
		)
		Dress.box(f, "DoorTransom", u, vBase + h * 0.78, wOff + 0.06, w - 0.06, 0.06, 0.04, frLook)
		Dress.box(f, "DoorKickPlate", u, vBase + 0.14, wOff + 0.06, w - 0.08, 0.22, 0.025, hwLook)
	else
		Dress.box(
			f,
			"DoorLeaf",
			u,
			vBase + h * 0.5,
			wOff + 0.04,
			w - 0.06,
			h - 0.06,
			0.05,
			{ color = doorCol, material = METAL }
		)
		Dress.box(f, "DoorKickPlate", u, vBase + 0.13, wOff + 0.07, w - 0.14, 0.20, 0.015, hwLook)
	end
	if o.double then
		Dress.box(f, "DoorCenterBar", u, vBase + h * 0.5, wOff + 0.06, 0.06, h - 0.08, 0.04, frLook)
		for _, du in { -0.11, 0.11 } do
			Dress.box(
				f,
				"DoorPushPlate",
				u + du * 1.8,
				vBase + 1.04,
				wOff + 0.065,
				0.10,
				0.34,
				0.015,
				hwLook
			)
			Dress.box(f, "DoorHandle", u + du, vBase + 1.04, wOff + 0.09, 0.035, 0.72, 0.05, hwLook)
		end
	else
		Dress.box(
			f,
			"DoorPushPlate",
			u + w * 0.30,
			vBase + 1.02,
			wOff + 0.072,
			0.11,
			0.32,
			0.015,
			hwLook
		)
		Dress.box(
			f,
			"DoorHandle",
			u + w * 0.34,
			vBase + 1.02,
			wOff + 0.095,
			0.035,
			0.36,
			0.05,
			hwLook
		)
	end
	if not o.noMat then
		Dress.box(f, "DoorMat", u, vBase + 0.012, wOff + 0.36, math.min(w, 1.18), 0.02, 0.52, {
			color = rgb(58, 58, 56),
			material = Enum.Material.Fabric,
		})
	end
end

-- 6) 통행 가능한 1층 ShopFloor 출입문 외곽 프레임·매트·셔터박스(개구부 완전 개방, CanCollide=false!)
local function shopDoorTrim(
	f: Dress.Face,
	doorU: number,
	frameCol: Color3,
	matCol: Color3?,
	hasShutterBox: boolean?
)
	local frLook: Dress.Look = { color = frameCol, material = METAL }
	for _, s in { -1, 1 } do
		Dress.box(f, "ShopDoorJamb", doorU + s * 0.98, 1.24, 0.19, 0.08, 2.48, 0.10, frLook)
	end
	Dress.box(f, "ShopDoorHeader", doorU, 2.50, 0.19, 2.04, 0.09, 0.10, frLook)
	Dress.box(f, "ShopDoorMat", doorU, 0.014, 0.42, 1.22, 0.02, 0.58, {
		color = matCol or rgb(52, 56, 54),
		material = Enum.Material.Fabric,
	})
	if hasShutterBox then
		Dress.box(f, "RollerShutterBox", doorU, 2.68, 0.22, 2.24, 0.26, 0.24, {
			color = frameCol:Lerp(rgb(130, 134, 138), 0.35),
			material = METAL,
		})
	end
end

-- 7) 두꺼운 케이스 간판 + 선택 조명등
local function board(
	f: Dress.Face,
	u: number,
	v: number,
	sw: number,
	sh: number,
	color: Color3,
	labels: { Dress.Label },
	opts: { lit: boolean?, lamps: number?, frameCol: Color3? }?
)
	local o = opts or {}
	local caseCol = o.frameCol or color:Lerp(rgb(120, 122, 126), 0.35)
	Dress.box(f, "SignCase", u, v, 0.26, sw + 0.10, sh + 0.10, 0.22, {
		color = caseCol,
		material = METAL,
	})
	local s = Dress.sign(f, u, v, 0.38, sw, sh, color, labels, { lit = o.lit })
	if o.lamps and o.lamps > 0 then
		local armLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
		local headLook: Dress.Look = { color = rgb(232, 234, 232), material = METAL }
		local u0, u1 = u - sw * 0.42, u + sw * 0.42
		for i = 0, o.lamps - 1 do
			local lu = if o.lamps == 1 then u else u0 + (u1 - u0) * i / (o.lamps - 1)
			Dress.box(f, "SignLampArm", lu, v + sh * 0.5 + 0.12, 0.38, 0.03, 0.03, 0.48, armLook)
			Dress.box(f, "SignLampHead", lu, v + sh * 0.5 + 0.10, 0.62, 0.22, 0.07, 0.14, headLook)
		end
	end
	return s
end

-- 8) 갈비뼈 프레임이 있는 차양(EXPERT_FACADE: awning with ribs)
local function ribbedAwning(
	f: Dress.Face,
	u: number,
	v: number,
	su: number,
	out: number,
	drop: number,
	color: Color3
)
	Dress.awning(f, u, v, su, out, drop, color)
	local ribLook: Dress.Look = { color = rgb(50, 54, 60), material = METAL }
	Dress.box(f, "AwningLedger", u, v + 0.02, 0.04, su + 0.06, 0.06, 0.06, ribLook)
	local nRibs = math.max(3, math.floor(su / 1.15) + 1)
	local len = math.sqrt(out * out + drop * drop)
	for i = 0, nRibs - 1 do
		local ru = u - su * 0.48 + su * 0.96 * i / (nRibs - 1)
		local rib = Dress.box(
			f,
			"AwningRib",
			ru,
			v - drop * 0.5 - 0.03,
			out * 0.5,
			0.035,
			0.04,
			len,
			ribLook
		)
		rib.CFrame = f.cf
			* CFrame.new(V(ru, v - drop * 0.5 - 0.03, out * 0.5) * SPM)
			* CFrame.Angles(math.atan2(drop, out), 0, 0)
	end
end

-- 9) 실외기 + 팬 그릴·허브 + 벽 브라켓 + 보온 배관 + 드레인 호스
local function acUnitAssembly(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	onBracket: boolean?
)
	local bodyLook: Dress.Look = { color = rgb(228, 230, 228), material = METAL }
	local grilleLook: Dress.Look = { color = rgb(52, 56, 62), material = METAL }
	local pipeLook: Dress.Look =
		{ color = rgb(198, 198, 194), material = Enum.Material.SmoothPlastic }
	local hoseLook: Dress.Look = { color = rgb(58, 62, 68), material = Enum.Material.Rubber }
	local z = wOff + 0.17
	Dress.box(f, "ACUnit", u, vBase + 0.30, z, 0.78, 0.58, 0.32, bodyLook)
	Dress.box(f, "ACGrille", u - 0.12, vBase + 0.30, z + 0.165, 0.40, 0.40, 0.02, grilleLook)
	Dress.box(f, "ACFanHub", u - 0.12, vBase + 0.30, z + 0.178, 0.12, 0.12, 0.015, bodyLook)
	Dress.box(f, "ACPipe", u + 0.44, vBase + 0.46, wOff + 0.06, 0.07, 0.64, 0.07, pipeLook)
	Dress.box(f, "ACHose", u + 0.44, vBase + 0.18, wOff + 0.14, 0.05, 0.05, 0.22, hoseLook)
	Dress.box(f, "ACWallSleeve", u + 0.44, vBase + 0.78, wOff + 0.04, 0.12, 0.12, 0.06, pipeLook)
	if onBracket then
		local steel: Dress.Look = { color = rgb(88, 92, 98), material = METAL }
		for _, du in { -0.28, 0.28 } do
			Dress.box(f, "ACBracket", u + du, vBase - 0.02, wOff + 0.16, 0.05, 0.05, 0.34, steel)
			Dress.box(
				f,
				"ACBracketWall",
				u + du,
				vBase - 0.14,
				wOff + 0.03,
				0.05,
				0.26,
				0.05,
				steel
			)
		end
	end
end

-- 10) 외벽 선홈통 + 노란 도시가스 배관 + 계량기함 + 통신 단자함(CableBox) + 클램프
local function utilityStack(f: Dress.Face, u: number, v0: number, v1: number, wOff: number)
	local pvc: Dress.Look = { color = rgb(172, 176, 180), material = METAL }
	local gas: Dress.Look = { color = rgb(218, 194, 72), material = METAL }
	local boxLook: Dress.Look = { color = rgb(206, 208, 210), material = METAL }
	local z = wOff + 0.05
	local midV = (v0 + v1) * 0.5
	local len = math.max(1.0, v1 - v0)
	local dp = Dress.box(f, "Downspout", u, midV, z, len, 0.09, 0.09, pvc)
	dp.Shape = Enum.PartType.Cylinder
	dp.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(f, "GasRiser", u + 0.18, math.min(v1 - 0.8, midV), z, 0.04, len * 0.85, 0.04, gas)
	Dress.box(f, "GasMeter", u + 0.22, v0 + 1.42, z + 0.05, 0.22, 0.28, 0.15, boxLook)
	Dress.box(f, "GasMeterDial", u + 0.22, v0 + 1.44, z + 0.13, 0.12, 0.08, 0.02, {
		color = rgb(44, 52, 58),
	})
	Dress.box(f, "CableBox", u - 0.24, v0 + 1.92, z + 0.04, 0.24, 0.30, 0.12, {
		color = rgb(222, 224, 220),
		material = METAL,
	})
	for _, cv in { v0 + 1.2, midV, v1 - 0.9 } do
		Dress.box(f, "PipeClamp", u, cv, z, 0.13, 0.04, 0.11, { color = INK, material = METAL })
	end
end

-- 11) 방범 CCTV + 스테인리스 환풍기 후드 + 벽부등 + 번호판
local function cctvCam(f: Dress.Face, u: number, v: number, wOff: number)
	local body: Dress.Look = { color = rgb(236, 238, 238), material = METAL }
	local dark: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "CCTVBase", u, v, wOff + 0.03, 0.10, 0.10, 0.05, body)
	Dress.box(f, "CCTVArm", u, v - 0.02, wOff + 0.11, 0.04, 0.04, 0.14, dark)
	Dress.box(f, "CCTVBody", u, v - 0.04, wOff + 0.22, 0.11, 0.10, 0.20, body)
	Dress.box(f, "CCTVLens", u, v - 0.05, wOff + 0.325, 0.07, 0.07, 0.02, dark)
end

local function exhaustVent(f: Dress.Face, u: number, v: number, wOff: number)
	local steel: Dress.Look = { color = rgb(192, 196, 200), material = METAL }
	Dress.box(f, "VentFlange", u, v, wOff + 0.015, 0.24, 0.24, 0.02, steel)
	local hood = Dress.box(f, "ExhaustVent", u, v, wOff + 0.05, 0.08, 0.18, 0.18, steel)
	hood.Shape = Enum.PartType.Cylinder
	hood.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
end

local function wallLantern(f: Dress.Face, u: number, v: number, wOff: number)
	local dark: Dress.Look = { color = INK, material = METAL }
	Dress.box(f, "LampArm", u, v + 0.06, wOff + 0.09, 0.06, 0.08, 0.16, dark)
	Dress.box(f, "LampHood", u, v + 0.12, wOff + 0.17, 0.18, 0.06, 0.18, dark)
	Dress.box(f, "LampGlow", u, v, wOff + 0.17, 0.12, 0.18, 0.12, {
		color = WARM_BULB,
		material = NEON,
	})
end

local function addPlate(f: Dress.Face, u: number, v: number, num: string, wOff: number?)
	Dress.sign(f, u, v, wOff or 0.16, 0.38, 0.32, rgb(26, 64, 126), {
		{ text = "강남1길", color = WHITE, y = 0.24, sy = 0.26 },
		{ text = num, color = WHITE, y = 0.66, sy = 0.56, thick = 0.02 },
	}, { lit = false })
end

-- 12) 실사 PBR 화분(MeshTemplates.placeShrub, 구형·LeafyGrass 0건!)
local function pottedPlant(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	scale: number,
	potCol: Color3,
	kind: MeshTemplates.ShrubKind?,
	tint: Color3?
)
	local pw = 0.34 * scale
	local ph = 0.32 * scale
	Dress.box(f, "PlantPot", u, vBase + ph * 0.5, wOff, pw, ph, pw, {
		color = potCol,
		material = Enum.Material.Concrete,
	})
	Dress.box(f, "PotRim", u, vBase + ph - 0.02, wOff, pw + 0.04, 0.04, pw + 0.04, {
		color = potCol,
		material = Enum.Material.Concrete,
	})
	local plantCF = f.cf * CFrame.new(V(u, vBase + ph - 0.02, wOff) * SPM)
	local posM = plantCF.Position / SPM
	local look = plantCF.LookVector
	MeshTemplates.placeShrub(f.parent, {
		positionM = posM,
		sizeM = V(0.46 * scale, 0.54 * scale, 0.46 * scale),
		yawRad = math.atan2(-look.X, -look.Z) + u * 1.3,
		kind = kind or "pot_plant",
		color = tint or rgb(72, 118, 52),
		role = "LandmarkShrub",
		name = "PotShrub",
		canCollide = false,
		castShadow = false,
		sinkM = 0.02,
	})
end

-- 13) 배달용 스쿠터(사진에 실존하는 96 bhc 모서리·화성드림파크 깻잎막회 앞 스쿠터)
local function parkedScooter(
	f: Dress.Face,
	u: number,
	vBase: number,
	wOff: number,
	bodyCol: Color3,
	hasBox: boolean?
)
	local tire: Dress.Look = { color = rgb(28, 30, 34), material = Enum.Material.Rubber }
	local body: Dress.Look = { color = bodyCol, material = Enum.Material.SmoothPlastic }
	local dark: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	for _, du in { -0.48, 0.48 } do
		local wh = Dress.box(f, "ScooterWheel", u + du, vBase + 0.21, wOff, 0.12, 0.42, 0.42, tire)
		wh.Shape = Enum.PartType.Cylinder
		wh.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end
	Dress.box(f, "ScooterBody", u - 0.08, vBase + 0.48, wOff, 0.92, 0.32, 0.34, body)
	Dress.box(f, "ScooterShield", u + 0.36, vBase + 0.66, wOff, 0.12, 0.62, 0.38, body)
	Dress.box(f, "ScooterSeat", u - 0.14, vBase + 0.68, wOff, 0.54, 0.10, 0.28, dark)
	Dress.box(f, "ScooterHandle", u + 0.36, vBase + 0.96, wOff, 0.08, 0.06, 0.56, dark)
	if hasBox then
		Dress.box(f, "ScooterBox", u - 0.50, vBase + 0.88, wOff, 0.40, 0.34, 0.40, {
			color = rgb(232, 234, 232),
		})
	end
end

-- 14) 옥상 설비 풀세트(파라펫 + 계단실 옥탑 + 스테인리스 물탱크·4주 가대 + 배기 파이프)
local function addRoofFinish(
	b: Dress.Building,
	topY: number,
	wallLook: Dress.Look,
	capCol: Color3,
	opts: { skipParapet: boolean?, stairU: number?, tankU: number? }?
)
	local o = opts or {}
	if not o.skipParapet then
		Dress.parapet(b, topY, 0.48, wallLook, capCol)
	end
	local capLook: Dress.Look = { color = capCol, material = METAL }
	local steel: Dress.Look = { color = rgb(188, 192, 198), material = METAL }
	local sx = o.stairU or (b.W * 0.24)
	local sz = -b.D * 0.36
	Dress.box(b.front, "StairHead", sx, topY + 1.12, sz, 2.35, 2.24, 2.50, wallLook, true)
	Dress.box(b.front, "StairHeadCap", sx, topY + 2.30, sz, 2.52, 0.12, 2.68, capLook)
	Dress.box(b.front, "RoofAccessDoor", sx - 0.35, topY + 1.00, sz + 1.27, 0.86, 1.90, 0.06, {
		color = rgb(92, 98, 106),
		material = METAL,
	})
	Dress.box(b.front, "RoofDoorHood", sx - 0.35, topY + 2.00, sz + 1.42, 1.08, 0.08, 0.34, capLook)
	local tx = o.tankU or (-b.W * 0.22)
	local tz = -b.D * 0.62
	for _, lx in { -0.48, 0.48 } do
		for _, lz in { -0.48, 0.48 } do
			Dress.box(b.front, "TankLeg", tx + lx, topY + 0.36, tz + lz, 0.08, 0.72, 0.08, capLook)
		end
	end
	Dress.box(b.front, "TankFrame", tx, topY + 0.74, tz, 1.26, 0.08, 1.26, capLook)
	local tank = Dress.box(b.front, "WaterTank", tx, topY + 1.50, tz, 1.42, 1.28, 1.28, steel, true)
	tank.Shape = Enum.PartType.Cylinder
	tank.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	for _, vx in { -b.W * 0.36, b.W * 0.02 } do
		local vp = Dress.box(
			b.front,
			"RoofVentPipe",
			vx,
			topY + 0.44,
			-b.D * 0.50,
			0.88,
			0.11,
			0.11,
			steel
		)
		vp.Shape = Enum.PartType.Cylinder
		vp.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
end

-- ── 1. 강남1길 95: 7-ELEVEN · A1 에이원영어 (회색 화강석 2층 + 연분홍 벽돌 3층 + 흑징크 코너박스) ──
-- 근거: 4noeitrhWm:10 · YpFy0lS5SA:75 · VFHgdHq7ZK:95 · XlbOlouBqH:130
South["강남1길 95"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 3.0 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.5
	local stone: Dress.Look = { color = rgb(156, 154, 158), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(72, 72, 76), family = "granite_panel" }
	local brick: Dress.Look = { color = rgb(186, 166, 154), family = "brick_beige" }
	local cream: Dress.Look = { color = rgb(188, 174, 150), family = "painted_concrete" }
	local iron: Dress.Look = { color = rgb(52, 54, 60), family = "metal_panel" }
	local door = b.doorU or 3.0
	clearDoorAisle(model, F, door)

	-- 2층 화강석(d84a1fb 자동 600mm 줄눈) + 3층 연분홍 베이지 벽돌 + 동/북면 크림 미장
	Dress.mass(F, "UpperMass", -h, h, 3.4, 7.2, 0, b.D, stone)
	Dress.box(F, "BasePlinthF", -h + 0.25, 0.14, 0.16, 0.50, 0.28, 0.06, plinth)
	Dress.box(L, "BasePlinthL", -k + 1.50, 0.14, 0.16, 3.00, 0.28, 0.06, plinth)
	Dress.mass(F, "UpperTop3F", -h + 0.08, h - 0.08, 7.2, TOP, 0.08, b.D - 0.08, brick)
	weldedSeams(F, "BrickCourses3F", -h + 4.4, h - 0.1, 7.5, TOP - 0.2, 0.65, 0.012, {
		color = rgb(156, 138, 128),
	})
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = -h + 0.55, u1 = -1.5, v0 = 0.1, v1 = 2.6 },
		{ u0 = -0.9, u1 = door - 0.95, v0 = 0.1, v1 = 2.6 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
	})
	Dress.wall(L, "StoneL1F", -k, k, 0, 3.4, 0.14, stone, {
		{ u0 = k - 6.4, u1 = k - 0.6, v0 = 0.1, v1 = 2.6 },
	})
	for _, f in { R, B } do
		Dress.wall(f, "Cream1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, cream)
		Dress.box(f, "CreamUpper", 0, (3.4 + TOP) / 2, 0.03, f.width, TOP - 3.4, 0.06, cream)
	end

	-- 1층 7-ELEVEN 전면 유리 + 통행 출입문 트림·초록 매트·셔터박스 + 광고 시트지
	local green = rgb(78, 132, 120)
	glazing(F, -h + 0.55, -1.5, 2.6, 4, INK, rgb(52, 70, 66))
	glazing(F, -0.9, door - 0.95, 2.6, 2, INK, green)
	glazing(F, door + 1.0, h - 0.4, 2.6, 2, INK, green, true)
	glazing(L, k - 6.4, k - 0.6, 2.6, 4, INK, green, true)
	shopDoorTrim(F, door, INK, rgb(28, 108, 72), true)

	for i, c in { rgb(238, 120, 160), rgb(248, 226, 160), rgb(120, 190, 120), rgb(240, 240, 236) } do
		local u = -0.6 + (i - 1) * 0.72
		if u < door - 1.15 then
			Dress.sign(F, u, 1.5, 0.24, 0.6, 1.3, c, {
				{
					text = if i % 2 == 1 then "1+1\n행사" else "신선한\n도시락",
					color = INK,
					sy = 0.42,
				},
			}, { lit = false })
		end
	end
	Dress.sign(
		F,
		door + 2.2,
		1.4,
		0.24,
		1.4,
		1.2,
		rgb(238, 120, 160),
		{ { text = "2+1", color = WHITE, sy = 0.5, thick = 0.03 } },
		{ lit = false }
	)
	Dress.sign(
		F,
		1.4,
		2.72,
		0.26,
		3.4,
		0.3,
		rgb(244, 214, 60),
		{ { text = "생활에 편리함을 더합니다", color = INK, sy = 0.7 } },
		{ lit = false }
	)
	-- 흰·주황·초록·빨강 3색 띠 간판(남쪽 + 서쪽 코너 감쌈) + 양측 분리형 녹색 리브 차양 2개
	local function stripes(f: Dress.Face, u0: number, u1: number, nameAt: number)
		local mid, w = (u0 + u1) / 2, u1 - u0
		Dress.box(f, "StripeBoard", mid, 3.4, 0.3, w, 0.92, 0.26, { color = rgb(240, 240, 238) })
		for i, c in { rgb(226, 112, 44), rgb(28, 122, 78), rgb(202, 40, 48) } do
			Dress.box(f, "Stripe", mid, 3.62 - (i - 1) * 0.23, 0.44, w, 0.13, 0.02, { color = c })
		end
		Dress.sign(
			f,
			nameAt,
			3.4,
			0.46,
			2.1,
			0.8,
			rgb(244, 244, 242),
			{ { text = "7-ELEVEN", color = rgb(28, 122, 78), sy = 0.70, thick = 0.03 } },
			{ lit = true }
		)
	end
	stripes(F, -h, h - 0.1, 3.0)
	stripes(L, k - 6.7, k + 0.4, k - 2.2)
	ribbedAwning(F, -h + 2.9, 2.95, 5.6, 1.15, 0.40, rgb(20, 88, 68))
	ribbedAwning(L, k - 1.6, 2.95, 3.0, 0.95, 0.34, rgb(20, 88, 68))

	-- 서쪽(L) 북편: A1 에이원영어 출입구(richDoor + 간판 '영어전문관리' — 전화번호 제외!)
	local a0 = k - 8.4
	richDoor(L, a0, 0.06, 0.14, 1.88, 2.52, rgb(32, 68, 64), rgb(52, 56, 58), {
		glass = true,
		double = true,
	})
	board(L, a0, 3.35, 2.65, 1.0, rgb(238, 238, 242), {
		{
			text = '<font color="#C83040">A1</font> 에이원영어',
			color = rgb(36, 48, 100),
			y = 0.38,
			sy = 0.62,
			thick = 0.025,
		},
		{ text = "영어전문관리", color = rgb(62, 68, 86), y = 0.80, sy = 0.22 },
	}, { lit = true })
	Dress.box(
		L,
		"GreenPillar",
		a0 + 1.32,
		2.6,
		0.18,
		0.26,
		5.0,
		0.1,
		{ color = rgb(196, 214, 176) }
	)
	wallLantern(L, a0 - 1.25, 2.75, 0.14)
	cctvCam(F, -h + 0.45, 3.92, 0.14)

	-- 2층 띠창(검은 틀 + 블라인드 + 석재 창대석·빗물 얼룩) + 층간 코니스 + 에이원영어 간판·유리 글씨 + 브라켓 쌍실외기
	local glass = rgb(88, 118, 120)
	local function band(f: Dress.Face, u: number, w: number, n: number)
		richWindow(f, u, 5.75, w, 1.98, INK, glass, {
			cols = n,
			rows = 1,
			sillCol = rgb(146, 148, 156),
		})
		Dress.box(f, "TransomMid", u, 5.20, 0.10, w, 0.06, 0.05, { color = INK, material = METAL })
		Dress.box(f, "Blind", u, 6.28, 0.095, w - 0.2, 0.68, 0.012, { color = rgb(196, 214, 210) })
	end
	band(F, -h + 3.0, 4.9, 5)
	band(F, 2.9, 7.2, 7)
	band(L, k - 3.4, 5.2, 5)
	band(L, k - 8.4, 1.9, 2)
	for _, v in { 4.05, 7.2 } do
		Dress.box(
			F,
			"Cornice",
			0,
			v,
			0.12,
			b.W + 0.3,
			0.26,
			0.28,
			{ color = rgb(120, 122, 130), family = "granite_panel" }
		)
		Dress.box(
			L,
			"Cornice",
			0,
			v,
			0.12,
			b.D + 0.3,
			0.26,
			0.28,
			{ color = rgb(120, 122, 130), family = "granite_panel" }
		)
	end
	Dress.sign(F, 2.8, 6.42, 0.15, 6.4, 0.64, rgb(232, 236, 240), {
		{ text = "초·중·고등", color = rgb(186, 46, 56), x = 0.14, sx = 0.24, sy = 0.50 },
		{
			text = "에 이 원 영 어",
			color = rgb(44, 40, 84),
			x = 0.62,
			sx = 0.68,
			sy = 0.84,
			thick = 0.03,
		},
	}, { lit = true })
	board(F, 0.9, 4.75, 3.1, 0.66, INK, {
		{
			text = '<font color="#F0C428">에이원</font>영어 2F',
			color = WHITE,
			sy = 0.80,
			thick = 0.02,
		},
	}, { lit = true })
	-- 2층 우측 벽부 브라켓 쌍실외기 + 호스(4noeitrhWm:10 실측!)
	acUnitAssembly(F, 4.35, 4.46, 0.08, true)
	acUnitAssembly(F, 5.95, 4.46, 0.08, true)

	-- 3층: 남서 코너 흑징크 박스(용접 수직 이음매 + 양면 창) + 우측 용접 가로 루버 스크린 + 옥상 난간·설비
	Dress.box(F, "IronBoxF", -h + 2.2, (7.3 + TOP + 0.5) / 2, 0.2, 4.4, TOP + 0.5 - 7.3, 0.5, iron)
	Dress.box(L, "IronBoxL", k - 1.3, (7.3 + TOP + 0.5) / 2, 0.2, 2.8, TOP + 0.5 - 7.3, 0.5, iron)
	weldedSeams(F, "ZincSeamF", -h + 0.2, -h + 4.3, 7.35, TOP + 0.45, 0.52, 0.47, iron, true)
	weldedSeams(L, "ZincSeamL", k - 2.6, k - 0.1, 7.35, TOP + 0.45, 0.52, 0.47, iron, true)
	richWindow(F, -h + 2.6, 9.0, 1.6, 1.4, INK, rgb(66, 92, 110), { wOff = 0.45 })
	richWindow(L, k - 1.4, 9.0, 1.3, 1.3, INK, rgb(66, 92, 110), { wOff = 0.45 })
	-- 3층 가로 루버 1파트 용접
	local luvPieces: { BasePart } = {}
	for i = 0, 7 do
		table.insert(
			luvPieces,
			Dress.box(F, "LouvreBar", 3.0, 8.0 + i * 0.36, 0.2, 7.6, 0.08, 0.22, iron)
		)
	end
	local okL, luv = pcall(Dress.weld, luvPieces, "LouvreScreen3F", iron)
	if okL and luv then
		luv.CanCollide = false
		luv.Parent = F.parent
	end
	Dress.box(
		F,
		"LouvreBack",
		3.0,
		9.3,
		0.02,
		7.6,
		2.8,
		0.05,
		{ color = rgb(40, 46, 50), reflect = 0.1 }
	)
	richWindow(L, -k + 2.0, 8.8, 1.0, 1.0, INK, glass)
	richWindow(L, -k + 4.6, 8.8, 0.6, 0.6, INK, glass, { cols = 1 })
	weldedRail(F, "RoofRail95F", 0, TOP + 0.04, -0.1, b.W - 0.3, 0.96, 3, iron, true)
	weldedRail(L, "RoofRail95L", 0, TOP + 0.04, -0.1, b.D - 0.3, 0.96, 3, iron, true)
	addRoofFinish(
		b,
		TOP,
		cream,
		rgb(64, 68, 74),
		{ skipParapet = true, stairU = 3.2, tankU = -2.4 }
	)

	-- 북측(B, 강남1길 빈터 너머 노출) + 동측(R) 정밀 외장·배관·배기구
	Dress.box(
		B,
		"WhiteBalcony",
		1.6,
		6.6,
		0.55,
		3.4,
		1.2,
		1.1,
		{ color = rgb(214, 210, 202), family = "painted_concrete" }
	)
	richWindow(B, 1.6, 7.9, 2.6, 1.2, WHITE, glass)
	Dress.box(
		B,
		"StairGlass",
		4.9,
		4.2,
		0.09,
		2.6,
		6.6,
		0.04,
		{ color = rgb(120, 140, 144), reflect = 0.2 }
	)
	for i = 0, 2 do
		Dress.box(
			B,
			"StairBar",
			3.6 + i * 1.3,
			4.2,
			0.13,
			0.08,
			6.6,
			0.06,
			{ color = INK, material = METAL }
		)
	end
	for v = 1, 7.5, 1.3 do
		Dress.box(B, "StairBar", 4.9, v, 0.13, 2.6, 0.08, 0.06, { color = INK, material = METAL })
	end
	Dress.box(
		B,
		"TallStrip",
		-4.6,
		6.6,
		0.09,
		0.9,
		6.0,
		0.04,
		{ color = rgb(48, 66, 74), reflect = 0.16 }
	)
	richWindow(B, -1.8, 5.2, 1.3, 1.1, INK, glass)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.06)
	acUnitAssembly(B, -2.2, 0.12, 0.06, false)
	for _, v in { 5.4, 8.6 } do
		richWindow(R, -2.6, v, 1.5, 1.2, INK, glass, { wOff = 0.05 })
		richWindow(R, 2.4, v, 1.5, 1.2, INK, glass, { wOff = 0.05 })
		exhaustVent(R, 0, v + 0.35, 0.05)
	end
	utilityStack(R, -k + 0.55, 0.2, TOP - 0.3, 0.06)

	-- 편의점 앞 생수 묶음 + 실사 PBR 화분 + 번호판 95(문 구간 완전 이격!)
	for i = 0, 2 do
		Dress.box(
			F,
			"WaterPack",
			-h + 1.0 + i * 0.55,
			0.26,
			0.50,
			0.48,
			0.50,
			0.38,
			{ color = rgb(186, 214, 232), reflect = 0.08 }
		)
	end
	pottedPlant(F, -1.2, 0.0, 0.42, 0.85, rgb(156, 94, 68), "pot_plant")
	addPlate(F, -h + 0.32, 2.18, "95", 0.20)
end

-- ── 2. 강남1길 96: 해질녘(좌) · bhc CHICKEN 정하점(우) · 2층 이지 미용실 ────────
-- 근거: 8_KJij7FoS:350 · VHmreWk2n-:15(Level-L crop) · YpFy0lS5SA:262 · VFHgdHq7ZK:245
-- 참고: granite_panel(d84a1fb 자동 600mm 줄눈) → 수동 grid 제거!
South["강남1길 96"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, k, TOP = b.W / 2, b.D / 2, 10.5
	local stone: Dress.Look = { color = rgb(164, 162, 162), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(72, 72, 76), family = "granite_panel" }
	local frame, teal = rgb(52, 62, 64), rgb(104, 152, 146)
	local door = b.doorU or -3.9
	clearDoorAisle(model, F, door)

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.box(F, "BasePlinthF", h - 0.25, 0.14, 0.16, 0.55, 0.28, 0.06, plinth)
	Dress.box(R, "BasePlinthR", -k + 2.6, 0.14, 0.16, 4.4, 0.28, 0.06, plinth)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, stone, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 1.0, u1 = h - 0.55, v0 = 0.25, v1 = 2.55 },
	})
	Dress.wall(R, "StoneR1F", -k, k, 0, 3.4, 0.14, stone, {
		{ u0 = k - 4.0, u1 = k - 0.5, v0 = 0.05, v1 = 3.2 },
	})
	for _, f in { L, B } do
		Dress.wall(f, "StoneSide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
	end

	-- 1층 좌측 절반(해질녘 주점/일반음식점 — VHmreWk2n-:15 Level-L 실측, 전화번호 제외!)
	local splitU = -0.15
	shopDoorTrim(F, door, INK, rgb(52, 54, 58), true)
	glazing(F, door + 1.0, splitU, 2.55, 2, INK, rgb(64, 68, 76))
	-- 해질녘 간판(좌 상단 '주 점 / 일반음식점' + '해질녘' + '술 한잔어때?') + 좌측 은색 수평 덕트
	board(F, (-h + splitU) / 2, 3.48, splitU + h - 0.25, 1.18, rgb(212, 206, 200), {
		{
			text = "주 점 / 일반음식점",
			color = WHITE,
			x = 0.18,
			y = 0.18,
			sx = 0.30,
			sy = 0.22,
			stroke = INK,
		},
		{
			text = "해 질 녘",
			color = rgb(164, 38, 44),
			x = 0.50,
			y = 0.54,
			sx = 0.44,
			sy = 0.72,
			thick = 0.035,
			stroke = WHITE,
		},
		{ text = "술 한잔어때?", color = INK, x = 0.84, y = 0.62, sx = 0.26, sy = 0.26 },
	}, { lit = true, frameCol = rgb(44, 46, 52) })
	local duct = Dress.box(F, "PubDuct", -h + 0.85, 2.66, 0.22, 1.75, 0.22, 0.22, {
		color = rgb(192, 196, 202),
		material = METAL,
	})
	duct.Shape = Enum.PartType.Cylinder
	-- 해질녘 창문 포스터(출입문 door ± 1.05 완전 회피! 우측 유리칸에 배치)
	Dress.sign(F, -1.92, 2.02, 0.22, 1.48, 0.52, rgb(44, 42, 78), {
		{
			text = "히트이벤트기획",
			color = rgb(238, 202, 74),
			y = 0.34,
			sy = 0.46,
			thick = 0.02,
		},
		{
			text = "체육대회 · 지역축제 · 음향렌탈",
			color = WHITE,
			y = 0.78,
			sy = 0.24,
		},
	}, { lit = false })
	Dress.sign(F, -1.92, 1.38, 0.22, 1.48, 0.44, rgb(126, 46, 98), {
		{ text = "해질녘 술 한잔어때?", color = WHITE, sy = 0.52, thick = 0.02 },
	}, { lit = false })
	Dress.sign(F, -1.92, 0.72, 0.22, 1.48, 0.62, rgb(228, 152, 178), {
		{
			text = "참 좋은 인연으로\n만났으면 좋겠습니다",
			color = rgb(72, 28, 48),
			sy = 0.58,
		},
	}, { lit = false })
	Dress.sign(F, -0.78, 1.15, 0.22, 0.82, 1.38, rgb(244, 186, 204), {
		{
			text = "힘들때 말없이\n술 한잔 따라주고\n힘내라고 위로해주는\n친구같은 곳...",
			color = rgb(146, 36, 62),
			sy = 0.74,
		},
	}, { lit = false })
	acUnitAssembly(F, splitU - 0.15, 0.08, 0.20, false)

	-- 1층 우측 절반(bhc DELIVERY CHICKEN 정하점 — YpFy0lS5SA:262 실측: 우측에만 갈색 리브 차양!)
	glazing(F, splitU + 0.35, h - 0.55, 2.55, 4, rgb(198, 200, 204), rgb(82, 88, 94))
	Dress.box(F, "WhiteFilm", (splitU + h - 0.2) / 2, 0.92, 0.14, h - splitU - 0.8, 1.05, 0.04, {
		color = rgb(238, 238, 236),
	})
	for i = 0, 2 do
		Dress.sign(F, splitU + 1.05 + i * 1.45, 1.62, 0.22, 1.24, 0.64, rgb(240, 240, 238), {
			{ text = "bhc", color = rgb(232, 142, 40), sy = 0.62, thick = 0.03 },
		}, { lit = false })
	end
	Dress.sign(F, h - 1.95, 0.78, 0.22, 2.2, 0.58, nil, {
		{ text = "bhc CHICKEN", color = rgb(232, 142, 40), sy = 0.74, thick = 0.02 },
	}, { lit = false })
	ribbedAwning(F, (splitU + h) / 2, 2.94, h - splitU - 0.1, 1.05, 0.36, rgb(104, 62, 46))
	board(F, (splitU + h) / 2, 3.68, h - splitU - 0.1, 1.22, rgb(238, 236, 238), {
		{ text = "정하점", color = rgb(88, 90, 96), x = 0.14, sx = 0.18, sy = 0.26 },
		{
			text = '<font color="#E88E28">bhc</font> CHICKEN',
			color = rgb(64, 44, 36),
			x = 0.62,
			sx = 0.64,
			sy = 0.70,
			thick = 0.03,
		},
	}, { lit = true })
	-- 코너 배달 스쿠터(YpFy0lS5SA:262 실측!) + CCTV
	parkedScooter(F, splitU + 1.15, 0.0, 0.64, rgb(44, 48, 56), false)
	cctvCam(F, splitU + 0.15, 3.04, 0.16)

	-- 2층 이지 미용실(우측 남면 + 동면 감쌈 + 2층 유리 '이지 미용실' 시트지!)
	local function easy(f: Dress.Face, u: number, v: number, w: number, sh: number)
		Dress.box(f, "OrangeCase", u, v, 0.24, w, sh, 0.26, { color = rgb(222, 82, 40) })
		Dress.sign(f, u, v, 0.40, w * 0.54, sh * 0.96, rgb(38, 40, 48), {
			{ text = "이지", color = rgb(226, 226, 222), y = 0.40, sy = 0.72 },
			{ text = "HAIR SHOP", color = rgb(200, 200, 196), y = 0.86, sy = 0.18 },
		}, { lit = true })
	end
	easy(F, 2.8, 6.45, 5.8, 1.18)
	easy(R, -k + 2.8, 4.45, 3.8, 1.12)
	Dress.sign(F, 2.6, 4.95, 0.14, 4.6, 0.38, nil, {
		{ text = "이지 미용실    이지 미용실", color = rgb(228, 234, 232), sy = 0.72 },
	}, { lit = false })

	-- 동쪽 면(R, VFHgdHq7ZK:245 실측): bhc 배달창 + 이지 미용실 리세스 유리 현관 + 계단실 통창 + 노란 가스배관
	Dress.box(
		R,
		"DarkWindow",
		-k + 2.6,
		2.2,
		0.17,
		2.9,
		1.0,
		0.04,
		{ color = rgb(40, 44, 50), reflect = 0.12 }
	)
	board(R, -k + 2.6, 3.1, 2.9, 0.8, rgb(238, 238, 236), {
		{
			text = '<font color="#E88E28">bhc</font> CHICKEN',
			color = rgb(64, 44, 36),
			sy = 0.70,
			thick = 0.02,
		},
	}, { lit = true })
	Dress.sign(
		R,
		-k + 2.6,
		1.5,
		0.20,
		2.9,
		0.40,
		WHITE,
		{ { text = "깨끗해서 맛있는 치킨 · 정하점", color = INK, sy = 0.64 } },
		{ lit = false }
	)
	local e = k - 2.25
	richDoor(R, e, 0.06, 0.10, 1.85, 2.22, rgb(56, 66, 68), rgb(116, 122, 126), {
		glass = true,
		double = true,
	})
	Dress.box(
		R,
		"EntryTransomBg",
		e,
		2.62,
		0.10,
		3.3,
		0.72,
		0.08,
		{ color = rgb(44, 50, 54), reflect = 0.14 }
	)
	Dress.sign(
		R,
		e,
		2.62,
		0.16,
		2.2,
		0.46,
		nil,
		{ { text = "이지 미용실", color = WHITE, sy = 0.84, thick = 0.02 } },
		{ lit = true }
	)
	wallLantern(R, e + 1.45, 2.85, 0.12)
	utilityStack(R, k - 0.35, 0.2, TOP - 0.3, 0.06)

	-- 2~3층 입체 창호 + 계단실 통창 + 4면 배기구·배관 + 옥상 설비
	for _, r in { { F, 0.2, 10.2, 6 }, { L, 0, 7.0, 4 }, { B, 0, 7.0, 4 } } :: { any } do
		richWindow(r[1], r[2], 5.3, r[3], 1.15, frame, teal, { cols = r[4] })
		richWindow(r[1], r[2], 8.7, r[3], 1.60, frame, teal, { cols = r[4] })
		exhaustVent(r[1], 0, 7.0, 0.04)
	end
	for _, v in { 6.1, 9.0 } do
		richWindow(R, -k + 3.0, v, 3.0, 1.7, frame, teal, { cols = 3 })
	end
	Dress.box(
		R,
		"StairGlass",
		k - 2.3,
		7.2,
		0.06,
		2.2,
		5.6,
		0.05,
		{ color = rgb(66, 96, 98), reflect = 0.22 }
	)
	for _, du in { -1.1, 0, 1.1 } do
		Dress.box(
			R,
			"StairBar",
			k - 2.3 + du,
			7.2,
			0.10,
			0.08,
			5.6,
			0.06,
			{ color = frame, material = METAL }
		)
	end
	for v = 4.4, 10, 1.4 do
		Dress.box(
			R,
			"StairBar",
			k - 2.3,
			v,
			0.10,
			2.2,
			0.08,
			0.06,
			{ color = frame, material = METAL }
		)
	end
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.05)
	acUnitAssembly(B, 2.2, 0.12, 0.05, false)
	addRoofFinish(b, TOP, stone, rgb(70, 74, 80), { stairU = 3.2, tankU = -2.4 })
	addPlate(F, h - 0.35, 2.15, "96", 0.18)
	addPlate(R, -k + 0.42, 2.15, "96", 0.18)
end

-- ── 3. 강남1길 101: 현명한 국어 · 드림부동산 · OSO Aesthetic & Headspa · 국어전문 ──
-- 근거: 4f73uObjbS:0 · rSYwnBn6oB:8 · YpFy0lS5SA:75(Level-L crop: 서측 '현명한 국어' 노란 세로 간판!)
-- 참고: granite_panel(d84a1fb 자동 600mm 줄눈) → 수동 grid 제거!
South["강남1길 101"] = function(model: Model)
	local b = Dress.open(model, { everything = true, pilotiFacing = Vector3.new(0, 0, 1) })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 13.6
	local stone: Dress.Look = { color = rgb(168, 166, 164), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(72, 72, 76), family = "granite_panel" }
	local frame, teal = rgb(70, 84, 88), rgb(116, 178, 178)
	local pass = -h + 3.1

	Dress.mass(F, "UpperMass", -h, h, 3.2, TOP, 0, b.D, stone)
	Dress.mass(F, "GroundMass", pass, h, 0, 3.2, 0.1, b.D, stone)
	Dress.box(F, "BasePlinthF", (pass + h) / 2, 0.12, 0.04, h - pass, 0.24, 0.10, plinth)
	for _, w in { -0.4, -b.D + 0.4 } do
		Dress.box(F, "Pillar", -h + 0.35, 1.6, w, 0.6, 3.2, 0.6, stone, true)
	end
	-- 좌측 필로티 통로 내부 조명 + 녹색 분리수거함 3개(4f73uObjbS:0 실측!)
	Dress.box(F, "PilotiDownlight", -h + 1.55, 3.16, -1.2, 0.32, 0.05, 0.32, {
		color = WARM_BULB,
		material = NEON,
	})
	for i = 0, 2 do
		Dress.box(F, "RecycleBin", -h + 0.85 + i * 0.48, 0.40, -0.45, 0.42, 0.78, 0.46, {
			color = rgb(44, 114, 68),
			material = Enum.Material.SmoothPlastic,
		})
	end

	-- 계단실 4층 통유리 커튼월
	local s0 = pass + 1.15
	Dress.box(F, "StairGlass", s0, 8.6, 0.06, 2.0, 9.2, 0.05, { color = teal, reflect = 0.24 })
	for _, du in { -1.0, -0.33, 0.33, 1.0 } do
		Dress.box(
			F,
			"StairBar",
			s0 + du,
			8.6,
			0.10,
			0.07,
			9.2,
			0.06,
			{ color = rgb(196, 204, 176), material = METAL }
		)
	end
	for v = 4.1, 13.2, 1.3 do
		Dress.box(
			F,
			"StairBar",
			s0,
			v,
			0.10,
			2.0,
			0.07,
			0.06,
			{ color = rgb(196, 204, 176), material = METAL }
		)
	end

	-- 1층 좌중앙: 현명한 국어(richDoor + 노란 간판 + 서측 코너 노란 세로 돌출 간판 '현명한 국어' — YpFy0lS5SA:75 실측!)
	richDoor(F, pass + 1.18, 0.04, 0.14, 1.88, 2.52, rgb(34, 74, 62), INK, {
		glass = true,
		double = true,
	})
	Dress.sign(
		F,
		pass + 1.2,
		0.72,
		0.24,
		1.78,
		0.76,
		rgb(242, 234, 178),
		{ { text = "현명한 국어", color = INK, sy = 0.34, thick = 0.02 } },
		{ lit = false }
	)
	board(F, pass + 1.17, 3.25, 2.35, 1.02, rgb(240, 196, 42), {
		{ text = "초·중·고등 국어", color = INK, x = 0.32, y = 0.18, sx = 0.56, sy = 0.22 },
		{ text = "현명한 국어", color = INK, y = 0.62, sy = 0.60, thick = 0.025 },
	}, { lit = true })
	Dress.blade(F, -h + 0.14, 5.95, 0.66, 3.4, rgb(236, 198, 62), {
		{ text = "현\n명\n한\n국\n어", color = INK, sy = 0.88, thick = 0.025 },
	})

	-- 1층 우측: 드림부동산 + OSO Aesthetic &amp; Headspa(리브 차양 + 유리 시트지 + 출입문 + 우측 코너 화단 관목)
	local d0, d1 = pass + 2.45, h - 0.2
	local m = d0 + (d1 - d0) * 0.52
	glazing(F, d0, d1, 2.52, 6, rgb(196, 200, 204), rgb(150, 168, 172), true)
	Dress.box(F, "DreamMat", d0 + 1.2, 0.014, 0.42, 1.1, 0.02, 0.48, {
		color = rgb(52, 54, 58),
		material = Enum.Material.Fabric,
	})
	Dress.box(F, "OsoMat", m + 1.4, 0.014, 0.42, 1.1, 0.02, 0.48, {
		color = rgb(52, 54, 58),
		material = Enum.Material.Fabric,
	})
	Dress.sign(
		F,
		d0 + 0.35,
		1.3,
		0.24,
		0.50,
		1.70,
		rgb(54, 56, 62),
		{ { text = "드\n림\n부\n동\n산", color = WHITE, sy = 0.9 } },
		{ lit = false }
	)
	Dress.sign(
		F,
		d0 + 1.75,
		1.9,
		0.24,
		1.95,
		0.68,
		rgb(80, 84, 88),
		{ { text = "최고의 부동산 파트너", color = WHITE, sy = 0.4 } },
		{ lit = false }
	)
	Dress.sign(F, d0 + 1.75, 0.82, 0.24, 1.95, 1.18, rgb(214, 218, 220), {
		{
			text = "매매 · 전세 · 월세\n상가 · 토지",
			color = rgb(80, 84, 90),
			sy = 0.42,
		},
	}, { lit = false })
	for i = 0, 2 do
		Dress.sign(
			F,
			m + 0.48 + i * 0.88,
			1.3,
			0.24,
			0.72,
			1.88,
			if i % 2 == 0 then rgb(120, 170, 196) else rgb(96, 60, 110),
			{ { text = "HEAD\nSPA", color = WHITE, sy = 0.26 } },
			{ lit = false }
		)
	end
	board(
		F,
		(d0 + m) / 2,
		3.35,
		m - d0 - 0.1,
		1.15,
		rgb(240, 236, 240),
		{ { text = "드림부동산", color = INK, sy = 0.72, thick = 0.03 } },
		{ lit = true }
	)
	board(F, (m + d1) / 2, 3.32, d1 - m - 0.1, 0.66, rgb(236, 234, 232), {
		{
			text = "OSO Aesthetic &amp; Headspa",
			color = rgb(66, 62, 64),
			y = 0.38,
			sy = 0.60,
		},
		{ text = "피부관리 · 헤드스파", color = rgb(98, 92, 94), y = 0.80, sy = 0.22 },
	}, { lit = true })
	ribbedAwning(F, (d0 + d1) / 2, 2.74, d1 - d0 + 0.2, 0.92, 0.30, rgb(172, 48, 76))
	cctvCam(F, pass + 2.35, 2.92, 0.14)
	-- 우측 코너 실제 침엽수 관목(4f73uObjbS:0 & rSYwnBn6oB:8 실측!)
	pottedPlant(F, h - 0.15, 0.0, 0.52, 1.35, rgb(138, 134, 128), "pine_dwarf", rgb(62, 108, 48))

	-- 2층 국어전문(네이비 박스 + 3등 간판조명 + 노란 하단띠 + 우측 대형 세로 간판 '생각하는 국어')
	Dress.box(
		F,
		"NavyBoard",
		(d0 + d1) / 2,
		5.62,
		0.20,
		d1 - d0,
		1.68,
		0.22,
		{ color = rgb(26, 36, 48), reflect = 0.06 }
	)
	Dress.sign(F, (d0 + d1) / 2, 5.78, 0.34, d1 - d0, 1.28, nil, {
		{ text = "국 어 전 문", color = WHITE, x = 0.54, sx = 0.50, sy = 0.76, thick = 0.03 },
		{
			text = "토론하는\n아이들",
			color = rgb(236, 190, 90),
			x = 0.12,
			sx = 0.18,
			sy = 0.52,
		},
		{ text = "고등\n국어", color = rgb(168, 174, 182), x = 0.90, sx = 0.14, sy = 0.56 },
	}, { lit = true })
	Dress.sign(F, (d0 + d1) / 2, 4.92, 0.34, d1 - d0, 0.34, rgb(236, 194, 52), {
		{
			text = "초등국어논술  |  수능대비  |  고등내신  |  중등국어",
			color = INK,
			sy = 0.70,
		},
	}, { lit = true })
	for i = 0, 2 do
		local lu = d0 + (d1 - d0) * (i + 0.5) / 3
		Dress.box(F, "SignLampArm", lu, 6.56, 0.38, 0.03, 0.03, 0.44, {
			color = rgb(52, 56, 62),
			material = METAL,
		})
		Dress.box(F, "SignLampHead", lu, 6.54, 0.60, 0.22, 0.07, 0.14, {
			color = rgb(232, 234, 232),
			material = METAL,
		})
	end
	Dress.blade(F, h - 0.15, 7.4, 0.95, 4.6, rgb(238, 232, 234), {
		{ text = "생\n각\n하\n는", color = rgb(70, 60, 66), y = 0.24, sy = 0.40, sx = 0.45 },
		{
			text = "국\n어",
			color = rgb(190, 40, 80),
			y = 0.68,
			sy = 0.40,
			sx = 0.72,
			thick = 0.025,
		},
	})

	-- 3~4층 정면 및 좌·우·배면 입체 창호 + 배관·배기구·실외기 + 옥상 설비
	for _, v in { 8.6, 11.8 } do
		richWindow(F, (d0 + m) / 2 + 0.2, v, 2.35, 1.70, frame, teal)
		richWindow(F, (m + d1) / 2 + 0.1, v, 2.35, 1.70, frame, teal)
	end
	for _, v in { 5.2, 8.6, 11.8 } do
		for _, f in { L, R, B } do
			richWindow(f, -3.0, v, 1.6, 1.3, frame, teal)
			richWindow(f, 2.6, v, 1.6, 1.3, frame, teal)
		end
		exhaustVent(B, 0, v + 0.35, 0.04)
	end
	utilityStack(L, -b.D / 2 + 0.55, 0.2, TOP - 0.3, 0.04)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.04)
	acUnitAssembly(B, -1.8, 0.12, 0.04, false)
	acUnitAssembly(B, 2.2, 0.12, 0.04, false)
	addRoofFinish(b, TOP, stone, rgb(110, 112, 118), { stairU = pass + 1.15, tankU = 2.4 })
	addPlate(F, pass + 2.32, 1.75, "101", 0.16)
end

-- ── 4. 강남1길 105: 최강자하연학원 · 미장원 뜰 · 백설공주 Skin & Beauty ──────────
-- 근거: rSYwnBn6oB:8 · jYCAUbCZqE:350(Level-L crop: '최강자하연학원', '너만을 위한 특별한 수학', 'Skin & Beauty' 실측!)
-- 참고: granite_panel(d84a1fb 자동 600mm 줄눈) → 수동 grid 제거, LeafyGrass/BalconyRail 0건!
South["강남1길 105"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 1.2 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.2
	local peach: Dress.Look = { color = rgb(184, 162, 148), family = "granite_panel" }
	local slate: Dress.Look = { color = rgb(78, 80, 84), family = "granite_panel" }
	local frame, glass = rgb(48, 52, 56), rgb(92, 148, 146)
	local door = b.doorU or 1.2
	local t1, m1 = -2.05, 2.35
	clearDoorAisle(model, F, door)

	-- 전면 콘크리트 포코트 에이프런(across -12.07..-7.5m = 4.5m 후퇴 앞마당, jYCAUbCZqE:350 실측! 매트 아래 밀착 top=0.011m)
	Dress.box(F, "ForecourtApron", 0, 0.005, 1.85, b.W + 0.4, 0.012, 3.6, {
		color = rgb(162, 158, 152),
		family = "concrete_warm",
	}, false)

	Dress.mass(F, "UpperMass", -h, h, 3.4, 7.4, 0, b.D, peach)
	Dress.mass(F, "UpperTop3F", -h, h, 7.4, TOP, 1.6, b.D, peach)
	Dress.mass(F, "Tower", -h, t1, 7.4, 12.0, 0, 3.2, peach)
	Dress.box(F, "TowerRoofCap", (-h + t1) / 2, 12.08, -1.6, t1 + h + 0.14, 0.16, 3.34, {
		color = rgb(88, 90, 96),
		material = METAL,
	})
	Dress.box(F, "SlateFace", (t1 + m1) / 2, 5.4, 0.1, m1 - t1, 4.0, 0.2, slate)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.14, slate, {
		{ u0 = t1 + 0.25, u1 = door - 1.0, v0 = 0.45, v1 = 2.5 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Peach1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, peach)
	end

	-- 좌측 계단탑: 원목 슬랫 + 자하연학원 입구(richDoor) + 세로 띠창 + 쌍실외기 + 입간판
	Dress.box(F, "TowerBase", (-h + t1) / 2, 1.7, 0.16, t1 + h, 3.4, 0.05, peach)
	Dress.box(F, "WoodSlat", -h + 0.48, 1.4, 0.20, 0.88, 2.6, 0.06, {
		color = rgb(110, 50, 38),
		material = WOOD,
	})
	richDoor(F, -h + 1.62, 0.04, 0.18, 1.18, 2.28, rgb(104, 166, 182), frame, { glass = true })
	Dress.sign(
		F,
		-h + 1.62,
		0.78,
		0.25,
		1.06,
		0.96,
		rgb(94, 168, 200),
		{ { text = "자하연학원", color = WHITE, sy = 0.26 } },
		{ lit = false }
	)
	Dress.box(
		F,
		"TowerStrip",
		-h + 1.35,
		7.6,
		0.03,
		0.62,
		6.0,
		0.05,
		{ color = rgb(56, 92, 100), reflect = 0.20 }
	)
	for v = 4.8, 10.4, 1.0 do
		Dress.box(F, "StripBar", -h + 1.35, v, 0.07, 0.62, 0.06, 0.05, {
			color = frame,
			material = METAL,
		})
	end
	-- 계단탑 우측 기둥 앞 실외기 + 스탠드 간판(하단 받침·다리까지 지면 밀착, jYCAUbCZqE:350 실측!)
	acUnitAssembly(F, t1 - 0.10, 0.012, 0.22, false)
	Dress.box(F, "StandSignBase", t1 + 0.45, 0.04, 0.56, 0.54, 0.06, 0.28, {
		color = frame,
		material = METAL,
	})
	for _, du in { -0.22, 0.22 } do
		Dress.box(F, "StandSignLeg", t1 + 0.45 + du, 0.14, 0.56, 0.04, 0.18, 0.04, {
			color = frame,
			material = METAL,
		})
	end
	Dress.sign(F, t1 + 0.45, 0.64, 0.56, 0.48, 0.88, WHITE, {
		{ text = "미장원\n뜰", color = rgb(56, 48, 46), sy = 0.44 },
	}, { lit = false })

	-- 중앙 1층: 미장원 뜰(통행 출입문 보존 + 지면 밀착 PBR 화분 3개 — LeafyGrass 0건! + 살구 리브 차양)
	shopDoorTrim(F, door, frame, rgb(86, 76, 68), true)
	Dress.pane(
		F,
		(t1 + 0.25 + door - 1.0) / 2,
		1.48,
		door - 1.0 - t1 - 0.25,
		2.05,
		rgb(112, 134, 132),
		0.44
	)
	for i = 0, 2 do
		pottedPlant(F, t1 + 0.60 + i * 0.62, 0.012, 0.30, 0.68, rgb(186, 174, 158), "pot_plant")
	end
	local mid = (t1 + m1) / 2 + 0.2
	board(
		F,
		mid,
		3.56,
		2.72,
		0.78,
		rgb(242, 238, 232),
		{ { text = "미장원 <b>뜰</b>", color = rgb(48, 40, 40), sy = 0.72, thick = 0.025 } },
		{ lit = true }
	)
	ribbedAwning(F, mid, 3.08, 2.82, 0.68, 0.26, rgb(192, 118, 92))
	cctvCam(F, t1 + 0.15, 3.88, 0.18)

	-- 중앙 2층: 최강자하연학원(Level-L 실측 교정: '최강자하연학원' + 파란 '수학전문' 배지 + 용접 4줄 난간!)
	richWindow(F, (t1 + m1) / 2, 5.5, m1 - t1 - 0.45, 1.42, frame, rgb(64, 92, 96), {
		cols = 3,
		wOff = 0.18,
		sillCol = rgb(104, 106, 110),
	})
	Dress.sign(F, (t1 + m1) / 2, 5.58, 0.34, 2.55, 0.92, nil, {
		{ text = "초·중·고", color = rgb(226, 206, 90), y = 0.18, sy = 0.26 },
		{ text = "수학전문", color = rgb(150, 206, 232), y = 0.62, sy = 0.50, thick = 0.025 },
	}, { lit = false })
	weldedRail(F, "GuardRail105", (t1 + m1) / 2, 4.24, 0.30, m1 - t1 - 0.4, 0.58, 4, {
		color = frame,
		material = METAL,
	}, true)
	Dress.sign(
		F,
		(t1 + m1) / 2 - 1.48,
		6.85,
		0.30,
		1.25,
		0.52,
		rgb(52, 128, 198),
		{ { text = "수학전문", color = WHITE, sy = 0.66, thick = 0.02 } },
		{ lit = true }
	)
	Dress.sign(F, (t1 + m1) / 2 + 0.68, 6.85, 0.30, 2.88, 0.72, nil, {
		{
			text = '최강<font color="#F2D03A">자하연</font>학원',
			color = WHITE,
			sx = 1,
			sy = 0.90,
			thick = 0.05,
			stroke = INK,
		},
	}, { lit = true })

	-- 3층 유리 온실 발코니 + 용접 테라스 난간(TerraceRail105 — BalconyRail 금지!)
	Dress.box(
		F,
		"GlassRoom",
		(t1 + m1) / 2,
		8.75,
		-0.75,
		m1 - t1 - 0.1,
		2.3,
		1.5,
		{ color = rgb(150, 192, 196), reflect = 0.22 }
	)
	for i = 0, 5 do
		Dress.box(
			F,
			"GlassRoomBar",
			t1 + 0.1 + (m1 - t1 - 0.2) * i / 5,
			8.75,
			0.03,
			0.07,
			2.3,
			0.07,
			{ color = rgb(206, 210, 210), material = METAL }
		)
	end
	Dress.box(
		F,
		"GlassRoomCap",
		(t1 + m1) / 2,
		9.95,
		-0.7,
		m1 - t1 + 0.1,
		0.12,
		1.7,
		{ color = rgb(206, 210, 210), material = METAL }
	)
	weldedRail(F, "TerraceRail105", (t1 + h) / 2, 7.60, 0.15, h - t1 - 0.1, 0.78, 3, {
		color = frame,
		material = METAL,
	}, true)

	-- 우측 1~3층: 백설공주 Skin &amp; Beauty + 2×2 소형창 + 3층 4칸 와이드창 + 옥상 배너 '너만을 위한 특별한 수학'
	richDoor(F, (m1 + h) / 2 + 0.1, 0.04, 0.16, h - m1 - 0.35, 2.52, rgb(66, 76, 82), frame, {
		glass = true,
		double = true,
	})
	board(F, (m1 + h) / 2 + 0.1, 3.40, h - m1 - 0.1, 0.82, rgb(196, 190, 182), {
		{ text = "백설공주", color = rgb(188, 150, 60), y = 0.38, sy = 0.60, thick = 0.02 },
		{ text = "Skin &amp; Beauty", color = rgb(120, 96, 48), y = 0.80, sy = 0.24 },
	}, { lit = true })
	for _, v in { 4.95, 6.05 } do
		for _, u in { (m1 + h) / 2 - 0.45, (m1 + h) / 2 + 0.55 } do
			richWindow(F, u, v, 0.55, 0.52, frame, rgb(66, 96, 104), { cols = 1 })
		end
	end
	richWindow(F, 3.45, 8.95, 2.08, 1.55, frame, glass, { cols = 4, wOff = -1.56 })
	for _, du in { -1.25, 1.25 } do
		Dress.box(F, "BannerPost105", 3.05 + du, 10.48, -1.42, 0.06, 0.56, 0.06, {
			color = rgb(138, 142, 148),
			material = METAL,
		})
	end
	Dress.sign(F, 3.05, 10.68, -1.42, 3.00, 0.62, rgb(232, 238, 244), {
		{
			text = "너만을 위한 특별한 수학",
			color = rgb(52, 104, 178),
			sy = 0.70,
			thick = 0.02,
		},
	}, { lit = true })

	-- 좌·우·배면 입체 창호 + 배관·실외기·배기구 + 옥상 설비
	for _, f in { L, R, B } do
		for _, v in { 5.2, 8.7 } do
			richWindow(f, -2.2, v, 1.4, 1.2, frame, glass)
			richWindow(f, 2.0, v, 1.4, 1.2, frame, glass)
		end
		exhaustVent(f, 0, 5.6, 0.04)
	end
	utilityStack(L, -b.D / 2 + 0.55, 0.2, TOP - 0.3, 0.04)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.04)
	acUnitAssembly(B, 1.8, 0.12, 0.04, false)
	Dress.mass(
		F,
		"RoofCap",
		-h - 0.1,
		h + 0.1,
		TOP,
		TOP + 0.18,
		1.4,
		b.D + 0.1,
		{ color = rgb(88, 90, 96), material = METAL }
	)
	-- 105번지는 좌측 Tower(12.0m)가 실존 계단탑이므로 옥상에는 물탱크·가대·배기관만 중복 없이 배치
	local cap105: Dress.Look = { color = rgb(88, 90, 96), material = METAL }
	local st105: Dress.Look = { color = rgb(188, 192, 198), material = METAL }
	local tx105, tz105 = 1.8, -b.D * 0.64
	for _, lx in { -0.46, 0.46 } do
		for _, lz in { -0.46, 0.46 } do
			Dress.box(F, "TankLeg", tx105 + lx, TOP + 0.54, tz105 + lz, 0.08, 0.72, 0.08, cap105)
		end
	end
	Dress.box(F, "TankFrame", tx105, TOP + 0.92, tz105, 1.24, 0.08, 1.24, cap105)
	local tank105 =
		Dress.box(F, "WaterTank", tx105, TOP + 1.66, tz105, 1.40, 1.24, 1.24, st105, true)
	tank105.Shape = Enum.PartType.Cylinder
	tank105.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local vp105 =
		Dress.box(F, "RoofVentPipe", -0.6, TOP + 0.62, -b.D * 0.55, 0.88, 0.11, 0.11, st105)
	vp105.Shape = Enum.PartType.Cylinder
	vp105.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	addPlate(F, -h + 0.95, 2.18, "105", 0.20)
end

-- ── 5. 강남1길 107: 명자네 막창시대 · 샤치 수입잡화 · 빠바복싱! ────────────────
-- 근거: Y0DghZSOqM:355 · jYCAUbCZqE:350
-- 참고: granite_panel(d84a1fb 자동 600mm 줄눈) → 수동 grid 제거, LeafyGrass 0건!
South["강남1길 107"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.5
	local ivory: Dress.Look = { color = rgb(174, 168, 158), family = "granite_panel" }
	local plinth: Dress.Look = { color = rgb(72, 72, 76), family = "granite_panel" }
	local ochre: Dress.Look = { color = rgb(196, 138, 48), family = "painted_concrete" }
	local frame, glass = rgb(80, 84, 88), rgb(104, 162, 160)
	local door = b.doorU or -3.9
	clearDoorAisle(model, F, door)

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, ivory)
	Dress.box(F, "BasePlinthF", h - 0.45, 0.14, 0.16, 0.90, 0.28, 0.06, plinth)
	Dress.wall(F, "Ivory1F", -h, h, 0, 3.4, 0.14, ivory, {
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.48 },
		{ u0 = door + 1.0, u1 = -0.35, v0 = 0.1, v1 = 2.5 },
		{ u0 = 0.35, u1 = h - 0.95, v0 = 0.1, v1 = 2.5 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "IvorySide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, ivory)
	end

	-- 1층 좌측: 명자네 막창시대(황토 기둥 + 통행 출입문 보존 + 코발트 리브 차양 + 원형 돌출 간판)
	for _, u in { -h + 0.25, -0.02 } do
		Dress.box(F, "OchrePillar", u, 1.7, 0.2, 0.5, 3.4, 0.14, ochre)
	end
	Dress.box(F, "OchreBeam", -h / 2, 4.05, 0.2, h + 0.2, 0.14, 0.24, ochre)
	shopDoorTrim(F, door, INK, rgb(48, 50, 56), true)
	glazing(F, door + 1.0, -0.35, 2.5, 3, INK, rgb(64, 68, 72))
	Dress.sign(F, -1.65, 1.5, 0.26, 1.75, 0.82, nil, {
		{
			text = '명자네\n<font color="#E04030">막창시대</font>',
			color = rgb(240, 206, 120),
			sy = 0.90,
			thick = 0.025,
		},
	}, { lit = false })
	board(F, -h / 2 - 0.05, 3.45, h - 0.2, 1.05, rgb(36, 36, 42), {
		{ text = "❀", color = rgb(236, 150, 50), x = 0.12, sx = 0.12, sy = 0.50 },
		{
			text = "명자네",
			color = WHITE,
			x = 0.36,
			sx = 0.32,
			y = 0.44,
			sy = 0.68,
			thick = 0.025,
		},
		{
			text = "막창시대",
			color = rgb(222, 48, 44),
			x = 0.72,
			sx = 0.38,
			y = 0.52,
			sy = 0.70,
			thick = 0.025,
		},
	}, { lit = true })
	-- 좌측 원형 돌출 간판(Y0DghZSOqM:355 좌단 실측 — OchrePillar에 브래킷 암으로 고정)
	Dress.box(F, "RoundBladeArm107", -h - 0.06, 2.95, 0.20, 0.20, 0.08, 0.08, {
		color = rgb(44, 48, 54),
		material = METAL,
	})
	local disc = Dress.box(F, "RoundBlade107", -h - 0.18, 2.95, 0.34, 0.12, 0.64, 0.64, {
		color = rgb(36, 38, 42),
		material = METAL,
	})
	disc.Shape = Enum.PartType.Cylinder
	ribbedAwning(F, -h / 2, 2.90, h - 0.10, 1.25, 0.40, rgb(42, 114, 192))

	-- 1층 우측: 샤치 수입잡화 전문점(자홍 간판 + 갈색 리브 차양 + 매트·진열 상품 완전 분리 + PBR 꽃화분 — LeafyGrass 0건!)
	glazing(F, 0.35, h - 0.95, 2.5, 4, rgb(120, 112, 104), rgb(82, 82, 84))
	Dress.box(F, "ShachiMat", 0.92, 0.014, 0.42, 1.05, 0.02, 0.46, {
		color = rgb(62, 54, 48),
		material = Enum.Material.Fabric,
	})
	board(F, h / 2 - 0.45, 3.75, 4.35, 1.38, rgb(214, 24, 104), {
		{
			text = "수입잡화 전문점",
			color = WHITE,
			x = 0.22,
			y = 0.16,
			sx = 0.36,
			sy = 0.18,
		},
		{ text = "샤치", color = INK, y = 0.54, sy = 0.72, thick = 0.03 },
	}, { lit = true })
	ribbedAwning(F, h / 2 + 0.08, 2.95, h - 0.3, 1.32, 0.46, rgb(98, 68, 52))
	for i = 0, 4 do
		Dress.box(F, "Goods", 1.75 + i * 0.58, 0.28, 0.48, 0.44, 0.50, 0.36, {
			color = ({
				rgb(206, 60, 80),
				rgb(236, 226, 206),
				rgb(120, 170, 90),
				rgb(228, 170, 60),
				rgb(150, 100, 160),
			})[i + 1],
		})
	end
	pottedPlant(F, 4.65, 0.0, 0.48, 0.80, rgb(164, 96, 68), "azalea", rgb(216, 86, 116))
	pottedPlant(F, 5.14, 0.0, 0.48, 0.76, rgb(216, 212, 204), "pot_plant")
	cctvCam(F, 0.0, 3.12, 0.18)

	-- 2층 빠바복싱!(유리 글씨 + 좌우 흰 안내판 + 로열블루 간판 + 5등 간판조명)
	richWindow(F, -0.2, 5.35, 9.8, 1.60, rgb(214, 214, 212), rgb(66, 98, 96), {
		cols = 6,
		sillCol = rgb(186, 182, 174),
	})
	Dress.sign(F, 0.1, 5.60, 0.16, 6.4, 0.46, nil, {
		{
			text = "근력 · 근지구력 심폐기능 향상 / 다이어트 전문",
			color = WHITE,
			sx = 1,
			sy = 0.90,
			thick = 0.02,
		},
	}, { lit = false })
	Dress.sign(F, -4.25, 5.35, 0.16, 1.5, 1.4, rgb(234, 232, 230), {
		{
			text = "복싱핏\n머슬핏\n크로스핏\n토탈",
			color = rgb(190, 60, 70),
			sy = 0.72,
		},
	}, { lit = false })
	Dress.sign(
		F,
		3.95,
		5.35,
		0.16,
		1.4,
		1.4,
		rgb(234, 232, 230),
		{ { text = "키즈복싱", color = rgb(190, 60, 70), sy = 0.24 } },
		{ lit = false }
	)
	board(F, -0.5, 7.0, 7.0, 1.15, rgb(28, 58, 164), {
		{ text = "빠바복싱!", color = WHITE, x = 0.38, sx = 0.60, sy = 0.74, thick = 0.04 },
		{
			text = "키즈복싱 · 성장운동\n체력증진 · 별관",
			color = WHITE,
			x = 0.83,
			sx = 0.28,
			sy = 0.56,
		},
	}, { lit = true, lamps = 5 })

	-- 3층 7칸 창 + 좌·우·배면 입체 창호·배관·실외기·배기구 + 옥상 설비
	richWindow(F, -0.1, 9.05, 10.2, 1.60, rgb(196, 200, 200), glass, { cols = 7 })
	for _, f in { L, R, B } do
		for _, v in { 5.3, 8.9 } do
			for _, u in { -3.6, 0.2, 3.8 } do
				richWindow(f, u, v, 1.4, 1.2, frame, glass)
			end
		end
		exhaustVent(f, 0, 7.1, 0.04)
	end
	utilityStack(L, -b.D / 2 + 0.55, 0.2, TOP - 0.3, 0.04)
	utilityStack(B, -h + 0.55, 0.2, TOP - 0.3, 0.04)
	acUnitAssembly(B, -2.4, 0.12, 0.04, false)
	acUnitAssembly(B, 2.4, 0.12, 0.04, false)
	addRoofFinish(b, TOP, ivory, rgb(120, 122, 126), { stairU = 3.2, tankU = -2.6 })
	addPlate(F, h - 0.42, 2.15, "107", 0.18)
end

-- ── 6. 화성드림파크 2층 상가동(42.5m 8칸 + 중앙 유리 박공 아트리움 + 동측 블레이드·소나무 화단) ──
-- 근거: bSt5dO_vJS:145 · 4noeitrhWm:175 · 1itg-Lu9QI:175 · 4f73uObjbS:180 · rSYwnBn6oB:175 · 9y0LjhqMmT:255
South["화성드림파크"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 19.0 })
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 6.9
	local tile: Dress.Look = { color = rgb(178, 160, 140), family = "tile_large" }
	local plain: Dress.Look = { color = rgb(164, 150, 134), family = "painted_concrete" }
	local band: Dress.Look = { color = rgb(152, 116, 98), family = "tile_large" }
	local navy = rgb(46, 66, 98)
	local door = b.doorU or 19.0
	clearDoorAisle(model, F, door)

	local oldPier = model:FindFirstChild("ShellFrontPierL")
	if oldPier then
		oldPier:Destroy()
	end
	local westCollider =
		Dress.mass(F, "StorefrontColliderW", door + 0.85, h, 0, 2.45, 0, 0.2, plain)
	westCollider.Transparency = 1
	westCollider.CastShadow = false
	westCollider.CanQuery = false

	Dress.mass(F, "UpperMass", -h, h, 3.4, TOP, 0, b.D, tile)
	Dress.wall(F, "Tile1F", -h, h, 0, 3.4, 0.14, plain, {
		{ u0 = -20.6, u1 = -13.9, v0 = 0.1, v1 = 2.45 },
		{ u0 = -13.0, u1 = -9.8, v0 = 0.1, v1 = 2.5 },
		{ u0 = 17.8, u1 = h - 0.5, v0 = 0.02, v1 = 2.5 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "TileSide", -f.width / 2, f.width / 2, 0, 3.4, 0.12, tile)
		Dress.box(f, "BrownBand1", 0, 3.7, 0.02, f.width, 0.20, 0.05, band)
		Dress.box(f, "BrownBand2", 0, 4.1, 0.02, f.width, 0.10, 0.05, band)
	end
	-- 동측(L) 타일 수평 줄눈(9y0LjhqMmT:255 실측 — tile_large 면이므로 용접 줄눈 적용!)
	weldedSeams(
		L,
		"EastTileCourses",
		-L.width / 2 + 0.1,
		L.width / 2 - 0.1,
		0.5,
		TOP - 0.2,
		0.52,
		0.012,
		{
			color = rgb(164, 146, 128),
		}
	)
	for _, f in { F, B } do
		Dress.box(
			f,
			"Eave",
			0,
			TOP + 0.1,
			0.25,
			b.W + 0.7,
			0.22,
			0.75,
			{ color = rgb(120, 112, 104), family = "painted_concrete" }
		)
	end
	Dress.mass(
		F,
		"RoofDeck",
		-h,
		h,
		TOP,
		TOP + 0.2,
		0,
		b.D,
		{ color = rgb(120, 126, 118), family = "painted_concrete" }
	)

	-- 1층 기둥 & 화강석 진입 단차(ShopStep)
	for _, u in { h - 0.2, 17.5, 12.5, 7.4, 0.8, -3.0, -7.2, -13.5, -h + 0.2 } do
		Dress.box(F, "Column", u, 1.7, 0.20, 0.42, 3.4, 0.20, plain)
	end
	local steps: Dress.Look = { color = rgb(152, 148, 142), family = "granite_panel" }
	for _, r in { { 7.5, 17.4 }, { -13.3, -3.1 } } do
		Dress.box(F, "ShopStep", (r[1] + r[2]) / 2, 0.07, 0.55, r[2] - r[1], 0.14, 0.8, steps, true)
	end
	local alu = rgb(186, 192, 196)
	local aluLook: Dress.Look = { color = alu, material = METAL }

	-- ── Bay 1 (서쪽 끝): 화성세탁소 (실내 출입문 u=19.0 100% 개방!) + 서단 '릴리' ──
	local dL, dR = door - 0.85, door + 0.85
	if dL - 17.8 > 0.15 then
		Dress.pane(F, (17.8 + dL) / 2, 1.3, dL - 17.8, 2.4, rgb(120, 146, 150), 0.45)
	end
	if (h - 0.5) - dR > 0.15 then
		glazing(F, dR, h - 0.5, 2.5, 2, alu, rgb(120, 146, 150))
	end
	Dress.box(F, "ShopMullion", 17.8, 1.3, 0.19, 0.07, 2.5, 0.08, aluLook)
	Dress.box(
		F,
		"ShopMullion",
		(17.8 + h - 0.5) / 2,
		2.5,
		0.19,
		h - 0.5 - 17.8,
		0.07,
		0.08,
		aluLook
	)
	shopDoorTrim(F, door, alu, rgb(56, 58, 62), true)
	board(
		F,
		19.1,
		3.42,
		3.1,
		0.95,
		rgb(52, 54, 122),
		{ { text = "화성세탁소", color = WHITE, sy = 0.72, thick = 0.03 } },
		{ lit = true }
	)
	-- 서쪽 끝 소형 간판 '릴리'(bSt5dO_vJS:145 Level-L 실측!)
	board(
		F,
		h - 0.95,
		3.18,
		0.78,
		0.62,
		rgb(186, 182, 178),
		{ { text = "릴리", color = rgb(58, 54, 52), sy = 0.66, thick = 0.02 } },
		{ lit = false }
	)
	ribbedAwning(F, 19.1, 2.82, 3.2, 0.88, 0.30, rgb(28, 88, 74))
	Dress.sign(
		F,
		20.15,
		1.30,
		0.24,
		0.76,
		0.85,
		rgb(232, 236, 236),
		{ { text = "화성\n세탁", color = rgb(52, 54, 122), sy = 0.72 } },
		{ lit = false }
	)

	-- ── Bay 2: 33떡볶이 안동점 / 2층 유니시티 BIOS LIFE ──
	glazing(F, 12.8, 17.2, 2.5, 4, rgb(150, 60, 36), rgb(72, 62, 60), true)
	Dress.box(F, "TteokMat", 15.0, 0.15, 0.55, 1.05, 0.02, 0.44, {
		color = rgb(62, 56, 54),
		material = Enum.Material.Fabric,
	})
	for i, c in { rgb(188, 40, 36), rgb(66, 46, 40), rgb(226, 196, 120) } do
		Dress.sign(F, 12.6 + i * 1.15, 1.32, 0.24, 0.85, 1.38, c, {
			{
				text = ({ "떡볶이", "튀김\n순대", "세트\n메뉴" })[i],
				color = if i == 3 then INK else WHITE,
				sy = 0.36,
			},
		}, { lit = false })
	end
	board(F, 15.0, 3.55, 4.7, 1.25, rgb(238, 232, 230), {
		{ text = "33", color = rgb(196, 40, 44), x = 0.40, sx = 0.24, sy = 0.72, thick = 0.03 },
		{ text = "떡볶이", color = INK, x = 0.68, sx = 0.34, sy = 0.58, thick = 0.025 },
		{
			text = "안동점",
			color = rgb(110, 106, 104),
			x = 0.90,
			y = 0.84,
			sx = 0.14,
			sy = 0.18,
		},
	}, { lit = true })
	ribbedAwning(F, 15.0, 2.82, 4.8, 0.96, 0.34, rgb(168, 34, 50))
	board(F, 15.0, 4.72, 4.6, 0.86, rgb(96, 150, 204), {
		{ text = "유니시티", color = WHITE, x = 0.70, sx = 0.48, sy = 0.68, thick = 0.025 },
		{ text = "BIOS LIFE", color = rgb(228, 240, 250), x = 0.28, sx = 0.36, sy = 0.36 },
	}, { lit = true })
	acUnitAssembly(F, 12.25, 0.14, 0.26, false)

	-- ── Bay 3: 다모음 무인카페 / 2층 교원비즈니스센터 ──
	glazing(F, 7.8, 12.2, 2.3, 4, alu, rgb(120, 156, 158), true)
	Dress.sign(
		F,
		10.0,
		2.50,
		0.30,
		4.4,
		0.40,
		rgb(206, 62, 44),
		{ { text = "24시간     멀티시스템     무인카페", color = WHITE, sy = 0.70 } },
		{ lit = true }
	)
	Dress.sign(
		F,
		11.7,
		1.30,
		0.26,
		0.80,
		1.20,
		nil,
		{ { text = "커피\n먹고\n갈래", color = WHITE, sy = 0.90 } },
		{ lit = false }
	)
	board(F, 10.0, 3.55, 4.7, 1.25, rgb(240, 240, 238), {
		{ text = "●", color = rgb(86, 58, 44), x = 0.20, sx = 0.20, sy = 0.80 },
		{ text = "●", color = rgb(240, 200, 60), x = 0.50, sx = 0.20, sy = 0.80 },
		{ text = "●", color = rgb(226, 104, 56), x = 0.80, sx = 0.20, sy = 0.80 },
		{ text = "다모음 무인카페", color = INK, x = 0.50, y = 0.52, sx = 0.18, sy = 0.20 },
	}, { lit = true })
	ribbedAwning(F, 10.0, 2.86, 4.8, 0.80, 0.22, rgb(28, 74, 70))
	board(F, 10.0, 4.72, 4.6, 0.86, rgb(64, 92, 178), {
		{
			text = "교원비즈니스센터",
			color = WHITE,
			x = 0.58,
			sx = 0.72,
			sy = 0.66,
			thick = 0.025,
		},
		{ text = "KYO\nWON", color = rgb(236, 130, 90), x = 0.12, sx = 0.14, sy = 0.70 },
	}, { lit = true })

	-- ── Bay 4 (중앙 아트리움): 깻잎막회 + 이엘 피아노 교습소 + 2층 유리 박공 아트리움 ──
	Dress.box(
		F,
		"RecessTile",
		4.1,
		1.5,
		0.16,
		6.2,
		3.0,
		0.04,
		{ color = rgb(150, 136, 116), family = "tile_large" }
	)
	richDoor(F, 1.9, 0.04, 0.20, 1.48, 2.28, navy, rgb(120, 126, 132), { glass = true })
	Dress.sign(F, 5.9, 1.32, 0.22, 1.58, 1.78, rgb(44, 66, 128), {
		{ text = "UNICITY", color = WHITE, y = 0.14, sy = 0.16 },
		{ text = "유니시티\n건강 상담", color = WHITE, y = 0.56, sy = 0.36 },
	}, { lit = false })
	-- 리세스 내부 벤치 + 노란 상자 + 배달 스쿠터(1itg-Lu9QI:175 실측!)
	Dress.box(F, "Bench", 3.6, 0.35, 0.56, 1.5, 0.09, 0.44, {
		color = rgb(120, 84, 56),
		material = WOOD,
	})
	for _, u in { 3.0, 4.2 } do
		Dress.box(F, "BenchLeg", u, 0.16, 0.56, 0.08, 0.32, 0.40, { color = INK, material = METAL })
	end
	Dress.box(F, "RecessCrate", 2.9, 0.62, 0.56, 0.46, 0.44, 0.36, {
		color = rgb(228, 186, 46),
		material = Enum.Material.SmoothPlastic,
	})
	parkedScooter(F, 4.55, 0.0, 0.62, rgb(42, 46, 54), false)
	wallLantern(F, 4.1, 2.86, 0.18)
	cctvCam(F, 0.95, 2.85, 0.20)

	board(F, 3.2, 3.50, 4.7, 1.20, rgb(56, 52, 108), {
		{ text = "◎", color = rgb(210, 214, 226), x = 0.14, sx = 0.18, sy = 0.72 },
		{ text = "깻잎막회", color = WHITE, x = 0.56, sx = 0.60, sy = 0.72, thick = 0.03 },
		{
			text = "안동점",
			color = rgb(216, 218, 228),
			x = 0.90,
			y = 0.32,
			sx = 0.14,
			sy = 0.20,
		},
	}, { lit = true })
	board(
		F,
		6.5,
		3.40,
		1.7,
		1.0,
		rgb(214, 214, 232),
		{ { text = "이엘 피아노\n교습소", color = rgb(60, 58, 80), sy = 0.68 } },
		{ lit = true }
	)

	-- 중앙 유리 박공 아트리움(SPM 정확 사용!)
	local a0, a1 = 0.8, 7.4
	local am, aw = (a0 + a1) / 2, a1 - a0
	Dress.mass(F, "AtriumWall", a0, a1, 4.2, 8.6, -0.35, 4.5, tile)
	local front: Dress.Face = {
		cf = F.cf * CFrame.new(V(am, 0, 0.35) * SPM),
		width = aw,
		parent = F.parent,
	}
	Dress.gable(front, "AtriumGable", 8.6, aw, 1.2, 4.8, tile)
	Dress.pitched(front, aw, 4.8, 8.6, 1.2, 0.25, { color = rgb(110, 102, 96), material = METAL })
	Dress.box(
		front,
		"AtriumGlass",
		0,
		6.8,
		0.04,
		aw - 1.2,
		3.2,
		0.05,
		{ color = rgb(122, 156, 176), reflect = 0.28 }
	)
	for i = 0, 6 do
		Dress.box(
			front,
			"AtriumBar",
			-(aw - 1.2) / 2 + (aw - 1.2) * i / 6,
			6.8,
			0.09,
			0.08,
			3.2,
			0.06,
			{ color = rgb(214, 216, 214), material = METAL }
		)
	end
	for i = 0, 3 do
		Dress.box(
			front,
			"AtriumBar",
			0,
			5.2 + i * 3.2 / 3,
			0.09,
			aw - 1.2,
			0.08,
			0.06,
			{ color = rgb(214, 216, 214), material = METAL }
		)
	end

	-- ── Bay 5: 오레시피 ──
	glazing(F, -2.7, 0.5, 2.5, 3, INK, rgb(66, 74, 78), true)
	Dress.box(F, "OrecipeMat", -1.1, 0.014, 0.45, 1.05, 0.02, 0.46, {
		color = rgb(58, 54, 52),
		material = Enum.Material.Fabric,
	})
	board(F, -1.1, 3.55, 3.5, 1.15, rgb(240, 236, 232), {
		{ text = "◉", color = rgb(222, 74, 50), x = 0.14, y = 0.32, sx = 0.16, sy = 0.52 },
		{
			text = "오레시피",
			color = rgb(150, 34, 36),
			x = 0.66,
			y = 0.60,
			sx = 0.56,
			sy = 0.62,
			thick = 0.03,
		},
	}, { lit = true })
	ribbedAwning(F, -1.1, 2.86, 3.6, 0.88, 0.24, rgb(120, 44, 44))
	Dress.box(F, "OrecipeCrate", -2.55, 0.24, 0.52, 0.48, 0.44, 0.36, {
		color = rgb(232, 198, 54),
		material = Enum.Material.SmoothPlastic,
	})

	-- ── Bay 6: 정하한우 ──
	glazing(F, -6.9, -3.3, 2.5, 3, rgb(130, 104, 74), rgb(78, 76, 74), true)
	Dress.box(F, "HanwooMat", -5.5, 0.15, 0.55, 1.10, 0.02, 0.46, {
		color = rgb(52, 48, 46),
		material = Enum.Material.Fabric,
	})
	Dress.sign(F, -4.3, 1.12, 0.26, 1.55, 0.92, rgb(236, 228, 214), {
		{
			text = "불고기 · 양념\n국거리 · 구이\n선물세트 · 전국택배",
			color = rgb(130, 40, 40),
			sy = 0.64,
		},
	}, { lit = false })
	board(
		F,
		-5.1,
		4.08,
		3.9,
		1.35,
		rgb(48, 46, 48),
		{ { text = "정하한우", color = rgb(222, 220, 214), sy = 0.72, thick = 0.025 } },
		{ lit = true }
	)
	ribbedAwning(F, -5.1, 3.18, 4.1, 1.05, 0.38, rgb(168, 34, 46))

	-- ── Bay 7: Pandahouse 판다하우스 ──
	glazing(F, -13.0, -9.8, 2.5, 3, INK, rgb(76, 98, 96))
	glazing(F, -9.7, -7.5, 2.5, 2, INK, rgb(76, 98, 96), true)
	Dress.box(F, "PandaMat", -11.4, 0.15, 0.55, 1.18, 0.02, 0.48, {
		color = rgb(48, 52, 50),
		material = Enum.Material.Fabric,
	})
	board(F, -10.3, 4.0, 5.2, 1.30, rgb(236, 240, 200), {
		{
			text = '<font color="#D8443C">P</font><font color="#5AA048">a</font><font color="#E0A030">n</font><font color="#D8443C">d</font><font color="#4878B8">a</font><font color="#5AA048">house</font>',
			color = rgb(90, 160, 72),
			x = 0.56,
			y = 0.40,
			sx = 0.74,
			sy = 0.64,
			thick = 0.025,
		},
		{
			text = "판다하우스 · 어린이 간식",
			color = rgb(190, 60, 60),
			y = 0.84,
			sy = 0.18,
		},
	}, { lit = true })
	ribbedAwning(F, -10.3, 3.15, 5.8, 1.05, 0.38, rgb(26, 98, 80))
	for i = 0, 3 do
		local c = if i == 0 or i == 3 then rgb(214, 214, 70) else rgb(232, 142, 56)
		Dress.box(F, "RoundChair", -9.6 + i * 0.6, 0.5, 0.65, 0.42, 0.06, 0.42, { color = c })
		Dress.box(F, "ChairBack", -9.6 + i * 0.6, 0.78, 0.48, 0.42, 0.42, 0.05, { color = c })
		Dress.box(F, "ChairLeg", -9.6 + i * 0.6, 0.3, 0.65, 0.3, 0.36, 0.3, {
			color = rgb(150, 154, 158),
			material = METAL,
		})
	end

	-- ── Bay 8 (동쪽 끝): 과일가게 ──
	glazing(F, -20.6, -13.9, 2.45, 4, rgb(104, 58, 44), rgb(96, 84, 72), true)
	ribbedAwning(F, (-h - 13.5) / 2, 2.95, 7.2, 1.05, 0.38, rgb(104, 58, 44))
	for i, t in { "참외", "토마토\n세일", "딸기" } do
		Dress.sign(
			F,
			-15.7 + i * 0.75,
			0.95,
			0.62,
			0.62,
			0.80,
			if i == 2 then rgb(236, 240, 226) else rgb(196, 222, 90),
			{ { text = t, color = rgb(40, 90, 50), sy = 0.60, thick = 0.02 } },
			{ lit = false }
		)
	end
	for i = 0, 4 do
		Dress.box(
			F,
			"FruitCrate",
			-20.4 + i * 0.52,
			0.3,
			0.62,
			0.48,
			0.30,
			0.36,
			{ color = rgb(176, 140, 96), material = WOOD }
		)
		Dress.box(F, "Fruit", -20.4 + i * 0.52, 0.48, 0.62, 0.42, 0.12, 0.30, {
			color = ({
				rgb(240, 208, 60),
				rgb(208, 50, 44),
				rgb(226, 120, 50),
				rgb(206, 48, 60),
				rgb(240, 208, 60),
			})[i + 1],
		})
	end

	-- ── 2층 창호(석재 창대 + 빗물 얼룩) + 서단 '이엘 피아노 교습소' 유리 데칼(bSt5dO_vJS:145 실측!) ──
	local function upper(u: number, w: number, n: number)
		richWindow(F, u, 5.95, w, 1.35, rgb(206, 208, 206), navy, {
			cols = n,
			wOff = 0.02,
			sillCol = rgb(166, 128, 108),
		})
	end
	upper(19.3, 3.0, 3)
	upper(13.7, 1.7, 2)
	upper(16.2, 1.7, 2)
	upper(8.7, 1.7, 2)
	upper(11.2, 1.7, 2)
	upper(-1.1, 2.4, 2)
	upper(-4.4, 2.2, 2)
	upper(-6.6, 1.2, 1)
	upper(-10.4, 4.2, 3)
	upper(-17.0, 5.0, 3)

	-- 2층 서쪽 끝 'Piano Class / 이엘 피아노 교습소' 창문 데칼(bSt5dO_vJS:145 Level-L 실측, 전화번호 제외!)
	Dress.sign(F, 18.25, 5.95, 0.12, 0.92, 1.22, rgb(212, 216, 222), {
		{ text = "Piano\nClass", color = rgb(58, 62, 74), sy = 0.56 },
	}, { lit = false })
	Dress.sign(F, 20.15, 5.95, 0.12, 1.48, 1.22, rgb(228, 232, 236), {
		{ text = "이엘 피아노 교습소", color = rgb(52, 54, 68), sy = 0.34, thick = 0.02 },
	}, { lit = false })
	for _, s in
		{
			{ 8.3, "라\n이\n프", rgb(196, 60, 80) },
			{ 9.1, "렌\n탈", rgb(40, 60, 140) },
			{ 10.8, "여\n행", rgb(40, 120, 70) },
			{ 11.6, "건\n강", rgb(196, 60, 80) },
			{ 13.3, "혈\n관", rgb(196, 60, 80) },
			{ 14.1, "면\n역", rgb(40, 60, 140) },
			{ 15.8, "비\n만", rgb(196, 60, 80) },
			{ 16.6, "해\n독", rgb(40, 120, 70) },
		} :: { any }
	do
		Dress.sign(
			F,
			s[1],
			5.95,
			0.12,
			0.60,
			1.20,
			rgb(228, 232, 238),
			{ { text = s[2], color = s[3], sy = 0.84, thick = 0.02 } },
			{ lit = false }
		)
	end

	-- ── 동측 박공면(L, 9y0LjhqMmT:255 Level-L 실측!): 2단 세로 돌출 간판 + 화단·침엽수 3그루 + 공원등 ──
	Dress.blade(L, L.width / 2 - 0.16, 5.55, 0.72, 2.25, rgb(224, 224, 226), {
		{
			text = "수\n학\n교\n습\n소",
			color = rgb(44, 46, 54),
			y = 0.42,
			sy = 0.68,
			thick = 0.02,
		},
		{ text = "초·중·고 수학전문", color = rgb(78, 82, 92), y = 0.88, sy = 0.14 },
	})
	Dress.blade(L, L.width / 2 - 0.16, 3.05, 0.72, 2.45, rgb(242, 240, 236), {
		{ text = "팬더\n하우스", color = rgb(36, 38, 42), y = 0.36, sy = 0.42, thick = 0.025 },
		{
			text = "떡볶이 &amp; 와플\n생과일주스",
			color = rgb(178, 36, 44),
			y = 0.78,
			sy = 0.24,
		},
	})
	-- 동측 벽 앞 어두운 화단턱 + 원뿔 침엽수 3그루 + 회양목 + 클래식 은색 공원등 + 배관
	Dress.box(L, "EastPlanterCurb", -0.2, 0.14, 0.46, L.width - 1.2, 0.28, 0.88, {
		color = rgb(94, 84, 76),
		family = "slate_stone",
	}, true)
	for _, eu in { -3.0, -0.3, 2.4 } do
		local treeCF = L.cf * CFrame.new(V(eu, 0.24, 0.48) * SPM)
		MeshTemplates.placeShrub(L.parent, {
			positionM = treeCF.Position / SPM,
			sizeM = V(1.35, 2.55, 1.35),
			yawRad = eu * 1.1,
			kind = "pine_dwarf",
			color = rgb(52, 96, 46),
			role = "LandmarkShrub",
			name = "EastConifer",
			canCollide = false,
			castShadow = true,
			sinkM = 0.04,
		})
	end
	pottedPlant(L, -1.65, 0.24, 0.50, 0.82, rgb(124, 118, 110), "boxwood")
	pottedPlant(L, 1.05, 0.24, 0.50, 0.82, rgb(124, 118, 110), "boxwood")
	-- 은색 클래식 공원 가로등(9y0LjhqMmT:255 중앙 실측!)
	local lampP = Dress.box(L, "EastLampPost", -1.65, 1.95, 0.85, 3.6, 0.10, 0.10, {
		color = rgb(188, 192, 196),
		material = METAL,
	})
	lampP.Shape = Enum.PartType.Cylinder
	lampP.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	Dress.box(L, "EastLampArm", -1.78, 3.72, 0.85, 0.34, 0.06, 0.06, {
		color = rgb(188, 192, 196),
		material = METAL,
	})
	Dress.box(L, "EastLampHead", -1.92, 3.68, 0.85, 0.38, 0.18, 0.38, {
		color = rgb(54, 58, 64),
		material = METAL,
	})
	Dress.box(L, "EastLampBulb", -1.92, 3.52, 0.85, 0.20, 0.22, 0.20, {
		color = WARM_BULB,
		material = NEON,
	})
	utilityStack(L, -L.width / 2 + 0.55, 0.2, TOP - 0.3, 0.04)

	-- ── 서측(R) · 배면(B) 입체 창호 + 배관·실외기·배기구·보조출입문 + 옥상 설비 ──
	richWindow(R, 0, 5.7, 2.4, 1.3, rgb(206, 208, 206), navy, { cols = 2 })
	Dress.box(
		R,
		"SideGlass",
		1.8,
		1.3,
		0.16,
		4.0,
		2.2,
		0.03,
		{ color = rgb(120, 146, 150), reflect = 0.14 }
	)
	utilityStack(R, -R.width / 2 + 0.55, 0.2, TOP - 0.3, 0.04)
	acUnitAssembly(R, -2.2, 0.12, 0.05, false)
	for i = 0, 8 do
		richWindow(B, -18 + i * 4.5, 5.7, 2.4, 1.3, rgb(206, 208, 206), navy, { cols = 2 })
	end
	for _, bu in { -14.0, 14.0 } do
		richDoor(B, bu, 0.04, 0.06, 1.05, 2.15, rgb(88, 92, 98), INK)
		utilityStack(B, bu - 1.4, 0.2, TOP - 0.3, 0.04)
		acUnitAssembly(B, bu + 1.6, 0.12, 0.05, false)
	end
	addRoofFinish(b, TOP, tile, rgb(116, 110, 102), {
		skipParapet = true,
		stairU = -14.5,
		tankU = 14.5,
	})
end

return South
