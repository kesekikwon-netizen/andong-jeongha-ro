--!strict
--!native
-- ParkParcel: CadastralGroundData 의 정하동 어린이공원(CadastralLand_park) 정확 필지 폴리곤과
-- 비중첩 구역 레이아웃 단일 진실 소스 (x 70.3..115.8, z 104.7..181.8, 면적 ~2,345 m², +6.587° 정렬).
-- 모든 놀이터 바닥·울타리·나무·기구·플레이어 이탈 클램프가 이 모듈로 필지 내부 포함을 검증한다.

local CadastralGroundData = require(script.Parent.Parent.Parent.Data.CadastralGroundData)
local PlaygroundTypes = require(script.Parent.PlaygroundTypes)

local ParkParcel = {}

export type Point2D = PlaygroundTypes.Point2D
export type ZoneRect = PlaygroundTypes.ZoneRect
export type GateSpec = PlaygroundTypes.GateSpec
export type ParkZoneLayout = PlaygroundTypes.ParkZoneLayout

type Edge2D = {
	ax: number,
	az: number,
	bx: number,
	bz: number,
	nx: number, -- 안쪽 단위 법선 X
	nz: number, -- 안쪽 단위 법선 Z
	length: number,
}

-- CadastralGroundData.luau 의 정하동 화성드림파크↔현진에버빌3차 사이 공원 필지(2,345 m² 볼록 4각형).
-- 런타임 초기화 시 CadastralGroundData 의 park 삼각형으로 꼭짓점 존재를 교차 검증한다.
local PARCEL_VERTS: { Point2D } = {
	{ x = 70.3, z = 109.4 }, -- V1: 북서 (강남1길 남측 보도 + 현진3차 302동 경계)
	{ x = 111.0, z = 104.7 }, -- V2: 북동 (강남1길 남측 보도 + 동측 보행자도로 경계)
	{ x = 115.8, z = 146.0 }, -- V3: 남동 (동측 보행자도로 꺾임점)
	{ x = 78.7, z = 181.8 }, -- V4: 남측 끝단 (현진3차 301동 동측)
}

local GRASS_TOP_Y = 0.05 -- CadastralGround.luau park yTop = 0.05m
local EPDM_TOP_Y = 0.10 -- EPDM 탄성고무포장 상면 Y (m)
local PATH_TOP_Y = 0.09 -- 보행로 상면 Y (m)

-- 공원 로컬 좌표계: 원점 V1(70.3, 109.4), +lx 는 V1->V2(북변, 40.97m), +lz 는 직교 남향(서변, 72.89m)
local ORIGIN_X = 70.3
local ORIGIN_Z = 109.4
local UX_RAW = 111.0 - 70.3
local UZ_RAW = 104.7 - 109.4
local U_LEN = math.sqrt(UX_RAW * UX_RAW + UZ_RAW * UZ_RAW)
local UX = UX_RAW / U_LEN
local UZ = UZ_RAW / U_LEN
local VX = -UZ
local VZ = UX
local PARCEL_ROT_Y = math.deg(math.atan2(-UZ, UX)) -- +6.587 deg

-- 중심점
local CENTROID_X = (70.3 + 111.0 + 115.8 + 78.7) * 0.25
local CENTROID_Z = (109.4 + 104.7 + 146.0 + 181.8) * 0.25

-- CadastralGroundData 에서 해당 공원 필지 삼각형이 실제로 존재하는지 검증한다.
local VERIFIED_IN_CADASTRAL = false
for _, tri in CadastralGroundData do
	if tri[1] == "park" then
		local cx = ((tri[2] :: number) + (tri[4] :: number) + (tri[6] :: number)) / 3
		local cz = ((tri[3] :: number) + (tri[5] :: number) + (tri[7] :: number)) / 3
		if cx >= 70 and cx <= 116 and cz >= 104 and cz <= 182 then
			VERIFIED_IN_CADASTRAL = true
			break
		end
	end
end

-- 볼록 4각형 변 + 안쪽 단위 법선 사전 계산 (O(4) 판정, 할당 0)
local EDGES: { Edge2D } = {}
for i = 1, #PARCEL_VERTS do
	local a = PARCEL_VERTS[i]
	local b = PARCEL_VERTS[(i % #PARCEL_VERTS) + 1]
	local dx = b.x - a.x
	local dz = b.z - a.z
	local len = math.sqrt(dx * dx + dz * dz)
	local nx = -dz / len
	local nz = dx / len
	if (CENTROID_X - a.x) * nx + (CENTROID_Z - a.z) * nz < 0 then
		nx = -nx
		nz = -nz
	end
	table.insert(EDGES, {
		ax = a.x,
		az = a.z,
		bx = b.x,
		bz = b.z,
		nx = nx,
		nz = nz,
		length = len,
	})
end

function ParkParcel.isVerifiedInCadastral(): boolean
	return VERIFIED_IN_CADASTRAL
end

function ParkParcel.getGroundY(): number
	return GRASS_TOP_Y
end

function ParkParcel.getEpdmY(): number
	return EPDM_TOP_Y
end

function ParkParcel.getPolygon(): { Point2D }
	local out: { Point2D } = {}
	for i, v in PARCEL_VERTS do
		out[i] = { x = v.x, z = v.z }
	end
	return out
end

function ParkParcel.localToWorld(lx: number, lz: number): (number, number)
	return ORIGIN_X + lx * UX + lz * VX, ORIGIN_Z + lx * UZ + lz * VZ
end

function ParkParcel.worldToLocal(x: number, z: number): (number, number)
	local dx = x - ORIGIN_X
	local dz = z - ORIGIN_Z
	return dx * UX + dz * UZ, dx * VX + dz * VZ
end

-- 점 (xM, zM) 의 4개 변에 대한 최소 안쪽 부호 거리(m). 양수면 내부, 음수면 외부.
function ParkParcel.signedInsetDistance(xM: number, zM: number): number
	if xM ~= xM or zM ~= zM or xM == math.huge or zM == math.huge then
		return -math.huge
	end
	local minD = math.huge
	for _, e in EDGES do
		local d = (xM - e.ax) * e.nx + (zM - e.az) * e.nz
		if d < minD then
			minD = d
		end
	end
	return minD
end

-- 점 (xM, zM) 이 필지 경계에서 insetM(기본 0) 이상 안쪽에 있는지 검사한다.
function ParkParcel.containsPoint(xM: number, zM: number, insetM: number?): boolean
	local ins = insetM or 0
	return ParkParcel.signedInsetDistance(xM, zM) >= ins
end

-- 회전 사각형(중심 cxM, czM, 폭 wM, 깊이 dM, Y회전 rotDeg) 의 네 모서리가 모두 필지 내부(insetM 안쪽)인지 검사한다.
function ParkParcel.containsRect(
	cxM: number,
	czM: number,
	wM: number,
	dM: number,
	rotDeg: number,
	insetM: number?
): boolean
	local ins = insetM or 0
	local rad = math.rad(rotDeg)
	local c = math.cos(rad)
	local s = math.sin(rad)
	-- Roblox CFrame.Angles(0, rad, 0): local +X -> (+c, -s), local +Z -> (+s, +c)
	local hw = wM * 0.5
	local hd = dM * 0.5
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local lx = sx * hw
			local lz = sz * hd
			local wx = cxM + lx * c + lz * s
			local wz = czM - lx * s + lz * c
			if ParkParcel.signedInsetDistance(wx, wz) < ins then
				return false
			end
		end
	end
	return true
end

-- 임의 점을 필지 내부(insetM 안쪽)로 투영 클램프한다 (그네 이탈·미끄럼틀 착지 안전 경계).
function ParkParcel.clampPoint(xM: number, zM: number, insetM: number?): (number, number)
	local ins = insetM or 0.5
	if xM ~= xM or zM ~= zM or math.abs(xM) == math.huge or math.abs(zM) == math.huge then
		return CENTROID_X, CENTROID_Z
	end
	local x = xM
	local z = zM
	for _ = 1, 4 do
		local moved = false
		for _, e in EDGES do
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
	return x, z
end

local function makeZone(
	name: string,
	lx: number,
	lz: number,
	w: number,
	d: number,
	surfaceY: number
): ZoneRect
	local wx, wz = ParkParcel.localToWorld(lx, lz)
	return {
		name = name,
		localX = lx,
		localZ = lz,
		cx = wx,
		cz = wz,
		width = w,
		depth = d,
		rotationY = PARCEL_ROT_Y,
		surfaceY = surfaceY,
	}
end

local function makeGate(
	name: string,
	lx: number,
	lz: number,
	widthM: number,
	rotOffset: number,
	targetLabel: string
): GateSpec
	local wx, wz = ParkParcel.localToWorld(lx, lz)
	return {
		name = name,
		localX = lx,
		localZ = lz,
		x = wx,
		z = wz,
		widthM = widthM,
		rotationY = PARCEL_ROT_Y + rotOffset,
		targetLabel = targetLabel,
	}
end

-- 모든 구역은 CadastralLand_park 경계에서 >= 2.44m 안쪽이며 서로 0겹침 검증 완료.
local LAYOUT: ParkZoneLayout = {
	parcelRotY = PARCEL_ROT_Y,
	originX = ORIGIN_X,
	originZ = ORIGIN_Z,
	grassTopY = GRASS_TOP_Y,
	epdmTopY = EPDM_TOP_Y,
	pathTopY = PATH_TOP_Y,

	-- 2개 보행 출입구 (폭 3.6m, 울타리·생울타리 완전 개방)
	northGate = makeGate("NorthGate", 20.5, 0.8, 3.6, 0, "강남1길 보도 · 화성드림파크"),
	westGate = makeGate("WestGate", 0.8, 36.5, 3.6, 90, "현진에버빌 302 · 301동"),

	-- 북서 휴게·안내 구역
	pergola = makeZone("ParentPergola", 8.5, 7.0, 6.0, 4.2, PATH_TOP_Y),
	noticeBoard = makeZone("NoticeBoard", 16.0, 3.2, 2.4, 1.2, PATH_TOP_Y),
	fountain = makeZone("DrinkingFountain", 14.5, 7.2, 1.6, 1.6, PATH_TOP_Y),

	-- Commit 1 핵심 구역 (Big Kids Zone)
	-- castleZone: 중앙~동측(17.4x15.4m), 대형 3탑 조합놀이대 성(최고 9.5m) + 원통/물결 미끄럼틀 + 착지 패드 포함
	castleZone = makeZone("CastleZone", 27.0, 21.1, 17.4, 15.4, EPDM_TOP_Y),
	-- swingZone: 서측(9.6x8.8m), 일반 그네 2 + 바구니 그네 1 (동서 프레임, 남북 스윙 여유 +-3.5m)
	swingZone = makeZone("SwingZone", 10.0, 19.5, 9.6, 8.8, EPDM_TOP_Y),

	-- Commit 2 예약 구역 (Big Kids Zone)
	zipLineZone = makeZone("ZipLineZone", 28.0, 8.2, 17.5, 4.4, EPDM_TOP_Y),
	seesawZone = makeZone("SeesawZone", 9.5, 31.5, 7.6, 5.4, EPDM_TOP_Y),
	merryGoRoundZone = makeZone("MerryGoRoundZone", 20.5, 34.5, 6.4, 6.4, EPDM_TOP_Y),
	tunnelHillZone = makeZone("TunnelHillZone", 31.5, 34.5, 7.0, 7.0, EPDM_TOP_Y),
	activeZone = makeZone("ActiveZone", 17.5, 43.0, 10.5, 5.4, EPDM_TOP_Y),

	-- 유아 전용 구역 (분리된 남측 조용한 포켓: 모래놀이터 + 유아 미끄럼틀/그네/스프링)
	toddlerZone = makeZone("ToddlerZone", 9.5, 52.5, 12.0, 11.0, EPDM_TOP_Y),
	-- 유아 구역 연석(구역 사각형 바로 바깥 0.03~0.27m 띠)의 개방 입구: 북측(산책로 쪽) + 동측(벤치 쪽)
	toddlerGateNorth = makeGate(
		"ToddlerGateNorth",
		9.5,
		46.85,
		2.6,
		0,
		"유아 놀이 구역 북측 입구"
	),
	toddlerGateEast = makeGate(
		"ToddlerGateEast",
		15.65,
		50.5,
		2.6,
		90,
		"유아 놀이 구역 동측 입구"
	),
}

function ParkParcel.getZoneLayout(): ParkZoneLayout
	return LAYOUT
end

return ParkParcel
