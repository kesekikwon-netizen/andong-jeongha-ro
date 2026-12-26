--!strict
-- 클라이언트 거리 LOD: Streetscape 근거리 잔디테일(태그 StreetscapeNear)과 중거리 디테일(StreetscapeMid)을
-- 카메라 거리에 따라 LocalTransparencyModifier 로 숨긴다(서버 인스턴스는 그대로, 렌더만 줄임).
-- 클라이언트 진입점에서: require(Shared.Build.Streetscape.LodCuller).start()
--
-- 거리(m): near 태그는 nearM 밖에서, mid 태그는 midM 밖에서 숨김. 1초에 한 번, 프레임당 최대 batch 개 처리.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Util = require(script.Parent.Util)

local LodCuller = {}

export type Options = { nearM: number?, midM: number?, interval: number?, batch: number? }

local running = false

function LodCuller.start(options: Options?)
	if running or not RunService:IsClient() then
		return
	end
	running = true
	local o: Options = options or {}
	local spm = Util.SPM
	local nearS = (o.nearM or 120) * spm
	local midS = (o.midM or 260) * spm
	local interval = o.interval or 1
	local batch = o.batch or 1500
	task.spawn(function()
		while running do
			local cam = workspace.CurrentCamera
			if cam then
				local eye = cam.CFrame.Position
				local n = 0
				local function sweep(tag: string, lim: number)
					for _, inst in CollectionService:GetTagged(tag) do
						if inst:IsA("BasePart") then
							local far = (inst.Position - eye).Magnitude > lim
							inst.LocalTransparencyModifier = if far then 1 else 0
							n += 1
							if n % batch == 0 then
								task.wait()
							end
						end
					end
				end
				sweep(Util.TAG_NEAR, nearS)
				sweep(Util.TAG_MID, midS)
			end
			task.wait(interval)
		end
	end)
end

function LodCuller.stop()
	running = false
end

return LodCuller
