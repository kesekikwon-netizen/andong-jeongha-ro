--!strict
-- 간판/어닝/1층 상가 전면 입체 디테일 진입점 (Builder.buildDetails 에서 applyRotation 전에 호출).
-- Scene1ShopData -> Scene1SignKit + Scene1Shopfront 로 407동 전체에 확장 적용된다.
--  * 검증된 상가: 실측 기반 8종 입체 간판(채널·플렉스박스·돌출세로·창문레터링·현수막·어닝·현판·입간판) +
--    유리창 깊이 디오라마·따뜻한 실내등·외부 소품.
--  * 미검증 상가: 가짜 상호 금지, 평면 흰 간판판 제거 + 셔터·커튼·불투명 시트지 중립 전면.

local Scene1Types = require(script.Parent.Parent.Signs.Scene1Types)
local Scene1ShopData = require(script.Parent.Parent.Signs.Scene1ShopData)
local Scene1SignKit = require(script.Parent.Parent.Signs.Scene1SignKit)
local Scene1Shopfront = require(script.Parent.Parent.Signs.Scene1Shopfront)

local SignDetail = {}

-- 상시 팔레트 (기존 모듈 호환 유지)
local METAL = Color3.fromRGB(120, 124, 130)
local NEON = Color3.fromRGB(240, 238, 226)

local function normCtx(ctx: any, record: any, model: Instance): Scene1Types.BuildingCtx
	if type(ctx) ~= "table" then
		ctx = {}
	end
	local params = if type(record) == "table" and type(record.params) == "table"
		then record.params
		else {}
	local floors = tonumber(ctx.floors) or 1
	local floorHeight = tonumber(ctx.floorHeight) or 3.6
	return {
		ox = tonumber(ctx.ox) or 0,
		oz = tonumber(ctx.oz) or 0,
		width = tonumber(ctx.width) or 8,
		depth = tonumber(ctx.depth) or 8,
		floors = floors,
		floorHeight = floorHeight,
		totalHeight = tonumber(ctx.totalHeight) or (floors * floorHeight),
		facing = if ctx.facing == "north" then "north" else "south",
		detailLevel = tonumber(ctx.detailLevel) or 1,
		hash = math.floor(tonumber(ctx.hash) or 0),
		hasMainSign = ctx.hasMainSign == true,
		isVerified = ctx.isVerified == true,
		signBg = if typeof(ctx.signBg) == "Color3"
			then ctx.signBg
			else Color3.fromRGB(238, 238, 240),
		isShop = ctx.isShop == true,
		piloti = params.piloti == true or model:FindFirstChild("PilotiSlab") ~= nil,
		hasInterior = model:GetAttribute("interior") ~= nil
			or model:FindFirstChild("ShopFloor", true) ~= nil,
	}
end

-- 시그니처는 FacadeDetail 과 동일: (model, record, profile, ctx) -> 추가/보정 파트 수.
function SignDetail.build(model: Instance, record: any, _profile: any, ctx: any): number
	if not model:IsA("Model") then
		return 0
	end
	-- 아파트 단지 명판·측벽 동번호 보정 (your_part_now)
	if type(record) == "table" and record.kind == "apartment" then
		return Scene1SignKit.upgradeApartmentBoards(model, record)
	end
	if type(record) == "table" and record.kind ~= "shophouse" then
		return 0
	end

	local c = normCtx(ctx, record, model)
	local shopProfile = Scene1ShopData.resolve(record, c)

	local signCount = Scene1SignKit.buildForBuilding(model, shopProfile, c)
	local frontCount = Scene1Shopfront.buildForBuilding(model, shopProfile, c)
	return signCount + frontCount
end

SignDetail.METAL = METAL
SignDetail.NEON = NEON

return SignDetail
