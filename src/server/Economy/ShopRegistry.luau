--!strict
-- 빌드된 지구(district)에서 상가 모델을 찾아 상거래 인덱스를 만든다.
-- Builder 가 만든 모델은 blockId(데이터 id)·verified 속성을 갖는다.
-- 카탈로그 키(shopKey)는 데이터 id 또는 도로명주소이므로, 모델의 blockId/name 과 대응한다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Catalog = require(ReplicatedStorage.Shared.Economy.Catalog)
local EconomyTypes = require(ReplicatedStorage.Shared.Economy.EconomyTypes)

export type BoundShop = {
	shopKey: string,
	model: Model?,
	blockId: string,
	verified: boolean,
	position: Vector3?, -- 모델 원점(스터드). 거리 검증에 쓴다.
}

local ShopRegistry = {}

local byKey: { [string]: BoundShop } = {}
local boundDistrict: Instance? = nil

-- "#suffix" 형태 점포 키의 접두(건물 키)를 O(1) 조회 테이블로 만든다.
local function buildBaseShopMap(shops: { EconomyTypes.ShopInfo }): { [string]: string }
	local map: { [string]: string } = {}
	for _, shop in shops do
		local base = string.match(shop.shopKey, "^(.-)#")
		if base ~= nil and base ~= "" and map[base] == nil then
			map[base] = base
		end
	end
	return map
end

-- 모델이 카탈로그의 어떤 shopKey 와 대응되는지 찾는다.
-- 우선순위: blockId(id 키) → blockId#suffix(같은 건물 다른 점포) → name(주소 키).
local function resolveShopKey(model: Model, baseShopMap: { [string]: string }): string?
	local blockId = model:GetAttribute("blockId")
	if type(blockId) == "string" and blockId ~= "" then
		if Catalog.getShop(blockId) then
			return blockId
		end
		if baseShopMap[blockId] then
			return blockId
		end
	end
	local name = model.Name
	if type(name) == "string" and name ~= "" then
		if Catalog.getShop(name) then
			return name
		end
		if baseShopMap[name] then
			return name
		end
	end
	return nil
end

-- district: Builder.build() 가 반환한 Folder 또는 그 하위 컨테이너.
function ShopRegistry.bind(district: Instance): number
	byKey = {}
	boundDistrict = district

	local shops = Catalog.listShops()
	local baseShopMap = buildBaseShopMap(shops)

	local count = 0
	for _, desc in district:GetDescendants() do
		if desc:IsA("Model") then
			local model = desc :: Model
			local shopKey = resolveShopKey(model, baseShopMap)
			if shopKey then
				local blockIdAttr = model:GetAttribute("blockId")
				local pivot = model:GetPivot().Position
				byKey[shopKey] = {
					shopKey = shopKey,
					model = model,
					blockId = if type(blockIdAttr) == "string" then blockIdAttr else model.Name,
					verified = model:GetAttribute("verified") == true,
					position = pivot,
				}
				count += 1
			end
		end
	end

	-- 모델이 없는 카탈로그 점포(실내 미생성 등)도 조회 인덱스에는 두되 position = nil 로 남겨
	-- 거리 검증(withinRange)에서는 반드시 거절(fail-closed)되도록 한다.
	for _, shop in shops do
		local base = string.match(shop.shopKey, "^(.-)#")
		local ownerKey = if base ~= nil then base else shop.shopKey
		if not byKey[shop.shopKey] and byKey[ownerKey] then
			byKey[shop.shopKey] = {
				shopKey = shop.shopKey,
				model = byKey[ownerKey].model,
				blockId = byKey[ownerKey].blockId,
				verified = byKey[ownerKey].verified,
				position = byKey[ownerKey].position,
			}
		elseif not byKey[shop.shopKey] then
			byKey[shop.shopKey] = {
				shopKey = shop.shopKey,
				model = nil,
				blockId = shop.shopKey,
				verified = shop.verified,
				position = nil,
			}
		end
	end

	return count
end

function ShopRegistry.get(shopKey: string): BoundShop?
	if type(shopKey) ~= "string" or shopKey == "" then
		return nil
	end
	return byKey[shopKey]
end

function ShopRegistry.boundDistrict(): Instance?
	return boundDistrict
end

function ShopRegistry.count(): number
	local n = 0
	for _ in byKey do
		n += 1
	end
	return n
end

-- 플레이어 캐릭터가 점포와 충분히 가까운지 검증(fail-closed).
-- 캐릭터 없음·사망·미바인딩 점포·비정상 거리 인자(NaN/Inf/음수)는 전부 false.
function ShopRegistry.withinRange(shopKey: string, character: Model?, maxMeters: number): boolean
	if type(shopKey) ~= "string" or shopKey == "" then
		return false
	end
	if
		type(maxMeters) ~= "number"
		or maxMeters ~= maxMeters
		or maxMeters <= 0
		or maxMeters == math.huge
	then
		return false
	end
	local bound = byKey[shopKey]
	if not bound or not bound.position then
		return false
	end
	if bound.model and bound.model.Parent == nil then
		return false
	end
	if not character or character.Parent == nil then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health <= 0 then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local distance = (root.Position - bound.position).Magnitude
	if distance ~= distance then
		return false
	end
	return distance <= maxMeters * Config.StudsPerMeter
end

-- 검수용: 인덱스 초기화.
function ShopRegistry._resetForTest(): ()
	byKey = {}
	boundDistrict = nil
end

ShopRegistry.Catalog = Catalog
ShopRegistry._types = EconomyTypes

return ShopRegistry
