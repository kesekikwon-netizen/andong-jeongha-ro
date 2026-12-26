--!strict
-- 정하동 장소별 공간 오디오 구역 분류기(학교·상가·아파트 중정·공원/놀이터·외곽 간선도로).
-- 플레이어 좌표(m)로부터 각 구역까지의 거리를 계산해 18m 전환 폭으로 부드럽게 크로스페이드한다.

local PlaceZones = {}

export type ZoneId = "school" | "commercial" | "apartment" | "park" | "perimeter"

export type ZoneMix = {
	street: number,
	birds: number,
	crickets: number,
	wind: number,
	market: number,
	traffic: number,
	schoolKids: number,
}

type RectM = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
}

local ZONE_ORDER: { ZoneId } = {
	"park",
	"school",
	"apartment",
	"perimeter",
	"commercial",
}

-- 정하동 실측 좌표(m) 기반 5개 대표 음향 구역
local ZONE_RECTS: { [ZoneId]: { RectM } } = {
	park = {
		-- 정하동 어린이공원 (화성드림파크 ↔ 현진에버빌3차)
		{ x0 = 68, x1 = 118, z0 = 104, z1 = 184 },
		-- 강남1공원 (정하동 254-2, 강남4길 17)
		{ x0 = 162, x1 = 219, z0 = -186, z1 = -138 },
		-- 강남3공원 (정하동 320-1, 강남11길 2)
		{ x0 = 423, x1 = 490, z0 = 154, z1 = 204 },
	},
	school = {
		-- 안동강남초등학교 교사·운동장·정문·서문·남문 일대
		{ x0 = -4, x1 = 108, z0 = -64, z1 = 54 },
	},
	apartment = {
		-- 석미한아름아파트 중정
		{ x0 = -114, x1 = -12, z0 = -62, z1 = 94 },
		-- 현진에버빌 1차아파트 단지
		{ x0 = -105, x1 = 95, z0 = -252, z1 = -76 },
		-- 현진에버빌 2차아파트 단지
		{ x0 = -248, x1 = -112, z0 = -168, z1 = -42 },
		-- 현진에버빌 3차아파트 단지
		{ x0 = -68, x1 = 66, z0 = 114, z1 = 308 },
		-- 화성드림파크 아파트 단지
		{ x0 = 120, x1 = 260, z0 = 114, z1 = 294 },
	},
	perimeter = {
		-- 동측 충효로 간선도로 축
		{ x0 = 382, x1 = 535, z0 = -260, z1 = 348 },
		-- 북측 강남5길 4차로 간선 (SchoolNorth)
		{ x0 = -258, x1 = 382, z0 = -78, z1 = -60 },
		-- 남측 외곽 정하로 축
		{ x0 = -105, x1 = 535, z0 = 296, z1 = 350 },
		-- 북측 외곽 도로 변
		{ x0 = -258, x1 = 535, z0 = -260, z1 = -234 },
	},
	commercial = {
		-- 강남1길 본선 + 남단 교차로 + 강남6·7길 서측 상가
		{ x0 = 107, x1 = 265, z0 = -60, z1 = 112 },
		-- 강남6·7길 동측 + 강남8길 상가 격자
		{ x0 = 265, x1 = 382, z0 = -75, z1 = 275 },
		-- 강남3·4길 상가 격자
		{ x0 = 108, x1 = 382, z0 = -232, z1 = -75 },
		-- 남단 본선 상가열 (강남1길 98-x · 드림파크 상가)
		{ x0 = 8, x1 = 220, z0 = 60, z1 = 112 },
	},
}

-- 구역별 음향 배율 프로파일 (Catalog 시간대 믹스에 곱해진다)
local ZONE_PROFILES: { [ZoneId]: ZoneMix } = {
	school = {
		street = 0.72,
		birds = 1.32,
		crickets = 0.9,
		wind = 1.12,
		market = 0.0,
		traffic = 0.34,
		schoolKids = 1.0,
	},
	commercial = {
		street = 0.75,
		birds = 0.45,
		crickets = 0.42,
		wind = 0.6,
		market = 1.0,
		traffic = 0.86,
		schoolKids = 0.25,
	},
	apartment = {
		street = 1.18,
		birds = 1.08,
		crickets = 1.18,
		wind = 1.14,
		market = 0.0,
		traffic = 0.28,
		schoolKids = 0.12,
	},
	park = {
		street = 0.56,
		birds = 1.58,
		crickets = 1.45,
		wind = 1.56,
		market = 0.0,
		traffic = 0.24,
		schoolKids = 0.2,
	},
	perimeter = {
		street = 0.48,
		birds = 0.38,
		crickets = 0.45,
		wind = 1.12,
		market = 0.08,
		traffic = 1.55,
		schoolKids = 0.0,
	},
}

local ZONE_LABELS: { [ZoneId]: string } = {
	school = "강남초등학교",
	commercial = "정하동 상가거리",
	apartment = "아파트 단지 중정",
	park = "동네 공원·놀이터",
	perimeter = "외곽 간선도로",
}

local CROSSFADE_M = 16.0
local CUTOFF_M = 46.0

local function distToRect(x: number, z: number, r: RectM): number
	local dx = 0
	if x < r.x0 then
		dx = r.x0 - x
	elseif x > r.x1 then
		dx = x - r.x1
	end
	local dz = 0
	if z < r.z0 then
		dz = r.z0 - z
	elseif z > r.z1 then
		dz = z - r.z1
	end
	return math.sqrt(dx * dx + dz * dz)
end

local function minDistForZone(zone: ZoneId, x: number, z: number): number
	local rects = ZONE_RECTS[zone]
	local best = 1e9
	for i = 1, #rects do
		local d = distToRect(x, z, rects[i])
		if d < best then
			best = d
			if best <= 0 then
				return 0
			end
		end
	end
	return best
end

function PlaceZones.label(zone: ZoneId): string
	return ZONE_LABELS[zone] or zone
end

-- 좌표(xM, zM) 기준 대표 구역, 부드럽게 블렌드된 음향 배율, 각 구역 가중치(합 = 1)를 반환한다.
function PlaceZones.sample(xM: number, zM: number): (ZoneId, ZoneMix, { [ZoneId]: number })
	local dists: { [ZoneId]: number } = {
		park = minDistForZone("park", xM, zM),
		school = minDistForZone("school", xM, zM),
		apartment = minDistForZone("apartment", xM, zM),
		perimeter = minDistForZone("perimeter", xM, zM),
		commercial = minDistForZone("commercial", xM, zM),
	}

	-- 공원(park)이 상가·간선 격자 안에 뚫려 있으므로 공원 내부에 있을 때 우선권 부여
	local primary: ZoneId = "commercial"
	local foundInside = false
	for _, zId in ZONE_ORDER do
		if dists[zId] <= 0 then
			primary = zId
			foundInside = true
			break
		end
	end
	if not foundInside then
		local bestDist = 1e9
		for _, zId in ZONE_ORDER do
			if dists[zId] < bestDist then
				bestDist = dists[zId]
				primary = zId
			end
		end
	end

	local rawWeights: { [ZoneId]: number } = {
		park = 0,
		school = 0,
		apartment = 0,
		perimeter = 0,
		commercial = 0,
	}
	local sumW = 0
	for _, zId in ZONE_ORDER do
		local d = dists[zId]
		if d < CUTOFF_M then
			local w: number
			if zId == primary and d <= 0 then
				w = 2.6
			elseif d <= 0 then
				-- 겹치는 배경 구역(예: 공원을 둘러싼 상가/간선)은 주 구역을 덮지 않도록 약하게 유지
				w = 0.35
			else
				local u = d / CROSSFADE_M
				w = 1 / (1 + u * u * 1.35)
			end
			rawWeights[zId] = w
			sumW += w
		end
	end

	if sumW <= 1e-6 then
		rawWeights[primary] = 1
		sumW = 1
	end

	local weights: { [ZoneId]: number } = {
		park = rawWeights.park / sumW,
		school = rawWeights.school / sumW,
		apartment = rawWeights.apartment / sumW,
		perimeter = rawWeights.perimeter / sumW,
		commercial = rawWeights.commercial / sumW,
	}

	local mix: ZoneMix = {
		street = 0,
		birds = 0,
		crickets = 0,
		wind = 0,
		market = 0,
		traffic = 0,
		schoolKids = 0,
	}
	for _, zId in ZONE_ORDER do
		local w = weights[zId]
		if w > 1e-4 then
			local prof = ZONE_PROFILES[zId]
			mix.street += prof.street * w
			mix.birds += prof.birds * w
			mix.crickets += prof.crickets * w
			mix.wind += prof.wind * w
			mix.market += prof.market * w
			mix.traffic += prof.traffic * w
			mix.schoolKids += prof.schoolKids * w
		end
	end

	return primary, mix, weights
end

PlaceZones.ZONES = ZONE_ORDER

return PlaceZones
