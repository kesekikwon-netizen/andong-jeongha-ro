--!strict
-- [비활성 no-op] 과거 방벽 하늘색 동화 모듈.
-- owner_barrier_graffiti(2026-12-26) 결정으로 외곽 방벽은 실물 도장 콘크리트 + 그래피티 벽화로 전환되었다.
-- 외부 참조 호환성만 유지하며 런타임 연결·색 변경은 일절 수행하지 않는다.

local BarrierHorizonSync = {}

BarrierHorizonSync.TAG = "BarrierHorizon"

local CONCRETE_BASE = Color3.fromRGB(190, 188, 182)

function BarrierHorizonSync.colorAt(_clockTime: number): Color3
	return CONCRETE_BASE
end

function BarrierHorizonSync.start()
	-- 의도적 no-op: 그래피티 콘크리트 방벽은 하늘색 동화를 쓰지 않는다.
end

function BarrierHorizonSync.cleanup()
	-- 의도적 no-op
end

return BarrierHorizonSync
