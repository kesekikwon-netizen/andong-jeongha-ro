--!strict
-- Unified facade profile registry (verdict_facade_1).
-- Loads Data/Scene1Facades plus optional block modules under Data/Facades/
-- (BlockGangnam1, BlockGangnam2_14, BlockInnerSouth, BlockOuterBarrier)
-- as each block lands, exposing a single read-only lookup API to Shophouse,
-- KitFacade, and Scene1FacadesValidator.

local FacadeTypes = require(script.Parent.FacadeTypes)
local Scene1Facades = require(script.Parent.Scene1Facades)

export type FacadeProfile = FacadeTypes.FacadeProfile

local BLOCK_MODULES: { string } = {
	"BlockGangnam1",
	"BlockGangnam2_14",
	"BlockInnerSouth",
	"BlockOuterBarrier",
}

local Facades = {}

local BY_ID: { [string]: FacadeProfile } = {}
local BY_NAME: { [string]: FacadeProfile } = {}
local LOADED_BLOCKS: { string } = { "Scene1Facades" }
local TOTAL_COUNT = 0

local function ingest(tbl: { [string]: FacadeProfile })
	for id, profile in tbl do
		if BY_ID[id] == nil then
			BY_ID[id] = profile
			TOTAL_COUNT += 1
		end
		if profile.name ~= "" and BY_NAME[profile.name] == nil then
			BY_NAME[profile.name] = profile
		end
	end
end

ingest(Scene1Facades.BY_ID)

for _, modName in BLOCK_MODULES do
	local child = script:FindFirstChild(modName)
	if child and child:IsA("ModuleScript") then
		local ok, mod = pcall(require, child)
		if ok and type(mod) == "table" and type((mod :: any).BY_ID) == "table" then
			ingest((mod :: any).BY_ID)
			table.insert(LOADED_BLOCKS, modName)
		end
	end
end

Facades.BY_ID = BY_ID
Facades.BY_NAME = BY_NAME
Facades.BLOCK_MODULES = BLOCK_MODULES

function Facades.get(idOrName: string?, fallbackName: string?): FacadeProfile?
	if idOrName and BY_ID[idOrName] then
		return BY_ID[idOrName]
	end
	if idOrName and BY_NAME[idOrName] then
		return BY_NAME[idOrName]
	end
	if fallbackName and BY_NAME[fallbackName] then
		return BY_NAME[fallbackName]
	end
	return nil
end

function Facades.all(): { [string]: FacadeProfile }
	return BY_ID
end

function Facades.count(): number
	return TOTAL_COUNT
end

function Facades.loadedBlocks(): { string }
	return LOADED_BLOCKS
end

return Facades
