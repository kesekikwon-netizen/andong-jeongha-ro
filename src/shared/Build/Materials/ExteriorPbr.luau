--!strict
-- 외관 재질 후처리 (2026-12-26 Scene 1 파사드 개편).
-- Builder 가 지은 모델에 역할별 재질(MaterialSpecs 패밀리 → BaseMaterial + MaterialVariant)을 입힌다.
-- 좌표·크기·CFrame·파트 구조는 건드리지 않는다. 새 파트를 만들지 않는다. 멱등.
--
-- 개편 사항(2026-12-26):
--  * 개별 건물 외장(Cladding / FacadeExact 속성 보유)은 키트가 정한 주간 색을 전혀 덮어쓰지 않고
--    해당 클레딩의 정확한 BaseMaterial + MaterialVariant 만 적용한다.
--  * 레거시 건물도 색 끌어당김을 0.15 → 0.08 로 낮춰 건물마다 고유한 색 차이를 유지한다.
--  * 학교 백색 층간 띠(_band_)·파라펫·지붕 슁글/기와는 고유 색·질감을 보존한다.

local CollectionService = game:GetService("CollectionService")
local MaterialService = game:GetService("MaterialService")

local MaterialSpecs = require(script.Parent.Parent.Parent.Data.MaterialSpecs)

local ExteriorPbr = {}

local APPLY_TAG = "ExteriorPbr"
local PULL = 0.08 -- 0=원본 유지, 1=스펙색으로 완전 교체

local PROTECTED_MATERIALS: { [Enum.Material]: boolean } = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Wood] = true,
	[Enum.Material.WoodPlanks] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Water] = true,
	[Enum.Material.Neon] = true,
	[Enum.Material.Fabric] = true,
	[Enum.Material.Foil] = true,
	[Enum.Material.DiamondPlate] = true,
	[Enum.Material.ForceField] = true,
	[Enum.Material.Rock] = true,
}

local PROTECTED_NAMES: { string } = {
	"Trunk",
	"Crown",
	"Tree",
	"Leaf",
	"Bush",
	"Hedge",
	"Lamp",
	"Light",
	"Lens",
	"Pole",
	"Signal",
	"Hydrant",
	"Bollard",
	"Bench",
	"Trash",
	"Shelter",
	"Swing",
	"Slide",
	"Seesaw",
	"Spring",
	"Play",
	"Hill",
	"River",
	"Field",
	"Track",
	"Wire",
	"Insulator",
	"Transformer",
	"Crossarm",
	"Banner",
	"Grating",
	"Manhole",
	"Tactile",
	"Line",
	"Crosswalk",
	"Stop",
	"SchoolZone",
	"SpeedBump",
	"Sign",
	"Meter",
	"AC",
	"Grille",
	"Pipe",
	"Handle",
	"Solar",
	"Notice",
	"Guard",
	"Spire",
	"Cross",
	"Car",
	"Delineator",
	"Cabinet",
	"Planter",
	"Flower",
	"Podium",
	"Goal",
	"Net",
	"Chair",
	"Desk",
	"Seat",
	"InteriorBacking",
	"RoomHint",
	"CurtainHint",
	"PanelJoint",
	"StairInterior",
}

local function isProtectedName(name: string): boolean
	for _, pat in PROTECTED_NAMES do
		if string.find(name, pat, 1, true) then
			if MaterialSpecs.familyForPartName(name) == nil then
				return true
			end
		end
	end
	return false
end

local function pullColor(current: Color3, target: Color3): Color3
	return current:Lerp(target, PULL)
end

local function glassTransparency(current: number, specT: number): number
	local pullT = current + (specT - current) * 0.45
	return math.clamp(pullT, 0, math.max(current, specT))
end

local variantCache: { [string]: boolean } = {}
local function hasVariant(name: string?): boolean
	if not name then
		return false
	end
	local cached = variantCache[name]
	if cached ~= nil then
		return cached
	end
	local found = false
	for _, v in MaterialService:GetDescendants() do
		if v:IsA("MaterialVariant") and v.Name == name then
			found = true
			break
		end
	end
	variantCache[name] = found
	return found
end

local function applySpec(part: BasePart, spec: MaterialSpecs.Spec, keepColor: boolean): boolean
	local isGlassSpec = spec.BaseMaterial == Enum.Material.Glass
	local wasGlass = part.Material == Enum.Material.Glass
	part.Material = spec.BaseMaterial
	if hasVariant(spec.variant) then
		part.MaterialVariant = spec.variant :: string
	else
		part.MaterialVariant = ""
	end
	if not keepColor then
		part.Color = pullColor(part.Color, spec.color)
		if spec.name == "tile_dark" or spec.name == "slate_stone" then
			local _, _, v = part.Color:ToHSV()
			if v < 0.36 then
				part.Color = part.Color:Lerp(spec.color, 0.45)
			end
		end
	end
	part.Reflectance = spec.reflectance
	if isGlassSpec or wasGlass then
		local specT = if spec.transparency ~= nil then spec.transparency else 0
		part.Transparency = glassTransparency(part.Transparency, specT)
	end
	return true
end

local function buildingStyle(part: Instance, root: Instance): (boolean, string?, string?)
	local cur = part.Parent
	while cur and cur ~= root.Parent do
		local st = cur:GetAttribute("style")
		local cl = cur:GetAttribute("cladding")
		if type(st) == "string" or type(cl) == "string" then
			return true,
				if type(st) == "string" then st else nil,
				if type(cl) == "string" then cl else nil
		end
		cur = cur.Parent
	end
	return false, nil, nil
end

function ExteriorPbr.apply(model: Instance, styleName: string?): number
	variantCache = {}
	local changed = 0
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local part = d :: BasePart
		if
			part.Transparency >= 0.99
			or part:FindFirstChildOfClass("SurfaceGui")
			or part:FindFirstChildOfClass("SurfaceAppearance")
		then
			continue
		end
		-- 키트가 개별 외장(Cladding)을 명시한 파트는 정확한 변형만 입히고 색은 그대로 둔다.
		local partCladding = part:GetAttribute("Cladding")
		if type(partCladding) == "string" then
			local fam = MaterialSpecs.familyForCladding(partCladding)
			local spec = if fam then MaterialSpecs.get(fam) else nil
			if spec and applySpec(part, spec, true) then
				changed += 1
			end
			CollectionService:AddTag(part, APPLY_TAG)
			continue
		end
		if part:GetAttribute("FacadeExact") == true then
			CollectionService:AddTag(part, APPLY_TAG)
			continue
		end
		if part:GetAttribute("Role") ~= nil then
			CollectionService:AddTag(part, APPLY_TAG)
			continue
		end
		if PROTECTED_MATERIALS[part.Material] or isProtectedName(part.Name) then
			CollectionService:AddTag(part, APPLY_TAG)
			continue
		end
		local family: string? = MaterialSpecs.familyForPartName(part.Name)
		local keepColor = false
		if family == nil then
			local inBuilding, st, cl = buildingStyle(part, model)
			if inBuilding then
				local isBody = part.Name == "Body"
					or part.Name == "GroundBody"
					or part.Name == "MainBuilding"
					or part.Name == "WestWing"
					or part.Name == "SouthAnnex"
					or part.Name == "GroundFiller"
					or part.Name == "GroundFillerE"
					or part.Name == "GroundFillerB"
				if isBody then
					if cl then
						family = MaterialSpecs.familyForCladding(cl)
						keepColor = true
					else
						family = MaterialSpecs.familyForStyle(styleName or st)
					end
				end
				if family == nil then
					local mat = part.Material
					if mat == Enum.Material.Glass then
						family = "glass_shopfront"
					elseif mat == Enum.Material.Metal then
						family = "aluminum_mullion"
					elseif mat == Enum.Material.Brick then
						family = "brick_red"
					elseif mat == Enum.Material.Slate then
						family = "slate_stone"
					elseif mat == Enum.Material.Limestone then
						family = "granite_panel"
					elseif mat == Enum.Material.Granite then
						family = "stone_light"
					elseif mat == Enum.Material.Marble or mat == Enum.Material.CeramicTiles then
						family = "tile_small"
					elseif mat == Enum.Material.Plaster then
						family = "dryvit"
					elseif mat == Enum.Material.RoofShingles then
						family = "roof_shingle"
						keepColor = true
					elseif mat == Enum.Material.ClayRoofTiles then
						family = "roof_tile"
						keepColor = true
					elseif mat == Enum.Material.SmoothPlastic or mat == Enum.Material.Plastic then
						family = if isBody then "dryvit" else nil
					elseif mat == Enum.Material.Concrete then
						family = "painted_concrete"
						-- 학교 백색 띠·파라펫 등 밝은 마감재는 색을 끌어당기지 않는다
						if
							string.find(part.Name, "_band_", 1, true)
							or string.find(part.Name, "Parapet", 1, true)
						then
							keepColor = true
						end
					end
				end
			end
		end
		if family then
			local spec = MaterialSpecs.get(family)
			if spec and applySpec(part, spec, keepColor) then
				changed += 1
			end
		end
		CollectionService:AddTag(part, APPLY_TAG)
	end
	return changed
end

function ExteriorPbr.stats(model: Instance): { [string]: number }
	local counts: { [string]: number } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local key = if d.MaterialVariant ~= "" then d.MaterialVariant else d.Material.Name
			counts[key] = (counts[key] or 0) + 1
		end
	end
	return counts
end

ExteriorPbr.TAG = APPLY_TAG

-- Role 기반 MaterialVariant (Streetscape·키트 파트). 색·투명도는 건드리지 않고 질감만 입힌다.
local ROLE_VARIANT: { [string]: { Enum.Material | string } } = {
	SidewalkPaving = { Enum.Material.Pavement, "RoPavingBlock" },
	SidewalkBand = { Enum.Material.Pavement, "RoPavingBlock" },
	CurbRampPaving = { Enum.Material.Pavement, "RoPavingBlock" },
	PlazaPaving = { Enum.Material.Pavement, "RoPavingBlock" },
	YardConcrete = { Enum.Material.Concrete, "RoConcreteSmooth" },
	Curb = { Enum.Material.Granite, "RoStoneTile" },
	CurbCracked = { Enum.Material.Granite, "RoStoneTile" },
	CurbChipped = { Enum.Material.Granite, "RoStoneTile" },
	CurbLowered = { Enum.Material.Granite, "RoStoneTile" },
	AsphaltPatch = { Enum.Material.Asphalt, "RoAsphaltWorn" },
	AsphaltTrench = { Enum.Material.Asphalt, "RoAsphaltWorn" },
	ParkingLotAsphalt = { Enum.Material.Asphalt, "StreetAsphaltWeathered" },
	WallBrick = { Enum.Material.Brick, "RoRedBrick" },
	WallBrickBeige = { Enum.Material.Brick, "RoBeigeBrick" },
	WallTileSmall = { Enum.Material.CeramicTiles, "RoTileSmall" },
	WallTileLarge = { Enum.Material.CeramicTiles, "RoTileLarge" },
	WallDryvit = { Enum.Material.Plaster, "RoDryvit" },
	WallGranitePanel = { Enum.Material.Limestone, "RoGranitePanel" },
	WallSlateStone = { Enum.Material.Slate, "RoDarkStone" },
	WallMetalPanel = { Enum.Material.Metal, "RoMetalPanel" },
	GatePier = { Enum.Material.Brick, "RoRedBrick" },
	WallPlaster = { Enum.Material.Plaster, "RoPaintedRender" },
	WallBlock = { Enum.Material.Concrete, "RoConcreteSmooth" },
	Parapet = { Enum.Material.Concrete, "RoConcreteSmooth" },
	PenthouseWall = { Enum.Material.Plaster, "RoPaintedRender" },
	RooftopRoomWall = { Enum.Material.Plaster, "RoPaintedRender" },
	RoofShingle = { Enum.Material.RoofShingles, "RoRoofShingle" },
	RoofTile = { Enum.Material.ClayRoofTiles, "RoClayRoofTile" },
	RoofMetalSheet = { Enum.Material.Metal, "RoMetalRoof" },
	GableWall = { Enum.Material.Plaster, "RoDryvit" },
	BaseCourseStone = { Enum.Material.Granite, "RoStoneTile" },
	StorefrontKickplate = { Enum.Material.Granite, "RoStoneTile" },
	ShopPortalJamb = { Enum.Material.Granite, "RoStoneTile" },
	ShopPortalHead = { Enum.Material.Granite, "RoStoneTile" },
	Pilaster = { Enum.Material.Limestone, "RoGranitePanel" },
	FloorBandStone = { Enum.Material.Limestone, "RoGranitePanel" },
	Cornice = { Enum.Material.Limestone, "RoGranitePanel" },
	WindowSill = { Enum.Material.Limestone, "RoGranitePanel" },
	EntranceThreshold = { Enum.Material.Granite, "RoStoneTile" },
	Coping = { Enum.Material.Concrete, "RoConcreteSmooth" },
	SlabReveal = { Enum.Material.Concrete, "RoConcreteSmooth" },
	BalconySlab = { Enum.Material.Concrete, "RoConcreteSmooth" },
	BalconySpandrel = { Enum.Material.Plaster, "RoDryvit" },
	BalconyPartition = { Enum.Material.Plaster, "RoDryvit" },
	PartyWall = { Enum.Material.Concrete, "RoConcreteSmooth" },
}

function ExteriorPbr.applyRoles(model: Instance): number
	variantCache = {}
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if
				d.Transparency >= 0.99
				or d:GetAttribute("FacadeExact") == true
				or d:GetAttribute("Cladding") ~= nil
			then
				continue
			end
			local role = d:GetAttribute("Role")
			local rv = if type(role) == "string" then ROLE_VARIANT[role] else nil
			if rv and hasVariant(rv[2] :: string) then
				-- ShopPortalJamb/Head may be metal or granite; only apply stone variant to stone material.
				if
					(role == "ShopPortalJamb" or role == "ShopPortalHead")
					and d.Material ~= Enum.Material.Granite
				then
					continue
				end
				d.Material = rv[1] :: Enum.Material
				d.MaterialVariant = rv[2] :: string
				n += 1
			end
		end
	end
	return n
end

return ExteriorPbr
