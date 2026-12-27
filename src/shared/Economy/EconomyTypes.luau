--!strict
-- 원화(₩) 상거래 공유 타입. 카탈로그·원장·인벤토리·영속 저장이 같은 모양을 쓴다.
-- 데이터(CommerceCatalog)와 로직(서버 Economy 서비스)은 각자의 파일에, 타입은 여기에.

export type PriceSource = "roadview_signboard" | "survey" | "estimate"

export type ProductKind = "goods" | "service" | "job"

export type ShopProduct = {
	productId: string,
	name: string,
	priceKrw: number,
	stock: number, -- job 은 하루 교대 횟수 제한에 쓴다
	unit: string, -- "개", "잔", "식사", "회", "교대" 등 표시 단위
	category: string, -- "편의점"·"분식"·"치킨"·"카페"·"약국"·"의원"·"미용"·"학원"·"태권도"·"부동산"·"세탁"·"알바"
	kind: ProductKind,
	priceSource: PriceSource,
	priceVerified: boolean,
	consumable: boolean?, -- 먹거나 쓰면 사라지는 물건(음식·소모품)
	toolName: string?, -- 지급할 Tool 이름(InventoryService 가 복제해 준다)
	-- 알바(kind = "job") 전용
	wageKrw: number?,
	shiftSeconds: number?,
}

export type ShopInfo = {
	shopKey: string, -- VWorldBlocks 의 id 또는 도로명주소(Blocks 키). ShopRegistry 와 같은 키.
	displayName: string,
	address: string,
	kindLabel: string, -- 업종 표시(CommerceCatalog 기준)
	verified: boolean,
	products: { ShopProduct },
}

export type InventoryItem = {
	productId: string,
	shopKey: string,
	name: string,
	toolName: string?,
	consumable: boolean,
	acquiredAt: number, -- os.time()
}

export type ReceiptRecord = {
	requestId: string,
	action: "Buy" | "UseItem" | "WorkShift",
	shopKey: string?,
	productId: string?,
	label: string, -- 접수·지급 내역(사람이 읽는 문구)
	amountKrw: number, -- 지출은 양수, 수입(급여)은 음수. 0 가능.
	stockAfter: number?, -- 구매 직후 남은 재고(Buy 만)
	inventoryCount: number?, -- 처리 직후 인벤토리 개수
	at: number, -- os.time()
}

export type CommerceResponse = {
	ok: boolean,
	error: string?, -- "gate", "catalog", "funds", "stock", "inventory", "internal" 등 분류 코드
	message: string?, -- 사람이 읽는 안내
	receipt: ReceiptRecord?,
	walletKrw: number?,
	inventory: { InventoryItem }?,
}

export type PlayerProfile = {
	schemaVersion: number,
	coins: number, -- 원화 지갑(₩)
	inventory: { InventoryItem },
	usedRequestIds: { string }, -- 지급 방지용 멱등 키 최근 기록
	requestCount: number, -- 사용자 지정 요청 수(통계)
	nightPoints: number, -- 밤 사냥으로 모은 방울 점수(누적)
	nightFloated: number, -- 하늘로 띄운 좀비 수(누적)
	nightDay: number, -- 하루 몫을 세고 있는 날(한국 날짜 번호)
	nightDaily: number, -- 그날 채운 몫
	nightStamps: number, -- 받은 도장(열 개에 한 레벨)
	nightWeapons: number, -- 가진 방울총(비트)
	nightLook: number, -- 입은 외형(0 아직 안 고름, -1 원래 모습)
	nightLooks: { number }, -- 얻은 외형 번호(희귀 이상)
	createdAt: number,
	updatedAt: number,
}

local EconomyTypes = {}

return EconomyTypes
