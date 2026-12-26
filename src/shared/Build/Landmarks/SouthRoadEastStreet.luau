--!strict
-- 강남1길 남단 북측(x 124..182) 및 화성드림파크 정문 동측 구간(x 182..255, 강남8길 교차로까지).
-- 근거: 네이버 거리뷰 2026-04-10 (YpFy0lS5SA·4noeitrhWm·1itg-Lu9QI·4f73uObjbS·rSYwnBn6oB·
-- jYCAUbCZqE·Y0DghZSOqM·ZryAbn557s·naydO3b8jS·S5gLlzSrsX·7K3QRcFGmr·oUcolWI8Dm·
-- fVlVVFkkW0·fFKFaJRXhP·MmpngJNHMm).
-- 보행자 단차 규칙(0.45m)에 따라 보도는 낮추지 않는다.

local Config = require(script.Parent.Parent.Parent.Config)
local Streets = require(script.Parent.Parent.Parent.Data.Streets)
local Geometry = require(script.Parent.Parent.Geometry)
local MeshTemplates = require(script.Parent.Parent.MeshTemplates)
local Vehicles = require(script.Parent.Parent.Streetscape.Vehicles)
local Dress = require(script.Parent.Dress)

local SPM = Config.StudsPerMeter
local rgb = Color3.fromRGB
local V = Vector3.new
local METAL = Enum.Material.Metal
local CONCRETE = Enum.Material.Concrete

local YELLOW = rgb(222, 174, 46)
local WHITE = rgb(234, 234, 228)
local ORANGE = rgb(224, 72, 34)
local STONE_WALL = rgb(112, 102, 92)
local COPING = rgb(174, 170, 164)

local FURN_OUT = {
	"^Signal",
	"^PedSignal",
	"^TrashBin",
	"^Bollard",
	"^SchoolOrb",
	"^SchoolGuardRail",
	"^Shelter",
	"^Hydrant",
}
local ROAD_OUT = {
	"^CenterLine",
	"^Crosswalk",
	"^StopLine",
}
local SITE_OUT = {
	"^SiteFence",
	"^SiteStone",
	"^WallWeed",
}

local function hit(name: string, list: { string }): boolean
	for _, p in list do
		if string.find(name, p) then
			return true
		end
	end
	return false
end

-- 화성드림파크 정문 동측 석축 옹벽 상단 높이(m): 정문 이름벽 끝(along=63.2)에서 낮게 시작해
-- 동쪽 강남8길 모서리(along=124.8)로 갈수록 2.62m 까지 완만히 높아진다.
local function wallTopAt(along: number): number
	local t = math.clamp((along - 63.2) / (124.8 - 63.2), 0, 1)
	return 0.72 + t * 1.90
end

return function(district: Instance): number
	local f: CFrame? = nil
	for _, st in Streets :: { any } do
		if st.name == "SouthLane" then
			f = CFrame.new(st.xCenter * SPM, 0, st.z * SPM)
				* CFrame.Angles(0, math.rad(st.rotationY), 0)
		end
	end
	if not f then
		return 0
	end
	local base = f
	local out = Instance.new("Folder")
	out.Name = "SouthRoadEastStreet"
	out.Parent = district

	-- (along, across): along = 길 중심(x=119.7)에서 동쪽(+), across = 남쪽(+), top = 윗면 높이(m)
	local function box(
		name: string,
		along: number,
		across: number,
		top: number,
		size: Vector3,
		color: Color3,
		material: Enum.Material?,
		variant: string?,
		solid: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = if solid ~= nil then solid else (size.Y > 0.25)
		p.CanTouch = false
		p.Size = size * SPM
		p.CFrame = base * CFrame.new(V(along, top - size.Y / 2, across) * SPM)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.MaterialVariant = variant or ""
		p.CastShadow = size.Y > 0.3
		p.Parent = out
		return p
	end
	local function flat(p: Part): Part
		p.CanCollide = false
		p.CastShadow = false
		return p
	end
	local function cyl(
		name: string,
		along: number,
		across: number,
		baseY: number,
		h: number,
		dia: number,
		color: Color3,
		mat: Enum.Material,
		solid: boolean?
	): Part
		local p = box(name, along, across, baseY + h, V(h, dia, dia), color, mat, nil, solid)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = base
			* CFrame.new(V(along, baseY + h / 2, across) * SPM)
			* CFrame.Angles(0, 0, math.pi / 2)
		return p
	end
	local function face(along: number, across: number, yaw: number): Dress.Face
		return {
			cf = base * CFrame.new(V(along, 0, across) * SPM) * CFrame.Angles(0, yaw, 0),
			width = 1,
			parent = out,
		}
	end
	local function placeTree(
		kind: string,
		along: number,
		across: number,
		y: number,
		h: number,
		yaw: number
	)
		local w = base * (V(along, 0, across) * SPM) / SPM
		MeshTemplates.place(
			kind,
			out,
			{
				positionM = V(w.X, y, w.Z),
				targetHeightM = h,
				yawRad = yaw,
				role = "SouthRoadTree",
				canCollide = false,
				castShadow = true,
			} :: any
		)
	end

	-- 0) 실물에 없는 키트 시설물·겹치는 보도 기초 정리 + 기존 DreamParkGate 흰 울타리 옹벽 위로 올리기 --
	local removed = 0
	local gone: { Instance } = {}
	local existingPoleAlongs: { number } = {}
	for _, d in district:GetDescendants() do
		if not d:IsA("BasePart") or d:IsDescendantOf(out) then
			continue
		end
		local rel = base:PointToObjectSpace(d.Position) / SPM
		if rel.X < 4 or rel.X > 142 or math.abs(rel.Z) > 15 then
			continue
		end
		local parent = d.Parent :: Instance
		local owner = parent.Name
		if owner == "SouthLane" or string.find(owner, "SouthLane$") then
			if rel.X >= 4 and rel.X <= 123 and hit(d.Name, ROAD_OUT) then
				table.insert(gone, d)
			elseif rel.X >= 4 and rel.X <= 123 and d.Name == "Sidewalk" then
				-- 보도 높이(0.45m)는 유지하고 실물 회갈색 보도블록 톤만 맞춘다
				d.Color = rgb(110, 112, 118)
				d.Material = Enum.Material.Pavement
				d.MaterialVariant = "RoPavingBlock"
			end
		elseif owner == "StreetFurniture_SouthLane" then
			if
				(rel.Z < 0 and rel.X >= 4 and rel.X <= 126)
				or (rel.Z >= 0 and rel.X >= 62 and rel.X <= 126)
			then
				if hit(d.Name, FURN_OUT) then
					table.insert(gone, d)
				end
			end
		elseif
			rel.X >= 63.0
			and rel.X <= 126.5
			and rel.Z >= 5.0
			and rel.Z <= 8.6
			and owner ~= "DreamParkGate"
			and hit(d.Name, SITE_OUT)
		then
			-- DreamParkGate 가 남긴 아파트 단지 SiteFenceBase(보도 한가운데 across=6.15) 정리
			table.insert(gone, d)
		elseif
			rel.Z < -4.2
			and rel.Z > -7.8
			and (string.find(d.Name, "UtilityPole") or string.find(d.Name, "StreetLamp"))
		then
			table.insert(existingPoleAlongs, rel.X)
		end
	end
	for _, d in gone do
		if d.Parent then
			d:Destroy()
			removed += 1
		end
	end

	-- 기존 DreamParkGate 흰 울타리(23칸, along 63.8..116.7)를 새로 세울 석축 옹벽 두겁돌 위로 올린다
	local dpGate = district:FindFirstChild("DreamParkGate")
	if dpGate then
		for _, d in dpGate:GetChildren() do
			if d:IsA("BasePart") and d.Name == "WhiteFence" then
				local rel = base:PointToObjectSpace(d.Position) / SPM
				if rel.X >= 62 and rel.X <= 122 then
					local liftM = (wallTopAt(rel.X) + 0.07) - 0.30
					d.CFrame = d.CFrame + Vector3.new(0, liftM * SPM, 0)
				end
			end
		end
	end

	-- 주차 예정 자리 및 정문·교차로와 겹치는 무작위 CurbParkedVehicles 정리
	local carSpots = {
		{ along = 69.0, across = 3.42 },
		{ along = 77.2, across = 3.42 },
		{ along = 103.0, across = 3.42 },
	}
	local curbFolder = district:FindFirstChild("CurbParkedVehicles", true)
	if curbFolder then
		for _, m in curbFolder:GetChildren() do
			if not m:IsA("Model") then
				continue
			end
			local rel = base:PointToObjectSpace(m:GetPivot().Position) / SPM
			local conflict = (rel.X >= 4 and rel.X <= 28 and rel.Z < 0)
				or (rel.X >= 43 and rel.X <= 63 and rel.Z > 0)
				or (rel.X >= 117 and rel.X <= 140)
			if not conflict then
				for _, sp in carSpots do
					if math.abs(rel.X - sp.along) < 5.8 and math.abs(rel.Z - sp.across) < 2.4 then
						conflict = true
						break
					end
				end
			end
			if conflict then
				m:Destroy()
				removed += 1
			end
		end
	end

	-- 1) 노면 표시: 황색 단일 중앙선 + 서측·동측(강남8길) 흰 횡단보도 + 모서리 점자블록 -------------
	local function paint(
		name: string,
		along: number,
		across: number,
		len: number,
		wid: number,
		color: Color3,
		top: number?
	): Part
		return flat(box(name, along, across, top or 0.222, V(len, 0.018, wid), color, CONCRETE))
	end
	-- 황색 단일 중앙선(서측 횡단보도·드림파크 정문·강남8길 교차로 구간 단절)
	for _, span in { { 15.0, 46.5 }, { 56.5, 121.0 } } do
		paint("CenterYellow", (span[1] + span[2]) / 2, 0, span[2] - span[1], 0.15, YELLOW)
	end
	-- 동측 강남1길 연장 구간(RoadNetwork top=0.18m)
	paint("CenterYellowE", 142.25, 0, 11.5, 0.15, YELLOW, 0.202)
	-- 양측 황색 가장자리 선(정문·강남8길 진입로 비움)
	paint("EdgeYellowN", (14.5 + 121.0) / 2, -4.22, 121.0 - 14.5, 0.12, YELLOW)
	paint("EdgeYellowS", (63.0 + 121.0) / 2, 4.22, 121.0 - 63.0, 0.12, YELLOW)
	-- 서측 횡단보도(along=10.8, 95번지 서측 어귀) & 정지선
	for i = 0, 7 do
		paint("ZebraWest", 10.8, -3.5 + i * 1.0, 3.2, 0.48, WHITE, 0.224)
	end
	paint("StopLineW", 7.8, 2.2, 0.36, 4.1, WHITE, 0.224)
	paint("StopLineW", 13.8, -2.2, 0.36, 4.1, WHITE, 0.224)
	-- 동측 강남8길 교차로 횡단보도(RoadNetwork top=0.18m 에 밀착: top=0.204m)
	for i = 0, 7 do
		paint("ZebraEast", 123.6, -3.5 + i * 1.0, 3.0, 0.48, WHITE, 0.204)
	end
	paint("StopLineE", 120.6, 2.2, 0.36, 4.1, WHITE, 0.224)
	for i = 0, 5 do
		paint("ZebraG8", 127.4 + i * 1.05, 6.8, 0.48, 2.9, WHITE, 0.204)
	end
	-- 모서리 황색 점자블록(SouthLane 보도 top=0.45m → 0.462m, RoadNetwork 보도 top=0.33m → 0.342m)
	for _, pad in
		{
			{ 120.5, -5.2, 2.6, 0.45, 0.462 },
			{ 120.6, 5.2, 2.4, 0.45, 0.462 },
			{ 136.4, -5.35, 2.8, 0.45, 0.342 },
			{ 142.8, -5.35, 3.2, 0.45, 0.342 },
		}
	do
		flat(box("TactilePad", pad[1], pad[2], pad[5], V(pad[3], 0.016, pad[4]), rgb(228, 192, 48)))
	end

	-- 2) 북측(x 124..245, along=12..125): 시선유도봉·볼라드·상가 앞 포장마당·반사경·가로수·전주 --
	-- 95번지 앞 북측 차로 가장자리 주황 시선유도봉 5기 + 모서리 검은 볼라드 2기
	for i = 0, 4 do
		local al = 14.8 + i * 2.9
		cyl("OrangePost", al, -4.24, 0.21, 0.72, 0.09, ORANGE, Enum.Material.SmoothPlastic, true)
		flat(box("OrangeBase", al, -4.24, 0.24, V(0.22, 0.05, 0.22), ORANGE))
		for _, v in { 0.68, 0.82 } do
			flat(box("PostBand", al, -4.24, v, V(0.1, 0.06, 0.1), WHITE))
		end
	end
	for _, al in { 13.6, 15.8 } do
		cyl("CornerBollard", al, -4.95, 0.45, 0.82, 0.16, rgb(34, 36, 40), METAL, true)
		for _, v in { 1.04, 1.16 } do
			flat(box("BollardBand", al, -4.95, v, V(0.17, 0.05, 0.17), WHITE))
		end
	end

	-- 상가 앞 보도~건물 사이 포장 앞마당(top=0.08m: 건물 바닥·데크·계단을 묻지 않고 0.45m 보도와 단차 0.37m <= 0.45m)
	local APRON_TOP = 0.08
	local apronCol = rgb(146, 144, 140)
	for _, ap in
		{
			{ 43.2, 55.2, -12.02, -7.45 }, -- 105 깊은 주차 앞마당(벽 -12.07 회피)
			{ 56.2, 68.8, -8.44, -7.45 }, -- 107(벽 -8.48 회피)
			{ 69.6, 82.8, -7.70, -7.45 }, -- 109(WoodDeck -8.77..-7.75 회피)
			{ 84.0, 97.0, -10.88, -7.45 }, -- 113 깊은 앞마당(벽 -10.92 회피, LeftPorch top=0.14 위로 노출)
			{ 98.0, 111.2, -10.86, -7.45 }, -- 115 깊은 앞마당(벽 -10.90 회피)
			{ 111.4, 118.2, -7.90, -7.45 }, -- 119 좌측 앞마당(우측 SalonStep -7.95..-7.49 회피)
		}
	do
		box(
			"ShopApron",
			(ap[1] + ap[2]) / 2,
			(ap[3] + ap[4]) / 2,
			APRON_TOP,
			V(ap[2] - ap[1], 0.14, ap[4] - ap[3]),
			apronCol,
			CONCRETE,
			nil,
			true
		)
	end
	-- 105·113 앞마당 주차선
	for _, al in { 44.3, 47.0, 51.4, 54.1 } do
		flat(box("ApronLine", al, -9.8, APRON_TOP + 0.012, V(0.1, 0.012, 4.1), WHITE))
	end
	flat(box("ApronLine", 90.5, -8.1, APRON_TOP + 0.012, V(12.2, 0.012, 0.1), WHITE))

	-- 105/107 경계(드림파크 정문 건너편, along=54.4) 주황 지주 쌍둥이 볼록거울
	local mAlong, mAcross = 54.4, -5.05
	cyl("MirrorPole", mAlong, mAcross, 0.45, 2.85, 0.085, ORANGE, METAL, true)
	for k = 0, 3 do
		cyl("MirrorWrap", mAlong, mAcross, 0.7 + k * 0.48, 0.22, 0.095, WHITE, METAL, false)
	end
	for _, side in { -1, 1 } do
		local mx = mAlong + side * 0.42
		box("MirrorArm", mAlong + side * 0.21, mAcross, 3.12, V(0.42, 0.05, 0.05), ORANGE, METAL)
		local hood = box("MirrorHood", mx, mAcross + 0.08, 3.12, V(0.14, 0.68, 0.68), ORANGE, METAL)
		hood.Shape = Enum.PartType.Cylinder
		hood.CFrame = base
			* CFrame.new(V(mx, 3.12, mAcross + 0.08) * SPM)
			* CFrame.Angles(0, math.rad(90 + side * 22), 0)
		local lens = box(
			"MirrorLens",
			mx,
			mAcross + 0.14,
			3.12,
			V(0.04, 0.58, 0.58),
			rgb(186, 204, 214),
			METAL
		)
		lens.Shape = Enum.PartType.Cylinder
		lens.Reflectance = 0.45
		lens.CFrame = base
			* CFrame.new(V(mx, 3.12, mAcross + 0.14) * SPM)
			* CFrame.Angles(0, math.rad(90 + side * 22), 0)
	end

	-- 북측 가로수 + 화강석 수목보호틀(출입문·진입로 비움)
	local function treePit(along: number, across: number, kind: string, h: number, yaw: number)
		box("TreePitCurb", along, across, 0.47, V(1.36, 0.08, 1.36), rgb(156, 154, 150), CONCRETE)
		flat(
			box(
				"TreePitSoil",
				along,
				across,
				0.475,
				V(1.12, 0.05, 1.12),
				rgb(96, 80, 62),
				Enum.Material.Ground
			)
		)
		placeTree(kind, along, across, 0.45, h, yaw)
	end
	for i, al in { 42.8, 69.2, 83.4, 97.5, 111.2 } do
		treePit(
			al,
			-5.08,
			if i % 2 == 0 then "Tree_Ginkgo__2" else "Tree_Deciduous",
			5.8 + (i % 3) * 0.45,
			i * 1.4
		)
	end

	-- 북측 콘크리트 전신주 + 가로등 암(기존 Streetscape 전주가 8m 안에 없는 곳만 보강)
	local function hasPoleNear(al: number): boolean
		for _, px in existingPoleAlongs do
			if math.abs(px - al) < 8.0 then
				return true
			end
		end
		return false
	end
	for _, al in { 28.8, 55.6, 86.2, 118.4 } do
		if hasPoleNear(al) then
			continue
		end
		cyl("NorthUtilityPole", al, -4.92, 0.45, 8.2, 0.24, rgb(164, 162, 158), CONCRETE, true)
		box("PoleCrossArm", al, -4.92, 7.95, V(0.1, 0.1, 1.3), rgb(96, 100, 106), METAL)
		box("NorthLampArm", al, -4.12, 6.45, V(0.08, 0.08, 1.65), rgb(138, 144, 150), METAL)
		local lens = box("NorthLampLens", al, -3.45, 6.38, V(0.24, 0.06, 0.48), rgb(255, 240, 212))
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 152, 16, 2.0, rgb(255, 238, 206))
	end

	-- 북측 앞마당 주차 차량(출입문·보도 완전 회피)
	local function parkCar(
		kind: Vehicles.VehicleKind,
		seed: number,
		along: number,
		across: number,
		y: number,
		yawDeg: number
	)
		local cf = base
			* CFrame.new(V(along, y, across) * SPM)
			* CFrame.Angles(0, math.rad(yawDeg), 0)
		Vehicles.parkedVehicle(kind, seed, cf, out, 3)
	end
	parkCar("compact", 401, 45.8, -9.65, APRON_TOP, 0) -- 105 좌측 주차칸(벽·보도·출입문 49.95 회피)
	parkCar("compact_box", 402, 52.6, -9.65, APRON_TOP, 180) -- 105 우측 주차칸
	parkCar("sedan", 403, 93.8, -9.15, APRON_TOP, -90) -- 113 우측 앞마당(좌측 데크·출입문 90.26 회피)
	parkCar("compact", 404, 107.6, -9.15, APRON_TOP, 90) -- 115 우측 앞마당

	-- 3) 남측 화성드림파크 정문 동측(along=63.2..125.0): 계단형 석축 옹벽 + 흰 울타리 + 녹지 + 소품 --
	local WALL_ACROSS = 7.95
	local SEGMENTS = 10
	local a0, a1 = 63.2, 124.8
	local segLen = (a1 - a0) / SEGMENTS
	for i = 0, SEGMENTS - 1 do
		local sa = a0 + i * segLen
		local sb = sa + segLen
		local sm = (sa + sb) / 2
		local topH = wallTopAt(sm)
		-- 거친 갈회색 조적 옹벽 본체 + 상단 화강석 두겁돌 + 세로 신축줄눈
		box(
			"RetainingWall",
			sm,
			WALL_ACROSS,
			topH,
			V(segLen + 0.04, topH + 0.1, 0.48),
			STONE_WALL,
			Enum.Material.Slate,
			nil,
			true
		)
		box(
			"WallCoping",
			sm,
			WALL_ACROSS,
			topH + 0.08,
			V(segLen + 0.08, 0.1, 0.58),
			COPING,
			CONCRETE,
			nil,
			true
		)
		-- 석축 가로 줄눈(3~5단) + 배수 구멍
		local courses = math.max(2, math.floor(topH / 0.46))
		for c = 1, courses - 1 do
			box(
				"WallCourse",
				sm,
				WALL_ACROSS - 0.245,
				c * (topH / courses),
				V(segLen - 0.08, 0.025, 0.018),
				rgb(74, 68, 62)
			)
		end
		if i > 0 then
			box(
				"WallJoint",
				sa,
				WALL_ACROSS - 0.245,
				topH - 0.04,
				V(0.035, topH - 0.12, 0.02),
				rgb(66, 62, 58)
			)
		end
		if topH > 1.25 then
			local weep =
				box("WeepHole", sm, WALL_ACROSS - 0.25, 0.76, V(0.06, 0.1, 0.1), rgb(44, 42, 42))
			weep.Shape = Enum.PartType.Cylinder
			weep.CFrame = base
				* CFrame.new(V(sm, 0.72, WALL_ACROSS - 0.25) * SPM)
				* CFrame.Angles(0, math.pi / 2, 0)
		end
	end
	-- 강남8길 모서리 꺾임 옹벽(along=124.8, across=8.0..14.4)
	local cornerTop = wallTopAt(124.8)
	box(
		"RetainingCorner",
		124.8,
		11.2,
		cornerTop,
		V(0.48, cornerTop + 0.1, 6.4),
		STONE_WALL,
		Enum.Material.Slate,
		nil,
		true
	)
	box(
		"CornerCoping",
		124.8,
		11.2,
		cornerTop + 0.08,
		V(0.58, 0.1, 6.5),
		COPING,
		CONCRETE,
		nil,
		true
	)

	-- 흰 철제 울타리 연장(DreamParkGate 23칸 끝 along=116.7 ~ 124.8 + 강남8길 꺾임 2칸, 용접 복제)
	local fPieces: { BasePart } = {}
	local PANEL = 2.4
	local function fw(size: Vector3, pos: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size * SPM
		p.Position = pos * SPM
		p.Parent = out
		table.insert(fPieces, p)
	end
	fw(V(PANEL, 0.05, 0.05), V(0, 0.85, 0))
	fw(V(PANEL, 0.05, 0.05), V(0, 0.2, 0))
	fw(V(0.1, 1.15, 0.1), V(-PANEL / 2, 0.57, 0))
	for i = 1, 13 do
		fw(V(0.035, 0.95, 0.035), V(-PANEL / 2 + i * PANEL / 14, 0.55, 0))
	end
	local fenceMesh, fenceCenter = Dress.weld(fPieces, "WhiteFenceExt", {
		color = rgb(236, 236, 230),
		material = METAL,
	})
	for _, al in { 119.05, 121.45, 123.6 } do
		local cl = fenceMesh:Clone()
		cl.CFrame = base * CFrame.new(V(al, wallTopAt(al) + 0.07, WALL_ACROSS) * SPM) * fenceCenter
		cl.Parent = out
	end
	for _, ac in { 9.2, 11.6 } do
		local cl = fenceMesh:Clone()
		cl.CFrame = base
			* CFrame.new(V(124.8, cornerTop + 0.07, ac) * SPM)
			* CFrame.Angles(0, math.pi / 2, 0)
			* fenceCenter
		cl.Parent = out
	end
	fenceMesh:Destroy()

	-- 옹벽 뒤 흙 둔덕(yard_027: along 105.4..124.0, across 7.9..15.9 는 침범하지 않게 63.5..105.0 만)
	for i = 0, 5 do
		local ea = 63.6 + i * 6.9
		local eb = ea + 6.9
		local em = (ea + eb) / 2
		local et = wallTopAt(em) - 0.1
		box(
			"BermSoil",
			em,
			9.4,
			et,
			V(7.0, et + 0.1, 2.5),
			rgb(92, 112, 54),
			Enum.Material.Grass,
			nil,
			true
		)
	end
	-- 옹벽 위 5월 신록 관목·개나리 잎 덩이 + 배후 소나무·활엽수
	local rng = Random.new(408)
	local shrubCols = { rgb(68, 108, 48), rgb(84, 122, 54), rgb(62, 98, 44), rgb(176, 178, 56) }
	for al = 65.5, 123.5, 2.8 do
		local topH = wallTopAt(al)
		local ac = WALL_ACROSS + 0.72 + rng:NextNumber(-0.15, 0.25)
		local sz = rng:NextNumber(1.05, 1.75)
		local bush = box(
			"WallShrub",
			al,
			ac,
			topH + sz * 0.58,
			V(sz * 1.15, sz * 0.85, sz),
			shrubCols[(math.floor(al) % #shrubCols) + 1],
			Enum.Material.LeafyGrass,
			nil,
			false
		)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Scale = V(1.25, 1.1, 1.2)
		m.Parent = bush
	end
	for i, t in
		{
			{ 71.5, 9.8, "Tree_Pine", 8.4 },
			{ 83.5, 9.9, "Tree_Deciduous", 7.2 },
			{ 95.5, 9.8, "Tree_Pine", 8.8 },
			{ 103.5, 9.8, "Tree_Deciduous__2", 6.8 },
			{ 114.5, 8.9, "Tree_Pine", 7.6 },
			{ 122.0, 8.9, "Tree_Deciduous", 6.6 },
		} :: { any }
	do
		local al, ac, kind, h = t[1] :: number, t[2] :: number, t[3] :: string, t[4] :: number
		placeTree(kind, al, ac, wallTopAt(al) - 0.12, h, i * 1.3)
	end

	-- 남측 보도 가로수·주정차금지 표지·모서리 가로등·안전고깔·평행주차 차량
	for i, al in { 79.0, 93.5, 109.5, 120.2 } do
		treePit(
			al,
			5.12,
			if i % 2 == 0 then "Tree_Ginkgo__2" else "Tree_Deciduous",
			5.6 + (i % 2) * 0.6,
			i * 1.8
		)
	end
	-- 주정차금지 표지판(along=114.2, 남측 보도)
	cyl("NoParkPole", 114.2, 5.02, 0.45, 2.55, 0.07, rgb(138, 142, 148), METAL, true)
	local signFace = face(114.2, 5.02, math.pi)
	Dress.sign(signFace, 0, 2.75, 0.06, 0.62, 0.62, rgb(28, 86, 168), {
		{
			text = "주정차\n금지",
			color = WHITE,
			sy = 0.68,
			stroke = rgb(206, 38, 42),
			thick = 0.03,
		},
	}, { lit = false })
	-- 남동 모서리 가로등(along=121.2, SouthLane 남측 보도 0.45m 위)
	cyl("CornerLampPole", 121.2, 5.05, 0.45, 6.2, 0.14, rgb(66, 72, 78), METAL, true)
	box("CornerLampArm", 121.2, 4.3, 6.55, V(0.08, 0.08, 1.5), rgb(66, 72, 78), METAL)
	local cLens = box("CornerLampLens", 121.2, 3.65, 6.48, V(0.24, 0.06, 0.48), rgb(255, 240, 212))
	Geometry.nightLight(cLens, Enum.NormalId.Bottom, 152, 16, 2.0, rgb(255, 238, 206))
	-- 남측 연석 주황 러버콘 3기(하단 베이스 + 상단 2단 반사띠)
	for _, al in { 107.0, 112.5, 117.5 } do
		box("CurbConeBase", al, 4.85, 0.49, V(0.32, 0.04, 0.32), rgb(38, 40, 44))
		cyl("CurbConeLow", al, 4.85, 0.49, 0.36, 0.22, ORANGE, Enum.Material.SmoothPlastic, false)
		cyl("CurbConeBand", al, 4.85, 0.85, 0.14, 0.16, WHITE, Enum.Material.SmoothPlastic, false)
		cyl("CurbConeTop", al, 4.85, 0.99, 0.14, 0.11, ORANGE, Enum.Material.SmoothPlastic, false)
	end
	-- 남측 연석 평행주차 차량 3대(동쪽 진행 방향 yaw=-90, 드림파크 정문·강남8길 횡단보도 비침범)
	parkCar("sedan", 501, 69.0, 3.42, 0.2, -90)
	parkCar("suv", 502, 77.2, 3.42, 0.2, -90)
	parkCar("sedan", 503, 103.0, 3.42, 0.2, -90)

	return removed + 1
end
