--!strict
--!native
-- 노면 노후화: 아스팔트 보수 패치(새것=진함, 오래된 것=회색), 균열(종·횡·거북등 근사), 굴착 복구 띠(도시가스·상수도
-- 공사 자국), 물웅덩이 영역(측구·빗물받이 주변 저점). 모두 노면 위 1cm 미만 평판.
-- Role 로 재질 패스가 패치 질감·우천 반사(PuddleZone → Reflectance/Water)를 처리할 수 있게 한다.
-- 예산 마지막 순서로 생성 → 예산이 모자라면 가장 먼저 잘린다.

local Util = require(script.Parent.Util)
local RoadIndex = require(script.Parent.RoadIndex)
local Street = require(script.Parent.Parent.Kits.Street)

local Wear = {}

local PATCH_FRESH = Color3.fromRGB(52, 54, 58)
local PATCH_OLD = Color3.fromRGB(68, 70, 74)

local function styleAsphalt(p: Part?, role: string)
	if not p then
		return
	end
	p:SetAttribute("Role", role)
	p.Material = Enum.Material.Asphalt
	p.MaterialVariant = Street.MATS.asphalt
end

local function onRoad(ctx: Util.Ctx, r: RoadIndex.Road, p: Vector3): boolean
	return not RoadIndex.onOtherRoad(ctx.index, r, p, -0.2)
end

-- 도로 1개. dy = 이 도로 노면 윗면 - Util.ROAD_TOP (학교 둘레 오버레이 0.02)
function Wear.road(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance, dy: number)
	local L = Util.LOD[r.lod]
	if L.wear <= 0 or r.length < 6 then
		return
	end
	local rng = Util.rng(ctx, "wear", r.id)
	local per100 = r.length / 100 * L.wear
	local age = Util.chance(ctx, "age", r.id) -- 0 = 최근 재포장, 1 = 오래된 도로
	-- 보수 패치 (새 아스팔트 보수 / 오래된 퇴색 패치 + 근거리 타르 실링 테두리)
	local patchCount = math.floor(per100 * (1.8 + age * 3.2) + rng:NextNumber())
	if r.source == "school" then
		patchCount = math.max(patchCount, math.floor(r.length / 26))
	end
	for _ = 1, patchCount do
		local s = rng:NextNumber() * r.length
		local p, dir = RoadIndex.sample(r, s)
		local w = 0.9 + rng:NextNumber() * math.min(2.8, r.width * 0.48)
		local l = 1.0 + rng:NextNumber() * 3.8
		local lat = (rng:NextNumber() - 0.5) * (r.width - w - 0.4)
		local c = p + Util.right(dir) * lat
		if onRoad(ctx, r, c) then
			local old = rng:NextNumber() < 0.45
			local topY = (Util.Y_WEAR + dy) + 0.002
			local patch = Util.flatStrip(
				ctx,
				parent,
				"AsphaltPatch",
				c,
				dir,
				w,
				l,
				topY,
				0.005,
				Util.lerpColor(if old then PATCH_OLD else PATCH_FRESH, 0.05, rng),
				Enum.Material.Asphalt
			)
			styleAsphalt(patch, "StreetAsphaltPatch")
		end
	end
	-- 굴착 복구 띠(길이방향, 오래된 도로·학교 둘레 상수도/가스 굴착 흔적; 검은 테두리·굵은 균열 막대 제거)
	if r.length > 25 and (r.source == "school" or rng:NextNumber() < 0.3 + age * 0.4) then
		local len = math.min(r.length - 8, 10 + rng:NextNumber() * 24)
		local s = 4 + rng:NextNumber() * (r.length - len - 8) + len / 2
		local p, dir = RoadIndex.sample(r, s)
		local lat = (rng:NextNumber() - 0.5) * (r.width - 1.4)
		local c = p + Util.right(dir) * lat
		if onRoad(ctx, r, c) then
			local tr = Util.flatStrip(
				ctx,
				parent,
				"AsphaltTrench",
				c,
				dir,
				0.65 + rng:NextNumber() * 0.4,
				len,
				(Util.Y_WEAR + dy) + 0.003,
				0.005,
				Util.lerpColor(PATCH_FRESH, 0.05, rng),
				Enum.Material.Asphalt
			)
			styleAsphalt(tr, "StreetAsphaltPatch")
		end
	end
end

function Wear.build(ctx: Util.Ctx): number
	local before = ctx.total
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate then
			Wear.road(ctx, r, ctx.shared.roadModel(r), 0)
		end
	end
	return ctx.total - before
end

return Wear
