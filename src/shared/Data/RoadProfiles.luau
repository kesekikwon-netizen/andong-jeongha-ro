--!strict
-- 도로별 "거리 디테일 규칙" 선언. 좌표(VWorld 파생)는 건드리지 않고 파트만 추가한다.
--
-- 원칙 (상시 지침 7·9조):
--   * 여기 값은 관측 근거가 있을 때만 채운다. 없으면 nil 로 두고 Details 배선에서 기본값을 쓴다.
--   * 좌표·치수(width/depth/offsetX/offsetZ)는 어떤 경우에도 이 파일에 두지 않는다.
--   * 각 항목 옆에 근거 파노라마 ID 를 주석으로 남긴다.
--
-- 쓰임: Builder 가 record.name 의 도로 접두사로 프로파일을 찾아 Details 모듈에 넘긴다.
--   예) "강남5길 47" -> road = "강남5길"

export type RoadProfile = {
	-- 전선 밀도: 도로 1m 당 가공선 조(가로등·전신주 무관) 개수 감각. 0 = 전선 없음.
	overheadWires: boolean?,
	-- 인도 폭(미터). nil 이면 Streets 의 sidewalk 값 사용.
	sidewalkWidth: number?,
	-- 상가 비율(0~1). 근거 없으면 nil.
	shopRatio: number?,
	-- 대표 가로수 간격(미터). nil 이면 기본 8m.
	treeSpacing: number?,
	-- 바닥면 노면 표시 종류
	centerLine: "yellow-solid" | "white-dash" | "none"?,
	-- 건물 부속 디테일 강도: 0=최소, 1=기본, 2=최대(검증 구간). 관측 근거 없으면 1.
	detailLevel: number?,
	-- 근거: 이 프로파일을 정한 파노라마 ID 목록
	sources: { string }?,
}

local DEFAULT: RoadProfile = {
	overheadWires = true,
	shopRatio = nil,
	treeSpacing = 8,
	centerLine = nil,
	detailLevel = 1,
}

local RoadProfiles: { [string]: RoadProfile } = {
	-- 강남1길: 학교 정문 정면 간선. 버스·전신주·가로수 밀집, 남측 상가열.
	-- 근거: DlPs12G8z5Yxtle6UuL7Ug(정문 정면), DinCYGB6-nThfrMXe6v1VQ(정문 북동측), VCG2y6dRai1s7AOF00qrDg(남측 상가)
	["강남1길"] = {
		overheadWires = true,
		detailLevel = 2,
		treeSpacing = 7,
		centerLine = "none",
		sources = { "DlPs12G8z5Yxtle6UuL7Ug", "DinCYGB6-nThfrMXe6v1VQ", "VCG2y6dRai1s7AOF00qrDg" },
	},

	-- 강남5길: 학교 북측 상가·주거 혼재. 클리닉/학원/식당 밀집(공중개사, 국밥, 아이스크림 등).
	-- 근거: 6Q-qpaonQ6bXhEXaNcmE7g, 6VALHBrAYI0iWV9qOr-Vyg, OpvV6lpNKS9GwRtEReqvgw, 7XzJOlGxSa7taALc3dI7yw, 7c3fvPC9pHs2sUvt7J1Jlw
	["강남5길"] = {
		detailLevel = 2,
		treeSpacing = 9,
		centerLine = "yellow-solid",
		sources = {
			"6Q-qpaonQ6bXhEXaNcmE7g",
			"6VALHBrAYI0iWV9qOr-Vyg",
			"OpvV6lpNKS9GwRtEReqvgw",
			"7XzJOlGxSa7taALc3dI7yw",
			"7c3fvPC9pHs2sUvt7J1Jlw",
		},
	},

	-- 강남7길: 남쪽 이면도로. 상가와 빌라 혼재 — 로드뷰 관측 전이므로 수치를 추정하지 않는다.
	["강남7길"] = { detailLevel = 1 },

	-- 강남6길: 동측 T자 골목. 단독/소규모 상가 위주 — 관측 전.
	["강남6길"] = { detailLevel = 1 },

	-- 강남8길 이하 외곽 주거지: 관측 전. detailLevel 만 두고 나머지는 DEFAULT 를 쓴다.
	["강남8길"] = { detailLevel = 1 },
	["강남14길"] = { detailLevel = 1 },
	["충효로"] = { detailLevel = 1 },
}

local RoadProfilesModule = {}

-- Streets.luau 구간 이름 -> 프로파일 키. (도로명이 아닌 구간명이므로 명시 매핑)
local STREET_KEYS: { [string]: string } = {
	SchoolEast = "강남1길",
	SchoolNorth = "강남5길",
	SchoolSouth = "강남1길",
	SchoolWest = "강남5길",
	Gangnam6Gil = "강남6길",
	Gangnam6GilEast = "강남6길",
	Gangnam7Gil = "강남7길",
	SouthLane = "강남1길",
}

-- 도로명이 없는 구간(SchoolEast 등)을 프로파일로 해석한다.
function RoadProfilesModule.forStreet(streetName: string?): RoadProfile
	local key = streetName and STREET_KEYS[streetName]
	local profile = key and RoadProfiles[key] or nil
	if not profile then
		return DEFAULT
	end
	local merged: RoadProfile = table.clone(DEFAULT)
	for k, v in pairs(profile) do
		(merged :: any)[k] = v
	end
	return merged
end

-- "강남5길 47" -> "강남5길". 도로명이 없으면 nil.
function RoadProfilesModule.roadOf(name: string?): string?
	if not name then
		return nil
	end
	-- 도로명 + 번지 형태만 도로로 인정한다. 건물 별칭("현진에버빌2차", "관사")은 도로가 아니다.
	local road = string.match(name, "^(%S+길)%s") or string.match(name, "^(충효로)%s")
	if road then
		return string.gsub(road, "%s+$", "") :: string
	end
	return nil
end

function RoadProfilesModule.get(name: string?): (RoadProfile, string?)
	local road = RoadProfilesModule.roadOf(name)
	if not road then
		return DEFAULT, nil
	end
	local profile = RoadProfiles[road]
	if not profile then
		return DEFAULT, road
	end
	-- 기본값 병합
	local merged: RoadProfile = table.clone(DEFAULT)
	for k, v in pairs(profile) do
		(merged :: any)[k] = v
	end
	return merged, road
end

function RoadProfilesModule.all(): { [string]: RoadProfile }
	return RoadProfiles
end

return RoadProfilesModule
