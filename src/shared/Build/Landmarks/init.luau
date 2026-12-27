--!strict
-- 로드뷰 사진을 보고 손으로 옮긴 건물 외관. 공용 키트가 다 지은 뒤 마지막에 겉만 바꿔 끼운다.

local Landmarks = {}

local RoofSettle = require(script.RoofSettle)
local StreetLook = require(script.StreetLook)

local SETS = {
	require(script.SchoolLane),
	require(script.SchoolGate),
	require(script.Gangnam2),
	require(script.Gangnam3),
	require(script.Gangnam4),
	require(script.Gangnam5),
	require(script.Gangnam5Remaining),
	require(script.Gangnam6),
	require(script.Gangnam1And6),
	require(script.Gangnam6East),
	require(script.Gangnam7),
	require(script.Gangnam7Lane),
	require(script.WelfareCentre),
	require(script.Gangnam7East),
	require(script.Gangnam8North),
	require(script.Gangnam8South),
	require(script.Gangnam9),
	require(script.Gangnam10),
	require(script.Gangnam11),
	require(script.Gangnam13),
	require(script.Gangnam14),
	require(script.SouthJunction),
	require(script.Gangnam1North),
	require(script.Gangnam1West),
	require(script.SouthRoadNorth),
	require(script.Gangnam1East),
	require(script.ChunghyoRo),
	require(script.StandaloneBuildings),
}
local STREETS = {
	require(script.SchoolLaneStreet),
	require(script.SchoolGateStreet),
	require(script.SchoolWestStreet),
	require(script.SchoolCampus),
	require(script.NarrowStreets),
	require(script.SouthJunctionStreet),
	require(script.Gangnam1WestStreet),
	require(script.EvervilleGates),
	require(script.MuralHill),
	require(script.SouthSlope),
	require(script.DreamParkGate),
	require(script.SeokmiGate),
	require(script.SouthRoadEastStreet),
	require(script.Gangnam9Street),
	require(script.Gangnam13Street),
	require(script.Gangnam14Street),
	require(script.ChunghyoRoStreet),
	require(script.ChunghyoMedian),
	require(script.SignalMasts),
	require(script.SchoolStreetRed),
	require(script.Gangnam4Street),
	require(script.Gangnam3Street),
	require(script.Gangnam2Street),
	require(script.Gangnam8Street),
	require(script.Gangnam10Street),
	require(script.Gangnam11Street),
	require(script.ForestAndParkFill),
	require(script.SeokmiWest),
	require(script.NamkwangBuilding),
	require(script.GolfCorner),
	require(script.BrickCorner),
}

function Landmarks.apply(district: Instance): (number, { string })
	local done = 0
	local errors: { string } = {}
	for _, set in SETS do
		for name, build in set :: any do
			local model = district:FindFirstChild(name)
			if model and model:IsA("Model") and not model:FindFirstChild("Landmark") then
				-- 실패하면 어느 줄인지 함께 남긴다
				local ok, err = xpcall(build, function(e)
					return tostring(e) .. " @ " .. string.gsub(debug.traceback("", 2), "%s+", " ")
				end, model)
				if ok and model:FindFirstChild("Landmark") then
					done += 1
				else
					table.insert(errors, name .. ": " .. tostring(err))
				end
			elseif not model then
				table.insert(errors, name .. ": 없음")
			end
		end
	end
	for _, street in STREETS do
		local ok, err = pcall(street, district)
		if not ok or err == 0 then
			table.insert(errors, "street: " .. tostring(err))
		end
	end
	local ok, err = pcall(RoofSettle, district)
	if not ok then
		table.insert(errors, "roofs: " .. tostring(err))
	end
	local okLook, errLook = pcall(StreetLook, district)
	if not okLook then
		table.insert(errors, "look: " .. tostring(errLook))
	end
	return done, errors
end

return Landmarks
