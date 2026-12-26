--!strict
--!native
-- Static validator for Data/Facades (Scene1Facades + loaded block modules) and Data/ApartmentComplexes
-- (ENGINEERING.md Domain E, verdict_facade_1).
-- Checks finite ranges, non-empty identifiers, known cladding keys in MaterialSpecs,
-- window/roof geometry invariants, RGB bounds, barrier coverage, verified vs unverified counts,
-- and spatial neighbor uniqueness (no two neighbors share identical cladding+colour+storeys+roof unless verified).

local FacadeTypes = require(script.Parent.FacadeTypes)
local MaterialSpecs = require(script.Parent.MaterialSpecs)
local Facades = require(script.Parent.Facades)
local ApartmentComplexes = require(script.Parent.ApartmentComplexes)
local DistrictBounds = require(script.Parent.DistrictBounds)
local VWorldBlocks = require(script.Parent.VWorldBlocks)

local Validator = {}

local NEIGHBOR_RADIUS_M = 28

export type CoverageReport = {
	ok: boolean,
	totalInBarrier: number,
	profiled: number,
	missing: { string },
	verified: number,
	unverified: number,
	duplicateNeighborPairs: { { a: string, b: string, distM: number } },
	loadedBlocks: { string },
}

local function isFinite(n: number): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function checkColor(
	issues: { FacadeTypes.ValidationIssue },
	id: string,
	field: string,
	c: Color3
)
	if not (isFinite(c.R) and isFinite(c.G) and isFinite(c.B)) then
		table.insert(issues, { id = id, field = field, message = "non-finite Color3 component" })
	elseif c.R < 0 or c.R > 1 or c.G < 0 or c.G > 1 or c.B < 0 or c.B > 1 then
		table.insert(issues, { id = id, field = field, message = "Color3 out of [0, 1] range" })
	end
end

local function profileSignature(p: FacadeTypes.FacadeProfile): string
	local r = math.floor(p.colour.R * 255 + 0.5)
	local g = math.floor(p.colour.G * 255 + 0.5)
	local b = math.floor(p.colour.B * 255 + 0.5)
	return string.format(
		"%s|%d,%d,%d|%d|%s",
		p.cladding,
		r,
		g,
		b,
		p.storeys,
		if p.roof then p.roof.type else "flat"
	)
end

function Validator.validateScene1(): FacadeTypes.ValidationResult
	local issues: { FacadeTypes.ValidationIssue } = {}
	local checked = 0

	for key, p in Facades.all() do
		checked += 1
		if p.id ~= key or p.id == "" then
			table.insert(issues, { id = key, field = "id", message = "mismatched or empty id" })
		end
		if p.name == "" then
			table.insert(issues, { id = key, field = "name", message = "empty building name" })
		end
		if MaterialSpecs.familyForCladding(p.cladding) == nil then
			table.insert(issues, {
				id = key,
				field = "cladding",
				message = "unknown cladding: " .. tostring(p.cladding),
			})
		end
		if MaterialSpecs.familyForCladding(p.groundCladding) == nil then
			table.insert(issues, {
				id = key,
				field = "groundCladding",
				message = "unknown groundCladding: " .. tostring(p.groundCladding),
			})
		end
		if not isFinite(p.storeys) or p.storeys < 1 or p.storeys > 25 then
			table.insert(
				issues,
				{ id = key, field = "storeys", message = "storeys out of [1, 25]" }
			)
		end
		if not isFinite(p.weathering) or p.weathering < 0 or p.weathering > 1 then
			table.insert(
				issues,
				{ id = key, field = "weathering", message = "weathering out of [0, 1]" }
			)
		end
		if not isFinite(p.acUnits) or p.acUnits < 0 or p.acUnits > 10 then
			table.insert(
				issues,
				{ id = key, field = "acUnits", message = "acUnits out of [0, 10]" }
			)
		end
		local wl = p.windowLayout
		if not isFinite(wl.columns) or wl.columns < 1 or wl.columns > 30 then
			table.insert(
				issues,
				{ id = key, field = "windowLayout.columns", message = "columns out of [1, 30]" }
			)
		end
		if not isFinite(wl.windowWidth) or wl.windowWidth <= 0.2 or wl.windowWidth > 6 then
			table.insert(issues, {
				id = key,
				field = "windowLayout.windowWidth",
				message = "windowWidth out of (0.2, 6]",
			})
		end
		if not isFinite(wl.windowHeight) or wl.windowHeight <= 0.2 or wl.windowHeight > 4 then
			table.insert(issues, {
				id = key,
				field = "windowLayout.windowHeight",
				message = "windowHeight out of (0.2, 4]",
			})
		end
		if not isFinite(wl.recess) or wl.recess < 0 or wl.recess > 0.5 then
			table.insert(issues, {
				id = key,
				field = "windowLayout.recess",
				message = "recess out of [0, 0.5]",
			})
		end
		if p.roof then
			if
				not isFinite(p.roof.parapetHeight)
				or p.roof.parapetHeight < 0
				or p.roof.parapetHeight > 3
			then
				table.insert(issues, {
					id = key,
					field = "roof.parapetHeight",
					message = "parapetHeight out of [0, 3]",
				})
			end
			if
				p.roof.pitchDeg ~= nil
				and (not isFinite(p.roof.pitchDeg) or p.roof.pitchDeg < 5 or p.roof.pitchDeg > 60)
			then
				table.insert(issues, {
					id = key,
					field = "roof.pitchDeg",
					message = "pitchDeg out of [5, 60]",
				})
			end
		end
		checkColor(issues, key, "colour", p.colour)
		checkColor(issues, key, "groundColour", p.groundColour)
		checkColor(issues, key, "trimColour", p.trimColour)
		checkColor(issues, key, "frameColour", p.frameColour)
		checkColor(issues, key, "parapetColour", p.parapetColour)
		checkColor(issues, key, "copingColour", p.copingColour)
	end

	return {
		ok = #issues == 0,
		checked = checked,
		errors = issues,
	}
end

function Validator.validateApartments(): FacadeTypes.ValidationResult
	local issues: { FacadeTypes.ValidationIssue } = {}
	local checked = 0

	for key, c in ApartmentComplexes.COMPLEXES do
		checked += 1
		if c.key ~= key or key == "" then
			table.insert(issues, { id = key, field = "key", message = "mismatched complex key" })
		end
		if not isFinite(c.podiumFloors) or c.podiumFloors < 0 or c.podiumFloors > 5 then
			table.insert(
				issues,
				{ id = key, field = "podiumFloors", message = "podiumFloors out of [0, 5]" }
			)
		end
		if not isFinite(c.openBayRatio) or c.openBayRatio < 0.2 or c.openBayRatio > 0.95 then
			table.insert(
				issues,
				{ id = key, field = "openBayRatio", message = "openBayRatio out of [0.2, 0.95]" }
			)
		end
		checkColor(issues, key, "bodyColor", c.bodyColor)
		checkColor(issues, key, "podiumColor", c.podiumColor)
		checkColor(issues, key, "accentBandColor", c.accentBandColor)
		checkColor(issues, key, "roofColor", c.roofColor)
	end

	for id, ov in ApartmentComplexes.DONG_BY_ID do
		checked += 1
		if ApartmentComplexes.COMPLEXES[ov.complexKey] == nil then
			table.insert(issues, {
				id = id,
				field = "complexKey",
				message = "unknown complexKey: " .. tostring(ov.complexKey),
			})
		end
		if ov.floors ~= nil and (not isFinite(ov.floors) or ov.floors < 1 or ov.floors > 30) then
			table.insert(issues, { id = id, field = "floors", message = "floors out of [1, 30]" })
		end
	end

	return {
		ok = #issues == 0,
		checked = checked,
		errors = issues,
	}
end

-- Barrier coverage & spatial neighbor diversity check (verdict_facade_1)
function Validator.validateBarrierCoverage(): CoverageReport
	local totalInBarrier = 0
	local profiled = 0
	local verified = 0
	local unverified = 0
	local missing: { string } = {}
	local placed: { { id: string, x: number, z: number, sig: string, verified: boolean } } = {}

	for _, rec in VWorldBlocks :: { any } do
		local p = rec.params
		if
			type(p) == "table"
			and type(p.offsetX) == "number"
			and type(p.offsetZ) == "number"
			and DistrictBounds.contains(p.offsetX, p.offsetZ, 0)
		then
			totalInBarrier += 1
			local id = tostring(rec.id)
			local aptOv = ApartmentComplexes.DONG_BY_ID[id]
			if aptOv ~= nil then
				profiled += 1
				if aptOv.verified then
					verified += 1
				else
					unverified += 1
				end
			else
				local fp = Facades.get(id, tostring(rec.name or ""))
				if fp ~= nil then
					profiled += 1
					if fp.verified then
						verified += 1
					else
						unverified += 1
					end
					table.insert(placed, {
						id = id,
						x = p.offsetX,
						z = p.offsetZ,
						sig = profileSignature(fp),
						verified = fp.verified,
					})
				else
					table.insert(missing, id)
				end
			end
		end
	end

	local dupPairs: { { a: string, b: string, distM: number } } = {}
	local r2 = NEIGHBOR_RADIUS_M * NEIGHBOR_RADIUS_M
	for i = 1, #placed do
		local a = placed[i]
		for j = i + 1, #placed do
			local b = placed[j]
			if a.sig == b.sig and not (a.verified and b.verified) then
				local dx = a.x - b.x
				local dz = a.z - b.z
				local d2 = dx * dx + dz * dz
				if d2 <= r2 then
					table.insert(dupPairs, { a = a.id, b = b.id, distM = math.sqrt(d2) })
				end
			end
		end
	end

	return {
		ok = #missing == 0 and #dupPairs == 0,
		totalInBarrier = totalInBarrier,
		profiled = profiled,
		missing = missing,
		verified = verified,
		unverified = unverified,
		duplicateNeighborPairs = dupPairs,
		loadedBlocks = Facades.loadedBlocks(),
	}
end

function Validator.validateAll(): FacadeTypes.ValidationResult
	local r1 = Validator.validateScene1()
	local r2 = Validator.validateApartments()
	local cov = Validator.validateBarrierCoverage()
	local merged: { FacadeTypes.ValidationIssue } = {}
	for _, e in r1.errors do
		table.insert(merged, e)
	end
	for _, e in r2.errors do
		table.insert(merged, e)
	end
	for _, pair in cov.duplicateNeighborPairs do
		table.insert(merged, {
			id = pair.a,
			field = "neighborDiversity",
			message = string.format(
				"identical unverified profile with neighbor %s (%.1fm)",
				pair.b,
				pair.distM
			),
		})
	end
	return {
		ok = #merged == 0,
		checked = r1.checked + r2.checked,
		errors = merged,
	}
end

return Validator
