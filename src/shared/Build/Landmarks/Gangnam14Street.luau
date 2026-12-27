--!strict
-- 강남14길 외부 도로 생활감·가로시설물 (BACKLOG H7).
-- 근거: 네이버 거리뷰 (2026-12-27 열람, g14_s4_street · g14_s5_extra):
--   xZonsIN3rr · ZyBL5Yr19N · 744SlLGg3L · oCJQwE2NQc · lNmk7o_s65 · DIwzSWXf7W ·
--   m_3rSVwqzB · Wc12EAxakF · rVRjs8y3Pq · xlB5q_biX6 · H1BvaZocR8 · FwxvzuvHTj.
-- 설계 원칙:
--   * 주간선 4구간(폭 9.5~15.0m: NorthLeg · EWConn · MidNorth · SWLeg)은 실물에 적갈색 인터로킹 보도블록과
--     화강석 연석이 존재하므로 중블록 보도를 철거하지 않고 실물 톤(rgb(138,104,96) + RoPavingBlock)으로
--     재도색하며 비실재 가로 잡물·진입로 침범 담장만 정리한다.
--   * 좁은 5.5m 횡단골목(CrossAlley, z=+9..+44) 중블록(교차로 >= 9.5m 이격)의 비실재 키트 보도만 제거하고
--     평탄 L형 콘크리트 측구를 깐다.
--   * 모든 13개 교차로(>= 9.5m, 주차차량 >= 10.0m) · BendSpur · DistrictBounds · 모든 건물/진입로 ·
--     VacantLots 와 0건 겹침. 구형 관목·전화번호·차량번호·URL·상표 도안 0건.

local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete
local SMOOTH = Enum.Material.SmoothPlastic
local PAVEMENT = Enum.Material.Pavement
local GRANITE = Enum.Material.Granite

local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)
local WALK_TOP = 0.33 -- Streetscape 보도 윗면(m)

local PAVER_BRICK = rgb(138, 104, 96)
local APRON_BRICK = rgb(148, 100, 88)
local APRON_PAD = rgb(136, 128, 122)
local CURB_GRANITE = rgb(156, 154, 148)
local GUTTER_CONCRETE = rgb(146, 144, 138)
local GUTTER_CHANNEL = rgb(92, 92, 88)
local HUMP_BASE = rgb(62, 64, 68)
local HUMP_YELLOW = rgb(234, 184, 34)
local HUMP_WHITE = rgb(240, 240, 236)
local FENCE_GREEN = rgb(44, 120, 68)
local GRATE_IRON = rgb(66, 70, 74)
local MANHOLE_IRON = rgb(78, 80, 84)
local POLE_CONCRETE = rgb(164, 162, 158)
local LAMP_DARK = rgb(54, 58, 64)
local LAMP_GLOW = rgb(255, 236, 200)
local SIGN_BLUE = rgb(24, 72, 138)
local SIGN_RED = rgb(196, 44, 42)
local CONE_ORANGE = rgb(228, 76, 32)
local BEAR_YELLOW = rgb(236, 190, 38)
local WHITE = rgb(244, 244, 240)
local INK = rgb(30, 32, 36)
local SOIL_DARK = rgb(86, 72, 56)

type Seg = {
	name: string,
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	right: Vector3, -- 진행 방향(a->b) 기준 오른쪽 법선
	len: number,
	width: number,
	half: number,
	walk: number,
}

local function makeSeg(
	name: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	width: number,
	walk: number
): Seg
	local a = V(x0, 0, z0)
	local b = V(x1, 0, z1)
	local d = b - a
	local len = d.Magnitude
	local dir = d / len
	local right = V(-dir.Z, 0, dir.X)
	return {
		name = name,
		a = a,
		b = b,
		dir = dir,
		right = right,
		len = len,
		width = width,
		half = width * 0.5,
		walk = walk,
	}
end

-- Data/RoadNetwork.luau 강남14길 검증 세그먼트 (BendSpur 는 교차로 보호구역으로 미접촉)
local NORTH_LEG = makeSeg("NorthLeg", 492.85, -269.30, 509.95, -121.68, 9.5, 2.75) -- +right=W(16·28·34), -right=E
local EW_CONN = makeSeg("EWConn", 454.17, -115.30, 509.95, -121.68, 15.0, 3.95) -- +right=S, -right=N(34)
local MID_NORTH = makeSeg("MidNorth", 509.95, -121.68, 513.34, -56.60, 11.5, 3.00) -- +right=W(4454·4452·52), -right=E
local SW_LEG_N = makeSeg("SWLegN", 508.33, -38.91, 494.88, 8.50, 9.5, 2.75) -- +right=W(56·62·66), -right=E(공터)
local SW_LEG_S = makeSeg("SWLegS", 494.88, 8.50, 456.00, 111.22, 9.5, 2.75) -- +right=W(66·세차장·76·4430), -right=E(65·성당·81·4428)
local CROSS_ALLEY = makeSeg("CrossAlley", 441.17, 9.77, 527.70, 42.09, 5.5, 1.25) -- +right=S, -right=N

local MAIN_SEGS: { Seg } = { NORTH_LEG, EW_CONN, MID_NORTH, SW_LEG_N, SW_LEG_S }
local ALL_SEGS: { Seg } = { NORTH_LEG, EW_CONN, MID_NORTH, SW_LEG_N, SW_LEG_S, CROSS_ALLEY }

-- 보호 교차로 중심 (반경 9.5m 이내는 Claude H8 전담이므로 일절 수정·배치 금지)
local JUNCTIONS: { Vector3 } = {
	V(492.85, 0, -269.30), -- 북단 강남2길 교차로
	V(454.17, 0, -115.30), -- 충효로·강남5길 서단 교차로
	V(509.95, 0, -121.68), -- 북·동서·중북 삼거리
	V(513.34, 0, -56.60), -- 중북 남단 굽이 진입부
	V(508.33, 0, -38.91), -- 남서구간 북단 굽이
	V(514.84, 0, -34.26), -- 동측 지선 서단 교차로
	V(525.38, 0, -26.73), -- 동측 지선 강남13길 교차로
	V(489.60, 0, 22.80), -- 횡단골목 교차부(북측 기준)
	V(487.81, 0, 27.19), -- 횡단골목 × SWLeg 실교차점
	V(441.17, 0, 9.77), -- 횡단골목 서단 충효로 접속
	V(527.70, 0, 42.09), -- 횡단골목 동단 꺾임부
	V(472.45, 0, 67.76), -- 강남13길 T교차로
	V(456.00, 0, 111.22), -- 남단 충효로·강남10길 교차로
}
local JUNC_CLEAR = 9.5

-- 주간선 중블록에서 제거할 비실재 잡물(보도·연석은 절대 유지!)
local MAIN_CLUTTER = {
	"^TrashBin",
	"^Signal",
	"^PedSignal",
	"^FlexBollard",
	"^Hydrant",
	"^PotPlant",
	"^WallBrick",
	"^WallBlock",
	"^WallPlaster",
	"^WallCoping",
	"^WallStain",
	"^WallGate",
	"^Gate",
}

-- 5.5m 횡단골목 중블록에서 제거할 비실재 키트 보도·연석·잡물
local ALLEY_STRIP = {
	"^Sidewalk",
	"^Curb",
	"^Tactile",
	"^TrashBin",
	"^Signal",
	"^PedSignal",
	"^FlexBollard",
	"^Hydrant",
	"^PotPlant",
	"^WallBrick",
	"^WallBlock",
	"^WallPlaster",
	"^WallCoping",
	"^WallStain",
	"^WallGate",
	"^Gate",
}

local function matchesAny(name: string, pats: { string }): boolean
	for _, pat in pats do
		if string.find(name, pat) then
			return true
		end
	end
	return false
end

local function nearJunction(posM: Vector3, clearM: number?): boolean
	local r = clearM or JUNC_CLEAR
	local r2 = r * r
	for _, j in JUNCTIONS do
		local dx = posM.X - j.X
		local dz = posM.Z - j.Z
		if dx * dx + dz * dz < r2 then
			return true
		end
	end
	return false
end

local function segPoint(seg: Seg, s: number, across: number): Vector3
	return seg.a + seg.dir * s + seg.right * across
end

-- 로컬 +X = +seg.right(가로), 로컬 +Y = 위, 로컬 -Z = +seg.dir(도로 진행방향)
local function segFrame(seg: Seg, s: number, across: number, y: number): CFrame
	local p = segPoint(seg, s, across)
	local pos = V(p.X, y, p.Z) * SPM
	return CFrame.lookAt(pos, pos + seg.dir * SPM)
end

local function projSeg(seg: Seg, posM: Vector3): (number, number)
	local rel = V(posM.X - seg.a.X, 0, posM.Z - seg.a.Z)
	return rel:Dot(seg.dir), rel:Dot(seg.right)
end

local function onMainMidblock(posM: Vector3): boolean
	if nearJunction(posM, JUNC_CLEAR) then
		return false
	end
	if posM.Z < -250 or posM.X > 525 then
		return false
	end
	for _, seg in MAIN_SEGS do
		local s, t = projSeg(seg, posM)
		if s >= 2.0 and s <= seg.len - 2.0 and math.abs(t) <= seg.half + seg.walk + 0.9 then
			return true
		end
	end
	return false
end

local function onCrossAlleyMidblock(posM: Vector3): boolean
	if nearJunction(posM, JUNC_CLEAR) or posM.X > 525 then
		return false
	end
	local s, t = projSeg(CROSS_ALLEY, posM)
	local inSpan = (s >= 16.5 and s <= 39.5) or (s >= 60.0 and s <= 82.0)
	return inSpan and math.abs(t) <= CROSS_ALLEY.half + CROSS_ALLEY.walk + 0.8
end

local function onAnyGangnam14(posM: Vector3): boolean
	for _, seg in ALL_SEGS do
		local s, t = projSeg(seg, posM)
		if s >= -2.0 and s <= seg.len + 2.0 and math.abs(t) <= seg.half + seg.walk + 2.0 then
			return true
		end
	end
	return false
end

return function(district: Instance): number
	-- 멱등 보장
	local existing = district:FindFirstChild("Gangnam14Street")
	if existing then
		existing:Destroy()
	end
	local out = Instance.new("Folder")
	out.Name = "Gangnam14Street"
	out.Parent = district

	local count = 0

	local function boxAt(
		name: string,
		cf: CFrame,
		size: Vector3,
		color: Color3,
		mat: Enum.Material?,
		variant: string?,
		solid: boolean?,
		role: string?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = if solid ~= nil then solid else (size.Y > 0.25)
		p.CanTouch = false
		p.CanQuery = p.CanCollide
		p.Size = size * SPM
		p.CFrame = cf
		p.Color = color
		p.Material = mat or SMOOTH
		p.MaterialVariant = variant or ""
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CastShadow = size.Y > 0.32
		if role then
			p:SetAttribute("Role", role)
		end
		p.Parent = out
		count += 1
		return p
	end

	local function cylAt(
		name: string,
		posM: Vector3,
		baseY: number,
		h: number,
		dia: number,
		color: Color3,
		mat: Enum.Material,
		solid: boolean?,
		role: string?
	): Part
		local cf = CFrame.new(V(posM.X, baseY + h * 0.5, posM.Z) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		local p = boxAt(name, cf, V(h, dia, dia), color, mat, nil, solid, role)
		p.Shape = Enum.PartType.Cylinder
		return p
	end

	local function placeTree(kind: string, posM: Vector3, y: number, h: number, yaw: number)
		if not MeshTemplates.has(kind) then
			return
		end
		local _, added = MeshTemplates.place(kind, out, {
			positionM = V(posM.X, y, posM.Z),
			targetHeightM = h,
			yawRad = yaw,
			role = "Gangnam14Tree",
			canCollide = false,
			castShadow = true,
		})
		count += added
	end

	local function placeShrub(
		name: string,
		posM: Vector3,
		y: number,
		sizeM: Vector3,
		color: Color3,
		kind: MeshTemplates.ShrubKind,
		yawRad: number?
	)
		local _, added = MeshTemplates.placeShrub(out, {
			positionM = V(posM.X, y, posM.Z),
			sizeM = sizeM,
			yawRad = yawRad or 0,
			color = color,
			kind = kind,
			role = "Gangnam14Shrub",
			name = name,
			canCollide = false,
			castShadow = sizeM.Y > 0.45,
		})
		count += added
	end

	-- =========================================================================
	-- 0) 기존 Streetscape 스캔:
	--    (a) 주간선 중블록 보도블록 실물 적갈색 톤(rgb(138,104,96) + RoPavingBlock) 재도색
	--    (b) 주간선 비실재 잡물·진입로 침범 담장 정리 + 5.5m 횡단골목 중블록 비실재 보도 철거
	--    (c) 기존 전주/가로등 및 가로수 위치 수집(중복 배치 방지)
	-- =========================================================================
	local existingPoles: { Vector3 } = {}
	local existingTrees: { Vector3 } = {}
	local toRemove: { Instance } = {}

	local streetscape = district:FindFirstChild("Streetscape")
	if streetscape then
		for _, d in streetscape:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local posM = d.Position / SPM
			if posM.X < 435 or posM.X > 535 or posM.Z < -275 or posM.Z > 120 then
				continue
			end
			local nm = d.Name
			if
				string.find(nm, "UtilityPole")
				or string.find(nm, "LightPole")
				or string.find(nm, "StreetLamp")
				or string.find(nm, "LampPole")
				or nm == "LampLens"
				or nm == "PoleLampLens"
			then
				table.insert(existingPoles, posM)
				continue
			end
			if
				string.find(nm, "Trunk")
				or string.find(nm, "TreePit")
				or d:GetAttribute("Role") == "StreetTree"
			then
				table.insert(existingTrees, posM)
			end
			local parentName = if d.Parent then d.Parent.Name else ""
			if string.find(parentName, "강남14길") == nil then
				continue
			end
			if onCrossAlleyMidblock(posM) then
				if matchesAny(nm, ALLEY_STRIP) then
					table.insert(toRemove, d)
				end
			elseif onMainMidblock(posM) then
				if nm == "Sidewalk" and d.Material == PAVEMENT then
					d.Color = PAVER_BRICK
					d.Material = PAVEMENT
					d.MaterialVariant = "RoPavingBlock"
					count += 1
				elseif nm == "SidewalkBand" and d.Material == PAVEMENT then
					d.Color = rgb(112, 82, 76)
					d.Material = PAVEMENT
					d.MaterialVariant = "RoPavingBlock"
					count += 1
				elseif matchesAny(nm, MAIN_CLUTTER) then
					table.insert(toRemove, d)
				end
			end
		end
	end

	-- StreetLights / Roadside 의 기존 전주도 중복 방지 목록에 포함
	for _, folderName in { "StreetLights", "Roadside" } do
		local f = district:FindFirstChild(folderName)
		if f then
			for _, d in f:GetDescendants() do
				if not d:IsA("BasePart") then
					continue
				end
				local nm = d.Name
				if
					string.find(nm, "Pole")
					or string.find(nm, "Lamp")
					or string.find(nm, "Light")
				then
					local posM = d.Position / SPM
					if posM.X >= 435 and posM.X <= 535 and posM.Z >= -275 and posM.Z <= 120 then
						table.insert(existingPoles, posM)
					end
				end
			end
		end
	end

	for _, d in toRemove do
		if d.Parent then
			d:Destroy()
			count += 1
		end
	end

	local function nearList(list: { Vector3 }, posM: Vector3, distM: number): boolean
		local d2 = distM * distM
		for _, q in list do
			local dx = q.X - posM.X
			local dz = q.Z - posM.Z
			if dx * dx + dz * dz < d2 then
				return true
			end
		end
		return false
	end

	-- 0-b) 5.5m 횡단골목 중블록 평탄 L형 콘크리트 측구(양측, 교차로 >= 9.5m 및 VacantLots 이격)
	for _, span in { { 17.0, 39.0 }, { 60.5, 81.5 } } do
		local sm = (span[1] + span[2]) * 0.5
		local slen = span[2] - span[1]
		for _, side in { -1, 1 } do
			local gutterT = side * (CROSS_ALLEY.half + 0.225)
			local gcf = segFrame(CROSS_ALLEY, sm, gutterT, (ROAD_TOP + 0.008) * 0.5)
			boxAt(
				"AlleyGutter",
				gcf,
				V(0.45, ROAD_TOP + 0.008, slen),
				GUTTER_CONCRETE,
				CONCRETE,
				nil,
				true,
				"AlleyGutter"
			)
			local ccf = segFrame(CROSS_ALLEY, sm, side * (CROSS_ALLEY.half + 0.16), ROAD_TOP + 0.01)
			local ch = boxAt(
				"GutterChannel",
				ccf,
				V(0.08, 0.008, slen - 0.04),
				GUTTER_CHANNEL,
				CONCRETE,
				nil,
				false,
				"GutterChannel"
			)
			ch.CastShadow = false
		end
	end

	-- =========================================================================
	-- 1) 황·백 사선 과속방지턱 5기 (ROAD_TOP=0.18m 평탄·경사 아치, CanCollide=false)
	--    1. NorthLeg 28 앞(z~-165)  2. MidNorth 4454 앞(z~-101)  3. SWLegN 62 앞(z~-15)
	--    4. SWLegS 65/4440·성당/세차장 사이(z~+37)  5. SWLegS 81 앞(z~+78)
	-- =========================================================================
	local function buildSpeedHump(seg: Seg, s: number)
		local w = seg.width - 0.54
		local l = 3.2
		-- 아스팔트 본체 패드(미세 솟음 0.052m, 비충돌)
		local baseCF = segFrame(seg, s, 0, ROAD_TOP + 0.026)
		local body = boxAt(
			"SpeedHumpBase",
			baseCF,
			V(w, 0.052, l),
			HUMP_BASE,
			Enum.Material.Asphalt,
			nil,
			false,
			"SpeedHump"
		)
		body.CastShadow = false

		-- 황·백 사선 줄무늬를 각각 1파트로 용접(Dress.weld, look.color 엄격히 Color3)
		local yellowPieces: { BasePart } = {}
		local whitePieces: { BasePart } = {}
		local pitch = 0.72
		local countStripes = math.floor((w - 0.7) / pitch)
		local xStart = -(countStripes - 1) * pitch * 0.5
		local diagLen = 2.68
		local diagYaw = math.rad(28)
		for i = 0, countStripes - 1 do
			local lx = xStart + i * pitch
			local piece = Instance.new("Part")
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanTouch = false
			piece.Size = V(0.34, 0.014, diagLen) * SPM
			piece.CFrame = segFrame(seg, s, lx, ROAD_TOP + 0.056) * CFrame.Angles(0, diagYaw, 0)
			piece.Parent = out
			if i % 2 == 0 then
				table.insert(yellowPieces, piece)
			else
				table.insert(whitePieces, piece)
			end
		end

		local function weldStripes(list: { BasePart }, name: string, col: Color3)
			if #list == 0 then
				return
			end
			if #list == 1 then
				local p = list[1]
				p.Name = name
				p.Color = col
				p.Material = CONCRETE
				p.CastShadow = false
				p:SetAttribute("Role", "SpeedHumpStripe")
				count += 1
				return
			end
			local look: Dress.Look = { color = col, material = CONCRETE }
			local ok, welded = pcall(Dress.weld, list, name, look)
			if ok and welded then
				welded.CanCollide = false
				welded.CanQuery = false
				welded.CastShadow = false
				welded:SetAttribute("Role", "SpeedHumpStripe")
				welded.Parent = out
				count += 1
			else
				for _, p in list do
					if p.Parent then
						p.Name = name
						p.Color = col
						p.Material = CONCRETE
						p.CastShadow = false
						count += 1
					end
				end
			end
		end

		weldStripes(yellowPieces, "SpeedHumpYellow", HUMP_YELLOW)
		weldStripes(whitePieces, "SpeedHumpWhite", HUMP_WHITE)
	end

	local humpSpecs: { { seg: Seg, s: number } } = {
		{ seg = NORTH_LEG, s = 105.0 }, -- 강남14길 28 남측 (z=-165.0)
		{ seg = MID_NORTH, s = 21.0 }, -- 충효로 4454 앞 (z=-100.7)
		{ seg = SW_LEG_N, s = 25.0 }, -- 강남14길 56/62 사이 (z=-14.9)
		{ seg = SW_LEG_S, s = 32.0 }, -- 세차장/정하동성당 사이 (z=+38.4, 횡단골목 10.4m+ 이격)
		{ seg = SW_LEG_S, s = 74.5 }, -- 강남14길 81 앞 (z=+78.2, 강남13길 11.1m 이격)
	}
	for _, hs in humpSpecs do
		buildSpeedHump(hs.seg, hs.s)
	end

	-- =========================================================================
	-- 2) 초록 용접 메쉬 경계 울타리(Dress.weld 원형 1칸 → 복제)
	--    동측 공터변(SW_LEG_N z~-24..+2) · 정하동성당변(SW_LEG_S z~+37..+58) · 중북 동측변
	-- =========================================================================
	local PANEL_LEN = 2.4
	local fenceProto: BasePart? = nil
	local fenceOffset = CFrame.identity
	do
		local pieces: { BasePart } = {}
		local function fp(sz: Vector3, pos: Vector3)
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = sz * SPM
			p.CFrame = CFrame.new(pos * SPM)
			p.Parent = out
			table.insert(pieces, p)
		end
		-- 상·하 프레임 + 양끝 지주 + 8개 세로철망 + 4개 가로철망 (높이 1.24m)
		fp(V(PANEL_LEN, 0.05, 0.05), V(0, 1.20, 0))
		fp(V(PANEL_LEN, 0.045, 0.045), V(0, 0.10, 0))
		fp(V(0.065, 1.24, 0.065), V(-PANEL_LEN * 0.5, 0.62, 0))
		fp(V(0.065, 1.24, 0.065), V(PANEL_LEN * 0.5, 0.62, 0))
		for i = 1, 8 do
			local ux = -PANEL_LEN * 0.5 + (i * PANEL_LEN) / 9
			fp(V(0.024, 1.12, 0.024), V(ux, 0.65, 0))
		end
		for j = 1, 4 do
			fp(V(PANEL_LEN, 0.022, 0.022), V(0, 0.14 + j * 0.21, 0.012))
		end
		local fenceLook: Dress.Look = { color = FENCE_GREEN, material = METAL }
		local ok, u, center = pcall(Dress.weld, pieces, "GreenMeshFenceProto", fenceLook)
		if ok and u then
			u.CanCollide = true
			u.CanQuery = true
			u.CastShadow = false
			u:SetAttribute("Role", "Gangnam14MeshFence")
			fenceProto = u
			fenceOffset = center
		else
			for _, p in pieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	local fenceRuns: { { seg: Seg, s0: number, panels: number, across: number } } = {
		{ seg = MID_NORTH, s0 = 22.0, panels = 8, across = -9.05 }, -- 중북 동측 사면변(z=-100..-81)
		{ seg = SW_LEG_N, s0 = 18.0, panels = 11, across = -7.85 }, -- 동측 공터변(z=-24..+2, yard_043/071 이격)
		{ seg = SW_LEG_S, s0 = 30.5, panels = 9, across = -7.85 }, -- 정하동성당변(z=+37..+58, 성당·교차로 이격)
	}
	if fenceProto then
		local proto = fenceProto
		for _, run in fenceRuns do
			for k = 0, run.panels - 1 do
				local sm = run.s0 + (k + 0.5) * PANEL_LEN
				local cl = proto:Clone()
				cl.Name = "GreenMeshFence"
				cl.CFrame = segFrame(run.seg, sm, run.across, 0.08)
					* CFrame.Angles(0, math.pi / 2, 0)
					* fenceOffset
				cl.Parent = out
				count += 1
			end
		end
		proto:Destroy()
	else
		-- 오프라인 폴백(UnionAsync 미지원 시 레일 2파트)
		for _, run in fenceRuns do
			local totalL = run.panels * PANEL_LEN
			local sm = run.s0 + totalL * 0.5
			boxAt(
				"GreenMeshFenceRailTop",
				segFrame(run.seg, sm, run.across, 1.24),
				V(0.06, 0.06, totalL),
				FENCE_GREEN,
				METAL,
				nil,
				true,
				"Gangnam14MeshFence"
			)
			boxAt(
				"GreenMeshFenceRailMid",
				segFrame(run.seg, sm, run.across, 0.64),
				V(0.05, 0.05, totalL),
				FENCE_GREEN,
				METAL,
				nil,
				false,
				"Gangnam14MeshFence"
			)
		end
	end

	-- =========================================================================
	-- 3) 우수받이(빗물받이 그레이팅) + 원형 주철 맨홀 + 모텔 진입로 보도블록 에이프런
	-- =========================================================================
	local drainSpots: { { seg: Seg, s: number, side: number } } = {
		{ seg = NORTH_LEG, s = 38.0, side = -1 },
		{ seg = NORTH_LEG, s = 66.0, side = 1 },
		{ seg = NORTH_LEG, s = 88.0, side = -1 },
		{ seg = NORTH_LEG, s = 116.0, side = 1 },
		{ seg = NORTH_LEG, s = 130.0, side = -1 },
		{ seg = EW_CONN, s = 26.0, side = 1 },
		{ seg = EW_CONN, s = 38.0, side = -1 },
		{ seg = MID_NORTH, s = 30.0, side = 1 },
		{ seg = MID_NORTH, s = 46.0, side = -1 },
		{ seg = SW_LEG_N, s = 16.0, side = -1 },
		{ seg = SW_LEG_N, s = 36.0, side = -1 },
		{ seg = SW_LEG_S, s = 40.0, side = -1 },
		{ seg = SW_LEG_S, s = 51.0, side = 1 },
		{ seg = SW_LEG_S, s = 86.0, side = 1 },
	}
	for _, ds in drainSpots do
		local across = ds.side * (ds.seg.half - 0.28)
		local cf = segFrame(ds.seg, ds.s, across, ROAD_TOP + 0.008)
		local g = boxAt(
			"StormGrate",
			cf,
			V(0.42, 0.014, 0.64),
			GRATE_IRON,
			METAL,
			nil,
			false,
			"StormGrate"
		)
		g.CastShadow = false
	end

	local manholeSpots: { { seg: Seg, s: number, across: number } } = {
		{ seg = NORTH_LEG, s = 46.0, across = 0.6 },
		{ seg = NORTH_LEG, s = 78.0, across = -0.5 },
		{ seg = NORTH_LEG, s = 124.0, across = 0.4 },
		{ seg = EW_CONN, s = 32.0, across = -1.2 },
		{ seg = MID_NORTH, s = 38.0, across = 0.5 },
		{ seg = SW_LEG_N, s = 19.0, across = -0.4 },
		{ seg = SW_LEG_S, s = 47.0, across = 0.4 },
		{ seg = SW_LEG_S, s = 88.0, across = -0.5 },
	}
	for _, ms in manholeSpots do
		local p = segPoint(ms.seg, ms.s, ms.across)
		local mh = cylAt(
			"ManholeCover",
			p,
			ROAD_TOP,
			0.012,
			0.68,
			MANHOLE_IRON,
			METAL,
			false,
			"ManholeCover"
		)
		mh.CastShadow = false
	end

	-- 모텔 진입로 보도블록 에이프런(28·56·62·66·76·81, 건물 OBB >= 0.20m 및 교차로 >= 9.5m 이격)
	local function addDrivewayApron(
		name: string,
		seg: Seg,
		sCenter: number,
		wAlong: number,
		side: number,
		rearOuterT: number?,
		includeWalk: boolean
	)
		local sgn = math.sign(side)
		if includeWalk then
			-- 보도 구간 적갈색 진입 포장 오버레이 + 양옆 화강석 경계 띠
			local walkW = seg.walk - 0.22
			local walkMidT = sgn * (seg.half + 0.22 + walkW * 0.5)
			local ov = boxAt(
				name .. "_WalkApron",
				segFrame(seg, sCenter, walkMidT, WALK_TOP + 0.007),
				V(walkW, 0.014, wAlong),
				APRON_BRICK,
				PAVEMENT,
				"RoPavingBlock",
				false,
				"DrivewayApron"
			)
			ov.CastShadow = false
			-- 연석 낮춤 경사 립(차도 -> 보도)
			local lip = boxAt(
				name .. "_CurbLip",
				segFrame(seg, sCenter, sgn * (seg.half + 0.11), ROAD_TOP + 0.075),
				V(0.22, 0.14, wAlong),
				CURB_GRANITE,
				GRANITE,
				nil,
				false,
				"DrivewayApron"
			)
			lip.CastShadow = false
			for _, endSgn in { -1, 1 } do
				local brd = boxAt(
					name .. "_Border",
					segFrame(
						seg,
						sCenter + endSgn * (wAlong * 0.5 + 0.09),
						walkMidT,
						WALK_TOP + 0.012
					),
					V(walkW, 0.022, 0.18),
					CURB_GRANITE,
					GRANITE,
					nil,
					false,
					"DrivewayApron"
				)
				brd.CastShadow = false
			end
		end
		-- 보도 뒤 ~ 모텔 전면 세트백 포장 패드(건물 벽면 최소 0.20m 이격)
		if rearOuterT and rearOuterT > seg.half + seg.walk + 0.3 then
			local innerT = seg.half + seg.walk
			local padDepth = rearOuterT - innerT
			local padMidT = sgn * (innerT + padDepth * 0.5)
			boxAt(
				name .. "_SetbackPad",
				segFrame(seg, sCenter, padMidT, 0.11),
				V(padDepth, 0.14, wAlong),
				APRON_PAD,
				PAVEMENT,
				"RoPavingBlock",
				true,
				"DrivewayApron"
			)
		end
	end

	-- 28(갤럭시모텔): s=[94.3,99.5], wall t=+9.28 -> rearOuterT=9.02
	addDrivewayApron("Drive28", NORTH_LEG, 96.9, 5.6, 1, 9.02, true)
	-- 56(올인모텔): s=[7.6,12.4], north bend (508.33,-38.91) 보호 위해 s=[9.4,13.6]만 배치
	addDrivewayApron("Drive56", SW_LEG_N, 11.5, 4.2, 1, 7.90, true)
	-- 62(뉴필모텔): 세트백은 Gangnam14.luau 의 녹회색 블록 DriveApron 이 채우므로 보도 에이프런만 배치(Z-fighting 0건)
	addDrivewayApron("Drive62", SW_LEG_N, 32.6, 6.0, 1, nil, true)
	-- 66(모텔 아이리스): SW_LEG_S s=[-1.9,2.7], wall t=+8.50 -> rearOuterT=8.25
	addDrivewayApron("Drive66", SW_LEG_S, 0.4, 4.8, 1, 8.25, true)
	-- 76(H MOTEL): 강남13길 T교차로(s=63.36) 9.5m 보호 → 남측 전면 세트백(s=72.2..75.4)만 포장
	addDrivewayApron("Drive76", SW_LEG_S, 73.8, 3.2, 1, 9.10, false)
	-- 81(4층 유리 상가 주차베이·셔터): SW_LEG_S s=[76.1,82.4], wall t=-8.80 -> rearOuterT=8.55
	addDrivewayApron("Drive81", SW_LEG_S, 79.2, 5.8, -1, 8.55, true)

	-- =========================================================================
	-- 4) 가로수(화강석 수목보호틀 + MeshTemplates.place) 및 실사 PBR 관목(placeShrub)
	--    유효 수종만 사용(Tree_Deciduous/Ginkgo/Pine), 구형 관목 0건!
	-- =========================================================================
	local treeSpecs: { { seg: Seg, s: number, across: number, kind: string, h: number, yaw: number } } =
		{
			{
				seg = NORTH_LEG,
				s = 30.0,
				across = -6.15,
				kind = "Tree_Deciduous",
				h = 5.4,
				yaw = 0.6,
			},
			{ seg = NORTH_LEG, s = 54.0, across = 6.20, kind = "Tree_Ginkgo", h = 5.6, yaw = 1.4 },
			{
				seg = NORTH_LEG,
				s = 88.0,
				across = -6.15,
				kind = "Tree_Deciduous__2",
				h = 5.2,
				yaw = 2.1,
			},
			{
				seg = NORTH_LEG,
				s = 84.0,
				across = 6.20,
				kind = "Tree_Ginkgo__2",
				h = 5.5,
				yaw = 0.9,
			},
			{
				seg = NORTH_LEG,
				s = 114.0,
				across = 6.20,
				kind = "Tree_Deciduous",
				h = 5.3,
				yaw = 2.8,
			},
			{ seg = NORTH_LEG, s = 128.0, across = 6.20, kind = "Tree_Pine", h = 5.8, yaw = 1.1 },
			{ seg = EW_CONN, s = 23.0, across = -9.20, kind = "Tree_Ginkgo", h = 5.8, yaw = 0.4 },
			{
				seg = EW_CONN,
				s = 38.0,
				across = 9.20,
				kind = "Tree_Deciduous__2",
				h = 5.6,
				yaw = 2.3,
			},
			{
				seg = MID_NORTH,
				s = 26.0,
				across = 7.20,
				kind = "Tree_Deciduous",
				h = 5.5,
				yaw = 1.7,
			},
			{
				seg = MID_NORTH,
				s = 44.0,
				across = 7.20,
				kind = "Tree_Ginkgo__2",
				h = 5.4,
				yaw = 0.5,
			},
			{
				seg = SW_LEG_N,
				s = 22.0,
				across = 6.20,
				kind = "Tree_Deciduous__2",
				h = 5.2,
				yaw = 2.9,
			},
			{ seg = SW_LEG_N, s = 41.0, across = 6.20, kind = "Tree_Ginkgo", h = 5.4, yaw = 1.2 },
			{ seg = SW_LEG_S, s = 35.0, across = -6.20, kind = "Tree_Pine", h = 5.6, yaw = 0.8 },
			{
				seg = SW_LEG_S,
				s = 48.0,
				across = -6.20,
				kind = "Tree_Deciduous",
				h = 5.3,
				yaw = 2.4,
			},
			{
				seg = SW_LEG_S,
				s = 85.0,
				across = 6.20,
				kind = "Tree_Ginkgo__2",
				h = 5.5,
				yaw = 1.9,
			},
		}
	for _, ts in treeSpecs do
		local p = segPoint(ts.seg, ts.s, ts.across)
		if nearList(existingTrees, p, 6.0) then
			continue
		end
		table.insert(existingTrees, p)
		local cf = segFrame(ts.seg, ts.s, ts.across, WALK_TOP + 0.022)
		local curb = boxAt(
			"TreePitCurb",
			cf,
			V(1.22, 0.044, 1.22),
			CURB_GRANITE,
			GRANITE,
			nil,
			false,
			"TreePitCurb"
		)
		curb.CastShadow = false
		local soil = boxAt(
			"TreePitSoil",
			segFrame(ts.seg, ts.s, ts.across, WALK_TOP + 0.030),
			V(1.02, 0.020, 1.02),
			SOIL_DARK,
			Enum.Material.Ground,
			nil,
			false,
			"TreePitSoil"
		)
		soil.CastShadow = false
		placeTree(ts.kind, p, WALK_TOP + 0.02, ts.h, ts.yaw)
	end

	-- 실사 PBR 관목(성당 메쉬 울타리 뒤 생울타리·철쭉·왜성소나무 + 모텔 앞 화분/화단)
	local shrubSpecs: {
		{
			seg: Seg,
			s: number,
			across: number,
			y: number,
			size: Vector3,
			color: Color3,
			kind: MeshTemplates.ShrubKind,
		}
	} =
		{
			-- 정하동성당 초록 울타리 안쪽 생울타리·철쭉·침엽수 (g14_s4_street Row 5 실측, t=-8.65, 성당 t=-9.9 이격)
			{
				seg = SW_LEG_S,
				s = 32.8,
				across = -8.65,
				y = 0.08,
				size = V(1.15, 1.10, 2.2),
				color = rgb(62, 108, 48),
				kind = "hedge",
			},
			{
				seg = SW_LEG_S,
				s = 36.2,
				across = -8.65,
				y = 0.08,
				size = V(1.10, 0.85, 1.4),
				color = rgb(196, 86, 124),
				kind = "azalea",
			},
			{
				seg = SW_LEG_S,
				s = 39.8,
				across = -8.65,
				y = 0.08,
				size = V(1.05, 1.45, 1.15),
				color = rgb(54, 96, 46),
				kind = "pine_dwarf",
			},
			{
				seg = SW_LEG_S,
				s = 43.4,
				across = -8.65,
				y = 0.08,
				size = V(1.15, 1.08, 2.2),
				color = rgb(66, 112, 52),
				kind = "hedge",
			},
			{
				seg = SW_LEG_S,
				s = 47.0,
				across = -8.65,
				y = 0.08,
				size = V(1.05, 0.82, 1.4),
				color = rgb(192, 92, 128),
				kind = "azalea",
			},
			{
				seg = SW_LEG_S,
				s = 50.4,
				across = -8.65,
				y = 0.08,
				size = V(1.05, 1.40, 1.15),
				color = rgb(58, 100, 48),
				kind = "pine_dwarf",
			},
			-- 동측 공터 메쉬 울타리 안쪽 야생 풀/관목 (t=-8.28, 울타리 -7.92 · yard_043/071 -8.7 이격)
			{
				seg = SW_LEG_N,
				s = 20.5,
				across = -8.28,
				y = 0.08,
				size = V(0.56, 0.56, 1.25),
				color = rgb(84, 120, 56),
				kind = "fern",
			},
			{
				seg = SW_LEG_N,
				s = 29.0,
				across = -8.28,
				y = 0.08,
				size = V(0.56, 0.62, 1.35),
				color = rgb(78, 114, 54),
				kind = "boxwood",
			},
			{
				seg = SW_LEG_N,
				s = 36.5,
				across = -8.28,
				y = 0.08,
				size = V(0.56, 0.54, 1.25),
				color = rgb(88, 124, 58),
				kind = "fern",
			},
			-- 주간선 보도 화분 및 저층 식재(강남14길 34·28·62·81 보도 외측)
			{
				seg = NORTH_LEG,
				s = 89.0,
				across = 7.05,
				y = WALK_TOP,
				size = V(0.68, 0.65, 1.10),
				color = rgb(72, 116, 54),
				kind = "boxwood",
			},
			{
				seg = NORTH_LEG,
				s = 118.0,
				across = 7.05,
				y = WALK_TOP,
				size = V(0.75, 0.60, 1.20),
				color = rgb(84, 122, 58),
				kind = "fern",
			},
			{
				seg = MID_NORTH,
				s = 34.0,
				across = 8.15,
				y = WALK_TOP,
				size = V(0.72, 0.64, 1.15),
				color = rgb(76, 118, 56),
				kind = "boxwood",
			},
			{
				seg = SW_LEG_N,
				s = 26.8,
				across = 7.05,
				y = WALK_TOP,
				size = V(0.68, 0.62, 1.05),
				color = rgb(188, 92, 124),
				kind = "azalea",
			},
			{
				seg = SW_LEG_S,
				s = 89.5,
				across = -7.05,
				y = WALK_TOP,
				size = V(0.66, 0.60, 0.95),
				color = rgb(74, 118, 54),
				kind = "pot_plant",
			},
		}
	for idx, sh in shrubSpecs do
		local p = segPoint(sh.seg, sh.s, sh.across)
		local yaw = math.atan2(sh.seg.dir.X, sh.seg.dir.Z)
		-- 보도 위 화분 식재에는 콘크리트 화분틀 추가
		if sh.y >= WALK_TOP - 0.02 then
			boxAt(
				"SidewalkPlanter",
				segFrame(sh.seg, sh.s, sh.across, WALK_TOP + 0.16),
				V(0.62, 0.32, 0.92),
				CURB_GRANITE,
				CONCRETE,
				nil,
				true,
				"SidewalkPlanter"
			)
			placeShrub("PlanterShrub_" .. idx, p, WALK_TOP + 0.30, sh.size, sh.color, sh.kind, yaw)
		else
			placeShrub("VergeShrub_" .. idx, p, sh.y, sh.size, sh.color, sh.kind, yaw)
		end
	end

	-- =========================================================================
	-- 5) 중복 제거 배전주 + 곡면 다크 가로등 + 파란 '강남14길' 표지판 + 반사경 2기 + 모텔 노변 소품
	--    (모든 지주는 보도 위 |t| >= half + 0.55 에 세워 GeometryAudit poleInRoad == 0 보장)
	-- =========================================================================
	local function addStreetNameSign(
		posM: Vector3,
		yawRad: number,
		labelText: string,
		onOwnPost: boolean,
		armSide: number
	)
		if onOwnPost then
			cylAt(
				"G14SignPost",
				posM,
				WALK_TOP,
				3.35,
				0.08,
				LAMP_DARK,
				METAL,
				true,
				"StreetSignPost"
			)
		end
		local f: Dress.Face = {
			cf = CFrame.new(V(posM.X, 0, posM.Z) * SPM) * CFrame.Angles(0, yawRad, 0),
			width = 1.0,
			parent = out,
		}
		Dress.box(
			f,
			"G14SignArm",
			armSide * 0.36,
			3.65,
			0,
			0.62,
			0.05,
			0.05,
			{ color = LAMP_DARK, material = METAL }
		)
		Dress.sign(f, armSide * 0.54, 3.65, 0.06, 1.04, 0.34, SIGN_BLUE, {
			{ text = labelText, color = WHITE, y = 0.36, sy = 0.52, thick = 0.02 },
			{ text = "Gangnam 14-gil", color = WHITE, y = 0.78, sy = 0.24 },
		}, { lit = false })
		count += 2
	end

	local poleSpecs: {
		{
			seg: Seg,
			s: number,
			side: number,
			style: "utility" | "curved_lamp",
			signLabel: string?,
			signFlip: boolean?,
		}
	} =
		{
			{ seg = NORTH_LEG, s = 42.0, side = -1, style = "utility" },
			{
				seg = NORTH_LEG,
				s = 80.0,
				side = -1,
				style = "curved_lamp",
				signLabel = "강남14길 →",
				signFlip = true,
			},
			{ seg = NORTH_LEG, s = 122.0, side = -1, style = "utility" },
			{
				seg = EW_CONN,
				s = 30.0,
				side = 1,
				style = "utility",
				signLabel = "← 강남14길",
				signFlip = false,
			},
			{ seg = MID_NORTH, s = 18.0, side = -1, style = "curved_lamp" },
			{ seg = MID_NORTH, s = 48.0, side = -1, style = "utility" },
			{
				seg = SW_LEG_N,
				s = 21.0,
				side = -1,
				style = "curved_lamp",
				signLabel = "강남14길",
				signFlip = true,
			},
			{ seg = SW_LEG_N, s = 44.0, side = -1, style = "utility" },
			{ seg = SW_LEG_S, s = 42.0, side = -1, style = "curved_lamp" },
			{
				seg = SW_LEG_S,
				s = 85.0,
				side = -1,
				style = "utility",
				signLabel = "강남14길 →",
				signFlip = false,
			},
		}
	for idx, ps in poleSpecs do
		local across = ps.side * (ps.seg.half + 0.65)
		local p = segPoint(ps.seg, ps.s, across)
		local armDir = -ps.seg.right * math.sign(across)
		local placedPole = false
		if not nearList(existingPoles, p, 10.0) then
			placedPole = true
			table.insert(existingPoles, p)
			if ps.style == "utility" then
				cylAt(
					"G14UtilityPole_" .. idx,
					p,
					WALK_TOP,
					8.6,
					0.25,
					POLE_CONCRETE,
					CONCRETE,
					true,
					"UtilityPole"
				)
				-- 황·흑 안전 반사 띠
				for k = 0, 3 do
					cylAt(
						"G14PoleSafetyWrap",
						p,
						WALK_TOP + 0.65 + k * 0.26,
						0.22,
						0.275,
						if k % 2 == 0 then HUMP_YELLOW else INK,
						SMOOTH,
						false,
						"SafetyWrap"
					)
				end
				-- 상단 완금
				local armCf = CFrame.lookAt(
					V(p.X, WALK_TOP + 6.9, p.Z) * SPM,
					V(p.X + armDir.X, WALK_TOP + 6.9, p.Z + armDir.Z) * SPM
				)
				boxAt(
					"G14CrossArm",
					CFrame.new(V(p.X, WALK_TOP + 8.15, p.Z) * SPM) * armCf.Rotation,
					V(1.35, 0.09, 0.09),
					LAMP_DARK,
					METAL,
					nil,
					false,
					"Crossarm"
				)
				-- 차도 쪽 보안등 암 + 등기구 + 야간 점등(6인자 Geometry.nightLight)
				boxAt(
					"G14LampArm",
					armCf
						* CFrame.new(0, 0.16 * SPM, -0.78 * SPM)
						* CFrame.Angles(math.rad(12), 0, 0),
					V(0.075, 0.075, 1.58),
					LAMP_DARK,
					METAL,
					nil,
					false,
					"StreetLamp"
				)
				boxAt(
					"G14LampHead",
					armCf * CFrame.new(0, 0.30 * SPM, -1.52 * SPM),
					V(0.30, 0.10, 0.54),
					LAMP_DARK,
					METAL,
					nil,
					false,
					"StreetLamp"
				)
				local lens = boxAt(
					"G14LampLens",
					armCf * CFrame.new(0, 0.23 * SPM, -1.52 * SPM),
					V(0.22, 0.04, 0.42),
					LAMP_GLOW,
					SMOOTH,
					nil,
					false,
					"StreetLamp"
				)
				lens.CastShadow = false
				Geometry.nightLight(lens, Enum.NormalId.Bottom, 138, 15, 1.9, LAMP_GLOW)
			else
				-- 슬림 다크 강관 곡면 가로등 (g14_s4_street 실측)
				boxAt(
					"G14LampBase_" .. idx,
					CFrame.new(V(p.X, WALK_TOP + 0.22, p.Z) * SPM),
					V(0.30, 0.44, 0.30),
					LAMP_DARK,
					METAL,
					nil,
					true,
					"StreetLamp"
				)
				cylAt(
					"G14LampPole_" .. idx,
					p,
					WALK_TOP,
					7.6,
					0.15,
					LAMP_DARK,
					METAL,
					true,
					"StreetLamp"
				)
				local armCf = CFrame.lookAt(
					V(p.X, WALK_TOP + 7.45, p.Z) * SPM,
					V(p.X + armDir.X, WALK_TOP + 7.45, p.Z + armDir.Z) * SPM
				)
				-- 2단 곡면 암(상향 -> 수평 코브라 헤드)
				boxAt(
					"G14CurveArmA",
					armCf
						* CFrame.new(0, 0.24 * SPM, -0.52 * SPM)
						* CFrame.Angles(math.rad(22), 0, 0),
					V(0.08, 0.08, 1.12),
					LAMP_DARK,
					METAL,
					nil,
					false,
					"StreetLamp"
				)
				boxAt(
					"G14CurveArmB",
					armCf
						* CFrame.new(0, 0.46 * SPM, -1.35 * SPM)
						* CFrame.Angles(math.rad(6), 0, 0),
					V(0.075, 0.075, 0.92),
					LAMP_DARK,
					METAL,
					nil,
					false,
					"StreetLamp"
				)
				boxAt(
					"G14LampHead",
					armCf * CFrame.new(0, 0.48 * SPM, -1.86 * SPM),
					V(0.30, 0.11, 0.56),
					LAMP_DARK,
					METAL,
					nil,
					false,
					"StreetLamp"
				)
				local lens = boxAt(
					"G14LampLens",
					armCf * CFrame.new(0, 0.41 * SPM, -1.86 * SPM),
					V(0.22, 0.04, 0.42),
					LAMP_GLOW,
					SMOOTH,
					nil,
					false,
					"StreetLamp"
				)
				lens.CastShadow = false
				Geometry.nightLight(lens, Enum.NormalId.Bottom, 138, 15, 1.9, LAMP_GLOW)
			end
		end

		if ps.signLabel then
			local faceDir = if ps.signFlip then -ps.seg.dir else ps.seg.dir
			local signYaw = math.atan2(faceDir.X, faceDir.Z)
			local uVec = V(math.cos(signYaw), 0, -math.sin(signYaw))
			local armSide = if uVec:Dot(armDir) >= 0 then 1 else -1
			local signPos = if placedPole then p else segPoint(ps.seg, ps.s + 2.5, across)
			addStreetNameSign(signPos, signYaw, ps.signLabel, not placedPole, armSide)
		end
	end

	-- 5-b) 주황 볼록 도로반사경 2기(중북 남측 굽이 시야 + 횡단골목 남측 시야, 교차로 >= 12m 이격)
	local function addConvexMirror(seg: Seg, s: number, across: number, faceDir: Vector3)
		local posM = segPoint(seg, s, across)
		local yawRad = math.atan2(faceDir.X, faceDir.Z)
		cylAt(
			"G14MirrorPole",
			posM,
			WALK_TOP,
			2.75,
			0.085,
			CONE_ORANGE,
			METAL,
			true,
			"TrafficMirror"
		)
		for k = 0, 2 do
			cylAt(
				"G14MirrorStripe",
				posM,
				WALK_TOP + 0.65 + k * 0.46,
				0.20,
				0.095,
				WHITE,
				METAL,
				false,
				"TrafficMirror"
			)
		end
		local mf = CFrame.new(V(posM.X, WALK_TOP + 2.65, posM.Z) * SPM)
			* CFrame.Angles(0, yawRad, 0)
		local hood = boxAt(
			"G14MirrorHood",
			mf * CFrame.Angles(0, math.pi / 2, 0),
			V(0.14, 0.68, 0.68),
			CONE_ORANGE,
			METAL,
			nil,
			false,
			"TrafficMirror"
		)
		hood.Shape = Enum.PartType.Cylinder
		local lens = boxAt(
			"G14MirrorLens",
			mf * CFrame.new(0, 0, 0.06 * SPM) * CFrame.Angles(0, math.pi / 2, 0),
			V(0.04, 0.56, 0.56),
			rgb(188, 206, 218),
			METAL,
			nil,
			false,
			"TrafficMirror"
		)
		lens.Shape = Enum.PartType.Cylinder
		lens.Reflectance = 0.45
	end
	addConvexMirror(
		MID_NORTH,
		53.5,
		-(MID_NORTH.half + 0.65),
		(-MID_NORTH.dir + MID_NORTH.right).Unit
	)
	addConvexMirror(SW_LEG_S, 32.0, -(SW_LEG_S.half + 0.65), (-SW_LEG_S.dir + SW_LEG_S.right).Unit)

	-- 5-c) 모텔 보도 소품: 주황 라바콘 + 76 앞 노란 곰돌이 볼라드(구형 0건!) + 56/66 적백 '주차장' 입간판
	local function addTrafficCone(seg: Seg, s: number, across: number)
		local p = segPoint(seg, s, across)
		boxAt(
			"G14ConeBase",
			CFrame.new(V(p.X, WALK_TOP + 0.025, p.Z) * SPM),
			V(0.32, 0.05, 0.32),
			CONE_ORANGE,
			SMOOTH,
			nil,
			false,
			"TrafficCone"
		)
		cylAt(
			"G14ConeBody",
			p,
			WALK_TOP + 0.04,
			0.54,
			0.16,
			CONE_ORANGE,
			SMOOTH,
			false,
			"TrafficCone"
		)
		cylAt("G14ConeBand", p, WALK_TOP + 0.34, 0.12, 0.172, WHITE, SMOOTH, false, "TrafficCone")
	end
	addTrafficCone(NORTH_LEG, 90.8, NORTH_LEG.half + 0.60) -- 28 입구 북측
	addTrafficCone(SW_LEG_N, 15.2, SW_LEG_N.half + 0.60) -- 56 입구 남측
	addTrafficCone(SW_LEG_S, 51.5, SW_LEG_S.half + 0.60) -- 76 진입 전 북측(Row 5 Right 실측)

	-- 76(H MOTEL) 남측 연석 노란 곰돌이 볼라드 3기 (g14_s4_street Row 6 Left 실측, 구형 0건, 강남13길 >= 10.7m 이격)
	local function addBearBollard(seg: Seg, s: number, across: number)
		local p = segPoint(seg, s, across)
		local faceDir = -seg.right -- 차도 쪽을 바라봄
		local yaw = math.atan2(faceDir.X, faceDir.Z)
		local bf = CFrame.new(V(p.X, WALK_TOP, p.Z) * SPM) * CFrame.Angles(0, yaw, 0)
		boxAt(
			"BearBase",
			bf * CFrame.new(0, 0.04 * SPM, 0),
			V(0.36, 0.08, 0.36),
			INK,
			METAL,
			nil,
			false,
			"CurbBollard"
		)
		cylAt("BearBody", p, WALK_TOP + 0.08, 0.44, 0.28, BEAR_YELLOW, SMOOTH, false, "CurbBollard")
		boxAt(
			"BearHead",
			bf * CFrame.new(0, 0.64 * SPM, 0),
			V(0.28, 0.24, 0.26),
			BEAR_YELLOW,
			SMOOTH,
			nil,
			false,
			"CurbBollard"
		)
		for _, sx in { -0.10, 0.10 } do
			boxAt(
				"BearEar",
				bf * CFrame.new(V(sx, 0.79, 0) * SPM),
				V(0.08, 0.08, 0.08),
				BEAR_YELLOW,
				SMOOTH,
				nil,
				false,
				"CurbBollard"
			)
			boxAt(
				"BearEye",
				bf * CFrame.new(V(sx * 0.55, 0.66, 0.135) * SPM),
				V(0.035, 0.035, 0.02),
				INK,
				SMOOTH,
				nil,
				false,
				"CurbBollard"
			)
		end
		boxAt(
			"BearSnout",
			bf * CFrame.new(0, 0.60 * SPM, 0.14 * SPM),
			V(0.08, 0.06, 0.04),
			rgb(248, 232, 164),
			SMOOTH,
			nil,
			false,
			"CurbBollard"
		)
	end
	for _, bs in { 72.6, 74.2, 75.8 } do
		addBearBollard(SW_LEG_S, bs, SW_LEG_S.half + 0.62)
	end

	-- 56 · 66 보도 적백 '주차장 입구' 입간판 2기 (g14_s4_street Row 4 Right 실측, 전화번호·로고 0건)
	local function addParkingCurbSign(seg: Seg, s: number, across: number)
		local p = segPoint(seg, s, across)
		local faceNorth = -seg.dir
		local yaw = math.atan2(faceNorth.X, faceNorth.Z)
		local cf = CFrame.new(V(p.X, WALK_TOP, p.Z) * SPM) * CFrame.Angles(0, yaw, 0)
		boxAt(
			"ParkSignBase",
			cf * CFrame.new(0, 0.10 * SPM, 0),
			V(0.56, 0.20, 0.36),
			SIGN_RED,
			SMOOTH,
			nil,
			false,
			"CurbSign"
		)
		boxAt(
			"ParkSignFrame",
			cf * CFrame.new(0, 0.64 * SPM, 0),
			V(0.50, 0.90, 0.12),
			SIGN_RED,
			METAL,
			nil,
			false,
			"CurbSign"
		)
		for _, flip in { 0, math.pi } do
			local sf: Dress.Face = {
				cf = CFrame.new(V(p.X, WALK_TOP, p.Z) * SPM) * CFrame.Angles(0, yaw + flip, 0),
				width = 0.44,
				parent = out,
			}
			Dress.sign(sf, 0, 0.64, 0.075, 0.42, 0.78, WHITE, {
				{ text = "주차장", color = SIGN_RED, y = 0.36, sy = 0.36, thick = 0.02 },
				{ text = "입구", color = INK, y = 0.74, sy = 0.28, thick = 0.015 },
			}, { lit = false })
			count += 1
		end
	end
	addParkingCurbSign(SW_LEG_N, 14.2, SW_LEG_N.half + 0.95) -- 56(올인모텔) 남측
	addParkingCurbSign(SW_LEG_S, 4.2, SW_LEG_S.half + 0.95) -- 66(모텔 아이리스) 남측

	-- =========================================================================
	-- 6) 노변 주차 차량 15대 (9종 혼합, Vehicles.hasMesh 확인 후 Vehicles.parkedVehicle 직접 호출)
	--    모든 교차로 >= 10.0m, 모든 진입로·과속방지턱·건물·공터 0겹침
	-- =========================================================================
	local carSpecs: {
		{
			seg: Seg,
			s: number,
			across: number,
			kind: Vehicles.VehicleKind,
			seed: number,
			flip: boolean,
		}
	} =
		{
			-- NorthLeg (6대, Row 1 Left/Right 실측)
			{
				seg = NORTH_LEG,
				s = 50.0,
				across = -3.55,
				kind = "porter",
				seed = 1401,
				flip = true,
			},
			{ seg = NORTH_LEG, s = 60.0, across = -3.55, kind = "van", seed = 1402, flip = true },
			{ seg = NORTH_LEG, s = 70.0, across = 3.55, kind = "suv", seed = 1403, flip = false },
			{ seg = NORTH_LEG, s = 82.0, across = 3.55, kind = "sedan", seed = 1404, flip = false },
			{
				seg = NORTH_LEG,
				s = 91.0,
				across = -3.55,
				kind = "crossover",
				seed = 1405,
				flip = true,
			},
			{
				seg = NORTH_LEG,
				s = 120.0,
				across = 3.55,
				kind = "compact",
				seed = 1406,
				flip = false,
			},
			-- EWConn (1대, Row 2 Right 실측)
			{ seg = EW_CONN, s = 30.0, across = 6.25, kind = "taxi", seed = 1407, flip = false },
			-- MidNorth (3대, Row 3 Left 실측)
			{ seg = MID_NORTH, s = 32.0, across = -4.55, kind = "suv", seed = 1408, flip = true },
			{
				seg = MID_NORTH,
				s = 42.0,
				across = -4.55,
				kind = "cargo_box",
				seed = 1409,
				flip = true,
			},
			{ seg = MID_NORTH, s = 36.0, across = 4.55, kind = "sedan", seed = 1410, flip = false },
			-- SWLegN (2대, Row 3 Right · Row 4 Left 실측)
			{
				seg = SW_LEG_N,
				s = 18.0,
				across = 3.55,
				kind = "compact_box",
				seed = 1411,
				flip = false,
			},
			{ seg = SW_LEG_N, s = 38.0, across = -3.55, kind = "sedan", seed = 1412, flip = true },
			-- SWLegS (3대, Row 5 Right · Row 6 Right 실측)
			{ seg = SW_LEG_S, s = 44.5, across = 3.55, kind = "porter", seed = 1413, flip = false },
			{ seg = SW_LEG_S, s = 85.0, across = 3.55, kind = "sedan", seed = 1414, flip = false },
			{
				seg = SW_LEG_S,
				s = 91.5,
				across = -3.55,
				kind = "crossover",
				seed = 1415,
				flip = true,
			},
		}

	-- 모텔 진입로 보호 지점(기존 무작위 CurbParkedVehicles 제거용)
	local drivewayGuards: { Vector3 } = {
		segPoint(NORTH_LEG, 41.9, 3.5), -- 16 앞
		segPoint(NORTH_LEG, 96.9, 3.5), -- 28 앞
		segPoint(MID_NORTH, 59.5, 4.5), -- 52 앞
		segPoint(SW_LEG_N, 10.5, 3.5), -- 56 앞
		segPoint(SW_LEG_N, 32.6, 3.5), -- 62 앞
		segPoint(SW_LEG_S, 0.4, 3.5), -- 66 앞
		segPoint(SW_LEG_S, 33.0, 3.5), -- 세차장 앞
		segPoint(SW_LEG_S, 65.8, 3.5), -- 76 앞
		segPoint(SW_LEG_S, 79.2, -3.5), -- 81 앞
	}

	-- 기존 절차적 CurbParkedVehicles 중 우리 차량 6m 이내 · 교차로 10m 이내 · 진입로 6m 이내 정리
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local posM = m:GetPivot().Position / SPM
			if not onAnyGangnam14(posM) then
				continue
			end
			local drop = nearJunction(posM, 10.0)
			if not drop then
				for _, dg in drivewayGuards do
					if (posM.X - dg.X) ^ 2 + (posM.Z - dg.Z) ^ 2 < 36 then
						drop = true
						break
					end
				end
			end
			if not drop then
				for _, sp in carSpecs do
					local cp = segPoint(sp.seg, sp.s, sp.across)
					if (posM.X - cp.X) ^ 2 + (posM.Z - cp.Z) ^ 2 < 36 then
						drop = true
						break
					end
				end
			end
			if drop then
				m:Destroy()
				count += 1
			end
		end
	end

	-- 실측 차량 배치
	for idx, sp in carSpecs do
		if not Vehicles.hasMesh(sp.kind, 3) then
			continue
		end
		local p = segPoint(sp.seg, sp.s, sp.across)
		local dir = if sp.flip then -sp.seg.dir else sp.seg.dir
		local origin = V(p.X, ROAD_TOP, p.Z) * SPM
		local cf = CFrame.lookAt(origin, origin + dir * SPM)
		local carModel = Vehicles.parkedVehicle(sp.kind, sp.seed, cf, out, 3)
		carModel.Name = string.format("Gangnam14Car_%02d", idx)
		local addedParts = 0
		for _, d in carModel:GetDescendants() do
			if d:IsA("BasePart") then
				addedParts += 1
			end
		end
		count += math.max(1, addedParts)
	end

	return count
end
