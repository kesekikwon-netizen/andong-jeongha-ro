--!strict
-- 클라이언트 보행자 시스템 통합 진입점.
-- integ 가 src/client/init.client.luau 에 `People.start()` 를 배선할 수 있으며,
-- 중복 호출 시 멱등 가드로 1회만 실행된다.

local Crowd = require(script.Crowd)

local People = {}

local started = false

function People.start()
	if started then
		return
	end
	started = true
	Crowd.start()
end

function People.stop()
	if not started then
		return
	end
	started = false
	Crowd.stop()
end

People.stats = Crowd.stats

return People
