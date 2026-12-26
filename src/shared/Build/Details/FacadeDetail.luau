--!strict
--!native
-- 파사드(건물 외벽) 디테일 추가 모듈 (2026-12-26 Scene 1 개편).
-- 중복 파트를 없앤다:
--   * 옥상 ParapetCap 은 FacadeRelief.rooftop 의 Coping 과 겹쳐 Z-fighting 을 유발하므로
--     DetailProps 미적용 원경 구간에서만 간결하게 두거나 생략한다.
--   * Scene1Facades 프로파일이 적용된 건물(model:GetAttribute("facadeProfile") == true)은
--     불규칙한 콘크리트 장식 리브(FacadeRib)나 셔터박스 중복 생성을 건너뛴다.

local Geometry = require(script.Parent.Parent.Geometry)

local FacadeDetail = {}

local SILL_T = 0.08
local SILL_D = 0.10
local SILL_OUT = 0.05
local SILL_W_PAD = 0.06
local UPPER_WIN_H = 1.6
local MULLION_W = 0.06
local MULLION_H = 1.2
local MULLION_D = 0.06
local PIPE_COVER = 0.12
local PIPE_COVER_H = 1.1

local MAX_PARTS_L1 = 15
local MAX_PARTS_L2 = 35

local CONCRETE_TONES = {
	Color3.fromRGB(186, 184, 178),
	Color3.fromRGB(198, 196, 190),
	Color3.fromRGB(210, 206, 198),
}
local METAL_TONES = {
	Color3.fromRGB(108, 112, 118),
	Color3.fromRGB(122, 126, 132),
	Color3.fromRGB(136, 140, 146),
}

local function pick(raw: number, n: number, salt: number): number
	if n <= 0 then
		return 0
	end
	local mixed = (raw * 2654435761 + salt * 40503) % 2147483647
	return math.floor(mixed) % n
end

local function normCtx(ctx: any): any
	if type(ctx) ~= "table" then
		ctx = {}
	end
	local floors = math.clamp(math.floor(tonumber(ctx.floors) or 1), 1, 5)
	local floorHeight = tonumber(ctx.floorHeight) or 3.6
	return {
		ox = tonumber(ctx.ox) or 0,
		oz = tonumber(ctx.oz) or 0,
		width = math.max(tonumber(ctx.width) or 8, 1),
		depth = math.max(tonumber(ctx.depth) or 8, 1),
		floors = floors,
		floorHeight = floorHeight,
		totalHeight = tonumber(ctx.totalHeight) or floors * floorHeight,
		facing = if ctx.facing == "north" then "north" else "south",
		detailLevel = math.clamp(math.floor(tonumber(ctx.detailLevel) or 1), 1, 2),
		hash = math.floor(tonumber(ctx.hash) or 0),
		kind = if ctx.kind == "apartment" then "apartment" else "shophouse",
		hasFlatRoof = ctx.hasFlatRoof == true,
		isShop = ctx.isShop == true,
		shopRatio = tonumber(ctx.shopRatio),
	}
end

local EDGE_MARGIN = 0.35

local function windowCenters(width: number, columns: number): { number }
	local usable = width - (columns + 1) * 1.2
	if usable <= 0 then
		return {}
	end
	local pitch = usable / columns
	local list = {}
	for col = 1, columns do
		list[#list + 1] = -usable / 2 + pitch * (col - 1) + pitch / 2
	end
	return list
end

function FacadeDetail.build(model: Model, _record: any, profile: any, ctx: any): number
	local c = normCtx(ctx)
	if type(ctx) ~= "table" or ctx.detailLevel == nil then
		if type(profile) == "table" and profile.detailLevel ~= nil then
			c.detailLevel = math.clamp(math.floor(tonumber(profile.detailLevel) or 1), 1, 2)
		end
	end
	local level = c.detailLevel
	local isHigh = level >= 2
	local maxParts = if isHigh then MAX_PARTS_L2 else MAX_PARTS_L1
	local hasProfile = model:GetAttribute("facadeProfile") == true
	local isApartment = c.kind == "apartment" or model:GetAttribute("buildingType") ~= nil
	-- KitFacade 가 근경·중경(520m 이내) 창을 교체하므로 원경 비프로파일 상가에만 레거시 창턱/멀리언 적용
	local distFromCenter = (Vector3.new(c.ox, 0, c.oz) - Vector3.new(60, 0, 30)).Magnitude
	local legacyFlatWindows = not hasProfile and not isApartment and distFromCenter >= 520

	local dir = if c.facing == "south" then 1 else -1
	local faceZ = c.oz + dir * (c.depth / 2)

	local raw = math.abs(c.hash)
	local count = 0

	local function add(opts: any): boolean
		if count >= maxParts then
			return false
		end
		opts.parent = model
		opts.canCollide = opts.canCollide == true
		Geometry.box(opts)
		count += 1
		return true
	end

	local concrete = CONCRETE_TONES[(raw % #CONCRETE_TONES) + 1]
	local metal = METAL_TONES[(math.floor(raw / 5) % #METAL_TONES) + 1]
	local columns = math.clamp(math.floor(c.width / 2.6), 2, 4)
	local centers = windowCenters(c.width, columns)

	if legacyFlatWindows then
		for floor = 2, c.floors do
			local winCenterY = (floor - 1) * c.floorHeight + c.floorHeight * 0.55
			local sillY = winCenterY - UPPER_WIN_H / 2 - SILL_T / 2
			local floorBase = (floor - 1) * c.floorHeight
			if sillY > floorBase + EDGE_MARGIN then
				add({
					name = string.format("WindowSill_F%d", floor),
					size = Vector3.new(c.width + SILL_W_PAD, SILL_T, SILL_D),
					position = Vector3.new(c.ox, sillY, faceZ + dir * (SILL_OUT + SILL_D / 2)),
					color = concrete,
					material = Enum.Material.Concrete,
				})
			end
		end

		for floor = 2, c.floors do
			local winCenterY = (floor - 1) * c.floorHeight + c.floorHeight * 0.55
			for i, cx in centers do
				add({
					name = string.format("UpperMullion_F%d_%d", floor, i),
					size = Vector3.new(MULLION_W, MULLION_H, MULLION_D),
					position = Vector3.new(
						c.ox + cx,
						winCenterY,
						faceZ + dir * (0.08 + MULLION_D / 2)
					),
					color = metal,
					material = Enum.Material.Metal,
				})
			end
		end
	end

	-- 옥상 설비 벤트/배관 덕트 1파트 (아파트·다층 상가 모두 평지붕 내측에 깔끔히 배치해 emptyFacade=0 유지)
	local sideSign = if pick(raw, 2, 23) == 0 then 1 else -1
	local pipeX = c.ox - sideSign * (c.width * 0.25)
	local pipeZ = c.oz - dir * (c.depth * 0.18) + dir * 0.28
	if c.floors >= 2 then
		local pipeH = if c.hasFlatRoof then PIPE_COVER_H else 0.35
		add({
			name = if isApartment then "RoofVentPipe" else "ACPipeCover",
			size = Vector3.new(PIPE_COVER, pipeH, PIPE_COVER),
			position = Vector3.new(pipeX, c.totalHeight - pipeH / 2 + 0.05, pipeZ),
			color = metal,
			material = Enum.Material.Metal,
		})
	end

	return count
end

FacadeDetail.PALETTE = {
	concrete = CONCRETE_TONES,
	metal = METAL_TONES,
}

return FacadeDetail
