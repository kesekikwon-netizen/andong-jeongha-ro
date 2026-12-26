--!strict
-- 정하동 식생 계절·수종·수령 단일 진실 스펙.
-- 디렉터 전체 맵 결정(verdict_nature_2, 2026-12-26):
--   * 기준 계절: 5월 첫째 주 맑은 날 ("2026-05-w1", first week of May, clear weather).
--   * 모든 활엽수(은행·단풍·벚나무·느티·감나무): 싱그러운 5월 신록 녹색 잎(벚꽃 없음, 낙엽 없음).
--   * 상록수(소나무·회양목/사철나무 생울타리): 짙은 자연 올리브-솔잎 녹색 + 햇빛 잎끝 온녹색.
--   * 담장 밑·수목 보호틀 잡초/잔디: 마른 겨울풀 없이 신선한 5월 초록 풀색.
--   * lane life 연계: SeasonSpec.FOR_LIFE 를 읽어 5월 첫째 주 맑은 날씨·광원 톤과 맞출 수 있다.

local SeasonSpec = {}

SeasonSpec.SEASON = "2026-05-w1"
SeasonSpec.SEASON_LABEL = "first week of May, clear weather"
SeasonSpec.ROADVIEW_DATE = "2026-03" -- 형상·배치 실측 기준 로드뷰 촬영월
SeasonSpec.NATURE_VERSION = "2026-05-v2"

-- lane life(하늘·조명·날씨)가 참조하는 계절 계약
SeasonSpec.FOR_LIFE = table.freeze({
	seasonId = "2026-05-w1",
	month = 5,
	day = 3,
	weather = "clear",
	description = "First week of May, clear sky, fresh green broadleaf foliage, no cherry blossom, no fallen leaves",
})

export type Age = "young" | "mid" | "mature"
export type Species = "ginkgo" | "maple" | "cherry" | "zelkova" | "pine" | "persimmon"

export type SpeciesPalette = {
	role: string,
	templateBase: string,
	barkLower: Color3,
	barkUpper: Color3,
	leafShade: Color3,
	leafMid: Color3,
	leafSun: Color3,
	leafAccent: Color3?, -- 5월 첫째 주: 벚꽃 없음(nil), 자연 신록 톤만 사용
	evergreen: boolean,
	baseHeightM: number,
	baseTrunkDiaM: number,
	baseCrownRadiusM: number,
	forkRatio: number,
}

SeasonSpec.SPECIES = table.freeze({
	ginkgo = {
		role = "CanopyGinkgo",
		templateBase = "Tree_Ginkgo",
		barkLower = Color3.fromRGB(96, 89, 79),
		barkUpper = Color3.fromRGB(108, 100, 90),
		leafShade = Color3.fromRGB(64, 96, 44),
		leafMid = Color3.fromRGB(84, 118, 52),
		leafSun = Color3.fromRGB(106, 138, 62),
		leafAccent = nil,
		evergreen = false,
		baseHeightM = 8.4,
		baseTrunkDiaM = 0.32,
		baseCrownRadiusM = 1.85,
		forkRatio = 0.30,
	},
	maple = {
		role = "CanopyMaple",
		templateBase = "Tree_Maple",
		barkLower = Color3.fromRGB(92, 83, 75),
		barkUpper = Color3.fromRGB(102, 92, 82),
		leafShade = Color3.fromRGB(58, 90, 44),
		leafMid = Color3.fromRGB(78, 112, 52),
		leafSun = Color3.fromRGB(98, 130, 62),
		leafAccent = nil,
		evergreen = false,
		baseHeightM = 6.2,
		baseTrunkDiaM = 0.27,
		baseCrownRadiusM = 2.05,
		forkRatio = 0.28,
	},
	cherry = {
		role = "CanopyCherry",
		templateBase = "Tree_Cherry",
		barkLower = Color3.fromRGB(72, 54, 47),
		barkUpper = Color3.fromRGB(82, 62, 54),
		leafShade = Color3.fromRGB(54, 86, 44),
		leafMid = Color3.fromRGB(74, 108, 54),
		leafSun = Color3.fromRGB(94, 126, 66),
		leafAccent = nil, -- 5월 첫째 주: 벚꽃 없이 싱그러운 초록 잎
		evergreen = false,
		baseHeightM = 6.5,
		baseTrunkDiaM = 0.30,
		baseCrownRadiusM = 2.35,
		forkRatio = 0.30,
	},
	zelkova = {
		role = "CanopyZelkova",
		templateBase = "Tree_Zelkova",
		barkLower = Color3.fromRGB(106, 100, 90),
		barkUpper = Color3.fromRGB(118, 112, 102),
		leafShade = Color3.fromRGB(50, 82, 42),
		leafMid = Color3.fromRGB(70, 104, 52),
		leafSun = Color3.fromRGB(90, 124, 64),
		leafAccent = nil,
		evergreen = false,
		baseHeightM = 7.8,
		baseTrunkDiaM = 0.36,
		baseCrownRadiusM = 2.25,
		forkRatio = 0.30,
	},
	pine = {
		role = "CanopyPine",
		templateBase = "Tree_Pine",
		barkLower = Color3.fromRGB(84, 70, 58),
		barkUpper = Color3.fromRGB(134, 80, 56),
		leafShade = Color3.fromRGB(40, 64, 36),
		leafMid = Color3.fromRGB(54, 82, 44),
		leafSun = Color3.fromRGB(72, 100, 52),
		leafAccent = nil,
		evergreen = true,
		baseHeightM = 7.0,
		baseTrunkDiaM = 0.34,
		baseCrownRadiusM = 2.25,
		forkRatio = 0.38,
	},
	persimmon = {
		role = "CanopyPersimmon",
		templateBase = "Tree_Zelkova",
		barkLower = Color3.fromRGB(68, 58, 50),
		barkUpper = Color3.fromRGB(78, 66, 56),
		leafShade = Color3.fromRGB(56, 88, 44),
		leafMid = Color3.fromRGB(76, 110, 54),
		leafSun = Color3.fromRGB(96, 128, 64),
		leafAccent = nil,
		evergreen = false,
		baseHeightM = 5.4,
		baseTrunkDiaM = 0.26,
		baseCrownRadiusM = 1.95,
		forkRatio = 0.32,
	},
}) :: { [string]: SpeciesPalette }

export type AgeProfile = {
	name: Age,
	heightMul: number,
	trunkMul: number,
	crownMul: number,
	stakes: boolean,
	clusterMul: number,
}

SeasonSpec.AGES = table.freeze({
	young = {
		name = "young",
		heightMul = 0.64,
		trunkMul = 0.58,
		crownMul = 0.66,
		stakes = true,
		clusterMul = 0.72,
	},
	mid = {
		name = "mid",
		heightMul = 0.88,
		trunkMul = 0.85,
		crownMul = 0.88,
		stakes = false,
		clusterMul = 0.94,
	},
	mature = {
		name = "mature",
		heightMul = 1.12,
		trunkMul = 1.16,
		crownMul = 1.12,
		stakes = false,
		clusterMul = 1.14,
	},
}) :: { [string]: AgeProfile }

SeasonSpec.HEDGE_COLORS = table.freeze({
	shade = Color3.fromRGB(44, 68, 38),
	mid = Color3.fromRGB(58, 88, 46),
	sun = Color3.fromRGB(76, 108, 54),
	soil = Color3.fromRGB(78, 64, 50),
	curb = Color3.fromRGB(154, 150, 144),
})

-- 5월 첫째 주: 마른 겨울풀 없이 싱그러운 녹색 잡초·잔디
SeasonSpec.WEED_COLORS = table.freeze({
	freshA = Color3.fromRGB(68, 98, 46),
	freshB = Color3.fromRGB(84, 114, 54),
	dryA = Color3.fromRGB(96, 122, 58),
	dryB = Color3.fromRGB(76, 104, 48),
})

function SeasonSpec.getSpecies(species: string): SpeciesPalette
	return SeasonSpec.SPECIES[species] or SeasonSpec.SPECIES.zelkova
end

function SeasonSpec.pickAge(dbh: number?, hashVal: number): Age
	local r = math.abs(hashVal) % 100
	if type(dbh) == "number" and dbh > 0 then
		if dbh <= 7.5 then
			return if r < 72 then "young" else "mid"
		elseif dbh <= 13.5 then
			return if r < 18 then "young" elseif r < 82 then "mid" else "mature"
		else
			return if r < 30 then "mid" else "mature"
		end
	end
	if r < 28 then
		return "young"
	elseif r < 74 then
		return "mid"
	end
	return "mature"
end

function SeasonSpec.ageTag(age: Age): string
	if age == "young" then
		return "Young"
	elseif age == "mature" then
		return "Mature"
	end
	return "Mid"
end

return SeasonSpec
