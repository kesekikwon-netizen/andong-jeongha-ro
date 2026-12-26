--!strict
-- 도로 등급(대로 / 2차로 / 골목) 별 가로경관 규격.
-- 수치 근거: 도로교통법 시행규칙 별표6(노면표시), 도로안전시설 설치 및 관리지침, 국내 도시부 실측 관행.
-- 폭은 RoadNetwork 의 차도 폭 추정치(verified=false)로 판정한다.

export type ClassKey = "boulevard" | "collector" | "alley" | "lane"

export type Class = {
	key: ClassKey,
	label: string, -- 한국어 등급명
	rank: number, -- 4 대로 > 3 2차로 > 2 골목(6m) > 1 골목(5m 이하)
	sidewalk: number, -- 보도 폭(m). 0 이면 보도 대신 측구
	gutter: number, -- 측구 폭(m). 보도 있는 도로는 0
	treeSpacing: number, -- 가로수 간격(m). 0 이면 가로수 없음
	trees: { string }, -- 수종 후보(도로마다 해시로 하나)
	poleSpacing: number, -- 배전주 경간(m)
	poleHeight: number, -- 배전주 높이(m)
	steelLamps: number, -- 독립 가로등 간격(m). 0 이면 전주 보안등만
	crosswalk: boolean, -- 교차로 접근부 횡단보도
	stopLine: boolean,
	laneDash: boolean, -- 차로 경계 백색 점선(3m 도색 / 5m 간격)
	parking: boolean, -- 거주자 우선주차 구획 후보
	drainSpacing: number, -- 빗물받이 간격(m)
	manholeSpacing: number,
}

local Classes = {}

Classes.boulevard = {
	key = "boulevard",
	label = "대로",
	rank = 4,
	sidewalk = 3.0,
	gutter = 0,
	treeSpacing = 8,
	trees = { "ginkgo", "ginkgo", "zelkova" },
	poleSpacing = 38,
	poleHeight = 12,
	steelLamps = 25,
	crosswalk = true,
	stopLine = true,
	laneDash = true,
	parking = false,
	drainSpacing = 20,
	manholeSpacing = 32,
} :: Class

Classes.collector = {
	key = "collector",
	label = "2차로",
	rank = 3,
	sidewalk = 2.0,
	gutter = 0,
	treeSpacing = 10,
	trees = { "cherry", "ginkgo", "zelkova", "cherry" },
	poleSpacing = 35,
	poleHeight = 12,
	steelLamps = 0,
	crosswalk = true,
	stopLine = true,
	laneDash = false,
	parking = false,
	drainSpacing = 22,
	manholeSpacing = 35,
} :: Class

Classes.alley = {
	key = "alley",
	label = "골목",
	rank = 2,
	sidewalk = 0,
	gutter = 0.45,
	treeSpacing = 0,
	trees = {},
	poleSpacing = 30,
	poleHeight = 10,
	steelLamps = 0,
	crosswalk = false,
	stopLine = true,
	laneDash = false,
	parking = true,
	drainSpacing = 15,
	manholeSpacing = 30,
} :: Class

Classes.lane = {
	key = "lane",
	label = "골목",
	rank = 1,
	sidewalk = 0,
	gutter = 0.35,
	treeSpacing = 0,
	trees = {},
	poleSpacing = 28,
	poleHeight = 10,
	steelLamps = 0,
	crosswalk = false,
	stopLine = false,
	laneDash = false,
	parking = false,
	drainSpacing = 15,
	manholeSpacing = 28,
} :: Class

function Classes.classify(width: number): Class
	if width >= 10 then
		return Classes.boulevard
	elseif width >= 7.5 then
		return Classes.collector
	elseif width >= 5.5 then
		return Classes.alley
	end
	return Classes.lane
end

-- 노면 표시 규격(m)
Classes.MARK = {
	line = 0.15, -- 차선 폭 15cm
	crosswalkDepth = 4.0, -- 횡단보도 폭(도로 방향) 최소 4m
	crosswalkBar = 0.5, -- 줄무늬 폭 50cm
	crosswalkGap = 0.6, -- 줄무늬 간격 50~80cm
	stopLine = 0.45, -- 정지선 30~60cm
	stopGap = 2.0, -- 정지선 ~ 횡단보도 간격 2~3m
	dash = 3.0, -- 도시부 점선 도색 3m
	dashGap = 5.0, -- 간격 5m
	bayW = 2.0, -- 주차구획 폭(평행주차 2.0m)
	bayL = 6.0, -- 평행주차 길이 6.0m
}

Classes.COLORS = {
	white = Color3.fromRGB(236, 236, 230),
	yellow = Color3.fromRGB(236, 178, 36),
	schoolRed = Color3.fromRGB(168, 58, 50),
	curbGranite = Color3.fromRGB(176, 172, 164),
	curbConcrete = Color3.fromRGB(160, 158, 150),
	gutter = Color3.fromRGB(150, 148, 140),
	paving = {
		Color3.fromRGB(178, 170, 160), -- 회색 인터로킹
		Color3.fromRGB(160, 112, 92), -- 적갈색 보도블록
		Color3.fromRGB(190, 182, 168), -- 연베이지 투수블록
		Color3.fromRGB(146, 142, 136), -- 진회색 화강판석
	},
	asphaltPatch = Color3.fromRGB(62, 64, 68),
	asphaltPatchOld = Color3.fromRGB(96, 96, 96),
	crack = Color3.fromRGB(40, 41, 44),
	puddle = Color3.fromRGB(54, 58, 64),
	iron = Color3.fromRGB(58, 56, 54),
	concretePole = Color3.fromRGB(170, 168, 160),
	tactile = Color3.fromRGB(232, 190, 40),
}

return Classes
