--!strict
-- 강남9길 4동 (23·25·27·36-19번지, BACKLOG B7 Batch 9).
-- 근거: 네이버 거리뷰 2026-04
--   (8SLLzf-MQa·fBzW4nZ_PJ·OiLsUHfJzN·Hd70A3Mk3n·hsRT1-igGj·aVln9dfie4·2vkp8v3pen·AQ9gGKavME·Krglgu9TXe).
-- 전화번호·얼굴·차량번호·상표 로고·구형 관목은 쓰지 않는다(HANDOVER §3).
-- PBR MaterialVariant 와 Dress.weld 로 파트 수를 절약한다.

local Config = require(script.Parent.Parent.Parent.Config)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local WHITE = rgb(246, 246, 244)
local INK = rgb(28, 30, 34)
local METAL = Enum.Material.Metal
local GLASS_DARK = rgb(44, 58, 68)
local GLASS_BLUE = rgb(62, 102, 134)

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

local function plate(f: Dress.Face, u: number, v: number, text: string, w: number?)
	Dress.sign(f, u, v, w or 0.08, 0.42, 0.24, rgb(28, 68, 128), {
		{ text = text, color = WHITE, sy = 0.72 },
	}, { lit = false })
end

local function homeWindow(
	f: Dress.Face,
	u: number,
	v: number,
	width: number,
	height: number,
	frame: Color3,
	tint: Color3?
)
	Dress.window(f, u, v, width, height, {
		cols = if width >= 2.2 then 2 else 1,
		frame = frame,
		glass = tint or GLASS_DARK,
	})
end

-- 용접 철제 프레임(1파트 결합, 발코니 빨래 오탐 방지를 위해 이름에 Balcony/Railing 미포함)
local function weldedFrame(
	f: Dress.Face,
	name: string,
	u: number,
	v: number,
	w: number,
	width: number,
	height: number,
	cols: number,
	look: Dress.Look
)
	local pieces: { BasePart } = {}
	table.insert(
		pieces,
		Dress.box(f, "FramePiece", u, v + height - 0.03, w, width, 0.06, 0.06, look)
	)
	table.insert(pieces, Dress.box(f, "FramePiece", u, v + 0.14, w, width, 0.05, 0.05, look))
	local n = math.max(2, cols)
	for i = 0, n do
		local px = u - width / 2 + width * i / n
		table.insert(
			pieces,
			Dress.box(f, "FramePiece", px, v + height / 2, w, 0.05, height, 0.05, look)
		)
	end
	local mesh = Dress.weld(pieces, name, look)
	mesh.CanCollide = false
	mesh.Parent = f.parent
end

-- 1) 강남9길 23 (vw-036-022065, 6.8×10.4 2F, F=W R=S L=N B=E)
--    거리뷰 8SLLzf:270·fBzW4n:277·hsRT1-ig:101:
--    2층 연회베이지 미장 주택 + 옥상 연두색 다락 볼륨 + 동측(B) 파란 지붕 주차 처마.
Gangnam9["강남9길 23"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.2
	local stucco: Dress.Look = { color = rgb(206, 204, 198), family = "dryvit" }
	local plinth: Dress.Look = { color = rgb(138, 134, 128), family = "granite_panel" }
	local sageAttic: Dress.Look = { color = rgb(154, 166, 152), family = "painted_concrete" }
	local darkTrim: Dress.Look = { color = rgb(62, 66, 72), material = METAL }
	local blueRoof: Dress.Look = { color = rgb(44, 96, 134), family = "metal_panel" }
	local darkFrame = rgb(54, 58, 64)

	Dress.mass(F, "HouseCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.box(F, "PlinthF", 0, 0.25, 0.04, b.W + 0.06, 0.5, 0.08, plinth)
	Dress.box(B, "PlinthB", 0, 0.25, 0.04, b.W + 0.06, 0.5, 0.08, plinth)
	Dress.box(F, "RoofCoping", 0, wallH + 0.14, -b.D / 2, b.W + 0.16, 0.28, b.D + 0.16, darkTrim)
	-- 옥상 중앙 연두색 작은 다락 볼륨(8SLLzf:270 실측)
	Dress.mass(
		F,
		"AtticVolume",
		-h * 0.68,
		h * 0.68,
		wallH,
		wallH + 1.35,
		2.2,
		b.D - 1.2,
		sageAttic
	)
	Dress.box(
		F,
		"AtticCap",
		0,
		wallH + 1.43,
		-(b.D * 0.5 + 0.5),
		b.W * 0.72,
		0.16,
		b.D - 3.0,
		darkTrim
	)

	-- 정면(F=W, 강남9길 방향)
	Dress.box(F, "EntryDoor", -h + 1.25, 1.15, 0.06, 1.1, 2.2, 0.1, {
		color = rgb(68, 62, 58),
		material = METAL,
	})
	Dress.box(F, "EntryCanopy", -h + 1.25, 2.42, 0.26, 1.6, 0.12, 0.52, darkTrim)
	homeWindow(F, 1.1, 1.65, 2.2, 1.35, darkFrame, GLASS_BLUE)
	homeWindow(F, -1.2, 4.55, 1.9, 1.35, darkFrame, GLASS_BLUE)
	homeWindow(F, 1.4, 4.55, 1.9, 1.35, darkFrame, GLASS_BLUE)
	plate(F, -h + 0.55, 2.05, "23")

	-- 후면(B=E, 강남11길 주차장 방향: 8SLLzf:270 실측 작은 상부 창 + 바깥쪽으로 경사진 파란 처마)
	homeWindow(B, -1.4, 1.6, 1.1, 0.9, WHITE, GLASS_DARK)
	homeWindow(B, 1.3, 1.6, 1.1, 0.9, WHITE, GLASS_DARK)
	homeWindow(B, 0, 4.75, 1.2, 1.1, WHITE, GLASS_DARK)
	local canopy = Dress.box(B, "CarportEave", 0, 2.75, 0.32, b.W - 0.1, 0.12, 0.64, blueRoof)
	canopy.CFrame *= CFrame.Angles(math.rad(7), 0, 0)

	-- 측면(R=S, L=N)
	for _, side in { R, L } do
		homeWindow(side, -1.8, 4.55, 1.5, 1.2, darkFrame, GLASS_DARK)
		homeWindow(side, 2.0, 4.55, 1.5, 1.2, darkFrame, GLASS_DARK)
		homeWindow(side, 0, 1.65, 1.6, 1.1, darkFrame, GLASS_DARK)
	end
end

-- 2) 강남9길 25 (vw-037-022064, 6.8×10.4 2F, F=W R=S L=N B=E)
--    거리뷰 fBzW4n:277·OiLsUH:251·hsRT1-ig:101:
--    2층 따뜻한 샌드베이지 가로 사이딩 박공주택 + 암갈색 벽돌 기단 + 흑색 창틀.
Gangnam9["강남9길 25"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 6.2
	local siding: Dress.Look = { color = rgb(186, 170, 148), family = "wood_slat" }
	local brickBase: Dress.Look = { color = rgb(104, 72, 60), family = "brick_red" }
	local roofLook: Dress.Look = { color = rgb(62, 64, 68), family = "roof_tile" }
	local darkTrim: Dress.Look = { color = rgb(44, 46, 50), material = METAL }

	Dress.mass(F, "HouseCore", -h, h, 0, wallH, 0, b.D, siding)
	-- 하부 암갈색 벽돌 기단(OiLsUH:251 실측)
	Dress.box(F, "BrickBaseF", 0, 0.34, 0.05, b.W + 0.06, 0.68, 0.1, brickBase)
	Dress.box(B, "BrickBaseB", 0, 0.34, 0.05, b.W + 0.06, 0.68, 0.1, brickBase)
	Dress.box(R, "BrickBaseR", 0, 0.34, 0.05, b.D + 0.06, 0.68, 0.1, brickBase)
	Dress.box(L, "BrickBaseL", 0, 0.34, 0.05, b.D + 0.06, 0.68, 0.1, brickBase)

	-- 박공 지붕(전면 F · 후면 B 삼각 박공 + 좌우 경사 지붕)
	Dress.gable(F, "GableF", wallH, b.W, 1.85, 0.24, siding)
	Dress.gable(B, "GableB", wallH, b.W, 1.85, 0.24, siding)
	Dress.pitched(F, b.W, b.D, wallH, 1.85, 0.22, roofLook)

	-- 정면(F=W, 강남9길 방향)
	Dress.box(F, "EntryDoor", -h + 1.2, 1.15, 0.06, 1.05, 2.2, 0.1, darkTrim)
	Dress.box(F, "EntryHood", -h + 1.2, 2.4, 0.24, 1.5, 0.1, 0.48, darkTrim)
	homeWindow(F, 1.05, 1.75, 2.2, 1.35, INK, GLASS_DARK)
	homeWindow(F, -1.1, 4.6, 1.6, 1.25, INK, GLASS_DARK)
	homeWindow(F, 1.35, 4.6, 1.6, 1.25, INK, GLASS_DARK)
	plate(F, -h + 0.55, 2.0, "25")

	-- 후면(B=E, 강남11길 방향: OiLsUH:251 실측 중앙 흑색 2창 + 상부 작은 2창 + 흑색 선홈통)
	homeWindow(B, 0, 3.05, 1.85, 1.25, INK, GLASS_DARK)
	homeWindow(B, 0.75, 5.2, 0.95, 0.95, INK, GLASS_DARK)
	homeWindow(B, 2.2, 5.2, 0.95, 0.95, INK, GLASS_DARK)
	Dress.box(B, "Downspout", 1.75, wallH * 0.5, 0.06, 0.1, wallH, 0.1, darkTrim)

	-- 측면(R=S, L=N)
	for _, side in { R, L } do
		homeWindow(side, -2.0, 1.85, 1.5, 1.2, INK, GLASS_DARK)
		homeWindow(side, 2.0, 4.6, 1.5, 1.2, INK, GLASS_DARK)
	end
end

-- 3) 강남9길 27 (vw-038-000001, 11.7×15.8 1F, F=W R=S L=N B=E)
--    거리뷰 2vkp8v:97·Hd70A3:260:
--    서측(강남9길 전면) 따뜻한 적갈색 혼합 벽돌 박공 주택 + 동측(B) 3연동 반투명 아치 원예 비닐하우스.
Gangnam9["강남9길 27"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local houseD = 9.4
	local wallH = 4.6
	local brickLook: Dress.Look = { color = rgb(172, 124, 92), family = "brick_beige" }
	local plinthLook: Dress.Look = { color = rgb(128, 124, 118), family = "granite_panel" }
	local roofLook: Dress.Look = { color = rgb(86, 62, 52), family = "roof_tile" }
	local darkTrim: Dress.Look = { color = rgb(58, 56, 54), material = METAL }
	local polyLook: Dress.Look =
		{ color = rgb(212, 220, 224), material = Enum.Material.SmoothPlastic }

	-- 전면 서측 벽돌 본채(0 .. houseD)
	Dress.mass(F, "BrickHouse", -h, h, 0, wallH, 0, houseD, brickLook)
	Dress.box(F, "PlinthF", 0, 0.28, 0.04, b.W + 0.06, 0.56, 0.08, plinthLook)
	Dress.gable(F, "GableF", wallH, b.W, 2.2, 0.24, brickLook)
	Dress.pitched(F, b.W, houseD, wallH, 2.2, 0.24, roofLook)
	-- 본채 후벽 삼각 박공 닫기
	local backGableFace: Dress.Face = {
		cf = F.cf * CFrame.new(V(0, 0, -houseD) * SPM) * CFrame.Angles(0, math.pi, 0),
		width = b.W,
		parent = F.parent,
	}
	Dress.gable(backGableFace, "GableB", wallH, b.W, 2.2, 0.24, brickLook)

	-- 정면(F=W, 강남9길 방향)
	Dress.box(F, "EntryDoor", -2.2, 1.15, 0.06, 1.2, 2.2, 0.1, darkTrim)
	Dress.box(F, "EntryPorchHood", -2.2, 2.45, 0.3, 2.2, 0.14, 0.6, darkTrim)
	homeWindow(F, 1.6, 1.65, 2.4, 1.4, WHITE, GLASS_DARK)
	homeWindow(F, -2.4, 3.65, 1.6, 1.1, WHITE, GLASS_DARK)
	homeWindow(F, 2.2, 3.65, 1.6, 1.1, WHITE, GLASS_DARK)
	homeWindow(F, 0, 5.15, 1.4, 0.95, WHITE, GLASS_DARK)
	plate(F, -h + 0.65, 2.1, "27")

	-- 측면 창(본채 구간)
	homeWindow(R, -b.D / 2 + houseD * 0.45, 1.7, 2.2, 1.35, WHITE, GLASS_DARK)
	homeWindow(L, b.D / 2 - houseD * 0.45, 1.7, 2.2, 1.35, WHITE, GLASS_DARK)

	-- 후면 동측(houseD + 0.4 .. b.D) 3연동 반투명 아치형 원예 온실(Hd70A3:260 실측, 지면 침범 0)
	local ghLen = b.D - houseD - 0.5
	local ghCenterZ = -(houseD + 0.3 + ghLen * 0.5)
	local ghW = 3.4
	for _, gx in { -3.6, 0, 3.6 } do
		local ghWall =
			Dress.box(F, "GreenhouseBody", gx, 0.88, ghCenterZ, ghW, 1.76, ghLen, polyLook, true)
		ghWall.Transparency = 0.36
		local arch = Dress.box(F, "GreenhouseArch", gx, 1.75, ghCenterZ, ghLen, ghW, ghW, polyLook)
		arch.Shape = Enum.PartType.Cylinder
		arch.CFrame = F.cf
			* CFrame.new(V(gx, 1.75, ghCenterZ) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
		arch.Transparency = 0.42
	end
	weldedFrame(B, "GreenhouseEndFrame", 0, 0, 0.04, b.W * 0.9, 1.76, 6, {
		color = rgb(138, 144, 150),
		material = METAL,
	})
end

-- 4) 강남9길 36-19 (vw-039-013792, 15.4×12.0 1F, F=NW R=SW L=NE B=SE)
--    거리뷰 AQ9gGKav:148·185·Krglgu:109:
--    지르메길 남단 농지·구릉 변 단층 흰 미장 전원 주택 + 암회색 금속 박공 지붕 + 벽돌 기단.
Gangnam9["강남9길 36-19"] = function(model: Model)
	local b = openSolid(model)
	if not b then
		return
	end
	local F, R, L, B = b.front, b.right, b.left, b.back
	local h = b.W / 2
	local wallH = 3.8
	local stucco: Dress.Look = { color = rgb(232, 230, 224), family = "dryvit" }
	local brickPlinth: Dress.Look = { color = rgb(124, 96, 82), family = "brick_red" }
	local roofMetal: Dress.Look = { color = rgb(66, 72, 78), family = "metal_panel" }
	local darkFrame = rgb(52, 56, 62)

	Dress.mass(F, "HouseCore", -h, h, 0, wallH, 0, b.D, stucco)
	Dress.box(F, "PlinthF", 0, 0.3, 0.04, b.W + 0.06, 0.6, 0.08, brickPlinth)
	Dress.box(B, "PlinthB", 0, 0.3, 0.04, b.W + 0.06, 0.6, 0.08, brickPlinth)
	Dress.box(R, "PlinthR", 0, 0.3, 0.04, b.D + 0.06, 0.6, 0.08, brickPlinth)
	Dress.box(L, "PlinthL", 0, 0.3, 0.04, b.D + 0.06, 0.6, 0.08, brickPlinth)

	Dress.gable(R, "GableR", wallH, b.D, 1.9, 0.24, stucco)
	Dress.gable(L, "GableL", wallH, b.D, 1.9, 0.24, stucco)
	Dress.pitched(R, b.D, b.W, wallH, 1.9, 0.25, roofMetal)

	-- 정면(F=NW, 진입로 방향)
	Dress.box(F, "EntryDoor", -2.8, 1.15, 0.06, 1.3, 2.2, 0.1, {
		color = rgb(98, 72, 54),
		material = Enum.Material.WoodPlanks,
	})
	Dress.box(F, "PorchCanopy", -2.8, 2.45, 0.32, 2.8, 0.14, 0.64, roofMetal)
	homeWindow(F, 1.4, 1.75, 2.8, 1.45, darkFrame, GLASS_BLUE)
	homeWindow(F, 5.0, 1.75, 2.2, 1.45, darkFrame, GLASS_BLUE)
	homeWindow(F, -5.6, 1.75, 1.8, 1.3, darkFrame, GLASS_DARK)
	plate(F, -4.2, 2.05, "36-19")

	-- 후면·측면 창
	homeWindow(B, -3.4, 1.75, 2.4, 1.35, darkFrame, GLASS_DARK)
	homeWindow(B, 2.8, 1.75, 2.4, 1.35, darkFrame, GLASS_DARK)
	homeWindow(R, 0, 1.75, 2.6, 1.35, darkFrame, GLASS_DARK)
	homeWindow(L, 0, 1.75, 2.6, 1.35, darkFrame, GLASS_DARK)
end

return Gangnam9
