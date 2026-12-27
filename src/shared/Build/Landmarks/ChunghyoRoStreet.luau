--!strict
-- 충효로 외곽 대로·지선 가로경관 생활·디테일 (BACKLOG H7).
-- 근거:
--   * 로컬 PAIRS/ChunghyoRo__충효로_{4421..4468}.jpg 20장 전수 확인
--   * 네이버 거리뷰 24장 (2026-12-27 열람):
--     K3lCastjvx·yft87tuAMz·hyrDV0TqZz·P6JbzmUZrW·Xodpb8fRTw·oYPthpxX52·8BLOLYXAMy·
--     WCJywYz96b·u9Mb8M-zUC·PXRwM01Dbe·7DZPJmDCKB·QWdxzGYupe·9qhihkZ5-d·r_R1zJwuWP·
--     hcoN0LIqdl·vW9xCuHCOr·DAb-qVTGfw·mu4VbuNvOy·7teMeLb6he·XkJKeQyR-I·yofagB7jdq·
--     1dfvPtO3BJ·aQwxfIDcMD.
--
-- 설계 계약:
--   1. Landmarks/init.luau 의 STREETS 규약 `function(district: Instance): number` (> 0) 준수, 완전 멱등.
--   2. 충효로 실존 보도·연석은 100% 보존하고(CHR_ESE 중구간만 실측 적갈색 보도블록 톤 정합),
--      모든 교차로(>= 10.5m) 및 횡단보도는 Claude H8 전담으로 일절 미접촉.
--   3. 정비소 베이(4430 ServiceBay, 4424 TireBay)·실내 상가 출입문(4459·4450·4447·4428·4429·4421)·
--      모든 보도·VacantLots 필지·건물 외곽과 0건 충돌.
--   4. 반복 중앙 무단횡단 금지대·보행자 안전휀스·경계 난간은 Dress.weld(Color3 color)로 경량화,
--      식생은 MeshTemplates.placeShrub / place 전용(원시 잔디·구형 관목 0건),
--      차량은 Vehicles.hasMesh + Vehicles.parkedVehicle(보도 밖 앞마당 전용),
--      전주/가로등은 Streetscape + StreetLights 전구간 중복 검사 + 6인자 Geometry.nightLight.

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
local PAVEMENT = Enum.Material.Pavement
local GRANITE = Enum.Material.Granite
local SMOOTH = Enum.Material.SmoothPlastic

local ROAD_TOP = 0.18 -- RoadNet 아스팔트 윗면(m)
local WALK_TOP = 0.33 -- Streetscape 충효로 보도 윗면(m)
local PAINT_TOP = 0.206 -- RoadNet 차선(0.192m) 위 비간섭 페인트 윗면(m)
local APRON_TOP = 0.14 -- 보도 바깥 앞마당 포장 윗면(m, 건물 문턱·VacantLots 정합, 보도 단차 0.19m <= 0.45m)

local COLORS = {
	apronConc = rgb(156, 154, 148),
	apronDark = rgb(140, 140, 138),
	apronPaver = rgb(146, 126, 114),
	apronStone = rgb(164, 160, 152),
	eseWalk = rgb(138, 102, 92),
	curb = rgb(172, 170, 164),
	redCurb = rgb(166, 46, 42),
	white = rgb(242, 242, 238),
	yellow = rgb(232, 186, 40),
	ink = rgb(34, 36, 40),
	medianPost = rgb(44, 46, 52),
	guardSteel = rgb(72, 76, 84),
	galv = rgb(164, 168, 174),
	pole = rgb(162, 164, 160),
	signBlue = rgb(22, 74, 148),
	signGreen = rgb(38, 92, 62),
	signRed = rgb(198, 42, 42),
	bikeBlue = rgb(68, 148, 214),
	bikeTint = rgb(94, 158, 206),
	hydrantRed = rgb(196, 38, 38),
	transOlive = rgb(92, 102, 86),
	soil = rgb(86, 70, 52),
	brickPlanter = rgb(126, 76, 62),
	potTerra = rgb(164, 94, 68),
	potDark = rgb(62, 64, 68),
	potGrey = rgb(142, 144, 140),
	coneOrange = rgb(228, 76, 34),
	tireBlack = rgb(30, 32, 36),
	grate = rgb(56, 58, 62),
	iron = rgb(72, 74, 78),
	benchWood = rgb(142, 96, 60),
	warmLight = rgb(255, 236, 198),
}

type PolySeg = {
	a: Vector3,
	b: Vector3,
	dir: Vector3,
	right: Vector3,
	len: number,
	s0: number,
	s1: number,
}

type PolyRoad = {
	name: string,
	width: number,
	half: number,
	walk: number,
	outer: number,
	len: number,
	segs: { PolySeg },
}

local function buildPoly(name: string, width: number, walk: number, pts: { { number } }): PolyRoad
	local segs: { PolySeg } = {}
	local cum = 0.0
	for i = 1, #pts - 1 do
		local a = V(pts[i][1], 0, pts[i][2])
		local b = V(pts[i + 1][1], 0, pts[i + 1][2])
		local d = b - a
		local len = d.Magnitude
		local dir = d / len
		local right = V(-dir.Z, 0, dir.X) -- Streetscape/Util.right 동일(+R)
		table.insert(segs, {
			a = a,
			b = b,
			dir = dir,
			right = right,
			len = len,
			s0 = cum,
			s1 = cum + len,
		})
		cum += len
	end
	return {
		name = name,
		width = width,
		half = width * 0.5,
		walk = walk,
		outer = width * 0.5 + walk,
		len = cum,
		segs = segs,
	}
end

-- Data/RoadNetwork.luau 실측 충효로 4개 핵심 구간
local CHR_SOUTH = buildPoly("CHR_SOUTH", 20.0, 5.0, {
	{ 408.15, 93.65 },
	{ 411.65, 79.90 },
	{ 442.72, 6.09 },
	{ 452.60, -28.60 },
	{ 457.60, -92.65 },
	{ 454.17, -115.30 },
})
local CHR_NORTH = buildPoly("CHR_NORTH", 20.0, 5.0, {
	{ 454.17, -115.30 },
	{ 452.70, -142.00 },
	{ 438.68, -263.28 },
})
local CHR_ESE = buildPoly("CHR_ESE", 9.5, 2.8, {
	{ 408.15, 93.65 },
	{ 468.45, 115.79 },
	{ 523.56, 138.32 },
})
local CHR_ALLEY = buildPoly("CHR_ALLEY", 5.5, 1.25, {
	{ 407.28, -62.45 },
	{ 454.54, -67.98 },
})

-- 모든 교차로 중심(반경 10.5m 이내 도로·보도 시설물 배치·수정 금지, Claude H8 보호)
local JUNCTIONS: { Vector3 } = {
	V(408.15, 0, 93.65), -- 충효로/강남1길/강남9길/CHR_ESE 남단 사거리
	V(441.17, 0, 9.77), -- 강남14길 횡단 골목 T교차로
	V(454.54, 0, -67.98), -- 충효로 4447 북측 골목(CHR_ALLEY) T교차로
	V(407.28, 0, -62.45), -- CHR_ALLEY 서단 강남1길 교차로
	V(454.17, 0, -115.30), -- 충효로/강남5길/강남14길 중앙 사거리
	V(450.48, 0, -161.17), -- 북측 서편 이면골목 T교차로
	V(438.68, 0, -263.28), -- 북단 경계(강남2길 접속)
	V(453.09, 0, 110.15), -- CHR_ESE / 강남10길 T교차로
	V(456.00, 0, 111.22), -- CHR_ESE / 강남14길 T교차로
	V(523.56, 0, 138.32), -- CHR_ESE 동단 삼거리
}

local function nearAnyJunction(posM: Vector3, minDist: number): boolean
	local m2 = minDist * minDist
	for _, j in JUNCTIONS do
		local dx, dz = posM.X - j.X, posM.Z - j.Z
		if dx * dx + dz * dz < m2 then
			return true
		end
	end
	return false
end

local function samplePoly(road: PolyRoad, s: number): (Vector3, Vector3, Vector3)
	local clamped = math.clamp(s, 0, road.len)
	for _, seg in road.segs do
		if clamped <= seg.s1 + 1e-4 then
			local localS = math.clamp(clamped - seg.s0, 0, seg.len)
			return seg.a + seg.dir * localS, seg.dir, seg.right
		end
	end
	local last = road.segs[#road.segs]
	return last.b, last.dir, last.right
end

local function polyPoint(
	road: PolyRoad,
	s: number,
	lat: number,
	y: number
): (Vector3, Vector3, Vector3)
	local base, dir, right = samplePoly(road, s)
	local p = base + right * lat
	return V(p.X, y, p.Z), dir, right
end

local function projectPoly(road: PolyRoad, posM: Vector3): (number, number, number)
	local bestDist, bestS, bestLat = math.huge, 0, 0
	for _, seg in road.segs do
		local relX, relZ = posM.X - seg.a.X, posM.Z - seg.a.Z
		local t = math.clamp((relX * seg.dir.X + relZ * seg.dir.Z) / seg.len, 0, 1)
		local cx = seg.a.X + seg.dir.X * (t * seg.len)
		local cz = seg.a.Z + seg.dir.Z * (t * seg.len)
		local dx, dz = posM.X - cx, posM.Z - cz
		local d = math.sqrt(dx * dx + dz * dz)
		if d < bestDist then
			bestDist = d
			bestS = seg.s0 + t * seg.len
			bestLat = dx * seg.right.X + dz * seg.right.Z
		end
	end
	return bestDist, bestS, bestLat
end

local function dirYaw(dir: Vector3): number
	return math.atan2(dir.X, dir.Z)
end

return function(district: Instance): number
	local existing = district:FindFirstChild("ChunghyoRoStreet")
	if existing then
		existing:Destroy()
	end

	local out = Instance.new("Folder")
	out.Name = "ChunghyoRoStreet"
	out.Parent = district

	local parts = 0
	local cars = 0
	local shrubs = 0
	local trees = 0
	local recolored = 0

	local function addBox(
		name: string,
		role: string,
		sizeM: Vector3,
		posM: Vector3,
		yawRad: number,
		color: Color3,
		mat: Enum.Material?,
		collide: boolean?,
		shadow: boolean?,
		variant: string?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = collide == true
		p.CanTouch = false
		p.CanQuery = collide == true
		p.CastShadow = shadow == true
		p.Size = sizeM * SPM
		p.CFrame = CFrame.new(posM * SPM) * CFrame.Angles(0, yawRad, 0)
		p.Color = color
		p.Material = mat or CONCRETE
		if variant then
			p.MaterialVariant = variant
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p:SetAttribute("Role", role)
		p.Parent = out
		parts += 1
		return p
	end

	-- 세운 원기둥: Roblox Cylinder 축 = 로컬 X → Size = (height, dia, dia) + Angles(0, 0, pi/2)
	local function addUprightCyl(
		name: string,
		role: string,
		diaM: number,
		heightM: number,
		basePosM: Vector3,
		color: Color3,
		mat: Enum.Material,
		collide: boolean?
	): Part
		local center = V(basePosM.X, basePosM.Y + heightM * 0.5, basePosM.Z)
		local p = addBox(
			name,
			role,
			V(heightM, diaM, diaM),
			center,
			0,
			color,
			mat,
			collide,
			heightM > 0.6
		)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(center * SPM) * CFrame.Angles(0, 0, math.pi / 2)
		return p
	end

	local function placeShrub(
		posM: Vector3,
		sizeM: Vector3,
		yawRad: number,
		kind: MeshTemplates.ShrubKind,
		color: Color3,
		name: string
	)
		local placed, added = MeshTemplates.placeShrub(out, {
			positionM = posM,
			sizeM = sizeM,
			yawRad = yawRad,
			kind = kind,
			color = color,
			role = "ChunghyoShrub",
			name = name,
			canCollide = false,
			castShadow = false,
		})
		if placed and added > 0 then
			parts += added
			shrubs += 1
		end
	end

	local function placePot(
		posM: Vector3,
		scale: number,
		potCol: Color3,
		kind: MeshTemplates.ShrubKind,
		tint: Color3?,
		yawRad: number
	)
		local pw, ph = 0.42 * scale, 0.36 * scale
		addBox(
			"ShopPot",
			"StreetPot",
			V(pw, ph, pw),
			V(posM.X, posM.Y + ph * 0.5, posM.Z),
			yawRad,
			potCol,
			CONCRETE,
			false,
			false
		)
		placeShrub(
			V(posM.X, posM.Y + ph - 0.02, posM.Z),
			V(0.54 * scale, 0.62 * scale, 0.54 * scale),
			yawRad + posM.X * 0.7,
			kind,
			tint or rgb(68, 116, 52),
			"ShopPotPlant"
		)
	end

	local function placeCone(posM: Vector3)
		addBox(
			"ConeBase",
			"TrafficCone",
			V(0.32, 0.04, 0.32),
			V(posM.X, posM.Y + 0.02, posM.Z),
			0,
			COLORS.coneOrange,
			SMOOTH,
			false,
			false
		)
		addUprightCyl(
			"ConeBody",
			"TrafficCone",
			0.18,
			0.58,
			V(posM.X, posM.Y + 0.04, posM.Z),
			COLORS.coneOrange,
			SMOOTH,
			false
		)
		addUprightCyl(
			"ConeBand",
			"TrafficCone",
			0.19,
			0.10,
			V(posM.X, posM.Y + 0.36, posM.Z),
			COLORS.white,
			SMOOTH,
			false
		)
	end

	local function addSignFace(posM: Vector3, faceDir: Vector3): Dress.Face
		return {
			cf = CFrame.new(posM * SPM) * CFrame.Angles(0, dirYaw(faceDir), 0),
			width = 1.0,
			parent = out,
		}
	end

	-- 0) 전구간 기존 가로시설물 스캔(Streetscape + StreetLights 중복 방지) & CHR_ESE 중구간 적갈색 보도 톤 정합 --
	local existingPoles: { Vector3 } = {}
	local existingTrees: { Vector3 } = {}
	local existingVergeObs: { Vector3 } = {}
	local streetscape = district:FindFirstChild("Streetscape")
	local streetLights = district:FindFirstChild("StreetLights")

	for _, desc in district:GetDescendants() do
		if not desc:IsA("BasePart") or desc:IsDescendantOf(out) then
			continue
		end
		local posM = desc.Position / SPM
		if posM.X < 382 or posM.X > 536 or posM.Z < -268 or posM.Z > 156 then
			continue
		end
		local nm = desc.Name
		local parent = desc.Parent
		local owner = if parent then parent.Name else ""
		local inStreetOrLight = (streetscape ~= nil and desc:IsDescendantOf(streetscape))
			or (streetLights ~= nil and desc:IsDescendantOf(streetLights))

		if inStreetOrLight then
			if
				string.find(nm, "UtilityPole")
				or string.find(nm, "SteelLamp")
				or string.find(nm, "StreetLight")
				or string.find(nm, "LampPost")
				or string.find(nm, "SignalPole")
			then
				table.insert(existingPoles, posM)
				table.insert(existingVergeObs, posM)
			elseif
				string.find(nm, "TreePit")
				or string.find(nm, "TreeGrate")
				or string.find(nm, "Trunk")
				or string.find(nm, "Shelter")
				or string.find(nm, "BusStop")
				or string.find(nm, "Signal")
				or string.find(nm, "Hydrant")
				or string.find(nm, "SignPost")
			then
				table.insert(existingVergeObs, posM)
				if
					string.find(nm, "TreePit")
					or string.find(nm, "TreeGrate")
					or string.find(nm, "Trunk")
				then
					table.insert(existingTrees, posM)
				end
			end

			-- CHR_ESE(4428..4422 / 4429..4421) 실존 보도는 유지하되 실측 적갈색 인터로킹 보도블록 톤 정합(교차로 >= 10.5m 밖만)
			if
				nm == "Sidewalk"
				and string.find(owner, "충효로", 1, true) ~= nil
				and desc.Material == PAVEMENT
				and not desc:GetAttribute("Band")
				and not nearAnyJunction(posM, 10.5)
			then
				local dEse, sEse, latEse = projectPoly(CHR_ESE, posM)
				if dEse <= 8.2 and math.abs(latEse) >= 4.6 and sEse >= 14.0 and sEse <= 112.5 then
					desc.Color = COLORS.eseWalk
					desc.MaterialVariant = "RoPavingBlock"
					recolored += 1
				end
			end
		end
	end

	local function hasNearby(list: { Vector3 }, posM: Vector3, minDist: number): boolean
		local m2 = minDist * minDist
		for _, pt in list do
			local dx, dz = posM.X - pt.X, posM.Z - pt.Z
			if dx * dx + dz * dz < m2 then
				return true
			end
		end
		return false
	end

	-- 1) 충효로 4차로 대로 중앙 무단횡단 금지대(Dress.weld, 교차로 >= 12m 밖 중앙선) -------------------------
	-- 근거: PAIRS 4440·4450·4452, chr_rv_north(yft87, Xodpb, oYPth, 8BLOL), chr_rv_south(u9Mb8, 7DZPJ)
	do
		local PANEL_LEN = 3.0
		local darkPieces: { BasePart } = {}
		local bandPieces: { BasePart } = {}
		local function mkPiece(
			target: { BasePart },
			sz: Vector3,
			loc: Vector3,
			col: Color3,
			mat: Enum.Material
		)
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = true
			p.CanTouch = false
			p.Size = sz * SPM
			p.CFrame = CFrame.new(loc * SPM)
			p.Color = col
			p.Material = mat
			p.Parent = out
			table.insert(target, p)
		end
		-- 로컬 Z = 도로 진행 방향, Y = 0 바닥(ROAD_TOP 기준)
		for _, pz in { -1.0, 0.0, 1.0 } do
			mkPiece(darkPieces, V(0.08, 0.90, 0.08), V(0, 0.45, pz), COLORS.medianPost, METAL)
			mkPiece(bandPieces, V(0.095, 0.14, 0.095), V(0, 0.72, pz), COLORS.yellow, SMOOTH)
		end
		mkPiece(
			darkPieces,
			V(0.05, 0.06, PANEL_LEN - 0.12),
			V(0, 0.48, 0),
			COLORS.medianPost,
			METAL
		)
		mkPiece(
			darkPieces,
			V(0.05, 0.06, PANEL_LEN - 0.12),
			V(0, 0.84, 0),
			COLORS.medianPost,
			METAL
		)

		local darkLook: Dress.Look = { color = COLORS.medianPost, material = METAL }
		local bandLook: Dress.Look = { color = COLORS.yellow, material = SMOOTH }
		local okDark, darkProto, darkOff = pcall(Dress.weld, darkPieces, "MedianBarrier", darkLook)
		local okBand, bandProto, bandOff =
			pcall(Dress.weld, bandPieces, "MedianReflector", bandLook)

		local medianRuns: { { road: PolyRoad, s0: number, s1: number } } = {
			{ road = CHR_NORTH, s0 = 18.0, s1 = 33.0 },
			{ road = CHR_NORTH, s0 = 58.0, s1 = 133.0 },
			{ road = CHR_SOUTH, s0 = 22.0, s1 = 76.0 },
			{ road = CHR_SOUTH, s0 = 104.0, s1 = 155.0 },
			{ road = CHR_SOUTH, s0 = 180.0, s1 = 201.0 },
		}
		if okDark and darkProto and okBand and bandProto then
			darkProto:SetAttribute("Role", "MedianBarrier")
			darkProto.CanCollide = true
			darkProto.CastShadow = true
			bandProto:SetAttribute("Role", "MedianBarrier")
			bandProto.CanCollide = false
			bandProto.CastShadow = false
			for _, run in medianRuns do
				local s = run.s0 + PANEL_LEN * 0.5
				while s + PANEL_LEN * 0.5 <= run.s1 + 0.1 do
					local pos, dir = polyPoint(run.road, s, 0, ROAD_TOP)
					if not nearAnyJunction(pos, 12.0) then
						local cf = CFrame.new(pos * SPM) * CFrame.Angles(0, dirYaw(dir), 0)
						local c1 = darkProto:Clone()
						c1.CFrame = cf * darkOff
						c1.Parent = out
						local c2 = bandProto:Clone()
						c2.CFrame = cf * bandOff
						c2.Parent = out
						parts += 2
					end
					s += PANEL_LEN
				end
			end
			darkProto:Destroy()
			bandProto:Destroy()
		else
			for _, p in darkPieces do
				if p.Parent then
					p:Destroy()
				end
			end
			for _, p in bandPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end
	end

	-- 2) 북측 동편 자전거 우선도로 파란 노면 표시(4462..4468, K3lCastjvx:175·hyrDV0TqZz:355 실측)
	--    + CHR_ESE 횡단보도 예고 다이아몬드(◇, chr_rv_ese 실측) + 4445 적색 주정차금지 연석·소화전 --------
	do
		-- CHR_NORTH 동측 가장자리(lat=+8.75..+9.75) 파란 경계선·자전거 구간 띠
		for _, span in { { 18.0, 62.0 }, { 68.0, 114.0 }, { 120.0, 134.0 } } do
			local s = span[1]
			while s < span[2] - 0.5 do
				local segLen = math.min(8.0, span[2] - s)
				local midS = s + segLen * 0.5
				local pLine, dir = polyPoint(CHR_NORTH, midS, 8.65, PAINT_TOP)
				local pStrip = polyPoint(CHR_NORTH, midS, 9.20, PAINT_TOP - 0.002)
				if not nearAnyJunction(pLine, 12.0) then
					addBox(
						"BikeLaneLine",
						"StreetPaint",
						V(0.14, 0.008, segLen - 0.1),
						pLine,
						dirYaw(dir),
						COLORS.bikeBlue,
						CONCRETE,
						false,
						false
					)
					local tint = addBox(
						"BikeLaneTint",
						"StreetPaint",
						V(0.95, 0.006, segLen - 0.1),
						pStrip,
						dirYaw(dir),
						COLORS.bikeTint,
						CONCRETE,
						false,
						false
					)
					tint.Transparency = 0.55
				end
				s += segLen
			end
		end

		-- CHR_ESE 중블록 백색 횡단보도 예고표시 다이아몬드(◇, 교차로 >= 14m 밖)
		for _, dm in
			{
				{ s = 23.0, lat = -2.2 },
				{ s = 72.5, lat = -2.2 },
				{ s = 92.0, lat = 2.2 },
				{ s = 102.5, lat = -2.2 },
			}
		do
			local center, dir, right = polyPoint(CHR_ESE, dm.s, dm.lat, PAINT_TOP)
			if not nearAnyJunction(center, 14.0) then
				local yaw = dirYaw(dir)
				local dLen = 1.65
				for _, sx in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local off = right * (sx * 0.36) + dir * (sz * 0.72)
						local ang = yaw + (sx * sz) * math.rad(26)
						addBox(
							"CrosswalkDiamond",
							"StreetPaint",
							V(0.16, 0.008, dLen),
							center + off,
							ang,
							COLORS.white,
							CONCRETE,
							false,
							false
						)
					end
				end
			end
		end

		-- 충효로 4445 전면 적색 주정차금지 연석 도색 + 붉은 주철 소화전(PAIRS 4445 좌측 실측!)
		for s = 112.0, 134.5, 4.5 do
			local segLen = math.min(4.45, 136.5 - s)
			local pos, dir = polyPoint(CHR_SOUTH, s + segLen * 0.5, -10.10, WALK_TOP + 0.012)
			addBox(
				"RedNoParkCurb",
				"CurbPaint",
				V(0.22, 0.014, segLen),
				pos,
				dirYaw(dir),
				COLORS.redCurb,
				CONCRETE,
				false,
				false
			)
		end
		local hydPos = polyPoint(CHR_SOUTH, 123.5, -11.20, WALK_TOP)
		if not hasNearby(existingVergeObs, hydPos, 2.0) then
			addUprightCyl(
				"HydrantBase",
				"FireHydrant",
				0.26,
				0.10,
				hydPos,
				COLORS.hydrantRed,
				METAL,
				true
			)
			addUprightCyl(
				"HydrantBody",
				"FireHydrant",
				0.20,
				0.64,
				hydPos + V(0, 0.10, 0),
				COLORS.hydrantRed,
				METAL,
				true
			)
			addUprightCyl(
				"HydrantCap",
				"FireHydrant",
				0.24,
				0.12,
				hydPos + V(0, 0.74, 0),
				COLORS.hydrantRed,
				METAL,
				false
			)
			table.insert(existingVergeObs, hydPos)
		end
	end

	-- 3) 충효로 대형 파란 편지식 도로안내표지 문형 지주(Xodpb8fRTw:175 실측) + 도로명판·교통표지 ----------
	do
		-- 3a. CHR_SOUTH s=191.5m 서측 보도(lat=-11.2m, 강남5길 5 앞) → 남행 운전자(+dir 북향 판독!)
		local gPos, gDir, gRight = polyPoint(CHR_SOUTH, 191.5, -11.2, WALK_TOP)
		if not nearAnyJunction(gPos, 15.0) and not hasNearby(existingVergeObs, gPos, 2.2) then
			local yaw = dirYaw(gDir)
			addUprightCyl("GantryPole", "RoadGantry", 0.30, 6.20, gPos, COLORS.galv, METAL, true)
			addUprightCyl("GantryBase", "RoadGantry", 0.56, 0.18, gPos, COLORS.curb, CONCRETE, true)
			-- 동쪽(+gRight) 차로 위로 5.4m 뻗는 캔티레버 가로 트러스(상·하 2단)
			for _, ay in { 5.05, 5.75 } do
				local armCenter = gPos + V(0, ay, 0) + gRight * 2.75
				addBox(
					"GantryArm",
					"RoadGantry",
					V(5.50, 0.14, 0.14),
					armCenter,
					yaw,
					COLORS.galv,
					METAL,
					false,
					true
				)
			end
			-- 주 파란 도로안내판(4.0 x 1.32m, 북쪽(+gDir) 남행 차량 정면 판독!)
			local boardCenter = gPos + gRight * 3.35
			local gf = addSignFace(boardCenter, gDir)
			Dress.sign(gf, 0, 5.38, 0.14, 4.05, 1.32, COLORS.signBlue, {
				{
					text = "←  충 효 로   |   강남1길  →",
					color = COLORS.white,
					y = 0.34,
					sy = 0.42,
					thick = 0.025,
				},
				{
					text = "Chunghyo-ro      Gangnam 1-gil",
					color = COLORS.white,
					y = 0.66,
					sy = 0.22,
				},
				{
					text = "150m",
					color = COLORS.white,
					y = 0.87,
					sy = 0.18,
				},
			}, { lit = false })
			-- 상단 소형 녹색 보조판 + 상부 트러스 연결 수직 브래킷 스트럿 2개
			for _, du in { -0.70, 0.70 } do
				Dress.box(gf, "GantrySubPost", -0.55 + du, 6.08, 0.04, 0.08, 0.72, 0.12, {
					color = COLORS.galv,
					material = METAL,
				})
			end
			Dress.sign(gf, -0.55, 6.32, 0.14, 2.30, 0.44, COLORS.signGreen, {
				{
					text = "청송 · 주왕산국립공원",
					color = COLORS.white,
					sy = 0.62,
					thick = 0.018,
				},
			}, { lit = false })
			parts += 4
			table.insert(existingVergeObs, gPos)
			table.insert(existingPoles, gPos)
		end

		-- 3b. 파란 '충효로 / Chunghyo-ro' 도로명표지판 3개(도로를 가로질러 마주보는 방향!)
		local nameSigns: { { road: PolyRoad, s: number, lat: number, faceSign: number } } = {
			{ road = CHR_NORTH, s = 82.0, lat = 10.9, faceSign = -1 }, -- 동측 보도 → 서쪽(-right) 판독
			{ road = CHR_SOUTH, s = 68.0, lat = -10.9, faceSign = 1 }, -- 서측 보도 → 동쪽(+right) 판독
			{ road = CHR_ESE, s = 76.5, lat = 5.30, faceSign = -1 }, -- 남측 보도 → 북쪽(-right) 판독(chr_rv_ese:2)
		}
		for idx, ns in nameSigns do
			local sp, _, sr = polyPoint(ns.road, ns.s, ns.lat, WALK_TOP)
			if not nearAnyJunction(sp, 11.0) and not hasNearby(existingVergeObs, sp, 1.8) then
				addUprightCyl(
					"RoadNamePost_" .. idx,
					"StreetSign",
					0.08,
					3.15,
					sp,
					COLORS.galv,
					METAL,
					true
				)
				local sf = addSignFace(sp, sr * ns.faceSign)
				Dress.sign(sf, 0, 2.95, 0.08, 1.10, 0.36, COLORS.signBlue, {
					{ text = "충효로", color = COLORS.white, y = 0.36, sy = 0.50, thick = 0.02 },
					{ text = "Chunghyo-ro", color = COLORS.white, y = 0.76, sy = 0.24 },
				}, { lit = false })
				parts += 1
				table.insert(existingVergeObs, sp)
			end
		end

		-- 3c. CHR_ESE 북측 보도 '30' 제한속도 + 주의 표지(4426/4428 사이, PAIRS 4426·chr_rv_ese:5 실측!)
		local sp30, dir30 = polyPoint(CHR_ESE, 72.2, -5.25, WALK_TOP)
		if not hasNearby(existingVergeObs, sp30, 1.6) then
			addUprightCyl("Speed30Post", "TrafficSign", 0.075, 3.05, sp30, COLORS.galv, METAL, true)
			local faceW = -dir30 -- 서쪽에서 진입하는 동행 차량 정면 판독
			local yaw30 = dirYaw(faceW)
			local ringPos = sp30 + V(0, 2.25, 0) + faceW * 0.04
			local ring = addBox(
				"Speed30Ring",
				"TrafficSign",
				V(0.03, 0.62, 0.62),
				ringPos,
				yaw30,
				COLORS.signRed,
				METAL,
				false,
				false
			)
			ring.Shape = Enum.PartType.Cylinder
			ring.CFrame = CFrame.new(ringPos * SPM) * CFrame.Angles(0, yaw30 + math.pi / 2, 0)
			local sf30 = addSignFace(sp30 + faceW * 0.06, faceW)
			Dress.sign(sf30, 0, 2.25, 0.02, 0.44, 0.44, COLORS.white, {
				{ text = "30", color = COLORS.ink, sy = 0.78, thick = 0.03 },
			}, { lit = false })
			Dress.sign(sf30, 0, 2.86, 0.02, 0.58, 0.48, COLORS.yellow, {
				{ text = "!", color = COLORS.ink, sy = 0.80, thick = 0.03 },
			}, { lit = false })
			parts += 2
			table.insert(existingVergeObs, sp30)
		end

		-- 3d. CHR_ESE 북측 동편 노란 원통 안전·주정차금지 기둥(4422 앞, chr_rv_ese:4·7 실측, 동단 교차로 14.3m 이격!)
		local yp, yDir = polyPoint(CHR_ESE, 109.5, -5.40, WALK_TOP)
		if not nearAnyJunction(yp, 12.0) and not hasNearby(existingVergeObs, yp, 1.6) then
			addUprightCyl(
				"YellowPillar",
				"StreetBollard",
				0.40,
				1.42,
				yp,
				COLORS.yellow,
				SMOOTH,
				true
			)
			addUprightCyl(
				"YellowPillarCap",
				"StreetBollard",
				0.42,
				0.08,
				yp + V(0, 1.42, 0),
				COLORS.ink,
				METAL,
				false
			)
			local yf = addSignFace(yp - yDir * 0.21, -yDir)
			Dress.sign(yf, 0, 0.85, 0.02, 0.30, 0.72, nil, {
				{ text = "주\n정\n차\n금\n지", color = COLORS.ink, sy = 0.86, thick = 0.02 },
			}, { lit = false })
			parts += 1
			table.insert(existingVergeObs, yp)
		end
	end

	-- 4) 5m 대로 보도 연석변 띠녹지 회양목 화단(PAIRS 4465·4462·4452·4445 실측) + 용접 보행자 안전휀스 + 한전 지상변압기 --
	do
		-- 4a. 띠녹지 회양목 화단(보도 폭 5m 중 lat=±11.2m, 1.08m 폭 → 뒤쪽 3.25m 보행로 완전 개방! 기존 나무·승강장 2.6m 회피)
		local hedgeSpecs: { { road: PolyRoad, s: number, side: number, len: number } } = {
			-- CHR_NORTH 동측(4462·28·34 앞) & 서측(4459·대원빌딩 앞)
			{ road = CHR_NORTH, s = 26.0, side = 1, len = 3.2 },
			{ road = CHR_NORTH, s = 54.0, side = 1, len = 3.4 },
			{ road = CHR_NORTH, s = 74.0, side = 1, len = 3.4 },
			{ road = CHR_NORTH, s = 109.0, side = 1, len = 3.0 },
			{ road = CHR_NORTH, s = 62.0, side = -1, len = 3.4 },
			{ road = CHR_NORTH, s = 88.0, side = -1, len = 3.4 },
			{ road = CHR_NORTH, s = 106.0, side = -1, len = 3.0 },
			-- CHR_SOUTH 동측(4440·66·52 앞) & 서측(4439·힐스타·4445·강남5길 5 앞)
			{ road = CHR_SOUTH, s = 65.0, side = 1, len = 3.2 },
			{ road = CHR_SOUTH, s = 116.0, side = 1, len = 3.4 },
			{ road = CHR_SOUTH, s = 186.0, side = 1, len = 3.2 },
			{ road = CHR_SOUTH, s = 66.0, side = -1, len = 3.4 },
			{ road = CHR_SOUTH, s = 96.0, side = -1, len = 3.6 },
			{ road = CHR_SOUTH, s = 128.0, side = -1, len = 3.4 },
			{ road = CHR_SOUTH, s = 176.0, side = -1, len = 3.4 },
		}
		for idx, hs in hedgeSpecs do
			local hp, hdir = polyPoint(hs.road, hs.s, hs.side * 11.25, WALK_TOP)
			if nearAnyJunction(hp, 12.0) or hasNearby(existingVergeObs, hp, 2.6) then
				continue
			end
			local yaw = dirYaw(hdir)
			-- 낮은 화강석 화단턱 + 흙 + 실사 PBR 회양목 2~3그루(원시 잔디·구형 관목 0건)
			addBox(
				"VergePlanterCurb_" .. idx,
				"VergePlanter",
				V(1.06, 0.16, hs.len),
				hp + V(0, 0.08, 0),
				yaw,
				COLORS.curb,
				GRANITE,
				true,
				false
			)
			addBox(
				"VergePlanterSoil_" .. idx,
				"VergePlanter",
				V(0.86, 0.12, hs.len - 0.18),
				hp + V(0, 0.11, 0),
				yaw,
				COLORS.soil,
				Enum.Material.Ground,
				false,
				false
			)
			local cnt = if hs.len >= 3.3 then 3 else 2
			local step = (hs.len - 0.5) / cnt
			for k = 0, cnt - 1 do
				local ds = -(hs.len - 0.5) * 0.5 + (k + 0.5) * step
				local sp = hp + hdir * ds + V(0, 0.16, 0)
				placeShrub(
					sp,
					V(0.76, 0.58, step * 0.96),
					yaw + k * 0.4,
					if k == 1 and idx % 3 == 0 then "azalea" else "hedge",
					if k == 1 and idx % 3 == 0 then rgb(206, 86, 112) else rgb(58, 102, 44),
					"VergeHedge"
				)
			end
			table.insert(existingVergeObs, hp)
		end

		-- 4b. 용접 보행자 안전휀스(Dress.weld, 진출입로·승강장·교차로 완전 회피!)
		local RAIL_LEN = 2.4
		local rPieces: { BasePart } = {}
		local function mkRail(sz: Vector3, loc: Vector3)
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = true
			p.CanTouch = false
			p.Size = sz * SPM
			p.CFrame = CFrame.new(loc * SPM)
			p.Color = COLORS.guardSteel
			p.Material = METAL
			p.Parent = out
			table.insert(rPieces, p)
		end
		mkRail(V(0.06, 0.92, 0.06), V(0, 0.46, -RAIL_LEN * 0.46))
		mkRail(V(0.06, 0.92, 0.06), V(0, 0.46, RAIL_LEN * 0.46))
		mkRail(V(0.05, 0.06, RAIL_LEN), V(0, 0.88, 0))
		mkRail(V(0.04, 0.045, RAIL_LEN), V(0, 0.48, 0))
		for k = -2, 2 do
			mkRail(V(0.03, 0.42, 0.03), V(0, 0.68, k * 0.42))
		end
		local railLook: Dress.Look = { color = COLORS.guardSteel, material = METAL }
		local okRail, railProto, railOff = pcall(Dress.weld, rPieces, "PedGuardRail", railLook)
		if okRail and railProto then
			railProto:SetAttribute("Role", "PedGuardRail")
			railProto.CanCollide = true
			railProto.CastShadow = true
			local railRuns: { { road: PolyRoad, s0: number, s1: number, lat: number } } = {
				{ road = CHR_NORTH, s0 = 56.0, s1 = 72.8, lat = -10.35 }, -- 4459 앞 보도 연석
				{ road = CHR_SOUTH, s0 = 86.0, s1 = 105.2, lat = -10.35 }, -- 힐스타 앞 보도 연석
				{ road = CHR_SOUTH, s0 = 33.5, s1 = 55.1, lat = -17.05 }, -- 145-10·12 뒷경계 난간
			}
			for _, rr in railRuns do
				local baseY = if math.abs(rr.lat) < 15.0 then WALK_TOP else APRON_TOP
				local s = rr.s0 + RAIL_LEN * 0.5
				while s + RAIL_LEN * 0.5 <= rr.s1 + 0.1 do
					local pos, dir = polyPoint(rr.road, s, rr.lat, baseY)
					if not nearAnyJunction(pos, 11.0) then
						local c = railProto:Clone()
						c.CFrame = CFrame.new(pos * SPM)
							* CFrame.Angles(0, dirYaw(dir), 0)
							* railOff
						c.Parent = out
						parts += 1
					end
					s += RAIL_LEN
				end
			end
			railProto:Destroy()
		else
			for _, p in rPieces do
				if p.Parent then
					p:Destroy()
				end
			end
		end

		-- 4c. 한전 지상변압기 2기(chr_rv_north:6 강남5길 5 앞 + 북측 34/28 사이, 3.4m 보행로 확보)
		for idx, ts in
			{
				{ road = CHR_SOUTH, s = 183.5, lat = -11.15 },
				{ road = CHR_NORTH, s = 39.5, lat = 11.15 },
			}
		do
			local tp, tdir = polyPoint(ts.road, ts.s, ts.lat, WALK_TOP)
			if not nearAnyJunction(tp, 12.0) and not hasNearby(existingVergeObs, tp, 2.2) then
				local yaw = dirYaw(tdir)
				addBox(
					"KepcoPad_" .. idx,
					"UtilityBox",
					V(0.92, 0.24, 1.32),
					tp + V(0, 0.12, 0),
					yaw,
					COLORS.curb,
					CONCRETE,
					true,
					false
				)
				addBox(
					"KepcoCabinet_" .. idx,
					"UtilityBox",
					V(0.80, 1.18, 1.18),
					tp + V(0, 0.83, 0),
					yaw,
					COLORS.transOlive,
					METAL,
					true,
					true
				)
				addBox(
					"KepcoCap_" .. idx,
					"UtilityBox",
					V(0.86, 0.08, 1.24),
					tp + V(0, 1.46, 0),
					yaw,
					COLORS.guardSteel,
					METAL,
					false,
					false
				)
				table.insert(existingVergeObs, tp)
			end
		end
	end

	-- 5) 보도 바깥 상가 앞마당 에이프런 + 화단·벤치·라바콘·타이어 스택(건물·VacantLots·문·정비베이 0겹침) ----
	do
		type ApronSpec = {
			name: string,
			road: PolyRoad,
			s0: number,
			s1: number,
			lat0: number,
			lat1: number,
			col: Color3,
			mat: Enum.Material,
			variant: string?,
		}
		local aprons: { ApronSpec } = {
			-- CHR_NORTH 동측(+R, outer=15.0)
			{
				name = "Apron4468", -- 중앙 DrivePortal 진입부만 연결(양측 PlanterBed 비침범!)
				road = CHR_NORTH,
				s0 = 124.4,
				s1 = 130.2,
				lat0 = 15.05,
				lat1 = 15.95,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "ApronG14_16",
				road = CHR_NORTH,
				s0 = 103.0,
				s1 = 114.8,
				lat0 = 15.05,
				lat1 = 16.15,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4462",
				road = CHR_NORTH,
				s0 = 66.2,
				s1 = 90.6,
				lat0 = 15.05,
				lat1 = 19.30,
				col = COLORS.apronPaver,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "ApronG14_28",
				road = CHR_NORTH,
				s0 = 41.4,
				s1 = 63.2,
				lat0 = 15.05,
				lat1 = 18.80,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "ApronG14_34S",
				road = CHR_NORTH,
				s0 = 15.5,
				s1 = 26.4,
				lat0 = 15.05,
				lat1 = 17.10,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "ApronG14_34N",
				road = CHR_NORTH,
				s0 = 27.0,
				s1 = 38.0,
				lat0 = 15.05,
				lat1 = 17.10,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			-- CHR_NORTH 서측(-L, outer=-15.0; d3_039(4465) 완전 회피!)
			{
				name = "Apron4459",
				road = CHR_NORTH,
				s0 = 50.6,
				s1 = 74.2,
				lat0 = -18.90,
				lat1 = -15.05,
				col = COLORS.apronPaver,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "ApronDaewon",
				road = CHR_NORTH,
				s0 = 76.4,
				s1 = 97.4,
				lat0 = -18.30,
				lat1 = -15.05,
				col = COLORS.apronStone,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "ApronG2_64",
				road = CHR_NORTH,
				s0 = 127.5,
				s1 = 136.5,
				lat0 = -16.85,
				lat1 = -15.05,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			-- CHR_SOUTH 동측(+R, outer=15.0; yard_072·115·lot_462_32·lot_759_3·yard_096 완전 회피!)
			{
				name = "Apron4430Service", -- 애니카랜드 FrontApron(16.41..18.21)과 보도(15.0) 사이 이음 연결!
				road = CHR_SOUTH,
				s0 = 21.8,
				s1 = 34.2,
				lat0 = 15.05,
				lat1 = 16.35,
				col = COLORS.apronDark,
				mat = CONCRETE,
			},
			{
				name = "Apron4440", -- CurbBlueStand(17.16)·CurbWhitePanels(17.7) 바깥쪽만 포장
				road = CHR_SOUTH,
				s0 = 61.2,
				s1 = 69.4,
				lat0 = 15.05,
				lat1 = 16.95,
				col = COLORS.apronPaver,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "Apron4450", -- 한우 셀마가게 ShopFloor 전면 개방
				road = CHR_SOUTH,
				s0 = 171.6,
				s1 = 179.8,
				lat0 = 15.05,
				lat1 = 16.65,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4452",
				road = CHR_SOUTH,
				s0 = 180.0,
				s1 = 192.6,
				lat0 = 15.05,
				lat1 = 15.60,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4454",
				road = CHR_SOUTH,
				s0 = 194.2,
				s1 = 196.1,
				lat0 = 15.05,
				lat1 = 17.55,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			-- CHR_SOUTH 서측(-L, outer=-15.0; yard_024·d3_075 완전 회피!)
			{
				name = "Apron4433",
				road = CHR_SOUTH,
				s0 = 21.6,
				s1 = 30.2,
				lat0 = -17.60,
				lat1 = -15.05,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron145Rear",
				road = CHR_SOUTH,
				s0 = 32.8,
				s1 = 55.0,
				lat0 = -17.40,
				lat1 = -15.05,
				col = COLORS.apronDark,
				mat = CONCRETE,
			},
			{
				name = "Apron4439Hanok",
				road = CHR_SOUTH,
				s0 = 57.6,
				s1 = 73.0,
				lat0 = -18.80,
				lat1 = -15.05,
				col = COLORS.apronStone,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "ApronHillstarS",
				road = CHR_SOUTH,
				s0 = 83.6,
				s1 = 94.0,
				lat0 = -22.80,
				lat1 = -15.05,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "ApronHillstarN",
				road = CHR_SOUTH,
				s0 = 94.6,
				s1 = 107.6,
				lat0 = -22.80,
				lat1 = -15.05,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4445S",
				road = CHR_SOUTH,
				s0 = 110.4,
				s1 = 128.4,
				lat0 = -17.20,
				lat1 = -15.05,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4445N",
				road = CHR_SOUTH,
				s0 = 132.0,
				s1 = 136.8,
				lat0 = -17.20,
				lat1 = -15.05,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			-- CHR_ESE 남측(+R, outer=7.55) & 북측(-L, outer=-7.55; d3_080·yard_064·030·039·d3_069 회피!)
			{
				name = "Apron4429Cafe",
				road = CHR_ESE,
				s0 = 26.6,
				s1 = 40.8,
				lat0 = 7.60,
				lat1 = 11.70,
				col = COLORS.apronStone,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "Apron4425", -- 서측 비필로티 앞마당(동측 PilotiApron 8.96..11.16 비침범!)
				road = CHR_ESE,
				s0 = 69.2,
				s1 = 76.0,
				lat0 = 7.60,
				lat1 = 10.95,
				col = COLORS.apronPaver,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "Apron4425PilotiBridge", -- 동측 PilotiApron(8.96)과 보도(7.55) 이음 연결
				road = CHR_ESE,
				s0 = 76.1,
				s1 = 81.6,
				lat0 = 7.60,
				lat1 = 8.90,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4428",
				road = CHR_ESE,
				s0 = 64.4,
				s1 = 70.6,
				lat0 = -8.15,
				lat1 = -7.60,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
			{
				name = "Apron4426",
				road = CHR_ESE,
				s0 = 73.4,
				s1 = 84.0,
				lat0 = -10.85,
				lat1 = -7.60,
				col = COLORS.apronPaver,
				mat = PAVEMENT,
				variant = "RoPavingBlock",
			},
			{
				name = "Apron4424TireBay", -- 한국타이어 TireApron(-12.49..-9.79)과 보도(-7.55) 이음 연결!
				road = CHR_ESE,
				s0 = 86.8,
				s1 = 95.6,
				lat0 = -9.75,
				lat1 = -7.60,
				col = COLORS.apronDark,
				mat = CONCRETE,
			},
			-- CHR_ALLEY 남측(+R, 4447 WoodBenches/BasaltRocks lat>=8.5 및 d3_075 s>=23.7 완전 회피!)
			{
				name = "Apron4447North",
				road = CHR_ALLEY,
				s0 = 10.6,
				s1 = 23.2,
				lat0 = 3.05,
				lat1 = 8.25,
				col = COLORS.apronConc,
				mat = CONCRETE,
			},
		}
		for _, ap in aprons do
			local sm = (ap.s0 + ap.s1) * 0.5
			local lm = (ap.lat0 + ap.lat1) * 0.5
			local sLen = ap.s1 - ap.s0
			local lLen = math.abs(ap.lat1 - ap.lat0)
			local pos, dir = polyPoint(ap.road, sm, lm, APRON_TOP - 0.06)
			addBox(
				ap.name,
				"ForecourtApron",
				V(lLen, 0.12, sLen),
				pos,
				dirYaw(dir),
				ap.col,
				ap.mat,
				true,
				false,
				ap.variant
			)
		end

		-- CHR_ALLEY 중구간(s=10.8..36.2, 양단 교차로 >= 10.5m 밖) L형 콘크리트 측구
		for _, side in { -1, 1 } do
			local gp, gdir = polyPoint(CHR_ALLEY, 23.5, side * 2.95, ROAD_TOP - 0.004)
			addBox(
				"AlleyGutter",
				"FlushGutter",
				V(0.42, 0.02, 25.4),
				gp,
				dirYaw(gdir),
				COLORS.curb,
				CONCRETE,
				false,
				false
			)
		end

		-- 앞마당 실측 생활 디테일(모든 출입문·정비베이 완전 회피!)
		-- 5a. 4462 인카금융서비스 남쪽 화단 띠(PAIRS 4462 실측!)
		do
			local hp, hdir = polyPoint(CHR_NORTH, 69.5, 16.2, APRON_TOP)
			local yaw = dirYaw(hdir)
			addBox(
				"Planter4462",
				"ForecourtPlanter",
				V(1.10, 0.24, 5.4),
				hp + V(0, 0.12, 0),
				yaw,
				COLORS.curb,
				GRANITE,
				true,
				false
			)
			for k = -1, 1 do
				placeShrub(
					hp + hdir * (k * 1.65) + V(0, 0.22, 0),
					V(0.86, 0.62, 1.55),
					yaw + k * 0.5,
					"boxwood",
					rgb(62, 108, 46),
					"Shrub4462"
				)
			end
		end

		-- 5b. 4468 HOTEL yam 드라이브인 양옆 주황 라바콘 2개(중앙 DrivePortal s=127.3 개방!)
		for _, cs in { 121.2, 133.4 } do
			placeCone(polyPoint(CHR_NORTH, cs, 15.55, APRON_TOP))
		end

		-- 5c. 4459 · 대원빌딩 · 4440 · 4445 · 4429 · 4426 · 4423 앞마당 실사 PBR 화분(출입문 회피!)
		local potSpecs: {
			{
				road: PolyRoad,
				s: number,
				lat: number,
				scale: number,
				col: Color3,
				kind: MeshTemplates.ShrubKind,
				tint: Color3?,
			}
		} =
			{
				{
					road = CHR_NORTH,
					s = 52.0,
					lat = -18.2,
					scale = 1.0,
					col = COLORS.potTerra,
					kind = "boxwood",
				},
				{
					road = CHR_NORTH,
					s = 72.8,
					lat = -18.2,
					scale = 1.0,
					col = COLORS.potTerra,
					kind = "azalea",
					tint = rgb(212, 84, 114),
				},
				{
					road = CHR_NORTH,
					s = 78.8,
					lat = -17.6,
					scale = 1.1,
					col = COLORS.potGrey,
					kind = "boxwood",
				},
				{
					road = CHR_NORTH,
					s = 95.2,
					lat = -17.6,
					scale = 1.1,
					col = COLORS.potGrey,
					kind = "azalea",
					tint = rgb(214, 92, 120),
				},
				{
					road = CHR_SOUTH,
					s = 62.0,
					lat = 15.75,
					scale = 0.95,
					col = COLORS.potDark,
					kind = "pot_plant",
				},
				{
					road = CHR_SOUTH,
					s = 68.6,
					lat = 15.75,
					scale = 0.95,
					col = COLORS.potDark,
					kind = "pot_plant",
				},
				{
					road = CHR_SOUTH,
					s = 112.0,
					lat = -16.6,
					scale = 1.05,
					col = COLORS.potGrey,
					kind = "boxwood",
				},
				{
					road = CHR_SOUTH,
					s = 134.6,
					lat = -16.6,
					scale = 1.05,
					col = COLORS.potGrey,
					kind = "boxwood",
				},
				{
					road = CHR_ESE,
					s = 27.8,
					lat = 11.1,
					scale = 1.0,
					col = COLORS.potDark,
					kind = "boxwood",
				},
				{
					road = CHR_ESE,
					s = 32.8,
					lat = 11.1,
					scale = 1.0,
					col = COLORS.potDark,
					kind = "pot_plant",
				},
				{
					road = CHR_ESE,
					s = 82.8,
					lat = -10.2,
					scale = 0.95,
					col = COLORS.potTerra,
					kind = "pot_plant",
				},
				{
					road = CHR_ESE,
					s = 97.6,
					lat = 8.15,
					scale = 0.9,
					col = COLORS.potGrey,
					kind = "boxwood",
				},
			}
		for _, ps in potSpecs do
			local pp, pdir = polyPoint(ps.road, ps.s, ps.lat, APRON_TOP)
			placePot(pp, ps.scale, ps.col, ps.kind, ps.tint, dirYaw(pdir))
		end

		-- 5d. 4439 경복궁 한옥 양측 전통 소나무·회양목 화단(중앙 대문 s=65.7 ± 3.5m 완전 개방!)
		for _, hs in { 59.0, 71.6 } do
			local hp, hdir = polyPoint(CHR_SOUTH, hs, -17.6, APRON_TOP)
			placeShrub(
				hp,
				V(1.15, 1.45, 1.15),
				dirYaw(hdir) + hs,
				"pine_dwarf",
				rgb(52, 96, 46),
				"HanokPine"
			)
			placeShrub(
				hp + hdir * (if hs < 65 then 1.3 else -1.3),
				V(0.85, 0.65, 0.85),
				dirYaw(hdir),
				"boxwood",
				rgb(62, 108, 46),
				"HanokBoxwood"
			)
		end

		-- 5e. 4433 대흥종합자재 양단 라바콘 2개(4424 타이어·4447 벤치/조경석은 ChunghyoRo.luau 소유로 비중복!)
		for _, cs in { 22.4, 29.4 } do
			placeCone(polyPoint(CHR_SOUTH, cs, -16.2, APRON_TOP))
		end
	end

	-- 6) 검증된 보도 바깥 앞마당 주차 차량 9대(보도·횡단보도·정비베이·출입문·VacantLots 0건 침범!) ----------
	-- Vehicles.hasMesh 검사 필수, CurbParkedVehicles 중복 제거
	local parkedSpecs: {
		{
			kind: Vehicles.VehicleKind,
			road: PolyRoad,
			s: number,
			lat: number,
			flip: boolean,
			seed: number,
		}
	} =
		{
			-- CHR_NORTH 동측: 4462 인카금융 앞마당 2대 + 강남14길 28 뒷마당 1대
			{ kind = "sedan", road = CHR_NORTH, s = 77.0, lat = 17.25, flip = false, seed = 44621 },
			{
				kind = "crossover",
				road = CHR_NORTH,
				s = 85.5,
				lat = 17.25,
				flip = false,
				seed = 44622,
			},
			{ kind = "suv", road = CHR_NORTH, s = 52.0, lat = 17.05, flip = false, seed = 44623 },
			-- CHR_NORTH 서측: 4459 남측 앞마당 1대(출입문 반대편)
			{
				kind = "compact",
				road = CHR_NORTH,
				s = 55.5,
				lat = -17.05,
				flip = true,
				seed = 44591,
			},
			-- CHR_SOUTH 서측: 힐스타 넓은 앞마당 2대(chr_rv_south:1·3 실측)
			{ kind = "suv", road = CHR_SOUTH, s = 89.5, lat = -19.20, flip = true, seed = 44411 },
			{
				kind = "sedan",
				road = CHR_SOUTH,
				s = 101.5,
				lat = -19.20,
				flip = true,
				seed = 44412,
			},
			-- CHR_ESE 남측: 4425 우측(서측 비필로티) 앞마당 흰 SUV 1대(PAIRS 4425 실측! 좌측 필로티 s=75.5..82 개방!)
			{ kind = "suv", road = CHR_ESE, s = 72.4, lat = 9.35, flip = false, seed = 44251 },
			-- CHR_ESE 북측: 4426 서측 앞마당 흰 크로스오버 1대(PAIRS 4426·chr_rv_ese:2 실측! 4424 TireBay 완전 개방!)
			{
				kind = "crossover",
				road = CHR_ESE,
				s = 76.6,
				lat = -9.30,
				flip = true,
				seed = 44261,
			},
			-- CHR_ALLEY 남측: 4447 서측 먼쪽 앞마당(문 s=12.1 회피, s=16.2 lat=5.8)
			{ kind = "sedan", road = CHR_ALLEY, s = 16.4, lat = 5.80, flip = false, seed = 44471 },
		}

	-- 기존 CurbParkedVehicles 중 실측 주차 차량(4.5m) 또는 정비베이·실내 상가문(5.5m) 인근 중복 차량 제거
	local curbCars = district:FindFirstChild("CurbParkedVehicles", true)
	if curbCars then
		local carGuards: { { pos: Vector3, rad: number } } = {
			{ pos = polyPoint(CHR_SOUTH, 30.0, 14.5, 0), rad = 6.0 }, -- 4430 애니카랜드 ServiceBay
			{ pos = polyPoint(CHR_ESE, 92.2, -9.5, 0), rad = 6.0 }, -- 4424 한국타이어 TireBay
			{ pos = polyPoint(CHR_SOUTH, 178.9, 14.5, 0), rad = 5.0 }, -- 4450 한우 셀마가게
			{ pos = polyPoint(CHR_ESE, 37.9, 9.5, 0), rad = 5.0 }, -- 4429 CAFFÈ LATERRE
			{ pos = polyPoint(CHR_ESE, 66.0, -7.5, 0), rad = 5.0 }, -- 4428 안동 아구찜
			{ pos = polyPoint(CHR_ESE, 105.2, 6.5, 0), rad = 5.0 }, -- 4421 한림조경개발
			{ pos = polyPoint(CHR_ALLEY, 12.1, 6.5, 0), rad = 5.0 }, -- 4447 미가회초밥
		}
		for _, cs in parkedSpecs do
			table.insert(carGuards, { pos = polyPoint(cs.road, cs.s, cs.lat, 0), rad = 4.5 })
		end
		for _, child in curbCars:GetChildren() do
			if not child:IsA("Model") then
				continue
			end
			local cPos = child:GetPivot().Position / SPM
			for _, g in carGuards do
				local dx, dz = cPos.X - g.pos.X, cPos.Z - g.pos.Z
				if dx * dx + dz * dz < g.rad * g.rad then
					child:Destroy()
					break
				end
			end
		end
	end

	for idx, cs in parkedSpecs do
		if not Vehicles.hasMesh(cs.kind, 3) then
			continue
		end
		local pos, dir = polyPoint(cs.road, cs.s, cs.lat, APRON_TOP + 0.01)
		local lookDir = if cs.flip then -dir else dir
		local cf = CFrame.lookAt(pos * SPM, (pos + lookDir) * SPM)
		local m = Vehicles.parkedVehicle(cs.kind, cs.seed, cf, out, 3)
		m.Name = string.format("ChunghyoCar_%02d", idx)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
		cars += 1
	end

	-- 7) 중복 제거 보강 가로등·전주(Streetscape + StreetLights 전구간 검사, 6인자 Geometry.nightLight)
	--    + 보강 가로수(기존 수목 7.5m 회피) + 빗물받이·맨홀 --------------------------------------------------
	do
		local poleSpecs: { { road: PolyRoad, s: number, lat: number, toRoadSign: number, y: number } } =
			{
				{ road = CHR_NORTH, s = 34.0, lat = 10.65, toRoadSign = -1, y = WALK_TOP },
				{ road = CHR_NORTH, s = 96.0, lat = -10.65, toRoadSign = 1, y = WALK_TOP },
				{ road = CHR_SOUTH, s = 54.0, lat = -10.65, toRoadSign = 1, y = WALK_TOP },
				{ road = CHR_SOUTH, s = 144.0, lat = 10.65, toRoadSign = -1, y = WALK_TOP },
				{ road = CHR_ESE, s = 29.0, lat = 5.35, toRoadSign = -1, y = WALK_TOP },
				{ road = CHR_ESE, s = 84.0, lat = -5.35, toRoadSign = 1, y = WALK_TOP },
				{ road = CHR_ESE, s = 104.0, lat = 5.35, toRoadSign = -1, y = WALK_TOP },
				{ road = CHR_ALLEY, s = 25.5, lat = -3.30, toRoadSign = 1, y = ROAD_TOP },
			}
		for idx, ps in poleSpecs do
			local pos, _, right = polyPoint(ps.road, ps.s, ps.lat, ps.y)
			if nearAnyJunction(pos, 11.0) or hasNearby(existingPoles, pos, 14.0) then
				continue
			end
			if hasNearby(existingVergeObs, pos, 2.0) then
				continue
			end
			local toRoad = right * ps.toRoadSign
			local armYaw = dirYaw(toRoad)
			addUprightCyl(
				"StreetLampPole_" .. idx,
				"StreetLamp",
				0.22,
				7.8,
				pos,
				COLORS.galv,
				METAL,
				true
			)
			local armMid = pos + V(0, 7.65, 0) + toRoad * 0.90
			addBox(
				"StreetLampArm_" .. idx,
				"StreetLamp",
				V(0.08, 0.08, 1.80),
				armMid,
				armYaw,
				COLORS.galv,
				METAL,
				false,
				false
			)
			local headPos = pos + V(0, 7.62, 0) + toRoad * 1.75
			addBox(
				"StreetLampHead_" .. idx,
				"StreetLamp",
				V(0.34, 0.12, 0.58),
				headPos,
				armYaw,
				COLORS.guardSteel,
				METAL,
				false,
				false
			)
			local lens = addBox(
				"StreetLampLens_" .. idx,
				"StreetLamp",
				V(0.26, 0.04, 0.44),
				headPos - V(0, 0.07, 0),
				armYaw,
				COLORS.warmLight,
				Enum.Material.Neon,
				false,
				false
			)
			Geometry.nightLight(lens, Enum.NormalId.Bottom, 125, 16, 2.0, COLORS.warmLight)
			table.insert(existingPoles, pos)
			table.insert(existingVergeObs, pos)
		end

		-- 보강 5월 가로수(기존 Streetscape 수목·KFS 나무와 7.5m 이상 떨어진 빈 구간만, 유효 템플릿 전용!)
		local treeCandidates: { { road: PolyRoad, s: number, lat: number, kind: string, h: number } } =
			{
				{ road = CHR_NORTH, s = 68.0, lat = 11.2, kind = "Tree_Ginkgo__2", h = 6.2 },
				{ road = CHR_NORTH, s = 122.0, lat = -11.2, kind = "Tree_Deciduous", h = 6.0 },
				{ road = CHR_SOUTH, s = 44.0, lat = -11.2, kind = "Tree_Deciduous", h = 6.2 },
				{ road = CHR_SOUTH, s = 116.0, lat = -11.2, kind = "Tree_Ginkgo__2", h = 6.4 },
				{ road = CHR_ESE, s = 22.0, lat = 5.75, kind = "Tree_Ginkgo__2", h = 5.4 },
				{ road = CHR_ESE, s = 78.0, lat = -5.75, kind = "Tree_Deciduous", h = 5.4 },
				{ road = CHR_ESE, s = 90.0, lat = 5.75, kind = "Tree_Ginkgo__2", h = 5.2 },
			}
		for idx, tc in treeCandidates do
			local pos, dir = polyPoint(tc.road, tc.s, tc.lat, WALK_TOP)
			if
				nearAnyJunction(pos, 12.0)
				or hasNearby(existingTrees, pos, 7.5)
				or hasNearby(existingVergeObs, pos, 2.2)
			then
				continue
			end
			addBox(
				"TreePitBorder_" .. idx,
				"TreePit",
				V(1.24, 0.02, 1.24),
				pos + V(0, 0.008, 0),
				dirYaw(dir),
				COLORS.curb,
				GRANITE,
				false,
				false
			)
			addBox(
				"TreePitEarth_" .. idx,
				"TreePit",
				V(1.06, 0.016, 1.06),
				pos + V(0, 0.010, 0),
				dirYaw(dir),
				COLORS.soil,
				Enum.Material.Ground,
				false,
				false
			)
			local _, added = MeshTemplates.place(tc.kind, out, {
				positionM = pos,
				targetHeightM = tc.h,
				yawRad = idx * 1.9,
				role = "ChunghyoTree",
				canCollide = false,
				castShadow = true,
			})
			if added > 0 then
				parts += added
				trees += 1
				table.insert(existingTrees, pos)
				table.insert(existingVergeObs, pos)
			end
		end

		-- CHR_ESE · CHR_ALLEY 연석 앞 빗물받이 그레이팅 + 주철 원형 맨홀(교차로 >= 10.5m 밖)
		for _, gr in
			{
				{ road = CHR_ESE, s = 24.0, lat = 4.45 },
				{ road = CHR_ESE, s = 74.0, lat = -4.45 },
				{ road = CHR_ESE, s = 96.0, lat = 4.45 },
				{ road = CHR_ESE, s = 106.0, lat = -4.45 },
				{ road = CHR_ALLEY, s = 16.0, lat = 2.90 },
				{ road = CHR_ALLEY, s = 31.0, lat = -2.90 },
			}
		do
			local pos, dir = polyPoint(gr.road, gr.s, gr.lat, ROAD_TOP + 0.007)
			if not nearAnyJunction(pos, 10.5) then
				addBox(
					"StormGrate",
					"DrainGrate",
					V(0.42, 0.012, 0.92),
					pos,
					dirYaw(dir),
					COLORS.grate,
					Enum.Material.DiamondPlate,
					false,
					false
				)
			end
		end
		for _, mh in
			{
				{ road = CHR_ESE, s = 30.0, lat = 0.9 },
				{ road = CHR_ESE, s = 86.0, lat = -1.1 },
				{ road = CHR_ALLEY, s = 23.0, lat = 0.0 },
			}
		do
			local pos = polyPoint(mh.road, mh.s, mh.lat, ROAD_TOP + 0.006)
			if not nearAnyJunction(pos, 10.5) then
				addUprightCyl(
					"ManholeCover",
					"Manhole",
					0.68,
					0.012,
					pos - V(0, 0.006, 0),
					COLORS.iron,
					METAL,
					false
				)
			end
		end
	end

	out:SetAttribute("Parts", parts)
	out:SetAttribute("Cars", cars)
	out:SetAttribute("Shrubs", shrubs)
	out:SetAttribute("Trees", trees)
	out:SetAttribute("RecoloredWalks", recolored)
	return parts + recolored
end
