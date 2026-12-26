--!strict
-- 안동 확장 도로 색인. 자동 생성(scripts/andong_fetch.py). © OpenStreetMap contributors (ODbL)

local Roads = {}

Roads.chunks = {
	{ module = "Bridges", count = 20, wireByDefault = true },
	{ module = "CoreOverlap", count = 39, wireByDefault = false },
	{ module = "Downtown", count = 159, wireByDefault = true },
	{ module = "Gangnam", count = 81, wireByDefault = true },
	{ module = "Outer", count = 325, wireByDefault = true },
	{ module = "Wondoshim", count = 127, wireByDefault = true },
}

function Roads.load(name: string): { any }
	local m = script:FindFirstChild(name)
	assert(m and m:IsA("ModuleScript"), "no chunk " .. name)
	return (require :: any)(m)
end

return Roads
