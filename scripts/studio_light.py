import sys
sys.path.insert(0,"scripts")
from mcp_driver import C
clock = float(sys.argv[1]) if len(sys.argv) > 1 else 13.5
c=C()
print(c.luau('''local P=require(game.ReplicatedStorage.Shared.Lighting.Presets)
local L=game:GetService("Lighting")
L.ClockTime=%s
local ok,e=pcall(function() P.setupBase(); P.apply(%s) end)
local DC=require(game.ReplicatedStorage.Shared.DayCycle)
local okN, lit = pcall(function() return require(game.ReplicatedStorage.Shared.NightLights).preview(DC.isNight(%s)) end)
return "lighting "..tostring(ok).." "..tostring(e).." clock="..L.ClockTime.." night="..tostring(DC.isNight(%s)).." litWindows="..tostring(lit)..(okN and "" or " NIGHTERR")''' % (clock, clock, clock, clock), 180))
c.close()
