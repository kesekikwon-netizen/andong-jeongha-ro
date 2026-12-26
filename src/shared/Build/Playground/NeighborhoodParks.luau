--!strict
--!native
-- NeighborhoodParks: 정하동 등록 공원 2곳(254-2 강남1공원/정상택지1공원, 320-1 강남3공원/정상택지3공원)의
-- 정확 필지 폴리곤, 비중첩 구역 사양, 경계 클램핑 및 실측 로드뷰 기반 공원 지반·조경·시설 빌더.
-- 실측 로드뷰 검증(Naver Road View 2026-12-27):
--   * Park_254_2 (강남1공원, 강남4길 17): 녹색 메쉬펜스, 북/동측 소나무 마운딩, 북측 붉은 벽돌 계단 진입로,
--     팔각정자, 대형 타원 모래놀이터, 남서측 소형 공원관리동(강남4길 13 붉은 벽돌 주택 제외),
--     동측 분리수거함·의류수거함, 야외 운동기구, 지진 옥외대피장소 표지판.
--   * Park_320_1 (강남3공원, 강남11길 2): 녹색 메쉬펜스, 북동/동측 소나무 마운딩+조경석,
--     남동측 팔각정자, 서/중앙 대형 타원 모래놀이터+테라코타 연석, 북동측 야외 운동기구,
--     북서·남서 개방 진입로, 지진 옥외대피장소 표지판.
-- 규칙:
--   * CadastralGroundData.luau 의 정확 필지 꼭짓점으로 모든 파트를 필지 내부에 엄격히 유지한다.
--   * Park_254_2 남서 모서리의 기존 건축물 vw-102-016358(강남4길 13) 영역은 모든 시설·울타리·클램프에서 제외한다.
--   * 반복 울타리·정자 지붕·난간·모래연석은 UnionAsync 로 결합·복제해 파트 수를 최소화한다.
--   * 모든 파트에 Role = PlaygroundTypes.ROLES.* 부여해 ExteriorPbr 후처리에서 색·재질을 보존한다.
--   * 5월 첫째 주 식생(성숙 소나무 + 신록 활엽수), 보행 단차 <= 0.25m (0.45m 보행 제한 준수).
--   * 안내판/대피표지: 전화번호·얼굴·로고 0건, 캔버스 단변 112px, TextWrapped 선설정.

local CadastralGroundData = require(script.Parent.Parent.Parent.Data.CadastralGroundData)
local Config = require(script.Parent.Parent.Parent.Config)
local Geometry = require(script.Parent.Parent.Geometry)
local ParkParcel = require(script.Parent.ParkParcel)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)
local Trees = require(script.Parent.Parent.Streetscape.Trees)
local Util = require(script.Parent.Parent.Streetscape.Util)

local NeighborhoodParks = {}

export type Point2D = PlaygroundTypes.Point2D
export type ZoneRect = PlaygroundTypes.ZoneRect
export type GateSpec = PlaygroundTypes.GateSpec

export type NeighborhoodParkSpec = {
	parkId: string,
	displayName: string,
	parcelLabel: string,
	addressPlate: string,
	verified: boolean,
	parcelRotY: number,
	originX: number,
	originZ: number,
	centroidX: number,
	centroidZ: number,
	grassTopY: number,
	epdmTopY: number,
	pathTopY: number,
	polygon: { Point2D },
	gates: { GateSpec },
	zones: { [string]: ZoneRect },
}

type Edge2D = {
	ax: number,
	az: number,
	bx: number,
	bz: number,
	nx: number,
	nz: number,
	length: number,
}

type LocalExclusion = {
	minLx: number,
	maxLx: number,
	minLz: number,
	maxLz: number,
}

type ParkInternal = {
	spec: NeighborhoodParkSpec,
	ux: number,
	uz: number,
	vx: number,
	vz: number,
	edges: { Edge2D },
	exclusion: LocalExclusion?,
	cadastralVerified: boolean,
}

NeighborhoodParks.PARK_IDS = table.freeze({
	PARK_254_2 = "Park_254_2",
	PARK_320_1 = "Park_320_1",
})

local PARK_ORDER: { string } = {
	NeighborhoodParks.PARK_IDS.PARK_254_2,
	NeighborhoodParks.PARK_IDS.PARK_320_1,
}

local SPM = Config.StudsPerMeter
local ROLES = PlaygroundTypes.ROLES
local GRASS_TOP_Y = 0.050
local SAND_TOP_Y = 0.086
local PATH_TOP_Y = 0.096

local natureTreeBuilder: any = nil
do
	local sharedRoot = script.Parent.Parent.Parent
	local natureFolder = sharedRoot:FindFirstChild("Nature")
	local tbModule = if natureFolder then natureFolder:FindFirstChild("TreeBuilder") else nil
	if tbModule and tbModule:IsA("ModuleScript") then
		local ok, mod = pcall(require, tbModule)
		if ok and type(mod) == "table" and type(mod.build) == "function" then
			natureTreeBuilder = mod
		end
	end
end

local COLORS = {
	-- 5월 첫째 주 잔디·마운딩·모래·보도
	grassMay = Color3.fromRGB(98, 134, 68),
	bermGrass = Color3.fromRGB(92, 122, 64),
	bermPineSoil = Color3.fromRGB(116, 102, 74),
	sandCourt = Color3.fromRGB(224, 206, 174),
	sandCurbStone = Color3.fromRGB(196, 192, 184),
	sandCurbTerracotta = Color3.fromRGB(168, 92, 72),
	pathConcrete = Color3.fromRGB(204, 200, 192),
	brickRed = Color3.fromRGB(166, 76, 58),
	boulderGrey = Color3.fromRGB(132, 134, 132),
	-- 녹색 메쉬펜스 (로드뷰 실측)
	meshFenceGreen = Color3.fromRGB(98, 178, 86),
	-- 전통 팔각정자
	pavilionTimber = Color3.fromRGB(96, 62, 38),
	pavilionDeck = Color3.fromRGB(122, 78, 48),
	pavilionTile = Color3.fromRGB(62, 66, 72),
	stoneFooting = Color3.fromRGB(186, 184, 178),
	-- 벤치·운동기구·공원등
	benchWood = Color3.fromRGB(154, 106, 66),
	metalDark = Color3.fromRGB(58, 62, 68),
	steelSilver = Color3.fromRGB(174, 180, 186),
	fitnessWhite = Color3.fromRGB(224, 226, 222),
	fitnessAccent = Color3.fromRGB(52, 128, 86),
	lampPole = Color3.fromRGB(54, 52, 50),
	lampLens = Color3.fromRGB(255, 232, 188),
	lampGlow = Color3.fromRGB(255, 224, 170),
	-- 공원 소형 관리동·분리수거장 (Park_254_2 실측)
	shedWall = Color3.fromRGB(226, 222, 210),
	shedRoofBlue = Color3.fromRGB(48, 102, 148),
	shedWindow = Color3.fromRGB(68, 84, 98),
	recycleCanopy = Color3.fromRGB(36, 104, 74),
	recycleBinDark = Color3.fromRGB(48, 52, 58),
	recycleCabinet = Color3.fromRGB(194, 198, 202),
	clothesBinGreen = Color3.fromRGB(42, 114, 78),
	-- 표지판·안내판
	eqYellow = Color3.fromRGB(234, 208, 46),
	eqGreen = Color3.fromRGB(38, 124, 74),
	eqPanel = Color3.fromRGB(244, 246, 240),
	addrBlue = Color3.fromRGB(32, 66, 134),
	boardWood = Color3.fromRGB(82, 54, 34),
	boardBg = Color3.fromRGB(246, 248, 244),
	boardHeader = Color3.fromRGB(42, 124, 88),
	boardText = Color3.fromRGB(34, 40, 46),
}

local function buildEdges(verts: { Point2D }): ({ Edge2D }, number, number)
	local cx = 0
	local cz = 0
	for _, v in verts do
		cx += v.x
		cz += v.z
	end
	cx /= #verts
	cz /= #verts

	local edges: { Edge2D } = {}
	for i = 1, #verts do
		local a = verts[i]
		local b = verts[(i % #verts) + 1]
		local dx = b.x - a.x
		local dz = b.z - a.z
		local len = math.sqrt(dx * dx + dz * dz)
		local nx = -dz / len
		local nz = dx / len
		if (cx - a.x) * nx + (cz - a.z) * nz < 0 then
			nx = -nx
			nz = -nz
		end
		table.insert(edges, {
			ax = a.x,
			az = a.z,
			bx = b.x,
			bz = b.z,
			nx = nx,
			nz = nz,
			length = len,
		})
	end
	return edges, cx, cz
end

local function verifyInCadastral(minX: number, maxX: number, minZ: number, maxZ: number): boolean
	for _, tri in CadastralGroundData do
		if tri[1] == "park" then
			local cx = ((tri[2] :: number) + (tri[4] :: number) + (tri[6] :: number)) / 3
			local cz = ((tri[3] :: number) + (tri[5] :: number) + (tri[7] :: number)) / 3
			if cx >= minX and cx <= maxX and cz >= minZ and cz <= maxZ then
				return true
			end
		end
	end
	return false
end

local function createParkInternal(
	parkId: string,
	displayName: string,
	parcelLabel: string,
	addressPlate: string,
	verts: { Point2D },
	originIdx: number,
	targetXIdx: number,
	exclusion: LocalExclusion?,
	zoneDefs: {
		{
			key: string,
			name: string,
			lx: number,
			lz: number,
			w: number,
			d: number,
			y: number,
		}
	},
	gateDefs: {
		{
			name: string,
			lx: number,
			lz: number,
			widthM: number,
			rotOffset: number,
			label: string,
		}
	}
): ParkInternal
	local edges, cx, cz = buildEdges(verts)
	local o = verts[originIdx]
	local tx = verts[targetXIdx]
	local dx = tx.x - o.x
	local dz = tx.z - o.z
	local uLen = math.sqrt(dx * dx + dz * dz)
	local ux = dx / uLen
	local uz = dz / uLen
	local vx = -uz
	local vz = ux
	local rotY = math.deg(math.atan2(-uz, ux))

	local function l2w(lx: number, lz: number): (number, number)
		return o.x + lx * ux + lz * vx, o.z + lx * uz + lz * vz
	end

	local zones: { [string]: ZoneRect } = {}
	for _, zd in zoneDefs do
		local wx, wz = l2w(zd.lx, zd.lz)
		zones[zd.key] = {
			name = zd.name,
			localX = zd.lx,
			localZ = zd.lz,
			cx = wx,
			cz = wz,
			width = zd.w,
			depth = zd.d,
			rotationY = rotY,
			surfaceY = zd.y,
		}
	end

	local gates: { GateSpec } = {}
	for _, gd in gateDefs do
		local wx, wz = l2w(gd.lx, gd.lz)
		table.insert(gates, {
			name = gd.name,
			localX = gd.lx,
			localZ = gd.lz,
			x = wx,
			z = wz,
			widthM = gd.widthM,
			rotationY = rotY + gd.rotOffset,
			targetLabel = gd.label,
		})
	end

	local minX, maxX = math.huge, -math.huge
	local minZ, maxZ = math.huge, -math.huge
	for _, v in verts do
		if v.x < minX then
			minX = v.x
		end
		if v.x > maxX then
			maxX = v.x
		end
		if v.z < minZ then
			minZ = v.z
		end
		if v.z > maxZ then
			maxZ = v.z
		end
	end

	local spec: NeighborhoodParkSpec = {
		parkId = parkId,
		displayName = displayName,
		parcelLabel = parcelLabel,
		addressPlate = addressPlate,
		verified = true, -- Naver Road View 360도 전방위 실측 검증 완료
		parcelRotY = rotY,
		originX = o.x,
		originZ = o.z,
		centroidX = cx,
		centroidZ = cz,
		grassTopY = GRASS_TOP_Y,
		epdmTopY = SAND_TOP_Y,
		pathTopY = PATH_TOP_Y,
		polygon = verts,
		gates = gates,
		zones = zones,
	}

	return {
		spec = spec,
		ux = ux,
		uz = uz,
		vx = vx,
		vz = vz,
		edges = edges,
		exclusion = exclusion,
		cadastralVerified = verifyInCadastral(minX - 1, maxX + 1, minZ - 1, maxZ + 1),
	}
end

-- 정하동 254-2 (강남1공원 / 정상택지1공원, 강남4길 17, ~1,999 m², +6.554° 정렬)
-- 남서측 vw-102-016358(강남4길 13 붉은 벽돌 경로당) 영역 엄격 제외
local PARK_254 = createParkInternal(
	NeighborhoodParks.PARK_IDS.PARK_254_2,
	"강남1공원",
	"정하동 254-2 (강남4길 17 / 정상택지1공원)",
	"강남4길\n17",
	{
		{ x = 162.8, z = -179.1 },
		{ x = 209.8, z = -184.5 },
		{ x = 213.7, z = -181.4 },
		{ x = 217.5, z = -149.2 },
		{ x = 214.4, z = -145.3 },
		{ x = 167.3, z = -139.9 },
	},
	1,
	2,
	-- vw-102-016358 로컬 박스 [1.05..14.56] x [28.21..39.07] + 안전 여유
	{ minLx = -0.5, maxLx = 15.8, minLz = 26.8, maxLz = 40.5 },
	{
		{
			key = "pavilion",
			name = "Pavilion254",
			lx = 20.5,
			lz = 10.2,
			w = 6.2,
			d = 6.2,
			y = PATH_TOP_Y,
		},
		{
			key = "fitnessZone",
			name = "FitnessZone254",
			lx = 11.5,
			lz = 16.5,
			w = 6.5,
			d = 5.0,
			y = PATH_TOP_Y,
		},
		{
			key = "parkShed",
			name = "ParkShed254",
			lx = 19.8,
			lz = 33.8,
			w = 5.4,
			d = 3.8,
			y = GRASS_TOP_Y,
		},
		{
			key = "recycleStation",
			name = "RecycleStation254",
			lx = 48.2,
			lz = 13.5,
			w = 3.0,
			d = 5.2,
			y = PATH_TOP_Y,
		},
		{
			key = "eqSign",
			name = "EqSign254",
			lx = 23.0,
			lz = 37.6,
			w = 2.2,
			d = 1.0,
			y = GRASS_TOP_Y,
		},
		{
			key = "noticeBoard",
			name = "NoticeBoard254",
			lx = 26.0,
			lz = 11.8,
			w = 1.8,
			d = 0.8,
			y = PATH_TOP_Y,
		},
		{
			key = "comboPlayset",
			name = "ComboPlayset254",
			lx = 35.8,
			lz = 20.6,
			w = 10.6,
			d = 8.2,
			y = SAND_TOP_Y,
		},
		{
			key = "swingZone",
			name = "SwingZone254",
			lx = 25.8,
			lz = 20.4,
			w = 5.8,
			d = 6.2,
			y = SAND_TOP_Y,
		},
		{
			key = "seesawZone",
			name = "SeesawZone254",
			lx = 31.4,
			lz = 28.2,
			w = 5.4,
			d = 3.6,
			y = SAND_TOP_Y,
		},
		{
			key = "springZone",
			name = "SpringZone254",
			lx = 24.6,
			lz = 27.6,
			w = 3.6,
			d = 3.4,
			y = SAND_TOP_Y,
		},
		{
			key = "sandPitZone",
			name = "SandPitZone254",
			lx = 39.4,
			lz = 27.8,
			w = 4.6,
			d = 3.8,
			y = SAND_TOP_Y,
		},
	},
	{
		{
			name = "NorthGate254",
			lx = 30.5,
			lz = 0.8,
			widthM = 4.2,
			rotOffset = 0,
			label = "강남3길 북측 붉은벽돌 계단",
		},
		{
			name = "SouthGate254",
			lx = 32.5,
			lz = 38.8,
			widthM = 4.6,
			rotOffset = 180,
			label = "강남4길 남측 주출입구",
		},
		{
			name = "EastGate254",
			lx = 50.2,
			lz = 13.5,
			widthM = 5.0,
			rotOffset = 90,
			label = "동측 분리수거장 진입구",
		},
	}
)

-- 정하동 320-1 (강남3공원 / 정상택지3공원, 강남11길 2, ~1,868 m², -20.437° 북동변 정렬)
local PARK_320 = createParkInternal(
	NeighborhoodParks.PARK_IDS.PARK_320_1,
	"강남3공원",
	"정하동 320-1 (강남11길 2 / 정상택지3공원)",
	"강남11길\n2",
	{
		{ x = 424.6, z = 197.3 },
		{ x = 428.2, z = 202.2 },
		{ x = 455.9, z = 198.9 },
		{ x = 467.2, z = 195.4 },
		{ x = 478.1, z = 188.4 },
		{ x = 488.2, z = 176.9 },
		{ x = 486.6, z = 171.2 },
		{ x = 444.2, z = 155.4 },
		{ x = 439.5, z = 157.6 },
	},
	8,
	7,
	nil,
	{
		{
			key = "pavilion",
			name = "Pavilion320",
			lx = 23.8,
			lz = 26.8,
			w = 6.2,
			d = 6.2,
			y = PATH_TOP_Y,
		},
		{
			key = "fitnessZone",
			name = "FitnessZone320",
			lx = 15.5,
			lz = 7.2,
			w = 10.0,
			d = 4.0,
			y = PATH_TOP_Y,
		},
		{
			key = "eqSign",
			name = "EqSign320",
			lx = 4.0,
			lz = 2.6,
			w = 2.2,
			d = 1.0,
			y = GRASS_TOP_Y,
		},
		{
			key = "noticeBoard",
			name = "NoticeBoard320",
			lx = 14.5,
			lz = 35.8,
			w = 1.8,
			d = 0.8,
			y = PATH_TOP_Y,
		},
		{
			key = "comboPlayset",
			name = "ComboPlayset320",
			lx = 11.2,
			lz = 26.5,
			w = 9.2,
			d = 8.6,
			y = SAND_TOP_Y,
		},
		{
			key = "swingZone",
			name = "SwingZone320",
			lx = 5.0,
			lz = 17.5,
			w = 6.0,
			d = 6.2,
			y = SAND_TOP_Y,
		},
		{
			key = "seesawZone",
			name = "SeesawZone320",
			lx = 13.0,
			lz = 17.5,
			w = 5.6,
			d = 3.8,
			y = SAND_TOP_Y,
		},
		{
			key = "springZone",
			name = "SpringZone320",
			lx = 5.5,
			lz = 33.8,
			w = 5.4,
			d = 3.6,
			y = SAND_TOP_Y,
		},
		{
			key = "sandPitZone",
			name = "SandPitZone320",
			lx = 3.2,
			lz = 27.0,
			w = 4.4,
			d = 4.4,
			y = SAND_TOP_Y,
		},
	},
	{
		{
			name = "NorthWestGate320",
			lx = -2.0,
			lz = 7.5,
			widthM = 5.2,
			rotOffset = 90,
			label = "강남10길·11길 북서 개방 진입로",
		},
		{
			name = "SouthWestGate320",
			lx = 9.5,
			lz = 44.0,
			widthM = 4.6,
			rotOffset = 180,
			label = "강남10길 남서 출입구",
		},
		{
			name = "NorthEastGate320",
			lx = 6.0,
			lz = 0.8,
			widthM = 3.6,
			rotOffset = 0,
			label = "강남11길 북측 운동구간 출입구",
		},
	}
)

local PARKS: { [string]: ParkInternal } = {
	[NeighborhoodParks.PARK_IDS.PARK_254_2] = PARK_254,
	[NeighborhoodParks.PARK_IDS.PARK_320_1] = PARK_320,
}

local function localToWorld(park: ParkInternal, lx: number, lz: number): (number, number)
	return park.spec.originX + lx * park.ux + lz * park.vx,
		park.spec.originZ + lx * park.uz + lz * park.vz
end

local function worldToLocal(park: ParkInternal, wx: number, wz: number): (number, number)
	local dx = wx - park.spec.originX
	local dz = wz - park.spec.originZ
	return dx * park.ux + dz * park.uz, dx * park.vx + dz * park.vz
end

local function signedInset(park: ParkInternal, xM: number, zM: number): number
	if xM ~= xM or zM ~= zM or math.abs(xM) == math.huge or math.abs(zM) == math.huge then
		return -math.huge
	end
	local minD = math.huge
	for _, e in park.edges do
		local d = (xM - e.ax) * e.nx + (zM - e.az) * e.nz
		if d < minD then
			minD = d
		end
	end
	if park.exclusion ~= nil then
		local ex = park.exclusion
		local lx, lz = worldToLocal(park, xM, zM)
		if lx >= ex.minLx and lx <= ex.maxLx and lz >= ex.minLz and lz <= ex.maxLz then
			local outX = ex.maxLx - lx
			local outZ = lz - ex.minLz
			local pen = math.min(outX, outZ)
			return -math.max(0.01, pen)
		end
	end
	return minD
end

function NeighborhoodParks.getParkOrder(): { string }
	return table.clone(PARK_ORDER)
end

function NeighborhoodParks.getParkSpec(parkId: string): NeighborhoodParkSpec?
	local p = PARKS[parkId]
	return if p then p.spec else nil
end

function NeighborhoodParks.getParkSpecs(): { [string]: NeighborhoodParkSpec }
	local out: { [string]: NeighborhoodParkSpec } = {}
	for id, p in PARKS do
		out[id] = p.spec
	end
	return out
end

function NeighborhoodParks.isVerifiedInCadastral(parkId: string): boolean
	local p = PARKS[parkId]
	return if p then p.cadastralVerified else false
end

function NeighborhoodParks.localToWorld(parkId: string, lx: number, lz: number): (number, number)
	local p = PARKS[parkId]
	if not p then
		return lx, lz
	end
	return localToWorld(p, lx, lz)
end

function NeighborhoodParks.containsPoint(
	parkId: string,
	xM: number,
	zM: number,
	insetM: number?
): boolean
	if parkId == PlaygroundTypes.PLAYGROUND_ID then
		return ParkParcel.containsPoint(xM, zM, insetM)
	end
	local p = PARKS[parkId]
	if not p then
		return false
	end
	local ins = insetM or 0
	return signedInset(p, xM, zM) >= ins
end

function NeighborhoodParks.clampPoint(
	parkId: string,
	xM: number,
	zM: number,
	insetM: number?
): (number, number)
	if parkId == PlaygroundTypes.PLAYGROUND_ID then
		return ParkParcel.clampPoint(xM, zM, insetM)
	end
	local p = PARKS[parkId]
	if not p then
		return xM, zM
	end
	local ins = insetM or 0.5
	if xM ~= xM or zM ~= zM or math.abs(xM) == math.huge or math.abs(zM) == math.huge then
		return p.spec.centroidX, p.spec.centroidZ
	end
	local x = xM
	local z = zM
	for _ = 1, 5 do
		local moved = false
		for _, e in p.edges do
			local d = (x - e.ax) * e.nx + (z - e.az) * e.nz
			if d < ins then
				local push = ins - d
				x += e.nx * push
				z += e.nz * push
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	if p.exclusion ~= nil then
		local ex = p.exclusion
		local lx, lz = worldToLocal(p, x, z)
		local limX = ex.maxLx + ins
		local limZ = ex.minLz - ins
		if lx < limX and lz > limZ then
			if (limX - lx) <= (lz - limZ) then
				lx = limX
			else
				lz = limZ
			end
			x, z = localToWorld(p, lx, lz)
		end
	end
	return x, z
end

-- ── 파트·유니온 유틸리티 ──────────────────────────────────────

local function addBox(
	parent: Instance,
	name: string,
	role: string,
	sizeM: Vector3,
	posM: Vector3,
	rotY: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
): Part
	local part = Geometry.box({
		name = name,
		size = sizeM,
		position = posM,
		color = color,
		parent = parent,
		material = material,
		rotationY = rotY,
		canCollide = canCollide,
		castShadow = castShadow,
	})
	part:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
	return part
end

local function makeRawPart(
	parent: Instance,
	sizeM: Vector3,
	cfM: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.Size = sizeM * SPM
	p.CFrame = CFrame.new(cfM.Position * SPM) * cfM.Rotation
	p.Parent = parent
	return p
end

-- 여러 반복 조각을 단일 UnionOperation 으로 결합한다(Dress.weld 패턴, 비스튜디오 폴백 포함).
local function weldPieces(
	pieces: { BasePart },
	parent: Instance,
	name: string,
	role: string,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean,
	castShadow: boolean
): (BasePart?, number)
	if #pieces == 0 then
		return nil, 0
	end
	if #pieces == 1 then
		local single = pieces[1]
		single.Name = name
		single.Color = color
		single.Material = material
		single.CanCollide = canCollide
		single.CastShadow = castShadow
		single:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
		single.Parent = parent
		return single, 1
	end
	local first = pieces[1]
	local rest: { BasePart } = {}
	for i = 2, #pieces do
		table.insert(rest, pieces[i])
	end
	local ok, union = pcall(function()
		return first:UnionAsync(rest, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
	end)
	if ok and union then
		for _, p in pieces do
			p:Destroy()
		end
		union.Name = name
		union.UsePartColor = true
		union.Color = color
		union.Material = material
		union.Anchored = true
		union.CanCollide = canCollide
		union.CanTouch = false
		union.CastShadow = castShadow
		union:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
		union.Parent = parent
		return union, 1
	end
	for _, p in pieces do
		p.Name = name
		p.Color = color
		p.Material = material
		p.CanCollide = canCollide
		p.CastShadow = castShadow
		p:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
		p.Parent = parent
	end
	return first, #pieces
end

local function addLocalDisc(
	park: ParkInternal,
	parent: Instance,
	name: string,
	role: string,
	lx: number,
	lz: number,
	radiusM: number,
	topY: number,
	thickM: number,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean
): Part?
	local wx, wz = localToWorld(park, lx, lz)
	local avail = signedInset(park, wx, wz) - 0.65
	if avail < 0.45 then
		return nil
	end
	local safeR = math.min(radiusM, avail)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(thickM, safeR * 2, safeR * 2) * SPM
	p.CFrame = CFrame.new(Vector3.new(wx, topY - thickM * 0.5, wz) * SPM)
		* CFrame.Angles(0, 0, math.rad(90))
	p.Color = color
	p.Material = material
	p.CanCollide = canCollide
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute(PlaygroundTypes.ATTR.ROLE, role)
	p.Parent = parent
	return p
end

local function parkFrame(park: ParkInternal, lx: number, lz: number, yM: number): CFrame
	local wx, wz = localToWorld(park, lx, lz)
	return CFrame.new(wx, yM, wz) * CFrame.Angles(0, math.rad(park.spec.parcelRotY), 0)
end

-- ── 1) 모래 놀이터 코트 + 외곽 연석 링 + 소나무 마운딩 ───────

local function buildSandCourtAndBerms(park: ParkInternal, parent: Instance): number
	local parts = 0

	-- 1a) 대형 타원 모래놀이터 (로드뷰 실측: 254-2 남동/중앙, 320-1 서/중앙)
	local sandCenterLx: number, sandCenterLz: number, sandRx: number, sandRz: number
	local curbCol: Color3
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		sandCenterLx, sandCenterLz, sandRx, sandRz = 32.5, 22.8, 10.6, 8.8
		curbCol = COLORS.sandCurbStone
		local sandPads = {
			{ tag = "Center", lx = 32.5, lz = 22.8, r = 8.8, y = SAND_TOP_Y },
			{ tag = "WestLobe", lx = 26.8, lz = 22.8, r = 6.2, y = SAND_TOP_Y - 0.004 },
			{ tag = "EastLobe", lx = 37.8, lz = 22.6, r = 6.4, y = SAND_TOP_Y - 0.004 },
		}
		for _, sd in sandPads do
			local p = addLocalDisc(
				park,
				parent,
				"SandCourt_" .. sd.tag,
				ROLES.EPDM,
				sd.lx,
				sd.lz,
				sd.r,
				sd.y,
				0.044,
				COLORS.sandCourt,
				Enum.Material.Sand,
				true
			)
			if p then
				parts += 1
			end
		end
	else
		sandCenterLx, sandCenterLz, sandRx, sandRz = 8.6, 25.2, 8.6, 10.8
		curbCol = COLORS.sandCurbTerracotta
		local sandPads = {
			{ tag = "Center", lx = 8.6, lz = 25.2, r = 8.4, y = SAND_TOP_Y },
			{ tag = "NorthLobe", lx = 8.4, lz = 18.8, r = 6.2, y = SAND_TOP_Y - 0.004 },
			{ tag = "SouthLobe", lx = 8.0, lz = 31.4, r = 6.0, y = SAND_TOP_Y - 0.004 },
		}
		for _, sd in sandPads do
			local p = addLocalDisc(
				park,
				parent,
				"SandCourt_" .. sd.tag,
				ROLES.EPDM,
				sd.lx,
				sd.lz,
				sd.r,
				sd.y,
				0.044,
				COLORS.sandCourt,
				Enum.Material.Sand,
				true
			)
			if p then
				parts += 1
			end
		end
	end

	-- 1b) 모래놀이터 테두리 연석 링 (장식용 2.6cm 단차, CanCollide=false → 1개 유니온으로 용접해 보행 걸림 0)
	local curbPieces: { BasePart } = {}
	local segs = 20
	for i = 0, segs - 1 do
		local a0 = (i / segs) * math.pi * 2
		local a1 = ((i + 1) / segs) * math.pi * 2
		local x0 = sandCenterLx + math.cos(a0) * sandRx
		local z0 = sandCenterLz + math.sin(a0) * sandRz
		local x1 = sandCenterLx + math.cos(a1) * sandRx
		local z1 = sandCenterLz + math.sin(a1) * sandRz
		local wx0, wz0 = localToWorld(park, x0, z0)
		local wx1, wz1 = localToWorld(park, x1, z1)
		if signedInset(park, (wx0 + wx1) * 0.5, (wz0 + wz1) * 0.5) < 0.9 then
			continue
		end
		local segLen = math.sqrt((wx1 - wx0) ^ 2 + (wz1 - wz0) ^ 2) + 0.08
		local p0 = Vector3.new(wx0, 0.095, wz0)
		local p1 = Vector3.new(wx1, 0.095, wz1)
		local cf = CFrame.lookAt((p0 + p1) * 0.5, p1)
		table.insert(
			curbPieces,
			makeRawPart(
				parent,
				Vector3.new(0.28, 0.042, segLen),
				cf,
				curbCol,
				Enum.Material.Concrete,
				nil
			)
		)
	end
	local _, curbParts = weldPieces(
		curbPieces,
		parent,
		"SandCourtCurb",
		ROLES.GROUND,
		curbCol,
		Enum.Material.Concrete,
		false,
		false
	)
	parts += curbParts

	-- 1c) 로드뷰 실측 소나무 마운딩 (단차 <= 0.25m, 0.45m 보행 제한 충족 + 5월 잔디/솔잎 질감)
	local berms: { { tag: string, lx: number, lz: number, r: number, y: number, col: Color3 } }
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		berms = {
			-- 북서측 소나무 언덕 (강남3길 변)
			{ tag = "NW_Base", lx = 10.2, lz = 4.2, r = 6.2, y = 0.24, col = COLORS.bermGrass },
			{ tag = "NW_Top", lx = 10.2, lz = 3.8, r = 3.8, y = 0.44, col = COLORS.bermPineSoil },
			{ tag = "NMid_Base", lx = 19.5, lz = 3.6, r = 3.4, y = 0.22, col = COLORS.bermGrass },
			-- 북동측 소나무 언덕 (계단 동쪽)
			{ tag = "NE_Base", lx = 41.2, lz = 4.6, r = 6.0, y = 0.24, col = COLORS.bermGrass },
			{ tag = "NE_Top", lx = 41.8, lz = 4.2, r = 3.6, y = 0.44, col = COLORS.bermPineSoil },
			-- 동측 소나무 잔디 언덕
			{ tag = "E_Base", lx = 46.5, lz = 26.5, r = 4.2, y = 0.22, col = COLORS.bermGrass },
		}
	else
		berms = {
			-- 북동·동측 부채꼴 소나무 마운딩 (강남11길~동남 곡선)
			{ tag = "NE_Base", lx = 28.5, lz = 5.4, r = 6.6, y = 0.26, col = COLORS.bermGrass },
			{ tag = "NE_Top", lx = 30.0, lz = 5.0, r = 4.2, y = 0.48, col = COLORS.bermPineSoil },
			{ tag = "E_Base", lx = 39.2, lz = 11.2, r = 7.4, y = 0.28, col = COLORS.bermGrass },
			{ tag = "E_Mid", lx = 39.5, lz = 11.0, r = 5.2, y = 0.52, col = COLORS.bermPineSoil },
			{ tag = "E_Crest", lx = 39.6, lz = 10.6, r = 3.0, y = 0.72, col = COLORS.bermGrass },
			{ tag = "SE_Base", lx = 34.5, lz = 21.8, r = 5.8, y = 0.26, col = COLORS.bermGrass },
			{ tag = "SE_Top", lx = 34.8, lz = 21.5, r = 3.4, y = 0.46, col = COLORS.bermPineSoil },
		}
	end
	for _, bm in berms do
		local p = addLocalDisc(
			park,
			parent,
			"Berm_" .. bm.tag,
			ROLES.GROUND,
			bm.lx,
			bm.lz,
			bm.r,
			bm.y,
			bm.y - GRASS_TOP_Y + 0.04,
			bm.col,
			Enum.Material.Grass,
			true
		)
		if p then
			parts += 1
		end
	end

	-- 1d) Park_320_1 마운딩 경사 조경석 (로드뷰 m918YaL / _Wmdu5u / DSeAYId 실측)
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_320_1 then
		local boulders = {
			{ lx = 25.5, lz = 7.8, s = Vector3.new(0.95, 0.55, 0.75), y = 0.24, r = 18 },
			{ lx = 33.0, lz = 8.4, s = Vector3.new(1.15, 0.65, 0.85), y = 0.36, r = 42 },
			{ lx = 41.2, lz = 15.2, s = Vector3.new(1.05, 0.60, 0.82), y = 0.38, r = 75 },
			{ lx = 36.8, lz = 18.8, s = Vector3.new(0.88, 0.48, 0.72), y = 0.34, r = 112 },
			{ lx = 31.2, lz = 24.8, s = Vector3.new(0.92, 0.52, 0.74), y = 0.26, r = 15 },
			{ lx = 27.6, lz = 32.8, s = Vector3.new(0.85, 0.46, 0.68), y = 0.18, r = 64 },
		}
		for i, b in boulders do
			local wx, wz = localToWorld(park, b.lx, b.lz)
			if signedInset(park, wx, wz) >= 1.6 then
				addBox(
					parent,
					string.format("LandscapeBoulder_%d", i),
					ROLES.PROP,
					b.s,
					Vector3.new(wx, b.y, wz),
					park.spec.parcelRotY + b.r,
					COLORS.boulderGrey,
					Enum.Material.Rock,
					true,
					true
				)
				parts += 1
			end
		end
	end

	return parts
end

-- ── 2) 산책로·진입로·북측 붉은 벽돌 계단 (Park_254_2) ────────

local function buildPaths(park: ParkInternal, parent: Instance): number
	local parts = 0
	local polylines: { { { number } } }
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		polylines = {
			-- 북측 붉은벽돌 계단 → 팔각정자/모래코트 북변 → 남측 주출입구(강남4길)
			{
				{ 30.5, 5.8 },
				{ 28.5, 11.5 },
				{ 22.0, 14.2 },
				{ 20.5, 22.0 },
				{ 21.8, 30.2 },
				{ 32.5, 33.2 },
				{ 32.5, 38.6 },
			},
			-- 팔각정자 ↔ 서측 운동구간 연결
			{ { 22.0, 14.2 }, { 15.5, 16.0 }, { 11.5, 16.5 } },
			-- 모래코트 북동변 → 동측 분리수거장 진입구
			{ { 28.5, 11.5 }, { 39.5, 12.2 }, { 47.8, 13.5 } },
			-- 남측 출입구 → 동측 산책로 연결
			{ { 32.5, 33.2 }, { 42.5, 31.8 }, { 44.5, 22.5 }, { 44.5, 13.5 } },
		}
	else
		polylines = {
			-- 북서 개방 진입로 → 북동 운동기구 산책로 → 팔각정자 → 남서 출입구
			{
				{ -1.8, 7.5 },
				{ 6.0, 7.6 },
				{ 15.5, 8.8 },
				{ 21.5, 14.5 },
				{ 22.0, 22.5 },
				{ 19.5, 34.5 },
				{ 12.5, 38.2 },
				{ 9.5, 43.8 },
			},
			-- 북측 운동구간 출입구 → 북동 산책로
			{ { 6.0, 1.0 }, { 6.0, 7.6 } },
			-- 북서 진입로 → 서측 모래코트 외곽 → 남서 출입구
			{ { 6.0, 7.6 }, { 1.8, 14.2 }, { 1.5, 25.0 }, { 2.4, 36.2 }, { 9.5, 39.5 } },
		}
	end

	local segIdx = 0
	for _, line in polylines do
		for i = 1, #line - 1 do
			segIdx += 1
			local a = line[i]
			local b = line[i + 1]
			local ax, az = localToWorld(park, a[1], a[2])
			local bx, bz = localToWorld(park, b[1], b[2])
			local dx = bx - ax
			local dz = bz - az
			local len = math.sqrt(dx * dx + dz * dz)
			if len < 0.25 then
				continue
			end
			local mx = (ax + bx) * 0.5
			local mz = (az + bz) * 0.5
			local rotY = math.deg(math.atan2(-dz, dx))
			addBox(
				parent,
				string.format("PathSeg_%d", segIdx),
				ROLES.GROUND,
				Vector3.new(len, 0.04, 1.95),
				Vector3.new(mx, PATH_TOP_Y - 0.02, mz),
				rotY,
				COLORS.pathConcrete,
				Enum.Material.Concrete,
				true,
				false
			)
			parts += 1
			if i > 1 then
				local jt = addLocalDisc(
					park,
					parent,
					string.format("PathJoint_%d", segIdx),
					ROLES.GROUND,
					a[1],
					a[2],
					1.02,
					PATH_TOP_Y - 0.004,
					0.04,
					COLORS.pathConcrete,
					Enum.Material.Concrete,
					true
				)
				if jt then
					parts += 1
				end
			end
		end
	end

	-- Park_254_2 북측 붉은 벽돌 진입 계단/경사로 (0J4OFNj 실측: 좌우 붉은 벽돌 연석 + 완만 단차)
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		local rotY = park.spec.parcelRotY
		local wx, wz = localToWorld(park, 30.5, 3.2)
		addBox(
			parent,
			"NorthBrickEntryWalk",
			ROLES.GROUND,
			Vector3.new(3.6, 0.052, 5.4),
			Vector3.new(wx, PATH_TOP_Y + 0.004 - 0.026, wz),
			rotY,
			COLORS.brickRed,
			Enum.Material.Brick,
			true,
			false
		)
		parts += 1
		-- 좌우 붉은 벽돌 측면 옹벽 연석 (마운딩과 진입로 경계 마감)
		for _, sx in { -1.92, 1.92 } do
			local cx, cz = localToWorld(park, 30.5 + sx, 3.2)
			addBox(
				parent,
				"NorthBrickCheekWall",
				ROLES.GROUND,
				Vector3.new(0.26, 0.38, 5.4),
				Vector3.new(cx, GRASS_TOP_Y + 0.19, cz),
				rotY,
				COLORS.brickRed,
				Enum.Material.Brick,
				true,
				true
			)
			parts += 1
		end
	end

	-- 야외 운동기구 바닥 패드
	local fz = park.spec.zones.fitnessZone
	if fz then
		addBox(
			parent,
			"FitnessPad",
			ROLES.GROUND,
			Vector3.new(fz.width, 0.044, fz.depth),
			Vector3.new(fz.cx, PATH_TOP_Y + 0.006 - 0.022, fz.cz),
			fz.rotationY,
			COLORS.pathConcrete,
			Enum.Material.Concrete,
			true,
			false
		)
		parts += 1
	end

	return parts
end

-- ── 3) 용접 녹색 메쉬펜스 (로드뷰 실측, 1패널=1UnionOperation 복제) ──

local function isNearGate(park: ParkInternal, wx: number, wz: number): boolean
	for _, g in park.spec.gates do
		local dx = wx - g.x
		local dz = wz - g.z
		if math.sqrt(dx * dx + dz * dz) < g.widthM * 0.5 + 0.65 then
			return true
		end
	end
	return false
end

local function isInExclusion(park: ParkInternal, wx: number, wz: number, padM: number): boolean
	if park.exclusion == nil then
		return false
	end
	local ex = park.exclusion
	local lx, lz = worldToLocal(park, wx, wz)
	return lx >= ex.minLx - padM
		and lx <= ex.maxLx + padM
		and lz >= ex.minLz - padM
		and lz <= ex.maxLz + padM
end

local FENCE_TEMPLATE_LEN = 3.6
local FENCE_HEIGHT = 0.98

local function createMeshFenceTemplate(parent: Instance): BasePart?
	-- 첫 파트를 회전 없는 가로 레일(로컬 +X=길이, +Y=높이)로 두어 UnionAsync 축이 월드 축과 일치하게 한다.
	local pieces: { BasePart } = {
		makeRawPart(
			parent,
			Vector3.new(FENCE_TEMPLATE_LEN, 0.032, 0.032),
			CFrame.new(0, 0.52, 0),
			COLORS.meshFenceGreen,
			Enum.Material.Metal,
			nil
		),
		makeRawPart(
			parent,
			Vector3.new(FENCE_TEMPLATE_LEN, 0.032, 0.032),
			CFrame.new(0, 0.16, 0),
			COLORS.meshFenceGreen,
			Enum.Material.Metal,
			nil
		),
		makeRawPart(
			parent,
			Vector3.new(FENCE_TEMPLATE_LEN, 0.032, 0.032),
			CFrame.new(0, 0.88, 0),
			COLORS.meshFenceGreen,
			Enum.Material.Metal,
			nil
		),
	}
	-- 좌·우 원통형 녹색 지주 2개
	for _, sx in { -FENCE_TEMPLATE_LEN * 0.5 + 0.04, FENCE_TEMPLATE_LEN * 0.5 - 0.04 } do
		table.insert(
			pieces,
			makeRawPart(
				parent,
				Vector3.new(FENCE_HEIGHT + 0.06, 0.075, 0.075),
				CFrame.new(sx, (FENCE_HEIGHT + 0.06) * 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
				COLORS.meshFenceGreen,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			)
		)
	end
	-- 세로 메쉬 격자 11가닥
	local bars = 11
	for bi = 1, bars do
		local bx = -FENCE_TEMPLATE_LEN * 0.5 + (bi / (bars + 1)) * FENCE_TEMPLATE_LEN
		table.insert(
			pieces,
			makeRawPart(
				parent,
				Vector3.new(0.024, 0.78, 0.024),
				CFrame.new(bx, 0.52, 0),
				COLORS.meshFenceGreen,
				Enum.Material.Metal,
				nil
			)
		)
	end
	local u = weldPieces(
		pieces,
		parent,
		"GreenMeshFencePanel",
		ROLES.FENCE,
		COLORS.meshFenceGreen,
		Enum.Material.Metal,
		true,
		false
	)
	return u
end

local function buildFenceAndGates(park: ParkInternal, parent: Instance): number
	local parts = 0
	local baseY = park.spec.grassTopY
	local insetM = 0.45

	local template = createMeshFenceTemplate(parent)
	local useUnion = template ~= nil and template:IsA("UnionOperation")
	local baseSize = if template then template.Size else Vector3.zero
	local centerYOffset = if template then template.Position.Y / SPM else FENCE_HEIGHT * 0.5
	if template and not useUnion then
		-- 비스튜디오 폴백: createMeshFenceTemplate 가 남긴 조각을 정리하고 2파트 세그먼트로 대체한다.
		for _, child in parent:GetChildren() do
			if child.Name == "GreenMeshFencePanel" then
				child:Destroy()
			end
		end
		template = nil
	end

	for ei, e in park.edges do
		local steps = math.max(1, math.floor(e.length / 3.8 + 0.5))
		local segLen = e.length / steps
		local dx = (e.bx - e.ax) / e.length
		local dz = (e.bz - e.az) / e.length
		local rotY = math.deg(math.atan2(-dz, dx))

		for si = 1, steps do
			local tMid = (si - 0.5) / steps
			local mx = e.ax + (e.bx - e.ax) * tMid + e.nx * insetM
			local mz = e.az + (e.bz - e.az) * tMid + e.nz * insetM
			if isNearGate(park, mx, mz) or isInExclusion(park, mx, mz, 0.35) then
				continue
			end
			if useUnion and template then
				local panel = template:Clone()
				panel.Name = string.format("MeshFence_%d_%d", ei, si)
				local scaleX = math.clamp((segLen - 0.04) / FENCE_TEMPLATE_LEN, 0.4, 1.5)
				panel.Size = Vector3.new(baseSize.X * scaleX, baseSize.Y, baseSize.Z)
				panel.CFrame = CFrame.new(Vector3.new(mx, baseY + centerYOffset, mz) * SPM)
					* CFrame.Angles(0, math.rad(rotY), 0)
				panel:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.FENCE)
				panel.Parent = parent
				parts += 1
			else
				addBox(
					parent,
					string.format("MeshFenceRail_%d_%d", ei, si),
					ROLES.FENCE,
					Vector3.new(math.max(0.8, segLen - 0.10), 0.78, 0.05),
					Vector3.new(mx, baseY + 0.54, mz),
					rotY,
					COLORS.meshFenceGreen,
					Enum.Material.Metal,
					true,
					false
				)
				addBox(
					parent,
					string.format("MeshFencePost_%d_%d", ei, si),
					ROLES.FENCE,
					Vector3.new(0.08, 1.02, 0.08),
					Vector3.new(mx, baseY + 0.51, mz),
					rotY,
					COLORS.meshFenceGreen,
					Enum.Material.Metal,
					true,
					false
				)
				parts += 2
			end
		end
	end

	-- 템플릿 원본은 제거
	if template then
		template:Destroy()
	end

	-- 출입구 양측 녹색 말단 지주 (개방 출입구 표시, 별도 거대 아치 없음 — 로드뷰 실측)
	for _, g in park.spec.gates do
		local rad = math.rad(g.rotationY)
		local rx, rz = math.cos(rad), -math.sin(rad)
		local halfW = g.widthM * 0.5
		for _, side in { -1, 1 } do
			local px = g.x + rx * side * halfW
			local pz = g.z + rz * side * halfW
			if signedInset(park, px, pz) >= 0.25 then
				addBox(
					parent,
					g.name .. "_EndPost",
					ROLES.FENCE,
					Vector3.new(0.10, 1.06, 0.10),
					Vector3.new(px, baseY + 0.53, pz),
					g.rotationY,
					COLORS.meshFenceGreen,
					Enum.Material.Metal,
					true,
					false
				)
				parts += 1
			end
		end
	end

	return parts
end

-- ── 4) 전통 한국형 팔각정자 (두 공원 모두 로드뷰 실측, 지붕·난간 용접) ──

local function buildOctagonalPavilion(park: ParkInternal, parent: Instance): number
	local pg = park.spec.zones.pavilion
	if not pg then
		return 0
	end
	local parts = 0
	local baseY = PATH_TOP_Y
	local deckTopY = baseY + 0.36 -- 0.456m, 계단 1단(0.18m) 경유로 쾌적 보행
	local pillarH = 2.48
	local radius = 2.45
	local rotRad = math.rad(pg.rotationY)

	local pavM = Instance.new("Model")
	pavM.Name = pg.name
	pavM.Parent = parent

	-- 1) 목재 팔각 바닥 데크 (원통 1파트) + 진입 계단 1단 (남측 개방)
	local deck = Instance.new("Part")
	deck.Name = "PavilionDeck"
	deck.Anchored = true
	deck.Shape = Enum.PartType.Cylinder
	deck.Size = Vector3.new(0.14, radius * 2.08, radius * 2.08) * SPM
	deck.CFrame = CFrame.new(Vector3.new(pg.cx, deckTopY - 0.07, pg.cz) * SPM)
		* CFrame.Angles(0, 0, math.rad(90))
	deck.Color = COLORS.pavilionDeck
	deck.Material = Enum.Material.WoodPlanks
	deck.CanCollide = true
	deck.CastShadow = true
	deck:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
	deck.Parent = pavM
	parts += 1

	-- 하부 기초 받침 원통
	local baseCyl = Instance.new("Part")
	baseCyl.Name = "PavilionPlinth"
	baseCyl.Anchored = true
	baseCyl.Shape = Enum.PartType.Cylinder
	baseCyl.Size = Vector3.new(0.24, radius * 1.85, radius * 1.85) * SPM
	baseCyl.CFrame = CFrame.new(Vector3.new(pg.cx, baseY + 0.12, pg.cz) * SPM)
		* CFrame.Angles(0, 0, math.rad(90))
	baseCyl.Color = COLORS.stoneFooting
	baseCyl.Material = Enum.Material.Concrete
	baseCyl.CanCollide = true
	baseCyl.CastShadow = false
	baseCyl:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
	baseCyl.Parent = pavM
	parts += 1

	-- 출입구 계단 (254-2=남동쪽 놀이장 방향, 320-1=서쪽 놀이장 방향 개방)
	local openSideIdx = if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then 1 else 4
	local openAng = rotRad + (openSideIdx + 0.5) * (math.pi / 4)
	local stepX = pg.cx + math.cos(openAng) * (radius + 0.28)
	local stepZ = pg.cz + math.sin(openAng) * (radius + 0.28)
	addBox(
		pavM,
		"PavilionEntryStep",
		ROLES.PROP,
		Vector3.new(1.55, 0.18, 0.58),
		Vector3.new(stepX, baseY + 0.09, stepZ),
		math.deg(-openAng + math.pi * 0.5),
		COLORS.pavilionDeck,
		Enum.Material.WoodPlanks,
		true,
		false
	)
	parts += 1

	-- 2) 8개 주춧돌 + 8개 원목 기둥 (개별 유지해 내부 보행 공간 100% 개방)
	local corners: { Vector3 } = {}
	for i = 0, 7 do
		local a = rotRad + i * (math.pi / 4)
		local vx = pg.cx + math.cos(a) * radius
		local vz = pg.cz + math.sin(a) * radius
		corners[i + 1] = Vector3.new(vx, deckTopY, vz)

		local post = Instance.new("Part")
		post.Name = string.format("PavilionPillar_%d", i + 1)
		post.Anchored = true
		post.Shape = Enum.PartType.Cylinder
		post.Size = Vector3.new(pillarH, 0.22, 0.22) * SPM
		post.CFrame = CFrame.new(Vector3.new(vx, deckTopY + pillarH * 0.5, vz) * SPM)
			* CFrame.Angles(0, 0, math.rad(90))
		post.Color = COLORS.pavilionTimber
		post.Material = Enum.Material.Wood
		post.CanCollide = true
		post.CastShadow = true
		post:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
		post.Parent = pavM
		parts += 1
	end

	-- 3) 난간 패널 템플릿 1개 용접 → 출입구(openSideIdx) 제외 7면에 복제
	local edgeLen = 2 * radius * math.sin(math.pi / 8) - 0.14
	local railPieces: { BasePart } = {
		makeRawPart(
			pavM,
			Vector3.new(edgeLen, 0.08, 0.09),
			CFrame.new(0, 0.72, 0),
			COLORS.pavilionTimber,
			Enum.Material.Wood,
			nil
		),
		makeRawPart(
			pavM,
			Vector3.new(edgeLen, 0.06, 0.07),
			CFrame.new(0, 0.24, 0),
			COLORS.pavilionTimber,
			Enum.Material.Wood,
			nil
		),
	}
	for bi = 1, 4 do
		local bx = -edgeLen * 0.5 + (bi / 5) * edgeLen
		table.insert(
			railPieces,
			makeRawPart(
				pavM,
				Vector3.new(0.055, 0.52, 0.055),
				CFrame.new(bx, 0.48, 0),
				COLORS.pavilionTimber,
				Enum.Material.Wood,
				nil
			)
		)
	end
	local railTemplate = weldPieces(
		railPieces,
		pavM,
		"PavilionRailTemplate",
		ROLES.PROP,
		COLORS.pavilionTimber,
		Enum.Material.Wood,
		true,
		false
	)
	local useRailUnion = railTemplate ~= nil and railTemplate:IsA("UnionOperation")
	if railTemplate and not useRailUnion then
		for _, child in pavM:GetChildren() do
			if child.Name == "PavilionRailTemplate" then
				child:Destroy()
			end
		end
		railTemplate = nil
	end
	local railYOff = if railTemplate then railTemplate.Position.Y / SPM else 0.48
	for i = 0, 7 do
		if i == openSideIdx then
			continue
		end
		local p0 = corners[i + 1]
		local p1 = corners[((i + 1) % 8) + 1]
		local mid = (p0 + p1) * 0.5
		local segRotY = math.deg(math.atan2(-(p1.Z - p0.Z), p1.X - p0.X))
		if useRailUnion and railTemplate then
			local cloned = railTemplate:Clone()
			cloned.Name = string.format("PavilionRail_%d", i + 1)
			cloned.CFrame = CFrame.new(Vector3.new(mid.X, deckTopY + railYOff, mid.Z) * SPM)
				* CFrame.Angles(0, math.rad(segRotY), 0)
			cloned:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
			cloned.Parent = pavM
			parts += 1
		else
			addBox(
				pavM,
				string.format("PavilionRail_%d", i + 1),
				ROLES.PROP,
				Vector3.new(edgeLen, 0.62, 0.08),
				Vector3.new(mid.X, deckTopY + 0.44, mid.Z),
				segRotY,
				COLORS.pavilionTimber,
				Enum.Material.Wood,
				true,
				false
			)
			parts += 1
		end
	end
	if railTemplate then
		railTemplate:Destroy()
	end

	-- 4) 정자 내부 착석 가능 원목 벤치 3개 (출입구 맞은편 및 양옆)
	for _, offset in { 3, 4, 5 } do
		local si = (openSideIdx + offset) % 8
		local p0 = corners[si + 1]
		local p1 = corners[((si + 1) % 8) + 1]
		local mid = (p0 + p1) * 0.5
		local toCenter = Vector3.new(pg.cx - mid.X, 0, pg.cz - mid.Z).Unit
		local seatPos = Vector3.new(mid.X, deckTopY + 0.40, mid.Z) + toCenter * 0.38
		local seat = Instance.new("Seat")
		seat.Name = string.format("PavilionSeat_%d", offset)
		seat.Anchored = true
		seat.Size = Vector3.new(1.45, 0.08, 0.42) * SPM
		seat.CFrame = CFrame.lookAt(seatPos * SPM, (seatPos + toCenter) * SPM)
		seat.Color = COLORS.pavilionDeck
		seat.Material = Enum.Material.Wood
		seat:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
		seat.Parent = pavM
		parts += 1
	end

	-- 5) 전통 팔각 기와지붕 (다단 곡면 처마 + 8개 추녀마루 + 절병통 → 단일 UnionOperation 용접!)
	local roofBaseY = deckTopY + pillarH
	local apexY = roofBaseY + 1.52
	local eaveR = radius + 0.92
	local apex = Vector3.new(pg.cx, apexY, pg.cz)
	local roofPieces: { BasePart } = {
		makeRawPart(
			pavM,
			Vector3.new(0.24, eaveR * 1.94, eaveR * 1.94),
			CFrame.new(pg.cx, roofBaseY + 0.04, pg.cz) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.pavilionTile,
			Enum.Material.Slate,
			Enum.PartType.Cylinder
		),
		makeRawPart(
			pavM,
			Vector3.new(0.42, (eaveR * 0.76) * 2, (eaveR * 0.76) * 2),
			CFrame.new(pg.cx, roofBaseY + 0.36, pg.cz) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.pavilionTile,
			Enum.Material.Slate,
			Enum.PartType.Cylinder
		),
		makeRawPart(
			pavM,
			Vector3.new(0.42, (eaveR * 0.50) * 2, (eaveR * 0.50) * 2),
			CFrame.new(pg.cx, roofBaseY + 0.76, pg.cz) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.pavilionTile,
			Enum.Material.Slate,
			Enum.PartType.Cylinder
		),
		makeRawPart(
			pavM,
			Vector3.new(0.38, (eaveR * 0.25) * 2, (eaveR * 0.25) * 2),
			CFrame.new(pg.cx, roofBaseY + 1.14, pg.cz) * CFrame.Angles(0, 0, math.rad(90)),
			COLORS.pavilionTile,
			Enum.Material.Slate,
			Enum.PartType.Cylinder
		),
		makeRawPart(
			pavM,
			Vector3.new(0.44, 0.44, 0.44),
			CFrame.new(pg.cx, apexY + 0.08, pg.cz),
			COLORS.pavilionTile,
			Enum.Material.Slate,
			Enum.PartType.Ball
		),
	}
	for i = 0, 7 do
		local aCorner = rotRad + i * (math.pi / 4)
		local cornerPt = Vector3.new(
			pg.cx + math.cos(aCorner) * (eaveR + 0.22),
			roofBaseY - 0.06,
			pg.cz + math.sin(aCorner) * (eaveR + 0.22)
		)
		local hipLen = (cornerPt - apex).Magnitude
		table.insert(
			roofPieces,
			makeRawPart(
				pavM,
				Vector3.new(0.18, 0.20, hipLen),
				CFrame.lookAt((apex + cornerPt) * 0.5, cornerPt),
				COLORS.pavilionTile,
				Enum.Material.Slate,
				nil
			)
		)
	end
	local _, roofParts = weldPieces(
		roofPieces,
		pavM,
		"PavilionTileRoof",
		ROLES.PROP,
		COLORS.pavilionTile,
		Enum.Material.Slate,
		false,
		true
	)
	parts += roofParts

	return parts
end

-- ── 5) 야외 운동기구 클러스터 (하늘걷기·허리돌리기·윗몸일으키기·철봉) ──

local function buildFitnessZone(park: ParkInternal, parent: Instance): number
	local fz = park.spec.zones.fitnessZone
	if not fz then
		return 0
	end
	local parts = 0
	local baseY = PATH_TOP_Y + 0.008
	local rotY = fz.rotationY
	local fitM = Instance.new("Model")
	fitM.Name = fz.name
	fitM.Parent = parent

	-- 1) 하늘걷기 (Air Walker)
	local function addAirWalker(offX: number, offZ: number)
		local cf = parkFrame(park, fz.localX + offX, fz.localZ + offZ, baseY)
		local pieces: { BasePart } = {
			makeRawPart(
				fitM,
				Vector3.new(0.95, 0.08, 0.65),
				cf * CFrame.new(0, 0.04, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.11, 1.38, 0.11),
				cf * CFrame.new(0, 0.72, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.75, 0.08, 0.08),
				cf * CFrame.new(0, 1.38, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.06, 0.96, 0.06),
				cf * CFrame.new(-0.30, 0.88, 0.06),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.06, 0.96, 0.06),
				cf * CFrame.new(0.30, 0.88, -0.06),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
		}
		local _, n = weldPieces(
			pieces,
			fitM,
			"FitnessAirWalker",
			ROLES.PROP,
			COLORS.fitnessWhite,
			Enum.Material.Metal,
			true,
			true
		)
		parts += n
		local pA = cf * CFrame.new(-0.30, 0.34, 0.08)
		local pB = cf * CFrame.new(0.30, 0.34, -0.08)
		addBox(
			fitM,
			"AirWalkerPedalL",
			ROLES.PROP,
			Vector3.new(0.16, 0.06, 0.32),
			pA.Position,
			rotY,
			COLORS.fitnessAccent,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		addBox(
			fitM,
			"AirWalkerPedalR",
			ROLES.PROP,
			Vector3.new(0.16, 0.06, 0.32),
			pB.Position,
			rotY,
			COLORS.fitnessAccent,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		parts += 2
	end

	-- 2) 허리돌리기 (Waist Twister)
	local function addWaistTwister(offX: number, offZ: number)
		local cf = parkFrame(park, fz.localX + offX, fz.localZ + offZ, baseY)
		local pieces: { BasePart } = {
			makeRawPart(
				fitM,
				Vector3.new(0.12, 1.32, 0.12),
				cf * CFrame.new(0, 0.66, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.95, 0.07, 0.07),
				cf * CFrame.new(0, 1.12, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.06, 0.45, 0.45),
				cf * CFrame.new(-0.46, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			),
			makeRawPart(
				fitM,
				Vector3.new(0.06, 0.45, 0.45),
				cf * CFrame.new(0.46, 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			),
		}
		local _, n = weldPieces(
			pieces,
			fitM,
			"FitnessWaistTwister",
			ROLES.PROP,
			COLORS.fitnessWhite,
			Enum.Material.Metal,
			true,
			true
		)
		parts += n
	end

	-- 3) 윗몸일으키기 벤치 (Sit-Up Bench)
	local function addSitUpBench(offX: number, offZ: number)
		local cf = parkFrame(park, fz.localX + offX, fz.localZ + offZ, baseY)
		local pieces: { BasePart } = {
			makeRawPart(
				fitM,
				Vector3.new(0.10, 0.56, 0.48),
				cf * CFrame.new(-0.55, 0.28, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.10, 0.36, 0.48),
				cf * CFrame.new(0.55, 0.18, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(1.45, 0.08, 0.48),
				cf * CFrame.new(0, 0.46, 0) * CFrame.Angles(0, 0, math.rad(-10)),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
		}
		local _, n = weldPieces(
			pieces,
			fitM,
			"FitnessSitUpBench",
			ROLES.PROP,
			COLORS.fitnessAccent,
			Enum.Material.Metal,
			true,
			true
		)
		parts += n
	end

	-- 4) 철봉 (Pull-up Bars)
	local function addPullUpBars(offX: number, offZ: number)
		local cf = parkFrame(park, fz.localX + offX, fz.localZ + offZ, baseY)
		local pieces: { BasePart } = {
			makeRawPart(
				fitM,
				Vector3.new(0.09, 2.25, 0.09),
				cf * CFrame.new(-1.0, 1.125, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.09, 2.25, 0.09),
				cf * CFrame.new(0.0, 1.125, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(0.09, 1.80, 0.09),
				cf * CFrame.new(1.0, 0.90, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(1.06, 0.055, 0.055),
				cf * CFrame.new(-0.5, 2.20, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				fitM,
				Vector3.new(1.06, 0.055, 0.055),
				cf * CFrame.new(0.5, 1.75, 0),
				COLORS.fitnessWhite,
				Enum.Material.Metal,
				nil
			),
		}
		local _, n = weldPieces(
			pieces,
			fitM,
			"FitnessPullUpBars",
			ROLES.PROP,
			COLORS.fitnessWhite,
			Enum.Material.Metal,
			true,
			true
		)
		parts += n
	end

	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		addAirWalker(-1.8, 0.0)
		addWaistTwister(0.2, 0.0)
		addSitUpBench(2.0, 0.0)
	else
		addAirWalker(-3.4, 0.0)
		addWaistTwister(-1.2, 0.0)
		addSitUpBench(1.0, 0.0)
		addPullUpBars(3.4, 0.0)
	end

	return parts
end

-- ── 6) Park_254_2 실측 부속 시설 (소형 공원관리동 + 동측 분리수거장) ──

local function buildPark254Extras(park: ParkInternal, parent: Instance): number
	if park.spec.parkId ~= NeighborhoodParks.PARK_IDS.PARK_254_2 then
		return 0
	end
	local parts = 0
	local rotY = park.spec.parcelRotY

	-- 6a) 남서측 소형 공원관리동/창고 (Sd_3lGj 실측: 크림색 벽 + 청색 경사 금속 지붕 + 방범창)
	local shed = park.spec.zones.parkShed
	if shed then
		local baseY = GRASS_TOP_Y
		local shW, shH, shD = 4.6, 2.65, 3.1
		addBox(
			parent,
			"ParkShedBody",
			ROLES.PROP,
			Vector3.new(shW, shH, shD),
			Vector3.new(shed.cx, baseY + shH * 0.5, shed.cz),
			rotY,
			COLORS.shedWall,
			Enum.Material.Concrete,
			true,
			true
		)
		addBox(
			parent,
			"ParkShedRoof",
			ROLES.PROP,
			Vector3.new(shW + 0.36, 0.16, shD + 0.36),
			Vector3.new(shed.cx, baseY + shH + 0.10, shed.cz),
			rotY,
			COLORS.shedRoofBlue,
			Enum.Material.Metal,
			true,
			true
		)
		-- 남면 소형 창문 + 동면 출입문
		local rad = math.rad(rotY)
		local rx, rz = math.cos(rad), -math.sin(rad)
		local fx, fz = math.sin(rad), math.cos(rad)
		addBox(
			parent,
			"ParkShedWindowS",
			ROLES.PROP,
			Vector3.new(1.05, 0.62, 0.08),
			Vector3.new(
				shed.cx + fx * (shD * 0.5 + 0.03),
				baseY + 1.68,
				shed.cz + fz * (shD * 0.5 + 0.03)
			),
			rotY,
			COLORS.shedWindow,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		addBox(
			parent,
			"ParkShedDoorE",
			ROLES.PROP,
			Vector3.new(0.08, 2.05, 0.96),
			Vector3.new(
				shed.cx + rx * (shW * 0.5 + 0.03),
				baseY + 1.04,
				shed.cz + rz * (shW * 0.5 + 0.03)
			),
			rotY,
			COLORS.steelSilver,
			Enum.Material.Metal,
			false,
			false
		)
		parts += 4
	end

	-- 6b) 동측 친환경 분리수거장 + 청소도구함 + 녹색 의류수거함 (1Ehrp3l 실측, 로고·전화번호 0)
	local rec = park.spec.zones.recycleStation
	if rec then
		local baseY = PATH_TOP_Y
		local cf = parkFrame(park, rec.localX, rec.localZ, baseY)
		-- 분리수거 캐노피 프레임 + 지붕 (용접)
		local canopyPieces: { BasePart } = {
			makeRawPart(
				parent,
				Vector3.new(1.45, 0.08, 3.10),
				cf * CFrame.new(0, 2.15, -0.6),
				COLORS.recycleCanopy,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				parent,
				Vector3.new(0.08, 2.15, 0.08),
				cf * CFrame.new(-0.62, 1.075, -2.05),
				COLORS.metalDark,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				parent,
				Vector3.new(0.08, 2.15, 0.08),
				cf * CFrame.new(0.62, 1.075, -2.05),
				COLORS.metalDark,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				parent,
				Vector3.new(0.08, 2.15, 0.08),
				cf * CFrame.new(-0.62, 1.075, 0.85),
				COLORS.metalDark,
				Enum.Material.Metal,
				nil
			),
			makeRawPart(
				parent,
				Vector3.new(0.08, 2.15, 0.08),
				cf * CFrame.new(0.62, 1.075, 0.85),
				COLORS.metalDark,
				Enum.Material.Metal,
				nil
			),
		}
		local _, cn = weldPieces(
			canopyPieces,
			parent,
			"RecycleShelterCanopy",
			ROLES.PROP,
			COLORS.recycleCanopy,
			Enum.Material.Metal,
			false,
			true
		)
		parts += cn
		-- 분리수거함 2조 + 회색 청소도구함 + 녹색 의류수거함
		local binPositions = {
			{
				name = "RecycleBinBlock",
				off = Vector3.new(0, 0.56, -0.60),
				sz = Vector3.new(0.86, 1.12, 2.55),
				col = COLORS.recycleBinDark,
			},
			{
				name = "CleaningToolCabinet",
				off = Vector3.new(0, 0.78, 1.25),
				sz = Vector3.new(0.74, 1.56, 0.82),
				col = COLORS.recycleCabinet,
			},
			{
				name = "ClothesDropBox",
				off = Vector3.new(0, 0.72, 2.18),
				sz = Vector3.new(0.78, 1.44, 0.82),
				col = COLORS.clothesBinGreen,
			},
		}
		for _, bp in binPositions do
			local wp = (cf * CFrame.new(bp.off)).Position
			addBox(
				parent,
				bp.name,
				ROLES.PROP,
				bp.sz,
				wp,
				rotY,
				bp.col,
				Enum.Material.Metal,
				true,
				true
			)
			parts += 1
		end
	end

	return parts
end

-- ── 7) 5월 첫째 주 수목 (성숙 소나무 + 신록 벚나무/느티나무) ──

local function buildTrees(park: ParkInternal, parent: Instance): number
	local treeFolder = Instance.new("Model")
	treeFolder.Name = "ParkTrees"
	treeFolder.Parent = parent

	local sites: { { lx: number, lz: number, species: string, age: string, scale: number } }
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		sites = {
			-- 북측 마운딩 성숙 소나무 열 (강남3길 변)
			{ lx = 4.5, lz = 4.2, species = "pine", age = "mature", scale = 1.05 },
			{ lx = 10.5, lz = 3.8, species = "pine", age = "mature", scale = 1.12 },
			{ lx = 16.2, lz = 3.6, species = "pine", age = "mature", scale = 1.06 },
			{ lx = 25.2, lz = 4.0, species = "cherry", age = "mid", scale = 0.96 },
			{ lx = 36.5, lz = 3.8, species = "pine", age = "mature", scale = 1.10 },
			{ lx = 42.5, lz = 4.0, species = "pine", age = "mature", scale = 1.08 },
			{ lx = 46.8, lz = 5.2, species = "pine", age = "mature", scale = 1.02 },
			-- 동측 경계 성숙 소나무 열
			{ lx = 46.2, lz = 20.5, species = "pine", age = "mature", scale = 1.08 },
			{ lx = 46.8, lz = 27.5, species = "pine", age = "mature", scale = 1.12 },
			{ lx = 45.2, lz = 34.0, species = "pine", age = "mature", scale = 1.04 },
			-- 남측 주출입구 5월 신록 벚나무·느티나무
			{ lx = 38.5, lz = 35.8, species = "cherry", age = "mid", scale = 0.96 },
			{ lx = 27.5, lz = 35.6, species = "zelkova", age = "mid", scale = 0.94 },
			-- 서측 경계 소나무 (vw-102-016358 북측)
			{ lx = 3.8, lz = 11.5, species = "pine", age = "mature", scale = 1.06 },
			{ lx = 4.2, lz = 20.5, species = "pine", age = "mature", scale = 1.04 },
			{ lx = 14.8, lz = 23.0, species = "cherry", age = "mid", scale = 0.88 },
		}
	else
		sites = {
			-- 북동·동측 고지대 마운딩 성숙 소나무 숲
			{ lx = 24.5, lz = 4.5, species = "pine", age = "mature", scale = 1.08 },
			{ lx = 31.5, lz = 4.8, species = "pine", age = "mature", scale = 1.14 },
			{ lx = 38.5, lz = 6.0, species = "pine", age = "mature", scale = 1.10 },
			{ lx = 43.5, lz = 9.5, species = "pine", age = "mature", scale = 1.08 },
			{ lx = 38.5, lz = 14.5, species = "pine", age = "mature", scale = 1.14 },
			{ lx = 32.5, lz = 15.0, species = "pine", age = "mature", scale = 1.06 },
			{ lx = 36.5, lz = 21.5, species = "pine", age = "mature", scale = 1.10 },
			{ lx = 31.5, lz = 25.5, species = "pine", age = "mature", scale = 1.04 },
			-- 남·남동측 경계 소나무 + 활엽수
			{ lx = 25.0, lz = 34.5, species = "pine", age = "mature", scale = 1.06 },
			{ lx = 18.5, lz = 36.8, species = "pine", age = "mature", scale = 1.02 },
			{ lx = 12.0, lz = 41.0, species = "zelkova", age = "mid", scale = 0.94 },
			-- 서측(강남10길 변) 직립 소나무 열 (모래코트 외곽)
			{ lx = -0.6, lz = 13.5, species = "pine", age = "mature", scale = 1.06 },
			{ lx = -1.0, lz = 22.5, species = "pine", age = "mature", scale = 1.10 },
			{ lx = -1.2, lz = 32.5, species = "pine", age = "mature", scale = 1.08 },
			{ lx = -0.5, lz = 40.5, species = "cherry", age = "mid", scale = 0.92 },
			-- 북서 진입로 신록 활엽수
			{ lx = 2.5, lz = 6.2, species = "zelkova", age = "mid", scale = 0.96 },
			{ lx = 8.2, lz = 4.8, species = "cherry", age = "mid", scale = 0.92 },
		}
	end

	local seed = if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then 25402 else 32001
	local ctx: Util.Ctx = {
		root = treeFolder,
		opts = {},
		stats = {},
		total = 0,
		beams = 0,
		budget = 400,
		seed = seed,
		index = nil,
		clear = nil,
		features = {},
		shared = {},
	}
	local rng = Random.new(seed)
	local baseY = park.spec.grassTopY

	for _, t in sites do
		local wx, wz = localToWorld(park, t.lx, t.lz)
		if signedInset(park, wx, wz) < 1.8 then
			continue
		end
		local base = Vector3.new(wx, baseY, wz)
		if natureTreeBuilder ~= nil then
			natureTreeBuilder.build(ctx, treeFolder, t.species, base, rng, {
				age = t.age,
				scale = t.scale,
				detail = 3,
				stakes = false,
			})
		else
			Trees.tree(ctx, treeFolder, t.species, base, t.scale, 3, rng)
		end
	end

	local parts = 0
	for _, desc in treeFolder:GetDescendants() do
		if desc:IsA("BasePart") then
			if desc:GetAttribute(PlaygroundTypes.ATTR.ROLE) == nil then
				desc:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
			end
			parts += 1
		end
	end
	return parts
end

-- ── 8) 벤치 · 공원등 · 지진 옥외대피장소 표지판 · 공원 이용안내판 ──

local function buildBench(
	park: ParkInternal,
	parent: Instance,
	tag: string,
	lx: number,
	lz: number,
	rotOffset: number,
	baseY: number
): number
	local wx, wz = localToWorld(park, lx, lz)
	if signedInset(park, wx, wz) < 1.5 then
		return 0
	end
	local rotY = park.spec.parcelRotY + rotOffset
	local rad = math.rad(rotY)
	local rx, rz = math.cos(rad), -math.sin(rad)
	local fx, fz = math.sin(rad), math.cos(rad)

	-- Seat 는 로컬 -Z 를 향하므로 등받이(-Z) 반대쪽인 바깥(+Z)을 바라보도록 +math.pi 회전
	local seat = Instance.new("Seat")
	seat.Name = "ParkBenchSeat_" .. tag
	seat.Anchored = true
	seat.Size = Vector3.new(1.85, 0.09, 0.46) * SPM
	seat.CFrame = CFrame.new(Vector3.new(wx, baseY + 0.44, wz) * SPM)
		* CFrame.Angles(0, rad + math.pi, 0)
	seat.Color = COLORS.benchWood
	seat.Material = Enum.Material.Wood
	seat:SetAttribute(PlaygroundTypes.ATTR.ROLE, ROLES.PROP)
	seat.Parent = parent

	addBox(
		parent,
		"ParkBenchBack_" .. tag,
		ROLES.PROP,
		Vector3.new(1.85, 0.40, 0.07),
		Vector3.new(wx - fx * 0.21, baseY + 0.72, wz - fz * 0.21),
		rotY,
		COLORS.benchWood,
		Enum.Material.Wood,
		true,
		false
	)
	for _, sx in { -0.78, 0.78 } do
		addBox(
			parent,
			"ParkBenchLeg_" .. tag,
			ROLES.PROP,
			Vector3.new(0.08, 0.42, 0.42),
			Vector3.new(wx + rx * sx, baseY + 0.21, wz + rz * sx),
			rotY,
			COLORS.metalDark,
			Enum.Material.Metal,
			true,
			false
		)
	end
	return 4
end

local function buildEarthquakeSignAndAddress(park: ParkInternal, parent: Instance): number
	local eq = park.spec.zones.eqSign
	if not eq then
		return 0
	end
	local parts = 0
	local baseY = GRASS_TOP_Y
	local rotY = if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2
		then park.spec.parcelRotY
		else park.spec.parcelRotY + 180
	local rad = math.rad(rotY)
	local rx, rz = math.cos(rad), -math.sin(rad)

	-- 지진 옥외대피장소 표지판 (로드뷰 MZalrQb / NGQkakv 실측, 전화번호·로고 0건)
	local bwM, bhM = 1.48, 0.94
	for _, sx in { -0.52, 0.52 } do
		addBox(
			parent,
			"EqSignPost",
			ROLES.PROP,
			Vector3.new(0.075, 2.35, 0.075),
			Vector3.new(eq.cx + rx * sx, baseY + 1.175, eq.cz + rz * sx),
			rotY,
			COLORS.steelSilver,
			Enum.Material.Metal,
			true,
			true
		)
		parts += 1
	end
	local panel = addBox(
		parent,
		"EarthquakeAssemblyBoard",
		ROLES.PROP,
		Vector3.new(bwM, bhM, 0.05),
		Vector3.new(eq.cx, baseY + 2.02, eq.cz),
		rotY,
		COLORS.eqYellow,
		Enum.Material.SmoothPlastic,
		false,
		true
	)
	parts += 1

	-- 캔버스 단변 112px (HANDOVER §6 TextScaled 100px 제한 준수)
	local ch = 112
	local cw = math.floor(ch * (bwM / bhM) + 0.5)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = "EqGui_" .. face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(cw, ch)
		gui.MaxDistance = 95
		gui.LightInfluence = 0.88
		gui.ClipsDescendants = true
		gui.Parent = panel

		local bg = Instance.new("Frame")
		bg.Name = "FrameYellow"
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = COLORS.eqYellow
		bg.BorderSizePixel = 0
		bg.Parent = gui

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Size = UDim2.fromScale(0.92, 0.26)
		title.Position = UDim2.fromScale(0.04, 0.04)
		title.BackgroundTransparency = 1
		title.Text = "지진 옥외대피장소"
		title.TextWrapped = true
		title.TextScaled = true
		title.TextColor3 = COLORS.boardText
		title.FontFace = Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
		title.Parent = bg

		local inner = Instance.new("Frame")
		inner.Name = "InnerCard"
		inner.Size = UDim2.fromScale(0.92, 0.62)
		inner.Position = UDim2.fromScale(0.04, 0.33)
		inner.BackgroundColor3 = COLORS.eqPanel
		inner.BorderSizePixel = 0
		inner.Parent = bg

		local badge = Instance.new("Frame")
		badge.Name = "SafeBadge"
		badge.Size = UDim2.fromScale(0.28, 0.84)
		badge.Position = UDim2.fromScale(0.04, 0.08)
		badge.BackgroundColor3 = COLORS.eqGreen
		badge.BorderSizePixel = 0
		badge.Parent = inner

		local badgeLbl = Instance.new("TextLabel")
		badgeLbl.Name = "BadgeText"
		badgeLbl.Size = UDim2.fromScale(0.90, 0.80)
		badgeLbl.Position = UDim2.fromScale(0.05, 0.10)
		badgeLbl.BackgroundTransparency = 1
		badgeLbl.Text = "대피"
		badgeLbl.TextWrapped = true
		badgeLbl.TextScaled = true
		badgeLbl.TextColor3 = Color3.fromRGB(250, 252, 248)
		badgeLbl.FontFace =
			Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
		badgeLbl.Parent = badge

		local body = Instance.new("TextLabel")
		body.Name = "Body"
		body.Size = UDim2.fromScale(0.62, 0.84)
		body.Position = UDim2.fromScale(0.35, 0.08)
		body.BackgroundTransparency = 1
		body.Text = "지진 발생 시 긴급 대피장소\n" .. park.spec.displayName
		body.TextWrapped = true
		body.TextScaled = true
		body.TextColor3 = COLORS.boardText
		body.FontFace =
			Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
		body.Parent = inner
	end

	-- 우측 파란 도로명 주소판 (강남4길 17 / 강남11길 2, 로드뷰 실측)
	local addrX = eq.cx + rx * 0.92
	local addrZ = eq.cz + rz * 0.92
	addBox(
		parent,
		"ParkAddrPost",
		ROLES.PROP,
		Vector3.new(0.055, 1.72, 0.055),
		Vector3.new(addrX, baseY + 0.86, addrZ),
		rotY,
		COLORS.steelSilver,
		Enum.Material.Metal,
		false,
		false
	)
	local plate = addBox(
		parent,
		"ParkAddressPlate",
		ROLES.PROP,
		Vector3.new(0.36, 0.42, 0.03),
		Vector3.new(addrX, baseY + 1.54, addrZ),
		rotY,
		COLORS.addrBlue,
		Enum.Material.SmoothPlastic,
		false,
		false
	)
	parts += 2

	local agui = Instance.new("SurfaceGui")
	agui.Name = "AddrGui"
	agui.Face = Enum.NormalId.Back
	agui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	agui.CanvasSize = Vector2.new(96, 112)
	agui.MaxDistance = 90
	agui.LightInfluence = 0.88
	agui.Parent = plate

	local albl = Instance.new("TextLabel")
	albl.Name = "AddrText"
	albl.Size = UDim2.fromScale(0.90, 0.86)
	albl.Position = UDim2.fromScale(0.05, 0.07)
	albl.BackgroundTransparency = 1
	albl.Text = park.spec.addressPlate
	albl.TextWrapped = true
	albl.TextScaled = true
	albl.TextColor3 = Color3.fromRGB(248, 250, 252)
	albl.FontFace = Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
	albl.Parent = agui

	return parts
end

local function buildAmenities(park: ParkInternal, parent: Instance): number
	local parts = 0
	local grassY = park.spec.grassTopY
	local pathY = park.spec.pathTopY
	local rotY = park.spec.parcelRotY

	-- 1) 착석 가능 공원 벤치 4개 (모래 놀이터·산책로 전망)
	local benches: { { tag: string, lx: number, lz: number, rot: number, y: number } }
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		benches = {
			{ tag = "NorthWalk", lx = 34.8, lz = 11.4, rot = 0, y = pathY },
			{ tag = "WestCourt", lx = 20.6, lz = 21.8, rot = 90, y = pathY },
			{ tag = "SouthCourt", lx = 36.2, lz = 33.4, rot = 180, y = pathY },
			{ tag = "EastWalk", lx = 44.6, lz = 22.8, rot = -90, y = pathY },
		}
	else
		benches = {
			{ tag = "NorthFitness", lx = 11.5, lz = 11.2, rot = 0, y = pathY },
			{ tag = "EastPavilion", lx = 20.6, lz = 18.8, rot = -90, y = pathY },
			{ tag = "SouthCourt", lx = 11.2, lz = 37.8, rot = 180, y = pathY },
			{ tag = "WestCourt", lx = 1.6, lz = 21.5, rot = 90, y = pathY },
		}
	end
	for _, b in benches do
		parts += buildBench(park, parent, b.tag, b.lx, b.lz, b.rot, b.y)
	end

	-- 2) 따뜻한 공원등 6기 (산책로 외곽 잔디 배치, NightLights 야간 자동 점등)
	local lamps: { { number } }
	if park.spec.parkId == NeighborhoodParks.PARK_IDS.PARK_254_2 then
		lamps = {
			{ 28.0, 6.2 },
			{ 16.5, 13.8 },
			{ 19.6, 28.2 },
			{ 36.0, 34.4 },
			{ 44.2, 17.5 },
			{ 43.2, 29.8 },
		}
	else
		lamps = {
			{ 8.5, 8.8 },
			{ 20.5, 11.8 },
			{ 27.6, 22.8 },
			{ 17.8, 34.5 },
			{ 3.5, 36.8 },
			{ 2.2, 13.5 },
		}
	end
	for idx, lp in lamps do
		local lwx, lwz = localToWorld(park, lp[1], lp[2])
		if signedInset(park, lwx, lwz) < 1.5 then
			continue
		end
		local poleH = 3.2
		addBox(
			parent,
			string.format("ParkLampBase_%d", idx),
			ROLES.PROP,
			Vector3.new(0.24, 0.28, 0.24),
			Vector3.new(lwx, grassY + 0.14, lwz),
			rotY,
			COLORS.lampPole,
			Enum.Material.Metal,
			true,
			false
		)
		addBox(
			parent,
			string.format("ParkLampPole_%d", idx),
			ROLES.PROP,
			Vector3.new(0.10, poleH, 0.10),
			Vector3.new(lwx, grassY + poleH * 0.5, lwz),
			rotY,
			COLORS.lampPole,
			Enum.Material.Metal,
			true,
			false
		)
		local lens = addBox(
			parent,
			string.format("ParkLampLens_%d", idx),
			ROLES.PROP,
			Vector3.new(0.32, 0.34, 0.32),
			Vector3.new(lwx, grassY + poleH + 0.16, lwz),
			rotY,
			COLORS.lampLens,
			Enum.Material.SmoothPlastic,
			false,
			false
		)
		Geometry.nightLight(lens, Enum.NormalId.Bottom, 138, 9.5, 1.5, COLORS.lampGlow)
		addBox(
			parent,
			string.format("ParkLampCap_%d", idx),
			ROLES.PROP,
			Vector3.new(0.46, 0.08, 0.46),
			Vector3.new(lwx, grassY + poleH + 0.36, lwz),
			rotY,
			COLORS.lampPole,
			Enum.Material.Metal,
			false,
			false
		)
		parts += 4
	end

	-- 3) 지진 옥외대피장소 표지판 + 파란 도로명 주소판
	parts += buildEarthquakeSignAndAddress(park, parent)

	-- 4) 목재 공원 이용안내판 (단변 112px 캔버스, TextWrapped 선설정, 전화번호 0건)
	local nb = park.spec.zones.noticeBoard
	if nb then
		local nbRot = rotY + 6
		local rad = math.rad(nbRot)
		local rx, rz = math.cos(rad), -math.sin(rad)
		local bwM, bhM = 1.48, 0.96
		for _, sx in { -0.68, 0.68 } do
			addBox(
				parent,
				"NoticeBoardPost",
				ROLES.PROP,
				Vector3.new(0.09, 1.92, 0.09),
				Vector3.new(nb.cx + rx * sx, grassY + 0.96, nb.cz + rz * sx),
				nbRot,
				COLORS.boardWood,
				Enum.Material.Wood,
				true,
				true
			)
			parts += 1
		end
		addBox(
			parent,
			"NoticeBoardRoof",
			ROLES.PROP,
			Vector3.new(bwM + 0.22, 0.10, 0.30),
			Vector3.new(nb.cx, grassY + 1.96, nb.cz),
			nbRot,
			COLORS.boardWood,
			Enum.Material.Wood,
			false,
			true
		)
		local panel = addBox(
			parent,
			"NoticeBoardPanel",
			ROLES.PROP,
			Vector3.new(bwM, bhM, 0.07),
			Vector3.new(nb.cx, grassY + 1.38, nb.cz),
			nbRot,
			COLORS.boardBg,
			Enum.Material.SmoothPlastic,
			true,
			true
		)
		parts += 2

		local ch = 112
		local cw = math.floor(ch * (bwM / bhM) + 0.5)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Name = "NoticeGui_" .. face.Name
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(cw, ch)
			gui.MaxDistance = 95
			gui.LightInfluence = 0.88
			gui.ClipsDescendants = true
			gui.Parent = panel

			local bg = Instance.new("Frame")
			bg.Name = "Bg"
			bg.Size = UDim2.fromScale(1, 1)
			bg.BackgroundColor3 = COLORS.boardBg
			bg.BorderSizePixel = 0
			bg.Parent = gui

			local header = Instance.new("Frame")
			header.Name = "Header"
			header.Size = UDim2.fromScale(1, 0.26)
			header.BackgroundColor3 = COLORS.boardHeader
			header.BorderSizePixel = 0
			header.Parent = bg

			local hLbl = Instance.new("TextLabel")
			hLbl.Name = "HeaderText"
			hLbl.Size = UDim2.fromScale(0.92, 0.80)
			hLbl.Position = UDim2.fromScale(0.04, 0.10)
			hLbl.BackgroundTransparency = 1
			hLbl.Text = park.spec.displayName .. " 이용안내"
			hLbl.TextWrapped = true
			hLbl.TextScaled = true
			hLbl.TextColor3 = Color3.fromRGB(250, 252, 248)
			hLbl.FontFace =
				Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
			hLbl.Parent = header

			local body = Instance.new("TextLabel")
			body.Name = "RulesText"
			body.Size = UDim2.fromScale(0.90, 0.66)
			body.Position = UDim2.fromScale(0.05, 0.30)
			body.BackgroundTransparency = 1
			body.TextXAlignment = Enum.TextXAlignment.Left
			body.TextYAlignment = Enum.TextYAlignment.Top
			body.Text =
				"1. 놀이기구는 차례를 지켜 안전하게 이용해요\n2. 그네 주변은 충분한 거리를 두세요\n3. 공원 수목과 시설물을 아껴주세요\n4. 쓰레기는 되가져가 깨끗한 공원을 만들어요"
			body.TextWrapped = true
			body.TextScaled = true
			body.TextColor3 = COLORS.boardText
			body.FontFace =
				Font.new(Geometry.KOREAN_FONT, Enum.FontWeight.Regular, Enum.FontStyle.Normal)
			body.Parent = bg

			local c = Instance.new("UITextSizeConstraint")
			c.MaxTextSize = 18
			c.MinTextSize = 8
			c.Parent = body
		end
	end

	return parts
end

function NeighborhoodParks.buildPark(parent: Instance, parkId: string): number
	local park = PARKS[parkId]
	if not park then
		return 0
	end
	local container: Instance = parent
	if parent.Name ~= parkId then
		local model = Instance.new("Model")
		model.Name = parkId
		model:SetAttribute(PlaygroundTypes.ATTR.PLAYGROUND_ID, parkId)
		model.Parent = parent
		container = model
	else
		parent:SetAttribute(PlaygroundTypes.ATTR.PLAYGROUND_ID, parkId)
	end

	local groundFolder = Instance.new("Folder")
	groundFolder.Name = "ParkGround"
	groundFolder.Parent = container

	local parts = 0
	parts += buildSandCourtAndBerms(park, groundFolder)
	parts += buildPaths(park, groundFolder)
	parts += buildFenceAndGates(park, groundFolder)
	parts += buildOctagonalPavilion(park, groundFolder)
	parts += buildFitnessZone(park, groundFolder)
	parts += buildPark254Extras(park, groundFolder)
	parts += buildTrees(park, groundFolder)
	parts += buildAmenities(park, groundFolder)
	return parts
end

function NeighborhoodParks.buildAll(parent: Instance): number
	local total = 0
	for _, parkId in PARK_ORDER do
		total += NeighborhoodParks.buildPark(parent, parkId)
	end
	return total
end

function NeighborhoodParks.build(parent: Instance, parkId: string?): number
	if parkId ~= nil then
		return NeighborhoodParks.buildPark(parent, parkId)
	end
	return NeighborhoodParks.buildAll(parent)
end

return NeighborhoodParks
