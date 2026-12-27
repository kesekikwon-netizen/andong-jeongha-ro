--!strict
--!native
-- 노면 표시(도로교통법 시행규칙 별표6 기준):
--   횡단보도(줄무늬 50cm, 간격 60cm, 폭 4m, 차량 진행방향과 나란한 줄무늬), 정지선(45cm, 횡단보도 2m 앞,
--   진입 차로 쪽 절반), 차로 경계 백색 점선(대로, 3m 도색/5m 간격), 골목 황색 실선(주정차금지)·백색 길가장자리선,
--   거주자 우선주차 구획(평행 2.0×6.0m), 어린이보호구역 적색 미끄럼방지 포장 + 노면 문구.
-- 중앙선·길가장자리선(폭 7.5m 이상)은 RoadNet 키트가 이미 긋는다 → 여기서는 긋지 않는다.
--
-- plan() 은 파트를 만들지 않고 횡단보도 위치만 정해 ctx.shared.crossings 에 둔다(보도 경사로가 먼저 필요).

local Util = require(script.Parent.Util)
local Classes = require(script.Parent.Classes)
local RoadIndex = require(script.Parent.RoadIndex)
local Street = require(script.Parent.Parent.Kits.Street)

local C = Classes.COLORS
local M = Classes.MARK
local Markings = {}

local PAINT_WHITE = Color3.fromRGB(224, 222, 214)
local PAINT_YELLOW = Color3.fromRGB(218, 176, 58)
local SCHOOL_RED = Color3.fromRGB(122, 54, 48)

local function stylePaint(p: Part?, wear: number)
	if not p then
		return
	end
	p.Material = Enum.Material.Concrete
	p.MaterialVariant = Street.MATS.paint
	p.Transparency = math.clamp(0.08 + wear * 0.30, 0.08, 0.38)
end

local MIN_ROAD = 14 -- 이보다 짧은 연결 토막은 표시하지 않는다

export type Crossing = {
	roadId: number,
	s: number,
	depth: number,
	ramps: boolean,
	stopS: number?, -- 정지선 위치
	inbound: number, -- 진입 차로 측(+1 = 도로 진행방향 오른쪽)
	school: boolean,
	endIndex: number,
}

export type StopOnly = {
	roadId: number,
	s: number,
	inbound: number,
	endIndex: number,
	school: boolean,
}

-- 끝 e 에서 d 만큼 안쪽의 s
local function sFromEnd(r: RoadIndex.Road, e: number, d: number): number
	return if e == 1 then d else r.length - d
end

function Markings.plan(ctx: Util.Ctx)
	local crossings: { Crossing } = {}
	local stops: { StopOnly } = {}
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate and r.length >= MIN_ROAD then
			-- 어린이보호구역 적색 포장은 도로당 한 번, 학교에서 먼 쪽 끝(구역 진입부)에만
			local schoolEnd = 0
			if RoadIndex.inSchoolZone(r, 150) and r.length >= 30 then
				local gate = Vector3.new(104.8, 0, 4.7)
				schoolEnd = if (r.pts[1] - gate).Magnitude > (r.pts[#r.pts] - gate).Magnitude
					then 1
					else 2
			end
			for e = 1, 2 do
				local E = r.ends[e]
				local inbound = if e == 2 then 1 else -1
				if E.junction then
					if r.class.crosswalk then
						local dc = E.otherHalf + 0.6 + M.crosswalkDepth / 2
						local dStop = dc + M.crosswalkDepth / 2 + M.stopGap + M.stopLine / 2
						if dStop + 2 < r.length / 2 + 2 then
							table.insert(crossings, {
								roadId = r.id,
								s = sFromEnd(r, e, dc),
								depth = M.crosswalkDepth,
								ramps = r.class.sidewalk > 0,
								stopS = sFromEnd(r, e, dStop),
								inbound = inbound,
								school = e == schoolEnd,
								endIndex = e,
							})
						end
					elseif r.class.stopLine and E.otherRank > r.class.rank then
						-- 골목이 큰길에 닿는 입구: 큰길 보도 연장선 위 횡단보도(절반 확률) + 정지선
						local mouthCross = E.otherRank >= 3
							and Util.chance(ctx, "mouth", r.id, e) < 0.5
						local d = E.otherHalf + 0.4
						if mouthCross then
							local dc = d + M.crosswalkDepth / 2
							table.insert(crossings, {
								roadId = r.id,
								s = sFromEnd(r, e, dc),
								depth = M.crosswalkDepth,
								ramps = false,
								stopS = sFromEnd(r, e, dc + M.crosswalkDepth / 2 + M.stopGap),
								inbound = inbound,
								school = e == schoolEnd,
								endIndex = e,
							})
						else
							table.insert(stops, {
								roadId = r.id,
								s = sFromEnd(r, e, d + 1.0),
								inbound = inbound,
								endIndex = e,
								school = e == schoolEnd,
							})
						end
					end
				end
			end
			-- 2차로 이상 도로 중간에 2차로 이상이 T자로 붙는 곳: 접속부 한쪽에 횡단보도
			if r.class.crosswalk then
				for _, t in r.tees do
					if t.otherRank >= 3 then
						local sgn = if Util.chance(ctx, "tee", r.id, t.other) < 0.5 then -1 else 1
						local s = t.s + sgn * (t.otherHalf + 1.0 + M.crosswalkDepth / 2)
						local okSpot = s > 8 and s < r.length - 8
						for _, x in crossings do
							if x.roadId == r.id and math.abs(x.s - s) < 12 then
								okSpot = false
							end
						end
						if okSpot then
							table.insert(crossings, {
								roadId = r.id,
								s = s,
								depth = M.crosswalkDepth,
								ramps = r.class.sidewalk > 0,
								stopS = nil,
								inbound = 1,
								school = false,
								endIndex = 0,
							})
						end
					end
				end
			end
		end
	end
	ctx.shared.crossings = crossings
	ctx.shared.stops = stops
end

local function wearOf(ctx: Util.Ctx, rank: number, ...: any): number
	if rank <= 1 then
		return 0
	end
	return Util.chance(ctx, "wear", ...) * (if rank >= 3 then 0.9 else 0.5)
end

local function stopLine(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	s: number,
	inbound: number,
	parent: Instance
)
	local p, dir = RoadIndex.sample(r, s)
	local rv = Util.right(dir) * inbound
	local w = r.half - 0.3
	local wear = wearOf(ctx, Util.LOD[r.lod].rank, "stop", r.id, s)
	local sp = Util.paint(
		ctx,
		parent,
		"StopLine",
		p + rv * (0.15 + w / 2),
		dir,
		w,
		M.stopLine,
		PAINT_WHITE,
		wear
	)
	stylePaint(sp, wear)
end

local function schoolZone(ctx: Util.Ctx, r: RoadIndex.Road, s: number, e: number, parent: Instance)
	-- 적색 미끄럼방지 포장 8m(전폭) + "어린이보호구역" 문구
	local inward = if e == 1 then 1 else -1
	local sMid = s + inward * 5
	if sMid < 4 or sMid > r.length - 4 then
		return
	end
	local p, dir = RoadIndex.sample(r, sMid)
	local sz = Util.flatStrip(
		ctx,
		parent,
		"SchoolZonePaving",
		p,
		dir,
		r.width - 0.3,
		8,
		Util.ROAD_TOP + 0.009,
		0.008,
		SCHOOL_RED,
		Enum.Material.Asphalt
	)
	if sz then
		sz:SetAttribute("Role", "StreetSchoolZone")
		sz.MaterialVariant = Street.MATS.schoolRed
	end
	if Util.LOD[r.lod].rank >= 2 then
		-- 진입 차량(끝을 향해 달리는 차량)이 읽도록 글자 위쪽을 진행방향으로
		local travel = dir * -inward
		local rv = Util.right(travel)
		local tp = p + rv * (r.half / 2)
		local txt = Util.part(ctx, parent, "RoadText", {
			size = Vector3.new(r.half - 0.6, 0.01, 3.2),
			cf = Util.frame(Vector3.new(tp.X, Util.ROAD_TOP + 0.016, tp.Z), -travel),
			color = C.schoolRed,
			material = Enum.Material.SmoothPlastic,
			transparency = 1,
		})
		if txt then
			Util.label(
				txt,
				"어린이\n보호구역",
				C.white,
				Enum.NormalId.Top,
				Vector2.new(200, 260)
			)
		end
	end
end

local function crossing(ctx: Util.Ctx, x: Crossing, parent: Instance)
	local r: RoadIndex.Road = ctx.index.roads[x.roadId]
	local p, dir = RoadIndex.sample(r, x.s)
	local rv = Util.right(dir)
	local usable = r.width - 0.5
	local pitch = M.crosswalkBar + M.crosswalkGap
	local n = math.max(2, math.floor((usable + M.crosswalkGap) / pitch))
	local span = n * pitch - M.crosswalkGap
	local rank = Util.LOD[r.lod].rank
	for k = 1, n do
		local off = -span / 2 + M.crosswalkBar / 2 + (k - 1) * pitch
		local wear = wearOf(ctx, rank, "cw", x.roadId, x.s, k)
		local cw = Util.paint(
			ctx,
			parent,
			"Crosswalk",
			p + rv * off,
			dir,
			M.crosswalkBar,
			x.depth,
			if x.school then PAINT_YELLOW else PAINT_WHITE,
			wear
		)
		stylePaint(cw, wear)
	end
	if x.stopS then
		stopLine(ctx, r, x.stopS, x.inbound, parent)
	end
	if x.school and x.endIndex > 0 and x.stopS then
		schoolZone(ctx, r, x.stopS, x.endIndex, parent)
	end
end

-- 대로 차로 경계 점선
local function laneDashes(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local lanesPerDir = math.max(1, math.floor(r.half / 3.0))
	if lanesPerDir < 2 then
		return
	end
	local clearA = if r.ends[1].junction then r.ends[1].otherHalf + 11 else 2
	local clearB = if r.ends[2].junction then r.ends[2].otherHalf + 11 else 2
	local laneW = (r.half - 0.35) / lanesPerDir
	local s = clearA
	local rank = Util.LOD[r.lod].rank
	while s + M.dash <= r.length - clearB do
		local p, dir = RoadIndex.sample(r, s + M.dash / 2)
		local rv = Util.right(dir)
		for side = -1, 1, 2 do
			for k = 1, lanesPerDir - 1 do
				local wear = wearOf(ctx, rank, "dash", r.id, s, side, k)
				local dp = Util.paint(
					ctx,
					parent,
					"LaneDash",
					p + rv * (side * laneW * k),
					dir,
					M.line,
					M.dash,
					PAINT_WHITE,
					wear
				)
				stylePaint(dp, wear)
			end
		end
		s += M.dash + M.dashGap
	end
end

-- 골목 가장자리선 + 거주자 우선주차
local function alleyLines(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	if r.length < 20 then
		return
	end
	local roll = Util.chance(ctx, "alleyline", r.id)
	local lineSide = if Util.chance(ctx, "alleyside", r.id) < 0.5 then -1 else 1
	local parkSide = -lineSide
	-- 폭 7m 미만은 길가에 세우면 마주 오는 차가 못 지나간다
	local parking = r.class.parking and r.half >= 3.45 and Util.chance(ctx, "park", r.id) < 0.45
	local rank = Util.LOD[r.lod].rank
	local clearA = if r.ends[1].junction then r.ends[1].otherHalf + 3 else 1
	local clearB = if r.ends[2].junction then r.ends[2].otherHalf + 3 else 1
	for i = 1, #r.pts - 1 do
		local a, b = r.pts[i], r.pts[i + 1]
		local segLen = (b - a).Magnitude
		local dir = (b - a) / segLen
		local rv = Util.right(dir)
		local s0 = math.max(0, clearA - r.cum[i])
		local s1 = math.min(segLen, r.length - clearB - r.cum[i])
		if s1 - s0 > 3 then
			local mid = a + dir * ((s0 + s1) / 2)
			local len = s1 - s0
			local wear = wearOf(ctx, rank, "aline", r.id, i)
			if
				string.find(r.name, "강남1길", 1, true)
				or string.find(r.name, "강남5길", 1, true)
			then
				-- 두 큰길은 양쪽 가장자리가 모두 황색이다(로드뷰)
				for _, sd in { -1, 1 } do
					local lp = Util.paint(
						ctx,
						parent,
						"EdgeLineYellow",
						mid + rv * (sd * (r.half - 0.35)),
						dir,
						M.line,
						len,
						PAINT_YELLOW,
						wear
					)
					stylePaint(lp, wear)
				end
			elseif roll < 0.35 then
				local lp = Util.paint(
					ctx,
					parent,
					"EdgeLineYellow",
					mid + rv * (lineSide * (r.half - 0.25)),
					dir,
					M.line,
					len,
					PAINT_YELLOW,
					wear
				)
				stylePaint(lp, wear)
			elseif roll < 0.55 then
				for _, sd in { -1, 1 } do
					local lp = Util.paint(
						ctx,
						parent,
						"EdgeLineWhite",
						mid + rv * (sd * (r.half - 0.6)),
						dir,
						M.line,
						len,
						PAINT_WHITE,
						wear
					)
					stylePaint(lp, wear)
				end
			end
			if parking and len >= M.bayL + 2 then
				local bays = math.floor((len - 2) / M.bayL)
				local start = s0 + (len - bays * M.bayL) / 2
				local inner = parkSide * (r.half - M.bayW)
				local runMid = a + dir * (start + bays * M.bayL / 2)
				local prec = ctx.shared.parking[r.id] or { side = parkSide, bays = {} }
				ctx.shared.parking[r.id] = prec
				for k = 0, bays - 1 do
					table.insert(prec.bays, {
						p = a
							+ dir * (start + (k + 0.5) * M.bayL)
							+ rv * (parkSide * (r.half - M.bayW / 2)),
						dir = dir,
					})
				end
				Util.paint(
					ctx,
					parent,
					"ParkingLine",
					runMid + rv * inner,
					dir,
					0.1,
					bays * M.bayL,
					C.white,
					wear
				)
				for k = 0, bays do
					local bp = a
						+ dir * (start + k * M.bayL)
						+ rv * (parkSide * (r.half - M.bayW / 2))
					Util.paint(ctx, parent, "ParkingLine", bp, dir, M.bayW, 0.1, C.white, wear)
					-- 근거리: 주차면 기름 얼룩
					if k < bays and rank >= 3 and Util.chance(ctx, "oil", r.id, i, k) < 0.5 then
						local op = bp + dir * (M.bayL * 0.55)
						Util.part(ctx, parent, "OilStain", {
							size = Vector3.new(0.004, 0.9, 0.9),
							cf = Util.upright(Vector3.new(op.X, Util.Y_WEAR + 0.002, op.Z)),
							color = Color3.fromRGB(38, 38, 40),
							material = Enum.Material.SmoothPlastic,
							shape = Enum.PartType.Cylinder,
							transparency = 0.35,
							tag = Util.TAG_NEAR,
						})
					end
				end
			end
		end
	end
end

function Markings.build(ctx: Util.Ctx): number
	local before = ctx.total
	ctx.shared.parking = ctx.shared.parking or {}
	for _, x in ctx.shared.crossings :: { Crossing } do
		local r = ctx.index.roads[x.roadId]
		crossing(ctx, x, ctx.shared.roadModel(r))
	end
	for _, st in ctx.shared.stops :: { StopOnly } do
		local r = ctx.index.roads[st.roadId]
		stopLine(ctx, r, st.s, st.inbound, ctx.shared.roadModel(r))
		if st.school and r.class.rank >= 2 then
			schoolZone(ctx, r, st.s, st.endIndex, ctx.shared.roadModel(r))
		end
	end
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate and r.length >= MIN_ROAD then
			local parent = ctx.shared.roadModel(r)
			if r.class.laneDash then
				laneDashes(ctx, r, parent)
			end
			if r.class.sidewalk == 0 and r.width >= 5.5 then
				alleyLines(ctx, r, parent)
			end
		end
	end
	return ctx.total - before
end

return Markings
