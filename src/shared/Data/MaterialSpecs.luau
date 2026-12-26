--!strict
-- 한국형 외장 PBR 스펙 테이블 (2026-12-26 Scene 1 개편).
-- 정하동 상가·학교·아파트 외장을 한국 실측 주간 색·재질 패밀리로 정규화한다.
-- 로드뷰 이미지를 텍스처로 굽지 않는 원칙(STANDING_ORDERS #7)을 지키며,
-- 중립 PBR MaterialVariant(MaterialLibrary) + 실측 주간 색 + 반사율/투명도로 재현한다.

local MaterialSpecs = {}

export type Spec = {
	name: string,
	BaseMaterial: Enum.Material,
	reflectance: number,
	color: Color3,
	transparency: number?,
	variant: string?,
	note: string,
}

local SPECS: { [string]: Spec } = {
	-- 적벽돌(학교 본관·구식 상가). 주간 사진 기준 밝고 따뜻한 테라코타 적벽돌.
	brick_red = {
		name = "brick_red",
		BaseMaterial = Enum.Material.Brick,
		reflectance = 0,
		color = Color3.fromRGB(184, 100, 74),
		variant = "RoRedBrick",
		note = "한국 적벽돌(190x57mm). 주간 햇빛 아래 따뜻한 테라코타 톤.",
	},
	-- 베이지/모래빛 변색 벽돌(강남1길 88-5·88-7·화성드림파크 상가).
	brick_beige = {
		name = "brick_beige",
		BaseMaterial = Enum.Material.Brick,
		reflectance = 0,
		color = Color3.fromRGB(218, 200, 174),
		variant = "RoBeigeBrick",
		note = "연베이지·살구빛 벽돌/파벽돌 외장.",
	},
	-- 소형 세라믹 외벽 타일 (45x95mm 자기질 타일).
	tile_small = {
		name = "tile_small",
		BaseMaterial = Enum.Material.CeramicTiles,
		reflectance = 0.03,
		color = Color3.fromRGB(214, 188, 164),
		variant = "RoTileSmall",
		note = "소형 세라믹 외벽 타일.",
	},
	-- 대형 외벽 타일 (300x600mm).
	tile_large = {
		name = "tile_large",
		BaseMaterial = Enum.Material.CeramicTiles,
		reflectance = 0.03,
		color = Color3.fromRGB(218, 208, 194),
		variant = "RoTileLarge",
		note = "대형 세라믹·석재 타일.",
	},
	-- 드라이비트(EIFS 외단열 미장: 강남1길 77·83·98-10 등 밝은 백색·아이보리).
	dryvit = {
		name = "dryvit",
		BaseMaterial = Enum.Material.Plaster,
		reflectance = 0,
		color = Color3.fromRGB(240, 237, 230),
		variant = "RoDryvit",
		note = "한국 상가주택 드라이비트 외단열 미장. 밝고 따뜻한 주간 아이보리.",
	},
	-- 화강석·라임스톤 대형 판석(강남1길 67·69·75·95 등 베이지 석재 외장).
	granite_panel = {
		name = "granite_panel",
		BaseMaterial = Enum.Material.Limestone,
		reflectance = 0.02,
		color = Color3.fromRGB(230, 220, 202),
		variant = "RoGranitePanel",
		note = "600x600 외장 판석(라임스톤·포천석). 따뜻한 주간 베이지.",
	},
	-- 진회색 현무암·슬레이트 석재(강남1길 81·강남6길 5·6·강남7길 5).
	slate_stone = {
		name = "slate_stone",
		BaseMaterial = Enum.Material.Slate,
		reflectance = 0.03,
		color = Color3.fromRGB(106, 110, 116),
		variant = "RoDarkStone",
		note = "진회색 현무암·슬레이트 석재 외장.",
	},
	-- 징크·알폴릭 금속 복합 패널(강남7길 8·강남1길 98-6·강남5길 59).
	metal_panel = {
		name = "metal_panel",
		BaseMaterial = Enum.Material.Metal,
		reflectance = 0.06,
		color = Color3.fromRGB(98, 104, 112),
		variant = "RoMetalPanel",
		note = "무광 차콜 징크·금속 복합 외장 패널.",
	},
	-- 도장 콘크리트(깨끗한 주간 미장/콘크리트, 파라펫·구식 상가).
	painted_concrete = {
		name = "painted_concrete",
		BaseMaterial = Enum.Material.Concrete,
		reflectance = 0,
		color = Color3.fromRGB(224, 222, 216),
		variant = "RoConcreteSmooth",
		note = "밝은 주간 도장 콘크리트.",
	},
	-- 목재 루버/사이딩(강남1길 88-17, 강남7길 5 1층).
	wood_slat = {
		name = "wood_slat",
		BaseMaterial = Enum.Material.WoodPlanks,
		reflectance = 0,
		color = Color3.fromRGB(122, 86, 56),
		note = "1층 목재 사이딩·루버 외장.",
	},
	-- 호환 패밀리(기존 키트·전체 407동용)
	concrete_warm = {
		name = "concrete_warm",
		BaseMaterial = Enum.Material.Concrete,
		reflectance = 0,
		color = Color3.fromRGB(222, 218, 210),
		variant = "RoConcreteSmooth",
		note = "밝은 주간 콘크리트/시멘트 도장.",
	},
	stucco_cream = {
		name = "stucco_cream",
		BaseMaterial = Enum.Material.Plaster,
		reflectance = 0,
		color = Color3.fromRGB(238, 232, 220),
		variant = "RoPaintedRender",
		note = "크림빛 스투코·아파트 도장면.",
	},
	tile_dark = {
		name = "tile_dark",
		BaseMaterial = Enum.Material.Slate,
		reflectance = 0.03,
		color = Color3.fromRGB(112, 116, 122),
		variant = "RoDarkStone",
		note = "진회색 석재·슬레이트 파사드.",
	},
	stone_light = {
		name = "stone_light",
		BaseMaterial = Enum.Material.Granite,
		reflectance = 0.02,
		color = Color3.fromRGB(224, 216, 202),
		variant = "RoStoneTile",
		note = "밝은 화강석 외장.",
	},
	ceramic_tile = {
		name = "ceramic_tile",
		BaseMaterial = Enum.Material.CeramicTiles,
		reflectance = 0.03,
		color = Color3.fromRGB(220, 206, 184),
		variant = "RoCeramicWallTile",
		note = "자기질 외벽 타일.",
	},
	-- 1층 상가·상층 건축 유리(자연 주간 하늘 반사 + 중명도 실내 깊이, 짙은 네이비·과백색 모두 배제).
	glass_shopfront = {
		name = "glass_shopfront",
		BaseMaterial = Enum.Material.Glass,
		reflectance = 0.38,
		color = Color3.fromRGB(132, 154, 172),
		transparency = 0.44,
		note = "상가·건축 유리. 자연 주간 하늘 반사 + 중명도 실내 깊이.",
	},
	aluminum_mullion = {
		name = "aluminum_mullion",
		BaseMaterial = Enum.Material.Metal,
		reflectance = 0.14,
		color = Color3.fromRGB(142, 146, 152),
		note = "분체도장 알루미늄 새시.",
	},
	asphalt_road = {
		name = "asphalt_road",
		BaseMaterial = Enum.Material.Asphalt,
		reflectance = 0,
		color = Color3.fromRGB(72, 72, 74),
		variant = "RoAsphaltWorn",
		note = "한국 도심 아스팔트.",
	},
	granite_curb = {
		name = "granite_curb",
		BaseMaterial = Enum.Material.Pavement,
		reflectance = 0.01,
		color = Color3.fromRGB(174, 171, 165),
		variant = "RoPavingBlock",
		note = "화강암 인도·연석.",
	},
	paving_block = {
		name = "paving_block",
		BaseMaterial = Enum.Material.Pavement,
		reflectance = 0,
		color = Color3.fromRGB(178, 172, 164),
		variant = "RoPavingBlock",
		note = "국내 보도 인터로킹 블록.",
	},
	roof_shingle = {
		name = "roof_shingle",
		BaseMaterial = Enum.Material.RoofShingles,
		reflectance = 0.01,
		color = Color3.fromRGB(152, 68, 52),
		variant = "RoRoofShingle",
		note = "경사지붕 아스팔트 슁글.",
	},
	roof_tile = {
		name = "roof_tile",
		BaseMaterial = Enum.Material.ClayRoofTiles,
		reflectance = 0.02,
		color = Color3.fromRGB(118, 72, 62),
		variant = "RoClayRoofTile",
		note = "기와 경사지붕.",
	},
	roof_metal = {
		name = "roof_metal",
		BaseMaterial = Enum.Material.Metal,
		reflectance = 0.06,
		color = Color3.fromRGB(96, 106, 118),
		variant = "RoMetalRoof",
		note = "골강판 금속 지붕.",
	},
}

local ORDER: { string } = {
	"brick_red",
	"brick_beige",
	"tile_small",
	"tile_large",
	"dryvit",
	"granite_panel",
	"slate_stone",
	"metal_panel",
	"painted_concrete",
	"wood_slat",
	"concrete_warm",
	"stucco_cream",
	"tile_dark",
	"stone_light",
	"ceramic_tile",
	"glass_shopfront",
	"aluminum_mullion",
	"asphalt_road",
	"granite_curb",
	"paving_block",
	"roof_shingle",
	"roof_tile",
	"roof_metal",
}

MaterialSpecs.SPECS = SPECS
MaterialSpecs.ORDER = ORDER

function MaterialSpecs.get(key: string): Spec?
	return SPECS[key]
end

local CLADDING_FAMILY: { [string]: string } = {
	brick_red = "brick_red",
	brick_beige = "brick_beige",
	tile_small = "tile_small",
	tile_large = "tile_large",
	dryvit = "dryvit",
	granite_panel = "granite_panel",
	slate_stone = "slate_stone",
	metal_panel = "metal_panel",
	painted_concrete = "painted_concrete",
	wood_slat = "wood_slat",
}

function MaterialSpecs.familyForCladding(cladding: string?): string?
	if cladding == nil then
		return nil
	end
	return CLADDING_FAMILY[cladding]
end

local STYLE_FAMILY: { [string]: string } = {
	beige_stone = "granite_panel",
	gray_stucco = "painted_concrete",
	white_stucco = "dryvit",
	red_brick = "brick_red",
	terracotta_tile = "tile_small",
	dark_slate = "slate_stone",
	charcoal_panel = "metal_panel",
	beige_tile = "brick_beige",
	wood_curtainwall = "wood_slat",
	brick = "stucco_cream",
	beige = "stucco_cream",
	gray = "stucco_cream",
}

function MaterialSpecs.familyForStyle(styleName: string?): string?
	if styleName == nil then
		return nil
	end
	return STYLE_FAMILY[styleName]
end

local NAME_EXCLUSIONS: { string } = {
	"WindowSill",
	"WindowFrame",
	"WindowPrivacyFilm",
	"WindowShutter",
	"WindowGrille",
	"WindowReveal",
	"WindowRoomBack",
	"WindowBlindHint",
	"WindowCurtainHint",
	"WindowHeadShadow",
	"StorefrontKickplate",
	"StorefrontTransom",
	"StorefrontCollider",
	"StorefrontFrame",
	"StorefrontHead",
	"StorefrontSill",
	"StorefrontJamb",
	"StorefrontDoorHead",
	"StorefrontDoorHandle",
	"RoadCone",
}

local NAME_RULES: { { pattern: string, family: string } } = {
	{ pattern = "Storefront", family = "glass_shopfront" },
	{ pattern = "EntranceDoorGlass", family = "glass_shopfront" },
	{ pattern = "CurtainWallGlass", family = "glass_shopfront" },
	{ pattern = "CoreWindow", family = "glass_shopfront" },
	{ pattern = "Window", family = "glass_shopfront" },
	{ pattern = "SpireCornerGlass", family = "glass_shopfront" },
	{ pattern = "Mullion", family = "aluminum_mullion" },
	{ pattern = "EntranceDoorFrame", family = "aluminum_mullion" },
	{ pattern = "EntranceHandle", family = "aluminum_mullion" },
	{ pattern = "Asphalt", family = "asphalt_road" },
	{ pattern = "Road", family = "asphalt_road" },
	{ pattern = "Curb", family = "granite_curb" },
	{ pattern = "Sidewalk", family = "paving_block" },
	{ pattern = "Paving", family = "paving_block" },
	{ pattern = "RoofSlope", family = "roof_metal" },
	{ pattern = "RoofRidge", family = "roof_metal" },
}

function MaterialSpecs.familyForPartName(partName: string): string?
	for _, ex in NAME_EXCLUSIONS do
		if string.find(partName, ex, 1, true) then
			return nil
		end
	end
	for _, rule in NAME_RULES do
		if string.find(partName, rule.pattern, 1, true) then
			return rule.family
		end
	end
	return nil
end

function MaterialSpecs.list(): { Spec }
	local out: { Spec } = {}
	for _, key in ORDER do
		local s = SPECS[key]
		if s then
			table.insert(out, s)
		end
	end
	return out
end

return MaterialSpecs
