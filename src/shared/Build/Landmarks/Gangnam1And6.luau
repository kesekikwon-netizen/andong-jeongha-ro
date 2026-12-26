--!strict
-- 강남1길 67(회색 판넬·짙은 벽돌 기단)과 강남6길 9(키위학원)·14(다옴·A Class).
-- 근거: 네이버 거리뷰(2026-12-26 열람)
--   강남1길 67: sgO1ewNs8c·2RtXEmBuaS·DyGVLZoE4i·9k8sCjYwyh·2z304DNrKn
--   강남6길 9:  xV6a7YdvtA·6Q-qpaonQ6·AsV_3FuJ4w·wpE2r_rzlm
--   강남6길 14: e_5uf5p_Wp·AsV_3FuJ4w·wpE2r_rzlm·4KEm-ULa6O·yuL3nMAegX
-- 전화번호·얼굴·상표 로고·사람 이름이 든 현수막은 옮기지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 246)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local BRICK = Enum.Material.Brick
local WOOD = Enum.Material.WoodPlanks

local Gangnam1And6 = {}

-- 돌판·외장 판넬 줄눈(가로 + 엇갈린 세로)
local function joints(
	f: Dress.Face,
	u0: number,
	u1: number,
	v0: number,
	v1: number,
	dv: number,
	du: number,
	color: Color3,
	wOff: number?
)
	local w = wOff or 0.004
	local span = u1 - u0
	local mid = (u0 + u1) / 2
	local row = 0
	for v = v0, v1, dv do
		Dress.box(f, "Joint", mid, v, w, span, 0.018, 0.012, { color = color })
		local startU = u0 + 0.45 + (row % 2) * du * 0.5
		local curU = startU
		while curU < u1 - 0.15 do
			if v + dv <= v1 + 0.1 then
				Dress.box(f, "Joint", curU, v + dv / 2, w, 0.018, dv, 0.012, { color = color })
			end
			curU += du
		end
		row += 1
	end
end

-- 반복 세로 살 난간/문을 하나의 UnionOperation 으로 합쳐 파트 수를 줄인다
local function weldedRail(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	bars: number,
	look: Dress.Look,
	solid: boolean?
)
	local pieces: { BasePart } = {}
	local function addPiece(size: Vector3, pos: Vector3)
		local part = Instance.new("Part")
		part.Anchored = true
		part.Size = size * SPM
		part.Position = pos * SPM
		part.Parent = f.parent
		table.insert(pieces, part)
	end
	addPiece(V(width, 0.05, 0.05), V(0, height - 0.04, 0))
	addPiece(V(width, 0.05, 0.05), V(0, 0.12, 0))
	local count = math.max(2, bars)
	for i = 0, count do
		local px = -width / 2 + width * i / count
		local bw = if i == 0 or i == count then 0.055 else 0.03
		addPiece(V(bw, height, bw), V(px, height / 2, 0))
	end
	local mesh, center = Dress.weld(pieces, name, look)
	mesh.CanCollide = solid == true
	mesh.CFrame = f.cf * CFrame.new(V(u, v, w) * SPM) * center
	mesh.Parent = f.parent
end

-- 양면 원형 돌출 간판
local function roundBlade(
	f: Dress.Face,
	u: number,
	v: number,
	diam: number,
	board: Color3,
	labels: { Dress.Label }
)
	local disc = Dress.box(f, "RoundBlade", u, v, 0.2 + diam / 2, 0.14, diam, diam, {
		color = board,
	})
	disc.Shape = Enum.PartType.Cylinder
	Dress.box(f, "RoundArm", u, v, 0.1, 0.05, 0.05, 0.24, {
		color = rgb(164, 168, 172),
		material = METAL,
	})
	for _, s in { -1, 1 } do
		Dress.sign({
			cf = disc.CFrame * CFrame.Angles(0, s * math.pi / 2, 0),
			width = 1,
			parent = f.parent,
		}, 0, 0, 0.08, diam * 0.84, diam * 0.7, nil, labels)
	end
end

-- 1) 강남1길 67: 회색 대형 판넬 + 북서 45° 모깎기 코너 + 1층 짙은 벽돌 기단 + 흰 띠 파시아 + 짙은 갈회색 남측면
Gangnam1And6["강남1길 67"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	-- FacadeOrienter 가 덧붙인 공용 캐노피 제거
	local strayCanopy = model:FindFirstChild("FacadeCanopy")
	if strayCanopy then
		strayCanopy:Destroy()
	end

	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local TOP, CUT = 10.6, 3.0

	local greyPanel: Dress.Look = { color = rgb(138, 136, 138), family = "granite_panel" }
	local darkBrick: Dress.Look = { color = rgb(44, 34, 30), material = BRICK }
	local darkSouth: Dress.Look = { color = rgb(54, 46, 44), family = "tile_dark" }
	local fasciaW: Dress.Look = { color = rgb(236, 238, 240), material = METAL }
	local quoinDark: Dress.Look = { color = rgb(56, 54, 56), family = "slate_stone" }
	local quoinLight: Dress.Look = { color = rgb(184, 182, 182), family = "granite_panel" }
	local roofDark: Dress.Look = { color = rgb(40, 42, 46), material = METAL }
	local glassTint = rgb(58, 86, 86)

	-- 2~3층 본체(북서 모서리 45° 모깎기)
	local C = Dress.cutMass(F, "Body", -h, h, 3.4, TOP, b.D, CUT, greyPanel)

	-- 1층 실내 껍데기와 바닥·천장·가구를 모깎기 안쪽으로 다듬고, 출입문을 실제 북서 코너(C)로 옮긴다.
	-- ShopFloor 의 회전(CFrame.Rotation)은 유지해 doors2.json 축 검사가 그대로 통하도록 한다.
	local floorColor = rgb(190, 180, 166)
	local ceilColor = rgb(240, 236, 230)
	local floorMat = WOOD
	local toRemove: { Instance } = {}
	for _, child in model:GetChildren() do
		if not child:IsA("BasePart") then
			continue
		end
		local cname = child.Name
		if
			cname == "ShellFrontPierR"
			or cname == "ShellFrontHeader"
			or cname == "StorefrontCollider_1"
			or cname == "StorefrontCollider_2"
			or cname == "EntranceDoorFrame"
			or cname == "EntranceHandle"
			or cname == "EntranceStep"
		then
			table.insert(toRemove, child)
		elseif cname == "EntranceDoorGlass" then
			child.Size = V(1.86, 2.24, 0.04) * SPM
			child.CFrame = C.cf * CFrame.new(V(0, 1.14, 0.08) * SPM)
			child.CanCollide = false
		elseif cname == "ShopFloor" then
			floorColor = child.Color
			floorMat = child.Material
			local keepD = math.max(1.0, b.D - CUT - 0.2)
			local pos = (F.cf * CFrame.new(V(0, 0.02, -(CUT + b.D - 0.2) / 2) * SPM)).Position
			child.Size = V(b.W - 0.4, 0.04, keepD) * SPM
			child.CFrame = CFrame.new(pos) * child.CFrame.Rotation
		elseif cname == "ShopCeiling" then
			ceilColor = child.Color
			local keepD = math.max(1.0, b.D - CUT - 0.2)
			local pos = (F.cf * CFrame.new(V(0, 3.185, -(CUT + b.D - 0.2) / 2) * SPM)).Position
			child.Size = V(b.W - 0.4, 0.03, keepD) * SPM
			child.CFrame = CFrame.new(pos) * child.CFrame.Rotation
		elseif
			cname == "ShellSideE"
			or cname == "ShellSideW"
			or cname == "ShopLiningL"
			or cname == "ShopLiningR"
		then
			local rel = F.cf:PointToObjectSpace(child.Position) / SPM
			if rel.X < -h * 0.5 then
				local isShell = string.find(cname, "^Shell") ~= nil
				local dEnd = if isShell then b.D else b.D - 0.2
				local len = math.max(0.5, dEnd - CUT)
				local xPos = if isShell then -h + 0.1 else -h + 0.215
				local thick = if isShell then 0.2 else 0.03
				child.Size = V(thick, child.Size.Y / SPM, len) * SPM
				child.CFrame = F.cf * CFrame.new(V(xPos, rel.Y, -(CUT + dEnd) / 2) * SPM)
			end
		elseif cname == "WallShelf" or cname == "WallShelfGoods" then
			local rel = F.cf:PointToObjectSpace(child.Position) / SPM
			if rel.X < 0 then
				local d0 = CUT + 0.4
				local d1 = b.D - 1.2
				if d1 > d0 + 0.5 then
					local len = d1 - d0
					child.Size = V(child.Size.X / SPM, child.Size.Y / SPM, len) * SPM
					child.CFrame = F.cf * CFrame.new(V(rel.X, rel.Y, -(d0 + d1) / 2) * SPM)
				end
			end
		elseif cname == "DisplayTable" or cname == "DisplayGoods" then
			local rel = F.cf:PointToObjectSpace(child.Position) / SPM
			if rel.Z > -5.1 then
				child.CFrame = F.cf * CFrame.new(V(rel.X, rel.Y, -5.5) * SPM)
			end
		end
	end
	for _, dead in toRemove do
		dead:Destroy()
	end
	-- 모깎기 앞쪽 바닥·천장 빈틈 메우기(실내 보행 연속성)
	local floorLook: Dress.Look = { color = floorColor, material = floorMat }
	local ceilLook: Dress.Look = { color = ceilColor }
	Dress.mass(F, "ShopFloorFront", -h + CUT, h - 0.2, 0, 0.04, 0.04, CUT, floorLook)
	local chamferC = CUT - 0.04
	local floorWedge = Instance.new("WedgePart")
	floorWedge.Name = "ShopFloorChamfer"
	floorWedge.Anchored = true
	floorWedge.CanCollide = true
	floorWedge.CanTouch = false
	floorWedge.Size = V(0.04, chamferC, chamferC) * SPM
	floorWedge.CFrame = F.cf
		* CFrame.fromMatrix(
			V(-h + 0.04 + chamferC / 2, 0.02, -0.04 - chamferC / 2) * SPM,
			Vector3.yAxis,
			Vector3.zAxis,
			Vector3.xAxis
		)
	floorWedge.Color = floorColor
	floorWedge.Material = floorMat
	floorWedge.Parent = b.folder
	Dress.box(
		F,
		"ShopCeilFront",
		(-h + CUT + h - 0.2) / 2,
		3.185,
		-(0.04 + CUT) / 2,
		b.W - CUT - 0.2,
		0.03,
		CUT - 0.04,
		ceilLook
	)
	local ceilWedge = floorWedge:Clone()
	ceilWedge.Name = "ShopCeilChamfer"
	ceilWedge.CanCollide = false
	ceilWedge.Size = V(0.03, chamferC, chamferC) * SPM
	ceilWedge.CFrame = F.cf
		* CFrame.fromMatrix(
			V(-h + 0.04 + chamferC / 2, 3.185, -0.04 - chamferC / 2) * SPM,
			Vector3.yAxis,
			Vector3.zAxis,
			Vector3.xAxis
		)
	ceilWedge.Color = ceilColor
	ceilWedge.Material = Enum.Material.SmoothPlastic
	ceilWedge.Parent = b.folder

	-- 1층 짙은 갈흑색 벽돌 기단(F·C·L) — 출입문(C 가운데 2.1m)은 통행 가능하게 비운다
	Dress.box(
		F,
		"BrickBaseF",
		(-h + CUT + h) / 2,
		1.19,
		0.08,
		b.W - CUT,
		2.38,
		0.18,
		darkBrick,
		true
	)
	-- C 면(45° 코너): 가운데 유리 양개문(uC -1.05..+1.05) 개방, 양옆 유리 쇼윈도와 짙은 벽돌 기둥
	for _, s in { -1, 1 } do
		Dress.box(
			C,
			"BrickPierC",
			s * (C.width / 2 - 0.14),
			1.19,
			0.08,
			0.28,
			2.38,
			0.18,
			darkBrick,
			true
		)
		Dress.box(
			C,
			"ShopSidelightC",
			s * 1.48,
			1.18,
			0.07,
			0.82,
			2.22,
			0.03,
			{ color = rgb(44, 60, 64), reflect = 0.16 },
			true
		)
		Dress.box(
			C,
			"DoorJambC",
			s * 1.04,
			1.16,
			0.11,
			0.08,
			2.32,
			0.12,
			{ color = rgb(166, 170, 174), material = METAL }
		)
		Dress.box(
			C,
			"DoorHandleC",
			s * 0.11,
			1.15,
			0.14,
			0.04,
			0.62,
			0.05,
			{ color = rgb(228, 230, 232), material = METAL }
		)
		-- 쇼윈도 안쪽 깔끔한 안내 보드(전화번호·로고 없음)
		Dress.box(
			C,
			"PosterBoardC",
			s * 1.48,
			1.05,
			0.095,
			0.62,
			1.15,
			0.02,
			{ color = if s < 0 then rgb(216, 224, 234) else rgb(232, 226, 222) }
		)
	end
	Dress.box(
		C,
		"DoorHeadC",
		0,
		2.3,
		0.11,
		C.width - 0.4,
		0.1,
		0.12,
		{ color = rgb(166, 170, 174), material = METAL }
	)

	-- L 면(북쪽, 강남5길): 서쪽 상가 통유리 + 동쪽 짙은 벽돌과 위층 현관
	local nu = d - CUT -- 북쪽 면의 모깎기 끝(서쪽 끝)
	Dress.box(L, "BrickBaseL", (-d + nu) / 2, 1.19, 0.08, b.D - CUT, 2.38, 0.18, darkBrick, true)
	local lWin0, lWin1 = nu - 3.3, nu - 0.25
	Dress.box(
		L,
		"ShopGlassL",
		(lWin0 + lWin1) / 2,
		1.2,
		0.175,
		lWin1 - lWin0,
		2.12,
		0.03,
		{ color = rgb(40, 52, 58), reflect = 0.16 }
	)
	for i = 0, 3 do
		Dress.box(
			L,
			"ShopMullionL",
			lWin0 + (lWin1 - lWin0) * i / 3,
			1.2,
			0.195,
			0.06,
			2.16,
			0.06,
			{ color = rgb(52, 54, 58), material = METAL }
		)
	end
	for i = 0, 2 do
		Dress.box(
			L,
			"ShopPosterL",
			lWin0 + (lWin1 - lWin0) * (i + 0.5) / 3,
			1.15,
			0.2,
			0.68,
			1.25,
			0.015,
			{ color = if i == 1 then rgb(230, 232, 236) else rgb(70, 82, 108) }
		)
	end
	-- 북쪽 동편 위층 출입문
	Dress.box(
		L,
		"UpperEntryDoor",
		-d + 1.4,
		1.15,
		0.18,
		1.1,
		2.2,
		0.05,
		{ color = rgb(36, 48, 52), reflect = 0.12 }
	)
	Dress.box(
		L,
		"UpperEntryFrame",
		-d + 1.4,
		1.15,
		0.19,
		1.22,
		2.3,
		0.04,
		{ color = INK, material = METAL }
	)

	-- F 면(서쪽, 강남1길): 1층 짙은 벽돌 속 가로 2칸 창
	local fwU = 0.65
	Dress.window(F, fwU, 1.48, 2.35, 1.12, {
		frame = INK,
		glass = rgb(50, 56, 60),
		cols = 2,
		rows = 2,
		w = 0.15,
	})
	for _, s in { -0.58, 0.58 } do
		Dress.box(
			F,
			"ShopWindowPoster",
			fwU + s,
			1.64,
			0.245,
			0.98,
			0.56,
			0.015,
			{ color = rgb(234, 232, 228) }
		)
	end

	-- 1층을 감싸는 흰 알루미늄 복합판 파시아(SKT 로고는 제3자 상표라 비운 깨끗한 흰 판)
	local fSpan = b.W - CUT
	Dress.box(
		F,
		"WhiteFasciaF",
		(-h + CUT - 0.11 + h + 0.06) / 2,
		3.12,
		0.16,
		fSpan + 0.17,
		1.46,
		0.22,
		fasciaW
	)
	Dress.box(C, "WhiteFasciaC", 0, 3.12, 0.16, C.width + 0.22, 1.46, 0.22, fasciaW)
	Dress.box(
		L,
		"WhiteFasciaL",
		(-d + nu + 0.11) / 2,
		3.12,
		0.16,
		b.D - CUT + 0.11,
		1.46,
		0.22,
		fasciaW
	)
	-- 파시아 위 얇은 회색 물끊기 후레싱
	local capGrey: Dress.Look = { color = rgb(168, 170, 174), material = METAL }
	Dress.box(
		F,
		"FasciaCapF",
		(-h + CUT - 0.12 + h + 0.08) / 2,
		3.87,
		0.18,
		fSpan + 0.2,
		0.05,
		0.26,
		capGrey
	)
	Dress.box(C, "FasciaCapC", 0, 3.87, 0.18, C.width + 0.26, 0.05, 0.26, capGrey)
	Dress.box(
		L,
		"FasciaCapL",
		(-d + nu + 0.12) / 2,
		3.87,
		0.18,
		b.D - CUT + 0.12,
		0.05,
		0.26,
		capGrey
	)
	-- 코너 왼쪽 작은 붉은 빈 박스 표지(실물 위치 반영, 로고 없음)
	Dress.box(
		C,
		"SmallRedBox",
		-C.width / 2 + 0.14,
		3.05,
		0.3,
		0.42,
		0.34,
		0.08,
		{ color = rgb(174, 46, 52) }
	)

	-- 2~3층 회색 대형 판넬 줄눈(F·C·L)
	joints(F, -h + CUT, h, 4.1, TOP - 0.3, 0.9, 1.6, rgb(98, 96, 98))
	joints(C, -C.width / 2, C.width / 2, 4.1, TOP - 0.3, 0.9, 1.5, rgb(98, 96, 98))
	joints(L, -d, nu, 4.1, TOP - 0.3, 0.9, 1.6, rgb(98, 96, 98))

	-- 북서 모깎기 양 모서리의 짙은 가로 코너 장식석(6단) + 남서 모서리 밝은 코너 장식
	for i = 0, 5 do
		local qv = 5.45 + i * 0.68
		Dress.box(F, "QuoinDark", -h + CUT + 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(C, "QuoinDark", C.width / 2 - 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(C, "QuoinDark", -C.width / 2 + 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(L, "QuoinDark", nu - 0.24, qv, 0.025, 0.48, 0.16, 0.05, quoinDark)
		Dress.box(R, "QuoinLight", -d + 0.18, 4.4 + i * 0.95, 0.08, 0.34, 0.42, 0.05, quoinLight)
	end

	-- 2~3층 창문과 실물 간판(전화번호 제외)
	-- F 면(서쪽): 2층 2칸 창(초중고 수학전문) + 3층 작은 정사각 창
	Dress.window(F, fwU, 4.95, 2.35, 1.32, { frame = INK, glass = glassTint, cols = 2, rows = 2 })
	Dress.sign(F, fwU - 0.58, 5.05, 0.13, 1.05, 0.72, rgb(232, 232, 228), {
		{ text = "초·중·고", color = INK, sy = 0.66, thick = 0.02 },
	})
	Dress.sign(F, fwU + 0.58, 5.05, 0.13, 1.05, 0.72, rgb(232, 232, 228), {
		{ text = "수학전문", color = rgb(118, 44, 44), sy = 0.66, thick = 0.02 },
	})
	Dress.window(F, -0.35, 8.5, 0.76, 0.76, { frame = INK, glass = glassTint, cols = 1 })

	-- C 면(45° 북서 코너): 2층 4칸 창 + '권민성 수학' 간판 + 3층 창 3개
	Dress.window(C, 0, 4.95, 3.25, 1.32, { frame = INK, glass = glassTint, cols = 4, rows = 2 })
	Dress.sign(C, 0.35, 5.02, 0.13, 0.74, 0.68, rgb(236, 236, 232), {
		{ text = "초·중·고", color = INK, sy = 0.56, thick = 0.02 },
	})
	Dress.sign(C, 1.18, 5.02, 0.13, 0.74, 0.68, rgb(236, 236, 232), {
		{ text = "수학전문", color = rgb(118, 44, 44), sy = 0.56, thick = 0.02 },
	})
	Dress.box(
		C,
		"MathBar",
		0.72,
		5.98,
		0.08,
		1.85,
		0.34,
		0.08,
		{ color = rgb(34, 88, 56), material = METAL }
	)
	Dress.sign(C, -0.05, 6.08, 0.15, 3.1, 0.96, nil, {
		{ text = "대구과학고 · 경북대 졸업", color = INK, y = 0.18, sy = 0.22 },
		{
			text = '권민성 <font color="#F0E654">수학</font>',
			color = INK,
			y = 0.64,
			sy = 0.56,
			stroke = WHITE,
			thick = 0.02,
		},
	})
	Dress.window(C, 0.65, 8.15, 1.55, 1.45, { frame = INK, glass = glassTint, cols = 2 })
	Dress.window(C, -0.68, 8.15, 0.86, 1.45, { frame = INK, glass = glassTint, cols = 1 })
	Dress.window(C, -1.62, 8.05, 0.42, 1.02, { frame = INK, glass = glassTint, cols = 1 })

	-- L 면(북쪽, 강남5길): 2층 창 + 'Home sketch' 간판, 3층 창(NEAT ENGLISH) + 'BOB' 간판
	Dress.window(L, -0.1, 4.95, 3.7, 1.35, { frame = INK, glass = glassTint, cols = 4 })
	Dress.box(L, "SignCaseL", -0.1, 6.2, 0.14, 3.78, 0.98, 0.16, {
		color = rgb(206, 208, 212),
		material = METAL,
	})
	Dress.sign(L, -0.1, 6.2, 0.24, 3.68, 0.9, rgb(236, 238, 240), {
		{
			text = "Home sketch",
			color = rgb(52, 54, 62),
			y = 0.42,
			sy = 0.48,
			thick = 0.02,
		},
		{
			text = "홈 스케치 인테리어(2층)",
			color = rgb(90, 92, 98),
			y = 0.8,
			sy = 0.2,
		},
	})
	Dress.window(L, 0.15, 8.15, 2.35, 1.32, { frame = INK, glass = glassTint, cols = 2 })
	Dress.sign(L, 0.15, 8.15, 0.13, 1.1, 0.85, rgb(238, 238, 242), {
		{ text = "NEAT", color = rgb(44, 68, 128), y = 0.42, sy = 0.48, thick = 0.02 },
		{ text = "ENGLISH", color = rgb(176, 48, 56), y = 0.78, sy = 0.22 },
	})
	Dress.sign(L, 0.15, 9.48, 0.1, 2.1, 0.82, nil, {
		{
			text = '<font color="#4E8CC8">B</font><font color="#E69A42">O</font><font color="#C85A9A">B</font>',
			color = WHITE,
			sy = 0.9,
			stroke = WHITE,
			thick = 0.03,
		},
	})
	for _, lv in { 5.4, 8.5 } do
		Dress.window(L, -d + 1.5, lv, 1.2, 1.35, { frame = INK, glass = glassTint })
	end

	-- R 면(남쪽): 짙은 갈회색 벽 전체 + 층별 창 + 실외기 선반 + 녹색 주차 바닥
	Dress.box(R, "SouthSkin", 0, TOP / 2, 0.06, b.D, TOP, 0.12, darkSouth)
	for _, sv in { 2.2, 5.4, 8.6 } do
		for _, su in { -d + 2.5, 0.8, d - 2.3 } do
			Dress.window(R, su, sv, 1.3, 1.25, {
				frame = rgb(196, 198, 200),
				glass = glassTint,
				w = 0.1,
			})
		end
	end
	for _, lv in { 3.55, 6.8 } do
		Dress.box(R, "ACLedge", 1.8, lv, 0.4, 5.4, 0.16, 0.7, {
			color = rgb(130, 128, 126),
			family = "painted_concrete",
		})
		for _, au in { 0.4, 2.2 } do
			Dress.box(R, "ACUnit", au, lv + 0.36, 0.42, 0.82, 0.56, 0.34, {
				color = rgb(228, 228, 224),
			})
		end
	end
	Dress.box(R, "ParkingFloor", 0.4, 0.03, 1.2, b.D - 0.4, 0.04, 2.3, {
		color = rgb(104, 134, 114),
		family = "painted_concrete",
	})

	-- B 면(동쪽 뒤편)
	Dress.wall(B, "BackWall", -h, h, 0, 3.4, 0.12, darkSouth)
	Dress.box(B, "BackUpper", 0, (3.4 + TOP) / 2, 0.04, b.W, TOP - 3.4, 0.08, darkSouth)
	for _, bv in { 5.4, 8.6 } do
		for _, bu in { -2.4, 2.4 } do
			Dress.window(B, bu, bv, 1.4, 1.2, { frame = INK, glass = glassTint, w = 0.06 })
		end
	end

	-- 옥상: 짙은 먹색 금속 처마 띠와 파라펫
	Dress.cutMass(F, "Parapet", -h, h, TOP, TOP + 0.35, b.D, CUT, roofDark)
	Dress.box(
		F,
		"RoofEaveF",
		(-h + CUT + h) / 2,
		TOP + 0.25,
		0.16,
		fSpan + 0.35,
		0.56,
		0.42,
		roofDark
	)
	Dress.box(C, "RoofEaveC", 0, TOP + 0.25, 0.16, C.width + 0.55, 0.56, 0.42, roofDark)
	Dress.box(
		L,
		"RoofEaveL",
		(-d + nu) / 2,
		TOP + 0.25,
		0.16,
		b.D - CUT + 0.35,
		0.56,
		0.42,
		roofDark
	)
	Dress.box(R, "RoofEaveR", 0, TOP + 0.25, 0.16, b.D + 0.35, 0.56, 0.42, roofDark)

	-- 파란 건물번호판 67(남서 모서리 R 면 끝)
	Dress.plate(R, -d + 0.25, "67")
end

-- 2) 강남6길 9 키위학원: 연회색 화강석 3층, 좌측 곡면 녹색 유리 계단실, 중앙 흰 줄무늬 돌 현관 포털, 낮은 흰 울타리
Gangnam1And6["강남6길 9"] = function(model: Model)
	local b = Dress.open(model, { doorAt = 2.05 })
	if not b then
		return
	end
	-- 나무 데크 턱(PortalDeck)과 겹치지 않게 기본 콘크리트 계단판 제거
	local oldStep = model:FindFirstChild("EntranceStep")
	if oldStep then
		oldStep:Destroy()
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, TOP = b.W / 2, 10.6
	local door = b.doorU or 2.05

	local stone: Dress.Look = { color = rgb(174, 170, 168), family = "granite_panel" }
	local portalStone: Dress.Look = { color = rgb(222, 220, 214), family = "granite_panel" }
	local drumGlass: Dress.Look = { color = rgb(64, 114, 108), reflect = 0.28 }
	local ribGlass = rgb(78, 126, 118)
	local frameGrey = rgb(98, 106, 108)
	local greenBrand = rgb(92, 164, 58)
	local deckWood: Dress.Look = { color = rgb(64, 42, 34), material = WOOD }

	-- 2~3층 본체 + 1층 외벽
	Dress.mass(F, "Body", -h, h, 3.4, TOP, 0, b.D, stone)
	Dress.wall(F, "Stone1F", -h, h, 0, 3.4, 0.16, stone, {
		{ u0 = -6.15, u1 = -4.15, v0 = 0.02, v1 = 2.45 },
		{ u0 = -3.25, u1 = 0.25, v0 = 0.88, v1 = 2.40 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
		{ u0 = 3.85, u1 = 6.35, v0 = 0.88, v1 = 2.40 },
	})
	for _, f in { L, R, B } do
		Dress.wall(f, "Stone1F", -f.width / 2, f.width / 2, 0, 3.4, 0.12, stone)
		joints(f, -f.width / 2, f.width / 2, 3.6, TOP - 0.2, 0.9, 1.6, rgb(134, 130, 128))
	end
	joints(F, -3.6, h, 3.6, TOP - 0.2, 0.9, 1.5, rgb(134, 130, 128))

	-- 좌측 계단실 현관(1층) + 곡면 녹색 유리 계단실 드럼(2~3층)
	local drumU = -5.15
	Dress.box(F, "StairLobbyGlass", drumU, 1.24, 0.04, 1.96, 2.4, 0.04, {
		color = rgb(44, 62, 62),
		reflect = 0.14,
	})
	for _, su in { drumU - 0.96, drumU, drumU + 0.96 } do
		Dress.box(F, "StairDoorBar", su, 1.24, 0.09, 0.06, 2.4, 0.06, {
			color = rgb(146, 150, 154),
			material = METAL,
		})
	end
	Dress.sign(F, drumU + 0.48, 1.22, 0.12, 0.82, 1.65, rgb(192, 214, 198), {
		{ text = "키위", color = rgb(52, 118, 48), y = 0.16, sy = 0.16, thick = 0.02 },
		{ text = "서울대\n박쌤수학", color = INK, y = 0.48, sy = 0.32, thick = 0.02 },
		{ text = "초단기 1등급 달성", color = rgb(70, 96, 54), y = 0.8, sy = 0.12 },
	})
	-- 5분할 반원 곡면 유리 드럼(정확한 원호 기하로 틈 없이 맞물린다)
	local segs = 5
	local arcR = 1.18
	local da = math.pi / segs
	local apothem = arcR * math.cos(da / 2)
	local chord = 2 * arcR * math.sin(da / 2) + 0.03
	for k = 0, segs - 1 do
		local am = -math.pi / 2 + da * (k + 0.5)
		local px = drumU + math.sin(am) * apothem
		local pz = math.cos(am) * apothem
		local segFace: Dress.Face = {
			cf = F.cf * CFrame.new(V(px, 0, pz) * SPM) * CFrame.Angles(0, am, 0),
			width = chord,
			parent = F.parent,
		}
		for _, gv in { 5.4, 8.65 } do
			Dress.box(segFace, "DrumGlass", 0, gv, 0, chord, 2.35, 0.05, drumGlass)
		end
		for _, sv in { 3.75, 7.0 } do
			Dress.box(segFace, "DrumBand", 0, sv, 0.02, chord + 0.03, 0.86, 0.1, stone)
		end
		Dress.box(segFace, "DrumBandTop", 0, 10.48, 0.02, chord + 0.03, 1.34, 0.1, stone)
		Dress.box(segFace, "DrumMullion", -chord / 2, 7.22, 0.04, 0.06, 7.55, 0.08, {
			color = rgb(138, 144, 146),
			material = METAL,
		})
		if k == segs - 1 then
			Dress.box(segFace, "DrumMullion", chord / 2, 7.22, 0.04, 0.06, 7.55, 0.08, {
				color = rgb(138, 144, 146),
				material = METAL,
			})
		end
		-- 중앙 칸 3층 살짝 열린 프로젝트 창
		if k == 2 then
			local sash =
				Dress.box(segFace, "DrumHopper", 0, 8.05, 0.14, chord - 0.1, 0.56, 0.04, drumGlass)
			sash.CFrame *= CFrame.Angles(0.32, 0, 0)
		end
	end
	-- 곡면 드럼 아래·위 마감 원판(밑면 천장 + 파라펫 상단 뚜껑)
	for _, dv in { 3.34, TOP + 0.52 } do
		local cap = Dress.box(F, "DrumCap", drumU, dv, 0.04, 0.14, arcR * 2, arcR * 2, stone)
		cap.Shape = Enum.PartType.Cylinder
		cap.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	end

	-- 1층 좌·우 학원 창문(노란·보라 안내 배너, 전화번호 제외) + 낮은 흰 철제 울타리
	-- 오른쪽 1층 창(u > 5.25 는 실내 12m 밖이므로 안쪽 어두운 배경판 추가)
	Dress.box(F, "RightWinBack", 5.8, 1.65, -0.05, 1.25, 1.56, 0.04, { color = rgb(54, 58, 62) })
	local winSpecs = {
		{
			u = -1.5,
			w = 3.5,
			title = "키위 영·수 전문학원",
			sub = "초등 · 중등 · 고등 차량운행",
		},
		{
			u = 5.1,
			w = 2.5,
			title = "키위 초등 공부방",
			sub = "영어·수학 맞춤 지도",
		},
	}
	for _, ws in winSpecs do
		Dress.window(F, ws.u, 1.64, ws.w, 1.52, {
			frame = frameGrey,
			glass = rgb(56, 74, 76),
			cols = if ws.w > 3 then 3 else 2,
			w = 0.08,
		})
		-- 유리 바깥쪽에 얇은 시트 안내(SurfaceGui 가 유리 뒤에 숨지 않도록 w=0.20)
		Dress.sign(F, ws.u, 1.88, 0.19, ws.w - 0.35, 0.42, rgb(228, 210, 82), {
			{ text = ws.title, color = rgb(62, 122, 46), sy = 0.72, thick = 0.02 },
		})
		Dress.sign(F, ws.u, 1.44, 0.19, ws.w - 0.35, 0.44, rgb(104, 96, 152), {
			{ text = ws.sub, color = WHITE, sy = 0.54 },
		})
	end
	local railLook: Dress.Look = { color = rgb(230, 232, 230), material = METAL }
	weldedRail(F, "WindowRailL", -1.5, 0.04, 0.28, 3.6, 0.82, 22, railLook, true)
	weldedRail(F, "WindowRailR", 5.1, 0.04, 0.28, 2.6, 0.82, 16, railLook, true)

	-- 중앙 흰 줄무늬 돌 현관 포털(출입문 u = door ±0.95 완전 개방)
	for _, s in { -1, 1 } do
		Dress.box(F, "PortalPier", door + s * 1.24, 1.44, 0.22, 0.54, 2.88, 0.42, portalStone, true)
		for gIdx = 0, 7 do
			Dress.box(
				F,
				"PortalGroove",
				door + s * 1.24,
				0.26 + gIdx * 0.34,
				0.435,
				0.56,
				0.025,
				0.02,
				{ color = rgb(164, 162, 156) }
			)
		end
	end
	Dress.box(F, "PortalHead", door, 2.68, 0.22, 3.04, 0.42, 0.44, portalStone, true)
	Dress.box(F, "PortalCap", door, 2.91, 0.24, 3.16, 0.08, 0.52, {
		color = rgb(146, 144, 140),
		family = "granite_panel",
	})
	-- 현관 앞 낮은 짙은 나무 데크 턱(높이 0.12m, 보행 턱 0.45m 이하)
	Dress.box(F, "PortalDeck", door, 0.06, 0.46, 3.1, 0.12, 0.86, deckWood, true)
	-- 양옆 둥근 흰 돌출 간판
	roundBlade(F, door - 1.15, 2.1, 0.5, WHITE, {
		{ text = "키위", color = greenBrand, y = 0.34, sy = 0.42, thick = 0.02 },
		{ text = "초등공부방", color = INK, y = 0.74, sy = 0.26 },
	})
	roundBlade(F, door + 1.15, 2.1, 0.5, WHITE, {
		{ text = "키위", color = greenBrand, y = 0.34, sy = 0.42, thick = 0.02 },
		{ text = "영수전문", color = INK, y = 0.74, sy = 0.26 },
	})
	-- 왼쪽 고정 유리 구역 소형 학원 안내(출입문 중앙 바깥쪽, 충돌 없음)
	Dress.sign(F, door - 0.52, 1.38, 0.2, 0.68, 0.86, nil, {
		{ text = "WeNeed", color = rgb(214, 72, 58), y = 0.22, sy = 0.24, thick = 0.02 },
		{
			text = "수포자없는 수학학원\n강남캠퍼스",
			color = WHITE,
			y = 0.66,
			sy = 0.42,
		},
	})

	-- 1층 메인 흰 가로 간판('키위학원', 전화번호 제외)
	Dress.box(F, "SignCase", 1.7, 3.28, 0.2, 6.9, 0.98, 0.22, {
		color = rgb(206, 208, 210),
		material = METAL,
	})
	Dress.sign(F, 1.7, 3.28, 0.33, 6.8, 0.9, rgb(238, 238, 236), {
		{
			text = '<font color="#5CA43A">키 위</font>  학 원',
			color = INK,
			y = 0.42,
			sy = 0.56,
			thick = 0.025,
		},
		{
			text = "뉴질랜드 유학 · 어학연수 상담",
			color = rgb(72, 74, 78),
			y = 0.84,
			sy = 0.18,
		},
	})

	-- 2~3층 녹색 띠창(연속 7칸) + 2~3층 사이 흰 배관
	for _, rv in { 5.4, 8.65 } do
		Dress.window(F, 1.5, rv, 9.4, 1.65, {
			frame = frameGrey,
			glass = ribGlass,
			cols = 7,
			rows = 2,
		})
	end
	local pipe = Dress.box(F, "DiagonalPipe", 2.4, 7.1, 0.08, 0.06, 2.2, 0.06, {
		color = rgb(224, 224, 220),
		material = METAL,
	})
	pipe.CFrame *= CFrame.Angles(0, 0, -0.45)

	-- 동쪽(+u) 모서리 세로 돌출 간판
	Dress.blade(F, h - 0.12, 6.9, 0.85, 4.4, rgb(238, 240, 236), {
		{ text = "키위", color = greenBrand, y = 0.12, sy = 0.14, sx = 0.78, thick = 0.02 },
		{
			text = "초\n중\n고\n영\n어\n수\n학\n전\n문",
			color = INK,
			y = 0.58,
			sy = 0.76,
			sx = 0.65,
			thick = 0.015,
		},
	})

	-- 동쪽 면(R): 실물 3층 창 배치(작은 가로창 2개 + 넓은 흰 틀 창) 및 2층 창
	for _, ru in { -3.5, -0.4 } do
		Dress.window(R, ru, 8.65, 1.15, 0.75, { frame = frameGrey, glass = ribGlass, cols = 2 })
		Dress.window(R, ru, 5.4, 1.3, 1.1, { frame = frameGrey, glass = ribGlass })
	end
	Dress.window(R, 3.0, 8.65, 2.1, 1.05, { frame = WHITE, glass = ribGlass, cols = 3 })
	Dress.window(R, 3.0, 5.4, 1.6, 1.1, { frame = frameGrey, glass = ribGlass })

	-- 서쪽(L)·북쪽(B) 측면 창
	for _, sv in { 5.4, 8.65 } do
		for _, su in { -3.6, 0.4, 3.8 } do
			Dress.window(L, su, sv, 1.3, 1.2, { frame = frameGrey, glass = ribGlass })
			Dress.window(B, su, sv, 1.5, 1.2, { frame = frameGrey, glass = ribGlass })
		end
	end

	-- 앞마당 주차 바닥(자갈 띠 + 베이지 콘크리트 + 흰 주차선)
	Dress.box(F, "CobbleStrip", 0, 0.025, 0.45, b.W, 0.04, 0.9, {
		color = rgb(134, 130, 122),
		material = Enum.Material.Cobblestone,
	})
	Dress.box(F, "ParkingApron", 0, 0.02, 1.75, b.W, 0.04, 1.75, {
		color = rgb(156, 140, 114),
		family = "painted_concrete",
	})
	for _, lu in { -1.7, 3.0 } do
		Dress.box(F, "StallLine", lu, 0.044, 1.75, 0.1, 0.01, 1.7, { color = rgb(232, 232, 226) })
	end

	Dress.parapet(b, TOP, 0.55, stone, rgb(88, 90, 94))
	Dress.plate(F, -3.55, "9")
end

-- 3) 강남6길 14 다옴 · A Class 영어학원: 1층 흑색 연마 화강석, 2~3층 짙은 회갈 파벽돌, 서쪽 흑석 계단실 탑
Gangnam1And6["강남6길 14"] = function(model: Model)
	local b = Dress.open(model, {})
	if not b then
		return
	end
	local F, L, R, B = b.front, b.left, b.right, b.back
	local h, d = b.W / 2, b.D / 2
	local TOP = 10.4
	local door = b.doorU or 5.21 -- 서쪽 '다옴' 현관(Shophouse 기본 통로와 일치, 완전 개방)
	local split = 3.2 -- 동쪽 벽돌 구간(-h..split)과 서쪽 흑석 계단실 탑(split..h) 경계

	local brickDark: Dress.Look = { color = rgb(82, 80, 82), material = BRICK }
	local brickTone: Dress.Look = { color = rgb(62, 60, 64), material = BRICK }
	local graniteBlk: Dress.Look = { color = rgb(38, 40, 44), family = "tile_dark", reflect = 0.08 }
	local towerStone: Dress.Look =
		{ color = rgb(48, 50, 56), family = "slate_stone", reflect = 0.06 }
	local capMetal: Dress.Look = { color = rgb(34, 36, 40), material = METAL }
	local pipeSteel: Dress.Look = { color = rgb(196, 200, 204), material = METAL }
	local darkGlass = rgb(44, 48, 52)
	local aGreen = rgb(42, 134, 64)

	-- 2~3층 본체(동·중앙 짙은 회갈 파벽돌 + 서쪽 흑석 계단실 탑)
	Dress.mass(F, "BodyBrick", -h, split, 3.6, TOP, 0, b.D, brickDark)
	Dress.mass(F, "BodyTower", split, h, 3.6, TOP, 0, b.D, towerStone)
	-- 1층 흑색 화강석 외벽(F·L)과 서·남면 외벽
	Dress.wall(F, "BlackGranite", -h, h, 0, 3.6, 0.16, graniteBlk, {
		{ u0 = -7.0, u1 = 2.8, v0 = 0.05, v1 = 2.7 },
		{ u0 = door - 0.95, u1 = door + 0.95, v0 = 0.02, v1 = 2.45 },
	})
	Dress.wall(L, "BlackGranite", -d, d, 0, 3.6, 0.16, graniteBlk, {
		{ u0 = -4.3, u1 = -3.1, v0 = 0.02, v1 = 2.25 },
		{ u0 = 0.8, u1 = 4.3, v0 = 0.08, v1 = 2.65 },
	})
	Dress.wall(R, "TowerStone1F", -d, d, 0, 3.6, 0.12, towerStone)
	Dress.wall(B, "BackWall1F", -h, h, 0, 3.6, 0.12, graniteBlk)

	-- 1층·2층 경계 검은 금속 물끊기 몰딩(F·L)
	Dress.box(
		F,
		"GraniteCapF",
		(-h + split) / 2,
		3.64,
		0.12,
		split + h + 0.08,
		0.12,
		0.28,
		capMetal
	)
	Dress.box(L, "GraniteCapL", 0, 3.64, 0.12, b.D + 0.1, 0.12, 0.28, capMetal)

	-- 서쪽 흑석 계단실 탑 줄눈 + '다옴' 현판 + 인터폰 + CCTV + 세로 통창 + 14 번호판
	joints(F, split, h, 3.8, TOP - 0.2, 0.9, 1.3, rgb(32, 34, 38))
	Dress.box(F, "DaomPlaque", door, 2.84, 0.2, 1.24, 0.5, 0.08, {
		color = rgb(24, 26, 30),
		reflect = 0.06,
	})
	Dress.sign(F, door, 2.84, 0.26, 1.12, 0.4, nil, {
		{ text = "다 옴", color = WHITE, sy = 0.78, thick = 0.025 },
	})
	Dress.box(F, "Intercom", door - 1.12, 1.35, 0.18, 0.16, 0.24, 0.05, {
		color = rgb(36, 38, 42),
		material = METAL,
	})
	Dress.box(F, "CCTV", h - 0.55, 3.05, 0.22, 0.16, 0.14, 0.18, { color = WHITE })
	-- 계단실 수직 통창(돌출 석재 창대 위)
	Dress.box(F, "StairSill", door, 3.78, 0.14, 2.35, 0.14, 0.28, towerStone)
	Dress.window(F, door, 6.95, 2.1, 6.1, {
		frame = INK,
		glass = rgb(52, 66, 74),
		cols = 2,
		rows = 5,
	})
	-- 서쪽 틈새(강남6길 10 사이) 회색 철제 살대문
	weldedRail(F, "AlleyGate", h + 0.38, 0.04, 0.12, 0.74, 1.38, 6, {
		color = rgb(138, 142, 148),
		material = METAL,
	}, true)

	-- 정면(북쪽, F) 동·중앙 1층 A Class 유리 쇼윈도(u = -7.0..-4.5 실내 밖은 어두운 배경판)
	Dress.box(F, "EastBayBack", -5.75, 1.38, -0.05, 2.6, 2.65, 0.04, { color = rgb(36, 40, 44) })
	local sf0, sf1 = -7.0, 2.8
	Dress.pane(F, (sf0 + sf1) / 2, 1.38, sf1 - sf0, 2.64, rgb(42, 54, 58), 0.38)
	for i = 0, 6 do
		Dress.box(F, "ShopMullion", sf0 + (sf1 - sf0) * i / 6, 1.38, 0.1, 0.06, 2.68, 0.08, {
			color = INK,
			material = METAL,
		})
	end
	Dress.box(F, "ShopHeadBar", (sf0 + sf1) / 2, 2.68, 0.1, sf1 - sf0, 0.07, 0.08, {
		color = INK,
		material = METAL,
	})
	-- 유리 앞쪽 흰 세로 배너('A Class', 전화번호 제외)
	Dress.sign(F, 1.85, 1.36, 0.15, 0.72, 1.88, rgb(238, 240, 242), {
		{ text = "A", color = INK, y = 0.26, sy = 0.28, thick = 0.03 },
		{ text = "Class", color = INK, y = 0.44, sy = 0.14, thick = 0.02 },
		{ text = "English\nAcademy", color = rgb(72, 76, 82), y = 0.68, sy = 0.22 },
	})

	-- 정면 2~3층 파벽돌 색 변화 띠 + 검은 틀 창(2층 안전난간 살 포함) + 계량기·배관
	for _, bv in { 4.35, 6.85, 7.65, 9.8 } do
		Dress.box(F, "BrickBand", (-h + split) / 2, bv, 0.008, split + h, 0.22, 0.014, brickTone)
		Dress.box(L, "BrickBand", 0, bv, 0.008, b.D, 0.22, 0.014, brickTone)
	end
	for _, wu in { -5.2, -1.6, 1.45 } do
		local ww = if wu > 0 then 1.55 else 2.25
		Dress.window(F, wu, 5.55, ww, 1.45, { frame = INK, glass = darkGlass, cols = 2 })
		Dress.box(F, "SafetyRail", wu, 5.1, 0.14, ww, 0.04, 0.05, { color = INK, material = METAL })
		Dress.window(F, wu, 8.7, ww, 1.45, { frame = INK, glass = darkGlass, cols = 2 })
	end
	Dress.box(F, "MeterBox", -h + 1.05, 5.35, 0.08, 0.24, 0.34, 0.12, {
		color = rgb(214, 216, 218),
		material = METAL,
	})
	Dress.box(F, "Conduit", -h + 1.05, 4.6, 0.05, 0.05, 5.4, 0.05, {
		color = rgb(134, 138, 142),
		material = METAL,
	})

	-- 동북 모서리 'A Class' 사각 돌출 간판
	Dress.blade(F, -h + 0.12, 4.45, 0.82, 1.08, rgb(228, 228, 226), {
		{ text = "A", color = INK, y = 0.36, sy = 0.44, thick = 0.03 },
		{ text = "Class", color = INK, y = 0.68, sy = 0.2, thick = 0.02 },
		{ text = "English Academy", color = rgb(62, 64, 68), y = 0.86, sy = 0.11 },
	})

	-- 동쪽 면(L, 골목 쪽): A Class 초록 입체 간판 + 통유리 + 벽등 + 이중 금속 배관 + 남쪽 움푹한 출입구
	Dress.box(L, "EastShopGlass", 2.55, 1.36, 0.05, 3.5, 2.56, 0.04, {
		color = rgb(36, 46, 50),
		reflect = 0.18,
	})
	for i = 0, 3 do
		Dress.box(L, "EastMullion", 0.8 + 3.5 * i / 3, 1.36, 0.11, 0.06, 2.6, 0.08, {
			color = INK,
			material = METAL,
		})
	end
	-- 초록 'A Class' 입체 간판 + '에이클래스 영어학원'
	Dress.sign(L, 2.75, 3.42, 0.24, 3.4, 0.92, nil, {
		{
			text = "에이클래스 영어학원",
			color = WHITE,
			x = 0.24,
			y = 0.62,
			sx = 0.44,
			sy = 0.24,
		},
		{
			text = "A",
			color = aGreen,
			x = 0.56,
			y = 0.44,
			sx = 0.22,
			sy = 0.84,
			stroke = rgb(24, 58, 32),
			thick = 0.03,
		},
		{
			text = "Class",
			color = aGreen,
			x = 0.82,
			y = 0.62,
			sx = 0.34,
			sy = 0.4,
			stroke = rgb(24, 58, 32),
			thick = 0.02,
		},
	})
	Dress.sign(L, 0.05, 1.35, 0.18, 1.1, 0.36, nil, {
		{ text = "A Class", color = rgb(18, 20, 24), sy = 0.78, thick = 0.02 },
	})
	-- 벽등 + 모서리 투광등 팔
	Dress.box(L, "Lantern", 4.42, 2.55, 0.22, 0.16, 0.26, 0.18, { color = INK, material = METAL })
	Dress.box(L, "SpotArm", 4.5, 6.2, 0.38, 0.05, 0.05, 0.68, {
		color = rgb(146, 150, 154),
		material = METAL,
	})
	-- 남쪽 움푹한 출입구
	Dress.box(L, "SideAlcove", -3.7, 1.12, 0.02, 1.2, 2.24, 0.04, { color = rgb(24, 26, 30) })
	-- 1층 위 이중 은색 가스·설비 배관(실물 동쪽 벽 특징)
	for _, pv in { 3.72, 3.88 } do
		Dress.box(L, "GasPipeH", 0.3, pv, 0.22, b.D - 0.8, 0.045, 0.045, pipeSteel)
	end
	Dress.box(L, "GasPipeDrop", -3.02, 2.9, 0.22, 0.05, 1.75, 0.05, pipeSteel)
	-- 동쪽 벽 2~3층 창과 둥근 환기구
	for _, ev in { 5.65, 8.75 } do
		Dress.window(L, 2.15, ev, 1.22, 1.12, { frame = INK, glass = darkGlass, cols = 2 })
	end
	for _, vu in { 1.75, 2.55 } do
		local vent = Dress.box(L, "WallVent", vu, 6.72, 0.05, 0.08, 0.16, 0.16, pipeSteel)
		vent.Shape = Enum.PartType.Cylinder
		vent.CFrame *= CFrame.Angles(0, math.pi / 2, 0)
	end

	-- 서쪽(R)·남쪽(B) 면 창
	for _, sv in { 5.55, 8.7 } do
		for _, ru in { -2.4, 2.0 } do
			Dress.window(R, ru, sv, 1.2, 1.1, { frame = INK, glass = darkGlass })
		end
		for _, bu in { -4.4, -0.4, 3.6 } do
			Dress.window(B, bu, sv, 1.6, 1.25, { frame = INK, glass = darkGlass })
			if sv < 6 then
				Dress.box(B, "BackRail", bu, sv - 0.4, 0.12, 1.6, 0.04, 0.05, {
					color = INK,
					material = METAL,
				})
			end
		end
	end

	Dress.parapet(b, TOP, 0.5, brickDark, rgb(58, 60, 64))
	Dress.plate(F, door + 1.35, "14")
end

return Gangnam1And6
