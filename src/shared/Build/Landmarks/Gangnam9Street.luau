--!strict
-- 강남9길 대로변 스트리트스케이프(along 16..160m) + 지르메길(JeonghaConnectorS1) 농촌 도로 복원 (BACKLOG H7).
-- 근거: 네이버 거리뷰 2026-04
--   * 강남9길: ag__uh9YPOEIv3dU1OWAuQ, UCo9jAm0yjo-A_DTCl-x6w, glIUJklkVDhT-t5IYpHddQ,
--     fMTmlsD7T65Wv2crOkuBiw, P16VC0iEOBB8NW97DuAxvg, aVln9dfie4ASuFxG0rFWoQ,
--     2e89MMqNQxVi1e86g4n-SA, oiqOWAkJTtTgdV2pIiUnTQ, YKvborM6Ey5WEuSugJ-Shw
--   * 지르메길(36-19 앞): AQ9gGKavMEq7y1RP4AUzcQ, W9uRUkd-gnCtc9i1ycmfUg, kaUbq-FQ48rWlerh84p-dw
-- 원칙:
--   1. 교차로(북단 충효로 along<16, 남단 정하로 along>162, 강남10길 along 78..100 E, 강남8길 along 112..134 W,
--      지르메길 양단 |relZ|>15.5)는 Claude 전담 구간으로 절대 건드리지 않는다.
--   2. 실물에 인도가 없는 농촌 지르메길(JeonghaConnectorS1 중간부)의 허구 Sidewalk/Curb/CenterLine 을 철거해
--      평탄 아스팔트 시골길로 되돌리고, 서측 실측 회색 절단블록 옹벽·전주·배수구·주차 포터를 배치한다.
--   3. VacantLots(강남9길 |east|>=16.0m, 지르메길 d3_026 x<=250)와 완전 비침범, 구형 관목 0건(placeShrub 전용).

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
local WOOD = Enum.Material.WoodPlanks

local WHITE = rgb(236, 236, 230)
local YELLOW = rgb(228, 178, 38)
local GUARD_YELLOW = rgb(238, 186, 32)
local INK = rgb(34, 36, 40)
local GALV = rgb(166, 172, 178)
local STEEL = rgb(104, 110, 118)
local SIGN_BLUE = rgb(22, 74, 148)
local SIGN_RED = rgb(194, 42, 42)
local GRANITE = rgb(154, 150, 144)
local WALL_GRAY = rgb(146, 148, 146)
local WALL_JOINT = rgb(92, 94, 94)
local WARM_LIGHT = rgb(255, 238, 204)

local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)
local WALK_TOP = 0.33 -- Streetscape 강남9길 보도 윗면(m)
local PAINT_TOP = 0.206 -- RoadNet RoadLine(0.192m) 위 비간섭 페인트 윗면(m)

local S1_STRIP = {
	"^Sidewalk",
	"^Curb",
	"^CenterLine",
	"^EdgeLine",
	"^GutterApron",
}

local function matchesAny(name: string, patterns: { string }): boolean
	for _, pat in patterns do
		if string.find(name, pat) then
			return true
		end
	end
	return false
end

return function(district: Instance): number
	-- 강남9길 도로 축 프레임: P0(북단 충효로) -> P1(남단 정하로), 로컬 +Z=along(남서행), 로컬 +X=east(동측)
	local p0 = V(403.79, 0, 108.39)
	local p1 = V(336.43, 0, 287.90)
	local dir = (p1 - p0).Unit
	local east = V(dir.Z, 0, -dir.X).Unit
	local base = CFrame.fromMatrix(p0 * SPM, east, Vector3.yAxis, dir)

	-- 지르메길(JeonghaConnectorS1) 축 프레임: StreetsJeongha 실측 좌표(vertical=true, rotationY=6.5°)
	local baseS1 = CFrame.new(256.6 * SPM, 0, 327.0 * SPM) * CFrame.Angles(0, math.rad(6.5), 0)

	local out = Instance.new("Folder")
	out.Name = "Gangnam9Street"
	out.Parent = district

	local function makeBox(
		frame: CFrame,
		name: string,
		xM: number,
		zM: number,
		topM: number,
		sizeM: Vector3,
		color: Color3,
		mat: Enum.Material?,
		solid: boolean?,
		yawDeg: number?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = if solid ~= nil then solid else (sizeM.Y > 0.25)
		p.CanTouch = false
		p.Size = sizeM * SPM
		local cf = frame * CFrame.new(V(xM, topM - sizeM.Y / 2, zM) * SPM)
		if yawDeg and yawDeg ~= 0 then
			cf *= CFrame.Angles(0, math.rad(yawDeg), 0)
		end
		p.CFrame = cf
		p.Color = color
		p.Material = mat or SMOOTH
		p.CastShadow = sizeM.Y > 0.28
		p.Parent = out
		return p
	end

	local function flat(p: Part): Part
		p.CanCollide = false
		p.CastShadow = false
		return p
	end

	local function makeCyl(
		frame: CFrame,
		name: string,
		xM: number,
		zM: number,
		baseY: number,
		hM: number,
		diaM: number,
		color: Color3,
		mat: Enum.Material,
		solid: boolean?
	): Part
		local p = makeBox(frame, name, xM, zM, baseY + hM, V(hM, diaM, diaM), color, mat, solid)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = frame
			* CFrame.new(V(xM, baseY + hM / 2, zM) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		return p
	end

	local function makeFace(frame: CFrame, xM: number, zM: number, yawRad: number): Dress.Face
		return {
			cf = frame * CFrame.new(V(xM, 0, zM) * SPM) * CFrame.Angles(0, yawRad, 0),
			width = 1,
			parent = out,
		}
	end

	local function placeTree(
		frame: CFrame,
		kind: string,
		xM: number,
		zM: number,
		yM: number,
		hM: number,
		yawRad: number
	)
		local wp = (frame * (V(xM, 0, zM) * SPM)) / SPM
		MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(wp.X, yM, wp.Z),
				targetHeightM = hM,
				yawRad = yawRad,
				role = "Gangnam9Tree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	local function placeShrub(
		frame: CFrame,
		xM: number,
		zM: number,
		yM: number,
		sizeM: Vector3,
		color: Color3,
		kind: MeshTemplates.ShrubKind?,
		yawRad: number?
	)
		local wp = (frame * (V(xM, 0, zM) * SPM)) / SPM
		MeshTemplates.placeShrub(out, {
			positionM = V(wp.X, yM, wp.Z),
			sizeM = sizeM,
			yawRad = yawRad or 0,
			kind = kind or "hedge",
			color = color,
			role = "Gangnam9Shrub",
			name = "Gangnam9Shrub",
			canCollide = false,
			castShadow = true,
		})
	end

	-- =========================================================================
	-- 0) 기존 객체 스캔: (a) 지르메길(JeonghaConnectorS1) 중간부 허구 인도·연석·중앙선 철거
	--                    (b) 강남9길 무작위 노상차량 정리 + 기존 전주/가로수 위치 수집
	-- =========================================================================
	local removed = 0
	local toDestroy: { Instance } = {}
	local existingPoles: { Vector2 } = {}
	local existingTrees: { Vector2 } = {}

	for _, d in district:GetDescendants() do
		if d:IsDescendantOf(out) then
			continue
		end
		if d:IsA("BasePart") then
			local parent = d.Parent
			local owner = if parent then parent.Name else ""
			-- (a) 지르메길(JeonghaConnectorS1) 중간부(rel.Z ∈ [-15.5, +15.5]): 실물에는 인도·연석·중앙선 없음
			if owner == "JeonghaConnectorS1" and matchesAny(d.Name, S1_STRIP) then
				local relS1 = baseS1:PointToObjectSpace(d.Position) / SPM
				if math.abs(relS1.Z) <= 15.5 then
					table.insert(toDestroy, d)
					continue
				end
			end

			-- (b) 강남9길 기존 전주·가로등·가로수 위치 기록(겹침 방지)
			local rel = base:PointToObjectSpace(d.Position) / SPM
			if rel.Z >= 12 and rel.Z <= 168 and math.abs(rel.X) <= 15.8 then
				if
					string.find(d.Name, "UtilityPole")
					or string.find(d.Name, "LightPole")
					or string.find(d.Name, "StreetLamp")
				then
					table.insert(existingPoles, Vector2.new(rel.X, rel.Z))
				elseif
					string.find(d.Name, "Trunk")
					or string.find(d.Name, "TreePit")
					or d:GetAttribute("Role") == "StreetTree"
				then
					table.insert(existingTrees, Vector2.new(rel.X, rel.Z))
				end
			end
		end
	end
	for _, inst in toDestroy do
		if inst.Parent then
			inst:Destroy()
			removed += 1
		end
	end

	-- 강남9길 노상주차장 구간과 겹치는 무작위 CurbParkedVehicles 제거
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local rel = base:PointToObjectSpace(m:GetPivot().Position) / SPM
			if rel.Z >= 15 and rel.Z <= 165 and math.abs(rel.X) <= 10.6 then
				m:Destroy()
				removed += 1
			end
		end
	end

	local function nearAny(list: { Vector2 }, xM: number, zM: number, minDist: number): boolean
		for _, pt in list do
			if (pt.X - xM) ^ 2 + (pt.Y - zM) ^ 2 < minDist * minDist then
				return true
			end
		end
		return false
	end

	-- =========================================================================
	-- 1) 강남9길 중앙분리대(황·흑 파이프형 용접 클론) + 좌회전 황색 사선 안전지대
	-- =========================================================================
	-- 2.0m 단위 중앙분리대 원형 1개를 Dress.weld 로 용접 후 전 구간 복제
	local gPieces: { BasePart } = {}
	local function gp(sizeM: Vector3, posM: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = sizeM * SPM
		p.Position = posM * SPM
		p.Parent = out
		table.insert(gPieces, p)
	end
	-- 중앙분리대 지주 2개 + 상·하 가로봉 + 중앙 반사판 바
	for _, gz in { -0.5, 0.5 } do
		gp(V(0.08, 0.86, 0.08), V(0, 0.43, gz))
		gp(V(0.22, 0.06, 0.22), V(0, 0.03, gz))
	end
	gp(V(0.06, 0.07, 1.98), V(0, 0.78, 0))
	gp(V(0.06, 0.07, 1.98), V(0, 0.48, 0))
	gp(V(0.11, 0.20, 0.14), V(0, 0.63, 0))
	local guardProto, guardOffset = Dress.weld(gPieces, "MedianGuardrail", {
		color = GUARD_YELLOW,
		material = METAL,
	})
	guardProto.CanCollide = true

	-- 교차로(충효로 <16, 강남10길 78..100, 강남8길 112..134, 정하로 >162) 완전 회피 구간
	for _, span in { { 20, 66 }, { 101, 111 }, { 135, 155 } } do
		local z = span[1]
		while z <= span[2] do
			local cl = guardProto:Clone()
			cl.CFrame = base * CFrame.new(V(0, ROAD_TOP, z) * SPM) * guardOffset
			cl.Parent = out
			-- 검정 하부 반사 띠 포인트(간결한 4m 간격)
			if (z - span[1]) % 4 == 0 then
				flat(
					makeBox(
						base,
						"GuardBand",
						0,
						z,
						ROAD_TOP + 0.34,
						V(0.10, 0.10, 0.10),
						INK,
						SMOOTH
					)
				)
			end
			z += 2
		end
	end
	guardProto:Destroy()

	-- 좌회전 황색 사선 안전지대(along 68..80, fMTmls:200 실측)
	for _, ex in { -1.05, 1.05 } do
		flat(
			makeBox(
				base,
				"MedianEdgeY",
				ex,
				74.0,
				PAINT_TOP,
				V(0.14, 0.014, 12.0),
				YELLOW,
				CONCRETE
			)
		)
	end
	for z = 69.0, 79.0, 1.25 do
		flat(
			makeBox(
				base,
				"MedianHatch",
				0,
				z,
				PAINT_TOP,
				V(1.85, 0.014, 0.32),
				YELLOW,
				CONCRETE,
				false,
				35
			)
		)
	end
	for _, zEnd in { 68.0, 80.0 } do
		makeCyl(base, "IslandPost", 0, zEnd, ROAD_TOP, 0.74, 0.09, rgb(228, 92, 32), SMOOTH, false)
		flat(
			makeBox(
				base,
				"IslandPostBand",
				0,
				zEnd,
				ROAD_TOP + 0.58,
				V(0.10, 0.10, 0.10),
				WHITE,
				SMOOTH
			)
		)
	end

	-- =========================================================================
	-- 2) 강남9길 중블록 차선 점선 + 방향 화살표 + "30" 원형 노면표시 + 교차로 완충 사선
	-- =========================================================================
	local function addLaneDashes(eastX: number, z0: number, z1: number)
		local z = z0
		while z + 3.0 <= z1 do
			flat(
				makeBox(
					base,
					"LaneDash",
					eastX,
					z + 1.5,
					PAINT_TOP,
					V(0.14, 0.014, 3.0),
					WHITE,
					CONCRETE
				)
			)
			z += 7.5
		end
	end
	-- 동측(강남10길 78..100 비움) & 서측(강남8길 112..134 비움) 주행차로/주차차로 경계 점선
	addLaneDashes(4.5, 20, 76)
	addLaneDashes(4.5, 102, 156)
	addLaneDashes(-4.5, 20, 110)
	addLaneDashes(-4.5, 136, 158)

	-- 교차로 입구 모서리 황색 주정차금지 완충 사선
	for _, buf in { { 7.5, 79.5 }, { 7.5, 98.5 }, { -7.5, 113.5 }, { -7.5, 132.5 } } do
		for k = -1, 1 do
			flat(
				makeBox(
					base,
					"CornerBuffer",
					buf[1],
					buf[2] + k * 1.1,
					PAINT_TOP,
					V(3.4, 0.014, 0.28),
					YELLOW,
					CONCRETE,
					false,
					35
				)
			)
		end
	end

	-- 노면 직진 화살표(동측 북행 -Z / 서측 남행 +Z)
	for _, az in { 44.0, 106.0, 146.0 } do
		for _, laneSgn in { -1, 1 } do
			local lx = laneSgn * 2.35
			flat(
				makeBox(
					base,
					"LaneArrowStem",
					lx,
					az,
					PAINT_TOP,
					V(0.26, 0.014, 2.8),
					WHITE,
					CONCRETE
				)
			)
			local tipZ = az + (if laneSgn == 1 then -1.55 else 1.55)
			flat(
				makeBox(
					base,
					"LaneArrowHeadL",
					lx - 0.34,
					tipZ,
					PAINT_TOP,
					V(0.24, 0.014, 1.05),
					WHITE,
					CONCRETE,
					false,
					laneSgn * 34
				)
			)
			flat(
				makeBox(
					base,
					"LaneArrowHeadR",
					lx + 0.34,
					tipZ,
					PAINT_TOP,
					V(0.24, 0.014, 1.05),
					WHITE,
					CONCRETE,
					false,
					-laneSgn * 34
				)
			)
		end
	end

	-- 노면 "30" 원형 속도표시(YKvbor:80 실측)
	local function addRoad30(eastX: number, alongZ: number, flipText: boolean)
		local ring = makeBox(
			base,
			"Speed30Ring",
			eastX,
			alongZ,
			PAINT_TOP,
			V(0.012, 2.10, 2.10),
			WHITE,
			CONCRETE,
			false
		)
		ring.Shape = Enum.PartType.Cylinder
		ring.CFrame = base
			* CFrame.new(V(eastX, PAINT_TOP - 0.006, alongZ) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		flat(ring)
		local disc = makeBox(
			base,
			"Speed30Disc",
			eastX,
			alongZ,
			PAINT_TOP + 0.003,
			V(0.012, 1.76, 1.76),
			rgb(64, 66, 72),
			Enum.Material.Asphalt,
			false
		)
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = base
			* CFrame.new(V(eastX, PAINT_TOP - 0.003, alongZ) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		flat(disc)
		local plate = flat(
			makeBox(
				base,
				"Speed30Num",
				eastX,
				alongZ,
				PAINT_TOP + 0.010,
				V(1.5, 0.008, 1.5),
				WHITE,
				CONCRETE,
				false
			)
		)
		plate.Transparency = 1
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Speed30Gui"
		gui.Face = Enum.NormalId.Top
		gui.CanvasSize = Vector2.new(128, 128)
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.LightInfluence = 0.65
		gui.MaxDistance = 260
		gui.ZOffset = 0.1
		gui.Parent = plate
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(0.92, 0.92)
		lbl.Position = UDim2.fromScale(0.04, 0.04)
		lbl.BackgroundTransparency = 1
		lbl.Text = "30"
		lbl.TextScaled = true
		lbl.TextColor3 = WHITE
		lbl.Rotation = if flipText then 90 else -90
		lbl.FontFace = Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
		lbl.Parent = gui
	end
	for _, z30 in { 52.0, 142.0 } do
		addRoad30(2.35, z30, false)
		addRoad30(-2.35, z30, true)
	end

	-- =========================================================================
	-- 3) 강남9길 사선 노상주차장(동·서 양측) + 황·흑 카스토퍼 + 실사 주차차량 20대(10종 혼합)
	-- =========================================================================
	local ALL_KINDS: { Vehicles.VehicleKind } = {
		"sedan",
		"suv",
		"compact",
		"compact_box",
		"crossover",
		"van",
		"porter",
		"shuttle",
		"cargo_box",
		"taxi",
	}

	local function drawAngledBay(sideSgn: number, alongZ: number)
		-- 사선 주차칸 경계선(차량 진행방향 yaw 와 정확히 평행, east ∈ [5.9, 9.2] 내부 수납)
		local yawDeg = if sideSgn > 0 then 45 else -135
		flat(
			makeBox(
				base,
				"ParkLine",
				sideSgn * 7.55,
				alongZ - 3.0,
				PAINT_TOP,
				V(0.12, 0.014, 4.65),
				WHITE,
				CONCRETE,
				false,
				yawDeg
			)
		)
		-- 연석 앞 황·흑 카스토퍼(차량 전륜에 정확히 수직 배치)
		local sx = sideSgn * 8.95
		local sz = alongZ + sideSgn * 1.40
		makeBox(
			base,
			"WheelStop",
			sx,
			sz,
			ROAD_TOP + 0.11,
			V(1.65, 0.11, 0.16),
			YELLOW,
			CONCRETE,
			true,
			yawDeg
		)
		flat(
			makeBox(
				base,
				"WheelStopStripe",
				sx,
				sz,
				ROAD_TOP + 0.115,
				V(0.46, 0.02, 0.17),
				INK,
				CONCRETE,
				false,
				yawDeg
			)
		)
	end

	local function parkAngledCar(
		kind: Vehicles.VehicleKind,
		seed: number,
		sideSgn: number,
		alongZ: number
	)
		-- 차량 앞면(+Z)이 연석 쪽 45° 사선으로 들어가도록 배치(east = ±7.55 → 차체 전체 [5.3, 9.8] 이내)
		local yawDeg = if sideSgn > 0 then 45 else -135
		local cf = base
			* CFrame.new(V(sideSgn * 7.55, ROAD_TOP, alongZ) * SPM)
			* CFrame.Angles(0, math.rad(yawDeg), 0)
		Vehicles.parkedVehicle(kind, seed, cf, out, 3)
	end

	-- 동측 노상주차칸(강남10길 78..100 비움): 북블록 9칸 + 남블록(23·25·27 앞) 9칸
	local eastBays =
		{ 23, 29, 35, 41, 47, 53, 59, 65, 71, 104, 110, 116, 122, 128, 134, 140, 146, 152 }
	local eastCarIdx = {
		[1] = 1,
		[3] = 2,
		[5] = 3,
		[7] = 4,
		[9] = 5,
		[10] = 6,
		[11] = 7,
		[13] = 8,
		[14] = 9,
		[16] = 10,
		[17] = 1,
		[18] = 2,
	}
	for i, bz in eastBays do
		drawAngledBay(1, bz)
		local ki = eastCarIdx[i]
		if ki then
			parkAngledCar(ALL_KINDS[ki], 910 + i * 7, 1, bz)
		end
	end

	-- 서측 노상주차칸(강남8길 112..134 및 강남10길 정면 84..92 시야 비움): 북블록 13칸 + 남블록 4칸
	local westBays = { 24, 30, 36, 42, 48, 54, 60, 66, 72, 78, 96, 102, 108, 138, 144, 150, 156 }
	local westCarIdx = {
		[2] = 3,
		[4] = 4,
		[6] = 5,
		[8] = 6,
		[10] = 7,
		[11] = 8,
		[13] = 9,
		[16] = 10,
	}
	for i, bz in westBays do
		drawAngledBay(-1, bz)
		local ki = westCarIdx[i]
		if ki then
			parkAngledCar(ALL_KINDS[ki], 950 + i * 9, -1, bz)
		end
	end

	-- =========================================================================
	-- 4) 강남9길 보도 시설물(WALK_TOP=0.33m, |east| ∈ [10.4, 14.5] — VacantLots >=16.0m 완전 비침범)
	--    * 아치형 아연도금 가로등 + 도로명 표지판(강남9길·강남10길·강남8길) + "30" 표지
	--    * 우수 맨홀 그레이팅 + 가로수(기존 수목 회피) + 낮은 화단/생울타리(placeShrub) + 벤치
	-- =========================================================================
	-- 우수 빗물받이 그레이팅(양측 연석 안쪽 east = ±9.76)
	for z = 22, 154, 22 do
		for _, s in { -1, 1 } do
			if (s == 1 and z >= 78 and z <= 100) or (s == -1 and z >= 112 and z <= 134) then
				continue
			end
			flat(
				makeBox(
					base,
					"StormGrate",
					s * 9.76,
					z,
					ROAD_TOP + 0.014,
					V(0.42, 0.016, 0.64),
					rgb(64, 68, 72),
					METAL
				)
			)
		end
	end

	-- 아치형 아연도금 가로등(기존 전주/가로등 7m 이내 자동 회피)
	for _, lamp in
		{
			{ 1, 26 },
			{ -1, 40 },
			{ 1, 58 },
			{ -1, 74 },
			{ 1, 105 },
			{ -1, 106 },
			{ 1, 136 },
			{ -1, 144 },
			{ 1, 154 },
		}
	do
		local sx, sz = lamp[1] * 10.65, lamp[2]
		if nearAny(existingPoles, sx, sz, 7.0) then
			continue
		end
		table.insert(existingPoles, Vector2.new(sx, sz))
		makeCyl(base, "G9LampPole", sx, sz, WALK_TOP, 7.4, 0.16, GALV, METAL, true)
		makeBox(
			base,
			"G9LampBase",
			sx,
			sz,
			WALK_TOP + 0.34,
			V(0.32, 0.34, 0.32),
			STEEL,
			METAL,
			true
		)
		local armX = sx - lamp[1] * 0.92
		makeBox(
			base,
			"G9LampArm",
			armX,
			sz,
			WALK_TOP + 7.25,
			V(1.85, 0.08, 0.08),
			GALV,
			METAL,
			false
		)
		local headX = sx - lamp[1] * 1.75
		makeBox(
			base,
			"G9LampHead",
			headX,
			sz,
			WALK_TOP + 7.22,
			V(0.56, 0.12, 0.26),
			STEEL,
			METAL,
			false
		)
		local lens = flat(
			makeBox(
				base,
				"G9LampLens",
				headX,
				sz,
				WALK_TOP + 7.12,
				V(0.44, 0.04, 0.18),
				WARM_LIGHT,
				Enum.Material.Neon
			)
		)
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 135, 16, 2.0, WARM_LIGHT)
	end

	-- 파란 도로명 표지판(강남9길·강남10길·강남8길) + "30" 속도제한 표지판
	local function roadNameSign(sideSgn: number, alongZ: number, title: string, yawRad: number)
		local sx = sideSgn * 10.72
		makeCyl(base, "RoadSignPole", sx, alongZ, WALK_TOP, 3.15, 0.08, STEEL, METAL, true)
		local sf = makeFace(base, sx, alongZ, yawRad)
		Dress.sign(sf, 0, WALK_TOP + 2.86, 0.07, 1.04, 0.32, SIGN_BLUE, {
			{ text = title, color = WHITE, sy = 0.72 },
		}, { lit = false })
	end
	roadNameSign(1, 21.0, "강남9길", math.pi)
	roadNameSign(1, 82.5, "강남10길 →", math.pi)
	roadNameSign(-1, 116.5, "← 강남8길", 0)
	roadNameSign(-1, 156.0, "강남9길", 0)

	-- 속도제한 "30" 원형 도로표지판 2기
	for _, sp in { { 1, 33.5, math.pi }, { -1, 148.5, 0 } } do
		local sx, sz = sp[1] * 10.72, sp[2]
		makeCyl(base, "SpeedSignPole", sx, sz, WALK_TOP, 2.95, 0.075, STEEL, METAL, true)
		local sf = makeFace(base, sx, sz, sp[3])
		Dress.sign(sf, 0, WALK_TOP + 2.66, 0.07, 0.62, 0.62, WHITE, {
			{ text = "30", color = INK, sy = 0.70, stroke = SIGN_RED, thick = 0.05 },
		}, { lit = false })
	end

	-- 보도 가로수(화강석 수목보호틀 + 5월 신록 소나무·느티/은행나무, 기존 가로수 6.5m 회피)
	local treeKinds = { "Tree_Pine", "Tree_Deciduous", "Tree_Ginkgo__2" }
	for i, tz in { 28, 46, 64, 108, 126, 144 } do
		for _, s in { -1, 1 } do
			if (s == 1 and tz >= 76 and tz <= 102) or (s == -1 and tz >= 110 and tz <= 136) then
				continue
			end
			local tx = s * 12.65
			if nearAny(existingTrees, tx, tz, 6.5) then
				continue
			end
			table.insert(existingTrees, Vector2.new(tx, tz))
			makeBox(
				base,
				"TreePitCurb",
				tx,
				tz,
				WALK_TOP + 0.04,
				V(1.34, 0.08, 1.34),
				GRANITE,
				CONCRETE,
				false
			)
			flat(
				makeBox(
					base,
					"TreePitSoil",
					tx,
					tz,
					WALK_TOP + 0.045,
					V(1.10, 0.05, 1.10),
					rgb(92, 76, 58),
					Enum.Material.Ground
				)
			)
			placeTree(
				base,
				treeKinds[((i + (if s > 0 then 1 else 0)) % #treeKinds) + 1],
				tx,
				tz,
				WALK_TOP,
				6.4 + (i % 3) * 0.55,
				i * 1.15
			)
		end
	end

	-- 보도 바깥쪽 낮은 화단 띠 + 실사 생울타리 관목(east = ±14.05, VacantLots >=16.0m 완전 비침범, 구형 0건)
	local hedgeSpans = {
		{ 1, 24, 38 },
		{ 1, 50, 72 },
		{ 1, 103, 121 },
		{ 1, 125, 148 },
		{ -1, 24, 48 },
		{ -1, 56, 86 },
		{ -1, 92, 108 },
		{ -1, 138, 155 },
	}
	for idx, hs in hedgeSpans do
		local sx = hs[1] * 14.05
		local z0, z1 = hs[2], hs[3]
		local len = z1 - z0
		local mid = (z0 + z1) / 2
		makeBox(
			base,
			"VergeCurb",
			sx,
			mid,
			WALK_TOP + 0.14,
			V(0.84, 0.16, len),
			GRANITE,
			CONCRETE,
			true
		)
		flat(
			makeBox(
				base,
				"VergeSoil",
				sx,
				mid,
				WALK_TOP + 0.15,
				V(0.64, 0.06, len - 0.18),
				rgb(82, 68, 52),
				Enum.Material.Ground
			)
		)
		local z = z0 + 1.1
		while z <= z1 - 0.8 do
			placeShrub(
				base,
				sx,
				z,
				WALK_TOP + 0.14,
				V(0.76, 0.68, 1.85),
				if (math.floor(z) + idx) % 2 == 0 then rgb(62, 106, 48) else rgb(74, 118, 54),
				"hedge",
				math.rad(if hs[1] > 0 then 0 else 180)
			)
			z += 2.15
		end
	end

	-- 강남9길 23~27 맞은편 보도 목재 벤치 2기(along=112, 132, east=+13.15)
	for _, bz in { 112.0, 132.0 } do
		makeBox(
			base,
			"WalkBenchSeat",
			13.05,
			bz,
			WALK_TOP + 0.44,
			V(0.46, 0.06, 1.65),
			rgb(134, 94, 62),
			WOOD,
			true
		)
		makeBox(
			base,
			"WalkBenchBack",
			13.28,
			bz,
			WALK_TOP + 0.80,
			V(0.06, 0.34, 1.65),
			rgb(134, 94, 62),
			WOOD,
			false
		)
		for _, dz in { -0.64, 0.64 } do
			makeBox(
				base,
				"WalkBenchLeg",
				13.05,
				bz + dz,
				WALK_TOP + 0.42,
				V(0.44, 0.42, 0.07),
				INK,
				METAL,
				true
			)
		end
	end

	-- =========================================================================
	-- 5) 지르메길(JeonghaConnectorS1, 강남9길 36-19 앞):
	--    서측 회색 절단블록 옹벽(along -13..+15, across=-3.35: d3_026 x<=250 에서 1.5m+ 여유)
	--    + 농촌 콘크리트 전주 2기 + 빗물받이 + 동측 자갈 갓길 백색 포터 1대(AQ9gGKav:150 실측)
	-- =========================================================================
	local wallX = -3.35
	local segCount = 7
	local wA, wB = -13.0, 15.0
	local wStep = (wB - wA) / segCount
	local wallHeights = { 1.45, 1.75, 2.05, 2.25, 2.15, 1.90, 1.65 }

	for i = 0, segCount - 1 do
		local za = wA + i * wStep
		local zm = za + wStep / 2
		local hM = wallHeights[i + 1]
		-- 거친 회색 절단 콘크리트 블록 옹벽 본체 + 상부 두겁
		makeBox(
			baseS1,
			"JireumeRetainingWall",
			wallX,
			zm,
			hM,
			V(0.46, hM + 0.08, wStep + 0.04),
			WALL_GRAY,
			CONCRETE,
			true
		)
		makeBox(
			baseS1,
			"JireumeWallCap",
			wallX,
			zm,
			hM + 0.08,
			V(0.56, 0.09, wStep + 0.08),
			rgb(168, 170, 168),
			CONCRETE,
			true
		)
		-- 절단블록 가로 줄눈 & 배수 구멍
		local rows = math.max(3, math.floor(hM / 0.38))
		for r = 1, rows - 1 do
			flat(
				makeBox(
					baseS1,
					"BlockCourse",
					wallX + 0.235,
					zm,
					r * (hM / rows),
					V(0.018, 0.024, wStep - 0.06),
					WALL_JOINT,
					CONCRETE
				)
			)
		end
		if i > 0 then
			flat(
				makeBox(
					baseS1,
					"BlockJoint",
					wallX + 0.235,
					za,
					hM - 0.04,
					V(0.02, hM - 0.12, 0.03),
					WALL_JOINT,
					CONCRETE
				)
			)
		end
		local weep = makeBox(
			baseS1,
			"WeepHole",
			wallX + 0.24,
			zm,
			0.62,
			V(0.06, 0.10, 0.10),
			INK,
			METAL,
			false
		)
		weep.Shape = Enum.PartType.Cylinder
		weep.CFrame = baseS1 * CFrame.new(V(wallX + 0.24, 0.62, zm) * SPM)
		-- 옹벽 상부 언덕 5월 신록 관목(placeShrub 전용, 구형 0건)
		placeShrub(
			baseS1,
			wallX - 0.55,
			zm,
			hM - 0.08,
			V(1.15, 0.92, wStep * 0.72),
			if i % 2 == 0 then rgb(64, 108, 48) else rgb(76, 120, 54),
			"fern",
			i * 0.9
		)
	end

	-- 지르메길 서측 옹벽 위 농촌 콘크리트 전신주 2기 + 완철 + 보안등
	for _, pz in { -10.5, 9.5 } do
		makeCyl(
			baseS1,
			"RuralUtilityPole",
			wallX - 0.42,
			pz,
			0.18,
			8.6,
			0.24,
			rgb(162, 160, 156),
			CONCRETE,
			true
		)
		makeBox(
			baseS1,
			"RuralCrossArm",
			wallX - 0.42,
			pz,
			8.25,
			V(1.25, 0.10, 0.10),
			STEEL,
			METAL,
			false
		)
		makeBox(
			baseS1,
			"RuralLampArm",
			wallX + 0.36,
			pz,
			6.45,
			V(1.55, 0.07, 0.07),
			GALV,
			METAL,
			false
		)
		local rLens = flat(
			makeBox(
				baseS1,
				"RuralLampLens",
				wallX + 1.05,
				pz,
				6.38,
				V(0.38, 0.05, 0.20),
				WARM_LIGHT,
				Enum.Material.Neon
			)
		)
		Geometry.nightLight(rLens, Enum.NormalId.Bottom, 130, 14, 1.8, WARM_LIGHT)
	end

	-- 지르메길 노견 빗물받이 3기
	for _, gz in { -9.0, 0.5, 11.0 } do
		flat(
			makeBox(
				baseS1,
				"RuralStormGrate",
				-2.62,
				gz,
				0.208,
				V(0.40, 0.016, 0.60),
				rgb(64, 68, 72),
				METAL
			)
		)
	end

	-- 지르메길 동측(ConnectorWest 남쪽) 자갈 갓길 + 백색 포터 1대(AQ9gGKav:150 실측, 36-19·도로 완전 비침범)
	makeBox(
		baseS1,
		"RuralShoulderPad",
		4.05,
		11.8,
		0.19,
		V(2.5, 0.18, 5.8),
		rgb(146, 140, 130),
		Enum.Material.Pebble,
		true
	)
	local porterCf = baseS1
		* CFrame.new(V(4.05, 0.19, 11.8) * SPM)
		* CFrame.Angles(0, math.rad(180), 0)
	Vehicles.parkedVehicle("porter", 921, porterCf, out, 3)

	-- 지르메길 도로명 표지판(ConnectorWest 북측 모서리)
	makeCyl(baseS1, "RuralSignPole", 3.25, -5.5, 0.18, 2.95, 0.075, STEEL, METAL, true)
	local rsf = makeFace(baseS1, 3.25, -5.5, math.rad(-90))
	Dress.sign(rsf, 0, 2.86, 0.07, 0.96, 0.30, SIGN_BLUE, {
		{ text = "강남9길", color = WHITE, sy = 0.72 },
	}, { lit = false })

	return removed + 1
end
