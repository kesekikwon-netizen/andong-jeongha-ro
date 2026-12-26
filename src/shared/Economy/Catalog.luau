--!strict
-- 원화(₩) 상거래 카탈로그 파사드.
-- 실제 데이터는 Shared/Data/CommerceCatalog.luau 에 있다(정하동 실존 점포 기반).
-- 서버·클라이언트는 이 모듈(Catalog)만 require 하면 된다.

local CommerceCatalog = require(script.Parent.Parent.Data.CommerceCatalog)
local EconomyTypes = require(script.Parent.EconomyTypes)

export type ShopProduct = EconomyTypes.ShopProduct
export type ShopInfo = EconomyTypes.ShopInfo

local Catalog = {}

function Catalog.getShop(shopKey: string): EconomyTypes.ShopInfo?
	return CommerceCatalog.getShop(shopKey)
end

function Catalog.getShopByKind(kind: string): { EconomyTypes.ShopInfo }
	return CommerceCatalog.getShopByKind(kind)
end

function Catalog.getProduct(
	shopKey: string,
	productId: string
): (EconomyTypes.ShopProduct?, EconomyTypes.ShopInfo?)
	return CommerceCatalog.getProduct(shopKey, productId)
end

function Catalog.listShops(): { EconomyTypes.ShopInfo }
	return CommerceCatalog.listShops()
end

function Catalog.validate(): { string }
	return CommerceCatalog.validate()
end

return Catalog
