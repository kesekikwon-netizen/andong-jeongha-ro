--!strict
-- 상호작용 종류별 한국어 프롬프트 규격(데이터만). 부착·발화는 PromptFactory/InteractionServer 가 한다.
-- ObjectText 는 화면 가운데 굵은 안내("문 열기"), ActionText 는 키 안내("E") 대신 쓰는 보조 문구다.
-- holdDuration: 0 = 즉시, 그 외는 꾹 누르는 시간(초). requiresLineOfSight 는 실내 가구 뒤에서도
-- 뜨도록 끈다(문·계산대는 유리 너머 접근이 일반적).

local Definitions = {}

export type Kind =
	"Door"
	| "ShopCounter"
	| "Seat"
	| "ElevatorCall"
	| "WorkShift"
	| "Playground"
	| "Vending"

export type Spec = {
	kind: Kind,
	objectText: string,
	actionText: string,
	keyboardKeyCode: Enum.KeyCode,
	holdDuration: number,
	maxActivationDistance: number,
	requiresLineOfSight: boolean,
}

local SPECS: { [Kind]: Spec } = {
	-- 건물 출입문: 유리 문 안쪽 가게로 들어간다
	Door = {
		kind = "Door",
		objectText = "문 열기/닫기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0,
		maxActivationDistance = 6,
		requiresLineOfSight = false,
	},
	-- 학교 정문 자바라 게이트: 서서히 걷어 올린다
	Gate = {
		kind = "Door",
		objectText = "교문 열기/닫기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0.4,
		maxActivationDistance = 8,
		requiresLineOfSight = false,
	},
	-- 상점 계산대/키오스크: 상점 모달을 연다
	ShopCounter = {
		kind = "ShopCounter",
		objectText = "가게 보기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0,
		maxActivationDistance = 7,
		requiresLineOfSight = false,
	},
	-- 벤치/의자 착석
	Seat = {
		kind = "Seat",
		objectText = "앉기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0,
		maxActivationDistance = 5,
		requiresLineOfSight = false,
	},
	-- 아파트 엘리베이터 호출
	ElevatorCall = {
		kind = "ElevatorCall",
		objectText = "엘리베이터 부르기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0,
		maxActivationDistance = 6,
		requiresLineOfSight = false,
	},
	-- 가게 알바(단기 근무)
	WorkShift = {
		kind = "WorkShift",
		objectText = "알바 시작",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0.3,
		maxActivationDistance = 7,
		requiresLineOfSight = false,
	},
	-- 운동장(놀이터) 놀이
	Playground = {
		kind = "Playground",
		objectText = "놀이하기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0,
		maxActivationDistance = 6,
		requiresLineOfSight = false,
	},
	-- 자판기
	Vending = {
		kind = "Vending",
		objectText = "자판기 보기",
		actionText = "E",
		keyboardKeyCode = Enum.KeyCode.E,
		holdDuration = 0,
		maxActivationDistance = 6,
		requiresLineOfSight = false,
	},
}

function Definitions.get(kind: Kind): Spec
	local spec = SPECS[kind]
	assert(spec, "unknown interaction kind: " .. tostring(kind))
	return spec
end

function Definitions.all(): { Spec }
	return {
		SPECS.Door,
		SPECS.Gate,
		SPECS.ShopCounter,
		SPECS.Seat,
		SPECS.ElevatorCall,
		SPECS.WorkShift,
		SPECS.Playground,
		SPECS.Vending,
	}
end

return Definitions
