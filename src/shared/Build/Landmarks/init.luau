--!strict
-- 로드뷰 사진을 보고 손으로 옮긴 건물 외관. 공용 키트가 다 지은 뒤 마지막에 겉만 바꿔 끼운다.

local Landmarks = {}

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
	require(script.DreamParkGate),
	require(script.SeokmiGate),
	require(script.SouthRoadEastStreet),
	require(script.ForestAndParkFill),
}

function Landmarks.apply(district: Instance): (number, { string })
	local done = 0
	local errors: { string } = {}
	for _, set in SETS do
		for name, build in set :: any do
			local model = district:FindFirstChild(name)
			if model and model:IsA("Model") and not model:FindFirstChild("Landmark") then
				local ok, err = pcall(build, model)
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
	return done, errors
end

return Landmarks
