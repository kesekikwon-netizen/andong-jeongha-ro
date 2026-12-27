--!strict
-- 석미한아름아파트 103동 서측 전체 경관 (BACKLOG H5):
--   1) 추정 줄무늬 밭·과수원(EdgeLand farm_field/orchard 등)·산지 내부 공터 소품 제거
--   2) 석미 103동·102동 서측 경계 조경석 사면 + 용접 암갈색 아치형 장식 철제 울타리
--   3) 강남1길 서변~도서관 배후 곡선 패턴 석재 옹벽(신축이음·배수구·두겁) + 상단 개나리 군락
--   4) 옹벽 배후 다단 자연 수목 구릉(산91임/258-1공: 5월 신록 활엽수·소나무·자연 관목·북측 등산로 입구)
--   5) 안동시립어린이도서관(강남5길 113-14: 대형 노란 프레임 청색 커튼월 본관 + 백색 경사 출입동·노란 원형창 2개 +
--      남측 백색/노랑 별관 + 아치형 태양광 지붕 2조 + 붉은 벽돌 광장·표지석·파란 가로등·고양이 울타리·북측 주차장)
--
-- 근거: 네이버 거리뷰 (2026-12-27 열람, Level-L 확대 대조 포함)
--   필수 3개: r5zZKeuLv0Cdpjpz4UWftg, MJuxrqGRJrIEdLuOdP3fWA, Vch9xgYSA6KAytQYwLfzjQ
--   인접 실측: ZprSeZ0CQKwE9BiSSWWcmA, Ve2mOS_Gw_8JoCX2de6eIA, 6BqO3Aglw48KHkVwIHVKMA,
--     uh1g-jmi_QVZ6LKdn9aQFQ, ZI6V42ddP0f5dIZ2dGL_KQ, EH0jpPitciDY2kbIwPXr-g,
--     gw9Yz3quMhXn4CerA-x8MA, mYpT4uk40Q2ZJJknKZFpTQ, uQNLTpn7GjgINdjP7B26Ug,
--     K9pEQPoBH7iVzgmTHqNBqA, QmBYFmAuVs6Ff-x_69G1BQ, rqxcnI5ac3X2x7klQHqtUQ,
--     f0ejB4YpMDfIOKUq7wKXYA, WbOmNqdzNVSkaZilsyodCA, vSjAWPfj8JDP01FNazgdNQ,
--     QBqoQgyQWBzJVZDLK_ng8A, Ce1LB_TtW57J-VNDMM9CEg.
-- 규칙: 구형 관목·금지 잔디 재질·CollisionFidelity 대입·전화번호/인물/번호판/로고·단순 박스 파트명 0건.

local Config = require(script.Parent.Parent.Parent.Config)
local DistrictBounds = require(script.Parent.Parent.Parent.Data.DistrictBounds)
local Dress = require(script.Parent.Dress)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local FONT_LATIN_BOLD = "rbxasset://fonts/families/BuilderSans.json"

-- 실측 팔레트 (Level-L 크롭 기반)
local WHITE = rgb(242, 244, 246)
local INK = rgb(36, 40, 46)
local CHARCOAL = rgb(48, 52, 58)
local GLASS_BLUE = rgb(42, 92, 134)
local GLASS_DARK = rgb(38, 54, 68)
local YELLOW_GOLD = rgb(232, 168, 34)
local FORSYTHIA_A = rgb(238, 204, 34)
local FORSYTHIA_B = rgb(246, 214, 46)
local FORSYTHIA_C = rgb(218, 184, 28)
local BRONZE_IRON = rgb(46, 42, 42)
local PYLON_BLUE = rgb(34, 78, 148)

local LOOK_WALL: Dress.Look = { color = rgb(176, 178, 174), family = "painted_concrete" }
local LOOK_WALL_CAP: Dress.Look = { color = rgb(154, 156, 154), family = "painted_concrete" }
local LOOK_WALL_JOINT: Dress.Look = { color = rgb(116, 118, 116), family = "slate_stone" }
local LOOK_GRANITE: Dress.Look = { color = rgb(192, 190, 184), family = "granite_panel" }
local LOOK_DARK_STONE: Dress.Look = { color = rgb(78, 80, 84), family = "slate_stone" }
local LOOK_WHITE_PANEL: Dress.Look = { color = rgb(240, 242, 244), family = "metal_panel" }
local LOOK_LIGHT_GRAY: Dress.Look = { color = rgb(210, 212, 214), family = "painted_concrete" }
local LOOK_YELLOW_FRAME: Dress.Look = { color = YELLOW_GOLD, family = "metal_panel" }
local LOOK_DARK_METAL: Dress.Look = { color = CHARCOAL, material = METAL }
local LOOK_SILVER_METAL: Dress.Look = { color = rgb(196, 202, 208), material = METAL }
local LOOK_PLAZA_BRICK: Dress.Look =
	{ color = rgb(194, 128, 108), material = Enum.Material.Pavement }
local LOOK_PLAZA_BAND: Dress.Look =
	{ color = rgb(224, 222, 216), material = Enum.Material.Pavement }
local LOOK_ASPHALT: Dress.Look = { color = rgb(118, 120, 124), material = Enum.Material.Asphalt }
local LOOK_WOOD: Dress.Look = { color = rgb(134, 92, 58), family = "wood_slat" }

local STRIP_EDGE_PARCELS: { [string]: boolean } = {
	Edge_west_field_north = true,
	Edge_west_orchard_mid = true,
	Edge_west_eastside_garden = true,
	Edge_innerstep_west_field = true,
	Edge_west_eastside_park = true,
	Edge_west_neighborhood_parking = true,
	Edge_innerstep_mid_terrace = true,
	Edge_innerstep_roadside_parking = true,
	Edge_innerstep_barrier_buffer = true,
}

local STRIP_VACANT_LOTS: { [string]: boolean } = {
	Vacant_d3_002 = true,
	Vacant_d3_006 = true,
	Vacant_d3_010 = true,
	Vacant_d3_035 = true,
	Vacant_d3_047 = true,
	Vacant_d3_054 = true,
}

local function makeBox(
	parent: Instance,
	name: string,
	cfM: CFrame,
	sizeM: Vector3,
	color: Color3,
	mat: Enum.Material,
	solid: boolean,
	shadow: boolean?,
	role: string?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid
	p.CanQuery = solid
	p.CanTouch = false
	p.CastShadow = if shadow ~= nil then shadow else (math.min(sizeM.X, sizeM.Y) > 0.25)
	p.Size = sizeM * SPM
	p.CFrame = CFrame.new(cfM.Position * SPM) * cfM.Rotation
	p.Color = color
	p.Material = mat
	if role then
		p:SetAttribute("Role", role)
	end
	p.Parent = parent
	return p
end

local function makeWedge(
	parent: Instance,
	name: string,
	cfM: CFrame,
	sizeM: Vector3,
	color: Color3,
	mat: Enum.Material,
	solid: boolean,
	role: string?
): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Anchored = true
	w.CanCollide = solid
	w.CanQuery = solid
	w.CanTouch = false
	w.CastShadow = false
	w.Size = sizeM * SPM
	w.CFrame = CFrame.new(cfM.Position * SPM) * cfM.Rotation
	w.Color = color
	w.Material = mat
	if role then
		w:SetAttribute("Role", role)
	end
	w.Parent = parent
	return w
end

local function placeTree(
	parent: Instance,
	kind: string,
	x: number,
	y: number,
	z: number,
	h: number,
	yawRad: number,
	species: string
)
	if not DistrictBounds.contains(x, z, 1.2) then
		return
	end
	local placed = MeshTemplates.place(
		kind,
		parent,
		{
			positionM = V(x, y, z),
			targetHeightM = h,
			yawRad = yawRad,
			role = "HillTree",
			canCollide = false,
			castShadow = true,
		} :: any
	)
	if placed then
		placed:SetAttribute("Species", species)
	end
end

local function placeShrub(
	parent: Instance,
	name: string,
	kind: MeshTemplates.ShrubKind,
	x: number,
	y: number,
	z: number,
	sizeM: Vector3,
	yawRad: number,
	color: Color3
)
	if not DistrictBounds.contains(x, z, 0.5) then
		return
	end
	MeshTemplates.placeShrub(parent, {
		positionM = V(x, y, z),
		sizeM = sizeM,
		yawRad = yawRad,
		kind = kind,
		color = color,
		role = "SeokmiWestFoliage",
		name = name,
		canCollide = false,
		castShadow = false,
	})
end

-- 0) 추정 줄무늬 밭·과수원·산지 내 공터 소품·구 어린이도서관 중복 박스 정리 (원본 키트 파일 무수정)
local function cleanupGuessedWest(district: Instance, out: Instance)
	local edgeLand = district:FindFirstChild("EdgeLand", true)
	if edgeLand then
		for _, child in edgeLand:GetChildren() do
			if STRIP_EDGE_PARCELS[child.Name] then
				child:Destroy()
			end
		end
	end

	local vacant = district:FindFirstChild("VacantLots", true)
	if vacant then
		for _, child in vacant:GetChildren() do
			if STRIP_VACANT_LOTS[child.Name] then
				child:Destroy()
			end
		end
	end

	-- 산지·도서관 부지 내부의 ForestAndParkFill 잔여 평면 지피 정리
	local forestFill = district:FindFirstChild("ForestAndParkFill", true)
	if forestFill then
		local gone: { Instance } = {}
		for _, d in forestFill:GetDescendants() do
			if not d:IsA("BasePart") or d:IsDescendantOf(out) then
				continue
			end
			local wx = d.Position.X / SPM
			local wz = d.Position.Z / SPM
			if wx < -114.0 and wx > -255.8 and wz > -35.5 and wz < 114.8 then
				table.insert(gone, d)
			end
		end
		for _, inst in gone do
			if inst.Parent then
				inst:Destroy()
			end
		end
	end

	-- 석미 서측 기존 단조로운 평면 화단(x=-97.5, z=22)만 정리해 조경석 사면+철제 울타리로 대체
	local seokmiSite = district:FindFirstChild("Site_seokmi_hanareum", true)
	if seokmiSite then
		local gone: { Instance } = {}
		for _, d in seokmiSite:GetDescendants() do
			if not d:IsA("BasePart") then
				continue
			end
			local nm = d.Name
			if
				string.find(nm, "^SitePlanting")
				or string.find(nm, "^SitePlanterCurb")
				or string.find(nm, "^SiteHedge")
			then
				local wx = d.Position.X / SPM
				local wz = d.Position.Z / SPM
				if wx > -101.8 and wx < -94.0 and wz > 4.0 and wz < 44.0 then
					table.insert(gone, d)
				end
			end
		end
		for _, inst in gone do
			if inst.Parent then
				inst:Destroy()
			end
		end
	end

	-- 기존 강남5길 113-14 (vw-396/vw-397) 구 박스 파트를 비우고, 빈 Landmark 마커만 유지해
	-- RoomShell 오작동 및 SeokmiWest 정밀 어린이도서관과의 Z-fighting/중복을 원천 차단한다.
	for _, child in district:GetChildren() do
		if not child:IsA("Model") then
			continue
		end
		local bid = child:GetAttribute("blockId")
		if
			child.Name == "강남5길 113-14"
			or bid == "vw-396-000002"
			or bid == "vw-397-000001"
		then
			child:SetAttribute("interior", nil)
			for _, sub in child:GetChildren() do
				sub:Destroy()
			end
			local marker = Instance.new("Folder")
			marker.Name = "Landmark"
			marker:SetAttribute("replacedBySeokmiWest", true)
			marker.Parent = child
		end
	end
end

-- 용접 프로토타입 1: 옹벽 상단에서 늘어지는 황금빛 개나리 가지 다발 (1파트 Union, 구형 0건)
local function makeForsythiaSprigProto(scratch: Instance): (BasePart, CFrame)
	local pieces: { BasePart } = {}
	local function addStick(sz: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sz * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Parent = scratch
		table.insert(pieces, p)
	end
	addStick(V(1.56, 0.06, 0.06), CFrame.new(0, 0.22, 0.02))
	-- 위와 옆으로 부풀어 오른 덤불(늘어진 가지만으로는 술 장식처럼 보인다)
	for i = 0, 17 do
		local a = i * 2.4
		local r = 0.25 + (i % 6) * 0.13
		local out = V(math.cos(a) * r * 1.35, 0, math.sin(a) * r * 0.8)
		addStick(
			V(0.16, 0.8 + (i % 4) * 0.17, 0.13),
			CFrame.new(out.X, 0.5 + (i % 3) * 0.1, out.Z - 0.1)
				* CFrame.Angles(math.sin(a) * 0.9, i, -math.cos(a) * 0.9)
		)
	end
	for i = -3, 3 do
		local u = i * 0.24
		local droop = 0.55 + (math.abs(i) % 3) * 0.18
		local sway = (i % 2) * 0.16 - 0.08
		-- 위에서 바깥(+Z) 아래로 휘어져 늘어지는 개나리 꽃가지
		local cf1 = CFrame.new(u, 0.18, 0.14)
			* CFrame.Angles(math.rad(38 + (i % 3) * 8), sway, math.rad(i * 4))
		addStick(V(0.11, 0.44, 0.09), cf1)
		local cf2 = CFrame.new(u + sway * 0.4, -droop * 0.45, 0.36)
			* CFrame.Angles(math.rad(14 + (i % 2) * 10), sway, math.rad(-i * 3))
		addStick(V(0.14, droop, 0.11), cf2)
	end
	local u, off = Dress.weld(pieces, "ForsythiaCascade", {
		color = FORSYTHIA_B,
		material = Enum.Material.Grass,
	})
	u.CanCollide = false
	u.CanQuery = false
	u.CanTouch = false
	u.CastShadow = false
	u:SetAttribute("Role", "ForsythiaSpray")
	return u, off
end

-- 용접 프로토타입 2: 석미 103동 서측 조경석 사면 상단 아치형 장식 철제 울타리 (2.2m 1패널)
local function makeOrnateFenceProto(scratch: Instance): (BasePart, CFrame)
	local W = 2.2
	local H = 1.26
	local pieces: { BasePart } = {}
	local function addBar(sz: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sz * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Parent = scratch
		table.insert(pieces, p)
	end
	-- 양측 사각 기둥 + 상단 장식 캡
	addBar(V(0.08, H + 0.08, 0.08), CFrame.new(-W * 0.5, (H + 0.08) * 0.5, 0))
	addBar(V(0.12, 0.06, 0.12), CFrame.new(-W * 0.5, H + 0.11, 0))
	-- 하단·중단·상단 가로 레일
	addBar(V(W, 0.045, 0.045), CFrame.new(0, 0.12, 0))
	addBar(V(W, 0.04, 0.04), CFrame.new(0, H - 0.16, 0))
	addBar(V(W, 0.045, 0.045), CFrame.new(0, H, 0))
	-- 세로 살대 11개
	for i = 1, 11 do
		local u = -W * 0.5 + W * i / 12
		addBar(V(0.026, H - 0.12, 0.026), CFrame.new(u, H * 0.5 + 0.04, 0))
	end
	-- 상단 아치형 물결 장식(5분절 아치) + 중앙 다이아몬드 스크롤 장식
	local archPts = {
		{ u = -0.68, y = H + 0.09, r = 18 },
		{ u = -0.34, y = H + 0.17, r = 9 },
		{ u = 0.0, y = H + 0.20, r = 0 },
		{ u = 0.34, y = H + 0.17, r = -9 },
		{ u = 0.68, y = H + 0.09, r = -18 },
	}
	for _, ap in archPts do
		addBar(
			V(0.38, 0.036, 0.036),
			CFrame.new(ap.u, ap.y, 0) * CFrame.Angles(0, 0, math.rad(ap.r))
		)
	end
	for _, ang in { 45, -45 } do
		addBar(
			V(0.42, 0.036, 0.036),
			CFrame.new(0, H * 0.52, 0) * CFrame.Angles(0, 0, math.rad(ang))
		)
	end
	local u, off = Dress.weld(pieces, "SeokmiOrnateIronFence", {
		color = BRONZE_IRON,
		material = METAL,
	})
	u.CanCollide = false
	u.CanQuery = false
	u.CanTouch = false
	u.CastShadow = true
	u:SetAttribute("Role", "RockeryFence")
	return u, off
end

-- 용접 프로토타입 3: 어린이도서관 앞 흰색 고양이 얼굴 모티프 보행자 방호울타리 (2.0m 1패널)
local function makeCatGuardrailProto(scratch: Instance): (BasePart, CFrame)
	local W = 2.0
	local H = 0.96
	local pieces: { BasePart } = {}
	local function addBar(sz: Vector3, cf: CFrame)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sz * SPM
		p.CFrame = CFrame.new(cf.Position * SPM) * cf.Rotation
		p.Parent = scratch
		table.insert(pieces, p)
	end
	addBar(V(0.07, H + 0.04, 0.07), CFrame.new(-W * 0.5, (H + 0.04) * 0.5, 0))
	addBar(V(W, 0.05, 0.05), CFrame.new(0, H - 0.03, 0))
	addBar(V(W, 0.045, 0.045), CFrame.new(0, 0.14, 0))
	for _, ux in { -0.78, -0.58, -0.38, 0.38, 0.58, 0.78 } do
		addBar(V(0.025, H - 0.18, 0.025), CFrame.new(ux, H * 0.5 + 0.05, 0))
	end
	-- 중앙 고양이 얼굴 윤곽(팔각 링 + 양쪽 뾰족 귀 + 수염 2줄)
	for k = 0, 7 do
		local a = k * (math.pi / 4)
		addBar(
			V(0.24, 0.035, 0.035),
			CFrame.new(math.cos(a) * 0.27, 0.52 + math.sin(a) * 0.25, 0)
				* CFrame.Angles(0, 0, a + math.pi / 2)
		)
	end
	for _, s in { -1, 1 } do
		addBar(
			V(0.18, 0.035, 0.035),
			CFrame.new(s * 0.20, 0.80, 0) * CFrame.Angles(0, 0, math.rad(s * -52))
		)
		addBar(
			V(0.16, 0.035, 0.035),
			CFrame.new(s * 0.10, 0.82, 0) * CFrame.Angles(0, 0, math.rad(s * 42))
		)
		addBar(V(0.26, 0.024, 0.024), CFrame.new(s * 0.16, 0.48, 0))
	end
	local u, off = Dress.weld(pieces, "LibraryCatGuardrail", {
		color = WHITE,
		material = METAL,
	})
	u.CanCollide = false
	u.CanQuery = false
	u.CanTouch = false
	u.CastShadow = true
	u:SetAttribute("Role", "LibraryGuardrail")
	return u, off
end

-- 용접 프로토타입 4: 대형 유리 커튼월 격자 프레임 (안동시립어린이도서관 본관·출입동용)
local function buildWeldedMullionGrid(
	f: Dress.Face,
	name: string,
	uCenter: number,
	vCenter: number,
	wOff: number,
	width: number,
	height: number,
	cols: number,
	rows: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	local function addP(u: number, v: number, su: number, sv: number, sw: number)
		table.insert(pieces, Dress.box(f, "M", u, v, wOff, su, sv, sw, look))
	end
	for i = 0, cols do
		local u = uCenter - width * 0.5 + width * i / cols
		addP(u, vCenter, 0.07, height, 0.12)
	end
	for r = 0, rows do
		local v = vCenter - height * 0.5 + height * r / rows
		addP(uCenter, v, width, 0.08, 0.10)
	end
	local mesh = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.CanQuery = false
	mesh.Parent = f.parent
end

-- SurfaceGui 캔버스 높이 보정(60~75% 글자 높이) + 순수 ASCII 영문만 BuilderSans ExtraBold(한글 CJK 글꼴 보존!)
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

-- 1) 패턴 석재 옹벽(강남1길 서변~도서관 배후 곡선) + 상단 황금빛 개나리 군락
local function buildRetainingWallAndForsythia(out: Instance, sprigProto: BasePart, sprigOff: CFrame)
	-- 258-1 공 실측 경계선 (강남1길 서측 보도 바깥 >= 3.98m 이격, 도서관 북·서 배후 여유 >= 5.5m)
	local pts: { { number } } = {
		{ -124.8, -18.5, 1.8 }, -- 북단 테이퍼(rqxcnI 우측 끝 실측)
		{ -124.2, -14.0, 3.3 },
		{ -122.4, -2.0, 3.6 },
		{ -120.5, 14.0, 3.7 },
		{ -118.8, 28.0, 3.6 },
		{ -121.0, 38.0, 3.5 },
		{ -126.5, 46.5, 3.5 },
		{ -133.5, 52.5, 3.5 },
		{ -141.5, 58.0, 3.5 },
		{ -146.8, 65.5, 3.5 },
		{ -149.2, 75.5, 3.4 },
		{ -146.5, 86.5, 3.3 },
		{ -145.5, 97.5, 3.2 },
		{ -144.2, 108.5, 3.0 },
	}
	local rng = Random.new(50103)
	local wallFolder = Instance.new("Folder")
	wallFolder.Name = "RetainingWall"
	wallFolder.Parent = out

	for i = 1, #pts - 1 do
		local a = V(pts[i][1], 0, pts[i][2])
		local b = V(pts[i + 1][1], 0, pts[i + 1][2])
		local hAvg = (pts[i][3] + pts[i + 1][3]) * 0.5
		-- a - b (남->북 방향 = +X) 로 잡으면 로컬 +Z 가 동쪽/남동쪽(강남1길·도서관 쪽 외면)을 정확히 향한다!
		local delta = a - b
		local len = delta.Magnitude
		if len < 0.5 then
			continue
		end
		local yaw = math.atan2(-delta.Z, delta.X)
		local mid = (a + b) * 0.5
		local f: Dress.Face = {
			cf = CFrame.new(mid * SPM) * CFrame.Angles(0, yaw, 0),
			width = len,
			parent = wallFolder,
		}
		-- 옹벽 본체(두께 1.0m, -Z 언덕 쪽 매립) + 배후 성토(옹벽~구릉 빈틈 0m·돌출 0m) + 기단 + 상단 두겁
		Dress.box(
			f,
			"RetWallBody_" .. tostring(i),
			0,
			hAvg * 0.5,
			-0.50,
			len + 0.35,
			hAvg,
			1.0,
			LOOK_WALL,
			true
		)
		Dress.box(
			f,
			"RetWallEarthFill_" .. tostring(i),
			0,
			(hAvg - 0.14) * 0.5,
			-2.60,
			len + 0.45,
			hAvg - 0.14,
			4.2,
			{ color = rgb(98, 84, 62), material = Enum.Material.Ground },
			true
		)
		Dress.box(
			f,
			"RetWallFoot_" .. tostring(i),
			0,
			0.18,
			-0.42,
			len + 0.38,
			0.36,
			1.12,
			LOOK_WALL_CAP,
			true
		)
		Dress.box(
			f,
			"RetWallCap_" .. tostring(i),
			0,
			hAvg + 0.10,
			-0.45,
			len + 0.40,
			0.22,
			1.18,
			LOOK_WALL_CAP,
			true
		)
		-- 수평 석재 줄눈 띠 2줄 + 5.5m 간격 세로 신축이음 줄(구간당 1파트 용접) + 도로 가시 구간 배수공(weep holes)
		local jointPieces: { BasePart } = {
			Dress.box(
				f,
				"RetWallSeamH",
				0,
				hAvg * 0.36,
				0.02,
				len + 0.1,
				0.06,
				0.04,
				LOOK_WALL_JOINT
			),
			Dress.box(
				f,
				"RetWallSeamH",
				0,
				hAvg * 0.70,
				0.02,
				len + 0.1,
				0.06,
				0.04,
				LOOK_WALL_JOINT
			),
		}
		local joints = math.max(1, math.floor(len / 5.5))
		for j = 0, joints do
			local u = -len * 0.5 + len * j / joints
			table.insert(
				jointPieces,
				Dress.box(
					f,
					"RetWallJointV",
					u,
					hAvg * 0.5,
					0.02,
					0.09,
					hAvg - 0.15,
					0.05,
					LOOK_WALL_JOINT
				)
			)
			if i <= 8 and j < joints then
				local uw = u + (len / joints) * 0.5
				local weep = Dress.box(
					f,
					"RetWallWeep",
					uw,
					if j % 2 == 0 then 0.85 else 2.05,
					0.03,
					0.08,
					0.14,
					0.14,
					{ color = rgb(40, 42, 44), material = METAL }
				)
				weep.Shape = Enum.PartType.Cylinder
				weep.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
			end
		end
		local jMesh = Dress.weld(jointPieces, "RetWallJoints_" .. tostring(i), LOOK_WALL_JOINT)
		jMesh.CanCollide = false
		jMesh.CanQuery = false
		jMesh.Parent = wallFolder

		-- 상단 개나리 군락(실사 PBR Shrub_Azalea 노란 개나리 + 벽면 앞으로 늘어지는 용접 꽃가지)
		local spacing = if i <= 9 then 2.2 else 3.6
		local steps = math.max(2, math.floor(len / spacing))
		for k = 0, steps - 1 do
			local t = (k + 0.5) / steps
			local u = -len * 0.5 + len * t
			local wp = (f.cf * (V(u, hAvg + 0.05, -0.35) * SPM)) / SPM
			local col = if (i + k) % 3 == 0
				then FORSYTHIA_B
				elseif (i + k) % 3 == 1 then FORSYTHIA_A
				else FORSYTHIA_C
			placeShrub(
				wallFolder,
				"ForsythiaBush",
				"azalea",
				wp.X,
				hAvg + 0.12,
				wp.Z,
				V(
					rng:NextNumber(1.85, 2.65),
					rng:NextNumber(1.15, 1.75),
					rng:NextNumber(1.55, 2.25)
				),
				rng:NextNumber(0, math.pi * 2),
				col
			)
			-- 옹벽 앞 가장자리에서 아래로 찰랑이게 늘어지는 황금빛 개나리 가지 다발
			local cl = sprigProto:Clone()
			cl.Color = col
			cl.CFrame = f.cf * CFrame.new(V(u, hAvg + 0.08, 0.02) * SPM) * sprigOff
			cl.Parent = wallFolder
		end
	end

	-- 강남1길~도서관 진입로 갈림길 주황색 반사경 + 주황 라바콘 3개 (QmBYFm 좌측 실측)
	local mirF: Dress.Face = {
		cf = CFrame.new(V(-118.2, 0, 32.5) * SPM) * CFrame.Angles(0, math.rad(72), 0),
		width = 1,
		parent = wallFolder,
	}
	local post = Dress.box(
		mirF,
		"MirrorPost",
		0,
		1.35,
		0,
		2.7,
		0.09,
		0.09,
		{ color = rgb(216, 78, 36), material = METAL },
		true
	)
	post.Shape = Enum.PartType.Cylinder
	post.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	local disc = Dress.box(
		mirF,
		"ConvexMirror",
		0.18,
		2.42,
		0.12,
		0.12,
		0.76,
		0.76,
		{ color = rgb(206, 214, 222), material = METAL, reflect = 0.45 }
	)
	disc.Shape = Enum.PartType.Cylinder
	disc.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	for idx = 0, 2 do
		local cone = Dress.box(
			mirF,
			"RoadCone",
			-0.9 + idx * 0.75,
			0.36,
			0.35,
			0.72,
			0.14,
			0.14,
			{ color = rgb(224, 82, 34), material = Enum.Material.Plastic }
		)
		cone.Shape = Enum.PartType.Cylinder
		cone.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
end

-- 2) 옹벽 배후 다단 자연 수목 구릉 (추정 줄무늬 밭 완전 대체, 산91임/258-1공 5월 숲)
local function buildWoodedHill(out: Instance)
	local hill = Instance.new("Folder")
	hill.Name = "WoodedHill"
	hill.Parent = out

	local earthDark = rgb(98, 84, 62)
	local mossGreen = rgb(72, 104, 50)
	local grassSpring = rgb(86, 120, 56)
	local pineNeedle = rgb(108, 90, 64)

	-- 다단 자연 언덕 지형 블록 (DistrictBounds·강남5길 보도·옹벽 배후 이격 100% OBB 검증)
	type HillTier = {
		cx: number,
		cz: number,
		sx: number,
		sz: number,
		topY: number,
		yaw: number,
		col: Color3,
		mat: Enum.Material,
	}
	local tiers: { HillTier } = {
		-- 1단: 옹벽 배후 전체 기반 (y=0..3.45m, 북변 강남5길 +6.73° 평행, 옹벽 돌출 0m)
		{
			cx = -193.0,
			cz = 2.0,
			sx = 118.0,
			sz = 52.0,
			topY = 3.45,
			yaw = 6.73,
			col = earthDark,
			mat = Enum.Material.Ground,
		},
		{
			cx = -135.2,
			cz = 4.5,
			sx = 25.0,
			sz = 44.0,
			topY = 3.50,
			yaw = 7.35,
			col = grassSpring,
			mat = Enum.Material.Grass,
		},
		{
			cx = -150.0,
			cz = 43.5,
			sx = 42.0,
			sz = 22.0,
			topY = 3.45,
			yaw = 43.0,
			col = mossGreen,
			mat = Enum.Material.Grass,
		},
		{
			cx = -201.5,
			cz = 72.0,
			sx = 103.0,
			sz = 78.0,
			topY = 3.40,
			yaw = 0.0,
			col = mossGreen,
			mat = Enum.Material.Grass,
		},
		-- 2단: 중턱 완만한 숲 구릉 (y=3.4..6.2m)
		{
			cx = -197.0,
			cz = 12.0,
			sx = 108.0,
			sz = 50.0,
			topY = 6.20,
			yaw = 6.73,
			col = mossGreen,
			mat = Enum.Material.Grass,
		},
		{
			cx = -207.0,
			cz = 74.0,
			sx = 92.0,
			sz = 66.0,
			topY = 6.10,
			yaw = -2.0,
			col = pineNeedle,
			mat = Enum.Material.Ground,
		},
		{
			cx = -156.0,
			cz = 8.0,
			sx = 38.0,
			sz = 40.0,
			topY = 5.40,
			yaw = 7.35,
			col = grassSpring,
			mat = Enum.Material.Grass,
		},
		-- 3단: 서측 상부 능선 (y=6.2..11.8m, 서측 방벽 앞 수목 언덕)
		{
			cx = -218.0,
			cz = 22.0,
			sx = 68.0,
			sz = 56.0,
			topY = 9.40,
			yaw = 4.0,
			col = pineNeedle,
			mat = Enum.Material.Ground,
		},
		{
			cx = -222.0,
			cz = 78.0,
			sx = 60.0,
			sz = 54.0,
			topY = 9.10,
			yaw = -2.0,
			col = mossGreen,
			mat = Enum.Material.Grass,
		},
		{
			cx = -236.0,
			cz = 48.0,
			sx = 34.0,
			sz = 86.0,
			topY = 11.80,
			yaw = 0.0,
			col = mossGreen,
			mat = Enum.Material.Grass,
		},
	}
	for idx, t in tiers do
		local cf = CFrame.new(t.cx, t.topY * 0.5, t.cz) * CFrame.Angles(0, math.rad(t.yaw), 0)
		makeBox(
			hill,
			"HillTier_" .. tostring(idx),
			cf,
			V(t.sx, t.topY, t.sz),
			t.col,
			t.mat,
			true,
			false,
			"HillTerrain"
		)
	end

	-- 동·북 사면 경사 웨지 (+Z 가 높은 쪽, -Z 가 낮은 쪽; 단차 계단감을 부드러운 비탈로 전환)
	local slopes: { { number } } = {
		-- {cx, baseY, cz, width, rise, run, yawDeg}
		{ -144.0, 3.4, 6.0, 44.0, 2.0, 16.0, -82.65 },
		{ -164.0, 5.8, 18.0, 58.0, 3.2, 20.0, -85.0 },
		{ -174.0, 3.4, 74.0, 60.0, 2.7, 18.0, -90.0 },
		{ -198.0, 6.0, 78.0, 56.0, 3.1, 20.0, -92.0 },
		{ -212.0, 9.2, 48.0, 82.0, 2.6, 16.0, -90.0 },
		{ -193.0, 0.0, -22.2, 108.0, 3.45, 12.0, 6.73 }, -- 북측 강남5길 평행 사면 (보도 +0.99m 이격)
	}
	for idx, s in slopes do
		local cf = CFrame.new(s[1], s[2] + s[5] * 0.5, s[3]) * CFrame.Angles(0, math.rad(s[7]), 0)
		makeWedge(
			hill,
			"HillSlope_" .. tostring(idx),
			cf,
			V(s[4], s[5], s[6]),
			if idx % 2 == 0 then pineNeedle else mossGreen,
			if idx % 2 == 0 then Enum.Material.Ground else Enum.Material.Grass,
			true,
			"HillSlope"
		)
	end

	-- 북측 강남5길 코너 등산로 입구 소광장 + 벤치 2개 + 녹색 연석 (f0ejB4 · WbOmNq 실측, 보도 이격)
	local trailF: Dress.Face = {
		cf = CFrame.new(V(-133.5, 0, -28.0) * SPM) * CFrame.Angles(0, math.rad(6.73), 0),
		width = 12.5,
		parent = hill,
	}
	Dress.box(trailF, "TrailheadPad", 0, 0.08, 0, 12.5, 0.16, 8.5, LOOK_GRANITE, true)
	for _, bx in { -2.8, 1.8 } do
		Dress.box(trailF, "TrailBenchSeat", bx, 0.46, -2.6, 1.8, 0.09, 0.48, LOOK_WOOD, true)
		Dress.box(trailF, "TrailBenchBack", bx, 0.78, -2.84, 1.8, 0.38, 0.07, LOOK_WOOD)
		for _, lx in { -0.72, 0.72 } do
			Dress.box(
				trailF,
				"TrailBenchLeg",
				bx + lx,
				0.24,
				-2.6,
				0.08,
				0.44,
				0.42,
				LOOK_DARK_METAL
			)
		end
	end
	-- 강남5길 변 녹색 도장 낮음 옹벽 연석 (WbOmNq 실측, 강남5길 남측 보도 +0.45m 외측 평행)
	local nCurbF: Dress.Face = {
		cf = CFrame.new(V(-193.0, 0, -28.6) * SPM) * CFrame.Angles(0, math.rad(6.73), 0),
		width = 108,
		parent = hill,
	}
	Dress.box(
		nCurbF,
		"NorthGreenCurb",
		0,
		0.42,
		0,
		108.0,
		0.84,
		0.36,
		{ color = rgb(76, 118, 56), family = "painted_concrete" },
		true
	)

	-- 지형 높이 조회 함수 (CFrame.Angles(0, yaw) 역변환으로 회전 블록에서도 수목 부유·매몰 0건)
	local function hillHeightAt(x: number, z: number): number
		local best = 0.12
		for _, t in tiers do
			local dx = x - t.cx
			local dz = z - t.cz
			local r = math.rad(t.yaw)
			local ca, sa = math.cos(r), math.sin(r)
			local lx = dx * ca - dz * sa
			local lz = dx * sa + dz * ca
			if math.abs(lx) <= t.sx * 0.5 - 0.4 and math.abs(lz) <= t.sz * 0.5 - 0.4 then
				if t.topY > best then
					best = t.topY
				end
			end
		end
		return best
	end

	-- 5월 신록 숲 수관 (~104그루 1파트 PBR MeshTemplates 수목: 활엽수 + 한국 소나무 혼합)
	local rng = Random.new(50258)
	local treeKinds = {
		{ k = "Tree_Deciduous", sp = "zelkova", hMin = 10.0, hMax = 15.2 },
		{ k = "Tree_Deciduous__2", sp = "oak", hMin = 9.5, hMax = 14.5 },
		{ k = "Tree_Pine", sp = "pine", hMin = 10.5, hMax = 15.0 },
		{ k = "Tree_Pine", sp = "pine", hMin = 9.0, hMax = 13.8 },
	}
	local function isInsideLibraryOrRoad(x: number, z: number): boolean
		if x > -126.0 and z < 44.0 then
			return true
		end
		if x > -152.0 and z > 44.0 then
			return true
		end
		if z < -31.0 then
			return true
		end
		return false
	end

	-- 규칙 격자 + 자연 지터 배치로 구릉 전체에 밀도 높고 균일한 숲 형성
	for gx = -248, -130, 12 do
		for gz = -24, 108, 12 do
			local tx = gx + rng:NextNumber(-4.2, 4.2)
			local tz = gz + rng:NextNumber(-4.2, 4.2)
			if isInsideLibraryOrRoad(tx, tz) or not DistrictBounds.contains(tx, tz, 2.2) then
				continue
			end
			local y = hillHeightAt(tx, tz)
			if y < 2.5 then
				continue
			end
			local pick = treeKinds[rng:NextInteger(1, #treeKinds)]
			placeTree(
				hill,
				pick.k,
				tx,
				y - 0.15,
				tz,
				rng:NextNumber(pick.hMin, pick.hMax),
				rng:NextNumber(0, math.pi * 2),
				pick.sp
			)
			-- 일부 나무 아래 자연 하층 관목(MeshTemplates.placeShrub, 구형 0건)
			if rng:NextNumber() < 0.58 then
				local sx = tx + rng:NextNumber(-2.6, 2.6)
				local sz = tz + rng:NextNumber(-2.6, 2.6)
				if not isInsideLibraryOrRoad(sx, sz) then
					local sy = hillHeightAt(sx, sz)
					if sy >= 2.5 then
						local shKind: MeshTemplates.ShrubKind = if rng:NextNumber() < 0.5
							then "pine_dwarf"
							else "boxwood"
						placeShrub(
							hill,
							"HillUnderbrush",
							shKind,
							sx,
							sy,
							sz,
							V(
								rng:NextNumber(1.3, 2.4),
								rng:NextNumber(0.8, 1.4),
								rng:NextNumber(1.3, 2.3)
							),
							rng:NextNumber(0, math.pi * 2),
							if shKind == "pine_dwarf" then rgb(58, 92, 44) else rgb(76, 114, 52)
						)
					end
				end
			end
		end
	end

	-- 옹벽 바로 뒤 사면 전경 수목(103동에서 정면으로 보이는 키 큰 소나무·활엽수 실루엣 보강)
	local ridgeEdgeTrees: { { number } } = {
		{ -128.5, -10.0, 12.2 },
		{ -126.5, 4.0, 13.0 },
		{ -125.0, 18.0, 12.6 },
		{ -124.5, 31.0, 11.8 },
		{ -131.5, 44.0, 12.4 },
		{ -142.0, 52.0, 13.2 },
		{ -153.5, 62.0, 13.8 },
		{ -154.0, 76.0, 13.4 },
		{ -152.5, 90.0, 12.8 },
		{ -151.0, 104.0, 12.2 },
	}
	for idx, rt in ridgeEdgeTrees do
		local y = hillHeightAt(rt[1], rt[2])
		local kind = if idx % 2 == 0 then "Tree_Pine" else "Tree_Deciduous"
		placeTree(
			hill,
			kind,
			rt[1],
			math.max(y, 3.35) - 0.12,
			rt[2],
			rt[3],
			idx * 1.15,
			if idx % 2 == 0 then "pine" else "zelkova"
		)
	end
end

-- 3) 석미한아름 103동·102동 서측 조경석 사면 + 용접 아치형 장식 철제 울타리 (r5zZKeu·MJuxrqGR·Vch9xgYS 실측)
local function buildSeokmiWestRockery(out: Instance, fenceProto: BasePart, fenceOff: CFrame)
	local rockFolder = Instance.new("Folder")
	rockFolder.Name = "SeokmiWestRockery"
	rockFolder.Parent = out

	local rng = Random.new(10355)
	local runs: { { name: string, width: number, pts: { { number } } } } = {
		-- 북측 구간(102동·북서 녹지대 서측, 강남1길 보도 및 SeokmiNWSpine 모두 >= +1.70m 이격)
		{
			name = "North",
			width = 2.8,
			pts = {
				{ -101.6, -12.0 },
				{ -100.2, 4.0 },
				{ -99.0, 18.0 },
				{ -98.0, 31.0 },
				{ -97.2, 41.0 },
			},
		},
		-- 남측 구간(103동 바로 서측! 서측 진입로·강남1길 보도·SeokmiNWSpine 모두 양의 이격 검증)
		{
			name = "South",
			width = 2.0,
			pts = {
				{ -94.5, 65.5 },
				{ -93.6, 73.0 },
				{ -91.7, 78.5 },
			},
		},
	}

	local rockCols = {
		rgb(74, 76, 80),
		rgb(88, 86, 84),
		rgb(66, 68, 72),
		rgb(96, 94, 90),
	}
	local shrubCols = {
		rgb(76, 126, 44), -- 신선한 연녹 회양목
		rgb(52, 86, 42), -- 짙은 사철/둥근소나무
		rgb(138, 84, 66), -- 적갈색/자주 잎 관목 (MJuxrqGR 실측)
		rgb(98, 128, 52), -- 황녹색 관목
	}
	local PANEL_W = 2.2

	for _, run in runs do
		local bw = run.width
		for i = 1, #run.pts - 1 do
			local a = V(run.pts[i][1], 0, run.pts[i][2])
			local b = V(run.pts[i + 1][1], 0, run.pts[i + 1][2])
			-- a - b (+X=북) 로 잡으면 로컬 +Z = 동쪽(석미 주차장/차로를 바라보는 조경석 사면), -Z = 서쪽(정상+철제울타리)
			local delta = a - b
			local len = delta.Magnitude
			if len < 0.5 then
				continue
			end
			local yaw = math.atan2(-delta.Z, delta.X)
			local mid = (a + b) * 0.5
			local f: Dress.Face = {
				cf = CFrame.new(mid * SPM) * CFrame.Angles(0, yaw, 0),
				width = len,
				parent = rockFolder,
			}

			-- 경사 흙·잔디 둑: 서측(-Z) 정상 y=1.36m -> 동측(+Z) 주차장 연석 y=0.12m
			Dress.box(
				f,
				"RockeryCrest_" .. run.name,
				0,
				0.68,
				-bw * 0.28,
				len + 0.3,
				1.36,
				bw * 0.44,
				{ color = rgb(98, 122, 62), material = Enum.Material.Grass },
				true
			)
			-- 경사면 웨지: +pi 회전으로 높은 면이 서측 정상(-Z)에 밀착하고 동측 석미 차로(+Z)로 완만히 하강!
			local slopeCf = CFrame.new(mid.X, 0.72, mid.Z)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.new(0, 0, bw * 0.16)
				* CFrame.Angles(0, math.pi, 0)
			makeWedge(
				rockFolder,
				"RockerySlope_" .. run.name,
				slopeCf,
				V(len + 0.2, 1.24, bw * 0.62),
				rgb(104, 92, 72),
				Enum.Material.Ground,
				true,
				"RockerySlope"
			)
			-- 동측 하단 화강석 연석 띠
			Dress.box(
				f,
				"RockeryCurb_" .. run.name,
				0,
				0.12,
				bw * 0.48,
				len + 0.2,
				0.24,
				0.20,
				LOOK_GRANITE,
				true
			)

			-- 상단 서측 화강석 기초 + 용접 아치형 장식 철제 울타리
			Dress.box(
				f,
				"FenceCoping_" .. run.name,
				0,
				1.42,
				-bw * 0.42,
				len + 0.2,
				0.18,
				0.26,
				LOOK_GRANITE,
				true
			)
			local colWall = Dress.box(
				f,
				"FenceCollider_" .. run.name,
				0,
				2.12,
				-bw * 0.42,
				len,
				1.24,
				0.14,
				{ color = BRONZE_IRON },
				true
			)
			colWall.Transparency = 1
			colWall.CastShadow = false
			local panels = math.max(1, math.floor(len / PANEL_W + 0.5))
			local stepW = len / panels
			for pIdx = 0, panels - 1 do
				local u = -len * 0.5 + (pIdx + 0.5) * stepW
				local cl = fenceProto:Clone()
				cl.CFrame = f.cf * CFrame.new(V(u, 1.50, -bw * 0.42) * SPM) * fenceOff
				cl.Parent = rockFolder
			end

			-- 2단 자연석(조경석) + 관목 혼식 (하단·중단 엇갈림 배치, 구형 관목 0건)
			local rockStep = 1.65
			local nRocks = math.max(2, math.floor(len / rockStep))
			for rIdx = 0, nRocks - 1 do
				local u = -len * 0.5 + (rIdx + 0.5) * (len / nRocks)
				-- 하단 대형 암석
				local r1 = Dress.box(
					f,
					"RockeryBoulderL",
					u + rng:NextNumber(-0.22, 0.22),
					0.34,
					bw * 0.26 + rng:NextNumber(-0.10, 0.08),
					rng:NextNumber(0.75, 1.25),
					rng:NextNumber(0.48, 0.72),
					rng:NextNumber(0.58, 0.85),
					{ color = rockCols[rng:NextInteger(1, #rockCols)], family = "slate_stone" },
					true
				)
				r1.CFrame *= CFrame.Angles(
					rng:NextNumber(-0.18, 0.18),
					rng:NextNumber(-0.4, 0.4),
					rng:NextNumber(-0.14, 0.14)
				)
				-- 중단 암석 (엇갈림)
				if rIdx % 2 == 0 then
					local r2 = Dress.box(
						f,
						"RockeryBoulderU",
						u + 0.55,
						0.84,
						-bw * 0.04 + rng:NextNumber(-0.08, 0.08),
						rng:NextNumber(0.68, 1.12),
						rng:NextNumber(0.42, 0.65),
						rng:NextNumber(0.52, 0.78),
						{ color = rockCols[rng:NextInteger(1, #rockCols)], family = "slate_stone" },
						true
					)
					r2.CFrame *= CFrame.Angles(
						rng:NextNumber(-0.16, 0.16),
						rng:NextNumber(-0.4, 0.4),
						rng:NextNumber(-0.14, 0.14)
					)
				end
				-- 바위 사이 5월 녹색·적갈색 관목 (MeshTemplates.placeShrub)
				local sOffZ = if rIdx % 2 == 0 then bw * 0.12 else -bw * 0.12
				local sY = if rIdx % 2 == 0 then 0.58 else 1.06
				local wp = (f.cf * (V(u + 0.28, sY, sOffZ) * SPM)) / SPM
				local shCol = shrubCols[(rIdx + i) % #shrubCols + 1]
				local shKind: MeshTemplates.ShrubKind = if shCol == shrubCols[3]
					then "azalea"
					elseif shCol == shrubCols[2] then "pine_dwarf"
					else "boxwood"
				placeShrub(
					rockFolder,
					"RockeryShrub",
					shKind,
					wp.X,
					sY,
					wp.Z,
					V(
						rng:NextNumber(0.72, 1.18),
						rng:NextNumber(0.45, 0.76),
						rng:NextNumber(0.68, 1.08)
					),
					rng:NextNumber(0, math.pi * 2),
					shCol
				)
			end
		end
	end

	-- 남측 103동 앞 소나무 1그루 + 북측 조경석 사면 소나무·벚나무 2그루 (Vch9xgYS·MJuxrqGR 실측)
	placeTree(rockFolder, "Tree_Pine", -94.2, 1.25, 66.8, 6.2, 0.8, "pine")
	placeTree(rockFolder, "Tree_Pine", -99.6, 1.25, 16.5, 7.0, 2.2, "pine")
	placeTree(rockFolder, "Tree_Deciduous", -98.0, 1.25, 36.5, 6.8, 1.4, "cherry")
end

-- 아치형 곡면 태양광 지붕 캐노피(안동시립어린이도서관 본관 및 남측 별관 시그니처 실루엣)
local function buildArchedSolarRoof(
	f: Dress.Face,
	tag: string,
	uCenter: number,
	baseY: number,
	depthCenter: number,
	spanU: number,
	chordD: number,
	archRise: number
)
	local solarLook: Dress.Look =
		{ color = rgb(44, 56, 72), family = "metal_panel", reflect = 0.22 }
	local framePieces: { BasePart } = {}
	local solarPieces: { BasePart } = {}
	local segs = 5
	for i = 0, segs - 1 do
		local t = (i + 0.5) / segs - 0.5 -- -0.4..+0.4
		local localU = uCenter + t * spanU
		-- 곡면 포물선 아치 높이 + 기울기
		local yOff = archRise * (1 - 4 * t * t) + 0.85
		local pitchRad = math.atan2(-8 * archRise * t, spanU)
		local segW = spanU / segs + 0.14
		local rib = Dress.box(
			f,
			tag .. "_Frame_" .. tostring(i),
			localU,
			baseY + yOff,
			depthCenter,
			segW,
			0.18,
			chordD,
			LOOK_WHITE_PANEL
		)
		rib.CFrame *= CFrame.Angles(0, 0, pitchRad)
		table.insert(framePieces, rib)
		local pv = Dress.box(
			f,
			tag .. "_Solar_" .. tostring(i),
			localU,
			baseY + yOff + 0.12,
			depthCenter,
			segW - 0.10,
			0.06,
			chordD - 0.35,
			solarLook
		)
		pv.CFrame *= CFrame.Angles(0, 0, pitchRad)
		table.insert(solarPieces, pv)
	end
	local frameMesh = Dress.weld(framePieces, tag .. "_Frame", LOOK_WHITE_PANEL)
	frameMesh.CanCollide = false
	frameMesh.CanQuery = false
	frameMesh.Parent = f.parent
	local solarMesh = Dress.weld(solarPieces, tag .. "_Solar", solarLook)
	solarMesh.CanCollide = false
	solarMesh.CanQuery = false
	solarMesh.Parent = f.parent
	-- 지붕 지지 경사 강재 스트럿 6본(1파트 용접)
	local strutPieces: { BasePart } = {}
	for _, su in { -spanU * 0.36, 0, spanU * 0.36 } do
		for _, sd in { -chordD * 0.34, chordD * 0.34 } do
			table.insert(
				strutPieces,
				Dress.box(
					f,
					tag .. "_Strut",
					uCenter + su,
					baseY + 0.58,
					depthCenter + sd,
					0.14,
					1.35,
					0.14,
					LOOK_SILVER_METAL
				)
			)
		end
	end
	local strutMesh = Dress.weld(strutPieces, tag .. "_Struts", LOOK_SILVER_METAL)
	strutMesh.CanCollide = false
	strutMesh.CanQuery = false
	strutMesh.Parent = f.parent
end

-- 4) 대형 노란 프레임 건물: 안동시립어린이도서관 (강남5길 113-14) + 붉은 벽돌 광장 + 북측 주차장 + 고양이 울타리
local function buildChildrenLibraryComplex(
	out: Instance,
	catRailProto: BasePart,
	catRailOff: CFrame
)
	local lib = Instance.new("Folder")
	lib.Name = "ChildrenLibrary"
	lib.Parent = out

	-- 기준 프레임: 중심 (-128.5, 96.5), 정면(+Z) = ENE 98° (석미 103동·강남1길 대면), +X = NNW, -X = SSE
	-- 모든 모서리 DistrictBounds (z <= 114.2) 및 옹벽(x >= -144)·강남1길 완전 이격 검증 완료!
	local base = CFrame.new(V(-128.5, 0, 96.5) * SPM) * CFrame.Angles(0, math.rad(98.0), 0)
	local frontZ = 6.8 -- 전면 외벽(+Z)
	local F: Dress.Face = {
		cf = base * CFrame.new(V(0, 0, frontZ) * SPM),
		width = 34.0,
		parent = lib,
	}
	local N: Dress.Face = {
		cf = base * CFrame.new(V(15.2, 0, 0) * SPM) * CFrame.Angles(0, math.pi / 2, 0),
		width = 13.6,
		parent = lib,
	}
	local S: Dress.Face = {
		cf = base * CFrame.new(V(-16.2, 0, 0) * SPM) * CFrame.Angles(0, -math.pi / 2, 0),
		width = 13.6,
		parent = lib,
	}
	local depthM = frontZ * 2 -- 13.6m

	-- ── (A) 중앙 시그니처 대형 노란 프레임 청색 커튼월 본관 (u = -10.8 .. +2.8, 폭 13.6m, 높이 10.8m) ──
	Dress.mass(F, "LibMainCore", -10.8, 2.8, 0, 10.8, 0.0, depthM, LOOK_LIGHT_GRAY)
	-- 1층 연회색 석재 기단 + 리세스 유리창 + 파스텔 공지 현수막 판(비판독 소문자 제외, 깔끔한 빈 판)
	Dress.box(F, "LibMainBase1F", -4.0, 1.65, -0.04, 13.6, 3.3, 0.36, LOOK_LIGHT_GRAY, true)
	Dress.box(
		F,
		"LibMain1FGlass",
		-4.0,
		1.45,
		0.14,
		12.2,
		2.35,
		0.05,
		{ color = GLASS_DARK, reflect = 0.20 }
	)
	buildWeldedMullionGrid(
		F,
		"LibMain1FMullions",
		-4.0,
		1.45,
		0.18,
		12.2,
		2.35,
		8,
		1,
		LOOK_DARK_METAL
	)
	-- 1층 상단 좌·우 빈 안내 배너판(h5_crops1 실측 색감: 연민트·연살구)
	Dress.box(F, "LibBannerL", -7.2, 3.05, 0.24, 5.2, 0.72, 0.06, { color = rgb(196, 224, 222) })
	Dress.box(F, "LibBannerR", -1.4, 3.05, 0.24, 5.4, 0.72, 0.06, { color = rgb(236, 212, 198) })

	-- 2~3층 대형 황금 노란색 돌출 박스 프레임 (깊이 0.96m 돌출! MJuxrqGR·Vch9xgYS·6BqO3Ag 의 핵심 랜드마크)
	local yU0, yU1 = -10.8, 2.8
	local yMid = (yU0 + yU1) * 0.5 -- -4.0
	local yW = yU1 - yU0 -- 13.6m
	local frameD = 0.96
	Dress.box(
		F,
		"YellowFrameTop",
		yMid,
		10.35,
		frameD * 0.5 - 0.15,
		yW + 0.2,
		1.15,
		frameD,
		LOOK_YELLOW_FRAME,
		true
	)
	Dress.box(
		F,
		"YellowFrameBot",
		yMid,
		3.68,
		frameD * 0.5 - 0.15,
		yW + 0.2,
		0.68,
		frameD,
		LOOK_YELLOW_FRAME,
		true
	)
	Dress.box(
		F,
		"YellowFrameL",
		yU0 + 0.52,
		7.0,
		frameD * 0.5 - 0.15,
		1.08,
		7.4,
		frameD,
		LOOK_YELLOW_FRAME,
		true
	)
	Dress.box(
		F,
		"YellowFrameR",
		yU1 - 0.52,
		7.0,
		frameD * 0.5 - 0.15,
		1.08,
		7.4,
		frameD,
		LOOK_YELLOW_FRAME,
		true
	)
	-- 노란 프레임 우측 측면(+u) 세로 보조창 2개(h5_crops1 상단 좌측 실측)
	Dress.box(F, "YellowReturnMass", yU1 - 0.22, 7.0, -1.6, 0.6, 7.4, 3.6, LOOK_YELLOW_FRAME)
	-- 2~3층 대형 반사 청색 커튼월 + 10칸 × 3단 용접 흰색/은색 멀리언 + 2·3층 스팬드럴 띠 (벽면 w=0 밀착)
	Dress.box(F, "YellowCurtainGlass", yMid, 6.98, 0.04, yW - 2.1, 6.05, 0.08, {
		color = GLASS_BLUE,
		reflect = 0.34,
	})
	Dress.box(F, "YellowSpandrelMid", yMid, 6.85, 0.09, yW - 2.1, 0.52, 0.06, {
		color = rgb(44, 66, 90),
		material = METAL,
	})
	buildWeldedMullionGrid(
		F,
		"YellowCurtainMullions",
		yMid,
		6.98,
		0.11,
		yW - 2.1,
		6.05,
		10,
		3,
		LOOK_SILVER_METAL
	)
	-- 본관 상부 아치형 곡면 태양광 지붕 캐노피
	buildArchedSolarRoof(F, "MainArchRoof", yMid, 10.8, -5.8, 12.8, 8.6, 2.2)

	-- ── (B) 중앙~북측 연결 리세스 루버 벽 + 1층 정문 캐노피 '안동시립어린이도서관' (u = +2.8 .. +7.0) ──
	Dress.mass(F, "LibConnectorCore", 2.8, 7.0, 0, 10.8, 1.4, depthM, LOOK_WHITE_PANEL)
	-- 수평 흰색 루버 슬랫 (용접 1파트, 6BqO3Ag 실측)
	local louverPieces: { BasePart } = {}
	for k = 0, 6 do
		table.insert(
			louverPieces,
			Dress.box(F, "L", 4.9, 8.3 + k * 0.34, -1.25, 4.1, 0.11, 0.22, LOOK_WHITE_PANEL)
		)
	end
	local louverMesh = Dress.weld(louverPieces, "LibConnectorLouvers", LOOK_WHITE_PANEL)
	louverMesh.CanCollide = false
	louverMesh.Parent = lib
	-- 중앙 연결부 2층 깊은 청색 커튼월 (리세스 벽 w=-1.40 밀착)
	Dress.box(
		F,
		"ConnGlass2F",
		4.9,
		5.75,
		-1.37,
		4.0,
		4.2,
		0.06,
		{ color = GLASS_BLUE, reflect = 0.30 }
	)
	buildWeldedMullionGrid(F, "ConnMullions2F", 4.9, 5.75, -1.31, 4.0, 4.2, 3, 2, LOOK_DARK_METAL)
	-- 1층 정문 돌출 캐노피(리세스 벽 -1.40 에서 전면 +1.525 까지 연결) + '안동시립어린이도서관' 간판 + 4연 유리문
	Dress.box(F, "EntryCanopyTop", 4.9, 3.42, 0.05, 5.8, 0.78, 2.95, LOOK_WHITE_PANEL, true)
	Dress.box(F, "EntryCanopyTrim", 4.9, 3.12, 0.08, 5.86, 0.20, 2.98, LOOK_DARK_METAL)
	fitSignCanvas(
		Dress.sign(F, 4.9, 3.44, 1.58, 5.4, 0.62, WHITE, {
			{ text = "안동시립어린이도서관", color = INK, y = 0.36, sy = 0.56 },
			{
				text = "Andong Municipal Children's Library",
				color = rgb(78, 86, 98),
				y = 0.78,
				sy = 0.22,
			},
		}, { lit = true }),
		116
	)
	Dress.box(
		F,
		"EntryGlassDoors",
		4.9,
		1.48,
		-1.36,
		4.6,
		2.85,
		0.08,
		{ color = GLASS_DARK, reflect = 0.25 }
	)
	buildWeldedMullionGrid(F, "EntryDoorFrames", 4.9, 1.48, -1.30, 4.6, 2.85, 4, 1, LOOK_DARK_METAL)
	Dress.box(F, "EntryMat", 4.9, 0.03, -0.35, 3.2, 0.04, 1.4, LOOK_DARK_STONE)
	Dress.plate(F, 2.55, "113-14")

	-- ── (C) 북측 백색 경사 매스 출입동 + 북측 벽 노란 테두리 대형 원형창 2개 (u = +7.0 .. +15.2, 높이 11.8m) ──
	Dress.mass(F, "LibNorthWing", 7.0, 15.2, 0, 11.6, 0.0, depthM, LOOK_WHITE_PANEL)
	-- 상단 3층 경사 백색 돌출 박스 (h5_crops1 상단 좌측·하단 좌측 실측)
	Dress.box(F, "NorthCrownBox", 11.1, 8.95, 0.32, 8.2, 5.3, 1.15, LOOK_WHITE_PANEL, true)
	-- 3층 가로 4연 창 + 시그니처 노란색 내부 테두리 프레임!
	Dress.box(F, "NorthWinYellowTrim", 11.1, 9.55, 0.90, 5.55, 1.65, 0.14, LOOK_YELLOW_FRAME)
	Dress.box(
		F,
		"NorthWinGlass3F",
		11.1,
		9.55,
		0.98,
		5.15,
		1.28,
		0.04,
		{ color = GLASS_BLUE, reflect = 0.30 }
	)
	buildWeldedMullionGrid(F, "NorthWinMul3F", 11.1, 9.55, 1.02, 5.15, 1.28, 4, 1, LOOK_DARK_METAL)
	-- 백색 상단 정면 '강남5길 113-14' 입체 문자 (h5_crops1 실측)
	fitSignCanvas(
		Dress.sign(F, 11.1, 7.65, 0.94, 5.4, 0.72, nil, {
			{ text = "강남5길 113-14", color = rgb(62, 68, 76), sy = 0.78, thick = 0.025 },
		}, { lit = false }),
		108
	)
	-- 1~2층 대형 반사 청색 커튼월 + 낮은 화단 기단 (벽면 w=0 밀착)
	Dress.box(
		F,
		"NorthGlass12F",
		11.1,
		3.25,
		0.03,
		7.2,
		5.7,
		0.06,
		{ color = GLASS_BLUE, reflect = 0.34 }
	)
	buildWeldedMullionGrid(F, "NorthMul12F", 11.1, 3.25, 0.08, 7.2, 5.7, 5, 3, LOOK_DARK_METAL)
	Dress.box(F, "NorthPlinthPlanter", 11.1, 0.55, 0.65, 8.0, 1.10, 0.90, LOOK_GRANITE, true)
	for px = 8.0, 14.0, 2.0 do
		local wp = (F.cf * (V(px, 1.12, 0.65) * SPM)) / SPM
		placeShrub(
			lib,
			"NorthPlanterHedge",
			"hedge",
			wp.X,
			1.12,
			wp.Z,
			V(1.7, 0.48, 0.65),
			0.2,
			rgb(118, 92, 68)
		)
	end

	-- 북면(N, 석미 102동·주차장 방향! r5zZKeu · ZI6V42dd · Ve2mOS_ 실측): 대형 노란 테두리 원형창 2개 + 세로 청색 계단창!
	local portholeMuls: { BasePart } = {}
	for _, pu in { -2.4, 1.2 } do
		local ring =
			Dress.box(N, "NorthPortholeRing", pu, 8.65, 0.06, 0.18, 2.65, 2.65, LOOK_YELLOW_FRAME)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		local pGlass = Dress.box(N, "NorthPortholeGlass", pu, 8.65, 0.12, 0.12, 2.15, 2.15, {
			color = GLASS_BLUE,
			reflect = 0.32,
		})
		pGlass.Shape = Enum.PartType.Cylinder
		pGlass.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
		table.insert(
			portholeMuls,
			Dress.box(N, "NorthPortholeMulV", pu, 8.65, 0.18, 0.07, 2.10, 0.06, LOOK_DARK_METAL)
		)
		table.insert(
			portholeMuls,
			Dress.box(N, "NorthPortholeMulH", pu, 8.65, 0.18, 2.10, 0.07, 0.06, LOOK_DARK_METAL)
		)
	end
	local portholeMulU = Dress.weld(portholeMuls, "NorthPortholeMuls", LOOK_DARK_METAL)
	portholeMulU.CanCollide = false
	portholeMulU.CanQuery = false
	portholeMulU.Parent = lib
	Dress.box(
		N,
		"NorthStairGlass",
		4.6,
		5.4,
		0.08,
		2.2,
		9.6,
		0.08,
		{ color = GLASS_BLUE, reflect = 0.32 }
	)
	buildWeldedMullionGrid(N, "NorthStairMul", 4.6, 5.4, 0.14, 2.2, 9.6, 2, 6, LOOK_DARK_METAL)
	Dress.box(
		N,
		"NorthLowerWin",
		-1.4,
		4.4,
		0.06,
		2.4,
		1.25,
		0.06,
		{ color = GLASS_DARK, reflect = 0.22 }
	)

	-- ── (D) 남측 백색 + 노란 띠 별관 + 제2 아치형 태양광 지붕 (u = -16.2 .. -10.8, 높이 9.6m) ──
	Dress.mass(F, "LibSouthAnnex", -16.2, -10.8, 0, 9.6, 1.2, depthM, LOOK_WHITE_PANEL)
	Dress.box(F, "SouthYellowBand", -13.5, 4.15, -1.10, 5.5, 0.72, 0.24, LOOK_YELLOW_FRAME)
	local slotWinLook: Dress.Look = { color = GLASS_BLUE, reflect = 0.28 }
	local slotWins: { BasePart } = {}
	for i = 0, 4 do
		local su = -15.4 + i * 0.96
		table.insert(
			slotWins,
			Dress.box(F, "SouthSlotWin3F", su, 7.6, -1.16, 0.44, 1.75, 0.08, slotWinLook)
		)
		table.insert(
			slotWins,
			Dress.box(F, "SouthSlotWin2F", su, 5.2, -1.16, 0.44, 1.25, 0.08, slotWinLook)
		)
	end
	local slotWinU = Dress.weld(slotWins, "SouthSlotWins", slotWinLook)
	slotWinU.CanCollide = false
	slotWinU.CanQuery = false
	slotWinU.Parent = lib
	-- 남측 전면 1층 낮은 노란 프레임 확장 날개 (uh1g-jmi 좌측 실측)
	Dress.mass(F, "SouthLowWing", -15.8, -10.6, 0, 3.6, -0.4, 6.2, LOOK_YELLOW_FRAME)
	Dress.box(
		F,
		"SouthLowGlass",
		-13.2,
		1.65,
		0.43,
		4.2,
		2.1,
		0.06,
		{ color = GLASS_DARK, reflect = 0.22 }
	)
	buildArchedSolarRoof(F, "SouthArchRoof", -13.5, 9.6, -6.2, 5.4, 7.2, 1.35)

	-- 남면(S) 창호 및 옥상 두겁(배면 B는 옹벽·언덕 밀착 비가시로 생략)
	Dress.box(
		S,
		"LibSouthWin",
		0,
		6.4,
		0.04,
		6.0,
		1.5,
		0.08,
		{ color = GLASS_BLUE, reflect = 0.24 }
	)
	Dress.box(
		F,
		"LibMainCoping",
		-4.0,
		10.94,
		-depthM * 0.5,
		13.9,
		0.28,
		depthM + 0.16,
		LOOK_DARK_METAL
	)
	Dress.box(
		F,
		"LibNorthCoping",
		11.1,
		11.74,
		-depthM * 0.5,
		8.4,
		0.28,
		depthM + 0.16,
		LOOK_DARK_METAL
	)

	-- ── (E) 동측 붉은 벽돌 어린이 광장 + 표지석 + 파란 각진 가로등 + 볼라드 + 벚나무 (PAIRS uh1g-jmi 실측) ──
	local plazaF: Dress.Face = {
		cf = base * CFrame.new(V(-3.0, 0, 13.6) * SPM),
		width = 21.5,
		parent = lib,
	}
	Dress.box(plazaF, "LibPlazaBrick", 0, 0.07, 0, 21.5, 0.14, 13.8, LOOK_PLAZA_BRICK, true)
	-- 광장 밝은 기하학 격자 포장 띠(1파트 용접)
	local plazaBands: { BasePart } = {}
	for _, pu in { -6.0, 0.0, 6.0 } do
		table.insert(
			plazaBands,
			Dress.box(plazaF, "LibPlazaBandU", pu, 0.145, 0, 0.36, 0.02, 13.5, LOOK_PLAZA_BAND)
		)
	end
	table.insert(
		plazaBands,
		Dress.box(plazaF, "LibPlazaBandZ", 0, 0.145, 0, 21.2, 0.02, 0.36, LOOK_PLAZA_BAND)
	)
	local plazaBandU = Dress.weld(plazaBands, "LibPlazaBands", LOOK_PLAZA_BAND)
	plazaBandU.CanCollide = false
	plazaBandU.CanQuery = false
	plazaBandU.Parent = lib
	-- 광장 전면 경계 짙은 원통형 볼라드 5개 + 원형 화강석 플랜터 화분 5개
	for i = -2, 2 do
		local bol = Dress.box(
			plazaF,
			"PlazaBollard",
			i * 2.8,
			0.44,
			6.4,
			0.72,
			0.18,
			0.18,
			LOOK_DARK_METAL,
			true
		)
		bol.Shape = Enum.PartType.Cylinder
		bol.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		local bowl = Dress.box(plazaF, "PlazaStoneBowl", i * 3.1, 0.34, -2.0, 0.42, 0.64, 0.64, {
			color = rgb(94, 78, 72),
			family = "slate_stone",
		}, true)
		bowl.Shape = Enum.PartType.Cylinder
		bowl.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end
	-- 광장 북동측 자연석 표지석 ('안동시립어린이도서관', ZprSeZ0·h5_crops2 실측)
	local monF: Dress.Face = {
		cf = CFrame.new(V(-111.5, 0, 84.0) * SPM) * CFrame.Angles(0, math.rad(72), 0),
		width = 3,
		parent = lib,
	}
	Dress.box(monF, "LibMonumentMound", 0, 0.20, 0, 5.2, 0.40, 3.6, {
		color = rgb(88, 118, 56),
		material = Enum.Material.Grass,
	}, true)
	Dress.box(monF, "LibMonumentPedestal", 0, 0.56, 0, 2.2, 0.42, 0.95, LOOK_GRANITE, true)
	local stone = Dress.box(monF, "LibMonumentBoulder", 0, 1.32, 0, 2.7, 1.25, 0.72, {
		color = rgb(72, 68, 66),
		family = "slate_stone",
	}, true)
	stone.CFrame *= CFrame.Angles(0, 0, math.rad(2))
	fitSignCanvas(
		Dress.sign(monF, 0, 1.35, 0.38, 2.35, 0.72, nil, {
			{ text = "안동\n시립어린이도서관", color = rgb(214, 198, 128), sy = 0.84 },
		}, { lit = false }),
		116
	)

	-- 시그니처 파란색 각진 도서관 가로등 기둥 4기 + 흰 원형 3점 장식(1파트 용접) + 노란 제설함 (PAIRS uh1g-jmi 실측)
	local pylonSpots: { { number } } = {
		{ -107.2, 87.5, 68 },
		{ -101.8, 97.5, 58 },
		{ -116.5, 55.5, 80 },
		{ -137.5, 72.5, 168 },
	}
	local pylonLook: Dress.Look = { color = PYLON_BLUE, material = METAL }
	local dotLook: Dress.Look = { color = WHITE }
	for idx, ps in pylonSpots do
		local pf: Dress.Face = {
			cf = CFrame.new(V(ps[1], 0, ps[2]) * SPM) * CFrame.Angles(0, math.rad(ps[3]), 0),
			width = 1,
			parent = lib,
		}
		Dress.box(pf, "BluePylon_" .. tostring(idx), 0, 2.25, 0, 0.34, 4.5, 0.18, pylonLook, true)
		local head = Dress.box(
			pf,
			"BluePylonHead_" .. tostring(idx),
			0,
			4.65,
			0.42,
			0.34,
			0.24,
			1.15,
			pylonLook
		)
		head.CFrame *= CFrame.Angles(math.rad(-26), 0, 0)
		local dotPieces: { BasePart } = {}
		for dIdx = 1, 3 do
			local dot = Dress.box(
				pf,
				"BluePylonDot",
				0,
				2.35 + dIdx * 0.42,
				0.10,
				0.04,
				0.16,
				0.16,
				dotLook
			)
			dot.Shape = Enum.PartType.Cylinder
			dot.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
			table.insert(dotPieces, dot)
		end
		local dotU = Dress.weld(dotPieces, "BluePylonDots_" .. tostring(idx), dotLook)
		dotU.CanCollide = false
		dotU.CanQuery = false
		dotU.Parent = lib
	end
	-- 광장 가로등 옆 노란색 제설함 (uh1g-jmi PAIRS 실측)
	local binF: Dress.Face = {
		cf = CFrame.new(V(-102.6, 0, 96.4) * SPM) * CFrame.Angles(0, math.rad(58), 0),
		width = 1,
		parent = lib,
	}
	Dress.box(binF, "YellowSandBin", 0, 0.42, 0, 0.92, 0.84, 0.68, {
		color = rgb(238, 198, 28),
		material = Enum.Material.Plastic,
	}, true)
	-- 광장 남·북측 5월 벚나무/느티나무 + 낮은 관목
	placeTree(lib, "Tree_Deciduous__2", -107.5, 0.14, 102.5, 7.6, 1.1, "cherry")
	placeTree(lib, "Tree_Deciduous", -114.8, 0.14, 83.2, 8.2, 2.4, "zelkova")
	placeShrub(
		lib,
		"PlazaBush1",
		"pine_dwarf",
		-104.5,
		0.14,
		96.5,
		V(2.4, 0.95, 1.9),
		0.4,
		rgb(56, 88, 44)
	)
	placeShrub(
		lib,
		"PlazaBush2",
		"boxwood",
		-109.5,
		0.14,
		86.2,
		V(1.6, 0.68, 1.4),
		1.3,
		rgb(74, 112, 48)
	)

	-- ── (F) 북측 도서관 주차장 (x=-139..-114, z=54..80) + 목재 자전거 쉼터 + 주차 차량 5대 (Ve2mOS_ 실측) ──
	local parkF: Dress.Face = {
		cf = CFrame.new(V(-126.5, 0, 67.5) * SPM) * CFrame.Angles(0, math.rad(8.0), 0),
		width = 22,
		parent = lib,
	}
	Dress.box(parkF, "LibParkingAsphalt", 0, 0.04, 0, 24.0, 0.08, 22.0, LOOK_ASPHALT, true)
	local carKinds: { Vehicles.VehicleKind } = { "sedan", "suv", "crossover", "compact", "sedan" }
	local parkLineLook: Dress.Look = { color = WHITE }
	local parkLines: { BasePart } = {}
	for k = 0, 5 do
		local u = -7.5 + k * 2.65
		table.insert(
			parkLines,
			Dress.box(parkF, "LibParkLine", u - 1.32, 0.09, 6.2, 0.12, 0.014, 4.9, parkLineLook)
		)
		if k < 5 then
			Dress.box(parkF, "LibWheelStop", u, 0.14, 8.0, 1.65, 0.11, 0.16, LOOK_DARK_STONE, true)
			local cp = parkF.cf * (V(u, 0.08, 6.1) * SPM)
			local lookP = parkF.cf * (V(u, 0.08, 2.0) * SPM)
			Vehicles.parkedVehicle(
				carKinds[k + 1],
				11314 + k * 37,
				CFrame.lookAt(cp, lookP),
				lib,
				3
			)
		end
	end
	local parkLineU = Dress.weld(parkLines, "LibParkLines", parkLineLook)
	parkLineU.CanCollide = false
	parkLineU.CanQuery = false
	parkLineU.Parent = lib
	-- 주차장 서측 목재·강재 지붕 쉼터 (Ve2mOS_ 우측 실측; 기둥 4본 개별 충돌 유지로 내부 통행 개방)
	Dress.box(parkF, "BikeShelterRoof", -10.2, 2.38, 5.2, 2.8, 0.14, 5.6, LOOK_WOOD, true)
	for _, sz in { 2.8, 7.6 } do
		Dress.box(
			parkF,
			"BikeShelterPost",
			-11.2,
			1.20,
			sz,
			0.12,
			2.32,
			0.12,
			LOOK_DARK_METAL,
			true
		)
		Dress.box(parkF, "BikeShelterPost", -9.2, 1.20, sz, 0.12, 2.32, 0.12, LOOK_DARK_METAL, true)
	end

	-- ── (G) 강남1길 서측 도서관 보도 흰색 고양이 얼굴 보행자 울타리 (강남1길 보도 바깥 >= +0.21m 완전 이격!) ──
	local railPts: { { number } } = {
		{ -114.6, 51.0 },
		{ -113.2, 62.0 },
		{ -112.4, 75.2 },
		{ -107.8, 84.5 },
		{ -102.8, 94.2 },
		{ -96.2, 102.6 },
		{ -88.8, 108.8 },
	}
	local CAT_W = 2.0
	for i = 1, #railPts - 1 do
		local a = V(railPts[i][1], 0, railPts[i][2])
		local b = V(railPts[i + 1][1], 0, railPts[i + 1][2])
		local delta = a - b
		local len = delta.Magnitude
		if len < 0.8 then
			continue
		end
		local yaw = math.atan2(-delta.Z, delta.X)
		local mid = (a + b) * 0.5
		local rf: Dress.Face = {
			cf = CFrame.new(mid * SPM) * CFrame.Angles(0, yaw, 0),
			width = len,
			parent = lib,
		}
		local col =
			Dress.box(rf, "CatRailCollider", 0, 0.52, 0, len, 0.96, 0.12, { color = WHITE }, true)
		col.Transparency = 1
		col.CastShadow = false
		local count = math.max(1, math.floor(len / CAT_W + 0.5))
		local step = len / count
		for cIdx = 0, count - 1 do
			local u = -len * 0.5 + (cIdx + 0.5) * step
			local cl = catRailProto:Clone()
			cl.CFrame = rf.cf * CFrame.new(V(u, 0.14, 0) * SPM) * catRailOff
			cl.Parent = lib
		end
	end
end

return function(district: Instance): number
	local existing = district:FindFirstChild("SeokmiWest")
	if existing then
		existing:Destroy()
	end

	local out = Instance.new("Folder")
	out.Name = "SeokmiWest"
	out.Parent = district

	-- 0) 추정 줄무늬 밭·과수원·산지 공터 소품 및 구 도서관 박스 정리
	cleanupGuessedWest(district, out)

	-- 용접 프로토타입 생성 -> 복제 후 원본 정리
	local scratch = Instance.new("Folder")
	scratch.Name = "_Scratch"
	scratch.Parent = out
	local sprigProto, sprigOff = makeForsythiaSprigProto(scratch)
	local fenceProto, fenceOff = makeOrnateFenceProto(scratch)
	local catRailProto, catRailOff = makeCatGuardrailProto(scratch)

	buildRetainingWallAndForsythia(out, sprigProto, sprigOff)
	buildWoodedHill(out)
	buildSeokmiWestRockery(out, fenceProto, fenceOff)
	buildChildrenLibraryComplex(out, catRailProto, catRailOff)

	sprigProto:Destroy()
	fenceProto:Destroy()
	catRailProto:Destroy()
	scratch:Destroy()

	return 1
end
