--!strict
-- KoreanStreet: 로드뷰 Session 3(2026-03, 남측 동서 도로 = 강남1길로 정정됨) 가로 요소 + 한국형 미세 소품 + 학교 둘레 오버레이.
--
--  A. Session 3 회랑(기본: 학교 남측 동서 도로, x -100~170 / z 86~118m, |dir.X|>0.85 인 구간)
--     - 황색 중앙선(복선): 생성 도로 중 폭 < 7.5m(RoadNet 이 중앙선을 긋지 않는 폭)만. 학교 둘레 도로는 Street 키트가 이미 긋는다.
--     - 노면 도로명 문구: KoreanStreet.ROAD_NAMES(남측 동서 도로 "강남1길", 북측 동서 도로 "강남5길"). 백색, 진입 차량이 읽는 방향.
--     - 적색 연석 도색(주정차 금지): 연석 윗면 + 차도측 면. 교차로 모서리·횡단보도 앞에서 끊는다.
--     - 보도 포장: x < redPavingXMax 는 적색 블록 + 회색 연석측 띠, 그 동쪽은 회색 석재(로드뷰 B46~B56).
--       생성 도로는 기존 SidewalkPaving 색만 바꾸고, 학교 둘레 도로는 보도 위 얇은 포장층(오버레이 모드일 때).
--     - 공원 경계 흰색 판다 컷아웃 난간(서단 남측, 보도 뒤 끝).
--  B. 미세 소품(생성 도로 + 오버레이 도로): 도로표지병, 교차로 모서리 탄력봉(보도 위), 주차 구획 차량(다부재),
--     골목 이륜차, 골목·모서리 종량제/재활용 더미, (오버레이) 모서리 점자블록.
--  C. 학교 둘레 오버레이(schoolStreets = "overlay" 또는 schoolOverlayOnly = true):
--     기존 Street/StreetFurniture/StreetscapeDetail 와 겹치지 않는 층만: 노면 노후화, StreetscapeDetail 범위 밖 맨홀·빗물받이,
--     모서리 점자블록·적색 연석·탄력봉, 도로표지병, 종량제 더미. 전주·가로등·전선·표지는 만들지 않는다(기존 소유).
--
-- 공간 규칙(Stage-0): 세우는 물체는 어느 도로의 차도·횡단보도·교차로 상자 안에도 두지 않는다(검사 실패 시 skip:* 로 집계).
-- 주차 차량만 차도 안(합법 주차 구획) 예외. 높이 층: 노면 < +0.01m 노후화 < +0.016m 도색 < 보도/연석 윗면 + 0.01~0.02m 포장·점자.

local Util = require(script.Parent.Util)
local Classes = require(script.Parent.Classes)
local RoadIndex = require(script.Parent.RoadIndex)
local Clearance = require(script.Parent.Clearance)
local Props = require(script.Parent.Props)
local Wear = require(script.Parent.Wear)
local Vehicles = require(script.Parent.Vehicles)
local Street = require(script.Parent.Parent.Kits.Street)

local okProfiles, RoadProfiles = pcall(function()
	return require(script.Parent.Parent.Parent.Data.RoadProfiles) :: any
end)

local C = Classes.COLORS
local M = Classes.MARK
local KoreanStreet = {}

local RED_CURB = Color3.fromRGB(146, 44, 38)
local RED_PAVING = Color3.fromRGB(118, 72, 64)
local GREY_PAVING = Color3.fromRGB(124, 122, 116)
local GREY_STONE = Color3.fromRGB(116, 114, 108)
local PAINT_YELLOW = Color3.fromRGB(218, 176, 58)
local RAIL_WHITE = Color3.fromRGB(238, 238, 234)
local PANDA_BLACK = Color3.fromRGB(30, 30, 32)
local FLEX_ORANGE = Color3.fromRGB(236, 120, 30)
local FLEX_YELLOW = Color3.fromRGB(240, 196, 40)

export type Session3 = {
	xMin: number,
	xMax: number,
	zMin: number,
	zMax: number,
	redPavingXMax: number,
	park: { xMin: number, xMax: number }?,
}

KoreanStreet.SESSION3_DEFAULT = {
	xMin = -100,
	xMax = 170,
	zMin = 86,
	zMax = 118,
	redPavingXMax = 137, -- ~128.7328 동쪽은 회색 석재 보도
	park = { xMin = -90, xMax = -40 }, -- 서단 남측 소공원(128.7303~128.7308) 추정
} :: Session3

-- 노면 도로명 문구 회랑(동서 도로, |dir.X|>0.85). 로드뷰 Session 4(Shot 22–23)에서 도로명 충돌 해소, VWorld 주소와 일치:
--   남측 동서 도로(z≈95~110, ~36.5488, B41–B62) = 강남1길 / 북측 동서 도로(z≈-60~-120, 학교 북측 ~36.5508) = 강남5길
export type RoadName = {
	key: string,
	xMin: number,
	xMax: number,
	zMin: number,
	zMax: number,
	text: string,
}
KoreanStreet.ROAD_NAMES = {
	{ key = "south", xMin = -100, xMax = 245, zMin = 86, zMax = 118, text = "강남1길" },
	{ key = "north", xMin = -120, xMax = 230, zMin = -125, zMax = -55, text = "강남5길" },
} :: { RoadName }

-- ── 공용 판정 ───────────────────────────────────────────
local function skip(ctx: Util.Ctx, reason: string)
	Util.skip(ctx, reason)
end

-- 횡단보도 상자(차도 부분) 안인가(생성 도로 계획 + 학교 둘레 데이터 횡단보도).
-- 보도 위 횡단보도 진입부(볼라드·점자 자리)는 상자에 넣지 않는다.
function KoreanStreet.inCrossing(ctx: Util.Ctx, p: Vector3, pad: number?): boolean
	local e = pad or 0.5
	for _, x in ctx.shared.crossings do
		local r = ctx.index.roads[x.roadId]
		local d, s = RoadIndex.project(r, p)
		if math.abs(s - x.s) < x.depth / 2 + e and d < r.half + e then
			return true
		end
	end
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.crossS then
			for _, cs in r.crossS do
				local d, s = RoadIndex.project(r, p)
				if math.abs(s - cs) < M.crosswalkDepth / 2 + e and d < r.half + e then
					return true
				end
			end
		end
	end
	return false
end

-- 세우는 물체 자리 검사: 차도·교차로 상자·횡단보도·아파트 단지(Data/Sites) 밖 + 점유 비어 있음. 실패 사유 집계.
local function standOk(ctx: Util.Ctx, p: Vector3, radius: number, height: number): boolean
	if RoadIndex.isInsideSite(p.X, p.Z) then
		skip(ctx, "insideSite")
		return false
	end
	if RoadIndex.inCarriageway(ctx.index, p, radius + 0.1) then
		skip(ctx, "standInRoad")
		return false
	end
	if KoreanStreet.inCrossing(ctx, p, radius + 0.3) then
		skip(ctx, "standInCrossing")
		return false
	end
	if not Clearance.claim(ctx.clear, p, radius, height) then
		skip(ctx, "standOccupied")
		return false
	end
	return true
end

local function active(r: RoadIndex.Road): boolean
	return r.generate or r.overlay
end

-- 도로 끝 e 의 교차로 이격(상대 도로 반폭+보도 + pad). 교차로가 아니면 pad 만.
local function endClear(r: RoadIndex.Road, e: number, pad: number): number
	local E = r.ends[e]
	if E and E.junction then
		return E.otherHalf + pad
	end
	return pad
end

-- s 가 이 도로의 횡단보도 근처인가
local function nearCrossS(ctx: Util.Ctx, r: RoadIndex.Road, s: number, pad: number): boolean
	for _, x in ctx.shared.crossings do
		if x.roadId == r.id and math.abs(x.s - s) < x.depth / 2 + pad then
			return true
		end
	end
	if r.crossS then
		for _, cs in r.crossS do
			if math.abs(cs - s) < M.crosswalkDepth / 2 + pad then
				return true
			end
		end
	end
	return false
end

-- 측선 위 점이 다른 도로(보도 포함)에 걸리는가 — 보도·연석·도색이 교차로를 가로지르지 않게
local function sideOnOther(ctx: Util.Ctx, r: RoadIndex.Road, p: Vector3): boolean
	local _, s = RoadIndex.project(r, p)
	local _, dir = RoadIndex.sample(r, s)
	return RoadIndex.crossingHit(ctx.index, r, p, dir, Util.CORNER_R, false)
end

-- 회랑 안 구간 [{s0,s1}] (2m 표본)
local function corridorRuns(
	r: RoadIndex.Road,
	cfg: { xMin: number, xMax: number, zMin: number, zMax: number }
): { { number } }
	local runs: { { number } } = {}
	local cur: { number }? = nil
	local s = 0
	while s <= r.length do
		local p, dir = RoadIndex.sample(r, s)
		local inside = p.X >= cfg.xMin
			and p.X <= cfg.xMax
			and p.Z >= cfg.zMin
			and p.Z <= cfg.zMax
			and math.abs(dir.X) > 0.85
		if inside then
			if cur then
				cur[2] = s
			else
				cur = { s, s }
				table.insert(runs, cur :: { number })
			end
		else
			cur = nil
		end
		s += 2
	end
	local out: { { number } } = {}
	for _, run in runs do
		if run[2] - run[1] >= 6 then
			table.insert(out, run)
		end
	end
	return out
end

-- 길이 [a,b] 에서 교차로 이격·횡단보도 구간을 뺀 조각들
local function clipRun(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	a: number,
	b: number,
	endPad: number,
	crossPad: number
): { { number } }
	local lo = math.max(a, endClear(r, 1, endPad))
	local hi = math.min(b, r.length - endClear(r, 2, endPad))
	local out: { { number } } = {}
	if hi - lo < 1 then
		return out
	end
	local cuts: { { number } } = {}
	for _, x in ctx.shared.crossings do
		if x.roadId == r.id then
			table.insert(cuts, { x.s - x.depth / 2 - crossPad, x.s + x.depth / 2 + crossPad })
		end
	end
	if r.crossS then
		for _, cs in r.crossS do
			table.insert(
				cuts,
				{ cs - M.crosswalkDepth / 2 - crossPad, cs + M.crosswalkDepth / 2 + crossPad }
			)
		end
	end
	for _, t in r.tees do
		table.insert(cuts, { t.s - t.otherHalf - endPad, t.s + t.otherHalf + endPad })
	end
	table.sort(cuts, function(u, v)
		return u[1] < v[1]
	end)
	local s = lo
	for _, c in cuts do
		if c[2] > s and c[1] < hi then
			if c[1] - s >= 1 then
				table.insert(out, { s, c[1] })
			end
			s = math.max(s, c[2])
		end
	end
	if hi - s >= 1 then
		table.insert(out, { s, hi })
	end
	return out
end

-- 표면 높이(도로별): 생성 도로 = Util 상수, 학교 둘레 = Street 키트(아스팔트 0.20 / 보도 0.45 / 연석 0.32)
local function tops(r: RoadIndex.Road): (number, number, number)
	return r.roadTop, r.walkTop, r.curbTop
end

-- ── A. Session 3 ───────────────────────────────────────
local function centerLine(ctx: Util.Ctx, r: RoadIndex.Road, run: { number }, parent: Instance)
	-- 학교 둘레(Street 키트 황색 복선)·폭 7.5m 이상(RoadNet 중앙선)은 이미 있음
	if r.source ~= "net" or r.width >= 7.5 or r.width < 4.5 then
		return
	end
	local rt = tops(r)
	local pieces = clipRun(ctx, r, run[1], run[2], M.crosswalkDepth + 1.5, M.stopGap + 0.6)
	for _, pc in pieces do
		local s = pc[1]
		while s < pc[2] - 0.5 do
			local len = math.min(6, pc[2] - s)
			local p, dir = RoadIndex.sample(r, s + len / 2)
			if RoadIndex.crossingHit(ctx.index, r, p, dir, 1.0 + M.crosswalkDepth) then
				skip(ctx, "centerLineInJunction")
			else
				for _, off in { -0.13, 0.13 } do
					local part = Util.part(ctx, parent, "CenterLineYellow", {
						size = Vector3.new(M.line, 0.008, len - 0.02),
						cf = Util.frame(
							Vector3.new(p.X, rt + 0.006 + 0.004, p.Z) + Util.right(dir) * off,
							dir
						),
						color = PAINT_YELLOW,
						material = Enum.Material.Concrete,
						transparency = 0.12,
					})
					if part then
						part.MaterialVariant = Street.MATS.paint
						part:SetAttribute("verified", "roadview-2026-03")
					end
				end
			end
			s += len
		end
	end
end

local function roadText(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	run: { number },
	text: string,
	parent: Instance
)
	if Util.LOD[r.lod].rank < 2 or r.width < 4.5 then
		return
	end
	local rt = tops(r)
	local pieces = clipRun(ctx, r, run[1], run[2], 6, 4)
	local k = 0
	for _, pc in pieces do
		local s = pc[1] + 4
		while s + 3 <= pc[2] do
			k += 1
			local p, dir = RoadIndex.sample(r, s)
			-- 짝수 번째는 반대 방향 차로
			local travel = if k % 2 == 1 then dir else -dir
			local rv = Util.right(travel)
			local across = math.min(2.6, r.half - 0.5)
			local tp = p + rv * (r.half / 2)
			if across >= 1.2 and not RoadIndex.crossingHit(ctx.index, r, tp, dir, 3.0, true) then
				local part = Util.part(ctx, parent, "RoadText", {
					size = Vector3.new(across, 0.004, 5),
					cf = Util.frame(Vector3.new(tp.X, rt + 0.012, tp.Z), -travel),
					color = C.white,
					material = Enum.Material.SmoothPlastic,
					transparency = 1,
				})
				if part then
					part:SetAttribute("verified", "roadview-session4+vworld")
					Util.label(part, text, C.white, Enum.NormalId.Top, Vector2.new(320, 200))
				end
			end
			s += 70
		end
	end
end

-- 적색 연석 도색: [a,b] 구간, side ±1
local function redCurb(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	side: number,
	a: number,
	b: number,
	parent: Instance
)
	if r.walk <= 0 then
		return
	end
	local L = Util.LOD[r.lod]
	if L.rank < 2 then
		return
	end
	local rt, _wt, ct = tops(r)
	local school = r.source == "school"
	-- 생성 도로 연석: r.half ~ r.half+0.2, 윗면 WALK_TOP+0.01 / 학교 둘레(Street.luau): r.half-0.03 ~ r.half+0.19, 윗면 0.35
	local topLat = if school then r.half + 0.08 else r.half + 0.1
	local topW = if school then 0.22 else 0.2
	local faceLat = if school then r.half - 0.03 - 0.006 else r.half - 0.006
	local unit = if L.rank >= 3 then 2 else 5
	local rng = Util.rng(ctx, "redcurb", r.id, side, math.floor(a))
	local s = a
	while s < b - 0.2 do
		local len = math.min(unit, b - s)
		local p, dir = RoadIndex.sample(r, s + len / 2)
		local rv = Util.right(dir) * side
		if sideOnOther(ctx, r, p + rv * (r.half + 0.1)) then
			skip(ctx, "redCurbInJunction")
		elseif not (L.rank >= 3 and rng:NextNumber() < 0.07) then
			local col = Util.lerpColor(RED_CURB, 0.06, rng)
			local topP = Util.part(ctx, parent, "CurbPaintRed", {
				size = Vector3.new(topW + 0.004, 0.008, len - 0.02),
				cf = Util.frame(
					Vector3.new(0, ct + 0.004 + 0.002, 0) + Vector3.new(p.X, 0, p.Z) + rv * topLat,
					dir
				),
				color = col,
				material = Enum.Material.Concrete,
				transparency = 0.10,
			})
			if topP then
				topP.MaterialVariant = Street.MATS.paint
			end
			local faceP = Util.part(ctx, parent, "CurbPaintRed", {
				size = Vector3.new(0.008, ct - rt - 0.01, len - 0.02),
				cf = Util.frame(Vector3.new(p.X, (ct + rt) / 2 + 0.005, p.Z) + rv * faceLat, dir),
				color = col,
				material = Enum.Material.Concrete,
				transparency = 0.10,
			})
			if faceP then
				faceP.MaterialVariant = Street.MATS.paint
			end
		end
		s += len
	end
end

-- 학교 둘레 보도 위 포장층(오버레이). 생성 도로는 recolor 로 처리.
local function pavingOverlay(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	run: { number },
	cfg: Session3,
	parent: Instance
)
	if r.walk < 0.8 then
		return
	end
	local L = Util.LOD[r.lod]
	local _rt, wt = tops(r)
	local chunk = L.chunk
	local pieces = clipRun(ctx, r, run[1], run[2], 0.3, 0.5)
	for _, side in { -1, 1 } do
		local rng = Util.rng(ctx, "pave3", r.id, side)
		for _, pc in pieces do
			local s = pc[1]
			while s < pc[2] - 0.3 do
				local len = math.min(chunk, pc[2] - s)
				local p, dir = RoadIndex.sample(r, s + len / 2)
				local rv = Util.right(dir) * side
				local mid = p + rv * (r.half + r.walk / 2)
				if sideOnOther(ctx, r, mid) or sideOnOther(ctx, r, p + rv * (r.half + 0.2)) then
					skip(ctx, "pavingInJunction")
				else
					local red = p.X < cfg.redPavingXMax
					local band = if red then 0.3 else 0
					local innerStart = 0.20
					local w = math.max(r.walk - innerStart - 0.04 - band, 0.3)
					local c = p + rv * (r.half + innerStart + band + w / 2)
					local tile = Util.part(ctx, parent, "StreetSidewalk200", {
						name = "Sidewalk",
						size = Vector3.new(w, 0.008, len - 0.02),
						cf = Util.frame(Vector3.new(c.X, wt + 0.006, c.Z), dir),
						color = Util.lerpColor(if red then RED_PAVING else GREY_STONE, 0.05, rng),
						material = Enum.Material.Pavement,
					})
					if tile then
						tile.MaterialVariant = Street.MATS.interlock
						tile:SetAttribute("PavingTone", if red then "red" else "grey")
					end
					if band > 0 then
						local eb = Util.part(ctx, parent, "StreetCurbGranite", {
							name = "Sidewalk",
							size = Vector3.new(band - 0.02, 0.008, len - 0.02),
							cf = Util.frame(
								Vector3.new(0, wt + 0.006, 0)
									+ Vector3.new(p.X, 0, p.Z)
									+ rv * (r.half + innerStart + band / 2),
								dir
							),
							color = Util.lerpColor(GREY_PAVING, 0.04, rng),
							material = Enum.Material.Granite,
						})
						if eb then
							eb.MaterialVariant = Street.MATS.graniteCurb
						end
					end
				end
				s += len
			end
		end
	end
end

-- 생성 도로 보도 색 바꾸기(회랑 안)
local function pavingRecolor(
	ctx: Util.Ctx,
	_r: RoadIndex.Road,
	cfg: Session3,
	parent: Instance
): number
	local n = 0
	local spm = Util.SPM
	for _, d in parent:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			if
				role == "SidewalkPaving"
				or role == "SidewalkBand"
				or role == "StreetSidewalk200"
			then
				local x, z = d.Position.X / spm, d.Position.Z / spm
				if x >= cfg.xMin and x <= cfg.xMax and z >= cfg.zMin and z <= cfg.zMax then
					local red = x < cfg.redPavingXMax
					local h = Util.chance(ctx, "tone", math.floor(x * 10), math.floor(z * 10))
					local isBand = role == "SidewalkBand" or d:GetAttribute("Band") == true
					local base = if red
						then (if isBand then GREY_PAVING else RED_PAVING)
						else GREY_STONE
					d.Color = base:Lerp(Color3.new(0, 0, 0), h * 0.08)
					d:SetAttribute("PavingTone", if red and not isBand then "red" else "grey")
					n += 1
				end
			end
		end
	end
	return n
end

-- 흰색 판다 컷아웃 난간(2m 경간). 남측(rv.Z>0) 보도 뒤 끝.
local function pandaRail(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	run: { number },
	cfg: Session3,
	parent: Instance
)
	local park = cfg.park
	if not park then
		return
	end
	local L = Util.LOD[r.lod]
	local rt, wt = tops(r)
	local edge = if r.walk > 0 then r.half + r.walk + 0.12 else r.half + r.class.gutter + 0.3
	local baseY = if r.walk > 0 then wt else rt
	local s = run[1]
	local prev: Vector3? = nil
	local prevDir: Vector3? = nil
	while s <= run[2] do
		local p, dir = RoadIndex.sample(r, s)
		local side = if Util.right(dir).Z > 0 then 1 else -1
		local rv = Util.right(dir) * side
		local q = p + rv * edge
		local ok = q.X >= park.xMin
			and q.X <= park.xMax
			and s > endClear(r, 1, 0.5)
			and s < r.length - endClear(r, 2, 0.5)
		if ok and standOk(ctx, q, 0.06, 1.2) then
			Util.part(ctx, parent, "RailPost", {
				size = Vector3.new(0.06, 1.0, 0.06),
				cf = Util.frame(Vector3.new(q.X, baseY + 0.5, q.Z), dir),
				color = RAIL_WHITE,
				material = Enum.Material.Metal,
				collide = true,
			})
			if prev and prevDir then
				local mid = (prev + q) / 2
				local span = (q - prev).Magnitude
				local d = (q - prev) / math.max(span, 1e-3)
				if span < 3 then
					for _, y in { 0.15, 0.92 } do
						Util.part(ctx, parent, "RailBar", {
							size = Vector3.new(0.04, 0.05, span),
							cf = Util.frame(Vector3.new(mid.X, baseY + y, mid.Z), d),
							color = RAIL_WHITE,
							material = Enum.Material.Metal,
							collide = y > 0.5,
						})
					end
					if L.rank >= 2 then
						-- 판다 머리 판(원판 축 = 도로 가로방향) + 귀 2
						local f = Util.frame(Vector3.new(mid.X, baseY + 0.52, mid.Z), d)
						local function disc(
							role: string,
							x: number,
							y: number,
							dia: number,
							thick: number,
							col: Color3
						)
							Util.part(ctx, parent, role, {
								size = Vector3.new(thick, dia, dia),
								cf = f * CFrame.new(0, y, x),
								color = col,
								material = Enum.Material.Metal,
								shape = Enum.PartType.Cylinder,
							})
						end
						disc("RailPandaHead", 0, 0, 0.56, 0.025, RAIL_WHITE)
						if L.rank >= 3 then
							disc("RailPandaEar", -0.2, 0.24, 0.2, 0.025, RAIL_WHITE)
							disc("RailPandaEar", 0.2, 0.24, 0.2, 0.025, RAIL_WHITE)
							-- 눈 컷아웃(뚫린 구멍처럼 보이도록 어두운 얇은 원판, 판보다 1cm 두꺼움)
							disc("RailPandaCutout", -0.1, 0.04, 0.13, 0.035, PANDA_BLACK)
							disc("RailPandaCutout", 0.1, 0.04, 0.13, 0.035, PANDA_BLACK)
							disc("RailPandaCutout", 0, -0.1, 0.07, 0.035, PANDA_BLACK)
						end
					end
				end
			end
			prev = q
			prevDir = dir
		else
			prev = nil
			prevDir = nil
		end
		s += 2
	end
end

local function session3(ctx: Util.Ctx, cfg: Session3): number
	local before = ctx.total
	local recolored = 0
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if active(r) then
			local runs = corridorRuns(r, cfg)
			if #runs > 0 then
				local parent = ctx.shared.roadModel(r)
				parent:SetAttribute("session3", true)
				for _, run in runs do
					centerLine(ctx, r, run, parent)
					for _, side in { -1, 1 } do
						for _, pc in clipRun(ctx, r, run[1], run[2], 1.0, 1.0) do
							redCurb(ctx, r, side, pc[1], pc[2], parent)
						end
					end
					if r.source == "school" then
						pavingOverlay(ctx, r, run, cfg, parent)
					end
					pandaRail(ctx, r, run, cfg, parent)
				end
				if r.source == "net" then
					recolored += pavingRecolor(ctx, r, cfg, parent)
				end
			end
		end
	end
	ctx.stats["session3Recolored"] = recolored
	return ctx.total - before
end

-- ── B. 미세 소품 ───────────────────────────────────────
local function roadStuds(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local L = Util.LOD[r.lod]
	if L.rank < 3 then
		return
	end
	local hasCenter = (r.source == "net" and r.width >= 7.5)
		or (r.source == "school" and r.hasCenterLine == true and r.width >= 7.5)
	if not hasCenter then
		return
	end
	local rt = tops(r)
	for _, pc in clipRun(ctx, r, 0, r.length, M.crosswalkDepth + 1, 1) do
		local s = pc[1] + 2
		while s < pc[2] do
			local p, dir = RoadIndex.sample(r, s)
			if not RoadIndex.crossingHit(ctx.index, r, p, dir, 1.0 + M.crosswalkDepth) then
				Util.part(ctx, parent, "RoadStud", {
					size = Vector3.new(0.1, 0.02, 0.12),
					cf = Util.frame(Vector3.new(p.X, rt + 0.03, p.Z), dir),
					color = FLEX_YELLOW,
					material = Enum.Material.SmoothPlastic,
					reflectance = 0.45,
					tag = Util.TAG_NEAR,
				})
			end
			s += 8
		end
	end
end

local function flexBollard(
	ctx: Util.Ctx,
	parent: Instance,
	q: Vector3,
	baseY: number,
	L: Util.LodSettings,
	orange: boolean
)
	if not standOk(ctx, q, 0.1, 1) then
		return
	end
	local col = if orange then FLEX_ORANGE else FLEX_YELLOW
	Util.part(ctx, parent, "FlexBollardBase", {
		size = Vector3.new(0.04, 0.22, 0.22),
		cf = Util.upright(Vector3.new(q.X, baseY + 0.02, q.Z)),
		color = Color3.fromRGB(40, 40, 42),
		material = Enum.Material.Rubber,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
	Util.part(ctx, parent, "FlexBollard", {
		size = Vector3.new(0.75, 0.08, 0.08),
		cf = Util.upright(Vector3.new(q.X, baseY + 0.04 + 0.375, q.Z)),
		color = col,
		material = Enum.Material.Plastic,
		shape = Enum.PartType.Cylinder,
		collide = true,
	})
	if L.rank >= 3 then
		for _, y in { 0.58, 0.68 } do
			Util.part(ctx, parent, "FlexBollardBand", {
				size = Vector3.new(0.05, 0.085, 0.085),
				cf = Util.upright(Vector3.new(q.X, baseY + y, q.Z)),
				color = Color3.fromRGB(240, 240, 236),
				material = Enum.Material.SmoothPlastic,
				shape = Enum.PartType.Cylinder,
				reflectance = 0.35,
				tag = Util.TAG_NEAR,
			})
		end
	end
end

-- 교차로 모서리(보도 있는 도로): 탄력봉 2개(보도 연석 안쪽 0.35m)
local function cornerFlex(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local L = Util.LOD[r.lod]
	if r.walk <= 0 or L.props < 2 then
		return
	end
	local _rt, wt = tops(r)
	for e = 1, 2 do
		local E = r.ends[e]
		if E.junction and r.length > 2 * (E.otherHalf + 8) then
			for _, side in { -1, 1 } do
				if Util.chance(ctx, "flex", r.id, e, side) < 0.6 then
					for k = 1, 2 do
						-- 모서리 횡단보도(차도 폭 4m) 뒤, 연석 안쪽 0.45m 보도 위
						local d = E.otherHalf + 0.6 + M.crosswalkDepth + 0.9 + (k - 1) * 1.3
						local s = if e == 1 then d else r.length - d
						local p, dir = RoadIndex.sample(r, s)
						local q = p + Util.right(dir) * side * (r.half + 0.45)
						if not sideOnOther(ctx, r, q) then
							flexBollard(
								ctx,
								parent,
								q,
								wt,
								L,
								Util.chance(ctx, "flexc", r.id) < 0.5
							)
						else
							skip(ctx, "flexInJunction")
						end
					end
				end
			end
		end
	end
end

-- 주차 구획 차량: Markings 가 기록한 구획(ctx.shared.parking[id].bays)
local function parkedCars(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance): number
	local rec = ctx.shared.parking[r.id]
	if not rec or not rec.bays then
		return 0
	end
	local L = Util.LOD[r.lod]
	if L.rank < 2 then
		return 0
	end
	local fill = if ctx.opts.parkedCarFill ~= nil then ctx.opts.parkedCarFill else 0.45
	local rt = tops(r)
	local n = 0
	for i, bay in rec.bays do
		local roll = Util.chance(ctx, "car", r.id, i)
		if roll < fill then
			local _, sBay = RoadIndex.project(r, bay.p)
			local okBay = sBay > endClear(r, 1, 5)
				and sBay < r.length - endClear(r, 2, 5)
				and not nearCrossS(ctx, r, sBay, 6)
			if okBay then
				for _, t in { -2.5, 2.5 } do
					if
						RoadIndex.crossingHit(
							ctx.index,
							r,
							bay.p + bay.dir * t,
							bay.dir,
							Util.CORNER_R + 3,
							true
						)
					then
						okBay = false
					end
				end
			end
			if not okBay then
				skip(ctx, "carBayNearJunction")
			elseif not Clearance.isOpen(ctx.clear, bay.p, 1.0) then
				skip(ctx, "carBayOccupied")
			else
				local pick = Util.chance(ctx, "cartype", r.id, i)
				local t = if pick < 0.38
					then Vehicles.TYPES.compact
					elseif pick < 0.7 then Vehicles.TYPES.sedan
					else Vehicles.TYPES.suv
				if t.L > M.bayL - 0.4 then
					t = Vehicles.TYPES.sedan
				end
				-- 국내 우측 평행주차: 차선 진행 방향과 같게. 구획 측(side)이 오른쪽인 방향을 앞으로.
				local facing = if rec.side > 0 then bay.dir else -bay.dir
				local col = Vehicles.pickColor(Util.chance(ctx, "carcol", r.id, i))
				local added = Vehicles.car(ctx, parent, bay.p, facing, rt, t, col, L.rank)
				if added > 0 then
					Clearance.reserve(ctx.clear, bay.p, 1.0)
					n += 1
				end
			end
		end
	end
	ctx.stats["parkedCars"] = (ctx.stats["parkedCars"] or 0) + n
	return n
end

local function bag(
	ctx: Util.Ctx,
	parent: Instance,
	role: string,
	c: Vector3,
	size: Vector3,
	col: Color3,
	transp: number
)
	local part = Util.part(ctx, parent, role, {
		size = size,
		cf = CFrame.new(c),
		color = col,
		material = Enum.Material.Plastic,
		transparency = transp,
		tag = Util.TAG_NEAR,
	})
	if part then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
end

-- 종량제·재활용 더미(모서리). 차도·횡단보도 밖, 보도 뒤 끝 또는 골목 측구 바깥.
local function trashCluster(
	ctx: Util.Ctx,
	r: RoadIndex.Road,
	parent: Instance,
	q: Vector3,
	baseY: number,
	dir: Vector3,
	key: number
)
	if not standOk(ctx, q, 0.7, 1.2) then
		return
	end
	local rng = Util.rng(ctx, "trash3", r.id, key)
	local rv = Util.right(dir)
	for k = 1, 2 + math.floor(rng:NextNumber() * 2) do
		local off = dir * ((rng:NextNumber() - 0.5) * 0.7) + rv * ((rng:NextNumber() - 0.5) * 0.4)
		local sz = 0.24 + rng:NextNumber() * 0.08
		bag(
			ctx,
			parent,
			"TrashBag",
			q + off + Vector3.new(0, baseY + sz * 0.45 + (if k > 2 then 0.16 else 0), 0),
			Vector3.new(sz, sz * 1.05, sz * 0.92),
			Color3.fromRGB(234, 234, 228),
			0.12
		)
	end
	-- 재활용 망(파랑) + 투명 페트병 봉투 (20L 규격)
	bag(
		ctx,
		parent,
		"RecycleNetBag",
		q + dir * 0.45 + Vector3.new(0, baseY + 0.18, 0),
		Vector3.new(0.32, 0.36, 0.30),
		Color3.fromRGB(64, 112, 186),
		0.2
	)
	if rng:NextNumber() < 0.6 then
		bag(
			ctx,
			parent,
			"RecyclePetBag",
			q - dir * 0.45 + Vector3.new(0, baseY + 0.16, 0),
			Vector3.new(0.28, 0.32, 0.26),
			Color3.fromRGB(210, 226, 232),
			0.45
		)
	end
	-- 납작하게 묶은 박스 더미
	local boxes = 1 + math.floor(rng:NextNumber() * 2)
	for k = 1, boxes do
		Util.part(ctx, parent, "CardboardStack", {
			size = Vector3.new(0.6 + rng:NextNumber() * 0.2, 0.12, 0.5),
			cf = Util.frameYaw(
				q - rv * 0.45 + Vector3.new(0, baseY + 0.06 + (k - 1) * 0.12, 0),
				Util.yaw(dir) + (rng:NextNumber() - 0.5) * 20
			),
			color = Color3.fromRGB(176, 138, 96),
			material = Enum.Material.Cardboard,
			tag = Util.TAG_NEAR,
		})
	end
	ctx.stats["trashClusters"] = (ctx.stats["trashClusters"] or 0) + 1
end

local function cornerTrash(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local L = Util.LOD[r.lod]
	if L.props < 3 then
		return
	end
	local rt, wt = tops(r)
	for e = 1, 2 do
		local E = r.ends[e]
		if
			E.junction
			and r.length > 2 * (E.otherHalf + 3)
			and Util.chance(ctx, "trashc", r.id, e) < 0.45
		then
			local side = if Util.chance(ctx, "trashs", r.id, e) < 0.5 then -1 else 1
			local d = E.otherHalf + 1.8
			local s = if e == 1 then d else r.length - d
			local p, dir = RoadIndex.sample(r, s)
			local lat = if r.walk > 0 then r.half + r.walk - 0.45 else r.half + r.class.gutter + 0.5
			local q = p + Util.right(dir) * side * lat
			if sideOnOther(ctx, r, q) then
				skip(ctx, "trashInJunction")
			else
				trashCluster(
					ctx,
					r,
					parent,
					q,
					if r.walk > 0 then wt else rt - Util.ROAD_TOP,
					dir,
					e
				)
			end
		end
	end
end

local function scooters(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	local L = Util.LOD[r.lod]
	if L.props < 3 or r.walk > 0 or r.source ~= "net" or r.length < 20 then
		return
	end
	local rng = Util.rng(ctx, "scoot", r.id)
	local s = 8 + rng:NextNumber() * 20
	while s < r.length - 8 do
		if rng:NextNumber() < 0.35 then
			local p, dir = RoadIndex.sample(r, s)
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			-- 측구 바깥(건물 앞 0.45m) — 차도 밖
			local q = p + Util.right(dir) * side * (r.half + r.class.gutter + 0.45)
			local okEnd = s > endClear(r, 1, 3) and s < r.length - endClear(r, 2, 3)
			if okEnd and not sideOnOther(ctx, r, q) and standOk(ctx, q, 0.45, 1.2) then
				local col = Vehicles.pickColor(rng:NextNumber())
				Vehicles.scooter(
					ctx,
					parent,
					q,
					if rng:NextNumber() < 0.5 then dir else -dir,
					0,
					col,
					rng:NextNumber() < 0.5
				)
				ctx.stats["scooters"] = (ctx.stats["scooters"] or 0) + 1
			elseif not okEnd then
				skip(ctx, "scooterNearJunction")
			end
		end
		s += 18 + rng:NextNumber() * 25
	end
end

-- ── C. 학교 둘레 오버레이 전용 ─────────────────────────
local function profileLevel(r: RoadIndex.Road): number
	if okProfiles and RoadProfiles and RoadProfiles.forStreet then
		local ok, prof = pcall(RoadProfiles.forStreet, r.name)
		if ok and prof and typeof(prof.detailLevel) == "number" then
			return prof.detailLevel
		end
	end
	return 1
end

-- 모서리 점자블록(점형, 0.6m × 보도 폭). StreetFurniture 횡단보도 점자와 겹치면 건너뜀.
local function cornerTactile(ctx: Util.Ctx, r: RoadIndex.Road, parent: Instance)
	if r.walk < 1 or Util.LOD[r.lod].rank < 2 then
		return
	end
	local _rt, wt = tops(r)
	for e = 1, 2 do
		local E = r.ends[e]
		if E.junction then
			local d = E.otherHalf + 0.6
			local s = if e == 1 then d else r.length - d
			if s > 1 and s < r.length - 1 and not nearCrossS(ctx, r, s, 1.5) then
				local p, dir = RoadIndex.sample(r, s)
				for _, side in { -1, 1 } do
					local w = r.walk - 0.3
					local c = p + Util.right(dir) * side * (r.half + 0.15 + w / 2)
					if sideOnOther(ctx, r, c) then
						skip(ctx, "tactileInJunction")
					elseif not Clearance.isOpen(ctx.clear, c, 0.3) then
						skip(ctx, "tactileOccupied")
					else
						local tp = Util.part(ctx, parent, "TactilePaving", {
							size = Vector3.new(w, 0.012, 0.6),
							cf = Util.frame(Vector3.new(c.X, wt + 0.008, c.Z), dir),
							color = Color3.fromRGB(218, 178, 46),
							material = Enum.Material.Concrete,
						})
						if tp then
							tp.MaterialVariant = Street.MATS.tactile
						end
					end
				end
			end
		end
	end
end

local function overlayRoad(ctx: Util.Ctx, r: RoadIndex.Road, layers: { [string]: boolean }): number
	local before = ctx.total
	local L = Util.LOD[r.lod]
	local parent = ctx.shared.roadModel(r)
	parent:SetAttribute("overlay", true)
	local dy = r.roadTop - Util.ROAD_TOP
	local level = profileLevel(r)
	if layers.wear ~= false and L.wear > 0 then
		Wear.road(ctx, r, parent, dy)
	end
	-- StreetscapeDetail 범위: 그레이팅 pts[1] 부터 min(floor(len/12),10)×12m, 맨홀(level≥2) min(floor(len/22),9)×22m
	if layers.manholes ~= false then
		local covered = if level >= 2 then math.min(math.floor(r.length / 22), 9) * 22 + 6 else 0
		Props.manholes(ctx, r, parent, L, dy, covered)
	end
	if layers.drains ~= false and L.props >= 2 then
		local covered = math.min(math.floor(r.length / 12), 10) * 12 + 6
		Props.drains(ctx, r, parent, dy, covered)
	end
	if layers.tactile ~= false then
		cornerTactile(ctx, r, parent)
	end
	if layers.redCurb ~= false then
		for _, side in { -1, 1 } do
			for e = 1, 2 do
				local a = endClear(r, e, 1.0)
				local b = a + 10
				if e == 2 then
					a, b = r.length - b, r.length - a
				end
				for _, pc in clipRun(ctx, r, a, b, 1.0, 1.0) do
					redCurb(ctx, r, side, pc[1], pc[2], parent)
				end
			end
		end
	end
	if layers.flex ~= false then
		cornerFlex(ctx, r, parent)
	end
	if layers.studs ~= false then
		roadStuds(ctx, r, parent)
	end
	if layers.trash ~= false then
		cornerTrash(ctx, r, parent)
	end
	return ctx.total - before
end

-- ── 단계 진입점 ───────────────────────────────────────
-- "korean" 단계: Session 3 + 생성 도로 미세 소품
function KoreanStreet.build(ctx: Util.Ctx): number
	local before = ctx.total
	local cfgOpt = ctx.opts.session3
	if cfgOpt ~= false then
		local cfg: Session3 = table.clone(KoreanStreet.SESSION3_DEFAULT)
		if type(cfgOpt) == "table" then
			for k, v in cfgOpt do
				(cfg :: any)[k] = v
			end
		end
		local ok, err = pcall(session3, ctx, cfg)
		if not ok then
			warn("[Streetscape] session3 failed: " .. tostring(err))
		end
	end
	-- 노면 도로명(남 강남1길 / 북 강남5길). opts.roadNames = false 로 끔, 표로 대체 가능
	if ctx.opts.roadNames ~= false then
		local names: { RoadName } = if type(ctx.opts.roadNames) == "table"
			then ctx.opts.roadNames
			else KoreanStreet.ROAD_NAMES
		for _, r in ctx.index.roads :: { RoadIndex.Road } do
			if active(r) then
				for _, nm in names do
					for _, run in corridorRuns(r, nm) do
						local parent = ctx.shared.roadModel(r)
						parent:SetAttribute("roadNameText", nm.text)
						roadText(ctx, r, run, nm.text, parent)
					end
				end
			end
		end
	end
	local micro = ctx.opts.microClutter ~= false
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.generate and r.length >= 6 then
			local parent = ctx.shared.roadModel(r)
			if micro then
				roadStuds(ctx, r, parent)
				cornerFlex(ctx, r, parent)
				cornerTrash(ctx, r, parent)
				scooters(ctx, r, parent)
			end
			if ctx.opts.parkedCars ~= false then
				parkedCars(ctx, r, parent)
			end
		end
	end
	return ctx.total - before
end

-- "overlay" 단계: 학교 둘레 비중복 층
function KoreanStreet.overlay(ctx: Util.Ctx): number
	local before = ctx.total
	local layers: { [string]: boolean } = ctx.opts.overlayLayers or {}
	local n = 0
	for _, r in ctx.index.roads :: { RoadIndex.Road } do
		if r.overlay and r.length >= 6 then
			n += 1
			overlayRoad(ctx, r, layers)
		end
	end
	ctx.stats["overlayRoads"] = n
	return ctx.total - before
end

-- ── Stage-0 자체 점검: 세운 물체가 차도·횡단보도 안에 있는가 ──
local STANDING = {
	UtilityPole = true,
	LampPole = true,
	LampBase = true,
	SignPost = true,
	SignalPole = true,
	MirrorPost = true,
	Bollard = true,
	BollardStone = true,
	ShelterPost = true,
	FlexBollard = true,
	RailPost = true,
	TreeTrunk = true,
	PoleTerminalBox = true,
	PoleTransformer = true,
}
KoreanStreet.STANDING_ROLES = STANDING

local HW_PREFIX = {
	"Pole",
	"Lamp",
	"Sign",
	"Mirror",
	"Bollard",
	"FlexBollard",
	"Transformer",
	"Cable",
	"Wire",
	"Signal",
	"PedSignal",
}
local function isHardware(role: string): boolean
	if role == "Crossarm" or role == "Insulator" then
		return true
	end
	for _, pre in HW_PREFIX do
		if string.sub(role, 1, #pre) == pre then
			return true
		end
	end
	return false
end

export type Audit = {
	checked: number,
	inRoad: number,
	inCrossing: number,
	removed: number,
	samples: { string },
}

function KoreanStreet.audit(ctx: Util.Ctx, fix: boolean): Audit
	local out: Audit = { checked = 0, inRoad = 0, inCrossing = 0, removed = 0, samples = {} }
	local spm = Util.SPM
	local bad: { BasePart } = {}
	for _, d in ctx.root:GetDescendants() do
		if d:IsA("BasePart") then
			local role = d:GetAttribute("Role")
			if type(role) == "string" and STANDING[role] then
				out.checked += 1
				local p = Vector3.new(d.Position.X / spm, 0, d.Position.Z / spm)
				local why: string? = nil
				if RoadIndex.inCarriageway(ctx.index, p, -0.05) then
					out.inRoad += 1
					why = "road"
				elseif KoreanStreet.inCrossing(ctx, p, -0.05) then
					out.inCrossing += 1
					why = "crossing"
				end
				if why then
					table.insert(bad, d)
					if #out.samples < 8 then
						table.insert(
							out.samples,
							string.format("%s@(%.1f,%.1f):%s", role, p.X, p.Z, why)
						)
					end
				end
			end
		end
	end
	if fix then
		-- 기둥과 같은 부모·같은 자리(수평 1.2m, 지상 0.4m 이상)의 부속(완금·애자·변압기·등기구·표지판)만 함께 제거
		for _, b in bad do
			local par = b.Parent
			if par then
				local bp = b.Position / spm
				for _, sib in par:GetChildren() do
					local srole = sib:GetAttribute("Role")
					if
						sib ~= b
						and sib:IsA("BasePart")
						and type(srole) == "string"
						and isHardware(srole)
					then
						local q = sib.Position / spm
						if
							math.abs(q.X - bp.X) < 1.2
							and math.abs(q.Z - bp.Z) < 1.2
							and q.Y > 0.4
						then
							sib:Destroy()
							out.removed += 1
						end
					end
				end
				b:Destroy()
				out.removed += 1
			end
		end
	end
	return out
end

return KoreanStreet
