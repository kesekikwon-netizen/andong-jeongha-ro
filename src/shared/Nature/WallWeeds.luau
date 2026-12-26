--!strict
-- 담장 밑·수목 보호틀·방벽 기단 잡초 및 5월 초록 풀포기(SeasonSpec.SEASON).
-- 엄격 배치 원칙(urgent_nature_weeds & critic_review.md):
--   * 차도(RoadIndex.inCarriageway + 0.90m 여유) 및 모든 횡단보도(ctx.shared.crossings / road.crossS)
--     위에는 단 하나의 풀포기도 배치하지 않는다.
--   * 보도 한가운데나 골목 교차부에는 블라인드 직선 배치를 금지하고, 실제 건물 외벽(Clearance.cast)
--     또는 회전 보정된 학교 담장 발치(<= 0.15m) 및 수목 보호틀 내부 흙판(±0.38m)에만 붙인다.
--   * 모든 파트는 비충돌·무그림자·CanQuery=false·StreetscapeNear 태그로 성능 영향을 최소화한다.

local CollectionService = game:GetService("CollectionService")

local Util = require(script.Parent.Parent.Build.Streetscape.Util)
local RoadIndex = require(script.Parent.Parent.Build.Streetscape.RoadIndex)
local Clearance = require(script.Parent.Parent.Build.Streetscape.Clearance)
local DistrictBounds = require(script.Parent.Parent.Data.DistrictBounds)
local SeasonSpec = require(script.Parent.SeasonSpec)

local WallWeeds = {}

WallWeeds.TAG_WIND_GRASS = "WindGrass"

-- school-main (Data/Blocks.luau): rotationY = +6.5° around (0, 0)
local SCHOOL_CF = CFrame.Angles(0, math.rad(6.5), 0)
local SCHOOL_WEST_U = -4.05
local SCHOOL_EAST_U = 104.45
local SCHOOL_NORTH_V = -52.05
local SCHOOL_SOUTH_V = 54.45
local SCHOOL_GATE_MIN_V = 9.0
local SCHOOL_GATE_MAX_V = 24.0

local WC = SeasonSpec.WEED_COLORS
local PALETTE = { WC.freshA, WC.freshB, WC.dryA, WC.dryB }

local function schoolToWorld(u: number, v: number, y: number): Vector3
	return SCHOOL_CF * Vector3.new(u, y, v)
end

-- 차도·연석 가장자리·횡단보도 영역과 겹치는지 검사(겹치면 true)
local function inRoadOrCrossing(ctx: Util.Ctx, pos: Vector3, extraRoadMargin: number?): boolean
	local margin = extraRoadMargin or 0.90
	local flat = Vector3.new(pos.X, 0, pos.Z)
	if RoadIndex.inCarriageway(ctx.index, flat, margin) then
		return true
	end
	-- Streetscape Crossings 목록 검사(횡단보도 + 앞뒤 2.5m)
	local crossings = ctx.shared.crossings
	if crossings then
		for _, cx in crossings do
			local r = ctx.index.roads[cx.roadId]
			if r then
				local d, s = RoadIndex.project(r, flat)
				if d <= r.half + r.walk + 1.5 and math.abs(s - cx.s) <= cx.depth * 0.5 + 2.5 then
					return true
				end
			end
		end
	end
	-- 학교 둘레 도로 데이터에 정의된 횡단보도(road.crossS) 검사
	for _, r in ctx.index.roads do
		if r.crossS then
			local d, s = RoadIndex.project(r, flat)
			if d <= r.half + r.walk + 1.5 then
				for _, cs in r.crossS do
					if math.abs(s - cs) <= 5.0 then
						return true
					end
				end
			end
		end
	end
	return false
end

function WallWeeds.isSafeSpot(ctx: Util.Ctx, pos: Vector3, extraRoadMargin: number?): boolean
	if not DistrictBounds.contains(pos.X, pos.Z, 0.25) then
		return false
	end
	if inRoadOrCrossing(ctx, pos, extraRoadMargin) then
		return false
	end
	return true
end

-- 풀포기 1군(자연스러운 V자 교차 2~3잎날, 5월 초록 톤)
function WallWeeds.tuft(
	ctx: Util.Ctx,
	parent: Instance,
	pos: Vector3,
	scale: number,
	rng: Random,
	blades: number?
)
	local n = blades or 2
	local baseYaw = rng:NextNumber() * math.pi * 2
	for k = 1, n do
		local a = baseYaw + (k - 1) * (math.pi * 2 / n) + (rng:NextNumber() - 0.5) * 0.45
		local h = (0.12 + rng:NextNumber() * 0.13) * scale
		local w = (0.042 + rng:NextNumber() * 0.030) * scale
		local lean = 0.20 + rng:NextNumber() * 0.30
		local offR = (0.02 + rng:NextNumber() * 0.04) * scale
		local bx = pos.X + math.cos(a) * offR
		local bz = pos.Z + math.sin(a) * offR
		local col =
			Util.lerpColor(PALETTE[((k + math.floor(pos.X + pos.Z)) % #PALETTE) + 1], 0.08, rng)
		local p = Util.part(ctx, parent, "WallWeedBlade", {
			size = Vector3.new(w, h, 0.016),
			cf = CFrame.new(bx, pos.Y + h * 0.42, bz)
				* CFrame.Angles(0, a, 0)
				* CFrame.Angles(lean, 0, 0),
			color = col,
			material = Enum.Material.Grass,
			collide = false,
			shadow = false,
			tag = Util.TAG_NEAR,
		})
		if p then
			p.CanQuery = false
			p.CanTouch = false
			if k == 1 then
				CollectionService:AddTag(p, WallWeeds.TAG_WIND_GRASS)
			end
		end
	end
end

-- 수목 보호틀 내부 흙판 모서리 잡초 1~2포기(보호판 안쪽 ±0.38m, 차도/횡단보도 검사 통과 시에만)
function WallWeeds.atTreePit(
	ctx: Util.Ctx,
	parent: Instance,
	center: Vector3,
	topY: number,
	rng: Random
)
	if inRoadOrCrossing(ctx, center, 0.55) then
		return
	end
	local count = if rng:NextNumber() < 0.55 then 2 else 1
	for _ = 1, count do
		local sx = if rng:NextNumber() < 0.5 then -1 else 1
		local sz = if rng:NextNumber() < 0.5 then -1 else 1
		local px = center.X + sx * (0.34 + rng:NextNumber() * 0.08)
		local pz = center.Z + sz * (0.34 + rng:NextNumber() * 0.08)
		local p = Vector3.new(px, topY, pz)
		if not inRoadOrCrossing(ctx, p, 0.45) then
			WallWeeds.tuft(ctx, parent, p, 0.68 + rng:NextNumber() * 0.30, rng, 2)
		end
	end
end

-- 선분(a → b) 발치에 불규칙한 자연 간격으로 잡초 포기 배치(매 점마다 도로·횡단보도 검사)
local function scatterAlongWallLine(
	ctx: Util.Ctx,
	parent: Instance,
	a: Vector3,
	b: Vector3,
	y: number,
	spacingM: number,
	density: number,
	rng: Random,
	roadMargin: number?
)
	local delta = b - a
	local len = delta.Magnitude
	if len < 1 then
		return
	end
	local dir = delta / len
	local rv = Util.right(dir)
	local s = rng:NextNumber() * spacingM
	while s < len - 0.6 do
		if rng:NextNumber() < density then
			local p = a + dir * s + rv * ((rng:NextNumber() - 0.5) * 0.08)
			local spot = Vector3.new(p.X, y, p.Z)
			if WallWeeds.isSafeSpot(ctx, spot, roadMargin) then
				WallWeeds.tuft(ctx, parent, spot, 0.78 + rng:NextNumber() * 0.45, rng, 2)
			end
		end
		s += spacingM * (0.60 + rng:NextNumber() * 0.90)
	end
end

-- 실제 건물 외벽(Clearance.cast 히트 지점 <= 0.14m)에만 상가 발치 잡초 배치
local function scatterAtRealBuildingFeet(ctx: Util.Ctx, parent: Instance, rng: Random)
	if not ctx.clear.world then
		return
	end
	for _, r in ctx.index.roads do
		if r.lod ~= "near" then
			continue
		end
		local walks = ctx.shared.walks[r.id]
		if not walks then
			continue
		end
		for _, side in { -1, 1 } do
			for _, run in walks[side] do
				if run.width < 1.2 or run.s1 - run.s0 < 4 then
					continue
				end
				local s = run.s0 + 1.5 + rng:NextNumber() * 3.0
				while s < run.s1 - 1.5 do
					if rng:NextNumber() < 0.42 then
						local pt, dir = RoadIndex.sample(r, s)
						local outDir = Util.right(dir) * side
						-- 보도 중앙에서 건물 벽 방향으로 레이캐스트(높이 0.8m)
						local rayOrigin = Vector3.new(
							pt.X + outDir.X * (r.half + 0.5),
							0.8,
							pt.Z + outDir.Z * (r.half + 0.5)
						)
						local hitDist, hitPos =
							Clearance.cast(ctx.clear, rayOrigin, outDir, run.width + 1.4)
						if hitDist and hitPos and hitDist >= 0.7 then
							local foot = Vector3.new(
								hitPos.X - outDir.X * 0.10,
								r.walkTop,
								hitPos.Z - outDir.Z * 0.10
							)
							if WallWeeds.isSafeSpot(ctx, foot, 1.05) then
								WallWeeds.tuft(
									ctx,
									parent,
									foot,
									0.75 + rng:NextNumber() * 0.40,
									rng,
									2
								)
							end
						end
					end
					s += 7.0 + rng:NextNumber() * 5.0
				end
			end
		end
	end
end

function WallWeeds.build(ctx: Util.Ctx): number
	local before = ctx.total
	local model = Util.model("WallWeeds", ctx.root)
	model:SetAttribute("LOD", "near")
	model:SetAttribute("season", SeasonSpec.SEASON)

	local rng = Util.rng(ctx, "wall_weeds", 202605)

	-- 1) 학교 담장 발치(school-main +6.5° 회전 프레임 정확 정렬, 벽면 외측 0.14m 이내)
	--    동측 정문 개구부(v = 9.0..24.0) 제외, 매 점 도로·횡단보도 검사 통과 시에만 배치.
	local fenceWallLines = {
		-- 동측 담장 바깥 발치(강남1길 보도 접합부)
		{
			a = schoolToWorld(SCHOOL_EAST_U + 0.16, SCHOOL_NORTH_V + 2.0, 0),
			b = schoolToWorld(SCHOOL_EAST_U + 0.16, SCHOOL_GATE_MIN_V, 0),
			y = 0.33,
		},
		{
			a = schoolToWorld(SCHOOL_EAST_U + 0.16, SCHOOL_GATE_MAX_V, 0),
			b = schoolToWorld(SCHOOL_EAST_U + 0.16, SCHOOL_SOUTH_V - 2.0, 0),
			y = 0.33,
		},
		-- 남측 담장 바깥 발치
		{
			a = schoolToWorld(SCHOOL_WEST_U + 2.5, SCHOOL_SOUTH_V + 0.16, 0),
			b = schoolToWorld(SCHOOL_EAST_U - 2.5, SCHOOL_SOUTH_V + 0.16, 0),
			y = 0.33,
		},
		-- 북측 담장 바깥 발치
		{
			a = schoolToWorld(SCHOOL_WEST_U + 2.5, SCHOOL_NORTH_V - 0.16, 0),
			b = schoolToWorld(SCHOOL_EAST_U - 2.5, SCHOOL_NORTH_V - 0.16, 0),
			y = 0.33,
		},
		-- 서측 담장 바깥 발치
		{
			a = schoolToWorld(SCHOOL_WEST_U - 0.16, SCHOOL_NORTH_V + 2.5, 0),
			b = schoolToWorld(SCHOOL_WEST_U - 0.16, SCHOOL_SOUTH_V - 2.5, 0),
			y = 0.33,
		},
	}
	for _, line in fenceWallLines do
		scatterAlongWallLine(ctx, model, line.a, line.b, line.y, 4.8, 0.60, rng, 1.05)
	end

	-- 2) 근거리 실제 건물 외벽 발치(Clearance.cast 실벽 부착, 교차로·횡단보도·골목 침범 0)
	scatterAtRealBuildingFeet(ctx, model, rng)

	-- 3) 외곽 방벽 기단 발치(6개 변 안쪽 0.38m, 도로 접속부 2.5m 이격)
	for _, edge in DistrictBounds.EDGES do
		local a = Vector3.new(edge.ax, 0, edge.az)
		local b = Vector3.new(edge.bx, 0, edge.bz)
		local inward = Vector3.new(edge.inwardX, 0, edge.inwardZ)
		local off = inward * 0.38
		local delta = b - a
		local len = delta.Magnitude
		if len >= 2 then
			local dir = delta / len
			local s = rng:NextNumber() * 14.0
			while s < len - 1.5 do
				if rng:NextNumber() < 0.50 then
					local p = a + off + dir * s
					local spot = Vector3.new(p.X, 0.0, p.Z)
					if
						WallWeeds.isSafeSpot(ctx, spot, 2.5)
						and not RoadIndex.onOtherRoad(ctx.index, nil, spot, 2.0, true)
					then
						WallWeeds.tuft(ctx, model, spot, 0.85 + rng:NextNumber() * 0.45, rng, 2)
					end
				end
				s += 15.0 * (0.65 + rng:NextNumber() * 0.85)
			end
		end
	end

	return ctx.total - before
end

return WallWeeds
