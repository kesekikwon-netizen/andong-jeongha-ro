--!strict
-- 안동 확장 토지이용 색인. 자동 생성. © OpenStreetMap contributors (ODbL)

local Landuse = {}

Landuse.chunks = { "Downtown", "Gangnam", "Outer", "Wondoshim" }

function Landuse.load(name: string): { any }
	local m = script:FindFirstChild(name)
	assert(m and m:IsA("ModuleScript"), "no chunk " .. name)
	return (require :: any)(m)
end

return Landuse
