--!strict
-- 학교 교정 소나무·생울타리(회양목/사철나무) 화단 조경.
-- 실측 근거: Data/Blocks.luau (school-main, rotationY = +6.5° around (0, 0),
--   site = { width = 108.5, depth = 106.5, offsetX = 50.2, offsetZ = 1.2 },
--   gate = { width = 6.8, offsetZ = 16.5 }) + 카카오 로드뷰 01, 14, 17, 18, 19, 21.
--
-- 배치 원칙(urgent_nature_weeds & critic_review.md):
--   * 모든 학교 생울타리와 교정 수목은 반드시 school-main +6.5° 회전 프레임으로 변환해
--     흰색 학교 담장 안쪽에만 배치한다(절대 바깥 콘크리트 보도 위에 두지 않는다).
--   * 모든 생울타리는 0.34m 화강석 화단 경계석(HedgePlanterCurb) + 0.30m 화단 흙(HedgeSoilBed)
--     위에서만 자란다(맨 콘크리트 위 단독 관목 0건).
--   * 본관·서관·별관·동측/서측 배움터지킴이실·동측 파란지붕 부속동·운동장 트랙·정문 개구부를
--     모두 비워 건물/담장 관통 0건.
--   * 기존 School.luau 의 SchoolYardTree 와 최소 5.0m 이격.

local Util = require(script.Parent.Parent.Build.Streetscape.Util)
local DistrictBounds = require(script.Parent.Parent.Data.DistrictBounds)
local SeasonSpec = require(script.Parent.SeasonSpec)
local TreeBuilder = require(script.Parent.TreeBuilder)

local SchoolLandscaping = {}

-- school-main 로컬 좌표계(Data/Blocks.luau 정확 일치)
local SCHOOL_CF = CFrame.Angles(0, math.rad(6.5), 0)
local WEST_U = -4.05 -- 50.2 - 108.5/2
local EAST_U = 104.45 -- 50.2 + 108.5/2
local NORTH_V = -52.05 -- 1.2 - 106.5/2
local SOUTH_V = 54.45 -- 1.2 + 106.5/2

local HC = SeasonSpec.HEDGE_COLORS

local function schoolToWorld(u: number, v: number, y: number): Vector3
	return SCHOOL_CF * Vector3.new(u, y, v)
end

-- 기존 학교 수목 위치 수집(중복 식재 방지)
local function existingTreePoints(district: Instance?): { Vector2 }
	local out: { Vector2 } = {}
	if not district then
		return out
	end
	local spm = Util.SPM
	for _, d in district:GetDescendants() do
		if d:IsA("BasePart") then
			local nm = d.Name
			if
				nm == "SchoolYardTree"
				or nm == "TreeTrunk"
				or nm == "Trunk"
				or nm == "TrunkCollider"
				or nm == "body_geom"
			then
				table.insert(out, Vector2.new(d.Position.X / spm, d.Position.Z / spm))
			end
		end
	end
	return out
end

local function isClearOfTrees(pts: { Vector2 }, x: number, z: number, minDist: number): boolean
	for _, p in pts do
		if (p.X - x) ^ 2 + (p.Y - z) ^ 2 < minDist * minDist then
			return false
		end
	end
	return true
end

-- 화강석 화단 경계석 + 흙 화단 + 상록 생울타리 구간(로컬 u,v → 월드 +6.5° 회전)
local function buildPlanterHedgeRun(
	ctx: Util.Ctx,
	parent: Instance,
	ua: number,
	va: number,
	ub: number,
	vb: number,
	widthM: number,
	heightM: number,
	rng: Random
)
	local a = schoolToWorld(ua, va, 0)
	local b = schoolToWorld(ub, vb, 0)
	local delta = b - a
	local totalLen = delta.Magnitude
	if totalLen < 1.5 then
		return
	end
	local dir = delta / totalLen
	local mid = (a + b) * 0.5

	local curbH = 0.34
	local soilH = 0.30
	local curbThick = 0.14
	local outerW = widthM + curbThick * 2
	local outerL = totalLen + curbThick * 2

	-- 1) 화강석 화단 외곽 테두리(0.34m 높이로 지면/보도와 확실히 구분되는 진짜 화단)
	Util.part(ctx, parent, "HedgePlanterCurb", {
		size = Vector3.new(outerW, curbH, outerL),
		cf = Util.frame(Vector3.new(mid.X, curbH * 0.5, mid.Z), dir),
		color = HC.curb,
		material = Enum.Material.Granite,
		collide = true,
		shadow = true,
	})

	-- 2) 화단 내부 어두운 조경 토양(경계석 상단보다 0.02m 위로 살짝 볼록한 흙판, 콘크리트와 완전 분리)
	Util.part(ctx, parent, "HedgeSoilBed", {
		size = Vector3.new(widthM + 0.04, 0.06, totalLen + 0.04),
		cf = Util.frame(Vector3.new(mid.X, soilH + 0.03, mid.Z), dir),
		color = HC.soil,
		material = Enum.Material.Ground,
		collide = false,
		shadow = false,
	})

	-- 3) 흙 화단 위 회양목/사철나무 실사 PBR 소형 식생 생울타리 열(3.4m 세그먼트당 1파트, 구형 관목 0건, BACKLOG F3)
	local segLen = 3.4
	local n = math.max(1, math.floor(totalLen / segLen + 0.5))
	local step = totalLen / n
	local baseY = soilH + 0.03
	local hedgeYaw = math.atan2(dir.X, dir.Z)

	for i = 1, n do
		local c = a + dir * ((i - 0.5) * step)
		local hVar = heightM * (0.92 + rng:NextNumber() * 0.14)
		TreeBuilder.placeShrub(
			ctx,
			parent,
			Vector3.new(c.X, baseY, c.Z),
			Vector3.new(widthM * 1.06, hVar, step * 1.04),
			{
				kind = "hedge",
				yawRad = hedgeYaw + (rng:NextNumber() - 0.5) * 0.06,
				color = Util.lerpColor(if i % 2 == 0 then HC.sun else HC.mid, 0.07, rng),
				role = "SchoolHedgeFoliage",
				name = "SchoolHedgeFoliage",
				collide = true,
				shadow = true,
				wind = (i % 2 == 1),
				sinkM = 0.04,
			}
		)
	end
end

function SchoolLandscaping.build(ctx: Util.Ctx): number
	local before = ctx.total
	local district = ctx.root.Parent
	local existing = existingTreePoints(district)
	local model = Util.model("SchoolLandscaping", ctx.root)
	model:SetAttribute("LOD", "near")
	model:SetAttribute("season", SeasonSpec.SEASON)
	model:SetAttribute("verified", true)
	model:SetAttribute(
		"source",
		"Data/Blocks.luau school-main (+6.5deg) + Kakao Road View 01,14,17,18,19,21"
	)

	local rng = Util.rng(ctx, "school_landscaping", 202605)

	-- 1) 흰색 학교 담장 안쪽 화강석 화단 + 회양목/사철나무 생울타리
	--    (school-main 로컬 좌표 u,v 기준, 담장에서 안쪽으로 1.05m 이격, 건물/정문 완전 회피)
	local hedgeRuns = {
		-- 동측 담장 안쪽(u = EAST_U - 1.05 = 103.4):
		--   본관 남측(v = -26.6) ~ 정문 북측(v = 10.3)
		{ ua = EAST_U - 1.05, va = -24.5, ub = EAST_U - 1.05, vb = 8.5, w = 0.85, h = 0.92 },
		--   정문 남측(v = 22.7) ~ 동측 파란지붕 부속동(v = 30.4)
		{ ua = EAST_U - 1.05, va = 24.0, ub = EAST_U - 1.05, vb = 29.0, w = 0.85, h = 0.92 },
		-- 남측 담장 안쪽(v = SOUTH_V - 1.05 = 53.4): 운동장 남측 화단(별관·지킴이실 회피)
		{ ua = 2.0, va = SOUTH_V - 1.05, ub = 94.5, vb = SOUTH_V - 1.05, w = 0.90, h = 0.95 },
		-- 북측 담장 안쪽(v = NORTH_V + 1.05 = -51.0): 강남5길 면 교정 북측 화단
		{ ua = 4.0, va = NORTH_V + 1.05, ub = 98.0, vb = NORTH_V + 1.05, w = 0.85, h = 0.90 },
		-- 서측 담장 안쪽(u = WEST_U + 1.05 = -3.0): 서측 지킴이실(v=-4.35..4.55)·별관(v=19.15..48.65) 회피
		{ ua = WEST_U + 1.05, va = -46.0, ub = WEST_U + 1.05, vb = -6.5, w = 0.80, h = 0.88 },
		{ ua = WEST_U + 1.05, va = 6.5, ub = WEST_U + 1.05, vb = 17.0, w = 0.80, h = 0.88 },
	}
	for _, hr in hedgeRuns do
		buildPlanterHedgeRun(ctx, model, hr.ua, hr.va, hr.ub, hr.vb, hr.w, hr.h, rng)
	end

	-- 2) 학교 교정 소나무·활엽수 보강 (로컬 u,v → +6.5° 월드 변환, 건물·트랙·기존 수목 회피)
	--    TreeBuilder 가 공유 MeshPart(Tree_Pine/Tree_Deciduous/Tree_Ginkgo 또는 v2)로 1파트 배치
	local yardTrees: { { u: number, v: number, species: string, age: SeasonSpec.Age } } = {
		-- 동측 담장 안쪽 정문 북측 소나무열(강남1길에서 바로 보이는 적송)
		{ u = 100.8, v = -21.0, species = "pine", age = "mature" },
		{ u = 100.8, v = -11.0, species = "pine", age = "mature" },
		{ u = 100.8, v = -1.0, species = "pine", age = "mid" },
		{ u = 100.8, v = 6.5, species = "zelkova", age = "mid" },
		{ u = 100.8, v = 25.5, species = "pine", age = "mature" },
		-- 북측 담장 안쪽(본관 북측 v = -47.5, 북측 창고/부속동 사이 빈 구간)
		{ u = 6.0, v = -47.5, species = "pine", age = "mature" },
		{ u = 15.0, v = -47.5, species = "zelkova", age = "mid" },
		{ u = 34.0, v = -47.5, species = "pine", age = "mature" },
		{ u = 47.0, v = -47.5, species = "cherry", age = "mid" },
		{ u = 60.0, v = -47.5, species = "pine", age = "mature" },
		{ u = 94.0, v = -47.5, species = "pine", age = "young" },
		-- 서측 담장 안쪽(서관 서편 빈 화단)
		{ u = -1.5, v = -38.0, species = "pine", age = "mature" },
		{ u = -1.5, v = -24.0, species = "cherry", age = "mid" },
		{ u = -1.5, v = -11.0, species = "pine", age = "mid" },
		{ u = -1.5, v = 12.0, species = "zelkova", age = "young" },
		-- 남서 모서리 강조 적송(별관 남측)
		{ u = 4.0, v = 51.0, species = "pine", age = "mature" },
	}

	for _, t in yardTrees do
		local wp = schoolToWorld(t.u, t.v, 0)
		if DistrictBounds.contains(wp.X, wp.Z, 3) and isClearOfTrees(existing, wp.X, wp.Z, 5.0) then
			TreeBuilder.build(ctx, model, t.species, wp, rng, {
				age = t.age,
				detail = 3,
				stakes = t.age == "young",
			})
			table.insert(existing, Vector2.new(wp.X, wp.Z))
			ctx.stats.schoolTrees = (ctx.stats.schoolTrees or 0) + 1
		end
	end

	return ctx.total - before
end

return SchoolLandscaping
