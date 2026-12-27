local p=game.Players.LocalPlayer local remote for _,d in game.ReplicatedStorage:GetDescendants() do if d.Name=="Mission" and d:IsA("RemoteEvent") then remote=d end end
local J=require(game.ReplicatedStorage.Shared.Missions.Jobs) local S=require(game.ReplicatedStorage.Shared.Missions.SchoolJobs)
_G.log={} _G.fin=false local L=_G.log
local function put(v) p.Character:PivotTo(CFrame.new(v+Vector3.new(1.5,1.5,1.5))) end
local ev=nil local conn=remote.OnClientEvent:Connect(function(d) if d.type~="fx" then ev=d end end)
task.spawn(function() remote:FireServer("cancel") task.wait(4)
 for _,job in S do
  local shop for _,m in workspace.District:GetChildren() do if m:GetAttribute("shopFit")==job.kinds[1] and m:GetAttribute("schoolRoom") then shop=m break end end
  local ok,err=pcall(function()
   local c for _,q in shop.ShopFit:GetChildren() do if q:GetAttribute("Station")=="counter" then c=q end end
   local pr=c:FindFirstChildWhichIsA("ProximityPrompt",true)
   ev=nil put(c.Position) task.wait(.6) pr:InputHoldBegin() task.wait(pr.HoldDuration+.2) pr:InputHoldEnd()
   local t=os.clock() while not(ev and ev.type=="offer") and os.clock()-t<4 do task.wait() end
   if not (ev and ev.type=="offer") then L[#L+1]=job.id.." NO OFFER "..tostring(ev and ev.type) return end
   ev=nil remote:FireServer("start",job.id) local n,tries,t0=0,0,os.clock()
   while os.clock()-t0<40 do
    if ev then local d=ev ev=nil
     if d.type=="step" then n=d.index put(d.position) task.wait(math.max(.45,(d.hold or 0)*.8+.1)) if not d.touch then remote:FireServer("step", d.quiz and 1 or (d.gauge and (tries==0 and .9 or 0) or nil)) end
     elseif d.type=="retry" then tries+=1 task.wait(.5) remote:FireServer("step", d.quiz and 1 or 0)
     elseif d.type=="done" then L[#L+1]=string.format("%s done %d/%d tries %d wage %s %s %.0fs",job.id,n,#job.steps,tries,tostring(d.wage),d.text,os.clock()-t0) task.wait(3.1) return
     else L[#L+1]=job.id.." "..d.type.." "..tostring(d.text).." at "..n return end
    end task.wait() end
   L[#L+1]=job.id.." STUCK at "..n remote:FireServer("cancel") task.wait(3.2)
  end) if not ok then L[#L+1]=job.id.." ERR "..tostring(err) end
 end _G.fin=true conn:Disconnect() end)
return "go"
