--!strict
-- 클라이언트 오디오 통합 진입점 (Soundscape + Footsteps).
-- integ 가 src/client/init.client.luau 에 `Audio.start()` 를 배선하거나,
-- 독립 실행 시에도 중복 기동되지 않도록 멱등 가드를 둔다.

local Soundscape = require(script.Soundscape)
local Footsteps = require(script.Footsteps)

local Audio = {}

local started = false

function Audio.start()
	if started then
		return
	end
	started = true
	Soundscape.start()
	Footsteps.start()
end

function Audio.stop()
	if not started then
		return
	end
	started = false
	Footsteps.stop()
	Soundscape.stop()
end

Audio.playShopDoor = Soundscape.playShopDoor
Audio.currentZone = Soundscape.currentZone
Audio.stats = Soundscape.stats

return Audio
