local n=0 local t=os.clock() while os.clock()-t<3 do game:GetService("RunService").RenderStepped:Wait() n+=1 end
return "fps "..math.floor(n/3).." mem "..math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb())
