--!strict
--!native
-- 아파트 단지 대지 데이터 레지스트리 + 2D SAT 회전 OBB 전체 구획 정적 유효성 검사기.
-- ENGINEERING.md Domain E: 모든 주차 구획 전체(2.5×5.0m 회전 직사각형)를 건물·도로·화단·타 구획·
-- DistrictBounds 경계와 SAT 교차 검사해 1건이라도 겹치면 오류를 반환한다.

local DistrictBounds = require(script.Parent.DistrictBounds)
local Types = require(script.Types)
local SeokmiHanareum = require(script.SeokmiHanareum)
local HyeonjinEverville1 = require(script.HyeonjinEverville1)
local HyeonjinEverville2 = require(script.HyeonjinEverville2)
local HyeonjinEverville3 = require(script.HyeonjinEverville3)
local HwaseongDreamPark = require(script.HwaseongDreamPark)
local OtherComplexes = require(script.OtherComplexes)

local Sites = {}

local allSites: { Types.SiteSpec } = {
	SeokmiHanareum,
	HyeonjinEverville1,
	HyeonjinEverville2,
	HyeonjinEverville3,
	HwaseongDreamPark,
}
for _, s in OtherComplexes do
	table.insert(allSites, s)
end

Sites.ALL = allSites :: { Types.SiteSpec }

type OBB = {
	label: string,
	corners: { { number } },
	axes: { { number } },
}

-- CadastralLand_park (CadastralGroundData.luau lines 1142-1143):
-- 현진에버빌 3차와 화성드림파크 사이 등록 어린이공원(lane signs 놀이터 부지) — ways/pads/bays/beds 침범 금지
local RESERVED_PARK_QUAD: OBB = (function()
	local pts = {
		{ 70.2, 109.3 },
		{ 111.0, 104.7 },
		{ 115.8, 146.0 },
		{ 78.7, 181.8 },
	}
	local axes: { { number } } = {}
	for i = 1, #pts do
		local a = pts[i]
		local b = pts[(i % #pts) + 1]
		local ex, ez = b[1] - a[1], b[2] - a[2]
		local len = math.sqrt(ex * ex + ez * ez)
		if len > 1e-6 then
			table.insert(axes, { -ez / len, ex / len })
		end
	end
	return {
		label = "CadastralLand_park",
		corners = pts,
		axes = axes,
	}
end)()

local function makeOBB(
	label: string,
	cx: number,
	cz: number,
	w: number,
	d: number,
	yawDeg: number
): OBB
	local rad = math.rad(yawDeg)
	local rx, rz = math.cos(rad), -math.sin(rad) -- +X local (CFrame.Angles(0, rad, 0).RightVector)
	local zx, zz = math.sin(rad), math.cos(rad) -- +Z local (-LookVector)
	local hw, hd = w * 0.5, d * 0.5
	return {
		label = label,
		corners = {
			{ cx - rx * hw - zx * hd, cz - rz * hw - zz * hd },
			{ cx + rx * hw - zx * hd, cz + rz * hw - zz * hd },
			{ cx + rx * hw + zx * hd, cz + rz * hw + zz * hd },
			{ cx - rx * hw + zx * hd, cz - rz * hw + zz * hd },
		},
		axes = {
			{ rx, rz },
			{ zx, zz },
		},
	}
end

local function satOverlap(a: OBB, b: OBB, eps: number): boolean
	for group = 1, 2 do
		local axes = if group == 1 then a.axes else b.axes
		for _, ax in axes do
			local axx, axz = ax[1], ax[2]
			local minA, maxA = math.huge, -math.huge
			for _, c in a.corners do
				local p = c[1] * axx + c[2] * axz
				if p < minA then
					minA = p
				end
				if p > maxA then
					maxA = p
				end
			end
			local minB, maxB = math.huge, -math.huge
			for _, c in b.corners do
				local p = c[1] * axx + c[2] * axz
				if p < minB then
					minB = p
				end
				if p > maxB then
					maxB = p
				end
			end
			if maxA <= minB + eps or maxB <= minA + eps then
				return false
			end
		end
	end
	return true
end

-- 정적 데이터 + 전체 회전 OBB 검증:
--   1. 수치/치수 유효성
--   2. 모든 주차 구획 전체(4꼭짓점)가 DistrictBounds 내부인지
--   3. 모든 주차 구획 전체가 buildings / ways / plantingBeds / 다른 parkingRows 와 겹치지 않는지
function Sites.validate(site: Types.SiteSpec): (boolean, { string })
	local errs: { string } = {}
	local function numOk(n: number): boolean
		return type(n) == "number" and n == n and math.abs(n) < 1e6
	end
	if type(site.id) ~= "string" or site.id == "" then
		table.insert(errs, "missing site.id")
	end

	local EPS = 0.05
	for i, p in site.pads do
		if
			not (
				numOk(p.center[1])
				and numOk(p.center[2])
				and numOk(p.size[1])
				and numOk(p.size[2])
			)
		then
			table.insert(errs, string.format("%s.pads[%d]: invalid numbers", site.id, i))
		elseif p.size[1] <= 0 or p.size[2] <= 0 then
			table.insert(errs, string.format("%s.pads[%d]: non-positive size", site.id, i))
		else
			local padOBB = makeOBB(
				string.format("pad#%d", i),
				p.center[1],
				p.center[2],
				p.size[1],
				p.size[2],
				p.yawDeg
			)
			if satOverlap(padOBB, RESERVED_PARK_QUAD, EPS) then
				table.insert(
					errs,
					string.format("%s.pads[%d] overlaps CadastralLand_park", site.id, i)
				)
			end
		end
	end

	local bldOBBs: { OBB } = {}
	for _, b in site.buildings do
		table.insert(bldOBBs, makeOBB("bld:" .. b.id, b.x, b.z, b.w, b.d, b.rotDeg))
	end

	local wayOBBs: { OBB } = {}
	for i, w in site.ways do
		if not numOk(w.widthM) or w.widthM <= 0 or #w.points < 2 then
			table.insert(errs, string.format("%s.ways[%d]: invalid width or <2 points", site.id, i))
		else
			for j = 1, #w.points - 1 do
				local a, b = w.points[j], w.points[j + 1]
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local len = math.sqrt(dx * dx + dz * dz)
				if len >= 0.2 then
					local yaw = math.deg(math.atan2(dx, dz))
					local wOBB = makeOBB(
						string.format("way:%s[%d]", w.name, j),
						(a[1] + b[1]) * 0.5,
						(a[2] + b[2]) * 0.5,
						w.widthM,
						len,
						yaw
					)
					if satOverlap(wOBB, RESERVED_PARK_QUAD, EPS) then
						table.insert(
							errs,
							string.format("%s.%s overlaps CadastralLand_park", site.id, wOBB.label)
						)
					end
					table.insert(wayOBBs, wOBB)
				end
			end
		end
	end

	local bedOBBs: { OBB } = {}
	for i, bed in site.plantingBeds do
		local bOBB = makeOBB(
			string.format("bed#%d", i),
			bed.center[1],
			bed.center[2],
			bed.size[1],
			bed.size[2],
			bed.yawDeg
		)
		if satOverlap(bOBB, RESERVED_PARK_QUAD, EPS) then
			table.insert(
				errs,
				string.format("%s.plantingBeds[%d] overlaps CadastralLand_park", site.id, i)
			)
		end
		for _, o in wayOBBs do
			if satOverlap(bOBB, o, 0.08) then
				table.insert(
					errs,
					string.format("%s.plantingBeds[%d] overlaps %s", site.id, i, o.label)
				)
			end
		end
		table.insert(bedOBBs, bOBB)
	end

	-- 부속 시설(놀이터·분리수거장·자전거 거치대·쉼터)이 차로·공원과 겹치지 않는지 검사
	for i, am in site.amenities do
		if am.kind ~= "entrance_plaza" then
			local amOBB = makeOBB(
				string.format("%s#%d", am.kind, i),
				am.pos[1],
				am.pos[2],
				am.size[1],
				am.size[2],
				am.yawDeg
			)
			if satOverlap(amOBB, RESERVED_PARK_QUAD, EPS) then
				table.insert(
					errs,
					string.format("%s.%s overlaps CadastralLand_park", site.id, amOBB.label)
				)
			end
			for _, o in wayOBBs do
				if satOverlap(amOBB, o, 0.08) then
					table.insert(
						errs,
						string.format("%s.%s overlaps %s", site.id, amOBB.label, o.label)
					)
				end
			end
		end
	end

	local placedBays: { OBB } = {}
	for i, row in site.parkingRows do
		local bw = row.bayWidthM or 2.5
		local bd = row.bayDepthM or 5.0
		if row.count < 1 or bw < 1.8 or bd < 3.5 then
			table.insert(
				errs,
				string.format("%s.parkingRows[%d]: invalid bay dimensions", site.id, i)
			)
			continue
		end
		local rad = math.rad(row.yawDeg)
		local rx, rz = math.cos(rad), -math.sin(rad)
		for k = 0, row.count - 1 do
			local cx = row.origin[1] + rx * (k * bw)
			local cz = row.origin[2] + rz * (k * bw)
			local bayLabel = string.format("%s#%d", row.name, k + 1)
			local bayOBB = makeOBB(bayLabel, cx, cz, bw, bd, row.yawDeg)

			for _, c in bayOBB.corners do
				if not DistrictBounds.contains(c[1], c[2], 0.5) then
					table.insert(
						errs,
						string.format("%s.%s out of DistrictBounds", site.id, bayLabel)
					)
					break
				end
			end
			if satOverlap(bayOBB, RESERVED_PARK_QUAD, EPS) then
				table.insert(
					errs,
					string.format("%s.%s overlaps CadastralLand_park", site.id, bayLabel)
				)
			end
			for _, o in bldOBBs do
				if satOverlap(bayOBB, o, EPS) then
					table.insert(
						errs,
						string.format("%s.%s overlaps %s", site.id, bayLabel, o.label)
					)
				end
			end
			for _, o in wayOBBs do
				if satOverlap(bayOBB, o, EPS) then
					table.insert(
						errs,
						string.format("%s.%s overlaps %s", site.id, bayLabel, o.label)
					)
				end
			end
			for _, o in bedOBBs do
				if satOverlap(bayOBB, o, EPS) then
					table.insert(
						errs,
						string.format("%s.%s overlaps %s", site.id, bayLabel, o.label)
					)
				end
			end
			for _, o in placedBays do
				if satOverlap(bayOBB, o, EPS) then
					table.insert(
						errs,
						string.format("%s.%s overlaps %s", site.id, bayLabel, o.label)
					)
				end
			end
			table.insert(placedBays, bayOBB)
		end
	end

	return #errs == 0, errs
end

return Sites
