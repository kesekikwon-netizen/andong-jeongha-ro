--!strict
-- DetailProps: 상자형 건물에 깊이를 더하는 디테일 소품 통합 진입점.
--   DetailProps.apply(buildingModel, spec, opts) -> ApplyResult
-- 호출 시점: Builder.buildDetails 안, KitFacade.build 다음, applyRotation 이전(축정렬 상태, 미터 좌표).
-- 순서(우선순위): FacadeRelief(실루엣) → ShopfrontDepth(1층 상가) → AlleyMicroDetails(옆·뒷벽) .
-- 예산: 티어별 partBudget 을 누적 비율로 나눠 쓰고, 앞 모듈이 남긴 몫은 뒤로 넘어간다. 총합은 절대 limit 를 넘지 않는다.
-- 결정론: 같은 seed(기본 spec.id) → 같은 결과. 모든 파트 Role 어트리뷰트, CanCollide/CanTouch=false, Anchored.
-- 금지: 로드뷰 이미지 텍스처, 가짜 상호·임의 글자(텍스트 객체를 만들지 않음), 얼리액세스 기능.

local Shared = require(script.Shared)
local ShopfrontDepth = require(script.ShopfrontDepth)
local AlleyMicroDetails = require(script.AlleyMicroDetails)
local FacadeRelief = require(script.FacadeRelief)
local KitCommon = require(script.Parent.Kits.KitCommon)

local DetailProps = {}
DetailProps.VERSION = "1.0.0"
DetailProps.ShopfrontDepth = ShopfrontDepth
DetailProps.AlleyMicroDetails = AlleyMicroDetails
DetailProps.FacadeRelief = FacadeRelief

-- 건물 1동당 기본 예산 (KitFacade 예산과 별개)
DetailProps.BUDGETS = { near = 150, mid = 40, far = 8 }
-- 누적 비율: relief 까지, shopfront 까지, alley 까지(=1)
local SHARES: { [string]: { [string]: number } } = {
	near = { relief = 0.35, shopfront = 0.65, alley = 1 },
	mid = { relief = 0.45, shopfront = 0.75, alley = 1 },
	far = { relief = 1, shopfront = 1, alley = 1 },
}
DetailProps.SHARES = SHARES
-- 거리 티어 (KitFacade 와 같은 중심·반경 + far)
DetailProps.CENTER = Vector3.new(60, 0, 30)
DetailProps.NEAR_R = 230
DetailProps.MID_R = 520
DetailProps.FAR_R = 1200

export type Tier = KitCommon.Lod
export type SideState = string -- "party" | "alley" | "open"
export type Spec = {
	ox: number,
	oz: number,
	width: number,
	depth: number,
	floors: number,
	floorHeight: number,
	totalHeight: number?,
	facing: string?, -- "south" | "north"
	hasFlatRoof: boolean?,
	isShop: boolean?,
	kind: string?, -- "shophouse" | "apartment" | ...
	id: any?,
	columns: number?, -- Shophouse params.columns (출입문 위치 계산)
	sides: { [string]: SideState }?, -- 방향별 상태. 기본: 뒤 = alley, 동/서 = open
	clearance: { [string]: number }?, -- 방향별 벽 앞 여유(m). 기본: 앞 1.5, 그 밖 1.2
	parapetHeight: number?,
	windowKit: boolean?, -- true 면 창 relief 생략 (KitFacade 가 WindowKit 창을 만든 경우)
	windows: any?, -- FacadeRelief.WindowLayout (평면창 건물만)
	awning: (boolean | string)?, -- 차양: true(로드뷰 확인) | false | "auto"(기본)
	awningColor: Color3?, -- 로드뷰에서 확인한 차양 색
	aframe: (boolean | string)?, -- 글자 없는 A형 입간판: true | false | "auto"
	kitRooftop: boolean?, -- true 면 물탱크·안테나 생략 (RooftopEquipment.scatter 가 돈 경우)
	tier: Tier?,
}
export type Opts = {
	tier: any?,
	partBudget: number?,
	seed: any?,
	budget: KitCommon.Budget?, -- 공유 예산(있으면 남은 만큼으로 상한, 쓴 만큼 차감)
	include: { [string]: boolean }?, -- { relief=false, shopfront=false, alley=false, rooftop=false }
	style: any?,
}
export type ApplyResult = {
	model: Model,
	parts: number,
	dropped: number,
	tier: Tier,
	limit: number,
	byModule: { [string]: number },
}

function DetailProps.tierFor(ox: number, oz: number, center: Vector3?): Tier?
	local d = (Vector3.new(ox, 0, oz) - (center or DetailProps.CENTER)).Magnitude
	if d < DetailProps.NEAR_R then
		return "near"
	elseif d < DetailProps.MID_R then
		return "mid"
	elseif d < DetailProps.FAR_R then
		return "far"
	end
	return nil
end

local OPP = { south = "north", north = "south", east = "west", west = "east" }

function DetailProps.apply(model: Instance, spec: Spec, opts: Opts?): ApplyResult
	local o: Opts = opts or {}
	local tier: Tier = KitCommon.normLod(o.tier or spec.tier)
	local limit = math.max(0, math.floor(o.partBudget or DetailProps.BUDGETS[tier]))
	if o.budget then
		limit = math.min(limit, KitCommon.remaining(o.budget))
	end
	local include: { [string]: boolean } = (o.include or {}) :: { [string]: boolean }
	local style = o.style
	local seedBase =
		tostring(o.seed or spec.id or string.format("%.2f:%.2f", spec.ox or 0, spec.oz or 0))

	local root = KitCommon.newModel(model, "DetailProps", Shared.KIT, tier)
	local W, Dp = spec.width or 8, spec.depth or 8
	local floors = math.max(1, math.floor(spec.floors or 2))
	local fh = spec.floorHeight or 3.2
	local Ht = spec.totalHeight or floors * fh
	local ox, oz = spec.ox or 0, spec.oz or 0
	local front = if spec.facing == "north" then "north" else "south"
	local back = OPP[front]
	local kind = spec.kind or "shophouse"
	local flat = spec.hasFlatRoof == true or kind == "apartment"
	local parapetH = spec.parapetHeight
		or (if kind == "apartment" then 0.6 elseif flat then 0.9 else 0)
	local sides = spec.sides or {}
	local clearMap = spec.clearance or {}

	local function state(dir: string): string
		if dir == front then
			return "street"
		end
		return sides[dir] or (if dir == back then "alley" else "open")
	end
	local function clearance(dir: string): number
		return clearMap[dir] or (if dir == front then 1.5 else 1.2)
	end
	local function face(dir: string): (CFrame, number)
		if dir == "south" then
			return KitCommon.wallFrame(Vector3.new(ox, 0, oz + Dp / 2), "south", 0), W
		elseif dir == "north" then
			return KitCommon.wallFrame(Vector3.new(ox, 0, oz - Dp / 2), "north", 0), W
		elseif dir == "east" then
			return KitCommon.wallFrame(Vector3.new(ox + W / 2, 0, oz), "east", 0), Dp
		end
		return KitCommon.wallFrame(Vector3.new(ox - W / 2, 0, oz), "west", 0), Dp
	end
	local function localX(cf: CFrame, wx: number, wz: number): number
		return (Vector3.new(wx, 0, wz) - cf.Position):Dot(cf.RightVector)
	end

	-- Shophouse 1층 치수 (Kits/Shophouse.luau 와 같은 공식)
	local cols = math.max(1, spec.columns or 3)
	local usable = math.max(W - (cols + 1) * 0.6, W * 0.6)
	local isShop = spec.isShop == true and kind == "shophouse"

	local used, dropped = 0, 0
	local byModule: { [string]: number } = {}
	local shares = SHARES[tier]

	local function run(name: string, fn: (KitCommon.Budget) -> number)
		local cap = math.floor(limit * shares[name] + 1e-6) - used
		cap = math.clamp(cap, 0, limit - used)
		local b: KitCommon.Budget = { limit = cap, used = 0, lod = tier }
		local d = 0
		if cap > 0 then
			d = fn(b)
		end
		used += b.used
		dropped += d
		byModule[name] = b.used
	end

	-- 1) relief: 앞면 → 평지붕 → (near) 열린 옆·뒷면
	if include.relief ~= false then
		run("relief", function(b)
			local d = 0
			local fcf, flen = face(front)
			local r = FacadeRelief.build(root, fcf, {
				width = flen,
				height = Ht,
				floors = floors,
				floorHeight = fh,
				parapetHeight = parapetH,
				openingSpan = if isShop then usable else nil,
				windows = if spec.windowKit then nil else spec.windows,
			}, style, seedBase .. ":rf", tier, b)
			d += r.dropped
			if flat and include.rooftop ~= false then
				local roofCf = KitCommon.flatFrame(Vector3.new(ox, Ht, oz), 0)
				local auto = if spec.kitRooftop then false else "auto"
				local rr = FacadeRelief.rooftop(root, roofCf, {
					width = W,
					depth = Dp,
					parapetHeight = parapetH,
					front = front,
					tank = auto,
					antenna = auto,
				}, style, seedBase .. ":roof", tier, b)
				d += rr.dropped
			end
			if tier == "near" then
				for _, dir in { back, "east", "west" } do
					if state(dir) ~= "party" then
						local cf, len = face(dir)
						local rs = FacadeRelief.build(root, cf, {
							width = len,
							height = Ht,
							floors = floors,
							floorHeight = fh,
							parapetHeight = parapetH,
							reveals = false,
						}, style, seedBase .. ":r" .. dir, tier, b)
						d += rs.dropped
					end
				end
			end
			return d
		end)
	end

	-- 2) shopfront: 상가 정면 1층
	if include.shopfront ~= false and isShop and tier ~= "far" then
		run("shopfront", function(b)
			local fcf, flen = face(front)
			local fzW = if front == "south" then oz + Dp / 2 else oz - Dp / 2
			local doorW = math.min(1.6, math.max(1.1, W * 0.22))
			local doorXW = ox - usable / 2 + math.min(doorW * 0.65, W * 0.2)
			local r = ShopfrontDepth.build(root, fcf, {
				width = flen,
				span = usable,
				doorX = localX(fcf, doorXW, fzW),
				doorWidth = doorW,
				clearance = clearance(front),
				awning = spec.awning,
				awningColor = spec.awningColor,
				aframe = spec.aframe,
			}, style, seedBase .. ":sf", tier, b)
			return r.dropped
		end)
	else
		byModule.shopfront = 0
	end

	-- 3) alley: 뒤 → alley 옆 → open 옆 (mid 는 뒤만). 맞벽 제외.
	if include.alley ~= false and tier ~= "far" then
		run("alley", function(b)
			local d = 0
			local dirs = { back }
			if tier == "near" then
				for _, want in { "alley", "open" } do
					for _, dir in { "east", "west" } do
						if state(dir) == want then
							table.insert(dirs, dir)
						end
					end
				end
			end
			for _, dir in dirs do
				if state(dir) ~= "party" then
					local cf, len = face(dir)
					-- 뒷벽 기존 WallAC(+x 쪽)를 피해 실외기 스택은 월드 -x 쪽
					local acSide: number? = nil
					if dir == back and math.abs(cf.RightVector.X) > 0.5 then
						acSide = if cf.RightVector.X > 0 then -1 else 1
					end
					local r = AlleyMicroDetails.build(root, cf, {
						width = len,
						floors = floors,
						floorHeight = fh,
						wallHeight = Ht,
						role = if dir == back then "rear" else "side",
						clearance = clearance(dir),
						acSide = acSide,
					}, style, seedBase .. ":al" .. dir, tier, b)
					d += r.dropped
				end
			end
			return d
		end)
	else
		byModule.alley = 0
	end

	if o.budget then
		KitCommon.charge(o.budget, used)
	end
	root:SetAttribute("PartCount", used)
	root:SetAttribute("PartBudget", limit)
	return {
		model = root,
		parts = used,
		dropped = dropped,
		tier = tier,
		limit = limit,
		byModule = byModule,
	}
end

return DetailProps
