--!strict
--!native
-- 보도(인터로킹 포장) + 화강석 경계석(연석) + 연석 경사로(횡단보도 끝, 점자블록) + 골목 측구(L형 측구).
--
-- - 보도 있는 등급(대로 3m, 2차로 2m)만 보도를 깐다. 골목은 국내 이면도로처럼 보도 대신 측구.
-- - 다른 도로의 점유 폭, 교차로, 건물(월드 질의)과 겹치는 조각은 좁히거나 건너뛴다.
-- - 결과 구간은 ctx.shared.walks[roadId][side] / ctx.shared.gutters 에 남긴다(가로수·담장이 사용).

local Util = require(script.Parent.Util)
local Classes = require(script.Parent.Classes)
local RoadIndex = require(script.Parent.RoadIndex)
local Clearance = require(script.Parent.Clearance)
local Street = require(script.Parent.Parent.Kits.Street)

local C = Classes.COLORS
local Sidewalks = {}

local function applyWalkMat(part: Part?, role: string, mat: Enum.Material, variant: string?)
	if not part then
		return
	end
	-- ExteriorPbr.ROLE_VARIANT 덮어쓰기(붉은 줄눈 RoPavingBlock)를 피하면서 GeometryAudit.isWalk 는 Name("Sidewalk"/"Curb")로 유지
	part:SetAttribute("Role", role)
	part.Material = mat
	if variant then
		part.MaterialVariant = variant
	end
end

export type Run = { s0: number, s1: number, width: number }

-- 조각 목록에서 횡단보도 경사로 자리만 도려낸다(조각째 버리면 경사로 옆에 검은 틈이 남는다)
local function cutRamps(ctx: Util.Ctx, roadId: number, pieces: { { number } }): { { number } }
	for _, x in ctx.shared.crossings or {} do
		if x.roadId == roadId and x.ramps then
			local r0, r1 = x.s - x.depth / 2 - 1, x.s + x.depth / 2 + 1
			local out: { { number } } = {}
			for _, p in pieces do
				if p[2] <= r0 or p[1] >= r1 then
					table.insert(out, p)
				else
					if r0 - p[1] > 0.2 then
						table.insert(out, { p[1], r0 })
					end
					if p[2] - r1 > 0.2 then
						table.insert(out, { r1, p[2] })
					end
				end
			end
			pieces = out
		end
	end
	return pieces
end

-- 보도 바깥에 도로 부지(지적 도로 면)가 검게 남은 폭(m, 최대 3)
local function bareVerge(
	ctx: Util.Ctx,
	from: Vector3,
	dir: Vector3,
	rv: Vector3,
	step: number
): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { ctx.root }
	local w = 0
	while w < 3 do
		for _, t in { -0.45, 0, 0.45 } do
			local p = from + dir * (step * t) + rv * (w + 0.2)
			local hit = workspace:Raycast(
				Vector3.new(p.X, 2, p.Z) * Util.SPM,
				Vector3.new(0, -3 * Util.SPM, 0),
				params
			)
			if not hit or hit.Instance.Name ~= "CadastralAsphalt" then
				return w
			end
		end
		w += 0.25
	end
	return w
end

local function addRun(list: { Run }, s0: number, s1: number, width: number)
	local last = list[#list]
	if last and math.abs(last.s1 - s0) < 0.05 and math.abs(last.width - width) < 0.05 then
		last.s1 = s1
	else
		table.insert(list, { s0 = s0, s1 = s1, width = width })
	end
end

-- 연석 한 조각(길이 len)을 curbUnit 단위 경계석으로 나눠 놓는다. 근거리에서는 금·이빠짐·침하.
local function curbRun(
	ctx: Util.Ctx,
	parent: Instance,
	center: Vector3,
	dir: Vector3,
	len: number,
	unit: number,
	top: number,
	rng: Random,
	lodRank: number
)
	local n = math.max(1, math.floor(len / unit + 0.5))
	local step = len / n
	for k = 1, n do
		local c = center + dir * (-len / 2 + step * (k - 0.5))
		local col = Util.lerpColor(C.curbGranite, 0.05, rng)
		local roll = rng:NextNumber()
		if lodRank >= 3 and roll < 0.07 then
			-- 금 간 경계석: 두 쪽으로 갈라지고 한쪽이 1~2cm 침하·틀어짐
			for h = 1, 2 do
				local hc = c + dir * ((h - 1.5) * step / 2)
				local sink = if h == 2 then 0.015 + rng:NextNumber() * 0.015 else 0
				local cp = Util.part(ctx, parent, "CurbCracked", {
					name = "Curb",
					size = Vector3.new(0.2, top - sink, step / 2 - 0.02),
					cf = Util.frame(Vector3.new(hc.X, (top - sink) / 2, hc.Z), dir)
						* CFrame.Angles(
							0,
							math.rad(if h == 2 then (rng:NextNumber() - 0.5) * 3 else 0),
							0
						),
					color = col:Lerp(Color3.fromRGB(130, 128, 122), 0.22),
					material = Enum.Material.Granite,
					collide = true,
				})
				applyWalkMat(
					cp,
					"StreetCurbGranite",
					Enum.Material.Granite,
					Street.MATS.graniteCurb
				)
			end
		elseif lodRank >= 3 and roll < 0.1 then
			-- 모서리 이빠짐(짧은 조각 + 낮은 조각)
			local cp = Util.part(ctx, parent, "CurbChipped", {
				name = "Curb",
				size = Vector3.new(0.2, top - 0.04, step - 0.01),
				cf = Util.frame(Vector3.new(c.X, (top - 0.04) / 2, c.Z), dir),
				color = col:Lerp(Color3.fromRGB(102, 100, 96), 0.25),
				material = Enum.Material.Granite,
				collide = true,
			})
			applyWalkMat(cp, "StreetCurbGranite", Enum.Material.Granite, Street.MATS.graniteCurb)
		else
			local cp = Util.part(ctx, parent, "Curb", {
				name = "Curb",
				size = Vector3.new(0.2, top, step - (if unit < 2 then 0.012 else 0)),
				cf = Util.frame(Vector3.new(c.X, top / 2, c.Z), dir),
				color = col:Lerp(Color3.fromRGB(130, 128, 122), 0.35),
				material = Enum.Material.Granite,
				collide = true,
			})
			applyWalkMat(cp, "StreetCurbGranite", Enum.Material.Granite, Street.MATS.graniteCurb)
		end
	end
end

-- 덩어리 [k] 를 0.5m 표본으로 쪼개, 연석선(latIn)이 교차 도로 차도 + 모서리 반경(Util.CORNER_R) 안이거나
-- 바깥선(latOut)이 교차 도로 차도 안인 구간을 잘라낸 조각 목록(s 좌표). 교차로를 가로지르는 연석·보도 방지.
local function cornerPieces(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	i: number,
	a: Vector3,
	dir: Vector3,
	segLen: number,
	n: number,
	rv: Vector3,
	latIn: number,
	latOut: number
): { { number } }
	local out: { { number } } = {}
	local step = segLen / n
	local base = r.cum[i]
	for k = 1, n do
		local u0, u1 = step * (k - 1), step * k
		local m = math.max(1, math.ceil((u1 - u0) / 0.5))
		local h = (u1 - u0) / m
		local runStart: number? = nil
		local trimmed = false
		for j = 0, m do
			local u = u0 + h * j
			local c = a + dir * u
			local pIn = c + rv * latIn
			local pOut = c + rv * latOut
			local ok = not RoadIndex.crossingHit(ctx.index, r, pIn, dir, Util.CORNER_R)
				and not RoadIndex.crossingHit(ctx.index, r, pOut, dir, 0.25)
				and not RoadIndex.selfBendHit(r, i, pIn, 0.2)
				and not RoadIndex.selfBendHit(r, i, pOut, 0.1)
			if ok then
				if runStart == nil then
					runStart = u
				end
			else
				trimmed = true
				if runStart ~= nil then
					local e = u - h
					if e - runStart >= 0.5 then
						table.insert(out, { base + runStart, base + e })
					end
					runStart = nil
				end
			end
		end
		if runStart ~= nil and u1 - runStart >= 0.5 then
			table.insert(out, { base + runStart, base + u1 })
		end
		if trimmed then
			Util.skip(ctx, "curbTrimmedAtCorner")
		end
	end
	return out
end

-- 보도 있는 도로 1개
local function buildWalks(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local L = Util.LOD[r.lod]
	local sw = r.class.sidewalk
	ctx.shared.walks[r.id] = { [-1] = {}, [1] = {} }
	local clearA = if r.ends[1].junction then r.ends[1].otherHalf + 0.2 else 0
	local clearB = if r.ends[2].junction then r.ends[2].otherHalf + 0.2 else 0
	for _, side in { -1, 1 } do
		local rng = Util.rng(ctx, "walk", r.id, side)
		local palette = C.paving[(Util.hash(ctx.seed, "pave", r.name, side) % #C.paving) + 1]
		local runs: { Run } = ctx.shared.walks[r.id][side]
		-- 도로마다 포장 패턴: 가로 띠 장식(보도블록 색 띠) 유무
		local banded = Util.chance(ctx, "band", r.id) < 0.55
		for i = 1, #r.pts - 1 do
			local a, b = r.pts[i], r.pts[i + 1]
			local segLen = (b - a).Magnitude
			local dir = (b - a) / segLen
			local rv = Util.right(dir) * side
			local n = math.max(1, math.floor(segLen / L.chunk + 0.5))
			for _, piece in
				cutRamps(
					ctx,
					r.id,
					cornerPieces(ctx, r, i, a, dir, segLen, n, rv, r.half + 0.1, r.half + sw)
				)
			do
				local s0, s1 = piece[1], piece[2]
				local step = s1 - s0
				if s0 >= clearA and s1 <= r.length - clearB then
					local cLine = a + dir * ((s0 + s1) / 2 - r.cum[i])
					local ok = true
					for _, t in { -0.5, 0, 0.5 } do
						local pMid = cLine + dir * (step * t * 0.98) + rv * (r.half + sw * 0.5)
						local pIn = cLine + dir * (step * t * 0.98) + rv * (r.half + 0.15)
						local pOut = cLine + dir * (step * t * 0.98) + rv * (r.half + sw - 0.1)
						if
							RoadIndex.onOtherRoad(ctx.index, r, pMid, 0.2)
							or RoadIndex.onOtherRoad(ctx.index, r, pIn, 0.15)
							or RoadIndex.onOtherRoad(ctx.index, r, pOut, 0.1)
						then
							ok = false
							break
						end
					end
					if ok then
						-- 건물 저촉 시 1.2m 까지 좁힌다
						local width = 0
						for _, w in { sw, math.min(sw, 1.2) } do
							local cc = cLine + rv * (r.half + w / 2)
							if
								not Clearance.blocked(
									ctx.clear,
									Util.frame(Vector3.new(cc.X, 1.8, cc.Z), dir),
									Vector3.new(w, 2.6, step * 0.96)
								)
							then
								width = w
								break
							end
						end
						if width > 0 then
							local walkW = width - 0.2
							local wc = cLine + rv * (r.half + 0.2 + walkW / 2)
							local slabCol = Util.lerpColor(palette, 0.035, rng)
								:Lerp(Color3.fromRGB(124, 121, 116), 0.45)
							if L.rank >= 3 and rng:NextNumber() < 0.06 then
								slabCol = slabCol:Lerp(Color3.fromRGB(98, 96, 92), 0.35) -- 부분 재시공 자국
							end
							local slab = Util.part(ctx, parent, "SidewalkPaving", {
								name = "Sidewalk",
								size = Vector3.new(walkW, Util.WALK_TOP, step),
								cf = Util.frame(Vector3.new(wc.X, Util.WALK_TOP / 2, wc.Z), dir),
								color = slabCol,
								material = Enum.Material.Pavement,
								collide = true,
							})
							applyWalkMat(
								slab,
								"StreetSidewalk200",
								Enum.Material.Pavement,
								Street.MATS.interlock
							)
							local verge =
								bareVerge(ctx, cLine + rv * (r.half + width), dir, rv, step)
							if verge >= 0.25 then
								local vc = cLine + rv * (r.half + width + verge / 2)
								local vp = Util.part(ctx, parent, "SidewalkPaving", {
									name = "Sidewalk",
									size = Vector3.new(verge, Util.WALK_TOP, step),
									cf = Util.frame(
										Vector3.new(vc.X, Util.WALK_TOP / 2, vc.Z),
										dir
									),
									color = slabCol,
									material = Enum.Material.Pavement,
									collide = true,
								})
								applyWalkMat(
									vp,
									"StreetSidewalk200",
									Enum.Material.Pavement,
									Street.MATS.interlock
								)
							end
							if banded and L.rank >= 3 then
								-- 3m 마다 가로 장식 띠(진한 블록 한 줄)
								local bc = cLine
									- dir * (step / 2 - 0.15)
									+ rv * (r.half + 0.2 + walkW / 2)
								local bp = Util.flatStrip(
									ctx,
									parent,
									"SidewalkBand",
									bc,
									dir,
									walkW,
									0.3,
									Util.WALK_TOP + 0.003,
									0.008,
									slabCol:Lerp(Color3.fromRGB(92, 90, 86), 0.28),
									Enum.Material.Pavement,
									Util.TAG_NEAR
								)
								if bp then
									bp.Name = "Sidewalk"
									bp:SetAttribute("Band", true)
								end
								applyWalkMat(
									bp,
									"StreetSidewalk200",
									Enum.Material.Pavement,
									Street.MATS.interlock
								)
							end
							if L.rank >= 3 then
								-- 건물 쪽 테두리 띠(진회색 화강판석)
								local ec = cLine + rv * (r.half + width - 0.15)
								local ep = Util.flatStrip(
									ctx,
									parent,
									"SidewalkEdgeBand",
									ec,
									dir,
									0.3,
									step,
									Util.WALK_TOP + 0.004,
									0.01,
									Util.lerpColor(Color3.fromRGB(98, 96, 90), 0.03, rng),
									Enum.Material.Granite,
									Util.TAG_NEAR
								)
								if ep then
									ep.Name = "Sidewalk"
								end
								applyWalkMat(
									ep,
									"StreetCurbGranite",
									Enum.Material.Granite,
									Street.MATS.graniteCurb
								)
							end
							curbRun(
								ctx,
								parent,
								cLine + rv * (r.half + 0.1),
								dir,
								step,
								L.curbUnit,
								Util.WALK_TOP + 0.01,
								rng,
								L.rank
							)
							addRun(runs, s0, s1, width)
						end
					end
				end
			end
		end
	end
end

-- 횡단보도 끝 연석 경사로: 낮춘 포장 + 양쪽 경사 웨지 + 점형 점자블록 + 낮춘 연석
local function buildRamp(ctx: Util.Ctx, r: RoadIndex.Road, x: any, side: number, parent: Instance)
	local L = Util.LOD[r.lod]
	local sw = r.class.sidewalk
	local p, dir = RoadIndex.sample(r, x.s)
	local rv = Util.right(dir) * side
	local depth = x.depth
	local cc = p + rv * (r.half + sw / 2)
	if
		Clearance.blocked(
			ctx.clear,
			Util.frame(Vector3.new(cc.X, 1.8, cc.Z), dir),
			Vector3.new(sw, 2.6, depth + 2)
		)
	then
		return
	end
	if RoadIndex.onOtherRoad(ctx.index, r, cc, 0.1) then
		return
	end
	local lowTop = Util.ROAD_TOP + 0.03
	local walkW = sw - 0.2
	local wc = p + rv * (r.half + 0.2 + walkW / 2)
	local pave = C.paving[(Util.hash(ctx.seed, "pave", r.name, side) % #C.paving) + 1]:Lerp(
		Color3.fromRGB(122, 119, 114),
		0.45
	)
	local rp = Util.part(ctx, parent, "CurbRampPaving", {
		name = "Sidewalk",
		size = Vector3.new(walkW, lowTop, depth + 2),
		cf = Util.frame(Vector3.new(wc.X, lowTop / 2, wc.Z), dir),
		color = pave,
		material = Enum.Material.Pavement,
		collide = true,
	})
	applyWalkMat(rp, "StreetSidewalk200", Enum.Material.Pavement, Street.MATS.interlock)
	-- 경사 웨지: WedgePart 는 로컬 +Z 쪽이 높다 → 경사로 바깥을 향하게 놓는다.
	local h = Util.WALK_TOP - lowTop
	for _, sgn in { -1, 1 } do
		local wpos = wc + dir * (sgn * (depth / 2 + 0.5))
		local away = dir * sgn
		local wp = Util.part(ctx, parent, "CurbRampSlope", {
			name = "Sidewalk",
			size = Vector3.new(walkW, h, 1.0),
			cf = Util.frame(Vector3.new(wpos.X, lowTop + h / 2, wpos.Z), away),
			color = pave,
			material = Enum.Material.Pavement,
			shape = Enum.PartType.Wedge,
			collide = true,
		})
		applyWalkMat(wp, "StreetSidewalk200", Enum.Material.Pavement, Street.MATS.interlock)
	end
	-- 낮춘 연석
	local kc = p + rv * (r.half + 0.1)
	local lc = Util.part(ctx, parent, "CurbLowered", {
		name = "Curb",
		size = Vector3.new(0.2, lowTop + 0.005, depth + 2),
		cf = Util.frame(Vector3.new(kc.X, (lowTop + 0.005) / 2, kc.Z), dir),
		color = Color3.fromRGB(132, 130, 124),
		material = Enum.Material.Granite,
		collide = true,
	})
	applyWalkMat(lc, "StreetCurbGranite", Enum.Material.Granite, Street.MATS.graniteCurb)
	-- 점형 점자블록 띠(연석에서 0.3m 뒤, 폭 0.6m) — 국내 표준 황색
	if L.rank >= 2 then
		local tc = p + rv * (r.half + 0.2 + 0.3 + 0.3)
		local tp = Util.flatStrip(
			ctx,
			parent,
			"TactilePaving",
			tc,
			dir,
			0.6,
			depth,
			lowTop + 0.006,
			0.012,
			Color3.fromRGB(214, 174, 44),
			Enum.Material.Concrete
		)
		applyWalkMat(tp, "TactilePaving", Enum.Material.Concrete, Street.MATS.tactile)
	end
end

-- 골목 측구(L형): 아스팔트 가장자리 바깥, 노면과 거의 같은 높이
local function buildGutters(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local L = Util.LOD[r.lod]
	local g = r.class.gutter
	ctx.shared.gutters[r.id] = { [-1] = {}, [1] = {} }
	local unit = L.chunk * 2
	for _, side in { -1, 1 } do
		local rng = Util.rng(ctx, "gutter", r.id, side)
		local runs: { Run } = ctx.shared.gutters[r.id][side]
		for i = 1, #r.pts - 1 do
			local a, b = r.pts[i], r.pts[i + 1]
			local segLen = (b - a).Magnitude
			local dir = (b - a) / segLen
			local rv = Util.right(dir) * side
			local n = math.max(1, math.floor(segLen / unit + 0.5))
			for _, piece in cornerPieces(ctx, r, i, a, dir, segLen, n, rv, r.half, r.half + g) do
				local s0 = piece[1]
				local step = piece[2] - piece[1]
				local cLine = a + dir * ((piece[1] + piece[2]) / 2 - r.cum[i])
				local gc = cLine + rv * (r.half + g / 2)
				if not RoadIndex.onOtherRoad(ctx.index, r, gc, 0.05) then
					if
						not Clearance.blocked(
							ctx.clear,
							Util.frame(Vector3.new(gc.X, 1.4, gc.Z), dir),
							Vector3.new(g, 1.8, step * 0.96)
						)
					then
						local col = Util.lerpColor(C.gutter, 0.06, rng)
						if rng:NextNumber() < 0.12 then
							col = col:Lerp(Color3.fromRGB(96, 94, 88), 0.4) -- 오래 젖어 검게 변한 측구
						end
						Util.part(ctx, parent, "AlleyGutter", {
							size = Vector3.new(g, Util.ROAD_TOP + 0.008, step - 0.01),
							cf = Util.frame(
								Vector3.new(gc.X, (Util.ROAD_TOP + 0.008) / 2, gc.Z),
								dir
							),
							color = col,
							material = Enum.Material.Concrete,
							collide = true,
						})
						if L.rank >= 3 then
							-- 물길 홈(진한 띠)
							local hc = cLine + rv * (r.half + g * 0.35)
							Util.flatStrip(
								ctx,
								parent,
								"GutterChannel",
								hc,
								dir,
								0.08,
								step - 0.02,
								Util.ROAD_TOP + 0.011,
								0.006,
								Color3.fromRGB(88, 88, 84),
								Enum.Material.Concrete,
								Util.TAG_NEAR
							)
						end
						addRun(runs, s0, s0 + step, g)
					end
				end
			end
		end
	end
end

function Sidewalks.build(ctx: Util.Ctx): number
	Street.ensureMaterials()
	local before = ctx.total
	ctx.shared.walks = ctx.shared.walks or {}
	ctx.shared.gutters = ctx.shared.gutters or {}
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate then
			local parent = ctx.shared.roadModel(r)
			if r.class.sidewalk > 0 then
				buildWalks(ctx, r, parent)
			elseif r.class.gutter > 0 then
				buildGutters(ctx, r, parent)
			end
		end
	end
	for _, x in ctx.shared.crossings or {} do
		if x.ramps then
			local r = ctx.index.roads[x.roadId]
			for _, side in { -1, 1 } do
				buildRamp(ctx, r, x, side, ctx.shared.roadModel(r))
			end
		end
	end
	return ctx.total - before
end

return Sidewalks
