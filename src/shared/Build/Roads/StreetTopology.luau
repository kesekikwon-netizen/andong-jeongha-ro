--!strict
-- 학교 둘레 Street 구간(Data/Streets + StreetsJeongha)의 위상 정리 (Stage 1 기초 기하, 2026-12-17).
-- 1) 이음매 스냅: 같은 축으로 이어지는 두 구간(끝이 3m 안에서 맞닿거나 교차 도로 하나를 사이에 둔 경우)의
--    중심선 차이가 1.6m 이하면 짧은 쪽을 긴 쪽 중심선에 맞추고 폭·보도 폭도 긴 쪽 값으로 통일한다.
-- 2) 교차로 절단: 다른 Street 또는 RoadNet 도로가 보도 띠를 가로지르는 구간을 계산해 Street.build(params.cuts)에 넘긴다.
--    주도로(길이 긴 쪽)는 보도가 모서리를 차지하고 부도로 보도는 주도로 보도 바깥선에서 끝난다.
--    중앙선은 관통 교차로(양쪽 보도를 모두 가로지름)와 부도로가 끝나는 주도로 영역에서 끊는다.
-- 좌표: 각 구간 로컬(회전 전) 프레임. Street.build 와 같은 회전(피벗 기준 CFrame.Angles(0, θ, 0)).

local StreetTopology = {}

export type Report = {
	snapped: number,
	seamGaps: number,
	cuts: number,
	roadNetCuts: number,
	maxSnapM: number,
	crosswalksMoved: number?,
}

local function frame(s: any)
	local vertical = s.vertical == true
	local base = if vertical then (s.x or 0) else (s.z or 0)
	local center = if vertical then (s.zCenter or 0) else (s.xCenter or 0)
	local px, pz = if vertical then base else center, if vertical then center else base
	local th = math.rad(s.rotationY or 0)
	return vertical, base, center, px, pz, math.cos(th), math.sin(th)
end

-- 월드(m) → 구간 로컬 (along, across)
local function toLocal(s: any, wx: number, wz: number): (number, number)
	local vertical, base, center, px, pz, c, sn = frame(s)
	local dx, dz = wx - px, wz - pz
	-- R^-1: x = x' c - z' s ; z = x' s + z' c
	local lx = px + dx * c - dz * sn
	local lz = pz + dx * sn + dz * c
	if vertical then
		return lz - center, lx - base
	end
	return lx - center, lz - base
end

-- 구간 로컬 (along, across) → 월드
local function toWorld(s: any, along: number, across: number): (number, number)
	local vertical, base, center, px, pz, c, sn = frame(s)
	local lx, lz
	if vertical then
		lx, lz = base + across, center + along
	else
		lx, lz = center + along, base + across
	end
	local dx, dz = lx - px, lz - pz
	return px + dx * c + dz * sn, pz - dx * sn + dz * c
end

-- U 프레임(같은 θ 로 되돌린 공통 프레임)에서의 중심선 좌표(축에 수직인 값)와 길이 구간
local function uLine(s: any): (number, number, number)
	local vertical, base, center, px, pz, c, sn = frame(s)
	local ux = px * c - pz * sn
	local uz = px * sn + pz * c
	local sx, sz = ux - px, uz - pz
	local L = s.length
	if vertical then
		return base + sx, center - L / 2 + sz, center + L / 2 + sz
	end
	return base + sz, center - L / 2 + sx, center + L / 2 + sx
end

local function setULine(s: any, target: number)
	local vertical, _, center, _, _, c, sn = frame(s)
	if vertical then
		s.x = (target + center * sn) / c
	else
		s.z = (target - center * sn) / c
	end
end

local function cutAdd(s: any, key: string, side: number?, a: number, b: number)
	s.cuts = s.cuts or { side = { [1] = {}, [-1] = {} }, center = {} }
	if key == "side" then
		table.insert(s.cuts.side[side :: number], { a, b })
	else
		table.insert(s.cuts.center, { a, b })
	end
end

function StreetTopology.resolve(input: { any }, roadNet: { any }?): ({ any }, Report)
	local list: { any } = {}
	for _, s in input do
		local c = table.clone(s)
		c.cuts = { side = { [1] = {}, [-1] = {} }, center = {} }
		table.insert(list, c)
	end
	local rep: Report = { snapped = 0, seamGaps = 0, cuts = 0, roadNetCuts = 0, maxSnapM = 0 }

	-- 1) 이음매 스냅 (같은 방향·같은 회전)
	for i = 1, #list do
		for j = 1, #list do
			local a, b = list[i], list[j]
			if
				i ~= j
				and (a.vertical == true) == (b.vertical == true)
				and (a.rotationY or 0) == (b.rotationY or 0)
				and a.length >= b.length
			then
				local la, a0, a1 = uLine(a)
				local lb, b0, b1 = uLine(b)
				local gap = math.min(math.abs(b0 - a1), math.abs(a0 - b1))
				local d = math.abs(la - lb)
				if gap <= 12 and d > 0.01 and d <= 1.6 then
					setULine(b, la)
					b.width = a.width
					b.sidewalk = a.sidewalk
					rep.snapped += 1
					rep.maxSnapM = math.max(rep.maxSnapM, d)
				end
			end
		end
	end

	-- 2) Street × Street 교차
	for i = 1, #list do
		for j = 1, #list do
			local A, B = list[i], list[j]
			if i ~= j and (A.vertical == true) ~= (B.vertical == true) then
				-- B 중심선 양끝을 A 로컬로
				local bx0, bz0 = toWorld(B, -B.length / 2, 0)
				local bx1, bz1 = toWorld(B, B.length / 2, 0)
				local p0a, p0c = toLocal(A, bx0, bz0)
				local p1a, p1c = toLocal(A, bx1, bz1)
				local pos = (p0a + p1a) / 2
				local cLo, cHi = math.min(p0c, p1c), math.max(p0c, p1c)
				local reachA = A.width / 2 + (A.sidewalk or 3)
				local reachB = B.width / 2 + (B.sidewalk or 3)
				if pos >= -A.length / 2 - reachB and pos <= A.length / 2 + reachB then
					local crossPos = cHi >= reachA - 0.5 and cLo <= A.width / 2
					local crossNeg = cLo <= -(reachA - 0.5) and cHi >= -A.width / 2
					if crossPos or crossNeg then
						local aMajor = A.length >= B.length
						local half = if aMajor then B.width / 2 else reachB
						if crossPos then
							cutAdd(A, "side", 1, pos - half, pos + half)
							rep.cuts += 1
						end
						if crossNeg then
							cutAdd(A, "side", -1, pos - half, pos + half)
							rep.cuts += 1
						end
						-- 횡단보도는 교차로 상자 밖(교차 도로 차도 가장자리 + 1m)에 둔다. 줄무늬 반폭 3.4m.
						local cwKey = if A.vertical == true then "crosswalkZ" else "crosswalkX"
						local cw = A[cwKey]
						if type(cw) == "number" then
							local aCenter = if A.vertical == true
								then (A.zCenter or 0)
								else (A.xCenter or 0)
							local along = cw - aCenter
							local need = B.width / 2 + 1 + 3.4
							if math.abs(along - pos) < need then
								local dir = if along >= pos then 1 else -1
								local newAlong = pos + dir * need
								if math.abs(newAlong) > A.length / 2 - 3.4 then
									newAlong = pos - dir * need
								end
								A[cwKey] = aCenter + newAlong
								rep.crosswalksMoved = (rep.crosswalksMoved or 0) + 1
							end
						end
						if (crossPos and crossNeg) or not aMajor then
							-- 관통 교차로이거나 A 가 부도로로서 B(주도로) 안으로 들어가는 구간: 중앙선 끊기
							cutAdd(A, "center", nil, pos - reachB, pos + reachB)
						end
					end
				end
			end
		end
	end

	-- 3) RoadNet 도로가 Street 보도를 가로지르는 곳(옆길 입구)
	if roadNet then
		for _, S in list do
			for _, road in roadNet do
				local pts = road.points
				-- 도로 끝점이 보도 띠 안(연석~보도 바깥선 + 0.5m)에서 끝나는 옆길 입구: 중심선이 보도 중앙선을 못 넘어도 끊는다
				for _, k in { 1, #pts } do
					local a0, c0 = toLocal(S, pts[k][1], pts[k][2])
					local ac = math.abs(c0)
					if
						ac >= S.width / 2 - road.width / 2
						and ac <= S.width / 2 + (S.sidewalk or 3) + 0.5
						and a0 >= -S.length / 2
						and a0 <= S.length / 2
					then
						local side = if c0 >= 0 then 1 else -1
						cutAdd(S, "side", side, a0 - road.width / 2, a0 + road.width / 2)
						rep.roadNetCuts += 1
					end
				end
				for k = 1, #pts - 1 do
					local a0, c0 = toLocal(S, pts[k][1], pts[k][2])
					local a1, c1 = toLocal(S, pts[k + 1][1], pts[k + 1][2])
					for _, side in { 1, -1 } do
						local line = side * (S.width / 2 + (S.sidewalk or 3) / 2)
						if (c0 - line) * (c1 - line) < 0 then
							local t = (line - c0) / (c1 - c0)
							local along = a0 + (a1 - a0) * t
							if along >= -S.length / 2 and along <= S.length / 2 then
								local dl = math.sqrt((a1 - a0) ^ 2 + (c1 - c0) ^ 2)
								local sinA = math.abs(c1 - c0) / math.max(dl, 1e-6)
								local half = math.min(
									(road.width / 2) / math.max(sinA, 0.35),
									road.width * 1.5
								)
								cutAdd(S, "side", side, along - half, along + half)
								rep.roadNetCuts += 1
							end
						end
					end
				end
			end
		end
	end

	-- 이음매 잔여 검사 (스냅 후 남은 단차 > 5cm)
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			if (a.vertical == true) == (b.vertical == true) then
				local la, a0, a1 = uLine(a)
				local lb, b0, b1 = uLine(b)
				local gap = math.min(math.abs(b0 - a1), math.abs(a0 - b1))
				local d = math.abs(la - lb)
				if gap <= 12 and d > 0.05 and d <= 3 then
					rep.seamGaps += 1
				end
			end
		end
	end
	return list, rep
end

-- Street 구간 양 끝(월드 m): RoadNet 이 이어지는 도로 끝을 여기에 맞춘다(폭·중심선 통일)
export type StreetEnd =
	{ x: number, z: number, dx: number, dz: number, width: number, name: string }
function StreetTopology.ends(list: { any }): { StreetEnd }
	local out: { StreetEnd } = {}
	for _, s in list do
		for _, sgn in { -1, 1 } do
			local ex, ez = toWorld(s, sgn * s.length / 2, 0)
			local fx, fz = toWorld(s, sgn * (s.length / 2 + 1), 0)
			table.insert(
				out,
				{ x = ex, z = ez, dx = fx - ex, dz = fz - ez, width = s.width, name = s.name or "?" }
			)
		end
	end
	return out
end

StreetTopology.toLocal = toLocal
StreetTopology.toWorld = toWorld

return StreetTopology
