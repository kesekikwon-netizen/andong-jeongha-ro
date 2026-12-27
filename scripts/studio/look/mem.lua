local S=game:GetService("Stats") local o={} for _,t in Enum.DeveloperMemoryTag:GetEnumItems() do local v=S:GetMemoryUsageMbForTag(t) if v>100 then o[#o+1]=t.Name.."="..math.floor(v) end end
local a=S:GetTotalMemoryUsageMb() game:GetService("ChangeHistoryService"):ResetWaypoints() task.wait(3) return math.floor(a).." -> "..math.floor(S:GetTotalMemoryUsageMb()).." | "..table.concat(o," ")
