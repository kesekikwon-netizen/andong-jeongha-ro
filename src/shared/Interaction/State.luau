--!strict
-- 상호작용 순수 상태 전이. 서버 상태머신과 클라이언트 모달 공용 어휘.
-- 서버만 상태를 바꾸고, 클라이언트는 서버가 보낸 스냅샷을 받아 그린다.
-- 이 모듈은 인스턴스를 만지지 않는다(순수 함수·타입만) → 단위 테스트 대상.

local State = {}

-- 상거래 리모트 액션(공유 계약). 서버가 이 값으로 요청을 검증하고,
-- 클라이언트 ShopModal/InventoryBar 가 이 값으로 Remotes.Commerce 요청을 보낸다.
State.COMMERCE_ACTIONS = {
	GetSnapshot = true,
	GetShop = true,
	Buy = { itemIds = "table", quantity = "number?" },
	UseItem = { instanceId = "string" },
	WorkShift = { shopId = "string", minutes = "number?" },
}

-- 프롬프트 종류별 페이로드 검증 스펙. 프롬프트 활성화는 ProximityPrompt.Triggered 로
-- 서버에 바로 전달되므로 서버가 기본값을 채운다(모든 필드 옵션). 클라이언트가
-- RemoteEvent 로 보낼 때는 타입만 검증한다(잘못된 타입은 거부).
State.PROMPT_PAYLOADS = {
	Door = { doorAction = "string?" }, -- "open" | "close" | "toggle"
	Gate = { doorAction = "string?" },
	ShopCounter = { shopId = "string?" },
	Seat = { seatId = "string?", sit = "boolean?" },
	ElevatorCall = { elevatorId = "string?", floor = "number?" },
	WorkShift = { shopId = "string?", minutes = "number?" },
	Playground = {
		playgroundId = "string?",
		playId = "string?",
		equipId = "string?",
		op = "string?", -- "start" | "input" | "pump" | "dismount"
		axis = "number?", -- [-1, 1] pump/push axis
		seatIndex = "number?",
	},
	Vending = { vendingId = "string?", itemId = "string?" },
}

-- 문/게이트 상태. 문자열 속성 DoorState("open"/"closed")와 1:1 대응한다.
State.DOOR_STATES = {
	open = true,
	closed = true,
}

-- "open" <-> "closed" 토글. 규격 밖 값은 closed 로 본다.
function State.toggleDoor(current: unknown): string
	if current == "open" then
		return "closed"
	end
	return "open"
end

-- 좌석 상태: vacant(빈 좌석) → occupied(착석 중) → vacant.
-- 동시성 방지를 위해 occupied 좌석에 대한 다른 착석은 거부한다.
function State.nextSeatState(current: unknown, wantSit: boolean): string?
	if wantSit then
		return if current == "vacant" then "occupied" else nil
	end
	return if current == "occupied" then "vacant" else nil
end

-- 알바 상태: idle → working → idle. duration(분)은 서버가 클램프한다.
function State.workShiftState(current: unknown): string
	if current == "working" then
		return "idle"
	end
	return "working"
end

-- 페이로드 검증. spec 이 문자열이면 typeof(payload[field]) == spec,
-- "T?" 이면 nil 허용. 하위 테이블 스펙이면 재귀 검증. 실패 시 false.
function State.validatePayload(payload: unknown, spec: any): boolean
	if spec == nil then
		return true
	end
	if type(payload) ~= "table" then
		return false
	end
	for field, want in spec do
		local got = (payload :: any)[field]
		if type(want) == "table" then
			if got == nil then
				return true -- 하위 스펙 필드는 모두 옵션
			end
			if not State.validatePayload(got, want) then
				return false
			end
		elseif type(want) == "string" then
			local optional = string.sub(want, -1) == "?"
			local base = if optional then string.sub(want, 1, -2) else want
			if got == nil then
				if not optional then
					return false
				end
			elseif type(base) == "string" and typeof(got) ~= base then
				return false
			end
		end
	end
	return true
end

-- 거리·쿨다운 공용 상수(미터/초). InteractionServer 가 프롬프트 검증에 쓴다.
State.MAX_REQUEST_DISTANCE_STUDS = 24
State.COOLDOWN_SECONDS = 0.35

return State
