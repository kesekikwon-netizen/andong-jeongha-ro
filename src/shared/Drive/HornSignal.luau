--!strict
-- 차량 경적(H) 이벤트 공용 신호 모듈(서버·클라이언트 공용).
-- DriveClient가 경적을 울릴 때 같은 프레임에 Crowd(보행자 반응)에 전달하고,
-- 서버 DriveService와 Play 모드 검증 스크립트가 상태를 확인할 수 있는 속성 이름을 통일한다.

local HornSignal = {}

HornSignal.REMOTE_NAME = "DriveHorn"
HornSignal.ATTR_LAST_POS = "RoLastHornPos"
HornSignal.ATTR_LAST_TIME = "RoLastHornTime"
HornSignal.ATTR_LAST_SEQ = "RoLastHornSeq"
HornSignal.ATTR_LOCAL_POS = "RoLocalHornPos"
HornSignal.ATTR_LOCAL_TIME = "RoLocalHornTime"
HornSignal.ATTR_LOCAL_SEQ = "RoLocalHornSeq"
HornSignal.ATTR_TEST_HONK = "RoTestHonk"
HornSignal.COOLDOWN_SEC = 0.35

export type Listener = (posStuds: Vector3, car: Model?, seq: number) -> ()

local listeners: { Listener } = {}
local localSeq = 0
local lastPos: Vector3? = nil
local lastTime = -1e9

function HornSignal.onClientHorn(callback: Listener): () -> ()
	table.insert(listeners, callback)
	local disconnected = false
	return function()
		if disconnected then
			return
		end
		disconnected = true
		local idx = table.find(listeners, callback)
		if idx then
			table.remove(listeners, idx)
		end
	end
end

function HornSignal.emitClientHorn(posStuds: Vector3, car: Model?): number
	localSeq += 1
	lastPos = posStuds
	lastTime = os.clock()
	workspace:SetAttribute(HornSignal.ATTR_LOCAL_POS, posStuds)
	workspace:SetAttribute(HornSignal.ATTR_LOCAL_TIME, lastTime)
	workspace:SetAttribute(HornSignal.ATTR_LOCAL_SEQ, localSeq)
	for i = 1, #listeners do
		local fn = listeners[i]
		if fn then
			pcall(fn, posStuds, car, localSeq)
		end
	end
	return localSeq
end

function HornSignal.lastClientHorn(): (Vector3?, number, number)
	return lastPos, lastTime, localSeq
end

return HornSignal
