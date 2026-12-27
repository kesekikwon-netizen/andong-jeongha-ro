--!strict
-- 한국어 UI 문자열 단일 테이블. UI 코드에 문자열을 박지 않고 여기서만 꺼낸다.

local Strings = {}

Strings.appName = "정하동 이야기"

-- HUD
Strings.hudWallet = "지갑"
Strings.hudZone = "현재 구역"
Strings.hudClock = "현재 시각"
Strings.hudLoading = "불러오는 중..."
Strings.hudZoneName = "안동 정하동"
Strings.hudPing = "응답속도"
Strings.hudHint =
	"운동장의 「오늘의 미션」 판에서 F를 누르면 할 일을 알려 드려요"

-- 프롬프트(ProximityPrompt 커스텀 UI)
Strings.promptOpen = "열기"
Strings.promptClose = "닫기"
Strings.promptSit = "앉기"
Strings.promptShop = "가게 보기"
Strings.promptWork = "알바 시작"
Strings.promptPlay = "놀이하기"
Strings.promptElevator = "엘리베이터 부르기"
Strings.promptVending = "자판기 보기"

-- 상점 모달
Strings.shopTitle = "가게"
Strings.shopTabItems = "품목"
Strings.shopTabWork = "알바"
Strings.shopBuy = "구매"
Strings.shopBuyShort = "구매"
Strings.shopPriceFrom = "부터"
Strings.shopSoldOut = "품절"
Strings.shopOutOfStock = "품절"
Strings.shopLoading = "가게 정보를 불러오는 중..."
Strings.shopEmpty = "판매 중인 품목이 없습니다"
Strings.shopFail = "구매에 실패했습니다"
Strings.shopWorkStart = "알바 시작하기"
Strings.shopWorkDesc = "잠시 일하고 임금을 받습니다"
Strings.shopWorkDone = "알바 완료! 임금이 지급되었습니다"
Strings.shopClose = "닫기"
Strings.shopStockLeft = "남은 수량"

-- 인벤토리
Strings.invTitle = "가방"
Strings.invEmpty = "가방이 비어 있습니다"
Strings.invUse = "사용"
Strings.invCount = "보유 수량"
Strings.invFail = "사용에 실패했습니다"

-- 영수증 토스트
Strings.toastBought = "구매 완료"
Strings.toastUsed = "사용 완료"
Strings.toastEarned = "지급 완료"
Strings.toastFail = "처리 실패"
Strings.toastShiftPay = "알바 임금"

-- 엘리베이터
Strings.elevatorTitle = "엘리베이터"
Strings.elevatorGo = "이동"
Strings.elevatorHere = "이 층"
Strings.elevatorMoving = "이동 중..."
Strings.elevatorArrived = "도착했습니다"

-- 놀이터
Strings.playTitle = "놀이"
Strings.playStart = "놀기"
Strings.playDone = "재밌게 놀았습니다!"

-- 상거래 실패 사유(서버 코드 → 한국어)
Strings.commerceErrors = {
	insufficient_funds = "돈이 부족합니다",
	out_of_stock = "품절되었습니다",
	unknown_item = "알 수 없는 품목입니다",
	unknown_shop = "알 수 없는 가게입니다",
	not_owned = "보유하지 않은 물건입니다",
	cooldown = "잠시 후 다시 시도해 주세요",
	unknown = "요청을 처리하지 못했습니다",
}

function Strings.commerceError(code: unknown): string
	if type(code) == "string" then
		local mapped = Strings.commerceErrors[code :: string]
		if mapped then
			return mapped
		end
	end
	return Strings.commerceErrors.unknown
end

return Strings
