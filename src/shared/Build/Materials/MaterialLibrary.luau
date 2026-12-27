--!strict
-- 커스텀 MaterialVariant 를 코드로 보장한다(플레이스 저장 여부와 무관하게 빌드마다 재생성).
-- 2026-12-26 Scene 1 파사드 개편:
--   기존 AI 생성 재질(RoConcreteSmooth·RoStoneTile·RoPaintedRender·RoDarkStone)은 얼룩진 갈회색
--   알베도가 파트 색과 곱해져 건물 전체가 어둡고 위장무늬처럼 보였다.
--   파사드 계열 변형은 Roblox 공식 2022+ 중립 알베도 PBR 맵(create.roblox.com/docs/parts/materials.md)을
--   한국 건축 실측 텍셀 규격(1m = 3.5714 stud)으로 타일링해 적벽돌·베이지벽돌·소형/대형 타일·
--   드라이비트·화강석 판석·현무암 슬레이트·도장 콘크리트·금속 패널·아스팔트 슁글을 구성한다.
--   도로·보도(RoAsphaltWorn·RoPavingBlock)는 streetscape 영역이므로 기존 자산을 유지한다.

local MaterialService = game:GetService("MaterialService")
local RunService = game:GetService("RunService")

local MaterialLibrary = {}

export type Entry = {
	name: string,
	base: Enum.Material,
	color: string,
	normal: string,
	roughness: string,
	metalness: string,
	studsPerTile: number,
	pattern: Enum.MaterialPattern?,
}

-- Roblox 공식 PBR 맵 ID (https://create.roblox.com/docs/parts/materials.md — Current Base)
local RBX_BRICK = {
	c = "rbxassetid://9920482813",
	n = "rbxassetid://9438453152",
	r = "rbxassetid://9438453413",
}
local RBX_CERAMIC = {
	c = "rbxassetid://17429425079",
	n = "rbxassetid://17429425915",
	r = "rbxassetid://17429426861",
}
local RBX_PLASTER = {
	c = "rbxassetid://14108671255",
	n = "rbxassetid://14108671870",
	r = "rbxassetid://14108672378",
}
local RBX_GRANITE = {
	c = "rbxassetid://9920550238",
	n = "rbxassetid://9438882935",
	r = "rbxassetid://9438883109",
}
local RBX_SLATE = {
	c = "rbxassetid://9920599782",
	n = "rbxassetid://9439612514",
	r = "rbxassetid://9439612733",
}
local RBX_CONCRETE = {
	c = "rbxassetid://9920484153",
	n = "rbxassetid://9466554006",
	r = "rbxassetid://9466554186",
}
local RBX_METAL = {
	c = "rbxassetid://9920574687",
	n = "rbxassetid://9873295432",
	r = "rbxassetid://9873318890",
	m = "rbxassetid://9873318201",
}
local RBX_SHINGLE = {
	c = "rbxassetid://119722544879522",
	n = "rbxassetid://77534750680073",
	r = "rbxassetid://129397260312247",
}
local RBX_CLAYROOF = {
	c = "rbxassetid://18147681935",
	n = "rbxassetid://18147683410",
	r = "rbxassetid://18147684855",
}

MaterialLibrary.ENTRIES = {
	-- 도로·보도 (기존 유지)
	{
		name = "RoAsphaltWorn",
		base = Enum.Material.Asphalt,
		color = "rbxassetid://113796481137295",
		normal = "rbxassetid://88755320230058",
		roughness = "rbxassetid://132282378056259",
		metalness = "",
		studsPerTile = 14,
		pattern = Enum.MaterialPattern.Organic,
	},
	{
		name = "RoPavingBlock",
		base = Enum.Material.Pavement,
		color = "rbxassetid://98741874139056",
		normal = "rbxassetid://139210077806239",
		roughness = "rbxassetid://83196999042608",
		metalness = "",
		studsPerTile = 6,
		pattern = Enum.MaterialPattern.Regular,
	},

	-- 한국형 건축 파사드 PBR 세트 (실측 텍셀 규격: 1m = 3.5714 studs)
	-- 벽돌(190x57mm + 줄눈 10mm → 8단 ≈ 0.54m, 4장 폭 ≈ 0.80m → 2.8 studs/tile)
	{
		name = "RoRedBrick",
		base = Enum.Material.Brick,
		color = RBX_BRICK.c,
		normal = RBX_BRICK.n,
		roughness = RBX_BRICK.r,
		metalness = "",
		studsPerTile = 2.8,
		pattern = Enum.MaterialPattern.Regular,
	},
	{
		name = "RoBeigeBrick",
		base = Enum.Material.Brick,
		color = RBX_BRICK.c,
		normal = RBX_BRICK.n,
		roughness = RBX_BRICK.r,
		metalness = "",
		studsPerTile = 2.8,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 소형 세라믹 외벽 타일 (45x95mm / 100x200mm 자기질 타일 → 2.2 studs/tile)
	{
		name = "RoTileSmall",
		base = Enum.Material.CeramicTiles,
		color = RBX_CERAMIC.c,
		normal = RBX_CERAMIC.n,
		roughness = RBX_CERAMIC.r,
		metalness = "",
		studsPerTile = 2.2,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 대형 외벽 타일 (맵 한 장에 15칸 → 300mm 타일은 16 studs/tile)
	{
		name = "RoTileLarge",
		base = Enum.Material.CeramicTiles,
		color = RBX_CERAMIC.c,
		normal = RBX_CERAMIC.n,
		roughness = RBX_CERAMIC.r,
		metalness = "",
		studsPerTile = 16,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 호환 별칭 (기존 CeramicTiles 참조용)
	{
		name = "RoCeramicWallTile",
		base = Enum.Material.CeramicTiles,
		color = RBX_CERAMIC.c,
		normal = RBX_CERAMIC.n,
		roughness = RBX_CERAMIC.r,
		metalness = "",
		studsPerTile = 2.4,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 드라이비트(EIFS 외단열 미장 스터코: 미세 흙손 질감, 얼룩 없음)
	{
		name = "RoDryvit",
		base = Enum.Material.Plaster,
		color = RBX_PLASTER.c,
		normal = RBX_PLASTER.n,
		roughness = RBX_PLASTER.r,
		metalness = "",
		studsPerTile = 3.2,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 도장 미장 (기존 RoPaintedRender 교체: 얼룩 제거)
	{
		name = "RoPaintedRender",
		base = Enum.Material.Plaster,
		color = RBX_PLASTER.c,
		normal = RBX_PLASTER.n,
		roughness = RBX_PLASTER.r,
		metalness = "",
		studsPerTile = 3.6,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 화강석·라임스톤 판석: 거리뷰의 회색 외벽은 줄눈이 보이는 600mm 판이다. 화강암 맵은 줄눈 없이
	-- 울퉁불퉁한 바위처럼 보여서, 격자 줄눈이 있는 타일 맵을 0.6m 판 크기로 늘려 쓴다.
	{
		name = "RoGranitePanel",
		base = Enum.Material.Limestone,
		color = RBX_CERAMIC.c,
		normal = RBX_CERAMIC.n,
		roughness = RBX_CERAMIC.r,
		metalness = "",
		studsPerTile = 34,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 화강암 석재 (포천석·고흥석·연석, 갈색 얼룩 제거)
	{
		name = "RoStoneTile",
		base = Enum.Material.Granite,
		color = RBX_GRANITE.c,
		normal = RBX_GRANITE.n,
		roughness = RBX_GRANITE.r,
		metalness = "",
		studsPerTile = 5.0,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 진회색 현무암·슬레이트 석재 (줄무늬 제거)
	{
		name = "RoDarkStone",
		base = Enum.Material.Slate,
		color = RBX_SLATE.c,
		normal = RBX_SLATE.n,
		roughness = RBX_SLATE.r,
		metalness = "",
		studsPerTile = 4.6,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 도장 콘크리트·파라펫·옥탑 (위장무늬 얼룩 완전 제거)
	{
		name = "RoConcreteSmooth",
		base = Enum.Material.Concrete,
		color = RBX_CONCRETE.c,
		normal = RBX_CONCRETE.n,
		roughness = RBX_CONCRETE.r,
		metalness = "",
		studsPerTile = 6.0,
		pattern = Enum.MaterialPattern.Organic,
	},
	-- 징크·알폴릭 금속 복합 패널 (무광 도장 금속: metalness 미사용으로 하늘 청록 반사 방지)
	{
		name = "RoMetalPanel",
		base = Enum.Material.Metal,
		color = RBX_METAL.c,
		normal = RBX_METAL.n,
		roughness = RBX_METAL.r,
		metalness = "",
		studsPerTile = 6.0,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 흰 비늘판(비닐 사이딩): 색 그림 없이 결만 둔다. 나뭇결 그림은 흰 벽을 낡은 돌처럼 보이게 한다
	{
		name = "RoVinylSiding",
		base = Enum.Material.WoodPlanks,
		color = "",
		normal = RBX_METAL.n,
		roughness = "",
		metalness = "",
		studsPerTile = 6.0,
		pattern = Enum.MaterialPattern.Regular,
	},
	-- 경사지붕 아스팔트 슁글 / 기와 / 골강판
	{
		name = "RoRoofShingle",
		base = Enum.Material.RoofShingles,
		color = RBX_SHINGLE.c,
		normal = RBX_SHINGLE.n,
		roughness = RBX_SHINGLE.r,
		metalness = "",
		studsPerTile = 4.5,
		pattern = Enum.MaterialPattern.Regular,
	},
	{
		name = "RoClayRoofTile",
		base = Enum.Material.ClayRoofTiles,
		color = RBX_CLAYROOF.c,
		normal = RBX_CLAYROOF.n,
		roughness = RBX_CLAYROOF.r,
		metalness = "",
		studsPerTile = 5.0,
		pattern = Enum.MaterialPattern.Regular,
	},
	{
		name = "RoMetalRoof",
		base = Enum.Material.Metal,
		color = RBX_METAL.c,
		normal = RBX_METAL.n,
		roughness = RBX_METAL.r,
		metalness = RBX_METAL.m,
		studsPerTile = 6.0,
		pattern = Enum.MaterialPattern.Regular,
	},
} :: { Entry }

local FOLDER = "RoMaterials"

local function apply(v: MaterialVariant, e: Entry)
	v.BaseMaterial = e.base
	v.ColorMap = e.color
	v.NormalMap = e.normal
	v.RoughnessMap = e.roughness
	v.MetalnessMap = e.metalness
	v.StudsPerTile = e.studsPerTile
	if e.pattern then
		pcall(function()
			v.MaterialPattern = e.pattern :: Enum.MaterialPattern
		end)
	end
end

function MaterialLibrary.ensure(): number
	-- Play 모드에서는 MaterialVariant.BaseMaterial 등이 PluginSecurity 전용이므로 편집 모드에서 생성된 변형을 그대로 사용한다.
	if RunService:IsRunning() then
		return 0
	end
	local folder = MaterialService:FindFirstChild(FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER
		folder.Parent = MaterialService
	end
	local byName: { [string]: { MaterialVariant } } = {}
	for _, d in MaterialService:GetDescendants() do
		if d:IsA("MaterialVariant") then
			local list = byName[d.Name] or {}
			table.insert(list, d)
			byName[d.Name] = list
		end
	end
	local n = 0
	for _, e in MaterialLibrary.ENTRIES do
		local list = byName[e.name]
		local own = (folder :: Instance):FindFirstChild(e.name)
		if not own then
			local v = Instance.new("MaterialVariant")
			v.Name = e.name
			pcall(apply, v, e)
			v.Parent = folder
			n += 1
		end
		for _, v in list or {} do
			pcall(apply, v, e)
		end
	end
	return n
end

return MaterialLibrary
