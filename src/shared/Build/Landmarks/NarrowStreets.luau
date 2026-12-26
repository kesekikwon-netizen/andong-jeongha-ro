--!strict
-- 강남6길·강남7길: 실물에는 중앙선·신호등·빨간 연석 칠·시선유도봉이 없고, 가게 앞은 보도블록이 아니라 콘크리트 바닥이다.
-- 근거: 네이버 거리뷰 2026-04-10 (uYR8pHk9XY·pG_qawmwjf·6Q-qpaonQ6), roadview_2026-12-16_pass1_shots 08·09번.

local Streets = require(script.Parent.Parent.Parent.Data.Streets)

local rgb = Color3.fromRGB

local GONE = {
	"^CenterLine",
	"^EdgeLine",
	"^CurbPaintRed",
	"^FlexBollard",
	"^Bollard",
	"^PedSignal",
	"^Signal",
	"^Hydrant",
	"^Cone",
	"^TrashBin",
	"^PlasticChair",
}

local NAMES = { Gangnam6Gil = true, Gangnam7Gil = true }
local LANE = "Road_035_강남7길" -- 강남7길에서 강남6길로 올라가는 안쪽 골목

return function(district: Instance): number
	local done = 0
	for _, st in Streets :: { any } do
		if not NAMES[st.name] then
			continue
		end
		for _, d in district:GetDescendants() do
			if
				not d:IsA("BasePart")
				or (
					not string.find((d.Parent :: Instance).Name, st.name .. "$")
					and (d.Parent :: Instance).Name ~= LANE
				)
			then
				continue
			end
			local gone = false
			for _, p in GONE do
				gone = gone or string.find(d.Name, p) ~= nil
			end
			if gone then
				d:Destroy()
				done += 1
			elseif d.Name == "Sidewalk" then
				d.Color = rgb(134, 126, 114)
				d.Material = Enum.Material.Concrete
				d.MaterialVariant = ""
			elseif string.find(d.Name, "^Curb") then
				d.Color = rgb(96, 94, 90)
			end
		end
	end
	return done
end
